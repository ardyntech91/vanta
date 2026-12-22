#!/bin/sh
# Downloads the Vanta fonts from the official Google Fonts repository
# (SIL Open Font License 1.1). They are not Debian packages in Debian 13.
# Pinned commits and SHA-256 checks keep the build reproducible.
# Safe to run again: existing files with the right hash are kept.
set -eu

here="$(cd "$(dirname "$0")/.." && pwd)"
fonts="$here/vanta/config/includes.chroot/usr/share/fonts/truetype/vanta"
docs="$here/vanta/config/includes.chroot/usr/share/doc/vanta-fonts"
mkdir -p "$fonts" "$docs"

ARCHIVO_COMMIT=e723d317895c9dd66f7f87012577bab2c0ea6b5d
BARLOW_COMMIT=89f5431ff0db41bd2fe3f7ba21a723a01622428b
RAW=https://raw.githubusercontent.com/google/fonts

get_font() {
  url="$1"
  dest="$2"
  want="$3"
  if [ -s "$dest" ] && [ "$(sha256sum "$dest" | awk '{print $1}')" = "$want" ]; then
    return 0
  fi
  curl -fsSL --retry 3 "$url" -o "$dest.tmp"
  echo "$want  $dest.tmp" | sha256sum -c - >/dev/null
  mv "$dest.tmp" "$dest"
}

get_license() {
  curl -fsSL --retry 3 "$1" -o "$2.tmp"
  grep -q 'SIL OPEN FONT LICENSE' "$2.tmp"
  mv "$2.tmp" "$2"
}

get_font "$RAW/$ARCHIVO_COMMIT/ofl/archivoblack/ArchivoBlack-Regular.ttf" \
  "$fonts/ArchivoBlack-Regular.ttf" \
  dd9a89a019b4849f66ab75455fe7bdf931311042cbb0f0f97acc061539703180
get_font "$RAW/$BARLOW_COMMIT/ofl/barlowcondensed/BarlowCondensed-SemiBold.ttf" \
  "$fonts/BarlowCondensed-SemiBold.ttf" \
  7b619d14bc2327509a9ef32b0890f709626f7ecc9ff61191c2a4314c5499d2d9
get_font "$RAW/$BARLOW_COMMIT/ofl/barlowcondensed/BarlowCondensed-Medium.ttf" \
  "$fonts/BarlowCondensed-Medium.ttf" \
  262bd143292ce479ee0cd09a42b47ab173fca8e9c6eb5ed0b5c8a845bc371d17

get_license "$RAW/$ARCHIVO_COMMIT/ofl/archivoblack/OFL.txt" \
  "$docs/OFL-ArchivoBlack.txt"
get_license "$RAW/$BARLOW_COMMIT/ofl/barlowcondensed/OFL.txt" \
  "$docs/OFL-BarlowCondensed.txt"

echo "Vanta fonts are ready (Archivo Black, Barlow Condensed)."
