import AppKit

/// Helpers for VoiceOver and the system's accessibility display settings.
enum Accessibility {
  /// Speaks `message` with VoiceOver, even while another app is active.
  static func announce(_ message: String) {
    guard NSWorkspace.shared.isVoiceOverEnabled else { return }
    NSAccessibility.post(
      element: NSApplication.shared,
      notification: .announcementRequested,
      userInfo: [
        .announcement: message,
        .priority: NSAccessibilityPriorityLevel.high.rawValue,
      ]
    )
  }

  /// System Settings › Accessibility › Display › Reduce motion.
  static var reducesMotion: Bool {
    NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
  }
}
