#!/usr/bin/env bash
# AD-437 C07 — consumers + docs surface (chunks/C07.md Tests + AC1-AC5).
#
# Grades "repoint everything to litellm" on the consumer side: the opencode
# gpu-ai catalog drops the dead ids and carries the Q3 cascade-target trio
# keys, gpu-llama mirrors the C04-pruned catalog (exactly the 4 keep-list
# ids), immich-analyze + minuspod ride the litellm front, and the rulesync
# docs surfaces are in sync at their SOURCES. DESIGNED-RED until C07 dev
# lands.
#
# The owner-gated frozen runner-literal pins (tests/card-reconcile,
# tests/provider-loops, tests/pipeline-models RUNNER pins) are NOT graded
# here — their staleness is the Q3 rider's REPORT-expected-red class; this
# script grades only the dev-editable consumer contract.
#
# Run from the repo root:
#   bash tests/services/ad-437-consumers.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

CAT_DIR=$(mktemp -d /tmp/opencode/ad437-lib.XXXXXX)
trap 'rm -rf "$CAT_DIR"' EXIT
cat >"$CAT_DIR/lib.py" <<'PY'
import json, subprocess, sys
from pathlib import Path

ROOT = Path(subprocess.run(["git", "rev-parse", "--show-toplevel"],
                           capture_output=True, text=True).stdout.strip())

def strip_jsonc(text):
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
    return "".join(out)

def catalog():
    return json.loads(strip_jsonc((ROOT / ".opencode/opencode.jsonc").read_text()))

def provider(name):
    doc = catalog()
    provs = doc.get("providers") or doc.get("providerMetas") or {}
    return provs.get(name) or {}
PY

# AC1: the 8 dropped served ids AND the two OLD renamed ids are gone from
# the gpu-ai map; the cascade-target trio keys are present; the 77 route
# rows are intact (route ids are stable — C05 moved their backends only).
python3 - "$CAT_DIR/lib.py" <<'PY' || fail "AC1: gpu-ai catalog trio census drifted (dropped/old ids, missing cascade targets, or route-row loss)"
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib

models = lib.provider("gpu-ai").get("models") or {}
GONE = [
    "qwen3.8-flash-next-radiance", "qwen3.8-27b-radiance", "qwen3.8-27b-radiance-tp2",
    "qwen3.8-27b-radiance-i4r", "qwen3.8-flash-next-radiance-i4r",
    "qwen3.8-flash-next-radiance-long-context", "qwen4-35b-radiance",
    "qwen4-35b-radiance-tp2", "swift-qwen4-35b-radiance",
    # Pre-C20 cascade targets: the radiance word left the served ids (C20).
    "qwen3.8-flash-next-radiance-tp2", "swift-qwen4-35b-radiance-tp1",
]
bad = [k for k in GONE if k in models]
if bad:
    raise SystemExit(f"dead served ids still keyed in gpu-ai: {bad}")
NEED = []
for base in ("qwen3.8-flash-next-tp2", "swift-qwen4-35b-tp1"):
    NEED += [base, f"{base}-urgent", f"{base}-low"]
missing = [k for k in NEED if k not in models]
if missing:
    raise SystemExit(f"cascade-target trio keys missing: {missing}")
routes = [k for k, v in models.items() if str(v.get("modelID", "")).startswith("route")]
if len(routes) != 77:
    raise SystemExit(f"route rows {len(routes)} != 77 — the route ids are stable, they do not move")
print("ac1-ok")
PY
ok "AC1: dead + old-renamed ids absent, cascade-target trios present, 77 route rows intact"

# AC2: the gpu-llama provider mirrors the pruned catalog — EXACTLY the
# 4 keep-list ids, no more (Q9), the 83-pick era is gone.
python3 - "$CAT_DIR/lib.py" <<'PY' || fail "AC2: gpu-llama map is not exactly the 4 keep-list ids (Q9)"
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib

models = lib.provider("gpu-llama").get("models") or {}
KEEP = {"whisper-large-v3", "swift-spellbreaker-q6k", "swift-flash-iq4m", "qwen3-embedding-0.6b"}
if set(models) != KEEP:
    raise SystemExit(f"gpu-llama ids drifted: extra={sorted(set(models) - KEEP)} missing={sorted(KEEP - set(models))}")
print("ac2-ok")
PY
ok "AC2: gpu-llama carries exactly the 4 keep-list ids"

# AC3: immich-analyze rides the litellm front and names an id that exists
# in the litellm chart (the Vision row — dev-adjudicated id, graded by
# existence + row class, never by a guessed spelling).
python3 - charts/litellm/values.yaml <<'PY' || fail "AC3: immich-analyze aiHosts/modelName contract drifted"
import sys, yaml
from pathlib import Path
root = Path(".")
# [AD-437 AC3 read-shape fix: immich-analyze rides the bjw-s common shape —
# its config sits under app-template, not at the file's top level.]
imm = yaml.safe_load((root / "charts/immich-analyze/values.yaml").read_text())["app-template"]["config"]
want_host = "http://gpu-litellm.default.svc.cluster.local:4000/v1"
if imm.get("aiHosts") != want_host:
    raise SystemExit(f"aiHosts {imm.get('aiHosts')!r} != {want_host!r}")
lit = yaml.safe_load((root / sys.argv[1]).read_text())["config"]
names = {e.get("model_name") for e in lit["model_list"]}
mid = imm.get("modelName")
if mid not in names:
    raise SystemExit(f"modelName {mid!r} is not a litellm row (the Vision row id)")
if str(mid).startswith(("route", "lane:")):
    raise SystemExit(f"modelName {mid!r} names a route/lane row — immich needs the Vision row")
print("ac3-ok")
PY
ok "AC3: immich-analyze aiHosts = litellm front; modelName exists as a non-route/lane litellm row"

# AC4: minuspod's OPENAI_MODEL seed is the POST-CASCADE served id (Q5 —
# the plan-era target dies with the cascade) and the whisper seed is
# untouched (keep-list).
python3 - <<'PY' || fail "AC4: minuspod seeds drifted (Q5 post-cascade target / whisper keep)"
import yaml
from pathlib import Path
doc = yaml.safe_load(Path("charts/minuspod/values.yaml").read_text())

def find_env(node, key):
    if isinstance(node, dict):
        for k, v in node.items():
            if k == key:
                yield v
            yield from find_env(v, key)
    elif isinstance(node, list):
        for item in node:
            yield from find_env(item, key)

model = list(find_env(doc, "OPENAI_MODEL"))
whisper = list(find_env(doc, "WHISPER_API_MODEL"))
if model != ["qwen3.8-flash-next-tp2"]:
    raise SystemExit(f"OPENAI_MODEL {model} != ['qwen3.8-flash-next-tp2']")
if whisper != ["whisper-large-v3"]:
    raise SystemExit(f"WHISPER_API_MODEL {whisper} != ['whisper-large-v3'] (keep-list, unchanged)")
print("ac4-ok")
PY
ok "AC4: minuspod OPENAI_MODEL = qwen3.8-flash-next-tp2; whisper seed unchanged"

# AC5: rulesync sources and generated twins are in sync — the docs leg
# edits .rulesync/ sources and regenerates; never a hand-edited twin.
if command -v rulesync >/dev/null 2>&1; then
  rulesync generate --check || fail "AC5: rulesync generate --check failed — twins out of sync"
  ok "AC5: rulesync generate --check passes (sources and twins in sync)"
else
  printf 'skip: AC5 rulesync not on PATH in this shell — review re-runs it\n' >&2
fi

printf 'PASS: AD-437 C07 consumers surface (%d ok)\n' "$checks"