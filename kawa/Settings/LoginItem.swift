import AppKit
import ServiceManagement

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
