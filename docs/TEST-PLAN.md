# Vanta test plan (virtual machine)

Vanta already tests itself on every build: GitHub boots the ISO in QEMU and runs the self-test inside the live system. See [SELF-TEST.md](SELF-TEST.md). This plan is for the final check with your own eyes in VirtualBox, on your own Windows PC.

This test is safe. A virtual machine (VM) is a fake computer running in a window on your real computer. Vanta runs inside the window, so it cannot touch your real files or your real Windows install.

## What you need

- A computer (Windows, macOS or Linux) with **8 GB RAM** and **30 GB free disk**.
- **VirtualBox**, free from `virtualbox.org`. Install it with the normal installer.
- The Vanta ISO from [BUILD.md](BUILD.md). The file name ends in `.iso` and is about 4.5 GB.
- About 30 minutes.

If your computer has less than 8 GB RAM, stop and tell me. We will find another way.

## Part 1: Make the VM

1. Open VirtualBox. Click **New**.
2. Name: `Vanta Test`.
3. ISO Image: click the folder icon and pick the Vanta `.iso` file. If VirtualBox asks for a version, choose **Debian 13 (64-bit)** or **Debian 12 (64-bit)**; if it is not listed, choose **Linux** → **Debian (64-bit)**.
4. Click **Next**. Set Memory to **4096 MB** (half of 8 GB) and Processors to **2**.
5. Click **Next**. Choose **Create a Virtual Hard Disk Now**, size **25 GB**.
6. Click **Next** → **Finish**.
7. If the ISO is not attached: click the VM → **Settings** → **Storage**. Under **Controller: IDE** click **Empty**, then the blue disk icon on the right, then **Choose a disk file**, and pick the ISO.
8. Click the VM → **Settings** → **Display**. Set Video Memory to **128 MB**. Leave 3D Acceleration off for the first try.
9. Click **OK**.

## Part 2: Start it

1. Click the VM and click **Start** (green arrow).
2. A black window opens. The boot menu appears for 5 seconds and then starts the first entry by itself. The first boot can take 1–3 minutes. A black screen for a while is normal.
3. KDE should start and log in as user `vanta` by itself. If it asks for a password, try leaving it empty.

## Part 3: Check these (Phase 1 and 2)

| # | Check | How | Pass / Fail / Notes |
|---|---|---|---|
| 1 | Desktop appears | You see a dark desktop with the Vanta wallpaper (big V and "VANTA") and a bottom panel with the start menu at the bottom left. An **Install Vanta** icon sits at the top left | | |
| 2 | Colours are Vanta Dark | Open the application menu → **System Settings** → **Colors & Themes** → **Colors**. `Vanta Dark` should be selected | | |
| 3 | First-run file | Open **Konsole** (terminal) from the menu and type `ls ~/.config/vanta-first-run-done`. It should print the file name | | |
| 4 | Version info | In Konsole type `cat /etc/os-release` and `plasmashell --version`. Send me the first two lines of each | | |
| 5 | Vanta Look works | Application menu → **Vanta Look** → pick **Vanta Cyber**. Colours and wallpaper should change to cyan and black. Then pick **Vanta Amethyst** and **Vanta Light**. Then pick **Reset colours and wallpaper to Vanta Dark** | | |
| 6 | Change anything | Right-click desktop → **Configure Desktop and Wallpaper**. Pick a different wallpaper. Then System Settings → **Colors & Themes** → **Colors** → pick another scheme. Both should change | | |
| 7 | Wine is present | In Konsole type `wine --version`. It should print a version like `wine-10.x` | | |
| 8 | Windows app test | Application menu → **Vanta Windows Apps** → **Open Wine Notepad (quick test)**. The first run sets up Wine, so wait a minute or two. A small Windows Notepad window should open. If it fails, write the error | | |
| 9 | Bottles is present | In Konsole type `flatpak list --app` and look for `Bottles`. Then Application menu → **Vanta Windows Apps** → **Open Bottles** | | |
| 10 | Browser works | Open **Firefox** from the menu. A browser window should open | | |
| 11 | Login screen | Application menu → **Log Out**. Look at the login screen. It will look like standard KDE for now, not Vanta yet. Log back in with user `vanta` | | |
| 12 | Shut down | Application menu → **Shut Down** (or Power / Leave → Shut Down). The VM window should close | | |

## Part 4: Send me the results

Copy this list into our chat and fill it in, or send photos of the screen. One line per check is enough:

```
1. Desktop appeared: pass / fail
2. Vanta Dark selected: pass / fail
3. First-run file: pass / fail
4. os-release / Plasma version:
5. Vanta Look presets: pass / fail / notes:
6. Changing look in settings: pass / fail
7. wine version:
8. Wine Notepad: pass / fail / error:
9. Bottles: pass / fail / not installed
10. Firefox: pass / fail
11. Logout screen: pass / fail / looks like:
12. Shut down: pass / fail
Any other problems:
```

## If something goes wrong

- **Black screen for more than 4 minutes:** click **Machine** → **Reset** (or close the window and choose **Power off**). Start again and pick **Live system (amd64 fail-safe mode)** in the boot menu.
- **Black screen again:** open **Settings** → **Display**, turn on **Enable 3D Acceleration**, and change Graphics Controller to **VBoxSVGA**. Start again.
- **"No bootable medium found":** the ISO is not attached or not first in the boot order. Check **Settings** → **Storage** and **Settings** → **System** → **Boot Order** (Optical first).
- **Window is too small:** click **View** → **Full-screen Mode**, or **View** → **Virtual Screen 1** → **Scale to 200%**.
- **Mouse is captured:** press the **Host key** shown at the bottom right of the VM window (usually Right Ctrl) to release it.
- **Never** install Vanta to your real disk during this test. Installer testing is only on the virtual disk, in [INSTALLER-TEST-PLAN.md](INSTALLER-TEST-PLAN.md).

## Safety notes

- Only use an ISO that came from this repository (Actions artifact or Release).
- Keep the VM window as it is. Do not share your real folders with the VM during this test.
