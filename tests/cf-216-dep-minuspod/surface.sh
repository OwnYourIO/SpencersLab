#!/usr/bin/env bash
# AD-216 C01 — RESEARCH-outcome record + no-repo-change proofs
# (2026/2026-12-cf-216-dep-minuspod-v2-104-17, C01).
#
# This chunk ships one docs artifact (`OUTCOME.md` in the ticket folder) and must
# leave the repo otherwise untouched — the dep verdict is "no repo configuration
# changes required", the bump itself is Renovate PR #129's content, and the merge
# is human-owned. So the suite is two-shaped: X1/X5 pin the artifact's required
# content, X2/X3/X4/X6 prove the repo did NOT move (pin intact, no renovate rule,
# no out-of-folder edits, charts untouched => the helm belt stays skipped).
#
# AC trace:
#   X1[C01 AC1] OUTCOME.md exists and names the owner-ruled target (2.104.23-cpu,
#               tension recorded as owner-ruled), the NEEDS REVIEW recommendation,
#               the operator pre-merge checks, the Round-3 verdicts, the post-merge
#               watch items and the human-owned legs — each cited to RESEARCH.md
#   X2[C01 AC2] charts/minuspod/values.yaml still pins `tag: 2.102.26-cpu`
#   X3[C01 AC3] renovate.json has zero minuspod/ttlequals hits
#   X4[C01 AC4] git status: every changed path lives in the ticket folder (or in
#               this suite's own dir); zero modifications elsewhere
#   X5[C01 AC5] OUTCOME.md records the read-only PR #129 comment verification
#               (comment present + date)
#   X6[plan Commands, conditional helm belt] helm lint/template charts/minuspod
#               run ONLY if something under charts/ changed; expected posture is
#               untouched, so the arm normally skips
#
# Red posture: X1/X5 are red until C01 lands (OUTCOME.md does not exist yet);
# X2/X3/X6-skip are green today and must STAY green — a redness there IS the
# scope violation the chunk forbids, not a test defect. X4 whitelists this
# suite's dir because the suite must exist uncommitted while dev works.
# Needle wording is grounded in the chunk's own task text (dev cites RESEARCH.md
# rounds and the resolved Q-list), so a faithful OUTCOME.md passes without
# guessing dev's prose.
#
# Offline-deterministic except X6 (helm needs ~/.local/bin on PATH).
#
# Usage:
#   bash tests/cf-216-dep-minuspod/surface.sh          # X1..X6
#   bash tests/cf-216-dep-minuspod/surface.sh X1 X4    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

FOLDER=".agents/plans/2026/2026-12-cf-216-dep-minuspod-v2-104-17"
OUTCOME="$FOLDER/OUTCOME.md"
SUITE_DIR="tests/cf-216-dep-minuspod"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["x$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^x[1-6]$ ]] || fail "unknown check id '$a' (expected X1..X6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Case-insensitive needle presence in a file; fails with the missing needle.
want_in_file() {
  local path="$1"; shift
  for n in "$@"; do
    grep -qiF -- "$n" "$path" || fail "$path: missing needle '$n'"
  done
  ok "$path names: $*"
}

# --- X1/C01 AC1: the outcome artifact ---------------------------------------
if want x1; then
  [ -f "$OUTCOME" ] || fail "C01 AC1: $OUTCOME does not exist yet"
  want_in_file "$OUTCOME" \
    "2.104.23-cpu" \
    "NEEDS REVIEW" \
    "owner-ruled" \
    "RESEARCH.md" \
    "disk" \
    "AdSieve" \
    "Q4" \
    "Q5" \
    "watch" \
    "human-owned"
fi

# --- X2/C01 AC2: the image pin is untouched ----------------------------------
if want x2; then
  pins=$(grep -n "tag:" charts/minuspod/values.yaml | sed 's/^[0-9]*:[[:space:]]*//')
  [ "$pins" = "tag: 2.102.26-cpu" ] \
    || fail "C01 AC2: values.yaml tag line moved: '$pins' (expected exactly 'tag: 2.102.26-cpu')"
  ok "C01 AC2: charts/minuspod/values.yaml still pins tag: 2.102.26-cpu"
fi

# --- X3/C01 AC3: no renovate.json rule was added ------------------------------
if want x3; then
  hits=$(grep -ci "minuspod\|ttlequals" renovate.json || true)
  [ "$hits" = "0" ] || fail "C01 AC3: renovate.json carries $hits minuspod/ttlequals hit(s); the verdict requires no rule"
  ok "C01 AC3: renovate.json has zero minuspod/ttlequals hits"
fi

# --- X4/C01 AC4: zero edits outside the ticket folder -------------------------
if want x4; then
  # porcelain paths carry rename arrows; the post-rename path is the one that
  # matters for the scope test.
  # A fully committed tree reads empty and trivially satisfies AC4 (nothing
  # outside the folder changed); only a non-empty line list needs testing.
  dirty=$(git status --porcelain | sed -E 's/^...//; s/.* -> //')
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      "$FOLDER"/*|"$SUITE_DIR"/*) ;;
      *) fail "C01 AC4: out-of-scope change '$p' (only $FOLDER/ and $SUITE_DIR/ may move)" ;;
    esac
  done <<<"$dirty"
  ok "C01 AC4: every change lives in the ticket folder (or this suite's dir)"
fi

# --- X5/C01 AC5: the read-only PR-comment verification is recorded ------------
if want x5; then
  [ -f "$OUTCOME" ] || fail "C01 AC5: $OUTCOME does not exist yet"
  want_in_file "$OUTCOME" "129" "2026-12-14"
  ok "C01 AC5: PR #129 comment verification recorded (id + date)"
fi

# --- X6/plan Commands: conditional helm belt ----------------------------------
if want x6; then
  if [ -z "$(git status --porcelain -- charts/)" ]; then
    skip "C01 conditional helm belt: charts/ untouched (the plan's expected posture)"
  else
    export PATH="$HOME/.local/bin:$PATH"
    helm lint charts/minuspod && helm template charts/minuspod >/dev/null \
      || fail "helm lint/template charts/minuspod failed after a charts/ change"
    ok "helm lint + template charts/minuspod pass (charts/ moved — belt fired)"
  fi
fi

# fail() exits on the spot, so reaching here means every run arm passed; a
# zero-check run (nothing verified) must not read as PASS under set -e.
[ "$checks" -gt 0 ] && printf 'PASS: %d check(s)\n' "$checks"
exit "$FAILED"