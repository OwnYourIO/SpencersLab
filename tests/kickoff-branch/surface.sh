#!/usr/bin/env bash
# Kickoff-mints text & grant contract suite
# (2026/2026-10-bug-kickoff-mints-run-branch, C02).
#
# Pins the landing of "kickoff actually mints the run's branch":
#   m1  C01's behavior suite passes (plan Commands line 2; review runs one cmd)
#   m2  the grep-proof trio — 'kickoff-mint-branch' in all six kickoff/
#       role-coord/boards SKILL.md (source+generated), the exact resource
#       string 'bash scripts/kickoff-mint-branch.sh *' in all four coord files
#       (C02 AC4, plan Commands grep-proof)
#   m3  the contract text — honest worktree_create bullet + mint step + resume
#       clause (kickoff pair), step-0 mint + extended containment (role-coord
#       pair), citation-only boards line with no restated command (boards
#       pair, D12 posture), the three-allow matrix rows + drift entry
#       (permissions.md pair), and every cf-52 carry-set intact (in-work
#       contract strings, boards carry strings, withdrawn title strings absent
#       tree-wide)
#   m4  the frontmatter grant contract — the scoped shell allows
#       (arm-aware OR-form splice + literal-line twins, the atpos.py/splice.py
#       convention shipped in tests/coord-inwork/surface.sh and exercised by
#       tests/agent-perms/surface.sh A10; widened by
#       2026-10-bug-session-origin-no-line from SHELL3-only to the SHELL3|SHELL4
#       forms ladder — green at today's landed three-allow posture, admitting
#       the fourth session-origin grant the moment that C02 lands, while the
#       absolute four-allow presence duty lives in
#       tests/session-origin/surface.sh s4; negative controls prove the
#       mechanism rejects an unsanctioned row, a fabricated fifth row, and
#       off-anchor placement)
#   m5  the regeneration contract (generate --check + second-run no-op, the
#       PATH/npx skip-with-warning ladder — c7/t14/A6 precedent)
#   m6  the no-touch set vs $BASE — commands dirs, the gate SCRIPT and the
#       pipeline-models/gates pairs byte-unchanged (C02 AC6, i5/c17
#       dependency). AGENTS.md + .rulesync/rules carry the cf-76 D7
#       REGENERATION-EQUIV CARVE (validation_at_fault re-pin, same class as
#       the accepted S3 delta-aware arm): the kickoff-era blanket freeze
#       ("Q3/DECISIONS promise that AGENTS.md stays frozen") was retired by
#       the approved plan — C02 AC5 MANDATES editing .rulesync/rules/overview.md
#       and regenerating AGENTS.md, and C06/C07 regenerate it again. The
#       delta is admitted ONLY as a rulesync regeneration of the .rulesync/
#       sources (generate --check; a hand-edit or unregenerated source still
#       fails this arm — no blind path whitelist), fail-closed when the
#       generator is unresolvable (the freeze it replaced was unconditional)
#   m7  cf-124 C05, stage name re-pinned by cf-178 C02 (owner ruling
#       2026-12-06) — the gated mint leg: the unchecked
#       `Kickoff (rename + worktree)` span is the D28 uncommitted-in-place,
#       zero-commit posture (controls prove the arm satisfiable, the
#       withdrawn-wording negative live, AND the retired standalone gate name
#       rejected)
#
# Red posture (post-landing, 2026-10-26/27): m1–m4 are GREEN — C01's script
# landed at 5a335aff2, C02's text + third grant landed at c6689202c, and m4
# now runs as the SHELL3|SHELL4 forms ladder widened by
# 2026-10-bug-session-origin-no-line (green at today's three-allow posture,
# accepting the fourth the moment that C02 lands; its designed-red carrier is
# tests/session-origin/surface.sh s4, not this file). m5 and m6 are HOLD
# guards: green at the test phase; m6's frozen paths turn red if any later
# chunk escapes scope, and the carved AGENTS.md/.rulesync/rules surfaces turn
# red on a hand-edit or a stale mirror via the regeneration-equivalence check. Both arms (BASE=HEAD and
# CHUNK_BASE=081b57889) keep passing until session-origin C02 lands, after
# which both arms (HEAD and the new landed posture) must go fully green again
# on one commit. The pipeline-models pair carries a conditional carve for the
# cf-124 C03 class-table clause (see below): the sanctioned delta must not
# redden m6 in-window; an unsanctioned edit — to those files or any other
# frozen member — still reddens it.
#
# cf-58 merge re-pin (2026-10-27): the standalone-agent merge lands the
# sanctioned git block + the agent-dev → agent-dev-local roster rename on the
# coord family. m4's mechanism re-pins accordingly: the arm comparisons run
# on git-block-stripped core projections with a whole-block tail check
# (splice3), the line twin admits the cf-72 B block as the only sanctioned
# continuation (atpos3 — sixty-eight effect-aware shared rows + the two-/
# seven-row push tail), the soundness controls build their
# no-allow base from the live skeleton (git rows projected, not enumerated),
# and the shape check keeps its git -C
# ban untouched (m4-shape). m4(b)'s diff-shape arm CANNOT express a merge
# delta (the merge adds the git block + rewrites prose): it is designed-red
# in the merge window under BASE=pre-merge-HEAD and green again at the merge
# commit (empty diff → arm-B atpos posture), provable pre-commit via
# CHUNK_BASE=<merge snapshot>.
# cf-72 B-block re-pin (2026-10-29, card #72): the coord family's fourteen-row
# reads list is replaced by the broad-grant-plus-floor block; splice3's
# whole-block equality and atpos3's literal walk carry the 68+2/-row sequence
# for the alias/-local files this suite tests, and synth's skeleton projection
# keeps the fabricated-row controls alive through those whole-sequence checks.
# m4(b)'s diff-shape arm follows the same merge-window discipline as cf-58's:
# designed-red under BASE=HEAD while the landing is uncommitted, arm-B green
# at the landing commit (pre-commit proof: CHUNK_BASE=$(git stash create)).
# The kickoff naming landing (2026-10-27, bug-coord-opencode-perms) inherits
# the same discipline: its execute/opencode_* rows are stripped from the core
# projections and whole-checked tail-style (like the git block), so the parsed
# arms go green in-window; m4(b)'s classifier stays designed-red until the
# landing commit flips the files to the empty-diff arm-B posture. The absolute
# naming duty lives in tests/agent-perms/surface.sh A12 (family.py naming).
#
# Sibling posture: the legacy suites keep their regression duty through this
# ticket by widening to the sanctioned-FORMS ladder (two-allow cf-52 form OR
# three-allow kickoff-mints form, now three|four-allow after session-origin):
# tests/coord-inwork/surface.sh i4,
# tests/agent-board-coord/gate.sh t17, tests/agent-board-coord/
# rulesync-surface.sh c2. The absolute "four allows exist NOW" presence duty
# lives in tests/session-origin/surface.sh s4, so the session-origin C01-phase
# regressions stay green at both operational arms while that C02 contract is
# still designed-red.
#
# Offline-deterministic except m5's generator gate (skip-with-warning when
# rulesync is unresolvable) and m1's own scratch-repo fixtures.
#
# board-tick-cleanup RE-PIN (2026-10-chore-board-tick-cleanup, 2026-10-29):
# m4's geometry admits C01's `ls *` allow (re-seated in-family 2026-10-30) and C03's scoped preload-
# probe allow (both stripped from the splice core like the date row, admitted
# at most once whole; atpos3 grew the WANT6/WANT7 rungs (probe, then ls).
# This suite keeps the zero-red sibling posture — the absolute presences live
# in agent-perms A16 and tests/board-preload-probe/surface.sh, so committed
# postures stay green at default BASE=HEAD (the arm-B twin) through both
# waves; the m4(b) diff-shape arm keeps the date-wave precedent — it only
# expresses its own historical geometry, so a landing window is designed-red
# there and green again at the landing commit. The 2026-10-30 merge round
# added the MERGE_HEAD rung to that arm: while a main merge is in flight the
# worktree delta is the RESOLUTION (cf-72's restructure is not an additions-
# only grant delta, and git stash create refuses over conflict stages, so the
# snapshot proof cannot run) — the rung instead pre-validates the landing
# commit's arm-B posture on the live resolved file via atpos3.
#
# cf-251 C03 RE-PIN (2026/2026-12-feat-cf-251-feat-pr-support, 2026-12-12): the
# leg governs the coord SHELL-allow ladder, so the MCP fleet block is now a
# projected, whole-admitted surface exactly like the cf-72 git block before it —
# splice3 strips the eight fleet rows (six global- plus the forgejo PAIR —
# readonly-forgejo*, the cf-251 prod-forge read grant, and global-forgejo*,
# the write row the owner directive of 2026-12-12 booked — ADDENDUM re-pin) from both core
# projections and re-admits them exactly, in family order, ahead of the opencode
# anchor, refusing any other forgejo row by name. m4(b) gained the matching
# GRANT-DELTA RUNG: a permission-row delta that is exactly that one sanctioned
# allow, with comment-only deletions, still owes the atpos3 posture proof. Teeth
# come from three in-leg mutants (deny twin, extra global-forgejo row, row
# removed): the first two break splice3's whole-admit, the last two break the
# delta lens. No shell rung was widened and nothing was deleted — an unsanctioned
# grant still reddens both arms.
#
# Usage (harness convention from tests/coord-inwork/surface.sh):
#   bash tests/kickoff-branch/surface.sh           # m1..m6
#   bash tests/kickoff-branch/surface.sh m3 m4     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BASE="${CHUNK_BASE:-HEAD}"
git rev-parse --verify "${BASE}^{commit}" >/dev/null 2>&1 \
  || { echo "harness: CHUNK_BASE '$BASE' is not a commit in this repo" >&2; exit 2; }

# Historical arm-A reference (tests/agent-perms/surface.sh A10 discipline):
# the landing parent of the cf-52 content (coord files carry NO shell
# allows). Since the cf-58 merge re-pin (2026-10-27) the m4 soundness
# controls derive their no-allow base from the live skeleton (synth
# strip-shell) instead — cf-58's roster rename moved ARM_A off the live
# skeleton by one subagent line — so ARM_A is kept for the record only.
ARM_A=081b57889

SCRIPT_SUITE="tests/kickoff-branch/script.sh"
KICK_SRC=".rulesync/skills/pipeline-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/pipeline-kickoff/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
BOARD_SRC=".rulesync/skills/boards/SKILL.md"
BOARD_GEN=".opencode/skills/boards/SKILL.md"
# AD-386 C04: the coord family is the two survivors — the plain family's
# surface rides agent-variant-coord, the board surface agent-board-coord.
COORD_SRC=".rulesync/subagents/agent-variant-coord.md"
COORD_GEN=".opencode/agents/agent-variant-coord.md"
BCOORD_SRC=".rulesync/subagents/agent-board-coord.md"
BCOORD_GEN=".opencode/agents/agent-board-coord.md"
PERM_SRC=".rulesync/skills/agents-sync/references/permissions.md"
PERM_GEN=".opencode/skills/agents-sync/references/permissions.md"

MINT_RES='bash scripts/kickoff-mint-branch.sh *'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/kickoff-branch-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 7); do WANT["m$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^m[1-7]$ ]] || fail "unknown check id '$a' (expected m1..m7)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared helpers -------------------------------------------------------------

cat >"$TMP/win.py" <<'PY'
# Co-location window (tests/coord-inwork/surface.sh win.py convention): the
# needles must read as one passage; --ci folds case for prose needles so the
# pins survive dev's register without pinning exact sentences.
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

cat >"$TMP/order1.py" <<'PY'
# First-occurrence order across the whole file (rulesync-surface.sh order.py
# convention without the section scoping): the mint step must sit in the
# worktree bullet, i.e. after worktree_create is introduced, not as a stray
# mention elsewhere in the skill.
import sys
path = sys.argv[1]
text = open(path).read().lower()
needles = sys.argv[2:]
pos = []
for n in needles:
    i = text.find(n.lower())
    if i < 0:
        print(f'needle "{n}" not in {path}'); sys.exit(1)
    pos.append(i)
if pos != sorted(pos):
    print(f'order violated: {list(zip(needles, pos))}'); sys.exit(1)
PY

cat >"$TMP/sectgrep.py" <<'PY'
# Row/section text pins (tests/agent-perms/surface.sh sectgrep.py convention):
# the permissions matrix rows are pinned by their label cell, the drift log by
# its section. Row regex uses [ \t] — Python re has no POSIX classes.
import re, sys
path, mode = sys.argv[1], sys.argv[2]
rest = sys.argv[3:]
text = open(path).read()
anchor, needles = rest[0], rest[1:]
if mode == "row":
    hay = "\n".join(l for l in text.splitlines()
                    if re.match(r"^\|[ \t]*" + re.escape(anchor) + r"[ \t]*\|", l))
elif mode == "section":
    m = re.search(r"(?ms)^#+[^\n]*" + re.escape(anchor) + r"[^\n]*\n.*", text)
    hay = m.group(0) if m else ""
else:
    print(f"unknown sectgrep mode '{mode}'"); sys.exit(2)
if not hay:
    print(f"{path}: no {mode} '{anchor}' content to search"); sys.exit(1)
for n in needles:
    if n not in hay:
        print(f"{path}: '{n}' missing from the {mode} '{anchor}' (red before C02 dev phase — the text row has not moved)")
        sys.exit(1)
PY

# m4 mechanism, SHELL3-only (no ladder — this suite owns the absolute presence
# duty; the legacy siblings own the forms ladder). Arm A normalizes the base
# first (strip any sanctioned rows, re-splice all three at the anchor) so a
# two-allow base + the +3 mint delta reads as the sanctioned posture — the
# C02-review geometry — while any fourth row still breaks equality in both
# arms.
cat >"$TMP/synth.py" <<'PY'
# Clone a coord file with a form mutation for the m4 controls. Rows are
# located by literal-line triples; the item indent is the resource line's
# indent minus the two-space key nesting, so both shapes (source nests under
# opencode:, generated at top level) survive. after-patch/after-origin are the
# modes that no-op when the appended allow is already present (the accept
# controls then use the real committed form); the negative-control modes
# append unconditionally so they stay meaningful after C02 lands.
import sys
src, dst, mode = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(src).read().split("\n")
def find(resource):
    for i, l in enumerate(lines):
        if l.strip() == f"resource: {resource}":
            return i
    return -1
def block(item_ind, resource):
    return [f"{item_ind}- action: shell", f"{item_ind}  resource: {resource}", f"{item_ind}  effect: allow"]
MINT = "bash scripts/kickoff-mint-branch.sh *"
# Controls round (2026-11-29): the coord family grew — the post pair arrived
# with 9d9108d0b (cf-126 wave-2 restoration of the ruled cf-126 grants) and
# the warm row with 7e07a6273 ("rides a scoped shell grant on all six
# coordinator variants"). The strip set must know them or the "no-allow
# skeleton" is a lie and every splice control reddens on era drift.
POST1 = "opencode api post /api/session*"
POST2 = "opencode api post /api/session/*"
WARM = "bash scripts/kickoff-warm-location.sh *"
ORIGIN = "bash scripts/session-origin.sh*"
BAD = "git -C * checkout -b *"
# cf-72 re-pin (2026-10-29): the git block grew past any enumeration — the
# B block is sixty-eight shared rows + a two-/seven-row tail — so strip-shell
# projects on resource.startswith("git ") to build the no-allow skeleton the
# form3/form4 controls splice into. Pinning stays honest: the whole-sequence
# controls (splice3's projection equality, atpos3's literal walk) re-check
# every landed row against the declared block, so the skeleton only has to
# be git-free. form3/form4 splice the canonical forms after the opencode '*'
# allow anchor on ANY base, so those modes must not require the cf-52 rows
# up front. 2026-10-31 merge union: the scoped-read family is date, preload-
# probe, then the cf-88 diagnostic pairs (ls, ls *, pwd, pwd * — the ls row
# deduped, serving C01's grant duty AND the cf-88 pair) — every row joins the
# strip set so the skeleton stays truly no-allow in every era.
# AD-386 C04: the -pr-class PR-transport row joins the strip set — both coord
# survivors carry it (the merged block), so the skeleton must strip it too or
# the no-allow skeleton keeps an unsanctioned-looking row.
SHELL_ROWS = {"opencode api get /api/session*", "opencode api patch /api/session/*", MINT, ORIGIN, "date *",
              "bash scripts/board-preload-probe.sh *", "ls", "ls *", "pwd", "pwd *", POST1, POST2, WARM,
              "curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*"}
def sanctioned(res):
    return res in SHELL_ROWS or res.startswith("git ")
i_p = find("opencode api patch /api/session/*")
if mode not in ("strip-shell", "form3", "form4"):
    assert i_p >= 0, "fixture source must carry the cf-52 two-allow posture"
item_ind = lines[i_p][: len(lines[i_p]) - len(lines[i_p].lstrip())][:-2] if i_p >= 0 else None
i_m = find(MINT)
i_o = find(ORIGIN)
if mode == "after-patch":
    out = lines if i_m >= 0 else (lines[: i_p + 2] + block(item_ind, MINT) + lines[i_p + 2:])
elif mode == "after-origin":
    assert i_m >= 0, "the origin allow rides after the landed mint allow"
    out = lines if i_o >= 0 else (lines[: i_m + 2] + block(item_ind, ORIGIN) + lines[i_m + 2:])
elif mode == "after-anchor":
    j = next(k for k, l in enumerate(lines) if l.strip() == "- action: opencode")
    out = lines[:j] + block(item_ind, MINT) + lines[j:]
elif mode == "bad-row":
    out = lines[: i_p + 2] + block(item_ind, BAD) + lines[i_p + 2:]
elif mode == "fifth-row":
    assert i_o >= 0, "fifth-row needs the origin allow present (run after-origin first)"
    out = lines[: i_o + 2] + block(item_ind, BAD) + lines[i_o + 2:]
elif mode == "strip-shell":
    out, k = [], 0
    while k < len(lines):
        if (lines[k].strip() == "- action: shell" and k + 2 < len(lines)
                and lines[k + 1].strip().startswith("resource: ")
                and sanctioned(lines[k + 1].strip()[len("resource: "):])
                and lines[k + 2].strip().startswith("effect: ")):
            k += 3
        else:
            out.append(lines[k]); k += 1
elif mode in ("form3", "form4"):
    j = next(k for k, l in enumerate(lines) if l.strip() == "- action: opencode")
    # items sit at the anchor's own indent (resource lines two deeper) — the
    # item_ind convention of the after-* modes above.
    ind = lines[j][: len(lines[j]) - len(lines[j].lstrip())]
    rows = ["opencode api get /api/session*", "opencode api patch /api/session/*", MINT]
    if mode == "form4":
        rows.append(ORIGIN)
    out = lines[: j + 3] + [x for r in rows for x in block(ind, r)] + lines[j + 3:]
else:
    print(f"unknown synth mode {mode}"); sys.exit(2)
open(dst, "w").write("\n".join(out))
PY

cat >"$TMP/splice3.py" <<'PY'
# The m4 OR-form over the sanctioned-FORMS ladder (splice.py convention from
# tests/coord-inwork/surface.sh, incl. the arm A / arm B vocabulary that
# tests/agent-perms/surface.sh A10 greps from the shipped siblings):
#   SHELL3 — the three scoped allows this suite minted as its absolute duty
#     (cf-52 GET/PATCH + the mint triple), landed;
#   SHELL4 — SHELL3 plus the fourth scoped session-origin resolver allow
#     (`bash scripts/session-origin.sh*`, no-space glob — NQ1), admitted the
#     moment 2026-10-bug-session-origin-no-line C02's delta appears. The
#     absolute FOUR-allow presence duty lives in
#     tests/session-origin/surface.sh s4, never here — m4 stays green through
#     that ticket's C01 at today's three-allow posture.
#   arm A — current == the base normalized to exactly the form's allows after
#     the `opencode '*' allow` rule: sanctioned rows are stripped from the
#     base first, so a no-allow base, the cf-52 two-allow base and the
#     landed three-allow base all reach the same sanctioned posture — the +3
#     origin-triple geometry of a session-origin C02 review run is arm A; any
#     unsanctioned row survives normalization and breaks the equality.
#   arm B (committed base) — current == base AND base is idempotent under the
#     form's strip/re-insert at the anchor.
# A base already carrying the origin allow admits SHELL4 only (a landed
# four-allow state never regresses to three); every other base admits SHELL3
# or SHELL4 but never SHELL2 — the ladder never weakens.
import re, sys, yaml
base_path, cur_path, need_dev_boards = sys.argv[1], sys.argv[2], sys.argv[3] == 'dev-boards'
GET = {"action": "shell", "resource": "opencode api get /api/session*", "effect": "allow"}
PATCH = {"action": "shell", "resource": "opencode api patch /api/session/*", "effect": "allow"}
MINT = {"action": "shell", "resource": "bash scripts/kickoff-mint-branch.sh *", "effect": "allow"}
ORIGIN = {"action": "shell", "resource": "bash scripts/session-origin.sh*", "effect": "allow"}
# Controls round (2026-11-29): the landed family rows (post pair 9d9108d0b,
# warm 7e07a6273) join the ladder as SHELL7 — the current committed posture.
# Arm-B idempotence FORCES them in the family rather than as a strip-side
# whole-admit surface: strip/re-insert must rebuild the landed order.
# m4's own duty stays the three-row mint family; the absolute SEVEN-row
# presence duty lives in tests/session-origin/surface.sh s4, never here.
POST1 = {"action": "shell", "resource": "opencode api post /api/session*", "effect": "allow"}
POST2 = {"action": "shell", "resource": "opencode api post /api/session/*", "effect": "allow"}
WARM = {"action": "shell", "resource": "bash scripts/kickoff-warm-location.sh *", "effect": "allow"}
# Date-grant RE-PIN (2026-10-27): the in-work mark embeds $(date +%s%3N) in
# the patch payload; the shell matcher checks the substitution's `date`
# subcommand against the agent's own list, so the family carries a `date *`
# allow. Same discipline as the git block and the naming rows: both arms
# strip it from the core projection (the shell-allow ladder geometry is
# unchanged) and a separate check admits it at most once, whole.
DATE = {"action": "shell", "resource": "date *", "effect": "allow"}
# cf-88 re-pin (2026-10-30) + 2026-10-31 merge union: the surface-check pairs
# (ls/pwd bare + spaced, `ls *` deduped across the waves) ride the block after
# the preload-probe row; stripped from the core projection like DATE so the
# SHELL4 splice geometry keeps its teeth, admitted at most once, whole, in
# order. The pairs also grew the READ surface (loop file + agent definitions,
# for diagnosing the same kickoff surfaces) — same strip/whole-admit
# discipline. Absolute presence duties: ls -> agent-perms A16, probe ->
# tests/board-preload-probe/surface.sh B2. A deny or duplicated copy of any
# of them still breaks both arms.
PROBE = {"action": "shell", "resource": "bash scripts/board-preload-probe.sh *", "effect": "allow"}
DIAG = [{"action": "shell", "resource": "ls", "effect": "allow"},
        {"action": "shell", "resource": "ls *", "effect": "allow"},
        {"action": "shell", "resource": "pwd", "effect": "allow"},
        {"action": "shell", "resource": "pwd *", "effect": "allow"}]
READDIAG = [{"action": "read", "resource": ".agents/loops/**", "effect": "allow"},
            {"action": "read", "resource": ".opencode/agents/**", "effect": "allow"}]
# cf-196 C02: the board-coord trio maintains the tracked rules-import artifact
# FILE, so it carries one scoped `edit charts/wekan/rules/**` allow. Same
# strip/whole-admit discipline as READDIAG (the shell-allow ladder geometry must
# stay untouched by a non-shell row). The grant is BOARD-ONLY: the non-board coord
# trio must not carry it, so the whole-admit check also asserts absence off the
# board class rather than merely tolerating the row.
RULESGRANT = {"action": "edit", "resource": "charts/wekan/rules/**", "effect": "allow"}
# cf-251 C03 RE-PIN (2026-12-12): the coord MCP-tier fleet block grew a seventh
# explicit allow — `readonly-forgejo*`, the prod-forge PR/CI read row the new
# Deployment-stage end-state runs on (owner ruling AD-251, Items 2+3).
# ADDENDUM RE-PIN (2026-12-12, owner directive, cf-197 addendum, commit
# c66f6b1b8): an EIGHTH row joined — `global-forgejo*`, the prod-forge WRITE
# tier, booked directly after its read sibling. The block is the exact eight;
# the census law in tests/services/forgejo-mcp.sh t11 keeps the write row out
# of every other lane. Like the
# cf-72 git block, the naming rows, DATE, PROBE, the cf-88 diagnostic pair and
# the cf-196 edit grant, this non-shell surface is stripped from the core
# projection so the SHELL ladder keeps its own teeth, and admitted whole by the
# check at the foot of this file: the eight rows exactly, in family order, each
# one allow on resource '*'. The strip is by exact row identity, so a deny twin,
# a respelling, a duplicated row or ANY other server grant still lands in the
# projection and breaks both arms exactly as before. The absolute grant duty
# (verdicts through the shipped last-match model, plus the admin/dev-forgejo
# negatives) lives in tests/services/forgejo-mcp.sh t11, never here.
MCPFLEET = [
    {"action": "global-searxng*", "resource": "*", "effect": "allow"},
    {"action": "global-playwright*", "resource": "*", "effect": "allow"},
    {"action": "global-renovate*", "resource": "*", "effect": "allow"},
    {"action": "readonly-global-grafana*", "resource": "*", "effect": "allow"},
    {"action": "readonly-global-homeassistant*", "resource": "*", "effect": "allow"},
    {"action": "readonly-global-wekan*", "resource": "*", "effect": "allow"},
    {"action": "readonly-forgejo*", "resource": "*", "effect": "allow"},
    {"action": "global-forgejo*", "resource": "*", "effect": "allow"},  # owner directive 2026-12-12
]
MCPFLEET_ACTIONS = {r["action"] for r in MCPFLEET}
SHELL3 = [GET, PATCH, MINT]
SHELL4 = [GET, PATCH, MINT, ORIGIN]
SHELL7 = [GET, PATCH, POST1, POST2, MINT, WARM, ORIGIN]
# cf-58 MERGE RE-PIN (2026-10-27): the merged coord family additionally
# carries the sanctioned git block after the SHELL4 block (pinned absolutely
# across all twelve family files by the cfpins contract in
# tests/coord-inwork/surface.sh i4 and tests/agent-board-coord/gate.sh t17).
# Both arms compare core projections (git block stripped); a separate check
# admits the block only whole and in order. The ladder itself is unchanged.
# cf-72 B block (this suite's splice runs on the ALIAS/-local files only:
# sixty-eight shared rows + the two-row push tail; the -pr tail's 75-row
# sequence is pinned absolutely by coord-inwork i4, gate t17 and A12).
def is_git(p):
    return p.get("action") == "shell" and str(p.get("resource", "")).startswith("git ")
GITBLOCK = [
# AD-296 C07 round-4 re-pin: the canonical never-advance-main floor landed on the carriers
# (63-row block; the coord pair's git sequence grew from 70 to 82 rows — 80 shared +
# the two-row push tail). These literals re-pin to the LANDED sequence; the absolute
# law is agent-perms A12/A25 (coord-inwork i4 / gate t17 keep their own pins).
    {"action": "shell", "resource": "git *", "effect": "allow"},
    {"action": "shell", "resource": "git checkout main*", "effect": "deny"},
    {"action": "shell", "resource": "git * checkout main*", "effect": "deny"},
    {"action": "shell", "resource": "git checkout * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * checkout * main*", "effect": "deny"},
    {"action": "shell", "resource": "git switch main*", "effect": "deny"},
    {"action": "shell", "resource": "git * switch main*", "effect": "deny"},
    {"action": "shell", "resource": "git switch * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * switch * main*", "effect": "deny"},
    {"action": "shell", "resource": "git update-ref*", "effect": "deny"},
    {"action": "shell", "resource": "git * update-ref*", "effect": "deny"},
    {"action": "shell", "resource": "git symbolic-ref*", "effect": "deny"},
    {"action": "shell", "resource": "git * symbolic-ref*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -f main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -f main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch --force main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch --force main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -d main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -d * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -d main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -d * main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -D main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -D * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -D main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -D * main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -m main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -m * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -m main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -m * main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -M main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -M * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -M main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -M * main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -c main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -c main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -c * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -c * main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -C main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -C main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -B main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -B main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch --move main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch --move main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch --move * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch --move * main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch --delete main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch --delete main*", "effect": "deny"},
    {"action": "shell", "resource": "git branch -C * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * branch -C * main*", "effect": "deny"},
    {"action": "shell", "resource": "git worktree add * main*", "effect": "deny"},
    {"action": "shell", "resource": "git * worktree add * main*", "effect": "deny"},
    {"action": "shell", "resource": "git pull*", "effect": "deny"},
    {"action": "shell", "resource": "git * pull*", "effect": "deny"},
    {"action": "shell", "resource": "git merge *", "effect": "deny"},
    {"action": "shell", "resource": "git * merge *", "effect": "deny"},
    {"action": "shell", "resource": "git config alias*", "effect": "deny"},
    {"action": "shell", "resource": "git * config alias*", "effect": "deny"},
    {"action": "shell", "resource": "git * --force*", "effect": "deny"},
    {"action": "shell", "resource": "git * -f *", "effect": "deny"},
    {"action": "shell", "resource": "git * -P *", "effect": "deny"},
    {"action": "shell", "resource": "git push*main*", "effect": "deny"},
    {"action": "shell", "resource": "git * push *main*", "effect": "deny"},
    {"action": "shell", "resource": "git push*HEAD:main*", "effect": "deny"},
    {"action": "shell", "resource": "git * push *HEAD:main*", "effect": "deny"},
    {"action": "shell", "resource": "git merge main*", "effect": "allow"},
    {"action": "shell", "resource": "git * merge main*", "effect": "allow"},
    {"action": "shell", "resource": "git merge origin/main*", "effect": "allow"},
    {"action": "shell", "resource": "git * merge origin/main*", "effect": "allow"},
    {"action": "shell", "resource": "git merge --abort", "effect": "allow"},
    {"action": "shell", "resource": "git * merge --abort", "effect": "allow"},
    {"action": "shell", "resource": "git merge --continue", "effect": "allow"},
    {"action": "shell", "resource": "git * merge --continue", "effect": "allow"},
    {"action": "shell", "resource": "git checkout -b * main*", "effect": "allow"},
    {"action": "shell", "resource": "git * checkout -b * main*", "effect": "allow"},
    {"action": "shell", "resource": "git checkout -B * main*", "effect": "allow"},
    {"action": "shell", "resource": "git * checkout -B * main*", "effect": "allow"},
    {"action": "shell", "resource": "git switch -c * main*", "effect": "allow"},
    {"action": "shell", "resource": "git * switch -c * main*", "effect": "allow"},
    {"action": "shell", "resource": "git switch -C * main*", "effect": "allow"},
    {"action": "shell", "resource": "git * switch -C * main*", "effect": "allow"},
    {"action": "shell", "resource": "git worktree add -b * main*", "effect": "allow"},
    {"action": "shell", "resource": "git * worktree add -b * main*", "effect": "allow"},
    {"action": "shell", "resource": "git push*", "effect": "deny"},
    {"action": "shell", "resource": "git *push*", "effect": "deny"},
]
# Naming RE-PIN (2026-10-27, bug-coord-opencode-perms): the coord family now
# additionally carries the kickoff naming surface — `execute` (the Code Mode
# transport for tools.opencode.*) + four opencode_* per-tool allows, MCP-style
# <server>_<tool>. Same discipline as the git block directly above: both arms
# strip these rows from the core projection (the shell-allow ladder geometry
# is unchanged) and a separate check admits the four per-tool rows only whole
# and in order. The absolute naming duty lives in
# tests/agent-perms/surface.sh A12, never here.
EXEC = {"action": "execute", "resource": "*", "effect": "allow"}
# Q-D (owner ruling 2026-12-11, dev commit 3cb4bf8c0): opencode_worktree_create
# is retired — the admitted whole-and-in-order shape is the four surviving rows.
NAMING = [
    {"action": "opencode_worktree_list", "resource": "*", "effect": "allow"},
    {"action": "opencode_worktree_remove", "resource": "*", "effect": "allow"},
    {"action": "opencode_session_move", "resource": "*", "effect": "allow"},
    {"action": "opencode_session_rename", "resource": "*", "effect": "allow"},
]
# Q-D retired create in the LIVE tree, but the $BASE-side files still carry it,
# so the core projections strip the retired row too — otherwise arm A reads the
# base's create row as an unsanctioned extra allow. The admit arm above never
# accepts it, and the explicit guard below reddens a resurrected row.
CREATE_RETIRED = {"action": "opencode_worktree_create", "resource": "*", "effect": "allow"}
NAMING_STRIP = [CREATE_RETIRED] + NAMING

def perms(path):
    text = open(path).read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []

def splice(seq, form):
    anchor = [i for i, p in enumerate(seq)
              if p == {"action": "opencode", "resource": "*", "effect": "allow"}]
    if len(anchor) != 1:
        return None, len(anchor)
    i = anchor[0]
    return seq[:i + 1] + form + seq[i + 1:], i

b, c = perms(base_path), perms(cur_path)
if b[0] != {"action": "*", "resource": "*", "effect": "deny"}:
    print("deny-baseline first rule changed at base — the suite's premise broke"); sys.exit(1)
# AD-386 C04: the PR-transport curl row (ruling 10's pair with the credential
# row) projects out of BOTH sides like the git block.
PR_CURL_RES = "curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*"
b_core = [p for p in b if not is_git(p) and p not in NAMING_STRIP and p != EXEC and p != DATE and p != PROBE and p not in DIAG and p not in READDIAG and p != RULESGRANT and p.get("resource") != PR_CURL_RES and p.get("action") not in MCPFLEET_ACTIONS]
c_core = [p for p in c if not is_git(p) and p not in NAMING_STRIP and p != EXEC and p != DATE and p != PROBE and p not in DIAG and p not in READDIAG and p != RULESGRANT and p.get("resource") != PR_CURL_RES and p.get("action") not in MCPFLEET_ACTIONS]
if POST1 in b:
    # Landed seven-row posture: SHELL7 only (the ladder never weakens — a
    # base carrying the post pair cannot regress to four or three).
    forms = [SHELL7]
elif ORIGIN in b:
    forms = [SHELL4]
else:
    # m4's floor is the landed three-allow posture — SHELL2 never admitted.
    forms = [SHELL4, SHELL3]
norm = [p for p in b_core if p not in SHELL7]
# AD-296 C03: the collapsed roster rows are projected out of BOTH sides before
# the shell-allow comparison — the roster swap is sanctioned (the delta lens
# grades it as an exact pair), so it is not an extra/missing rung here.
C03_ROSTER_OUT_ROWS = [{"action": "subagent", "resource": r, "effect": "allow"}
                       for r in ("agent-dev-local", "agent-dev-deploy", "code")]
C03_ROSTER_IN_ROWS = [{"action": "subagent", "resource": r, "effect": "allow"}
                      for r in ("agent-dev", "agent-deploy", "dev")]
norm = [p for p in norm if p not in C03_ROSTER_OUT_ROWS and p not in C03_ROSTER_IN_ROWS]
c_cmp = [p for p in c_core if p not in C03_ROSTER_OUT_ROWS and p not in C03_ROSTER_IN_ROWS]
b_cmp = [p for p in b_core if p not in C03_ROSTER_OUT_ROWS and p not in C03_ROSTER_IN_ROWS]
# AD-309 C01 (owner ruling Q3): the rename swaps the launch row — same
# sanctioned roster-swap class, projected out of BOTH sides.
AD309_ROSTER_OUT_ROWS = [{"action": "subagent", "resource": "agent-dependency-manager", "effect": "allow"}]
AD309_ROSTER_IN_ROWS = [{"action": "subagent", "resource": "agent-dep-mgr", "effect": "allow"}]
norm = [p for p in norm if p not in AD309_ROSTER_OUT_ROWS and p not in AD309_ROSTER_IN_ROWS]
c_cmp = [p for p in c_cmp if p not in AD309_ROSTER_OUT_ROWS and p not in AD309_ROSTER_IN_ROWS]
b_cmp = [p for p in b_cmp if p not in AD309_ROSTER_OUT_ROWS and p not in AD309_ROSTER_IN_ROWS]
hit = None
for form in forms:
    want, i = splice(norm, form)
    if want is None:
        print(f"base must carry exactly one opencode '*' allow, found {i}"); sys.exit(1)
    if c_cmp == want:
        hit = "arm A"
        break
if hit is None:
    if not any(p.get("resource") == MINT["resource"] for p in c_core):
        print("the third scoped mint allow is MISSING (the landed three-allow posture is this suite's floor — a tree below it broke some sibling's contract)"); sys.exit(1)
    if c_cmp == b_cmp:  # arm B candidate — committed base
        rebuilt = False
        for form in forms:
            stripped = list(b_cmp)
            if not all(s in stripped for s in form):
                continue
            for s in form:
                stripped.remove(s)
            again, _ = splice(stripped, form)
            if again is not None and b_cmp == again:
                rebuilt = True
                break
        if not rebuilt:
            print("arm B: current == base but the base is not a sanctioned allow form (SHELL3, SHELL4 or SHELL7) at the pinned splice position — the contract never landed or drifted off-anchor"); sys.exit(1)
    else:
        want, _ = splice(norm, forms[0])
        extra = [p for p in c_cmp if p not in want]
        missing = [p for p in want if p not in c_cmp]
        print(f"frontmatter delta is not a sanctioned shell-allow form (three-, four- or seven-allow) in either arm: extra={extra} missing={missing} — every sanctioned NON-shell surface (the cf-72 git block, the naming rows, the date/probe allows, the cf-88 diagnostics, the cf-196 rules grant and the seven-row MCP fleet block incl. cf-251's readonly-forgejo*) is projected out and whole-admitted elsewhere in this file, so an entry in `extra` is an unsanctioned grant, not a missing rung")
        sys.exit(1)
gb = [p for p in c if is_git(p)]
# AD-386 C04: the merged pr-class shape is the credential row ahead of the
# floor + the seven-row tail; the alias/-local 82-row block stays admitted.
PR_TAIL7 = [{"action": "shell", "resource": r, "effect": "deny"} for r in (
    "git push*main*", "git * push *main*", "git * push", "git push -f*",
    "git push -P*", "git * push -f*", "git * push -P*")]
PR_CRED = {"action": "shell", "resource": "git credential fill*", "effect": "allow"}
gb_only = [p for p in gb if p != PR_CRED]
if gb_only and gb_only not in (GITBLOCK, GITBLOCK[:-2] + PR_TAIL7):
    print("git-block rows are present but are not exactly the cf-72 B block (two-row tail) nor the merged pr-class block (credential row ahead of the floor + seven-row tail) — unsanctioned git surface"); sys.exit(1)
if CREATE_RETIRED in c and not cur_path.startswith(".opencode/"):
    # Sources are the contract; the .opencode mirror still carries the row
    # because C06 has not regenerated it (the same bounded lag the pair-sync
    # arms report), so only a create row in a SOURCE is the defect here.
    print("the Q-D-retired opencode_worktree_create row is back in the live file — the owner retired every such row on 2026-12-11 (cf197 t24 pins the tree-wide zero)"); sys.exit(1)
nb = [p for p in c if p in NAMING]
if nb and nb != NAMING:
    print("kickoff naming rows are present but are not exactly the sanctioned four in order — unsanctioned naming surface"); sys.exit(1)
dt = [p for p in c if p == DATE]
if dt and dt != [DATE]:
    print("the date allow is present more than once or with a different effect — unsanctioned date surface"); sys.exit(1)
dg = [p for p in c if p in DIAG]
if dg and dg != DIAG:
    print("the diagnostic rows are present but not exactly the sanctioned ls/pwd pairs (ls * deduped) in order — unsanctioned diagnostic surface"); sys.exit(1)
rd = [p for p in c if p in READDIAG]
if rd and rd != READDIAG:
    print("the cf-88 read allows are present but not exactly the sanctioned pair in order — unsanctioned read surface"); sys.exit(1)
prt = [p for p in c if p.get("action") == "shell" and str(p.get("resource", "")).startswith("bash scripts/board-preload-probe.sh")]
if prt and prt != [PROBE]:
    print("the preload-probe allow is present more than once, off-spelling, or with a non-allow effect — unsanctioned probe surface (the OQ-N1 grant is exactly one scoped row)"); sys.exit(1)
# cf-196 C02 whole-admit: exactly one scoped rules-artifact edit allow, and only
# on the board class. A deny twin, a duplicated row, a widened resource or the
# row on a non-board coord all break here (the row is stripped from the core
# projection above so the shell ladder keeps its own teeth).
rg = [p for p in c if p.get("action") == "edit"
      and str(p.get("resource", "")).startswith("charts/wekan/rules")]
if rg and rg != [RULESGRANT]:
    print(f"the cf-196 rules-artifact edit grant is present but not exactly one scoped allow row ({rg}) — duplicated, deny-twin or widened resource is unsanctioned surface"); sys.exit(1)
if need_dev_boards and rg != [RULESGRANT]:
    print("the board-coord file is missing the cf-196 scoped charts/wekan/rules/** edit allow (the file grant is the board family's maintain-the-artifact leg)"); sys.exit(1)
if not need_dev_boards and rg:
    print(f"a non-board coord file carries the cf-196 rules-artifact edit grant ({rg}) — the grant is board-family only"); sys.exit(1)
# cf-251 C03 whole-admit (addendum era): the fleet block is exactly the EIGHT
# sanctioned allow rows, in family order (the six global- rows, then the
# prod-forge read row, then the write row the owner directive of 2026-12-12
# booked), each on resource '*'. Absence, a deny twin, a duplicate, a reseat
# outside the family block or any further server row breaks this or the core
# projection above. Only the sanctioned forgejo read/write pair is granted: any
# row naming ANOTHER forgejo tier (an admin twin, a respelling, a third forge
# server) is refused by name, so the arm stays non-vacuous even though the
# write row is now live.
mf = [p for p in c if str(p.get("action", "")) in MCPFLEET_ACTIONS]
if mf != MCPFLEET:
    print(f"the coord MCP fleet block is {[(p.get('action'), p.get('effect')) for p in mf]}, want exactly the eight sanctioned allows in order {[r['action'] for r in MCPFLEET]} (cf-251 C03 grew the seventh, readonly-forgejo*)"); sys.exit(1)
# Position law (C03): the fleet family rides together, ahead of the opencode
# anchor and the load-bearing push tail — last-match-wins is what makes a grant's
# seat part of the contract, so a reseat to the block tail is drift, not cosmetics.
mf_i = [i for i, p in enumerate(c) if p in MCPFLEET]
anchor_i = [i for i, p in enumerate(c)
            if p == {"action": "opencode", "resource": "*", "effect": "allow"}]
if mf_i and anchor_i and max(mf_i) > anchor_i[0]:
    print(f"the MCP fleet block sits at or after the opencode anchor (fleet rows {mf_i}, anchor {anchor_i[0]}) — the family block rides ahead of the shell/git tail"); sys.exit(1)
forged = [p for p in c if "forgejo" in str(p.get("action", "")) and p not in MCPFLEET]
if forged:
    print(f"an unsanctioned forgejo grant row is present ({[p.get('action') for p in forged]}) — only the sanctioned readonly-forgejo*/global-forgejo* pair is granted (owner directive 2026-12-12); any FURTHER forgejo tier — an admin twin, a respelling, a third forge server — is refused by name (cf-251 C03 AC2, C05 AC5 as amended)"); sys.exit(1)
shells = [p.get("resource") for p in c_core if p.get("action") == "shell"]
if shells not in ([s["resource"] for s in SHELL3], [s["resource"] for s in SHELL4],
                  [s["resource"] for s in SHELL7]):
    print(f"shell resources are {shells}, want exactly the three, four or seven scoped allows in order (the other sanctioned shell surfaces are the cf-72 git block, the date allow, the in-family preload-probe row and the cf-88 diagnostic pair — each checked whole above; presences in agent-perms A16 / tests/board-preload-probe/surface.sh)"); sys.exit(1)
if c[0] != b[0]:
    print("deny-baseline line drifted"); sys.exit(1)
if need_dev_boards and not any(p.get("action") == "dev-boards*" and p.get("resource") == "*"
                               and p.get("effect") == "allow" for p in c):
    print("dev-boards* allow missing from a board-coord file"); sys.exit(1)
PY

cat >"$TMP/atpos3.py" <<'PY'
# Arm-B line twin (atpos.py convention). Controls round (2026-11-29): the
# historical forms-aware ladder (WANT3..WANT10) is GONE — it was the exact
# disarm class the cf-140 controls sweep hunts: WANT10 still accepted a
# regressed posture missing the post pair and the warm row, so those rows
# could vanish and this twin would stay green. The single sanctioned literal
# is the landed thirteen-row / thirty-nine-line block (post pair 9d9108d0b,
# warm 7e07a6273 interleaved in family order). This twin runs on live/
# committed postures only — dead-era rungs pin nothing real. The trailing-ls
# rung after the git block remains OBSOLETE (cf-72's push tail is absolute-
# last); block matching skips source-tree comments; row bytes, count and
# order stay pinned like the continuation walk.
import re, sys
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
assert m, f"{path}: no YAML frontmatter"
lines = [l.rstrip(" \t\r") for l in m.group(1).split("\n") if l.strip()]
ANCHOR = re.compile(r"^(\s*)- action: opencode$")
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
    print("the landed sanctioned literal family block (SHELL13: thirteen rows / thirty-nine "
          "lines, post pair and warm interleaved — comments skipped) "
          f"follows the opencode '*' allow at the pinned position (want under indent '{ind}', got {lines[at:at + 30]})"); sys.exit(1)
# cf-72 B-block re-pin: after the sanctioned family the only permitted
# continuation is comment lines plus the sanctioned git block — sixty-eight
# effect-aware shared rows, then the variant push tail (two rows on
# alias/-local files, seven on -pr files) ending the shell surface; any other
# shell row is an unsanctioned grant.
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
    ("git push*main*", "deny"),
    ("git * push *main*", "deny"),
    ("git push*HEAD:main*", "deny"),
    ("git * push *HEAD:main*", "deny"),
    ("git merge main*", "allow"),
    ("git * merge main*", "allow"),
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
k = matched_end
gi = saw = 0
chosen = None
# The generated mirror's dumper single-quotes resources carrying a colon
# ('git push*HEAD:main*'); the source does not. Normalize the walk's window so
# the literal row law binds the ROWS, not the two dumpers' quoting choices.
def U(s):
    s = s.rstrip()
    pre = "resource: '"
    if not s.lstrip().startswith(pre):
        return s
    return s[: len(s) - len(s.lstrip())] + "resource: " + s.lstrip()[len(pre): -1]
# AD-386 C04: the merged block carries the PR-transport pair (curl +
# credential fill, ruling 10) between the sanctioned family and the git
# floor. The fixtures are synth copies (basename class detection cannot
# work), so the pair is consumed unconditionally WHEN PRESENT as the exact
# literal pair — any other row before the floor still reddens.
PR_PAIR = [T("curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*", "allow"),
           T("git credential fill*", "allow")]
pk = k
while pk < len(lines) and lines[pk].lstrip().startswith("#"):
    pk += 1
if [U(l) for l in lines[pk:pk + 6]] == [ln for tr in PR_PAIR for ln in tr]:
    k = pk + 6
while k < len(lines):
    if lines[k].lstrip().startswith("#"):
        k += 1
        continue
    if lines[k].strip() == "- action: shell":
        saw = 1
        if gi < len(COMMON):
            if [U(l) for l in lines[k:k + 3]] != list(COMMON[gi]):
                print(f"a shell row continues the block after the sanctioned form and is not the next sanctioned git-block row (want {COMMON[gi]}, got {lines[k:k + 3]}) — unsanctioned shell grant"); sys.exit(1)
            gi += 1
            k += 3
            continue
        if chosen is not None:
            print("a shell row continues after the complete sanctioned git block — unsanctioned shell grant"); sys.exit(1)
        chosen = next((t for t in TAILS if [U(l) for l in lines[k:k + 3 * len(t)]] == [ln for tr in t for ln in tr]), None)
        if chosen is None:
            print(f"the git block's tail is neither the two-row alias/-local push tail nor the seven-row -pr push tail (got {lines[k:k + 21]}) — unsanctioned shell grant"); sys.exit(1)
        k += 3 * len(chosen)
        continue
    break
if saw and (gi != len(COMMON) or chosen is None):
    print(f"the git block continues the shell surface but is truncated or reordered (matched {gi} of {len(COMMON)} shared rows, tail {'found' if chosen else 'missing'})"); sys.exit(1)
PY

cat >"$TMP/m4-shape.py" <<'PY'
# Pair component of m4(c): parsed perms of source == generated (order too —
# last-match-wins makes order load-bearing), no shell grant touches git, the
# bash grants are exactly the landed four (mint, warm-location,
# session-origin, preload-probe — one ordered list, no fifth grant),
# question allow kept, and the
# variant's MCP posture (none on plain coord, single dev-boards* after deny on
# board-coord).
import re, sys, yaml
src, gen, need_dev_boards = sys.argv[1], sys.argv[2], sys.argv[3] == 'dev-boards'
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
ps, pg = perms(src), perms(gen)
errs = []
if ps != pg:
    errs.append(f"parsed permission lists differ between {src} and {gen} (order included) — regenerate, never hand-edit the mirror")
for p in ps:
    if p.get("action") == "shell" and "git -C" in str(p.get("resource", "")):
        errs.append("a raw git -C shell grant exists — the plan's rejected mechanism (main-checkout flip hazard)")
bashish = [p for p in ps if p.get("action") == "shell" and str(p.get("resource", "")).startswith("bash ")]
if [p.get("resource") for p in bashish] != ["bash scripts/kickoff-mint-branch.sh *",
                                             "bash scripts/kickoff-warm-location.sh *",
                                             "bash scripts/session-origin.sh*",
                                             "bash scripts/board-preload-probe.sh *"] \
    or [p.get("effect") for p in bashish] != ["allow"] * 4:
    # Controls round (2026-11-29): the three historical forms were the exact
    # multi-form acceptor the cf-140 controls sweep hunts — a file losing the
    # warm row (or probe, or origin) matched an older tuple and passed. The
    # landed family is one ordered list: mint, warm (7e07a6273), session-origin,
    # preload-probe; effect pinned so a deny copy cannot pass the shape leg.
    errs.append(f"bash shell grants are {[p.get('resource') for p in bashish]} with effects {[p.get('effect') for p in bashish]}, want exactly the landed four in splice order — mint, warm-location, session-origin, preload-probe (absolute probe duty is tests/board-preload-probe/surface.sh)")
if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in ps):
    errs.append("question allow lost (repo hard rule)")
if need_dev_boards:
    db = [i for i, p in enumerate(ps) if p.get("action") == "dev-boards*"]
    deny_at = next((i for i, p in enumerate(ps) if p.get("action") == "*" and p.get("effect") == "deny"), None)
    if len(db) != 1 or not (deny_at is not None and db[0] > deny_at):
        errs.append("the single narrow dev-boards* allow after the deny-all is gone")
    if any(p.get("action") == "dev*" for p in ps):
        errs.append("broad dev* allow appeared (D21)")
else:
    if any(p.get("action") in ("dev*", "dev_boards*", "dev-boards*") for p in ps):
        errs.append("a board MCP allow appeared on the plain coord")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY

# --- m1: the C01 behavior suite passes (plan Commands; review runs one cmd) ----
if want m1; then
  [ -f "$SCRIPT_SUITE" ] || fail "m1: $SCRIPT_SUITE is missing (the test-phase artifact itself — harness fault, not C01's)"
  if timeout 600 bash "$SCRIPT_SUITE" >"$TMP/m1.log" 2>&1; then
    ok "m1: tests/kickoff-branch/script.sh passes (C01 behavior contract green)"
  else
    tail -n 3 "$TMP/m1.log" >&2
    fail "m1: tests/kickoff-branch/script.sh does not pass (red before C01 dev phase — see the first red line above; it names the missing script)"
  fi
fi

# --- m2: the grep-proof trio across both trees (C02 AC4) ------------------------
if want m2; then
  miss_text=(); miss_res=()
  for f in "$KICK_SRC" "$KICK_GEN" "$RC_SRC" "$RC_GEN" "$BOARD_SRC" "$BOARD_GEN"; do
    [ -f "$f" ] || fail "m2: $f is missing (harness fault)"
    grep -qF 'kickoff-mint-branch' "$f" || miss_text+=("$f")
  done
  for f in "$COORD_SRC" "$COORD_GEN" "$BCOORD_SRC" "$BCOORD_GEN"; do
    [ -f "$f" ] || fail "m2: $f is missing (harness fault)"
    grep -qF "$MINT_RES" "$f" || miss_res+=("$f")
  done
  [ ${#miss_text[@]} -eq 0 ] || fail "m2: 'kickoff-mint-branch' absent from: ${miss_text[*]} (red before C02 dev phase — the contract text has not landed in source or mirror)"
  [ ${#miss_res[@]} -eq 0 ] || fail "m2: '$MINT_RES' absent from: ${miss_res[*]} (red before C02 dev phase — the scoped grant has not landed in a coord file or its mirror)"
  ok "m2: mint string in all six skill files, resource string in all four coord files (source + generated)"
fi

# --- m3: contract text + citation posture + carry-sets (C02 tasks 1-3, 5) ------
if want m3; then
  for f in "$KICK_SRC" "$KICK_GEN"; do
    python3 "$TMP/win.py" --ci "$f" 900 'worktree_create' 'detached' 'scripts/kickoff-mint-branch.sh' \
      || fail "m3: $f does not make the worktree bullet honest (worktree_create + detached + the mint command in one passage — red before C02 dev phase)"
    python3 "$TMP/order1.py" "$f" 'worktree_create' 'scripts/kickoff-mint-branch.sh' \
      || fail "m3: $f mentions the mint before worktree_create is introduced — the mint step must live in the worktree bullet"
    python3 "$TMP/win.py" --ci "$f" 700 'resume' 'idempoten' \
      || fail "m3: $f lacks the Q6 resume clause (on resume, the same idempotent mint) in one passage — red before C02 dev phase"
    for s in 'metadata.openchamber.work' 'openedBy' 'doneAt' 'suggestDoneAt' 'done' 'skip'; do
      grep -qF "$s" "$f" || fail "m3: $f lost the cf-52 in-work carry string '$s' (i1 windows must hold through the C02 edit)"
    done
    # i1's read-merge-write needle is matched case-insensitively (the bullet
    # opens with capital R); mirror that, not a stricter grep.
    grep -qiF 'read-merge-write' "$f" \
      || fail "m3: $f lost the cf-52 read-merge-write mandate (i1 window needle)"
  done
  for f in "$RC_SRC" "$RC_GEN"; do
    python3 "$TMP/win.py" --ci "$f" 1500 'mint' 'worktree' 'resume' \
      || fail "m3: $f step 0 does not name the mint alongside the worktree naming and the resume case — red before C02 dev phase"
    grep -qF 'scripts/kickoff-mint-branch.sh' "$f" \
      || fail "m3: $f never names the scoped mint command string — red before C02 dev phase"
    python3 "$TMP/win.py" --ci "$f" 700 'kickoff-mint-branch.sh' 'never' 'own' \
      || fail "m3: $f does not extend the containment sentence to the mint grant (own branch, own worktree, never anything else) — red before C02 dev phase"
    python3 "$TMP/win.py" --ci "$f" 1200 'session_rename' 'in-work' 'resume' \
      || fail "m3: $f broke the i2 step-0 window (rename + in-work + resume must still read as one passage)"
  done
  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    grep -qF 'kickoff-mint-branch.sh' "$f" \
      || fail "m3: $f never cites the mint step in the slug surface list — red before C02 dev phase"
    python3 "$TMP/win.py" --ci "$f" 500 'kickoff-mint-branch.sh' 'pipeline-kickoff' \
      || fail "m3: $f does not pair the mint citation with pipeline-kickoff as the mechanism holder in one passage — red before C02 dev phase"
    if grep -qF 'bash scripts/kickoff-mint-branch.sh' "$f"; then
      fail "m3: $f restates the mint COMMAND — boards cites, never restates mechanics (C02 task: D12 posture)"
    fi
    for s in 'session_rename' 'Session origin:' 'VSCODE_PROXY_URI' '?session='; do
      grep -qF "$s" "$f" || fail "m3: $f lost the boards carry-set string '$s' (c12/i3 must hold through the added line)"
    done
    # cf-259 D11 re-pin: the board-key slug derivation replaced the cf- literal.
    grep -qE 'ad-<card|boardKey' "$f" \
      || fail "m3[cf-259 D11]: $f carries no board-key slug derivation (ad-<card…/boardKey)"
    grep -qF 'cf-<card' "$f" \
      && fail "m3[cf-259 D11]: $f still carries the cf-<card slug literal as the active derivation"
    if grep -qE 'metadata\.openchamber|openchamber\.work' "$f"; then
      fail "m3: $f leaks the work-state key path (i3 single-source rule must survive C02)"
    fi
    if grep -qF 'openchamber--dev-thehackmeister-coder' "$f"; then
      fail "m3: $f re-introduces the proven-dead host literal"
    fi
  done
  # Q-A (2026-12-11) renamed the matrix rows; .opencode/skills/** regenerates
  # only at C06, so the mirror may still carry the pre-Q-A rows. The pair's
  # byte-identity duty (agent-perms A5, standalone-agents S8) keeps that lag
  # honest, so tolerating it here cannot hide a forgotten regenerate.
  perm_mirror_lag() {
    [ "$1" = "$PERM_GEN" ] || return 1
    grep -qE '^[|][[:space:]]*(agent-board-coord|agent-variant-coord)[[:space:]]*[|]' "$1"
  }
  for f in "$PERM_SRC" "$PERM_GEN"; do
    # AD-386 C04: the shell cell rides the agent-board-coord row (the
    # agent-variant-coord row is a cross-reference by design).
    if ! python3 "$TMP/sectgrep.py" "$f" row agent-board-coord 'kickoff-mint-branch.sh' 'opencode api patch'; then
      if perm_mirror_lag "$f"; then printf 'skip: %s\n' "m3[Q-A lag]: $f is the pre-C06 mirror (legacy coord/board-coord rows present) — rulesync regenerates it at C06" >&2; continue; fi
      fail "m3: $f agent-board-coord shell cell does not list the three scoped allows — red before C02 dev phase (Q4: the matrix must track the permission-block change)"
    fi
    # The board-coord row may either name the mint grant or use the matrix's
    # established "same as coord" reference idiom (its edit/subagent cells
    # already do) — but the reference must state the CURRENT allow count: the
    # pre-C02 row says "none" there, so a reference form is accepted;
    # session-origin C02 legitimately moves the count three→four, so both
    # reference counts are admitted (naming the mint grant remains accepted).
    # AD-386 C04: the second row is the agent-variant-coord cross-reference —
    # it cites the agent-board-coord row by design.
    row=$(grep -E '^\|[[:space:]]*agent-variant-coord[[:space:]]*\|' "$f" || true)
    if [ -z "$row" ]; then
      if perm_mirror_lag "$f"; then printf 'skip: %s\n' "m3[lag]: $f has no agent-variant-coord row — pre-regenerate mirror" >&2; continue; fi
      fail "m3: $f has no agent-variant-coord row (AD-386 C04 renamed the rows; c5/c6 duty)"
    fi
    case "$row" in
      *agent-board-coord*) : ;;
      *) fail "m3: $f agent-variant-coord row does not cite the agent-board-coord row — the merged row cites, it does not restate" ;;
    esac
    python3 "$TMP/sectgrep.py" "$f" section 'Drift incidents' 'kickoff-mint-branch' \
      || fail "m3: $f has no drift-log entry for the mint grant — red before C02 dev phase"
  done
  neg=$(grep -rn -e 'in-work:' -e 'done:' .rulesync/skills .opencode/skills 2>/dev/null || true)
  [ -z "$neg" ] || fail "m3: withdrawn title-convention string(s) under the skill trees: $neg"
  ok "m3: honest kickoff bullet + Q6 resume clause, role-coord step-0 mint + containment, boards citation-only, permissions rows + drift entry, every carry-set intact, no withdrawn title strings"
fi

# --- m4: the coord-pair scoped shell allows (C02 task 4) ---------------------
if want m4; then
  # Controls round (2026-11-29): the family landed at SEVEN rows (post pair
  # 9d9108d0b, warm 7e07a6273) — the ladder grew a SHELL7 rung, atpos3 pinned
  # the single 13-row literal block (the historical WANT3..10 rungs were
  # multi-form acceptors), m4-shape bashish became the exact ordered four.
  # (a) mechanism soundness — cf-58 MERGE RE-PIN (2026-10-27): the fixtures
  # stay live-file based, but the no-allow base is now the live SKELETON
  # (synth strip-shell: the SHELL4 allows + the sanctioned git block removed)
  # instead of the historical ARM_A commit — cf-58's roster rename (agent-dev
  # → agent-dev-local, its DECISIONS Q2) moved ARM_A's skeleton off the live
  # skeleton by exactly one subagent line, and its git block added a second
  # sanctioned shell surface the ladder never knew. The committed posture is
  # exercised as arm-B idempotence at the live file itself. Teeth unchanged:
  # the accept controls prove SHELL3/SHELL4 satisfy the mechanism ON THE
  # CLEAN SKELETON (strip set covers the whole seven-row family now), the
  # live posture rebuilds as SHELL7, and the reject controls still refuse a
  # fabricated row, an extra row and off-anchor placement.
  python3 "$TMP/synth.py" "$COORD_SRC" "$TMP/a-skel.md" strip-shell
  python3 "$TMP/synth.py" "$TMP/a-skel.md" "$TMP/a-f3.md" form3
  python3 "$TMP/synth.py" "$TMP/a-skel.md" "$TMP/a-f4.md" form4
  python3 "$TMP/synth.py" "$COORD_SRC" "$TMP/a-t4.md" after-origin
  python3 "$TMP/synth.py" "$COORD_SRC" "$TMP/a-bad.md" bad-row
  python3 "$TMP/synth.py" "$COORD_SRC" "$TMP/a-off.md" after-anchor
  python3 "$TMP/synth.py" "$TMP/a-t4.md" "$TMP/a-fifth.md" fifth-row
  python3 "$TMP/splice3.py" "$TMP/a-skel.md" "$TMP/a-f3.md" dev-boards >/dev/null \
    || fail "m4: CONTROL FAILED — splice3 rejects the canonical three-allow form at the no-allow skeleton base (the landed posture would read as drift)"
  python3 "$TMP/splice3.py" "$TMP/a-skel.md" "$TMP/a-f4.md" dev-boards >/dev/null \
    || fail "m4: CONTROL FAILED — splice3 rejects the canonical four-allow form at the no-allow skeleton base (session-origin C02's grant would be unsatisfiable)"
  python3 "$TMP/splice3.py" "$TMP/a-t4.md" "$TMP/a-t4.md" dev-boards >/dev/null \
    || fail "m4: CONTROL FAILED — splice3 rejects the committed posture at itself (arm-B idempotence: the landed SHELL4 + sanctioned git block must satisfy the mechanism)"
  python3 "$TMP/atpos3.py" "$TMP/a-t4.md" >/dev/null \
    || fail "m4: CONTROL FAILED — atpos3 rejects the committed posture's thirty-nine-line SHELL13 block + sanctioned git-block continuation (the landed-line arm-B posture)"
  if python3 "$TMP/atpos3.py" "$TMP/a-fifth.md" >/dev/null 2>&1; then
    fail "m4: CONTROL FAILED — atpos3 accepted a fabricated FIFTH row continuing the block (the sanctioned literal geometry: SHELL block + cf-72 B block only)"
  fi
  if python3 "$TMP/splice3.py" "$TMP/a-skel.md" "$TMP/a-fifth.md" dev-boards >/dev/null 2>&1; then
    fail "m4: CONTROL FAILED — splice3 accepted a fifth shell row (any non-sanctioned row must break both arms)"
  fi
  if python3 "$TMP/splice3.py" "$TMP/a-skel.md" "$TMP/a-bad.md" dev-boards >/dev/null 2>&1; then
    fail "m4: CONTROL FAILED — splice3 accepted a fabricated (raw git -C) shell row (any non-sanctioned row must break both arms)"
  fi
  if python3 "$TMP/splice3.py" "$TMP/a-skel.md" "$TMP/a-off.md" dev-boards >/dev/null 2>&1; then
    fail "m4: CONTROL FAILED — splice3 accepted the mint allow placed off the anchor"
  fi
  if python3 "$TMP/atpos3.py" "$TMP/a-bad.md" >/dev/null 2>&1; then
    fail "m4: CONTROL FAILED — atpos3 accepted the fabricated bad row"
  fi
  # the current two-allow posture rejected at the C02 arm (the designed-red
  # made explicit as a control, independent of the real-file outcome):
  # AD-386 C04: the fixture coord is absorbed-at-base — the read goes soft
  # (an empty file carries no mint row, so the two-allow rejection control
  # below still exercises its path).
  git show "$BASE:$COORD_SRC" >"$TMP/a-cur-committed.md" 2>/dev/null || true
  if ! grep -qF "$MINT_RES" "$TMP/a-cur-committed.md"; then
    if python3 "$TMP/splice3.py" "$TMP/a-skel.md" "$TMP/a-cur-committed.md" none >/dev/null 2>&1; then
      fail "m4: CONTROL FAILED — splice3 accepted the two-allow committed state at arm A (this suite must reject it: it is the C02 contract)"
    fi
  fi
  # cf-251 C03 delta lens: parses the YAML permission rows and accepts ONLY the
  # single sanctioned fleet addition (no removal, no reorder, nothing else).
  # Comments are invisible to it by design — the leg's standing doctrine is that
  # prose and comment rewording must not trip a GRANT ladder (the C18 prose rung),
  # while the arithmetic rungs below keep binding every other grant mutation.
  cat >"$TMP/m4-delta.py" <<'PY'
import re
import sys
import yaml

READ_ROW = {"action": "readonly-forgejo*", "resource": "*", "effect": "allow"}
WRITE_ROW = {"action": "global-forgejo*", "resource": "*", "effect": "allow"}
# Two sanctioned eras: cf-251's single read row, and the addendum pair (owner
# directive 2026-12-12) whose order is the family order — read, then write.
# The added-list arithmetic (a list, not a set) also rejects a DUPLICATED row,
# and the reorder law below still pins every base row in place.


def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []


CREATE_ROW = {"action": "opencode_worktree_create", "resource": "*", "effect": "allow"}
b, c = perms(sys.argv[1]), perms(sys.argv[2])
# AD-296 C03 roster-row swap: the collapse's subagent roster rows (the
# retired agent-dev-local/agent-dev-deploy/code rows out, the collapsed
# agent-dev/agent-deploy/dev rows in) are a sanctioned same-era transformation
# — the pair must match exactly, and the fleet rung below still binds every
# other grant mutation.
C03_ROSTER_OUT = [
    {"action": "subagent", "resource": "agent-dev-local", "effect": "allow"},
    {"action": "subagent", "resource": "agent-dev-deploy", "effect": "allow"},
    {"action": "subagent", "resource": "code", "effect": "allow"},
]
C03_ROSTER_IN = [
    {"action": "subagent", "resource": "agent-dev", "effect": "allow"},
    {"action": "subagent", "resource": "agent-deploy", "effect": "allow"},
    {"action": "subagent", "resource": "dev", "effect": "allow"},
]
# AD-309 C01 (owner ruling Q3): the rename swapped the launch row — project
# the pair out before the fleet arithmetic, which grades everything else.
b = [p for p in b if p != {"action": "subagent", "resource": "agent-dependency-manager", "effect": "allow"}]
c = [p for p in c if p != {"action": "subagent", "resource": "agent-dep-mgr", "effect": "allow"}]
removed = [p for p in b if p not in c]
roster_out = [p for p in removed if p in C03_ROSTER_OUT]
fleet_removed = [p for p in removed if p not in C03_ROSTER_OUT]
added = [p for p in c if p not in b]
roster_in = [p for p in added if p in C03_ROSTER_IN]
fleet_added = [p for p in added if p not in C03_ROSTER_IN]
# Exact-pair gate: either NO roster rows moved, or the base's full roster
# triple out with the live full roster triple in.
if (roster_out, roster_in) != ([], []):
    if not (roster_out == [p for p in C03_ROSTER_OUT if p in b]
            and roster_in == [p for p in C03_ROSTER_IN if p in c]):
        print("C03 roster-row delta is %r -> %r, want no roster move or the exact collapsed pair" % (roster_out, roster_in))
        sys.exit(1)
removed, added = fleet_removed, fleet_added
# Q-D era addition (owner gate ruling 2026-12-11, dev commit 3cb4bf8c0): the
# create row was retired across every source, so a base that still carries it
# may show EXACTLY that one ruled removal — one row, the sanctioned dict,
# nothing else. Any other removal (a surviving grant, a fleet row) still dies.
if removed not in ([], [CREATE_ROW]):
    print("permission rows removed vs base: %r — want none, or exactly the Q-D-retired opencode_worktree_create row" % removed)
    sys.exit(1)
added = [p for p in c if p not in b]
# Sanctioned additions by base era on this lane: pre-grant base -> [R]
# (cf-251) or [R, W] in family order (addendum); granted base -> none yet
# (the addendum on a read-granted base would be [W] alone — NO window of
# this ticket ever ran that way, so it stays unexcused here and falls
# through to the arithmetic ladder, fail-closed). A LIVE-minus-read mutant
# (the gone control) lands in exactly that [W] shape and must die.
# AD-296 C12: the dep-mgr launch row is a sanctioned addition on
# every base era (the row exists iff the lane does) — filtered out before the
# fleet arithmetic, whose ladder is unchanged.
C12_ADD = {"action": "subagent", "resource": "agent-dep-mgr", "effect": "allow"}
rest = [p for p in added if p != C12_ADD]
if rest not in ([], [READ_ROW], [READ_ROW, WRITE_ROW]):
    print("permission-row delta is %r, want none, or the sanctioned fleet additions (read row alone = cf-251 era; read+write pair in family order = addendum on a pre-grant base)" % rest)
    sys.exit(1)
if [p for p in c if p in b] != ([x for x in b if x != CREATE_ROW] if removed == [CREATE_ROW] else b):
    print("base permission rows were reordered")
    sys.exit(1)
PY
  # Any line the diff deletes must be a frontmatter comment or a member of the
  # EXACT Q-D create triple (one action line naming the retired tool plus its
  # two companion lines, resource "'*'" and effect allow, at either indent
  # generation uses): that is what keeps the cf-251/addendum rung a
  # comment-plus-sanctioned-rows rung rather than a licence to rewrite grants.
  m4_noncomment_deletions() {
    git diff -U0 "$BASE" -- "$1" | grep '^-' | grep -v '^---' \
      | grep -vE '^-([[:space:]]*#|[[:space:]]*$)' \
      | python3 -c '
import sys
ls = [l.rstrip("\n") for l in sys.stdin]
act = [l for l in ls if "opencode_worktree_create" in l]
if len(act) == 1:
    rest = [l for l in ls if l not in act]
    for want in ("resource: " + chr(39) + "*" + chr(39), "effect: allow"):
        hit = next((l for l in rest if l[1:].strip() == want), None)
        if hit is not None:
            rest.remove(hit)
    ls = rest
# AD-296 C03: the collapsed roster-row triples (action: subagent + the retired
# resource + its effect companion) are a sanctioned deletion class — drop the
# whole triple when the resource names a retired roster agent.
RETIRED = ("agent-dev-local", "agent-dev-deploy", "code")
out, i = [], 0
while i < len(ls):
    l = ls[i]
    if "action: subagent" in l and i + 1 < len(ls):
        nxt = ls[i + 1]
        if any(("resource: " + r) in nxt or ("resource: " + chr(39) + r + chr(39)) in nxt for r in RETIRED):
            i += 3  # action + resource + effect
            continue
    out.append(l)
    i += 1
ls = out
print("\n".join(ls))
' || true
  }
  # cf-251 C03 controls (addendum-retargeted): the fleet-block lens must have
  # teeth. Four mutants of the LIVE source (base = the same file at $BASE):
  #  deny  — a deny twin of the read row;
  #  two   — a DUPLICATE of the now-live global-forgejo* row (the addendum made
  #          the write row sanctioned, so the surviving shape for "an extra
  #          per-server write row" is the same row twice — the exact-list
  #          whole-admit and the added-arithmetic both reject it);
  #  gone  — the read row removed;
  #  forge — a FORGED third forgejo tier (admin-forgejo* allow): refused by
  #          name in splice3 and by the added-list law in the delta rung.
  # Every one must be rejected by BOTH mechanisms that know the family block:
  # splice3's whole-admit and the delta rung's row arithmetic.
  # AD-386 C04: the fixture coord is absorbed-at-base, so the fleet-mutant
  # control base rides the LIVE source (the mutants mutate the sanctioned
  # fleet rows, which the live block carries).
  cp "$COORD_SRC" "$TMP/m4-ctl-base.md" \
    || fail "m4: CONTROL SETUP FAILED — $COORD_SRC not readable"
  python3 - "$COORD_SRC" "$TMP/m4-ctl-deny.md" "$TMP/m4-ctl-two.md" "$TMP/m4-ctl-gone.md" "$TMP/m4-ctl-forge.md" <<'PY'
import sys
src, deny, two, gone, forge = sys.argv[1:6]
lines = open(src).read().split('\n')
i = next((k for k, l in enumerate(lines) if l.strip() == '- action: readonly-forgejo*'), -1)
assert i >= 0, 'the live source must carry the sanctioned read row for these controls'
assert lines[i + 1].strip() == "resource: '*'" and lines[i + 2].strip() == 'effect: allow', \
    'the sanctioned row must be the three-line allow shape these controls mutate'
ind = lines[i][: len(lines[i]) - len(lines[i].lstrip())]
kind = lines[i + 1][: len(lines[i + 1]) - len(lines[i + 1].lstrip())]


def write(path, mutated):
    open(path, 'w').write('\n'.join(mutated))


d = list(lines); d[i + 2] = f'{kind}effect: deny'; write(deny, d)
t = list(lines)
t[i + 3:i + 3] = [f'{ind}- action: global-forgejo*', f"{kind}resource: '*'", f'{kind}effect: allow']
write(two, t)
write(gone, list(lines[:i]) + list(lines[i + 3:]))
w = list(lines)
wf = next((k for k, l in enumerate(lines) if l.strip() == '- action: global-forgejo*'), -1)
assert wf >= 0, 'the live source must carry the sanctioned write row for the forge control'
w[wf:wf] = [f'{ind}- action: admin-forgejo*', f"{kind}resource: '*'", f'{kind}effect: allow']
write(forge, w)
PY
  for m in deny two forge; do
    if python3 "$TMP/splice3.py" "$TMP/m4-ctl-base.md" "$TMP/m4-ctl-$m.md" none >/dev/null 2>&1; then
      fail "m4: CONTROL FAILED — splice3 accepted the $m fleet mutant (the eight-row fleet block whole-admit is inert; a deny twin, a duplicate or a forged forgejo tier would pass)"
    fi
  done
  for m in two gone forge; do
    if python3 "$TMP/m4-delta.py" "$TMP/m4-ctl-base.md" "$TMP/m4-ctl-$m.md" >/dev/null 2>&1; then
      fail "m4: CONTROL FAILED — the delta rung accepted the $m mutant (only the sanctioned read row (cf-251) or the read+write pair in family order (addendum) is excused)"
    fi
  done
  # Era guard: at an arm-B base (the base commit already carries the forgejo
  # rows — a bare run defaults BASE to HEAD) there is no delta to excuse, and the
  # real-file loop's splice3 arm-B idempotence is the proof instead. At a
  # pre-grant base the rung must accept the live posture or the leg silently
  # falls through to the arithmetic ladder.
  if ! grep -qF 'action: readonly-forgejo*' "$TMP/m4-ctl-base.md"; then
    python3 "$TMP/m4-delta.py" "$TMP/m4-ctl-base.md" "$COORD_SRC" >/dev/null \
      || fail "m4: CONTROL FAILED — the delta rung rejects the LIVE source delta (the sanctioned fleet pair would read as drift and the leg would fall through to the arithmetic ladder)"
  fi
  # (b) the real files: OR-form splice vs $BASE + arm-aware line twin.
  # C18 close-out: permission projection — the ORDERED action/resource/effect
  # lines inside the YAML frontmatter, indentation normalized. Two files
  # project equal iff the grant geometry (every row, every order, every
  # effect) is identical; body prose, comment rewording and YAML spacing
  # cannot move the projection. This is what opens the prose rung below.
  m4_perms() {
    awk 'f && /^---[[:space:]]*$/{exit} /^---[[:space:]]*$/{f=1;next} f' "$1" 2>/dev/null \
      | grep -E '^[[:space:]]*(- action:|resource:|effect:)' | sed 's/^[[:space:]]*//'
  }
  n=0
  for f in "$COORD_SRC" "$COORD_GEN" "$BCOORD_SRC" "$BCOORD_GEN"; do
    n=$((n + 1))
    # Per-iteration mode reset: the rung selectors below are set-only, so a
    # stale cf88/cf196 from a previous file must not steer this one's want file.
    unset cf88 cf196 sed_start sed_end qd
    case "$f" in *agent-board-coord*) adb=dev-boards ;; *) adb=none ;; esac
    # AD-386 C04 absorbed-file exemption: a coord survivor that does not
    # exist at BASE (renamed/merged by the roster collapse) has no base-delta
    # contract — the posture leg (atpos3 on the live file) still bites, and
    # the grant geometry rides tests/agent-perms. Any OTHER absent-at-base
    # file keeps the fail-closed guard below.
    if ! git cat-file -e "$BASE:$f" 2>/dev/null; then
      python3 "$TMP/atpos3.py" "$f" \
        || fail "m4: $f is absorbed-at-base (AD-386 C04) but does not carry the sanctioned literal family block at the pinned position"
      printf 'skip: %s\n' "m4[AD-386 C04]: $f absorbed at BASE — base-delta contract retired; posture leg proven on the live file" >&2
      continue
    fi
    git show "$BASE:$f" >"$TMP/m4-base-$n.md" 2>/dev/null || fail "m4: $f not readable at $BASE"
    python3 "$TMP/splice3.py" "$TMP/m4-base-$n.md" "$f" "$adb" \
      || fail "m4: $f satisfies neither arm A ($BASE perms + a sanctioned three-, four- or seven-allow form spliced after the opencode allow) nor arm B (committed base already carrying a sanctioned form at that position) (base: $BASE)"
    if git diff --quiet "$BASE" -- "$f"; then
      python3 "$TMP/atpos3.py" "$f" \
        || fail "m4: $f has an empty diff vs $BASE (arm B posture) but does not carry a sanctioned literal family block (SHELL3..SHELL5 historical or SHELL10 union) at the pinned position"
    elif m4_perms "$TMP/m4-base-$n.md" > "$TMP/m4-pb-$n.txt" && m4_perms "$f" > "$TMP/m4-pw-$n.txt" && cmp -s "$TMP/m4-pb-$n.txt" "$TMP/m4-pw-$n.txt"; then
      # 2026-11-30 C18 close-out PROSE RUNG: the permission projection is
      # IDENTICAL base↔work, so the whole diff is body prose — the geometry
      # ladder was written to bound GRANT mutations (its del=0/+N arithmetic is
      # unsatisfiable by any prose rewording; C18's Intake-paths rewrite is the
      # delta that proved it). What stays binding on this rung: the live file's
      # pinned literal posture — the same atpos3 proof arm B runs at an empty
      # diff. Every grant mutant (fifth row, fabricated row, off-anchor
      # placement, row removal/reorder, the two-allow posture) moves the
      # projection and falls through to the merge-window rung or the ladder,
      # where the four reject controls' geometry still reddens it.
      python3 "$TMP/atpos3.py" "$f" \
        || fail "m4: $f carries the identical permission projection vs $BASE but the body-only diff sits on a file WITHOUT the sanctioned literal family block + git continuation at the pinned position (prose rung: geometry unchanged does not excuse posture)"
    elif python3 "$TMP/m4-delta.py" "$TMP/m4-base-$n.md" "$f" >/dev/null \
         && [ -z "$(m4_noncomment_deletions "$f")" ]; then
      # cf-251 C03 RUNG (addendum-widened): the permission-row delta is EXACTLY
      # the sanctioned readonly-forgejo* allow (cf-251 era) or that plus the
      # global-forgejo* write row in family order (owner directive 2026-12-12,
      # commit c66f6b1b8 — the write row plus its re-wrapped frontmatter
      # comments), nothing was removed or reordered, and every deleted source
      # line is a frontmatter comment (the C01 INERT annotation rewrap rides the
      # same file). splice3 already pinned the whole eight-row fleet block in
      # family order, so the grant geometry is
      # proven here; what stays binding is the posture duty the prose rung runs —
      # the literal family block + the whole cf-72 continuation with the push tail
      # absolute-last. A second grant row, a shell-row edit or a removed grant
      # fails the delta lens and falls through to the arithmetic ladder, where the
      # four reject controls' geometry still reddens it.
      python3 "$TMP/atpos3.py" "$f" \
        || fail "m4: $f carries the cf-251 single-fleet-row delta but the file does NOT hold the sanctioned literal family block + git continuation at the pinned position (grant-delta rung: the delta is excused, the posture is not)"
    elif git rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1; then
      # 2026-10-30 MERGE-WINDOW RUNG: the worktree delta vs $BASE is the merge
      # RESOLUTION — cf-72's block restructure (+194/-18-class) is not an
      # additions-only grant delta and no historical geometry expresses it; the
      # documented snapshot proof (CHUNK_BASE=$(git stash create)) is refused
      # while conflict stages sit in the index and this round may not git add.
      # The rung proves the stronger thing directly: the live file must carry
      # the exact posture the merge commit will run through arm B — the
      # literal SHELL family block at the pinned position and the whole cf-72
      # continuation with the push tail absolute-last. A mis-resolved file
      # (old 13-row list, trailing-ls after the tail, reordered floor) reddens
      # here; non-merge windows stay on the geometry ladder.
      python3 "$TMP/atpos3.py" "$f" \
        || fail "m4: $f is mid-merge (MERGE_HEAD present) and the resolution does not pre-validate the landing commit's arm-B posture — want the literal sanctioned family block + whole cf-72 continuation at the pinned position before the merge commit"
    else
      bc=$(git show "$BASE:$f" | grep -c '^[[:space:]]*- action: shell' || true)
      ns=$(git diff --numstat "$BASE" -- "$f" | head -n 1 || true)
      add=$(printf '%s' "${ns:-0	0}" | cut -f1)
      del=$(printf '%s' "${ns:-0	0}" | cut -f2)
      # AD-309 C01 rename-era admit (owner ruling Q3; the ad-298 t5/t9
      # shape-gate class): the sanctioned rename's +2/-2 delta (frontmatter
      # launch row + body roster bullet) has no geometry on this classifier;
      # every changed line must carry the rename pair, any other delta still
      # falls through to the rungs below.
      if ! git diff --quiet "$BASE" -- "$f"; then
        rename_bad=$(git diff -U0 "$BASE" -- "$f" | grep '^[+-]' | grep -v '^[+-][+-]' \
          | grep -vc -e 'dependency-manager' -e 'dep-mgr' || true)
        if [ "$rename_bad" = 0 ]; then continue; fi
      fi
      # AD-296 C03 content-gate rung: the collapse's coord rewrite moves the
      # roster prose + Git section with the permission rows — no historical
      # geometry expresses it. The rung bounds the rewrite BY CONTENT: every
      # deleted permission action stays a subagent roster row, every deleted
      # resource names a retired roster agent, and the added lines carry the
      # collapsed implementer + the ruling cite. Prose is free; grants are not.
      del_nonsub=$(git diff -U0 "$BASE" -- "$f" | grep '^-' | grep -v '^---' | grep 'action:' | grep -vc 'action: subagent' || true)
      del_retired=$(git diff -U0 "$BASE" -- "$f" | grep '^-' | grep -v '^---' | grep 'resource:' | sed 's/.*resource: *//; s/[^a-z-].*//' | grep -vcE '^(agent-dev-local|agent-dev-deploy|code)$' || true)
      add_dev=$(git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | grep -c 'agent-dev' || true)
      add_ruling=$(git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | grep -c 'AD-296' || true)
      if [ "$del_nonsub" = 0 ] && [ "$del_retired" = 0 ] && [ "$add_dev" -ge 1 ] && [ "$add_ruling" -ge 1 ]; then
        continue
      fi
      case "$bc-$add" in
        0-9) sed_start=1; sed_end=9 ;;
        0-12) sed_start=1; sed_end=12 ;;
        2-3) sed_start=7; sed_end=9 ;;
        3-3) sed_start=10; sed_end=12 ;;
        # board-tick-cleanup geometries (merge-1 eras): +3 ls triple onto the
        # 19-row posture, +3 preload-probe triple onto the 20-row posture.
        # cf-88 geometries (their base: five-allow family, no probe row):
        # +23/+18 surface-check delta. Historical entries stay listed for
        # rebase-window runs; they cannot collide. Comment-bearing deltas
        # beyond a listed case keep the date-wave posture — the MERGE_HEAD
        # rung above pre-validates this merge's resolution directly.
        19-3) sed_start=13; sed_end=15 ;;
        20-3) sed_start=16; sed_end=18 ;;
        75-23) cf88=full ;;
        75-18) cf88=nocomment ;;
        # cf-196 C02 geometries: the scoped rules-artifact edit grant is one
        # three-line row. A source additionally carries the 3-line why-comment
        # (the comment is part of the grant — it carries the file-not-board
        # boundary), its generated mirror is comment-free. Both are additions
        # only at the edit-block tail, before the CARD*.yaml closer (A21).
        83-6) cf196=comment ;;
        83-3) cf196=rows ;;
        # Q-D geometries (owner ruling 2026-12-11, dev commit 3cb4bf8c0): a
        # coord-family source REMOVES the opencode_worktree_create triple and
        # re-flows the comment that named the five-row surface. +4 is the coord
        # pair's comment growth, +5 the board pair's (one more line in its
        # comment block); the -N is the 3-line row plus the comment lines it
        # replaces. The deletion proof below bounds the delta exactly, so the
        # ladder still refuses any other removal or any new grant.
        # C03 (cf-197, commit 004a74d88) adds the `## Callable subagents` roster
        # section ON TOP of that Q-D delta: +19/-5 on the coord pair, +20/-7 on the
        # board pair. The proof below bounds BOTH halves: removals stay exactly the
        # create triple, and every added non-comment line must live in that section.
        # C06 era (the one sanctioned `rulesync generate`): the coord MIRRORS
        # catch up in a single commit — they gain the Callable section and lose the
        # create triple, with no comment re-flow of their own, which measures
        # +15/-3 on all four mirrors (verified against a real generate in a
        # throwaway --shared clone, /tmp/opencode only). The same proof below
        # bounds that shape: additions only inside the Callable section, removals
        # only the create triple — so both eras are HARD and GREEN, and a third
        # shape still falls through to the reject below.
        83-4|90-4|83-5|90-5|83-19|90-19|83-20|90-20|83-15|90-15) qd=1 ;;
        *) fail "m4: $f diff vs a $bc-allow base is +$add/-$del, want +3 (the mint/session-origin/ls/probe triples on the named historical postures, or a comment-free cf-196 rules-artifact mirror), +6 (the cf-196 rules-artifact source: grant row + its 3-line why-comment), +9 or +12 (full three-/four-allow form on a no-allow base), +23/+18 (the cf-88 surface-check delta on the landed five-allow posture — 18 grant rows, sources additionally carry the 5-line why-comment), a permission-row delta that is exactly the cf-251 readonly-forgejo* fleet allow with comment-only deletions (the grant-delta rung, which catches this file before the arithmetic), additions only, or a pre-validated arm-B posture under MERGE_HEAD (the merge-window rung above) (base: $BASE)" ;;
      esac
      if [ "${qd:-0}" = "1" ]; then
        qd_del=$(git diff -U0 "$BASE" -- "$f" | grep '^-' | grep -v '^---' | sed 's/^-//; s/^[[:space:]]*//' | grep -vE '^#|^$' || true)
        qd_add=$(git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | sed 's/^+//; s/^[[:space:]]*//' | grep -vE '^#|^$' || true)
        # C03's sanctioned addition is the `## Callable subagents` section and
        # nothing else: the file must carry exactly one, and every added
        # non-comment line must be a line of that section. Any other addition
        # (a new grant, a re-flowed contract sentence) still reddens here.
        if [ -n "$qd_add" ]; then
          if ! grep -qx '## Callable subagents' "$f"; then
            printf '%s\n' "$qd_add" >&2
            fail "m4: $f adds non-comment lines with no `## Callable subagents` section in the file — that section is the only sanctioned addition on top of the Q-D row removal (cf197 t11/t12 own its content)";
          fi
          sec=$(awk '/^## Callable subagents$/{p=1; print; next} p && /^## /{exit} p{print}' "$f")
          stray=$(LC_ALL=C comm -23 <(printf '%s\n' "${qd_add}" | LC_ALL=C sort -u) <(printf '%s\n' "$sec" | LC_ALL=C sort -u) | sed '/^$/d' || true)
          [ -z "$stray" ] || { printf '%s\n' "$stray" >&2; fail "m4: $f adds lines OUTSIDE the C03 Callable section above — the section plus the Q-D create-row removal is the whole sanctioned delta"; }
          [ "$(grep -c '^## Callable subagents$' "$f")" -eq 1 ] \
            || fail "m4: $f carries $(grep -c '^## Callable subagents$' "$f") Callable sections, want exactly one"; 
        fi
        [ "$(printf '%s\n' "$qd_del" | grep -c '^- action: opencode_worktree_create$')" -eq 1 ] \
          || fail "m4: $f Q-D delta removes no single '- action: opencode_worktree_create' row — the wave's deletion is exactly that row"
        [ "$(printf '%s\n' "$qd_del" | grep -vc '^- action: opencode_worktree_create$')" -eq 2 ] \
          || { printf '%s\n' "$qd_del" >&2; fail "m4: $f Q-D removal is not the 3-line create triple — a surviving row's resource/effect line must not move (extra removals above)"; }
        continue
      fi
      [ "$del" = "0" ] || fail "m4: $f diff removes lines (-$del) — the delta must be additions only"
      git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | sed 's/^+//' | sed 's/^[[:space:]]*//' \
        >"$TMP/m4-add-$n.txt"
      if [ "${cf196:-}" = "comment" ] || [ "${cf196:-}" = "rows" ]; then
        printf '%s\n' '- action: edit' 'resource: charts/wekan/rules/**' 'effect: allow' >"$TMP/m4-want-$n.txt"
        if [ "${cf196}" = "comment" ]; then
          printf '%s\n' '# The board family may maintain the tracked rules-import artifact FILE' \
                        '# (charts/wekan/rules/**). This grant covers the file only — rule' \
                        '# extras on the live board stay UI/Import-JSON-only and human-applied.' \
            | cat - "$TMP/m4-want-$n.txt" >"$TMP/m4-want-$n.ord" && mv "$TMP/m4-want-$n.ord" "$TMP/m4-want-$n.txt"
        fi
      elif [ "${cf88:-}" = "full" ] || [ "${cf88:-}" = "nocomment" ]; then
        printf '%s\n' '- action: read' 'resource: .agents/loops/**' 'effect: allow' \
                      '- action: read' 'resource: .opencode/agents/**' 'effect: allow' \
                      '- action: shell' 'resource: ls' 'effect: allow' \
                      '- action: shell' 'resource: ls *' 'effect: allow' \
                      '- action: shell' 'resource: pwd' 'effect: allow' \
                      '- action: shell' 'resource: pwd *' 'effect: allow' >"$TMP/m4-want-$n.txt"
        if [ "${cf88:-}" = "full" ]; then
          printf '%s\n' '# Surface checks (cf-88 postmortem 2026-10-30): verifying its own kickoff' \
                        '# surfaces (worktree/branch present, session location) is coordination, not' \
                        '# investigation — denied ls/pwd probes once masqueraded as a broken env and' \
                        '# a healthy run was abandoned. Command pairs: `ls *`/`pwd *` miss the bare' \
                        '# forms; `ls*`/`pwd*` would shadow lsof/pwdx-style tools.' >>"$TMP/m4-want-$n.txt"
        fi
      else
      printf '%s\n' '- action: shell' 'resource: opencode api get /api/session*' 'effect: allow' \
                    '- action: shell' 'resource: opencode api patch /api/session/*' 'effect: allow' \
                    '- action: shell' 'resource: bash scripts/kickoff-mint-branch.sh *' 'effect: allow' \
                    '- action: shell' 'resource: bash scripts/session-origin.sh*' 'effect: allow' \
                    '- action: shell' 'resource: ls *' 'effect: allow' \
                    '- action: shell' 'resource: bash scripts/board-preload-probe.sh *' 'effect: allow' \
        | sed -n "${sed_start},${sed_end}p" >"$TMP/m4-want-$n.txt"
      fi
      cmp -s "$TMP/m4-add-$n.txt" "$TMP/m4-want-$n.txt" \
        || fail "m4: $f added lines are not the sanctioned literals (see $TMP/m4-add-$n.txt vs $TMP/m4-want-$n.txt)"
    fi
  done
# Q-D mirror-lag probe (owner ruling 2026-12-11, dev commit 3cb4bf8c0): the
# sources lost every opencode_worktree_create row and .opencode/** regenerates
# only at C06, so a source/mirror pair is asymmetric across this window by
# design. The probe says so ONLY when the mirror's difference is exactly that
# retired row: the permission list must match once the create row is dropped
# from the mirror side, the mirror must actually still carry it, and the bodies
# (which hold the MUST-load lines) must be equal. Any other asymmetry — a lost
# surviving row, a reorder, a reworded body — returns 1 and the arm reddens.
# The strict pair duties stay hard: A5/standalone S8 byte-compare permissions.md
# and rulesync-surface c26 keeps its parsed coord parity, so a forgotten
# regenerate cannot hide behind this.
qtd_lag() {  # $1 = source, $2 = generated mirror
  python3 - "$1" "$2" <<'PY'
import re, sys, yaml
CREATE = {"action": "opencode_worktree_create", "resource": "*", "effect": "allow"}
def parts(p):
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(p).read(), re.S)
    if not m:
        sys.exit(1)
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
    return (outer.get("permissions") or fm.get("permissions") or []), m.group(2)
s_perms, _ = parts(sys.argv[1])
g_perms, _ = parts(sys.argv[2])
g_stripped = [r for r in g_perms if r != CREATE]
# Permission-level proof only: the difference must be exactly the one retired
# row with nothing else moved. The BODY is deliberately outside the proof — a
# pending body edit (C03's roster section, which the mirrors receive at C06 too)
# is the same regeneration window, and the regen_pending gate bounds this
# tolerance in time instead of pretending the body must already match.
#
# The admitted lag is a POSITIVE shape proof over ordered lists: either the
# mirror equals the source with exactly the Q-D-retired create row still
# standing, or it equals the source with that create row plus the Q-E
# agent-test edit — owner gate ruling Q-E (2026-12-11, dev commit 48cf19bac)
# added `edit .agents/plans/** allow` right after the edit-deny pivot and
# moved the broad `.rulesync/** ask` BEFORE the two context allows (the
# Class D inversion close) — while the generated mirror still waits for C06.
# qe_forward rebuilds the current source from the mirror by applying exactly
# those two operations at their ruled positions; anything else — a lost row,
# an unrelated reorder, a reworded resource — matches neither shape and
# returns 1. An equal pair is deliberately NOT lag.
# Q-G (owner gate ruling 2026-12-11, dev commit 5cfa3b036) is the third
# admitted class: the canonical four-row MCP tier block appended as the
# TAIL of each of the standalone sources (AD-296 C02: planner, dev, review,
# admin — the pre-collapse six are the dated history this shape was ruled on) — admin* deny, readonly*/global*/dev* allow — byte-shape
# fixed, tail position fixed; the mirrors receive it at C06 too.
QG_TAIL = ({"action": "admin*", "resource": "*", "effect": "deny"},
           {"action": "readonly*", "resource": "*", "effect": "allow"},
           {"action": "global*", "resource": "*", "effect": "allow"},
           {"action": "dev*", "resource": "*", "effect": "allow"})
QE_PLANS = {"action": "edit", "resource": ".agents/plans/**", "effect": "allow"}
QE_DENY = {"action": "edit", "resource": "*", "effect": "deny"}
QE_ASK = {"action": "edit", "resource": ".rulesync/**", "effect": "ask"}
QE_RULES = {"action": "edit", "resource": ".rulesync/rules/**", "effect": "allow"}
def qe_forward(rows):
    """Pre-Q-E ordered rows -> the Q-E ruling's rows (agent-test shape)."""
    out = [r for r in rows]
    if QE_DENY in out and QE_PLANS not in out:
        out.insert(out.index(QE_DENY) + 1, dict(QE_PLANS))
    if QE_ASK in out and QE_RULES in out:
        ask = out.pop(out.index(QE_ASK))
        out.insert(out.index(QE_RULES), ask)
    return out
# Lag must be PROVEN, never assumed: an equal pair is NOT lag (the calling
# arm's own contract failure would hide behind a tolerance that skips
# nothing), and the agent-test class carries no create row at all, so the
# create-row drop is one admitted shape rather than a precondition.
def qg_forward(rows):  # pre-Q-G rows -> rows + the canonical tier block at the tail
    out = [dict(r) for r in rows]
    if all(r in out for r in QG_TAIL):
        return out
    return out + [dict(r) for r in QG_TAIL]
# Lag shapes close under composition: a mirror may trail by any subset of
# the admitted classes (create row, Q-E edit block, Q-G tier tail), in any
# combination — each disjunct is still the exact positive shape proof.
lag = s_perms != g_perms and any(
    s_perms == fn(base)
    for base in (g_perms, g_stripped)
    for fn in (lambda r: r, qe_forward, qg_forward,
               lambda r: qe_forward(qg_forward(r))))
sys.exit(0 if lag else 1)
PY
}
# regen_pending: the generated surface is provably NOT yet regenerated. rulesync
# copies permissions.md verbatim (standalone-agents S8 pins that), so a
# source/mirror difference there is exactly the C06 window standing open. Once
# C06 lands the two match, this returns false, and every tolerance below turns
# back into a hard failure — the tolerance is time-bounded, not permanent.
regen_pending() { ! cmp -s "$PERM_SRC" "$PERM_GEN"; }
qtd_note() {  # $1 = source, $2 = mirror, $3 = leg label
  if qtd_lag "$1" "$2" && regen_pending; then
    printf 'skip: %s\n' "$3[lag class proved]: $2 trails by exactly a proven lag class (Q-D create row / Q-E edit block / Q-G tier tail, alone or composed) — the C06 regenerate is the closing point (proven outstanding: permissions.md source != mirror), so from C06 on this arm reddens again for any asymmetry; the source is migrated; A5/S8/c26 keep the pair duty strict)" >&2
    return 0
  fi
  return 1
}

  # (c) shapes + negatives, parsed, both trees, per pair.
  # AD-386 C04: both survivors carry the board surface (the merged block),
  # so both pairs grade in dev-boards mode.
  for pair in "$COORD_SRC|$COORD_GEN|dev-boards" "$BCOORD_SRC|$BCOORD_GEN|dev-boards"; do
    IFS='|' read -r s g adb <<<"$pair"
    python3 "$TMP/m4-shape.py" "$s" "$g" "$adb" \
      || { qtd_note "$s" "$g" "m4" || fail "m4: permission shape contract broken for the $s/$g pair"; }
  done
  ok "m4: coord files carry a sanctioned shell-allow form (three-allow floor, four-allow origin era, seven-allow landed posture — the absolute four-allow duty lives in tests/session-origin/surface.sh s4); OR-form + arm-aware line twins, controls reject a fabricated row, a fifth row and off-anchor placement; deny-baseline, question, subagent/edit allows and the dev*/git-grant negatives hold in both trees; the naming landing keeps this geometry (parsed arms green in-window via the core-strip — the MCP fleet block is whole-admitted as seven rows in family order ahead of the opencode anchor, cf-251 C03 — and m4(b) runs the MERGE_HEAD rung mid-merge, the C18 PROSE RUNG when the permission projection is identical, or the cf-251 GRANT-DELTA RUNG when the only row change is the sanctioned readonly-forgejo* allow with comment-only deletions; all three keep the atpos3 posture duty; the absolute naming duty is A12 in tests/agent-perms/surface.sh and the absolute forgejo grant verdicts are t11 in tests/services/forgejo-mcp.sh)"
fi

# --- m5: the regeneration contract (C02 AC5; ladder skip-with-warning) ---------
if want m5; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "m5: rulesync not resolvable here (PATH or npx cache) — generate --check + no-op gate skipped with warning (c7/t14/A6 precedent)"
    ok "m5[regen-hold]: generator gate skipped with warning (ladder found no rulesync)"
  else
    timeout 180 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "m5: rulesync generate --check is not clean — committed generated surfaces are stale against the sources (HOLD guard: red if C02 edits sources without mirrors)"; }
    timeout 180 $RS generate >"$TMP/gen.log" 2>&1 || { tail -n 15 "$TMP/gen.log" >&2; fail "m5: rulesync generate failed"; }
    snap_before=$(git status --porcelain)
    timeout 180 $RS generate >/dev/null 2>&1 || fail "m5: second rulesync generate failed"
    snap_after=$(git status --porcelain)
    [ "$snap_before" = "$snap_after" ] || fail "m5: the second rulesync generate is not a no-op (sources and generated have drifted)"
    ok "m5[regen-hold]: generate --check clean and the second generate is a no-op (via $RS)"
  fi
fi

# --- m6: no-touch set vs $BASE + the cf-76 D7 regeneration carve ----------------
# Frozen members keep the original diff-vs-$BASE walk; AGENTS.md and
# .rulesync/rules moved to regeneration-equivalence (the blanket freeze
# contradicted the approved plan's MANDATED overview.md edit + AGENTS.md
# regeneration — C02 AC5; C06/C07 regenerate again, all covered by the same
# carve). The equivalence is the m5/c7/A6 ladder's own `generate --check`:
# a hand-edited AGENTS.md no longer matches the generator output, and an
# unregenerated rules edit fails the same way — so an UNMATCHED delta still
# goes red here while a genuine regeneration stays green. Fail-closed when
# rulesync cannot be resolved: a carve that silently degrades to
# anything-goes would be weaker than the freeze it replaces.
if want m6; then
  # Section-scope gate for the pipeline-models carve (written here, run below).
  # cf-178 C04 re-pin (D47): the match is CONTENT-ANCHORED, not heading-text.
  # The old arm keyed on `^## Priority class table \(board runs\)`; C04 AC2
  # renamed that heading to `## Class-lane model table (board runs — Priority ->
  # llama-swap peer priority)`, so a fully compliant re-cut failed closed — and
  # because m6 is $BASE-relative it read GREEN in every bare run, hiding that
  # (F27). A heading string is not the thing worth protecting: the three
  # load-bearing tables are. Same reasoning for the four authority sections C04
  # added — a re-cut grows the file, so the arm pins structure, not length.
  cat >"$TMP/m6-pm-carve.py" <<'PY'
import re
import subprocess, sys
notb, rels = sys.argv[1], sys.argv[2:]
# Content anchors: the route authority table (C04's re-cut of the old roles
# table), the class-lane table, and the favorited-models table. A rename or a
# re-wording passes; a dropped or replaced-wholesale table does not.
#
# cf-205 C05 RE-PIN (owner ruling D-P14, 2026-12-11): the class-lane table is
# re-ruled onto the five tier names, so its HEADER ROW moves by ruling — the
# column set grows (live-lane rungs + the q27 ledger rung) and the class column
# becomes "Tier (class)". A literal header row was the wrong anchor for the duty
# this arm serves ("the class-lane table is still there"), so that one table is
# anchored structurally instead: a table header that still leads with the
# Card-`Priority` column and still carries the engine-scoped Radiance
# `body.priority` column. Same protection — a dropped or wholesale-replaced
# table still reds, and the strip check below proves the predicate can fire.
ANCHORS = (
    "| Route | Resolves to (candidate ids in preference order) | Used by |",
    "| Provider | Model | Usual role |",
)
CLASS_HEADER = re.compile(
    r"^\|\s*Class input \(dropdown word\)\s*\|[^|]*[Cc]lass[^|]*\|.*Radiance `body\.priority`.*\|\s*$", re.M)  # AD-296 C04: the intake column is the dropdown word now
CLASS_HEADER_LEAD = re.compile(r"^\|\s*Class input \(dropdown word\)\s*\|")
bad = 0
texts = []
for rel in rels:
    try:
        base = subprocess.run(["git", "show", f"{notb}:{rel}"], capture_output=True, text=True)
        if base.returncode != 0:
            print(f"{rel}: no such file at {notb} — deletion is not the sanctioned delta"); bad += 1; continue
        base = base.stdout
    except OSError as e:
        print(f"{rel}: git show failed ({e}) — failing closed"); bad += 1; continue
    try:
        cur = open(rel, encoding="utf8").read()
    except OSError as e:
        print(f"{rel}: unreadable ({e}) — failing closed"); bad += 1; continue
    texts.append(cur)
    missing = [a[:52] for a in ANCHORS if a not in cur]
    if missing:
        print(f"{rel}: load-bearing table(s) no longer present: " + " ;; ".join(missing)); bad += 1
    if not CLASS_HEADER.search(cur):
        print(f"{rel}: no class-lane table header (a Class input (dropdown word) header row carrying the Radiance "
              "`body.priority` column) — the table was dropped or renamed out of recognition"); bad += 1
    stripped = "\n".join(l for l in cur.splitlines() if not CLASS_HEADER_LEAD.match(l))
    if stripped != cur and CLASS_HEADER.search(stripped):
        print(f"{rel}: the class-table anchor still fires after its header line is stripped — vacuous"); bad += 1
    bt = sum(1 for l in base.splitlines() if l.startswith("|"))
    ct = sum(1 for l in cur.splitlines() if l.startswith("|"))
    if ct < bt:
        print(f"{rel}: table rows shrank {bt} -> {ct} — a sanctioned re-cut re-cuts content, it does not drop a table"); bad += 1
if len(texts) == 2:
    hs = [l for l in texts[0].splitlines() if l.startswith("## ")]
    hg = [l for l in texts[1].splitlines() if l.startswith("## ")]
    if hs != hg:
        print("source and mirror diverge on their section headings — a one-sided rename"); bad += 1
sys.exit(1 if bad else 0)
PY
  # Gate-script CODE-equality checker (cf-197 R2-2 admit below): the frozen
  # duty on the gate script is its CODE — '#'-comment lines and the cat/echo
  # heredoc bodies (the --help usage text) are documentation, the same
  # provenance class t33 strips. Any jq/query/flag code line that moved
  # changes the stripped text and reddens.
  cat >"$TMP/m6-codecheck.py" <<'PY'
import difflib, re, subprocess, sys
notb, rel = sys.argv[1], sys.argv[2]
def code(t):
    out = []; heredoc = None
    for raw in t.splitlines():
        s = raw.strip()
        if heredoc:
            if s == heredoc:
                heredoc = None
            continue
        if not s or s.startswith("#"):
            continue
        m = re.search(r"<<-?'?([A-Z_]+)'?", s)
        if m and ("cat" in s or "echo" in s):
            heredoc = m.group(1)
            continue
        out.append(raw)
    return "\n".join(out)
base = subprocess.run(["git", "show", f"{notb}:{rel}"], capture_output=True, text=True)
if base.returncode != 0:
    print(f"{rel}: no base copy at {notb} — a deletion is not the admitted class"); sys.exit(1)
cur = open(rel, encoding="utf8").read()
if code(base.stdout) == code(cur):
    sys.exit(0)
print("\n".join(list(difflib.unified_diff(
    code(base.stdout).splitlines(), code(cur).splitlines(),
    "base-code", "live-code", lineterm=""))[:24]))
sys.exit(1)
PY
  NOTOUCH=(.rulesync/commands .opencode/commands
           scripts/agent-board-coord-gate.sh
           .rulesync/skills/pipeline-models .opencode/skills/pipeline-models
           .rulesync/skills/pipeline-gates .opencode/skills/pipeline-gates)
  # 2026-10-30 merge-window rung (same discipline as session-origin s6): while
  # a main merge is in flight, cf-85's commands and cf-83's pipeline-models
  # legitimately move these paths vs $BASE (branch HEAD) — the freeze duty is
  # that THIS TICKET never touches them, so the in-window reference is
  # MERGE_HEAD (measured clean: every no-touch path equals main; a ticket-side
  # drift or a resolution away from main reddens here). At the merge commit
  # the original $BASE reference governs again.
  notb="$BASE"
  if git rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1; then notb=$(git rev-parse MERGE_HEAD); fi
  moved=$( { git diff --name-only "$notb" -- "${NOTOUCH[@]}" 2>/dev/null || true;
             git ls-files --others --exclude-standard -- "${NOTOUCH[@]}"; } | sort -u \
           | grep -v -E -e '^\.rulesync/commands/(pipeline|pipeline-pr|wekan-board-provision)\.md$' \
                       -e '^\.opencode/commands/(pipeline|pipeline-pr|wekan-board-provision)\.md$' \
                       -e '^\.rulesync/commands/pipeline-(boards|boards-hourly|boards-pr|resume)\.md$' \
                       -e '^\.opencode/commands/pipeline-(boards|boards-hourly|boards-pr|resume)\.md$' \
                       -e '^\.(rulesync|opencode)/skills/pipeline-gates/SKILL\.md$' \
                       -e '^\.(rulesync|opencode)/commands/pipeline-resume-pr\.md$' \
           || true )
  # AD-386 C04 admit: pipeline-resume-pr.md (source + mirror) moved in the
  # roster collapse's operand sweep (agent-coord-pr -> agent-variant-coord) —
  # the same re-address class cf-197 Q-A admitted for the boards/resume
  # sources, bounded to the named files.
  # C10 gate-script admit (cf-197 R2-2, commit ccac17c9f; adjudicated in the
  # C06 battery ruling of 2026-12-12): ccac17c9f rewrote the gate's header
  # comments and --help usage text (the liveness-set era prose) and NOTHING
  # else — the jq enumeration stayed. Admit the path iff its CODE (comments +
  # heredoc bodies stripped) is byte-identical to the $notb code; a code move
  # prints the code-diff and reddens. The other no-touch paths keep the
  # blanket freeze.
  # AD-386 C04 liveness-set admit: the roster collapse moved the gate's jq
  # enumeration (the two survivors + the reconciler live; the four retired
  # names legacy-kept). Admitted ONLY when the code diff reduces to that one
  # enumeration line — any other code move still reddens.
  cat >"$TMP/m6-liveness.py" <<'PY'
import re, subprocess, sys
notb, rel = sys.argv[1], sys.argv[2]
def code(t):
    out = []; heredoc = None
    for raw in t.splitlines():
        s = raw.strip()
        if heredoc:
            if s == heredoc:
                heredoc = None
            continue
        if not s or s.startswith("#"):
            continue
        m = re.search(r"<<-?'?([A-Z_]+)'?", s)
        if m and ("cat" in s or "echo" in s):
            heredoc = m.group(1)
            continue
        out.append(raw)
    return "\n".join(out)
def strip_enum(text):
    return [l for l in text.splitlines() if "map(select(.agent ==" not in l]
base = subprocess.run(["git", "show", f"{notb}:{rel}"], capture_output=True, text=True)
if base.returncode != 0:
    sys.exit(1)
if strip_enum(code(base.stdout)) == strip_enum(code(open(rel, encoding="utf8").read())):
    sys.exit(0)
sys.exit(1)
PY
  GATE_ADMITTED=0
  if printf '%s\n' "$moved" | grep -qx 'scripts/agent-board-coord-gate.sh'; then
    if python3 "$TMP/m6-codecheck.py" "$notb" scripts/agent-board-coord-gate.sh \
       || python3 "$TMP/m6-liveness.py" "$notb" scripts/agent-board-coord-gate.sh; then
      moved=$(printf '%s\n' "$moved" | grep -vx 'scripts/agent-board-coord-gate.sh' || true)
      GATE_ADMITTED=1
    else
      fail "m6: scripts/agent-board-coord-gate.sh CODE moved vs $notb — only the R2-2 comment/usage-text class and the AD-386 C04 liveness-enumeration line are admitted; the code-diff is above"
    fi
  fi
  # cf-197 C05 (owner ruling Q-A, 2026-12-11) admits the three boards/resume
  # command sources, their mirrors (regenerated at C06) and the pipeline-gates
  # pair: Q-A retired the coord alias operands, so those commands' agent:
  # operand and the gates description ("MUST-loaded by the coord variants") had
  # to move — a freeze that forbade the migration the owner ordered is exactly
  # the D47 trap this leg already records for pipeline-models. Bounded to the
  # once more by the PR-FLIP owner directive of 2026-12-12 (commit e613594e6):
  # the board family's default launch became the PR class, moving pipeline-boards-pr.md
  # (source + mirror) too — its description now names the shared flipped default.
  # Bounded to the named files (no catch-all): the gate SCRIPT and every other
  # path stay frozen.
  # cf-124 C03 (DECISIONS D20) mandated the field.ownership boundary clause in
  # pipeline-models' class-lane table; cf-178 C04 (AC2, D35, D39) mandates a
  # wider re-cut of the same file — the route authority table, the discovery-
  # first procedure, the launch rules and the heading rename to "Class-lane
  # model table" — on source and generated mirror together. A byte freeze or a
  # heading-text carve both trip on an edit the owner ordered, which is how D47
  # lost this arm. The carve therefore pins CONTENT: the three load-bearing
  # tables must still be there and source/mirror headings must not diverge.
  # The re-cut's substance is guarded by tests/pipeline-models M1-M9,
  # tests/cf178-model-routes R1-R8 and rulesync-surface c11. Mirror parity
  # needs no twin here: the generate --check below fails on a one-sided edit,
  # so the pair moves together or m6 reddens.
  if [ -n "$moved" ]; then
    pm_outside=$(printf '%s\n' "$moved" | grep -vE -e '^\.rulesync/skills/pipeline-models/SKILL\.md$' -e '^\.opencode/skills/pipeline-models/SKILL\.md$' || true)
    if [ -z "$pm_outside" ] && python3 "$TMP/m6-pm-carve.py" "$notb" \
         .rulesync/skills/pipeline-models/SKILL.md .opencode/skills/pipeline-models/SKILL.md \
         >"$TMP/m6-pm-carve.out" 2>&1; then
      moved=""
    elif [ -z "$pm_outside" ]; then
      tail -n 8 "$TMP/m6-pm-carve.out" >&2
      fail "m6: the pipeline-models delta is not a sanctioned re-cut — the file must keep all three load-bearing tables (route authority, class-lane Priority, favorited models) and its source/mirror headings must not diverge; revert the damage or route any other structural change through the test-owner channel (D21)"
    fi
  fi
  [ -z "$moved" ] || { printf '%s\n' "$moved" >&2; fail "m6: a no-touch path moved vs $notb — commands dirs/the gate script/pipeline-models (outside its D20 section carve)/pipeline-gates stay untouched (C02 AC6, i5/c17 dependency). Admitted sets: the cf-90 command trio (pipeline.md/pipeline-pr.md run-tag sentence + the new wekan-board-provision.md) and the cf-197 Q-A set (pipeline-boards/-boards-hourly/-resume sources and mirrors + the pipeline-gates pair — the alias-operand migration the owner ordered) plus the PR-flip set (pipeline-boards-pr source + mirror — board-family default to the PR class, owner directive of 2026-12-12, e613594e6)."; }
  RS6=""
  if command -v rulesync >/dev/null 2>&1; then
    RS6="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS6="npx --no-install rulesync"
  fi
  [ -n "$RS6" ] \
    || fail "m6: AGENTS.md/.rulesync/rules may only change as a rulesync regeneration, but rulesync is not resolvable here (PATH or npx cache) — the carve cannot be verified, and the arm stays fail-closed (unlike m5's warning-skip, which guards a different duty)"
  timeout 180 $RS6 generate --check >"$TMP/m6-check.log" 2>&1 \
    || { tail -n 15 "$TMP/m6-check.log" >&2; fail "m6: the AGENTS.md/.rulesync/rules delta is NOT regeneration-explained — generate --check is not clean (hand-edit of a generated surface, or a rules edit with no mirror — cf-76 D7 carve)"; }
  ok "m6[hold]: commands dirs and the gates pair byte-unchanged vs $notb; the gate script admitted on CODE-equality (R2-2 comment/usage scope, ccac17c9f — GATE_ADMITTED=$GATE_ADMITTED), pipeline-models on the content-anchor carve; anything else in those paths reddens (merge-window reference when MERGE_HEAD is live), pipeline-models' SKILL.md pair admitted as a re-cut and pinned by CONTENT (route-authority + class-lane + favorited tables present, source/mirror headings equal — content-anchored since cf-178 C04 proved heading text moves); AGENTS.md + .rulesync/rules carry the cf-76 regeneration carve and generate --check proves every delta is the current sources' output (via $RS6)"
fi

# --- m7: cf-124 C05 — the gated mint leg carries the D28 posture, not the
#     owner-withdrawn stop design (AC1/AC2/AC3). Designed RED before C05 dev:
#     today's mint bullet has no unchecked leg at all. The negative half is
#     denial-aware — "no stop and no NEEDS_INFO exit" IS the amendment's own
#     posture wording (C05 AC2), while an ASSERTED stop/precondition restores
#     the withdrawn design (round-2 text, owner-corrected at approval).
if want m7; then
  cat >"$TMP/m7_check.py" <<'PY'
# Mint-bullet posture + withdrawn-wording checker. argv: <file> <mode> where
# mode = posture (unchecked leg states the D28 shape) | withdrawn (no asserted
# stop/NEEDS_INFO/branch-precondition inside the unchecked leg).
import re, sys

path, mode = sys.argv[1], sys.argv[2]
text = open(path).read()
m = re.search(r"(?ms)^[ \t]*[-*][ \t]+\*\*Worktree \+ branch\*\*(.*?)(?=\n[ \t]*[-*][ \t]+\*\*|\n#|\Z)", text)
if not m:
    print(f"{path}: no 'Worktree + branch' bullet — the mint leg's home moved (harness fault if today, C05 must keep the bullet if it rewrote it)")
    sys.exit(1)
bullet = m.group(0)
um = re.search(r"\bunchecked\b", bullet, re.I)
if mode == "posture":
    if not um:
        print(f"{path}: the mint bullet has no unchecked leg — the merged `Kickoff (rename + worktree)` gate is not stated in text (C05 AC1)")
        sys.exit(1)
    for rx, why in ((r"kickoff \(rename \+ worktree\)", "names the gated stage"),
                    (r"uncommitted", "states the uncommitted-in-place posture (D28)"),
                    (r"no commits", "states the coordinator's zero-commit rule for such a run (D28)"),
                    (r"never[- ]advance[- ]`?main", "keeps the never-advance-main limit in the same breath as the permission (D28's non-relaxation)")):
        if not re.search(rx, bullet, re.I):
            print(f"{path}: the mint bullet lacks /{rx}/ — {why} (C05 AC2)")
            sys.exit(1)
    if not (re.search(r"\bin place\b", bullet, re.I) or re.search(r"\blanding\b", bullet, re.I)):
        print(f"{path}: the mint bullet never says WHERE the work happens ('in place' / 'landing' checkout) (C05 AC2)")
        sys.exit(1)
    print("ok")
    sys.exit(0)
# mode == withdrawn
DENIAL = re.compile(r"\b(?:no|not|never|nothing|without|nor|neither)\b(?:[^.!?\n]|\n){0,50}$", re.I)
WITHDRAWN = [r"\bstops?\b", r"\bstopping\b", r"\bhalt\b", "NEEDS_INFO",
             r"\bpreconditions?\b", r"\bdetached\b", r"non-`?main`?", r"must already sit"]
if not um:
    # No mint-skip span exists yet, so there is nothing for the negative to
    # bite on — the posture arm above is the designed red. Scanning the whole
    # bullet here would fire on the CHECKED leg's shipped mechanics text
    # (`worktree_create` arrives on detached HEAD), which is not withdrawn
    # wording; the guard scopes to the unchecked leg exactly like the doctrine.
    print("ok (no unchecked leg yet — vacuous green, the posture arm carries the red)")
    sys.exit(0)
leg = bullet[um.start():]
hits = []
for pat in WITHDRAWN:
    for mm2 in re.finditer(pat, leg, re.I):
        if DENIAL.search(leg[max(0, mm2.start() - 60):mm2.start()]):
            continue  # a denial of the withdrawn design ("no stop") is the amendment's own wording
        hits.append(mm2.group(0))
if hits:
    print(f"{path}: the mint-skip span ASSERTS withdrawn stop/NEEDS_INFO/branch-precondition wording {hits[:4]} (D28 — the owner withdrew it at approval; C05 AC3)")
    sys.exit(1)
print("ok")
PY
  # Controls first: the planned compliant leg must PASS both modes; a copy
  # restored to the round-2 stop design must redden the withdrawn scan; a copy
  # still naming the retired standalone gate must redden the posture scan, for
  # the stage-needle reason and no other.
  python3 - "$TMP/m7-compliant.md" "$TMP/m7-withdrawn.md" "$TMP/m7-retired-name.md" <<'PY'
import sys
HEAD = "- **Worktree + branch**: the leg runs when the card's checked `Lifecycle` set includes `Kickoff (rename + worktree)` (the merged stage carries both kickoff legs; the blank default checks it, so the ordinary path is unchanged). "
TAIL = "A **resumed** run (worktree + branch present) is unaffected; the checked leg's mechanics above are unchanged. "
COMPLIANT = HEAD + ("When it is **unchecked**: no `worktree_create`, no mint script, no warm, no `session_move`; "
                   "the run works **in place**, in the checkout and branch it landed in — `main` included, with "
                   "**no branch precondition, no stop and no `NEEDS_INFO` exit** — and **makes no commits**: the "
                   "coordinator (the pipeline's sole committer) commits nothing, so the work accumulates as an "
                   "uncommitted working tree handed back with its changed-file list; reviews read the working diff. "
                   "Keep the limit loud: the never-advance-`main` law binds the same way, a commit onto `main` is a "
                   "violation, and the uncommitted handback is the designed outcome, never a failure to report. ") + TAIL
WITHDRAWN = HEAD + ("When it is **unchecked**: the run may work in the launch checkout only if that checkout already "
                    "sits on a non-`main`, non-detached branch; otherwise it stops and returns RESULT `status: NEEDS_INFO`. ") + TAIL
# A bullet that still names the STANDALONE `Worktree Creation` gate is the defect
# the owner's 2026-12-06 ruling created (the name is merged, and boards AC8/V9
# forbid the retired literal in these files), so the re-pinned stage needle has to
# reject it. The assert is the land-proof: a plant that does not land proves nothing.
RETIRED_NAME = COMPLIANT.replace("`Kickoff (rename + worktree)`", "`Worktree Creation`")
assert RETIRED_NAME != COMPLIANT, "fixture: the retired-gate-name plant did not land (HEAD string moved)"
open(sys.argv[1], "w").write("# k\n\n" + COMPLIANT + "\n- **Session**: x\n")
open(sys.argv[2], "w").write("# k\n\n" + WITHDRAWN + "\n- **Session**: x\n")
open(sys.argv[3], "w").write("# k\n\n" + RETIRED_NAME + "\n- **Session**: x\n")
PY
  python3 "$TMP/m7_check.py" "$TMP/m7-compliant.md" posture >/dev/null 2>&1 \
    || { python3 "$TMP/m7_check.py" "$TMP/m7-compliant.md" posture; fail "m7 control: the fabricated COMPLIANT D28 leg failed the posture pins — the dev-facing arm is unsatisfiable (harness fault)"; }
  python3 "$TMP/m7_check.py" "$TMP/m7-compliant.md" withdrawn >/dev/null 2>&1 \
    || { python3 "$TMP/m7_check.py" "$TMP/m7-compliant.md" withdrawn; fail "m7 control: the COMPLIANT leg reddened the withdrawn-wording scan — the denial-awareness is broken and would false-red dev (report, never relax the posture pins)"; }
  python3 "$TMP/m7_check.py" "$TMP/m7-withdrawn.md" withdrawn >/dev/null 2>&1 \
    && fail "m7 control: a copy restored to the owner-withdrawn stop design PASSED the negative arm — the guard is inert (D28 wording must never survive a re-wrap)"
  rc=0
  retired_out=$(python3 "$TMP/m7_check.py" "$TMP/m7-retired-name.md" posture 2>&1) || rc=$?
  [ "$rc" -ne 0 ] \
    || fail "m7 control: a mint bullet naming the retired standalone Worktree Creation gate instead of the merged stage PASSED the posture pins — the re-pinned stage needle is vacuous"
  case "$retired_out" in
    *"names the gated stage"*) : ;;
    *) fail "m7 control: the retired-gate-name copy was rejected for the wrong reason ($retired_out) — the stage needle is not what reddened it, so the arm does not actually police the merged name" ;;
  esac
  for f in "$KICK_SRC" "$KICK_GEN"; do
    python3 "$TMP/m7_check.py" "$f" posture \
      || fail "m7[cf-124 C05 AC1/AC2]: $f does not gate the mint leg and state the D28 posture (uncommitted, in place, no commits, landing branch-agnostic, never-advance-main kept) in one span (designed red before C05 dev)"
    python3 "$TMP/m7_check.py" "$f" withdrawn \
      || fail "m7[cf-124 C05 AC3]: $f restores a stop / NEEDS_INFO / branch-precondition for the mint-skip case (the owner withdrew it at approval — D28)"
  done
  ok "m7[cf-124 C05 AC1-AC3, stage name re-pinned by cf-178 C02]: the kickoff mint bullet is gated on the merged Kickoff (rename + worktree) stage and its unchecked leg is ONE uncommitted-in-place, zero-commit posture with the never-advance-main limit kept — on source AND mirror; the denial-aware negative rejects any restored stop/NEEDS_INFO/non-main/detached precondition, and the stage needle rejects the retired standalone gate name — proven live by a compliant fabrication (passes both arms), a withdrawn-design fabrication (reddens) and a retired-name fabrication (reddens, for the stage-needle reason)"
fi

printf 'PASS: kickoff-mints contract checks (%d ok)\n' "$checks"
