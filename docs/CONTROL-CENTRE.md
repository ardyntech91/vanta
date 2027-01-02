# Vanta Control Centre

The Vanta Control Centre is a real window in the application menu under **Settings** (also in **System Settings**). Open the menu and click **Vanta Control Centre**. It does not open a terminal and needs no typed commands.

It is a GTK 3 window with five pages: **Themes**, **My Looks**, **Appearance**, **Desktop**, and **Sound & System**. A **Reset to defaults** button sits in the sidebar on every page. All changes go through the same `vanta-look` backend, `~/.config/vanta/look.conf`, and login restore hook that Vanta Look uses. There is one source of truth.

The menu entry is `/usr/share/applications/vanta-control-centre.desktop`, the command is `/usr/local/bin/vanta-look control-centre`, and the icon is `/usr/share/pixmaps/vanta-control-centre.svg`.

![Themes page of the Vanta Control Centre](control-centre/req-cc-theme-violet-after.png)

## Controls

| Control | Where | What applies live | Live timing (run 51910172534) | Holds after reboot |
|---|---|---|---|---|
| Theme presets: Violet, Cyan, Midnight | Themes | Sets accent, wallpaper preset, animation speed, corner radius and side, panel size/floating/auto-hide, font size, sound volume and branding together | Cyan 3644 ms, Midnight 3253 ms, Violet 3151 ms (UEFI: 3019 / 2819 / 2813 ms) | Yes. The test picks Cyan, changes other controls, reboots and checks the desktop and `look.conf` |
| Accent colour: Violet, Cyan, Emerald, Amber, Rose, custom colour | Appearance | Writes a named user colour scheme file in `~/.local/share/color-schemes/` (`VantaCustom` for a custom colour, or the base scheme name), sets `ColorScheme`, its `ColorSchemeHash`, selection and foreground-active colours in `kdeglobals`, and notifies KDE | 308 ms (accent swatch to live KDE state; UEFI 272 ms) | Yes. The name, RGB values, scheme file and hash all stay after reboot |
| Wallpaper preset: Vanta Dark, Cyber, Amethyst, Light | Appearance | Desktop and lock screen wallpaper; preset marker | Immediate | Yes |
| Own wallpaper picture | Appearance → **Choose image…** | Opens a file chooser; the picked PNG or JPEG is checked, copied and set on the desktop and lock screen. Bad files show a clear error and leave the wallpaper unchanged. The card shows **Using Vanta preset** or **Your picture** | Immediate | The backend restores the same picture at login; the reboot test checks the wallpaper presets |
| Font: Small, Normal, Large and installed font family | Appearance → **Choose font…** | Opens a font picker with every installed font and a search box; the chosen family is saved and applied to `kdeglobals` font keys | Immediate | Yes. Reboot test checks large `DejaVu Sans` |
| Animation speed: Off, Fast, Normal, Relaxed | Desktop | `kdeglobals` `AnimationDurationFactor`; KDE and KWin reconfigure | Immediate | Yes |
| Window corner radius 0–32 px and rounded corners on/off | Desktop | `kwinrc` Rounded Corners effect keys; KWin reconfigure and effect load/unload | Immediate (visible on windows that redraw or open) | Yes |
| Panel side: Top, Bottom, Left, Right | Desktop | Plasma panel through the PlasmaShell D-Bus script API | 788 ms (side click to live panel state; UEFI 483 ms) | Yes |
| Panel thickness 28–96 px | Desktop | Same panel API and `plasmashellrc` persistence keys | About 500 ms per step | Yes |
| Panel auto-hide on/off | Desktop | Same panel API (`hiding`) and `plasmashellrc` | About 500 ms | Yes |
| Show panel on/off | Desktop | Hides or shows the panel window with `xdotool windowunmap` / `windowmap` and saves `panel_visible` | Under 1 s | Yes. Login restore hides the panel again when `panel_visible=off` |
| Vanta sounds on/off | Sound & System | `look.conf` `sound_enabled`; off skips every sound | Immediate | Yes |
| Sound volume 0–100 (steps of 5) | Sound & System | `look.conf` `sound_volume`; applies to the next sound and to the login sound | Immediate | Yes |
| Vanta branding on/off | Sound & System | Root helper updates SDDM login theme and Plymouth boot theme; rebuilds the initramfs only when the boot theme changes | A few seconds (initramfs rebuild can take longer on a slow disk) | Yes. Reboot test checks the login screen uses the non-Vanta theme |
| Reset to defaults | Sidebar, every page | Restores every `look.conf` key, Vanta Dark colours, default wallpaper, animation, corners, bottom 44 px panel, normal font, sounds on at 70, Vanta branding and login/boot theme | A few seconds when the boot theme changes | Yes |
| My Looks: save, apply, remove | My Looks | Saves the whole current look under a name you type, applies a saved look live with one click, or removes it from the list without touching the desktop | Immediate; one click on a saved look applies every setting | Yes. Saved looks stay in `~/.config/vanta/looks.conf`; applying one writes the result to `look.conf` |

If the panel is hidden, open the application menu again (or press Alt+Space and search for Vanta Control Centre) and switch **Show panel** back on. The app explains this on the Desktop page.

## One-click themes

| Theme | Accent | Wallpaper | Motion | Corners | Panel | Font | Sound | Branding |
|---|---|---|---|---|---|---|---|---|
| Violet (default) | Violet | Vanta Dark | Normal | 12 px | Bottom, 44 px, floating off, auto-hide off, shown | Normal | 70% | On, Vanta |
| Cyan | Cyan | Vanta Cyber | Fast (0.5) | 16 px | Top, 44 px, floating off, auto-hide off, shown | Normal | 70% | On, Vanta |
| Midnight | Violet | Vanta Amethyst | Relaxed (2) | 20 px | Bottom, 52 px, floating on, auto-hide off, shown | Normal | 60% | On, Vanta |

The active theme is highlighted when the current settings match it. If you change one detail, the Current look card says **Custom** and lists the real values.

## My Looks (saved looks)

The **My Looks** page saves the desktop exactly as it is now and brings it back later with one click. It stores the accent colour, wallpaper preset or your own picture, motion, window corners, panel side, thickness, floating and auto-hide, panel visibility, text size, font family, sounds, volume and branding.

- **Save:** type a name (28 characters or fewer) and press **Save current look**, or press Enter in the box. Saving the same name again updates it. The names Violet, Cyan and Midnight belong to the one-click themes and are refused with a plain message.
- **Apply:** a saved look appears as a card in **Saved looks** with a short summary. Click the card and every saved setting is applied live and saved in `look.conf`, in the same order as a one-click theme.
- **Remove:** **Remove** deletes the look from the list. The desktop stays on the look you have now.
- **Where it is kept:** `~/.config/vanta/looks.conf`, one section per look. **Reset to defaults** does not delete your saved looks.
- **Same backend:** the page calls the same functions as the command line. In a terminal the same looks can be managed with `vanta-look looks`, `vanta-look save-look <name>`, `vanta-look apply-look <name>` and `vanta-look remove-look <name>`.

## What the VM test proves

`/usr/local/bin/vanta-control-centre-test` runs on the installed system only, after the Windows app test. It resets to the defaults, then drives the real window from the menu entry with `xdotool` clicks. The window writes the mapped click centres of its visible controls to `/tmp/vanta-control-centre-layout.tsv`, so the test clicks the real widgets; it does not call the backend directly for the changes.

The test checks 25 items and writes PASS / FAIL / INFO lines to `report.txt`:

`control-centre-menu`, `-open`, `-theme-cyan`, `-theme-midnight`, `-theme-violet`, `-look-save`, `-look-apply`, `-look-remove`, `-accent`, `-wallpaper`, `-wallpaper-custom`, `-wallpaper-custom-bad`, `-font-size`, `-font-family`, `-animation`, `-corner-radius`, `-panel-side`, `-panel-size`, `-panel-autohide`, `-panel-visible`, `-sound-enabled`, `-sound-volume`, `-branding`, `-reset`, `-picked`.

The installed report in run 51910172534 passed 155 checks with 0 failures, including all 22 Control Centre checks at that time. The current test has 25 Control Centre checks. It also writes the timings:

- Opening from the menu entry (window visible): **979 ms on BIOS and 675 ms on UEFI** (target under 3000 ms; no terminal window). Reopening the same window after a reboot took 2196 ms on BIOS and 1032 ms on UEFI.
- Theme clicks: Cyan 3644 ms, Midnight 3253 ms, Violet 3151 ms (UEFI: 3019 / 2819 / 2813 ms) (click to saved and applied).
- Accent swatch click to live KDE accent: 308 ms on BIOS, 272 ms on UEFI.
- Panel side click to live Plasma state: 788 ms on BIOS, 483 ms on UEFI.
- Other controls: the window changes and the KDE/system state updates before the next check; timings are saved in `report.txt` as `INFO|control-centre-timing-*` lines.

The test takes before and after screenshots for every control and theme preset, plus the wallpaper file chooser, the custom wallpaper result and error, the font picker dialog and the My Looks page (`req-cc-looks-before.png`, `req-cc-look-saved.png`, `req-cc-look-applied.png`, `req-cc-look-removed.png`). The screenshots use the `req-cc-` prefix; those from the last installed run are in `docs/control-centre/`. It also writes `control-centre-picked.txt` for the reboot phase.

### Saved looks in the test

The test types `Ocean Night` into the name box on the My Looks page and clicks **Save current look**. It checks that `looks.conf` has the Violet look, that `vanta-look looks` lists it with its summary, and that the saved look and Remove buttons are in the window layout. It then clicks the Cyan theme, goes back to My Looks and clicks the saved look once: `look.conf`, `kdeglobals`, `kwinrc` and the live desktop wallpaper must all be back to Violet with Vanta Dark. Last it clicks **Remove** and checks the look is gone from `looks.conf` and `vanta-look looks` while the desktop stays as it is.

### The new pickers

The wallpaper card has a **Choose image…** button. It opens a GTK file chooser titled **Choose your own image**. The test types a real PNG path into the chooser, checks the desktop wallpaper changed to the copied user picture, then types a text file path and checks the error dialog **Could not use that image** appears and the wallpaper does not change.

![Wallpaper image chooser in the Control Centre](control-centre/req-cc-picker-wallpaper-dialog.png)

![Custom wallpaper applied from the Control Centre](control-centre/req-cc-wallpaper-custom-after.png)

![Error dialog for a bad wallpaper image](control-centre/req-cc-wallpaper-custom-error.png)

The font card has a **Choose font…** button. It opens a GTK dialog titled **Choose font** with a search box and a list of every installed font family. The test types `DejaVu Sans` into the search box, activates the match, and checks the font family label and `kdeglobals` changed to `DejaVu Sans`.

![Font picker dialog in the Control Centre](control-centre/req-cc-font-picker-dialog.png)

The old Vanta Look window still opens and works for presets, sound, animation, corners, panel, accent, wallpaper presets, text size, branding and reset. Its old custom image button and font-family list are replaced by short notes that point to **Vanta Control Centre → Appearance**.

### Reboot proof

The first reboot phase is `control-centre`. It boots the installed disk, lets the login restore helper run, and checks:

- `look.conf` still has the picked values: Cyan accent, Vanta Cyber wallpaper, fast animation, 16 px corners, large `DejaVu Sans` font, left 72 px panel hidden, sounds on at 55, branding off.
- Live state matches: accent RGB, wallpaper on desktop and lock screen, animation factor, KWin corners effect and size, KDE font, live panel state and hidden panel window, sound WAV for 55, SDDM/Plymouth non-Vanta theme.
- The real login screen uses the non-Vanta theme because branding was turned off in the window.
- The desktop screenshot shows the Cyan look with the panel hidden.
- The test reopens the Control Centre from its menu entry, clicks **Show panel**, sees the panel window shown, then clicks **Reset to defaults** and checks every default is back.
- The remaining reboot phases (sound, animation and corners, panel, panel side, look, branding, reset) still pass.

The `look` reboot phase also sets a custom accent colour `#FF8800` before the restart and checks after reboot that the accent is still custom, the RGB values are `255,136,0`, `look.conf` still has `accent=custom` and `accent_custom=#FF8800`, and the colour scheme name is still `VantaCustom`. The new check `reboot-accent-scheme-name` requires `ColorScheme=VantaCustom` in `kdeglobals`, a user scheme file `VantaCustom.colors` with `ColorScheme=VantaCustom` and selection `255,136,0`, and a `ColorSchemeHash` equal to the SHA-1 of that file. This is on top of the 8 look controls that already survive a reboot: accent, wallpaper, font, animation, corners, panel, sound and branding.

Reboot report in run 51910172534: **52 checks, 0 failures, 27 `req-reboot-*.png` screenshots.** The reboot phases wait up to 8 minutes for the desktop, and the final Reset check retries once if Plasma is still busy right after login; the final state is checked again.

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
| Wallpaper image picker | `req-cc-picker-wallpaper-dialog.png`, `req-cc-wallpaper-custom-before.png` | `req-cc-wallpaper-custom-after.png`, `req-cc-wallpaper-custom-error.png` |
| Font size | `req-cc-font-size-before.png` | `req-cc-font-size-after.png` |
| Font family | `req-cc-font-picker-dialog.png` (font picker), `req-cc-font-family-before.png` | `req-cc-font-family-after.png` |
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

- **Old Vanta Look window:** it still opens and its remaining controls still work. The full wallpaper image picker and full font picker now live in **Vanta Control Centre → Appearance**; the old window has short notes that say where to find them.
- **Custom wallpaper image:** **Choose image…** accepts PNG and JPEG files, copies the picture into the user's Vanta folder and sets it on the desktop and lock screen. A bad file shows **Could not use that image** and leaves the current wallpaper alone.
- **Font picker:** **Choose font…** lists every installed font family from `fc-list` and filters as you type. Pick a row or press Enter to apply it.
- **Corner radius:** KWin draws rounded corners on windows that open or redraw after the change. The corners switch and radius are saved and applied live.
- **Panel visibility:** hiding the panel unmaps the Plasma panel window on the X11 Vanta session. The login restore hook maps or unmaps it again after reboot. If the panel is hidden, the application menu shortcut Alt+Space still opens the menu.
- **Branding:** turning branding off or on takes a few seconds because the boot splash is written and the initramfs is rebuilt. The login screen uses the new theme at the next logout or reboot.
- **Colour scheme name after reboot:** the accent writer now creates a real user colour scheme file in `~/.local/share/color-schemes/` (`VantaCustom.colors` for a custom colour, or `VantaCyber.colors`, `VantaDark.colors`, `VantaAmethyst.colors`, `VantaLight.colors` for a preset accent) and writes the matching `ColorScheme` and `ColorSchemeHash` into `kdeglobals`. KDE finds the named scheme at startup, so the scheme name no longer empties after reboot.
- **VM only:** all proof here comes from the QEMU virtual machine (BIOS 1024x768 and UEFI 1920x1080 installed-system runs). Real hardware, real graphics cards and real audio speakers are still untested.
- **Screenshots in the docs:** the embedded screenshots are from the 1024x768 BIOS run; UEFI runs the same checks at 1920x1080.
