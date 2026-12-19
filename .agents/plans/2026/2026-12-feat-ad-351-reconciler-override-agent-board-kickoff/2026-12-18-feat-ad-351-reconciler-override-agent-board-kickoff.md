# PLAN: Reconciler session override + card reuse; agent-board kickoff + board-mutation authority

feature: 2026/2026-12-feat-ad-351-reconciler-override-agent-board-kickoff
card: `CARD.yaml` — the card this run holds (adoRzAbGRjvftp8Kj / AD-351); request text, the three owner-directed amendments, five checklists, custom fields and the comment thread all ride there. Snapshot, never a freeze.

## Goal

Give the scheduled reconciler two powers it lacks today — overriding a card's tracked (lead) session row, and reusing an existing card before creating one — and give the `agent-board` intake assistant the authority the owner directed: kick off cards like the reconciler does, keep its session titled "Board Agent", and mutate labels / tick checkboxes on user request. All five asks are agent-machinery doctrine + plugin + permission-surface changes; no charts, services or containers are touched.

## Out of scope

- No fifth `pipeline_*` verb (names frozen — a rename re-pins rows, skill strings, agent bodies).
- No change to the card-runner registry's row shape or the `claimRun` re-point law beyond what the ruled mechanism requires (Ask 1).
- No board-structure mutation (lists, labels, checklists, rules) — the authority granted in Ask 5 is runtime agent behavior doctrine, not a board apply.
- No scheduler/loop-file changes; loop files stay byte-frozen.
- No changes to the coord family, `pipeline-models`, or the git hard rules.
- Merging to main / pushing the ticket branch beyond the run's `-pr` lane end state.

## Commands

Validation is the repo's test surfaces (no charts — `helm lint` does not apply):

- test (card-runner g-suite, node --test): `node --test tests/opencode/card-runner-registry.test.ts` — run from repo root; if the skill-doc readers resolve paths wrong, re-run from `tests/opencode/` (`node --test card-runner-registry.test.ts`). Covers g1 row shape, g4 claim/release, g5 four-verb inventory, g16/g17 reconcile legs (g17 byte-checks SANCTIONED_STOP_TEXT against the boards skill), g18 rename, g19 doctrine sync, g10 negative greps, g6 firewall.
- test (reconciler surface + K7 pin): `bash tests/cf178-reconcile/surface.sh` — K7 pins `agent-card-reconcile`'s parsed permissions to the 28-row baseline; the baseline moves ONLY under an owner ruling (mechanism (b) of Ask 1 would move it; mechanism (a) does not).
- test (agent-board surface): `bash tests/agent-board/surface.sh` — B1 permission census, B7 AGENTS.md parity, B8 label/tick postures; any Ask 3/4/5 edit reddens these until the suite moves in the same commit-set.
- test (permissions): `bash tests/agent-perms/surface.sh` — A25 floor parity (agent-board and the reconciler are EXCLUDED from the carrier census, so floor parity is unaffected, but the suite is the audit surface for permission edits).
- test (stop-text belts): `bash tests/cf254-agent-context-tuning/surface.sh` and `bash tests/cf251-pr-endstate/surface.sh` — s5/X4 byte-checks on SANCTIONED_STOP_TEXT; run whenever `reconcile.ts` or the boards skill's stop spelling is touched.
- lint/regen: `rulesync generate --check` (committed output current) after every source edit; `rulesync generate` then `git diff` to commit sources + generated twins together; second `rulesync generate` must be a no-op (idempotence).
- smoke: none (no deployable artifact; agent machinery lands via merge + next session pickup).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Ask 1 — reconciler session-override mechanism (plugin leg + doctrine) | L | 1 | [] | — |
| C02 | Ask 2 — card reuse before creation (scope + adoption meaning) | M | 2 | [C01] | Same file (boards SKILL.md Reconcile section) — writer-overlap ordering; and if the ruling leans on the C01 leg, C01 must land first |
| C03 | Asks 3+4+5 — agent-board authority package (kickoff spawn, stable title, label/tick authority) | L | 2 | [C01] | Shares `.rulesync/skills/boards/SKILL.md` and the permissions.md log with C01/C02 — writer-overlap ordering, not interface; one commit-set because the pin suites (agent-board B1/B7/B8, permissions.md cells, regenerated twins) must move together |

## Wave order

1. C01 (wave 1)
2. C02, C03 (wave 2; independent of each other in content, run in id order — both touch boards SKILL.md / permissions.md, and the pipeline's writer-overlap prohibition keeps one session on the tracked files at a time)

## Risks / assumptions

- **Pin-sync law (the scout's next_suggested, load-bearing):** any permission-row addition moves, in ONE commit-set: the `.rulesync/subagents/*` source, the regenerated `.opencode/agents/*` twin, the permissions.md matrix cell + dated-append log, and the pin suite that parses the rows (cf178-reconcile K7 for the reconciler; agent-board B1 for agent-board; agent-perms for the fleet). permissions.md:119 records the lesson.
- **g10 negative greps** bind lease vocabulary (`occupied/shared/Pipeline:/heartbeat`) across every card-runner file, comments included — new code/comments must not reintroduce those words.
- **g17/g5 byte-pins:** the four-verb inventory and the stop-text spelling must survive C01 (mechanism (a) adds an ACTION to the existing `pipeline_reconcile_state` schema, never a fifth verb).
- The batched-round answers are plan INPUTS: each ask's mechanism ruling lands inside one chunk's scope (C01 absorbs Ask 1's mechanism; C02 absorbs Ask 2's scope + adoption rulings; C03 absorbs Ask 3's spawn shape, Ask 4's title mechanism, Ask 5's reach) — a changed ruling is a plan edit, not a replan. The owner can overturn any answer on the card or the PR's Open questions boxes; each ruling stays an absorbable input, never a structural dependency.
- Ruled (batched round 2026-12-18, all nine at the planner's recommendations): Type = `feat`; Ask 1 mechanism = (a); Ask 2 = generalized pre-creation reuse with READ-ONLY adoption; Ask 3 = direct spawn with a read-only `pipeline_status` row and a one-spawn ceiling; Ask 4 = doctrine-only title-keeping; Ask 5 = authority on user direction with the tick-state law's HITL/Single-Session protections surviving.
- Plan touches < 4 containers/charts/services (zero) → not LARGE → HITL default is `Deployment` only; no Planning stop.

## Open questions

All nine answered in the batched round (2026-12-18, card comment with best guesses ticked; Interactive=None — the run continued on the recorded answers; the owner can overturn any of them on the card or the PR's Open questions boxes, so each ruling stays an absorbable input inside its chunk's scope, never a structural dependency). Entries kept as asked-and-answered history.

- **Q1 (Ask 1, card open item) — ANSWERED: (a).** Mechanism: (a) a NEW `pipeline_reconcile_state` write leg re-pointing the row's `sessionID` with supersession forensics, or (b) granting `pipeline_claim` to the reconciler — recommended/best-guess taken: **(a)**, ruled — impact: never-claims intact, no permission-row change (the reconciler already holds `pipeline_reconcile_state`, so K7's 28-row baseline stays frozen), no fifth verb (g5 holds); (b) would have inverted "the registered holder stays the working session", moved four doctrine texts AND re-pinned K7 (28→29 rows).
- **Q2 (Ask 2, card open item) — ANSWERED: generalized.** Scope: sweep-only (renovate cards) vs generalized to any card creation / the pre-spawn re-check — recommended/best-guess taken: **generalized pre-creation reuse check**, ruled — impact: every reconciler-initiated card creation first looks for an existing card to reuse, not only the renovate sweep.
- **Q3 (Ask 2, card open item) — ANSWERED: read-only.** What "take over a card's config" means: read-only adoption of an existing card's checklist/field answers vs mutating an existing card — recommended/best-guess taken: **read-only adoption**, ruled — impact: reuse consumes the existing card's checklists/fields and never mutates it; Creation law, human-owned labels and owner-set dropdowns stay untouched.
- **Q4 (Ask 3, card open item) — ANSWERED: direct spawn.** Direct spawn (agent-board runs the spawn contract itself) vs delegated kickoff (hand the card to the live reconciler / wake it) — recommended/best-guess taken: **direct spawn**, ruled — impact: agent-board mirrors the reconciler's spawn contract (pre-spawn re-check, `POST /api/session` shape, `agent-board-coord-pr` default, HANDOFF route past ~1.2 KB); no dependence on a live reconciler session at intake time.
- **Q5 (Ask 3, card open item) — ANSWERED: yes, read-only row.** Does agent-board gain a read-only `pipeline_status` row for the pre-spawn unowned check — recommended/best-guess taken: **yes, `pipeline_status` only**, ruled — impact: never-claims stays intact (no `pipeline_claim` row); the pre-spawn re-check reads registry evidence.
- **Q6 (Ask 3, card open item) — ANSWERED: one spawn per session.** Spawn ceiling for agent-board — recommended/best-guess taken: **at most ONE spawned coord per agent-board session**, ruled — impact: an intake assistant handling one card request never bursts against the hourly walk's own spawn.
- **Q7 (Ask 4, card open item) — ANSWERED: doctrine-only.** Title-keeping mechanism: rename-at-start vs launch-time title vs a guard against later renames — recommended/best-guess taken: **doctrine-only**, ruled — impact: the agent-board session KEEPS "Board Agent", never renamed to a card slug or run name; no enforcement machinery (S3: title is recognition, never identity).
- **Q8 (Ask 5, card open item) — ANSWERED: any card on user direction, protections survive.** Reach of the label/checkbox authority: all cards vs owner-held only — recommended/best-guess taken: **any card the user directs**, ruled — impact: agent-board mutates labels and ticks checkboxes on explicit user request, with the tick-state law's protections surviving (isFinished true-only, five standard checklists, never an item recording a human decision — HITL stops, Single Session); the Type item is tickable on request.
- **Q9 (Type, QUESTIONS.md) — ANSWERED: `feat`.** Type checklist unchecked — slug/folder provisional — recommended/best-guess taken: **`feat`**, ruled — impact: none beyond confirmation; folder/slug/branch/worktree/session keep their provisional names, no renames.