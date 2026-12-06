import AppKit
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate {
  private let store = InputSourceStore()
  private let shortcuts = ShortcutManager()
  private let modifierTaps = ModifierTapMonitor()
  private let appRules = AppRuleMonitor()
  private var statusMenu: StatusMenuController?
  private lazy var settingsWindow = SettingsWindowController(store: store)
  private var sourcesSubscription: AnyCancellable?

  func applicationDidFinishLaunching(_ notification: Notification) {
    Migration.migrateIfNeeded()

    NSApp.mainMenu = MainMenu.make(settingsTarget: self)

    statusMenu = StatusMenuController(
      store: store,
      onSelect: { [weak self] source in self?.switchTo(source) },
      onOpenSettings: { [weak self] in self?.showSettings() },
      onMenuOpenChange: { [weak self] isOpen in
        self?.shortcuts.isMenuOpen = isOpen
        self?.modifierTaps.isMenuOpen = isOpen
      }
    )

    // Shortcuts are bound here, at launch, for every enabled input source –
    // independently of whether the settings window has ever been opened.
    shortcuts.onTrigger = { [weak self] sourceID in
      guard let self, let source = store.source(withID: sourceID) else { return }
      switchTo(source)
      // The shortcut works in any app: tell VoiceOver users where they are now.
      Accessibility.announce(source.name)
    }
    // Switching apps is visible already: no indicator or announcement.
    appRules.onMatch = { [weak self] sourceID in
      guard let self, sourceID != store.currentSourceID, let source = store.source(withID: sourceID) else {
        return
      }
      store.select(source)
    }
    shortcuts.onCycle = { [weak self] in
      self?.cycle()
    }
    modifierTaps.onTap = { [weak self] key in
      guard let self, let id = Preferences.modifierKeyActions[key] else { return }
      if id == Cycle.actionID {
        cycle()
      } else if let source = store.source(withID: id) {
        switchTo(source)
        Accessibility.announce(source.name)
      }
    }
    sourcesSubscription = store.$sources.sink { [weak self] sources in
      self?.shortcuts.sync(with: sources)
    }

    if Preferences.consumeFirstLaunch() {
      settingsWindow.show(.shortcuts)
    }

    LegacyAppCheck.offerToQuitIfRunning()
  }

  /// Launching Kawa again while it is already running (from Finder, Spotlight,
  /// Launchpad, …) opens the settings window.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    showSettings()
    return false
  }

  @objc func showSettings() {
    settingsWindow.show()
  }

  private func cycle() {
    guard let source = Cycle.next(in: store) else { return }
    switchTo(source)
    Accessibility.announce(source.name)
  }

  private func switchTo(_ source: InputSource) {
    store.select(source)

    if Preferences.showsIndicator {
      HUDController.shared.show(source)
    }
  }
}

/// A minimal main menu. Kawa is a menu bar app, so this menu is never shown,
/// but it provides the standard key equivalents (⌘, ⌘W ⌘Q and text editing)
/// while the settings window is focused.
enum MainMenu {
  static func make(settingsTarget: AppDelegate) -> NSMenu {
    let mainMenu = NSMenu()

    let appMenu = NSMenu()
    appMenu.addItem(
      withTitle: String(localized: "About Kawa"),
      action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
      keyEquivalent: ""
    )
    appMenu.addItem(.separator())
    let settingsItem = appMenu.addItem(
      withTitle: String(localized: "Settings…"),
      action: #selector(AppDelegate.showSettings),
      keyEquivalent: ","
    )
    settingsItem.target = settingsTarget
    appMenu.addItem(.separator())
    appMenu.addItem(
      withTitle: String(localized: "Close Window"),
      action: #selector(NSWindow.performClose(_:)),
      keyEquivalent: "w"
    )
    appMenu.addItem(
      withTitle: String(localized: "Quit Kawa"),
      action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q"
    )
    let appMenuItem = NSMenuItem()
    appMenuItem.submenu = appMenu
    mainMenu.addItem(appMenuItem)

    let editMenu = NSMenu(title: String(localized: "Edit"))
    editMenu.addItem(withTitle: String(localized: "Cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
    editMenu.addItem(withTitle: String(localized: "Copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
    editMenu.addItem(withTitle: String(localized: "Paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    editMenu.addItem(withTitle: String(localized: "Select All"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    let editMenuItem = NSMenuItem()
    editMenuItem.submenu = editMenu
    mainMenu.addItem(editMenuItem)

    return mainMenu
  }
}
