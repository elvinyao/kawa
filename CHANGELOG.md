## 2.0.0 (Unreleased)

* New bundle ID `io.github.elvinyao.kawa`: Kawa is now maintained at
  elvinyao/kawa. Shortcuts and settings are imported from Kawa 1.x on first
  launch, and you are offered to quit the old version if it is running
* Require macOS 13 or later
* New app icon in the Liquid Glass style, based on the original, with dark,
  clear and tinted variants
* Tap a modifier key (left or right Command, Option or Shift) on its own to
  switch to an input source; needs Accessibility access
* Switch input sources automatically per app (e.g. English in Terminal)
* One shortcut (or modifier key) to cycle through chosen input sources
* Quick start: one click assigns suggested shortcuts (⌃⌥1, ⌃⌥2, …), skipping
  ones macOS already uses
* The menu bar item shows the Kawa icon, or optionally the current input
  source's icon or name
* VoiceOver: announce the input source after switching, label shortcut
  fields; respect Reduce Motion
* Shortcuts now work from launch; before, they were only bound once the
  settings window had been opened
* Fix shortcuts switching to the wrong input source when the list scrolled
* Fix the settings window not opening on first launch
* Restore reliable switching to CJKV input methods (can be turned off). Keys
  pressed during the switch are passed on to the app when Kawa has
  Accessibility access, and never reach Kawa's own menu
* A modifier key used in a system or global shortcut, such as ⌘Space or
  ⌘Tab, no longer counts as a tap
* Redesigned settings window with Shortcuts, General and About tabs
* Add a master switch to pause all shortcuts, and an option to hide the menu bar icon
* Localize into Simplified and Traditional Chinese, Japanese, Korean, German,
  French, Spanish, Italian, Brazilian Portuguese and Russian
* Menu bar menu lists input sources and their shortcuts
* Replace notifications with a lightweight on-screen indicator
* Add launch at login
* Refresh the input source list when sources are added or removed in System Settings
* Prevent assigning the same shortcut to two input sources
* Replace Carthage and MASShortcut with Swift Package Manager and KeyboardShortcuts

## 1.1.0 (10 Nov 2017)

* Remove previous notifications on new one (#17)

## 1.0.1 (18 Sep 2017)

* Make statusbar icon visible in dark UI

## 1.0.0 (16 Sep 2017)

* Add an option to show macOS notification on source change (#9)
* Implement a proper workaround for the known CJKV bug (#12)
* Update licenses for 2017
* Minor code refactoring

## 0.1.3 (3 Oct 2016)

* Use Swift 3
* Remove 'advanced input switching'

## 0.1.2 (6 Aug 2015)

* Change 'simple method' option to 'advanced method' option.
* Open 'Preferences' initially only for the first launch.

## 0.1.0 (6 Aug 2015)

* Initial release
