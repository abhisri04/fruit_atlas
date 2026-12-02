"""Draws the TriJar app icon and writes every size the platforms need.

A white jar with a golden lid on TriJar teal, filled with colourful dots
(the things you've tried) and a small sparkle.

  python tools/build_icon.py           # writes all icons
  python tools/build_icon.py --preview # writes only docs/store/icon-preview.png

Outputs: Android legacy + adaptive mipmaps, iOS AppIcon set, web icons and
favicon, and docs/store/icon-512.png for the Play Store listing.
"""

import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
TEAL_TOP = (20, 148, 138)
TEAL_BOTTOM = (11, 94, 88)
WHITE = (255, 255, 255)
GOLD = (242, 179, 92)
GOLD_DARK = (214, 146, 58)
DOTS = [(232, 93, 117), (242, 179, 92), (36, 152, 209), (139, 92, 246), (62, 142, 79)]
S = 2048  # draw big, then scale down


def background(size, rounded):
    grad = Image.new("RGB", (1, 256))
    for y in range(256):
        t = y / 255
        grad.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(TEAL_TOP, TEAL_BOTTOM)))
    bg = grad.resize((size, size)).convert("RGBA")
    if rounded:
        mask = Image.new("L", (size, size), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), radius=int(size * .22), fill=255)
        bg.putalpha(mask)
    return bg


def jar(scale=1.0):
    """The jar on a transparent square of side S. [scale] shrinks it toward
    the centre (adaptive icons keep the art in the middle 66%)."""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def box(x0, y0, x1, y1):
        c = S / 2
        return [c + (v * S - c) * scale for v in (x0, y0, x1, y1)]

    r = lambda v: v * S * scale  # noqa: E731

    # Soft shadow under the jar.
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(box(.27, .36, .73, .84), radius=r(.1), fill=(0, 0, 0, 70))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(S * .02 * scale)), (0, int(S * .012)))

    # Body and neck.
    d.rounded_rectangle(box(.27, .35, .73, .82), radius=r(.1), fill=WHITE)
    d.rounded_rectangle(box(.32, .29, .68, .38), radius=r(.03), fill=WHITE)
    # Things you've tried, settled in the jar.
    dots = [(.37, .70, .062, 0), (.50, .72, .066, 1), (.63, .70, .060, 2),
            (.43, .59, .055, 3), (.57, .60, .058, 4), (.50, .49, .05, 0)]
    for x, y, rad, i in dots:
        d.ellipse(box(x - rad, y - rad, x + rad, y + rad), fill=DOTS[i])
    # A glint on the glass.
    d.rounded_rectangle(box(.31, .42, .335, .62), radius=r(.012), fill=(225, 240, 238))
    # Lid.
    d.rounded_rectangle(box(.29, .2, .71, .3), radius=r(.035), fill=GOLD)
    d.rectangle(box(.29, .27, .71, .3), fill=GOLD_DARK)
    d.rounded_rectangle(box(.29, .2, .71, .29), radius=r(.035), fill=GOLD)
    # Sparkle, top right.
    cx, cy, k = .79, .2, .075
    pts = [(cx, cy - k), (cx + k * .28, cy - k * .28), (cx + k, cy), (cx + k * .28, cy + k * .28),
           (cx, cy + k), (cx - k * .28, cy + k * .28), (cx - k, cy), (cx - k * .28, cy - k * .28)]
    c = S / 2
    d.polygon([(c + (x * S - c) * scale, c + (y * S - c) * scale) for x, y in pts], fill=GOLD)
    return img


def compose(size, rounded=True, scale=1.0, transparent_bg=False):
    art = jar(scale)
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0)) if transparent_bg else background(S, rounded)
    base.alpha_composite(art)
    if rounded and not transparent_bg:
        # Keep the rounded corners after the art.
        mask = background(S, True).getchannel("A")
        base.putalpha(mask)
    return base.resize((size, size), Image.LANCZOS)


def save(img, rel, rgb=False):
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    (img.convert("RGB") if rgb else img).save(path)
    print("wrote", rel)


def main():
    if "--preview" in sys.argv:
        save(compose(512, rounded=True), "docs/store/icon-preview.png")
        return
    # Play Store: full square, Google applies the mask.
    save(compose(512, rounded=False), "docs/store/icon-512.png", rgb=True)
    # Android legacy launcher icons (pre-Android 8): rounded square.
    for folder, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        save(compose(px, rounded=True), f"android/app/src/main/res/mipmap-{folder}/ic_launcher.png")
    # Android adaptive icon: art on a transparent foreground, kept in the safe zone.
    for folder, px in {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}.items():
        save(compose(px, transparent_bg=True, scale=.62), f"android/app/src/main/res/mipmap-{folder}/ic_launcher_foreground.png")
    save(background(432, False), "android/app/src/main/res/drawable/ic_launcher_background.png")
    adaptive = ('<?xml version="1.0" encoding="utf-8"?>\n'
                '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                '    <background android:drawable="@drawable/ic_launcher_background"/>\n'
                '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
                '</adaptive-icon>\n')
    out = ROOT / "android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(adaptive, encoding="utf-8", newline="\n")
    print("wrote android adaptive icon xml")
    # iOS: full squares with no transparency; iOS rounds them itself.
    iconset = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    for image in json.loads((iconset / "Contents.json").read_text(encoding="utf-8"))["images"]:
        px = round(float(image["size"].split("x")[0]) * int(image["scale"][0]))
        save(compose(px, rounded=False), f"ios/Runner/Assets.xcassets/AppIcon.appiconset/{image['filename']}", rgb=True)
    # Web.
    save(compose(192, rounded=True), "web/icons/Icon-192.png")
    save(compose(512, rounded=True), "web/icons/Icon-512.png")
    save(compose(192, rounded=False, scale=.8), "web/icons/Icon-maskable-192.png", rgb=True)
    save(compose(512, rounded=False, scale=.8), "web/icons/Icon-maskable-512.png", rgb=True)
    save(compose(64, rounded=True), "web/favicon.png")


if __name__ == "__main__":
    main()
