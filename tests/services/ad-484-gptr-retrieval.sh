#!/usr/bin/env bash
# AD-484 C01 contract (gptr-mcp retrieval env: MAX_SEARCH_RESULTS_PER_QUERY
# + CURATE_SOURCES), from the chunk's "## Tests" section. AC trace:
#   t1[C01 AC1+AC2]  the dev hivetools slice renders MCPServer
#                    mcp-gptr-mcp carrying MAX_SEARCH_RESULTS_PER_QUERY
#                    "15" and CURATE_SOURCES "true" (the owner's two tuning
#                    settings; the 15 ask overrides the research keep-5
#                    lean), with the tier the curator binds unchanged
#                    (SMART_LLM — RESEARCH.md leg 3: 0.17.0 has no
#                    curator-only env, the curator rides SMART_LLM),
#                    EMBEDDING at the F01 pin (owner re-point 2026-12-24:
#                    the LiteLLM Embedding group, openai:Embedding), and
#                    RETRIEVER/SEARX_URL untouched (C01 edits env only).
#                    [AD-503 C05, dated 2026-12-25: the server is now
#                    mcp-research (C06 rename); t1 pins the tuned set —
#                    CONTEXT_FILTER=embeddings (AD-401 overturned),
#                    MAX_SEARCH_RESULTS_PER_QUERY=20, MAX_ITERATIONS=6,
#                    MAX_SUBTOPICS=6, DEEP_RESEARCH_BREADTH=4,
#                    DEEP_RESEARCH_DEPTH=3, DEEP_RESEARCH_CONCURRENCY=4 —
#                    with RETRIEVER/SEARX_URL/tier env unchanged.]
#   t2[C01 AC2]      negative pins — no CONTEXT_FILTER (AD-401 ruling:
#                    stays AUTO), no SMART_LLM_MODEL (deprecated, same
#                    blast radius as re-pointing SMART_LLM), no CURATOR_*
#                    (no such env exists in 0.17.0), no HF_HOME (bake
#                    dropped, AD-388 C04), and no duplicate env names in
#                    the rendered list.
#                    [AD-503 C05: CONTEXT_FILTER is now a POSITIVE pin
#                    (t1); t2 drops it from the forbidden set, keeps the
#                    other negatives, and forbids the card's misspelled
#                    DEEPRESEARCH_CONCURENCY (silently ignored upstream).]
#
# Baseline note: the former ad-388 t1 baseline red (radiance aliases vs
# non-radiance ids) CLOSED when sibling AD-483 landed (c43547acd) and
# origin/main merged in — ad-388-gptr-mcp.sh t1 reads GREEN on this tree
# (re-checked 2026-12-24). The tier aliases are now openai:Small (FAST) /
# openai:Medium (SMART, STRATEGIC rides SMART's group); this file's
# SMART_LLM pin follows the alias values.yaml carries (plan Q6 realized).
#
# Renders the hivetools chart from a /tmp/opencode COPY after `helm
# dependency update` (its toolhive-operator deps are OCI; charts/**/charts
# is gitignored and the worktree is never written) — registry-unreachable
# is skip-with-warning, per ad-388-gptr-mcp.sh t1.
#
# Usage: bash tests/services/ad-484-gptr-retrieval.sh [t1] [t2]
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

DEV_VALUES="services/dev/prod/values.yaml"
HIVETOOLS_CHART="charts/hivetools"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'SKIP: %s\n' "$1"; }

# Test-id filter: no args runs everything; `want a b` runs when any of the
# given ids was requested.
REQUESTED=("$@")
want() {
  local id r
  [ ${#REQUESTED[@]} -eq 0 ] && return 0
  for id in "$@"; do
    for r in "${REQUESTED[@]}"; do
      [ "$id" = "$r" ] && return 0
    done
  done
  return 1
}

helm_bin="${HELM_BIN:-}"
if [ -z "$helm_bin" ]; then
  if command -v helm >/dev/null 2>&1; then
    helm_bin=$(command -v helm)
  elif [ -x "$HOME/.local/bin/helm" ]; then
    helm_bin="$HOME/.local/bin/helm"
  fi
fi

WORK=$(mktemp -d /tmp/opencode/ad-484-gptr-retrieval.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- shared: copy + dependency update + fixture lift + render ----------------
hive_render=""
if want t1 || want t2; then
  [ -d "$HIVETOOLS_CHART" ] ||
    fail "no $HIVETOOLS_CHART (nothing to dependency-update or render)"
  if [ -z "$helm_bin" ]; then
    skip "t1-t2: no helm binary; the hivetools render was not run"
  else
    chart_copy="$WORK/hivetools"
    cp -a "$HIVETOOLS_CHART" "$chart_copy"
    if ! (cd "$chart_copy" && "$helm_bin" dependency update .) >"$WORK/dep.log" 2>&1; then
      skip "t1-t2: helm dependency update could not reach the OCI registry here; not run (log at $WORK/dep.log)"
    else
      # Fixture: the dev hivetools slice LIFTED the way production lifts it —
      # services/base/appset-charts.yaml merges the service `hivetools:` map's
      # CONTENTS to the chart root, and charts/hivetools reads ONLY .Values.mcp
      # there. Plus the render-time identity keys the chart's ingress template
      # reads (ad-388-gptr-mcp.sh t1's fixture, verbatim shape).
      python3 - "$DEV_VALUES" "$WORK/fixture.yaml" <<'PY'
import sys, yaml
values = yaml.safe_load(open(sys.argv[1]))
ht = values["hivetools"]
fixture = {
    "mcp": ht["mcp"],
    "domain": "test.example.com",
    "clusterName": "dev",
    "subDomain": "dev",
    "bitwardenIds": {"mcp-sso": "test-uuid"},
}
with open(sys.argv[2], "w") as fh:
    yaml.safe_dump(fixture, fh)
PY
      hive_render="$WORK/render.yaml"
      if ! "$helm_bin" template dev "$chart_copy" -f "$WORK/fixture.yaml" \
          >"$hive_render" 2>"$WORK/render.err"; then
        tail -n 30 "$WORK/render.err" >&2
        fail "helm template of the hivetools copy failed"
      fi
    fi
  fi
fi

# --- t1: the two new env keys land, the untouched guards hold (C01 AC1+AC2) --
if want t1; then
  if [ -z "$hive_render" ]; then
    skip "t1: no render (see skip above)"
  else
    HIVETOOLS_RENDER="$hive_render" python3 - <<'PY'
import os, sys, yaml

docs = [d for d in yaml.safe_load_all(open(os.environ["HIVETOOLS_RENDER"])) if d]
servers = [d for d in docs
           if d.get("kind") == "MCPServer"
           and d["metadata"]["name"] == "mcp-research"]
if len(servers) != 1:
    sys.exit(f"FAIL: t1: expected exactly one MCPServer mcp-research; found {len(servers)}")
spec = servers[0]["spec"]
env = {e["name"]: e.get("value") for e in spec.get("env", [])}
bad = []
# AC1: exactly one each of the two new keys at the owner's values (string
# forms — gpt-researcher 0.17.0 parses both from env strings; the dev leg
# verifies the key names upstream before this turn green).
# AC2: the guards the chunk forbids moving — SMART_LLM (the curator's
# binding), EMBEDDING at its exact literal (the F01 re-point, owner
# direction 2026-12-24: openai:Embedding — the AD-437 C31 group),
# RETRIEVER/SEARX_URL untouched (C01 is an env-append edit).
for name, want_val in (
    ("MAX_SEARCH_RESULTS_PER_QUERY", "20"),
    ("CONTEXT_FILTER", "embeddings"),
    ("MAX_ITERATIONS", "6"),
    ("MAX_SUBTOPICS", "6"),
    ("DEEP_RESEARCH_BREADTH", "4"),
    ("DEEP_RESEARCH_DEPTH", "3"),
    ("DEEP_RESEARCH_CONCURRENCY", "4"),
    ("CURATE_SOURCES", "true"),
    ("SMART_LLM", "openai:Medium"),
    ("EMBEDDING", "openai:Embedding"),
    ("RETRIEVER", "searx"),
    ("SEARX_URL", "http://dev-searxng.default.svc.cluster.local:8080"),
):
    if env.get(name) != want_val:
        bad.append(f"env {name}={env.get(name)!r} want {want_val!r}")
if bad:
    sys.exit("FAIL: t1: " + "; ".join(bad))
print("ok: t1: MCPServer mcp-research env carries the AD-503 C05 tuned set (CONTEXT_FILTER=embeddings, 20/6/6, DEEP_* 4/3/4) + CURATE_SOURCES=true; SMART_LLM/RETRIEVER/SEARX_URL unchanged, EMBEDDING at the F01 pin (C05 AC1)")
PY
    checks=$((checks + 1))
  fi
fi

# --- t2: negative pins — nothing forbidden lands, no duplicate env names ----
if want t2; then
  if [ -z "$hive_render" ]; then
    skip "t2: no render (see skip above)"
  else
    HIVETOOLS_RENDER="$hive_render" python3 - <<'PY'
import os, sys, yaml

docs = [d for d in yaml.safe_load_all(open(os.environ["HIVETOOLS_RENDER"])) if d]
servers = [d for d in docs
           if d.get("kind") == "MCPServer"
           and d["metadata"]["name"] == "mcp-research"]
if len(servers) != 1:
    sys.exit(f"FAIL: t2: expected exactly one MCPServer mcp-research; found {len(servers)}")
env_list = servers[0]["spec"].get("env", [])
names = [e["name"] for e in env_list]
bad = []
for forbidden in ("SMART_LLM_MODEL", "HF_HOME", "DEEPRESEARCH_CONCURENCY", "DEEP_RESEARCH_CONCURENCY"):
    if forbidden in names:
        bad.append(f"env {forbidden} present — forbidden (AD-503 C05: the misspelled DEEPRESEARCH_CONCURENCY is a silent no-op upstream; CONTEXT_FILTER=embeddings is now positive-pinned in t1)")
curator = [n for n in names if n.startswith("CURATOR_")]
if curator:
    bad.append(f"CURATOR_* env names present {curator} — no such env exists in gpt-researcher 0.17.0")
dupes = sorted({n for n in names if names.count(n) > 1})
if dupes:
    bad.append(f"duplicate env names in the rendered list: {dupes}")
if bad:
    sys.exit("FAIL: t2: " + "; ".join(bad))
print("ok: t2: no SMART_LLM_MODEL/HF_HOME/misspelled-DEEPRESEARCH/CURATOR_* env and no duplicate env names; CONTEXT_FILTER=embeddings positive-pinned in t1 (AD-503 C05 AC1+AC2)")
PY
    checks=$((checks + 1))
  fi
fi

[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-484-gptr-retrieval ($checks checks)"