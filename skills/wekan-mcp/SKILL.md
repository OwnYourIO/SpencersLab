---
name: wekan-mcp
description: Use when an agent calls the lab's wekan-mcp board servers through MCP — dev-boards (AI-Dev board card access for pipeline runs), admin-global-wekan, or readonly-global-wekan — for card create/move/comment/checklist/custom-field work, board-wide preloads, card dependency edges, or bulk card labels, or when such a call fails on argument shape, a stale list id, a tools/call timeout, a rejected parameter, or a missing server in the session catalog. Raw REST semantics and server internals live in the wekan-api skill.
---

# WeKan MCP board skill

The one surface guide for the lab's wekan-mcp servers: what they are, every
tool's call shape, the projection gotchas, the failure modes with their
recoveries, and the board block schema. Load it before trial-and-error
— every rule here was mined from recorded agent friction (the cf-70, cf-52,
cf-58, cf-49, lidarr and dev-boards-allow runs), so those round-trips do not
get rediscovered through validation errors.

Evidence posture: the rules below and the full table were source-checked
2026-10-27 against `containers/wekan-mcp/wekan_mcp/server.py` — anchored on
function names, never line numbers, which drift with every build — and
live-probed read-only on `dev-boards` the same day. The cf-96 additions (the
five dependency tools, `preload_board`, `set_card_labels`, `create_card`'s
`parent_id`, and the C11 rule-projection extension — `get_rule`/`list_rules`
carrying the checklist extras and the enabled flag) were source-checked
2026-11-01 (the extension 2026-11-02) against upstream v12.65 and were
NEVER live-probed (no bearer in a pipeline session) — their rows carry
`source-only 2026-11` until the C10 deploy-chain probe upgrades them. The
cf-140 C11 additions (`list_card_activities`, `whoami`) were source-checked
2026-11 against upstream v12.99 and were NEVER live-probed (no bearer in a
pipeline session) — their rows carry `source-only 2026-11` until the
owner's C19 probes upgrade them. The cf-168 `create_card` `position` argument
was source-checked 2026-12 against this repo and upstream v12.65/v12.99, and its
row carries `source-only 2026-12` — no build the fleet runs today carries it,
and the deployed one does not refuse the argument either: passing `position` to
`dev-boards` (2026-12-03) was accepted in silence and the card appended, so
`tools/list` is the only gate that tells a caller which behavior it is
talking to. The cf-169 `get_card_details` `comments` block was source-checked
2026-12-10 against this repo's `server.py` and against upstream v12.99 for its
two comment routes; no deployed build answers it yet (the fleet's `:v162` still
returns the pre-cf-169 payload), so its rows stay `source-only 2026-12` until
the owner's post-deploy probe. The deployed build can lag the repo source, so
docs are claims and the live `tools/list` is fact.

## Servers and tiers

| Server id | Deployment | Write surface | Credential |
|---|---|---|---|
| `dev-boards` | dev cluster `mcp.dev.scifi.farm/boards` — the pipeline board-intake endpoint | full, 51 tools | login-minted server-side: `WEKAN_USERNAME` + `WEKAN_PASSWORD` from a Bitwarden LOGIN item (the base URL rides that item's URI field) — the agent never handles credentials |
| `admin-global-wekan` | gpu `wekan-admin` deployment | full, 51 tools — the AD-296 C14 attachment fold rides the same gate: the two attachment READS answer on every tier, the write verb only on the write tiers | one long-lived service-user bearer in the pod env |
| `readonly-global-wekan` | gpu `wekan-readonly` deployment | none — with `WEKAN_MCP_READ_ONLY=true` write tools are never registered, so they are absent from `tools/list` and uncallable even by accident | same bearer story as the admin tier |

All three run the image built from `containers/wekan-mcp`, and every read or
write is scoped to the service user's board membership. Deployment wiring and
the raw-REST fallback are the `wekan-api` skill's ground.

The cf-96 surface plus cf-106 C07's `get_card_details` and the cf-140 C11
reads (51 = 23 reads + 28 writes, repo source; the C11 rows NOT deployed
until the owner's C19 probe chain — probe `tools/list` before trusting any
of it): reads
`list_board_dependencies` (board-wide Red Strings lines), `list_card_dependencies`
(one card's stored edges) and `preload_board` (one export call reshaped to
swimlane→list→cards, each group carrying its `title` beside its `id`, +
dependency lines + label/field name maps, per-card exactly
`{id, card_number, label_ids, slug, archived, sort, parent_id, checklists}` —
the DEFAULT payload is seven of these, because `with_checklists: bool = False`
is the server-side lean default and DROPS the per-card `checklists` key
(omitted, never emptied — an absent key is not an answer about checklist
state); `true` is the explicit opt-in that keeps the full eight —
checklists being `[{id, title, items: [{title, finished}]}]` filtered to the
kickoff vocabulary (Services, Type, Model(s), Lifecycle, Human in the Loop,
plus the legacy `Research` and 8-item Lifecycle spellings) and riding the same
request via the `checklists` section of the `fields=` trim, so no checklist
fan-out is ever needed; `slug` reduced by the single parse
authority to the newest entry of the field's append-only combined-value stack;
the optional `swimlane_titles` argument bounds the grouping to the named
swimlanes, default every swimlane, an unknown title answering `swimlanes: []`
while a malformed or bodyless export answer raises instead — the empty grouping
means an empty board, never an outage; `with_checklists: bool = False` is the
second, per-card bound — an argument, not a second tool, so the registry count
never moves — and under either bound the filter is grouping-only: the
`dependencies` lines are computed board-wide before the swimlane filter, the
`label_names`/`field_names` maps are built from the export root, so both
survive `swimlane_titles` unchanged, while the id-less unresolved-parent tail
rides only the unfiltered read);
writes
`add_card_dependency` (UPSERT — a repeat add updates the edge, never duplicates
it; the 7 types gate client-side like `create_label`'s colors),
`edit_card_dependency`, `remove_card_dependency` (the third bounded destructive
op) and `set_card_labels` (bulk add/remove labels on ≤500 cards — the route that
retires the rules-engine label round-trip); plus `create_card`'s trailing
optional `parent_id`, a two-step create→PUT lineage that never rolls back and
never draws an edge by itself (kind-1 follow-ups are parentId-only), and
`create_card`'s trailing `position` (default `top`), which head-inserts the new
card the same way — a second, non-atomic `sort` write after the create POST,
reported through `positioned`/`position_error`, never a rollback. On a build
whose `tools/list` does not advertise `position` nothing fails: that build takes
the argument, ignores it, and appends the card (seen 2026-12-03), so no answer
says the head insert did not run — probe first, and there the
create-then-self-move recipe in `skills/wekan-api/references/wekan-mcp-ops.md`
is the placement path (the deployed-build lag law above, cited not restated);
plus AD-284's `archive_card` / `unarchive_card` — bounded archive/restore verbs
on the list-scoped PUT (wire key `archive`, never `archived`), each resolving
the card's list from the single-card GET and failing loud (WekanError naming
both states) on a redundant state before any PUT — and `update_card`'s trailing
`archive` field, which must be the only writable field supplied; REST archive
writes no card activity, no webhook, no `archivedAt` and no sole-parent
subtask cascade (`list_card_activities` will not show it), change-history only;
plus AD-193's `delete_checklist` — the fourth bounded destructive verb, one
named checklist on one named card per call (the item cascade is a property of
the server), reachable under explicit owner direction only; plus the AD-376
custom-field management trio — `rename_custom_field`,
`replace_dropdown_options` and `delete_custom_field` — bounded field
restructure verbs on the field-level PUT/DELETE routes: each pre-reads the
field and fails loud on an absent id before any write (v12.99 has no 404
guard — a missing field answers 200-no-op), the options replace preserves
option ids for name-matching items (stored card values ARE option ids) and
requires caller-supplied ids for new ones, and the delete is the fifth
bounded destructive verb whose before-remove hook `$pull`s the field's entry
from every card (delete REMOVES stored values; only dropdown-ITEM deletion
orphans them).

**`preload_board` consumer law.** Everything above is this tool's own arg contract. The claim-time CONSUMER
law — the mandatory `tools/list` probe, the lean ask that binds when the arg is advertised, and exactly which
payload fields a claim consumes — is the `boards` skill's "Preload consumer at claim" paragraph: cited here,
never restated.

**`search_cards` (AD-384).** Board-scoped card search on ONE board-export GET: `query` (case-insensitive title
substring), `comment_query` (case-insensitive comment-body substring — a card matches when ANY of its comments
matches; the `fields=` trim widens to `comments` only on this leg), `card_number` (int or the `AD-<n>` display
form), `card_id`, `list_id`/`swimlane_id`/`label_id`, AND-combined. Archived cards are EXCLUDED by default;
`include_archived=True` opts them IN flagged. Rows are exactly `{id, card_number, title, archived, labels}`
with `labels` an id→name map — unlike the by-list projection, card_number and labels come back without
per-card hydration. A filter miss answers `[]`; a bodyless/cards-keyless export RAISES.
`source-only 2026-12`.

**Creating a card.** `create_card` itself adds no checklist. On the AI-Dev
board the board's card-creation rule provisions the five standard sets moments
after the create answers, so a hand-run `add_checklist` on a card you just
created lands a duplicate whose removal is an owner-directed repair, never a
cleanup you reach for yourself — the bounded `delete_checklist` verb exists for
exactly that owner direction, not for retrying around the rule — never
hand-add a standard set, never pass a `default_checked` answer the human did
not ask for on that card, and read the item-tick arguments as human-set only.
The law, its one sanctioned exception (an owner-requested non-standard
checklist) and the duplicate's recovery paths — the bounded, owner-directed
`delete_checklist` verb, and the raw-REST route — are the `boards`
skill's Board facts Creation law — cited here, never restated; the row-level
guidance is `references/call-shapes.md`.

`create_card` also reads one server-side env var, `WEKAN_CREATE_DEFAULTS_JSON`: a
`{boardId: {checklist title: [item title, …]}}` map so a card created through MCP
on a mapped board arrives ticked without each caller restating `default_checked`.
Its content comes from `scripts/provision-board.py`'s `CHECKLIST_SPEC[...]["checked"]`
bags — the `--emit-create-defaults-env <boardId>` mode prints the deployment value
from that one declarative home, so cite it and never re-list items beside the env
name. An explicit `default_checked` argument is always a full override (an explicit
empty dict is honoured, not refilled from the map), and a board absent from the map
answers exactly today's `{id, title}`. The outcome buckets `{checked, missing,
failed}` are still the caller's duty to read; the map never rolls a create back.
This covers MCP creates only — a UI or raw-REST create is untouched.
`source-only 2026-12`: inert until the owner's chain runs (source merge → the
`build-containers.yaml` calendar fan → Renovate re-pins the `:v162` image tags →
human merge → ArgoCD sync → the MCPServer env entry); until then every deployed
`wekan-mcp` pod runs the pinned image and behaves exactly as before.

## C11 read additions (cf-140)

The cf-140 C11 reads — `list_card_activities` and `whoami` (51 = 23 reads
+ 28 writes, repo source; NOT deployed until the owner's C19 probe chain —
probe `tools/list` before trusting either). Both stay `source-only 2026-11`
until the owner's C19 probes upgrade them — the O6 ruling: the scoped
`fields=activities` + `cardId` export behavior, the `modifiedAt`-no-bump
fact, and the admin export flags are repo-source facts here, never
pod-proved (the arms pin source shapes, never live behavior).

| Tool | Required | Optional | Response shape | Evidence |
|---|---|---|---|---|
| `list_card_activities` | `board_id`, `card_id` | — | a flat list of the card's activity rows, slimmed to the seven classifier fields in the wire vocabulary (id, the activity type, `userId`, `cardId`, `value`, `oldValue`, `createdAt` — the exact wire keys live in the tool docstring); one scoped export GET (`fields=activities`, the `cardId` scope key, attachments off) filtered to the card client-side before slimming; a card with no activities answers `[]`, a bodyless / 200-with-error / 4xx answer RAISES — the payload carries no degradation flag, so an empty list is a card with no activities | source-only 2026-11 |
| `whoami` | — | — | `{user_id, username}` — the startup-validated `GET /api/user` identity re-asked per call (a token that expired since startup rides the client's refresh-on-401 re-mint; never a second login); board-independent | source-only 2026-11 |

## C14 attachment tools (AD-296, owner ruling Q12)

The attachment trio — registered ONCE for every tier (the server has no
per-tier tool list); the shipped `WEKAN_MCP_READ_ONLY` gate is what keeps the
write verb out of a read-only catalog, so the read-only tier answers the two
READS and the write tiers answer all three. The card is the overflow surface:
an oversized handoff prompt and the images shared in an intake session live
ON the card (the boards skill's Long-form handoff content section owns the
overflow/read law; the bulk exports keep `attachments=false` — payloads come
only from an explicit attachment call).

| Tool | Required | Optional | Response shape | Evidence |
|---|---|---|---|---|
| `list_card_attachments` | `board_id`, `swimlane_id`, `list_id`, `card_id` | — | `{attachments: [{id, file_name, file_size, file_type, storage_backend, created_at}]}`; `success: false` raises with its message, never an empty list | source-only 2026-12 |
| `download_card_attachment` | `attachment_id`, `output_path` | — | `{path, content_type, size}` — writes the bytes to the caller-named path, never returns them | source-only 2026-12 |
| `upload_card_attachment` | `board_id`, `swimlane_id`, `list_id`, `card_id`, `file_path` | — | `{attachment_id, file_name, file_size, storage_backend}` — a local path in, a missing path raises before any request; the WRITE verb, absent from a read-only catalog | source-only 2026-12 |

## Call-shape rules

1. Resolve ids top-down — board → swimlane/list → card → checklist → item.
   Child calls require the parent ids; never guess a shape, never
   trial-and-error an id.
2. `board_id` is required on nearly every call — only `list_boards` takes
   none. Every card-scoped tool also takes `card_id`.
3. The comment body argument is `comment`, not `text`. `add_comment` takes
   it; `list_comments` items echo the same key.
4. Checklist item state reads as `finished` (`get_checklist` items) and
   writes as `done` (`toggle_checklist_item` argument and response). Both
   name the one REST `isFinished` flag from their two sides — they are not
   interchangeable argument names.
5. `move_card` takes a fresh `from_list_id` (where the card lives **now**)
   plus `to_list_id`; cross-swimlane moves use `to_swimlane_id` — there is no
   bare `swimlane_id` parameter and passing one is rejected. A moved card
   re-inserts at the TOP of the destination list: round-tripping a list
   reverses it, and a card moved into a pickup list outranks the cards
   already there.
6. `get_card` is the only source of `card_number`, custom fields and label
   ids — `list_cards_in_list` returns `card_number: null` with empty
   `custom_fields` and `label_ids` because the by-list projection strips
   them. Pickup facts always come from the single-card read.
7. `list_cards_in_list` response order IS board order, top first.
   `list_lists` carries no sort field — order cannot be read or set through
   it.
8. Responses normalize Mongo `_id` to `id`; a script reading `_id` gets
   undefined, silently.
9. `list_comments` items carry `created_at: null` (observed live on
   dev-boards 2026-10-26, re-confirmed 2026-12-10) — that is the pinned
   server's thin projection, not a card without dates: below wekan chart
   13.39.0 (upstream v13.38, issue #6961, fixed 2026-12-01) the list route
   serializes only `{_id, comment, authorId}`, and from that chart up the same
   call answers `created_at` non-null with no change on this side. The route
   passes no `sort`, so listing order is NOT time order: in the 2026-12-10
   read the comment whose own text stamps it earliest sat LAST in the array —
   an index-order accident (newest-first through the `{cardId, createdAt: -1}`
   index), never a contract. For a thread in time order read
   `get_card_details.comments`, which joins the real stamps from the
   card-scoped export; on any null, read it as absent data, not as
   "no comments".
10. `list_checklists` is card-scoped and returns `{id, title}` only, so
    checklist ids can never be pre-collected board-wide — per card it is
    `list_checklists`, then `get_checklist` for item ids. When a session
    catalog or these docs disagree with a call, probe `tools/list`
    (playbook below).
11. `create_card` consults the server's `WEKAN_CREATE_DEFAULTS_JSON` board map for
    `default_checked` only when the caller passes none; an explicit argument —
    empty dict included — always overrides it, and a board not in the map answers
    today's `{id, title}` unchanged. The `{checked, missing, failed}` buckets are
    still the caller's to read, and the map's content is `CHECKLIST_SPEC`'s checked
    bags (cite the spec home, never re-list items). MCP creates only; UI and
    raw-REST creates are unaffected. Source-only until the owner's deploy chain.

Full per-tool argument tables, each row stamped live probe or source-only:
[references/call-shapes.md](references/call-shapes.md).

## Board context block schema

The single normative home of this format. Producers — the
`/wekan-board-context` collector command and the card-runner board-coord prompt
hook (the retired prefetch plugin's leg, moved at cf-140 C04) —
emit it exactly as written here; consumers (the `boards` flow) treat it as a
resolved id map plus a per-list card snapshot instead of re-running the
resolution calls:

```text
Board context (collected <ISO-8601>, <server-id>)
board_id: <id>
swimlane_id: <id>
lists:
  - title: "<list title>"
    id: <id>
    cards:
      - card_number: "AD-<card_number>"
        card_id: <card id>
        labels: ["<label name>", ...]
custom_fields:
  "<field name>": <id>
labels:
  "<label name>": <id>
# Cards are a collection-time snapshot — the walk's get_card confirmation
# and claim-before-move absorb drift. Checklist ids are not included — they
# are live per-card data, resolved at use time. On any id-shaped call
# error, re-resolve this block against the live board before retrying.
```

Everything under the unchanged header line parses as ONE strict YAML
document; the footer is `#` comment lines, part of the schema. `lists:`
carries only the lists inside the named swimlane — `list_lists` items expose
`swimlane_id` and titles repeat across swimlanes. Under each list the
`cards:` group is that list's cards at collection time, exactly three fields
each: `card_id`, `labels` (names, resolved through the whole-board read's
board-wide `label_names` map — an id the map lacks emits raw), and
`card_number`, derived — never a hardcoded literal — as
`<boardKey>-<cardNumber>` from the board's `key` field on the `get_board`
answer (AI-Dev's key is `AD`, so card 123 reads `AD-123`). Archived cards
are skipped and the rest render in the board's `sort` order; a list the
whole-board read drops (cardless lists do not leave it) renders `cards: []`.
Until the deployed build's `get_board` projection carries `key`,
`card_number` degrades to the bare number — still quoted, so the parsed type
never flips int/string across the degrade states — and the block then also
carries exactly this one pinned note line as the first trailing comment:

```text
# card_number values are bare: the get_board projection carried no board key at collection time.
```

Labels come from `get_board`, custom fields from `list_custom_fields` (items
carry `{id, name, type}` — the key is `name`, not `title`). The AI-Dev roster is
SIXTEEN fields since AD-377 C02 (2026-12-19): the two the pipeline writes
(`Sessions` text — the `slug` rename, its `[<slug>](<session link>)` value
format unchanged — and `PRs`), `Variant` text board-side, plus thirteen
owner-set dropdowns whose names
and option lists live as data in `scripts/provision-board.py`'s
`CUSTOM_FIELD_SPEC` — cite that constant, never retype a list here. Dated
retirement (AD-296 Q7/Q9): the `Priority` NUMBER and `Provider` dropdown
FIELDS are gone — the serving class is inherited by the `Model Map` +
`Model: <role>` dropdowns and provider routing rides the `Provider:` LABELS. A dropdown's stored card value is the
OPTION ID, not its label (live create + read-back, cf-259 C02), and the create
path stores the caller's option objects verbatim, so ids are caller-minted: no
consumer may hardcode or memorize one, and id → label resolves through
`get_custom_field`'s `settings.dropdownItems`, whose option objects carry the
label under `name` (v12.99 names that key `name`, not `text`/`value`). Board structure
is human-owned and drifts (a non-pipeline list appeared in the AI-Dev
"In Process" swimlane during 2026-10), so the block is a snapshot with its
collection stamp, never a freeze — the re-resolve footer is part of the
schema.

## Card details block schema
The single normative home of this format. The producer's claim-time delivery
leg was RETIRED at cf-140 C04 (2026-11-24): the tool hook on
`pipeline_claim` that called `get_card_details` and appended a card block to
the claim answer is gone with the plugin that carried it — the claim answer
is the lock-identity channel, and card dumps belong out of tool answers (RV
§4.1). The `get_card_details` TOOL and its payload contract stay LIVE — only
the claim-answer delivery leg died; the consumer is the coordinator's own
once call (the C04 interim law), and the CARD.yaml dump contract (cf-140
C05) is this schema's named consumer — forward reference, never a gap.

**The CARD.yaml dump.** The run writes the card it holds as `CARD.yaml`
into its plan folder: a YAML rendering of ONE `get_card_details` payload —
the dump is the payload, rendered, not a re-read (the P2 ruling: the
plugin cannot know the folder at claim time, the folder does not exist
yet). The payload contract is shared with the tool's docstring so the two
cannot drift: the card's own fields (incl. sort and parentId), its labels
named from the board, its custom-field raw values named from the board's
field list, EVERY checklist with its items in stored order, its dependency
lines, the sessions field read both ways — `sessions_stack` (the append-only
history, oldest first) and `current_session` (the newest entry, the one a run
names its surfaces with) — and the card's comment thread (`comments`, capped
and ordered). A card that cannot be read fails the call — an empty details
payload would be indistinguishable from a card with nothing
on it — and a checklist whose items cannot be read fails the call the same
way: the run decides its Lifecycle stages from that item list, so an empty
item list has to mean the checklist genuinely has no items. A comment thread
that cannot be read fails the call for that same reason: an empty `comments`
block has to mean a card with no comments.

The rendered file (exactly the `get_card_details` response key set — the
seventeen fields, in stored order; the header comment block is part of the
schema):

```text
# CARD.yaml — the board card this run holds, rendered from get_card_details
# Schema home: skills/wekan-mcp/SKILL.md (CARD.yaml schema section).
# Snapshot, never a freeze: the card can change while the run continues, and no
# mid-session refresh can close that gap. Read this for the request text; re-read
# the live card before any board write.
# collected: <workspace-clock stamp>, from get_card_details via <writer identity>
# writer: <writer identity>   role: claimed card of this run
id: <card id>
card_number: <n>
title: <title>
description: |
  <the card's description, verbatim — a YAML block scalar>
list_id: <id>
swimlane_id: <id>
archived: <true|false>
sort: <n>
parent_id: <id, null when the card has no parent>
label_ids: [<id>, ...]
labels:
  <label id>: "<label name>"
custom_fields:
  "<field name>": <raw value, null when the field is unset>
sessions_stack: ["<slug>", ...]
current_session: "<slug>"
checklists:
  - id: <checklist id>
    title: "<checklist title>"
    items:
      - title: "<item title>"
        finished: <true|false>
dependencies:
  - to_id: <target card id>
    type: <edge type>
    color: "<edge color>"
comments:
  items:
    - id: <comment id>
      comment: "<the body>"
      author_id: <user id>
      author_name: "<author name, null when no leg resolved one>"
      created_at: <ISO stamp, null when no leg carried one>
      modified_at: <ISO stamp, null when no leg carried one>
  total: <n, comments read before the cap>
  overflow: <n, the oldest ones the cap dropped>
  timestamps: <export|per-comment|unavailable>
attachments:
  - "<attachment file name>"
```

An empty thread renders `items: []` with `total: 0` and `overflow: 0` — the
block is always present, never omitted. The `attachments:` block is the
writer's NAMES list — the card's attachment file names, read with
`list_card_attachments` when the dump is written and refreshed, one bare
name per line, never their content: the file stays a snapshot of the card,
not a file store (AD-296 C14; the content lives on the card and rides
`download_card_attachment`). A card with no attachments renders an empty
list, `attachments: []`.

The header comment block is fixed in shape. Line 1 is the fixed literal
`# CARD.yaml — the board card this run holds, rendered from get_card_details`
— a sibling dump carries the same line 1 (the file is named after the card
it rides); line 2 is the fixed schema-home line; lines 3–5 are the fixed
"Snapshot, never a freeze" posture; line 6 is the stamp —
`# collected: <stamp>, from get_card_details via <writer>` — the stamp
follows the workspace-clock law (workspace-local ISO-8601 WITH offset, the
UTC `Z` form when `$TZ` is unresolvable — the STATE.json stamp law, cf-96
OQ4); line 7 carries the writer identity and its role —
`role: claimed card of this run`, or
`role: grouped sibling (inbound related-to to CARD.yaml)` in a sibling
dump; line 8 exists in sibling dumps only — the fixed
`# sibling: one dump per card of the group (C05 home rule) - this card
rides CARD.yaml's run` note. The stamp is MANDATORY: an old CARD.yaml in a
long-running session must be visible as one.

Field semantics (the payload contract, shared with the tool's docstring —
the seventeen fields, in the rendered order):
- `id` / `card_number` — the card's board id and its bare card number
  (the `AD-<n>` prefixed form is the Board context block's derivation, not
  this field's).
- `title` / `description` — verbatim; the description rides a YAML block
  scalar, blank lines and all.
- `list_id` / `swimlane_id` — the card's current list and that list's
  swimlane at collection time.
- `archived` — the flag is SET on an archived card rather than the card
  being dropped.
- `sort` — the board's sort order value.
- `parent_id` — the parent card's id; `null` when the card has no parent.
- `label_ids` — the id list; `labels` — the same ids named from the board
  (an id the board's label map lacks emits raw).
- `custom_fields` — the board's field list's name→raw values, `null` when
  the field is unset; raw means raw — the `Sessions` field's value is the
  combined `[<slug>](<session link>)` line(s) the stack law parses, and no
  other field's value is re-derived here.
- `sessions_stack` — the whole `Sessions` custom-field stack, oldest first;
  `[]` when unset or empty — a pre-flip card carrying a bare slug (no link
  form) reads as a one-entry stack of that value. `current_session` — the
  newest entry, the one a run names its surfaces with; always
  `sessions_stack[-1]`, `null` when the stack is empty.
- `checklists` — EVERY checklist the card carries, each
  `{id, title, items}`, the items in stored order with tick state — all of
  them, not the kickoff vocabulary, which is what makes a follow-up card's
  inherited Lifecycle answers readable without touching the parent. An
  empty `items` list means the checklist genuinely has no items — an items
  read that fails fails the whole call (the fail-the-call ruling above),
  so the dump never shows an unreadable checklist as an empty one.
- `dependencies` — the card's own stored edges, exactly `{to_id, type,
  color}` (`to_id` is the target card id).
- `comments` — the card's thread as `{items, total, overflow, timestamps}`.
  An item is exactly `{id, comment, author_id, author_name, created_at,
  modified_at}`; the body key is `comment`, so one consumer path reads this
  block and a `list_comments` answer alike (rule 3). The comments list route
  is the content authority — text and author id ride it, and a thread it
  cannot return fails the call — so `items: []` means a card with no
  comments, never an unreadable thread. Stamps and names come from the
  card-scoped board export (`fields=comments`, the `cardId` scope key,
  `attachments=false`), which also fills `author_id` from the row's `userId`
  where the list route carried none; export rows never pass through and
  `users[]` is narrowed to username-or-fullname, so `author_name` is what
  that export calls the author: under `anonymizeExportUsers` it is a `user1`
  placeholder and the answer cannot say so, and on the arms with no name
  source it is `null` — never a fabricated name. `items` runs ascending by
  `created_at` with nulls last and equal stamps keeping route order, capped
  to the NEWEST 50 because intake amendments and durable Human-in-the-Loop
  answers ride the newest comments: `total` counts every comment the read
  returned before the cap and `overflow` counts the oldest ones the cap
  dropped (`total` − `len(items)`), so a trimmed thread is visible, never
  silent. `timestamps` names the leg that answered the metadata — `export`,
  or `per-comment` (the export failed and the whole thread fit the fan-out
  bound of 10, so each comment was read once; this arm has no name source),
  or `unavailable` (the export failed on a longer thread: no join at all, so
  the metadata stays what the list route gave — nulls on the pinned server).
  A non-null list-route `created_at` always wins over the joined value, so
  the join retires itself once the pinned wekan chart passes 13.39.0
  (upstream #6961) — after that bump the block needs no behavior change.

**The home rule — one rule, every shape.** `CARD.yaml` lives in the RUN's
feature folder, `.agents/plans/<yyyy>/<yyyy-mm>-<type>-<slug>/` — the
folder named by THIS run's slug. The writer is the COORDINATOR at kickoff,
after the plan folder exists (agent-plan creates it), from ONE
`get_card_details` call (the P2 ruling). The four shapes:
1. **Run-slug folder** — the default: the folder the run's own slug names.
2. **Worktree-creation-unchecked runs** — the folder lives in the LANDED
   checkout's `.agents/plans/` tree: the run works uncommitted-in-place and
   the dump is uncommitted beside it — same rule, the checkout is whatever
   the session's location says.
3. **Grouped siblings** — ONE dump per card: the claimed card is
   `CARD.yaml`, each sibling is `CARD-AD-<cardNumber>.yaml` in the SAME
   folder — the subagents see exactly what's on every card of the group
   (the card's ask).
4. **Rework re-picks** — the dump follows the run's own folder: a new
   sequential run (`<slug>-1`) writes into ITS new folder; the previous
   run's dump stays frozen history.

**The refresh rule.** The reconciler REFRESHES the dump IN PLACE when it
detects a human card change (the C07/C12 Reconcile doctrine — the
machinery lands there, the contract here): it resolves the folder through
the run's session `location.directory` + the slug convention — the folder
is where the run's session says it is, NEVER a plans-tree-wide scan. A
refresh rewrites the file and its stamp; it never reorders or drops a
group's other dumps, and a Rework re-pick's new folder is a new dump, not
a refresh of the frozen one.
## Failure-mode playbook

| Symptom | Likely cause | Recovery |
|---|---|---|
| `tools/call` times out or drops mid-request while `initialize` still works | Server alive but slow (cold Mongo/lock, observed 2026-10-27), or a stale MCP session id silently dropped the write | Do not repost blindly — verify the board state first (`get_card` / `list_comments` on a fresh session), then perform the action once. Retries have both duplicated comments and lost them. |
| 404 "Card not found" from `move_card` / `update_card` | Stale `from_list_id` / `list_id` — a human or a board rule relocated the card mid-run | Fresh `get_card`, read the current `list_id`, retry from there. Not a permission problem (seen on `admin-global-wekan`, 2026-10-26). |
| A parameter you documented is rejected as unexpected (`default_checked`, cf-49) | The deployed build lags the repo source (rejected on a v4.1.3 deploy 2026-10-26 while the repo implemented it) | Probe `tools/list` directly instead of trusting docs — MCP-over-HTTP recipe in `skills/wekan-api/references/wekan-mcp-ops.md`. Degrade to the shape the live catalog accepts, recover the effect with follow-up calls, and stamp evidence dates on anything you write down. |
| Argument shape unknown, or the rejection text is truncated (lidarr run) | Shape guessing under a non-self-documenting error | pydantic errors name the exact missing/unexpected snake_case argument — read them and retry rather than probing more shapes; the tables here are pre-mined. |
| The server id is absent from the session's MCP catalog, or the catalog shows an old tool list | Session catalogs cache per connection and go stale after image swaps; a scheduled launch can also start the session under the wrong agent (user-side schedule check — cf-75 plan notes it is not repo-fixable) | Reload/refresh the harness catalog; if it stays absent, run `initialize` → `tools/call` via the same MCP-over-HTTP recipe — the server itself is usually alive. |

## Pointers — where the rest lives

- Raw REST semantics, server internals, the rules-engine vocabulary and
  proven rule recipes, and the MCP-over-HTTP direct-verification recipe —
  the `wekan-api` skill, especially
  `skills/wekan-api/references/wekan-mcp-ops.md`. This skill references
  those; it does not copy them.
- Board flow — pickup walk, card lifecycle, kickoff consumption — the
  `boards` skill.
- Per-tool arguments and response shapes with evidence stamps —
  `references/call-shapes.md`.
- Intentionally omitted from every tier's surface: webhooks,
  member/user administration, imports/exports, and entity-level deletion
  (`delete_board`, `delete_card`, `delete_list`, `remove_member`). The
  destructive ops that ARE exposed stay bounded to one object each —
  `remove_rule`, `delete_checklist_item`, the cf-96 single-card-edge
  removal, AD-193's `delete_checklist` (one named whole checklist; its
  items and ticks cascade server-side, and standard-set duplicates wait on
  explicit owner direction), and AD-376's `delete_custom_field` (one named
  field; the before-remove hook strips its stored values from every card) —
  every one docstring-marked;
  `references/call-shapes.md` carries the row per tool.
