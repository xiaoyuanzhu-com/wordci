import Foundation
import AppKit
@preconcurrency import Carbon.HIToolbox

/// Registers a single global hotkey (⌥⇧L by default) that fires `onFire`
/// on the main actor whenever the combination is pressed anywhere on the system.
///
/// Uses Carbon `RegisterEventHotKey` — still the only stable way to listen
/// for global hotkeys on macOS without bundling a private TCC entitlement.
@MainActor
final class HotkeyManager {
    static let shared = HotkeyManager()

    /// Called on the main actor each time the hotkey fires.
    var onFire: (@MainActor () -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    // ⌥⇧L
    private let keyCode: UInt32 = UInt32(kVK_ANSI_L)
    private let modifiers: UInt32 = UInt32(optionKey | shiftKey)
    // 4-char OSType "wrdc" — just a tag; doesn't need to be meaningful to the OS.
    private let hotKeyID = EventHotKeyID(signature: OSType(0x77726463), id: 1)

    private init() {}

    func register() {
        guard hotKeyRef == nil else { return }

        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        var handlerRef: EventHandlerRef?
        let handlerStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            hotkeyEventHandler,
            1,
            &eventSpec,
            selfPtr,
            &handlerRef
        )
        guard handlerStatus == noErr else {
            NSLog("wordci: InstallEventHandler failed: \(handlerStatus)")
            return
        }
        eventHandler = handlerRef

        var ref: EventHotKeyRef?
        let registerStatus = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        if registerStatus == noErr {
            hotKeyRef = ref
        } else {
            NSLog("wordci: RegisterEventHotKey failed: \(registerStatus)")
        }
    }

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let handler = eventHandler {
            RemoveEventHandler(handler)
            eventHandler = nil
        }
    }

    fileprivate func fire() {
        onFire?()
    }
}

/// C-callable event handler. We recover `HotkeyManager` from `userData` and
/// hop back to the main actor to invoke `onFire`.
private func hotkeyEventHandler(
    nextHandler: EventHandlerCallRef?,
    event: EventRef?,
    userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let userData else { return noErr }
    let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
    Task { @MainActor in
        manager.fire()
    }
    return noErr
}
