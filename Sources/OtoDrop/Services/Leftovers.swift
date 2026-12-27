import Foundation

/// Files that are no longer needed. Quitting during a download or update leaves some behind, so they are removed at the next launch.
enum Leftovers {
    private static let download = "otodrop-", update = "staging-"
    private static let fromVersion1_1 = ["yt-dlp", "deno"]   // it kept its tools in these folders

    static func newDownloadFolder() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent(download + UUID().uuidString) }
    static func newUpdateFolder(in updates: URL) -> URL { updates.appendingPathComponent(update + UUID().uuidString) }

    static func remove(tools: Tools, temporary: URL = FileManager.default.temporaryDirectory) {
        let current = tools.ytDlp?.file
        remove(in: temporary) { $0.lastPathComponent.hasPrefix(download) }
        remove(in: tools.updates) { item in
            let name = item.lastPathComponent
            return name.hasPrefix(update) || fromVersion1_1.contains(name)
                || (name.hasPrefix(Tools.fileName(ofYtDlp: "")) && item.path != current?.path)
        }
    }

    private static func remove(in folder: URL, where unneeded: (URL) -> Bool) {
        let fm = FileManager.default
        for name in (try? fm.contentsOfDirectory(atPath: folder.path)) ?? [] {
            let item = folder.appendingPathComponent(name)
            if unneeded(item) { try? fm.removeItem(at: item) }
        }
    }
}
