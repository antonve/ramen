import AppKit
import ApplicationServices

enum WindowAX {
    static func isTrusted() -> Bool {
        AXIsProcessTrusted()
    }

    @discardableResult
    static func requestTrustIfNeeded() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    static func focusedWindow() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)

        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedWindowAttribute as CFString,
            &value
        )
        guard result == .success, let raw = value, CFGetTypeID(raw) == AXUIElementGetTypeID() else {
            return nil
        }
        return (raw as! AXUIElement)
    }

    static func frame(of window: AXUIElement) -> CGRect? {
        guard let origin = pointAttribute(kAXPositionAttribute, of: window),
              let size = sizeAttribute(kAXSizeAttribute, of: window) else {
            return nil
        }
        return CGRect(origin: origin, size: size)
    }

    static func setFrame(_ rect: CGRect, of window: AXUIElement) {
        let enhancedUI = "AXEnhancedUserInterface" as CFString
        var enhancedApp: AXUIElement?
        var pid: pid_t = 0
        if AXUIElementGetPid(window, &pid) == .success {
            let app = AXUIElementCreateApplication(pid)
            var value: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(app, enhancedUI, &value)
            if result == .success,
               let raw = value,
               CFGetTypeID(raw) == CFBooleanGetTypeID(),
               CFBooleanGetValue(raw as! CFBoolean) {
                _ = AXUIElementSetAttributeValue(app, enhancedUI, kCFBooleanFalse)
                enhancedApp = app
            }
        }
        defer {
            if let app = enhancedApp {
                _ = AXUIElementSetAttributeValue(app, enhancedUI, kCFBooleanTrue)
            }
        }

        var size = rect.size
        var origin = rect.origin

        if let sizeValue = AXValueCreate(.cgSize, &size) {
            _ = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        }
        if let posValue = AXValueCreate(.cgPoint, &origin) {
            _ = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posValue)
        }
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            _ = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        }
    }

    private static func pointAttribute(_ attribute: String, of element: AXUIElement) -> CGPoint? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        guard result == .success, let raw = value, CFGetTypeID(raw) == AXValueGetTypeID() else {
            return nil
        }
        let axValue = raw as! AXValue
        var point = CGPoint.zero
        guard AXValueGetValue(axValue, .cgPoint, &point) else { return nil }
        return point
    }

    private static func sizeAttribute(_ attribute: String, of element: AXUIElement) -> CGSize? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        guard result == .success, let raw = value, CFGetTypeID(raw) == AXValueGetTypeID() else {
            return nil
        }
        let axValue = raw as! AXValue
        var size = CGSize.zero
        guard AXValueGetValue(axValue, .cgSize, &size) else { return nil }
        return size
    }
}
