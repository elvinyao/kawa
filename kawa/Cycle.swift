import KeyboardShortcuts

/// Switching to the next of a chosen set of input sources, with one
/// shortcut or modifier key.
enum Cycle {
  /// Stands for "cycle" where an input source ID is expected (modifier key actions).
  nonisolated static let actionID = "io.github.elvinyao.kawa.cycle"

  /// Not derived from an input source ID, so it never collides with one.
  static let shortcutName = KeyboardShortcuts.Name("kawa-cycle")

  /// The input sources to cycle through, in the system's order: the chosen
  /// ones, or all of them when fewer than two of the chosen ones are enabled.
  static func members(of sources: [InputSource], chosenIDs: [String] = Preferences.cycleSourceIDs) -> [InputSource] {
    let chosen = Set(chosenIDs)
    let members = sources.filter { chosen.contains($0.id) }
    return members.count >= 2 ? members : sources
  }

  /// The member after `currentID`, wrapping around; the first member when
  /// the current input source isn't a member.
  nonisolated static func nextID(after currentID: String?, among memberIDs: [String]) -> String? {
    guard !memberIDs.isEmpty else { return nil }
    guard let currentID, let index = memberIDs.firstIndex(of: currentID) else {
      return memberIDs.first
    }
    return memberIDs[(index + 1) % memberIDs.count]
  }

  static func next(in store: InputSourceStore) -> InputSource? {
    let members = members(of: store.sources)
    return nextID(after: store.currentSourceID, among: members.map(\.id)).flatMap(store.source(withID:))
  }
}
