<img src="resource/png/logo.png" width="128" height="128" alt="Kawa icon">

# Kawa [![Build](https://github.com/elvinyao/kawa/actions/workflows/build.yml/badge.svg)](https://github.com/elvinyao/kawa/actions/workflows/build.yml) [![License](https://img.shields.io/badge/license-MIT-lightgrey.svg)](LICENSE) [![Release](https://img.shields.io/github/v/release/elvinyao/kawa)](https://github.com/elvinyao/kawa/releases)

A macOS input source switcher with user-defined shortcuts.

This is an independently maintained continuation of
[utatti/kawa](https://github.com/utatti/kawa), rebuilt for current versions of
macOS.

## Install

Download `Kawa.zip` from [Releases](https://github.com/elvinyao/kawa/releases),
unzip it and move `Kawa.app` to `Applications`.

### Upgrading from Kawa 1.x

Kawa 2 is a separate app (its bundle ID is `io.github.elvinyao.kawa`). On first
launch it imports your shortcuts and settings from Kawa 1.x without changing
them, and offers to quit the old version if it is still running. You can then
delete the old `Kawa.app`.

## Features

* A global shortcut for each input source, switching to it directly
* Or tap a modifier key on its own, e.g. left ⌘ for English and right ⌘ for
  Japanese (needs Accessibility access)
* One shortcut to cycle through the input sources you choose
* Automatic switching per app, e.g. English in Terminal, Chinese in WeChat
* Menu bar menu listing your input sources, with the current one checked
* A small on-screen indicator showing the input source you switched to
* Reliable switching to Chinese, Japanese, Korean and Vietnamese input methods
  (see below)
* Launch at login
* Menu bar item can show the current input source (icon or name)
* VoiceOver support

Available in English, 简体中文, 繁體中文, 日本語, 한국어, Deutsch, Français,
Español, Italiano, Português (Brasil) and Русский.

Requires macOS 13 Ventura or later.

## Chinese, Japanese, Korean and Vietnamese input methods

macOS has a long-standing bug: when an app selects a CJKV input method with
`TISSelectInputSource`, the menu bar shows the new input method but the focused
text field keeps using the previous one until the focus changes.

Kawa works around this by moving focus to an invisible window and straight
back. You can turn this off in Settings if it causes problems.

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

## License

Kawa is released under the [MIT License](LICENSE).
