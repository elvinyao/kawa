import AppKit
import Carbon
import KeyboardShortcuts

/// A keyboard input source (keyboard layout or input method) that the user
/// has enabled in System Settings › Keyboard › Input Sources.
nonisolated struct InputSource: Identifiable, Equatable {
  let id: String
  let name: String
  let icon: NSImage?

  /// Chinese, Japanese, Korean or Vietnamese input method (not a plain layout).
  /// These are affected by a long-standing macOS bug where
  /// `TISSelectInputSource` does not take effect until the focus changes.
  let isCJKVInputMethod: Bool

  let tisInputSource: TISInputSource

  init?(_ tisInputSource: TISInputSource) {
    guard let id: String = tisInputSource.property(kTISPropertyInputSourceID) else {
      return nil
    }
    self.id = id
    self.name = tisInputSource.property(kTISPropertyLocalizedName) ?? id
    self.icon = Self.loadIcon(of: tisInputSource)

    let type: String? = tisInputSource.property(kTISPropertyInputSourceType)
    let languages: [String] = tisInputSource.property(kTISPropertyInputSourceLanguages) ?? []
    let isLayout = type == (kTISTypeKeyboardLayout as String)
    self.isCJKVInputMethod = !isLayout && languages.first.map(Self.isCJKVLanguage) == true

    self.tisInputSource = tisInputSource
  }

  static func == (lhs: InputSource, rhs: InputSource) -> Bool {
    lhs.id == rhs.id && lhs.name == rhs.name
  }

  /// The name under which this source's shortcut is stored.
  ///
  /// Kawa 1.x stored shortcuts under the source ID with dots replaced by
  /// dashes; keeping that scheme lets old shortcuts be migrated in place.
  var shortcutName: KeyboardShortcuts.Name {
    Self.shortcutName(forID: id)
  }

  static func shortcutName(forID id: String) -> KeyboardShortcuts.Name {
    KeyboardShortcuts.Name(id.replacingOccurrences(of: ".", with: "-"))
  }

  private static func isCJKVLanguage(_ language: String) -> Bool {
    ["ko", "ja", "vi"].contains(language) || language.hasPrefix("zh")
  }
}

// MARK: - Querying and selecting

nonisolated extension InputSource {
  /// Enabled, selectable keyboard input sources, in the order the system lists them.
  static func enabledSources() -> [InputSource] {
    let list = TISCreateInputSourceList(nil, false).takeRetainedValue() as NSArray
    let tisSources = list as! [TISInputSource]

    return tisSources
      .filter { source in
        let category: String? = source.property(kTISPropertyInputSourceCategory)
        let isSelectable: Bool = source.property(kTISPropertyInputSourceIsSelectCapable) ?? false
        return category == (kTISCategoryKeyboardInputSource as String) && isSelectable
      }
      .compactMap(InputSource.init)
  }

  static var currentSourceID: String? {
    let current = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
    return current.property(kTISPropertyInputSourceID)
  }
}

// MARK: - Icons

private nonisolated extension InputSource {
  static func loadIcon(of source: TISInputSource) -> NSImage? {
    if let url: URL = source.property(kTISPropertyIconImageURL) {
      for candidate in [url.retinaImageURL, url.tiffImageURL, url] {
        if let image = NSImage(contentsOf: candidate) {
          // Apple ships monochrome icons with a "Template" suffix; let them
          // adapt to light/dark appearance like they do in the system menu.
          image.isTemplate = url.lastPathComponent.contains("Template")
          return image
        }
      }
    }

    // Some (mostly third-party) input methods only provide a legacy IconRef,
    // which can only be converted with deprecated API. Use the icon of the
    // input method's bundle instead; the UI falls back to a generic keyboard
    // symbol when there is none.
    if let bundleID: String = source.property(kTISPropertyBundleID),
       let bundleURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
      return NSWorkspace.shared.icon(forFile: bundleURL.path)
    }

    return nil
  }
}

private nonisolated extension URL {
  var retinaImageURL: URL {
    let ext = pathExtension
    let base = deletingPathExtension().lastPathComponent
    return deletingLastPathComponent().appendingPathComponent("\(base)@2x").appendingPathExtension(ext)
  }

  var tiffImageURL: URL {
    deletingPathExtension().appendingPathExtension("tiff")
  }
}

// MARK: - TISInputSource helpers

nonisolated extension TISInputSource {
  /// Reads a TIS property, returning `nil` if it is missing or of an unexpected type.
  func property<T>(_ key: CFString) -> T? {
    guard let pointer = TISGetInputSourceProperty(self, key) else {
      return nil
    }
    return Unmanaged<AnyObject>.fromOpaque(pointer).takeUnretainedValue() as? T
  }
}
