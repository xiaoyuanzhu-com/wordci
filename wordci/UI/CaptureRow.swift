import SwiftUI
import AppKit

struct CaptureRow: View {
    let lookup: Lookup

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            thumbnail
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(lookup.word)
                        .font(.body.weight(.semibold))
                    Spacer()
                    Text(lookup.timestamp, style: .relative)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let sentence = lookup.sentence, !sentence.isEmpty {
                    Text(sentence)
                        .font(.callout)
                        .foregroundStyle(.primary.opacity(0.8))
                        .lineLimit(2)
                } else {
                    Text("(no sentence captured)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .italic()
                }
                Text(lookup.sourceApp)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let image = loadThumbnail() {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 48, height: 36)
                .clipShape(RoundedRectangle(cornerRadius: 4))
        } else {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.15))
                .frame(width: 48, height: 36)
                .overlay(
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                )
        }
    }

    private func loadThumbnail() -> NSImage? {
        guard !lookup.screenshotRelPath.isEmpty else { return nil }
        let url = StorePaths.screenshotsDir.appendingPathComponent(lookup.screenshotRelPath)
        return NSImage(contentsOf: url)
    }
}
