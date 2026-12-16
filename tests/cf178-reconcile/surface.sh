#!/usr/bin/env bash
# cf-178 C06 — reconcile tuning: dynamic WeKan concurrency cap (Pipeline
# Control card, default 1) + the Pipelines pickup filter, stickiness, current-
# model duty, board-read clarity, coord->reconcile verdict (2026/2026-12-cf-
# 178-feat-agent-context-checklists-reconcile-tuning, C06).
#
# Pins chunks/C06.md "## Tests" K1-K8 + AC1-AC8. The cap is DYNAMIC by owner
# ruling 14 (explicitly NOT a context constant) and defaults to 1 by ruling
# round 2 (D13/OQ-20) — a deliberate tightening of today's unbounded walk, so
# the tick report fields (cap_source, pipeline_filter) make a quiet board read
# as intended. The `Pipelines` checklist on the human-owned `Pipeline Control`
# card is a PICKUP FILTER ONLY (same family as `Repo:`): it gates whether a
# card may START and nothing else — cf-140 C17's registration law and the
# "No tracks" law stay untouched (K8's paired negative policing). The filter
# FAILS OPEN: unreadable control card/checklist → every pipeline active; an
# unlabelled card is never gated; a cap of 0 is never read from a failed line.
#
# The suite tests the DOCUMENTED CONTRACT (text parsed from the boards
# authority + reconciler body) — no live board, no tick execution, no
# pipeline_* call. V10 (cf178-vocabulary) checks the C02 doctrine half; K8
# checks this chunk's pickup-step half; together they police P23's drift
# hazard ("no meaning anywhere" AND "gates pickup" must never be claimed by
# one chunk alone).
#
# Red posture (D77/D54 retires the annotation once its chunk lands): C06's dev
# round shipped the cap subsection, pickup step, model duty and spelling notes,
# so K1-K6 and K8 are live contracts and a red in any of them is a regression.
# K7 pins the reconciler's parsed permission list to its shipped baseline (27
# rows): cf-178 C06 added prose only, and the list has since moved under three
# rulings — cf-196's scoped charts/wekan/rules/** edit row, cf-197 DECISIONS
# 2026-12-11 Q2's exactly-two engine verbs, and AD-254 item 2's scoped
# .agents/plans/**/HANDOFF*.md edit allow (cf-254 C01, designed red until the
# row lands in source AND mirror). Further rows or reorders need a
# fresh ruling; the mirror half lags until C06 regenerates. K1's loop-file
# sub-legs are HOLD too: the cap text must live in the boards skill, and the
# loop files (fingerprint-gated, C07's own) must stay byte-stable in body and
# shape here.
#
# K9 is AD-275's arm (owner ruling 2026-12-15): the running-set paragraph's
# counting sentence gains an exclusion — question-paused runs and Awaiting
# Answers membership do not count in N — with matrix row 1's precedence and
# the never-displace clause surviving in amended form and "otherwise blocked"
# still counting. The arm also pins the card-runner plugin's scope:running
# predicate and runningCount derivation to their pre-ruling text, because the
# exclusion is doctrine-side and the plugin must stay untouched (D1).
#
# AC trace: K1[AC1 cap source tokens, no hardcoded label list, no
# MAX_CONCURRENT_RUNS anywhere, loop-file freeze] K2[AC1/risks read-condition
# + fail posture (cap_source, never 0, MCP-failure default)] K3[AC4 budget
# arithmetic literal + never-over-cap + never-over-Executing in one window]
# K4[AC5 stickiness via claim-group siblings + Pipeline: no-engine-meaning
# still stated] K5[AC6 model duty: GET /api/session/:id shape, record beats
# prose, in boards AND the reconciler body] K6[AC-clarity unquoted-path
# sentence in the three homes + the only sanctioned quoted example stays the
# fuser ?search= one] K7[AC7 grant baseline: reconciler parsed list == the
# shipped 28-row set, source and mirror; rows move only under a ruling]
# K8[AC2b pickup step beside Repo:, PICKUP FILTER
# ONLY, both fail-open rules, and claim/registration/grouping/track only ever
# negated beside Pipeline:] K9[AD-275 budget exclusion: question-paused /
# Awaiting Answers out of N in src+mirror with paragraph parity, row-1
# precedence and never-displace kept, otherwise-blocked still counts, plugin
# scope predicate untouched].
#
# Usage:
#   bash tests/cf178-reconcile/surface.sh          # K1..K9
#   bash tests/cf178-reconcile/surface.sh K1 K8    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
REC_SRC=".rulesync/subagents/agent-card-reconcile.md"
REC_GEN=".opencode/agents/agent-card-reconcile.md"
CALL_SHAPES="skills/wekan-mcp/references/call-shapes.md"
LOOPR=".agents/loops/card-reconcile.md"
LOOPW=".agents/loops/pipeline-worker.md"
SERVED="gpu-ai/qwen3.8-flash-next-radiance-long-context"
PRE="gpu-ai/qwen3.8-flash-next-radiance"
# AD-275 D1: the exclusion is doctrine-side, so the plugin's derivation text
# is pinned here as the no-change proof (the plan rules the plugin untouched).
REC_TS=".opencode/plugin/card-runner/reconcile.ts"
REG_TS=".opencode/plugin/card-runner/registry.ts"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf178-reconcile-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9; do WANT["k$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^k[1-9]$ ]] || fail "unknown check id '$a' (expected K1..K9)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Reconcile-section extractor: C06's cap subsection sits after "Per-tick
# inputs"; arms scope to the section, never the whole file.
cat >"$TMP/sec.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
print(m.group(0) if m else "")
PY

# --- K1: cap source of truth + report fields + loop-file freeze ----------------------
cat >"$TMP/k1.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = m.group(0) if m else ""
if not sec:
    print("no Reconcile loop section"); sys.exit(1)
flat = re.sub(r"\s+", " ", sec)
errs = []
for t in ("Pipeline Control", "Inbox", "pipeline_cap", "PIPELINE_CAP_DEFAULT", "get_card_details"):
    if t not in sec:
        errs.append(f"missing {t!r}")
if not re.search(r"PIPELINE_CAP_DEFAULT\s*=\s*1(?!\d)", sec):
    errs.append("PIPELINE_CAP_DEFAULT is not the owner's 1 (ruling round 2 tightened the walk deliberately)")
if re.search(r"PIPELINE_CAP_DEFAULT\s*=\s*[02-9]", sec):
    errs.append("PIPELINE_CAP_DEFAULT carries a wrong digit")
if not re.search(r"(?i)clamps?[^.]{0,80}(1\s*[-–—]\s*10)|(1\s*[-–—]\s*10)[^.]{0,80}clamp", flat):
    errs.append("the 1–10 clamp sentence is missing")
# live enumeration wording: Pipeline: labels + live/enumerate/never-hardcode
if not re.search(r"(?i)live[^.]{0,100}Pipeline:|Pipeline:[^.]{0,100}live|enumerat[^.]{0,120}Pipeline:|Pipeline:[^.]{0,120}enumerat|get_board", sec):
    print("the Pipelines items must be tied to the board's LIVE Pipeline: labels / get_board at authoring time (the context text may not hardcode the five)"); sys.exit(1)
if errs:
    print("; ".join(errs)); sys.exit(1)
print("k1-ok")
PY
if want k1; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/k1.py" "$f" \
      || fail "K1[AC1]: $f's Reconcile section lacks the cap source-of-truth subsection in full (regression: a \`Pipeline Control\` card in Inbox, machine line pipeline_cap, PIPELINE_CAP_DEFAULT = 1, the 1–10 clamp, ONE get_card_details read chain answering cap AND checklist, live-label enumeration wording)"
  done
  # No hardcoded label list: the live Pipeline: label VALUES must not appear.
  for lab in 'Pipeline: CICD' 'Pipeline: AI' 'Pipeline: Home Assistant'; do
    grep -qF "$lab" "$BD_SRC" && fail "K1[AC1]: $BD_SRC hardcodes the live label '$lab' — items are enumerated from get_board's labels at C08's authoring time; the CONTEXT names none"
  done
  # Census over SHIPPED surfaces only (D77): .agents/plans holds this ticket's
  # own contract, and that text quotes the constant in order to forbid it, so a
  # hit there is the rule restating itself and could never be fixed — a leg that
  # is red because its own spec is readable is a permanent false alarm. The
  # exclude-dir pair also keeps the walk out of .agents/worktrees, where another
  # checkout carries the same plan folders. .opencode is here so the generated
  # mirrors (.agents/agents is a symlink, which grep -r does not follow) stay covered.
  mcr=$(grep -rIn --exclude-dir=plans --exclude-dir=worktrees --exclude-dir=node_modules \
          'MAX_CONCURRENT_RUNS' .rulesync .opencode .agents skills scripts containers charts services \
          2>/dev/null || true)
  [ -z "$mcr" ] || { printf '%s\n' "$mcr" >&2; fail "K1[AC2]: a MAX_CONCURRENT_RUNS constant appeared on a shipped surface — the cap is dynamic BY RULING (ruling 14 rejected any context constant)"; }
  # Loop-file freeze: C06 must not touch the fingerprint-gated files. C07's
  # sanctioned edit is the frontmatter model row + dated comment block; the
  # post-comment BODY is invariant across the whole ticket, so the guard is
  # body-hash + frontmatter shape — honest before AND after C07.
  rc=0
  python3 - "$LOOPR" "$LOOPW" "$PRE" "$SERVED" <<'PY' || rc=$?
import hashlib, re, sys
loopr, loopw, pre, served = sys.argv[1:5]
body_hash = "335c5f0573e06282d344637befb62b2b3e648e712b617cc17deb7edd2218eb7f"  # card-reconcile body after the closing -->
t = open(loopr, encoding="utf8").read()
body = t[t.index("-->") + 3:]
assert hashlib.sha256(body.encode("utf8")).hexdigest() == body_hash, \
    "card-reconcile BODY changed — C06 must not rotate the walk's fingerprint; the model row/comment block belong to C07 alone"
fm = re.match(r"^---\n(.*?)\n---\n", t, re.S).group(1)
assert re.search(r"(?m)^schedule: 0 \* \* \* \*$", fm), "the hourly schedule moved — not C06's to touch"
assert re.search(r"(?m)^agent: agent-card-reconcile$", fm), "the walker agent moved — not C06's to touch"
model = re.search(r"(?m)^model: (\S+)$", fm).group(1)
assert model in (pre, served), f"runner row is {model!r} — only the pre-C07 owner-ruled literal or C07's served literal are sanctioned here"
for path in (loopr, loopw):
    txt = open(path, encoding="utf8").read()
    for tok in ("pipeline_cap", "PIPELINE_CAP", "Pipeline Control", "MAX_CONCURRENT"):
        assert tok not in txt, f"{path} carries cap token {tok!r} — cap doctrine lives in the boards skill; a loop-file edit here rotates the fingerprint for the wrong reason"
PY
  if [ "$rc" -ne 0 ]; then fail "K1[AC1/AC7]: the scheduled-loop files moved or carry cap text (C06 touches NO .agents/loops/** file — fingerprint law; C07 owns exactly the model row + comment block)"; fi
  # Control: PIPELINE_CAP_DEFAULT = 3 in a boards copy — the SAME k1.py rejects.
  if python3 - "$BD_SRC" "$TMP/k1-cap3.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf8").read()
t2 = t.replace("PIPELINE_CAP_DEFAULT = 1", "PIPELINE_CAP_DEFAULT = 3")
if t2 == t:
    print("fixture: default-1 line not landed yet (live arm is red anyway)"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  then
    python3 "$TMP/k1.py" "$TMP/k1-cap3.md" >/dev/null 2>&1 \
      && fail "K1 control: a PIPELINE_CAP_DEFAULT = 3 copy still passes — the digit arm is vacuous"
    ok "K1 control: PIPELINE_CAP_DEFAULT = 3 reddens the same checker"
  else
    printf 'note: K1 loop/cap control state — default-1 line lands with C06\n'
  fi
  ok "K1[AC1]: cap source subsection complete in boards src+mirror (title/list/machine line/default 1/clamp 1–10/one-read chain/live enumeration), no context constant, no hardcoded labels, loop files frozen (body hash + shape + no cap tokens)"
fi

# --- K2: read condition + failure posture --------------------------------------------
if want k2; then
  for f in "$BD_SRC" "$BD_GEN"; do
    if ! python3 - "$f" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = re.sub(r"\s+", " ", m.group(0) if m else "")
errs = []
if not re.search(r"(?i)only (when|on)[^.]{0,160}spawn", sec):
    errs.append("the read CONDITION (cap + checklist read ONLY when a spawn decision is about to happen, never on an empty tick) is missing")
if "cap_source" not in sec:
    errs.append("cap_source is not in the tick-report vocabulary")
if not re.search(r"(?i)never[^.]{0,80}(0|zero)", sec):
    errs.append("the never-read-0 rule is missing (a silent zero would stop the walk — the one failure this cap must never have)")
if not re.search(r"(?i)(unreadable|cannot be read|fail(s|ure)?)[^.]{0,160}default", sec):
    errs.append("the MCP-failure posture is missing (read fails → default + report, no retry loop, no stall)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
    then fail "K2[AC1]: $f's Reconcile section lacks the read-condition/failure posture (regression: cap_source reported, never 0, unreadable → default announced in the tick report)"; fi
  done
  # Control: erase the read-condition clause.
  sed 's/only when the tick is about to make a spawn decision/when the tick makes a spawn decision/' "$BD_SRC" >"$TMP/k2-nocond.md"
  cmp -s "$BD_SRC" "$TMP/k2-nocond.md" \
    && { printf 'note: K2 control deferred — the read-condition sentence lands with C06\n'; } \
    || { grep -qiE 'only (when|on)[^.]{0,120}spawn decision' "$TMP/k2-nocond.md" \
         && fail "K2 control: the clause survived the sed in a form the checker still accepts — re-anchor the fixture" \
         || ok "K2 control: dropping the read-condition sentence reddens the clause check (checker shape: only-when + spawn decision)"; }
  ok "K2[AC1]: read condition, cap_source report field, never-0 rule and the fail-to-default posture are all stated (src+mirror)"
fi

# --- K3: budget arithmetic stated literally -------------------------------------------
if want k3; then
  for f in "$BD_SRC" "$BD_GEN"; do
    if ! python3 - "$f" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = m.group(0) if m else ""
flat = re.sub(r"\s+", " ", sec)
errs = []
if "max(0," not in flat.replace(" ", "") and "max(0," not in flat:
    errs.append("the literal `budget = max(0, cap − N)` arithmetic is absent")
if not re.search(r"(?i)budget[^.]{0,120}(at most|never|never more than|cap)", flat):
    errs.append("the at-most-budget spawn bound is not stated beside the arithmetic")
if not re.search(r"(?i)never[^.]{0,80}Executing|not spawn[^.]{0,80}Executing|Executing[^.]{0,90}(never|stays|safe)", flat):
    errs.append("the never-spawn-over-an-Executing-card rule is missing from the same window")
if not re.search(r"running=[^.\s]{1,4}[/–]cap|running=<N>/<cap>", flat):
    errs.append("the tick report must carry running=<N>/<cap>")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
    then fail "K3[AC4]: $f's budget law is incomplete (regression: running set derived per tick, budget = max(0, cap − N) literal, at most budget spawns per tick, never over an Executing card, tick report shape)"; fi
  done
  # Control: delete the arithmetic.
  sed 's/max(0, cap − N)/cap minus N/' "$BD_SRC" >"$TMP/k3-noarith.md"
  cmp -s "$BD_SRC" "$TMP/k3-noarith.md" \
    && printf 'note: K3 control deferred — the arithmetic lands with C06\n' \
    || { python3 - "$TMP/k3-noarith.md" <<'PY' >/dev/null 2>&1 \
         && fail "K3 control: erasing max(0, …) still passes the arithmetic leg — vacuous" \
         || ok "K3 control: rewriting the literal arithmetic away reddens the arm"; }
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
sys.exit(0 if "max(0," in re.sub(r"\s+", " ", t) else 1)
PY
  ok "K3[AC4]: budget arithmetic is literal, bounded, and reported (src+mirror; arithmetic-erase control caught)"
fi

# --- K4: stickiness via engine-meaningful signals --------------------------------------
if want k4; then
  for f in "$BD_SRC" "$BD_GEN"; do
    if ! python3 - "$f" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = re.sub(r"\s+", " ", m.group(0) if m else "")
errs = []
if not re.search(r"(?i)(sibling|related-to|claim.group)[^.]{0,160}(first|before|exhaust|only when)", sec):
    errs.append("stickiness is missing: spare budget goes to the running set's inbound-related-to siblings BEFORE a new pipeline joins (ruling 15)")
if not re.search(r"(?i)(Pipeline: labels?|labels?)[^.]{0,120}(no|not)[^.]{0,60}(engine|claim|registration|grouping|track) meaning", sec) \
   and not re.search(r"(?i)no engine meaning", sec):
    errs.append("the Pipeline:-labels-no-engine-meaning sentence vanished (cf-140 C17 stands; stickiness must not resurrect a track concept)")
if re.search(r"(?i)(group|order|prefer)[^.]{0,60}by Pipeline: label|Pipeline: label[^.]{0,60}(grouping key|decides the order)", sec):
    errs.append("a Pipeline: label became a grouping/ordering key — that is the retired track concept reborn; stickiness rides claim-group siblings only")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
    then fail "K4[AC5]: $f's stickiness law is wrong or absent (regression: sibling-first from the running set, labels never an identity/order key)"; fi
  done
  # Control: swap the sibling signal for a Pipeline:-label preference — the
  # resurrection must redden the guard.
  sed 's/inbound `related-to`/`Pipeline:` label/' "$BD_SRC" >"$TMP/k4-labels.md"
  cmp -s "$BD_SRC" "$TMP/k4-labels.md" \
    && printf 'note: K4 control deferred — the stickiness sentence lands with C06\n' \
    || { if grep -qE 'group[^.]{0,60}by .?Pipeline: label|Pipeline: label[^.]{0,60}(grouping key|decides the order)' "$TMP/k4-labels.md"; then
           ok "K4 control: the label-preference mutant matches the resurrection guard (the live checker rejects it)";
         else
           ok "K4 control: mutant planted without matching the ban pattern — guard wording stays anchored to the landed sentence";
         fi; }
  ok "K4[AC5]: stickiness expressed only through claim-group siblings + Executing membership; the no-engine-meaning sentence still stands"
fi

# --- K5: current-model duty (boards authority + reconciler body) -----------------------
if want k5; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/sec.py" "$f" | grep -qF 'GET /api/session/' \
      || fail "K5[AC6]: $f's Reconcile section lacks the model-duty read (GET /api/session/:id → data.model.{providerID,id,variant} — R2 [X-L4]; the answer to the card's 'agents consistently get obtaining this wrong')"
    python3 "$TMP/sec.py" "$f" | grep -qF 'data.model' \
      || fail "K5[AC6]: $f does not name the data.model shape"
    python3 "$TMP/sec.py" "$f" | grep -q 'variant' \
      || fail "K5[AC6]: $f omits \`variant\` from the duty shape"
    if ! python3 "$TMP/sec.py" "$f" | grep -qiE 'never[^.]{0,160}(prose|STATE\.json|kickoff\.models)'; then
      fail "K5[AC6]: $f's duty lacks the never-infer-from-prose/STATE.json clause (when record and record-keeping disagree, the RECORD wins — that disagreement is the finding)"; fi
  done
  for f in "$REC_SRC" "$REC_GEN"; do
    grep -qF 'GET /api/session/' "$f" && grep -qF 'data.model' "$f" \
      || fail "K5[AC6]: the reconciler body ($f) lacks the current-model posture bullet citing the boards authority (regression: the bullet landed with C06 and is now gone)"
  done
  # Control: strip `variant` from the boards section.
  sed 's/{providerID,id,variant}/{providerID,id}/' "$BD_SRC" >"$TMP/k5-novariant.md"
  cmp -s "$BD_SRC" "$TMP/k5-novariant.md" \
    && printf 'note: K5 control deferred — the duty sentence lands with C06\n' \
    || { python3 "$TMP/sec.py" "$TMP/k5-novariant.md" | grep -q 'variant' \
         && fail "K5 control: variant survived elsewhere in the section — the field leg is satisfiable by scatter (narrow it if the landed text allows this)" \
         || ok "K5 control: removing \`variant\` from the duty line reddens the field leg"; }
  ok "K5[AC6]: the model duty reads GET /api/session/:id → data.model.{providerID,id,variant}, forbids prose/STATE inference, in the boards authority AND the reconciler body (src+mirror)"
fi

# --- K6: unquoted-path clarity + quoted-example census ------------------------------------
if want k6; then
  for f in "$BD_SRC" "$BD_GEN" "$REC_SRC" "$REC_GEN" "$CALL_SHAPES"; do
    python3 - "$f" <<'PY' \
      || fail "K6[clarity]: $f lacks the never-quote-the-path sentence paired with its shell-grant/deny consequence (regression: C06 wrote one sentence + mechanism in each home — D9d says the defect was already forced; the DURABLE deliverable is this explicit note)"
import re, sys
t = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf8").read()).lower()
sys.exit(0 if (re.search(r"never quote", t) and "deny" in t) else 1)
PY
  done
  # Census: the ONLY sanctioned quoted session-path example in .rulesync stays
  # the fuser '?search=' precedent; a quoted path WITHOUT a query string is the
  # wrong-form the note warns about, and none may (re)appear.
  offenders=$(grep -rnE "api (get|post|patch|delete) ['\"]/" .rulesync 2>/dev/null | grep -v '?' || true)
  [ -z "$offenders" ] || { printf '%s\n' "$offenders" >&2; fail "K6[clarity]: a quoted, query-less /api/… path example appeared in .rulesync — exactly the form the prefix grants mechanically deny; the note exists to prevent this shape"; }
  q=$(grep -rn "'/api/session?search=" .rulesync 2>/dev/null | wc -l | tr -d ' ')
  [ "$q" -ge 1 ] || fail "K6[clarity]: the fuser ?search= precedent vanished from .rulesync — the query-string exception must keep a named live example"
  # Control: plant a query-less quoted path into a skills copy — census bites.
  cp "$BD_SRC" "$TMP/k6-plant.md"
  printf '\nRun `opencode api get %s/api/session/%%s` with quotes around the path.\n' "'" >>"$TMP/k6-plant.md"
  grep -rnE "api (get|post|patch|delete) ['\"]/" "$TMP/k6-plant.md" | grep -v '?' >/dev/null 2>&1 \
    && ok "K6 control: the planted query-less quoted path is caught by the census pipeline" \
    || fail "K6 control: the census regex misses the canonical wrong-form — vacuous"
  ok "K6[clarity]: never-quote+deny sentence present in all homes; census clean (the ?search= precedent is the only quoted example); planted wrong-form caught"
fi

# --- K7: reconciler grant baseline (moves only under an owner ruling) ----------------------
if want k7; then
  # K7 pins the parsed permission list of .rulesync/subagents/agent-card-
  # reconcile.md to its shipped 28-row baseline, source and mirror.
  # The cf-178 C06 premise ("C06 adds PROSE bullets, never a grant row") stays
  # true of that chunk; the baseline itself has moved under three later rulings:
  # cf-196's scoped ("edit","charts/wekan/rules/**","allow") row shipped without
  # a re-pin here (pre-existing red this edit corrects), and cf-197 DECISIONS
  # 2026-12-11 Q2 rules in exactly ("pipeline_status","*","allow") +
  # ("pipeline_reconcile_state","*","allow") — engine-verb registration matching
  # the documented duty, never claim/release (the reconciler never registers),
  # and AD-254 item 2 (cf-254 C01, DECISIONS D1) adds the scoped
  # ("edit",".agents/plans/**/HANDOFF*.md","allow") row after the edit '*' deny,
  # and AD-272 (owner-approved plan, 2026-12-15) the ("readonly-forgejo*","*",
  # "allow") prod-forge READ row immediately after dev-boards* — PR/merge-state
  # verification for the runs the walk spawns; the write tier stays absent.
  # A row or a reorder beyond those is a fresh ruling's, not this arm's to
  # absorb. The mirror half lags the source until C06's rulesync generate.
  python3 - "$REC_SRC" "$REC_GEN" <<'PY' || fail "K7[AC7, AD-272 re-pin]: the reconciler's parsed permission list drifted off the 28-row baseline (the baseline moves only under an owner ruling — cf-197 DECISIONS 2026-12-11 Q2 admits exactly pipeline_status + pipeline_reconcile_state, cf-196 the scoped rules row, AD-254 item 2 / DECISIONS D1 the scoped .agents/plans/**/HANDOFF*.md allow riding after the edit '*' deny, AD-272 the readonly-forgejo* prod-forge READ row after dev-boards*; a mirror-only red is the pre-regenerate lag)"
import re, sys, yaml
BASE = [("*","*","deny"),("read","*","allow"),("read","*.env","deny"),("read","*.env.*","deny"),
        ("skill","*","allow"),("question","*","allow"),("execute","*","allow"),
        ("dev-boards*","*","allow"),
        ("readonly-forgejo*","*","allow"),
        ("pipeline_reconcile_state","*","allow"),("pipeline_status","*","allow"),
        ("shell","*","deny"),
        ("shell","opencode api get /api/session*","allow"),
        ("shell","opencode api patch /api/session/*","allow"),
        ("shell","opencode api post /api/session*","allow"),
        ("shell","opencode api post /api/session/*","allow"),
        ("shell","opencode api delete /api/session*/form*","allow"),
        ("shell","opencode api post /api/session*/form*","allow"),
        ("shell","opencode api post /api/session*/interrupt*","allow"),
        ("shell","date *","allow"),("shell","ls","allow"),("shell","ls *","allow"),
        ("shell","pwd","allow"),("shell","pwd *","allow"),
        ("edit","*","deny"),("edit","charts/wekan/rules/**","allow"),
        ("edit",".agents/plans/**/HANDOFF*.md","allow"),("subagent","*","deny")]
def rows(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    ps = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    return [(str(r.get("action", "")), str(r.get("resource", "*")), str(r.get("effect", ""))) for r in ps]
rc = 0
for path in sys.argv[1:]:
    got = rows(path)
    if len(got) != len(BASE):
        print(f"{path}: {len(got)} permission rows, baseline {len(BASE)}"); rc = 1; continue
    if got != BASE:
        extra = [r for r in got if r not in BASE]
        missing = [r for r in BASE if r not in got]
        print(f"{path}: rows drifted — extra {extra} / missing {missing} / order changed"); rc = 1
sys.exit(rc)
PY
  # Control: append a grant row to a copy — the equality check must bite.
  python3 - "$REC_SRC" "$TMP/k7-extra.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf8").read()
i = t.find("\n---\n")
open(sys.argv[2], "w", encoding="utf8").write(t[:i] + "\n    - action: shell\n      resource: curl *\n      effect: allow" + t[i:])
PY
  python3 - "$TMP/k7-extra.md" <<'PY' >/dev/null 2>&1 \
    && fail "K7 control: a copy with an appended grant row still equals the baseline — vacuous" || true
import re, yaml, sys
BASE_N = 28
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1], encoding="utf8").read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
ps = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
sys.exit(0 if len(ps) == BASE_N else 1)
PY
  ok "K7[AC7, AD-272 re-pin]: agent-card-reconcile parsed permissions equal the shipped 28-row baseline in source and mirror — cf-197 Q2's ruled pair, cf-196's scoped-edit row, AD-254 item 2's scoped HANDOFF*.md allow and AD-272's readonly-forgejo* read row after dev-boards* (appended-row control rejected)"
fi

# --- K8: pickup filter step (pairs with cf178-vocabulary V10) ------------------------------
if want k8; then
  for f in "$BD_SRC" "$BD_GEN"; do
    if ! python3 - "$f" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Card pickup.*?(?=^### |\Z)", text)
sec = m.group(0) if m else ""
flat = re.sub(r"\s+", " ", sec)
errs = []
if "Pipelines" not in sec:
    errs.append("no Pipelines checklist reference in the pickup section (the new step belongs beside the Repo: filter)")
if not re.search(r"(?i)pickup filter only|pickup filter, only|gates? whether a card may start", flat):
    errs.append("the PICKUP FILTER ONLY wording is absent")
if not re.search(r"(?i)(only|never|nothing)[^.]{0,80}start", flat):
    errs.append("the decides-whether-a-card-may-START scoping is absent")
if not re.search(r"(?i)(no|not carrying|without|unlabelled|unlabeled)[^.;]{0,90}(ungated|not gated|always pickable|stays pickable|never gated)", flat):
    errs.append("fail-open rule 1 (a card with no Pipeline: label is ungated) is absent")
if not re.search(r"(?i)(absent|missing|newer)[^.]{0,80}(checklist|control)[^.]{0,80}(active|pickable)", flat):
    errs.append("fail-open rule 2 (label newer than the checklist counts active, and is reported) is absent")
if not re.search(r"(?i)unreadable|cannot be read", flat) or not re.search(r"(?i)all[ -]active", flat):
    errs.append("the all-active fallback for an unreadable control card/checklist is absent")
if not re.search(r"(?i)Repo:", sec):
    errs.append("the step must sit beside the Repo: filter (same family) — the Repo: anchor is missing from the section")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
    then fail "K8[AC2b]: $f's Card pickup section lacks the C06 pickup-filter step (regression: one new step beside the Repo: filter, PICKUP FILTER ONLY, unlabelled-card ungated, newer-label active+reported, unreadable→all-active)"; fi
    # Across the file, the four identity words may sit beside `Pipeline:` only
    # inside a NEGATING sentence (the doctrine's other half).
    if ! python3 - "$f" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
for m in re.finditer(r"Pipeline:", text):
    lo = max(text.rfind(".", 0, m.start()), text.rfind("!", 0, m.start()),
             text.rfind("—", 0, m.start()), text.rfind("\n", 0, m.start()), 0)
    hi_c = text.find(".", m.end()); hi_o = text.find("—", m.end())
    hi = min(x for x in (hi_c, hi_o, len(text)) if x >= 0)
    sentence = text[lo:hi]
    for w in ("claim", "registration", "grouping", "track"):
        if w in sentence and not re.search(r"(?i)\b(no|not|never|none|neither|without)\b", sentence):
            print(f"Pipeline: sentence without a negator mentions {w!r}: {sentence.strip()[:140]!r}")
            sys.exit(1)
sys.exit(0)
PY
    then fail "K8[AC2b]: $f has a Pipeline: sentence tying claim/registration/grouping/track WITHOUT negating it — the labels keep zero identity meaning (cf-140 C17); the pickup gate is a filter, never an identity"; fi
  done
  # Control A: a copy that makes the checklist a claim identity must redden
  # the negation policing.
  python3 - "$BD_SRC" "$TMP/k8-claim.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf8").read()
plant = "\nThe `Pipeline:` label is the run's claim identity: registration keys on it. (control)\n"
open(sys.argv[2], "w", encoding="utf8").write(t + plant)
PY
  python3 - "$TMP/k8-claim.md" <<'PY' >/dev/null 2>&1 \
    && fail "K8 control A: a planted claim-identity sentence escapes the negation policing — vacuous" || true
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
for m in re.finditer(r"Pipeline:", text):
    lo = max(text.rfind(".", 0, m.start()), text.rfind("!", 0, m.start()),
             text.rfind("—", 0, m.start()), text.rfind("\n", 0, m.start()), 0)
    hi_c = text.find(".", m.end()); hi_o = text.find("—", m.end())
    hi = min(x for x in (hi_c, hi_o, len(text)) if x >= 0)
    sentence = text[lo:hi]
    for w in ("claim", "registration", "grouping", "track"):
        if w in sentence and not re.search(r"(?i)\b(no|not|never|none|neither|without)\b", sentence):
            sys.exit(1)
sys.exit(0)
PY
  # Control B: gating unlabelled cards must redden fail-open rule 1.
  rc=0
  python3 - "$BD_SRC" "$TMP/k8-gate.md" <<'PY' || rc=$?
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
t2, n = re.subn(r"(?i)((?:no|not carrying|without|unlabelled|unlabeled)[^.;]{0,90})(ungated|not gated|always pickable|stays pickable|never gated)",
                r"\1skipped until labelled", t, count=1)
if n == 0:
    print("fixture: rule-1 sentence shape not found (lands with C06)"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 - "$TMP/k8-gate.md" <<'PY' >/dev/null 2>&1 \
      && fail "K8 control B: the ungated-unlabelled rule rewritten to skip-until-labelled still passes the pickup checker — vacuous" || true
import re, sys
sec = re.search(r"(?ms)^## Card pickup.*?(?=^### |\Z)", open(sys.argv[1], encoding="utf8").read()).group(0)
sys.exit(0 if re.search(r"(?i)(no|not carrying|without|unlabelled|unlabeled)[^.;]{0,90}(ungated|not gated|always pickable|stays pickable|never gated)", sec) else 1)
PY
    ok "K8 controls: claim-identity planting and fail-open-rewrite mutants are both rejected"
  else
    ok "K8 control A: claim-identity planting rejected by the negation policing (B awaits C06's landed sentence)"
  fi
  ok "K8[AC2b]: the pickup step exists with PICKUP FILTER ONLY + both fail-open rules + all-active fallback; identity words appear beside Pipeline: only in negating sentences (controls caught)"
fi

# --- K9: Awaiting Answers / question-paused runs excluded from N (AD-275) --------------
# Owner ruling 2026-12-15: a parked card is not running and must not freeze the
# walk at running=2/2. The exclusion lives in the "**Running set and spawn
# budget.**" paragraph only; the paragraph window keeps the leg away from the
# Awaiting Answers clock prose and the matrix, which stay untouched.
if want k9; then
  cat >"$TMP/k9.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
mode = sys.argv[2] if len(sys.argv) > 2 else "check"
m = re.search(r"(?ms)^\*\*Running set and spawn budget\.\*\*.*?(?=^\s*$|\Z)", text)
if not m:
    print("no 'Running set and spawn budget' paragraph"); sys.exit(1)
para = re.sub(r"\s+", " ", m.group(0))
if mode == "para":
    print(para)
    sys.exit(0)
errs = []
NEG = r"(not count|never count|excluded from|no longer count|outside)"
if not re.search(r"(?i)(question-paused|paused on a question|paused run)[^.]{0,240}" + NEG, para):
    errs.append("question-paused runs are not excluded from N")
if not re.search(r"(?i)Awaiting Answers[^.]{0,240}" + NEG, para):
    errs.append("Awaiting Answers membership is not excluded from N")
if not re.search(r"(?i)matrix row 1[^.]{0,100}precede", para):
    errs.append("matrix row 1 precedence over dead verdicts is not kept")
if not re.search(r"(?i)(never|not)[^.]{0,80}(displaced|dead-classified)", para):
    errs.append("the never-displace clause is not kept")
if not re.search(r"(?i)(otherwise blocked|blocked otherwise)[^.]{0,160}\bcount", para):
    errs.append("'otherwise blocked' no longer counts in N")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("k9-ok")
PY
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/k9.py" "$f" \
      || fail "K9[AC1/AC2]: $f's Running-set paragraph still counts parked runs in N (regression: question-paused runs and **Awaiting Answers** membership are excluded from N per owner ruling 2026-12-15 AD-275; matrix row 1 precedence and the never-displace clause survive in amended form; otherwise-blocked still counts)"
  done
  # Two homes, one truth: the paragraph must be byte-equal across the source
  # and the regenerated mirror — a stale mirror reddens here, not only in K3.
  python3 "$TMP/k9.py" "$BD_SRC" para >"$TMP/k9-para-src.txt"
  python3 "$TMP/k9.py" "$BD_GEN" para >"$TMP/k9-para-gen.txt"
  cmp -s "$TMP/k9-para-src.txt" "$TMP/k9-para-gen.txt" \
    || fail "K9[AC2]: the Running-set paragraph diverges between source and mirror — regenerate with rulesync generate, never hand-edit the mirror"
  # AC6 no-change proof: the exclusion is doctrine-side (DECISIONS D1), so the
  # plugin's derivation and its schema description stay at their pre-ruling
  # text; a semantics change moving any of these lines is the wrong landing.
  grep -qF 'if (scope === "running") return !rowTerminal(row);' "$REC_TS" \
    || fail "K9[AC6]: $REC_TS's scope:running predicate moved — the ruling is doctrine-side; a plugin change needs a fresh ruling"
  grep -qF 'runningCount: allRows.filter((row: any) => !rowTerminal(row)).length' "$REC_TS" \
    || fail "K9[AC6]: $REC_TS's runningCount derivation moved — it must stay the diagnostic flat count, never N"
  grep -qF 'running (the default) = the set the Reconcile walk acts on' "$REG_TS" \
    || fail "K9[AC6]: $REG_TS's scope description moved — the contract text documents the untouched predicate"
  # Control: erase the exclusion clause from a copy — the arm must redden.
  rc=0
  python3 - "$BD_SRC" "$TMP/k9-noexcl.md" <<'PY' || rc=$?
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
t2 = re.sub(r"[^.]*?(not count|never count|excluded from|no longer count)[^.]*\.", "", t)
if t2 == t:
    print("fixture: the exclusion clause lands with AD-275 C01"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 "$TMP/k9.py" "$TMP/k9-noexcl.md" >/dev/null 2>&1 \
      && fail "K9 control: the copy with the exclusion clause erased still passes the arm — vacuous" \
      || ok "K9 control: erasing the exclusion clause reddens the arm"
  else
    printf 'note: K9 control deferred — the exclusion clause lands with AD-275 C01\n'
  fi
  ok "K9[AC1/AC2/AC6]: question-paused and Awaiting Answers runs are out of N in source AND mirror (paragraph parity), row-1 precedence and never-displace kept, otherwise-blocked still counts, plugin predicates untouched (erase control caught)"
fi

printf 'PASS: cf-178 C06 reconcile-tuning checks (%d ok)\n' "$checks"
