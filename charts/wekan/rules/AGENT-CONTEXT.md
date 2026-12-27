# AGENT-CONTEXT — canonical board-rules generation and the live-board lag

Read this BEFORE consuming a card's checklist answers on a board run (the
boards skill's Card-driven kickoff section carries the read-order hook).
Everything substantive below is a citation to the tracked home — this doc
restates nothing and carries no checklist item list, no rule JSON and no
`Pipeline:` rule-pair narrative.

## The canonical generation

The repo's canonical board-rules generation is the artifact
`charts/wekan/rules/README.md` §CURRENT names:
`board-rules-v13.00-initial-deployment.json` — the `RULES_ARTIFACT` of
`scripts/provision-board.py`, the filename written once here as a
convenience. The README is the artifact authority: its Filename lineage,
import status and directory law stay there, cited and never restated.

## The live-board lag (dated fact)

As of 2026-12-18 the live AI-Dev board runs the older `kickoff-merge`
generation, and the CURRENT artifact's import status is "not yet applied" —
both facts live in `charts/wekan/rules/README.md` (§APPLIED-ON-BOARD and
§CURRENT), which is their home. This line exists so a kickoff-reading agent
sees the lag before it reads a stale-looking checklist as drift; it refreshes
from the README when the owner's re-import (the cf-196 D21 leg) lands.

## The consumption law

The card's live checklist answers stay the run's answers — the boards
skill's doctrine (checked items and set fields ARE the user's answers; a
blank checklist is an answer, not a gap — cited, never restated). This
artifact governs VOCABULARY interpretation only: a checklist item a live
card carries that the canonical generation does not (or the reverse) reads
as the known generation lag above — never drift to fix, never a blocker,
never a board mutation.

## The refresh law

When the owner's re-import lands, the README §CURRENT import-status line is
the single place the dated fact moves; this doc's lag line refreshes from
it — one edit, because no second copy exists.