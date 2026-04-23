import Foundation
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

enum ScreenshotError: Error, CustomStringConvertible {
    case noFrontmostApp
    case noKeyWindow
    case captureFailed
    case writeFailed(Error)
    case noPermission

    var description: String {
        switch self {
        case .noFrontmostApp:   "No frontmost non-wordci app found"
        case .noKeyWindow:      "Frontmost app has no visible key window"
        case .captureFailed:    "CGWindowListCreateImage returned nil"
        case .writeFailed(let e): "Failed to write PNG: \(e)"
        case .noPermission:     "Screen Recording permission not granted"
        }
    }
}

/// Captures the frontmost (non-self) app's key window to a PNG under
/// `StorePaths.screenshotsDir`.
@MainActor
enum ScreenshotService {
    /// Snapshots the active window and writes a PNG named `<id>.png`.
    /// Returns the relative filename (to be stored in `Lookup.screenshotRelPath`).
    static func captureFrontmostWindow(id: UUID) throws -> String {
        guard PermissionsChecker.hasScreenRecording else {
            PermissionsChecker.requestScreenRecording()
            throw ScreenshotError.noPermission
        }

        guard let app = frontmostNonSelfApp() else {
            throw ScreenshotError.noFrontmostApp
        }

        guard let windowID = keyWindowID(forPID: app.processIdentifier) else {
            throw ScreenshotError.noKeyWindow
        }

        let options: CGWindowImageOption = [.boundsIgnoreFraming, .bestResolution]
        guard let cgImage = CGWindowListCreateImage(
            .null,
            .optionIncludingWindow,
            windowID,
            options
        ) else {
            throw ScreenshotError.captureFailed
        }

        try StorePaths.ensureDirectories()
        let filename = "\(id.uuidString).png"
        let url = StorePaths.screenshotsDir.appendingPathComponent(filename)

        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw ScreenshotError.captureFailed
        }
        CGImageDestinationAddImage(dest, cgImage, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw ScreenshotError.captureFailed
        }
        return filename
    }

    // MARK: - Helpers

    /// The frontmost running app whose bundle id is not our own. Returns nil if
    /// the only visible app is wordci (e.g. the popover has somehow become key).
    private static func frontmostNonSelfApp() -> NSRunningApplication? {
        let selfBundle = Bundle.main.bundleIdentifier
        if let front = NSWorkspace.shared.frontmostApplication,
           front.bundleIdentifier != selfBundle {
            return front
        }
        return NSWorkspace.shared.runningApplications.first { app in
            app.activationPolicy == .regular &&
            app.bundleIdentifier != selfBundle &&
            app.isFinishedLaunching
        }
    }

    /// The CGWindowID of the topmost normal-layer on-screen window belonging to `pid`.
    private static func keyWindowID(forPID pid: pid_t) -> CGWindowID? {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let raw = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }
        for window in raw {
            let ownerPID = (window[kCGWindowOwnerPID as String] as? Int32) ?? 0
            let layer = (window[kCGWindowLayer as String] as? Int) ?? 0
            guard ownerPID == pid, layer == 0 else { continue }
            if let id = window[kCGWindowNumber as String] as? CGWindowID {
                return id
            }
        }
        return nil
    }
}
