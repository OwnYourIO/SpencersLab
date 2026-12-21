# PLAN: dev-boards: add a card search tool

feature: 2026/2026-12-ad-384-feat-card-search-tool
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here. (NOTE: `CARD.yaml` is not in this folder yet — coord-side gap, see RESULT.)

## Goal
Add one read-only `search_cards` tool to the wekan-mcp server (containers/wekan-mcp,
exposed as `dev-boards`) so callers can find cards by text — title substring, comment text, card
number / internal id, plus cheap list/swimlane/label/archived filters — without a
whole-board `preload_board` export, answering rows in the existing projection shape
(`id`, `card_number`, `title`, `labels`). The backend is ONE board-export GET
filtered client-side in the server, matching the scout's grounded direction.

## Out of scope
- Any chart / services-values / renovate change (zero chart touch — EXPLORE §3; the
  deploy chain rides the owner's post-merge Renovate re-pin).
- Live `tools/list` probing of `dev-boards` (deployed image lags repo source; user-owned).
- Docker build (no daemon in agent sessions — CI-deferred, cf-77 shape).

## Design (the plan's decision, grounded in EXPLORE §1; Q3/Q5 OVERTURNED per the batched round)
- One `@mcp.tool`-registered read tool `search_cards(board_id, query=None,
  comment_query=None, card_number=None, card_id=None, list_id=None,
  swimlane_id=None, label_id=None, include_archived=False)` in the READ TOOLS
  section — the decorator alone puts it on every tier including readonly (the
  read-only-tier posture, EXPLORE §1).
- Backend: ONE `GET /api/boards/{board_id}/export?attachments=false&fields=…`
  (preload's pattern minus the unneeded sections); export card documents carry
  `title`/`cardNumber`/`labelIds`/`listId`/`swimlaneId`/`archived` natively — no
  by-list projection trap, no per-card fan-out. `cards` key presence validated
  (absent on a non-empty document = malformed pull = raise, the no-degradation-flag
  law); filter miss answers an empty list, never an error.
- Comment-search leg (Q3 IN SCOPE): `comment_query` is a case-insensitive substring
  over comment bodies; a card matches when ANY of its comments matches. The leg is
  the export's comments section — `fields=comments` is a valid v12.99 trim name
  (the `get_card_details` thread join rides it, call-shapes.md), comment rows carry
  `cardId` + the body, so the join is client-side arithmetic over the SAME one GET.
  The `fields=` string is built conditionally: headline path (no `comment_query`)
  trims `board-header,labels` and stays fast; a `comment_query` widens the SAME
  single GET to `board-header,labels,comments` and validates the `comments` key
  the same way as `cards` (selected-but-absent = malformed pull = raise). Rejected
  alternative: per-card `list_comments` fan-out bounded by a candidate cap — N
  calls and a cap that silently drops matches, versus one request whose only cost
  is the board's comment text riding a request the caller explicitly asked for.
  Cost recorded: on a comment-query call the export payload carries every comment
  on the board (text only, attachments off) — accepted because it is one GET and
  the headline path never pays it. Rows stay comment-free (the projection is the
  card's own fields); a caller wanting the matching text reads the card.
- Filters are AND-combined; `query` is a case-insensitive substring on title
  (title-only — the comment filter narrows separately, per the ruling);
  `card_number` matches the wire `cardNumber` and also accepts the display form
  `AD-<n>` (prefix stripped case-insensitively); `card_id` matches the normalized
  `id`.
- Archived (Q5 OVERTURNED): `include_archived: bool = False` — the DEFAULT result
  set EXCLUDES archived cards; passing `true` opts archived rows IN alongside
  non-archived (inclusion, not replacement — "opts in to archived rows"). Every
  row still carries its `archived` flag (Q2), so a mixed answer stays readable.
  Rejected: the tri-state `archived=None` (all rows) draft — the ruling names an
  exclude-by-default, and a bool inclusion flag states it without a third state.
- Row shape: exactly `{id, card_number, title, archived, labels}` — `labels` an
  id→name map resolved from the export's labels section (Q4 confirmed). Order:
  export order.

## Commands
- test: `bash tests/wekan-mcp/card-search.sh` (new suite, agent-test writes it) plus the
  seven registry-reading suites re-run green after the count re-pin:
  `for s in tools dependencies create-list board-provisioning skill-surface create-card-position archive-card; do bash tests/wekan-mcp/$s.sh; done`
- lint: `python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py` (must answer `23 28 51`); `python3 -m py_compile containers/wekan-mcp/wekan_mcp/server.py`
- typecheck: n/a (no type gate in this tree)
- smoke: `docker build containers/wekan-mcp => no-daemon, CI-deferred` (designed passing gate shape, cf-77; the forge build-containers lane on the pushed branch is authoritative)

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | search_cards tool + suite + doc re-pin | M | 1 | [] | — |

One chunk: the parity pins (registry counts, README row, call-shapes row, SKILL.md
arithmetic) force server + docs to land in the same merge, so the split-on-reviewability
law keeps them together (pipeline-role-plan step 5).

## Wave order
1. C01

## Risks / assumptions
- Export `fields=` trim vocabulary is upstream `models/lib/exportFields.js` — the
  conditional trim (`board-header,labels` / `+comments`) is source-only knowledge
  (`comments` proven by the `get_card_details` thread join's `fields=comments`
  usage); a dev finding it
  wrong on the pinned v12.99 is a doc fix, not a design change (deployed-build lag law).
- The comment leg's board-wide payload cost is accepted and recorded in Design;
  the headline path never pays it.
- Count re-pin wave: every doc claim moves 50→51 / 22→23 reads in the same landing
  (docs follow the registry, never the reverse — EXPLORE §2).
- `tests/wekan-mcp/README.md` carries a stale "answers `20 21 41` today" prose line
  (registry is 22 28 50 at this tip); the dev fixes it to the registry-derived
  phrasing as a drive-by (Q6 CONFIRMED — fixed in this chunk).

## Open questions
All six settled in the 2026-12-19 batched round — outcomes:

- **Q1 (Type).** RESOLVED `feat` — best guess confirmed; slug stands.
- **Q2 (row shape).** RESOLVED keep `archived` on rows — best guess confirmed.
- **Q3 (comment-text search).** RESOLVED IN SCOPE — best guess OVERTURNED; the
  conditional-trim single-GET design in the Design section answers the ruling's
  "pick the design, record the cost" ask.
- **Q4 (labels shape).** RESOLVED id→name map — best guess confirmed.
- **Q5 (archived filter default).** RESOLVED exclude-by-default — best guess
  OVERTURNED; `include_archived: bool = False` implements the ruling.
- **Q6 (README drive-by).** RESOLVED fix in this chunk — confirmed.