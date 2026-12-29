import Foundation
import UIKit
import WebKit
import Capacitor
import StoreKit

/// ScanOnceBridgePlugin — iOS counterpart of the Android shell's native
/// surface for ScanOnce (MainActivity.java): `BillingBridge` (Play Billing
/// 8.3.0: subscription pro_monthly + consumable scan packs) + `AndroidBridge`
/// (setSubScreen back-navigation signal + saveTextFile / saveBlob /
/// openExternal). A document-start user script defines both objects with the
/// exact JS-facing names/signatures the shipped web core calls; StoreKit 2
/// backs billing (see StoreKitManager for the product set and the
/// fleet-prefixed StoreKit IDs), state is pushed through `window.__onBilling`
/// as a JSON string in the Android shape, and pack credits are pushed through
/// `window.__onPack` with the Android product id, exactly like the Android
/// consume-then-credit flow.
/// Blob-anchor downloads (the core's dl() export path — CSV export + backup)
/// are intercepted exactly like the Android shell's BLOB_SHIM and routed to
/// the share sheet via saveBlob. Safe-area insets are pushed through
/// `window.__setInsets`, mirroring the Android shell's transport.
/// Camera: the core's photo surface is `<input type="file"
/// capture="environment">` (card scan) + a plain image picker input — on
/// Android these run through WebChromeClient.onShowFileChooser; WKWebView
/// presents the equivalent iOS file chooser (Camera via
/// UIImagePickerController / Photo Library via PHPicker) natively, gated by
/// the NSCameraUsageDescription + NSPhotoLibraryUsageDescription strings in
/// Info.plist. No custom capture bridge exists on either platform.
/// The core's promo-code entry is cut from the iOS copy (Jim's 2026-12-02
/// ruling: promo-code entry never ships on iOS), so the promo grant path has
/// no writer on this platform.
@objc(ScanOnceBridgePlugin)
public class ScanOnceBridgePlugin: CAPPlugin, CAPBridgedPlugin {

    public let identifier = "ScanOnceBridgePlugin"
    public let jsName = "ScanOnceBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "billingRefresh", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingBuyPro", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingBuyPack", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingRestore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "saveTextFile", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "saveBlob", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openExternal", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "copyText", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestReview", returnType: CAPPluginReturnPromise)
    ]

    private static let shimJS = #"""
(function(){
  if (window.BillingBridge) return;
  function plugin(){ return window.Capacitor && window.Capacitor.Plugins && window.Capacitor.Plugins.ScanOnceBridge; }
  function callNative(name, opts){ var p = plugin(); if (p && p[name]) { try { var r = p[name](opts || {}); if (r && r.catch) r.catch(function(){}); } catch(e){} } }
  window.__soBillingState = '';
  window.BillingBridge = {
    getState: function(){ callNative('billingRefresh', {}); return window.__soBillingState || ''; },
    refresh: function(){ callNative('billingRefresh', {}); },
    buyPro: function(){ callNative('billingBuyPro', {}); },
    buyPack: function(productId){ callNative('billingBuyPack', {productId: productId || ''}); },
    restore: function(){ callNative('billingRestore', {}); }
  };
  window.ReviewBridge = {
    requestReview: function(){ callNative('requestReview', {}); }
  };
  window.AndroidBridge = {
    copyText: function(text){ callNative('copyText', {text: text || ''}); },
    saveTextFile: function(name, content){ callNative('saveTextFile', {name: name || 'scanonce-export.txt', content: content || ''}); },
    saveBlob: function(b64, name){ callNative('saveBlob', {base64: b64 || '', name: name || 'scanonce-export.txt'}); },
    setSubScreen: function(sub){ window.__soSubScreen = sub; },
    openExternal: function(url){
      var u = (url || '').trim();
      var low = u.toLowerCase();
      if (low.indexOf('http://') !== 0 && low.indexOf('https://') !== 0) return 'badurl';
      callNative('openExternal', {url: u});
      return 'ok';
    }
  };
  // Blob-download shim — mirrors the Android shell's BLOB_SHIM exactly:
  // intercept <a download> clicks on blob: URLs and hand the bytes to native.
  function blobToB64(blob, cb){ var r = new FileReader(); r.onload = function(){ cb((r.result || '').split(',')[1] || ''); }; r.readAsDataURL(blob); }
  document.addEventListener('click', function(e){
    var a = e.target && e.target.closest ? e.target.closest('a[download]') : null;
    if (!a) return;
    var href = a.getAttribute('href') || '';
    if (href.indexOf('blob:') === 0) {
      e.preventDefault();
      fetch(href).then(function(r){ return r.blob(); }).then(function(b){
        blobToB64(b, function(b64){ try { window.AndroidBridge.saveBlob(b64, a.getAttribute('download') || 'scanonce-export.txt'); } catch(x){} });
      }).catch(function(){});
    }
  }, true);
  // Safe-area insets -> the page's __setInsets transport (Android parity).
  function probeInsets(){ try {
    var d = document.createElement('div');
    d.style.cssText = 'position:fixed;top:0;left:0;width:0;visibility:hidden;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)';
    (document.documentElement || document.body).appendChild(d);
    var cs = getComputedStyle(d);
    var t = parseFloat(cs.paddingTop) || 0, b = parseFloat(cs.paddingBottom) || 0;
    d.remove();
    if (window.__setInsets) window.__setInsets(Math.round(t), Math.round(b));
  } catch(e){} }
  document.addEventListener('DOMContentLoaded', function(){ probeInsets(); setTimeout(probeInsets, 600); });
  window.addEventListener('resize', probeInsets);
})();
"""#

    private let store = StoreKitManager()

    override public func load() {
        if let webView = bridge?.webView {
            webView.configuration.userContentController.addUserScript(
                WKUserScript(source: ScanOnceBridgePlugin.shimJS, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        store.onState = { [weak self] json in self?.pushBilling(json) }
        store.onPack = { [weak self] pid in self?.pushPack(pid) }
        store.onToast = { [weak self] msg in self?.toast(msg) }
        store.refresh()
        NotificationCenter.default.addObserver(self, selector: #selector(appDidBecomeActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        for delay in [2.0, 5.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                self.pushBilling(self.store.stateJSON())
            }
        }
    }

    @objc private func appDidBecomeActive() {
        store.refresh()
        eval("window.__onNativeResume&&window.__onNativeResume()")
    }

    private func eval(_ js: String) {
        DispatchQueue.main.async { [weak self] in
            self?.bridge?.webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func jsStringLiteral(_ s: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [s]),
              let arr = String(data: data, encoding: .utf8),
              arr.count >= 2 else { return "\"\"" }
        return String(arr.dropFirst().dropLast())
    }

    private func pushBilling(_ json: String) {
        eval("window.__soBillingState=\(jsStringLiteral(json));window.__onBilling&&window.__onBilling(\(jsStringLiteral(json)))")
    }

    private func pushPack(_ productId: String) {
        eval("window.__onPack&&window.__onPack(\(jsStringLiteral(productId)))")
    }

    private func toast(_ msg: String) {
        eval("window.toast&&window.toast(\(jsStringLiteral(msg)))")
    }

    @objc func billingRefresh(_ call: CAPPluginCall) { store.refresh(); call.resolve() }
    @objc func billingBuyPro(_ call: CAPPluginCall) { store.buyPro(); call.resolve() }
    @objc func billingBuyPack(_ call: CAPPluginCall) {
        store.buyPack(androidID: call.getString("productId") ?? "")
        call.resolve()
    }
    @objc func billingRestore(_ call: CAPPluginCall) { store.restore(); call.resolve() }

    @objc func copyText(_ call: CAPPluginCall) {
        UIPasteboard.general.string = call.getString("text") ?? ""
        call.resolve()
    }

    // Play In-App Review parity: SKStoreReviewController. Like the Android
    // API, it gives no signal about what the user did — we report that the
    // request was made through __onReviewResult(true).
    @objc func requestReview(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            if let scene = self?.bridge?.viewController?.view.window?.windowScene {
                SKStoreReviewController.requestReview(in: scene)
            }
            self?.eval("window.__onReviewResult&&window.__onReviewResult(true)")
        }
        call.resolve()
    }

    private func presentShare(items: [Any], _ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let vc = self?.bridge?.viewController else { call.resolve(); return }
            let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
            if let pop = activity.popoverPresentationController {
                pop.sourceView = vc.view
                pop.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 0, height: 0)
            }
            vc.present(activity, animated: true, completion: nil)
            call.resolve()
        }
    }

    @objc func saveTextFile(_ call: CAPPluginCall) {
        let name = call.getString("name") ?? "scanonce-export.txt"
        let content = call.getString("content") ?? ""
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            presentShare(items: [url], call)
        } catch {
            presentShare(items: [content], call)
        }
    }

    @objc func saveBlob(_ call: CAPPluginCall) {
        let name = call.getString("name") ?? "scanonce-export.txt"
        let base64 = call.getString("base64") ?? ""
        guard let data = Data(base64Encoded: base64) else {
            presentShare(items: [base64], call)
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            presentShare(items: [url], call)
        } catch {
            call.resolve()
        }
    }

    @objc func openExternal(_ call: CAPPluginCall) {
        let raw = (call.getString("url") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let low = raw.lowercased()
        guard (low.hasPrefix("http://") || low.hasPrefix("https://")), let url = URL(string: raw) else {
            call.resolve()
            return
        }
        DispatchQueue.main.async {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        call.resolve()
    }
}
