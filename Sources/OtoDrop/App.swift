import Combine
import SwiftUI

/// Creates the app's objects and connects them. Everything else receives what it needs from here.
@MainActor
final class AppServices {
    static let shared = AppServices()

    let preferences = Preferences()
    let downloads: DownloadStore
    let updater: Updater
    let panel: PanelModel
    let settings: SettingsWindow
    private let loader: PreviewLoader
    private let tools = Tools.standard

    private init() {
        let ytDlp = YtDlp(tools: tools)
        downloads = DownloadStore(ytDlp: ytDlp, folder: { [preferences] in preferences.folder })
        updater = Updater(tools: tools, releases: GitHubReleases(repository: "yt-dlp/yt-dlp"),
                          appReleases: GitHubReleases(repository: "mcc311/otodrop"),
                          appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
                          installer: AppInstaller(), isDownloading: { [downloads] in downloads.activeCount > 0 })
        loader = PreviewLoader(ytDlp: ytDlp)
        panel = PanelModel(loader: loader)
        settings = SettingsWindow(preferences: preferences, updater: updater)
    }

    private(set) lazy var menuBar: MenuBarPanel = {
        let content = Panel(downloads: downloads, model: panel, preferences: preferences, updater: updater) { [settings] in settings.show() }
        let menuBar = MenuBarPanel(content: content, press: content.press)
        let changes = Publishers.Merge3(downloads.$activeCount.map { _ in }, updater.$newAppVersion.map { _ in }, preferences.$language.map { _ in })
        menuBar.updateIcon(on: changes) { [downloads, updater] in
            let image = downloads.activeCount > 0 ? NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: nil) : nil
            return (image ?? menuBarIcon(dot: updater.newAppVersion != nil),
                    updater.newAppVersion.map { "OtoDrop, " + L("Update to %@", "OtoDrop " + $0) } ?? "OtoDrop")
        }
        return menuBar
    }()

    /// Without the panel, for Spotlight and Shortcuts
    func download(_ url: String, video: Bool) async throws {
        let preview = try await loader.preview(of: url)
        var options = preferences.options
        options.video = video
        downloads.start(preview, options)
    }

    func removeLeftovers() {
        Leftovers.remove(tools: tools)
        WebSession.removeStoredData()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) { AppServices.shared.removeLeftovers() }
    func applicationDidFinishLaunching(_ notification: Notification) {
        let menuBar = AppServices.shared.menuBar   // shows the icon
        Task { await AppServices.shared.updater.updateQuietly(atLaunch: true) }
        // Show people where the app is, but stay out of the way when the Mac starts
        let event = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        if !atLogin { DispatchQueue.main.async { menuBar.open() } }
    }
    /// Opening the app again, for example from Spotlight
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        AppServices.shared.menuBar.open()
        return false
    }
    @MainActor @objc func showSettings() { AppServices.shared.settings.show() }
    func applicationWillTerminate(_ notification: Notification) { AppServices.shared.downloads.stopAll() }
}

@main
enum OtoDropApp {
    @MainActor static func main() {
        let app = NSApplication.shared, delegate = AppDelegate()
        app.delegate = delegate
        app.mainMenu = shortcuts()
        withExtendedLifetime(delegate) { app.run() }
    }

    /// A menu bar app never shows its main menu, but the menu is what makes shortcuts like Command-V work
    @MainActor private static func shortcuts() -> NSMenu {
        let menu = NSMenu(), item = NSMenuItem(), commands = NSMenu()
        for (action, key) in [(#selector(NSText.cut), "x"), (#selector(NSText.copy(_:)), "c"), (#selector(NSText.paste), "v"), (#selector(NSText.selectAll), "a"),
                              (Selector(("undo:")), "z"), (Selector(("redo:")), "Z"), (#selector(NSWindow.performClose), "w"),
                              (#selector(AppDelegate.showSettings), ","), (#selector(NSApplication.terminate), "q")] {
            commands.addItem(withTitle: key, action: action, keyEquivalent: key)
        }
        item.submenu = commands
        menu.addItem(item)
        return menu
    }
}
