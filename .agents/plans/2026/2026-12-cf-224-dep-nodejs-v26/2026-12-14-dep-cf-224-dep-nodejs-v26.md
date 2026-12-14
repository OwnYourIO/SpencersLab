# PLAN: AD-224 — Node.js v26 dependency-update legs (Renovate PR #91, docker.io/library/node)
feature: 2026/2026-12-cf-224-dep-nodejs-v26
card: `CARD.yaml` — the card this run holds (jpJzqiApgp5R9yP8M). Coordinator-written at kickoff; snapshot, never a freeze. Includes the OWNER NOTE (comment Ec9xhKWou93C7eimQ, 2026-12-12): prefer an existing changelog source — this is what makes the `changelogUrl` rule (C02) owner-endorsed, not optional.

## Goal
Land the repo-side implementation legs the AD-224 research named for Renovate PR #91 (node:22 → node:26 base bump at `containers/forgejo-host-runner/Dockerfile`): the atomic Dockerfile/comment/t1-test change, plus the link-only `changelogUrl` packageRule for `docker.io/library/node` with its t8 rule-count re-pin riding it. The research itself is DONE (`RESEARCH.md`); the merge decision stays human/owner-owned.

## Out of scope
- Merging/automerging PR #91 (human/owner-owned; the PR is Renovate's on branch `renovate/docker.io-library-node-26.x`).
- The `node22` act label in `charts/forgejo-runner/values.yaml:182` — it points at the baked act image, NOT this base; do not "fix" it (RESEARCH §Round 2).
- No `sourceUrl` override, no `versioning`/`extractVersion`, no top-level `fetchChangeLogs` (AD-207 trap; RESEARCH §Round 1).
- Dependency Dashboard issue #92 ("some dependencies could not be looked up") — pre-existing, own look someday.

## Commands
- test (C01): `bash tests/containers/forgejo-host-runner.sh` — the FULL suite (t1..t11) is the gate once the t1 node:26 and t4 hugo-0.172.2 re-pins land (owner OVERRIDE Q3 chose the t4 drive-by; verified at planning: t5–t11 green at the branch base, hadolint available and passing at t9).
- test (C02): `bash tests/services/forgejo-renovate.sh` — t8 green at 37 packageRules (currently red at 34-expected/36-found; the re-pin corrects both the pre-existing drift and this ticket's new rule, pair-whole law, same commit as the rule).
- lint: hadolint via the suite's t9 leg (`PATH=$HOME/.local/bin:$PATH`; skips gracefully when hadolint is absent — CI leg stands).
- config validation (C02): `global-renovate` MCP `validate_config` against the edited `renovate.json`.
- docker build: **CI-primary** — no docker daemon in agent sessions; the designed passing shape is `docker build => no-daemon, CI-deferred` (cf-77; suite t10). The forge `build-containers.yaml` fan on the pushed `-pr` branch is the build authority.
- quality gate: `aislop` per repo law before hand-back; `comment-slop` pass on the refreshed Dockerfile comment.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | node:26 base bump — Dockerfile line 17 + lines 33–34 comment refresh + t1 AND t4 test re-pins, ONE atomic change | S | 1 | [] | — (independent of C02: different files, different suites) |
| C02 | link-only `changelogUrl` packageRule for docker.io/library/node + t8 rule-count re-pin, ONE commit | S | 1 | [] | — (independent of C01) |

## Wave order
1. C01 and C02 — independent, run in id order. No data/interface coupling: C01 touches the container + its suite; C02 touches `renovate.json` + the forgejo-renovate suite.

## Risks / assumptions
- The 22→26 jump crosses two LTS generations; netlify-cli@27.29.0 engines (`>=22.13.0`, open-ended) admit 26 — runtime proof is the CI build + one real Hugo-pipeline deploy smoke (owner leg, post-merge; RESEARCH §Round 2 risk table).
- The Dockerfile lines 33–34 comment ("pinned base resolves to 22.23.4 … 22.x line") goes stale at 26 — refreshed inside C01 (comment-slop: why-comments must stay true).
- `26-bookworm-slim` exists (Renovate resolved it); same bookworm userland, `node` user, `/data` ownership contract unchanged.
- **Pre-existing reds at branch base** (verified by running both suites on the clean tree): container-suite t4 (hugo 0.151.0 vs 0.172.2) — repaired IN C01 by the owner-ruled drive-by re-pin (Q3 OVERRIDE; assertion-side only, the Dockerfile pin is already correct); forgejo-renovate t8 (36 rules vs 34 expected) — repaired BY C02's re-pin to 37. No other latent reds: t5–t11 verified green at the base, hadolint available and passing.

## Open questions
All three resolved in the batched round (2026-12-14); answers folded in; plan APPROVED.

- **Q1 (plan, RESOLVED YES). Adopt the `changelogUrl` rule for docker.io/library/node as C02 (not optional)?** — answer: YES — C02 stands as planned (link-only `changelogUrl` → nodejs/node GitHub Releases, owner-note-endorsed).
- **Q2 (plan, RESOLVED YES). t8's new expected count 37, message rewritten to record the drift repair (34→36 pre-existing + this rule)?** — answer: YES — C02's t8 re-pin message carries the drift-repair derivation.
- **Q3 (plan, RESOLVED — OVERRIDE). The pre-existing container-suite t4 red (hugo pin drift) stays out of scope?** — answer: OVERRIDE — fix it IN C01 (re-pin the t4 assertion 0.151.0 → 0.172.2, verified against Dockerfile:23 `ARG HUGO_VERSION=0.172.2`); C01's validation runs the FULL container suite as the gate.