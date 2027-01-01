# Vanta hardware test (real PC, USB stick)

Use this checklist on a real PC, not in QEMU. Do each check once and write down
the result on the same line. Start with the top lines, then test the hardware.

| Check | How to do it | What to write down |
|---|---|---|
| Test machine | Note the laptop or PC model, CPU, RAM, GPU, firmware mode (UEFI or BIOS) and Vanta build/run ID. | Model, CPU, RAM, GPU, UEFI/BIOS, build ID. |
| USB boot | Write the Vanta ISO to a USB stick, boot it, and pick the USB entry in the firmware boot menu. | USB boot: yes/no, failed step or error, firmware mode. |
| Desktop start | After the desktop appears, do not touch the mouse or keyboard for 60 seconds. | Desktop shown, any missing panel icon, welcome window shown or skipped. |
| Boot time, run 1 | Power off fully, start with a stopwatch at the GRUB menu, and stop it when the Vanta desktop is visible. Then run `systemd-analyze`. | Stopwatch seconds, `systemd-analyze` total, firmware mode. |
| Boot time, run 2 | Repeat the same full power-off boot and stopwatch on the same USB stick. | Stopwatch seconds, `systemd-analyze` total. |
| Boot time, run 3 | Repeat one more full power-off boot, then run `systemd-analyze blame \| head -20`. | Stopwatch seconds, `systemd-analyze` total, top 3 slow services. |
| Wi-Fi | Open the network panel, connect to a WPA2 network (or your normal network), open a web page, then turn Wi-Fi off and on again. | SSID, band (2.4/5/6 GHz), connected yes/no, page loaded yes/no, reconnect works yes/no. |
| Bluetooth | Open the Bluetooth panel, pair one device (headphones or mouse), use it, then disconnect and reconnect. | Device name and type, paired yes/no, works yes/no, reconnect works yes/no. |
| Battery | Unplug the charger, read the battery percentage in the panel, and run `upower -i $(upower -e \| grep BAT)`. | Panel percent, `percentage` line, time to empty, charging state changes when the cable is added. |
| Brightness | Move the brightness slider in the panel and press the keyboard brightness keys. | Slider changes backlight yes/no, keys change backlight yes/no, lowest and highest level work yes/no. |
| Night Light on a real display | Set a schedule or turn Night Light on, set a warm temperature, and look at a white window. Then turn it off. | Colour looks warm yes/no, returns to normal yes/no, schedule applies at the set time yes/no. |
| Suspend and resume | Save your work, run `systemctl suspend`, wait 10 seconds, press the power or keyboard key to wake, and log in. | Sleeps yes/no, wakes in about how many seconds, screen and network work after resume yes/no, any error. |
| Audio | Play a sound in the sound settings and play one local music or video file. Then plug in headphones or a speaker. | Sound from speakers yes/no, headphones or jack yes/no, volume keys work yes/no, device list correct yes/no. |
| Keyboard and media keys | Test the Super key (app menu), volume keys and play/pause key. | Keys work yes/no, wrong or missing key names. |
| Night Light after suspend | Turn Night Light on, suspend for 10 seconds, wake, and look at the screen. | Warm colour returns yes/no, Night Light toggle state correct yes/no. |
| Shutdown and reboot | Shut down fully from the menu, then boot the same USB stick again. | Clean shutdown yes/no, boots again yes/no, any error message. |
| User name and face | On the live desktop open the application menu and look at the user name and picture. Then log out and look at the logout dialog. | Shows "Vanta User" and the Vanta V logo yes/no. |
| Taskbar pins | On the live desktop look at the taskbar. | Five pinned apps (Firefox, Files, Terminal, Vanta Update, Vanta Control Centre) yes/no, any white page icon. |
| Installed login (no automatic login) | Install Vanta, reboot, pick your user on the Vanta login screen, type your password and log in. Look at the startup splash and run `loginctl show-session $(loginctl | awk '/vanta/{print $1; exit}') -p Type`. Then log out and log in again. | Vanta splash yes/no (not "Plasma made by KDE"), `Type=` line (want `x11`), Vanta Welcome shown once on the first login; on the next login no window opens by itself (Vanta starts with an empty session). |
| Windows app window focus | Open 7-Zip or Notepad++ from the application menu. | New window comes to the front yes/no. |
| Firefox warm restart | Open Firefox, close the window, open Firefox again. | Any "Open previous windows and tabs?" infobar yes/no. |
| Boot screens on real firmware | Watch the GRUB menu to the desktop splash in UEFI mode and in Legacy/BIOS mode. | Any text box or black screen between the menu and the splash, how long it shows. |
| Notes | Add anything else that failed, with the time and the app name. | Short description, screenshot or log path if possible. |

Send the filled table to Tarik or open a GitHub issue with the build ID and the
failed lines.
