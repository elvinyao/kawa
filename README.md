<img src="resource/png/logo.png" width="128" height="128" alt="Kawa icon">

# Kawa [![Build](https://github.com/elvinyao/kawa/actions/workflows/build.yml/badge.svg)](https://github.com/elvinyao/kawa/actions/workflows/build.yml) [![License](https://img.shields.io/badge/license-MIT-lightgrey.svg)](LICENSE) [![Release](https://img.shields.io/github/v/release/elvinyao/kawa)](https://github.com/elvinyao/kawa/releases)

A macOS input source switcher with user-defined shortcuts.

This is an independently maintained continuation of
[utatti/kawa](https://github.com/utatti/kawa), rebuilt for current versions of
macOS.

## Install

Download `Kawa.dmg` from the [latest release](https://github.com/elvinyao/kawa/releases/latest),
open it and drag Kawa to Applications. `Kawa.zip` holds the same app.

### Upgrading from Kawa 1.x

Kawa 2 is a separate app (its bundle ID is `io.github.elvinyao.kawa`). On first
launch it imports your shortcuts and settings from Kawa 1.x without changing
them, and offers to quit the old version if it is still running. You can then
delete the old `Kawa.app`.

## Features

**Switch the way you like**

* A global shortcut for each input source, switching to it directly
* Tap a modifier key on its own, e.g. left ⌘ for English and right ⌘ for
  Japanese (see below)
* One shortcut or modifier key to cycle through the input sources you choose
* Automatic switching per app, e.g. English in Terminal and Chinese in WeChat
* The menu bar menu, listing your input sources and their shortcuts

**Stay oriented**

* The menu bar item shows the Kawa icon, or the current input source's icon
  or name
* A small on-screen indicator shows the input source you switched to
* VoiceOver announces the new input source

**Works reliably**

* Chinese, Japanese, Korean and Vietnamese input methods take effect right
  away (see below)
* Quick start with suggested shortcuts, launch at login, a switch to pause
  everything

Available in English, 简体中文, 繁體中文, 日本語, 한국어, Deutsch, Français,
Español, Italiano, Português (Brasil) and Русский.

Requires macOS 13 Ventura or later.

## Modifier keys and Accessibility access

To tell a tap of ⌘ from a shortcut such as ⌘C, Kawa has to see key presses,
which macOS only allows with Accessibility access (System Settings › Privacy &
Security › Accessibility). Kawa asks for it only when you use the Modifier
Keys tab, and never stores or sends key presses.

If modifier keys stop working after updating Kawa, remove Kawa from that list
and add it again: macOS ties the permission to the exact app build.

## Chinese, Japanese, Korean and Vietnamese input methods

macOS has a long-standing bug: when an app selects a CJKV input method with
`TISSelectInputSource`, the menu bar shows the new input method but the focused
text field keeps using the previous one until the focus changes.

Kawa works around this by moving focus to an invisible window and straight
back, which takes a fraction of a second. A key you press in that moment is
passed on to the app afterwards if Kawa has Accessibility access, and is lost
otherwise. Panels that close when they lose the focus, such as Spotlight,
close when you switch to a CJKV input method while they are open. You can turn
the workaround off in Settings if it causes problems.

## Development

Requirements: Xcode 26 or later.

```bash
$ git clone https://github.com/elvinyao/kawa.git
$ open kawa/kawa.xcodeproj
```

Dependencies are managed with Swift Package Manager and resolved by Xcode
automatically. The only dependency is
[KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts).

Run the unit tests with ⌘U in Xcode, or:

```bash
$ xcodebuild -project kawa.xcodeproj -scheme kawa -destination 'platform=macOS' test
```

Source files live in `kawa/`. The Xcode project syncs with that folder, so new
files are picked up without editing the project.

To publish a release, push a version tag; see [RELEASING.md](RELEASING.md).

## License

Kawa is released under the [MIT License](LICENSE).
