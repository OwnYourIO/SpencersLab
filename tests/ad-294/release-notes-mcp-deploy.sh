#!/usr/bin/env bash
# AD-294 C02 — release-notes-mcp deploy surface lane
# (2026-12-chore-renovate-skills, agent-test).
#
# Pins C02's acceptance criteria: the digest-pinned annotated Dockerfile
# (AC1), the rendered MCPServer mcp-release-notes shape in the gpu hivetools
# slice (AC2, D11's :main + Always), the ExternalSecret + sentinel 1:1 secret
# law with no raw token in the diff (AC3, Q5), and the AGENTS.md MCP-table
# record in source and generated form (AC4). The container build itself is
# CI-deferred (cf-77: no daemon in agent sessions) — the forge
# build-containers.yaml fan on the pushed branch is that gate, never this
# suite.
#
# Red posture: t1/t2/t4 are DESIGNED RED pre-creation (no Dockerfile, no
# values entry, no table row at base). t3 guards the secrets law and fails on
# the missing sentinel today. MCPServer shape asserts run through the
# hivetools slice-render precedent (dev-mcp-fleet.sh /
# hivetools-kubernetes-mcp-toml.sh): the gpu umbrella carries no chart deps
# and does NOT render MCPServers — the hivetools: block is the hivetools
# chart's values slice, rendered from a /tmp chart copy.
#
# AC trace: t1[AC1] t2[AC2] t3[AC3] t4[AC4].
#
# Usage:
#   bash tests/ad-294/release-notes-mcp-deploy.sh           # t1..t4
#   bash tests/ad-294/release-notes-mcp-deploy.sh t2 t3     # subset
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
cd "$(git rev-parse --show-toplevel)"

DOCKERFILE="containers/release-notes-mcp/Dockerfile"
GPU_VALS="services/gpu/prod/values.yaml"
GPU_CV="custom-values/gpu/prod-values.yaml"
HIVETOOLS_CHART="charts/hivetools"
TEST_UUID="11111111-2222-3333-4444-555555555555"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected t1..t4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

command -v helm >/dev/null 2>&1 \
  || fail "helm not on PATH (it lives in ~/.local/bin — exported above; AGENTS.md agent-shell recipe)"
[ -f "$GPU_VALS" ] || fail "precondition: $GPU_VALS missing"
BASE=$(git merge-base main HEAD)
# Every check writes its logs/renders here regardless of which subset runs.
WORK=$(mktemp -d /tmp/opencode/ad294-rnm.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }

# Shared /tmp chart copy + dependency update (the dev-mcp-fleet gate shape:
# an unreachable OCI registry is a network condition → skip; anything else is
# a broken chart → hard fail).
hive_copy=""
skip_hive=0
if want t2; then
  [ -d "$HIVETOOLS_CHART" ] || fail "t2: $HIVETOOLS_CHART does not exist"
  hive_copy="$WORK/hive-chart"
  mkdir -p "$hive_copy"
  cp -R "$HIVETOOLS_CHART"/. "$hive_copy"/
  dep_log="$WORK/dependency-update.log"
  if ! (cd "$hive_copy" && helm dependency update .) >"$dep_log" 2>&1; then
    if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$dep_log"; then
      skip "t2: helm dependency update could not reach the OCI registry here; the MCPServer shape arm was not run (log kept at $dep_log)"
      skip_hive=1
      hive_copy=""
    else
      tail -n 30 "$dep_log" >&2
      fail "t2: helm dependency update failed for $HIVETOOLS_CHART (log kept at $dep_log)"
    fi
  fi
fi

# --- t1: Dockerfile — digest base, D14 SHA pin, supergateway annotation (AC1) --
# The original npm-grep premise was falsified by D14 (release-notes-mcp has no
# npm publication and no upstream tags): the pin is the GitHub SHA on the
# install line, and NO renovate annotation may sit on it — the annotation
# belongs to supergateway, which does have a datasource.
if want t1; then
  [ -f "$DOCKERFILE" ] || fail "t1[AC1]: $DOCKERFILE is missing — designed red until C02"
  grep -qE '^FROM [^ @]+@sha256:[0-9a-f]{64}' "$DOCKERFILE" \
    || fail "t1[AC1]: $DOCKERFILE has no digest-pinned FROM (sha256 multi-arch index pin)"
  # D14: the literal SHA on a release-notes-mcp install line (comment lines
  # excluded — the D14 prose above the pin names the SHA too and must not
  # satisfy this gate).
  inst_lines=$(grep -vE '^[[:space:]]*#' "$DOCKERFILE" | grep 'f4c9af24f1a3b8b6429a6ecd609ef9d78d86c452' || true)
  printf '%s' "$inst_lines" | grep -q 'release-notes-mcp' \
    || fail "t1[AC1]: the D14 SHA f4c9af24… is not on a release-notes-mcp install line — designed red until C02"
  grep -qE '^#\s*renovate:\s*datasource=npm depName=supergateway\b' "$DOCKERFILE" \
    || fail "t1[AC1]: no renovate annotation for supergateway (the one pin that HAS a datasource)"
  grep -qE '^USER 1000(:1000)?\s*$' "$DOCKERFILE" \
    || fail "t1[AC1]: no USER 1000(:1000) — the podTemplateSpec runs as 1000 and the node base already owns uid/gid 1000"
  ok "t1[AC1]: digest-pinned base, D14 SHA pin on the install line, supergateway annotation, USER 1000"
fi

# --- t2: rendered MCPServer mcp-release-notes shape (AC2) ----------------------
if want t2 && [ "$skip_hive" -eq 0 ]; then
  slice="$WORK/gpu-hivetools-slice.yaml"
  python3 - "$GPU_VALS" "$slice" <<'PY' || fail "t2[AC2]: could not extract the gpu hivetools: block"
import re, sys, yaml
vals, out = sys.argv[1:3]
def load(path):
    lines = []
    with open(path) as f:
        for line in f:
            line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
            line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
            lines.append(line)
    return yaml.safe_load(''.join(lines)) or {}
h = load(vals).get('hivetools') or {}
with open(out, 'w') as f:
    yaml.safe_dump(h, f)
PY
  hive_render="$WORK/hive-render.yaml"
  hive_err="$WORK/hive-render.err"
  helm template hivetools "$hive_copy" -f "$slice" \
      --set "domain=test.example.com" --set "clusterName=gpu" --set "subDomain=gpu" \
      >"$hive_render" 2>"$hive_err" \
    || { tail -n 30 "$hive_err" >&2; fail "t2[AC2]: helm template of the hivetools copy with the gpu slice failed"; }

  python3 - "$hive_render" <<'PY' || fail "t2[AC2]: the rendered MCPServer mcp-release-notes violates the chunk contract — designed red until C02"
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
srv = next((d for d in docs
            if d.get("kind") == "MCPServer"
            and (d.get("metadata") or {}).get("name") == "mcp-release-notes"), None)
if srv is None:
    names = sorted((d.get("metadata") or {}).get("name") for d in docs if d.get("kind") == "MCPServer")
    print(f"no MCPServer mcp-release-notes in the gpu slice render (have: {names})", file=sys.stderr)
    sys.exit(1)
spec = srv.get("spec") or {}
img = str(spec.get("image", ""))
if "release-notes-mcp" not in img or not img.endswith(":main"):
    print(f"image is {img!r}, expected the curatedforest release-notes-mcp:main pin (D11)", file=sys.stderr); sys.exit(1)
if spec.get("transport") != "streamable-http":
    print(f"transport is {spec.get('transport')!r}, expected streamable-http", file=sys.stderr); sys.exit(1)
if str(spec.get("mcpPort")) != "8080":
    print(f"mcpPort is {spec.get('mcpPort')!r}, expected 8080", file=sys.stderr); sys.exit(1)
pts = spec.get("podTemplateSpec") or {}
containers = ((pts.get("spec") or {}).get("containers")) or []
mcp = next((c for c in containers if c.get("name") == "mcp"), None)
if mcp is None:
    print(f"no container named mcp in podTemplateSpec ({[c.get('name') for c in containers]})", file=sys.stderr); sys.exit(1)
if mcp.get("imagePullPolicy") != "Always":
    print(f"container mcp imagePullPolicy is {mcp.get('imagePullPolicy')!r}, expected Always (:main is mutable — D11)", file=sys.stderr); sys.exit(1)
cmd = " ".join(str(x) for x in (mcp.get("command") or []) + (mcp.get("args") or []))
for token in ("supergateway", "--stdio", "release-notes-mcp", "--outputTransport", "streamableHttp", "8080"):
    if token not in cmd:
        print(f"the supergateway bridge command lacks {token!r}: {cmd!r}", file=sys.stderr); sys.exit(1)
envfrom = mcp.get("envFrom") or []
if not any((e.get("secretRef") or {}).get("name") == "release-notes-mcp" for e in envfrom):
    print(f"container mcp does not envFrom secret release-notes-mcp ({envfrom})", file=sys.stderr); sys.exit(1)
print("t2-mcpserver-ok")
PY
  ok "t2[AC2]: rendered MCPServer mcp-release-notes carries :main + Always, streamable-http, mcpPort 8080, the supergateway bridge, container mcp and the envFrom secretRef"
fi

# --- t3: ExternalSecret + sentinel 1:1 + no raw token in the diff (AC3) --------
if want t3; then
  # (a) sentinel present under bitwardenIds
  python3 - "$GPU_VALS" <<'PY' || fail "t3[AC3]: no bitwardenIds.release-notes-mcp sentinel in $GPU_VALS — designed red until C02"
import re, sys
vals = open(sys.argv[1]).read()
m = re.search(r"^bitwardenIds:\n((?:[ \t].*\n|\n)*)", vals, re.M)
if not m or not re.search(r"^  release-notes-mcp:\s*OVERRIDE_VIA_CUSTOM_VALUES\s*$", m.group(1), re.M):
    print("no release-notes-mcp: OVERRIDE_VIA_CUSTOM_VALUES sentinel under bitwardenIds", file=sys.stderr)
    sys.exit(1)
print("sentinel-ok")
PY

  # (b) 1:1 sweep: EVERY top-level OVERRIDE_VIA_CUSTOM_VALUES sentinel in the
  # gpu values has a custom-values counterpart (the repo secrets law; the
  # pre-existing set is already 1:1, measured 2026-12-18).
  python3 - "$GPU_VALS" "$GPU_CV" <<'PY' || fail "t3[AC3]: a sentinel lacks its custom-values/gpu counterpart — the secrets law is 1:1, never 1:0"
import re, sys, yaml
vals = open(sys.argv[1]).read()
m = re.search(r"^bitwardenIds:\n((?:[ \t].*\n|\n)*)", vals, re.M)
sent = [km.group(1) for km in
        (re.match(r"^  ([\w-]+):\s*(\S+)", l) for l in m.group(1).splitlines())
        if km and km.group(2) == "OVERRIDE_VIA_CUSTOM_VALUES"]
cv = yaml.safe_load(open(sys.argv[2])) or {}
cvkeys = set((cv.get("bitwardenIds") or {}).keys())
missing = [s for s in sent if s not in cvkeys]
if missing:
    print(f"sentinels without a custom-values counterpart: {missing}", file=sys.stderr); sys.exit(1)
print(f"sweep-ok ({len(sent)} sentinels, all paired)")
PY

  # (c) the ExternalSecret renders with the sentinel resolved (umbrella render;
  # no chart deps, renders offline).
  umb_out="$WORK/umbrella-render.yaml"
  umb_err="$WORK/umbrella-render.err"
  helm template gpu services/gpu/prod \
      --set domain=spencerslab.com --set clusterName=gpu --set serviceName=gpu \
      --set "bitwardenIds.release-notes-mcp=$TEST_UUID" \
      >"$umb_out" 2>"$umb_err" \
    || { tail -n 30 "$umb_err" >&2; fail "t3[AC3]: the gpu umbrella render failed"; }
  python3 - "$umb_out" "$TEST_UUID" <<'PY' || fail "t3[AC3]: the ExternalSecret violates the github-mcp template shape (Q5) — designed red until C02"
import sys, yaml
render, uuid = sys.argv[1:3]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
es = next((d for d in docs
           if d.get("kind") == "ExternalSecret"
           and (d.get("metadata") or {}).get("name") == "release-notes-mcp"), None)
if es is None:
    print("no ExternalSecret named release-notes-mcp (templates/secret-release-notes-mcp.yaml missing)", file=sys.stderr)
    sys.exit(1)
spec = es.get("spec") or {}
if ((spec.get("target") or {}).get("name")) != "release-notes-mcp":
    print(f"target Secret name is {((spec.get('target') or {}).get('name'))!r}, expected release-notes-mcp (the entry's envFrom hardcodes it)", file=sys.stderr); sys.exit(1)
data = spec.get("data") or []
if len(data) != 1:
    print(f"{len(data)} data entries, expected exactly 1 (GITHUB_TOKEN — the env name release-notes-mcp reads)", file=sys.stderr); sys.exit(1)
d0 = data[0]
if d0.get("secretKey") != "token":
    print(f"secretKey is {d0.get('secretKey')!r}, expected token (the secret-github-mcp spelling)", file=sys.stderr); sys.exit(1)
rr = d0.get("remoteRef") or {}
if ((d0.get("sourceRef") or {}).get("storeRef") or {}).get("name") != "bitwarden-fields":
    print(f"store is {((d0.get('sourceRef') or {}).get('storeRef') or {}).get('name')!r}, expected bitwarden-fields", file=sys.stderr); sys.exit(1)
if rr.get("key") != uuid:
    print(f"remoteRef.key is {rr.get('key')!r}, expected the --set test uuid {uuid!r}", file=sys.stderr); sys.exit(1)
tmpl = ((spec.get("target") or {}).get("template") or {}).get("data") or {}
if tmpl.get("GITHUB_TOKEN") != "{{ .token }}":
    print(f"template GITHUB_TOKEN is {tmpl.get('GITHUB_TOKEN')!r}, expected {{{{ .token }}}}", file=sys.stderr); sys.exit(1)
print("es-ok")
PY

  # (d) no raw token/UUID literal in the branch diff (never commit real secrets).
  added=$({ git diff "$BASE"..HEAD; git diff; } | grep '^+' | grep -v '^+++' || true)
  if printf '%s\n' "$added" | grep -qE 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|gh[sou]_[A-Za-z0-9]{20,}'; then
    fail "t3[AC3]: the branch diff carries a GitHub token literal — never commit real secrets"
  fi
  ok "t3[AC3]: sentinel present, 1:1 sweep green, ExternalSecret mirrors the github-mcp shape, no raw token in the diff"
fi

# --- t4: AGENTS.md MCP-table record, source + generated (AC4) ------------------
if want t4; then
  grep -q 'release-notes' AGENTS.md \
    || fail "t4[AC4]: the generated AGENTS.md carries no release-notes row — designed red until C02"
  grep -l 'release-notes' .rulesync/rules/*.md >/dev/null 2>&1 \
    || fail "t4[AC4]: no .rulesync/rules source carries the release-notes row — the generated surface is never hand-edited"
  # The row names the server AND the wired-GITHUB_TOKEN rate ceiling (chunk task).
  grep 'release-notes' AGENTS.md | grep -q 'GITHUB_TOKEN' \
    || fail "t4[AC4]: the release-notes row does not name the wired-GITHUB_TOKEN rate ceiling"
  if command -v rulesync >/dev/null 2>&1; then
    timeout 300 rulesync generate --check >"$WORK/rulesync-check.log" 2>&1 \
      || { tail -n 15 "$WORK/rulesync-check.log" >&2; fail "t4[AC4]: rulesync generate --check not clean — the generated surface is stale or hand-edited"; }
  else
    skip "t4[AC4]: rulesync not resolvable here — generate --check skipped"
  fi
  ok "t4[AC4]: AGENTS.md carries the release-notes row (with the GITHUB_TOKEN ceiling), the source row exists, rulesync --check clean"
fi

printf 'ad-294 C02 release-notes-mcp deploy surface: %d checks passed\n' "$checks"