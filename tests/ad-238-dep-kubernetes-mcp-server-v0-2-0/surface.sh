#!/usr/bin/env bash
# AD-238 — kubernetes-mcp-server v0.0.69 -> v0.2.0 dep research (PR #41, merged
# e8aa560bb): ticket-scoped validation for C01 + C02.
#
# C02's real tests ARE the three existing suites (the chunk's Tests section says
# so); this suite is the red->green EVIDENCE harness plus the grep-level ACs the
# suites do not cover on their own (doc floor-guidance preservation, no-assertion-
# weakened guard, C01's zero-file-change scope). Predecessor shape:
# tests/cf-216-dep-minuspod-c02/surface.sh.
#
# AC trace:
#   Y1[C01 AC3] C01 is a forge write only — the dirty tree may hold no change
#               outside C02's two files, the ticket folder and this suite dir
#   Y2[C02 AC1] the toml suite pins v0.2.0 at BOTH sites (:418 PIN, :585
#               EXPECT_IMAGE) — byte-exact constant lines
#   Y3[C02 AC1] no `kubernetes-mcp-server:v0.0.69` image string remains anywhere
#               in the toml suite file (assertions AND stale prose; historical
#               "the v0.0.69 bump" narrative without the image string is allowed)
#   Y4[C02 AC4] mcp-servers.md: the stale "pin stays v0.0.69" claim is gone and
#               the floor guidance ("do not ... floor down to v0.0.68") survives
#               the edit — the AC's "preserved verbatim-in-substance" made
#               checkable as: the guidance line still exists with its "do not"
#               imperative in its immediate window
#   Y5[C02 AC5] no assertion weakened: the toml suite's bad()/fail " call-site
#               counts and its t1..t7 test-id surface are >= HEAD's — a re-pin
#               that deletes or quietly softens a check reddens here
#   Y6[C02 AC1-AC3] red->green: the three suites pass (toml suite with NO skip
#               lines — a skipped render is no evidence), helm lint passes, and
#               the scoped render smoke shows both tiers at :v0.2.0 with zero
#               OVERRIDE_ sentinels inside the kubernetes docs
#
# C01 AC1/AC2 (the PR #41 comment exists and carries the sourced findings) are
# NOT shell-checkable: the read path is the readonly-forgejo MCP (a Code-Mode
# session tool — `list_issue_comments({owner, repo, index: 41})`), which no
# shell script can call, and a live-network leg in a repo suite would break the
# offline-deterministic convention every sibling suite keeps. The manual
# verification procedure lives in the chunk's ## Test notes; review runs it.
#
# Red posture at test-writing time (2026-12-15, pre-dev): Y2/Y3/Y4/Y6 red by
# design — the toml suite still pins v0.0.69 at :418/:585 (measured: t5 and t7
# FAIL against the merged v0.2.0 values.yaml), mcp-servers.md:397 still claims
# the pin stays v0.0.69. Y1/Y5 green today and must STAY green. Y6 needs helm +
# an reachable OCI registry; both absent => skip-with-warning, never a silent
# pass (the toml suite's own gate shape).
#
# Offline-deterministic except Y6's helm legs (guarded, skip-on-network).
#
# Usage:
#   bash tests/ad-238-dep-kubernetes-mcp-server-v0-2-0/surface.sh          # Y1..Y6
#   bash tests/ad-238-dep-kubernetes-mcp-server-v0-2-0/surface.sh Y2 Y4    # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

FOLDER=".agents/plans/2026/2026-12-ad-238-dep-kubernetes-mcp-server-v0-2-0"
SUITE_DIR="tests/ad-238-dep-kubernetes-mcp-server-v0-2-0"
TOMP="tests/services/hivetools-kubernetes-mcp-toml.sh"
DOC="skills/cicd-helm-chart-creation/references/mcp-servers.md"
FLOOR_SUITE="tests/renovate/kubernetes-mcp-version-floor.sh"
DOCS_SUITE="tests/services/hivetools-kubernetes-mcp-docs.sh"
IMG="ghcr.io/containers/kubernetes-mcp-server"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["y$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^y[1-6]$ ]] || fail "unknown check id '$a' (expected Y1..Y6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$TOMP" ] || fail "Y2: $TOMP does not exist — C02's re-pin target is missing"
[ -f "$DOC" ] || fail "Y4: $DOC does not exist — C02's doc-edit target is missing"

# --- Y1/C01 AC3: C01 changes no repo file; the tree holds C02's scope only -----
if want y1; then
  dirty=$(git status --porcelain | sed -E 's/^...//; s/.* -> //')
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      "$TOMP"|"$DOC"|"$FOLDER"/*|"$SUITE_DIR"/*) ;;
      *) fail "C01 AC3: out-of-scope change '$p' — C01 is a forge write only and C02 may move only $TOMP + $DOC (ticket folder and suite dir aside)" ;;
    esac
  done <<<"$dirty"
  ok "C01 AC3: dirty tree holds no file outside C02's scope (renovate.json/charts/values untouched)"
fi

# --- Y2/C02 AC1: both pin constants re-pinned, byte-exact ----------------------
if want y2; then
  grep -Fq "PIN = '${IMG}:v0.2.0'" "$TOMP" ||
    fail "C02 AC1: $TOMP has no line \"PIN = '${IMG}:v0.2.0'\" — the t5 pin constant is not re-pinned (t5 asserts the rendered image equals it)"
  grep -Fq "EXPECT_IMAGE = IMG + ':v0.2.0'" "$TOMP" ||
    fail "C02 AC1: $TOMP has no line \"EXPECT_IMAGE = IMG + ':v0.2.0'\" — the t7 repo-wide sweep constant is not re-pinned"
  ok "C02 AC1: t5 PIN and t7 EXPECT_IMAGE both pinned at :v0.2.0, byte-exact"
fi

# --- Y3/C02 AC1: no stale image string survives in the suite file --------------
if want y3; then
  hits=$(grep -Fn "${IMG}:v0.0.69" "$TOMP" || true)
  [ -z "$hits" ] ||
    fail "C02 AC1: ${IMG}:v0.0.69 still appears in $TOMP:
$hits"
  ok "C02 AC1: no ${IMG}:v0.0.69 string remains in the toml suite file"
fi

# --- Y4/C02 AC4: doc floor guidance survives, stale pin claim is gone ----------
if want y4; then
  stale=$(grep -Ein 'pin stays[^.]*v0\.0\.69' "$DOC" || true)
  [ -z "$stale" ] ||
    fail "C02 AC4: $DOC still claims the current pin is v0.0.69:
$stale"
  # The AC protects the guidance "in substance": require the guidance line AND
  # its imperative nearby, so a rewrite that drops the "do not" fails here.
  floor_lines=$(grep -Fn 'floor down to v0.0.68' "$DOC" | cut -d: -f1 || true)
  [ -n "$floor_lines" ] ||
    fail "C02 AC4: $DOC no longer contains the floor guidance line 'floor down to v0.0.68' — the still-true guidance must survive the re-pin edit"
  found=0
  for ln in $floor_lines; do
    lo=$((ln - 3)); [ "$lo" -gt 1 ] || lo=1
    hi=$((ln + 3))
    if sed -n "${lo},${hi}p" "$DOC" | grep -qi 'do not'; then
      found=1; break
    fi
  done
  [ "$found" = 1 ] ||
    fail "C02 AC4: the 'floor down to v0.0.68' line exists but no occurrence keeps its 'do not' imperative within +/-3 lines — the guidance's substance was diluted"
  ok "C02 AC4: stale v0.0.69 pin claim gone; 'do not ... floor down to v0.0.68' guidance intact"
fi

# --- Y5/C02 AC5: the re-pin must not weaken the suite it edits ------------------
if want y5; then
  head_counts=$(git show "HEAD:$TOMP" | grep -o 'bad(' | wc -l)
  head_fails=$(git show "HEAD:$TOMP" | grep -o 'fail "' | wc -l)
  work_counts=$(grep -o 'bad(' "$TOMP" | wc -l)
  work_fails=$(grep -o 'fail "' "$TOMP" | wc -l)
  [ "$work_counts" -ge "$head_counts" ] ||
    fail "C02 AC5: bad() call sites dropped ($head_counts -> $work_counts) — an assertion was deleted, which is weakening, not re-pinning"
  [ "$work_fails" -ge "$head_fails" ] ||
    fail "C02 AC5: fail \" call sites dropped ($head_fails -> $work_fails) — an assertion was deleted"
  # The t1..t7 surface (selection regex + default-all range) is the suite's
  # test count; shrinking it hides checks the way deleting one would.
  grep -q 'seq 1 7' "$TOMP" ||
    fail "C02 AC5: the default-all 'seq 1 7' range is gone — the suite runs fewer tests than the 7 it was written with"
  grep -q 't\[1-7\]' "$TOMP" ||
    fail "C02 AC5: the t1..t7 id-selection regex changed — test ids were altered"
  ok "C02 AC5: no assertion site removed; t1..t7 surface intact vs HEAD"
fi

# --- Y6/C02 AC1-AC3: red->green — three suites + helm lint + scoped smoke ------
if want y6; then
  export PATH="$HOME/.local/bin:$PATH"
  helm_bin=""
  if command -v helm >/dev/null 2>&1; then
    helm_bin=$(command -v helm)
  elif [ -x /home/coder/.local/bin/helm ]; then
    helm_bin=/home/coder/.local/bin/helm
  fi
  if [ -z "$helm_bin" ]; then
    skip "Y6: no helm binary on PATH or ~/.local/bin; suite runs + lint + smoke were not run (export PATH=\$HOME/.local/bin:\$PATH first)"
  else
    out=$(bash "$TOMP" 2>&1) && rc=0 || rc=$?
    [ "$rc" = 0 ] || fail "C02 AC1: $TOMP still red after the re-pin (exit $rc):
$out"
    case "$out" in
      *skip:*) fail "C02 AC1: $TOMP reported skip legs — a skipped render is not green evidence; make helm + the OCI registry reachable and re-run" ;;
    esac
    bash "$FLOOR_SUITE" >/dev/null ||
      fail "C02 AC2: $FLOOR_SUITE went red — the floor rule must be untouched and still passing"
    bash "$DOCS_SUITE" >/dev/null ||
      fail "C02 AC2: $DOCS_SUITE went red — it must still pass"
    ok "C02 AC1/AC2: toml suite green with no skips; floor + docs suites still green"

    # Lint + render on a /tmp copy: charts/**/charts is gitignored, so the
    # worktree chart cannot lint or template without a dependency update (the
    # toml suite's proven recipe; the plan's bare `helm lint charts/hivetools`
    # needs the same update first).
    WORK=$(mktemp -d /tmp/opencode/ad-238-surface.XXXXXX)
    cp -R charts/hivetools/. "$WORK"/chart/
    if ! (cd "$WORK/chart" && "$helm_bin" dependency update . >"$WORK/dep.log" 2>&1); then
      if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$WORK/dep.log"; then
        skip "Y6: helm dependency update could not reach the OCI registry; lint + smoke were not run (log kept at $WORK/dep.log)"
        WORK=""
      else
        tail -n 30 "$WORK/dep.log" >&2
        fail "C02 AC3: helm dependency update failed for charts/hivetools (log kept at $WORK/dep.log)"
      fi
    fi
    if [ -n "$WORK" ]; then
      (cd "$WORK/chart" && "$helm_bin" lint . >"$WORK/lint.log" 2>&1) || {
        tail -n 30 "$WORK/lint.log" >&2
        fail "C02 AC3: helm lint failed (log kept at $WORK/lint.log)"
      }
      "$helm_bin" template hivetools "$WORK/chart" \
        --set domain=test.example.com --set clusterName=testcluster \
        >"$WORK/render.yaml" 2>"$WORK/tpl.err" || {
        tail -n 30 "$WORK/tpl.err" >&2
        fail "C02 AC3: helm template of the dependency-updated chart failed (log kept at $WORK/tpl.err)"
      }
      n=$(grep -Fc "${IMG}:v0.2.0" "$WORK/render.yaml" || true)
      [ "$n" -ge 2 ] ||
        fail "C02 AC3: the render carries ${IMG}:v0.2.0 $n time(s), expected both tiers (>=2)"
      python3 - "$WORK/render.yaml" <<'PY' || fail "C02 AC3: an OVERRIDE_ sentinel leaked into a kubernetes doc (see assertion above)"
import sys, yaml

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
k8s = [d for d in docs if 'kubernetes' in ((d.get('metadata') or {}).get('name') or '')]
servers = [d for d in k8s if d.get('kind') == 'MCPServer']
assert len(servers) == 2, f"expected 2 kubernetes MCPServers in the render, found {len(servers)}"
for d in k8s:
    raw = yaml.dump(d)
    assert 'OVERRIDE_' not in raw, f"{(d.get('metadata') or {}).get('name')} carries an OVERRIDE_ sentinel"
PY
      ok "C02 AC3: helm lint green; render shows both tiers at :v0.2.0, no OVERRIDE_ in the kubernetes docs"
      rm -rf "$WORK"
    fi
  fi
fi

# fail() exits on the spot, so reaching here means every run arm passed; a
# zero-check run (nothing verified) must not read as PASS under set -e.
[ "$checks" -gt 0 ] && printf 'PASS: %d check(s)\n' "$checks"
exit "$FAILED"