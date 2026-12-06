import AppKit
import SwiftUI

/// A small, non-interactive indicator that briefly shows the input source
/// that was just selected, near the bottom of the screen under the pointer.
final class HUDController {
  static let shared = HUDController()

  private var panel: NSPanel?
  private var hideTask: Task<Void, Never>?

  func show(_ source: InputSource) {
    let panel = self.panel ?? makePanel()
    self.panel = panel

    let hostingView = NSHostingView(rootView: HUDView(name: source.name, icon: source.icon))
    let size = hostingView.fittingSize

    // A light, toast-like card that follows the system appearance.
    let background = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
    background.material = .popover
    background.blendingMode = .behindWindow
    background.state = .active
    background.wantsLayer = true
    background.layer?.cornerRadius = 16
    background.layer?.cornerCurve = .continuous
    background.layer?.masksToBounds = true
    background.layer?.borderWidth = 0.5
    background.layer?.borderColor = NSColor.separatorColor.cgColor

    hostingView.frame = background.bounds
    hostingView.autoresizingMask = [.width, .height]
    background.addSubview(hostingView)

    panel.contentView = background
    panel.setFrame(frame(for: size), display: true)
    // Cancel a fade-out that may still be running from the previous switch.
    NSAnimationContext.runAnimationGroup({ context in
      context.duration = 0
      panel.animator().alphaValue = 1
    }, completionHandler: nil)
    panel.orderFrontRegardless()

    hideTask?.cancel()
    hideTask = Task { [weak self] in
      try? await Task.sleep(for: .milliseconds(900))
      guard !Task.isCancelled, let panel = self?.panel else { return }

      await NSAnimationContext.runAnimationGroup { context in
        context.duration = 0.25
        panel.animator().alphaValue = 0
      }

      guard !Task.isCancelled else { return }
      panel.orderOut(nil)
    }
  }

  private func frame(for size: NSSize) -> NSRect {
    let mouse = NSEvent.mouseLocation
    let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

    return NSRect(
      x: visible.midX - size.width / 2,
      y: visible.minY + visible.height * 0.15,
      width: size.width,
      height: size.height
    )
  }

  private func makePanel() -> NSPanel {
    let panel = NSPanel(
      contentRect: .zero,
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: true
    )
    panel.isFloatingPanel = true
    panel.level = .statusBar
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    panel.ignoresMouseEvents = true
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.hidesOnDeactivate = false
    panel.canHide = false
    panel.isReleasedWhenClosed = false
    return panel
  }
}

private struct HUDView: View {
  let name: String
  let icon: NSImage?

  var body: some View {
    HStack(spacing: 10) {
      if let icon {
        Image(nsImage: icon)
          .resizable()
          .interpolation(.high)
          .aspectRatio(contentMode: .fit)
          .frame(width: 20, height: 20)
      }
      Text(verbatim: name)
        .font(.system(size: 15, weight: .semibold))
        .lineLimit(1)
    }
    .padding(.horizontal, 22)
    .padding(.vertical, 13)
    .fixedSize()
  }
}
