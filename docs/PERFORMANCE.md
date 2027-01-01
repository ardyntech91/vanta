# Vanta performance

This page records how fast the installed Vanta system starts and how much
memory it uses at idle, what changed to make it lighter, and what stayed the
same.

## How the numbers are measured

The measurement runs on the **installed** system (not the live ISO) in the
same QEMU virtual machine as the install test (`tools/install-test.sh`):

- QEMU with KVM, 2 CPUs, 4096 MB RAM, q35 machine, one 25 GiB virtio disk,
  user-mode network.
- BIOS job: SeaBIOS and standard VGA at 1024x768.
- UEFI job: OVMF and virtio-vga at 1920x1080.
- Cold boot: the VM starts from power-off, shows the installed Vanta GRUB
  menu, starts the installed system and automatically logs in to the Plasma
  desktop.

The main numbers recorded for each firmware are:

1. **Cold boot from the GRUB menu to the Vanta desktop.**
   `vanta-perf-test` runs before any other test window opens. It polls for
   `plasmashell` for user `vanta` every 0.5 s and reads `/proc/uptime`. The
   reported value is:
   `5 s (GRUB menu timeout) + kernel start to plasmashell running`.
   The report also records the kernel-only time
   (`boot_kernel_to_desktop_s`) and the host's elapsed time from QEMU start
   to the desktop (`boot_vm_start_to_desktop_s`).
2. **Idle RAM 60 seconds after the desktop is up, with nothing open.**
   At `/proc/uptime` = desktop time + 60 s, `vanta-perf-test` reads
   `/proc/meminfo` and reports `MemTotal - MemAvailable` in MB, plus
   `MemAvailable`, `MemFree` and `Cached`.

The result lines are written to the shared folder (`report.txt`) and the raw
details to `perf-diagnostics.txt`:

```text
PERF|boot_grub_to_desktop_s|<seconds>
PERF|boot_kernel_to_desktop_s|<seconds>
PERF|boot_grub_wait_s|5
PERF|boot_vm_start_to_desktop_s|<seconds>
PERF|idle_uptime_s|<seconds>
PERF|idle_ram_used_mb|<MB>
PERF|idle_ram_available_mb|<MB>
PERF|idle_ram_total_mb|<MB>
PERF|first_look_applied_s|<seconds of uptime when the first-login look was applied>
PASS|installed-boot-time|...
PASS|installed-idle-ram|...
```

From Piece 27, three extra clean cold boots per firmware (`perf-boot-1`,
`perf-boot-2`, `perf-boot-3`) record `PERF|boot_<n>_grub_to_desktop_s|` in
`reboot-report.txt`. Five everyday apps (Firefox, Vanta Control Centre,
Dolphin, Spectacle and the terminal) are each launched three times after a
page-cache drop (cold) and three times warm; `vanta-perf-test` writes each
sample and the median (`PERF|app_launch_<name>_cold_ms|` and `_warm_ms|`).

The install test fails if the `PERF|boot_grub_to_desktop_s|` or
`PERF|idle_ram_used_mb|` line is missing. The diagnostics file contains
`systemd-analyze blame`, running services, enabled units, unit states, user
autostart files, processes by RSS, `free -m`, hardware and listening sockets.

On a normal boot there is no test host share, so `vanta-perf-test` exits at
once and the desktop never runs it. The service only starts the test wrapper
`vanta-test-run`; on the live ISO and on the installer boot the wrapper
starts the normal self-test as before.

To repeat it, run the install test (BIOS or UEFI):

```sh
sh tools/install-test.sh vanta/live-image-amd64.hybrid.iso install-test 2400
VANTA_FIRMWARE=uefi VANTA_VIDEO=1920 sh tools/install-test.sh vanta/live-image-amd64.hybrid.iso install-test-uefi 2400
```

Then read `install-test/second/share/report.txt` (`PERF|` and
`PASS|installed-boot-time` / `PASS|installed-idle-ram`) and
`install-test/second/share/perf-diagnostics.txt`.

## Before and after

One sample per firmware and per build. QEMU/KVM timing moves by about
±0.5–1 s between runs, so changes smaller than that are noise.

Piece 24 baseline run: GitHub Actions run **51241038889** (commit `591e914`,
before the performance changes). Final run: GitHub Actions run **51258117104**
(commit `88d7909`, after the Piece 24 changes). Both runs are full suite runs:
build, live boot BIOS and UEFI, install test BIOS and UEFI.

| Measurement | BIOS before | BIOS after | UEFI before | UEFI after |
|---|---|---|---|---|
| Cold boot, GRUB menu to desktop | **14.8 s** | **13.3 s** | **14.2 s** | **13.0 s** |
| Kernel start to plasma desktop | 9.82 s | 8.32 s | 9.17 s | 8.04 s |
| Host time, QEMU start to desktop | 19 s | 19 s | 20 s | 16 s |
| Idle RAM used (60 s after desktop) | **1225 MB** | **1009 MB** | **1324 MB** | **1047 MB** |
| Idle RAM available | 2696 MB | 2910 MB | 2589 MB | 2868 MB |
| Total RAM seen by the system | 3921 MB | 3919 MB | 3913 MB | 3915 MB |
| First-login Vanta look applied (uptime) | not recorded | 18 s | not recorded | 19 s |

**Idle RAM went down by 216 MB on BIOS (1225 → 1009 MB, −18%) and by 277 MB
on UEFI (1324 → 1047 MB, −21%).**

**Cold boot from GRUB to desktop went down by 1.5 s on BIOS (14.8 → 13.3 s)
and by 1.2 s on UEFI (14.2 → 13.0 s) in the final run.** Boot time on this
shared runner moves by about ±1 s between runs: an intermediate build (run
51249369726) measured BIOS 14.8 s and UEFI 15.4 s with idle RAM 987 MB and
1066 MB. So treat the RAM saving as the reliable gain, and the boot gain as
small and close to noise. The boot time is mostly the kernel, SDDM and Plasma
startup plus the fixed 5 s GRUB menu wait; the removed services were mostly
not on Plasma's critical path.

The exact command lines used for the final run, checksums and test counts are
in [SELF-TEST.md](SELF-TEST.md) and the release notes for Vanta 1.0 (tag `v1.0`).

### Piece 26 follow-up (welcome, everyday tools and faster feel)

Before: run **51944787427** (commit `385bbd8`), first installed boot.
After: run **51955221113** (commit `76c0abe`), first installed boot, UEFI job
green with `DONE|pass=164 fail=0` and reboot `DONE|pass=52 fail=0`.
The BIOS job in that run had a reboot-phase autologin retry problem; the
test script was fixed in `c05702d` and a new full run followed. The boot and
idle numbers below are from the first installed boot before any test work.

| Measurement | BIOS before | BIOS after | UEFI before | UEFI after |
|---|---|---|---|---|
| Cold boot, GRUB menu to desktop | 13.2 s | 16.1 s | 13.1 s | 15.2 s |
| Kernel start to plasma desktop | 8.2 s | 11.10 s | 8.10 s | 10.24 s |
| Idle RAM used (60 s after desktop) | 1040 MB | 1057 MB | 1109 MB | 1106 MB |
| Idle RAM available | not recorded | 2864 MB | 2806 MB | 2809 MB |
| Control Centre window from menu click | not recorded | 3195 ms (reopen after boot) | 658 ms | 990 ms |

Boot in this shared runner moved up by 2–3 s in the Piece 26 run. Idle RAM
stayed the same (1106 MB vs 1109 MB on UEFI). The new tools add small login
autostart work (clipboard history) and several installed Plasma packages;
QEMU/KVM timing also moves by about ±1 s between runs. The boot number did
not improve in this sample.

App launch measurements are new in Piece 26 (`vanta-perf-test` runs each app
twice, cold then warm, and records the first visible window). There was no
earlier app-launch sample, so this is a first measurement, not a before/after
gain:

| App launch, UEFI after | Cold | Warm |
|---|---|---|
| Vanta Control Centre | 1081 ms | 861 ms |
| Dolphin file manager | 515 ms | 516 ms |
| Spectacle screenshot tool | 750 ms | 609 ms |

BIOS in the same run measured Control Centre 1104/697 ms, Dolphin 602/476 ms
and Spectacle 1313/536 ms. `vanta-look` now turns the KWin blur effect off
when it applies animation settings; the render work is lower, but no frame
time was measured in this run.

### Piece 27 follow-up (boot regression, launch samples and everyday tools)

Before commit: `a466b66` (Piece 26 follow-up). After: GitHub Actions run
**51990106016** (commit `2f12d3c`). Both install jobs passed:
`DONE|pass=172 fail=0` for the installed report and `DONE|pass=55 fail=0`
for the reboot report, on BIOS and UEFI.

The boot fix removes the second Qlipper login start (the package autostart is
hidden and `vanta-clipboard-start` starts one delayed `qlipper` after the
desktop is up). `vanta-look` caches the installed font list
(`~/.cache/vanta/fonts.txt`, 7-day age) instead of running `fc-list` on every
call, and Firefox gets startup preferences plus a normal window close.

Three cold boot samples per firmware, measured in separate installed-disk
boots (`boot_grub_to_desktop_s`):

| Firmware | Before samples (run ids) | Before median | After samples (perf-boot 1–3) | After median | Change |
|---|---|---|---|---|---|
| BIOS | 13.2 s (51967054877), 13.9 s (51980903869), 16.1 s (51955221113, commit `76c0abe`; reboot phase failed but the first boot is valid) | **13.9 s** | 11.6, 11.6, 11.8 s | **11.6 s** | −2.3 s (−17%) |
| UEFI | 15.3 s (51967054877), 15.3 s (51978120728), 13.0 s (51980903869) | **15.3 s** | 11.9, 11.8, 13.9 s | **11.9 s** | −3.4 s (−22%) |

First installed boot in the after run: BIOS **13.1 s** (kernel 8.14 s, idle
RAM 1060 MB) and UEFI **12.8 s** (kernel 7.77 s, idle RAM 1123 MB). This is
3.0 s faster than the Piece 26 BIOS boot (16.1 s) and 2.4 s faster than the
Piece 26 UEFI boot (15.2 s). The three-run medians above are below the Piece
24 pre-regression values (13.3 s BIOS, 13.0 s UEFI) on this runner sample.

App launch medians after the fix (three cold and three warm samples per app,
run 51990106016):

| App | BIOS cold / warm | UEFI cold / warm |
|---|---|---|
| Firefox | 1402 / 1139 ms | 1360 / 1033 ms |
| Vanta Control Centre | 736 / 605 ms | 632 / 542 ms |
| Dolphin | 564 / 370 ms | 493 / 276 ms |
| Spectacle | 631 / 535 ms | 803 / 573 ms |
| Terminal | 409 / 258 ms | 446 / 285 ms |

Before values for the three apps that Piece 26 measured are from run
**51955221113** (one cold/warm sample, commit `76c0abe`): UEFI Control Centre
1081/861 ms, Dolphin 515/516 ms, Spectacle 750/609 ms; BIOS Control Centre
1104/697 ms, Dolphin 602/476 ms, Spectacle 1313/536 ms. Control Centre (the
slowest UEFI cold app and the slowest warm app in that baseline) is **42%
faster cold and 37% faster warm on UEFI** (BIOS 33% cold, 13% warm). Firefox and the terminal were added to the
harness in Piece 27. Firefox's before-prefs sample (run 51981245448) was
1418/1145 ms on UEFI and 1806/1402 ms on BIOS, so the preferences and clean
window close cut Firefox by 4%/10% on UEFI and 22%/19% on BIOS. Firefox is
now the slowest measured app and is still above the one-quarter target.

### Piece 28 follow-up (Firefox launch, warm profile and policy)

Before: GitHub Actions run **51990106016** (commit `2f12d3c`, Piece 27).
After: run **52038168271** (commit `40d6580`). Both install jobs passed
`DONE|pass=175 fail=0` and both reboot reports passed `DONE|pass=55 fail=0`.
The Wine relaunch job in that run reached its old 40-minute install limit
before it could start its checks; the script now raises the install limit to
at least 50 minutes (3000 seconds) and the job limit is 90 minutes.

Firefox now starts through `/usr/local/bin/vanta-firefox` with
`--no-remote --new-instance --profile ~/.mozilla/firefox/vanta-profile`.
`/usr/local/bin/vanta-firefox-setup` copies a build-time warm profile to the
user on first boot. A policy file in `/etc/firefox/policies/policies.json`
and `/usr/share/firefox-esr/distribution/policies.json` turns off telemetry,
Remote Settings and captive portal checks, and `user.js` sets the tuned
preferences. The installed test now checks `firefox-policy`,
`firefox-warm-profile` (`startupcache_kb=456`) and `firefox-launcher`.

Firefox launch median (three cold and three warm samples per app; same
harness and QEMU settings as Piece 27):

| App launch median | BIOS before | BIOS after | Change | UEFI before | UEFI after | Change |
|---|---|---|---|---|---|---|
| Firefox cold | 1402 ms | 1307 ms | −6.8% | 1360 ms | 1466 ms | +7.8% (slower) |
| Firefox warm | 1139 ms | 915 ms | −19.7% | 1033 ms | 1079 ms | +4.5% (slower) |

The target was a 25% cut. The best measured result is **19.7% faster on
BIOS warm launch**. BIOS cold fell 6.8%. On UEFI both samples were slower
than Piece 27. The target is **not met** in QEMU.

Other apps in the same after run:

| App launch, BIOS after | Cold | Warm | UEFI after cold / warm |
|---|---|---|---|
| Vanta Control Centre | 700 ms | 556 ms | 833 / 617 ms |
| Dolphin file manager | 471 ms | 381 ms | 505 / 402 ms |
| Spectacle screenshot tool | 574 ms | 456 ms | 664 / 479 ms |
| Terminal | 366 ms | 265 ms | 515 / 373 ms |

Piece 27 values were BIOS 736/605 (Control Centre), 564/370 (Dolphin),
631/535 (Spectacle) and 409/258 ms (terminal); UEFI 632/542, 493/276,
803/573 and 446/285 ms. On UEFI, Control Centre, Dolphin and the terminal
were also slower than Piece 27, while Spectacle was faster. On BIOS, most
other apps were slightly faster too. So the UEFI run looks like a slower
runner sample, not a Firefox-only slowdown, and this run cannot show a
Firefox gain on UEFI. In QEMU most of the launch time is process start,
X11 window creation and Gecko start; the files are already in the page
cache even for the "cold" sample. The warm profile and policy remove startup
work, but they do not remove that fixed cost.

First installed boot and idle RAM:

| Measurement | BIOS before | BIOS after | UEFI before | UEFI after |
|---|---|---|---|---|
| Cold boot, GRUB menu to desktop | 13.1 s | 13.0 s | 12.8 s | 13.9 s |
| Kernel start to plasma desktop | 8.14 s | 8.03 s | 7.77 s | 8.88 s |
| Idle RAM used (60 s after desktop) | 1060 MB | 1046 MB | 1123 MB | 1125 MB |
| Reboot samples (perf-boot 1–3) | 11.6, 11.6, 11.8 s | 11.6, 11.6, 11.6 s | 11.9, 11.8, 13.9 s | 14.2, 12.0, 14.2 s |
| Reboot median | **11.6 s** | **11.6 s** | **11.9 s** | **14.2 s** |

BIOS boot stayed the same. UEFI first boot was 1.1 s slower and the UEFI
reboot median moved up by 2.3 s, in the same run where most UEFI app launches
were slower. Idle RAM is back at the Piece 27 baseline (within 2 MB), as
expected after the preload service was removed.

The library preload service was tested and removed. It mapped and locked
the main Firefox files (`mmap` + `mlock`), held 297,409,933 bytes (about
284 MiB) and raised idle RAM by about 300 MB (run 52013470829: 1349 MB BIOS,
1425 MB UEFI). In that run BIOS Firefox measured 1227 ms cold and 832 ms
warm, and every other BIOS app was also faster, while every UEFI app was
slower than Piece 27. It gave no clear speed gain. The live ISO runs with
the service also showed Wine loader crashes, and the Wine relaunch test
failed with preload active. The service, its script and its performance
check are gone from the final image.

## What changed (installed system only)

All of this is applied by `/usr/local/bin/vanta-install-tweaks` while
Calamares installs Vanta to the disk. Every program stays installed.

| Change | Why | Effect seen |
|---|---|---|
| `bluetooth.service` gets `ConditionPathExistsGlob=/sys/class/bluetooth/hci*` | The test PC has no Bluetooth adapter and `bluetooth.service` was enabled but inactive anyway. If an adapter exists, the service still starts. | Bluetooth unit no longer started at boot without hardware. |
| `cups.service` and `cups-browsed.service` disabled at boot; `cups.socket` stays enabled | No printer is attached. CUPS stays installed and `cups.socket` starts it on demand when a program or printer settings ask for it. | `cups` and `cups-browsed` no longer run at idle (both were active before). |
| `NetworkManager-wait-online.service` disabled | The desktop, audio, updates and Vanta Look do not need to wait for an address; NetworkManager itself is unchanged. | The 1.14 s wait-online job no longer runs in `systemd-analyze blame`. |
| Autostart entries hidden: `org.kde.discover.notifier.desktop`, `org.kde.kalendarac.desktop`, `org.kde.kdeconnect.daemon.desktop`, `konqy_preload.desktop` | Discover notifier (RSS 286 MB, and it pulled in `packagekitd`), Kalendar alarms (172 MB) and Konqueror preload were not needed for a first desktop. Discover, Kalendar and KDE Connect stay installed and can be opened from the menu. | Discover notifier, `packagekitd` and `kalendarac` are gone from the process list. `kdeconnectd` still started itself through KDE activation; hiding its desktop entry did not stop it. |
| `vanta-first-run` waits for the Plasma shell window, then 6 s instead of a fixed `sleep 20` | The first-login look (Vanta Dark colours and wallpaper) no longer waits 20 s after plasmashell starts. The retry loop is unchanged. | In the final run the look was applied at 18 s (BIOS) and 19 s (UEFI) of uptime; before, it always waited 20 s after plasmashell (about 30 s of uptime on this base, not logged by the old script). |

Idle process memory before (BIOS): `DiscoverNotifier` 286 MB RSS,
`kalendarac` 172 MB RSS, `kdeconnectd` 141 MB RSS, plus `cups`,
`cups-browsed`, `ModemManager`, `packagekitd` and `obexd`. After (BIOS):
DiscoverNotifier, `packagekitd` and `kalendarac` are gone; `cups` and
`cups-browsed` are gone; `kdeconnectd` (141 MB RSS) and `obexd` (18 MB) are
still running. RSS includes shared Qt libraries, so the drop in
`MemTotal - MemAvailable` (−216 MB) is smaller than the sum of those RSS
numbers.

## What was kept

These are still included and running where needed:

- **Networking:** NetworkManager, `wpa_supplicant`, `networking.service`,
  `avahi-daemon`, `ModemManager` (mobile broadband hardware may be added).
- **Audio:** PipeWire, WirePlumber, PipeWire-Pulse.
- **Power management:** Plasma PowerDevil, `power-profiles-daemon`
  (including on the live ISO; it is inactive at idle on this base),
  `upower`.
- **Updates:** `apt-daily.timer`, `apt-daily-upgrade.timer`, PackageKit,
  Discover (the notifier autostart is off; Discover and the timers are
  unchanged).
- **Vanta Look**, **Vanta Windows Apps**, Wine, Bottles, Firefox ESR and all
  normal desktop apps.
- **Live ISO:** the live session is unchanged; the performance edits apply
  only to the installed system.

## Limits

- The numbers come from QEMU/KVM with 2 vCPUs and 4 GB RAM on a shared
  GitHub runner, one sample per firmware before and after. Real hardware
  will differ; the relative RAM saving should hold.
- `systemd-analyze` says "Bootup is not yet finished" during the test because
  the test service itself is still running; only `blame` is useful there.
- Only the idle desktop with nothing open is measured for boot and RAM. App
  launch times use three cold and three warm samples for Firefox, Control
  Centre, Dolphin, Spectacle and the terminal; resume from suspend and real
  Wi-Fi/Bluetooth/printing hardware are not measured here.
