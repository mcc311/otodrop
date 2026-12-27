import SwiftUI

struct SettingsView: View {
    @ObservedObject var preferences: Preferences
    let toolbox: Toolbox
    @StateObject private var login = LoginItem()

    var body: some View {
        Form {
            downloads
            general
            if toolbox.managesYtDlp { ToolSettings(toolbox: toolbox) }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: toolbox.managesYtDlp ? 420 : 330)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in login.refresh() }
    }

    private var downloads: some View {
        Section(L("Downloads")) {
            Picker(L("Format"), selection: $preferences.options.video) {
                Text(L("Audio (MP3)")).tag(false)
                Text(L("Video (MP4)")).tag(true)
            }
            .pickerStyle(.segmented)
            if preferences.options.video {
                Picker(L("Resolution"), selection: $preferences.options.height) {
                    ForEach(DownloadOptions.heights, id: \.self) { Text(DownloadOptions.name(ofHeight: $0)).tag($0) }
                }
                Text(L("If a video doesn’t have this resolution, the closest one is used. QuickTime may not play videos above 1080p."))
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Picker(L("Quality"), selection: $preferences.options.quality) {
                    ForEach(DownloadOptions.qualities, id: \.self) { Text(DownloadOptions.name(ofQuality: $0)).tag($0) }
                }
            }
        }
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
        }
    }
}

/// Only for the copies OtoDrop manages itself
private struct ToolSettings: View {
    @ObservedObject var toolbox: Toolbox

    var body: some View {
        Section(L("Download Tools")) {
            LabeledContent("yt-dlp \(toolbox.ytDlpVersion)") {
                HStack {
                    switch toolbox.state {
                    case .working: Text(L("Updating…")).foregroundStyle(.secondary)
                    case .upToDate: Text(L("Up to date")).foregroundStyle(.secondary)
                    case .failed(let message): Text(message).font(.caption).foregroundStyle(.red)
                    case .idle: EmptyView()
                    }
                    Button(L("Check for Updates")) { Task { await toolbox.update() } }.disabled(toolbox.working)
                }
            }
        }
    }
}
