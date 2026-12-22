# How Vanta tests itself

Every time GitHub builds the Vanta ISO, a second job boots the ISO in a virtual machine and checks it from the inside. No person clicks anything. The result is saved with the run.

## What the test does

1. **Build job** (`build`): builds the ISO in an official Debian 13 container, makes the checksum, and uploads:
   - `vanta-live-iso`: the ISO and its checksum (about 4.5 GB, zipped by GitHub).
   - `vanta-iso-part1`, `vanta-iso-part2`, `vanta-iso-part3`: the same ISO cut into three parts (about 1.5 GB each). They let smaller tools download the ISO.
   - `vanta-iso-parts-sha256`: checksums of the three parts.
2. **Boot job** (`boot-test`): starts the ISO in QEMU (the free virtual machine program) with KVM hardware acceleration, 4 GB RAM and no screen. It gives the virtual machine a shared folder (9p) and takes a screenshot every 15 seconds.
3. **Self-test inside Vanta** (`vanta-selftest`): the ISO contains a small self-test. It starts only when it finds the shared folder, so a normal boot never runs it. It waits for the live desktop, then checks the desktop, the presets, the Vanta helpers, Wine, Bottles and the installer branding. Results go to `report.txt` in the shared folder.
4. **Upload and result**: the report, the self-test log, Calamares' test log, the display state log (`vt-state.txt`) and all screenshots are uploaded as the artifact `vanta-boot-test`. The job fails if the report is missing or has a `FAIL` line.

## What it checks

| Area | Checks |
|---|---|
| Desktop | `plasmashell` is running for the live user `vanta`; the session is X11 (`plasmax11.desktop`) |
| First login | marker file written; Vanta Dark colour scheme in `kdeglobals`; Vanta wallpaper set; bottom panel has Kickoff, pager, icon task bar, system tray, clock, show desktop; KDE Welcome Center does not open |
| Installer icon | the desktop icon says **Install Vanta** |
| Vanta Look | the dialog opens; each preset (`vanta-cyber`, `vanta-amethyst`, `vanta-light`, `vanta-dark`) sets its colour scheme, wallpaper and marker; `reset` puts back the Vanta Dark colours and wallpaper; `list` marks the current preset |
| First-login script | a second run changes nothing |
| Menu entries | `vanta-look.desktop` and `vanta-windows-apps.desktop` exist, their commands are executable, their icons exist |
| Vanta Windows Apps | the dialog opens; `wine --version` works; `wine-setup` creates the Wine prefix, sets Windows 10 mode, and a second run is quick; `wine notepad` opens |
| Bottles | installed as a system Flatpak; flatpak remote `flathub` exists |
| Installer | `settings.conf` says `branding: vanta`; `branding.desc`, `show.qml` and the two PNG images exist; Calamares starts headless and logs `Loaded branding component "vanta"` |

The report uses one line per check: `PASS|name|detail`, `FAIL|name|detail` or `INFO|name|detail`, and ends with `DONE|pass=N fail=M`.

## How to read the result

1. Open the run at `https://github.com/ardyntech91/vanta/actions`.
2. Open the job **boot-test** and the step **Boot Vanta in the VM and run the self-test**. The end of that step prints the whole report.
3. Or download the artifact **vanta-boot-test** and open `share/report.txt` and the `shot-*.png` screenshots.

## Run it on your own Linux computer

You need `qemu-system-x86`, `netpbm` (for `pnmtopng`), `python3`, and `tesseract-ocr` (optional). `/dev/kvm` makes it fast; without it QEMU falls back to slow software emulation.

```sh
sh tools/boot-test.sh vanta/live-image-amd64.hybrid.iso boot-test 1500
```

The script boots the ISO, presses nothing (the boot menu starts by itself after 5 seconds), waits for `report.txt` to end with `DONE`, stops the virtual machine, and prints the report and the list of files.

## Limits

- QEMU is not VirtualBox. The test proves the ISO boots and the live system works on emulated hardware. VirtualBox has its own graphics and USB code, so a VirtualBox test in [TEST-PLAN.md](TEST-PLAN.md) is still worth doing with your own eyes.
- The test does not install Vanta to a disk. That is [INSTALLER-TEST-PLAN.md](INSTALLER-TEST-PLAN.md).
- The test cannot check Wi-Fi, sound, suspend, or real graphics cards. That is Phase 4 in [ROADMAP.md](ROADMAP.md).
