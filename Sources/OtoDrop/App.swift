import SwiftUI

/// Creates the app's objects and connects them. Everything else receives what it needs from here.
@MainActor
final class AppServices {
    static let shared = AppServices()

    let preferences = Preferences()
    let downloads: DownloadStore
    let updater: YtDlpUpdater
    let panel: PanelModel
    let settings: SettingsWindow
    private let tools = Tools.standard

    private init() {
        let ytDlp = YtDlp(tools: tools)
        downloads = DownloadStore(ytDlp: ytDlp, folder: { [preferences] in preferences.folder })
        updater = YtDlpUpdater(tools: tools, releases: GitHubReleases(repository: "yt-dlp/yt-dlp"))
        panel = PanelModel(loader: PreviewLoader(ytDlp: ytDlp))
        settings = SettingsWindow(preferences: preferences, updater: updater)
    }

    func removeLeftovers() { Leftovers.remove(tools: tools) }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) { AppServices.shared.removeLeftovers() }
    func applicationWillTerminate(_ notification: Notification) { AppServices.shared.downloads.stopAll() }
}

@main
struct OtoDropApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @ObservedObject private var downloads = AppServices.shared.downloads
    private let services = AppServices.shared

    var body: some Scene {
        MenuBarExtra {
            Panel(downloads: downloads, model: services.panel, preferences: services.preferences, updater: services.updater) {
                services.settings.show()
            }
        } label: {
            Group {
                if downloads.activeCount > 0 { Image(systemName: "arrow.down.circle.fill") }
                else { Image(nsImage: menuBarIcon()) }
            }
            .accessibilityLabel("OtoDrop")
        }
        .menuBarExtraStyle(.window)
    }
}
