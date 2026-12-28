#!/usr/bin/env bash
# Current-law model-map contract (feat-planning-medium re-pin, 2026-12-28).
#
# Grades `.rulesync/skills/agents-models/SKILL.md` as rewritten to
# current-system law only: tier picks, Role defaults, launch rules,
# Board routing dropdowns, and the class-lane table. The route:*
# grammar this file used to pin (alias table, route:plan/route:code
# backend-read cells, agent-dep-mgr -> route:dev, the D15 chain
# prose) is history and has no live subject; each arm below re-pins
# the current-law fact that replaced it, with chart reads where a
# backend is still read rather than recalled.
#
# Run from the repo root: bash tests/pipeline-models/rework-model-map.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SKILL=".rulesync/skills/agents-models/SKILL.md"
VALUES="charts/litellm/values.yaml"
checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }
[ -f "$SKILL" ] || fail "harness: $SKILL missing"

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["R$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^[Rr][1-7]$ ]] || fail "unknown check id '$a' (expected R1..R7)"
    WANT["$(printf '%s' "$a" | tr 'a-z' 'A-Z')"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- R1: the tier-pick headline — picks only, front-side resolution --------------
if want R1; then
python3 - "$SKILL" <<'PY' || fail "R1: the contract does not state the tier-pick headline (name a pick, never a served id; resolution front-side)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
assert "route:" not in text, "a route:* surface survives in the contract"
call = re.search(r"(?ms)^## Call law[^\n]*\n(.*?)(?=^## |\Z)", text)
assert call, "no '## Call law' section"
flat = re.sub(r"\s+", " ", call.group(1)).lower()
assert "tier pick" in flat and "never a served id" in flat, \
    "the Call law never states 'name a tier pick, never a served id'"
assert "front-side" in flat and "never from memory" in flat, \
    "the Call law never states front-side resolution, never from memory"
tiers = re.search(r"(?ms)^## Tier picks[^\n]*\n(.*?)(?=^## |\Z)", text)
assert tiers, "no '## Tier picks' section"
for pick in ("gpu-ai/Small", "gpu-ai/Medium", "gpu-ai/Large", "gpu-ai/Experiment"):
    assert pick in tiers.group(1), f"Tier picks table lacks {pick}"
assert "tier picks only" in tiers.group(1) and "never a lane row" in tiers.group(1), \
    "Tier picks does not state lane rows are router-internal and the picks are the only client surface"
PY
ok "R1: tier-pick headline — name a pick, never a served id; front-side resolution; lane rows router-internal"
fi

if want R2; then
# --- R2: gpu-ai raw-id spelling collapses to the one Flash+Local literal --------
# The Tier picks table names only pick names and bare backend names.
# The whole contract carries exactly one `gpu-ai/<served-id>` literal,
# read against the chart: the Flash+Local fleet-default lane, which
# is the Medium order:3 backend the chart pins.
python3 - "$SKILL" "$VALUES" <<'PY' || fail "R2: the gpu-ai served-id spelling is not exactly the one Flash+Local literal, read from the chart"
import re, sys
import yaml
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Tier picks[^\n]*\n(.*?)(?=^## |\Z)", text)
assert m, "no Tier picks section"
for line in m.group(1).splitlines():
    if line.startswith("| `gpu-ai/"):
        assert not re.search(r"gpu-ai/(?!Small\b|Medium\b|Large\b|Experiment\b)", line), \
            f"Tier picks row names a served id, not a pick: {line}"
assert text.count("gpu-ai/qwen3.8-flash-next-tp2") == 1, \
    "the contract must carry exactly one gpu-ai/<served-id> literal"
kick = re.search(r"(?ms)^## Kickoff picker mapping[^\n]*\n(.*?)(?=^## |\Z)", text)
assert kick and "gpu-ai/qwen3.8-flash-next-tp2" in kick.group(1), \
    "the sole served-id literal is not the Flash+Local lane in Kickoff picker mapping"
cfg = yaml.safe_load(open(sys.argv[2], encoding="utf8"))["config"]
small = [e for e in cfg["model_list"] if str(e.get("model_name")) == "Small"]
assert len(small) == 1 and str(small[0]["litellm_params"]["model"]) == "hosted_vllm/swift-qwen4-35b-tp1", \
    "chart Small row does not pin hosted_vllm/swift-qwen4-35b-tp1"
assert "swift-qwen4-35b-tp1" in m.group(1), "Tier picks Small row does not name the chart-pinned backend"
med3 = [e for e in cfg["model_list"] if str(e.get("model_name")) == "Medium" and e["litellm_params"].get("order") == 3]
assert len(med3) == 1 and str(med3[0]["litellm_params"]["model"]) == "hosted_vllm/qwen3.8-flash-next-tp2", \
    "chart Medium order:3 row does not pin hosted_vllm/qwen3.8-flash-next-tp2"
assert "qwen3.8-flash-next-tp2" in m.group(1), "Tier picks Medium row does not name the chart-pinned order:3 backend"
PY
ok "R2: Tier picks name picks and bare backends only; the sole gpu-ai/<served-id> literal is Flash+Local, read from the chart"
fi

if want R3; then
# --- R3: the named Role defaults — planning Medium, agent-board Small -----------
python3 - "$SKILL" <<'PY' || fail "R3: Role defaults do not carry the planning-Medium / agent-board-Small law"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Role defaults[^\n]*\n(.*?)(?=^## |\Z)", text)
assert m, "no '## Role defaults' section"
def row(needle):
    return next((ln for ln in m.group(1).splitlines() if needle in ln), "")
assert "gpu-ai/Medium" in row("agent-plan") and "planning lane" in row("agent-plan"), \
    "agent-plan does not ride the planning lane, gpu-ai/Medium"
assert "gpu-ai/Medium" in row("Final whole-plan review") and "planning lane" in row("Final whole-plan review"), \
    "the final whole-plan review does not ride the planning lane, gpu-ai/Medium"
assert "gpu-ai/Small" in row("agent-board") and "Easy `Small`" in row("agent-board") and "Hard `Medium`" in row("agent-board"), \
    "agent-board does not ride Small (Easy Small, Hard Medium)"
assert "gpu-ai/Medium" in row("agent-coord"), "agent-coord does not ride gpu-ai/Medium"
assert "gpu-ai/Medium" in row("agent-fuser"), "agent-fuser does not ride the planning lane, gpu-ai/Medium"
PY
ok "R3: Role defaults — planning lane Medium (agent-plan, final review, fuser), agent-board Small (Easy Small / Hard Medium), coord Medium"
fi

if want R4; then
# --- R4: every agent-* roster role resolves in Role defaults ---------------------
python3 - "$SKILL" <<'PY' || fail "R4: some agent-* roster role resolves to no pick/inherit/runner lane in Role defaults"
import re, sys
from pathlib import Path
text = open(sys.argv[1], encoding="utf8").read()
assert "route:" not in text, "a route:* surface survives in the contract"
m = re.search(r"(?ms)^## Role defaults[^\n]*\n(.*?)(?=^## |\Z)", text)
assert m, "no '## Role defaults' section"
rows = [ln for ln in m.group(1).splitlines() if ln.startswith("|")]
unresolved = []
for agent in sorted(p.name[:-3] for p in Path(".agents/agents").glob("agent-*.md")):
    hit = next((ln for ln in rows if agent in ln), None)
    if not hit or not re.search(r"gpu-ai/(Small|Medium|Large|Experiment)|Inherit|Runner lane", hit):
        unresolved.append(agent)
assert not unresolved, f"roles with no pick/inherit/runner lane in Role defaults: {unresolved}"
assert "agent-dep-mgr" not in text and "agent-test" not in m.group(1), \
    "a retired agent (dep-mgr / test) is back as a live Role defaults row"
PY
ok "R4: every agent-* roster role resolves in Role defaults (pick, inherit, or runner lane)"
fi

if want R5; then
# --- R5: word -> pick keeps ONE home; Model Map wins the lane --------------------
python3 - "$SKILL" <<'PY' || fail "R5: the word->pick law is missing, duplicated, or Model Map does not win the lane"
import re, sys
raw = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Board routing dropdowns[^\n]*\n(.*?)(?=^## |\Z)", raw)
assert m, "no '## Board routing dropdowns' section"
sec = m.group(1)
assert len(re.findall(r"^\|\s*Word\s*\|\s*Pick\s*\|", raw, flags=re.M)) == 1, \
    "the Word -> Pick table appears more than once — the law keeps its single home"
assert "Model Map wins the lane" in sec, "Board routing dropdowns never states Model Map wins the lane"
assert re.search(r"Model Map: Hard.*Model: review-chunk.*Urgent.*gpu-ai/Medium", re.sub(r"\s+", " ", sec)), \
    "the Hard + Urgent example does not launch gpu-ai/Medium with the Urgent word as an effort variant"
cells = [ln for ln in sec.splitlines() if ln.startswith("| `Model:")]
assert len(cells) == 9, f"the nine Model: <role> cells table carries {len(cells)} rows, want 9"
assert "Model: test" in sec and "No live agent launches on it" in sec, \
    "the Model: test cell does not state no live agent launches on it"
PY
ok "R5: word->pick table single-homed in Board routing dropdowns; Model Map wins the lane; nine cells"
fi

if want R6; then
# --- R6: the coord sets the pick on every subagent launch ------------------------
python3 - "$SKILL" <<'PY' || fail "R6: the launch rules never state the coord sets the pick unless asked to pass its own through"
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read()).lower()
p = text.find("subagent launch")
assert p >= 0, "the 'Set the model explicitly on every subagent launch' home vanished — re-anchor this file"
win = text[p:p + 400]
assert "unless" in win and "inherit" in win and "coordinator sets" in win, \
    f"the launch-rule window carries no unless-passthrough clause: {win[:160]!r}"
assert "final whole-plan review runs on the planning lane" in text and "gpu-ai/medium" in text[p:p + 400] or "planning lane" in win, \
    "the launch rules do not put the final whole-plan review on the planning lane"
PY
ok "R6: the coord sets the pick on every subagent launch, unless asked to pass its own through (inherit)"
fi

if want R7; then
# --- R7: the fallback terminal matches the shipped map; lanes are internal -------
# The client-facing D15 chain prose is gone: the shipped
# context_window_fallbacks map (3 entries, terminal lane:swift-tp1-1m)
# is read from the chart, and the contract grades only the surviving
# law — Small rides that terminal lane, and lane rows are
# router-internal, never a client surface.
python3 - "$SKILL" "$VALUES" <<'PY' || fail "R7: the shipped fallback map / terminal law disagrees with the contract"
import re, sys
import yaml
text = open(sys.argv[1], encoding="utf8").read()
fb = (yaml.safe_load(open(sys.argv[2], encoding="utf8"))["config"]["router_settings"]
      .get("context_window_fallbacks")) or {}
assert len(fb) == 3 and set(fb.values()) == {"lane:swift-tp1-1m"}, \
    f"the shipped fallback map is {fb}, want exactly 3 entries all terminating at lane:swift-tp1-1m"
assert "context_window_fallbacks" not in text and "D15" not in text, \
    "the client-facing D15 chain prose survives in the contract"
tiers = re.search(r"(?ms)^## Tier picks[^\n]*\n(.*?)(?=^## |\Z)", text)
assert tiers and "lane:swift-tp1-1m" in tiers.group(1), "Tier picks does not name lane:swift-tp1-1m as the Small backend"
assert "router-internal" in tiers.group(1) and "tier picks only" in tiers.group(1), \
    "Tier picks does not state lane rows are router-internal and picks are the only client surface"
medium = next((ln for ln in tiers.group(1).splitlines() if ln.startswith("| `gpu-ai/Medium`")), "")
assert "`order` failover group" in medium, "Medium is not stated as the front-side order failover group"
PY
ok "R7: shipped fallback map is 3 entries to lane:swift-tp1-1m; the contract names that terminal for Small and keeps lanes router-internal"
fi

printf 'PASS: current-law model-map checks (%d ok)\n' "$checks"