import AppKit
import ApplicationServices
import Combine

/// Whether Kawa may observe key events in other apps (System Settings ›
/// Privacy & Security › Accessibility), which modifier key taps need.
final class AccessibilityPermission: ObservableObject {
  static let shared = AccessibilityPermission()

  @Published private(set) var isTrusted = AXIsProcessTrusted()

  private var timer: Timer?
  private var pollingDeadline: Date?
  private var observer: NSObjectProtocol?

  private init() {
    // Posted when the list of trusted apps changes; the new state takes a
    // moment to apply.
    observer = DistributedNotificationCenter.default().addObserver(
      forName: Notification.Name("com.apple.accessibility.api"),
      object: nil,
      queue: .main
    ) { [weak self] _ in
      Task { @MainActor in
        try? await Task.sleep(for: .milliseconds(500))
        self?.refresh()
      }
    }
  }

  func refresh() {
    let trusted = AXIsProcessTrusted()
    if trusted != isTrusted {
      isTrusted = trusted
    }
    updatePolling()
  }

  /// Shows the system prompt, which leads to the Accessibility settings.
  func request() {
    let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
    if !AXIsProcessTrustedWithOptions(options) {
      NSWorkspace.shared.open(AppInfo.accessibilitySettingsURL)
    }
    pollingDeadline = Date().addingTimeInterval(10 * 60)
    updatePolling()
  }

  /// The notification isn't always posted, so after asking for access, also
  /// check now and then until it is granted.
  private func updatePolling() {
    let wantsPolling = !isTrusted && (pollingDeadline.map { $0 > Date() } ?? false)
    if !wantsPolling {
      timer?.invalidate()
      timer = nil
    } else if timer == nil {
      timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
        MainActor.assumeIsolated { self?.refresh() }
      }
    }
  }
}
