#!/bin/sh
# Build the Vanta live ISO on a Debian 13 or Ubuntu 24.04+ computer.
# Run it as: sudo sh build-iso.sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
  echo "Please run this script with: sudo sh build-iso.sh"
  exit 1
fi

if ! command -v lb >/dev/null 2>&1; then
  echo "live-build is not installed. Run these two commands first:"
  echo "  sudo apt update"
  echo "  sudo apt install -y live-build librsvg2-bin fonts-dejavu-core python3"
  exit 1
fi

if ! command -v debootstrap >/dev/null 2>&1; then
  echo "debootstrap is not installed. Run: sudo apt install -y debootstrap"
  exit 1
fi

cd "$(dirname "$0")"
sh tools/fix-modes.sh
python3 tools/make-presets.py
sh tools/render-assets.sh

cd vanta
echo "Starting the Vanta ISO build. This takes about 20 to 60 minutes."
echo "Needs internet and about 12 GB of free disk space."
lb build

echo "Done. The ISO should be: $(pwd)/live-image-amd64.hybrid.iso"
ls -lh live-image-amd64.hybrid.iso
