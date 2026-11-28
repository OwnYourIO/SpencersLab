#!/usr/bin/env bash
# 2026-11-cf-160 C03 — the public llama endpoint cutover contract
# (chunks/C03.md Tests: render-based host assertions per AC1 (both service
# files), the FLEET-WIDE llama-moe absence grep per AC2 — batched Q7 override:
# exactly ONE public inference host, llama.spencerslab.com, landing on the gpu
# router — the proxy-local target flip + middleware-intact grep per AC3, the
# ServersTransport reference per AC4, sentinel/secret parity per AC5).
# Falsifier trio per the chunk: plant `target: gpu-ai`, plant a `llama-moe`
# ingress entry on gpu, leave gpu-ai's public `llama` host — each must fail
# with a NAMED reason.
#
# Mechanism (READ-ONLY confirmed in services/*/prod/templates/generic-ingress
# .yaml): clusterBase renders <key>.<clusterName>.<domain>; serviceName renders
# the PUBLIC <serviceName>.<domain>; every generic ingress carries the
# default-llama-timeouts@kubernetescrd ServersTransport annotation. The hosts
# therefore assert at the UMBRELLA render (services/<cluster>/prod — the chart
# that owns generic-ingress.yaml, same invocation shape as the llama-swap-tools
# workflow), not at charts/base (which renders the ApplicationSet only).
# One public host may be rendered by ONE cluster (host-collision law,
# 2026-10-10): gpu's arrival and gpu-ai's removal ride this same commit.
#
# Designed-RED at test-write: the host/target arms are red until C03 lands
# (today gpu publishes llama-moe and gpu-ai publishes the public llama). The
# middleware-preservation and sentinel arms are green now and must STAY green.
#
# Run from the repo root:
#   bash tests/services/llama-cutover.sh            # c1..c5
#   bash tests/services/llama-cutover.sh c2 c3      # subset
set -euo pipefail
export PATH=$HOME/.local/bin:$PATH

cd "$(git rev-parse --show-toplevel)"

GPU_UMB="services/gpu/prod"
AI_UMB="services/gpu-ai/prod"
GPU_VALS="$GPU_UMB/values.yaml"
AI_VALS="$AI_UMB/values.yaml"
PL_VALS="services/proxy-local/prod/values.yaml"
PR_VALS="services/proxy-remote/prod/values.yaml"
CV_GPU="custom-values/gpu/prod-values.yaml"
DOMAIN="spencerslab.com"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["c$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^c[1-5]$ ]] || fail "unknown check id '$a' (expected C1..C5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

require_helm() {  # $1 = leg id
  command -v helm >/dev/null 2>&1 \
    || { printf 'skip: %s needs helm (export PATH=$HOME/.local/bin:$PATH — loud skip, the grep legs still run)\n' "$1" >&2; return 1; }
}

# --- c1: rendered host sets, BOTH clusters (AC1) --------------------------------
if want c1; then
  if require_helm c1; then
    gpu_raw=$(helm template gpu "$GPU_UMB" --set "domain=$DOMAIN" --set clusterName=gpu 2>&1) \
      || fail "c1: the gpu umbrella render failed — on a fresh tree: helm dependency update $GPU_UMB (raw: $(printf '%s' "$gpu_raw" | head -1))"
    gpu_hosts=$(printf '%s\n' "$gpu_raw" | { grep -E '^\s+- ' || true; } | sed 's/^\s*-\s*"\{0,1\}//; s/"$//' | { grep -E '^llama(\.|-)' || true; })
    printf '%s\n' "$gpu_hosts" | grep -qx "llama.$DOMAIN" \
      || fail "c1 (AC1): gpu renders no public llama.$DOMAIN — the serviceName flip (llama-moe -> llama) did not land"
    printf '%s\n' "$gpu_hosts" | grep -qx "llama.gpu.$DOMAIN" \
      || fail "c1 (AC1): gpu lost the internal llama.gpu.$DOMAIN hop — clusterBase stays true"
    printf '%s\n' "$gpu_hosts" | grep -q "llama-moe" \
      && fail "c1 (AC1/Q7): gpu still renders a llama-moe host — the collapse keeps exactly ONE public inference hostname"
    ai_raw=$(helm template gpu-ai "$AI_UMB" --set "domain=$DOMAIN" --set clusterName=gpu-ai 2>&1) \
      || fail "c1: the gpu-ai umbrella render failed — helm dependency update $AI_UMB (raw: $(printf '%s' "$ai_raw" | head -1))"
    ai_hosts=$(printf '%s\n' "$ai_raw" | { grep -E '^\s+- ' || true; } | sed 's/^\s*-\s*"\{0,1\}//; s/"$//' | { grep -E '^llama(\.|-)|^ai-llama-swap' || true; })
    printf '%s\n' "$ai_hosts" | grep -qx "llama.gpu-ai.$DOMAIN" \
      || fail "c1 (AC1): gpu-ai lost its internal llama.gpu-ai.$DOMAIN hop — only the PUBLIC rendering retires"
    if printf '%s\n' "$ai_hosts" | grep -qx "llama.$DOMAIN"; then
      fail "c1 (AC1 / host-collision law): gpu-ai STILL renders the public llama.$DOMAIN — two clusters may not own one host; gpu's arrival and gpu-ai's removal are the same commit"
    fi
    printf '%s\n' "$ai_hosts" | grep -qx "ai-llama-swap.$DOMAIN" \
      || fail "c1 (AC1 / C02 AC6): ai-llama-swap.$DOMAIN gone from gpu-ai — that host is gpu's cross-cluster strata hop target; C03 must NOT retire it"
    printf '%s\n' "$ai_hosts" | grep -q "llama-moe" \
      && fail "c1 (AC2): gpu-ai renders a llama-moe host — it never did (chunk confirm-by-grep)"
    ok "c1: gpu renders llama.$DOMAIN + llama.gpu.$DOMAIN and NO llama-moe; gpu-ai keeps llama.gpu-ai.$DOMAIN + ai-llama-swap.$DOMAIN, public llama retired (AC1)"
  fi
fi

# --- c2: fleet-wide llama-moe absence (AC2, batched Q7) -------------------------
moe_sweep() {  # $1 root -> un-annotated llama-moe hits in the service surfaces
  grep -rn 'llama-moe' "$1/services/" 2>/dev/null \
    | grep -vE ':[0-9]+:[[:space:]]*#' \
    | while IFS= read -r h; do
        line=${h#*:*:}
        printf '%s\n' "$line" | grep -qiE 'cf-160|retired|former|was|reorg|histor' || printf '%s\n' "$h"
      done || true
}
if want c2; then
  bad=$(moe_sweep .)
  [ -z "$bad" ] || fail "c2 (AC2/Q7): live llama-moe references survive in services/ files (retirement-record comments exempt):
$bad"
  # Falsifier (ii): a planted llama-moe ingress entry on gpu must redden by file.
  probe=$(mktemp -d)
  mkdir -p "$probe/services/gpu/prod"
  printf 'ingress:\n  subdomains:\n    llama-moe:\n      serviceName: llama-moe\n' > "$probe/services/gpu/prod/values.yaml"
  hits=$(moe_sweep "$probe")
  printf '%s' "$hits" | grep -q 'services/gpu/prod/values.yaml' \
    || { rm -rf "$probe"; fail "c2 teeth: a planted llama-moe entry in gpu values escaped the Q7 sweep — the absence arm is an always-pass"; }
  rm -rf "$probe"
  ok "c2: no live llama-moe anywhere in services/ (values, routes, hosts); retirement comments exempt; the planted entry reddens the sweep (AC2, Q7 collapse)"
fi

# --- c3: proxy-local flip + middleware-intact; proxy-remote host set (AC3) ------
route_block() {  # $1 = proxy-local path -> the llama routes entry block only
  awk '
    /^    llama:/ {inblk=1; next}
    inblk && /^    [a-z0-9-]+:/ {inblk=0}
    inblk {print}
  ' "$1"
}
if want c3; then
  route=$(route_block "$PL_VALS")
  [ -n "$route" ] || fail "c3: no 4-indent llama route block in $PL_VALS — the hub file shape moved (re-read before trusting this arm)"
  printf '%s\n' "$route" | grep -qE '^[[:space:]]+target:[[:space:]]+gpu[[:space:]]*$' \
    || fail "c3 (AC3): the proxy-local llama route target is not exactly 'gpu' — the hub still aims at gpu-ai (cutover = repo-side hub flip, batched Q6)"
  # Preservation arms: everything but the target line and the deleted
  # llama-moe block stays byte-intact (chunk AC3).
  printf '%s\n' "$route" | grep -qF 'redirect_uri=https://llama.$.Values.domain/ui/' \
    || fail "c3 (AC3): the llama route ssoRedirectPath moved — only target changes; the SSO redirect stays byte-unchanged"
  printf '%s\n' "$route" | grep -qF 'loginSubDomain: "login"' \
    || fail "c3 (AC3): loginSubDomain moved — the middleware posture stays byte-intact"
  printf '%s\n' "$route" | grep -qF 'middlewares: "kube-system-crowdsec@kubernetescrd,user-allowlist-remote@file"' \
    || fail "c3 (AC3): the route middlewares line moved"
  printf '%s\n' "$route" | grep -qF '"user-allowlist@file"' \
    || fail "c3 (AC3): the ingressRoute.middleswares list moved (crowdsec + user-allowlist@file stay)"
  # no llama-moe route key remains in proxy-local / host enablement in proxy-remote
  grep -qE '^[[:space:]]+llama-moe:' "$PL_VALS" \
    && fail "c3 (AC3/Q7): the proxy-local llama-moe route block survived — its external-dns-following host ceases to exist; a hub route to a name nobody serves is the stranded shape the collapse prunes"
  grep -qE '^[[:space:]]+llama-moe:' "$PR_VALS" \
    && fail "c3 (AC3/Q7): proxy-remote still enables the llama-moe host"
  awk '/^    llama:/{f=1;next} f&&/^    [a-z0-9-]+:/{exit} f' "$PR_VALS" | grep -q "enabled: true" \
    || fail "c3 (AC3): proxy-remote's llama host enablement vanished — collapse means ONE public host, not zero"
  # Falsifier (i): plant target: gpu-ai into a temp copy — the flip arm reddenes.
  probe=$(mktemp -d)
  awk '/^    llama:/{inblk=1} inblk&&/^    cluster:/{inblk=0} {if(inblk && $0 ~ /^[[:space:]]+target: gpu[[:space:]]*$/) print "      target: gpu-ai"; else print}' "$PL_VALS" > "$probe/pl.yaml"
  if printf '%s\n' "$(route_block "$probe/pl.yaml")" | grep -qE '^[[:space:]]+target:[[:space:]]+gpu[[:space:]]*$'; then
    rm -rf "$probe"
    fail "c3 teeth: a planted target: gpu-ai still passed the flip arm — the AC3 target check is text-blind"
  fi
  rm -rf "$probe"
  ok "c3: proxy-local llama routes to gpu with SSO/login/middleware lines byte-intact and no llama-moe route; proxy-remote keeps llama, drops llama-moe; the planted reversion reddens (AC3)"
fi

# --- c4: the ServersTransport reference lands on gpu's public llama route (AC4) --
if want c4; then
  if require_helm c4; then
    gpu_raw=$(helm template gpu "$GPU_UMB" --set "domain=$DOMAIN" --set clusterName=gpu 2>&1) \
      || fail "c4: gpu umbrella render failed (fresh-tree dep: helm dependency update $GPU_UMB)"
    grep -q 'default-llama-timeouts@kubernetescrd' <<<"$gpu_raw" \
      || fail "c4 (AC4): no default-llama-timeouts ServersTransport reference anywhere in the gpu render — check generic-ingress.yaml still carries the annotation and servicestransport-llama.yaml renders"
    # Per-DOCUMENT arm: the object publishing the PUBLIC llama host (not the
    # cluster-internal one) must itself reference the transport.
    DOC="$DOMAIN" python3 - "$GPU_UMB" <<'PPY' || fail "c4 (AC4): gpu's PUBLIC llama route document does not reference default-llama-timeouts@kubernetescrd — SSE/response-buffering posture would silently regress at cutover"
import os, re, subprocess, sys
umb = sys.argv[1]
domain = os.environ["DOC"]
raw = subprocess.run(["helm", "template", "gpu", umb, "--set", f"domain={domain}",
                      "--set", "clusterName=gpu"], capture_output=True, text=True, timeout=300).stdout
pub = [d for d in raw.split("\n---\n")
       if re.search(r"host:\s*llama\." + re.escape(domain) + r"\s*$", d, re.M)]
if not pub:
    print("NO-PUBLIC-LLAMA-DOC: gpu renders no public llama." + domain + " route document (serviceName flip pending; c1 names the host arm)")
    sys.exit(1)
if not any("default-llama-timeouts@kubernetescrd" in d for d in pub):
    sys.exit(1)
sys.exit(0)
PPY
    ok "c4: the gpu public llama route document references default-llama-timeouts@kubernetescrd (response buffering off — long generations must not stall; AC4)"
  fi
fi

# --- c5: secrets parity — the flip ships no new secrets (AC5) --------------------
if want c5; then
  python3 - "$GPU_VALS" "$CV_GPU" <<'PY' || fail "c5 (AC5): the gpu placeholder↔custom-values 1:1 law broke, or the relocation/cutover smuggled a secret surface"
import sys, yaml
vals = yaml.safe_load(open(sys.argv[1])) or {}
cv = yaml.safe_load(open(sys.argv[2])) or {}
errs = []
bw = vals.get("bitwardenIds") or {}
cv_bw = cv.get("bitwardenIds") or {}
for key, val in bw.items():
    if isinstance(val, str) and val.strip() == "OVERRIDE_VIA_CUSTOM_VALUES":
        if key not in cv_bw:
            errs.append(f"placeholder bitwardenIds.{key} has NO twin in custom-values/gpu/prod-values.yaml (1:1 law)")
# Cutover/relocation rule (C02 D8 + C03): llama-swap gains NO hf-token on gpu.
swap_cv = cv.get("llama-swap") or {}
if "hf-token" in (swap_cv.get("bitwardenIds") or {}):
    errs.append("custom-values/gpu gained llama-swap.bitwardenIds.hf-token — relocated packs are ungated (D8); the ADD has no placeholder to twin")
if "hf-token" in str(vals.get("llama-swap") or {}):
    errs.append("services/gpu llama-swap names hf-token/bitwardenIds — no secret surface on the relocated lanes")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  # Render-side SHAPE bar, corrected in the validation round (2026-11-29): a raw
  # `helm template` legitimately CARRIES the OVERRIDE_VIA_CUSTOM_VALUES
  # placeholders — substitution happens when ArgoCD merges the custom-values
  # valueFiles at deploy time (the plan's own Commands filters them with
  # `grep -v OVERRIDE_`). Absence-at-render was the wrong SITE for the 1:1 law
  # (the values-level python arm above IS the law). What the render must prove
  # is SHAPE hygiene: every sentinel line renders as a whole key value — a
  # half-substituted or smuggled sentinel means a template stopped carrying the
  # placeholder cleanly.
  if command -v helm >/dev/null 2>&1; then
    g=$(helm template gpu "$GPU_UMB" --set "domain=$DOMAIN" --set clusterName=gpu 2>/dev/null | grep -v '^\s*#' || true)
    # Invariant: every sentinel occurrence is preceded on its line by its
    # owning key separator (": OVERRIDE..." / "\":\"OVERRIDE..." in the merged
    # valuesObject JSON). A sentinel NOT after a colon means a template emitted
    # the word in a value-less position — the shape that renders a broken
    # ExternalSecret regardless of twins.
    leak=$(grep -n 'OVERRIDE_VIA_CUSTOM_VALUES' <<<"$g" | grep -vE '[:][[:space:]]*["'"'"']?OVERRIDE_VIA_CUSTOM_VALUES' || true)
    [ -z "$leak" ] || fail "c5 (AC5): a sentinel renders in a malformed position (not a whole key value) — template/placeholder shape drift, fix at the template:
$leak"
    n_sent=$(grep -c 'OVERRIDE_VIA_CUSTOM_VALUES' <<<"$g" || true)
    ok "c5: gpu placeholders all have custom-values twins, no hf-token surface, and the $n_sent render sentinels sit in well-formed placeholder positions (substitution is deploy-time; the 1:1 law is the values-level arm — AC5 trio parity)"
  else
    ok "c5: placeholder 1:1 + no hf-token grep green (render shape leg skipped LOUDLY — helm absent)"
  fi
fi

printf 'PASS: cf-160 llama cutover contract checks (%d ok)\n' "$checks"
