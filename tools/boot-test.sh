#!/bin/sh
# Boots a Vanta ISO in QEMU without a screen, runs the self-test that is
# built into the ISO, and saves screenshots and the report.
#
# The self-test starts only when this script gives the VM a host share folder
# (QEMU 9p). A normal boot never runs it.
#
# Needs: qemu-system-x86_64, python3, netpbm (pnmtopng), tesseract-ocr (optional).
# Uses /dev/kvm when it can; falls back to slow software emulation.
#
# Use: sh tools/boot-test.sh <iso> <outdir> [timeout seconds]
set -u

ISO=${1:?usage: boot-test.sh <iso> <outdir> [timeout seconds]}
OUT=${2:?usage: boot-test.sh <iso> <outdir> [timeout seconds]}
TIMEOUT=${3:-1500}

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

MON="$OUT/monitor.sock"
rm -f "$MON" "$SHARE/report.txt" "$OUT/qemu.pid"

echo "Starting the VM with $ISO"
# 4096 MB RAM gives KDE Plasma and Wine enough room to work without swapping.
qemu-system-x86_64 \
  $ACCEL -smp 2 -m 4096 -machine q35 -vga std -display none \
  -drive "file=$ISO,media=cdrom,readonly=on" -boot d \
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

START=$(date +%s)
DEADLINE=$((START + TIMEOUT))
i=0
READY=0

while [ "$(date +%s)" -lt "$DEADLINE" ]; do
  sleep 15
  i=$((i + 1))
  mon "screendump $OUT/shot.ppm" >/dev/null 2>&1
  if [ -s "$OUT/shot.ppm" ]; then
    if command -v pnmtopng >/dev/null 2>&1; then
      pnmtopng "$OUT/shot.ppm" > "$OUT/latest.png" 2>/dev/null
      [ -s "$OUT/latest.png" ] && cp "$OUT/latest.png" "$(printf '%s/shot-%03d.png' "$OUT" "$i")"
    fi
    rm -f "$OUT/shot.ppm"
  fi
  if [ -f "$SHARE/report.txt" ]; then
    echo "t=$(( $(date +%s) - START ))s: $(tail -n 1 "$SHARE/report.txt")"
    if grep -q '^DONE|' "$SHARE/report.txt"; then
      READY=1
      break
    fi
  elif [ "$((i % 4))" -eq 0 ]; then
    echo "t=$(( $(date +%s) - START ))s: waiting for the self-test report (serial tail: $(tail -n 1 "$OUT/serial.log" 2>/dev/null | tr -d '\r' | cut -c1-100))"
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
echo "All checks passed."
