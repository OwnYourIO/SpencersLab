# PLAN: Research dependency update: Update Helm release seaweedfs to v4.57.0 (AD-235, PR #61)
feature: 2026/2026-12-ad-235-dep-seaweedfs-v4-57-0
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Research Renovate PR #61 (helm dep `seaweedfs` 4.50.0 → 4.57.0, branch `renovate/seaweedfs-4.x`) in two rounds — Round 1: is there a viable external changelog source and what Renovate config shape fills the gap; Round 2: what changed 4.50 → 4.57.0, what is high-risk for THIS lab's deployment, and the merge recommendation — then deliver the findings as a comment on PR #61. If Round 1 confirms the changelog rule has a gap (link-only ceiling), ship the standing add-without-asking rule enrichment in the same run.

**Research stage (Q1 answer):** the rounds' research is commissioned — the coordinator launches `agent-research` (model `route:research-easy`) BEFORE C01; it writes `RESEARCH.md` at the folder root with Round 1 + Round 2 findings. C01 consumes that file: PR grounding, pin-surface sweep, lab-deployment risk grounding, and the synthesized recommendation.

## Out of scope
- Bumping `charts/seaweedfs` (Chart.yaml dependency version / Chart.lock) — the merge decision on PR #61 is human-owned; this run changes no deployed version.
- Merging or commenting-as-review on PR #61 beyond the single findings comment (merge is the owner's).
- Any cluster mutation, ArgoCD sync, or `weed shell` work (Deployment unchecked; agent tier has no pod exec anyway).
- The run's OWN branch push + PR creation — coord end-state on the `-pr` lane, not a chunk.

## Commands
- test: `bash tests/renovate/chart-yaml-legs.sh` (renovate.json contract census/shape legs; hermetic, no network)
- lint: `PATH=$HOME/.local/bin:$PATH helm lint charts/seaweedfs && PATH=$HOME/.local/bin:$PATH helm template charts/seaweedfs` (sanity — chart untouched by this run)
- renovate config validation (only if renovate.json changes): `global-renovate` MCP `validate_config` with INLINE `configContent` (isolated filesystem — `configPath` fails; AD-214 friction lesson: transfer bytes forge→execute, never hand-typed base64)
- quality gate: `npx aislop` on touched files before hand-back (CI runs `aislop ci --changes`)

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Synthesize: PR grounding + pin sweep + lab-risk grounding + recommendation over RESEARCH.md | M | 1 | [] | RESEARCH.md (agent-research stage) is its input, written before the wave starts |
| C02 | Conditional: seaweedfs changelog-rule enrichment + test legs (standing policy) | S | 2 | [C01] | the rule shape is only decidable from the Round 1 verdict |
| C03 | Deliver: post the Round 1+2 findings comment on PR #61 | S | 3 | [C01, C02] | the comment reports the research AND whether a rule change shipped |

## Wave order
0. agent-research stage (coord-launched, `route:research-easy`): writes `RESEARCH.md` — Round 1 + Round 2 findings with sources. Not a dev chunk; no STATE.json chunk row.
1. C01 (consume + ground + recommend; appends its synthesis to `RESEARCH.md`)
2. C02 (config + tests; no-op-with-record if the verdict is "notes embed fine")
3. C03 (single external write; last so it can reference C02's outcome)

## Risks / assumptions
- **4.50 → 4.57.0 crosses the known breakage window**: chart 4.35→4.50 broke every CSI/FUSE mount (precedent `.agents/plans/2026-10-25-debug-seaweedfs-csi-vac-http.md`); the `seaweedfs-debug` skill says re-verify on bump. Round 2 grounds risk in the lab's actual deployment (Loki chunks+index on SeaweedFS, CSI mounts on other clusters, admin `allowInsecureBind`, EC encode disabled) — reported **informationally** (Q4 answer); the recommendation line follows the findings rather than being gated on a needs-review verdict.
- **Tag-family mismatch is the live hypothesis for Round 1**: upstream GitHub releases are tagged `4.57` (no `v`, no patch — verified 2026-12-15 against the releases API; latest is `4.58`), while the dep version is `4.57.0`. The existing renovate.json rule (index 14, D35) carries `sourceUrl` + `versioning: semver-coerced` but no `changelogUrl`. Whether `semver-coerced` bridges `4.57` → `4.57.0` in the 45.28.5 release matcher decides embedded-notes vs link-only-ceiling — ground the verdict in the LIVE 45.28.5 source, not the 44.181.5 bundled validator.
- **PR #61's own facts** (Updates table, `<!--renovate-debug:-->` footer = running Renovate version) are read via `readonly-forgejo`, never assumed.
- **Test census pins**: `tests/renovate/chart-yaml-legs.sh` k11 pins `changelogUrl` census at 9 and the D35 leg pins exactly 1 seaweedfs rule with that sourceUrl — any rule enrichment must re-pin those legs in the same chunk (the cf-214 count-re-pin lesson).
- **Comment posting** rides `global-forgejo` `create_issue_comment` (a PR comment is an issue comment); boundary = the mounted PAT's write scopes. If the write is refused, record it and stop — no fallback path.

## Open questions
All four were asked in the batched round and answered; the plan below already rests on the answers.

- **Q1 (plan). ANSWERED: launch agent-research** (not embed). A dedicated `agent-research` session (wave 0, `route:research-easy`) writes `RESEARCH.md`; C01 consumes it. Impact applied: wave-0 stage added, C01 re-scoped to synthesis.
- **Q2 (plan). ANSWERED: enrich the existing rule in place** — `changelogUrl` added to the index-14 seaweedfs packageRule, test legs re-pinned in the same chunk. Impact applied: C02 tasks fixed to the in-place shape.
- **Q3 (plan). ANSWERED: yes, one line** — the PR #61 comment mentions the rule change shipped on this branch. Impact applied: C03 task list.
- **Q4 (plan). ANSWERED: informational** — the CSI/mount risk is reported informationally; the recommendation line follows the findings (no needs-review gate framing). Impact applied: C03 composition + the risk row above.

## Verified grounding (plan-time facts, with evidence)
- `charts/seaweedfs/Chart.yaml`: wrapper `version: 2026.12.1`, dependency `seaweedfs 4.50.0` from `https://seaweedfs.github.io/seaweedfs/helm` — the single pin surface for this dep (no Dockerfile pin, no version-pinned test).
- `renovate.json` packageRules count = 41; seaweedfs rule at index 14: `matchDatasources: [helm]`, `matchPackageNames: [seaweedfs]`, `sourceUrl: https://github.com/seaweedfs/seaweedfs`, `versioning: semver-coerced`, no `changelogUrl`.
- seaweedfs GitHub releases tag family `X.Y` (e.g. `4.58`, published 2026-12-14) — releases API checked 2026-12-15.
- `tests/renovate/chart-yaml-legs.sh` k11: `shapeOk` pins 24 sourceUrl / 9 changelogUrl / 1 fetchChangeLogs-off over 41 rules; the D35 leg (≈line 336) pins exactly 1 seaweedfs sourceUrl rule.