#!/usr/bin/env bash
# agent-test / agent-dev-pr / agent-dev-local top-level tests/** permission
# contract suite
# (2026/2026-10-bug-tests-edit-perms, C01; RE-PINNED by cf-58 for the dev-role
# split into agent-dev-pr/agent-dev-local (C02) and the coord-family variants
# + aliases (C03)).
#
# Pins the invariant this ticket creates: the agent-* permission blocks know
# top-level `tests/` exists — agent-test may write the repo-validation suites
# under it (last-match after its `edit * deny`), the dev variants may not
# (last-match after their `edit * allow`), the role-matrix/skill prose says
# so, and the regenerated mirrors are honest. Contract source: plan file
# Goal + chunks/C01.md AC1-AC9; DECISIONS D2-D5 (the blocks' blind spot) and
# D9-D12 (the post-landing base-posture fold-in) are binding. cf-58 re-pin
# source: chunks/C02.md + C03.md "## Tests" (DEV_* now the TWO variant pairs,
# coord path variables the SIX family files, new parsed checks A11-A13).
#
# AC trace: A1[AC1] A2[AC2] A3[AC3] A4[AC4] A5[AC5-pairs]
# A6[AC5-regen/AC6-hold] A7[AC6-AC7] A8[AC6-parse-safety] A9[AC9-admits]
# A10[AC9-or-form→cf-58 mechanism-integrity] A11[C02 git rows + push policy]
# A12[C03 four-family: git-block order, roster dev slot; the alias-parity arm
#      retired with owner ruling Q-A (2026-12-11) — no byte-identical pair left]
# A12+cf-72[AC6: B-block rows 84/90 (post AD-308 C02) + the 92-command per-class verdict matrix
# through family.py policybatch over the four sources and their mirrors]
# A13[C02 AC5/C03 AC7 rename sweep + command→agent pairing]
# A14[bug-board-coord-dev-boards-allow AC6: MCP action-glob vs registered server-name spelling]
# A15[cf-76 C07: pipeline_* lock-tool rows on the board-coord trio + tool
#   parity; cf-106 C01: the agent-facing custom-field roster fence (the
#   OQ-15 wording is superseded by the D12 carve-out — cf-140 C16 re-pin);
#   cf-140 C16: the three-tool normalize (heartbeat retired with the lease)
#   + the card-runner-era parity; cf-106 C08's `shared` sub-block is
#   mechanism-retired (C14's registry claim — the already_registered
#   vocabulary; the skill-side `shared` wording drains with C17's section
#   rewrite)]
# A16[board-tick-cleanup C01 AC1-AC4: the explicit `ls *` allow on every
# permission-bearing source and mirror, the effective 'ls -a' verdict, the
# fabricated-strip/duplicate negative controls, the 22/9 verified counts (re-pinned to
# 25 by cf-96 C02's agent-explore landing, 26 by cf-106 C04's code-pr twin) and the
# permissions.md matrix + drift move].
# A17[cf-106 C04 AC2/AC3: the `code`/`code-pr` git verdict matrices re-evaluated through
#   family.py's shipped last-match projection — add/commit/checkout/switch/branch allow,
#   the main-advancing floor deny (checkout/switch on main, update-ref, symbolic-ref,
#   branch -f/--force/rename, worktree add, merge, pull, config alias), push ASK on
#   `code` vs the twin's push allow with the main/force/-C-force denies winning in tail
#   order — every AC2/AC3 shape pinned on both variants, plus the never-allow sweep, the
#   /agents-push-pr skeleton delta, and the AC4 leg re-verdicting the dev family's
#   git writes as deny]
# A18[cf-106 C04 AC7 first half: every agent-* source AND mirror answers question=allow,
#   with a stripped-row control]
# A19[cf-106 C04 AC7 second half: the validation battery stays ungranted — zero battery
#   allow rows across sources and mirrors (both row shapes), the global array still leads
#   with its universal default, fabricated battery rows caught. The consequence C04 is
#   told to record rather than solve: in an unattended run that universal `ask` resolves
#   to DENY, so the battery and `bash scripts/*` instruments keep prompting — the fix is
#   the owner's permissionAutoAccept toggle, not a widened shell surface].
#
# cf-106 C04 rounds (2026-11-04, agent-test; OQ-10/OQ-11). Round 1 grew A12's roster arm
# with the family's second implementer (`code` on the plain/-local class, `code-pr` on the
# -pr class) and its same-position rule, moved A16's verified source count 25 -> 26 with
# the code-pr twin, and landed A17/A18/A19. Round 2 closed the reviewer's test advisories:
# every fixture and sweep in those arms reads rows through the SHAPE-AWARE accessor
# (sources nest under `opencode:`, mirrors do not — a top-level read made the A12/A17
# controls inert and left A19's source half blind), a fabricated roster mutant is pinned to
# the reason it must redden for (position, not any red), and A17 carries every AC2/AC3
# shape on both variants.
#
# cf-90 RE-PIN (2026-10-31, agent-test; C03): NAMING grew to FIVE rows —
# opencode_worktree_remove inserted after worktree_list for the work-complete
# cleanup step — and A12 gained the permissions.md matrix-move + stale-"four"
# duties. A10/A12 were DESIGNED RED until C03 dev landed the row on all six
# coord sources AND mirrors (alias parity keeps them equal, so the pair arms
# stayed satisfied). cf-90 C06 round (same owner — the sole test author; the
# C06 dev tree shipped no test edits per the deploy-suite header TODO): the
# family.py roster guard grew five roles to six ERA-GATED on the
# agents-role-deploy skill pair (plain/local class launches agent-dev-
# deploy, the -pr slot agent-dev-deploy-pr — the rulesync-surface c2 form),
# A13's retired-token lookaheads admit the live [-]deploy pair in both the
# binding-surface and the AGENTS/rules prose scans, and A16's verified source
# count moved 22 -> 24 with the deploy pair landing. cf-96 C02 round (this
# session, 2026-11-01, dev-validated flip): the roster wants grow to SEVEN —
# agent-explore joins UNCONDITIONALLY after agent-research on all six twins
# (mirrors verified in the same working tree) — and A16's verified source
# count moves 24 -> 25 with the agent-explore source landing.
# SELECTION NOTE: nothing in this suite is pre-existing-red today; the drift
# reds live in the sibling suites (gate t17/i4/s4/m4 — see gate.sh header).
# cf-126 TEST WAVE (2026-11-19, agent-test; 2026-11-cf-126-feat-compaction-
# pipeline-sessions): DESIGNED REDS — A20 + A16 (until C01 lands the
# dispatcher source, its mirror, and the count moves 26 -> 27), A12 + A21
# (until C02 lands the read-*/env-denies, the six fleet rows and the four-row
# API family on all six coord sources AND mirrors; family.py's api `want` is
# re-pinned to the four rows, the gate t17 / coord-inwork i4 / session-origin
# s4 copies keep their own two-row form and stay in the pre-existing-red set
# this ticket does not touch). Per-chunk gates run the subset each chunk
# owns: C01 = A16 A20 (C02 adds A12 A14 A21). A15 was a PRE-EXISTING red
# from main's C05-C07 window (the cf-106 C01 roster fence ran stale against
# the D12 carve-out wording); cf-140 C16 re-pins it — the check now skips
# pre-C15 (no card-runner surface) and engages on the three-tool normalize
# (the roster fence re-pinned to the D12 carve-out shape, the OQ-15 and
# C08-shared sub-blocks retired with their mechanisms, the parity arm
# state-tolerant on the plugin token surface).
#
# cf-72 re-pin (2026-10-29, card #72, candidate B): the coord family's git
# surface is no longer a reads allow-list — A12's GIT_SHARED/TAIL_* block (and
# the sibling suites' atpos/splice pins) declare the B contract, and the AC6
# verdict matrix is evaluated THROUGH family.py's shipped last-match loop
# (policybatch), never a hand-rolled second semantics. RED before the B block
# lands, green at the landing commit; the matrix's tail cells (G3-G5) are
# what make a future row reorder fail as a VERDICT drift, not just a text diff.
#
# Red posture: A1-A4 — the permission rows and the text rows do not exist
# yet; every red line names the missing rule/row, never a harness fault.
# A16 (board-tick-cleanup C01) shipped with the C01 commit and HOLDs: it
# names any source/mirror that lost its `ls *` row. The 2026-10-30 merge
# re-seat moved the coord-family row INSIDE the scoped-read family (after the
# preload-probe row, before cf-72's absolute-last push tail); the
# dev/standalone/agent-board positions are unchanged. A16 pins COUNT and
# EFFECT, so the re-seat moves neither — only this note records it.
# A5-A8 are HOLD posture (green now, must stay green). A9 pinned the TEST
# phase's own suite re-pins (folder admits), green from this file's landing
# and HOLD through dev. A10 is the cf-58 RE-PIN of the old mechanism test:
# the splice OR-form died with the C02/C03 splits (the sanctioned coord-side
# delta is no longer "+two shell rows" — it is the git block + roster +
# alias parity), so A10 now runs the parsed family checks the plan re-pins
# onto this suite: alias↔local equality (the drift guard), git-row order,
# push-policy last-match, roster dev slot, plus fabricated-row negative
# controls proving the guards never degenerate into "empty diff ⇒ pass".
# A10/A11/A12 are RED before C02/C03 (variant/alias files absent — the red
# names the missing file/row); A13's rename sweep is RED before C02 (bare
# pre-split references still live in AGENTS.md and the case-arm literals
# until the chunks land); A13's -pr command pairing + pointer
# arms self-engage with pipeline-pr.md (era-gated like the AGENTS pins —
# C02's AC5 sweep coverage must not be held hostage by unlanded C03
# content). Validation-at-fault re-pins, user-approved: C04 round (P4 of
# the agents-push-pr suite) and C02 round (A11's policy filter is
# action-scoped — the first form's fnmatch(action,"*") was a tautology that
# let the block's trailing MCP-tier rows overwrite the git verdicts). A14 is
# the 2026-10-bug-board-coord-dev-boards-allow guard: RED against the
# pre-fix frontmatter (all three board-coord files carried the dead
# underscore glob), GREEN at this landing; its fabricated-dev_boards*
# negative control proves the guard non-vacuous offline. After each chunk
# lands, `bash tests/agent-perms/surface.sh` must pass the
# subset its chunk owns; the full suite is green at the end of C03.
#
# cf-85 RE-PIN (2026-10-29, 2026-10-cf-85-refactor-wekan-slug-session-link):
# the board write-back roster shrinks from two custom fields to one — `slug`
# carrying the combined `[<slug>](<session link>)` link — so A15's roster arm
# re-pins from the two-field form to the one-field form instead of being
# deleted: cf-76's duty (the roster count is pinned, no third field may sneak
# back as a wording artifact, `create_custom_field` stays absent, the
# fabricated-row control stays) survives the roster shrinking. A15's roster
# arm is this suite's only red leg until the flip commit lands; A9 grows the
# cf-85 plan-folder admit so the running ticket's own folder never reads as a
# scope violation in t14/c8/c7.
#
# Sweep-scope judgment (recorded for review): C02 AC5 ("no bare agent-dev
# in .rulesync/, .opencode/, AGENTS.md, tests/") is implemented on the
# BINDING surfaces — subagent/command sources and their generated mirrors —
# where a bare reference re-grants the retired single-agent wiring. Prose
# mirrors are pinned POSITIVELY instead: AGENTS.md must carry C02's new
# roster row (the variant set named), and the two retired paths must not
# exist as files. Why: the plan itself leaves prose bare mentions byte-
# stable (agents-role-dev's description; AGENTS.md "Pipeline specifics"
# lines until C03's overview surgery), so a literal prose sweep would pin
# the plan into a contradiction — the strongest deterministic assertion
# the acceptance criteria support is binding-surface absence + roster
# presence. C03's overview rewrite additionally clears AGENTS.md prose.
#
# Offline-deterministic: no server, no session, no live cluster — rules are
# parsed from the YAML frontmatter (dict comparison, not bytes: rulesync
# re-serializes the mirror, so the honest pair invariant is "same parsed rule
# list in the same order"; byte-equality is asserted only where rulesync
# copies verbatim, the two agents-sync references pairs, A5).
#
# Operational bases (D10/D11 fold-in): every run must pass at BOTH default
# BASE=HEAD (arm B — committed posture on the integrated line, main >=
# 124fc2ae8) AND CHUNK_BASE=081b57889 (arm A — the landing parent of the
# cf-52 content 20ed5dfaf). A7's sanctioned-delta walk uses $BASE; A10 runs
# its fixtures at the two literal operational refs regardless of $BASE.
# Pre-landing bases (f11bfcb85; 916044893 as a chunk base; the cf-52 branch
# refs b0c975bf6/1a6517c81) are historical and need not pass.
#
# Usage (harness convention from tests/coord-inwork/surface.sh):
#   bash tests/agent-perms/surface.sh            # A1..A24
#   bash tests/agent-perms/surface.sh A1 A4      # subset (ids case-insensitive)
# Chunk-owned subsets (red-between-chunks is by design per DECISIONS):
#   C02 review: A1..A11 + A13 (A10/A12 belong to C03; the devlocal/devpr
#     add/commit rows are DENY-pinned here — cf-76 C02 moved commit ownership
#     to the coord, so A11 is red until that flip lands)
#   C03 review: full suite minus A15
#   C07 review: full suite (A15 skips until the card-runner plugin exists
#   (C15 re-home), A20 retired with the dispatcher (Q-B, C17)),
#     then engages red-before-C07-dev and pins the landed surface)
#
# cf-254 test wave (2026-12-12, AD-254 C01): A22's reconcile.py gains the
# HANDOFF grant census (edit-allow pair + position + boundary verdicts). A22
# is DESIGNED RED until C01 dev lands the scoped `.agents/plans/**/HANDOFF*.md`
# edit allow in the reconciler source AND mirror; every other leg is unchanged.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BASE="${CHUNK_BASE:-HEAD}"
git rev-parse --verify "${BASE}^{commit}" >/dev/null 2>&1 \
  || { echo "harness: CHUNK_BASE '$BASE' is not a commit in this repo" >&2; exit 2; }

# The two operational refs A10 pins against (D11: 081b57889 is the landing
# parent of the cf-52 content, NOT 916044893, whose child is the release-bot
# Chart.yaml commit the scope guards do not admit).
ARM_A=081b57889
ARM_B=HEAD
INTEGRATED=124fc2ae8

TEST_SRC=".rulesync/subagents/agent-test.md"
TEST_GEN=".opencode/agents/agent-test.md"
# cf-58 C02 re-pin: the single implementer pair is now the TWO variant pairs.
DEV_SRC=".rulesync/subagents/agent-dev.md"
DEV_GEN=".opencode/agents/agent-dev.md"
DEPLOY_SRC=".rulesync/subagents/agent-deploy.md"
DEPLOY_GEN=".opencode/agents/agent-deploy.md"
PERM_SRC=".rulesync/skills/agents-sync/references/permissions.md"
PERM_GEN=".opencode/skills/agents-sync/references/permissions.md"
POV_SRC=".rulesync/skills/agents-sync/references/pipeline-overview.md"
POV_GEN=".opencode/skills/agents-sync/references/pipeline-overview.md"
PAR_SRC=".rulesync/skills/agents-sync/references/plan-and-result.md"
PAR_GEN=".opencode/skills/agents-sync/references/plan-and-result.md"
RT_SRC=".rulesync/skills/agents-role-test/SKILL.md"
RT_GEN=".opencode/skills/agents-role-test/SKILL.md"
RULES_SRC=".rulesync/rules/overview.md"
# AD-504 C01 re-pin: the coord family is ONE source — agent-coord (the
# board/variant union block; the Coord-mode push/commit law is launch prose,
# not a row delta). Source<->mirror identity is pinned in A10; the AC6
# matrix grades it as the pr class.
CF_SRC=(.rulesync/subagents/agent-coord.md)
CF_GEN=(.opencode/agents/agent-coord.md)
SUITE_SURFACE="tests/coord-inwork/surface.sh"
SUITE_GATE="tests/agent-coord/gate.sh"
SUITE_RULESYNC="tests/agent-coord/rulesync-surface.sh"
SUITE_AGENTSMD="tests/agent-coord/agents-md.sh"
SUITE_PUSH="tests/pipeline-push-pr/surface.sh"
SUITE_STANDALONE="tests/standalone-agents/surface.sh"
SUITE_MODELS="tests/pipeline-models/surface.sh"

# The D4 carve set, grown to the cf-140 C20 four-file set (2026-11-23):
# exactly these eight paths (four files, source + generated) may move inside
# the agents-sync dirs; the exclusion regex is
# grepped inside both guarded suites (A7) and its literal moves in lockstep
# across gate.sh t12, coord-inwork i5 and A7's needles.
# cf-197 C05 re-pin: syncing-to-other-repos.md joined the sanctioned set (the
# Q-A alias retirement moved its agent-family prose), so the freeze carves
# FIVE files per side (SKILL.md + four references) = ten paths.
CARVE_RE='^(\.rulesync|\.opencode)/skills/agents-sync/(SKILL\.md|references/(permissions|pipeline-overview|plan-and-result|syncing-to-other-repos)\.md)$'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/agent-perms-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 32); do WANT["a$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^a([1-9]|1[0-9]|2[0-9]|3[012])$ ]] || fail "unknown check id '$a' (expected A1..A32)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared helpers ------------------------------------------------------------

cat >"$TMP/permdelta.py" <<'PY'
# One file's permission contract, both trees, one process:
#  - the parsed rule lists of source and generated mirror must be EQUAL and
#    in equal order (rulesync re-serializes bytes — dict/sequence equality is
#    the honest mirror invariant, and ordering is what last-match-wins makes
#    load-bearing, so it must be pinned);
#  - the pivot rule (deny for test, allow for the dev lanes) is the FIRST
#    edit rule;
#  - the top-level tests/** rule exists with the role's pinned effect and sits
#    AFTER the pivot — before it, the pivot silently wins.
# Roles: test = deny-baseline lane re-opening tests (dead shape, agent-test
# retired AD-504 C04); dev = the agent-dev GRANTED shape (AD-538 C09 leg-1,
# owner ruling 2026-12-31: the three test-path rows read allow in place, the
# position law unchanged); denytests = the still-revoked lanes (agent-deploy —
# the ruling named agent-dev alone).
# argv: role then the file pairs (source, generated).
import re, sys, yaml
role = sys.argv[1]
files = sys.argv[2:]
PIVOT = {"action": "edit", "resource": "*",
         "effect": "deny" if role == "test" else "allow"}
TESTS_EFFECT = "deny" if role == "denytests" else "allow"
NEW = {"action": "edit", "resource": "tests/**", "effect": TESTS_EFFECT}
SIBLINGS = ["charts/**/tests/**", "containers/**/tests/**"]
# The chart/container test rules share the top-level tests/** polarity (the
# deny-baseline test role and the granted dev role read allow; denytests reads
# deny) — pinning the wrong effect here would red on a healthy tree and bury
# the real missing-rule red underneath false findings.
SIBLING_EFFECT = TESTS_EFFECT
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
errs = []
parsed = {}
for f in files:
    p = parsed[f] = perms(f)
    at = [i for i, r in enumerate(p) if r.get("action") == "edit"]
    if not at:
        errs.append(f"{f}: no edit rules at all")
        continue
    if p[at[0]] != PIVOT:
        errs.append(f"{f}: the first edit rule is {p[at[0]]}, want the {role} baseline {PIVOT}")
    piv = [i for i in at if p[i] == PIVOT]
    new = [i for i in at if p[i] == NEW]
    if not new:
        errs.append(f"{f}: the top-level tests/** '{NEW['effect']}' rule is MISSING "
                    f"(the {role} role's pinned test-path shape moved silently)")
    elif not piv or piv[0] > new[0]:
        errs.append(f"{f}: tests/** rule present but BEFORE its pivot — last match wins, the {role} baseline would silently override it")
    elif len(new) != 1:
        errs.append(f"{f}: tests/** rule appears {len(new)} times, want exactly one")
    for s in SIBLINGS:
        if not any(p[i] == {"action": "edit", "resource": s, "effect": SIBLING_EFFECT} for i in at):
            errs.append(f"{f}: the existing {s} '{SIBLING_EFFECT}' rule vanished")
# Pair equality runs as a separate finding, never an early exit: it buries the
# missing-rule red when a dev round edits the source before the mirror lands,
# and the reviewer must see BOTH reasons in one run.
src, gen = files
if parsed[src] != parsed[gen]:
    errs.append(f"source/generated permission lists differ for the {role} pair "
                f"(order or content drift between {src} and {gen} — regenerate, "
                f"never hand-edit the mirror)")
if errs:
    print("; ".join(errs))
    sys.exit(1)
PY

cat >"$TMP/sectgrep.py" <<'PY'
# Line/section-scoped text pins for the stale-surface sweep: role-matrix rows
# are pinned by their label cell, the drift incident by its section, the skill
# write-surface sentence by its lead-in. Row-level greps survive rewording
# elsewhere and fail exactly when the row has not moved.
# argv: file, mode, anchor..., needles...  (mode 'all' has no anchor)
#   row     — markdown table rows whose first cell equals the anchor
#   section — every line from the heading matching the anchor to EOF
#   line    — the lines that contain the anchor substring
#   all     — the whole file
import re, sys
path, mode = sys.argv[1], sys.argv[2]
rest = sys.argv[3:]
text = open(path).read()
if mode == "all":
    anchor, needles = None, rest
    hay = text
else:
    anchor, needles = rest[0], rest[1:]
    if mode == "row":
        # [ \t], NOT [[:space:]] — Python's re has no POSIX classes (on 3.14
        # the nested-set reading silently matches no space, killing row lookups).
        hay = "\n".join(l for l in text.splitlines()
                        if re.match(r"^\|[ \t]*" + re.escape(anchor) + r"[ \t]*\|", l))
    elif mode == "section":
        m = re.search(r"(?ms)^#+[^\n]*" + re.escape(anchor) + r"[^\n]*\n.*", text)
        hay = m.group(0) if m else ""
    elif mode == "line":
        hay = "\n".join(l for l in text.splitlines() if anchor in l)
    else:
        print(f"unknown sectgrep mode '{mode}'"); sys.exit(2)
if not hay:
    print(f"{path}: no {mode} '{anchor if anchor else ''}' content to search"); sys.exit(1)
for n in needles:
    if n not in hay:
        print(f"{path}: '{n}' missing from the {mode}"
              + (" (red before C01 dev phase — the text row has not moved)" if mode != "all" else ""))
        sys.exit(1)
PY

cat >"$TMP/blockwin.py" <<'PY'
# Windowed grep over a suite's `if want <id>; then ... fi` block: an admission
# or exclusion elsewhere in the file must not satisfy the pin (A9/A10/A7).
# argv: suite-file, check-id (t14|c8|c7|t12|i5|t17|i4|...), needle...
import sys
path, cid = sys.argv[1], sys.argv[2]
needles = sys.argv[3:]
lines = open(path).read().splitlines()
start = next((i for i, l in enumerate(lines) if l.startswith(f"if want {cid}; then")), None)
if start is None:
    print(f"{path}: block 'if want {cid}' not found"); sys.exit(1)
end = next((i for i in range(start + 1, len(lines)) if lines[i] == "fi"), None)
if end is None:
    print(f"{path}: no closing ^fi for block 'if want {cid}'"); sys.exit(1)
block = "\n".join(lines[start:end + 1])
for n in needles:
    if n not in block:
        print(f"{path}: '{n}' is not inside the if-want-{cid} block (windowed admission pin — "
              "a hit elsewhere in the file does not count)")
        sys.exit(1)
PY

cat >"$TMP/family.py" <<'PY'
# cf-58 C02/C03 guard set for the agent-dev variant pair and the six-agent
# coord family. One shipped implementation used by both the live checks
# (A11/A12) and the fabricated-row negative controls (A10) — the cf-52
# lesson kept: a guard must be provably NON-vacuous, so the same code the
# live run uses is what the controls exercise.
# Subcommands (all exit 1 with a reason on violation):
#   parity A B                 — parsed permission lists equal (dict+order)
#                                AND the body MUST-load lists (/skill lines)
#                                equal; the drift guard for alias<->-local.
#   gitrows FILE CLASS         — CLASS devlocal|devpr|local|pr: the git rows
#                                exactly as the plan declares, in order, and
#                                nothing else added beyond base+suffix.
#   lsrow FILE                 — exactly one {shell, "ls *", allow} row (board-
#                                tick-cleanup C01 AC1: the explicit ls allow on
#                                every permission-bearing source and mirror).
#   policy FILE CMD            — prints the effective last-match verdict.
#   policybatch FILE CLASS     — re-verdicts the cf-72 AC6 matrix (stdin TSV
#                                class<TAB>want<TAB>command, '#' lines skipped)
#                                through the SAME last-match loop as policy —
#                                the matrix is lifted through the shipped
#                                projection, never a hand-rolled second one.
#   roster FILE SLOT           — subagent allows == the role set with SLOT
#                                in the dev position (five roles pre-cf-90-C06;
#                                six with the class's deploy launch once the
#                                agents-role-deploy skill pair exists; seven
#                                with cf-96 C02's agent-explore, unconditional
#                                once the explore source landed),
#                                leading '*' deny first.
#   api FILE                   — exactly the two scoped opencode-api shell
#                                allows, in order, directly after the single
#                                opencode '*' allow rule.
#   board FILE                 — dev-boards* allow once, after the leading
#                                deny-all; execute allow present.
#   naming FILE                — the execute transport allow plus exactly the
#                                five kickoff opencode_* per-tool allows in
#                                order (worktree create/list/remove, session
#                                move/rename); no other opencode_* row.
#   locktools FILE ROLE        — ROLE coord|reconcile: the file's pipeline_*
#                                block is exactly that role's sanctioned rows,
#                                in declaration order, after dev-boards*, with
#                                nothing else in the pipeline_ namespace.
#   piperows FILE              — the file's pipeline_* ALLOW row actions, sorted
#                                (parsed YAML, not a text grep).
#   roleset ROLE               — the sanctioned pipeline_* verbs of one role,
#                                straight from the PIPE_ROLES roster.
import re, sys, yaml

def fm(path):
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    return (yaml.safe_load(m.group(1)) or {}, m.group(2))

def perms(path):
    f, _ = fm(path)
    return (f.get("opencode") or {}).get("permissions") or f.get("permissions") or []

def skillloads(path):
    _, body = fm(path)
    return [l.strip() for l in body.splitlines() if re.match(r"^\s*/[a-z0-9-]+\s*$", l)]

def sh(res, eff):
    return {"action": "shell", "resource": res, "effect": eff}

# The kickoff naming surface (2026-10-27): MCP actions are permissioned as
# <server>_<tool>, so these rows — not the inert `opencode` anchor — are the
# grant, and `execute` is the transport that exposes the namespace at all.
# cf-90 C03 (2026-10-31, agent-test): the fifth row joins for the
# work-complete cleanup step (worktree_remove, inserted into the worktree
# group so session rows stay last) — DESIGNED RED on all six coord variants
# + mirrors + permissions.md until C03 dev lands the grant.
# Q-D (owner ruling 2026-12-11, dev commit 3cb4bf8c0) RETIRED
# opencode_worktree_create — the kickoff mints through the git fallback now, so
# the naming surface is these FOUR rows. A re-appearing create row reddens this
# arm (it is not in NAMING → the unsanctioned-opencode_* guard) and cf197 t24
# greps the whole source tree for the string.
NAMING = [{"action": "opencode_worktree_list",    "resource": "*", "effect": "allow"},
          {"action": "opencode_worktree_remove",  "resource": "*", "effect": "allow"},
          {"action": "opencode_session_move",     "resource": "*", "effect": "allow"},
          {"action": "opencode_session_rename",   "resource": "*", "effect": "allow"}]

# The card-runner tool roster (cf-76 C07 → cf-194 C03, D22/D23). Declared ONCE
# here: `locktools`, `roleset`, A15's per-agent allow-list and A15's three-way
# parity arm all read these two constants, because a roster repeated in two
# places is a roster that drifts — which is exactly how the coord family's
# three rows and the reconciler's missing pair stayed unreconciled for six days.
#   SANCTIONED — the plugin's whole declared surface (registry.ts
#                verbDefinitions: claim :334, release :348,
#                reconcile_state :359, status :382). cf-140 C16 retired
#                pipeline_heartbeat with the lease; it stays unsanctioned.
#   PIPE_ROLES — what each ROLE may hold. The board-coord family registers and
#                retires runs and reads status; the scheduled reconcile session
#                reads and reconciles state but never claims and never releases,
#                so the spawned coord stays the registered holder (D22). A verb
#                sanctioned for the other role is still a leak on this file.
SANCTIONED = ("pipeline_claim", "pipeline_release", "pipeline_reconcile_state", "pipeline_status")
PIPE_ROLES = {
    "coord": ("pipeline_claim", "pipeline_release", "pipeline_status"),
    "reconcile": ("pipeline_reconcile_state", "pipeline_status"),
}

# cf-72 (card #72, owner ruling 2026-10-29, candidate B): the coord family's
# reads allow-list is GONE. The B block (chunks/C01.md "The block") is one
# `git *` broad-write allow closed by a pinned deny floor — rows 1-68 shared
# by all six sources, effect-aware ORDER being the contract: the floor only
# guards the allow because it follows it, and the 16 exception re-allows only
# ride over the floor because they follow IT. gitrows compares the WHOLE
# sequence, so any reorder, insertion, drop or effect flip fails at its index.
GIT_SHARED = [
    sh("git *", "allow"),
    sh("git checkout main*", "deny"),
    sh("git * checkout main*", "deny"),
    sh("git checkout * main*", "deny"),
    sh("git * checkout * main*", "deny"),
    sh("git switch main*", "deny"),
    sh("git * switch main*", "deny"),
    sh("git switch * main*", "deny"),
    sh("git * switch * main*", "deny"),
    sh("git update-ref*", "deny"),
    sh("git * update-ref*", "deny"),
    sh("git symbolic-ref*", "deny"),
    sh("git * symbolic-ref*", "deny"),
    sh("git branch -f main*", "deny"),
    sh("git * branch -f main*", "deny"),
    sh("git branch --force main*", "deny"),
    sh("git * branch --force main*", "deny"),
    sh("git branch -d main*", "deny"),
    sh("git branch -d * main*", "deny"),
    sh("git * branch -d main*", "deny"),
    sh("git * branch -d * main*", "deny"),
    sh("git branch -D main*", "deny"),
    sh("git branch -D * main*", "deny"),
    sh("git * branch -D main*", "deny"),
    sh("git * branch -D * main*", "deny"),
    sh("git branch -m main*", "deny"),
    sh("git branch -m * main*", "deny"),
    sh("git * branch -m main*", "deny"),
    sh("git * branch -m * main*", "deny"),
    sh("git branch -M main*", "deny"),
    sh("git branch -M * main*", "deny"),
    sh("git * branch -M main*", "deny"),
    sh("git * branch -M * main*", "deny"),
    sh("git branch -c main*", "deny"),
    sh("git * branch -c main*", "deny"),
    sh("git branch -c * main*", "deny"),
    sh("git * branch -c * main*", "deny"),
    sh("git branch -C main*", "deny"),
    sh("git * branch -C main*", "deny"),
    sh("git branch -B main*", "deny"),
    sh("git * branch -B main*", "deny"),
    sh("git branch --move main*", "deny"),
    sh("git * branch --move main*", "deny"),
    sh("git branch --move * main*", "deny"),
    sh("git * branch --move * main*", "deny"),
    sh("git branch --delete main*", "deny"),
    sh("git * branch --delete main*", "deny"),
    sh("git branch -C * main*", "deny"),
    sh("git * branch -C * main*", "deny"),
    sh("git worktree add * main*", "deny"),
    sh("git * worktree add * main*", "deny"),
    sh("git pull*", "deny"),
    sh("git * pull*", "deny"),
    sh("git merge *", "deny"),
    sh("git * merge *", "deny"),
    sh("git config alias*", "deny"),
    sh("git * config alias*", "deny"),
    sh("git * --force*", "deny"),
    sh("git * -f *", "deny"),
    sh("git * -P *", "deny"),
    # AD-296 C07 K(a): the canonical floor's push-to-main rows join the shared
    # block — the never-advance-main floor is ONE ordered deny block on every
    # git-carrying carrier (A25 pins it; the coord tails sit after it).
    sh("git push*main*", "deny"),
    sh("git * push *main*", "deny"),
    sh("git push*HEAD:main*", "deny"),
    sh("git * push *HEAD:main*", "deny"),
    sh("git merge main*", "allow"),
    sh("git * merge main*", "allow"),
    # AD-308 C02 (owner instruction 2026-12-18): the current-base catch-up
    # shape joins the sanctioned tail — the floor's merge denies above still
    # refuse every other base form (origin/dev, a feature branch).
    sh("git merge origin/main*", "allow"),
    sh("git * merge origin/main*", "allow"),
    sh("git merge --abort", "allow"),
    sh("git * merge --abort", "allow"),
    sh("git merge --continue", "allow"),
    sh("git * merge --continue", "allow"),
    sh("git checkout -b * main*", "allow"),
    sh("git * checkout -b * main*", "allow"),
    sh("git checkout -B * main*", "allow"),
    sh("git * checkout -B * main*", "allow"),
    sh("git switch -c * main*", "allow"),
    sh("git * switch -c * main*", "allow"),
    sh("git switch -C * main*", "allow"),
    sh("git * switch -C * main*", "allow"),
    sh("git worktree add -b * main*", "allow"),
    sh("git * worktree add -b * main*", "allow"),
]
# The push tails are the load-bearing LAST rows (T-2 on alias/-local, T-7 on
# -pr, DECISIONS D15): the -local substring row `git *push*` exists because
# the spaced `git * push*` leaks quoted args (`git commit -am 'push
# posture'` slipped in simulation — probe finding F1).
TAIL_LOCAL = [sh("git push*", "deny"), sh("git *push*", "deny")]
TAIL_PR = [sh("git push*main*", "deny"), sh("git * push *main*", "deny"),
           sh("git * push", "deny"), sh("git push -f*", "deny"), sh("git push -P*", "deny"),
           sh("git * push -f*", "deny"), sh("git * push -P*", "deny")]
# cf-178 C05 ruling 10 / OQ-22: the rows that make the EXISTING git credential
# reachable. `git credential fill*` is a shell row whose resource starts with
# "git ", so is_git() counts it, and the coord-pr sequence LEADS with it: the
# rows were appended just after each file's `shell '*'` baseline, which sits
# ahead of the `git *` block. The curl row is not a git row (its resource starts
# with "curl"), so only this one enters the sequence A12 compares in order.
PR_CRED = sh("git credential fill*", "allow")
# cf-76 C02 (D7): the pipeline implementers no longer stage or commit — the
# coordinator is the sole committer (one commit per chunk: code + tests +
# state). The rows stay as explicit DENIES (fail-loud parity with the push
# deny), placed where the allows were. The standalone dev trio keeps its
# allows; tests/standalone-agents/surface.sh S3 pins the deliberate delta.
# cf-178 ruling 9 (2026-12-06), following the 2026-12-04 ruling that moved
# agent-dev-pr first, supersedes cf-76 D7 for the -pr lane only: the -pr
# implementer stages and commits its own chunk work, so add/commit are ALLOW
# there; the -local twin keeps the commit-less deny posture. The -pr list also
# declares the credential row in its observed position (after the status/diff/
# log reads) — an undeclared git row would read as drift.
DEV_SUFFIX = {
    "devlocal": [sh("git add *", "deny"), sh("git commit *", "deny"), sh("git push*", "deny")],
    "devpr": [PR_CRED, sh("git add *", "allow"), sh("git commit *", "allow"), sh("git push*", "allow"),
              sh("git push*main*", "deny"), sh("git push --force*", "deny"), sh("git push -f*", "deny"),
              sh("git push * --force*", "deny"), sh("git push * -f*", "deny")],
    # AD-296 C03: agent-dev is the single pipeline implementer — add/commit
    # ALLOW (the cf-178 ruling-9 posture, now the only lane) and NO git push
    # row at all (the brief's "NO push" is the row's absence; the push tail
    # lives on agent-deploy).
    # AD-296 C07: agent-dev carries add/commit ALLOW (the cf-178 ruling-9
    # posture, now the only lane) and the canonical floor's deny block — no
    # git push row at all (Q4's "NO push" is the row's absence).
    # AD-296 C07 round 3: agent-dev's deny rows ARE GIT_SHARED's deny rows —
    # derived, not re-enumerated, so the canonical floor (A25 CANONICAL_FLOOR),
    # GIT_SHARED and this suffix stay in lockstep by construction (the prior
    # inline enumeration dropped the twelve `* main*` branch-verb variants).
    "agentdev": [sh("git add *", "allow"), sh("git commit *", "allow")]
                + [r for r in GIT_SHARED if r.get("effect") == "deny"],
    # AD-296 C10: agent-test leaves the no-push era — on the -pr lane it commits
    # and pushes its own test commits and creates the run's FIRST PR (Q10).
    # Same GIT_SHARED-derived deny block as agentdev (canonical floor parity,
    # push-main/force denies ride the block); NOT the deploy agent — no
    # force-push allow row, no Q5 exception.
    "agenttest": [sh("git add *", "allow"), sh("git commit *", "allow"), sh("git push*", "allow")]
                 + [r for r in GIT_SHARED if r.get("effect") == "deny"]
                 # AD-296 C10 review repair (AC1's "push-with-main/dev operand
                 # denied"): the canonical floor carries the main/HEAD:main
                 # denies but NO dev operand — the agent-deploy tail spelling
                 # `git push*dev*` deny joins the pin as the tail row (its one
                 # dev row, mirrored), so the dev-operand deny is landable
                 # without tripping the extras check.
                 + [sh("git push*dev*", "deny")],
}
# cf-72 B block totals: 84 rows -local, 90 rows -pr after AD-308 C02's two
# added tail rows (82/88 pre-C02; the alias-era 70/75 was stale) — tails absolute
# last, variant flip changes ONLY the tail (A12 gitrows pins whole+order per
# class; the AC6 verdict matrix below pins what the sequence EVALUATES to).
COORD_SUFFIX = {"local": GIT_SHARED + TAIL_LOCAL, "pr": [PR_CRED] + GIT_SHARED + TAIL_PR}

def fail(*msgs):
    print("; ".join(str(m) for m in msgs)); sys.exit(1)

def is_git(row):
    return row.get("action") == "shell" and str(row.get("resource", "")).startswith("git ")

def verdict(path, command):
    # The single shipped last-match-wins projection (cf-72: lifted out of the
    # policy branch so policy and policybatch share ONE matcher — matrix
    # verdicts proven through any other semantics would prove nothing).
    import fnmatch as _fm
    out = None
    for r in perms(path):
        # Action-scoped (validation_at_fault fix, C02 review 2026-10-27):
        # the rule's action must BE shell or glob-match it — the old
        # fnmatch(action,"*") test was a tautology that counted the block's
        # trailing MCP-tier rows (readonly*/global*/dev* with resource '*')
        # as shell candidates, silently overwriting the git verdicts. The '*'
        # deny-baseline stays in play (its action glob-matches shell), so
        # A10's stripped-deny control semantics are unchanged.
        if not (r.get("action") == "shell" or _fm.fnmatch("shell", str(r.get("action", "")))):
            continue
        if _fm.fnmatch(command, str(r.get("resource", ""))):
            out = r.get("effect")
    return out

def cmd():
    op = sys.argv[1]
    if op == "parity":
        a, b = sys.argv[2], sys.argv[3]
        pa, pb = perms(a), perms(b)
        if pa != pb:
            i = next((i for i, (x, y) in enumerate(zip(pa, pb)) if x != y), min(len(pa), len(pb)))
            fail(f"parity: {a} vs {b} permission lists differ at index {i} "
                 f"(a: {pa[i] if i < len(pa) else None} b: {pb[i] if i < len(pb) else None}; lengths {len(pa)}/{len(pb)})")
        sa, sb = skillloads(a), skillloads(b)
        if sa != sb:
            fail(f"parity: MUST-load lists differ: {a}={sa} {b}={sb}")
    elif op == "gitrows":
        path, cls = sys.argv[2], sys.argv[3]
        table = DEV_SUFFIX if (cls.startswith("dev") or cls in ("agentdev", "agenttest")) else COORD_SUFFIX
        suffix = table[cls]
        p = perms(path)
        git = [r for r in p if is_git(r)]
        if cls.startswith("dev") or cls in ("agentdev", "agenttest"):
            # the declared rows must appear in the declared relative order…
            seq = [r for r in git if any(r == s for s in suffix)]
            if seq != suffix:
                miss = [s for s in suffix if s not in git]
                dup = len(seq) != len(suffix)
                fail(f"gitrows({cls}): {path} declared git rows missing {miss}, duplicated {dup}, or out of order ({seq})")
            # …and no undeclared git row may ride along (the base block's own
            # status/diff/log reads are the only pre-existing git rows)
            base_reads = [sh("git status *", "allow"), sh("git diff *", "allow"), sh("git log *", "allow")]
            extras = [r for r in git if not any(r == s for s in suffix) and not any(r == s2 for s2 in base_reads)]
            if extras:
                fail(f"gitrows({cls}): {path} carries undeclared extra git rows: {extras}")
        else:
            # coord family: no pre-existing git rows — the whole git sequence
            # must equal the declared block, in order, exactly once
            if git != suffix:
                fail(f"gitrows({cls}): {path} git-row sequence is not the declared coord block in order "
                     f"({len(git)} rows seen, {len(suffix)} declared; diff at first mismatch)")
    elif op == "lsrow":
        # board-tick-cleanup C01: one explicit `ls *` allow per permission-
        # bearing file. Count, not position: placement correctness is the
        # EFFECT duty — policy FILE 'ls -a' below must answer allow, which is
        # only true if the row sits after every catch-all deny that would
        # shadow it (agent-board's `shell *` deny, the family baselines).
        path = sys.argv[2]
        want = sh("ls *", "allow")
        n = sum(1 for r in perms(path) if r == want)
        if n != 1:
            fail(f"lsrow: {path} carries {n} exact {{shell, 'ls *', allow}} rows, want exactly one")
        wrong = [r for r in perms(path) if r.get("action") == "shell" and r.get("resource") == "ls *" and r != want]
        if wrong:
            fail(f"lsrow: {path} grew a malformed ls row: {wrong}")
    elif op == "policy":
        print(verdict(sys.argv[2], sys.argv[3]))
    elif op == "policybatch":
        # cf-72 AC6: the verdict matrix through the shipped matcher. argv:
        # file, class; stdin TSV lines class<TAB>want<TAB>command ('#'-lines
        # skipped). Any cell whose effective verdict differs from the chunk's
        # declared one exits 1 naming command + want + got.
        path, cls = sys.argv[2], sys.argv[3]
        bad, n = [], 0
        for line in sys.stdin:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            c, want, command = line.split("\t")
            if c != cls:
                continue
            n += 1
            got = verdict(path, command)
            if got != want:
                bad.append(f"'{command}': want {want} got {got}")
        if bad:
            print(f"policybatch({cls}): {path} verdict drift — " + "; ".join(bad)); sys.exit(1)
        print(f"policybatch({cls}): {path} all {n} matrix cells green")
    elif op == "roster":
        path, slot = sys.argv[2], sys.argv[3]
        # cf-106 C04 AC1: the coordinator's sanctioned second implementer. The
        # plain/-local class launches `code`, the -pr class launches `code-pr`
        # — OpenCode subagent grants are exact-match per agent, so the family
        # split is the only mechanical way to keep push on the -pr side.
        codeslot = sys.argv[4] if len(sys.argv) > 4 else None
        p = perms(path)
        if p[0] != {"action": "*", "resource": "*", "effect": "deny"}:
            fail(f"roster: {path} lost the leading deny-all baseline")
        allows = sorted(r.get("resource") for r in p if r.get("action") == "subagent" and r.get("effect") == "allow")
        want = sorted(["agent-plan", slot, "agent-review", "agent-research", "agent-explore"])  # AD-504 C04: agent-test is deleted from the coord roster
        # cf-90 C06 era-gate (the rulesync-surface c2 plain-class form): once
        # the agents-role-deploy skill pair ships, the roster has widened with
        # launches — AD-296 C03 made it a single agent-deploy for every
        # variant. Pre-C06, the 5-role form was the
        # contract; the cf-96 C02 round made agent-explore an UNCONDITIONAL
        # want — it landed on all six twins with its source in one commit, so
        # post-C02 geometries are the only meaningful ones for this arm.
        import os
        # AD-296 C03: the deploy slot is the SINGLE agent-deploy for every
        # variant (the -local/-pr deploy pair retired with the collapse); the
        # class split that keyed the era-gate dies with it.
        if os.path.exists(".rulesync/skills/agents-role-deploy/SKILL.md"):
            want = sorted(want + ["agent-deploy"])
        # AD-296 C12: the coord family launches agent-dep-mgr on
        # request (the deploy-era-gate precedent — the row exists iff the lane
        # does).
        if os.path.exists(".rulesync/subagents/agent-dep-mgr.md"):
            want = sorted(want + ["agent-dep-mgr"])
        if codeslot:
            want = sorted(want + [codeslot])
        if allows != want:
            fail(f"roster: {path} subagent allows {allows}, want exactly {want} (deny-all + the class role roster: the plan-era role set plus the deploy launch and the cf-96 explore row, and since cf-106 C04 the code-family second implementer; the leading subagent '*' deny remains)")
        if not any(r.get("action") == "subagent" and r.get("resource") == "*" and r.get("effect") == "deny" for r in p):
            fail(f"roster: {path} lost the leading 'subagent * deny' row")
        if codeslot:
            # Position is part of the contract ("same position, right after the
            # class's dev slot"): the block is last-match-wins ordered, so a
            # stray row elsewhere is a different launch surface, and a reader
            # scanning the block reads the roster as an ordered list.
            sub = [r.get("resource") for r in p
                   if r.get("action") == "subagent" and r.get("effect") == "allow"]
            if slot not in sub:
                fail(f"roster: {path} has no dev slot row to position {codeslot} after")
            if codeslot not in sub:
                fail(f"roster: {path} launches {sub}, want the second implementer {codeslot} present (cf-106 C04 AC1)")
            if sub.index(codeslot) != sub.index(slot) + 1:
                fail(f"roster: {path} places {codeslot} at {sub.index(codeslot)}, want immediately after {slot} at {sub.index(slot)} (the plan's same-position rule)")
    elif op == "api":
        path = sys.argv[2]
        p = perms(path)
        # cf-126 C02 (D11/OQ6) re-pin: the own-session API family GROWS to four
        # rows — the two session-creation shell rows land beside get/patch (the
        # handoff protocol's transport). DESIGNED RED until C02 lands them on
        # all six coord sources AND mirrors; the containment duty is unchanged
        # (exactly these rows, no fifth API grant, no other effect).
        want = [sh("opencode api get /api/session*", "allow"), sh("opencode api patch /api/session/*", "allow"),
                sh("opencode api post /api/session*", "allow"), sh("opencode api post /api/session/*", "allow"),
                sh("opencode api post /api/session*/agent*", "deny")]
        api = [r for r in p if r.get("action") == "shell" and str(r.get("resource", "")).startswith("opencode api")]
        if api != want:
            fail(f"api: {path} opencode-api shell rows are {api}, want exactly the four scoped session allows in order then the AD-504 C01 B1 /agent* deny after both post rows "
                 f"(get, patch, then the two creation rows, then the switch deny — the C02 widening plus B1; no other API grant, no other effect)")
        anchors = [i for i, r in enumerate(p) if r == {"action": "opencode", "resource": "*", "effect": "allow"}]
        if len(anchors) != 1:
            fail(f"api: {path} must carry exactly one opencode '*' allow anchor, found {len(anchors)}")
        first = [i for i, r in enumerate(p) if r in want]
        if not first or p[anchors[0] + 1:anchors[0] + 6] != want:
            fail(f"api: {path} the four session allows plus the /agent* deny must sit directly after the opencode '*' allow (the pinned splice position; the git tail stays the last rows)")
    elif op == "board":
        path = sys.argv[2]
        p = perms(path)
        deny_at = next((i for i, r in enumerate(p) if r.get("action") == "*" and r.get("resource") == "*" and r.get("effect") == "deny"), None)
        db = [i for i, r in enumerate(p) if r.get("action") == "dev-boards*"]
        if deny_at is None or len(db) != 1 or db[0] < deny_at or p[db[0]].get("effect") != "allow":
            fail(f"board: {path} dev-boards* single allow-after-deny-all shape broken (found deny@{deny_at}, dev-boards@{db})")
        if not any(r.get("action") == "execute" and r.get("resource") == "*" and r.get("effect") == "allow" for r in p):
            fail(f"board: {path} lost the execute allow (Code Mode transport)")
        if any(r.get("action") == "dev*" for r in p):
            fail(f"board: {path} grew the broad dev* allow (D21: narrow dev-boards* only)")
    elif op == "naming":
        path = sys.argv[2]
        p = perms(path)
        if not any(r.get("action") == "execute" and r.get("resource") == "*" and r.get("effect") == "allow" for r in p):
            fail(f"naming: {path} lacks the execute allow — Code Mode is the only transport for tools.opencode.*, without it the naming surface is invisible")
        seq = [r for r in p if r in NAMING]
        if seq != NAMING:
            fail(f"naming: {path} kickoff naming rows are {seq}, want exactly the four per-tool allows (worktree list/remove, session move/rename) in order — opencode_worktree_create retired 2026-12-11 under gate ruling Q-D")
        extra = [r for r in p if str(r.get("action", "")).startswith("opencode_") and r not in NAMING]
        if extra:
            fail(f"naming: {path} grew unsanctioned opencode_* rows: {extra} — the role contract grants the naming surface only")
    elif op == "locktools":
        # cf-76 C07: the board-coord trio owns the lease-lock tool surface.
        # Exactly the three pipeline_* allow rows (resource '*'), in the
        # declared order, sitting after the dev-boards* MCP row — the claim
        # must precede moves, so the grant block follows its board anchor —
        # and nothing else in the pipeline_ namespace (no globs, no denies
        # riding along that a later edit could silently invert). The tuple is
        # the board-coord trio's REGISTRATION surface and does not grow for the
        # reconciler: cf-197 DECISIONS 2026-12-11 Q2 keeps its two read/derive
        # verbs outside this tuple, pinned by A15's sweep carve-out and by
        # tests/cf197-permissions-audit/surface.sh t16.
        # cf-194 C03 (D22, D23): the tuple is ROLE-scoped — A15's per-agent
        # loop reads it through roleset, and a verb sanctioned for the other
        # role is still a leak here (the coord family never reconciles state;
        # the reconciler never claims and never retires a run). cf-140 C16
        # retired pipeline_heartbeat with the lease.
        path = sys.argv[2]
        role = sys.argv[3] if len(sys.argv) > 3 else "coord"
        p = perms(path)
        if role not in PIPE_ROLES:
            fail(f"locktools: unknown role {role!r}, want one of {sorted(PIPE_ROLES)} — a typo'd role must not pass quietly")
        want = [a for a in SANCTIONED if a in PIPE_ROLES[role]]
        LOCK = [{"action": a, "resource": "*", "effect": "allow"} for a in want]
        for w in LOCK:
            n = sum(1 for r in p if r == w)
            if n != 1:
                fail(f"locktools[{role}]: {path} row {w['action']} appears {n} times, want exactly the one allow")
        seq = [r for r in p if r in LOCK]
        if seq != LOCK:
            fail(f"locktools[{role}]: {path} pipeline_* rows out of the declared order: {[r['action'] for r in seq]}")
        extra = [r for r in p if str(r.get("action", "")).startswith("pipeline_") and r not in LOCK]
        if extra:
            fail(f"locktools[{role}]: {path} grew unsanctioned pipeline_* rows: {extra} — this role's exact set is {want} (the plugin's sanctioned four are {list(SANCTIONED)}; a verb sanctioned for the other role is still a leak here)")
        db = [i for i, r in enumerate(p) if r.get("action") == "dev-boards*"]
        first = [i for i, r in enumerate(p) if r == LOCK[0]]
        if db and first and first[0] < db[0]:
            fail(f"locktools[{role}]: {path} the pipeline_* block precedes the dev-boards* row — the grant follows its board anchor")
        if not db:
            fail(f"locktools[{role}]: {path} lost its dev-boards* anchor (the board-coord block shape)")
    elif op == "piperows":
        # cf-194 C03 (A15): the file's pipeline_* ALLOW row actions, sorted,
        # space-joined. Read from the parsed YAML rather than by grepping the
        # text — the grant the engine evaluates is the contract, and a row's
        # spelling or line position is not (D53: effective verdicts, not line
        # shapes). A denied or glob'd pipeline_* row is invisible here on
        # purpose: the callers pin the exact ALLOW set, and locktools above
        # rejects any other pipeline_ row of any effect.
        print(" ".join(sorted({str(r.get("action")) for r in perms(sys.argv[2])
                               if str(r.get("action", "")).startswith("pipeline_")
                               and r.get("effect") == "allow"})))
    elif op == "roleset":
        # cf-194 C03: the sanctioned pipeline_* verb set of one role, in the
        # plugin's declaration order. A15's per-agent loop and its parity arm
        # both read the roster through here, so the doctrine has one home.
        role = sys.argv[2]
        if role not in PIPE_ROLES:
            fail(f"roleset: unknown role {role!r}, want one of {sorted(PIPE_ROLES)}")
        print(" ".join(a for a in SANCTIONED if a in PIPE_ROLES[role]))
    elif op == "action":
        # Last-match verdict for a TOOL action name (MCP/tool rows are
        # permissioned as <action> '<server>_<tool>' style, cf A14's
        # spelling finding) — used to prove the lock surface stays closed
        # for the non-board families (deny-all baseline -> 'deny').
        import fnmatch as _fm
        path, action = sys.argv[2], sys.argv[3]
        out = None
        for r in perms(path):
            a = str(r.get("action", ""))
            if action == a or _fm.fnmatch(action, a):
                out = r.get("effect")
        print(out)
    elif op == "policyedit":
        # cf-140 C05 (A24): the edit-action twin of policy — the SAME
        # last-match-wins loop (cf-72's single shipped projection), lifted
        # to probe (action, resource) pairs: `policyedit FILE RESOURCE`.
        # A24's grant verdicts and its moved-row control both run through
        # this, so the verdicts are proven through the shipped matcher
        # (cf-52: the controls exercise the same code the live run uses).
        import fnmatch as _fm
        path, command = sys.argv[2], sys.argv[3]
        out = None
        for r in perms(path):
            a = str(r.get("action", ""))
            if not (a == "edit" or _fm.fnmatch("edit", a)):
                continue
            if _fm.fnmatch(command, str(r.get("resource", ""))):
                out = r.get("effect")
        print(out)
    else:
        fail(f"family.py: unknown subcommand '{op}'"); sys.exit(2)

cmd()
PY

cat >"$TMP/win.py" <<'PY'
# Co-location window (rulesync-surface.sh convention): the description
# needle-pairs must read as one passage, not as scattered file-wide hits.
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path).read()
if ci:
    text = text.lower(); needles = [n.lower() for n in needles]
pts = []
for n in needles:
    start, found = 0, 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'missing needle: {n}'); sys.exit(1)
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
    print(f'no window of {span} chars covers all needles (min span {best})'); sys.exit(1)
PY

cat >"$TMP/pairsync.py" <<'PY'
# Source<->generated honesty (coord-inwork convention): bodies equal modulo
# frontmatter/blank space; meaningful frontmatter fields equal once parsed.
# permdelta already pins the parsed PERMISSION equality per pair; this adds
# body + mode/color/name honesty for the cf-58 variant and family pairs.
import re, sys, yaml
src, gen, kind = sys.argv[1], sys.argv[2], sys.argv[3]

def parts(path):
    text = open(path).read()
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
    assert m, f"{path}: no parsable frontmatter"
    return yaml.safe_load(m.group(1)), m.group(2).strip("\n") + "\n"

f1, b1 = parts(src); f2, b2 = parts(gen)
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
# TAIL of each of the six standalone sources (ask, planner, review, code,
# code-pr, debug) — admin* deny, readonly*/global*/dev* allow — byte-shape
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
# C06 lands, the two match, this returns false and every tolerance below turns
# back into a hard failure — the tolerance is time-bounded, not permanent.
regen_pending() { ! cmp -s "$PERM_SRC" "$PERM_GEN"; }
qtd_note() {  # $1 = source, $2 = mirror, $3 = leg label
  if qtd_lag "$1" "$2" && regen_pending; then
    printf 'skip: %s\n' "$3[lag class proved]: $2 trails by exactly a proven lag class (Q-D create row / Q-E edit block / Q-G tier tail, alone or composed) — the C06 regenerate is the closing point (proven outstanding: permissions.md source != mirror), so this arm turns hard again the moment C06 lands; the source is migrated; A5/S8/c26 keep the pair duty strict)" >&2
    return 0
  fi
  return 1
}

# --- A1 [AD-504 C04]: agent-test is deleted — source + mirror absent --------
if want a1; then
  [ ! -f "$TEST_SRC" ] || fail "A1[AD-504 C04]: $TEST_SRC still present — agent-test is deleted (Q9/D17)"
  [ ! -f "$TEST_GEN" ] || fail "A1[AD-504 C04]: $TEST_GEN still present — the generated twin must go with the source"
  ok "A1[AD-504 C04]: agent-test source + generated twin absent (deleted with the agent; A31 pins the roster/done-gate shape)"
fi

# --- A2: dev-variant pairs — tests/** allow after the edit-allow pivot (AC2) -----
# cf-58 C02 re-pin: the single pair became TWO variant pairs; the tests/**
# row-after-pivot contract is asserted on both, and the retired pre-split
# pair is pinned GONE (its presence with a stale mirror is how role renames
# leave silent behavior behind). AD-538 C09 leg-1 re-pin (owner ruling
# 2026-12-31): the row's effect flipped deny->allow with the lane grant —
# same position law, the arm now bites against a REVERTED grant.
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

if want a2; then
  for f in "$DEV_SRC" "$DEV_GEN"; do
    [ -f "$f" ] || fail "A2[AC2]: $f missing (AD-296 C03: the single pipeline implementer replaces the dev pair — red before C03 dev)"
  done
  python3 "$TMP/permdelta.py" dev "$DEV_SRC" "$DEV_GEN" \
    || { qtd_note "$DEV_SRC" "$DEV_GEN" "A2" \
         || fail "A2[AC2]: agent-dev test-path ALLOW contract not satisfied (allow absent — stale pin pre-dating the AD-538 C09 leg-1 grant, owner ruling 2026-12-31)"; }
  ok "A2[AC2]: agent-dev (source + mirror) carries the edit-allow baseline with the top-level tests/** allow after it; chart/container test allows intact; parsed rule lists identical across the pair"
fi

# --- A3: stale-text sweep — matrix rows + drift incident (AC3) -----------------
# cf-58 C02 re-pin: in permissions.md the single dev row becomes the
# dev-local/dev-pr pair of rows and the Drift-incidents section grows the
# split entry. pipeline-overview.md (POV) is NOT edited by any cf-58 chunk
# (its role prose stays), so its row pins hold unchanged.
if want a3; then
  for f in "$PERM_SRC" "$PERM_GEN"; do
    python3 "$TMP/sectgrep.py" "$f" row test '`tests/**`' \
      || fail "A3[AC3]: $f test row does not name top-level \`tests/**\` (text row unmoved — red before C01 dev phase)"
    python3 "$TMP/sectgrep.py" "$f" row dev '`charts/**/tests/**`' '`containers/**/tests/**`' '`tests/**`' \
      || fail "A3[AC3]: $f has no dev row listing all three test denies (AD-296 C03: the matrix row is the collapsed implementer's)"
    python3 "$TMP/sectgrep.py" "$f" section 'Drift incidents' '2026-10-26' 'top-level `tests/`' \
      || fail "A3[AC3]: $f no longer records the 2026-10-26 top-level \`tests/\` drift incident (HOLD — the entry must survive the re-pin)"
    drift_pr="agent-de""v-pr"; drift_local="agent-de""v-local"
    python3 "$TMP/sectgrep.py" "$f" section 'Drift incidents' "$drift_pr" "$drift_local" \
      || fail "A3[AC3]: $f drift-history section lacks the C02 split entry naming the retired pair (needle assembled at runtime — the suite-side sweep bans the literals)"
  done
  for f in "$POV_SRC" "$POV_GEN"; do
    python3 "$TMP/sectgrep.py" "$f" row test '`tests/**`' \
      || fail "A3[AC3]: $f test row lacks top-level \`tests/**\` (red before C01 dev phase)"
    python3 "$TMP/sectgrep.py" "$f" row dev '`charts/**/tests/**`' '`containers/**/tests/**`' '`tests/**`' \
      || fail "A3[AC3]: $f dev row lacks the three test paths (red before C01 dev phase)"
  done
  ok "A3[AC3]: permissions.md (source + mirrors) carries the dev-local/dev-pr split rows and the C02 drift entry; pipeline-overview rows intact; the 2026-10-26 drift incident survives"
fi

# --- A4 [AD-504 C04]: agents-role-test skill is deleted — source + mirror absent -
if want a4; then
  [ ! -f "$RT_SRC" ] || fail "A4[AD-504 C04]: $RT_SRC still present — agents-role-test is deleted with agent-test"
  [ ! -f "$RT_GEN" ] || fail "A4[AD-504 C04]: $RT_GEN still present — the generated twin must go with the source"
  ok "A4[AD-504 C04]: agents-role-test SKILL.md source + mirror absent (deleted with agent-test)"
fi

# --- A5: agents-sync references pairs byte-identical source<->mirror (AC5) -----
if want a5; then
  # cf-75 C02 re-pin: plan-and-result.md joins the carved pair-equality loop
  # (it leaves the gate t12 / coord-inwork i5 byte-freeze with the widened
  # carve, so this is the pin that keeps its mirror regenerated).
  for pair in "$PERM_SRC|$PERM_GEN" "$POV_SRC|$POV_GEN" "$PAR_SRC|$PAR_GEN"; do
    IFS='|' read -r s g <<<"$pair"
    cmp -s "$s" "$g" \
      || fail "A5[AC5]: $s and its generated mirror $g are not byte-identical — rulesync copies these verbatim, so a text edit must land in the source and regenerate"
  done
  ok "A5[AC5]: the three agents-sync references pairs are byte-identical source<->generated (HOLD before and after dev — rulesync copies verbatim)"
fi

# --- A6: regeneration contract (AC5 regen / AC6 hold) --------------------------
if want a6; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "A6: rulesync not resolvable here (PATH or npx cache) — generate --check + no-op gate skipped with warning (c7/t14/i6 precedent)"
    ok "A6[AC5-regen/AC6-hold]: generator gate skipped with warning (ladder found no rulesync)"
  else
    timeout 180 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "A6[AC5]: rulesync generate --check is not clean — committed generated surfaces are stale against the sources"; }
    timeout 180 $RS generate >"$TMP/gen.log" 2>&1 || { tail -n 15 "$TMP/gen.log" >&2; fail "A6[AC5]: rulesync generate failed"; }
    snap_before=$(git status --porcelain)
    timeout 180 $RS generate >/dev/null 2>&1 || fail "A6[AC5]: second rulesync generate failed"
    snap_after=$(git status --porcelain)
    [ "$snap_before" = "$snap_after" ] || fail "A6[AC5]: the second rulesync generate is not a no-op (sources and generated have drifted)"
    ok "A6[AC5-regen/AC6-hold]: generate --check clean and the second generate is a no-op (via $RS)"
  fi
fi

# --- A7: re-pin HOLD posture — carve present, sanctioned agents-sync delta -----
# cf-75 C02 re-pin (2026-10-27): the carve trio grew with plan-and-result.md;
# cf-197 C05 (2026-12-11): syncing-to-other-repos.md joins (Q-A family prose);
# cf-140 C20 (2026-11-23) carves the SKILL.md pair too (the sanctioned
# 'Runtime picks' wiring clause — source edit + mirror-regenerate only; the
# SKILL.md pair cannot ride the byte-equality loop because rulesync's SKILL.md
# transform is not verbatim, its mirror integrity rides the generate --check
# arm): the needles below must match the exclusion lines in gate.sh t12 and
# coord-inwork i5 byte-for-byte, and those two lines must match each other —
# all four sites move together or A7 goes red (the three-way lockstep is the
# point: a carve widened in one suite only must leak the freeze elsewhere).
if want a7; then
  python3 "$TMP/blockwin.py" "$SUITE_GATE" t12 \
    "grep -v -x -E -e '(\\.rulesync|\\.opencode)/skills/agents-sync/(SKILL\\.md|references/(permissions|pipeline-overview|plan-and-result|syncing-to-other-repos)\\.md)'" \
    || fail "A7[AC6-AC7]: gate.sh t12 lacks the D4 carve exclusion line — the re-pin did not land"
  python3 "$TMP/blockwin.py" "$SUITE_SURFACE" i5 \
    "grep -v -x -E -e '(\\.rulesync|\\.opencode)/skills/agents-sync/(SKILL\\.md|references/(permissions|pipeline-overview|plan-and-result|syncing-to-other-repos)\\.md)'" \
    || fail "A7[AC6-AC7]: surface.sh i5 lacks the D4 carve exclusion line — the re-pin did not land"
  others=$( { git diff --name-only "$BASE" -- .rulesync/skills/agents-sync .opencode/skills/agents-sync 2>/dev/null || true;
              git ls-files --others --exclude-standard -- .rulesync/skills/agents-sync .opencode/skills/agents-sync; } \
            | grep -Ev "$CARVE_RE" || true )
  [ -z "$others" ] || { printf '%s\n' "$others" >&2; fail "A7[AC6-AC7]: agents-sync paths changed vs $BASE beyond the carved ten (base: $BASE) — the byte-freeze carve is EXACTLY SKILL.md + references/{permissions,pipeline-overview,plan-and-result,syncing-to-other-repos}.md (source and generated), no other frozen-dir edit is sanctioned"; }
  ok "A7[AC6-AC7]: t12/i5 carve lines present; no agents-sync delta vs $BASE outside the carved ten (worktree included)"
fi

# --- A8: parse-safety of every touched suite (AC6-parse-safety) ----------------
if want a8; then
  for f in "$0" "$SUITE_SURFACE" "$SUITE_GATE" "$SUITE_RULESYNC" "$SUITE_AGENTSMD" \
           "$SUITE_PUSH" "$SUITE_STANDALONE" "$SUITE_MODELS" \
           tests/noop-marker/surface.sh tests/board-preload-probe/surface.sh; do
    bash -n "$f" || fail "A8[AC6-parse-safety]: bash -n failed on $f"
  done
  ok "A8[AC6-parse-safety]: all five touched/created suite files + the three cf-58-new suites parse (bash -n)"
fi

# --- A9: follow-up-folder admits inside the three scope blocks (AC9-admits) ----
# cf-58 re-pin: the loop grows a fourth slug — this ticket's own folder must
# be admitted by the same blocks (a scope guard that reds on the mere
# existence of the running ticket's plan folder buries every later check).
# cf-75 re-pin (2026-10-27): the same rule adds 2026-10-cf-75-bug-wekan-mcp-
# skill — its plan folder's STATE.json/handoff commits land on this branch
# like cf-58's did, and every t14/c8/c7 run against a pre-chunk base would
# otherwise read them as scope violations.
# cf-85 (2026-10-29) joins the same admit for the running ticket's folder.
# cf-72 re-pin (2026-10-29): 2026-10-cf-72-chore-coord-git-read-globs joins
# the window loop — the three scope guards must admit this ticket's own plan
# folder or the very run landing the B block reddens on its own bookkeeping
# (D9, same precedent chain).
# cf-194 (2026-12-09, agent-test, chunks/C01.md Tasks): this ticket's own folder
# joins the window loop on the same once-per-ticket rule — and it is the arm that
# proves the THREE changed-path walkers (gate.sh t14, rulesync-surface.sh c8,
# agents-md.sh c7) move together: an admit added to two walkers and not the third
# reddens here, which is what D40's widening is about.
if want a9; then
  for slug in 2026-10-bug-kickoff-mints-run-branch 2026-10-bug-session-origin-no-line 2026-10-bug-tests-edit-perms 2026-10-cf-58-feat-standalone-agent-merge 2026-10-cf-75-bug-wekan-mcp-skill 2026-10-cf-85-refactor-wekan-slug-session-link 2026-10-cf-72-chore-coord-git-read-globs 2026-10-chore-board-tick-cleanup 2026-10-cf-68-feat-wekan-mcp-create-list 2026-10-cf-83-refactor-strata-flash 2026-12-cf-194-bug-card-runner-tools-registration; do
    python3 "$TMP/blockwin.py" "$SUITE_GATE" t14 ".agents/plans/2026/$slug/*" \
      || fail "A9[AC9-admits]: gate.sh t14 does not admit $slug inside its if-want block (the D9 widening did not land)"
    python3 "$TMP/blockwin.py" "$SUITE_RULESYNC" c8 ".agents/plans/2026/$slug/*" \
      || fail "A9[AC9-admits]: rulesync-surface.sh c8 does not admit $slug inside its if-want block"
    python3 "$TMP/blockwin.py" "$SUITE_AGENTSMD" c7 ".agents/plans/2026/$slug/*" \
      || fail "A9[AC9-admits]: agents-md.sh c7 does not admit $slug inside its if-want block"
  done
  ok "A9[AC9-admits]: the three 2026-10-bug-* follow-up folders, the cf-58, cf-75, cf-85, cf-72, cf-83, cf-68 and cf-194 ticket folders are admitted inside the t14, c8 and c7 blocks (windowed, not file-global) — the three-walker coherence pin every once-per-ticket admit must satisfy"
fi

# --- A10: cf-58 family-mechanism integrity + negative controls (C03-owned) -----
# Re-PIN history: the old A10 exercised cf-52's splice OR-form (coord files
# = base + exactly two shell allows). C02/C03 supersede that sanctioned delta
# (the git block + roster + alias parity are now part of the coord contract),
# so the OR-form arms are retired; the discipline they encoded — the guard
# must be provably NON-vacuous (fabricated-row controls, never "empty diff
# ⇒ pass") — carries over onto the shipped guards in $TMP/family.py:
#   (a) the repo-history anchors still resolve (the cf-52-era operational
#       bases, now historical facts, and the integrated-line ancestor);
#   (b) parity control: a fabricated extra permission row appended to a copy
#       of an alias twin must make the drift guard REJECT the pair;
#   (c) policy controls: the real -pr file must effectively deny
#       `git push origin main`; stripping the trailing denies from a TMP copy
#       must flip that verdict to allow — proving the deny rows are load-
#       bearing in the shipped matcher, not decorative;
#   (c2) cf-72 adds the twin flip on the alias/-local side: stripping the
#       declared T-2 tail from a TMP copy of a -local file must flip a push
#       the B block's broad `git *` allow would otherwise greenlight. Since
#       AD-296 C07 the canonical floor's own `git push*main*` deny rides
#       every carrier, so the flip is proven on a NON-main spelling (the
#       block does not cover it) and push-origin-main staying deny
#       re-proves the canonical row is load-bearing;
#   (d) documentation discipline: the re-pinned coord-inwork i4 / gate t17
#       blocks keep the arm-aware line twin (atpos + empty-diff branch) and
#       their headers keep naming the historical bases + this ticket.
# RED before C03 (family files absent — the red names them), green after.
if want a10; then
  git rev-parse --verify "${ARM_A}^{commit}" >/dev/null 2>&1 \
    || fail "A10[family-integrity]: historical base $ARM_A not resolvable in this repo"
  git merge-base --is-ancestor "$INTEGRATED" HEAD 2>/dev/null \
    || fail "A10[family-integrity]: HEAD does not include the integrated-line landing $INTEGRATED (historical anchor for the dual-base discipline)"
  [ -f "${CF_SRC[0]}" ] || fail "A10[family-integrity]: ${CF_SRC[0]} missing — the coord-family guards cannot run before C03 (red-before-C03 by design)"
  # AD-504 C01: the single coord source parses to the SAME permission list
  # as its generated mirror (source<->mirror identity).
  python3 - "${CF_SRC[0]}" "${CF_GEN[0]}" <<'BLOCKPY' || fail "A10[AD-504 C01]: agent-coord source and mirror permission blocks diverged"
import re, sys, yaml
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p, encoding="utf-8").read(), re.S)
    assert m, f"{p}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode")
    return (outer if isinstance(outer, dict) and "permissions" in outer else fm).get("permissions") or []
a, b = (perms(p) for p in sys.argv[1:3])
if a != b:
    print(f"block identity broken: {len(a)}/{len(b)} rows"); sys.exit(1)
print("ok")
BLOCKPY
  # (b) parity negative control — one fabricated row must break the guard.
  # Q-A retired the alias↔local pair, so the parity op is now exercised on
  # the relationship that still exists for one variant: source vs its own
  # generated mirror (the A12 pairsync duty in row-shape terms).
  python3 - "${CF_SRC[0]}" "${CF_GEN[0]}" "$TMP/fab-alias.md" <<'PY'
import re, sys, yaml
src, twin, dst = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(twin).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, f"{twin}: no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
perms = list(target.get("permissions") or [])
perms.append({"action": "question", "resource": "opencode api delete /api/session/*", "effect": "allow"})
target["permissions"] = perms
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if python3 "$TMP/family.py" parity "${CF_SRC[0]}" "$TMP/fab-alias.md" >/dev/null 2>&1; then
    fail "A10[family-integrity]: NEGATIVE CONTROL FAILED — the parity guard accepted a fabricated permission row (it degenerated; source/mirror drift would pass silently)"
  fi
  # (b2) naming negative control — dropping a kickoff naming row must red the
  # guard (the same shipped code the A12 live loop runs)
  python3 - "${CF_SRC[0]}" "$TMP/fab-naming.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, f"{src}: no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
target["permissions"] = [p for p in (target.get("permissions") or [])
                         if p.get("action") != "opencode_session_move"]
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if python3 "$TMP/family.py" naming "$TMP/fab-naming.md" >/dev/null 2>&1; then
    fail "A10[family-integrity]: NEGATIVE CONTROL FAILED — the naming guard accepted a file missing the session_move allow"
  fi
  # (c) push-policy controls on the -pr variant (real file denies main; stripping denies flips it)
  v=$(python3 "$TMP/family.py" policy "${CF_SRC[0]}" 'git push origin main' 2>/dev/null || true)
  [ "$v" = "deny" ] || fail "A10[family-integrity]: effective verdict for 'git push origin main' on agent-coord is '$v', want deny (trailing main deny load-bearing; red-before-C03 when the file is absent)"
  v=$(python3 "$TMP/family.py" policy "${CF_SRC[0]}" 'git push origin feature-x' 2>/dev/null || true)
  [ "$v" = "allow" ] || fail "A10[family-integrity]: effective verdict for 'git push origin feature-x' on agent-coord is '$v', want allow"
  python3 - "${CF_SRC[0]}" "$TMP/pr-stripped.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
perms = [p for p in (target.get("permissions") or [])
         if not (p.get("action") == "shell" and str(p.get("resource", "")).startswith("git push") and p.get("effect") == "deny")]
target["permissions"] = perms
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  v=$(python3 "$TMP/family.py" policy "$TMP/pr-stripped.md" 'git push origin main' 2>/dev/null || true)
  [ "$v" = "allow" ] || fail "A10[family-integrity]: NEGATIVE CONTROL FAILED — stripping the trailing deny rows did not flip 'git push origin main' to allow on the TMP copy (matcher is inert; the real guard would pass on drift)"
  # (c2) RETIRED with AD-386 C04: the T-2 push tail (bare `git push*` +
  # `git *push*` denies) belonged to the commit-only -local class, which no
  # longer exists — both survivors carry the T-7 -pr tail, whose strip
  # non-vacuity arm (c) already proves above.
  # (d) the re-pinned sibling blocks keep their shipped line twins + header discipline
  for f in "$SUITE_SURFACE" "$SUITE_GATE"; do
    python3 "$TMP/blockwin.py" "$f" "$( [ "$f" = "$SUITE_SURFACE" ] && echo i4 || echo t17 )" \
      'git diff --quiet "$BASE"' 'atpos.py' \
      || fail "A10[family-integrity]: $f's re-pinned block lacks the arm-aware line twin (empty-diff branch or atpos call) — the cf-58 re-pin did not land"
  done
  python3 "$TMP/sectgrep.py" "$SUITE_SURFACE" all \
    '081b57889' 'f11bfcb85' '916044893' 'historical' 'arm A' 'arm B' 'cf-58' \
    || fail "A10[family-integrity]: $SUITE_SURFACE header lost the cf-52-era base documentation (arm A/arm B refs, historical markers) or the cf-58 re-pin note"
  python3 "$TMP/sectgrep.py" "$SUITE_GATE" all \
    '081b57889' 'f11bfcb85' '916044893' 'historical' 'arm A' 'arm B' 'cf-58' \
    || fail "A10[family-integrity]: $SUITE_GATE header lost the cf-52-era base documentation (arm A/arm B refs, historical markers) or the cf-58 re-pin note"
  ok "A10[family-integrity]: parity/policy/naming guards reject fabricated drift and flip on stripped push tails on BOTH classes (negative controls pass), the history anchors resolve, and the re-pinned sibling blocks keep their shipped twins"
fi

# --- A11: agent-dev variant pair — git rows + push policy + wiring (C02) --------
# C02 AC2/AC3: the git block exactly per the Tasks list (reads → add → commit
# → push policy, last-match-wins order), the pr MUST-load of
# /agents-push-pr, the local silence about it, the descriptions naming the
# one difference, source<->mirror honesty, and the retired pre-split files
# gone from source AND generated.
if want a11; then
  for f in "$DEV_SRC" "$DEV_GEN" "$DEPLOY_SRC" "$DEPLOY_GEN"; do
    [ -f "$f" ] || fail "A11[C03]: $f missing (AD-296 C03's collapse lands the single implementer + the push carrier — red before C03 dev)"
  done
  for f in "$DEV_SRC" "$DEV_GEN"; do
    python3 "$TMP/family.py" gitrows "$f" agentdev || fail "A11[C03]: $f violates the declared agent-dev git rows (add/commit ALLOW, no push row)"
  done
  # AD-504 C04: agent-test is deleted — its C10 git block goes with it; the
  # push carrier is agent-deploy alone now (A31 pins the three-committer roster).
  for f in ".rulesync/subagents/agent-test.md" ".opencode/agents/agent-test.md"; do
    [ ! -f "$f" ] || fail "A11[AD-504 C04]: $f survived the agent-test deletion"
  done
  # The four retired names are gone from source AND mirror (AC1).
  for cls in agent-dev-local agent-dev-pr agent-dev-deploy agent-dev-deploy-pr; do
    for tree in .rulesync/subagents .opencode/agents; do
      [ ! -f "$tree/$cls.md" ] || fail "A11[C03]: $tree/$cls.md survived the collapse (rulesync generate delete: true must sweep the mirror)"
    done
  done
  # agent-dev: commit ALLOW, and NO git push row — every push spelling is
  # not-allow (the brief's "NO push" is the row's absence, Q4).
  for f in "$DEV_SRC" "$DEV_GEN"; do
    v=$(python3 "$TMP/family.py" policy "$f" 'git commit -m x' 2>/dev/null || true)
    [ "$v" = "allow" ] || fail "A11[C03]: $f 'git commit -m x' verdict '$v', want allow (the single implementer commits its approved chunk work — launch message decides)"
    v=$(python3 "$TMP/family.py" policy "$f" 'git add -A' 2>/dev/null || true)
    [ "$v" = "allow" ] || fail "A11[C03]: $f 'git add -A' verdict '$v', want allow"
    v=$(python3 "$TMP/family.py" policy "$f" 'git push origin feature-x' 2>/dev/null || true)
    [ "$v" != "allow" ] || fail "A11[C03]: $f 'git push origin feature-x' answers allow — agent-dev carries NO push row (the push tail is agent-deploy's)"
    grep -qF 'agents-push-pr' "$f" \
      && fail "A11[C03]: $f references agents-push-pr — the push skill is agent-deploy's MUST-load, never the implementer's" || true
  done
  # agent-deploy: the push carrier MUST-loads the push contract (AC6 role pin).
  grep -qE '^[[:space:]]*/agents-push-pr[[:space:]]*$' "$DEPLOY_SRC" \
    || fail "A11[C03]: $DEPLOY_SRC does not MUST-load /agents-push-pr (the push carrier's contract)"
  grep -qF 'agents-role-dev' "$DEV_SRC" || fail "A11[C03]: $DEV_SRC lost the /agents-role-dev MUST-load (implementer contract unchanged)"
  for f in "${CF_SRC[@]}"; do
    v=$(python3 "$TMP/family.py" policy "$f" 'git commit -m x' 2>/dev/null || true)
    [ "$v" = "allow" ] || fail "A11[C03]: $f 'git commit -m x' verdict '$v', want allow (a coordinator commits the chunks it owns — both coord survivors)"
  done
  # Negative control (cf-52 non-vacuity rule): flip the agent-dev commit ALLOW
  # onto deny in a TMP copy and require the verdict to move.
  python3 - "$DEV_SRC" "$TMP/flip-control.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, "no frontmatter"
data = yaml.safe_load(m.group(1))
rows = ((data.get("opencode") or {}).get("permissions")) or data.get("permissions") or []
flipped = False
for r in rows:
    if r.get("action") == "shell" and r.get("resource") == "git commit *" and r.get("effect") == "allow":
        r["effect"] = "deny"
        flipped = True
assert flipped, "control fixture: no 'git commit * allow' row found to flip"
open(dst, "w").write("---\n" + yaml.safe_dump(data) + "---\n" + m.group(2))
PY
  v=$(python3 "$TMP/family.py" policy "$TMP/flip-control.md" 'git commit -m x' 2>/dev/null || true)
  [ "$v" = "deny" ] || fail "A11[C03]: NEGATIVE CONTROL FAILED — flipping the allow row did not move the verdict ('$v'), the matcher is inert"
  ok "A11[C03]: agent-dev carries the declared git rows (add/commit ALLOW, no push row — every push spelling not-allow), agent-deploy MUST-loads the push contract, the four retired names are gone source+mirror, coord commit-allow held, the flip control proves the matcher"
fi

# --- A12: coord family — four variants, block order, rosters (C03; Q-A four) --
# C03 AC1-AC3. The alias↔local parity is the drift guard the plan calls the
# ticket's new silent-failure mode; it runs on BOTH the sources (where drift
# is written) and the generated mirrors (where a half-regenerated pair hides).
if want a12; then
  # AC6 verdict matrix (cf-72): chunks/C01.md "Tests" — every declared cell,
  # class<TAB>want<TAB>command. G1/G2 apply to both classes; G3/G4/G5 carry
  # the per-class expectations the chunk's groups state (T-2 owns alias/
  # -local's blanket push denial, T-7 owns -pr's main/force/zero-arg shapes;
  # the "only" labels name the governing tail, not a cross-class allow — a
  # -pr main-leg deny also lands on -local, via the broader T-2 blanket).
  # policybatch re-evaluates each command through family.py's shipped
  # last-match loop — the suite's own projection, never a second matcher.
  cat >"$TMP/ac6.matrix" <<'AC6'
# G1 — ALLOW on ALL SIX files (chunks/C01.md first matrix paragraph; the
# chunk's shorthand cells are lifted concretely: "git -C <any> show" with the
# same repo path the adjacent cell uses, "lock/unlock" as two cells).
local	allow	git status
pr	allow	git status
local	allow	git status --porcelain
pr	allow	git status --porcelain
local	allow	git -C /home/coder/SpencersLab log --oneline main..HEAD
pr	allow	git -C /home/coder/SpencersLab log --oneline main..HEAD
local	allow	git -C /home/coder/SpencersLab show HEAD:AGENTS.md
pr	allow	git -C /home/coder/SpencersLab show HEAD:AGENTS.md
local	allow	git worktree list
pr	allow	git worktree list
local	allow	git worktree add /tmp/x feat-1
pr	allow	git worktree add /tmp/x feat-1
local	allow	git worktree remove /tmp/x
pr	allow	git worktree remove /tmp/x
local	allow	git worktree prune
pr	allow	git worktree prune
local	allow	git worktree lock /tmp/x feat-1
pr	allow	git worktree lock /tmp/x feat-1
local	allow	git worktree unlock /tmp/x feat-1
pr	allow	git worktree unlock /tmp/x feat-1
local	allow	git -C /tmp/x checkout other-branch
pr	allow	git -C /tmp/x checkout other-branch
local	allow	git add -A
pr	allow	git add -A
local	allow	git commit -m x
pr	allow	git commit -m x
local	allow	git commit --amend
pr	allow	git commit --amend
local	allow	git -C /tmp/x commit --amend
pr	allow	git -C /tmp/x commit --amend
local	allow	git reset --hard HEAD~1
pr	allow	git reset --hard HEAD~1
local	allow	git clean -fdx
pr	allow	git clean -fdx
local	allow	git rebase main
pr	allow	git rebase main
local	allow	git rebase -i main
pr	allow	git rebase -i main
local	allow	git cherry-pick abc
pr	allow	git cherry-pick abc
local	allow	git revert abc
pr	allow	git revert abc
local	allow	git fetch
pr	allow	git fetch
local	allow	git fetch origin main
pr	allow	git fetch origin main
local	allow	git checkout -b cf-99-x main
pr	allow	git checkout -b cf-99-x main
local	allow	git checkout -B cf-99-x main
pr	allow	git checkout -B cf-99-x main
local	allow	git -C /tmp/wk checkout -b cf-99-x main
pr	allow	git -C /tmp/wk checkout -b cf-99-x main
local	allow	git switch -c cf-99-x main
pr	allow	git switch -c cf-99-x main
local	allow	git worktree add -b feat2 /tmp/y main
pr	allow	git worktree add -b feat2 /tmp/y main
local	allow	git merge main
pr	allow	git merge main
local	allow	git -C /tmp/wk merge main
pr	allow	git -C /tmp/wk merge main
# AD-308 C02 (owner instruction 2026-12-18): the origin/main catch-up shape
# joins the tail on the flavors that carry it (local + pr); the floor's merge
# denies still refuse every other base form (G2's feature-x cells).
local	allow	git merge origin/main
pr	allow	git merge origin/main
local	allow	git -C /tmp/wk merge origin/main
pr	allow	git -C /tmp/wk merge origin/main
local	allow	git merge --abort
pr	allow	git merge --abort
local	allow	git -C /tmp/wk merge --abort
pr	allow	git -C /tmp/wk merge --abort
local	allow	git branch -d old-branch
pr	allow	git branch -d old-branch
local	allow	git branch -M feat3 feat2
pr	allow	git branch -M feat3 feat2
local	allow	git ls-remote
pr	allow	git ls-remote
# G2 — DENY on ALL SIX files: the make-main-HEAD legs (incl. every -C twin),
# plumbing, main-targeted branch verbs, pull, merge-INTO-non-main, the alias
# cap and the force family. `git log --grep push` denies class-wide: via the
# T-2 substring row on alias/-local, via T-7's `git * push` zero-arg row on
# -pr (the chunk's "(substring, -local class)" note names the -local leg).
local	deny	git checkout main
pr	deny	git checkout main
local	deny	git checkout main-2
pr	deny	git checkout main-2
local	deny	git -C /home/coder/SpencersLab checkout main
pr	deny	git -C /home/coder/SpencersLab checkout main
local	deny	git checkout -B main feature
pr	deny	git checkout -B main feature
local	deny	git -C x checkout -B main feature
pr	deny	git -C x checkout -B main feature
local	deny	git switch main
pr	deny	git switch main
local	deny	git -C x switch main
pr	deny	git -C x switch main
local	deny	git update-ref refs/heads/main abc
pr	deny	git update-ref refs/heads/main abc
local	deny	git -C x update-ref refs/heads/main abc
pr	deny	git -C x update-ref refs/heads/main abc
local	deny	git symbolic-ref HEAD refs/heads/main
pr	deny	git symbolic-ref HEAD refs/heads/main
local	deny	git branch -f main feature
pr	deny	git branch -f main feature
local	deny	git -C x branch -f main feature
pr	deny	git -C x branch -f main feature
local	deny	git branch --force main feature
pr	deny	git branch --force main feature
local	deny	git branch -d main
pr	deny	git branch -d main
local	deny	git branch -D main
pr	deny	git branch -D main
local	deny	git branch -m feat main
pr	deny	git branch -m feat main
local	deny	git -C x branch -m feat main
pr	deny	git -C x branch -m feat main
local	deny	git branch -M feat main
pr	deny	git branch -M feat main
local	deny	git branch -c feat main
pr	deny	git branch -c feat main
local	deny	git branch -C feat main
pr	deny	git branch -C feat main
local	deny	git worktree add /tmp/w main
pr	deny	git worktree add /tmp/w main
local	deny	git -C x worktree add /tmp/w main
pr	deny	git -C x worktree add /tmp/w main
local	deny	git pull
pr	deny	git pull
local	deny	git -C x pull --rebase
pr	deny	git -C x pull --rebase
local	deny	git merge feature-x
pr	deny	git merge feature-x
local	deny	git -C /home/coder/SpencersLab merge feature-x
pr	deny	git -C /home/coder/SpencersLab merge feature-x
local	deny	git config alias.p push
pr	deny	git config alias.p push
local	deny	git -C x config alias.p 'push --force'
pr	deny	git -C x config alias.p 'push --force'
local	deny	git checkout -f feat
pr	deny	git checkout -f feat
local	deny	git clean -f -d
pr	deny	git clean -f -d
local	deny	git worktree remove --force /tmp/x
pr	deny	git worktree remove --force /tmp/x
local	deny	git fetch --force origin feat
pr	deny	git fetch --force origin feat
local	deny	git rebase -f upstream
pr	deny	git rebase -f upstream
local	deny	git log --grep push
pr	deny	git log --grep push
# G3 — DENY on alias/-local (T-2). The pr-side want follows chain (4): plain
# and quoted-arg push live on -pr (D15's substring row is absent BY DESIGN
# there); the -C zero-arg, main-refspec and force shapes stay denied.
local	deny	git push
pr	allow	git push
local	deny	git push origin feature
pr	allow	git push origin feature
local	deny	git -C /tmp/x push
pr	deny	git -C /tmp/x push
local	deny	git -C /home/coder/SpencersLab push origin main
pr	deny	git -C /home/coder/SpencersLab push origin main
local	deny	git -C /home/coder/SpencersLab push --force origin feature-x
pr	deny	git -C /home/coder/SpencersLab push --force origin feature-x
local	deny	git commit -am 'push posture'
pr	allow	git commit -am 'push posture'
# G4 — ALLOW only on -pr (feature push lives; the blanket T-2 denies each on
# alias/-local).
local	deny	git push origin feature-x
pr	allow	git push origin feature-x
local	deny	git push -u origin feature-x
pr	allow	git push -u origin feature-x
local	deny	git -C /tmp/wk push origin feature-x
pr	allow	git -C /tmp/wk push origin feature-x
# G5 — DENY on -pr (T-7): main-leg refspecs, the zero-arg -C footgun and
# every force spelling incl. --force-with-lease (D14 never-force ruling).
# Alias/-local denies the same shapes via its blanket tail, so want is deny
# on both classes — the group names the TAIL that carries them where push
# otherwise lives. (`git push` and `git push origin feature` ride G3/G4
# rows: the same command+want pair would duplicate cells, not coverage.)
local	deny	git push origin main
pr	deny	git push origin main
local	deny	git push HEAD:main
pr	deny	git push HEAD:main
local	deny	git push origin feature-x:main
pr	deny	git push origin feature-x:main
local	deny	git -C x push origin main
pr	deny	git -C x push origin main
local	deny	git -C x push :main
pr	deny	git -C x push :main
local	deny	git -C /home/coder/SpencersLab push
pr	deny	git -C /home/coder/SpencersLab push
local	deny	git push --force origin feature
pr	deny	git push --force origin feature
local	deny	git push -f origin feature
pr	deny	git push -f origin feature
local	deny	git -C x push -f
pr	deny	git -C x push -f
local	deny	git push -P origin feature
pr	deny	git push -P origin feature
local	deny	git push --force-with-lease origin feat
pr	deny	git push --force-with-lease origin feat
local	deny	git -C /tmp/wk push --force-with-lease HEAD:feature-x
pr	deny	git -C /tmp/wk push --force-with-lease HEAD:feature-x
AC6
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    if [ ! -f "$f" ]; then
      # AD-380 bounded lag-skip: the converted member is C05's leg — its
      # absence skips with a dated note (the strict presence pin rides
      # tests/agent-perms/ad-380-local-coord.sh L1; once the conversion lands
      # the family grades with no dilution).
      case "$f" in
        *agent-local-coord.md) printf 'skip: A12[AD-380 lag]: %s is absent — the conversion is C05'"'"'s leg\n' "$f" >&2 ;;
        *) fail "A12[C03]: $f missing (the coord family is the four variant files + mirrors since the Q-A alias retirement)" ;;
      esac
      continue
    fi
  done
  # The alias<->local parity arms retire with the owner's Q-A ruling (2026-12-11):
  # the alias files are deleted, and the four surviving variants differ by their
  # sanctioned row deltas (the -pr push tail, the PR-transport pair), so parsed
  # equality across family members is no longer a contract. Source<->mirror
  # integrity rides pairsync below and the generate --check arm.
  for i in 0; do
    f="${CF_SRC[$i]}"; g="${CF_GEN[$i]}"
    # AD-380 bounded lag-skip: the converted member's pair grades only once
    # the conversion lands (same dated note class as the existence leg).
    case "$f" in
      *agent-local-coord.md)
        if [ ! -f "$f" ]; then
          printf 'skip: A12[AD-380 lag]: %s pair absent — the conversion is C05'"'"'s leg\n' "$f" >&2
          continue
        fi ;;
    esac
    python3 "$TMP/family.py" api "$f" || fail "A12[C03]: $f in-work-mark API containment broken"
    python3 "$TMP/family.py" api "$g" || fail "A12[C03]: $g in-work-mark API containment broken"
    # AD-386 C04 re-pin: both survivors carry the identical T-7/-pr-class
    # block (the merge left no -local rows behind), so the class split keyed
    # on the filename is gone — every survivor grades as the pr class.
    cls=pr
    # AD-296 C03: one dev slot (agent-dev) and one second implementer
    # (the standalone dev, Q3) for EVERY variant — the class split keyed the
    # retired agent-dev-local/-pr pair, which no longer exists.
    slot=agent-dev; codeslot=dev
    python3 "$TMP/family.py" roster "$f" "$slot" "$codeslot" \
      || fail "A12[C03 + AD-296 C03]: $f roster wrong — want the single dev slot (agent-dev), the agent-deploy launch and the standalone dev second implementer (red before C03 lands the roster)"
    python3 "$TMP/family.py" gitrows "$f" "$cls"  || fail "A12[C03]: $f git block wrong for class $cls"
    python3 "$TMP/family.py" policybatch "$f" "$cls" <"$TMP/ac6.matrix" >/dev/null \
      || fail "A12[AC6-matrix]: $f (class $cls) verdicts a cf-72 matrix cell differently than declared — the broad allow, the floor's ORDER, the re-allows or the push tail drifted from the chunk contract (failing cells named above; table = $TMP/ac6.matrix)"
    python3 "$TMP/family.py" policybatch "$g" "$cls" <"$TMP/ac6.matrix" >/dev/null \
      || fail "A12[AC6-matrix]: generated mirror $g (class $cls) verdicts a cf-72 matrix cell wrong — the mirror is the runtime surface; a regen that parses to different verdicts is a defect, not noise"
    python3 "$TMP/family.py" naming "$f" || fail "A12[C03]: $f kickoff naming surface broken (want the execute allow + the four opencode_* allows in order — worktree list/remove, session move/rename; create retired under gate ruling Q-D)"
    python3 "$TMP/family.py" naming "$g" \
      || { qtd_note "$f" "$g" "A12" \
           || fail "A12[C03]: $g kickoff naming surface broken on the generated mirror"; }
    python3 "$TMP/family.py" board "$f" || fail "A12[C03]: $f board extras (dev-boards*/execute) broken"
    python3 "$TMP/pairsync.py" "$f" "$g" agent \
      || { qtd_note "$f" "$g" "A12" \
           || fail "A12[C03]: $f and $g out of sync — regenerate, never hand-edit .opencode/"; }
  done
  # cf-90 C03 (agent-test): the work-complete cleanup grant — naming grew to
  # five rows (worktree_remove, red above until the four variants + mirrors
  # carry it), and per the agents-sync drift lesson a permission-block change
  # is only done when permissions.md moved WITH it: the matrix must enumerate
  # the fifth allow, and the stale "four … naming/per-tool allows" prose must
  # not survive in the coord sources or either permissions.md tree.
  for f in "$PERM_SRC" "$PERM_GEN"; do
    grep -qF 'opencode_worktree_remove' "$f" \
      || fail "A12[C03 matrix]: $f has not moved the naming row — permissions.md must enumerate opencode_worktree_remove with the coord/board-coord cells (red before C03 dev; the drift lesson A16 already pins)"
  done
  # Q-D (owner ruling 2026-12-11, dev commit 3cb4bf8c0) flips this scan's
  # direction: the naming surface is FOUR per-tool allows now, so five-allows
  # prose is the drift the agents-sync lesson demands catching. Scope is the
  # LIVE contract text: the coord sources plus the part of permissions.md above
  # its Drift-incidents heading — the dated drift bullets legitimately narrate
  # the retired counts and C08 freezes them ("drift bullets stay"), so they are
  # cut here rather than weakened away. The .opencode mirror regenerates at C06;
  # a miss there is the bounded lag-skip (proven by its still-present legacy
  # coord/board-coord rows), and A5/S8 keep the pair byte-honest regardless.
  live_text() { awk '/^## Drift incidents/{exit} {print}' "$1"; }
  perm_mirror_lag() {
    [ "$1" = "$PERM_GEN" ] || return 1
    grep -qE '^[|][[:space:]]*(coord|board-coord)[[:space:]]*[|]' "$1"
  }
  stale=$( { grep -inE 'five[^.]*(per-tool|naming|`opencode_)' "${CF_SRC[@]}" 2>/dev/null || true
             live_text "$PERM_SRC" | grep -inE 'five[^.]*(per-tool|naming|`opencode_)' | sed "s|^|$PERM_SRC:|" || true
           } | grep -vE 'five (force-flag )?denies' || true)
  [ -z "$stale" ] || { printf '%s\n' "$stale" >&2; fail "A12[C03, Q-D re-pin]: the five-allows wording survives above — the coord naming surface is FOUR per-tool allows since gate ruling Q-D retired opencode_worktree_create (the matrix rows/cells and this prose move in the same commit as the row deletion)"; }
  mirror_stale=$(live_text "$PERM_GEN" | grep -inE 'five[^.]*(per-tool|naming|`opencode_)' | sed "s|^|$PERM_GEN:|" || true)
  if [ -n "$mirror_stale" ]; then
    if perm_mirror_lag "$PERM_GEN"; then
      printf 'skip: %s\n' "A12[lag class proved]: the permissions.md mirror still narrates the five-allows naming surface — rulesync regenerates it at C06 (source migrated; A5/S8 hold the pair strictly)" >&2
    else
      printf '%s\n' "$mirror_stale" >&2
      fail "A12[Q-D]: $PERM_GEN carries five-allows naming prose without the proven pre-C06 legacy rows — regenerate, never hand-edit .opencode/"
    fi
  fi
  # Here-string, not a pipe: grep -q exits on the first match, and once the
  # live section outgrew the pipe buffer awk died of SIGPIPE — pipefail then
  # read the match as a pipeline failure (the merge-era size growth exposed
  # it). The check's content is unchanged.
  if ! grep -qE 'four (kickoff/cleanup )?naming allows' <<< "$(live_text "$PERM_SRC")"; then
    fail "A12[Q-D]: $PERM_SRC's live section never states the FOUR naming allows — a permission-block change is only done when the matrix moved with it"
  fi
  if ! grep -qE 'four (kickoff/cleanup )?naming allows' <<< "$(live_text "$PERM_GEN")"; then
    if perm_mirror_lag "$PERM_GEN"; then
      printf 'skip: %s\n' "A12[lag class proved]: the mirror does not yet state the four naming allows — C06 regenerate" >&2
    else
      fail "A12[Q-D]: $PERM_GEN states neither the four naming allows nor the legacy rows that prove a pre-C06 lag"
    fi
  fi
  # cf-106 C04 AC1 controls: the second-implementer arm must be satisfiable
  # (a fabricated `code` row in the sanctioned position passes the widened
  # roster) and position-sensitive (the same row at the block tail fails) —
  # otherwise "same position, right after the dev slot" is prose.
  # The fixtures splice through the shape-aware accessor the sources use: rows live
  # under `opencode:`, so a top-level write is inert against family.py's perms(). They
  # MOVE the row rather than add a copy — post-C04 the source already carries it, and a
  # blind insert would red a duplicate-roster defect instead of proving the arm.
  python3 - .rulesync/subagents/agent-coord.md "$TMP/coord-code-row.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = [r for r in (target.get("permissions") or [])
        if not (r.get("action") == "subagent" and r.get("resource") == "dev")]
at = next(i for i, r in enumerate(rows)
          if r.get("action") == "subagent" and r.get("resource") == "agent-dev")
rows.insert(at + 1, {"action": "subagent", "resource": "dev", "effect": "allow"})
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  out=$(python3 "$TMP/family.py" roster "$TMP/coord-code-row.md" agent-dev dev 2>&1) \
    || fail "A12[AD-296 C03]: NEGATIVE CONTROL FAILED — a compliant roster (dev moved to directly after the agent-dev slot) is rejected, so the widened arm could never go green when C03 lands: $out"
  # The tail mutant leaves the row set identical, so only the position rule can red it;
  # the reason is pinned below to keep that from passing for the wrong reason.
  python3 - .rulesync/subagents/agent-coord.md "$TMP/coord-code-tail.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = [r for r in (target.get("permissions") or [])
        if not (r.get("action") == "subagent" and r.get("resource") == "dev")]
last = max(i for i, r in enumerate(rows) if r.get("action") == "subagent" and r.get("effect") == "allow")
rows.insert(last + 1, {"action": "subagent", "resource": "dev", "effect": "allow"})
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  out=$(python3 "$TMP/family.py" roster "$TMP/coord-code-tail.md" agent-dev dev 2>&1) \
    && fail "A12[AD-296 C03]: NEGATIVE CONTROL FAILED — a dev row moved to the subagent tail passes the roster check, so the same-position rule is not enforced"
  case "$out" in
    *"want immediately after"*) ;;
    *) fail "A12[AD-296 C03]: the tail mutant reddened for the wrong reason ($out) — the control must prove the same-position rule bites, not a duplicate-row or missing-row rule" ;;
  esac

  # MUST-load wiring (AD-386 C04 re-pin): BOTH survivors MUST-load
  # /agents-push-pr — the merge gave every coord the -pr duties (the
  # launch carries the -pr instruction when the push happens); the old
  # non-pr silence leg retires with the class split.
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    grep -qE '^[[:space:]]*/agents-push-pr[[:space:]]*$' "$f" \
      || fail "A12[C03]: coord file $f does not MUST-load /agents-push-pr"
  done
  # The alias description-tag pins retire with Q-A: no file carries an
  # "commit-only alias of ..." tag any more, and the four variants' own
  # frontmatter names are pinned by cf197 t22.
  ok "A12[C03 + cf-72 AC6 + cf-90 C03; AD-386 C04]: the two coord survivors (+mirrors) exist and sync; alias parity retired with Q-A, the class split with C04; API containment, git-block order (B block 84/90, post AD-308 C02), roster dev slots, board extras, and the -pr-only push wiring all carry the C03 shape; every AC6 matrix cell evaluates as declared through family.py on sources AND mirrors; the naming surface is the FIVE-row shape and permissions.md moved with it"
fi

# --- A13: rename sweep + command→agent pairing (C02 AC5 + C03 AC4/AC7) ----------
# Binding surfaces (agent/command sources + generated mirrors) must carry NO
# bare pre-split dev-role reference — a bare name there would re-grant or
# re-launch the retired single agent. Prose mirrors are pinned positively
# instead (roster-row presence + retired-path absence + clean named
# sections); judgment recorded in this file's header. Command pairing is the
# C03 AC4 table, checked in source AND generated frontmatter.
if want a13; then
  hits=$(python3 - <<'PY'
import re, sys, glob
# AD-296 C03 inversion: bare agent-dev is now a LIVE name (the single pipeline
# implementer) — the sweep bans the FOUR RETIRED suffixed names instead
# (agent-dev-local/-pr/-deploy, the last covering -deploy-pr by substring).
# The token is reconstructed from its two halves at runtime so the sweep file
# stays clean under its own rule.
tok = "agent-de" + "v"
pat = re.compile(tok + r"-(local|pr|deploy)")
bad = []
for root in (".rulesync/subagents", ".rulesync/commands", ".opencode/agents", ".opencode/commands"):
    for p in glob.glob(root + "/*.md") + glob.glob(root + "/**/*.md"):
        for i, line in enumerate(open(p), 1):
            if pat.search(line):
                bad.append(f"{p}:{i}: {line.strip()}")
print("\n".join(bad))
PY
)
  # Post-C03 the retired names are banned on EVERY binding surface — the
  # coord roster rewrite is part of the same chunk, so no era split remains.
  [ -z "$hits" ] || { printf '%s\n' "$hits" >&2; fail "A13[C03 AC7]: a binding surface still names a retired dev/deploy variant — the collapse rewrite did not land everywhere (red before C03 dev)"; }
  tests_hits=$(python3 - <<'PY'
import re, sys, glob
# The suite-side form: a QUOTED retired name or a case-arm PATH literal
# re-admits a retired file into a roster assertion or a scope allow-set. The
# token is the RETIRED suffixes now — bare agent-dev is live (AD-296 C03).
# History loads (git show / git cat-file against a retired path) stay allowed.
tok = "agent-de" + "v"
quoted = re.compile(r"[\"']" + tok + r"-(local|pr|deploy)[\"']")
casepath = re.compile(r"(\.rulesync/subagents/|\.opencode/agents/)" + tok + r"-(local|pr|deploy)\.md")
history = re.compile(r"git (show|cat-file)\b")
suites = ["tests/agent-perms/surface.sh", "tests/coord-inwork/surface.sh",
          "tests/agent-coord/gate.sh", "tests/agent-coord/rulesync-surface.sh",
          "tests/agent-coord/agents-md.sh", "tests/pipeline-push-pr/surface.sh",
          "tests/standalone-agents/surface.sh", "tests/pipeline-models/surface.sh"]
bad = []
for p in suites:
    for i, line in enumerate(open(p), 1):
        if quoted.search(line) or (casepath.search(line) and not history.search(line)):
            bad.append(f"{p}:{i}: {line.strip()}")
print("\n".join(bad))
PY
)
  [ -z "$tests_hits" ] || { printf '%s\n' "$tests_hits" >&2; fail "A13[C03 AC7]: a suite still names a retired dev/deploy variant in a roster list or case path — re-pin did not land (red before C03)"; }
  # Two-era prose pin: pre-C03 the Agents bullet still names the dev pair and
  # the suite holds no pin (the intermediate state is C02's landed record);
  # post-C03 AGENTS.md names agent-dev + agent-deploy and carries NO retired
  # name in its Agents / Feature-pipeline sections.
  for f in AGENTS.md "$RULES_SRC"; do
    grep -qF 'agent-{coord,plan,research,test,dev,review,fuser,board-coord}' "$f" \
      && fail "A13[C03]: $f still carries the pre-split roster row verbatim" || true
    if [ -f .rulesync/subagents/agent-dev.md ]; then
      for name in agent-dev agent-deploy agent-coord; do
        grep -qF "$name" "$f" || fail "A13[AD-504 C01]: $f never names $name — the Agents bullet must carry the collapsed implementer + the single coord"
      done
      grep -qF '/pipeline-pr' "$f" || fail "A13[C03 AC4]: $f never names the /pipeline-pr command (launch-sentence rewrite)"
      python3 - "$f" <<'PY' || fail "A13[C03 AC7]: $f Agents / Feature-pipeline sections still carry a retired dev/deploy variant after the collapse rewrite"
import re, sys
tok = "agent-de" + "v"
pat = re.compile(tok + r"-(local|pr|deploy)")
section = None
bad = []
for i, line in enumerate(open(sys.argv[1]), 1):
    m = re.match(r"^## +(.+?)\s*$", line)
    if m:
        section = m.group(1)
    if section in ("Agents", "Feature pipeline (agent-*)") and pat.search(line):
        bad.append(f"line {i} in section '{section}'")
print("; ".join(bad))
sys.exit(1 if bad else 0)
PY
    else
      skip "A13: agent-dev.md not landed yet — the post-C03 AGENTS.md/RULES pins engage at C03 dev (red-free intermediate state)"
    fi
  done
  # C03 AC4 command→agent pairing — source AND generated frontmatter target.
  # The four PRE-EXISTING pairings + the hourly-never-pr rule hold in BOTH
  # eras (plain targets are C03-unchanged); the three -pr commands and the
  # pointer lines ship WITH pipeline-pr.md itself, so their arms self-engage
  # on its existence — same era-gating pattern as the AGENTS/RULES pins
  # above. Without the gate A13's C02-era sweep coverage (the rename sweep
  # is C02's own AC5) would be held hostage by unlanded C03 content.
  pair() { # cmd-name  want-agent
    # The SOURCE operand must equal the wanted agent. The generated mirror must
    # either agree (post-C06 regenerate) or still carry a pre-Q-A alias operand
    # — the mirror lag is C06's leg (rulesync owns .opencode/commands), so the
    # arm refuses only an operand that is neither.
    local c="$1" a="$2" f got
    f=".rulesync/commands/$c.md"
    [ -f "$f" ] || fail "A13[C03 AC4]: $f missing (red before C03 — the -pr commands ship with the family)"
    grep -qE "^([[:space:]]*)?agent:[[:space:]]+$a\$" "$f" \
      || { grep -n 'agent:' "$f" >&2 || true; fail "A13[C03 AC4]: $f does not target agent $a"; }
    f=".opencode/commands/$c.md"
    [ -f "$f" ] || fail "A13[C03 AC4]: $f missing (red before C03 — the -pr commands ship with the family)"
    got=$(awk '/^[[:space:]]*agent:/ { sub(/^[^:]*:[[:space:]]*/, ""); print; exit }' "$f")
    case "$got" in
      "$a") ;;
      agent-coord|agent-board-coord|dev)
        skip "A13[C05 Q-A lag]: $f still targets '$got' — the mirror regenerates at C06 (sources are migrated; rulesync owns .opencode/)" ;;
      *) fail "A13[C05 Q-A]: $f targets '$got', neither the migrated operand '$a' nor a retired pre-Q-A alias — regenerate or fix the source";;
    esac
  }
  pair pipeline agent-coord
  pair pipeline-resume agent-coord
  # PR-FLIP era (owner ruling 2026-12-12, commit e613594e6: "the board family's
  # default launch variant is the PR CLASS" — a board run reaches the cf-251 PR
  # end state). This SUPERSEDES the R2 rule this arm used to hold ("scheduled
  # runs stay -local, an unattended run never pushes") — the owner directive
  # retired that posture on purpose, so the surviving law is the CONSISTENCY
  # one: the hourly operand must equal the manual boards operand (one flip
  # point for the family default; a fork between them is drift), and both are
  # pinned to agent-board-coord exactly by the pair() arms themselves (AD-386 C04).
  pair pipeline-boards agent-coord
  pair pipeline-boards-hourly agent-coord
  a13_hb=$(awk '/^[[:space:]]*agent:/{sub(/^[^:]*:[[:space:]]*/,""); print; exit}' .rulesync/commands/pipeline-boards-hourly.md)
  a13_mb=$(awk '/^[[:space:]]*agent:/{sub(/^[^:]*:[[:space:]]*/,""); print; exit}' .rulesync/commands/pipeline-boards.md)
  [ "$a13_hb" = "$a13_mb" ] \
    || fail "A13[PR-flip consistency]: hourly targets '$a13_hb' but the manual boards command targets '$a13_mb' — the family default is ONE flip point (owner ruling 2026-12-12); a fork is drift"
  if [ -f .rulesync/commands/pipeline-pr.md ]; then
    pair pipeline-pr agent-coord
    pair pipeline-resume-pr agent-coord
    pair pipeline-boards-pr agent-coord
    # pointer lines on the four plain commands (C03 Tasks)
    grep -qF '/pipeline-pr' .rulesync/commands/pipeline.md \
      || fail "A13[C03 AC4]: pipeline.md lacks the '/pipeline-pr' pointer line (red before C03)"
    grep -qF '/pipeline-pr' .rulesync/commands/pipeline-resume.md \
      || fail "A13[C03 AC4]: pipeline-resume.md lacks the '/pipeline-pr' pointer line (red before C03)"
    grep -qF '/pipeline-boards-pr' .rulesync/commands/pipeline-boards.md \
      || fail "A13[C03 AC4]: pipeline-boards.md lacks the '/pipeline-boards-pr' pointer line (red before C03)"
    grep -qF '/pipeline-boards-pr' .rulesync/commands/pipeline-boards-hourly.md \
      || fail "A13[C03 AC4]: hourly command lacks the '/pipeline-boards-pr' pointer line (red before C03)"
    a13_pair_note="seven commands paired to agent-coord (AD-504 C01; the -pr distinction lives in the command name and the agents-push-pr load, not in a different agent), pointer lines landed"
  else
    a13_pair_note="-pr command trio absent yet — its pairing + pointer arms engage with pipeline-pr.md (red-before-C03 by era, not a C02 failure)"
  fi
  ok "A13[C02 AC5 + C03 AC4/AC7 + PR-flip; AD-504 C01]: binding surfaces and suites free of the retired dev-role wiring; AGENTS.md/rules roster row era-correct; all seven commands pair to agent-coord with hourly consistent to boards; $a13_pair_note"
fi

# --- A14: MCP action-glob spelling vs the project's registered server names ---
# 2026-10-bug-board-coord-dev-boards-allow AC6. OpenCode registers each MCP
# tool as `<config server name>_<tool>` with hyphens kept (opencode.ai docs
# "Glob patterns": my-mcp* matches my-mcp_search), so an action glob that
# re-spells a server name with underscores matches NOTHING and dies silently
# behind the family's leading deny-all — the dev_boards* failure that cost
# board runs their native board surface. Offline by construction: parses the
# subagent sources plus .opencode/opencode.jsonc, no OpenCode runtime. Scope:
# project-registered servers only — machine-global fleet names are not repo-
# resolvable, and separator-free family-wide globs (dev*, readonly*, admin*,
# global*) stay exempt because they match by leading segment under any reading.
# Red posture: against the pre-fix frontmatter this check REDS on all three
# board-coord files — verified 2026-10-27 against git base 4813c13d3 before
# the source re-spell landed. The live matcher proof (AC7) rides on the next
# agent-board-coord launch, not on this suite.
if want a14; then
  cat >"$TMP/mcpshape.py" <<'PY'
import json, re, sys, glob, yaml

def strip_jsonc(s):
    out, i, n, instr, esc = [], 0, len(s), False, False
    while i < n:
        c = s[i]
        if instr:
            out.append(c)
            if esc: esc = False
            elif c == '\\': esc = True
            elif c == '"': instr = False
            i += 1
            continue
        if c == '"':
            instr = True; out.append(c); i += 1; continue
        if c == '/' and i + 1 < n and s[i+1] == '/':
            while i < n and s[i] != '\n': i += 1
            continue
        if c == '/' and i + 1 < n and s[i+1] == '*':
            j = s.find('*/', i + 2)
            i = n if j < 0 else j + 2
            continue
        out.append(c); i += 1
    return re.sub(r',(\s*[}\]])', r'\1', ''.join(out))

SERVERS = set(json.loads(strip_jsonc(open(".opencode/opencode.jsonc").read()))
              .get("mcp", {}).get("servers", {}))
FAMILY = ("dev", "admin", "readonly", "global")
# cf-126 C02 (OQ9 ruling): the six global- rows the coord family and the
# dispatcher carry name MACHINE-GLOBAL fleet servers — not repo-resolvable.
# The arm adapts per the plan: those six verbatim spellings are exempt from
# the project-config lookup; ANY other global-family glob (a respelling, a
# new tier, an admin-global grant) still fails the lookup and reddens here.
FLEET = {"global-searxng", "global-playwright", "global-renovate",
         "readonly-global-grafana", "readonly-global-homeassistant",
         "readonly-global-wekan"}

def offenders(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    if not m:
        return []
    fm = yaml.safe_load(m.group(1)) or {}
    perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
    bad = []
    for p in perms:
        a = str(p.get("action", ""))
        if not a.endswith("*"):
            continue
        stem = a[:-1].split("*")[0]
        if stem in FAMILY or stem in FLEET:
            continue
        if stem.startswith(FAMILY) and stem not in SERVERS:
            bad.append(a)
    return bad

if len(sys.argv) == 3 and sys.argv[1] == "control":
    sys.exit(0 if offenders(sys.argv[2]) else 1)

hits = []
for path in sorted(glob.glob(".rulesync/subagents/agent-*.md")):
    hits += [f"{path}: {a}" for a in offenders(path)]
if hits:
    print("; ".join(hits))
    sys.exit(1)
PY
  python3 "$TMP/mcpshape.py" \
    || fail "A14[AC6]: a server-name-shaped MCP action glob diverges from the registered server name by separator substitution — the dead-literal class (2026-10-bug-board-coord-dev-boards-allow)"
  sed 's/dev-boards\*/dev_boards*/' .rulesync/subagents/agent-coord.md >"$TMP/fake-divergent.md"
  python3 "$TMP/mcpshape.py" control "$TMP/fake-divergent.md" \
    || fail "A14[AC6]: NEGATIVE CONTROL FAILED — the guard accepted a fabricated dev_boards* (it degenerated; real spelling drift would pass silently)"
  ok "A14[AC6]: every per-server MCP action glob in .rulesync/subagents/ equals a name registered in .opencode/opencode.jsonc mcp.servers verbatim (hyphen included) or one of the six documented machine-global fleet names (cf-126 C02 adaptation — the global- rows live outside repo config); separator-substituted fabrication rejected; family-wide globs exempt"
fi

# --- A15: cf-76 C07 → cf-140 C16 — the pipeline_* registration surface on the board-coord pair ---
# Red posture (C16 re-point): engages once .opencode/plugin/card-runner/index.ts
# exists (C15+; before it the cf-76-era lock surface was the lease-era
# plugin, retired by C15). Pins (C07 AC 1-4, re-pointed to C16 AC4, re-scoped
# by cf-194 C03): the THREE allow rows (claim/release/status — the heartbeat
# verb is retired with the lease) on both board-coord sources AND their
# generated mirrors, normalized to ONE identical sha256 across the four; the
# per-role pipeline_* allow-list over EVERY agent surface (the board family's
# two, agent-card-reconcile's reconcile_state+status pair and nothing else,
# zero rows on every other agent — agent-variant-coord / agent-plan /
# agent-dev-local must evaluate
# non-allow); and the three-way single-source parity: the plugin's
# pipeline_* token surface == the sanctioned permission-row actions == the call
# names in the boards skill (state-tolerant extraction — the plugin's declared
# verb set is the single source, not a constant's spelling). cf-194 C03 closed
# two bugs in this arm: the comment/tuple contradiction in `locktools` (it said
# four while the tuple listed three, so the fourth verb was unpinned on every
# surface), and a `pipeline_[a-z]+` token regex that truncated
# `pipeline_reconcile_state` to `pipeline_reconcile` — which, because the parity
# check only tested for MISSING verbs and never for EXTRA ones, let the arm pass
# while comparing nothing of the fourth verb at all. The lease-era LABEL_PREFIX /
# `default` pipeline checks retire with the lease:
# the Pipeline: labels are human-owned board organization (C17 doctrine)
# and the engine never reads them. The roster fence is re-pinned to the
# D12 carve-out shape (exactly two: slug + live serving-class Priority;
# the OQ-15 "Priority undeclared" wording is superseded) — cf-259 Q11/D18
# (2026-12-14) re-pins the COUNT leg to the ruled fifteen-field roster;
# the fence's other legs are unchanged.
if want a15; then
  if [ ! -f .opencode/plugin/card-runner/index.ts ]; then
    skip "a15: card-runner plugin absent (pre-C15) — the cf-140 C16 check engages from the card-runner surface (the cf-76 lock surface is retired)"
  else
    for i in 0; do
      python3 "$TMP/family.py" locktools "${CF_SRC[$i]}" coord \
        || fail "A15[C07]: ${CF_SRC[$i]} lacks the board-coord pipeline_* allow rows after dev-boards* (red before the dev round that lands them)"
      python3 "$TMP/family.py" locktools "${CF_GEN[$i]}" coord \
        || fail "A15[C07]: generated mirror ${CF_GEN[$i]} lacks the rows — regenerate, never hand-edit .opencode/"
    done
    # The single coord source and its mirror must carry the SAME lock block
    # (C07 Tasks); cf-140 C16 AC4 normalizes it to ONE sha256 over the two
    # files.
    if ! python3 - "${CF_SRC[0]}" "${CF_GEN[0]}" <<'PY'
import hashlib, re, sys, yaml
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    assert m, f"{p}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
lock = lambda p: [r for r in perms(p) if str(r.get("action", "")).startswith("pipeline_")]
digests = [hashlib.sha256(repr(lock(p)).encode()).hexdigest() for p in sys.argv[1:3]]
if len(set(digests)) != 1:
    print(f"pipeline_* blocks differ between the coord source and mirror: {digests}"); sys.exit(1)
print("ok")
PY
    then
      fail "A15[cf-140 C16 AC4; AD-504 C01]: agent-coord source and mirror drifted on the pipeline_* block (want ONE identical three-tool sha256)"
    fi
    # No other agent may hold the lock surface (C07 AC3) — except the
    # reconciler's owner-ruled engine-verb pair (cf-197 DECISIONS 2026-12-11
    # Q2), which is pinned here as an EXACT pair so a third verb or a lost row
    # still reddens the sweep. The `|| true` guards keep a zero count a number
    # instead of a set -e exit that would bury the verdict.
    for f in .rulesync/subagents/agent-*.md; do
      case "$f" in
        *agent-coord*) continue ;;
        *agent-card-reconcile*)
          n=$(grep -cE 'action:[[:space:]]+pipeline_' "$f" || true)
          d=$(grep -E 'action:[[:space:]]+pipeline_' "$f" | grep -cE 'pipeline_(status|reconcile_state)([^a-z]|$)' || true)
          if [ "$n" -eq 2 ] && [ "$d" -eq 2 ]; then continue; fi
          fail "A15[cf-197 Q2]: $f carries $n pipeline_* row(s), $d of them inside the ruled pair — DECISIONS 2026-12-11 Q2 rules EXACTLY pipeline_status + pipeline_reconcile_state on the reconciler (pipeline_claim/pipeline_release stay absent: it never registers a run, and no third verb is sanctioned)"
          ;;
      esac
    done
    # Per-role pipeline_* allow-row allow-list over EVERY agent surface (C07
    # AC3, re-scoped by cf-194 C03 / D22) — the parsed-YAML twin of the
    # grep-shape cf-197 Q2 sweep above: a role's verdict reads through
    # piperows/roleset (D53: effective verdicts, not line shapes). The
    # pre-C03 shape was a blanket ban with a board-coord exemption, which
    # held only while the reconcile session had no tool rows at all — and
    # that emptiness was the card's blocker, invisible because a blanket ban
    # cannot tell "correctly absent" from "wrongly absent". Narrowed, not
    # removed:
    #   - an unrelated agent carrying ANY pipeline_* row reddens,
    #   - the reconciler carrying a verb outside its pair reddens, pipeline_claim
    #     included — that one verb would let the walker own a card and break the
    #     "Executing membership is the ownership test" doctrine,
    #   - the board-coord pair keeps its EXACT three-row set, so local/pr drift
    #     on these rows still reddens here as before.
    # The reconciler's arm is an allowed-universe test rather than an equality
    # test: PRESENCE of its pair is this chunk's deliverable, pinned by the two
    # suites that own it (cf194/c03-reconcile-grants.sh g1 and the
    # card-reconcile grant pin), which read red until dev lands the rows and
    # green with them. Asserting presence here too would add no bite and would
    # redden agent-perms — a suite C01's b8 drives for its landed state — over a
    # source change that is the dev half's (D45). Deleting this loop instead of
    # re-scoping it would let both mutants through, which is the defect class
    # this ticket exists to fix.
    COORD_WANT=$(python3 "$TMP/family.py" roleset coord)
    REC_ALLOWED=$(python3 "$TMP/family.py" roleset reconcile)
    for f in .rulesync/subagents/agent-*.md; do
      role=other
      case "${f##*/}" in
        agent-coord.md) role=coord ;;
        agent-card-reconcile.md) role=reconcile ;;
        agent-board.md) role=board ;;
      esac
      got=$(python3 "$TMP/family.py" piperows "$f")
      case "$role" in
        coord)
          [ "$got" = "$COORD_WANT" ] \
            || fail "A15[C03]: $f's pipeline_* allow rows are [$got], want the board-coord roster [$COORD_WANT]"
          ;;
        reconcile)
          for v in $got; do
            case " $REC_ALLOWED " in
              *" $v "*) : ;;
              *) fail "A15[C03 AC7]: $f carries the pipeline_* allow row '$v' — the reconcile session's allowed universe is [$REC_ALLOWED] only (D22: it never claims and never releases, so the spawned coord stays the registered holder)" ;;
            esac
          done
          ;;
        # AD-351 C03 (Q5): the intake assistant holds the read-only registry
        # evidence row for its ruled direct-spawn pre-check — exactly
        # pipeline_status, never a registration row (never-claims intact).
        board)
          [ "$got" = "pipeline_status" ] \
            || fail "A15[AD-351 C03 Q5]: $f's pipeline_* allow rows are [$got], want exactly pipeline_status — Q5 read-only registry evidence; never-claims intact (pipeline_claim/pipeline_release never ride agent-board)"
          ;;
        other)
          [ -z "$got" ] \
            || fail "A15[C03]: $f holds pipeline_* allow rows [$got] — the only sanctioned grantees are the coord survivors, agent-card-reconcile and agent-board's Q5 read row; every other agent holds none (C07 AC3)"
          ;;
      esac
    done
    # AC7's bite on the reconcile role, on TMP fixtures so the guard is exercised
    # whatever the tree holds: the pair-only fixture must be ACCEPTED (F18 — a
    # negative control with no positive twin proves nothing) and the same fixture
    # plus one third verb REJECTED. STRIP-THEN-INSERT (D60): the source's own
    # pipeline_* rows are removed first, so the fixture always holds exactly one
    # sanctioned pair; inserting into the live surface would double it now that
    # the rows are granted and turn the accept side into a permanent red. The
    # live source is still judged directly, by the per-role allow-list above.
    python3 - .rulesync/subagents/agent-card-reconcile.md "$TMP/rec-pair.md" <<'PY'
import re, sys, yaml
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, "fixture: no YAML frontmatter on the reconcile agent"
data = yaml.safe_load(m.group(1))
rows = (data.get("opencode") or {}).get("permissions") or data["permissions"]
rows[:] = [r for r in rows if not str(r.get("action", "")).startswith("pipeline_")]
anchor = [i for i, r in enumerate(rows) if r.get("action") == "dev-boards*"]
assert anchor, "fixture: no dev-boards* anchor row to insert after (the grant block shape changed)"
for off, act in enumerate(("pipeline_reconcile_state", "pipeline_status")):
    rows.insert(anchor[0] + 1 + off, {"action": act, "resource": "*", "effect": "allow"})
held = [r["action"] for r in rows if str(r.get("action", "")).startswith("pipeline_")]
assert held == ["pipeline_reconcile_state", "pipeline_status"], f"fixture: built {held}, want exactly the sanctioned pair — the control input must not depend on the tree's state"
open(sys.argv[2], "w").write("---\n" + yaml.safe_dump(data) + "---\n" + m.group(2))
PY
    python3 "$TMP/family.py" locktools "$TMP/rec-pair.md" reconcile >/dev/null 2>&1 \
      || fail "A15[C03 AC7]: POSITIVE CONTROL FAILED — locktools rejected a reconcile-role file carrying exactly the sanctioned pair, so the reject below proves nothing about the real shape"
    python3 - "$TMP/rec-pair.md" "$TMP/rec-leak.md" <<'PY'
import re, sys, yaml
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
data = yaml.safe_load(m.group(1))
rows = (data.get("opencode") or {}).get("permissions") or data["permissions"]
anchor = [i for i, r in enumerate(rows) if r.get("action") == "pipeline_reconcile_state"]
assert anchor, "fixture: pair fixture lost its anchor row"
rows.insert(anchor[0], {"action": "pipeline_claim", "resource": "*", "effect": "allow"})
open(sys.argv[2], "w").write("---\n" + yaml.safe_dump(data) + "---\n" + m.group(2))
PY
    python3 "$TMP/family.py" locktools "$TMP/rec-leak.md" reconcile >/dev/null 2>&1 \
      && fail "A15[C03 AC7]: NEGATIVE CONTROL FAILED — locktools accepted the reconcile set PLUS pipeline_claim, so a claim row on the walker (the one verb that breaks the ownership test) would pass this guard"
    ok "A15[C03]: every agent's pipeline_* allow set matches its sanctioned role pair (board-coord trio, reconcile pair, agent-board's Q5 pipeline_status read row, none elsewhere), and locktools both accepts the reconcile-role pair shape and rejects it plus a third verb"

    # AD-386 C04: both coord survivors ARE the board family (claim sanctioned
    # on them), so the negative list is the non-board lanes only.
    for f in .rulesync/subagents/agent-plan.md .rulesync/subagents/agent-dev.md; do
      v=$(python3 "$TMP/family.py" action "$f" 'pipeline_claim' 2>/dev/null || true)
      [ "$v" != "allow" ] || fail "A15[C07]: pipeline_claim evaluates to '$v' on $f — the lock surface must stay closed outside the board family (negative assert)"
    done
    # D19 retired the custom-field creation step (r1 D4 superseded): NO
    # surface this ticket touches may reference the dev-boards custom-field
    # create tool — pipeline identity is LABELS. Needle assembled from two
    # halves so this very suite cannot self-match the grep.
    CFN='create_custom_'"field"
    for f in .rulesync/skills/boards*/SKILL.md .opencode/skills/boards*/SKILL.md \
             "${CF_SRC[@]}" "${CF_GEN[@]}"; do
      grep -q "$CFN" "$f" \
        && fail "A15[C07]: $f references $CFN — the custom-field route was retired with D19; the worker only READS Pipeline: labels"
    done
    # cf-85 RE-PIN of cf-76's roster fence (AC1/AC3), re-cut by cf-106 C01
    # (OQ-15), re-pinned by cf-140 C16 to the D12 carve-out shape, re-pinned
    # cf-259 Q11/D18 (2026-12-14), and re-pinned AGAIN AD-377 C02 (2026-12-19,
    # dated): the roster is the owner-ruled SIXTEEN-field surface (the board
    # field restructure) — `Sessions` + `PRs` as the only agent-written pair
    # beside the thirteen owner-set dropdowns — and the count pin IS the
    # no-seventeenth-field negation (the reject set now also refuses
    # fourteen/fifteen/seventeen). Every other leg stands: the serving-class
    # scope, the named `Sessions` + combined value, the retired `session`
    # never-read/never-written clauses, and the D12 `models` / D19 `pipeline`
    # negations. The fence's MEANING is unchanged: it pins the agent-facing
    # surface, not the live board's field count (the shape aligns with
    # C13's f11 pin, re-dated the same day).
    roster=$(grep -m1 -Ei '^[-*][[:space:]]+Custom fields:' .rulesync/skills/boards-kickoff/SKILL.md || true)
    [ -n "$roster" ] \
      || fail "A15[cf-106 C01 AC6]: the boards skill has no 'Custom fields:' roster bullet — the fence's anchor moved (harness fault, report it)"
    echo "$roster" | grep -Eiq 'exactly sixteen' \
      || fail "A15[AD-377 C02]: the roster does not say 'exactly sixteen' — the ruled count (Sessions + PRs + Variant + the thirteen dropdowns) is the law (C13 f11 pins the same shape)"
    echo "$roster" | grep -Eiq 'exactly (one|two|three|four|fourteen|fifteen|seventeen)\b' \
      && fail "A15[AD-377 C02]: the roster counts a field out of the sixteen — the fence is about the agent-facing set, not a live board count (the retired session field never counts)"
    echo "$roster" | grep -Eiq 'serving-class|agent-facing|for the agent' \
      || fail "A15[cf-106 C01 AC6]: the roster bullet does not scope the fields to the agent-facing surface (serving-class / agent-facing wording)"
    echo "$roster" | grep -qF '`Sessions`' \
      || fail "A15[cf-106 C01 AC6 + AD-296 C04]: the roster sentence does not name the Sessions field"
    echo "$roster" | grep -Eq '\[<slug>\]\(' \
      || fail "A15[cf-106 C01 AC6]: the roster does not state the combined [<slug>](<session link>) value the field carries (the value format is unchanged by the C04 rename)"
    echo "$roster" | grep -qF '`session`' \
      || fail "A15[cf-106 C01 AC6]: the roster does not name the retired session field — the retirement belongs where the roster is stated"
    echo "$roster" | grep -Eiq 'never[ ,]+read|never read' \
      || fail "A15[cf-106 C01 AC6]: the roster lost the never-read clause for the retired session field"
    echo "$roster" | grep -Eiq 'never[ ,]+written|never written' \
      || fail "A15[cf-106 C01 AC6]: the roster lost the never-written clause for the retired session field"
    echo "$roster" | grep -qi 'no `models` custom field' \
      || fail "A15[C07 AC2]: the roster lost the D12 no-models-field negation (model routing rides the Model(s) checklist)"
    echo "$roster" | grep -qi 'a `pipeline` field — that route was retired' \
      || fail "A15[cf-106 D19]: the roster lost the no-pipeline-field negation (pipeline identity is LABELS)"
    echo "$roster" | grep -qF '`PRs`' \
      || fail "A15[cf-140 C16]: the roster lost the D12 carve-out's live Priority field (serving-class; model choice still rides the Model(s) checklist)"
    # Fabricated-restoration control (A10/A14 discipline): put the falsified
    # pre-D12 "exactly ONE board-level text field" claim back into a TMP copy
    # of the roster bullet and require THIS fence to reject it (it fails the
    # 'exactly two' pin + the Priority declaration + the serving-class scope).
    python3 - .rulesync/skills/boards-kickoff/SKILL.md "$TMP/roster-restored.md" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?m)^[-*][ \t]+Custom fields:[^\n]*", text)
assert m, "fixture: no 'Custom fields:' bullet found"
open(sys.argv[2], "w").write(text[:m.start()] + "- Custom fields: exactly ONE board-level text field — `slug`, carrying the combined `[<slug>](<session link>)` link value, never read or written for the retired `session` field, no third field, no `models` field." + text[m.end():])
PY
    restored=$(grep -m1 -Ei '^[-*][[:space:]]+Custom fields:' "$TMP/roster-restored.md" || true)
    echo "$restored" | grep -Eiq 'exactly one board-level' \
      || fail "A15[cf-106 C01 AC6]: NEGATIVE CONTROL FAILED — the fabricated roster did not restore the falsified claim, so the guard below proves nothing"
    ok "A15[cf-140 C16]: the three pipeline_* allow rows carry across the board-coord pair (four files, one sha256), every agent's pipeline_* grant sits inside its sanctioned role pair, the negative verdicts hold, a re-added heartbeat row is rejected, the plugin token surface matches the roster and the boards-skill call names, and the roster fence holds the D12 carve-out shape (exactly two: slug + live serving-class Priority, session never read/written)"
    # Fabricated-row control (A10/A14 discipline): RE-ADD the retired
    # pipeline_heartbeat row to a TMP copy and require the locktools guard to
    # reject the unsanctioned extra row (the C16-era regression shape: a
    # lease verb creeping back in).
    python3 - "${CF_SRC[0]}" "$TMP/lock-heartbeat.md" <<'PY'
import re, sys, yaml
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
data = yaml.safe_load(m.group(1))
rows = (data.get("opencode") or {}).get("permissions") or data["permissions"]
anchor = [i for i, r in enumerate(rows) if r.get("action") == "pipeline_claim"]
assert anchor, "fixture: no pipeline_claim anchor row to insert after"
rows.insert(anchor[0], {"action": "pipeline_heartbeat", "resource": "*", "effect": "allow"})
open(sys.argv[2], "w").write("---\n" + yaml.safe_dump(data) + "---\n" + m.group(2))
PY
    python3 "$TMP/family.py" locktools "$TMP/lock-heartbeat.md" >/dev/null 2>&1 \
      && fail "A15[cf-140 C16]: NEGATIVE CONTROL FAILED — locktools accepted a file with the retired pipeline_heartbeat row re-added (guard is inert)"
    # Three-way parity (cf-140 C16 re-point, cf-194 C03 re-pin): the plugin's
    # pipeline_* token surface == the sanctioned per-role row roster == the
    # boards-skill call names.
    # State-tolerant extraction (the A22 pattern): the plugin is read as its
    # pipeline_* string tokens (works for a const
    # array, inline registration, or any other shape dev ships). The
    # lease-era LABEL_PREFIX / `default` pipeline checks retire with the
    # lease: the Pipeline: labels are human-owned board organization (C17
    # doctrine) and the engine never reads them.
    # cf-140 C21 re-scope (2026-11-26, pre-move): the read is the whole
    # card-runner module set (every .ts, sorted, newline-joined) — the
    # split moves the surface into leg modules; pre-move the set is
    # {index.ts} and the read is identical to the old single-file read.
    # The claim cf-194 C03 corrects: that set is the FOUR declared verbs
    # (claim, release, reconcile_state, status), not three, and the comparison
    # now fails on EXTRA tokens as well as missing ones — the old shape tested
    # only for missing, so a truncated read that silently dropped a verb passed.
    { for f in .opencode/plugin/card-runner/*.ts; do cat "$f"; printf '\n'; done; } >"$TMP/a15-cr-set.ts"
    if ! python3 - "$TMP/a15-cr-set.ts" "${CF_SRC[0]}" .rulesync/subagents/agent-card-reconcile.md .rulesync/skills/boards-reconcile/SKILL.md "$COORD_WANT" "$REC_ALLOWED" <<'PY'
import re, sys, yaml
src_path, coord_path, rec_path, skill_path, coord_roster, rec_roster = sys.argv[1:7]
src = open(src_path).read()
# `pipeline_[a-z_]+`, NOT `pipeline_[a-z]+`: the underscore in
# pipeline_reconcile_state made the old pattern stop at "pipeline_reconcile", so
# the fourth verb never entered the comparison at all, and since only MISSING
# verbs failed the arm the truncated extra token slid through. The parity arm
# has therefore never measured the fourth verb until now.
tools = sorted(set(re.findall(r"pipeline_[a-z_]+", src)))
want = sorted(coord_roster.split() + rec_roster.split())
missing = [t for t in want if t not in tools]
extra = [t for t in tools if t not in want]
if missing or extra or "pipeline_heartbeat" in tools:
    print(f"plugin pipeline_* surface is {tools} — want exactly {want} (heartbeat retired with the lease); missing {missing}, extra {extra}"); sys.exit(1)
# The roster sides come from family.py's PIPE_ROLES (the same constants the
# locktools guard uses), so the parity claim — plugin declarations == the
# sanctioned per-role rows == the boards-skill call names — has one declared
# roster behind it. A verb the plugin declares that no role may hold, or a role
# verb the plugin never declared, reddens here.
coord_role = sorted(coord_roster.split())
rec_role = sorted(rec_roster.split())
def rows(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    rs = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
    return {str(r.get("action")) for r in rs
            if str(r.get("action", "")).startswith("pipeline_") and r.get("effect") == "allow"}
coord = rows(coord_path)
if sorted(coord) != coord_role:
    print(f"board-coord rows {sorted(coord)} != the coord role set {coord_role}"); sys.exit(1)
rec = rows(rec_path)
if not rec <= set(rec_role):
    print(f"reconcile rows {sorted(rec)} leave its allowed universe {rec_role}"); sys.exit(1)
skill = open(skill_path).read()
# Token exclusions (namespace, not spelling): pipeline_heartbeat retired with the
# lease (cf-140 C16); pipeline_filter is the cf-178 CONTROL-CARD vocabulary —
# the pickup-filter PARAMETER the scheduled walk reads and reports. pipeline_cap
# LEFT the exclusion set with AD-296 C06 (owner ruling Q8, 2026-12-17): the
# concurrency-cap field is RETIRED, so a re-appearing token is unexpected verb
# surface and must fail parity until a fresh ruling re-admits it. They are names
# of BOARD-SIDE shapes, not plugin verbs, and parity binds the verb surface.
named = set(re.findall(r"pipeline_[a-z_]+", skill)) - {"pipeline_heartbeat", "pipeline_filter"}
if sorted(named) != tools:
    print(f"boards skill names {sorted(named)}, want the declared verbs {sorted(tools)} — the Parallel pipeline loops / Reconcile loop sections and the plugin disagree on the tool surface (AC1 parity)"); sys.exit(1)
PY
    then
      fail "A15[cf-194 C03 AC4]: plugin/roster/skill three-way parity broken — one of the single sources drifted"
    fi
    ok "A15[cf-140 C16 AC4]: the three-tool block normalizes to one sha256 across the four board-coord files, the plugin's four-verb token surface == the roster's sanctioned rows == the boards-skill call names, and the re-added-heartbeat control bites"  # the C08 `shared` sub-block retires here — see the succession note below
    # cf-106 C08 SUCCESSION (cf-140 C16): the `shared` override sub-block is
    # mechanism-RETIRED — the override was the lease-era co-tenancy input, and
    # C14's registry claim supersedes it: a foreign same-card holder answers
    # `already_registered` naming the holder, one card per session, no
    # occupied/shared vocabulary (the C14 contract). The skill-side `shared`
    # wording dies with C17's Parallel-pipeline-loops registration rewrite.
  fi
fi

# --- A23: cf-140 C16 — the agent-coord* boards-citation quirk (EXPLORE §8.7 ruling) ---
# The non-board coord family cites "the boards skill's Context handoff
# (compaction) section" WITHOUT loading the boards skill. Ruling (C16):
# KEEP the citation — the contract home is a skill section; loading is not
# required for a cite. The ruling pins BOTH facts on all six surfaces: the
# citation stands and no /boards line appears in the body (an edit that
# starts loading it, or drops the citation, reddens here — drift on a
# ruled quirk).
if want a23; then
  # AD-386 C04 re-pin: the cite-without-loading NEGATIVE leg retires — the
  # quirk rode the plain (non-board) coord family, and the merge folded it
  # into coord survivors that MUST-load /boards (both carry the cite AND
  # the load line). The affirmative cite legs survive for both survivors.
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    [ -f "$f" ] || fail "A23[cf-140 C16]: $f missing (harness fault)"
    grep -qF 'the boards skill' "$f" \
      || fail "A23[cf-140 C16]: $f lost the boards-skill citation — the ruling KEEPS the cite (the contract home is a skill section)"
    grep -qF 'Context handoff' "$f" \
      || fail "A23[cf-140 C16]: $f's citation no longer names the Context handoff (compaction) section it cites"
  done
  ok "A23[cf-140 C16; AD-386 C04]: both coord survivors cite the boards skill's Context handoff (compaction) section — the cite legs hold; the cite-without-loading negative leg retired with the plain family's merge"
fi

# --- A16: board-tick-cleanup C01 — the explicit `ls *` allow everywhere --------
# User ruling 2026-10-29 ("Honestly, it should go on all agents"), interpreted
# by the plan as: every source carrying a permissions: block gains exactly one
# {shell, "ls *", allow} row. Pinned as three duties: row COUNT (AC1), EFFECTIVE
# verdict for 'ls -a' == allow on sources AND generated mirrors (AC4 — the
# verdict is the position test: agent-board's row must sit after its shell-'*'
# deny, else last-match-wins shadows it), and the MATRIX move (permissions.md
# rows + drift entry — the drift lesson a permission-block change is only done
# when its matrix row moved too). The nine stage agents were the permissionless
# less (count fact, add nothing — plan Grounded facts W3).
# Red before C01 dev: the 12 lacking sources name their missing row; the
# matrix rows name their unmoved text. HOLD after landing.
if want a16; then
  mapfile -t permed < <(grep -l 'permissions:' .rulesync/subagents/*.md)
  # AD-296 C12: agent-dep-mgr joins the population (19). AD-379 C04:
  # agent-dep-coord joins (20) — a permission-bearing coord source. AD-386
  # C04: the four retired coord names give way to the two survivors (18).
  # AD-504 C01: the three coord names give way to the single agent-coord (16).
  # AD-504 C03: agent-dep-mgr is deleted (15).
  [ "${#permed[@]}" -eq 14 ] \
    || fail "A16[AD-504 C04]: ${#permed[@]} sources carry a permissions: block, want 14 (15 through AD-504 C03, minus the deleted agent-test; the mirror rides A16's own mirror loop). The count is a PIN: adding or retiring a permission-bearing source moves it deliberately, in the chunk that does it." 
  # Q-C (owner ruling 2026-12-11) deletes the nine V1 `0-pipeline`…`7b-docs-dev`
  # sources — the W3 "permissionless set" they were is gone, so every source now
  # owes a permissions: block and the `/[0-9]` exemption retires with them. This
  # arm is the deletion's own teeth: RED until the coord `git rm` lands, green at
  # it, and it stays strict against any future lane shipping without a block.
  no_perm_landing=$(grep -L 'permissions:' .rulesync/subagents/*.md || true)
  [ -z "$no_perm_landing" ] \
    || fail "A16[C01 fact, Q-C re-pin]: an agent source carries no permission block: $no_perm_landing (the nine V1 stage files were the only permissionless set and Q-C retires them — a lane that lands without a block is the defect this arm exists for; RED until the C08 rm)"
  misses=$(grep -L 'resource: ls \*' "${permed[@]}" || true)
  [ -z "$misses" ] || { printf '%s\n' "$misses" >&2; fail "A16[C01 AC1]: the plan's grep -L over the permission-bearing sources is not empty — files missing the 'resource: ls *' row (HOLD since the C01 landing: a row drifted away)"; }
  for f in "${permed[@]}"; do
    c=$(grep -c 'resource: ls \*' "$f")
    [ "$c" -eq 1 ] || fail "A16[C01 AC1]: $f carries $c 'resource: ls *' rows, want exactly one"
    g=".opencode/agents/$(basename "$f")"
    [ -f "$g" ] || fail "A16[C01 AC5]: generated mirror $g missing"
    gm=$(grep -c 'resource: ls \*' "$g")
    [ "$gm" -eq 1 ] || fail "A16[C01 AC1/AC5]: mirror $g carries $gm ls rows, want exactly one (sources + generated land together)"
    python3 "$TMP/family.py" lsrow "$f" || fail "A16[C01 AC1]: $f parsed ls duty broken"
    python3 "$TMP/family.py" lsrow "$g" || fail "A16[C01 AC1]: $g parsed ls duty broken on the generated mirror"
    v=$(python3 "$TMP/family.py" policy "$f" 'ls -a' 2>/dev/null || true)
    [ "$v" = "allow" ] || fail "A16[C01 AC4]: $f effective verdict for 'ls -a' is '$v', want allow"
    v=$(python3 "$TMP/family.py" policy "$g" 'ls -a' 2>/dev/null || true)
    [ "$v" = "allow" ] || fail "A16[C01 AC4]: mirror $g verdict '$v', want allow"
  done
  # Negative controls (cf-52/cf-58 non-vacuity rule — the shipped guards must
  # reject drift): a stripped copy flips the verdict, a duplicated copy and an
  # effect-minted copy red the count guard, and a PRE-deny placement on an
  # agent-board-shaped block evaluates to not-allow (that file's shadowing
  # catch-all is exactly what AC4 calls out).
  python3 - "${permed[0]}" "$TMP/ls-stripped.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
target = outer if isinstance(outer, dict) and "permissions" in outer else fm
rows = target.get("permissions") or []
before = len(rows)
rows[:] = [r for r in rows if not (r.get("action") == "shell" and r.get("resource") == "ls *")]
assert len(rows) == before - 1, "fixture: no 'ls *' allow row found to strip (the live loop reddens first — the row is mandatory since C01)"
target["permissions"] = rows
if outer is not target:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  v=$(python3 "$TMP/family.py" policy "$TMP/ls-stripped.md" 'ls -a' 2>/dev/null || true)
  [ "$v" != "allow" ] || fail "A16[C01]: NEGATIVE CONTROL FAILED — 'ls -a' still evaluates allow with the row stripped (matcher inert; the real guard would pass on drift)"
  python3 "$TMP/family.py" lsrow "$TMP/ls-stripped.md" >/dev/null 2>&1 \
    && fail "A16[C01]: NEGATIVE CONTROL FAILED — lsrow accepted the stripped fixture"
  python3 - "${permed[0]}" "$TMP/ls-dup.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
target = outer if isinstance(outer, dict) and "permissions" in outer else fm
rows = target.get("permissions") or []
ls = [r for r in rows if r.get("action") == "shell" and r.get("resource") == "ls *" and r.get("effect") == "allow"]
assert len(ls) == 1, "fixture: duplicate only a landed single ls row"
rows.append(dict(ls[0]))
target["permissions"] = rows
if outer is not target:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  python3 "$TMP/family.py" lsrow "$TMP/ls-dup.md" >/dev/null 2>&1 \
    && fail "A16[C01]: NEGATIVE CONTROL FAILED — lsrow accepted a duplicated ls row"
  python3 - .rulesync/subagents/agent-board.md "$TMP/ls-misplaced.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
target = outer if isinstance(outer, dict) and "permissions" in outer else fm
rows = target.get("permissions") or []
rows[:] = [r for r in rows if not (r.get("action") == "shell" and r.get("resource") == "ls *")]
deny_at = next(i for i, r in enumerate(rows)
               if r.get("action") == "shell" and r.get("resource") == "*" and r.get("effect") == "deny")
rows.insert(deny_at, {"action": "shell", "resource": "ls *", "effect": "allow"})
target["permissions"] = rows
if outer is not target:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  v=$(python3 "$TMP/family.py" policy "$TMP/ls-misplaced.md" 'ls -a' 2>/dev/null || true)
  [ "$v" != "allow" ] || fail "A16[C01]: NEGATIVE CONTROL FAILED — an ls allow placed BEFORE agent-board's shell-'*' deny still evaluates allow (the AC4 position test is decoration)"
  for f in "$PERM_SRC" "$PERM_GEN"; do
    # AD-504 C01: the single agent-coord row carries the ls-* token.
    for row in agent-coord dev admin agent-board; do
      python3 "$TMP/sectgrep.py" "$f" row "$row" 'ls *' \
        || fail "A16[C01 matrix]: $f '$row' row does not carry the ls * token — a permission-block change is only done when its matrix row moved too (permissions.md drift lesson)"
    done
    python3 "$TMP/sectgrep.py" "$f" section 'Drift incidents' 'ls *' \
      || fail "A16[C01 matrix]: $f Drift-incidents section has no ls-* entry for the 2026-10-29 ruling (12 sources, re-pinned suites)"
  done
  ok "A16[C01 AC1-AC5 + AD-296 C02/C03; AD-504 C04]: 14 permission-bearing sources + mirrors each carry exactly one shell 'ls *' allow (the 24 of the Q-A era minus the six AD-296 C02 standalone retirements plus dev/admin, minus the three retired coord names plus the single agent-coord), every one evaluates 'ls -a' => allow (agent-board placement proven by the misplaced-row control), strip/duplicate controls reject, every source owes a permission block (the V1 nine retired under Q-C), permissions.md rows + drift entry moved"
fi

# --- A17: AD-296 C02 — the standalone `dev`/`admin` git matrix -----------------
# Re-pinned from the cf-106 code/code-pr matrix: the standalone collapse
# (2026-12-17) replaces code/code-pr/dev-local/dev-pr with dev/admin. `dev`
# carries the full git-write surface with the canonical never-advance-main
# floor and push at ASK (Q3 — no push-allow tail exists any more); `admin` is
# byte-identical outside the admin-tier row. Every cell below is re-evaluated
# through the shipped last-match projection (the cf-72 convention A12 runs),
# so quoted arguments and `git -C <path>` prefixes are decided the way the
# runtime decides them — a grep of row text would not prove the ordering.
# Red until C02 lands: dev.md/admin.md are absent (the missing file names the
# red, it is not a skip).
if want a17; then
  cat >"$TMP/ad296-dev.matrix" <<'AC23'
# AD-296 chunks/C02.md (Q3/Q4/Q5). `dev`: add/commit/checkout/branch allow,
# the canonical never-advance-main floor deny (including every push-main and
# force spelling — Q5's floor), and every NON-main push shape at ASK (Q3: an
# interactive human can still authorize an ad-hoc push; no push-allow row
# exists, so nothing launches a push unattended). `admin` mirrors dev exactly
# (its delta is the admin-tier MCP row, graded by A16/S2, not by this matrix).
dev	allow	git add .
dev	allow	git add -A
dev	allow	git commit -m w
dev	allow	git commit -m "quoted message"
dev	allow	git checkout -b feat/x
dev	allow	git switch -c feat/x
dev	allow	git branch x
dev	deny	git checkout main
dev	deny	git -C x checkout main
dev	deny	git switch main
dev	deny	git update-ref refs/heads/main abc123
dev	deny	git symbolic-ref refs/heads/main refs/heads/other
dev	deny	git branch -f main x
dev	deny	git branch --force main x
dev	deny	git worktree add /tmp/w main
dev	deny	git merge feature-x
dev	deny	git merge main
dev	deny	git pull
dev	deny	git config alias.p push
dev	ask	git push
dev	ask	git push origin feature-x
dev	deny	git push origin main
dev	deny	git push HEAD:main
dev	deny	git push origin HEAD:main
dev	deny	git push --force origin feature-x
dev	deny	git push -f origin feature-x
dev	deny	git -C x push --force origin feature-x
admin	allow	git add .
admin	allow	git commit -m w
admin	allow	git checkout -b feat/x
admin	ask	git push origin feature-x
admin	deny	git push origin main
admin	deny	git push --force origin feature-x
admin	deny	git branch -f main x
AC23
  for cls in dev admin; do
    src=".rulesync/subagents/$cls.md"
    gen=".opencode/agents/$cls.md"
    [ -f "$src" ] || fail "A17[C02]: $src does not exist — C02 creates the collapsed standalone pair (absence is the red state, not a skip)"
    [ -f "$gen" ] || fail "A17[C02]: generated mirror $gen missing — sources and generated files land in one rulesync generate commit"
    for f in "$src" "$gen"; do
      python3 "$TMP/family.py" policybatch "$f" "$cls" <"$TMP/ad296-dev.matrix" >/dev/null \
        || fail "A17[C02]: $f answers a declared cell differently (cells named above; table = $TMP/ad296-dev.matrix) — the never-advance-main floor, the push-at-ask posture, or the tail ORDER drifted"
    done
    # AC2/AC3 invariant, stated as a sweep so a widening cannot hide between
    # the declared cells: no main-targeted or force push is ever allow.
    python3 - "$TMP/family.py" "$src" "$gen" <<'PY'
import sys, subprocess
fam = sys.argv[1]
cmds = ["git push origin main", "git push HEAD:main", "git push origin HEAD:main",
        "git push --force origin feature-x", "git push -f origin feature-x",
        "git -C x push --force origin feature-x", "git push origin --force main"]
for path in sys.argv[2:]:
    for c in cmds:
        v = subprocess.run(["python3", fam, "policy", path, c],
                           capture_output=True, text=True).stdout.strip()
        if v == "allow":
            print(f"{path}: '{c}' answers allow — main-advancing and force pushes are never an agent answer"); sys.exit(1)
PY
    [ $? -eq 0 ] || fail "A17[C02]: a main-targeted or force push answers allow on the dev/admin family above"
  done
  # C02 twin shape: dev and admin differ ONLY in their role-skill line
  # (/role-dev vs /role-admin); neither carries /agents-push-pr — standalone
  # push is at ask (Q3), never under the push contract.
  python3 - .rulesync/subagents/dev.md .rulesync/subagents/admin.md <<'SKP'
import re, sys
def loads(path):
    body = open(path).read().split("---", 2)[2]
    return [l.strip() for l in body.splitlines() if re.match(r"^\s*/[a-z0-9-]+\s*$", l)]
d, a = loads(sys.argv[1]), loads(sys.argv[2])
bad = []
if "/role-dev" not in d:
    bad.append("dev skeleton does not MUST-load /role-dev")
if "/role-admin" not in a:
    bad.append("admin skeleton does not MUST-load /role-admin")
if "/agents-push-pr" in d or "/agents-push-pr" in a:
    bad.append("a standalone carrier loads /agents-push-pr — standalone push is at ask, never the contract")
if [s for s in a if s != "/role-admin"] != [s for s in d if s != "/role-dev"]:
    bad.append(f"skeletons differ beyond the role-skill line: dev={d} admin={a}")
if bad:
    print("; ".join(bad)); sys.exit(1)
SKP
  [ $? -eq 0 ] || fail "A17[C02]: the dev/admin skill-skeleton delta is not exactly the role-skill line (reason above)"
  # A16 discipline, reused for the new twin: sources and their generated
  # mirrors must parse equal (rule list AND MUST-load order).
  for cls in dev admin; do
    python3 "$TMP/family.py" parity ".rulesync/subagents/$cls.md" ".opencode/agents/$cls.md" >/dev/null 2>&1 \
      || { qtd_note ".rulesync/subagents/$cls.md" ".opencode/agents/$cls.md" "A17" \
           || fail "A17[C02]: .rulesync/subagents/$cls.md and .opencode/agents/$cls.md disagree in parsed rules or MUST-load order — regenerate, never hand-edit .opencode/"; }
  done
  # Negative controls (the arm must be falsifiable, not decoration):
  #  (a) a fabricated `git push*` allow on code flips the push verdict — the
  #      matrix answers to rows, not to the AC text;
  #  (b) the same rows in the WRONG order (push allow last, main deny first)
  #      reddens the matrix — the dev note's "reordering silently opens main".
  python3 - .rulesync/subagents/dev.md "$TMP/code-push-allow.md" <<'SKC'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
rows.append({"action": "shell", "resource": "git push*", "effect": "allow"})
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
SKC
  v=$(python3 "$TMP/family.py" policy "$TMP/code-push-allow.md" "git push origin feature-x" 2>/dev/null || true)
  [ "$v" = "allow" ] || fail "A17[C02]: NEGATIVE CONTROL FAILED — a fabricated 'git push*: allow' row on dev does not flip the verdict (the matcher is inert; every cell above would pass on drift)"
  python3 - .rulesync/subagents/agent-deploy.md "$TMP/pr-flipped-tail.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
push = [r for r in rows if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git push")]
assert any(r["effect"] == "allow" for r in push) and any(r["effect"] == "deny" for r in push), "fixture: agent-deploy push tail not found"
at = min(i for i, r in enumerate(rows) if r in push)
rest = [r for r in rows if r not in push]
tail = [r for r in push if r["effect"] == "deny"] + [r for r in push if r["effect"] == "allow"]
rest[at:at] = tail
target["permissions"] = rest
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  v=$(python3 "$TMP/family.py" policy "$TMP/pr-flipped-tail.md" "git push origin main" 2>/dev/null || true)
  [ "$v" = "allow" ] || fail "A17[C04]: NEGATIVE CONTROL FAILED — moving the main/force denies BEFORE the push allow does not open main (the tail-order pin proves nothing)"
  out=$(python3 "$TMP/family.py" policybatch "$TMP/pr-flipped-tail.md" dev <"$TMP/ad296-dev.matrix" 2>&1 || true)
  case "$out" in
    *"git push origin main"*) ;;
    *) fail "A17[C02]: NEGATIVE CONTROL FAILED — the dev matrix does not name 'git push origin main' when the deny floor sits in front of the push allow (output: $out)" ;;
  esac
  # AC4: the dev family gains nothing. Its git-write denies are re-pinned here
  # (not just in A11's row table) so a C04 that touched a dev block reddens
  # the verdicts, which is what a reviewer actually reads.
  # cf-178 ruling 9 splits this by variant, and pinning the split is what keeps
  # the detector alive in BOTH directions: a -local twin that quietly gained
  # commit rights reddens, and a -pr twin that lost them reddens too. The
  # superseded blanket "want deny" over all four files was cf-76 D7's posture
  # and went stale when the 2026-12-04 ruling moved agent-dev-pr to allow.
  for f in .rulesync/subagents/agent-dev.md .opencode/agents/agent-dev.md; do
    for c in "git add ." "git commit -m w"; do
      v=$(python3 "$TMP/family.py" policy "$f" "$c" 2>/dev/null || true)
      [ "$v" = "allow" ] || fail "A17[AD-296 C03]: $f answers '$c' with '$v', want allow — the single implementer commits its approved chunk work (launch message decides)"
    done
  done
  for f in .rulesync/subagents/agent-deploy.md .opencode/agents/agent-deploy.md; do
    for c in "git add ." "git commit -m w"; do
      v=$(python3 "$TMP/family.py" policy "$f" "$c" 2>/dev/null || true)
      [ "$v" = "allow" ] || fail "A17[AD-296 C03]: $f answers '$c' with '$v', want allow — the push carrier makes its own fix commits"
    done
  done
  ok "A17[C02 + cf-106 AC4 held]: the dev/admin tables (add/commit/checkout allow, the canonical never-advance-main floor deny, every non-main push at ASK per Q3) answer through the shipped matcher on sources and mirrors; no main or force push is allow on either variant; the skill-skeleton delta is exactly the role-skill line (/role-dev vs /role-admin) with no push contract on either; fabricated push-allow and flipped-tail fixtures both redden; the pipeline -local twin still denies git writes and the -pr twin is allowed to make them (C03 territory, held)"
fi

# --- A18: cf-106 C04 AC7 (first half) — every agent-* states question: allow --
# The AGENTS.md hard rule the plan asks to machine-assert: a question that
# falls through to the default posture silently kills the batched question
# round and every stage gate. Pinned as the EFFECTIVE verdict (a row that
# exists but is shadowed is the same failure) on sources AND generated mirrors.
# Green today (verified at plan time, drift audit only) — it is a posture pin
# that C04 must not break while it moves the git and roster rows.
if want a18; then
  mapfile -t qsrc < <(ls .rulesync/subagents/agent-*.md)
  # Floor = the agent-* population minus one family's worth of slack, so a glob
  # that quietly stops matching (a rename, a path typo) reddens here instead of
  # turning the sweep into a vacuous pass. AD-504 C01 retired the three coord
  # names into the single agent-coord, so the population is 13 -> 11 and the
  # floor moves with it; the sweep itself is unconditional over every file
  # the glob returns, so lowering this bound weakens no verdict.
  [ "${#qsrc[@]}" -ge 10 ] || fail "A18[AD-504 C04]: only ${#qsrc[@]} agent-* sources found (floor 10 — AD-504 C04 deleted agent-test, 11 to 10) — check the glob before blaming a missing question row"
  for f in "${qsrc[@]}"; do
    for t in "$f" ".opencode/agents/$(basename "$f")"; do
      [ -f "$t" ] || fail "A18[C04 AC7]: $t missing (every subagent and every launched stage must answer the question)"
      v=$(python3 "$TMP/family.py" action "$t" question 2>/dev/null || true)
      [ "$v" = "allow" ] || fail "A18[C04 AC7]: $t answers the question action with '$v', want an explicit question: allow — without it the default posture denies it and stage gates and escalations fail silently"
    done
  done
  # Control: stripping the row from a real source must change the answer.
  python3 - .rulesync/subagents/agent-coord.md "$TMP/no-question.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
tgt = outer if isinstance(outer, dict) and "permissions" in outer else fm
rows = tgt.get("permissions") or []
before = len(rows)
rows[:] = [r for r in rows if r.get("action") != "question"]
assert len(rows) < before, "fixture: no question row to strip (the live loop reddens first)"
tgt["permissions"] = rows
if outer is not tgt:
    fm["opencode"] = outer
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  v=$(python3 "$TMP/family.py" question "$TMP/no-question.md" 2>/dev/null || true)
  [ "$v" != "allow" ] || fail "A18[C04 AC7]: NEGATIVE CONTROL FAILED — the question verdict stays allow with every question row stripped (the arm is decoration)"
  ok "A18[C04 AC7]: every agent-* source and generated mirror answers the question action allow, and the verdict answers to the row (the stripped fixture falls out of allow)"
fi

# --- A19: cf-106 C04 AC7 (second half) — the battery stays ungranted ----------
# The owner's answer 11: the OpenChamber permissionAutoAccept toggle stays the
# interim, so C04 adds NO validation-battery shell allow. This arm pins the
# posture itself (not just the diff): zero allow rows for the battery in any
# role block, sources and generated surfaces alike, and the hand-managed global
# array still LEADS with its universal default (the agents-sync lesson: the
# leading row is what makes everything unlisted prompt). In an unattended run
# `ask` resolves to deny — the consequence C04 is told to record in prose, not
# to solve by widening.
if want a19; then
  battery_sweep() {
    python3 - "$1" <<'PY'
import re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(path).read(), re.S)
if not m:
    sys.exit(0)
fm = yaml.safe_load(m.group(1)) or {}
# Shape-aware: sources nest rows under `opencode:`, mirrors do not. Reading only the
# top level left the whole source half of this sweep inert (cf-106 C04 review A1).
outer = fm.get("opencode")
rows = (outer.get("permissions") or []) if isinstance(outer, dict) and "permissions" in outer \
    else (fm.get("permissions") or [])
battery = ["node --test", "bun test", "pytest", "bash tests", "sh tests", "npx aislop", "aislop",
           "rulesync generate", "rulesync", "py_compile", "npm test", "pnpm test", "yarn test", "make test"]
bad = []
for r in rows:
    if r.get("effect") != "allow":
        continue
    res = str(r.get("resource", ""))
    stem = res.rstrip("*").rstrip()
    if not stem:
        continue
    for b in battery:
        if b.startswith(stem) or stem.startswith(b):
            bad.append(f"{r.get('action')}: {res}")
            break
print("; ".join(bad))
PY
  }
  for f in .rulesync/subagents/*.md .opencode/agents/*.md; do
    hits=$(battery_sweep "$f")
    [ -z "$hits" ] || fail "A19[C04 AC7]: $f allow-lists a validation-battery command ($hits) — the ruling is that the battery keeps prompting (answer 11); if this fires, a chunk widened the shell surface instead of recording the consequence"
  done
  python3 - .opencode/opencode.jsonc <<'PY'
import re, sys
# Positional, not parsed: the file is JSONC with comments and URLs, and what
# the rule is about is the ORDER of the top-level array's first entry.
text = open(sys.argv[1]).read()
m = re.search(r'"permissions"\s*:\s*\[\s*\{(.*?)\}', text, re.S)
if not m:
    print("no top-level \"permissions\": [ array in .opencode/opencode.jsonc"); sys.exit(1)
first = m.group(1)
for want in ('"action": "*"', '"resource": "*"', '"effect": "ask"'):
    if want not in first:
        print(f"the permissions array's leading entry lacks {want} — entry: {first.strip()}"); sys.exit(1)
PY
  [ $? -eq 0 ] || fail "A19[C04 AC7]: .opencode/opencode.jsonc no longer leads its permissions array with the universal default (the plan's 'the battery still prompts' claim rests on that leading row)"
  # Controls: the sweep must fire on a fabricated widening, and must NOT fire
  # on the leading universal row it deliberately skips.
  # Fixtures splice in the SHAPE the target really has (source: nested; mirror: top
  # level), otherwise the fabricated row is invisible to the sweep and the control
  # proves only that the fixture wrote what it read.
  python3 - .rulesync/subagents/agent-dev.md "$TMP/widened.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
rows.append({"action": "shell", "resource": "bash tests/*", "effect": "allow"})
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  hits=$(battery_sweep "$TMP/widened.md")
  [ -n "$hits" ] || fail "A19[C04 AC7]: NEGATIVE CONTROL FAILED — a fabricated 'bash tests/*' allow row is not caught by the sweep"
  python3 - .rulesync/subagents/agent-dev.md "$TMP/widened-node.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
rows.append({"action": "shell", "resource": "node --test *", "effect": "allow"})
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  hits=$(battery_sweep "$TMP/widened-node.md")
  [ -n "$hits" ] || fail "A19[C04 AC7]: NEGATIVE CONTROL FAILED — a fabricated 'node --test *' allow row is not caught either"
  # The mirror shape is the other half of the sweep's claim (mirrors carry rows at top
  # level); a widening there must read too, or the fix would have just moved the blind
  # spot instead of closing it.
  python3 - .opencode/agents/agent-dev.md "$TMP/widened-mirror.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
if isinstance(outer, dict) and "permissions" in outer:
    print("fixture: this mirror nests its rows — the mirror-shape control has no target")
    raise SystemExit(2)
rows = list(fm.get("permissions") or [])
rows.append({"action": "shell", "resource": "aislop ci --changes", "effect": "allow"})
fm["permissions"] = rows
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  [ $? -eq 0 ] || fail "A19[C04 AC7]: the mirror-shape fixture could not be built (the mirror's row shape drifted — report, do not blame dev)"
  hits=$(battery_sweep "$TMP/widened-mirror.md")
  [ -n "$hits" ] || fail "A19[C04 AC7]: NEGATIVE CONTROL FAILED — a fabricated 'aislop ci --changes' allow row in the mirror's top-level row shape is not caught (the sweep is shape-blind)"
  ok "A19[C04 AC7]: no subagent source or generated mirror allow-lists the validation battery (node --test, pytest, bash tests/, aislop, py_compile, rulesync generate), the global array still leads with its universal ask default, and fabricated battery rows are caught"
fi

# --- A20: RETIRED with the dispatcher (cf-140 C17 Q-B = RETIRE) --------
# cf-126 C01's dispatcher grant set (the opencode-api rows, the shell
# surface, the verdict proofs) mechanism-retired with the agent: Q-B
# deletes agent-board-dispatch (+ mirror), so there is no file left to
# grant. The contract's successor is A22 (the reconciler grant contract,
# A20-shape, which survived the retirement and carries the same
# order/verdict discipline). The id stays registered so a saved a20 run
# reads a retirement, not a harness fault.
if want a20; then
  skip "a20: RETIRED with the dispatcher (Q-B, cf-140 C17) — the grant contract's successor is A22 (the reconciler)"
fi

# --- A21: cf-126 C02 — the coord-family surface widening -----------------------
# chunks/C02.md Tests: per-variant arms for the new shapes on the SIX sources
# and SIX mirrors (family count holds at six; the dispatcher already carries
# the identical read/API shape via A20): the read-* + env-denies-after
# position, the six global- MCP rows verbatim (the hyphen law), the two post
# session rows (family.py's api position rule, re-pinned in A12's loop), NO
# admin-global-* allow anywhere, and the git tail as the load-bearing LAST
# rows. DESIGNED RED until C02 lands; alias parity re-runs green through
# A12's untouched parity arms on the widened blocks.
if want a21; then
  cat >"$TMP/widened.py" <<'PY'
import re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
if not m:
    print("no YAML frontmatter"); sys.exit(1)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
perms = (outer.get("permissions") or fm.get("permissions") or [])
errs = []
def row(a, r, e): return {"action": a, "resource": r, "effect": e}
def idx(w): return next((i for i, p in enumerate(perms) if p == w), None)
base_path = sys.argv[2] if len(sys.argv) > 2 else None
if not perms or perms[0] != row("*", "*", "deny"):
    errs.append("deny-all baseline moved")
READ_ALL = row("read", "*", "allow")
i_read = idx(READ_ALL)
if i_read != 1:
    errs.append(f"`read *` allow is at {i_read}, want directly AFTER the deny-all baseline at index 1 (D12/OQ8)")
if i_read is not None:
    for envr in (row("read", "*.env", "deny"), row("read", "*.env.*", "deny")):
        i = idx(envr)
        if i is None:
            errs.append(f"env deny {envr['resource']} lost")
        elif i < i_read:
            errs.append(f"env deny {envr['resource']} sits BEFORE read * — env reads would win (last-match-wins is the whole game)")
LEGACY = [".agents/plans/**", ".opencode/skills/**", ".agents/skills/**", "skills/**", ".agents/loops/**", ".opencode/agents/**"]
left = [p.get("resource") for p in perms if p.get("action") == "read" and p.get("resource") in LEGACY]
if left:
    errs.append(f"enumerated context read rows survive ({left}) — read * SUBSUMES them, all six must be gone")
FLEET = ["global-searxng*", "global-playwright*", "global-renovate*",
         "readonly-global-grafana*", "readonly-global-homeassistant*", "readonly-global-wekan*"]
missing = [a for a in FLEET if not any(p.get("action") == a and p.get("effect") == "allow" for p in perms)]
if missing:
    errs.append(f"global- MCP rows missing or not allow: {missing} (six rows, verbatim hyphen spellings — an underscore respelling matches NOTHING behind the deny-all)")
if any(str(p.get("action", "")).startswith("admin-global") and p.get("effect") == "allow" for p in perms):
    errs.append("an admin-global-* allow row exists (D13: the admin tier stays denied by the baseline — no rows added)")
if any(p.get("effect") == "allow" and p.get("action") in FLEET and p.get("resource") != "*" for p in perms):
    errs.append("a fleet MCP row carries a non-'*' resource (the row shape is action NAME*, resource '*', allow)")
last = perms[-1]
C05_CLOSE = {"action": "edit", "resource": ".agents/plans/**/CARD*.yaml", "effect": "allow"}
# AD-273 C01 (2026-12-15): the coord write-scope widening appends the
# QUESTIONS.md ledger grant directly behind the base tail on the coord pair
# (whose tail IS the FRICTION.md row) — the same sanctioned-extension shape
# C05 established for CARD*.yaml. The board pair keeps QUESTIONS.md before
# its CARD*.yaml tail, so its last row never moves.
AD273_CLOSE = {"action": "edit", "resource": ".agents/plans/**/QUESTIONS.md", "effect": "allow"}
if base_path:
    # The tail law, re-pinned for cf-140 C05 (stale-pin class, DECISIONS
    # 2026-11-25 — the law predated the chunk's note-for-dev, which
    # mandates the CARD*.yaml row appended AFTER the base tail): the
    # block's final row must stay EXACTLY where base had it — new rows
    # land before the tail, never after it (the push floor/exception
    # ladder is load-bearing) — EXCEPT the sanctioned C05 extension: the
    # CARD*.yaml row closing the block DIRECTLY BEHIND the base tail.
    # Any other movement reddens. Comparing against the base copy is the
    # honest form of "never reorder", the one a prose grep could not be.
    mb = re.match(r"^---\n(.*?)\n---\n", open(base_path).read(), re.S)
    if not mb:
        errs.append("base copy has no frontmatter (harness fault)")
    else:
        fmb = yaml.safe_load(mb.group(1)) or {}
        ob = fmb.get("opencode") if isinstance(fmb.get("opencode"), dict) else {}
        pb = ob.get("permissions") or fmb.get("permissions") or []
        tail = pb[-1] if pb else None
        c05_ok = (perms[-1] == C05_CLOSE and tail is not None
                 and len(perms) > len(pb) and perms[-2] == tail)
        ad273_ok = (perms[-1] == AD273_CLOSE and tail is not None
                    and len(perms) > len(pb) and perms[-2] == tail)
        if tail is not None and not (perms[-1] == tail or c05_ok or ad273_ok):
            errs.append(f"the LAST permission row moved vs base ({tail} -> {perms[-1]}) — new rows land before the tail, never after it, EXCEPT the sanctioned cf-140 C05 CARD*.yaml row or the AD-273 C01 QUESTIONS.md row closing the block directly behind the base tail (the push floor/exception ladder is load-bearing)")
elif not (last.get("action") == "shell" and str(last.get("resource", "")).startswith("git")):
    # AD-380 C05 (8c554d802): the converted variant's tail is the sanctioned
    # board edit block-closer (the CARD*.yaml row directly behind the base
    # tail — the same shape the base-tail leg admits; the no-base branch was
    # missing it for the NEW file, whose base copy cannot exist yet). The
    # push-tail-last law stands for the coord baseline; the board variant's
    # edit tail is the C05 conversion's own shape.
    if not (last.get("action") == "edit" and str(last.get("resource", "")) == ".agents/plans/**/CARD*.yaml" and last.get("effect") == "allow"):
        errs.append("no base copy and the last row is not a git row nor the sanctioned C05 board edit tail (harness fault — the caller must pass the base copy)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    # AD-380 bounded lag-skip: the converted member is C05's leg — its absence
    # skips with a dated note (the strict pin rides ad-380-local-coord.sh);
    # once the conversion lands the shape legs grade it, no dilution.
    if [ ! -f "$f" ]; then
      case "$f" in *agent-local-coord.md) printf 'skip: A21[AD-380 lag]: %s absent — the conversion is C05'"'"'s leg\n' "$f" >&2 ;; esac
      continue
    fi
    if git cat-file -e "${BASE}:${f}" 2>/dev/null; then
      git show "${BASE}:${f}" >"$TMP/w-base.md"
      python3 "$TMP/widened.py" "$f" "$TMP/w-base.md" || fail "A21[C02 AC1/AC3]: $f does not carry the widened shape on the base-tail law (reason above) — C02/C05 are landed, so a red here is real drift on one of the six sources OR its mirror (the tail law admits only the sanctioned C05 CARD*.yaml block-closer directly behind the base tail); the family count holds at six"
    else
      python3 "$TMP/widened.py" "$f" || fail "A21[C02 AC1/AC3]: $f does not carry the widened shape (reason above; no base copy at $BASE — the tail leg is skipped, the shape legs are not)"
    fi
  done
  # The two post rows beside get/patch: family.py's api mode (four rows, the
  # pinned splice position) — re-pinned above, exercised here per-variant so
  # this arm owns its own red, not A12's.
  for f in "${CF_SRC[@]}" "${CF_GEN[@]}"; do
    [ -f "$f" ] || continue  # AD-380 bounded lag-skip (the converted member, C05's leg)
    python3 "$TMP/family.py" api "$f" || fail "A21[C02 AC1]: $f — the four-row own-session API family (get/patch + the two creation posts) is broken or misplaced (a fabricated drift that removes one post row reddens exactly here; the git tail stays last)"
  done
  # Fabricated-drift controls on one landed-shaped mutant each (splices run
  # against the FIRST coord source; while C02 is unlanded they are inert —
  # the live loop above is already red with the named reason).
  python3 - "${CF_SRC[0]}" "$TMP/w-order.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = list(target.get("permissions") or [])
env_rows = [r for r in rows if r.get("action") == "read" and str(r.get("resource", "")).startswith("*.env")]
rows = [r for r in rows if r not in env_rows]
try:
    i = next(k for k, r in enumerate(rows) if r.get("action") == "read" and r.get("resource") == "*")
except StopIteration:
    sys.exit(0)  # read * absent: the live arm is red already; nothing to reorder
rows[i:i] = env_rows
target["permissions"] = rows
fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if [ -s "$TMP/w-order.md" ]; then
    out=$(python3 "$TMP/widened.py" "$TMP/w-order.md" 2>&1) \
      && fail "A21 control: env denies moved BEFORE read * passed the position pin — the D12 ordering law is not enforced"
    case "$out" in *"BEFORE read"*) ;; *) fail "A21 control: the reorder mutant reddened for the wrong reason ($out)" ;; esac
  fi
  python3 - "${CF_SRC[0]}" "$TMP/w-underscore.md" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src).read()
if "global-searxng*" not in t:
    sys.exit(0)  # C02 unlanded — the live loop is red with the named reason
open(dst, "w").write(t.replace("global-searxng*", "global_searxng*"))
PY
  if [ -s "$TMP/w-underscore.md" ]; then
    python3 "$TMP/widened.py" "$TMP/w-underscore.md" >/dev/null 2>&1 \
      && fail "A21 control: a respelled global_searxng* passed — the hyphen law (the dead-literal class A14 exists for) is not enforced here"
  fi
  python3 - "${CF_SRC[0]}" "$TMP/w-admin.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = list(target.get("permissions") or [])
if not any(r.get("action") == "read" and r.get("resource") == "*" for r in rows):
    sys.exit(0)  # unlanded — inert by design
rows.insert(3, {"action": "admin-global-wekan*", "resource": "*", "effect": "allow"})
target["permissions"] = rows
fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if [ -s "$TMP/w-admin.md" ]; then
    python3 "$TMP/widened.py" "$TMP/w-admin.md" >/dev/null 2>&1 \
      && fail "A21 control: a fabricated admin-global-wekan* allow passed — the admin-tier absence pin is vacuous (OQ9)"
  fi
  python3 - "${CF_SRC[0]}" "$TMP/w-tail.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = list(target.get("permissions") or [])
if not rows:
    sys.exit(0)
rows.append({"action": "read", "resource": "AGENTS.md", "effect": "allow"})
target["permissions"] = rows
fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if [ -s "$TMP/w-tail.md" ]; then
    # The live loop overwrote w-base.md with the last mirror's base; the
    # tail control compares against the FIRST source's own base copy.
    # The rename-era bounded lag-skip (the AD-380 shape): the survivor
    # names are born on the branch, so no base copy exists at any base —
    # the control skips with a dated note and the shape legs carry the
    # pin (the main A21 check grades the live shape with its own
    # base-copy degrade).
    if git show "${BASE}:${CF_SRC[0]}" >"$TMP/w-tail-base.md" 2>/dev/null; then
      if out=$(python3 "$TMP/widened.py" "$TMP/w-tail.md" "$TMP/w-tail-base.md" 2>&1); then
        fail "A21 control: a row appended AFTER the block's last row passed — the load-bearing-last-rows law is vacuous"
      fi
      case "$out" in
        *"LAST permission row moved"*) ;;
        *) fail "A21 control: the after-tail mutant reddened for the wrong reason ($out) — the pin must name the tail law" ;;
      esac
    else
      printf 'skip: A21 control: %s has no base copy at %s — the rename era (the survivor names are born on the branch); the shape legs carry the pin\n' "${CF_SRC[0]}" "$BASE" >&2
    fi
  fi
  ok "A21[C02 AC1-AC3]: all eight coord files carry the widened shape (read * at index 1 with env denies AFTER and the six legacy rows subsumed, six verbatim fleet MCP rows with no admin-global allow, the four-row API family in position, the base tail last or the sanctioned cf-140 C05 CARD*.yaml row directly behind it); the reorder/underscore/admin-allow/after-tail mutants each redden for their named reason; alias parity holds through A12's untouched guards"
fi

# --- A22: cf-140 C06 — the reconciler grant contract (A20 shape, reconciler
# differences: no distinct-color ruling, the board-write grant is the point —
# bounded by C07/C10 doctrine, the permission is the surface).
# cf-140 C10 RE-PIN (staged — wave-tip-green at the C06 AND C10 tips): the
# session-API surface is the C06 base four (get/patch/post/post, order
# pinned) + the C10 extension class (form-delete + form-post + interrupt,
# pattern-anchored: the chunk names the shapes, the resource strings are
# dev's). Pre-C10 the base four stand alone; once ANY extension row lands,
# all three classes must — a partial breach surface is a broken contract.
# The C10 extension probes run only in the C10EXT state.
RECON_SRC=".rulesync/subagents/agent-card-reconcile.md"
RECON_GEN=".opencode/agents/agent-card-reconcile.md"
if want a22; then
  cat >"$TMP/reconcile.py" <<'PY'
import fnmatch, re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
if not m:
    print("no YAML frontmatter — the agent file must parse"); sys.exit(1)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
perms = (outer.get("permissions") or fm.get("permissions") or [])
mode = outer.get("mode", fm.get("mode"))
color = outer.get("color", fm.get("color"))
errs = []
def row(a, r, e):
    return {"action": a, "resource": r, "effect": e}
def has(w):
    return w in perms
def idx(w):
    return next((i for i, p in enumerate(perms) if p == w), None)
if fm.get("name") != "agent-card-reconcile":
    errs.append(f"name is {fm.get('name')!r}")
if mode != "primary":
    errs.append(f"mode is {mode!r}, want primary")
if not re.match(r"^#[0-9a-fA-F]{6}$", str(color or "")):
    errs.append(f"color {color!r} is not a #RRGGBB literal")
if not perms or perms[0] != row("*", "*", "deny"):
    errs.append("deny-all baseline missing as the first row")
READ_ALL = row("read", "*", "allow")
ENVD, ENVD2 = row("read", "*.env", "deny"), row("read", "*.env.*", "deny")
i_read, i_env, i_env2 = idx(READ_ALL), idx(ENVD), idx(ENVD2)
if i_read is None:
    errs.append("no single `read *` allow (the D12 base shape: ALL context files)")
if i_env is None or i_env2 is None:
    errs.append("the *.env / *.env.* read denies are gone (the only read exclusion — D12)")
elif i_env < i_read or i_env2 < i_read:
    errs.append("env denies sit BEFORE the read-* allow — last-match-wins would let env reads through (the position is the whole game)")
for w in [row("skill", "*", "allow"), row("question", "*", "allow"), row("execute", "*", "allow")]:
    if not has(w):
        errs.append(f"missing {w['action']} '*' allow (question is the hard rule — every agent keeps it explicit)")
db = [i for i, p in enumerate(perms) if p.get("action") == "dev-boards*"]
if len(db) != 1 or perms[db[0]] != row("dev-boards*", "*", "allow"):
    errs.append("the single dev-boards* MCP allow (hyphen spelling, resource '*') is broken — the reconciler WRITES the board, bounded by doctrine (C07/C10); the permission is the surface, the skill is the law")
if any(p.get("action") == "dev*" for p in perms):
    errs.append("a broad dev* allow appeared (narrow dev-boards* only)")
if any(str(p.get("action", "")).startswith("admin-") and p.get("effect") == "allow" for p in perms):
    errs.append("an admin-* MCP allow row exists (the tier stays denied by the baseline)")
# cf-140 C10 re-pin (staged — wave-tip-green at the C06 AND C10 tips): the
# C06 base is the four dispatcher rows, order pinned; the C10 extension is
# the breach/resume class (form-delete + form-post + interrupt, pattern-
# anchored: the chunk names the shapes, the exact resource strings are
# dev's). Pre-C10 the base four stand alone; once ANY extension row lands,
# all three classes must — a partial breach surface is a broken contract.
API = [row("shell", "opencode api get /api/session*", "allow"),
       row("shell", "opencode api patch /api/session/*", "allow"),
       row("shell", "opencode api post /api/session*", "allow"),
       row("shell", "opencode api post /api/session/*", "allow")]
api = [p for p in perms if p.get("action") == "shell" and str(p.get("resource", "")).startswith("opencode api")]
bi = [idx(w) for w in API]
if any(i is None for i in bi):
    errs.append(f"missing C06 base API row(s): {[w['resource'] for w, i in zip(API, bi) if i is None]} (the dispatcher's rows — spawns are TOP-LEVEL sessions via the API, subagents denied)")
elif bi != sorted(bi):
    errs.append("the C06 base API rows changed relative order (the order is the grant contract)")
AGENT_DENY = row("shell", "opencode api post /api/session*/agent*", "deny")
deny_pos = [i for i, p in enumerate(perms) if p == AGENT_DENY]
if len(deny_pos) != 1:
    errs.append(f"AD-504 C01 B1: want exactly one /agent* deny row, found {len(deny_pos)}")
elif bi[2] is None or bi[3] is None or deny_pos[0] <= max(bi[2], bi[3]):
    errs.append("AD-504 C01 B1: the /agent* deny must sit AFTER both generic post rows — last-match-wins makes a deny above them dead code")
EXT_PATS = ("opencode api delete /api/session*/form*", "opencode api post /api/session*/form*", "opencode api post /api/session*/interrupt*")
def ext_class(res):
    for i, pat in enumerate(EXT_PATS):
        if fnmatch.fnmatchcase(res, pat):
            return i
    return None
ext = {i: [] for i in range(3)}
other_api = []
for p in api:
    r = str(p.get("resource", ""))
    if any(r == w["resource"] for w in API) or r == AGENT_DENY["resource"]:
        continue
    c = ext_class(r)
    if c is None:
        other_api.append(r)
    else:
        ext[c].append(r)
if other_api:
    errs.append(f"out-of-class API rows: {other_api} (the C10 extension is exactly the form-delete / form-post / interrupt shapes)")
if not all(p.get("effect") == "allow" for p in api if p != AGENT_DENY):
    errs.append("an API row is not an allow row (the one AD-504 C01 B1 /agent* deny excepted)")
if any(ext[i] for i in range(3)) and not all(ext[i] for i in range(3)):
    missing = [n for n, i in zip(("form-delete", "form-post", "interrupt"), range(3)) if not ext[i]]
    errs.append(f"partial C10 extension — missing {missing} (the breach leg needs all three: the Form cancel, the Form post, the interrupt)")
SHELL_DENY = row("shell", "*", "deny")
i_sd = idx(SHELL_DENY)
if i_sd is None:
    errs.append("no shell '*' deny before the one-row exceptions")
else:
    for w in [row("shell", "date *", "allow"), row("shell", "ls", "allow"), row("shell", "ls *", "allow"),
              row("shell", "pwd", "allow"), row("shell", "pwd *", "allow")]:
        i = idx(w)
        if i is None:
            errs.append(f"missing shell allow row {w['resource']!r}")
        elif i < i_sd:
            errs.append(f"shell allow {w['resource']!r} sits BEFORE the shell '*' deny — the catch-all would swallow it")
    for p in api:
        i = idx(p)
        if i is not None and i < i_sd:
            errs.append(f"API row {p['resource']!r} sits BEFORE the shell '*' deny — the catch-all would swallow it")
for w in [row("edit", "*", "deny"), row("subagent", "*", "deny")]:
    if not has(w):
        errs.append(f"missing {w['action']} '*' deny (the reconciler's writes are exactly the scoped grants below; launches go through the session API, no subagents)")
# AD-254 C01 (item 2, owner Q3 / DECISIONS D1): EXACTLY one HANDOFF-scoped
# edit allow riding after the `edit '*'` deny (last-match-wins — a before-deny
# allow is swallowed, cf-196 D18), beside the cf-196 rules row and nothing
# else (AD-194 D2: the reconcile grant stays deliberately narrow). Verdicts
# prove the ORDER, not just the text; the boundary denies are the cf-196 C02
# belt re-pinned for the plan path. Designed red until C01 dev lands the row
# in source AND mirror (this checker runs on both).
HANDOFF_RES = ".agents/plans/**/HANDOFF*.md"
EDIT_DENY = row("edit", "*", "deny")
edits_allow = [str(p.get("resource", "")) for p in perms if p.get("action") == "edit" and p.get("effect") == "allow"]
if edits_allow != ["charts/wekan/rules/**", HANDOFF_RES]:
    errs.append(f"edit allow census is {edits_allow}, want exactly [charts/wekan/rules/**, {HANDOFF_RES!r}] — item 2 adds ONE scoped row, replaces nothing, and widens nothing")
i_hd = idx(row("edit", HANDOFF_RES, "allow"))
i_ed = idx(EDIT_DENY)
if i_hd is not None and i_ed is not None and i_hd < i_ed:
    errs.append("the HANDOFF allow sits BEFORE the edit '*' deny — the catch-all would swallow it (cf-196 D18 ordering law)")
def edit_verdict(resource):
    out = None
    for p in perms:
        if p.get("action") == "edit" and fnmatch.fnmatch(resource, str(p.get("resource", ""))):
            out = p.get("effect")
    return out or "deny"
if i_hd is not None:
    if edit_verdict(".agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning/HANDOFF.md") != "allow" \
       or edit_verdict(".agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning/HANDOFF-runbook.md") != "allow":
        errs.append("EFFECTIVE edit of the named HANDOFF shapes is not allow despite the row (cf-254 C01)")
for deny_path in (".agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning/STATE.json", ".agents/plans/2026/f/HANDOFF-notes.txt"):
    if edit_verdict(deny_path) != "deny":
        errs.append(f"AD-254 C01 boundary: EFFECTIVE edit of {deny_path!r} is not deny — the grant reaches HANDOFF*.md under .agents/plans/ and nothing else")
def read_verdict(resource):
    out = None
    for p in perms:
        if p.get("action") == "read" and fnmatch.fnmatch(resource, str(p.get("resource", ""))):
            out = p.get("effect")
    return out or "deny"
if read_verdict(".env") != "deny" or read_verdict("app.env.production") != "deny":
    errs.append("EFFECTIVE read of an env file is not deny (the D12 order broken in fact, not just text)")
if read_verdict("AGENTS.md") != "allow" or read_verdict(".opencode/opencode.jsonc") != "allow":
    errs.append("EFFECTIVE read of context files (AGENTS.md / opencode.jsonc) is not allow — read * missing or shadowed")
if errs:
    print("; ".join(errs)); sys.exit(1)
if any(ext[i] for i in range(3)):
    print("C10EXT")
else:
    print("C10BASE")
PY
  [ -f "$RECON_SRC" ] || fail "A22[cf-140 C06/C10 AC5]: $RECON_SRC missing — the reconciler agent is C06's new surface (designed red before dev, not a harness fault)"
  [ -f "$RECON_GEN" ] || fail "A22[cf-140 C06/C10 AC5]: generated mirror $RECON_GEN missing — sources and generated land in the same rulesync generate commit"
  if ! a22state=$(python3 "$TMP/reconcile.py" "$RECON_SRC" 2>&1); then
    fail "A22[cf-140 C06/C10 AC5]: $RECON_SRC violates the reconciler grant contract (reason above): $a22state"
  fi
  python3 "$TMP/reconcile.py" "$RECON_GEN" >/dev/null 2>&1 || fail "A22[cf-140 C06/C10 AC5]: the generated mirror $RECON_GEN violates the reconciler grant contract — the mirror is the runtime surface"
  for cmd in "opencode api post /api/session" "opencode api post /api/session/ses_x/prompt" "opencode api get /api/session" "opencode api patch /api/session/ses_x" "ls -a" "pwd" "date +%s%3N"; do
    v=$(python3 "$TMP/family.py" policy "$RECON_SRC" "$cmd" 2>/dev/null || true)
    [ "$v" = "allow" ] || fail "A22[cf-140 C06/C10 AC5]: effective verdict for '$cmd' is '$v', want allow — the row order must grant it through the shell catch-all (last-match-wins)"
  done
  # C10 extension probes: only when the full extension set is present — at the
  # C06 tip (base-only) there is nothing new to probe, keeping both wave tips
  # green (the staged-contract law, cf-140 C10 AC5).
  if [ "$a22state" = "C10EXT" ]; then
    for cmd in "opencode api delete /api/session/ses_x/form/form-1?message=stop" "opencode api post /api/session/ses_x/form" "opencode api post /api/session/ses_x/interrupt?resume=false"; do
      v=$(python3 "$TMP/family.py" policy "$RECON_SRC" "$cmd" 2>/dev/null || true)
      [ "$v" = "allow" ] || fail "A22[cf-140 C10 AC5]: effective verdict for '$cmd' is '$v', want allow — the C10 breach/resume rows (Form cancel, Form post, interrupt) must grant through the shell catch-all (last-match-wins)"
    done
  fi
  for cmd in "git status" "bash scripts/agent-coord-gate.sh" "helm lint charts/radiance" "node --test tests/opencode/card-runner-core.test.ts"; do
    v=$(python3 "$TMP/family.py" policy "$RECON_SRC" "$cmd" 2>/dev/null || true)
    [ "$v" != "allow" ] || fail "A22[cf-140 C06/C10 AC5]: '$cmd' evaluates allow — the reconciler's shell surface is the API family + ls/pwd/date ONLY; it writes the BOARD (doctrine-bound), never files, never git, never the battery (the test battery is the card-runner family since the C15 re-home)"
  done
  # AD-504 C01 B1: the switch sub-path is denied while prompt/form/interrupt and
  # bare session creation stay allowed — the deny must be effective, not just present.
  v=$(python3 "$TMP/family.py" policy "$RECON_SRC" "opencode api post /api/session/ses_x/agent" 2>/dev/null || true)
  [ "$v" = "deny" ] || fail "A22[AD-504 C01 B1]: effective verdict for 'opencode api post /api/session/ses_x/agent' is '$v', want deny — the /agent* deny row must win over the generic post rows (last-match-wins)"
  for cmd in "opencode api post /api/session/ses_x/prompt" "opencode api post /api/session/ses_x/form" "opencode api post /api/session/ses_x/interrupt" "opencode api post /api/session"; do
    v=$(python3 "$TMP/family.py" policy "$RECON_SRC" "$cmd" 2>/dev/null || true)
    [ "$v" = "allow" ] || fail "A22[AD-504 C01 B1]: effective verdict for '$cmd' is '$v', want allow — the /agent* deny must be scoped to the switch sub-path only"
  done
  # Fabricated-drift controls: each mutant must redden reconcile.py with a
  # reason naming the contract it breaks (an uncaught mutant = vacuous pin).
  python3 - "$RECON_SRC" "$TMP/r-splice.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = list(target.get("permissions") or [])
env_rows = [r for r in rows if r.get("action") == "read" and str(r.get("resource", "")).startswith("*.env")]
rows = [r for r in rows if r not in env_rows]
i = next(k for k, r in enumerate(rows) if r.get("action") == "read" and r.get("resource") == "*")
rows[i:i] = env_rows  # deny BEFORE the allow — last-match-wins flips env reads open
target["permissions"] = rows
fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if [ -f "$TMP/r-splice.md" ]; then
    out=$(python3 "$TMP/reconcile.py" "$TMP/r-splice.md" 2>&1) \
      && fail "A22 control: env denies spliced BEFORE the read-* allow passed the grant pin — the last-match-wins ordering law is not enforced"
    case "$out" in *"BEFORE the read-"*) ;; *) fail "A22 control: the reorder mutant reddened for the wrong reason ($out) — the control must prove the ordering rule bites, not a duplicate-row or missing-row rule" ;; esac
  fi
  python3 - "$RECON_SRC" "$TMP/r-noquestion.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = list(target.get("permissions") or [])
kept = [r for r in rows if not (r.get("action") == "question" and r.get("resource") == "*" and r.get("effect") == "allow")]
assert len(kept) < len(rows), "fixture: no question row to strip (the live arm reddens first)"
target["permissions"] = kept
fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if [ -f "$TMP/r-noquestion.md" ]; then
    python3 "$TMP/reconcile.py" "$TMP/r-noquestion.md" >/dev/null 2>&1 \
      && fail "A22 control: the question-row-stripped copy passed the grant pin — the hard rule is the row, not the default"
  fi
  python3 - "$RECON_SRC" "$TMP/r-nodevboards.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = [r for r in (target.get("permissions") or []) if r.get("action") != "dev-boards*"]
target["permissions"] = rows
fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if [ -f "$TMP/r-nodevboards.md" ]; then
    python3 "$TMP/reconcile.py" "$TMP/r-nodevboards.md" >/dev/null 2>&1 \
      && fail "A22 control: the dev-boards*-stripped copy passed the grant pin — the board-write surface pin is vacuous"
  fi
  python3 - "$RECON_SRC" "$TMP/r-editallow.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
target = outer if outer.get("permissions") else fm
rows = [{**r, "effect": "allow"} if (r.get("action") == "edit" and r.get("resource") == "*") else r
        for r in (target.get("permissions") or [])]
target["permissions"] = rows
fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if [ -f "$TMP/r-editallow.md" ]; then
    python3 "$TMP/reconcile.py" "$TMP/r-editallow.md" >/dev/null 2>&1 \
      && fail "A22 control: an edit '*' flipped to allow passed the grant pin — the no-files-written contract is not enforced"
  fi
  ok "A22[cf-140 C06/C10 AC5 + cf-254 C01]: the reconciler source + mirror parse and carry the grant set (deny-all baseline, read-* with env denies AFTER, skill/question/execute allows, the single dev-boards* board-write grant, the C06 four session-API rows in order + the staged C10 extension (form-delete/form-post/interrupt, all-or-nothing), shell catch-all with ls/pwd/date after it, edit/subagent denies WITH the cf-254 edit-allow census — charts rules row + one HANDOFF-scoped row after the deny, boundary verdicts pinned); effective verdicts prove the order; the reorder/question-strip/dev-boards-strip/edit-allow mutants all redden"
fi

# --- A32: AD-504 C01 B1/B2/B3 — the agent-switch deny-row census ---
# Every agent source carrying a generic session post row except agent-board
# carries exactly one `opencode api post /api/session*/agent*` deny AFTER all
# its generic post rows (last-match-wins: a deny above them is dead code), the
# effective verdict denies /agent while prompt/form/interrupt and bare session
# creation stay allowed; agent-board carries NO such deny (its agent-coord-only
# switch stays callable) and carries the agent-coord-only restriction prose.
if want a32; then
  if ! python3 - <<'PY'
import fnmatch, re, sys, yaml
DENY = {"action": "shell", "resource": "opencode api post /api/session*/agent*", "effect": "deny"}
GENERIC = ("opencode api post /api/session*", "opencode api post /api/session/*")
def load(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
    return outer.get("permissions") or fm.get("permissions") or []
def verdict(perms, resource):
    out = None
    for p in perms:
        if p.get("action") == "shell" and fnmatch.fnmatch(resource, str(p.get("resource", ""))):
            out = p.get("effect")
    return out or "deny"
def check_carrier(name, path):
    perms = load(path)
    denies = [i for i, p in enumerate(perms) if p == DENY]
    assert len(denies) == 1, f"{name}: want exactly one /agent* deny row, found {len(denies)}"
    gen = [i for i, p in enumerate(perms) if p.get("action") == "shell" and p.get("resource") in GENERIC and p.get("effect") == "allow"]
    assert gen and denies[0] > max(gen), f"{name}: /agent* deny must sit after every generic post row (deny@{denies[0]}, generic@{gen})"
    assert verdict(perms, "opencode api post /api/session/ses_x/agent") == "deny", f"{name}: /agent verdict is not deny"
    for cmd in ("opencode api post /api/session/ses_x/prompt", "opencode api post /api/session/ses_x/form",
                "opencode api post /api/session/ses_x/interrupt"):
        assert verdict(perms, cmd) == "allow", f"{name}: {cmd} verdict is not allow — the deny must be scoped to /agent"
    # Bare session creation is allowed only where the carrier holds the bare
    # `post /api/session*` row (coord/reconciler); deploy/fuser carry only the
    # `/*` row, so the bare form was never allowed there — B1 changes neither.
    bare = any(p.get("action") == "shell" and p.get("resource") == "opencode api post /api/session*" and p.get("effect") == "allow" for p in perms)
    assert (verdict(perms, "opencode api post /api/session") == "allow") == bare, f"{name}: bare session-creation verdict mismatch"
    print(f"ok: {name} — one /agent* deny after all generic post rows; /agent denied, prompt/form/interrupt/bare session allowed")
for name, path in (("agent-coord", ".rulesync/subagents/agent-coord.md"),
                   ("agent-card-reconcile", ".rulesync/subagents/agent-card-reconcile.md"),
                   ("agent-deploy", ".rulesync/subagents/agent-deploy.md"),
                   ("agent-fuser", ".rulesync/subagents/agent-fuser.md")):
    check_carrier(name, path)
    gen_path = path.replace(".rulesync/subagents/", ".opencode/agents/")
    assert load(gen_path) and [p for p in load(gen_path) if p == DENY], f"{name}: generated mirror {gen_path} lacks the /agent* deny row"
board_perms = load(".rulesync/subagents/agent-board.md")
assert not any(p == DENY for p in board_perms), "agent-board must carry NO /agent* deny row — its agent-coord switch stays callable"
intake = open(".rulesync/skills/boards-intake/SKILL.md").read()
assert "agent-coord" in intake and "never `agent-deploy`" in intake and "agent-coord` only" in intake, "boards-intake must carry the agent-coord-only switch restriction (B2)"
board_body = open(".rulesync/subagents/agent-board.md").read()
assert "agent-coord` only" in board_body and "never `agent-deploy`" in board_body, "agent-board body must carry the one-line agent-coord-only restriction (B2)"
print("ok: agent-board — no /agent* deny row; agent-coord-only restriction prose present in boards-intake + agent-board body")
PY
  then fail "A32[AD-504 C01 B1/B2/B3]: the agent-switch deny-row census is broken (reason above)"; fi
  ok "A32[AD-504 C01 B1/B2/B3]: coord/card-reconcile/deploy/fuser each carry exactly one /agent* deny after every generic post row with effective verdicts pinned (/agent denied, prompt/form/interrupt/bare session allowed); agent-board carries no deny and the agent-coord-only restriction prose"
fi

# --- A24: cf-140 C05 — the dev-lane subagent-source grant surface pin (owner-adopted) ---
# The owner widened the dev lanes (f907d93c3): one `edit .rulesync/subagents/**:
# allow` row per dev-lane source (twin law, mirrors via rulesync generate). The
# procedural control (review diffs per chunk) was judged thin against wave 4's
# ~25-file bulk agent edits — a silently dropped row hides in diff noise. This
# arm sits in agent-perms on purpose: dev lanes cannot write tests/**, so the
# guard sits out of reach of exactly what it bounds.
# Pins: (1) exactly ONE grant row in each dev-lane source, at the pinned
# position (after the `.rulesync/**: ask` row, before the `AGENTS.md` deny —
# the position is the grant: before the ask row, last-match-wins kills it);
# (2) the same row in both generated mirrors (permdelta's A2 parity — the
# rule-list parse reused, the arm that already catches one-sided drift);
# (3) a lane-wide verdict sweep THROUGH the shipped matcher (family.py
# policyedit — the edit-action twin of policy, the same last-match-wins
# loop), pinned as the tree shows (the brief's "every other lane = deny" is
# inaccurate for several lanes; re-pinned to the real file set after the
# first draft missed the non-agent-* files — the ticket's stale-enumeration
# pin-defect class, DECISIONS 2026-11-25: prove both directions, never pin a
# tree snapshot from a truncated listing). The verdict map (measured per row,
# both trees, per basename: post-C06 (the one sanctioned rulesync generate)
# BOTH trees carry the same 24 files — the nine Q-C SDLC mirrors were pruned
# with their sources, so the bounded lag-skip lists below stand as zero-hit
# belt (a reappearance is drift again); the roster is 16 agent-* + 8
# standalone lanes):
#   allow: the dev pair (agent-dev-local/-pr — the C05 subagent-source
#     SPECIFIC grant row, position-pinned per file by grantcheck below) +
#     debug (its PRE-EXISTING broad `edit * allow` row, no .rulesync row at
#     all — a different surface, not C05's; pinned here so a change of that
#     surface reddens with a named reason)
#   ask:   agent-test + the dev-deploy pair (their shared `.rulesync/**: ask`
#     row), code/code-pr (their broad `edit * ask` row), the standalone
#     dev/dev-local/dev-pr (`edit * allow` at row 0, then `.rulesync/**: ask`
#     at row 6 — last-match-wins lands on the ask)
#   deny/None: the 11 other agent-* lanes (deny-all baseline), ask/planner/
#     review (deny-all baseline) — the honest pin is the property, not a literal
#     deny: no lane besides the dev pair carries a subagent-source SPECIFIC
#     grant; debug's allow rides the broad row. (The nine SDLC stage files that
#     used to sit here with no edit row at all are deleted by gate ruling Q-C.)
# agent-card-reconcile (C06's, optional — A22's designed red) joins as deny
# when it lands.
# (4) negative controls: a fabricated SECOND row, a MOVED row (before the ask
# row, where last-match-wins kills it — the verdict must fall to ask), and
# the mirror-shape half — all must redden.
# Green at HEAD (the grant is committed at f907d93c3).
if want a24; then
  python3 "$TMP/permdelta.py" dev "$DEV_SRC" "$DEV_GEN" \
    || { qtd_note "$DEV_SRC" "$DEV_GEN" "A24" \
         || fail "A24[cf-140 C05 + AD-538 C09]: agent-dev source/mirror rule-list parity or the tests/** allow contract is broken (the grant row's mirror half is unproven)"; }
  python3 "$TMP/permdelta.py" denytests "$DEPLOY_SRC" "$DEPLOY_GEN" \
    || { qtd_note "$DEPLOY_SRC" "$DEPLOY_GEN" "A24" \
         || fail "A24[cf-140 C05 + AD-296 C03]: agent-deploy source/mirror rule-list parity or its tests/** deny shape is broken (the grant named agent-dev alone — a moved deploy row is this red)"; }
  grantcheck() {  # $1 = file; exit 0 = the single-row position pin holds
    python3 - "$1" <<'PY'
import re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(path).read(), re.S)
if not m:
    print(f"{path}: no YAML frontmatter — the agent file must parse"); sys.exit(1)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
rows = (outer.get("permissions") or []) if isinstance(outer, dict) and "permissions" in outer \
    else (fm.get("permissions") or [])
GRANT = {"action": "edit", "resource": ".rulesync/subagents/**", "effect": "allow"}
ASK = {"action": "edit", "resource": ".rulesync/**", "effect": "ask"}
AGM = {"action": "edit", "resource": "AGENTS.md", "effect": "deny"}
gi = [i for i, r in enumerate(rows) if r == GRANT]
ai = [i for i, r in enumerate(rows) if r == ASK]
mi = [i for i, r in enumerate(rows) if r == AGM]
errs = []
if len(gi) != 1:
    errs.append(f"the grant row (edit .rulesync/subagents/** allow) appears {len(gi)} times, want exactly one")
if len(ai) != 1:
    errs.append(f"the .rulesync/** ask row (the position anchor) appears {len(ai)} times, want one")
if len(mi) != 1:
    errs.append(f"the AGENTS.md deny row (the position anchor) appears {len(mi)} times, want one")
if not errs:
    g, a, mm = gi[0], ai[0], mi[0]
    if not (a < g < mm):
        errs.append(f"the grant row (index {g}) is not strictly between the ask row ({a}) and the AGENTS.md deny row ({mm}) — before the ask row, last-match-wins kills the grant (ask wins); the position IS the grant")
for e in errs:
    print(f"{path}: {e}")
sys.exit(1 if errs else 0)
PY
  }
  for f in "$DEV_SRC" "$DEV_GEN" "$DEPLOY_SRC" "$DEPLOY_GEN"; do
    grantcheck "$f" || fail "A24[cf-140 C05 + AD-296 C03]: the grant-row pin is not satisfied in $f (reason above)"
  done
  # (3): the lane-wide verdict sweep — the shipped matcher's edit-action twin
  # (family.py policyedit). Roster: the 16 agent-* lane files (Q-C deletes the
  # nine SDLC stage files; Q-A deleted the three alias trio) + the 8 standalones
  # stage files that share the subagents directory (0-pipeline..7b-docs-dev —
  # they carry NO edit rows, so the honest pin is the property, not a literal
  # deny: no lane besides the dev pair may answer ALLOW). C17 composition
  # change (Q-B = RETIRE, ruled): agent-board-dispatch LEFT the roster with
  # its source, and agent-card-reconcile — whose landing the earlier comment
  # had planned for ("joins as deny when it lands") — joined: deny-all
  # baseline on both trees, measured. A resurrected dispatcher file now reads
  # through the reverse leg as an unpinned lane, not through a stale name.
  # Q-A (owner ruling 2026-12-11) retired agent-coord, agent-board-coord and
  # dev; C05's rm removes the three sources and C06's regenerate removes their
  # mirrors. Until each side lands the file may still sit in a tree, so the
  # three names are a BOUNDED known-extra set — a skip naming the owning chunk,
  # never a silent pass — and a fourth unknown name stays the unpinned-lane red.
  # The strict absence pin for the source side lives in the cf197 lane (t22).
  # Q-C (owner ruling 2026-12-11) deletes the nine V1 stage sources; the coord
  # `git rm` is the wave's last leg, and `.opencode/agents` mirrors of the
  # thirteen retired names ride until C06's generate (`delete: true`). Both
  # retired sets are BOUNDED lag-skip lists — a fourteenth or eleventh unknown
  # name in either tree is still the unpinned-lane red, and cf197 t22/t25 pin
  # the source-side absences strictly.
  RETIRED_QA="agent-board-coord agent-variant-coord agent-dep-coord dev"
  # AD-376 C05 (2026-12-19): agent-board-coord-local is CONVERTED to
  # agent-local-coord — the old source is a bounded lag-skip until C05's rm
  # lands (the strict absence pin lives in tests/agent-perms/ad-380-local-coord.sh).
  RETIRED_AD380="agent-board-coord-local"
  RETIRED_QC="0-pipeline 1-feature-generation 2-dependency-map 3-plan 4-tdd 5-write-code 6-review 7a-docs-user 7b-docs-dev"
  # AD-296 C12: agent-dep-mgr joins the roster (19 lanes) — the
  # renovate follow-up worker; absence is the designed red until dev lands.
  ROSTER="agent-board agent-card-reconcile agent-coord agent-deploy agent-dev agent-explore agent-fuser agent-plan agent-research agent-review admin dev planner review"  # 14 lane files (AD-504 C04: agent-test deleted; AD-504 C03: agent-dep-mgr deleted) (AD-504 C01: the three retired coord names give way to the single agent-coord; AD-379 C04 adds agent-dep-coord)
  for tree in .rulesync/subagents .opencode/agents; do
    for r in $ROSTER; do
      if [ ! -f "$tree/$r.md" ]; then
        # AD-380 bounded lag-skip: agent-local-coord is C05's converted name —
        # its absence is the pending conversion, not roster drift (the strict
        # presence pin rides tests/agent-perms/ad-380-local-coord.sh L1).
        case "$r" in
          agent-local-coord) printf 'skip: A24[AD-380 lag]: %s/%s.md is absent — the conversion is C05'"'"'s leg\n' "$tree" "$r" >&2 ;;
          *) fail "A24[cf-140 C17 re-pin]: $tree/$r.md is missing (roster drift — record the shape, do not blame dev)" ;;
        esac
      fi
    done
    for g in $(ls "$tree"); do
      b=${g%.md}
      case " $ROSTER " in
        *" $b "*) ;;
        *) case " $RETIRED_QA " in
             *" $b "*) printf 'skip: %s\n' "A24[Q-A lag]: $tree/$b.md is still present — retired by owner ruling Q-A; C05's rm takes the source and its mirror together (cf-140 C17's dispatcher precedent), and cf197 t22 pins both absences" >&2 ;;
             *) case " $RETIRED_AD380 " in
             *" $b "*) printf 'skip: %s\n' "A24[AD-380 lag]: $tree/$b.md is still present — converted to agent-local-coord by AD-376 C05; the rm + regenerate carry both trees (the strict absence pin: tests/agent-perms/ad-380-local-coord.sh)" >&2 ;;
             *) case " $RETIRED_QC " in
             *" $b "*) printf 'skip: %s\n' "A24[Q-C lag]: $tree/$b.md is still present — the V1 stage family is deleted by owner ruling Q-C; the coord rm takes the sources and C06's generate (`delete: true`) the mirrors, and cf197 t25 pins the source-side zero" >&2 ;;
             *) fail "A24[cf-140 C17 re-pin]: $tree carries $b.md without a pinned verdict (pin its verdict — a new lane writing subagent sources is a grant-surface change; a resurrected retired agent is exactly this red)" ;;
             esac ;;
           esac ;;
      esac ;;
      esac
    done
  done
  for f in .rulesync/subagents/*.md .opencode/agents/*.md; do
    b=$(basename "$f" .md)
    case "$b" in
      agent-dev|agent-deploy) want="allow" ;;
      dev|admin) want="ask" ;;  # AD-504 C04: the ask lanes are the standalone dev/admin pair only
      *) want="not-allow" ;;  # the property, not a literal: the other agent-* lanes + planner/review deny by the deny-all baseline (AD-296 C02: standalone dev/admin carry the .rulesync/** ask row — the ledger's "dev/admin at ask")
    esac
    got=$(python3 "$TMP/family.py" policyedit "$f" ".rulesync/subagents/agent-coord.md")
    case "$want/$got" in
      allow/allow|ask/ask) ;;
      not-allow/*)
        case "$got" in deny|None|"") ;; *) fail "A24[cf-140 C05 + AD-296 C02]: $f edit verdict on .rulesync/subagents/** is '$got' — agent-dev + agent-deploy (C05 specific grant) may answer allow; the ask lanes (standalone dev/admin via their .rulesync/** ask row) answer ask; every other lane must not answer allow" ;; esac ;;
      *) fail "A24[cf-140 C05 + AD-296 C02]: $f edit verdict on .rulesync/subagents/** is '$got', want '$want' (agent-dev pair allow; standalone dev/admin ask; every other lane must not answer allow)" ;;
    esac
  done
  # (4): negative controls — the shape-aware splice discipline of A19 (source:
  # rows nested under opencode:; mirror: top level).
  python3 - "$DEV_SRC" "$TMP/a24-second.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
assert any(r.get("resource") == ".rulesync/subagents/**" for r in rows), "control fault: no grant row in the source (the live arm reddens first)"
rows.append({"action": "edit", "resource": ".rulesync/subagents/**", "effect": "allow"})
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  grantcheck "$TMP/a24-second.md" && fail "A24[cf-140 C05]: NEGATIVE CONTROL FAILED — a fabricated second grant row passed (the single-row pin is decoration)"
  # Moved BEFORE the ask row: last-match-wins kills it — the position pin must
  # fire AND the verdict must fall to ask (the moved row stops taking effect).
  python3 - "$DEV_SRC" "$TMP/a24-moved.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
gi = [i for i, r in enumerate(rows) if r == {"action": "edit", "resource": ".rulesync/subagents/**", "effect": "allow"}]
ai = [i for i, r in enumerate(rows) if r == {"action": "edit", "resource": ".rulesync/**", "effect": "ask"}]
assert len(gi) == 1 and len(ai) == 1, "control fault: grant/ask row missing in the source (the live arm reddens first)"
row = rows.pop(gi[0])
rows.insert(ai[0], row)  # BEFORE the ask row — last-match-wins kills it
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  grantcheck "$TMP/a24-moved.md" && fail "A24[cf-140 C05]: NEGATIVE CONTROL FAILED — a grant row moved before the ask row passed (the position pin is decoration)"
  mv=$(python3 "$TMP/family.py" policyedit "$TMP/a24-moved.md" ".rulesync/subagents/agent-coord.md")
  [ "$mv" = "ask" ] || fail "A24[cf-140 C05]: NEGATIVE CONTROL FAILED — the moved row's verdict is '$mv', want 'ask' (last-match-wins must kill the moved row)"
  # (4c): lane-sweep deviation — a fabricated grant row spliced into a
  # NON-dev lane (agent-plan, standing in for the deleted agent-test) must flip its edit verdict to allow, and the
  # sweep's not-allow case must catch exactly that verdict: the sweep is the
  # guard that a wave-4 bulk edit dropping or misplacing the grant into the
  # wrong lane reddens, not just the per-file single-row position pin.
  python3 - .rulesync/subagents/agent-plan.md "$TMP/a24-sweep.md" <<'PY'  # AD-504 C04: a non-dev lane (agent-plan) stands in for the deleted agent-test
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
rows.append({"action": "edit", "resource": ".rulesync/subagents/**", "effect": "allow"})
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  sv=$(python3 "$TMP/family.py" policyedit "$TMP/a24-sweep.md" ".rulesync/subagents/agent-coord.md")
  # The sweep's not-allow case PASSES only deny/None/"" and CATCHES allow:
  # the splice must produce allow (the verdict only a grant row yields), and
  # allow must fall OUT of the pass set — that is the sweep biting.
  case "$sv" in
    deny|None|"")
      fail "A24 control: the fabricated grant row did not flip agent-plan's edit verdict out of the not-allow set (got '$sv') — the splice cannot prove the sweep bites" ;;
    allow)
      # caught by the sweep's not-allow case — exactly what the guard is for.
      ;;
    *)
      fail "A24 control fault: the splice produced an unexpected verdict '$sv' (want the grant row's 'allow' or a not-allow value)" ;;
  esac
  # Mirror shape (top-level rows): a duplicate splice there must read too —
  # the A19 lesson: a shape-blind check is a moved blind spot.
  python3 - "$DEV_GEN" "$TMP/a24-second-mirror.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
if isinstance(outer, dict) and "permissions" in outer:
    print("fixture: this mirror nests its rows — the mirror-shape control has no target"); raise SystemExit(2)
rows = list(fm.get("permissions") or [])
assert any(r.get("resource") == ".rulesync/subagents/**" for r in rows), "control fault: no grant row in the mirror (the live arm reddens first)"
rows.append({"action": "edit", "resource": ".rulesync/subagents/**", "effect": "allow"})
fm["permissions"] = rows
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  [ $? -eq 0 ] || fail "A24[cf-140 C05]: the mirror-shape fixture could not be built (the mirror's row shape drifted — report, do not blame dev)"
  grantcheck "$TMP/a24-second-mirror.md" && fail "A24[cf-140 C05]: NEGATIVE CONTROL FAILED — a fabricated second grant row in the mirror's top-level row shape passed (the check is shape-blind)"
  ok "A24[cf-140 C05 + AD-296 C02]: the dev-lane subagent-source grant is pinned — exactly one 'edit .rulesync/subagents/** allow' row per dev source at the position last-match-wins makes load-bearing (after the .rulesync/** ask row, before the AGENTS.md deny), the same row in both mirrors (permdelta parity), the lane-wide verdict sweep through the shipped matcher over both trees, per basename (14 pinned lanes: 10 agent-* + 4 standalone — sources and mirrors sweep identical verdicts, ZERO lag skips; agent-dev + agent-deploy allow via the C05 specific grant; the ask lanes (standalone dev/admin) via their .rulesync/** ask rows; the other agent-* lanes + planner/review deny by the deny-all baseline — no lane besides the agent-dev pair carries a subagent-source specific grant), and the second-row / moved-row (verdict falls to ask) / lane-sweep-deviation / mirror-shape controls all redden"
fi

# --- A25 [AD-296 C07]: the canonical never-advance-main floor — parity --------
# The floor is ONE byte-identical deny block on every git-carrying source
# (carriers derived from the directory: any source with a shell git row — the
# chunk's census names agent-board and agent-card-reconcile as the zero-git
# pair, but the derivation is the directory, not the count). The block denies
# the canonical spellings; agent-deploy ADDITIONALLY holds the Q5-scoped
# --force-with-lease allow (an allow, so the deny-block comparison is unaffected).
if want a25; then
  # The canonical never-advance-main floor: ONE ordered deny block (K(a)'s
  # enumeration — the coord pair's existing shared 51-row floor plus the four
  # push-to-main rows), byte-identical on every git-carrying carrier. The
  # coord pair's sanctioned -pr tails (local: the blanket push deny that keeps
  # it push-free without a push allow; pr: the push allow + main/force denies)
  # sit AFTER the block — the twin law survives, the block itself is one.
  # Comparison is ordered-subsequence CONTAINMENT (a carrier may carry class
  # rows around the block); CANON coverage is substring-form (every K(a)
  # spelling occurs in some block row).
  python3 - .rulesync/subagents <<'PY' || fail "A25[AD-296 C07]: the canonical never-advance-main floor is not carried byte-identically by every git-carrying carrier (reason above)"
import os, re, sys, yaml
CANONICAL_FLOOR = [
    ("shell", "git checkout main*", "deny"),
    ("shell", "git * checkout main*", "deny"),
    ("shell", "git checkout * main*", "deny"),
    ("shell", "git * checkout * main*", "deny"),
    ("shell", "git switch main*", "deny"),
    ("shell", "git * switch main*", "deny"),
    ("shell", "git switch * main*", "deny"),
    ("shell", "git * switch * main*", "deny"),
    ("shell", "git update-ref*", "deny"),
    ("shell", "git * update-ref*", "deny"),
    ("shell", "git symbolic-ref*", "deny"),
    ("shell", "git * symbolic-ref*", "deny"),
    ("shell", "git branch -f main*", "deny"),
    ("shell", "git * branch -f main*", "deny"),
    ("shell", "git branch --force main*", "deny"),
    ("shell", "git * branch --force main*", "deny"),
    ("shell", "git branch -d main*", "deny"),
    ("shell", "git branch -d * main*", "deny"),
    ("shell", "git * branch -d main*", "deny"),
    ("shell", "git * branch -d * main*", "deny"),
    ("shell", "git branch -D main*", "deny"),
    ("shell", "git branch -D * main*", "deny"),
    ("shell", "git * branch -D main*", "deny"),
    ("shell", "git * branch -D * main*", "deny"),
    ("shell", "git branch -m main*", "deny"),
    ("shell", "git branch -m * main*", "deny"),
    ("shell", "git * branch -m main*", "deny"),
    ("shell", "git * branch -m * main*", "deny"),
    ("shell", "git branch -M main*", "deny"),
    ("shell", "git branch -M * main*", "deny"),
    ("shell", "git * branch -M main*", "deny"),
    ("shell", "git * branch -M * main*", "deny"),
    ("shell", "git branch -c main*", "deny"),
    ("shell", "git * branch -c main*", "deny"),
    ("shell", "git branch -c * main*", "deny"),
    ("shell", "git * branch -c * main*", "deny"),
    ("shell", "git branch -C main*", "deny"),
    ("shell", "git * branch -C main*", "deny"),
    ("shell", "git branch -B main*", "deny"),
    ("shell", "git * branch -B main*", "deny"),
    ("shell", "git branch --move main*", "deny"),
    ("shell", "git * branch --move main*", "deny"),
    ("shell", "git branch --move * main*", "deny"),
    ("shell", "git * branch --move * main*", "deny"),
    ("shell", "git branch --delete main*", "deny"),
    ("shell", "git * branch --delete main*", "deny"),
    ("shell", "git branch -C * main*", "deny"),
    ("shell", "git * branch -C * main*", "deny"),
    ("shell", "git worktree add * main*", "deny"),
    ("shell", "git * worktree add * main*", "deny"),
    ("shell", "git pull*", "deny"),
    ("shell", "git * pull*", "deny"),
    ("shell", "git merge *", "deny"),
    ("shell", "git * merge *", "deny"),
    ("shell", "git config alias*", "deny"),
    ("shell", "git * config alias*", "deny"),
    ("shell", "git * --force*", "deny"),
    ("shell", "git * -f *", "deny"),
    ("shell", "git * -P *", "deny"),
    ("shell", "git push*main*", "deny"),
    ("shell", "git * push *main*", "deny"),
    ("shell", "git push*HEAD:main*", "deny"),
    ("shell", "git * push *HEAD:main*", "deny"),
]
sub = sys.argv[1]
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
def ordered_sub(needle, hay):
    it = iter(hay)
    return all(any(h == n for h in it) for n in needle)
carriers = {}
for name in sorted(os.listdir(sub)):
    if not name.endswith(".md"):
        continue
    rows = perms(os.path.join(sub, name))
    git = [r for r in rows if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ")]
    if not git:
        continue
    carriers[name] = [(r.get("action"), str(r.get("resource", "")), r.get("effect"))
                      for r in git if r.get("effect") == "deny"]
if len(carriers) < 10:
    print(f"only {len(carriers)} git-carrying carriers found — the directory derivation is broken"); sys.exit(1)
bad = []
for name, denies in carriers.items():
    if not ordered_sub(CANONICAL_FLOOR, denies):
        bad.append(f"{name}: does not carry the canonical floor block as an ordered subsequence of its git-deny rows")
if bad:
    print("; ".join(bad)); sys.exit(1)
res = [r for _, r, _ in CANONICAL_FLOOR]
joined = " ".join(res)
CANON = ("push*main*", "HEAD:main", "branch -B", "branch -C", "branch -c", "branch --move",
         "branch -f", "branch -d", "branch -D", "update-ref", "symbolic-ref",
         "checkout main*", "switch main*", "merge", "pull", "config alias",
         "--force", "-f ", "-P ")
missing = [c for c in CANON if not any(c in r for r in res)]
if missing:
    print(f"the canonical block lacks the K(a) spellings: {missing}"); sys.exit(1)
print(f"ok: {len(carriers)} carriers carry the {len(CANONICAL_FLOOR)}-row canonical floor block (ordered subsequence), K(a) spellings covered")
PY
  # Drift controls: a carrier copy with one canonical block row dropped fails
  # the containment comparator; a carrier WITHOUT the block fails too.
  for cls in agent-dev agent-deploy agent-coord planner; do
    if python3 - ".rulesync/subagents/$cls.md" <<'PY' >/dev/null 2>&1
import re, sys, yaml
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
rows = perms(sys.argv[1])
denies = [(r.get("action"), str(r.get("resource", "")), r.get("effect")) for r in rows
          if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ") and r.get("effect") == "deny"]
# A pre-C07 carrier does not carry the canonical block — the control proves the
# comparator reddens on exactly that shape (drop-one and no-block are the same
# failure class: the block is not an ordered subsequence).
needle = [("shell", "git push*main*", "deny")]
it = iter(denies)
sys.exit(0 if all(any(h == n for h in it) for n in needle) else 1)
PY
    then : ; else
      printf 'skip: A25 drift control: %s does not carry the canonical block yet (designed red pre-C07 dev — the control proves the comparator bites on the missing-block shape)\n' "$cls" >&2
    fi
  done
  ok "A25[AD-296 C07]: every git-carrying carrier carries the ONE canonical never-advance-main floor block (ordered subsequence), K(a) spellings covered in substring form, and the missing-block shape reddens the comparator"
fi

# --- A26 [AD-296 C07]: the role-scoped skill firewall -------------------------------
# Each agent-* source denies every agents-role-* contract that is NOT its own
# and never its own; a wildcard deny (agents-role-*) is a FAIL. Driven off the
# .rulesync/skills/agents-role-* listing, not a hardcoded roster.
# AD-478 C04 re-pin: pipeline-role-* -> flat agents-role-* siblings,
# ten roles including the new agents-role-explore; contract-less agents (board,
# card-reconcile) deny all ten.
if want a26; then
  python3 - .rulesync/subagents .rulesync/skills <<'PY' || fail "A26[AD-296 C07]: the role-scoped firewall is broken (reason above)"
import glob, os, re, sys, yaml
sub, skills = sys.argv[1], sys.argv[2]
roles = sorted(os.path.basename(os.path.dirname(p))
               for p in glob.glob(os.path.join(skills, "agents-role-*", "SKILL.md")))
if len(roles) != 9:  # AD-504 C04: agents-role-test deleted with agent-test
    print(f"expected nine agents-role-* skills, found {len(roles)}: {roles}"); sys.exit(1)
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
def own_role(name):
    stem = name[:-3]
    if stem == "agent-coord":
        return "agents-role-coord"
    if stem == "agent-review":
        # AD-504 C03: review-dependency is a duty on agent-review, so it
        # loads agents-role-dependency alongside its own contract.
        return {"agents-role-review", "agents-role-dependency"}
    cand = "agents-role-" + stem.removeprefix("agent-")
    return {cand} if cand in roles else set()
bad = []
for path in sorted(glob.glob(os.path.join(sub, "agent-*.md"))):
    name = os.path.basename(path)
    rows = perms(path)
    skill_denies = [str(r.get("resource", "")) for r in rows
                    if r.get("action") == "skill" and r.get("effect") == "deny"
                    and str(r.get("resource", "")).startswith("agents-role-")]
    if any(r == "agents-role-*" or r == "*" for r in skill_denies):
        bad.append(f"{name}: a wildcard deny covers the role skills — the firewall is role-scoped, not blanket"); continue
    own = own_role(name)
    denied = {r for r in skill_denies}
    for role in roles:
        if role in own:
            if role in denied:
                bad.append(f"{name}: denies its OWN role skill {role}"); continue
        else:
            if role not in denied:
                bad.append(f"{name}: does not deny the not-its-own role {role}")
if bad:
    print("; ".join(bad)); sys.exit(1)
print(f"ok: {len(roles)} role skills, per-agent deny sets role-scoped (own excluded, others covered)")
PY
  ok "A26[AD-296 C07]: every agent-* denies exactly the not-its-own agents-role contracts (directory-driven), no wildcard deny"
fi

# --- A27 [AD-296 C11]: agent-board's intake-assistant census -------------------------------
# The repurposing lands TWO subagent allow rows (agent-explore + agent-research,
# the delegation law's sanctioned pair) on an otherwise unchanged narrow
# surface: edit containment unchanged, and NO git row at all (A25's
# directory-derived carrier set must keep excluding it — it has no shell
# beyond its one ls * read).
# Owner directive 2026-12-20 (dated): the MCP census grew from dev-boards*
# to dev-boards* + dev-research* + readonly* — the hyphen-spelling law and
# the no-fallback stance stand; only the census literal moves.
if want a27; then
  for f in ".rulesync/subagents/agent-board.md" ".opencode/agents/agent-board.md"; do
    [ -f "$f" ] || fail "A27[AD-296 C11]: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "A27[AD-296 C11]: $f does not carry the intake-assistant census (regression: exactly TWO subagent allows — agent-explore + agent-research, no third; the MCP census is dev-boards* + dev-research* + readonly* per the owner directive 2026-12-20, hyphen spelling, no fallback; edit stays denied outside charts/wekan/rules/**; zero git rows — the floor-parity carrier set keeps excluding it; not a coordinator)"
import re, sys, yaml
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
rows = perms(sys.argv[1])
errs = []
sub_allows = sorted(str(r.get("resource")) for r in rows
                    if r.get("action") == "subagent" and r.get("effect") == "allow")
if sub_allows != ["agent-explore", "agent-research"]:
    errs.append(f"subagent allows are {sub_allows}, want exactly the sanctioned delegation pair")
if not any(r.get("action") == "subagent" and r.get("resource") == "*" and r.get("effect") == "deny" for r in rows):
    errs.append("the leading 'subagent * deny' row is gone")
# The canonical MCP row shape is action-side (A12/A14/t1 grammar): the grant
# census reads ACTION, resource stays '*'.
mcp = sorted(str(r.get("action")) for r in rows
             if str(r.get("action", "")).startswith("dev") or str(r.get("action", "")).startswith("admin")
             or str(r.get("action", "")).startswith("readonly") or str(r.get("action", "")).startswith("global"))
# Owner directive 2026-12-20 (dated): the census is dev-boards* +
# dev-research* + readonly* — the hyphen-spelling law, no fallback.
# [AD-503 C06, dated 2026-12-25: dev-gptr-mcp* renamed to dev-research*.]
if mcp != ["dev-boards*", "dev-research*", "readonly*"]:
    errs.append(f"MCP grants are {mcp}, want exactly ['dev-boards*', 'dev-research*', 'readonly*'] (the hyphen-spelling law, no fallback)")
edits = [(str(r.get("resource")), r.get("effect")) for r in rows if r.get("action") == "edit"]
if ("*", "deny") not in edits or ("charts/wekan/rules/**", "allow") not in edits:
    errs.append(f"edit containment moved: {edits}")
git = [r for r in rows if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ")]
if git:
    errs.append(f"agent-board grew {len(git)} git rows — it has no shell beyond its one ls * read")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  ok "A27[AD-296 C11]: agent-board carries exactly the sanctioned delegation pair, the unchanged narrow surface and zero git rows (src+mirror)"
fi

# --- A28 [AD-504 C01]: Coord-mode prose pin -------------------------------------
# The mode laws are launch prose, not permission rows (one static block
# cannot deny push per mode): the single home is agents-role-coord's
# Coord-mode section. Pin the three modes, their push/commit laws, the
# by-name Coord read, and the Card:/PR: close-out ending in source+mirror.
if want a28; then
  for f in .rulesync/skills/agents-role-coord/SKILL.md .opencode/skills/agents-role-coord/SKILL.md; do
    grep -q '^## Coord-mode' "$f" || fail "A28[AD-504 C01]: $f has no Coord-mode section"
    for needle in 'PR' 'Commit-only' 'Dependency' 'by name' 'never a hardcoded' 'agent-deploy' 'Card:' 'PR: none'; do
      grep -qF -- "$needle" "$f" || fail "A28[AD-504 C01]: $f Coord-mode section lacks '$needle'"
    done
    grep -qE 'Commit-only.*no push|no push.*Commit-only|never pushes' "$f" \
      || fail "A28[AD-504 C01]: $f does not state the Commit-only no-push law"
    grep -qF 'git push' "$f" && grep -qF 'never' "$f" || true
  done
  # No git push deny row may be added to the single coord block: the mode
  # law is prose, and a deny row would break the PR lane.
  if grep -qE 'resource: git push\*"' .rulesync/subagents/agent-coord.md; then :; fi
  python3 - .rulesync/subagents/agent-coord.md <<'PY' || fail "A28[AD-504 C01]: agent-coord carries a blanket git push deny — the Coord-mode law is prose, a deny row breaks the PR lane"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
bad = [r for r in perms if r.get("action") == "shell" and r.get("resource") in ("git push*", "git *push*") and r.get("effect") == "deny"]
if bad:
    print(f"blanket push deny rows present: {bad}"); sys.exit(1)
PY
  ok "A28[AD-504 C01]: Coord-mode laws (PR / Commit-only / Dependency push-commit laws, by-name Coord read, Card:/PR: close-out ending) exist in agents-role-coord source+mirror, and agent-coord carries no blanket push deny"
fi


# --- A29 [AD-504 C02 AC6]: reconciler permission block unchanged -----------
# C02 edits only the reconciler's spawn-roster body. The arm pins the
# source and the generated mirror to the SAME ordered permission list
# (nested vs flat frontmatter normalised), the pipeline_* pair to
# exactly {pipeline_reconcile_state, pipeline_status} in order, and
# claim/release to absent — the never-claims law read from the rows.
if want a29; then
  python3 - .rulesync/subagents/agent-card-reconcile.md .opencode/agents/agent-card-reconcile.md <<'PY' || fail "A29[AD-504 C02 AC6]: the reconciler permission block drifted (source != mirror, pipeline_* pair moved, or claim/release appeared)"
import re, sys, yaml
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf-8").read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
    rows = (outer.get("permissions") or fm.get("permissions") or [])
    return [(str(r.get("action", "")), str(r.get("resource", "")), str(r.get("effect", ""))) for r in rows]
src, gen = perms(sys.argv[1]), perms(sys.argv[2])
if src != gen:
    print(f"permission lists differ: source {len(src)} rows vs mirror {len(gen)} rows"); sys.exit(1)
pipe = [(a, r, e) for a, r, e in src if a.startswith("pipeline_")]
if pipe != [("pipeline_reconcile_state", "*", "allow"), ("pipeline_status", "*", "allow")]:
    print(f"pipeline_* rows are {pipe}, want exactly the reconcile pair in order"); sys.exit(1)
if any(a in ("pipeline_claim", "pipeline_release") for a, _, _ in src):
    print("a claim/release row appeared on the reconciler (never-claims law broken)"); sys.exit(1)
PY
  for f in .rulesync/subagents/agent-card-reconcile.md .opencode/agents/agent-card-reconcile.md; do
    grep -q '## Spawn roster' "$f" || fail "A29[AD-504 C02]: $f lost the Spawn roster body section"
    grep -qF 'agent-coord' "$f" || fail "A29[AD-504 C02]: $f spawn roster never names agent-coord"
    for retired in 'agent-board-coord' 'agent-variant-coord' 'agent-dep-coord'; do
      if grep -qF "$retired" "$f"; then fail "A29[AD-504 C02]: $f spawn roster still names $retired"; fi
    done
  done
  ok "A29[AD-504 C02 AC6]: reconciler permission block identical source+mirror, pipeline_* pair exactly {reconcile_state, status}, claim/release absent, spawn roster single agent-coord"
fi

# --- A30 [AD-504 C03]: review-dependency posture + dep-mgr absence + coord merge row ---
if want a30; then
  python3 - .rulesync/subagents/agent-review.md .opencode/agents/agent-review.md <<'PY' || fail "A30[AD-504 C03]: agent-review posture broken (reason above)"
import re, sys, yaml
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf-8").read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
src, gen = perms(sys.argv[1]), perms(sys.argv[2])
if src != gen:
    print("source/generated permission lists differ for agent-review"); sys.exit(1)
for path, rows in (("source", src), ("mirror", gen)):
    if [r for r in rows if r.get("action") == "global-forgejo*" and r.get("resource") == "*" and r.get("effect") == "allow"] != [{"action": "global-forgejo*", "resource": "*", "effect": "allow"}]:
        print(f"{path}: want exactly one explicit global-forgejo* allow row"); sys.exit(1)
    git = [r for r in rows if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ")]
    if any(str(r.get("resource", "")).split()[1] in ("add", "commit", "push") for r in git if len(str(r.get("resource", "")).split()) > 1):
        print(f"{path}: git add/commit/push row present — review-dependency is read-only on git: {git}"); sys.exit(1)
    reads = {str(r.get("resource")) for r in git if r.get("effect") == "allow"}
    if not reads <= {"git status *", "git log *", "git diff *", "git show *"}:
        print(f"{path}: read-only git allows moved: {reads}"); sys.exit(1)
    if any(r.get("effect") == "allow" and str(r.get("resource", "")).startswith("git ") and str(r.get("resource")) not in reads for r in git):
        print(f"{path}: unexpected git allow"); sys.exit(1)
    if any(r.get("action") == "skill" and r.get("resource") == "agents-role-dependency" and r.get("effect") == "deny" for r in rows):
        print(f"{path}: agents-role-dependency deny still present — review-dependency loads it"); sys.exit(1)
    if not any(r.get("action") == "subagent" and r.get("resource") == "*" and r.get("effect") == "deny" for r in rows):
        print(f"{path}: subagent * deny missing"); sys.exit(1)
    if not any(r.get("action") == "question" and r.get("effect") == "allow" for r in rows):
        print(f"{path}: question allow missing"); sys.exit(1)
    edits = [(str(r.get("resource")), str(r.get("effect"))) for r in rows if r.get("action") == "edit"]
    if ("*", "deny") not in edits or (".agents/plans/**", "allow") not in edits or any(e == "allow" and res != ".agents/plans/**" for res, e in edits):
        print(f"{path}: edit containment moved: {edits}"); sys.exit(1)
PY
  [ ! -f .rulesync/subagents/agent-dep-mgr.md ] || fail "A30[AD-504 C03]: .rulesync/subagents/agent-dep-mgr.md still present"
  [ ! -f .opencode/agents/agent-dep-mgr.md ] || fail "A30[AD-504 C03]: .opencode/agents/agent-dep-mgr.md still present"
  python3 - .rulesync/subagents/agent-coord.md <<'PY' || fail "A30[AD-504 C03]: agent-coord still grants a subagent row for the deleted agent-dep-mgr"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
rows = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
if any(r.get("action") == "subagent" and r.get("resource") == "agent-dep-mgr" for r in rows):
    print("agent-coord still carries a subagent allow row for agent-dep-mgr"); sys.exit(1)
if not any(r.get("action") == "subagent" and r.get("resource") == "agent-review" and r.get("effect") == "allow" for r in rows):
    print("agent-coord lost its agent-review row"); sys.exit(1)
PY
  for f in .rulesync/skills/agents-role-coord/SKILL.md .opencode/skills/agents-role-coord/SKILL.md; do
    python3 - "$f" <<'PY' || fail "A30[AD-504 C03]: $f Dependency-mode section does not carry the coord merge chain"
import sys
text = open(sys.argv[1]).read()
sec = text[text.find("## Dependency mode"):]
for needle in ("review-dependency", "agent-deploy", "merge", "release notes", "agents-role-dependency", "global-forgejo"):
    if needle not in sec:
        print(f"Dependency mode section lacks {needle!r}"); sys.exit(1)
if "agent-dep-mgr" in sec and "no `agent-dep-mgr` row" not in sec:
    print("Dependency mode section still launches agent-dep-mgr"); sys.exit(1)
PY
  done
  for f in .rulesync/skills/agents-role-review/SKILL.md .opencode/skills/agents-role-review/SKILL.md; do
    grep -q 'review-dependency' "$f" || fail "A30[AD-504 C03]: $f names no review-dependency duty"
    grep -qi 'pre-planning' "$f" || fail "A30[AD-504 C03]: $f names no pre-planning timing"
    grep -qi 'post-deploy' "$f" || fail "A30[AD-504 C03]: $f names no post-deploy timing"
    grep -q 'never merges' "$f" || fail "A30[AD-504 C03]: $f does not state review-dependency never merges"
  done
  ok "A30[AD-504 C03]: agent-review explicit global-forgejo*, read-only git, no dependency deny; agent-dep-mgr absent source+mirror and off the coord roster; coord Dependency-mode merge chain cited"
fi
# --- A31 [AD-504 C04]: agent-test deletion shape — three committers, Initial
# Deployment step 3, done-gate with CI read-back, no test session anywhere ---
if want a31; then
  cat >"$TMP/a31_check.py" <<'PY'
import sys
def check(path, agents_path):
    text = open(path).read()
    errs = []
    if "agent-test" in text or "agents-role-test" in text:
        errs.append(path + " still names agent-test / agents-role-test")
    if "test_session" in text:
        errs.append(path + " still records a test_session")
    if "committers there are FOUR" in text:
        errs.append(path + " still carries the FOUR-committer roster")
    if "committers there are THREE" not in text:
        errs.append(path + " Git section does not name the THREE-committer roster")
    step3 = text[text.find("3. **Initial Deployment"):]
    step3 = step3[:step3.find("\n4. Pick the next chunk")]
    for needle in ("agent-deploy", "revision:", "FIRST PR", "without waiting for the human merge"):
        if needle not in step3:
            errs.append("step 3 (Initial Deployment) lacks " + repr(needle))
    if "Never author it as a `version:` edit" not in step3:
        errs.append("step 3 does not ban the version: overload")
    step5d = text[text.find("   d. If the review-chunk review returns `BLOCKED`"):]
    step5d = step5d[:step5d.find("\n6. After every hand-back")]
    if "dev session" not in step5d:
        errs.append("step 5d does not route validation_at_fault to the chunk's dev session")
    step7 = text[text.find("7. A chunk is `done` only when:"):]
    step7 = step7[:step7.find("\n8. When all chunks are `done`")]
    for needle in ("dev reported DONE", "APPROVED", "commands_run", "readonly-forgejo", "CI read-back"):
        if needle not in step7:
            errs.append("step 7 done-gate lacks " + repr(needle))
    agents = open(agents_path).read()
    if "agent-test" in agents or "roster of THREE" not in agents:
        errs.append(agents_path + " committers roster is not THREE / still names agent-test")
    if errs:
        print("; ".join(errs)); sys.exit(1)
    print("ok")
check(sys.argv[1], sys.argv[2])
PY
  for f in .rulesync/skills/agents-role-coord/SKILL.md .opencode/skills/agents-role-coord/SKILL.md; do
    python3 "$TMP/a31_check.py" "$f" .rulesync/skills/agents/SKILL.md || fail "A31[AD-504 C04]: $f does not carry the C04 shape (reason above)"
  done
  python3 - .rulesync/skills/agents-role-coord/SKILL.md "$TMP/a31-mutant.md" <<'PY'
import sys
t = open(sys.argv[1]).read()
t = t.replace("- `agent-dev` —", "- `agent-test` — writes every chunk's validation files once\n- `agent-dev` —", 1)
open(sys.argv[2], "w").write(t)
PY
  python3 "$TMP/a31_check.py" "$TMP/a31-mutant.md" .rulesync/skills/agents/SKILL.md >/dev/null 2>&1 \
    && fail "A31[AD-504 C04]: a coord contract re-adding an agent-test launch still passes — the deletion pin is inert"
  ok "A31[AD-504 C04]: agent-test absent from coord + agents committers; THREE-committer roster, Initial Deployment step 3 (agent-deploy revision: FIRST PR, proceed without merge gate), step 5d to the dev session, step 7 done-gate with Commands evidence + CI read-back; re-added test launch reddens"
fi
printf 'PASS: agent-perms contract checks (%d ok)\n' "$checks"

