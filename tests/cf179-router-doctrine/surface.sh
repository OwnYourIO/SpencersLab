#!/usr/bin/env bash
# cf-179 C05 — agent-context doctrine surface (chunks/C05.md Tests): the D15
# loud-502 amendment lands SCOPED and DATED, the llama-swap-era loud law
# survives verbatim (it is still every client's path this run), the alias
# table's live targets stay raw served ids (the route: flip is T1's, not this
# run's), and the loop files stay byte-unchanged (D17: the runner literal
# moves only at the transition).
#
# Current-law re-pin (2026-12-28, feat-planning-medium): the dated
# loud-502 revocation and the verbatim llama-swap loud law are history,
# not live law, and the route:* alias table is gone. c1 grades the
# surviving ai-router front-config class law, c2 the surviving
# gpu-llama / llama-swap path law beside the class-lane table, and c3
# the tier-pick-only surface (four picks, Role defaults, no route:
# surface) in source and mirror. c4 pins the loop files TODAY and they
# must stay byte-identical through the whole run.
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

SRC=".rulesync/skills/agents-models/SKILL.md"
MIRROR=".opencode/skills/agents-models/SKILL.md"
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

# --- c1: the ai-router front-config class law (current-law re-pin) ----------------
if want c1; then
  cat >"$WORK/c1win.py" <<'PY'
import sys, re
path = sys.argv[1]
text = re.sub(r"\s+", " ", open(path, encoding="utf8").read()).lower()
# Window law (tests/pipeline-models win.py precedent): the tokens must sit
# inside one <=900-char window — the class law must tie the ai-router
# PATH to the front-config property and the non-forwarding of a
# client-sent priority, not scatter.
tokens = ["ai-router", "front-config", "not a client field", "not forwarded"]
positions = [m.start() for m in re.finditer(re.escape(tokens[0]), text)]
if not any(all(t in text[pos:pos + 900] for t in tokens[1:]) for pos in positions):
    print("FRONT-CONFIG-LAW-MISSING: no <=900-char window carries ai-router + front-config + not-a-client-field + not-forwarded")
    sys.exit(1)
print("c1-ok")
PY
  out=$(python3 "$WORK/c1win.py" "$SRC" 2>&1) || fail "c1: $out"
  [ -f "$MIRROR" ] && { grep -qiE 'front-config' "$MIRROR" || fail "c1: $SRC carries the front-config class law but the generated mirror $MIRROR does not — rulesync generate was not committed with the sources"; }
  # Teeth: strip every line carrying the front-config law -> the window closes.
  grep -viE 'front-config' "$SRC" >"$WORK/c1-plant.md"
  python3 "$WORK/c1win.py" "$WORK/c1-plant.md" >/dev/null 2>&1 \
    && fail "c1 teeth: a front-config-stripped copy still passes — the window arm is an always-pass"
  ok "c1: the ai-router class law (front-config property, client-sent priority not forwarded) is one quotable passage in the source and its mirror; the stripped plant reddens"
fi

# --- c2: the gpu-llama / llama-swap path law beside the class-lane table -----------
# Current law: the class-lane table stays the law for the gpu-llama
# provider's picks on the llama-swap path, while the ai-router path
# (c1) carries the class front-side. The dated loud-502 sentences this
# arm used to quote verbatim are history and have no live subject.
if want c2; then
  cat >"$WORK/c2check.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
flat = re.sub(r"\s+", " ", text).lower()
errs = []
# The provider posture: gpu-llama addresses the llama-swap host, keyless.
if not any("llama-swap" in flat[p:p + 400] and "keyless" in flat[p:p + 400]
           for p in (m.start() for m in re.finditer("gpu-llama", flat))):
    errs.append("no passage pairs gpu-llama with the llama-swap host and the keyless law")
m = re.search(r"(?ms)^## Class-lane model table[^\n]*\n(.*?)(?=^## |\Z)", text)
if not m:
    errs.append("no '## Class-lane model table' section")
else:
    sec = m.group(1)
    for word, tier in (("Interactive", "1"), ("Urgent", "2"), ("High", "3"),
                       ("Low", "5")):
        row = next((ln for ln in sec.splitlines()
                    if ln.startswith("|") and f"`{word}`" in ln and f"| {tier} " in ln), None)
        if not row:
            errs.append(f"class-lane table lacks the {word} tier row")
    if not any(ln.startswith("|") and "`Default`" in ln and "| 4 Normal" in ln
               for ln in sec.splitlines()):
        errs.append("class-lane table lacks the Default (4 Normal) tier row")
    if "background" not in sec.lower() or "qwen3.8-27b-q4" not in sec:
        errs.append("class-lane table lacks the background leg (qwen3.8-27b-q4)")
    if "stays the law for the `gpu-llama` provider" not in re.sub(r"\s+", " ", sec):
        errs.append("the table is not stated as the law for the gpu-llama provider's picks on the llama-swap path")
if errs:
    print(";".join(errs)); sys.exit(1)
print("c2-ok")
PY
  for f in "$SRC" "$MIRROR"; do
    python3 "$WORK/c2check.py" "$f" >/dev/null 2>&1 \
      || fail "c2: $f lost the gpu-llama/llama-swap path law or the class-lane table (the table stays the law for gpu-llama picks; the ai-router front-config law is c1's)"
  done
  # Teeth: strip every gpu-llama line from a copy -> the shipped checker reddens.
  grep -vF 'gpu-llama' "$SRC" >"$WORK/c2-plant.md"
  grep -qF 'gpu-llama' "$WORK/c2-plant.md" \
    && fail "c2 teeth: the planted strip did not remove the needle — vacuous"
  python3 "$WORK/c2check.py" "$WORK/c2-plant.md" >/dev/null 2>&1 \
    && fail "c2 teeth: a gpu-llama-stripped copy still passes — the path-law arm is an always-pass"
  ok "c2: the gpu-llama keyless llama-swap law and the class-lane table (five tiers + background leg, law for gpu-llama picks) stand in source and mirror; the stripped plant reddens"
fi

# --- c3: tier-pick-only surface (current-law re-pin) ---------------------------
# The route:* alias table and its retirement records are history. The
# current law this arm grades: exactly four tier picks, Role defaults
# on picks (planning lane Medium, agent-board Small), Model Map wins
# the lane, and no route: surface anywhere in the contract.
if want c3; then
  cat >"$WORK/c3check.py" <<'PY'
import sys, re
path = sys.argv[1]
text = open(path, encoding="utf8").read()
errs = []
m = re.search(r"(?ms)^## Tier picks[^\n]*\n(.*?)(?=^## |\Z)", text)
if not m:
    errs.append("no '## Tier picks' section")
else:
    picks = sorted(re.findall(r"^\|\s*`(gpu-ai/(?:Small|Medium|Large|Experiment))`\s*\|", m.group(1), re.M))
    if picks != ["gpu-ai/Experiment", "gpu-ai/Large", "gpu-ai/Medium", "gpu-ai/Small"]:
        errs.append(f"Tier picks census is {picks}, want exactly the four tier picks")
if "route:" in text:
    errs.append("a route:* surface survives in the contract")
roles = re.search(r"(?ms)^## Role defaults[^\n]*\n(.*?)(?=^## |\Z)", text)
if not roles:
    errs.append("no '## Role defaults' section")
else:
    for needle, want in (("agent-plan", "gpu-ai/Medium"), ("agent-board", "gpu-ai/Small")):
        row = next((ln for ln in roles.group(1).splitlines() if needle in ln), "")
        if want not in row:
            errs.append(f"Role defaults {needle} does not ride {want}")
if "Model Map wins the lane" not in text:
    errs.append("the Model Map-wins-the-lane law is missing")
print(";".join(errs) if errs else "c3-ok")
sys.exit(1 if errs else 0)
PY
  python3 "$WORK/c3check.py" "$SRC" || fail "c3: the tier-pick-only surface is off current law (reason above)"
  [ -f "$MIRROR" ] && python3 "$WORK/c3check.py" "$MIRROR" >/dev/null 2>&1 \
    || fail "c3: $SRC carries the tier-pick surface but the generated mirror $MIRROR does not — rulesync generate was not committed with the sources"
  # Teeth: a plant resurrecting a route: row must redden.
  cp "$SRC" "$WORK/c3-plant.md"
  printf '| `route:coord` | resurrected live row | Smart leg |\n' >>"$WORK/c3-plant.md"
  python3 "$WORK/c3check.py" "$WORK/c3-plant.md" >/dev/null 2>&1 \
    && fail "c3 teeth: a resurrected route: row still passed — the tier-pick arm is an always-pass"
  ok "c3 teeth: a resurrected route: row reddens the same checker"
  ok "c3: exactly four tier picks, Role defaults on picks (planning Medium, agent-board Small), Model Map wins the lane, no route: surface — in source and mirror"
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
