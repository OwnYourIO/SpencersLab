#!/usr/bin/env bash
# gpu Forgejo runner instance contract (cf-104 C05): a SECOND runner release,
# on the gpu cluster, dialing out over HTTPS to the INFRA Forgejo
# (https://git.spencerslab.com — plan Q13 answer; gpu has no Forgejo of its
# own). Named after the gpu-coder-sso.sh precedent: one suite per gpu service
# surface.
#
# Leg -> acceptance-criteria map (plan test contract, section C):
#   g1  harness: dependency build of a charts/forgejo-runner copy  plan Commands
#   g2  standalone render of the gpu release (names, replicas, VCTs,
#       labels map == the post-C04 act set)                       C05 AC1
#   g3  the SERVICES file carries the top-level slice with the exact
#       infra URL, and no in-cluster/dead host anywhere            C05 AC2
#   g4  charts: alias entry + trio-exemption comment + no new
#       ingress.subdomains entry                                   C05 AC3
#   g5  custom-values UUID for the runner token, naming the new
#       forgejo-runner item; the reserved dev item never here       C05 AC4
#   g6  gpu umbrella sentinel sweep at the pinned baseline 0 (gpu joined the
#       canonical trio at AD-530 C07/H13; the eight AD-542 copies still pin 1
#       in their own suites)                                              C05 AC5
#   g6b the sentinel-free forgejo-runner-gpu CHILD-SLICE JSON through the
#       base appset-charts render (AD-530 C01 re-home of g6's old blob leg) C05 AC5
#   g7  blast radius: dev runner trio untouched, no gpu Forgejo or
#       SeaweedFS, runner chart untouched beyond C04's swap         C05 AC6
#   g8  the SERVICES slice carries app-template.controllers.runner.
#       replicas: 6 — owner ruling 2026-12-20/21 (AD-402 amends D57) C16 (a)
#   g9  the deployed render keeps runner capacity 1 (stay-1 ruling)  C16 (b)
#   g10 the chart default renders replicas 1 with NO override       C16 (c)
#
# Why the URL is pinned instead of derived: `git.spencerslab.com` is the infra
# instance's canonical DOMAIN/ROOT_URL host and split DNS carries it to the
# lab-side hub; the `forgejo.spencerslab.com` alias exists repo-side but from
# gpu resolves to the public edge, where TLS fails a certificate name
# mismatch (EXPLORE R3) — so the alias is banned, not merely disfavoured. An
# in-cluster URL is dead on gpu: no forgejo service exists there.
#
# Red-first by design: g2 stops on cf-6-debug-forge-runner-docker-1 — its
# ACT_LABELS wait on the run-1 DEV move re-pointing the chart default to the
# infra instance registry (earlier stops: cf-104's C04/C05, then cf-55's C06;
# same stop, new content). g7 is the blast-radius gate: green while the chart
# and services/dev diffs stay inside their bounded sanctioned classes, red on
# anything wider (re-armed by D41, cf-6 OQ-C, and the run-1 R2′ two-class
# re-arm; g3 additionally guards that gpu NEVER gains a labels override).
#
# Harness per tests/services/infra-forgejo.sh:1-30 (helm from HELM_BIN/PATH/
# ~/.local/bin//tmp/opencode, else v3.21.4 downloaded there; renders on
# /tmp/opencode copies, never in the worktree; registry-unreachable renders
# SKIP instead of failing).
#
# Run from the repo root (or anywhere in the worktree):
#   bash tests/services/gpu-forgejo-runner.sh
set -euo pipefail

export PATH=$HOME/.local/bin:$PATH   # FRICTION seed: helm lives at ~/.local/bin

cd "$(git rev-parse --show-toplevel)"

RUNNER="charts/forgejo-runner"
GPU="services/gpu/prod"
GPU_VALUES="$GPU/values.yaml"
GPU_CV="custom-values/gpu/prod-values.yaml"
APP="forgejo-runner-gpu"

# Q13 answer: the runner serves the infra instance; canonical host, no
# trailing slash.
GPU_URL='https://git.spencerslab.com'
# Dead or wrong targets for a gpu pod (EXPLORE R3, R5): the in-cluster URLs of
# the dev and infra clusters, and the alias whose public path fails TLS.
BANNED='http://dev-forgejo-http http://infra-forgejo-http forgejo.spencerslab.com'

# Measured baseline AFTER C07: zero OVERRIDE_ lines in the gpu umbrella
# render. History: the trio rode ONE whole-values-JSON line of the legacy
# blob (pin 1 at H12, FRICTION 2026-11-03); the owner's H13 directive
# (2027-01-01) moved gpu into the canonical de-inline trio, and g6's own
# same-change law moves this constant to 0 in that commit — a legitimate
# baseline move, never a silent edit. The eight AD-542 copies keep their
# blob until their rollout legs move them the same way.
GPU_SENT_BASELINE=0

DIFF_BASE="${GPU_RUNNER_DIFF_BASE:-$(git rev-parse --verify main 2>/dev/null || git rev-parse --verify origin/main 2>/dev/null || true)}"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

skip() {
  printf 'skip: %s\n' "$1" >&2
}

# --- helm discovery (infra-forgejo.sh convention) --------------------------
find_helm() {
  local cand
  if [ -n "${HELM_BIN:-}" ] && [ -x "${HELM_BIN}" ]; then
    printf '%s' "$HELM_BIN"
    return 0
  fi
  if command -v helm >/dev/null 2>&1; then
    command -v helm
    return 0
  fi
  if [ -x /home/coder/.local/bin/helm ]; then
    printf '%s' "/home/coder/.local/bin/helm"
    return 0
  fi
  cand=$(find /tmp/opencode -maxdepth 4 -type f -name helm -perm -u+x 2>/dev/null | head -n 1 || true)
  if [ -n "$cand" ]; then
    printf '%s' "$cand"
    return 0
  fi
  return 1
}

download_helm() {
  local version=3.21.4 arch dir tar expected
  command -v curl >/dev/null 2>&1 || return 1
  command -v tar >/dev/null 2>&1 || return 1
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) return 1 ;;
  esac
  dir=/tmp/opencode/gpu-forgejo-runner-helm-download
  mkdir -p "$dir"
  tar="$dir/helm-v${version}-linux-${arch}.tar.gz"
  curl -fsSL --max-time 120 -o "$tar" \
    "https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz" >/dev/null 2>&1 || return 1
  curl -fsSL --max-time 30 -o "${tar}.sha256sum" "https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz.sha256sum" >/dev/null 2>&1 || return 1
  (cd "$dir" && sha256sum -c "$(basename "$tar").sha256sum" >/dev/null 2>&1) || return 1
  tar -xzf "$tar" -C "$dir" || return 1
  expected=$(find "$dir" -type f -name helm -perm -u+x | head -n 1 || true)
  [ -n "$expected" ] || return 1
  printf '%s' "$expected"
}

helm_bin=$(find_helm || true)
[ -n "$helm_bin" ] || helm_bin=$(download_helm || true)

WORK=$(mktemp -d /tmp/opencode/gpu-forgejo-runner.XXXXXX)

build_copy() {
  local chart="$1" flagfile="$2"
  local copy="$WORK/$(printf '%s' "$chart" | tr '/' '_')"
  cp -R "$chart"/. "$copy"/
  local log="$copy/dependency-build.log"
  if ! (cd "$copy" && "$helm_bin" dependency build .) >"$log" 2>&1; then
    if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$log"; then
      : >"$flagfile"
      printf 'skip: g1: helm dependency build could not reach the registry for %s here; the render legs were not run (log kept at %s)\n' "$chart" "$log" >&2
      return 0
    fi
    tail -n 30 "$log" >&2
    printf 'FAIL: g1: helm dependency build failed for %s (log kept at %s)\n' "$chart" "$log" >&2
    exit 1
  fi
  printf '%s' "$copy"
}

# The Application receives the CONTENTS of the top-level <appName>: key, so
# the slice is dumped at the top level (charts/base/templates/appset-charts.yaml).
extract_slice() {
  local src="$1" key="$2" out="$3" leg="$4"
  if ! python3 - "$src" "$key" "$out" "$leg" <<'PY'
import sys, yaml

src, key, out, leg = sys.argv[1:5]
with open(src) as f:
    d = yaml.safe_load(f) or {}
block = d.get(key)
if not isinstance(block, dict):
    print(f'FAIL: {leg}: {src} has no top-level {key}: block to extract — C05 adds it (the appset merges only this key into the release)', file=sys.stderr)
    sys.exit(1)
with open(out, 'w') as f:
    yaml.safe_dump(block, f)
PY
  then
    exit 1
  fi
}

skip_helm=0
runner_copy="" gpuumb_copy="" gpu_render=""

# --- g1: harness ------------------------------------------------------------
if [ -z "$helm_bin" ]; then
  skip "g1: no helm binary on PATH or in /tmp/opencode, and none could be downloaded; the render legs (g2, g6) were not run"
  skip_helm=1
else
  [ -d "$RUNNER" ] || fail "g1: $RUNNER does not exist — nothing to dependency-build"
  runner_copy=$(build_copy "$RUNNER" "$WORK/runner-skip")
  if [ -f "$WORK/runner-skip" ]; then skip_helm=1; fi
  gpuumb_copy=$(build_copy "$GPU" "$WORK/gpu-skip")
  if [ -f "$WORK/gpu-skip" ]; then skip_helm=1; fi

  if [ "$skip_helm" -eq 1 ]; then
    skip "g2, g6: not run (dependency builds not reachable from here)"
  else
    ok "g1: helm dependency build succeeds for $RUNNER and $GPU on copies ($("$helm_bin" version --short 2>/dev/null || echo helm))"

    # --- g2: deployed-shape render of the gpu release (C05 AC1; round-5 C16) --
    # cv slice (vault slots) + the SERVICES top-level block (the ONLY values
    # the appset merges — and since the owner ruling 2026-11-26 (D57), where
    # the replicas slice lives; AD-402 re-cut it 10 -> 6 on 2026-12-20/21).
    # Anchor-tolerant load: the gpu services file carries REDEF-style anchors.
    extract_slice "$GPU_CV" "$APP" "$WORK/runner-gpu-slice.yaml" g2
    gpu_services_slice="$WORK/gpu-services-slice.yaml"
    if ! python3 - "$GPU_VALUES" "$APP" "$gpu_services_slice" <<'PY'
import re, sys, yaml

src, key, out = sys.argv[1:4]
lines = []
for line in open(src):
    line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
    line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
    lines.append(line)
d = yaml.safe_load(''.join(lines)) or {}
block = d.get(key)
if not isinstance(block, dict):
    print(f'FAIL: g2: {src} has no top-level {key}: slice — the appset merges only this key (g3 owns the same block)', file=sys.stderr)
    sys.exit(1)
with open(out, 'w') as f:
    yaml.safe_dump(block, f)
PY
    then
      fail "g2: could not extract the gpu services slice from $GPU_VALUES"
    fi
    gpu_render="$WORK/gpu-render.yaml"
    gpu_err="$WORK/gpu-render.err"
    if ! "$helm_bin" template "$APP" "$runner_copy" \
      -f "$WORK/runner-gpu-slice.yaml" -f "$gpu_services_slice" \
      --set "runner.url=$GPU_URL" \
      >"$gpu_render" 2>"$gpu_err"; then
      tail -n 30 "$gpu_err" >&2
      fail "g2: helm template of $RUNNER as release $APP failed (log kept at $gpu_err)"
    fi
    [ -s "$gpu_render" ] || fail "g2: the gpu runner render produced nothing"
    if python3 - "$gpu_render" "$GPU_CV" "$APP" "$WORK/g2-count" <<'PY'
import re, sys, yaml

render, cv_file, release, count_file = sys.argv[1:5]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

# The baked-runner label set — the CHART DEFAULT (cf-55 fix round, D39/D40;
# infra-instance re-pin cf-6-debug-forge-runner-docker-1, 2026-11-22). This
# leg overlays only the gpu custom-values slice + a simulated --set url, so
# it pins what the GPU release deploys: the chart default's five
# act-24.04-content-family refs on git.spencerslab.com/curatedforest/forgejo-runner
# (the fifth, ubuntu-26.04, a routing label per owner directive AD-226 C02)
# plus plain act-22.04. The releases are no longer one-label-set: the DEV
# release overrides runner.labels in its own services slice to pull from its
# OWN instance registry (git.scifi.farm) — that pin site is held by
# dev-forgejo-runner.sh t17, and g7's dev leg sanctions it positionally. A
# gpu release on an installer-less label map is the first-fire failure D33
# fixed, so this literal must equal the chart default's. DESIGNED RED until
# the run-1 DEV move lands charts/forgejo-runner/values.yaml.
ACT_LABELS = {
    'ubuntu-latest:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5',
    'ubuntu-24.04:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5',
    # ubuntu-26.04 is a routing label only (owner directive AD-226 C02,
    # 2026-12-15) — act-24.04 content until the rebuild ticket lands.
    'ubuntu-26.04:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5',
    'ubuntu-22.04:docker://ghcr.io/catthehacker/ubuntu:act-22.04',
    'docker:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5',
    'node22:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5',
}

try:
    docs = [d for d in yaml.safe_load_all(open(render)) if d]

    deps = [(d.get('metadata') or {}).get('name') for d in docs if d.get('kind') == 'Deployment']
    if deps:
        bad(f'g2: the render contains Deployment(s) {deps} — the runner is a StatefulSet (one pod per registration)')
    for kind in ('ServiceAccount', 'StatefulSet', 'Service', 'ExternalSecret'):
        got = [(d.get('metadata') or {}).get('name') for d in docs if d.get('kind') == kind]
        if len(got) != 1 or got[0] != release:
            bad(f'g2: {kind} names are {got}, expected exactly one named {release!r} (app-template 5.0.1 names single-resource kinds after the release)')
    ok(f'g2: exactly one SA/STS/Service/ExternalSecret, all named {release!r}; no Deployment')

    sts = next(d for d in docs if d.get('kind') == 'StatefulSet')
    spec = sts.get('spec') or {}
    if spec.get('replicas') != 6:
        bad(f'g2: replicas is {spec.get("replicas")!r}, expected 6 — owner ruling 2026-12-20/21 (AD-402, amends D57 2026-11-26 cf-55 round-5 directive 5): both runner slices at replicas 6 (6 pods poll ONE registration, capacity stays 1 per pod) — the services slice carries the override, the chart default stays single')
    vcts = {(v.get('metadata') or {}).get('name'): (v.get('spec') or {}) for v in (spec.get('volumeClaimTemplates') or [])}
    if set(vcts) != {'data', 'docker-data'}:
        bad(f'g2: volumeClaimTemplates named {sorted(vcts)}, expected exactly [data, docker-data]')
    for name, size in (('data', '2Gi'), ('docker-data', '30Gi')):
        vspec = vcts[name]
        if (vspec.get('resources') or {}).get('requests', {}).get('storage') != size:
            bad(f'g2: VCT {name} requests {(vspec.get("resources") or {}).get("requests", {}).get("storage")!r}, expected {size}')
        if vspec.get('accessModes') != ['ReadWriteOnce']:
            bad(f'g2: VCT {name} accessModes are {vspec.get("accessModes")!r}, expected [ReadWriteOnce]')
        # gpu's default StorageClass is local-path (EXPLORE R1), so the chart
        # default needs no per-cluster override.
        if vspec.get('storageClassName') != 'local-path':
            bad(f'g2: VCT {name} storageClassName is {vspec.get("storageClassName")!r}, expected local-path')
    ok('g2: replicas 6 via the services slice (AD-402 owner ruling 2026-12-20/21 amends D57), VCTs data 2Gi + docker-data 30Gi, both RWO local-path (gpu default StorageClass) — the per-pod shape did not scale, the pod count did; AD-486 C03 grew the dind store 10Gi->30Gi for the warm BuildKit cache')

    # AD-485 C03: the dind sidecar's CPU limit 2 -> 4 as insurance
    # (batched-round Q3, 2026-12-24); request and memory stay put. The
    # gpu release rides the chart default, so this pins the shared chart
    # value on the deployed gpu render.
    pod = ((spec.get('template') or {}).get('spec')) or {}
    dind = next((c for c in pod.get('initContainers') or [] if (c or {}).get('name') == 'dind'), None)
    if dind is None:
        bad('g2: the gpu render has no dind initContainer')
    dres = dind.get('resources') or {}
    if (dres.get('requests') or {}).get('cpu') != '100m' or (dres.get('requests') or {}).get('memory') != '256Mi':
        bad(f'g2: dind requests are {dres.get("requests")!r}, expected cpu 100m + memory 256Mi (AD-485 C03 leaves the request alone)')
    # cpu renders as a YAML int (2/4), memory as a string — compare via str().
    if str((dres.get('limits') or {}).get('cpu')) != '4' or (dres.get('limits') or {}).get('memory') != '4Gi':
        bad(f'g2: dind limits are {dres.get("limits")!r}, expected cpu 4 + memory 4Gi (AD-485 C03 insurance raise; memory stays 4Gi)')
    ok('g2: dind resources requests 100m/256Mi + limits 4/4Gi (AD-485 C03 insurance raise, request and memory unchanged)')

    es = next(d for d in docs if d.get('kind') == 'ExternalSecret')
    data = (((es.get('spec') or {}).get('target') or {}).get('template') or {}).get('data') or {}
    cfg = yaml.safe_load(data.get('config.yaml') or '')
    conns = (((cfg or {}).get('server') or {}).get('connections') or {})
    if set(conns) != {'default'}:
        bad(f'g2: config connections are {sorted(conns)}, expected exactly [default]')
    conn = conns['default']
    if set(conn.get('labels') or []) != ACT_LABELS:
        bad(f'g2: default.labels are {sorted(conn.get("labels") or [])}, expected the chart-default baked 6-label set {sorted(ACT_LABELS)} — the gpu release rides the chart default, whose act-24.04-family refs are git.spencerslab.com/curatedforest/forgejo-runner calendar pins (cf-55 D39/D40 lineage; infra-instance re-pin cf-6-debug-forge-runner-docker-1, 2026-11-22); a gpu release on an installer-less map is the first-fire failure D33 fixed')
    ok('g2: config.yaml labels map equals the baked act set (helm+cr behind the 24.04-family labels, plain act-22.04 kept)')

    with open(cv_file) as f:
        cv = yaml.safe_load(f) or {}
    uuid = ((cv.get(release) or {}).get('bitwardenIds') or {}).get('runner-token')
    keys = set()
    def walk(node):
        if isinstance(node, dict):
            if 'remoteRef' in node:
                keys.add((node['remoteRef'] or {}).get('key'))
            for v in node.values():
                walk(v)
        elif isinstance(node, list):
            for v in node:
                walk(v)
    walk(es)
    if keys != {uuid}:
        bad(f'g2: ExternalSecret remoteRef keys are {sorted(str(k) for k in keys)}, expected the UUID from {cv_file} ({uuid!r})')
    if not uuid or 'OVERRIDE_' in str(uuid):
        bad(f'g2: {cv_file} {release}.bitwardenIds.runner-token is {uuid!r} — an empty or sentinel id crashloops the daemon ("uuid is empty"), so C05 needs the real UA6 UUID (plan D11 class)')
    ok(f'g2: the ExternalSecret resolves the real runner-token UUID from {cv_file}')

    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as e:
    bad(f'g2: the gpu runner render could not be evaluated ({type(e).__name__}: {e})')
PY
    then
      checks=$((checks + $(cat "$WORK/g2-count")))
    else
      exit 1
    fi
  fi
fi

# --- g3: the SERVICES file carries the URL slice (C05 AC2) ------------------
# The URL flows ONLY through the top-level slice (appset-charts.yaml merges
# (index .Values $appName)), so a URL buried in the charts: entry, or the chart
# default left standing, is a runner that registers nowhere.
if python3 - "$GPU_VALUES" "${gpu_render:-/dev/null}" $GPU_URL "$BANNED" "$WORK/g3-count" <<'PY'
import json, re, sys, yaml

gpu_values, render_file, url, banned, count_file = sys.argv[1:6]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

def load(path):
    # REDEFINED anchors are legal YAML (helm/Go accept them; PyYAML raises
    # ComposerError) — services values files use them, so only the value-
    # position markers are rewritten.
    lines = []
    with open(path) as f:
        for line in f:
            line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
            line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
            lines.append(line)
    return yaml.safe_load(''.join(lines)) or {}

banned = banned.split()

try:
    sv = load(gpu_values)
    slice_ = sv.get('forgejo-runner-gpu')
    if not isinstance(slice_, dict):
        bad(f'g3: {gpu_values} has no top-level forgejo-runner-gpu: slice — the appset merges only this key into the release, so the runner URL has to sit here (dev precedent: services/dev/prod/values.yaml)')
    got = ((slice_.get('runner') or {}).get('url'))
    if got != url:
        bad(f'g3: the top-level forgejo-runner-gpu slice has runner.url {got!r}, expected exactly {url!r} (Q13 answer: the INFRA instance, canonical host, no trailing slash)')
    ok(f'g3: {gpu_values} carries the top-level slice with runner.url exactly {url}')

    # Inheritance guard (cf-6-debug-forge-runner-docker-1, R1′): the gpu
    # release RIDES the chart default — the only sanctioned labels override
    # is the dev slice's own-registry one (services/dev, pinned by
    # dev-forgejo-runner.sh t17). A labels key here would fork a third pin
    # site that no render leg asserts, silently forking the job image map.
    if (slice_.get('runner') or {}).get('labels') is not None:
        bad(f'g3: the top-level forgejo-runner-gpu slice gained a runner.labels key ({json.dumps(slice_["runner"]["labels"])[:200]}) — gpu deploys the chart default by ruling; a labels override here forks a third pin site the suite never renders (the dev fork lives ONLY in services/dev, t17/g7)')
    ok('g3: the gpu slice carries no runner.labels key (gpu inherits the chart default — the single sanctioned fork site is the dev slice)')

    texts = {'gpu services slice': yaml.safe_dump(slice_)}
    raw = open(gpu_values).read()
    entry = [l for l in raw.splitlines() if 'forgejo-runner' in l]
    texts['gpu services file (runner lines)'] = '\n'.join(entry)
    try:
        texts['gpu runner render'] = open(render_file).read()
    except OSError:
        pass
    for label, text in texts.items():
        hits = [b for b in banned if b in text]
        if hits:
            bad(f'g3: {hits} appears in {label} — on gpu an in-cluster URL is dead (no forgejo service there) and the forgejo.spencerslab.com alias resolves to the public edge, where TLS fails a certificate name mismatch (EXPLORE R3)')
    ok('g3: no in-cluster URL and no banned forgejo.spencerslab.com alias in the gpu slice, the runner lines, or the render')

    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as e:
    bad(f'g3: the URL checks could not be evaluated ({type(e).__name__}: {e})')
PY
then
  checks=$((checks + $(cat "$WORK/g3-count")))
else
  exit 1
fi

# --- g4: charts: alias entry + trio-exemption comment (C05 AC3) -------------
if python3 - "$GPU_VALUES" "$WORK/g4-count" <<'PY'
import re, sys, yaml

gpu_values, count_file = sys.argv[1:3]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

def load(path):
    lines = []
    with open(path) as f:
        for line in f:
            line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
            line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
            lines.append(line)
    return yaml.safe_load(''.join(lines)) or {}

KEY = 'forgejo-runner-gpu'

try:
    sv = load(gpu_values)
    entry = (sv.get('charts') or {}).get(KEY)
    if not isinstance(entry, dict):
        bad(f'g4: {gpu_values} has no charts.{KEY} entry — the appset renders one Application per charts: entry, so without it nothing deploys')
    if entry.get('chart') != 'forgejo-runner':
        bad(f'g4: charts.{KEY}.chart is {entry.get("chart")!r}, expected forgejo-runner (aliased entry: one chart, one release per instance)')
    if entry.get('namespace') != 'default':
        bad(f'g4: charts.{KEY}.namespace is {entry.get("namespace")!r}, expected default')
    if str(entry.get('ServerSideApply')) != 'false':
        bad(f'g4: charts.{KEY}.ServerSideApply is {entry.get("ServerSideApply")!r}, expected "false"')
    ok(f'g4: charts.{KEY} exists (chart: forgejo-runner, namespace default, ServerSideApply "false")')

    # The trio is chart entry + ApplicationSet values entry + proxy entry. A
    # runner has no proxy leg, so the reason has to sit next to the entry or
    # the next reader files the missing ingress as an oversight (the same
    # documented posture dev carries for forgejo-runner-dev).
    with open(gpu_values) as f:
        lines = f.read().splitlines()
    charts_idx = next((i for i, l in enumerate(lines) if re.match(r'^charts:\s*$', l)), None)
    if charts_idx is None:
        bad(f'g4: {gpu_values} has no charts: block')
    block_end = len(lines)
    for i in range(charts_idx + 1, len(lines)):
        l = lines[i]
        if l.strip() and not l.lstrip().startswith('#') and not l.startswith((' ', '\t')):
            block_end = i
            break
    m = [i for i in range(charts_idx + 1, block_end)
         if re.match(r'^[ \t]+%s:\s*$' % re.escape(KEY), lines[i])]
    if not m:
        bad(f'g4: {gpu_values} has no {KEY}: entry inside the charts: block')
    lo = m[0]
    j = lo - 1
    while j > charts_idx and (lines[j].lstrip().startswith('#') or not lines[j].strip()):
        j -= 1
    hi_indent = len(lines[lo]) - len(lines[lo].lstrip())
    i = lo + 1
    while i < len(lines):
        l = lines[i]
        if l.strip() and not l.lstrip().startswith('#') and (len(l) - len(l.lstrip())) <= hi_indent:
            break
        i += 1
    comments = [l for l in lines[j + 1:i] if l.strip().startswith('#')]
    blob = ' '.join(c.strip().lstrip('#').strip() for c in comments)
    if not comments:
        bad(f'g4: the charts.{KEY} entry has no comment at all — the deliberately missing proxy leg has to be explained where the entry sits')
    if not re.search(r'ingress|proxy', blob, re.IGNORECASE):
        bad('g4: the charts.forgejo-runner-gpu comment does not mention the ingress/proxy leg it omits')
    if not re.search(r'by design|not an oversight|N/A', blob, re.IGNORECASE):
        bad('g4: the comment does not state the missing proxy leg is N/A by design, not an oversight (the trio-grep readers look for the reason, not the leg)')
    if not re.search(r'client[- ]only|dial(?:s|ing)?[- ]out|outbound', blob, re.IGNORECASE):
        bad('g4: the comment does not give the reason — the runner is a client-only/dial-out service, nothing client-facing points at it')
    if 'forgejo-runner' not in blob:
        bad('g4: the comment does not name the runner app it documents')
    ok('g4: the entry carries the trio-exemption comment (client-only/dial-out, N/A proxy leg by design)')

    subs = (sv.get('ingress') or {}).get('subdomains') or {}
    runner_subs = [k for k in subs
                   if 'runner' in k or 'runner' in str((subs[k] or {}).get('service') or '')]
    if runner_subs:
        bad(f'g4: gpu ingress.subdomains gained runner entry/entries {runner_subs} — a runner takes no ingress; the exemption comment is the documented posture (C05 Tasks)')
    ok('g4: gpu ingress.subdomains carries no runner entry')

    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as e:
    bad(f'g4: the trio checks could not be evaluated ({type(e).__name__}: {e})')
PY
then
  checks=$((checks + $(cat "$WORK/g4-count")))
else
  exit 1
fi

# --- g5: the vault slot names the NEW item (C05 AC4) ------------------------
# gpu gets its OWN Bitwarden item, named `forgejo-runner` — the name the user
# created it under, superseding the `gpu-forgejo-runner` the Q15 round guessed;
# the reserved `dev-forgejo-prod-runner` item stays free for the pending infra
# runner relocation, so it must not be pasted onto gpu.
if python3 - "$GPU_CV" "$WORK/g5-count" <<'PY'
import json, re, sys, yaml

gpu_cv, count_file = sys.argv[1:3]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

UUID_RE = re.compile(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$')
KEY = 'forgejo-runner-gpu'

try:
    with open(gpu_cv) as f:
        raw = f.read()
    d = yaml.safe_load(raw) or {}
    slice_ = d.get(KEY)
    if not isinstance(slice_, dict):
        bad(f'g5: {gpu_cv} has no top-level {KEY}: slice — the runner token UUID is only consumed through it')
    bw = slice_.get('bitwardenIds') or {}
    if 'runner-token' not in bw:
        bad(f'g5: {gpu_cv} {KEY}.bitwardenIds has no runner-token slot (the chart ships the sentinel; an unmatched slot renders an empty remoteRef)')
    val = bw['runner-token']
    if not UUID_RE.match(str(val)):
        bad(f'g5: {gpu_cv} {KEY}.bitwardenIds.runner-token is {val!r} — expected the real UA6 UUID. An empty or placeholder id crashloops the daemon ("connection default is invalid: uuid is empty"), so no placeholder is allowed here (plan D11 class)')
    if 'OVERRIDE_' in json.dumps(slice_):
        bad(f'g5: an OVERRIDE_* sentinel survives in the {KEY} slice of {gpu_cv}')
    ok(f'g5: {gpu_cv} {KEY}.bitwardenIds.runner-token is UUID-shaped with no sentinel in the slice')

    lines = raw.splitlines()
    # Scoped to this app's slice: other apps may carry their own runner-token
    # key, and the item name must be documented at THIS slot.
    slice_idx = next((i for i, l in enumerate(lines)
                      if re.match(r'^%s:\s*$' % re.escape(KEY), l)), None)
    if slice_idx is None:
        bad(f'g5: no top-level {KEY}: block found in {gpu_cv}')
    slice_end = next((i for i in range(slice_idx + 1, len(lines))
                      if re.match(r'^[^ \t]', lines[i]) and not lines[i].startswith('#')), len(lines))
    key_idx = next((i for i in range(slice_idx + 1, slice_end)
                    if re.match(r'^[ \t]+runner-token:', lines[i])), None)
    if key_idx is None:
        bad(f'g5: no runner-token key inside the {KEY} block of {gpu_cv} (the slot is contract-pinned by g2/g5 — it must not move or rename)')
    block = []
    i = key_idx - 1
    while i >= slice_idx:
        s = lines[i].strip()
        if s.startswith('#'):
            block.insert(0, s.lstrip('#').strip())
        elif s:
            break
        i -= 1
    blob = ' '.join(block)
    # Standalone-token match: the values key forgejo-runner-gpu (this file's own
    # app name, i.e. forgejo-runner followed by a hyphen) documents nothing about
    # the vault, and neither does the superseded gpu-forgejo-runner name (a word
    # char precedes it). Backticks, spaces, quotes, parens and line ends are all
    # valid boundaries.
    if not re.search(r'(?<![\w-])forgejo-runner(?![\w-])', blob):
        bad(f'g5: the comment above {gpu_cv} runner-token does not name the Bitwarden item forgejo-runner (the item name the user created it under, superseding the Q15 best guess — one item per concern, documented at the slot as the dev precedent does; the values key forgejo-runner-gpu and the superseded gpu-forgejo-runner do not name it)')
    ok('g5: the slot comment names the forgejo-runner item')

    reserved = raw.count('dev-forgejo-prod-runner')
    if reserved:
        bad(f'g5: the reserved dev-forgejo-prod-runner item appears {reserved}x in {gpu_cv} — it stays free for the infra runner relocation (DECISIONS 2026-10-25, Q15 answer)')
    ok('g5: the reserved dev-forgejo-prod-runner item appears nowhere under custom-values/gpu')

    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as e:
    bad(f'g5: the custom-values checks could not be evaluated ({type(e).__name__}: {e})')
PY
then
  checks=$((checks + $(cat "$WORK/g5-count")))
else
  exit 1
fi

# --- g6: gpu umbrella sentinel sweep (C05 AC5) ------------------------------
if [ "$skip_helm" -eq 1 ]; then
  skip "g6: sentinel sweep not run (dependency builds unavailable)"
else
  gpu_umb="$WORK/gpu-umbrella.yaml"
  gpu_umb_err="$WORK/gpu-umbrella.err"
  if ! "$helm_bin" template gpu "$gpuumb_copy" -f "$GPU_CV" \
    --set domain=spencerslab.com --set clusterName=gpu >"$gpu_umb" 2>"$gpu_umb_err"; then
    tail -n 30 "$gpu_umb_err" >&2
    fail "g6: helm template of $GPU failed (log kept at $gpu_umb_err)"
  fi
  if python3 - "$gpu_umb" "$GPU_SENT_BASELINE" "$WORK/g6-count" <<'PY'
import sys

render, baseline, count_file = sys.argv[1:4]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

try:
    got = sum(1 for line in open(render) if 'OVERRIDE_' in line)
    if got != int(baseline):
        bad(f'g6: the gpu umbrella render has {got} OVERRIDE_ lines, expected the pinned baseline {baseline} (gpu joined the canonical trio at AD-530 C07/H13: the whole-values blob is gone, so nothing may leak a sentinel — a re-inline or a new sentinel both redden here; any future baseline move rides the g6 same-change law)')
    ok(f'g6: gpu umbrella sentinel sweep unchanged at the pinned baseline ({got} line)')

    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as e:
    bad(f'g6: the sentinel sweep could not be evaluated ({type(e).__name__}: {e})')
PY
  then
    checks=$((checks + $(cat "$WORK/g6-count")))
  else
    exit 1
  fi
fi

# --- g6b: forgejo-runner-gpu child-slice sentinel sweep (AD-530 C01 re-home) --
# The deploy-time JSON every child reads is the base chart's appset-charts
# render of the valueFiles (dev-forgejo-runner t10's ground-truth method) —
# the AD-530 C01 parity legs proved the inline umbrella blob never added to
# it, so this leg holds in BOTH groups (gpu now ships canonical like dev
# since C07/H13; the eight AD-542 copies still carry their blob and pass
# the same assertion). The release must reach the Application with a
# resolved, sentinel-free slice.
if [ "$skip_helm" -eq 1 ]; then
  skip "g6b: child-slice sweep not run (dependency builds unavailable)"
else
  baseumb_copy="$WORK/base-copy"
  cp -R charts/base/. "$baseumb_copy"/
  base_dep_log="$baseumb_copy/dependency-build.log"
  if ! (cd "$baseumb_copy" && "$helm_bin" dependency build . >"$base_dep_log" 2>&1); then
    if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$base_dep_log"; then
      skip "g6b: helm dependency build could not reach the registry for charts/base here — the child-slice leg was not run (log kept at $base_dep_log)"
    else
      tail -n 30 "$base_dep_log" >&2
      fail "g6b: helm dependency build failed for charts/base (log kept at $base_dep_log)"
    fi
  else
    gpu_children="$WORK/gpu-children.yaml"
    gpu_children_err="$WORK/gpu-children.err"
    if ! "$helm_bin" template gpu "$baseumb_copy" -f "$GPU_VALUES" -f "$GPU_CV" \
        --set domain=spencerslab.com --set clusterName=gpu --set serviceName=gpu \
        --show-only templates/appset-charts.yaml >"$gpu_children" 2>"$gpu_children_err"; then
      tail -n 30 "$gpu_children_err" >&2
      fail "g6b: helm template of charts/base (-f $GPU_VALUES -f $GPU_CV) failed (log kept at $gpu_children_err)"
    elif python3 - "$gpu_children" "$APP" "$WORK/g6b-count" <<'PY'
import json, sys, yaml

render, app, count_file = sys.argv[1:4]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
el = None
for d in docs:
    if d.get('kind') != 'ApplicationSet':
        continue
    for e in d['spec']['generators'][0]['matrix']['generators'][1]['list']['elements']:
        if e.get('appName') == app:
            el = e
if el is None:
    print(f'FAIL: g6b: no {app} element in the gpu-charts-appset render — the release would never be created (the charts: entry vanished from the valueFiles chain)', file=sys.stderr)
    sys.exit(1)
blob = json.dumps(el.get('values') or {})
if 'OVERRIDE_' in blob:
    print(f'FAIL: g6b: the {app} child slice JSON carries an OVERRIDE_* sentinel: {blob[:300]} (the chart sentinel must be matched 1:1 by the real UUID in custom-values/gpu)', file=sys.stderr)
    sys.exit(1)
open(count_file, 'w').write('1')
print(f'ok: g6b — the {app} child-slice JSON is sentinel-free on the valueFiles transport')
PY
    then
      checks=$((checks + $(cat "$WORK/g6b-count")))
    else
      exit 1
    fi
  fi
fi

# --- g7: blast radius (C05 AC6; re-armed for the cf-55 fix round (D41), the -
#     cf-6 landing (OQ-C), and cf-6-debug-forge-runner-docker-1 (R2′)) --------
# The gpu instance must not disturb the dev runner trio (dev-wiring.sh cites
# its exemption comment), must not stand up a Forgejo or a SeaweedFS on gpu,
# and must not fork the shared runner chart. The C04-era cap (values.yaml
# byte-untouched, at most 2 docker:// lines) fenced cf-104's single-line swap
# and would fence out the cf-55 re-point — D41 replaces it with BOUNDED
# SEMANTIC teeth: at most 8 changed docker:// lines (4 labels in + 4 out),
# every ADDED line an instance-registry calendar ref — since the run-1
# re-point the chart default's added shape is
# git.spencerslab.com/curatedforest/forgejo-runner:<yy.mm.N> ONLY (the law
# gate: a return to ghcr.io/ownyourio, catthehacker, or rolling refs stays
# RED until a fresh re-arm; the dev release's own-registry refs are the
# services/dev class, never the chart), while REMOVED lines may be any
# superseded pin generation (act-24.04, the ghcr ownyourio calendar, or a
# previous infra calendar — so the next manual bump walks green without a
# third re-arm; the ADD side alone decides the law), the ubuntu-22.04 line
# byte-stable (D40), and outside the labels list + comments nothing moves in
# the chart (the dind/runner pins and the app-template subtree are renovate-
# and chart-owned). The cf-6 re-arm (OQ-C) sanctions two classes — the chart
# leg additionally allows ONE added value-exact docker_host socket-share
# line in the config template, and the dev leg tolerates dated comment-only
# forgejo-runner hunks in services/dev (the cf-104 relocation-truth
# correction). The run-1 re-arm (R2′) adds the THIRD class: the dev labels-
# override hunk under the top-level forgejo-runner-dev: slice (own-registry
# job-image pull, owner ruling 2026-11-22), bounded positionally (inside
# that slice and nowhere else), by shape (every added forgejo-runner ref a
# git.scifi.farm/curatedforest calendar pin), by size (the five-entry list
# plus its labels: key), and by a dated comment — the scaffold lines that
# carry no forgejo-runner substring (the key, the act-22.04 re-declaration)
# are bounded by that cap plus dev-forgejo-runner.sh t17's exact five-set,
# not by silence. The run-3 re-arm (D33 egress family (c), owner ruling
# 2026-11-23) adds the FOURTH class: the value-exact dind MTU pair (the two
# block-list lines args: and - --mtu=1450) added under
# charts/forgejo-runner/values.yaml alone — permission not requirement
# (absence against a base without it stays green), add-side only (a revert
# belongs to the dev-forgejo-runner.sh t2 args render pin, the docker_host
# precedent), and anything short of the exact pair — half, wrong value, flow
# style, a third copy, another file — stays red. ROUND 5 C16 (owner ruling
# 2026-11-26, D57) adds the FIFTH class: the replicas scale hunk under a
# runner release's top-level slice (forgejo-runner-dev: on services/dev,
# forgejo-runner-gpu: on services/gpu) — re-armed by AD-402 (owner ruling
# 2026-12-20/21 amends D57) from the byte-exact four-line ADD block to the
# exactly-once SWAP PAIR `        replicas: 10` -> `        replicas: 6`
# (the ninth/tenth-class shape for a sanctioned value move): the three
# block lines stay byte-context, and a revert, a half swap, a duplicate, or
# a foreign position stays red — a fresh ruling re-arms, never a silent
# hunk (the render pins t2/g2 and the slice pins t18/g8 carry the content
# law). SEVENTH class (disk-hygiene mitigation bundle, owner ruling
# 2026-12-05, INVERTED by AD-486 C03 2026-12-23, D4): the initContainers.docuum
# image-store sidecar is REMOVED whole from charts/forgejo-runner/values.yaml
# alone — its 20 GiB threshold could never fire on the old 10 GiB store, and
# the 30 GiB store + builder.gc cap replaces its hygiene role. The sanction is
# a whole-block removal derived from the BASE file (the stale add-side tag pin
# died with the set, never re-armed — Q4); a partial removal or any docuum-line
# addition reddens. AD-486 C03 also sanctions three exactly-once value swap
# pairs in the chart values (the ninth/tenth-class shape): builder.gc ->20GB
# (D3), docker-data size ->30Gi and dind CPU limit ->4 (D8 — the cpu: 2 text
# is shared with the runner container, so the dev t2 render pin holds
# placement). The removed halves track the merge base in force: after the
# AD-485 merge they are AD-485's intermediate 15GB/20Gi (the AD-486 pair
# supersedes it); pre-AD-485 they were 10GB/10Gi.
# EIGHTH class (same bundle, §3.2): the exact two-line
# statefulset.persistentVolumeClaimRetentionPolicy (whenScaled: Delete)
# block in the chart values, so a replicas slice shrink stops leaking
# data+docker-data pairs. NINTH class (run524 stuck-tail dossier
# drain-hygiene slice, owner 2026-12-05): the config-template drain swap
# (shutdown_timeout 5m -> 240s — the drain stays strictly under the 300s
# pod grace so the post-drain terminal UpdateTask beats the kubelet
# SIGKILL) as an exactly-once -/+ pair in templates/secret-runner.yaml,
# plus the exact two-line maxUnavailable: 1 podDisruptionBudget block in
# the chart values (voluntary-eviction floor, dossier thread 4 Leg B).
# TENTH class (runner job-cap raise, owner 2026-12-09, re-armed AD-486 C01
# 2026-12-23): the config-template timeout swap (45m -> 60m — act_runner ends
# jobs at runner.timeout whatever the workflow's timeout-minutes asks, so the
# cap sits level with the 60m build-release file ceiling; the 2026-12-08
# ladder raised 30m->45m after runs 609/622 died at exactly 1800 s, and AD-486
# raises 45m->60m for the cold release cell that needs the full hour) as
# an exactly-once -/+ pair in templates/secret-runner.yaml, the ninth-class
# drain-swap shape.
# A partial hunk, a second occurrence, foreign indent, or
# the shape under any other top-level block stays red. The original hazards (a
# shared-chart fork, a cross-instance or rolling ref, gpu-attributed wiring
# landing in dev files, any custom-values/dev move) stay red; anything wider
# than the sanctioned classes stays red too.
if [ -z "$DIFF_BASE" ]; then
  skip "g7: no main/origin/main ref to diff against; the blast-radius leg was not run (set GPU_RUNNER_DIFF_BASE)"
else
  if python3 - "$DIFF_BASE" "$GPU_VALUES" "$WORK/g7-count" <<'PY'
import os, re, subprocess, sys

base, gpu_values, count_file = sys.argv[1:4]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

def git(*args):
    return subprocess.run(('git',) + args, capture_output=True, text=True).stdout

try:
    cv = re.findall(r'^[+-].*forgejo-runner', git('diff', base, '--', 'custom-values/dev'), re.M)
    if cv:
        bad(f'g7: the dev runner surface changed: {cv[:4]} — dev keeps its own runner and its trio-exemption comment (dev-wiring.sh cites it); C05 is gpu-only')
    dev_diff_text = git('diff', base, '--', 'services/dev')
    dev_lines = [l for l in dev_diff_text.splitlines()
                 if l[:1] in '+-' and not l.startswith(('+++', '---'))
                 and 'forgejo-runner' in l]
    # cf-6 re-arm (OQ-C) keeps the dated-comment tolerance; the run-1
    # re-arm (R2′) sanctions exactly ONE content class on services/dev:
    # the labels-override hunk under the top-level forgejo-runner-dev:
    # slice (own-registry job-image pull, owner ruling 2026-11-22).
    # Position decides legitimacy — a forgejo-runner content line anywhere
    # else (a labels key under charts:, a renamed slice, dev wiring
    # landing in another file) stays red; inside the slice only calendar
    # refs to the DEV instance, the labels: key, and the byte-exact
    # act-22.04 re-declaration may change, the whole hunk stays capped,
    # and any content change must ride a dated comment. The scaffold
    # lines invisible to the forgejo-runner filter (labels: key, act-22.04
    # entry) are bounded by the cap + dev-forgejo-runner.sh t17's exact
    # five-set, not by silence.
    # C16/D57 fifth class, re-armed by AD-402 (owner ruling 2026-12-20/21
    # amends D57): the replicas swap pair. REPS4 is the NEW byte-exact shape,
    # REPS4_OLD the value it replaces; the walk sanctions exactly one
    # -OLD/+NEW pair per slice — the block's three structural lines are
    # byte-context, never content.
    REPS4 = ('  app-template:', '    controllers:', '      runner:', '        replicas: 6')
    REPS4_OLD = ('  app-template:', '    controllers:', '      runner:', '        replicas: 10')
    DEV_CAL = re.compile(
        r'^[+-][ \t]*-[ \t]*\S+:docker://git\.scifi\.farm/curatedforest/forgejo-runner:[0-9]{2}\.[0-9]{2}\.[0-9]+[ \t]*$')
    DEV_KEYS = re.compile(r'^\+[ \t]*labels:[ \t]*$')
    DEV_2204 = re.compile(
        r'^\+[ \t]*-[ \t]*ubuntu-22\.04:docker://ghcr\.io/catthehacker/ubuntu:act-22\.04[ \t]*$')
    SLICE_RE = re.compile(r'^forgejo-runner-dev:[ \t]*$')

    def slice_span(text, rx=None):
        # 1-based (start, end) line span of the top-level slice block —
        # end is the next top-level key (or EOF), so everything indented
        # under forgejo-runner-dev: is inside. rx parameterizes the block
        # key (the C16 gpu leg mirrors the same discipline on the
        # forgejo-runner-gpu: slice); default keeps the dev behavior exact.
        rx = rx or SLICE_RE
        lines = text.splitlines()
        start = next((i for i, l in enumerate(lines) if rx.match(l)), None)
        if start is None:
            return None
        end = next((i for i in range(start + 1, len(lines))
                    if lines[i].strip() and not lines[i].startswith((' ', '\t', '#'))),
                   len(lines))
        return (start + 1, end)

    spans_new, spans_old = {}, {}
    cur_new = cur_old = None
    n_no = o_no = 0
    changes = []  # (path, marker, text, lineno-in-that-side)
    for l in dev_diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur_new = l[6:]
        elif l.startswith('--- a/'):
            cur_old = l[6:]
            old_text = git('show', '%s:%s' % (base, cur_old))
            spans_old[cur_old] = slice_span(old_text) if old_text.strip() else None
            spans_new[cur_old] = slice_span(open(cur_old).read()) if os.path.exists(cur_old) else None
        elif l.startswith('+++ ') or l.startswith('--- '):
            cur_new = cur_old = None
        elif l.startswith('@@'):
            m = re.match(r'^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@', l)
            if m:
                o_no, n_no = int(m.group(1)), int(m.group(2))
        elif l.startswith('+'):
            changes.append((cur_new, '+', l[1:], n_no))
            n_no += 1
        elif l.startswith('-'):
            changes.append((cur_old, '-', l[1:], o_no))
            o_no += 1
        elif l.startswith(' '):
            n_no += 1
            o_no += 1

    def in_slice(c):
        span = (spans_new if c[1] == '+' else spans_old).get(c[0])
        return span is not None and span[0] <= c[3] <= span[1]

    content_changes = [c for c in changes if c[2].strip() and not c[2].lstrip().startswith('#')]
    stray_runner = [c for c in content_changes if 'forgejo-runner' in c[2] and not in_slice(c)]
    if stray_runner:
        bad(f'g7: services/dev forgejo-runner content lines moved OUTSIDE the top-level forgejo-runner-dev slice: {[c[2].strip() for c in stray_runner][:4]} — the sanctioned dev content override sits inside that slice alone (the appset merges only this key into the release); a labels key under charts:, a renamed slice, or a moved runner line elsewhere is the C05 hazard OQ-C kept red (cf-6 OQ-C + run-1 R2′)')
    inslice = [c for c in content_changes if in_slice(c)]
    unsanc = [c for c in inslice
              if not (DEV_CAL.match(c[1] + c[2]) or DEV_KEYS.match(c[1] + c[2])
                      or DEV_2204.match(c[1] + c[2])
                      or (c[1] == '+' and c[2] in REPS4)
                      or (c[1] == '-' and c[2] in REPS4_OLD))]
    if unsanc:
        bad(f'g7: the forgejo-runner-dev slice carries an unsanctioned content move: {[c[2].strip() for c in unsanc][:4]} — inside the slice only the five-entry labels list (each changed forgejo-runner ref a git.scifi.farm/curatedforest calendar pin, added AND removed sides), its labels: key, and the byte-exact act-22.04 re-declaration may change; the url line and every other key stay byte-untouched (run-1 R2′)')
    # Fifth-class fence (C16/D57, re-armed AD-402): the shape is invisible
    # to the forgejo-runner substring filter, so it needs its own walk —
    # position and once-only rules survive the re-arm; the value law is now
    # the exactly-one -OLD/+NEW swap pair (the ninth/tenth-class precedent).
    reps_moved = [c for c in changes if c[2] in REPS4 or c[2] in REPS4_OLD]
    reps_out = [c for c in reps_moved if not in_slice(c)]
    if reps_out:
        bad(f'g7: the replicas hunk shape appears OUTSIDE the top-level forgejo-runner-dev slice: {[c[2] for c in reps_out][:4]} — C16/D57 sanctions the shape under the release\'s own slice alone; the appset merges only that key, so a foreign-position app-template override is unsanctioned content')
    seen_each = [c[2] for c in reps_moved]
    if len(seen_each) != len(set(seen_each)):
        bad(f'g7: a replicas-hunk shape line occurs more than ONCE in the services/dev diff ({seen_each}) — the sanctioned swap is one occurrence per slice (second copy = a fork or a moved block)')
    reps_old_rm = [c for c in reps_moved if c[2] == REPS4_OLD[3] and c[1] == '-']
    reps_new_add = [c for c in reps_moved if c[2] == REPS4[3] and c[1] == '+']
    reps_wrong = [c for c in reps_moved
                  if (c[2] == REPS4[3] and c[1] == '-') or (c[2] == REPS4_OLD[3] and c[1] == '+')]
    reps_struct = [c for c in reps_moved if c[2] in REPS4[:3]]
    if reps_wrong or reps_struct:
        bad(f'g7: the replicas shape moved the wrong way or out of its value slot ({[(c[1], c[2].strip()) for c in (reps_wrong + reps_struct)][:4]}) — the AD-402 sanction is the -replicas: 10 / +replicas: 6 swap pair inside the slice; the three block lines are byte-context, and a revert or a block-shape move is a fresh owner ruling with a suite re-arm')
    if reps_old_rm or reps_new_add:
        if len(reps_old_rm) == 1 and len(reps_new_add) == 1:
            ok('g7: fifth class re-armed (AD-402 owner ruling 2026-12-20/21 amends D57) — the exact replicas-10 -> replicas-6 swap pair inside the forgejo-runner-dev slice, once each, the three block lines byte-context, nothing else moved')
        else:
            bad(f'g7: the replicas hunk is not the sanctioned AD-402 swap pair (removed-10 x{len(reps_old_rm)}, added-6 x{len(reps_new_add)}) — exactly one -replicas: 10 and one +replicas: 6 per slice; a half swap is a fresh ruling with a suite re-arm, never a silent hunk')
    if len(inslice) > 12:
        bad(f'g7: {len(inslice)} changed content lines inside the forgejo-runner-dev slice — the sanctioned override is the five-entry list plus its labels: key (the landing changes 6, a ref-pair bump 8); more is a fork of the override, not a bump (run-1 R2′)')
    if content_changes and not any(re.search(r'\d{4}-\d{2}-\d{2}', c[2]) for c in changes
                                   if c[1] == '+' and c[2].lstrip().startswith('#')):
        bad('g7: the services/dev content change is undated — the labels override must ride a dated comment hunk naming its provenance (the run-1 ruling of 2026-11-22; an undated dev-surface edit has none)')
    if dev_lines and not content_changes:
        # OQ-C comment-only case, clause byte-preserved: the date stamp and
        # the runner name can land on different physical comment lines of
        # one wrapped hunk — require the hunk (added lines mentioning the
        # runner or the relocation) to be dated somewhere.
        hunk = [l for l in dev_diff_text.splitlines()
                if l.startswith('+') and not l.startswith('+++')
                and ('forgejo-runner' in l or re.search(r'relocat', l, re.I))]
        if not any(re.search(r'\d{4}-\d{2}-\d{2}', l) for l in hunk):
            bad(f'g7: the services/dev forgejo-runner comment hunk is undated — the sanctioned dev-surface edit is the dated cf-104 relocation truth (cf-6 OQ-C): {hunk[:4]}')
    ok('g7: services/dev changed only dated comments, the sanctioned labels-override hunk inside the forgejo-runner-dev slice (dev-instance calendar refs, capped, dated), the once-only replicas-10 -> replicas-6 swap pair under that slice alone when present (C16/D57 fifth class, AD-402 re-arm), and custom-values/dev gained none (cf-6 OQ-C + run-1 R2′ + round-5 C16)')

    diff_text = git('diff', base, '--', 'charts/forgejo-runner')
    changed = [l for l in diff_text.splitlines()
               if l[:1] in '+-' and not l.startswith(('+++', '---'))]
    imgs = [l for l in changed if 'docker://' in l and not l[1:].lstrip().startswith('#')]
    if len(imgs) > 8:
        bad(f'g7: {len(imgs)} docker:// lines changed under charts/forgejo-runner ({imgs[:6]}) — the C06 re-point is four labels in + four out, at most 8 lines; more is a fork of the shared chart (the rejected shape)')
    for l in imgs:
        if 'ubuntu-22.04:' in l:
            bad(f'g7: the ubuntu-22.04 label line moved ({l.strip()}) — D40 keeps it plain act-22.04: no job requests it and a 24.04-content image behind the label would lie about its OS')
        if l.startswith('-'):
            # Out-shapes list every pin generation that may legitimately
            # leave: cf-55's act-24.04 swap-out, the ghcr ownyourio
            # calendar superseded by the run-1 re-point, and a previous
            # infra calendar — so the next manual bump walks green. The
            # ADD side alone carries the registry law (R2′).
            if not ('catthehacker/ubuntu:act-24.04' in l
                    or re.search(r'ghcr\.io/ownyourio/forgejo-runner:[0-9]{2}\.[0-9]{2}\.[0-9]+', l)
                    or re.search(r'git\.spencerslab\.com/curatedforest/forgejo-runner:[0-9]{2}\.[0-9]{2}\.[0-9]+', l)):
                bad(f'g7: removed docker:// line is neither the act-24.04 out-shape nor a superseded calendar pin (ghcr.io/ownyourio or git.spencerslab.com/curatedforest): {l.strip()}')
        elif not re.search(r'git\.spencerslab\.com/curatedforest/forgejo-runner:[0-9]{2}\.[0-9]{2}\.[0-9]+', l):
            bad(f'g7: added docker:// line is not a git.spencerslab.com/curatedforest/forgejo-runner calendar ref: {l.strip()} — the chart default names the baked job image on the infra instance registry (cf-6 run-1, family B; D39 immutable calendar pin). A return to ghcr.io/ownyourio, catthehacker, or any rolling ref is a law change needing a fresh re-arm; the git.scifi.farm refs of the dev release belong to the sanctioned services/dev class, never the chart')
    nonlab = [l for l in changed
              if l[1:].strip() and not l[1:].lstrip().startswith('#')
              and 'docker://' not in l]
    # cf-6 re-arm (OQ-C): exactly one added value-exact socket-share line
    # in the config template is sanctioned — the job→dind contract fix. A
    # second copy, a different value, a different file, or any other
    # non-comment line stays red. The sanction is add-side and value-exact;
    # the base has no docker_host line at all, so the post-landing revert
    # shape belongs to the render pin (dev-forgejo-runner.sh t15), not to
    # this diff fence. The walk counts EVERY socket-line addition and the
    # exemption below may only drop the template-scoped sanctioned ones —
    # a text-equality-only exemption silently passed the review-r1 compound
    # shape (sanctioned line + an identical one in values.yaml).
    SOCKET_LINE = 'docker_host: unix:///var/run/docker.sock'
    sanctioned, stray, cur = [], [], None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l.startswith('+') and l[1:].strip() == SOCKET_LINE:
            if cur and cur.endswith('templates/secret-runner.yaml'):
                sanctioned.append(l)
            else:
                stray.append(f'{cur}: {l.strip()}')
    if len(sanctioned) > 1:
        bad(f'g7: {len(sanctioned)} added docker_host lines under charts/forgejo-runner — the cf-6 sanctioned socket edit is exactly one line')
    if stray:
        bad(f'g7: docker_host socket-share line added outside the config template: {stray[:2]} — the cf-6 sanction is the ONE line in templates/secret-runner.yaml; an identical addition in any other chart file is unsanctioned content (the review-r1 compound shape)')
    if sanctioned:
        nonlab = [l for l in nonlab if not (l.startswith('+') and l[1:].strip() == SOCKET_LINE)]
    # AD-486 C03: derive the base docuum block BEFORE the MTU walk. The
    # sanctioned whole-block removal legitimately removes an 'args:' line
    # whose text the MTU pair also uses, so the MTU removal guard below
    # exempts exactly the sanctioned docuum args: removals (counted: an extra
    # args: removal — a dind revert — still trips, and - --mtu=1450 removal is
    # never exempted). DOCUUM_CONTENT / dc_rm / docuum_whole are reused by the
    # seventh class further down.
    base_vals = git('show', '%s:charts/forgejo-runner/values.yaml' % base)
    docuum_block, in_block = [], False
    for bl in base_vals.splitlines():
        if bl == '        docuum:':
            in_block = True
            docuum_block.append(bl)
            continue
        if in_block:
            if bl.strip() and not bl.startswith('         '):
                break
            docuum_block.append(bl)
    DOCUUM_CONTENT = [bl for bl in docuum_block
                      if bl.strip() and not bl.lstrip().startswith('#')]
    dc_rm, cur = [], None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l.startswith('-') and l[1:].strip() and cur == 'charts/forgejo-runner/values.yaml' and l[1:] in DOCUUM_CONTENT:
            dc_rm.append(l[1:])
    docuum_whole = bool(DOCUUM_CONTENT) and sorted(dc_rm) == sorted(DOCUUM_CONTENT)
    docuum_args_exempt = sum(1 for bl in DOCUUM_CONTENT if bl.strip() == 'args:') if docuum_whole else 0
    # run-3 D33 re-arm (owner ruling 2026-11-23, family (c)): the FOURTH
    # sanctioned class — the dind MTU pair that keeps the documented TLS-35
    # egress class (lane dispatch #215's death) from recurring fleet-wide.
    # Value-exact two-line block list, charts/forgejo-runner/values.yaml
    # only, add-side only; absence is a permission not a requirement, so a
    # clean diff never bad()s here. A partial or wrong-shaped pair is simply
    # NOT exempted and the nonlab fence below reddens it by name.
    MTU_LINES = {'args:', '- --mtu=1450'}
    mtu_added, mtu_removed, mtu_stray, cur = [], [], [], None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l[:1] in '+-' and l[1:].strip() in MTU_LINES:
            if l.startswith('-'):
                if l[1:].strip() == 'args:' and cur == 'charts/forgejo-runner/values.yaml' and docuum_args_exempt > 0:
                    docuum_args_exempt -= 1
                else:
                    mtu_removed.append(f'{cur}: {l.strip()}')
            elif cur == 'charts/forgejo-runner/values.yaml':
                mtu_added.append(l)
            else:
                mtu_stray.append(f'{cur}: {l.strip()}')
    if mtu_removed:
        bad(f'g7: charts/forgejo-runner diff REMOVES sanctioned MTU-pair lines: {mtu_removed[:4]} — the run-3 fourth class is add-side only, exactly like docker_host: a revert of the dind --mtu=1450 mitigation belongs to the render-pin amendment (dev-forgejo-runner.sh t2), not to a silent values.yaml hunk')
    if mtu_stray:
        bad(f'g7: MTU-class lines added outside charts/forgejo-runner/values.yaml: {mtu_stray[:2]} — the fourth-class sanction is the pair in the chart values alone; the same text in a template or any other chart file is unsanctioned content (the review-r1 compound-shape lesson)')
    if len(mtu_added) == 2:
        nonlab = [l for l in nonlab if not (l.startswith('+') and l[1:].strip() in MTU_LINES)]
        ok('g7: fourth class (run-3 D33 re-arm 2026-11-23) — the exact args:/--mtu=1450 pair added under charts/forgejo-runner/values.yaml alone, nothing else (dind bridge MTU capped for the fleet)')
    # C22 SIXTH class (owner ruling 2026-12-04, cf-159 D65): the chart-owned
    # dind debug switch — runner.dind.debug + the release-named
    # <release>-dind-config daemon.json ConfigMap mounted into the dind
    # sidecar at /etc/docker, its host-mode gate checks, and the self-gating
    # new template file. Per RESEARCH R8 this is the ONLY supported runtime
    # log-level path (daemon.json + SIGHUP; dockerd ships no debug env var
    # and POST /loglevel never existed), landed with the set-dind-debug lane
    # retirement. Value-exact lines, file-scoped, add-side only — the
    # docker_host/MTU precedent: the ten values keys in values.yaml (the
    # builder_gc_keep_storage key is the AD-402 addition, owner ruling
    # 2026-12-20/21), the gate-check lines in secret-runner.yaml, and the
    # content lines of templates/configmap-dind-config.yaml. Anything short
    # of the exact sets is simply not exempted and the nonlab fence reddens
    # it by name; a removal or a stray copy reddens explicitly (the
    # compound-shape lesson) — with one AD-402 re-arm: the daemon.json line
    # may be REMOVED only as the half of its -old/+new swap pair
    # (DEBUG_CM_OLD below), the tenth-class drain-swap precedent.
    GC_KEY = '    builder_gc_keep_storage: 20GB'
    GC_KEY_OLD = '    builder_gc_keep_storage: 15GB'
    DEBUG_VALUES = {'  dind:', '    debug: false', GC_KEY,
                    '    dind-config:', '      type: configMap',
                    '      name: "{{ .Release.Name }}-dind-config"',
                    '      advancedMounts:', '        runner:', '          dind:',
                    '            - path: /etc/docker'}
    DEBUG_GATE = ('{{- if get (default dict (get $at "persistence")) "dind-config" }}',
                  '{{- $lost = append $lost "persistence.dind-config" }}',
                  '{{- end }}')
    # AD-402 re-arm (owner ruling 2026-12-20/21 amends the C22
    # daemon.json-MINIMAL law): the daemon.json render swaps to the
    # builder.gc-carrying line — DEBUG_CM_OLD is the removed half of that
    # swap, sanctioned only as its exactly-once pair half; enabled stays
    # fixed true, the cap rides the gc values key.
    DEBUG_CM_OLD = '    {"debug": {{ eq true .Values.runner.dind.debug }}}'
    DEBUG_CM_NEW = '    {"debug": {{ eq true .Values.runner.dind.debug }}, "builder": {"gc": {"enabled": true, "defaultKeepStorage": {{ .Values.runner.dind.builder_gc_keep_storage | quote }}}}}'
    DEBUG_CM = {'{{- if eq .Values.runner.backend "docker" }}', 'apiVersion: v1',
                'kind: ConfigMap', 'metadata:', '  name: {{ .Release.Name }}-dind-config',
                '  annotations:', '    reloader.stakater.com/ignore: "true"', 'data:',
                '  daemon.json: |', DEBUG_CM_NEW,
                '{{- end }}'}
    dbg_vals, dbg_gate, dbg_cm_add, dbg_cm_old_rm, dbg_cm_new_add, dbg_rm, dbg_stray, cur = set(), set(), set(), [], [], [], set(), None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l[:1] in '+-' and l[1:].strip():
            t = l[1:]
            if t in DEBUG_VALUES or t in DEBUG_CM or t in DEBUG_GATE or t == DEBUG_CM_OLD:
                if t == DEBUG_CM_OLD:
                    if l.startswith('-') and (cur or '').endswith('templates/configmap-dind-config.yaml'):
                        dbg_cm_old_rm.append(l)
                    else:
                        dbg_stray.add(f'{cur}: {t.strip()}')
                elif l.startswith('-'):
                    dbg_rm.append(f'{cur}: {t.strip()}')
                elif cur == 'charts/forgejo-runner/values.yaml' and t in DEBUG_VALUES:
                    dbg_vals.add(t)
                elif cur.endswith('templates/secret-runner.yaml') and t in DEBUG_GATE:
                    dbg_gate.add(t)
                elif cur.endswith('templates/configmap-dind-config.yaml') and t in DEBUG_CM:
                    dbg_cm_add.add(t)
                    if t == DEBUG_CM_NEW:
                        dbg_cm_new_add.append(t)
                else:
                    dbg_stray.add(f'{cur}: {t.strip()}')
    if dbg_rm:
        bad(f'g7: the charts/forgejo-runner diff REMOVES C22 debug-switch lines: {dbg_rm[:4]} — the sixth class is add-side only (docker_host/MTU precedent); retiring the debug switch is a fresh ruling with a suite amendment, not a silent hunk')
    if dbg_stray:
        bad(f'g7: C22 debug-switch line text outside its sanctioned file: {sorted(dbg_stray)[:3]} — the sixth-class permission is the exact line in its exact file; a copy in another file is unsanctioned content (the review-r1 compound-shape lesson)')
    if DEBUG_VALUES.issubset(dbg_vals) and set(DEBUG_GATE).issubset(dbg_gate) and DEBUG_CM.issubset(dbg_cm_add):
        sanctioned_dbg = DEBUG_VALUES | DEBUG_CM | set(DEBUG_GATE)
        nonlab = [l for l in nonlab
                  if not (l.startswith('+') and l[1:] in sanctioned_dbg)]
        ok('g7: sixth class (cf-159 C22 owner ruling 2026-12-04) — the dind debug switch added as the exact line set: runner.dind.debug + the dind-config daemon.json volume in values.yaml, the host-mode gate checks in secret-runner.yaml, and the self-gating configmap-dind-config.yaml template (daemon.json + SIGHUP per RESEARCH R8; the reloader-ignore annotation keeps the fleet from rolling on flips)')
    # AD-402 re-arm legs (owner ruling 2026-12-20/21 amends the C22 MINIMAL
    # law): the gc values key (pure add, values.yaml) and the daemon.json
    # swap pair (config template). Each is exempted from nonlab only when
    # its exact sanctioned shape is present; a half swap reddens by name
    # (the tenth-class drain-swap precedent).
    if GC_KEY in dbg_vals:
        nonlab = [l for l in nonlab
                  if not (l.startswith('+') and l[1:] == GC_KEY)]
    if dbg_cm_old_rm or dbg_cm_new_add:
        if len(dbg_cm_old_rm) == 1 and len(dbg_cm_new_add) == 1:
            nonlab = [l for l in nonlab
                      if not ((l[:1] == '-' and l[1:] == DEBUG_CM_OLD)
                              or (l[:1] == '+' and l[1:] == DEBUG_CM_NEW))]
            ok('g7: AD-402 re-arm (owner ruling 2026-12-20/21 amends the C22 MINIMAL law) — the daemon.json render swapped to the builder.gc line (enabled fixed true, cap from runner.dind.builder_gc_keep_storage) as the exactly-once pair in templates/configmap-dind-config.yaml; builder.gc is NOT in the SIGHUP-reload subset, so a dockerd restart (owner-run pod delete) applies it')
        else:
            bad(f'g7: the C22 daemon.json swap is HALF-present (removed-old x{len(dbg_cm_old_rm)}, added-new x{len(dbg_cm_new_add)}) — the AD-402 sanction is the whole exactly-once pair; retiring builder.gc is a fresh ruling with a suite amendment (the tenth-class drain-swap precedent)')
    # AD-486 C03 (2026-12-23, D3): the builder.gc cap swap to 20GB in
    # values.yaml — the exactly-once -/+ pair, the ninth/tenth-class shape.
    # GC_KEY (20GB) is the sixth class's current add-side member; GC_KEY_OLD
    # is the removed half this sanction carries — AD-485's 15GB after the
    # AD-485 merge (its 15GB/20Gi pair superseded), 10GB before it. The cap
    # reconciles with the 30Gi dind store (~two-thirds, ~10Gi image headroom);
    # builder.gc is NOT SIGHUP-reloadable, so a dockerd restart applies it
    # (owner leg).
    gc_old, gc_new, gc_wrong, gc_stray, cur = [], [], [], [], None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l[:1] in '+-' and l[1:].strip():
            t = l[1:]
            if t in (GC_KEY_OLD, GC_KEY):
                if cur != 'charts/forgejo-runner/values.yaml':
                    gc_stray.append(f'{cur}: {t.strip()}')
                elif l.startswith('-') and t == GC_KEY_OLD:
                    gc_old.append(cur)
                elif l.startswith('+') and t == GC_KEY:
                    gc_new.append(cur)
                else:
                    gc_wrong.append(f'{cur}: {l[:1]} {t.strip()}')
    if gc_stray:
        bad(f'g7: builder_gc_keep_storage cap lines moved outside charts/forgejo-runner/values.yaml: {gc_stray[:2]} — the AD-486 C03 sanction is the swap pair in the chart values alone')
    if gc_wrong:
        bad(f'g7: builder.gc cap swap moved the wrong way ({gc_wrong[:2]}) — the AD-486 C03 class is exactly -{GC_KEY_OLD.strip().split(": ")[1]}/+20GB; a revert is a fresh ruling with a suite amendment')
    if len(gc_old) != len(gc_new):
        bad(f'g7: builder.gc cap swap is half-present (removed {GC_KEY_OLD.strip().split(": ")[1]} x{len(gc_old)}, added 20GB x{len(gc_new)}) — the AD-486 C03 class sanctions only the whole pair, exactly once each')
    if gc_old and gc_new and len(gc_old) == len(gc_new) == 1:
        nonlab = [l for l in nonlab if not (l[:1] in '+-' and l[1:] in (GC_KEY_OLD, GC_KEY))]
        ok(f'g7: AD-486 C03 (D3) — the builder.gc cap swap ({GC_KEY_OLD.strip().split(": ")[1]} -> 20GB against the 30Gi dind store) as the exactly-once pair in charts/forgejo-runner/values.yaml alone; a dockerd restart applies it (builder.gc is not SIGHUP-reloadable)')
    elif gc_old:
        bad(f'g7: builder.gc cap swap occurs {len(gc_old)}x — the AD-486 C03 class sanctions exactly one swap')
    # AD-486 C03 (D4/D8): the docker-data VCT size swap to 30Gi and the
    # dind CPU-limit swap to 4, each an exactly-once -/+ pair in values.yaml
    # (the ninth/tenth-class shape). The size line is unique to docker-data
    # (the data VCT is 2Gi). The cpu: 2 line text is SHARED by the dind and
    # runner containers — the exactly-once count sanctions ONE move, and the
    # dev t2 render pin holds the placement (dind 4, runner still 2); a second
    # pair (the runner touched too) reddens here.
    SIZE_OLD = '            size: 20Gi'
    SIZE_NEW = '            size: 30Gi'
    CPU_OLD = '              cpu: 2'
    CPU_NEW = '              cpu: 4'
    for OLD, NEW, label in ((SIZE_OLD, SIZE_NEW, f'docker-data VCT size {SIZE_OLD.strip().split(": ")[1]} -> 30Gi'),
                            (CPU_OLD, CPU_NEW, f'dind CPU limit {CPU_OLD.strip().split(": ")[1]} -> 4')):
        v_old, v_new, v_wrong, v_stray, cur = [], [], [], [], None
        for l in diff_text.splitlines():
            if l.startswith('+++ b/'):
                cur = l[6:]
            elif l[:1] in '+-' and l[1:].strip():
                t = l[1:]
                if t in (OLD, NEW):
                    if cur != 'charts/forgejo-runner/values.yaml':
                        v_stray.append(f'{cur}: {t.strip()}')
                    elif l.startswith('-') and t == OLD:
                        v_old.append(cur)
                    elif l.startswith('+') and t == NEW:
                        v_new.append(cur)
                    else:
                        v_wrong.append(f'{cur}: {l[:1]} {t.strip()}')
        if v_stray:
            bad(f'g7: {label} lines moved outside charts/forgejo-runner/values.yaml: {v_stray[:2]} — the AD-486 C03 sanction is the swap pair in the chart values alone')
        if v_wrong:
            bad(f'g7: {label} swap moved the wrong way ({v_wrong[:2]}) — a revert is a fresh ruling with a suite amendment')
        if len(v_old) != len(v_new):
            bad(f'g7: {label} swap is half-present (removed x{len(v_old)}, added x{len(v_new)}) — the AD-486 C03 class sanctions only the whole pair, exactly once each')
        if v_old and v_new and len(v_old) == len(v_new) == 1:
            nonlab = [l for l in nonlab if not (l[:1] in '+-' and l[1:] in (OLD, NEW))]
            ok(f'g7: AD-486 C03 — the {label} swap as the exactly-once pair in charts/forgejo-runner/values.yaml alone')
        elif v_old:
            bad(f'g7: {label} swap occurs {len(v_old)}x — the AD-486 C03 class sanctions exactly one swap')
    # SEVENTH class, INVERTED by AD-486 C03 (owner ruling 2026-12-23, D4):
    # the docuum image-store sidecar is REMOVED whole, not re-tuned — its
    # 20 GiB threshold could never fire on the old 10 GiB store, and the
    # 30 GiB store + builder.gc cap replaces its hygiene role. The sanction
    # is a whole-block removal: every content line of the BASE file's
    # initContainers.docuum block must vanish from values.yaml, exactly once
    # each, and NO docuum-named line may be added anywhere under the chart.
    # The expected block derives from the base values.yaml (git show), so the
    # stale hardcoded tag: 0.27.4 pin dies with the old add-side set and is
    # never re-armed (Q4) — the fence matches whatever the base carries
    # (0.27.5 today). A partial removal, a re-add or a stray copy reddens by
    # name; comment lines ride the nonlab comment exemption.
    # DOCUUM_CONTENT, dc_rm and docuum_whole derive early (before the MTU
    # walk, which exempts the sanctioned docuum args: removal). This adds the
    # addition/stray bans; the whole-block sanction below reuses docuum_whole.
    dc_add, dc_stray, cur = [], set(), None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l[:1] in '+-' and l[1:].strip():
            t = l[1:]
            if l.startswith('+') and 'docuum' in t.lower():
                dc_add.append(f'{cur}: {t.strip()}')
            elif l.startswith('-') and 'docuum' in t.lower() and cur != 'charts/forgejo-runner/values.yaml':
                dc_stray.add(f'{cur}: {t.strip()}')
    if dc_add:
        bad(f'g7: the charts/forgejo-runner diff ADDS docuum lines: {dc_add[:4]} — AD-486 C03 retired the sidecar whole (D4); re-adding it in any form (the block, a re-tuned threshold) is a fresh owner ruling with a suite amendment, not a silent hunk')
    if dc_stray:
        bad(f'g7: docuum-named lines removed outside charts/forgejo-runner/values.yaml: {sorted(dc_stray)[:3]} — the seventh-class removal sanction is the block in the chart values alone')
    if dc_rm:
        if not docuum_whole:
            missing = [x for x in DOCUUM_CONTENT if x not in dc_rm]
            extra = [x for x in dc_rm if x not in DOCUUM_CONTENT]
            bad(f'g7: the docuum removal is not the WHOLE base block exactly once (missing {len(missing)}: {[m.strip() for m in missing[:3]]}; unexpected {len(extra)}: {[e.strip() for e in extra[:3]]}) — AD-486 C03 sanctions the whole-block removal; a partial hunk leaves a half-sidecar and reddens')
        nonlab = [l for l in nonlab if not (l.startswith('-') and l[1:] in DOCUUM_CONTENT)]
        ok('g7: seventh class inverted (AD-486 C03, D4) — the docuum image-store sidecar removed as the WHOLE base block, exactly once, from charts/forgejo-runner/values.yaml alone (the 20 GiB threshold could never fire on the 10 GiB store; the 30 GiB store + builder.gc cap is the replacement hygiene; the stale add-side tag pin died with the set, never re-armed — Q4)')
    # EIGHTH class (same bundle, §3.2): the scale-down PVC reclaim — the
    # exact two-line statefulset.persistentVolumeClaimRetentionPolicy block
    # (whenScaled: Delete) added under charts/forgejo-runner/values.yaml
    # alone, so a replicas slice shrink deletes the retired ordinals'
    # data+docker-data pairs instead of leaking them. Same discipline:
    # add-side only (a revert is a fresh ruling with a suite amendment),
    # anything short of the exact pair not exempted.
    PVC_RETAIN = {'        persistentVolumeClaimRetentionPolicy:',
                  '          whenScaled: Delete'}
    pr_add, pr_rm, pr_stray, cur = set(), [], set(), None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l[:1] in '+-' and l[1:].strip():
            t = l[1:]
            if t in PVC_RETAIN:
                if l.startswith('-'):
                    pr_rm.append(f'{cur}: {t.strip()}')
                elif cur == 'charts/forgejo-runner/values.yaml':
                    pr_add.add(t)
                else:
                    pr_stray.add(f'{cur}: {t.strip()}')
    if pr_rm:
        bad(f'g7: the charts/forgejo-runner diff REMOVES PVC scale-down retention lines: {pr_rm[:4]} — the eighth class is add-side only; dropping the reclaim policy is a fresh ruling with a suite amendment, not a silent hunk')
    if pr_stray:
        bad(f'g7: PVC retention line text outside charts/forgejo-runner/values.yaml: {sorted(pr_stray)[:3]} — the eighth-class permission is the exact pair in the chart values alone (the review-r1 compound-shape lesson)')
    if PVC_RETAIN.issubset(pr_add):
        nonlab = [l for l in nonlab
                  if not (l.startswith('+') and l[1:] in PVC_RETAIN)]
        ok('g7: eighth class (disk-hygiene bundle 2026-12-05) — the PVC scale-down retention pair (persistentVolumeClaimRetentionPolicy whenScaled: Delete) added as the exact two-line set under charts/forgejo-runner/values.yaml alone (scale-downs stop leaking runner PVC pairs; note §3.2)')
    # NINTH class (run524 stuck-tail dossier runner-drain-hygiene slice,
    # owner 2026-12-05): the drain pair — config-template shutdown_timeout
    # 5m -> 240s (the drain must stay strictly under the 300s pod grace:
    # act_runner v13.2.0 drains on SIGTERM and sends its terminal
    # UpdateTask only after the drain, so the old 5m==300s pair raced the
    # kubelet SIGKILL on that final report and a mid-drain kill orphans
    # the task — .agents/notes/2026-12-05-run524-long-jobs.md thread 4
    # F4/Leg A), plus the two-line maxUnavailable: 1 podDisruptionBudget
    # block in the chart values (thread 4 Leg B: one voluntary eviction at
    # a time). Value-exact, file-scoped. Unlike the add-side-only classes
    # this one carries its OWN removal: the 5m line may vanish only as one
    # half of the exactly-once swap pair; a reversed or half hunk and any
    # PDB removal stay red by name.
    DRAIN_OLD = '            shutdown_timeout: 5m'
    DRAIN_NEW = '            shutdown_timeout: 240s'
    PDB_LINES = {'      podDisruptionBudget:', '        maxUnavailable: 1'}
    dr_old, dr_new, dr_wrong, dr_stray = [], [], [], []
    pdb_add, pdb_rm, pdb_stray, cur = set(), [], set(), None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l[:1] in '+-' and l[1:].strip():
            t = l[1:]
            if t in (DRAIN_OLD, DRAIN_NEW):
                if not (cur or '').endswith('templates/secret-runner.yaml'):
                    dr_stray.append(f'{cur}: {t.strip()}')
                elif l.startswith('-') and t == DRAIN_OLD:
                    dr_old.append(cur)
                elif l.startswith('+') and t == DRAIN_NEW:
                    dr_new.append(cur)
                else:
                    dr_wrong.append(f'{cur}: {l[:1]} {t.strip()}')
            elif t in PDB_LINES:
                if l.startswith('-'):
                    pdb_rm.append(f'{cur}: {t.strip()}')
                elif cur == 'charts/forgejo-runner/values.yaml':
                    pdb_add.add(t)
                else:
                    pdb_stray.append(f'{cur}: {t.strip()}')
    if dr_stray:
        bad(f'g7: shutdown_timeout drain lines moved outside templates/secret-runner.yaml: {dr_stray[:2]} — the ninth-class permission is the swap pair in the config template alone (the review-r1 compound-shape lesson)')
    if dr_wrong:
        bad(f'g7: drain swap pair moved the wrong way ({dr_wrong[:2]}) — the ninth class is exactly -5m/+240s; a revert is a fresh ruling with a suite amendment, not a silent hunk')
    if len(dr_old) != len(dr_new):
        bad(f'g7: drain swap pair is half-present (removed 5m x{len(dr_old)}, added 240s x{len(dr_new)}) — the ninth class sanctions only the whole pair, exactly once each')
    if dr_old and dr_new and len(dr_old) == len(dr_new) == 1:
        nonlab = [l for l in nonlab if not (l[:1] in '+-' and l[1:] in (DRAIN_OLD, DRAIN_NEW))]
        ok('g7: ninth class (run524 dossier drain hygiene 2026-12-05) — the config-template drain swap (shutdown_timeout 5m -> 240s, strictly under the 300s grace) as the exact pair in templates/secret-runner.yaml alone')
    elif dr_old:
        bad(f'g7: drain swap pair occurs {len(dr_old)}x — the ninth class sanctions exactly one swap')
    if pdb_rm:
        bad(f'g7: the charts/forgejo-runner diff REMOVES podDisruptionBudget lines: {pdb_rm[:3]} — the PDB half of the ninth class is add-side only; retiring the budget is a fresh ruling with a suite amendment')
    if pdb_stray:
        bad(f'g7: podDisruptionBudget line text outside charts/forgejo-runner/values.yaml: {sorted(pdb_stray)[:2]} — the ninth-class PDB permission is the exact pair in the chart values alone')
    if PDB_LINES.issubset(pdb_add):
        nonlab = [l for l in nonlab if not (l.startswith('+') and l[1:] in PDB_LINES)]
        ok('g7: ninth class (run524 dossier drain hygiene 2026-12-05) — the maxUnavailable: 1 podDisruptionBudget pair added as the exact two-line set under charts/forgejo-runner/values.yaml alone (voluntary-eviction floor; dossier thread 4 Leg B)')
    # TENTH class (runner job-cap raise, owner ruling 2026-12-09, re-armed
    # AD-486 C01 2026-12-23): the config-template timeout swap 45m -> 60m.
    # act_runner ends a job at runner.timeout whatever the workflow's
    # timeout-minutes asks, so the cap must sit at or above the file-side 60m
    # build-release ceiling (the 2026-12-08 #189/#190 ladder raised 30m->45m;
    # AD-486 raises 45m->60m so a cold release cell that needs the full hour
    # is cut by neither ceiling). Value-exact, file-scoped, its own removal
    # half — the ninth-class drain-swap precedent: the 45m line may vanish
    # only as one half of the exactly-once swap pair in
    # templates/secret-runner.yaml; a reversed or half hunk and any stray
    # copy elsewhere stay red by name.
    TMO_OLD = '            timeout: 45m'
    TMO_NEW = '            timeout: 60m'
    tmo_old, tmo_new, tmo_wrong, tmo_stray, cur = [], [], [], [], None
    for l in diff_text.splitlines():
        if l.startswith('+++ b/'):
            cur = l[6:]
        elif l[:1] in '+-' and l[1:].strip():
            t = l[1:]
            if t in (TMO_OLD, TMO_NEW):
                if not (cur or '').endswith('templates/secret-runner.yaml'):
                    tmo_stray.append(f'{cur}: {t.strip()}')
                elif l.startswith('-') and t == TMO_OLD:
                    tmo_old.append(cur)
                elif l.startswith('+') and t == TMO_NEW:
                    tmo_new.append(cur)
                else:
                    tmo_wrong.append(f'{cur}: {l[:1]} {t.strip()}')
    if tmo_stray:
        bad(f'g7: timeout job-cap lines moved outside templates/secret-runner.yaml: {tmo_stray[:2]} — the tenth-class permission is the swap pair in the config template alone (the review-r1 compound-shape lesson)')
    if tmo_wrong:
        bad(f'g7: timeout swap pair moved the wrong way ({tmo_wrong[:2]}) — the tenth class is exactly -45m/+60m; a revert is a fresh owner ruling with a suite amendment, not a silent hunk')
    if len(tmo_old) != len(tmo_new):
        bad(f'g7: timeout swap pair is half-present (removed 45m x{len(tmo_old)}, added 60m x{len(tmo_new)}) — the tenth class sanctions only the whole pair, exactly once each')
    if tmo_old and tmo_new and len(tmo_old) == len(tmo_new) == 1:
        nonlab = [l for l in nonlab if not (l[:1] in '+-' and l[1:] in (TMO_OLD, TMO_NEW))]
        ok('g7: tenth class (runner job-cap raise 2026-12-09, re-armed AD-486 C01 2026-12-23) — the config-template timeout swap (45m -> 60m, level with the 60m build-release file ceiling) as the exact pair in templates/secret-runner.yaml alone')
    elif tmo_old:
        bad(f'g7: timeout swap pair occurs {len(tmo_old)}x — the tenth class sanctions exactly one swap')
    if nonlab:
        bad(f'g7: charts/forgejo-runner diff moves non-comment, non-label lines: {nonlab[:4]} — only the labels list, its comments, and the sanctioned line classes may change (cf-6 docker_host line, run-3 MTU pair, C22 debug-switch sets, docuum whole-block removal + builder.gc cap swap + docker-data size swap + dind CPU swap (AD-486 C03), PVC retention pair, drain swap + PDB pair, timeout swap); the image pins, the gid-2375 stamp, the labels and the --mtu line stay byte-untouched (renovate law)')
    ok(f'g7: charts/forgejo-runner diff is a bounded edit set ({len(imgs)} docker:// lines at cap 8, infra-instance calendar refs in / superseded pins out, ubuntu-22.04 stable, {len(sanctioned)}/1 sanctioned docker_host line, nothing else moved)')

    # C16/D57 fifth class, gpu leg (AD-402 re-arm): the replicas swap pair is
    # sanctioned under the top-level forgejo-runner-gpu: slice ONLY — the rest
    # of the services/gpu surface stays governed by the charts:/forbidden-entry
    # checks below (this fence targets the shape class, not new blanket
    # content law).
    GPU_SLICE_RE = re.compile(r'^forgejo-runner-gpu:[ \t]*$')
    gpu_diff_text = git('diff', base, '--', 'services/gpu')
    gcur_new = gcur_old = None
    gn_no = go_no = 0
    gchanges = []
    for l in gpu_diff_text.splitlines():
        if l.startswith('+++ b/'):
            gcur_new = l[6:]
        elif l.startswith('--- a/'):
            gcur_old = l[6:]
        elif l.startswith('@@'):
            m = re.match(r'^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@', l)
            if m:
                go_no, gn_no = int(m.group(1)), int(m.group(2))
        elif l.startswith('+'):
            gchanges.append((gcur_new, '+', l[1:], gn_no))
            gn_no += 1
        elif l.startswith('-'):
            gchanges.append((gcur_old, '-', l[1:], go_no))
            go_no += 1
        elif l.startswith(' '):
            gn_no += 1
            go_no += 1
    gshape = [c for c in gchanges if c[2] in REPS4 or c[2] in REPS4_OLD]
    gspan = slice_span(open(gpu_values).read(), GPU_SLICE_RE) if os.path.exists(gpu_values) else None

    def gpu_in_slice(c):
        return (c[0] == gpu_values and gspan is not None
                and gspan[0] <= c[3] <= gspan[1])

    gout = [c for c in gshape if not gpu_in_slice(c)]
    if gout:
        bad(f'g7: the replicas hunk shape appears OUTSIDE the top-level forgejo-runner-gpu: slice ({[(c[0], c[2]) for c in gout][:4]}) — C16/D57 sanctions it under the release\'s own slice alone (the appset merges only this key); under any other block it is an unsanctioned app-template override')
    gseen = [c[2] for c in gshape]
    if len(gseen) != len(set(gseen)):
        bad(f'g7: a replicas-hunk shape line occurs more than ONCE in the services/gpu diff ({gseen}) — one occurrence per slice (C16/D57 size discipline)')
    gold_rm = [c for c in gshape if c[2] == REPS4_OLD[3] and c[1] == '-']
    gnew_add = [c for c in gshape if c[2] == REPS4[3] and c[1] == '+']
    gwrong = [c for c in gshape
              if (c[2] == REPS4[3] and c[1] == '-') or (c[2] == REPS4_OLD[3] and c[1] == '+')]
    gstruct = [c for c in gshape if c[2] in REPS4[:3]]
    if gwrong or gstruct:
        bad(f'g7: the replicas shape moved the wrong way or out of its value slot ({[(c[1], c[2].strip()) for c in (gwrong + gstruct)][:4]}) — the AD-402 sanction is the -replicas: 10 / +replicas: 6 swap pair inside the slice; the three block lines are byte-context, and a revert or a block-shape move is a fresh owner ruling with a suite re-arm')
    if gold_rm or gnew_add:
        if len(gold_rm) == 1 and len(gnew_add) == 1:
            ok('g7: fifth class gpu leg re-armed (AD-402 owner ruling 2026-12-20/21 amends D57) — the exact replicas-10 -> replicas-6 swap pair once under forgejo-runner-gpu: alone, the three block lines byte-context, nowhere else')
        else:
            bad(f'g7: the gpu replicas hunk is not the sanctioned AD-402 swap pair (removed-10 x{len(gold_rm)}, added-6 x{len(gnew_add)}) — exactly one -replicas: 10 and one +replicas: 6; a half swap is a fresh ruling with a suite re-arm')

    import yaml as _yaml
    lines = []
    with open(gpu_values) as f:
        for line in f:
            line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
            line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
            lines.append(line)
    sv = _yaml.safe_load(''.join(lines)) or {}
    charts = sv.get('charts') or {}
    for forbidden in ('forgejo', 'seaweedfs'):
        if forbidden in charts:
            bad(f'g7: gpu charts gained a {forbidden} entry — gpu gets a runner, not a Forgejo or a gateway (C05 Files-in-scope)')
    ok('g7: gpu still has no forgejo and no seaweedfs chart entry')

    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as e:
    bad(f'g7: the blast-radius checks could not be evaluated ({type(e).__name__}: {e})')
PY
  then
    checks=$((checks + $(cat "$WORK/g7-count")))
  else
    exit 1
  fi
fi

# --- g8: the deployed services slice carries replicas 6 (C16 leg (a)) ---------
if ! python3 - "$GPU_VALUES" "$APP" <<'PY'
import re, sys, yaml

src, key = sys.argv[1:3]
lines = []
for line in open(src):
    line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
    line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
    lines.append(line)
d = yaml.safe_load(''.join(lines)) or {}
block = d.get(key) or {}
rep = (((block.get('app-template') or {}).get('controllers') or {}).get('runner') or {}).get('replicas')
if rep != 6:
    print(f'FAIL: g8: {src} top-level {key} block carries app-template.controllers.runner.replicas {rep!r}, expected 6 — owner ruling 2026-12-20/21 (AD-402 amends D57 2026-11-26 cf-55 round-5 directive 5): BOTH runner releases scale via the per-slice override', file=sys.stderr)
    sys.exit(1)
PY
then
  fail "g8: see the g8 detail above"
fi
ok "g8: services/gpu/prod/values.yaml forgejo-runner-gpu block pins app-template.controllers.runner.replicas: 6 (owner ruling 2026-12-20/21, AD-402 amends D57)"

# --- g9: capacity STAYS 1 in the deployed render (C16 leg (b), D57) ------------
# 6 pods x capacity 1 = 6 concurrent jobs; an in-pod queue (capacity>1)
# would fake parallelism inside one dind envelope. The stay-1 is a DECISION
# — fenced so a bump becomes a ruling, never drift.
if [ "$skip_helm" -eq 1 ]; then
  skip "g9: not run (renders unavailable)"
else
  if ! python3 - "${gpu_render:-/dev/null}" <<'PY'
import sys, yaml

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
es = [d for d in docs if d.get('kind') == 'ExternalSecret']
if not es:
    print('FAIL: g9: no ExternalSecret in the deployed render (its config.yaml home is the capacity site — t/g2 would already be red)', file=sys.stderr)
    sys.exit(1)
data = (((es[0].get('spec') or {}).get('target') or {}).get('template') or {}).get('data') or {}
cfg = yaml.safe_load(data.get('config.yaml') or '')
cap = ((cfg or {}).get('runner') or {}).get('capacity')
if cap != 1:
    print(f'FAIL: g9: the deployed render carries runner.capacity {cap!r}, expected 1 (D57 stay-1 ruling; secret-runner.yaml is NOT touched by the replicas scale)', file=sys.stderr)
    sys.exit(1)
PY
  then
    fail "g9: see the g9 detail above"
  fi
  ok "g9: the deployed gpu render carries runner capacity 1 — stay-1 fenced (D57 stay-1, AD-402: six pods, one job each)"
fi

# --- g10: chart default renders replicas 1 with NO slice (C16 leg (c)) ---------
# The amended law keeps the DEFAULT single: a future runner release cannot
# silently inherit 10; and C16 AC3's default-mutant lands here plus in g2's
# no-override sibling.
if [ "$skip_helm" -eq 1 ]; then
  skip "g10: not run (renders unavailable)"
else
  g10_out="$WORK/g10-default-render.yaml"
  if ! "$helm_bin" template "$APP" "$runner_copy" \
      --set "bitwardenIds.runner-token=00000000-0000-0000-0000-000000000009" \
      >"$g10_out" 2>"$WORK/g10.err"; then
    tail -n 30 "$WORK/g10.err" >&2
    fail "g10: chart-default standalone template failed (log kept at $WORK/g10.err)"
  fi
  if ! python3 - "$g10_out" <<'PY'
import sys, yaml

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
sts = [d for d in docs if d.get('kind') == 'StatefulSet']
if len(sts) != 1:
    print(f'FAIL: g10: {len(sts)} StatefulSets in the no-override render, expected 1', file=sys.stderr)
    sys.exit(1)
rep = (sts[0].get('spec') or {}).get('replicas')
if rep != 1:
    print(f'FAIL: g10: the NO-OVERRIDE chart render is replicas {rep!r}, expected 1 — charts/forgejo-runner/values.yaml keeps the single-pod default (D57: scale rides per-slice overrides; a chart flip would multiply EVERY future release)', file=sys.stderr)
    sys.exit(1)
PY
  then
    fail "g10: see the g10 detail above"
  fi
  ok "g10: with no slice the chart renders replicas 1 — the default stays single (B1-as-amended, D57)"
fi

# A successful run is the only moment the /tmp workspace can go — a failed
# run keeps it so every "log kept at" pointer still resolves.
rm -rf "$WORK"

printf 'PASS: gpu-forgejo-runner checks (%d ok)\n' "$checks"
