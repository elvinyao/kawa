import SwiftUI

struct ModifierKeysSettingsView: View {
  @ObservedObject var store: InputSourceStore
  @ObservedObject private var permission = AccessibilityPermission.shared
  @State private var actions = Preferences.modifierKeyActions

  var body: some View {
    SettingsPage(width: 440) {
      HintText("Tap a modifier key on its own to switch input sources. Holding it or using it in a shortcut works as usual.")
        .padding(.bottom, 10)

      if !permission.isTrusted {
        permissionNotice
          .padding(.bottom, 12)
      }

      keyList
        .disabled(!permission.isTrusted)
    }
    .onAppear {
      permission.refresh()
      actions = Preferences.modifierKeyActions
    }
    .onChange(of: actions) { newValue in
      Preferences.modifierKeyActions = newValue
    }
  }

  private var permissionNotice: some View {
    HStack(alignment: .top, spacing: 10) {
      Image(systemName: "lock.shield")
        .font(.system(size: 20))
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text("Kawa needs Accessibility access")
          .font(.system(size: 13, weight: .medium))
        HintText("To tell a tap from a shortcut, Kawa needs to see key presses. They are never stored or sent anywhere.")
      }
      Spacer(minLength: 8)
      Button("Grant Access…") { permission.request() }
        .fixedSize()
    }
    .padding(12)
    .background(
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .fill(Color.accentColor.opacity(0.08))
    )
    .accessibilityElement(children: .contain)
  }

  private var keyList: some View {
    VStack(spacing: 0) {
      ForEach(Array(ModifierKey.allCases.enumerated()), id: \.element) { index, key in
        if index > 0 {
          Divider().padding(.leading, 46)
        }
        ModifierKeyRow(key: key, sources: store.sources, selection: binding(for: key))
          .frame(height: 40)
      }
    }
    .background(
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .fill(Color(nsColor: .controlBackgroundColor))
    )
    .overlay(
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .strokeBorder(Color(nsColor: .separatorColor))
    )
  }

  private func binding(for key: ModifierKey) -> Binding<String?> {
    Binding(
      get: {
        // An input source that was removed in System Settings shows as "Do Nothing".
        actions[key].flatMap { id in id == Cycle.actionID || store.source(withID: id) != nil ? id : nil }
      },
      set: { actions[key] = $0 }
    )
  }
}

private struct ModifierKeyRow: View {
  let key: ModifierKey
  let sources: [InputSource]
  @Binding var selection: String?

  var body: some View {
    HStack(spacing: 10) {
      KeyCap(symbol: key.symbol)
        .accessibilityHidden(true)
      Text(verbatim: key.title)
      Spacer(minLength: 12)
      Picker(key.title, selection: $selection) {
        Text("Do Nothing").tag(String?.none)
        Text("Cycle Through Input Sources").tag(String?.some(Cycle.actionID))
        Divider()
        ForEach(sources) { source in
          Text(verbatim: source.name).tag(String?.some(source.id))
        }
      }
      .labelsHidden()
      .fixedSize()
      .frame(width: 190, alignment: .trailing)
    }
    .padding(.horizontal, 12)
  }
}

/// A small keyboard key showing a modifier symbol.
private struct KeyCap: View {
  let symbol: String

  var body: some View {
    Text(verbatim: symbol)
      .font(.system(size: 13, weight: .medium))
      .frame(width: 24, height: 22)
      .background(
        RoundedRectangle(cornerRadius: 5, style: .continuous)
          .fill(Color(nsColor: .windowBackgroundColor))
          .shadow(color: .black.opacity(0.18), radius: 0.5, y: 0.5)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 5, style: .continuous)
          .strokeBorder(Color(nsColor: .separatorColor))
      )
  }
}
