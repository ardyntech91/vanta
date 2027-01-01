# How to build the Vanta ISO

## How the ISO gets built

The ISO cannot be built in my cloud workspace (no root, not enough disk, and a 5-minute command limit). So the build runs free on GitHub Actions in an official Debian 13 container, and the same workflow boots the ISO in QEMU and runs the self-test inside it. That is **Route A** below. Route B is for a Linux computer of your own.

---

## Route A: let GitHub build it for free (no Linux computer needed)

GitHub Actions builds the ISO from this repository and uploads it as an artifact (a file you can download).

1. Go to `https://github.com/ardyntech91/vanta` and click the **Actions** tab.
2. In the left list click **Build Vanta live ISO**.
3. Click **Run workflow** → green **Run workflow** button. A push to `vanta/**` or `tools/**` also starts a build by itself.
4. Wait. The run takes about 20–60 minutes. You can close the page; come back later.
5. When it turns green, click the run. Scroll down to **Artifacts** and click **vanta-live-iso**. It downloads as a ZIP file. Unzip it. You get:
   - `live-image-amd64.hybrid.iso` (the Vanta ISO, about 3.5–4.5 GB)
   - `live-image-amd64.hybrid.iso.sha256` (a fingerprint to check the file)
6. GitHub deletes the artifact after 14 days. Download it, then do the test in [TEST-PLAN.md](TEST-PLAN.md).

When all tests in the run pass, the workflow also attaches the three ISO parts, the checksum files and `Join-Vanta-ISO.bat` to the release page: `https://github.com/ardyntech91/vanta/releases/tag/v1.0` (under **Assets**). The parts are each about 1.5 GB, under GitHub's 2 GiB per-asset limit. This is the easiest download for Windows users. See [INSTALL-FROM-WINDOWS.md](INSTALL-FROM-WINDOWS.md).

**If the run turns red:** click the red run, click the job **build**, open the step **Build the ISO in an official Debian 13 container**, and copy the last lines into our chat. The workflow prints the last 120 lines of the live-build log when the build fails.

**Cost:** free for public repositories. Do not put private things in a public repository. The ISO contains only free software and Vanta branding.

---

## Route B: build it on your own Linux computer

You need: Debian 13 (trixie) or Ubuntu 24.04 or newer, admin rights (`sudo`), internet (about 5–6 GB of downloads), about 15 GB free disk, and 30–60 minutes.

Open a terminal in this project folder and run:

```sh
sudo apt update
sudo apt install -y live-build debootstrap librsvg2-bin fonts-dejavu-core python3
sudo sh build-iso.sh
```

The ISO is created at `vanta/live-image-amd64.hybrid.iso`. The script fixes file permissions, generates the preset wallpapers and renders every SVG to PNG before running `lb build`.

**On Windows or macOS:** install VirtualBox (free from `virtualbox.org`), make a Debian 13 virtual machine (6 GB RAM, 30 GB disk), install Debian inside it, copy this folder in, and run the commands above inside that machine. This is slower but works. It is a good job for a helper.

---

## Route C: ask a helper

Send a helper this folder and this file. If they have a Linux computer, Route B takes them less than an hour. If they do not, ask them to do Route A for you.

---

## What the recipe does

- **Base:** official Debian 13 (trixie), 64-bit PC (`amd64`), live image.
- **Desktop:** KDE Plasma, through Debian's `task-kde-desktop`.
- **Firmware:** includes Debian's `non-free-firmware` section, which many Wi-Fi cards and graphics cards need.
- **Programs:** Calamares installer, Firefox ESR, Wine, Winetricks, Flatpak, `kdialog`.
- **Vanta look:** Vanta wallpapers, logo, four colour schemes, the Vanta Dark global theme, the Vanta panel layout template, and Vanta Look / Vanta Windows Apps helpers. The first-login script applies the Vanta Dark colour scheme and wallpaper once, after the desktop is ready. KDE's crash-report window (DrKonqi) is switched off for the live system.
- **Bottles:** a normal-stage chroot hook installs Bottles from Flathub. If that fails, the build still succeeds and the helper can install it later.
- **Installer:** Calamares packages with Vanta branding (logo, welcome image, slideshow, colours). A hook switches `branding:` to `vanta`.
- **Boot:** live user `vanta`, hostname `vanta`, quiet splash. The boot menu (ISOLINUX for BIOS, GRUB for UEFI) starts the first entry after 5 seconds. live-build puts no Debian installer on the image itself; Calamares is included for Phase 3.

## The build workflow

`.github/workflows/build-iso.yml` runs on `ubuntu-24.04` in four jobs: `build`, `boot-test` (two jobs), `install-test` (two jobs) and `release`.

**Job `build`:**

1. frees disk space on the runner,
2. runs `tools/fix-modes.sh` and `tools/make-presets.py`,
3. checks that every shell script parses (`sh -n`),
4. runs the official `debian:trixie` container with `live-build`, `librsvg2-bin` and `fonts-dejavu-core`: renders the artwork, runs `lb build`, and prints the last 120 log lines if it fails,
5. prints the `Vanta:` notes from the build log (for example whether Bottles and 32-bit Wine were installed),
6. makes a SHA-256 checksum,
7. cuts the ISO into three parts, checks that each part is under 2 GiB, and uploads the artifacts `vanta-live-iso`, `vanta-iso-part1`, `part2`, `part3`, `vanta-iso-parts-sha256` and `vanta-iso-sha256`.

**Job `release`:** runs only after `build`, both `boot-test` jobs, both `install-test` jobs and the `wine-relaunch-test` job pass. It builds the release notes from `docs/RELEASE-NOTES.md` plus the run number, commit and SHA-256 values, creates the `v1.0` release (`Vanta 1.0`) if it is missing or updates it, and marks it as the latest release. It downloads the three parts and the checksum artifacts, then runs `gh release upload v1.0 ... --clobber` to attach `vanta-iso.part1`, `vanta-iso.part2`, `vanta-iso.part3`, `vanta-iso.parts.sha256`, `live-image-amd64.hybrid.iso.sha256` and `Join-Vanta-ISO.bat` to the release. If an upload fails, the job fails and prints the `gh` error.

**Job `boot-test`:**

1. downloads the ISO,
2. installs QEMU and screen tools,
3. runs `tools/boot-test.sh`: boots the ISO with KVM and 4 GB RAM, waits for the self-test report (about 10 minutes), takes a screenshot every 15 seconds,
4. uploads `vanta-boot-test` with `report.txt`, the self-test log, Calamares' log and the screenshots,
5. fails the job if the report is missing or has a `FAIL` line.

## Why the artwork is not stored as PNG

The SVG files are the editable sources. The PNG files are build output, so the repository stays small and text-only. `tools/render-assets.sh` renders them at build time with `rsvg-convert` (from `librsvg2-bin`).

## Sources (all official)

- Debian live-build manual: `https://live-team.pages.debian.net/live-manual/`
- Debian live images and installer: `https://www.debian.org/CD/live/`
- Debian packages: `https://packages.debian.org/trixie/`
- KDE themes documentation: `https://docs.kde.org/`
- Wine: `https://www.winehq.org/`
- Bottles: `https://usebottles.com/`, Flathub app `https://flathub.org/apps/com.usebottles.bottles`
- Proton: `https://github.com/ValveSoftware/Proton`
- Calamares: `https://calamares.io/`
- VirtualBox: `https://www.virtualbox.org/`

## What the automatic test covers

The boot job checks the live system from the inside on every build: desktop, Vanta Dark first-login result, panel applets, all four Vanta Look presets, the Vanta Look and Vanta Windows Apps windows, Wine with Notepad, Bottles, and that Calamares loads the Vanta branding. See [SELF-TEST.md](SELF-TEST.md).

## Still not checked

- A full install to a disk (Phase 3, [INSTALLER-TEST-PLAN.md](INSTALLER-TEST-PLAN.md)).
- VirtualBox itself, real PC hardware, Wi-Fi, sound and suspend (Phase 4, [ROADMAP.md](ROADMAP.md)).
- The look of the login screen and the boot splash; they are still standard KDE for now.

## Risk and safety

- Build only from this recipe and official Debian servers.
- Keep the `.sha256` file with the ISO. If the ISO and checksum do not match, the download is broken.
- The ISO is unsigned for now. Only use one you built yourself. Signing is Phase 5.
