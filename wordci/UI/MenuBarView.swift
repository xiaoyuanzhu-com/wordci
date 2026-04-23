import SwiftUI
import SwiftData

struct MenuBarView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Lookup.timestamp, order: .reverse) private var lookups: [Lookup]

    @State private var lastError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            permissionWarnings
            Divider()
            if lookups.isEmpty {
                emptyState
            } else {
                RecentCapturesList(lookups: lookups, onDelete: delete)
            }
            if let lastError {
                Text(lastError)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(3)
            }
            Divider()
            footer
        }
        .padding(12)
        .frame(width: 380)
    }

    private var header: some View {
        HStack {
            Text("词句篇")
                .font(.headline)
            Spacer()
            Text("v0.1")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var permissionWarnings: some View {
        if !PermissionsChecker.hasAccessibility {
            permissionRow(
                label: "Accessibility not granted — word/sentence capture won't work",
                button: "Open Settings",
                action: {
                    _ = PermissionsChecker.requestAccessibility()
                    PermissionsChecker.openAccessibilitySettings()
                }
            )
        }
        if !PermissionsChecker.hasScreenRecording {
            permissionRow(
                label: "Screen Recording not granted — screenshot capture won't work",
                button: "Open Settings",
                action: {
                    _ = PermissionsChecker.requestScreenRecording()
                    PermissionsChecker.openScreenRecordingSettings()
                }
            )
        }
    }

    private func permissionRow(label: String, button: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
            Text(label)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(button, action: action)
                .controlSize(.small)
        }
        .padding(6)
        .background(Color.yellow.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
    }

    private var emptyState: some View {
        Text("No captures yet.")
            .foregroundStyle(.secondary)
            .font(.callout)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        HStack {
            Button("Demo capture") {
                lastError = nil
                demoCapture()
            }
            .help("Capture a screenshot of the frontmost window + insert a fake Lookup")
            Spacer()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }

    private func demoCapture() {
        let id = UUID()
        let screenshotPath: String
        do {
            screenshotPath = try ScreenshotService.captureFrontmostWindow(id: id)
        } catch {
            lastError = "Screenshot failed: \(error)"
            screenshotPath = ""
        }

        let frontmost = NSWorkspace.shared.frontmostApplication
        let app = (frontmost?.bundleIdentifier == Bundle.main.bundleIdentifier ? nil : frontmost)

        let lookup = Lookup(
            id: id,
            word: "demo",
            sentence: nil,
            screenshotRelPath: screenshotPath,
            sourceApp: app?.localizedName ?? "(unknown)",
            sourceBundleId: app?.bundleIdentifier ?? "unknown"
        )
        modelContext.insert(lookup)
        try? modelContext.save()
    }

    private func delete(_ lookup: Lookup) {
        // Clean up the screenshot file too, if present.
        if !lookup.screenshotRelPath.isEmpty {
            let url = StorePaths.screenshotsDir.appendingPathComponent(lookup.screenshotRelPath)
            try? FileManager.default.removeItem(at: url)
        }
        modelContext.delete(lookup)
        try? modelContext.save()
    }
}

#Preview {
    MenuBarView()
        .modelContainer(for: Lookup.self, inMemory: true)
}
