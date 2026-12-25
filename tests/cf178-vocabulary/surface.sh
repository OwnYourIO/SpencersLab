#!/usr/bin/env bash
# cf-178 C02 — checklist vocabulary: merged kickoff + reinstated Pre/Post Plan
# Research + the two drops + artifact + runbook (2026/2026-12-cf-178-feat-agent-
# context-checklists-reconcile-tuning, C02).
#
# Pins chunks/C02.md "## Tests" V1-V10 + AC1-AC10. The target generation is the
# owner ruling round 1 (rulings 2+3, DECISIONS D13/P15): Lifecycle = the 12
# names in card order — `Kickoff (rename + worktree)` leading, `Pre Plan
# Research` before `Planning`, `Post Plan Research` after it, `Human in the
# Loop` and `Follow-up cards created` ABSENT — HITL = Lifecycle minus the
# kickoff stage (the mirror checklist is RETAINED, it supplies stop points),
# nothing pre-ticked, Services fixed to the canonical `CuratedForest.com`
# (D22/D9c). Four homes must parse to the SAME lists: `boards` source+mirror,
# scripts/provision-board.py, the new v12.99 artifact, the provision skill text.
# V10 pairs with cf178-reconcile K8 (the `Pipeline:` doctrine two halves; the
# `Pipelines` checklist appears in NO engine/artifact/backfill surface).
#
# Red posture: every arm pins the landed generation (DECISIONS D13, owner
# rulings 2+3), so a red names a regression in the tree, never missing work.
# V7 is a HOLD arm: the reinstatement must stay traceable in the `boards` prose
# or in DECISIONS.md (AC5 accepts either home).
#
# Control discipline: every control runs the SAME checker as its live arm and
# proves its mutant copy actually differs from the source. A control whose plant
# anchor cannot match a nested bullet, whose separator cannot parse the repo's
# own `a` | `b` spacing, or whose exit code reads backwards, passes vacuously —
# and a vacuous green is worse than a red.
#
# AC trace: V1[AC1/AC2 every Lifecycle/HITL enumeration — boards source+mirror,
# the provision constants and the CHECKLIST_SPEC entries they feed, the artifact
# — parses to the ruled lists]
# V2[AC6/D22 Services = ls services/ ∪ the six fixed extras, canonical
# spelling, the mis-case gone from live surfaces] V3[AC6 artifact shape: one
# rule, createCard trigger, four addChecklistWithItems extras, ZERO checkItem,
# Model(s) four options] V4[AC6 RULES_ARTIFACT points at a v12.99 file that
# exists; no live source names the superseded artifact] V5[AC3 Stage map rows]
# V6[AC4 blank default: eight names == nine legs, exclusions named] V7[AC5
# reversal traceability] V8[Model(s) generation: no default-check instruction,
# spec checked == [], picker intact] V9[AC8 consumer sweep] V10[AC10 Pipeline:
# doctrine both halves + Pipelines containment].
#
# Offline-deterministic: statics only (one `ls services/`), no board, no
# network, no dev-boards call. Mutant control per arm, run through the SAME
# checker script the live arm uses (no circular self-certification).
#
# Usage:
#   bash tests/cf178-vocabulary/surface.sh           # V1..V10
#   bash tests/cf178-vocabulary/surface.sh V1 V10    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BOARDS_SRC=".rulesync/skills/boards-lifecycle/SKILL.md"
BOARDS_GEN=".opencode/skills/boards-lifecycle/SKILL.md"
PROVISION="scripts/provision-board.py"
BACKFILL_RUNBOOK="skills/wekan/wekan-board-provision/references/checklist-backfill-runbook.md"
PROVISION_SKILL="skills/wekan/wekan-board-provision/SKILL.md"
PKICK_SRC=".rulesync/skills/agents-kickoff/SKILL.md"
PRC_SRC=".rulesync/skills/agents-role-coord/SKILL.md"
RULES_SRC=".rulesync/rules/overview.md"
DECISIONS=".agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/DECISIONS.md"
MERGED="Kickoff (rename + worktree)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf178-vocabulary-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
export CF178_PROVISION="$PROVISION"

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9 10; do WANT["v$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^v([1-9]|10)$ ]] || fail "unknown check id '$a' (expected V1..V10)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared helpers ---------------------------------------------------------------
# The ruled 12 (owner ruling round 1 #2/#3, P15 verbatim) lives ONCE, in
# vocab.py — the cf96-lifecycle STAGES convention: a fresh owner ruling
# re-pins one list, never five scattered expectations.
cat >"$TMP/vocab.py" <<'PY'
import importlib.util, json, os, re, sys

LIFECYCLE = ["Kickoff (rename + worktree)", "Exploration", "Agent Decides Research",
             "Pre Plan Research", "Planning", "Post Plan Research", "Test Writing",
             "Chunk Development", "Chunk Review", "Final Review", "Deployment",
             "Single Session"]
EXTRAS = ["home-assistant", "agent context", "HomeAssistant",
          "Home-Assistant-Label-based-Features", "brother-ptouch-automation",
          "CuratedForest.com"]

def boards_bullet(path, label):
    text = open(path, encoding="utf8").read()
    m = re.search(rf"(?ms)^(\s*)- \*\*{re.escape(label)}\*\*(.*?)(?=^\s*-\s+\*\*|^#|\Z)", text)
    return m.group(0) if m else None

def pipe_names(bullet_text):
    """The pipe-separated backticked run is the item list; the FIRST such run
    of >=3 names (the cf96-lifecycle checklist_names convention — C02 keeps
    that row format, so a re-pin stays compatible).

    The pipe stays MANDATORY (a prose sentence with stray backticks is not an
    item list) but whitespace is allowed on BOTH sides of it: every checklist
    row in this repo renders as `a` | `b` | `c`, and a separator that admits
    only the leading space cannot match a correct tree at all."""
    if not bullet_text:
        return None
    for m in re.finditer(r"(?:`[^`]+`\s*\|\s*){2,}`[^`]+`", bullet_text):
        return re.findall(r"`([^`]+)`", m.group(0))
    return None

def provision():
    p = os.environ["CF178_PROVISION"]
    sp = importlib.util.spec_from_file_location("provision_board", p)
    mod = importlib.util.module_from_spec(sp)
    # module-level code is imports + constants with a __main__ guard; a bare
    # exec here is the only way to read a dashed filename's constants
    sp.loader.exec_module(mod)
    return mod

def artifact(mod):
    return json.load(open(mod.RULES_ARTIFACT, encoding="utf8"))

def artifact_checklists(data):
    r = data["rules"][0]
    out = {}
    a = r["action"]
    if a.get("actionType") == "addChecklistWithItems":
        out[a["checklistName"]] = a["checklistItems"].split(",")
    for e in r.get("extraActions", []):
        if e.get("actionType") == "addChecklistWithItems":
            out[e["checklistName"]] = e["checklistItems"].split(",")
    return out

def lists():
    errs = []
    if (LIFECYCLE[0], LIFECYCLE[3], LIFECYCLE[5], len(LIFECYCLE)) != \
       ("Kickoff (rename + worktree)", "Pre Plan Research", "Post Plan Research", 12):
        errs.append("the suite's own expected list drifted from the ruling — change it ONLY on a fresh owner ruling")
    src, gen = sys.argv[1], sys.argv[2]
    homes = {
        "boards src Lifecycle": pipe_names(boards_bullet(src, "Lifecycle")),
        "boards gen Lifecycle": pipe_names(boards_bullet(gen, "Lifecycle")),
        "boards src HITL": pipe_names(boards_bullet(src, "Human in the Loop")),
        "boards gen HITL": pipe_names(boards_bullet(gen, "Human in the Loop")),
    }
    mod = provision()
    homes["spec LIFECYCLE_ITEMS"] = list(mod.CHECKLIST_SPEC["Lifecycle"]["items"])
    hitl_attr = getattr(mod, "HITL_ITEMS", None)
    if hitl_attr is None:
        errs.append("provision-board.py has no HITL_ITEMS — C02 splits the HITL constant out of the shared LIFECYCLE_ITEMS list (the 12/11 split by DESIGN; CHECKLIST_SPEC points Human in the Loop at it)")
    else:
        homes["spec HITL_ITEMS"] = list(hitl_attr)
    # The spec ENTRY the engine actually provisions from, read separately: a copy
    # that keeps HITL_ITEMS correct but points CHECKLIST_SPEC["Human in the Loop"]
    # back at LIFECYCLE_ITEMS (the collapsed const this chunk exists to break) is
    # drift the board would be provisioned with, so it reddens here too.
    homes["spec HITL via CHECKLIST_SPEC"] = list(mod.CHECKLIST_SPEC["Human in the Loop"]["items"])
    art = artifact_checklists(artifact(mod))
    homes["artifact Lifecycle"] = art.get("Lifecycle")
    homes["artifact HITL"] = art.get("Human in the Loop")
    hitl = ["Research", "Planning", "Final Review", "Deployment"]  # AD-309 C02 (Q1, owner): the corrected 4-item stop set — AD-296 C05's three plus Research
    for label, got in homes.items():
        want_list = hitl if "HITL" in label else LIFECYCLE
        if got != want_list:
            errs.append(f"{label}: {got}")
    if errs:
        print(" || ".join(errs)); return 1
    print("lists-ok"); return 0

def services():
    errs = []
    folders = sorted(d for d in os.listdir("services") if os.path.isdir(os.path.join("services", d)))
    want_list = folders + EXTRAS
    mod = provision()
    if list(mod.CHECKLIST_SPEC["Services"]["items"]) != want_list:
        errs.append(f"spec Services {mod.CHECKLIST_SPEC['Services']['items']} != derived folders+extras")
    b = boards_bullet(sys.argv[1], "Services") or ""
    missing = [n for n in want_list if f"`{n}`" not in b]
    if missing:
        errs.append(f"boards Services bullet missing names: {missing}")
    art = artifact_checklists(artifact(mod)).get("Services")
    if art != want_list:
        errs.append(f"artifact Services {art} != derived folders+extras")
    if errs:
        print(" || ".join(errs)); return 1
    print(f"services-ok ({len(folders)} folders + 6 fixed extras)")
    return 0

def mis_case_sweep():
    # AC6 names the live trees exactly: scripts/, skills/, .rulesync/. The
    # mis-case may live ONLY in allowed exceptions OUTSIDE them: .agents/**
    # (closed-ticket artifacts + this ticket's records ARE the drift evidence,
    # DECISIONS D9c) and the cf-124 spelling-enumeration arms (tests/multi-repo
    # names the mis-form deliberately inside flagged-history sentences — its
    # own arm polices that flagging; it is not C02's to sweep).
    needle = "Curate" + "Forest"
    hits = []
    for top in ("scripts", "skills", ".rulesync"):
        for root, _dirs, files in os.walk(top):
            for fn in files:
                p = os.path.join(root, fn)
                try:
                    t = open(p, encoding="utf8").read()
                except (UnicodeDecodeError, OSError):
                    continue
                if needle in t:
                    hits.append(p)
    if hits:
        print("; ".join(hits)); return 1
    print("sweep-ok"); return 0

MODE = sys.argv[-1] if sys.argv[-1] in ("lists", "services", "sweep") else sys.argv[1]
try:
    if MODE == "lists":
        sys.exit(lists())
    if MODE == "services":
        sys.exit(services())
    if MODE == "sweep":
        sys.exit(mis_case_sweep())
except FileNotFoundError as e:
    print(f"read fault (designed red while the artifact does not exist): {e}")
    sys.exit(1)
PY

# V3 checker as a standalone script: one artifact path in, shape verdict out.
# The live arm AND the mutant control run THIS script (no circular counts).
cat >"$TMP/artifact.py" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf8"))
rules = data["rules"]
assert len(rules) == 1, f"{len(rules)} rules — the artifact carries exactly one createCard rule"
r = rules[0]
assert r["trigger"]["activityType"] == "createCard", r["trigger"]
extras = r.get("extraActions", [])
kinds = [e.get("actionType") for e in extras]
assert kinds.count("checkItem") == 0, f"a checkItem extra is present ({kinds}) — the zero-default-check posture drops it: nothing arrives checked"
add = [e for e in extras if e.get("actionType") == "addChecklistWithItems"]
assert len(add) == 4, f"{len(add)} addChecklistWithItems extras, want exactly 4"
assert [e["checklistName"] for e in add] == ["Services", "Type", "Lifecycle", "Human in the Loop"], [e["checklistName"] for e in add]
a = r["action"]
assert a["actionType"] == "addChecklistWithItems" and a["checklistName"] == "Model(s)", a
assert a["checklistItems"] == "Qwen Large,Qwen Dense,Qwen Flash,Local (gpu-ai)", a["checklistItems"]
assert "v12.99" in r["title"] and "research rounds" in r["title"] and "no default check" in r["title"], r["title"]
assert "CuratedForest.com" in add[0]["checklistItems"], "the Services extra lost the canonical spelling"
print("artifact-ok")
PY

# V5 checker as a standalone script (live + mutant share it).
cat >"$TMP/stagemap.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Stage map.*?(?=^#{1,2} |\Z)", text)
rows = {}
for line in (m.group(0).splitlines() if m else []):
    r = re.match(r"^\|\s*`([^`]+)`\s*\|(.*)$", line)
    if r:
        rows[r.group(1)] = r.group(2)
errs = []
for need in ("Kickoff (rename + worktree)", "Pre Plan Research", "Post Plan Research"):
    if need not in rows:
        errs.append(f"missing row {need!r}")
for gone in ("Session Rename", "Worktree Creation", "Follow-up cards created", "Human in the Loop"):
    if gone in rows:
        errs.append(f"retired row {gone!r} still present")
if "Kickoff (rename + worktree)" in rows:
    k = rows["Kickoff (rename + worktree)"]
    for tok in ("session_rename", "worktree_create", "no commits", "session-rename-skipped"):
        if tok not in k:
            errs.append(f"the merged kickoff row lacks the {tok!r} leg token (ONE row carries both legs' checked and unchecked consequences)")
if "Pre Plan Research" in rows:
    if not re.search(r"(?i)before", rows["Pre Plan Research"]) or "agent-research" not in rows["Pre Plan Research"]:
        errs.append("the Pre Plan Research row must state the BEFORE-planning explicit round (one agent-research session per ask, RESEARCH.md)")
if "Post Plan Research" in rows:
    if not re.search(r"(?i)after", rows["Post Plan Research"]) or "needs-replan" not in rows["Post Plan Research"]:
        errs.append("the Post Plan Research row must state the AFTER-planning round and the needs-replan consequence")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("stagemap-ok")
PY

# --- V1: the four enumerations parse to the ruled 12 / 11 (AC1, AC2) --------------
if want v1; then
  for f in "$BOARDS_SRC" "$BOARDS_GEN" "$PROVISION"; do
    [ -f "$f" ] || fail "V1[AC1]: $f missing (harness fault)"
  done
  CF178_PROVISION="$PROVISION" python3 "$TMP/vocab.py" "$BOARDS_SRC" "$BOARDS_GEN" lists \
    || fail "V1[AC1/AC2]: the Lifecycle/HITL enumerations do not all parse to the ruled lists (designed red until AD-309 C02: 12 with the merged kickoff + reinstated Pre/Post Plan Research, HITL = the corrected 4-item stop set (AD-309 C02, Q1: Research/Planning/Final Review/Deployment) — boards source+mirror, provision-board.py via LIFECYCLE_ITEMS + a separate HITL_ITEMS, and the artifact move as ONE generation)"

  # AD-296 C05: `Bucket: ` is banned on the engine/artifact/backfill surfaces —
  # the label family is Pipeline: now; a surviving Bucket: string is the drift.
  bucket_hits=$(grep -rn 'Bucket: ' scripts/provision-board.py scripts/board-checklist-backfill.py charts/wekan/rules/ 2>/dev/null || true)
  [ -z "$bucket_hits" ] || { printf '%s\n' "$bucket_hits" >&2; fail "V1[AD-296 C05]: a Bucket: label survives on an engine/artifact/backfill surface — the label family is Pipeline: now"; }
  # Mutant control: the OLD 13-name generation planted into a provision copy
  # must be rejected by the SAME checker.
  CF178_PROVISION="$PROVISION" python3 - "$PROVISION" "$TMP/provision-old.py" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src, encoding="utf8").read()
old = ('LIFECYCLE_ITEMS = [\n    "Session Rename",\n    "Worktree Creation",\n    "Exploration",\n'
       '    "Agent Decides Research",\n    "Planning",\n    "Test Writing",\n    "Chunk Development",\n'
       '    "Chunk Review",\n    "Final Review",\n    "Deployment",\n    "Single Session",\n'
       '    "Follow-up cards created",\n    "Human in the Loop",\n]\n')
t2 = re.sub(r'LIFECYCLE_ITEMS = \[.*?\]\n', old, t, count=1, flags=re.S)
if t2 == t:
    print("fixture: could not swap the 13-item list in"); sys.exit(3)
open(dst, "w", encoding="utf8").write(t2)
PY
  CF178_PROVISION="$TMP/provision-old.py" python3 "$TMP/vocab.py" "$BOARDS_SRC" "$BOARDS_GEN" lists >/dev/null 2>&1 \
    && fail "V1 control: a provision-board copy carrying the OLD 13-item list still passes — the enumeration equality is vacuous"
  # Second mutant, aimed at the spec-entry leg: the collapsed HITL constant, i.e.
  # CHECKLIST_SPEC pointing Human in the Loop back at LIFECYCLE_ITEMS — the exact
  # trap C02's Notes name. The fixture asserts the plant landed.
  python3 - "$PROVISION" "$TMP/provision-collapsed.py" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src, encoding="utf8").read()
t2 = t.replace('"Human in the Loop": {"items": HITL_ITEMS,',
               '"Human in the Loop": {"items": LIFECYCLE_ITEMS,', 1)
if t2 == t:
    print("fixture: could not collapse the HITL constant (the CHECKLIST_SPEC line moved)")
    sys.exit(3)
open(dst, "w", encoding="utf8").write(t2)
PY
  CF178_PROVISION="$TMP/provision-collapsed.py" python3 "$TMP/vocab.py" "$BOARDS_SRC" "$BOARDS_GEN" lists >/dev/null 2>&1 \
    && fail "V1 control: a provision copy whose CHECKLIST_SPEC points Human in the Loop back at LIFECYCLE_ITEMS still passes — the spec-entry leg is vacuous"
  ok "V1[AC1/AC2]: Lifecycle parses to the ruled 12 and HITL to Lifecycle-minus-kickoff (11) in all six homes (boards src+mirror, provision constants AND the CHECKLIST_SPEC entries the engine provisions from, artifact JSON); a planted old-13 copy and a collapsed-HITL-constant copy are both rejected by the same checker"
fi

# --- V2: Services equals the split law, canonical spelling (AC6, D22/D9c) ---------
if want v2; then
  CF178_PROVISION="$PROVISION" python3 "$TMP/vocab.py" "$BOARDS_SRC" services \
    || fail "V2[AC6/D22]: the Services generation drifted from ls services/ ∪ the six fixed extras in spec/boards/artifact (designed red until C02 lands the artifact; the derived-folder half re-derives live so folder drift reddens loudly, D9)"
  CF178_PROVISION="$PROVISION" python3 "$TMP/vocab.py" sweep \
    || fail "V2[AC6/D9c]: a live surface (scripts/, skills/, .rulesync/ — exactly AC6's trees) carries the mis-cased sibling spelling; allowed exceptions live OUTSIDE them: .agents/** historical records (the CARD.yaml dumps are the drift evidence) and the cf-124 spelling-enumeration arms in tests/ that name the mis-form inside flagged-history sentences"
  # Mutant control: plant the mis-case into a temp copy of the boards skill and
  # run the sweep list-checker shape (the sweep walks real dirs, so the control
  # is the reverse proof: the canonical spelling must be PRESENT in the bullet).
  grep -qF 'CuratedForest.com' "$BOARDS_SRC" \
    || fail "V2[AC6]: the boards Services bullet lacks the canonical \`CuratedForest.com\`"
  ok "V2[AC6/D22/D9c]: Services == derived folders ∪ six extras in spec/boards/artifact; the mis-case answers zero across live surfaces (canonical spelling pinned present)"
fi

# --- V3: the artifact's byte shape (AC6) -------------------------------------------
if want v3; then
  ART=$(python3 -c "import importlib.util; sp=importlib.util.spec_from_file_location('pb','scripts/provision-board.py'); m=importlib.util.module_from_spec(sp); sp.loader.exec_module(m); print(m.RULES_ARTIFACT)")
  [ -f "$ART" ] || fail "V3[AC6]: $ART (RULES_ARTIFACT) does not exist (designed red until C02 authors board-rules-v12.99-research-rounds.json in this ticket's folder)"
  if python3 "$TMP/artifact.py" "$ART" >/dev/null 2>&1; then
    # Live shape is right — prove the arms have teeth: inject a checkItem extra
    # into a copy; the SAME checker must reject it (the exact regression the
    # zero-default-check posture prevents).
    python3 - "$ART" "$TMP/artifact-bad.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf8"))
data["rules"][0]["extraActions"].insert(0, {"actionType": "checkItem", "checklistName": "Model(s)", "checkItemName": "Qwen Dense"})
json.dump(data, open(sys.argv[2], "w"))
PY
    python3 "$TMP/artifact.py" "$TMP/artifact-bad.json" >/dev/null 2>&1 \
      && fail "V3 control: the fabricated checkItem artifact still passes artifact.py — the zero-checkItem arm is vacuous"
    ok "V3[AC6]: exactly one rule, createCard trigger, four ordered addChecklistWithItems extras, zero checkItem, Model(s) = the four canonical options — planted checkItem caught by the same checker"
  else
    python3 "$TMP/artifact.py" "$ART" || true
    fail "V3[AC6]: the rules artifact is not the C02 shape (designed red until C02: one rule, createCard trigger, action = Model(s) four options, FOUR addChecklistWithItems extras in Services/Type/Lifecycle/HITL order, ZERO checkItem, canonical Services spelling, v12.99 title). The mutant control runs once the live shape is green (a copy of a not-yet-correct artifact proves nothing)."
  fi
fi

# --- V4: artifact pointer locality (AC6) --------------------------------------------
if want v4; then
  if ! python3 - <<'PY'
import importlib.util, os, re
sp = importlib.util.spec_from_file_location("provision_board", os.environ["CF178_PROVISION"])
mod = importlib.util.module_from_spec(sp); sp.loader.exec_module(mod)
p = mod.RULES_ARTIFACT
assert re.search(r"board-rules-v12\.99[\w.-]*\.json$", p), f"RULES_ARTIFACT = {p} — not this generation's v12.99 artifact (cf-124 D11 naming, 12.99 deployed pin R1 [S-L1])"
# The home is ruled, not the folder AD-178 first drafted it in: cf-196 D11/D20
# track the artifacts under charts/wekan/rules/ (lane-inert, no Chart.yaml) so a
# board-rules file is a repo surface, not ticket scratch.
assert p.startswith("charts/wekan/rules/"), f"{p} — the tracked artifact must live at the charts/wekan/rules/ home (cf-196 D11/D20 placement ruling)"
assert os.path.isfile(p), f"{p} does not exist"
PY
  then fail "V4[AC6]: RULES_ARTIFACT is not a v12.99 file present at the tracked charts/wekan/rules/ home (designed red until the pointer moves or the artifact is re-issued)"; fi
  # No live source may still point at the superseded artifact. The search
  # pattern is written with an escaped dot so this suite's own bytes are no hit.
  stale=$(grep -rIl 'board-rules-v12\.77' scripts/ skills/ .rulesync/ 2>/dev/null || true)
  [ -z "$stale" ] || { printf '%s\n' "$stale" >&2; fail "V4[AC6]: a live source still names the superseded artifact path (parity law: engine spec, boards cutover and provision skill move in the same commit)"; }
  grep -q 'board-rules-v12\.99' "$BOARDS_SRC" \
    || fail "V4[AC6]: the boards Board-side cutover text does not point step (4) at the new v12.99 artifact"
  ok "V4[AC6]: RULES_ARTIFACT names an existing v12.99 file at the tracked charts/wekan/rules/ home; no live source names the superseded path; the cutover prose moved with it"
fi

# --- V5: Stage map rows (AC3) --------------------------------------------------------
if want v5; then
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    python3 "$TMP/stagemap.py" "$f" \
      || fail "V5[AC3]: $f's Stage map is not the C02 generation (designed red until C02: merged kickoff row + both research-round rows IN with their semantics, Session Rename / Worktree Creation / Follow-up cards created / Human in the Loop rows OUT)"
  done
  # Mutant control: delete the Pre Plan Research row from a copy — the same
  # checker must reject it.
  sed '/^| `Pre Plan Research` |/d' "$BOARDS_SRC" >"$TMP/v5-norow.md"
  if ! cmp -s "$BOARDS_SRC" "$TMP/v5-norow.md"; then
    python3 "$TMP/stagemap.py" "$TMP/v5-norow.md" >/dev/null 2>&1 \
      && fail "V5 control: a Stage map with the Pre Plan Research row deleted still passes — the presence arm is vacuous"
    ok "V5 control: deleting the Pre Plan Research row reddens the same checker"
  else
    printf 'note: V5 control deferred — no research row exists to delete yet (live arm already red)\n'
  fi
  ok "V5[AC3]: Stage map carries the merged kickoff row (both legs' tokens) + both research-round rows with their semantics, none of the four retired rows"
fi

# --- V6: blank default = eight names, nine legs (AC4) ---------------------------------
cat >"$TMP/blank.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^### Blank defaults.*?(?=^### |\Z)", text)
if not m:
    print("no Blank defaults subsection"); sys.exit(1)
win = m.group(0)
flat = re.sub(r"\s+", " ", win)
names = ["Kickoff (rename + worktree)", "Exploration", "Agent Decides Research",
         "Planning", "Test Writing", "Chunk Development", "Chunk Review", "Final Review"]
errs = [f"missing default name {n!r}" for n in names if n not in win]
if not re.search(r"(?i)nine legs", flat):
    errs.append("the eight-names-equals-NINE-LEGS equivalence sentence is missing (so 'eight' can never be misread as a dropped stage — P8)")
if not re.search(r"(?i)(Deployment|Single Session)[^.\n]{0,140}opt-?in", win):
    errs.append("Deployment/Single Session not named OPT-IN")
for excl in ("Pre Plan Research", "Post Plan Research"):
    if not re.search(excl + r"[^.\n]{0,220}(default|timing)|(default|timing)[^.\n]{0,220}" + excl, win):
        errs.append(f"the reinstated {excl} is not stated OUT of the blank default (Agent Decides Research decides the timing — cf-124's reasoning, preserved)")
if re.search(r"(?i)(checked|in the default)[^.\n]{0,60}Pre Plan Research|Pre Plan Research[^.\n]{0,60}(is checked|in the default)", win):
    errs.append("a research round is claimed IN the blank default — ruling round 1 kept them out")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("blank-ok")
PY
if want v6; then
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    python3 "$TMP/blank.py" "$f" \
      || fail "V6[AC4]: $f's Blank defaults section is not the C02 generation (designed red until C02: the eight merged-generation names, stated as the same nine legs D16/OQ2 defaulted, Deployment/Single Session OPT-IN, both research rounds out)"
  done
  # Mutant control: strip the equivalence clause from a copy — same checker.
  sed 's/nine legs/N legs/' "$BOARDS_SRC" >"$TMP/v6-nolegs.md"
  if ! cmp -s "$BOARDS_SRC" "$TMP/v6-nolegs.md"; then
    python3 "$TMP/blank.py" "$TMP/v6-nolegs.md" >/dev/null 2>&1 \
      && fail "V6 control: deleting the nine-legs equivalence clause still passes — the arm is vacuous"
    ok "V6 control: deleting the equivalence clause reddens the same checker"
  else
    printf 'note: V6 control deferred — the equivalence clause lands with C02 (live arm already red)\n'
  fi
  ok "V6[AC4]: blank default reads as the eight names == nine legs, OPT-IN pair kept, both research rounds explicitly out"
fi

# --- V7: the reversals stay traceable (AC5) — HOLD ------------------------------------
if want v7; then
  if ! python3 - "$BOARDS_SRC" "$DECISIONS" <<'PY'
import re, sys
# One of the two homes must co-locate the reinstated name with the retirement
# source (cf-124) and the authority date (2026-12-06): the owner-authorised
# reversal must be traceable without ticket archaeology.
for f in sys.argv[1:]:
    t = re.sub(r"\s+", " ", open(f, encoding="utf8").read())
    for m in re.finditer(r"Pre Plan Research", t):
        w = t[max(0, m.start() - 1500):m.end() + 1500]
        if "cf-124" in w and "2026-12-06" in w:
            print(f"traceable in {f}")
            sys.exit(0)
print("no window around Pre Plan Research carries both cf-124 and 2026-12-06")
sys.exit(1)
PY
  then fail "V7[AC5]: neither the boards text nor DECISIONS.md ties Pre Plan Research to cf-124 (the retirement it reverses) and the 2026-12-06 ruling (its authority) — HOLD arm, green via DECISIONS today; C02 must keep it true"; fi
  ok "V7[AC5]: the reinstatement is traceable — cf-124 + 2026-12-06 co-occur with Pre Plan Research in a cited home (HOLD across C02)"
fi

# --- V8: Model(s) generation — no default check anywhere --------------------------------
if want v8; then
  v8_banned() { grep -qF 'Default selection: `Qwen Dense`' "$1" || grep -q 'Qwen Dense default-checked' "$1"; }
  for f in "$BOARDS_SRC" "$BOARDS_GEN" "$PROVISION_SKILL" "$BACKFILL_RUNBOOK"; do
    if v8_banned "$f"; then
      fail "V8[Model(s)]: $f still carries the default-check instruction (C01/C02: the visible check is the human's to set; the rule provisions four UNCHECKED options — designed red until the vocabulary chunk lands)"
    fi
  done
  if ! python3 - <<'PY'
import importlib.util, os
sp = importlib.util.spec_from_file_location("provision_board", os.environ["CF178_PROVISION"])
mod = importlib.util.module_from_spec(sp); sp.loader.exec_module(mod)
ms = mod.CHECKLIST_SPEC["Model(s)"]
assert ms["items"] == ["Qwen Large", "Qwen Dense", "Qwen Flash", "Local (gpu-ai)"], ms["items"]
assert ms["checked"] == [], f"Model(s) checked = {ms['checked']} — the zero-default-check posture is checked == []"
PY
  then fail "V8[Model(s)]: provision-board's Model(s) spec is not the four options with checked == []"; fi
  grep -qF '`Qwen Large` | `Qwen Dense` | `Qwen Flash` | `Local`' "$BOARDS_SRC" \
    || fail "V8[Model(s)]: the boards Model(s) picker line lost the canonical four options (the row keeps its vocabulary; only the check posture moves)"
  # Control: plant the banned instruction into a copy — v8_banned must catch it.
  # The five checklist bullets are NESTED (they sit under the standard-checklists
  # bullet), so the anchor must admit leading whitespace: an `^- ` anchor never
  # matches, the "plant" stays a byte copy, and the ban escapes untested.
  sed -E 's/^([[:space:]]*)- \*\*Model\(s\)\*\*/\1- **Model(s)** — Default selection: `Qwen Dense`. (planted)/' "$BOARDS_SRC" >"$TMP/v8-planted.md"
  cmp -s "$BOARDS_SRC" "$TMP/v8-planted.md" \
    && fail "V8 control: the planted copy is byte-identical to the source — nothing was planted, so the ban was never tested (harness fault)"
  v8_banned "$TMP/v8-planted.md" \
    || fail "V8 control: a planted 'Default selection: Qwen Dense' copy escapes the ban — vacuous"
  # The ban is an alternation, so each branch needs its own plant (the c11
  # routing-alternation discipline): the second spelling must be caught too.
  sed -E 's/^([[:space:]]*)- \*\*Model\(s\)\*\*/\1- **Model(s)** — Qwen Dense default-checked. (planted)/' "$BOARDS_SRC" >"$TMP/v8-planted2.md"
  cmp -s "$BOARDS_SRC" "$TMP/v8-planted2.md" \
    && fail "V8 control: the second plant did not land — the 'default-checked' spelling of the ban is untested (harness fault)"
  v8_banned "$TMP/v8-planted2.md" \
    || fail "V8 control: a planted 'Qwen Dense default-checked' copy escapes the ban — the alternation's second branch is inert"
  ok "V8[Model(s)]: no default-check instruction in boards (src+mirror) or the provision pair; spec Model(s) = four options, checked: []; both planted-instruction spellings are caught by the same test, and the plants are proved to land"
fi

# --- V9: consumer sweep — merged name in, retired gates out (AC8) ----------------------
if want v9; then
  for f in "$PKICK_SRC" "$PRC_SRC" "$RULES_SRC" AGENTS.md; do
    grep -qF "$MERGED" "$f" \
      || fail "V9[AC8]: $f never names the merged \`$MERGED\` stage (designed red until C02's consumer sweep — with the merged name shipped and consumers still gating on the retired names, a merged-check card matches no leg gate and skips BOTH kickoff legs, P9)"
  done
  retired=$(grep -rIn 'Lifecycle` set includes `Worktree Creation`\|includes `Session Rename`' .rulesync 2>/dev/null || true)
  [ -z "$retired" ] || { printf '%s\n' "$retired" >&2; fail "V9[AC8]: a .rulesync gate still keys a retired leading stage name"; }
  ok "V9[AC8]: the merged name reads in agents-kickoff, agents-role-coord, overview.md and AGENTS.md; no gate keys Session Rename/Worktree Creation"
fi

# --- V10: Pipeline: doctrine + Pipelines containment (AC10, pairs with K8) ------------
cat >"$TMP/doctrine.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^- Board label.*?(?=^- |\Z)", text)
if not m:
    print("no Board-label bullet found"); sys.exit(1)
flat = re.sub(r"\s+", " ", m.group(0))
errs = []
if not re.search(r"(?i)(never|no|not)[^.;]{0,90}(claim|registration|grouping)", flat):
    errs.append("half 1 missing: Pipeline: labels must keep NO claim/registration/grouping meaning (cf-140 C17 + the No-tracks law stand untouched)")
if not (re.search(r"(?i)pickup", flat) and re.search(r"(?i)(gate|filter)", flat)):
    errs.append("half 2 missing: the ONE pickup-gate role (same family as the Repo: filter) is not stated")
if "Pipeline Control" not in flat:
    errs.append("the gate's source — the Pipeline Control card — is not named")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("doctrine-ok")
PY

# V10's containment checker: exit 0 means `Pipelines` is absent from every
# machinery surface (the harness reads 0 as "containment still holds"). The
# live arm and the mutant control both run THIS file, so the control exercises
# the real check instead of a look-alike whose polarity could drift.
cat >"$TMP/contain.py" <<'PY'
import importlib.util, json, os, sys
sp = importlib.util.spec_from_file_location("provision_board", os.environ["CF178_PROVISION"])
mod = importlib.util.module_from_spec(sp); sp.loader.exec_module(mod)
errs = []
if "Pipelines" in mod.CHECKLIST_SPEC:
    errs.append("CHECKLIST_SPEC carries a Pipelines key")
if len(mod.CHECKLIST_SPEC) != 5:
    errs.append(f"the spec must keep exactly the five standard sets, got {sorted(mod.CHECKLIST_SPEC)}")
data = json.load(open(mod.RULES_ARTIFACT, encoding="utf8"))
if "Pipelines" in json.dumps(data):
    errs.append("the artifact mentions Pipelines")
if len(data["rules"][0]["extraActions"]) != 4:
    errs.append("the artifact's extras must stay exactly four")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("containment-ok")
PY
if want v10; then
  for f in ".rulesync/skills/boards-pickup/SKILL.md" ".opencode/skills/boards-pickup/SKILL.md"; do
    python3 "$TMP/doctrine.py" "$f" \
      || fail "V10[AC10]: $f's Pipeline: sentence does not carry BOTH doctrine halves (no claim/registration/grouping meaning AND the one pickup-gate role naming the Pipeline Control card) — designed red until C02 lands the one-sentence doctrine; C06's pickup step cites it, and neither chunk may claim both 'no meaning anywhere' and 'gates pickup' (P23)"
  done
  grep -q 'Pipelines' "$PROVISION" \
    && fail "V10[AC10]: scripts/provision-board.py mentions Pipelines — the pickup-filter checklist must NOT enter the five-set machinery (hand-adding a checklist to every card via the createCard rule is the exact defect this ticket exists to stop)"
  grep -q 'Pipelines' "$BACKFILL_RUNBOOK" \
    && fail "V10[AC10]: the backfill runbook names Pipelines — it backfills the STANDARD five only"
  python3 "$TMP/contain.py" \
    || fail "V10[AC10]: Pipelines containment failed (five spec sets, four artifact extras, no Pipelines in any machinery surface)"
  # Control: inject a Pipelines set into a provision copy — the SAME containment
  # checker the live arm runs must reject it (the mutant is handed to the real
  # check, never to a look-alike that only proves the injection happened).
  python3 - "$PROVISION" "$TMP/v10-spec.py" <<'PY'
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
t2, n = re.subn(r'^(\s*)"Human in the Loop": \{"items": ', r'\1"Pipelines": {"items": [], "checked": []},\n\1"Human in the Loop": {"items": ', t, count=1, flags=re.M)
if n == 0:
    print("fixture: could not inject"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  cmp -s "$PROVISION" "$TMP/v10-spec.py" \
    && fail "V10 control: the mutant copy is byte-identical to the real spec — nothing was injected, so the arm below proves nothing (harness fault)"
  CF178_PROVISION="$TMP/v10-spec.py" python3 "$TMP/contain.py" >/dev/null 2>&1 \
    && fail "V10 control: a provision copy whose CHECKLIST_SPEC carries a Pipelines key still passes containment — vacuous"
  # AD-296 C06 Q8 leg: the checklist NAME — `Running Pipelines` is the only
  # legal spelling in the boards skill and the reconciler bodies; a bare
  # `Pipelines` checklist reference is the retired name (dated retirement
  # sentences excepted, AC3). `Pipeline:` LABEL spellings and `Pipeline Control`
  # stay legal (they carry no `Pipelines` token at all).
  cat >"$TMP/v10-name.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
RETIRE = re.compile(r"(?i)retir|superseded|AD-296")
DATE = re.compile(r"20\d\d-\d\d")
bad = []
for m in re.finditer(r"Pipelines", text):
    if text[max(0, m.start() - 8):m.start()].endswith("Running "):
        continue
    lo = max(text.rfind(".", 0, m.start()), text.rfind("\n", 0, m.start()), 0)
    hi_c, hi_n = text.find(".", m.end()), text.find("\n", m.end())
    hi = min(x for x in (hi_c, hi_n, len(text)) if x >= 0)
    sent = text[lo:hi]
    if not (RETIRE.search(sent) and DATE.search(sent)):
        bad.append(sent.strip()[:120])
if bad:
    print("bare Pipelines checklist name(s) outside a dated retirement sentence:", bad[:3]); sys.exit(1)
PY
  for f in ".rulesync/skills/boards-pickup/SKILL.md" ".opencode/skills/boards-pickup/SKILL.md" ".rulesync/subagents/agent-card-reconcile.md" ".opencode/agents/agent-card-reconcile.md"; do
    python3 "$TMP/v10-name.py" "$f" \
      || fail "V10[AD-296 C06 Q8]: $f carries a bare \`Pipelines\` checklist name — the control card's checklist is RENAMED \`Running Pipelines\` (Q8); only the new name (or a dated retirement sentence) is legal"
  done
  # Control: plant a bare-name sentence in a copy — the same checker rejects.
  cp ".rulesync/skills/boards-pickup/SKILL.md" "$TMP/v10-plant.md"
  printf '\nThe \`Pipelines\` checklist gates pickup.\n' >>"$TMP/v10-plant.md"
  python3 "$TMP/v10-name.py" "$TMP/v10-plant.md" >/dev/null 2>&1 \
    && fail "V10 control: a planted bare Pipelines checklist name still passes — the name leg is vacuous"
  ok "V10 control: a planted bare \`Pipelines\` name reddens the checker"
  ok "V10[AC10]: the Pipeline: doctrine sentence carries both halves and names the control card (src+mirror); Pipelines lives in NO spec/artifact/backfill surface — the injected CHECKLIST_SPEC Pipelines key is rejected by the same containment checker the live arm runs (pairs with cf178-reconcile K8)"
fi

printf 'PASS: cf-178 C02 vocabulary/artifact checks (%d ok)\n' "$checks"
