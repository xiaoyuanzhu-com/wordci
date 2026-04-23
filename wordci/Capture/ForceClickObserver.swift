import Foundation
import AppKit

/// Global observer for force-click / deep-press events. When the trackpad
/// reports a pressure transition into stage 2 (the OS-level "force click"
/// threshold), we briefly wait for macOS to finish selecting the underlying
/// word, then fire `onForceClick` on the main actor.
///
/// Requires Accessibility permission for the global monitor to receive events.
///
/// Known limitations in v0.1:
/// - Fires on ANY force click, not just on words (e.g. Finder QuickLook). We
///   let the downstream capture layer filter: no selected text → no capture.
/// - Three-finger-tap lookup is NOT covered yet; System Settings → Trackpad
///   sends that through a different path.
@MainActor
final class ForceClickObserver {
    static let shared = ForceClickObserver()
    private init() {}

    /// Called on the main actor after a ~150 ms settle delay, to give the OS
    /// time to finish selecting the clicked word before we read it.
    var onForceClick: (@MainActor () -> Void)?

    private var monitor: Any?
    /// Debounce — stage-2 pressure events can arrive multiple times during a
    /// single deep-press; we only want to fire once per press cycle.
    private var lastFireAt: Date = .distantPast
    private let debounceInterval: TimeInterval = 0.5

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.pressure]) { [weak self] event in
            guard let self else { return }
            // stage == 2 marks the force-click threshold on Apple trackpads.
            guard event.stage >= 2 else { return }
            self.handleForceClick()
        }
    }

    func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }

    private nonisolated func handleForceClick() {
        Task { @MainActor in
            let now = Date()
            if now.timeIntervalSince(self.lastFireAt) < self.debounceInterval { return }
            self.lastFireAt = now

            // Let macOS finish auto-selecting the word under the pointer before
            // we read AXSelectedText.
            try? await Task.sleep(nanoseconds: 150_000_000)
            self.onForceClick?()
        }
    }
}
