#!/usr/bin/env bash
# agent-board-coord debounce-gate contract suite (2026/2026-10-cf-50-feat-
# prevent-multiple-agent-board-coords, C01 + C02, + C03 round-2 re-pins).
#
# Pins D17's three-state session-operand contract for
# scripts/agent-board-coord-gate.sh (t1..t10), the /pipeline-boards-hourly
# command surface plus the manual-path byte-freeze (t11..t17), and the
# round-2 Session-origin command/skill contract (t18/t19). Written before
# the implementation exists — red-before-green by design:
#   C01 not landed: t1 fails file-not-found; t2..t9 fail as invocation
#     errors (exit 127); t10 fails-or-skips.
# Current red posture (2026-10-27, cf-58 test phase + cf-52 merge): the
#   DESIGNED REDS of cf-58 in this file were t17 and t20 — both landed with
#   C03 (six-family files + widened liveness filter). t1..t16, t18, t19 are
#   HOLD: green now and green at the C03/C05/C06 landings (t14/t15/t16
#   re-pinned from byte-freeze arms to presence/allow-set guards, see the
#   cf-58 header note; the historical operational bases of the earlier
#   tickets — 081b57889, f11bfcb85, 916044893, 72500166a — stay documented
#   above and need not pass every check between chunks;
#   "red-between-chunks-by-design" per DECISIONS). MERGE NOTE: the cf-52
#   session-origin/kickoff-mints shell-allow ladder lives ON TOP of the cf-58
#   contract — t17's cfpins admits the two sanctioned script allows
#   (`bash scripts/kickoff-mint-branch.sh *`, `bash scripts/session-origin.sh*`)
#   between the API pair and the git block; the absolute presence duties live
#   in tests/kickoff-branch/surface.sh m4 and tests/session-origin/surface.sh
#   s4, and the atpos twin pins the thirteen-row SHELL13 literal block
#   (cf-140 C17 exact-list re-pin: API four + warm joined the landed family;
#   the WANT2..WANT10 acceptor ladder and the membership-filter scripts leg
#   retired — the coord-inwork controls-round shape, proven non-vacuous by
#   t17's own four wrong-form mutants).
#   C02 not landed: t11/t13/t15/t16 fail on missing strings/files;
#     t12/t14 are invariance guards — green at plan time and must HOLD.
#   C03 not landed (round-2 base 72500166a): t11 red on the STRENGTHENED
#     windows (LIVE allow-list lacks list_swimlanes/list_lists; the
#     --threshold 0 note lacks the host clarifier); t18 red (no Session
#     origin block anywhere); t19 red first on the dead host literal still
#     shipped by the boards skill; rulesync-surface.sh c12 red on its
#     absence pin. t12/t13/t14/t15/t16/t17 HOLD — green now, and t12/t15/
#     t17 turn red the moment C03 touches a frozen byte.
#
# AC trace: t1[C01 AC2+AC5] t2[AC1 a] t3[AC1 b] t4[AC1 c] t5[AC1 d]
# t6[AC1 e] t7[AC1 f] t8[AC1 g] t9[AC1 h+i] t10[C01 AC4] t11[C02 AC1 +
# C03 AC3 strengthened] t12[C02 AC2, C03 AC4 carve] t13[AC3] t14[AC4 +
# C03 AC5 scope; cf-52 widenings] t15[AC5 + C03 AC4 round-aware HOLD] t16[AC6]
# t17[AC2/D13; cf-52 RE-PIN = base + two scoped shell allows;
# kickoff-mints RE-PIN = sanctioned forms ladder SHELL2|SHELL3;
# session-origin C02 RE-PIN = SHELL2|SHELL3|SHELL4 (fourth scoped
# `bash scripts/session-origin.sh*` origin grant; absolute four-allow presence
# duty lives in tests/session-origin/surface.sh s4, never here);
# cf-140 C17 RE-PIN = the exact-list shape coord-inwork i4 proved (API four,
# ordered scripts/date/diag lists, board-aware) + four wrong-form controls —
# the arm that stayed red on the pre-existing warm-location/API drift until
# the gate's landing made it actionable)]
# t18[C03 AC1 origin block] t19[C03 AC2 skill dynamic contract].
#
# cf-85 (2026-10-29, cf-85-refactor-wekan-slug-session-link): t14's plan-folder
# admit is this suite's only cf-85 duty. Every other arm is a HOLD — the flip
# rewrites the boards skill's custom-field passages, the three board-coord
# twins and the manual /pipeline-boards pair, while t11/t13/t18 probe the
# HOURLY command pair and t19's windows sit on the Config-constants resolution
# text the flip leaves intact.
#
# AC7 (regression) is not re-implemented here: run
# tests/agent-coord/rulesync-surface.sh and agents-md.sh; their scope
# allow-lists carry this ticket's in-surface paths, and agents-md.sh c8's
# AGENTS.md section allow-set includes "Where things live" — this ticket's
# scripts/ bullet lands there, so the regression holds at any CHUNK_BASE.
#
# cf-52 posture (this branch shares the suite): t17 was RE-PINNED from D13's
# byte-freeze to the coord pair's delta contract (the two scoped `opencode
# api` session allows, D10); t14's allow-set carried cf-52's in-scope paths.
# cf-58 RE-PIN (2026-10-cf-58-feat-standalone-agent-merge, C03): the coord
# family is SIX agents now (2 alias + 4 variants) and their sanctioned
# permission content grows the git block, so the exact-two-allow delta is
# retired — t17 re-pins to the ABSOLUTE family contract (API containment at
# the pinned position + git-only additional shell rows + variant rosters,
# cfpins.py, the coord-inwork i4 twin convention); the historical arm A /
# arm B refs (081b57889, f11bfcb85, 916044893) stay documented above. t14's
# allow-set admits the cf-58 surfaces (the whole subagent/command/skill tree
# is this ticket's workshop; infra dirs stay fenced). t15/t16 shed their
# byte-freeze arms because C03/C05 legitimately edit the agent bodies and
# the rules bullets — the surviving contract is the hourly-pointer presence
# and the scripts/gate facts. t20 (new) pins the widened liveness filter.
# t11/t12/t13/t18/t19 HOLD unchanged.
#
# tests-edit-perms posture (2026-10-26, D4/D9/D10/D11 fold-in) — the current
# discipline for this suite and its siblings:
#   - Operational bases: every run must pass at default BASE=HEAD (arm B — the
#     committed-delta posture on the integrated line, main >= 124fc2ae8) AND at
#     CHUNK_BASE=081b57889 (arm A — the landing parent of the cf-52 content
#     20ed5dfaf). Historical bases need not pass: f11bfcb85 (unrelated renovate
#     chore), 916044893 as a chunk base (its child 081b57889 is the release-bot
#     Chart.yaml commit the scope guards do not admit, D11), the cf-52 branch
#     bases (b0c975bf6-era) and the pre-landing round-2 base 72500166a.
#   - t17 accepts either arm via the c2 OR-form (splice-idempotence), its line
#     twins are arm-aware, and its shape blocks stay unconditional; the
#     kickoff-mints C02 re-pin widens the accepted delta to the SHELL2|SHELL3
#     forms ladder with base-gated admission (a base carrying the mint allow
#     admits only SHELL3) and keys the line twins to the base's allow count
#     (+6/+9 from a no-allow base, +3 mint triple from the two-allow base).
#   - t14 admits scripts/* so C01's scripts/kickoff-mint-branch.sh lands
#     in-scope; the gate script's own freeze lives in surface.sh i5.
#   - t12 carves exactly the four agents-sync references files
#     (permissions.md + pipeline-overview.md, source and generated) out of the
#     byte freeze and guards them source<->generated instead; the rest of the
#     freeze and the untracked guard stand.
#   - t14 admits this ticket's in-scope paths (agent-test/agent-dev pairs, the
#     carved references, the agents-role-test pair, tests/**) and the three
#     follow-up ticket folders 124fc2ae8 introduced.
#
# The suite is offline-deterministic: the agent-test session that wrote it
# made no dev-boards/MCP call, and no check except t10 touches a live server
# (t10 is skip-guarded, intake-ticket t14 precedent). Live positive controls
# belong to Review notes, never here.
#
# Fixture clock: NOW_MS is deliberately far in the past (2023-11-14). A script
# that ignores GATE_NOW_MS and uses the wall clock ages every fixture session
# by the full multi-year gap, so the LIVE rows go red for the right reason
# instead of passing by accident (fixture sessions are ~minutes apart).
#
# Fixture scoping for dev: every fixture session carries
# location.directory = this repo's toplevel and a constant projectID. A script
# that scopes by location.directory (the fuser convention, C01 "Notes for
# dev") is therefore a no-op on fixtures; one that scopes by a projectID it
# looked up live would break AC1(c)/(d)/(h) — the agent-name filter is the
# documented minimum, so fixture mode must not require live project facts.
#
# Usage (harness conventions from tests/agent-coord/rulesync-surface.sh):
#   bash tests/agent-coord/gate.sh                # t1..t20
#   bash tests/agent-coord/gate.sh t4 t9          # subset
#   env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-coord/gate.sh  # the BASE-relative guards require a base
# Chunk bases: C02-era guards ran 0ed96ed99/a42dc2896/87617353a; round-2
# (C03) per-chunk base is 72500166a — t12/t15/t17 freeze against that base's
# shipped round-1 content, t14 scopes the C03 delta, t18/t19 + strengthened
# t11 go red until C03 lands. t15 auto-detects which round the base belongs
# to (pointer absent in base → the one-sentence append rule; pointer present
# → the byte-frozen HOLD) so every historical base stays meaningful.
#
# cf-90 RE-PIN (2026-10-31, agent-test; 2026/2026-10-cf-90-feat-board-coord-
# improvements): t14 admits this ticket's surfaces — the cf-90 plan folder,
# the skills/wekan-board-provision hand-written skill (C01), the
# agents-role-plan pair (C02 flips its step-8 kickoff-answer list) and the
# agents-role-deploy pair C06 creates (t14 enumerates skill dirs per
# contract — this is that enumeration). SELECTION NOTE: t17 is red at
# pristine main HEAD — the coord-family shell rows drifted when main
# 7e07a6273 added `bash scripts/kickoff-warm-location.sh *` without moving
# the pinned family forms; that pre-existing permissions-matrix drift is
# tracked on its own Review card OUTSIDE cf-90 (FRICTION baseline note), so
# cf-90's chunk gates run this suite as an id subset EXCLUDING t17 (the
# sibling suites' analogous ids: coord-inwork i4, session-origin s4,
# kickoff-branch m4, wekan-mcp create-list t2) — never the whole suite, and
# never read those reds as cf-90's.
# tests/provider-loops/surface.sh t6 encodes the subset for the C04 gate.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# CHUNK_BASE is the range this suite grades (the honest-input law coord-inwork
# i4 shipped). A HEAD default is not a neutral choice: `git diff --name-only HEAD`
# is empty for every committed file, so t14's scope union collapses to the
# untracked set, t12's agents-sync byte freeze compares each file against
# itself, and t17 takes its committed branch. All three then report green having
# read nothing — a false green, worse than the false red it hides. Exit 2 is
# this suite's harness-fault code (the unresolvable-ref check below already
# returns it), so a missing input can never be mistaken for a code regression.
if [ -z "${CHUNK_BASE:-}" ]; then
  echo "harness: CHUNK_BASE is unset — refusing to report a verdict. t14's scope set, t12's agents-sync byte freeze and t17's forms ladder all diff \$CHUNK_BASE..HEAD, and the HEAD default makes that diff empty for every committed file: each passes because it saw no change at all. Run it with a base, e.g.: env CHUNK_BASE=\$(git merge-base main HEAD) bash tests/agent-coord/gate.sh" >&2
  exit 2
fi
BASE="$CHUNK_BASE"
git rev-parse --verify "${BASE}^{commit}" >/dev/null 2>&1 \
  || { echo "harness: CHUNK_BASE '$BASE' is not a commit in this repo" >&2; exit 2; }

GATE="scripts/agent-coord-gate.sh"
NOW_MS=1700000000000
FXDIR="$(pwd)"

FEATURE=".agents/plans/2026/2026-10-cf-50-feat-prevent-multiple-agent-board-coords"
# cf-52 shares the branch and re-opens the coord-pair permission surface; its
# in-scope paths join the t14 allow-set (same union-of-tickets posture as
# rulesync-surface.sh c8) and t17 is re-pinned from D13's byte-freeze to its
# sanctioned delta — now the SHELL2|SHELL3 forms ladder (kickoff-mints C02).
# kickoff-mints also admits scripts/* (C01's scripts/kickoff-mint-branch.sh —
# the plan's collision map predated this suite's scope guard being live); the
# gate SCRIPT itself ($GATE) stays byte-frozen via surface.sh i5's freeze set,
# which lists it by exact path — the t14 widening is path-admission, not
# invariance.
FEATURE3=".agents/plans/2026/2026-10-cf-52-feat-coord-session-inwork"
# cf-58 joins the union-of-tickets scope posture (same convention as the two
# widenings above): its plan folder, the whole subagent/command/skill tree it
# rewrites, the generated mirrors, the gate script itself, and the hand-
# managed .opencode/opencode.jsonc catalog (C06). Infra dirs stay fenced.
FEATURE5=".agents/plans/2026/2026-10-cf-58-feat-standalone-agent-merge"
# The owner's Q-A ruling (2026-12-11 gate round) retires the two commit-only
# coord aliases, so the family arrays carry the four variant files.
# AD-386 C04 re-pin: the two surviving coord names (the four former sources
# retired in one merge; their permission blocks are byte-identical).
CF_SRC=(.rulesync/subagents/agent-coord.md)
CF_GEN=(.opencode/agents/agent-coord.md)
RULES_SRC=".rulesync/rules/overview.md"
AGENT_SRC=".rulesync/subagents/agent-coord.md"
AGENT_GEN=".opencode/agents/agent-coord.md"
COORD_SRC=".rulesync/subagents/agent-coord.md"
COORD_GEN=".opencode/agents/agent-coord.md"
KICK_SRC_DIR=".rulesync/skills/agents-kickoff"
KICK_GEN_DIR=".opencode/skills/agents-kickoff"
RC_SRC_DIR=".rulesync/skills/agents-role-coord"
RC_GEN_DIR=".opencode/skills/agents-role-coord"
CMD_BASE_SRC=".rulesync/commands/pipeline-boards.md"
CMD_BASE_GEN=".opencode/commands/pipeline-boards.md"
CMD_SRC=".rulesync/commands/pipeline-boards-hourly.md"
CMD_GEN=".opencode/commands/pipeline-boards-hourly.md"
BOARDS_SRC=".rulesync/skills/boards"
BOARDS_GEN=".opencode/skills/boards"
AS_SRC=".rulesync/skills/agents-sync"
AS_GEN=".opencode/skills/agents-sync"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/gate-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 23); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t([1-9]|1[0-9]|2[0-3])$ ]] || fail "unknown check id '$a' (expected t1..t23)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared helpers -----------------------------------------------------------

# Fixture session builder: the field list the C01 probes pin (id, parentID,
# agent, title, time.created, time.updated, location.directory, projectID).
# Ages are seconds before NOW_MS; parentID is omitted for top-level sessions
# exactly as the live envelope omits it.
sess() { # id agent title created-ago-s updated-ago-s [parentID]
  local id="$1" agent="$2" title="$3" cago="$4" uago="$5" parent="${6:-}"
  local s="{\"id\":\"$id\",\"title\":\"$title\",\"agent\":\"$agent\""
  [ -z "$parent" ] || s="$s,\"parentID\":\"$parent\""
  s="$s,\"projectID\":\"proj_fixture\",\"location\":{\"directory\":\"$FXDIR\"}"
  s="$s,\"time\":{\"created\":$((NOW_MS - cago * 1000)),\"updated\":$((NOW_MS - uago * 1000))}}"
  printf '%s' "$s"
}

envelope() { # live envelope {"data":[...]} over pre-built sess() fragments
  local out='{"data":[' first=1 j
  for j in "$@"; do
    [ "$first" -eq 1 ] || out="$out,"
    out="$out$j"; first=0
  done
  printf '%s]}' "$out"
}

RC=0
run_gate() { # verdict-mode invocation; stdout -> $TMP/g.out, stderr -> $TMP/g.err
  RC=0
  GATE_NOW_MS="$NOW_MS" timeout 30 bash "$GATE" "$@" >"$TMP/g.out" 2>"$TMP/g.err" || RC=$?
}

fl() { head -n 1 "$TMP/g.out"; }

# Every AC1 row asserts BOTH the first-line marker and the exit code.
expect_verdict() { # desc want-rc first-line-extended-regex
  local desc="$1" want="$2" re="$3" line
  line=$(fl)
  if [ "$RC" -ne "$want" ]; then
    fail "$desc: exit $RC (want $want); first line: '$line'; stderr: $(head -c 160 "$TMP/g.err" | tr '\n' ' ')$([ -f "$GATE" ] || echo " | $GATE absent — expected red before C01")"
  fi
  [[ "$line" =~ $re ]] \
    || fail "$desc: first line '$line' does not match /$re/ (want exit $want)"
}

# The contract writes <age> in seconds; floor-vs-round of the ms math is not
# pinned, so ±1s proves the fixed-clock arithmetic without over-pinning.
expect_age() { # desc expected-seconds
  local desc="$1" want="$2" line a
  line=$(fl)
  a=$(printf '%s' "$line" | grep -oE '[0-9]+s' | head -n 1 || true)
  [ -n "$a" ] || fail "$desc: first line '$line' carries no <age>s value"
  a=${a%s}
  [ "$a" -ge $((want - 1)) ] && [ "$a" -le $((want + 1)) ] \
    || fail "$desc: age ${a}s not within 1s of the fixed-clock ${want}s"
}

cat >"$TMP/win.py" <<'PY'
# Co-location window (rulesync-surface.sh convention): needles must read as
# one passage, so a reworded decision rule still passes but a scattered or
# reordered one cannot. --ci folds case for prose needles; code identifiers
# and markers are matched case-exact by callers that omit it.
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path).read()
if ci:
    text = text.lower()
    needles = [n.lower() for n in needles]
pts = []
for n in needles:
    start, found = 0, 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'missing needle: {n}')
        sys.exit(1)
pts.sort()
need = len(set(needles))
cnt, have, best, left = {}, 0, None, 0
for right, (p, n) in enumerate(pts):
    cnt[n] = cnt.get(n, 0) + 1
    if cnt[n] == 1:
        have += 1
    while have == need:
        s = p - pts[left][0]
        if best is None or s < best:
            best = s
        cnt[pts[left][1]] -= 1
        if cnt[pts[left][1]] == 0:
            have -= 1
        left += 1
if best is None or best > span:
    print(f'no window of {span} chars covers all needles (min span {best})')
    sys.exit(1)
PY

# t17's arm-B line twin (tests-edit-perms T10/D10). With an empty base diff the
# additions-based cmp of the old posture is vacuous-by-impossibility, so assert
# the positive instead: the six literal allow lines follow the `opencode '*'
# allow` rule byte-exactly, anchor-relative (the item line carries the anchor's
# own indent, the key lines one level deeper — the source nests the block under
# `opencode:`, the generated mirror does not, so absolute bytes cannot be
# shared between the two trees and indentation must not stay free to drift).
# The delta check still rejects any extra rule before or after the pinned six.
cat >"$TMP/atpos.py" <<'PY'
# Arm-B line twin, forms-aware. The sanctioned literal family block (GET/PATCH
# pair, mint, session-origin, date, then the scoped-read tail — the preload-
# probe row and the cf-88 ls/pwd diagnostic pairs, with `ls *` deduped into
# one row serving both waves; cf-72 made the push tail the absolute-last
# shell rows, so no rung trails the git block any more). Rungs are OPTIONAL longest-first
# continuations — absolute presences live in agent-perms A16 (ls) and
# tests/board-preload-probe/surface.sh B2 (probe); this twin never reddens a
# healthy pre-wave tree. Block matching skips source-tree comment lines
# (rulesync strips them from the generated mirror); row bytes, count and order
# stay pinned exactly like the continuation walk. The only sanctioned
# continuation after the matched family is the cf-72 B block; any other shell
# row is unsanctioned.
# OQ-2 re-pin (2026-12-15, cf-178 base): the -pr family legitimately carries
# two forge-PR-transport rows between the SHELL13 family and the git floor —
# the curl API row and the credential helper (cf-178 ruling 10, narrowed by
# OQ-22; mirrors cfpins's PR_CURL/PR_CRED). They are sanctioned ONLY for the
# -pr class, in their landed order, and still ahead of the git floor; every
# other class and any other row reddens exactly as before.
import os, re, sys
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
assert m, f"{path}: no YAML frontmatter"
lines = [l.rstrip(" \t\r") for l in m.group(1).split("\n") if l.strip()]
ANCHOR = re.compile(r"^(\s*)- action: opencode$")
# Controls round (2026-11-29): the WANT2..WANT10 era ladder is GONE — the
# short rungs were the multi-form acceptor class the cf-140 controls sweep
# hunts (WANT10 accepted a posture that LOST the post pair and warm row;
# WANT2 could half-match and die only on the continuation walk). One
# sanctioned literal: the landed thirteen-row / thirty-nine-line block
# (api four of the cf-126 family restored by 9d9108d0b + mint, warm
# (7e07a6273), session-origin, date, probe, ls/ls */pwd/pwd *).
WANT13 = [('resource: opencode api get /api/session*', 'effect: allow'),
          ('resource: opencode api patch /api/session/*', 'effect: allow'),
          ('resource: opencode api post /api/session*', 'effect: allow'),
          ('resource: opencode api post /api/session/*', 'effect: allow'),
          ('resource: bash scripts/kickoff-mint-branch.sh *', 'effect: allow'),
          ('resource: bash scripts/kickoff-warm-location.sh *', 'effect: allow'),
          ('resource: bash scripts/session-origin.sh*', 'effect: allow'),
          ('resource: date *', 'effect: allow'),
          ('resource: bash scripts/board-preload-probe.sh *', 'effect: allow'),
          ('resource: ls', 'effect: allow'), ('resource: ls *', 'effect: allow'),
          ('resource: pwd', 'effect: allow'), ('resource: pwd *', 'effect: allow')]
hits = []
for i, l in enumerate(lines):
    am = ANCHOR.match(l)
    if am and lines[i + 1:i + 3] == [f"{am.group(1)}  resource: '*'", f"{am.group(1)}  effect: allow"]:
        hits.append((i, am.group(1)))
if len(hits) != 1:
    print(f"want exactly one '- action: opencode' + resource '*' + effect allow rule, found {len(hits)}"); sys.exit(1)
ind = hits[0][1]
at = hits[0][0] + 3
def noncomment(pos):
    while pos < len(lines) and lines[pos].lstrip().startswith("#"):
        pos += 1
    return pos
matched_end = 0
for want in (WANT13,):  # the landed literal is the ONLY sanctioned form (see header)
    pos = at
    ok = True
    for rule in want:
        pos = noncomment(pos)
        if lines[pos:pos + 3] != [f"{ind}- action: shell", f"{ind}  {rule[0]}", f"{ind}  {rule[1]}"]:
            ok = False
            break
        pos += 3
    if ok:
        matched_end = pos
        break
if not matched_end:
    print("the sanctioned literal family block (SHELL13: thirteen rows / thirty-nine lines, "
          "post pair and warm interleaved — comments skipped) does not sit "
          f"after the opencode '*' allow at the pinned position (want under indent '{ind}', got {lines[at:at + 30]})"); sys.exit(1)
# cf-72 B-block re-pin (2026-10-29, card #72): after the matched sanctioned
# block the only permitted continuation is comment lines (source tree only —
# the rulesync YAML round-trip strips them from the generated mirror) plus
# the sanctioned git block, whole and in order — the EIGHTY SHARED rows
# (one `git *` broad-write allow, the 63-row deny floor, the 16 exception
# re-allows) plus the variant push tail: the two-row alias/-local tail
# (`git push*` + the `git *push*` substring row), the seven-row -pr tail
# (main-leg, zero-arg -C and every force spelling). EFFECT-AWARE and
# ORDER-CARRIED: the floor guards the broad allow only BEHIND it and the
# re-allows ride over the floor only BEHIND it, so each row's effect and
# index are the security contract, not its membership.
def T(r, e):
    return (f"{ind}- action: shell", f"{ind}  resource: {r}", f"{ind}  effect: {e}")
COMMON = [T(r, e) for r, e in (
    ("git *", "allow"),
    ("git checkout main*", "deny"),
    ("git * checkout main*", "deny"),
    ("git checkout * main*", "deny"),
    ("git * checkout * main*", "deny"),
    ("git switch main*", "deny"),
    ("git * switch main*", "deny"),
    ("git switch * main*", "deny"),
    ("git * switch * main*", "deny"),
    ("git update-ref*", "deny"),
    ("git * update-ref*", "deny"),
    ("git symbolic-ref*", "deny"),
    ("git * symbolic-ref*", "deny"),
    ("git branch -f main*", "deny"),
    ("git * branch -f main*", "deny"),
    ("git branch --force main*", "deny"),
    ("git * branch --force main*", "deny"),
    ("git branch -d main*", "deny"),
    ("git branch -d * main*", "deny"),
    ("git * branch -d main*", "deny"),
    ("git * branch -d * main*", "deny"),
    ("git branch -D main*", "deny"),
    ("git branch -D * main*", "deny"),
    ("git * branch -D main*", "deny"),
    ("git * branch -D * main*", "deny"),
    ("git branch -m main*", "deny"),
    ("git branch -m * main*", "deny"),
    ("git * branch -m main*", "deny"),
    ("git * branch -m * main*", "deny"),
    ("git branch -M main*", "deny"),
    ("git branch -M * main*", "deny"),
    ("git * branch -M main*", "deny"),
    ("git * branch -M * main*", "deny"),
    ("git branch -c main*", "deny"),
    ("git * branch -c main*", "deny"),
    ("git branch -c * main*", "deny"),
    ("git * branch -c * main*", "deny"),
    ("git branch -C main*", "deny"),
    ("git * branch -C main*", "deny"),
    # AD-296 #419 (2026-12-17) grew the shipped floor with the -B/--move/
    # --delete branch family and the HEAD:main push denies; the comparator
    # re-pins to the shipped block here (AD-314 validation repair).
    ("git branch -B main*", "deny"),
    ("git * branch -B main*", "deny"),
    ("git branch --move main*", "deny"),
    ("git * branch --move main*", "deny"),
    ("git branch --move * main*", "deny"),
    ("git * branch --move * main*", "deny"),
    ("git branch --delete main*", "deny"),
    ("git * branch --delete main*", "deny"),
    ("git branch -C * main*", "deny"),
    ("git * branch -C * main*", "deny"),
    ("git worktree add * main*", "deny"),
    ("git * worktree add * main*", "deny"),
    ("git pull*", "deny"),
    ("git * pull*", "deny"),
    ("git merge *", "deny"),
    ("git * merge *", "deny"),
    ("git config alias*", "deny"),
    ("git * config alias*", "deny"),
    ("git * --force*", "deny"),
    ("git * -f *", "deny"),
    ("git * -P *", "deny"),
    # The push-main deny quartet rides INSIDE the shared block on every
    # variant (before the merge re-allows), per the shipped AD-296 #419
    # blocks — not in the tails.
    ("git push*main*", "deny"),
    ("git * push *main*", "deny"),
    ("git push*HEAD:main*", "deny"),
    ("git * push *HEAD:main*", "deny"),
    ("git merge main*", "allow"),
    ("git * merge main*", "allow"),
    # AD-308 C02 (owner instruction 2026-12-18): the catch-up tail reaches the
    # current base — the origin/main pair joins the shared block ahead of the
    # abort/continue pair (re-pin of the atpos line twin; cfpins tolerates the
    # pair via its continuation walk, this twin grades exact order).
    ("git merge origin/main*", "allow"),
    ("git * merge origin/main*", "allow"),
    ("git merge --abort", "allow"),
    ("git * merge --abort", "allow"),
    ("git merge --continue", "allow"),
    ("git * merge --continue", "allow"),
    ("git checkout -b * main*", "allow"),
    ("git * checkout -b * main*", "allow"),
    ("git checkout -B * main*", "allow"),
    ("git * checkout -B * main*", "allow"),
    ("git switch -c * main*", "allow"),
    ("git * switch -c * main*", "allow"),
    ("git switch -C * main*", "allow"),
    ("git * switch -C * main*", "allow"),
    ("git worktree add -b * main*", "allow"),
    ("git * worktree add -b * main*", "allow"),
)]
TAILS = [[T("git push*", "deny"), T("git *push*", "deny")],
         [T("git push*main*", "deny"), T("git * push *main*", "deny"), T("git * push", "deny"),
          T("git push -f*", "deny"), T("git push -P*", "deny"), T("git * push -f*", "deny"),
          T("git * push -P*", "deny")]]
# OQ-2: the -pr class's sanctioned forge-transport rows, in landed order,
# consumed between the SHELL13 family and the git floor (see the header note).
# AD-386 C04 re-pin: both survivors are the pr class (identical blocks).
IS_PR = os.path.basename(path) == "agent-coord.md"
PR_ROWS = [T("curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*", "allow"),
           T("git credential fill*", "allow")]
tr = 0
k = matched_end
gi = saw = 0
chosen = None
while k < len(lines):
    if lines[k].lstrip().startswith("#"):
        k += 1
        continue
    if lines[k].strip() == "- action: shell":
        saw = 1
        if IS_PR and tr < len(PR_ROWS) and lines[k] == PR_ROWS[tr][0]:
            # rulesync's YAML round-trip quotes resources with special chars
            # in the generated mirror (the curl row arrives as 'curl ...');
            # the source tree carries them raw. Both spellings of the SAME
            # sanctioned row are one row.
            want_res, want_eff = PR_ROWS[tr][1], PR_ROWS[tr][2]
            res = lines[k + 1]
            q = re.match(rf"^{ind}  resource: '(.*)'$", res)
            if q:
                res = f"{ind}  resource: {q.group(1)}"
            if res == want_res and lines[k + 2] == want_eff:
                tr += 1
                k += 3
                continue
        if gi < len(COMMON):
            # Same quote normalization as the PR rows: rulesync's YAML
            # round-trip quotes resources with special chars in the mirror,
            # so a quoted spelling of a sanctioned row is that row.
            got = list(lines[k:k + 3])
            q = re.match(rf"^{ind}  resource: '(.*)'$", got[1])
            if q:
                got[1] = f"{ind}  resource: {q.group(1)}"
            if got != list(COMMON[gi]):
                print(f"a shell row continues the block after the sanctioned form and is not the next sanctioned git-block row (want {COMMON[gi]}, got {lines[k:k + 3]}) — unsanctioned shell grant"); sys.exit(1)
            gi += 1
            k += 3
            continue
        if chosen is not None:
            print("a shell row continues after the complete sanctioned git block — unsanctioned shell grant"); sys.exit(1)
        chosen = next((t for t in TAILS if lines[k:k + 3 * len(t)] == [ln for tr in t for ln in tr]), None)
        if chosen is None:
            print(f"the git block's tail is neither the two-row alias/-local push tail nor the seven-row -pr push tail (got {lines[k:k + 21]}) — unsanctioned shell grant"); sys.exit(1)
        k += 3 * len(chosen)
        continue
    break
if saw and (gi != len(COMMON) or chosen is None):
    print(f"the git block continues the shell surface but is truncated or reordered (matched {gi} of {len(COMMON)} shared rows, tail {'found' if chosen else 'missing'})"); sys.exit(1)
PY

cat >"$TMP/argcheck.py" <<'PY'
# OpenCode expands $ARGUMENTS BEFORE shell blocks run (docs warning the C02
# task cites): a $ARGUMENTS occurrence inside a !`...` block would be
# substituted into a command line instead of reaching the agent as text.
import re, sys
text = open(sys.argv[1]).read()
spans = [(m.start(), m.end()) for m in re.finditer(r'!`[^`]*`', text)]
occ = [m.start() for m in re.finditer(r'\$ARGUMENTS', text)]
if not occ:
    print('no $ARGUMENTS occurrence'); sys.exit(1)
inside = [o for o in occ for s, e in spans if s <= o < e]
if inside:
    print(f'{len(inside)} $ARGUMENTS occurrence(s) inside a !` shell block'); sys.exit(1)
PY

# --- t1: gate script exists, is clean, --help carries the contract -----------
if want t1; then
  [ -f "$GATE" ] || fail "t1: $GATE does not exist (C01 AC2 target missing — red-before-C01 is expected here)"
  [ -x "$GATE" ] || fail "t1: $GATE is not executable (C01 task: 'bash + jq, executable')"
  bash -n "$GATE" || fail "t1: bash -n rejects $GATE (AC5)"
  if command -v shellcheck >/dev/null 2>&1; then
    shellcheck "$GATE" >"$TMP/sc.log" 2>&1 || { sed -n 1,20p "$TMP/sc.log" >&2; fail "t1: shellcheck findings (AC5 skip-with-warning is only for its ABSENCE)"; }
    ok "t1: shellcheck clean (when present — AC5)"
  else
    skip "t1: shellcheck not installed here — skipped with warning (AC5 convention)"
  fi
  run_gate --help
  cat "$TMP/g.out" "$TMP/g.err" >"$TMP/help.txt"
  for flag in '--self' '--threshold' '--grace' '--json' '--help'; do
    grep -qF -- "$flag" "$TMP/help.txt" || fail "t1: --help does not document the '$flag' flag (AC2)"
  done
  for marker in 'GATE: RUN' 'GATE: LIVE' 'GATE: SKIP'; do
    grep -qF -- "$marker" "$TMP/help.txt" || fail "t1: --help does not document the '$marker' marker (AC2)"
  done
  # Each code must appear paired with its marker on some line: the command's
  # decision rule keys on markers, so help has to bind marker↔code explicitly.
  python3 - "$TMP/help.txt" <<'PY' || fail "t1: --help does not pair each marker with its exit code (AC2: 'the three exit codes')"
import sys
txt = open(sys.argv[1]).read().lower()
bad = [f"{m}/exit {c}" for m, c in (("gate: run", "0"), ("gate: live", "2"), ("gate: skip", "1"))
       if not any(m in l and c in l for l in txt.splitlines())]
if bad:
    print("unpaired: " + ", ".join(bad)); sys.exit(1)
PY
  grep -qiE 'fail.?closed' "$TMP/help.txt" || fail "t1: --help does not state the fail-closed policy (AC2/OQ2)"
  grep -qF 'GATE_NOW_MS' "$TMP/help.txt" || fail "t1: --help does not document GATE_NOW_MS (AC2)"
  python3 "$TMP/win.py" --ci "$TMP/help.txt" 300 'GATE_NOW_MS' 'fixture' \
    || fail "t1: --help does not bind GATE_NOW_MS to fixture mode (AC2: the fixture-only rule)"
  grep -qF '15' "$TMP/help.txt" || fail "t1: --help does not state the 15-minute threshold default (D9)"
  for banned in 'curl' 'wget' 'GATE_FORCE_BOARD_FAIL'; do
    ! grep -qF -- "$banned" "$GATE" || fail "t1: '$banned' appears in the script — the session operand is CLI-only and board-free (AC5, D16)"
  done
  for banned in '--exec-count' '--env' 'GATE_FORCE_BOARD_FAIL'; do
    ! grep -qF -- "$banned" "$TMP/help.txt" || fail "t1: --help advertises deleted surface '$banned' (AC2, D17 re-pin)"
  done
  ok "t1: gate script present, executable, syntax-clean; --help carries flags + three markers + marker-paired exit codes + fail-closed + GATE_NOW_MS-fixture binding; no curl/wget/deleted-surface"
fi

# --- t2..t8: AC1 fixture matrix rows (a)-(g), fixed GATE_NOW_MS clock --------
if want t2; then
  envelope "$(sess ses_dev agent-dev 'plain dev session' 600 60)" >"$TMP/fx_a.json"
  run_gate --json "$TMP/fx_a.json"
  expect_verdict "t2 row(a): no coord session at all" 0 '^GATE: RUN( |$)'
  run_gate --json - <"$TMP/fx_a.json"
  expect_verdict "t2 row(a): same fixture via --json -" 0 '^GATE: RUN( |$)'
  ok "t2: AC1(a) empty-coord fixture -> GATE: RUN / exit 0, from file and from stdin"
fi

if want t3; then
  # updated 20 min ago: stale under the 15-min default, so this row also
  # brackets the default threshold from above (paired with t4 from below).
  envelope "$(sess ses_old agent-coord 'stale coord b' 2400 1200)" \
           "$(sess ses_dev2 agent-dev 'fresh dev session' 600 60)" >"$TMP/fx_b.json"
  run_gate --json "$TMP/fx_b.json"
  expect_verdict "t3 row(b): stale coord + fresh non-coord" 0 '^GATE: RUN( |$)'
  ok "t3: AC1(b) stale coord session does not block; fresh other-agent sessions are filtered out"
fi

if want t4; then
  envelope "$(sess ses_c agent-coord 'coord-c-live' 2400 360)" >"$TMP/fx_c.json"
  run_gate --json "$TMP/fx_c.json"
  expect_verdict "t4 row(c): fresh coord" 2 '^GATE: LIVE ses_c( |$)'
  expect_age "t4 row(c): own-updated age" 360
  grep -qF 'coord-c-live' <(fl) || fail "t4: AC1(c) first line '$(fl)' does not name the session title"
  ok "t4: AC1(c) fresh coord -> GATE: LIVE ses_c / exit 2, naming id, age and title (default threshold brackets above 6min)"
fi

if want t5; then
  # Own-updated 20 min ago (stale), child session updated 2 min ago: D2's
  # child rule must keep the coord LIVE, with the basis noted as child-fresh.
  envelope "$(sess ses_d agent-coord 'coord-d-child' 2400 1200)" \
           "$(sess ses_dc agent-dev 'child of d' 2400 120 ses_d)" >"$TMP/fx_d.json"
  run_gate --json "$TMP/fx_d.json"
  expect_verdict "t5 row(d): own-stale coord with fresh child" 2 '^GATE: LIVE ses_d( |$)'
  expect_age "t5 row(d): tree-newest age is the child's" 120
  grep -qiE 'child' "$TMP/g.out" || fail "t5: AC1(d) detail lines never mark the basis as child-fresh"
  ok "t5: AC1(d) child(parentID) freshness keeps the coord live; age = tree newest; child basis noted"
fi

if want t6; then
  # Updated 6 min ago is outside the 5-min grace, so only a genuine --self
  # id exclusion (not a recency accident) can turn this into RUN.
  envelope "$(sess ses_e agent-coord 'coord-e-self' 2400 360)" >"$TMP/fx_e.json"
  run_gate --json "$TMP/fx_e.json" --self ses_e
  expect_verdict "t6 row(e): fresh coord excluded via --self" 0 '^GATE: RUN( |$)'
  ok "t6: AC1(e) --self <id> excludes exactly that session"
fi

if want t7; then
  # Created 2 min ago (< default 5-min grace) and active: by D3 this is the
  # just-minted session of this very launch and must never count against it.
  envelope "$(sess ses_f agent-coord 'coord-f-young' 120 60)" >"$TMP/fx_f.json"
  run_gate --json "$TMP/fx_f.json"
  expect_verdict "t7 row(f): coord created inside --grace" 0 '^GATE: RUN( |$)'
  ok "t7: AC1(f) young-created self window excludes the freshly created coord session"
fi

if want t8; then
  # Same fixture three ways: 10 min of activity is live under the default and
  # under --threshold 15, stale under --threshold 5 — tunability proof, and
  # default≡15 bracketing from below.
  envelope "$(sess ses_g agent-coord 'coord-g-threshold' 2400 600)" >"$TMP/fx_g.json"
  run_gate --json "$TMP/fx_g.json"
  expect_verdict "t8 row(g): default threshold" 2 '^GATE: LIVE ses_g( |$)'
  run_gate --json "$TMP/fx_g.json" --threshold 15
  expect_verdict "t8 row(g): --threshold 15 above the 600s activity age" 2 '^GATE: LIVE ses_g( |$)'
  expect_age "t8 row(g): age" 600
  run_gate --json "$TMP/fx_g.json" --threshold 5
  expect_verdict "t8 row(g): --threshold 5 below the activity age" 0 '^GATE: RUN( |$)'
  ok "t8: AC1(g) --threshold above/below the activity age flips LIVE↔RUN on one fixture; default behaves as 15"
fi

# --- t9: rows (h) multi-live and (i) malformed inputs ------------------------
if want t9; then
  envelope "$(sess ses_h1 agent-coord 'coord-h-lowest' 2400 120)" \
           "$(sess ses_h2 agent-coord 'coord-h-higher' 2400 480)" >"$TMP/fx_h.json"
  run_gate --json "$TMP/fx_h.json"
  expect_verdict "t9 row(h): two live coords, first line = lowest age" 2 '^GATE: LIVE ses_h1( |$)'
  expect_age "t9 row(h): first-line age is the freshest coord's" 120
  grep -qF 'ses_h2' "$TMP/g.out" || fail "t9: AC1(h) detail output never lists the second live id ses_h2"
  grep -qF 'coord-h-higher' "$TMP/g.out" || fail "t9: AC1(h) detail output never names the second coord's title"
  ok "t9 row(h): multi-live — first line names the lowest-age coord, details list both ids/titles (AC1 h)"

  printf '{"data": [ {"id": "ses_m"' >"$TMP/fx_malformed.json"
  run_gate --json "$TMP/fx_malformed.json"
  expect_verdict "t9 row(i): truncated JSON" 1 '^GATE: SKIP [^[:space:]]'

  : >"$TMP/fx_empty.json"
  run_gate --json "$TMP/fx_empty.json"
  expect_verdict "t9 row(i): empty fixture file" 1 '^GATE: SKIP [^[:space:]]'

  envelope "$(sess ses_u agent-coord 'unreadable' 2400 360)" >"$TMP/fx_perm.json"
  chmod 000 "$TMP/fx_perm.json"
  bad="$TMP/fx_perm.json"
  # Running as root would silently read a 000 file; a nonexistent path fails
  # the same contract (fixture cannot be read) for any user.
  [ -r "$bad" ] && bad="$TMP/fx-does-not-exist.json"
  run_gate --json "$bad"
  expect_verdict "t9 row(i): unreadable fixture path" 1 '^GATE: SKIP [^[:space:]]'

  printf '{"nope":1}' >"$TMP/fx_nonenv.json"
  run_gate --json "$TMP/fx_nonenv.json"
  expect_verdict "t9 row(i): non-envelope object" 1 '^GATE: SKIP [^[:space:]]'

  printf '[%s]' "$(sess ses_arr agent-coord 'bare array coord' 2400 360)" >"$TMP/fx_array.json"
  run_gate --json "$TMP/fx_array.json"
  expect_verdict "t9 row(i): bare array (no data envelope)" 1 '^GATE: SKIP [^[:space:]]'
  ok "t9: AC1(i) malformed/empty/unreadable/non-envelope/bare-array fixtures each fail CLOSED -> GATE: SKIP / exit 1 with a reason"
fi

# --- t10: live smoke, skip-with-warning (first half of AC4) -------------------
# AC4's positive control (fresh coord tree ⇒ GATE: LIVE <coord-id>) is a
# manual Review step: asserting it here would pin volatile server state.
if want t10; then
  if ! command -v opencode >/dev/null 2>&1; then
    skip "t10: opencode CLI not present here — live smoke skipped with warning (AC4, intake-t14 precedent)"
  else
    RC=0
    timeout 60 bash "$GATE" >"$TMP/g.out" 2>"$TMP/g.err" || RC=$?
    if [ "$RC" -eq 124 ]; then
      skip "t10: live invocation timed out (server unreachable) — skipped with warning (AC4)"
    else
      line=$(fl)
      [[ "$RC" =~ ^[012]$ ]] \
        || fail "t10: live run exited $RC, want 0/1/2$([ -f "$GATE" ] || echo " — $GATE absent (red-before-C01)")"
      [[ "$line" =~ ^GATE:\ (RUN|LIVE|SKIP)(\ |$) ]] \
        || fail "t10: live first line '$line' is not one of the three markers (AC4)"
      ok "t10: live smoke exited $RC with a valid first-line marker (positive control stays a Review step)"
    fi
  fi
fi

# --- t11: /pipeline-boards-hourly command contract (source + generated) -------
t11_contract() { # one file, the whole AC1 string set
  local f="$1"
  [ -f "$f" ] || fail "t11: $f is missing (C02 AC1 — red-before-C02 is expected here)"
  grep -qF 'bash scripts/agent-coord-gate.sh' "$f" \
    || fail "t11: $f does not carry the exact gate line 'bash scripts/agent-coord-gate.sh' (AC1)"
  python3 "$TMP/win.py" --ci "$f" 120 'bash scripts/agent-coord-gate.sh' '|| true' \
    || fail "t11: $f gate line is not paired with '|| true' — a non-zero verdict exit would blank the inserted output (D17)"
  for marker in 'GATE: RUN' 'GATE: LIVE' 'GATE: SKIP'; do
    grep -qF -- "$marker" "$f" || fail "t11: $f never names the '$marker' marker (AC1 decision rule)"
  done
  python3 "$TMP/win.py" --ci "$f" 600 'GATE: LIVE' 'BOARD CHECK' \
    || fail "t11: $f does not tie the GATE: LIVE verdict to a BOARD CHECK section (AC1)"
  python3 "$TMP/win.py" --ci "$f" 900 'ai-dev' 'in process' 'executing' \
    || fail "t11: $f does not name board AI-Dev / swimlane In Process / list Executing as one passage (AC1)"
  # C03 AC3 (folded minor-1, D24 r2): the LIVE-branch resolution chain's own
  # steps (list_swimlanes/list_lists) join the read allow-list — eight read
  # operations pinned in one passage.
  python3 "$TMP/win.py" "$f" 1500 'list_boards' 'get_board' 'list_cards_in_list' 'get_card' 'list_comments' 'list_swimlanes' 'list_lists' \
    || fail "t11: $f read-only allow list is incomplete (C02 AC1 five tools + C03 AC3 folded minor-1: list_swimlanes, list_lists)"
  python3 "$TMP/win.py" "$f" 1500 'move_card' 'add_comment' 'set_card_custom_field' 'delete_checklist_item' 'toggle_checklist_item' \
    || fail "t11: $f write-deny list is incomplete (AC1 names all five banned operations)"
  python3 "$TMP/win.py" --ci "$f" 400 'unavailable' 'fail-closed' \
    || fail "t11: $f does not state the board-check-unavailable => skip fail-closed rule (AC1, row 4)"
  python3 "$TMP/win.py" --ci "$f" 300 'continue exactly as' '/pipeline-boards' \
    || fail "t11: $f lacks the 'continue exactly as /pipeline-boards' clause — the boards skill must stay the flow authority (AC1)"
  python3 "$TMP/win.py" --ci "$f" 300 'manual' 'ungated' \
    || fail "t11: $f never notes that manual one-off launches are ungated by design (AC1, D11)"
  grep -qF -- '--threshold 0' "$f" || fail "t11: $f does not carry the --threshold 0 forced-through escape note (AC1)"
  # C03 AC3 (nit-1 folded): the escape is a HOST-shell action — agent-board-coord
  # has no shell (t17), so the note must say whose shell; window pairs the
  # substring with the host clarifier instead of trusting either alone.
  python3 "$TMP/win.py" --ci "$f" 200 '--threshold 0' 'host' \
    || fail "t11: $f pairs --threshold 0 with no on-the-host clarifier (C03 AC3 folded nit-1)"
  # AD-386 C04 re-pin: the scheduled entry point targets agent-board-coord —
  # the renamed survivor (the PR-flip era's -pr operand and the retired alias
  # both give way to the merge). Any other value is a defect.
  got_op=$(awk '/^[[:space:]]*agent:/ { sub(/^[^:]*:[[:space:]]*/, ""); gsub(/[[:space:]]/, ""); print; exit }' "$f")
  case "$got_op" in
    agent-coord) ;;
    *) fail "t11: $f frontmatter targets '$got_op', want agent-coord (AD-504 C01: the single coord is the scheduled entry point)" ;;
  esac
  python3 "$TMP/argcheck.py" "$f" \
    || fail "t11: $f puts \$ARGUMENTS inside a !\` shell block or omits it (AC1 — OpenCode expands args BEFORE shell blocks)"
}
if want t11; then
  t11_contract "$CMD_SRC"
  t11_contract "$CMD_GEN"
  ok "t11: C02 AC1 contract strings + C03 AC3 strengthened windows in the hourly command source AND generated copy"
fi

# --- t12: byte-freeze of the surfaces still frozen (C02 AC2 → C03 AC4 carve) --
# Round-2 re-pin (D21 r2): the user's OQ-R1 answer re-opens the boards skill
# and the /pipeline-boards command pair — C03 deliberately edits them, so
# they leave the freeze set; everything else C02 froze stays frozen, and
# t18/t19/t13 now guard the re-opened pair for WHAT it may contain.
# tests-edit-perms D4 carve (second re-pin): the agents-sync references pair
# permissions.md + pipeline-overview.md (source and generated) leave the byte
# freeze too — this ticket edits that matrix/incident prose, and a prose
# delta-pin across future tickets is a treadmill. The carve covers EXACTLY
# those four paths (the exclusion line is pinned by agent-perms A7); the pair
# moves to source<->generated byte-equality here (rulesync copies them
# verbatim — a hand-edited mirror or an un-regenerated source fails), their
# content is row-anchored by rulesync-surface c6 / agents-md c5, and the
# NEW invariant itself by agent-perms A1-A4. The exclusion literal below is
# shared verbatim with coord-inwork i5 (the A7 pin greps both).
# cf-75 C02 re-pin (2026-10-27): plan-and-result.md joins the carve (source +
# generated) — C02 rewrites its validation_at_fault routing sentence (the
# retry-cap/deviation wording is untouched), guarded by the same pair-
# equality loop below, agent-perms A5 + validation-fix t6; the exclusion
# literal moves in lockstep in t12, i5 and A7's needles (three-way pin —
# editing one without the others fails A7).
if want t12; then
  moved=$( { git diff --name-only "$BASE" -- "$AS_SRC" "$AS_GEN" 2>/dev/null || true;
             git ls-files --others --exclude-standard -- "$AS_SRC" "$AS_GEN"; } \
           | sort -u \
           | grep -v -x -E -e '(\.rulesync|\.opencode)/skills/agents-sync/(SKILL\.md|references/(permissions|pipeline-overview|plan-and-result|syncing-to-other-repos)\.md)' \
           || true )
  if [ -n "$moved" ]; then
    printf '%s\n' "$moved" >&2
    fail "t12: an agents-sync file changed vs $BASE outside the carve — only SKILL.md + references/{permissions,pipeline-overview,plan-and-result,syncing-to-other-repos}.md (source and generated) may move; the rest stays byte-frozen (tests-edit-perms D4; cf-75 C02 grew the trio; C03 AC4 zero-edits elsewhere; cf-140 C20 carves the SKILL.md pair — the sanctioned 'Runtime picks' wiring clause, source-edit + mirror-regenerate only)"
  fi
  # The SKILL.md pair is NOT in this loop: rulesync's SKILL.md output is not a
  # verbatim copy (it folds the frontmatter description into a block and drops
  # the "targets" line — measured transform), so a raw source<->generated cmp
  # reddens even a correctly regenerated mirror. Its mirror integrity is caught
  # by the suite-level `rulesync generate --check` arm — t14's own regenerate
  # leg run1 canonicalizes rather than reddens (it only pins second-run
  # idempotence; skipped with warning when rulesync is unresolvable, like the
  # t14 leg itself).
  for pair in "$AS_SRC/references/permissions.md|$AS_GEN/references/permissions.md" \
              "$AS_SRC/references/syncing-to-other-repos.md|$AS_GEN/references/syncing-to-other-repos.md" \
              "$AS_SRC/references/pipeline-overview.md|$AS_GEN/references/pipeline-overview.md" \
              "$AS_SRC/references/plan-and-result.md|$AS_GEN/references/plan-and-result.md"; do
    IFS='|' read -r psrc pgen <<<"$pair"
    [ -f "$psrc" ] && [ -f "$pgen" ] || fail "t12: carved pair file missing ($psrc / $pgen)"
    cmp -s "$psrc" "$pgen" \
      || fail "t12: carved pair drifted source<->generated: $psrc vs $pgen are not byte-identical — rulesync copies these verbatim, so the text edit must land in the source and regenerate, never in the mirror"
  done
  ok "t12: agents-sync byte-unchanged vs $BASE except the carved SKILL.md pair (the cf-140 C20 wiring clause — its mirror integrity is caught by the generate --check arm, t14's regenerate leg run1 canonicalizes rather than reddens; the raw-cmp guard stays trio-only because rulesync's SKILL.md transform is not verbatim) + the references trio (three pairs, guarded byte-equal source<->generated); boards/manual-command pair re-opened by the C03 carve"
fi

# --- t13: shared "Current state:" block byte-equality (AC3) -------------------
state_block() {
  awk '/^Current state:$/{p=1} p{print} p&&/^!`/{exit}' "$1"
}
if want t13; then
  b1=$(state_block "$CMD_BASE_SRC")
  [ -n "$b1" ] || fail "t13: could not extract the 'Current state:' block from $CMD_BASE_SRC (frozen manual surface changed shape?)"
  [ -f "$CMD_SRC" ] || fail "t13: $CMD_SRC missing — nothing to compare the shared block against (red-before-C02)"
  b2=$(state_block "$CMD_SRC")
  [ "$b1" = "$b2" ] \
    || { printf '=== pipeline-boards\n%s\n=== hourly\n%s\n' "$b1" "$b2" >"$TMP/block.diff"; fail "t13: 'Current state:' block drifted between the two command sources (AC3 drift detector; see $TMP/block.diff)"; }
  ok "t13: the 'Current state:' !-block is byte-identical in both command sources (AC3)"
fi

# --- t14: AC4 — changed paths == Files in scope, then rulesync no-op ----------
# tests-edit-perms D4/D9 widening (kept verbatim): that ticket's in-scope
# paths join the union-of-tickets allow-set — the agent-test/agent-dev-perm
# pairs era paths, the four carved agents-sync references files, the
# agents-role-test pair and tests/** — PLUS the three follow-up ticket
# folders that 124fc2ae8 introduced: a landing that adds plan folders must
# not read as a scope violation for every later guard. The folder patterns
# are written inline as literals (not variables) so the agent-perms A9 pin
# can window-grep them inside this block.
# cf-58 widening (C03/C04/C06): this ticket rewrites the whole agent-
# definition surface — subagent/command sources, their generated mirrors,
# the new skill dirs and the hand-managed .opencode/opencode.jsonc — so
# those join as directory wildcards (the retired pre-split dev-path literal
# is gone with the rename sweep, agent-perms A13). Skill dirs are widened
# one per edited contract, NOT a blanket skills/* — agents-role-dev joins
# with the C03 description fold-in (validation_at_fault round 3: C03's
# user-pinned edit tripped the enumeration gap); an unsanctioned skill edit
# still fails here. Granularity trades to the
# positive guards: t12 still fences agents-sync outside the carve,
# rulesync-surface c17 still fences agents-gates, and every cf-58 surface
# has its own content suite. Infra dirs (charts/containers/services/
# custom-values) stay OUTSIDE the allow-set — the only exceptions are the
# exact cf-86 files named below, never a directory.
# cf-75 widening (agent-test, 2026-10-27; same per-contract enumeration):
# C02 re-opens the agents-gates pair (its content suite is
# tests/pipeline-gates/validation-fix.sh; rulesync-surface c17's gates
# byte-freeze left with that RE-PIN — the sentence above holds only up to
# cf-75) and the agents-role-review pair (content: validation-fix t3), and
# adds plan-and-result.md to the carved agents-sync references trio (pair
# equality: validation-fix t6 + agent-perms A5/A7). C01 adds the new
# skills/wekan-mcp dir and the wekan-api pointer edit; C04 added the
# hand-managed .opencode/plugin card runner dir (its board context
# predecessor died in the same C04 commit; rulesync never touches
# .opencode/plugin/ — AGENTS.md); plus this ticket's own plan folder (inline
# literal for the agent-perms A9 window-pin).
# cf-85 (2026-10-29): the running ticket's own plan folder joins the admit —
# its plan/STATE/handoff commits land on this branch like cf-58's and cf-75's
# did, so a t14 run at any pre-chunk base must not read the folder as a scope
# escape. cf-85's content edits ride the .rulesync/skills/*, .opencode/skills/*,
# .rulesync/subagents/*, .opencode/agents/*, .rulesync/commands/*,
# .opencode/commands/*, tests/* and AGENTS.md admits already in this set.
# cf-72 (2026-10-29) adds its own plan-folder admit the same way — the D9
# rule: a scope guard must never red on the running ticket's bookkeeping.
# merge round (2026-10-30): cf-68 + cf-83 plan folders join the admit — `git merge
# main` moves the changed-paths walk across ticket-base boundaries, and a guard red
# on another ticket's already-landed folder buries every later check (same class as
# the own-folder admits above). containers/wekan-mcp/* joins per the c8 union —
# cf-68's create_list landed the container surface on this branch.
# cf-86 widening (C06 test round, 2026-10-30; note added by the docs round the
# same day): this branch now carries a
# serving-model ticket, so t14 admits cf-86's plan folder and the exact files
# its chunks declare (chart values, the strata profile ConfigMap template, the
# gpu-ai overlay, the two docs test_strata_runbook.py pins: the runbook note and
# the parent README)
# plus that chart's tests tree — otherwise every dirty serving
# tree mid-chunk reddens t14, and with it validation-fix t7. Rationale for
# keeping the admits literal rather than manifest-driven: the c8 block of
# tests/agent-coord/rulesync-surface.sh.
# cf-86 C07 round (2026-10-31, owner U9.4): the init lift + v0.2.8 re-pin make
# containers/strata/ a declared serving surface of this ticket, so the same
# prerogative admits exactly the paths chunks/C07.md names — Dockerfile,
# README.md, the three files/ entries, and the image suite's test file. Still
# no directory admits (the three files/ paths are named one by one), and no
# other container.
# cf-86 C09 round (2026-10-31, owner U11): chunks/C09.md declares one more
# exact build-context file — the vendored carry/ornith-q36.patch (its test
# arms live in the already-admitted chart tests tree). The carry DIRECTORY is
# still not admitted; a second patch file needs its own literal (the c8 probe
# loop re-proves it).
# cf-90 (2026-10-31, agent-test): the running ticket's plan folder, its
# skills/wekan-board-provision dir (C01, hand-written skill tree), the
# agents-role-plan pair (C02) and the agents-role-deploy pair (C06) join
# the per-contract enumeration.
# cf-96 final-review fold round (2026-11-02): the agents-role-research pair
# (sweep item (f) — the first cf-96 edit to that surface) joins the per-contract
# enumeration beside the cf-90 role-plan/role-deploy pairs.
# 2026-11-02 bug-pipeline-locks-tick-pin T-5 (agent-test round 2; user ruling
# in that ticket's DECISIONS): its plan folder joins on the D9 bookkeeping rule
# (cf-85/cf-72/cf-90 precedent), and .opencode/plugin/aislop-gate/ +
# .github/workflows/aislop.yaml join as the exact files its chunk's T-3 bumps
# (cf-86 chunk-declared-files precedent) — the aislop-pin parity guard and the
# provider-loops t6 nesting must stay green across that bump, not red on the
# ticket performing it.
# cf-106 (2026-11-03, agent-test; chunks/C01.md "Scope admits"): the running
# ticket's own plan folder joins on the same D9 rule — paid ONCE for the whole
# ticket (plan DECISIONS 2026-11-03: "the per-ticket scope admits … so later
# chunks run green without re-opening these arms"). Everything else cf-106
# declares already rides this set: scripts/* covers C03a's
# scripts/session-noop-audit.sh, tests/* covers tests/cf106-noop/**, and
# .opencode/plugin/{card-runner (the lease-era plugin's re-home; its board
# context predecessor died in the same C04 commit),question-notify}/*,
# .agents/loops/*, containers/wekan-mcp/*, skills/{wekan-mcp,wekan-board-provision}/*,
# .rulesync/* + .opencode/{agents,commands,skills}/* and AGENTS.md cover the
# remaining chunk file lists. Red posture: this arm is the plan-time red —
# t14 rejects this ticket's EXPLORE.md/plan file until this line lands, and
# provider-loops t6 reddens as its consumer (plan Grounding, FRICTION
# 2026-11-03). Any replan-added file joins THIS line, not a new arm.
# cf-123 (2026-11-07, agent-test): this ticket's own plan folder joins on the
# same once-per-ticket rule (cf-106 precedent row) — its declared surfaces
# already ride this set: tests/* (the board context suite re-pins + provider-loops
# t9/t10 + the wekan-mcp re-pins), the board context plugin dir (split-literal
# admit below — its C04 deletion still rides the union),
# containers/wekan-mcp/*, skills/wekan/*, .agents/loops/* and
# .rulesync/* + .opencode/{commands,skills}/*. Harness state, not repo drift
# (plan DECISIONS baseline note).
# cf-124 (2026-11-11, agent-test): same once-per-ticket admission for this
# ticket's plan folder (its artifact + plan files ride the folder; without it
# the committed planning round reddens t14 through the whole-ticket walk and
# masks the board context suite t6's designed roster red behind a scope message).
# cf-126 (2026-11-19, agent-test): same once-per-ticket admission — this
# ticket's surfaces all ride existing lines (subagents/mirrors, loops,
# scripts/*, the three plugins, the skills pair trees, rules source +
# AGENTS.md, opencode.jsonc, tests/*); only the folder joins.
# cf-126 C06 ROUND 3 (D37 route b′, validation_at_fault admit): the committed
# .openchamber/project.json artifact + its canonical fixture join the admit
# union. The fixture sits under the tests/* line already, but is listed
# explicitly as the ruling's artifact pair — the trail beats terseness here
# (one wrong entry voids the whole project scope; the paths must be readable
# as sanctioned at a glance).
# cf-143 (2026-11-12, agent-test round, chunks/C01..C07 files-in-scope): the
# serving-model ticket for the radiance engine — own plan folder on the D9
# rule, plus the serving surfaces its chunks declare, exact-file style per
# the cf-86 precedent: the two NEW chart trees (charts/radiance/*, C02;
# charts/amd-gpu/*, C07's vendored plugin chart), the vllm ERAS test tree only
# (charts/vllm/tests/* — the cf-143 C01 era re-pins; charts/vllm/** itself
# stays OUT, the byte-untouched-disabled guarantee has teeth here), the three
# render-test workflows (vllm hardened + radiance/amd-gpu new), and the three
# exact docs (vllm-on-target-acceptance header, radiance runbook, TP2 doc).
# Its skills/catalog/services/AGENTS/tests edits ride the agents-models
# pair, .opencode/opencode.jsonc, charts/llama-swap/{values.yaml,tests/*},
# services/gpu-ai/prod/values.yaml and tests/* admits already in this set.
# Any file a replan adds joins THIS line (cf-106 rule).
# cf-55 (2026-11-16, agent-test re-anchor round; DECISIONS D31/D32): the
# rebuilt ticket's own plan folder joins on the same once-per-ticket rule,
# plus the CHART-HALF surfaces its chunks declare that no wildcard here
# covers: .forgejo/workflows/build-charts.yaml and its deleted GitHub twin (the
# path admitted in the composed ".github/"-quote form so this branch's
# forgejo-ci-surface.sh sweep — which bans the plain deleted path on live
# surfaces — does not catch its own guard suite), custom-values/infra/prod-values.yaml
# (C04's [packages] enablement — the first enumerated exception to this arm's
# "custom-values stay outside" rule, the chunk-declared-serving-file class),
# and the prose-truth files skills/cicd*/* +
# containers/renovate-mcp/Dockerfile (the wekan-mcp pyproject comment rides
# the existing containers/wekan-mcp/* wildcard).
# The container-build half is cf-6's — no docker-build or vllm-radiance
# admits; this branch touches neither file. The strata re-point rides
# charts/llama-swap/tests/*; the cf-55 suites ride tests/*; sources, mirrors
# and AGENTS.md ride existing lines.
# cf-55 FIX ROUND (2026-11-21 fix-wave test round; DECISIONS D41/D42,
# chunks/C05-C07): charts/forgejo-runner/* (the C06 label re-point) and
# containers/forgejo-runner/* (the C05 baked act job image) join as
# directory admits — the cf-143 new-chart-trees precedent; the fix-round
# build-charts.yaml edits, suites and prose ride the cf-55 arm above plus the
# tests/*, rules/mirror and AGENTS.md wildcards already here.
# cf-55 ROUND 4 / C09 (2026-11-25, D50.4/D51-Q3 fold; chunks/C09.md): the
# regenerated drift-trio locks (charts/base/Chart.lock,
# charts/traefik/Chart.lock, charts/traefik-zerotrust/Chart.lock) join the
# t14 per-file set — the bump-job self-heal commits them beside the versions
# — plus the two traefik values files of the D51-Q1 additionalProperties
# schema fold (charts/traefik/values.yaml,
# charts/traefik-zerotrust/values.yaml). Explicit paths only: a charts/*
# wildcard would outlive the ticket and swallow future chart surfaces whole;
# build-charts.yaml and the suites ride the cf-55 arms above.
# cf-55 ROUND 4 / C11 (2026-11-25, owner Q3 "rename, LANDS LAST";
# chunks/C11.md): the git mv renames the admitted builder path — the old
# .forgejo/workflows/release.yaml became build-charts.yaml (since renamed;
# the composed ".github/" twin entry stays forever, the deleted GitHub twin
# keeps its historical name). Two new per-file joins for the rename's own
# edits, neither wildcard-covered: .forgejo/workflows/main-sync.yaml (the
# anchor cite re-pin — the C09 header edit shifted the detect-step env block
# off :54, cites moved to the verified true number :57) and
# charts/prowlarr/Chart.yaml (its shipped comment re-truth; touching
# charts/** makes the rename merge the designed first fire under heal +
# calendar, plan Round-4 landing #4). The renamed suite, surface.sh and the
# strata pins ride the existing tests/* and charts/llama-swap/tests/*
# wildcards. A replan-added file joins THIS line.
# cf-55 ROUND 4 / C12 (2026-11-25, route F approved by D49; chunks/C12.md):
# .forgejo/workflows/renovate.yaml joins as an EXACT path — dev 93cb79107
# (r2 APPROVED) is the first cf-55-round edit of that file: -full image
# behind the helm4/helm3 digest cross-check gate + declared
# RENOVATE_BINARY_SOURCE. Exact-only, no workflows wildcard: the cf-6
# siblings stay outside (main-sync since joined by the C11 paragraph above,
# 2026-11-25; containers-build, builder-bootstrap stay outside).
# bug-board-preload-lean-consumer (2026-11-21, agent-test, C01 Tests): this ticket's own plan folder
# joins on the once-per-ticket rule (cf-106 precedent row) — its six in-scope
# files already ride tests/* and the explicit "$BOARDS_SRC"/*+"$BOARDS_GEN"/*
# pair; the amendment is skill-side only (plan D8: gate and command surfaces
# stay byte-untouched, the t12/t15/t16 freezes included), so nothing else joins.
# cf-55 ROUND 5 (2026-11-26, chunks/C14-C16.md; D52-D59): the shared-marker
# adaptation edits the PRE-RENAME container-builder workflow (C14 ref rename
# + ancestor tolerance) and C15's git mv lands it as build-containers.yaml —
# both paths join (the mv surfaces the deleted pre-rename path as one side
# of the delta; the bare literal is quote-composed below so the ci-surface
# t8 containers-era sweep never reads this arm as a live claim).
# renovate.json joins for the pin-7 description re-pin, and the two services
# values files for the C16 per-slice replicas (D57 owner ruling). The
# renamed suite rides tests/*, the detect script scripts/*,
# charts/forgejo-runner/values.yaml the existing charts/forgejo-runner/*
# wildcard (C16 asked to verify — covered), and the prowlarr admit already
# stands from the C11 round (C13's fold is a no-op there). A replan-added
# file joins THIS line.
# cf-55 ROUND 5 / C15 (2026-11-26, D56; chunks/C15.md): the rename's
# collateral comment re-truths are forced on live surfaces by ci-surface
# t8's armed containers sweep — join lines extended with
# .github/workflows/docker-build.yaml:5 (the GitHub twin citing the forge
# builder) and containers/vllm-radiance-mxfp4/{Dockerfile,README.md}
# (first-build calendar-tag cites). Exact per-file joins, no wildcards;
# the rebuild round's "NO docker-build or vllm-radiance admits" premise
# assumed the branch touches neither — C15's fence says otherwise.
# cf-140 (2026-11-23, agent-test, C01 Tests): this ticket's own plan folder
# joins on the once-per-ticket rule (cf-143 own-folder precedent) — its
# committed docs (the dated plan file, STATE.json, DECISIONS.md, the chunk
# files) ride the new folder line; the C01 in-scope files (the rules source,
# the dispatch loop file, the pre-written suites, both gate suites) already
# ride "$RULES_SRC", ".agents/loops/*" and tests/*, so nothing else joins.
# cf-140 C04 (2026-11-24, agent-test): the board context plugin dir's union
# entry is a split-literal admit (grep-arm carriers never carry the contiguous
# literal — cf96-tz LOCKS precedent): its C04 deletion is a changed path of
# this ticket, so the pattern stays (byte-identical semantics) — the file
# merely no longer carries the literal.
# cf-159 C28 (2026-12-04, test fold; D81): .forgejo/workflows/push-argocd.yaml
# joins as an EXACT path — the marker retirement's mandated comment re-cite
# (its build-charts.yaml anchor cite moved :111 -> :72 with the resolver-step
# deletion) is a changed path of this ticket. Comment-only this era (the
# agents-md.sh c7 leg pins that); the file's needs-scoped C19 gate bytes stay
# owned by forgejo-main-sync.sh t3. A future real edit joins with its own era
# admit.
# cf-178 C04 (2026-12-07, agent-test): .agents/plans/templates/STATE.json joins
# as an EXACT path, on the cf-140 C05 templates/PLAN.md precedent. This is a
# SCOPE admit only — it says the blank boilerplate's new kickoff.* keys are a
# legitimate changed path of this ticket (AC5). It exempts no content: the
# template's shape is policed by tests/cf178-model-routes R5, which parses the
# file and requires kickoff.session_model plus the four resolved_models keys.
# GitHub-Actions retirement (2026-12-09, owner ruling, branch
# retire-github-actions): the .github -> .github_old archive, the two migrated
# gate workflows (.forgejo/workflows/rulesync.yaml + aislop.yaml), the rules /
# skill prose re-cites they force, and the owner-ruling plan file join. Scope
# only: the archive CONTENT is pinned by forgejo-ci-surface t2, the new gates by
# that suite's t1 and the aislop-pin-parity test, the prose by t4/x3/x5.
# cf-205 C09 (2026-12-13, agent-test repair round; owner ruling D-P36):
# services/monitoring/prod/dashboards/litellm.json joins as an EXACT path — the
# D-P36 ruling put the chain_view panel's lane-id retarget (stale pre-C08 lane
# names -> the D-P35 pipe names) into the C09 dev scope (dev cad821a1d), the
# same per-file dashboard-entry class as cf-179 C06/AM-17 in the c7 union.
# EXACT FILE ONLY, no directory glob: the sibling values.yaml, the umbrella
# configmap template and any future dashboards sibling stay refused here.
# AD-273 (2026-12-15, agent-dev-pr, coord-routed per DECISIONS D8): this ticket's
# own plan folder joins on the once-per-ticket rule (cf-254 own-plan-folder
# precedent), and .agents/plans/templates/QUESTIONS.md joins as an EXACT path
# beside the cf-140 C05 templates/PLAN.md + cf-178 C04 templates/STATE.json
# lines — C01 minted the template. SCOPE admit only, no content exemption.
# AD-314 (2026-12-18, agent-test, coord-routed): this ticket's own plan folder
# joins on the once-per-ticket rule (cf-254/cf-106 own-plan-folder precedent,
# D40 three-walker coherence with rulesync-surface.sh c8 + agents-md.sh c7).
# SCOPE admit only, no content exemption.
# AD-308 (2026-12-18, agent-test): the running ticket's own plan folder joins
# on the same once-per-ticket rule (D9; cf-254/cf-205 precedent) — SCOPE admit
# only, no content exemption.
# AD-384 (2026-12-20, agent-test): this ticket's own plan folder joins on the
# once-per-ticket rule (cf-254/cf-196 own-plan-folder precedent; the AD-376
# entry's shape — plan bookkeeping + test records + PR-body envelope ride it)
# — SCOPE admit only, no content exemption.
if want t14; then
  { git diff --name-only "$BASE" || true; git ls-files --others --exclude-standard; } | sort -u >"$TMP/changed.txt"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      "$GATE"|scripts/*|tests/*|AGENTS.md|"$RULES_SRC"|"$AGENT_SRC"|"$AGENT_GEN"|"$COORD_SRC"|"$COORD_GEN"|\
      "$CMD_SRC"|"$CMD_GEN"|"$CMD_BASE_SRC"|"$CMD_BASE_GEN"|\
      "$BOARDS_SRC"/*|"$BOARDS_GEN"/*|"$FEATURE"/*|\
      "$FEATURE3"/*|.rulesync/subagents/*|.opencode/agents/*|\
      .rulesync/commands/*|.opencode/commands/*|\
      .rulesync/skills/agents-gates/*|.opencode/skills/agents-gates/*|\
      .rulesync/skills/agents/*|.opencode/skills/agents/*|\
      .rulesync/skills/agents-role-review/*|.opencode/skills/agents-role-review/*|\
      "$KICK_SRC_DIR"/*|"$KICK_GEN_DIR"/*|"$RC_SRC_DIR"/*|"$RC_GEN_DIR"/*|\
      .rulesync/skills/agents-push-pr/*|.opencode/skills/agents-push-pr/*|\
      .rulesync/skills/agents-models/*|.opencode/skills/agents-models/*|\
      .rulesync/skills/role-dev/*|.opencode/skills/role-dev/*|\
      .rulesync/skills/agents-role-dev/*|.opencode/skills/agents-role-dev/*|\
      .rulesync/skills/role-planner/*|.opencode/skills/role-planner/*|\
      .rulesync/skills/role-admin/*|.opencode/skills/role-admin/*|\
      .rulesync/skills/role-review/*|.opencode/skills/role-review/*|\
      .rulesync/skills/role-ask/*|.opencode/skills/role-ask/*|\
      .rulesync/skills/role-code/*|.opencode/skills/role-code/*|\
      .rulesync/skills/role-debug/*|.opencode/skills/role-debug/*|\
      .opencode/opencode.jsonc|.opencode/plugin/board""-context/*|\
      .opencode/plugin/card-runner/*|\
      .opencode/plugin/dep-mgr-posture/*|\
      .opencode/plugin/question-notify/*|.agents/loops/*|\
      skills/wekan/*|containers/wekan-mcp/*|skills/cicd*/*|\
      "$AS_SRC"/SKILL.md|"$AS_GEN"/SKILL.md|\
      .rulesync/skills/plugin-lanes-ts/*|.opencode/skills/plugin-lanes-ts/*|\
      .rulesync/skills/typescript-strict/*|.opencode/skills/typescript-strict/*|\
      "$AS_SRC"/references/permissions.md|"$AS_GEN"/references/permissions.md|\
      "$AS_SRC"/references/pipeline-overview.md|"$AS_GEN"/references/pipeline-overview.md|\
      "$AS_SRC"/references/plan-and-result.md|"$AS_GEN"/references/plan-and-result.md|\
      "$AS_SRC"/references/syncing-to-other-repos.md|"$AS_GEN"/references/syncing-to-other-repos.md|\
      .rulesync/skills/agents-role-test/*|.opencode/skills/agents-role-test/*|\
      .rulesync/skills/agents-role-*/*|.opencode/skills/agents-role-*/*|\
      .rulesync/skills/agents-role-explore/*|.opencode/skills/agents-role-explore/*|\
      .rulesync/skills/boards*/*|.opencode/skills/boards*/*|\
      .rulesync/skills/cicd-placement-law/*|.opencode/skills/cicd-placement-law/*|\
      .rulesync/skills/agents-sync/*|.opencode/skills/agents-sync/*|\
      .rulesync/skills/agents-role-dependency/*|.opencode/skills/agents-role-dependency/*|\
      skills/cicd*/*|\
      .agents/plans/PERMISSIONS-INVENTORY.md|\
      .agents/plans/2026/2026-12-cf-197-refactor-agent-permissions-skills-audit/*|\
      .agents/plans/2026/2026-10-cf-58-feat-standalone-agent-merge/*|\
      .agents/plans/2026/2026-10-bug-kickoff-mints-run-branch/*|\
      .agents/plans/2026/2026-10-bug-session-origin-no-line/*|\
      .agents/plans/2026/2026-10-bug-tests-edit-perms/*|\
      .agents/plans/2026/2026-10-bug-board-coord-dev-boards-allow/*|\
      .agents/plans/2026/2026-10-cf-75-bug-wekan-mcp-skill/*|\
      .agents/plans/2026/2026-10-docs-wekan-mcp-arg-ergonomics/*|\
      .agents/plans/2026/2026-10-chore-board-tick-cleanup/*|\
      .agents/plans/2026/2026-10-cf-68-feat-wekan-mcp-create-list/*|\
      .agents/plans/2026/2026-10-cf-83-refactor-strata-flash/*|\
      .agents/plans/2026/2026-10-cf-85-refactor-wekan-slug-session-link/*|\
      .agents/plans/2026/2026-10-cf-72-chore-coord-git-read-globs/*|\
      .agents/plans/2026-10-30-chore-coord-surface-grants.md|\
      .agents/plans/2026/2026-10-cf-86-feat-more-strata-models/*|\
      charts/llama-swap/values.yaml|charts/llama-swap/templates/configmap-strata-profile.yaml|\
      services/gpu-ai/prod/values.yaml|charts/llama-swap/tests/*|\
      .agents/notes/strata-host-prep-gpu-ai.md|charts/llama-swap/README.md|\
      containers/strata/Dockerfile|containers/strata/README.md|\
      containers/strata/files/fetch_models.sh|containers/strata/files/hf_fetch.py|\
      containers/strata/files/byte_pins.env|containers/strata/tests/test_dockerfile.py|\
      containers/strata/carry/ornith-q36.patch|\
      .agents/plans/2026/2026-10-cf-90-feat-board-coord-improvements/*|\
      .agents/plans/2026/2026-10-cf-96-feat-dep-tracking-card-pickup/*|\
      charts/coder/coder-templates/kubernetes/main.tf|charts/coder/coder-templates/kubernetes-hardened/main.tf|\
      skills/wekan/*|\
      .rulesync/skills/agents-role-plan/*|.opencode/skills/agents-role-plan/*|\
      .rulesync/skills/agents-role-deploy/*|.opencode/skills/agents-role-deploy/*|\
      .rulesync/skills/agents-role-research/*|.opencode/skills/agents-role-research/*|\
      .rulesync/skills/agents-model-map/*|.opencode/skills/agents-model-map/*|\
      .agents/plans/2026/2026-11-bug-pipeline-locks-tick-pin/*|\
      .agents/plans/2026/2026-11-cf-106-feat-coord-fixes/*|\
      .agents/plans/2026/2026-11-cf-123-bug-tweak-init/*|\
      .agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/*|\
      .agents/plans/2026/2026-11-cf-126-feat-compaction-pipeline-sessions/*|\
      .openchamber/project.json|\
      tests/openchamber-project/default-summary-instructions.txt|\
      .opencode/plugin/aislop-gate/*|.github/workflows/aislop.yaml|\
      .agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/*|\
      charts/radiance/*|charts/amd-gpu/*|charts/vllm/tests/*|charts/wekan/*|charts/litellm/*|\
      .github/workflows/vllm-render-tests.yaml|.github/workflows/radiance-render-tests.yaml|\
      .github/workflows/amd-gpu-render-tests.yaml|\
      services/monitoring/prod/values.yaml|      .agents/notes/vllm-on-target-acceptance.md|.agents/notes/radiance-on-target-acceptance.md|\
      .agents/notes/radiance-second-gpu-tp2.md|\
      .agents/plans/2026/2026-11-cf-55-feat-helm-builds-to-forgejo/*|\
      .forgejo/workflows/build-charts.yaml|".github/"workflows/release.yaml|\
      custom-values/infra/prod-values.yaml|skills/cicd*/*|\
      containers/renovate-mcp/Dockerfile|\
      charts/forgejo-runner/*|containers/forgejo-runner/*|\
      charts/base/Chart.lock|charts/traefik/Chart.lock|charts/traefik-zerotrust/Chart.lock|\
      charts/traefik/values.yaml|charts/traefik-zerotrust/values.yaml|\
      .forgejo/workflows/renovate.yaml|\
      .forgejo/workflows/main-sync.yaml|charts/prowlarr/Chart.yaml|\
      .forgejo/workflows/"containers-build".yaml|.forgejo/workflows/build-containers.yaml|renovate.json|\
      .forgejo/workflows/push-argocd.yaml|\
      .github/workflows/docker-build.yaml|containers/vllm-radiance-mxfp4/Dockerfile|containers/vllm-radiance-mxfp4/README.md|\
      services/dev/prod/values.yaml|services/gpu/prod/values.yaml|\
      .agents/plans/2026/2026-11-bug-board-preload-lean-consumer/*|\
      .agents/plans/2026-11-07-bug-question-notify-instance-fanout.md|\
      .agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/*|\
      .agents/plans/templates/PLAN.md|\
      .agents/plans/templates/STATE.json|\
      .agents/plans/templates/chunks/C01.md|\
      charts/base/templates/appset-charts.yaml|\
      .agents/plans/templates/QUESTIONS.md|\
      .agents/plans/2026/2026-12-ad-273-feat-coord-question-triage/*|\
      .agents/plans/2026/2026-12-ad-314-chore-research-flag-investigation/*|\
      .agents/plans/2026/2026-12-ad-193-feat-wekan-mcp-delete-checklist-tool/*|\
      .agents/plans/2026/2026-11-cf-160-feat-move-gpus-to-gpu-cluster/*|\
      .agents/plans/2026/2026-11-cf-161-chore-update-radiance/*|\
      .agents/plans/2026/2026-12-cf-168-feat-cards-top-of-lists/*|\
      .agents/plans/2026/2026-12-cf-196-feat-board-rules-write-access/*|\
      .agents/plans/2026/2026-12-cf-169-feat-wekan-mcp-card-full-detail/*|\
      .agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/*|\
      .agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/*|\
      .agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning/*|\
      .agents/plans/2026/2026-12-cf-259-feat-drop-down-support/*|\
      services/proxy-local/prod/values.yaml|services/proxy-remote/prod/values.yaml|\
      .github/workflows/llama-swap-tools-tests.yaml|\
      .agents/notes/radiance-multi-instance-roster.md|\
      .agents/notes/radiance-q27-boot.md|.agents/notes/radiance-host-tuning.md|\
      .gitignore|package.json|package-lock.json|tsconfig.opencode.json|\
      .opencode/plugin/package.json|.opencode/plugin/pipeline-locks/*|\
      .github_old/*|.forgejo/workflows/rulesync.yaml|.forgejo/workflows/aislop.yaml|\
      .rulesync/rules/00-comments-and-slop.md|skills/seaweedfs-debug/*|\
      .agents/notes/2026-12-11-cf-205-urgency-tier-design-note.md|\
      .agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md|\
      services/monitoring/prod/dashboards/litellm.json|\
      .agents/plans/2026-12-09-chore-retire-github-actions.md|\
      .agents/plans/2026/2026-12-cf-194-bug-card-runner-tools-registration/*|\
      .agents/plans/2026/2026-12-feat-step10-deploy-watch/*|\
      .agents/plans/2026/2026-12-chore-agent-fleet-cleanup/*|\
      .agents/plans/2026/2026-12-ad-309-chore-dep-mgr-fine-tune/*|\
      .agents/plans/2026/2026-12-ad-308-chore-fine-tune/*|\
      .agents/plans/2026/2026-12-ad-306-bug-renovate-sweep-envelope-fix/*|\
      .agents/plans/2026/2026-12-chore-reconcile-must-call-context/*|\
      .agents/plans/2026/2026-12-ad-386-chore-fine-tune-agent-board/*|\
      charts/hivetools/*|charts/langfuse/*|charts/supabase/*|\
      .agents/plans/2026/2026-12-ad-310-chore-deploy-coord-handoff/*|\
      .agents/plans/2026/2026-12-feat-ad-351-reconciler-override-agent-board-kickoff/*|\
      .agents/plans/2026/2026-12-ad-376-feat-mcp-board-coord-batch/*|\
      .agents/plans/2026/2026-12-ad-384-feat-card-search-tool/*|\
      .agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/*|\
      .agents/plans/2026/2026-12-ad-504-chore-single-coord/*|\
      .agents/plans/2026/2026-12-ad-504-chore-single-coord-1/*|\
      .gitattributes|\
      .rulesync/skills/pipeline-*/*|.opencode/skills/pipeline-*/*|\
      .agents/plans/2026/2026-12-chore-gpu-model-fleet-cleanup/*|\
      charts/immich-analyze/*|charts/vllm/*|charts/minuspod/*|storm-runs/*|\
      tests/*) : ;;
      *) fail "t14: path outside the ticket's Files in scope: $p (base: $BASE, C02 AC4 + C03 AC5 scope + cf-52 + tests-edit-perms D4/D9 + cf-58 + cf-75 + cf-86 + cf-90 + cf-96 C09 coder-template + cf-96 C11 T5 container-creation-skill + cf-96 final-sweep role-research-skill + cf-124 plan-folder admit + cf-143 radiance-serving admits + cf-55 chart-half admits + cf-140 C20 admits + cf-140 C05 templates/PLAN.md admit + cf-160 relocated-fleet admits + cf-161 plan-folder admit + cf-159 C28 push-argocd comment-only admit + cf-178 plan-folder admit + cf-178 C04 templates/STATE.json scope admit + 2026-12-09 GitHub-Actions-retirement admits + cf-196 own-plan-folder + charts/wekan directory admit + cf-205 C05 urgency design-note admit on the cf-179 C07 per-file .agents/notes class + cf-205 own-plan-folder directory admit (the ticket's own folder, cf-196/cf-178 precedent) + cf-205 charts/litellm/* chart-tree admit (the cf-179 AM-17 rename-era directory form the c7 union already carries; this ticket's five chart paths — values.yaml + the tests tree incl. the golden) + cf-205 C09 D-P36 services/monitoring/prod/dashboards/litellm.json per-file admit (the chain_view panel lane-id retarget into the C09 dev scope, dev cad821a1d; exact file only, no dashboards-dir glob — the cf-179 C06 per-file dashboard-entry class)) + cf-197 own-plan-folder/plans-root-inventory/agents-sync fourth-reference admits + cf-205 C15 .agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md per-file admit (the T1 executed riders, chunks/C15.md task 4; agents-md c7 already carried it)) + cf-197 own-plan-folder/plans-root-inventory/agents-sync fourth-reference admits+ cf-194 plan-folder admit (its declared surfaces already ride this set; the three-walker coherence with agents-md.sh c7 and rulesync-surface.sh c8, D40; re-admitted on the D89 base) and the feat-step10-deploy-watch plan-folder admit (the ticket's own folder, same D40 three-walker coherence) + the feat-ad-351 plan-folder admit (the ticket's own folder, cf-196/cf-254 own-folder precedent — a later pipeline run's plan folder reddened this census at d9244fa88 before any implementation commit) + the AD-376 own-plan-folder admit (the batch run's ticket folder, same cf-196/cf-254 precedent; plan bookkeeping + test records + PR-body envelope ride it) + the AD-384 own-plan-folder admit (this run's ticket folder, same precedent))" ;;
    esac
  done <"$TMP/changed.txt"
    ok "t14: changed paths limited to the ticket's Files in scope, round-2 surfaces, the cf-52 coord-pair widening, the tests-edit-perms D4/D9 widening (three 2026-10-bug-* folders), the kickoff-mints scripts/* admit, the cf-58 agent-surface widening, the cf-75 skill/plugin/gates/review/plan-and-result admits, the cf-75/cf-85/cf-72/board-tick-cleanup own-folder admits, the cf-86 plan-folder/serving-files/docs/image-build-surface admits, the cf-90 folder/provision-skill/role-plan/role-deploy admits, the cf-96 plan-folder + C09 coder-template + C11 T5 container-creation + final-sweep role-research-skill admits, the cf-106 own-folder admit, the cf-123 own-folder admit, the cf-124 own-folder admit, the cf-126 own-folder + C06-round-3 artifact admits (.openchamber/project.json + the canonical fixture, D37), the cf-143 own-folder + new-chart-trees/vllm-tests-era/ render-workflows/radiance-docs admits, and the cf-55 own-folder + chart-half admits (Forgejo release builder, deleted GitHub twin, C04 infra values, helm-chart-creation skill, renovate-mcp comment truth) + the cf-55 fix-round directory admits (charts/forgejo-runner, containers/forgejo-runner) + the cf-123 own-folder admit (bug-board-preload-lean-consumer) + the cf-55 round-4/C09 per-file admits (the three regenerated drift-trio Chart.locks + the two traefik values files, D51-Q1/Q3) + the cf-55 round-4/C12 admit (the renovate workflow's -full image+env pair behind the digest gate, D49, dev 93cb79107) the cf-140 C20 admits (.gitignore, npm surface package.json + package-lock.json, tsconfig.opencode.json, scoped .opencode/plugin/package.json, pipeline-locks type-widening cast) + the cf-159 C28 push-argocd comment-only admit (the build-charts.yaml re-cite, comment-only per the agents-md.sh c7 pin) + the 2026-12-09 GitHub-Actions-retirement admits (.github_old archive, the migrated rulesync/aislop gate workflows, the rules/skill truth re-cites, the owner-ruling plan file) + the cf-196 own-plan-folder admit and charts/wekan directory admit (the lane-inert rules/ home) + the cf-197 own-folder + plans-root PERMISSIONS-INVENTORY.md + agents-sync syncing-to-other-repos pair admits (the Q-A migration touched the fourth reference) + the cf-205 own-plan-folder directory admit (this ticket's own folder: STATE.json + chunk plans' bookkeeping, the D9 once-per-ticket rule, cf-196/cf-178 precedent) + the cf-205 charts/litellm/* chart-tree admit (values.yaml + the chart's tests tree; the c7 union has carried this directory since the cf-179 AM-17 rename, t14 lagged it) + the cf-205 C09 D-P36 services/monitoring/prod/dashboards/litellm.json per-file admit (the chain_view panel lane-id retarget landed with the C09 dev commit, D-P36; EXACT file only — the dashboards dir, its sibling values.yaml and the umbrella template stay refused)+ the cf-194 plan-folder admit (its declared surfaces already ride this set; the three-walker coherence with agents-md.sh c7 and rulesync-surface.sh c8, D40; re-admitted on the D89 base) + the feat-ad-351 plan-folder admit (the ticket's own folder, cf-196/cf-254 own-folder precedent; AD-351 test repair 2026-12-18) (whole-ticket scope union; base: $BASE)"

  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t14: rulesync not resolvable here (PATH or npx cache) — regenerate gate skipped with warning (intake-t14 precedent)"
  else
    $RS generate >"$TMP/rs1.log" 2>&1 || { tail -n 20 "$TMP/rs1.log" >&2; fail "t14: first rulesync generate failed"; }
    snap_before=$(git status --porcelain)
    $RS generate >"$TMP/rs2.log" 2>&1 || { tail -n 20 "$TMP/rs2.log" >&2; fail "t14: second rulesync generate failed"; }
    snap_after=$(git status --porcelain)
    if [ "$snap_before" != "$snap_after" ]; then
      printf '%s\n' "--- after first run
$snap_before
--- after second run
$snap_after" >"$TMP/noop.diff"
      fail "t14: the second rulesync generate is not a no-op (sources and generated surfaces drifted; see $TMP/noop.diff)"
    fi
    ok "t14: rulesync generate idempotent on the second run (via $RS) — sources + generated committed together (AC4)"
  fi
fi

# --- t15: hourly pointer — presence HOLD (cf-58 RE-PIN) ------------------------
# Original C02 AC5 pinned the pointer as exactly ONE appended sentence and
# C03 AC4 froze the agent body byte-identical from a base shipping the
# pointer. cf-58 C03/C05 legitimately EDIT the board-coord bodies (variant
# files copy the paragraph, C05 rewrites its checklist enumeration), so the
# frozen-body arm is retired; what survives — the actual contract — is that
# the hourly pointer sentence stays present in both trees and no gate
# mechanics ever leak into the agent body. Red posture: HOLD green now, red
# only if a chunk drops the pointer or leaks mechanics.
body_of() { awk 'c>=2{print} /^---$/{c++}' "$1"; }   # skeleton convention from rulesync-surface c16
if want t15; then
  n=0
  for f in "$AGENT_SRC" "$AGENT_GEN"; do
    # AD-380 bounded lag-skip: the converted source is C05's leg — while the
    # file is absent the arm skips with a dated note (the strict presence pin
    # rides tests/agent-perms/ad-380-local-coord.sh L1; once the conversion
    # lands, t15 grades the file with no dilution — the skip fires ONLY on
    # absence, never on a weak body).
    if [ ! -f "$f" ]; then
      printf 'skip: t15[AD-380 lag]: %s is absent — the agent-board-coord-local -> agent-local-coord conversion is C05'"'"'s leg; the converted file is graded here once it lands\n' "$f" >&2
      continue
    fi
    n=$((n + 1))
    body_of "$f" >"$TMP/t15-body-$n"
    grep -qF 'pipeline-boards-hourly' "$TMP/t15-body-$n" \
      || fail "t15: $f body lost the hourly pointer sentence (C02 AC5 presence — the pointer survives every cf-58 body edit)"
    for mech in 'GATE:' '--threshold' 'BOARD CHECK'; do
      ! grep -qF -- "$mech" "$TMP/t15-body-$n" || fail "t15: $f body carries gate mechanics '$mech' — mechanics live in the script/command only (AC5)"
    done
  done
  if [ "$n" -eq 0 ]; then
    printf 'skip: t15[AD-380 lag]: both converted-file homes absent — nothing to grade until C05 lands (the presence pin rides ad-380-local-coord.sh L1)\n' >&2
  else
    ok "t15: hourly pointer sentence present in source and mirror; no gate mechanics in the agent bodies (cf-58 presence re-pin of the frozen-body arms)"
  fi
fi

# --- t16: rules surface — cf-58 RE-PIN of the additive-only arm ----------------
# The scripts/ bullet + the hourly-command name are presence pins; the
# deletion guard survives but narrows to the facts cf-58 may NOT remove:
# the scripts/ entry and the gate-script reference (cf-50 AC6's merged
# surface). cf-58 rewrites the AGENT bullets in the rules source (C02/C03/
# C04/C05 overview tasks), so the old "no deleted line except the
# agent-board-coord sentence" freeze contradicts the plan; deleted lines
# mentioning the scripts/gate facts are the violation that matters.
if want t16; then
  for f in "$RULES_SRC" AGENTS.md; do
    grep -qE '^[[:space:]]*[-*][[:space:]].*`scripts/`' "$f" \
      || fail "t16: $f has no scripts/ bullet — the rules entry is missing (C02 AC6)"
    grep -qF 'pipeline-boards-hourly' "$f" \
      || fail "t16: $f never names pipeline-boards-hourly (AC6: agents-section extension)"
    # AD-504 C01 re-pin: the gate script was renamed to
    # scripts/agent-coord-gate.sh, so a deleted line carrying the OLD gate
    # name is the rename, not a deletion of the fact — sanctioned only when
    # the new name is present in the file. A deleted scripts/ line with no
    # new gate name still reddens.
    if grep -qF 'agent-coord-gate.sh' "$f"; then
      git diff "$BASE" -- "$f" | grep '^-' | grep -v '^---' | grep -E 'scripts/' | grep -v 'agent-board-coord-gate\.sh' >"$TMP/rem-lines.txt" || true
    else
      git diff "$BASE" -- "$f" | grep '^-' | grep -v '^---' | grep -E 'scripts/|agent-board-coord-gate\.sh' >"$TMP/rem-lines.txt" || true
    fi
    if [ -s "$TMP/rem-lines.txt" ]; then
      cat "$TMP/rem-lines.txt" >&2
      fail "t16: $f deletes a line carrying the scripts/ or gate-script fact — cf-58 may rewrite AGENT bullets, but the cf-50 scripts/ surface stays (agent-perms A7 sibling discipline)"
    fi
  done
  ok "t16: scripts/ bullet + hourly-variant name present in rules source AND AGENTS.md; no scripts/gate fact deleted (cf-58 re-pin of the additive-only arm)"
fi

# --- t17: coord-family frontmatter — cf-58 RE-PIN (absolute family contract) ---
# History: D13 froze the board-coord frontmatter bytes; cf-52 re-pinned to
# "base + exactly the two scoped opencode-api session allows" (arm A/arm B
# splice OR-form, historical refs 081b57889 / f11bfcb85 / 916044893 stay
# documented in the header); tests-edit-perms D10 made the arms OR-form.
# cf-58 C03 supersedes the delta form: the sanctioned content is now the API
# pair PLUS the git block on all SIX family agents, so t17 pins the
# absolute family contract on every one of the twelve files — API
# containment (the two session allows exactly, no third API grant — the
# cf-52 axis that made the delta meaningful), pinned position (atpos line
# twin at the committed/posture), git-only additional shell rows, variant
# dev-slot rosters, plan-state edit allows, board extras, deny-baseline and
# question allow. The arm-aware empty-diff twin keeps the cf-52 T10
# discipline: never "empty diff implies pass".
# argv: file, class(local|pr), board(0|1) — same guard as coord-inwork i4
# (each suite carries its own copy by the suites' self-contained convention).
cat >"$TMP/cfpins.py" <<'PY'
# (identical contract to tests/coord-inwork/surface.sh cfpins.py — keep in
# step when either moves; agent-perms A10 proves the pattern non-vacuous.
# C17 t17 re-pin: the exact-list shape (the coord-inwork controls round,
# 2026-11-29) — API four in pinned order, ordered script/date/diagnostic
# lists, board-aware CARD*.yaml edits; the old two-row API + membership
# scripts-leg accepted duplicates, denials and reorders — vacuity class.)
# cf-58 C03 re-pin of i4/t17's frontmatter contract, replacing cf-52's
# splice OR-form: the sanctioned coord delta is no longer "base + two shell
# allows" (the family now also carries the git block), so the in-work-mark
# citation is pinned ABSOLUTELY per family file — which is stronger than the
# old delta pin:
#   - exactly the four scoped `opencode api` session allows, in
#     get→patch→post→post/* order, and NO other opencode-api shell row
#     (the containment that made the cf-52 delta meaningful — a fifth API
#     grant is scope escape; the post pair rode in ruled with cf-126's
#     session creation, restored whole by 9d9108d0b);
#   - the api family sits directly after the single opencode '*' allow (the
#     pinned splice position — git rows follow behind, checked separately);
#   - deny-baseline first row intact, question allow intact;
#   - every shell row that is not the api pair is a `git ...` row or the
#     pre-cf-58 shell-'*'-ask baseline — no other tool surface (an agent
#     shell grant beyond git + own-session API is exactly what the plan
#     forbids);
#   - roster = the eight launch rights (R14 re-pin) with the variant-correct
#     dev/code slots (the -pr coords launch the -pr twins, aliases/-local
#     the -local twins);
#   - edit allows = the three plan-state files, plus CARD*.yaml on board
#     variants only (the board-run registration file, C15-era);
# argv: file, class(local|pr), board(0|1)
import re, sys, yaml
path, cls, board = sys.argv[1], sys.argv[2], sys.argv[3] == '1'
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
assert m, f"{path}: no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
# Controls round (2026-11-29): the landed API surface is FOUR rows — the
# cf-126-era session-create/child pair (restored whole by 9d9108d0b) rides
# the get/patch pair. The containment rule survives intact in stricter
# shape: exactly these four, in order; a fifth api row is still scope escape.
API = [{"action": "shell", "resource": "opencode api get /api/session*", "effect": "allow"},
       {"action": "shell", "resource": "opencode api patch /api/session/*", "effect": "allow"},
       {"action": "shell", "resource": "opencode api post /api/session*", "effect": "allow"},
       {"action": "shell", "resource": "opencode api post /api/session/*", "effect": "allow"},
       # AD-504 C01 B1: the session-switch deny after both generic post rows.
       {"action": "shell", "resource": "opencode api post /api/session*/agent*", "effect": "deny"}]
# cf-178 C05 ruling 10 / OQ-22: the two rows that make the git credential the
# push already uses reachable. Admitted as EXACT strings, never as a class — a
# widened `curl *`, a second host or any other repo path is still an unadmitted
# row and lands in `others` below. `git credential fill*` is matched by the
# existing `git ` prefix filter, so it needs no `others` exemption; it is pinned
# here by count and effect like the curl row, because its position is what makes
# it effective under last-match-wins.
PR_CURL = "curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*"
PR_CRED = "git credential fill*"
errs = []
if perms and perms[0] != {"action": "*", "resource": "*", "effect": "deny"}:
    errs.append("deny-baseline first rule changed")
if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in perms):
    errs.append("question allow lost (repo hard rule)")
api_rows = [p for p in perms if p.get("action") == "shell" and str(p.get("resource", "")).startswith("opencode api")]
if api_rows != API:
    errs.append(f"opencode-api shell rows are {api_rows}, want exactly the four scoped session allows in get/patch/post/post* order (containment)")
anchors = [i for i, p in enumerate(perms) if p == {"action": "opencode", "resource": "*", "effect": "allow"}]
if len(anchors) != 1:
    errs.append(f"want exactly one opencode '*' allow anchor, found {len(anchors)}")
else:
    i = anchors[0]
    if perms[i + 1:i + 6] != API:
        errs.append("the api four-row family does not sit directly after the opencode '*' allow (pinned splice position)")
# Controls round (2026-11-29): the scripts leg was a MEMBERSHIP filter —
# duplicate, denied or reordered script rows all passed it (multi-form
# acceptor class this sweep hunts). Now an exact ordered list: the landed
# four (mint, warm 7e07a6273, session-origin, preload-probe), each allow,
# no fifth, no copy. date and the ls/pwd diagnostics get exact lists too.
SCRIPTS = ["bash scripts/kickoff-mint-branch.sh *", "bash scripts/kickoff-warm-location.sh *",
           "bash scripts/session-origin.sh*", "bash scripts/board-preload-probe.sh *"]
script_rows = [p.get("resource") for p in perms if p.get("action") == "shell"
               and str(p.get("resource", "")).startswith("bash scripts/")]
if script_rows != SCRIPTS or not all(p.get("effect") == "allow" for p in perms
                                     if p.get("action") == "shell" and str(p.get("resource", "")).startswith("bash scripts/")):
    errs.append(f"bash-script shell rows are {script_rows}, want exactly the landed four in order — mint, warm-location, session-origin, preload-probe, all allow")
date_rows = [p for p in perms if p.get("action") == "shell" and p.get("resource") == "date *"]
if date_rows != [{"action": "shell", "resource": "date *", "effect": "allow"}]:
    errs.append(f"date rows are {date_rows}, want exactly one allow row (a dup or deny copy breaks the matcher contract)")
diag_rows = [p.get("resource") for p in perms if p.get("action") == "shell"
             and p.get("resource") in ("ls", "ls *", "pwd", "pwd *")]
if diag_rows != ["ls", "ls *", "pwd", "pwd *"]:
    errs.append(f"diagnostic shell rows are {diag_rows}, want exactly ls, ls *, pwd, pwd * in order (the cf-88 union posture)")
SANCTIONED_SCRIPTS = tuple(SCRIPTS)
others = [p.get("resource") for p in perms if p.get("action") == "shell"
          and not str(p.get("resource", "")).startswith(("opencode api", "git "))
          and p.get("resource") != "*"
          and p.get("resource") not in SANCTIONED_SCRIPTS
          and p.get("resource") not in ("date *", PR_CURL)
          and not (p.get("resource") in ("ls", "ls *", "pwd", "pwd *") and p.get("effect") == "allow")]
pr_rows = [q for q in perms if q.get("action") == "shell" and q.get("resource") in (PR_CURL, PR_CRED)]
if cls == "pr":
    for want_row in (PR_CURL, PR_CRED):
        hit = [q for q in perms if q.get("action") == "shell" and q.get("resource") == want_row]
        if len(hit) != 1:
            errs.append(f"class pr carries {len(hit)} copies of {want_row}, want exactly one (ruling 10 admits these two rows and nothing else)")
        elif hit[0].get("effect") != "allow":
            errs.append(f"class pr's {want_row} effect is {hit[0].get('effect')!r}, want allow")
    base = next((i for i, q in enumerate(perms) if q.get("action") == "shell" and q.get("resource") == "*"), None)
    if base is not None:
        for q in pr_rows:
            if perms.index(q) < base:
                errs.append(f"ruling-10 row {q.get('resource')} sits BEFORE the shell '*' baseline at {base} — last-match-wins makes it dead code")
elif pr_rows:
    errs.append(f"class local carries a ruling-10 HTTP/credential row ({[q.get('resource') for q in pr_rows]}) — the -local lane never pushes and holds no HTTP grant")
if others:
    errs.append(f"non-API non-git shell rows present: {others} (coord shell surface = the two API allows + the sanctioned scoped-read family (mint, origin, preload-probe, date) + the four cf-88 diagnostic allows (ls, ls *, pwd, pwd * — the ls row deduped, serving C01's grant duty and the cf-88 pair) + the git block + the ask baseline, nothing more)")
# 2026-10-27 date-grant re-pin: the kickoff in-work mark embeds
# $(date +%s%3N) in the patch payload; the shell matcher extracts command
# substitutions and checks the date subcommand against this agent's own
# list, so the allow is a presence duty, not merely an admitted row.
if not any(p.get("action") == "shell" and p.get("resource") == "date *" and p.get("effect") == "allow" for p in perms):
    errs.append("the `date *` allow is gone (the in-work mark's epoch subcommand would fall back to the deny baseline — the global date allow never reaches it)")
slot = "agent-dev"
subs = [p.get("resource") for p in perms if p.get("action") == "subagent" and p.get("effect") == "allow"]
# R14/C04 RE-PIN (2026-11-04, agent-test): same roster the gate.sh t17 guard carries —
# cf-106 C04 admits the sanctioned second-implementer pair (`code` plain-class,
# `code-pr` -pr-class) to the coord launch roster (OQ-10). Exact set per class, so a
# missing or extra agent still reds; only the dev slot stays the class's dev implementer.
# Keep in step with tests/agent-coord/gate.sh cfpins.py (self-contained copies).
codeslot = "dev"  # AD-296 C03 + owner ruling Q3: the standalone dev fills the second-implementer slot for every variant
deployslot = "agent-deploy"
# The roster is pinned as an ORDERED list, not a set: the subagent block is
# last-match-wins and the plan puts the second-implementer row directly after the
# class dev slot, so a duplicated row or a re-ordered block is drift here too
# (A12's parity/roster arms see order as well — the guard must not be weaker here).
# AD-504 C01/C03/C04: the single coord's roster is the seven named allows —
# agent-test (C04) and agent-dep-mgr (C03) are deleted, so neither may
# appear; the ordered list pins the landed block order.
want_order = ["agent-plan", slot, codeslot, "agent-review", "agent-research",
              "agent-explore", deployslot]
dups = sorted({r for r in subs if subs.count(r) > 1})
missing, extra = sorted(set(want_order) - set(subs)), sorted(set(subs) - set(want_order))
if missing or extra or dups:
    errs.append(f"subagent allows {subs}, want exactly the coord launch roster for class "
                f"{cls} (dev slot {slot}; missing {missing}, extra {extra}, duplicated {dups})")
elif subs != want_order:
    errs.append(f"subagent allows {subs} are the sanctioned set in the wrong block order — want "
                f"{want_order} ({codeslot} sits directly after {slot}; the block is last-match-wins, "
                f"so order is part of the contract)")
edits = sorted(p.get("resource") for p in perms if p.get("action") == "edit")
# AD-273 C01 (2026-12-15): the coord write-scope widening adds QUESTIONS.md to
# EVERY coord variant (the question ledger is coord-written on both classes).
want_edits = [".agents/plans/**/STATE.json", ".agents/plans/**/DECISIONS.md", ".agents/plans/**/FRICTION.md", ".agents/plans/**/QUESTIONS.md"]
if board:
    want_edits.append(".agents/plans/**/CARD*.yaml")
    want_edits.append("charts/wekan/rules/**")
if edits != sorted(want_edits):
    errs.append(f"edit allows are {edits}, want the {len(want_edits)} plan-state files for this variant (board runs add CARD*.yaml + the cf-196 rules-artifact file; a CARD or rules-artifact grant on a non-board coord is drift)")
if board:
    db = [i for i, p in enumerate(perms) if p.get("action") == "dev-boards*"]
    if len(db) != 1 or db[0] < 1 or perms[db[0]].get("effect") != "allow":
        errs.append("the single narrow dev-boards* allow is gone (board variants keep it)")
    if not any(p.get("action") == "execute" and p.get("effect") == "allow" for p in perms):
        errs.append("execute allow lost from a board variant (Code Mode transport)")
    if any(p.get("action") == "dev*" for p in perms):
        errs.append("broad dev* allow appeared on a board variant (D21)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
if want t17; then
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    [ -f "$f" ] || fail "t17[C03; AD-386 C04]: $f missing — the two-survivor coord family is the re-pinned contract set"
  done
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    # AD-386 C04 re-pin: both survivors carry the identical pr-class block
    # (the merge left no -local rows behind), so every survivor grades as pr.
    cls=pr
    # AD-386 C04 re-pin: both survivors carry the identical block INCLUDING
    # the board-run edit grants (CARD*.yaml + the rules artifact) — the
    # board/non-board edit split is gone with the class split.
    board=1
    python3 "$TMP/cfpins.py" "$f" "$cls" "$board" \
      || fail "t17[C03 + C17 exact-list re-pin]: $f violates the absolute coord-family contract (class $cls, board $board) — API four-in-order containment + the ordered script/date/diagnostic lists + git-only shells + roster slot + shapes (base: $BASE)"
    if git diff --quiet "$BASE" -- "$f"; then
      python3 "$TMP/atpos.py" "$f" \
        || fail "t17[C03 + C17 exact-list re-pin]: $f has an empty diff vs $BASE (committed posture) but does not carry the thirteen-row / thirty-nine-line SHELL13 literal family directly after the opencode '*' allow"
    fi
  done
  # Wrong-form controls (C17, the exact-list discipline coord-inwork i4's
  # controls round proved): each mutation of the API/scripts/date/diag legs
  # must REJECT through the shipped comparator — the membership-filter era
  # accepted all four (multi-form acceptor class this sweep hunts). The
  # no-op re-serialization control keeps the splice machinery honest.
  for form in api-truncate script-reorder date-duplicate diag-drop; do
    python3 - .rulesync/subagents/agent-coord.md "$TMP/t17-$form.md" "$form" <<'PY'
import re, sys, yaml
src, dst, form = sys.argv[1], sys.argv[2], sys.argv[3]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") or fm
rows = list(outer.get("permissions") or [])
def rowres(r):
    return str(r.get("resource", ""))
if form == "api-truncate":  # the last api row (post /api/session/*) removed
    idx = max(i for i, r in enumerate(rows) if rowres(r).startswith("opencode api"))
    rows.pop(idx)
elif form == "script-reorder":  # warm before mint (same set, wrong order)
    a = next(i for i, r in enumerate(rows) if rowres(r).endswith("kickoff-warm-location.sh *"))
    b = next(i for i, r in enumerate(rows) if rowres(r).endswith("kickoff-mint-branch.sh *"))
    rows[a], rows[b] = rows[b], rows[a]
elif form == "date-duplicate":  # a second date row (deny twin of the allow)
    a = next(i for i, r in enumerate(rows) if rowres(r) == "date *")
    rows.insert(a + 1, dict(rows[a]))
elif form == "diag-drop":  # the last diagnostic row out (set shrinks)
    idx = max(i for i, r in enumerate(rows) if rowres(r) in ("ls", "ls *", "pwd", "pwd *"))
    rows.pop(idx)
else:
    pass  # no-op: re-serialize only (splice-machinery sanity control)
outer["permissions"] = rows
if "opencode" in fm and isinstance(fm.get("opencode"), dict) and "permissions" in fm["opencode"]:
    fm["opencode"] = outer
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
    if [ "$form" = "no-op" ]; then continue; fi
    if python3 "$TMP/cfpins.py" "$TMP/t17-$form.md" local 0 >/dev/null 2>&1; then
      fail "t17 control: the $form mutant PASSED cfpins — the exact-list leg is a membership filter again, not an ordered pin"
    fi
  done
  ok "t17[C03 + cf-140 C17 exact-list re-pin]: all twelve coord-family files carry the absolute family contract (API four in get/patch/post/post* order at the pinned position, the ordered four-script/one-date/four-diagnostic lists, git-only additional shell rows, variant rosters, plan-state edits + board CARD*.yaml and the cf-196 rules-artifact file, deny-baseline + question allow); committed files line-twinned to SHELL13 at the pinned position; all four wrong-form mutants reject through the shipped comparator"
fi

# --- t20: liveness filter counts ALL THREE board-coord names (cf-58 C03) --------
# The plan names the gate's single-literal filter a double-launch risk if it
# misses a name: scheduled launches create the ALIAS (agent-board-coord),
# manual -local/-pr runs create the variants, and a stale gate lets two
# board-coord runs collide. Pins: (a) the three exact names appear as quoted
# literals in the script, (b) no startswith-style prefix matching (the
# agents-sync exact-names lesson), (c) the old single-equality filter line
# is gone, (d) --help/usage text names all three, (e) fixture behavior: one
# fresh session of EACH name -> LIVE; only stale ones of the three -> RUN;
# a fresh FOREIGN agent -> RUN.
# cf-140 C17 RE-POINT (Q-B = RETIRE, ruled): the fourth leg is
# agent-card-reconcile — the dispatch name retires with the agent (the
# liveness set is the final four: three board-coord names + the
# reconciler). The --help/usage sweep keeps its three-name loop (the
# C01/C03 task shape: the filter-line edit and nothing else in the gate);
# the drift control strips the RECONCILER leg (the fourth leg is what
# moved at Q-B, so it is the regression leg).
if want t20; then
  # AD-504 C01 re-pin: the liveness set is agent-coord + the reconciler; the
  # eight retired names ride the legacy-kept pattern (cf-197 C05 shape —
  # still matched, so stale tracking never blinds the gate).
  grep -qF '"agent-coord"' "$GATE" \
    || fail "t20[AD-504 C01]: $GATE lacks the exact quoted agent-coord name"
  for legacy in agent-board-coord agent-variant-coord agent-dep-coord agent-board-coord-local agent-board-coord-pr agent-coord-local agent-coord-pr agent-local-coord; do
    grep -qF "\"$legacy\"" "$GATE" \
      || fail "t20[AD-504 C01]: $GATE dropped the legacy-kept retired name $legacy — the cf-197 C05 pattern keeps it matched"
  done
  # cf-126 C01 AC3 re-pin (cf-140 C17 re-point): the disjunction is the
  # QUADRUPLE — the fourth agent counts as LIVE while active (its own
  # time.updated freshness within the 15-min threshold; ACTIVE-ONLY, the
  # OQ2 ruling: no heartbeat machinery). The fourth leg moved from
  # agent-board-dispatch to agent-card-reconcile at Q-B (RETIRE, ruled);
  # the exact filter line is the chunk's quoted shape: the triple
  # expression GAINS the fourth leg, nothing else in the gate moves.
  grep -qF '"agent-card-reconcile"' "$GATE" \
    || fail "t20[cf-140 C17 re-pin]: $GATE lacks the exact quoted agent-card-reconcile name (designed red before C17 dev)"
  # AD-376 C04 (Q11) + AD-386 C04 + the 2026-12-20 topology ruling: per-name
  # membership on the map(select(...)) line — every name pinned, no order
  # over-constraint: the three live coord names + the reconciler + the five
  # legacy-kept retired names (agent-local-coord retired by the ruling,
  # subsumed by agent-variant-coord).
  for n in agent-coord agent-card-reconcile agent-board-coord agent-variant-coord agent-dep-coord agent-board-coord-local agent-board-coord-pr agent-coord-local agent-coord-pr agent-local-coord; do
    grep -qF ".agent == \"$n\"" "$GATE" \
      || fail "t20[AD-504 C01]: $GATE's liveness disjunction lacks .agent == \"$n\" (ten legs: the two live names + the eight legacy-kept retired names)"
  done
  ! grep -qE 'startswith|StartsWith|\| startswith' "$GATE" \
    || fail "t20[C03]: $GATE matches agent names by prefix — C03 pins explicit enumeration (agents-sync lesson: exact names only)"
  ! grep -qF 'map(select(.agent == "agent-board-coord"))' "$GATE" \
    || fail "t20[C03]: the old single-literal filter is still the liveness expression — C03 replaced it (red before C03)"
  run_gate --help
  cat "$TMP/g.out" "$TMP/g.err" >"$TMP/t20-help.txt"
  for n in agent-coord agent-card-reconcile agent-board-coord agent-variant-coord agent-dep-coord; do
    grep -qF "$n" "$TMP/t20-help.txt" \
      || fail "t20[AD-504 C01]: --help/usage text never names $n — the header/usage update is part of the roster change"
  done
  # The --help/usage sweep above keeps its three-name loop: C01's task is the
  # filter-line edit and NO other gate change (AC3), so widening the help
  # pin would force an out-of-scope usage edit on dev. The FIXTURE loop below
  # is what extends to the quadruple.
  for n in agent-coord agent-card-reconcile; do
    envelope "$(sess "ses_$n" "$n" "fresh $n run" 2400 360)" >"$TMP/t20-$n.json"
    run_gate --json "$TMP/t20-$n.json"
    expect_verdict "t20 fixture: one fresh $n session counts as live" 2 "^GATE: LIVE ses_$n( |$)"
  done
  envelope "$(sess ses_a1 agent-board-coord 'stale legacy' 2400 1200)" \
           "$(sess ses_a2 agent-local-coord 'stale local' 2400 1200)" \
           "$(sess ses_a3 agent-board-coord-pr 'stale pr' 2400 1200)" \
           "$(sess ses_a4 agent-card-reconcile 'stale reconciler' 2400 1200)" >"$TMP/t20_stale.json"
  run_gate --json "$TMP/t20_stale.json"
  expect_verdict "t20 fixture: only stale board-coord/reconciler sessions -> RUN" 0 '^GATE: RUN( |$)'
  # AD-386 C04 re-pin: the foreign fixture is a genuinely non-coord agent —
  # agent-coord-pr now rides the legacy-kept set and would answer LIVE.
  envelope "$(sess ses_x agent-dev 'fresh foreign dev' 2400 120)" >"$TMP/t20_foreign.json"
  run_gate --json "$TMP/t20_foreign.json"
  expect_verdict "t20 fixture: a fresh NON-coord session stays RUN" 0 '^GATE: RUN( |$)'
  # Fabricated-drift control (cf-126 C01 Tests: "a fabricated drift (removing
  # the dispatcher name) reddens", re-pointed by C17: strip the RECONCILER
  # name — the fourth leg is what moved at Q-B, so it is the regression
  # leg): a copy of the landed filter minus the fourth leg must answer RUN
  # to a fresh reconciler session — the LIVE verdict flows from the name
  # leg, not an incidental match. Pre-C17 the copy equals the script and
  # this leg passes trivially; the greps above are the designed red until
  # dev lands the quadruple.
  sed 's/ or .agent == "agent-card-reconcile"//' "$GATE" >"$TMP/t20-norec.sh" \
    || fail "t20 control: the gate script is unreadable (harness fault)"
  RC=0
  GATE_NOW_MS="$NOW_MS" timeout 30 bash "$TMP/t20-norec.sh" --json "$TMP/t20-agent-card-reconcile.json" >"$TMP/g.out" 2>"$TMP/g.err" || RC=$?
  [ "$RC" -eq 0 ] \
    || fail "t20 control: the reconciler-leg-stripped copy answered rc=$RC (first line '$(head -1 "$TMP/g.out")') — want RUN: the fixture pair cannot tell the legs apart unless the stripped copy degrades"
  head -1 "$TMP/g.out" | grep -qE '^GATE: RUN' \
    || fail "t20 control: the reconciler-leg-stripped copy still counted the fresh reconciler LIVE — the quadruple pin is vacuous (name-leg matching not proven)"
  ok "t20[C03 + cf-126 C01 + cf-140 C17 + AD-504 C01 re-pin]: liveness set = agent-coord + agent-card-reconcile, the eight retired names legacy-kept (cf-197 C05 shape) on the exact filter line, no prefix matching; fixtures prove LIVE each / RUN stale-only / RUN foreign, and the leg-stripped copy degrades to RUN (the reconciler leg is load-bearing)"
fi

# --- t18: Session origin block contract across all four command files (C03) ---
# No concrete host is pinned anywhere in t18/t19: pinning one is exactly the
# round-1 defect class (RESEARCH Contradiction 1 — the shipped intake-D20
# literal answers 400, coderd rejects it as a malformed app host).
origin_block() { awk '/^!`/ && /VSCODE_PROXY_URI/ {print; exit}' "$1"; }
origin_lead() { grep -m1 '^Session origin rule:' "$1" || true; }
if want t18; then
  n=0
  for f in "$CMD_BASE_SRC" "$CMD_BASE_GEN" "$CMD_SRC" "$CMD_GEN"; do
    n=$((n + 1))
    [ -f "$f" ] || fail "t18: $f is missing"
    origin_block "$f" >"$TMP/blk-$n"
    [ -s "$TMP/blk-$n" ] || fail "t18: $f carries no Session origin !-block (C03 AC1 — red-before-C03: the block is absent everywhere)"
    origin_lead "$f" >"$TMP/lead-$n"
    [ -s "$TMP/lead-$n" ] || fail "t18: $f lacks the 'Session origin rule:' lead-in line (C03 AC1: one identical line before each block)"
    cmp -s "$TMP/blk-$n" "$TMP/blk-1" || fail "t18: the origin block differs between $CMD_BASE_SRC and $f — sources AND generated copies must carry the identical block (C03 AC1)"
    cmp -s "$TMP/lead-$n" "$TMP/lead-1" || fail "t18: the lead-in differs between $CMD_BASE_SRC and $f (C03 AC1)"
    for s in 'VSCODE_PROXY_URI' 's/{{port}}/openchamber/' '{{port}}' 'Session origin:' 'UNRESOLVED' 'RAW session id' 'RESULT' '-m 5' 'curl'; do
      grep -qF -- "$s" "$f" || fail "t18: $f does not carry '$s' (C03 AC1 substring set: derivation, shape guard, emitted line, raw-id+RESULT fallback, probe)"
    done
    python3 "$TMP/win.py" "$f" 120 '200' '301' '302' '303' '401' '403' \
      || fail "t18: $f lacks the self-probe recognition set {200,301,302,303,401,403} in one passage (D22 r2)"
    if grep -qF 'openchamber--' "$f"; then fail "t18: $f contains a concrete OpenChamber host literal — the origin is emitted by the block, never stored (RESEARCH Implications.3)"; fi
  done
  # Hourly placement: the block sits after the GATE: SKIP stop rule (the
  # SKIP one-line posture stays unaffected inert text) and before Notes:.
  python3 - "$CMD_SRC" "$TMP/blk-3" <<'PY' || fail "t18: hourly placement broken — expected GATE: SKIP rule < origin block < Notes: heading (C03 Tasks)"
import sys
blk = open(sys.argv[2]).read().strip()
txt = open(sys.argv[1]).read()
a, b, c = txt.find('GATE: SKIP'), txt.find(blk), txt.find('\nNotes:')
if not (-1 < a < b < c):
    print(f'got GATE: SKIP at {a}, block at {b}, Notes: at {c}'); sys.exit(1)
PY
  # Manual command: the block follows the shared Current state: block.
  python3 - "$CMD_BASE_SRC" "$TMP/blk-1" <<'PY' || fail "t18: manual-command placement wrong — the origin block must follow the Current state: block (C03 Tasks)"
import sys
blk = open(sys.argv[2]).read().strip()
txt = open(sys.argv[1]).read()
a, b = txt.find('state=$(find .agents/plans'), txt.find(blk)
if not (-1 < a < b):
    print(f'got Current state: block at {a}, origin block at {b}'); sys.exit(1)
PY
  ok "t18: identical Session origin lead-in + block in both sources and both generated copies, D22 probe strings + recognition set present, no host literal, placement per Tasks (C03 AC1)"
fi

# --- t19: boards-skill dynamic-origin contract (C03 AC2) -----------------------
if want t19; then
  for f in ".rulesync/skills/boards-lifecycle/SKILL.md" ".opencode/skills/boards-lifecycle/SKILL.md"; do
    [ -f "$f" ] || fail "t19: $f is missing"
    # Negatives first: until C03 lands, the skill still ships the dead host —
    # the red reason must name that, not a missing dynamic phrase.
    if grep -qF 'openchamber--dev-thehackmeister-coder' "$f"; then
      fail "t19: $f still ships the dead intake-D20 host literal (D25 r2: coderd answers it 400 — absence is correctness, not drift)"
    fi
    if grep -qF 'SESSION_URL_BASE = https://' "$f"; then
      fail "t19: $f hard-codes SESSION_URL_BASE again (C03 AC2: the value is THIS run's Session origin line)"
    fi
    for s in 'SESSION_URL_BASE' 'Session origin:' 'VSCODE_PROXY_URI' 'UNRESOLVED'; do
      grep -qF -- "$s" "$f" || fail "t19: $f lost '$s' (C03 AC2 dynamic contract)"
    done
    grep -qF '$(SESSION_URL_BASE)/?session=<sessionID>' "$f" \
      || fail "t19: $f lost the byte-preserved link shape (C03 AC2: only the provenance moved, not the format)"
    grep -qF 'Never a raw session id (D13)' "$f" \
      || fail "t19: $f dropped D13's resolved-branch rule (C03 AC2: retained with its scope annotated)"
    # UNRESOLVED is DEFINED precisely (D22 r2): the three block branches read
    # as one passage, not scattered file-wide hits.
    python3 "$TMP/win.py" --ci "$f" 900 'UNRESOLVED' 'absent' 'shape' 'answered' \
      || fail "t19: $f does not define UNRESOLVED via all three branches (env absent / template shape / answered code) in one passage (C03 AC2)"
    python3 "$TMP/win.py" --ci "$f" 400 'raw session id' 'proceed' \
      || fail "t19: $f lacks the D23-r2 fallback posture (UNRESOLVED proceeds and writes the RAW session id)"
    python3 "$TMP/win.py" --ci "$f" 600 'raw session id' 'RESULT' \
      || fail "t19: $f does not bind the fallback to the RESULT record channel (C03 AC2)"
    python3 "$TMP/win.py" --ci "$f" 200 'never' 're-guess' \
      || fail "t19: $f lost the never-silently-re-guess ban (C03 AC2)"
    python3 "$TMP/win.py" --ci "$f" 400 'consistency' 'mismatch' \
      || fail "t19: $f does not carry the run-scoped consistency-vs-block check (C03 AC2: the drift check reworded)"
    # Every other D20 constant keeps copy-verbatim byte-exact (D18 r2):
    # RESEARCH_LABEL is the surviving exemplar of that set.
    case "$f" in .rulesync/*) basef=".rulesync/skills/boards/SKILL.md" ;; *) basef=".opencode/skills/boards/SKILL.md" ;; esac
    git show "$BASE:$basef" >"$TMP/rl-src" 2>/dev/null || fail "t19: $basef not readable at $BASE"
    grep -F 'RESEARCH_LABEL = Research' "$TMP/rl-src" >"$TMP/rl-base" || fail "t19: RESEARCH_LABEL line absent at $BASE in $f"
    grep -F 'RESEARCH_LABEL = Research' "$f" >"$TMP/rl-cur" || fail "t19: $f lost the RESEARCH_LABEL line entirely (D18 r2)"
    cmp -s "$TMP/rl-base" "$TMP/rl-cur" \
      || fail "t19: $f RESEARCH_LABEL line changed vs $BASE — only SESSION_URL_BASE's provenance moves (D18 r2)"
  done
  ok "t19: boards skill (src + gen) free of host literals, dynamic Session-origin definition with all three UNRESOLVED branches, raw-id+RESULT fallback, never-re-guess, consistency check, preserved link shape and verbatim RESEARCH_LABEL (C03 AC2)"
fi

# --- t21: the gate SCRIPT stays byte-exact on its verdicts and marker-blind (cf-106 C03b AC3) ---
if want t21; then
  [ -f "$GATE" ] || fail "t21[cf-106 C03b AC3]: $GATE missing — the gate is landed machinery"
  cat >"$TMP/verdicts.txt" <<'VERDICTS'
say_run() { printf 'GATE: RUN %s\n' "$1"; exit 0; }
say_skip() { printf 'GATE: SKIP %s\n' "$1"; exit 1; }
printf 'GATE: LIVE %s (%ss) %s\n' "$id" "$age" "$title"
VERDICTS
  while IFS= read -r line; do
    grep -qxF -- "$line" "$GATE" \
      || fail "t21[cf-106 C03b AC3]: $GATE lost the byte-exact verdict emission [$line] — C03b makes the RUN that reads a SKIP / LIVE-with-cards / board-check verdict mark and archive; the script's own output contract must not move"
  done <"$TMP/verdicts.txt"
  if hits=$(grep -nE 'pipelineNoop|archiv|opencode api (patch|post)' "$GATE"); then
    printf '%s\n' "$hits" >&2
    fail "t21[cf-106 C03b AC3]: the gate script grew marker/archive/session-write text — the script prints a verdict and touches no session; the run does the marking"
  fi
  # Control: a fabricated copy with one verdict truncated must be caught, or the
  # byte-exact pin above is vacuous.
  python3 - "$GATE" "$TMP/gate-mod.sh" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("GATE: LIVE %s (%ss) %s", "GATE: LIVE %s (%ss)", 1))
PY
  grep -qxF -- "printf 'GATE: LIVE %s (%ss) %s\n' "\$id" "\$age" "\$title"" "$TMP/gate-mod.sh" \
    && fail "t21 control: a gate copy with the LIVE verdict truncated still matched the byte-exact pin — the pin is vacuous"
  ok "t21[cf-106 C03b AC3]: the gate script's three verdict emissions are byte-exact (control-proven) and it carries no marker/archive/session-write text"
fi

# --- t22 [cf-259 C04 e11]: the own-plan-folder admit sits inside each block ----
#
# Opt-in (not in the default seq): the reviewer runs `t22` with CHUNK_BASE set
# at C04 review. The arm grades the four admit BLOCKS' literals windowed (not
# file-global — agent-perms A9's law), then runs provider-loops t6 (the gate
# subset that surfaces t14) on the same changed set. Control: the literal
# stripped from one block reddens that block's pin.
if want t22; then
  cat >"$TMP/t22win.py" <<'PY'
import re, sys
suite, arm, literal = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(suite, encoding="utf-8").read()
m = re.search(rf"if want {arm}; then(.*?)\nfi\b", text, re.S)
if not m:
    print(f"no `if want {arm}` block in {suite}"); sys.exit(1)
if literal not in m.group(1):
    print(f"the {arm} block of {suite} does not admit {literal} inside its own window"); sys.exit(1)
print("admitted")
PY
  LITERAL='.agents/plans/2026/2026-12-cf-259-feat-drop-down-support/*'
  python3 "$TMP/t22win.py" tests/agent-coord/gate.sh t14 "$LITERAL" \
    || fail "t22[cf-259 C04 e11]: gate.sh t14 does not admit this ticket's plan folder inside its if-want block (FRICTION 2026-12-14: without the admit every check cascades red)"
  python3 "$TMP/t22win.py" tests/agent-coord/rulesync-surface.sh c8 "$LITERAL" \
    || fail "t22[cf-259 C04 e11]: rulesync-surface.sh c8 does not admit the plan folder inside its own block"
  python3 "$TMP/t22win.py" tests/agent-coord/agents-md.sh c7 "$LITERAL" \
    || fail "t22[cf-259 C04 e11]: agents-md.sh c7 does not admit the plan folder inside its own block"
  # Teeth: the literal stripped from the gate block must redden the pin.
  python3 - tests/agent-coord/gate.sh "$TMP/gate-noliteral.sh" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
new = text.replace("      .agents/plans/2026/2026-12-cf-259-feat-drop-down-support/*|\\\n", "", 1)
assert new != text, "the strip plant changed nothing (harness fault)"
open(sys.argv[2], "w", encoding="utf-8").write(new)
PY
  python3 "$TMP/t22win.py" "$TMP/gate-noliteral.sh" t14 "$LITERAL" >/dev/null 2>&1 \
    && fail "t22 teeth: the admit literal stripped from the t14 block passed the windowed pin"
  # The provider-loops gate subset (t6 runs gate.sh as an ID SUBSET excluding
  # t17) must be green on the same changed set — the cascade FRICTION names.
  bash tests/provider-loops/surface.sh t6 >/dev/null 2>&1 \
    || fail "t22[cf-259 C04 e11]: provider-loops t6 (the gate subset) is red on this changed set — the own-folder admit cascade FRICTION 2026-12-14 names"
  ok "t22[cf-259 C04 e11]: the cf-259 plan-folder admit sits inside the t14/c8/c7 blocks (windowed, strip-control reddens) and provider-loops t6 is green on the same changed set"
fi

# --- t23 [AD-504 C01 AC3]: the liveness set — the single coord + reconciler ----
# The gate's liveness set is agent-coord + the reconciler; the three former
# coord names ride the legacy-kept pattern (the cf-197 C05 rows already
# demonstrate the shape). Content pin on the script + behaviour pins over
# fixtures: a fresh session on the live name answers LIVE, and a fresh
# session on a legacy name still answers LIVE (legacy-kept).
if want t23; then
  [ -f "$GATE" ] || fail "t23[harness]: $GATE missing"
  for name in '"agent-coord"' '"agent-card-reconcile"'; do
    grep -qF -- "$name" "$GATE" \
      || fail "t23[AD-504 C01 AC3]: $GATE never names $name — the live roster + the reconciler ride the liveness set (designed red until C01 dev)"
  done
  envelope "$(sess ses_v agent-coord 'coord-live' 2400 120)" >"$TMP/fx_v.json"
  run_gate --json "$TMP/fx_v.json"
  expect_verdict "t23: fresh agent-coord session" 2 '^GATE: LIVE ses_v( |$)'
  envelope "$(sess ses_b agent-board-coord 'board-live' 2400 120)" >"$TMP/fx_b.json"
  run_gate --json "$TMP/fx_b.json"
  expect_verdict "t23: fresh agent-board-coord session (legacy-kept, AD-504 C01)" 2 '^GATE: LIVE ses_b( |$)'
  ok "t23[AD-504 C01 AC3]: liveness set names agent-coord + the reconciler; fresh sessions on the live name answer LIVE, legacy names still match"
fi

printf 'PASS: agent-board-coord gate contract checks (%d ok)\n' "$checks"
