import Foundation

@MainActor
final class DownloadJob: ObservableObject, Identifiable {
    enum State: Equatable { case running, converting, done, failed(String), cancelled }

    let id = UUID()
    let preview: VideoPreview
    let options: DownloadOptions
    @Published var title: String
    @Published var progress = 0.0
    @Published var state: State = .running
    @Published var file: String?
    var task: Task<Void, Never>?

    init(_ preview: VideoPreview, _ options: DownloadOptions) {
        self.preview = preview
        self.options = options
        title = preview.title
    }

    var active: Bool { state == .running || state == .converting }

    func apply(_ event: YtDlpEvent) {
        guard active else { return }
        switch event {
        case .title(let title): self.title = title
        case .file(let path): file = path
        case .converting: state = .converting
        case .progress(let part, let soundOnly):
            // Video downloads as separate picture and sound files: picture is the first 90%, sound the last 10%
            if !options.video { progress = part }
            else { progress = soundOnly ? 0.9 + part * 0.1 : part * 0.9 }
        case .error: break
        }
    }
}
