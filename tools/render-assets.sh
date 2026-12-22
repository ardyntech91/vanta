#!/bin/sh
# Renders the Vanta SVG artwork to the PNG files the desktop and installer use.
# The SVG files are the editable sources. The PNG files are build output.
# Needs rsvg-convert: sudo apt install -y librsvg2-bin fonts-dejavu-core
set -eu

here="$(cd "$(dirname "$0")/.." && pwd)"
chroot="$here/vanta/config/includes.chroot"
bg="$chroot/usr/share/backgrounds/vanta"
pix="$chroot/usr/share/pixmaps"
cal="$chroot/etc/calamares/branding/vanta"

if ! command -v rsvg-convert >/dev/null 2>&1; then
  echo "rsvg-convert is missing. Install it with: sudo apt install -y librsvg2-bin"
  exit 1
fi

for svg in "$bg"/vanta-*.svg; do
  png="${svg%.svg}.png"
  rsvg-convert -w 1920 -h 1080 "$svg" -o "$png"
done

rsvg-convert -w 512 -h 512 "$pix/vanta-logo.svg" -o "$pix/vanta-logo.png"

# Preview picture for System Settings -> Global Theme.
laf="$chroot/usr/share/plasma/look-and-feel/org.vanta.dark.desktop/contents/previews"
if [ -d "$laf" ]; then
  rsvg-convert -w 512 -h 288 "$bg/vanta-wallpaper.svg" -o "$laf/preview.png"
fi

if [ -d "$cal" ]; then
  rsvg-convert -w 512 -h 512 "$pix/vanta-logo.svg" -o "$cal/vanta-logo.png"
  if [ -f "$cal/vanta-welcome.svg" ]; then
    rsvg-convert -w 800 -h 450 "$cal/vanta-welcome.svg" -o "$cal/vanta-welcome.png"
  fi
fi

echo "Rendered Vanta wallpaper, logo and installer PNG files."
