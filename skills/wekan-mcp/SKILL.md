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
deployed build can lag the repo source, so docs are claims and the live
`tools/list` is fact.

## Servers and tiers

| Server id | Deployment | Write surface | Credential |
|---|---|---|---|
| `dev-boards` | dev cluster `mcp.dev.scifi.farm/boards` — the pipeline board-intake endpoint | full, 39 tools | login-minted server-side: `WEKAN_USERNAME` + `WEKAN_PASSWORD` from a Bitwarden LOGIN item (the base URL rides that item's URI field) — the agent never handles credentials |
| `admin-global-wekan` | gpu `wekan-admin` deployment | full, 39 tools | one long-lived service-user bearer in the pod env |
| `readonly-global-wekan` | gpu `wekan-readonly` deployment | none — with `WEKAN_MCP_READ_ONLY=true` write tools are never registered, so they are absent from `tools/list` and uncallable even by accident | same bearer story as the admin tier |

All three run the image built from `containers/wekan-mcp`, and every read or
write is scoped to the service user's board membership. Deployment wiring and
the raw-REST fallback are the `wekan-api` skill's ground.

The cf-96 surface plus cf-106 C07's `get_card_details` (39 = 18 reads + 21 writes, repo source; NOT deployed until
the C10 bump — probe `tools/list` before trusting any of it): reads
`list_board_dependencies` (board-wide Red Strings lines), `list_card_dependencies`
(one card's stored edges) and `preload_board` (one export call reshaped to
swimlane→list→cards, each group carrying its `title` beside its `id`, +
dependency lines + label/field name maps, per-card exactly
`{id, card_number, label_ids, slug, archived, sort, parent_id, checklists}` —
seven of these when the caller passes `with_checklists: false`, which DROPS
the per-card `checklists` key (omitted, never emptied — an absent key is not
an answer about checklist state) while the default keeps the full eight —
checklists being `[{id, title, items: [{title, finished}]}]` filtered to the
kickoff vocabulary (Services, Type, Model(s), Lifecycle, Human in the Loop,
plus the legacy `Research` and 8-item Lifecycle spellings) and riding the same
request via the `checklists` section of the `fields=` trim, so no checklist
fan-out is ever needed; `slug` reduced by the single parse
authority to the newest entry of the field's append-only combined-value stack;
the optional `swimlane_titles` argument bounds the grouping to the named
swimlanes, default every swimlane, an unknown title answering `swimlanes: []`
while a malformed or bodyless export answer raises instead — the empty grouping
means an empty board, never an outage; `with_checklists: bool = True` is the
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
never draws an edge by itself (kind-1 follow-ups are parentId-only).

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
   dev-boards 2026-10-26) — treat listing order as time order, and null
   timestamps as absent data, not as "no comments".
10. `list_checklists` is card-scoped and returns `{id, title}` only, so
    checklist ids can never be pre-collected board-wide — per card it is
    `list_checklists`, then `get_checklist` for item ids. When a session
    catalog or these docs disagree with a call, probe `tools/list`
    (playbook below).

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
carry `{id, name, type}` — the key is `name`, not `title`). Board structure
is human-owned and drifts (a non-pipeline list appeared in the AI-Dev
"In Process" swimlane during 2026-10), so the block is a snapshot with its
collection stamp, never a freeze — the re-resolve footer is part of the
schema.

## Card details block schema

The single normative home of this format. The producer's claim-time delivery
leg was RETIRED at cf-140 C04 (2026-11-24): the tool hook on
`pipeline_claim` that called `get_card_details` and appended this block to
the claim answer is gone with the plugin that carried it — the claim answer
is the lock-identity channel, and card dumps belong out of tool answers (RV
§4.1). The `get_card_details` TOOL and its payload contract stay LIVE — only
the claim-answer delivery leg died; the interim law is the coord calling
`get_card_details` itself ONCE for the claimed card, and the CARD.yaml dump
contract lands in cf-140 C05 (forward reference, never a gap).

```text
card_details: <title> (#<cardNumber>)
id: <card id>
card_number: <n>
title: <title>
description: <description, folded to one line>
list_id: <id>
swimlane_id: <id>
archived: <true|false>
sort: <n>
parent_id: <id, empty when the card has no parent>
label_ids: <id>, <id>
labels: <label id>=<label name>, …
custom_fields: <field name>=<raw value>, …
slug_stack: <slug>, <slug>
current_slug: <slug>
checklists: <checklist title>, <checklist title>
  checklist: <checklist title>
    item: <item title> [x]
    item: <item title> [ ]
dependencies: <to id> <type> <color>, …
  dependency: <to id> <type> <color>
collected: <ISO-8601>, from get_card_details
```

An empty value after a colon means the card carries nothing there (no parent,
no slug field, no edges) — absence is spelled by the empty field, never by
dropping the line. `slug_stack` is the whole `slug` custom-field stack,
oldest first; `current_slug` is its newest entry, the one a run names its
surfaces with — always `slug_stack[-1]`, because a pre-flip card carrying a
bare slug (no link form) reads as a one-entry stack of that value. Only an
unset or empty field reads as an empty stack. `checklists` lists every checklist the card carries with its
items in stored order and tick state — all of them, not the kickoff
vocabulary, which is what makes a follow-up card's inherited Lifecycle answers
readable without touching the parent. An empty `items` list means that
checklist has no items: an items read that fails fails the whole call, so the
block never shows an unreadable checklist as an empty one. `dependencies` are
the card's own stored edges (`to_id` is the target card id). The footer stamp
is part of the block: an old block in a long-running session is visible as one.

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
- Intentionally omitted from every tier's surface: attachments, webhooks,
  member/user administration, imports/exports, and entity-level deletion
  (`delete_board`, `delete_card`, `delete_list`, `remove_member`). The
  destructive ops that ARE exposed stay bounded to one object each —
  `remove_rule`, `delete_checklist_item`, and the cf-96 single-card-edge
  removal — every one docstring-marked; `references/call-shapes.md` carries
  the row per tool.
