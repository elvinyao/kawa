import AppKit
import Combine

/// A modifier key that can be tapped on its own to switch input sources.
nonisolated enum ModifierKey: String, CaseIterable, Identifiable {
  case leftCommand = "left-command"
  case rightCommand = "right-command"
  case leftOption = "left-option"
  case rightOption = "right-option"
  case leftShift = "left-shift"
  case rightShift = "right-shift"

  var id: Self { self }

  var keyCode: UInt16 {
    switch self {
    case .leftCommand: 55
    case .rightCommand: 54
    case .leftOption: 58
    case .rightOption: 61
    case .leftShift: 56
    case .rightShift: 60
    }
  }

  /// The device-dependent bit in `NSEvent.modifierFlags` (`NX_DEVICE…KEYMASK`)
  /// that tells the left and right key apart.
  var deviceFlag: UInt {
    switch self {
    case .leftCommand: 0x08
    case .rightCommand: 0x10
    case .leftOption: 0x20
    case .rightOption: 0x40
    case .leftShift: 0x02
    case .rightShift: 0x04
    }
  }

  init?(keyCode: UInt16) {
    guard let key = Self.allCases.first(where: { $0.keyCode == keyCode }) else { return nil }
    self = key
  }

  var title: String {
    switch self {
    case .leftCommand: String(localized: "Left Command")
    case .rightCommand: String(localized: "Right Command")
    case .leftOption: String(localized: "Left Option")
    case .rightOption: String(localized: "Right Option")
    case .leftShift: String(localized: "Left Shift")
    case .rightShift: String(localized: "Right Shift")
    }
  }

  var symbol: String {
    switch self {
    case .leftCommand, .rightCommand: "⌘"
    case .leftOption, .rightOption: "⌥"
    case .leftShift, .rightShift: "⇧"
    }
  }
}

/// Recognizes a modifier key pressed and released on its own, quickly, with
/// nothing else pressed in between. Holding the key, or using it with
/// another key or the mouse, is not a tap.
nonisolated struct ModifierTapDetector {
  enum Event {
    /// `flags` is the raw `NSEvent.modifierFlags` after the change.
    case flagsChanged(keyCode: UInt16, flags: UInt, timestamp: TimeInterval)
    /// A key press, click or scroll.
    case other
  }

  /// Longer presses are holds, not taps.
  var maxTapDuration: TimeInterval = 0.4

  private var pending: (key: ModifierKey, timestamp: TimeInterval)?

  /// Returns the tapped key when `event` completes a tap.
  mutating func handle(_ event: Event) -> ModifierKey? {
    guard case let .flagsChanged(keyCode, flags, timestamp) = event else {
      pending = nil
      return nil
    }
    guard let key = ModifierKey(keyCode: keyCode) else {
      // Control, Fn, Caps Lock, …
      pending = nil
      return nil
    }

    let heldKeys = flags & Self.allDeviceFlags
    let holdsOtherModifiers = flags & Self.otherModifierFlags != 0

    if flags & key.deviceFlag != 0 {
      // Pressed: a candidate only if it is the only modifier held.
      pending = heldKeys == key.deviceFlag && !holdsOtherModifiers ? (key, timestamp) : nil
      return nil
    }

    // Released.
    defer { pending = nil }
    guard
      let pending,
      pending.key == key,
      heldKeys == 0,
      !holdsOtherModifiers,
      timestamp - pending.timestamp <= maxTapDuration
    else {
      return nil
    }
    return key
  }

  private static let allDeviceFlags = ModifierKey.allCases.reduce(0) { $0 | $1.deviceFlag }

  /// Control and Fn, which aren't tappable but cancel a tap when held.
  private static let otherModifierFlags = NSEvent.ModifierFlags([.control, .function]).rawValue
}

/// Watches the keyboard for modifier key taps while there is something to
/// do with them and Kawa may observe key events.
final class ModifierTapMonitor {
  var onTap: ((ModifierKey) -> Void)?

  private var detector = ModifierTapDetector()
  private var monitors: [Any] = []
  private var subscriptions: [AnyCancellable] = []

  /// While a menu is tracking, Kawa's own menu would close; don't switch.
  var isMenuOpen = false

  init(permission: AccessibilityPermission = .shared) {
    subscriptions = [
      NotificationCenter.default
        .publisher(for: UserDefaults.didChangeNotification)
        .receive(on: RunLoop.main)
        .sink { [weak self] _ in self?.update() },
      // Monitors added before access was granted never see key events.
      permission.$isTrusted
        .removeDuplicates()
        .receive(on: RunLoop.main)
        .sink { [weak self] _ in self?.restart() },
    ]
  }

  private var shouldRun: Bool {
    Preferences.shortcutsEnabled
      && !Preferences.modifierKeyActions.isEmpty
      && AccessibilityPermission.shared.isTrusted
  }

  private func update() {
    if shouldRun && monitors.isEmpty {
      start()
    } else if !shouldRun && !monitors.isEmpty {
      stop()
    }
  }

  private func restart() {
    stop()
    update()
  }

  private func start() {
    let mask: NSEvent.EventTypeMask = [.flagsChanged, .keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel]
    if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] event in
      self?.handle(event)
    }) {
      monitors.append(global)
    }
    if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
      // Don't switch while a shortcut is being recorded in Kawa's settings.
      if !(NSApp.keyWindow?.firstResponder is NSText) {
        self?.handle(event)
      }
      return event
    }) {
      monitors.append(local)
    }
  }

  private func stop() {
    for monitor in monitors {
      NSEvent.removeMonitor(monitor)
    }
    monitors = []
    detector = ModifierTapDetector()
  }

  private func handle(_ event: NSEvent) {
    let input: ModifierTapDetector.Event = event.type == .flagsChanged
      ? .flagsChanged(keyCode: event.keyCode, flags: event.modifierFlags.rawValue, timestamp: event.timestamp)
      : .other
    if let key = detector.handle(input), !isMenuOpen {
      onTap?(key)
    }
  }
}
