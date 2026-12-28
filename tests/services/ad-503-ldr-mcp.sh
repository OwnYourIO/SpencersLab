#!/usr/bin/env bash
# AD-503 C10 contract (LearningCircuit/local-deep-research MCP wiring),
# from the chunk's "## Tests" section. AC trace:
#   t1[C10 AC1]  the dev hivetools slice renders MCPServer
#                mcp-researcher with transport stdio (no
#                mcpPort — the ToolHive proxy serves 8080), the C09
#                image on :main, the LDR_* env locks (openai_endpoint
#                at the ai-router front, Medium tier, env-locked
#                dev-searxng instance URL; no LDR_EMBEDDINGS_* env —
#                bundled sentence_transformers stays the default),
#                the gpt-researcher-llm-key secrets seat targeting
#                LDR_LLM_OPENAI_ENDPOINT_API_KEY, the gptr-mcp
#                resources shape, and a drop-ALL non-root
#                podTemplateSpec (UID 65532 proven or ldruser 1000 —
#                C09's verdict), plus ingress /researcher.
#                [AD-503 C16, dated 2026-12-26: the hivetools key
#                local-deep-research -> researcher; the image name
#                local-deep-research-mcp is upstream and unchanged.
#                AD-503 C19/C20: t1 also pins the resourceOverrides
#                proxyDeployment env (TOOLHIVE_PROXY_REQUEST_TIMEOUT
#                2h) on mcp-researcher, mcp-research and
#                mcp-research-swift — the 60 s cap is the
#                proxyrunner's correlation timeout, not a
#                client timeout.]
#   t2[C10 AC2]  .opencode/opencode.jsonc carries
#                dev-researcher mirroring the dev-research
#                fleet shape: remote, disabled:false, no headers;
#                oauth only as an explicit `false` if the smoke
#                recorded a sticky needs_auth badge.
#                [AD-503 C15/C17, dated 2026-12-26: the row carries
#                timeout {catalog: 60000} only — C17 deletes the C15
#                execution: 1800000 cap, restoring the grounded
#                12-hour execution default (43200000 ms).]
#
# The render follows ad-388-gptr-mcp.sh t1's fixture lift; registry-
# unreachable is skip-with-warning, per that suite.
#
# Usage: bash tests/services/ad-503-ldr-mcp.sh [t1] [t2]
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

WORK=$(mktemp -d /tmp/opencode/ad-503-ldr-mcp.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- t1: the stdio LDR entry renders with the LDR_* locks ---------------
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
servers = [d for d in docs
           if d.get("kind") == "MCPServer"
           and d["metadata"]["name"] == "mcp-researcher"]
if len(servers) != 1:
    sys.exit(f"FAIL: t1: expected exactly one MCPServer mcp-researcher; found {len(servers)}")
# AD-503 C16 AC1: the old key must not render alongside the new one.
if any(d.get("kind") == "MCPServer" and d["metadata"]["name"] == "mcp-local-deep-research"
       for d in docs):
    sys.exit("FAIL: t1: MCPServer mcp-local-deep-research still renders — the C16 rename did not land")
spec = servers[0]["spec"]
bad = []
if spec.get("image") != "git.spencerslab.com/curatedforest/local-deep-research-mcp:main":
    bad.append(f"image={spec.get('image')!r}, want the C09 image on :main (brand-new-container pattern)")
if spec.get("transport") != "stdio":
    bad.append(f"transport={spec.get('transport')!r}, want 'stdio' (the proxy serves 8080)")
if "mcpPort" in spec:
    bad.append(f"mcpPort={spec.get('mcpPort')!r} present — a stdio server has no backend port")
env = {e["name"]: e.get("value") for e in spec.get("env", [])}
for name, want in (
    ("LDR_LLM_PROVIDER", "openai_endpoint"),
    ("LDR_LLM_OPENAI_ENDPOINT_URL", "https://ai-router.spencerslab.com/v1"),
    ("LDR_LLM_MODEL", "Medium"),
    ("LDR_SEARCH_ENGINE_WEB_SEARXNG_DEFAULT_PARAMS_INSTANCE_URL",
     "http://dev-searxng.default.svc.cluster.local:8080"),
):
    if env.get(name) != want:
        bad.append(f"env {name}={env.get(name)!r} want {want!r}")
if any(k.startswith("LDR_EMBEDDINGS_") for k in env):
    bad.append("an LDR_EMBEDDINGS_* env is present — embeddings stay on the bundled "
               "sentence_transformers default in this chunk (C10 AC1)")
resources = spec.get("resources") or {}
if (resources.get("limits") or {}).get("cpu") != "1" \
        or (resources.get("limits") or {}).get("memory") != "2Gi" \
        or (resources.get("requests") or {}).get("cpu") != "250m" \
        or (resources.get("requests") or {}).get("memory") != "1Gi":
    bad.append(f"resources={resources!r}, want the gptr-mcp shape (limits 1/2Gi, requests 250m/1Gi)")
secrets = spec.get("secrets") or []
if len(secrets) != 1 or secrets[0].get("name") != "gpt-researcher-llm-key" \
        or secrets[0].get("key") != "OPENAI_API_KEY" \
        or secrets[0].get("targetEnvName") != "LDR_LLM_OPENAI_ENDPOINT_API_KEY":
    bad.append(f"secrets[]={secrets!r}, want the single gpt-researcher-llm-key seat "
               "targeting LDR_LLM_OPENAI_ENDPOINT_API_KEY (C10 AC3)")
# AD-503 C19 (AC1): the proxyDeployment env rides resourceOverrides —
# the operator applies it to the proxy Deployment container, where the
# 60 s stdio correlation timeout lives. Exactly one entry, 2h, on
# mcp-researcher; AD-503 C20 extends the same single entry to
# mcp-research and mcp-research-swift (research-ddg stays out).
proxy_env = (((spec.get("resourceOverrides") or {}).get("proxyDeployment") or {}).get("env") or [])
if proxy_env != [{"name": "TOOLHIVE_PROXY_REQUEST_TIMEOUT", "value": "2h"}]:
    bad.append(f"resourceOverrides.proxyDeployment.env={proxy_env!r}, want exactly "
               "[{{name: TOOLHIVE_PROXY_REQUEST_TIMEOUT, value: '2h'}}] (AD-503 C19 AC1)")
for other in docs:
    if other.get("kind") == "MCPServer" and other["metadata"]["name"] not in (
            "mcp-research", "mcp-research-swift", "mcp-researcher") \
            and "resourceOverrides" in (other.get("spec") or {}):
        bad.append(f"{other['metadata']['name']} carries resourceOverrides — only "
                   "mcp-research and mcp-research-swift (C20) and mcp-researcher "
                   "(C19) get the proxy timeout raise (AD-503 C19/C20 AC1)")
containers = (((spec.get("podTemplateSpec") or {}).get("spec") or {}).get("containers") or [])
mcp_c = next((c for c in containers if c.get("name") == "mcp"), None)
if mcp_c is None:
    bad.append("podTemplateSpec carries no mcp container")
else:
    sc = mcp_c.get("securityContext") or {}
    if sc.get("runAsNonRoot") is not True or sc.get("allowPrivilegeEscalation") is not False:
        bad.append(f"mcp securityContext={sc!r}, want runAsNonRoot + allowPrivilegeEscalation:false")
    if sc.get("runAsUser") not in (65532, 1000):
        bad.append(f"runAsUser={sc.get('runAsUser')!r}, want 65532 (proven) or 1000 (ldruser fallback, C09 verdict)")
    if "ALL" not in ((sc.get("capabilities") or {}).get("drop") or []):
        bad.append(f"capabilities drop={((sc.get('capabilities') or {}).get('drop'))!r}, want ALL")
ingress = [d for d in docs if d.get("kind") == "Ingress" and "mcp" in d["metadata"]["name"]]
found = False
for ing in ingress:
    for rule in ing["spec"].get("rules", []):
        for p in rule.get("http", {}).get("paths", []):
            if p.get("path") == "/researcher":
                found = True
                backend = p["backend"]["service"]
                if backend.get("name") != "mcp-mcp-researcher-proxy":
                    bad.append(f"ingress /researcher routes to {backend.get('name')!r}, "
                               "want mcp-mcp-researcher-proxy")
                if (backend.get("port") or {}).get("number") != 8080:
                    bad.append(f"ingress /researcher backend port is "
                               f"{(backend.get('port') or {}).get('number')!r}, want 8080 (proxy port)")
if not found:
    bad.append("no ingress path /researcher rendered")
if bad:
    sys.exit("FAIL: t1: " + "; ".join(bad))
print("ok: t1: MCPServer mcp-researcher renders stdio + LDR_* locks + "
      "secrets seat + resources + ingress /researcher + the C19 proxy "
      "resourceOverrides (TOOLHIVE_PROXY_REQUEST_TIMEOUT 2h) (C10 AC1; AD-503 C19 AC1)")
PY
      checks=$((checks + 1))
    fi
  fi
fi

# --- t2: client row mirrors the credential-free fleet shape -------------
if want t2; then
  python3 - "$OC_CFG" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
# AD-503 C16 AC2: the old client key must not survive the rename.
if '"dev-local-deep-research"' in text:
    sys.exit('FAIL: t2: dev-local-deep-research still appears in .opencode/opencode.jsonc (C16 AC2)')
m = re.search(r'"dev-researcher"\s*:\s*\{', text)
if not m:
    sys.exit("FAIL: t2: no dev-researcher object in the mcp.servers map")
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
    sys.exit("FAIL: t2: dev-researcher block has unbalanced braces")
if '"url": "https://mcp.dev.scifi.farm/researcher/mcp"' not in block:
    sys.exit("FAIL: t2: dev-researcher does not point at https://mcp.dev.scifi.farm/researcher/mcp")
for frag in ('"type": "remote"', '"disabled": false'):
    if frag not in block:
        sys.exit(f"FAIL: t2: dev-researcher entry lacks {frag} (fleet remote-entry shape)")
# AD-503 C17 (AC1): timeout {catalog: 60000} only — execution is
# absent so the 12-hour execution default applies (schema + docs +
# binary; the C15 1800000 cap is deleted, not raised).
for frag in ('"timeout"', '"catalog": 60000'):
    if frag not in block:
        sys.exit(f"FAIL: t2: dev-researcher entry lacks {frag} (AD-503 C17 AC1)")
if '"execution"' in block:
    sys.exit("FAIL: t2: dev-researcher carries an execution key — C17 deletes the "
             "30-minute cap; execution must be absent (AD-503 C17 AC1)")
if '"headers"' in block:
    sys.exit("FAIL: t2: dev-researcher must NOT carry \"headers\" — the key rides server-side")
if '"oauth"' in block and '"oauth": false' not in block:
    sys.exit("FAIL: t2: an oauth key other than explicit false — the key rides server-side, "
             "oauth:false is only the recorded needs_auth-badge verdict")
print("ok: t2: dev-researcher carries the fleet shape + timeout {catalog: 60000} only (C10 AC2; AD-503 C17 AC1)")
PY
  checks=$((checks + 1))
fi

[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-503-ldr-mcp ($checks checks)"