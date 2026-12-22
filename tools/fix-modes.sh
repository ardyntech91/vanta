#!/bin/sh
# Makes scripts and build hooks executable.
# Git stores files as non-executable when the GitHub API is used, so run this
# before a build. Safe to run again.
set -eu

here="$(cd "$(dirname "$0")/.." && pwd)"

chmod +x "$here/vanta/auto/config" 2>/dev/null || true
find "$here/vanta/config/includes.chroot/usr/local/bin" -type f -exec chmod +x {} + 2>/dev/null || true
find "$here/vanta/config/hooks" -type f -name '*.hook.chroot' -exec chmod +x {} + 2>/dev/null || true
chmod +x "$here/build-iso.sh" "$here/tools/render-assets.sh" "$here/tools/fetch-fonts.sh" "$here/tools/fix-modes.sh" "$here/tools/boot-test.sh" "$here/tools/install-test.sh" 2>/dev/null || true
echo "File permissions are ready for the build."
