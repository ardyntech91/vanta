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

## Vanta Apps window (no terminal needed)

The installed system has a **Vanta Apps** window. Open the application menu and
click **Vanta Apps**.

The window lists common Windows programs:

- Firefox and Google Chrome installers (browsers)
- 7-Zip
- Notepad++
- VLC media player
- Steam
- Microsoft Office / Word: a helper note explains that Vanta does not download
  Office from unknown sites. Use an official Microsoft installer, or a native
  app such as LibreOffice.

For each app, click **Install**. The window downloads the installer and runs it
in the Vanta Wine folder (`~/.wine`) with the existing `vanta-windows-apps`
helper. It shows a progress bar and a clear success or error message. If the
download fails, for example with no internet, it says plainly that the
download failed and the app was not installed.

The window also has **Open Bottles**, **Choose your own .exe...** and **Close**
buttons.

![Vanta Apps window](vanta-apps.png)

![Vanta Apps after it installed 7-Zip](vanta-apps-install.png)

In the live test, **Vanta Apps** is opened from its menu entry. The test checks
the list, runs a scripted install of 7-Zip through the same window code, saves
the result screenshot above, then opens the installed 7-Zip File Manager on
the desktop:

![7-Zip File Manager opened after the Vanta Apps install](vanta-apps-7zip.png)

The same test starts **Bottles** itself (not only the `vanta-windows-apps`
helper) and takes a screenshot of its window:

![Bottles window on the Vanta desktop](bottles.png)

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

## Limits of the test

- Only two apps were tested: Notepad++ 8.9.9.1 and 7-Zip 23.01. Other
  Windows apps may fail; that is normal for Wine.
- The test runs under X11 in QEMU with virtual graphics and no GPU. Games,
  hardware acceleration, USB dongles, DRM and installers that need a real
  Windows kernel were not tested.
- Bottles was started in the VM and its window was seen in the screenshot.
  Installing an app inside a Bottle, and creating a new Bottle, were not
  tested.
- The Vanta Apps buttons for Firefox, Chrome, VLC, Steam and Office were not
  tested by the automatic test. Only the 7-Zip install was run through the
  window. The Office row is a note, not a download.
- The **Choose your own .exe...** file picker was not tested by the automatic
  test. The **Open Bottles** button uses the same helper path that starts
  Bottles in the test.
- The offline error message was not triggered in the automatic test (the test
  VM has internet). The download code catches network errors and shows a plain
  failure message in the window.
- Another test point: the window list at 1024x768 may need a scroll to see the
  Office row. The list scrolls with the mouse wheel or the scrollbar.
