#!/usr/bin/env bash
# cf-178 C04 — prose routing durability: alias routes, discovery-first,
# inherit-on-blank, resolved_models + live limit.context, dead model rows
# (2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning, C04).
#
# Pins chunks/C04.md "## Tests" R1-R8 + AC1-AC7. After C03 made the wiring
# honest, the prose must stop hardcoding ids: agents-models becomes the ONLY
# source carrying route ids (behind route:* aliases whose first candidate is
# the served id), a blank Model(s) means PASS NO MODEL (V2 inherits — ruling 8,
# DECISIONS P3), the seven numbered stage agents lose their dead `model:` rows
# (ruling 17), `limit.context` becomes a kickoff-time resolution from the
# catalog row of the RESOLVED id (ruling 18), and the resolved facts land in
# `kickoff.session_model` / `kickoff.resolved_models {route,plan,code,context}`.
#
# The durability claim this suite encodes: a blank-Model(s) run works whatever
# the catalog does (zero catalog knowledge, cannot drift); an explicit route
# can still refuse — then the child's session record + deliverable make it
# loud (F4/R2), which is what R3's post-launch-confirmation and R4's ceiling
# sentence pin.
#
# Current-law re-pin (2026-12-28, feat-planning-medium): the contract now
# names only the four tier picks. R1 grades the pick census, the absence of
# any route: surface, and the single-carrier law for the one remaining
# served-id literal; R2 grades the tier picks and Role defaults against
# the chart (planning lane Medium, agent-board Small). R3-R8 stand
# unchanged.
#
# Red posture (C04 LANDED, 2026-12-07): R1-R8 are all GREEN on this branch. A red
# here is now a REGRESSION, not an expected state — most recently every arm was
# dismissed as "designed red until C04" while the chunk had already shipped, which
# is how a real defect gets walked past. The pre-C04 shape these arms used to
# catch — routing literals scattered across skills, no inherit wording, the seven
# model rows still sitting in the numbered agents — is now itself a regression.
# R8 is environment-
# gated: it asserts SHAPE only (never an id value — catalog churn is expected)
# and prints a skip reason wherever the runner lacks the grant or the session.
#
# AC trace: R1[AC1 id locality — candidate ids appear in no other rulesync
# skill/subagent file] R2[AC2 preference order: served id first; retired public
# id only in a dated retired/alias sentence] R3[AC3 inherit wording across
# kickoff/boards(models + spawn)/agents-models, source + mirror] R4[AC2
# discovery-first block: session read, authority ordering, ceiling sentence,
# grant truth] R5[AC5 STATE slots in template + agents prose]
# R6[AC2 limit.context declared-vs-resolved law + catalog-row read source]
# R7[AC4 the seven numbered agents model:-free + a shipped per-file count map
# so no other agent drifts] R8[shape-only live session-record read where the
# runner grants it].
#
# Offline except R8's single shape-only read (C04's own grant truth: the
# session read is the one leg a permitted runner has). No provider call, no
# network anywhere.
#
# Usage:
#   bash tests/cf178-model-routes/surface.sh           # R1..R8
#   bash tests/cf178-model-routes/surface.sh R1 R2     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PM_SRC=".rulesync/skills/agents-models/SKILL.md"
PM_GEN=".opencode/skills/agents-models/SKILL.md"
PK_SRC=".rulesync/skills/agents-kickoff/SKILL.md"
PK_GEN=".opencode/skills/agents-kickoff/SKILL.md"
BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
PC_SRC=".rulesync/skills/agents/SKILL.md"
PC_GEN=".opencode/skills/agents/SKILL.md"
TEMPLATE=".agents/plans/templates/STATE.json"
SERVED="gpu-ai/qwen3.8-flash-next-radiance-long-context"
PUBLIC="gpu-ai/qwen3.8-flash-next-radiance"
# The one served-id literal the current-law contract still carries: the
# Flash+Local fleet-default lane in the Kickoff picker mapping.
FLASH_ID="gpu-ai/qwen3.8-flash-next-tp2"
NUMBERED="0-pipeline 1-feature-generation 2-dependency-map 4-tdd 5-write-code 7a-docs-user 7b-docs-dev"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf178-model-routes-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8; do WANT["r$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^r[1-8]$ ]] || fail "unknown check id '$a' (expected R1..R8)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Tier-pick reader, re-pinned to the current-law contract: the contract
# names the four `gpu-ai/<Pick>` tier picks and carries exactly one
# served-id literal (the Flash+Local fleet-default lane). It holds no
# `route:` surface at all. The reader asserts all three facts and emits
# the served-id set in the aliases JSON shape the locality checker
# below consumes, so R1's sweep and control keep their shape.
cat >"$TMP/aliases.py" <<'PY'
import json, re, sys
text = open(sys.argv[1], encoding="utf8").read()
assert "route:" not in text, "route:* surface survives in the contract"
m = re.search(r"(?ms)^## Tier picks[^\n]*\n(.*?)(?=^## |\Z)", text)
assert m, "no '## Tier picks' section"
picks = sorted(re.findall(r"^\|\s*`(gpu-ai/(?:Small|Medium|Large|Experiment))`\s*\|", m.group(1), re.M))
assert picks == ["gpu-ai/Experiment", "gpu-ai/Large", "gpu-ai/Medium", "gpu-ai/Small"], f"tier pick census {picks}"
served = sorted({i for i in re.findall(r"gpu-ai/[A-Za-z0-9._/-]+", text) if i not in picks})
assert served == ["gpu-ai/qwen3.8-flash-next-tp2"], f"served-id literals in contract: {served}"
print(json.dumps({served[0]: served}))
PY

# --- R1: id locality — tier picks only, one served-id literal, one carrier (AC1) ---
# Re-pinned to current law: the contract names the four tier picks, holds
# no `route:` surface, and carries exactly one served-id literal. The
# locality sweep below grades that literal's single-carrier law.
if want r1; then
  ALIASES_JSON=$(python3 "$TMP/aliases.py" "$PM_SRC") \
    || fail "R1[AC1]: $PM_SRC does not parse as the tier-pick contract (four picks, no route: surface, exactly one served-id literal — this file the ONLY source that carries ids)"
  if [ "$(printf '%s' "$ALIASES_JSON" | tr -d '{}\n ')" = "" ]; then
    fail "R1[AC1]: the tier-pick reader parsed no served-id literal out of $PM_SRC (regression: the Flash+Local fleet-default id must stand in this file alone)"
  fi
  # The locality predicate lives in its own file so the control at the end of
  # this arm runs THE SHIPPED ARM and not a hand-copied lookalike — a control
  # that duplicates its arm's logic can drift blind and still print ok (D36).
  cat >"$TMP/r1_locality.py" <<'LOCALITYPY'
import json, re, sys
aliases = json.loads(sys.argv[1])
ids = sorted({i for cand in aliases.values() for i in cand})
assert ids, "alias table parsed but carries no candidate ids"
# boundary-aware: the bare public id must not false-match inside the served
# long-context id, and vice versa. agents-models itself is the ONE allowed
# carrier and is not in the file list; overview.md's runner row and the loop
# files are C07's scope, also excluded here.
bad = []
for path in sys.argv[2:]:
    text = open(path, encoding="utf8").read()
    for i in ids:
        bare = i.split("/", 1)[1]
        for rx in (re.escape(i), re.escape(bare) + r"(?![\w./-])"):
            m = re.search(rx, text)
            if m:
                line = text.count("\n", 0, m.start()) + 1
                bad.append(f"{path}:{line}: {i}")
                break
if bad:
    print("; ".join(bad)); sys.exit(1)
print(f"locality-ok ({len(ids)} ids over {len(sys.argv) - 2} files)")
LOCALITYPY
  # Scope (chunk spec AC1: "per-file counts across .rulesync/**"). The superseded
  # arm read six named files, so a literal planted in .rulesync/commands/** or a
  # agents-role-* skill hid. The set is every markdown/text file under
  # .rulesync, every generated skill mirror under .opencode/skills, AGENTS.md, and
  # the blank plans template. Allow-list — explicit, dated, no globs:
  #   $PM_SRC / $PM_GEN  the single carrier AC1 names, and its rulesync mirror
  #   .rulesync/rules/overview.md  the scheduled walker's runner-model row,
  #                     owned by C07, not this ticket (measured 2026-12-07: the
  #                     only id-bearing file outside the carrier pair)
  #   AGENTS.md         the regenerated form of that same C07 runner row
  # The sweep ALSO covers .agents/plans/templates/STATE.json, the blank kickoff
  # boilerplate: with the template outside the file list, an id planted in it
  # passed R1, R2, R5, M1, m6, i5 and t2 at once (N3) — AC1’s one-file law was
  # simply unenforced there. The template’s slots must be null, so a real id in
  # it is both a locality breach and an invented default.
  # The hosted openrouter picker ids need no entry: the id set is the one
  # served-id literal the contract carries, so they are outside this arm's
  # id set by construction.
  R1_FILES=()
  while IFS= read -r f; do
    [ -n "$f" ] && R1_FILES+=("$f")
  done < <(
    { find .rulesync -type f \( -name '*.md' -o -name '*.txt' \)
      find .opencode/skills -name 'SKILL.md'
      printf 'AGENTS.md\n.agents/plans/templates/STATE.json\n'; } \
      | grep -v -x -e "$PM_SRC" -e "$PM_GEN" \
                   -e '.rulesync/rules/overview.md' -e 'AGENTS.md' \
      | sort -u
  )
  # An empty or shrunken set would certify locality vacuously - refuse instead.
  # Floor = the sweep's own sanity bound, not a claim: it must be high enough
  # that a broken glob cannot certify the locality claim. Q-C (owner ruling
  # 2026-12-11) deletes nine V1 stage sources, so the population drops 100 -> 91
  # and the floor moves with it; AD-296 C02's collapse (six standalone sources
  # and three role skills out, dev/admin + role-admin in) takes it 91 -> 89 —
  # re-derived from the tree at repair time, not recalled; any further shrink
  # still reddens here.
  [ "${#R1_FILES[@]}" -ge 87 ] \
    || fail "R1[AC1]: the .rulesync scope sweep yielded only ${#R1_FILES[@]} files (want >=87 - the post-C03 population (the collapse took four agent-dev/deploy sources out and two in)) - the locality claim would be vacuous, refusing to certify it"
  if ! python3 "$TMP/r1_locality.py" "$ALIASES_JSON" "${R1_FILES[@]}"
  then fail "R1[AC1]: the served-id literal survives outside agents-models — it must appear in $PM_SRC (and its generated mirror) alone; every other skill and command names a tier pick or inherits. Offending paths print above with line and id; an entry belongs here only for a DIFFERENT chunk's sanctioned carrier, named with its chunk and date the way the four below are"; fi
  # Control: plant the served literal into a agents-kickoff copy and run THAT
  # SHIPPED CHECKER over the same file set — a copy carrying the literal must
  # go red. The plant is done in python because $FLASH_ID is a slashed
  # provider/id string `s/…/…/` cannot carry: sed died on "unknown option to
  # `s''" and, under set -e, aborted the arm, so the suite printed locality-ok
  # and exited with this control never having run.
  python3 - "$PK_SRC" "$TMP/r1-kickoff.md" "$FLASH_ID" <<'PLANTPY' \
    || fail "R1 control: could not plant the literal (fixture fault)"
import sys
src, dst, served = sys.argv[1], sys.argv[2], sys.argv[3]
with open(src, encoding="utf8") as fh:
    text = fh.read()
if served not in text:
    text += "\n<!-- R1 control: " + served + " -->\n"
with open(dst, "w", encoding="utf8") as fh:
    fh.write(text)
PLANTPY
  grep -qF "$FLASH_ID" "$TMP/r1-kickoff.md" \
    || fail "R1 control: the planted copy does not carry the literal (fixture fault)"
  if python3 "$TMP/r1_locality.py" "$ALIASES_JSON" "$TMP/r1-kickoff.md" \
       "${R1_FILES[@]}" >/dev/null 2>&1; then
    fail "R1 control: a kickoff copy carrying the served literal still passes the shipped checker over the full .rulesync scope — the locality arm is vacuous"
  fi
  ok "R1[AC1]: four tier picks, no route: surface, exactly one served-id literal ($FLASH_ID) in agents-models (source + its generated mirror) ONLY — ${#R1_FILES[@]} files swept across .rulesync/**, .opencode/skills/** and AGENTS.md on a four-entry dated allow-list; planted-literal control caught"
fi

# --- R2: tier picks + role defaults, chart-read (current-law re-pin) -------------
# The route:* surface is gone from the contract, so this arm grades what
# replaces it: the four tier picks and the Role defaults table, read
# against the chart's own tier rows (backend-read discipline — ids are
# read, never recalled). The planning lane is Medium (owner ruling
# 2026-12-28); agent-board stays Small, Easy Small / Hard Medium.
if want r2; then
  SMALL_BACKEND=$(python3 - <<'SMALLPY'
import yaml
cfg = yaml.safe_load(open("charts/litellm/values.yaml", encoding="utf8"))["config"]
rows = [e for e in cfg["model_list"] if str(e.get("model_name")) == "Small"]
assert len(rows) == 1, f"Small tier row census is {len(rows)}, want exactly 1"
print(str(rows[0]["litellm_params"]["model"]))
SMALLPY
) || fail "R2: could not read the Small tier row's backend from charts/litellm/values.yaml (harness fault)"
  [ "$SMALL_BACKEND" = "hosted_vllm/swift-qwen4-35b-tp1" ] \
    || fail "R2: the Small tier row rides $SMALL_BACKEND, want hosted_vllm/swift-qwen4-35b-tp1 (lane:swift-tp1-1m, 1048576)"
  MEDIUM_BACKEND=$(python3 - <<'MEDIUMPY'
import yaml
cfg = yaml.safe_load(open("charts/litellm/values.yaml", encoding="utf8"))["config"]
rows = [e for e in cfg["model_list"] if str(e.get("model_name")) == "Medium" and e["litellm_params"].get("order") == 1]
assert len(rows) == 1, f"Medium order:1 row census is {len(rows)}, want exactly 1"
print(str(rows[0]["litellm_params"]["model"]))
MEDIUMPY
) || fail "R2: could not read the Medium order:1 backend from charts/litellm/values.yaml (harness fault)"
  [ "$MEDIUM_BACKEND" = "hosted_vllm/muse-glimmer-30b-i4r" ] \
    || fail "R2: the Medium order:1 row rides $MEDIUM_BACKEND, want hosted_vllm/muse-glimmer-30b-i4r (glimmer-q4 primary, 1048576)"
  cat >"$TMP/r2_tiers.py" <<'ORDERPY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
small_backend, medium_backend = sys.argv[2], sys.argv[3]
errs = []
def section(name):
    m = re.search(rf"(?ms)^## {re.escape(name)}[^\n]*\n(.*?)(?=^## |\Z)", text)
    return m.group(1) if m else ""
tiers, roles = section("Tier picks"), section("Role defaults")
if not tiers or not roles:
    errs.append("Tier picks / Role defaults section missing")
if "route:" in text:
    errs.append("a route:* surface survives in the contract")
for pick, backend, window in (("Small", small_backend, "1048576"), ("Medium", medium_backend, "1048576")):
    row = next((ln for ln in tiers.splitlines() if ln.startswith(f"| `gpu-ai/{pick}`")), None)
    if not row or backend.rsplit("/", 1)[-1] not in row or window not in row:
        errs.append(f"Tier picks {pick} row does not name the chart-read backend {backend} at {window}")
medium_row = next((ln for ln in tiers.splitlines() if ln.startswith("| `gpu-ai/Medium`")), "")
if not all(k in medium_row for k in ("order: 1", "order: 2", "order: 3", "replicas 1", "replicas 0")):
    errs.append("Medium is not stated as the three-member order failover group (only order:1 up, failover members at replicas 0)")
def role_row(needle):
    return next((ln for ln in roles.splitlines() if needle in ln), "")
for needle, want in (("agent-plan", "gpu-ai/Medium"), ("agent-coord", "gpu-ai/Medium")):
    if want not in role_row(needle):
        errs.append(f"Role defaults {needle} does not ride {want}")
final_row = role_row("Final whole-plan review")
if "gpu-ai/Medium" not in final_row or "planning lane" not in final_row:
    errs.append("the final whole-plan review does not ride the planning lane, gpu-ai/Medium")
board_row = role_row("agent-board")
if "gpu-ai/Small" not in board_row or "Hard `Medium`" not in board_row:
    errs.append("agent-board does not ride Small (Easy Small, Hard Medium)")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("tiers-ok")
ORDERPY
  if ! python3 "$TMP/r2_tiers.py" "$PM_SRC" "$SMALL_BACKEND" "$MEDIUM_BACKEND"
  then fail "R2: the tier picks / Role defaults are off current law (regression: Small rides swift-tp1 and Medium rides glimmer-q4 order:1, read from the chart; planning lane is Medium, agent-board is Small)"; fi
  # Control: demote the planning lane to Small in a copy -> must redden.
  python3 - "$PM_SRC" "$TMP/r2-demoted.md" <<'PY' \
    || fail "R2 control: could not demote the planning lane (fixture fault)"
import sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src, encoding="utf8").read()
t2 = t.replace("`agent-plan` | `gpu-ai/Medium`", "`agent-plan` | `gpu-ai/Small`", 1)
assert t2 != t, "demotion changed nothing — fixture fault"
open(dst, "w", encoding="utf8").write(t2)
PY
  if python3 "$TMP/r2_tiers.py" "$TMP/r2-demoted.md" "$SMALL_BACKEND" "$MEDIUM_BACKEND" >/dev/null 2>&1; then
    fail "R2 control: a planning lane demoted to Small still passes the SHIPPED checker — the role-defaults arm is vacuous"
  fi
  ok "R2 control: demoting the planning lane to Small reddens the same checker"
  ok "R2: tier picks chart-read (Small swift-tp1, Medium glimmer-q4 order:1 failover), planning lane Medium, agent-board Small (Easy Small / Hard Medium), no route: surface"
fi

# --- R3: inherit-on-blank stated consistently (AC3) -------------------------------------
if want r3; then
  # The kickoff predicate lives in its own file so the control re-runs THE SHIPPED
  # ARM. Its superseded control copy tested only "inherit" + "no model" and skipped
  # the old-shape bar below, so gutting that bar left arm and control both green.
  cat >"$TMP/r3_inherit.py" <<'INHERITPY'
import re, sys
t = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read()).lower()
if not (re.search(r"no .?model.?", t) and "inherit" in t):
    sys.exit(1)
# the old shape — blank resolves to a literal — must be gone from kickoff
if re.search(r"no option checked[^.]{0,160}gpu-ai/", t) or re.search(r"blank[^.]{0,80}defaults? to gpu-ai", t):
    sys.exit(1)
INHERITPY
  for f in "$PK_SRC" "$PK_GEN"; do
    if ! python3 "$TMP/r3_inherit.py" "$f"; then
      fail "R3[AC3]: $f does not express the blank-Model(s) answer as NO model argument + inherit (ruling 8 / P3: inheritance is OpenCode V2's documented default — zero catalog knowledge, cannot drift; regression: the inherit clause is missing)"
    fi
  done
  for f in "$BD_SRC" "$BD_GEN"; do
    # models bullet: blank routes by inheritance citing agents-models
    python3 - "$f" <<'PY' \
      || fail "R3[AC3]: $f's Card-driven-kickoff models bullet does not route a blank Model(s) by inheritance (regression: the inherit clause is missing)"
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^- \*\*models\*\*(.*?)(?=^- \*\*|\Z)", t)
win = (m.group(1) if m else "").lower()
if not ("inherit" in win and re.search(r"no .?model", win)):
    sys.exit(1)
PY
    # spawn contract paragraph (Reconcile loop): the inherit case, one sentence
    python3 - "$f" <<'PY' \
      || fail "R3[AC3]: $f's Reconcile-loop spawn contract lacks the inherit case (blank Model(s) -> POST /api/session with NO model field) — the stripped-spawn-clause control shape this arm must catch"
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", t)
win = (m.group(0) if m else "").lower()
if not re.search(r"inherit", win):
    sys.exit(1)
PY
  done
  # The dead-route literals must be gone from the boards pair's routing prose
  # (C04 task: the two sentences hardcoding the route become alias/inherit).
  python3 - "$BD_SRC" "$SERVED" <<'PY' \
    || fail "R3[AC3]: the boards pair still names route literals in prose (the dead-route sentences are C04's to convert — R1 pins locality strictly, this leg keeps R3 honest when run alone)"
import sys
text = open(sys.argv[1], encoding="utf8").read()
sys.exit(1 if sys.argv[2] in text else 0)
PY
  for f in "$BD_SRC" "$BD_GEN"; do
    grep -qF "$SERVED" "$f" && fail "R3[AC3]: $f still hardcodes the served route literal in prose (alias/inherit wording replaces it — cite agents-models)"
  done
  # Control: remove the inherit wording from a kickoff copy and run THAT SHIPPED
  # CHECKER on it. Two fixes over the superseded version: it used
  # `sed 's/inherit/carry/'`, which replaces one occurrence per line and so left
  # "inherit" standing elsewhere in the file, and its predicate was a copy that
  # omitted the shipped arm's old-shape bar, so a gutted bar stayed green twice.
  python3 - "$PK_SRC" "$TMP/r3-noinherit.md" <<'STRIPPY' \
    || fail "R3 control: could not strip the inherit wording (fixture fault)"
import re, sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src, encoding="utf8").read()
stripped = re.sub(r"(?i)inherit\w*", "carry", text)
if stripped == text:
    print("fixture: no inherit wording present to strip"); sys.exit(3)
open(dst, "w", encoding="utf8").write(stripped)
STRIPPY
  if python3 "$TMP/r3_inherit.py" "$TMP/r3-noinherit.md" >/dev/null 2>&1; then
    fail "R3 control: a kickoff copy with every inherit token removed still passes the shipped checker — the inherit arm is vacuous"
  fi
  ok "R3[AC3]: blank Model(s) == pass no model + inherit, stated consistently in kickoff, the boards models bullet AND the spawn paragraph (sources + mirrors); route literals gone from boards prose"
fi

# --- R4: discovery-first block shape (AC2) -----------------------------------------------
if want r4; then
  cat >"$TMP/r4_discovery.py" <<'CHECKPY'
import re, sys
t = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read())
errs = []
if "GET /api/session/" not in t:
    errs.append("the own-model read `GET /api/session/…` is not spelled out")
if "data.model" not in t or not all(k in t for k in ("providerID", "variant")):
    errs.append("the data.model.{providerID,id,variant} shape is not named")
if not re.search(r"(?i)(live|provider)[^|]{0,80}/v1/models[^.]{0,120}(declared|opencode models|/api/model)", t):
    errs.append("the authority ORDERING (provider /v1/models live > declared catalog/opencode models > prose) is missing")
if not (re.search(r"(?i)advertise", t) and re.search(r"(?i)(refus|reject)", t) and re.search(r"(?i)only a step that (actually )?ran", t)):
    errs.append("the CEILING sentence is missing: a peers proxy can advertise an id its engine refuses, so only a step that actually ran (the session record) is proof")
if not (re.search(r"(?i)unattended", t) and re.search(r"(?i)(opencode models|curl)[^.]{0,160}(owner|interactive)", t)):
    errs.append("the GRANT TRUTH is missing: the session read is the only leg an unattended role's shell grant allows; `opencode models` / provider curl are owner/interactive legs")
if errs:
    print("; ".join(errs)); sys.exit(1)
CHECKPY
  if ! python3 "$TMP/r4_discovery.py" "$PM_SRC"; then
    fail "R4[AC2]: $PM_SRC lacks the discovery-first block in its required shape (regression: this is the answer to the card's 'agents consistently get obtaining this wrong', grounded on R2 [X-L4])"; fi
  # Control: cut the ceiling sentence and run THAT SHIPPED CHECKER on the copy.
  # The superseded version ran `sed 's/advertise/promote/'`, which replaces only
  # the first match per line, and the same sentence also reads "advertised the
  # long-context id" — still a (?i)advertise hit — so the mutated copy kept
  # passing and the control could only ever report itself vacuous.
  python3 - "$PM_SRC" "$TMP/r4-noceiling.md" <<'PLANTPY' \
    || fail "R4 control: could not cut the ceiling sentence (fixture fault)"
import sys
src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf8").readlines()
kept = [ln for ln in lines if "advertise" not in ln.lower()]
if len(kept) == len(lines):
    print("fixture: no line carries the ceiling sentence to cut"); sys.exit(3)
open(dst, "w", encoding="utf8").writelines(kept)
PLANTPY
  if python3 "$TMP/r4_discovery.py" "$TMP/r4-noceiling.md" >/dev/null 2>&1; then
    fail "R4 control: a copy with the ceiling sentence deleted still passes the shipped checker — the ceiling leg is vacuous"
  fi
  ok "R4[AC2]: discovery-first present — session read, authority ordering, ceiling sentence, grant truth (ceiling-strip control caught)"
fi

# --- R5: STATE slots — template + conventions prose (AC5) ---------------------------------
if want r5; then
  # The template-shape predicate lives in its own file so the control re-runs THE
  # SHIPPED ARM instead of a copy of it; the copy drifted the moment the arm grew.
  cat >"$TMP/r5_slots.py" <<'SLOTSPY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf8"))
k = d.get("kickoff")
if not isinstance(k, dict):
    print("no kickoff object in the template (the slot home must exist for every later agent)")
    sys.exit(1)
if "session_model" not in k:
    print("kickoff.session_model absent")
    sys.exit(1)
rm = k.get("resolved_models")
if not (isinstance(rm, dict) and {"route", "plan", "code", "context"} <= set(rm)):
    print(f"kickoff.resolved_models must carry route/plan/code/context, got {rm}")
    sys.exit(1)
SLOTSPY
  if ! python3 "$TMP/r5_slots.py" "$TEMPLATE"
  then fail "R5[AC5]: $TEMPLATE lacks kickoff.session_model / kickoff.resolved_models{route,plan,code} (regression: the null-value slots must exist — every later leg reads them from STATE.json instead of re-declaring literals)"; fi
  for f in "$PC_SRC" "$PC_GEN"; do
    grep -q 'resolved_models' "$f" \
      || fail "R5[AC5]: $f does not name the kickoff.session_model / kickoff.resolved_models slots (agents is where every later agent reads the STATE contract from)"
    grep -q 'session_model' "$f" \
      || fail "R5[AC5]: $f names resolved_models but not session_model (both slots are the contract)"
  done
  # Control: drop `context` from a template copy — the four-key leg bites.
  rc5=0
  python3 - "$TEMPLATE" "$TMP/r5-nocontext.json" <<'PY' || rc5=$?
import json, sys
d = json.load(open(sys.argv[1], encoding="utf8"))
try:
    del d["kickoff"]["resolved_models"]["context"]
except (KeyError, TypeError):
    print("fixture: resolved_models.context not present yet (live arm is red anyway)"); sys.exit(3)
json.dump(d, open(sys.argv[2], "w"))
PY
  if [ "$rc5" -eq 0 ]; then
    if python3 "$TMP/r5_slots.py" "$TMP/r5-nocontext.json" >/dev/null 2>&1; then
      fail "R5 control: a resolved_models dict missing 'context' still passes the SHIPPED checker — the key set is not actually enforced"
    fi
    ok "R5 control: dropping 'context' from resolved_models reddens the same checker"
  else
    printf 'note: R5 control deferred — the slots land with C04\n'
  fi
  ok "R5[AC5]: template carries kickoff.session_model + kickoff.resolved_models{route,plan,code,context}; agents names both (source + mirror)"
fi

# --- R6: limit.context declared-vs-resolved law (AC2, ruling 18) ---------------------------
if want r6; then
  # The law predicate lives in its own file so the controls below re-run THE SHIPPED
  # ARM. Their superseded copies re-implemented a fragment of it, so gutting the
  # arm still printed both control-ok and the arm's ok (D46 double green).
  cat >"$TMP/r6_law.py" <<'LAWPY'
import re, sys
t = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read())
errs = []
if not re.search(r"(?i)declared", t) or not re.search(r"(?i)resolved", t):
    errs.append("the declared-vs-resolved framing is missing")
if "262144" not in t or "524288" not in t:
    errs.append("the two catalog figures (262144 / 524288) must sit beside the law — the drift note's concrete case")
if not re.search(r"(?i)(catalog row|row of the .?resolved)[^.]{0,120}(context|window)|resolve[^.]{0,120}catalog row", t):
    errs.append("the sentence naming the catalog row OF THE RESOLVED id as the read source is missing")
if not re.search(r"(?i)(unattended|cannot probe)[^.]{0,160}(step that (actually )?ran|proven only by)", t):
    errs.append("the honest limit is missing: an unattended run cannot probe the provider — only a step that ran proves a window")
# DIRECTION (D46): a pin that only checks both figures are PRESENT cannot catch
# them being SWAPPED — that is exactly how the reversed pair shipped past R6.
# 262144 is the pack's TRAINED base; 524288 is what the catalog row DECLARES.
if not re.search(r"(?i)declar\w*[^0-9]{0,40}524288", t):
    errs.append("the direction is unpinned: the DECLARED figure must be 524288 (the shipped row's limit.context)")
if not re.search(r"(?i)262144[^0-9]{0,90}trained", t):
    errs.append("the direction is unpinned: 262144 must sit on the TRAINED-base side of the sentence")
if re.search(r"(?i)declar\w*[^0-9]{0,40}262144", t):
    errs.append("the direction is INVERTED: 262144 is presented as the declared value — it is the trained base")
if not re.search(r"(?i)direction[^.]{0,60}never to be inverted", t):
    errs.append("the clause stating the direction is never to be inverted is missing")
# Ruling 18's negative: a declared catalog value is never the authority on a lane.
# This is the leg the chunk spec's 'row is authoritative' mutant must trip. The bar
# is scoped to the CLAIM, not to the word: "authoritative" is ordinary English
# elsewhere in this skill family (the boards skill twice, 2-dependency-map, the
# aislop gate docs), and a file-wide bar fired on those and blamed the limit.context
# row for a sentence about something else entirely (N2). The [^.]{0,60} span keeps
# subject and claim inside one sentence, so a nearby word cannot create a hit.
auth = re.search(r"(?i)\b(row|figure|catalog|declared|table)[^.]{0,60}authoritative", t)
if auth:
    errs.append("the file presents a declared figure as the authority on a lane (\"" + auth.group(0).strip()[:80] + "\") — the limit.context value is declared, never authoritative (ruling 18)")
if errs:
    print("; ".join(errs)); sys.exit(1)
LAWPY
  if ! python3 "$TMP/r6_law.py" "$PM_SRC"
  then fail "R6[AC2]: agents-models lacks the limit.context law in its required shape (regression: the table figures are DECLARED catalog values; the effective window resolves once at kickoff from the catalog row of the RESOLVED id into kickoff.resolved_models.context, with the drift note — ruling 18)"; fi
  # Control 1 — the chunk spec's mutant: a copy asserting the catalog row IS
  # authoritative must redden. It runs the SHIPPED checker, not a copy of it.
  rc6=0
  python3 - "$PM_SRC" "$TMP/r6-authoritative.md" <<'AUTHPY' || rc6=$?
import re, sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src, encoding="utf8").read()
m = re.search(r"(?i)^[^\n]*catalog row[^\n]*$", text, re.M)
if not m:
    print("fixture: no catalog-row sentence to mutate"); sys.exit(3)
mutant = m.group(0) + " The catalog row is authoritative for the window a lane serves."
open(dst, "w", encoding="utf8").write(text[:m.start()] + mutant + text[m.end():])
AUTHPY
  if [ "$rc6" -eq 0 ]; then
    if python3 "$TMP/r6_law.py" "$TMP/r6-authoritative.md" >/dev/null 2>&1; then
      fail "R6 control: a copy asserting the catalog row is authoritative still passes the shipped checker — the law does not bar the static reading"
    fi
  else
    printf 'note: R6 authority mutant deferred — no catalog-row sentence to mutate\n'
  fi
  # Control 2 — erase one catalog figure: the shipped checker must notice.
  sed 's/262144/262k-declared-only/' "$PM_SRC" >"$TMP/r6-static.md"
  if cmp -s "$PM_SRC" "$TMP/r6-static.md"; then
    printf 'note: R6 figure control deferred — the law text lands with C04\n'
  else
    if python3 "$TMP/r6_law.py" "$TMP/r6-static.md" >/dev/null 2>&1; then
      fail "R6 control: erasing a catalog figure still passes the shipped checker — the figures are not actually pinned"
    fi
  fi
  # Control 3 (D46) — the swap the review actually found: figures reversed.
  # The shipped checker must reject the inverted direction, not just the absence.
  rc6d=0
  python3 - "$PM_SRC" "$TMP/r6-swapped.md" <<'SWAPPY' || rc6d=$?
import sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src, encoding="utf8").read()
if "262144" not in text or "524288" not in text:
    print("fixture: figures not both present yet (live arm is red anyway)"); sys.exit(3)
open(dst, "w", encoding="utf8").write(text.replace("262144", "@@A@@").replace("524288", "262144").replace("@@A@@", "524288"))
SWAPPY
  if [ "$rc6d" -eq 0 ]; then
    if python3 "$TMP/r6_law.py" "$TMP/r6-swapped.md" >/dev/null 2>&1; then
      fail "R6 control: the two figures swapped back still pass the shipped checker — the direction is not pinned (D46)"
    fi
  else
    printf 'note: R6 swap mutant deferred — the figures land with C04\n'
  fi
  ok "R6[AC2]: declared-vs-resolved limit.context law present, DIRECTION pinned (524288 declared / 262144 trained, never-invertible clause), catalog-row read source + unattended honest limit; controls caught: row-is-authoritative mutant, figure erase, figure swap"
fi

# --- R7: frontmatter stasis — no agent source carries a model row (AC4) -------
if want r7; then
  # Q-C (owner ruling 2026-12-11) deletes the nine V1 stage sources, and they
  # were the LAST two model-row carriers (3-plan/6-review, the Q7 keeps). So the
  # map's expectation is now zero rows for EVERY file: the tree ships no
  # frontmatter model override at all and every lane inherits the launcher's
  # session model (cf-178 ruling 17's shape, applied to the whole population).
  # Deletion-triggered: RED while the two keeps stand, green at the rm.
  # The map leg lives in its own file and takes the tree to scan as an argument,
  # so the control runs THE SHIPPED LEG over a fabricated tree. Its superseded
  # copy held a fragment of the predicate, so gutting this leg left both the arm
  # and the control green (the review's double false green).
  cat >"$TMP/r7_rows.py" <<'ROWSPY'
import glob, os, re, sys
SUBDIR = sys.argv[1] if len(sys.argv) > 1 else ".rulesync/subagents"
pattern = os.path.join(SUBDIR, "*.md")
# The post-Q-C population, pinned by name (gate ruling Q-C deletes the nine V1
# stage sources; the list is what remains). A name-anchored map is what gives this
# leg BOTH directions: a lane that disappears reddens (loss), a lane that appears
# reddens (population), and any model: row reddens (the zero-row law). V1_PENDING
# tolerates the nine only while they still exist, so the leg is red BEFORE the
# coord rm for the model rows it must see go, never for the deletion it awaits.
V1_PENDING = {"0-pipeline.md", "1-feature-generation.md", "2-dependency-map.md",
              "3-plan.md", "4-tdd.md", "5-write-code.md", "6-review.md",
              "7a-docs-user.md", "7b-docs-dev.md"}
EXPECTED = {
    "agent-board.md", "agent-board-coord.md", "agent-variant-coord.md",
    "agent-card-reconcile.md",
    "agent-dep-coord.md",  # AD-379 C04's new lane (owner ruling Q5)
    "agent-dep-mgr.md",  # AD-296 C12's new lane
    "agent-deploy.md", "agent-dev.md", "agent-explore.md", "agent-fuser.md", "agent-plan.md",
    "agent-research.md", "agent-review.md", "agent-test.md",
    # AD-296 C02: the standalone collapse — ask/code/code-pr/debug/dev-local/
    # dev-pr retired into planner/dev/review/admin; the map re-pins with the
    # population, both directions intact.
    "admin.md", "dev.md", "planner.md", "review.md"}
present = sorted(p.split("/")[-1] for p in glob.glob(os.path.join(SUBDIR, "*.md")))
missing = sorted(EXPECTED - set(present))
if missing:
    print(f"expected lanes absent from {SUBDIR}: {missing} — the map is name-anchored, so a lost lane cannot pass silently"); sys.exit(1)
unmapped = sorted(set(present) - EXPECTED - V1_PENDING)
if unmapped:
    print(f"files outside the pinned cf-197 population: {unmapped} — re-pin deliberately, never let the map ignore a lane"); sys.exit(1)
EXPECT = {f: 0 for f in present}
bad = []
for path in sorted(glob.glob(pattern)):
    text = open(path, encoding="utf8").read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    fm = m.group(1) if m else ""
    # both shapes: nested `  model:` (opencode: block) and top-level `model:`
    n = len(re.findall(r"(?m)^\s*model:", fm))
    want_n = EXPECT.get(path.split("/")[-1])
    if want_n is None:
        bad.append(f"{path}: not in the shipped map (new agent file — re-pin deliberately)")
    elif n != want_n:
        bad.append(f"{path}: {n} model rows, want {want_n}")
if bad:
    print("; ".join(bad)); sys.exit(1)
print("model-rows-ok")
ROWSPY
  if ! python3 "$TMP/r7_rows.py"
  then fail "R7[AC4, Q-C re-pin]: an agent source carries a model: row (the post-Q-C law is ZERO rows anywhere — the last two carriers, 3-plan/6-review, are deleted by gate ruling Q-C; red until that rm lands) — detail: see the map leg's line above; historical regression: ruling 17 deleted the seven radiance rows from 0-pipeline/1-feature-generation/2-dependency-map/4-tdd/5-write-code/7a-docs-user/7b-docs-dev — ruling 17: those rows carry the retired id and cannot launch today; 3-plan/6-review keep their openrouter rows)"; fi
  # Mirror side, era-aware: a mirror whose SOURCE still exists must not carry a
  # row (nothing may). A mirror whose source Q-C already deleted is an orphan
  # waiting for C06's `rulesync generate` (delete:true) — a dated lag-skip, not a
  # pass, and agent-perms A24 reports the same set from the roster walk.
  orphan_mirrors=""
  for f in .opencode/agents/*.md; do
    grep -qE '^\s*model:' "$f" || continue
    base=$(basename "$f")
    if [ -f ".rulesync/subagents/$base" ]; then
      fail "R7[AC4, Q-C]: $f carries a model row and its source still exists — no agent may pin a model id (the catalog retires them; every lane inherits)"
    fi
    orphan_mirrors="$orphan_mirrors $base"
  done
  if [ -n "${orphan_mirrors// /}" ]; then
    printf 'skip: %s\n' "R7[Q-C lag]:$orphan_mirrors — mirror(s) still carry a model row whose source Q-C deleted; C06's rulesync generate (delete:true) removes them, no pair is compared meanwhile"
  fi
  # Control: stage a COPY OF THE WHOLE TREE, prove the clean copy passes the
  # shipped leg (so the staging is faithful), then plant a top-level model row on
  # agent-coord and run THE SAME SHIPPED LEG over the tree. A hand-copied
  # predicate goes green whenever the leg itself is gutted; this cannot.
  rm -rf "$TMP/r7-tree"
  mkdir -p "$TMP/r7-tree"
  cp .rulesync/subagents/*.md "$TMP/r7-tree/" \
    || fail "R7 control: could not stage the tree (fixture fault)"
  if ! python3 "$TMP/r7_rows.py" "$TMP/r7-tree" >/dev/null 2>&1; then
    fail "R7 control: the staged copy of a passing tree fails the shipped leg — the control harness is broken, not the arm"
  fi
  # AD-386 C04: the plant rides a survivor lane.
  python3 - "$TMP/r7-tree/agent-board-coord.md" <<'PLANT2PY' \
    || fail "R7 control: could not plant the row (fixture fault)"
import sys
path = sys.argv[1]
text = open(path, encoding="utf8").read()
planted = text.replace("---\n", "---\nmodel: gpu-ai/planted\n", 1)
if planted == text:
    print("fixture: no frontmatter to plant into"); sys.exit(3)
open(path, "w", encoding="utf8").write(planted)
PLANT2PY
  if python3 "$TMP/r7_rows.py" "$TMP/r7-tree" >/dev/null 2>&1; then
    fail "R7 control: a planted model row on the survivor lane escapes the SHIPPED map leg — vacuous"
  fi
  ok "R7 control: planting a model row on a survivor lane reddens the shipped map leg (staged-tree control)"
  # Second plant, opposite direction, on its OWN fresh staged tree (a shared tree
  # would not isolate the leg): the map's other half is a LOST row. Without this
  # the leg could count rows only upward and a silent deletion of one of the two
  # sanctioned rows — the shape a careless ruling-17 follow-up would produce —
  # would pass.
  # Loss direction, re-aimed at a surviving lane (Q-C leaves no sanctioned model
  # row to strip, so the population itself carries this direction): a survivor
  # removed from an otherwise-clean tree must redden the name-anchored map.
  rm -rf "$TMP/r7-tree-loss"
  mkdir -p "$TMP/r7-tree-loss"
  cp .rulesync/subagents/*.md "$TMP/r7-tree-loss/" \
    || fail "R7 control: could not stage the loss-direction tree (fixture fault)"
  rm -f "$TMP/r7-tree-loss/agent-plan.md" \
    || fail "R7 control: could not remove the survivor (fixture fault)"
  if python3 "$TMP/r7_rows.py" "$TMP/r7-tree-loss" >/dev/null 2>&1; then
    fail "R7 control: deleting the surviving agent-plan.md lane escapes the SHIPPED map leg — the map ignores a lost lane (vacuous)"
  fi
  ok "R7 control: deleting a surviving lane (agent-plan.md) reddens the shipped map leg (loss-direction control, re-aimed at the post-Q-C population)"
  # Third direction, added with the Q-C re-pin: with a zero-row law the old
  # loss case has no subject, so the population itself is what must be watched.
  # An unmapped new file has to redden the shipped leg, or the map would silently
  # ignore a lane that joins after the re-pin.
  rm -rf "$TMP/r7-tree-new"
  mkdir -p "$TMP/r7-tree-new"
  cp .rulesync/subagents/*.md "$TMP/r7-tree-new/" \
    || fail "R7 control: could not stage the population tree (fixture fault)"
  cp "$TMP/r7-tree-new/agent-plan.md" "$TMP/r7-tree-new/9-zz-newlane.md" \
    || fail "R7 control: could not stage the new file (fixture fault)"
  if python3 "$TMP/r7_rows.py" "$TMP/r7-tree-new" >/dev/null 2>&1; then
    fail "R7 control: a new unmapped agent file escapes the shipped map leg — the map ignores population drift (vacuous)"
  fi
  ok "R7 control: an unmapped new lane file reddens the shipped map leg (population-direction control)"
  ok "R7[AC4, Q-C re-pin]: no agent source carries a model row anywhere (zero-row law over the $(ls .rulesync/subagents/*.md | wc -l)-file map), orphan mirrors reported as a dated C06 lag, and the shipped map leg reddens on a planted row, a stripped row and an unmapped new file"
fi

# --- R8: live shape-only session read (where the runner grants it) --------------------------
if want r8; then
  if [ -z "${OPENCODE_SESSION_ID:-}" ] || ! command -v opencode >/dev/null 2>&1; then
    printf 'skip: R8 — OPENCODE_SESSION_ID unset or opencode CLI absent (shape read is runner-gated; a bare shell cannot and must not reach it)\n'
    ok "R8[shape]: skipped with reason (environment lacks the grant/session)"
  else
    rc=0
    timeout 30 opencode api get "/api/session/$OPENCODE_SESSION_ID" >"$TMP/r8.json" 2>"$TMP/r8.err" || rc=$?
    if [ "$rc" -ne 0 ]; then
      printf 'skip: R8 — session read failed (%s) — runner without the grant/permission, not a shape violation\n' "$(head -c 160 "$TMP/r8.err" 2>/dev/null || echo unknown)"
      ok "R8[shape]: skipped with reason (read not permitted here)"
    else
      r8rc=0
      python3 - "$TMP/r8.json" <<'PY' >"$TMP/r8.verdict" || r8rc=$?
import json, sys
d = json.load(open(sys.argv[1], encoding="utf8"))
m = (d.get("data") or {}).get("model")
# [AD-437 cascade, dated: a runtime whose session record carries NO model
# object (data.model absent/null — model routing rides the agent config) is
# the runtime's shape, not a broken read: exit 2 = skip with reason. The shape
# arm grades records that DO carry one.]
if m is None:
    print("shape-skip: runtime without a model object in the session record")
    sys.exit(2)
missing = [k for k in ("providerID", "id", "variant") if k not in m]
assert not missing, f"missing keys {missing}"
print("shape-ok keys=present (values not printed — catalog churn is expected, only the SHAPE is pinned)")
PY
      if [ "$r8rc" -eq 2 ]; then
        cat "$TMP/r8.verdict"
        ok "R8[shape]: skipped with reason (runtime record carries no model object — not a shape violation)"
      elif [ "$r8rc" -ne 0 ]; then
        fail "R8[shape]: GET /api/session/<id> answered but data.model lacks providerID/id/variant — the discovery-first prose would be teaching a broken read"
      else
        cat "$TMP/r8.verdict"
        ok "R8[shape]: GET /api/session/<own id> answers data.model.{providerID,id,variant} (shape asserted, never a value)"
      fi
      [ -s "$TMP/r8.json" ] && rm -f "$TMP/r8.json" || true
    fi
  fi
fi

printf 'PASS: cf-178 C04 routing-durability checks (%d ok)\n' "$checks"
