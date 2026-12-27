import XCTest
@testable import OtoDrop

let project = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

/// A new empty folder that is removed after the test
func temporaryFolder(_ test: XCTestCase) throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("test-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    test.addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
    return folder
}

func writeScript(_ body: String, to file: URL) throws {
    try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try ("#!/bin/sh\n" + body + "\n").write(to: file, atomically: true, encoding: .utf8)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
}

/// Stand-ins for the bundled programs. The script replaces Python, and gets the path of yt-dlp as "$4".
func fakeTools(_ test: XCTestCase, python script: String) throws -> Tools {
    let folder = try temporaryFolder(test)
    let tools = Tools(bundled: folder.appendingPathComponent("tools"), updates: folder.appendingPathComponent("Application Support"))
    try writeScript(script, to: tools.bundled.appendingPathComponent("python/bin/python3"))
    try writeScript("echo 1", to: tools.bundled.appendingPathComponent(Tools.fileName(ofYtDlp: "1")))
    return tools
}

func freshDefaults(_ test: XCTestCase) -> UserDefaults {
    let name = "OtoDropTests-" + UUID().uuidString
    test.addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
    return UserDefaults(suiteName: name)!
}

/// Waits without blocking the main actor
@MainActor
func eventually(upTo seconds: Double = 5, until condition: () -> Bool) async {
    let end = Date().addingTimeInterval(seconds)
    while !condition() && Date() < end { try? await Task.sleep(for: .milliseconds(20)) }
}

extension VideoPreview {
    static func sample(_ url: String = "https://youtu.be/abc", cover: NSImage? = nil) -> VideoPreview {
        VideoPreview(url: url, title: "Sample", channel: "Channel", duration: "1:00", coverURL: nil, info: Data("{}".utf8), cover: cover)
    }
}
