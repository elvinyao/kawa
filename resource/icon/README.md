# Icons

`make_icon.py` renders the app icon and the menu bar glyph: three flowing
strokes that read as 川 ("kawa", river) and as running water.

```bash
python3 -m venv .venv && .venv/bin/pip install pillow
.venv/bin/python make_icon.py /tmp/kawa-icons
```

Copy `icon*.png` into `kawa/Images.xcassets/AppIcon.appiconset` and
`Active*.png` into `kawa/Images.xcassets/StatusItemIcon.imageset`.
