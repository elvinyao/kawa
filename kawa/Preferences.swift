import Foundation

/// User preferences stored in `UserDefaults`.
///
/// SwiftUI views bind to the same keys through `@AppStorage`.
enum Preferences {
  nonisolated enum Key {
    static let shortcutsEnabled = "shortcuts-enabled"
    static let showsMenuBarIcon = "shows-menu-bar-icon"
    static let menuBarStyle = "menu-bar-style"
    static let showsIndicator = "shows-indicator"
    static let usesCJKVFix = "uses-cjkv-fix"
    static let modifierKeyActions = "modifier-key-actions"
    static let cycleSourceIDs = "cycle-source-ids"
    static let appRules = "app-rules"
    static let hasLaunchedBefore = "has-launched-before"
    static let didMigrateFromLegacyApp = "did-migrate-from-legacy-app"
    static let keepsLegacyAppRunning = "keeps-legacy-app-running"
    static let lastSettingsTab = "last-settings-tab"

    // Kawa 1.x
    static let legacyShowsNotification = "show-notification"
  }

  private static var defaults: UserDefaults { .standard }

  static func registerDefaults() {
    defaults.register(defaults: [
      Key.shortcutsEnabled: true,
      Key.showsMenuBarIcon: true,
      Key.menuBarStyle: MenuBarStyle.sourceIcon.rawValue,
      Key.showsIndicator: true,
      Key.usesCJKVFix: true,
    ])
  }

  /// Master switch: when off, no shortcut switches input sources.
  static var shortcutsEnabled: Bool {
    defaults.bool(forKey: Key.shortcutsEnabled)
  }

  static var showsMenuBarIcon: Bool {
    defaults.bool(forKey: Key.showsMenuBarIcon)
  }

  static var menuBarStyle: MenuBarStyle {
    defaults.string(forKey: Key.menuBarStyle).flatMap(MenuBarStyle.init(rawValue:)) ?? .sourceIcon
  }

  /// Input source ID to switch to, keyed by `ModifierKey` raw value.
  static var modifierKeyActions: [ModifierKey: String] {
    get {
      let stored = defaults.dictionary(forKey: Key.modifierKeyActions) as? [String: String] ?? [:]
      return Dictionary(uniqueKeysWithValues: stored.compactMap { key, value in
        ModifierKey(rawValue: key).map { ($0, value) }
      })
    }
    set {
      let stored = Dictionary(uniqueKeysWithValues: newValue.map { ($0.key.rawValue, $0.value) })
      if stored.isEmpty {
        defaults.removeObject(forKey: Key.modifierKeyActions)
      } else {
        defaults.set(stored, forKey: Key.modifierKeyActions)
      }
    }
  }

  /// The input sources the cycle shortcut switches between; empty for all.
  static var cycleSourceIDs: [String] {
    get { defaults.stringArray(forKey: Key.cycleSourceIDs) ?? [] }
    set { defaults.set(newValue, forKey: Key.cycleSourceIDs) }
  }

  /// Input sources to switch to when apps become active.
  static var appRules: [AppRule] {
    get {
      guard let data = defaults.data(forKey: Key.appRules) else { return [] }
      return (try? JSONDecoder().decode([AppRule].self, from: data)) ?? []
    }
    set {
      defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.appRules)
    }
  }

  static var lastSettingsTab: SettingsTab? {
    get { defaults.string(forKey: Key.lastSettingsTab).flatMap(SettingsTab.init(rawValue:)) }
    set { defaults.set(newValue?.rawValue, forKey: Key.lastSettingsTab) }
  }

  /// Show a small on-screen indicator when the input source is switched.
  static var showsIndicator: Bool {
    defaults.bool(forKey: Key.showsIndicator)
  }

  /// Apply the focus workaround when switching to a CJKV input method.
  static var usesCJKVFix: Bool {
    defaults.bool(forKey: Key.usesCJKVFix)
  }

  /// Returns `true` only the first time it is called on this Mac.
  ///
  /// Users upgrading from Kawa 1.x also get `true` once (the bundle ID
  /// changed), so they see the new settings window.
  static func consumeFirstLaunch() -> Bool {
    guard !defaults.bool(forKey: Key.hasLaunchedBefore) else {
      return false
    }
    defaults.set(true, forKey: Key.hasLaunchedBefore)
    return true
  }
}

/// What the menu bar item shows.
enum MenuBarStyle: String, CaseIterable, Identifiable {
  case appIcon = "app-icon"
  case sourceIcon = "source-icon"
  case sourceName = "source-name"

  var id: Self { self }

  var title: String {
    switch self {
    case .appIcon: String(localized: "Kawa Icon")
    case .sourceIcon: String(localized: "Input Source Icon")
    case .sourceName: String(localized: "Input Source Name")
    }
  }
}
