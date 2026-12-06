# Icons

The app icon is `kawa/AppIcon.icon`, an Icon Composer document: the original
Kawa icon's three slanted bars as Liquid Glass layers on its dark slate
background. macOS renders the glass, and the dark, clear and tinted variants;
Xcode makes flat icons for macOS versions before 26.

Edit it with Icon Composer (Xcode › Open Developer Tool › Icon Composer) or by
hand: the bars are `Assets/bar*.svg` on a 1024 × 1024 canvas, the background
and glass settings are in `icon.json`.

The menu bar glyph, `kawa/Images.xcassets/StatusItemIcon.imageset`, is the
same three bars as a template SVG.

`resource/png/logo.png` (used in the README) is exported from the icon:

```bash
"$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool" \
  kawa/AppIcon.icon --export-image --output-file resource/png/logo.png \
  --platform macOS --rendition Default --width 256 --height 256 --scale 1
```
