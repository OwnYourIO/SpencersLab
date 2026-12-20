#!/usr/bin/env bash
# Shared harness for the per-chunk suites of ticket cf-194 (one script per
# chunk C01..C09 in this directory; C10's arms are node tests under
# tests/opencode/). Every script here pins the chunk's accepted END STATE, so
# an arm is red until its chunk lands and green afterwards — a red arm is the
# designed posture, not a harness fault.
#
# Conventions inherited from the sibling suites: `ok` / `fail` / `skip` line
# output, exit 1 on the first failure, artifacts kept under
# /tmp/opencode/cf194-* when a run fails, offline determinism (no board call,
# no server, no cluster).
#
# BASE is the diff base the changed-path arms measure against: the merge-base
# with origin/main when it resolves, HEAD otherwise, overridable with BASE=.
# CF194_RUN_SUITES=1 additionally runs the existing suites a chunk's gate is
# measured against (slow: the scope-walker arms regenerate through rulesync).

set -euo pipefail

CF194_ROOT=$(git rev-parse --show-toplevel)
cd "$CF194_ROOT"

FOLDER=".agents/plans/2026/2026-12-cf-194-bug-card-runner-tools-registration"
RULE_LIVE="$FOLDER/RULE-LIVE-KXjnRdcYeYMyrHa6q.json"
ARTIFACT="$FOLDER/board-rules-v12.78-kickoff-merge-2rule.json"
DESIGN_NOTE="$FOLDER/S5-DESIGN-NOTE.md"

BOARD_SRC=".rulesync/skills/boards/SKILL.md"
BOARD_GEN=".opencode/skills/boards/SKILL.md"
RECON_SRC=".rulesync/subagents/agent-card-reconcile.md"
RECON_GEN=".opencode/agents/agent-card-reconcile.md"
# OQ-2 (2026-12-15, cf-179 Q-A): COORD_SRC retired with the alias source
# agent-board-coord.md — the surviving pair is the twins below.
# AD-386 C04: the twin pair gives way to the two survivors (the roster
# collapse's one-block law pairs them).
COORD_LOCAL_SRC=".rulesync/subagents/agent-board-coord.md"
COORD_PR_SRC=".rulesync/subagents/agent-variant-coord.md"
DEV_PR_SRC=".rulesync/subagents/agent-dev.md"  # AD-296 C03: the single implementer
DEV_PR_GEN=".opencode/agents/agent-dev.md"
MODELS_SRC=".rulesync/skills/pipeline-models/SKILL.md"
MODELS_GEN=".opencode/skills/pipeline-models/SKILL.md"
KICK_SRC=".rulesync/skills/pipeline-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/pipeline-kickoff/SKILL.md"
LOOP_FILE=".agents/loops/card-reconcile.md"
CONFIGC=".opencode/opencode.jsonc"
PERMS_SH="tests/agent-perms/surface.sh"
STANDALONE_SH="tests/standalone-agents/surface.sh"
NOOP_SH="tests/noop-marker/surface.sh"
GATE_SH="tests/agent-board-coord/gate.sh"
RULESYNC_SH="tests/agent-board-coord/rulesync-surface.sh"
AGENTSMD_SH="tests/agent-board-coord/agents-md.sh"
SERVER_PY="containers/wekan-mcp/wekan_mcp/server.py"

# The boards body size line — ONE number governs (D90, owner ruling
# 2026-12-10; D92, owner ruling 2026-12-15). History: 100 000 existed because
# tool_output.max_bytes TRUNCATED the file at the cap; C04 raised the cap to
# 160 000 and D84 moved the line to 102 400 to keep the split compelling. D90
# retired the ceremony: the split is mathematically dead on main's canonical
# body (leg B proved the raw-body-pinned floor sits at ~112 KB across six
# empirical attempts), an unsplit 148 736 B body delivers complete, and the
# line now equals BODY_LAND_BYTES by ruling. D92 (2026-12-15): main grew the
# body on its own to 163 747 B and kept growing — the line AND the cap were
# both undershooting the contract they guard — so the owner raised the line to
# 170 000 and the cap to 175 000 together (the source half landed 5e9295d66).
# What the arm still enforces is a REAL ceiling, not a tautology: the body must
# stay strictly under the runtime cap (z2: this line < 175 000, leaving the
# transition room the cap read measures), the headroom legs (z3 after the C09
# detector fires, c09 p6, c10 x3) compare the measured body against THIS value
# with the slack floor below, and the mirror stays derived (D69). A future move
# of this number is a dated owner ruling, like each one before it.
# AD-314 (2026-12-18, coord ruling recorded in the ticket's DECISIONS.md): the
# line moved 170 000 -> 200 000 because the C01 prose delta pushed the body past
# it — the runtime cap rose in the same round (.opencode/opencode.jsonc
# max_bytes 175 000 -> 205 000, dev 61ecd7778), keeping this line strictly under
# the cap as z2 requires.
DISCIPLINE_BYTES=200000
# Body-room slack (the discharged C10 reservation). Origin: this constant
# reserved headroom for C10's same-bytes rewrite of the verdict-rule paragraph
# (owner ruling 2026-12-10 on the C07 reviewer's measurement; the planning-time
# 2 000 B figure and the 100 000-era arithmetic it rode are ledger history —
# DECISIONS D75/D83/D84 carry the record). Discharged at d002ac802: the
# paragraph landed 971 -> 1029 B (+58 B, inside the then-64 B figure; the
# commit's whole-body cost was +84 B including its one other 26 B line edit).
# It has since survived two ceiling moves as a standing MINIMUM-margin floor,
# no longer a named sub-allocation (D75): 16 B is the largest power of two that
# kept the final review's three clause corrections (top ask 170 B) inside the
# D84-era 102 400 ceiling, and keeping it is harmless and deliberately boring —
# it holds the headroom legs absolute and non-tautological (a body at exactly
# DISCIPLINE_BYTES must still redden: headroom 0 < 16). RECON baseline,
# re-measured at D92 (2026-12-15): source 167 997 B / mirror 168 056 B, real
# margin 170 000 - 167 997 = 2 003 B, effective ceiling 170 000 - 16 = 169 984
# after the reserve; z3/p6/x3 read GREEN on the unsplit canonical body, and
# the next move here still needs a fresh measurement, not habit.
C10_RESERVE_BYTES=16
# DERIVED from DISCIPLINE_BYTES, never hand-set (D90, owner ruling 2026-12-10:
# "one number governs" — the landing ceiling and the size line now EQUAL each
# other on the unsplit canonical body; two hand-maintained numbers that must
# agree are this card's own defect class, D69). History the derivation
# encodes: the landing figure was owner-raised to this value on 2026-12-09
# (C04 leg) as the "a C04-sized landing must not exceed this" gate; D90 folded
# the discipline line up to it and retired the split ceremony. The headroom
# legs (z3's, c09 p6, c10 x3) all hang off DISCIPLINE_BYTES; MIRROR_LAND_BYTES
# below derives from this one.
BODY_LAND_BYTES=$DISCIPLINE_BYTES
# Derived, never hand-set (owner ruling 2026-12-09, D55 round): the mirror is the
# generated copy of the SAME document, so its only legitimate difference from the
# source is rulesync's frontmatter overhead — measured at +51 B (129 783 -> 129 834)
# and +50 B (96 497 -> 96 547). A second hand-maintained ceiling would silently
# disagree with the landing figure the moment either moved, and two constants that
# must agree but are maintained apart are this card's own defect class.
#
# The mirror leg can carry that relationship rather than an independent ceiling
# because the mirror is transitively bounded: z3's discipline leg binds the SOURCE
# body, and the mirror is source + ~51 B, so a mirror can never drift past the
# discipline line unnoticed.
MIRROR_LAND_BYTES=$((BODY_LAND_BYTES + 100))
REF_MAX_BYTES=16000

CHECKS=0
FAILED=0
ok() { CHECKS=$((CHECKS + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { CHECKS=$((CHECKS + 1)); printf 'skip: %s\n' "$1"; }

TMP=$(mktemp -d /tmp/opencode/cf194-XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }

# ---------------------------------------------------------------------------
# The canonical split-skill reader for the cf194 harness.
#
# Hoist rule, applied 2026-12-09: a helper is shared here only where the source
# relationship ALREADY exists — the ten tests/cf194/*.sh suites source this file,
# so they get one implementation. The permanent suites that also read the boards
# skill (tests/boards-deps, dispatcher, cf90-ledger, cf140-forge, pipeline-models,
# agent-board-coord/rulesync-surface, session-origin, wekan-mcp/{board-context,
# create-card-position,slug-stack}) source nothing and run standalone by design;
# making them source a per-ticket harness (which also defines ticket-scoped paths
# like BASE, RUN_SUITES and the chunk's file list) would trade three harmless
# copies for a cross-directory dependency that breaks standalone runs and drags
# every suite into every ticket edit. Those suites therefore keep byte-identical
# local copies of this function.
#
# Contract, and the property that makes it honest: the reconstruction reproduces
# the PRE-SPLIT document. Measured against the pre-split body it differs by one
# blank line per spliced section and nothing else — 129 794 B against 129 783 B,
# eleven added blank lines, zero changed words. Re-measure after any edit here.
# The loaded-skill view of one skill directory: SKILL.md plus each references/*.md
# section, in sorted order, with the reference heading depth (###) re-levelled to
# the body's (##) and each file's preamble dropped. A superset of the body, so it
# reads identically on a tree where no split happened.
skill_doc() { # skill_doc <skill-dir> <out-file>
  # The split skill as ONE document: every reference section is spliced back under
  # the body heading that now carries only a one-line pointer, so what a suite reads
  # has the body's order, the body's headings and each moved section's verbatim
  # content in the place it was written. Measured against the pre-split body, the
  # reconstruction differs by nothing but one blank line per spliced section — no
  # word changes, no reordering, no invented text. A section that is not a stub (or
  # a stub a later chunk replaced with prose) is left untouched, so this is a no-op
  # on a tree where the split never happened. Splicing rather than concatenating is
  # the point: a plain body+references concatenation leaves the body's stub heading
  # first, and every section extractor here takes the FIRST match, so it would read
  # the pointer line and report the contract as missing.
  python3 - "$1" <<'PY' > "$2"
import re, sys
from pathlib import Path
d = Path(sys.argv[1])
text = (d / "SKILL.md").read_text(encoding="utf-8")
sections = {}
rdir = d / "references"
if rdir.is_dir():
    for f in sorted(rdir.glob("*.md")):
        parts = re.split(r"(?m)^###[ \t]+([^\n]+?)[ \t]*$", f.read_text(encoding="utf-8"))
        for i in range(1, len(parts) - 1, 2):
            sections[parts[i].strip()] = parts[i + 1]
# Section boundaries are headings AFTER the closing frontmatter fence, so a YAML
# comment can never read as one.
start = text.index("\n---\n", 4) + 5 if text.startswith("---\n") else 0
marks = [start + m.start() for m in re.finditer(r"(?m)^#{1,6}[ \t]+\S.*$", text[start:])] + [len(text)]
out = [text[:marks[0]]]
for i in range(len(marks) - 1):
    seg = text[marks[i]:marks[i + 1]]
    head, _, rest = seg.partition("\n")
    title = re.sub(r"^#{1,6}[ \t]+", "", head).strip()
    para = [l for l in rest.split("\n") if l.strip()]
    if title in sections and len(para) == 1 and "](references/" in para[0]:
        out.append(head + "\n" + sections[title].rstrip("\n") + "\n\n")
    else:
        out.append(seg)
sys.stdout.write("".join(out))
PY
}
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

BASE="${BASE:-$(git merge-base origin/main HEAD 2>/dev/null || true)}"
[ -n "$BASE" ] || BASE=HEAD
RUN_SUITES="${CF194_RUN_SUITES:-0}"

cat >"$TMP/lib.py" <<'PY'
"""Parsers the cf-194 chunk suites share. One subcommand per read, JSON out."""
import fnmatch
import importlib.util
import json
import re
import sys


def die(msg):
    print(msg, file=sys.stderr)
    sys.exit(3)


def frontmatter(path):
    text = open(path, encoding="utf-8").read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        die(f"{path}: no YAML frontmatter block")
    import yaml

    return yaml.safe_load(m.group(1)) or {}


def perms(path):
    fm = frontmatter(path)
    outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
    return outer.get("permissions") or fm.get("permissions") or []


def window(path, arm):
    """The text of a suite's `if want <arm>; then ... fi` block. The scope
    walkers keep their admit patterns inside that block, so a file-global grep
    would let an unrelated comment pass as an admit."""
    text = open(path, encoding="utf-8").read()
    lines = text.splitlines()
    start = None
    for i, line in enumerate(lines):
        if re.match(r"^if want %s; then\s*$" % re.escape(arm), line):
            start = i
            break
    if start is None:
        die(f"{path}: no `if want {arm}; then` block")
    for j in range(start + 1, len(lines)):
        if lines[j] == "fi":
            return "\n".join(lines[start:j + 1])
    die(f"{path}: unterminated `if want {arm}` block")


def spec():
    """The provisioning engine's declarative home, read through its own module
    (the same import scripts/board-checklist-backfill.py:load_generation uses),
    so the suites never restate a vocabulary."""
    source = "scripts/provision-board.py"
    module_spec = importlib.util.spec_from_file_location("provision_board", source)
    module = importlib.util.module_from_spec(module_spec)
    module_spec.loader.exec_module(module)
    return {
        "CHECKLIST_SPEC": module.CHECKLIST_SPEC,
        "LIFECYCLE_ITEMS": module.LIFECYCLE_ITEMS,
        "RULES_ARTIFACT": module.RULES_ARTIFACT,
        "HITL_ITEMS": getattr(module, "HITL_ITEMS", None),
    }


def cap():
    """tool_output.max_bytes, read out of the config the runtime reads."""
    out = {}
    for line in open(sys.argv[2], encoding="utf-8"):
        m = re.search(r'"max_bytes"\s*:\s*(\d+)', line)
        if m:
            out["max_bytes"] = int(m.group(1))
    if "max_bytes" not in out:
        die("no tool_output.max_bytes in " + sys.argv[2])
    return out


CMD = sys.argv[1]
if CMD == "window":
    print(window(sys.argv[2], sys.argv[3]))
elif CMD == "perms":
    print(json.dumps(perms(sys.argv[2])))
elif CMD == "spec":
    print(json.dumps(spec()))
elif CMD == "cap":
    print(json.dumps(cap()))
else:
    die(f"unknown lib.py command {CMD!r}")
PY

py() { python3 "$TMP/lib.py" "$@"; }

# A backtick inside a DOUBLE-quoted string is a COMMAND SUBSTITUTION: a suite
# line meant as a label would then run whatever it names (this harness once ran
# 'git add' over the whole tree from one backticked ok message). Quoted here-
# docs and single-quoted strings never expand, so they are skipped; $() stays
# allowed because it is written where a command belongs and reads as one.
python3 - "${BASH_SOURCE[1]:-}" <<'PYPY' || exit 2
import re, sys
path = sys.argv[1]
if not path:
    sys.exit(0)
lines = open(path, encoding="utf-8").read().splitlines()
heredoc = re.compile(r"<<-?\s*(['\"])([A-Za-z_][A-Za-z_0-9]*)\1")
flag = re.compile(r'"[^"\n]*"')
bad = []
i = 0
while i < len(lines):
    line = lines[i]
    for q in flag.finditer(line):
        if "`" in q.group(0):
            bad.append(f"{path}:{i + 1}: {line.strip()}")
            break
    m = heredoc.search(line)
    if m:
        delim = m.group(2)
        i += 1
        while i < len(lines) and lines[i].strip() != delim:
            i += 1
    i += 1
for b in bad:
    print(f"harness: backtick inside a double-quoted string — {b}", file=sys.stderr)
sys.exit(1 if bad else 0)
PYPY

changed_paths() {
  { git diff --name-only "$BASE" || true; git ls-files --others --exclude-standard; } | sort -u
}

run_suite() {
  # The gate is the existing suite list; slow because the scope walkers
  # regenerate, so it is opt-in (CF194_RUN_SUITES=1).
  [ "$RUN_SUITES" = "1" ] || { skip "suite run $* (set CF194_RUN_SUITES=1)"; return 0; }
  if bash "$@" >"$TMP/suite.log" 2>&1; then
    ok "suite $* pass"
  else
    tail -n 5 "$TMP/suite.log" >&2
    fail "suite $* failed (see $TMP/suite.log)"
  fi
}

# D89 recon base: the three changed-path walkers (agent-board-coord agents-md
# c7 / gate t14 / rulesync-surface c8) refuse to report a verdict without
# CHUNK_BASE (rc=2 harness refusal, main-era guard — they once defaulted to
# HEAD and passed vacuously on committed paths, the stale-accepting class).
# The reconciliation branch's base is its origin/main cut point, so the
# walkers diff exactly the reconciled deltas. Suites that do not read the
# variable are unaffected.
export CHUNK_BASE="${CHUNK_BASE:-$(git merge-base origin/main HEAD 2>/dev/null || true)}"
