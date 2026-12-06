import AppKit
import Combine
import KeyboardShortcuts

/// Registers a global hotkey handler for every enabled input source.
///
/// Handlers are keyed by input source ID and resolved when the hotkey fires,
/// so they never point at a stale UI element or input source.
final class ShortcutManager {
  /// Called with the input source ID whose shortcut was pressed.
  var onTrigger: ((String) -> Void)?

  /// While a menu is tracking, hotkey events are queued and would all fire
  /// when it closes, so hotkeys are suspended. Shortcuts shown in the menu
  /// still work as its key equivalents.
  var isMenuOpen = false {
    didSet { updateGlobalState() }
  }

  private var registeredIDs = Set<String>()
  private var defaultsSubscription: AnyCancellable?

  init() {
    defaultsSubscription = NotificationCenter.default
      .publisher(for: UserDefaults.didChangeNotification)
      .receive(on: RunLoop.main)
      .sink { [weak self] _ in self?.updateGlobalState() }
    updateGlobalState()
  }

  private func updateGlobalState() {
    let isEnabled = Preferences.shortcutsEnabled && !isMenuOpen
    if KeyboardShortcuts.isEnabled != isEnabled {
      KeyboardShortcuts.isEnabled = isEnabled
    }
  }

  func sync(with sources: [InputSource]) {
    let enabledIDs = Set(sources.map(\.id))

    for id in enabledIDs.subtracting(registeredIDs) {
      registeredIDs.insert(id)
      KeyboardShortcuts.onKeyDown(for: InputSource.shortcutName(forID: id)) { [weak self] in
        self?.onTrigger?(id)
      }
    }

    // Keep the shortcuts of input sources that were removed in System
    // Settings, but stop them from swallowing key presses.
    let disabledIDs = registeredIDs.subtracting(enabledIDs)
    KeyboardShortcuts.disable(disabledIDs.map(InputSource.shortcutName(forID:)))
    KeyboardShortcuts.enable(enabledIDs.map(InputSource.shortcutName(forID:)))
  }

  /// If `shortcut` is already assigned to another input source, removes it
  /// there so that every shortcut switches to exactly one input source.
  static func removeDuplicates(of shortcut: KeyboardShortcuts.Shortcut?, keeping sourceID: String, among sources: [InputSource]) {
    guard let shortcut else { return }

    for other in sources where other.id != sourceID {
      if KeyboardShortcuts.getShortcut(for: other.shortcutName) == shortcut {
        KeyboardShortcuts.setShortcut(nil, for: other.shortcutName)
      }
    }
  }
}

// MARK: - Migration from Kawa 1.x (MASShortcut)

/// Kawa 1.x stored shortcuts with MASShortcut: an `NSKeyedArchiver` archive of
/// a `MASShortcut` object, under the input source ID with dots replaced by
/// dashes. This converts them to KeyboardShortcuts' storage once.
enum LegacyShortcutMigration {
  static func migrateIfNeeded() {
    let defaults = UserDefaults.standard

    guard
      !defaults.bool(forKey: Preferences.Key.didMigrateLegacyShortcuts),
      let bundleID = Bundle.main.bundleIdentifier
    else {
      return
    }
    defer { defaults.set(true, forKey: Preferences.Key.didMigrateLegacyShortcuts) }

    guard let domain = defaults.persistentDomain(forName: bundleID) else {
      return
    }

    for (key, value) in domain where !key.hasPrefix("KeyboardShortcuts_") {
      guard let shortcut = legacyShortcut(from: value) else {
        continue
      }

      let name = KeyboardShortcuts.Name(key)
      if KeyboardShortcuts.getShortcut(for: name) == nil {
        KeyboardShortcuts.setShortcut(shortcut, for: name)
      }
      defaults.removeObject(forKey: key)
    }
  }

  private static func legacyShortcut(from value: Any) -> KeyboardShortcuts.Shortcut? {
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

/// Decodes the fields of MASShortcut's `NSCoding` representation.
nonisolated final class LegacyMASShortcut: NSObject, NSSecureCoding {
  static var supportsSecureCoding: Bool { true }

  let keyCode: Int
  let modifierFlags: UInt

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
