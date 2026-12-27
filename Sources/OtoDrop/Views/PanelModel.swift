import AppKit

/// The link being entered and the preview for it
@MainActor
final class PanelModel: ObservableObject {
    enum Fetch { case idle, loading, ready(VideoPreview), failed(String) }

    @Published var text = "" { didSet { if text != oldValue { scheduleFetch() } } }
    @Published private(set) var fetch: Fetch = .idle
    @Published private(set) var missing: [String]
    private let locator: ToolLocator
    private let loader: PreviewLoading
    private let clipboard: () -> String?
    private var lastLink = ""
    private var task: Task<Void, Never>?

    init(locator: ToolLocator, loader: PreviewLoading,
         clipboard: @escaping () -> String? = { NSPasteboard.general.string(forType: .string) }) {
        self.locator = locator
        self.loader = loader
        self.clipboard = clipboard
        missing = locator.missing
    }

    var preview: VideoPreview? { if case .ready(let preview) = fetch { return preview }; return nil }

    /// When the panel opens, fills in a new YouTube link from the clipboard
    func refresh() {
        let wasMissing = !missing.isEmpty
        missing = locator.missing
        if wasMissing && missing.isEmpty { scheduleFetch() }
        guard let link = clipboard().flatMap(youtubeURL), link != lastLink else { return }
        lastLink = link
        text = link
    }

    /// Cancels the previous fetch when the link changes, and waits briefly so typing doesn't refetch each time
    func scheduleFetch() {
        task?.cancel()
        guard missing.isEmpty, let link = youtubeURL(text) else { fetch = .idle; return }
        fetch = .loading
        task = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let result: Fetch
            do { result = .ready(try await loader.preview(of: link)) } catch { result = .failed(error.localizedDescription) }
            if !Task.isCancelled { fetch = result }
        }
    }
}
