import SwiftUI
import XCTest
@testable import OtoDrop

@MainActor
final class MenuBarPanelTests: XCTestCase {
    private final class Model: ObservableObject { @Published var height = 80.0 }
    private struct Content: View {
        @ObservedObject var model: Model
        var body: some View { Color.clear.frame(width: 340, height: model.height) }
    }

    func testOpensOnScreenAndGrowsDownwards() async throws {
        _ = NSApplication.shared
        let model = Model(), panel = MenuBarPanel(content: Content(model: model))
        XCTAssertFalse(panel.isOpen)
        panel.open()
        await eventually { panel.isOpen }
        let window = try XCTUnwrap(NSApp.windows.first { $0.isVisible && $0.frame.width == 340 })
        defer { window.close() }
        XCTAssertTrue(NSScreen.screens.contains { $0.visibleFrame.contains(window.frame) }, "\(window.frame)")
        let top = window.frame.maxY
        model.height = 300
        await eventually { window.frame.height == 300 }
        XCTAssertEqual(window.frame.height, 300)
        XCTAssertEqual(window.frame.maxY, top)
        panel.open()
        XCTAssertTrue(panel.isOpen, "opening again doesn't close it")
        window.cancelOperation(nil)
        XCTAssertFalse(panel.isOpen)
    }
}
