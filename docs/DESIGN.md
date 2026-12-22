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
- **Global theme:** `Vanta Dark` (`org.vanta.dark.desktop`) is installed, so you can pick it in System Settings → Colors & Themes → Global Theme. It sets Vanta Dark colours, Breeze widget style, Breeze Dark icons, Breeze cursors, Breeze window borders and the Vanta panel layout. Vanta does not apply it by itself at login, because changing the running panel layout during login can crash the Plasma desktop. Use it when you want the Vanta panel template, or edit the panel directly in Edit Mode.
- **Panel and menu layout:** the desktop starts with KDE's standard panel layout, which matches the Vanta design: bottom panel, Kickoff start menu on the left, desktop pager, icon-only task bar, system tray, digital clock and "show desktop". The user can move, resize and edit it in Edit Mode. The `Vanta Panel` template (`org.vanta.desktop.defaultPanel`) is there for the Global Theme and for the layout reset.
- **First login:** `vanta-first-run` waits for the Plasma desktop, lets it settle for about 20 seconds, then applies the Vanta Dark colour scheme and Vanta wallpaper once, with retries. A marker file stops it from running again. It never restarts the desktop.
- **No crash-report windows:** Vanta switches off KDE's crash handler window (DrKonqi). A crash still goes to the system journal (`coredumpctl`), and a crashed desktop still restarts by itself. Vanta has no internet bug-report form.
- **Vanta Look:** preset picker described above. It changes the colour scheme and wallpaper only, so the desktop stays up while it works.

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
| Splash screen (while the desktop loads) | Yes | Splash screen themes |
| Login screen (the first screen when the PC starts) | Partly | Separate program (SDDM). Uses a theme; changing it asks for admin rights. |
| Lock screen | Partly | Can change wallpaper, clock and media controls; layout is mostly fixed |
| Animations and effects | Partly | Built-in desktop effects, on/off and speed. New effects need code. |
| Sounds | Partly | Swap system sound files; a sound-pack picker with previews is custom work |
| Boot menu | No (separate) | GRUB boot menu; needs its own theme files |
| Boot screen (logo while Linux starts) | No (separate) | Plymouth boot animation; needs a custom theme |
| Taskbar / panel look | Yes | Plasma Style themes change panels and widgets |
| Desktop wallpaper | Yes | Any picture, or a slideshow |

## Still to do later (needs testing on a real screen or extra code)

1. **SDDM login theme:** a Vanta login screen (wallpaper, logo, dark violet box). Not in the ISO yet; SDDM still uses the Debian/Breeze theme.
2. **GRUB and Plymouth boot themes:** Vanta boot menu and boot splash. They need their own theme files and careful testing. Not in the ISO yet.
3. **Lock screen layout:** custom layout needs QML (the language KDE interfaces are written in). Keep the default lock screen first, because it is the security screen.
4. **Window shapes:** rounded corners come from window decorations. Arbitrary window shapes need window-manager code and can break apps. Do not promise them.
5. **Sounds and animations:** free/open sound pack and a Vanta animation preset. Not in the ISO yet.
6. **One Vanta control centre:** Vanta Look is a simple preset picker. A full "Vanta Settings" app with a visual colour editor and one-click swap of boot, login and desktop is a later project.

Nothing has been seen on screen yet. The first virtual machine test will show what works and what needs a fix.
