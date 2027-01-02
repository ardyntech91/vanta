# Needs Tarik

These items still need Tarik, his accounts or his physical laptop. All other release work is done in the repository.

## Done in the repository

- **Release and download:** the `Vanta 1.0` release (tag `v1.0`) is the latest release. It holds the tested ISO in three parts, both SHA-256 files and `Join-Vanta-ISO.bat`. The `release` job in `build-iso.yml` creates or updates the release, writes the checksum and run data into its notes, uploads the six files and marks it latest. The old `v1.0-test` pre-release stays unchanged.
- **Site:** https://ardyntech91.github.io/vanta/ has download buttons for every Vanta 1.0 asset, the SHA-256 values, ISO contents, USB install steps (Rufus, balenaEtcher, dd, UEFI and Legacy boot, install, reboot, log in with your password) and the known limits. `.github/workflows/pages.yml` deploys it and runs `site/tests/site_test.py` first.
- **Site uptime:** `.github/workflows/uptime.yml` checks the six Vanta 1.0 assets, checks that `v1.0` is the latest release, reads the first byte of each download link, and checks the live site (home page, download links, robots, sitemap, privacy, terms, OG image).
- **Saved looks in the Control Centre:** the **My Looks** page saves the current look under a name in `~/.config/vanta/looks.conf`, applies a saved look in one click, and removes one from the list without changing the desktop. The same looks work from the command line (`vanta-look looks`, `save-look`, `apply-look`, `remove-look`). `vanta-control-centre-test` checks the save, apply and remove clicks and `tools/install-test.sh` gates them.
- **Self-hosted fonts:** the site uses its own font files in `site/assets/fonts/` and makes no Google Fonts request.
- **Rollback:** a bad build is replaced by a new tested build of `v1.0`; a previous build can be restored from its workflow artifacts (14 days) with `tools/release-recovery.sh --restore-run <run-id>`. See [RELEASE-RECOVERY.md](RELEASE-RECOVERY.md).

## Needs a decision or admin access from Tarik

1. **GitHub security settings.** Turn on secret scanning and push protection in repository Settings → Code security (needs admin). Dependabot alerts are also useful for future dependencies.
2. **GitHub Pages caching headers.** GitHub Pages ignores `site/_headers`. The caching rules and Content Security Policy in that file apply only on a host that reads it, such as Netlify or Cloudflare Pages. Moving to such a host needs Tarik's decision.
3. **Backup outside GitHub.** Save the Vanta 1.0 ISO parts and checksums to a second place (local drive or object store) so a GitHub outage or a deleted release cannot lose them.
4. **Custom domain and email (optional).** A custom domain needs DNS access. The privacy policy contact is currently the public GitHub issue tracker.

## Needs the real laptop (cannot be done in QEMU)

5. **Real-hardware USB test of Vanta 1.0.** Boot the USB stick in UEFI mode and in Legacy/BIOS mode and use [HARDWARE-TEST.md](HARDWARE-TEST.md) as the checklist:
    - Boot screens: look at the Vanta GRUB menu and the Plymouth splash. Check that no text box or black screen shows between the GRUB menu and the splash.
    - Live desktop (automatic login): the taskbar shows **five** pinned apps (Firefox, Files, Terminal, Vanta Update, Vanta Control Centre), not one white page icon. The application menu and logout dialog show **Vanta User** and the Vanta **V** face, not the Debian swirl. Welcome, Control Centre, Vanta Look and Vanta Apps show the Vanta **V** in the title bar. The startup splash is the Vanta one.
    - Install to the disk, reboot and log in **with the password** on the Vanta login screen (no automatic login). The startup splash must be the Vanta splash, not "Plasma made by KDE". Vanta Welcome opens once on the very first login. On the next login no window opens by itself: Vanta starts with an empty session. `loginctl show-session $(loginctl | awk '/vanta/{print $1; exit}') -p Type` must print `Type=x11`.
    - Open Vanta Control Centre, pick a theme, reboot, log in again: the theme must still be there. If you turn on System Settings → Session → Desktop Session → "On last logout" and reboot with Vanta Control Centre and Vanta Welcome open, each window must come back once, and the Control Centre must come back as the Control Centre. (`vanta-selftest` only runs with the QEMU test host share, so it exits at once on a real PC.)
    - Windows apps: open 7-Zip and Notepad++ from the menu. The new window must come to the front by itself. When Windows Firefox starts, watch for a "Firefox Crash Reporter" window: it showed up once in QEMU, and a second run passed. If you see it, write down what you did and send the report.
    - Firefox: open it, close it, open it again. No "Open previous windows and tabs?" infobar must show. Check video and sound on real hardware (the QEMU VM has no real GPU or speakers).
    - Hardware in [HARDWARE-TEST.md](HARDWARE-TEST.md): Wi-Fi, Bluetooth, battery, brightness keys and slider, media keys on a real keyboard, suspend/resume (and Night Light after resume), audio jack and speakers, Night Light on the real screen and boot time.
6. **Vanta Update on a real installed disk.** The QEMU test runs the real `apt-get update` and a simulated upgrade check. A full upgrade install and a reboot on a real machine should be tried once by Tarik.
7. **Firefox launch time on real hardware.** In QEMU, the warm profile, policy and launcher cut Firefox warm start by 19.7% and cold start by 6.8% on BIOS, but the UEFI run was slower. Measure one cold and one warm Firefox start with a stopwatch on a real PC and record the result. Decide whether the warm profile and policy should stay if real timing shows no gain.
