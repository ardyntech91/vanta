# Vanta 1.0

Vanta is a dark violet-and-cyan Linux desktop built on Debian 13 and KDE Plasma. It is free, open source and has no telemetry. Version 1.0 is the first full release.

## Download

This release has the installer ISO in three parts, plus the SHA-256 checksum files and a join helper for Windows:

| Asset | What it is |
|---|---|
| `vanta-iso.part1` | ISO part 1 of 3, about 1.5 GB |
| `vanta-iso.part2` | ISO part 2 of 3, about 1.5 GB |
| `vanta-iso.part3` | ISO part 3 of 3, about 1.5 GB |
| `vanta-iso.parts.sha256` | SHA-256 values for the three parts |
| `live-image-amd64.hybrid.iso.sha256` | SHA-256 value for the joined ISO |
| `Join-Vanta-ISO.bat` | Windows helper that joins the three parts into one ISO |

Download all six files into one folder.

- **Windows:** double-click `Join-Vanta-ISO.bat`. It makes `live-image-amd64.hybrid.iso` (about 4.5 GB).
- **Linux or macOS:** `cat vanta-iso.part1 vanta-iso.part2 vanta-iso.part3 > live-image-amd64.hybrid.iso`
- **Check the files:** run `sha256sum -c vanta-iso.parts.sha256`, then `sha256sum -c live-image-amd64.hybrid.iso.sha256`. On Windows run `certutil -hashfile <file> SHA256` and compare with the value in the `.sha256` file.

## Install to a USB stick or a PC

1. Write `live-image-amd64.hybrid.iso` to a USB stick of 8 GB or more. Use **Rufus** or **balenaEtcher** on Windows, **balenaEtcher** on macOS or Linux, or on Linux run:
   `sudo dd if=live-image-amd64.hybrid.iso of=/dev/sdX bs=4M status=progress oflag=sync`
   Replace `/dev/sdX` with your USB stick device. This erases the whole stick.
2. Start the PC from the USB stick and pick the USB entry in the firmware boot menu. Vanta boots in **UEFI** mode and in **Legacy/BIOS** mode.
3. Pick the first boot menu entry, or wait 5 seconds. The live desktop opens with the user `vanta`.
4. Click **Install Vanta** on the desktop. In Calamares pick the language, keyboard, disk, your user name and a password. The installer erases the chosen disk; back up your files first.
5. Reboot and remove the USB stick.
6. At the Vanta login screen pick your user and type the password you set. On the first login **Vanta Welcome** opens once.

More help: [docs/INSTALL-FROM-WINDOWS.md](https://github.com/ardyntech91/vanta/blob/main/docs/INSTALL-FROM-WINDOWS.md) and the site at https://ardyntech91.github.io/vanta/.

## What is in the ISO

- Debian 13 (trixie) with KDE Plasma on X11.
- The Vanta look: GRUB and ISOLINUX boot menus, Plymouth splash, SDDM login screen, Plasma startup splash, lock screen, bottom taskbar, wallpapers and four presets (Vanta Dark, Vanta Cyber, Vanta Amethyst, Vanta Light).
- Vanta Welcome, Vanta Control Centre, Vanta Look, Vanta Update, Vanta Night Light and Vanta Windows Apps.
- Everyday apps: Firefox, Dolphin, Spectacle, Qlipper, Konsole and the KDE system tools.
- Wine (32-bit and 64-bit) and Bottles for Windows apps. Notepad++ and 7-Zip are tested. Games with kernel-level anti-cheat do not run.
- The Calamares installer with Vanta branding.
- No telemetry.

## Tested before release

This ISO is attached only after the same workflow run passed: ISO build, live boot tests on BIOS and UEFI, Calamares install tests on BIOS and UEFI, installed desktop and regression checks, reboot checks for theme, panel, branding and sound persistence, and the Windows app relaunch test.

## Known limits

- The ISO is unsigned. Check the SHA-256 value before you install.
- The automatic tests run in QEMU virtual machines. These checks still need a real laptop: Wi-Fi and Bluetooth, battery level, brightness keys, audio jack and speakers, Night Light on a real screen, suspend and resume, media keys on a real keyboard, boot time and Firefox video.
- An install erases the whole selected disk. Back up your files first.
- Not every Windows program runs in Wine. Games with kernel-level anti-cheat do not run.
- The site caching and security rules in `site/_headers` apply only on a host that reads that file. GitHub Pages does not read it.

## Older test build

The earlier `v1.0-test` pre-release remains on GitHub for history. It is not the latest release.
