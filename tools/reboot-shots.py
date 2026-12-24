#!/usr/bin/env python3
"""Helpers for the installed-system reboot test.

Usage:
  reboot-shots.py stats <image>
  reboot-shots.py pick-splash <phase_dir> <out_dir> <tag> <vanta|plain>
  reboot-shots.py finalize <out_dir>

The stats code works on the QEMU screenshots without any extra tools except
Pillow. pick-splash looks at the early boot frames taken by the host every
second, selects the real boot splash frame, and writes the result file.
"""
import glob
import os
import shutil
import sys


def load_image(path):
    from PIL import Image
    return Image.open(path).convert("RGB")


def pixels(im):
    return list(im.get_flattened_data()) if hasattr(im, "get_flattened_data") else list(im.getdata())


def stats(path):
    src = load_image(path)
    ow, oh = src.size
    im = src.resize((160, 90))
    px = pixels(im)
    n = len(px)
    bright = sum(1 for r, g, b in px if r + g + b > 180) / n
    sat = sum(1 for r, g, b in px if max(r, g, b) > 90 and max(r, g, b) - min(r, g, b) > 45) / n
    violet = sum(1 for r, g, b in px if b > 110 and b > g + 25 and r > 40) / n
    cyan = sum(1 for r, g, b in px if g > 110 and b > 110 and r < g - 30) / n
    white = sum(1 for r, g, b in px if r > 200 and g > 200 and b > 200) / n
    w, h = im.size
    reg = im.crop((int(w * 0.35), int(h * 0.25), int(w * 0.65), int(h * 0.52)))
    rpx = pixels(reg)
    cbright = sum(1 for r, g, b in rpx if r + g + b > 180) / max(1, len(rpx))
    return {
        "bright": bright,
        "sat": sat,
        "violet": violet,
        "cyan": cyan,
        "white": white,
        "center_bright": cbright,
        "width": ow,
        "height": oh,
        "bytes": os.path.getsize(path),
    }


def is_vanta_splash(st):
    return (
        st["white"] <= 0.0015
        and 0.008 <= st["violet"] <= 0.030
        and 0.008 <= st["sat"] <= 0.030
        and 0.008 <= st["bright"] <= 0.030
        and st["cyan"] <= 0.004
    )


def cmd_stats(path):
    st = stats(path)
    for k in ("bright", "sat", "violet", "cyan", "white", "width", "height", "bytes"):
        print("%s=%s" % (k, (("%.4f" % st[k]) if isinstance(st[k], float) else st[k])))


def cmd_pick_splash(phase_dir, out_dir, tag, mode):
    files = sorted(glob.glob(os.path.join(phase_dir, "early-*.png")))
    result = os.path.join(out_dir, "splash-%s.result" % tag)
    target = os.path.join(out_dir, "req-reboot-%s-splash.png" % tag)
    if not files:
        msg = "no early boot screenshots were saved"
        open(result, "w").write("FAIL|reboot-%s-splash|%s\n" % (tag, msg))
        print(msg)
        return 1
    framed = []
    for f in files:
        try:
            framed.append((f, stats(f)))
        except Exception:
            continue
    vanta = [(f, st) for f, st in framed if is_vanta_splash(st)]
    if mode == "vanta":
        if not vanta:
            msg = "no Vanta boot splash frame found in %d early screenshots" % len(framed)
            open(result, "w").write("FAIL|reboot-%s-splash|%s\n" % (tag, msg))
            print(msg)
            return 1
        best = max(vanta, key=lambda x: x[1]["center_bright"])
        shutil.copyfile(best[0], target)
        st = best[1]
        msg = "selected %s from %d early frames: violet=%.3f cyan=%.3f bright=%.3f (real Vanta boot splash)" % (
            os.path.basename(best[0]), len(framed), st["violet"], st["cyan"], st["bright"])
        open(result, "w").write("PASS|reboot-%s-splash|%s\n" % (tag, msg))
        print(msg)
        return 0

    # plain / text boot: there must be no Vanta graphical boot splash.
    if vanta:
        msg = "found %d Vanta boot splash frame(s) even though branding is off/plain" % len(vanta)
        open(result, "w").write("FAIL|reboot-%s-splash|%s\n" % (tag, msg))
        print(msg)
        return 1
    # Pick a frame after the boot menu that shows the plain text boot screen.
    # GRUB/ISOLINUX frames are bright (> 0.04); desktop frames are bright too.
    text_frames = []
    for f, st in framed:
        # Exclude the bright boot menu, the colourful KDE startup splash
        # (violet glow), the Vanta splash and the bright desktop.
        if st["bright"] < 0.04 and st["violet"] < 0.002 and st["cyan"] < 0.002:
            text_frames.append((f, st))
    chosen = None
    # Prefer a frame with visible console text (white text on dark background).
    text_frames_sorted = sorted(text_frames, key=lambda x: x[1]["white"], reverse=True)
    for f, st in text_frames_sorted:
        if st["white"] >= 0.0002:
            chosen = (f, st)
            break
    if chosen is None and text_frames:
        # The text theme can leave a black screen; keep the real frame that
        # follows the boot menu so the artifact still shows the actual screen.
        chosen = text_frames[0]
    if chosen is None:
        chosen = framed[0]
    shutil.copyfile(chosen[0], target)
    st = chosen[1]
    msg = "selected %s from %d early frames: violet=%.3f cyan=%.3f bright=%.3f white=%.4f; no Vanta splash frame" % (
        os.path.basename(chosen[0]), len(framed), st["violet"], st["cyan"], st["bright"], st["white"])
    open(result, "w").write("PASS|reboot-%s-splash|%s\n" % (tag, msg))
    print(msg)
    return 0


def cmd_finalize(out_dir):
    result_files = sorted(glob.glob(os.path.join(out_dir, "splash-*.result")))
    report = os.path.join(out_dir, "share", "reboot-report.txt")
    if not os.path.exists(report):
        print("Missing reboot report: %s" % report)
        return 1
    lines = open(report).read().splitlines()
    lines = [ln for ln in lines if not ln.startswith("DONE|")]
    have = set()
    for ln in lines:
        if ln.startswith(("PASS|", "FAIL|")):
            parts = ln.split("|", 2)
            if len(parts) >= 2:
                have.add(parts[1])
    for rf in result_files:
        for ln in open(rf).read().splitlines():
            if ln.startswith(("PASS|", "FAIL|")):
                name = ln.split("|", 2)[1]
                if name not in have:
                    lines.append(ln)
                    have.add(name)
    passes = sum(1 for ln in lines if ln.startswith("PASS|"))
    fails = sum(1 for ln in lines if ln.startswith("FAIL|"))
    lines.append("DONE|pass=%d fail=%d" % (passes, fails))
    open(report, "w").write("\n".join(lines) + "\n")
    print("Reboot report: %d passed, %d failed" % (passes, fails))
    return 0 if fails == 0 else 1


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    cmd = argv[1]
    if cmd == "stats":
        cmd_stats(argv[2])
        return 0
    if cmd == "pick-splash":
        return cmd_pick_splash(argv[2], argv[3], argv[4], argv[5])
    if cmd == "finalize":
        return cmd_finalize(argv[2])
    print("Unknown command: %s" % cmd)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
