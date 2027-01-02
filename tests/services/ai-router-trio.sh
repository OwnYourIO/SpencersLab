#!/usr/bin/env bash
# cf-179 C03 — ai-router service-trio + proxy-local leg (chunks/C03.md Tests).
# AM-17 owner-review rename note: the chart/release identity is LITELLM
# (charts/litellm, seat Application+Service gpu-litellm, per-app twin home
# litellm.bitwardenIds) while the PUBLIC ingress name ai-router and the host
# ai-router.spencerslab.com are UNCHANGED — that public-identity continuity is
# why this file's NAME (ai-router-trio.sh) and its c3 hub checks stay as they
# are: the trio's subject is the ai-router HOST, and the test inventory paths
# (STATE/plan/runbook citations) keep zero churn.
# NEW seats only: the gpu charts: key, the gpu ingress subdomain block
# (public ai-router.<domain> + clusterBase hop, port 4000, inherited 2 h
# ServerTransport on the hop doc), the proxy-local hub entry (API-only, NO
# SSO), and the custom-values UUID leg — while every pre-existing consumer
# surface is provably byte-unchanged (D14 "merging changes nothing", trio
# level; the fleet-wide proof is tests/services/ai-router-contract.sh).
#
# Falsifier trio per the chunk: plant `service: gpu-llama-swap` on the new
# ingress entry -> red; plant an `ssoRedirectPath` on the hub entry -> red;
# drop the UUID leg -> red.
#
# BEFORE-STATE FINGERPRINTS — captured by the agent-test session 2026-12-09
# on the pre-chunk tree (HEAD-sourced before-states are the llama-cutover c4
# round-3 trap: once C03 commits, a HEAD copy flips to post-state and the
# tooth goes vacuous; these constants move only via the test session):
#   gpu umbrella host/service pairs (16 pairs D37 era, "host\tsvc:port"
#   sorted, ai-router primary excluded — alias era note at the constant):
#     204e5e77b5cb141b3c9d4b9e56bea355a11a4dac73dad1f869de5a7296fbc8df
#   gpu charts: sorted key list (27 keys, JSON):
#     bfc30e2dbbd28b247d354908534cf734d57b375f05d311e36f5ea324f5b09443
#     (cf-255 re-freeze 2026-12-12: the Swift PAIR's two roster keys
#      radiance-swift + radiance-swift-tp2 join the base — 25 -> 27 keys, the
#      count the owner named; the pre-cf-255 25-key era pinned dd882bc2…, which
#      the AM-15 re-freeze had itself inherited from the AM-17 rename era. The
#      "exactly the ruled key set" law is unchanged: the base hash now pins the
#      post-cf-255 set, and any further add/remove reddens against it.)
#     (AM-15 era re-freeze 2026-12-10: the owner-ruled cf-179 rebase onto
#      origin/main c31bcd99b rode main #213's ninth seat radiance-q435-tp2
#      into this base — the pre-rebase 24-key era pinned
#      d7a62f381bfce30ccabf91d0decec561df6feb64bc0f055c4a345d1d527f69e7.
#      The "exactly ONE key" law is unchanged: radiance-q435-tp2 now rides
#      the BASE; cf-179 mirrored the lane in the router config at 6ea268ccb.
#      AM-17 owner-review rename (0c9e94a24): the ticket-added key SWAPPED
#      identity ai-router->litellm, so the 25-key minus-added set is
#      byte-identical and this hash SURVIVES the rename unchanged — the
#      exclusion key in the checker moved with it.)
#   services/gpu-ai/prod/values.yaml (whole file):
#     5024095adacd1cc8b7b309fa121a82059e7b694ca47158458dfc30d53eaca847
#   gpu `llama:` ingress block / proxy-local `llama:` hub block: the
#     LLAMA_*_SHA constants below (extractor: key line + following >=5-space
#     lines, recompute via the embedded python to reproduce).
#
# Run from the repo root:
#   bash tests/services/ai-router-trio.sh           # c1..c5
#   bash tests/services/ai-router-trio.sh c1 c4     # subset
set -euo pipefail
export PATH=$HOME/.local/bin:$PATH

cd "$(git rev-parse --show-toplevel)"

GPU_UMB="services/gpu/prod"
GPU_VALS="$GPU_UMB/values.yaml"
PL_VALS="services/proxy-local/prod/values.yaml"
AI_VALS="services/gpu-ai/prod/values.yaml"
CV_GPU="custom-values/gpu/prod-values.yaml"
AI_CHART="charts/litellm"
DOMAIN="spencerslab.com"

# 16-pair D37-era census (all ingress host/service pairs MINUS the ai-router
# primary, which c1 grades semantically; the litellm alias pair is INCLUDED by
# the owner ruling, so its removal/move reddens PRE-DRIFT — re-frozen by the
# test session at e80d95cd7, AM-21; the 14-pair pre-D37 era pinned
# 74ed1e37d813d1f5266ada883de5b4ffaaa8cea0c5b7bf059054625827587bc2).
PRE_HOSTPAIRS_SHA=a59b7828e721e305a3a4e6d78d3c2d1ffa4762545a1523a1ff79b1b496ef380b  # AD-437 C22 re-freeze (2026-12-22): 22-pair census — the pre-AD-437 hash predates the warpgate/cluster seats; this pins the shipped set
# cf-255 re-freeze 2026-12-12: 25 -> 27 keys (the Swift PAIR's radiance-swift +
# radiance-swift-tp2 roster keys join the base — the count the owner named). The
# pre-cf-255 25-key value dd882bc24693689e43a815c849d4971eef7d6da7ab67ba5071b939ad1e47f185
# is kept above as the era record; the constant now pins the post-cf-255 set.
# [AD-519 re-freeze (2026-12-27): the spellbreak lane's roster key
# radiance-glimmer-spellbreak-tp2 joins the set (33 keys minus litellm); the
# pre-AD-519 drift from the ROUND 6 value is folded into this pin.]
PRE_CHARTKEYS_SHA=0036038a5dccec6fb505512ea225c67de4ef87335ff481e73a264c549b696cc1
PRE_GPUAI_SHA=0516cfa7f49659f5846a80196d993e272d34113dcb9dd4b2d42a47e1c51d7977  # AD-437 C22 re-freeze (2026-12-22): C04 all-peers-out emptied the gpu-ai peers map
PRE_GPU_LLAMA_BLOCK_SHA=f62a04ad99434dbbbf9c7b7303ee6a7a8c6b434b0018a34b41f724a5d2b9e62e
PRE_PL_LLAMA_BLOCK_SHA=97bce1c6c255025e53430c0ca446a5b48c1a110dec8934ead6be981778cbf7ad  # AD-538 C03 re-pin (2026-12-31): the inert ssoRedirectPath deletion moved the hub llama block; recomputed via the suite's own extractor — pre-hygiene era record 82573a51e758d7f1744deadaddab81e54dcb87f76511b3792f6c0de224decae0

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

require_helm() {
  command -v helm >/dev/null 2>&1 \
    || { printf 'skip: %s needs helm (export PATH=$HOME/.local/bin:$PATH)\n' "$1" >&2; return 1; }
}

WORK=$(mktemp -d /tmp/opencode/ai-router-trio.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- checker scripts (each: prints reasons, exit 1 on any) ----------------------
cat >"$WORK/check_hosts.py" <<'PY'
import sys, yaml, hashlib
raw, pre_sha, domain = sys.argv[1:4]
pairs, ai, lt = set(), {}, {}
for d in yaml.safe_load_all(open(raw)):
    if not d or d.get('kind') != 'Ingress':
        continue
    name = d.get('metadata', {}).get('name', '')
    ann = (d.get('metadata') or {}).get('annotations') or {}
    for r in (d.get('spec', {}).get('rules') or []):
        h = r.get('host', '')
        for p in (r.get('http', {}).get('paths') or []):
            s = p.get('backend', {}).get('service', {})
            pair = f"{h}\t{s.get('name')}:{s.get('port', {}).get('number')}"
            if h.startswith('ai-router.'):
                ai.setdefault(h, []).append((pair, name, ann))
            else:
                pairs.add(pair)
            if h.startswith('litellm.'):
                lt.setdefault(h, []).append((pair, name, ann))
got = hashlib.sha256("\n".join(sorted(pairs)).encode()).hexdigest()
errs = []
if got != pre_sha:
    errs.append(f"PRE-DRIFT: host/service pairs hash {got[:12]}... != recorded {pre_sha[:12]}... — every host outside the ai-router primary (the 16-pair D37-era census, the litellm alias PAIRS INCLUDED by the owner ruling) must be byte-identical (AC1 diff arm; an unannounced alias removal/move reddens HERE)")
want_pairs = {f"ai-router.{domain}\tgpu-litellm:4000", f"ai-router.gpu.{domain}\tgpu-litellm:4000"}
have = {p for v in ai.values() for (p, _, _) in v}
if not ai:
    errs.append("AIROUTER-ABSENT: no ai-router.* ingress hosts render (C03 not landed)")
elif have != want_pairs:
    errs.append(f"AIROUTER-SERVICE: ai-router pairs are {sorted(have)}, want {sorted(want_pairs)} — service: must resolve to gpu-litellm, port 4000 (naming law; AM-17 rename moved the backend, the ai-router HOST stays)")
else:
    for h, entries in ai.items():
        for (_pair, name, ann) in entries:
            if not h.startswith('ai-router.'):
                continue
            if h == f"ai-router.gpu.{domain}" and "default-llama-timeouts@kubernetescrd" not in str(ann.get("traefik.ingress.kubernetes.io/service.serverstransport", "")):
                errs.append(f"AIROUTER-TRANSPORT: hop doc {name} lacks the inherited 2h ServerTransport annotation (generic-ingress.yaml carries it on the cluster-scoped doc)")
want_lt = {f"litellm.{domain}\tgpu-litellm:4000", f"litellm.gpu.{domain}\tgpu-litellm:4000"}
have_lt = {p for v in lt.values() for (p, _, _) in v}
if not lt:
    errs.append("LITELLM-ABSENT: no litellm.* ingress hosts render (D37 alias pair, owner ruling e80d95cd7)")
elif have_lt != want_lt:
    errs.append(f"LITELLM-SERVICE: litellm alias pairs are {sorted(have_lt)}, want {sorted(want_lt)} — the alias is an EQUAL twin of ai-router onto gpu-litellm:4000 (D37: no redirects, one service)")
else:
    for h, entries in lt.items():
        for (_pair, name, ann) in entries:
            if h == f"litellm.gpu.{domain}" and "default-llama-timeouts@kubernetescrd" not in str(ann.get("traefik.ingress.kubernetes.io/service.serverstransport", "")):
                errs.append(f"LITELLM-TRANSPORT: alias hop doc {name} lacks the inherited 2h ServerTransport (byte-shape twin of the ai-router hop, D37)")
print(";".join(errs) if errs else "hosts-ok")
sys.exit(1 if errs else 0)
PY

cat >"$WORK/check_hub.py" <<'PY'
import sys, re, hashlib
path, pre_block_sha = sys.argv[1:3]
text = open(path).read()
def block(key):
    m = re.search(rf"^    {re.escape(key)}:\n(?:[ ]{{5,}}.*\n)*", text, re.M)
    return m.group(0) if m else None
errs = []
hub = block("ai-router")
if hub is None:
    errs.append("AIROUTER-ABSENT: no ai-router hub block (C03 not landed)")
else:
    if not re.search(r"^[ \t]+target:[ \t]+gpu[ \t]*$", hub, re.M):
        errs.append("hub ai-router target is not exactly gpu (cluster apex; external-dns follows)")
    if "kube-system-crowdsec@kubernetescrd" not in hub:
        errs.append("hub ai-router lost the crowdsec middleware (security shape mirrors llama)")
    if "user-allowlist-remote@file" not in hub:
        errs.append("hub ai-router lost user-allowlist-remote@file")
    if "user-allowlist@file" not in hub:
        errs.append("hub ai-router ingressRoute.middlewares lacks user-allowlist@file")
    if "ssoRedirectPath" in hub or "loginSubDomain" in hub:
        errs.append("HUB-SSO: hub ai-router carries SSO lines — API-only host, no ssoRedirectPath/loginSubDomain (D14)")
ab = block("litellm")
if ab is None:
    errs.append("HUB-ALIAS-ABSENT: no litellm hub block (D37 alias, owner ruling e80d95cd7 — equal alias of gpu-litellm)")
else:
    if not re.search(r"^[ \t]+target:[ \t]+gpu[ \t]*$", ab, re.M):
        errs.append("hub litellm target is not exactly gpu (cluster apex; external-dns follows — alias twin law)")
    if "kube-system-crowdsec@kubernetescrd" not in ab:
        errs.append("hub litellm lost the crowdsec middleware (byte-shape twin of the ai-router security shape, D37)")
    if "user-allowlist-remote@file" not in ab:
        errs.append("hub litellm lost user-allowlist-remote@file")
    if "user-allowlist@file" not in ab:
        errs.append("hub litellm ingressRoute.middlewares lacks user-allowlist@file")
    if "ssoRedirectPath" in ab or "loginSubDomain" in ab:
        errs.append("HUB-SSO-ALIAS: hub litellm carries SSO lines — API-only alias host, twin of the ai-router posture (D37)")
lb = block("llama")
if lb is None:
    errs.append("the llama hub block vanished (read-and-leave)")
elif hashlib.sha256(lb.encode()).hexdigest() != pre_block_sha:
    errs.append("the llama hub block is NOT byte-unchanged (AC4: do NOT touch it)")
print(";".join(errs) if errs else "hub-ok")
sys.exit(1 if errs else 0)
PY

# c4 sentinel<->UUID 1:1 checker (D24: both UUID homes accepted — see the
# D24 note inside for the delivery-lane evidence trail).
cat >"$WORK/check_sentinel.py" <<'PY'
import sys, re, yaml
from pathlib import Path
chart, cvpath = sys.argv[1:3]
errs = []
cv = yaml.safe_load(open(cvpath)) or {}
vals_path = Path(chart) / "values.yaml"
if not vals_path.is_file():
    errs.append("SENTINEL-ABSENT: charts/litellm/values.yaml missing (C01 landed as charts/ai-router, AM-17 rename era)")
else:
    vals = yaml.safe_load(vals_path.read_text()) or {}
    sent = (vals.get("bitwardenIds") or {}).get("litellm")
    if sent != "OVERRIDE_VIA_CUSTOM_VALUES":
        errs.append(f"chart sentinel is {sent!r}, want exactly OVERRIDE_VIA_CUSTOM_VALUES")
# D24 (coord ruling; C03 dev 246ea7182 /tmp delivery-path experiment): the
# release picks up values ONLY via the per-app litellm.bitwardenIds block
# (appset element-values lane, searxng precedent; AM-17 rename: the block key
# followed the charts key ai-router->litellm); the top-level bitwardenIds
# map is the sentinel-pairing home the trio law has always checked. Both forms
# are accepted 1:1 homes — at least one carries the UUID, or the documented
# pending posture (commented line) stands on either.
uuid_re = re.compile(r"^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$")
top = (cv.get("bitwardenIds") or {}).get("litellm")
per = ((cv.get("litellm") or {}).get("bitwardenIds") or {}).get("litellm")
for home, leg in (("bitwardenIds.litellm", top), ("litellm.bitwardenIds.litellm", per)):
    if leg is not None and not uuid_re.match(str(leg)):
        errs.append(f"{home} {str(leg)[:12]!r}... is not a Bitwarden UUID — no secret values in git (only the item id)")
# C03 review M3: both D24 homes live at once only until T1 retires the
# top-level pairing leg; a divergent pair would deliver the per-app value
# while the trio law graded the other — silently two different items.
if top is not None and per is not None and str(top) != str(per):
    errs.append(f"D24-LEG-DIVERGENCE: bitwardenIds.litellm {str(top)[:8]}... != litellm.bitwardenIds.litellm {str(per)[:8]}... — the two homes must carry the same UUID")
raw = open(cvpath).read()
pending = re.search(r"^[ \t]*#[ \t]*litellm:.*OQ-2 UUID pending", raw, re.M)
if top is None and per is None and not pending:
    errs.append("UUID-LEG-MISSING: custom-values/gpu carries no litellm UUID leg at EITHER D24 home "
                "(top-level bitwardenIds: OR per-app litellm.bitwardenIds:, AM-17 key rename) and no documented "
                "'OQ-2 UUID pending' commented posture")
print(";".join(errs) if errs else "sentinel-ok")
sys.exit(1 if errs else 0)
PY

render_umbrella() {  # <chart-dir> <outfile>
  helm template gpu "$1" --set "domain=$DOMAIN" --set clusterName=gpu >"$2" 2>"$2.err" \
    || { head -1 "$2.err" >&2; return 1; }
}

# --- c1: new-host renders + the byte-identity diff arm (AC1) --------------------
if want c1; then
  if require_helm c1; then
    render_umbrella "$GPU_UMB" "$WORK/gpu.yaml" \
      || fail "c1: the gpu umbrella render failed — fresh tree: helm dependency update $GPU_UMB"
    out=$(python3 "$WORK/check_hosts.py" "$WORK/gpu.yaml" "$PRE_HOSTPAIRS_SHA" "$DOMAIN" 2>&1) \
      || fail "c1 (AC1): $out"
    awk '/kind: ServersTransport/{f=1} f&&/name: llama-timeouts/{print; exit}' "$WORK/gpu.yaml" | grep -q llama-timeouts \
      || fail "c1 (AC1): the ServersTransport llama-timeouts object does not render — the annotation would reference a missing transport (llama-cutover c4 precedent)"
    # Teeth: plant service: gpu-llama-swap on the landed NEW entry.
    cp -r "$GPU_UMB" "$WORK/gpu-plant"
    python3 - "$WORK/gpu-plant/values.yaml" <<'PY' || fail "c1 teeth harness: no ai-router ingress block to plant into (the main arm above is already red — C03 pending)"
import re, sys
p = sys.argv[1]
t = open(p).read()
m = re.search(r"^    ai-router:\n(?:[ ]{5,}.*\n)*", t, re.M)
assert m and "service: gpu-litellm" in m.group(0), "no service: gpu-litellm line in the ai-router block"
open(p, "w").write(t[: m.start()] + m.group(0).replace("service: gpu-litellm", "service: gpu-llama-swap") + t[m.end():])
PY
    render_umbrella "$WORK/gpu-plant" "$WORK/gpu-plant-render.yaml" \
      || fail "c1 teeth harness: the planted umbrella copy failed to render"
    diag=$(python3 "$WORK/check_hosts.py" "$WORK/gpu-plant-render.yaml" "$PRE_HOSTPAIRS_SHA" "$DOMAIN" 2>&1) \
      && fail "c1 teeth: a planted service: gpu-llama-swap still passed — the AC1 service arm is an always-pass"
    printf '%s' "$diag" | grep -q AIROUTER-SERVICE \
      || fail "c1 teeth: the plant reddened for the wrong reason: $diag"
    # AM-21 D37 teeth, direction 1: swap the ALIAS service — the alias pair is
    # IN the census and the semantic arm grades it, so both must bite.
    cp -r "$GPU_UMB" "$WORK/gpu-plant2"
    python3 - "$WORK/gpu-plant2/values.yaml" <<'PY' || fail "c1 teeth harness: no litellm alias ingress block to plant into (the main arm above is already red — D37 not landed)"
import re, sys
p = sys.argv[1]
t = open(p).read()
m = re.search(r"^    litellm:\n(?:[ ]{5,}.*\n)*", t, re.M)
assert m and "service: gpu-litellm" in m.group(0), "no service: gpu-litellm line in the litellm alias block"
open(p, "w").write(t[: m.start()] + m.group(0).replace("service: gpu-litellm", "service: gpu-llama-swap") + t[m.end():])
PY
    render_umbrella "$WORK/gpu-plant2" "$WORK/gpu-plant2-render.yaml" \
      || fail "c1 teeth harness: the planted alias copy failed to render"
    diag=$(python3 "$WORK/check_hosts.py" "$WORK/gpu-plant2-render.yaml" "$PRE_HOSTPAIRS_SHA" "$DOMAIN" 2>&1) \
      && fail "c1 teeth: a planted alias service swap still passed — the D37 alias arm is an always-pass"
    printf '%s' "$diag" | grep -q LITELLM-SERVICE \
      || fail "c1 teeth: the alias plant reddened for the wrong reason: $diag"
    # AM-21 D37 teeth, direction 2 (the TEACHING one): an UNPLANNED new host pair —
    # never announced by any ruling — must redden the census, proving the re-pin
    # did not soften the pre-chunk-preservation tooth.
    cp -r "$GPU_UMB" "$WORK/gpu-plant3"
    python3 - "$WORK/gpu-plant3/values.yaml" <<'PY' || fail "c1 teeth harness: could not plant the unplanned host block"
import re, sys
p = sys.argv[1]
t = open(p).read()
m = re.search(r"^    litellm:\n(?:[ ]{5,}.*\n)*", t, re.M)
assert m, "no litellm block to plant beside"
plant = ("    am21-unplanned:\n"
         "      clusterBase: true\n"
         "      serviceName: am21-unplanned\n"
         "      service: gpu-litellm\n"
         "      port: 4000\n")
open(p, "w").write(t[: m.start()] + plant + t[m.start():])
PY
    render_umbrella "$WORK/gpu-plant3" "$WORK/gpu-plant3-render.yaml" \
      || fail "c1 teeth harness: the unplanned-pair copy failed to render"
    diag=$(python3 "$WORK/check_hosts.py" "$WORK/gpu-plant3-render.yaml" "$PRE_HOSTPAIRS_SHA" "$DOMAIN" 2>&1) \
      && fail "c1 teeth: an UNANNOUNCED extra host pair passed the census — the 16-pair re-pin bought an always-pass"
    printf '%s' "$diag" | grep -q PRE-DRIFT \
      || fail "c1 teeth: the unplanned-pair plant reddened for the wrong reason: $diag"
    ok "c1 teeth: planted primary-swap reddens AIROUTER-SERVICE, planted alias-swap reddens LITELLM-SERVICE, and an UNANNOUNCED extra host pair reddens PRE-DRIFT — the D37 16-pair census keeps its teeth for unannounced moves"
    ok "c1: ai-router.$DOMAIN + ai-router.gpu.$DOMAIN render on gpu-litellm:4000, the D37 alias pair litellm.$DOMAIN + litellm.gpu.$DOMAIN renders on the SAME gpu-litellm:4000 with its hop ServerTransport, the llama-timeouts object exists, and every host/service pair outside the ai-router primary is byte-identical to the 16-pair D37-era census (the alias INCLUDED by owner ruling); the three plants reddened (AC1, D37)"
  fi
fi

# --- c2: charts: key + base appset Application (AC3) -----------------------------
if want c2; then
  python3 - "$GPU_VALS" "$PRE_CHARTKEYS_SHA" <<'PY' || fail "c2 (AC3): the gpu charts: block does not carry the ruled shape (reason above)"
import sys, yaml, hashlib, json
vals, pre_sha = sys.argv[1:3]
charts = (yaml.safe_load(open(vals)) or {}).get("charts") or {}
keys = sorted(charts)
# AM-17 rename era: the ticket-added key is litellm (was ai-router; the key
# SWAPPED identity, the 25-key base set is byte-identical, so the frozen
# dd882bc2 hash below is unchanged by the rename — the exclusion key moved).
# [cf-255 re-freeze 2026-12-12, dated: the base grew 25 -> 27 keys (the Swift
# PAIR's radiance-swift + radiance-swift-tp2 roster keys), so PRE_CHARTKEYS_SHA
# now pins bfc30e2d… — the dd882bc2 value above is the pre-cf-255 era record.
# The litellm exclusion is unchanged.]
base = hashlib.sha256(json.dumps([k for k in keys if k != "litellm"]).encode()).hexdigest()
errs = []
if base != pre_sha:
    errs.append(f"CHARTS-DRIFT: charts keys minus litellm hash {base[:12]}... != the re-frozen base {pre_sha[:12]}... — the cf-255 base pins the 27-key ruled set (the Swift PAIR's two roster keys included); any further add/remove reddens against it")
if "litellm" not in charts:
    errs.append("CHARTS-ABSENT: charts.litellm missing (C03 landed, AM-17 rename era)")
else:
    e = charts["litellm"] or {}
    if e.get("namespace") != "default":
        errs.append(f"charts.litellm.namespace is {e.get('namespace')!r}, want default")
    if str(e.get("ServerSideApply")) != "false":
        errs.append(f"charts.litellm.ServerSideApply is {e.get('ServerSideApply')!r}, want \"false\" (llama-swap-family shape)")
    if any(k in e for k in ("chart", "version", "repository")):
        errs.append("the new entry carries chart/version/repository overrides — key == chart name, versionless git-path lane (D14)")
    # AD-437 C01 prune (dated): the 9 dropped radiance seats left the base;
    # the surviving seats are the 5 radiance lanes + the glimmer pair.
    # [AD-519: the spellbreak seat joins the surviving set.]
    for fam in ("llama-swap", "radiance-flash-tp1", "radiance-flash-tp2",
                "radiance-swift-tp1", "radiance-swift-tp2", "radiance-swift-flash-tp2",
                "radiance-glimmer-q4-tp2", "radiance-glimmer-q8-tp2",
                "radiance-glimmer-spellbreak-tp2"):
        if fam not in charts:
            errs.append(f"pre-existing charts entry {fam} vanished (AD-437 C22 re-freeze: the surviving radiance seats + glimmer pair)")
print(";".join(errs) if errs else "charts-ok")
sys.exit(1 if errs else 0)
PY
  if require_helm c2; then
    if ! ls charts/base/charts/argo-cd-*.tgz >/dev/null 2>&1; then
      skip "c2 appset-render leg: base subcharts missing (run: helm dependency build charts/base) — the values-level charts: arm above already ran"
    else
      helm template base charts/base -f "$GPU_VALS" --set serviceName=gpu --set "domain=$DOMAIN" --set clusterName=gpu \
        --show-only templates/appset-charts.yaml >"$WORK/appset.yaml" 2>"$WORK/appset.err" \
        || fail "c2: the base appset render failed: $(head -1 "$WORK/appset.err")"
      python3 - "$WORK/appset.yaml" <<'PY' || fail "c2 (AC3): the base appset does not carry the ruled elements (reason above)"
import sys, yaml
d = yaml.safe_load(open(sys.argv[1]))
els = d["spec"]["generators"][0]["matrix"]["generators"][1]["list"]["elements"]
by = {e["appName"]: e for e in els}
errs = []
e = by.get("litellm")
if not e:
    errs.append("APPSET-ABSENT: no appName litellm element — the Application gpu-litellm cannot exist (AM-17 rename era)")
else:
    if e.get("namespace") != "default":
        errs.append(f"element namespace {e.get('namespace')!r}")
    if str(e.get("ServerSideApply")) != "false":
        errs.append(f"element ServerSideApply {e.get('ServerSideApply')!r}")
    if e.get("serviceName") != "gpu":
        errs.append(f"element serviceName {e.get('serviceName')!r}, want gpu")
# AD-437 C01 prune (dated): the 9 dropped radiance seats left the appset;
# the surviving seats are the 5 radiance lanes + the glimmer pair.
KEEP = {f: ("default", "false") for f in ("llama-swap", "radiance-flash-tp1", "radiance-flash-tp2",
      "radiance-swift-tp1", "radiance-swift-tp2", "radiance-swift-flash-tp2",
      "radiance-glimmer-q4-tp2", "radiance-glimmer-q8-tp2",
      "radiance-glimmer-spellbreak-tp2")}  # AD-519: the spellbreak seat joins
for fam, wantv in KEEP.items():
    got = by.get(fam)
    if got is None:
        errs.append(f"element {fam} vanished from the appset")
    elif (got.get("namespace"), str(got.get("ServerSideApply"))) != wantv:
        errs.append(f"element {fam} moved: {(got.get('namespace'), got.get('ServerSideApply'))}")
print(";".join(errs) if errs else "appset-ok")
sys.exit(1 if errs else 0)
PY
      ok "c2: charts: gains exactly the litellm key (llama-swap + 11 radiance seats byte-kept, cf-255 era incl. the Swift PAIR's radiance-swift + radiance-swift-tp2; AM-17 rename ai-router->litellm, base re-frozen 25->27 keys) and the base appset renders the gpu-litellm element on serviceName gpu (AC3)"
    fi
  fi
fi

# --- c3: proxy-local hub entry (AC4) ---------------------------------------------
if want c3; then
  out=$(python3 "$WORK/check_hub.py" "$PL_VALS" "$PRE_PL_LLAMA_BLOCK_SHA" 2>&1) \
    || fail "c3 (AC4): $out"
  # Teeth: plant an ssoRedirectPath on the landed hub entry -> HUB-SSO.
  cp "$PL_VALS" "$WORK/pl-plant.yaml"
  if python3 - "$WORK/pl-plant.yaml" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p).read()
m = re.search(r"^    ai-router:\n(?:[ ]{5,}.*\n)*", t, re.M)
if not m:
    sys.exit(1)
open(p, "w").write(t[: m.end()] + "      ssoRedirectPath: \"/planted\"\n" + t[m.end():])
PY
  then
    diag=$(python3 "$WORK/check_hub.py" "$WORK/pl-plant.yaml" "$PRE_PL_LLAMA_BLOCK_SHA" 2>&1) \
      && fail "c3 teeth: a planted ssoRedirectPath still passed — the AC4 no-SSO arm is an always-pass"
    printf '%s' "$diag" | grep -q HUB-SSO \
      || fail "c3 teeth: the plant reddened for the wrong reason: $diag"
    ok "c3 teeth: the planted ssoRedirectPath reddens the hub checker"
  else
    skip "c3 teeth harness: hub ai-router block not landed yet — the main arm above is already red (C03)"
  fi
  # AM-21 D37 teeth: the ALIAS block must refuse SSO lines just as hard.
  cp "$PL_VALS" "$WORK/pl-plant2.yaml"
  if python3 - "$WORK/pl-plant2.yaml" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p).read()
m = re.search(r"^    litellm:\n(?:[ ]{5,}.*\n)*", t, re.M)
if not m:
    sys.exit(1)
open(p, "w").write(t[: m.end()] + "      ssoRedirectPath: \"/planted\"\n" + t[m.end():])
PY
  then
    diag=$(python3 "$WORK/check_hub.py" "$WORK/pl-plant2.yaml" "$PRE_PL_LLAMA_BLOCK_SHA" 2>&1) \
      && fail "c3 teeth: an ssoRedirectPath planted on the ALIAS hub block still passed — the D37 no-SSO twin is an always-pass"
    printf '%s' "$diag" | grep -q HUB-SSO-ALIAS \
      || fail "c3 teeth: the alias SSO plant reddened for the wrong reason: $diag"
    ok "c3 teeth: the alias-block ssoRedirectPath plant reddens HUB-SSO-ALIAS"
  else
    skip "c3 teeth harness: hub litellm alias block not landed yet — the main arm above is already red (D37 pending)"
  fi
  ok "c3: the proxy-local hub carries the API-only ai-router entry AND its D37 litellm alias twin (target gpu, crowdsec + allowlists, NO SSO lines on either) and the llama hub block is byte-unchanged (AC4)"
fi

# --- c4: sentinel <-> UUID 1:1 (AC5) ---------------------------------------------
if want c4; then
  out=$(python3 "$WORK/check_sentinel.py" "$AI_CHART" "$CV_GPU" 2>&1) \
    || fail "c4 (AC5): $out"
  # D24 both-forms teeth (re-proven even while the owner UUID is pending):
  # synthetic custom-values states — each accepted home alone satisfies the
  # 1:1 law, planted-absent (neither home, no pending note) reddens.
  printf 'bitwardenIds:\n  litellm: 11111111-2222-3333-4444-555555555555\n' >"$WORK/cv-top.yaml"
  printf 'bitwardenIds: {}\nlitellm:\n  bitwardenIds:\n    litellm: 11111111-2222-3333-4444-555555555555\n' >"$WORK/cv-per.yaml"
  printf 'bitwardenIds:\n  litellm: 11111111-2222-3333-4444-555555555555\nlitellm:\n  bitwardenIds:\n    litellm: 11111111-2222-3333-4444-555555555555\n' >"$WORK/cv-both-equal.yaml"
  printf 'bitwardenIds:\n  litellm: 11111111-2222-3333-4444-555555555555\nlitellm:\n  bitwardenIds:\n    litellm: 99999999-8888-7777-6666-555555555555\n' >"$WORK/cv-divergent.yaml"
  printf 'bitwardenIds: {}\n' >"$WORK/cv-none.yaml"
  python3 "$WORK/check_sentinel.py" "$AI_CHART" "$WORK/cv-top.yaml" >/dev/null 2>&1 \
    || fail "c4 teeth: the top-level-only D24 home was refused — the widened checker lost the classic form"
  python3 "$WORK/check_sentinel.py" "$AI_CHART" "$WORK/cv-per.yaml" >/dev/null 2>&1 \
    || fail "c4 teeth: the per-app-only D24 home was refused — the delivery-lane form must satisfy the 1:1 law"
  python3 "$WORK/check_sentinel.py" "$AI_CHART" "$WORK/cv-both-equal.yaml" >/dev/null 2>&1 \
    || fail "c4 teeth: an equal D24 pair was refused — the M3 equality law must not fire on matching UUIDs"
  if python3 "$WORK/check_sentinel.py" "$AI_CHART" "$WORK/cv-divergent.yaml" >/dev/null 2>&1; then
    fail "c4 teeth: the planted divergent D24 pair passed — two homes may not carry different UUIDs (review M3)"
  fi
  if python3 "$WORK/check_sentinel.py" "$AI_CHART" "$WORK/cv-none.yaml" >/dev/null 2>&1; then
    fail "c4 teeth: dropping BOTH D24 homes still passed — the 1:1 sentinel arm is vacuous"
  fi
  ok "c4 teeth: top-only, per-app-only and equal-pair D24 homes each satisfy the 1:1 law; planted-absent (neither home) and the planted divergent pair both redden"
  ok "c4: the chart sentinel pairs 1:1 with the custom-values litellm UUID leg (or the documented pending posture); no secret value is committed (AC5)"
fi

# --- c5: untouched-family byte arms (AC2/AC6) ------------------------------------
if want c5; then
  python3 - "$AI_VALS" "$GPU_VALS" "$PRE_GPUAI_SHA" "$PRE_GPU_LLAMA_BLOCK_SHA" <<'PY' \
    || fail "c5 (AC2/AC6): an untouched-consumer surface moved in this chunk (reason above)"
import sys, hashlib, re
ai_path, gpu_path, pre_ai, pre_llama = sys.argv[1:5]
errs = []
if hashlib.sha256(open(ai_path, encoding='utf8').read().encode()).hexdigest() != pre_ai:
    errs.append("GPUAI-DRIFT: services/gpu-ai/prod/values.yaml changed (peers.strata law: byte-unchanged, AC6)")
t = open(gpu_path).read()
m = re.search(r"^    llama:\n(?:[ ]{5,}.*\n)*", t, re.M)
if not m:
    errs.append("the gpu llama ingress block vanished")
elif hashlib.sha256(m.group(0).encode()).hexdigest() != pre_llama:
    errs.append("LLAMA-BLOCK-DRIFT: the gpu llama ingress block is not byte-unchanged (llama-cutover.sh still owns that family — AC2)")
print(";".join(errs) if errs else "untouched-ok")
sys.exit(1 if errs else 0)
PY
  ok "c5: services/gpu-ai values and the gpu llama ingress block equal their recorded fingerprints (and c3 proved the hub llama block untouched) — the llama host family law stands (AC2/AC6)"
fi

printf 'PASS: cf-179 ai-router trio checks (%d ok)\n' "$checks"
