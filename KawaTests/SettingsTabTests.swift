import Testing
@testable import Kawa

@Suite struct SettingsTabTests {
  /// Raw values are stored in preferences, so they must stay stable.
  @Test func rawValuesAreStable() {
    #expect(SettingsTab.allCases.map(\.rawValue) == ["shortcuts", "modifier-keys", "apps", "general", "about"])
  }

  @Test func everyTabHasTitleAndSymbol() {
    for tab in SettingsTab.allCases {
      #expect(!tab.title.isEmpty)
      #expect(!tab.symbolName.isEmpty)
    }
  }
}
