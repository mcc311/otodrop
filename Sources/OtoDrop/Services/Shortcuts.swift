import AppIntents

/// What OtoDrop offers in Spotlight and the Shortcuts app
struct DownloadVideo: AppIntent {
    static let title: LocalizedStringResource = "Download YouTube Video"
    static let description = IntentDescription("Saves a YouTube video as MP3 or MP4.")

    @Parameter(title: "Link") var link: String
    @Parameter(title: "Format", default: .mp3) var format: FileFormat

    static var parameterSummary: some ParameterSummary { Summary("Download \(\.$link) as \(\.$format)") }

    @MainActor func perform() async throws -> some IntentResult {
        guard let url = youtubeURL(link) else { throw UserError(L("This isn’t a YouTube link")) }
        let app = AppServices.shared
        try await app.download(url, video: format == .mp4)
        app.menuBar.open()   // shows the progress
        return .result()
    }
}

enum FileFormat: String, AppEnum {
    case mp3, mp4
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Format"
    static let caseDisplayRepresentations: [FileFormat: DisplayRepresentation] = [.mp3: "MP3", .mp4: "MP4"]
}

struct SearchYouTube: AppIntent {
    static let title: LocalizedStringResource = "Search YouTube"
    static let description = IntentDescription("Shows the videos in OtoDrop, ready to download.")

    @Parameter(title: "Words") var words: String

    static var parameterSummary: some ParameterSummary { Summary("Search YouTube for \(\.$words)") }

    @MainActor func perform() async throws -> some IntentResult {
        let app = AppServices.shared
        app.panel.startSearch(for: words)
        app.menuBar.open()
        return .result()
    }
}

struct OtoDropShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: DownloadVideo(), phrases: ["Download a video with \(.applicationName)"], shortTitle: "Download YouTube Video", systemImageName: "arrow.down.circle")
        AppShortcut(intent: SearchYouTube(), phrases: ["Search YouTube with \(.applicationName)"], shortTitle: "Search YouTube", systemImageName: "magnifyingglass")
    }
}

/// Lets Spotlight show the reason when a download can't start
extension UserError: CustomLocalizedStringResourceConvertible {
    var localizedStringResource: LocalizedStringResource { "\(message)" }
}
