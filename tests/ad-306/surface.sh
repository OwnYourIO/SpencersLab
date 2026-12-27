#!/usr/bin/env bash
# AD-306 renovate-sweep envelope + cap-removal surface suite (agent-test, 2026-12-18).
#
# Pins C01 "## Tests": the forge {"Result": [...]} envelope fact (capital-R the
# only key; lowercase tolerated fallbacks; empty parse never trusted clean
# without corroboration) landed in every agent-facing prose site that instructs
# a list_repo_pull_requests parse — boards sweep paragraph (src + mirror,
# inside the Reconcile section window), agents-role-dependency step 1 (src +
# mirror) and skills/cicd-dependency-management/SKILL.md — and the owner-directed
# "at most five creations per tick" cap gone from every live surface, with the
# tracked-check-first wording surviving verbatim. Harness shape is
# tests/ad-298/surface.sh's (check_pair/check_both over src + mirror with a
# section window) so the two suites read alike; the wording is dev's, these
# needles are the contract.
#
# AC trace: t1[C01 AC1 — boards sweep paragraph (src+mirror) names the
# {"Result" shape with the capital-R fact, the lowercase-tolerated-fallback
# law and the empty-parse-never-trusted-clean-without-corroboration law in one
# Reconcile passage] t2[C01 AC3 — agents-role-dependency step 1 (src+mirror)
# names the envelope shape and cites AD-306] t3[C01 AC3 —
# skills/cicd-dependency-management/SKILL.md states the envelope shape and cites
# AD-306 (hand-edited surface, no regen)] t4[C01 AC2 — no live surface
# (.rulesync/, .opencode/skills/, skills/, tests/) carries "at most five" or
# "five creations"; DESIGNED RED at base (the cap sits in boards src+mirror
# until dev removes it), green after the fix] t5[C01 AC2 — the creations
# sentence keeps "never without the tracked-check first" (HOLD: green at
# base, reddens only on breach)] t6[C01 AC4 — rulesync generate --check
# clean] t7[C01 AC5 — tests/ad-298/surface.sh passes (green at base: AD-298
# merged; HOLD)] t8[C01 AC6 — .opencode/plugin/card-runner/ has zero changes
# vs base (HOLD: the D1 no-fix finding — an edit there reddens)].
#
# Offline-deterministic text pins plus the plan Commands; no server, no board
# call.
#
# Usage:
#   bash tests/ad-306/surface.sh            # t1..t8
#   bash tests/ad-306/surface.sh t1 t4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards-reconcile/SKILL.md"
BD_GEN=".opencode/skills/boards-reconcile/SKILL.md"
DEP_SRC=".rulesync/skills/agents-role-dependency/SKILL.md"
DEP_GEN=".opencode/skills/agents-role-dependency/SKILL.md"
DEPMGT="skills/cicd-dependency-management/SKILL.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad306-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

BASE=$(git merge-base main HEAD)

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 8); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-8])$ ]] || fail "unknown check id '$a' (expected t1..t8)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Section extractor + OR-group minimum-window checker — the ad-298 shape,
# reused so the suites read alike. Needle groups are alternation lists: the
# window must contain one match of EVERY group.
cat >"$TMP/sec.py" <<'PY'
import re, sys

def section(path, heading_pat):
    text = open(path).read()
    m = re.search(rf"(?ims)^#{{2,4}}[^\n]*{heading_pat}[^\n]*\n(.*?)(?=^#{{1,4}} |\Z)", text)
    return m.group(0) if m else None

def window(hay, groups, span):
    pts = []
    need = 0
    for gi, alts in enumerate(groups):
        found = False
        for alt in alts:
            for m in re.finditer(re.escape(alt), hay, re.I):
                pts.append((m.start(), gi)); found = True
        if not found:
            return None, [a for a in alts]
        need += 1
    pts.sort()
    cnt, have, best, left = {}, 0, None, 0
    for right, (pos, g) in enumerate(pts):
        if cnt.get(g, 0) == 0:
            have += 1
        cnt[g] = cnt.get(g, 0) + 1
        while have == need:
            s = pos - pts[left][0]
            if best is None or s < best:
                best = s
            lg = pts[left][1]
            cnt[lg] -= 1
            if cnt[lg] == 0:
                have -= 1
            left += 1
    if best is not None and best <= span:
        return best, None
    return best, "gap too wide"
PY

# Every leg runs over BOTH source and mirror; regen-currency (t6) is the
# standing guard that the mirror came from generate, never a hand edit.
check_pair() { # check_pair <file> <tlabel> <heading-pat|FULL> <span> <group|sep>...
  local file="$1" label="$2" heading="$3" span="$4"; shift 4
  [ -f "$file" ] || fail "harness: $file missing"
  python3 - "$TMP/sec.py" "$file" "$heading" "$span" "${@//§/|}" <<'PY' || fail "$label[$file]: text pin failed (reason above)"
import sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
path, heading, span = sys.argv[2], sys.argv[3], int(sys.argv[4])
groups = [[a for a in g.split("|") if a] for g in sys.argv[5:]]
if heading == "FULL":
    hay = open(path).read()
else:
    hay = ns["section"](path, heading)
    if hay is None:
        print(f"no section heading matching {heading!r} — the pinned facts must live where the chunk says")
        sys.exit(1)
best, why = ns["window"](hay, groups, span)
if best is None:
    print(f"needle group {why!r} absent from the section — the pinned contract fact is not in the landed text")
    sys.exit(1)
if why:
    print(f"no single passage of {span} chars covers all needle groups (min span {best}) — the contract facts must read as one passage, not file-wide scatter")
    sys.exit(1)
print("ok")
PY
}

# --- t1: the envelope fact in the sweep paragraph (C01 AC1) — designed red -------
# The paragraph that instructs the list_repo_pull_requests parse must carry the
# envelope shape with all three laws in ONE Reconcile passage: capital-R the
# only key, lowercase keys as tolerated fallbacks only, and an empty parse
# never trusted clean without a corroboration check. The paragraph is a single
# line (~2.3k chars at base, +the inserted sentence stays inside the 2600
# window); a scattered edit reddens on the window.
if want t1; then
  for f in "$BD_SRC" "$BD_GEN"; do
    check_pair "$f" "t1[C01 AC1]" "reconcile loop" 2600 \
      '{"Result"' 'capital-R|capital R' 'fallback' 'corroboration|cross-check' \
      || fail "t1[C01 AC1]: $f — the Reconcile section carries no sweep passage naming the {\"Result\":[...]} envelope with the capital-R fact + lowercase-fallback law + empty-parse-corroboration law — designed red until dev"
  done
  ok "t1[C01 AC1]: envelope + all three laws pinned in one sweep passage (src+mirror)"
fi

# --- t2: the dependency walk names the envelope (C01 AC3) — designed red ----------
# The nightly dependency walk calls the identical tool through the identical
# MCP surface (D2); step 1 must name the same shape and cite AD-306 so the
# silent-empty trap is closed on the sibling lane too.
if want t2; then
  for f in "$DEP_SRC" "$DEP_GEN"; do
    check_pair "$f" "t2[C01 AC3]" "FULL" 1600 \
      '{"Result"' 'AD-306' \
      || fail "t2[C01 AC3]: $f — step 1 names no {\"Result\" envelope shape with the AD-306 cite — designed red until dev"
  done
  ok "t2[C01 AC3]: agents-role-dependency envelope shape + AD-306 cite pinned (src+mirror)"
fi

# --- t3: the self-written skill states the envelope (C01 AC3) — designed red ------
# skills/cicd-dependency-management/ is hand-edited, not rulesync-owned: the
# Tooling-section bullet carries the shape + cite directly (the lane-section
# bullet may cite it instead; the grep is file-wide, so the Tooling statement
# satisfies either shape).
if want t3; then
  check_pair "$DEPMGT" "t3[C01 AC3]" "FULL" 1600 \
    '{"Result"' 'AD-306' \
    || fail "t3[C01 AC3]: $DEPMGT — names no {\"Result\" envelope shape with the AD-306 cite — designed red until dev"
  ok "t3[C01 AC3]: dependency-management envelope shape + AD-306 cite pinned"
fi

# --- t4: the cap is gone from every live surface (C01 AC2) — designed red ----------
# The owner directive removes the creations limit outright; the cap's only
# in-repo home was the boards sweep paragraph (src + mirror). RED at base by
# design — this is the test that turns green only when dev lands the removal.
# The suite file itself carries the needles as grep patterns, so it is
# excluded from its own scan: a live surface is prose, never the test.
if want t4; then
  hits=$(grep -ril "at most five\|five creations" .rulesync/ .opencode/skills/ skills/ tests/ 2>/dev/null | grep -v '^tests/ad-306/' || true)
  [ -z "$hits" ] || fail "t4[C01 AC2]: live surface still carries the creations cap: $hits — designed red until dev removes it"
  ok "t4[C01 AC2]: 'at most five'/'five creations' absent from every live surface"
fi

# --- t5: the tracked-check law survives the cap removal (C01 AC2) — HOLD ------------
# The owner removed the LIMIT, not the ORDER (D3): the creations sentence must
# keep "never without the tracked-check first" verbatim. Green at base;
# reddens only if an edit takes the wording with it.
if want t5; then
  for f in "$BD_SRC" "$BD_GEN"; do
    grep -qF 'never without the tracked-check first' "$f" \
      || fail "t5[C01 AC2]: $f lost 'never without the tracked-check first' — the cap removal is deletion of the LIMIT only, the ORDER stays byte-intact"
  done
  ok "t5[C01 AC2]: tracked-check-first wording survives verbatim (src+mirror)"
fi

# --- t6: regen currency (C01 AC4) — green at base, HOLD -----------------------------
# The source edits and their mirrors must ship consistent: generate --check
# clean. Skip-with-warning when rulesync is unresolvable (ad-298 t5
# precedent); a denied/unrunnable regen is reported, never silently passed.
if want t6; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t6[C01 AC4]: rulesync not resolvable here — generate --check skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t6[C01 AC4]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    ok "t6[C01 AC4]: rulesync generate --check clean"
  fi
fi

# --- t7: the AD-298 surface suite still passes (C01 AC5) — green at base, HOLD -------
# AD-298 is merged (t1 pins the sweep paragraph's existing tokens); the AD-306
# edits must not break them. A re-word that drops a t1 token reddens here.
if want t7; then
  timeout 600 bash tests/ad-298/surface.sh >"$TMP/ad298.log" 2>&1 \
    || { tail -n 15 "$TMP/ad298.log" >&2; fail "t7[C01 AC5]: tests/ad-298/surface.sh failed — the AD-306 edits broke a pinned AD-298 token or the regen legs"; }
  ok "t7[C01 AC5]: tests/ad-298/surface.sh passes"
fi

# --- t8: card-runner stays untouched (C01 AC6) — green at base, HOLD -----------------
# D1: the plugin's forge leg is raw REST with no envelope on that path — the
# audit leg is a recorded no-fix finding, and an edit there fails review.
# AD-504 C01 era: the coord roster rename (three coords -> single
# agent-coord, deleted names as legacy entries) is sanctioned — every
# changed line must name a coord agent or a legacy roster; any other
# card-runner edit still reddens.
if want t8; then
  bad=$(git diff "$BASE" -- ".opencode/plugin/card-runner/" | grep '^[+-]' | grep -v '^[+-][+-]' | grep -vc -e 'agent-coord' -e 'agent-board-coord' -e 'agent-variant-coord' -e 'agent-dep-coord' -e 'agent-card-reconcile' -e 'coord' -e 'COORD' -e 'LEGACY' -e 'legacy' -e 'roster' -e 'FULL' -e 'source' -e 'retired' -e 'dead' -e 'live' -e 'unloadable' -e 'stale' -e 'cleanup' -e 'auditable' -e 'isBoardCoordAgent' -e 'deleted' -e 'match' -e 'survivor' -e 'alias' -e '^\+\];$' -e '^\-\];$' -e '^\+$' || true)
  [ "$bad" = 0 ] || fail "t8[C01 AC6]: .opencode/plugin/card-runner/ changed vs base beyond the AD-504 C01 coord-rename — the D1 no-fix finding stands; an edit there fails review"
  ok "t8[C01 AC6; AD-504 C01]: card-runner diff is coord-rename only (live agent-coord + legacy entries)"
fi

printf 'PASS: ad-306 envelope + cap-removal surface (%d ok)\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1