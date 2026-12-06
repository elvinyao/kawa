import Foundation
import Testing
@testable import Kawa

/// Checks the compiled string tables in the app bundle, so a missing or
/// broken translation fails the build instead of showing English or crashing
/// on a format string.
@Suite struct LocalizationTests {
  nonisolated static let languages = ["de", "es", "fr", "it", "ja", "ko", "pt-BR", "ru", "zh-Hans", "zh-Hant"]

  nonisolated private static func table(_ language: String) -> [String: String]? {
    guard
      let url = Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language),
      let dictionary = NSDictionary(contentsOf: url) as? [String: String]
    else {
      return nil
    }
    return dictionary
  }

  /// The union of keys in all languages: every UI string is translated, so
  /// every language should have all of them.
  nonisolated private static let allKeys: Set<String> = languages.reduce(into: []) { keys, language in
    keys.formUnion(table(language).map { Array($0.keys) } ?? [])
  }

  @Test func appIsLocalized() {
    #expect(Set(Bundle.main.localizations).isSuperset(of: Self.languages))
    #expect(Self.allKeys.count > 40)
  }

  @Test(arguments: languages)
  func everyStringIsTranslated(language: String) throws {
    let table = try #require(Self.table(language), "No Localizable.strings for \(language)")
    let missing = Self.allKeys.subtracting(table.keys)
    #expect(missing.isEmpty, "Missing in \(language): \(missing.sorted())")
  }

  @Test(arguments: languages)
  func formatSpecifiersMatch(language: String) throws {
    let table = try #require(Self.table(language))
    for (key, value) in table {
      #expect(Self.specifiers(in: key) == Self.specifiers(in: value), "\(language): \(key) → \(value)")
      #expect(key.hasSuffix("…") == value.hasSuffix("…"), "\(language): ellipsis in \(key) → \(value)")
    }
  }

  nonisolated private static func specifiers(in string: String) -> [String] {
    let regex = try! NSRegularExpression(pattern: "%(?:\\d+\\$)?[@dDuUxXfeEgGcCsSp]")
    let range = NSRange(string.startIndex..., in: string)
    return regex.matches(in: string, range: range)
      .map { (string as NSString).substring(with: $0.range) }
      .map { $0.replacingOccurrences(of: #"\d+\$"#, with: "", options: .regularExpression) }
      .sorted()
  }
}
