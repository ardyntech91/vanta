#!/bin/sh
# Check the repository for secrets and review workflow permissions.
# Runs in CI on every push. No network access and no third-party tools.

set -u
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1

python3 - <<'PY'
from __future__ import annotations
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path.cwd()
fails = 0
passes = 0
SKIP = {"tools/check-secrets.sh"}

def ok(name, detail):
    global passes
    passes += 1
    print(f"PASS|secrets-{name}|{detail}")

def bad(name, detail):
    global fails
    fails += 1
    print(f"FAIL|secrets-{name}|{detail}")

try:
    files = subprocess.check_output(["git", "ls-files"], text=True).splitlines()
except Exception:
    files = [str(p.relative_to(ROOT)) for p in ROOT.rglob("*") if p.is_file() and ".git" not in p.parts]

patterns = {
    "github-classic-token": re.compile(r"ghp_[A-Za-z0-9]{36}"),
    "github-fine-pat": re.compile(r"github_pat_[A-Za-z0-9_]{20,}"),
    "aws-access-key": re.compile(r"AKIA[0-9A-Z]{16}"),
    "slack-token": re.compile(r"xox[baprs]-[A-Za-z0-9-]{10,}"),
    "private-key": re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    "assigned-secret": re.compile(r"(?i)\b(?:api[_-]?key|client[_-]?secret|access[_-]?token|password)\b\s*[:=]\s*['\"][A-Za-z0-9_\-]{16,}['\"]"),
}
findings = []
for rel in files:
    if rel in SKIP:
        continue
    p = ROOT / rel
    if not p.is_file() or p.stat().st_size > 2_000_000:
        continue
    try:
        text = p.read_text(encoding="utf-8", errors="ignore")
    except Exception:
        continue
    for name, rx in patterns.items():
        m = rx.search(text)
        if m:
            findings.append(f"{rel}:{name}")
if findings:
    bad("scan", "possible secret: " + ", ".join(findings[:10]))
else:
    ok("scan", "no hardcoded tokens, private keys or assigned passwords found in tracked files")

# Workflow review: no hardcoded tokens, explicit permissions, no write-all or pull_request_target.
wf_dir = ROOT / ".github" / "workflows"
wf_files = sorted(wf_dir.glob("*.yml")) + sorted(wf_dir.glob("*.yaml"))
wf_bad = []
wf_info = []
for wf in wf_files:
    text = wf.read_text(encoding="utf-8")
    rel = wf.name
    if "write-all" in text:
        wf_bad.append(f"{rel}:write-all")
    if "pull_request_target" in text:
        wf_bad.append(f"{rel}:pull_request_target")
    if not re.search(r"^permissions:\s*$", text, re.M):
        wf_bad.append(f"{rel}:no-top-permissions")
    refs = set(re.findall(r"(?<![A-Za-z0-9_-])secrets\.([A-Za-z0-9_]+)", text))
    extra = refs - {"GITHUB_TOKEN"}
    if extra:
        wf_bad.append(f"{rel}:extra-secrets={sorted(extra)}")
    # Hardcoded token-looking values in workflow env or run lines.
    for rx in patterns.values():
        if rx.search(text):
            wf_bad.append(f"{rel}:token-pattern")
            break
    writes = sorted(set(re.findall(r"^\s+([a-z-]+):\s*write\b", text, re.M)))
    if writes:
        wf_info.append(f"{rel}(write:{','.join(writes)})")
if wf_bad:
    bad("workflows", ", ".join(wf_bad))
else:
    ok("workflows", f"all {len(wf_files)} workflows use explicit top-level permissions, GITHUB_TOKEN only, no pull_request_target and no write-all; write scopes: {', '.join(wf_info) or 'none'}")

print(f"DONE|secrets pass={passes} fail={fails}")
sys.exit(0 if fails == 0 else 1)
PY
