import AppKit
import Combine
import UniformTypeIdentifiers

/// Switch to `sourceID` whenever the app `bundleID` becomes active.
nonisolated struct AppRule: Codable, Equatable, Identifiable {
  var bundleID: String
  var sourceID: String

  var id: String { bundleID }

  /// The rule for `bundleID`, if any.
  static func sourceID(for bundleID: String?, in rules: [AppRule]) -> String? {
    guard let bundleID else { return nil }
    return rules.first { $0.bundleID == bundleID }?.sourceID
  }
}

/// Applies app rules when the user switches apps.
final class AppRuleMonitor {
  var onMatch: ((String) -> Void)?

  private var subscription: AnyCancellable?

  init() {
    subscription = NSWorkspace.shared.notificationCenter
      .publisher(for: NSWorkspace.didActivateApplicationNotification)
      .compactMap { $0.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication }
      .receive(on: RunLoop.main)
      .sink { [weak self] app in self?.appDidActivate(app) }
  }

  private func appDidActivate(_ app: NSRunningApplication) {
    // Kawa itself becomes active while its settings window is open.
    guard Preferences.shortcutsEnabled, app != NSRunningApplication.current else { return }
    if let sourceID = AppRule.sourceID(for: app.bundleIdentifier, in: Preferences.appRules) {
      onMatch?(sourceID)
    }
  }
}

/// Name and icon of an app, looked up by bundle ID.
struct AppInfoLookup {
  let name: String
  let icon: NSImage

  /// Lookups so far: finding an app and loading its icon reads the disk, and
  /// rows look them up each time SwiftUI draws them.
  private static var cache: [String: AppInfoLookup] = [:]

  /// The app's name and icon, looked up once per bundle ID.
  static func cached(bundleID: String) -> AppInfoLookup {
    if let info = cache[bundleID] {
      return info
    }
    let info = AppInfoLookup(bundleID: bundleID)
    cache[bundleID] = info
    return info
  }

  init(bundleID: String) {
    if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
      name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
      icon = NSWorkspace.shared.icon(forFile: url.path)
    } else {
      // Uninstalled since the rule was made.
      name = bundleID
      icon = NSWorkspace.shared.icon(for: .application)
    }
  }
}
