# Vanta

Vanta is Tarik's custom Linux desktop. It starts from Debian 13 (trixie) with the KDE Plasma desktop, then adds a dark violet-and-cyan look, presets, helper tools and a Vanta Control Centre.

## Current state

| Part | State |
|---|---|
| ISO recipe | Works. GitHub Actions builds the ISO for free in the cloud. |
| Live desktop | Boots to the Vanta desktop in QEMU (BIOS and UEFI). The live self-test checks the desktop, lock screen, login screen and audio capture. |
| Vanta Look | Four presets and a reset. A custom accent keeps the `VantaCustom` scheme name after reboot. |
| Vanta Control Centre | One window for themes, accent, wallpaper, fonts, panel, sound and branding. The Appearance page has a real image picker and a searchable font picker. |
| Windows apps | Vanta Apps installs and opens common Windows apps in the test VM. See [docs/WINDOWS-APPS.md](docs/WINDOWS-APPS.md). |
| Installer | The automatic install test installs Vanta to a virtual disk with Calamares in BIOS and UEFI, then runs installed and reboot tests on the disk. |
| Site | Static site in `site/`, with SEO files, privacy and terms pages, 404 and 500 pages, and local tests. It is not published yet. |
| Not tested yet | VirtualBox itself, real PC hardware, an install to a real disk, and sound on real speakers or headphones. |

## Download the tested ISO

- Release page: https://github.com/ardyntech91/vanta/releases/tag/v1.0-test
- The release has `vanta-iso.part1`, `vanta-iso.part2`, `vanta-iso.part3`, `vanta-iso.parts.sha256`, `live-image-amd64.hybrid.iso.sha256` and `Join-Vanta-ISO.bat`.
- Join the three parts with `Join-Vanta-ISO.bat`, then check the SHA-256 with the checksum file.
- Windows 11 guide: [docs/INSTALL-FROM-WINDOWS.md](docs/INSTALL-FROM-WINDOWS.md).

## How the build works

1. `.github/workflows/build-iso.yml` runs on pushes that touch `vanta/**`, `tools/**`, `build-iso.sh` or that workflow, and by hand from the Actions tab.
2. The `build` job runs `build-iso.sh` inside an official Debian 13 container. `live-build` reads `vanta/auto/config`, installs packages from `vanta/config/package-lists/`, and runs the hooks in `vanta/config/hooks/normal/`. The result is one ISO, split into three parts under GitHub's 2 GiB per-asset limit.
3. `boot-test` boots the ISO in QEMU twice: legacy BIOS at 1024x768 and UEFI at 1920x1080. Each boot runs `vanta-selftest` inside the live desktop and saves the report and screenshots.
4. `install-test` boots the ISO with a blank virtual disk. Calamares installs to the disk, then the same disk boots again and runs the installed self-test, performance test, Windows app checks, Vanta Apps checks, Control Centre checks and desktop regression checks.
5. The reboot phases restart the installed disk and check that every Vanta Look setting stays after reboot, including the accent scheme name.
6. `wine-relaunch-test` checks that five Windows apps open again after logout and reboot.
7. `release` runs only on a manual run with `publish_release` set to true. It uploads the parts and checksums to the `v1.0-test` release only after every test job passes. Push builds never touch release assets.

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

### Desktop checks added in Piece 25

`vanta-desktop-regression-test` runs in the installed test VM after the Control Centre test. It checks four things and then puts the picked look back for the reboot phases:

- `reg-app-launch`: the Control Centre opens from its menu entry.
- `reg-control-centre-pickers`: the Appearance page shows the Choose image and Choose font buttons.
- `reg-accent-scheme`: a custom accent writes `VantaCustom.colors`, `ColorScheme=VantaCustom`, the selection colour and the matching hash.
- `reg-wallpaper`: the Vanta Amethyst preset saves and applies live.

## Cut a release

1. Make sure the latest full run on `main` is green: build, both boot tests, both install tests and the Wine relaunch test.
2. Open **Actions → Build Vanta live ISO → Run workflow**, choose `main`, and set `publish_release` to true. Do not use a push.
3. The `release` job checks the six files, verifies the part sizes are under 2 GiB, and uploads them to `v1.0-test` with `--clobber`.
4. Download the six files from the release page once and check `sha256sum -c vanta-iso.parts.sha256`, then join the parts and check `sha256sum -c live-image-amd64.hybrid.iso.sha256`.
5. Record the run id and the ISO SHA-256 in the release notes and project docs.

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
| `.github/workflows/` | `build-iso.yml`, `ci.yml`, `alert-on-failure.yml`, `uptime.yml`, `demo-video.yml`, `save-winapp-screenshots.yml` |
| `docs/` | Build, design, test, Windows apps, Control Centre, operations, security, recovery and needs-Tarik notes |

## Start here

| Read this | Why |
|---|---|
| [docs/SELF-TEST.md](docs/SELF-TEST.md) | The automatic tests: how Vanta boots and what each check does |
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
