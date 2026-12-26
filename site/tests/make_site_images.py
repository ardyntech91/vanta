#!/usr/bin/env python3
"""Generate the Vanta site OG image and favicons.

Run from the repository root:
    python3 site/tests/make_site_images.py

Needs Pillow (python3-pil) and network access to download the two open-source
Archivo font files from the Google Fonts repository on first use.
"""
from __future__ import annotations

import io
import os
import tempfile
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FONT_URLS = {
    "ArchivoBlack.ttf": "https://github.com/google/fonts/raw/main/ofl/archivoblack/ArchivoBlack-Regular.ttf",
    "Archivo.ttf": "https://github.com/google/fonts/raw/main/ofl/archivo/Archivo%5Bwdth%2Cwght%5D.ttf",
}


def get_font(name: str, size: int) -> ImageFont.FreeTypeFont:
    cache = Path(tempfile.gettempdir()) / name
    if not cache.is_file():
        with urllib.request.urlopen(FONT_URLS[name], timeout=45) as r:
            cache.write_bytes(r.read())
    try:
        return ImageFont.truetype(str(cache), size)
    except Exception:
        return ImageFont.load_default()


def gradient(width: int, height: int) -> Image.Image:
    im = Image.new("RGB", (width, height))
    px = im.load()
    for y in range(height):
        for x in range(width):
            t = x / max(1, width - 1)
            u = y / max(1, height - 1)
            r = int(7 * (1 - t) + 22 * t + 18 * t * (1 - u))
            g = int(7 * (1 - t) + 12 * t + 12 * t * u)
            b = int(13 * (1 - t) + 44 * t + 52 * t)
            px[x, y] = (min(r, 255), min(g, 255), min(b, 255))
    return im


def make_og() -> None:
    w, h = 1200, 630
    im = gradient(w, h)
    d = ImageDraw.Draw(im)
    for rad, col in [(360, (60, 34, 120)), (240, (16, 72, 92)), (160, (92, 50, 160))]:
        ox, oy = (960, 120) if rad > 200 else (900, 510)
        d.ellipse((ox - rad, oy - rad, ox + rad, oy + rad), fill=col)
    d.rounded_rectangle((84, 88, 204, 208), radius=28, fill=(124, 58, 237), outline=(196, 181, 253), width=2)
    d.line((112, 120, 144, 176, 176, 120), fill=(255, 255, 255), width=13, joint="curve")
    d.text((88, 248), "VANTA", font=get_font("ArchivoBlack.ttf", 150), fill=(240, 240, 248))
    for x in range(88, 700):
        t = (x - 88) / 612
        c = (int(196 * (1 - t) + 34 * t), int(181 * (1 - t) + 211 * t), int(253 * (1 - t) + 238 * t))
        d.rectangle((x, 444, x, 449), fill=c)
    d.text((90, 478), "A dark violet-and-cyan Linux desktop", font=get_font("Archivo.ttf", 38), fill=(201, 201, 220))
    d.text((90, 534), "Debian 13  ·  KDE Plasma  ·  Free and open source", font=get_font("Archivo.ttf", 27), fill=(160, 160, 184))
    d.text((952, 540), "v1.0-test", font=get_font("ArchivoBlack.ttf", 28), fill=(103, 232, 249))
    q = im.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
    q.save(ROOT / "assets/og-image.png", optimize=True)


def make_icon(size: int, path: Path) -> None:
    im = gradient(size, size)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, size - 1, size - 1), radius=int(size * 0.22), fill=(17, 14, 38))
    for y in range(int(size * 0.15), int(size * 0.85)):
        t = (y - size * 0.15) / (size * 0.7)
        c = (int(139 * (1 - t) + 34 * t), int(92 * (1 - t) + 211 * t), int(246 * (1 - t) + 238 * t))
        d.line((int(size * 0.18), y, int(size * 0.82), y), fill=c)
    w = max(2, int(size * 0.11))
    d.line((int(size * 0.27), int(size * 0.28), int(size * 0.5), int(size * 0.74), int(size * 0.73), int(size * 0.28)), fill=(17, 14, 38), width=w, joint="curve")
    im.save(path, optimize=True)


def main() -> None:
    make_og()
    make_icon(32, ROOT / "assets/favicon-32x32.png")
    make_icon(180, ROOT / "assets/apple-touch-icon.png")
    im32 = Image.open(ROOT / "assets/favicon-32x32.png")
    im16 = im32.resize((16, 16), Image.LANCZOS)
    im32.save(ROOT / "favicon.ico", sizes=[(16, 16), (32, 32)], format="ICO")
    for name in ["assets/og-image.png", "assets/favicon-32x32.png", "assets/apple-touch-icon.png", "favicon.ico"]:
        print(f"Wrote {name}: {(ROOT / name).stat().st_size} bytes")


if __name__ == "__main__":
    main()
