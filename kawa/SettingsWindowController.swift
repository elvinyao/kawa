import AppKit
import SwiftUI

final class SettingsWindowController: NSWindowController, NSWindowDelegate {
  /// The app that was active before the settings window was opened; focus is
  /// handed back to it when the window closes.
  private var previousApp: NSRunningApplication?

  init(store: InputSourceStore) {
    let hostingController = NSHostingController(rootView: SettingsView(store: store))
    hostingController.sizingOptions = [.minSize]

    let window = NSWindow(contentViewController: hostingController)
    window.title = String(localized: "Kawa Settings")
    window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
    window.isReleasedWhenClosed = false
    window.setContentSize(NSSize(width: 540, height: 600))
    window.center()
    window.setFrameAutosaveName("SettingsWindow")

    super.init(window: window)
    window.delegate = self
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func show() {
    if let frontmost = NSWorkspace.shared.frontmostApplication, frontmost != NSRunningApplication.current {
      previousApp = frontmost
    }

    showWindow(nil)
    window?.makeKeyAndOrderFront(nil)
    Activation.activateSelf()
  }

  func windowWillClose(_ notification: Notification) {
    if let previousApp, !previousApp.isTerminated {
      Activation.activate(previousApp)
    }
    previousApp = nil
  }
}
