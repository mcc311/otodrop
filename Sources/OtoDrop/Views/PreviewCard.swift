import SwiftUI

struct PreviewCard: View {
    let preview: VideoPreview
    let button: String
    let download: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Cover(image: preview.cover)
                .frame(width: 312, height: 175.5)   // Fixed size: the menu bar panel collapses flexible heights to 0
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(alignment: .bottomTrailing) { if !preview.duration.isEmpty { duration } }
            Text(preview.title).font(.headline).lineLimit(2).fixedSize(horizontal: false, vertical: true).help(preview.title)
            if !preview.channel.isEmpty { Text(preview.channel).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
            WideButton(button, action: download)
        }
    }

    private var duration: some View {
        Text(preview.duration).font(.caption2.monospacedDigit()).foregroundStyle(.white)
            .padding(.horizontal, 5).padding(.vertical, 2)
            .background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 4)).padding(6)
    }
}

struct Cover: View {
    let image: NSImage?
    var body: some View {
        Color.primary.opacity(0.08)
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
                if let image { Image(nsImage: image).resizable().scaledToFill() }
                else { Image(systemName: "music.note").foregroundStyle(.secondary) }
            }
            .clipped()
            .accessibilityLabel(L("Cover"))
    }
}
