# Vanta

Vanta is a small, fast Linux desktop: a black base with violet and cyan accents, built on Debian 13 (trixie) and KDE Plasma. It is made to feel finished from the first boot: one welcome window, an instant dark desktop, the everyday tools already in place and a simple way to install updates.

The tested ISO is free to download from the `Vanta 1.0` release (tag `v1.0`). Everything in Vanta is free and open-source software from Debian's official repositories or the official project sites. There is no telemetry and no paid service.

## What Vanta includes

- **First-run welcome.** On the first login of an installed system, Vanta applies the Vanta Dark theme and wallpaper, pins Firefox, Files, Terminal, Vanta Update and Vanta Control Centre to the taskbar, and opens **Vanta Welcome**: pick a theme and wallpaper and read the keyboard shortcuts sheet.
- **The Vanta look.** A black base with violet and cyan accents, consistent across the panel, menus, terminal, notifications, lock screen, login screen, boot splash and Vanta app headers. Four presets (Vanta Dark, Vanta Cyber, Vanta Amethyst, Vanta Light), a custom accent colour, wallpaper picker, fonts, panel and sounds all live in **Vanta Control Centre**. The wallpaper, accent, scheme name and all other choices persist across reboot; the QEMU reboot test checks each one.
- **Speed and feel.** Measured cold boot, idle memory and app launch times (see [docs/PERFORMANCE.md](docs/PERFORMANCE.md)), background blur off and light animations. With blur off, the panel, menus and windows do no blur render work. Unused boot services (CUPS, wait-online, Bluetooth without hardware) are off on the installed system.
- **Everyday tools.** Dolphin file manager, Spectacle screenshots and region picker, Qlipper clipboard history, media keys, Bluetooth and Wi-Fi panels in the system tray, battery and brightness from Power Devil, Vanta Night Light with a schedule and **Vanta Update** (APT update, check and install through a narrow root helper).
- **Windows apps.** Vanta Apps installs and opens common Windows apps in the test VM. See [docs/WINDOWS-APPS.md](docs/WINDOWS-APPS.md).
- **Installer and tests.** Calamares installs Vanta to the disk in BIOS and UEFI. Every change is proven in QEMU: live boot tests, install tests, reboot persistence tests, a Vanta Update check, Night Light on/off and schedule, the welcome window, the Windows app relaunch test and host security checks.
- **Site.** Static site in `site/`, with SEO files, privacy and terms pages, 404 and 500 pages, and local tests. It is live at https://ardyntech91.github.io/vanta/. The `Deploy site to GitHub Pages` workflow publishes `site/` on each push to `main` that changes `site/`. GitHub Pages ignores `site/_headers`, so the caching and Content Security Policy in it apply only on a host that reads that file (Netlify or Cloudflare Pages).

## Screenshots

All screenshots are from the installed Vanta system in the QEMU test VM (UEFI, 1920x1080). They were captured by `vanta-selftest` in GitHub Actions run **51981245448**.

![Vanta desktop with the black, violet and cyan look](docs/screenshots/req-desktop.png)

![Vanta application menu on the desktop](docs/screenshots/req-scene-menu.png)

![Vanta Welcome window with themes, wallpapers, pinned apps and shortcuts](docs/screenshots/req-scene-welcome.png)

![Vanta Control Centre themes page](docs/screenshots/req-scene-control-centre.png)

## How to install

1. Download the six files from the release page: https://github.com/ardyntech91/vanta/releases/tag/v1.0. Keep them in one folder.
2. On Windows, run `Join-Vanta-ISO.bat` to join `vanta-iso.part1`, `vanta-iso.part2` and `vanta-iso.part3` into one ISO file. On Linux, run `cat vanta-iso.part1 vanta-iso.part2 vanta-iso.part3 > vanta.iso`.
3. Check the checksums: `sha256sum -c vanta-iso.parts.sha256`, then `sha256sum -c live-image-amd64.hybrid.iso.sha256` (on Windows use `certutil -hashfile <file> SHA256` and compare by eye).
4. Write the ISO to a USB stick (Rufus or balenaEtcher on Windows, balenaEtcher on macOS or Linux, or `dd` on Linux). The automatic QEMU tests cover BIOS and UEFI boot; a real USB boot and a real PC still need a physical test.
5. Start the PC from the USB stick in UEFI or Legacy/BIOS mode and choose **Install Vanta**. The Calamares installer sets the language, keyboard, disk, user and password. WARNING: the installer uses the whole selected disk; back up your data first.
6. Restart and remove the USB stick. Pick your user on the login screen and type the password you set. On the first login Vanta Welcome opens with the theme, wallpaper, apps and shortcuts. Later, open **Vanta Update** from the menu to install updates.

Windows 11 step-by-step guide with screenshots: [docs/INSTALL-FROM-WINDOWS.md](docs/INSTALL-FROM-WINDOWS.md).

## Current state

| Part | State |
|---|---|
| ISO recipe | Works. GitHub Actions builds the ISO for free in the cloud. |
| Live desktop | Boots to the Vanta desktop in QEMU (BIOS and UEFI). The live self-test checks the desktop, lock screen, login screen and audio capture. |
| First-run welcome | Implemented and checked by `reg-welcome` in the installed QEMU test. The window is skipped when the test host share is attached and tested directly instead. |
| Vanta Look | Four presets, a custom accent and a reset. A custom accent keeps the `VantaCustom` scheme name after reboot. |
| Vanta Control Centre | One window for themes, saved looks, accent, wallpaper, fonts, panel, sound and branding. The My Looks page saves the current look under a name and applies it again in one click. The Appearance page has a real image picker and a searchable font picker. |
| Everyday tools | Dolphin, Spectacle with region picker, Qlipper, media keys, Bluetooth/Wi-Fi panels, battery, brightness, Vanta Night Light with a schedule and Vanta Update. |
| Windows apps | Vanta Apps installs and opens common Windows apps in the test VM. See [docs/WINDOWS-APPS.md](docs/WINDOWS-APPS.md). |
| Installer | The automatic install test installs Vanta to a virtual disk with Calamares in BIOS and UEFI, then runs installed and reboot tests on the disk. |
| Site | Static site in `site/`, with SEO files, privacy and terms pages, 404 and 500 pages, and local tests. It is live at https://ardyntech91.github.io/vanta/. |
| Not tested yet | VirtualBox itself, real PC hardware, an install to a real disk, real Wi-Fi/Bluetooth/battery hardware, media keys on a real keyboard, and sound on real speakers or headphones. |

## How the build works

1. `.github/workflows/build-iso.yml` runs on pushes that touch `vanta/**`, `tools/**`, `build-iso.sh` or that workflow, and by hand from the Actions tab.
2. The `build` job runs `build-iso.sh` inside an official Debian 13 container. `live-build` reads `vanta/auto/config`, installs packages from `vanta/config/package-lists/`, and runs the hooks in `vanta/config/hooks/normal/`. The result is one ISO, split into three parts under GitHub's 2 GiB per-asset limit.
3. `boot-test` boots the ISO in QEMU twice: legacy BIOS at 1024x768 and UEFI at 1920x1080. Each boot runs `vanta-selftest` inside the live desktop and saves the report and screenshots.
4. `install-test` boots the ISO with a blank virtual disk. Calamares installs to the disk, then the same disk boots again and runs the installed self-test, performance test, Windows app checks, Vanta Apps checks, Control Centre checks and desktop regression checks.
5. The reboot phases restart the installed disk and check that every Vanta Look setting stays after reboot, including the accent scheme name. Three of the boots also record the cold boot time for the 3-run performance samples.
6. `wine-relaunch-test` checks that five Windows apps open again after logout and reboot.
7. `release` runs only on a manual run with `publish_release` set to true. It creates or updates the `Vanta 1.0` release (tag `v1.0`), writes the run and SHA-256 data into the release notes, uploads the parts and checksums and marks it latest, only after every test job passes. Push builds never touch release assets.

The build needs no paid service and no secret beyond the automatic `GITHUB_TOKEN`. Each workflow declares its own top-level `permissions:` block. Only jobs that upload a release or commit a demo file have `contents: write`.

## Run the tests

### Fast host checks (no VM)

```sh
sh tools/smoke-test.sh              # syntax and desktop test contract
sh tools/check-secrets.sh           # secret scan and workflow permission review
sh tools/audit-dependencies.sh      # dependency manifest audit
python3 site/tests/site_test.py     # site SEO, links, accessibility, states and assets
sh tools/release-recovery.sh --drill # restore and rollback drill
sh tools/release-recovery.sh --check # live release asset links (needs network)
```

`.github/workflows/ci.yml` runs these checks on every push and pull request. Failures open a `ci-alert` issue through `.github/workflows/alert-on-failure.yml`.

### QEMU tests

Install the QEMU tools first:

```sh
sudo apt-get install -y qemu-system-x86 qemu-utils netpbm tesseract-ocr ovmf python3-pil
```

- Live boot test: `sh tools/boot-test.sh <iso> <outdir>`. Use `VANTA_FIRMWARE=uefi VANTA_VIDEO=1920 sh tools/boot-test.sh <iso> <outdir>` for UEFI at 1920x1080.
- Full install test: `VANTA_FIRMWARE=bios VANTA_VIDEO=std sh tools/install-test.sh <iso> <outdir>`.
- UEFI install test: `VANTA_FIRMWARE=uefi VANTA_VIDEO=1920 sh tools/install-test.sh <iso> <outdir>`.
- Wine relaunch test: `sh tools/wine-relaunch-test.sh <iso> <outdir>`.

These scripts expect KVM for normal speed. Without `/dev/kvm` they fall back to slow software emulation. On GitHub the same commands run in `build-iso.yml`.

### Desktop checks added in Piece 25, Piece 26 and Piece 27

`vanta-desktop-regression-test` runs in the installed test VM after the Control Centre test. It checks the desktop, then puts the picked look back for the reboot phases:

- `reg-app-launch`: the Control Centre opens from its menu entry.
- `reg-control-centre-pickers`: the Appearance page shows the Choose image and Choose font buttons.
- `reg-accent-scheme`: a custom accent writes `VantaCustom.colors`, `ColorScheme=VantaCustom`, the selection colour and the matching hash.
- `reg-wallpaper`: the Vanta Amethyst preset saves and applies live.
- `reg-welcome`: Vanta Welcome opens from its menu entry with the theme buttons, wallpaper buttons, pinned apps, keyboard shortcuts sheet and Get started button.
- `reg-everyday-tools`: Dolphin, Spectacle and its region picker, Qlipper (running, one delayed start), media keys, Bluetooth/Wi-Fi panels, battery, brightness and Night Light on/off and schedule are present. The schedule check also reads the live KWin Night Light state (mode `Times`, target 3800 K) and opens the Night Light Schedule window.
- `reg-updater`: Vanta Update checks the Debian repositories and simulates the upgrade as the desktop user through its sudoers helper.

`vanta-selftest` also checks `first-run-pins` (Firefox, Files and Terminal are pinned to the taskbar on first login) and saves the desktop, application menu, Vanta Welcome and Vanta Control Centre screenshots used above. `vanta-perf-test` records three cold and three warm launch samples for Firefox, Vanta Control Centre, Dolphin, Spectacle and the terminal, and reports the median. Firefox starts through `/usr/local/bin/vanta-firefox` with a warm profile prepared on first boot and a policy file with tuned prefs. The library preload service was tested and removed: it held 297 MB of RAM and did not give a clear speed gain in QEMU.

## Cut a release

1. Make sure the latest full run on `main` is green: build, both boot tests, both install tests and the Wine relaunch test.
2. Open **Actions → Build Vanta live ISO → Run workflow**, choose `main`, and set `publish_release` to true. Do not use a push.
3. The `release` job checks the six files, verifies the part sizes are under 2 GiB, creates or updates the `v1.0` release (title `Vanta 1.0`, latest) with notes from `docs/RELEASE-NOTES.md` plus the run id, commit and SHA-256 values, and uploads the six files with `--clobber`.
4. Download the six files from the release page once and check `sha256sum -c vanta-iso.parts.sha256`, then join the parts and check `sha256sum -c live-image-amd64.hybrid.iso.sha256`.
5. The release notes record the run id and the ISO SHA-256 automatically. The site and this README show the same values.

For a lost asset or a bad release, follow [docs/RELEASE-RECOVERY.md](docs/RELEASE-RECOVERY.md). The short form is `tools/release-recovery.sh --restore-run <good-run-id> [--dry-run]`, or upload the same files from the last good run's artifacts within their 14-day retention. After 14 days, rebuild from the known-good commit with `build-iso.sh` and check the checksums before upload.

## Project layout

| Path | What it is |
|---|---|
| `vanta/auto/config` | live-build settings: Debian 13, 64-bit PC, live user `vanta` |
| `vanta/config/package-lists/vanta.list.chroot` | Programs in the live system, all from Debian's official repositories |
| `vanta/config/includes.chroot/usr/local/bin/` | Desktop tools and tests: `vanta-look`, `vanta-apps`, `vanta-selftest`, `vanta-control-centre-test`, `vanta-desktop-regression-test`, `vanta-reboot-test` |
| `vanta/config/hooks/normal/` | Build hooks: Bottles, 32-bit Wine, Calamares branding, themes, Vanta Look hook |
| `tools/` | Host test scripts (`boot-test.sh`, `install-test.sh`, `wine-relaunch-test.sh`), smoke checks, secret scan, dependency audit and release recovery |
| `site/` | Static site, assets, `site/tests/site_test.py` and `site/tests/check-live-links.py` |
| `.github/workflows/` | `build-iso.yml`, `ci.yml`, `alert-on-failure.yml`, `uptime.yml`, `demo-video.yml`, `save-winapp-screenshots.yml`, `pages.yml` |
| `docs/` | Build, design, test, Windows apps, Control Centre, operations, security, recovery and needs-Tarik notes |

## Start here

| Read this | Why |
|---|---|
| [docs/SELF-TEST.md](docs/SELF-TEST.md) | The automatic tests: how Vanta boots and what each check does |
| [docs/HARDWARE-TEST.md](docs/HARDWARE-TEST.md) | Real-PC USB checklist: Wi-Fi, Bluetooth, battery, brightness, Night Light, suspend/resume, audio and boot time |
| [docs/CONTROL-CENTRE.md](docs/CONTROL-CENTRE.md) | Control Centre controls, pickers and evidence |
| [docs/DESIGN.md](docs/DESIGN.md) | The Vanta look and how to change each part |
| [docs/WINDOWS-APPS.md](docs/WINDOWS-APPS.md) | Windows apps, Wine, Bottles and limits |
| [docs/BUILD.md](docs/BUILD.md) | How the ISO is built on a computer or on GitHub |
| [docs/INSTALL-FROM-WINDOWS.md](docs/INSTALL-FROM-WINDOWS.md) | Step-by-step Windows 11 guide |
| [docs/OPERATIONS.md](docs/OPERATIONS.md) | CI, alerting, uptime, site checks, auth, rate limits, spend caps and accessibility |
| [docs/DEPENDENCY-AUDIT.md](docs/DEPENDENCY-AUDIT.md) | Dependency audit result and written exceptions |
| [docs/RELEASE-RECOVERY.md](docs/RELEASE-RECOVERY.md) | Backup, recovery and rollback plan for the release |
| [docs/NEEDS-TARIK.md](docs/NEEDS-TARIK.md) | Items that need a domain, a login or a decision from Tarik |

## Ground rules

- Zero budget. Only free and open-source software from official sources.
- No telemetry, no unknown scripts, no copied Windows artwork or code.
- Keep secrets out of the repository. Use `GITHUB_TOKEN` with the smallest scope that works.
- The ISO is unsigned until Phase 5. Only keep an ISO that you built yourself or checked against the release checksums.
