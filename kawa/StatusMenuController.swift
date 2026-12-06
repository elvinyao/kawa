import AppKit
import Combine
import KeyboardShortcuts

/// The menu bar item: lists the enabled input sources (with their shortcuts)
/// so they can also be switched with the mouse.
final class StatusMenuController: NSObject, NSMenuDelegate {
  private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private let menu = NSMenu()
  private let store: InputSourceStore
  private let onSelect: (InputSource) -> Void
  private let onOpenSettings: () -> Void
  private let onMenuOpenChange: (Bool) -> Void
  private var defaultsSubscription: AnyCancellable?

  init(
    store: InputSourceStore,
    onSelect: @escaping (InputSource) -> Void,
    onOpenSettings: @escaping () -> Void,
    onMenuOpenChange: @escaping (Bool) -> Void
  ) {
    self.store = store
    self.onSelect = onSelect
    self.onOpenSettings = onOpenSettings
    self.onMenuOpenChange = onMenuOpenChange
    super.init()

    if let button = statusItem.button {
      let image = NSImage(named: "StatusItemIcon")
      image?.isTemplate = true
      button.image = image
      button.toolTip = "Kawa"
    }

    menu.delegate = self
    statusItem.menu = menu

    defaultsSubscription = NotificationCenter.default
      .publisher(for: UserDefaults.didChangeNotification)
      .receive(on: RunLoop.main)
      .sink { [weak self] _ in self?.updateAppearance() }
    updateAppearance()
  }

  /// Follows the "Show in Menu Bar" and "Enable Kawa" settings.
  private func updateAppearance() {
    if statusItem.isVisible != Preferences.showsMenuBarIcon {
      statusItem.isVisible = Preferences.showsMenuBarIcon
    }
    statusItem.button?.appearsDisabled = !Preferences.shortcutsEnabled
  }

  // MARK: NSMenuDelegate

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()

    if store.sources.isEmpty {
      let item = NSMenuItem(title: String(localized: "No Input Sources"), action: nil, keyEquivalent: "")
      item.isEnabled = false
      menu.addItem(item)
    }

    for source in store.sources {
      let item = NSMenuItem(title: source.name, action: #selector(selectSource(_:)), keyEquivalent: "")
      item.target = self
      item.representedObject = source.id
      item.image = source.icon.map { Self.menuIcon($0) }
      item.state = source.id == store.currentSourceID ? .on : .off
      item.setShortcut(for: source.shortcutName)
      menu.addItem(item)
    }

    menu.addItem(.separator())

    let settingsItem = NSMenuItem(
      title: String(localized: "Settings…"),
      action: #selector(openSettings),
      keyEquivalent: ","
    )
    settingsItem.target = self
    menu.addItem(settingsItem)

    let quitItem = NSMenuItem(
      title: String(localized: "Quit Kawa"),
      action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q"
    )
    menu.addItem(quitItem)
  }

  func menuWillOpen(_ menu: NSMenu) {
    onMenuOpenChange(true)
  }

  func menuDidClose(_ menu: NSMenu) {
    onMenuOpenChange(false)
  }

  // MARK: Actions

  @objc private func selectSource(_ sender: NSMenuItem) {
    guard let id = sender.representedObject as? String, let source = store.source(withID: id) else {
      return
    }
    onSelect(source)
  }

  @objc private func openSettings() {
    onOpenSettings()
  }

  private static func menuIcon(_ icon: NSImage) -> NSImage {
    let copy = icon.copy() as! NSImage
    copy.size = NSSize(width: 16, height: 16)
    return copy
  }
}
