import Foundation
import AppKit
@preconcurrency import ApplicationServices

/// Information about the frontmost app and document at capture time.
struct SourceInfo: Sendable {
    var app: String
    var bundleId: String
    var url: String?
    var title: String?
}

@MainActor
enum SourceInspector {
    /// Snapshots the frontmost (non-wordci) app, best-effort URL + title.
    /// Returns `nil` if the only thing in front is ourselves.
    static func currentSource() -> SourceInfo? {
        let selfBundle = Bundle.main.bundleIdentifier
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier != selfBundle else {
            return nil
        }

        let info = SourceInfo(
            app: app.localizedName ?? "(unknown)",
            bundleId: app.bundleIdentifier ?? "unknown",
            url: axURL(forPID: app.processIdentifier),
            title: axWindowTitle(forPID: app.processIdentifier)
        )
        return info
    }

    /// Reads `AXDocument` / `AXURL` from the focused window if the app exposes
    /// it. Safari, Arc, Chrome etc. typically do; most native apps don't.
    private static func axURL(forPID pid: pid_t) -> String? {
        guard PermissionsChecker.hasAccessibility else { return nil }

        let appRef = AXUIElementCreateApplication(pid)
        var windowRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appRef, kAXFocusedWindowAttribute as CFString, &windowRef) == .success,
              let focused = windowRef else { return nil }
        let window = focused as! AXUIElement // swiftlint:disable:this force_cast

        // Try kAXDocumentAttribute (often a file:// or http(s):// URL string).
        var docRef: CFTypeRef?
        if AXUIElementCopyAttributeValue(window, kAXDocumentAttribute as CFString, &docRef) == .success,
           let s = docRef as? String, !s.isEmpty {
            return s
        }

        // Try kAXURLAttribute on the window (some apps expose this directly).
        var urlRef: CFTypeRef?
        if AXUIElementCopyAttributeValue(window, "AXURL" as CFString, &urlRef) == .success {
            if let url = urlRef as? URL { return url.absoluteString }
            if let s = urlRef as? String { return s }
        }

        return nil
    }

    private static func axWindowTitle(forPID pid: pid_t) -> String? {
        guard PermissionsChecker.hasAccessibility else { return nil }

        let appRef = AXUIElementCreateApplication(pid)
        var windowRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appRef, kAXFocusedWindowAttribute as CFString, &windowRef) == .success,
              let focused = windowRef else { return nil }
        let window = focused as! AXUIElement // swiftlint:disable:this force_cast

        var titleRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleRef) == .success,
              let title = titleRef as? String, !title.isEmpty else {
            return nil
        }
        return title
    }
}
