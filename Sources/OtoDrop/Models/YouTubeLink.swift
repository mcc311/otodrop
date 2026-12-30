import Foundation

/// Words to search for, unless the text is some kind of link
func searchWords(_ text: String) -> String? {
    let words = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    return words.isEmpty || words.contains("://") || words.lowercased().hasPrefix("www.") ? nil : words
}

/// YouTube's own page of results, for the browser: more results, or when OtoDrop's search doesn't work
func searchPage(_ words: String) -> URL {
    var page = URLComponents(string: "https://www.youtube.com/results")!
    page.queryItems = [URLQueryItem(name: "search_query", value: words)]
    page.percentEncodedQuery = page.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
    return page.url!
}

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
