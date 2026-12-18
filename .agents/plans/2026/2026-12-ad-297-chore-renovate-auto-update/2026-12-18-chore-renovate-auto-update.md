# PLAN: Renovate Auto Update (AD-297)
feature: 2026/2026-12-ad-297-chore-renovate-auto-update
card: `CARD.yaml` — this run's card snapshot (read order position 2). Request: Renovate PRs arrive as DRAFTS; the dependency-manager (AD-296 §G) triages each and flips SAFE ones ready-for-review; a four-package shortlist (openchamber, opencode, renovate, keycloak) auto-merges once ready via owner-side renovate/Forgejo config only; everything else holds for human review; the owner-email leg is AD-206's — this card only makes the merge event observable to it.

## Goal
Make every Renovate PR on this repo open as a draft, gate it through the dependency-manager's nightly assessment (SAFE → ready-flip), and let a vetted shortlist auto-merge once ready via owner-side config only — never an agent merge. Leave the approved+merged event observable so AD-206 can fire the owner email from it, without building that leg here.

## Out of scope
- The owner-email/notification machinery itself (AD-206 owns it; zero AD-206 surface exists in-repo today — this card ships a contract boundary, not an integration).
- Any agent-side merge path: merging stays owner-side renovate/Forgejo config (AGENTS.md never-merge law binds; card §E).
- Branch protection / required-checks configuration (owner leg — the plan names the mechanism, the owner applies it).
- Changing `ignoreTests: true`, the existing four automerge packageRules, or any other live owner ruling beyond what the batched round answers (Q4/Q5).
- Rebase/title-rename triggers (`rebase!` — incompatible with draft PRs per RESEARCH Q1, unused here).

## Key facts this plan rests on (from RESEARCH.md — authority; EXPLORE.md — grounding)
- The key is **`draftPR`** (never `useDraftPR`); on Forgejo drafts are **title-prefix** PRs (`WIP: `), no native draft field (RESEARCH Q1).
- Ordering is **race-free by construction**: Forgejo refuses to merge WIP PRs (even scheduled merges) and never re-evaluates on a title change, so a draft + `automerge: true` combination simply fails to schedule until the ready-flip; Renovate's next daily run merges (RESEARCH Q3). Latency after flip: up to ~24 h (cron `17 6 * * *`).
- `ignoreTests: true` makes Renovate's own CI-green gate vacuous — "CI green" must come from **Forgejo branch-protection required checks** (RESEARCH contradictions; owner leg, Q6).
- The dependency-manager's forge reach is capped at PR comments today (`pipeline-role-dependency` hard rule); the ready-flip is a **contract change** riding AD-296 C12's design (cite `.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/chunks/C12.md`, never restate). Mechanically it needs no new permission: the agent's allowed curl channel (`git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*`, agent source lines 170-175) already covers `PATCH /pulls/{index}` (title edit — not merge/close/rebase).
- `global-forgejo.update_pull_request` has no draft/title-draft param — the curl shell channel is the only in-repo mechanism (EXPLORE §3-4).

## Commands
- renovate.json parse: `jq . renovate.json`
- Renovate config validation (global-renovate MCP): `validate_config` + `lint_config` on the edited `renovate.json`; `test_package_rules` with hypothetical deps `@openchamber/web`, `@opencode/cli`, `ghcr.io/renovatebot/renovate`, `keycloakx` (assert the intended draftPR/automerge verdicts)
- rulesync currency: `rulesync generate --check`
- agent contract suites: `bash tests/agent-dependency-manager/*` and `tests/agent-perms/*` (per-directory invocation, repo idiom)
- grep arms: shortlist rule presence + never-merge hard rule intact (per-chunk files)
- No unit suite, no helm: helm commands do not apply (no chart/service surface — 0 containers/charts/services touched).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | renovate.json — global `draftPR: true` + shortlist automerge packageRules | S | 1 | [] | none — standalone config file |
| C02 | dependency-manager ready-switch contract change (AD-296 C12 interlock) | M | 1 | [] | none — different subsystem (agent contracts vs renovate config); C01 needs no contract text and C02 no config |
| C03 | merge-observability contract note + owner-legs runbook (AD-206 boundary) | S | 2 | [C01, C02] | the note and runbook describe the END STATE C01/C02 land (draft config + ready-flip duty); writing them first would document an unlanded design |

## Wave order
1. C01, C02 (independent; run in id order)
2. C03

## Risks / assumptions
- **Owner-ruling collisions** (EXPLORE gotchas): openchamber/opencode pins sit in the coder-template class ruled never-automerge 2026-12-06; the renovate image pin is deliberately in no automerge list (renovate.yaml header); keycloak already has live automerge rules. The shortlist rules must reconcile, not silently override — pending batched-round answers Q3/Q4/Q5; until answered, the shortlist rule set is gated (see Open questions).
- **Forgejo 17 native draft flag** (RESEARCH open Q3): design does not depend on it — title-prefix is the designed mechanism on both the Renovate source and the live lab API.
- **~24 h post-flip merge latency** is accepted (daily cron); faster paths are owner-side manual merge or workflow_dispatch.
- **Planning HITL: NOT triggered** — file lists carry 0 containers/charts/services (threshold ≥4): `renovate.json`, two `.rulesync` contract sources, generated output, one notes file. Deployment HITL stays on (default).

## Open questions
All resolved in the single batched round (2026-12-18, owner answers); folded into DECISIONS.md and the chunk files:

- **Q1 (Type).** RESOLVED: `chore` — plan approved as written.
- **Q2 (title-flip grant).** RESOLVED: YES — bounded flip (strip `WIP: ` on SAFE shortlist PRs via the existing curl channel, contract change riding AD-296 C12). C02 lands.
- **Q3 (approval semantics).** RESOLVED: ALL FOUR auto-merge once ready (flip-as-approval for every shortlist member). Owner note: surprised keycloak had automerge ("I've been merging them") — its live rules stand as the coverage, reconciled not duplicated; the renovate image pin NEEDS a new automerge rule.
- **Q4 (ruling conflicts).** RESOLVED: the card supersedes for exactly the four named packages; new rules cite AD-297 in their descriptions.
- **Q5 (live automerge rules).** RESOLVED via research (owner asked for community practice): the prevailing pattern is per-package opt-in automerge guarded by required checks — nobody strips existing automerge rules when adding a draft/triage gate; scrutiny-needing packages carry explicit `automerge: false`. Taken: KEEP the four live rules untouched (flip becomes their gate).
- **Q6 (required checks).** RESOLVED: runbook defaults to the existing PR CI lanes (aislop + tests); owner picks the exact set at apply time.
- **Q7 (AD-206 trigger).** RESOLVED: Forgejo Actions workflow on `pull_request: closed` ONLY — no webhook; API/trailer reads stay as cross-checks.

## User-owned steps (never-merge law)
- Owner applies branch-protection required checks on `main` (default: existing PR CI lanes — Q6) and enables the AD-206 Actions trigger workflow (Q7).
- Owner reviews and merges this ticket's PR; landing on `main` is the user's decision alone.
- Owner decides AD-206's consumer side (email trigger) once the observable contract lands.