import Foundation

/// The list of downloads, and the work of running them
@MainActor
final class DownloadStore: ObservableObject {
    @Published var jobs: [DownloadJob] = []
    @Published var activeCount = 0
    let folder: URL
    private let ytDlp: YtDlp

    init(ytDlp: YtDlp, folder: URL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]) {
        self.ytDlp = ytDlp
        self.folder = folder
    }

    /// reuseInfo: reuse what the preview fetched; a retry fetches it again
    func start(_ preview: VideoPreview, _ options: DownloadOptions, reuseInfo: Bool = true) {
        guard !jobs.contains(where: { $0.active && $0.preview.url == preview.url && $0.options.video == options.video }) else { return }
        let job = DownloadJob(preview, options)
        jobs.insert(job, at: 0)
        activeCount += 1
        job.task = Task {
            await run(job, reuseInfo: reuseInfo)
            activeCount -= 1
        }
    }

    func cancel(_ job: DownloadJob) {
        job.state = .cancelled
        job.task?.cancel()
    }
    func retry(_ job: DownloadJob) {
        jobs.removeAll { $0.id == job.id }
        start(job.preview, job.options, reuseInfo: false)
    }
    func clearFinished() { jobs.removeAll { !$0.active } }
    func stopAll() { jobs.filter(\.active).forEach(cancel) }

    private func run(_ job: DownloadJob, reuseInfo: Bool) async {
        let temporary = Leftovers.newDownloadFolder()
        defer { try? FileManager.default.removeItem(at: temporary) }
        let info = reuseInfo ? save(job.preview.info, in: temporary) : nil
        let arguments = YtDlpCommand.download(job.preview.url, job.options, to: folder, temporary: temporary, info: info)
        var lastError: String?
        do {
            let status = try await ytDlp.stream(arguments) { line in
                guard let event = YtDlpEvent(line: line) else { return }
                if case .error(let message) = event { lastError = message }
                job.apply(event)
            }
            guard job.active else { return }
            guard status == 0, job.file != nil else { throw UserError(lastError ?? L("Download failed (code %d)", Int(status))) }
            job.progress = 1
            job.state = .done
        } catch {
            if job.active { job.state = .failed(error.localizedDescription) }
        }
    }

    private func save(_ info: Data, in folder: URL) -> URL? {
        let file = folder.appendingPathComponent("info.json")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try info.write(to: file)
            return file
        } catch { return nil }
    }
}
