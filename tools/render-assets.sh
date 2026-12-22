#!/bin/sh
# Renders the Vanta SVG artwork to the PNG files the desktop, installer,
# login screen, boot splash, startup splash, lock screen and boot menu use.
# The SVG files are the editable sources. The PNG and GRUB font files are
# build output.
# Needs rsvg-convert and grub-mkfont: sudo apt install -y librsvg2-bin fonts-dejavu-core grub-common
set -eu

here="$(cd "$(dirname "$0")/.." && pwd)"
chroot="$here/vanta/config/includes.chroot"
bg="$chroot/usr/share/backgrounds/vanta"
pix="$chroot/usr/share/pixmaps"
cal="$chroot/etc/calamares/branding/vanta"

if ! command -v rsvg-convert >/dev/null 2>&1; then
  echo "rsvg-convert is missing. Install it with: sudo apt install -y rsvg-convert librsvg2-bin"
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

# Vanta login screen (SDDM): background picture and logo.
sddm="$chroot/usr/share/sddm/themes/vanta"
if [ -d "$sddm" ]; then
  rsvg-convert -w 1920 -h 1080 "$bg/vanta-login.svg" -o "$sddm/bg.png"
  rsvg-convert -w 256 -h 256 "$pix/vanta-logo.svg" -o "$sddm/logo.png"
fi

# Vanta boot splash (Plymouth): background, logo and progress bar parts.
ply="$chroot/usr/share/plymouth/themes/vanta"
if [ -d "$ply" ]; then
  rsvg-convert -w 1920 -h 1080 "$bg/vanta-boot-bg.svg" -o "$ply/bg.png"
  rsvg-convert -w 512 -h 512 "$pix/vanta-logo.svg" -o "$ply/logo.png"
  for name in bar-track bar-fill bar-dot; do
    rsvg-convert "$ply/$name.svg" -o "$ply/$name.png"
  done
fi

# Vanta startup splash (inside the Vanta Dark global theme).
splash="$chroot/usr/share/plasma/look-and-feel/org.vanta.dark.desktop/contents/splash/images"
mkdir -p "$splash"
rsvg-convert -w 1920 -h 1080 "$bg/vanta-boot-bg.svg" -o "$splash/bg.png"
rsvg-convert -w 256 -h 256 "$pix/vanta-logo.svg" -o "$splash/vanta-logo.png"

# Vanta lock screen: logo shown above the clock.
lock="$chroot/usr/share/vanta/lockscreen"
mkdir -p "$lock"
rsvg-convert -w 128 -h 128 "$pix/vanta-logo.svg" -o "$lock/vanta-logo.png"

# Vanta boot menu: GRUB theme (live ISO and installed system) and the
# ISOLINUX background for the BIOS live menu.
menu_svg="$bg/vanta-boot-menu.svg"
if [ -f "$menu_svg" ]; then
  if ! command -v grub-mkfont >/dev/null 2>&1; then
    echo "grub-mkfont is missing. Install it with: sudo apt install -y grub-common"
    exit 1
  fi
  grub_src="$here/vanta/config/bootloaders/grub-pc/live-theme/theme.txt"
  grub_theme="$chroot/usr/share/vanta/grub-theme"
  live_grub="$here/vanta/config/includes.binary/boot/grub/live-theme"
  bootloaders="$here/vanta/config/bootloaders"
  mkdir -p "$grub_theme" "$live_grub" "$bootloaders/grub-pc" "$bootloaders/isolinux"

  rsvg-convert -w 1920 -h 1080 "$menu_svg" -o "$grub_theme/vanta-bg.png"
  rsvg-convert -w 1920 -h 1080 "$menu_svg" -o "$live_grub/vanta-bg.png"
  rsvg-convert -w 1920 -h 1080 "$menu_svg" -o "$bootloaders/grub-pc/splash.png"
  rsvg-convert -w 1024 -h 768 "$menu_svg" -o "$bootloaders/isolinux/splash.png"
  mkdir -p "$live_grub"
  cp -f "$grub_src" "$grub_theme/theme.txt"
  cp -f "$grub_src" "$live_grub/theme.txt"

  # Violet highlight bar behind the selected menu entry (GRUB 9-slice style).
  select_svg="$grub_theme/select.svg"
  printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12"><rect width="12" height="12" fill="#8B5CF6" fill-opacity="0.72"/></svg>' > "$select_svg"
  for part in c n s e w nw ne sw se; do
    rsvg-convert -w 12 -h 12 "$select_svg" -o "$grub_theme/select_$part.png"
  done
  rm -f "$select_svg"
  cp -f "$grub_theme"/select_*.png "$live_grub/"

  fontdir="$chroot/usr/share/fonts/truetype/vanta"
  grub-mkfont -s 44 -n "Vanta Display 44" -o "$grub_theme/vanta-display.pf2" \
    "$fontdir/ArchivoBlack-Regular.ttf"
  grub-mkfont -s 28 -n "Vanta Menu 28" -o "$grub_theme/vanta-menu.pf2" \
    "$fontdir/BarlowCondensed-SemiBold.ttf"
  grub-mkfont -s 18 -n "Vanta Small 18" -o "$grub_theme/vanta-small.pf2" \
    "$fontdir/BarlowCondensed-Medium.ttf"
  cp -f "$grub_theme"/*.pf2 "$live_grub/"
  cp -f "$grub_theme"/select_*.png "$live_grub/"
fi

echo "Rendered Vanta wallpaper, logo, login, boot splash, startup splash, lock screen, installer and boot menu files."
