# Vanta roadmap

This file records what has been tested, and the work that needs real hardware or a real disk install.

## Done and tested in the live virtual machine (QEMU, KVM)

Every push builds the ISO on GitHub Actions and then boots it in a virtual machine that runs the self-test inside the live system. See [SELF-TEST.md](SELF-TEST.md).

| Phase | What | Where | Tested by the self-test |
|---|---|---|---|
| 1 | Debian 13 + KDE Plasma live ISO, Vanta wallpaper and logo, boot menu that starts after 5 seconds, first-login script | `vanta/`, `tools/` | live desktop starts as `vanta`; Vanta Dark colours and wallpaper; bottom panel with Kickoff, pager, icon tasks, tray, clock, show desktop |
| 2 | Four presets, Vanta Dark global theme (selectable in System Settings), Vanta panel layout template, Vanta Look helper, Vanta Windows Apps helper, Wine (32-bit and 64-bit), Bottles from Flathub, no KDE Welcome Center | `vanta/config/includes.chroot/`, `vanta/config/hooks/` | all presets apply and reset; helper windows open; Wine Notepad runs; Bottles is installed |
| 3 | Calamares installer with Vanta branding, "Install Vanta" desktop icon and menu entry | `etc/calamares/branding/vanta/`, hooks | Calamares starts headless and logs `Loaded branding component "vanta"`; icon says Install Vanta |
| 3c | Full disk install test: automatic Calamares install from the ISO to a 25 GiB virtual disk, then boot the installed disk alone | `vanta-install-test`, `tools/install-test.sh`, workflow `install-test` job, `vanta-install-tweaks` shellprocess module | run 51230410767: BIOS and UEFI installs finished (`DONE|ok=1|installed`), the installed disks booted with no live session, and the installed self-test passed 52/52 checks in both (desktop, user, login screen, lock screen, GRUB theme, no live-boot) |
| 3b | Vanta look before the desktop: Vanta GRUB boot menu (UEFI and installed disk) and ISOLINUX menu (BIOS), Plymouth boot splash, Plasma startup splash, SDDM login screen, lock screen with Vanta logo, clock, wallpaper and hidden Virtual Keyboard / Sleep / Switch User actions, Archivo Black and Barlow Condensed fonts | `/usr/share/vanta/grub-theme/`, `/boot/grub/themes/vanta/`, `/usr/share/plymouth/themes/vanta/`, `/usr/share/sddm/themes/vanta/`, `org.vanta.dark.desktop/contents/splash/`, `/etc/xdg/kdeglobals`, hook `0600-vanta-themes` | theme files, fonts, settings and initramfs are checked; screenshots show the boot menu (BIOS ISOLINUX and UEFI and installed GRUB), boot splash, startup splash, lock screen and login screen in QEMU |

## What the automatic test cannot cover

- VirtualBox graphics and USB behaviour (QEMU is used for the automatic test). Use [TEST-PLAN.md](TEST-PLAN.md) for a VirtualBox check with your eyes.
- An install on real hardware or to a real disk. Use [INSTALLER-TEST-PLAN.md](INSTALLER-TEST-PLAN.md) on a virtual disk only.

## Phase 4: real hardware test (Tarik's Windows PC or a USB stick test)

Needs: a spare USB stick (8 GB or more), a real PC, and a way to boot from USB.

1. Write the ISO to a USB stick with a free tool (for example balenaEtcher or Rufus). This erases the stick.
2. Boot the PC from the stick in **live mode**. Do not install to the real disk yet.
3. Check: Wi-Fi, sound, graphics (no flicker), suspend, touchpad, USB ports, battery, a few minutes idle (no overheat or fan noise).
4. Record the PC model, graphics card and Wi-Fi card. Fix any missing firmware package in the recipe.
5. Try the installer on real hardware only after Phase 3 passes in the VM, and only after making a backup.

What cannot be checked in a cloud workspace: graphics drivers, Wi-Fi firmware, sound, suspend and a real disk install. Legacy BIOS and UEFI boot are checked in QEMU only, not on real hardware.

## Phase 5: release and safety

- Done: GitHub Release Vanta 1.0 (tag `v1.0`, latest release) carries the tested ISO parts, both SHA-256 files and `Join-Vanta-ISO.bat`.
- Done: the site has download buttons, SHA-256 values, ISO contents, USB install steps and known limits.
- Done: simple "check the checksum" guides for Windows and Linux (site, README and `docs/INSTALL-FROM-WINDOWS.md`).
- Done: the exact source is public on GitHub with build instructions in `docs/BUILD.md`.
- The ISO is still unsigned; SHA-256 checks are published with it.
- No telemetry. No closed-source parts. Keep every source listed in `docs/BUILD.md`.

## Phase 6: later desktop work (needs screen testing)

- Further lock screen layout changes, sound pack and animation preset.
- A real "Vanta Settings" app with a visual colour editor (maybe in Rust, as a Vanta tool, not as a Windows compatibility layer).
- Installer refinements: automatic Vanta theming for the new user, optional extra apps, "Try or Install" boot menu.
- Optional: KDE apps added by default (Kate, Spectacle, Ark, Gwenview, VLC), and a Vanta app list in `vanta/config/package-lists/`.

## Ground rules that never change

- Zero budget. Free and open-source software from official sources only.
- No copied Windows artwork or code.
- No anti-cheat bypass. Games with kernel-level anti-cheat will not run.
- Everything in the look stays changeable by the user.
