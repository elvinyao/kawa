import AppKit
import KeyboardShortcuts

/// Imports settings from earlier versions of Kawa, which used the bundle ID
/// `net.noraesae.Kawa`:
///
/// - Kawa 1.x stored shortcuts with MASShortcut (an `NSKeyedArchiver` archive
///   under the input source ID with dots replaced by dashes) and had a
///   "show-notification" preference.
/// - Builds of a 1.x successor stored MASShortcut archives under other keys;
///   see `masShortcutName(forKey:)`.
/// - Development builds of Kawa 2.0 stored shortcuts with KeyboardShortcuts
///   and used the current preference keys.
///
/// The old preferences are only read, never modified, so the old version
/// keeps working if it is still installed.
enum Migration {
  static let legacyBundleID = "net.noraesae.Kawa"

  /// What to import, computed from the old preferences without side effects.
  struct Plan: Equatable {
    /// Shortcut name (raw value) → shortcut.
    var shortcuts: [String: KeyboardShortcuts.Shortcut] = [:]
    /// Preference key → value.
    var preferences: [String: Bool] = [:]
  }

  /// Runs once per Mac.
  static func migrateIfNeeded(defaults: UserDefaults = .standard) {
    guard !defaults.bool(forKey: Preferences.Key.didMigrateFromLegacyApp) else {
      return
    }
    defer { defaults.set(true, forKey: Preferences.Key.didMigrateFromLegacyApp) }

    guard let legacyDomain = defaults.persistentDomain(forName: legacyBundleID) else {
      return
    }
    // Not `defaults.object(forKey:)`: registered defaults would count as set.
    let ownDomain = Bundle.main.bundleIdentifier.flatMap(defaults.persistentDomain(forName:)) ?? [:]
    apply(plan(fromLegacyDomain: legacyDomain, existingKeys: Set(ownDomain.keys)), to: defaults)
  }

  /// - Parameter existingKeys: Keys already set in the current version, which
  ///   are never overwritten.
  static func plan(fromLegacyDomain domain: [String: Any], existingKeys: Set<String> = []) -> Plan {
    var plan = Plan()

    // MASShortcut archives, oldest scheme first so newer ones win. A stored
    // but empty value means the shortcut was cleared: it still wins, and
    // imports nothing.
    var masShortcuts: [String: (priority: Int, shortcut: KeyboardShortcuts.Shortcut?)] = [:]
    for (key, value) in domain where !key.hasPrefix(keyboardShortcutsPrefix) {
      guard let (name, priority) = masShortcutName(forKey: key) else {
        continue
      }
      let shortcut = masShortcut(from: value)
      // Kawa 1.x keys hold nothing but shortcuts; skip its other preferences.
      if priority == 0 && shortcut == nil {
        continue
      }
      if let existing = masShortcuts[name], existing.priority >= priority {
        continue
      }
      masShortcuts[name] = (priority, shortcut)
    }
    for (name, entry) in masShortcuts {
      plan.shortcuts[name] = entry.shortcut
    }

    // Then 2.0 development build shortcuts, which win.
    for (key, value) in domain where key.hasPrefix(keyboardShortcutsPrefix) {
      if let shortcut = keyboardShortcut(from: value) {
        plan.shortcuts[String(key.dropFirst(keyboardShortcutsPrefix.count))] = shortcut
      }
    }

    if let showsNotification = domain[Preferences.Key.legacyShowsNotification] as? Bool {
      plan.preferences[Preferences.Key.showsIndicator] = showsNotification
    }
    for key in carriedOverPreferenceKeys {
      if let value = domain[key] as? Bool {
        plan.preferences[key] = value
      }
    }

    plan.shortcuts = plan.shortcuts.filter { !existingKeys.contains(keyboardShortcutsPrefix + $0.key) }
    plan.preferences = plan.preferences.filter { !existingKeys.contains($0.key) }
    return plan
  }

  private static func apply(_ plan: Plan, to defaults: UserDefaults) {
    for (rawName, shortcut) in plan.shortcuts {
      KeyboardShortcuts.setShortcut(shortcut, for: KeyboardShortcuts.Name(rawName))
    }
    for (key, value) in plan.preferences {
      defaults.set(value, forKey: key)
    }
  }

  private static let keyboardShortcutsPrefix = "KeyboardShortcuts_"

  private static let masV2Prefix = "shortcut.v2."

  /// Input source IDs of the fixed keys of early builds of the 1.x successor.
  private static let masPresetIDs = [
    "shortcut.abc": "com.apple.keylayout.ABC",
    "shortcut.pinyin": "com.apple.inputmethod.SCIM.ITABC",
    "shortcut.hiragana": "com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese",
  ]

  /// The shortcut name a MASShortcut key maps to, and the priority of its
  /// scheme (higher wins), or `nil` if the key is not a shortcut:
  ///
  /// 0. Kawa 1.x: the input source ID with dots replaced by dashes, which is
  ///    already the current shortcut name.
  /// 1. Builds of the 1.x successor on the `codex/apple-silicon-input-switching`
  ///    branch, first: `shortcut.abc`, `shortcut.pinyin`, `shortcut.hiragana`.
  /// 2. Those builds, later: `shortcut.v2.` followed by the Base64 of the
  ///    JSON array `[sourceID, modeID]` (`modeID` may be `null`).
  static func masShortcutName(forKey key: String) -> (name: String, priority: Int)? {
    if key.hasPrefix(masV2Prefix) {
      guard
        let data = Data(base64Encoded: String(key.dropFirst(masV2Prefix.count))),
        let identity = try? JSONDecoder().decode([String?].self, from: data),
        let sourceID = identity.first ?? nil
      else {
        return nil
      }
      return (InputSource.shortcutName(forID: sourceID).rawValue, 2)
    }
    if let sourceID = masPresetIDs[key] {
      return (InputSource.shortcutName(forID: sourceID).rawValue, 1)
    }
    if key.hasPrefix("shortcut.") {
      return nil
    }
    return (key, 0)
  }

  private static let carriedOverPreferenceKeys = [
    Preferences.Key.shortcutsEnabled,
    Preferences.Key.showsMenuBarIcon,
    Preferences.Key.showsIndicator,
    Preferences.Key.usesCJKVFix,
  ]

  // MARK: Decoding

  /// A shortcut as KeyboardShortcuts stores it: a JSON string.
  static func keyboardShortcut(from value: Any) -> KeyboardShortcuts.Shortcut? {
    guard let string = value as? String, let data = string.data(using: .utf8) else {
      return nil
    }
    return try? JSONDecoder().decode(KeyboardShortcuts.Shortcut.self, from: data)
  }

  /// A shortcut as MASShortcut stores it: a keyed archive of `MASShortcut`.
  static func masShortcut(from value: Any) -> KeyboardShortcuts.Shortcut? {
    guard
      let data = value as? Data,
      let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data)
    else {
      return nil
    }
    defer { unarchiver.finishDecoding() }

    unarchiver.setClass(LegacyMASShortcut.self, forClassName: "MASShortcut")

    guard
      let legacy = unarchiver.decodeObject(of: LegacyMASShortcut.self, forKey: NSKeyedArchiveRootObjectKey),
      legacy.keyCode >= 0
    else {
      return nil
    }

    let modifiers = NSEvent.ModifierFlags(rawValue: legacy.modifierFlags)
      .intersection(.deviceIndependentFlagsMask)
    return KeyboardShortcuts.Shortcut(KeyboardShortcuts.Key(rawValue: legacy.keyCode), modifiers: modifiers)
  }
}

/// The fields of MASShortcut's `NSCoding` representation.
nonisolated final class LegacyMASShortcut: NSObject, NSSecureCoding {
  static var supportsSecureCoding: Bool { true }

  let keyCode: Int
  let modifierFlags: UInt

  init(keyCode: Int, modifierFlags: UInt) {
    self.keyCode = keyCode
    self.modifierFlags = modifierFlags
    super.init()
  }

  required init?(coder: NSCoder) {
    keyCode = coder.decodeInteger(forKey: "KeyCode")
    modifierFlags = UInt(truncatingIfNeeded: coder.decodeInteger(forKey: "ModifierFlags"))
    super.init()
  }

  func encode(with coder: NSCoder) {
    coder.encode(keyCode, forKey: "KeyCode")
    coder.encode(Int(truncatingIfNeeded: modifierFlags), forKey: "ModifierFlags")
  }
}

// MARK: - Old version still running

/// If Kawa 1.x is still running, both apps would react to the same shortcuts.
enum LegacyAppCheck {
  static func offerToQuitIfRunning() {
    let running = NSRunningApplication.runningApplications(withBundleIdentifier: Migration.legacyBundleID)
    guard !running.isEmpty, !UserDefaults.standard.bool(forKey: Preferences.Key.keepsLegacyAppRunning) else {
      return
    }

    let alert = NSAlert()
    alert.messageText = String(localized: "An older version of Kawa is running")
    alert.informativeText = String(localized: "Both versions would respond to the same shortcuts. Your settings have been imported, so you can quit the old version and remove it.")
    alert.addButton(withTitle: String(localized: "Quit Old Version"))
    alert.addButton(withTitle: String(localized: "Keep Both"))

    Activation.activateSelf()
    if alert.runModal() == .alertFirstButtonReturn {
      running.forEach { $0.terminate() }
    } else {
      UserDefaults.standard.set(true, forKey: Preferences.Key.keepsLegacyAppRunning)
    }
  }
}
