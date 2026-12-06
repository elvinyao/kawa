import AppKit
import Combine
import KeyboardShortcuts

/// Registers a global hotkey handler for every enabled input source.
///
/// Handlers are keyed by input source ID and resolved when the hotkey fires,
/// so they never point at a stale UI element or input source.
final class ShortcutManager {
  /// Called with the input source ID whose shortcut was pressed.
  var onTrigger: ((String) -> Void)?

  /// Called when the cycle shortcut was pressed.
  var onCycle: (() -> Void)?

  /// While a menu is tracking, hotkey events are queued and would all fire
  /// when it closes, so hotkeys are suspended. Shortcuts shown in the menu
  /// still work as its key equivalents.
  var isMenuOpen = false {
    didSet { updateGlobalState() }
  }

  private var registeredIDs = Set<String>()
  private var defaultsSubscription: AnyCancellable?

  init() {
    defaultsSubscription = NotificationCenter.default
      .publisher(for: UserDefaults.didChangeNotification)
      .receive(on: RunLoop.main)
      .sink { [weak self] _ in self?.updateGlobalState() }
    updateGlobalState()

    KeyboardShortcuts.onKeyDown(for: Cycle.shortcutName) { [weak self] in
      self?.onCycle?()
    }
  }

  private func updateGlobalState() {
    let isEnabled = Preferences.shortcutsEnabled && !isMenuOpen
    if KeyboardShortcuts.isEnabled != isEnabled {
      KeyboardShortcuts.isEnabled = isEnabled
    }
  }

  func sync(with sources: [InputSource]) {
    let enabledIDs = Set(sources.map(\.id))

    for id in enabledIDs.subtracting(registeredIDs) {
      registeredIDs.insert(id)
      KeyboardShortcuts.onKeyDown(for: InputSource.shortcutName(forID: id)) { [weak self] in
        self?.onTrigger?(id)
      }
    }

    // Keep the shortcuts of input sources that were removed in System
    // Settings, but stop them from swallowing key presses.
    let disabledIDs = registeredIDs.subtracting(enabledIDs)
    KeyboardShortcuts.disable(disabledIDs.map(InputSource.shortcutName(forID:)))
    KeyboardShortcuts.enable(enabledIDs.map(InputSource.shortcutName(forID:)))
  }

  /// If `shortcut` is already assigned to another input source or to
  /// cycling, removes it there so that every shortcut does exactly one thing.
  static func removeDuplicates(of shortcut: KeyboardShortcuts.Shortcut?, keeping name: KeyboardShortcuts.Name, among sources: [InputSource]) {
    guard let shortcut else { return }

    for other in sources.map(\.shortcutName) + [Cycle.shortcutName] where other != name {
      if KeyboardShortcuts.getShortcut(for: other) == shortcut {
        KeyboardShortcuts.setShortcut(nil, for: other)
      }
    }
  }
}
