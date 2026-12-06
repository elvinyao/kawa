import AppKit
import KeyboardShortcuts

/// The menu bar item: lists the enabled input sources (with their shortcuts)
/// so they can also be switched with the mouse.
final class StatusMenuController: NSObject, NSMenuDelegate {
  private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private let menu = NSMenu()
  private let store: InputSourceStore
  private let onSelect: (InputSource) -> Void
  private let onOpenSettings: () -> Void

  init(
    store: InputSourceStore,
    onSelect: @escaping (InputSource) -> Void,
    onOpenSettings: @escaping () -> Void
  ) {
    self.store = store
    self.onSelect = onSelect
    self.onOpenSettings = onOpenSettings
    super.init()

    if let button = statusItem.button {
      let image = NSImage(named: "StatusItemIcon")
      image?.isTemplate = true
      button.image = image
      button.toolTip = "Kawa"
    }

    menu.delegate = self
    statusItem.menu = menu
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
    // While a menu is tracking, hotkey events are queued and would all fire
    // when it closes. The shortcuts still work as menu key equivalents.
    KeyboardShortcuts.isEnabled = false
  }

  func menuDidClose(_ menu: NSMenu) {
    KeyboardShortcuts.isEnabled = true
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
