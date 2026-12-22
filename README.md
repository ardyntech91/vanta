# Vanta

Vanta is Tarik's custom Linux operating system. It starts from Debian 13 (trixie) with the KDE Plasma desktop, then adds a dark violet-and-cyan look, Vanta presets and Vanta defaults.

## Status

- **Phase 1 (recipe):** written. GitHub Actions builds the ISO for free in the cloud.
- **Phase 2 (look and defaults):** written. Four presets, the Vanta Dark global theme, Vanta panel layout, Vanta Look helper, Vanta Windows Apps helper, Wine and (build-time) Bottles.
- **Phase 3 (installer):** Calamares is included with Vanta branding, plus an installer test plan.
- **Not yet tested on screen:** no one has booted the ISO in a virtual machine yet. The first VM test will show what works. See [docs/TEST-PLAN.md](docs/TEST-PLAN.md).

## Start here

| Read this | Why |
|---|---|
| [docs/DESIGN.md](docs/DESIGN.md) | The Vanta look, presets, and how to change every part |
| [docs/WINDOWS-APPS.md](docs/WINDOWS-APPS.md) | Windows apps, Wine, Bottles, and what Rust can and cannot do |
| [docs/BUILD.md](docs/BUILD.md) | How the ISO is built, free on GitHub |
| [docs/TEST-PLAN.md](docs/TEST-PLAN.md) | Safe test in a virtual machine, 10 checks |
| [docs/INSTALLER-TEST-PLAN.md](docs/INSTALLER-TEST-PLAN.md) | Phase 3: test the installer on the virtual disk only |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Later phases that need real hardware |

## What is in this project

| Path | What it is |
|---|---|
| `vanta/auto/config` | live-build settings: Debian 13, 64-bit PC, live user `vanta` |
| `vanta/config/package-lists/vanta.list.chroot` | The programs in the live system, all from Debian's official repositories |
| `vanta/config/includes.chroot/usr/share/backgrounds/vanta/` | Wallpaper SVGs (sources) and build-time PNGs for all four presets |
| `vanta/config/includes.chroot/usr/share/pixmaps/vanta-logo.svg` | Vanta logo |
| `vanta/config/includes.chroot/usr/share/color-schemes/` | `VantaDark`, `VantaCyber`, `VantaAmethyst`, `VantaLight` colour schemes |
| `vanta/config/includes.chroot/usr/share/plasma/` | Vanta Dark global theme and the Vanta panel layout |
| `vanta/config/includes.chroot/usr/local/bin/vanta-look` | "Vanta Look": switch presets, reset the panel layout |
| `vanta/config/includes.chroot/usr/local/bin/vanta-windows-apps` | "Vanta Windows Apps": set up Wine, install and open Bottles |
| `vanta/config/includes.chroot/usr/local/bin/vanta-first-run` | Applies Vanta Dark once on first login |
| `vanta/config/includes.chroot/etc/calamares/branding/vanta/` | Calamares installer branding |
| `vanta/config/hooks/normal/` | Build hooks: Bottles from Flathub, Calamares branding |
| `build-iso.sh` | Builds the ISO on a Debian 13 or Ubuntu 24.04+ computer |
| `.github/workflows/build-iso.yml` | Builds the ISO for free on GitHub, with no Linux computer needed |
| `tools/` | Artwork rendering, preset wallpaper generator, permission fixer |

## Ground rules

- Zero budget. Only free and open-source software from official sources.
- No telemetry, no unknown scripts, no copied Windows artwork or code.
- The ISO is unsigned until Phase 5. Only keep an ISO that you built yourself.

## The default wallpaper

![Vanta default wallpaper](vanta/config/includes.chroot/usr/share/backgrounds/vanta/vanta-wallpaper.svg)
