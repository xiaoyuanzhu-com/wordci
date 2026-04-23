import Foundation
import AppKit
@preconcurrency import ApplicationServices
import CoreGraphics

/// Checks + prompts for the two OS-level permissions wordci needs.
///
/// Accessibility — to read selected text and observe dictionary lookups.
/// Screen Recording — to capture the active window.
@MainActor
enum PermissionsChecker {
    /// Whether this process currently has Accessibility ("AX") access.
    static var hasAccessibility: Bool {
        // `false` means "don't show the system prompt on check".
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false] as CFDictionary
        return AXIsProcessTrustedWithOptions(opts)
    }

    /// Triggers the system-level "This app wants to control your computer"
    /// prompt. The user must still flip the switch manually in System Settings.
    @discardableResult
    static func requestAccessibility() -> Bool {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(opts)
    }

    /// Whether this process has Screen Recording / Screen Capture access.
    static var hasScreenRecording: Bool {
        CGPreflightScreenCaptureAccess()
    }

    /// Triggers the Screen Recording permission prompt. Returns the current
    /// state (will be `false` the first time until the user grants + relaunches).
    @discardableResult
    static func requestScreenRecording() -> Bool {
        CGRequestScreenCaptureAccess()
    }

    /// Opens the relevant System Settings pane for Accessibility.
    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Opens the relevant System Settings pane for Screen Recording.
    static func openScreenRecordingSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }
}
