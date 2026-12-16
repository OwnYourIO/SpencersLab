# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Each chunk lands as one commit: code + suite + every count/doc surface it moves, together (the doc-parity arms compare doc claims against the live registry; stale-count residue is a designed red — cf-68 precedent, tests/wekan-mcp/README.md). C01 moves the count (41→43); C02 moves none.
- Newest optional argument goes last on any extended signature; a new verb appends to the write side and moves the registry count with no suite edit (registry-parity.py is the single reader).

## Decisions
- 2026-12-16 plan: bounded `archive_card(board_id, card_id, restore=False)` write verb sending `{"archive": <bool>}` on the existing list-scoped PUT `PUT /api/boards/{boardId}/lists/{listId}/cards/{cardId}`. Rejected: (a) extending `update_card` with an archive parameter — the upstream body key is `archive`, not `archived`, and mis-keying 404s (RESEARCH §1b); an `update_card(archived=…)` name hides that mapping; (b) a dedicated route — none exists upstream at v9.99/v12.99/main (RESEARCH §1); (c) two verbs (archive + unarchive) — one reversible call with `restore` matches the upstream tri-state with less surface. [SUPERSEDED the same day by the batched-round answers below — Q2/Q3.]
- 2026-12-16 human (batched round Q2): BOTH shapes land — two bounded verbs AND the `update_card` archive-field extension. The naming-trap objection is answered by the docstring stating the wire key `archive` explicitly (C01 task 2); registry 41→43.
- 2026-12-16 human (batched round Q3): TWO verbs — `archive_card` and `unarchive_card`, no restore flag. Rejected: one verb with a `restore` parameter (the planner's guess).
- 2026-12-16 human (batched round Q1): the `create_card` parent_id leg fix is IN this ticket (C02) — a route correction (bare → list-scoped PUT), not a redesign; RESEARCH §1c is its evidence. The planner's separate-card guess is void.
- 2026-12-16 human (batched round Q4): completion criterion — wait for deploy. Pipeline end state stays source + suites + CI green + PR open, but the CARD does not reach Review until the owner's post-deploy live `tools/list` probe on an admin-tier build lands; coord holds the card in Executing and keeps the registration.
- 2026-12-16 human (batched round Q5): redundant archive FAILS LOUD (raised `WekanError` before any PUT, current + requested state named) — upstream's idempotent 200 is deliberately not passed through.
- 2026-12-16 plan (D-2026-12-16b, planner's call under Q5): symmetric treatment — unarchive of a non-archived card raises the same loud error; and `update_card`'s `archive` parameter must be the ONLY writable field supplied (mixing errors before any write, so the mixed body can never ship a field branch that silently no-ops on the card the same call just archived).
- 2026-12-16 plan: the tool resolves `list_id` itself from `get_card` (`GET /api/cards/:cardId`, returns archived cards with `listId`) before every PUT — the handler's before-edit lookup pins the URL listId, so caller-supplied stale ids 404 (RESEARCH §1/§2, #5546 design).
- 2026-12-16 plan: readonly gating is the existing `@_write_tool` decorator alone — no new gating mechanism; readonly builds never register write verbs (EXPLORE §3).
- 2026-12-16 plan: idempotence passes through — archiving an already-archived card answers 200 upstream (`updated = true` unconditional in the branch); no pre-read state check (Q5 guess). [SUPERSEDED by the Q5 answer: fail loud, pre-read on all three surfaces.]
- 2026-12-16 plan: live `tools/list` verification is USER-owned post-deploy (deploy lag law; cf-140 C11/C19 precedent) — offline suites + CI build are the ticket's proof (Q4 guess). [AMENDED by the Q4 answer: offline proof stands for the pipeline, but the CARD waits for the owner's probe before Review.]
- 2026-12-16 plan: docstring must state the RESEARCH §4 ledger honestly — REST archive writes no card activity, no webhook, no `archivedAt`, no sole-parent subtask cascade; `list_card_activities` on the card will not show it.

## Deferred
- none — the `create_card` parent_id phantom-route finding moved from deferred to in-scope (C02) on the Q1 answer.