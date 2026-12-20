#!/usr/bin/env bash
# AD-388 C02 contract (SeaweedFS 3-file landing on dev), from the chunk's
# "## Tests" section. AC trace:
#   t1[C02 AC3]      the dev umbrella renders the static PV+PVC pair: names
#                    `research` (Q7 lowercase), driver seaweedfs-csi-driver,
#                    collection dev, replication "002", path
#                    /buckets/dev/research, Retain, RWX, Filesystem; PVC
#                    storageClassName "" + volumeName research.
#   t2[C02 AC4]      cross-chunk: charts/gpt-researcher/values.yaml's
#                    existingClaim equals the rendered PVC name.
#   t3[C02 AC1]      services/dev/prod charts list carries the csi-driver
#                    entry (namespace default, ServerSideApply "true", no
#                    version/repository — internal chart, gpu's exact shape).
#   t4[C02 AC1]      custom-values/dev carries the seaweedfs-csi-driver
#                    block: numeric volume-count + seaweedfsFiler with all
#                    five filer ports; no OVERRIDE sentinel for either key.
#   t5[C02 AC2]      helm lint charts/seaweedfs-csi-driver (chart untouched;
#                    lint as belt).
#
# The umbrella has no chart dependencies, so t1 renders offline; helm is
# resolved HELM_BIN -> PATH -> ~/.local/bin (AGENTS.md tooling recipe).
# Registry-free throughout. Each check prints one pass/fail line; any fail
# exits non-zero.
#
# Usage: bash tests/services/ad-388-seaweedfs-dev.sh [t1] [t2] ...
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

DEVUMB="services/dev/prod"
DEV_VALUES="services/dev/prod/values.yaml"
DEV_CV="custom-values/dev/prod-values.yaml"
GPTR_VALUES="charts/gpt-researcher/values.yaml"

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

# --- helm discovery (PATH -> ~/.local/bin) -----------------------------------
helm_bin="${HELM_BIN:-}"
if [ -z "$helm_bin" ]; then
  if command -v helm >/dev/null 2>&1; then
    helm_bin=$(command -v helm)
  elif [ -x "$HOME/.local/bin/helm" ]; then
    helm_bin="$HOME/.local/bin/helm"
  fi
fi

WORK=$(mktemp -d /tmp/opencode/ad-388-seaweedfs.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- t1: umbrella render -> PV+PVC pair (C02 AC3) ----------------------------
if want t1 t2; then
  [ -n "$helm_bin" ] || { skip "t1: no helm binary; render checks not run"; }
  umb_out="$WORK/umbrella-render.yaml"
  if [ -n "$helm_bin" ]; then
    if ! "$helm_bin" template dev "$DEVUMB" \
        --set "domain=test.example.com" --set "clusterName=dev" \
        --set "bitwardenIds.cert-manager-solver-token=test-uuid" \
        --set "bitwardenIds.argocd-sso-secret=test-uuid" \
        --set "bitwardenIds.github-pat=test-uuid" \
        --set "bitwardenIds.forgejo-token=test-uuid" \
        --set "bitwardenIds.github-mcp=test-uuid" \
        --set "bitwardenIds.wekan-mcp=test-uuid" \
        --set "bitwardenIds.forgejo-mcp-dev-token=test-uuid" \
        >"$umb_out" 2>"$WORK/umbrella-render.err"; then
      tail -n 30 "$WORK/umbrella-render.err" >&2
      fail "t1: helm template of $DEVUMB failed"
    fi
  fi
fi

if want t1 && [ -s "${umb_out:-/nonexistent}" ]; then
  umb_out="$umb_out" GPTR_VALUES="$GPTR_VALUES" python3 - <<'PY'
import os, sys, yaml

docs = [d for d in yaml.safe_load_all(open(os.environ["umb_out"])) if d]
pvs = [d for d in docs if d.get("kind") == "PersistentVolume"]
pvcs = [d for d in docs if d.get("kind") == "PersistentVolumeClaim"]

research_pvs = [d for d in pvs if d["metadata"]["name"] == "research"]
research_pvcs = [d for d in pvcs if d["metadata"]["name"] == "research"]
if len(research_pvs) != 1 or len(research_pvcs) != 1:
    sys.exit(f"FAIL: t1: expected exactly one PV and one PVC named 'research'; "
             f"found {len(research_pvs)} PV / {len(research_pvcs)} PVC "
             f"(all PV names: {[d['metadata']['name'] for d in pvs]})")

pv, pvc = research_pvs[0], research_pvcs[0]
csi = pv["spec"].get("csi", {})
attrs = csi.get("volumeAttributes", {})
checks = [
    ("csi.driver", csi.get("driver"), "seaweedfs-csi-driver"),
    ("collection", attrs.get("collection"), "dev"),
    ("replication", str(attrs.get("replication")), "002"),
    ("path", attrs.get("path"), "/buckets/dev/research"),
    ("reclaim", pv["spec"].get("persistentVolumeReclaimPolicy"), "Retain"),
    ("volumeMode", pv["spec"].get("volumeMode"), "Filesystem"),
    ("accessModes", pv["spec"].get("accessModes"), ["ReadWriteMany"]),
    ("pvc.storageClassName", pvc["spec"].get("storageClassName"), ""),
    ("pvc.volumeName", pvc["spec"].get("volumeName"), "research"),
    ("pvc.accessModes", pvc["spec"].get("accessModes"), ["ReadWriteMany"]),
]
bad = [(n, g, w) for n, g, w in checks if g != w]
if bad:
    sys.exit("FAIL: t1: PV/PVC field mismatches: " +
             "; ".join(f"{n}={g!r} want {w!r}" for n, g, w in bad))
print("ok: t1: PV+PVC 'research' render matches the gpu pvc-dev-seaweedfs shape "
      "with the card's research/ subpath (C02 AC3)")
PY
  checks=$((checks + 1))
fi

# --- t2: cross-chunk existingClaim == PVC name (C02 AC4) ---------------------
if want t2; then
  if [ ! -f "$GPTR_VALUES" ]; then
    fail "t2: precondition: $GPTR_VALUES is missing"
  fi
  python3 - "$GPTR_VALUES" <<'PY'
import sys, yaml
values = yaml.safe_load(open(sys.argv[1]))
# Volume key is `research` (C01 landed it named after the claim, per owner
# ruling Q7 / the C01 deviation line) — the accessor must read that key; the
# assertion itself is unchanged: existingClaim == the rendered PVC name.
claim = (values.get("app-template", {}).get("persistence", {})
         .get("research", {}).get("existingClaim"))
if claim != "research":
    sys.exit(f"FAIL: t2: charts/gpt-researcher outputs.existingClaim is "
             f"{claim!r}; C02 AC4 requires 'research' (must equal the rendered "
             f"PVC metadata.name)")
print("ok: t2: existingClaim 'research' matches the rendered PVC name (C02 AC4)")
PY
  checks=$((checks + 1))
fi

# --- t3: dev charts list carries the csi-driver entry (C02 AC1) --------------
if want t3; then
  python3 - "$DEV_VALUES" <<'PY'
import sys, yaml
values = yaml.safe_load(open(sys.argv[1]))
charts = values.get("charts") or {}
entry = charts.get("seaweedfs-csi-driver")
if entry is None:
    sys.exit("FAIL: t3: services/dev/prod charts list has no seaweedfs-csi-driver entry")
bad = []
if entry.get("namespace") != "default":
    bad.append(f"namespace={entry.get('namespace')!r} want 'default'")
if str(entry.get("ServerSideApply")).lower() != "true":
    bad.append(f"ServerSideApply={entry.get('ServerSideApply')!r} want 'true'")
for key in ("version", "repository"):
    if key in entry:
        bad.append(f"{key}={entry[key]!r} present; internal chart carries neither")
if bad:
    sys.exit("FAIL: t3: " + "; ".join(bad))
print("ok: t3: charts entry seaweedfs-csi-driver matches gpu's exact shape (C02 AC1)")
PY
  checks=$((checks + 1))
fi

# --- t4: custom-values/dev filer wiring (C02 AC1) -----------------------------
if want t4; then
  python3 - "$DEV_CV" <<'PY'
import sys, yaml
values = yaml.safe_load(open(sys.argv[1]))
block = values.get("seaweedfs-csi-driver")
if not isinstance(block, dict):
    sys.exit("FAIL: t4: custom-values/dev has no seaweedfs-csi-driver block")
inner = block.get("seaweedfs-csi-driver")
if not isinstance(inner, dict):
    sys.exit("FAIL: t4: seaweedfs-csi-driver block lacks the nested chart slice")
bad = []
vc = block.get("volume-count", inner.get("volume-count"))
if not isinstance(vc, int):
    bad.append(f"volume-count={vc!r} is not numeric (gpu shape: top-level + nested)")
filer = str(inner.get("seaweedfsFiler", ""))
ports = [f"seaweedfs-filer.infra.spencerslab.com:{p}" for p in range(8880, 8885)]
missing = [p for p in ports if p not in filer]
if missing:
    bad.append(f"seaweedfsFiler missing filer endpoints {missing}")
for name, v in (("volume-count", vc), ("seaweedfsFiler", inner.get("seaweedfsFiler"))):
    if isinstance(v, str) and "OVERRIDE_VIA" in v:
        bad.append(f"{name} still carries an OVERRIDE sentinel")
if bad:
    sys.exit("FAIL: t4: " + "; ".join(bad))
print("ok: t4: custom-values/dev carries volume-count + five-port seaweedfsFiler (C02 AC1)")
PY
  checks=$((checks + 1))
fi

# --- t5: helm lint the untouched csi-driver chart (C02 AC2) -------------------
if want t5; then
  if [ -z "$helm_bin" ]; then
    skip "t5: no helm binary; lint not run"
  elif ! "$helm_bin" lint charts/seaweedfs-csi-driver >"$WORK/lint.log" 2>&1; then
    tail -n 20 "$WORK/lint.log" >&2
    fail "t5: helm lint charts/seaweedfs-csi-driver failed"
  else
    ok "t5: helm lint charts/seaweedfs-csi-driver passes (C02 AC2)"
  fi
fi

[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-388-seaweedfs-dev ($checks checks)"