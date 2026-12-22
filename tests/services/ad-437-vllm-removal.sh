#!/usr/bin/env bash
# AD-437 C03 — vllm removal surface (chunks/C03.md Tests + AC1-AC4).
#
# Grades the vllm shell's death: chart dir + container dir gone (Q8 ruling),
# zero vllm hits in the three consumer surfaces, the retired workflow gone
# while its radiance sibling stays, the two disable-contract tests gone with
# the chart, and the opencode catalog still parses after the commented-trio
# removal (the dangling-comma class the separator comment existed for).
#
# DESIGNED-RED until C03 dev lands — every absence arm asserts the POST-card
# shape. Run from the repo root:
#   bash tests/services/ad-437-vllm-removal.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

# AC1: both directories are gone (git-tracked absence — the dirs may not even
# exist on disk anymore).
for d in charts/vllm containers/vllm-radiance-mxfp4; do
  [ -e "$d" ] && fail "AC1: $d still exists — the vllm shell is not removed"
  git ls-files --error-unmatch "$d" >/dev/null 2>&1 && fail "AC1: $d still has tracked files"
done
ok "AC1: charts/vllm and containers/vllm-radiance-mxfp4 are gone (dir + tracked files)"

# AC2: zero vllm hits in the three consumer surfaces. The tags ledger under
# containers/ is immutable history (Q8: no surgery) and is NOT in this scan.
hits=$(grep -rn "vllm" services/gpu-ai/prod/values.yaml .opencode/opencode.jsonc charts/radiance/values.yaml 2>/dev/null || true)
[ -n "$hits" ] && fail "AC2: vllm hits remain in consumer surfaces: $hits"
ok "AC2: zero vllm hits in gpu-ai values + opencode.jsonc + radiance values"

# AC3: the retired vllm workflow is gone; the radiance sibling stays.
[ -e .github_old/workflows/vllm-render-tests.yaml ] && fail "AC3: vllm-render-tests.yaml still exists"
[ -f .github_old/workflows/radiance-render-tests.yaml ] || fail "AC3: radiance-render-tests.yaml vanished — radiance SURVIVES, its workflow stays"
ok "AC3: vllm-render-tests.yaml gone, radiance-render-tests.yaml intact"

# AC4: the two disable-contract tests die with the chart.
for t in charts/llama-swap/tests/test_vllm_disable_contract.py charts/llama-swap/tests/test_vllm_peer.py; do
  [ -e "$t" ] && fail "AC4: $t still exists — the disable contract dies with the chart"
done
ok "AC4: test_vllm_disable_contract.py + test_vllm_peer.py removed"

# AC4: the catalog still parses comment-stripped after the trio removal —
# the separator-comma comment existed only for the deleted rows, and a
# dangling comma is the fail class this arm grades.
python3 - <<'PY' || fail "AC4: .opencode/opencode.jsonc does not parse comment-stripped (dangling comma?)"
import json, sys
text = open(".opencode/opencode.jsonc").read()
out, i, n = [], 0, len(text)
while i < n:
    c = text[i]
    if c == '"':
        out.append(c); i += 1
        while i < n:
            out.append(text[i])
            if text[i] == "\\":
                out.append(text[i + 1]); i += 2; continue
            if text[i] == '"':
                i += 1; break
            i += 1
        continue
    if c == "/" and i + 1 < n and text[i + 1] == "/":
        while i < n and text[i] != "\n":
            i += 1
        continue
    if c == "/" and i + 1 < n and text[i + 1] == "*":
        i += 2
        while i + 1 < n and not (text[i] == "*" and text[i + 1] == "/"):
            i += 1
        i += 2
        continue
    out.append(c); i += 1
json.loads("".join(out))
PY
ok "AC4: .opencode/opencode.jsonc parses comment-stripped"

printf 'PASS: AD-437 C03 vllm removal surface (%d ok)\n' "$checks"