#!/bin/sh
# Vanta full disk install test.
#
# Phase 1: boot the live ISO in QEMU with a blank virtual disk and a host
#          share. The ISO's vanta-install-test service drives the real
#          Calamares installer with xdotool and asks the host for screenshots
#          (the host also runs OCR on them and passes the text back).
# Phase 2: boot the same virtual disk (no ISO, no live session), run the full
#          Vanta self-test on the installed system, and save screenshots of
#          the boot menu, boot splash, desktop, lock screen and login screen.
#
# Settings (environment variables):
#   VANTA_FIRMWARE=bios|uefi   firmware for the VM (default: bios)
#   VANTA_VIDEO=std|1920       std = 1024x768 (default), 1920 = 1920x1080
#
# Needs: qemu-system-x86_64, qemu-img, python3, netpbm (pnmtopng),
#        tesseract-ocr.
# For VANTA_FIRMWARE=uefi: ovmf (/usr/share/OVMF/OVMF_CODE_4M.fd).
#
# Use: sh tools/install-test.sh <iso> <outdir> [phase1 timeout seconds]
set -u

ISO=${1:?usage: install-test.sh <iso> <outdir> [timeout seconds]}
OUT=${2:?usage: install-test.sh <iso> <outdir> [timeout seconds]}
TIMEOUT=${3:-2400}
FW=${VANTA_FIRMWARE:-bios}
VID=${VANTA_VIDEO:-std}
BOOT_TIMEOUT=${VANTA_BOOT_TIMEOUT:-3000}

if [ ! -f "$ISO" ]; then
  echo "ISO not found: $ISO"
  exit 1
fi
ISO=$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
DISK="$OUT/disk.qcow2"
SHOT_HELPER="$(cd "$(dirname "$0")" && pwd)/reboot-shots.py"

# Screenshot pixel statistics and splash frame selection need Pillow.
if ! python3 -c 'import PIL' >/dev/null 2>&1; then
  if [ "$(id -u)" = 0 ]; then
    apt-get update -qq && apt-get install -y -qq python3-pil >/dev/null 2>&1 || true
  else
    sudo apt-get update -qq && sudo apt-get install -y -qq python3-pil >/dev/null 2>&1 || true
  fi
fi

ACCEL="-accel kvm -cpu host"
if [ ! -r /dev/kvm ] || [ ! -w /dev/kvm ]; then
  echo "No usable /dev/kvm: using slow software emulation."
  ACCEL="-accel tcg -cpu max"
fi

FIRMWARE_ARGS=""
if [ "$FW" = uefi ]; then
  if [ ! -f /usr/share/OVMF/OVMF_CODE_4M.fd ] || [ ! -f /usr/share/OVMF/OVMF_VARS_4M.fd ]; then
    echo "OVMF is missing (install the ovmf package): cannot boot UEFI."
    exit 1
  fi
  # Keep the NVRAM between the install boot and the installed boot.
  [ -f "$OUT/OVMF_VARS.fd" ] || cp /usr/share/OVMF/OVMF_VARS_4M.fd "$OUT/OVMF_VARS.fd"
  FIRMWARE_ARGS="-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file=$OUT/OVMF_VARS.fd"
fi

VIDEO_ARGS="-device VGA,xres=1024,yres=768"
if [ "$VID" = 1920 ]; then
  VIDEO_ARGS="-device virtio-vga,xres=1920,yres=1080"
fi

[ -f "$DISK" ] || qemu-img create -f qcow2 "$DISK" 40G >/dev/null || exit 1

# Send one or more commands to the QEMU monitor.
mon() {
  python3 - "$1" "$@" 2>/dev/null <<'PY'
import socket, sys
sock_path = sys.argv[1]
cmds = sys.argv[2:]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(5)
try:
    s.connect(sock_path)
except OSError:
    sys.exit(0)
import time
time.sleep(0.3)
try:
    s.recv(65536)
except OSError:
    pass
for c in cmds:
    try:
        s.sendall(c.encode() + b"\n")
        time.sleep(0.7)
        s.recv(65536)
    except OSError:
        pass
s.close()
PY
}

# Take one screenshot of the VM screen and save it as <base>.png.
grab() {
  base="$1"
  rm -f "$base.png" "$base.ppm"
  mon "$MON" "screendump $base.ppm" >/dev/null 2>&1
  if [ -s "$base.ppm" ]; then
    if command -v pnmtopng >/dev/null 2>&1; then
      pnmtopng "$base.ppm" > "$base.png" 2>/dev/null
      [ -s "$base.png" ] || rm -f "$base.png"
    fi
    rm -f "$base.ppm"
  fi
  [ -s "$base.png" ]
}

# OCR a screenshot: write TSV and word text into the share folder.
ocr_shot() {
  png="$1"
  : > "$SHARE/shot-ocr.tsv"
  : > "$SHARE/shot-ocr.txt"
  if command -v tesseract >/dev/null 2>&1 && [ -s "$png" ]; then
    tesseract "$png" stdout --psm 3 tsv > "$SHARE/shot-ocr.tsv" 2>/dev/null || true
    # Some tesseract builds write the TSV to <outbase>.tsv instead of stdout.
    if [ ! -s "$SHARE/shot-ocr.tsv" ] && [ -s "$png.tsv" ]; then
      mv "$png.tsv" "$SHARE/shot-ocr.tsv"
    fi
    awk -F'\t' 'NR > 1 && $12 != "" { printf "%s ", $12 }' "$SHARE/shot-ocr.tsv" \
      > "$SHARE/shot-ocr.txt" 2>/dev/null || true
  fi
}

# Run one QEMU boot and wait for the guest report.
#   run_phase <phase name> <install|installed> <timeout>
run_phase() {
  PHASE=$1
  MODE=$2
  LIMIT=$3
  DIR="$OUT/$PHASE"
  SHARE="$DIR/share"
  mkdir -p "$SHARE"
  rm -f "$SHARE/report.txt" "$SHARE/install-report.txt" "$SHARE/shot-request" \
    "$SHARE/shot-ack" "$SHARE/shot-ocr.txt" "$SHARE/shot-ocr.tsv" \
    "$SHARE/install-mode" "$SHARE/desktop-ready" "$SHARE/host-desktop-elapsed.txt" \
    "$SHARE/final-ready"
  MON="$DIR/monitor.sock"
  rm -f "$MON" "$DIR/qemu.pid"
  if [ "$MODE" = install ]; then
    touch "$SHARE/install-mode"
    DISK_ARGS="-drive file=$ISO,media=cdrom,readonly=on -boot order=d"
    REPORT="$SHARE/install-report.txt"
  else
    DISK_ARGS="-boot order=c"
    REPORT="$SHARE/report.txt"
  fi

  echo "== Phase $PHASE ($MODE): starting the VM (firmware=$FW, video=$VID)"
  qemu-system-x86_64 \
    $ACCEL -smp 2 -m 4096 -machine q35 $VIDEO_ARGS $FIRMWARE_ARGS -display none \
    -drive "file=$DISK,if=virtio,format=qcow2" $DISK_ARGS \
    -audiodev wav,id=snd0,path=$DIR/qemu-audio.wav \
    -device intel-hda -device hda-output,audiodev=snd0 \
    -netdev user,id=net0 -device e1000,netdev=net0 \
    -virtfs "local,path=$SHARE,mount_tag=hostshare,security_model=none" \
    -serial "file:$DIR/serial.log" \
    -monitor "unix:$MON,server=on,wait=off" \
    -daemonize -pidfile "$DIR/qemu.pid"
  if [ $? -ne 0 ]; then
    echo "QEMU did not start."
    return 1
  fi

  START=$(date +%s)
  DEADLINE=$((START + LIMIT))
  LAST_SHOT=0
  i=0
  READY=0
  while [ "$(date +%s)" -lt "$DEADLINE" ]; do
    sleep 1
    NOW=$(date +%s)
    ELAPSED=$((NOW - START))
    # Installed system only: note when the guest reports its desktop is up.
    if [ "$MODE" = installed ] && [ -s "$SHARE/desktop-ready" ] && [ ! -s "$DIR/desktop-time.txt" ]; then
      echo "host_elapsed_s=$ELAPSED" > "$DIR/desktop-time.txt"
      echo "$ELAPSED" > "$SHARE/host-desktop-elapsed.txt"
      echo "t=${ELAPSED}s: guest desktop is up"
    fi
    if [ "$ELAPSED" -lt 60 ]; then
      INTERVAL=2
    elif [ "$MODE" = install ]; then
      INTERVAL=20
    else
      INTERVAL=8
    fi
    if [ $((NOW - LAST_SHOT)) -ge "$INTERVAL" ]; then
      i=$((i + 1))
      shot="$(printf '%s/shot-%03d' "$DIR" "$i")"
      if grab "$shot"; then
        cp "$shot.png" "$DIR/latest.png"
        LAST_SHOT=$(date +%s)
      fi
    fi
    # Screenshot on request from inside the VM (with OCR text back).
    if [ -f "$SHARE/shot-request" ]; then
      req=$(head -n 1 "$SHARE/shot-request" 2>/dev/null | tr -cd 'a-zA-Z0-9_-')
      rm -f "$SHARE/shot-ack" "$SHARE/shot-stats.txt"
      if [ -n "$req" ] && grab "$DIR/req-$req"; then
        ocr_shot "$DIR/req-$req.png"
        python3 "$SHOT_HELPER" stats "$DIR/req-$req.png" > "$SHARE/shot-stats.txt" 2>/dev/null || : > "$SHARE/shot-stats.txt"
        touch "$SHARE/shot-ack"
      fi
    fi
    if [ -s "$REPORT" ]; then
      if grep -q '^DONE|' "$REPORT" && { [ "$MODE" != installed ] || [ -e "$SHARE/final-ready" ]; }; then
        echo "t=${ELAPSED}s: $(tail -n 1 "$REPORT")"
        READY=1
        break
      elif [ $((i % 10)) -eq 0 ]; then
        echo "t=${ELAPSED}s: $(tail -n 1 "$REPORT" 2>/dev/null | cut -c1-140)"
      fi
    elif [ $((ELAPSED % 60)) -eq 0 ]; then
      echo "t=${ELAPSED}s: waiting for $PHASE report (serial: $(tail -n 1 "$DIR/serial.log" 2>/dev/null | tr -d '\r' | cut -c1-80))"
    fi
  done

  echo "Stopping the $PHASE VM."
  mon "$MON" "quit" >/dev/null 2>&1
  sleep 3
  if [ -f "$DIR/qemu.pid" ]; then
    kill "$(cat "$DIR/qemu.pid")" 2>/dev/null || true
  fi
  if [ "$READY" -ne 1 ]; then
    echo "Phase $PHASE did not finish within ${LIMIT} seconds."
    echo "Last serial lines:"
    tail -n 30 "$DIR/serial.log" 2>/dev/null
    return 1
  fi
  echo "== $PHASE report:"
  cat "$REPORT"
  return 0
}

# Run one installed-disk boot for the reboot persistence / branding test.
# The guest script reads reboot-phase from the share and writes reboot-done.
#   run_reboot_phase <phase> <tag> [timeout seconds]
run_reboot_phase() {
  RPHASE=$1
  TAG=$2
  LIMIT=${3:-600}
  RDIR="$OUT/reboot/$RPHASE"
  RFINAL="$OUT/reboot"
  RSHARE="$RFINAL/share"
  mkdir -p "$RDIR" "$RSHARE" "$RFINAL"
  rm -f "$RSHARE/reboot-done" "$RSHARE/shot-request" "$RSHARE/shot-ack" \
    "$RSHARE/shot-stats.txt" "$RSHARE/shot-ocr.txt" "$RSHARE/shot-ocr.tsv"
  printf '%s\n' "$RPHASE" > "$RSHARE/reboot-phase"
  touch "$RSHARE/reboot-mode"
  [ -f "$RSHARE/reboot-report.txt" ] || : > "$RSHARE/reboot-report.txt"
  MON="$RDIR/monitor.sock"
  rm -f "$MON" "$RDIR/qemu.pid"
  echo "== Reboot phase $RPHASE ($TAG): starting the installed VM (firmware=$FW, video=$VID)"
  qemu-system-x86_64 \
    $ACCEL -smp 2 -m 4096 -machine q35 $VIDEO_ARGS $FIRMWARE_ARGS -display none \
    -drive "file=$DISK,if=virtio,format=qcow2" -boot order=c \
    -audiodev wav,id=snd0,path=$RDIR/qemu-audio.wav \
    -device intel-hda -device hda-output,audiodev=snd0 \
    -netdev user,id=net0 -device e1000,netdev=net0 \
    -virtfs "local,path=$RSHARE,mount_tag=hostshare,security_model=none" \
    -serial "file:$RDIR/serial.log" \
    -monitor "unix:$MON,server=on,wait=off" \
    -daemonize -pidfile "$RDIR/qemu.pid"
  if [ $? -ne 0 ]; then
    echo "QEMU did not start for reboot phase $RPHASE."
    return 1
  fi
  START=$(date +%s)
  DEADLINE=$((START + LIMIT))
  LAST_SHOT=0
  i=0
  READY=0
  LAST_LOG=0
  while [ "$(date +%s)" -lt "$DEADLINE" ]; do
    sleep 1
    NOW=$(date +%s)
    ELAPSED=$((NOW - START))
    if [ "$ELAPSED" -lt 45 ]; then
      INTERVAL=1
    else
      INTERVAL=5
    fi
    if [ $((NOW - LAST_SHOT)) -ge "$INTERVAL" ]; then
      i=$((i + 1))
      shot="$(printf '%s/early-%03d' "$RDIR" "$i")"
      if grab "$shot"; then
        cp "$shot.png" "$RDIR/latest.png"
        LAST_SHOT=$(date +%s)
      fi
    fi
    if [ -f "$RSHARE/shot-request" ]; then
      req=$(head -n 1 "$RSHARE/shot-request" 2>/dev/null | tr -cd 'a-zA-Z0-9_-')
      rm -f "$RSHARE/shot-ack" "$RSHARE/shot-stats.txt"
      if [ -n "$req" ] && grab "$RDIR/req-$req"; then
        ocr_shot "$RDIR/req-$req.png"
        python3 "$SHOT_HELPER" stats "$RDIR/req-$req.png" > "$RSHARE/shot-stats.txt" 2>/dev/null || : > "$RSHARE/shot-stats.txt"
        cp "$RDIR/req-$req.png" "$RFINAL/req-$req.png" 2>/dev/null || true
        cp "$RSHARE/shot-ocr.txt" "$RFINAL/req-$req.txt" 2>/dev/null || true
        cp "$RSHARE/shot-stats.txt" "$RFINAL/req-$req.stats" 2>/dev/null || true
        touch "$RSHARE/shot-ack"
      fi
    fi
    if [ -f "$RSHARE/reboot-done" ] && [ "$(head -n 1 "$RSHARE/reboot-done" 2>/dev/null)" = "$RPHASE" ]; then
      READY=1
      echo "t=${ELAPSED}s: reboot phase $RPHASE finished"
      break
    fi
    if [ $((ELAPSED - LAST_LOG)) -ge 30 ]; then
      echo "t=${ELAPSED}s: waiting for reboot phase $RPHASE (serial: $(tail -n 1 "$RDIR/serial.log" 2>/dev/null | tr -d '\r' | cut -c1-100))"
      LAST_LOG=$ELAPSED
    fi
  done
  echo "Stopping the $RPHASE VM."
  mon "$MON" "quit" >/dev/null 2>&1
  sleep 3
  if [ -f "$RDIR/qemu.pid" ]; then
    kill "$(cat "$RDIR/qemu.pid")" 2>/dev/null || true
  fi
  echo "== Reboot phase $RPHASE checks:"
  grep "^.*|reboot-" "$RSHARE/reboot-report.txt" 2>/dev/null | tail -n 12 || true
  # Keep the early frames for the branding phases so the real splash frames
  # are in the artifact. Other phases only need the requested screenshots.
  case "$RPHASE" in
    branding-off) python3 "$SHOT_HELPER" pick-splash "$RDIR" "$RFINAL" "$TAG" plain > "$RDIR/splash.log" 2>&1 ;;
    branding-plain) python3 "$SHOT_HELPER" pick-splash "$RDIR" "$RFINAL" "$TAG" plain > "$RDIR/splash.log" 2>&1 ;;
    branding-vanta) python3 "$SHOT_HELPER" pick-splash "$RDIR" "$RFINAL" "$TAG" vanta > "$RDIR/splash.log" 2>&1 ;;
    *) rm -f "$RDIR"/early-*.png ;;
  esac
  cat "$RDIR/splash.log" 2>/dev/null || true
  cp "$RDIR/splash.log" "$RFINAL/splash-$TAG.pick.txt" 2>/dev/null || true
  rm -f "$RDIR"/early-*.ppm
  if [ "$READY" -ne 1 ]; then
    echo "Reboot phase $RPHASE did not finish within ${LIMIT} seconds."
    tail -n 25 "$RDIR/serial.log" 2>/dev/null
    # Still make sure a missing splash frame shows up as a failed check.
    case "$RPHASE" in
      branding-off|branding-plain|branding-vanta)
        [ -f "$RFINAL/splash-${TAG}.result" ] || printf 'FAIL|reboot-%s-splash|phase timed out before splash selection\n' "$TAG" > "$RFINAL/splash-${TAG}.result" ;;
    esac
    return 1
  fi
  return 0
}

# ---------- phase 1: install the ISO to the virtual disk ----------
if ! run_phase first install "$TIMEOUT"; then
  echo "The install phase failed or timed out."
  exit 1
fi
if ! grep -q '^DONE|ok=1' "$OUT/first/share/install-report.txt"; then
  echo "Calamares did not finish the install cleanly."
  exit 1
fi

# ---------- phase 2: boot the installed disk and run the self-test ----------
if ! run_phase second installed "$BOOT_TIMEOUT"; then
  echo "The installed-system boot test failed or timed out."
  exit 1
fi

PASSES=$(grep -c '^PASS|' "$OUT/second/share/report.txt" 2>/dev/null || echo 0)
FAILS=$(grep -c '^FAIL|' "$OUT/second/share/report.txt" 2>/dev/null || echo 0)
echo "== Installed-system self-test: $PASSES passed, $FAILS failed."

if [ "$FAILS" -ne 0 ]; then
  echo "Some checks failed on the installed system."
  exit 1
fi
if [ "$PASSES" -lt 120 ]; then
  echo "Expected at least 120 passing checks on the installed system, got $PASSES."
  exit 1
fi

echo "== Screenshots:"
ls -1 "$OUT/second"/req-*.png 2>/dev/null | head -n 20
for f in req-desktop.png req-scene-menu.png req-scene-welcome.png req-scene-control-centre.png req-look.png req-lock.png req-login.png req-winapp-npp.png req-winapp-7zip.png req-vanta-apps.png req-vanta-apps-install.png req-vanta-apps-7zip.png req-bottles.png \
  req-look-sound.png req-look-animation.png req-look-corners.png req-look-panel.png req-look-panel-side.png \
  req-look-accent.png req-look-wallpaper.png req-look-fonts.png req-look-branding.png req-look-reset.png \
  req-vanta-apps-firefox-progress.png req-vanta-apps-firefox-done.png req-vanta-apps-firefox-app.png \
  req-vanta-apps-chrome-progress.png req-vanta-apps-chrome-done.png req-vanta-apps-chrome-app.png \
  req-vanta-apps-vlc-progress.png req-vanta-apps-vlc-done.png req-vanta-apps-vlc-app.png \
  req-vanta-apps-steam-progress.png req-vanta-apps-steam-done.png req-vanta-apps-steam-app.png \
  req-vanta-apps-custom-choose.png req-vanta-apps-custom-progress.png req-vanta-apps-custom-done.png \
  req-vanta-apps-custom-app.png req-vanta-apps-offline.png req-vanta-apps-office-dialog.png \
  req-vanta-apps-bottle.png req-vanta-apps-bottle-7zip.png \
  req-cc-theme-cyan-before.png req-cc-theme-cyan-after.png \
  req-cc-theme-midnight-before.png req-cc-theme-midnight-after.png \
  req-cc-theme-violet-before.png req-cc-theme-violet-after.png \
  req-cc-looks-before.png req-cc-look-saved.png req-cc-look-applied.png req-cc-look-removed.png \
  req-cc-accent-before.png req-cc-accent-after.png \
  req-cc-picker-wallpaper-dialog.png req-cc-wallpaper-custom-before.png req-cc-wallpaper-custom-after.png req-cc-wallpaper-custom-error.png \
  req-cc-wallpaper-before.png req-cc-wallpaper-after.png \
  req-cc-font-size-before.png req-cc-font-size-after.png \
  req-cc-font-picker-dialog.png req-cc-font-family-before.png req-cc-font-family-after.png \
  req-cc-animation-before.png req-cc-animation-after.png \
  req-cc-corner-radius-before.png req-cc-corner-radius-after.png \
  req-cc-panel-side-before.png req-cc-panel-side-after.png \
  req-cc-panel-size-before.png req-cc-panel-size-after.png \
  req-cc-panel-autohide-before.png req-cc-panel-autohide-after.png \
  req-cc-panel-visible-before.png req-cc-panel-visible-after.png req-cc-panel-visible-on-after.png \
  req-cc-sound-enabled-before.png req-cc-sound-enabled-after.png \
  req-cc-sound-volume-before.png req-cc-sound-volume-after.png \
  req-cc-branding-before.png req-cc-branding-after.png \
  req-cc-reset-before.png req-cc-reset-after.png req-cc-picked.png req-cc-picked-desktop.png; do
  if [ ! -s "$OUT/second/$f" ]; then
    echo "Missing required installed-system screenshot: $f"
    exit 1
  fi
done
grep -q '^PERF|boot_grub_to_desktop_s|' "$OUT/second/share/report.txt" || { echo "Missing boot time measurement"; exit 1; }
grep -q '^PERF|idle_ram_used_mb|' "$OUT/second/share/report.txt" || { echo "Missing idle RAM measurement"; exit 1; }
grep -q '^PERF|app_launch_control_centre_cold_ms|' "$OUT/second/share/report.txt" || { echo "Missing app launch measurement"; exit 1; }
for n in firefox control_centre dolphin spectacle terminal; do
  for k in cold warm; do
    for j in 1 2 3; do
      grep -q "^PERF|app_launch_${n}_${k}_sample${j}_ms|" "$OUT/second/share/report.txt" || { echo "Missing app launch sample: $n $k $j"; exit 1; }
    done
    grep -q "^PERF|app_launch_${n}_${k}_ms|" "$OUT/second/share/report.txt" || { echo "Missing app launch median: $n $k"; exit 1; }
  done
done
grep -q '^PASS|winapp-' "$OUT/second/share/report.txt" || { echo "Missing Windows app test checks"; exit 1; }
for c in vanta-apps-firefox-progress vanta-apps-firefox-done vanta-apps-firefox-install vanta-apps-firefox-app \
  vanta-apps-chrome-progress vanta-apps-chrome-done vanta-apps-chrome-install vanta-apps-chrome-app \
  vanta-apps-vlc-progress vanta-apps-vlc-done vanta-apps-vlc-install vanta-apps-vlc-app \
  vanta-apps-steam-progress vanta-apps-steam-done vanta-apps-steam-install vanta-apps-steam-app \
  vanta-apps-custom-choose vanta-apps-custom-progress vanta-apps-custom-done vanta-apps-custom-install vanta-apps-custom-app \
  vanta-apps-office-label vanta-apps-office-shot vanta-apps-office \
  vanta-apps-offline-shot vanta-apps-offline-error vanta-apps-offline-restore \
  bottles-bottle-create bottles-bottle-install bottles-bottle-7zip bottles-bottle-gui; do
  grep -q "^PASS|$c|" "$OUT/second/share/report.txt" || { echo "Missing Vanta Apps button check: $c"; exit 1; }
done
for c in look-descriptions look-sound-off look-sound-play look-animation look-corners-effect look-corners \
  look-panel-top look-panel-left look-panel-options look-accent-cyan look-accent-custom \
  look-wallpaper-custom look-wallpaper-bad look-fonts look-branding look-branding-on look-reset-everything \
  look-restore-autostart look-restore-at-login; do
  grep -q "^PASS|$c|" "$OUT/second/share/report.txt" || { echo "Missing Vanta Look setting check: $c"; exit 1; }
done
for c in control-centre-menu control-centre-open control-centre-theme-cyan control-centre-theme-midnight \
  control-centre-theme-violet control-centre-look-save control-centre-look-apply control-centre-look-remove \
  control-centre-accent control-centre-wallpaper control-centre-wallpaper-custom \
  control-centre-wallpaper-custom-bad control-centre-font-size \
  control-centre-font-family control-centre-animation control-centre-corner-radius control-centre-panel-side \
  control-centre-panel-size control-centre-panel-autohide control-centre-panel-visible \
  control-centre-sound-enabled control-centre-sound-volume control-centre-branding control-centre-reset \
  control-centre-picked; do
  grep -q "^PASS|$c|" "$OUT/second/share/report.txt" || { echo "Missing Vanta Control Centre check: $c"; exit 1; }
done
grep -q '^INFO|control-centre-timing-open|' "$OUT/second/share/report.txt" || { echo "Missing Control Centre open timing"; exit 1; }
for c in reg-app-launch reg-control-centre-pickers reg-accent-scheme reg-wallpaper reg-welcome reg-everyday-tools reg-updater; do
  grep -q "^PASS|$c|" "$OUT/second/share/report.txt" || { echo "Missing desktop regression check: $c"; exit 1; }
done
# ---------- phase 3: reboot persistence and real boot/login branding ----------
echo "== Reboot persistence and branding phases:"
mkdir -p "$OUT/reboot/share"
cp "$OUT/second/share/control-centre-picked.txt" "$OUT/reboot/share/" 2>/dev/null || true
REBOOT_OK=1
run_reboot_phase control-centre control-centre 900 || REBOOT_OK=0
run_reboot_phase setup setup 900 || REBOOT_OK=0
for n in 1 2 3; do
  [ "$REBOOT_OK" = 1 ] || break
  run_reboot_phase "perf-boot-$n" "perf-boot-$n" 600 || REBOOT_OK=0
done
for pair in sound:sound animation-corners:animation-corners animation-corners-off:animation-corners-off panel:panel panel-side:panel-side look:look branding-off:branding-off branding-plain:branding-plain branding-vanta:branding-vanta; do
  [ "$REBOOT_OK" = 1 ] || break
  ph=${pair%%:*}
  tag=${pair##*:}
  run_reboot_phase "$ph" "$tag" 900 || REBOOT_OK=0
done
python3 "$SHOT_HELPER" finalize "$OUT/reboot" || REBOOT_OK=0
RREPORT="$OUT/reboot/share/reboot-report.txt"
# Mirror the reboot report and screenshots into the paths the workflow already
# uploads with the install-test job, so they stay with the evidence.
mkdir -p "$OUT/second/share"
cp "$RREPORT" "$OUT/second/share/reboot-report.txt" 2>/dev/null || true
cp "$OUT/reboot"/req-reboot-* "$OUT/second/" 2>/dev/null || true
cp "$OUT/reboot"/req-reboot-*.txt "$OUT/second/share/" 2>/dev/null || true
cp "$OUT/reboot"/splash-*.result "$OUT/second/share/" 2>/dev/null || true
fail_reboot_gate() {
  echo "FAIL|reboot-run|$1" >> "$OUT/second/share/report.txt" 2>/dev/null || true
  echo "$1"
}
echo "== Reboot test report:"
cat "$RREPORT" 2>/dev/null || true
grep -q '^DONE|' "$RREPORT" 2>/dev/null || { fail_reboot_gate "The reboot test report did not finish."; exit 1; }
for n in 1 2 3; do
  grep -q "^PERF|boot_${n}_grub_to_desktop_s|" "$RREPORT" || { fail_reboot_gate "Missing cold boot sample $n"; exit 1; }
done
if grep -q '^FAIL|' "$RREPORT"; then
  fail_reboot_gate "Some reboot checks failed."
  exit 1
fi
for c in reboot-setup reboot-sound-config reboot-sound-autostart reboot-sound-screenshot \
  reboot-animation-config reboot-corners-config reboot-corners-live reboot-animation-screenshot reboot-corners-screenshot \
  reboot-animation-off-config reboot-corners-off-config reboot-corners-off-live reboot-corners-off-screenshot \
  reboot-restore-log reboot-panel-top reboot-panel-screenshot reboot-panel-side reboot-panel-side-screenshot \
  reboot-panel-side-before-screenshot reboot-accent reboot-accent-scheme-name reboot-wallpaper reboot-fonts \
  reboot-wallpaper-screenshot reboot-accent-screenshot reboot-fonts-screenshot \
  reboot-animation-before-screenshot reboot-corners-before-screenshot \
  reboot-accent-before-screenshot reboot-wallpaper-before-screenshot reboot-fonts-before-screenshot \
  reboot-branding-before-theme \
  reboot-branding-off-config reboot-branding-off-theme reboot-branding-off-login reboot-branding-off-splash \
  reboot-branding-plain-config reboot-branding-plain-theme reboot-branding-plain-login reboot-branding-plain-splash \
  reboot-branding-vanta-config reboot-branding-vanta-theme reboot-branding-vanta-login reboot-branding-vanta-splash \
  reboot-control-centre-config reboot-control-centre-live reboot-control-centre-desktop-screenshot \
  reboot-control-centre-branding-login reboot-control-centre-window reboot-control-centre-panel-on \
  reboot-control-centre-reset \
  reboot-reset-default; do
  grep -q "^PASS|$c|" "$RREPORT" || { fail_reboot_gate "Missing reboot check: $c"; exit 1; }
done
for f in req-reboot-sound.png req-reboot-animation.png req-reboot-corners.png req-reboot-corners-off.png \
  req-reboot-panel.png req-reboot-panel-side.png req-reboot-wallpaper.png req-reboot-accent.png req-reboot-fonts.png \
  req-reboot-animation-before.png req-reboot-corners-before.png req-reboot-panel-side-before.png \
  req-reboot-accent-before.png req-reboot-wallpaper-before.png req-reboot-fonts-before.png \
  req-reboot-branding-before-login.png \
  req-reboot-branding-off-login.png req-reboot-branding-off-splash.png \
  req-reboot-branding-plain-login.png req-reboot-branding-plain-splash.png \
  req-reboot-branding-vanta-login.png req-reboot-branding-vanta-splash.png \
  req-reboot-control-centre-desktop.png req-reboot-control-centre-branding-login.png \
  req-reboot-control-centre-window.png req-reboot-control-centre-panel-on.png \
  req-reboot-control-centre-reset.png; do
  test -s "$OUT/reboot/$f" || { fail_reboot_gate "Missing reboot screenshot: $f"; exit 1; }
done
if [ "$REBOOT_OK" != 1 ]; then
  fail_reboot_gate "The reboot test did not finish."
  exit 1
fi
echo "All reboot checks passed on the installed system."
echo "All install test checks passed on the installed system."
