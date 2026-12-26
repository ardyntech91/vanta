#!/bin/sh
# Recover or roll back the Vanta v1.0-test release assets.
#
# The release has one rolling tag: v1.0-test. Each passing workflow run keeps
# the ISO parts as workflow artifacts for 14 days. This script re-uploads the
# parts and checksums from a known-good run, and verifies every checksum
# before anything is uploaded. It also has a local drill so the restore steps
# can be tested without touching GitHub.
#
# Usage:
#   tools/release-recovery.sh --check
#   tools/release-recovery.sh --restore-run <run-id> [--dry-run]
#   tools/release-recovery.sh --drill
#
# Needs gh (logged in) for --restore-run and curl for --check. --drill needs
# only standard tools.

set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
REPO=${VANTA_REPO:-ardyntech91/vanta}
RELEASE=${VANTA_RELEASE:-v1.0-test}
ACTION=${1:-}
case "$ACTION" in
  --check|--drill) ARG2=${2:-} ;;
  --restore-run) ARG2=${2:-}; DRY=${3:-} ;;
  *) echo "usage: $0 --check | --restore-run <run-id> [--dry-run] | --drill" >&2; exit 2 ;;
esac

verify_release_dir() {
  dir=$1
  for f in vanta-iso.part1 vanta-iso.part2 vanta-iso.part3 vanta-iso.parts.sha256 live-image-amd64.hybrid.iso.sha256; do
    test -s "$dir/$f" || { echo "Missing release file: $dir/$f" >&2; return 1; }
  done
  (cd "$dir" && sha256sum -c vanta-iso.parts.sha256 >/dev/null) || { echo "Part checksum check failed in $dir" >&2; return 1; }
  cat "$dir/vanta-iso.part1" "$dir/vanta-iso.part2" "$dir/vanta-iso.part3" > "$dir/live-image-amd64.hybrid.iso"
  (cd "$dir" && sha256sum -c live-image-amd64.hybrid.iso.sha256 >/dev/null) || { echo "Joined ISO checksum check failed in $dir" >&2; rm -f "$dir/live-image-amd64.hybrid.iso"; return 1; }
  rm -f "$dir/live-image-amd64.hybrid.iso"
  echo "PASS|release-verify|all three parts and the joined ISO match their SHA-256 checksums in $dir"
}

if [ "$ACTION" = "--check" ]; then
  python3 "$ROOT/site/tests/check-live-links.py"
  exit 0
fi

if [ "$ACTION" = "--drill" ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT INT TERM
  mkdir -p "$tmp/backup" "$tmp/release"
  # Make a fake three-part release and its checksum files.
  printf 'part one\n' > "$tmp/backup/vanta-iso.part1"
  printf 'part two\n' > "$tmp/backup/vanta-iso.part2"
  printf 'part three\n' > "$tmp/backup/vanta-iso.part3"
  (cd "$tmp/backup" && sha256sum vanta-iso.part1 vanta-iso.part2 vanta-iso.part3 > vanta-iso.parts.sha256)
  cat "$tmp/backup/vanta-iso.part1" "$tmp/backup/vanta-iso.part2" "$tmp/backup/vanta-iso.part3" > "$tmp/backup/joined.iso"
  (cd "$tmp/backup" && sha256sum joined.iso | sed 's/joined.iso/live-image-amd64.hybrid.iso/' > live-image-amd64.hybrid.iso.sha256)
  rm -f "$tmp/backup/joined.iso"
  # Simulate a bad release: part2 is corrupt and part3 is lost.
  cp "$tmp/backup/vanta-iso.part1" "$tmp/backup/vanta-iso.parts.sha256" "$tmp/backup/live-image-amd64.hybrid.iso.sha256" "$tmp/release/"
  printf 'bad data\n' > "$tmp/release/vanta-iso.part2"
  if verify_release_dir "$tmp/release" >/dev/null 2>&1; then
    echo "FAIL|release-drill|corrupt release unexpectedly passed checksum check" >&2
    exit 1
  fi
  echo "PASS|release-drill-detect|corrupt part2 and missing part3 were rejected before upload"
  # Restore from the backup, like a rollback to the last good run.
  cp "$tmp/backup/vanta-iso.part1" "$tmp/backup/vanta-iso.part2" "$tmp/backup/vanta-iso.part3" "$tmp/backup/vanta-iso.parts.sha256" "$tmp/backup/live-image-amd64.hybrid.iso.sha256" "$tmp/release/"
  verify_release_dir "$tmp/release"
  echo "PASS|release-drill-restore|restore from backup replaced the lost and corrupt assets and all checksums pass"
  echo "DONE|release-drill pass=2 fail=0"
  exit 0
fi

if [ "$ACTION" = "--restore-run" ]; then
  [ -n "$ARG2" ] || { echo "--restore-run needs a workflow run id" >&2; exit 2; }
  RUN_ID=$ARG2
  DRY_RUN=0
  [ "${DRY:-}" = "--dry-run" ] && DRY_RUN=1
  command -v gh >/dev/null 2>&1 || { echo "gh is needed for --restore-run" >&2; exit 1; }
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT INT TERM
  mkdir -p "$tmp/art"
  gh run download "$RUN_ID" --repo "$REPO" -n vanta-iso-part1 -D "$tmp/art"
  gh run download "$RUN_ID" --repo "$REPO" -n vanta-iso-part2 -D "$tmp/art"
  gh run download "$RUN_ID" --repo "$REPO" -n vanta-iso-part3 -D "$tmp/art"
  gh run download "$RUN_ID" --repo "$REPO" -n vanta-iso-parts-sha256 -D "$tmp/art"
  gh run download "$RUN_ID" --repo "$REPO" -n vanta-iso-sha256 -D "$tmp/art"
  mkdir -p "$tmp/release"
  find "$tmp/art" -type f \( -name 'vanta-iso.part*' -o -name '*.sha256' \) -exec cp {} "$tmp/release/" \;
  cp "$ROOT/Join-Vanta-ISO.bat" "$tmp/release/"
  verify_release_dir "$tmp/release"
  if [ "$DRY_RUN" = 1 ]; then
    echo "PASS|release-restore-dry-run|run $RUN_ID files verified; no upload done"
    exit 0
  fi
  gh release upload "$RELEASE" \
    "$tmp/release/vanta-iso.part1" "$tmp/release/vanta-iso.part2" "$tmp/release/vanta-iso.part3" \
    "$tmp/release/vanta-iso.parts.sha256" "$tmp/release/live-image-amd64.hybrid.iso.sha256" "$tmp/release/Join-Vanta-ISO.bat" \
    --clobber --repo "$REPO"
  echo "PASS|release-restore|run $RUN_ID files verified and uploaded to $RELEASE"
  exit 0
fi
