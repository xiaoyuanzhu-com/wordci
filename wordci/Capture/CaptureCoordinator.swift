import Foundation
import AppKit
import SwiftData

/// Top-level capture orchestrator. Reacts to the global hotkey (explicit
/// capture by user) and to force-click events (auto-capture on dictionary
/// lookup). For each trigger it reads the selection, snapshots the active
/// window, gathers source info, and persists a `Lookup`.
@MainActor
final class CaptureCoordinator {
    static let shared = CaptureCoordinator()
    private init() {}

    private(set) var isStarted = false

    /// Human-readable status of the last capture attempt, surfaced in the UI.
    private(set) var lastStatus: CaptureStatus = .idle

    func start() {
        guard !isStarted else { return }
        isStarted = true

        // Prompt user for permissions on first launch (non-blocking).
        _ = PermissionsChecker.requestAccessibility()
        _ = PermissionsChecker.requestScreenRecording()

        HotkeyManager.shared.onFire = { [weak self] in
            self?.runCapture(trigger: .hotkey)
        }
        HotkeyManager.shared.register()

        ForceClickObserver.shared.onForceClick = { [weak self] in
            self?.runCapture(trigger: .forceClick)
        }
        ForceClickObserver.shared.start()
    }

    /// Public entry for manual triggers (UI buttons, tests).
    func captureNow() {
        runCapture(trigger: .manual)
    }

    // MARK: - Pipeline

    private func runCapture(trigger: CaptureTrigger) {
        let id = UUID()

        guard let source = SourceInspector.currentSource() else {
            lastStatus = .error("No frontmost app to capture from")
            return
        }

        let word = SelectionReader.readSelection()

        // Force-click fires on anything — Finder files, URLs, whitespace.
        // Only a real selected word is worth storing. For hotkey/manual we
        // save regardless, to help debug the pipeline.
        if trigger == .forceClick && (word == nil || word!.isEmpty) {
            return
        }

        let resolvedWord = word ?? "(no selection)"
        let sentence = word.flatMap { SentenceExtractor.extractSentence(for: $0) }

        let screenshotPath: String
        do {
            screenshotPath = try ScreenshotService.captureFrontmostWindow(id: id)
        } catch {
            lastStatus = .error("Screenshot failed: \(error)")
            screenshotPath = ""
        }

        let lookup = Lookup(
            id: id,
            word: resolvedWord,
            sentence: sentence,
            screenshotRelPath: screenshotPath,
            sourceApp: source.app,
            sourceBundleId: source.bundleId,
            sourceURL: source.url,
            sourceTitle: source.title
        )

        let context = ModelContext(Store.container)
        context.insert(lookup)
        do {
            try context.save()
            lastStatus = .captured(word: resolvedWord)
        } catch {
            lastStatus = .error("Save failed: \(error)")
        }
    }
}

enum CaptureTrigger: Sendable {
    case hotkey
    case forceClick
    case manual
}

enum CaptureStatus: Sendable, Equatable {
    case idle
    case captured(word: String)
    case error(String)
}
