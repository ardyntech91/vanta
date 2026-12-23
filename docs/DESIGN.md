# Vanta look and feel

Tarik's rule: **every part of the interface must be changeable by the user.** The default is dark and clean, with violet and cyan accents. Presets are fine, and the whole look should be swappable in one step.

## Vanta Dark (default) palette

| Use | Colour |
|---|---|
| Window background | `#12121B` (near-black blue) |
| Deep background | `#0C0C13` |
| Buttons and title bars | `#1B1B2B` |
| Main text | `#E8E8F2` (soft white) |
| Muted text | `#8A8AA3` |
| Violet accent (selection, focus) | `#8B5CF6` / `#7C3AED` |
| Light violet (hover) | `#A78BFA` |
| Cyan accent (links, highlights) | `#22D3EE` |
| Warning / error / success | `#FBBF24` / `#FB7185` / `#34D399` |

## Presets (Phase 2)

Four presets ship in the ISO. Each one is a KDE colour scheme plus a Vanta wallpaper.

| Preset | Colour scheme | Look |
|---|---|---|
| Vanta Dark (default) | `VantaDark` | Near-black blue, violet selection, cyan links |
| Vanta Cyber | `VantaCyber` | Black and deep blue, cyan accents |
| Vanta Amethyst | `VantaAmethyst` | Deep purple, violet and magenta accents |
| Vanta Light | `VantaLight` | Bright white and lavender, violet accents, dark text |

### How to switch a preset

Open the application menu and click **Vanta Look**. Pick a preset. The colour scheme and wallpaper change at once. **Reset colours and wallpaper to Vanta Dark** puts the default look back.

In a terminal you can also run:

```sh
vanta-look list
vanta-look apply vanta-cyber
vanta-look reset
```

Everything else in KDE stays as the user set it. After a preset is applied, the user can still change colours, fonts, icons, panel and so on in System Settings, and it stays changed.

## What the ISO sets up

- **Colour schemes:** `VantaDark`, `VantaCyber`, `VantaAmethyst`, `VantaLight` in `/usr/share/color-schemes/`. They appear in System Settings → Colors & Themes → Colors, where the colour editor can change every single colour.
- **Wallpapers:** one per preset in `/usr/share/backgrounds/vanta/`. The SVG files are the editable sources. `tools/make-presets.py` makes the Cyber, Amethyst and Light SVGs from the default design.
- **Global theme:** `Vanta Dark` (`org.vanta.dark.desktop`) is installed, so you can pick it in System Settings → Colors & Themes → Global Theme. It sets Vanta Dark colours, Breeze widget style, Breeze Dark icons, Breeze cursors, Breeze window borders, the Vanta panel layout and the Vanta startup splash. Vanta does not set it as the global theme at login, because changing the running panel layout during login can crash the Plasma desktop. Use it when you want the Vanta panel template, or edit the panel directly in Edit Mode.
- **Panel and menu layout:** the desktop starts with KDE's standard panel layout, which matches the Vanta design: bottom panel, Kickoff start menu on the left, desktop pager, icon-only task bar, system tray, digital clock and "show desktop". The user can move, resize and edit it in Edit Mode. The `Vanta Panel` template (`org.vanta.desktop.defaultPanel`) is there for the Global Theme and for the layout reset.
- **First login:** `vanta-first-run` waits for the Plasma desktop, lets it settle for about 20 seconds, then applies the Vanta Dark colour scheme and Vanta wallpaper once, with retries. A marker file stops it from running again. It never restarts the desktop.
- **No crash-report windows:** Vanta switches off KDE's crash handler window (DrKonqi). A crash still goes to the system journal (`coredumpctl`), and a crashed desktop still restarts by itself. Vanta has no internet bug-report form.
- **Vanta Look:** preset picker described above. It changes the colour scheme, the desktop wallpaper and the lock screen wallpaper only, so the desktop stays up while it works.
- **Fonts:** Archivo Black and Barlow Condensed (Google Fonts, SIL Open Font License) are installed in `/usr/share/fonts/truetype/vanta/`. `tools/fetch-fonts.sh` downloads the font files from a fixed Google Fonts commit and checks their SHA-256 before the build. They are used by the login screen, both splash screens and the lock screen. They also appear in System Settings → Fonts, so the user can pick them for the desktop too.

## Vanta login screen, boot splash, startup splash and lock screen

- **Boot menu (GRUB and ISOLINUX):** on UEFI the live ISO and the installed system use a Vanta GRUB theme: near-black Vanta background, logo, wordmark, the **Vanta Linux** title, a violet highlight bar on the selected entry, and the timer line at the bottom. The theme is in `/usr/share/vanta/grub-theme/` on the live ISO and in `/boot/grub/themes/vanta/` on the installed system. It has background pictures for 1920x1080 and 1024x768, PF2 fonts made at build time (Vanta Display 44, Vanta Menu 28, Vanta Small 18), and violet `select_*.png` highlight tiles. The normal boot entry is default (entry 0), and the menu starts it after 5 seconds. On BIOS the live ISO uses an ISOLINUX menu in the same colours with **Boot Vanta Linux** as the default entry and **Vanta (safe mode)** below it. The installed system gets its GRUB theme from `vanta-install-tweaks`, which runs in the new system before the bootloader is installed: it copies the theme to `/boot/grub/themes/vanta` and sets `GRUB_DEFAULT=0`, `GRUB_TIMEOUT=5`, `GRUB_TIMEOUT_STYLE=menu`, `GRUB_GFXMODE="1920x1080,1024x768,auto"`, `GRUB_GFXPAYLOAD_LINUX=keep`, `GRUB_TERMINAL_OUTPUT="gfxterm"` and `GRUB_THEME="/boot/grub/themes/vanta/theme.txt"` in `/etc/default/grub`.
- **Boot splash (Plymouth):** the `plymouth` package runs the Vanta theme in `/usr/share/plymouth/themes/vanta/`. It shows a near-black background, the Vanta logo and a progress bar that runs from violet to cyan with a moving dot (`vanta.script`, `bar-track.png`, `bar-fill.png`, `bar-dot.png`). The build hook `0600-vanta-themes` makes it the default theme (`plymouth-set-default-theme vanta`, `/etc/plymouth/plymouthd.conf` `Theme=vanta`) and rebuilds the initramfs so the theme is inside it. It shows on both legacy BIOS and UEFI boot.
- **Startup splash (KDE Plasma splash while the desktop loads):** the Vanta Dark global theme package contains `contents/splash/Splash.qml` and its pictures. `/etc/xdg/kdeglobals` sets `[KSplash] Theme=org.vanta.dark.desktop` for every user, so the Vanta splash (dark background, logo, wordmark, violet-to-cyan progress bar) replaces the stock "Plasma made by KDE" splash. The user can change it in System Settings → Colors & Themes → Splash Screen.
- **Login screen (SDDM):** the Vanta theme is in `/usr/share/sddm/themes/vanta/` (`theme.conf`, `Main.qml`, `metadata.desktop` with `QtVersion=6`, and pictures rendered at build time from the Vanta SVG files). `/etc/sddm.conf.d/zz-vanta.conf` selects it with `[Theme] Current=vanta`. It shows a near-black Vanta background, the Vanta logo above the sign-in box, the wordmark and tagline, Archivo Black and Barlow Condensed text, violet and cyan accents, a centered sign-in box and Restart / Shut Down buttons. The same files are on the live ISO and in an installed system. The same file turns off SDDM's on-screen keyboard (`[General] InputMethod=`), because that keyboard covered the login box; a tablet user can set `InputMethod=qtvirtualkeyboard` to get it back. Wayland sessions can still be picked with the session button.
- **Lock screen (kscreenlocker):** the lock screen UI comes from the Plasma desktop shell package (`/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/`). The build hook adds a dark scrim, the Vanta logo, and a Vanta clock (Archivo Black time, Barlow Condensed date, violet and cyan accent line) to the installed `LockScreenUi.qml`, and copies the logo next to it. The patch also hides the **Virtual Keyboard** button and removes the **Sleep** and **Switch User** actions from the lock screen (`actionItems: []`), so the screen only asks for the password. The password box, unlock and the user avatar stay Plasma's own code, so unlocking stays safe. Vanta Look and the first-login script also set the lock screen wallpaper to the same Vanta picture as the desktop wallpaper (`~/.config/kscreenlockerrc`), so presets change the lock screen too. The user can still change the lock screen wallpaper in System Settings → Screen Locking → Appearance.

## What KDE Plasma already lets the user change

KDE is the most customisable mainstream desktop. Almost all of this works today, per user, in **System Settings → Colors & Themes** or by right-clicking the desktop and choosing **Edit Mode**:

| Interface part | Covered by KDE now? | How |
|---|---|---|
| Colours | Yes | Colour schemes, including a colour-scheme editor |
| Fonts | Yes | Font settings for every text role |
| Icons and mouse cursors | Yes | Icon and cursor themes |
| Application style (buttons, menus, scroll bars) | Yes | Breeze, or extra styles such as Kvantum |
| Panel (taskbar) position, size, floating style | Yes | Edit Mode on the panel |
| Panel contents and widgets | Yes | Add or remove widgets |
| Start menu style | Yes | Pick a menu widget (Kickoff is the default) |
| Desktop widgets | Yes | Add or remove widgets |
| Window borders, title bars, button order | Yes | Window decorations (Aurorae themes, or custom colours) |
| Whole-look presets | Yes | Global Themes, or Vanta Look |
| Splash screen (while the desktop loads) | Yes | Vanta startup splash is the default; System Settings → Splash Screen can change it |
| Login screen (the first screen when the PC starts) | Yes | Vanta SDDM theme is the default; changing it needs admin rights in System Settings → Login Screen (SDDM) |
| Lock screen | Partly | Vanta wallpaper, logo, clock and accent; Virtual Keyboard button, Sleep and Switch User are hidden; password box and unlock are Plasma's. Wallpaper and appearance can be changed in System Settings → Screen Locking |
| Animations and effects | Partly | Built-in desktop effects, on/off and speed. New effects need code. |
| Sounds | Partly | Swap system sound files; a sound-pack picker with previews is custom work |
| Boot menu | No (separate) | Vanta GRUB theme is the default on UEFI and on the installed system; ISOLINUX menu is Vanta-styled on BIOS. The files are in `/boot/grub/themes/vanta` and `/usr/share/vanta/grub-theme`; an admin can change them |
| Boot screen (logo while Linux starts) | Yes | Plymouth Vanta boot splash is the default; Plymouth themes can be installed by an admin |
| Taskbar / panel look | Yes | Plasma Style themes change panels and widgets |
| Desktop wallpaper | Yes | Any picture, or a slideshow |

## Still to do later (needs testing on a real screen or extra code)

1. **More lock screen layout changes:** Vanta now sets the lock screen wallpaper, logo, clock and accent. A completely different lock screen layout needs QML work on the security screen, so keep changes small.
2. **Window shapes:** rounded corners come from window decorations. Arbitrary window shapes need window-manager code and can break apps. Do not promise them.
3. **Sounds and animations:** free/open sound pack and a Vanta animation preset. Not in the ISO yet.
4. **One Vanta control centre:** Vanta Look is a simple preset picker. A full "Vanta Settings" app with a visual colour editor and one-click swap of boot, login and desktop is a later project.

## What has been seen on a real screen so far

Each push builds the ISO and boots it in QEMU (the free virtual machine) twice: legacy BIOS at 1024x768 and UEFI at 1920x1080. The test takes screenshots of the boot menu, the boot splash, the desktop startup splash, the lock screen and the login screen, and the self-test checks the theme files. A third job installs Vanta to a virtual disk and boots the installed disk: its screenshots show the installed GRUB menu, the Vanta login screen, the desktop, Vanta Look and the lock screen. The newest run number is in [README.md](../README.md).
