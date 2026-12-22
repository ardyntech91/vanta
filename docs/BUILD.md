# How to build the Vanta ISO

## Can it be built in this cloud workspace?

**No.** I checked this workspace:

| Check | Result here | What a build needs |
|---|---|---|
| Admin rights (root) | No. `sudo` is blocked. | Root, because live-build creates a Debian system and runs commands inside it |
| `live-build`, `debootstrap` | Not installed, and I cannot install them without root | Installed |
| Free disk | 7.8 GB | About 12 GB or more |
| RAM | 3.8 GB | Several GB |
| CPU | 2 cores | 2 or more (slow is fine) |
| Command time limit | 5 minutes per command | 20–60 minutes |

So the ISO cannot finish here. The recipe is complete. The smallest working path is **Route A**: GitHub builds it for free in the cloud, and you download the ISO. You still need a real computer to test it in a virtual machine. See [TEST-PLAN.md](TEST-PLAN.md).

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
- **Vanta look:** Vanta wallpapers, logo, four colour schemes, the Vanta Dark global theme, the Vanta panel layout, and Vanta Look / Vanta Windows Apps helpers. The first-login script applies Vanta Dark once.
- **Bottles:** a normal-stage chroot hook installs Bottles from Flathub. If that fails, the build still succeeds and the helper can install it later.
- **Installer:** Calamares packages with Vanta branding (logo, welcome image, slideshow, colours). A hook switches `branding:` to `vanta`.
- **Boot:** live user `vanta`, hostname `vanta`, quiet splash. live-build puts no Debian installer on the image itself; Calamares is included for Phase 3.

## The build workflow

`.github/workflows/build-iso.yml` runs on `ubuntu-24.04`. It:

1. frees disk space on the runner,
2. runs `tools/fix-modes.sh` and `tools/make-presets.py`,
3. runs the official `debian:trixie` container with `live-build`, `librsvg2-bin` and `fonts-dejavu-core`: renders the artwork, runs `lb build`, and prints the last 120 log lines if it fails,
4. makes a SHA-256 checksum,
5. uploads the ISO and checksum as the artifact `vanta-live-iso`.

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

## Not checked yet

- The ISO has not finished a build yet, and no one has booted it. The recipe may still need small fixes.
- The first-login look has not been seen. KDE may apply the global theme only after the next login, or need a small change.
- Bottles may not install inside the build container (no running system bus). The build logs say so, and the helper can install Bottles later.
- The Calamares installer is included and branded, but installing to a disk is a Phase 3 VM test.

## Risk and safety

- Build only from this recipe and official Debian servers.
- Keep the `.sha256` file with the ISO. If the ISO and checksum do not match, the download is broken.
- The ISO is unsigned for now. Only use one you built yourself. Signing is Phase 5.
