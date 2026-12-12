import SwiftUI

/// Layout shared by all settings tabs: a column of the same width on every
/// tab, with generous, even margins. Only the height follows the content, so
/// switching tabs never changes the window's width.
struct SettingsPage<Content: View>: View {
  @ViewBuilder var content: Content

  /// The width of every tab's content.
  static var contentWidth: CGFloat { 440 }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      content
    }
    .frame(width: Self.contentWidth, alignment: .leading)
    .padding(.horizontal, 30)
    .padding(.top, 22)
    .padding(.bottom, 26)
    .frame(minWidth: SettingsTab.minimumWindowWidth)
    .fixedSize(horizontal: false, vertical: true)
  }
}

/// Small secondary text that explains an option.
struct HintText: View {
  private let text: Text

  init(_ key: LocalizedStringKey) {
    text = Text(key)
  }

  init(verbatim string: String) {
    text = Text(verbatim: string)
  }

  var body: some View {
    text
      .font(.system(size: 11))
      .foregroundStyle(.secondary)
      .fixedSize(horizontal: false, vertical: true)
  }
}

/// A checkbox with a hint below it, aligned with the checkbox title.
struct CheckboxOption: View {
  let title: LocalizedStringKey
  let hint: LocalizedStringKey
  @Binding var isOn: Bool

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      Toggle(title, isOn: $isOn)
        .toggleStyle(.checkbox)
      HintText(hint)
        .padding(.leading, CheckboxOption.titleInset)
    }
  }

  /// Distance from the checkbox's leading edge to its title.
  static let titleInset: CGFloat = 20
}

/// Separates groups of related options.
struct SectionDivider: View {
  var body: some View {
    Divider()
      .padding(.vertical, 16)
  }
}

/// A link with an SF Symbol, used on the About tab.
struct IconLink: View {
  private let title: LocalizedStringKey
  private let systemImage: String
  private let destination: URL

  init(_ title: LocalizedStringKey, systemImage: String, destination: URL) {
    self.title = title
    self.systemImage = systemImage
    self.destination = destination
  }

  var body: some View {
    Link(destination: destination) {
      Label(title, systemImage: systemImage)
    }
  }
}
