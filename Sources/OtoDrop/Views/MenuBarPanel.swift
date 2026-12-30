import Combine
import SwiftUI

/// The menu bar icon and the panel below it. SwiftUI's MenuBarExtra can only be opened with a click on the icon,
/// but this one also opens when someone opens the app again.
@MainActor
final class MenuBarPanel: NSObject, NSWindowDelegate {
    enum Key: UInt16 { case enter = 36, keypadEnter = 76, escape = 53, left = 123, right = 124, down = 125, up = 126 }

    final class Window: NSPanel {
        /// Sees these keys before the text field does. True = done with it.
        var press: ((_ key: Key, _ command: Bool) -> Bool)?

        override var canBecomeKey: Bool { true }   // for typing
        override func sendEvent(_ event: NSEvent) {
            if event.type == .keyDown, event.modifierFlags.isDisjoint(with: [.option, .control, .shift]), let key = Key(rawValue: event.keyCode),
               (firstResponder as? NSTextView)?.hasMarkedText() != true {   // the keys belong to the input method, for example for Chinese
                if event.isARepeat, key == .enter || key == .keypadEnter { return }   // holding Return must not start a download
                if press?(key, event.modifierFlags.contains(.command)) == true { return }
            }
            super.sendEvent(event)
        }
        override func cancelOperation(_ sender: Any?) { close() }
    }

    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let window = Window(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
    private var corner = NSPoint.zero   // top left
    private var closed = Date.distantPast
    private let launched = Date()
    private var changes: AnyCancellable?

    init(content: some View, press: ((_ key: Key, _ command: Bool) -> Bool)? = nil) {
        super.init()
        window.press = press
        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.sendAction(on: .leftMouseDown)

        let background = NSVisualEffectView(), host = NSHostingView(rootView: content)
        background.material = .popover
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 12
        background.layer?.cornerCurve = .continuous
        background.layer?.masksToBounds = true
        background.addSubview(host)
        host.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([host.topAnchor.constraint(equalTo: background.topAnchor), host.bottomAnchor.constraint(equalTo: background.bottomAnchor),
                                     host.leadingAnchor.constraint(equalTo: background.leadingAnchor), host.trailingAnchor.constraint(equalTo: background.trailingAnchor)])
        window.contentView = background
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        window.level = .popUpMenu
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        window.isReleasedWhenClosed = false
        window.delegate = self
    }

    /// Draws the icon now and after every change
    func updateIcon(on change: some Publisher<Void, Never>, icon: @escaping () -> (image: NSImage, label: String)) {
        let draw = { [weak self] in
            let (image, label) = icon()
            self?.item.button?.image = image
            self?.item.button?.setAccessibilityLabel(label)
        }
        draw()
        changes = change.receive(on: DispatchQueue.main).sink(receiveValue: draw)
    }

    var isOpen: Bool { window.isVisible }

    func open() {
        // macOS needs a moment after launch to place the icon
        if iconFrame == nil, Date() < launched + 3 { return DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.open() } }
        if !isOpen {
            window.layoutIfNeeded()
            corner = position(width: window.frame.width)
            window.setFrameTopLeftPoint(corner)
        }
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { [self] in item.button?.highlight(isOpen) }   // after the click has ended
    }

    @objc private func toggle() {
        // The click that closed the panel by taking its focus must not open it again
        if isOpen { window.close() } else if Date().timeIntervalSince(closed) > 0.2 { open() }
    }

    /// Nil if the icon has no place in the menu bar, for example because there are too many icons
    private var iconFrame: NSRect? {
        guard let frame = item.button?.window?.frame, let screen = screen(at: frame), frame.minX > screen.frame.minX else { return nil }
        return frame
    }
    private func screen(at frame: NSRect) -> NSScreen? { NSScreen.screens.first { $0.frame.contains(NSPoint(x: frame.midX, y: frame.midY)) } }

    /// Below the icon, or in the corner of the screen if the icon has no place
    private func position(width: CGFloat) -> NSPoint {
        guard let area = (iconFrame.flatMap(screen) ?? NSScreen.main)?.visibleFrame else { return .zero }
        let right = area.maxX - width - 8
        return NSPoint(x: max(area.minX + 8, min(iconFrame?.minX ?? right, right)), y: area.maxY - 4)
    }

    func windowDidResignKey(_ notification: Notification) { window.close() }
    func windowWillClose(_ notification: Notification) {
        closed = Date()
        item.button?.highlight(false)
    }
    /// Grows downwards
    func windowDidResize(_ notification: Notification) { if isOpen { window.setFrameTopLeftPoint(corner) } }
}
