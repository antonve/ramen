import AppKit
import ApplicationServices
import RamenCore

final class ModeController {
    private static let idleTimeout: TimeInterval = 3.0

    private let hud = HUD()
    private var hotKeys: HotKeyManager?
    private var activeWindow: AXUIElement?
    private var idleTimer: Timer?
    // shortcut: entries are never evicted for closed windows; prune on app termination if memory ever matters.
    private var originalFrames: [AXUIElement: CGRect] = [:]

    func start() {
        hotKeys = HotKeyManager { [weak self] action in
            self?.handle(action)
        }
    }

    private func handle(_ action: HotKeyAction) {
        NSLog("Ramen: hotkey %@", String(describing: action))

        if action == .toggleMode {
            if activeWindow != nil {
                exitMode(reason: "toggle")
            } else {
                enterMode()
            }
            return
        }

        guard let window = activeWindow else { return }

        switch action {
        case .toggleMode:
            break
        case .escape:
            exitMode(reason: "escape")
        case .restore:
            if let original = originalFrames[window] {
                WindowAX.setFrame(original, of: window)
            }
            exitMode(reason: "restore")
        case .leftThird:
            apply(layout: .leftThird, to: window)
        case .middleThird:
            apply(layout: .middleThird, to: window)
        case .rightThird:
            apply(layout: .rightThird, to: window)
        case .topThird:
            apply(layout: .topThird, to: window)
        case .middleRowThird:
            apply(layout: .middleRowThird, to: window)
        case .bottomThird:
            apply(layout: .bottomThird, to: window)
        case .leftHalf:
            apply(layout: .leftHalf, to: window)
        case .rightHalf:
            apply(layout: .rightHalf, to: window)
        case .topHalf:
            apply(layout: .topHalf, to: window)
        case .bottomHalf:
            apply(layout: .bottomHalf, to: window)
        case .fillSpace, .fillTab:
            apply(layout: .fill, to: window)
        case .nudgeLeft:
            applyNudge(dx: -1, dy: 0, to: window)
        case .nudgeRight:
            applyNudge(dx: 1, dy: 0, to: window)
        case .nudgeUp:
            applyNudge(dx: 0, dy: -1, to: window)
        case .nudgeDown:
            applyNudge(dx: 0, dy: 1, to: window)
        }
    }

    private func enterMode() {
        guard WindowAX.isTrusted() else {
            NSLog("Ramen: accessibility permission not granted")
            NSSound.beep()
            return
        }
        guard let window = WindowAX.focusedWindow(),
              let currentFrame = WindowAX.frame(of: window),
              let (screen, _) = screenInfo(for: currentFrame) else {
            NSLog("Ramen: no focused window")
            NSSound.beep()
            return
        }

        activeWindow = window
        hotKeys?.registerModeHotKeys()
        hud.show(on: screen)
        resetIdleTimer()
    }

    private func exitMode(reason: String) {
        idleTimer?.invalidate()
        idleTimer = nil
        activeWindow = nil
        hotKeys?.unregisterModeHotKeys()
        hud.hide()
        NSLog("Ramen: exited mode (%@)", reason)
    }

    private func resetIdleTimer() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(
            withTimeInterval: Self.idleTimeout,
            repeats: false
        ) { [weak self] _ in
            self?.exitMode(reason: "timeout")
        }
    }

    private func apply(layout: Layout, to window: AXUIElement) {
        guard let currentFrame = WindowAX.frame(of: window),
              let (_, visibleAX) = screenInfo(for: currentFrame) else {
            NSSound.beep()
            exitMode(reason: "missing window")
            return
        }
        rememberOriginalFrameIfNeeded(currentFrame, for: window)
        let target = frame(for: layout, in: visibleAX)
        WindowAX.setFrame(target, of: window)
        resetIdleTimer()
    }

    private func applyNudge(dx: Int, dy: Int, to window: AXUIElement) {
        guard let currentFrame = WindowAX.frame(of: window),
              let (currentScreen, visibleAX) = screenInfo(for: currentFrame) else {
            NSSound.beep()
            exitMode(reason: "missing window")
            return
        }
        rememberOriginalFrameIfNeeded(currentFrame, for: window)
        let primaryHeight = NSScreen.screens.first?.frame.maxY ?? 0
        let displays: [Display] = NSScreen.screens.map {
            (flipY($0.frame, primaryHeight: primaryHeight), flipY($0.visibleFrame, primaryHeight: primaryHeight))
        }
        let target = nudge(currentFrame, dx: dx, dy: dy, in: visibleAX, displays: displays)
        WindowAX.setFrame(target, of: window)
        // Read back: an app can refuse the move, and the HUD should stay with the window.
        let landed = WindowAX.frame(of: window) ?? target
        if let (newScreen, _) = screenInfo(for: landed), newScreen != currentScreen {
            hud.show(on: newScreen)
        }
        resetIdleTimer()
    }

    private func rememberOriginalFrameIfNeeded(_ currentFrame: CGRect, for window: AXUIElement) {
        if originalFrames[window] == nil {
            originalFrames[window] = currentFrame
        }
    }

    private func screenInfo(for windowFrameAX: CGRect) -> (screen: NSScreen, visibleAX: CGRect)? {
        let screens = NSScreen.screens
        guard let primary = screens.first else { return nil }
        let primaryHeight = primary.frame.maxY

        let axScreenFrames = screens.map { flipY($0.frame, primaryHeight: primaryHeight) }
        let chosen: NSScreen
        if let index = bestScreenIndex(for: windowFrameAX, screenFrames: axScreenFrames) {
            chosen = screens[index]
        } else if let main = NSScreen.main {
            chosen = main
        } else {
            chosen = primary
        }

        let visibleAX = flipY(chosen.visibleFrame, primaryHeight: primaryHeight)
        return (chosen, visibleAX)
    }
}
