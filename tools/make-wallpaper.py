#!/usr/bin/env python3
"""Makes the Vanta default wallpaper PNG (1920x1080) without rsvg-convert.

Run:  python3 tools/make-wallpaper.py
Needs: pip install pillow
Normally tools/render-assets.sh is used instead. This script is a fallback.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1920, 1080
VIOLET = (139, 92, 246)
CYAN = (34, 211, 238)
TEXT = (237, 237, 247)
MUTED = (138, 138, 163)

OUT = Path(__file__).resolve().parent.parent / "vanta/config/includes.chroot/usr/share/backgrounds/vanta/vanta-wallpaper.png"


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def main():
    img = Image.new("RGB", (W, H))
    px = img.load()
    for y in range(H):
        for x in range(W):
            t = (x / W + y / H) / 2
            if t < 0.55:
                c = lerp((7, 7, 14), (13, 13, 26), t / 0.55)
            else:
                c = lerp((13, 13, 26), (8, 9, 18), (t - 0.55) / 0.45)
            px[x, y] = c

    glow = Image.new("RGB", (W, H), (0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((330 - 560, 240 - 560, 330 + 560, 240 + 560), fill=(70, 40, 130))
    gd.ellipse((1660 - 600, 880 - 600, 1660 + 600, 880 + 600), fill=(8, 90, 110))
    glow = glow.filter(ImageFilter.GaussianBlur(150))
    img = Image.blend(img, Image.blend(img, glow, 0.55), 0.55)

    d = ImageDraw.Draw(img, "RGBA")
    for x in range(0, W, 96):
        d.line((x, 0, x, H), fill=(255, 255, 255, 9), width=1)
    for y in range(0, H, 96):
        d.line((0, y, W, y), fill=(255, 255, 255, 9), width=1)

    for r, col, alpha, width in ((230, CYAN, 70, 2), (310, VIOLET, 56, 2), (392, CYAN, 26, 1)):
        d.ellipse((1540 - r, 250 - r, 1540 + r, 250 + r), outline=col + (alpha,), width=width)
    d.line((60, 900, 520, 440), fill=VIOLET + (40,), width=2)
    d.line((40, 960, 560, 440), fill=CYAN + (26,), width=2)

    for (x, y, r, col, alpha) in (
        (1480, 420, 4, VIOLET, 180), (1700, 310, 3, VIOLET, 130),
        (1620, 520, 3, CYAN, 180), (430, 210, 3, CYAN, 150),
    ):
        d.ellipse((x - r, y - r, x + r, y + r), fill=col + (alpha,))

    v_points = [(150, 360), (280, 360), (470, 690), (660, 360), (790, 360), (470, 870)]

    mark_glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(mark_glow).polygon(v_points, fill=VIOLET + (150,))
    mark_glow = mark_glow.filter(ImageFilter.GaussianBlur(56))
    img.paste(mark_glow, (0, 0), mark_glow)

    min_x, max_x = 150, 790
    min_y, max_y = 360, 870
    grad = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gp = grad.load()
    for y in range(min_y, max_y + 1):
        for x in range(min_x, max_x + 1):
            t = ((x - min_x) / (max_x - min_x) + (y - min_y) / (max_y - min_y)) / 2
            if t < 0.45:
                c = lerp((196, 181, 253), VIOLET, t / 0.45)
            else:
                c = lerp(VIOLET, CYAN, (t - 0.45) / 0.55)
            gp[x, y] = c + (255,)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(v_points, fill=255)
    img.paste(grad, (0, 0), mask)
    d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(470, 870), (660, 360), (790, 360)], fill=CYAN + (48,))

    def font(size):
        try:
            return ImageFont.load_default(size=size)
        except TypeError:
            return ImageFont.load_default()

    f_big = font(168)
    f_mid = font(27)
    f_small = font(22)
    f_tiny = font(18)

    x = 866
    for ch in "VANTA":
        d.text((x, 610), ch, font=f_big, fill=TEXT + (255,), anchor="ls")
        x += d.textlength(ch, font=f_big) + 34
    d.rounded_rectangle((866, 654, 866 + 128, 660), radius=3, fill=VIOLET + (255,))
    d.rounded_rectangle((1004, 654, 1004 + 64, 660), radius=3, fill=CYAN + (255,))
    x = 866
    for ch in "DARK. FAST. YOURS.":
        d.text((x, 718), ch, font=f_mid, fill=(167, 139, 250, 255), anchor="ls")
        x += d.textlength(ch, font=f_mid) + 9
    x = 112
    for ch in "VANTA LINUX":
        d.text((x, 120), ch, font=f_small, fill=MUTED + (255,), anchor="ls")
        x += d.textlength(ch, font=f_small) + 8
    label = "BUILT ON DEBIAN + KDE PLASMA"
    x = 1808
    for ch in reversed(label):
        d.text((x, 1000), ch, font=f_tiny, fill=MUTED + (255,), anchor="rs")
        x -= d.textlength(ch, font=f_tiny) + 6

    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT, "PNG", optimize=True)
    print("Wrote", OUT)


if __name__ == "__main__":
    main()
