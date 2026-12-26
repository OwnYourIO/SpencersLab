#!/usr/bin/env bash
# AD-484 C03 contract (embeddings audit — verify-and-report, changes no
# values), from the chunk's "## Tests" section. The live-route probes (ai-
# router /v1/embeddings + the llama-swap emb06 pod state) are owner/dev legs
# recorded in the chunk's Review notes — nothing here asserts liveness, and
# nothing here may enable embeddings mode (the card forbids it until the
# route is confirmed live; AD-401 ruled CONTEXT_FILTER stays AUTO). AC trace:
#   t1[C03 AC2]  charts/litellm config.model_list carries exactly one
#                model_name: Embedding row (the F01 re-point, owner
#                direction 2026-12-24: the AD-437 C31 group) with
#                litellm_params.model openai/qwen3-embedding-4b, api_base
#                ending /v1 containing radiance-swift, and model_info.id
#                embedding-qwen3-embedding-4b — AND the bare
#                openai/qwen3-embedding-0.6b row still present exactly
#                once on the gpu-llama-swap front (untouched remainder).
#   t2[C03 AC2]  the dev hivetools mcp entry's EMBEDDING env joins t1's
#                model_name (openai:<model_name> — provider:model parse),
#                no VECTOR_STORE (no such config in 0.17.0), HF_HOME
#                absent (bake dropped, AD-388 C04).
#                [AD-503 C05+C06: the entry is now mcp.research; the
#                AD-401 CONTEXT_FILTER ban is overturned — t2 pins
#                CONTEXT_FILTER=embeddings positively, VECTOR_STORE and
#                HF_HOME stay forbidden.]
#   t3[C03 AC2]  charts/llama-swap matrix still carries the emb06 rung
#                (qwen3-embedding-0.6b) inside the main set expression —
#                values-parsed, never a rendered manifest (C03 note: the
#                setless-rung eviction law).
#
# Values-only (no helm, no registry), modeled on ad-388-c04-embedding.sh.
#
# Usage: bash tests/services/ad-484-embeddings-audit.sh [t1] [t2] [t3]
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

LITELLM_VALUES="charts/litellm/values.yaml"
DEV_VALUES="services/dev/prod/values.yaml"
LLAMA_SWAP_VALUES="charts/llama-swap/values.yaml"
# F01 re-point (owner direction 2026-12-24): the entry addresses the
# LiteLLM Embedding group, not the bare 0.6b row; EMBED_ID stays for the
# untouched-remainder check (the bare row must survive) and t3's rung.
GROUP_NAME="Embedding"
GROUP_MODEL="openai/qwen3-embedding-4b"
GROUP_INFO_ID="embedding-qwen3-embedding-4b"
EMBED_ID="qwen3-embedding-0.6b"
NAME_FILE="/tmp/opencode/ad-484-embed-name"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

REQUESTED=("$@")
want() {
  local id r
  [ ${#REQUESTED[@]} -eq 0 ] && return 0
  for id in "$@"; do
    for r in "${REQUESTED[@]}"; do
      [ "$id" = "$r" ] && return 0
    done
  done
  return 1
}

# REDEFINED anchors are legal YAML (helm/Go accept them; PyYAML raises
# ComposerError) — the dev-mcp-fleet.sh lenient rewrite, applied to every
# values file this script parses.
load_yaml() {
  python3 - "$1" <<'PY'
import re, sys, yaml
lines = []
with open(sys.argv[1]) as f:
    for line in f:
        line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
        line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
        lines.append(line)
data = yaml.safe_load(''.join(lines)) or {}
import json
print(json.dumps(data))
PY
}

# --- t1: the litellm Embedding group row + untouched remainder (C03 AC2) ------
if want t1; then
  LITELLM_JSON="$(load_yaml "$LITELLM_VALUES")" GROUP_NAME="$GROUP_NAME" GROUP_MODEL="$GROUP_MODEL" GROUP_INFO_ID="$GROUP_INFO_ID" EMBED_ID="$EMBED_ID" NAME_FILE="$NAME_FILE" python3 - <<'PY'
import json, os, sys

cfg = json.loads(os.environ["LITELLM_JSON"])
rows_all = (cfg.get("config") or {}).get("model_list", [])
bad = []

group_name = os.environ["GROUP_NAME"]
group_rows = [r for r in rows_all if r.get("model_name") == group_name]
if len(group_rows) != 1:
    bad.append(f"expected exactly one model_name: {group_name} row, got {len(group_rows)}")
else:
    row = group_rows[0]
    params = row.get("litellm_params") or {}
    if params.get("model") != os.environ["GROUP_MODEL"]:
        bad.append(f"the {group_name} row serves {params.get('model')!r}, want {os.environ['GROUP_MODEL']!r}")
    api_base = str(params.get("api_base", ""))
    if not (api_base.endswith("/v1") and "radiance-swift" in api_base):
        bad.append(f"api_base {api_base!r} is not the radiance-swift front (…/v1, contains 'radiance-swift')")
    info_id = (row.get("model_info") or {}).get("id")
    if info_id != os.environ["GROUP_INFO_ID"]:
        bad.append(f"model_info.id={info_id!r}, want {os.environ['GROUP_INFO_ID']!r}")

# Untouched remainder: the F01 re-point must not have consumed the bare
# 0.6b row — it stays exactly once on the gpu-llama-swap front.
embed_id = os.environ["EMBED_ID"]
bare = [r for r in rows_all
        if str((r.get("litellm_params") or {}).get("model", "")) == f"openai/{embed_id}"]
if len(bare) != 1:
    bad.append(f"bare openai/{embed_id} row count is {len(bare)}, want exactly 1 (the F01 re-point leaves it untouched)")
else:
    bare_base = str((bare[0].get("litellm_params") or {}).get("api_base", ""))
    if not (bare_base.endswith("/v1") and "llama" in bare_base):
        bad.append(f"bare {embed_id} row's api_base {bare_base!r} moved off the gpu llama-swap front")

if bad:
    sys.exit("FAIL: t1: " + "; ".join(bad))
with open(os.environ["NAME_FILE"], "w") as fh:
    fh.write(group_name)
print(f"ok: t1: Embedding group row serves {os.environ['GROUP_MODEL']} (model_info.id {os.environ['GROUP_INFO_ID']}); bare {embed_id} row untouched on the llama-swap front (C03 AC2)")
PY
  checks=$((checks + 1))
fi

# --- t2: the gptr-mcp EMBEDDING join + negative pins (C03 AC2) -----------------
if want t2; then
  if [ ! -f "$NAME_FILE" ]; then
    fail "t2: t1 did not run (or did not pass) — the model_name join has no source"
  fi
  DEV_JSON="$(load_yaml "$DEV_VALUES")" NAME_FILE="$NAME_FILE" python3 - <<'PY'
import json, os, sys

name = open(os.environ["NAME_FILE"]).read().strip()
values = json.loads(os.environ["DEV_JSON"])
entry = ((values.get("hivetools") or {}).get("mcp") or {}).get("research")
if entry is None:
    sys.exit("FAIL: t2: the dev hivetools mcp.research entry is gone (AD-503 C06 rename)")
env = {e["name"]: e.get("value") for e in entry.get("env", [])}
bad = []
emb = env.get("EMBEDDING")
if emb is None:
    bad.append("EMBEDDING env absent — the wired lane must survive the audit untouched")
elif emb != f"openai:{name}":
    bad.append(f"EMBEDDING={emb!r}; the routed value must be openai:{name!r} (the Embedding group's model_name)")
if env.get("CONTEXT_FILTER") != "embeddings":
    bad.append(f"CONTEXT_FILTER={env.get('CONTEXT_FILTER')!r}; AD-503 C05 overturns AD-401 — want exactly 'embeddings' (falls back to keyword with a warning if the provider fails)")
for forbidden in ("VECTOR_STORE", "HF_HOME"):
    if forbidden in env:
        bad.append(f"env {forbidden} present — no VECTOR_STORE in gpt-researcher; HF_HOME bake dropped (AD-388 C04)")
if bad:
    sys.exit("FAIL: t2: " + "; ".join(bad))
print(f"ok: t2: EMBEDDING={emb} joins the Embedding group; CONTEXT_FILTER=embeddings (AD-503 C05); no VECTOR_STORE/HF_HOME (C03 AC2)")
PY
  checks=$((checks + 1))
fi

# --- t3: the llama-swap emb06 rung survives in the matrix (C03 AC2) -----------
if want t3; then
  LLAMASWAP_JSON="$(load_yaml "$LLAMA_SWAP_VALUES")" EMBED_ID="$EMBED_ID" python3 - <<'PY'
import json, os, re, sys

values = json.loads(os.environ["LLAMASWAP_JSON"])
want_id = os.environ["EMBED_ID"]
matrix = (values.get("app-template") or {}).get("matrix") \
    or values.get("llama-swap", {}).get("matrix") \
    or (values.get("config") or {}).get("matrix")
if not isinstance(matrix, dict):
    # The matrix lives under the chart's own values root — locate it by shape
    # rather than guessing the parent key.
    def find_matrix(node):
        if isinstance(node, dict):
            if "vars" in node and "sets" in node:
                return node
            for v in node.values():
                hit = find_matrix(v)
                if hit is not None:
                    return hit
        return None
    matrix = find_matrix(values)
if not isinstance(matrix, dict):
    sys.exit("FAIL: t3: no matrix {vars, sets} block found in charts/llama-swap/values.yaml")
vars_ = matrix.get("vars") or {}
if vars_.get("emb06") != want_id:
    sys.exit(f"FAIL: t3: matrix var emb06={vars_.get('emb06')!r}; want {want_id!r} (AD-401 tuned seat)")
main = str((matrix.get("sets") or {}).get("main", ""))
if not re.search(r"\bemb06\b", main):
    sys.exit(f"FAIL: t3: the main set expression {main!r} no longer carries the emb06 conjunct — a setless rung would evict the resident model on every embedding request (AD-388 law, AD-437 C04 keep-list)")
print(f"ok: t3: matrix carries the emb06={want_id} rung in main {main!r} (C03 AC2)")
PY
  checks=$((checks + 1))
fi

rm -f "$NAME_FILE"
[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-484-embeddings-audit ($checks checks)"