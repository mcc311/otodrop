import AppKit

@MainActor
protocol PreviewLoading {
    func preview(of url: String) async throws -> VideoPreview
}

@MainActor
struct PreviewLoader: PreviewLoading {
    let ytDlp: YtDlp

    func preview(of url: String) async throws -> VideoPreview {
        let result = try await ytDlp.capture(YtDlpCommand.preview(url))
        guard result.status == 0 else {
            let message = result.errors.split(separator: "\n").compactMap { YtDlpEvent.errorMessage(in: $0) }.last
            throw UserError(message ?? L("Couldn’t read the video information"))
        }
        var preview = try VideoPreview(info: result.output, url: url)
        preview.cover = await loadCover(preview.coverURL)
        return preview
    }
}

func loadCover(_ url: URL?) async -> NSImage? {
    guard let url else { return nil }
    return try? await NSImage(data: WebSession.shared.data(for: URLRequest(url: url, timeoutInterval: 10)).0)
}
