# PLAN: Implement LiteLLM — ai-router: an alias front for the gpu-ai fleet (parallel host, transition-gated)
feature: 2026/2026-12-cf-179-feat-implement-litellm
card: `CARD.yaml` — BOARD RUN (AD-179, read order position 2; snapshot, never a freeze; schema home: the wekan-mcp skill's CARD.yaml section).
rework: 2026-12-09 batched-round absorption (owner answers = dated record; DECISIONS D14–D20 supersede the pre-round best guesses D4-clause/D5/D6/D7-best-guesses).

## Goal
Stand up **`charts/ai-router`** — a house-style bjw-s app-template LiteLLM Proxy chart (DB-less, Git-owned config) on its OWN new public host `ai-router.spencerslab.com` (Application/Service `gpu-ai-router`) — whose stable `route:*` aliases carry per-agent defaults (thinking budgets, class priority) and whose config implements the owner's card-req-4 ruling: **full context-window auto-routing with the rung fallback chain 262144→524288→1048576**. Merging this branch changes NOTHING for existing consumers: `llama.spencerslab.com`, llama-swap, Open WebUI and every client keep their current path; moving consumers onto the aliases + the new endpoint is the owner's separate, gated TRANSITION phase (follow-on card T1).

Out of scope (explicit, post-round): any public-host re-point or in-run cutover (OQ-1 flipped — llama/llama-swap untouched); deletion of the 8 `body.priority` catalog trios (OQ-5 flipped — they stay through the transition, inert-but-harmless until clients move); Open WebUI retarget + key wiring (OQ-1/D18 — T1 facts); the loop runner-literal move (ruled 2026-12-09, **effective at transition** — moving it now would brick the reconciler, D17); Postgres / `store_model_in_db` / virtual keys / spend / admin UI / `/ui` host split (card T2); llama-swap lane retirement (card T3); any edit to `~/.config/opencode/opencode.json` (owner-only, U-5); chart version bumps after creation; merging/PR landing (owner).

## Commands
Repo validation contract (no unit-test suite; every chunk's dev runs these, review re-runs as step 1). `export PATH=$HOME/.local/bin:$PATH` first — without it pytest mass-skips its helm-guarded suites.
- chart: `helm dependency update charts/ai-router && helm lint charts/ai-router && helm template ai-router charts/ai-router --debug --set domain=spencerslab.com --set clusterName=gpu --set bitwardenIds.litellm=test-uuid`
- sentinel sweep: `helm template ai-router charts/ai-router --set domain=spencerslab.com --set clusterName=gpu --set bitwardenIds.litellm=test-uuid | grep -E 'OVERRIDE_(VIA|NEEDED)' && echo FAIL || echo ok` (must print `ok`)
- suites: `python3 -m pytest charts/ai-router/tests -v` · `python3 -m pytest charts/llama-swap/tests -v` (must stay green — llama-swap surface unchanged)
- service suites (per-directory, basenames duplicate): `bash tests/services/ai-router-trio.sh` · `bash tests/services/ai-router-contract.sh` · `bash tests/services/llama-cutover.sh` (stays green — the untouched-host family law) · `bash tests/services/litellm-dashboards.sh` · `bash tests/litellm-catalog/surface.sh`
- agent-context surfaces: `bash tests/pipeline-models/surface.sh` · `bash tests/cf179-router-doctrine/surface.sh` · `bash tests/cf178-model-routes/surface.sh` · `bash tests/cf178-loops/surface.sh` · `bash tests/cf178-hop/surface.sh` · `bash tests/cf178-reconcile/surface.sh` · `bash tests/cf140-drift/surface.sh` · `bash tests/card-reconcile/surface.sh` · `bash tests/agent-board-coord/agents-md.sh`
- generated surfaces (after any `.rulesync/**` edit): `npx rulesync generate && npx rulesync generate --check`
- quality gate: `npx aislop ci --changes` (plus the `comment-slop` posture on touched comments)
- goldens: extract-and-render recipe (TEST_SPEC §1), normalized-YAML equality — never bytes.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | `charts/ai-router` chart machinery (workload, ConfigMap dir-mount, ExternalSecret, D-8 scrape, starter config) | M | 1 | [] | — |
| C02 | Full LiteLLM config: lane deployments, `route:*` aliases (incl. `route:large-context`), D15 fallback chain + health-check routing, passthrough, metrics/timeouts + config suites | L | 2 | [C01] | config is the chart's root values + helpers; goldens need the ConfigMap template |
| C03 | NEW trio seats: gpu `charts:` key `ai-router`, NEW gpu subdomain block (public + clusterBase, 2 h transport inherited), proxy-local hub entry (API-only, no SSO), `custom-values/gpu` UUID leg | M | 3 | [C01, C02] | seats render against the finished chart+config; `llama` family byte-frozen by the same chunk's greps |
| C04 | Client catalog ADD-only: `route:*` alias rows + key env-interp; trios and all existing rows untouched (D16) | M | 3 | [C02] | rows must name the final alias ids; the parity test reads the rendered config |
| C05 | Agent-context prose: ai-router topology, provisioned-alias note, D15 doctrine amendment + D17 ruling recorded (no route flip, loop row untouched), rulesync regen | M | 4 | [C04] | prose describes the shipped config/catalog shape; regen + pin verification ride the final text |
| C06 | Grafana: inline-`json:` LiteLLM dashboard in `services/monitoring` (requests/tokens/**fallbacks by design**/deployment-state by `model_group`×`model_id`) | S | 3 | [C02] | panels group on the alias names fixed by the config |
| C07 | Transition contract: `tests/services/ai-router-contract.sh` (static "nothing-moved" arms green now; gated live arms) + 11-item live-validation/owner checklist incl. the OQ-8 colon verdict + T1 scope list | M | 4 | [C03, C04] | asserts the shipped seats + catalog and gates the owner's transition on the live probes |

C03, C04, C06 are mutually independent (wave 3, run in id order). C05 and C07 are independent of each other (wave 4).

## Wave order
1. C01
2. C02
3. C03, C04, C06 (independent; run in id order)
4. C05, C07

## Follow-on cards (coordinator mints post-approval — Inbox + `parent_id` + `fixes` edge, boards follow-up protocol)
1. **T1 — TRANSITION: consumers to ai-router.** Scope: project `.opencode/opencode.jsonc` gpu-ai `baseURL` → `https://ai-router.spencerslab.com/v1` + the machine-local `~/.config/opencode/opencode.json` row (OWNER leg, U-5 shape); clients/pipeline move to `route:*` aliases (pipeline-models routes-table flip to alias ids + the pin re-pins, loop runner literal → `gpu-ai/route:runner` **per the dated owner ruling of 2026-12-09** (D17), loud-502 prose retired path-wide); delete the 8 `body.priority` trios (D16's second half); Open WebUI `openaiBaseApiUrl` → `gpu-ai-router` + in-cluster `secretKeyRef` of the router Secret (D18); Pictaria in-app config re-point (owner); C07 checklist items 5-11 green BEFORE the first consumer moves.
2. **T2 — LiteLLM stage 2: Postgres + zero-restart tuning.** Scope: `store_model_in_db`, virtual keys per consumer (replaces the shared master key), spend tracking, admin UI + the `/ui`-vs-`/v1` host/path split decision, the v1.103.0 YAML-vs-API ownership trap (RESEARCH Q2 doc pointer), `LITELLM_SALT_KEY` immutability, migration-Job ArgoCD hooks (official-chart precedent S20).
3. **T3 — llama-swap lane retirement.** After T1 proves stable: vision/whisper child supervision decision (native vs relocate), `peers.strata` hop + gpu-ai `ai-llama-swap`/`llama` ingress entries removal, llama-swap chart/goldens/tests retirement plan, models-PVC disposition decision (8 gpu-radiance* lanes mount it — never rename under it).

## Risks / assumptions
- **Merging changes nothing for consumers** (machine-checked by C07 static arms): the only new live surface is `ai-router.spencerslab.com`, which no client uses until T1. The whole-branch atomicity note from the pre-round plan is REPLACED by this stronger one.
- **D15 doctrine amendment is scoped**: loud-502 stays live law on the llama-swap path (every client's path this run); the router path hides/cools resting lanes behind the chain. If the pipeline-models prose amendment reads ambiguously, that is a plan-level finding (C05 AC4 greps both halves).
- **Token-count cost + fallback firing are unverifiable offline** (pre-call checks count per-request): the cost figure, chain-fire proof, and cooled-lane proof are C07 live checklist items; owner accepts the tail-latency/cardinality risks with the ruling.
- **Colon alias names UNCONFIRMED in LiteLLM** (RESEARCH Q1): verdict at C07 item 5; hyphen fallback is a mechanical sweep (C02/C04/C05 keep the block contiguous for it).
- **`extra_body.priority` channel** has open upstream aliasing bugs (S42): render-shape pinned in C02, wire-arrival proven at C07 item 7.
- **Master key mandatory**: nothing boots without it; Bitwarden item `litellm` + UUID is owner leg 1. Absent UUID ⇒ merge-safe (boot fails loud on the new host only).
- **Pictaria in-app config** is not repo state — re-verification rides T1 (D19), not this run.
- **4 `[live-unprobed]` facts** (FRICTION) re-probed by agent-test + C07; gpu-ai cluster stays git-only this run.

## Owner legs (agent-owned: none of these)
1. Mint the Bitwarden item `litellm` (custom field `api_key`, `sk-…` value) and return its UUID for `custom-values/gpu/prod-values.yaml` (OQ-2/D8).
2. Live validation of ai-router per the C07 checklist once merged+synced (items 1-11), incl. the colon verdict; then the T1 go/no-go call.
3. Machine-local provider configs (this + other workspaces): `~/.config/opencode/opencode.json` gpu-ai row (+ `gpu-moe` disposition U-5) — at T1, never before.
4. Live Grafana sync check of the new dashboard (same posture as `radiance-fleet`).
5. PR creation/merge (AGENTS.md hard rules; the coord-pr variant pushes the branch + opens the PR at the Deployment stage); any loop/scheduler toggle or fingerprint (unchanged — D17 does NOT touch the live loop row this run).

## Open questions
None — the 2026-12-09 batched round answered every OQ (recorded in STATE.json `q_round` + DECISIONS D14–D20). Residual unknowns (colon verdict, counting cost, `extra_body` wire arrival) are probe items with owners and deadlines in C07, not plan questions.
