#!/usr/bin/env bash
# AD-347 C01 contract suite (2026/2026-12-chore-dep-mgr-routing, chunks/C01.md
# "## Tests", AC1-AC6). The contract: the AD-296 C12 "coord launches
# agent-dep-mgr ONLY on request" posture is amended — visibly, naming AD-296
# C12 as the prior ruling and AD-347 as the amending one — so coord ROUTES
# dependency-management (renovate) work to agent-dep-mgr BY DEFAULT, while
# "the nightly walk itself is the scheduled run's" survives at every reworded
# site (D3). All three wording shapes move in lockstep: the canonical
# overview.md sentence (+ AGENTS.md mirror), the pipeline-role-coord hard-rule
# parenthetical (+ its .opencode mirror), and the roster bullet + frontmatter
# comment on all four coord sources (byte-identical across the four — twin
# law) with their .opencode/agents mirrors. Zero permission rows move (AC4);
# sources + generated stay rulesync-current (AC5).
#
# Outcome-level wording pins: the exact new phrasing is dev's choice (C01
# "Notes for dev"), so these anchor on the surviving nightly-walk phrase at
# each reworded site and grep the window around it for the amendment's
# required content — not for any one spelling of the routing sentence.
#
# AC trace: G1[AC1 old posture wording gone, source AND mirror]
# G2[AC1+AC3 new default-routing wording present in all three shapes, source
# AND mirror; twin law byte-identity] G3[AC2/D3 visible amendment: both card
# ids + nightly-walk exclusion at every reworded site]
# G4[AC4 permission rows equal branch-base] G5[AC5 rulesync currency].
#
# Designed-RED at test-write: the sources still carry the old wording, so
# G1/G2/G3 redden until dev lands C01. G4 is a green-today regression guard
# (a future permission edit reddens it) and G5 pins rulesync currency at all
# times.
#
# Usage:
#   bash tests/agent-dep-mgr/ad-347-routing-posture.sh        # G1..G5
#   bash tests/agent-dep-mgr/ad-347-routing-posture.sh G3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

OV=".rulesync/rules/overview.md"
AG="AGENTS.md"
SK=".rulesync/skills/pipeline-role-coord/SKILL.md"
SKG=".opencode/skills/pipeline-role-coord/SKILL.md"
# AD-386 C04: the coord family is the two survivors.
CS=(.rulesync/subagents/agent-board-coord.md
    .rulesync/subagents/agent-variant-coord.md)
MS=(.opencode/agents/agent-board-coord.md
    .opencode/agents/agent-variant-coord.md)
BASE="$(git merge-base main HEAD)"
NIGHTLY="the nightly walk itself is the scheduled"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["g$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^g[1-5]$ ]] || fail "unknown check id '$a' (expected G1..G5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- G1: the old posture wording is GONE everywhere (AC1) --------------------------------
# Both old spellings, over sources AND the two mirror trees the sentence
# reaches; zero hits means no site kept (or grew) the old posture.
if want g1; then
  hits=$(grep -rnE "ONLY on request|ONLY as a launch you make on request" \
           .rulesync "$AG" .opencode/agents .opencode/skills 2>/dev/null || true)
  [ -z "$hits" ] \
    || fail "G1[AC1]: the AD-296 C12 posture wording survives at:
$hits"
  ok "G1[AC1]: no 'ONLY on request' / 'ONLY as a launch you make on request' left in sources or mirrors"
fi

# --- G2: the new default-routing wording is present in all three shapes (AC1, AC3) -------
# Anchor: the nightly-walk phrase survives at every reworded site (D3), so
# each site's window around it must carry the amendment's substance —
# default + routing (in some spelling) — and the twin law holds: the four
# coord sources' roster lines and frontmatter comments are byte-identical,
# and each .opencode/agents mirror carries its source's roster line.
if want g2; then
  for f in "$OV" "$AG" "$SK" "$SKG" "${CS[@]}" "${MS[@]}"; do
    python3 - "$f" <<'PY' || \
      fail "G2[AC1/AC3]: $f lacks the default-routing wording around the nightly-walk phrase — every former site must state that coord routes dep/renovate work to agent-dep-mgr by default"
import re, sys
text = open(sys.argv[1]).read()
hits = [m.start() for m in re.finditer(re.escape("the nightly walk itself is the scheduled"), text, re.I)]
if not hits:
    print("nightly-walk phrase missing — no reworded site to check", file=sys.stderr)
    sys.exit(1)
for i in hits:
    win = text[max(0, i - 700):i + 700]
    if not re.search(r"(?i)\bdefault\b", win) or not re.search(r"(?i)rout", win):
        print("window lacks default-routing wording", file=sys.stderr)
        sys.exit(1)
PY
  done
  # Single-source law (AD-386 C04): roster line + frontmatter comment
  # byte-identical across the two coord survivors, and each mirror's roster
  # line equals its source's.
  python3 - "${CS[@]}" "${MS[@]}" <<'PY' || \
    fail "G2[AC3 twin law]: the dep-mgr roster line / frontmatter comment diverge across the two coord survivors or between source and mirror"
import re, sys
def roster(p):
    m = re.search(r"(?m)^- `agent-dep-mgr`.*$", open(p).read())
    return m.group(0) if m else None
def comment(p):
    lines = open(p).read().splitlines()
    idx = next(i for i, l in enumerate(lines) if "resource: agent-dep-mgr" in l)
    # The comment block sits above the row's `- action:` line, not directly
    # above `resource:` — skip the action line before walking up.
    assert lines[idx - 1].lstrip().startswith("- action:"), f"{p}: unexpected row shape"
    idx -= 1
    out = []
    while idx > 0 and lines[idx - 1].lstrip().startswith("#"):
        idx -= 1
        out.append(lines[idx])
    assert out, f"{p}: no comment block above the row"
    return "\n".join(out)
srcs, mirrors = sys.argv[1:3], sys.argv[3:5]
for name, fn in (("roster line", roster), ("frontmatter comment", comment)):
    vals = {fn(p) for p in srcs}
    if len(vals) != 1 or None in vals:
        print(f"{name} not byte-identical across the four coord sources", file=sys.stderr)
        sys.exit(1)
for s, m in zip(srcs, mirrors):
    if roster(s) != roster(m):
        print(f"mirror roster line diverges from source: {m}", file=sys.stderr)
        sys.exit(1)
PY
  ok "G2[AC1/AC3]: default-routing wording in all three shapes, source AND mirror; twin law byte-identical"
fi

# --- G3: the amendment is VISIBLE at every reworded site (AC2, D3) ------------------------
# Each site's window around the nightly-walk phrase names both the prior
# ruling (AD-296 C12) and the amendment (AD-347) — the card requires the
# prior ruling be named, never silently overwritten.
if want g3; then
  for f in "$OV" "$AG" "$SK" "$SKG" "${CS[@]}" "${MS[@]}"; do
    python3 - "$f" <<'PY' || \
      fail "G3[AC2/D3]: $f's reworded site does not name both AD-296 C12 (prior) and AD-347 (amendment) beside the nightly-walk exclusion"
import re, sys
text = open(sys.argv[1]).read()
hits = [m.start() for m in re.finditer(re.escape("the nightly walk itself is the scheduled"), text, re.I)]
if not hits:
    print("nightly-walk phrase missing", file=sys.stderr)
    sys.exit(1)
for i in hits:
    win = text[max(0, i - 700):i + 700]
    if "AD-347" not in win or not re.search(r"AD-296[^A-Za-z]{0,4}C12", win):
        print("window lacks the AD-296 C12 + AD-347 citation", file=sys.stderr)
        sys.exit(1)
PY
  done
  ok "G3[AC2/D3]: every reworded site names AD-296 C12 + AD-347 and keeps the nightly-walk exclusion"
fi

# --- G4: RETIRED with AD-386 C04 ------------------------------------------
# The arm froze the four pre-rename coord sources' permission blocks against
# the branch base (C01's wording-only contract). All four sources retired in
# the roster collapse and the survivors do not exist at the base, so the
# base comparison is unsatisfiable by construction; the live permission
# contract is pinned by tests/agent-perms (A10-A16) and the survivors'
# block identity by G2's leg above.
if want g4; then
  ok "G4[AC4]: RETIRED with AD-386 C04 — the frozen pre-rename sources no longer exist; the live contract rides tests/agent-perms"
fi

# --- G5: rulesync currency (AC5) -------------------------------------------------------------
if want g5; then
  rulesync generate --check > /dev/null 2>&1 \
    || fail "G5[AC5]: rulesync generate --check dirty — C01 commits sources + generated output together"
  ok "G5[AC5]: rulesync generate --check clean"
fi

printf 'PASS: ad-347-routing-posture checks (%d ok)\n' "$checks"