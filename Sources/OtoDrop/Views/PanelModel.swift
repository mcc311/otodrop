import AppKit

/// The link or words being entered, and what was found for them
@MainActor
final class PanelModel: ObservableObject {
    enum Fetch { case idle, loading, ready(VideoPreview), searching, results([SearchResult]), failed(String) }

    @Published var text = "" { didSet { if text != oldValue { chosenFrom = nil; youTubeSelected = false; scheduleFetch() } } }
    @Published private(set) var fetch: Fetch = .idle
    /// The search that the video was chosen from
    @Published private(set) var chosenFrom: (words: String, results: [SearchResult])?
    /// The result that Return opens. The one after the last is the button for more on YouTube.
    @Published private(set) var selected = 0
    /// Return opens the video on YouTube instead of downloading it
    @Published var youTubeSelected = false
    private let loader: PreviewLoading
    private let search: VideoSearch
    private let clipboard: () -> String?
    private let openPage: (URL) -> Void
    private var lastLink = ""
    private var task: Task<Void, Never>?

    init(loader: PreviewLoading, search: VideoSearch = VideoSearch(),
         clipboard: @escaping () -> String? = { NSPasteboard.general.string(forType: .string) },
         openPage: @escaping (URL) -> Void = { NSWorkspace.shared.open($0) }) {
        self.loader = loader
        self.search = search
        self.clipboard = clipboard
        self.openPage = openPage
    }

    var preview: VideoPreview? { if case .ready(let preview) = fetch { return preview }; return nil }

    /// When the panel opens, fills in a new YouTube link from the clipboard
    func refresh() {
        guard let link = clipboard().flatMap(youtubeURL), link != lastLink else { return }
        lastLink = link
        text = link
    }

    /// Only on request, never while typing
    func startSearch() {
        guard let words = searchWords(text) else { return }
        task?.cancel()
        fetch = .searching
        selected = 0
        task = Task {
            let result: Fetch
            do { result = .results(try await search.videos(for: words)) } catch { result = .failed(error.localizedDescription) }
            if !Task.isCancelled { fetch = result }
        }
    }

    /// From Spotlight. A link on the clipboard must not take the place of the words.
    func startSearch(for words: String) {
        lastLink = clipboard().flatMap(youtubeURL) ?? lastLink
        text = words
        startSearch()
    }

    /// Shows the video right away, and reads the rest about it meanwhile
    func choose(_ result: SearchResult) {
        guard case .results(let results) = fetch else { return }
        selected = results.firstIndex(of: result) ?? 0
        let words = text
        text = result.url
        chosenFrom = (words, results)
        fetch = .ready(VideoPreview(result))
        Task {
            let cover = await loadCover(result.coverURL)
            if var preview, preview.url == result.url, preview.cover == nil { preview.cover = cover; fetch = .ready(preview) }
        }
    }

    func select(_ step: Int) {
        guard case .results(let results) = fetch, !results.isEmpty else { return }
        selected = min(max(selected + step, 0), results.count)
    }

    func openVideo() { if let url = preview.flatMap({ URL(string: $0.url) }) { openPage(url) } }
    func searchInBrowser() { if let words = searchWords(text) { openPage(searchPage(words)) } }

    func backToResults() {
        guard let (words, results) = chosenFrom else { return }
        text = words
        fetch = .results(results)
    }

    func tryAgain() { if searchWords(text) != nil { startSearch() } else { scheduleFetch() } }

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
