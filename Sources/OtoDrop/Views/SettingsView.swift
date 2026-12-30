import SwiftUI

struct SettingsView: View {
    @ObservedObject var preferences: Preferences
    @ObservedObject var updater: Updater
    @StateObject private var login = LoginItem()

    var body: some View {
        Form {
            downloads
            general
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 500)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in login.refresh() }
    }

    private var downloads: some View {
        Section(L("Downloads")) {
            Picker(L("Audio (MP3)"), selection: $preferences.options.quality) {
                ForEach(DownloadOptions.qualities, id: \.self) { Text(DownloadOptions.name(ofQuality: $0)).tag($0) }
            }
            Picker(L("Video (MP4)"), selection: $preferences.options.height) {
                ForEach(DownloadOptions.heights, id: \.self) { Text(DownloadOptions.name(ofHeight: $0)).tag($0) }
            }
            Text(L("If a video doesn’t have this resolution, the closest one is used. QuickTime may not play videos above 1080p."))
                .font(.caption).foregroundStyle(.secondary)
            Picker(L("Subtitles"), selection: $preferences.options.subtitles) {
                ForEach(Subtitles.Place.allCases, id: \.self) { Text($0.name).tag($0) }
            }
            Text(L("For videos, in the language spoken. If nobody uploaded subtitles, YouTube’s automatic ones are used."))
                .font(.caption).foregroundStyle(.secondary)
            saveLocation
        }
    }

    @ViewBuilder private var saveLocation: some View {
        LabeledContent(L("Save to")) {
            HStack {
                Text(FileManager.default.displayName(atPath: preferences.folder.path))
                    .lineLimit(1).truncationMode(.middle).help(preferences.folder.path)
                Button(L("Choose…"), action: chooseFolder)
            }
        }
        if !preferences.folder.isExistingFolder {
            Text(L("This folder can’t be found. Choose another one.")).font(.caption).foregroundStyle(.orange)
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.directoryURL = preferences.folder
        if panel.runModal() == .OK, let folder = panel.url { preferences.folder = folder }
    }

    private var general: some View {
        Section(L("General")) {
            Picker(L("Language"), selection: $preferences.language) {
                Text(L("System Default")).tag("")
                ForEach(Localization.languages, id: \.self) { code in
                    Text(verbatim: Locale(identifier: code).localizedString(forIdentifier: code) ?? code).tag(code)
                }
            }
            Toggle(L("Open at login"), isOn: Binding(get: { login.enabled }, set: { login.set($0) }))
            if let note = login.note { Text(note).font(.caption).foregroundStyle(.orange) }
            updates
        }
    }

    private var updates: some View {
        LabeledContent("OtoDrop \(updater.appVersion)") {
            HStack {
                switch updater.state {
                case .working, .installing: Text(L("Updating…")).foregroundStyle(.secondary)
                case .failed(let message): Text(message).font(.caption).foregroundStyle(.red)
                case .upToDate where updater.newAppVersion == nil: Text(L("Up to date")).foregroundStyle(.secondary)
                case .upToDate, .idle: EmptyView()
                }
                if let version = updater.newAppVersion {
                    UpdateButton(updater: updater, name: version).buttonStyle(.borderedProminent)
                } else {
                    Button(L("Check for Updates")) { Task { await updater.update() } }.disabled(updater.isBusy)
                }
            }
        }
    }
}
