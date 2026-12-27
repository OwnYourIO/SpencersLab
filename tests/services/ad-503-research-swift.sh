#!/usr/bin/env bash
# AD-503 C12 contract (third gptr instance, dev-research-swift), from the
# chunk's "## Tests" section. AC trace:
#   t1[C12 AC1]  the dev hivetools slice renders MCPServer
#                mcp-research-swift with ingress /research-swift; its
#                env is identical to mcp-research except SMART_LLM
#                (openai:Small vs openai:Medium — "middle" is SMART_LLM,
#                owner brief 2026-12-26; FAST_LLM stays Small and
#                STRATEGIC_LLM stays Medium), including the C13
#                TMPDIR=/tmp; image/transport/mcpPort, resources,
#                secrets, and podTemplateSpec are byte-equal to
#                research (the post-C13/C14 entry, inherited whole).
#                [AD-503 C20: both entries now carry
#                resourceOverrides.proxyDeployment.env
#                TOOLHIVE_PROXY_REQUEST_TIMEOUT: 2h, and no other
#                rendered MCPServer except mcp-researcher (C19)
#                carries resourceOverrides — research-ddg included.]
#   t2[C12 AC1]  .opencode/opencode.jsonc carries dev-research-swift
#                mirroring dev-research exactly: remote, disabled:false,
#                timeout {catalog: 60000} only (AD-503 C17: execution
#                absent, 12-hour default), no oauth/headers.
#
# The render follows ad-503-research-ddg.sh t1's fixture lift (the dev
# hivetools slice lifted the way production lifts it); registry-
# unreachable is skip-with-warning, per that suite.
#
# Usage: bash tests/services/ad-503-research-swift.sh [t1] [t2]
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

DEV_VALUES="services/dev/prod/values.yaml"
HIVETOOLS_CHART="charts/hivetools"
OC_CFG=".opencode/opencode.jsonc"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'SKIP: %s\n' "$1"; }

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

WORK=$(mktemp -d /tmp/opencode/ad-503-research-swift.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- t1: research-swift renders, env differs only in SMART_LLM ----------
if want t1; then
  if [ -z "$helm_bin" ]; then
    skip "t1: no helm binary; hivetools render not run"
  else
    chart_copy="$WORK/hivetools"
    cp -a "$HIVETOOLS_CHART" "$chart_copy"
    if ! (cd "$chart_copy" && "$helm_bin" dependency update .) >"$WORK/dep.log" 2>&1; then
      skip "t1: helm dependency update could not reach the OCI registry here; t1 not run (log at $WORK/dep.log)"
    else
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
      if ! "$helm_bin" template dev "$chart_copy" -f "$WORK/fixture.yaml" \
          >"$WORK/render.yaml" 2>"$WORK/render.err"; then
        tail -n 30 "$WORK/render.err" >&2
        fail "t1: helm template of the hivetools copy failed"
      fi
      HIVETOOLS_RENDER="$WORK/render.yaml" python3 - <<'PY'
import os, sys, yaml

docs = [d for d in yaml.safe_load_all(open(os.environ["HIVETOOLS_RENDER"])) if d]
servers = {}
for d in docs:
    if d.get("kind") == "MCPServer" and d["metadata"]["name"] in ("mcp-research", "mcp-research-swift"):
        servers[d["metadata"]["name"]] = d["spec"]
if set(servers) != {"mcp-research", "mcp-research-swift"}:
    sys.exit(f"FAIL: t1: rendered research servers are {sorted(servers)}, want exactly "
             "['mcp-research', 'mcp-research-swift'] (C12 AC1)")
research = servers["mcp-research"]
swift = servers["mcp-research-swift"]

# The C05 tuned set, byte-exact; the swift entry differs only in
# SMART_LLM (Small vs Medium) — FAST_LLM is already Small and
# STRATEGIC_LLM stays Medium (owner brief: "middle" is SMART_LLM).
TUNED = {
    "MCP_TRANSPORT": "streamable-http",
    "OPENAI_BASE_URL": "https://ai-router.spencerslab.com/v1",
    "FAST_LLM": "openai:Small",
    "STRATEGIC_LLM": "openai:Medium",
    "EMBEDDING": "openai:Embedding",
    "RETRIEVER": "searx",
    "SEARX_URL": "http://dev-searxng.default.svc.cluster.local:8080",
    "MAX_SEARCH_RESULTS_PER_QUERY": "20",
    "CURATE_SOURCES": "true",
    "CONTEXT_FILTER": "embeddings",
    "MAX_ITERATIONS": "6",
    "MAX_SUBTOPICS": "6",
    "DEEP_RESEARCH_BREADTH": "4",
    "DEEP_RESEARCH_DEPTH": "3",
    "DEEP_RESEARCH_CONCURRENCY": "4",
    # C13: the writable-/tmp fix, inherited from the post-C13 research entry.
    "TMPDIR": "/tmp",
}
bad = []
for name, spec in (("mcp-research", research), ("mcp-research-swift", swift)):
    if spec.get("image") != "git.spencerslab.com/curatedforest/gptr-mcp:main":
        bad.append(f"{name} image={spec.get('image')!r}, want the shared gptr-mcp:main image")
    if spec.get("transport") != "streamable-http" or spec.get("mcpPort") != 8000:
        bad.append(f"{name} transport/mcpPort is {spec.get('transport')!r}/{spec.get('mcpPort')!r}, want streamable-http/8000")
    env_list = spec.get("env", [])
    names = [e["name"] for e in env_list]
    dupes = sorted({n for n in names if names.count(n) > 1})
    if dupes:
        bad.append(f"{name} has duplicate env names {dupes}")
    env = {e["name"]: e.get("value") for e in env_list}
    for k, v in TUNED.items():
        if env.get(k) != v:
            bad.append(f"{name} env {k}={env.get(k)!r}, want {v!r} (the C05/C13 tuned set)")
    secrets = spec.get("secrets") or []
    if "OPENAI_API_KEY" not in [s.get("targetEnvName") for s in secrets]:
        bad.append(f"{name} secrets[] targets {[s.get('targetEnvName') for s in secrets]}, want the OPENAI_API_KEY seat")

r_env = {e["name"]: e.get("value") for e in research.get("env", [])}
s_env = {e["name"]: e.get("value") for e in swift.get("env", [])}
if set(s_env) != set(r_env):
    bad.append(f"mcp-research-swift env keys {sorted(s_env)} are not the research keys {sorted(r_env)} "
               "(the only delta is SMART_LLM's value)")
if r_env.get("SMART_LLM") != "openai:Medium" or s_env.get("SMART_LLM") != "openai:Small":
    bad.append(f"SMART_LLM is research={r_env.get('SMART_LLM')!r} / swift={s_env.get('SMART_LLM')!r}, "
               "want Medium / Small (C12 AC1: the middle model is SMART_LLM)")
if {k: v for k, v in s_env.items() if k != "SMART_LLM"} != {k: v for k, v in r_env.items() if k != "SMART_LLM"}:
    bad.append("mcp-research-swift env differs from mcp-research beyond SMART_LLM (C12 AC1)")

# resources / podTemplateSpec / secrets byte-equal: the swift entry
# inherits the post-C13/C14 research shape whole, tmp mount included.
for field in ("resources", "secrets", "podTemplateSpec"):
    if swift.get(field) != research.get(field):
        bad.append(f"mcp-research-swift {field} is not byte-equal to mcp-research (C12 AC1)")

# AD-503 C20 (AC1): the proxyDeployment env rides resourceOverrides —
# the operator applies it to the proxy Deployment container, where the
# 60 s stdio correlation timeout lives (C19's passthrough). Exactly
# one entry, 2h, on both research entries; every other rendered
# MCPServer except mcp-researcher (C19) carries none — research-ddg
# is explicitly out of scope.
for name, spec in (("mcp-research", research), ("mcp-research-swift", swift)):
    proxy_env = (((spec.get("resourceOverrides") or {}).get("proxyDeployment") or {}).get("env") or [])
    if proxy_env != [{"name": "TOOLHIVE_PROXY_REQUEST_TIMEOUT", "value": "2h"}]:
        bad.append(f"{name} resourceOverrides.proxyDeployment.env={proxy_env!r}, want exactly "
                   "[{{name: TOOLHIVE_PROXY_REQUEST_TIMEOUT, value: '2h'}}] (AD-503 C20 AC1)")
for other in docs:
    if other.get("kind") == "MCPServer" and other["metadata"]["name"] not in (
            "mcp-research", "mcp-research-swift", "mcp-researcher") \
            and "resourceOverrides" in (other.get("spec") or {}):
        bad.append(f"{other['metadata']['name']} carries resourceOverrides — only mcp-research, "
                   "mcp-research-swift (C20) and mcp-researcher (C19) get the proxy timeout "
                   "raise (AD-503 C20 AC1)")

ingress = [d for d in docs if d.get("kind") == "Ingress" and "mcp" in d["metadata"]["name"]]
paths = {}
for ing in ingress:
    for rule in ing["spec"].get("rules", []):
        for p in rule.get("http", {}).get("paths", []):
            paths[p.get("path")] = p["backend"]["service"]
svc = paths.get("/research-swift")
if svc is None:
    bad.append("no ingress path /research-swift rendered")
elif svc.get("name") != "mcp-mcp-research-swift-proxy":
    bad.append(f"ingress /research-swift routes to {svc.get('name')!r}, want mcp-mcp-research-swift-proxy")
if bad:
    sys.exit("FAIL: t1: " + "; ".join(bad))
print("ok: t1: mcp-research-swift renders with ingress /research-swift; env identical to "
      "research except SMART_LLM=openai:Small; resources/podTemplateSpec/secrets byte-equal, "
      "and both carry the C20 proxy resourceOverrides alone (C12 AC1; AD-503 C20 AC1)")
PY
      checks=$((checks + 1))
    fi
  fi
fi

# --- t2: client row mirrors dev-research, C17 timeout shape ----------
if want t2; then
  python3 - "$OC_CFG" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r'"dev-research-swift"\s*:\s*\{', text)
if not m:
    sys.exit("FAIL: t2: no dev-research-swift object in the mcp.servers map")
start = m.end() - 1
depth = 0
for i in range(start, len(text)):
    if text[i] == "{":
        depth += 1
    elif text[i] == "}":
        depth -= 1
        if depth == 0:
            block = text[start:i + 1]
            break
else:
    sys.exit("FAIL: t2: dev-research-swift block has unbalanced braces")
if '"url": "https://mcp.dev.scifi.farm/research-swift/mcp"' not in block:
    sys.exit("FAIL: t2: dev-research-swift does not point at https://mcp.dev.scifi.farm/research-swift/mcp")
for frag in ('"type": "remote"', '"disabled": false'):
    if frag not in block:
        sys.exit(f"FAIL: t2: dev-research-swift entry lacks {frag} (fleet remote-entry shape)")
# AD-503 C17 (AC1): timeout {catalog: 60000} only — execution is
# absent so the 12-hour execution default applies (schema + docs +
# binary; the C15 1800000 cap is deleted, not raised).
for frag in ('"timeout"', '"catalog": 60000'):
    if frag not in block:
        sys.exit(f"FAIL: t2: dev-research-swift entry lacks {frag} (AD-503 C17 AC1)")
if '"execution"' in block:
    sys.exit("FAIL: t2: dev-research-swift carries an execution key — C17 deletes the "
             "30-minute cap; execution must be absent (AD-503 C17 AC1)")
for banned in ('"oauth"', '"headers"'):
    if banned in block:
        sys.exit(f"FAIL: t2: dev-research-swift must NOT carry {banned} — the key rides server-side")
print("ok: t2: dev-research-swift mirrors dev-research, timeout {catalog: 60000} only (C12 AC1; AD-503 C17 AC1)")
PY
  checks=$((checks + 1))
fi

[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-503-research-swift ($checks checks)"