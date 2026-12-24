#!/usr/bin/env python3
"""Boot the Vanta ISO in real QEMU (UEFI, 1920x1080) and record the VM screen.

Every video frame comes from the QEMU display (VNC shown full-screen on a
private Xvfb display, captured with ffmpeg x11grab). Input goes through QMP.
"""
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image

W, H = 1920, 1080
ISO = Path(sys.argv[1]).resolve()
OUT = Path(sys.argv[2]).resolve()
OUT.mkdir(parents=True, exist_ok=True)
DISPLAY = ":99"
VENV = ":1"


def log(msg):
    line = "[%7.2f] %s" % (time.time() - T0, msg)
    print(line, flush=True)
    with open(OUT / "demo.log", "a") as f:
        f.write(line + "\n")


class QMP:
    def __init__(self, path):
        self.s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.s.settimeout(20)
        deadline = time.time() + 15
        while True:
            try:
                self.s.connect(str(path))
                break
            except OSError:
                if time.time() > deadline:
                    raise
                time.sleep(0.1)
        self.buf = b""
        self._read_line()
        self.cmd("qmp_capabilities")

    def _read_line(self):
        while b"\n" not in self.buf:
            chunk = self.s.recv(65536)
            if not chunk:
                raise EOFError("QMP closed")
            self.buf += chunk
        line, self.buf = self.buf.split(b"\n", 1)
        return json.loads(line.decode())

    def cmd(self, execute, arguments=None):
        msg = {"execute": execute}
        if arguments is not None:
            msg["arguments"] = arguments
        self.s.sendall(json.dumps(msg).encode() + b"\n")
        while True:
            reply = self._read_line()
            if "return" in reply:
                return reply["return"]
            if "error" in reply:
                raise RuntimeError("QMP %s: %s" % (execute, reply["error"]))

    def quit(self):
        try:
            self.s.sendall(json.dumps({"execute": "quit"}).encode() + b"\n")
        except OSError:
            pass
        try:
            self.s.close()
        except OSError:
            pass


class Driver:
    def __init__(self, qmp):
        self.q = qmp
        self.mx, self.my = W // 2, H // 2
        self.check_path = OUT / "check.ppm"
        self.check_png = OUT / "check.png"
        self.events = {}
        self.errors = []

    def mark(self, name, t=None):
        self.events[name] = time.time() if t is None else t
        log("event %s" % name)

    def screendump(self, tag="check"):
        ppm = OUT / ("%s.ppm" % tag)
        png = OUT / ("%s.png" % tag)
        for p in (ppm, png):
            try:
                p.unlink()
            except OSError:
                pass
        self.q.cmd("screendump", {"filename": str(ppm)})
        deadline = time.time() + 5
        last = -1
        while time.time() < deadline:
            if ppm.exists():
                size = ppm.stat().st_size
                if size > 1000 and size == last:
                    break
                last = size
            time.sleep(0.05)
        if not ppm.exists() or ppm.stat().st_size < 1000:
            return None, ""
        try:
            Image.open(ppm).convert("RGB").save(png)
        except Exception as exc:
            log("screendump convert failed: %s" % exc)
            return None, ""
        if tag.startswith("preset_") or tag in ("login_filled", "after_look", "install_state", "7zip_hold", "final", "final_end", "logincheck", "deskcheck", "lookcheck", "appscheck"):
            try:
                ppm.unlink()
            except OSError:
                pass
            return png, ""
        text = ""
        try:
            r = subprocess.run(
                ["tesseract", str(png), "stdout", "--psm", "3"],
                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, timeout=45,
            )
            text = " ".join(r.stdout.lower().split())
        except Exception as exc:
            log("ocr failed: %s" % exc)
        try:
            ppm.unlink()
        except OSError:
            pass
        return png, text

    def crop_ocr(self, png, box, psm=6):
        try:
            im = Image.open(png).convert("RGB").crop(box)
            tmp = OUT / "crop_ocr.png"
            im.save(tmp)
            r = subprocess.run(["tesseract", str(tmp), "stdout", "--psm", str(psm)],
                               stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, timeout=20)
            return " ".join(r.stdout.lower().split())
        except Exception as exc:
            log("crop ocr failed: %s" % exc)
            return ""

    def wait_ocr(self, names, patterns, timeout, interval=0.8, tag="wait"):
        rx = re.compile("|".join(patterns))
        start = time.time()
        last_text = ""
        while time.time() - start < timeout:
            png, text = self.screendump(tag)
            last_text = text
            if png is not None and rx.search(text):
                log("OCR match for %s after %.1fs: %s" % (names, time.time() - start, text[:160]))
                return tag, text
            time.sleep(interval)
        log("OCR TIMEOUT for %s (%.0fs), last: %s" % (names, timeout, last_text[:300]))
        self.errors.append("ocr timeout: %s" % names)
        return None, last_text

    def send_key(self, keys, hold_ms=45):
        try:
            self.q.cmd("send-key", {"keys": [{"type": "qcode", "data": k} for k in keys], "hold-time": hold_ms})
        except Exception as exc:
            log("send-key %s failed: %s" % (keys, exc))
        time.sleep(0.02)

    def press(self, key, wait=0.12):
        self.send_key([key])
        time.sleep(wait)

    KEYMAP = {
        " ": "spc", "-": "minus", ".": "dot", "/": "slash", "\\": "backslash",
        "_": "shift-minus", ":": "shift-semicolon", '"': "shift-apostrophe",
        "'": "apostrophe", "~": "shift-grave_accent", "|": "shift-backslash",
        "?": "shift-slash", "+": "shift-equal", "=": "equal", ",": "comma",
        ";": "semicolon", "(": "shift-9", ")": "shift-0", "!": "shift-1",
        "@": "shift-2", "#": "shift-3", "$": "shift-4", "%": "shift-5",
        "^": "shift-6", "&": "shift-7", "*": "shift-8", ">": "shift-dot",
        "0": "0", "1": "1", "2": "2", "3": "3", "4": "4",
        "5": "5", "6": "6", "7": "7", "8": "8", "9": "9",
    }

    def type_text(self, text, delay=0.02):
        for ch in text:
            if ch.isalpha() and ch.isupper():
                keys = ["shift", ch.lower()]
            elif ch.isalpha():
                keys = [ch]
            elif ch in self.KEYMAP:
                k = self.KEYMAP[ch]
                if k.startswith("shift-"):
                    keys = ["shift", k[6:]]
                else:
                    keys = [k]
            else:
                continue
            self.send_key(keys, 20)
            time.sleep(delay)

    def _abs(self, x, y):
        xv = max(0, min(32767, int(round(x * 32767.0 / (W - 1)))))
        yv = max(0, min(32767, int(round(y * 32767.0 / (H - 1)))))
        self.q.cmd("input-send-event", {"events": [
            {"type": "abs", "data": {"axis": "x", "value": xv}},
            {"type": "abs", "data": {"axis": "y", "value": yv}},
        ]})

    def move_to(self, x, y, steps=14, duration=0.45):
        sx, sy = self.mx, self.my
        for i in range(1, steps + 1):
            a = i / float(steps)
            px = int(round(sx + (x - sx) * a))
            py = int(round(sy + (y - sy) * a))
            try:
                self._abs(px, py)
            except Exception as exc:
                log("abs move failed: %s" % exc)
                break
            try:
                subprocess.run(
                    ["xdotool", "mousemove", "--sync", str(px), str(py)],
                    env=dict(os.environ, DISPLAY=DISPLAY),
                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5,
                )
            except Exception:
                pass
            time.sleep(duration / steps)
        self.mx, self.my = x, y
        time.sleep(0.12)

    def click(self, x, y, settle=0.35):
        self.move_to(x, y)
        self.q.cmd("input-send-event", {"events": [
            {"type": "btn", "data": {"down": True, "button": "left"}}
        ]})
        time.sleep(0.10)
        self.q.cmd("input-send-event", {"events": [
            {"type": "btn", "data": {"down": False, "button": "left"}}
        ]})
        time.sleep(settle)


def main():
    global T0
    T0 = time.time()
    (OUT / "demo.log").write_text("")
    log("ISO %s" % ISO)
    log("output %s" % OUT)

    # Private X display for the VNC viewer (never a host desktop).
    xvfb = subprocess.Popen(
        ["Xvfb", DISPLAY, "-screen", "0", "%dx%dx24" % (W, H), "-nolisten", "tcp"],
        stdout=subprocess.DEVNULL, stderr=open(OUT / "xvfb.log", "w"),
    )
    time.sleep(1.5)

    # OVMF NVRAM copy for this boot.
    ovmf_vars = OUT / "OVMF_VARS.fd"
    shutil.copyfile("/usr/share/OVMF/OVMF_VARS_4M.fd", ovmf_vars)

    qmp_sock = OUT / "qmp.sock"
    for p in (qmp_sock, Path(str(qmp_sock) + ".lock")):
        try:
            p.unlink()
        except OSError:
            pass

    kvm_ok = os.access("/dev/kvm", os.R_OK | os.W_OK)
    accel = ["-accel", "kvm", "-cpu", "host"] if kvm_ok else ["-accel", "tcg", "-cpu", "max"]
    log("KVM=%s" % kvm_ok)
    audio = OUT / "qemu-audio.wav"
    qemu_cmd = [
        "qemu-system-x86_64",
        *accel, "-smp", "4", "-m", "8192", "-machine", "q35",
        "-device", "virtio-vga,xres=1920,yres=1080",
        "-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd",
        "-drive", "if=pflash,format=raw,file=%s" % ovmf_vars,
        "-drive", "file=%s,media=cdrom,readonly=on" % ISO, "-boot", "order=d",
        "-audiodev", "wav,id=snd0,path=%s" % audio,
        "-device", "intel-hda", "-device", "hda-output,audiodev=snd0",
        "-netdev", "user,id=net0", "-device", "e1000,netdev=net0",
        "-usb", "-device", "usb-tablet",
        "-display", "none", "-vnc", "127.0.0.1%s" % VENV,
        "-serial", "file:%s" % (OUT / "serial.log"),
        "-qmp", "unix:%s,server=on,wait=off" % qmp_sock,
    ]
    log("starting QEMU")
    T0 = time.time()
    qemu = subprocess.Popen(
        qemu_cmd, stdout=open(OUT / "qemu.log", "w"), stderr=subprocess.STDOUT,
    )
    time.sleep(0.8)
    qmp = QMP(qmp_sock)
    drv = Driver(qmp)

    title = os.environ.get("VANTA_DEMO_TITLE", "")

    # VNC viewer full-screen on the private Xvfb display.
    viewer_bin = shutil.which("vncviewer") or shutil.which("xtigervncviewer")
    if not viewer_bin:
        raise SystemExit("No VNC viewer found")
    log("viewer %s" % viewer_bin)
    viewer = subprocess.Popen(
        [viewer_bin, "-FullScreen", "127.0.0.1%s" % VENV],
        env=dict(os.environ, DISPLAY=DISPLAY),
        stdout=open(OUT / "vncviewer.log", "w"), stderr=subprocess.STDOUT,
    )
    time.sleep(2.0)
    if viewer.poll() is not None:
        log("vncviewer exited early rc=%s" % viewer.returncode)
        drv.errors.append("vncviewer exited")

    # Record the VNC display (the VM screen) at 30 fps.
    capture = OUT / "capture.mkv"
    ff_cmd = [
        "ffmpeg", "-y", "-loglevel", "warning",
        "-f", "x11grab", "-draw_mouse", "1", "-framerate", "30",
        "-video_size", "%dx%d" % (W, H), "-i", DISPLAY,
        "-c:v", "libx264", "-preset", "ultrafast", "-crf", "10",
        "-pix_fmt", "yuv420p", "-r", "30", str(capture),
    ]
    log("starting capture")
    rec_start = time.time()
    ff = subprocess.Popen(ff_cmd, stdin=subprocess.PIPE,
                          stdout=open(OUT / "ffmpeg-capture.log", "w"),
                          stderr=subprocess.STDOUT)
    time.sleep(0.6)

    error = None
    try:
        # ---- 1. GRUB menu: edit the live entry to add live-config.noautologin ----
        grub = None
        deadline = time.time() + 110
        while time.time() < deadline:
            drv.press("up", wait=0.08)
            png, text = drv.screendump("bootcheck")
            if png and (("live system" in text) or ("utilities" in text) or ("start vanta" in text)):
                grub = text
                log("GRUB detected: %s" % text[:160])
                shutil.copyfile(png, OUT / "grub.png")
                break
            time.sleep(0.35)
        if grub is None:
            raise RuntimeError("GRUB menu was not detected")
        drv.mark("grub")
        drv.press("c", wait=1.2)
        drv.screendump("grub_cli")
        time.sleep(0.3)
        cmds = [
            "search --no-floppy --set=root --file /live/vmlinuz",
            "linux /live/vmlinuz boot=live components quiet splash username=vanta hostname=vanta live-config.noautologin",
            "initrd /live/initrd.img",
            "boot",
        ]
        for line in cmds:
            drv.type_text(line)
            time.sleep(0.3)
            drv.press("ret", wait=0.6)
        drv.mark("boot_start")
        time.sleep(1.5)

        # ---- 2. Wait for the real login screen ----
        login_start = time.time()
        login_ok = False
        last_text = ""
        while time.time() - login_start < 200:
            png, _ = drv.screendump("logincheck")
            text = drv.crop_ocr(png, (450, 250, 1470, 880)) if png else ""
            last_text = text
            low = text.lower()
            if ("password" in low and ("sign in" in low or "user" in low)
                    and "grub" not in low and "command line" not in low):
                login_ok = True
                break
            time.sleep(0.8)
        if not login_ok:
            log("login OCR last: %s" % last_text[:250])
            raise RuntimeError("login screen was not detected")
        log("login screen detected after %.1fs" % (time.time() - login_start))
        shutil.copyfile(OUT / "logincheck.png", OUT / "login_detect.png")
        drv.mark("login_visible")
        time.sleep(4.2)

        # ---- 3. Log in as the live user (vanta / live) ----
        drv.click(960, 615, settle=0.4)
        time.sleep(0.3)
        drv.type_text("vanta")
        time.sleep(0.5)
        drv.click(960, 701, settle=0.4)
        time.sleep(0.3)
        drv.type_text("live")
        time.sleep(0.6)
        drv.screendump("login_filled")
        drv.click(960, 787, settle=0.2)
        drv.mark("login_submit")
        time.sleep(0.8)

        # ---- 4. Wait for the real Vanta desktop, then let it settle ----
        desk_start = time.time()
        desk_ok = False
        last_text = ""
        while time.time() - desk_start < 150:
            png, _ = drv.screendump("deskcheck")
            text = drv.crop_ocr(png, (780, 400, 1720, 800)) if png else ""
            last_text = text
            low = text.lower()
            if ("yours" in low or "debian" in low or "dark" in low) and "grub" not in low:
                desk_ok = True
                break
            time.sleep(1.0)
        if not desk_ok:
            log("desktop OCR last: %s" % last_text[:250])
            raise RuntimeError("vanta desktop was not detected")
        log("vanta desktop detected after %.1fs" % (time.time() - desk_start))
        shutil.copyfile(OUT / "deskcheck.png", OUT / "desktop_detect.png")
        drv.mark("desktop_ready")
        time.sleep(1.2)
        drv.move_to(1500, 860, steps=18, duration=0.7)
        time.sleep(0.4)

        # ---- 5. Open Vanta Look with KRunner ----
        look_ok = False
        for attempt in range(3):
            drv.send_key(["alt", "f2"], 70)
            time.sleep(1.1)
            drv.type_text("vanta-look gui")
            time.sleep(0.9)
            png, ktext = drv.screendump("krunner_look")
            log("KRunner look OCR: %s" % ktext[:120].replace("\n", " "))
            if "vanta" in ktext.lower() or "look" in ktext.lower():
                look_ok = True
                break
            drv.press("esc", wait=0.4)
            time.sleep(0.6)
        if not look_ok:
            raise RuntimeError("KRunner did not accept vanta-look text")
        drv.press("ret", wait=0.2)
        drv.mark("look_cmd")
        found = False
        text = ""
        t0 = time.time()
        while time.time() - t0 < 25:
            time.sleep(0.5)
            png, _ = drv.screendump("lookcheck")
            text = drv.crop_ocr(png, (500, 130, 1420, 880)) if png else ""
            if any(k in text for k in ("look preset", "make vanta yours", "vanta preset", "vanta look")):
                found = True
                break
        if not found:
            log("look OCR last: %s" % text[:250])
            raise RuntimeError("vanta look window was not detected")
        log("look window detected after %.1fs: %s" % (time.time() - t0, text[:160]))
        shutil.copyfile(OUT / "lookcheck.png", OUT / "look_open.png")
        drv.mark("look_open")
        time.sleep(2.0)

        # ---- 6. Switch presets with the real Look preset dropdown ----
        combo = (962, 387)
        for preset_name, steps in (
            ("preset_cyber", 1),
            ("preset_amethyst", 2),
            ("preset_light", 3),
            ("preset_dark", 0),
        ):
            drv.click(combo[0], combo[1], settle=0.5)
            time.sleep(0.7)
            drv.press("home", wait=0.25)
            for _ in range(steps):
                drv.press("down", wait=0.25)
            drv.press("ret", wait=0.4)
            time.sleep(0.6)
            drv.click(960, 170, settle=0.3)
            time.sleep(2.0)
            drv.screendump(preset_name)
            drv.mark(preset_name)

        # Close Vanta Look with the real close shortcut.
        drv.send_key(["alt", "f4"], 70)
        time.sleep(1.8)
        drv.mark("look_closed")
        drv.screendump("check")
        shutil.copyfile(OUT / "check.png", OUT / "after_look.png")

        # ---- 7. Open Vanta Apps with KRunner ----
        app_ok = False
        for attempt in range(3):
            drv.send_key(["alt", "f2"], 70)
            time.sleep(1.1)
            drv.type_text("vanta-apps")
            time.sleep(0.9)
            png, ktext = drv.screendump("krunner_apps")
            log("KRunner apps OCR: %s" % ktext[:120].replace("\n", " "))
            if "vanta" in ktext.lower():
                app_ok = True
                break
            drv.press("esc", wait=0.4)
            time.sleep(0.6)
        if not app_ok:
            raise RuntimeError("KRunner did not accept vanta-apps text")
        drv.press("ret", wait=0.2)
        drv.mark("apps_cmd")
        found = False
        text = ""
        t0 = time.time()
        while time.time() - t0 < 20:
            time.sleep(0.5)
            png, _ = drv.screendump("appscheck")
            text = drv.crop_ocr(png, (520, 100, 1470, 1000)) if png else ""
            if any(k in text for k in ("install common windows apps", "windows apps", "vanta apps")):
                found = True
                break
        if not found:
            log("apps OCR last: %s" % text[:250])
            raise RuntimeError("vanta apps window was not detected")
        log("vanta apps window detected after %.1fs" % (time.time() - t0))
        shutil.copyfile(OUT / "appscheck.png", OUT / "apps_open.png")
        drv.mark("apps_open")
        time.sleep(1.0)

        # ---- 8. Find the real 7-Zip Install button on screen and click it ----
        app_png = OUT / "apps_open.png"
        cx, cy = None, None
        try:
            r = subprocess.run(["tesseract", str(app_png), "stdout", "--psm", "3", "tsv"],
                               stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, timeout=45)
            words = []
            for ln in r.stdout.splitlines()[1:]:
                p = ln.split("	")
                if len(p) >= 12:
                    try:
                        words.append((p[11].strip().lower(), int(p[6]), int(p[7]), int(p[8]), int(p[9])))
                    except ValueError:
                        pass
            rows = [w for w in words if w[0].startswith("7-zip") or w[0].startswith("7zip") or w[0].startswith("7~zip")]
            inst = [w for w in words if w[0].startswith("install") and w[1] > 1000]
            for rw in rows:
                cands = [w for w in inst if abs(w[2] - rw[2]) < 50]
                if cands:
                    w = cands[0]
                    cx, cy = w[1] + w[3] // 2, w[2] + w[4] // 2
                    break
        except Exception as exc:
            log("install button OCR failed: %s" % exc)
        log("7-Zip Install button at %s,%s" % (cx, cy))
        if cx is None:
            cx, cy = 1297, 500
        drv.click(cx, cy, settle=0.45)
        drv.mark("install_click")
        time.sleep(2.5)
        png, _ = drv.screendump("appscheck")
        status_box = (520, 760, 1450, 835)
        stat_text = drv.crop_ocr(png, status_box) if png else ""
        log("after install click status crop: %s" % stat_text[:220])
        start = time.time()
        done = False
        last_text = stat_text
        while time.time() - start < 600:
            low = last_text.lower()
            if ("finished" in low) or ("is installed" in low) or ("done:" in low):
                done = True
                break
            drv.move_to(1480 + (12 if int(time.time()) % 2 else 0), 880, steps=2, duration=0.12)
            time.sleep(4.0)
            png, _ = drv.screendump("appscheck")
            last_text = drv.crop_ocr(png, status_box) if png else ""
            log("install wait %.0fs: %s" % (time.time() - start, last_text[:160]))
        low = last_text.lower()
        if ("finished" in low) or ("is installed" in low) or ("done:" in low):
            done = True
        shutil.copyfile(OUT / "appscheck.png", OUT / "install_state.png")
        if done:
            log("7-Zip install reported done after %.1fs: %s" % (time.time() - start, last_text[-220:]))
        else:
            drv.errors.append("7-Zip install completion was not detected")
            log("7-Zip install not detected; last status: %s" % last_text[-250:])
        drv.mark("install_done")
        time.sleep(3.0)

        # Close Vanta Apps with the real close shortcut.
        drv.send_key(["alt", "f4"], 70)
        time.sleep(1.8)
        drv.mark("apps_closed")

        # Make a small test archive, then open it with 7-Zip File Manager in a
        # fresh Wine prefix built from the installed 7-Zip folder.
        tcmd = ("python3 -m zipfile -c /home/vanta/.wine/drive_c/vanta-demo.zip /etc/hostname; echo STEP_ZIP; "
                "rm -rf /home/vanta/w2; WINEPREFIX=/home/vanta/w2 WINEDLLOVERRIDES=\"mscoree,mshtml=\" timeout 120 wine reg add 'HKCU\\Software\\Wine' /v Version /t REG_SZ /d win10 /f >/tmp/wineboot.log 2>&1; echo STEP_BOOT; "
                "mkdir -p \"/home/vanta/w2/drive_c/Program Files\"; cp -r \"/home/vanta/.wine/drive_c/Program Files/7-Zip\" \"/home/vanta/w2/drive_c/Program Files/\"; "
                "cp /home/vanta/.wine/drive_c/vanta-demo.zip /home/vanta/w2/drive_c/; echo STEP_COPY; "
                "WINEPREFIX=/home/vanta/w2 nohup wine 'C:/Program Files/7-Zip/7zFM.exe' 'C:/vanta-demo.zip' >/tmp/7z.log 2>&1 & echo STEP_RUN; "
                "for i in $(seq 150); do xdotool search --name '7-Zip' >/dev/null && exit; sleep 1; done; cat /tmp/wineboot.log /tmp/7z.log | tail -n 20")
        # ---- 9. Open the installed 7-Zip in a terminal window ----
        drv.send_key(["alt", "f2"], 70)
        time.sleep(1.1)
        drv.type_text("konsole")
        time.sleep(0.9)
        drv.press("ret", wait=0.2)
        time.sleep(1.0)
        for _try in range(12):
            time.sleep(0.6)
            png, ttext = drv.screendump("termcheck")
            if "vanta@vanta" in ttext.lower():
                break
        drv.click(960, 560)
        time.sleep(0.5)
        drv.type_text(tcmd)
        drv.press("ret", wait=0.2)
        drv.mark("7zip_cmd")
        time.sleep(3.0)
        zfound = False
        start = time.time()
        last_text = ""
        while time.time() - start < 200:
            png, text = drv.screendump("7zipcheck")
            last_text = text
            low = text.lower()
            if (("7-zip" in low) or ("7zfm" in low) or ("7z2ip" in low)) or (("extract" in low) and ("copy" in low) and ("favorites" in low)):
                zfound = True
                log("7-Zip window detected after %.1fs: %s" % (time.time() - start, text[:200]))
                break
            time.sleep(1.0)
        shutil.copyfile(OUT / "7zipcheck.png", OUT / "7zip_open.png")
        if not zfound:
            drv.errors.append("7-Zip window was not detected")
            log("7-Zip window not detected; last OCR: %s" % last_text[:250])
        else:
            drv.mark("7zip_open")
        time.sleep(7.0)
        drv.screendump("7zip_hold")

        # ---- 10. Close 7-Zip and end on the Vanta desktop ----
        drv.send_key(["alt", "f4"], 70)
        time.sleep(2.5)
        drv.send_key(["alt", "f4"], 70)
        time.sleep(2.5)
        drv.move_to(1680, 860, steps=16, duration=0.6)
        time.sleep(0.6)
        drv.mark("final_start")
        drv.screendump("final")
        time.sleep(9.0)
        drv.mark("end")
        drv.screendump("final_end")
    except Exception as exc:
        error = str(exc)
        log("ERROR: %s" % error)
        drv.errors.append(error)
        try:
            drv.screendump("error_state")
        except Exception:
            pass
    finally:
        end_epoch = time.time()
        try:
            if ff.poll() is None:
                ff.stdin.write(b"q")
                ff.stdin.flush()
                try:
                    ff.wait(timeout=12)
                except subprocess.TimeoutExpired:
                    ff.kill()
        except Exception as exc:
            log("ffmpeg stop: %s" % exc)
        try:
            qmp.quit()
        except Exception:
            pass
        try:
            qemu.wait(timeout=8)
        except Exception:
            qemu.kill()
        try:
            viewer.kill()
        except Exception:
            pass
        try:
            xvfb.kill()
        except Exception:
            pass
        timeline = {
            "qemu_start": T0,
            "record_start": rec_start,
            "record_end": end_epoch,
            "events": drv.events,
            "errors": drv.errors,
            "title": title,
        }
        (OUT / "timeline.json").write_text(json.dumps(timeline, indent=2))
        log("capture size %s bytes, wav %s bytes" % (
            capture.stat().st_size if capture.exists() else 0,
            audio.stat().st_size if audio.exists() else 0))
        log("events: %s" % json.dumps(drv.events))
        if error:
            raise SystemExit("recording failed: " + error)


if __name__ == "__main__":
    main()
