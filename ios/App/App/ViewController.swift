import UIKit
import Capacitor

/// Bridge view controller for ScanOnce. Registers the app-local
/// ScanOnceBridgePlugin plugin before the page loads.
class ViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(ScanOnceBridgePlugin())
    }
}
