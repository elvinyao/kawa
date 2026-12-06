import AppKit
import Carbon
import Combine

/// Keeps the list of enabled input sources and the currently selected one up
/// to date, following changes made in System Settings or by other apps.
final class InputSourceStore: NSObject, ObservableObject {
  @Published private(set) var sources: [InputSource] = []
  @Published private(set) var currentSourceID: String?

  private let focusBouncer = FocusBouncer()

  override init() {
    super.init()
    reload()

    let center = DistributedNotificationCenter.default()
    center.addObserver(
      self,
      selector: #selector(enabledSourcesDidChange),
      name: Notification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String),
      object: nil,
      suspensionBehavior: .deliverImmediately
    )
    center.addObserver(
      self,
      selector: #selector(selectedSourceDidChange),
      name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
      object: nil,
      suspensionBehavior: .deliverImmediately
    )
  }

  func source(withID id: String) -> InputSource? {
    sources.first { $0.id == id }
  }

  func select(_ source: InputSource) {
    let wasAlreadySelected = InputSource.currentSourceID == source.id

    TISSelectInputSource(source.tisInputSource)

    // Work around the macOS bug where CJKV input methods selected through
    // `TISSelectInputSource` don't take effect in the focused text field
    // until the focus changes.
    if source.isCJKVInputMethod && !wasAlreadySelected && Preferences.usesCJKVFix {
      focusBouncer.bounce()
    }

    refreshCurrentSource()
  }

  func reload() {
    let fresh = InputSource.enabledSources()
    if fresh != sources {
      sources = fresh
    }
    refreshCurrentSource()
  }

  private func refreshCurrentSource() {
    let id = InputSource.currentSourceID
    if id != currentSourceID {
      currentSourceID = id
    }
  }

  @objc private func enabledSourcesDidChange(_ notification: Notification) {
    reload()
  }

  @objc private func selectedSourceDidChange(_ notification: Notification) {
    refreshCurrentSource()
  }
}

/// Briefly moves keyboard focus to an invisible window owned by Kawa and then
/// hands it back to the previously active app. The focus change makes the
/// text input system pick up the newly selected CJKV input method.
final class FocusBouncer {
  private var isBouncing = false

  private lazy var window: NSWindow = {
    let window = KeyableWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1, height: 1),
      styleMask: [.borderless],
      backing: .buffered,
      defer: true
    )
    window.isOpaque = false
    window.backgroundColor = .clear
    window.ignoresMouseEvents = true
    window.isReleasedWhenClosed = false
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    return window
  }()

  func bounce() {
    guard
      !isBouncing,
      let previousApp = NSWorkspace.shared.frontmostApplication,
      previousApp != NSRunningApplication.current
    else {
      return
    }
    isBouncing = true

    Activation.activateSelf()
    window.makeKeyAndOrderFront(nil)

    Task { [weak self] in
      try? await Task.sleep(for: .milliseconds(40))
      self?.window.orderOut(nil)
      Activation.activate(previousApp)
      self?.isBouncing = false
    }
  }

  private final class KeyableWindow: NSWindow {
    override var canBecomeKey: Bool { true }
  }
}

/// App activation helpers that respect macOS 14's cooperative activation.
enum Activation {
  static func activateSelf() {
    if #available(macOS 14, *) {
      NSApp.activate()
    } else {
      NSApp.activate(ignoringOtherApps: true)
    }
  }

  static func activate(_ app: NSRunningApplication) {
    if #available(macOS 14, *) {
      NSApp.yieldActivation(to: app)
      app.activate(from: .current, options: [])
    } else {
      app.activate(options: [.activateIgnoringOtherApps])
    }
  }
}
