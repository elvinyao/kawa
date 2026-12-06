import AppKit
import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct SettingsView: View {
  @ObservedObject var store: InputSourceStore
  @StateObject private var loginItem = LoginItem()

  @AppStorage(Preferences.Key.showsIndicator) private var showsIndicator = true
  @AppStorage(Preferences.Key.usesCJKVFix) private var usesCJKVFix = true

  var body: some View {
    Form {
      shortcutsSection
      generalSection
      aboutSection
    }
    .formStyle(.grouped)
    .frame(minWidth: 460, idealWidth: 540, minHeight: 420, idealHeight: 600)
    .onAppear { loginItem.refresh() }
  }

  // MARK: Sections

  private var shortcutsSection: some View {
    Section {
      if store.sources.isEmpty {
        Text("No input sources are enabled.")
          .foregroundStyle(.secondary)
      } else {
        ForEach(store.sources) { source in
          ShortcutRow(
            source: source,
            isCurrent: source.id == store.currentSourceID,
            onChange: { shortcut in
              ShortcutManager.removeDuplicates(of: shortcut, keeping: source.id, among: store.sources)
            }
          )
        }
      }
    } header: {
      Text("Shortcuts")
    } footer: {
      HStack(alignment: .firstTextBaseline) {
        Text("Press a shortcut in any app to switch to its input source.")
          .foregroundStyle(.secondary)
        Spacer()
        Button("Manage Input Sources…", action: openKeyboardSettings)
          .buttonStyle(.link)
      }
      .font(.callout)
    }
  }

  private var generalSection: some View {
    Section("General") {
      Toggle("Launch at login", isOn: $loginItem.isEnabled)

      if loginItem.requiresApproval {
        HStack {
          Text("Kawa needs your approval in System Settings to launch at login.")
            .foregroundStyle(.secondary)
          Spacer()
          Button("Open Login Items…", action: LoginItem.openSystemSettings)
        }
        .font(.callout)
      }

      Toggle("Show indicator when switching", isOn: $showsIndicator)

      Toggle(isOn: $usesCJKVFix) {
        Text("Reliable switching to Chinese, Japanese, Korean and Vietnamese input methods")
        Text("Works around a macOS bug where these input methods don't take effect until focus changes. Focus briefly leaves the current window and returns.")
      }
    }
  }

  private var aboutSection: some View {
    Section {
      HStack {
        Text("Kawa \(Self.appVersion)")
          .foregroundStyle(.secondary)
        Spacer()
        Button("Quit Kawa") {
          NSApp.terminate(nil)
        }
      }
    }
  }

  // MARK: Helpers

  private func openKeyboardSettings() {
    if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
      NSWorkspace.shared.open(url)
    }
  }

  private static var appVersion: String {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
  }
}

private struct ShortcutRow: View {
  let source: InputSource
  let isCurrent: Bool
  let onChange: (KeyboardShortcuts.Shortcut?) -> Void

  var body: some View {
    LabeledContent {
      KeyboardShortcuts.Recorder(for: source.shortcutName, onChange: onChange)
    } label: {
      HStack(spacing: 8) {
        SourceIcon(image: source.icon)
        Text(source.name)
        if isCurrent {
          Text("Current")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(.quaternary, in: Capsule())
        }
      }
    }
  }
}

private struct SourceIcon: View {
  let image: NSImage?

  var body: some View {
    Group {
      if let image {
        Image(nsImage: image)
          .resizable()
          .interpolation(.high)
          .aspectRatio(contentMode: .fit)
      } else {
        Image(systemName: "keyboard")
          .foregroundStyle(.secondary)
      }
    }
    .frame(width: 18, height: 18)
  }
}

/// Launch-at-login state, backed by `SMAppService`.
final class LoginItem: ObservableObject {
  @Published private(set) var status = SMAppService.mainApp.status

  var isEnabled: Bool {
    get { status == .enabled }
    set {
      do {
        if newValue {
          try SMAppService.mainApp.register()
        } else {
          try SMAppService.mainApp.unregister()
        }
      } catch {
        NSLog("Kawa: failed to update login item: %@", error.localizedDescription)
      }
      refresh()
    }
  }

  var requiresApproval: Bool {
    status == .requiresApproval
  }

  func refresh() {
    status = SMAppService.mainApp.status
  }

  static func openSystemSettings() {
    SMAppService.openSystemSettingsLoginItems()
  }
}
