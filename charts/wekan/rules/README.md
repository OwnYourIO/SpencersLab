# WeKan board rules — tracked import artifacts

This folder is the home of the AI-Dev board's Rules-Import-JSON envelopes:
one generation per file, modify-only, imported by a human through WeKan UI →
Rules → Import JSON, never applied by an agent.

## CURRENT — `board-rules-v12.99-hitl-corrected.json`

The generation `scripts/provision-board.py` (`RULES_ARTIFACT`) points the
drift action at: the AD-309 C02 corrected-HITL envelope, re-issued by the
ticket that corrected the stop-set roster (owner ruling 2026-12-18, Q1/Q2)
and tracked here per the cf-196 placement ruling (the artifact belongs in
`charts/`, not a plan folder). Modify-only generation of the hitl-trim
envelope: the same five checklist sets, `Human in the Loop` now the
corrected four-item stop set
`Research,Planning,Final Review,Deployment` (the AD-296 C05 three plus
`Research` — a direction stop), `Lifecycle`
still the twelve names led by the merged `Kickoff (rename + worktree)` stage,
with **zero** `checkItem` extras — nothing arrives checked and the blank
defaults govern. Its internal rule title is
`Std checklists + defaults (v12.99 · corrected HITL stop set of the research rounds generation, no default check)`.

`AGENT-CONTEXT.md` (beside this file) is the kickoff-consumer context doc:
it cites this §CURRENT as the canonical generation's single home and records
the live-board lag, so a board run reads a stale-looking checklist vocabulary
as the known generation lag (AD-184).

**Import status: not yet applied.** The owner's re-import of this file is the
drift-closing leg (cf-196 D21), and the migration ORDER law rides with it:
rules reference LABEL ids, not names, so the sequence is (1) the provision
engine's plan creates the `Pipeline: <list>` labels, (2) only THEN does
Rules → Import JSON carry this artifact, (3) only then are the old
Bucket-prefixed labels and their rule pairs retired. An artifact imported
against a board that lacks the labels silently builds rules that never fire.
The board-side apply is OWNER work, recorded as a follow-up — never
agent-mutated.

## SUPERSEDED — `board-rules-v12.99-hitl-trim.json`

The AD-296 C05 HITL-trim envelope (owner ruling 2026-12-17, Q13/Q15
generation): the five-set envelope with `Human in the Loop` at the
three-item stop set `Planning,Final Review,Deployment`. Superseded by the
corrected file above; kept as tracked history, never deleted. Its import was
never confirmed before the correction — the live board's applied generation
remains the kickoff-merge file below.

## SUPERSEDED — `board-rules-v12.99-research-rounds.json`

The AD-178 research-rounds generation: the five-set envelope whose
`Human in the Loop` set carried the eleven Lifecycle-minus-kickoff mirror.
Superseded by the HITL-trim file above; kept as tracked history, never
deleted. As of this writing its import was never confirmed — the live
board's applied generation remains the kickoff-merge file below.

## APPLIED-ON-BOARD — `board-rules-v12.99-kickoff-merge.json`

The generation the live board runs today: byte-equal to the enabled rule
`KXjnRdcYeYMyrHa6q`'s five checklist strings since 2026-12-08 (live re-read
2026-12-11). Kept as the applied-on-board record — the snapshot of production
the drift diff is measured against — not a pointer: nothing references it as
CURRENT. Its content is the owner ruling of 2026-11-30 (kickoff merge + HITL
trim, `Model(s)` → `Qwen Dense` the single default check).

## Filename lineage

- cf-96 era: `board-rules-v12.65.json` (cf-106 renamed only the dense label
  in `board-rules-v12.65-dense.json`); the v12.64 generation preceded them.
- cf-124: `board-rules-v12.77-13item.json` (13-item Lifecycle).
- cf-140: first issue of `board-rules-v12.78-kickoff-merge.json` from the
  cf-140 plan folder.
- cf-196 C01: tracked into this folder, renamed to the pin-honest `v12.99`
  token (the wekan `12.99.0` service pin in `services/home/prod/Chart.yaml`)
  as `board-rules-v12.99-kickoff-merge.json` — the file kept above.
- AD-178 (cf-178 C02): re-issue of the research-rounds generation as
  `board-rules-v12.99-research-rounds.json`, moved into this folder by
  cf-196 C03 (`git mv`, content-free) as the file kept above.
- AD-296 (C05): the HITL-trim re-issue as `board-rules-v12.99-hitl-trim.json`
  (owner ruling 2026-12-17) — the research-rounds envelope it modifies stays
  as history.
- AD-309 (C02): the corrected-HITL re-issue as
  `board-rules-v12.99-hitl-corrected.json` (owner ruling 2026-12-18, Q1/Q2)
  — the CURRENT file above; the hitl-trim envelope it modifies stays as
  history.

Every superseded file stays where it was issued, as applied history.

## How a generation is applied (owner-executed, backup-gated)

1. Take a board backup FIRST.
2. CLEAR the stale rule's extras (or the whole rule): Rules → Import JSON is
   append-only and non-idempotent — importing over the existing rule leaves
   two rules provisioning checklist sets per new card.
3. Import JSON of the CURRENT artifact.
4. Ensure exactly ONE enabled `Std checklists + defaults` rule remains.
5. Re-collect a schema-2 snapshot of the ENABLED same-titled rule (never a
   disabled legacy twin) and re-run `provision-board.py --dry-run`: zero
   checklist actions closes the drift.

Rule checklist extras have no REST or MCP write path at all — the platform
only accepts them through the UI wizard or this import.

## Agent boundary

An agent may maintain these FILES (edit, move, re-issue with the next ruled
generation) under the board family's scoped grant; an agent never applies
them. A file grant is not a board licence: the live board's rule extras,
checklists, labels and lists stay human-owned.

## Directory law

`charts/wekan/` holds ONLY `rules/` and carries **no `Chart.yaml` — ever**.
`charts/` is the build lane's root and the lane gates each directory on its
`Chart.yaml` (`scripts/forgejo-tag-state.sh`, `.forgejo/workflows/build-charts.yaml`),
so this Chart.yaml-less directory is invisible to detection, the matrix, the
credit legs and the publishers. A stray `Chart.yaml` here would make the lane
first-fire on this directory and publish a `wekan` stub that name-squats the
slot the real chart needs. The real wekan chart arrives only with the owner's
future move of the service out of `services/home/prod`; that day it gains its
`Chart.yaml` at the then-current stamp and the lane adopts it by design.
