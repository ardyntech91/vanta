# Dependency audit

Date: 1 January 2027. Scope: the Vanta repository, the static site in `site/`, the host scripts in `tools/` and the GitHub Actions workflows.

## Result

**Clean.** There are no npm, pip, Go, Rust, Ruby or PHP dependency manifests in the repository. There is nothing to install to build or test the site. `tools/audit-dependencies.sh` checks this on every push.

| Area | Audit result | Notes |
|---|---|---|
| Site JavaScript | No packages | One small inline script in `site/index.html`; no `package.json`, no bundler, no npm audit target |
| Site build | None | Static HTML, CSS and SVG; served as files |
| Host test scripts | Clean | POSIX shell, Python 3 standard library and QEMU packages from Ubuntu repositories on the CI runner |
| Python tests | Standard library only | `site/tests/site_test.py` and `site/tests/check-live-links.py` use no third-party imports |
| Desktop ISO | Debian 13 official packages | Listed in `vanta/config/package-lists/vanta.list.chroot`; patched by Debian security updates at build time |

## Written exceptions

| Exception | Reason | Follow-up |
|---|---|---|
| Google Fonts (`fonts.googleapis.com`, `fonts.gstatic.com`) | The site uses Archivo, Archivo Black and Barlow Condensed from Google Fonts. This is a runtime browser request, not a build dependency. The privacy policy discloses it. | Self-host the WOFF2 files in `site/assets/fonts/` when a design pass allows, then remove the Google origins from `site/_headers` and `tools/audit-dependencies.sh`. |
| GitHub Actions pinned by major tag (`actions/checkout@v4`, `actions/upload-artifact@v4`, `actions/download-artifact@v4`) | Standard GitHub actions; tags get patch updates. | Pin each action to a full commit SHA before a public launch if the project wants strict supply-chain pinning. |
| GitHub release download links, VirtualBox, Rufus and balenaEtcher links | Normal external destinations for downloads and USB install guides. | The uptime workflow checks the release assets and the site download links; external sites are out of project control. |

## How to re-run

```sh
sh tools/audit-dependencies.sh
```

If a manifest is added later, the script fails until the matching audit command is added to this file and CI.
