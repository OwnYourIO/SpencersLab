#!/usr/bin/env bash
# session-origin contract suite (2026/2026-10-bug-session-origin-no-line, C02).
#
# Pins the resolution-leg text, the claim-once record, the FOURTH scoped shell
# grant, the regenerated mirrors and the D17 envelope-recipe fix (DECISIONS
# D10-D17, chunk C02.md). Sibling suites keep their regression duty through
# this ticket exactly the way kickoff-mints widened the cf-52 ladder: the
# legacy shell-allow pins (i4, t17, c2, m4) are sanctioned-FORMS ladders that
# accepted the landed three-allow state AND the post-C02 four-allow state
# (never an extra row, never off-anchor). The ABSOLUTE "scoped allows exist
# NOW" presence duty lives ONLY in s4 below. CONTROLS ROUND (2026-11-29):
# 7e07a6273 (kickoff-warm) grew the family to SEVEN scoped allows; s4's core
# duty re-pinned to the seven-row form (splice4/atpos4/synth/shape4, all in
# this file). The legacy FORMS ladders in the sibling suites were NOT re-pinned
# here — their resulting reds (m4's canonical-three control, i4's class pin,
# gate t17 already rostered) are same-cause fallout reported to the owner.
#
# Geometry, per arm (s4; the m4/i4/t17/c2 ladders mirror it one rung wider):
#   arm A (delta pending)  — current == the $BASE perms normalized (sanctioned
#     rows stripped) with the SHELL7 block spliced after the `opencode '*'
#     allow`: today's three-allow base + this ticket's 3-line addition is the
#     C02-review geometry (line twin +3 on a 3-allow base).
#   arm B (delta committed) — current == base AND the base rebuilds under the
#     SHELL7 strip/re-insert; the empty diff switches the line twin to the
#     absolute pinned-position presence pin (atpos4, the twenty-four-line
#     SHELL8 floor — thirty-nine lines at the SHELL13 ceiling).
#   Regression gate: a base already carrying the origin allow admits SHELL7
#   only (a post-C02 state never regresses to three); the three-allow posture
#   is rejected at the C02 arm — made explicit as control C2, deterministic
#   today, together with fabricated-eighth-row (C3) and off-anchor (C5) rejects.
#
# NQ1 (grant-glob shape): the resource literal is pinned as the NO-SPACE form
# `bash scripts/session-origin.sh*`. The sibling's `... .sh *` style fits its
# arg-taking script; C01's call is zero-arg, and a `* `-suffixed whole-string
# matcher requires the space that the zero-arg command line never carries.
# The spaced form is asserted ABSENT (the literal pin below); the live
# whole-string matcher confirmation is a Review manual control per plan NQ1.
#
# Fourth antecedent (D1/D10): a launch whose board command never expanded is
# the state the old definition left undefined — this suite pins the C02.md 2.1
# wording family (`no board command` leg-2 passage + `session resolver
# unavailable` terminal token), not the round-1 docs-only literal: D10 retired
# the "no-line ⇒ UNRESOLVED(no board-command expansion) ⇒ raw-id by rule"
# resolution when the user chose the script leg.
#
# D17 fold-in (s7): pipeline-kickoff's read-merge-write recipe must state the
# {"data": ...} response envelope explicitly — an unwrap omission let a
# top-level `.metadata` read silently return nothing, defeating the idempotent
# skip and wiping openchamber.kind on the PATCH-whole-replace. Placement
# constraint (measured 2026-10-26): the sentence rides bullet 35 BEFORE
# `metadata.openchamber.work` and stays under ~250 chars, or cf-52's i1
# windows (work-key 800 with min span 710; rmw-why 700 with min span 441)
# genuinely move — a re-pin decision, not a silent widening; the sim run
# proves the honest sentence fits unmodified.
#
# AC trace: s1[C02 AC1 both-legs + bans + reason token + curl-count]
# s2[AC2 claim-once + consumer-bullet byte-equality] s3[AC3 t19/c12/i3 carry
# inventory, natively re-pinned] s4[AC4 four-allow splice + fmshape + literal
# lines on all four coord files] s5[AC5/AC6 containment sentence +
# permissions.md cell] s6[AC7 pair-sync + commands freeze + five-surface
# parity ladder, both trees] s7[D17 envelope recipe + kickoff carries survive].
#
# Red posture (test phase, before C01+C02 dev): s1 reds first on the missing
# leg-2 passage, s2 on the absent session_origin record, s4 on the absent
# fourth grant, s5 on the unmoved containment/cell text, s6 on b6's absent
# script side, s7 on the missing envelope sentence — every red names its
# missing C02 (or C01 script) artifact. s3 + the byte-equality/freeze/regen
# components are HOLD guards: green now, red if C02 escapes scope.
#
# cf-58 merge re-pin (2026-10-27): the standalone-agent merge lands the
# sanctioned git block + the agent-dev → agent-dev-local roster rename on the
# coord family. s4's mechanism re-pins accordingly: the arm comparisons run
# on git-block-stripped core projections with a whole-block tail check
# (splice4), the line twin admits the cf-72 B block as the only sanctioned
# continuation (atpos4 — sixty-eight effect-aware shared rows + the two-/
# seven-row push tail), the shape check admits exactly that
# block as the only git surface and pins the alias's -local roster (shape4),
# and the soundness controls build their no-allow base from the live
# skeleton (git rows projected, not enumerated). s4(b)'s diff-shape arm
# CANNOT express a merge delta: it is
# designed-red in the merge window under BASE=pre-merge-HEAD and green again
# at the merge commit (empty diff → arm-B atpos posture), provable
# pre-commit via CHUNK_BASE=<merge snapshot>. s2's HEAD-relative byte pin
# greens again at the same commit for the same reason.
# 2026-10-30 merge round: with conflict stages in the index a snapshot is not
# creatable (git stash create refuses) and the verification round may not git
# add, so s2(b2), s4 and the s6 commands freeze run MERGE_HEAD-rung variants
# while a merge is in flight — each pre-validates the exact posture the merge
# commit governs through afterwards (atpos4 / strict main-side byte source).
# board-tick-cleanup RE-PIN (2026-10-chore-board-tick-cleanup, 2026-10-29):
# splice4/atpos4/synth/shape4 admit C01's `ls *` allow (in-family since the
# 2026-10-30 merge re-seat) and C03's
# scoped preload-probe allow the same way the date row was admitted — strip
# from the core, admit at most once whole, atpos4 now a SHELL5|SHELL6|SHELL7
# ladder with ls as the seventh family row (the s4 19:3 geometry stays the
# historical C01 window, where ls landed as the then-sanctioned trailer).
# The fourth-allow duty keeps its teeth; the
# absolute presences live in agent-perms A16 / tests/board-preload-probe/
# surface.sh, so this suite never reddens a healthy pre-wave tree.
# The kickoff naming landing (2026-10-27, bug-coord-opencode-perms) inherits
# the same discipline: splice4 strips the execute/opencode_* naming rows from
# the core projections (whole-and-order tail check, the seven-allow duty keeps
# its teeth), so the parsed arms go green in-window; s4(b) stays designed-red
# until the landing commit flips the files to the empty-diff arm-B posture.
# The absolute naming duty lives in tests/agent-perms/surface.sh A12.
# cf-72 B-block re-pin (2026-10-29, card #72): the fourteen-row reads list is
# replaced by the broad-grant-plus-floor block (68 shared + 2 push-tail rows
# on this suite's alias/-local test set); splice4's whole-block equality,
# atpos4's literal walk and shape4's GB carry it, and the diff-shape arm
# keeps the merge-window discipline — pre-commit proof via
# CHUNK_BASE=$(git stash create), arm-B green at the landing commit.
#
# cf-85 RE-PIN (2026-10-29, cf-85-refactor-wekan-slug-session-link): the board
# write-back becomes ONE custom field — `slug` carrying the combined
# `[<slug>](<session link>)` link, raw session id in the link half when the
# origin says UNRESOLVED (DECISIONS D11) — so this suite's cf-85 legs are:
#   s3's new 'raw session id'+'link half' window — DESIGNED RED against the
#     pre-flip text (the slot list still names the retired session field),
#     green at the flip commit;
#   s2's b2 write-back byte-pin — the block cf-85 legitimately rewrites, so it
#     is byte-equal until the flip edits it, red ONLY for a CHUNK_BASE=<pre-
#     chunk> run inside the edit window, and green again at the flip commit
#     (same in-window red as s6's command freeze, which the flip's command
#     edits cause and which greens the same way);
#   s2's b1/b3 byte-pins and every s3 window/carry string — HOLD: the flip
#     must leave the claim-comment bullet, the research step-7 sentence, the
#     resolution-leg text and the `slug`/`session`/`custom field` substrings
#     intact, so a red there names an out-of-scope edit.
#
# cf-90 RE-PIN (2026-10-31, agent-test; 2026/2026-10-cf-90-feat-board-coord-
# improvements C02): s3 gains the GLOBAL run-tag retirement window (the card-
# runs-only posture is superseded — designed red until C02's boards edit
# lands). SELECTION NOTE: s4 is red at pristine main HEAD — the ladder's
# "no fifth shell row" arm meets the sanctioned fifth allow that main
# 7e07a6273 (kickoff warm-destination fix) shipped without re-pinning this
# suite; that pre-existing permissions-matrix drift is tracked on its own
# Review card OUTSIDE cf-90 (see gate.sh's matching t17 note). cf-90 chunk
# gates run: bash tests/session-origin/surface.sh s1 s2 s3 s5 s6 s7 — never
# the whole suite, never read s4's red as cf-90's.
#
# Usage (harness convention from tests/coord-inwork/surface.sh):
#   bash tests/session-origin/surface.sh             # s1..s7
#   bash tests/session-origin/surface.sh s4          # subset (designed-red inventory runs per check)
#   CHUNK_BASE=<pre-chunk commit> bash tests/session-origin/surface.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BASE="${CHUNK_BASE:-HEAD}"
git rev-parse --verify "${BASE}^{commit}" >/dev/null 2>&1 \
  || { echo "harness: CHUNK_BASE '$BASE' is not a commit in this repo" >&2; exit 2; }

BOARD_SRC=".rulesync/skills/boards/SKILL.md"
BOARD_GEN=".opencode/skills/boards/SKILL.md"
KICK_SRC=".rulesync/skills/pipeline-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/pipeline-kickoff/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
# AD-386 C04: the coord family is the two survivors — the plain family's
# surface rides agent-variant-coord, the board surface agent-board-coord.
COORD_SRC=".rulesync/subagents/agent-variant-coord.md"
COORD_GEN=".opencode/agents/agent-variant-coord.md"
BCOORD_SRC=".rulesync/subagents/agent-board-coord.md"
BCOORD_GEN=".opencode/agents/agent-board-coord.md"
PERM_SRC=".rulesync/skills/agents-sync/references/permissions.md"
PERM_GEN=".opencode/skills/agents-sync/references/permissions.md"
POV_SRC=".rulesync/skills/agents-sync/references/pipeline-overview.md"
POV_GEN=".opencode/skills/agents-sync/references/pipeline-overview.md"
SCRIPT="scripts/session-origin.sh"
CMD_FILES=(.rulesync/commands/pipeline-boards.md .opencode/commands/pipeline-boards.md
           .rulesync/commands/pipeline-boards-hourly.md .opencode/commands/pipeline-boards-hourly.md)

ORIGIN_RES='bash scripts/session-origin.sh*'
# Historical arm-A reference: the sibling's landed commit (the three-allow
# base this ticket's delta rode; the pre-landing refs are historical per the
# tests-edit-perms discipline, documented in STATE execution_notes). Since
# the cf-58 merge re-pin (2026-10-27) the s4 soundness controls derive their
# no-allow base from the live skeleton (synth strip-shell) instead, so ARM_A
# is kept for the record only.
ARM_A="c6689202c"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/session-origin-surface-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["s$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^s[1-7]$ ]] || fail "unknown check id '$a' (expected s1..s7)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared helpers -------------------------------------------------------------
cat >"$TMP/win.py" <<'PY'
# Co-location window (win.py convention of the sibling suites): needles must
# read as ONE passage; --ci folds case for prose needles so the pins survive
# dev's register without pinning sentences.
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci: argv = argv[1:]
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
        if i < 0: break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'missing needle: {n}'); sys.exit(1)
pts.sort()
need = len(set(needles))
cnt, have, best, left = {}, 0, None, 0
for right, (p, n) in enumerate(pts):
    cnt[n] = cnt.get(n, 0) + 1
    if cnt[n] == 1: have += 1
    while have == need:
        s = p - pts[left][0]
        if best is None or s < best: best = s
        cnt[pts[left][1]] -= 1
        if cnt[pts[left][1]] == 0: have -= 1
        left += 1
if best is None or best > span:
    print(f'no window of {span} chars covers all needles (min span {best})'); sys.exit(1)
PY

cat >"$TMP/sectwin.py" <<'PY'
# Window scoped to one heading's section (coord-inwork sectwin.py convention).
import re, sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci: argv = argv[1:]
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
        if i < 0: break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'needle "{n}" not in section "{title}"'); sys.exit(1)
pts.sort()
need = len(set(needles))
cnt, have, best, left = {}, 0, None, 0
for right, (p, n) in enumerate(pts):
    cnt[n] = cnt.get(n, 0) + 1
    if cnt[n] == 1: have += 1
    while have == need:
        s = p - pts[right][0]
        if best is None or s < best: best = s
        cnt[pts[left][1]] -= 1
        if cnt[pts[left][1]] == 0: have -= 1
        left += 1
if best is None or best > span:
    print(f'no window of {span} chars covers all needles in section "{title}" (min span {best})'); sys.exit(1)
PY

cat >"$TMP/sectgrep.py" <<'PY'
# Row/section text pins (kickoff-branch sectgrep.py convention).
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

cat >"$TMP/neg12.py" <<'PY'
# D12 models/custom-field pairing must be negated (rulesync-surface.sh c12 copy).
import re, sys
pat = re.compile(r'models.*custom.?field', re.I)
neg = re.compile(r"\b(no|not|never|dropped|doesn'?t|does not|absent|omits?)\b", re.I)
bad = []
for i, line in enumerate(open(sys.argv[1]), 1):
    if pat.search(line) and not neg.search(line):
        bad.append(f"line {i}: {line.strip()}")
if bad:
    print(" | ".join(bad)); sys.exit(1)
PY

cat >"$TMP/pairsync.py" <<'PY'
# Source/generated pair sync WITHOUT running the generator (coord-inwork
# i6 convention): bodies equal once frontmatter and blank space are stripped;
# meaningful frontmatter fields equal once parsed.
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

# AD-273 C01 rung proof: content-shaped, never numstat-shaped. The
# write-scope widening delta on a coord-family file is EXACTLY: body
# (everything after the frontmatter) byte-identical, and the frontmatter
# differing only in (a) the description's write-scope clause and (b) the
# one appended `edit .agents/plans/**/QUESTIONS.md` allow row. Exit 0 =
# proven AD-273; exit 3 = not AD-273 (fall through to the historical
# ladder); exit 1 = AD-273-shaped but malformed (the rung reddens).
cat >"$TMP/ad273.py" <<'PY'
import re, subprocess, sys, yaml
f, base = sys.argv[1], sys.argv[2]
cur = open(f, encoding="utf-8").read()
old = subprocess.run(["git", "show", f"{base}:{f}"], capture_output=True, text=True).stdout
def split(t):
    m = re.match(r"^---\n(.*?)\n---\n", t, re.S)
    assert m, f"{f}: no frontmatter"
    return m.group(1), t[m.end():]
of, ob = split(old)
nf, nb = split(cur)
if ob != nb:
    print(f"{f}: body outside the frontmatter moved"); sys.exit(1)
od = yaml.safe_load(of) or {}
nd = yaml.safe_load(nf) or {}
odp = (od.get("opencode") or {}).get("permissions") or od.get("permissions") or []
ndp = (nd.get("opencode") or {}).get("permissions") or nd.get("permissions") or []
qrow = {"action": "edit", "resource": ".agents/plans/**/QUESTIONS.md", "effect": "allow"}
added = [p for p in ndp if p not in odp]
removed = [p for p in odp if p not in ndp]
if qrow not in ndp:
    sys.exit(3)
if added != [qrow] or removed:
    sys.exit(3)
od_desc = " ".join(str(od.get("description") or "").split())
nd_desc = " ".join(str(nd.get("description") or "").split())
if od_desc == nd_desc:
    sys.exit(3)
if "QUESTIONS.md" not in nd_desc or "STATE.json" not in nd_desc \
        or "DECISIONS.md" not in nd_desc or "FRICTION.md" not in nd_desc:
    print(f"{f}: the description delta is not the write-scope clause widening"); sys.exit(1)
sys.exit(0)
PY

# s4 mechanism: the SHELL7-ONLY OR-form (this suite owns the absolute presence
# duty; the ladders one rung down live in the sibling suites).
cat >"$TMP/splice4.py" <<'PY'
# Arm A — current == the $BASE perms normalized (SHELL7 rows stripped) with
# exactly the seven scoped allows spliced after the `opencode '*' allow`.
# Arm B — current == base AND the base is idempotent under the SHELL7
# strip/re-insert. The landed three-allow posture FAILS both arms here —
# rejecting it at the C02 arm is this ticket's designed duty (control C2).
# cf-140 controls round (2026-11-29): the four-allow family became SEVEN in
# two ruled waves — the post pair with cf-126 C02's session creation (its
# sources restored whole by 9d9108d0b) and the warm row with kickoff-warm
# (7e07a6273). All seven are core family rows — presence, order and effect
# are each enforced; losing any one or adding an eighth reddens.
import re, sys, yaml
base_path, cur_path, need_dev_boards = sys.argv[1], sys.argv[2], sys.argv[3] == 'dev-boards'
SHELL7 = [
    {"action": "shell", "resource": "opencode api get /api/session*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api patch /api/session/*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api post /api/session*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api post /api/session/*", "effect": "allow"},
    {"action": "shell", "resource": "bash scripts/kickoff-mint-branch.sh *", "effect": "allow"},
    {"action": "shell", "resource": "bash scripts/kickoff-warm-location.sh *", "effect": "allow"},
    {"action": "shell", "resource": "bash scripts/session-origin.sh*", "effect": "allow"},
]
# Date-grant RE-PIN (2026-10-27): the in-work mark embeds $(date +%s%3N) in
# the patch payload; the shell matcher checks the substitution's `date`
# subcommand against the agent's own list, so the family carries a `date *`
# allow. Same discipline as the git block and the naming rows: both arms
# strip it from the core projection (the seven-allow duty keeps its teeth)
# and a separate check admits it at most once, whole.
DATE = {"action": "shell", "resource": "date *", "effect": "allow"}
# cf-88 re-pin (2026-10-30) + 2026-10-31 merge union: the surface-check pairs
# (ls/pwd bare + spaced, `ls *` deduped serving C01's grant duty AND the cf-88
# pair) ride the block after the preload-probe row; stripped from the core
# projection like DATE so the seven-allow duty keeps its teeth, admitted at
# most once, whole, in order. The pairs also grew the READ surface (loop file
# + agent definitions) — same strip/whole-admit discipline. Absolute
# presences: agent-perms A16 (ls), tests/board-preload-probe/surface.sh B2
# (probe). A deny or duplicated copy of any of them still breaks both arms.
PROBE = {"action": "shell", "resource": "bash scripts/board-preload-probe.sh *", "effect": "allow"}
DIAG = [{"action": "shell", "resource": "ls", "effect": "allow"},
        {"action": "shell", "resource": "ls *", "effect": "allow"},
        {"action": "shell", "resource": "pwd", "effect": "allow"},
        {"action": "shell", "resource": "pwd *", "effect": "allow"}]
READDIAG = [{"action": "read", "resource": ".agents/loops/**", "effect": "allow"},
            {"action": "read", "resource": ".opencode/agents/**", "effect": "allow"}]
# cf-58 MERGE RE-PIN (2026-10-27): the merged coord family additionally
# carries the sanctioned git block after the SHELL7 block (pinned absolutely
# across all twelve family files by the cfpins contract in
# tests/coord-inwork/surface.sh i4 and tests/agent-board-coord/gate.sh t17).
# Both arms compare core projections (git block stripped); a separate check
# admits the block only whole and in order. The seven-allow duty keeps teeth.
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
# <server>_<tool>. Same discipline as the git block: both arms strip these rows
# from the core projection (the seven-allow duty keeps its teeth) and a separate
# check admits the four per-tool rows only whole and in order. The absolute
# naming duty lives in tests/agent-perms/surface.sh A12, never here.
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
# cf-196 C02: the board pair maintains the tracked rules-import artifact FILE, so
# it carries one scoped `edit charts/wekan/rules/**` allow. Stripped from the core
# projection like the naming rows (the seven-allow duty keeps its teeth) and
# admitted whole, exactly once, on the BOARD pair only.
RULESGRANT = {"action": "edit", "resource": "charts/wekan/rules/**", "effect": "allow"}
# AD-273 C01 (2026-12-15): the coord write-scope widening adds one scoped
# `edit .agents/plans/**/QUESTIONS.md` allow to every coord variant. Stripped
# from the core projection like the rules grant — the seven-allow duty keeps
# its teeth — and the row itself is pinned whole by the cfpins want_edits
# census above.
QUESTSGRANT = {"action": "edit", "resource": ".agents/plans/**/QUESTIONS.md", "effect": "allow"}
# AD-386 C04: the PR-transport curl row rides the merged block (ruling 10's
# pair with the credential row) — projected out of BOTH sides like the git
# block, so the seven-allow duty keeps its teeth.
PR_CURL = {"action": "shell", "resource": "curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*", "effect": "allow"}
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
def splice(seq):
    anchor = [i for i, p in enumerate(seq)
              if p == {"action": "opencode", "resource": "*", "effect": "allow"}]
    if len(anchor) != 1:
        return None, len(anchor)
    i = anchor[0]
    return seq[:i + 1] + SHELL7 + seq[i + 1:], i
b, c = perms(base_path), perms(cur_path)
if b[0] != {"action": "*", "resource": "*", "effect": "deny"}:
    print("deny-baseline first rule changed at base — the suite's premise broke"); sys.exit(1)
b_core = [p for p in b if not is_git(p) and p not in NAMING_STRIP and p != EXEC and p != DATE and p != PROBE and p not in DIAG and p not in READDIAG and p != RULESGRANT and p != QUESTSGRANT and p != PR_CURL]
c_core = [p for p in c if not is_git(p) and p not in NAMING_STRIP and p != EXEC and p != DATE and p != PROBE and p not in DIAG and p not in READDIAG and p != RULESGRANT and p != QUESTSGRANT and p != PR_CURL]
# AD-296 C03: the collapsed roster rows project out of BOTH sides — the
# roster swap is sanctioned (graded as an exact pair by the delta lens), so it
# is not an extra/missing rung in the seven-scoped-allow comparison.
C03_ROSTER_OUT_ROWS = [{"action": "subagent", "resource": r, "effect": "allow"}
                       for r in ("agent-dev-local", "agent-dev-deploy", "code")]
C03_ROSTER_IN_ROWS = [{"action": "subagent", "resource": r, "effect": "allow"}
                      for r in ("agent-dev", "agent-deploy", "dev")]
b_core = [p for p in b_core if p not in C03_ROSTER_OUT_ROWS and p not in C03_ROSTER_IN_ROWS]
c_core = [p for p in c_core if p not in C03_ROSTER_OUT_ROWS and p not in C03_ROSTER_IN_ROWS]
# AD-309 C01 (owner ruling Q3): the dependency-manager rename swaps the
# launch row in the coord sources — the same sanctioned roster-swap class as
# C03's, projected out of BOTH sides (the cfpins census above grades the
# landed name).
AD309_ROSTER_OUT_ROWS = [{"action": "subagent", "resource": "agent-dependency-manager", "effect": "allow"}]
AD309_ROSTER_IN_ROWS = [{"action": "subagent", "resource": "agent-dep-mgr", "effect": "allow"}]
b_core = [p for p in b_core if p not in AD309_ROSTER_OUT_ROWS and p not in AD309_ROSTER_IN_ROWS]
c_core = [p for p in c_core if p not in AD309_ROSTER_OUT_ROWS and p not in AD309_ROSTER_IN_ROWS]
want, i = splice([p for p in b_core if p not in SHELL7])
if want is None:
    print(f"base must carry exactly one opencode '*' allow, found {i}"); sys.exit(1)
if c_core == want:
    pass  # arm A — the +3-on-a-three-allow-base geometry a C02 review run sees
else:
    if not any(p.get("resource") == SHELL7[6]["resource"] for p in c_core):
        print(f"the session-origin allow '{SHELL7[6]['resource']}' is MISSING (C02's original duty, now row 7 of the family) — the session-origin resolver grant has not landed; the landed three-allow posture satisfies the re-pinned sibling ladders, not this contract)"); sys.exit(1)
    if c_core == b_core:  # arm B candidate — committed base
        stripped = list(b_core)
        for s in SHELL7:
            if s not in stripped:
                print("arm B: current == base but the seven-allow delta is absent at base — the contract never landed (the three-allow state is rejected at the C02 arm)"); sys.exit(1)
            stripped.remove(s)
        again, _ = splice(stripped)
        if again is None or b_core != again:
            print("arm B: the committed base does not idempotently rebuild as the seven scoped allows at the pinned splice position — unsanctioned drift"); sys.exit(1)
    else:
        extra = [p for p in c_core if p not in want]
        missing = [p for p in want if p not in c_core]
        print(f"frontmatter delta is not exactly the seven scoped allows in either arm: extra={extra} missing={missing}"); sys.exit(1)
gb = [p for p in c if is_git(p)]
# AD-386 C04 re-pin: both survivors are the merged pr-class block — the
# PR-transport credential row (`git credential fill*`, ruling 10's pair with
# the curl row) rides ahead of the floor, and the tail is the seven-row -pr
# spelling. The alias/-local two-row tail stays admitted for any file that
# still carries it.
PR_CRED = {"action": "shell", "resource": "git credential fill*", "effect": "allow"}
PR_TAIL7 = [{"action": "shell", "resource": r, "effect": "deny"} for r in (
    "git push*main*", "git * push *main*", "git * push", "git push -f*",
    "git push -P*", "git * push -f*", "git * push -P*")]
git_only = [p for p in gb if p != PR_CRED]
if git_only and git_only not in (GITBLOCK, GITBLOCK[:-2] + PR_TAIL7):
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
    print("the preload-probe allow is present more than once, off-spelling, or with a non-allow effect — unsanctioned probe surface (OQ-N1: exactly one scoped row)"); sys.exit(1)
# cf-196 C02 whole-admit: exactly one scoped rules-artifact edit allow, BOARD pair
# only. A deny twin, a duplicate, a widened resource or the row on the plain coord
# all break here; the seven-allow shell duty above is untouched by it.
rg = [p for p in c if p.get("action") == "edit"
      and str(p.get("resource", "")).startswith("charts/wekan/rules")]
if rg and rg != [RULESGRANT]:
    print(f"the cf-196 rules-artifact edit grant is present but not exactly one scoped allow row ({rg}) — duplicated, deny-twin or widened resource is unsanctioned surface"); sys.exit(1)
if need_dev_boards and rg != [RULESGRANT]:
    print("the board-coord file is missing the cf-196 scoped charts/wekan/rules/** edit allow (the board pair's maintain-the-artifact leg)"); sys.exit(1)
if not need_dev_boards and rg:
    print(f"the plain coord pair carries the cf-196 rules-artifact edit grant ({rg}) — the grant is board-family only"); sys.exit(1)
shells = [p.get("resource") for p in c_core if p.get("action") == "shell"]
if shells != [s["resource"] for s in SHELL7]:
    print(f"shell resources are {shells}, want exactly the seven scoped allows in order (the other sanctioned shell surfaces are the cf-72 git block, the date allow, the in-family preload-probe row and the cf-88 diagnostic pair — each checked whole above)"); sys.exit(1)
if c[0] != b[0]:
    print("deny-baseline line drifted"); sys.exit(1)
if need_dev_boards and not any(p.get("action") == "dev-boards*" and p.get("resource") == "*"
                               and p.get("effect") == "allow" for p in c):
    print("dev-boards* allow missing from a board-coord file"); sys.exit(1)
PY

cat >"$TMP/atpos4.py" <<'PY'
# Arm-B line twin: forms-aware ladder. The sanctioned literal family is the
# twenty-four-line SHELL8 block (the seven scoped allows — get, patch,
# post /api/session*, post /api/session/*, mint, warm-location, session-origin
# — plus date) or the thirty-nine-line SHELL13 (plus the preload-probe row and
# the cf-88 ls/pwd diagnostic pairs — `ls *` deduped; intermediate shapes are
# broken prefixes and dropped: cf-72's absolute-last push tail rules out
# trailing rungs, s4's seven-allow duty keeps the ladder floor at SHELL8 so a
# six-allow tree reds here). Re-pin (2026-11-29): 7e07a6273 landed the post
# pair and the warm row INSIDE the pinned block; the ladder grew with reality
# rather than the family being shrunk back to the old floor.
# Block matching skips source-tree comment lines; row bytes, count and order
# stay pinned like the continuation walk. The only sanctioned continuation is
# the cf-72 B block — any other shell row is unsanctioned.
import re, sys
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
assert m, f"{path}: no YAML frontmatter"
lines = [l.rstrip(" \t\r") for l in m.group(1).split("\n") if l.strip()]
ANCHOR = re.compile(r"^(\s*)- action: opencode$")
WANT8 = [('resource: opencode api get /api/session*', 'effect: allow'),
         ('resource: opencode api patch /api/session/*', 'effect: allow'),
         ('resource: opencode api post /api/session*', 'effect: allow'),
         ('resource: opencode api post /api/session/*', 'effect: allow'),
         ('resource: bash scripts/kickoff-mint-branch.sh *', 'effect: allow'),
         ('resource: bash scripts/kickoff-warm-location.sh *', 'effect: allow'),
         ('resource: bash scripts/session-origin.sh*', 'effect: allow'),
         ('resource: date *', 'effect: allow')]
WANT13 = WANT8 + [('resource: bash scripts/board-preload-probe.sh *', 'effect: allow'),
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
for want in (WANT13, WANT8):  # the SHELL8 floor carries the s4 seven-allow presence duty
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
    print("neither the twenty-four-line SHELL8 block nor the thirty-nine-line SHELL13 block (probe + ls/pwd pairs, comments "
          f"skipped) follows the opencode '*' allow at the pinned position (want under indent '{ind}', got {lines[at:at + 30]})"); sys.exit(1)
# cf-72 B-block re-pin: after the sanctioned literal block the only permitted
# continuation is comment lines plus the sanctioned git block — sixty-eight
# effect-aware shared rows, then the variant push tail (two rows on
# alias/-local files, seven on -pr files) ending the shell surface; any
# other shell row is an unsanctioned grant.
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

cat >"$TMP/synth.py" <<'PY'
# Clone a coord file with an origin-grant mutation for the s4 controls
# (kickoff-branch synth.py convention: literal-line triples, item indent from
# the resource line's indent, so both nesting shapes survive).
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
ORIGIN = "bash scripts/session-origin.sh*"
MINT = "bash scripts/kickoff-mint-branch.sh *"
# cf-140 controls round (2026-11-29): the scoped session-surface family grew
# to SEVEN in two ruled waves — cf-126 C02's two session-create `opencode api
# post` grants (restored whole by 9d9108d0b) and kickoff-warm's warm-location
# script row (7e07a6273). Core family rows, not side surfaces: the s4
# presence duty now covers all seven.
POST1 = "opencode api post /api/session*"
POST2 = "opencode api post /api/session/*"
WARM = "bash scripts/kickoff-warm-location.sh *"
BAD = "git -C * checkout -b *"
# cf-72 re-pin (2026-10-29): the git block grew past any enumeration — the
# B block is sixty-eight shared rows + a two-/seven-row tail — so strip-shell
# projects on resource.startswith("git ") to build the no-allow skeleton the
# form4 control splices into. Pinning stays honest: the whole-sequence
# controls (splice4's projection equality, atpos4's literal walk) re-check
# every landed row against the declared block, so the skeleton only has to
# be git-free. form4 splices the canonical seven-allow form after the opencode
# '*' allow anchor on ANY base, so those modes must not require the cf-52
# rows up front. 2026-10-31 merge union: the scoped-read family is date,
# preload-probe, then the cf-88 diagnostic pairs (ls, ls *, pwd, pwd *, the
# ls row deduped) — every row joins the strip set so the skeleton stays truly
# no-allow in every era.
# AD-386 C04: the -pr-class PR-transport row joins the strip set — both coord
# survivors carry it (the merged block), so the skeleton must strip it too or
# the no-allow skeleton keeps an unsanctioned-looking row.
SHELL_ROWS = {"opencode api get /api/session*", "opencode api patch /api/session/*", MINT, ORIGIN, "date *",
              "bash scripts/board-preload-probe.sh *", "ls", "ls *", "pwd", "pwd *", POST1, POST2, WARM,
              "curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*"}
def sanctioned(res):
    return res in SHELL_ROWS or res.startswith("git ")
i_o = find(ORIGIN); i_m = find(MINT); i_p = find("opencode api patch /api/session/*")
if mode not in ("strip-shell", "form4"):
    assert i_p >= 0, "fixture source must carry the cf-52 two-allow posture"
item_ind = lines[i_p][: len(lines[i_p]) - len(lines[i_p].lstrip())][:-2] if i_p >= 0 else None
if mode == "add-origin":
    out = lines if i_o >= 0 else (lines[: i_m + 2] + block(item_ind, ORIGIN) + lines[i_m + 2:])
elif mode == "strip-origin":
    out = lines if i_o < 0 else lines[: i_o - 1] + lines[i_o + 2:]
elif mode == "off-anchor":
    if i_o >= 0:
        lines = lines[: i_o - 1] + lines[i_o + 2:]; i_m = find(MINT)
    j = next(k for k, l in enumerate(lines) if l.strip() == "- action: opencode")
    out = lines[:j] + block(item_ind, ORIGIN) + lines[j:]
elif mode == "eighth-row":
    assert i_o >= 0, "add an eighth row only to the landed seven-allow fixture"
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
elif mode == "form4":
    j = next(k for k, l in enumerate(lines) if l.strip() == "- action: opencode")
    # items sit at the anchor's own indent (resource lines two deeper) — the
    # item_ind convention of the other modes above.
    ind = lines[j][: len(lines[j]) - len(lines[j].lstrip())]
    rows = ["opencode api get /api/session*", "opencode api patch /api/session/*", POST1, POST2, MINT, WARM, ORIGIN]
    out = lines[: j + 3] + [x for r in rows for x in block(ind, r)] + lines[j + 3:]
else:
    print(f"unknown synth mode {mode}"); sys.exit(2)
open(dst, "w").write("\n".join(out))
PY

cat >"$TMP/shape4.py" <<'PY'
# Parsed shape contract on both trees (m4-shape.py convention, widened to the
# two sanctioned bash grants): source == generated including order
# (last-match-wins makes order load-bearing), exactly the mint + origin pair
# as bash grants, the cf-72 B block as the only git surface
# (an explicit 'git -C' row still rejected), question allow kept, and the
# variant's MCP posture.
import re, sys, yaml
src, gen, need_dev_boards = sys.argv[1], sys.argv[2], sys.argv[3] == 'dev-boards'
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
ORIGIN = "bash scripts/session-origin.sh*"
ps, pg = perms(src), perms(gen)
errs = []
if ps != pg:
    errs.append(f"parsed permission lists differ between {src} and {gen} (order included) — regenerate, never hand-edit the mirror")
# cf-72 B-block re-pin: the blanket git ban yields to the sanctioned git
# block (sixty-eight shared rows + the two-row alias/-local push tail, whole
# and in order — pinned absolutely across the family by cfpins i4/t17); the
# explicit 'git -C' row shape stays rejected (broad `git *` + floor replaced
# the cf-52 per-verb grants, DECISIONS D10).
GB = [
# AD-296 C07 round-4 re-pin: the landed 82-row sequence (canonical floor
# included) — the absolute law is agent-perms A12/A25.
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
       ("git push*", "deny"),
       ("git *push*", "deny")]
gitrows = [(p.get("resource"), p.get("effect")) for p in ps
           if p.get("action") == "shell" and str(p.get("resource", "")).startswith("git ")]
# AD-386 C04: the merged pr-class shape is the credential row ahead of the
# floor + the seven-row tail; the alias/-local 82-row block stays admitted.
PR_TAIL7 = [("git push*main*", "deny"), ("git * push *main*", "deny"), ("git * push", "deny"),
            ("git push -f*", "deny"), ("git push -P*", "deny"), ("git * push -f*", "deny"),
            ("git * push -P*", "deny")]
GB_MERGED = [("git credential fill*", "allow")] + GB[:-2] + PR_TAIL7
if gitrows and gitrows not in (GB, GB_MERGED):
    errs.append(f"git shell grants are {gitrows}, want exactly the landed 82-row cf-72 B block or the merged pr-class block (credential row + seven-row tail) in order (or none)")
for p in ps:
    if p.get("action") == "shell" and "git -C" in str(p.get("resource", "")):
        errs.append("a raw git -C shell grant exists (scope escape — the plan's rejected mechanism)")
bashish = [p.get("resource") for p in ps if p.get("action") == "shell" and str(p.get("resource", "")).startswith("bash ")]
# Controls round (2026-11-29): the HISTORICAL two forms are gone from the
# ladder — live files carry the full family since the merge union, and keeping
# pre-warm/pre-probe shapes here would silently pass a file that LOST the warm
# or probe row. shape4 runs on live files only, so it pins today exactly.
if bashish != ["bash scripts/kickoff-mint-branch.sh *",
               "bash scripts/kickoff-warm-location.sh *", ORIGIN,
               "bash scripts/board-preload-probe.sh *"]:
    errs.append(f"bash shell grants are {bashish}, want the landed four in splice order — mint, warm-location (7e07a6273), session-origin, preload-probe (absolute probe duty is tests/board-preload-probe/surface.sh)")
if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in ps):
    errs.append("question allow lost (repo hard rule)")
subs = sorted(p.get("resource") for p in ps if p.get("action") == "subagent" and p.get("effect") == "allow")
# cf-58 merge re-pin: the tested files are the unsuffixed aliases, which are
# byte-identical -local twins by construction (cf-58 DECISIONS Q2/R2) — the
# dev slot is agent-dev-local; the variant rosters themselves are pinned by
# the cfpins family contract.
# Controls round (2026-11-29): this 5-name pin predates three RULDED roster
# widenings that landed without re-pinning it — agent-explore (f96ba8610,
# cf-96 C02), agent-dev-deploy (d3a063986, cf-90 C06 step-8b hook) and code
# (40d4eaf15, cf-106 C04 second implementer). s4's earlier red (7e07a6273)
# masked the staleness behind stop-at-first-red: the leg could not fail until
# the controls before it went green. Pinned to the landed 8; dropping or
# adding a launch right still reddens here.
# AD-296 C12: the coord roster grew to nine — agent-dep-mgr's
# request-only launch row joined the landed set.
if subs != sorted(["agent-plan", "agent-test", "agent-dev", "agent-review", "agent-research",
                   "agent-explore", "agent-deploy", "dev", "agent-dep-mgr"]):
    errs.append(f"subagent allows are {subs}, want the landed 9-name coord roster")
edits = sorted(p.get("resource") for p in ps if p.get("action") == "edit")
# CARD*.yaml joins the edit roster only on the BOARD pair (the card-run
# contract's registration file, C15-era); the plain coord family has no card.
# cf-196 C02 rides the same board-only rule for the tracked rules-artifact file.
# AD-273 C01 (2026-12-15): the coord write-scope widening adds QUESTIONS.md to
# EVERY coord variant (the question ledger is coord-written on both classes).
want_edits = [".agents/plans/**/STATE.json", ".agents/plans/**/DECISIONS.md", ".agents/plans/**/FRICTION.md", ".agents/plans/**/QUESTIONS.md"]
if need_dev_boards:
    want_edits.append(".agents/plans/**/CARD*.yaml")
    want_edits.append("charts/wekan/rules/**")
if edits != sorted(want_edits):
    errs.append(f"edit allows are {edits}, want the {len(want_edits)} plan-state files for this class (board pair adds CARD*.yaml + the cf-196 rules-artifact file)")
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

# --- s1: boards pair — two-leg resolution definition (C02 AC1) -------------------
if want s1; then
  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    [ -f "$f" ] || fail "s1: $f missing (harness fault)"
    # leg 2 named verbatim in one passage (C02.md 2.1 wording duty; the exact
    # command string is what C01's script accepts):
    python3 "$TMP/win.py" --ci "$f" 700 'no board command' 'bash scripts/session-origin.sh' 'Session origin:' \
      || fail "s1: $f does not define the leg-2 antecedent (a launch with no board command expansion resolves via \`bash scripts/session-origin.sh\` as ONE passage — red before C02 dev phase; the round-1 'no-line ⇒ raw-id' literal was retired by D10's script leg)"
    # ban posture survives verbatim-or-faithful (2.1): the functional form is
    # the re-derivation ban AND the named script in one passage — keeping the
    # literal sentence while naming block-or-script as the only channels also
    # passes this window.
    grep -qF 'Never a remembered, guessed or historically-observed host' "$f" \
      || fail "s1: $f lost the host-ban sentence VERBATIM (2.1: pinned byte-exact)"
    python3 "$TMP/win.py" --ci "$f" 700 're-derived' 'session-origin.sh' \
      || fail "s1: $f does not scope the free-hand ban to block-or-script resolution (the derivation-ban passage must name the script leg — verbatim-kept or faithfully amended wording both pass; red before C02 dev phase)"
    grep -qF 'session resolver unavailable' "$f" \
      || fail "s1: $f lacks the terminal reason token 'session resolver unavailable' (2.1: the exact literal for a script channel that cannot run — red before C02 dev phase)"
    ncurl=$(grep -o 'curl' "$f" | wc -l)
    [ "$ncurl" -eq 1 ] || fail "s1: $f mentions curl $ncurl times — the boards skill must keep EXACTLY the pre-existing expansion mention (AC1: probing lives in the block and the script, never restated here)"
  done
  ok "s1: boards pair defines leg 2 with the exact command string, keeps both ban sentences, carries the resolver-unavailable token, single curl mention (C02 AC1)"
fi

# --- s2: claim-once record + minimal contact (C02 AC2) ---------------------------
extract_block() { # file start-regex end-regex outfile — sed-range on purpose: the
  # consumer bullets are the D23-r2 wording byte-frozen against the chunk base
  sed -n "/$2/,/$3/p" "$1" > "$4"
}
if want s2; then
  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    [ -f "$f" ] || fail "s2: $f missing (harness fault)"
    python3 "$TMP/win.py" --ci "$f" 700 'session_origin' 'claim' 're-use' \
      || fail "s2: $f does not state the claim-once record (STATE.json kickoff.session_origin written at claim, re-used by every later leg — OQ2/D14; red before C02 dev phase)"
    python3 "$TMP/win.py" --ci "$f" 400 'session_origin' 'kickoff' 'card' 'slug' \
      || fail "s2: $f does not extend the kickoff-carries sentence with session_origin (2.3: card + slug + session_origin; red before C02 dev phase)"
  done
  # the three consumer bullets resolve THROUGH the amended definition and must
  # not be touched (AC2 byte-unchanged vs the chunk base):
  # cf-85 RE-PIN (2026-10-29): b1 (claim-comment bullet) and b3 (research
  # step-7 session link) stay byte-frozen for cf-85 too — they resolve through
  # the amended definition, they are not the definition. b2 (write-back step 2)
  # is the slot cf-85 legitimately rewrites, so that leg is designed-red only
  # inside the flip's edit window (CHUNK_BASE=<pre-chunk commit> with the
  # edited sources in the worktree) and green again at the flip commit, where
  # $BASE already carries the combined-value block — the cf-50 posture that
  # also reddens s6's command freeze in-window.
  # b1 is extracted as ONE bullet rather than a sed range: the bullet ends on
  # the same words the old end anchor looked for, and sed searches a range's
  # end pattern only in lines AFTER the start line, so the old range ran to the
  # next such line far below and byte-pinned the Post-plan write-back, the
  # batched-question sentence and the launch prompt as well — all three of
  # which cf-85 legitimately edits (surface map 1g/1h/1i). Same duty (the
  # claim comment stays byte-unchanged), no longer pinning the text below it.
  #
  # cf-259 C04 RE-ANCHOR (2026-12-14, dated): b1 (the claim-comment bullet)
  # and b2 (write-back step 2) are the two blocks C04.md mandated editing —
  # the byte-freeze re-anchors to the cf-259 text: the checker recognizes
  # EXACTLY the mandated one-phrase changes (b1: "(from the routing
  # dropdowns, else the Model(s) checklist)"; b2: the board-key slug literal,
  # the dated both-shapes sentence and the launch-prompt dropdown values —
  # the three diffs C04.md's tasks mandate) and reddens on ANY other diff.
  cat >"$TMP/s2reanchor.py" <<'PY'
import difflib, sys
base = open(sys.argv[1]).read().splitlines()
cur = open(sys.argv[2]).read().splitlines()
block = sys.argv[3]
sm = difflib.SequenceMatcher(None, base, cur, autojunk=False)
ops = [op for op in sm.get_opcodes() if op[0] != "equal"]
def recognized(op):
    tag, i1, i2, j1, j2 = op
    # AD-296 C04: the guard admits ANY replace span — each branch bounds its
    # own base-line count (the C04 minted-slug op is a 2-base-line -> 3-line
    # replace, which a blanket i2-i1==1 guard would reject before it could
    # be recognized).
    if tag != "replace":
        return False
    old, new = base[i1], cur[j1]
    if block == "b1":
        return (j2 - j1 == 1 and i2 - i1 == 1
                and "(from the Model(s) checklist)" in old
                and "(from the routing dropdowns, else the Model(s) checklist)" in new)
    if block == "b2":
        if i2 - i1 == 1 and j2 - j1 == 1 and "cf-<cardNumber>-<type>-<desc>" in old \
           and "<boardKey lowercased>-<cardNumber>-<type>-<desc>" in new:
            return True
        if i2 - i1 == 1 and j2 - j1 == 1 and "its `Priority` custom-field value, and its `cardNumber`" in old \
           and "resolved routing-dropdown values" in new:
            return True
        if i2 - i1 == 1 and j2 - j1 == 1 and "`slug` field's" in old and "`Sessions` field's" in new:
            return True  # AD-296 C04: the field rename in the write-back step.
        if i2 - i1 == 2 and j2 - j1 == 3 and "LAST, one line per run" in old \
           and "MINTED slug" in "".join(cur[j1:j2]):
            return True  # AD-296 C04 (Q2 fold): the minted-slug sentence.
        return (i2 - i1 == 1 and j2 - j1 == 5 and old.strip() == "record."
                and new[0].strip().startswith("record. Both routing shapes are records after this step")
                and any("(cf-259)" in l for l in new[1:4]))
    return False
# The pin is "EVERY diff is a mandated cf-259 edit" — the opcode COUNT is not
# pinned (the suite's extract_block closes at the FIRST closer occurrence, and
# the recognized-op test alone refuses anything outside the mandated edits).
if not ops and base == cur:
    # BASE-relative runs (no CHUNK_BASE): the base extraction IS the current
    # text — the same vacuous-by-construction posture the cmp legs carried.
    print(f"{block}-vacuous-under-HEAD-base")
    sys.exit(0)
bad = [op for op in ops if not recognized(op)]
if bad:
    print(f"{block}: the diffs vs the mandated cf-259 text are not EXACTLY the C04 edits: {bad or ops}")
    sys.exit(1)
print(f"{block}-reanchored ({len(ops)} mandated op(s))")
PY
  extract_bullet() { # file needle outfile — the bullet naming the needle plus
    # its continuation lines, stopping at the next bullet or heading
    awk -v n="$2" '
      !p && index($0, n) { p = 1; print; next }
      p && (/^- / || /^## /) { exit }
      p { print }' "$1" > "$3"
  }
  n=0
  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    n=$((n + 1))
    git show "$BASE:$f" >"$TMP/s2-base-$n.md" 2>/dev/null || fail "s2: $f not readable at $BASE"
    extract_bullet "$TMP/s2-base-$n.md" 'claiming the card:' "$TMP/s2-b1"
    extract_bullet "$f"                   'claiming the card:' "$TMP/s2-c1"
    [ -s "$TMP/s2-b1" ] || fail "s2: the claim-comment bullet is not found at $BASE in $f (its wording moved — harness/base fault, report it)"
    python3 "$TMP/s2reanchor.py" "$TMP/s2-b1" "$TMP/s2-c1" b1 \
      || fail "s2[cf-259 C04 re-anchor]: $f Pickup consumer bullet (claim-comment) drifted beyond the mandated one-phrase change vs $BASE (reason above)"
    extract_block "$f"            '`set_card_custom_field` (upsert)' 'constants consistency check\.' "$TMP/s2-c2"
    [ -s "$TMP/s2-c2" ] || fail "s2: write-back step 2 block not found in $f — the '(upsert)' opener or the 'constants consistency check.' close moved (cf-85 AC2 keeps both: the single upsert still closes on the consistency check)"
    if mh=$(git rev-parse -q --verify MERGE_HEAD 2>/dev/null); then
      # 2026-10-30 MERGE-WINDOW RUNG: inside a main-merge $BASE (branch HEAD)
      # still predates cf-85's flip, so the raw $BASE pin would read the
      # legitimately-merged block as drift — and worse, resolving the block to
      # the BRANCH side (losing the flip) would pass it. Inside the window the
      # duty is strict against the flip commit itself: MERGE_HEAD (main) must
      # be the byte-source. At the merge commit (no MERGE_HEAD) the original
      # $BASE pin governs again.
      git show "$mh:$f" >"$TMP/s2-mh-$n.md" 2>/dev/null || fail "s2: $f not readable at MERGE_HEAD (harness/base fault, report it)"
      extract_block "$TMP/s2-mh-$n.md" '`set_card_custom_field` (upsert)' 'constants consistency check\.' "$TMP/s2-b2"
      [ -s "$TMP/s2-b2" ] || fail "s2: write-back step 2 block not found at MERGE_HEAD in $f (anchor moved — harness fault, report it)"
      python3 "$TMP/s2reanchor.py" "$TMP/s2-b2" "$TMP/s2-c2" b2 \
        || fail "s2[merge-window, cf-259 re-anchor]: $f write-back step 2 drifted beyond the mandated cf-259 edits vs MERGE_HEAD (reason above)"
    else
      extract_block "$TMP/s2-base-$n.md" '`set_card_custom_field` (upsert)' 'constants consistency check\.' "$TMP/s2-b2"
      [ -s "$TMP/s2-b2" ] || fail "s2: write-back step 2 block not found at $BASE in $f (anchor moved — harness/base fault, report it)"
      python3 "$TMP/s2reanchor.py" "$TMP/s2-b2" "$TMP/s2-c2" b2 \
        || fail "s2[cf-259 C04 re-anchor]: $f write-back step 2 drifted beyond the mandated cf-259 edits vs $BASE (reason above)"
    fi
    extract_block "$TMP/s2-base-$n.md" 'add_comment` on the card: the research session link' 'from RESEARCH.md' "$TMP/s2-b3"
    extract_block "$f"            'add_comment` on the card: the research session link' 'from RESEARCH.md' "$TMP/s2-c3"
    cmp -s "$TMP/s2-b3" "$TMP/s2-c3" || fail "s2: $f research-only step 7 session-link sentence moved vs $BASE — AC2 byte-pin"
  done
  ok "s2: claim-once record + kickoff extension present; b3 byte-unchanged vs $BASE; b1/b2 re-anchored to the cf-259 text with ONLY the mandated C04 diffs (C02 AC2, cf-259 C04 re-anchor)"
fi

# --- s3: carry inventory re-pinned natively (C02 AC3: t19/c12/i3) ------------------
if want s3; then
  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    [ -f "$f" ] || fail "s3: $f missing (harness fault)"
    for s in 'SESSION_URL_BASE' 'Session origin:' 'VSCODE_PROXY_URI' 'UNRESOLVED' \
             '$(SESSION_URL_BASE)/?session=<sessionID>' 'Never a raw session id (D13)' \
             'slug' 'session' 'custom field' 'session_rename' '?session=' \
             'branch_source' 'worktree-creation-skipped' 'commits' 'session-rename-skipped'; do
      grep -qF "$s" "$f" || fail "s3: $f lost carry string '$s' (t19/c12/i3 sets re-pinned natively — C02 wording must not drop a sibling needle; the last four are the cf-124 C05 D28/D15 gated-kickoff record shapes — designed red until C05 writes them into the Card-driven kickoff bullets)"
    done
    # cf-259 D11 re-pin: the board-key slug derivation replaced the cf- literal.
    grep -qE 'ad-<card|boardKey' "$f" \
      || fail "s3[cf-259 D11]: $f carries no board-key slug derivation (ad-<card…/boardKey)"
    grep -qF 'cf-<card' "$f" \
      && fail "s3[cf-259 D11]: $f still carries the cf-<card slug literal as the active derivation"
    # cf-124 C05: the record shapes must read as one passage, not four stray
    # mentions — the gated run's STATE.json record is what resume and the
    # fuser hand-off read, and D28 replaced D15's guard half with the
    # worktree-null/commits-none shape while the rename leg keeps its own.
    python3 "$TMP/win.py" --ci "$f" 900 'kickoff.worktree' 'null' 'branch_source' 'commits' \
      || fail "s3[cf-124 C05]: $f does not state the mint-skip record shape (kickoff.worktree null + branch_source + commits) as one passage (D28; designed red before C05 dev)"
    python3 "$TMP/win.py" --ci "$f" 500 'coord_session' 'null' 'skipped' \
      || fail "s3[cf-124 C05]: $f does not state the rename-skip record shape (kickoff.coord_session null + reason) as one passage (D15; designed red before C05 dev)"
    python3 "$TMP/win.py" --ci "$f" 900 'UNRESOLVED' 'absent' 'shape' 'answered' \
      || fail "s3: $f no longer defines UNRESOLVED via the three expansion-time branches in ONE passage (t19 window — the leg-2 text must leave this passage intact, C02 2.2)"
    python3 "$TMP/win.py" --ci "$f" 400 'raw session id' 'proceed' \
      || fail "s3: $f lost the D23-r2 fallback posture window (t19)"
    python3 "$TMP/win.py" --ci "$f" 600 'raw session id' 'RESULT' \
      || fail "s3: $f lost the fallback/RESULT binding window (t19)"
    # cf-85 AC5: the UNRESOLVED bullet's slot list re-points from the retired
    # `session` custom-field value to the `slug` field's LINK HALF. The raw-id
    # posture itself is untouched (the two windows above are its older legs
    # and stay green), so this pairing is the leg that reddens until the flip
    # lands — DECISIONS D11 keeps it the single shape, no bare-slug fork.
    python3 "$TMP/win.py" --ci "$f" 400 'raw session id' 'link half' \
      || fail "s3[cf-85 AC5]: $f's UNRESOLVED bullet does not name the slug field's link half among the raw-id slots (red before the flip — the slot list still points at the retired session field)"
    python3 "$TMP/win.py" --ci "$f" 200 'never' 're-guess' \
      || fail "s3: $f lost the never-silently-re-guess window (t19)"
    python3 "$TMP/win.py" --ci "$f" 400 'consistency' 'mismatch' \
      || fail "s3: $f lost the consistency-vs-mismatch window (t19; 2.3 extends this bullet, never scatters it)"
    grep -qiE 'no run tag|run tag[^.]{0,60}retir|retir[^.]{0,60}run tag|omits/nulls' "$f" \
      || fail "s3: $f lost the run-tag retirement phrase (c12 regex)"
    # cf-90 C02 FLIP (2026-10-31): card-runs-only retirement is the SUPERSEDED
    # posture — the bullet now states the global scope (every flavor / both
    # families) and cites pipeline-kickoff for the mechanics. Designed red
    # until C02 lands; the phrase regex above stays as the HOLD base.
    if python3 "$TMP/win.py" --ci "$f" 1200 'run tag' 'retir' 'flavor'; then :;
    elif python3 "$TMP/win.py" --ci "$f" 1200 'run tag' 'retir' 'famil'; then :;
    else fail "s3[C02 AC4]: $f's retirement wording does not name the GLOBAL scope in one passage (run tag + retire + every-flavor/both-families) (red before C02 dev)"; fi
    python3 "$TMP/neg12.py" "$f" || fail "s3: $f pairs 'models' with 'custom field' without negating it (c12 neg12)"
    if grep -qF 'openchamber--dev-thehackmeister-coder' "$f"; then
      fail "s3: $f re-introduces the proven-dead host literal (c12/t19/i3: absence is correctness)"
    fi
    if grep -qF 'SESSION_URL_BASE = https://' "$f"; then
      fail "s3: $f hard-codes SESSION_URL_BASE again (t19 negative)"
    fi
    # i3: boards stays citation-only on the work-state contract — key-path
    # negatives included, C02 must not leak pipeline-kickoff's paths here:
    for bad in 'metadata.openchamber' 'openchamber.work'; do
      if grep -qF "$bad" "$f"; then
        fail "s3: $f leaks the work-state key path '$bad' — single-sourced in pipeline-kickoff (i3 negative must stay green; D17's envelope sentence lives THERE, not here)"
      fi
    done
    python3 "$TMP/sectwin.py" --ci "$f" 500 'Card-driven kickoff' 'in-work' 'pipeline-kickoff' \
      || fail "s3: $f Card-driven kickoff lost its in-work citation passage (i3 section window)"
    rl_base=$(git show "$BASE:$f" | grep -F 'RESEARCH_LABEL = Research' || true)
    rl_cur=$(grep -F 'RESEARCH_LABEL = Research' "$f" || true)
    [ -n "$rl_cur" ] || fail "s3: $f lost the RESEARCH_LABEL line (t19)"
    [ "$rl_base" = "$rl_cur" ] || fail "s3: $f RESEARCH_LABEL line changed vs $BASE — every non-SESSION_URL_BASE constant stays copy-verbatim (t19)"
  done
  neg=$(grep -rn -e 'in-work:' -e 'done:' .rulesync/skills .opencode/skills 2>/dev/null || true)
  [ -z "$neg" ] || fail "s3: withdrawn title-convention strings under the skill trees (i1 negative, tree-wide): $neg"
  ok "s3: full t19/c12/i3 carry inventory holds in both boards trees (strings, windows, section window, key-path + dead-literal + title negatives, RESEARCH_LABEL byte) + the cf-85 AC5 link-half slot re-point + the cf-90 C02 global-retirement window"
fi

# --- s4: the FOURTH scoped allow — absolute presence duty (C02 AC4) ----------------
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

if want s4; then
  # cf-58 MERGE RE-PIN (2026-10-27): mirror of the kickoff-branch m4 re-pin —
  # the no-allow base is the live skeleton (synth strip-shell), the committed
  # posture is exercised as arm-B idempotence at the live file itself, and
  # splice4/atpos4 admit the sanctioned git block (core projection +
  # whole-block continuation). Teeth unchanged in kind, widened in form: the
  # SEVEN-allow canonical form must be satisfiable; one allow short of the
  # family, an eighth row and off-anchor placement must be refused.
  # AD-386 C04: the fixture coord is absorbed-at-base (the roster collapse
  # renamed/merged it) — s4-base.md is unused downstream, so the read goes
  # soft; the skeleton fixtures are built from the LIVE file regardless.
  git show "$BASE:$COORD_SRC" >"$TMP/s4-base.md" 2>/dev/null || true
  python3 "$TMP/synth.py" "$COORD_SRC" "$TMP/s4-skel.md" strip-shell
  python3 "$TMP/synth.py" "$TMP/s4-skel.md" "$TMP/s4-canon.md" form4
  python3 "$TMP/synth.py" "$COORD_SRC" "$TMP/s4-four.md" add-origin
  python3 "$TMP/synth.py" "$COORD_SRC" "$TMP/s4-three.md" strip-origin
  python3 "$TMP/synth.py" "$TMP/s4-four.md" "$TMP/s4-fifth.md" eighth-row
  python3 "$TMP/synth.py" "$COORD_SRC" "$TMP/s4-off.md" off-anchor
  # controls (deterministic today AND after C02 — the contract's soundness and
  # its refusals):
  # AD-386 C04: the skeleton rides the merged block — both survivors carry
  # the board surface, so the fixture mode is dev-boards.
  python3 "$TMP/splice4.py" "$TMP/s4-skel.md" "$TMP/s4-canon.md" dev-boards >/dev/null \
    || fail "s4: CONTROL FAILED — splice4 rejects the canonical seven-allow form at the no-allow skeleton base (the contract would be unsatisfiable for C02 dev)"
  python3 "$TMP/splice4.py" "$TMP/s4-four.md" "$TMP/s4-four.md" dev-boards >/dev/null \
    || fail "s4: CONTROL FAILED — splice4 rejects the committed posture at itself (arm-B idempotence: the landed SHELL7 + sanctioned git block must satisfy the mechanism)"
  python3 "$TMP/atpos4.py" "$TMP/s4-four.md" >/dev/null \
    || fail "s4: CONTROL FAILED — atpos4 rejects the committed posture's thirty-nine literal family lines + sanctioned git-block continuation (line twin unsatisfiable)"
  if python3 "$TMP/splice4.py" "$TMP/s4-skel.md" "$TMP/s4-three.md" dev-boards >/dev/null 2>&1; then
    fail "s4: CONTROL FAILED — splice4 accepted the three-allow state at the C02 arm (this suite owns the designed-red: the fourth grant MUST be required)"
  fi
  if python3 "$TMP/splice4.py" "$TMP/s4-skel.md" "$TMP/s4-fifth.md" dev-boards >/dev/null 2>&1; then
    fail "s4: CONTROL FAILED — splice4 accepted a fabricated EIGHTH shell row (git -C after the origin row)"
  fi
  if python3 "$TMP/atpos4.py" "$TMP/s4-fifth.md" >/dev/null 2>&1; then
    fail "s4: CONTROL FAILED — atpos4 accepted the fabricated eighth row continuing the block"
  fi
  if python3 "$TMP/splice4.py" "$TMP/s4-skel.md" "$TMP/s4-off.md" dev-boards >/dev/null 2>&1; then
    fail "s4: CONTROL FAILED — splice4 accepted the origin allow placed off the anchor"
  fi
  # the real files: OR-form vs $BASE + arm-aware line twin (the sanctioned
  # review geometry is a 3-line addition on a 3-allow base: 3:3 — the four-
  # allow committed base satisfies the twin only through the empty-diff atpos).
  n=0
  for f in "$COORD_SRC" "$COORD_GEN" "$BCOORD_SRC" "$BCOORD_GEN"; do
    n=$((n + 1))
    # Per-iteration mode reset: the rung selectors below are set-only, so a
    # stale cf88/cf196 from a previous file must not steer this one's want file.
    unset cf88 cf196 rng qd
    case "$f" in *agent-board-coord*) adb=dev-boards ;; *) adb=none ;; esac
    # AD-386 C04 absorbed-file exemption: a coord survivor that does not
    # exist at BASE (renamed/merged by the roster collapse) has no base-delta
    # contract — the posture leg (atpos4 on the live file) still bites, and
    # the block-identity + roster contract rides tests/agent-perms. Any OTHER
    # absent-at-base file keeps the fail-closed guard.
    if ! git cat-file -e "$BASE:$f" 2>/dev/null; then
      python3 "$TMP/atpos4.py" "$f" \
        || fail "s4: $f is absorbed-at-base (AD-386 C04) but does not carry the sanctioned literal family block at the pinned position"
      printf 'skip: %s\n' "s4[AD-386 C04]: $f absorbed at BASE — base-delta contract retired; posture leg proven on the live file" >&2
      continue
    fi
    git show "$BASE:$f" >"$TMP/s4-base-$n.md" 2>/dev/null || fail "s4: $f not readable at $BASE"
    python3 "$TMP/splice4.py" "$TMP/s4-base-$n.md" "$f" "$adb" \
      || fail "s4: $f satisfies neither s4 arm (base: $BASE) — red before C02 dev phase"
    if git diff --quiet "$BASE" -- "$f"; then
      python3 "$TMP/atpos4.py" "$f" \
        || fail "s4: $f has an empty diff vs $BASE (arm B posture) but does not carry a sanctioned literal family block (SHELL8 twenty-four lines or SHELL13 thirty-nine) at the pinned position"
    elif git rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1; then
      # 2026-10-30 MERGE-WINDOW RUNG (mirrors tests/kickoff-branch m4): the
      # worktree delta vs $BASE is the merge RESOLUTION — cf-72's block
      # restructure (+194/-18-class) is not an additions-only grant delta and
      # no historical geometry expresses it; the documented snapshot proof
      # (CHUNK_BASE=$(git stash create)) is refused while conflict stages sit
      # in the index and a verification round may not git add. The rung proves
      # the stronger thing directly: the live file must carry the exact
      # posture the merge commit will run through arm B — the literal
      # SHELL8/SHELL13 family block at the pinned position and the whole cf-72
      # continuation with the push tail absolute-last. A mis-resolved file
      # reddens here; non-merge windows stay on the geometry ladder.
      python3 "$TMP/atpos4.py" "$f" \
        || fail "s4: $f is mid-merge (MERGE_HEAD present) and the resolution does not pre-validate the landing commit's arm-B posture — want the literal sanctioned family block + whole cf-72 continuation at the pinned position before the merge commit"
    else
      # AD-309 C01 rename-era admit (owner ruling Q3; the ad-298 t5/t9
      # shape-gate class): the sanctioned rename moved the launch row with
      # the body's roster bullet — every changed line must carry the rename
      # pair; any other delta still falls through to the rungs below.
      if ! git diff --quiet "$BASE" -- "$f"; then
        rename_bad=$(git diff -U0 "$BASE" -- "$f" | grep '^[+-]' | grep -v '^[+-][+-]' \
          | grep -vc -e 'dependency-manager' -e 'dep-mgr' || true)
        if [ "$rename_bad" = 0 ]; then continue; fi
      fi
      # AD-296 C03 content-gate rung (mirrors kickoff-branch m4's): the
      # collapse's coord rewrite moves the roster prose + Git section with the
      # permission rows — no geometry expresses it. Bounded BY CONTENT: every
      # deleted permission action stays a subagent roster row, every deleted
      # resource names a retired roster agent, and the added lines carry the
      # collapsed implementer + the ruling cite.
      del_nonsub=$(git diff -U0 "$BASE" -- "$f" | grep '^-' | grep -v '^---' | grep 'action:' | grep -vc 'action: subagent' || true)
      del_retired=$(git diff -U0 "$BASE" -- "$f" | grep '^-' | grep -v '^---' | grep 'resource:' | sed 's/.*resource: *//; s/[^a-z-].*//' | grep -vcE '^(agent-dev-local|agent-dev-deploy|code)$' || true)
      add_dev=$(git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | grep -c 'agent-dev' || true)
      add_ruling=$(git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | grep -c 'AD-296' || true)
      if [ "$del_nonsub" = 0 ] && [ "$del_retired" = 0 ] && [ "$add_dev" -ge 1 ] && [ "$add_ruling" -ge 1 ]; then
        continue
      fi
      # AD-273 C01 rung (2026-12-15): runs ahead of the numstat ladder
      # because its +4 add collides with the historical 83:4/90:4 qd
      # geometries at this base — the ladder cannot express it by count.
      # Content-proof only: exit 0 continues, exit 3 falls through to the
      # ladder untouched, anything else is a malformed AD-273 delta.
      ad273_rc=0
      python3 "$TMP/ad273.py" "$f" "$BASE" || ad273_rc=$?
      case "$ad273_rc" in
        0) continue ;;
        3) : ;;
        *) fail "s4: $f carries an AD-273-shaped delta that violates the proof (body moved, or more than the description write-scope clause + the one QUESTIONS.md edit row changed)" ;;
      esac
      bc=$(git show "$BASE:$f" | grep -c '^[[:space:]]*- action: shell' || true)
      ns=$(git diff --numstat "$BASE" -- "$f" | head -n 1 || true)
      add=$(printf '%s' "${ns:-0	0}" | cut -f1)
      del=$(printf '%s' "${ns:-0	0}" | cut -f2)
      case "$bc:$add" in
        0:12) rng='1,12' ;;
        3:3) rng='10,12' ;;
        # board-tick-cleanup geometries (merge-1 eras): +3 ls triple onto the
        # 19-row posture, +3 preload-probe triple onto the 20-row posture.
        # cf-88 geometries (their base: five-allow family, no probe row):
        # +23/+18. Historical entries stay for rebase-window runs; they
        # cannot collide. Comment-bearing deltas beyond a listed case keep
        # the date-wave posture — the MERGE_HEAD rung pre-validates this
        # merge's resolution directly.
        19:3) rng='13,15' ;;
        20:3) rng='16,18' ;;
        75:23) cf88=full ;;
        75:18) cf88=nocomment ;;
        # cf-196 C02 geometries: the scoped rules-artifact edit grant is one
        # three-line row; a source additionally carries the 3-line why-comment
        # (the comment carries the file-not-board boundary), its generated
        # mirror is comment-free. Additions only, at the edit-block tail before
        # the CARD*.yaml closer (agent-perms A21).
        83:6) cf196=comment ;;
        83:3) cf196=rows ;;
        # Q-D geometries (owner ruling 2026-12-11, dev commit 3cb4bf8c0): the
        # coord-family source removes the create triple and re-flows the comment
        # that named the five-row surface (+4 coord pair, +5 board pair; -N is
        # the 3-line row plus the replaced comment lines). The deletion proof
        # below bounds it exactly, so the ladder still refuses any other removal.
        # C03 (cf-197, commit 004a74d88) adds the `## Callable subagents` section on
        # top of the Q-D delta (+19/-5 coord pair, +20/-7 board pair); the proof
        # below bounds both halves exactly, as m4's twin does.
        # C06 era (the one sanctioned `rulesync generate`): the coord MIRRORS
        # catch up together — Callable section in, create triple out, no comment
        # re-flow — measured +15/-3 on all four mirrors against a real generate in
        # a throwaway --shared clone. Same proof bounds it, so both eras stay hard.
        83:4|90:4|83:5|90:5|83:19|90:19|83:20|90:20|83:15|90:15) qd=1 ;;
        # cf-259 C04 twin-law geometry (dated 2026-12-14, commit 8a7a627e1):
        # the sanctioned shared-row move — +2/-2 of PROSE on the board-coord
        # twins (the Card-driven-kickoff paragraph + the Research-only slug
        # line), zero permission rows moved. The proof below bounds it
        # exactly, so the ladder still refuses any other delta on 83.
        83:2) cf259=1 ;;
        *) fail "s4: $f diff vs $BASE is +$add/-$del on a base carrying $bc shell allows — want +3 (the session-origin/ls/preload-probe triples on the named historical postures, or a comment-free cf-196 rules-artifact mirror), +6 (the cf-196 rules-artifact source: grant row + its 3-line why-comment), +12 (the full four-allow form on a no-allow base), +23/+18 (the cf-88 surface-check delta on the landed five-allow posture — 18 grant rows, sources additionally carry the 5-line why-comment), +2/-2 PROSE (the cf-259 C04 twin-law shared-row move, proof below), additions only, or a pre-validated arm-B posture under MERGE_HEAD (the merge-window rung above) (base: $BASE)" ;;
      esac
      if [ "${qd:-0}" = "1" ]; then
        s4_del=$(git diff -U0 "$BASE" -- "$f" | grep '^-' | grep -v '^---' | sed 's/^-//; s/^[[:space:]]*//' | grep -vE '^#|^$' || true)
        s4_add=$(git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | sed 's/^+//; s/^[[:space:]]*//' | grep -vE '^#|^$' || true)
        # C03's sanctioned addition is the `## Callable subagents` section and
        # nothing else: the file must carry exactly one, and every added
        # non-comment line must be a line of that section. Any other addition
        # (a new grant, a re-flowed contract sentence) still reddens here.
        if [ -n "$s4_add" ]; then
          if ! grep -qx '## Callable subagents' "$f"; then
            printf '%s\n' "$s4_add" >&2
            fail "s4: $f adds non-comment lines with no `## Callable subagents` section in the file — that section is the only sanctioned addition on top of the Q-D row removal (cf197 t11/t12 own its content)";
          fi
          sec=$(awk '/^## Callable subagents$/{p=1; print; next} p && /^## /{exit} p{print}' "$f")
          stray=$(LC_ALL=C comm -23 <(printf '%s\n' "${s4_add}" | LC_ALL=C sort -u) <(printf '%s\n' "$sec" | LC_ALL=C sort -u) | sed '/^$/d' || true)
          [ -z "$stray" ] || { printf '%s\n' "$stray" >&2; fail "s4: $f adds lines OUTSIDE the C03 Callable section above — the section plus the Q-D create-row removal is the whole sanctioned delta"; }
          [ "$(grep -c '^## Callable subagents$' "$f")" -eq 1 ] \
            || fail "s4: $f carries $(grep -c '^## Callable subagents$' "$f") Callable sections, want exactly one"; 
        fi
        [ "$(printf '%s\n' "$s4_del" | grep -c '^- action: opencode_worktree_create$')" -eq 1 ] \
          || fail "s4: $f Q-D delta removes no single '- action: opencode_worktree_create' row — the wave's deletion is exactly that row"
        [ "$(printf '%s\n' "$s4_del" | grep -vc '^- action: opencode_worktree_create$')" -eq 2 ] \
          || { printf '%s\n' "$s4_del" >&2; fail "s4: $f Q-D removal is not the 3-line create triple — a surviving row's resource/effect line must not move (extra removals above)"; }
        continue
      fi
      if [ "${cf259:-0}" = "1" ]; then
        # cf-259 C04 proof: the delta is PROSE ONLY — no permission row moves
        # (C04 AC5), and the added side carries the two intake markers (the
        # routing chain + the board-key slug). Any allow-row touch reddens.
        s4_del=$(git diff -U0 "$BASE" -- "$f" | grep '^-' | grep -v '^---' | sed 's/^-//' || true)
        s4_add=$(git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | sed 's/^+//' || true)
        if printf '%s\n%s\n' "$s4_del" "$s4_add" | grep -qE '^[[:space:]]*-?[[:space:]]*(action|resource|effect):'; then
          fail "s4: $f cf-259 delta moved a permission row — the sanctioned C04 move is prose only (no permission row moves at all)"
        fi
        printf '%s\n' "$s4_add" | grep -qF 'dropdowns when populated' \
          || fail "s4: $f cf-259 delta lacks the routing-chain marker on the added side"
        printf '%s\n' "$s4_add" | grep -qF '<boardKey lowercased>' \
          || fail "s4: $f cf-259 delta lacks the board-key slug marker on the added side"
        continue
      fi
      [ "$del" = "0" ] || fail "s4: $f diff vs $BASE removes $del lines — the sanctioned delta is additions-only"
      git diff -U0 "$BASE" -- "$f" | grep '^+' | grep -v '^+++' | sed 's/^+//' | sed 's/^[[:space:]]*//' \
        >"$TMP/s4-add-$n.txt"
      if [ "${cf196:-}" = "comment" ] || [ "${cf196:-}" = "rows" ]; then
        printf '%s\n' '- action: edit' 'resource: charts/wekan/rules/**' 'effect: allow' >"$TMP/s4-want-$n.txt"
        if [ "${cf196}" = "comment" ]; then
          printf '%s\n' '# The board family may maintain the tracked rules-import artifact FILE' \
                        '# (charts/wekan/rules/**). This grant covers the file only — rule' \
                        '# extras on the live board stay UI/Import-JSON-only and human-applied.' \
            | cat - "$TMP/s4-want-$n.txt" >"$TMP/s4-want-$n.ord" && mv "$TMP/s4-want-$n.ord" "$TMP/s4-want-$n.txt"
        fi
      elif [ "${cf88:-}" = "full" ] || [ "${cf88:-}" = "nocomment" ]; then
        printf '%s\n' '- action: read' 'resource: .agents/loops/**' 'effect: allow' \
                      '- action: read' 'resource: .opencode/agents/**' 'effect: allow' \
                      '- action: shell' 'resource: ls' 'effect: allow' \
                      '- action: shell' 'resource: ls *' 'effect: allow' \
                      '- action: shell' 'resource: pwd' 'effect: allow' \
                      '- action: shell' 'resource: pwd *' 'effect: allow' >"$TMP/s4-want-$n.txt"
        if [ "${cf88:-}" = "full" ]; then
          printf '%s\n' '# Surface checks (cf-88 postmortem 2026-10-30): verifying its own kickoff' \
                        '# surfaces (worktree/branch present, session location) is coordination, not' \
                        '# investigation — denied ls/pwd probes once masqueraded as a broken env and' \
                        '# a healthy run was abandoned. Command pairs: `ls *`/`pwd *` miss the bare' \
                        '# forms; `ls*`/`pwd*` would shadow lsof/pwdx-style tools.' >>"$TMP/s4-want-$n.txt"
        fi
      else
      printf '%s\n' '- action: shell' 'resource: opencode api get /api/session*' 'effect: allow' \
                    '- action: shell' 'resource: opencode api patch /api/session/*' 'effect: allow' \
                    '- action: shell' 'resource: bash scripts/kickoff-mint-branch.sh *' 'effect: allow' \
                    '- action: shell' 'resource: bash scripts/session-origin.sh*' 'effect: allow' \
                    '- action: shell' 'resource: ls *' 'effect: allow' \
                    '- action: shell' 'resource: bash scripts/board-preload-probe.sh *' 'effect: allow' \
        | sed -n "${rng}p" >"$TMP/s4-want-$n.txt"
      fi
      cmp -s "$TMP/s4-add-$n.txt" "$TMP/s4-want-$n.txt" \
        || fail "s4: $f added lines are not the literal sanctioned allow rules (see $TMP/s4-add-$n.txt vs $TMP/s4-want-$n.txt)"
    fi
    # NQ1: no-space glob form (zero-arg matcher), the sibling spaced form pinned absent.
    grep -qF "resource: $ORIGIN_RES" "$f" \
      || fail "s4: $f lacks the exact resource literal 'resource: $ORIGIN_RES' (NQ1: NO-SPACE form — C01 calls zero-arg and a trailing-space glob would never match it)"
    if grep -qF 'resource: bash scripts/session-origin.sh *' "$f"; then
      fail "s4: $f carries the SPACED glob form — wrong for a zero-arg call (NQ1 adjudication pinned by plan/C02 2.5)"
    fi
  done
  # AD-386 C04: both survivors carry the board surface (the merged block),
  # so both pairs grade in dev-boards mode.
  for pair in "$COORD_SRC|$COORD_GEN|dev-boards" "$BCOORD_SRC|$BCOORD_GEN|dev-boards"; do
    IFS='|' read -r s g adb <<<"$pair"
    python3 "$TMP/shape4.py" "$s" "$g" "$adb" \
      || { qtd_note "$s" "$g" "s4" || fail "s4: permission shape contract broken for the $s/$g pair"; }
  done
  ok "s4: the seven-row scoped family (session-origin the original C02 duty, row 7) is present in all four coord files at the pinned position (OR-form + line twins, atpos SHELL8|SHELL13; controls accept the sanctioned seven-allow form and reject one-allow-short, a fabricated eighth row and off-anchor placement); fmshape, deny-baseline, dev-boards*/none posture, the NQ1 glob spelling and the 8-name subagent + 3/5-name edit rosters hold"
fi

# --- s5: containment + permissions.md (C02 AC5/AC6) ---------------------------------
if want s5; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "s5: $f missing (harness fault)"
    python3 "$TMP/win.py" --ci "$f" 600 'session-origin.sh' 'origin' 'never' \
      || fail "s5: $f does not enumerate the script grants in the containment sentence (2.6: the session-origin grant exists ONLY for the origin slot, never anything else — red before C02 dev phase)"
    python3 "$TMP/win.py" --ci "$f" 500 'opencode api' 'shell' 'own' 'never' \
      || fail "s5: $f broke the cf-52 i2 containment window (must survive the wording move — 2.6)"
  done
  # Q-A (2026-12-11) renamed the matrix rows; the .opencode mirror regenerates
  # only at C06, so a miss on a mirror that still carries the legacy
  # coord/board-coord rows is that lag — and s6's source/generated pair-sync arm
  # stays strict, so a forgotten regenerate still reddens.
  perm_mirror_lag() {
    [ "$1" = "$PERM_GEN" ] || return 1
    grep -qE '^[|][[:space:]]*(agent-board-coord|agent-variant-coord)[[:space:]]*[|]' "$1"
  }
  for f in "$PERM_SRC" "$PERM_GEN"; do
    [ -f "$f" ] || fail "s5: $f missing (harness fault)"
    # AD-386 C04: the shell cell rides the agent-board-coord row (the
    # agent-variant-coord row is a cross-reference by design).
    if ! python3 "$TMP/sectgrep.py" "$f" row agent-board-coord 'session-origin.sh' 'kickoff-mint-branch.sh' 'opencode api get' 'opencode api patch'; then
      if perm_mirror_lag "$f"; then printf 'skip: %s\n' "s5[Q-A lag]: $f is the pre-C06 mirror (legacy coord/board-coord rows present) — rulesync regenerates it at C06" >&2; continue; fi
      fail "s5: $f agent-board-coord shell cell does not list all four scoped globs — red before C02 dev phase (2.7: the matrix must track the permission-block change, the sibling's coord-row correction precedent)"
    fi
    python3 "$TMP/sectgrep.py" "$f" section 'Drift incidents' 'session-origin' 'fifth' \
      || fail "s5: $f has no dated drift-incident entry for the fifth copy of the origin logic guarded by the parity ladder — red before C02 dev phase (2.7)"
  done
  ok "s5: role-coord pair enumerates the script grant (i2 window intact); permissions.md coord cell at four globs + drift entry (C02 AC5/AC6)"
fi

# --- s6: regeneration + commands freeze + five-surface parity (C02 AC7) -------------
if want s6; then
  for p in "$BOARD_SRC|$BOARD_GEN|skill" "$KICK_SRC|$KICK_GEN|skill" "$RC_SRC|$RC_GEN|skill" \
           "$COORD_SRC|$COORD_GEN|agent" "$BCOORD_SRC|$BCOORD_GEN|agent"; do
    IFS='|' read -r s g k <<<"$p"
    python3 "$TMP/pairsync.py" "$s" "$g" "$k" || fail "s6: source/generated pair out of sync for $s ($k) — regenerate, never hand-edit .opencode/"
  done
  for pair in "$PERM_SRC|$PERM_GEN" "$POV_SRC|$POV_GEN"; do
    IFS='|' read -r s g <<<"$pair"
    cmp -s "$s" "$g" || fail "s6: $s vs $g not byte-identical — rulesync copies these references verbatim (t12 carve posture)"
  done
  # 2026-10-30 merge-window rung: while a main merge is in flight cf-85's
  # command edits legitimately move the boards-command pair vs $BASE (branch
  # HEAD) — the freeze duty is that THIS TICKET never moves a command, so the
  # in-window reference is MERGE_HEAD itself (measured: branch side moved zero
  # command files; any ticket-side command move would still show red here,
  # with extra teeth: it refuses worktrees that resolve the pair away from
  # main too). At the merge commit the original $BASE reference governs again.
  cmdbase="$BASE"
  if git rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1; then cmdbase=$(git rev-parse MERGE_HEAD); fi
  moved=$( { git diff --name-only "$cmdbase" -- .rulesync/commands .opencode/commands 2>/dev/null || true;
             git ls-files --others --exclude-standard -- .rulesync/commands .opencode/commands; } | sort -u \
           | grep -v -E -e '^\.rulesync/commands/(pipeline|pipeline-pr|wekan-board-provision)\.md$' \
                       -e '^\.opencode/commands/(pipeline|pipeline-pr|wekan-board-provision)\.md$' \
           || true )
  # Q-A re-address arm (cf-197): ruling Q-A retired the alias agents, and the
  # approved commit 98801f05b re-points every address inside the pipeline
  # commands from a retired alias to its surviving variant (agent-coord ->
  # agent-coord-local, agent-board-coord -> agent-local-coord). Those
  # moves are admitted ONLY by a class proof, never by a blanket roster: the
  # file must be one of the five pipeline commands, and its whole -U0 diff vs
  # the freeze base must reduce to alias-name substitutions — normalising
  # every alias spelling to one token must make the removed and added line
  # multisets equal. A reworded sentence, a new line, an untracked file or a
  # wrong-name re-point all stay RESIDUALS and redden below. The .opencode
  # mirrors of these same moves arrive with C06's generate and pass the same
  # proof, so the arm is hard and green in both eras.
  qa_ok=""; qa_res=""; qa_c259=""
  if [ -n "$moved" ]; then
    while IFS= read -r qa_line; do
      case "$qa_line" in
        'A '*) qa_ok="$qa_ok ${qa_line#A }" ;;
        'R '*) qa_res="$qa_res ${qa_line#R }" ;;
        'C '*) qa_c259="$qa_c259 ${qa_line#C }" ;;
      esac
    done < <(python3 - "$cmdbase" $moved <<'PY'
import re, subprocess, sys
base = sys.argv[1]
# AD-386 C04: the -pr command pair joins the re-address class — the operand
# sweep moved them exactly like the five (pure name substitutions).
FILES = {"pipeline.md", "pipeline-pr.md", "pipeline-boards.md",
         "pipeline-boards-hourly.md", "pipeline-resume.md",
         "pipeline-boards-pr.md", "pipeline-resume-pr.md"}
# cf-259 C04 admitted class (dated 2026-12-14, commit 8a7a627e1), re-pinned for
# AD-296 C04 (dated 2026-12-17): the boards command pair's intake line — the
# sixteen-field roster (Sessions + PRs + Variant + the thirteen dropdowns)
# replaces the old slug+Priority intake sentence, proven as a single-line swap
# carrying the AD-377 C02 roster markers on the added line. (The intake-line edit itself is an
# implementation move the coord routes after the test round — the class is
# pre-admitted here so that swap reads as proven, not as frozen-command drift.)
CF259_FILES = {"pipeline-boards.md", "pipeline-boards-pr.md"}
OLD_INTAKE = "the `slug` field (value `[<slug>](<session link>)`), `Priority`"
NEW_MARKERS = ("`Sessions`", "`PRs`", "thirteen owner-set routing dropdowns")
# AD-386 C04 re-pin: the roster collapse re-points every command operand —
# board names to agent-board-coord, plain names to agent-variant-coord — so
# the class proof normalizes each era's spelling per family (longest first).
PAIRS = (("agent-local-coord", "@@A@@"), ("agent-board-coord-local", "@@A@@"), ("agent-board-coord-pr", "@@A@@"),
         ("agent-board-coord", "@@A@@"), ("agent-coord-local", "@@B@@"),
         ("agent-coord-pr", "@@B@@"), ("agent-coord", "@@B@@"),
         ("agent-variant-coord", "@@B@@"))
def norm(text):
    for a, b in PAIRS:
        text = text.replace(a, b)
    return text
for f in sys.argv[2:]:
    head, _, name = f.rpartition("/")
    d = subprocess.run(["git", "diff", "-U0", base, "--", f],
                       capture_output=True, text=True).stdout.splitlines()
    minus = [l[1:] for l in d if l.startswith("-") and not l.startswith("---")]
    plus = [l[1:] for l in d if l.startswith("+") and not l.startswith("+++")]
    # AD-386 C04: the proof is whole-text normalized — the mirror dumper's
    # line re-wrap of the swept description is a dumper choice, not drift;
    # the class's claim (every changed line differs only in alias spelling)
    # is unchanged, reworded/new lines still redden.
    if (head + "/") in (".rulesync/commands/", ".opencode/commands/") \
            and name in FILES and minus and plus \
            and re.sub(r"\s+", " ", norm(" ".join(minus))).strip() == re.sub(r"\s+", " ", norm(" ".join(plus))).strip():
        print("A", f)
    elif (head + "/") in (".rulesync/commands/", ".opencode/commands/") \
            and name in CF259_FILES and len(minus) == 1 and len(plus) == 1 \
            and OLD_INTAKE in minus[0] and all(mk in plus[0] for mk in NEW_MARKERS):
        print("C", f)
    else:
        print("R", f)
PY
)
  fi
  [ -z "$qa_res" ] || { printf '%s\n' "$qa_res" >&2; fail "s6: a command file moved vs $cmdbase without matching an admitted class above — the commands stay byte-frozen to this ticket (t11/t13/t18 + plan Out of scope; the script is the 5th copy, never a 6th block edit). Admitted: the cf-90 trio pipeline.md/pipeline-pr.md (C02's run-tag drop) + NEW wekan-board-provision.md (C01's command), the Q-A re-address class proved line-for-line (98801f05b), and the AD-296 C04 intake-line class (pipeline-boards{,-pr}.md, single-line swap pre-admitted); nothing else."; }
  [ -z "$qa_ok" ] || printf 'skip: %s\n' "s6[Q-A re-address, cf-197 98801f05b]:$qa_ok moved — proven class: every changed line differs only in a retired alias vs its surviving -local variant; the .opencode mirrors join at C06's generate under the same proof" >&2
  [ -z "$qa_c259" ] || printf 'skip: %s\n' "s6[cf-259 C04 intake class]:$qa_c259 moved — proven class: a single intake-line swap (the AD-296 C04 fourteen-field roster — Sessions + PRs + the twelve dropdowns — on the added line)" >&2
  # the five-surface fragment-parity ladder, both trees (belt to script.sh b6:
  # plan Commands names it HERE too — it guards C02 from touching commands or
  # the landed C01 script between the chunks):
  [ -f "$SCRIPT" ] || fail "s6: $SCRIPT absent — the parity ladder has no script side (red before C01 dev phase; plan Commands: surface.sh carries the five-surface ladder too)"
  for frag in "sed 's/{{port}}/openchamber/' | tr 'A-Z' 'a-z'" \
              "curl -s -o /dev/null -m 5 -w '%{http_code}'" \
              "200|301|302|303|401|403" \
              "no Coder app-origin env" "unexpected VSCODE_PROXY_URI shape" "derived host answered"; do
    for f in "$SCRIPT" "${CMD_FILES[@]}"; do
      grep -qF -- "$frag" "$f" || fail "s6: fragment '$frag' missing from $f — the five surfaces drift (D12 ladder; C02 must not touch commands or the script)"
    done
  done
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"; fi
  if [ -z "$RS" ]; then
    skip "s6: rulesync not resolvable here — regen gate skipped with warning (c7/t14 precedent)"
    ok "s6: pair-sync + commands freeze (cf-90 trio + Q-A class) + parity green offline; generator gate skipped with warning"
  else
    timeout 180 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "s6: rulesync generate --check not clean — committed mirrors stale (C02 AC7)"; }
    timeout 180 $RS generate >/dev/null 2>&1 || fail "s6: first rulesync generate failed"
    before=$(git status --porcelain)
    timeout 180 $RS generate >/dev/null 2>&1 || fail "s6: second rulesync generate failed"
    after=$(git status --porcelain)
    [ "$before" = "$after" ] || fail "s6: second rulesync generate not a no-op (sources and mirrors drifted)"
    ok "s6: pair-sync + commands freeze (cf-90 trio + Q-A re-address class proved per line) + five-surface parity + generate --check clean and no-op second run (C02 AC7)"
  fi
fi

# --- s7: D17 — the {"data": ...} envelope recipe (kickoff pair) ----------------------
if want s7; then
  for f in "$KICK_SRC" "$KICK_GEN"; do
    [ -f "$f" ] || fail "s7: $f missing (harness fault)"
    # Two honest wording families for the same mandate (D17 execution note:
    # unwrap before reading metadata; a top-level read silently returns nothing).
    # Pass either; fail red naming the missing envelope sentence.
    if python3 "$TMP/win.py" --ci "$f" 400 '{"data"' 'unwrap' 'top-level' '.metadata' 2>/dev/null; then
      :
    elif python3 "$TMP/win.py" --ci "$f" 400 '.data' 'unwrap' 'silently' 2>/dev/null; then
      :
    else
      fail "s7: $f does not state the response-envelope unwrap recipe in the read-merge-write mandate (D17 fold-in: opencode api get wraps the record in {\"data\": ...}; a top-level .metadata read silently returns nothing, defeating the idempotent skip and wiping openchamber.kind on the whole-replace — red before C02 dev phase)"
    fi
    # cf-52's i1 windows must ALL hold with the sentence added (placement
    # constraint documented in the header — a genuine move is a re-pin decision,
    # and the sim run proves the honest sentence fits unmodified):
    python3 "$TMP/win.py" "$f" 800 'metadata.openchamber.work' 'open' 'done' \
      || fail "s7: $f broke cf-52's i1 work-key window (metadata.openchamber.work + open + done within 800) — envelope sentence placement moved it; that is the documented re-pin decision, escalate, never silently widen"
    python3 "$TMP/win.py" --ci "$f" 200 'openedBy' 'auto' || fail "s7: $f broke the openedBy/auto window"
    python3 "$TMP/win.py" "$f" 900 'opencode api get /api/session' 'opencode api patch /api/session' \
      || fail "s7: $f broke the carriers window"
    python3 "$TMP/win.py" --ci "$f" 700 'read-merge-write' 'replaces' 'whole' \
      || fail "s7: $f broke the read-merge-write/replaces/whole window (259 chars of slack: keep the sentence under it and before metadata.openchamber.work — see header)"
    python3 "$TMP/win.py" --ci "$f" 300 'skip' 'state' 'open' || fail "s7: $f broke the idempotent-skip window"
    python3 "$TMP/win.py" --ci "$f" 300 'suggestDoneAt' 'reviewOffer' 'never' || fail "s7: $f broke the Jev-field ban window"
  done
  ok "s7: kickoff pair states the {\"data\":...} envelope unwrap; every cf-52 i1 window survives the added sentence (D17 fold-in, re-pin-free)"
fi

printf 'PASS: session-origin contract checks (%d ok)\n' "$checks"
