# Vanta roadmap

This file records the phases that need real hardware, a real test, or work that cannot finish in the cloud workspace.

## Done in this repository (written, not yet seen on screen)

| Phase | What | Where |
|---|---|---|
| 1 | Debian 13 + KDE Plasma live ISO recipe, Vanta wallpaper and logo, Vanta Dark colour scheme, first-login script | `vanta/`, `tools/` |
| 2 | Four presets, Vanta Dark global theme, Vanta panel layout, Vanta Look helper, Vanta Windows Apps helper, Wine + Bottles | `vanta/config/includes.chroot/`, `vanta/config/hooks/` |
| 3 | Calamares installer branding and installer test plan | `etc/calamares/branding/vanta/`, `docs/INSTALLER-TEST-PLAN.md` |

The ISO builds for free on GitHub Actions. Nothing has been booted yet; the virtual machine tests are the next check.

## Phase 4: real hardware test (Tarik's Windows PC or a USB stick test)

Needs: a spare USB stick (8 GB or more), a real PC, and a way to boot from USB.

1. Write the ISO to a USB stick with a free tool (for example balenaEtcher or Rufus). This erases the stick.
2. Boot the PC from the stick in **live mode**. Do not install to the real disk yet.
3. Check: Wi-Fi, sound, graphics (no flicker), suspend, touchpad, USB ports, battery, a few minutes idle (no overheat or fan noise).
4. Record the PC model, graphics card and Wi-Fi card. Fix any missing firmware package in the recipe.
5. Try the installer on real hardware only after Phase 3 passes in the VM, and only after making a backup.

What cannot be checked in a cloud workspace: graphics drivers, Wi-Fi firmware, sound, suspend, real disk install, boot on UEFI and legacy BIOS.

## Phase 5: release and safety

- Sign the ISO and publish the SHA-256 checksum with it.
- Publish a GitHub Release with the ISO attached (artifact files expire after 14 days).
- Write a simple "check the checksum" guide for Windows.
- Publish the exact source (already public on GitHub) with build instructions so anyone can rebuild it.
- No telemetry. No closed-source parts. Keep every source listed in `docs/BUILD.md`.

## Phase 6: later desktop work (needs screen testing)

- SDDM Vanta login theme.
- GRUB boot menu theme and Plymouth boot splash theme.
- Lock screen layout (QML), sound pack and animation preset.
- A real "Vanta Settings" app with a visual colour editor (maybe in Rust, as a Vanta tool, not as a Windows compatibility layer).
- Installer refinements: automatic Vanta theming for the new user, optional extra apps, "Try or Install" boot menu.
- Optional: KDE apps added by default (Kate, Spectacle, Ark, Gwenview, VLC), and a Vanta app list in `vanta/config/package-lists/`.

## Ground rules that never change

- Zero budget. Free and open-source software from official sources only.
- No copied Windows artwork or code.
- No anti-cheat bypass. Games with kernel-level anti-cheat will not run.
- Everything in the look stays changeable by the user.
