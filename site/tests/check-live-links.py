#!/usr/bin/env python3
"""Check the live Vanta download links and, when set, the live site.

Used by the scheduled uptime workflow. Uses only the Python standard library.
Exit code 0 means all checked links work. Exit code 1 means one or more failed.

Environment:
    VANTA_SITE_URL   Optional public site URL. If empty, the site check is skipped.
    GH_TOKEN / GITHUB_TOKEN   Optional GitHub token for the GitHub API check. This
                     avoids the low anonymous API rate limit in scheduled runs.
"""
from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.request

REPO = os.environ.get("VANTA_REPO", "ardyntech91/vanta")
RELEASE = os.environ.get("VANTA_RELEASE", "v1.0")
SITE = os.environ.get("VANTA_SITE_URL", "").strip()
TOKEN = (os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN") or "").strip()
UA = {"User-Agent": "VantaUptimeCheck/1.0", "Accept": "*/*"}
ASSETS = [
    "vanta-iso.part1",
    "vanta-iso.part2",
    "vanta-iso.part3",
    "vanta-iso.parts.sha256",
    "live-image-amd64.hybrid.iso.sha256",
    "Join-Vanta-ISO.bat",
]
fails = 0
passes = 0


def ok(name: str, detail: str) -> None:
    global passes
    passes += 1
    print(f"PASS|uptime-{name}|{detail}")


def bad(name: str, detail: str) -> None:
    global fails
    fails += 1
    print(f"FAIL|uptime-{name}|{detail}")


def fetch(url: str, method: str = "GET", headers: dict[str, str] | None = None, limit: int = 4096):
    all_headers = {**UA, **(headers or {})}
    if TOKEN and url.startswith("https://api.github.com/"):
        all_headers["Authorization"] = f"Bearer {TOKEN}"
    req = urllib.request.Request(url, method=method, headers=all_headers)
    return urllib.request.urlopen(req, timeout=45)


def check_download(name: str, url: str) -> None:
    try:
        with fetch(url, headers={"Range": "bytes=0-0"}) as r:
            status = getattr(r, "status", 200)
            data = r.read(2048)
            if status in (200, 206) and data:
                ok(f"download-{name}", f"HTTP {status}, first bytes are readable")
            else:
                bad(f"download-{name}", f"HTTP {status}, empty body")
    except Exception as exc:
        bad(f"download-{name}", f"{url}: {exc}")


def main() -> int:
    api = f"https://api.github.com/repos/{REPO}/releases/tags/{RELEASE}"
    try:
        with fetch(api) as r:
            release = json.loads(r.read())
        assets = {a["name"]: a for a in release.get("assets", [])}
        missing = [n for n in ASSETS if n not in assets or assets[n].get("size", 0) <= 0]
        if missing:
            bad("release-assets", f"missing or empty: {', '.join(missing)}")
        else:
            ok("release-assets", f"release {RELEASE} has all {len(ASSETS)} assets with non-zero size")
        for name in ASSETS:
            if name in assets and assets[name].get("size", 0) > 0:
                check_download(name, f"https://github.com/{REPO}/releases/download/{RELEASE}/{name}")
    except Exception as exc:
        bad("release-assets", f"could not read release {RELEASE}: {exc}")

    try:
        with fetch(f"https://api.github.com/repos/{REPO}/releases/latest") as r:
            latest = json.loads(r.read())
        if latest.get("tag_name") == RELEASE and not latest.get("prerelease") and not latest.get("draft"):
            ok("release-latest", f"latest release is {RELEASE}: {latest.get('name', '')}")
        else:
            bad("release-latest", f"latest release is {latest.get('tag_name')!r} name={latest.get('name')!r} prerelease={latest.get('prerelease')}; want {RELEASE}")
    except Exception as exc:
        bad("release-latest", f"could not read the latest release: {exc}")

    if not SITE:
        print("INFO|uptime-site|VANTA_SITE_URL is not set; site uptime check skipped. Set repository variable VANTA_SITE_URL to enable it.")
    else:
        base = SITE if SITE.endswith("/") else SITE + "/"
        checks = [
            ("home", base, "Vanta"),
            ("robots", base + "robots.txt", "Sitemap:"),
            ("sitemap", base + "sitemap.xml", "<urlset"),
            ("privacy", base + "privacy.html", "Privacy policy"),
            ("terms", base + "terms.html", "Terms of use"),
            ("og-image", base + "assets/og-image.png", ""),
        ]
        for name, url, marker in checks:
            try:
                with fetch(url) as r:
                    body = r.read(200000)
                    status = getattr(r, "status", 200)
                if status == 200 and (not marker or marker.lower() in body.decode("utf-8", "ignore").lower()):
                    ok(f"site-{name}", f"HTTP 200 and expected content at {url}")
                else:
                    bad(f"site-{name}", f"HTTP {status}, marker={marker!r} at {url}")
            except Exception as exc:
                bad(f"site-{name}", f"{url}: {exc}")
        try:
            with fetch(base) as r:
                home = r.read(500000).decode("utf-8", "ignore")
            missing_links = [n for n in ASSETS if f"releases/download/{RELEASE}/{n}" not in home]
            if missing_links:
                bad("site-download-links", f"home page does not link to: {', '.join(missing_links)}")
            else:
                ok("site-download-links", f"home page links to all {len(ASSETS)} {RELEASE} release files")
        except Exception as exc:
            bad("site-download-links", f"{base}: {exc}")

    print(f"DONE|uptime pass={passes} fail={fails}")
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
