#!/usr/bin/env bash
# AD-388 C03 contract (gptr-mcp MCP server landing), service-side half, from
# the chunk's "## Tests" section. The Dockerfile half lives in
# tests/containers/gptr-mcp.sh. AC trace:
#   t1[C03 AC1+AC2]  the dev hivetools slice renders MCPServer mcp-research
#                    (AD-503 C06 rename: server key gptr-mcp -> research,
#                    client dev-gptr-mcp -> dev-research, ingress
#                    /gptr-mcp -> /research; image/container/renovate
#                    depName stay gptr-mcp):
#                    image git.spencerslab.com/curatedforest/gptr-mcp:main
#                    (owner ruling 2026-12-19 option b — the forge registry;
#                    supersedes the chunk's ghcr AC text), transport
#                    streamable-http, mcpPort
#                    8000, env set (MCP_TRANSPORT, OPENAI_BASE_URL public
#                    literal, tier roster, RETRIEVER/SEARX_URL in-cluster,
#                    EMBEDDING as a clean openai:<model> token (C04 repin —
#                    the value join rides ad-388-c04-embedding.sh t2), no
#                    HF_HOME (bake dropped, owner ruling 2026-12-19), secrets[]
#                    wired to the C01 key seat, ingress path
#                    /research -> mcp-mcp-research-proxy:8000.
#   t2[C03 AC3]      .opencode/opencode.jsonc carries dev-research with the
#                    fleet's exact remote-entry shape.
#                    [AD-503 C15/C17, dated 2026-12-26: the row carries
#                    timeout {catalog: 60000} only — C17 deletes the
#                    C15 execution: 1800000 cap, restoring the grounded
#                    12-hour execution default (43200000 ms, schema +
#                    docs + binary; EXPLORE.md § 30-minute timeout
#                    grounding). The old 60.009 s premise is refuted.]
#   t3[C03 AC4]      rulesync generate --check clean (overview.md row edit +
#                    regeneration committed together).
#   t4[C03 AC6]      tests/renovate/dockerfile-pins.sh still green with the
#                    new Dockerfile in its enumeration.
#   t1[AD-503 C13/C20]  rendered mcp-research carries the writable-/tmp
#                    fix (TMPDIR=/tmp, tmp emptyDir volume, mcp container
#                    volumeMount at /tmp) and the C20 proxy
#                    resourceOverrides (TOOLHIVE_PROXY_REQUEST_TIMEOUT
#                    2h; carriers are mcp-research, mcp-research-swift
#                    and mcp-researcher, C19+C20).
#                    C14's GET / 404 is proxy-owned (recorded finding,
#                    2026-12-26) — no probe assertion; the stale-ref
#                    proof is t5.
#   t5[AD-503 C14]   stale-reference grep proof: no dev-gptr-mcp /
#                    mcp-gptr-mcp / /gptr-mcp/mcp (or a gptr-mcp key) in
#                    services/, .opencode/, .rulesync/, AGENTS.md,
#                    charts/, custom-values/.
#
# t1 renders the hivetools chart from a /tmp COPY after `helm dependency
# update` (its toolhive-operator deps are OCI; charts/**/charts is gitignored
# and the worktree is never written) — registry-unreachable is skip-with-
# warning, per tests/services/dev-mcp-fleet.sh. t3 uses npx --no-install so
# rulesync never reaches the network by this script's fault.
#
# Usage: bash tests/services/ad-388-gptr-mcp.sh [t1] [t2] ...
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

DEV_VALUES="services/dev/prod/values.yaml"
HIVETOOLS_CHART="charts/hivetools"
OC_CFG=".opencode/opencode.jsonc"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'SKIP: %s\n' "$1"; }

# Test-id filter: no args runs everything; `want a b` runs when any of the
# given ids was requested (so a render block can hang off t1 OR t2).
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

WORK=$(mktemp -d /tmp/opencode/ad-388-gptr-mcp.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- t1: dev hivetools slice renders MCPServer mcp-research (C03 AC1+AC2) ----
if want t1; then
  if [ -z "$helm_bin" ]; then
    skip "t1: no helm binary; hivetools render not run"
  else
    chart_copy="$WORK/hivetools"
    cp -a "$HIVETOOLS_CHART" "$chart_copy"
    if ! (cd "$chart_copy" && "$helm_bin" dependency update .) >"$WORK/dep.log" 2>&1; then
      skip "t1: helm dependency update could not reach the OCI registry here; t1 not run (log at $WORK/dep.log)"
    else
      # Fixture: the dev hivetools slice LIFTED the way production lifts it —
      # services/base/appset-charts.yaml merges the service `hivetools:` map's
      # CONTENTS to the chart root, and charts/hivetools reads ONLY .Values.mcp
      # there (wrapping as {"hivetools": ...} renders zero servers). Plus the
      # render-time identity keys the chart's ingress template reads.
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
import os, re, sys, yaml

docs = [d for d in yaml.safe_load_all(open(os.environ["HIVETOOLS_RENDER"])) if d]
servers = [d for d in docs
           if d.get("kind") == "MCPServer"
           and d["metadata"]["name"] == "mcp-research"]
if len(servers) != 1:
    sys.exit(f"FAIL: t1: expected exactly one MCPServer mcp-research; found {len(servers)}")
spec = servers[0]["spec"]
env = {e["name"]: e.get("value") for e in spec.get("env", [])}
bad = []
if spec.get("image") != "git.spencerslab.com/curatedforest/gptr-mcp:main":
    bad.append(f"image={spec.get('image')!r} (owner ruling 2026-12-19 option b: the forge registry literal)")
if spec.get("transport") != "streamable-http":
    bad.append(f"transport={spec.get('transport')!r}")
if spec.get("mcpPort") != 8000:
    bad.append(f"mcpPort={spec.get('mcpPort')!r}")
for name, want in (
    ("MCP_TRANSPORT", "streamable-http"),
    ("OPENAI_BASE_URL", "https://ai-router.spencerslab.com/v1"),
    ("FAST_LLM", "openai:Small"),
    ("SMART_LLM", "openai:Medium"),
    ("STRATEGIC_LLM", "openai:Medium"),
    ("RETRIEVER", "searx"),
    ("SEARX_URL", "http://dev-searxng.default.svc.cluster.local:8080"),
):
    if env.get(name) != want:
        bad.append(f"env {name}={env.get(name)!r} want {want!r}")
# C04 repin (owner ruling 2026-12-19): EMBEDDING RETURNS as a clean
# provider:model token routed at the LiteLLM embedding row — the exact value
# join (openai:<litellm model_name>) is tests/services/ad-388-c04-embedding.sh
# t2's contract; here the shape plus the still-dropped HF_HOME are pinned.
if not re.fullmatch(r"openai:[A-Za-z0-9._-]+", str(env.get("EMBEDDING", ""))):
    bad.append(f"EMBEDDING={env.get('EMBEDDING')!r} — the C04 repin owes a clean openai:<model> value")
if "HF_HOME" in env:
    bad.append("env HF_HOME present — the embedding bake was dropped (owner ruling 2026-12-19)")
secrets = spec.get("secrets") or []
if not secrets:
    bad.append("secrets[] empty — the C01 key seat must wire OPENAI_API_KEY")
else:
    targets = [s.get("targetEnvName") for s in secrets]
    if "OPENAI_API_KEY" not in targets:
        bad.append(f"secrets[] targets {targets}; none is OPENAI_API_KEY")
# AD-503 C13 (AC1): the read-only-rootfs /tmp fix, mirroring the C10 LDR
# entry exactly — TMPDIR env, a tmp emptyDir volume, and an mcp container
# volumeMount at /tmp. No readOnlyRootFilesystem assertion: the LDR fix
# relies on the operator default, and C13 mirrors it.
if env.get("TMPDIR") != "/tmp":
    bad.append(f"env TMPDIR={env.get('TMPDIR')!r}, want '/tmp' (AD-503 C13 AC1)")
pts_spec = ((spec.get("podTemplateSpec") or {}).get("spec") or {})
volumes = pts_spec.get("volumes") or []
if not any(v.get("name") == "tmp" and "emptyDir" in v for v in volumes):
    bad.append(f"podTemplateSpec volumes={volumes!r} carry no tmp emptyDir volume (AD-503 C13 AC1)")
mcp_c = next((c for c in (pts_spec.get("containers") or []) if c.get("name") == "mcp"), None)
if mcp_c is None:
    bad.append("podTemplateSpec carries no mcp container (AD-503 C13 AC1)")
else:
    mounts = mcp_c.get("volumeMounts") or []
    if not any(m.get("name") == "tmp" and m.get("mountPath") == "/tmp" for m in mounts):
        bad.append(f"mcp container volumeMounts={mounts!r} carry no tmp mount at /tmp (AD-503 C13 AC1)")
# AD-503 C20 (AC1): the proxyDeployment env rides resourceOverrides —
# the operator applies it to the proxy Deployment container, where the
# 60 s stdio correlation timeout lives (C19's passthrough). Exactly
# one entry, 2h, on mcp-research; every other rendered MCPServer
# except mcp-research-swift and mcp-researcher (C19/C20) carries no
# resourceOverrides — research-ddg is explicitly out of scope.
proxy_env = (((spec.get("resourceOverrides") or {}).get("proxyDeployment") or {}).get("env") or [])
if proxy_env != [{"name": "TOOLHIVE_PROXY_REQUEST_TIMEOUT", "value": "2h"}]:
    bad.append(f"resourceOverrides.proxyDeployment.env={proxy_env!r}, want exactly "
               "[{{name: TOOLHIVE_PROXY_REQUEST_TIMEOUT, value: '2h'}}] (AD-503 C20 AC1)")
for other in docs:
    if other.get("kind") == "MCPServer" and other["metadata"]["name"] not in (
            "mcp-research", "mcp-research-swift", "mcp-researcher") \
            and "resourceOverrides" in (other.get("spec") or {}):
        bad.append(f"{other['metadata']['name']} carries resourceOverrides — only mcp-research "
                   "and mcp-research-swift (C20) and mcp-researcher (C19) get the proxy "
                   "timeout raise (AD-503 C20 AC1)")
# AD-503 C14 (AC2, re-scoped 2026-12-26): no probe assertion here.
# The live pod-spec readback (dev handoff, 2026-12-26) shows
# mcp-research-0 carries no liveness/readiness/startup probes, and
# every GET / 404 comes from the proxy pod IP — proxyrunner polling
# the backend root, not a kubelet probe. The MCPServer CRD has no
# health-check knob, so a podTemplateSpec probe would not stop the
# 404s; /health exists upstream but is not a GET / fix. The stale-ref
# grep proof (t5) is C14's remaining repo-side contract.
ingress = [d for d in docs if d.get("kind") == "Ingress"
           and "mcp" in d["metadata"]["name"]]
found_path = False
for ing in ingress:
    for rule in ing["spec"].get("rules", []):
        for p in rule.get("http", {}).get("paths", []):
            if p.get("path") == "/research":
                found_path = True
                backend = p["backend"]["service"]
                if backend.get("name") != "mcp-mcp-research-proxy":
                    bad.append(f"ingress /research routes to {backend.get('name')!r}, "
                               "want mcp-mcp-research-proxy")
if not found_path:
    bad.append("no ingress path /research rendered")
if bad:
    sys.exit("FAIL: t1: " + "; ".join(bad))
print("ok: t1: MCPServer mcp-research renders with image/transport/port/env/secrets + ingress path, "
      "the C13 tmp fix and the C20 proxy resourceOverrides (C03 AC1+AC2; AD-503 C13/C20 AC1)")
PY
      checks=$((checks + 1))
    fi
  fi
fi

# --- t2: client row in .opencode/opencode.jsonc (C03 AC3) ---------------------
if want t2; then
  grep -q '"dev-research"' "$OC_CFG" \
    || fail "t2: $OC_CFG carries no dev-research entry"
  grep -q 'https://mcp.dev.scifi.farm/research/mcp' "$OC_CFG" \
    || fail "t2: dev-research does not point at https://mcp.dev.scifi.farm/research/mcp"
  # Fleet remote-entry shape: type remote + disabled:false, plus the
  # AD-503 C17 timeout shape — catalog 60000 only, execution absent.
  # execution defaults to 43200000 ms (12 h) when omitted (schema +
  # docs + local binary, EXPLORE.md § 30-minute timeout grounding);
  # the C15 execution: 1800000 cap is deleted, not raised.
  python3 - "$OC_CFG" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r'"dev-research"\s*:\s*\{', text)
if not m:
    sys.exit("FAIL: t2: no dev-research object in the mcp.servers map")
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
    sys.exit("FAIL: t2: dev-research block has unbalanced braces")
for frag in ('"type": "remote"', '"disabled": false'):
    if frag not in block:
        sys.exit(f"FAIL: t2: dev-research entry lacks {frag} (fleet remote-entry shape)")
for frag in ('"timeout"', '"catalog": 60000'):
    if frag not in block:
        sys.exit(f"FAIL: t2: dev-research entry lacks {frag} (AD-503 C17 AC1)")
if '"execution"' in block:
    sys.exit("FAIL: t2: dev-research carries an execution key — C17 deletes the "
             "30-minute cap; execution must be absent so the 12-hour default "
             "applies (AD-503 C17 AC1)")
for banned in ('"oauth"', '"headers"'):
    if banned in block:
        sys.exit(f"FAIL: t2: dev-research must NOT carry {banned} — the key rides server-side")
print("ok: t2: dev-research carries the fleet shape + timeout {catalog: 60000} only (C03 AC3; AD-503 C17 AC1)")
PY
  checks=$((checks + 1))
fi

# --- t3: rulesync generated surfaces current (C03 AC4) ------------------------
if want t3; then
  if ! command -v npx >/dev/null 2>&1; then
    skip "t3: npx not available; rulesync check not run"
  elif ! npx --no-install rulesync generate --check >"$WORK/rulesync.log" 2>&1; then
    tail -n 20 "$WORK/rulesync.log" >&2
    fail "t3: rulesync generate --check dirty (source + generated must be committed together)"
  else
    ok "t3: rulesync generate --check clean (C03 AC4)"
  fi
fi

# --- t4: renovate Dockerfile enumeration gains no NEW failures (C03 AC6) -----
# Baseline caveat measured 2026-12-19: dockerfile-pins.sh is ALREADY red on
# this branch with 4 drift failures (node/@opencode versions and the
# gpt-researcher pin expectations lag renovate.json) — unrelated to this
# ticket, so "fully green" is not a contract dev can satisfy here. The
# contract is instead: the new gptr-mcp Dockerfile, now in the script's
# per-file enumeration, must not ADD a failure (a malformed pin/annotation
# shows up as a new subject line).
if want t4; then
  if ! command -v node >/dev/null 2>&1; then
    export NVM_DIR=/home/coder/.nvm
    # shellcheck disable=SC1091
    [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" >/dev/null 2>&1 || true
  fi
  if ! command -v node >/dev/null 2>&1; then
    skip "t4: node not available; dockerfile-pins.sh not run"
  else
    bash tests/renovate/dockerfile-pins.sh >"$WORK/pins.log" 2>&1 || true
    new_fail=$(grep -E '^fail: ' "$WORK/pins.log" | grep -vE \
      'c2: new manager|c2: git-pin manager|g6: default leg B on gpt-researcher' || true)
    if [ -n "$new_fail" ]; then
      printf '%s\n' "$new_fail" >&2
      fail "t4: dockerfile-pins.sh gained a failure beyond the 2026-12-19 baseline"
    fi
    ok "t4: dockerfile-pins.sh adds no failure beyond baseline (C03 AC6)"
  fi
fi

# --- t5: no stale dev-gptr-mcp reference survives the C06 rename ----------
# AD-503 C14 AC1: dev-gptr-mcp / mcp-gptr-mcp / the /gptr-mcp/mcp URL
# (and a bare gptr-mcp key) appear only in containers/gptr-mcp/,
# renovate.json, test file names/history, and the historical plan
# folders — this scope (services/, .opencode/, .rulesync/, AGENTS.md,
# charts/, custom-values/) must carry none. The sanctioned container
# path containers/gptr-mcp (a directory mention, not a server name)
# is deliberately not matched.
if want t5; then
  python3 - <<'PY'
import re, sys
from pathlib import Path
pat = re.compile(r'(?:dev-gptr-mcp|mcp-gptr-mcp|/gptr-mcp/mcp|/gptr-mcp["\'])|^\s*gptr-mcp\s*:')
hits = []
for base in ("services", ".opencode", ".rulesync", "charts", "custom-values"):
    for p in sorted(Path(base).rglob("*")):
        if not p.is_file():
            continue
        try:
            lines = p.read_text(errors="ignore").splitlines()
        except Exception:
            continue
        for i, ln in enumerate(lines, 1):
            if pat.search(ln):
                hits.append(f"{p}:{i}: {ln.strip()}")
for i, ln in enumerate(Path("AGENTS.md").read_text().splitlines(), 1):
    if pat.search(ln):
        hits.append(f"AGENTS.md:{i}: {ln.strip()}")
if hits:
    sys.exit("FAIL: t5: stale dev-gptr-mcp reference(s) survive the C06 rename (AD-503 C14 AC1):\n"
             + "\n".join(hits))
print("ok: t5: no dev-gptr-mcp / mcp-gptr-mcp / /gptr-mcp/mcp reference in services/, "
      ".opencode/, .rulesync/, AGENTS.md, charts/, custom-values/ (AD-503 C14 AC1)")
PY
  checks=$((checks + 1))
fi

[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-388-gptr-mcp ($checks checks)"