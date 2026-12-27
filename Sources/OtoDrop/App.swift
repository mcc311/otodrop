import SwiftUI

/// Creates the app's objects and connects them. Everything else receives what it needs from here.
@MainActor
final class AppServices {
    static let shared = AppServices()

    let preferences = Preferences()
    let downloads: DownloadStore
    let toolbox: Toolbox
    let panel: PanelModel
    let settings: SettingsWindow
    private let locator = ToolLocator.standard

    private init() {
        let ytDlp = YtDlp(locator)
        downloads = DownloadStore(ytDlp: ytDlp)
        toolbox = Toolbox(locator: locator, installer: ToolInstaller(locator: locator, releases: GitHubReleases(), isBusy: { ytDlp.busy }))
        panel = PanelModel(locator: locator, loader: PreviewLoader(ytDlp: ytDlp))
        settings = SettingsWindow(preferences: preferences, toolbox: toolbox)
    }

    func removeLeftovers() { Leftovers.remove(support: locator.support) }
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
            Panel(downloads: downloads, model: services.panel, preferences: services.preferences, toolbox: services.toolbox) {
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
