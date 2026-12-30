import SwiftUI

struct SearchResults: View {
    let results: [SearchResult]
    let selected: Int
    let choose: (SearchResult) -> Void
    let more: () -> Void
    private static let moreID = "more"   // shorter than a video's id

    var body: some View {
        if results.isEmpty {
            Text(L("Nothing found")).font(.caption).foregroundStyle(.secondary)
            moreButton
        } else {
            ScrollViewReader { list in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                            Button { choose(result) } label: { ResultRow(result: result, selected: index == selected) }.buttonStyle(.plain)
                                .accessibilityAddTraits(index == selected ? .isSelected : [])
                        }
                        moreButton.id(Self.moreID)
                    }
                }
                .onAppear { show(selected, in: list) }
                .onChange(of: selected) { show(selected, in: list) }
            }
            .frame(height: min(CGFloat(results.count) * 53 + 34, 318))   // Fixed: the menu bar panel collapses flexible heights to 0
            .padding(-4)   // the text and covers line up with the rest of the panel
        }
    }

    private func show(_ index: Int, in list: ScrollViewProxy) {
        list.scrollTo(results.indices.contains(index) ? results[index].id : Self.moreID)
    }

    private var moreButton: some View {
        Button(action: more) {
            Label(L("More on YouTube"), systemImage: "arrow.up.right").font(.callout).foregroundStyle(Color.accentColor)
                .frame(maxWidth: .infinity).frame(height: 34)
                .background(!results.isEmpty && selected == results.count ? Color.accentColor.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(!results.isEmpty && selected == results.count ? .isSelected : [])
    }
}

private struct ResultRow: View {
    let result: SearchResult
    let selected: Bool
    @State private var cover: NSImage?

    var body: some View {
        HStack(spacing: 8) {
            Cover(image: cover).frame(width: 80, height: 45).clipShape(RoundedRectangle(cornerRadius: 4))
            VStack(alignment: .leading, spacing: 2) {
                Text(result.title).font(.callout).lineLimit(2).multilineTextAlignment(.leading)
                Text(result.details).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .frame(height: 45)
        .padding(4)
        .background(selected ? Color.accentColor.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 7))
        .contentShape(Rectangle())
        .help(result.title)
        .task { if cover == nil { cover = await loadCover(result.coverURL) } }
    }
}
