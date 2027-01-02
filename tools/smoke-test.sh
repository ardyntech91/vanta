#!/bin/sh
# Fast host-side smoke test for Vanta. Runs on every push in CI before the
# full QEMU build, and can be run on any Linux or macOS computer with python3.
# It checks syntax and the desktop test contract, not the running desktop.

set -u

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1
FAIL=0
PASS=0

ok() { PASS=$((PASS + 1)); printf 'PASS|smoke-%s|%s\n' "$1" "$2"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL|smoke-%s|%s\n' "$1" "$2"; }
have() { [ -e "$1" ]; }

# 1. Required files.
missing=""
for f in \
  vanta/auto/config \
  build-iso.sh \
  tools/boot-test.sh \
  tools/install-test.sh \
  tools/wine-relaunch-test.sh \
  tools/smoke-test.sh \
  vanta/config/includes.chroot/usr/local/bin/vanta-selftest \
  vanta/config/includes.chroot/usr/local/bin/vanta-test-run \
  vanta/config/includes.chroot/usr/local/bin/vanta-look \
  vanta/config/includes.chroot/usr/local/bin/vanta-control-centre-test \
  vanta/config/includes.chroot/usr/local/bin/vanta-desktop-regression-test \
  vanta/config/includes.chroot/usr/local/bin/vanta-reboot-test \
  vanta/config/includes.chroot/usr/share/applications/vanta-control-centre.desktop \
  vanta/config/includes.chroot/usr/share/color-schemes/VantaDark.colors \
  vanta/config/includes.chroot/usr/share/color-schemes/VantaCyber.colors \
  vanta/config/includes.chroot/usr/share/color-schemes/VantaAmethyst.colors \
  vanta/config/includes.chroot/usr/share/color-schemes/VantaLight.colors; do
  have "$f" || missing="$missing $f"
done
if [ -z "$missing" ]; then
  ok "files" "all required build, test and desktop files exist"
else
  bad "files" "missing:$missing"
fi

# 2. Script syntax.
syntax_bad=""
for f in tools/*.sh build-iso.sh; do
  [ -f "$f" ] || continue
  sh -n "$f" 2>/dev/null || syntax_bad="$syntax_bad $f"
done
for f in vanta/config/includes.chroot/usr/local/bin/*; do
  [ -f "$f" ] || continue
  first=$(head -n 1 "$f" 2>/dev/null)
  case "$first" in
    *python*) python3 -m py_compile "$f" 2>/dev/null || syntax_bad="$syntax_bad $f" ;;
    */sh|*/dash|*/bash) sh -n "$f" 2>/dev/null || syntax_bad="$syntax_bad $f" ;;
  esac
done
if [ -z "$syntax_bad" ]; then
  ok "syntax" "shell and Python syntax check passed for tools and desktop scripts"
else
  bad "syntax" "syntax errors:$syntax_bad"
fi

# 3. Desktop test contract: the smoke and regression checks are wired in.
contract_bad=""
grep -q 'vanta-desktop-regression-test' vanta/config/includes.chroot/usr/local/bin/vanta-test-run \
  || contract_bad="$contract_bad test-run-hook"
grep -q 'vanta-desktop-regression-lines.txt' vanta/config/includes.chroot/usr/local/bin/vanta-test-run \
  || contract_bad="$contract_bad report-lines"
grep -q 'reg-app-launch' tools/install-test.sh || contract_bad="$contract_bad gate-app"
grep -q 'reg-control-centre-pickers' tools/install-test.sh || contract_bad="$contract_bad gate-pickers"
grep -q 'reg-accent-scheme' tools/install-test.sh || contract_bad="$contract_bad gate-accent"
grep -q 'reg-wallpaper' tools/install-test.sh || contract_bad="$contract_bad gate-wallpaper"
if [ -z "$contract_bad" ]; then
  ok "desktop-contract" "desktop regression script runs in the install test and every check has a gate"
else
  bad "desktop-contract" "missing:$contract_bad"
fi

# 4. Desktop feature contract: the code and tests still cover each feature.
feature_bad=""
grep -q 'CUSTOM_SCHEME = "VantaCustom"' vanta/config/includes.chroot/usr/local/bin/vanta-look \
  || feature_bad="$feature_bad accent-scheme-file"
grep -q 'ColorSchemeHash' vanta/config/includes.chroot/usr/local/bin/vanta-look \
  || feature_bad="$feature_bad accent-scheme-hash"
grep -q 'choose-wallpaper' vanta/config/includes.chroot/usr/local/bin/vanta-look \
  || feature_bad="$feature_bad wallpaper-command"
grep -q 'Choose image\.\.\.' vanta/config/includes.chroot/usr/local/bin/vanta-look \
  || feature_bad="$feature_bad wallpaper-picker"
grep -q 'Choose font\.\.\.' vanta/config/includes.chroot/usr/local/bin/vanta-look \
  || feature_bad="$feature_bad font-picker"
grep -q 'wallpaper_choose' vanta/config/includes.chroot/usr/local/bin/vanta-desktop-regression-test \
  || feature_bad="$feature_bad picker-regression"
grep -q 'save-look' vanta/config/includes.chroot/usr/local/bin/vanta-look \
  || feature_bad="$feature_bad saved-looks-command"
grep -q 'look_save' vanta/config/includes.chroot/usr/local/bin/vanta-look \
  || feature_bad="$feature_bad saved-looks-window"
grep -q 'control-centre-look-save' vanta/config/includes.chroot/usr/local/bin/vanta-control-centre-test \
  || feature_bad="$feature_bad saved-looks-test"
grep -q 'control-centre-look-apply' tools/install-test.sh \
  || feature_bad="$feature_bad saved-looks-gate"
grep -q 'report.txt' tools/boot-test.sh || feature_bad="$feature_bad live-boot-test"
if [ -z "$feature_bad" ]; then
  ok "desktop-features" "accent scheme, wallpaper and picker code and regression coverage are present"
else
  bad "desktop-features" "missing:$feature_bad"
fi

printf 'DONE|smoke pass=%d fail=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
