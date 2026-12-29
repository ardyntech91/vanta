# Windows apps on Vanta

## Does Rust make Windows apps run?

**No.** Rust is a programming language. It does not translate Windows programs, and it cannot make a Windows program run on Linux. Wine, Bottles and Proton do that translation.

Rust is still useful for Vanta:

- Writing our own apps and system tools, such as RustyFiles and Argus.
- Writing new Vanta desktop parts later (for example, a Vanta Look settings app).
- Writing safe, fast helper tools.

Rust is a good tool for what we build. It is not a compatibility layer.

## The honest goal

"Make everything Windows can run" is not possible safely. No tool runs every Windows program on Linux. Online games with kernel-level anti-cheat block Linux on purpose, and bypassing that is not allowed. The real goal is: **make as many Windows apps work as possible, and say clearly which ones will not.**

## What was tested for real (installed Vanta in QEMU with KVM)

In the installed-system test (`tools/install-test.sh`, phase 2), the test VM
downloads two real, free Windows programs **inside the VM**, installs them
with the **Vanta Windows Apps** helper, opens them on the Vanta desktop, saves
files, and takes screenshots. The screenshots below are the real VM screen
from that test.

| App | Version and file | Installer size | Result |
|---|---|---|---|
| **Notepad++** | 8.9.9.1 x64 (`npp.8.9.9.1.Installer.x64.exe`) from `github.com/notepad-plus-plus/notepad-plus-plus` | 7,048,536 bytes, sha256 `ce3267f5c4e7e42f847e00f4b20234da6150647203033cdde34a69593efc3152` | Installed with `vanta-windows-apps install-app ... /S`. Opened `C:\vanta-test\npp-saved.txt`, typed `Vanta Windows app test: saved from Notepad++`, pressed Ctrl+S; the file on disk contains the text (44 bytes). Screenshot taken. |
| **7-Zip** | 23.01 x64 (`7z2301-x64.exe`) from `www.7-zip.org` | 1,589,510 bytes, sha256 `26cb6e9f56333682122fafe79dbcdfd51e9f47cc7217dccd29ac6fc33b5598cd` | Installed with `vanta-windows-apps install-app ... /S`. `7z.exe a` made `C:\vanta-test\vanta-test.7z` from the Notepad++ file (178 bytes), and `7z.exe l` lists `npp-saved.txt`. 7-Zip File Manager (`7zFM.exe`) opened the archive in a window on the Vanta desktop. Screenshot taken. |

### Notepad++ on the Vanta desktop

![Notepad++ showing the saved file on the Vanta desktop](winapp-notepadpp.png)

### 7-Zip File Manager on the Vanta desktop

![7-Zip File Manager showing vanta-test.7z with npp-saved.txt on the Vanta desktop](winapp-7zip.png)

The same two apps also passed in the 1024x768 BIOS run (Notepad++ window and
7-Zip window screenshots `req-winapp-npp.png` and `req-winapp-7zip.png` in the
`vanta-install-test-bios-1024x768` artifact). Wine reports version
`wine-10.0 (Debian 10.0~repack-6)`.

### What the test checks

The Windows app test is `/usr/local/bin/vanta-winapp-test`. It runs only in
the installed test VM when the host share is attached, after the normal
self-test, and adds these checks to `report.txt`:

| Check | What it proves |
|---|---|
| `winapp-download` | Both installers downloaded inside the VM (sizes above) |
| `winapp-notepadpp-install` | Notepad++ installed by `vanta-windows-apps install-app` and `notepad++.exe` exists in the Wine prefix |
| `winapp-notepadpp-save` | Text typed into the Notepad++ window and saved with Ctrl+S is in the file on disk |
| `winapp-notepadpp-window` | A visible Notepad++ window was found and `req-winapp-npp.png` was saved |
| `winapp-7zip-install` | 7-Zip installed by `vanta-windows-apps install-app` and `7z.exe` / `7zFM.exe` exist |
| `winapp-7zip-archive` | 7-Zip created the `.7z` archive and lists `npp-saved.txt` |
| `winapp-7zip-window` | A visible 7-Zip window was found and `req-winapp-7zip.png` was saved |

The job also requires both screenshots and at least one `PASS|winapp-` line.
Logs (`winapp-npp.log`, `winapp-7zip.log`, `winapp-files.txt`,
`winapp-npp-saved.txt`, `winapp-vanta-test.7z`) are uploaded with the install
test artifact.

### Notes and fixes found during the test

- The first measured run (51241038889) showed both apps working and both
  window screenshots were taken, but the test script wrongly looked for the
  screenshots inside the guest share (the host saves them in its own folder)
  and looked for the 7-Zip window only by title. The script now uses the
  host's screenshot acknowledgement and also matches the `7zFM` window class.
  It also hides a race: the Notepad++ window screenshot request now happens
  after the save check.
- Notepad++ is downloaded from its fixed official release URL. Looking up
  "latest" through the GitHub API hit the unauthenticated rate limit on one
  shared GitHub runner; the fixed release URL avoids that. 7-Zip's link is
  read from the official download page, with a verified fallback
  (`7z2301-x64.exe`).
- The test installs silently with `/S`, opens the text file through the
  program arguments, and sends keys with `xdotool` in the X11 session. It does
  not click through the installers' graphical wizard.

### Piece 29: a new app window now comes to the front

In the Piece 29 live VM runs (BIOS 1024x768 and UEFI 1920x1080), 7-Zip from
the application menu and Notepad from Vanta Windows Apps opened **behind**
the window that had focus (KWin blocks focus stealing for new Wine windows).
The window was there, but the user could not see it. `vanta-windows-apps`
now starts a small background helper (`focus_app_window`) when it runs an
app: it waits for the app's first visible main window (up to 20 s), then asks
the window manager to raise and focus it with `xdotool windowraise` and
`xdotool windowactivate`. The relaunch test checks this with
`wine-focus-<app>`: the window of the first launch (or a companion window of
the same app: same process or same WM_CLASS, as VLC opens next to its main
window) must be the active window without help from the test. That check runs
in QEMU X11 only so far. The open-click check waits longer for Steam (up to
about 40 s), because Steam restarts its background client after a menu click
while it is minimized.

## Vanta Apps window (no terminal needed)

The installed system has a **Vanta Apps** window. Open the application menu and
click **Vanta Apps**.

The window lists common Windows programs:

- Firefox (official Windows installer)
- Google Chrome (official Linux package; see the note below)
- 7-Zip
- Notepad++
- VLC media player
- Steam
- Microsoft Office / Word: the row says **Open note** and opens a note with safe
  ways to open Word files. It does not download Office from unknown sites.

For each app, click **Install**. The window downloads the installer and runs it
in the Vanta Wine folder (`~/.wine`) with the `vanta-windows-apps` helper. It
shows a progress bar and a clear success or error message. If the download
fails, for example with no internet, it says plainly that the download failed
and that nothing was installed.

The window also has **Open Bottles**, **Choose your own .exe...** and **Close**
buttons.

![Vanta Apps window](vanta-apps.png)

![Vanta Apps after it installed 7-Zip](vanta-apps-install.png)

## Every Vanta Apps button tested in the VM

The installed-system test runs `/usr/local/bin/vanta-apps-test` on both
firmwares: BIOS at 1024x768 and UEFI at 1920x1080. It presses each button in
the real Vanta Apps window, saves screenshots of progress, outcome and the app
open, and checks the text in the window. It adds 31 checks to the installed
report. With the older 69 installed checks, the full installed report has
**100 checks** (the live ISO self-test still has 57 checks).

The results below are from the real VM on both firmwares:

| Button or case | What the test does | Result |
|---|---|---|
| **Firefox** | Presses Install. Downloads the official Firefox Windows installer (about 93 MB), installs it with `/S`, opens `firefox.exe`. | Works. `Done: Firefox is installed.` message, Firefox window and all screenshots saved. |
| **Google Chrome** | Presses Install. Downloads the official Google Chrome **Linux** package (about 145 MB) and extracts it into `~/.local/share/vanta-apps/chrome` (no root). Opens the native Chrome window. | Works as a native Linux app. Chrome for Windows crashes in Wine (Wine Debugger: "Chrome-Setup.exe has encountered a serious problem"; WineHQ AppDB rates Chrome 120-139 "Garbage"), so the button and its row description say plainly that it installs the Linux package. Windows Chrome itself is not supported. |
| **VLC media player** | Presses Install. Downloads VLC 3.0.24 win64 from the fixed official VideoLAN URL (about 46 MB), installs it with `/S`, opens `vlc.exe`. | Works. `Done: VLC media player is installed.` message, VLC window and all screenshots saved. |
| **Steam** | Presses Install. Downloads `SteamSetup.exe` (about 2.4 MB) from Steam's official CDN, installs it with `/S`, opens `steam.exe`. | Works. `Done: Steam is installed.` message and the Steam window (splash and sign-in) open. Playing games and Steam downloads were not tested. |
| **Choose your own .exe...** | Opens the file picker, picks a real small Windows program: `7zFM.exe` copied from the installed 7-Zip folder to `~/Downloads/VantaCustom` (with its DLLs). Shows progress, opens 7-Zip File Manager, closes it with Alt+F4. | Works end to end. `Done: 7zFM.exe finished.` message and screenshots saved. |
| **Microsoft Office / Word** | Checks the row text says it opens a note. Presses the button and finds the note dialog. | Works. The row is honest (Open note) and the note opens. It is a note, not a download. |
| **Network off** | Removes the default route (network off), deletes the cached Firefox installer, presses the Firefox Install button, restores the route afterwards. | Works. A clear error appears in about 9 seconds: "Could not download Firefox. Check that you are connected to the internet (Wi-Fi or cable), then click Install again. Nothing was installed." It does not hang or stay silent. |
| **Bottles bottle** | Creates a bottle named `VantaTest` with Bottles' own `bottles-cli` inside the Bottles Flatpak, installs 7-Zip into that bottle with `/S`, opens 7-Zip File Manager from that bottle, then opens the Bottles window. | Works. `7z.exe` and `7zFM.exe` exist inside the `VantaTest` bottle, 7-Zip opens from that bottle, and the Bottles window screenshot is saved. The bottle was made with Bottles' command-line tool, not by clicking **Create bottle** in the GUI. |

### Screenshots from the VM

Firefox open:

![Firefox opened after the Vanta Apps install](winapp-firefox.png)

Google Chrome open (native Linux package):

![Google Chrome opened after the Vanta Apps install](winapp-chrome.png)

VLC media player open:

![VLC media player opened after the Vanta Apps install](winapp-vlc.png)

Steam open:

![Steam opened after the Vanta Apps install](winapp-steam.png)

Chosen `.exe` open (`7zFM.exe` from Choose your own .exe...):

![7-Zip File Manager opened through Choose your own .exe...](winapp-custom.png)

Office note dialog:

![Office note dialog with safe ways to open Word files](winapp-office.png)

Offline error when the network is off:

![Clear offline error in the Vanta Apps window](winapp-offline.png)

Bottles window with the created bottle:

![Bottles window with the created VantaTest bottle](winapp-bottle.png)

The Bottles window shows its "Eagle just got smarter" popup on this first run.
The test checks the `VantaTest` bottle on disk (`bottle.yml`, `7z.exe` and
`7zFM.exe` inside it) and opens 7-Zip from that bottle, so the bottle is real
even though the popup covers the bottle list in this screenshot.

7-Zip opened from the VantaTest bottle:

![7-Zip File Manager opened from the VantaTest bottle](winapp-bottle-7zip.png)

The older 7-Zip and Bottles screenshots still show the same window and helper:

![7-Zip File Manager opened after the Vanta Apps install](vanta-apps-7zip.png)

![Bottles window on the Vanta desktop](bottles.png)

The install-test artifacts also contain the progress and outcome screenshots for
each app: `req-vanta-apps-{firefox,chrome,vlc,steam}-{progress,done,app}.png`,
`req-vanta-apps-custom-{choose,progress,done,app}.png`,
`req-vanta-apps-office-dialog.png`, `req-vanta-apps-offline.png`,
`req-vanta-apps-bottle.png` and `req-vanta-apps-bottle-7zip.png`.

### New Vanta Apps checks (installed test only)

| Check | What it proves |
|---|---|
| `vanta-apps-{firefox,chrome,vlc,steam}-progress` | The Installing... message appeared in the window and its screenshot was saved |
| `vanta-apps-{firefox,chrome,vlc,steam}-done` | The outcome window screenshot was saved |
| `vanta-apps-{firefox,chrome,vlc,steam}-install` | The window shows `Done: X is installed.` |
| `vanta-apps-{firefox,chrome,vlc,steam}-app` | The installed app opened a real window; screenshot saved |
| `vanta-apps-custom-{choose,progress,done,install,app}` | File picker opened; progress, 7-Zip window and outcome screenshot saved; window shows `Done: 7zFM.exe finished.` |
| `vanta-apps-office-label`, `vanta-apps-office-shot`, `vanta-apps-office` | Row text is honest, note dialog opens and is screenshotted, pressing the button opens the note |
| `vanta-apps-offline-shot`, `vanta-apps-offline-error`, `vanta-apps-offline-restore` | Error screenshot saved; clear offline error in under 90 s; network works again |
| `bottles-bottle-create`, `bottles-bottle-install`, `bottles-bottle-7zip`, `bottles-bottle-gui` | Bottle `VantaTest` exists; 7-Zip installed inside it; 7-Zip opens from it; Bottles window screenshot saved |

The build workflow runs these checks after the installed self-test. It fails if
the installed report has a `FAIL` line, fewer than 90 passes, a missing check
name, or a missing required screenshot.

## Coverage ladder

| Step | Tool | What it covers | Limits |
|---|---|---|---|
| 1 | **Wine + Bottles + Proton** | Many older and common Windows desktop apps (for example Notepad++, Paint.NET, older Office tools), and many Steam games through Proton. Bottles gives each app its own setup, so one failure does not break others. | Kernel-level anti-cheat, apps that need Windows drivers, newest Microsoft 365 and Adobe features, some DRM and copy protection. Check WineHQ AppDB for apps and ProtonDB for games. |
| 2 | **Native Linux or web alternatives** | LibreOffice, Firefox, GIMP, Krita, and web versions of many services. | The files and habits may differ from Windows versions. |
| 3 | **A Windows virtual machine** | Almost any Windows program, because real Windows runs inside a window on Vanta. | Needs a Windows licence (not free), a lot of RAM and disk, and is slow for games. Not part of the zero-budget default. |
| 4 | **Blocked** | Valorant, Fortnite, and many other competitive online games with kernel-level anti-cheat. | Will not run. Do not try to bypass anti-cheat. |

## What Vanta includes (Phase 2)

- **Wine** (64-bit) and **Winetricks** from Debian's official repositories. This is what runs a single Windows program directly.
- **Bottles** (`com.usebottles.bottles`) from **Flathub**, its official source. A build hook installs it into the ISO. If the download fails during the build, the ISO still builds and the helper can install Bottles later.
- **Flatpak** from Debian, so Bottles and other Flathub apps can be installed and updated.
- **Vanta Apps** window: open the application menu and click **Vanta Apps**. It lists common Windows apps and installs the one you click, with a progress bar and a clear success or error message. No terminal is needed. See the screenshots above.
- **Vanta Windows Apps** helper: open the application menu and click **Vanta Windows Apps**. It can:
  - open Bottles (and install it from Flathub first if it is missing),
  - install Bottles from Flathub,
  - install a Windows app from an `.exe` file (file picker, then runs the installer in the Wine prefix),
  - open Wine Notepad as a quick test,
  - set up Wine with sensible defaults: a 64-bit Wine prefix in `~/.wine`, Windows 10 mode, and no debug spam,
  - explain what works and what does not.

In a terminal:

```sh
vanta-windows-apps bottles
vanta-windows-apps install
vanta-windows-apps notepad
vanta-windows-apps wine-setup
vanta-windows-apps install-app ~/Downloads/setup.exe /S
vanta-windows-apps run "/home/vanta/.wine/drive_c/Program Files/Notepad++/notepad++.exe" 'C:\vanta-test\npp-saved.txt'
```

`install-app` runs the installer in the Vanta Wine prefix and waits for the
Wine server to finish; `run` starts a Windows `.exe` with optional arguments.
Both accept a Linux path or a `C:\...` path.

**Sensible Wine defaults:** `vanta-windows-apps` sets `WINEDEBUG=-all`
(quiet) and writes `HKCU\Software\Wine\Version = win10` once (the same
registry value that `winetricks win10` writes), so apps see Windows 10. No
Mono or Gecko installer windows are needed for the two apps tested above.
Each Bottle from Bottles has its own prefix and settings.

**Steam (Proton):** not included. Install Steam from Steam's official site if you want Proton. Same anti-cheat limits apply.

**A real Windows virtual machine:** needs a Windows licence. Not included in the zero-budget default.

## Relaunch after close, logout and reboot

### What was broken

When Vanta Apps installed a Windows app, the Wine helper could leave stuck
Wine background processes behind (`services.exe`, `winedevice.exe`,
`plugplay.exe`, and a deadlocked Wine server). The next launch from the menu
then hung instead of opening the app.

In the before-fix VM run (released ISO, QEMU 4 GB RAM, 2 CPUs):

| Before the fix | Result |
|---|---|
| 7-Zip install through Vanta Apps | 505.1 s (an earlier live run: 177.0 s) |
| Notepad++ install through Vanta Apps | 235.0 s (an earlier live run: 90.0 s) |
| Menu launch of 7-Zip after install | Hung; helper timed out after 30 s, still no window after a manual `wineserver -k` (113.8 s) |
| Menu launch of Notepad++ after install | Hung before cleanup; opened in 17.0 s only after a manual `wineserver -k` |

### What changed

- `vanta-windows-apps` now stops stuck Wine processes after an install: it
  runs `wineserver -k`, kills only processes whose environment has this exact
  `WINEPREFIX`, and waits a bounded time for the Wine server. A failed or
  timed-out install is cleaned up the same way, so the next try works.
- First-time Wine prefix setup waits a bounded time and removes an incomplete
  prefix if setup fails. It no longer waits forever.
- `vanta-apps` creates a `vanta-wine-<app>.desktop` menu entry for catalog apps
  and also fixes a Wine-generated entry that uses the wrong executable command.
  Both entries start the app through `vanta-windows-apps run "<exe>"`.
- A new installed-system test (`tools/wine-relaunch-test.sh` and
  `vanta-wine-relaunch-test`, job `wine-relaunch-test`) installs 7-Zip and
  Notepad++ through Vanta Apps, launches each from its menu entry, closes it,
  launches again, logs out and back in, reboots the same disk, and launches
  each again. The test never runs `wineserver -k` or `pkill` between launches.

### After the fix (installed Vanta, UEFI 1920×1080, QEMU 4 GB RAM, 2 CPUs)

Run **51728379118** passed the relaunch job on 2026-12-25, together with both
boot tests and both install tests (Piece 21). The relaunch test installs all
five catalog Windows apps through the Vanta Apps window, launches each from its
menu entry, logs out and back in, reboots the same virtual disk, and launches
all five again. It never runs `wineserver -k` or `pkill` between launches.

| Step | 7-Zip | Notepad++ | Firefox | VLC | Steam |
|---|---|---|---|---|---|
| Install through Vanta Apps | 31.2 s (first app, includes Wine prefix creation) | 6.0 s | 21.0 s | 18.0 s | 6.0 s |
| Retry after a timed-out install (forced 9.3 s timeout) | 5.0 s | — | — | — | — |
| First launch from menu | 2.1 s | 3.1 s | 6.5 s | 2.1 s | 81.0 s (first Steam start) |
| Close, then second launch from menu | 2.1 s | 3.1 s | — | — | — |
| After logout and login | 2.2 s | 3.1 s | — | — | — |
| After reboot | 3.2 s | 3.1 s | 5.4 s | 3.2 s | 4.3 s |

Menu entries used: `/home/vanta/.local/share/applications/vanta-wine-{7zip,notepadpp,firefox,vlc,steam}.desktop`.
Every entry runs `vanta-windows-apps run "<full exe path>"`. No stuck Wine
processes remained after any install or before any reboot (`wine-relaunch-processes-after-install`
and `wine-relaunch-processes-after-reboot` were empty).

Closing behavior:

- 7-Zip and Notepad++ exited within 0 s after the window closed.
- Firefox exited 2 s after the window closed on first launch, and 0 s after
  the window closed after reboot.
- VLC and Steam close their window but keep a Wine process in the background
  after 25 s. The test records this as normal close-to-tray/background
  behavior, not a launch failure. The next clean launch in the test is after
  reboot.
- The real logout step still waits 50 s for automatic login, then restarts
  SDDM and logs in. It passed every time.

### What changed for the new apps

- `vanta-apps` waits up to 20 s after an installer returns for the app's
  executable to appear, and matches Windows executable names without regard
  to case (Steam writes `Steam.exe` while the catalog path says
  `steam.exe`). This makes it create `vanta-wine-firefox.desktop`,
  `vanta-wine-vlc.desktop` and `vanta-wine-steam.desktop`.
- Wine-generated shortcuts in `~/.local/share/applications` and
  `~/Desktop` that point at unquoted `.lnk` paths (for example
  `VLC media player.desktop` or `Steam.desktop`) are rewritten to use
  `vanta-windows-apps run "<exe>"`.
- The relaunch test prefers the Vanta-created menu entry, closes windows
  with Alt+F4 instead of destroying the X window, and checks first launch
  and after-reboot launch for Firefox, VLC and Steam as well as 7-Zip and
  Notepad++.

### Screenshots from the relaunch test

7-Zip installed, first launch, second launch, after logout, after reboot:

![Vanta Apps shows Done: 7-Zip is installed](winapp-relaunch-7zip-install.png)

![7-Zip File Manager opens from the menu after install](winapp-relaunch-7zip-first.png)

![7-Zip File Manager opens again after closing](winapp-relaunch-7zip-second.png)

![7-Zip File Manager opens after logout and login](winapp-relaunch-7zip-after-logout.png)

![7-Zip File Manager opens after reboot](winapp-relaunch-7zip-after-reboot.png)

Notepad++ installed, first launch, second launch, after logout, after reboot:

![Vanta Apps shows Done: Notepad++ is installed](winapp-relaunch-notepadpp-install.png)

![Notepad++ opens from the menu after install](winapp-relaunch-notepadpp-first.png)

![Notepad++ opens again after closing](winapp-relaunch-notepadpp-second.png)

![Notepad++ opens after logout and login](winapp-relaunch-notepadpp-after-logout.png)

![Notepad++ opens after reboot](winapp-relaunch-notepadpp-after-reboot.png)

Firefox installed, first launch, after reboot:

![Vanta Apps shows Done: Firefox is installed](winapp-relaunch-firefox-install.png)

![Firefox opens from the menu after install](winapp-relaunch-firefox-first.png)

![Firefox opens from the menu after reboot](winapp-relaunch-firefox-after-reboot.png)

VLC media player installed, first launch, after reboot:

![Vanta Apps shows Done: VLC media player is installed](winapp-relaunch-vlc-install.png)

![VLC opens from the menu after install](winapp-relaunch-vlc-first.png)

![VLC opens from the menu after reboot](winapp-relaunch-vlc-after-reboot.png)

Steam installed, first launch, after reboot:

![Vanta Apps shows Done: Steam is installed](winapp-relaunch-steam-install.png)

![Steam opens from the menu after install](winapp-relaunch-steam-first.png)

![Steam opens from the menu after reboot](winapp-relaunch-steam-after-reboot.png)

### Piece 22: every menu click, second launch after logout, and Steam timing

The `wine-relaunch-test` job passed in run **51769995019** on 2026-12-25
(UEFI 1920×1080, QEMU 4 GB RAM, 2 CPUs). All five apps open on the first menu
click, on a click while minimized, on a second launch after close, after logout
and after reboot. The test records 32 first-phase checks and 6 reboot checks
with 0 failures and saves screenshots and timings for each step.

What changed in `vanta-windows-apps run`:

- With no extra arguments, it scans only processes whose environment has this
  exact `WINEPREFIX`. Launcher helper subshells are excluded.
- If the app has a visible main window, it maps (for minimized windows),
  raises and focuses that window without blocking on focus.
- If there is no visible window but exactly one real app process and one main
  window, it maps and restores that window.
- If the app is only a background process, or has more than one process or
  window, it kills only that app's process tree in this prefix and starts a
  fresh copy. This prevents duplicate instances after VLC/Steam leave a
  process behind.
- Direct path conversion replaces the old `winepath` call for
  `$WINEPREFIX/drive_c` paths.

| Timings from run 51769995019 | 7-Zip | Notepad++ | Firefox | VLC | Steam |
|---|---|---|---|---|---|
| First launch from menu | 2.1 s | 3.1 s | 6.5 s | 3.2 s | 82.4 s (first Valve update) |
| Click while window minimized | 3.2 s | 2.1 s | 9.5 s | 4.3 s | 11.2 s |
| Second launch after close | 2.1 s | 3.1 s | 1.2 s | 3.1 s | 3.2 s |
| After logout and login | 2.1 s | 3.1 s | 2.2 s | 2.1 s | 3.2 s |
| After reboot | 3.1 s | 3.1 s | 2.2 s | 2.1 s | 3.3 s |

Second-click behavior, old plain Wine vs fixed menu click:

- **VLC:** close leaves 1 VLC background process alive (visible windows=0).
  Before the fix, a plain `wine` second click while that process was alive
  opened 1 visible window in 2.1 s but left 2 VLC processes running
  (`outcome=one_window; visible main windows=1; app processes=2`). After the
  fix, the menu click sees the background process, kills only that app's
  process tree and starts fresh: 1 visible window and 1 VLC process in 3.1 s.
  The fixed second click is checked for exactly 1 stable window and 1 process
  (`wine-relaunch-vlc-second-single`).
- **Steam:** in this VM, Steam closed all its `steam.exe` processes when the
  last main window closed (first launch exited 1 s after close; a warm
  restart also exited 0 s after close). A background-only Steam process could
  not be reproduced, so the Steam legacy probe ran with 0 background
  processes; that part of the original premise is **not proven** by this run.
  Before the fix, a plain `wine` launch with no background process opened
  1 window in 3.2 s and left 2 `steam.exe` processes. After the fix, the menu
  click opened 1 stable window with 1 `steam.exe` process in 3.2 s. Clicking
  the menu while the Steam window is minimized also brought back 1 visible
  window in 11.2 s. The test no longer treats a Steam process left behind by a
  splash-window change as a background app.
- **7-Zip, Notepad++ and Firefox:** each exits all its processes after the
  last window closes. Second launch and after-logout launch all passed; the
  open-click test restores minimized windows to 1 visible window.
- Close is now repeated in a loop (up to 3 windows) so a splash window that
  turns into the main window cannot leave a visible window open.

Steam first-launch timing, before and after:

- Before (Piece 21) Steam first launch took **81.0 s**.
- After (run 51769995019) it took **82.4 s**; earlier instrumented runs took
  75.4 s and 82.3 s. The spread is network/extraction variance, not a code
  speedup. The honest after number is no faster than before.
- `steam-first-logs.txt` shows the first `steam.exe` process appeared 1.3 s
  after the menu click. The visible window appeared 81.1 s after that process,
  82.4 s after the menu click. The Steam directory grew from 7,288 KiB to
  1,878,080 KiB.
- Steam's own `bootstrap_log.txt` takes the rest: first update of 336,229 KB
  (download about 4 s, extract 25 s, install 4 s), then a second update of
  256,733 KB (download 3 s, extract 24 s, install 13 s), then client startup
  about 4 s. About 80 of the 82 s is Valve updating its own client; the
  Vanta wrapper's own launch overhead is about 1.3 s. There is no avoidable
  wrapper wait left to cut; the test keeps the instrumentation and logs.

New screenshots:

![7-Zip after a menu click while minimized](winapp-relaunch-7zip-open-click.png)

![Notepad++ after a menu click while minimized](winapp-relaunch-notepadpp-open-click.png)

![Firefox after a menu click while minimized](winapp-relaunch-firefox-open-click.png)

![Firefox opens again on the second launch after close](winapp-relaunch-firefox-second.png)

![Firefox opens after logout and login](winapp-relaunch-firefox-after-logout.png)

![VLC after a menu click while minimized](winapp-relaunch-vlc-open-click.png)

![VLC old plain-wine second click while a background process was alive](winapp-relaunch-vlc-legacy-second.png)

![VLC fixed second click with one window and one process](winapp-relaunch-vlc-second.png)

![VLC opens after logout and login](winapp-relaunch-vlc-after-logout.png)

![Steam after a menu click while minimized](winapp-relaunch-steam-open-click.png)

![Steam old plain-wine second click](winapp-relaunch-steam-legacy-second.png)

![Steam fixed second click with one window and one process](winapp-relaunch-steam-second.png)

![Steam opens after logout and login](winapp-relaunch-steam-after-logout.png)

### What is still rough or not tested

- The after-fix timings come from the installed system; the before-fix timings
  come from the live ISO. Both used QEMU with 4 GB RAM and 2 CPUs, but they are
  not the same boot type.
- Steam did not keep a background-only process alive in run 51769995019, so
  the old vs fixed second click **with a background Steam process alive** is
  not proven here. Fixed second launch, minimized-window click, open click and
  after-logout launch did pass for Steam.
- VLC leaves 1 background process after its window closes; the fixed menu
  click kills that process tree and starts fresh. A clean VLC close still
  leaves the process alive for 25 s by design (normal VLC background
  behavior).
- Steam's first launch still takes about 75–82 s because Valve downloads and
  extracts two client updates on the first run. The Vanta wrapper overhead is
  about 1.3 s; the rest is Valve, so the time was measured and explained, not
  reduced.
- Steam's first-run download timing depends on Valve's CDN and VM CPU speed;
  the 81.0 s before and 82.4 s after are not a controlled microbenchmark.
- Open-click while minimized for Firefox and Steam took 9.5 s and 11.2 s
  because the app was restored/restarted; the other apps took 2–4 s. All
  returned 1 visible window.
- The logout step in the test still sometimes waits 50 s for autologin and
  then restarts SDDM. It logged back in and all apps launched afterwards.
- Only Wine apps installed by Vanta Apps were tested. Apps installed inside
  Bottles have their own bottle settings and were not part of this test.
- Run 52590523426 passed the `wine-relaunch-test` job on the second try:
  37 first-phase checks and 6 after-reboot checks, 0 failures. On the first
  try the Windows Firefox crashed in its first start: the "Firefox Crash
  Reporter" window opened and `firefox.exe` was still running 25 s after the
  window close, so `wine-relaunch-firefox-first-close` failed. The same test
  passed on run 52577755643. So this Wine crash is rare, but it is not fixed.
  The boot tests and the two install-system self-tests are separate jobs in
  the same workflow.

## Limits of the test

- Tested apps: Notepad++ 8.9.9.1, 7-Zip 23.01, Firefox (Windows installer), Google Chrome (official Linux package), VLC 3.0.24, Steam installer and 7zFM.exe through Choose your own .exe. Other Windows apps may fail; that is normal for Wine.
- The test runs under X11 in QEMU with virtual graphics and no GPU. Games, Steam game downloads, hardware acceleration, audio and video playback, USB dongles, DRM and installers that need a real Windows kernel were not tested.
- Chrome for Windows is not supported because it crashes in Wine. The Chrome button installs the official Linux package instead. The Windows Chrome path was tested in an earlier run and failed with a Wine Debugger crash, so it is disabled.
- The test starts installs by pressing the real buttons in the Vanta Apps window. The installers themselves run silently (`/S`); the test does not click through their graphical install wizards.
- The VantaTest bottle was created with Bottles' own `bottles-cli` inside the Bottles Flatpak, and 7-Zip was installed with `bottles-cli run`. The test does not click **Create bottle** or the install buttons in the Bottles GUI with the mouse. It does open the Bottles GUI and screenshot the window with the bottle present.
- The **Open Bottles** and **Close** buttons in the Vanta Apps window are not pressed by this automatic test. Bottles is started directly with `flatpak run` in the test.
- Another test point: the window list at 1024x768 may need a scroll to see the Office row. The list scrolls with the mouse wheel or the scrollbar.
