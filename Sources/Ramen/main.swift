import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let modeController = ModeController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let trusted = WindowAX.requestTrustIfNeeded()
        NSLog("Ramen: launched (accessibility trusted: %@)", trusted ? "true" : "false")
        registerLoginItemIfNeeded()
        modeController.start()
    }

    private func registerLoginItemIfNeeded() {
        let service = SMAppService.mainApp
        guard service.status != .enabled else { return }
        do {
            try service.register()
            NSLog("Ramen: registered login item")
        } catch {
            NSLog("Ramen: failed to register login item: %@", error.localizedDescription)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
