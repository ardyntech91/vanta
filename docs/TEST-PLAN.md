# Vanta test plan (virtual machine)

This test is safe. A virtual machine (VM) is a fake computer running in a window on your real computer. Vanta runs inside the window, so it cannot touch your real files or your real Windows install.

## What you need

- A computer (Windows, macOS or Linux) with **8 GB RAM** and **30 GB free disk**.
- **VirtualBox**, free from `virtualbox.org`. Install it with the normal installer.
- The Vanta ISO from [BUILD.md](BUILD.md). The file name ends in `.iso` and is about 3–4 GB.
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
2. A black window opens. The first boot can take 1–3 minutes. A black screen for a while is normal.
3. If a boot menu appears, press Enter on the first entry.
4. KDE should start and log in as user `vanta` by itself. If it asks for a password, try leaving it empty.

## Part 3: Check these (tick each one)

| # | Check | How | Pass / Fail / Notes |
|---|---|---|---|
| 1 | Desktop appears | You see a dark desktop with a big V and "VANTA" on the wallpaper | |
| 2 | Colours are Vanta Dark | Open the application menu (bottom left) → **System Settings** → **Colors & Themes** → **Colors**. `VantaDark` should be selected, with dark violet colours | |
| 3 | Wallpaper applied by Vanta | Open **Konsole** (terminal) from the menu and type `ls ~/.config/vanta-first-run-done`. It should print the file name | |
| 4 | Version info | In Konsole type `cat /etc/os-release` and `plasmashell --version`. Send me the first two lines of each | |
| 5 | Wine is present | In Konsole type `wine --version`. It should print a version like `wine-10.x` | |
| 6 | Windows app test | In Konsole type `wine notepad`. A small Windows Notepad window should open. Close it. If it fails, write the error | |
| 7 | Browser works | Open **Firefox** from the menu. A browser window should open | |
| 8 | Changing the look works | Right-click the desktop → **Configure Desktop and Wallpaper**. Pick a different wallpaper. It should change | |
| 9 | Login screen | Open the application menu → **Log Out**. Look at the login screen. Log back in with user `vanta` | |
| 10 | Shut down | Application menu → **Shut Down** (or Power / Leave → Shut Down). The VM window should close | |

## Part 4: Send me the results

Copy this list into our chat and fill it in, or send photos of the screen. One line per check is enough:

```
1. Desktop appeared: pass / fail
2. VantaDark selected: pass / fail
3. First-run file: pass / fail
4. os-release / Plasma version:
5. wine version:
6. wine notepad: pass / fail / error:
7. Firefox: pass / fail
8. Wallpaper change: pass / fail
9. Logout screen: pass / fail / looks like:
10. Shut down: pass / fail
Any other problems:
```

## If something goes wrong

- **Black screen for more than 4 minutes:** click **Machine** → **Reset** (or close the window and choose **Power off**). Start again and pick **Failsafe** in the boot menu if it appears.
- **Black screen again:** open **Settings** → **Display**, turn on **Enable 3D Acceleration**, and change Graphics Controller to **VBoxSVGA**. Start again.
- **"No bootable medium found":** the ISO is not attached or not first in the boot order. Check **Settings** → **Storage** and **Settings** → **System** → **Boot Order** (Optical first).
- **Window is too small:** click **View** → **Full-screen Mode**, or **View** → **Virtual Screen 1** → **Scale to 200%**.
- **Mouse is captured:** press the **Host key** shown at the bottom right of the VM window (usually Right Ctrl) to release it.
- **Never** install Vanta to your real disk during Phase 1. If you see an "Install" icon on the desktop, you can ignore it.

## Safety notes

- Only use an ISO you built yourself or downloaded from your own build.
- Keep the virtual machine's network on the default **NAT**. Do not use "Bridged" for now.
- VirtualBox is free for personal use. No paid services are needed.
