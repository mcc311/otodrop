import Foundation

@MainActor
final class Preferences: ObservableObject {
    @Published var options: DownloadOptions { didSet { saveOptions() } }
    /// Empty = follow the system
    @Published var language: String {
        didSet {
            defaults.set(language, forKey: "language")
            Localization.language = language
        }
    }
    /// Where finished files go
    @Published var folder: URL { didSet { defaults.set(folder.path, forKey: "folder") } }
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        var saved = DownloadOptions()
        saved.video = defaults.bool(forKey: "video")
        if let height = defaults.object(forKey: "height") as? Int, DownloadOptions.heights.contains(height) { saved.height = height }
        if let quality = defaults.string(forKey: "quality"), DownloadOptions.qualities.contains(quality) { saved.quality = quality }
        if let place = defaults.string(forKey: "subtitles").flatMap(Subtitles.Place.init) { saved.subtitles = place }
        options = saved
        language = defaults.string(forKey: "language") ?? ""
        folder = defaults.string(forKey: "folder").map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
        Localization.language = language
    }

    private func saveOptions() {
        defaults.set(options.video, forKey: "video")
        defaults.set(options.height, forKey: "height")
        defaults.set(options.quality, forKey: "quality")
        defaults.set(options.subtitles.rawValue, forKey: "subtitles")
    }
}
