import SwiftUI

/// What opens from the menu bar icon
struct Panel: View {
    @ObservedObject var downloads: DownloadStore
    @ObservedObject var model: PanelModel
    @ObservedObject var preferences: Preferences
    @ObservedObject var updater: Updater
    let openSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if updater.newAppVersion != nil, case .failed(let message) = updater.state {
                Text(message).font(.caption).foregroundStyle(.red)
            }
            linkField
            fetchResult
            if !downloads.jobs.isEmpty {
                Divider()
                jobList
            }
        }
        .id(preferences.language)   // redraw everything when the language changes
        .padding(14)
        .frame(width: 340)
        .onAppear(perform: opened)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in opened() }
    }

    private func opened() {
        model.refresh()
        Task { await updater.updateQuietly() }
    }

    private var header: some View {
        HStack {
            Text("OtoDrop").font(.callout).foregroundStyle(.secondary)
            Spacer()
            if updater.state == .installing {
                Text(L("Updating…")).font(.callout).foregroundStyle(.secondary)
            } else if let version = updater.newAppVersion {
                UpdateButton(updater: updater, name: "OtoDrop " + version).buttonStyle(.link).font(.callout)
            }
            Menu {
                Button(L("Settings…"), action: openSettings)
                Button(L("Open Download Folder")) { NSWorkspace.shared.open(downloads.folder) }
                if downloads.jobs.count > downloads.activeCount {
                    Button(L("Clear Finished Downloads")) { downloads.clearFinished() }
                }
                Divider()
                Button(L("Quit OtoDrop")) { NSApp.terminate(nil) }
            } label: { Image(systemName: "list.bullet") }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .help(L("Menu")).accessibilityLabel(L("Menu"))
        }
    }

    @ViewBuilder private var linkField: some View {
        HStack(spacing: 6) {
            TextField(L("Paste a YouTube link"), text: $model.text)
                .textFieldStyle(.roundedBorder).onSubmit(download)
            if !model.text.isEmpty {
                IconButton("xmark.circle.fill", L("Clear")) { model.text = "" }.foregroundStyle(.secondary)
            }
        }
        if !model.text.isEmpty && youtubeURL(model.text) == nil {
            Text(L("This isn’t a YouTube link")).font(.caption).foregroundStyle(.red)
        }
    }

    @ViewBuilder private var fetchResult: some View {
        switch model.fetch {
        case .idle: EmptyView()
        case .loading:
            VStack(alignment: .leading, spacing: 6) {
                ProgressBar(value: nil)
                Text(L("Reading video information…")).font(.caption).foregroundStyle(.secondary)
            }
        case .failed(let message):
            HStack {
                Text(message).font(.caption).foregroundStyle(.red).lineLimit(3).help(message)
                Spacer(minLength: 0)
                Button(L("Try Again")) { model.scheduleFetch() }.controlSize(.small)
            }
        case .ready(let preview):
            PreviewCard(preview: preview, button: L("Download %@", preferences.options.summary), download: download)
        }
    }

    private var jobList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(downloads.jobs) { JobRow(job: $0, downloads: downloads) }
            }
        }
        .frame(height: min(CGFloat(downloads.jobs.count) * 60, 200))
    }

    /// Downloads only once the preview is ready
    private func download() {
        guard let preview = model.preview else { return }
        downloads.start(preview, preferences.options)
        model.text = ""
    }
}
