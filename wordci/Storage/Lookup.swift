import Foundation
import SwiftData

@Model
final class Lookup {
    // Stable client-generated id — also used as the screenshot filename stem,
    // and (when we add mylifedb mirror) as the idempotency key.
    @Attribute(.unique) var id: UUID
    var timestamp: Date

    var word: String
    /// The sentence containing `word`, when the Accessibility pipeline could
    /// extract it. `nil` when extraction failed — the screenshot is the only
    /// context we have in that case.
    var sentence: String?

    /// Relative filename under the screenshots folder, e.g.
    /// `2026-04-23T14-32-07-<uuid>.png`. Full path is built at read time.
    var screenshotRelPath: String

    /// Human-readable app name at capture time, e.g. "Safari".
    var sourceApp: String
    /// Bundle identifier, e.g. "com.apple.Safari".
    var sourceBundleId: String
    /// URL if we could reach it via Accessibility (Safari / Arc / etc.).
    var sourceURL: String?
    /// Frontmost window title, if readable.
    var sourceTitle: String?

    init(
        id: UUID = UUID(),
        timestamp: Date = .now,
        word: String,
        sentence: String? = nil,
        screenshotRelPath: String,
        sourceApp: String,
        sourceBundleId: String,
        sourceURL: String? = nil,
        sourceTitle: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.word = word
        self.sentence = sentence
        self.screenshotRelPath = screenshotRelPath
        self.sourceApp = sourceApp
        self.sourceBundleId = sourceBundleId
        self.sourceURL = sourceURL
        self.sourceTitle = sourceTitle
    }
}
