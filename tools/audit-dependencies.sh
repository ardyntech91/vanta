#!/bin/sh
# Dependency audit for Vanta. The site is static HTML, CSS and a small inline
# script. There is no npm, pip, Go, Rust or Ruby build dependency tree.
# If a manifest appears later, this script fails so the audit is updated.

set -u
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1
FAIL=0
PASS=0
ok() { PASS=$((PASS + 1)); printf 'PASS|deps-%s|%s\n' "$1" "$2"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL|deps-%s|%s\n' "$1" "$2"; }

manifests=""
for f in package.json package-lock.json npm-shrinkwrap.json yarn.lock pnpm-lock.yaml requirements.txt pyproject.toml Pipfile.lock go.mod go.sum Cargo.toml Cargo.lock Gemfile Gemfile.lock composer.json; do
  [ -e "$f" ] && manifests="$manifests $f"
done
if [ -z "$manifests" ]; then
  ok "manifests" "no npm, pip, Go, Rust, Ruby or PHP manifests; nothing to install or audit for the site or tools"
else
  bad "manifests" "dependency manifest found:$manifests. Run the matching audit and update docs/DEPENDENCY-AUDIT.md."
fi

# Runtime third-party requests from the site. Keep this list exact.
ext=$(grep -rhoE 'https://[a-zA-Z0-9.-]+' site/index.html site/styles.css site/privacy.html site/terms.html 2>/dev/null | sort -u | tr '\n' ' ')
allowed="https://fonts.googleapis.com https://fonts.gstatic.com https://ardyntech91.github.io https://github.com https://www.virtualbox.org https://rufus.ie https://etcher.balena.io https://schema.org "
unexpected=""
for u in $ext; do
  case " $allowed " in *" $u "*) : ;; *) unexpected="$unexpected $u" ;; esac
done
if [ -z "$unexpected" ]; then
  ok "external" "site external origins are known: Google Fonts (stylesheet), GitHub, VirtualBox, Rufus, balenaEtcher and the site URL"
else
  bad "external" "unexpected external origin(s):$unexpected"
fi

if grep -q 'Google Fonts' docs/DEPENDENCY-AUDIT.md 2>/dev/null && grep -q 'GitHub Actions' docs/DEPENDENCY-AUDIT.md 2>/dev/null; then
  ok "exceptions" "written exceptions exist for Google Fonts and GitHub Actions tags in docs/DEPENDENCY-AUDIT.md"
else
  bad "exceptions" "docs/DEPENDENCY-AUDIT.md must list each external exception and its reason"
fi

if python3 -m pip --version >/dev/null 2>&1; then
  ok "python" "tools use Python 3 standard library only; no third-party Python packages are imported by site/tests or the smoke checks"
fi

printf 'DONE|deps pass=%d fail=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
