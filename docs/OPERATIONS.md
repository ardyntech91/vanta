# Vanta operations and hardening

This guide covers the production checklist for the Vanta project and site. It records what is in place, how to check it and what still needs Tarik.

## 1. Secrets and CI first

- **No secrets in the repo.** `tools/check-secrets.sh` scans every tracked file for GitHub tokens, AWS keys, Slack tokens, private keys and assigned passwords. It also reviews every workflow: explicit top-level `permissions:`, only `secrets.GITHUB_TOKEN`, no `pull_request_target` and no `write-all`.
- **No secret has leaked.** The scan on `main` finds nothing. There is no token to rotate. If a secret is ever pasted into a file, remove it, rotate it at the provider, and add a note here.
- **Least privilege.** `build-iso.yml` gives `contents: read` and `actions: read` at top level. Only the `release` job adds `contents: write`. The manual helper workflows `demo-video.yml` and `save-winapp-screenshots.yml` keep `contents: write` because they commit media on request; they are `workflow_dispatch` only. `ci.yml` has `contents: read`. `alert-on-failure.yml` has `contents: read`, `actions: read` and `issues: write` in one job. `uptime.yml` has `contents: read`. `pages.yml` has `contents: read`, `pages: write` and `id-token: write`.
- **Checkout hardening.** Jobs that only read code use `persist-credentials: false` where they checkout. Jobs that push keep the token only for that job.
- **Needs Tarik:** confirm whether GitHub secret scanning and push protection should be enabled on the repository (Settings → Code security). Those settings need a repository admin login.

## 2. CI/CD and tests

- **Every push and pull request** runs `.github/workflows/ci.yml`: secrets and workflow review, dependency audit, host smoke test, site tests, and the release drill.
- **OS changes** (`vanta/**`, `tools/**`, `build-iso.sh`, `build-iso.yml`) also run `Build Vanta live ISO`: build, BIOS and UEFI live boots, BIOS and UEFI installs, Wine relaunch test and, when asked by hand, release upload.
- **Smoke tests** live in `tools/smoke-test.sh`. They check syntax of every shell and Python script and the desktop test contract.
- **Desktop regression test** lives in `vanta-desktop-regression-test`. It runs in the installed QEMU VM after the Control Centre test and checks app launch, accent scheme, wallpaper and Control Centre pickers. `tools/install-test.sh` gates all four checks.
- **Alerting for CI failures.** `.github/workflows/alert-on-failure.yml` runs when `CI`, `Build Vanta live ISO` or `Site uptime` finishes with failure. It opens or comments on a GitHub issue with the label `ci-alert`. No paid service is needed; GitHub sends the usual issue notifications.
- **Uptime monitoring.** `.github/workflows/uptime.yml` runs every 6 hours and by hand. It checks the six `v1.0-test` release assets and reads the first byte of each download link. If the repository variable `VANTA_SITE_URL` is set, it also checks the home page, `robots.txt`, `sitemap.xml`, privacy, terms and the OG image. A failure fails the workflow, which then raises a `ci-alert` issue.
- **Current state:** the site is live at https://ardyntech91.github.io/vanta/ and the repository variable `VANTA_SITE_URL` is set. The manual `Site uptime` run 52337139899 checked the live pages and release assets and passed.
- **Needs Tarik:** confirm the alert issue label exists or let the workflow create it (it creates it if missing).

## 3. Site reliability and checks

The site is static HTML, CSS and one small inline script. It has no server code.

- **SEO and AEO:** `site/robots.txt`, `site/sitemap.xml`, canonical link, meta description, Open Graph and Twitter card tags, and JSON-LD `WebSite` + `SoftwareApplication` structured data on `site/index.html`.
- **States:** real `site/404.html` and `site/500.html` pages; loading state for the look preview images (`.look-state`, `aria-busy`); empty/error state (`Preview unavailable`) if preview images fail; `noscript` fallback so content shows without JavaScript.
- **Slow networks and phone width:** lazy-loaded preset images, `decoding="async"`, width/height on images, and responsive breakpoints at 1000, 940, 720, 640 and 480 px. Check locally with a throttled browser profile at 390 px wide; `site/tests/site_test.py` checks the CSS and HTML contract on every push.
- **Auth, forms and rate limits:** the site has no accounts, no API, no endpoints, no forms and no password fields. There is nothing to authenticate or rate-limit. `site_test.py` fails if a form or password field appears. If a form or API is added later, it must have auth, rate limiting and abuse controls before release.
- **Spend and billing caps:** Vanta uses free GitHub services only: GitHub Actions on public repositories, GitHub Releases, GitHub Issues and GitHub Pages. The site is live at https://ardyntech91.github.io/vanta/. The deploy runs in `.github/workflows/pages.yml`, which publishes `site/` on each push to `main` that changes `site/`. There is no paid plan, card on file or usage-based service in the project. Keep the release under GitHub's 2 GiB per-asset limit (the workflow enforces this). If a paid host, domain or monitoring service is added, set a hard spend cap in that account before launch.
- **Accessibility:** skip link, one `h1`, semantic headings, alt text and empty alt for decorative images, button `type="button"`, `aria-pressed` and `aria-busy` states, `:focus-visible` outline, `prefers-reduced-motion` support, screen-reader text for new-tab links and stronger muted text contrast. Manual checks with keyboard and a screen reader are still useful before launch.
- **Privacy and terms:** `site/privacy.html` and `site/terms.html`, linked from the home page and footer of every page. No cookies, no analytics and no tracking scripts, so no cookie banner is needed. Privacy policy discloses that the fonts are stored on this site and that no font request goes to Google.
- **OG image and favicon:** `site/assets/og-image.png` (1200x630, about 18 KB), `site/favicon.ico`, `site/assets/favicon-32x32.png` and `site/assets/apple-touch-icon.png`. Site wallpapers and logos are small SVGs; raster images are under 250 KB each.
- **Caching headers:** `site/_headers` sets no-cache for HTML, one-hour cache for CSS, one-day cache for assets, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, `Permissions-Policy` and a Content Security Policy. Hosts that support `_headers` (Netlify, Cloudflare Pages) read it. GitHub Pages ignores it, so on GitHub Pages caching comes from the browser and CDN defaults.

## 4. Dependency audit

See [DEPENDENCY-AUDIT.md](DEPENDENCY-AUDIT.md). Short result: no npm, pip, Go, Rust, Ruby or PHP manifests; site has no JS packages; every exception has a written reason. `tools/audit-dependencies.sh` runs in CI.

## 5. Backup and rollback

See [RELEASE-RECOVERY.md](RELEASE-RECOVERY.md). The release parts stay on the release page and as workflow artifacts for 14 days. `tools/release-recovery.sh` can check links, restore from a run, and run a local restore/rollback drill. The drill passed locally on 26 December 2026.

## 6. Needs Tarik

See [NEEDS-TARIK.md](NEEDS-TARIK.md).
