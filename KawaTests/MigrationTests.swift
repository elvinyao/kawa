import AppKit
import KeyboardShortcuts
import Testing
@testable import Kawa

@Suite struct MigrationTests {
  /// Archives a shortcut the way MASShortcut did in Kawa 1.x.
  private func masArchive(keyCode: Int, modifiers: NSEvent.ModifierFlags) throws -> Data {
    let archiver = NSKeyedArchiver(requiringSecureCoding: false)
    archiver.setClassName("MASShortcut", for: LegacyMASShortcut.self)
    archiver.encode(LegacyMASShortcut(keyCode: keyCode, modifierFlags: modifiers.rawValue), forKey: NSKeyedArchiveRootObjectKey)
    archiver.finishEncoding()
    return archiver.encodedData
  }

  /// Encodes a shortcut the way KeyboardShortcuts stores it.
  private func keyboardShortcutsJSON(_ shortcut: KeyboardShortcuts.Shortcut) throws -> String {
    try #require(String(data: JSONEncoder().encode(shortcut), encoding: .utf8))
  }

  @Test func decodesMASShortcut() throws {
    // The device-dependent bits (here: left Command key) must be dropped.
    let data = try masArchive(keyCode: 18, modifiers: [.command, .option, NSEvent.ModifierFlags(rawValue: 0x8)])
    let shortcut = try #require(Migration.masShortcut(from: data))
    #expect(shortcut.key == .one)
    #expect(shortcut.modifiers == [.command, .option])
  }

  @Test func rejectsInvalidValues() {
    #expect(Migration.masShortcut(from: Data("not an archive".utf8)) == nil)
    #expect(Migration.masShortcut(from: "string") == nil)
    #expect(Migration.keyboardShortcut(from: "{") == nil)
    #expect(Migration.keyboardShortcut(from: 42) == nil)
  }

  @Test func rejectsMASShortcutWithoutKey() throws {
    let data = try masArchive(keyCode: -1, modifiers: .command)
    #expect(Migration.masShortcut(from: data) == nil)
  }

  @Test func importsKawa1Settings() throws {
    let domain: [String: Any] = [
      "com-apple-keylayout-ABC": try masArchive(keyCode: 18, modifiers: [.control, .option]),
      "show-notification": false,
      "launched-for-the-first-time": true,
      "NSStatusItem Visible Item-0": true,
    ]

    let plan = Migration.plan(fromLegacyDomain: domain)

    #expect(plan.shortcuts == ["com-apple-keylayout-ABC": .init(.one, modifiers: [.control, .option])])
    #expect(plan.preferences == ["shows-indicator": false])
  }

  @Test func importsDevelopmentBuildSettings() throws {
    let shortcut = KeyboardShortcuts.Shortcut(.k, modifiers: [.control])
    let domain: [String: Any] = [
      "KeyboardShortcuts_com-apple-inputmethod-Kotoeri-RomajiTyping-Japanese": try keyboardShortcutsJSON(shortcut),
      "shortcuts-enabled": false,
      "uses-cjkv-fix": false,
      "has-launched-before": true,
    ]

    let plan = Migration.plan(fromLegacyDomain: domain)

    #expect(plan.shortcuts == ["com-apple-inputmethod-Kotoeri-RomajiTyping-Japanese": shortcut])
    #expect(plan.preferences == ["shortcuts-enabled": false, "uses-cjkv-fix": false])
  }

  @Test func developmentBuildShortcutsWinOverKawa1() throws {
    let newer = KeyboardShortcuts.Shortcut(.two, modifiers: [.command])
    let domain: [String: Any] = [
      "com-apple-keylayout-ABC": try masArchive(keyCode: 18, modifiers: .command),
      "KeyboardShortcuts_com-apple-keylayout-ABC": try keyboardShortcutsJSON(newer),
      "show-notification": true,
      "shows-indicator": false,
    ]

    let plan = Migration.plan(fromLegacyDomain: domain)

    #expect(plan.shortcuts == ["com-apple-keylayout-ABC": newer])
    #expect(plan.preferences == ["shows-indicator": false])
  }

  @Test func neverOverwritesCurrentSettings() throws {
    let domain: [String: Any] = [
      "com-apple-keylayout-ABC": try masArchive(keyCode: 18, modifiers: .command),
      "com-apple-keylayout-US": try masArchive(keyCode: 19, modifiers: .command),
      "show-notification": false,
      "uses-cjkv-fix": false,
    ]

    let plan = Migration.plan(
      fromLegacyDomain: domain,
      existingKeys: ["KeyboardShortcuts_com-apple-keylayout-ABC", "shows-indicator"]
    )

    #expect(Array(plan.shortcuts.keys) == ["com-apple-keylayout-US"])
    #expect(plan.preferences == ["uses-cjkv-fix": false])
  }

  @Test func emptyDomainImportsNothing() {
    #expect(Migration.plan(fromLegacyDomain: [:]) == Migration.Plan())
  }
}
