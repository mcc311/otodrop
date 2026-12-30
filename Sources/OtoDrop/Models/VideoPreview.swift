import AppKit

struct VideoPreview {
    let url: String
    let title: String
    let channel: String
    let duration: String
    let coverURL: URL?
    let info: Data?         // full yt-dlp info, reused for the download; nil = not read yet
    var cover: NSImage?
}

extension VideoPreview {
    /// What a search already tells about a video
    init(_ result: SearchResult) {
        self.init(url: result.url, title: result.title, channel: result.channel, duration: result.duration, coverURL: result.coverURL, info: nil)
    }

    /// Reads the output of `yt-dlp -J`
    init(info: Data, url: String) throws {
        guard let video = try? JSONSerialization.jsonObject(with: info) as? [String: Any] else {
            throw UserError(L("Couldn’t read the video information"))
        }
        if video["_type"] as? String == "playlist" { throw UserError(L("This is a playlist or channel. Paste the link to a single video.")) }
        if video["is_live"] as? Bool == true { throw UserError(L("This is a live stream. You can download it after it ends.")) }
        self.init(url: url,
                  title: video["title"] as? String ?? url,
                  channel: video["channel"] as? String ?? video["uploader"] as? String ?? "",
                  duration: Self.clock((video["duration"] as? NSNumber)?.intValue ?? 0),
                  coverURL: (video["id"] as? String).flatMap { URL(string: "https://i.ytimg.com/vi/\($0)/mqdefault.jpg") },
                  info: info)
    }

    static func clock(_ seconds: Int) -> String {
        guard seconds > 0 else { return "" }
        let (h, m, s) = (seconds / 3600, seconds / 60 % 60, seconds % 60)
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}
