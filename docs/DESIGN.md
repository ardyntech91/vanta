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

## Vanta Look settings app

Open the application menu and click **Vanta Look**. It is a GTK 3 settings window with a dark violet and cyan look. It opens fast and shows every control with a short plain-English description below it. Every change is applied at once and saved in `~/.config/vanta/look.conf` (plus the normal KDE config files and the system login/boot theme files), so it stays after a reboot.

| Settings group | Controls | What it changes |
|---|---|---|
| Look preset | Vanta Dark, Vanta Cyber, Vanta Amethyst, Vanta Light | Colour scheme, desktop wallpaper, lock screen wallpaper and the current preset marker |
| Sound | Vanta system sounds on/off, sound to play (open, close, error, login), volume 0–100, **Play sound** button | Vanta WAV sounds made at run time (`~/.local/share/vanta/sounds/*.wav`), scaled by volume (`~/.cache/vanta/sounds/`), played with `paplay`, `pw-play` or `aplay`. Off skips every sound. Vanta Apps plays open, close and error; a login autostart entry plays the login sound |
| Animation speed | Off, Fast, Normal, Relaxed, with a moving preview bar in the same window | KDE `kdeglobals` `[KDE] AnimationDurationFactor` = 0, 0.5, 1, 2; KDE is told to reconfigure |
| Window shape | Rounded corners on/off, corner radius 0–32 | The third-party KDE Rounded Corners KWin effect (`kwin4_effect_shapecorners`): `~/.config/kwinrc` `[Plugins]` and `[Round-Corners] Size` / `InactiveCornerRadius`; KWin is told to reconfigure. The result shows on the next window opened |
| Panel | Position top/bottom/left/right, height 28–96, floating on/off, auto hide on/off | Plasma panel through the PlasmaShell D-Bus script API (`panels()[0]`: `location`, `height`, `floating`, `hiding`). Settings persist in Plasma's panel config and `look.conf` |
| Colour accent | Violet, Cyan, Emerald, Amber, Rose, plus a custom colour picker | `kdeglobals` `[General] AccentColor`, `LastUsedCustomAccentColor`, `AccentColorFromWallpaper=false`, `[Colors:Selection] BackgroundNormal`/`BackgroundAlternate` and active foreground colours. Vanta Apps reads `look.conf` and uses the same accent for its title, info text, row highlight and selection |
| Wallpapers | Four Vanta wallpapers, plus **Choose your own image...** | Opens a file chooser, checks the file with GdkPixbuf that it is a real image, shows a clear error if not, copies it to `~/.local/share/vanta/wallpapers/user-*.ext`, sets the desktop and lock screen wallpaper, and saves the path in `look.conf` |
| Fonts | Text size Small / Normal / Large, font picker limited to installed fonts (`fc-list`) | `kdeglobals` `[General] font`, `fixed`, `smallestReadableFont`, `toolBarFont`, `menuFont` with sizes 9, 10 or 12 and the chosen installed family |
| Login screen and boot | Vanta branding on/off, Vanta branded / Plain dark | Root helper `/usr/local/bin/vanta-look-system` (allowed in `/etc/sudoers.d/vanta-look`) writes `/etc/sddm.conf.d/zzz-vanta-user.conf` `Current=` and `/etc/plymouth/plymouthd.conf` `Theme=` and rebuilds the initramfs when the boot theme changes. Full Vanta: `vanta` login + `vanta` boot. Plain dark: `vanta-plain` login (dark background, no logo or wordmark, neutral grey accents) + `text` boot. Branding off: system Breeze login theme (or `vanta-plain` if Breeze is absent) + `text` boot |
| Reset | **Reset everything to default Vanta** with a confirmation dialog | Puts back Vanta Dark, violet accent, Vanta wallpaper, sound on at 70, normal animation, rounded corners at 12, bottom panel 44 px (not floating, no auto hide), normal system font, Vanta branding and boot splash |

In a terminal you can also run:

```sh
vanta-look list
vanta-look apply vanta-cyber
vanta-look set accent cyan
vanta-look set animation_speed relaxed
vanta-look choose-wallpaper /path/to/picture.png
vanta-look play-sound login
vanta-look show
vanta-look reset
```

The window and the command line use the same backend. After a setting is changed, the user can still change colours, fonts, icons, panel and so on in System Settings, and it stays changed. The existing KDE colour schemes and the colour editor still work.

## Vanta Control Centre

The **Vanta Control Centre** is a second, simpler front end for the same `vanta-look` backend. It is in the application menu under **Settings** (and **System Settings**) as `/usr/share/applications/vanta-control-centre.desktop`. It opens a fixed 940x660 GTK 3 window with a dark Vanta sidebar and five pages: Themes, My Looks, Appearance, Desktop, and Sound & System. It has a Reset button in the sidebar.

- **Themes:** Violet (default), Cyan and Midnight one-click presets. Each sets accent, wallpaper preset, animation, corner radius, panel side/size/floating/auto-hide/visibility, font size, sound volume and branding together.
- **My Looks:** saves the whole current look under a name you type in `~/.config/vanta/looks.conf`, lists saved looks with a short summary, applies one live with a single click and removes one from the list. It uses the same apply code as the one-click themes. The same looks work from the command line (`vanta-look looks`, `save-look`, `apply-look`, `remove-look`).
- **Appearance:** accent swatches plus custom colour, four wallpaper presets, text size and font family.
- **Desktop:** animation speed, corner radius and corners switch, panel side, panel thickness, auto-hide and show panel.
- **Sound & System:** Vanta sounds on/off, volume in steps of 5, play test sound, and login/boot branding on/off.
- **Reset to defaults:** one click puts every setting and the login/boot theme back to default Vanta.

Every control calls the same `set_key` / `apply_*` code and writes the same `look.conf`; login restore picks the saved values up after reboot. The window shows a status line for each change and lists live limits in [CONTROL-CENTRE.md](CONTROL-CENTRE.md).

The installed-system test `vanta-control-centre-test` clicks the real widgets with `xdotool` (the window writes the visible click centres to `/tmp/vanta-control-centre-layout.tsv`), checks each change live, takes before/after screenshots, measures open and apply times, and leaves a picked look for a new first reboot phase `control-centre`. That phase checks the picked look after reboot, the non-Vanta login theme, then reopens the window, clicks Show panel, clicks Reset and checks the defaults. See [CONTROL-CENTRE.md](CONTROL-CENTRE.md) and [SELF-TEST.md](SELF-TEST.md).

### How the build proves the settings stay

The install test now restarts the installed VM once per group of related settings and checks the saved `look.conf` plus the live KDE/system state after each restart, with a screenshot. Related settings share a reboot, so there are 9 setting groups plus the setup boot and the final reset boot (36 reboot checks, 15 screenshots):

| Reboot group | Settings changed together and checked after the restart |
|---|---|
| sound | sounds off, volume 35 (checked after the reboot); then sounds on, volume 70 |
| animation-corners | animation normal; rounded corners on; then animation relaxed and corner radius 28 |
| animation-corners-off | animation relaxed and corner radius 28 (checked after the reboot); then rounded corners off, radius 20 and animation off |
| panel | animation off, corners off, radius 20; then panel top, height 60, floating off, auto hide off |
| panel-side | panel top, height 60, floating off, auto hide off (checked after the reboot); then panel left, height 72, floating off, auto hide on |
| look | panel left, height 72, floating off, auto hide on (checked after the reboot); then accent cyan, custom wallpaper, font size 12 and DejaVu Sans |
| branding-off | accent cyan, custom wallpaper and custom font (checked after the reboot); then branding off (Breeze login, text boot) |
| branding-plain | branding off (checked after the reboot); then branding on with plain-dark style (`vanta-plain` login, text boot) |
| branding-vanta | plain-dark style (checked after the reboot, screenshots of the real plain login and plain boot splash); then Vanta style (`vanta` login and boot) |
| final reset | Vanta style (checked after the reboot, screenshots of the real Vanta login and Vanta boot splash); then reset to defaults and check them |

### How the build proves sound and branding are real

- **Sound capture (exact method):** QEMU gets `-audiodev wav,id=snd0,path=$OUT/qemu-audio.wav -device intel-hda -device hda-output,audiodev=snd0` (Intel HDA card, host WAV backend). Inside the live guest, the self-test finds the default PipeWire/PulseAudio output sink and runs `parecord --device=<sink>.monitor --format=s16le --rate=44100 --channels=1` into `audio-on.wav` in the host shared folder while it plays the Vanta login sound (`vanta-look play-sound login`) with sounds on and volume 70. It repeats into `audio-off.wav` with sounds off and volume 35. It reads the raw samples and reports duration, peak sample (of 32767), percent of full scale, dBFS and RMS. `look-sound-record-on` needs at least 0.25 s and peak at least 300; `look-sound-record-off` needs at least 0.5 s, peak at most 128 and peak less than one twentieth of the on peak. The live self-test has 87 checks (3 new audio checks); the installed self-test has 90 checks and the full installed report has 130 checks (all 127 old checks still pass, plus the 3 new audio checks); the reboot report adds 36 checks.
- **Real boot and login screens:** the host takes an early screenshot every second for 45 s in each branding reboot boot. `tools/reboot-shots.py` keeps real frames: Vanta splash needs the Vanta violet/cyan glow signature, while plain-dark and branding-off must have no Vanta splash frame and pick a real text/quiet boot frame; the real login screen is captured after logout and its host pixel statistics and greeter log theme are checked. Branding off shows the system Breeze login screen with no Vanta cyan accent; plain dark shows a dark neutral login screen with no Vanta logo. The saved `req-reboot-branding-{off,plain,vanta}-{login,splash}.png` files are actual QEMU screens, not config files.
- **Panel settings across a reboot:** `vanta-look` sets the live panel with the Plasma shell script, then writes the `PlasmaViews` keys for panel height (`Defaults` `thickness`), floating and auto hide (`panelVisibility`) to `plasmashellrc` (and keeps `plasma-org.kde.plasma.desktop-appletsrc` in sync), because Plasma reads those keys at start.

## What the ISO sets up

- **Colour schemes:** `VantaDark`, `VantaCyber`, `VantaAmethyst`, `VantaLight` in `/usr/share/color-schemes/`. They appear in System Settings → Colors & Themes → Colors, where the colour editor can change every single colour.
- **Wallpapers:** one per preset in `/usr/share/backgrounds/vanta/`. The SVG files are the editable sources. `tools/make-presets.py` makes the Cyber, Amethyst and Light SVGs from the default design.
- **Global theme:** `Vanta Dark` (`org.vanta.dark.desktop`) is installed, so you can pick it in System Settings → Colors & Themes → Global Theme. It sets Vanta Dark colours, Breeze widget style, Breeze Dark icons, Breeze cursors, Breeze window borders, the Vanta panel layout and the Vanta startup splash. Vanta does not set it as the global theme at login, because changing the running panel layout during login can crash the Plasma desktop. Use it when you want the Vanta panel template, or edit the panel directly in Edit Mode.
- **Panel and menu layout:** the desktop starts with KDE's standard panel layout, which matches the Vanta design: bottom panel, Kickoff start menu on the left, desktop pager, icon-only task bar, system tray, digital clock and "show desktop". The user can move, resize and edit it in Edit Mode. The `Vanta Panel` template (`org.vanta.desktop.defaultPanel`) is there for the Global Theme and for the layout reset.
- **First login:** `vanta-first-run` waits for the Plasma desktop, lets it settle for about 20 seconds, then applies the Vanta Dark colour scheme and Vanta wallpaper once, with retries. A marker file stops it from running again. It never restarts the desktop.
- **No crash-report windows:** Vanta switches off KDE's crash handler window (DrKonqi). A crash still goes to the system journal (`coredumpctl`), and a crashed desktop still restarts by itself. Vanta has no internet bug-report form.
- **Vanta Look:** the settings app described above. Presets change the colour scheme and the desktop and lock screen wallpapers; the other controls change their own KDE or Vanta config and apply live. `vanta-look` needs `python3-gi`, `gir1.2-gtk-3.0`, `python3-gi-cairo`, `qdbus-qt6`, `pulseaudio-utils`, `alsa-utils` and `fonts-dejavu-core` (listed in `vanta.list.chroot`).
- **Fonts:** Archivo Black and Barlow Condensed (Google Fonts, SIL Open Font License) are installed in `/usr/share/fonts/truetype/vanta/`. `tools/fetch-fonts.sh` downloads the font files from a fixed Google Fonts commit and checks their SHA-256 before the build. They are used by the login screen, both splash screens and the lock screen. They also appear in System Settings → Fonts, so the user can pick them for the desktop too.

## Vanta login screen, boot splash, startup splash and lock screen

- **Boot menu (GRUB and ISOLINUX):** on UEFI the live ISO and the installed system use a Vanta GRUB theme: near-black Vanta background, logo, wordmark, the **Vanta Linux** title, a violet highlight bar on the selected entry, and the timer line at the bottom. The theme is in `/usr/share/vanta/grub-theme/` on the live ISO and in `/boot/grub/themes/vanta/` on the installed system. It has background pictures for 1920x1080 and 1024x768, PF2 fonts made at build time (Vanta Display 44, Vanta Menu 28, Vanta Small 18), and violet `select_*.png` highlight tiles. The normal boot entry is default (entry 0), and the menu starts it after 5 seconds. On BIOS the live ISO uses an ISOLINUX menu in the same colours with **Boot Vanta Linux** as the default entry and **Vanta (safe mode)** below it. The installed system gets its GRUB theme from `vanta-install-tweaks`, which runs in the new system before the bootloader is installed: it copies the theme to `/boot/grub/themes/vanta` and sets `GRUB_DEFAULT=0`, `GRUB_TIMEOUT=5`, `GRUB_TIMEOUT_STYLE=menu`, `GRUB_GFXMODE="1920x1080,1024x768,auto"`, `GRUB_GFXPAYLOAD_LINUX=keep`, `GRUB_TERMINAL_OUTPUT="gfxterm"` and `GRUB_THEME="/boot/grub/themes/vanta/theme.txt"` in `/etc/default/grub`.
- **Boot splash (Plymouth):** the `plymouth` package runs the Vanta theme in `/usr/share/plymouth/themes/vanta/`. It shows a near-black background, the Vanta logo and a progress bar that runs from violet to cyan with a moving dot (`vanta.script`, `bar-track.png`, `bar-fill.png`, `bar-dot.png`). The build hook `0600-vanta-themes` makes it the default theme (`plymouth-set-default-theme vanta`, `/etc/plymouth/plymouthd.conf` `Theme=vanta`) and rebuilds the initramfs so the theme is inside it. It shows on both legacy BIOS and UEFI boot.
- **Startup splash (KDE Plasma splash while the desktop loads):** the Vanta Dark global theme package contains `contents/splash/Splash.qml` and its pictures. KDE reads the splash theme from `ksplashrc`, not from `kdeglobals`: on first login Plasma writes the Debian default theme to `~/.config/kdedefaults/ksplashrc`, and that hid the Vanta splash. So Vanta ships `/etc/xdg/ksplashrc` and `/etc/skel/.config/ksplashrc` with `[KSplash] Theme=org.vanta.dark.desktop`: the system file covers every user and the skel file gives each new user an own `ksplashrc` that wins over `kdedefaults`. The Vanta splash (dark background, logo, wordmark, violet-to-cyan progress bar) replaces the stock "Plasma made by KDE" splash. The user can change the splash in System Settings → Colors & Themes → Splash Screen (that writes `~/.config/ksplashrc`). Vanta does **not** set `[KDE] LookAndFeelPackage` in `/etc/xdg/kdeglobals`: with the Vanta theme as the base for a brand-new user, Plasma's first-login layout step gave the live desktop no panel at all, and `vanta-look` then failed on the missing panel. Vanta keeps KDE's standard default global theme (the Debian one) for the panel, and sets colours, wallpaper and splash separately. The Vanta Panel layout template (`org.vanta.desktop.defaultPanel`) is a valid Plasma layout template (`X-Plasma-Shell`, `X-Plasma-ContainmentCategories: ["panel"]`), so picking the Vanta global theme in System Settings → Global Theme still builds the Vanta panel.
- **User name and face:** the live ISO names the live user **Vanta User** (`vanta-live-session` runs `usermod -c`), not "Debian Live user". The build hook `0600-vanta-themes` replaces the Debian swirl in `/etc/skel/.face` with the Vanta logo, so the application menu, lock screen and logout dialog show the Vanta logo for the live user and for users created by the installer.
- **Login screen (SDDM):** the Vanta theme is in `/usr/share/sddm/themes/vanta/` (`theme.conf`, `Main.qml`, `metadata.desktop` with `QtVersion=6`, and pictures rendered at build time from the Vanta SVG files). The Vanta Look build hook also makes `/usr/share/sddm/themes/vanta-plain/`, a plain dark copy with no logo, no wordmark and neutral grey accents. `/etc/sddm.conf.d/zz-vanta.conf` selects the Vanta theme with `[Theme] Current=vanta`; Vanta Look writes `zzz-vanta-user.conf` later in the same folder when the user picks plain dark or turns branding off. It shows a near-black Vanta background, the Vanta logo above the sign-in box, the wordmark and tagline, Archivo Black and Barlow Condensed text, violet and cyan accents, a centered sign-in box and Restart / Shut Down buttons. The same files are on the live ISO and in an installed system. The same file turns off SDDM's on-screen keyboard (`[General] InputMethod=`), because that keyboard covered the login box; a tablet user can set `InputMethod=qtvirtualkeyboard` to get it back. Wayland sessions can still be picked with the session button. For a normal (not automatic) login of an installed system, `vanta-install-tweaks` saves the X11 session in `/var/lib/sddm/state.conf` (`[Last]` `Session=/usr/share/xsessions/plasmax11.desktop`): SDDM lists Wayland sessions first and, with no saved session, preselects Wayland.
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
2. **Window shapes:** rounded corners use the third-party KDE Rounded Corners KWin effect (downloaded at build time from SourceForge, SHA-256 checked in `0700-vanta-look.hook.chroot`; if the nightly file changes, the build checks the package name and plugin file before install, and the build fails if the plugin is missing). Arbitrary window shapes still need window-manager code and can break apps. Do not promise them.
3. **Sounds and animations:** Vanta now has four synthesised system sounds with a volume control and preview, and KDE animation speed control with a preview. A free/open sound pack with more sounds and per-event KDE sound mapping is a later addition.
4. **One Vanta control centre:** Vanta Control Centre is now the one window for presets, appearance, desktop and system settings, including the custom wallpaper image and full font pickers. The older Vanta Look window still opens and works for its remaining controls. A full visual colour editor for every KDE colour role, and editing boot menu (GRUB) themes from the window, are still later work.

## What has been seen on a real screen so far

Each push builds the ISO and boots it in QEMU (the free virtual machine) twice: legacy BIOS at 1024x768 and UEFI at 1920x1080. The test takes screenshots of the boot menu, the boot splash, the desktop startup splash, the lock screen and the login screen, and the self-test checks the theme files. It also records the VM's own audio sink while it plays a Vanta sound and proves the recording has audio and goes quiet when sounds are off. A third job installs Vanta to a virtual disk, boots the installed disk, then reboots it once per settings group and checks the settings stay, including real screenshots after turning branding off, plain dark and back to Vanta. The newest run number is in [README.md](../README.md). Full counts and limits are in [SELF-TEST.md](SELF-TEST.md).
