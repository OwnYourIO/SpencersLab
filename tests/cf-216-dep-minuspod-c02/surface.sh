#!/usr/bin/env bash
# AD-216 C02 — MinusPod packageRule + add-without-asking policy in the skill
# (2026/2026-12-cf-216-dep-minuspod-v2-104-17, C02).
#
# C02's validation is its own: the rule IS the intended renovate.json change
# (owner-directed follow-up), so the frozen C01 suite's X3 (zero minuspod hits)
# and X4 (ticket-folder-only changes) are INVERTED BY DESIGN once C02 lands —
# reading that redness as a failure is a misread; this suite supersedes those
# two arms for C02 and tests/cf-216-dep-minuspod/ stays untouched.
#
# AC trace:
#   X1[C02 AC1] renovate.json parses; exactly one packageRule matches
#               ttlequals0/minuspod; its key-set is exactly
#               {description, matchPackageNames, sourceUrl, changelogUrl} with
#               the three values verbatim; no extractVersion/versioning/
#               matchDatasources (Round-1 law: extractVersion is NOT a safe
#               bridge on mismatched tag families)
#   X2[C02 AC3] charts/minuspod/values.yaml still pins `tag: 2.102.26-cpu`
#   X3[C02 AC3] git status scope: renovate.json + skills/cicd-dependency-management/
#               SKILL.md are the only repo-file changes (ticket-folder coord
#               bookkeeping and this suite's dir aside)
#   X4[C02 AC4] renovate-annotation law: no `# renovate:` line added and none
#               removed — the count is unchanged across HEAD..worktree
#   X5[C02 AC5] the skill carries the standing policy: "without asking" hits,
#               and the hit's passage names the Round-1 shape (sourceUrl +
#               changelogUrl) and the 2026-12-14 provenance
#
# AC2 (global-renovate validate_config + lint_config, inline configContent) is
# an MCP call, not a shell check — dev records it in commands_run; review
# re-runs it. This suite does not gate on it.
#
# Red posture: X1/X5 are red until C02 lands (rule and policy text do not exist
# yet); X2/X4 are green today and must STAY green — X2 redness is the scope
# violation, and X4 redness means an annotation-law breach in renovate.json.
# X3 whitelists the ticket folder because coord bookkeeping keeps moving there
# and the AC excludes it from the repo-file scope test.
#
# X5's passage test uses a line-window around the "without asking" hit: the
# AC requires the policy PASSAGE to name all three elements, and the skill
# already contains sourceUrl/changelogUrl prose elsewhere — a file-wide grep
# would pass on the wrong text, so the window is the offline approximation.
#
# Offline-deterministic; no MCP, no helm (nothing under charts/ changes).
#
# Usage:
#   bash tests/cf-216-dep-minuspod-c02/surface.sh          # X1..X5
#   bash tests/cf-216-dep-minuspod-c02/surface.sh X1 X5    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

FOLDER=".agents/plans/2026/2026-12-cf-216-dep-minuspod-v2-104-17"
SUITE_DIR="tests/cf-216-dep-minuspod-c02"
RENOVATE="renovate.json"
SKILL="skills/cicd-dependency-management/SKILL.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["x$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^x[1-5]$ ]] || fail "unknown check id '$a' (expected X1..X5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- X1/C02 AC1: the rule landed with the validated key-set, verbatim --------
if want x1; then
  python3 - "$RENOVATE" <<'PY' || fail "C02 AC1: MinusPod rule check failed (see assertion above)"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = [r for r in cfg.get("packageRules", [])
         if "ttlequals0/minuspod" in (r.get("matchPackageNames") or [])]
assert len(rules) == 1, f"expected exactly 1 rule matching ttlequals0/minuspod, found {len(rules)}"
rule = rules[0]
want_keys = {"description", "matchPackageNames", "sourceUrl", "changelogUrl"}
got = set(rule)
assert got == want_keys, f"key-set {sorted(got)} != {sorted(want_keys)}"
assert rule["matchPackageNames"] == ["ttlequals0/minuspod"], rule["matchPackageNames"]
assert rule["sourceUrl"] == "https://github.com/ttlequals0/MinusPod", rule["sourceUrl"]
assert rule["changelogUrl"] == "https://github.com/ttlequals0/MinusPod/releases", rule["changelogUrl"]
assert isinstance(rule["description"], str) and rule["description"].strip(), "description must be a non-empty string"
PY
  ok "C02 AC1: exactly one MinusPod rule, key-set + verbatim values, no forbidden keys"
fi

# --- X2/C02 AC3 belt: the image pin is untouched ------------------------------
if want x2; then
  pins=$(grep -n "tag:" charts/minuspod/values.yaml | sed 's/^[0-9]*:[[:space:]]*//')
  [ "$pins" = "tag: 2.102.26-cpu" ] \
    || fail "C02 AC3: values.yaml tag line moved: '$pins' (expected exactly 'tag: 2.102.26-cpu')"
  ok "C02 AC3: charts/minuspod/values.yaml still pins tag: 2.102.26-cpu"
fi

# --- X3/C02 AC3: scope = the two chunk files (coord bookkeeping aside) --------
if want x3; then
  dirty=$(git status --porcelain | sed -E 's/^...//; s/.* -> //')
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      "$RENOVATE"|"$SKILL"|"$FOLDER"/*|"$SUITE_DIR"/*) ;;
      *) fail "C02 AC3: out-of-scope change '$p' (only renovate.json, $SKILL, $FOLDER/ and $SUITE_DIR/ may move)" ;;
    esac
  done <<<"$dirty"
  ok "C02 AC3: only renovate.json + the skill moved (coord bookkeeping aside)"
fi

# --- X4/C02 AC4: no renovate annotation line added or removed -----------------
if want x4; then
  added=$(git diff HEAD -- "$RENOVATE" | grep '^+' | grep -c '# renovate:' || true)
  [ "$added" = "0" ] || fail "C02 AC4: $added added line(s) carry '# renovate:' — this is a packageRule, not a pin comment"
  head_n=$(git show "HEAD:$RENOVATE" | grep -c '# renovate:' || true)
  work_n=$(grep -c '# renovate:' "$RENOVATE" || true)
  [ "$head_n" = "$work_n" ] || fail "C02 AC4: '# renovate:' count moved ($head_n -> $work_n) — an existing annotation was modified"
  ok "C02 AC4: no '# renovate:' annotation line added, removed or modified"
fi

# --- X5/C02 AC5: the standing policy is grep-provable in the skill ------------
if want x5; then
  hits=$(grep -in "without asking" "$SKILL" | cut -d: -f1 || true)
  [ -n "$hits" ] || fail "C02 AC5: no 'without asking' hit in $SKILL — the standing policy is not recorded yet"
  found=0
  for ln in $hits; do
    lo=$((ln - 8)); [ "$lo" -gt 1 ] || lo=1
    hi=$((ln + 8))
    window=$(sed -n "${lo},${hi}p" "$SKILL")
    if printf '%s' "$window" | grep -qi "sourceUrl" \
      && printf '%s' "$window" | grep -qi "changelogUrl" \
      && printf '%s' "$window" | grep -q "2026-12-14"; then
      found=1; break
    fi
  done
  [ "$found" = "1" ] || fail "C02 AC5: 'without asking' hit(s) found, but no passage names the Round-1 shape (sourceUrl + changelogUrl) and the 2026-12-14 provenance together"
  ok "C02 AC5: policy passage names the gap-class shape + 2026-12-14 provenance"
fi

# fail() exits on the spot, so reaching here means every run arm passed; a
# zero-check run (nothing verified) must not read as PASS under set -e.
[ "$checks" -gt 0 ] && printf 'PASS: %d check(s)\n' "$checks"
exit "$FAILED"