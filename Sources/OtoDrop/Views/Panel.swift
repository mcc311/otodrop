import SwiftUI

/// What opens from the menu bar icon
struct Panel: View {
    @ObservedObject var downloads: DownloadStore
    @ObservedObject var model: PanelModel
    @ObservedObject var preferences: Preferences
    @ObservedObject var updater: Updater
    let openSettings: () -> Void
    @State private var listHeight = 0.0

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
                jobsHeader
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
                Divider()
                Button(L("Quit OtoDrop")) { NSApp.terminate(nil) }
            } label: { Image(systemName: "list.bullet") }
            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
            .help(L("Menu")).accessibilityLabel(L("Menu"))
        }
    }

    @ViewBuilder private var linkField: some View {
        HStack(spacing: 6) {
            TextField(L("Paste a link or search YouTube"), text: $model.text)
                .textFieldStyle(.roundedBorder).onSubmit(submit)
            if !model.text.isEmpty {
                IconButton("xmark.circle.fill", L("Clear")) { model.text = "" }.foregroundStyle(.secondary)
            }
        }
        if searchWords(model.text) != nil {
            if case .idle = model.fetch { WideButton(L("Search YouTube"), action: model.startSearch) }
        } else if !model.text.isEmpty && youtubeURL(model.text) == nil {
            Text(L("This isn’t a YouTube link")).font(.caption).foregroundStyle(.red)
        } else if model.chosenFrom != nil {
            Button(action: model.backToResults) { Label(L("Search results"), systemImage: "chevron.left") }.buttonStyle(.link).font(.caption)
        }
    }

    @ViewBuilder private var fetchResult: some View {
        switch model.fetch {
        case .idle: EmptyView()
        case .loading: waiting(L("Reading video information…"))
        case .searching: waiting(L("Searching…"))
        case .results(let results): SearchResults(results: results, selected: model.selected, choose: model.choose, more: model.searchInBrowser)
        case .failed(let message):
            HStack {
                Text(message).font(.caption).foregroundStyle(.red).lineLimit(3).help(message)
                Spacer(minLength: 0)
                Button(L("Try Again")) { model.tryAgain() }.controlSize(.small)
            }
            if searchWords(model.text) != nil {
                Button(L("Search in Browser"), action: model.searchInBrowser).buttonStyle(.link).font(.caption)
            }
        case .ready(let preview):
            PreviewCard(preview: preview, video: preferences.options.video, youTubeSelected: model.youTubeSelected, download: download, open: model.openVideo)
        }
    }

    private func waiting(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressBar(value: nil)
            Text(text).font(.caption).foregroundStyle(.secondary)
        }
    }

    private var jobsHeader: some View {
        HStack {
            Text(L("Downloads")).foregroundStyle(.secondary)
            Spacer()
            if downloads.jobs.contains(where: { !$0.active }) {
                Button(L("Clear")) { downloads.clearFinished() }.buttonStyle(.link)
                    .help(L("Clear Finished Downloads")).accessibilityLabel(L("Clear Finished Downloads"))
            }
        }
        .font(.caption)
    }

    private var jobList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(downloads.jobs) { JobRow(job: $0, downloads: downloads) }
            }
            .onGeometryChange(for: Double.self) { $0.size.height } action: { listHeight = $0 }
        }
        .frame(height: min(listHeight > 0 ? listHeight : Double(downloads.jobs.count) * 48, 200))   // Fixed: the menu bar panel collapses flexible heights to 0
    }

    /// In the results, up and down choose and right opens. With a video, left and right choose MP3 or MP4, up goes to
    /// "Open in YouTube", and left from there or from MP3 goes back to the results. Return continues and Escape goes back.
    /// Command-Return opens the video on YouTube.
    func press(_ key: MenuBarPanel.Key, command: Bool) -> Bool {
        if command {
            guard key == .enter || key == .keypadEnter, model.preview != nil else { return false }
            model.openVideo()
            return true
        }
        switch (model.fetch, key) {
        case (.results(let results), .up) where !results.isEmpty: model.select(-1)
        case (.results(let results), .down) where !results.isEmpty: model.select(1)
        case (.results(let results), .enter), (.results(let results), .keypadEnter):
            if results.indices.contains(model.selected) { model.choose(results[model.selected]) } else { model.searchInBrowser() }
        case (.results(let results), .right) where !results.isEmpty:   // not the button for more: that leaves the app
            if results.indices.contains(model.selected) { model.choose(results[model.selected]) }
        case (.ready, .up): model.youTubeSelected = true
        case (.ready, .down): model.youTubeSelected = false
        case (.ready, .left):
            if model.youTubeSelected || !preferences.options.video { model.backToResults() } else { preferences.options.video = false }
        case (.ready, .right): if !model.youTubeSelected { preferences.options.video = true }
        case (.ready, .enter), (.ready, .keypadEnter):
            if model.youTubeSelected { model.openVideo() } else { download(video: preferences.options.video) }
        case (_, .escape) where model.chosenFrom != nil: model.backToResults()
        default: return false
        }
        return true
    }

    /// Return searches, or repeats the last choice of format
    private func submit() {
        if searchWords(model.text) != nil { model.startSearch() } else { download(video: preferences.options.video) }
    }

    /// Downloads only once the preview is ready
    private func download(video: Bool) {
        guard let preview = model.preview else { return }
        preferences.options.video = video
        downloads.start(preview, preferences.options)
        model.text = ""
    }
}
