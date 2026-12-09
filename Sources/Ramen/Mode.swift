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
    // Where each window settled after its last layout; apps that snap their size (Terminal) miss the exact target.
    private var placed: [AXUIElement: (layout: Layout, frame: CGRect)] = [:]
    // Digits (0...2) pressed and not yet released, from the ordered hotkey events; a slow resize can't reorder them.
    private var heldThirds: Set<Int> = []

    func start() {
        hotKeys = HotKeyManager { [weak self] action, pressed in
            self?.handle(action, pressed: pressed)
        }
    }

    private func handle(_ action: HotKeyAction, pressed: Bool) {
        if !pressed {
            if let third = Self.third(of: action) { heldThirds.remove(third) }
            return
        }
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
            apply(layout: heldSpan(from: 0, rows: false) ?? .leftThird, to: window)
        case .middleThird:
            apply(layout: heldSpan(from: 1, rows: false) ?? .middleThird, to: window)
        case .rightThird:
            apply(layout: heldSpan(from: 2, rows: false) ?? .rightThird, to: window)
        case .topThird:
            apply(layout: heldSpan(from: 0, rows: true) ?? .topThird, to: window)
        case .middleRowThird:
            apply(layout: heldSpan(from: 1, rows: true) ?? .middleRowThird, to: window)
        case .bottomThird:
            apply(layout: heldSpan(from: 2, rows: true) ?? .bottomThird, to: window)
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
        heldThirds.removeAll()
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
              let (currentScreen, visibleAX) = screenInfo(for: currentFrame) else {
            NSSound.beep()
            exitMode(reason: "missing window")
            return
        }
        rememberOriginalFrameIfNeeded(currentFrame, for: window)
        var visible = visibleAX
        var layout = layout
        // A half pressed again pushes the window to the next display, as the facing half.
        if let (dx, dy, landing) = crossing(for: layout),
           isPlaced(window, at: layout, frame: currentFrame, in: visibleAX),
           let next = adjacentDisplay(to: currentFrame, dx: dx, dy: dy, in: visibleAX, displays: displaysAX()) {
            visible = next
            layout = landing
        }
        let target = frame(for: layout, in: visible)
        WindowAX.setFrame(target, of: window)
        let landed = WindowAX.frame(of: window) ?? target
        placed[window] = (layout, landed)
        followHUD(from: currentScreen, to: landed)
        if visible != visibleAX, landed != target {
            // Apps size the window against the display it is leaving until the move settles; size it again after.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                WindowAX.setFrame(target, of: window)
                self?.placed[window] = (layout, WindowAX.frame(of: window) ?? target)
            }
        }
        resetIdleTimer()
    }

    /// The thirds between this digit and any other digit still held down, if one is.
    private func heldSpan(from third: Int, rows: Bool) -> Layout? {
        let held = heldThirds.subtracting([third])
        heldThirds.insert(third)
        guard let low = held.min(), let high = held.max() else { return nil }
        let thirds = min(third, low)...max(third, high)
        return rows ? .rows(thirds) : .columns(thirds)
    }

    private static func third(of action: HotKeyAction) -> Int? {
        switch action {
        case .leftThird, .topThird: return 0
        case .middleThird, .middleRowThird: return 1
        case .rightThird, .bottomThird: return 2
        default: return nil
        }
    }

    private func crossing(for layout: Layout) -> (dx: Int, dy: Int, landing: Layout)? {
        switch layout {
        case .leftHalf: return (-1, 0, .rightHalf)
        case .rightHalf: return (1, 0, .leftHalf)
        case .topHalf: return (0, -1, .bottomHalf)
        case .bottomHalf: return (0, 1, .topHalf)
        default: return nil
        }
    }

    private func isPlaced(_ window: AXUIElement, at layout: Layout, frame current: CGRect, in visible: CGRect) -> Bool {
        if let last = placed[window], last.layout == layout, last.frame == current { return true }
        let target = frame(for: layout, in: visible)
        return abs(current.minX - target.minX) <= 2 && abs(current.minY - target.minY) <= 2
            && abs(current.maxX - target.maxX) <= 2 && abs(current.maxY - target.maxY) <= 2
    }

    private func displaysAX() -> [Display] {
        let primaryHeight = NSScreen.screens.first?.frame.maxY ?? 0
        return NSScreen.screens.map {
            (flipY($0.frame, primaryHeight: primaryHeight), flipY($0.visibleFrame, primaryHeight: primaryHeight))
        }
    }

    // Read back the landed frame: an app can refuse a move, and the HUD should stay with the window.
    private func followHUD(from currentScreen: NSScreen, to landed: CGRect) {
        if let (newScreen, _) = screenInfo(for: landed), newScreen != currentScreen {
            hud.show(on: newScreen)
        }
    }

    private func applyNudge(dx: Int, dy: Int, to window: AXUIElement) {
        guard let currentFrame = WindowAX.frame(of: window),
              let (currentScreen, visibleAX) = screenInfo(for: currentFrame) else {
            NSSound.beep()
            exitMode(reason: "missing window")
            return
        }
        rememberOriginalFrameIfNeeded(currentFrame, for: window)
        let target = nudge(currentFrame, dx: dx, dy: dy, in: visibleAX, displays: displaysAX())
        WindowAX.setFrame(target, of: window)
        followHUD(from: currentScreen, to: WindowAX.frame(of: window) ?? target)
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
