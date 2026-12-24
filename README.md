# Vanta

Vanta is Tarik's custom Linux operating system. It starts from Debian 13 (trixie) with the KDE Plasma desktop, then adds a dark violet-and-cyan look, Vanta presets and Vanta defaults.

## Status

| Part | State |
|---|---|
| ISO recipe | Works. GitHub Actions builds the ISO for free in the cloud. |
| Live desktop | Boots to the Vanta desktop in a virtual machine (QEMU with KVM). The live self-test passed 87 of 87 checks in both boots (run 51532938337), including real audio capture: the recorded login sound has a peak of 12120 (36.99% full scale) and the sounds-off recording has a peak of 0. |
| Vanta look before the desktop | Vanta boot menu (GRUB on UEFI and on the installed disk, ISOLINUX on BIOS), Vanta boot splash (Plymouth), Vanta startup splash, Vanta login screen and Vanta lock screen were seen in real QEMU boots: legacy BIOS at 1024x768 and UEFI at 1920x1080. |
| Vanta Look | Works in the live test: all four presets change colours and wallpaper, reset returns colours and wallpaper to Vanta Dark, and running the first-login script again does nothing. |
| Windows apps | The **Vanta Apps** window opens from the menu, lists common Windows apps, installs 7-Zip with a progress bar and a clear success message, and has real screenshots. Bottles itself starts in the VM and shows its window. In the installed VM, Notepad++ 8.9.9.1 and 7-Zip 23.01 were downloaded inside the VM, installed with the Vanta Windows Apps helper (Wine), opened on the Vanta desktop, and used to save a text file and make and list a `.7z` archive. Wine setup, Wine Notepad, Bottles and 32/64-bit Wine are also tested. See [docs/WINDOWS-APPS.md](docs/WINDOWS-APPS.md). |
| Speed | Installed-system test (run 51258117104): idle RAM 60 s after the desktop went from 1225 MB to 1009 MB (BIOS) and from 1324 MB to 1047 MB (UEFI). Boot from the GRUB menu to the desktop: 14.8 → 13.3 s (BIOS) and 14.2 → 13.0 s (UEFI); the boot change is close to run-to-run noise. See [docs/PERFORMANCE.md](docs/PERFORMANCE.md). |
| Installer | The automatic install test (run 51532938337) installed Vanta from the ISO to a 25 GiB virtual disk with Calamares in both boots: legacy BIOS at 1024x768 and UEFI at 1920x1080. The installed disk boots with no live session, shows the Vanta GRUB menu, boots to the Vanta login and desktop, and the installed self-test passed 130 of 130 checks in both boots (90 self-test + 2 performance + 7 Windows app checks + 31 Vanta Apps checks, including 3 real-audio checks). The reboot test passed 36 of 36 checks in both boots: every Vanta Look setting group stayed after a restart, and real boot splash and login screenshots show branding off, plain dark and Vanta. The installed lock screen hides the Virtual Keyboard button and the Sleep and Switch User actions. |
| Not tested yet | VirtualBox itself, real PC hardware, an install to a real disk, and sound on real speakers or headphones (the audio test records the VM's own audio sink, and QEMU emulates the sound card). |

Every push to `vanta/**`, `tools/**` or the workflow builds the ISO, then boots it in a virtual machine, runs the self-test inside the live system, and saves the report and screenshots. A third job installs Vanta to a virtual disk and runs the self-test on the installed system. See [docs/SELF-TEST.md](docs/SELF-TEST.md).

## Download the tested ISO

- **Direct download from the release page (easiest):** https://github.com/ardyntech91/vanta/releases/tag/v1.0-test . Under **Assets** you find `vanta-iso.part1`, `vanta-iso.part2`, `vanta-iso.part3`, `vanta-iso.parts.sha256`, `live-image-amd64.hybrid.iso.sha256` and `Join-Vanta-ISO.bat`. The tested build is run 51532938337 (87 of 87 live checks passed in both boots: BIOS 1024x768 and UEFI 1920x1080; installed self-test 130 of 130 and reboot test 36 of 36 in both boots). Join the three parts with `Join-Vanta-ISO.bat`, then check the SHA-256 with the checksum file. Step-by-step guide for Windows 11: [docs/INSTALL-FROM-WINDOWS.md](docs/INSTALL-FROM-WINDOWS.md).
- Release assets are replaced automatically after each full test run passes. The workflow keeps each part under GitHub's 2 GiB per-asset limit.
- Workflow run with logs and test artifacts: https://github.com/ardyntech91/vanta/actions/runs/51532938337 (GitHub deletes artifacts after 14 days). Download the artifacts `vanta-iso-part1`, `vanta-iso-part2` and `vanta-iso-part3`, unzip them, and join the parts with `Join-Vanta-ISO.bat`.
- ISO SHA-256 (run 51532938337): `2bfd666924167adc6573eaeac07e589de1dadb31df196bdd9855a5e6596d6edd`

## Start here

| Read this | Why |
|---|---|
| [docs/SELF-TEST.md](docs/SELF-TEST.md) | The automatic test: how it boots Vanta and what it checks |
| [docs/DESIGN.md](docs/DESIGN.md) | The Vanta look, presets, and how to change every part |
| [docs/WINDOWS-APPS.md](docs/WINDOWS-APPS.md) | Windows apps, Wine, Bottles, what works (with screenshots) and what Rust can and cannot do |
| [docs/PERFORMANCE.md](docs/PERFORMANCE.md) | How boot time and idle RAM are measured, and the before/after numbers |
| [docs/BUILD.md](docs/BUILD.md) | How the ISO is built, free on GitHub, and where to download it |
| [docs/INSTALL-FROM-WINDOWS.md](docs/INSTALL-FROM-WINDOWS.md) | Step-by-step guide for Windows 11: download from the release page, check SHA-256, join the parts, make a USB stick, start Vanta in VirtualBox (live only) |
| [docs/TEST-PLAN.md](docs/TEST-PLAN.md) | Safe test in VirtualBox with your own eyes |
| [docs/INSTALLER-TEST-PLAN.md](docs/INSTALLER-TEST-PLAN.md) | Phase 3: test the installer on the virtual disk only |
| [docs/ROADMAP.md](docs/ROADMAP.md) | What is done, and later phases that need real hardware |

## What is in this project

| Path | What it is |
|---|---|
| `vanta/auto/config` | live-build settings: Debian 13, 64-bit PC, live user `vanta` |
| `vanta/config/package-lists/vanta.list.chroot` | The programs in the live system, all from Debian's official repositories |
| `vanta/config/bootloaders/` | Vanta boot menus: GRUB theme (`theme.txt`, background, PF2 fonts, highlight tiles) and ISOLINUX menu; the normal entry starts after 5 seconds |
| `vanta/config/includes.chroot/usr/share/backgrounds/vanta/` | Wallpaper SVGs (sources) and build-time PNGs for all four presets |
| `vanta/config/includes.chroot/usr/share/pixmaps/vanta-logo.svg` | Vanta logo |
| `vanta/config/includes.chroot/usr/share/color-schemes/` | `VantaDark`, `VantaCyber`, `VantaAmethyst`, `VantaLight` colour schemes |
| `vanta/config/includes.chroot/usr/share/plasma/` | Vanta Dark global theme (selectable in System Settings) with the Vanta startup splash, and the Vanta panel layout template |
| `vanta/config/includes.chroot/usr/share/sddm/themes/vanta/` | Vanta login screen (SDDM theme) |
| `vanta/config/includes.chroot/usr/share/plymouth/themes/vanta/` | Vanta boot splash (Plymouth theme) |
| `vanta/config/includes.chroot/etc/xdg/kdeglobals` | Makes the Vanta startup splash the default for every user |
| `vanta/config/includes.chroot/etc/sddm.conf.d/zz-vanta.conf` | Selects the Vanta login screen and the X11 Plasma session |
| `vanta/config/includes.chroot/usr/local/bin/vanta-look` | "Vanta Look": switch presets, reset colours and wallpaper |
| `vanta/config/includes.chroot/usr/local/bin/vanta-windows-apps` | "Vanta Windows Apps": set up Wine, install and run Windows apps, install and open Bottles |
| `vanta/config/includes.chroot/usr/local/bin/vanta-apps` | "Vanta Apps": graphical window with a list of common Windows apps and one-click install |
| `vanta/config/includes.chroot/usr/share/applications/vanta-apps.desktop` | Application menu entry for Vanta Apps |
| `vanta/config/includes.chroot/usr/local/bin/vanta-first-run` | Applies Vanta Dark colours and wallpaper once on first login |
| `vanta/config/includes.chroot/usr/local/bin/vanta-selftest` | Self-test that runs only inside the automatic test VM |
| `vanta/config/includes.chroot/usr/local/bin/vanta-test-run` | Test wrapper: runs the self-test, plus the installed-only performance and Windows app tests |
| `vanta/config/includes.chroot/usr/local/bin/vanta-perf-test` | Installed-only boot time and idle RAM measurement (writes `PERF|` lines and diagnostics) |
| `vanta/config/includes.chroot/usr/local/bin/vanta-winapp-test` | Installed-only real Windows app test (Notepad++ and 7-Zip) |
| `vanta/config/includes.chroot/usr/local/bin/vanta-live-session` | Makes live automatic login use the X11 Plasma session |
| `vanta/config/includes.chroot/etc/calamares/branding/vanta/` | Calamares installer branding |
| `vanta/config/hooks/normal/` | Build hooks: Bottles from Flathub, 32-bit Wine, Calamares branding, Vanta installer icon, live units and install test, installed GRUB theme and lock screen patch (`0600-vanta-themes`), Calamares shellprocess module for installed tweaks |
| `vanta/config/includes.chroot/etc/calamares/modules/shellprocess.conf` | Runs `vanta-install-tweaks` in the new system before the bootloader is installed |
| `build-iso.sh` | Builds the ISO on a Debian 13 or Ubuntu 24.04+ computer |
| `.github/workflows/build-iso.yml` | Builds the ISO, boots it in QEMU, runs the live self-test, and runs the disk install test, free on GitHub |
| `tools/boot-test.sh` | Boots an ISO in QEMU and collects the self-test report and screenshots |
| `tools/install-test.sh` | Runs the full disk install test: phase 1 installs to a virtual disk, phase 2 boots the installed disk and collects the report and screenshots |
| `tools/` | Artwork rendering, preset wallpaper generator, font downloader (`fetch-fonts.sh`), permission fixer, VM boot test (`boot-test.sh`) |
| `Join-Vanta-ISO.bat` | Windows helper: joins the three ISO parts into one ISO file |

## Ground rules

- Zero budget. Only free and open-source software from official sources.
- No telemetry, no unknown scripts, no copied Windows artwork or code.
- The ISO is unsigned until Phase 5. Only keep an ISO that you built yourself.

## The default wallpaper

![Vanta default wallpaper](vanta/config/includes.chroot/usr/share/backgrounds/vanta/vanta-wallpaper.svg)
