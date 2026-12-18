#!/usr/bin/env bash
# AD-294 C03 — packagetrackdev-mcp deploy surface lane
# (2026-12-chore-renovate-skills, agent-test).
#
# Pins C03's acceptance criteria: the digest-pinned annotated Dockerfile with
# the pinned package version (AC1), the rendered MCPServer mcp-packagetrack
# shape in the gpu hivetools slice with NO secret leg — keyless-core per Q6
# (AC2), the no-sentinel guarantee (AC3), and the AGENTS.md MCP-table record
# naming the packagetrack.dev SaaS dependency (AC4). The container build is
# CI-deferred (cf-77), same law as C02.
#
# Red posture: t1/t2/t4 are DESIGNED RED pre-creation. t3 is a guard: it is
# green at base only in the sense that nothing was added — it fails the moment
# a packagetrack sentinel or custom-values key appears (the keyless ruling).
# MCPServer shape asserts ride the hivetools slice-render precedent (see
# tests/ad-294/release-notes-mcp-deploy.sh header for the render path).
#
# AC trace: t1[AC1] t2[AC2] t3[AC3] t4[AC4].
#
# Usage:
#   bash tests/ad-294/packagetrack-deploy.sh           # t1..t4
#   bash tests/ad-294/packagetrack-deploy.sh t1 t3     # subset
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
cd "$(git rev-parse --show-toplevel)"

DOCKERFILE="containers/packagetrackdev-mcp/Dockerfile"
GPU_VALS="services/gpu/prod/values.yaml"
GPU_CV="custom-values/gpu/prod-values.yaml"
HIVETOOLS_CHART="charts/hivetools"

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
WORK=$(mktemp -d /tmp/opencode/ad294-pt.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }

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

# --- t1: Dockerfile — digest base, annotated pinned version, non-root (AC1) ---
if want t1; then
  [ -f "$DOCKERFILE" ] || fail "t1[AC1]: $DOCKERFILE is missing — designed red until C03"
  grep -qE '^FROM [^ @]+@sha256:[0-9a-f]{64}' "$DOCKERFILE" \
    || fail "t1[AC1]: $DOCKERFILE has no digest-pinned FROM"
  # Annotation spelling: the repo's `# renovate:` comment grammar. The datasource
  # word is dev's call per the chunk note ("follow the accepted spellings, do not
  # invent an annotation form"); the gate pins the grammar + a depName, not the
  # datasource word.
  grep -qE '^#\s*renovate:\s*datasource=[A-Za-z0-9-]+ depName=[^[:space:]]+' "$DOCKERFILE" \
    || fail "t1[AC1]: no renovate annotation (datasource=… depName=…) for the pinned package"
  # F6 reshape (planner-routed, like C02's t1): upstream has NO PyPI
  # publication (404 on all name forms), so no `pkg==X.Y.Z` form exists —
  # the pin is the repo's git+ ARG pattern: a github-tag version on the
  # install line, renovate-tracked by the git-pin manager's github-tags leg.
  grep -vE '^[[:space:]]*#' "$DOCKERFILE" | grep -q 'packagetrackdev-mcp @ git+https://github.com/packagetrack-dev/packagetrackdev-mcp\.git@' \
    || fail "t1[AC1]: no git+ install line pinning packagetrackdev-mcp at a tag — designed red until C03"
  grep -qE '^ARG PACKAGETRACK_MCP_VERSION=v?[0-9]' "$DOCKERFILE" \
    || fail "t1[AC1]: no ARG PACKAGETRACK_MCP_VERSION=v?[0-9] pin line (the renovate-tracked version identity)"
  user_line=$(grep -E '^USER ' "$DOCKERFILE" | tail -n 1 || true)
  [ -n "$user_line" ] || fail "t1[AC1]: no USER line — the container must run non-root"
  printf '%s' "$user_line" | grep -qE '^USER (0|root)([:[:space:]]|$)' \
    && fail "t1[AC1]: USER is root — the chunk requires non-root (1000 or the base's non-root user)"
  ok "t1[AC1]: digest base, annotated pinned version, non-root USER"
fi

# --- t2: rendered MCPServer mcp-packagetrack shape, no secret leg (AC2, Q6) ---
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

  python3 - "$hive_render" <<'PY' || fail "t2[AC2]: the rendered MCPServer mcp-packagetrack violates the chunk contract — designed red until C03"
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
srv = next((d for d in docs
            if d.get("kind") == "MCPServer"
            and (d.get("metadata") or {}).get("name") == "mcp-packagetrack"), None)
if srv is None:
    names = sorted((d.get("metadata") or {}).get("name") for d in docs if d.get("kind") == "MCPServer")
    print(f"no MCPServer mcp-packagetrack in the gpu slice render (have: {names})", file=sys.stderr)
    sys.exit(1)
spec = srv.get("spec") or {}
img = str(spec.get("image", ""))
if "packagetrackdev-mcp" not in img or not img.endswith(":main"):
    print(f"image is {img!r}, expected the curatedforest packagetrackdev-mcp:main pin (D11)", file=sys.stderr); sys.exit(1)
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
for token in ("supergateway", "--stdio", "--outputTransport", "streamableHttp", "8080"):
    if token not in cmd:
        print(f"the supergateway bridge command lacks {token!r}: {cmd!r}", file=sys.stderr); sys.exit(1)
# Q6 keyless-core: no envFrom, no secretRef, no MCPServer secrets key anywhere.
if mcp.get("envFrom"):
    print(f"container mcp carries envFrom {mcp.get('envFrom')} — keyless-core has NO secret leg (Q6)", file=sys.stderr); sys.exit(1)
blob = yaml.safe_dump(pts)
for banned in ("secretRef", "secretKeyRef"):
    if banned in blob:
        print(f"podTemplateSpec carries {banned} — keyless-core has NO secret leg (Q6)", file=sys.stderr); sys.exit(1)
if spec.get("secrets"):
    print(f"MCPServer spec carries secrets {spec.get('secrets')} — keyless-core has NO secret leg (Q6)", file=sys.stderr); sys.exit(1)
print("t2-mcpserver-ok")
PY
  ok "t2[AC2]: rendered MCPServer mcp-packagetrack carries :main + Always, streamable-http, mcpPort 8080, the bridge, container mcp — and no secret leg anywhere (Q6)"
fi

# --- t3: no sentinel, custom-values untouched by this chunk (AC3) -------------
if want t3; then
  python3 - "$GPU_VALS" "$GPU_CV" <<'PY' || fail "t3[AC3]: a packagetrack secret leg appeared — keyless-core has none (Q6, AC3)"
import re, sys, yaml
vals = open(sys.argv[1]).read()
m = re.search(r"^bitwardenIds:\n((?:[ \t].*\n|\n)*)", vals, re.M)
if m and re.search(r"^  packagetrack[\w-]*:", m.group(1), re.M):
    print("a packagetrack key sits under bitwardenIds — the chunk forbids the sentinel", file=sys.stderr)
    sys.exit(1)
cv = yaml.safe_load(open(sys.argv[2])) or {}
if any(k.startswith("packagetrack") for k in (cv.get("bitwardenIds") or {})):
    print("a packagetrack key sits in custom-values/gpu — the chunk leaves that file to C02's leg only", file=sys.stderr)
    sys.exit(1)
print("keyless-ok")
PY
  # The branch diff adds no packagetrack line to custom-values (C02's
  # release-notes-mcp lines there are legitimate; packagetrack ones are not).
  added=$({ git diff "$BASE"..HEAD -- "$GPU_CV"; git diff -- "$GPU_CV"; } | grep '^+' | grep -v '^+++' || true)
  printf '%s\n' "$added" | grep -qi 'packagetrack' \
    && fail "t3[AC3]: the branch diff adds a packagetrack line to $GPU_CV — custom-values stays untouched by this chunk"
  ok "t3[AC3]: no packagetrack sentinel, no packagetrack custom-values entry, none added by the diff"
fi

# --- t4: AGENTS.md MCP-table record, source + generated (AC4) ------------------
if want t4; then
  grep -q 'packagetrack' AGENTS.md \
    || fail "t4[AC4]: the generated AGENTS.md carries no packagetrack row — designed red until C03"
  grep -l 'packagetrack' .rulesync/rules/*.md >/dev/null 2>&1 \
    || fail "t4[AC4]: no .rulesync/rules source carries the packagetrack row — the generated surface is never hand-edited"
  # The row names the server AND the packagetrack.dev SaaS-backend dependency
  # (chunk task; the recorded risk Q6 keeps).
  grep 'packagetrack' AGENTS.md | grep -q 'packagetrack\.dev' \
    || fail "t4[AC4]: the packagetrack row does not name the packagetrack.dev SaaS dependency"
  if command -v rulesync >/dev/null 2>&1; then
    timeout 300 rulesync generate --check >"$WORK/rulesync-check.log" 2>&1 \
      || { tail -n 15 "$WORK/rulesync-check.log" >&2; fail "t4[AC4]: rulesync generate --check not clean — the generated surface is stale or hand-edited"; }
  else
    skip "t4[AC4]: rulesync not resolvable here — generate --check skipped"
  fi
  ok "t4[AC4]: AGENTS.md carries the packagetrack row (with the SaaS dependency), the source row exists, rulesync --check clean"
fi

printf 'ad-294 C03 packagetrack deploy surface: %d checks passed\n' "$checks"