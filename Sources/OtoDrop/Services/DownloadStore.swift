import Foundation

/// The list of downloads, and the work of running them
@MainActor
final class DownloadStore: ObservableObject {
    @Published var jobs: [DownloadJob] = []
    @Published var activeCount = 0
    /// Asked at the start of each download, so a changed setting applies right away
    private let currentFolder: () -> URL
    var folder: URL { currentFolder() }
    private let ytDlp: YtDlp

    init(ytDlp: YtDlp, folder: @escaping () -> URL) {
        self.ytDlp = ytDlp
        currentFolder = folder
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
        let folder = folder
        // yt-dlp would create the folder, for example in place of a drive that isn't connected
        guard folder.isExistingFolder else {
            job.state = .failed(L("The folder “%@” can’t be found. Choose another one in Settings.", folder.lastPathComponent))
            return
        }
        let temporary = Leftovers.newDownloadFolder()
        defer { try? FileManager.default.removeItem(at: temporary) }
        var known = job.preview.info
        if known == nil, job.options.wantsSubtitles {   // which subtitles there are
            known = try? await ytDlp.capture(YtDlpCommand.preview(job.preview.url)).output
            guard job.active else { return }
        }
        let info = reuseInfo ? known.flatMap { save($0, in: temporary) } : nil
        let subtitles = job.options.wantsSubtitles ? Subtitles(info: known) : nil
        func attempt(info: URL?) async throws {
            job.startOver(note: job.options.wantsSubtitles && subtitles == nil ? L("No subtitles") : nil)
            try await download(job, YtDlpCommand.download(job.preview.url, job.options, to: folder, temporary: temporary, info: info, subtitles: subtitles))
        }
        do {
            do { try await attempt(info: info) }
            catch let error as UserError where info != nil && job.active && error.isRefusedLink {
                // The links from the preview expire after a few hours, so fetch new ones, once
                try await attempt(info: nil)
            }
            guard job.active else { return }
            job.progress = 1
            job.state = .done
        } catch {
            if job.active { job.state = .failed(error.localizedDescription) }
        }
    }

    private func download(_ job: DownloadJob, _ arguments: [String]) async throws {
        var lastError: String?
        let status = try await ytDlp.stream(arguments) { line in
            guard let event = YtDlpEvent(line: line) else { return }
            if case .error(let message) = event { lastError = message }
            job.apply(event)
        }
        guard job.active else { return }
        guard status == 0, job.file != nil else { throw UserError(lastError ?? L("Download failed (code %d)", Int(status))) }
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

private extension UserError {
    /// What YouTube answers when a download link has expired
    var isRefusedLink: Bool { localizedDescription.contains("HTTP Error 403") }
}

extension URL {
    var isExistingFolder: Bool {
        var isFolder: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isFolder) && isFolder.boolValue
    }
}
