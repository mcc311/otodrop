import AppKit

/// The link being entered and the preview for it
@MainActor
final class PanelModel: ObservableObject {
    enum Fetch { case idle, loading, ready(VideoPreview), failed(String) }

    @Published var text = "" { didSet { if text != oldValue { scheduleFetch() } } }
    @Published private(set) var fetch: Fetch = .idle
    private let loader: PreviewLoading
    private let clipboard: () -> String?
    private var lastLink = ""
    private var task: Task<Void, Never>?

    init(loader: PreviewLoading,
         clipboard: @escaping () -> String? = { NSPasteboard.general.string(forType: .string) }) {
        self.loader = loader
        self.clipboard = clipboard
    }

    var preview: VideoPreview? { if case .ready(let preview) = fetch { return preview }; return nil }

    /// When the panel opens, fills in a new YouTube link from the clipboard
    func refresh() {
        guard let link = clipboard().flatMap(youtubeURL), link != lastLink else { return }
        lastLink = link
        text = link
    }

    /// Cancels the previous fetch when the link changes, and waits briefly so typing doesn't refetch each time
    func scheduleFetch() {
        task?.cancel()
        guard let link = youtubeURL(text) else { fetch = .idle; return }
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
