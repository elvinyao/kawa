import AppKit
import KeyboardShortcuts

/// Shortcuts offered to new users: ⌃⌥1, ⌃⌥2, … in the order of the input
/// source list. Few apps use these, and the digits are easy to remember.
enum SuggestedShortcuts {
  static let modifiers: NSEvent.ModifierFlags = [.control, .option]

  private static let digits: [KeyboardShortcuts.Key] = [.one, .two, .three, .four, .five, .six, .seven, .eight, .nine]

  /// Assigns digits in order, skipping combinations that `isTaken` (for
  /// example by macOS itself; the default). Sources beyond the available
  /// digits get none.
  static func make(
    for sourceIDs: [String],
    isTaken: ((KeyboardShortcuts.Shortcut) -> Bool)? = nil
  ) -> [String: KeyboardShortcuts.Shortcut] {
    // Resolved here rather than as a default argument: default arguments are
    // evaluated outside the main actor, where `isTakenBySystem` is unavailable.
    let isTaken = isTaken ?? { $0.isTakenBySystem }
    var available = digits
      .map { KeyboardShortcuts.Shortcut($0, modifiers: modifiers) }
      .filter { !isTaken($0) }
      .makeIterator()

    var result: [String: KeyboardShortcuts.Shortcut] = [:]
    for id in sourceIDs {
      guard let shortcut = available.next() else { break }
      result[id] = shortcut
    }
    return result
  }

  static func apply(to sources: [InputSource]) {
    let suggestions = make(for: sources.map(\.id))
    for source in sources {
      if let shortcut = suggestions[source.id] {
        KeyboardShortcuts.setShortcut(shortcut, for: source.shortcutName)
      }
    }
  }
}
