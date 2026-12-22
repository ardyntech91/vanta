# How to build the Vanta ISO

## First: can it be built in this cloud workspace?

**No.** I checked this workspace:

| Check | Result here | What a build needs |
|---|---|---|
| Admin rights (root) | No. `sudo` is blocked. | Root, because live-build creates a Debian system and runs commands inside it |
| `live-build`, `debootstrap` | Not installed, and I cannot install them without root | Installed |
| Free disk | 7.8 GB | About 12 GB or more |
| RAM | 3.8 GB | Several GB |
| CPU | 2 cores | 2 or more (slow is fine) |
| Command time limit | 5 minutes per command | 20–60 minutes |

So the ISO cannot be built here. The recipe is complete. The smallest working path is **Route A**: GitHub builds it for free in the cloud, and you download the ISO. You still need a real computer to test it in a virtual machine. See [TEST-PLAN.md](TEST-PLAN.md).

---

## Route A: let GitHub build it for free (no Linux computer needed)

GitHub Actions builds the ISO from this repository and uploads it as an artifact (a file you can download).

1. Go to `https://github.com/ardyntech91/vanta` and click the **Actions** tab.
2. In the left list click **Build Vanta live ISO**.
3. Click **Run workflow** → green **Run workflow** button. (Or just push new files to `vanta/`; the workflow starts by itself.)
4. Wait. The run takes about 20–60 minutes. You can close the page; come back later.
5. When it turns green, click the run. Scroll down to **Artifacts** and click **vanta-live-iso**. It downloads as a ZIP file. Unzip it. You get:
   - `live-image-amd64.hybrid.iso` (the Vanta ISO, about 3–4 GB)
   - `live-image-amd64.hybrid.iso.sha256` (a fingerprint to check the file)
6. GitHub deletes the artifact after 14 days. Download it, then do the test in [TEST-PLAN.md](TEST-PLAN.md).

**If the run turns red:** click the red run, click the job **build**, open the failed step, and copy the last 50 lines into our chat.

**Cost:** free for public repositories. Do not put private things in a public repository. The ISO contains only free software and Vanta branding.

---

## Route B: build it on your own Linux computer

You need: Debian 13 (trixie) or Ubuntu 24.04 or newer, admin rights (`sudo`), internet (about 4–5 GB of downloads), about 15 GB free disk, and 30–60 minutes.

Open a terminal in this project folder and run:

```sh
sudo apt update
sudo apt install -y live-build debootstrap librsvg2-bin fonts-dejavu-core
sudo sh build-iso.sh
```

The ISO is created at `vanta/live-image-amd64.hybrid.iso`. The script renders the wallpaper and logo from SVG to PNG first. The SVG files are the editable sources.

**On Windows or macOS:** install VirtualBox (free from `virtualbox.org`), make a Debian 13 virtual machine (6 GB RAM, 30 GB disk), install Debian inside it, copy this folder in, and run the commands above inside that machine. This is slower but works. It is a good job for a helper.

---

## Route C: ask a helper

Send a helper this folder and this file. If they have a Linux computer, Route B takes them less than an hour. If they do not, ask them to do Route A for you.

---

## What the recipe does

- Base: official Debian 13 (trixie), 64-bit PC (`amd64`), live image.
- Desktop: KDE Plasma, through Debian's `task-kde-desktop`.
- Firmware: includes Debian's `non-free-firmware` section, which many Wi-Fi cards and graphics cards need.
- Programs: Calamares installer, Firefox ESR, Wine, Winetricks, Flatpak (for Bottles later).
- Vanta defaults: wallpaper, logo, "Vanta Dark" colour scheme, and a first-login script that applies the colours and wallpaper once. The build renders the SVG artwork to PNG first, so the repository stays small and text-only.
- Boot: live user `vanta`, hostname `vanta`, quiet splash. No installer is put on the image by live-build itself; Calamares is included for Phase 3.

## Sources (all official)

- Debian live-build manual: `https://live-team.pages.debian.net/live-manual/`
- Debian live images and installer: `https://www.debian.org/CD/live/`
- Debian packages: `https://packages.debian.org/trixie/`
- KDE themes documentation: `https://docs.kde.org/`
- Wine: `https://www.winehq.org/`
- Bottles: `https://usebottles.com/`
- Proton: `https://github.com/ValveSoftware/Proton`
- VirtualBox: `https://www.virtualbox.org/`

## The workflow

`.github/workflows/build-iso.yml` runs on `ubuntu-24.04`. It frees disk space, then runs the official `debian:trixie` container with `live-build`, renders the SVG artwork, runs `lb build`, makes a SHA-256 checksum, and uploads the ISO and checksum as the artifact `vanta-live-iso`.

## Risk and safety

- Build only from this recipe and official Debian servers.
- Keep the `.sha256` file with the ISO. If the ISO and checksum do not match, the download is broken.
- The ISO is unsigned for now. Only use one you built yourself. Signing is Phase 5.
