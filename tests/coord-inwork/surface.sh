#!/usr/bin/env bash
# Coordinator In-work/done contract suite (2026/2026-10-cf-52-feat-coord-session-inwork, C01).
#
# Pins the native OpenChamber work-state contract the coord pair must carry:
# read-merge-write of metadata.openchamber.work at kickoff in BOTH coordinator
# variants, done ONLY on an explicit in-session user indication, sibling
# metadata (openchamber.kind) always preserved, and nothing consuming the
# state. Contract source: plan file "The init/done contract" + "Mechanism —
# VERIFIED" + chunks/C01.md "## Tests"; DECISIONS.md D8–D13 are binding (the
# round-1 title convention is WITHDRAWN — i1's negative pin locks it out).
#
# AC trace: i1[C01 AC2 kickoff authority] i2[AC3 role-coord wiring]
# i3[AC4 boards citation + key-path non-leak] i4[AC1 scoped shell grants —
# forms ladder SHELL2|SHELL3 after kickoff-mints C02, widened to
# SHELL2|SHELL3|SHELL4 by session-origin C02] i5[AC5 freeze set]
# i6[AC6 regeneration contract] i8[cf-90 C03 work-complete cleanup step].
#
# cf-90 RE-PIN (2026-10-31, agent-test): i8 is DESIGNED RED until C03 lands
# the cleanup step on the RC pair. SELECTION NOTE: i4 is red at pristine
# main HEAD — the sanctioned shell-forms ladder never admitted main
# 7e07a6273's warm-location fifth allow (pre-existing permissions-matrix
# drift tracked on its own Review card; see gate.sh's cf-90 header note).
# cf-90 chunk gates run this suite as i1 i2 i3 i5 i6 i7 i8 — never whole,
# never reading i4's red as cf-90's.
#
# Red before C01: i1–i4 and i6 (its pair-carry component) — the contract text
# and the two shell allows are simply absent from both trees yet; every red
# line names the missing contract, never a harness fault. i5 is the freeze
# guard: green at plan time and must STAY green — it fails only if C01 touches
# a byte-frozen surface. i6's generate/--check component skip-with-warns where
# rulesync is unresolvable (c7/t14 precedent); its pair-carry + pair-sync
# components are offline-deterministic so i6 is red-before-C01 regardless.
#
# No check here reads a live session, the OpenChamber API, or any server: the
# work state is a runtime value this repo deliberately has zero consumers for
# (D12) — the suite pins TEXT and frontmatter shape only.
#
# Operational bases (2026-10-bug-tests-edit-perms D10/D11 fold-in; every run
# must pass at BOTH default BASE=HEAD (arm B — the committed-delta posture on
# the integrated line, main >= 124fc2ae8) AND CHUNK_BASE=081b57889 (arm A —
# the landing parent of the cf-52 content 20ed5dfaf). i4 accepts either arm
# over a sanctioned-FORMS ladder (widened by
# 2026-10-bug-kickoff-mints-run-branch C02, widened again by
# 2026-10-bug-session-origin-no-line C02):
# SHELL2 = cf-52's two scoped session allows, SHELL3 = SHELL2 plus the third
# scoped `bash scripts/kickoff-mint-branch.sh *` mint allow, SHELL4 = SHELL3
# plus the fourth scoped `bash scripts/session-origin.sh*` origin-resolver
# allow (NO-SPACE glob, NQ1 — the resolver call is zero-arg). arm A = current
# equals the base normalized to exactly one admitted form's allows spliced at
# the pinned position; arm B = current == base AND the base itself is
# idempotent under that form's strip/re-insert (splice-idempotence, the c2
# PORT_REF re-pin precedent 2f7bbb873). A base already carrying the origin
# allow admits SHELL4 only, and one carrying the mint allow never admits
# SHELL2 — the ladder never weakens a post-landing state.
# Pre-landing bases are historical and need not pass: f11bfcb85 (an unrelated
# renovate chore), 916044893 as a chunk base (its child 081b57889 is the
# release-bot Chart.yaml commit the scope guards do not admit, D11), and the
# cf-52 branch bases (b0c975bf6-era). CHUNK_BASE=<ref> otherwise narrows the
# diff/splice checks to "since that commit"; default HEAD (working tree vs
# committed base — same convention as the sibling suites in
# tests/agent-board-coord/).
#
# tests-edit-perms carve: this ticket re-pins the agents-sync references byte
# freeze (D4) — see the i5 block comment.
#
# board-tick-cleanup RE-PIN (2026-10-chore-board-tick-cleanup C01/C03, test
# session, 2026-10-29; re-seated 2026-10-30 into the scoped-read family after
# the preload-probe row): the coord shell block gains the `ls *` allow
# (12 sources, user ruling "go on all agents") and the OQ-N1 scoped preload-
# probe allow (four coord variants since Q-A, lands after `date *`). i4's forms ladder
# and cfpins ADMIT both rows — never demand them, so this suite stays the
# zero-red regression guard in both waves: the absolute ls duty is agent-perms
# A16, the absolute probe duty is tests/board-preload-probe/surface.sh B2,
# the session-origin s4 posture one ticket later (the sibling posture this
# repo already runs). Ladder geometry is data-listed so a future
# sanctioned row joins as an entry, per the C01 extensibility duty.
#
# tests-edit-perms fold-in (D9/D10): at HEAD of the integrated line the OLD
# i4 exact-delta form could never pass — self-reference, cf-52's delta is
# committed at the default base — so i4 gains the OR-form and its line twins
# become arm-aware (empty diff => absolute presence pin of the literal allow
# rows, replacing the mechanical trap of cmp-ing an empty additions file
# against the want file). i5 gains the D4 carve: the four
# agents-sync references files (permissions.md + pipeline-overview.md, source
# and generated) leave the byte freeze — this ticket's matrix/incident text
# edit re-opens them; their integrity moves to source<->generated
# byte-equality (gate.sh t12, tests/agent-perms/surface.sh A5).
#
# cf-58 RE-PIN (2026-10-cf-58-feat-standalone-agent-merge, C03; test session):
# the coord family becomes SIX agents (2 alias + 4 variants) whose sanctioned
# permission content is no longer "base + exactly two shell allows" — the
# aliases and variants also carry the git block. The splice OR-form (arm A /
# arm B exact-delta, historical at 081b57889 / f11bfcb85 / 916044893) is
# therefore retired as a delta mechanism; what it protected survives as
# ABSOLUTE presence pins over all twelve family files: the two scoped
# opencode-api session allows exactly (containment — no third API grant,
# which is what made the cf-52 delta meaningful), at their pinned position
# behind the opencode '*' allow (atpos.py, the former arm-B twin), every
# other shell row a git row (git-only-shell discipline), roster/dev-slot per
# variant, and the shapes fmshape pins. The arm-aware line twin stays at the
# empty-diff branch. i5's freeze set sheds the surfaces cf-58 legitimately
# re-opens (gate script, command dirs, AGENTS.md + rules, pipeline-models —
# each now guarded by its own cf-58 suite: gate.sh fixtures, rulesync-surface
# c18, agents-md.sh, tests/pipeline-models/surface.sh). i6 carries the
# four-family pairs (Q-A retired the alias pair). i7 pins the role-coord contract edits (C03 Git section +
# alias convention, C05 stage-gate citation, and the no-shell claim's
# removal). Red posture: none — C03 and C05 have landed, so every arm is a live
# contract and a red here is a regression, not a between-chunks state.
#
# cf-254 C02 carve (2026-12-12, stale-pin repair after dev commit 532ec2ba5):
# templates/PLAN.md gains the AC1 `## Open questions` section (DECISIONS D7 —
# the plan-file home the boards Batched question protocol cites; the same
# section agent-narratives N14 pins present) plus the final-newline fix. i5's
# freeze sheds that file into a SCOPE carve with its own teeth, mirroring the
# cf-178 C04 STATE.json precedent: strip the ONE sanctioned final section (it
# must ride after '## Risks / assumptions', own the shape tokens, end the
# file with a newline) and the rest must equal the base byte-for-byte — an
# unsanctioned edit anywhere else in the boilerplate still reddens.
#
# Usage (CHUNK_BASE is REQUIRED, see the guard below):
#   env CHUNK_BASE=$(git merge-base main HEAD) bash tests/coord-inwork/surface.sh
#   env CHUNK_BASE=$(git merge-base main HEAD) bash tests/coord-inwork/surface.sh i4 i7
# cf-124 C05 adds i9 (captured-sessionID mark keying) — cf-124 chunk Commands
# select i1 i2 i3 i5 i6 i7 i8 i9 (never whole, so i4's pre-existing red stays
# outside every cf-124 bar and keeps its verbatim message).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# CHUNK_BASE is the range this suite grades. Defaulting it to HEAD silently
# changes what two legs mean: `git diff HEAD -- f` is empty for every committed
# file, so i5's byte freeze passes without looking at anything, and i4's
# line-level twin switches from "this file is mid-flight, the absolute presence
# pin guards it" to "this file is committed, so the literal block must sit at
# the pinned position". A bare run therefore reported a mix of vacuous greens
# and one red that blamed the tree for the harness's missing input. Exit 2 is
# this suite's harness-fault code (same as an unresolvable ref), so a missing
# input can never be read as a code regression.
if [ -z "${CHUNK_BASE:-}" ]; then
  echo "harness: CHUNK_BASE is unset — refusing to report a verdict. The scope legs diff against it, and the HEAD default makes every committed file look unchanged: i5's byte freeze would pass without looking and i4's line-level twin would silently switch to its committed posture. Run it with a base, e.g.: env CHUNK_BASE=\$(git merge-base main HEAD) bash tests/coord-inwork/surface.sh" >&2
  exit 2
fi
BASE="$CHUNK_BASE"
git rev-parse --verify "${BASE}^{commit}" >/dev/null 2>&1 \
  || { echo "harness: CHUNK_BASE '$BASE' is not a commit in this repo" >&2; exit 2; }

KICK_SRC=".rulesync/skills/pipeline-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/pipeline-kickoff/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
BOARD_SRC=".rulesync/skills/boards/SKILL.md"
BOARD_GEN=".opencode/skills/boards/SKILL.md"
# Q-A (owner ruling 2026-12-11) retires the commit-only aliases: these
# split proofs read the -local variants, which is what the commands target.
COORD_SRC=".rulesync/subagents/agent-coord-local.md"
COORD_GEN=".opencode/agents/agent-coord-local.md"
BCOORD_SRC=".rulesync/subagents/agent-board-coord-local.md"
BCOORD_GEN=".opencode/agents/agent-board-coord-local.md"
# cf-58 C03 named six family files; the owner's Q-A ruling (2026-12-11)
# retires the two aliases, so the i4/i6/i7 citation set is the four
# variants, sources and generated mirrors.
CF_SRC=(.rulesync/subagents/agent-coord-local.md
        .rulesync/subagents/agent-coord-pr.md
        .rulesync/subagents/agent-board-coord-local.md
        .rulesync/subagents/agent-board-coord-pr.md)
CF_GEN=(.opencode/agents/agent-coord-local.md
        .opencode/agents/agent-coord-pr.md
        .opencode/agents/agent-board-coord-local.md
        .opencode/agents/agent-board-coord-pr.md)

# Task 1.6 list; also the i5 freeze set. The fuser pair is named explicitly
# because D8 keeps the fuser untouched (bare titles → exact title-match
# survives) — an accidental fuser edit would silently break fusion hand-back.
# cf-58 RE-PIN: the gate script, the command dirs, AGENTS.md + the rules
# source, and pipeline-models LEAVE the freeze — C02/C03/C05/C06 legitimately
# edit them, and each surface gained its own cf-58 contract check instead
# (gate.sh fixtures, rulesync-surface c18 pairings, agents-md.sh content
# pins, tests/pipeline-models/surface.sh). The D4 agents-sync carve line in
# the i5 block below stays byte-identical (pinned verbatim by agent-perms A7).
# cf-75 RE-PIN (2026-10-27): pipeline-gates LEAVES the freeze too — C02
# rewrites its validation_at_fault bullet (the silent-route contract), and
# its content is guarded by tests/pipeline-gates/validation-fix.sh, same
# posture as the cf-58 departures. The carve line grows to the three-file
# references trio with it (plan-and-result.md is C02's third rewrite site);
# the exclusion literal moves in lockstep with gate.sh t12 + agent-perms A7.
FREEZE_PATHS=(
  .rulesync/skills/pipeline-role-fuser .opencode/skills/pipeline-role-fuser
  .rulesync/skills/agents-sync .opencode/skills/agents-sync
  .agents/plans/templates
)

# The two scoped shell grants (task 1.1, agent-fuser precedent shape; D10).
SHELL_GET='opencode api get /api/session*'
SHELL_PATCH='opencode api patch /api/session/*'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/coord-inwork-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9; do WANT["i$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^i[1-9]$ ]] || fail "unknown check id '$a' (expected i1..i9)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared helpers -----------------------------------------------------------

cat >"$TMP/win.py" <<'PY'
# Co-location window (tests/agent-board-coord/gate.sh win.py convention):
# needles must read as one passage; --ci folds case for prose needles so the
# pins survive dev's register (task "Notes for dev": match each file's voice),
# while a reordered or scattered contract still fails. Spans are sized to the
# passage the contract bullet actually occupies in C01 tasks 1.2/1.3, with
# slack for the HOW-to prose — generous enough not to over-pin wording,
# tight enough that file-wide scattering cannot satisfy them.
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

cat >"$TMP/sectwin.py" <<'PY'
# Window scoped to one heading's section (order.py section extraction from
# rulesync-surface.sh + the win.py sliding window): the boards in-work
# citation must read as part of Card-driven kickoff, not appear anywhere in
# the file — and the earlier passages of that section must not push the
# window closed, so this is a minimum-span search, not a first-occurrence gap.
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
    start, found = 0, 0
    while True:
        i = body.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'needle "{n}" not in section "{title}"'); sys.exit(1)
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
    print(f'no window of {span} chars covers all needles in section "{title}" (min span {best})')
    sys.exit(1)
PY

cat >"$TMP/cfpins.py" <<'PY'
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
#   - edit allows = the three plan-state files, plus CARD*.yaml and the cf-196
#     rules-artifact file (charts/wekan/rules/**) on board variants only (the
#     board-run registration file, C15-era; the tracked rules-import artifact,
#     cf-196 C02);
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
       {"action": "shell", "resource": "opencode api post /api/session/*", "effect": "allow"}]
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
    if perms[i + 1:i + 5] != API:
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
# cf-178 C05 ruling 10 / OQ-22: admitted as EXACT strings, never as a class. A
# widened `curl *`, a second host or any other repo path still lands in `others`.
# `git credential fill*` is already covered by the `git ` prefix filter, so it is
# pinned below by count/effect/position rather than by an `others` exemption.
PR_CURL = "curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*"
PR_CRED = "git credential fill*"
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
slot = "agent-dev-pr" if cls == "pr" else "agent-dev-local"
subs = [p.get("resource") for p in perms if p.get("action") == "subagent" and p.get("effect") == "allow"]
# R14/C04 RE-PIN (2026-11-04, agent-test): same roster the gate.sh t17 guard carries —
# cf-106 C04 admits the sanctioned second-implementer pair (`code` plain-class,
# `code-pr` -pr-class) to the coord launch roster (OQ-10). Exact set per class, so a
# missing or extra agent still reds; only the dev slot stays the class's dev implementer.
# Keep in step with tests/agent-board-coord/gate.sh cfpins.py (self-contained copies).
codeslot = "code-pr" if cls == "pr" else "code"
deployslot = "agent-dev-deploy-pr" if cls == "pr" else "agent-dev-deploy"
# The roster is pinned as an ORDERED list, not a set: the subagent block is
# last-match-wins and the plan puts the second-implementer row directly after the
# class dev slot, so a duplicated row or a re-ordered block is drift here too
# (A12's parity/roster arms see order as well — the guard must not be weaker here).
want_order = ["agent-plan", "agent-test", slot, codeslot, "agent-review", "agent-research",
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
# EVERY coord variant (the question ledger is coord-written on both classes), so
# it joins the base list, not the board branch.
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


# Arm-B twin of the line-level delta check (T10). The +6/-0 numstat and
# literal-added-lines cmp are only meaningful while the delta is a working
# change; at a committed base the diff is empty, so cmp of an empty additions
# file against the 6-line want file is a mechanical trap that fails a healthy
# tree. On an empty diff this check asserts the positive instead: the six
# literal allow lines sit at the pinned position — directly after the three
# lines of the `opencode '*' allow` rule. Matching is anchor-relative and
# byte-exact, because the block's nesting shape differs between trees (the
# source nests it under `opencode:`, the generated mirror does not): the item
# dash must carry the anchor's own indent and the key lines one level deeper,
# while the key text and order are pinned literally. Indentation therefore has
# no degree of freedom left to drift in.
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
import re, sys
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
          "post pair and warm interleaved — comments skipped) does not sit DIRECTLY after "
          "the opencode '*' allow at the pinned position — a ruling-10 curl/credential row "
          "ahead of the family lands here with the family itself intact "
          f"(want under indent '{ind}', got {lines[at:at + 30]})"); sys.exit(1)
# cf-72 B-block re-pin (2026-10-29, card #72): after the matched sanctioned
# block the only permitted continuation is comment lines (source tree only —
# the rulesync YAML round-trip strips them from the generated mirror) plus
# the sanctioned git block, whole and in order — the sixty-eight SHARED rows
# (one `git *` broad-write allow, the 51-row deny floor, the 16 exception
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
    ("git merge main*", "allow"),
    ("git * merge main*", "allow"),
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
# cf-178 ruling 10 (narrowed by OQ-22): on the push-capable files the two rows
# that make the git credential the push already uses reachable sit between the
# sanctioned family and the git block — the pinned repo-scoped curl allow first,
# then `git credential fill*`. Sanctioned as these exact rows, in this order,
# one copy each, and only ahead of a tail that can push: the alias/-local tail
# must still follow the family directly, because the -local lane never pushes
# and holds no HTTP grant. Presence itself is pinned by cf178-pr-lane P4,
# agent-board-coord gate t17 and agent-perms A12 — this leg pins only WHERE they
# may sit. A third row, one of the two, or a reordering is not the gap and falls
# through to the git-block walk, which reddens on it.
GAP10 = [("curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*", "allow"),
         ("git credential fill*", "allow")]
def gap_row(pos, res, eff):
    # The generator single-quotes the curl value and the source does not (rulesync's
    # dumper quotes it; no WANT13/COMMON row needs quoting, so this gap is the only
    # place the two trees spell the same row differently). Both spellings are the
    # same sanctioned row; any other byte is not.
    head = f"{ind}- action: shell"
    return lines[pos:pos + 3] in ([head, f"{ind}  resource: {res}", f"{ind}  effect: {eff}"],
                                  [head, f"{ind}  resource: '{res}'", f"{ind}  effect: {eff}"])
k = noncomment(matched_end)
gap10 = all(gap_row(k + 3 * n, res, eff) for n, (res, eff) in enumerate(GAP10))
k += 3 * len(GAP10) if gap10 else 0
gi = saw = 0
chosen = None
while k < len(lines):
    if lines[k].lstrip().startswith("#"):
        k += 1
        continue
    if lines[k].strip() == "- action: shell":
        saw = 1
        if gi < len(COMMON):
            if lines[k:k + 3] != list(COMMON[gi]):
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
if gap10 and chosen is not TAILS[1]:
    print("the ruling-10 curl/credential rows sit between the sanctioned family and the git block on a file whose push tail is the two-row alias/-local tail — class local never pushes and holds no HTTP grant")
    sys.exit(1)
if saw and (gi != len(COMMON) or chosen is None):
    print(f"the git block continues the shell surface but is truncated or reordered (matched {gi} of {len(COMMON)} shared rows, tail {'found' if chosen else 'missing'})"); sys.exit(1)
PY


cat >"$TMP/pairsync.py" <<'PY'
# i6(b): source/generated pair sync WITHOUT running the generator. rulesync
# re-serializes (key order, quote style, targets flattened away, leading blank
# line, trailing newline), so raw byte-equality would fail on every healthy
# pair. The real invariant: bodies equal once frontmatter and surrounding
# blank space are stripped, and the frontmatter's meaningful fields equal once
# parsed (folded descriptions parse to the same string at any wrap width).
# A hand-edited mirror or an un-regenerated source lands here — and only here
# — when the contract substrings happen to be present in both trees.
import re, sys, yaml
src, gen, kind = sys.argv[1], sys.argv[2], sys.argv[3]

def parts(path):
    text = open(path).read()
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
    assert m, f"{path}: no parsable frontmatter"
    return yaml.safe_load(m.group(1)), m.group(2).strip("\n") + "\n"

f1, b1 = parts(src)
f2, b2 = parts(gen)
if kind == "skill":
    n = lambda f: {k: f.get(k) for k in ("name", "description", "metadata", "disable-model-invocation")}
else:
    def n(f):
        oc = f.get("opencode") or {}
        return {"name": f.get("name"), "description": f.get("description"),
                "mode": oc.get("mode", f.get("mode")), "color": oc.get("color", f.get("color")),
                "permissions": oc.get("permissions", f.get("permissions"))}
if b1 != b2:
    print("body drift between source and generated mirror"); sys.exit(1)
if n(f1) != n(f2):
    print("frontmatter drift between source and generated mirror"); sys.exit(1)
PY

# --- i1: pipeline-kickoff pair — the single-authority contract text (AC2) -----
if want i1; then
  for f in "$KICK_SRC" "$KICK_GEN"; do
    [ -f "$f" ] || fail "i1: $f missing"
    python3 "$TMP/win.py" "$f" 800 'metadata.openchamber.work' 'open' 'done' \
      || fail "i1: $f does not pin the work key path with both state values in one passage"
    python3 "$TMP/win.py" --ci "$f" 200 'openedBy' 'auto' \
      || fail "i1: $f does not fix openedBy to the enum value 'auto' in one passage"
    grep -qF 'doneAt' "$f" || fail "i1: $f never names doneAt (the done-write's timestamp field)"
    python3 "$TMP/win.py" "$f" 900 'opencode api get /api/session' 'opencode api patch /api/session' \
      || fail "i1: $f does not carry both opencode api get/patch session carriers in one passage"
    python3 "$TMP/win.py" --ci "$f" 700 'read-merge-write' 'replaces' 'whole' \
      || fail "i1: $f lacks the read-merge-write mandate WITH its WHY (PATCH replaces metadata whole — siblings die on partial writes)"
    python3 "$TMP/win.py" --ci "$f" 300 'skip' 'state' 'open' \
      || fail "i1: $f does not state the idempotent skip (already-open reads → no write)"
    python3 "$TMP/win.py" --ci "$f" 300 'suggestDoneAt' 'reviewOffer' 'never' \
      || fail "i1: $f does not forbid writing the Jev-owned suggestDoneAt/reviewOffer"
  done
  # D8 locks the withdrawn round-1 title convention out; a 'done:'/'in-work:'
  # title string surviving anywhere in either skill tree re-opens the dead
  # convention, so the negative spans every skill, not just the pair.
  neg=$(grep -rn -e 'in-work:' -e 'done:' .rulesync/skills .opencode/skills 2>/dev/null || true)
  [ -z "$neg" ] || fail "i1: withdrawn title-convention string(s) present under the skill trees: $neg"
  ok "i1: kickoff pair carries the authority contract (key path, states, openedBy auto, doneAt, carriers, read-merge-write WHY, idempotent skip, Jev-field ban); no withdrawn title strings in any skill"
fi

# --- i2: pipeline-role-coord pair — wiring at init + done-on-user-only (AC3) ---
if want i2; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "i2: $f missing"
    python3 "$TMP/win.py" --ci "$f" 1200 'session_rename' 'in-work' 'resume' \
      || fail "i2: $f step-0 passage does not pair the rename/sessionID capture with the in-work mark AND name resume re-capture"
    python3 "$TMP/win.py" --ci "$f" 1400 'user' 'complete' 'doneAt' \
      || fail "i2: $f does not state the done-write (doneAt) gated on the user indicating completion in one passage"
    python3 "$TMP/win.py" --ci "$f" 400 'never' 'done' \
      || fail "i2: $f lacks the never-automatic sentence around the done mark (no auto-mark at final review or step-9 report)"
    python3 "$TMP/win.py" --ci "$f" 500 'opencode api' 'shell' 'own' 'never' \
      || fail "i2: $f does not carry the grant-containment sentence (the two shell grants exist ONLY for the own-session work mark, never anything else)"
  done
  ok "i2: role-coord pair — mark at step 0 (new + resume), done only on user indication (never automatic), grants contained by text"
fi

# --- i3: boards pair — citation-only mirror, no key-path leak (AC4) ------------
if want i3; then
  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    [ -f "$f" ] || fail "i3: $f missing"
    python3 "$TMP/sectwin.py" --ci "$f" 500 'Card-driven kickoff' 'in-work' 'pipeline-kickoff' \
      || fail "i3: $f Card-driven kickoff lacks the one-line in-work citation to the pipeline-kickoff authority"
    # D12: boards never states the key path — the single authority is kickoff.
    if grep -qF 'metadata.openchamber' "$f" || grep -qF 'openchamber.work' "$f"; then
      fail "i3: $f leaks the work-state key path (metadata.openchamber/openchamber.work) — the contract is single-sourced in pipeline-kickoff"
    fi
    for s in 'session_rename' 'Session origin:' 'VSCODE_PROXY_URI' '?session='; do
      grep -qF "$s" "$f" || fail "i3: $f lost the carry-set string '$s' (card-driven kickoff must survive the added line)"
    done
    # cf-259 D11 re-pin: the board-key slug derivation replaced the cf- literal.
    grep -qE 'ad-<card|boardKey' "$f" \
      || fail "i3[cf-259 D11]: $f carries no board-key slug derivation (ad-<card…/boardKey)"
    grep -qF 'cf-<card' "$f" \
      && fail "i3[cf-259 D11]: $f still carries the cf-<card slug literal as the active derivation"
    if grep -qF 'openchamber--dev-thehackmeister-coder' "$f"; then
      fail "i3: $f re-introduces the proven-dead host literal (cf-50 D25 r2: absence is correctness)"
    fi
  done
  ok "i3: boards pair — citation-only in-work line in Card-driven kickoff, no key-path leak, carry-set intact, dead literal absent"
fi

# --- i4: in-work-mark citation across the SIX coord-family agents (AC1) --------
# cf-58 C03 re-pin (see the header): the delta mechanism retired; the two
# scoped opencode-api session allows + the shapes that must hold are now
# pinned absolutely on all twelve family files (6 sources + 6 mirrors).
# RED before C03 — the variant files do not exist yet; the red names them.
if want i4; then
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    [ -f "$f" ] || fail "i4[C03]: $f missing — the in-work-mark citation is asserted across ALL SIX coord-family agents (source + mirror), replacing the two-agent pins (red before C03)"
  done
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    # *-pr.md (with the extension) — a bare *-pr never matches the .md
    # filenames and would silently evaluate -pr files under -local
    # expectations (validation_at_fault round 3).
    case "$f" in
      *-pr.md) cls=pr ;; *) cls=local ;;
    esac
    case "$f" in *board-coord*) board=1 ;; *) board=0 ;; esac
    python3 "$TMP/cfpins.py" "$f" "$cls" "$board" \
      || fail "i4[C03]: $f violates the coord-family frontmatter contract (class $cls, board $board) — API containment / pinned position / roster slot / shapes (base semantics per cf-52 D10, pinned absolutely per cf-58 C03)"
    # Line-level twin, arm-aware (the cf-52 T10 discipline survives): once a
    # family file's cf-58 delta is committed (empty diff vs BASE) the pinned
    # literal shell lines must sit at the pinned position; while a file is
    # mid-flight the absolute cfpins presence pin above is the guard (the
    # old +6/-0 exact-delta twin died with the splice OR-form).
    if git diff --quiet "$BASE" -- "$f"; then
      python3 "$TMP/atpos.py" "$f" \
        || fail "i4[C03]: $f has an empty diff vs $BASE and its pinned shell-allow block is not the sanctioned SEQUENCE — the thirteen-row literal family (SHELL13) directly after the opencode '*' allow, then the ruling-10 curl/credential gap pair (push-capable files only), then the git block; the atpos.py line above names the failing leg and the rows it found (a misplaced gap pair reads here even with the family intact)"
    fi
  done
  ok "i4[C03]: all twelve coord-family files carry the landed four-row scoped session API family at the pinned position, git-only additional shell rows, variant-correct rosters, and the plan-state/question/deny-baseline shapes; committed files additionally line-twinned at pinned position"
fi

# --- i5: freeze set — byte-unchanged vs the ticket base (AC5) ------------------
if want i5; then
  # D4 carve (2026-10-bug-tests-edit-perms): the agents-sync references pair
  # re-opened by this ticket's matrix/incident text leaves the byte freeze —
  # a matrix row is prose, and delta-pinning prose across every future ticket
  # is a treadmill; the row anchors that matter stay grepped by c5/c6 and the
  # carve's integrity moves to source<->generated byte-equality (gate.sh t12,
  # agent-perms A5).
  # cf-140 C20 (2026-11-23): the agents-sync SKILL.md pair leaves the freeze
  # too — the sanctioned 'Runtime picks' wiring clause (source edit + mirror-
  # regenerate only); it cannot ride the byte-equality loop because rulesync's
  # SKILL.md transform is not verbatim (measured: folded frontmatter
  # description, dropped targets line), so its mirror integrity rides the
  # generate --check arm. Its exclusion rides the lockstep literal below.
  # Everything else under the freeze set stays byte-frozen.
  # The exclusion literal below is shared verbatim with gate.sh t12 and is
  # pinned by agent-perms A7(i) in both suites.
  # cf-75 C02 re-pin (2026-10-27): plan-and-result.md joins the carve (the
  # four-file literal moves in lockstep with t12/A7), and the pipeline-gates pair
  # left FREEZE_PATHS above — its silent-route rewrite is guarded by
  # tests/pipeline-gates/validation-fix.sh, not by invariance here.
  moved=$( { git diff --name-only "$BASE" -- "${FREEZE_PATHS[@]}" 2>/dev/null || true;
             git ls-files --others --exclude-standard -- "${FREEZE_PATHS[@]}"; } \
           | sort -u \
           | grep -v -x -E -e '(\.rulesync|\.opencode)/skills/agents-sync/(SKILL\.md|references/(permissions|pipeline-overview|plan-and-result|syncing-to-other-repos)\.md)' \
           | grep -v -x -E -e '\.agents/plans/templates/STATE\.json' \
           | grep -v -x -E -e '\.agents/plans/templates/PLAN\.md' \
           | grep -v -x -E -e '\.agents/plans/templates/QUESTIONS\.md' \
           || true )
  if [ -n "$moved" ]; then
    printf '%s\n' "$moved" >&2
    fail "i5: a byte-frozen surface (task 1.6 list, minus the cf-58 and cf-75 departures) changed vs $BASE outside the agents-sync SKILL.md pair + references trio carve, the cf-178 C04 templates/STATE.json carve, the cf-254 C02 templates/PLAN.md carve and the AD-273 C01 templates/QUESTIONS.md carve — fuser, the rest of agents-sync and the other templates files stay untouched (D8/D12); the carved SKILL.md + permissions.md/pipeline-overview.md/plan-and-result.md four-file set is guarded by t12/A5 pair-equality (SKILL.md mirror integrity rides the generate --check arm — its rulesync transform is not verbatim); gates moved to validation-fix.sh at cf-75 C02"
  fi
  # The templates/STATE.json carve is SCOPE, not absolution, so it carries its own
  # teeth: AC5 sanctions ADDING the kickoff slots and nothing else. The two parsed
  # objects are compared — every base key outside `kickoff` must be unchanged, no
  # existing kickoff key may change or vanish, only additions inside `kickoff` are
  # allowed. An unauthorised edit to the boilerplate (a wave, a chunk row, a
  # changed default) still reddens this arm, exactly as the freeze intended.
  # The templates/STATE.json carve is SCOPE, not absolution, so it carries its own
  # teeth. Comparing the two parsed objects is NOT enough on this branch: the base
  # template has `kickoff: null`, so every "no base key changed" leg over kickoff
  # is trivially true and a reviewer could plant an invented id in
  # kickoff.session_model, delete resolved_models.context, and add a top-level key
  # with all three passing (N3). The contract is therefore asserted from the SHAPE
  # AC5 mandates -- kickoff is an object holding exactly session_model (null) and
  # resolved_models (exactly route/plan/code/context, all null) -- and the key sets
  # are compared in BOTH directions so removals, renames and additions all bite.
  # A blank template carrying a real id is exactly the invented default the inherit
  # ruling retired, so null-valued slots are the invariant, not a suggestion.
  python3 - ".agents/plans/templates/STATE.json" "$BASE" <<'CARVEPY' \
    || fail "i5[cf-178 C04 AC5]: the carved .agents/plans/templates/STATE.json violates the kickoff contract (reason above) — AC5 adds kickoff.session_model + kickoff.resolved_models{route,plan,code,context}, null-valued, and nothing else; tests/cf178-model-routes R5 parses the same file and R1 now sweeps it for id literals"
import json, subprocess, sys
path, base = sys.argv[1], sys.argv[2]
shown = subprocess.run(["git", "show", base + ":" + path], capture_output=True, text=True)
if shown.returncode != 0:
    print("base has no " + path + " to compare against"); sys.exit(1)
old = json.loads(shown.stdout)
with open(path, encoding="utf8") as fh:
    new = json.load(fh)
bad = []
for key, val in old.items():
    if key == "kickoff":
        continue
    if key not in new:
        bad.append("top-level key " + key + " removed or renamed")
    elif new[key] != val:
        bad.append("top-level key " + key + " changed")
added = sorted(set(new) - set(old) - {"kickoff"})
if added:
    bad.append("unsanctioned top-level key(s) " + ", ".join(added))
k = new.get("kickoff")
if not isinstance(k, dict):
    bad.append("kickoff is not an object")
else:
    if sorted(k) != ["resolved_models", "session_model"]:
        bad.append("kickoff keys are " + repr(sorted(k)) + ", want exactly ['resolved_models', 'session_model']")
    if k.get("session_model") is not None:
        bad.append("kickoff.session_model must stay null in blank boilerplate (a value here is an invented default): " + repr(k.get("session_model")))
    rm = k.get("resolved_models")
    if not isinstance(rm, dict):
        bad.append("kickoff.resolved_models is not an object")
    else:
        if sorted(rm) != ["code", "context", "plan", "route"]:
            bad.append("resolved_models keys are " + repr(sorted(rm)) + ", want exactly ['code', 'context', 'plan', 'route']")
        nn = [x for x in rm if rm[x] is not None]
        if nn:
            bad.append("resolved_models values must all be null in blank boilerplate: " + ", ".join(nn))
    if isinstance(old.get("kickoff"), dict):
        for key, val in old["kickoff"].items():
            if key not in k:
                bad.append("kickoff." + key + " removed")
            elif k[key] != val:
                bad.append("kickoff." + key + " changed")
if bad:
    print("; ".join(bad)); sys.exit(1)
CARVEPY
  # The templates/PLAN.md carve rides the SAME convention: SCOPE, not
  # absolution. C02 (AC1, commit 532ec2ba5, DECISIONS D7) adds exactly ONE
  # final `## Open questions` section — the plan-file home the boards Batched
  # question protocol cites — riding directly after `## Risks / assumptions`,
  # plus the final-newline fix the landing carried. The modulo law is this
  # arm's teeth: strip the ONE sanctioned section and the rest must equal the
  # base byte-for-byte (trailing-newline-normalized, since the newline fix is
  # sanctioned); the position belts (last section, previous heading = Risks)
  # catch a moved section even where the cut would be byte-neutral; the
  # line-shape tokens re-check the protocol shape N14 pins, so a hollowed-out
  # section cannot ride the carve either. An unsanctioned edit anywhere else
  # in the boilerplate still reddens, exactly as the freeze intended.
  python3 - ".agents/plans/templates/PLAN.md" "$BASE" <<'PLANPY' \
    || fail "i5[cf-254 C02 AC1]: the carved .agents/plans/templates/PLAN.md violates the sanctioned Open-questions addition (reason above) — AC1 adds exactly ONE final '## Open questions' section after '## Risks / assumptions' and changes NO other byte; new minus that section must equal $BASE verbatim (modulo the sanctioned final-newline fix)"
import difflib, re, subprocess, sys
path, base = sys.argv[1], sys.argv[2]
shown = subprocess.run(["git", "show", base + ":" + path], capture_output=True, text=True)
if shown.returncode != 0:
    print("base has no " + path + " to compare against"); sys.exit(1)
old = shown.stdout
with open(path, encoding="utf8") as fh:
    new = fh.read()
bad = []
heads = [m0.start() for m0 in re.finditer(r"(?m)^## Open questions[ \t]*$", new)]
if len(heads) != 1:
    bad.append(f"'## Open questions' heading occurs {len(heads)}x, want exactly once — the carve exists for the ONE AC1 section (0 = the sanctioned addition vanished, 2+ = it was copied)")
else:
    m0 = re.match(r"(?ms)^## Open questions[^\n]*\n.*?(?=^## |\Z)", new[heads[0]:])
    sec = m0.group(0)
    after = new[heads[0] + len(sec):]
    if re.search(r"(?m)^## ", after):
        bad.append("a heading sits AFTER the Open questions section — AC1 rides it at the file foot, after '## Risks / assumptions'")
    if not new.endswith("\n"):
        bad.append("the file lost its final newline — the C02 landing carried the newline fix and the carve sanctioned it")
    for tok in ("Q<n>", "best-guess", "impact"):
        if tok not in sec:
            bad.append("the sanctioned section lost the protocol line-shape token " + repr(tok) + " (the boards Batched question protocol shape N14 pins)")
    prev = re.findall(r"(?m)^## .*", new[:heads[0]])
    if not prev or not prev[-1].startswith("## Risks"):
        bad.append("the heading before '## Open questions' is " + (repr(prev[-1]) if prev else "<none>") + ", want '## Risks / assumptions'")
    rest = new[:heads[0]] + after
    if rest.rstrip("\n") != old.rstrip("\n"):
        hunks = [l for l in difflib.unified_diff(old.splitlines(), rest.splitlines(), lineterm="", n=0)
                 if l.startswith(("@@", "+", "-")) and not l.startswith(("+++", "---"))]
        bad.append("bytes OUTSIDE the sanctioned section changed vs " + base + " (first diff: " + (hunks[0] if hunks else "?") + ")")
if bad:
    print("; ".join(bad)); sys.exit(1)
PLANPY
  ok "i5-carve: templates/PLAN.md equals its base modulo exactly one final '## Open questions' section riding after '## Risks / assumptions', shape tokens intact, final newline present"
  ok "i5: freeze set byte-unchanged vs $BASE (worktree included) except the agents-sync SKILL.md pair + references trio carve, the cf-178 C04 templates/STATE.json carve, the cf-254 C02 templates/PLAN.md carve and the AD-273 C01 templates/QUESTIONS.md carve — fuser pairs, carve-excluded agents-sync internals, the remaining templates files; gates/commands/AGENTS/rules/models left at the cf-58/cf-75 re-pins; the STATE.json carve re-checked against the AC5 SHAPE (kickoff exactly {session_model:null, resolved_models:{route,plan,code,context} all null}) and both key-set directions, so a kickoff:null base cannot make the legs vacuous"
fi

# --- i6: regeneration contract (AC6) --------------------------------------------
if want i6; then
  # (c) pair-carry first: this is the component red before C01 — the ticket's
  # delta must be present in the generated mirrors, not just the sources
  # ("sources + generated committed together" pins the whole pair, and
  # hand-edited generated copies are caught below by the sync check).
  grep -qF 'metadata.openchamber.work' "$KICK_GEN" \
    || fail "i6: the generated kickoff mirror does not yet carry the authority contract (red before C01 — sources+generated must land together)"
  grep -qF 'doneAt' "$RC_GEN" || fail "i6: generated role-coord lacks the done-write contract"
  grep -qiF 'in-work' "$RC_GEN" || fail "i6: generated role-coord lacks the in-work mark wiring"
  grep -qiF 'in-work' "$BOARD_GEN" || fail "i6: the generated boards mirror lacks the citation line"
  for f in "${CF_GEN[@]}"; do
    grep -qF "$SHELL_GET" "$f" && grep -qF "$SHELL_PATCH" "$f" \
      || fail "i6[C03]: generated $f does not carry the two scoped shell grants (four-family pair-carry — red before C03)"
  done
  # (b) pair sync (offline): the mirrors equal their sources modulo rulesync's
  # deterministic re-serialization.
  for p in "$KICK_SRC|$KICK_GEN|skill" "$RC_SRC|$RC_GEN|skill" "$BOARD_SRC|$BOARD_GEN|skill" \
           "${CF_SRC[0]}|${CF_GEN[0]}|agent" "${CF_SRC[1]}|${CF_GEN[1]}|agent" \
           "${CF_SRC[2]}|${CF_GEN[2]}|agent" "${CF_SRC[3]}|${CF_GEN[3]}|agent"; do
    IFS='|' read -r s g k <<<"$p"
    python3 "$TMP/pairsync.py" "$s" "$g" "$k" || fail "i6: source/generated pair out of sync for $s ($k) — regenerate, never hand-edit .opencode/"
  done
  # (a) the live generator gate, skip-with-warning where unresolvable.
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "i6: rulesync not resolvable here (PATH or npx cache) — generate-idempotence + --check skipped with warning (c7/t14 precedent)"
    ok "i6: pair-carry + pair-sync green offline; generator gate skipped with warning (via the ladder finding no rulesync)"
  else
    timeout 180 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "i6: rulesync generate --check is not clean — committed generated surfaces are stale against the sources"; }
    timeout 180 $RS generate >/dev/null 2>&1 || fail "i6: first rulesync generate failed"
    snap_before=$(git status --porcelain)
    timeout 180 $RS generate >/dev/null 2>&1 || fail "i6: second rulesync generate failed"
    snap_after=$(git status --porcelain)
    [ "$snap_before" = "$snap_after" ] || fail "i6: the second rulesync generate is not a no-op (sources and generated have drifted)"
    ok "i6: pair-carry + pair-sync + generate --check clean and the second generate is a no-op (via $RS)"
  fi
fi

# --- i7: role-coord contract edits — C03 Git section + C05 stage gate -----------
# Pins the chunk-owned SKILL.md passages (source + mirror): the Git section
# (coord commits per chunk, may merge main INTO the work branch, -pr pushes
# only per pipeline-push-pr, -local/alias never push), the alias-convention
# line, the removal of the stale "coord has no shell" claim, and the C05
# Stage-gate bullet that CITES the boards stage map instead of restating it
# (the D1 single-authority pattern). Red before C03/C05 — the passages do
# not exist yet; every red names the missing passage.
if want i7; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "i7: $f missing"
    grep -qiE '^#{1,6}[[:space:]].*Git' "$f" \
      || fail "i7[C03]: $f has no Git section — coord commits the subagents' work per chunk (red before C03)"
    python3 "$TMP/win.py" --ci "$f" 700 'git' 'commit' 'merge' 'main' 'push' \
      || fail "i7[C03]: $f's Git passage does not carry the full C03 shape (commit per chunk; may merge main INTO the work branch; -pr pushes only per pipeline-push-pr; -local/alias never push)"
    python3 "$TMP/win.py" --ci "$f" 300 'pipeline-push-pr' 'push' \
      || fail "i7[C03]: $f does not route -pr pushes through the pipeline-push-pr authority"
    python3 "$TMP/win.py" --ci "$f" 500 'alias' 'local' \
      || fail "i7[C03]: $f lacks the alias-convention line (plain coord names are aliases of their -local variants; a variant change lands on the alias in the same commit)"
    if grep -qiE 'coord (is|has) (shell-less|no shell)|no shell (access|grants?) (for|on) coord' "$f"; then
      fail "i7[C03]: $f still claims coord is shell-less — the hard-rule wording is stale (C03 fixes it: git-only shell; the never-plan/investigate/implement rules stand)"
    fi
    python3 "$TMP/win.py" --ci "$f" 500 'stage gate' 'lifecycle' 'boards' \
      || fail "i7[C05]: $f lacks the Stage-gate (board runs) bullet citing the boards stage map (red before C05)"
    if python3 "$TMP/win.py" --ci "$f" 900 'stage gate' 'pre research' 'post research' 'single session' 'deploy'; then
      fail "i7[C05]: $f RESTATES the stage map — the boards skill is the single authority; the coord bullet cites it, one paragraph, never duplicates the table (the D1 pattern)"
    fi
  done
  ok "i7: role-coord carries the Git section, the alias convention, the corrected shell posture, and a citation-only Stage-gate bullet (source + mirror)"
fi

# --- i8: cf-90 C03 work-complete cleanup step (designed red before C03 dev) -----
# The new coord step AFTER the step-9 report, pinned on the RC pair (source +
# mirror). Content-based landing is the whole point: squash-merged branches
# stay "awful" in ancestry while their code is in main, so the recipe is a
# changed-paths diff — `git branch --merged` is explicitly NOT the gate
# (batched-round refinement, DECISIONS). Landed: warm → session_move home →
# worktree_remove → branch delete — but the sequence runs ONLY as the
# explicit-owner-requested leg; the default is STAY in the ticket worktree
# (cf-126 C05 / D33 INVERSION, superseding the move-home-anyway default the
# bullet used to carry). Not landed: ask ONCE, default KEEP, never force. The
# -deploy variant closes only its OWN worktree.
if want i8; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "i8: $f missing (harness fault)"
    grep -qiE 'work-complete cleanup' "$f" \
      || fail "i8[C03 AC2]: $f has no work-complete cleanup step (red before C03 dev)"
    grep -qF 'merge-base' "$f" && grep -qF 'name-only' "$f" \
      || fail "i8[C03 AC2]: $f lacks the content-based landed check recipe (merge-base + changed-paths \`--name-only\` diff vs main)"
    python3 "$TMP/win.py" --ci "$f" 1200 'branch --merged' 'not the gate' \
      || fail "i8[C03 AC2]: $f never rejects ancestry as the landing gate — \`git branch --merged main\` NOT being the gate is the ruled shape (squash landings count)"
    # cf-126 C05 (D33) RE-PIN: the sequence stays pinned warm-first but the
    # DEFAULT inverts — the closing session STAYS in the ticket worktree and
    # the warm → session_move-home → worktree_remove → branch-delete run is
    # the explicit-owner-requested leg only. DESIGNED RED: pre-C05 the
    # bullet carries no stay/owner-request pairing near the sequence, so the
    # window reddens.
    python3 "$TMP/win.py" --ci "$f" 2000 'landed' 'stay' 'owner' 'request' 'warm' 'worktree_remove' \
      || fail "i8[C05 AC5, D33]: $f's landed bullet is not the conditional sequence — STAY in the ticket worktree as the default with the warm → session_move-home → worktree_remove → branch-delete run retained ONLY as the explicit-owner-requested leg (warm-first cited not restated; move before removal) (red until C05 dev inverts the default)"
    grep -qF 'origin_dir' "$f" \
      || fail "i8[C03 AC2]: $f never names STATE.json kickoff.origin_dir as the session_move-home destination"
    # cf-126 C05 (D33) RE-PIN: the destination grant stays but becomes
    # QUALIFIED — origin_dir is the only SANCTIONED move-home destination
    # and reaching it requires the owner request (the D30 landing fact).
    # DESIGNED RED: pre-C05 'sanctioned' sits thousands of chars from any
    # origin_dir mention; the pairing window cannot close.
    python3 "$TMP/win.py" --ci "$f" 1200 'origin_dir' 'sanctioned' \
      || fail "i8[C05 AC5]: $f never qualifies kickoff.origin_dir as the sanctioned move-home destination (grant kept, qualified; red until C05 dev)"
    # Step-0's origin sentence carries the same qualifier (AC5): if the
    # 'moves the session home' claim survives at all, owner-request wording
    # must sit inside the same sentence region — an unqualified leftover is
    # the superseded default restated. DESIGNED RED: pre-C05 step 0 states
    # the move unconditionally.
    python3 - "$f" <<'PY' || fail "i8[C05 AC5]: $f step-0 origin sentence still states an unqualified move-home (the D33 qualifier is missing)"
import sys
t = open(sys.argv[1]).read().lower()
anchor = "moves the session home"
i = t.find(anchor)
if i >= 0:
    seg = t[max(0, i - 400):i + 400]
    if "owner" not in seg:
        sys.exit(1)
PY
    python3 "$TMP/win.py" --ci "$f" 1200 'once' 'default keep' 'never force' \
      || fail "i8[C03 AC2]: the not-landed path is missing — ask ONCE whether to delete, default KEEP, obey never force"
    # cf-126 C05 (D33): the NOT-landed ask-ONCE law is KEPT, but the
    # move-home-either-way tail is dropped — the superseded 'either way'
    # unconditional-move sentence must not survive the inversion. DESIGNED
    # RED: pre-C05 the tail is present.
    if grep -qF 'either way' "$f"; then
      fail "i8[C05 AC5, D33]: $f still carries the move-home 'either way' tail — the inversion drops it (the session stays in the worktree unless the owner requests the move)"
    fi
    python3 "$TMP/win.py" --ci "$f" 700 'deploy' 'own worktree' \
      || fail "i8[C03 AC2]: the split is not stated — the -deploy variant closes its OWN worktree; this step owns the ticket run's surfaces (branch stays coord-owned, landing-gated)"
    python3 "$TMP/win.py" --ci "$f" 900 'worktree_remove' 'session_move' 'opencode tool' \
      || fail "i8[C03 Tasks]: the hard-rule sentence was not widened — the scoped worktree_remove + session_move-home use must ride inside the never-any-other-opencode-tool containment, not beside it"
  done
  # Fabricated-drift controls (C05 AC5): (1) a restored UNCONDITIONAL
  # move-home default (stay/owner-request wording stripped from the landed
  # bullet) must redden the conditional-sequence window — proving the pin
  # keys the inversion, not just the words; (2) a deleted session_move grant
  # must redden the containment window.
  python3 - "$RC_SRC" "$TMP/i8-uncond.md" <<'PY' || fail "i8 control: could not fabricate the unconditional copy (anchor missing — live pin vacuous)"
import sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src, encoding="utf-8").read()
i = t.find("Landed")
if i < 0:
    sys.exit(1)
head, body = t[:i], t[i:]
for tok in ("stays", "owner", "request"):
    body = body.replace(tok, "XXXX")
open(dst, "w", encoding="utf-8").write(head + body)
PY
  if python3 "$TMP/win.py" --ci "$TMP/i8-uncond.md" 2000 'landed' 'stay' 'owner' 'request' 'warm' 'worktree_remove' >/dev/null 2>&1; then
    fail "i8 control: the unconditional-restored copy still passed the conditional-sequence pin — the D33 inversion is not enforced"
  fi
  sed 's/session_move/XXXXmove/g' "$RC_SRC" >"$TMP/i8-nodest.md"
  if python3 "$TMP/win.py" --ci "$TMP/i8-nodest.md" 900 'worktree_remove' 'session_move' 'opencode tool' >/dev/null 2>&1; then
    fail "i8 control: the deleted-grant copy still passed the containment pin — the grant containment is not enforced"
  fi
  ok "i8[C03 AC2 + C05 AC5]: RC pair carries the work-complete cleanup step — content-based landed check (ancestry rejected), the CONDITIONAL landed sequence (STAY default + owner-requested warm → session_move-home → worktree_remove → delete), the qualified sanctioned destination (step-0 sentence included), ask-once-default-keep not-landed path with the 'either way' tail dropped, deploy-surface split, the widened opencode-tool containment; both drift mutants redden"
fi

# --- i9: cf-124 C05 — the in-work mark is keyed on the CAPTURED sessionID ------
# D15 gates `Session Rename`, so `pipeline-role-coord` step 0 must stop claiming
# the mark is "unconditional in both coordinator variants" — it now runs on every
# sessionID the run ACTUALLY captured (new run AND resume re-capture), and a run
# that skipped the rename has no id and writes no mark. Asserts the captured-id
# keying (coord_session + null + skipped) AND the removal of the unconditional
# claim, so nobody re-ships it; source and mirror. Designed red before C05 dev.
if want i9; then
  # Satisfiability + non-vacuity FIRST: a fabricated re-cut that names the
  # captured-id keying with the null/skip record shape must read clean; the
  # bare 'unconditional' claim is what the arm rejects.
  python3 - "$TMP/i9-compliant.md" "$TMP/i9-oldclaim.md" <<'PY'
import sys
open(sys.argv[1], "w").write(
    "- **In-work mark** — runs on every sessionID this run actually captured (new run AND resume re-capture). "
    "A run that skipped `Session Rename` has no id: `kickoff.coord_session: null` with reason "
    "`session-rename-skipped`, and no mark is written.\n")
open(sys.argv[2], "w").write(
    "- **In-work mark** — perform the kickoff in-work mark (unconditional in both coordinator variants).\n")
PY
  python3 "$TMP/win.py" --ci "$TMP/i9-compliant.md" 800 'coord_session' 'null' 'skipped' >/dev/null 2>&1 \
    || fail "i9 control: the fabricated COMPLIANT captured-id wording failed the window — the pin is unsatisfiable by the C05 re-cut (harness fault)"
  if ! grep -qF 'unconditional in both coordinator variants' "$TMP/i9-oldclaim.md"; then
    fail "i9 control: the fabricated old-claim copy lost the unconditional phrase — the negative control is inert (harness fault)"
  fi
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "i9: $f missing (harness fault)"
    grep -qF 'unconditional in both coordinator variants' "$f" \
      && fail "i9[cf-124 C05 AC6]: $f still claims the in-work mark is 'unconditional in both coordinator variants' — with Session Rename gated, a rename-skipped run has no sessionID and writes no mark (C05 re-cuts step 0; the phrase is the defect)"
    python3 "$TMP/win.py" --ci "$f" 800 'coord_session' 'null' 'skipped' \
      || fail "i9[cf-124 C05 AC6]: $f does not key the in-work mark on the captured sessionID (coord_session + null + skipped in one span — a rename-skipped run records coord_session null and writes no mark; designed red before C05 dev)"
  done
  ok "i9[cf-124 C05 AC6]: the role-coord mark sentence is keyed on the captured sessionID (coord_session null + skipped) and the 'unconditional in both coordinator variants' claim is gone — source and mirror; a compliant re-cut reads clean and the bare unconditional claim is rejected"
fi

printf 'PASS: coord-inwork surface checks (%d ok)\n' "$checks"
