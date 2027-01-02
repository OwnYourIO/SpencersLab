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
  # llama-moe block stays byte-intact (chunk AC3). The redirect_uri
  # preservation grep retired with the inert ssoRedirectPath leg AD-538 C03
  # deleted from the hub route block (the manual chain pair wins both
  # ladder sites) — the cf-160 retirement idiom, 2026-12-31.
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

# --- c4: llama timeout/transport protection survives the cutover (AC4) ---------
# Validation round 3 (2026-11-28, coord ruling; same class as the c5 correction):
# the old arm was dead in BOTH directions — generic-ingress hosts render QUOTED
# (`- host: "llama.spencerslab.com"`, so the unquoted regex matched nothing),
# and its premise was wrong: the umbrella template carries the serverstransport
# annotation ONLY on the cluster-scoped hop documents — gpu-ai historically
# identical (its own values comment: "the umbrella's servicestransport-llama
# .yaml stays consumed through the cluster-hop document's serverstransport
# annotation — no orphan"). No public doc ever carried it and the umbrellas
# render networking Ingress, not IngressRoutes. AC4's TRUE intent — long-
# generation timeout protection verifiably intact after the cutover — lives on
# three real surfaces:
#   (i)   gpu cluster-scoped llama hop doc (quoted host llama.gpu.<domain>)
#         carries default-llama-timeouts@kubernetescrd AND the
#         ServersTransport/llama-timeouts object renders;
#   (ii)  the hub llama Ingress (proxy-local) keeps its middleware wiring
#         (crowdsec + user-allowlist-remote@file) AND its ExternalName now
#         points at the GPU apex — the apex re-point is the arm that reddens
#         pre-C03 (pinned rev e11e0d6196c8: target gpu-ai -> gpu-ai.<domain>);
#   (iii) deliberately NO claim about the un-annotated public doc (it was
#         never a kind; asserting it would be the fleet-posture change the
#         coord sent back as out-of-scope).
# Teeth: the PINNED pre-move copy of the proxy-local values (e11e0d6196c8, RAD_PRE_REV-
# overridable) must redden HUB-NOT-FLIPPED; a temp chart copy with the hub llama route's
# redden HUB-MIDDLEWARE-LOST.
c4_hub_check() {  # $1 = proxy-local chart dir (rendered standalone)
  local raw pub hop en
  if ! raw=$(helm template proxy-local "$1" --set "domain=$DOMAIN" --set clusterName=proxy-local 2>&1); then
    printf 'RENDER-FAIL proxy-local: %s\n' "$(printf '%s' "$raw" | head -1)" >&2
    return 1
  fi
  hop=$(printf '%s\n' "$raw" | awk '/name: "llama-ingress"/{f=1} f&&/^---/{exit} f')
  en=$(printf '%s\n' "$raw" | awk '/name: "llama-service"/{f=1} f&&/^---/{exit} f')
  if ! grep -q "externalName: \"gpu\.$DOMAIN\"" <<<"$en"; then
    printf 'HUB-NOT-FLIPPED: the hub llama-service ExternalName is not gpu.%s — the route still chains to another apex (target flip pending)\n' "$DOMAIN" >&2
    return 1
  fi
  if ! grep -q 'traefik.ingress.kubernetes.io/router.middlewares: kube-system-crowdsec@kubernetescrd,user-allowlist-remote@file' <<<"$hop"; then
    printf 'HUB-MIDDLEWARE-LOST: the hub llama Ingress lost its middleware wiring (crowdsec + user-allowlist-remote@file) — the cutover must not strip the protection chain\n' >&2
    return 1
  fi
  return 0
}
if want c4; then
  if require_helm c4; then
    gpu_raw=$(helm template gpu "$GPU_UMB" --set "domain=$DOMAIN" --set clusterName=gpu 2>&1) \
      || fail "c4: gpu umbrella render failed (fresh-tree dep: helm dependency update $GPU_UMB)"
    gpu_render_file=$(mktemp /tmp/opencode/llama-cutover-gpu-render.XXXXXX)
    printf '%s\n' "$gpu_raw" > "$gpu_render_file"
    i_gpu=$(python3 - "$gpu_render_file" <<'PPY'
import re, sys
raw = open(sys.argv[1]).read()
docs = raw.split("\n---\n")
hop = [d for d in docs if re.search(r'host:\s*["\x27]?llama\.gpu\.', d)]
if not hop:
    print("GPU-HOP-DOC: no cluster-scoped llama.gpu.* document in the gpu render")
elif not any("default-llama-timeouts@kubernetescrd" in d for d in hop):
    print("GPU-HOP-TRANSPORT: the llama cluster-hop document lacks the default-llama-timeouts@kubernetescrd annotation — the timeout envelope keeps long generations off reset")
elif not re.search(r"kind: ServersTransport[\s\S]{0,200}name: llama-timeouts", raw):
    print("GPU-TRANSPORT-OBJ: the ServersTransport llama-timeouts object is not rendering — the annotation would reference a missing transport")
else:
    print("gpu-hop-arm-ok")
PPY
)
    rm -f "$gpu_render_file"
    [ "$i_gpu" = "gpu-hop-arm-ok" ] || fail "c4 (AC4-i): gpu cluster-hop transport arm failed: $i_gpu"
    c4_hub_check "services/proxy-local/prod" || fail "c4 (AC4-ii): the hub llama route does not survive the cutover shape (reason above)"
    # Teeth 1: the pinned pre-C03 proxy-local values (PREREV) must redden HUB-NOT-FLIPPED.
    # Same round-3 lesson as relocation p8: before-states never ride HEAD — once
    # C03 commits, a HEAD copy flips to post-state and the tooth goes vacuous.
    # Fixed rev: the branch mint (target: gpu-ai there), RAD_PRE_REV-overridable.
    tdir=$(mktemp -d)
    PREREV="${RAD_PRE_REV:-e11e0d6196c8}"
    cp -r "services/proxy-local/prod" "$tdir/hub-head"
    git show "$PREREV:services/proxy-local/prod/values.yaml" > "$tdir/hub-head/values.yaml"
    [ -s "$tdir/hub-head/values.yaml" ] \
      || fail "c4 teeth harness: empty before-state copy at $PREREV"
    rc=0; diag=$(c4_hub_check "$tdir/hub-head" 2>&1) || rc=$?
    [ "$rc" -ne 0 ] || { rm -rf "$tdir"; fail "c4 teeth: the pinned pre-C03 hub values (PREREV) passed the flip arm — the AC4 target check is dead"; }
    printf '%s' "$diag" | grep -q 'HUB-NOT-FLIPPED' \
      || { rm -rf "$tdir"; fail "c4 teeth: the pinned-rev copy reddened for the wrong reason: $diag"; }
    # Teeth 2: strip the hub llama route's middlewares line -> HUB-MIDDLEWARE-LOST.
    cp "services/proxy-local/prod/values.yaml" "$tdir/pl.yaml"
    python3 - "$tdir/pl.yaml" <<'PPY'
import sys, re
p = sys.argv[1]
text = open(p).read()
m = re.search(r"^    llama:\n(?:.*\n)*?(?=^    [a-z0-9-]+:)", text, re.M)
assert m and "user-allowlist-remote@file" in m.group(0), "teeth setup: no llama route middlewares line found"
out = m.group(0).replace('      middlewares: "kube-system-crowdsec@kubernetescrd,user-allowlist-remote@file"\n', "")
open(p, "w").write(text[: m.start()] + out + text[m.end():])
PPY
    cp -r "services/proxy-local/prod" "$tdir/hub-plant"
    cp "$tdir/pl.yaml" "$tdir/hub-plant/values.yaml"
    rc=0; diag=$(c4_hub_check "$tdir/hub-plant" 2>&1) || rc=$?
    [ "$rc" -ne 0 ] || { rm -rf "$tdir"; fail "c4 teeth: a hub route with its middlewares line removed still passed — the wiring arm is an always-pass"; }
    printf '%s' "$diag" | grep -q 'HUB-MIDDLEWARE-LOST' \
      || { rm -rf "$tdir"; fail "c4 teeth: the middleware plant reddened for the wrong reason: $diag"; }
    rm -rf "$tdir"
    ok "c4: gpu cluster-hop doc carries default-llama-timeouts (quoted-host detection) with the ServersTransport object rendering, and the hub llama route keeps its middleware wiring while re-pointed to the gpu apex; the pinned pre-move copy reddened HUB-NOT-FLIPPED and the middleware plant reddened HUB-MIDDLEWARE-LOST (AC4, coord ruling — no public-doc claim)"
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
  # Render-side SHAPE bar, corrected in the validation round (2026-11-28): a raw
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
