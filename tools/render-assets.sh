#!/bin/sh
# Renders the Vanta SVG artwork to the PNG files the desktop uses.
# The SVG files are the editable sources. The PNG files are build output.
# Needs rsvg-convert: sudo apt install -y librsvg2-bin fonts-dejavu-core
set -eu

here="$(cd "$(dirname "$0")/.." && pwd)"
bg="$here/vanta/config/includes.chroot/usr/share/backgrounds/vanta"
pix="$here/vanta/config/includes.chroot/usr/share/pixmaps"

if ! command -v rsvg-convert >/dev/null 2>&1; then
  echo "rsvg-convert is missing. Install it with: sudo apt install -y librsvg2-bin"
  exit 1
fi

rsvg-convert -w 1920 -h 1080 "$bg/vanta-wallpaper.svg" -o "$bg/vanta-wallpaper.png"
rsvg-convert -w 512 -h 512 "$pix/vanta-logo.svg" -o "$pix/vanta-logo.png"
echo "Rendered Vanta wallpaper and logo PNG files."
