import SwiftUI

/// Shown until yt-dlp and Deno are available
struct SetupCard: View {
    @ObservedObject var toolbox: Toolbox
    let finished: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Before first use, OtoDrop needs to download yt-dlp and Deno from their official sites, about %d MB. You only do this once.",
                   Toolbox.downloadMegabytes))
                .font(.callout).fixedSize(horizontal: false, vertical: true)
            if case .working(let part) = toolbox.state {
                ProgressBar(value: part)
                Text(L("Setting up… %d%%", Int(part * 100))).font(.caption).foregroundStyle(.secondary)
            } else {
                if case .failed(let message) = toolbox.state {
                    Text(message).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                }
                WideButton(L("Set Up")) { Task { await toolbox.setUp(); finished() } }
            }
        }
    }
}
