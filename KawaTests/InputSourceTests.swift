import Carbon
import KeyboardShortcuts
import Foundation
import Testing
@testable import Kawa

@Suite struct InputSourceTests {
  private let inputMode = kTISTypeKeyboardInputMode as String
  private let layout = kTISTypeKeyboardLayout as String

  @Test(arguments: [
    ["zh-Hans"], ["zh-Hant"], ["zh-Hant", "en"], ["ja"], ["ko"], ["vi"],
  ])
  func cjkvInputMethods(languages: [String]) {
    #expect(InputSource.isCJKVInputMethod(type: inputMode, languages: languages))
  }

  @Test(arguments: [
    ["en"], ["de"], ["ru"], [], ["en", "ja"],
  ])
  func otherInputMethods(languages: [String]) {
    #expect(!InputSource.isCJKVInputMethod(type: inputMode, languages: languages))
  }

  @Test func layoutsAreNeverCJKV() {
    // e.g. the "2-Set Korean" layout used by some third-party tools.
    #expect(!InputSource.isCJKVInputMethod(type: layout, languages: ["ko"]))
    #expect(!InputSource.isCJKVInputMethod(type: layout, languages: ["zh-Hans"]))
  }

  @Test func unknownTypeIsTreatedAsInputMethod() {
    #expect(InputSource.isCJKVInputMethod(type: nil, languages: ["ja"]))
  }

  @Test func shortcutNameMatchesKawa1Storage() {
    // Kawa 1.x stored shortcuts under the ID with "." replaced by "-".
    let name = InputSource.shortcutName(forID: "com.apple.inputmethod.SCIM.ITABC")
    #expect(name.rawValue == "com-apple-inputmethod-SCIM-ITABC")
  }

  @Test func iconURLVariants() {
    let url = URL(fileURLWithPath: "/Library/Input Methods/Foo.app/Contents/Resources/icon.png")
    #expect(url.retinaImageURL.path == "/Library/Input Methods/Foo.app/Contents/Resources/icon@2x.png")
    #expect(url.tiffImageURL.path == "/Library/Input Methods/Foo.app/Contents/Resources/icon.tiff")
  }
}

@Suite struct MenuBarTests {
  @Test func shortNamesAreKept() {
    #expect(StatusMenuController.abbreviated("ABC") == "ABC")
    #expect(StatusMenuController.abbreviated("2-Set Korean") == "2-Set Korean")
    #expect(StatusMenuController.abbreviated("简体拼音") == "简体拼音")
  }

  @Test func qualifiersAreDropped() {
    #expect(StatusMenuController.abbreviated("Pinyin – Simplified") == "Pinyin")
    #expect(StatusMenuController.abbreviated("Zhuyin (Traditional)") == "Zhuyin")
    #expect(StatusMenuController.abbreviated("Romaji - Japanese IME") == "Romaji")
  }

  @Test func longNamesAreTruncated() {
    #expect(StatusMenuController.abbreviated("Hiragana (Google Japanese Input)") == "Hiragana")
    #expect(StatusMenuController.abbreviated("Unicode Hex Input") == "Unicode Hex…")
  }

  @Test func menuBarStyleRawValuesAreStable() {
    #expect(MenuBarStyle.allCases.map(\.rawValue) == ["app-icon", "source-icon", "source-name"])
  }
}

@Suite struct CycleTests {
  @Test func advancesAndWrapsAround() {
    let ids = ["a", "b", "c"]
    #expect(Cycle.nextID(after: "a", among: ids) == "b")
    #expect(Cycle.nextID(after: "b", among: ids) == "c")
    #expect(Cycle.nextID(after: "c", among: ids) == "a")
  }

  @Test func startsAtFirstWhenCurrentIsNotAMember() {
    #expect(Cycle.nextID(after: "x", among: ["a", "b"]) == "a")
    #expect(Cycle.nextID(after: nil, among: ["a", "b"]) == "a")
  }

  @Test func emptyCycleHasNoNext() {
    #expect(Cycle.nextID(after: "a", among: []) == nil)
  }

  @Test func actionIDIsNotAnInputSourceShortcutName() {
    #expect(Cycle.shortcutName.rawValue == "kawa-cycle")
    #expect(!Cycle.actionID.isEmpty)
  }
}

@Suite struct AppRuleTests {
  private let rules = [
    AppRule(bundleID: "com.apple.Terminal", sourceID: "com.apple.keylayout.ABC"),
    AppRule(bundleID: "com.tencent.xinWeChat", sourceID: "com.apple.inputmethod.SCIM.ITABC"),
  ]

  @Test func findsRuleForApp() {
    #expect(AppRule.sourceID(for: "com.apple.Terminal", in: rules) == "com.apple.keylayout.ABC")
    #expect(AppRule.sourceID(for: "com.tencent.xinWeChat", in: rules) == "com.apple.inputmethod.SCIM.ITABC")
  }

  @Test func noRuleForOtherApps() {
    #expect(AppRule.sourceID(for: "com.apple.Safari", in: rules) == nil)
    #expect(AppRule.sourceID(for: nil, in: rules) == nil)
  }

  @Test func rulesRoundTripThroughJSON() throws {
    let data = try JSONEncoder().encode(rules)
    #expect(try JSONDecoder().decode([AppRule].self, from: data) == rules)
  }
}

@Suite struct SuggestedShortcutsTests {
  @Test func assignsDigitsInOrder() {
    let result = SuggestedShortcuts.make(for: ["a", "b", "c"], isTaken: { _ in false })
    #expect(result["a"] == .init(.one, modifiers: [.control, .option]))
    #expect(result["b"] == .init(.two, modifiers: [.control, .option]))
    #expect(result["c"] == .init(.three, modifiers: [.control, .option]))
  }

  @Test func skipsTakenShortcuts() {
    let taken = KeyboardShortcuts.Shortcut(.one, modifiers: [.control, .option])
    let result = SuggestedShortcuts.make(for: ["a", "b"], isTaken: { $0 == taken })
    #expect(result["a"] == .init(.two, modifiers: [.control, .option]))
    #expect(result["b"] == .init(.three, modifiers: [.control, .option]))
  }

  @Test func stopsAfterNine() {
    let ids = (1...12).map { "source\($0)" }
    let result = SuggestedShortcuts.make(for: ids, isTaken: { _ in false })
    #expect(result.count == 9)
    #expect(result["source10"] == nil)
    #expect(Set(result.values).count == 9)
  }
}
