"""Buat ikon Android dan lockup dari assets/branding/*/mark.png.

    python tools/make_branding.py

Perlu Pillow. Jalankan ulang setiap kali mark berubah.
"""

import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
BRAND = os.path.join(ROOT, "assets", "branding")
FONT = os.path.join(ROOT, "assets", "fonts", "SpaceGrotesk-Bold.ttf")

DENSITY = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
# (qualifier resource, tema mark, latar tile legacy)
THEMES = (("mipmap", "light-theme", (243, 235, 224, 255)),
          ("mipmap-night", "dark-theme", (17, 46, 35, 255)))
TEXT = {"light-theme": (18, 41, 31, 255), "dark-theme": (243, 235, 224, 255)}


def mark(theme):
    return Image.open(os.path.join(BRAND, theme, "mark.png")).convert("RGBA")


def fit(image, height):
    width = round(image.width * height / image.height)
    return image.resize((width, round(height)), Image.LANCZOS)


def centered(image, size, height, background=(0, 0, 0, 0)):
    canvas = Image.new("RGBA", (size, size), background)
    small = fit(image, height)
    # Lebar disamakan paritasnya dengan kanvas supaya margin kiri = kanan.
    if (size - small.width) % 2:
        small = small.resize((small.width - 1, small.height), Image.LANCZOS)
    if (size - small.height) % 2:
        small = small.resize((small.width, small.height - 1), Image.LANCZOS)
    canvas.alpha_composite(small, ((size - small.width) // 2,
                                   (size - small.height) // 2))
    return canvas


def silhouette(image):
    white = Image.new("RGBA", image.size, (255, 255, 255, 0))
    white.putalpha(image.getchannel("A"))
    return white


def rounded(image):
    mask = Image.new("L", (image.width * 4, image.height * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, mask.width - 1, mask.height - 1), radius=mask.width * 0.22,
        fill=255)
    image.putalpha(mask.resize(image.size, Image.LANCZOS))
    return image


def save(image, *parts):
    path = os.path.join(*parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image.save(path)


def lockup(theme):
    symbol = fit(mark(theme), 360)
    font = ImageFont.truetype(FONT, 250)
    left, top, right, bottom = font.getbbox("DoMark")
    gap, pad = 90, 40
    canvas = Image.new(
        "RGBA", (pad * 2 + symbol.width + gap + right - left, 360 + pad * 2),
        (0, 0, 0, 0))
    canvas.alpha_composite(symbol, (pad, pad))
    ImageDraw.Draw(canvas).text(
        (pad + symbol.width + gap - left,
         (canvas.height - (bottom - top)) // 2 - top),
        "DoMark", font=font, fill=TEXT[theme])
    save(canvas, BRAND, theme, "lockup.png")


def main():
    for qualifier, theme, tile in THEMES:
        source = mark(theme)
        for name, scale in DENSITY.items():
            folder = "%s-%s" % (qualifier, name)
            legacy = round(48 * scale)
            grid = round(108 * scale)
            save(rounded(centered(source, legacy, legacy * 0.62, tile)),
                 RES, folder, "ic_launcher.png")
            foreground = centered(source, grid, grid * 56 / 108)
            save(foreground, RES, folder, "ic_launcher_foreground.png")
            save(silhouette(foreground),
                 RES, folder, "ic_launcher_monochrome.png")
    for name, scale in DENSITY.items():
        size = round(24 * scale)
        save(silhouette(centered(mark("light-theme"), size, size * 20 / 24)),
             RES, "drawable-%s" % name, "ic_notification_domark.png")
    for theme in TEXT:
        lockup(theme)


if __name__ == "__main__":
    main()
