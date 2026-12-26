# Needs Tarik

Items from the Piece 25 production checklist that need a domain, a login, a paid service or a decision from Tarik.

1. **Site URL and hosting.** The site in `site/` is not published. It has no GitHub Pages site and no domain. Pick a host (GitHub Pages, Cloudflare Pages or Netlify), publish `site/`, and confirm the final URL. The SEO files currently use `https://ardyntech91.github.io/vanta/` as the site URL. Update `site/index.html` canonical/OG/JSON-LD, `site/sitemap.xml`, `site/robots.txt`, `site/privacy.html`, `site/terms.html`, `site/404.html`, `site/500.html` and `tools/audit-dependencies.sh` if the URL changes. Then set the repository variable `VANTA_SITE_URL` so the uptime workflow checks the site.
2. **Site publish action.** If the site is published, decide whether a workflow should deploy it or whether Tarik uploads `site/` by hand. A deploy workflow needs the host credentials as repository secrets.
3. **GitHub security settings.** Turn on secret scanning and push protection in repository Settings → Code security (needs admin). Dependabot alerts are also useful for future dependencies.
4. **GitHub Pages caching headers.** GitHub Pages ignores `site/_headers`. If caching headers and the Content Security Policy must be enforced, choose a host that reads `_headers`, or set the headers at the proxy.
5. **Backup outside GitHub.** Save the current ISO parts and checksums to a second place (local drive or object store) so a GitHub outage or deleted release cannot lose them.
6. **Rollback policy.** Confirm that overwriting the `v1.0-test` release assets is acceptable for a rollback, or decide to publish a new tag instead.
7. **Custom domain and email (optional).** A custom domain needs DNS access; the privacy policy contact is currently the public GitHub issue tracker.
8. **Self-hosted fonts (optional).** The site loads Google Fonts today. If privacy or network independence matters more, approve self-hosting the WOFF2 files in `site/assets/fonts/`.
9. **Real-hardware testing.** VirtualBox on Windows, a real PC, USB boot and real sound hardware still need physical testing by Tarik.
10. **Real hardware for the everyday tools.** QEMU now proves clipboard history, the Screenshot Region picker, the Night Light Schedule window and live KWin night mode, plus the Wi-Fi/Bluetooth packages, panels and NetworkManager/UPower services. The QEMU VM still has no Wi-Fi card, no Bluetooth adapter, no battery, no backlight and no physical media keys. Real Wi-Fi/Bluetooth pairing, the battery percentage, brightness keys/slider, media keys on a real keyboard and Night Light on a real screen need Tarik's hardware test.
11. **Vanta Update on a real installed disk.** The QEMU test runs the real `apt-get update` and a simulated upgrade check. A full upgrade install and a reboot on a real machine should be tried once by Tarik before a public release.
