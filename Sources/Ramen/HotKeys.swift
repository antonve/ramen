import Carbon
import Foundation

enum HotKeyAction: UInt32 {
    case toggleMode = 1
    case leftThird
    case middleThird
    case rightThird
    case topThird
    case middleRowThird
    case bottomThird
    case leftHalf
    case rightHalf
    case topHalf
    case bottomHalf
    case fillSpace
    case fillTab
    case nudgeLeft
    case nudgeRight
    case nudgeUp
    case nudgeDown
    case restore
    case escape

    var binding: (keyCode: Int, modifiers: Int) {
        switch self {
        case .toggleMode: return (kVK_ANSI_E, cmdKey | optionKey)  // ⌥⌘E survives a ⌘⇄⌥ swap (e.g. Karabiner on PC keyboards)
        case .leftThird: return (kVK_ANSI_1, 0)
        case .middleThird: return (kVK_ANSI_2, 0)
        case .rightThird: return (kVK_ANSI_3, 0)
        case .topThird: return (kVK_ANSI_1, shiftKey)
        case .middleRowThird: return (kVK_ANSI_2, shiftKey)
        case .bottomThird: return (kVK_ANSI_3, shiftKey)
        case .leftHalf: return (kVK_LeftArrow, cmdKey)
        case .rightHalf: return (kVK_RightArrow, cmdKey)
        case .topHalf: return (kVK_UpArrow, cmdKey)
        case .bottomHalf: return (kVK_DownArrow, cmdKey)
        case .fillSpace: return (kVK_Space, 0)
        case .fillTab: return (kVK_Tab, 0)
        case .nudgeLeft: return (kVK_LeftArrow, 0)
        case .nudgeRight: return (kVK_RightArrow, 0)
        case .nudgeUp: return (kVK_UpArrow, 0)
        case .nudgeDown: return (kVK_DownArrow, 0)
        case .restore: return (kVK_Return, 0)
        case .escape: return (kVK_Escape, 0)
        }
    }

    static let modeActions: [HotKeyAction] = [
        .leftThird, .middleThird, .rightThird,
        .topThird, .middleRowThird, .bottomThird,
        .leftHalf, .rightHalf, .topHalf, .bottomHalf,
        .fillSpace, .fillTab,
        .nudgeLeft, .nudgeRight, .nudgeUp, .nudgeDown,
        .restore, .escape,
    ]
}

final class HotKeyManager {
    private static let signature: OSType = 0x52414D4E // "RAMN"

    private let onAction: (HotKeyAction, _ pressed: Bool) -> Void
    private var eventHandlerRef: EventHandlerRef?
    private var toggleHotKeyRef: EventHotKeyRef?
    private var modeHotKeyRefs: [EventHotKeyRef] = []

    init(onAction: @escaping (HotKeyAction, _ pressed: Bool) -> Void) {
        self.onAction = onAction
        installHandler()
        toggleHotKeyRef = register(.toggleMode)
    }

    func registerModeHotKeys() {
        guard modeHotKeyRefs.isEmpty else { return }
        for action in HotKeyAction.modeActions {
            if let ref = register(action) {
                modeHotKeyRefs.append(ref)
            }
        }
    }

    func unregisterModeHotKeys() {
        for ref in modeHotKeyRefs {
            _ = UnregisterEventHotKey(ref)
        }
        modeHotKeyRefs.removeAll()
    }

    private func installHandler() {
        var eventSpecs = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        let userData = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData -> OSStatus in
                guard let event, let userData else {
                    return OSStatus(eventNotHandledErr)
                }
                let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                return manager.handle(event: event)
            },
            eventSpecs.count,
            &eventSpecs,
            userData,
            &eventHandlerRef
        )
        if status != noErr {
            NSLog("Ramen: InstallEventHandler failed with status %d", status)
        }
    }

    private func register(_ action: HotKeyAction) -> EventHotKeyRef? {
        let binding = action.binding
        let hotKeyID = EventHotKeyID(signature: Self.signature, id: action.rawValue)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(binding.keyCode),
            UInt32(binding.modifiers),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        if status != noErr {
            NSLog("Ramen: RegisterEventHotKey failed for %@ (status %d)", String(describing: action), status)
            return nil
        }
        return ref
    }

    private func handle(event: EventRef) -> OSStatus {
        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            event,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )
        guard status == noErr,
              hotKeyID.signature == Self.signature,
              let action = HotKeyAction(rawValue: hotKeyID.id) else {
            return OSStatus(eventNotHandledErr)
        }
        onAction(action, GetEventKind(event) == UInt32(kEventHotKeyPressed))
        return noErr
    }
}
