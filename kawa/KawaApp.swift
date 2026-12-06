import AppKit

/// Entry point.
///
/// Kawa has no storyboard, so the application delegate is wired up by hand
/// instead of relying on `NSApplicationMain`.
@main
enum KawaApp {
  static func main() {
    // Before anything reads a preference.
    Preferences.registerDefaults()

    let app = NSApplication.shared

    // Unit tests are injected into the app: give them a run loop, but don't
    // register shortcuts or show any UI.
    if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
      app.run()
      return
    }

    let delegate = AppDelegate()
    app.delegate = delegate
    // `NSApplication.delegate` is weak: keep the delegate alive for the whole run.
    withExtendedLifetime(delegate) {
      app.run()
    }
  }
}
