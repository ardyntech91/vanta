#!/usr/bin/python3
"""Keep the main Firefox libraries and archives in memory.

A small prelink-style warmup for Vanta. The service starts at boot, waits a
short delay so the desktop comes up first, reads the main Firefox files into
memory and locks them with mlock(). The pages then stay resident even when the
kernel drops the page cache, so a cold Firefox start does not read them from
disk again. The process stays alive to keep the locks.
"""
import ctypes
import os
import stat
import sys
import time

DELAY = float(sys.argv[1]) if len(sys.argv) > 1 else 20.0
ROOT = "/usr/lib/firefox-esr"
FILES = [
    "libxul.so",
    "omni.ja",
    "browser/omni.ja",
    "libgkcodecs.so",
    "libmozavcodec.so",
    "libmozavutil.so",
    "libnss3.so",
    "libsoftokn3.so",
    "libfreeblpriv3.so",
    "libmozsqlite3.so",
    "liblgpllibs.so",
    "libmozsandbox.so",
    "libmozgtk.so",
    "libmozwayland.so",
    "firefox-esr",
]
STATUS = "/run/vanta-firefox-preload.status"

if DELAY > 0:
    time.sleep(DELAY)

PROT_READ = 1
MAP_PRIVATE = 2
MAP_POPULATE = 0x8000
MAP_FAILED = ctypes.c_void_p(-1).value

libc = ctypes.CDLL(None, use_errno=True)
libc.mmap.restype = ctypes.c_void_p
libc.mmap.argtypes = [
    ctypes.c_void_p,
    ctypes.c_size_t,
    ctypes.c_int,
    ctypes.c_int,
    ctypes.c_int,
    ctypes.c_long,
]
libc.mlock.restype = ctypes.c_int
libc.mlock.argtypes = [ctypes.c_void_p, ctypes.c_size_t]

locked = 0
kept = []
errors = []
for rel in FILES:
    path = os.path.join(ROOT, rel)
    try:
        st = os.stat(path)
        if not stat.S_ISREG(st.st_mode) or st.st_size <= 0:
            continue
        fd = os.open(path, os.O_RDONLY)
        addr = libc.mmap(
            None, st.st_size, PROT_READ, MAP_PRIVATE | MAP_POPULATE, fd, 0
        )
        if not addr or addr == MAP_FAILED:
            errors.append(f"{rel}: mmap errno {ctypes.get_errno()}")
            os.close(fd)
            continue
        if libc.mlock(ctypes.c_void_p(addr), st.st_size) == 0:
            locked += st.st_size
            kept.append((fd, addr, st.st_size))
        else:
            errors.append(f"{rel}: mlock errno {ctypes.get_errno()}")
            os.close(fd)
    except OSError as exc:
        errors.append(f"{rel}: {exc}")

try:
    with open(STATUS, "w", encoding="utf-8") as handle:
        handle.write(f"locked_bytes={locked}\nfiles={len(kept)}\n")
        if errors:
            handle.write("errors=" + "; ".join(errors) + "\n")
        else:
            handle.write("errors=\n")
except OSError:
    pass

# Keep the mappings and file descriptors alive so the pages stay locked.
while True:
    time.sleep(3600)
