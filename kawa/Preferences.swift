import Foundation

/// User preferences stored in `UserDefaults`.
///
/// SwiftUI views bind to the same keys through `@AppStorage`.
enum Preferences {
  nonisolated enum Key {
    static let shortcutsEnabled = "shortcuts-enabled"
    static let showsMenuBarIcon = "shows-menu-bar-icon"
    static let showsIndicator = "shows-indicator"
    static let usesCJKVFix = "uses-cjkv-fix"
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
