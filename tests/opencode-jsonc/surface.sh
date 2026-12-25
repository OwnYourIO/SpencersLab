#!/usr/bin/env bash
# AD-478 C10 opencode.jsonc {env:} interpolation contract.
# Pins chunks/C10.md "## Tests" + AC1-AC3: every live URL is {env:VAR},
# every SPENCERSLAB_* var used in the file is documented in the top
# required-vars comment block (and vice versa), no https:// host literal
# remains outside comment lines (except the $schema line), the comment
# block states the supplier and the unset contract matching the probe,
# and a fixture proves the file still parses as JSONC with vars set and
# with vars unset (structure unchanged; only values change).
#
# Red posture: DESIGNED RED until C10 dev converts the hosts. The
# interpolation probe itself is a dev duty recorded in the chunk RESULT;
# this suite pins that the file's comment block records its outcome.
#
# Usage: bash tests/opencode-jsonc/surface.sh            # t1..t4
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

F=".opencode/opencode.jsonc"
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/opencode-jsonc-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected t1..t4)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: two-way SPENCERSLAB_* var census (file <-> required-vars block) -----
if want t1; then
  python3 - "$F" <<'PY' || fail "t1[C10 AC3]: {env:SPENCERSLAB_*} vars and the required-vars comment block do not match two ways"
import re, sys
lines = open(sys.argv[1]).read().splitlines()
# The required-vars block is the leading run of // comment lines (the
# file's header). Dev adds the block at the top of the file.
header = []
for line in lines:
    if line.strip().startswith("//"):
        header.append(line)
    elif header:
        break
header_text = "\n".join(header)
if not re.search(r"SPENCERSLAB_", header_text):
    print("top comment block names no SPENCERSLAB_* required var — the block is missing"); sys.exit(1)
declared = set(re.findall(r"SPENCERSLAB_[A-Z][A-Z0-9_]*", header_text))
used = set(re.findall(r"\{env:(SPENCERSLAB_[A-Z][A-Z0-9_]*)\}", "\n".join(lines)))
if used != declared:
    print(f"used={sorted(used)} declared={sorted(declared)}"); sys.exit(1)
if not used:
    print("no {env:SPENCERSLAB_*} interpolation found — hosts were not converted"); sys.exit(1)
PY
  ok "t1[C10 AC3]: every SPENCERSLAB_* var in the file is declared in the required-vars block and vice versa"
fi

# --- t2: no https:// host literal outside comment lines -------------------------
if want t2; then
  python3 - "$F" <<'PY' || fail "t2[C10 AC1]: a live (non-comment) https:// host literal remains — every URL must be {env:VAR} (the $schema line is the only exception)"
import re, sys
bad = []
for n, line in enumerate(open(sys.argv[1]).read().splitlines(), 1):
    if line.strip().startswith("//"):
        continue  # required-vars comment block legitimately lists today's values
    if "https://" in line and '"$schema"' not in line:
        bad.append(f"{n}: {line.strip()[:100]}")
if bad:
    print("\n".join(bad)); sys.exit(1)
PY
  grep -q '{env:SPENCERSLAB_' "$F" \
    || fail "t2[C10 AC1]: no {env:SPENCERSLAB_*} interpolation present"
  ok "t2[C10 AC1]: no live https:// host literal outside the comment block; URLs interpolate"
fi

# --- t3: supplier + unset contract recorded in the header -----------------------
if want t3; then
  python3 - "$F" <<'PY' || fail "t3[C10 AC2]: the header does not state the supplier (workspace env) and the unset contract matching the probe — conversion on an assumed form is the failure this chunk exists to prevent"
import sys
text = open(sys.argv[1]).read()
header = "\n".join(l for l in text.splitlines()[:60] if l.strip().startswith("//"))
low = header.lower()
for needle in ("unset", "workspace", "unreachable"):
    if needle not in low:
        print(f"header omits '{needle}'"); sys.exit(1)
if "gpu_ai_api_key" not in low and "gpu_ai" not in low:
    print("header does not name the GPU_AI_API_KEY export precedent as the supplier shape"); sys.exit(1)
PY
  ok "t3[C10 AC2]: header records the workspace-env supplier and the unset contract"
fi

# --- t4: fixture — JSONC parses with vars set and with vars unset ---------------
if want t4; then
  python3 - "$F" "$TMP/fixture-set.json" "$TMP/fixture-unset.json" <<'PY' || fail "t4[C10]: the {env:} fixture does not parse in both the set and the unset shape — the unset contract must leave a valid config with empty values"
import json, re, sys
# Strip // comments (JSONC -> JSON) by dropping comment lines.
body = "\n".join(l for l in open(sys.argv[1]).read().splitlines() if not l.strip().startswith("//"))
# Vars set: substituted values keep the shape.
body_set = re.sub(r"\{env:[A-Z0-9_]+\}", "https://example.invalid", body)
json.loads(body_set)
open(sys.argv[2], "w").write(body_set)
# Unset shape: substitution with empty string — structure must survive.
body_unset = re.sub(r"\{env:[A-Z0-9_]+\}", "", body)
json.loads(body_unset)
open(sys.argv[3], "w").write(body_unset)
PY
  ok "t4[C10]: {env:} fixture parses with vars set and with vars unset (empty values, structure intact)"
fi

printf 'PASS: opencode-jsonc checks (%d ok)\n' "$checks"