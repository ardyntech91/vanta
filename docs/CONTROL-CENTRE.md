# Vanta Control Centre

The Vanta Control Centre is a real window in the application menu under **Settings** (also in **System Settings**). Open the menu and click **Vanta Control Centre**. It does not open a terminal and needs no typed commands.

It is a GTK 3 window with four pages: **Themes**, **Appearance**, **Desktop**, and **Sound & System**. A **Reset to defaults** button sits in the sidebar on every page. All changes go through the same `vanta-look` backend, `~/.config/vanta/look.conf`, and login restore hook that Vanta Look uses. There is one source of truth.

The menu entry is `/usr/share/applications/vanta-control-centre.desktop`, the command is `/usr/local/bin/vanta-look control-centre`, and the icon is `/usr/share/pixmaps/vanta-control-centre.svg`.

![Themes page of the Vanta Control Centre](control-centre/req-cc-theme-violet-after.png)

## Controls

| Control | Where | What applies live | Live timing (run 51821579409) | Holds after reboot |
|---|---|---|---|---|
| Theme presets: Violet, Cyan, Midnight | Themes | Sets accent, wallpaper preset, animation speed, corner radius and side, panel size/floating/auto-hide, font size, sound volume and branding together | Cyan 2938 ms, Midnight 2936 ms, Violet 2936 ms (UEFI: 2603 / 2612 / 2807 ms) | Yes. The test picks Cyan, changes other controls, reboots and checks the desktop and `look.conf` |
| Accent colour: Violet, Cyan, Emerald, Amber, Rose, custom colour | Appearance | `kdeglobals` `AccentColor`, selection and foreground-active colours; KDE is notified | 300 ms (accent swatch to live KDE state; UEFI 254 ms) | Yes |
| Wallpaper preset: Vanta Dark, Cyber, Amethyst, Light | Appearance | Desktop and lock screen wallpaper; preset marker | Immediate | Yes |
| Font: Small, Normal, Large and installed font family | Appearance | `kdeglobals` font keys for KDE windows | Immediate | Yes. Reboot test checks large `DejaVu Sans` |
| Animation speed: Off, Fast, Normal, Relaxed | Desktop | `kdeglobals` `AnimationDurationFactor`; KDE and KWin reconfigure | Immediate | Yes |
| Window corner radius 0–32 px and rounded corners on/off | Desktop | `kwinrc` Rounded Corners effect keys; KWin reconfigure and effect load/unload | Immediate (visible on windows that redraw or open) | Yes |
| Panel side: Top, Bottom, Left, Right | Desktop | Plasma panel through the PlasmaShell D-Bus script API | 737 ms (side click to live panel state; UEFI 409 ms) | Yes |
| Panel thickness 28–96 px | Desktop | Same panel API and `plasmashellrc` persistence keys | About 500 ms per step | Yes |
| Panel auto-hide on/off | Desktop | Same panel API (`hiding`) and `plasmashellrc` | About 500 ms | Yes |
| Show panel on/off | Desktop | Hides or shows the panel window with `xdotool windowunmap` / `windowmap` and saves `panel_visible` | Under 1 s | Yes. Login restore hides the panel again when `panel_visible=off` |
| Vanta sounds on/off | Sound & System | `look.conf` `sound_enabled`; off skips every sound | Immediate | Yes |
| Sound volume 0–100 (steps of 5) | Sound & System | `look.conf` `sound_volume`; applies to the next sound and to the login sound | Immediate | Yes |
| Vanta branding on/off | Sound & System | Root helper updates SDDM login theme and Plymouth boot theme; rebuilds the initramfs only when the boot theme changes | A few seconds (initramfs rebuild can take longer on a slow disk) | Yes. Reboot test checks the login screen uses the non-Vanta theme |
| Reset to defaults | Sidebar, every page | Restores every `look.conf` key, Vanta Dark colours, default wallpaper, animation, corners, bottom 44 px panel, normal font, sounds on at 70, Vanta branding and login/boot theme | A few seconds when the boot theme changes | Yes |

If the panel is hidden, open the application menu again (or press Alt+Space and search for Vanta Control Centre) and switch **Show panel** back on. The app explains this on the Desktop page.

## One-click themes

| Theme | Accent | Wallpaper | Motion | Corners | Panel | Font | Sound | Branding |
|---|---|---|---|---|---|---|---|---|
| Violet (default) | Violet | Vanta Dark | Normal | 12 px | Bottom, 44 px, floating off, auto-hide off, shown | Normal | 70% | On, Vanta |
| Cyan | Cyan | Vanta Cyber | Fast (0.5) | 16 px | Top, 44 px, floating off, auto-hide off, shown | Normal | 70% | On, Vanta |
| Midnight | Violet | Vanta Amethyst | Relaxed (2) | 20 px | Bottom, 52 px, floating on, auto-hide off, shown | Normal | 60% | On, Vanta |

The active theme is highlighted when the current settings match it. If you change one detail, the Current look card says **Custom** and lists the real values.

## What the VM test proves

`/usr/local/bin/vanta-control-centre-test` runs on the installed system only, after the Windows app test. It resets to the defaults, then drives the real window from the menu entry with `xdotool` clicks. The window writes the mapped click centres of its visible controls to `/tmp/vanta-control-centre-layout.tsv`, so the test clicks the real widgets; it does not call the backend directly for the changes.

The test checks 20 items and writes PASS / FAIL / INFO lines to `report.txt`:

`control-centre-menu`, `-open`, `-theme-cyan`, `-theme-midnight`, `-theme-violet`, `-accent`, `-wallpaper`, `-font-size`, `-font-family`, `-animation`, `-corner-radius`, `-panel-side`, `-panel-size`, `-panel-autohide`, `-panel-visible`, `-sound-enabled`, `-sound-volume`, `-branding`, `-reset`, `-picked`.

The installed report in run 51821579409 passed 153 checks with 0 failures, including all 20 Control Centre checks. It also writes the timings:

- Opening from the menu entry (window visible): **1054 ms on BIOS and 640 ms on UEFI** (target under 3000 ms; no terminal window). Reopening the same window after a reboot took 1095 ms on BIOS and 1071 ms on UEFI.
- Theme clicks: Cyan 2938 ms, Midnight 2936 ms, Violet 2936 ms (UEFI: 2603 / 2612 / 2807 ms) (click to saved and applied).
- Accent swatch click to live KDE accent: 300 ms on BIOS, 254 ms on UEFI.
- Panel side click to live Plasma state: 737 ms on BIOS, 409 ms on UEFI.
- Other controls: the window changes and the KDE/system state updates before the next check; timings are saved in `report.txt` as `INFO|control-centre-timing-*` lines.

The test takes before and after screenshots for every control and theme preset. All 41 screenshots are in this folder with the `req-cc-` prefix. It also writes `control-centre-picked.txt` for the reboot phase.

### Reboot proof

The first reboot phase is `control-centre`. It boots the installed disk, lets the login restore helper run, and checks:

- `look.conf` still has the picked values: Cyan accent, Vanta Cyber wallpaper, fast animation, 16 px corners, large `DejaVu Sans` font, left 72 px panel hidden, sounds on at 55, branding off.
- Live state matches: accent RGB, wallpaper on desktop and lock screen, animation factor, KWin corners effect and size, KDE font, live panel state and hidden panel window, sound WAV for 55, SDDM/Plymouth non-Vanta theme.
- The real login screen uses the non-Vanta theme because branding was turned off in the window.
- The desktop screenshot shows the Cyan look with the panel hidden.
- The test reopens the Control Centre from its menu entry, clicks **Show panel**, sees the panel window shown, then clicks **Reset to defaults** and checks every default is back.
- The remaining reboot phases (sound, animation and corners, panel, panel side, look, branding, reset) still pass.

Reboot report in run 51821579409: **51 checks, 0 failures, 27 `req-reboot-*.png` screenshots.**

After reboot desktop (Cyan wallpaper, panel hidden):

![Desktop after reboot with the picked Cyan look and hidden panel](control-centre/req-reboot-control-centre-desktop.png)

Control Centre reopened after reboot:

![Control Centre reopened after reboot](control-centre/req-reboot-control-centre-window.png)

Show panel clicked back on:

![Panel shown again by clicking in the reopened Control Centre](control-centre/req-reboot-control-centre-panel-on.png)

Reset to defaults clicked in the reopened window:

![Defaults restored by clicking Reset after reboot](control-centre/req-reboot-control-centre-reset.png)

## What the screenshots show

| Topic | Before | After |
|---|---|---|
| Themes page | `req-cc-themes-before.png` | `req-cc-theme-cyan-after.png`, `req-cc-theme-midnight-after.png`, `req-cc-theme-violet-after.png` |
| Accent colour | `req-cc-accent-before.png` | `req-cc-accent-after.png` |
| Wallpaper preset | `req-cc-wallpaper-before.png` | `req-cc-wallpaper-after.png` |
| Font size | `req-cc-font-size-before.png` | `req-cc-font-size-after.png` |
| Font family | `req-cc-font-family-before.png` | `req-cc-font-family-after.png` |
| Animation speed | `req-cc-animation-before.png` | `req-cc-animation-after.png` |
| Corner radius | `req-cc-corner-radius-before.png` | `req-cc-corner-radius-after.png` |
| Panel side | `req-cc-panel-side-before.png` | `req-cc-panel-side-after.png` |
| Panel size | `req-cc-panel-size-before.png` | `req-cc-panel-size-after.png` |
| Panel auto-hide | `req-cc-panel-autohide-before.png` | `req-cc-panel-autohide-after.png` |
| Panel visibility | `req-cc-panel-visible-before.png` | `req-cc-panel-visible-after.png`, `req-cc-panel-visible-on-after.png` |
| Sound on/off | `req-cc-sound-enabled-before.png` | `req-cc-sound-enabled-after.png` |
| Sound volume | `req-cc-sound-volume-before.png` | `req-cc-sound-volume-after.png` |
| Branding toggle | `req-cc-branding-before.png` | `req-cc-branding-after.png` |
| Reset | `req-cc-reset-before.png` | `req-cc-reset-after.png` |
| Picked look for reboot | — | `req-cc-picked-desktop.png` |

All image files are in [`docs/control-centre/`](control-centre/). The full CI run also keeps the same files in the `vanta-install-test-bios-1024x768` and `vanta-install-test-uefi-1920x1080` artifacts.

## Things to know

- **Custom wallpaper image:** choosing your own image stays in Vanta Look. The Control Centre has the four Vanta wallpaper presets.
- **Font family:** the arrows cycle through installed fonts, starting with Noto Sans, DejaVu Sans and Liberation Sans. The full font picker stays in Vanta Look.
- **Corner radius:** KWin draws rounded corners on windows that open or redraw after the change. The corners switch and radius are saved and applied live.
- **Panel visibility:** hiding the panel unmaps the Plasma panel window on the X11 Vanta session. The login restore hook maps or unmaps it again after reboot. If the panel is hidden, the application menu shortcut Alt+Space still opens the menu.
- **Branding:** turning branding off or on takes a few seconds because the boot splash is written and the initramfs is rebuilt. The login screen uses the new theme at the next logout or reboot.
- **Colour scheme name after reboot:** when a custom accent is active, KDE can save the colour scheme as a custom scheme with an empty `ColorScheme` name. The accent RGB, wallpaper, motion, corners, font, panel, sound and branding still hold; the reboot check verifies those live values and accepts the custom scheme name.
- **VM only:** all proof here comes from the QEMU virtual machine (BIOS 1024x768 and UEFI 1920x1080 installed-system runs). Real hardware, real graphics cards and real audio speakers are still untested.
- **Screenshots in the docs:** the embedded screenshots are from the 1024x768 BIOS run; UEFI runs the same checks at 1920x1080.
