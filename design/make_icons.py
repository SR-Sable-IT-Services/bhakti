"""Generates all app icon files from one drawing. Run from repo root:
    python3 design/make_icons.py
Needs Pillow. Outputs: design/icon-1024.png (store icon), Android legacy +
adaptive icons, iOS AppIcon set, Play feature graphic base.
Replace the drawing with final artwork later; the sizes/wiring stay the same.
"""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SAFFRON = (230, 81, 0, 255)
DEEP = (191, 54, 12, 255)
CREAM = (255, 243, 224, 255)
GOLD = (255, 202, 40, 255)


def lotus(size, with_bg):
    """Draws a lotus with a flame on a size x size canvas (supersampled)."""
    s = size * 4
    img = Image.new("RGBA", (s, s), SAFFRON if with_bg else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, base = s / 2, s * 0.76
    # petals scale for adaptive safe zone (content within central 60%)
    r = s * 0.235

    def petal(angle, length, width, fill):
        pts = []
        for k in range(0, 41):
            u = k / 40
            w = math.sin(u * math.pi) * width / 2
            pts.append((u * length, w))
        for k in range(40, -1, -1):
            u = k / 40
            w = math.sin(u * math.pi) * width / 2
            pts.append((u * length, -w))
        ca, sa = math.cos(angle), math.sin(angle)
        d.polygon([(cx + x * ca - y * sa, base + x * sa + y * ca) for x, y in pts], fill=fill)

    for ang, ln in [(-160, 0.95), (-20, 0.95), (-135, 1.1), (-45, 1.1)]:
        petal(math.radians(ang), r * ln * 1.15, r * 0.62, CREAM)
    petal(math.radians(-90), r * 1.45, r * 0.66, (255, 255, 255, 255))
    # flame
    fx, fy = cx, base - r * 1.6
    fh = r * 0.95
    flame = []
    for k in range(0, 61):
        u = k / 60
        w = math.sin(u * math.pi) ** 0.8 * fh * 0.28 * (1 - u * 0.35)
        flame.append((fx + w, fy - u * fh))
    for k in range(60, -1, -1):
        u = k / 60
        w = math.sin(u * math.pi) ** 0.8 * fh * 0.28 * (1 - u * 0.35)
        flame.append((fx - w, fy - u * fh))
    d.polygon(flame, fill=GOLD)
    return img.resize((size, size), Image.LANCZOS)


def save(img, path):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


def main():
    master = lotus(1024, True)
    save(master, "design/icon-1024.png")
    # Android legacy launcher icons
    for name, px in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        save(master.resize((px, px), Image.LANCZOS),
             f"app/android/app/src/main/res/mipmap-{name}/ic_launcher.png")
    # Android adaptive: foreground drawn in the safe zone, 108dp @ xxxhdpi=432
    fg = lotus(1024, False)
    pad = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    inner = fg.resize((700, 700), Image.LANCZOS)
    pad.paste(inner, (162, 162), inner)
    for name, px in [("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)]:
        save(pad.resize((px, px), Image.LANCZOS),
             f"app/android/app/src/main/res/mipmap-{name}/ic_launcher_foreground.png")
    res = ROOT / "app/android/app/src/main/res"
    (res / "mipmap-anydpi-v26").mkdir(exist_ok=True)
    (res / "mipmap-anydpi-v26/ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '</adaptive-icon>\n')
    (res / "values/colors.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
        '    <color name="ic_launcher_background">#E65100</color>\n</resources>\n')
    # iOS (no alpha allowed on the App Store icon)
    flat = Image.new("RGB", (1024, 1024), SAFFRON[:3])
    flat.paste(master, (0, 0), master)
    ios = ROOT / "app/ios/Runner/Assets.xcassets/AppIcon.appiconset"
    contents = json.loads((ios / "Contents.json").read_text())
    for entry in contents["images"]:
        size = float(entry["size"].split("x")[0])
        scale = int(entry["scale"].rstrip("x"))
        px = round(size * scale)
        flat.resize((px, px), Image.LANCZOS).save(ios / entry["filename"])
    # Play feature graphic 1024x500
    fg_img = Image.new("RGB", (1024, 500), SAFFRON[:3])
    icon = master.resize((380, 380), Image.LANCZOS)
    fg_img.paste(icon, (70, 60), icon)
    save(fg_img, "design/feature-graphic-1024x500.png")
    print("icons written")


main()
