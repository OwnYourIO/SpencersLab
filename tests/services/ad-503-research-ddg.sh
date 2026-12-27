#!/usr/bin/env bash
# AD-503 C07 contract (second gptr instance, dev-research-ddg), from the
# chunk's "## Tests" section. AC trace:
#   t1[C07 AC1]  the dev hivetools slice renders BOTH MCPServer
#                mcp-research (searx) and mcp-research-ddg
#                (duckduckgo), with ingress paths /research and
#                /research-ddg; the DDG entry carries RETRIEVER
#                duckduckgo and NO SEARX_URL, every other tuned env
#                var copied verbatim from the searx entry (C05 set),
#                the same image/transport/mcpPort and the same
#                OPENAI_API_KEY secrets seat, and no duplicate env
#                names within either server.
#   t2[C07 AC1]  .opencode/opencode.jsonc carries dev-research and
#                dev-research-ddg, each with the fleet's exact
#                remote-entry shape (remote/disabled:false).
#                [AD-503 C15/C17, dated 2026-12-26: both rows carry
#                timeout {catalog: 60000} only — C17 deletes the C15
#                execution: 1800000 cap, restoring the grounded
#                12-hour execution default (43200000 ms).]
#   t1[AD-503 C13]  both rendered servers carry the writable-/tmp
#                fix (TMPDIR=/tmp, tmp emptyDir volume, mcp container
#                volumeMount at /tmp). C14's GET / 404 is proxy-owned
#                (recorded finding, 2026-12-26) — no probe assertion.
#
# The render follows ad-388-gptr-mcp.sh t1's fixture lift (the dev
# hivetools slice lifted the way production lifts it); registry-
# unreachable is skip-with-warning, per that suite.
#
# Usage: bash tests/services/ad-503-research-ddg.sh [t1] [t2]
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

WORK=$(mktemp -d /tmp/opencode/ad-503-research-ddg.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- t1: both research servers render, DDG env deltas hold -------------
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
    if d.get("kind") == "MCPServer" and d["metadata"]["name"] in ("mcp-research", "mcp-research-ddg"):
        servers[d["metadata"]["name"]] = d["spec"]
if set(servers) != {"mcp-research", "mcp-research-ddg"}:
    sys.exit(f"FAIL: t1: rendered research servers are {sorted(servers)}, want exactly "
             "['mcp-research', 'mcp-research-ddg'] (C07 AC1)")

# The C05 tuned set, byte-exact, shared by both instances except the
# retriever row and SEARX_URL (DDG is keyless and needs no URL).
TUNED = {
    "MCP_TRANSPORT": "streamable-http",
    "OPENAI_BASE_URL": "https://ai-router.spencerslab.com/v1",
    "FAST_LLM": "openai:Small",
    "SMART_LLM": "openai:Medium",
    "STRATEGIC_LLM": "openai:Medium",
    "EMBEDDING": "openai:Embedding",
    "MAX_SEARCH_RESULTS_PER_QUERY": "20",
    "CURATE_SOURCES": "true",
    "CONTEXT_FILTER": "embeddings",
    "MAX_ITERATIONS": "6",
    "MAX_SUBTOPICS": "6",
    "DEEP_RESEARCH_BREADTH": "4",
    "DEEP_RESEARCH_DEPTH": "3",
    "DEEP_RESEARCH_CONCURRENCY": "4",
}
bad = []
for name, spec in servers.items():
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
            bad.append(f"{name} env {k}={env.get(k)!r}, want {v!r} (the C05 tuned set)")
    secrets = spec.get("secrets") or []
    if "OPENAI_API_KEY" not in [s.get("targetEnvName") for s in secrets]:
        bad.append(f"{name} secrets[] targets {[s.get('targetEnvName') for s in secrets]}, want the OPENAI_API_KEY seat")
    # AD-503 C13 (AC1): the read-only-rootfs /tmp fix, mirroring the C10
    # LDR entry exactly — TMPDIR env, a tmp emptyDir volume, and an mcp
    # container volumeMount at /tmp.
    if env.get("TMPDIR") != "/tmp":
        bad.append(f"{name} env TMPDIR={env.get('TMPDIR')!r}, want '/tmp' (AD-503 C13 AC1)")
    pts_spec = ((spec.get("podTemplateSpec") or {}).get("spec") or {})
    volumes = pts_spec.get("volumes") or []
    if not any(v.get("name") == "tmp" and "emptyDir" in v for v in volumes):
        bad.append(f"{name} podTemplateSpec volumes={volumes!r} carry no tmp emptyDir volume (AD-503 C13 AC1)")
    mcp_c = next((c for c in (pts_spec.get("containers") or []) if c.get("name") == "mcp"), None)
    if mcp_c is None:
        bad.append(f"{name} podTemplateSpec carries no mcp container (AD-503 C13 AC1)")
    else:
        mounts = mcp_c.get("volumeMounts") or []
        if not any(m.get("name") == "tmp" and m.get("mountPath") == "/tmp" for m in mounts):
            bad.append(f"{name} mcp container volumeMounts={mounts!r} carry no tmp mount at /tmp (AD-503 C13 AC1)")
        # AD-503 C14 (AC2, re-scoped 2026-12-26): no probe assertion
        # here. The live pod-spec readback (dev handoff, 2026-12-26)
        # shows mcp-research-0 / mcp-research-ddg-0 carry no
        # liveness/readiness/startup probes, and every GET / 404 comes
        # from the proxy pod IP — proxyrunner polling the backend
        # root, not a kubelet probe. The MCPServer CRD has no
        # health-check knob, so a podTemplateSpec probe would not
        # stop the 404s; /health exists upstream but is not a GET /
        # fix. The stale-ref grep proof (ad-388-gptr-mcp.sh t5) is
        # C14's remaining repo-side contract.

searx_env = {e["name"]: e.get("value") for e in servers["mcp-research"].get("env", [])}
ddg_env = {e["name"]: e.get("value") for e in servers["mcp-research-ddg"].get("env", [])}
if searx_env.get("RETRIEVER") != "searx" or searx_env.get("SEARX_URL") != "http://dev-searxng.default.svc.cluster.local:8080":
    bad.append(f"mcp-research RETRIEVER/SEARX_URL is {searx_env.get('RETRIEVER')!r}/{searx_env.get('SEARX_URL')!r}, want searx + the in-cluster literal")
if ddg_env.get("RETRIEVER") != "duckduckgo":
    bad.append(f"mcp-research-ddg RETRIEVER={ddg_env.get('RETRIEVER')!r}, want 'duckduckgo' (C07 AC1)")
if "SEARX_URL" in ddg_env:
    bad.append("mcp-research-ddg carries SEARX_URL — the DDG retriever needs no SEARX_URL (C07 AC1)")
if set(ddg_env) != (set(searx_env) - {"SEARX_URL"}) | {"RETRIEVER"}:
    bad.append(f"mcp-research-ddg env keys {sorted(ddg_env)} are not the searx keys minus SEARX_URL")

ingress = [d for d in docs if d.get("kind") == "Ingress" and "mcp" in d["metadata"]["name"]]
paths = {}
for ing in ingress:
    for rule in ing["spec"].get("rules", []):
        for p in rule.get("http", {}).get("paths", []):
            paths[p.get("path")] = p["backend"]["service"]
for path, want_backend in (("/research", "mcp-mcp-research-proxy"),
                           ("/research-ddg", "mcp-mcp-research-ddg-proxy")):
    svc = paths.get(path)
    if svc is None:
        bad.append(f"no ingress path {path} rendered")
    elif svc.get("name") != want_backend:
        bad.append(f"ingress {path} routes to {svc.get('name')!r}, want {want_backend}")
if bad:
    sys.exit("FAIL: t1: " + "; ".join(bad))
print("ok: t1: mcp-research + mcp-research-ddg render with the C05 tuned env, "
      "RETRIEVER duckduckgo, no SEARX_URL, ingress /research + /research-ddg, "
      "and the C13 tmp fix (C07 AC1; AD-503 C13 AC1)")
PY
      checks=$((checks + 1))
    fi
  fi
fi

# --- t2: both client rows carry the fleet remote-entry shape -----------
if want t2; then
  python3 - "$OC_CFG" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
def block_for(key):
    m = re.search(r'"' + re.escape(key) + r'"\s*:\s*\{', text)
    if not m:
        sys.exit(f"FAIL: t2: no {key} object in the mcp.servers map")
    start = m.end() - 1
    depth = 0
    for i in range(start, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
    sys.exit(f"FAIL: t2: {key} block has unbalanced braces")
for key, url in (("dev-research", "https://mcp.dev.scifi.farm/research/mcp"),
                 ("dev-research-ddg", "https://mcp.dev.scifi.farm/research-ddg/mcp")):
    block = block_for(key)
    if f'"url": "{url}"' not in block:
        sys.exit(f"FAIL: t2: {key} does not point at {url}")
    for frag in ('"type": "remote"', '"disabled": false'):
        if frag not in block:
            sys.exit(f"FAIL: t2: {key} entry lacks {frag} (fleet remote-entry shape)")
    # AD-503 C17 (AC1): timeout {catalog: 60000} only — execution is
    # absent so the 12-hour execution default applies (schema + docs +
    # binary; the C15 1800000 cap is deleted, not raised).
    for frag in ('"timeout"', '"catalog": 60000'):
        if frag not in block:
            sys.exit(f"FAIL: t2: {key} entry lacks {frag} (AD-503 C17 AC1)")
    if '"execution"' in block:
        sys.exit(f"FAIL: t2: {key} carries an execution key — C17 deletes the "
                 "30-minute cap; execution must be absent (AD-503 C17 AC1)")
    for banned in ('"oauth"', '"headers"'):
        if banned in block:
            sys.exit(f"FAIL: t2: {key} must NOT carry {banned} — the key rides server-side (fleet shape)")
print("ok: t2: dev-research + dev-research-ddg carry the fleet shape + timeout {catalog: 60000} only (C07 AC1; AD-503 C17 AC1)")
PY
  checks=$((checks + 1))
fi

[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-503-research-ddg ($checks checks)"