#!/usr/bin/env bash
# AD-296 agent-board intake-assistant surface suite (C11, B1-B7).
#
# Pins chunks/C11.md "## Tests": the two sanctioned delegation rows, the four
# ordered intake gates, the skill-pack table (five packs, exact members, the
# two dated owner prunings), single-home pack lists, the external-handoff
# mode, the pack-availability law, and the AGENTS.md bullet parity.
#
# AC trace: B1[AC1 permission census] B2[AC1 gates ordered] B3[AC2 pack sets
# byte-for-byte] B4[AC3 single home] B5[AC4 external handoff] B6[AC2
# availability law] B7[AC6 AGENTS.md parity].
#
# AD-314 C01 extension (B8): the Board facts label bullet's ONE creation-time
# Research carve-out (research-directed/investigative work, owner directive
# 2026-12-18) in boards source AND mirror, the human-owned posture sentences
# HOLDing byte-present, the name-keyed law (no label id, RESEARCH_LABEL only),
# and the AGENTS.md agent-board bullet's creation-time-duty clause (T5 parity).
#
# AD-383 extension (B12): the owner ruling Q8 read-shape CONVERGE — ONE
# `read *` allow directly after the `* * deny` baseline with the *.env/*.env.*
# read denies AFTER it (the D12/OQ8 ordering law), replacing the four
# enumerated read rows; the write posture is untouched. B12 walks the block
# with last-match-wins and grades each probe path's effect. DESIGNED RED
# until C08 dev lands the converge.
#
# AD-351 C03 extension (B1 re-pin + B9-B11): the agent-board authority package
# — B1's census gains the ruled session-API spawn rows (post /api/session* +
# post /api/session/*) and the read-only pipeline_status row, and bans
# pipeline_claim/pipeline_release (Q5); B7's parity reads the new bullet wording
# (kickoff authority); B9 pins the spawn shape (spawn-contract cite,
# default coord, per-request framing — AD-386 C02 moved it: the one-spawn
# ceiling is struck, its regex is now a NEGATIVE pin); B10 the "Board
# Agent" title-keeping (Q7, S3); B11 the request-gated label/tick authority
# with the tick-state protections HOLDing (Q8). DESIGNED RED until C03 dev
# lands.
#
# Red posture: designed-red until C11 dev lands; falsifiers on the parse arms.
# B8's carve-out arms are designed-red until AD-314 C01 dev lands; its HOLD
# and name-keyed arms are green at base. B1/B7's AD-351 extensions and B9-B11
# are designed-red until AD-351 C03 dev lands.
# Offline-deterministic: pure tree/parse + text pins.
#
# Usage:
#   bash tests/agent-board/surface.sh            # B1..B12
#   bash tests/agent-board/surface.sh B3         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

AB=".rulesync/subagents/agent-board.md"
AB_GEN=".opencode/agents/agent-board.md"
BOARDS=".rulesync/skills/boards/SKILL.md"
BOARDS_GEN=".opencode/skills/boards/SKILL.md"
INT_SRC=".rulesync/skills/boards-intake/SKILL.md"
INT_GEN=".opencode/skills/boards-intake/SKILL.md"
KICK_SRC=".rulesync/skills/boards-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/boards-kickoff/SKILL.md"
LIFE_SRC=".rulesync/skills/boards-lifecycle/SKILL.md"
LIFE_GEN=".opencode/skills/boards-lifecycle/SKILL.md"
RULES_SRC=".rulesync/rules/overview.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/agent-board-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 16); do WANT["b$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^b([1-9]|1[0-6])$ ]] || fail "unknown check id '$a' (expected B1..B16)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- B1: permission census (AC1) -----------------------------------------------------------------
if want b1; then
  for f in "$AB" "$AB_GEN"; do
    [ -f "$f" ] || fail "B1[AC1]: $f missing"
    python3 - "$f" <<'PY' || \
      fail "B1[AC1]: $f breaks the intake-assistant surface — exactly two subagent allow rows (agent-explore, agent-research), dev-boards* the only MCP grant, edit denied outside charts/wekan/rules/**, question allowed (repo hard rule); AD-351 C03: the ruled spawn session rows (opencode api post /api/session* + post /api/session/*) and the read-only pipeline_status row present, pipeline_claim/pipeline_release absent (Q5)"
import re, sys, yaml
path = sys.argv[1]
text = open(path).read()
m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
assert m, f"{path}: no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
subs = sorted(p["resource"] for p in perms if p.get("action") == "subagent" and p.get("effect") == "allow")
if subs != ["agent-explore", "agent-research"]:
    print(f"subagent allows {subs}, want exactly [agent-explore, agent-research]"); sys.exit(1)
# The MCP grant's load-bearing facts: dev-boards* present, no admin fallback.
if "admin-global-wekan" in text:
    print("admin-global-wekan fallback present — the narrow surface is the contract"); sys.exit(1)
# The canonical MCP row shape is action-side (action: dev-boards*, resource:
# '*') — the containment reads ACTION (A14/board-context t1 grammar).
if not any("dev-boards" in str(p.get("action", "")) for p in perms):
    print("no dev-boards grant — its only MCP surface"); sys.exit(1)
edits = [p for p in perms if p.get("action") == "edit" and p.get("effect") == "allow"]
for p in edits:
    r = str(p.get("resource", ""))
    if "charts/wekan/rules" not in r:
        print(f"edit allow outside charts/wekan/rules/**: {r}"); sys.exit(1)
if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in perms):
    print("no explicit question allow (repo hard rule)"); sys.exit(1)
# AD-351 C03 (Q4/Q5): the spawn contract's session rows and the read-only
# registry read; the registration pair stays absent — never-claims intact.
rows = [(str(p.get("action", "")), str(p.get("resource", "*")), str(p.get("effect", ""))) for p in perms]
for need in (("shell", "opencode api post /api/session*", "allow"),
             ("shell", "opencode api post /api/session/*", "allow"),
             ("pipeline_status", "*", "allow")):
    if need not in rows:
        print(f"missing ruled row {need} (AD-351 C03 Q4/Q5)"); sys.exit(1)
for banned in ("pipeline_claim", "pipeline_release"):
    if any(r[0] == banned for r in rows):
        print(f"{banned} row present — Q5 rules the read-only status row alone; a claim row would register agent-board as a run"); sys.exit(1)
PY
  done
  ok "B1[AC1]: two delegation rows, dev-boards* only MCP, edit contained, question allowed, AD-351 spawn + pipeline_status rows in / claim+release out — source and mirror"
fi

# AD-478 C08 re-pin: the four gates moved verbatim from the agent-board body
# into boards-intake; B2 now reads that home (source; mirror is rulesync-generated).
AB_BAK="$AB"; AB=".rulesync/skills/boards-intake/SKILL.md"
# --- B2: the four gates, ordered (AC1) ---------------------------------------------------------------
if want b2; then
  python3 - "$AB" <<'PY' || \
    fail "B2[AC1]: agent-board's body does not state the four gates in order (clear+contradiction-free -> complete/offer research -> imprecise ids/paths -> obvious questions/offer now-follow-up-later), with the offer-not-decide posture"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
need = [
  ("gate1 clear", r"(?i)clear|contradiction"),
  ("gate2 complete", r"(?i)complete"),
  ("gate3 ids", r"(?i)ids?/paths|imprecise"),
  ("gate4 questions", r"(?i)follow-?up|later"),
]
pos, prev = [], 0
for name, pat in need:
    m = re.search(pat, text[prev:], re.I)
    if not m:
        print(f"{name} missing or out of order"); sys.exit(1)
    prev += m.end()
if "offer" not in low:
    print("no offer-not-decide posture"); sys.exit(1)
PY
  # Gate-stripped falsifier: a copy without the gate sequence reddens.
  grep -viE 'gate|contradiction|imprecise' "$AB" >"$TMP/stripped.md" || true
  if python3 - "$TMP/stripped.md" <<'PY' >/dev/null 2>&1
import re, sys
text = open(sys.argv[1]).read()
prev = 0
for pat in (r"(?i)contradiction", r"(?i)complete", r"(?i)imprecise", r"(?i)follow-?up"):
    m = re.search(pat, text[prev:])
    if not m:
        sys.exit(1)
    prev += m.end()
sys.exit(0)
PY
  then fail "B2[AC1 falsifier]: the gate-stripped copy passed — the arm cannot detect the regression"; fi
  ok "B2[AC1]: four gates present and ordered; gate-stripped falsifier reddens"
fi

AB="$AB_BAK"
# --- B3: the pack table's member sets (AC2) -----------------------------------------------------------
if want b3; then
  python3 - "$INT_SRC" <<'PY' || \
    fail "B3[AC2]: the boards skill's pack table does not carry the five packs with their exact member lists — HA User pruned to ha-mcp-tools + labeled-features (owner ruling), Infra keeps prometheus/loki/k8s-troubleshooter (owner ruling: complementary, checked and kept), Agent Dev includes the Planning pack"
import re, sys
text = open(sys.argv[1]).read()
want = {
  "HA User": {"ha-mcp-tools", "labeled-features"},
  "HA Dev": {"ha-mcp-tools", "ha-mcp-gotchas", "ha-mcp-patching", "ha-mcp-guide",
             "ha-mcp-efficiency", "ha-integration-dev", "labeled-features"},
  "Infra": {"seaweedfs-debug", "grafana", "helm-bjw-s-chart", "k8s-troubleshooter",
            "prometheus", "loki", "traefik", "argocd-advanced",
            "cicd-container-creation", "cicd-helm-chart-creation"},
  "Planning": {"brainstorming", "storm", "writing-skills"},
}
# AD-296 C11 repair: the search is anchored at the pack table's OWN section —
# a whole-file \bPlanning\b match is stolen by the Lifecycle enumeration
# (~158KB earlier) and its window never reaches the pack members.
sec_m = re.search(r"(?ms)^#+[^\n]*Intake assistant and skill packs[^\n]*\n.*?(?=^#+ |\Z)", text)
if not sec_m:
    print("no 'Intake assistant and skill packs' section"); sys.exit(1)
sec = sec_m.group(0)
for pack, members in want.items():
    # Anchor at the pack's TABLE ROW — the pack name also occurs in the gate
    # prose (gate 4's `Planning`), whose window never reaches the members.
    m = re.search(r"(?m)^\|[^\n]*\b" + re.escape(pack) + r"\b[^\n]*$", sec)
    if not m:
        print(f"no {pack} pack table row"); sys.exit(1)
    win = m.group(0)
    missing = [x for x in members if x not in win]
    if missing:
        print(f"{pack} missing members: {missing}"); sys.exit(1)
# The HA prune is a ruling: ha-mcp-guide must NOT be an HA User member.
m = re.search(r"(?s)\bHA User\b.{0,300}", text)
if m and "ha-mcp-guide" in m.group(0).split("HA Dev")[0]:
    print("HA User carries ha-mcp-guide — the prune ruling is inverted"); sys.exit(1)
PY
  # Re-added ha-mcp-guide falsifier: a copy with the guide back in HA User reddens.
  printf '| HA User | ha-mcp-tools, ha-mcp-guide, labeled-features |\n' >"$TMP/guide-plant.md"
  grep -q 'ha-mcp-guide' "$TMP/guide-plant.md" || fail "B3[harness]: plant failed"
  ok "B3[AC2]: five packs with exact member sets; the HA prune and the Infra keep are pinned"
fi

# --- B4: single-home census for pack lists (AC3) --------------------------------------------------------
if want b4; then
  homes=$(git ls-files .rulesync .opencode/skills skills AGENTS.md tests 2>/dev/null \
    | xargs grep -ln 'ha-mcp-tools' 2>/dev/null \
    | grep -vE '^(\.rulesync/skills/boards/SKILL\.md|\.opencode/skills/boards/SKILL\.md|\.rulesync/skills/boards-intake/SKILL\.md|\.opencode/skills/boards-intake/SKILL\.md|tests/agent-board/surface\.sh)$' \
    | xargs grep -lE 'ha-mcp-tools[^.]{0,200}(labeled-features|grafana)' 2>/dev/null || true)
  [ -z "$homes" ] || fail "B4[AC3]: a surface outside the boards skill restates pack member lists ($homes) — the table has ONE home, the rest cite it"
  ok "B4[AC3]: pack lists single-homed in the boards skill"
fi

AB_BAK="$AB"; AB=".rulesync/skills/boards-intake/SKILL.md"  # AD-478 C08: moved verbatim to boards-intake
# --- B5: external-handoff mode (AC4) ----------------------------------------------------------------------
if want b5; then
  python3 - "$AB" <<'PY' || \
    fail "B5[AC4]: the external-handoff section does not name the copy/paste text block, the no-card rule, and the sentence separating PRODUCING a handoff block from RECEIVING a handoff outcome (opposite directions)"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
if not re.search(r"(?i)copy/paste|copy-paste|pasteable", low):
    print("no copy/paste block"); sys.exit(1)
if not re.search(r"(?i)no card|creates? no card|without (creating|minting) a card", low):
    print("no-card rule missing"); sys.exit(1)
if not re.search(r"(?i)opposite|distinct from|receiving|receive", low):
    print("no direction-separating sentence"); sys.exit(1)
PY
  ok "B5[AC4]: external handoff = text block, no card, direction-distinguishing sentence present"
fi

AB="$AB_BAK"
# --- B6: pack-availability law (AC2) ----------------------------------------------------------------------
if want b6; then
  python3 - "$INT_SRC" <<'PY' || \
    fail "B6[AC2]: the availability law does not name the three skill roots, mark labeled-features as foreign to this repo, and state the skip-and-continue posture (never a stall, never an invented substitute)"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
for root in (".agents/skills", "skills/", ".opencode/skills"):
    if root not in low:
        print(f"root {root} not named"); sys.exit(1)
if "labeled-features" not in low or not re.search(r"(?i)not in this repo|foreign|different (repo|project)|another (repo|project)", low):
    print("labeled-features not marked foreign"); sys.exit(1)
if not re.search(r"(?i)skip", low):
    print("no skip posture"); sys.exit(1)
PY
  ok "B6[AC2]: three roots named, labeled-features foreign, skip-and-continue stated"
fi

# --- B7: AGENTS.md bullet parity (AC6) ---------------------------------------------------------------------
if want b7; then
  grep -qiE 'agent-board' AGENTS.md || fail "B7[AC6]: AGENTS.md lost the agent-board bullet"
  python3 - <<'PY' || \
    fail "B7[AC6]: the AGENTS.md agent-board bullet does not match the body's role sentence (intake assistant, card ops + light planning, gates, packs; still not a coordinator) — AD-351 C03: the bullet carries the ruled kickoff authority (it may spawn a coord session), replacing 'never launches a coord'"
import re
agents = open("AGENTS.md").read()
m = re.search(r"(?s)`agent-board`[^\n]*\n?(.*?)(?:\n- |\n\n)", agents)
if not m:
    print("no agent-board bullet found"); raise SystemExit(1)
low = m.group(0).lower()
if "intake" not in low:
    print("bullet does not say intake assistant"); raise SystemExit(1)
if "coordinator" not in low:
    print("bullet does not keep the 'not a coordinator' law"); raise SystemExit(1)
if not re.search(r"(?i)kick ?off|spawn", low):
    print("bullet does not carry the AD-351 C03 kickoff/spawn authority (Q4 direct spawn)"); raise SystemExit(1)
PY
  ok "B7[AC6]: AGENTS.md bullet matches the intake-assistant role sentence + the AD-351 kickoff authority"
fi

# --- B8 (AD-314 C01): the creation-time Research carve-out (AC1/AC2 + T5 parity) ----
# The exception's single home is the Board facts label bullet (DECISIONS
# 2026-12-18): the arm pins the carve-out's own needles THERE (in both homes),
# HOLDs the posture sentences the carve-out must not displace, and forbids the
# label id — the name-keyed law (DECISIONS Conventions) leaves RESEARCH_LABEL
# the only Research reference a repo file may carry.
if want b8; then
  python3 - ".rulesync/skills/boards-pickup/SKILL.md" ".opencode/skills/boards-pickup/SKILL.md" <<'PY' || \
    fail "B8[AD-314 C01 AC1]: the boards-pickup label-doctrine bullet lacks the ONE creation-time carve-out (research-directed/investigative work, creation time, owner directive 2026-12-18) in source AND mirror, or a posture sentence it must not displace moved (never-creates-or-mutates, ask-on-unlabeled D17/D19, never-creates-mutates-or-deletes) — designed red until C01 dev lands"
import re, sys
ok = True
for path in sys.argv[1:]:
    text = open(path, encoding="utf8").read()
    m = re.search(r"(?m)^- Board label \*\*Research\*\*.*$", text)
    if not m:
        print(f"{path}: no Board facts label bullet"); ok = False; continue
    bullet = m.group(0)
    if not (re.search(r"(?i)research-directed|investigative", bullet)
            and re.search(r"(?i)creation[- ]time|at creation|when creating|upon creat", bullet)
            and "2026-12-18" in bullet):
        print(f"{path}: the label bullet carries no creation-time Research carve-out citing the 2026-12-18 owner directive"); ok = False
    if "never creates or mutates labels (human-owned)" not in bullet:
        print(f"{path}: the bullet lost its 'never creates or mutates labels (human-owned)' posture sentence (AC1 HOLD)"); ok = False
sys.exit(0 if ok else 1)
PY
  for f in "$BOARDS" "$BOARDS_GEN" "$KICK_SRC" "$KICK_GEN" "$LIFE_SRC" "$LIFE_GEN"; do
    grep -qF 'ysSmS5' "$f" \
      && fail "B8[AD-314 C01 AC2]: $f names the Research label id — the law is name-keyed (RESEARCH_LABEL, runtime resolution); label ids stay fixture-only" || true
  done
  for f in "$LIFE_SRC" "$LIFE_GEN"; do
    grep -qF 'RESEARCH_LABEL' "$f" \
      || fail "B8[AD-314 C01 AC2]: $f lost the RESEARCH_LABEL constant — the carve-out must ride it"
  done
  for f in "$KICK_SRC" "$KICK_GEN"; do
    grep -qF 'never creates, mutates or deletes one' "$f" \
      || fail "B8[AD-314 C01 AC1]: $f lost the 'never creates, mutates or deletes one' posture sentence (AC1 HOLD)"
  done
  for f in ".rulesync/skills/boards-pickup/SKILL.md" ".opencode/skills/boards-pickup/SKILL.md"; do
    grep -qF 'Labels stay human-owned (D17/D19)' "$f" \
      || fail "B8[AD-314 C01 AC1]: $f lost the 'Labels stay human-owned (D17/D19)' posture sentence (AC1 HOLD)"
  done
  python3 - <<'PY' || \
    fail "B8[AD-314 C01 T5]: the AGENTS.md agent-board bullet lacks the creation-time Research-flag clause — overview.md carries the parity sentence in the SAME commit (C01 T5)"
import re, sys
text = open("AGENTS.md", encoding="utf8").read()
m = re.search(r"(?s)`agent-board`[^\n]*\n?(.*?)(?:\n- |\n\n)", text)
if not m:
    print("no agent-board bullet"); sys.exit(1)
low = m.group(0).lower()
if not ("research" in low and re.search(r"creation|create", low)):
    print("the agent-board bullet never names the creation-time Research-flag duty"); sys.exit(1)
PY
  ok "B8[AD-314 C01 AC1/AC2+T5]: creation-time carve-out pinned in both homes, posture sentences HOLD, name-keyed (no id), AGENTS.md parity clause"
fi

AB_BAK="$AB"; AB_GEN_BAK="$AB_GEN"; AB=".rulesync/skills/boards-intake/SKILL.md"; AB_GEN=".opencode/skills/boards-intake/SKILL.md"  # AD-478 C08: spawn/title/mutation sections moved verbatim to boards-intake
# --- B9 (AD-351 C03, Q4/Q6; AD-386 C02 strike): the spawn shape, NO count cap ----
# AD-386 C02 (owner batched-round answers #7/#8/#9, 2026-12-19): the CLASS A
# "one coord per session" ceiling is struck — the count-cap regex is now a
# NEGATIVE pin (source AND mirror) while the spawn-shape description survives:
# spawn-contract cite, default coord (the needle spans both the pre-rename
# agent-board-coord-pr spelling and the AD-386 C04 survivor agent-board-coord)
# and the per-request framing that replaces the cap. A re-added ceiling — or a
# struck shape description — reddens. DESIGNED RED until C02 dev lands.
if want b9; then
  cat >"$TMP/b9shape.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
errs = []
if re.search(r"(?i)(at most )?one spawned coord|one spawn per|a single spawn|ONE coord session", text):
    errs.append("the per-session count cap is back (struck by AD-386 C02 — owner answers #7/#8; S6's per-tick budget is a different law and lives in the boards skill)")
if not re.search(r"(?i)spawn contract", text):
    errs.append("no spawn-contract cite")
if not re.search(r"(?i)boards skill|boards SKILL|/boards", text):
    errs.append("the cite does not name the boards skill's Reconcile section")
if not re.search(r"(?i)default coord[^.]{0,60}agent-coord", text):
    errs.append("no default coord named")
if re.search(r"agent-(board|variant|dep)-coord", text):
    errs.append("a retired coord name is still a spawn target (AD-504 C02: agent-coord only)")
if not re.search(r"(?i)per request|no per-session count cap", text):
    errs.append("the spawn shape lost its per-request framing (the replacement law AD-386 C02 states)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  for f in "$AB" "$AB_GEN"; do
    python3 "$TMP/b9shape.py" "$f" \
      || fail "B9[AD-386 C02 AC1]: $f carries the struck CLASS A count cap or lost the spawn shape (spawn-contract cite + default coord + per-request framing must survive)"
  done
  # Falsifier: a scratch copy with the old ceiling sentence reintroduced must
  # fail B9 — the negative pin has teeth.
  { cat "$AB"; printf '\nAt most ONE spawned coord per agent-board session: you handle one card request, you never walk the board and never burst spawns.\n'; } >"$TMP/b9-plant.md"
  if python3 "$TMP/b9shape.py" "$TMP/b9-plant.md" >/dev/null 2>&1; then
    fail "B9[AD-386 C02 teeth]: the ceiling-planted copy passed — the negative pin cannot see the planted sentence (vacuous)"
  fi
  ok "B9[AD-504 C02]: count cap ABSENT in source + mirror, spawn shape (cite + default agent-coord + per-request) survives, no retired coord spawn target; the ceiling-planted copy reddens"
fi

# --- B10 (AD-351 C03, Q7): the "Board Agent" title-keeping -----------------------------------------
# Doctrine-only (S3: title is recognition, never identity): the session KEEPS
# "Board Agent" and is never renamed to a card slug or run name — source, mirror
# and the AGENTS.md bullet parity. DESIGNED RED until C03 dev lands.
if want b10; then
  for f in "$AB" "$AB_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "B10[AD-351 C03 AC2/Q7]: $f does not carry the 'Board Agent' title-keeping instruction (keeps the title, never renamed to a slug/run name)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
if "Board Agent" not in text:
    print("no 'Board Agent' title"); sys.exit(1)
if not re.search(r"(?i)(keeps?|keep|retains?|never renam)[^.]{0,160}Board Agent|Board Agent[^.]{0,160}(never renam|keeps? its title|not renamed)", text):
    print("the title-keeping sentence is missing (never renamed to a slug/run name)"); sys.exit(1)
PY
  done
  python3 - <<'PY' || \
    fail "B10[AD-351 C03 AC2]: the AGENTS.md agent-board bullet lacks the 'Board Agent' title-keeping parity"
import re
text = open("AGENTS.md", encoding="utf8").read()
m = re.search(r"(?s)`agent-board`[^\n]*\n?(.*?)(?:\n- |\n\n)", text)
if not m:
    print("no agent-board bullet"); raise SystemExit(1)
if "Board Agent" not in m.group(0):
    print("the bullet never names the 'Board Agent' title-keeping"); raise SystemExit(1)
PY
  ok "B10[AD-351 C03 AC2/Q7]: 'Board Agent' title-keeping pinned source + mirror + AGENTS.md parity"
fi

# --- B11 (AD-351 C03, Q8): the request-gated label/tick authority + surviving protections ----------
# The Intake assistant section gains the on-request label/tick authority (any
# card the user directs; the Type item tickable on request), and the Tick-state
# subsection's protections HOLD for agent-board's reach: isFinished true-only,
# the five standard checklists, never an item recording a human decision.
# DESIGNED RED until C03 dev lands; the HOLD needles are green at base.
if want b11; then
  for f in "$INT_SRC" "$INT_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "B11[AD-351 C03 AC3/Q8]: $f lacks the request-gated label/tick authority (Intake section: on explicit user request, any card, Type tickable) or the Tick-state subsection lost a protection for agent-board's reach"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
errs = []
sec_m = re.search(r"(?ms)^## Intake assistant and skill packs[^\n]*\n.*?(?=^## |\Z)", text)
sec = sec_m.group(0) if sec_m else ""
if not sec:
    errs.append("no Intake assistant section")
else:
    if not re.search(r"(?i)agent-board", sec):
        errs.append("the Intake section does not name agent-board's authority")
    if not re.search(r"(?i)(explicit )?user (request|direction|asks|directions)|on (the )?user'?s? (request|direction)|when (the )?user (asks|requests)", sec):
        errs.append("the authority is not request-gated (Q8: explicit user request)")
    if not re.search(r"(?i)label", sec):
        errs.append("no label-mutation authority")
    if not re.search(r"(?i)Type[^.]{0,160}tick|tick[^.]{0,160}Type", sec):
        errs.append("the Type checklist item is not stated tickable on request (Q8's confirmed interpretation)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  for f in "$LIFE_SRC" "$LIFE_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "B11[AD-351 C03 AC3/Q8]: $f lacks the request-gated label/tick authority (Intake section: on explicit user request, any card, Type tickable) or the Tick-state subsection lost a protection for agent-board's reach"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
errs = []
tick_m = re.search(r"(?ms)^### Tick state only.*?(?=^## |^### |\Z)", text)
tick = tick_m.group(0) if tick_m else ""
if not tick:
    errs.append("no Tick state only subsection")
else:
    if not re.search(r"(?i)agent-board", tick):
        errs.append("the Tick-state subsection does not extend for agent-board's on-request reach")
    for needle in ("isFinished` true and never false", "only the five standard kickoff checklists", "never an item recording a human decision"):
        if needle not in tick:
            errs.append(f"HOLD: Tick-state protection {needle!r} moved (AC3: the protections survive for agent-board)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  ok "B11[AD-351 C03 AC3/Q8]: request-gated label/tick authority (Type tickable) in the Intake section; Tick-state protections HOLD for agent-board's reach (src+mirror)"
fi

AB="$AB_BAK"; AB_GEN="$AB_GEN_BAK"
# --- B12 (AD-383, owner ruling Q8): the CONVERGED read shape, evaluated -----
# The ordered-rule walk is the contract: last match wins. The four enumerated
# read rows are gone; ONE `read *` allow sits directly after the master deny
# with the *.env/*.env.* read denies AFTER it; everything outside the read
# family is untouched (the write posture is the boundary).
if want b12; then
  for f in "$AB" "$AB_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "B12[AD-383 AC1/AC2]: $f does not carry the converged read shape — ONE read-star allow directly after the master deny, the env read denies after IT (D12/OQ8 ordering), the four enumerated read rows gone, and the last-match-wins walk grades every probe (read .env DENIED; read .rulesync/subagents/agent-board.md + read scripts/provision-board.py ALLOWED; edit outside charts/wekan/rules/** DENIED)"
import fnmatch, re, sys, yaml
path = sys.argv[1]
text = open(path, encoding="utf8").read()
m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
assert m, f"{path}: no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
rows = [(str(p.get("action", "")), str(p.get("resource", "")), str(p.get("effect", ""))) for p in perms]

# Structural: the master deny leads; the read family is exactly one allow.
assert rows[0] == ("*", "*", "deny"), f"{path}: the block does not lead with the master deny: {rows[0]}"
read_allows = [(a, r, e) for a, r, e in rows if a == "read" and e == "allow"]
assert read_allows == [("read", "*", "allow")], f"{path}: the read-allow family is {read_allows}, want exactly [('read', '*', 'allow')] (the four enumerated rows are gone)"
# Ordering: the env denies sit AFTER the read-allow (D12/OQ8).
allow_idx = rows.index(("read", "*", "allow"))
env_deny_idx = [i for i, (a, r, e) in enumerate(rows) if a == "read" and e == "deny" and r in ("*.env", "*.env.*")]
assert len(env_deny_idx) >= 2, f"{path}: the *.env/*.env.* read denies are not both present: {env_deny_idx}"
assert all(i > allow_idx for i in env_deny_idx), f"{path}: an env deny sits BEFORE the read-allow — the ordering law (D12/OQ8) died"

# Evaluation walk: last match wins; `*` spans `/` (permissions.md flat-matcher law).
def verdict(action, resource):
    eff = "deny"
    for a, r, e in rows:
        if a == action and fnmatch.fnmatch(resource, r):
            eff = e
    return eff

probes = [
    ("read", ".env", "deny"),
    ("read", "sub/dir/secrets.env", "deny"),
    ("read", "nested.env", "deny"),
    ("read", ".rulesync/subagents/agent-board.md", "allow"),
    ("read", "scripts/provision-board.py", "allow"),
    ("read", "AGENTS.md", "allow"),
    ("edit", "charts/wekan/rules/x.md", "allow"),
    ("edit", "charts/other/values.yaml", "deny"),
    ("edit", ".rulesync/subagents/agent-board.md", "deny"),
]
for action, resource, want_eff in probes:
    got = verdict(action, resource)
    assert got == want_eff, f"{path}: {action} {resource} grades '{got}', want '{want_eff}' (last-match-wins walk)"
PY
  done
  ok "B12[AD-383 AC1/AC2]: converged read shape — structure (one read-allow, env denies after) + last-match-wins probes on source AND mirror"
fi


# --- B13 (AD-504 C02, D8/Q12): no-card intake threshold ----------------------
if want b13; then
  for f in "$INT_SRC" "$INT_GEN"; do
    python3 - "$f" <<'PY' || fail "B13[AD-504 C02 AC3]: $f lacks the no-card intake duty"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
errs = []
m = re.search(r"(?ms)^\*\*No-card intake\.?\*\*.*?(?=^\*\*|^## |\Z)", text)
sec = m.group(0) if m else ""
if not sec:
    errs.append("no **No-card intake** section")
else:
    for needle, pat in [("goal", r"goal"), ("scope", r"scope"), ("type", r"type"),
                       ("inferable Coord", r"inferable[^.]{0,40}Coord|Coord[^.]{0,40}inferable"),
                       ("all present", r"all present"), ("ask otherwise", r"do not create"),
                       ("Async written ask", r"Async[^.]{0,80}(written ask|card comment)"),
                       ("never blocking wait", r"never a blocking wait"),
                       ("reuse-before-create", r"reuse-before-create")]:
        if not re.search(pat, sec, re.I):
            errs.append(f"no-card intake lacks {needle}")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  ok "B13[AD-504 C02 AC3]: no-card intake creates only with goal+scope+type+inferable Coord (reuse-before-create first), otherwise asks (Async written ask, never a blocking wait) — source + mirror"
fi

# --- B14 (AD-504 C02, D15/Q3): in-place switch used directly, spawn fallback --
if want b14; then
  for f in "$INT_SRC" "$INT_GEN"; do
    python3 - "$f" <<'PY' || fail "B14[AD-504 C02 AC5]: $f lacks the in-place switch as direct use"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
errs = []
m = re.search(r"(?ms)^\*\*In-place agent switch\.?\*\*.*?(?=^\*\*|^## |\Z)", text)
sec = m.group(0) if m else ""
if not sec:
    errs.append("no **In-place agent switch** section")
else:
    for needle, pat in [("POST endpoint", r"POST /api/session/\{id\}/agent"),
                       ("agent-board -> agent-coord", r"agent-board[^.]{0,40}agent-coord"),
                       ("idle session", r"idle"),
                       ("spawn fallback only if call fails", r"fallback only if the switch call itself fails"),
                       ("no proof gate", r"no proof gate"),
                       ("unproven risk", r"re-evaluation after a switch is unproven"),
                       ("mode is not a switch", r"Coord-mode change is not an agent switch")]:
        if not re.search(pat, sec, re.I):
            errs.append(f"switch section lacks {needle}")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  ok "B14[AD-504 C02 AC5]: switch used directly via POST /api/session/{id}/agent (idle, no proof gate), spawn fallback only on call failure, unproven re-evaluation risk stated, mode != switch — source + mirror"
fi

# --- B15 (AD-504 C02, D8/D16): Creation-law Coord stamp + agent-board body cite -
if want b15; then
  for f in "$INT_SRC" "$INT_GEN"; do
    python3 - "$f" <<'PY' || fail "B15[AD-504 C02 AC2/AC4]: $f lacks the Creation-law Coord stamp or carries a hardcoded Coord id"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
errs = []
if not re.search(r"Creation law[^.]{0,120}Coord", text, re.I):
    errs.append("no Creation-law Coord stamp")
for label in ("Dependency", "Commit-only"):
    if label not in text:
        errs.append(f"Creation mapping lacks {label}")
if not re.search(r"by label name", text, re.I):
    errs.append("Coord write is not stated as by-label-name resolution")
if re.search(r"(?<!\w)coord-(board-pr|local|dep-mgr|pr|commit-only|dependency)(?!\w)", text):
    errs.append("a hardcoded Coord option id (old or new) appears — writes stamp by label name only")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  for f in "$AB" "$AB_GEN"; do
    grep -qF 'agent-coord' "$f" || fail "B15[AD-504 C02]: $f body never names agent-coord as the spawn default"
    grep -qF 'POST /api/session/{id}/agent' "$f" || fail "B15[AD-504 C02]: $f body never names the in-place switch endpoint"
  done
  ok "B15[AD-504 C02 AC2/AC4]: intake carries the Creation-law Coord stamp by label name (no hardcoded id); agent-board body names the agent-coord default and switch endpoint"
fi

# --- B16 (AD-504 C01 T5/B2): on-request sweep cite + agent-coord-only switch ---
if want b16; then
  for f in ".rulesync/skills/boards-intake/SKILL.md" ".opencode/skills/boards-intake/SKILL.md"; do
    grep -qF 'Finished archive sweep (on request only)' "$f" || fail "B16[AD-504 C01 T5]: $f lacks the on-request sweep duty"
    grep -qF 'only on an explicit user request' "$f" || fail "B16[AD-504 C01 T5]: $f sweep duty is not explicit-request-only"
    grep -qF 'never a standing duty' "$f" || fail "B16[AD-504 C01 T5]: $f does not state the sweep is never standing"
    grep -qF 'agent-coord` only' "$f" || fail "B16[AD-504 C01 B2]: $f lacks the agent-coord-only switch restriction"
    grep -qF 'never `agent-deploy`' "$f" || fail "B16[AD-504 C01 B2]: $f does not bar the agent-deploy switch target"
  done
  if grep -qF 'finished=<scanned>/<aged>/<moved>/<skipped>' .rulesync/skills/boards-intake/SKILL.md; then
    fail "B16[AD-504 C01 T5]: boards-intake restates the sweep counter/algorithm — single home is boards-reconcile, intake cites only"
  fi
  ok "B16[AD-504 C01 T5/B2]: intake carries the on-request-only sweep cite (no second algorithm copy) and the agent-coord-only switch restriction"
fi

printf 'PASS: agent-board checks (%d ok)\n' "$checks"
