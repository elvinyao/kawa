"""Renders Kawa's app icon and menu bar glyph.

The motif is 川 ("kawa", river): three flowing strokes that read as both the
character and running water."""
import math, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

SS = 4  # supersampling

def lerp(a, b, t): return a + (b - a) * t

def bezier(p0, p1, p2, p3, n=200):
    pts = []
    for i in range(n + 1):
        t = i / n
        mt = 1 - t
        x = mt**3*p0[0] + 3*mt*mt*t*p1[0] + 3*mt*t*t*p2[0] + t**3*p3[0]
        y = mt**3*p0[1] + 3*mt*mt*t*p1[1] + 3*mt*t*t*p2[1] + t**3*p3[1]
        pts.append((x, y))
    return pts

def stroke(draw, pts, w0, w1, fill):
    """Round-capped stroke whose width goes from w0 to w1."""
    n = len(pts) - 1
    for i, (x, y) in enumerate(pts):
        r = lerp(w0, w1, i / n) / 2
        draw.ellipse((x - r, y - r, x + r, y + r), fill=fill)

# Strokes in unit coordinates (0…1 across the glyph box): left, middle, right.
# Each gently sways like water; the left one leans like the ノ of 川.
STROKES = [
    # (p0, p1, p2, p3, width at top, width at bottom)
    ((0.25, 0.10), (0.22, 0.38), (0.30, 0.62), (0.14, 0.92), 0.150, 0.120),
    ((0.50, 0.22), (0.47, 0.42), (0.55, 0.58), (0.50, 0.80), 0.140, 0.125),
    ((0.77, 0.06), (0.74, 0.36), (0.82, 0.64), (0.78, 0.95), 0.150, 0.135),
]

def glyph(size, box, fill, scale_w=1.0):
    """Draws the strokes into an RGBA image of `size` px, inside `box` (x, y, w, h)."""
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bx, by, bw, bh = box
    for p0, p1, p2, p3, w0, w1 in STROKES:
        pts = bezier(*[(bx + x * bw, by + y * bh) for x, y in (p0, p1, p2, p3)])
        stroke(d, pts, w0 * bw * scale_w, w1 * bw * scale_w, fill)
    return im

def superellipse_mask(size, rect, n=5.0):
    x0, y0, w, h = rect
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    a, b = w / 2, h / 2
    cx, cy = x0 + a, y0 + b
    pts = []
    for i in range(2000):
        t = 2 * math.pi * i / 2000
        c, s = math.cos(t), math.sin(t)
        x = cx + a * math.copysign(abs(c) ** (2 / n), c)
        y = cy + b * math.copysign(abs(s) ** (2 / n), s)
        pts.append((x, y))
    d.polygon(pts, fill=255)
    return m

def gradient(size, top, bottom, angle_deg=0):
    """Vertical-ish linear gradient (angle tilts it)."""
    g = Image.new("RGB", (size, size))
    px = g.load()
    ang = math.radians(angle_deg)
    dx, dy = math.sin(ang), math.cos(ang)
    for y in range(size):
        for x in range(0, size):
            t = ((x - size / 2) * dx + (y - size / 2) * dy) / size + 0.5
            t = min(max(t, 0), 1)
            px[x, y] = tuple(int(lerp(top[i], bottom[i], t)) for i in range(3))
    return g

def app_icon():
    S = 1024 * SS
    body = (100 * SS, 100 * SS, 824 * SS, 824 * SS)  # macOS icon grid
    mask = superellipse_mask(S, body)

    # Background: water, light teal at the top to deep blue at the bottom.
    small = gradient(256, (94, 214, 214), (24, 92, 214), angle_deg=-18).resize((S, S), Image.BICUBIC)
    icon = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    icon.paste(small, (0, 0), mask)

    # Soft light from above.
    hl = Image.new("L", (S, S), 0)
    ImageDraw.Draw(hl).ellipse((-300 * SS, -900 * SS, 1324 * SS, 420 * SS), fill=34)
    hl = hl.filter(ImageFilter.GaussianBlur(160 * SS))
    hl = ImageChops.multiply(hl, mask)
    icon = Image.alpha_composite(icon, Image.merge("RGBA", (Image.new("L", (S, S), 255),) * 3 + (hl,)))

    # Strokes, with a faint shadow to lift them off the water.
    box = (306 * SS, 262 * SS, 424 * SS, 500 * SS)
    shadow = glyph(S, (box[0], box[1] + 14 * SS, box[2], box[3]), (8, 40, 110, 90))
    shadow = shadow.filter(ImageFilter.GaussianBlur(16 * SS))
    icon = Image.alpha_composite(icon, Image.composite(shadow, Image.new("RGBA", (S, S)), mask))
    icon = Image.alpha_composite(icon, glyph(S, box, (255, 255, 255, 255)))

    # Hairline edge for definition on light backgrounds.
    edge = ImageChops.subtract(mask, mask.filter(ImageFilter.MinFilter(2 * SS + 1)))
    icon = Image.alpha_composite(icon, Image.merge("RGBA", (Image.new("L", (S, S), 0),) * 3 + (edge.point(lambda v: v * 0.12),)))

    # Drop shadow as in Apple's macOS icon template.
    sh = mask.point(lambda v: v * 0.28).filter(ImageFilter.GaussianBlur(14 * SS))
    shadow_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    shadow_layer.paste(Image.new("RGBA", (S, S), (0, 0, 0, 255)), (0, 10 * SS), sh)
    out = Image.alpha_composite(shadow_layer, icon)
    return out.resize((1024, 1024), Image.LANCZOS)

def status_glyph(px):
    """Template image: black strokes on transparent, `px` square."""
    S = px * 16
    # Slightly heavier strokes so they hold up at menu bar size.
    im = glyph(S, (S * 0.14, S * 0.08, S * 0.72, S * 0.84), (0, 0, 0, 255), scale_w=1.12)
    return im.resize((px, px), Image.LANCZOS)

if __name__ == "__main__":
    out = sys.argv[1]
    master = app_icon()
    master.save(f"{out}/master.png")
    for pt in (16, 32, 128, 256, 512):
        for scale, suffix in ((1, ""), (2, "@x2")):
            master.resize((pt * scale, pt * scale), Image.LANCZOS).save(f"{out}/icon{pt}{suffix}.png")
    status_glyph(18).save(f"{out}/Active.png")
    status_glyph(36).save(f"{out}/Active@2x.png")
