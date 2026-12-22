# Vanta look and feel

Tarik's rule: **every part of the interface must be changeable by the user.** The default is dark and clean, with violet and cyan accents. Presets are fine, and the whole look should be swappable in one step.

## Vanta default palette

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

The default wallpaper is a dark violet-to-cyan gradient with the Vanta "V" and wordmark. The logo is a rounded dark square with the same V.

The SVG files in `vanta/config/includes.chroot/usr/share/backgrounds/vanta/` and `.../pixmaps/` are the editable sources. The build renders them to PNG with `tools/render-assets.sh`.

## What KDE Plasma already lets the user change

KDE is the most customisable mainstream desktop. Almost all of this works today, per user, in **System Settings → Colors & Themes** or by right-clicking the desktop and choosing **Edit Mode**:

| Interface part | Covered by KDE now? | How |
|---|---|---|
| Colours | Yes | Colour schemes, including a colour-scheme editor |
| Fonts | Yes | Font settings for every text role |
| Icons and mouse cursors | Yes | Icon and cursor themes |
| Application style (buttons, menus, scroll bars) | Yes | Built-in styles, or extra styles such as Kvantum |
| Panel (taskbar) position, size, floating style | Yes | Edit Mode on the panel |
| Panel contents and widgets | Yes | Add or remove widgets |
| Start menu style | Yes | Pick a menu widget, or install a different one |
| Desktop widgets | Yes | Add or remove widgets |
| Window borders, title bars, button order | Yes | Window decorations (Aurorae themes, or custom colours) |
| Whole-look presets | Yes | Global Themes swap colours, style, icons, borders, layout, splash and more in one click |
| Splash screen (while the desktop loads) | Yes | Splash screen themes |
| Login screen (the first screen when the PC starts) | Partly | It is a separate program (SDDM). It uses a theme, but changing it asks for admin rights. |
| Lock screen | Partly | Can change wallpaper, clock and media controls; the layout is mostly fixed. |
| Animations and effects | Partly | Built-in desktop effects, with on/off and speed. New effects need code. |
| Sounds | Partly | Swap system sound files or the sound theme. A full sound-pack picker with previews is custom work. |
| Boot menu | No (separate) | It is the GRUB boot menu. Needs its own theme files. |
| Boot screen (logo while Linux starts) | No (separate) | It is Plymouth, a separate boot animation. Needs a custom theme. |
| Taskbar / panel look | Yes | Plasma Style themes change panels and widgets |
| Desktop wallpaper | Yes | Any picture, or a slideshow |

## What needs custom work later (Phase 2 and later)

1. **"Down to the T" is a Vanta promise, not a KDE promise.** KDE covers most of it. These parts need extra work:
   - **Boot screen:** a Vanta Plymouth theme (violet/cyan V, dark background).
   - **Boot menu:** a Vanta GRUB theme.
   - **Login screen:** a Vanta SDDM theme with the wallpaper, logo and fonts.
   - **Lock screen:** a custom layout needs QML (the language KDE interfaces are written in). Keep the default lock screen first, because it is the security screen.
   - **Window shapes:** rounded or differently shaped corners can be themed. Truly arbitrary window shapes need custom window-manager code and can break apps. Do not promise free-form window shapes.
   - **Animations and sounds:** KDE's built-in set can be switched on and off and sped up. New Vanta animations and a one-click sound pack need custom code.
2. **One Vanta control centre.** KDE's settings are spread across many pages, and boot/login parts are system-wide. A single "Vanta Look" app with presets, one-click whole-look swap, and reset-to-default is a good later project.

Nothing has been seen on screen yet. The first VM test will show what works.
