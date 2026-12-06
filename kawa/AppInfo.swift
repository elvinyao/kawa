import Foundation

/// Static information about the app and where to find out more about it.
nonisolated enum AppInfo {
  static var version: String {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
  }

  static let repositoryURL = URL(string: "https://github.com/elvinyao/kawa")!
  static let releasesURL = URL(string: "https://github.com/elvinyao/kawa/releases")!
  static let issuesURL = URL(string: "https://github.com/elvinyao/kawa/issues")!

  /// System Settings › Keyboard, where input sources are added and removed.
  static let keyboardSettingsURL = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension")!

  /// System Settings › Privacy & Security › Accessibility.
  static let accessibilitySettingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
}
