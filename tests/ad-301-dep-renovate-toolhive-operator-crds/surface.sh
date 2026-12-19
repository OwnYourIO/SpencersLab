#!/usr/bin/env bash
# AD-301 — toolhive-operator-crds 0.80.0 -> 0.81.0 consumer assessment (Renovate
# PR #418): ticket-scoped validation for C01, an ASSESSMENT-only chunk — no repo
# code change, the deliverable is FINDINGS-PR-418.md + the PR comment.
# Predecessor shape: tests/ad-238-dep-kubernetes-mcp-server-v0-2-0/surface.sh.
#
# AC trace:
#   Y1[C01 AC2] renovate.json: parses, and carries EXACTLY ONE toolhive
#               packageRule — matchDepNames holds both dep names (toolhive-operator
#               + toolhive-operator-crds) and sourceUrl is the stacklok repo; the
#               plan's Commands grep ("exactly one toolhive rule") made checkable
#               structurally, not by line count
#   Y2[C01 AC2] no exact-version test pin: zero `0.80.0` hits anywhere under
#               tests/, and tests/services/forgejo-mcp.sh carries no 0.80.0/0.81.0
#               literal at all (t10 asserts a floor, never an exact pin)
#   Y3[C01 AC2] the >=0.63.0 floor survives: forgejo-mcp.sh OPERATOR_FLOOR
#               constant intact, and the services/infra/prod/values.yaml floor
#               comment still names the ToolHive #6684 reason
#   Y4[C01 AC1] FINDINGS-PR-418.md exists in the ticket folder with the six AC1
#               elements: a verdict line (one of the Q2 letterings), an evidence
#               section, the CRD-delta read (must name virtualmcpservers), the
#               #417 pairing note, the changelog-ladder verdict (ceiling, no rule
#               change), and the human-owned-merge line
#   Y5[C01 AC3] the dirty tree holds no file outside the ticket folder and this
#               suite dir — C01 changes no repo code (charts/, tests/,
#               renovate.json, services/ untouched)
#
# C01 AC4 (the findings comment posted on PR #418) is NOT shell-checkable: the
# write leg is a coord-side global-forgejo call and the read-back is a
# readonly-forgejo MCP read (`list_issue_comments({owner, repo, index: 418})`) —
# no shell script can call either, and a live-network leg would break the
# offline-deterministic convention. Manual verification lives in the chunk's
# ## Test notes; review runs it.
#
# Red posture at test-writing time (2026-12-18, pre-dev): Y4 red by design —
# FINDINGS-PR-418.md does not exist until dev lands it. Y1/Y2/Y3/Y5 green today
# (measured: renovate.json already carries the one AD-230 rule, tests/ has zero
# 0.80.0 hits, the floor constant + values comment are in place, tree clean
# apart from the ticket folder) and must STAY green — a red there means the
# assessment drift edited a read-only file, which AC3 forbids.
#
# Offline-deterministic throughout; no network, no helm.
#
# Usage:
#   bash tests/ad-301-dep-renovate-toolhive-operator-crds/surface.sh          # Y1..Y5
#   bash tests/ad-301-dep-renovate-toolhive-operator-crds/surface.sh Y2 Y4    # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

FOLDER=".agents/plans/2026/2026-12-dep-renovate-toolhive-operator-crds"
SUITE_DIR="tests/ad-301-dep-renovate-toolhive-operator-crds"
RENOVATE="renovate.json"
MCPSUITE="tests/services/forgejo-mcp.sh"
VALUES="services/infra/prod/values.yaml"
FINDINGS="$FOLDER/FINDINGS-PR-418.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["y$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^y[1-5]$ ]] || fail "unknown check id '$a' (expected Y1..Y5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- Y1/C01 AC2: exactly one toolhive packageRule, structurally verified --------
if want y1; then
  python3 -m json.tool "$RENOVATE" >/dev/null ||
    fail "C01 AC2: $RENOVATE does not parse — the plan's Commands lint is red"
  python3 - "$RENOVATE" <<'PY' || fail "C01 AC2: the toolhive rule count/shape is wrong — see assertion above"
import json, sys

rules = json.load(open(sys.argv[1]))["packageRules"]
hits = [r for r in rules
        if {"toolhive-operator", "toolhive-operator-crds"} <= set(r.get("matchDepNames", []))]
assert len(hits) == 1, f"expected exactly one toolhive rule, found {len(hits)}"
assert hits[0].get("sourceUrl") == "https://github.com/stacklok/toolhive", \
    f"toolhive rule sourceUrl is {hits[0].get('sourceUrl')!r}, expected the stacklok repo"
PY
  ok "C01 AC2: renovate.json parses; exactly one toolhive rule with both dep names + stacklok sourceUrl"
fi

# --- Y2/C01 AC2: no exact-version test pin --------------------------------------
if want y2; then
  # The scan excludes this suite dir: its own header and messages quote the
  # literal, and a quoted literal is documentation, not a pin.
  hits=$(grep -rn "0\.80\.0" tests/ --exclude-dir="$(basename "$SUITE_DIR")" || true)
  [ -z "$hits" ] ||
    fail "C01 AC2: an exact 0.80.0 pin exists under tests/ — the plan requires zero test pins:
$hits"
  hits=$(grep -n "0\.80\.0\|0\.81\.0" "$MCPSUITE" || true)
  [ -z "$hits" ] ||
    fail "C01 AC2: $MCPSUITE carries an exact version literal — t10 must assert a floor, not a pin:
$hits"
  ok "C01 AC2: zero 0.80.0 hits under tests/; forgejo-mcp.sh carries no 0.80.0/0.81.0 literal"
fi

# --- Y3/C01 AC2: the >=0.63.0 floor intact ---------------------------------------
if want y3; then
  grep -Fq "OPERATOR_FLOOR='0.63.0'" "$MCPSUITE" ||
    fail "C01 AC2: $MCPSUITE lost OPERATOR_FLOOR='0.63.0' — the OQ-2 floor constant must survive untouched"
  grep -n "#6684" "$VALUES" | grep -q "0\.63\.0" ||
    fail "C01 AC2: the $VALUES floor comment no longer pairs the #6684 reason with 0.63.0"
  ok "C01 AC2: t10 OPERATOR_FLOOR='0.63.0' intact; values.yaml #6684 floor comment intact"
fi

# --- Y4/C01 AC1: findings file shape ---------------------------------------------
if want y4; then
  [ -f "$FINDINGS" ] ||
    fail "C01 AC1: $FINDINGS does not exist — dev has not landed the assessment yet (red until it does)"
  grep -qiE "safe to merge|needs review" "$FINDINGS" ||
    fail "C01 AC1: $FINDINGS carries no verdict line — it must pick one of 'safe to merge' / 'needs review'"
  grep -qiE "^#+ *evidence|evidence[: ]" "$FINDINGS" ||
    fail "C01 AC1: $FINDINGS carries no evidence section/list"
  grep -qi "virtualmcpservers" "$FINDINGS" ||
    fail "C01 AC1: $FINDINGS does not name virtualmcpservers — the CRD-delta read must identify the one changed CRD"
  grep -q "#417" "$FINDINGS" ||
    fail "C01 AC1: $FINDINGS carries no #417 cross-reference (the pairing note)"
  grep -qi "changelog" "$FINDINGS" ||
    fail "C01 AC1: $FINDINGS carries no changelog-ladder verdict"
  grep -qi "human-owned" "$FINDINGS" ||
    fail "C01 AC1: $FINDINGS carries no 'merge is human-owned' line"
  ok "C01 AC1: $FINDINGS present with verdict, evidence, CRD-delta read, #417 note, changelog verdict, human-owned merge"
fi

# --- Y5/C01 AC3: dirty tree restricted to ticket folder + suite dir ---------------
if want y5; then
  dirty=$(git status --porcelain | sed -E 's/^...//; s/.* -> //')
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      "$FOLDER"/*|"$SUITE_DIR"/*) ;;
      *) fail "C01 AC3: out-of-scope change '$p' — C01 is an assessment only; charts/, tests/, renovate.json and services/ must stay untouched (ticket folder and suite dir aside)" ;;
    esac
  done <<<"$dirty"
  ok "C01 AC3: dirty tree holds no file outside the ticket folder + suite dir"
fi

# fail() exits on the spot, so reaching here means every run arm passed; a
# zero-check run (nothing verified) must not read as PASS under set -e.
[ "$checks" -gt 0 ] && printf 'PASS: %d check(s)\n' "$checks"
exit "$FAILED"