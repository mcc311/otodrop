import Foundation

struct SearchResult: Equatable {
    let id, title, channel, duration: String
    var url: String { "https://www.youtube.com/watch?v=" + id }
    var coverURL: URL? { URL(string: "https://i.ytimg.com/vi/\(id)/mqdefault.jpg") }
    var details: String { [channel, duration].filter { !$0.isEmpty }.joined(separator: " · ") }
}

/// Asks YouTube the way its own search page does. This isn't an official interface, so it can stop working at any time.
struct VideoSearch {
    var send: (URLRequest) async throws -> (Data, URLResponse) = { try await WebSession.shared.data(for: $0) }

    func videos(for words: String) async throws -> [SearchResult] {
        guard let (data, response) = try? await send(Self.request(words)), (response as? HTTPURLResponse)?.statusCode == 200,
              let page = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let contents = page["contents"] else {
            try Task.checkCancellation()
            throw UserError(L("The search didn’t work. Try again."))
        }
        var seen = Set<String>()
        return Self.videos(in: contents).filter { seen.insert($0.id).inserted }
    }

    static func request(_ words: String) -> URLRequest {
        var request = URLRequest(url: URL(string: "https://www.youtube.com/youtubei/v1/search?prettyPrint=false")!, timeoutInterval: 10)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let client = ["clientName": "WEB", "clientVersion": "2.20261201.00.00", "hl": Localization.language.isEmpty ? Locale.preferredLanguages.first ?? "en" : Localization.language]
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["context": ["client": client], "query": words, "params": "EgIQAQ=="])   // videos only
        return request
    }

    /// The videos, wherever they are on the page. Live streams have no length and can't be downloaded, so they are left out.
    private static func videos(in part: Any) -> [SearchResult] {
        if let list = part as? [Any] { return list.flatMap(videos) }
        guard let part = part as? [String: Any] else { return [] }
        guard let video = part["videoRenderer"] as? [String: Any] else { return part.keys.sorted().flatMap { videos(in: part[$0]!) } }
        let title = text(video["title"]), duration = text(video["lengthText"])
        guard let id = video["videoId"] as? String, id.wholeMatch(of: #/[A-Za-z0-9_-]{11}/#) != nil, !title.isEmpty, !duration.isEmpty else { return [] }
        return [SearchResult(id: id, title: title, channel: text(video["ownerText"] ?? video["longBylineText"]), duration: duration)]
    }

    private static func text(_ value: Any?) -> String {
        let value = value as? [String: Any]
        return value?["simpleText"] as? String ?? (value?["runs"] as? [[String: Any]])?.compactMap { $0["text"] as? String }.joined() ?? ""
    }
}
