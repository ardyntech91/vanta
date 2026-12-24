#!/bin/sh
# Boots a Vanta ISO in QEMU without a screen, runs the self-test that is
# built into the ISO, and saves screenshots and the report.
#
# The self-test starts only when this script gives the VM a host share folder
# (QEMU 9p). A normal boot never runs it.
#
# Settings (environment variables):
#   VANTA_FIRMWARE=bios|uefi   firmware for the VM (default: bios)
#   VANTA_VIDEO=std|1920       std = 1024x768 (default), 1920 = 1920x1080
#
# Needs: qemu-system-x86_64, python3, netpbm (pnmtopng), tesseract-ocr (optional).
# For VANTA_FIRMWARE=uefi: ovmf (/usr/share/OVMF/OVMF_CODE_4M.fd).
# Uses /dev/kvm when it can; falls back to slow software emulation.
#
# Use: sh tools/boot-test.sh <iso> <outdir> [timeout seconds]
set -u

ISO=${1:?usage: boot-test.sh <iso> <outdir> [timeout seconds]}
OUT=${2:?usage: boot-test.sh <iso> <outdir> [timeout seconds]}
TIMEOUT=${3:-1800}
FW=${VANTA_FIRMWARE:-bios}
VID=${VANTA_VIDEO:-std}

if [ ! -f "$ISO" ]; then
  echo "ISO not found: $ISO"
  exit 1
fi
ISO=$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")
mkdir -p "$OUT/share"
OUT=$(cd "$OUT" && pwd)
SHARE="$OUT/share"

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
  cp /usr/share/OVMF/OVMF_VARS_4M.fd "$OUT/OVMF_VARS.fd"
  FIRMWARE_ARGS="-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file=$OUT/OVMF_VARS.fd"
fi

VIDEO_ARGS="-device VGA,xres=1024,yres=768"
if [ "$VID" = 1920 ]; then
  VIDEO_ARGS="-device virtio-vga,xres=1920,yres=1080"
fi

MON="$OUT/monitor.sock"
rm -f "$MON" "$SHARE/report.txt" "$SHARE/shot-request" "$SHARE/shot-ack" "$OUT/qemu.pid" \
  "$SHARE/audio-on.wav" "$SHARE/audio-off.wav" "$OUT/qemu-audio.wav"

echo "Starting the VM with $ISO (firmware=$FW, video=$VID)"
# 4096 MB RAM gives KDE Plasma and Wine enough room to work without swapping.
qemu-system-x86_64 \
  $ACCEL -smp 2 -m 4096 -machine q35 $VIDEO_ARGS $FIRMWARE_ARGS -display none \
  -drive "file=$ISO,media=cdrom,readonly=on" -boot order=d \
  -audiodev wav,id=snd0,path=$OUT/qemu-audio.wav \
  -device intel-hda -device hda-output,audiodev=snd0 \
  -netdev user,id=net0 -device e1000,netdev=net0 \
  -virtfs "local,path=$SHARE,mount_tag=hostshare,security_model=none" \
  -serial "file:$OUT/serial.log" \
  -monitor "unix:$MON,server=on,wait=off" \
  -daemonize -pidfile "$OUT/qemu.pid"
if [ $? -ne 0 ]; then
  echo "QEMU did not start."
  exit 1
fi

# Send one or more commands to the QEMU monitor.
mon() {
  python3 - "$MON" "$@" <<'PY'
import socket, sys, time
path, cmds = sys.argv[1], sys.argv[2:]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(5)
try:
    s.connect(path)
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

# Take one screenshot from the VM screen and save it as <base>.png.
grab() {
  base="$1"
  rm -f "$base.png"
  mon "screendump $base.ppm" >/dev/null 2>&1
  if [ -s "$base.ppm" ]; then
    if command -v pnmtopng >/dev/null 2>&1; then
      pnmtopng "$base.ppm" > "$base.png" 2>/dev/null
      [ -s "$base.png" ] || rm -f "$base.png"
    fi
    rm -f "$base.ppm"
  fi
  [ -s "$base.png" ]
}

START=$(date +%s)
DEADLINE=$((START + TIMEOUT))
EARLY_END=$((START + 50))
i=0
READY=0
LAST_SHOT=0
LAST_LINE=""
LAST_LOG=-10

while [ "$(date +%s)" -lt "$DEADLINE" ]; do
  sleep 1
  NOW=$(date +%s)
  ELAPSED=$((NOW - START))
  # Fast screenshots at the start (to catch the boot splash), then every 5 s.
  if [ "$ELAPSED" -lt 50 ]; then
    INTERVAL=2
  else
    INTERVAL=5
  fi
  if [ $((NOW - LAST_SHOT)) -ge "$INTERVAL" ]; then
    i=$((i + 1))
    shot="$(printf '%s/shot-%03d' "$OUT" "$i")"
    if grab "$shot"; then
      cp "$shot.png" "$OUT/latest.png"
      LAST_SHOT=$(date +%s)
    fi
  fi
  # Screenshot on request from the self-test (login screen, lock screen).
  # Checked every second so requested screenshots are not delayed.
  if [ -f "$SHARE/shot-request" ]; then
    req=$(head -n 1 "$SHARE/shot-request" 2>/dev/null | tr -cd 'a-zA-Z0-9_-')
    rm -f "$SHARE/shot-ack"
    if [ -n "$req" ] && grab "$OUT/req-$req"; then
      touch "$SHARE/shot-ack"
    fi
  fi
  if [ -f "$SHARE/report.txt" ]; then
    line=$(tail -n 1 "$SHARE/report.txt" 2>/dev/null)
    if [ "$line" != "$LAST_LINE" ] || [ $((ELAPSED - LAST_LOG)) -ge 10 ]; then
      echo "t=${ELAPSED}s: $line"
      LAST_LINE="$line"
      LAST_LOG=$ELAPSED
    fi
    if grep -q '^DONE|' "$SHARE/report.txt"; then
      READY=1
      break
    fi
  elif [ $((ELAPSED % 30)) -eq 0 ]; then
    echo "t=${ELAPSED}s: waiting for the self-test report (serial tail: $(tail -n 1 "$OUT/serial.log" 2>/dev/null | tr -d '\r' | cut -c1-100))"
  fi
done

echo "Stopping the VM."
mon "quit" >/dev/null 2>&1
sleep 3
if [ -f "$OUT/qemu.pid" ]; then
  kill "$(cat "$OUT/qemu.pid")" 2>/dev/null || true
fi

echo "== Report from inside the VM:"
if [ -f "$SHARE/report.txt" ]; then
  cat "$SHARE/report.txt"
else
  echo "No report file was written. Last serial lines:"
  tail -n 40 "$OUT/serial.log" 2>/dev/null
fi

if command -v tesseract >/dev/null 2>&1 && [ -s "$OUT/latest.png" ]; then
  echo "== Text seen in the last screenshot:"
  tesseract "$OUT/latest.png" "$OUT/latest-ocr" >/dev/null 2>&1
  head -n 15 "$OUT/latest-ocr.txt" 2>/dev/null
fi

echo "== Files:"
ls -la "$OUT" | head -n 20
ls -la "$SHARE" 2>/dev/null | head -n 20

AUDIO_BAD=""
for c in look-sound-device look-sound-record-on look-sound-record-off; do
  grep -q "^PASS|$c|" "$SHARE/report.txt" 2>/dev/null || AUDIO_BAD="$AUDIO_BAD $c"
done
for f in audio-on.wav audio-off.wav; do
  [ -s "$SHARE/$f" ] || AUDIO_BAD="$AUDIO_BAD $f"
done
AUDIO_RC=0
if [ -n "$AUDIO_BAD" ]; then
  AUDIO_RC=1
  if [ -f "$SHARE/report.txt" ]; then
    echo "FAIL|audio-capture|missing:$AUDIO_BAD" >> "$SHARE/report.txt"
  fi
  echo "Missing real-audio checks or recordings:$AUDIO_BAD"
fi

PASSES=$(grep -c '^PASS|' "$SHARE/report.txt" 2>/dev/null || echo 0)
FAILS=$(grep -c '^FAIL|' "$SHARE/report.txt" 2>/dev/null || echo 0)
echo "== Result: $PASSES passed, $FAILS failed."

if [ "$READY" -ne 1 ]; then
  echo "The self-test did not finish within ${TIMEOUT} seconds."
  exit 1
fi
if [ "$FAILS" -ne 0 ]; then
  echo "Some checks failed."
  exit 1
fi
if [ "$AUDIO_RC" -ne 0 ]; then
  echo "The real-audio capture test did not produce sound-on and quiet sound-off recordings."
  exit 1
fi
echo "All checks passed."
