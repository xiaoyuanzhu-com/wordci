import Foundation
import SwiftData

/// Filesystem layout for wordci's local data, anchored at
/// `~/Library/Application Support/wordci/`.
enum StorePaths {
    static let appSupportDirName = "wordci"
    static let screenshotsDirName = "screenshots"
    static let storeFileName = "Store.sqlite"

    /// `~/Library/Application Support/wordci/`
    static var root: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent(appSupportDirName, isDirectory: true)
    }

    /// `~/Library/Application Support/wordci/screenshots/`
    static var screenshotsDir: URL {
        root.appendingPathComponent(screenshotsDirName, isDirectory: true)
    }

    /// `~/Library/Application Support/wordci/Store.sqlite`
    static var storeFile: URL {
        root.appendingPathComponent(storeFileName)
    }

    static func ensureDirectories() throws {
        let fm = FileManager.default
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        try fm.createDirectory(at: screenshotsDir, withIntermediateDirectories: true)
    }
}

/// Builds the SwiftData `ModelContainer` backed by a SQLite file under
/// Application Support. Crashing at startup is acceptable — without a store
/// we have nothing to do.
@MainActor
enum Store {
    static let container: ModelContainer = {
        do {
            try StorePaths.ensureDirectories()
            let config = ModelConfiguration(url: StorePaths.storeFile)
            return try ModelContainer(for: Lookup.self, configurations: config)
        } catch {
            fatalError("wordci: failed to open SwiftData store at \(StorePaths.storeFile.path): \(error)")
        }
    }()
}
