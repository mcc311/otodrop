import SwiftUI

/// Slides back and forth when value is nil. The native bar doesn't redraw reliably in a menu bar panel.
struct ProgressBar: View {
    let value: Double?

    var body: some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.12))
                if let value {
                    Capsule().fill(Color.accentColor).frame(width: space.size.width * min(max(value, 0), 1))
                } else {
                    TimelineView(.periodic(from: .now, by: 1.0 / 30)) { context in
                        let time = context.date.timeIntervalSinceReferenceDate
                        Capsule().fill(Color.accentColor)
                            .frame(width: space.size.width * 0.3)
                            .offset(x: space.size.width * 0.7 * (0.5 - 0.5 * cos(time * 3)))
                    }
                }
            }
        }
        .frame(height: 5)
        .accessibilityElement()
        .accessibilityLabel(L("Progress"))
        .accessibilityValue(value.map { "\(Int($0 * 100))%" } ?? L("Processing"))
    }
}

/// The main action of a card
struct WideButton: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    init(_ title: String, selected: Bool = true, action: @escaping () -> Void) { self.title = title; self.selected = selected; self.action = action }

    var body: some View {
        let button = Button(action: action) { Text(title).frame(maxWidth: .infinity) }.controlSize(.large)
        if selected { button.buttonStyle(.borderedProminent) } else { button.buttonStyle(.bordered) }
    }
}

struct IconButton: View {
    let symbol, label: String
    let action: () -> Void
    init(_ symbol: String, _ label: String, action: @escaping () -> Void) { self.symbol = symbol; self.label = label; self.action = action }

    var body: some View {
        Button(action: action) { Image(systemName: symbol) }
            .buttonStyle(.borderless).help(label).accessibilityLabel(label)
    }
}
