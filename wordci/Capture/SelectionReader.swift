import Foundation
import AppKit
@preconcurrency import ApplicationServices

/// Pulls the currently-selected text from the focused UI element of the
/// frontmost non-wordci app, via the Accessibility API.
@MainActor
enum SelectionReader {
    /// Returns the selected text (trimmed), or `nil` if AX isn't granted, there
    /// is no selection, or the selection is empty.
    static func readSelection() -> String? {
        guard PermissionsChecker.hasAccessibility else { return nil }

        let selfBundle = Bundle.main.bundleIdentifier
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier != selfBundle else {
            return nil
        }

        let appRef = AXUIElementCreateApplication(app.processIdentifier)

        var focusedRef: CFTypeRef?
        let focusedErr = AXUIElementCopyAttributeValue(
            appRef,
            kAXFocusedUIElementAttribute as CFString,
            &focusedRef
        )
        guard focusedErr == .success, let focused = focusedRef else { return nil }
        let focusedElement = focused as! AXUIElement // swiftlint:disable:this force_cast

        var selectedRef: CFTypeRef?
        let selectedErr = AXUIElementCopyAttributeValue(
            focusedElement,
            kAXSelectedTextAttribute as CFString,
            &selectedRef
        )
        guard selectedErr == .success, let text = selectedRef as? String else {
            return nil
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
