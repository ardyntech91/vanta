#!/usr/bin/env python3
"""Makes the extra Vanta preset wallpaper SVG files.

The default wallpaper (vanta-wallpaper.svg) is kept by hand as the editable
source. This script writes the other presets from the same design, with a
different palette each time. tools/render-assets.sh turns them into PNG.

Run:  python3 tools/make-presets.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BG_DIR = ROOT / "vanta/config/includes.chroot/usr/share/backgrounds/vanta"

TEMPLATE = """<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="{bg1}"/>
      <stop offset="0.55" stop-color="{bg2}"/>
      <stop offset="1" stop-color="{bg3}"/>
    </linearGradient>
    <radialGradient id="glowA" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="{glowA}" stop-opacity="{glowA_op}"/>
      <stop offset="0.55" stop-color="{glowA}" stop-opacity="0.14"/>
      <stop offset="1" stop-color="{glowA}" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="glowB" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="{glowB}" stop-opacity="{glowB_op}"/>
      <stop offset="0.55" stop-color="{glowB}" stop-opacity="0.10"/>
      <stop offset="1" stop-color="{glowB}" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="vMark" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="{mark1}"/>
      <stop offset="0.45" stop-color="{mark2}"/>
      <stop offset="1" stop-color="{mark3}"/>
    </linearGradient>
    <pattern id="grid" width="96" height="96" patternUnits="userSpaceOnUse">
      <path d="M 96 0 L 0 0 0 96" fill="none" stroke="{grid}" stroke-opacity="{grid_op}" stroke-width="1"/>
    </pattern>
    <filter id="soft" x="-50%" y="-50%" width="200%" height="200%">
      <feGaussianBlur stdDeviation="32"/>
    </filter>
  </defs>

  <rect width="1920" height="1080" fill="url(#bg)"/>
  <rect width="1920" height="1080" fill="url(#grid)"/>
  <circle cx="330" cy="240" r="560" fill="url(#glowA)" filter="url(#soft)"/>
  <circle cx="1660" cy="880" r="600" fill="url(#glowB)" filter="url(#soft)"/>

  <g fill="none">
    <circle cx="1540" cy="250" r="230" stroke="{accentB}" stroke-opacity="0.28" stroke-width="2"/>
    <circle cx="1540" cy="250" r="310" stroke="{accentA}" stroke-opacity="0.22" stroke-width="2" stroke-dasharray="4 18"/>
    <circle cx="1540" cy="250" r="392" stroke="{accentB}" stroke-opacity="0.10" stroke-width="1"/>
    <path d="M 60 900 L 520 440" stroke="{accentA}" stroke-opacity="0.16" stroke-width="2"/>
    <path d="M 40 960 L 560 440" stroke="{accentB}" stroke-opacity="0.10" stroke-width="2"/>
  </g>

  <g fill="{accentA}">
    <circle cx="1480" cy="420" r="4" fill-opacity="0.7"/>
    <circle cx="1700" cy="310" r="3" fill-opacity="0.5"/>
    <circle cx="1620" cy="520" r="2.5" fill="{accentB}" fill-opacity="0.7"/>
    <circle cx="430" cy="210" r="3" fill="{accentB}" fill-opacity="0.6"/>
  </g>

  <g>
    <polygon points="150,370 280,370 470,700 660,370 790,370 470,880" fill="{accentA}" opacity="0.35" filter="url(#soft)"/>
    <polygon points="150,360 280,360 470,690 660,360 790,360 470,870" fill="url(#vMark)"/>
    <polygon points="470,870 660,360 790,360 470,870" fill="{accentB}" opacity="0.22"/>
  </g>

  <text x="860" y="610" font-family="DejaVu Sans, Noto Sans, Liberation Sans, sans-serif" font-size="168" font-weight="700" letter-spacing="34" fill="{text}">VANTA</text>
  <rect x="866" y="654" width="128" height="6" rx="3" fill="{accentA}"/>
  <rect x="1004" y="654" width="64" height="6" rx="3" fill="{accentB}"/>
  <text x="866" y="718" font-family="DejaVu Sans, Noto Sans, Liberation Sans, sans-serif" font-size="27" font-weight="400" letter-spacing="9" fill="{subtitle}">{tagline}</text>
  <text x="112" y="120" font-family="DejaVu Sans, Noto Sans, Liberation Sans, sans-serif" font-size="22" letter-spacing="8" fill="{muted}">VANTA LINUX</text>
  <text x="1808" y="1000" text-anchor="end" font-family="DejaVu Sans, Noto Sans, Liberation Sans, sans-serif" font-size="18" letter-spacing="6" fill="{muted}">BUILT ON DEBIAN + KDE PLASMA</text>
</svg>
"""

PRESETS = {
    "vanta-cyber": dict(
        bg1="#02050A", bg2="#04101A", bg3="#02070C",
        glowA="#06B6D4", glowA_op="0.50", glowB="#22D3EE", glowB_op="0.40",
        accentA="#22D3EE", accentB="#67E8F9",
        mark1="#A5F3FC", mark2="#06B6D4", mark3="#F0FDFA",
        text="#E6F7FB", subtitle="#67E8F9", muted="#7C9AA6",
        grid="#FFFFFF", grid_op="0.035", tagline="CLEAN. SHARP. FAST.",
    ),
    "vanta-amethyst": dict(
        bg1="#12061D", bg2="#1B0B2E", bg3="#0C0414",
        glowA="#9333EA", glowA_op="0.58", glowB="#D946EF", glowB_op="0.32",
        accentA="#C084FC", accentB="#F0ABFC",
        mark1="#F5D0FE", mark2="#9333EA", mark3="#F0ABFC",
        text="#F3EAFF", subtitle="#D8B4FE", muted="#9B8AB8",
        grid="#FFFFFF", grid_op="0.035", tagline="DEEP. BOLD. YOURS.",
    ),
    "vanta-light": dict(
        bg1="#FFFFFF", bg2="#EEF0FF", bg3="#E6F7FB",
        glowA="#8B5CF6", glowA_op="0.30", glowB="#22D3EE", glowB_op="0.30",
        accentA="#7C3AED", accentB="#06B6D4",
        mark1="#8B5CF6", mark2="#7C3AED", mark3="#06B6D4",
        text="#1C1C2E", subtitle="#6D28D9", muted="#5B5B78",
        grid="#1C1C2E", grid_op="0.05", tagline="BRIGHT. CLEAN. YOURS.",
    ),
}


def main():
    BG_DIR.mkdir(parents=True, exist_ok=True)
    for name, values in PRESETS.items():
        out = BG_DIR / (name + ".svg")
        out.write_text(TEMPLATE.format(**values), encoding="utf-8")
        print("Wrote", out)


if __name__ == "__main__":
    main()
