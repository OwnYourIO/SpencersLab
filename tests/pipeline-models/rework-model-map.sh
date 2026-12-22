#!/usr/bin/env bash
# AD-437 C12 model-map redo contract (agent-test, 2026-12-22).
#
# Grades the route-centric restatement of `.rulesync/skills/pipeline-models/
# SKILL.md` (owner REWORK ruling line 44, chunk C12 ACs 1–4) with structural
# needles only — phrasing survives, shapes do not. Companion to the bash
# surface in this directory (surface.sh): M1's backend-read arm keeps its two
# literal cells pinned there; this file owns the NEW facts the redo must ship
# (callability headline, the two-cell-only gpu-ai spelling, the agent-type →
# route map, the card-loading cross-cite, the coord-set sentence, and the
# D15 prose agreeing with the shipped fallback map).
#
# DESIGNED-RED until C12 (and C09's map it must match) lands. The map section
# is found by heading, never by line number (the scout's :19–:104 cites are
# 2026-12-21 readings; re-locate by content).
#
# Run from the repo root: bash tests/pipeline-models/rework-model-map.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SKILL=".rulesync/skills/pipeline-models/SKILL.md"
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

# --- R1: the route-centric headline fact in the alias-table section --------------
if want R1; then
python3 - "$SKILL" <<'PY' || fail "R1[C12 AC1]: the alias-table section does not state the route-centric headline (row identity is route:<name>, called verbatim)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^#{1,4}[^\n]*Alias table[^\n]*\n(.*?)(?=^#{1,4} |\Z)", text)
assert m, "no '## Alias table' section — the redo moved the section name; re-anchor this file (test-session property)"
sec = re.sub(r"\s+", " ", m.group(0)).lower()
def near(a, b, span=320):
    ia = [mm.start() for mm in re.finditer(re.escape(a), sec)]
    ib = [mm.start() for mm in re.finditer(re.escape(b), sec)]
    return any(abs(x - y) <= span for x in ia for y in ib)
assert near("route:", "call") and near("route:", "verbatim"), (
    "the alias section never pairs 'route:' with the calling fact ('call'/'called' + 'verbatim') — "
    "the table must lead with route: callability (owner ruling: emphasize agents can call the route models)")
PY
ok "R1[C12 AC1]: the alias section states the route-centric headline (route: + call/verbatim in one passage)"
fi

if want R2; then
# --- R2: the gpu-ai raw-id spelling collapses to the two M1-pinned cells --------
python3 - "$SKILL" "$VALUES" <<'PY' || fail "R2[C12 AC1]: the redone table's gpu-ai raw-id spelling is not exactly the two M1-pinned cells (route:plan + route:code)"
import re, sys
import yaml
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^#{1,4}[^\n]*Alias table[^\n]*\n(.*?)(?=^#{1,4} |\Z)", text)
assert m, "no alias-table section (R1 names the anchor)"
rows = {}
for line in m.group(0).splitlines():
    mm = re.match(r"^\|\s*`(route:[a-z0-9-]+)`\s*\|(.*)$", line)
    if mm:
        rows[mm.group(1)] = mm.group(2)
assert rows, "the alias section carries no route: rows"
carriers = sorted(k for k, body in rows.items() if "gpu-ai/" in body)
assert carriers == sorted(["route:plan", "route:code"]), (
    f"rows still naming a gpu-ai raw id in the table: {carriers} — the redo kills the resolves-to "
    "spelling everywhere except the two M1-pinned cells (route:plan carries the route:planning-era "
    "fallback ONLY if M1 does; this needle follows M1's own grammar key)")
# The two cells must carry the id the CHART pins (M1 backend-read discipline:
# read, never recall — a lane retarget moves no needle).
cfg = yaml.safe_load(open(sys.argv[2], encoding="utf8"))["config"]
# [AD-437 ROUND-3 C16 re-pin, dated: F4 (DECISIONS :52) put the grammar names
# on model_group_alias with impl-class groups beneath — the served set is the
# alias-key ∪ route-group union, resolved to target groups. Same law as the M1
# backend read: ids are READ from the chart, never recalled.]
_groups = {str(e.get("model_name")): str((e.get("litellm_params") or {}).get("model", "")).rsplit("/", 1)[-1]
           for e in cfg["model_list"]
           if re.match(r"^(?:impl:)?route:", str(e.get("model_name", "")))}
_alias = {str(k): (v.get("model") if isinstance(v, dict) else v)
          for k, v in ((cfg.get("router_settings") or {}).get("model_group_alias") or {}).items()}
served = {k: _groups.get(v) for k, v in _alias.items() if k.startswith("route:")}
served.update((k, v) for k, v in _groups.items() if k.startswith("route:"))
want = {k: served.get(k) for k in carriers}
assert None not in want.values(), f"chart pins no engine for {list(k for k, v in want.items() if v is None)}"
for k, sid in want.items():
    assert f"gpu-ai/{sid}" in rows[k], (
        f"the M1-pinned cell {k} lost the literal gpu-ai/{sid} — M1's backend-read arm reds beside "
        "this file if the cell drifts; the plan keeps both literals")
PY
ok "R2[C12 AC1]: only route:plan + route:code carry the gpu-ai/<served-id> literal, read from the chart (M1 discipline)"
fi

if want R3; then
# --- R3: the agent-type → route map exists and carries the owner's example ------
python3 - "$SKILL" <<'PY' || fail "R3[C12 AC2]: no agent-type→route map with agent-dep-mgr → route:dev"
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read()).lower()
hits = [m.start() for m in re.finditer(re.escape("agent-dep-mgr"), text)]
assert any("route:dev" in text[p:p + 250] for p in hits), (
    "agent-dep-mgr is never stated within 250 chars of route:dev — the owner's ruling names this "
    "exact mapping ('e.g. agent-dep-mgr → route:dev') as the map's example")
PY
ok "R3[C12 AC2]: the agent-type→route map carries the owner's agent-dep-mgr → route:dev example"
fi

if want R4; then
# --- R4: every agent-* role resolves (map line or base row) ---------------------
python3 - "$SKILL" <<'PY' || fail "R4[C12 AC2]: some agent-* roster role resolves to no route anywhere in the doc"
import re, sys
from pathlib import Path
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read()).lower()
roster = sorted(p.name[:-3] for p in Path(".agents/agents").glob("agent-*.md"))
unresolved = []
for agent in roster:
    hits = [m.start() for m in re.finditer(re.escape(agent), text)]
    if not any(re.search(r"route:[a-z0-9-]+", text[p:p + 250]) or re.search(r"route:[a-z0-9-]+", text[max(0, p - 250):p + len(agent)]) for p in hits):
        unresolved.append(agent)
assert not unresolved, (
    f"roles with no route: within 250 chars anywhere in the doc: {unresolved} — the map must cover every "
    "agent-* role lacking a same-name base row (enumerate from .agents/agents, not memory)")
PY
ok "R4[C12 AC2]: every agent-* roster role resolves through a route: mention (map or base row)"
fi

if want R5; then
# --- R5: card-loading rules cross-cite; the dropdown law keeps ONE home --------
python3 - "$SKILL" <<'PY' || fail "R5[C12 AC3]: the difficulty/effort card-loading rule is absent or duplicated"
import re, sys
raw = open(sys.argv[1], encoding="utf8").read()
# [C13 repair of the C12-authored finder (validation_at_fault): the section
# regex must run on RAW text — collapsing BEFORE a (?m) `^`-anchored search
# leaves no line starts (only position 0 can match), and the heading is
# capitalized. Content asserts keep the collapsed-window idiom on the SECTION.]
m = re.search(r"(?ms)^#{1,4}[^\n]*[Aa]lias table[^\n]*\n.*?(?=^#{1,4} |\Z)", raw)
sec = re.sub(r"\s+", " ", m.group(0)).lower() if m else ""
assert "model map" in sec and ("composed" in sec or "compose" in sec), (
    "the alias section never states the card-loading rule (Model Map + per-role cells compose the route name) — "
    "C12 owes it beside the cross-cite")
assert "board routing dropdowns" in sec, "the rule is not cross-cited to the Board routing dropdowns section (single-home law: cite, never copy)"
header = len(re.findall(r"^\|\s*`Model Map` value \|", raw, flags=re.M))
assert header == 1, f"the Model Map collapse table appears {header} times — the law keeps its existing home; the redo cross-cites, never restates"
PY
ok "R5[C12 AC3]: card-loading rules stated with the Model-Map cross-cite; the dropdown table keeps its single home"
fi

if want R6; then
# --- R6: the coord-set-unless-passthrough sentence -------------------------------
python3 - "$SKILL" <<'PY' || fail "R6[C12 AC3]: the launch rules never state the coord sets the map's model unless asked to pass its own through"
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read()).lower()
p = text.find("subagent launch")
assert p >= 0, "the 'Set the route explicitly on every subagent launch' home vanished — re-anchor this file"
win = text[p:p + 400]
assert "unless" in win and ("its own" in win or "map" in win), (
    f"the launch-rule window carries no unless-passthrough clause: {win[:160]!r} — owner ruling: "
    "state that the coord sets the map's model on every launch unless asked to pass its own through")
PY
ok "R6[C12 AC3]: the coord-set / unless-passthrough expectation is stated at its launch-rules home"
fi

if want R7; then
# --- R7: the D15 chain prose matches the shipped fallback map --------------------
python3 - "$SKILL" "$VALUES" <<'PY' || fail "R7[C12 AC4]: the D15 paragraph still teaches the 39-entry map / disagrees with shipped values"
import re, sys
import yaml
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read()).lower()
fb = (yaml.safe_load(open(sys.argv[2], encoding="utf8"))["config"]["router_settings"]
      .get("context_window_fallbacks")) or {}
assert len(fb) == 3, (
    f"the shipped fallback map carries {len(fb)} entries, want 3 — the prose cannot match it until C09 "
    "lands (cross-chunk ordering, chunk C12 depends_on C09)")
p = text.find("context_window_fallbacks walks")
assert p >= 0, "the D15 chain paragraph anchor vanished — re-anchor this file (test-session property)"
win = text[p:p + 900]
assert ("3 lane sources" in win or "three lane sources" in win), f"the D15 paragraph does not teach the 3-lane map: {win[:160]!r}"
assert "39 entries" not in win, "the D15 paragraph still states the 39-entry map as current — the C09 collapse must move the prose with the map"
assert "entry-free" in win and "lane:swift-tp1-1m" in win, "the paragraph lost the entry-free rung law or the terminal name"
PY
ok "R7[C12 AC4]: the D15 prose teaches the 3 lane sources / entry-free 1M rung / lane:swift-tp1-1m terminal, matching shipped values"
fi

printf 'PASS: AD-437 C12 model-map redo checks (%d ok)\n' "$checks"
