import SwiftUI

struct JobRow: View {
    @ObservedObject var job: DownloadJob
    let downloads: DownloadStore

    var body: some View {
        HStack(spacing: 8) {
            Cover(image: job.preview.cover).frame(width: 64, height: 36)
                .clipShape(RoundedRectangle(cornerRadius: 4))
            VStack(alignment: .leading, spacing: 3) {
                Text(job.title).lineLimit(1).truncationMode(.middle).help(job.title)
                status
            }
            Spacer(minLength: 0)
            action
        }
    }

    @ViewBuilder private var status: some View {
        switch job.state {
        case .running where job.progress == 0:
            ProgressBar(value: nil)
            caption(L("Preparing…"))
        case .running:
            ProgressBar(value: job.progress)
            caption(L("Downloading %d%%", Int(job.progress * 100)))
        case .converting:
            ProgressBar(value: nil)
            caption(job.options.video ? L("Merging into MP4…") : L("Converting to MP3…"))
        case .done: caption([L("Done · %@", job.options.format), job.note].compactMap { $0 }.joined(separator: " · "))
        case .cancelled: caption(L("Cancelled"))
        case .failed(let message):
            Text(message).font(.caption).foregroundStyle(.red).lineLimit(3).help(message)
        }
    }

    @ViewBuilder private var action: some View {
        switch job.state {
        case .running, .converting:
            IconButton("xmark.circle", L("Cancel")) { downloads.cancel(job) }
        case .done:
            IconButton("folder", L("Show in Finder")) {
                if let file = job.file { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: file)]) }
            }
        case .failed, .cancelled:
            IconButton("arrow.clockwise", L("Try Again")) { downloads.retry(job) }
        }
    }

    private func caption(_ text: String) -> some View { Text(text).font(.caption).foregroundStyle(.secondary) }
}
