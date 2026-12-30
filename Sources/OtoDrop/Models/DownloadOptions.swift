import Foundation

struct DownloadOptions: Equatable {
    var video = false        // the button used last
    var height = 1080        // 0 = highest
    var quality = "0"        // yt-dlp --audio-quality
    var subtitles = Subtitles.Place.off   // videos only

    static let heights = [0, 2160, 1440, 1080, 720, 480]
    static let qualities = ["0", "320K", "192K", "128K"]

    static func name(ofHeight height: Int) -> String {
        switch height {
        case 0: return L("Highest")
        case 2160: return "4K"
        default: return "\(height)p"
        }
    }
    static func name(ofQuality quality: String) -> String {
        quality == "0" ? L("Best") : quality.replacingOccurrences(of: "K", with: " kbps")
    }

    var wantsSubtitles: Bool { video && subtitles != .off }
    var format: String { video ? "MP4" : "MP3" }
}
