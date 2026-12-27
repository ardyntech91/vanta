#!/bin/sh
# Vanta Windows app relaunch test on an installed virtual disk.
#
# Phase 1 (install): boot the live ISO and let vanta-install-test install Vanta
#          to a qcow2 disk with the real Calamares installer.
# Phase 2 (first): boot the installed disk and run vanta-wine-relaunch-test:
#          install 7-Zip, Notepad++, Firefox, VLC and Steam through Vanta Apps,
#          test a failed 7-Zip install and retry, launch all from the desktop
#          menu, click every menu entry again while its window is minimized,
#          test second launch for all five (including VLC/Steam while their
#          background process is alive and the old plain-wine behavior),
#          log out and back in, then launch all five again.
# Phase 3 (reboot): boot the same installed disk again and launch all five
#          apps from the desktop menu after reboot.
#
# Settings (environment variables):
#   VANTA_FIRMWARE=bios|uefi   firmware for the VM (default: bios)
#   VANTA_VIDEO=std|1920       std = 1024x768 (default), 1920 = 1920x1080
#
# Use: sh tools/wine-relaunch-test.sh <iso> <outdir> [install timeout seconds]

set -u

ISO=${1:?usage: wine-relaunch-test.sh <iso> <outdir> [timeout seconds]}
OUT=${2:?usage: wine-relaunch-test.sh <iso> <outdir> [timeout seconds]}
TIMEOUT=${3:-2400}
# The shared runner can take more than 40 minutes for the install phase.
# Keep at least 50 minutes for install so a slow runner does not cut it short.
if [ "$TIMEOUT" -lt 3000 ]; then
  TIMEOUT=3000
fi
FW=${VANTA_FIRMWARE:-bios}
VID=${VANTA_VIDEO:-std}

if [ ! -f "$ISO" ]; then
  echo "ISO not found: $ISO"
  exit 1
fi
ISO=$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
DISK="$OUT/disk.qcow2"
SHOT_HELPER="$(cd "$(dirname "$0")" && pwd)/reboot-shots.py"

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
  [ -f "$OUT/OVMF_VARS.fd" ] || cp /usr/share/OVMF/OVMF_VARS_4M.fd "$OUT/OVMF_VARS.fd"
  FIRMWARE_ARGS="-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file=$OUT/OVMF_VARS.fd"
fi

VIDEO_ARGS="-device VGA,xres=1024,yres=768"
if [ "$VID" = 1920 ]; then
  VIDEO_ARGS="-device virtio-vga,xres=1920,yres=1080"
fi

[ -f "$DISK" ] || qemu-img create -f qcow2 "$DISK" 40G >/dev/null || exit 1

mon() {
  python3 - "$@" 2>/dev/null <<'PY'
import socket, sys, time
sock_path, cmds = sys.argv[1], sys.argv[2:]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(5)
try:
    s.connect(sock_path)
except OSError:
    sys.exit(0)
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

ocr_shot() {
  png="$1"
  : > "$SHARE/shot-ocr.tsv"
  : > "$SHARE/shot-ocr.txt"
  if command -v tesseract >/dev/null 2>&1 && [ -s "$png" ]; then
    tesseract "$png" stdout --psm 3 tsv > "$SHARE/shot-ocr.tsv" 2>/dev/null || true
    if [ ! -s "$SHARE/shot-ocr.tsv" ] && [ -s "$png.tsv" ]; then
      mv "$png.tsv" "$SHARE/shot-ocr.tsv"
    fi
    awk -F'\t' 'NR > 1 && $12 != "" { printf "%s ", $12 }' "$SHARE/shot-ocr.tsv" \
      > "$SHARE/shot-ocr.txt" 2>/dev/null || true
  fi
}

# run_phase <phase> <install|first|reboot> <timeout>
run_phase() {
  PHASE=$1
  MODE=$2
  LIMIT=$3
  DIR="$OUT/$PHASE"
  SHARE="$DIR/share"
  mkdir -p "$SHARE"
  rm -f "$SHARE/report.txt" "$SHARE/install-report.txt" "$SHARE/shot-request" \
    "$SHARE/shot-ack" "$SHARE/shot-ocr.txt" "$SHARE/shot-ocr.tsv" \
    "$SHARE/install-mode" "$SHARE/wine-relaunch-mode" "$SHARE/wine-relaunch-reboot-mode" \
    "$SHARE/wine-relaunch-first-done" "$SHARE/wine-relaunch-reboot-done" \
    "$SHARE/wine-relaunch-done" "$SHARE/wine-relaunch-report.txt"
  MON="$DIR/monitor.sock"
  rm -f "$MON" "$DIR/qemu.pid"
  if [ "$MODE" = install ]; then
    touch "$SHARE/install-mode"
    DISK_ARGS="-drive file=$ISO,media=cdrom,readonly=on -boot order=d"
    REPORT="$SHARE/install-report.txt"
    DONE_MARK=""
  elif [ "$MODE" = first ]; then
    touch "$SHARE/wine-relaunch-mode"
    DISK_ARGS="-boot order=c"
    REPORT="$SHARE/wine-relaunch-report.txt"
    DONE_MARK="$SHARE/wine-relaunch-first-done"
  else
    touch "$SHARE/wine-relaunch-reboot-mode"
    DISK_ARGS="-boot order=c"
    REPORT="$SHARE/wine-relaunch-report.txt"
    DONE_MARK="$SHARE/wine-relaunch-reboot-done"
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
    if [ "$ELAPSED" -lt 60 ]; then
      INTERVAL=4
    elif [ "$MODE" = install ]; then
      INTERVAL=20
    else
      INTERVAL=10
    fi
    if [ $((NOW - LAST_SHOT)) -ge "$INTERVAL" ]; then
      i=$((i + 1))
      shot="$(printf '%s/shot-%03d' "$DIR" "$i")"
      if grab "$shot"; then
        cp "$shot.png" "$DIR/latest.png"
        LAST_SHOT=$(date +%s)
      fi
    fi
    if [ -f "$SHARE/shot-request" ]; then
      req=$(head -n 1 "$SHARE/shot-request" 2>/dev/null | tr -cd 'a-zA-Z0-9_-')
      rm -f "$SHARE/shot-ack" "$SHARE/shot-stats.txt"
      if [ -n "$req" ] && grab "$DIR/req-$req"; then
        ocr_shot "$DIR/req-$req.png"
        python3 "$SHOT_HELPER" stats "$DIR/req-$req.png" > "$SHARE/shot-stats.txt" 2>/dev/null || : > "$SHARE/shot-stats.txt"
        touch "$SHARE/shot-ack"
      fi
    fi
    if [ "$MODE" = install ]; then
      if [ -s "$REPORT" ] && grep -q '^DONE|' "$REPORT"; then
        echo "t=${ELAPSED}s: $(tail -n 1 "$REPORT")"
        READY=1
        break
      fi
      [ $((ELAPSED % 60)) -eq 0 ] && echo "t=${ELAPSED}s: waiting for install (serial: $(tail -n 1 "$DIR/serial.log" 2>/dev/null | tr -d '\r' | cut -c1-100))"
    else
      if [ -n "$DONE_MARK" ] && [ -e "$DONE_MARK" ] && [ -s "$REPORT" ] && grep -q '^DONE|' "$REPORT"; then
        echo "t=${ELAPSED}s: $(tail -n 1 "$REPORT")"
        READY=1
        break
      fi
      if [ -f "$REPORT" ]; then
        [ $((ELAPSED % 30)) -eq 0 ] && echo "t=${ELAPSED}s: $(tail -n 1 "$REPORT" 2>/dev/null | cut -c1-160)"
      elif [ $((ELAPSED % 30)) -eq 0 ]; then
        echo "t=${ELAPSED}s: waiting for $PHASE report (serial: $(tail -n 1 "$DIR/serial.log" 2>/dev/null | tr -d '\r' | cut -c1-100))"
      fi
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
    tail -n 40 "$DIR/serial.log" 2>/dev/null
    [ -s "$REPORT" ] && { echo "== Partial report:"; cat "$REPORT"; }
    return 1
  fi
  echo "== $PHASE report:"
  cat "$REPORT"
  if [ "$MODE" = install ]; then
    grep -q '^DONE|ok=1' "$REPORT" || { echo "Install did not finish OK."; return 1; }
  else
    if grep -q '^FAIL|' "$REPORT"; then
      echo "Phase $PHASE has failures."
      return 1
    fi
    grep -q '^PASS|' "$REPORT" || { echo "Phase $PHASE had no PASS lines."; return 1; }
  fi
  return 0
}

RC=0
run_phase install install "$TIMEOUT" || RC=1
if [ "$RC" -eq 0 ]; then
  run_phase first first 2400 || RC=1
fi
if [ "$RC" -eq 0 ]; then
  run_phase reboot reboot 1200 || RC=1
fi
if [ "$RC" -ne 0 ]; then
  echo "Wine relaunch test FAILED."
  exit 1
fi
echo "Wine relaunch test PASSED."
exit 0
