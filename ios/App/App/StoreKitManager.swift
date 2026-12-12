import Foundation
import StoreKit

/// StoreKit 2 counterpart of the Android shell's Billing bridge (Play Billing
/// 8.3.0). ScanOnce's product set is NOT the fleet $0.99 one-time standard —
/// per BUILD-RECORD.md (ruled 2026-11-19) and the LIVE Play listing
/// (verified 2026-11-24, products Active in Console):
///   pro_monthly   — Pro subscription, $4.99/mo (auto-renewable on iOS)
///   scan_pack_25  — 25 scans,  $3.99 (consumable)
///   scan_pack_100 — 100 scans, $9.99 (consumable)
///   scan_pack_300 — 300 scans, $19.99 (consumable)
/// StoreKit product IDs are fleet-prefixed (the RowOnce/CardOnce pattern):
/// scanonce_pro_monthly, scanonce_scan_pack_25, scanonce_scan_pack_100,
/// scanonce_scan_pack_300. The JS core only ever sees the Android IDs:
/// state is pushed through `window.__onBilling` as a JSON string in the
/// exact Android shape
///   {"status": ..., "proOwned": <bool>, "proPrice": "..."|null,
///    "packPrices": {"scan_pack_25": "...", ...}, "debug": "..."}
/// and a credited pack is pushed through `window.__onPack("<android id>")`
/// after the transaction is finished — the exact Android consume-then-credit
/// contract. status mirrors the Android values: unknown / connecting /
/// ready / unavailable. Every entry point is guarded — billing can never
/// crash the app, and any failure degrades to the honest "unavailable"
/// state, exactly like the Android bridge.
final class StoreKitManager {
    static let proAndroidID = "pro_monthly"
    static let packAndroidIDs = ["scan_pack_25", "scan_pack_100", "scan_pack_300"]
    static let proProductID = "scanonce_pro_monthly"
    static let packProductIDs: [String: String] = [
        "scan_pack_25": "scanonce_scan_pack_25",
        "scan_pack_100": "scanonce_scan_pack_100",
        "scan_pack_300": "scanonce_scan_pack_300"
    ]
    static var allProductIDs: [String] {
        [proProductID] + packAndroidIDs.compactMap { packProductIDs[$0] }
    }

    /// Called on the main queue with the state JSON string whenever it changes.
    var onState: ((String) -> Void)?
    /// Called on the main queue with the ANDROID product id when a pack is credited.
    var onPack: ((String) -> Void)?
    /// Called on the main queue for user-visible billing messages.
    var onToast: ((String) -> Void)?

    private(set) var status = "unknown"
    private var debug = ""
    private var products: [String: Product] = [:]
    private var proPrice: String?
    private var packPrices: [String: String] = [:]
    private var proOwned = false
    private var creditedTx = Set<UInt64>()
    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if case .verified(let tx) = result {
                    await self.handleVerified(tx)
                }
                await self.refreshEntitlements(push: true)
            }
        }
    }

    deinit { updatesTask?.cancel() }

    func stateJSON() -> String {
        let obj: [String: Any] = [
            "status": status,
            "proOwned": proOwned,
            "proPrice": proPrice ?? NSNull(),
            "packPrices": packPrices,
            "debug": debug
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: obj),
              let s = String(data: data, encoding: .utf8) else {
            return "{\"status\":\"unavailable\",\"proOwned\":false,\"proPrice\":null,\"packPrices\":{},\"debug\":\"json\"}"
        }
        return s
    }

    private func push() {
        let s = stateJSON()
        DispatchQueue.main.async { [weak self] in self?.onState?(s) }
    }

    /// Connect + load products + re-query entitlements + re-credit any
    /// unfinished pack transactions (Android: refresh()).
    func refresh() {
        status = "connecting"
        push()
        Task { [weak self] in
            guard let self else { return }
            do {
                let loaded = try await Product.products(for: StoreKitManager.allProductIDs)
                self.products = Dictionary(uniqueKeysWithValues: loaded.map { ($0.id, $0) })
                self.proPrice = self.products[StoreKitManager.proProductID]?.displayPrice
                var prices: [String: String] = [:]
                for (androidID, storeID) in StoreKitManager.packProductIDs {
                    if let p = self.products[storeID] { prices[androidID] = p.displayPrice }
                }
                self.packPrices = prices
                if loaded.isEmpty {
                    self.status = "unavailable"
                    self.debug = "products-not-found"
                } else {
                    self.status = "ready"
                    self.debug = ""
                }
            } catch {
                self.status = "unavailable"
                self.debug = "pd-ex"
            }
            self.push()
            // Mirror Android: pack purchases that finished while the page was
            // dead are credited now (StoreKit: unfinished transactions).
            for await result in Transaction.unfinished {
                if case .verified(let tx) = result {
                    await self.handleVerified(tx)
                }
            }
            await self.refreshEntitlements(push: true)
        }
    }

    /// Restore purchases (Android: restore() == refresh via queryPurchases).
    func restore() {
        Task { [weak self] in
            guard let self else { return }
            do {
                try await AppStore.sync()
            } catch {
                self.debug = "restore-ex"
            }
            await self.refreshEntitlements(push: true)
            if self.proOwned {
                self.onToast?("Pro restored — welcome back!")
            }
        }
    }

    private func refreshEntitlements(push shouldPush: Bool) async {
        var current = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result else { continue }
            guard tx.productID == StoreKitManager.proProductID else { continue }
            if tx.revocationDate != nil { continue }
            current = true
        }
        proOwned = current
        if shouldPush { self.push() }
    }

    /// Credit a verified transaction exactly once per session: the
    /// subscription flips entitlement state; a consumable pack is finished
    /// and then credited to the page through __onPack (Android order:
    /// consume succeeds first, credit second).
    private func handleVerified(_ tx: Transaction) async {
        if tx.productID == StoreKitManager.proProductID {
            await tx.finish()
            return
        }
        guard let androidID = StoreKitManager.packProductIDs.first(where: { $0.value == tx.productID })?.key else {
            return
        }
        if creditedTx.contains(tx.id) { return }
        creditedTx.insert(tx.id)
        await tx.finish()
        let pid = androidID
        DispatchQueue.main.async { [weak self] in self?.onPack?(pid) }
    }

    /// Launch the Pro subscription flow (Android: buyPro()).
    func buyPro() {
        if proOwned { push(); return }
        guard let product = products[StoreKitManager.proProductID] else {
            refresh()
            onToast?("Connecting to the App Store…")
            return
        }
        Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await product.purchase()
                switch result {
                case .success(let verification):
                    if case .verified(let tx) = verification {
                        await tx.finish()
                        await self.refreshEntitlements(push: false)
                        if self.proOwned {
                            self.onToast?("ScanOnce Pro is active — thank you!")
                        }
                    } else {
                        self.debug = "unverified"
                    }
                case .userCancelled:
                    self.debug = "canceled"
                case .pending:
                    self.debug = "pending"
                @unknown default:
                    self.debug = "purchase-unknown"
                }
            } catch {
                self.status = self.products.isEmpty ? "unavailable" : self.status
                self.debug = "buy-ex"
            }
            self.push()
        }
    }

    /// Launch a scan-pack purchase flow (Android: buyPack(productId)).
    func buyPack(androidID: String) {
        guard let storeID = StoreKitManager.packProductIDs[androidID],
              let product = products[storeID] else {
            refresh()
            onToast?("Connecting to the App Store…")
            return
        }
        Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await product.purchase()
                switch result {
                case .success(let verification):
                    if case .verified(let tx) = verification {
                        await self.handleVerified(tx)
                    } else {
                        self.debug = "unverified"
                    }
                case .userCancelled:
                    self.debug = "canceled"
                case .pending:
                    self.debug = "pending"
                @unknown default:
                    self.debug = "purchase-unknown"
                }
            } catch {
                self.status = self.products.isEmpty ? "unavailable" : self.status
                self.debug = "buy-ex"
            }
            self.push()
        }
    }
}
