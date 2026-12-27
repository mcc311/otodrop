import Combine
import SwiftUI

@MainActor
final class SettingsWindow {
    private let preferences: Preferences
    private let updater: YtDlpUpdater
    private var titleUpdates: AnyCancellable?
    private lazy var window = makeWindow()

    init(preferences: Preferences, updater: YtDlpUpdater) {
        self.preferences = preferences
        self.updater = updater
    }

    func show() {
        if !window.isVisible { center() }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(preferences: preferences, updater: updater)))
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        // The new language is in effect only after the change, so read it on the next turn
        titleUpdates = preferences.$language.receive(on: DispatchQueue.main).sink { [weak window] _ in window?.title = L("OtoDrop Settings") }
        window.title = L("OtoDrop Settings")
        return window
    }

    /// Middle of the screen in use. NSWindow.center() sits higher, and runs before SwiftUI has set the size.
    private func center() {
        window.layoutIfNeeded()
        if let size = window.contentViewController?.view.fittingSize { window.setContentSize(size) }
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        window.setFrameOrigin(NSPoint(x: area.midX - window.frame.width / 2, y: area.midY - window.frame.height / 2))
    }
}
