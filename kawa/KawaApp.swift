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
    let delegate = AppDelegate()
    app.delegate = delegate
    // `NSApplication.delegate` is weak: keep the delegate alive for the whole run.
    withExtendedLifetime(delegate) {
      app.run()
    }
  }
}
