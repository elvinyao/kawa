import SwiftUI

struct GeneralSettingsView: View {
  @AppStorage(Preferences.Key.shortcutsEnabled) private var shortcutsEnabled = true
  @AppStorage(Preferences.Key.showsMenuBarIcon) private var showsMenuBarIcon = true
  @AppStorage(Preferences.Key.menuBarStyle) private var menuBarStyle = MenuBarStyle.sourceIcon
  @AppStorage(Preferences.Key.showsIndicator) private var showsIndicator = true
  @AppStorage(Preferences.Key.usesCJKVFix) private var usesCJKVFix = true
  @StateObject private var loginItem = LoginItem()

  var body: some View {
    SettingsPage(width: 320) {
      masterSwitch

      SectionDivider()

      VStack(alignment: .leading, spacing: 14) {
        VStack(alignment: .leading, spacing: 6) {
          CheckboxOption(
            title: "Launch at Login",
            hint: "Start Kawa automatically when you log in",
            isOn: $loginItem.isEnabled
          )
          if loginItem.requiresApproval {
            loginApprovalNotice
          }
        }
        VStack(alignment: .leading, spacing: 8) {
          CheckboxOption(
            title: "Show in Menu Bar",
            hint: "When hidden, open Kawa again from Finder or Spotlight to see this window",
            isOn: $showsMenuBarIcon
          )
          menuBarStylePicker
        }
      }

      SectionDivider()

      VStack(alignment: .leading, spacing: 14) {
        CheckboxOption(
          title: "Show Switching Indicator",
          hint: "Briefly show the input source you switched to",
          isOn: $showsIndicator
        )
        CheckboxOption(
          title: "Reliable CJKV Switching",
          hint: "Makes Chinese, Japanese, Korean and Vietnamese input methods take effect immediately by briefly moving focus away and back",
          isOn: $usesCJKVFix
        )
      }
    }
    .onAppear { loginItem.refresh() }
  }

  private var masterSwitch: some View {
    HStack(alignment: .center, spacing: 12) {
      VStack(alignment: .leading, spacing: 3) {
        Text("Enable Kawa")
          .font(.system(size: 15, weight: .semibold))
        HintText(shortcutsEnabled ? "Your shortcuts work in every app" : "All shortcuts are paused")
      }
      Spacer(minLength: 0)
      Toggle("Enable Kawa", isOn: $shortcutsEnabled)
        .toggleStyle(.switch)
        .labelsHidden()
    }
  }

  private var menuBarStylePicker: some View {
    Picker("Display", selection: $menuBarStyle) {
      ForEach(MenuBarStyle.allCases) { style in
        Text(verbatim: style.title).tag(style)
      }
    }
    .pickerStyle(.menu)
    .fixedSize()
    .padding(.leading, CheckboxOption.titleInset)
    .disabled(!showsMenuBarIcon)
  }

  private var loginApprovalNotice: some View {
    HStack(spacing: 6) {
      Image(systemName: "exclamationmark.triangle.fill")
        .foregroundStyle(.yellow)
      Text("Needs your approval in System Settings")
        .font(.system(size: 11))
      Button("Open…") { LoginItem.openSystemSettings() }
        .controlSize(.small)
    }
    .padding(.leading, CheckboxOption.titleInset)
  }
}
