import Foundation

/// Sets up and updates yt-dlp and Deno for people who don't already have them, for example from Homebrew
@MainActor
final class Toolbox: ObservableObject {
    enum State: Equatable { case idle, working(Double), upToDate, failed(String) }
    static let downloadMegabytes = 90
    @Published var state: State = .idle

    private let locator: ToolLocator
    private let installer: ToolInstaller
    private let defaults: UserDefaults

    init(locator: ToolLocator, installer: ToolInstaller, defaults: UserDefaults = .standard) {
        self.locator = locator
        self.installer = installer
        self.defaults = defaults
    }

    var working: Bool { if case .working = state { return true }; return false }
    var managesYtDlp: Bool { locator.isOwn("yt-dlp") }
    var ytDlpVersion: String { installer.version(of: .ytDlp) ?? "" }

    func setUp() async { await install([.ytDlp, .deno].filter { locator.find($0.name) == nil }) }
    func update() async { await install([.ytDlp, .deno].filter { installer.version(of: $0) != nil }) }

    /// YouTube changes often, so look for a new yt-dlp once a day
    func updateDaily(now: Date = .now) async {
        let key = "lastToolCheck"
        guard managesYtDlp, !working, now.timeIntervalSince1970 - defaults.double(forKey: key) > 86400 else { return }
        defaults.set(now.timeIntervalSince1970, forKey: key)
        await install([.ytDlp])
        state = .idle   // nobody asked for this check, so don't report on it
    }

    private func install(_ tools: [ManagedTool]) async {
        guard !working else { return }
        state = .working(0)
        do {
            for (index, tool) in tools.enumerated() {
                try await installer.install(tool) { part in
                    // Leave a little room for checking and unpacking
                    if self.working { self.state = .working((Double(index) + part * 0.95) / Double(tools.count)) }
                }
            }
            state = .upToDate
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
