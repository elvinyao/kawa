import AppKit
import SwiftUI

struct AboutSettingsView: View {
  var body: some View {
    SettingsPage(width: 300) {
      VStack(spacing: 0) {
        Image(nsImage: NSApp.applicationIconImage)
          .resizable()
          .frame(width: 96, height: 96)
          .accessibilityHidden(true)

        Text(verbatim: "Kawa")
          .font(.system(size: 20, weight: .semibold))
          .padding(.top, 6)

        Text("Version \(AppInfo.version)")
          .font(.system(size: 11))
          .foregroundStyle(.secondary)
          .textSelection(.enabled)
          .padding(.top, 2)

        Text("Switch input sources with a single keystroke.")
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.top, 14)

        VStack(alignment: .leading, spacing: 8) {
          IconLink("View on GitHub", systemImage: "chevron.left.forwardslash.chevron.right", destination: AppInfo.repositoryURL)
          IconLink("Release Notes", systemImage: "doc.text", destination: AppInfo.releasesURL)
          IconLink("Report an Issue", systemImage: "exclamationmark.bubble", destination: AppInfo.issuesURL)
        }
        .padding(.top, 18)

        HintText("Originally created by utatti and contributors. Released under the MIT License.")
          .multilineTextAlignment(.center)
          .padding(.top, 22)
      }
      .frame(maxWidth: .infinity)
    }
  }
}
