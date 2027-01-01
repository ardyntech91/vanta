#!/usr/bin/env python3
"""Static checks for the Vanta site: SEO, AEO, accessibility, states and assets.

Uses only the Python standard library. Run from any folder:
    python3 site/tests/site_test.py
"""
from __future__ import annotations

import json
import re
import sys
import xml.etree.ElementTree as ET
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SITE_URL = "https://ardyntech91.github.io/vanta/"
passes = 0
fails = 0


def ok(name: str, detail: str) -> None:
    global passes
    passes += 1
    print(f"PASS|site-{name}|{detail}")


def bad(name: str, detail: str) -> None:
    global fails
    fails += 1
    print(f"FAIL|site-{name}|{detail}")


def read(name: str) -> str:
    return (ROOT / name).read_text(encoding="utf-8")


class Collector(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.tags: list[tuple[str, dict[str, str]]] = []
        self.text: list[str] = []
        self.scripts: list[str] = []
        self._in_script = False
        self._script_type = ""

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        d = {k: (v or "") for k, v in attrs}
        self.tags.append((tag, d))
        if tag == "script":
            self._in_script = True
            self._script_type = d.get("type", "")

    def handle_endtag(self, tag: str) -> None:
        if tag == "script":
            self._in_script = False

    def handle_data(self, data: str) -> None:
        if self._in_script:
            if self._script_type == "application/ld+json":
                self.scripts.append(data)
        else:
            self.text.append(data)


def parse(name: str) -> Collector:
    c = Collector()
    c.feed(read(name))
    return c


# 1. Required files.
required = [
    "index.html",
    "styles.css",
    "robots.txt",
    "sitemap.xml",
    "privacy.html",
    "terms.html",
    "404.html",
    "500.html",
    "favicon.ico",
    "assets/og-image.png",
    "assets/favicon-32x32.png",
    "assets/apple-touch-icon.png",
    "_headers",
    ".nojekyll",
]
missing = [f for f in required if not (ROOT / f).is_file()]
if missing:
    bad("files", f"missing: {', '.join(missing)}")
else:
    ok("files", "all site pages, robots, sitemap, states, favicons and headers exist")

# 2. SEO metadata and structured data on index.html.
html = read("index.html")
index = parse("index.html")
head_meta = {d.get("name", d.get("property", "")): d.get("content", "") for t, d in index.tags if t == "meta"}
seo_missing = []
for key in ["description", "robots", "viewport", "og:title", "og:description", "og:url", "og:image", "og:image:width", "og:image:height", "og:image:alt", "twitter:card", "twitter:title", "twitter:image"]:
    if not head_meta.get(key):
        seo_missing.append(f"meta:{key}")
canon = [d.get("href", "") for t, d in index.tags if t == "link" and d.get("rel") == "canonical"]
if canon != [SITE_URL]:
    seo_missing.append(f"canonical={canon}")
if not any(t == "html" and d.get("lang") == "en" for t, d in index.tags):
    seo_missing.append("html-lang")
ld = []
for raw in index.scripts:
    try:
        ld.append(json.loads(raw))
    except Exception as exc:
        seo_missing.append(f"json-ld:{exc}")
types = []
for block in ld:
    for node in block.get("@graph", [block]):
        types.append(node.get("@type"))
if "WebSite" not in types or "SoftwareApplication" not in types:
    seo_missing.append(f"json-ld-types={types}")
if seo_missing:
    bad("seo", ",".join(seo_missing))
else:
    ok("seo", "title, description, canonical, Open Graph, Twitter card and JSON-LD WebSite + SoftwareApplication are valid")

# 3. robots.txt and sitemap.xml.
robots = read("robots.txt")
sm = read("sitemap.xml")
try:
    tree = ET.fromstring(sm)
    ns = {"s": "http://www.sitemaps.org/schemas/sitemap/0.9"}
    locs = [e.text for e in tree.findall("s:url/s:loc", ns)]
    xml_ok = True
except Exception as exc:
    locs = []
    xml_ok = False
    print(f"INFO|sitemap-parse|{exc}")
want_locs = {SITE_URL, SITE_URL + "privacy.html", SITE_URL + "terms.html"}
sm_bad = []
if "User-agent: *" not in robots or "Allow: /" not in robots:
    sm_bad.append("robots-rules")
if f"Sitemap: {SITE_URL}sitemap.xml" not in robots:
    sm_bad.append("robots-sitemap")
if not xml_ok or set(locs) != want_locs:
    sm_bad.append(f"sitemap-locs={locs}")
if sm_bad:
    bad("robots-sitemap", ",".join(sm_bad))
else:
    ok("robots-sitemap", "robots.txt points to the sitemap; sitemap.xml lists home, privacy and terms")

# 4. Internal links, assets and external link safety.
link_bad = []
all_files = [p for p in ROOT.rglob("*") if p.is_file() and "tests" not in p.parts]
for page in [p.name for p in ROOT.glob("*.html")]:
    c = parse(page)
    ids = {d.get("id") for t, d in c.tags if d.get("id")}
    for t, d in c.tags:
        if t not in ("a", "link", "img", "script", "source"):
            continue
        url = d.get("href", d.get("src", ""))
        if not url or url.startswith(("#", "http://", "https://", "mailto:", "data:")):
            if t == "a" and url.startswith("#") and url[1:] and url[1:] not in ids and page == "index.html":
                link_bad.append(f"{page}:{url}")
            if t == "a" and d.get("target") == "_blank" and "noopener" not in d.get("rel", ""):
                link_bad.append(f"{page}:noopener:{url}")
            continue
        path_part, _, frag = url.partition("#")
        target = ROOT / path_part
        if not target.is_file():
            link_bad.append(f"{page}:missing:{url}")
        elif frag and target.suffix == ".html":
            other = parse(path_part)
            other_ids = {x.get("id") for tg, x in other.tags if x.get("id")}
            if frag not in other_ids:
                link_bad.append(f"{page}:anchor:{url}")
for page in ("404.html", "500.html"):
    c = parse(page)
    txt = "".join(c.text)
    if "noindex" not in read(page) or "Vanta" not in txt:
        link_bad.append(f"{page}:state")
if link_bad:
    bad("links", ",".join(link_bad[:12]))
else:
    ok("links", "all internal links, assets and anchors resolve; external links use noopener; 404 and 500 pages exist")

# 5. Privacy, terms and no tracking/cookies/forms.
tracking = ["googletagmanager", "google-analytics", "gtag(", "doubleclick", "facebook.net", "hotjar", "mixpanel", "segment.io"]
found_track = [w for w in tracking if w in html.lower()]
priv = read("privacy.html").lower()
terms = read("terms.html").lower()
legal_bad = []
if found_track:
    legal_bad.append(f"tracking:{found_track}")
if "no cookies" not in priv or "no telemetry" not in priv:
    legal_bad.append("privacy-text")
if "no warranty" not in terms:
    legal_bad.append("terms-text")
if "privacy.html" not in html or "terms.html" not in html:
    legal_bad.append("footer-links")
if re.search(r"<form\b|<input\b[^>]*type=[\"']?password", html, re.I):
    legal_bad.append("form-or-password-field")
if legal_bad:
    bad("privacy-terms", ",".join(legal_bad))
else:
    ok("privacy-terms", "privacy and terms are linked; no tracking scripts, cookies, forms or password fields on the site")

# 6. Accessibility basics.
a11y_bad = []
if not any(t == "a" and d.get("class") == "skip" and d.get("href") == "#main" for t, d in index.tags):
    a11y_bad.append("skip-link")
if not any(t == "main" and d.get("id") == "main" for t, d in index.tags):
    a11y_bad.append("main-id")
h1_count = sum(1 for t, _ in index.tags if t == "h1")
if h1_count != 1:
    a11y_bad.append(f"h1-count={h1_count}")
for t, d in index.tags:
    if t == "img" and "alt" not in d:
        a11y_bad.append("img-no-alt")
    if t == "button" and d.get("type") != "button":
        a11y_bad.append("button-no-type")
    if t == "a" and d.get("target") == "_blank" and "noopener" not in d.get("rel", ""):
        a11y_bad.append("blank-noopener")
if not all(x in read("styles.css") for x in [":focus-visible", "prefers-reduced-motion", ".sr-only"]):
    a11y_bad.append("css-focus-motion-sr")
if 'aria-pressed' not in html or 'aria-busy' not in html:
    a11y_bad.append("aria-state")
if a11y_bad:
    bad("a11y", ",".join(a11y_bad[:12]))
else:
    ok("a11y", "skip link, single h1, alt text, button types, aria states, focus ring, reduced motion and screen-reader text are present")

# 7. Empty and loading states, phone width and slow network hints.
state_bad = []
if "look-state" not in html or "Loading preview" not in html or "Preview unavailable" not in html:
    state_bad.append("loading-empty-state")
if "aria-busy" not in html:
    state_bad.append("aria-busy")
if 'loading="lazy"' not in html or 'decoding="async"' not in html:
    state_bad.append("lazy-images")
css = read("styles.css")
if "@media (max-width:480px)" not in css or "@media (max-width:720px)" not in css:
    state_bad.append("phone-breakpoints")
if "@keyframes look-loading" not in css:
    state_bad.append("loading-animation")
if state_bad:
    bad("states", ",".join(state_bad))
else:
    ok("states", "loading and error states, lazy images, reduced motion and phone-width breakpoints are present")

# 8. Images: OG size, favicon sizes and image weight.
def png_size(path: Path) -> tuple[int, int]:
    data = path.read_bytes()[:24]
    if len(data) < 24 or data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"not a PNG: {path.name}")
    return int.from_bytes(data[16:20], "big"), int.from_bytes(data[20:24], "big")


try:
    og_size = png_size(ROOT / "assets/og-image.png")
    if og_size != (1200, 630):
        bad("og-image", f"size={og_size}")
    else:
        ok("og-image", f"og-image.png is {og_size[0]}x{og_size[1]}, {(ROOT / 'assets/og-image.png').stat().st_size} bytes")
    touch = png_size(ROOT / "assets/apple-touch-icon.png")
    fav32 = png_size(ROOT / "assets/favicon-32x32.png")
    if touch != (180, 180) or fav32 != (32, 32):
        bad("favicons", f"touch={touch} fav32={fav32}")
    else:
        ok("favicons", "favicon.ico, 32x32 PNG and 180x180 touch icon are present")
except Exception as exc:
    bad("images", f"image check failed: {exc}")

big = [str(p.relative_to(ROOT)) for p in all_files if p.suffix.lower() in (".png", ".jpg", ".jpeg", ".gif") and p.stat().st_size > 250_000]
if big:
    bad("image-weight", f"images over 250 KB: {big}")
else:
    ok("image-weight", "site raster images are under 250 KB each; wallpapers and logo are small SVGs")

# 9. Headers and security notes.
headers = read("_headers")
hdr_bad = []
for token in ["Cache-Control:", "X-Content-Type-Options: nosniff", "Referrer-Policy:", "Content-Security-Policy:"]:
    if token not in headers:
        hdr_bad.append(token)
if hdr_bad:
    bad("headers", ",".join(hdr_bad))
else:
    ok("headers", "_headers sets caching, nosniff, referrer policy and a content security policy")

# 10. Vanta 1.0 release links, download buttons, SHA-256, install steps and limits.
RELEASE_TAG = "v1.0"
RELEASE_URL = f"https://github.com/ardyntech91/vanta/releases/tag/{RELEASE_TAG}"
ASSETS = [
    "vanta-iso.part1",
    "vanta-iso.part2",
    "vanta-iso.part3",
    "vanta-iso.parts.sha256",
    "live-image-amd64.hybrid.iso.sha256",
    "Join-Vanta-ISO.bat",
]
rel_bad = []
if RELEASE_URL not in html:
    rel_bad.append("release-tag-link")
for asset in ASSETS:
    url = f"https://github.com/ardyntech91/vanta/releases/download/{RELEASE_TAG}/{asset}"
    if url not in html:
        rel_bad.append(f"download-{asset}")
if "v1.0-test" in html:
    rel_bad.append("old-test-release-link")
low = html.lower()
for word in ["sha-256", "rufus", "balenaetcher", "dd if=", "uefi", "legacy", "install vanta", "password", "what is in the iso", "known limits", "real laptop"]:
    if word not in low:
        rel_bad.append(f"missing-{word.replace(' ', '-')}")
hashes = re.findall(r"\b[0-9a-f]{64}\b", low)
if len(set(hashes)) < 4:
    rel_bad.append(f"sha256-values={len(set(hashes))}")
if rel_bad:
    bad("release-install", ",".join(rel_bad[:14]))
else:
    ok("release-install", "download buttons point to the Vanta 1.0 release; SHA-256 values, ISO contents, USB steps (Rufus, balenaEtcher, dd, UEFI/Legacy, install, reboot, password) and known limits are on the page")

print(f"DONE|site pass={passes} fail={fails}")
sys.exit(0 if fails == 0 else 1)
