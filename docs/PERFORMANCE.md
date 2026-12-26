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

Two numbers are recorded for each firmware:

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
in [SELF-TEST.md](SELF-TEST.md) and the release notes for `v1.0-test`.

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
  launch times are a first sample (Control Centre, Dolphin, Spectacle); resume
  from suspend and real Wi-Fi/Bluetooth/printing hardware are not measured
  here.
