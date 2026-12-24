#!/usr/bin/env python3
"""Make the final Vanta demo MP4 from the real VM recording."""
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
        log((r.stdout or "")[-3000:])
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
    t_rec = tl["record_start"]
    t_end = tl["record_end"]
    log("errors from recording: %s" % tl.get("errors"))

    # QEMU's WAV backend leaves the RIFF/data sizes at zero. Repair the header.
    raw = WAV.read_bytes()
    audio_src = WAV
    if len(raw) > 44 and raw[:4] == b"RIFF" and int.from_bytes(raw[4:8], "little") == 0:
        b = bytearray(raw)
        b[4:8] = (len(raw) - 8).to_bytes(4, "little")
        b[40:44] = (len(raw) - 44).to_bytes(4, "little")
        audio_src = OUT / "qemu-audio-fixed.wav"
        audio_src.write_bytes(bytes(b))
        log("repaired qemu WAV header")
    wi = wav_info(audio_src)
    log("qemu audio wav: %s" % json.dumps(wi))

    def et(name):
        v = ev.get(name)
        return None if v is None else v - t_rec

    boot = et("boot_start") or 0.0
    login_vis = et("login_visible")
    if login_vis is None:
        raise SystemExit("timeline has no login_visible event")
    end_t = t_end - t_rec
    for req in ("login_submit", "desktop_ready", "look_cmd", "look_open", "look_closed",
                "apps_cmd", "apps_open", "install_done", "apps_closed", "7zip_cmd", "final_start"):
        if et(req) is None:
            log("WARNING missing event %s" % req)

    # Real footage segments: keep the boot splash short and skip only dead waits.
    segs = []
    def add(a, b):
        a = max(0.0, a)
        b = min(end_t, b)
        if b - a > 0.2:
            segs.append([a, b])
    trim0 = boot + 5.6
    add(trim0, trim0 + 6.5)
    lsub = et("login_submit") or (login_vis + 6.0)
    add(login_vis - 0.1, lsub - 0.15)
    dk = et("desktop_ready") or (lsub + 10.0)
    lc = et("look_cmd") or (dk + 5.0)
    add(dk - 1.0, lc + 0.5)
    lop = et("look_open") or (lc + 5.0)
    lcl = et("look_closed") or (lop + 30.0)
    add(lc + 0.2, lcl + 0.6)
    ac = et("apps_cmd") or (lcl + 5.0)
    ao = et("apps_open") or (ac + 4.0)
    ic = et("install_click") or (ao + 3.0)
    idn = et("install_done") or (ao + 15.0)
    acl = et("apps_closed") or (idn + 5.0)
    add(ac + 0.2, ic + 3.0)
    add(max(ic + 3.1, idn - 1.0), acl + 0.6)
    zc = et("7zip_cmd") or (acl + 5.0)
    fs = et("final_start") or (zc + 15.0)
    zo = et("7zip_open")
    add(max(zc + 0.2, (zo - 0.3) if zo is not None else zc + 0.2), min(fs + 0.5, zo + 7.8) if zo is not None else fs + 0.5)
    add(fs + 0.2, min(end_t, fs + 6.5))
    log("segments: %s" % json.dumps([[round(a, 2), round(b, 2)] for a, b in segs]))
    out_starts = []
    cum = 0.0
    for a, b in segs:
        out_starts.append(cum)
        cum += b - a
    duration = cum
    log("timeline raw length %.1fs, video %.1fs" % (end_t, duration))
    if not (65.0 <= duration <= 125.0):
        log("WARNING: video length %.1fs outside 70-120s" % duration)

    def vt(name):
        v = et(name)
        if v is None:
            return None
        for (a, b), o in zip(segs, out_starts):
            if a - 0.02 <= v <= b + 0.02:
                return min(duration, max(0.0, o + (v - a)))
        return None

    def seg_out(i):
        return (out_starts[i], out_starts[i] + (segs[i][1] - segs[i][0]))

    caps = []
    def cap(text, s, e):
        if s is None or e is None:
            return
        s = max(0.0, s)
        e = min(duration, e)
        if e - s >= 0.8:
            caps.append([text, round(s, 2), round(e, 2)])
    cap("boot splash", 0.15, seg_out(0)[1] - 0.2)
    cap("login", vt("login_visible"), seg_out(1)[1] - 0.05)
    cap("vanta desktop", seg_out(2)[0] + 0.8, seg_out(2)[1] - 0.15)
    cap("vanta look", (vt("look_open") or seg_out(3)[0] + 2.0) - 0.1, seg_out(3)[1] - 0.2)
    cap("windows apps", (vt("apps_open") or seg_out(4)[0] + 2.0) - 0.1, seg_out(5)[1] - 0.2)
    z7 = vt("7zip_open") or ((vt("7zip_cmd") or seg_out(6)[0] + 2.0) + 2.5)
    cap("7-zip on vanta", z7 + 0.1, seg_out(6)[1] - 0.15)
    cap("vanta desktop", seg_out(7)[0] + 0.4, duration - 0.1)
    caps.sort(key=lambda c: c[1])
    for i in range(len(caps) - 1):
        if caps[i][2] > caps[i + 1][1] - 0.05:
            caps[i][2] = max(caps[i][1] + 0.8, caps[i + 1][1] - 0.05)
    for c in caps:
        c[1] = round(c[1], 2)
        c[2] = round(min(c[2], duration), 2)
    log("captions: %s" % json.dumps(caps))
    (OUT / "captions.json").write_text(json.dumps(caps, indent=2))

    # Real login sound: the first 1.2 s of the QEMU WAV holds the login sound.
    login_at = vt("login_submit")
    if login_at is None:
        login_at = seg_out(1)[1] - 0.05
    delay_ms = int(max(0.0, login_at - 0.1) * 1000)
    clip_filter = "atrim=start=0:duration=1.2,asetpts=PTS-STARTPTS,loudnorm=I=-14:TP=-1.5:LRA=11"
    clip_loud = subprocess.run(
        ["ffmpeg", "-hide_banner", "-i", str(audio_src), "-af", clip_filter + ",ebur128=peak=true", "-f", "null", "-"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    ).stdout
    (OUT / "login-sound-loudness.txt").write_text(clip_loud)
    lm = re.findall(r"I:\s+(-?[0-9.]+) LUFS", clip_loud)
    clip_lufs = lm[-1] if lm else None
    log("login sound at %.2fs, normalised clip loudness %s LUFS" % (login_at, clip_lufs))

    # Encode each real footage segment on its own to keep memory low.
    def draw_expr(text, s, e, a):
        safe = text.replace("\\", "\\\\").replace(":", "\\:").replace("'", "\\'")
        return ("drawtext=fontfile=%s:text='%s':fontsize=30:fontcolor=white:"
                "borderw=2:bordercolor=black@0.85:x=(w-text_w)/2:y=h-80:"
                "enable='between(t,%.2f,%.2f)'" % (FONT, safe, max(0.0, s - a), max(0.0, e - a)))
    seg_paths = []
    for i, (a, b) in enumerate(segs):
        filters = []
        o = out_starts[i]
        for text, s, e in caps:
            cs = max(s, o)
            ce = min(e, o + (b - a))
            if ce - cs > 0.15:
                filters.append(draw_expr(text, cs, ce, o))
        vf = ",".join(filters + ["fps=30", "format=yuv420p"])
        seg_path = OUT / ("seg-%d.mp4" % i)
        run(["ffmpeg", "-y", "-loglevel", "warning", "-ss", "%.3f" % a, "-t", "%.3f" % (b - a),
             "-i", str(CAPTURE), "-vf", vf, "-an", "-r", "30", "-c:v", "libx264",
             "-preset", "veryfast", "-crf", "20", "-pix_fmt", "yuv420p",
             "-profile:v", "high", "-level", "4.0", "-video_track_timescale", "90000", str(seg_path)])
        seg_paths.append(seg_path)
    concat_list = OUT / "concat.txt"
    concat_list.write_text("".join("file '%s'\n" % str(p) for p in seg_paths))
    base = OUT / "base.mp4"
    run(["ffmpeg", "-y", "-loglevel", "warning", "-f", "concat", "-safe", "0", "-i", str(concat_list),
         "-c", "copy", str(base)])
    af = ("[1:a]" + clip_filter + ",adelay=%d|%d,apad=whole_dur=%.3f,aresample=48000[a]"
          % (delay_ms, delay_ms, duration))
    (OUT / "filter.txt").write_text(af + "\n")
    run(["ffmpeg", "-y", "-loglevel", "warning", "-i", str(base), "-i", str(audio_src),
         "-filter_complex", af, "-map", "0:v", "-map", "[a]", "-t", "%.3f" % duration,
         "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-ac", "2", "-ar", "48000",
         "-movflags", "+faststart", "-metadata", "title=Vanta demo", str(FINAL)])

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
        "duration": dur, "duration_text": info["format"].get("duration"),
        "size_bytes": size, "size_mb": round(size / 1048576.0, 2),
        "video": {"codec": v.get("codec_name"), "profile": v.get("profile"),
                  "width": v.get("width"), "height": v.get("height"),
                  "pix_fmt": v.get("pix_fmt"), "frame_rate": frame_rate,
                  "nb_frames": v.get("nb_frames")},
        "audio": None if a is None else {
            "codec": a.get("codec_name"), "channels": a.get("channels"),
            "sample_rate": a.get("sample_rate"), "profile": a.get("profile"),
            "bit_rate": a.get("bit_rate"), "duration": a.get("duration")},
        "captions": caps, "segments": segs,
        "login_sound_at": round(login_at, 2), "login_sound_lufs": clip_lufs,
        "qemu_wav": wi,
    }
    problems = []
    if (v.get("width"), v.get("height")) != (1920, 1080):
        problems.append("video is not 1920x1080")
    if v.get("codec_name") != "h264" or v.get("pix_fmt") != "yuv420p":
        problems.append("video is not H.264 yuv420p")
    if frame_rate not in ("30/1", "30"):
        num, den = (frame_rate.split("/") + ["1"])[:2]
        if abs(float(num) / float(den or 1) - 30.0) > 0.05:
            problems.append("video is not 30 fps (%s)" % frame_rate)
    if a is None or a.get("codec_name") != "aac" or a.get("channels") != 2 or a.get("sample_rate") != "48000":
        problems.append("audio is not AAC stereo 48 kHz")
    if not (70.0 <= dur <= 120.0):
        problems.append("duration %.2fs is outside 70-120s" % dur)
    if size >= 60 * 1024 * 1024:
        problems.append("size %.2f MB is not under 60 MB" % (size / 1048576.0))
    if not wi.get("peak", 0) > 200:
        problems.append("qemu WAV has no real audio")
    report["problems"] = problems

    loud = subprocess.run(
        ["ffmpeg", "-hide_banner", "-i", str(FINAL), "-af", "ebur128=peak=true", "-f", "null", "-"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    ).stdout
    (OUT / "loudness.txt").write_text(loud)
    m = re.findall(r"I:\s+(-?[0-9.]+) LUFS", loud)
    report["loudness"] = {"integrated_lufs": m[-1] if m else None, "login_sound_lufs": clip_lufs}
    report["has_real_audio"] = bool(wi.get("peak", 0) > 200)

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

    STILLS.mkdir(exist_ok=True)
    still_defs = []
    def addstill(name, t):
        if t is None:
            return
        t = max(0.3, min(duration - 0.3, t))
        still_defs.append((name, round(t, 2)))
    addstill("01-boot-splash", seg_out(0)[1] - 1.5)
    addstill("02-login", (vt("login_visible") or 8.0) + 1.8)
    addstill("03-vanta-desktop", seg_out(2)[0] + 2.5)
    addstill("04-vanta-look-cyber", (vt("preset_cyber") or 30.0) - 0.4)
    addstill("05-vanta-look-amethyst", (vt("preset_amethyst") or 36.0) - 0.4)
    addstill("06-vanta-look-light", (vt("preset_light") or 42.0) - 0.4)
    addstill("07-windows-apps-7zip", (vt("install_done") or 70.0) - 1.0)
    zt = vt("7zip_open")
    if zt is None:
        zt = (vt("7zip_cmd") or 80.0) + 4.0
    addstill("08-7zip-window", zt + 3.0)
    for name, t in still_defs:
        run(["ffmpeg", "-y", "-loglevel", "error", "-ss", "%.3f" % t, "-i", str(FINAL),
             "-frames:v", "1", str(STILLS / (name + ".png"))])
    (OUT / "stills.json").write_text(json.dumps(still_defs, indent=2))

    if FRAMES.exists():
        for p in FRAMES.iterdir():
            p.unlink()
    FRAMES.mkdir(exist_ok=True)
    SHEETS.mkdir(exist_ok=True)
    for p in SHEETS.glob("*.jpg"):
        p.unlink()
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
