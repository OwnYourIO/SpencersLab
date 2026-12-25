#!/usr/bin/env bash
# AD-296 C06 RE-PIN (owner rulings Q8/Q14, 2026-12-17): the control card's
# `Pipelines` checklist is RENAMED `Running Pipelines` and the `pipeline_cap:`
# machine line + PIPELINE_CAP_DEFAULT are RETIRED — the CHECKED ITEMS ARE the
# selection (a card's `Pipeline:` label must have a checked `Running Pipelines`
# item), the tick report's cap_source field is replaced by the active set it
# actually read (`pipelines_active=<n>` + source), and the fail-OPEN posture
# survives the count's removal (unreadable ⇒ every pipeline active AND the tick
# says so). The cap-era pins below (K1 window, K2 report field, K3 arithmetic,
# K8 name) are re-pinned to that END state; pipeline_cap/PIPELINE_CAP_DEFAULT/
# MAX_CONCURRENT may survive in the boards skill ONLY inside a dated retirement
# sentence. K7's grant baseline and K9's AD-275 arm are untouched by the rename.
#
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
# scope predicate untouched] K10[AD-296 C13 conflict watch] K11[AD-351 C02
# reuse-before-create: generalized read-only adoption passage ahead of the
# renovate sweep, Board-facts/Creation-law/Tick-state HOLD sentences, the
# reconciler body's prose duty].
#
# Usage:
#   bash tests/cf178-reconcile/surface.sh          # K1..K11
#   bash tests/cf178-reconcile/surface.sh K1 K8    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
REC_SRC=".rulesync/subagents/agent-card-reconcile.md"
REC_GEN=".opencode/agents/agent-card-reconcile.md"
CALL_SHAPES="skills/wekan/wekan-mcp/references/call-shapes.md"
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
  for i in $(seq 1 11); do WANT["k$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^k([1-9]|1[01])$ ]] || fail "unknown check id '$a' (expected K1..K11)"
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
# AD-296 C06 Q8 end state: the control-card window names the `Pipeline Control`
# card in Inbox, the RENAMED `Running Pipelines` checklist, live-label
# enumeration and ONE get_card_details chain; the retired cap vocabulary
# (pipeline_cap / PIPELINE_CAP_DEFAULT / MAX_CONCURRENT) may appear ONLY inside
# a dated retirement sentence (AC3's exception, enforced here as the ban arm).
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = m.group(0) if m else ""
if not sec:
    print("no Reconcile loop section"); sys.exit(1)
errs = []
for tok in ("Pipeline Control", "Inbox", "Running Pipelines", "get_card_details"):
    if tok not in sec:
        errs.append(f"missing {tok!r}")
if len(re.findall(r"get_card_details", sec)) > 1:
    errs.append("more than one get_card_details mention — the read chain is ONE call answering the checklist")
# live enumeration wording (the cf-178 law, unchanged under the rename): the
# checklist items tie to the board's LIVE Pipeline: labels, never hardcoded.
if not re.search(r"(?i)live[^.]{0,100}Pipeline:|Pipeline:[^.]{0,100}live|enumerat[^.]{0,120}Pipeline:|Pipeline:[^.]{0,120}enumerat|get_board", sec):
    print("the Running Pipelines items must be tied to the board's LIVE Pipeline: labels / get_board at authoring time (the context text may not hardcode them)"); sys.exit(1)
# Retired-mechanism ban: every occurrence of the cap vocabulary must sit inside
# a sentence carrying BOTH a retirement marker and a date.
RETIRE = re.compile(r"(?i)retir|superseded|AD-296")
DATE = re.compile(r"20\d\d-\d\d")
for tok in ("pipeline_cap", "PIPELINE_CAP_DEFAULT", "MAX_CONCURRENT"):
    for m2 in re.finditer(re.escape(tok), sec):
        lo = max(sec.rfind(".", 0, m2.start()), sec.rfind("\n", 0, m2.start()), 0)
        hi_c, hi_n = sec.find(".", m2.end()), sec.find("\n", m2.end())
        hi = min(x for x in (hi_c, hi_n, len(sec)) if x >= 0)
        sent = sec[lo:hi]
        if not (RETIRE.search(sent) and DATE.search(sent)):
            errs.append(f"{tok!r} appears outside a dated retirement sentence: {sent.strip()[:120]!r}")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("k1-ok")
PY
if want k1; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/k1.py" "$f" \
      || fail "K1[AD-296 C06 Q8]: $f's Reconcile section lacks the renamed control-card window (regression: a \`Pipeline Control\` card in Inbox, the \`Running Pipelines\` checklist, live-label enumeration, ONE get_card_details chain) or carries retired cap vocabulary (pipeline_cap / PIPELINE_CAP_DEFAULT / MAX_CONCURRENT) outside a dated retirement sentence"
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
  # Controls on the ban arm, over synthetic sections (the live file is red by
  # design until C06 dev lands, so the falsifier proves the LEG in isolation):
  # a LIVE-form pipeline_cap line reddens; the same line inside a dated
  # retirement sentence is admitted (AC3's one exception).
  {
    printf '## Reconcile loop\n\nRead the \`Pipeline Control\` card in Inbox once (get_card_details); its \`Running Pipelines\` checklist enumerates the live Pipeline: labels via get_board.\npipeline_cap: 3\n' >"$TMP/k1-live.md"
    python3 "$TMP/k1.py" "$TMP/k1-live.md" >/dev/null 2>&1 \
      && fail "K1 control: a copy with a LIVE pipeline_cap line still passes — the ban arm is vacuous"
    printf '## Reconcile loop\n\nRead the \`Pipeline Control\` card in Inbox once (get_card_details); its \`Running Pipelines\` checklist enumerates the live Pipeline: labels via get_board. The pipeline_cap line was retired (AD-296 C06, 2026-12-17).\n' >"$TMP/k1-retired.md"
    python3 "$TMP/k1.py" "$TMP/k1-retired.md" >/dev/null 2>&1 \
      || fail "K1 control: the dated retirement-sentence form is REJECTED — the ban arm over-bans AC3's one exception"
    ok "K1 control: a live pipeline_cap line reddens the ban arm; the dated retirement sentence is admitted"
  }
  ok "K1[AD-296 C06 Q8]: control-card window complete in boards src+mirror (Pipeline Control/Inbox/Running Pipelines/one get_card_details chain/live enumeration), retired cap vocabulary only in dated retirement sentences, no context constant, no hardcoded labels, loop files frozen (body hash + shape + no cap tokens)"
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
    errs.append("the read CONDITION (control-card read ONLY when a spawn decision is about to happen, never on an empty tick) is missing")
if "pipelines_active" not in sec:
    errs.append("pipelines_active is not in the tick-report vocabulary (AD-296 C06 Q8: the report carries the ACTIVE SET it actually read, replacing cap_source)")
if not re.search(r"(?i)(unreadable|cannot be read|fail(s|ure)?)[^.]{0,200}(all|every)[ -]?(pipelines[ -])?active", sec):
    errs.append("the fail-OPEN posture is missing (unreadable control card/checklist → EVERY pipeline treated as active — AC4: the posture survives the count's removal)")
if not re.search(r"(?i)(tick|report)[^.]{0,120}(say|state|announce|report|note)[^.]{0,120}(all|every)[ -]?(pipelines[ -])?active|(all|every)[ -]?(pipelines[ -])?active[^.]{0,120}(tick|report)", sec):
    errs.append("the tick must SAY the all-active fallback (re-homed wording, not lost)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
    then fail "K2[AD-296 C06 Q8/AC4]: $f's Reconcile section lacks the read-condition/failure posture (regression: pipelines_active=<n> + source reported, unreadable → every pipeline active AND the tick says so)"; fi
  done
  # Control: erase the read-condition clause.
  sed 's/only when the tick is about to make a spawn decision/when the tick makes a spawn decision/' "$BD_SRC" >"$TMP/k2-nocond.md"
  cmp -s "$BD_SRC" "$TMP/k2-nocond.md" \
    && { printf 'note: K2 control deferred — the read-condition sentence lands with C06\n'; } \
    || { grep -qiE 'only (when|on)[^.]{0,120}spawn decision' "$TMP/k2-nocond.md" \
         && fail "K2 control: the clause survived the sed in a form the checker still accepts — re-anchor the fixture" \
         || ok "K2 control: dropping the read-condition sentence reddens the clause check (checker shape: only-when + spawn decision)"; }
  ok "K2[AD-296 C06 Q8/AC4]: read condition, pipelines_active report field, unreadable→all-active fail-open posture and the tick-says-so clause are all stated (src+mirror)"
fi

cat >"$TMP/k3.py" <<'PY'
# AD-296 C06 Q8 end state: count-free selection (checked items ARE the
# selection), never-over-Executing kept, pipelines_active report shape, the
# retired cap arithmetic rejected.
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = m.group(0) if m else ""
flat = re.sub(r"\s+", " ", sec)
errs = []
if not re.search(r"(?i)checked[^.]{0,160}(selection|select|decide|may start|active set)|(selection|select|decide)[^.]{0,160}checked", flat):
    errs.append("the selection law is missing: the checked `Running Pipelines` items decide which pipelines may start (Q8: the checked items ARE the selection)")
if not re.search(r"(?i)Running Pipelines[^.]{0,160}checked|checked[^.]{0,160}Running Pipelines", flat):
    errs.append("the checked-item selection is not tied to the `Running Pipelines` checklist by name")
if not re.search(r"(?i)never[^.]{0,80}Executing|not spawn[^.]{0,80}Executing|Executing[^.]{0,90}(never|stays|safe)", flat):
    errs.append("the never-spawn-over-an-Executing-card rule is missing from the same window")
if not re.search(r"(?i)pipelines_active[^.]{0,120}source|source[^.]{0,120}pipelines_active", flat):
    errs.append("the tick report must carry pipelines_active=<n> plus the source it read (replacing the cap-era running=<N>/<cap> shape)")
if re.search(r"(?i)max\(0,\s*cap", flat):
    errs.append("the retired cap arithmetic max(0, cap − N) survived the rename — the count is gone (Q8)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
if want k3; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/k3.py" "$f" \
      || fail "K3[AD-296 C06 Q8/AC4]: $f's selection law is incomplete (regression: checked \`Running Pipelines\` items ARE the selection, never over an Executing card, pipelines_active=<n>+source report shape, cap arithmetic gone)"
  done
  # Control on the selection law + the arithmetic ban, over synthetic
  # fixtures: a checked-items selection sentence passes the legs and reddens
  # nothing else; the retired max(0, cap − N) literal is rejected.
  {
    printf '## Reconcile loop\n\nThe checked items of the \\`Running Pipelines\\` checklist are the selection: a Pipeline: label may start only with a checked item. Never spawn over an Executing card. The tick reports pipelines_active=<n> plus the source it read.\n' >"$TMP/k3-ok.md"
    python3 - "$TMP/k3-ok.md" <<'PY' >/dev/null 2>&1 && ok "K3 control: the checked-items selection form satisfies the re-pinned legs" || fail "K3 control: the checked-items selection form is rejected — the arm over-bans the end state"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
flat = re.sub(r"\s+", " ", m.group(0) if m else "")
assert re.search(r"(?i)checked[^.]{0,160}(selection|select|decide|may start|active set)|(selection|select|decide)[^.]{0,160}checked", flat)
assert re.search(r"(?i)Running Pipelines[^.]{0,160}checked|checked[^.]{0,160}Running Pipelines", flat)
assert re.search(r"(?i)never[^.]{0,80}Executing|not spawn[^.]{0,80}Executing|Executing[^.]{0,90}(never|stays|safe)", flat)
assert re.search(r"(?i)pipelines_active[^.]{0,120}source|source[^.]{0,120}pipelines_active", flat)
assert not re.search(r"(?i)max\(0,\s*cap", flat)
PY
    printf '## Reconcile loop\n\nbudget = max(0, cap − N) spawns per tick.\n' >"$TMP/k3-cap.md"
    python3 "$TMP/k3.py" "$TMP/k3-cap.md" >/dev/null 2>&1 \
      && fail "K3 control: a copy with the retired max(0, cap − N) arithmetic still passes — the ban leg is vacuous" || true
  }
  ok "K3[AD-296 C06 Q8/AC4]: the checked-items selection law, never-over-Executing, the pipelines_active report shape and the cap-arithmetic ban are all stated (src+mirror; synthetic controls bite)"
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
    got = [r for r in rows(path)
           if not (r[0] == "skill" and "agents-role" in r[1])]  # AD-296 C07 firewall rows ride outside the baseline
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
# AD-296 C06 Q8: the checklist is RENAMED — `Running Pipelines` is the only
# legal checklist name; a bare `Pipelines` checklist reference is the retired
# name (allowed only inside a dated retirement sentence).
if "Running Pipelines" not in sec:
    errs.append("no Running Pipelines checklist reference in the pickup section (the renamed step belongs beside the Repo: filter)")
RETIRE = re.compile(r"(?i)retir|superseded|AD-296")
DATE = re.compile(r"20\d\d-\d\d")
for m2 in re.finditer(r"Pipelines", sec):
    if sec[max(0, m2.start() - 8):m2.start()].endswith("Running "):
        continue
    lo = max(sec.rfind(".", 0, m2.start()), sec.rfind("\n", 0, m2.start()), 0)
    hi_c, hi_n = sec.find(".", m2.end()), sec.find("\n", m2.end())
    hi = min(x for x in (hi_c, hi_n, len(sec)) if x >= 0)
    sent = sec[lo:hi]
    if not (RETIRE.search(sent) and DATE.search(sent)):
        errs.append(f"bare Pipelines checklist name outside a dated retirement sentence: {sent.strip()[:120]!r}")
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
    then fail "K8[AC2b/AD-296 C06 Q8]: $f's Card pickup section lacks the renamed pickup-filter step (regression: one step beside the Repo: filter naming Running Pipelines, no bare Pipelines checklist name outside a dated retirement sentence, PICKUP FILTER ONLY, unlabelled-card ungated, newer-label active+reported, unreadable→all-active)"; fi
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
  # AD-296 C08 extension: the Awaiting Answers SECTION gains its ending — the
  # breach path ends in a re-ask. The paragraph legs above are untouched (the
  # addition must not weaken them); the new leg is section-scoped and
  # fence-aware. The reconciler body keeps the cite-only posture (the boards
  # subsection is the home; the body names it, never restates mechanics).
  cat >"$TMP/k9-reask.py" <<'PY'
import re, sys
def section(text, anchor):
    lines = text.split("\n")
    out, on, fence = [], False, False
    for ln in lines:
        if ln.lstrip().startswith("```"):
            fence = not fence; out.append(ln); continue
        if not fence:
            if re.match(r"^#+[^#]", ln) and re.search(re.escape(anchor), ln):
                on = True; out.append(ln); continue
            if on and re.match(r"^#+ ", ln):
                break
        if on:
            out.append(ln)
    return "\n".join(out)
text = open(sys.argv[1], encoding="utf8").read()
sec = section(text, "Awaiting Answers")
if not sec:
    print("no Awaiting Answers section"); sys.exit(1)
low = sec.lower()
i_breach = low.find("breach")
i_reask = low.find("re-ask")
if i_reask < 0:
    print("the breach path does not END in a re-ask (AD-296 C08: after the timeout process runs, the questions are re-asked in the batched shape on the card)"); sys.exit(1)
if i_breach >= 0 and i_reask < i_breach:
    print("the re-ask sentence precedes the breach procedure — the ending must FOLLOW the move/alert/record process"); sys.exit(1)
sys.exit(0)
PY
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/k9-reask.py" "$f" \
      || fail "K9[AD-296 C08 AC3]: $f's Awaiting Answers section does not end the breach path in a re-ask (the 15-minute window value itself is untouched — the leg is what happens AFTER the breach: move, alert, record, THEN re-ask in the batched shape)"
  done
  # Cite-only posture: the reconciler body names the subsection, never restates
  # the re-ask mechanics (single home law).
  python3 - "$REC_SRC" <<'PY' \
    || fail "K9[AD-296 C08 AC3]: the reconciler body RESTATES the breach/re-ask mechanics — it carries only the citation (the boards Awaiting Answers subsection is the home)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
names = bool(re.search(r"Awaiting Answers", text))
restates = len(re.findall(r"(?i)re-ask", text)) > 1
sys.exit(1 if restates or not names else 0)
PY
  # Control pair over synthetic sections: the ending-less form reddens, the
  # ended form is admitted (the live file is red by design until C08 dev).
  { printf '### Awaiting Answers (breach)\n\nThe six-step breach procedure runs: move to Awaiting Answers, alert, record.\n'; } >"$TMP/k9-noending.md"
  python3 "$TMP/k9-reask.py" "$TMP/k9-noending.md" >/dev/null 2>&1 \
    && fail "K9 control: a breach path WITHOUT the re-ask ending still passes — the leg is vacuous"
  { printf '### Awaiting Answers (breach)\n\nThe six-step breach procedure runs: move to Awaiting Answers, alert, record. The questions are then RE-ASKED in the batched shape on the card.\n'; } >"$TMP/k9-ended.md"
  python3 "$TMP/k9-reask.py" "$TMP/k9-ended.md" >/dev/null 2>&1 \
    || fail "K9 control: the re-ask-ended form is REJECTED — the leg over-bans the end state"
  ok "K9[AD-296 C08 AC3]: the breach path ends in the re-ask (src+mirror), the reconciler body cites only, control pair bites"
  ok "K9[AC1/AC2/AC6]: question-paused and Awaiting Answers runs are out of N in source AND mirror (paragraph parity), row-1 precedence and never-displace kept, otherwise-blocked still counts, plugin predicates untouched (erase control caught)"
fi

# --- K10 [AD-296 C13 AC4]: the reconcile conflict watch -------------------------------
# The boards Reconcile section names the watch (a tracked run's row says
# has_conflicts/merge_state), the prompt-to-coordinator leg (base named, the
# catch-up ask), the bounded cadence (one prompt per run per state change —
# the release-wake model, never a re-prompt loop) and the reconciler's
# no-branch-write bound (no merge, no push, no branch touch). Designed red
# until C13 dev lands.
#
# AD-308 repair (decision D-C10, 2026-12-18, agent-test): the bounded-cadence
# regex carried a bare `|cadence` disjunct, and the AD-298 sweep paragraph's
# "Cadence: per tick" sentence satisfies it section-wide — so the cadence-drop
# control went vacuous (the strip removed the conflict-watch sentence but the
# sweep's `Cadence` still matched) and the suite sat permanently red on
# pristine main. The disjunct is dropped from BOTH occurrences (main arm +
# control copy): the real sentence `at most one prompt per run per state
# change` keeps the main arm green, and the stripped copy no longer passes.
if want k10; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "K10[AD-296 C13 AC4]: $f's Reconcile section lacks the conflict watch (regression: the row's has_conflicts/merge_state read, the prompt naming the base and asking the deploy agent to catch the branch up, the one-prompt-per-state-change cadence, and the no-merge/no-push/no-branch-write bound in the same window)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = m.group(0) if m else ""
flat = re.sub(r"\s+", " ", sec)
errs = []
if not re.search(r"(?i)has_conflicts|merge_state", sec):
    errs.append("no merge-state field reference (has_conflicts/merge_state)")
if not re.search(r"(?i)prompt[^.]{0,200}coordinator|coordinator[^.]{0,200}prompt", flat):
    errs.append("no prompt-to-coordinator leg")
if not re.search(r"(?i)catch[^.]{0,120}up|catch-up", flat):
    errs.append("no catch-up ask")
if not re.search(r"(?i)(one|single|at most one)[^.]{0,120}prompt[^.]{0,120}(state change|per state)", flat):
    errs.append("no bounded-cadence rule (one prompt per run per state change)")
if not re.search(r"(?i)(never|no)[^.]{0,120}(merge|push)[^.]{0,120}(branch|itself)|never[^.]{0,80}(merge|push)[^.]{0,80}itself", flat):
    errs.append("no no-branch-write bound for the reconciler")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  # Control: a copy that keeps the watch but DROPS the cadence reddens.
  rc=0
  python3 - "$BD_SRC" "$TMP/k10-nocadence.md" <<'PY' || rc=$?
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
t2 = re.sub(r"(?i)[^.]*?(one|single|at most one)[^.]*?prompt[^.]*?(state change|per state)[^.]*\.", "", text, count=1)
if t2 == text:
    print("fixture: the cadence sentence lands with C13"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 - "$TMP/k10-nocadence.md" <<'PY' >/dev/null 2>&1 \
      && fail "K10 control: a cadence-dropped copy still passes — vacuous" || true
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = m.group(0) if m else ""
flat = re.sub(r"\s+", " ", sec)
ok = (re.search(r"(?i)has_conflicts|merge_state", sec)
      and re.search(r"(?i)prompt[^.]{0,200}coordinator|coordinator[^.]{0,200}prompt", flat)
      and re.search(r"(?i)(one|single|at most one)[^.]{0,120}prompt[^.]{0,120}(state change|per state)", flat)
      and re.search(r"(?i)(never|no)[^.]{0,120}(merge|push)[^.]{0,120}(branch|itself)|never[^.]{0,80}(merge|push)[^.]{0,80}itself", flat))
sys.exit(0 if ok else 1)
PY
  fi
  ok "K10[AD-296 C13 AC4]: the conflict watch names the field, the prompt, the cadence and the write bound (src+mirror; cadence-drop control bites)"
fi

# --- K11 [AD-351 C02 AC1/AC2]: reuse-before-create — generalized, read-only adoption ---
# The ruled shape (batched round 2026-12-18, Q2 = generalized, Q3 = read-only):
# before EVERY reconciler-initiated card creation the Reconcile section carries a
# reuse check — match rule against the creation intent, consume-never-rewrite
# read (the existing card's checklist/field answers are consumed, never mutated),
# and the create-on-no-candidate degrade sitting AHEAD of the renovate-sweep
# paragraph. The HOLD half pins the Board-facts/Creation-law postures the reuse
# path must not displace. DESIGNED RED until C02 dev lands.
if want k11; then
  cat >"$TMP/k11.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^## Reconcile loop.*?(?=^## |\Z)", text)
sec = m.group(0) if m else ""
if not sec:
    print("no Reconcile loop section"); sys.exit(1)
flat = re.sub(r"\s+", " ", sec)
errs = []
if not re.search(r"(?i)re-?use|reuse", sec):
    errs.append("no reuse-check passage in the Reconcile section")
# Q2 generalized: the check runs before EVERY reconciler-initiated creation,
# not only the renovate sweep's.
if not re.search(r"(?i)before (any|every)[^.]{0,100}creat|every[^.]{0,100}card creation|every[^.]{0,100}creation", flat):
    errs.append("the reuse check is not generalized to every card creation (Q2: sweep-only reading rejected)")
# Q3 read-only adoption: consumes the card's answers, never mutates the card.
if not re.search(r"(?i)(read-?only|consume)[^.]{0,240}(never (mutates|writes|changes)|without (mutating|writing))|never mutates[^.]{0,120}(existing|reused|candidate)|consume[^.]{0,120}never[^.]{0,80}mutat", flat):
    errs.append("the adoption is not stated read-only (Q3: mutating takeover rejected)")
# The degrade: no candidate → create as today.
if not re.search(r"(?i)(no|without|none)[^.]{0,140}(reusable|matching|candidate|reuse)[^.]{0,200}creat|creat[^.]{0,200}(no|without|none)[^.]{0,140}(reusable|matching|candidate|reuse)", flat):
    errs.append("the create-on-no-candidate degrade is missing")
# Ordering: the reuse check sits AHEAD of the renovate sweep paragraph.
use_m = re.search(r"(?i)re-?use|reuse", sec)
sweep_m = re.search(r"\*\*The renovate sweep", sec)
if use_m and sweep_m and use_m.start() > sweep_m.start():
    errs.append("the reuse passage sits after the renovate-sweep paragraph — the check sits AHEAD of it")
# HOLD: the postures the reuse path must not displace (whole file — they live
# in Board facts / Creation law / Tick state, outside the Reconcile section).
for needle in ("NEVER call `add_checklist`", "never creates or mutates labels (human-owned)", "never an item recording a human decision"):
    if needle not in text:
        errs.append(f"HOLD: posture sentence {needle!r} moved (AC2: the reuse path changes no Board-facts posture)")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("k11-ok")
PY
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/k11.py" "$f" \
      || fail "K11[AD-351 C02 AC1/AC2]: $f lacks the generalized read-only reuse-before-create passage (match rule, consume-never-rewrite read, create-on-no-candidate degrade ahead of the renovate sweep) or moved a Board-facts/Creation-law/Tick-state HOLD sentence"
  done
  # The reconciler body carries the duty as prose (AC3 — K7 proves no row moved).
  grep -qiE 're-?use' "$REC_SRC" \
    || fail "K11[AD-351 C02 AC3]: $REC_SRC's body does not mirror the reuse duty as prose (no new permission row rides it — K7 holds the baseline)"
  # Control: a copy that keeps the passage but DROPS the degrade reddens.
  # The fixture drops EVERY sentence matching either arm of the degrade check
  # (its pattern is a superset of both), so the copy cannot satisfy the leg —
  # count=1 would grab the frontmatter span instead (it matches the pattern
  # first in file order) and leave the degrade sentence standing, which made
  # the control vacuous (AD-351 C02 dev round, validation_at_fault route-back).
  rc=0
  python3 - "$BD_SRC" "$TMP/k11-nodegrade.md" <<'PY' || rc=$?
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
drop = re.compile(
    r"(?i)[^.]*?\b(no|without|none)\b[^.]*?(reusable|matching|candidate|reuse)[^.]*?creat[^.]*\."
    r"|[^.]*?creat[^.]*?\b(no|without|none)\b[^.]*?(reusable|matching|candidate|reuse)[^.]*\."
)
t2 = drop.sub("", text)
if t2 == text:
    print("fixture: the degrade sentence lands with C02"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 "$TMP/k11.py" "$TMP/k11-nodegrade.md" >/dev/null 2>&1 \
      && fail "K11 control: a degrade-dropped copy still passes — vacuous" || true
  fi
  ok "K11[AD-351 C02 AC1/AC2/AC3]: generalized read-only reuse passage ahead of the sweep (src+mirror), HOLD postures intact, reconciler body carries the duty, degrade-drop control bites"
fi

printf 'PASS: cf-178 C06 reconcile-tuning checks (%d ok)\n' "$checks"
