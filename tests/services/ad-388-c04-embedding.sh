#!/usr/bin/env bash
# AD-388 C04 cross-surface contract (owner ruling 2026-12-19: gpu-box seat,
# gptr-mcp only), from the chunk-less in-ticket scope the coord handed the
# test session. AC trace:
#   t1[C04-2]  charts/litellm config.model_list carries exactly one row
#              serving the ruled embedding rung qwen3-embedding-0.6b,
#              api_base at the gpu llama-swap front (…/v1, contains
#              "llama"), a model_name for clients to address.
#   t2[C04-3]  the dev hivetools mcp.research entry (AD-503 C06 rename)
#              EMBEDDING env is openai:Embedding (the AD-484 F01 pin,
#              owner direction 2026-12-24: the LiteLLM Embedding group,
#              not the bare qwen3-embedding-0.6b row t1 pins — the C05
#              re-point supersedes the original direct-row join);
#              gpt-researcher parses provider:model and its openai
#              provider honours the entry's OPENAI_BASE_URL = ai-router;
#              HF_HOME stays absent.
#   t3[C04-4]  charts/gpt-researcher is UNTOUCHED: the backend keeps its
#              baked MiniLM exactly as C01 landed it (no route repin rides
#              the backend — owner declined).
#
# Values-side only (no helm, no registry): the litellm rows and the hivetools
# entry are values data, so the contract parses both files and joins on the
# model_name. Usage: bash tests/services/ad-388-c04-embedding.sh [t1] [t2] ...
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

LITELLM_VALUES="charts/litellm/values.yaml"
DEV_VALUES="services/dev/prod/values.yaml"
GPTR_VALUES="charts/gpt-researcher/values.yaml"
EMBED_ID="qwen3-embedding-0.6b"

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

# --- t1: the litellm embedding row (C04-2) ------------------------------------
if want t1 t2; then
  LITELLM_VALUES="$LITELLM_VALUES" EMBED_ID="$EMBED_ID" python3 - <<'PY'
import os, sys, yaml
cfg = yaml.safe_load(open(os.environ["LITELLM_VALUES"]))
want_id = os.environ["EMBED_ID"]
# Identify the seat by served id, not by openai/ prefix: other openai/
# rows (ASR/TTS/Embedding groups) now serve the same front legitimately.
rows = [r for r in cfg["config"]["model_list"]
        if str(r.get("litellm_params", {}).get("model", "")) == f"openai/{want_id}"]
if len(rows) != 1:
    sys.exit(f"FAIL: t1: expected exactly one row serving openai/{want_id}, got {len(rows)}")
row = rows[0]
params = row["litellm_params"]
served = str(params["model"]).removeprefix("openai/")
if served != want_id:
    sys.exit(f"FAIL: t1: embedding row serves {served!r}; the ruled seat is the {want_id} rung")
name = row.get("model_name")
if not isinstance(name, str) or not name:
    sys.exit("FAIL: t1: the embedding row has no model_name")
api_base = str(params.get("api_base", ""))
if not (api_base.endswith("/v1") and "llama" in api_base):
    sys.exit(f"FAIL: t1: api_base {api_base!r} is not the gpu llama-swap front (…/v1)")
with open("/tmp/opencode/ad-388-c04-embed-name", "w") as fh:
    fh.write(name)
print(f"ok: t1: embedding row serves {served} as model_name {name!r}, api_base {api_base} (C04-2)")
PY
  checks=$((checks + 1))
fi

# --- t2: the research entry pins the F01 Embedding group (C04-3) --------------
if want t2; then
  if [ ! -f /tmp/opencode/ad-388-c04-embed-name ]; then
    fail "t2: t1 did not run (or did not pass) — the bare-row seat has no source"
  fi
  DEV_VALUES="$DEV_VALUES" GPTR_VALUES="$GPTR_VALUES" python3 - <<'PY'
import os, re, sys, yaml
values = yaml.safe_load(open(os.environ["DEV_VALUES"]))
entries = values["hivetools"]["mcp"]
entry = entries.get("research")
if entry is None:
    sys.exit("FAIL: t2: the dev hivetools mcp.research entry is gone (AD-503 C06 rename)")
env = {e["name"]: e.get("value") for e in entry.get("env", [])}
emb = env.get("EMBEDDING")
if emb is None:
    sys.exit("FAIL: t2: EMBEDDING env absent — the C04 repin has not landed")
# F01 pin (owner direction 2026-12-24, AD-484): EMBEDDING routes at the
# LiteLLM Embedding group, not the bare qwen3-embedding-0.6b row t1
# pins — the direct-row join this arm used to grade is superseded.
if emb != "openai:Embedding":
    sys.exit(f"FAIL: t2: EMBEDDING={emb!r}; the routed value must be 'openai:Embedding' "
             "(the AD-437 C31 Embedding group — provider:model parse, openai "
             "provider honours the entry's OPENAI_BASE_URL)")
if not re.fullmatch(r"openai:[A-Za-z0-9._-]+", emb):
    sys.exit(f"FAIL: t2: EMBEDDING={emb!r} is not a clean provider:model token")
if "HF_HOME" in env:
    sys.exit("FAIL: t2: HF_HOME re-appeared — the bake is dropped (owner ruling 2026-12-19)")
print(f"ok: t2: EMBEDDING={emb} pins the F01 Embedding group; HF_HOME absent (C04-3)")
PY
  checks=$((checks + 1))
fi

# --- t3: the backend chart is untouched (C04-4) --------------------------------
if want t3; then
  GPTR_VALUES="$GPTR_VALUES" python3 - <<'PY'
import os, sys, yaml
values = yaml.safe_load(open(os.environ["GPTR_VALUES"]))
env = values["app-template"]["controllers"]["gpt-researcher"]["containers"]["backend"]["env"]
# Chart values carry env as a name->value|valueFrom MAP (the render flattens
# it to a list); scalars are the literals this contract pins.
flat = {k: (v if not isinstance(v, dict) else v.get("value")) for k, v in env.items()}
want_emb = "huggingface:sentence-transformers/all-MiniLM-L6-v2"
if flat.get("EMBEDDING") != want_emb:
    sys.exit(f"FAIL: t3: backend EMBEDDING={flat.get('EMBEDDING')!r}; the owner declined "
             f"the backend repin — it keeps the baked MiniLM {want_emb!r} exactly as C01 landed")
if flat.get("HF_HOME") != "/app/.hf-cache":
    sys.exit(f"FAIL: t3: backend HF_HOME={flat.get('HF_HOME')!r} moved — C04 scopes to gptr-mcp only")
print("ok: t3: backend keeps its baked MiniLM untouched (C04-4)")
PY
  checks=$((checks + 1))
fi

rm -f /tmp/opencode/ad-388-c04-embed-name
[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-388-c04-embedding ($checks checks)"