#!/usr/bin/env bash
# cf-140 C02 — the AD-73 `session` custom-field retirement sweep pins (written
# ahead by agent-test; C02 dev makes a1 pass — the banner is the sanctioned
# shape: history keeps its body, gains a pointer).
#
# AD-73 (the owner's own card) asks for the sweep; cf-85 already retired the
# field's live consumers (the boards skill's retired-posture sentence is the
# single normative home). a1 pins the runbook banner; a2 pins the sweep's
# result: zero LIVE-contract instructions to read/write the `session` custom
# field. The scan targets CALL SHAPES (set/get/update_card_custom_field with a
# quoted field argument, and the imperative field-name construction), not mere
# mentions — the retired-posture sentences and the frozen-history parse-tolerance
# prose name the field without instructing a read/write, and they must stay
# (the posture sentence is the single home; the history prose is the read-
# tolerance law for split values).
#
# AC trace: a1[AC1 the runbook Step-1 retirement banner tokens] a2[AC2 the
# zero-live-contract-instruction sweep + single-home posture].
#
# Red posture: a1 designed-red until C02 dev prepends the banner; a2 green at
# HEAD (the sweep found zero — the arm is the standing guard). Each arm carries
# a fabricated-drift control.
#
# Offline-deterministic text pins; no server, no board call, no board mutation
# (AC5 — the field deletion is the owner's leg, never this chunk's).
#
# Usage:
#   bash tests/cf140-ad73/surface.sh           # a1 a2
#   bash tests/cf140-ad73/surface.sh a2       # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

RUNBOOK=".agents/plans/2026/2026-10-feat-board-coord-intake/2026-10-24-feat-board-coord-intake-board-automation-runbook.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf140-ad73-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for a in a1 a2; do WANT["$a"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^a[12]$ ]] || fail "unknown check id '$a' (expected a1..a2)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/sectwin.py" <<'PY'
# Window scoped to one heading's section (the sibling suites' convention): the
# banner tokens must read as the Step-1 passage — section-scoped to the next
# heading, so a token smuggled into a later step does not satisfy the pin.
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

cat >"$TMP/scan.py" <<'PY'
# The live-contract instruction scan (C02 Tasks sweep, testable shape): a line
# instructs a read/write of the `session` custom field when it carries a
# custom-field CALL with a quoted `session` argument (R1/R2 — the injection
# control's own shape) or an imperative verb within 40 chars of the backticked
# field name (R3). Mention without instruction — the retired-posture sentence,
# the frozen-history re-point note, the split-value read-tolerance prose —
# never matches: the scan is keyed to the instruction shape on purpose.
import re
import sys

PATTERNS = {
    "R1 write-call": r"(set|update)_card_custom_field[^\n]{0,200}[\"'`]session[\"'`]",
    "R2 read-call": r"get_card_custom_field[^\n]{0,200}[\"'`]session[\"'`]",
    "R3 imperative": r"(read|write|set|get|update)[^.\n]{0,40}`session`( custom )?field",
}

def scan(paths):
    hits = []
    for p in paths:
        # errors="replace" so a non-utf8 file (bytecode, a committed binary) is
        # scanned as text rather than raising: the caller reads a crash as a
        # contract hit, which accuses the tree of a violation it did not commit.
        t = open(p, encoding="utf8", errors="replace").read()
        for name, rx in PATTERNS.items():
            for i, line in enumerate(t.splitlines(), 1):
                if re.search(rx, line):
                    hits.append(f"{p}:{i}:{name}: {line.strip()[:100]}")
    return hits

# argv: <list-file> — one path per line (single invocation: no xargs splitting)
with open(sys.argv[1], encoding="utf8") as f:
    files = [l.strip() for l in f if l.strip()]
hits = scan(files)
for h in hits:
    print(h)
sys.exit(1 if hits else 0)
PY

# --- a1: the runbook Step-1 retirement banner (AC1) --------------------------
# C02 dev prepends the banner to the frozen-history runbook's Step 1 section
# (name the retirement, the current two-field roster, the posture home, the
# owner-owned deletion — the sanctioned shape; the body below stays byte-
# unchanged, which the frozen runbook is itself: this arm never checks the
# body, only the banner's presence in its section).
if want a1; then
  [ -f "$RUNBOOK" ] || fail "a1: $RUNBOOK missing (harness fault)"
  python3 "$TMP/sectwin.py" --ci "$RUNBOOK" 1500 'Step 1' \
    'retired by cf-85' 'never read, never written' 'ad-73' \
    || fail "a1[AC1]: the runbook's Step-1 section does not carry the retirement banner (retired by cf-85 + the never-read/never-written posture pointer + AD-73) — red before C02 dev prepends it"
  ok "a1[AC1]: the runbook Step-1 section carries the AD-73 retirement banner (cf-85 retirement + posture pointer, windowed)"
fi

# --- a2: the zero-live-contract-instruction sweep (AC2) ----------------------
# The four live-contract surfaces must not INSTRUCT a read/write of the
# `session` custom field; the boards skill's retired-posture sentence is the
# single home and the .agents/plans/ records are frozen history (both outside
# this scan's call-shape keying by construction).
if want a2; then
  # __pycache__ is excluded on purpose: any lane that imports a scripts/*.py drops
  # bytecode there, it is gitignored but NOT filtered by `find`, and a strict
  # utf-8 read of a .pyc raises UnicodeDecodeError — which this arm's else-branch
  # then reported as a live-contract VIOLATION, accusing the repo of a cf-85 flip
  # leftover that never existed (D48: a2's "designed red" was this crash).
  find .rulesync/skills .rulesync/subagents scripts .opencode/plugin -type f \
       -not -path '*/__pycache__/*' 2>/dev/null | sort >"$TMP/live.txt"
  [ -s "$TMP/live.txt" ] || fail "a2: the live-contract surface enumeration is empty (harness fault — the four directories must exist)"
  # (a) the sweep is zero at the live surface.
  if python3 "$TMP/scan.py" "$TMP/live.txt" >"$TMP/scan.out" 2>&1; then
    ok "a2[AC2 zero-leg]: no live-contract file (.rulesync/skills, .rulesync/subagents, scripts, .opencode/plugin) instructs a read/write of the \`session\` custom field"
  else
    cat "$TMP/scan.out" >&2
    fail "a2[AC2]: a live-contract surface instructs a read/write of the \`session\` custom field (hits above) — the cf-85 flip left a consumer behind; the single home is the boards skill's retired-posture sentence"
  fi
  # (b) fabricated-drift control: inject a call-shape instruction into a temp
  # copy of a skill file — the scan must catch it (an uncaught mutant means
  # the sweep cannot see its own failure class).
  cp .rulesync/skills/boards/SKILL.md "$TMP/boards-drift.md"
  printf '\n  - Drift fixture: restore the retired state by calling `set_card_custom_field(boardId, cardId, "session", "<legacy-id>")` to re-record the link.\n' >>"$TMP/boards-drift.md"
  { cat "$TMP/live.txt"; printf '%s\n' "$TMP/boards-drift.md"; } >"$TMP/live-drift.txt"
  if python3 "$TMP/scan.py" "$TMP/live-drift.txt" >"$TMP/scan-drift.out" 2>&1; then
    fail "a2 control: the injected 'set_card_custom_field ... \"session\"' instruction was not caught — the sweep cannot see its own failure class (vacuous)"
  fi
  ok "a2[AC2]: the sweep is zero on the live surface and catches the injected call-shape instruction (the single home stays the retired-posture sentence)"
fi

printf 'cf140-ad73: %s checks passed, %s failed\n' "$checks" "$FAILED"
[ "$FAILED" -eq 0 ]
