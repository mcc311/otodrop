import Foundation

/// The app's own requests. They use no cookies, and keep no cache or other website data on this Mac.
enum WebSession {
    static let shared: URLSession = {
        let settings = URLSessionConfiguration.ephemeral
        settings.httpCookieStorage = nil
        return URLSession(configuration: settings)
    }()

    /// Up to 1.3.0, cookies from GitHub and covers from YouTube were stored
    static func removeStoredData() {
        HTTPCookieStorage.shared.removeCookies(since: .distantPast)
        URLCache.shared.removeAllCachedResponses()
    }
}
