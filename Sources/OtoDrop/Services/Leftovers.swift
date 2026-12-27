import Foundation

/// Temporary folders. Quitting during a download or setup leaves them behind, so they are removed at the next launch.
enum Leftovers {
    private static let download = "otodrop-", setup = "staging-"

    static func newDownloadFolder() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent(download + UUID().uuidString) }
    static func newSetupFolder(in support: URL) -> URL { support.appendingPathComponent(setup + UUID().uuidString) }

    static func remove(support: URL, temporary: URL = FileManager.default.temporaryDirectory) {
        let fm = FileManager.default
        for (folder, prefix) in [(temporary, download), (support, setup)] {
            let items = (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for item in items where item.lastPathComponent.hasPrefix(prefix) { try? fm.removeItem(at: item) }
        }
    }
}
