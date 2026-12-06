![logo](resource/png/logo.png)

# Kawa [![GitHub license](https://img.shields.io/badge/license-MIT-lightgrey.svg)](https://raw.githubusercontent.com/utatti/kawa/master/LICENSE) [![GitHub release](https://img.shields.io/github/release/utatti/kawa.svg)](https://github.com/utatti/kawa/releases)

A macOS input source switcher with user-defined shortcuts.

## Demo

[![demo](https://cloud.githubusercontent.com/assets/1013641/9109734/d73505e4-3c72-11e5-9c71-49cdf4a484da.gif)](http://vimeo.com/135542587)

## Install

### Using [Homebrew](https://brew.sh/)

```shell
brew update
brew install --cask kawa
```

### Manually

The prebuilt binaries can be found in [Releases](https://github.com/utatti/kawa/releases).

Unzip `Kawa.zip` and move `Kawa.app` to `Applications`.

## Features

* A global shortcut for each input source, switching to it directly
* Menu bar menu listing your input sources, with the current one checked
* A small on-screen indicator showing the input source you switched to
* Reliable switching to Chinese, Japanese, Korean and Vietnamese input methods
  (see below)
* Launch at login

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

Source files live in `kawa/`. The Xcode project syncs with that folder, so new
files are picked up without editing the project.

## License

Kawa is released under the [MIT License](LICENSE).
