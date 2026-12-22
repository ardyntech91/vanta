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

## What Vanta includes

The ISO installs `wine`, `wine64` and `winetricks` from Debian's official repositories. Flatpak is included so **Bottles** can be installed from Flathub, its official source. Steam (for Proton) also comes from Steam's official site.

A "Windows Apps" helper (`vanta-windows-apps`) gives a first-run guide to install Bottles and start it.
