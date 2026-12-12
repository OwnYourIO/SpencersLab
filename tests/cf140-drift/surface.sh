#!/usr/bin/env bash
# cf-140 C01 — the drift-repair + Q-A flip transition pins (written ahead by
# agent-test; C01 dev makes them pass — the measured-red → green transitions
# ARE this chunk's arms, per chunks/C01.md "## Tests").
#
# This suite is the NEW pin home for C01: it does not edit the measured-red
# suites (noop-marker N8, pipeline-models M8, agents-md c13/c7, provider-loops
# t14/t6 stay ledgered; C01 dev re-pins N8 and adds the admit lines there per
# the chunk's own tasks). d3 mirrors the N8 re-pin target state (the retired
# worker row on the served literal; the C17 end state: the dispatch file deleted
# by Q-B, card-reconcile.md carrying the ruled row), d4 mirrors the M8-H pairing
# leg (the final six carrier set), d5 proves the cf-140 admit lines are what
# let this ticket's own committed docs paths through the scope unions, and
# d6 pins the dispatch file's Q-A ruled value for the transition window
# (existence-guarded; C17 retires the arm).
#
# AC trace: d1[AC1 --check green] d2[AC2 source parity + AC3 dispatcher tokens
# and contiguous runner-model shape] d3[AC4 loop-file mirror of the N8 re-pin
# target: the retired worker's rows + frozen BODY; the C17 end state (dispatch
# file deleted, card-reconcile.md carrying the ruled row)] d4[AC5 the six-surface
# runner-literal pairing — the final M8-H carrier set] d5[AC6 partial — the
# cf-140 admit lines are present and load-bearing] d6[AC4 transition window:
# the dispatch file's ruled value pinned while it exists (C01→C16); C17
# retires the arm].
#
# Red posture (measured at this tip, not inherited from the plan): d2/d3/d4 are
# the C07 re-pin arms — they went red when the loop rows and the rules sentence
# moved to the served id and green again when this suite's RUNNER constant moved
# with them (cf178-loops S5 is the one-shared-truth guard for that moment). d5
# is green, d6 skips itself because the dispatch file is gone (the pin died with
# the surface, by design), and d1 runs rulesync generate --check where the tool
# resolves; it reports skip rather than a verdict where it does not.
#
# Offline-deterministic text pins + the rulesync --check gate (report-only,
# never a worktree generate — the C01 HARD PRECONDITION). No server, no board
# call.
#
# Usage:
#   bash tests/cf140-drift/surface.sh           # d1..d6
#   bash tests/cf140-drift/surface.sh d2 d4     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=".rulesync/rules/overview.md"
LOOP=".agents/loops/pipeline-worker.md"
LOOPD=".agents/loops/pipeline-dispatch.md"
LOOPR=".agents/loops/card-reconcile.md"
GATE_SUITE="tests/agent-board-coord/gate.sh"
AGENTS_MD_SUITE="tests/agent-board-coord/agents-md.sh"
RUNNER="gpu-ai/qwen3.8-flash-next-radiance-long-context"   # cf-178 rulings 5 + 6, 2026-12-07 (DECISIONS D35); the row rode Q-A 2026-11-23
TICKET_FOLDER=".agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile"
TICKET_PATH="$TICKET_FOLDER/chunks/C01.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1"; }

TMP=$(mktemp -d /tmp/opencode/cf140-drift-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["d$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^d[1-6]$ ]] || fail "unknown check id '$a' (expected d1..d6)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/sectwin.py" <<'PY'
# Window scoped to one heading's section (the sibling suites' convention): the
# contract tokens must read as ITS passage — section-scoped to the next
# heading, so a token smuggled into later prose does not satisfy the pin.
import re, sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span, title = argv[0], int(argv[1]), argv[2]
needles = [n.lower() for n in argv[3:]] if ci else argv[3:]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*' + re.escape(title) + r'[^\n]*\n(.*?)(?=^#+[^\n]*$|\Z)', text)
if not m:
    print(f'section "{title}" not found'); sys.exit(1)
body = m.group(1).lower() if ci else m.group(1)
pts = []
for n in needles:
    i = body.find(n)
    if i < 0:
        print(f'needle "{n}" not in section "{title}"'); sys.exit(1)
    pts.append(i)
if max(pts) - min(pts) > span:
    print(f'section "{title}" needles span {max(pts) - min(pts)} > {span} — scattered')
PY

cat >"$TMP/stripcopy.py" <<'PY'
# Fabricated-drift control fixture: a copy of the file with EVERY occurrence of
# one anchor token removed — the same window call must fail against it, proving
# the pin is keyed to the contract line and not satisfiable by file-wide scatter.
import sys
src, dst, token = sys.argv[1], sys.argv[2], sys.argv[3]
t = open(src, encoding="utf8").read()
if token not in t:
    print(f'control fault: anchor token "{token}" absent from {src} — the pin for it is vacuous'); sys.exit(3)
open(dst, "w", encoding="utf8").write(t.replace(token, ""))
PY

RS=""
if command -v rulesync >/dev/null 2>&1; then
  RS="rulesync"
elif npx --no-install rulesync --version >/dev/null 2>&1; then
  RS="npx --no-install rulesync"
fi

# --- d1: the repaired source regenerates clean (AC1) --------------------------
# Measured red at HEAD: the committed AGENTS.md carries the cf-126 dispatcher
# paragraph that the pre-cf-126 overview.md source would erase on a bare
# generate (the planning-session clobber, DECISIONS). Green = the source and
# the generated surface agree again.
if want d1; then
  if [ -z "$RS" ]; then
    skip "d1: rulesync not resolvable here (PATH or npx cache) — the drift gate was not run — re-run where it is available"
  else
    timeout 300 npx --yes rulesync@37.0.0 generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "d1[AC1]: rulesync generate --check is not clean — the source repair has not landed (the clobber direction is still live)"; }
    ok "d1[AC1]: rulesync generate --check clean — the drift is repaired at the source (via $RS)"
  fi
fi

# --- d2: the merged paragraph — cf-126 structure + the ruled runner literal --
# One truth, three pins (C01 Notes): the merged text is the cf-126 dispatcher
# era STRUCTURE (the committed AGENTS.md paragraph wins) carrying the owner-
# ruled runner literal — so it simultaneously satisfies agents-md c13 (the wake +
# delegated pairing in the SOURCE) and the M8-H pairing law (one byte across
# carriers). The "runner model" and its backticked literal must be CONTIGUOUS
# on one line (measured shape detail: the committed paragraph splits them
# across a line break; the M8-H extraction regex cannot cross it).
if want d2; then
  [ -f "$SRC" ] || fail "d2: $SRC missing (harness fault)"
  # AC3's grep set, windowed to the section so a token smuggled elsewhere does
  # not satisfy the pin. cf-140 C17 re-point (Q-B finalizes the retirement):
  # the paragraph structure is now the RECONCILER's — the dedicated loop
  # file (card-reconcile.md), the reconciler agent, the proxy-forward
  # delegated exit (the no-op marker survives the retirement), the release
  # wake.
  python3 "$TMP/sectwin.py" --ci "$SRC" 3000 'Pipeline worker iterations' \
    'card-reconcile.md' 'agent-card-reconcile' 'delegated' 'wake' \
    || fail "d2[cf-140 C17 re-pin of AC3]: $SRC's Pipeline-worker-iterations section does not carry the reconciler structure (the dedicated loop file, the reconciler agent, the proxy-forward delegated exit, the release wake) (designed red until C17 dev rewords the paragraph)"
  # The gate-script sentence survives the merge (provider-loops t16's leg: the
  # merged paragraph keeps the cf-50 scripts/ surface).
  grep -qF 'agent-board-coord-gate.sh' "$SRC" \
    || fail "d2[AC3/t16 leg]: $SRC never names the gate script — the merge dropped the cf-50 scripts/ surface the t16 arm guards"
  # The owner-ruled runner literal in the M8-H-matchable contiguous shape.
  grep -qF "runner model \`$RUNNER\`" "$SRC" \
    || fail "d2[AC1/AC2]: $SRC does not carry the contiguous runner-model shape \`runner model \`$RUNNER\`\` — the ruled value must sit on one line (the M8-H extraction cannot cross a line break; red before the merge lands)"
  # Teeth (D83): the id cf-178 superseded is a literal prefix of $RUNNER, so a
  # `-qF` of the long value is what has to be proved here, not just observed
  # green. Plant the superseded spelling in a scratch copy of the source — the
  # same leg must reject it.
  SUPERSEDED="${RUNNER%-long-context}"
  sed "s|\`$RUNNER\`|\`$SUPERSEDED\`|g" "$SRC" >"$TMP/d2-oldid.md"
  if cmp -s "$SRC" "$TMP/d2-oldid.md"; then
    fail "d2 control: the planted superseded id left the copy byte-identical — the mutant never fired, so the contiguous pin proves nothing"
  fi
  if grep -qF "runner model \`$RUNNER\`" "$TMP/d2-oldid.md"; then
    fail "d2 control: a source copy carrying the superseded runner id still satisfied the contiguous pin — the arm is vacuous (D83)"
  fi
  # Fabricated-drift control: strip the dedicated-loop-file citation from a
  # temp source copy — the section window must reject it (an uncaught mutant
  # means the pin is satisfiable by file-wide scatter).
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d2-off.md" 'card-reconcile.md' \
    || fail "d2 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d2-off.md" 3000 'Pipeline worker iterations' \
    'card-reconcile.md' 'agent-card-reconcile' 'delegated' 'wake' >/dev/null 2>&1; then
    fail "d2 control: the copy with the dedicated-loop-file citation stripped still passed — the pin does not key the reconciler structure"
  fi
  ok "d2[cf-140 C17 re-pin of AC2/AC3]: the source carries the reconciler structure + the gate-script sentence + the contiguous runner literal (windowed); the stripped-copy control reddens"
fi

# --- d3: the N8 re-pin target state — worker frozen; the C17 end state -------
# The measured-red N8 legs (ledgered, NOT edited here) pin a superseded world:
# the negative leg still expects the worker file at the 2026-11-09 strata-q4
# literal (the 2026-11-22 ruling moved the six carriers and missed this arm)
# and the C04-state leg expects the pre-Q-A 27b-radiance value. This arm
# mirrors the RE-PIN TARGET the chunk orders: the worker file keeps its agent
# row and the ruled runner literal with its lineage (cf-178 C07 lifted the whole-
# file freeze), and the C17 end state
# pins the dispatch file's DELETION (Q-B) + card-reconcile.md carrying the
# ruled row. It never pins the dispatch file's mid-window value — that pin is
# d6, the transition-window leg (V2: a header claiming a value pin this arm
# does not carry is the defect being repaired). The worker half stays after
# C17 (never delete an assertion — the N8 re-pin law).
if want d3; then
  [ -f "$LOOP" ] || fail "d3: $LOOP missing (harness fault)"
  # ARM-DEFECT repair (cf-140 C17 test lane, the M-1 precedent): the pre-C17
  # pre-check demanded $LOOPD EXIST ("harness fault — the file exists at
  # HEAD"), while the section (b) leg below demands it ABSENT. With Q-B =
  # RETIRE ruled the file is deleted, so the arm was UNWINNABLE — a red no
  # dev could clear. The existence pre-check is gone; the arm now tests the
  # claim it was written for: the deletion itself.
  # (a) the retired file's BODY is untouched since HEAD (hash parity) and its
  # two ruled rows carry what cf-178 rulings 5 + 6 + the cf-197 Q-A operand
  # move (ccac17c9f) settled: the agent row names the surviving -local lane,
  # and the served runner literal carries its lineage note. The old
  # byte-freeze reading of this leg died with the retirement — provider-loops
  # t8 is now the arm that proves the delta stayed in frontmatter + comment.
  head_hash=$(git show "HEAD:$LOOP" | sha256sum | cut -d' ' -f1)
  now_hash=$(sha256sum "$LOOP" | cut -d' ' -f1)
  [ "$head_hash" = "$now_hash" ] \
    || fail "d3[AC4 negative]: $LOOP is not byte-identical to HEAD — this suite edits no loop file; its task's retirement is the owner's hygiene step, never an edit here"
  # Operand era (cf-197 Q-A ccac17c9f, then the PR-FLIP owner directive of
  # 2026-12-12, commit e613594e6): the agent row legitimately moved to the
  # surviving -local lane, then to agent-board-coord-pr when the directive
  # made the PR class the board family's default launch variant. The
  # repurposing guard below still bites: any OTHER name (a dispatch
  # resurrection) reddens.
  grep -qE '^agent: agent-board-coord-pr$' "$LOOP" \
    || fail "d3[AC4 negative, PR-flip operand era]: $LOOP's agent row moved beyond the ruled -pr operand (Q-A ccac17c9f, then owner directive e613594e6 of 2026-12-12) — repurposing the file is the rejected shape"
  grep -qE "^model: $RUNNER\$" "$LOOP" \
    || fail "d3[AC4 negative, re-pin target]: $LOOP's model row is not the served runner literal — cf-178 rulings 5 + 6 moved it off the superseded 2026-11-22 public id (the tick-test assertion's own law: a re-flip re-pins, never deletes)"
  for cite in '2026-11-22' '2026-12-07'; do
    grep -qi "$cite" "$LOOP" \
      || fail "d3[AC4 negative]: $LOOP's model-ruling note lost the $cite lineage — a re-pin rewrites the byte everywhere at once, and the ruling chain rides the literal"
  done
  # (b) cf-140 C17 re-point (Q-B = RETIRE, ruled): the dispatch file is
  # DELETED — the Q-A flip was the transient doc-truth repair the ruling
  # anticipated ("C01 repairs the doc to the ruled value and C17 then removes
  # it", DECISIONS). The Q-A end state's carrier is card-reconcile.md: its
  # model row carries the runner literal (C06), and the C04-state pin
  # (N8's 27b-radiance leg) retires with the file — the ruling chain is
  # complete, the surface moved.
  [ ! -f "$LOOPD" ] \
    || fail "d3[cf-140 C17 re-pin of AC4]: $LOOPD still exists — Q-B (RETIRE, ruled) deletes it with the dispatcher agent; a surviving dispatch file is the Q-B regression"
  [ -f "$LOOPR" ] \
    || fail "d3[cf-140 C17 re-pin of AC4, DESIGNED RED]: $LOOPR missing — the Q-A end-state carrier is C06's surface (designed red before dev)"
  grep -qE "^model: $RUNNER\$" "$LOOPR" \
    || fail "d3[cf-140 C17 re-pin of AC4]: $LOOPR's model row is not the ruled $RUNNER — the Q-A end state: the reconciler surface carries the literal (C06)"
  # Fabricated-drift control: a repurposed copy of the OLD file must be
  # rejected by the agent-row pin (the negative arm's teeth).
  sed 's/^agent: agent-board-coord-pr$/agent: agent-board-dispatch/' "$LOOP" >"$TMP/repurposed.md"
  if grep -qE '^agent: agent-board-coord-pr$' "$TMP/repurposed.md"; then
    fail "d3 control: the fabricated repurposing copy still matched the pinned operand — the negative arm is vacuous"
  fi
  # Teeth for the runner-row pins (D83): the superseded id is a literal prefix
  # of $RUNNER, so plant it on copies of both loop files — the anchored pins
  # above must reject it, or they are matching by prefix and guarding nothing.
  SUPERSEDED="${RUNNER%-long-context}"
  for f in "$LOOP" "$LOOPR"; do
    sed "s|^model: ${RUNNER}\$|model: $SUPERSEDED|" "$f" >"$TMP/d3-oldrow.md"
    if cmp -s "$f" "$TMP/d3-oldrow.md"; then
      fail "d3 control: the planted superseded row left the $f copy byte-identical — the mutant never fired"
    fi
    if grep -qE "^model: $RUNNER\$" "$TMP/d3-oldrow.md"; then
      fail "d3 control: a $f copy carrying the superseded runner id still passed the anchored row pin — the arm is prefix-vacuous (D83)"
    fi
  done
  ok "d3[cf-178 C07 re-pin of AC4]: the retired worker file matches HEAD (hash + agent row + the served runner literal with its 2026-11-22/2026-12-07 lineage); the dispatch file is deleted by Q-B and card-reconcile.md carries the same ruled model row; the repurposing mutant reddens"
fi

# --- d6: the dispatch runner row's transition-window pin (C01 AC4) ----------
# The Q-A flip's ruled value (the owner overrode the planner's recommendation)
# is pinned here while the dispatch file exists — the 16 chunk tips C01→C16.
# Without this leg the value is unpinned for the whole window: N8's dispatch
# arms are retired, d3 pins the file's DELETION (the C17 end state), and
# d4/M8-H's carrier set is the final six without the dispatch file (V2,
# DECISIONS 2026-11-24 — "coverage migrates, never vanishes").
# Existence-guarded: while $LOOPD exists its `^model:` row must equal $RUNNER;
# after the C17 deletion the guard skips and the pin dies with the surface
# (never a false red at C17). C17 retires this arm (its own re-point removes
# the block; d3's worker half + the card-reconcile.md leg stay).
# Green from the C01 tip (the flip landed with the file); the stale-row
# control below proves the pin is keyed to the row, not vacuously green.
if want d6; then
  if [ ! -f "$LOOPD" ]; then
    skip "d6[C01 AC4 transition window]: $LOOPD is gone — the C17 deletion has landed; this arm is retired by C17 (the ruled value's pin moves to card-reconcile.md via d3)"
  else
    grep -qE "^model: $RUNNER\$" "$LOOPD" \
      || fail "d6[C01 AC4 transition window]: $LOOPD's model row is not the Q-A ruled $RUNNER — the owner-ruled flip value must be pinned while the file exists (C01→C16)"
    # Drift control: a temp copy with the row flipped to a stale pre-Q-A
    # value must be rejected (a pin that passes a stale row is the V2 class).
    sed 's/^model: .*/model: gpu-ai\/qwen3.8-flash-next-strata-q4/' "$LOOPD" >"$TMP/d6-stale.md"
    grep -qE "^model: $RUNNER\$" "$TMP/d6-stale.md" \
      && fail "d6 control: the planted stale strata-q4 row still passed the pin — the leg is inert"
    ok "d6[C01 AC4 transition window]: the dispatch file's model row carries the Q-A ruled radiance literal while the file exists (dies with the C17 deletion — C17 retires this arm); the planted stale row reddens"
  fi
fi

# --- d4: runner-literal pairing across the six surfaces (AC5) --------------
# The M8-H pairing law, cf-140 C17 re-point (the transition window is over):
# the six carriers are worker loop, overview.md, generated AGENTS.md,
# card-reconcile.md (the Q-A end-state carrier; it replaced the tick test —
# deleted with the plugin in C15 — and the dispatch file — deleted by Q-B),
# the provider-loops pin, the agents-md loop pin. All must carry the SAME
# single byte. This suite is a HEAD-state pin, not a range pin — the M8-H
# range half (CF143_BASE_SHA) stays in pipeline-models.
# Designed RED at HEAD: card-reconcile.md is C06's surface (absent at HEAD);
# green from the C06 tip, and the Q-B deletion of the dispatch carrier is a
# no-op for this arm (the carrier set is the final six).
if want d4; then
  cat >"$TMP/pair7.py" <<'PY'
# The six-surface pairing (C17 final carrier set): M8-H's per-surface
# extractors, with card-reconcile.md in the worker frontmatter shape (one
# `model:` row).
# M8-H's own comparison law: no surface may parse nothing (an extractor that
# finds nothing is the thing that broke), and the set of parsed literals
# across all surfaces must be the single owner-ruled byte.
import os
import re
import sys

RUNNER = "gpu-ai/qwen3.8-flash-next-radiance-long-context"   # cf-178 rulings 5 + 6, 2026-12-07 (D35); the row rode Q-A 2026-11-23
SOURCES = {
    ".agents/loops/pipeline-worker.md": r"^model:\s*(\S+)\s*$",
    ".rulesync/rules/overview.md": r"runner model `([^`]+)`",
    "AGENTS.md": r"runner model `([^`]+)`",
    ".agents/loops/card-reconcile.md": r"^model:\s*(\S+)\s*$",
    "tests/provider-loops/surface.sh": r"model\s*[=:]\s*(gpu-ai/[A-Za-z0-9._/-]+)",
    "tests/agent-board-coord/agents-md.sh": r"'loop' (?:\|[^\n]*)?'(gpu-ai/[^']+)'",
}

def literals(texts):
    out = {}
    for path, rx in SOURCES.items():
        hits = re.findall(rx, texts[path].replace("\\.", "."), re.M)
        hits = sorted({h for h in hits if h.startswith("gpu-ai/")})
        out[path] = hits
    return out

paths = list(SOURCES)
for p in paths:
    if not os.path.exists(p):
        print(f"{p} missing — card-reconcile.md is C06's surface (designed red before dev); any other missing carrier is a harness fault")
        sys.exit(1)
texts = {p: open(p, encoding="utf8").read() for p in paths}
lit = literals(texts)
missing = {p: h for p, h in lit.items() if not h}
assert not missing, f"no runner-model literal parsed out of {sorted(missing)} — the extractor is the thing that broke, fix the leg"
distinct = {h for hits in lit.values() for h in hits}
assert len(distinct) == 1, (
    "the six runner surfaces disagree: "
    + "; ".join(f"{p}={h}" for p, h in sorted(lit.items()) if len(h) != 1 or h[0] != next(iter(distinct)))
    + " — the pairing law is one byte across loops, rules, generated AGENTS.md and every byte-pin"
)
cur = next(iter(distinct))
assert cur == RUNNER, (
    f"the paired runner literal is {cur}, want {RUNNER} (cf-178 rulings 5 + 6 of 2026-12-07, D35; the chain "
    "cf-106 OQ-14 2026-11-03 -> 2026-11-09 strata-q4 -> 2026-11-22 radiance -> 2026-11-23 Q-A flash-next-radiance "
    "-> 2026-12-07 the served id must be cited where the literal lives — a re-pin rewrites the byte everywhere at once, never one surface)"
)

# Teeth: an inventory that cannot fail is the vacuous-needle class FRICTION
# already recorded, so the comparison runs against a planted drift — mutate the
# successor surface (card-reconcile.md, the C17 carrier) and the leg must see
# exactly that surface as the odd one out.
drifted = dict(texts)
drifted[".agents/loops/card-reconcile.md"] = drifted[".agents/loops/card-reconcile.md"].replace(RUNNER, "gpu-ai/planted-drift-model", 1)
dlit = literals(drifted)
dvals = {h for hits in dlit.values() for h in hits}
assert len(dvals) == 2, "the pairing comparison cannot see a planted single-surface drift — the leg is vacuous"
odd = sorted(p for p, h in dlit.items() if h != [RUNNER])
assert odd == [".agents/loops/card-reconcile.md"], f"planted drift reported the wrong surface(s): {odd}"
print("ok")
PY
  python3 "$TMP/pair7.py" \
    || fail "d4[cf-140 C17 re-pin of AC5]: the runner-model literal is not paired across its six surfaces (the final M8-H carrier set; designed red at HEAD until card-reconcile.md lands, C06)"
  ok "d4[AC5]: the six runner surfaces carry one byte (the served runner literal the owner ruled 2026-12-07); the planted card-reconcile drift is the odd one out"
fi

# --- d5: the cf-140 admit lines are present and load-bearing (AC6 partial) --
# C01 dev joins this ticket's plan folder to the scope unions of gate.sh t14
# and agents-md c7 (the cf-143 own-folder precedent row). This arm proves the
# line does the work it claims: the EXTRACTED case-pattern union of each suite
# admits this ticket's own committed docs paths, and a temp copy with the line
# stripped stops admitting them (the drift control — a line whose absence the
# union tolerates is decoration, not an admit). Designed RED at HEAD (the line
# is absent from both suites' unions).
if want d5; then
  cat >"$TMP/admit.py" <<'PY'
# Extract the scope-union case block of one suite (the house shape: one
# `case "$p" in` of `|`-separated backslash-continued globs ending at
# `) : ;;`) and test whether a set of paths is admitted by it. fnmatch
# matches bash-case glob semantics for these patterns (`*` crosses `/` in
# both); quote chars are stripped wholesale (the union's one quoted-then-
# bare concatenation, ".github/"workflows/…, unquotes to the same path).
import fnmatch
import sys

def patterns(path):
    t = open(path, encoding="utf8").read()
    i = t.index('case "$p" in')
    j = t.index(') : ;;', i)
    block = t[i + len('case "$p" in'):j]
    lines = block.rstrip("\n").split("\n")
    if lines and lines[-1].endswith(")"):
        lines[-1] = lines[-1][:-1]
    block = "\n".join(lines).replace("\\\n", " ")
    return [p for p in (x.strip().replace('"', "") for x in block.split("|")) if p]

def admits(pats, path):
    return any(fnmatch.fnmatchcase(path, p) for p in pats)

suite, mode = sys.argv[1], sys.argv[2]
paths = sys.argv[3:]
pats = patterns(suite)
tok = ".agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/*"
present = any(tok in p for p in pats)
if mode == "present":
    assert present, f"{suite}: the cf-140 plan-folder line is missing from the scope union"
    for p in paths:
        assert admits(pats, p), f"{suite}: the union does not admit the ticket's committed docs path {p} — the line is present but not load-bearing"
else:
    assert not present, f"{suite}: the strip did not remove the cf-140 line — the control fixture is broken"
    for p in paths:
        assert not admits(pats, p), f"{suite}: with the cf-140 line stripped, the union still admits {p} — the line is not what carries the admission"
print("ok")
PY
  # The committed docs paths that every later chunk's gate run must admit
  # (the folder is committed at HEAD; the set is the gate's real workload).
  DOCS=(
    "$TICKET_FOLDER/2026-11-23-feat-cf-140-feat-agent-card-reconcile.md"
    "$TICKET_FOLDER/STATE.json"
    "$TICKET_FOLDER/DECISIONS.md"
    "$TICKET_FOLDER/chunks/C01.md"
  )
  # (a) the line is present in both suites' unions.
  grep -qF "$TICKET_FOLDER/*" "$GATE_SUITE" \
    || fail "d5[AC6]: gate.sh's t14 scope union lacks the cf-140 plan-folder line (red at HEAD — C01 dev adds it, cf-143 own-folder precedent)"
  grep -qF "$TICKET_FOLDER/*" "$AGENTS_MD_SUITE" \
    || fail "d5[AC6]: agents-md.sh's c7 scope union lacks the cf-140 plan-folder line (red at HEAD — C01 dev adds it, cf-143 own-folder precedent)"
  # (b) load-bearing: the extracted unions admit this ticket's committed docs paths.
  python3 "$TMP/admit.py" "$GATE_SUITE" present "${DOCS[@]}" \
    || fail "d5[AC6]: gate.sh's t14 union, as extracted, does not admit every one of this ticket's committed docs paths — the admit line is present but not doing the work"
  python3 "$TMP/admit.py" "$AGENTS_MD_SUITE" present "${DOCS[@]}" \
    || fail "d5[AC6]: agents-md.sh's c7 union, as extracted, does not admit every one of this ticket's committed docs paths — the admit line is present but not doing the work"
  # (c) drift control: strip the line from temp copies — the same paths must
  # stop being admitted.
  python3 "$TMP/stripcopy.py" "$GATE_SUITE" "$TMP/gate-stripped.sh" "$TICKET_FOLDER/*" \
    || fail "d5 control: could not fabricate the stripped gate copy (the cf-140 line is absent — the live pin is vacuous)"
  python3 "$TMP/admit.py" "$TMP/gate-stripped.sh" stripped "${DOCS[@]}" \
    || fail "d5 control: with the cf-140 line stripped from a temp copy, gate.sh's union still admits the ticket's docs paths — the line is not load-bearing"
  python3 "$TMP/stripcopy.py" "$AGENTS_MD_SUITE" "$TMP/agents-md-stripped.sh" "$TICKET_FOLDER/*" \
    || fail "d5 control: could not fabricate the stripped agents-md copy (the cf-140 line is absent — the live pin is vacuous)"
  python3 "$TMP/admit.py" "$TMP/agents-md-stripped.sh" stripped "${DOCS[@]}" \
    || fail "d5 control: with the cf-140 line stripped from a temp copy, agents-md.sh's union still admits the ticket's docs paths — the line is not load-bearing"
  ok "d5[AC6 partial]: the cf-140 plan-folder line is present in gate.sh t14 + agents-md c7 and load-bearing — the extracted unions admit this ticket's committed docs paths, and the stripped copies stop admitting them"
fi

printf 'cf140-drift: %s checks passed, %s failed\n' "$checks" "$FAILED"
[ "$FAILED" -eq 0 ]