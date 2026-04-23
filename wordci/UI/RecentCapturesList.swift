import SwiftUI

struct RecentCapturesList: View {
    let lookups: [Lookup]
    let onDelete: (Lookup) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 6) {
                ForEach(lookups) { lookup in
                    CaptureRow(lookup: lookup)
                        .contextMenu {
                            Button("Delete", role: .destructive) {
                                onDelete(lookup)
                            }
                        }
                    Divider()
                }
            }
        }
        .frame(maxHeight: 360)
    }
}
