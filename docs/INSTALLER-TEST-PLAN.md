# Phase 3: installer test plan

This test installs Vanta **onto the virtual machine's virtual disk only**. It does not touch your real computer. Do this only after the live desktop test in [TEST-PLAN.md](TEST-PLAN.md) passes.

## Before you start

- The `Vanta Test` virtual machine from [TEST-PLAN.md](TEST-PLAN.md), with its 25 GB virtual disk.
- The Vanta ISO attached.
- **Never** pick your real disk for Vanta yet. Only the virtual disk in VirtualBox.

## Part 1: Start the installer

1. Start the `Vanta Test` VM and wait for the live desktop.
2. Application menu → click the **Install** icon (`Install Debian` / `Install Vanta`). If it asks for a password, type the password of user `vanta` (try empty if you did not set one).
3. Check the first screen: it should show the **Vanta** logo, the Vanta welcome image and dark violet sidebar. Write down what it shows.

## Part 2: Install to the virtual disk

1. **Welcome:** pick your language and click **Next**.
2. **Location:** pick your region and time zone. Click **Next**.
3. **Keyboard:** pick your layout. Click **Next**.
4. **Partitions:** choose **Erase disk**. Check that the disk shown is the about 25 GB **VBox** virtual disk, not a real disk. If it shows a disk that is not the VM disk, stop. Click **Next**.
5. **Users:** type your name and a password you will remember. To skip the password, leave it empty. Click **Next**.
6. **Summary:** check the list, then click **Install**.
7. Wait. It usually takes 5–15 minutes in a VM. The slideshow should show the Vanta welcome image.
8. When it finishes, tick **Restart now** and click **Done**. If the VM boots from the ISO again, use the VM menu **Devices → Optical Drives → Remove Disk from Virtual Drive** and restart.

## Part 3: Check the installed system

| # | Check | How | Pass / Fail / Notes |
|---|---|---|---|
| 1 | Installed system boots | Text starts, KDE login screen (SDDM) appears, then the desktop starts | |
| 2 | Boot entry name | The GRUB boot menu shows **Vanta** as the first entry | |
| 3 | Vanta defaults on the installed system | The new user sees the Vanta wallpaper and Vanta Dark colours after first login | |
| 4 | Vanta Look works after install | Open **Vanta Look**, switch to **Vanta Cyber** and back to **Vanta Dark** | |
| 5 | Wine works after install | Open **Vanta Windows Apps** → **Open Wine Notepad (quick test)** | |
| 6 | Settings stay after reboot | Change a colour in System Settings, restart the VM, the change is still there | |
| 7 | Installer removed | In Konsole: `which calamares-install-debian`. It should find nothing in the installed system | |
| 8 | No live user leftovers | In Konsole: `id vanta`. It should say "no such user" if you made your own user | |

## Part 4: Send me the results

```
1. Installed system boots: pass / fail
2. Boot entry is Vanta: pass / fail
3. Vanta defaults after install: pass / fail
4. Vanta Look after install: pass / fail
5. Wine Notepad after install: pass / fail / error
6. Settings stay after reboot: pass / fail
7. Installer removed: pass / fail
8. Live user removed: pass / fail
Installer looked like (Vanta branding or not):
Any other problems:
```

## If something goes wrong

- **Installer does not start:** open Konsole and run `sudo calamares` (password: the live user's password, empty by default). Write the error text.
- **Installer stops at partitions:** check **Settings → Storage** shows the 25 GB disk. Do not continue if the listed disk is not the VM disk.
- **Installed system does not boot:** in VirtualBox, **Devices → Optical Drives → Remove Disk from Virtual Drive**, then restart the VM.
- **A check fails:** do not reinstall yet. Send me the line and the error text. Fixing the recipe first is faster.

## Record for later

When the test passes, send a short note: which computer (CPU, RAM, graphics), VirtualBox version, which checks passed, and how long the install took. Phase 4 (real hardware test) uses this record.
