import Foundation
import AppKit
@preconcurrency import ApplicationServices

/// Best-effort sentence extraction: reads the full text of the focused AX
/// element, finds where the selection/word is, and returns the enclosing
/// sentence. Returns `nil` on any failure — the screenshot is the fallback.
@MainActor
enum SentenceExtractor {
    /// Attempts to find the sentence containing `word`. Pass in `word` so we
    /// can also fall back to a text search when the AX selection range is
    /// unavailable.
    static func extractSentence(for word: String) -> String? {
        guard PermissionsChecker.hasAccessibility, !word.isEmpty else { return nil }

        let selfBundle = Bundle.main.bundleIdentifier
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier != selfBundle else { return nil }

        let appRef = AXUIElementCreateApplication(app.processIdentifier)
        var focusedRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appRef, kAXFocusedUIElementAttribute as CFString, &focusedRef) == .success,
              let focused = focusedRef else { return nil }
        let element = focused as! AXUIElement // swiftlint:disable:this force_cast

        // Read the full text the focused element holds.
        var valueRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXValueAttribute as CFString, &valueRef) == .success,
              let fullText = valueRef as? String, !fullText.isEmpty else {
            return nil
        }

        // Prefer the AX selection range if available — more accurate than
        // string-searching when the word appears multiple times.
        let selectionRange = readSelectionRange(from: element)

        return findSentence(containing: word, in: fullText, anchorRange: selectionRange)
    }

    /// Reads the selected-text range from the focused element. Returns an
    /// `NSRange` or `nil` if unavailable.
    private static func readSelectionRange(from element: AXUIElement) -> NSRange? {
        var rangeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &rangeRef) == .success,
              let raw = rangeRef else {
            return nil
        }
        let axValue = raw as! AXValue // swiftlint:disable:this force_cast
        var range = CFRange()
        guard AXValueGetValue(axValue, .cfRange, &range) else { return nil }
        return NSRange(location: range.location, length: range.length)
    }

    /// Finds the sentence containing the given anchor in `text`.
    private static func findSentence(containing word: String, in text: String, anchorRange: NSRange?) -> String? {
        let ns = text as NSString
        guard ns.length > 0 else { return nil }

        let anchor: Int
        if let r = anchorRange, r.location != NSNotFound, r.location < ns.length {
            anchor = r.location
        } else {
            let found = ns.range(of: word)
            guard found.location != NSNotFound else { return nil }
            anchor = found.location
        }

        var result: String?
        ns.enumerateSubstrings(
            in: NSRange(location: 0, length: ns.length),
            options: [.bySentences, .substringNotRequired]
        ) { _, substringRange, _, stop in
            if NSLocationInRange(anchor, substringRange) {
                result = ns.substring(with: substringRange)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                stop.pointee = true
            }
        }
        return result?.isEmpty == true ? nil : result
    }
}
