#!/usr/bin/env bash
# cf-179 C07 — the transition contract + ai-router live-validation checklist
# (.agents/plans/2026/2026-12-cf-179-feat-implement-litellm/chunks/C07.md;
# C06 NIT, full path per the cite law). STATIC arms are green at the landed
# commit and PROVE the D14 promise "merging this branch changes nothing for
# existing consumers" (machine-checked untouched-consumer arms) plus the new
# seats and the alias parity (delegated, not forked). LIVE arms run only
# behind LITELLM_LIVE=1 — offline every live arm skips with a NAMED note
# (CI-safe), never silently.
#
# The 15-item live checklist (owner leg 2, run at Deployment / after the merge
# when ArgoCD syncs gpu-litellm) is printed verbatim by:
#   bash tests/services/ai-router-contract.sh checklist
# Each item carries the exact runnable command or MCP call. Items 1-4 read
# the four re-probes first recorded offline by the test session 2026-12-09
# (charts/litellm/tests/airouter_testlib.py header — AM-17 rename era): zero llama_swap*/
# litellm_* series in Prometheus, replicas long-context 1/1 + q435 1/1 + six
# lanes 0/0, Loki selector {app_kubernetes_io_name="llama-swap"} (pod in
# structured metadata, not labels), radiance-fleet NOT synced live.
#
# T1 owner section (transition card — facts live in DECISIONS D19-T1, listed
# at the foot of the checklist so the owner sees the whole transition in one
# place): machine-local ~/.config/opencode endpoint + key (U-5 class,
# owner-only), Pictaria in-app LLM config re-point, project baseURL flip,
# clients to route:* aliases, the 8 trio rows deleted, loop runner literal to
# gpu-ai/route:runner (dated 2026-12-09 ruling), Open WebUI openaiBaseApiUrl
# + in-cluster secretKeyRef of the router Secret (D18).
#
# Run from the repo root:
#   bash tests/services/ai-router-contract.sh              # static arms (offline)
#   bash tests/services/ai-router-contract.sh c2 c3        # subset
#   LITELLM_LIVE=1 AI_ROUTER_URL=https://ai-router.spencerslab.com \
#     LITELLM_MASTER_KEY=*** bash tests/services/ai-router-contract.sh live
#   bash tests/services/ai-router-contract.sh checklist    # print the 15 items
#
# c5 (cf-205, 2026-12-11) is the offline census guard: it renders the router
# config and pins the /v1/models counts the checklist and the live5 receipt
# state, so a chunk that grows the route surface re-pins the prose in its own
# commit (chunks/C02.md, C03.md, C07.md; the C09 era D-P34 rewrote the surface
# to the 70-row grammar — 45→54→78→88 ids across C02/C03/C07/C09; cf-255's
# merged Swift pair grew the render to 92 — the cf-205 C12 wave re-pinned the
# prose 88→92 as the branch-green repair chunks/C12.md Tests-1 commands)
# instead of leaving the owner a stale number.
set -euo pipefail
export PATH=$HOME/.local/bin:$PATH

cd "$(git rev-parse --show-toplevel)"

DOMAIN="spencerslab.com"
CAT=".opencode/opencode.jsonc"
GPU_VALS="services/gpu/prod/values.yaml"
AI_VALS="services/gpu-ai/prod/values.yaml"
PL_VALS="services/proxy-local/prod/values.yaml"
# Untouched-consumer fingerprints captured by the agent-test session
# 2026-12-09 on the pre-chunk tree (never re-derived from HEAD afterwards):
PRE_GPUAI_SHA=5024095adacd1cc8b7b309fa121a82059e7b694ca47158458dfc30d53eaca847
PRE_PL_LLAMA_BLOCK_SHA=82573a51e758d7f1744deadaddab81e54dcb87f76511b3792f6c0de224decae0
PRE_GPU_LLAMA_BLOCK_SHA=f62a04ad99434dbbbf9c7b7303ee6a7a8c6b434b0018a34b41f724a5d2b9e62e

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

WORK=$(mktemp -d /tmp/opencode/ai-router-contract.XXXXXX)
trap '[ "$FAILED" -eq 1 ] || rm -rf "$WORK"' EXIT

CHECKLIST=0
declare -A WANT=()
for a in "$@"; do
  lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
  if [ "$lc" = "checklist" ]; then CHECKLIST=1; continue; fi
  if [ "$lc" = "live" ]; then WANT["live"]=1; continue; fi
  [[ "$lc" =~ ^c[1-5]$ ]] || fail "unknown check id '$a' (expected C1..C5, live, or checklist)"
  WANT["$lc"]=1
done
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["c$i"]=1; done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# =============================================================================
# THE LIVE CHECKLIST — 15 items, each with its verbatim command/call.
# Run order == list order EXCEPT TWO: item 13 (owner-leg-1 key delivery) must
# land BEFORE the payload probes (items 5-12, 15a — a not-yet-keyed router
# answers them with misleading 401s, not contract failures), and item 15 (the
# D25 label-census gate) must PASS before the owner-go line (item 14). AM-3
# added items 11-12 (reasoning-effort arrival, effort-levels vocabulary/D23);
# AM-4 added item 13 (owner-leg-1 BOTH-legs delivery per D24; D31/AM-16 grew
# it to the mint PACKAGE — api_key + salt_key, DB leg commented until T2;
# AM-18 reopen #3 (2026-12-10) RE-SCOPED the package: TWO separate Bitwarden
# LOGIN items, each secret read from its item's built-in PASSWORD field
# (bitwarden-login store — the searxng precedent; no custom fields anywhere);
# AM-22 (D38+D39 wave) grew the era to FOUR live LOGIN items — key, salt, pg
# (DSN part, composed) and sso (client id/secret on username+password) — with
# the litellm_database_url slot RETIRED and item 13 re-cast as VERIFY.)
# =============================================================================
print_checklist() {
  cat <<'MD'
ai-router live-validation checklist (owner leg 2; run AFTER merge + ArgoCD
sync of gpu-litellm (AM-17 rename: release identity litellm, Application/
Service gpu-litellm; the PUBLIC host ai-router.spencerslab.com and the Loki
pod label moved with the chart — app_kubernetes_io_name="litellm"); every
probe is consequence-free — llama.spencerslab.com
traffic stays on llama-swap throughout, D14). Baselines below were recorded
offline by the test session 2026-12-09.

RUN ORDER: list order with TWO exceptions — (i) item 13 (owner-leg-1 delivery
VERIFY — four live LOGIN items) lands BEFORE the payload probes (items 5-12,
15a): a not-yet-
keyed router answers those with misleading 401s, which are posture artifacts,
not contract failures; (ii) item 15 (the /metrics label census, D25 boot-
hazard receipt) must PASS before the item 14 GO/NO-GO decision.

 1. Prometheus baseline -> litellm_* families appear.
    Baseline (offline-recorded 2026-12-09): ZERO series for {__name__=~"llama_swap.*"}
    AND zero for {__name__=~"litellm_.*"} (readonly-global-grafana query_prometheus,
    datasourceUid prometheus). After the sync run:
      expr: count by (__name__)({__name__=~"litellm_.*"})
    expect the litellm_* families present for the gpu-litellm pods (D-8 scrape green).
 2. Lane replicas: expect long-context 1/1 and q435 1/1, nine others 0/0 (baseline
    read live 2026-12-09 via readonly-gpu-kubernetes; [cf-255 re-derivation
    2026-12-12, dated: the resting count grew with the D55 q435-tp2 park and the
    cf-255 Swift PAIR's two parked lanes — the fleet now reads TWO booted
    (long-context + q435) + NINE resting (replicas 0), the two Swift lanes
    (gpu-radiance-swift, gpu-radiance-swift-tp2) among the nine]. Re-read:
      kubectl --context gpu -n default get deploy -l 'app.kubernetes.io/instance' \
        -o custom-columns=NAME:.metadata.name,SPEC:.spec.replicas,READY:.status.readyReplicas
    (or readonly-gpu-kubernetes resources_get apps/v1 Deployment per gpu-radiance-*).
    The resting shape is what the D15 chain hides — not an outage.
 3. Loki JSON logs from the new pods (json_logs + trace_id join key):
      logql: {app_kubernetes_io_name="litellm"} | json
    (readonly-global-grafana query_loki_logs, datasourceUid P8E80F9AEF21F6940;
    pod name arrives as structured metadata, like the llama-swap selector does).
 4. Grafana sync state: search "LiteLLM" / "radiance-fleet" (owner leg 4 — the
    Inference folder holds radiance + radiance Copy today; the inline entries
    land only with a manual sync, same posture as radiance-fleet).
 5. OQ-8 COLON VERDICT — model list with the bearer key:
      curl -sS -H "Authorization: Bearer $LITELLM_MASTER_KEY" \
        https://ai-router.spencerslab.com/v1/models | jq -r '.data[].id' | sort > /tmp/ai-router-models.txt
      # radiance-ONLY census (D42a, 2026-12-11 — passthrough RETIRED, consumers
      # hit llama-swap directly): every alias + lane-group name appears EXACTLY
      # ONCE — 99 ids = the 88 model_name rows (11 lane:* + 77 route:*) PLUS the 11 compat
      # model_group_alias ids (LiteLLM lists non-hidden aliases; hidden unset on all 11;
      # repo law airouter_testlib.exposed_surface(), router registry semantics — AM-25a/
      # round-11 correction of the earlier "19" claim; cf-205 C09/D-P34 re-pin: the 70-row
      # grammar replaces the 60-row v1/v2 surface) — compared against the
      # [2026-12-13 sync (D-P40 law): cf-255's 2026-12-12 re-pin read 82 = 71 rows
      # (11 lane-* + 60 route:*) + 11 aliases on ITS base — the Swift PAIR's two lane
      # rows + two aliases grew that census 78 -> 82. Every count figure above is
      # transient-stale against the merged render; the C12 wave re-pins, per ruling.]
      # [2026-12-13 cf-205 C12 wave, dated — that ruling re-pin LANDED: the merged tree
      # answers 92 = 81 rows (11 lane + 70 route) + 11 aliases — cf-255's Swift pair (two
      # lane rows + two aliases) on the 70-row grammar. The 88/79/9/70/9 prose was the
      # pre-cf-255 era; the branch-red is this sentence's repair, chunks/C12.md Tests-1.]
      # [2026-12-14 cf-259 C03 era, dated — owner ruling Q12/D18 adds the 11th grammar
      # base (review-chunk, 7 rows): the render owes 99 = 88 rows (11 lane + 77 route)
      # + 11 aliases once the wave lands; this sentence is the re-pin the C03 dev
      # completes in the same commit as the seven values.yaml rows (chunks/C03.md Tests,
      # render-derived — c5check grades the sentence against the render, so the red
      # window is the era itself).]
      # rendered config surface: bash tests/litellm-catalog/surface.sh c1 is the set),
      # and unauthenticated:
      curl -sS -o /dev/null -w '%{http_code}\n' https://ai-router.spencerslab.com/v1/models   # expect 401
    If colon ids are absent/refused: run the hyphen sweep (C02 block + C04 block
    + prose needles) — mechanical, both blocks contiguous by design.
    Lane-name note (re-pinned by cf-205 C13, owner ruling D-P38 2026-12-13): the eleven
    lane rows are named lane:<model>[-i4r]-<tp>-<window> (lane:flash-tp1-524k shape) —
    every name carries model + tp + window, -i4r only breaks a KV-class collision. The
    C08/D-P35 pipe note (nine pipe-qualified names, lane:flash|tp1 shape, an OWNER
    pipe-boot probe gating the sync) is RETIRED HISTORY: D-P38 ruled the pipe a MISREAD
    of the model|tp|ctx vocabulary, so the probe is MOOTED BY SUPERSESSION and the
    hyphen-qualifier fallback never runs. Names carry only the colon form the booted
    router already serves (route:* precedent); an optional colon-name receipt stays an
    owner leg, never a gate.
    Backend posture while the C13 retargets stand (owner rulings D-P40/D-P42, dated
    2026-12-13): all 70 route rows ride PARKED legs — the 30 grammar rows the Swift TP2
    lane (cf-255's disk-deferred boot leg) and the 40 the flash TP1 lane (parked since
    cf-161). Until the OWNER boots them these routes answer the loud 502-class on the
    llama-swap path and the cooled 429/502-class on the router; items 6/9 below are
    therefore owed AFTER the boot, and no agent scales anything.
 6. Observed route for one plan-role completion (cf-205 C09/D-P34: the route:planning
    alias was superseded by route:plan, same lane and effort bytes):
      curl -sS -D- -o /dev/null -H "Authorization: Bearer $LITELLM_MASTER_KEY" \
        -H 'Content-Type: application/json' \
        -d '{"model":"<route plan alias>","messages":[{"role":"user","content":"ping"}],"max_tokens":8,"stream":false}' \
        https://ai-router.spencerslab.com/v1/chat/completions
    response headers x-litellm-model-id + x-litellm-model-api-base show the
    RESOLVED lane (observed route, not config text).
 7. extra_body.priority arrival at the lane (S42 watch): capture the
    engine-side accepted-request print (kubectl --context gpu -n default logs
    deploy/gpu-radiance-long-context | grep -i priority) or radiance queue
    metrics for the class-alias call from item 6's sibling — the injected
    rung must be present at the engine.
 8. D15 chain probes:
    a. oversized prompt on a 524k route (send > 524288 tokens of filler):
       served on the q435 rung — litellm_deployment_successful_fallbacks_total
       ticks with requested_model=<route> (D25: the fallback family emits
       requested_model/fallback_model, never model_group — the alias arrives
       AS requested_model); re-run item 1's query filtered by
       __name__="litellm_deployment_successful_fallbacks_total".
    b. cooled lane — REACTIVE-ONLY since D41 (scale-check per item 2): the
       active 300 s probe scanner was REMOVED (its synthetic probes crashed
       the llama.cpp engines; the re-enable recipe — both keys back in
       general_settings, engine fix first, interval >= 600 — lives in the
       charts/litellm/values.yaml D41 comment). NO probe ever runs now: a
       replicas-0 or failing lane is hidden ONLY AFTER a real request hits it
       and fails — the FIRST request pays the arena-pin (a slow first token
       there is the documented consequence, not a defect), then
       cooldown_time (15 s) holds the lane out of rotation and
       litellm_deployment_state shows it DOWN for that window. Receipt: the
       first-call latency figure + the cooldown-window tick; no request
       stalls on a dead lane either way.
    c. token-count cost: time one ~200k-token pre-call on a 262k route
       (curl -w '%{time_starttransfer}'), estimate path (no custom_tokenizer
       in-run) — record the figure in the ticket; this is the D15 caveat bill.
 9. Radiance proofs (RE-SCOPED at D42a, 2026-12-11, commit a1ca26e5e — the old
   "Passthrough proofs" (wav through whisper-large-v3, :tags completion) are
   RETIRED with the llama-swap rows; audio/tag shapes now hit llama-swap
   directly at gpu-llama-swap:8080, not through the router). Prove the
   radiance-only surface instead, one call each with the bearer key:
     a. lane completion: model=lane:27b-tp1-262k chat completion -> 200, served by the
        q27 lane (Loki route line, item 6 grammar; cf-205 C13/D-P38 renamed the lane
        rows into the three-slot grammar — run it once the lane is booted, owner leg);
     b. alias completion: model=route:plan -> 200 with the OQ-9 effort
        injection visible in the request log (item 11 grammar; cf-205 C09/D-P34:
        route:plan superseded the retired route:planning, same xhigh byte);
     c. chain step: a >262144-token prompt on a 262k route (or the 262143
        synthetic boundary) served from the 524288 rung — the D15 ladder
        witness, same receipt shape as item 8a.
10. 2 h deep-prefill silence — ride the cluster-HOP doc (C03 review M2: the
    inherited umbrella ServerTransport default-llama-timeouts@kubernetescrd
    (responseHeaderTimeout: 0) lands ONLY on ai-router.gpu.<domain>; the
    PUBLIC doc renders with no transport annotation — verified against the
    gpu render, services/gpu/prod/templates/generic-ingress.yaml:16, the
    hop-doc arm of the shared template):
      helm template gpu services/gpu/prod --set domain=spencerslab.com \
        --set clusterName=gpu \
      | grep -B14 serverstransport | grep -E 'name:|serverstransport'
    expect the annotation ONLY under ai-router-gpu-ingress (the same grep
    also shows the public ai-router-ingress carrying none). Then start a
    maximal-context prefill and leave it streaming without first token for
    > 6000 s against https://ai-router.gpu.spencerslab.com/v1 (cluster-
    wildcard cert; from an in-cluster client or an allowlisted origin —
    kubectl exec shape, no pod-exec tier here: present the command), and
    decide the keepalive_seconds question (S18) with the observed number —
    the public path rides the Traefik defaults, so the hop verdict is the
    one this item pins. Same render additionally confirms the homepage /
    DNS-annotation-free API posture (D14/D19-T2: no homepage keys, no
    hostname annotations on either ai-router doc).
11. Reasoning-effort ARRIVAL (per-role budgets actually applied — C02 review
    carry, 2026-12-09; the offline suite pins the CONFIG, this proves the WIRE):
      curl -sS -D /tmp/opencode/hdrs.txt -o /tmp/opencode/plan-body.json \
        -H "Authorization: Bearer $LITELLM_MASTER_KEY" -H 'Content-Type: application/json' \
        -d '{"model":"<route plan alias>","messages":[{"role":"user","content":"ping"}],"max_tokens":8,"stream":false}' \
        https://ai-router.spencerslab.com/v1/chat/completions
      CALL=$(grep -i '^x-litellm-call-id:' /tmp/opencode/hdrs.txt | tr -d '\r' | awk '{print $2}')
      # Loki join on the call id (readonly-global-grafana query_loki_logs,
      # datasourceUid P8E80F9AEF21F6940):
      logql: '{app_kubernetes_io_name="litellm"} |="'"$CALL"'"' | json
    expect the StandardLoggingPayload-shaped line's model_parameters to show
    the PLAN alias default (xhigh — the D-P17 re-word carried by route:plan,
    the cf-205 C09/D-P34 successor of the retired route:planning) applied with
    the client sending nothing
    (S11/S13); repeat with the code alias and expect NO override (lane
    default, D21). The budget reaching the ENGINE (not just the proxy) rides
    item 7's accepted-request capture shape.
12. Per-lane reasoning_effort_levels vocabulary — D23 clamp deferral receipt
    (C02 review carry): charts/litellm/values.yaml carries the WHY line
    naming this probe:
      grep -n 'reasoning_effort_levels' charts/litellm/values.yaml
    In-run the config deliberately does NOT pin per-lane vocabularies or
    rounding (D23), so probe what each lane actually accepts — off the
    research alias, one completion per level beyond its medium default:
      for LV in none low max; do curl -sS -o /dev/null -w "%{http_code} $LV\n" \
        -H "Authorization: Bearer $LITELLM_MASTER_KEY" -H 'Content-Type: application/json' \
        -d "{\"model\":\"<route research alias>\",\"messages\":[{\"role\":\"user\",\"content\":\"ping\"}],\"reasoning_effort\":\"$LV\",\"max_tokens\":8}" \
        https://ai-router.spencerslab.com/v1/chat/completions; done
    record ACCEPT / CLAMP / REJECT per level (HTTP code + the item-11 Loki
    line's applied budget); repeat once over the route:coord alias (q435-lane;
    cf-205 C09/D-P34: the retired route:large-context was the q435 probe
    before the grammar folded the standalone rows) for the q435 lane's own
    vocabulary. Pinning model_info.reasoning_effort_levels +
    reasoning_effort_rounding (S31) rides a follow-on card ONLY on this
    receipt — an unbacked pin is exactly what D23 deferred.
13. OWNER LEG 1 — mint delivery, FOUR LIVE LOGIN ITEMS + deploy posture
    STATUS 2026-12-10 (AM-22): the DB+SSO wave LANDED (D34 mint 68043c71e ->
    D38 7b3fff9c0+c390367d4 -> D39 ef2fcf486). This item VERIFIES rather than
    instructs: FOUR live LOGIN items — litellm-api-key (password =
    LITELLM_MASTER_KEY), litellm-salt (password = LITELLM_SALT_KEY, immutable
    since the first DB key, D31), litellm_pg (password = the DSN part; its
    username leg belongs to CNPG initdb), litellm-sso (USERNAME = the
    Keycloak client id, password = its secret, D39) — and the deploy posture
    below. The litellm_database_url slot is RETIRED: D38 composes
    postgresql://litellm:<litellm_pg password>@gpu-pg-litellm-rw.default.svc.
    cluster.local:5432/litellm from parts, so a whole-DSN item would be a
    second, drift-prone source of the same truth. VERIFY:
      kubectl --context gpu -n default get externalsecret litellm \
        gpu-pg-litellm-secret -o wide   # BOTH Synced=True (ES x2)
      kubectl --context gpu -n default get pod gpu-pg-litellm-1  # Ready (CNPG)
      kubectl --context gpu -n default get pods | grep gpu-litellm
        # pod STABLE post-Prisma-migration: the first CNPG-era boot may
        # converge through crashloops (NOTES.txt law, liveness budget 165 s);
        # steady state is the receipt, a restart-counter that keeps moving is not.
      curl -sS -o /dev/null -w '%{http_code} %{redirect_url}\n' \
        https://ai-router.spencerslab.com/sso/key/generate
        # 302 -> login.<domain>/realms/SpencersLab/protocol/openid-connect/auth
        # (PROXY_BASE_URL pins ai-router as the one session origin, D39).
      # ENV-AUTHORITY drift law (D39): the DB must hold ZERO SSO rows — a
      # UI-written LiteLLM_SSOConfig row silently OVERRIDES the env rows and
      # breaks the Git-owned contract:
      #   psql via gpu-pg-litellm-rw: SELECT count(*) FROM "LiteLLM_SSOConfig";  -- want 0
      # SSO user band: <= 5 users in the realm is the owner-accepted
      # free-license posture until a license leg exists (D39).
    REDO-PATH (mint grammar, ONLY on rotation; the generation law is
    owner-facing, reopen #3): api_key = 'sk-' + >=32 hex (openssl rand -hex
    24 suffices); salt = openssl rand -hex 32; pg password = URL-safe hex
    (the DSN rides it VERBATIM, D38); LiteLLM enforces NO format on the first
    two (opaque strings) — keep all whitespace-free [0-9a-f] so the
    YAML/shell chain never trips. Every secret is its OWN Bitwarden LOGIN
    item read via that item's BUILT-IN field (bitwarden-login store; property
    password — property username ONLY for GENERIC_CLIENT_ID, D39; NO custom
    fields anywhere; templates/secret-litellm.yaml ships the shape; the ES
    target.template uses mergePolicy Merge so the composed rows ADD without
    deleting the direct legs). Land the FOUR ids AT BOTH D24 homes as ONE
    package —
    (a) the top-level sentinel twin (the trio c4 1:1 pairing leg):
          bitwardenIds:
            litellm: <UUID of the api-key item>
            litellm_salt_key: <OWN UUID of the salt item, password field>
            litellm_pg: <OWN UUID of the pg item, password field>
            litellm_sso: <OWN UUID of the sso item, username+password>
    (b) the per-app delivery lane (D24: ONLY this block reaches the release's
        ExternalSecret — appset element values, the searxng precedent; the
        block ALSO carries database.enabled: true — the seat flip):
          litellm:
            database:
              enabled: true
            bitwardenIds:
              litellm: <UUID of the api-key item>
              litellm_salt_key: <OWN UUID of the salt item, password field>
              litellm_pg: <OWN UUID of the pg item, password field>
              litellm_sso: <OWN UUID of the sso item, username+password>
    (c) the item VALUES and the pairwise-DISTINCTNESS law: four items, four
        different ids, no twin paste (master==salt==pg==sso id renders one
        item serving four consumers — boot-legal, functionally broken;
        leg_grades in charts/litellm/tests/test_mcp_surface.py reddens it).
      Verify after any rotation commit:
        grep -n '^  litellm' custom-values/gpu/prod-values.yaml
        grep -n -A8 '^  bitwardenIds:' services/gpu/prod/values.yaml
      trio c4 accepts either home for the pairing leg; the RELEASE only works
      with (b). The gate-off chart default stays fully DB-less (D38): no DSN
      row renders without the live CR beside it, so the D31 DATABASE_URL-at-
      boot law (proxy_server.py:1905-1915) is honoured structurally, by gate
      rather than by comment.
14. OWNER GO/NO-GO: all green => the T1 transition card is scheduled (the
    endpoint + consumers move). Any red => fix-forward on this lane; T1 blocked.
    EXCEPTION to the run-order law: item 15 must have passed BEFORE this line
    is decided — it is the D25 boot-hazard receipt.
15. /metrics LABEL CENSUS — D25 boot-hazard receipt (C06 review deferred item;
    GATE: run after deploy and BEFORE the item 14 GO — the config validates at
    PrometheusLogger init and _parse_prometheus_config RAISES ValueError on any
    include-label a metric does not emit (litellm/integrations/prometheus.py
    :1369-72, :1456-65): the router either dies at boot or comes up with the
    prometheus callback dropped — either way the C06 dashboard and the D11
    cardinality guard have nothing to talk to).
      a. Boot posture: kubectl --context gpu -n default get pods | grep
         gpu-litellm — restarts 0 (the release sits in namespace default,
         services/gpu/prod/values.yaml:123 — NOT a gpu-litellm namespace;
         C07 runbook §8); plus the
         Loki boot scan (readonly-global-grafana query_loki_logs, datasourceUid
         P8E80F9AEF21F6940):
           logql: '{app_kubernetes_io_name="litellm"} |~ "ValueError|prometheus"'
         any PrometheusLogger ValueError = HARD RED, fix the config, re-boot.
      b. Scrape (the config keeps require_auth_for_metrics_endpoint: false,
         D-8; from an allowlisted origin, or in-cluster via
         http://gpu-litellm:4000/metrics):
           curl -sS https://ai-router.spencerslab.com/metrics \
             -o /tmp/opencode/metrics.txt
      c. Census the label set each shipped family actually emits — the TWELVE
         metrics of charts/litellm/values.yaml prometheus_metrics_config
         (post-D26 enabled census; the latency_metrics group carries the
         TTFT/queue histogram pair — expect _bucket/_sum/_count lines, NEVER a
         bare-name series):
           awk 'match($0, /^[a-z_]+(\{|_bucket|_sum|_count)/) {
                  fam = substr($0, 1, index($0, "{") - 1);
                  lbl = substr($0, index($0, "{") + 1, index($0, "}") - index($0, "{") - 1);
                  print fam, lbl }' /tmp/opencode/metrics.txt | sort -u
      d. Compare per FAMILY (the D25 law is per-metric, not per-group-union):
         every include_labels entry a group configures must appear in that
         group's EVERY member's observed label set; model_group must appear
         ONLY on its THREE emitters per the D25_EMITTED table
         (deployment_total_requests, deployment_failure_responses, TTFT — the
         deployment pair ride the deployment_metrics group,
         charts/litellm/values.yaml:187-195), NEVER on queue, lane_state or
         the proxy/token/fallback families; the chain
         view's fallback_model must be present on both fallback families
         (D25: the chain_view group carries it for exactly this — group name as
         the repaired config ships it, NIT-3).
      e. Receipt: paste the per-family table into the ticket — this census is
         the D25 erratum's live confirmation and the T1 card's label authority.

T1 owner legs (transition card scope, recorded so they are visible here):
  - ~/.config/opencode/opencode.json gpu-ai row (+ gpu-moe disposition U-5) — owner-only.
  - Pictaria in-app LLM config re-point (not repo state).
  - Open WebUI openaiBaseApiUrl -> gpu-litellm + in-cluster secretKeyRef (D18; AM-17 service rename).
  - 8 trio rows deleted only AFTER clients move to the route alias rows (D16).
  - Loop runner literal -> gpu-ai/route:runner per the dated 2026-12-09 ruling (D17).
MD
}

if [ "$CHECKLIST" = 1 ]; then print_checklist; exit 0; fi

# =============================================================================
# STATIC ARMS (offline; green at the landed C03+C04 commit)
# =============================================================================

# --- c1: the new trio seats render exactly as C03 shipped ---------------------------
if want c1; then
  bash tests/services/ai-router-trio.sh c1 c2 c3 c4 \
    || fail "c1: the ai-router trio seats do not render as C03 shipped (ai-router-trio.sh reason above)"
  ok "c1: trio seats green via tests/services/ai-router-trio.sh (hosts ai-router.$DOMAIN + ai-router.gpu.$DOMAIN and the D37 alias pair litellm.$DOMAIN + litellm.gpu.$DOMAIN, all -> gpu-litellm:4000 with the ServerTransport annotation; delegation, not a fork)"
fi

# --- c2: untouched-consumer arms (D14's promise, machine-checked) ---------------------
if want c2; then
  python3 - "$GPU_VALS" "$AI_VALS" "$PL_VALS" "$CAT" <<PY || fail "c2 (D18/D16/D14): an existing consumer surface moved IN-RUN — this chunk promises it cannot (reason above)"
import hashlib, re, sys
gpu_p, ai_p, pl_p, cat_p = sys.argv[1:5]
PRE_AI, PRE_PL, PRE_GPU_LLAMA = "$PRE_GPUAI_SHA", "$PRE_PL_LLAMA_BLOCK_SHA", "$PRE_GPU_LLAMA_BLOCK_SHA"
errs = []
t_gpu = open(gpu_p).read()
m = re.search(r'openaiBaseApiUrl:\s*"?(\S+?)"?\s*(#.*)?$', t_gpu, re.M)
if not m or m.group(1) != "http://gpu-llama-swap.default.svc.cluster.local:8080/v1":
    errs.append(f"OPENWEBUI: openaiBaseApiUrl is {(m.group(1) if m else None)!r}, want the gpu-llama-swap:8080 URL (the retarget is T1's, D18)")
m = re.search(r"^    llama:\n(?:[ ]{5,}.*\n)*", t_gpu, re.M)
if not m or hashlib.sha256(m.group(0).encode()).hexdigest() != PRE_GPU_LLAMA:
    errs.append("GPU-LLAMA-DRIFT: the gpu llama ingress block moved (byte-unchanged law)")
if hashlib.sha256(open(ai_p, encoding='utf8').read().encode()).hexdigest() != PRE_AI:
    errs.append("GPUAI-DRIFT: services/gpu-ai/prod/values.yaml moved (ai-llama-swap + llama entries, peers.strata law)")
t_pl = open(pl_p).read()
m2 = re.search(r"^    llama:\n(?:[ ]{5,}.*\n)*", t_pl, re.M)
if not m2 or hashlib.sha256(m2.group(0).encode()).hexdigest() != PRE_PL:
    errs.append("HUB-LLAMA-DRIFT: the proxy-local llama hub entry moved")
models_src = open(cat_p).read()
body_rows = len(re.findall(r'\"body\":\s*\{\s*\"priority\"', models_src))
# 33 live trio rows + 3 commented vllm rows share the grep shape (cf-255 era
# 2026-12-12: the Swift PAIR's two trios landed with C01 — 9 -> 11 trios, 27 ->
# 33 live rows; the AM-15-era 27+3=30 pinned main #213's ninth trio, the
# pre-rebase era 24+3=27)
if body_rows != 36:
    errs.append(f"CATALOG-TRIOS: body.priority row-lines are {body_rows}, want 36 (33 live trio rows + 3 commented vllm, cf-255 era) — D16 keeps them through the transition")
print(";".join(errs) if errs else "untouched-ok")
sys.exit(1 if errs else 0)
PY
  # Teeth: plant an Open WebUI retarget into a copy -> the arm reddens.
  sed 's#http://gpu-llama-swap.default.svc.cluster.local:8080/v1#http://gpu-litellm.default.svc.cluster.local:4000/v1#' \
    "$GPU_VALS" >"$WORK/gpu-retarget.yaml"
  if grep -q 'gpu-litellm.default.svc' "$WORK/gpu-retarget.yaml"; then
    # mini-detector mirrors the main c2 checker's convention (0 = untouched-ok,
    # 1 = violation): on the planted copy it MUST exit 1 (the arm sees the
    # retarget); exit 0 here would mean the D18 arm is text-blind.
    if python3 - "$WORK/gpu-retarget.yaml" <<PY
import re, sys
t_gpu = open(sys.argv[1]).read()
m = re.search(r'openaiBaseApiUrl:\s*"?(\S+?)"?\s*(#.*)?$', t_gpu, re.M)
ok = bool(m) and m.group(1) == "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"
sys.exit(0 if ok else 1)
PY
    then
      fail "c2 teeth: the planted Open WebUI retarget escaped — the D18 arm is text-blind"
    fi
    ok "c2 teeth: the planted openaiBaseApiUrl retarget reddens the untouched-consumer arm"
  else
    fail "c2 teeth harness: openaiBaseApiUrl text moved shape (re-anchor via the test session)"
  fi
  ok "c2: Open WebUI still rides gpu-llama-swap, the gpu llama ingress + proxy-local llama hub + gpu-ai values are byte-identical to the recorded pre-chunk fingerprints, and the catalog still carries the 11 trios (36 body.priority row-lines — cf-255 Swift PAIR included) — merging changes nothing for consumers (D14/D16/D18; cf-255 era)"
fi

# --- c3: alias contract (delegates to the C04 parity suite) ---------------------------
if want c3; then
  bash tests/litellm-catalog/surface.sh c1 \
    || fail "c3: the catalog<->config alias parity is red (litellm-catalog reason above — call, do not fork)"
  ok "c3: every route alias resolves on both sides — parity suite delegated (AC1 of C04 is the contract)"
fi

# --- c4: the D15 chain shape still renders (delegates to pytest) -----------------------
if want c4; then
  if command -v helm >/dev/null 2>&1 && python3 -c 'import pytest' >/dev/null 2>&1; then
    python3 -m pytest charts/litellm/tests/test_fallback_chain.py -q \
      || fail "c4: the D15 chain contract is red (test_fallback_chain reasons above)"
    ok "c4: the D15 chain shape renders green via charts/litellm/tests/test_fallback_chain.py (delegated)"
  else
    skip "c4: helm or pytest absent (export PATH=\$HOME/.local/bin:\$PATH) — the chain-shape leg not run, LOUD; the C02 pytest suite remains the contract"
  fi
fi

# --- c5: the census the checklist states == the census the render answers (cf-205) -----
# Item 5's census prose and the live5 receipt are the numbers the OWNER pastes
# against at T1, so they must never age behind the config they describe. cf-205
# grows the route surface by chunks (C02 +18, C03 +8, C07 +24), and each chunk
# re-pins this text; the arm DERIVES the census from the rendered config, so the
# re-pin is graded, not trusted. This is the offline half of the owner's live
# probe — the probe itself stays the owner's (checklist item 5).
if want c5; then
  if ! command -v helm >/dev/null 2>&1; then
    skip "c5: helm absent (export PATH=\$HOME/.local/bin:\$PATH) — the census-vs-checklist leg not run, LOUD"
  else
    SELF="${BASH_SOURCE[0]}"
    cat >"$WORK/c5check.py" <<'PY'
import json, re, sys
text = open(sys.argv[1], encoding="utf8").read()
want = json.loads(sys.argv[2])
tuple_want = (want["total"], want["rows"], want["lanes"], want["routes"], want["aliases"])
errs = []
m = re.search(r"(\d+) ids = the (\d+) model_name rows \((\d+) lane:\* \+ (\d+) route:\*\) PLUS the (\d+) compat", text)
if not m:
    errs.append("checklist item 5 carries no parseable census claim (the re-pin must keep the sentence shape)")
elif tuple(int(g) for g in m.groups()) != tuple_want:
    errs.append(f"checklist item 5 says {tuple(int(g) for g in m.groups())}, the rendered config answers "
                f"{tuple_want} (total, model_name rows, lane:*, route:*, compat aliases)")
m2 = re.search(r"\((\d+)-id radiance-only census = (\d+) rows \+ (\d+) aliases", text)
if not m2:
    errs.append("the live5 receipt carries no parseable census claim")
elif (tuple(int(g) for g in m2.groups()) != (want["total"], want["rows"], want["aliases"])):
    errs.append(f"live5 receipt says {tuple(int(g) for g in m2.groups())}, the render answers "
                f"{(want['total'], want['rows'], want['aliases'])} — the two claims must move in one commit")
print(";".join(errs) if errs else "census-ok")
sys.exit(1 if errs else 0)
PY
    cat >"$WORK/c5census.py" <<'PY'
import json, subprocess, sys
import yaml
cmd = ["helm", "template", "litellm", "charts/litellm",
       "--set", "domain=spencerslab.com", "--set", "clusterName=gpu",
       "--set", "bitwardenIds.litellm=test-uuid"]
out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
if out.returncode != 0:
    raise SystemExit(f"the litellm render failed — helm dependency update charts/litellm? "
                     f"{out.stderr.splitlines()[-3:]}")
cfg = None
for d in yaml.safe_load_all(out.stdout):
    if d and d.get("kind") == "ConfigMap" and "config.yaml" in (d.get("data") or {}):
        cfg = yaml.safe_load(d["data"]["config.yaml"])
if cfg is None:
    raise SystemExit("no ConfigMap carries config.yaml")
names = [str(e.get("model_name")) for e in (cfg.get("model_list") or [])]
# Era-tolerant lane classifier (cf-205 C08, D-P34/D-P35): pre-rename rows are lane-*,
# C08 renames them to lane:<name>; the ruled hyphen fallback keeps the lane: prefix, so
# both spellings above cover every sanctioned shape. The census COUNT is rename-invariant.
lanes = [n for n in names if n.startswith(("lane-", "lane:"))]
routes = [n for n in names if n.startswith("route")]
aliases = len((cfg.get("router_settings") or {}).get("model_group_alias") or {})
print(json.dumps({"total": len(set(names)) + aliases, "rows": len(set(names)),
                  "lanes": len(lanes), "routes": len(routes), "aliases": aliases}))
PY
    census=$(python3 "$WORK/c5census.py") \
      || fail "c5: the rendered census could not be read (harness fault, not a contract red)"
    python3 "$WORK/c5check.py" "$SELF" "$census" \
      || fail "c5 (cf-205): the ai-router census this suite states no longer matches the render — re-pin the checklist text with the chunk that grew the route surface (reason above; the pytest census arm owns the row set). The cf-205 C09 window CLOSED at cad821a1d; the C10/C11 eras are CATALOG/doctrine-side and never move this RENDER census; cf-255's merged Swift pair grew it 88->92 and the cf-205 C12 wave re-pinned prose+live5 TOGETHER to 92/81/11/70/11 (chunks/C12.md Tests-1, render-derived) — any mismatch from here on is drift, not a designed window"
    python3 - "$SELF" "$WORK/c5-planted.sh" "$WORK/c5-planted2.sh" <<'PY' \
      || fail "c5 teeth harness: could not build the planted copies"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
# Bump the census digit in the checklist sentence itself. A regex (not a
# literal carrying today's numbers) is required: the literal would match this
# teeth block's own source line before anything else, so the "plant" would edit
# the harness and leave the sentence intact — a vacuous tooth that reads green
# until the first census re-pin, when it starts false-failing. The digit-anchored
# pattern skips the checker's own `(\d+) ids = the …` source for the same reason.
pat = re.compile(r"(\d+)( ids = the \d+ model_name rows)")
if not pat.search(text):
    print("c5 teeth: no census sentence to bump — re-anchor the plant via the test session")
    sys.exit(1)
stamped = pat.sub(lambda m: f"{int(m.group(1)) + 1}{m.group(2)}", text, count=1)
if stamped == text:
    sys.exit(1)
open(sys.argv[2], "w", encoding="utf8").write(stamped)
# Second plant (chunks/C12.md Tests-1 "teeth twice"): WRONG-SLOT digit — the
# total stays truthful, the lane count inside the tuple moves. A total-only
# bump could be waved through by a checker that only re-reads the first digit;
# the lane-slot plant proves every tuple member is graded. The digit-anchored
# pattern skips the checker's own escaped source (a ")" precedes its "lane:").
pat2 = re.compile(r"(\d+)( lane:\* \+ \d+ route)")
if not pat2.search(text):
    print("c5 teeth: no lane-slot digit to move — re-anchor the plant via the test session")
    sys.exit(1)
slot = pat2.sub(lambda m: f"{int(m.group(1)) - 1}{m.group(2)}", text, count=1)
if slot == text:
    sys.exit(1)
open(sys.argv[3], "w", encoding="utf-8").write(slot)
PY
    if python3 "$WORK/c5check.py" "$WORK/c5-planted.sh" "$census" >/dev/null 2>&1; then
      fail "c5 teeth: a planted stale census still passed — the census arm is text-blind"
    fi
    if python3 "$WORK/c5check.py" "$WORK/c5-planted2.sh" "$census" >/dev/null 2>&1; then
      fail "c5 teeth: a planted WRONG-SLOT lane digit still passed — the census arm grades only the total"
    fi
    ok "c5: the /v1/models census the checklist states ($census) matches the rendered config exactly, and BOTH plants (stale total, wrong-slot lane digit) redden the same checker (cf-205 C02/C03/C07/C08/C09/C12 re-pin law)"
  fi
fi

# =============================================================================
# LIVE ARMS (LITELLM_LIVE=1; offline = skip with named notes — CI-safe)
# =============================================================================
if want live; then
  if [ "${LITELLM_LIVE:-0}" != 1 ]; then
    skip "live arms skipped: set LITELLM_LIVE=1 with AI_ROUTER_URL + LITELLM_MASTER_KEY at the Deployment stage (checklist: bash tests/services/ai-router-contract.sh checklist)"
  else
    URL="${AI_ROUTER_URL:-https://ai-router.$DOMAIN}"
    [ -n "${LITELLM_MASTER_KEY:-}" ] || fail "live: LITELLM_MASTER_KEY must be exported (never committed; owner leg 1 minted it)"
    code=$(curl -sS -o "$WORK/models-naked.json" -w '%{http_code}' --max-time 30 "$URL/v1/models" || echo 000)
    [ "$code" = 401 ] || fail "live5 (auth): unauthenticated /v1/models answered $code, want 401 (master key live, crowdsec/allowlist still in front)"
    curl -sS -o "$WORK/models.json" -H "Authorization: Bearer $LITELLM_MASTER_KEY" --max-time 30 "$URL/v1/models" \
      || fail "live5: authenticated /v1/models fetch failed"
    python3 - "$WORK/models.json" <<'PY' || fail "live5 (OQ-8): colon/alias surface check failed (reason above)"
import json, sys
ids = [d["id"] for d in json.load(open(sys.argv[1]))["data"]]
dupes = {i for i in ids if ids.count(i) > 1}
if dupes:
    print(f"DUPLICATE-IDS on live /v1/models: {sorted(dupes)}"); sys.exit(1)
colons = [i for i in ids if ":" in i]
print(f"live-ok: {len(ids)} ids, {len(colons)} colon-spelled — colon verdict: {'ALIVE' if colons else 'DEAD, run the hyphen sweep'}")
sys.exit(0 if colons else 1)
PY
    # [2026-12-13 sync (D-P40 law): cf-255's era graded this census as 82 ids =
    # 71 rows + 11 aliases on ITS base (the Swift PAIR grew 78 -> 82); the merged
    # render's figure re-pins with the C12 wave — transient-stale by ruling.]
    ok "live5: /v1/models answers 401 unauthenticated; every alias+lane-group id appears exactly once with the key (99-id radiance-only census = 88 rows + 11 aliases, D42a/AM-25a + cf-259 Q12/D18 77-row grammar, re-pin era of 2026-12-14)"
    skip "live items 1-4 + 6-12 are MCP/curl-with-payload probes documented verbatim under 'checklist'; item 13 is the owner-leg-1 delivery VERIFY (four live LOGIN items — key/salt/pg/sso — plus ES x2 Synced, CNPG Ready, SSO 302 + zero-DB-row posture) and lands BEFORE items 5-12/15a (a not-yet-keyed router 401s misleadingly); item 14 is the go/no-go line; item 15 is the /metrics label-census (D25) gate run before item 14"
  fi
fi

printf 'PASS: cf-179 transition-contract static checks (%d ok)\n' "$checks"
