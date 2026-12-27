import Foundation

/// Where tools are published
protocol ReleaseSource {
    func latestVersion(of repository: String) async throws -> String
    func text(_ file: String, version: String, of repository: String) async throws -> String
    func download(_ file: String, version: String, of repository: String, to target: URL, progress: @escaping (Double) -> Void) async throws
}

struct GitHubReleases: ReleaseSource {
    static var failure: UserError { UserError(L("The download failed or was damaged. Try again.")) }

    /// The "latest" page redirects to .../tag/<version>
    func latestVersion(of repository: String) async throws -> String {
        var request = URLRequest(url: page(repository, "latest"), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        request.httpMethod = "HEAD"
        let reply = try await URLSession.shared.data(for: request).1
        try Self.check(reply)
        guard let url = reply.url, url.pathComponents.dropLast().last == "tag" else { throw Self.failure }
        return url.lastPathComponent
    }

    func text(_ file: String, version: String, of repository: String) async throws -> String {
        let (data, reply) = try await URLSession.shared.data(from: page(repository, "download/\(version)/\(file)"))
        try Self.check(reply)
        return String(decoding: data, as: UTF8.self)
    }

    func download(_ file: String, version: String, of repository: String, to target: URL, progress: @escaping (Double) -> Void) async throws {
        try Self.check(await FileDownload.run(page(repository, "download/\(version)/\(file)"), to: target, progress: progress))
    }

    private func page(_ repository: String, _ path: String) -> URL { URL(string: "https://github.com/\(repository)/releases/\(path)")! }
    private static func check(_ reply: URLResponse) throws {
        guard (reply as? HTTPURLResponse)?.statusCode == 200 else { throw failure }
    }
}

/// A download that reports progress
private final class FileDownload: NSObject, URLSessionDownloadDelegate {
    private let target: URL
    private let progress: (Double) -> Void
    private var done: CheckedContinuation<URLResponse, Error>?
    private var moveError: Error?

    private init(_ target: URL, _ progress: @escaping (Double) -> Void) {
        self.target = target
        self.progress = progress
    }

    static func run(_ url: URL, to target: URL, progress: @escaping (Double) -> Void) async throws -> URLResponse {
        let download = FileDownload(target, progress)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30
        let session = URLSession(configuration: configuration, delegate: download, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        return try await withCheckedThrowingContinuation { done in
            download.done = done
            session.downloadTask(with: url).resume()
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData: Int64,
                    totalBytesWritten written: Int64, totalBytesExpectedToWrite expected: Int64) {
        if expected > 0 { progress(Double(written) / Double(expected)) }
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo file: URL) {
        do { try FileManager.default.moveItem(at: file, to: target) } catch { moveError = error }
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error ?? moveError { done?.resume(throwing: error) }
        else if let reply = task.response { done?.resume(returning: reply) }
        else { done?.resume(throwing: URLError(.badServerResponse)) }
        done = nil
    }
}
