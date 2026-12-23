# How Vanta tests itself

Every time GitHub builds the Vanta ISO, two boot jobs start the ISO in a virtual machine and check it from the inside. Two install jobs then install Vanta to a virtual disk and check the installed system. No person clicks anything. The result is saved with the run.

## What the test does

1. **Build job** (`build`): builds the ISO in an official Debian 13 container, makes the checksum, and uploads:
   - `vanta-live-iso`: the ISO and its checksum (about 4.5 GB, zipped by GitHub).
   - `vanta-iso-part1`, `vanta-iso-part2`, `vanta-iso-part3`: the same ISO cut into three parts (about 1.5 GB each). They let smaller tools download the ISO.
   - `vanta-iso-parts-sha256`: checksums of the three parts.
2. **Boot jobs** (`boot-test`, two jobs in parallel): start the ISO in QEMU (the free virtual machine program) with KVM hardware acceleration, 4 GB RAM and no screen. One job boots legacy BIOS at 1024x768; the other boots UEFI (OVMF) at 1920x1080. Each gives the virtual machine a shared folder (9p), takes a screenshot every 2 seconds for the first 50 seconds (to catch the boot splash) and every 5 seconds after that, and takes extra screenshots when the self-test asks for one (lock screen and login screen).
3. **Self-test inside Vanta** (`vanta-selftest`): the ISO contains a small self-test. It starts only when it finds the shared folder, so a normal boot never runs it. It waits for the live desktop, then checks the desktop, the presets, the Vanta helpers, the Vanta theme files, Wine, Bottles and the installer branding. Then it locks the screen, asks for a screenshot, unlocks, logs out to the login screen, asks for a screenshot, and turns automatic login back on. Results go to `report.txt` in the shared folder.
4. **Upload and result**: the report, the self-test logs (`vanta-selftest.log`, `lock.log`, `session.log`, `vt-state.txt`, `sddm-greeter.log`), Calamares' test log and all screenshots (`shot-*.png`, `req-*.png`, including the Vanta Apps, Office, offline, Bottles and per-app `req-vanta-apps-*-{progress,done,app}.png` screenshots) are uploaded as the artifacts `vanta-boot-test-bios-1024x768` and `vanta-boot-test-uefi-1920x1080`. A job fails if the report is missing or has a `FAIL` line.
5. **Install jobs** (`install-test`, two jobs in parallel: BIOS 1024x768 and UEFI 1920x1080): these prove that Vanta installs to a disk and starts again from that disk. The job runs `tools/install-test.sh` in two phases:
   - **Phase 1 (`first`)**: boots the ISO with an empty 40 GiB virtual disk and a shared folder that contains a file named `install-mode`. In the live system, `vanta-install-test` starts the real Calamares window and drives it with `xdotool`: Welcome, Location, Keyboard, Partitions (click **Erase disk**), Users (pre-filled `Vanta User` / `vanta`, password typed in both boxes), Summary, Install. The host reads the screen text with `tesseract` OCR to find each step. Calamares then installs Vanta to the virtual disk. The screenshots `req-install-*.png`, the report `install-report.txt` and the Calamares log are uploaded.
   - **Phase 2 (`second`)**: boots only the installed virtual disk (no ISO) with the same UEFI variables, so the installed GRUB menu and system start by themselves. The installed system runs the same self-test in **installed** mode (it sees that `/` is on the disk, not a live overlay). Screenshots show the installed GRUB menu, the installed desktop, Vanta Look and the lock and login screens; `share/report.txt` has the installed checks. In the installed test, `vanta-test-run` starts `vanta-perf-test` before the self-test (cold boot time and idle RAM 60 s after the desktop, written as `PERF|` lines and `PASS|installed-boot-time` / `PASS|installed-idle-ram`, plus `perf-diagnostics.txt`). After the self-test it runs `vanta-apps-test` (every button in the Vanta Apps window: Firefox, Chrome, VLC, Steam, Choose your own .exe..., Office note, the offline error, and creating a bottle in Bottles with 7-Zip in it; 31 checks and 20 screenshots) and then `vanta-winapp-test` (downloads, installs, opens and checks Notepad++ and 7-Zip, with screenshots `req-winapp-npp.png` and `req-winapp-7zip.png`). On a normal boot and on the live ISO there is no host share, so those scripts exit at once. The job fails if the install report does not end with `DONE|ok=1`, if the installed report has a `FAIL` line or fewer than 120 passes, if a `PERF|` line, a `winapp` check, any of the 31 Vanta Apps checks or any of the 17 named Vanta Look setting checks is missing, or if a required screenshot is missing (including the 10 new `req-look-*.png` setting screenshots).

## What it checks

| Area | Checks |
|---|---|
| Desktop | `plasmashell` is running for the live user `vanta`; the session is X11 (`plasmax11.desktop`) |
| First login | marker file written; Vanta Dark colour scheme in `kdeglobals`; Vanta wallpaper set; bottom panel has Kickoff, pager, icon task bar, system tray, clock, show desktop; KDE Welcome Center does not open |
| Installer icon | the desktop icon says **Install Vanta** |
| Vanta Look window and presets | the GTK settings window opens (`look-window`, window id checked); each preset (`vanta-cyber`, `vanta-amethyst`, `vanta-light`, `vanta-dark`) sets its colour scheme, wallpaper and marker; `reset` puts back the Vanta Dark colours and wallpaper; `list` marks the current preset |
| Vanta Look settings (each control changed, checked in `look.conf` and the live KDE/system config, screenshotted, then reset) | Descriptions: `look-descriptions` (every control has a non-empty plain-English description). Sound: `look-sound-off` (sounds off, volume 35 saved, play-sound skipped), `look-sound-play` (four WAV files open/close/error/login exist, scaled volume file exists, play-sound logged), screenshot `req-look-sound.png`. Animation: `look-animation` (off=0, fast=0.5, normal=1, relaxed=2 in `kdeglobals` `AnimationDurationFactor` and `look.conf`), preview window screenshot `req-look-animation.png`. Window shape: `look-corners-effect` (KWin Rounded Corners plugin and shader installed), `look-corners` (kwinrc enabled off/on, `Size=28`, `InactiveCornerRadius=28`), next-window screenshot `req-look-corners.png`. Panel: `look-panel-top`, `look-panel-left`, `look-panel-options` (live Plasma panel state for all four positions, height 72, floating off, auto hide on), screenshots `req-look-panel.png` and `req-look-panel-side.png`. Accent: `look-accent-cyan` (`AccentColor` and `[Colors:Selection] BackgroundNormal` = `34,211,238`), `look-accent-custom` (`#FF8800` -> `255,136,0`), Vanta Apps window screenshot `req-look-accent.png`. Wallpaper: `look-wallpaper-custom` (own PNG validated, copied, set on desktop and lock screen), `look-wallpaper-bad` (text file rejected with a clear error and wallpaper unchanged), screenshot `req-look-wallpaper.png`. Fonts: `look-fonts` (sizes 9/10/12 in `kdeglobals` font keys, installed family saved via `fc-list`), next-window screenshot `req-look-fonts.png`. Branding: `look-branding` (off -> non-Vanta login theme and `text` boot; plain dark -> `vanta-plain` login and `text` boot; plain theme has no Vanta wordmark), `look-branding-on` (back to `vanta` login and `vanta` boot), screenshot `req-look-branding.png`. Reset: `look-reset-everything` (mixed settings then reset: `look.conf` defaults, VantaDark, wallpaper, kwinrc corners, animation, accent, font, panel state, lock wallpaper, login and boot theme, panel applets), screenshot `req-look-reset.png` |
| First-login script | a second run changes nothing |
| Menu entries | `vanta-look.desktop`, `vanta-windows-apps.desktop` and `vanta-apps.desktop` exist, their commands are executable, their icons exist |
| Vanta Apps | the window lists Firefox, Chrome, 7-Zip, Notepad++, VLC, Office and Steam; the window opens from the menu entry (`vanta-apps-window`) and a screenshot is saved; a scripted install of 7-Zip through the same window code writes `Done: 7-Zip is installed.` and the result screenshot is saved; the installed 7-Zip File Manager opens on the desktop with a test archive and a screenshot is saved |
| Vanta Windows Apps | the dialog opens; `wine --version` works; `wine-setup` creates the Wine prefix, sets Windows 10 mode, and a second run is quick; `wine notepad` opens |
| Bottles | installed as a system Flatpak; flatpak remote `flathub` exists; Bottles itself starts and shows a window on the desktop (`bottles-launch`, screenshot `req-bottles.png`) |
| Installer | `settings.conf` says `branding: vanta`; `branding.desc`, `show.qml` and the two PNG images exist; Calamares starts headless and logs `Loaded branding component \"vanta\"` |
| Vanta login screen | SDDM theme files (`theme.conf`, `Main.qml`, `metadata.desktop` with `QtVersion=6`, `bg.png`, `logo.png`) are installed; `/etc/sddm.conf.d/zz-vanta.conf` selects `Theme Current=vanta`; the SDDM greeter starts with the theme; screenshot `req-login.png` is taken; automatic login works again afterwards (`login-autologin`) |
| Vanta fonts | Archivo Black and Barlow Condensed files are installed and known to fontconfig |
| Vanta boot splash | Plymouth theme files (`vanta.plymouth`, `vanta.script`, pictures) are installed; `/etc/plymouth/plymouthd.conf` uses `Theme=vanta`; the Vanta theme is inside the initramfs |
| Vanta startup splash | `Splash.qml` and its pictures are in `org.vanta.dark.desktop`; `/etc/xdg/kdeglobals` sets `[KSplash] Theme=org.vanta.dark.desktop` |
| Vanta lock screen | Vanta `LockScreenUi.qml` and logo are installed in the Plasma shell package; the patch hides the Virtual Keyboard button and removes the Sleep and Switch User actions; `kscreenlockerrc` uses the Vanta wallpaper; the lock screen starts after the lock request; screenshots `req-lock.png` and `req-lock2.png` are taken |
| Vanta boot menu | GRUB theme files (`theme.txt`, background pictures, PF2 fonts, highlight tiles) are installed; the live `config.cfg` uses the Vanta theme, default entry 0 and timeout 5; ISOLINUX menu files use the Vanta colours and **Boot Vanta Linux** |
| Installed system (only in the install test, installed mode) | `/` is ext4 on the virtual disk (no live overlay); the kernel command line has `root=` and no `boot=live`; user `vanta` has home `/home/vanta` and is in `sudo`; `live-boot` is removed and the live session unit is off; `/etc/sddm.conf.d/zz-vanta.conf` selects `Session=plasmax11.desktop`; GRUB theme files are in `/boot/grub/themes/vanta` and `/etc/default/grub` plus `grub.cfg` use the Vanta theme, fonts, default entry 0 and timeout 5; Calamares installer settings are removed and the Vanta branding stays; the desktop has no live installer icon; the SDDM theme and login screen still work |
| Performance (installed test only) | `installed-boot-time`: cold boot from the GRUB menu (5 s timeout) to `plasmashell` running, from `/proc/uptime`; `installed-idle-ram`: `MemTotal - MemAvailable` 60 s after the desktop with nothing open. `PERF|` lines also record kernel time, host elapsed time, available/total/free/cached RAM and when the first-login look was applied. See [PERFORMANCE.md](PERFORMANCE.md). |
| Windows apps (installed test only) | `winapp-download`: Notepad++ 8.9.9.1 x64 and 7-Zip x64 installers downloaded inside the VM; `winapp-notepadpp-install`, `winapp-notepadpp-save` (typed text saved with Ctrl+S is in the file on disk), `winapp-notepadpp-window` (visible window and screenshot); `winapp-7zip-install`, `winapp-7zip-archive` (`7z` creates and lists an archive of the saved file), `winapp-7zip-window` (7-Zip File Manager window and screenshot). See [WINDOWS-APPS.md](WINDOWS-APPS.md). |
| Vanta Apps buttons (installed test only) | 31 checks in `vanta-apps-test`: Firefox, Chrome, VLC and Steam (`progress`, `done`, `install`, `app` for each: progress screenshot, outcome screenshot, `Done: X is installed.` message, app window screenshot); Choose your own .exe... (`choose`, `progress`, `done`, `install`, `app`: file picker, progress, 7-Zip window, `Done: 7zFM.exe finished.`); Office note (`office-label`, `office-shot`, `office`: honest row text, note dialog screenshot, note opens); offline (`offline-shot`, `offline-error`, `offline-restore`: clear error under 90 s with network off, screenshots, network restored); Bottles (`bottles-bottle-create`, `bottles-bottle-install`, `bottles-bottle-7zip`, `bottles-bottle-gui`: bottle `VantaTest` created with Bottles' own CLI, 7-Zip installed and opened from it, Bottles window screenshot). See [WINDOWS-APPS.md](WINDOWS-APPS.md). |

The live self-test has 84 checks. The installed self-test has 96 checks (69
old checks plus 27 new Vanta Look setting checks: 2 performance checks and 7
Windows app checks are included in vanta-test-run's merged report). In the
full installed-system workflow, `vanta-apps-test` adds 31 more checks, so the
installed report has 127 checks. The report uses one line per check:
`PASS|name|detail`, `FAIL|name|detail` or `INFO|name|detail`, and ends with
`DONE|pass=N fail=M`.

## How to read the result

1. Open the run at `https://github.com/ardyntech91/vanta/actions`.
2. Open the job **boot-test (bios-1024x768, bios, std)** or **boot-test (uefi-1920x1080, uefi, 1920)** and the step **Boot Vanta in the VM and run the self-test**. The end of that step prints the whole report.
3. Or download the artifact **vanta-boot-test-bios-1024x768** or **vanta-boot-test-uefi-1920x1080** and open `share/report.txt`, `req-login.png`, `req-lock.png` and the early `shot-*.png` screenshots.

## Run it on your own Linux computer

You need `qemu-system-x86`, `netpbm` (for `pnmtopng`), `python3`, and `tesseract-ocr` (optional). `/dev/kvm` makes it fast; without it QEMU falls back to slow software emulation.

```sh
sh tools/boot-test.sh vanta/live-image-amd64.hybrid.iso boot-test 1500
```

The script boots the ISO, presses nothing (the boot menu starts by itself after 5 seconds), waits for `report.txt` to end with `DONE`, stops the virtual machine, and prints the report and the list of files. To boot UEFI at 1920x1080 instead, run:

```sh
VANTA_FIRMWARE=uefi VANTA_VIDEO=1920 sh tools/boot-test.sh vanta/live-image-amd64.hybrid.iso boot-test-uefi 1800
```

This needs the `ovmf` package for the UEFI firmware files.

## Limits

- QEMU is not VirtualBox. The test proves the ISO boots, installs to a virtual disk and starts again from that disk on emulated hardware. VirtualBox has its own graphics and USB code, so a VirtualBox test in [TEST-PLAN.md](TEST-PLAN.md) is still worth doing with your own eyes. The test screenshots show the boot menu, boot splash, startup splash, lock screen and login screen in QEMU only.
- The install test uses a virtual disk in QEMU only. It does not touch a real disk, and it does not test Wi-Fi, sound, suspend or real graphics cards. That is Phase 4 in [ROADMAP.md](ROADMAP.md).
- QEMU has no sound card in these tests, so the self-test proves the sound files, volume scaling, config and player log; it does not hear the sound. The animation preview, next-window corner and font screenshots are in the saved artifacts; boot splash and login branding changes are checked in `plymouthd.conf`, `zzz-vanta-user.conf`, the plain theme files and the initramfs rebuild, not by a second reboot for every theme.
