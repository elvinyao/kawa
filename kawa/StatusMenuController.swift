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
  private var subscriptions: [AnyCancellable] = []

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

    statusItem.button?.setAccessibilityLabel("Kawa")
    statusItem.button?.imagePosition = .imageOnly

    menu.delegate = self
    statusItem.menu = menu

    subscriptions = [
      NotificationCenter.default
        .publisher(for: UserDefaults.didChangeNotification)
        .receive(on: RunLoop.main)
        .sink { [weak self] _ in self?.updateAppearance() },
      store.$currentSourceID.combineLatest(store.$sources)
        .receive(on: RunLoop.main)
        .sink { [weak self] _ in self?.updateAppearance() },
    ]
    updateAppearance()
  }

  /// Follows the current input source and the "Show in Menu Bar",
  /// "Display" and "Enable Kawa" settings.
  private func updateAppearance() {
    if statusItem.isVisible != Preferences.showsMenuBarIcon {
      statusItem.isVisible = Preferences.showsMenuBarIcon
    }
    guard let button = statusItem.button else { return }

    let current = store.currentSourceID.flatMap(store.source(withID:))
    let content = StatusItemContent(style: Preferences.menuBarStyle, current: current)
    if content != displayedContent {
      displayedContent = content
      switch content {
      case .appIcon:
        statusItem.length = NSStatusItem.squareLength
        button.title = ""
        button.image = Self.appIcon
        button.imagePosition = .imageOnly
      case let .sourceIcon(_, icon):
        statusItem.length = NSStatusItem.squareLength
        button.title = ""
        button.image = icon
        button.imagePosition = .imageOnly
      case let .sourceName(name):
        statusItem.length = NSStatusItem.variableLength
        button.image = nil
        button.title = Self.abbreviated(name)
        button.imagePosition = .noImage
      }
    }

    button.appearsDisabled = !Preferences.shortcutsEnabled
    button.toolTip = current.map { "Kawa – \($0.name)" } ?? "Kawa"
    // "Kawa, ABC" or "Kawa, ABC, All shortcuts are paused"
    let value = [
      current?.name,
      Preferences.shortcutsEnabled ? nil : String(localized: "All shortcuts are paused"),
    ]
    button.setAccessibilityValue(value.compactMap { $0 }.joined(separator: ", "))
  }

  private var displayedContent: StatusItemContent?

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

  private static let appIcon: NSImage? = {
    let image = NSImage(named: "StatusItemIcon")
    image?.isTemplate = true
    return image
  }()

  /// Keeps the menu bar item compact. Long names lose their qualifier
  /// ("Pinyin – Simplified" → "Pinyin", "Zhuyin (Traditional)" → "Zhuyin"),
  /// then get truncated.
  static func abbreviated(_ name: String, maxLength: Int = 12) -> String {
    guard name.count > maxLength else { return name }

    var short = name
    if let qualifier = name.range(of: #"\s+[-–—]\s+|\s*[(（]"#, options: .regularExpression),
       qualifier.lowerBound > name.startIndex {
      short = String(name[..<qualifier.lowerBound])
    }
    return short.count > maxLength ? String(short.prefix(maxLength - 1)) + "…" : short
  }
}

/// What the menu bar item currently displays, so it is only redrawn when
/// that changes.
private enum StatusItemContent: Equatable {
  case appIcon
  case sourceIcon(id: String, icon: NSImage)
  case sourceName(String)

  init(style: MenuBarStyle, current: InputSource?) {
    switch (style, current) {
    case (.appIcon, _), (_, nil):
      self = .appIcon
    case let (.sourceIcon, source?):
      if let icon = source.icon {
        let copy = icon.copy() as! NSImage
        copy.size = NSSize(width: 16, height: 16)
        self = .sourceIcon(id: source.id, icon: copy)
      } else {
        // Some input methods have no icon.
        self = .sourceName(source.name)
      }
    case let (.sourceName, source?):
      self = .sourceName(source.name)
    }
  }

  static func == (lhs: Self, rhs: Self) -> Bool {
    switch (lhs, rhs) {
    case (.appIcon, .appIcon): true
    case let (.sourceIcon(a, _), .sourceIcon(b, _)): a == b
    case let (.sourceName(a), .sourceName(b)): a == b
    default: false
    }
  }
}
