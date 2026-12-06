import AppKit
import SwiftUI

/// The tabs of the settings window.
enum SettingsTab: String, CaseIterable {
  case shortcuts
  case modifierKeys = "modifier-keys"
  case apps
  case general
  case about

  var title: String {
    switch self {
    case .shortcuts: String(localized: "Shortcuts")
    case .modifierKeys: String(localized: "Modifier Keys")
    case .apps: String(localized: "Apps")
    case .general: String(localized: "General")
    case .about: String(localized: "About")
    }
  }

  var symbolName: String {
    switch self {
    case .shortcuts: "keyboard"
    case .modifierKeys: "command"
    case .apps: "square.grid.2x2"
    case .general: "gearshape"
    case .about: "info.circle"
    }
  }
}

/// A preferences-style window with toolbar tabs. The window resizes to fit
/// each tab, the way classic Mac settings windows do.
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
  private let tabViewController = SettingsTabViewController()

  /// The app that was active before the window opened; it gets focus back
  /// when the window closes.
  private var previousApp: NSRunningApplication?

  init(store: InputSourceStore) {
    for tab in SettingsTab.allCases {
      let item = NSTabViewItem(viewController: Self.makeContent(for: tab, store: store))
      item.identifier = tab.rawValue
      item.label = tab.title
      item.image = NSImage(systemSymbolName: tab.symbolName, accessibilityDescription: tab.title)
      tabViewController.addTabViewItem(item)
    }

    let window = NSWindow(contentViewController: tabViewController)
    window.title = "Kawa"
    window.styleMask = [.titled, .closable, .miniaturizable]
    window.toolbarStyle = .preference
    window.isReleasedWhenClosed = false

    super.init(window: window)
    window.delegate = self

    select(Preferences.lastSettingsTab ?? .shortcuts)
    tabViewController.onSelect = { tab in Preferences.lastSettingsTab = tab }
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func show(_ tab: SettingsTab? = nil) {
    if let tab {
      select(tab)
    }

    if let frontmost = NSWorkspace.shared.frontmostApplication, frontmost != NSRunningApplication.current {
      previousApp = frontmost
    }

    if window?.isVisible == false {
      tabViewController.fitWindowToSelectedTab(animated: false)
      window?.center()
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

  private func select(_ tab: SettingsTab) {
    if let index = SettingsTab.allCases.firstIndex(of: tab) {
      tabViewController.selectedTabViewItemIndex = index
    }
  }

  private static func makeContent(for tab: SettingsTab, store: InputSourceStore) -> NSViewController {
    switch tab {
    case .shortcuts: host(ShortcutsSettingsView(store: store))
    case .modifierKeys: host(ModifierKeysSettingsView(store: store))
    case .apps: host(AppsSettingsView(store: store))
    case .general: host(GeneralSettingsView())
    case .about: host(AboutSettingsView())
    }
  }

  private static func host(_ view: some View) -> NSViewController {
    let controller = NSHostingController(rootView: view)
    controller.sizingOptions = [.preferredContentSize]
    return controller
  }
}

/// Toolbar-style tab controller that animates the window to the size of the
/// selected tab's content.
private final class SettingsTabViewController: NSTabViewController {
  var onSelect: ((SettingsTab) -> Void)?

  override init(nibName: NSNib.Name?, bundle: Bundle?) {
    super.init(nibName: nibName, bundle: bundle)
    tabStyle = .toolbar
    canPropagateSelectedChildViewControllerTitle = false
    transitionOptions = [.crossfade, .allowUserInteraction]
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
    super.tabView(tabView, didSelect: tabViewItem)
    fitWindowToSelectedTab(animated: view.window?.isVisible == true)

    if let identifier = tabViewItem?.identifier as? String, let tab = SettingsTab(rawValue: identifier) {
      onSelect?(tab)
    }
  }

  /// SwiftUI content changed size (for example, an input source was added).
  override func preferredContentSizeDidChange(for viewController: NSViewController) {
    guard viewController === selectedViewController else { return }
    fitWindowToSelectedTab(animated: view.window?.isVisible == true)
  }

  func fitWindowToSelectedTab(animated: Bool) {
    guard let window = view.window, let content = selectedViewController else { return }

    var target = content.preferredContentSize
    if target.width < 1 || target.height < 1 {
      target = content.view.fittingSize
    }
    guard target.width >= 1, target.height >= 1, let current = window.contentView?.frame.size else { return }
    // Narrow tabs would push the other tabs into the toolbar's overflow menu.
    target.width = max(target.width, minimumWidthForTabs)

    let deltaWidth = target.width - current.width
    let deltaHeight = target.height - current.height
    guard abs(deltaWidth) >= 1 || abs(deltaHeight) >= 1 else { return }

    // Keep the title bar in place and the window horizontally centered.
    var frame = window.frame
    frame.size.width += deltaWidth
    frame.size.height += deltaHeight
    frame.origin.x -= deltaWidth / 2
    frame.origin.y -= deltaHeight
    window.setFrame(frame, display: true, animate: animated && !Accessibility.reducesMotion)
  }

  /// The width the toolbar needs to show every tab, estimated from the
  /// (localized) tab labels with some room to spare.
  private lazy var minimumWidthForTabs: CGFloat = {
    let font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
    let itemWidths = tabViewItems.map { item in
      max((item.label as NSString).size(withAttributes: [.font: font]).width, 32) + 18
    }
    return ceil(itemWidths.reduce(0, +) + 48)
  }()

  private var selectedViewController: NSViewController? {
    guard tabViewItems.indices.contains(selectedTabViewItemIndex) else { return nil }
    return tabViewItems[selectedTabViewItemIndex].viewController
  }
}
