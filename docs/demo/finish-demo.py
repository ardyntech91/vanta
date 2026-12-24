#!/usr/bin/env python3
"""Make the final Vanta demo MP4 from the real VM recording.

- cuts the start to the boot splash
- burns short plain captions bottom-centre (from the recorded timeline)
- keeps the real QEMU login sound, normalised to about -14 LUFS
- encodes 1920x1080, 30 fps, H.264 yuv420p, AAC stereo 48 kHz
- extracts 8 full-resolution stills and contact sheets
- runs ffprobe and stream checks
"""
import json
import re
import subprocess
import sys
import wave
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT = Path(sys.argv[1]).resolve()
CAPTURE = OUT / "capture.mkv"
WAV = OUT / "qemu-audio.wav"
TIMELINE = OUT / "timeline.json"
FINAL = OUT / "vanta-demo.mp4"
STILLS = OUT / "stills"
SHEETS = OUT / "sheets"
FRAMES = OUT / "sheetframes"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
if not Path(FONT).exists():
    FONT = subprocess.run(
        ["fc-match", "-f", "%{file}", "sans"], stdout=subprocess.PIPE, text=True
    ).stdout.strip()


def log(msg):
    print(msg, flush=True)
    with open(OUT / "finish.log", "a") as f:
        f.write(msg + "\n")


def run(cmd, check=True, capture=False):
    log("$ " + " ".join(str(c) for c in cmd))
    r = subprocess.run(cmd, stdout=subprocess.PIPE if capture else None,
                       stderr=subprocess.STDOUT if capture else None, text=True)
    if capture:
        log((r.stdout or "")[-4000:])
    if check and r.returncode != 0:
        raise SystemExit("command failed rc=%s: %s" % (r.returncode, " ".join(str(c) for c in cmd)))
    return r.stdout if capture else ""


def wav_info(path):
    try:
        with wave.open(str(path), "rb") as w:
            n = w.getnframes()
            rate = w.getframerate()
            ch = w.getnchannels()
            width = w.getsampwidth()
            raw = w.readframes(n)
        import struct
        if width == 2:
            samples = struct.unpack("<%dh" % (len(raw) // 2), raw) if raw else ()
        else:
            samples = ()
        peak = max((abs(s) for s in samples), default=0)
        rms = int((sum(s * s for s in samples) / len(samples)) ** 0.5) if samples else 0
        return {"duration": n / float(rate) if rate else 0, "rate": rate, "channels": ch,
                "width": width, "frames": n, "peak": peak, "rms": rms}
    except Exception as exc:
        return {"error": str(exc)}


def main():
    (OUT / "finish.log").write_text("")
    tl = json.loads(TIMELINE.read_text())
    ev = tl["events"]
    t0 = tl["qemu_start"]
    t_rec = tl["record_start"]
    t_end = tl["record_end"]
    log("errors from recording: %s" % tl.get("errors"))

    def et(name):
        """Event time relative to the capture start (video seconds before trim)."""
        if name not in ev:
            return None
        return ev[name] - t_rec

    boot = et("boot_start") or 0.0
    login_vis = et("login_visible")
    if login_vis is None:
        raise SystemExit("timeline has no login_visible event")
    # Start the video on the real boot splash: shortly after GRUB hands over.
    trim_start = max(0.0, boot + 1.5)
    if trim_start > login_vis - 8.0:
        trim_start = max(0.0, login_vis - 8.0)
    end_t = t_end - t_rec
    duration = end_t - trim_start
    log("timeline raw length %.1fs, trim_start %.1fs -> video %.1fs" % (end_t, trim_start, duration))
    if not (65.0 <= duration <= 125.0):
        log("WARNING: video length %.1fs outside 70-120s" % duration)

    def vt(name, default=None):
        v = et(name)
        if v is None:
            return default
        return v - trim_start

    # ---- captions (lowercase, short, plain) ----
    caps = []
    def addcap(text, start_name, end_name, start_off=0.0, end_off=0.0, start_t=None, end_t_v=None):
        s = vt(start_name) if start_name else None
        e = vt(end_name) if end_name else None
        if s is None and start_t is not None:
            s = start_t
        if e is None and end_t_v is not None:
            e = end_t_v
        if s is None or e is None:
            return
        s = max(0.0, s + start_off)
        e = min(duration, e + end_off)
        if e - s >= 0.8:
            caps.append([text, s, e])

    addcap("boot splash", None, "login_visible", start_t=0.15, end_off=-0.45)
    addcap("login", "login_visible", "login_submit", end_off=1.3)
    addcap("vanta desktop", "desktop_ready", "look_cmd", start_off=1.0, end_off=-0.15)
    addcap("vanta look", "look_open", "look_closed", start_off=-0.1, end_off=0.2)
    addcap("windows apps", "apps_open", "apps_closed", start_off=-0.1, end_off=0.1)
    if vt("7zip_open") is not None:
        addcap("7-zip on vanta", "7zip_open", "final_start", start_off=0.1, end_off=-0.25)
    else:
        addcap("7-zip on vanta", "7zip_cmd", "final_start", start_off=2.8, end_off=-0.25)
    addcap("vanta desktop", "final_start", None, start_off=0.4, end_t_v=duration - 0.05)
    # keep captions in order and without overlap
    caps.sort(key=lambda c: c[1])
    for i in range(len(caps)):
        if i + 1 < len(caps) and caps[i][2] > caps[i + 1][1] - 0.05:
            caps[i][2] = max(caps[i][1] + 0.8, caps[i + 1][1] - 0.05)
    for c in caps:
        c[1] = round(c[1], 2)
        c[2] = round(min(c[2], duration), 2)
    log("captions: %s" % json.dumps(caps))
    (OUT / "captions.json").write_text(json.dumps(caps, indent=2))

    # ---- audio: real QEMU login sound, trimmed to the video and normalised ----
    wi = wav_info(WAV)
    log("qemu audio wav: %s" % json.dumps(wi))
    wall_span = t_end - t0
    continuous = wi.get("duration", 0) >= wall_span * 0.65
    if continuous:
        audio_off = (t_rec - t0) + trim_start
        log("audio: continuous WAV, offset %.3fs" % audio_off)
    else:
        audio_off = 0.0
        log("WARNING: WAV length %.1fs is shorter than session %.1fs; using offset 0" %
            (wi.get("duration", 0), wall_span))

    # ---- burn captions and encode ----
    draw = []
    for text, s, e in caps:
        safe = text.replace("\\", "\\\\").replace(":", "\\:").replace("'", "\\'")
        draw.append(
            "drawtext=fontfile=%s:text='%s':fontsize=30:fontcolor=white:"
            "borderw=2:bordercolor=black@0.85:x=(w-text_w)/2:y=h-80:"
            "enable='between(t,%.2f,%.2f)'" % (FONT, safe, s, e)
        )
    vf = "[0:v]" + ",".join(draw) + ",fps=30,format=yuv420p[v]"
    af = (
        "[1:a]atrim=start=%.3f:duration=%.3f,asetpts=PTS-STARTPTS,"
        "apad=whole_dur=%.3f,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[a]"
        % (audio_off, duration, duration)
    )
    filter_complex = vf + ";" + af
    (OUT / "filter.txt").write_text(filter_complex + "\n")
    ff_cmd = [
        "ffmpeg", "-y", "-loglevel", "warning",
        "-ss", "%.3f" % trim_start, "-t", "%.3f" % duration, "-i", str(CAPTURE),
        "-i", str(WAV),
        "-filter_complex", filter_complex,
        "-map", "[v]", "-map", "[a]", "-t", "%.3f" % duration,
        "-r", "30", "-c:v", "libx264", "-preset", "slow", "-crf", "22",
        "-pix_fmt", "yuv420p", "-profile:v", "high", "-level", "4.0",
        "-c:a", "aac", "-b:a", "192k", "-ac", "2", "-ar", "48000",
        "-movflags", "+faststart", "-metadata", "title=Vanta demo",
        str(FINAL),
    ]
    run(ff_cmd)

    # ---- verify with ffprobe ----
    probe_raw = run(["ffprobe", "-v", "error", "-print_format", "json",
                     "-show_format", "-show_streams", str(FINAL)], capture=True)
    (OUT / "ffprobe.json").write_text(probe_raw)
    info = json.loads(probe_raw)
    v = next(s for s in info["streams"] if s["codec_type"] == "video")
    a = next((s for s in info["streams"] if s["codec_type"] == "audio"), None)
    dur = float(info["format"]["duration"])
    size = int(info["format"]["size"])
    frame_rate = v.get("avg_frame_rate", v.get("r_frame_rate", ""))
    report = {
        "duration": dur,
        "duration_text": info["format"].get("duration"),
        "size_bytes": size,
        "size_mb": round(size / 1048576.0, 2),
        "video": {"codec": v.get("codec_name"), "profile": v.get("profile"),
                  "width": v.get("width"), "height": v.get("height"),
                  "pix_fmt": v.get("pix_fmt"), "frame_rate": frame_rate,
                  "nb_frames": v.get("nb_frames")},
        "audio": None if a is None else {
            "codec": a.get("codec_name"), "channels": a.get("channels"),
            "sample_rate": a.get("sample_rate"), "profile": a.get("profile"),
            "bit_rate": a.get("bit_rate"), "duration": a.get("duration")},
        "captions": caps,
        "trim_start": trim_start,
        "audio_offset": audio_off,
        "qemu_wav": wi,
    }
    problems = []
    if (v.get("width"), v.get("height")) != (1920, 1080):
        problems.append("video is not 1920x1080")
    if v.get("codec_name") != "h264" or v.get("pix_fmt") != "yuv420p":
        problems.append("video is not H.264 yuv420p")
    if frame_rate not in ("30/1", "30"):
        # compute actual fps
        num, den = (frame_rate.split("/") + ["1"])[:2]
        fps = float(num) / float(den or 1)
        if abs(fps - 30.0) > 0.05:
            problems.append("video is not 30 fps (%s)" % frame_rate)
    if a is None or a.get("codec_name") != "aac" or a.get("channels") != 2 or a.get("sample_rate") != "48000":
        problems.append("audio is not AAC stereo 48 kHz")
    if not (70.0 <= dur <= 120.0):
        problems.append("duration %.2fs is outside 70-120s" % dur)
    if size >= 60 * 1024 * 1024:
        problems.append("size %.2f MB is not under 60 MB" % (size / 1048576.0))
    report["problems"] = problems

    # ---- loudness measurement ----
    loud = subprocess.run(
        ["ffmpeg", "-hide_banner", "-i", str(FINAL), "-af", "ebur128=peak=true", "-f", "null", "-"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    ).stdout
    (OUT / "loudness.txt").write_text(loud)
    m = re.findall(r"I:\s+(-?[0-9.]+) LUFS", loud)
    rep = {"integrated_lufs": m[-1] if m else None}
    report["loudness"] = rep
    report["has_real_audio"] = bool(wi.get("peak", 0) > 200)

    # ---- black and freeze detection (for the review) ----
    bd = subprocess.run(
        ["ffmpeg", "-hide_banner", "-i", str(FINAL), "-vf", "blackdetect=d=0.3:pix_th=0.08", "-an", "-f", "null", "-"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    ).stdout
    (OUT / "blackdetect.txt").write_text(bd)
    report["black"] = re.findall(r"black_start:([0-9.]+)\s+black_end:([0-9.]+)\s+black_duration:([0-9.]+)", bd)
    fd = subprocess.run(
        ["ffmpeg", "-hide_banner", "-i", str(FINAL), "-vf", "freezedetect=n=0.003:d=1.5", "-an", "-f", "null", "-"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    ).stdout
    (OUT / "freezedetect.txt").write_text(fd)
    report["freeze"] = re.findall(r"freeze_start: ([0-9.]+)\s+freeze_duration: ([0-9.]+)", fd)

    (OUT / "verify.json").write_text(json.dumps(report, indent=2))
    log("VERIFY: %s" % json.dumps({k: report[k] for k in ("duration", "size_mb", "video", "audio", "loudness", "problems", "has_real_audio")}))

    # ---- stills from the final video ----
    STILLS.mkdir(exist_ok=True)
    still_defs = []
    def addstill(name, t):
        if t is None:
            return
        t = max(0.3, min(duration - 0.3, t))
        still_defs.append((name, round(t, 2)))
    addstill("01-boot-splash", (vt("login_visible", 8.0) - 2.2) if vt("login_visible") else 2.0)
    addstill("02-login", vt("login_visible", 12.0) + 2.0)
    addstill("03-vanta-desktop", vt("desktop_ready", 20.0) + 3.4)
    addstill("04-vanta-look-cyber", (vt("preset_cyber") or 30.0) - 2.0)
    addstill("05-vanta-look-amethyst", (vt("preset_amethyst") or 36.0) - 2.0)
    addstill("06-vanta-look-light", (vt("preset_light") or 42.0) - 2.0)
    addstill("07-windows-apps-7zip", (vt("install_done") or 70.0) - 1.0)
    zt = vt("7zip_open")
    if zt is None:
        zt = (vt("7zip_cmd") or 80.0) + 5.0
    addstill("08-7zip-window", zt + 3.5)
    for name, t in still_defs:
        run(["ffmpeg", "-y", "-loglevel", "error", "-ss", "%.3f" % t, "-i", str(FINAL),
             "-frames:v", "1", str(STILLS / (name + ".png"))])
    (OUT / "stills.json").write_text(json.dumps(still_defs, indent=2))

    # ---- contact sheets (1 frame per second) ----
    if FRAMES.exists():
        for p in FRAMES.iterdir():
            p.unlink()
    FRAMES.mkdir(exist_ok=True)
    SHEETS.mkdir(exist_ok=True)
    run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(FINAL),
         "-vf", "fps=1,scale=384:216", str(FRAMES / "f-%04d.jpg")])
    frames = sorted(FRAMES.glob("f-*.jpg"))
    try:
        font = ImageFont.truetype(FONT, 16)
    except Exception:
        font = ImageFont.load_default()
    cols, rows = 5, 4
    per = cols * rows
    for si in range(0, len(frames), per):
        chunk = frames[si:si + per]
        sheet = Image.new("RGB", (cols * 384, rows * 216), (0, 0, 0))
        d = ImageDraw.Draw(sheet)
        for j, f in enumerate(chunk):
            im = Image.open(f).convert("RGB")
            x = (j % cols) * 384
            y = (j // cols) * 216
            sheet.paste(im, (x, y))
            label = "%ds" % (si + j + 1)
            d.rectangle([x + 2, y + 2, x + 52, y + 22], fill=(0, 0, 0))
            d.text((x + 6, y + 3), label, fill=(255, 255, 255), font=font)
        sheet.save(SHEETS / ("sheet-%02d.jpg" % (si // per + 1)), quality=88)
    log("contact sheets: %s" % sorted(p.name for p in SHEETS.glob("*.jpg")))

    if problems:
        log("PROBLEMS: %s" % problems)
        raise SystemExit("final video checks failed: " + "; ".join(problems))
    log("finish done")


if __name__ == "__main__":
    main()
