import Foundation

/// Where new versions of yt-dlp are published
protocol ReleaseSource {
    func latestVersion() async throws -> String
    func file(_ name: String, version: String) async throws -> Data
}

struct GitHubReleases: ReleaseSource {
    static var failure: UserError { UserError(L("The download failed or was damaged. Try again.")) }
    let repository: String

    /// The "latest" page redirects to .../tag/<version>
    func latestVersion() async throws -> String {
        var request = request("latest")
        request.httpMethod = "HEAD"
        let url = try await load(request).1.url
        guard let url, url.pathComponents.dropLast().last == "tag" else { throw Self.failure }
        return url.lastPathComponent
    }

    func file(_ name: String, version: String) async throws -> Data { try await load(request("download/\(version)/\(name)")).0 }

    private func request(_ path: String) -> URLRequest {
        URLRequest(url: URL(string: "https://github.com/\(repository)/releases/\(path)")!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
    }
    private func load(_ request: URLRequest) async throws -> (Data, URLResponse) {
        let result = try await URLSession.shared.data(for: request)
        guard (result.1 as? HTTPURLResponse)?.statusCode == 200 else { throw Self.failure }
        return result
    }
}
