import Foundation

/// Accepts only http(s) YouTube links
func youtubeURL(_ text: String) -> String? {
    let link = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !link.contains(where: { $0.isWhitespace }),
          let parts = URLComponents(string: link),
          let scheme = parts.scheme?.lowercased(), ["http", "https"].contains(scheme),
          let host = parts.host?.lowercased(),
          host == "youtu.be" || host == "youtube.com" || host.hasSuffix(".youtube.com"),
          parts.path.count > 1
    else { return nil }
    return link
}
