# Vanta

Vanta is Tarik's custom Linux operating system. It starts from Debian 13 (trixie) with the KDE Plasma desktop, then adds a dark violet-and-cyan look and Vanta defaults.

**Phase 1 status:** the build recipe, branding files and test plan are written. **The ISO has not been built or tested yet.** GitHub Actions builds it for free in the cloud. See [docs/BUILD.md](docs/BUILD.md).

## Start here

| Read this | Why |
|---|---|
| [docs/DESIGN.md](docs/DESIGN.md) | The Vanta look, and what KDE can already change |
| [docs/WINDOWS-APPS.md](docs/WINDOWS-APPS.md) | Windows apps, and what Rust can and cannot do |
| [docs/BUILD.md](docs/BUILD.md) | How the ISO is built, step by step |
| [docs/TEST-PLAN.md](docs/TEST-PLAN.md) | How to test the ISO safely in a virtual machine |

## What is in this project

| Path | What it is |
|---|---|
| `vanta/auto/config` | live-build settings: Debian 13, 64-bit PC, KDE, boot as live user `vanta` |
| `vanta/config/package-lists/vanta.list.chroot` | The programs in the live system, all from Debian's official repositories |
| `vanta/config/includes.chroot/usr/share/backgrounds/vanta/` | Vanta wallpaper (SVG is the editable source; the PNG for the desktop is rendered at build time) |
| `vanta/config/includes.chroot/usr/share/pixmaps/vanta-logo.svg` | Vanta logo (SVG source) |
| `vanta/config/includes.chroot/usr/share/color-schemes/VantaDark.colors` | "Vanta Dark" colour scheme |
| `vanta/config/includes.chroot/usr/local/bin/vanta-first-run` | Applies the default colours and wallpaper once, on first login |
| `build-iso.sh` | Builds the ISO on a Debian 13 or Ubuntu 24.04+ computer |
| `.github/workflows/build-iso.yml` | Builds the ISO for free on GitHub, with no Linux computer needed |
| `tools/render-assets.sh` | Renders the SVG artwork to PNG with `rsvg-convert` (runs in the build) |
| `tools/make-wallpaper.py` | Fallback wallpaper generator (needs Python and Pillow) |

## Ground rules

- Zero budget. Only free and open-source software from official sources.
- No telemetry, no unknown scripts, no copied Windows artwork or code.
- The ISO is unsigned until Phase 5. Only keep an ISO that you built yourself.

## The default wallpaper

![Vanta default wallpaper](vanta/config/includes.chroot/usr/share/backgrounds/vanta/vanta-wallpaper.svg)
