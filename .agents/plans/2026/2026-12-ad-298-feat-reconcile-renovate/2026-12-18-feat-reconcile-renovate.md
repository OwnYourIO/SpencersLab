# PLAN: Reconcile Renovate (AD-298)

feature: 2026/2026-12-ad-298-feat-reconcile-renovate
card: AD-298 `9qPhRvSKzpJw48tAc` (no `CARD.yaml` in this folder — the coord records the card facts here from the launch brief)

## Goal

Give the scheduled reconciler a standing duty: on its Reconcile iteration, sweep the forge's open PRs through the `readonly-forgejo` grant it already holds, identify renovate-authored PRs, and for each untracked one create a card in **Low Priority** carrying the PR link and dep facts so the dependency-manager lane (AD-296 §G) can consume it — and, per the user's Q3 ruling, align the dependency-manager contract so the card queue and the forge-PR walk are reconciled in the same ticket. The implementation surface is DOCTRINE — amendments to `.rulesync/skills/boards/SKILL.md`, `.rulesync/skills/pipeline-role-dependency/SKILL.md` and `.rulesync/subagents/agent-dependency-manager.md`, regenerated via rulesync; all loop files stay byte-frozen.

## Out of scope

- Loop files (`.agents/loops/card-reconcile.md`, `.agents/loops/renovate-followup.md`, `.agents/loops/pipeline-worker.md`) — loopFingerprint rotation is owner-owned; the reconcile duty rides the boards skill the loop already delegates to (its tick text: "load the boards skill and run exactly one Reconcile iteration per its Reconcile section" — verified, the duty rides cleanly).
- Permission rows: the reconciler's `dev-boards*` wildcard already grants `create_card`; `readonly-forgejo*` already granted (AD-272); `agent-dependency-manager`'s permission block is untouched by C02 (body/description prose only).
- `renovate.json`, `.forgejo/workflows/renovate.yaml`, `scripts/provision-board.py` — none change here.
- The plugin-side precompute alternative (RESEARCH R1.2) — rejected; the reconciler's own typed read is the within-grant shape.
- AD-297 (draft intake) and the `PRs`-field roster apply (AD-296 C04) — owner legs; this plan is draft-agnostic and ships the text-scan degrade.

## Key decisions (detail in DECISIONS.md)

- **Detection**: client-side filter `head.ref.startsWith("renovate/")` (primary, config-owned) ∧ `user.login` as corroboration. Labels unusable (measured `labels: []` on every live renovate PR). No server-side author/head filter exists.
- **Sweep bounds**: one `list_repo_pull_requests({owner:"CuratedForest", repo:"SpencersLab", state:"open", limit:100})` per tick (one page); `len == limit` = truncation → report-named skip; ONE retry then fail-open; ≤ five creations per tick; cadence = per tick; report line `sweep=<renovate>/<untracked>/<created>/<skipped>`.
- **Tracked-check (Q4, answered)**: text-scan the Low Priority list live each pass (PR number / `renovate/` branch in title+description); the `PRs`-field steady state is named alongside and activates when the owner's AD-296 C04 apply lands. Never a remembered set.
- **Low Priority pickability (Q2, answered)**: coord pickup IS the consumption mechanism — no gating label; created cards self-describe the work.
- **Card content (Q5, answered)**: PR number + branch + whole PR link + dep name/versions in title and description; cites AD-296 §G + AD-297, never restated; no `parent_id`, no lineage edge, no labels.
- **Contract alignment (Q3, answered — deviation from the plan's deferral guess)**: the dependency-manager contract edit RIDES THIS TICKET (C02): the walk stays forge-PR-driven (source of truth for work); the Low Priority cards are named as the per-PR tracking/queue artifact the reconciler mints, and both texts cite each other so the queue and the walk cannot drift.

## Commands

- test: `bash tests/ad-298/surface.sh` (new — pins C01 + C02 amended sentences)
- lint: `rulesync generate --check` (verified clean at plan time 2026-12-18; must pass after regen)
- smoke: `rulesync generate` twice — second a no-op (idempotence); `git diff --stat` shows only the three sources + their generated mirrors + the new test; `git diff --exit-code .agents/loops/ renovate.json .rulesync/subagents/agent-card-reconcile.md` empty
- regression: `bash tests/boards-deps/surface.sh` (existing boards-skill grep contracts stay green)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Boards-skill amend: reconciler renovate sweep + Low Priority card-creation exception | M | 1 | [] | single subsystem; source + generated mirror land in one commit |
| C02 | Dependency-manager contract align: card queue ↔ forge-PR walk reconciliation (Q3) | M | 1 | [] | INDEPENDENT of C01 (different subsystems, disjoint generated mirrors) — run in id order; the writer-overlap law serializes them anyway |

## Wave order

1. C01, C02 (independent; run in id order — C01's Reconcile-side text cites the queue relationship C02 lands in the contract, so id order reads better than reverse)

## Risks / assumptions

- The amended bounds sentence must not contradict the untouched line-312 Provenance sentence — the amendment extends the bounds list at its home; line 312 keeps pointing at it.
- `tests/cf194/c04-boards-size.sh` pins section-heading shape — amendments add text INSIDE existing sections, never new headings.
- C02's prose edit must not touch `agent-dependency-manager.md`'s permission block (A24 census grades it; body/description only — a permission-line diff is a FAIL).
- Assumption: the reconciler's first live sweep fire is deploy-adjacent observation, not a repo leg.

## Open questions

All five resolved in the user's batched round (2026-12-18, QUESTIONS.md rows 13-15); none remaining.

- **Q1 (Type).** RESOLVED: `feat` confirmed — slug surfaces stand.
- **Q2 (Low Priority pickability).** RESOLVED: coord pickup is fine — no gating label; created cards self-describe.
- **Q3 (AD-297 §C alignment).** RESOLVED — deviation from the deferral best guess: ALIGN HERE; the contract edit rides this ticket as C02.
- **Q4 (Tracked-check shape).** RESOLVED: text-scan now, `PRs`-field steady state named alongside, activated on the owner's AD-296 C04 apply.
- **Q5 (Created-card edges).** RESOLVED: no `parent_id`, no lineage edge, no labels; PR link + dep info + AD-296/AD-297 cites in the description.