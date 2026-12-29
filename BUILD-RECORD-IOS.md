# scanonce-ios — iOS Build Record

> **PRICING SUPERSEDED — Jim's ruling, 2026-12-20 ("Should be .99"):** The $4.99/mo subscription + scan-pack model recorded below is DEAD on every platform. ScanOnce is **FREE + one-time $0.99 `pro_unlock`** (fleet standard), exactly like the Android v1.4.0 conversion already in flight. The 2026-11-19 subscription exception never had Jim's ruling behind it and the paid recognition service it was meant to fund was never bought. iOS consequences: create **ONE** StoreKit non-consumable (`scanonce_pro_unlock`, $0.99) — **no subscription group, no consumables**. The iOS port must be re-based on the Android v1.4 core (pro_unlock bridge shape) before its record is created; the v1.0.0-core staging below predates the conversion. The listing pack's subscription copy (incl. auto-renewal terms) is void — rewrite from the Android v1.4 listing at record creation. There are no iOS subscribers to grandfather (never launched on iOS).

Stage: BUILDING (advanced from NOT STARTED on 2026-12-12, ios-port-push-daily) — scaffold + native side complete; compile-proof CI SUCCESS — run 48980627039 (push-triggered, mode=compile-proof, job "build" all steps ✓ incl. Archive with signing disabled; initial commit a383443).

## 2026-12-12
- Source core: the SHIPPED Android web core extracted from the signed release pair — `assets/index.html` inside `~/workspace/google-play-apps/card-collector/release/ScanOnce.apk` (and identically `base/assets/index.html` inside `ScanOnce.aab`), 136,070 B, SHA-256 `7a144400…` in both. That is the v1.0.0 (versionCode 1 / versionName 1.0.0) core: the signed pair's hashes match BUILD-RECORD.md exactly (APK `3933D9E9…` / AAB `4E815AEF…`) and apps-source.json records the app LIVE on Play (verified 2026-11-24, Console app 4975612451284912383). The on-disk `app-src/assets/index.html` (SHA-256 `1b888d85…`) is the v1.1.0 Document-&-PDF-mode candidate — its pair is UNSIGNED (BUILD-RECORD: "signing stays on Merg1 at filing", device pass still owed), so it is NOT the shipped core and was NOT ported; document mode is therefore not in this iOS version and not in its listing pack. iOS version is **1.0.0 (1)**.
- Pricing — DEVIATION FROM THE FLEET $0.99 PATTERN, on the record's evidence: ScanOnce is FREE (25 free scans, lifetime) + **Pro subscription `pro_monthly` $4.99/mo** (unlimited scanning) + **consumable scan packs `scan_pack_25` $3.99 / `scan_pack_100` $9.99 / `scan_pack_300` $19.99**. Evidence: BUILD-RECORD.md pricing section (ruled 2026-11-19 under Jim's blanket delegation) + apps-source.json LIVE status ("products Active: pro_monthly $4.99 sub, scan packs $3.99/$9.99/$19.99") + the shipped core's own billing surface (BillingBridge.buyPro/buyPack against exactly those product IDs, with $4.99/$3.99/$9.99/$19.99 fallbacks in the asset). The generic $0.99 `pro_unlock` expectation does not apply to this app. StoreKit product IDs are fleet-prefixed (RowOnce/CardOnce pattern): `scanonce_pro_monthly`, `scanonce_scan_pack_25`, `scanonce_scan_pack_100`, `scanonce_scan_pack_300`; the core only ever sees the Android IDs.
- Capacitor 7.6.11 + SPM project scaffolded (`cap add ios --packagemanager SPM`; `cap sync ios` clean), iPhone only (TARGETED_DEVICE_FAMILY = 1), deployment target iOS 15.0 (pbxproj + CapApp-SPM Package.swift both 15), version 1.0.0 (1). www/ = the shipped core with the iOS cuts below (iOS www SHA-256 `14ef69d1…`, 130,613 B).
- iOS cuts (iOS copy ONLY): promo-code entry fully REMOVED — the Pro-screen promo card (input + Apply button + listeners), PROMO_SALT/PROMO_HASHES + the in-page SHA-256 (`sha256hex`, promo-only — its only caller was applyPromo), applyPromo + the promo guard helpers (getPromo/setPromo/getGuard/setGuard), the promo entitlement write in `backupPayload()`, and the promo re-grant in `doRestore()` (an Android backup's promo entitlement is still shape-validated but never applied on iOS). `promoActive()` is pinned to `false` (purchase-only entitlement; the More-screen button that opened the Pro screen via the promo entry is relabelled "Pro & scan packs" and keeps its navigation). Satisfies Jim's 2026-12-02 ruling. Store wording: all 16 "Google Play" strings → "App Store" equivalents (incl. the Guide's cancel sentence and the erase sheet's subscription line; 0 "Google Play" and 0 standalone "Play" billing references remain). All 3 inline scripts pass `node --check`; div/section tags balanced.
- Native bridge: ScanOnceBridgePlugin.swift + StoreKitManager.swift — fleet contract modeled on RowOnce/CardOnce: BillingBridge {getState, refresh, buyPro, buyPack(productId), restore} via StoreKit 2 (the exact Android method surface — this core has no single `buy()`), state pushed through `window.__onBilling` as a JSON string in the Android shape ({status, proOwned, proPrice, packPrices{Android IDs}, debug}); pack purchases are finished natively and then credited through `window.__onPack("<android id>")`, mirroring the Android consume-then-credit contract (unfinished pack transactions are re-credited on refresh, like Android's unconsumed-pack path; each transaction credits at most once per session). AndroidBridge {saveTextFile, saveBlob(b64, name), setSubScreen, openExternal} — blob-anchor downloads intercepted by a document-start shim mirroring the Android shell's BLOB_SHIM (CSV export/backup path → share sheet), openExternal → UIApplication.open (http/https only, 'ok'/'badurl' JS contract preserved), safe-area insets pushed through `window.__setInsets`. Camera/document surface: the core's photo entry is `<input type="file" capture="environment">` (+ a plain image-picker input for restore/photos) — on Android it runs through WebChromeClient.onShowFileChooser; WKWebView presents the equivalent iOS chooser (Camera via UIImagePickerController / Photo Library via PHPicker) natively, gated by NSCameraUsageDescription + NSPhotoLibraryUsageDescription in Info.plist (on-device-only wording). No custom capture bridge exists on either platform. ViewController registers the plugin; Main.storyboard class set accordingly; alternate icons declared in Info.plist.
- Icons: real 1024 icon rendered from the Play icon-512 (design/icon-1024.png, alpha flattened to RGB) + 2 hue-variant alternates (AppIconAlt1 +50°, AppIconAlt2 +110°) baked into the binary + branded splash (app dark `#0B1017` — the Android shell's status-bar color — + centered icon, 2732×2732).
- Bundle ID registered via ASC API: com.mergifystudios.scanonce (internal ID 99U434U8CQ). Profile "ScanOnce App Store" d5c791ac-1057-4542-b067-d613661c4135 (ACTIVE), saved 0600 in the apple goal hidden_files (ScanOnce-App-Store.mobileprovision). Fleet Apple Distribution cert H6W82FWTPQ.
- GitHub repo merg357/scanonce-ios created (private) via the GitHub API and main pushed (initial commit a383443, 34 files, node_modules excluded). CI workflow adapted from RowOnce's (profile name/UUID + bundle ID + archive name swapped). 7 CI secrets set (same set as the sibling port repos: ASC_API_KEY_ID, ASC_API_ISSUER_ID, ASC_API_KEY_P8, ASC_TEAM_ID, BUILD_CERTIFICATE_BASE64, P12_PASSWORD, BUILD_PROVISION_PROFILE_BASE64). Compile-proof CI SUCCESS — run 48980627039.
- Listing pack prepared from the on-disk Play listing record: appstore/listing.md (name "ScanOnce: Card Scanner", subtitle "Card values from sold listings", full description incl. the sample-data disclosure line and the subscription auto-renewal terms + standard-EULA URL the subscription requires, keywords, Data Not Collected, privacy URL https://mergifystudios.com/scanonce/privacy.html). The Play v1.1 document-mode section is excluded (not in the shipped v1.0.0 core).

## Open items (next step)
1. ASC app record (web UI only — known blocked via API) → re-base the port on the Android v1.4 pro_unlock core → create ONE StoreKit product (`scanonce_pro_unlock`, $0.99 non-consumable — NO subscription group, NO packs; see the 2026-12-20 ruling at the top of this file) → signed build → TestFlight → screenshots/metadata → submit.

## 2026-12-29 — RE-BASED on Android v1.6.0 + UNLOCKED rebuild ($1.99 paid-upfront)

- RE-BASE: www/ is now the filed Android **v1.6.0 (vc7)** core — asset
  extracted from the signed v1.6 AAB (`base/assets/index.html`, 188,795 B,
  SHA-256 `5db14cfb…` == the BUILD-RECORD.md in-APK/in-AAB asset hash).
  Supersedes the v1.0.0 core staged 2026-12-12. v1.6 carries the v1.4
  pro_unlock conversion shape plus document mode, your-own-comps,
  duplicates/trade list and collection summary share.
- UNLOCKED transform (run-20261229-portpush/transform-scanonce.py,
  exact-match asserted): isPro pinned true; renderPro rewritten as a Full
  Edition screen; buy/restore buttons, bindings and purchase branches
  deleted together; `__onBilling`/`__onPack` stubbed no-ops;
  billingRefresh no-op; plan line + scan-credit line pinned to Full
  Edition copy; home Free-vs-Pro table rewritten "Everything is
  included"; Guide "Scans and Pro" paragraph rewritten; erase-sheet
  Play-subscription sentence cut. NO paywall, NO IAP in the binary.
- PROMO CUT (Jim's 2026-12-02 ruling, re-applied to the new core):
  More-screen promo button + binding removed, Pro-screen promo card
  removed, applyPromo + PROMO_SALT/PROMO_HASHES + the SHA-256 helper
  block deleted, backup promo-entitlement write and restore re-grant
  deleted, promoActive() pinned false. Post-transform greps: 0 hits for
  promo entry surfaces, BillingBridge.buy/restore/refresh, pro_unlock,
  pro_monthly, "Google Play" (all → "App Store"), "$0.99".
- HONESTY: SAMPLE DATA lines preserved verbatim (count 14 before/after,
  asserted in the transform); values-are-estimates line kept.
- NATIVE: bridge gained the v1.6 core's two missing surfaces —
  AndroidBridge.copyText (UIPasteboard) and ReviewBridge.requestReview
  (SKStoreReviewController, RecipeKeeper pattern, reports via
  __onReviewResult(true)). StoreKit billing methods remain in the plugin
  but are unreachable from the unlocked core.
- VERSION: MARKETING_VERSION 1.6.0, CURRENT_PROJECT_VERSION 2. Repo
  verified PUBLIC + 7/7 CI secrets present (GitHub API, 2026-12-29).
- LISTING: appstore/listing.md rewritten from the filed Android listing
  at $1.99 paid-upfront/no IAP (name "ScanOnce: Sports Card Scanner",
  subtitle "Card values from sold listings", desc 3,994 chars,
  privacy https://mergifystudios.com/scanonce/privacy.html — live 200).
- SUBMITTED 2026-12-29: ASC record 6853664152 created via iris; signed run
  52531636583 SUCCESS; build 2 (1029d342) VALID, upload-verified
  (warnings-only mail, zero "Action needed"); $1.99 price read back, 175
  territories, 9 screenshots, 2.1 pack in review notes, App Privacy
  published Data Not Collected, medical false, China x2
  COLLECTED_VERIFY_NOT_NECESSARY; reviewSubmission → WAITING_FOR_REVIEW.
