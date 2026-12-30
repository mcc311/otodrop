import Foundation

/// Which subtitles to download: one track, in the language spoken in the video
struct Subtitles: Equatable {
    enum Place: String, CaseIterable {
        case off, video, file

        var name: String {
            switch self {
            case .off: return L("Off")
            case .video: return L("In the video")
            case .file: return L("SRT file")
            }
        }
    }

    /// The name yt-dlp knows the track by
    let track: String
    /// Made by YouTube's speech recognition, used only if nobody uploaded any
    let automatic: Bool

    /// Reads the output of `yt-dlp -J`. nil = the video has none in its own language
    init?(info: Data?) {
        guard let info, let video = try? JSONSerialization.jsonObject(with: info) as? [String: Any] else { return nil }
        let uploaded = Self.tracks(video["subtitles"]), automatic = Self.tracks(video["automatic_captions"]), original = "-orig"
        let recognized = automatic.first { $0.hasSuffix(original) }
        if let language = video["language"] as? String ?? recognized.map({ String($0.dropLast(original.count)) }) {
            if let track = Self.best(uploaded, for: language) { self.init(track: track, automatic: false) }
            else if let track = recognized ?? automatic.first(where: { $0 == language }) { self.init(track: track, automatic: true) }
            else { return nil }
        } else if let track = uploaded.count == 1 ? uploaded[0] : Self.best(uploaded, for: "en") {
            self.init(track: track, automatic: false)   // YouTube doesn't say what is spoken
        } else { return nil }
    }

    init(track: String, automatic: Bool) { self.track = track; self.automatic = automatic }

    /// yt-dlp reads track names as patterns, so only plain ones are passed on
    private static func tracks(_ list: Any?) -> [String] {
        ((list as? [String: Any]) ?? [:]).keys.filter { $0.wholeMatch(of: #/[A-Za-z0-9][A-Za-z0-9-]*/#) != nil }.sorted()
    }

    /// The same language and script first (zh-TW is zh-Hant), then the same language
    private static func best(_ tracks: [String], for language: String) -> String? {
        func parts(_ code: String) -> (language: String?, script: String?) {
            let full = Locale.Language(identifier: Locale.Language(identifier: code).maximalIdentifier)
            return (full.languageCode?.identifier, full.script?.identifier)
        }
        let wanted = parts(language)
        return tracks.first { $0 == language } ?? tracks.first { parts($0) == wanted } ?? tracks.first { parts($0).language == wanted.language }
    }
}
