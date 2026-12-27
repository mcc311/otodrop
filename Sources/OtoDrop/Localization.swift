import Foundation

/// Finds the translated text. Keys are the English text; translations live in lang/<language>.lproj/Localizable.strings.
enum Localization {
    /// Empty = follow the system
    static var language = ""
    static var bundle = Bundle.main
    static var languages: [String] { bundle.localizations.filter { $0 != "Base" }.sorted() }

    static func text(_ key: String) -> String {
        let chosen = language.isEmpty ? nil : bundle.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:))
        return (chosen ?? bundle).localizedString(forKey: key, value: nil, table: nil)
    }
}

func L(_ key: String, _ arguments: CVarArg...) -> String {
    let text = Localization.text(key)
    return arguments.isEmpty ? text : String(format: text, arguments: arguments)
}
