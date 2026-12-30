import Foundation

/// The arguments for each way OtoDrop runs yt-dlp
enum YtDlpCommand {
    /// Now and then YouTube never answers a request. Asking again works, so don't wait long.
    private static let connection = ["--socket-timeout", "5"]

    static func preview(_ url: String) -> [String] {
        ["--no-playlist", "--playlist-items", "1", "--no-warnings",
         "--encoding", "utf-8", "-J"] + connection + ["--", url]
    }

    /// `info` is the file with what the preview already fetched, if it can be reused
    static func download(_ url: String, _ options: DownloadOptions, to folder: URL, temporary: URL, info: URL?, subtitles: Subtitles? = nil) -> [String] {
        ["--no-playlist", "--encoding", "utf-8",
         "--force-overwrites", "--embed-metadata", "--embed-thumbnail",
         "--no-simulate", "--progress", "--newline"]
            + connection
            + YtDlpEvent.arguments
            + ["-P", folder.path, "-P", "temp:" + temporary.path, "-o", "%(title).150B [%(id)s].%(ext)s"]
            + format(options)
            + (subtitles.map { self.subtitles($0, options.subtitles, temporary: temporary) } ?? [])
            + (info.map { ["--load-info-json", $0.path] } ?? ["--", url])
    }

    static func subtitles(_ subtitles: Subtitles, _ place: Subtitles.Place, temporary: URL) -> [String] {
        guard place != .off else { return [] }
        return [subtitles.automatic ? "--write-auto-subs" : "--write-subs", "--sub-langs", subtitles.track,
                "--sub-format", "srt/vtt/best", "--convert-subs", "srt",
                "--ignore-errors"]   // a video without its subtitles is better than no video
            + (place == .video ? ["--embed-subs", "-P", "subtitle:" + temporary.path] : [])
    }

    static func format(_ options: DownloadOptions) -> [String] {
        guard options.video else {
            return ["-f", "bestaudio/best", "-x", "--audio-format", "mp3", "--audio-quality", options.quality]
        }
        // Highest resolution up to the limit first, then prefer H.264 + AAC, which QuickTime can play
        let resolution = options.height == 0 ? "res" : "res:\(options.height)"
        return ["-f", "bv*+ba/b", "-S", "\(resolution),fps,vcodec:h264,acodec:aac",
                "--merge-output-format", "mp4", "--remux-video", "mp4"]
    }
}

/// What yt-dlp reports while downloading
enum YtDlpEvent: Equatable {
    case title(String), file(String), converting, progress(Double, soundOnly: Bool), subtitlesFailed, error(String)

    /// Makes yt-dlp print the lines that `init(line:)` understands
    static let arguments = [
        "--progress-template", "download:@P %(progress._percent_str)s %(info.vcodec)s",
        "--print", "before_dl:@T %(title)s",
        "--print", "post_process:@C",
        "--print", "after_move:@F %(filepath)s",
    ]

    init?(line: String) {
        let value = String(line.dropFirst(3))
        if line.hasPrefix("@T ") { self = .title(value) }
        else if line.hasPrefix("@F ") { self = .file(value) }
        else if line.hasPrefix("@C") { self = .converting }
        else if line.hasPrefix("@P ") {
            let parts = value.split(separator: " ")
            guard parts.last != "NA" else { return nil }   // subtitles: done in a moment
            guard let percent = parts.first.flatMap({ Double($0.replacingOccurrences(of: "%", with: "")) }) else { return nil }
            self = .progress(percent / 100, soundOnly: parts.last == "none")
        } else if line.hasPrefix("WARNING:"), line.contains("Unable to download video subtitles") { self = .subtitlesFailed }
        else if let message = Self.errorMessage(in: line) { self = .error(message) }
        else { return nil }
    }

    static func errorMessage(in line: some StringProtocol) -> String? {
        line.hasPrefix("ERROR:") ? line.dropFirst(6).trimmingCharacters(in: .whitespaces) : nil
    }
}
