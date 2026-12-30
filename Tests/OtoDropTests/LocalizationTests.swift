import XCTest
@testable import OtoDrop

final class LocalizationTests: XCTestCase {
    private let folder = project.appendingPathComponent("lang")

    override func setUp() { Localization.bundle = Bundle(path: folder.path)! }
    override func tearDown() { Localization.bundle = .main; Localization.language = "" }

    func testEveryLanguageHasEveryText() throws {
        let sources = FileManager.default.enumerator(at: project.appendingPathComponent("Sources"), includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        let pattern = try Regex(#"\bL\("([^"]*)""#)
        var used = Set(try sources.flatMap { try String(contentsOf: $0, encoding: .utf8).matches(of: pattern).map { String($0.output[1].substring!) } })
        // The actions for Spotlight are written differently: Summary("Search for \\(\\.$words)") is looked up as "Search for ${words}"
        let actions = try String(contentsOf: project.appendingPathComponent("Sources/OtoDrop/Services/Shortcuts.swift"), encoding: .utf8)
        for match in actions.matches(of: try Regex(#"(?:title: LocalizedStringResource = |IntentDescription\(|\(title: |Summary\(|TypeDisplayRepresentation = )"((?:\\\(\\\.\$\w+\)|[^"])*)""#)) {
            used.insert(String(match.output[1].substring!).replacing(#/\\\(\\\.(\$)(\w+)\)/#) { "${\($0.output.2)}" })
        }
        XCTAssertTrue(used.contains("Download ${link} as ${format}"))
        XCTAssertGreaterThan(used.count, 40)
        XCTAssertEqual(Localization.languages.count, 11)
        for language in Localization.languages {
            let table = try XCTUnwrap(NSDictionary(contentsOf: folder.appendingPathComponent("\(language).lproj/Localizable.strings")) as? [String: String], language)
            XCTAssertEqual(Set(table.keys), used, language)
            for (key, text) in table { XCTAssertEqual(placeholders(key), placeholders(text), "\(language): \(key)") }
        }
    }
    private func placeholders(_ text: String) -> [String] { text.matches(of: #/%[@d%]/#).map { String($0.output) }.sorted() }

    func testSwitchesLanguage() {
        Localization.language = "zh-Hant"
        XCTAssertEqual(L("Downloading %d%%", 62), "下載中 62%")
        Localization.language = "en"
        XCTAssertEqual(L("Downloading %d%%", 62), "Downloading 62%")
        Localization.language = "xx"
        XCTAssertFalse(L("Try Again").isEmpty)
    }
}
