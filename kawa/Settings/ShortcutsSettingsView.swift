import AppKit
import KeyboardShortcuts
import SwiftUI

struct ShortcutsSettingsView: View {
  @ObservedObject var store: InputSourceStore
  @State private var isConfirmingClearAll = false
  @State private var hasShortcuts = false
  @State private var cycleSourceIDs = Preferences.cycleSourceIDs

  private let rowHeight: CGFloat = 40
  private let maxVisibleRows = 8

  var body: some View {
    SettingsPage(width: 440) {
      if !hasShortcuts && !store.sources.isEmpty {
        quickStart
          .padding(.bottom, 12)
      } else {
        HintText("Press a shortcut in any app to switch directly to that input source.")
          .padding(.bottom, 10)
      }

      sourceList

      if store.sources.count >= 2 {
        cycleRow
          .padding(.top, 12)
      }

      HStack {
        Button("Input Sources…") {
          NSWorkspace.shared.open(AppInfo.keyboardSettingsURL)
        }
        Spacer()
        Button("Clear All…") {
          isConfirmingClearAll = true
        }
        .disabled(!hasShortcuts)
      }
      .padding(.top, 14)
    }
    .onAppear(perform: updateHasShortcuts)
    .onChange(of: cycleSourceIDs) { Preferences.cycleSourceIDs = $0 }
    .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
      updateHasShortcuts()
    }
    .alert("Clear all shortcuts?", isPresented: $isConfirmingClearAll) {
      Button("Clear All", role: .destructive) {
        KeyboardShortcuts.resetAll()
      }
      // Return must not clear everything by accident.
      Button("Cancel", role: .cancel) {}
        .keyboardShortcut(.defaultAction)
    } message: {
      Text("The shortcuts of all input sources will be removed.")
    }
  }

  private func updateHasShortcuts() {
    hasShortcuts = !KeyboardShortcuts.storedNames.isEmpty
  }

  // MARK: Quick start

  /// Shown while no shortcut is set, so a new user can start in one click.
  private var quickStart: some View {
    HStack(alignment: .top, spacing: 12) {
      Image(systemName: "sparkles")
        .font(.system(size: 20))
        .foregroundStyle(Color.accentColor)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text("Give each input source a shortcut")
          .font(.system(size: 13, weight: .medium))
          .fixedSize(horizontal: false, vertical: true)
        HStack(alignment: .bottom, spacing: 12) {
          HintText("Click a field and press keys, or start with \(suggestionExample). You can change them any time.")
          Spacer(minLength: 0)
          Button("Use Suggested") {
            SuggestedShortcuts.apply(to: store.sources)
          }
          .keyboardShortcut(.defaultAction)
          .fixedSize()
        }
      }
    }
    .padding(12)
    .background(
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .fill(Color.accentColor.opacity(0.08))
    )
    .accessibilityElement(children: .contain)
  }

  /// "⌃⌥1, ⌃⌥2"
  private var suggestionExample: String {
    let shortcuts = SuggestedShortcuts.make(for: store.sources.prefix(2).map(\.id))
    return store.sources.prefix(2).compactMap { shortcuts[$0.id]?.description }.joined(separator: ", ")
  }

  // MARK: List

  private var sourceList: some View {
    Group {
      if store.sources.isEmpty {
        emptyState
      } else {
        ScrollView {
          VStack(spacing: 0) {
            ForEach(Array(store.sources.enumerated()), id: \.element.id) { index, source in
              if index > 0 {
                Divider().padding(.leading, 42)
              }
              ShortcutRow(source: source, isCurrent: source.id == store.currentSourceID) { shortcut in
                ShortcutManager.removeDuplicates(of: shortcut, keeping: source.shortcutName, among: store.sources)
              }
              .frame(height: rowHeight)
            }
          }
        }
        .scrollDisabled(store.sources.count <= maxVisibleRows)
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

  /// Rows plus the 1pt dividers between them; long lists scroll.
  private var listHeight: CGFloat {
    let visibleRows = CGFloat(min(store.sources.count, maxVisibleRows))
    return visibleRows * rowHeight + max(visibleRows - 1, 0)
  }

  // MARK: Cycle

  private var cycleRow: some View {
    HStack(spacing: 10) {
      Image(systemName: "arrow.triangle.2.circlepath")
        .font(.system(size: 14))
        .foregroundStyle(.secondary)
        .frame(width: 20, height: 20)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 1) {
        Text("Cycle Through Input Sources")
          .lineLimit(1)
        Menu {
          ForEach(store.sources) { source in
            Toggle(source.name, isOn: cycleMembership(of: source))
              .disabled(isLastCycleMembers(source))
          }
        } label: {
          Text(verbatim: cycleSummary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.visible)
        .font(.system(size: 10))
        .foregroundStyle(.secondary)
        .fixedSize()
        .accessibilityLabel(Text("Input sources to cycle through"))
        .accessibilityValue(Text(verbatim: cycleSummary))
      }

      Spacer(minLength: 12)

      ShortcutRecorder(
        name: Cycle.shortcutName,
        accessibilityLabel: String(localized: "Shortcut for cycling through input sources"),
        onChange: { shortcut in
          ShortcutManager.removeDuplicates(of: shortcut, keeping: Cycle.shortcutName, among: store.sources)
        }
      )
      .frame(width: 190)
    }
    .padding(.horizontal, 12)
    .frame(height: 44)
    .background(
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .fill(Color(nsColor: .controlBackgroundColor))
    )
    .overlay(
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .strokeBorder(Color(nsColor: .separatorColor))
    )
    .accessibilityElement(children: .contain)
  }

  private var cycleMembers: [InputSource] {
    Cycle.members(of: store.sources, chosenIDs: cycleSourceIDs)
  }

  /// "All input sources", or the chosen ones: "ABC, Pinyin".
  private var cycleSummary: String {
    let members = cycleMembers
    if members.count == store.sources.count {
      return String(localized: "All input sources")
    }
    return members.map(\.name).joined(separator: ", ")
  }

  private func cycleMembership(of source: InputSource) -> Binding<Bool> {
    Binding(
      get: { cycleMembers.contains { $0.id == source.id } },
      set: { isMember in
        var ids = cycleMembers.map(\.id)
        if isMember {
          ids.append(source.id)
        } else {
          ids.removeAll { $0 == source.id }
        }
        // Store "all" as empty, so input sources added later are included.
        cycleSourceIDs = ids.count == store.sources.count ? [] : ids
      }
    )
  }

  /// At least two input sources must remain to cycle through.
  private func isLastCycleMembers(_ source: InputSource) -> Bool {
    let members = cycleMembers
    return members.count <= 2 && members.contains { $0.id == source.id }
  }

  private var emptyState: some View {
    VStack(spacing: 6) {
      Image(systemName: "keyboard")
        .font(.system(size: 26, weight: .light))
        .foregroundStyle(.tertiary)
        .accessibilityHidden(true)
      Text("No Input Sources")
        .font(.system(size: 13, weight: .medium))
      HintText("Add input sources in System Settings to give them shortcuts.")
        .multilineTextAlignment(.center)
    }
    .padding(24)
    .frame(maxWidth: .infinity)
  }
}

private struct ShortcutRow: View {
  let source: InputSource
  let isCurrent: Bool
  let onChange: (KeyboardShortcuts.Shortcut?) -> Void

  var body: some View {
    HStack(spacing: 10) {
      SourceIcon(image: source.icon)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 1) {
        Text(verbatim: source.name)
          .lineLimit(1)
        if isCurrent {
          Text("Current")
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
        }
      }
      // Read as one element: "ABC, Current".
      .accessibilityElement(children: .combine)

      Spacer(minLength: 12)

      // Wide enough for the longest placeholder ("Enregistrer le raccourci").
      ShortcutRecorder(
        name: source.shortcutName,
        accessibilityLabel: String(localized: "Shortcut for \(source.name)"),
        onChange: onChange
      )
      .frame(width: 190)
    }
    .padding(.horizontal, 12)
    .accessibilityElement(children: .contain)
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
    .frame(width: 20, height: 20)
  }
}

/// KeyboardShortcuts' recorder field, allowed to grow wider than its fixed
/// intrinsic width so translated placeholders aren't clipped.
private struct ShortcutRecorder: NSViewRepresentable {
  let name: KeyboardShortcuts.Name
  /// The recorder's own label is its placeholder; name the input source instead.
  let accessibilityLabel: String
  let onChange: (KeyboardShortcuts.Shortcut?) -> Void

  final class Coordinator {
    var onChange: (KeyboardShortcuts.Shortcut?) -> Void

    init(onChange: @escaping (KeyboardShortcuts.Shortcut?) -> Void) {
      self.onChange = onChange
    }
  }

  func makeCoordinator() -> Coordinator {
    Coordinator(onChange: onChange)
  }

  func makeNSView(context: Context) -> KeyboardShortcuts.RecorderCocoa {
    let coordinator = context.coordinator
    let recorder = KeyboardShortcuts.RecorderCocoa(for: name) { shortcut in
      coordinator.onChange(shortcut)
    }
    recorder.setContentHuggingPriority(.defaultLow, for: .horizontal)
    recorder.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    recorder.setAccessibilityLabel(accessibilityLabel)
    return recorder
  }

  func updateNSView(_ recorder: KeyboardShortcuts.RecorderCocoa, context: Context) {
    context.coordinator.onChange = onChange
    if recorder.shortcutName != name {
      recorder.shortcutName = name
    }
    recorder.setAccessibilityLabel(accessibilityLabel)
  }
}
