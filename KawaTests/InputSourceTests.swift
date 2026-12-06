import Carbon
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
