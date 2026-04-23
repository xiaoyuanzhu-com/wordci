import SwiftUI
import SwiftData
import AppKit

@main
struct WordciApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        MenuBarExtra("wordci", systemImage: "character.book.closed") {
            MenuBarView()
                .modelContainer(Store.container)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        CaptureCoordinator.shared.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        HotkeyManager.shared.unregister()
        ForceClickObserver.shared.stop()
    }
}
