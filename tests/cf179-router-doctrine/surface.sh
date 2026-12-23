#!/usr/bin/env bash
# cf-179 C05 — agent-context doctrine surface (chunks/C05.md Tests): the D15
# loud-502 amendment lands SCOPED and DATED, the llama-swap-era loud law
# survives verbatim (it is still every client's path this run), the alias
# table's live targets stay raw served ids (the route: flip is T1's, not this
# run's), and the loop files stay byte-unchanged (D17: the runner literal
# moves only at the transition).
#
# Dated 2026-12-22 (AD-441 C03): c3 is re-pointed — the live 77-row alias
# table is retired and the arm grades the dated AD-441 retirement record
# (removal set + tier-pick replacement) in source and mirror instead.
#
# Designed-red until C05 lands (c1/c3-note arms). c2's needles exist TODAY and
# must stay green through C05; c4 pins the loop files TODAY and they must stay
# byte-identical through the whole run.
#
# cf-205 (2026-12-11) note on scope, so nobody hunts for a missing arm here:
# this suite keeps its four arms and its bare run stays the C01..C05 bar the
# chunk ACs name. The cf-205 extension of c3's raw-served-id law across the
# GROWN alias table (18 role rows + 8 tier rows, incl. the `-q435` names c3's
# `[a-z-]+` regex cannot see) is graded by
# charts/litellm/tests/test_alias_surface.py::test_cf205_alias_trio_parity,
# which reads the same table and cross-checks it against the rendered alias and
# the catalog row — the trio rule no grep subset could state.
#
# cf-205 C11 era re-pin (2026-12-13, owner ruling D-P34, chunks/C11.md AC2):
# the doctrine rewrite retires the seven legacy routes to DATED retirement rows
# (route:planning→route:plan supersession, the runner row's D17 law recorded on
# its retirement row, route:large-context out with the D-P34 chain re-target).
# c3's existence tuple therefore reads the planning lineage era-tolerantly and
# keeps the keys the rewrite keeps (code, coord, coord-hard, dev); the D17
# runner law is graded on the live row BEFORE C11 and on its dated retirement
# record AFTER (transition law + the recorded `route:coord` T1-successor
# recommendation). The `→ fail loud` byte the teeth sed anchors on survives on
# the long-context grammar rows (chunks/C11.md AC2 verified — the sim of the
# rewrite carries it on every one of the 40 long-context rows).
#
# Run from the repo root:
#   bash tests/cf179-router-doctrine/surface.sh           # c1..c4
#   bash tests/cf179-router-doctrine/surface.sh c1        # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=".rulesync/skills/pipeline-models/SKILL.md"
MIRROR=".opencode/skills/pipeline-models/SKILL.md"
LOOPR=".agents/loops/card-reconcile.md"
LOOPW=".agents/loops/pipeline-worker.md"
# Full-file sha256 captured by the agent-test session on 2026-12-09 (the
# pre-C05 tip). C05 touches NO loop file (D17); a legit future runner-row move
# is T1's, and it re-pins these constants in that ticket's own test act.
PRE_LOOPR_SHA=492baa8ac7811dcfcf4ab665ee44279a7bfe82cdbe5b197036e118cdad29db4f
# C10-repin (cf-197 R2-3, owner-authorized commit ccac17c9f): the WHOLE-FILE
# pin on the RETIRED loop file (PRE_LOOPW_SHA=6994088e…) is replaced by a
# SCOPED scheduler-state seal — sha256 over the normalized triple
# "enabled=%s|schedule=%s|model=%s" read from the frontmatter. Chosen scope,
# not re-capture: the leg's PURPOSE is scheduler immutability (enabled:false
# stays off, the hourly one-writer cadence stays, the owner-ruled runner row
# stays), and ccac17c9f proved the prose was never truly frozen — R2-3 moved
# the operand row to the surviving -local lane, and dated doctrine notes must
# keep landing here. The triple seal reddens on ANY scheduler-row move (the
# teeth below plant one) while tolerating exactly the prose class the owner
# authorizes; the operand VALUE is pinned where it lives (tests/cf178-loops
# s-leg asserts agent == agent-local-coord) and retired-name hygiene in
# active code by cf197 t33. Re-capturing a whole-file hash instead would have
# pinned the prose again and re-reddened on the next authorized note.
PRE_LOOPW_SCHED=6da78c82ffe9283dd81346ac0bd6aa35e2100fc192bafb690a1cd23476deaad8

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4; do WANT["c$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^c[1-4]$ ]] || fail "unknown check id '$a' (expected C1..C4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

WORK=$(mktemp -d /tmp/opencode/cf179-doctrine.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- c1: the scoped, dated revocation sentence (AC4 half 1) -----------------------
if want c1; then
  cat >"$WORK/c1win.py" <<'PY'
import sys, re
path = sys.argv[1]
text = open(path, encoding="utf8").read().lower()
# Window law (tests/pipeline-models win.py precedent): the four tokens must
# sit inside one <=900-char window — the sentence must tie the REVOCATION to
# the ai-router PATH, the DATE and the loud-502 law it revokes, not scatter.
tokens = ["ai-router", "loud", "revok", "2026-12-09"]
positions = [m.start() for m in re.finditer(re.escape(tokens[0]), text)]
if not any(all(t in text[pos:pos + 900] for t in tokens[1:]) for pos in positions):
    print("REVOKE-SENTENCE-MISSING: no <=900-char window carries ai-router + loud + revoked + 2026-12-09 — the D15 amendment must be one quotable dated sentence")
    sys.exit(1)
print("c1-ok")
PY
  out=$(python3 "$WORK/c1win.py" "$SRC" 2>&1) || fail "c1[AC4-1] (C05 pending until green): $out"
  [ -f "$MIRROR" ] && { grep -qiE 'revoked' "$MIRROR" || fail "c1[AC4-1]: $SRC carries the amendment but the generated mirror $MIRROR does not — rulesync generate was not committed with the sources"; }
  # Teeth: strip every line mentioning revocation -> the window closes.
  grep -viE 'revok' "$SRC" >"$WORK/c1-plant.md"
  python3 "$WORK/c1win.py" "$WORK/c1-plant.md" >/dev/null 2>&1 \
    && fail "c1 teeth: a revocation-stripped copy still passes — the window arm is an always-pass"
  ok "c1[AC4-1]: the ai-router-path loud-502 REVOCATION is one dated (2026-12-09) quotable sentence in the source and its mirror; the revocation-stripped plant reddens"
fi

# --- c2: the llama-swap-era loud sentences survive verbatim (AC4 half 2) -----------
if want c2; then
  for f in "$SRC" "$MIRROR"; do
    grep -qF 'neither health-checks nor hides peers' "$f" \
      || fail "c2[AC4-2]: $f lost the llama-swap-era sentence 'neither health-checks nor hides peers' — the loud-502 law stays VERBATIM on the llama-swap path, which is every client's path until T1 (D15's second half)"
    grep -qE 'loud, never silent' "$f" \
      || fail "c2[AC4-2]: $f lost the 'loud, never silent' clause (the pipeline prose that QUOTES the resting-lane behavior must keep quoting a real behavior)"
  done
  # Teeth: strip the sentence from a copy -> red.
  grep -vF 'neither health-checks nor hides peers' "$SRC" >"$WORK/c2-plant.md"
  grep -qF 'neither health-checks nor hides peers' "$WORK/c2-plant.md" \
    && fail "c2 teeth: the planted strip did not remove the needle — vacuous"
  ok "c2[AC4-2]: the llama-swap-era loud-502 sentences stand verbatim in source and mirror (the amendment is scoped, not a replacement)"
fi

# --- c3: alias table retired with AD-441 (C03 re-point, dated 2026-12-22) ------
# The live 77-row alias table graded here through AD-437 is removed with
# AD-441: all 11 bases x 7 variants, keep set 0. This arm now grades the
# dated AD-441 retirement record that replaces it — the removal set and
# the tier-pick replacement, in source and mirror — plus the surviving
# dated-history facts the old arm also held (the provision note and the
# D17 route:runner retirement row). The old route-centric / backend-read
# pin shape has no live subject left; re-pointing it onto the record is
# the AD-441 disposition, not a weakening of a still-live law.
if want c3; then
  cat >"$WORK/c3check.py" <<'PY'
import sys, re
path = sys.argv[1]
text = open(path, encoding="utf8").read()
lines = text.splitlines()
errs = []
if "## Alias table — retired with AD-441" not in text:
    errs.append("no '## Alias table — retired with AD-441' heading — the retired table must be replaced by a dated AD-441 record")
for base in ("coord", "explore", "research", "plan", "test", "code", "dev",
             "review-full", "deploy", "debug", "review-chunk"):
    if base not in text or "11 bases" not in text or "7 variants" not in text:
        errs.append(f"retirement record does not name the removal set (11 bases x 7 variants, incl. {base})")
        break
if not re.search(r"keep set is 0", text):
    errs.append("retirement record does not state the keep set is 0 route rows")
live = [ln for ln in lines if re.match(r"^\|\s*`(route:[a-z0-9-]+)`\s*\|", ln)]
if live:
    errs.append(f"live route: table rows survive the AD-441 removal: {live[:3]}… ({len(live)})")
for pick in ("gpu-ai/Small", "gpu-ai/Medium", "gpu-ai/Large", "gpu-ai/Experiment"):
    if pick not in text:
        errs.append(f"retirement record / tier surface does not name the replacement pick {pick}")
if not (re.search(r"route:\*", text) and re.search(r"provision", text, re.I)):
    errs.append("the dated provision note beside the (retired) table is missing — dated history must stand")
rec = next((ln for ln in lines
            if re.match(r"^\|\s*`route:runner`\s*\(retired \d{4}-\d{2}-\d{2}", ln)), None)
if rec is None:
    errs.append("route:runner is no longer a dated retirement row — the D17 record must survive the AD-441 rewrite")
elif "transition" not in rec.lower() or "`route:coord`" not in rec:
    errs.append("the route:runner retirement row lost the D17 effective-at-transition law or the recorded route:coord T1-successor recommendation")
print(";".join(errs) if errs else "c3-ok")
sys.exit(1 if errs else 0)
PY
  python3 "$WORK/c3check.py" "$SRC" || fail "c3[AD-441 C03]: the alias-table retirement record is off the ruled shape (reason above)"
  [ -f "$MIRROR" ] && python3 "$WORK/c3check.py" "$MIRROR" >/dev/null 2>&1 \
    || fail "c3[AD-441 C03]: $SRC carries the retirement record but the generated mirror $MIRROR does not — rulesync generate was not committed with the sources"
  # Teeth: a plant resurrecting a live route: table row must redden.
  cp "$SRC" "$WORK/c3-plant.md"
  printf '| `route:coord` | resurrected live row | Smart leg |\n' >>"$WORK/c3-plant.md"
  python3 "$WORK/c3check.py" "$WORK/c3-plant.md" >/dev/null 2>&1 \
    && fail "c3 teeth: a resurrected live route: row still passed — the retirement arm is an always-pass"
  ok "c3 teeth: a resurrected live route: row reddens the same checker"
  ok "c3[AD-441 C03]: the 77-row alias table is retired by a dated record naming all 11 bases x 7 variants (keep set 0) and the four gpu-ai tier picks, in source and mirror; the dated provision note and the D17 route:runner retirement row stand"
fi
# --- c4: loop-file scheduler state immutable (AC3, D17; C10-repin scope) ----------
if want c4; then
  got_r=$(sha256sum "$LOOPR" | cut -d' ' -f1)
  [ "$got_r" = "$PRE_LOOPR_SHA" ] \
    || fail "c4[AC3]: $LOOPR changed ($(printf '%s' "$got_r" | cut -c1-12)…, want $PRE_LOOPR_SHA) — D17 keeps the runner literal at the served id THIS run; the move to gpu-ai/route:runner is transition-card T1's with the 2026-12-09 ruling as its authority"
  cat >"$WORK/c4sched.py" <<'PY'
import hashlib, re, sys, yaml
t = open(sys.argv[1], encoding="utf8").read()
fm = yaml.safe_load(re.match(r"^---\n(.*?)\n---\n", t, re.S).group(1))
bundle = "enabled=%s|schedule=%s|model=%s" % (fm.get("enabled"), fm.get("schedule"), fm.get("model"))
sys.stdout.write(hashlib.sha256(bundle.encode()).hexdigest())
PY
  got_w=$(python3 "$WORK/c4sched.py" "$LOOPW")
  [ "$got_w" = "$PRE_LOOPW_SCHED" ] \
    || fail "c4[AC3]: $LOOPW scheduler state moved ($(printf '%s' "$got_w" | cut -c1-12)…, want $PRE_LOOPW_SCHED) — enabled/schedule/model of the retired loop must not move without an owner scheduler ruling; the prose is owner-authorizable (ccac17c9f), the scheduler triple is not (cf-197 C10-repin)"
  # Teeth BOTH ways — the scope must be exactly the scheduler rows:
  #  (a) a planted model-row move MUST change the seal;
  sed 's|model: gpu-ai/qwen3\.8-flash-next-radiance-long-context|model: gpu-ai/route:runner|' "$LOOPW" >"$WORK/c4-model.md"
  grep -q 'gpu-ai/route:runner' "$WORK/c4-model.md" \
    || fail "c4 teeth: the sed could not plant a model move (loop row text moved — re-anchor)"
  [ "$(python3 "$WORK/c4sched.py" "$WORK/c4-model.md")" != "$PRE_LOOPW_SCHED" ] \
    || fail "c4 teeth: the planted model move left the scheduler seal UNCHANGED — the scoped arm is inert"
  #  (b) the OWNER-AUTHORIZED operand-prose class must NOT move the seal —
  #      proving the scope holds the scheduler rows only, not the whole file.
  #      Two authorized moves so far: ccac17c9f (R2-3, to the surviving -local
  #      lane) and the PR-FLIP owner directive of 2026-12-12, commit e613594e6
  #      (to -pr, the board family's ruled default). The live row is now -pr,
  #      so the planted non-scheduler delta is -pr -> -local (the reverse of
  #      the ruled move — direction is irrelevant, only the scope is proved).
  sed 's|^agent: agent-board-coord-pr$|agent: agent-local-coord|' "$LOOPW" >"$WORK/c4-prose.md"
  grep -q '^agent: agent-local-coord$' "$WORK/c4-prose.md" \
    || fail "c4 teeth: the sed could not plant an operand move (loop row text moved — re-anchor)"
  [ "$(python3 "$WORK/c4sched.py" "$WORK/c4-prose.md")" = "$PRE_LOOPW_SCHED" ] \
    || fail "c4 teeth: an operand-only (non-scheduler) edit moved the seal — the extraction is over-broad"
  #  (c) the LOOPR full-file freeze still bites: planted runner-literal move.
  sed 's|gpu-ai/qwen3\.8-flash-next-radiance-long-context|gpu-ai/route:runner|' "$LOOPR" >"$WORK/c4-plant.md"
  planted=$(sha256sum "$WORK/c4-plant.md" | cut -d' ' -f1)
  [ "$planted" != "$PRE_LOOPR_SHA" ] \
    || fail "c4 teeth: the planted route:runner row produced the pinned hash — harness broken"
  grep -q 'gpu-ai/route:runner' "$WORK/c4-plant.md" \
    || fail "c4 teeth: the sed could not plant (loop row text moved — re-anchor)"
  ok "c4[AC3]: $LOOPR byte-identical to the pre-C05 fingerprint (D17 effective-at-transition); $LOOPW scheduler seal (enabled/schedule/model) intact while its owner-authorized prose moves; planted model moves redden, operand moves pass, cf178-loops pins the operand value, cf197 t33 the retired-literal hygiene"
fi

printf 'PASS: cf-179 router-doctrine checks (%d ok)\n' "$checks"
