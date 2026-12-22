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
- **Vanta Windows Apps** helper: open the application menu and click **Vanta Windows Apps**. It can:
  - open Bottles (and install it from Flathub first if it is missing),
  - install Bottles from Flathub,
  - open Wine Notepad as a quick test,
  - set up Wine with sensible defaults: a 64-bit Wine prefix in `~/.wine`, Windows 10 mode, and no debug spam,
  - explain what works and what does not.

In a terminal:

```sh
vanta-windows-apps bottles
vanta-windows-apps install
vanta-windows-apps notepad
vanta-windows-apps wine-setup
```

**Sensible Wine defaults:** `vanta-windows-apps` sets `WINEDEBUG=-all` (quiet) and runs `winetricks -q win10` once, so apps see Windows 10. Each Bottle from Bottles has its own prefix and settings.

**Steam (Proton):** not included. Install Steam from Steam's official site if you want Proton. Same anti-cheat limits apply.

**A real Windows virtual machine:** needs a Windows licence. Not included in the zero-budget default.
