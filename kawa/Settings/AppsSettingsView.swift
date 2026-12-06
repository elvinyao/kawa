import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct AppsSettingsView: View {
  @ObservedObject var store: InputSourceStore
  @State private var rules = Preferences.appRules
  @State private var selection: AppRule.ID?

  private let rowHeight: CGFloat = 40
  private let maxVisibleRows = 7

  var body: some View {
    SettingsPage(width: 440) {
      HintText("Switch to an input source automatically whenever you switch to an app.")
        .padding(.bottom, 10)

      ruleList

      HStack(spacing: 8) {
        addMenu
        Button {
          if let selection { remove(selection) }
        } label: {
          Image(systemName: "minus")
            .frame(width: 14)
        }
        .help(Text("Remove"))
        .accessibilityLabel(Text("Remove"))
        .disabled(selection == nil)
        Spacer()
      }
      .padding(.top, 10)
    }
    .onAppear { rules = Preferences.appRules }
    .onChange(of: rules) { Preferences.appRules = $0 }
  }

  // MARK: List

  private var ruleList: some View {
    Group {
      if rules.isEmpty {
        emptyState
      } else {
        ScrollView {
          VStack(spacing: 0) {
            ForEach(Array(rules.enumerated()), id: \.element.id) { index, rule in
              if index > 0 {
                Divider().padding(.leading, 42)
              }
              AppRuleRow(
                rule: rule,
                sources: store.sources,
                isSelected: selection == rule.id,
                sourceID: sourceBinding(for: rule.id)
              )
              .frame(height: rowHeight)
              .contentShape(Rectangle())
              .onTapGesture { selection = rule.id }
              .contextMenu {
                Button("Remove") { remove(rule.id) }
              }
              .accessibilityAction(named: Text("Remove")) { remove(rule.id) }
            }
          }
        }
        .scrollDisabled(rules.count <= maxVisibleRows)
        .frame(height: listHeight)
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
    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
  }

  private var listHeight: CGFloat {
    let visibleRows = CGFloat(min(rules.count, maxVisibleRows))
    return visibleRows * rowHeight + max(visibleRows - 1, 0)
  }

  private var emptyState: some View {
    VStack(spacing: 6) {
      Image(systemName: "square.grid.2x2")
        .font(.system(size: 26, weight: .light))
        .foregroundStyle(.tertiary)
        .accessibilityHidden(true)
      Text("No Apps")
        .font(.system(size: 13, weight: .medium))
      HintText("For example, English in Terminal and Chinese in WeChat.")
        .multilineTextAlignment(.center)
    }
    .padding(24)
    .frame(maxWidth: .infinity)
  }

  private func remove(_ id: AppRule.ID) {
    rules.removeAll { $0.id == id }
    if selection == id {
      selection = nil
    }
  }

  private func sourceBinding(for id: AppRule.ID) -> Binding<String> {
    Binding(
      get: { rules.first { $0.id == id }?.sourceID ?? "" },
      set: { newValue in
        if let index = rules.firstIndex(where: { $0.id == id }) {
          rules[index].sourceID = newValue
        }
      }
    )
  }

  // MARK: Adding

  private var addMenu: some View {
    Menu {
      let apps = runningApps
      if !apps.isEmpty {
        Section("Running Apps") {
          ForEach(apps, id: \.bundleID) { app in
            Button {
              add(bundleID: app.bundleID)
            } label: {
              Label {
                Text(verbatim: app.name)
              } icon: {
                Image(nsImage: app.icon)
              }
            }
          }
        }
      }
      Divider()
      Button("Choose App…", action: chooseApp)
    } label: {
      Image(systemName: "plus")
        .frame(width: 14)
    }
    .menuIndicator(.hidden)
    .fixedSize()
    .help(Text("Add App"))
    .accessibilityLabel(Text("Add App"))
    .disabled(store.sources.isEmpty)
  }

  private struct RunningApp {
    let bundleID: String
    let name: String
    let icon: NSImage
  }

  /// Regular apps that are running and have no rule yet.
  private var runningApps: [RunningApp] {
    let existing = Set(rules.map(\.bundleID))
    var seen = Set<String>()
    return NSWorkspace.shared.runningApplications
      .filter { $0.activationPolicy == .regular && $0 != NSRunningApplication.current }
      .compactMap { app -> RunningApp? in
        guard let id = app.bundleIdentifier, !existing.contains(id), seen.insert(id).inserted else { return nil }
        let icon = (app.icon?.copy() as? NSImage) ?? NSWorkspace.shared.icon(for: .application)
        icon.size = NSSize(width: 16, height: 16)
        return RunningApp(bundleID: id, name: app.localizedName ?? id, icon: icon)
      }
      .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }

  private func chooseApp() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.application]
    panel.directoryURL = URL(fileURLWithPath: "/Applications")
    panel.allowsMultipleSelection = true
    panel.prompt = String(localized: "Add")
    guard panel.runModal() == .OK else { return }
    for url in panel.urls {
      if let id = Bundle(url: url)?.bundleIdentifier {
        add(bundleID: id)
      }
    }
  }

  private func add(bundleID: String) {
    guard !rules.contains(where: { $0.bundleID == bundleID }) else {
      selection = bundleID
      return
    }
    // Start with the input source in use now; most people add the app
    // they were just typing in.
    let sourceID = store.currentSourceID.flatMap { store.source(withID: $0)?.id } ?? store.sources.first?.id
    guard let sourceID else { return }
    rules.append(AppRule(bundleID: bundleID, sourceID: sourceID))
    selection = bundleID
  }
}

private struct AppRuleRow: View {
  let rule: AppRule
  let sources: [InputSource]
  let isSelected: Bool
  @Binding var sourceID: String

  var body: some View {
    let app = AppInfoLookup(bundleID: rule.bundleID)
    HStack(spacing: 10) {
      Image(nsImage: app.icon)
        .resizable()
        .frame(width: 20, height: 20)
        .accessibilityHidden(true)
      Text(verbatim: app.name)
        .lineLimit(1)
      Spacer(minLength: 12)
      Picker(app.name, selection: $sourceID) {
        ForEach(sources) { source in
          Text(verbatim: source.name).tag(source.id)
        }
        if !sources.contains(where: { $0.id == sourceID }) {
          // The input source was removed in System Settings.
          Text("Unavailable").tag(sourceID)
        }
      }
      .labelsHidden()
      .fixedSize()
      .frame(width: 190, alignment: .trailing)
    }
    .padding(.horizontal, 12)
    .background(isSelected ? Color.accentColor.opacity(0.12) : .clear)
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }
}
