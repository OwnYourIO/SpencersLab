---
name: wekan-api
description: Interact with a WeKan open-source kanban server via its REST API — authenticate, manage boards/lists/swimlanes/cards/checklists/comments/custom-fields/attachments, and handle outgoing webhooks. Use this skill whenever the user mentions WeKan, Wekan, a self-hosted kanban board, an "open-source Trello alternative," or asks to script/automate kanban actions against a WeKan instance (creating cards from tickets, syncing boards, receiving board events, migrating from Trello/Jira into WeKan, etc.), even if they don't explicitly say "REST API." Also use when the user references endpoints like `/users/login`, `/api/boards`, or files like `api.py` from the wekan/wekan repo. This skill also covers the lab's `wekan-mcp` server (`containers/wekan-mcp`), which exposes the high-frequency subset of these operations as MCP tools.
---

# WeKan REST API Skill

Tools and reference material for driving a WeKan server through its REST API.

## When this skill applies

Use it when the user wants to:

- Read or mutate data on a WeKan instance (boards, lists, swimlanes, cards, checklists, comments, custom fields, labels, members, attachments).
- Authenticate against WeKan and manage bearer tokens.
- Set up or consume outgoing webhooks for kanban events.
- Migrate data into WeKan from Trello, Jira, CSV, etc., or export it out.
- Stand up a local WeKan instance for API testing.

If the user is just looking for UI help, general kanban advice, or non-WeKan tools (Trello, Jira, Planka, Kanboard), this skill is not the right fit — say so and redirect.

## Prefer the wekan MCP server when it is available

For generic MCP board work — call shapes, projections, failure modes, the
board-context block schema — load the `wekan-mcp` skill (`skills/wekan-mcp/`);
it owns the agent-side tool surface. This section keeps the deployment and
credential story, and the rest of this skill owns raw REST plus server
internals (with the rules-engine vocabulary and MCP-over-HTTP recipe in
`references/wekan-mcp-ops.md`).

In SpencersLab, prefer the **`wekan` MCP server** over raw REST calls. It is an
in-repo server (`containers/wekan-mcp`), published as
`ghcr.io/ownyourio/wekan-mcp` and deployed on the lab's ToolHive platform
(`charts/hivetools`). Three deployments share that image:

- **`wekan-readonly`** — `https://mcp.gpu.spencerslab.com/wekan-readonly/mcp`
  (Keycloak OIDC audience `wekan-readonly`): read tools only; write tools are
  never registered (`WEKAN_MCP_READ_ONLY=true`).
- **`wekan-admin`** — `https://mcp.gpu.spencerslab.com/wekan-admin/mcp`
  (audience `wekan-admin`): the full 51-tool surface. The two gpu tiers share
  one long-lived `WEKAN_TOKEN`.
- **`boards`** on the dev cluster — the pipeline board-intake endpoint. It
  authenticates by login-mint instead: the pod gets `WEKAN_USERNAME` +
  `WEKAN_PASSWORD` from a Bitwarden LOGIN item (the base URL rides that
  item's URI field) and the client exchanges the pair for a bearer at
  startup, re-minting once on a 401.

The server exposes 51 typed tools:

- **Read:** `list_boards`, `get_board`, `list_lists`, `list_swimlanes`,
  `list_cards_in_list`, `get_card`, `list_comments`, `list_checklists`,
  `get_checklist`, `list_rules`, `get_rule`, `list_custom_fields`,
  `get_custom_field`, `list_board_members` (user ids + nine normalized
  role booleans; usernames are site-admin-gated REST, so each entry
  carries `username: null` + a `username_resolution` note),
  `list_board_dependencies` / `list_card_dependencies` (the board's Red
  Strings lines board-wide / one card's stored edges, passed through as the
  route answers), `search_cards` (board-scoped card search on ONE
  board-export GET: case-insensitive title substring, comment-text
  substring, card number — int or `AD-<n>` — id and list/swimlane/label
  filters, AND-combined; archived excluded by default,
  `include_archived=True` opts in flagged; rows exactly
  `{id, card_number, title, archived, labels}` with `labels` an id→name
  map), `preload_board` (ONE board-export GET — `attachments=false`
  plus a `fields=` selection — reshaped to swimlane→list→cards with per-card
  `{id, card_number, label_ids, slug, archived, sort, parent_id, checklists}`
  (`checklists` = `[{id, title, items: [{title, finished}]}]`, kickoff
  vocabulary only; `checklists` is itself a `fields=` section) + dependency
  lines + label/field name maps, and a `title` on every swimlane/list entry;
  archived flagged not dropped, card titles/descriptions not carried;
  optional `swimlane_titles` bounds the read client-side),
  `get_card_details` (ONE card, shaped for the claim-time context block: the
  card fields incl. `sort`/`parent_id`, `labels` as `{label id: name}`,
  `custom_fields` as `{field name: raw value}`, EVERY checklist as
  `[{id, title, items: [{title, finished}]}]` in stored order (no kickoff
  vocabulary filter, so a follow-up card's inherited checklist answers read
  without touching the parent), the card's own edges as
  `[{to_id, type, color}]`, and the `slug` field both ways — `slug_stack`
  oldest-first plus `current_slug` (newest); archived cards flagged not
  dropped, and a card that does not read as a card document raises rather
  than answering empty), `list_card_activities` (one scoped board export GET
  — `fields=activities` plus the `cardId` scope key, attachments off; the
  v12.99 streaming exporter scopes its activitySelector to the export's
  cards) filtered to the card client-side and slimmed to the seven
  classifier fields in the wire vocabulary (id, the activity type, `userId`,
  `cardId`, `value`, `oldValue`, `createdAt` — the exact wire keys are the
  tool docstring's contract); the export's ungated `users[]` section and
  inline base64 avatars are stripped from the answer (the admin
  `disableExportAvatars` flag state was never read from the live instance —
  the O6 probe leg); a bodyless / 200-with-error / 4xx answer RAISES — the
  payload carries no degradation flag, so `[]` is a card with no activities)
  and `whoami` (the service user's own `{user_id, username}` — the
  unspoofable actor key the self-change filter leans on: an activity's
  `userId` comes from the bearer token, so the agent's own id comes from
  the token, not a body field; re-asks the startup-validated `GET /api/user`
  read per call through the shared client — a token that expired since
  startup rides the client's refresh-on-401 re-mint, never a second login;
  board-independent; a failed or error-body answer RAISES, a null `username`
  is an absent value, not an outage), `list_card_attachments` (the card's
  attachments slimmed to the route's own fields — `success: false` raises
  with its message, never an empty list; names and sizes ride, file bytes
  never do) and `download_card_attachment` (writes the attachment to a
  caller-named path and answers `{path, content_type, size}` — never the
  bytes inline)
- **Write** (every tier except `wekan-readonly`): `create_card` (optional
  `default_checked` map — checklist title → item titles to arrive CHECKED;
  bounded-polls the rules-created checklist, then PUTs the exact-title
  items; optional trailing `parent_id` — two-step create→PUT lineage, a miss
  reports `parent_id_set: false` and never rolls back, and no typed edge is
  drawn for it; optional trailing `position` — `"top"` (the default) head-inserts
  the card, `"bottom"` keeps the create route's append, and the placement is a
  second-leg `sort` write that fires no `moveCard` activity and runs no list
  rules, always answering `position`/`sort`/`positioned`/`position_error` and
  never rolling a created card back),
  `update_card`, `move_card`, `add_comment`, `add_checklist` (a checklist the
  human asked for, or a pre-rule card to backfill — never one of the standard
  sets a createCard rule already provisions on a card you are creating),
  `add_checklist_item`, `toggle_checklist_item`, `delete_checklist_item` (destructive, scoped to
  one item), `delete_checklist` (destructive, bounded to one whole checklist —
  its items and ticks cascade server-side), `create_rule`, `update_rule`,
  `remove_rule` (marked
  destructive), `create_custom_field`, `set_card_custom_field`,
  `create_list` (optional `swimlane_id` + `position`; omitted `swimlane_id`
  binds the board's first swimlane, and `position` rides a second, non-atomic
  same-board move POST — a failed reposition reports `positioned: false` +
  `position_error` and never fails the create),
  `update_board` (title-only rename via the dedicated title route — board id
  and the cardNumber sequence survive by construction; board-admin gate),
  `create_swimlane` (optional explicit `sort`, else appends at max+1; the
  hydrated echo carries the actual `sort`), `create_label` ((name, color)
  idempotent, 25 named colors validated client-side — hex rejected with the
  allowed list before any request), `add_card_dependency` (UPSERT a typed
  card→card edge — a repeat add updates, never duplicates; the 7 types gate
  client-side like `create_label`'s colors), `edit_card_dependency`,
  `remove_card_dependency` (marked destructive, one edge),
  `set_card_labels` (bulk add/remove board labels on ≤500 cards in one POST),
  and `archive_card` / `unarchive_card` (archive and restore one card — the
  card's list is resolved from the single-card GET, no list id argument; a
  redundant-state call raises before any write; REST archive emits no
  activity/webhook/`archivedAt` and is reversible) and
  `upload_card_attachment` (a LOCAL FILE PATH streamed as the raw request
  body to the card — a missing path raises before any request; the WRITE
  verb of the attachment trio, so the read-only tier's catalog never lists
  it), and the AD-376 custom-field management trio —
  `rename_custom_field`, `replace_dropdown_options` and
  `delete_custom_field` (bounded field restructure on the field-level
  PUT/DELETE routes; each pre-reads the field and fails loud on an absent
  id before any write — v12.99 has no 404 guard; the options replace
  preserves option ids for name-matching items and requires
  caller-supplied ids for new ones; the delete is destructive — its
  before-remove hook strips the field's stored values from every card)

Using it keeps the credential (bearer or login pair) entirely out of model
context — it lives only in the server pod, injected via ExternalSecret +
Bitwarden — and its errors are sanitized. It targets the bot-enabled instance
`https://wekan.spencerslab.com` (`WITH_API=true`, password-based service user).

Fall back to this skill's raw REST workflow only when:

- the operation is intentionally omitted from the MCP surface — webhooks,
  admin/user management, imports/exports, entity-level
  destructive ops (`delete_board`, `delete_card`, `delete_list`,
  `remove_member`); or
- the MCP server is unavailable, or the task targets a different WeKan
  instance than the lab's.

Whole-checklist removal left the omitted list with AD-193: the bounded
`delete_checklist` verb covers it MCP-side (its items and ticks cascade
server-side; standard-set duplicates wait on explicit owner direction), while
the raw route (`DELETE /api/boards/:boardId/cards/:cardId/checklists/:checklistId`,
carried by `scripts/checklists_comments.py` as `delete-checklist`) stays the
owner-facing path it always was.

Some gaps have MCP-native workarounds instead — per-card custom-field
writes (upsert tool) are documented in `references/wekan-mcp-ops.md`; card
label assignment rode a rules-engine round-trip there until cf-96 shipped
`set_card_labels` (the recipe stays the degrade path on deploys older than
the cf-96 image bump).

### Attachment semantics (as deployed on the pinned build)

The MCP attachment trio wraps the routes `api.py`'s attachment commands
implement — **as deployed on the pinned v12.99 build**, not the wiki's older
multipart route (the wiki describes `POST
/api/boards/:boardId/swimlanes/:swimlaneId/lists/:listId/cards/:cardId/attachments`
as multipart/form-data; the shipped `api.py` uses the raw-body routes
below, and this skill cites the deployed shape):

- List — `GET /api/attachment/list/{boardId}/{swimlaneId}/{listId}/{cardId}`
  (`api.py` `listcardattachments`), answering `{success, attachments,
  message}` with `attachmentId`/`fileName`/`fileSize`/`fileType`/
  `storageBackend`/`createdAt` per entry.
- Upload — `POST /api/attachment/upload` (`api.py` `uploadattachment`): the
  file streamed as the RAW request body at `application/octet-stream`, the
  placement ids (`boardId`, `swimlaneId`, `listId`, `cardId`) plus `fileName`
  and `fileType` riding as query params — not multipart, not a base64 body.
- Download — `GET /api/attachment/download/{attachmentId}?raw=1` (`api.py`
  `downloadattachment`): raw bytes to a file; no JSON wrapper.

Storage backends (fs / gridfs / s3) are a server setting
(`ATTACHMENTS_UPLOAD_MAX_SIZE`, `ATTACHMENTS_UPLOAD_MIME_TYPES` — see
`references/config-reference.md`); a rejected MIME type or an over-cap file
fails at the route, and the tools surface that failure, never retry it.

For deploying or modifying the MCP server itself, see
`skills/helm-chart-creation/references/mcp-servers.md` (platform wiring) and
`containers/wekan-mcp/README.md` (server internals).

## Ground truth and version pinning

WeKan releases **frequently** (near-daily). Two facts drive everything else in this skill:

1. **The generated docs at `https://wekan.fi/api/vX.YZ/` lag the code**, sometimes by many minor versions. Documented content-types (`multipart/form-data`) and some documented endpoints do not match reality.
2. **The wiki itself states "REST API is not complete yet, please add missing functionality with pull requests to devel branch."**

Therefore, when the user's target version matters (which is almost always):

- Ask for or confirm the target WeKan version. Pin it.
- Treat these repo files as **canonical**, in this order:
  1. `https://github.com/wekan/wekan/blob/main/api.py` — the official Python CLI. It is the widest and most current surface (attachments, admin settings, imports).
  2. `https://github.com/wekan/wekan/tree/main/models/*.js` — the Meteor model files that actually declare the routes.
  3. `https://github.com/wekan/wekan/tree/main/docs/API/` and the GitHub wiki `REST-API-*` pages — human-readable but partially stale.
  4. The generated Redoc HTML at `wekan.fi/api/vX.YZ/` — useful for schemas but version-lagged.
- On upgrade, diff `api.py` and the relevant `models/*.js` to see what changed.

## Standard workflow

1. **Confirm target WeKan version and base URL.** The base URL is the site root (e.g. `https://boards.example.com`), *not* including `/api`. Dev servers use `http://localhost:3000`; Docker maps to port `8080` internally.
2. **Reuse the caller's existing token.** This skill assumes the user has already logged in out-of-band (once) and has a bearer token available as `WEKAN_TOKEN`. Do not build login flows into scripts. If the user needs to obtain a token in the first place, see the `/users/login` section in `references/rest-api-overview.md` — a single JSON POST returns a token they can then reuse indefinitely.
3. **Send all authenticated requests with** `Authorization: Bearer <token>` and, for writes, `Content-Type: application/json`.
4. **Resolve IDs top-down** (board → swimlane/list → card). Child endpoints require parent IDs. Cache the ID map for a session.
5. **Check response bodies for errors even on HTTP 200.** Several routes return 200 with an embedded error object.
6. **Do not assume pagination or rate limits.** There is no cursor/page parameter on list endpoints and no documented API rate limiting. Plan for large payloads and add your own client-side backoff for slow boards.
7. **On upgrade or unexpected behavior**, re-verify the endpoint against `api.py` / `models/*.js` for the pinned version.

## Non-obvious facts to encode into any code you write

These come up repeatedly and are easy to get wrong:

- **`WITH_API=true`** must be set on the server, or every REST call returns an auth error even with a valid token. If the caller gets 401 with a token they know is fresh, this is usually why.
- **Tokens are long-lived by default** — the server env `ACCOUNTS_COMMON_LOGIN_EXPIRATION_IN_DAYS` defaults to 90. A token obtained once can be reused for the whole lifetime. **But**: old tokens remain valid after re-login (GitHub issue #1437), so the caller cannot "rotate" a token by logging in again. To invalidate a leaked token, an admin must disable/re-enable the user via `PUT /api/users/:id` or reset their tokens directly in Mongo.
- **HTTPS only.** The bearer token is a long-lived credential; treat it like a password. Never log it, never commit it, never send it over plain HTTP.
- **The `isAdmin: true` field is ignored** on the "add member to board" endpoint — added members come in as non-admin regardless. To promote a member, use the separate role-setting endpoint (`POST /api/boards/:id/members/:userId`).
- **Some endpoints require the global admin** (the first-created user): `GET /api/users`, `/api/settings`, `/api/admin/attachment-settings`, most bulk/global operations. If the token belongs to a non-admin, expect 403 on these.
- **Webhook receivers must return `200 OK` immediately**, or WeKan's activity processing stalls. Do work asynchronously.
- **Not every activity fires a webhook.** Don't rely on webhooks for full audit coverage.
- **Attachment upload used to be missing** (issue #1482) and is now implemented via the routes exposed by `api.py`'s `uploadattachment` command. Older WeKan versions won't have it.

### If you need to help the caller obtain a token in the first place

- POST JSON (not form data — form data is documented as broken) to `/users/login`: `{"username": "...", "password": "..."}`. `email` may be substituted for `username`. Username and password are case-sensitive.
- The response contains `id`, `token`, and `tokenExpires`. Save the token; that's what goes into `WEKAN_TOKEN`.
- **LDAP/OIDC-only accounts cannot use `/users/login`.** For SSO deployments, an admin must provision a dedicated password-based service account.

## Configuration the skill expects

Read these from environment variables. Never hardcode credentials.

- `WEKAN_BASE_URL` — e.g. `https://boards.example.com`. No trailing slash, no `/api`.
- `WEKAN_TOKEN` — bearer token the caller obtained out-of-band. Reused across all scripts. Treat as a long-lived credential.
- `WEKAN_WEBHOOK_TOKEN` (optional, only for `webhook_receiver.py`) — the token WeKan is configured to send on outgoing webhooks, for receiver-side verification.

Every script in `scripts/` uses this convention. `auth.py` validates the token by fetching `/api/user` on session construction, which also populates `session.userId` for the scripts that need to default `authorId` or `owner`.

## What lives in this skill

**`references/`** — read the one that matches the task; do not preload all of them.

- `rest-api-overview.md` — endpoint tables per resource (Login, Users, Boards, Board Members, Lists, Swimlanes, Cards, Checklists, Checklist Items, Card Comments, Custom Fields, Integrations, Attachments, Admin) with JSON curl examples. **Start here for CRUD questions.**
- `api-py-cheatsheet.md` — command-by-command map of the official `api.py` CLI, which is the newest surface. **Consult when the wiki/Redoc don't cover something** (esp. attachments, admin settings, imports).
- `webhook-data.md` — outgoing webhook configuration, payload shape, activity-type catalog, receiver contract. **Consult for any event-driven feature.**
- `config-reference.md` — server env vars that affect the API (`WITH_API`, `ROOT_URL`, `MONGO_URL`, `WRITABLE_PATH`, CORS, token lifetime, attachment settings). **Consult when setting up a test instance or debugging server-side errors.**
- `wekan-mcp-ops.md` — field learnings from driving the lab's wekan-mcp servers through MCP: direct endpoint verification (session catalogs go stale after image swaps), slim-projection key names, rules-engine vocabulary + proven recipes (`addChecklistWithItems`, `addLabel`), `move_card`'s top-insert order semantics, the label-assignment workaround, custom-field upsert behavior, and the ToolHive/ghcr deploy-verify loop. **Consult when automating boards through MCP tools or verifying a deployed server.**

**`scripts/`** — runnable Python examples. Each is self-contained and reads config from environment variables. All use only the stdlib except where marked.

- `auth.py` — `WekanSession` wrapping a pre-obtained bearer token from `WEKAN_TOKEN`; validates by fetching `/api/user` on init and exposes `session.userId` for the other scripts.
- `boards_crud.py` — list, get, create (with owner + color), copy, export, delete boards; add board members with correct role.
- `lists_swimlanes_cards_crud.py` — create list + swimlane, create card, move card between lists, update fields, delete.
- `checklists_comments.py` — add checklist, add items, toggle item state, delete a whole checklist (the cascade route), add comment.
- `webhook_receiver.py` — minimal Flask receiver that returns 200 immediately, verifies optional token, dispatches on activity type. Requires `flask`.
- `attachments.py` — list attachments on a board, upload a file to a card, download an attachment, delete. Uses `api.py`-style routes for the current WeKan version.

## How to approach a new task

1. **Match the task to a reference file** and skim it before writing code. If the task involves an endpoint not in the reference files, tell the user the reference is version-lagged and confirm the endpoint by fetching `api.py` or the relevant `models/*.js` from the pinned version tag on GitHub.
2. **Adapt the closest script in `scripts/`** rather than writing from scratch. The auth + retry pattern in `auth.py` should be copied verbatim into any new script.
3. **When the user asks for a client library** rather than raw scripts, recommend one of:
   - `bastianwenske/python-wekan` (PyPI `python-wekan`) — object-oriented, `WekanClient → Board → List → Card`, Python ≥3.9. Good default.
   - `wekan/wekan-python-api-client` — the official fork, install via git.
   - `desertbit/wego` — Go client with auto token renewal.
   - n8n's built-in **Wekan node** for no-code workflows (falls back to the HTTP Request node for uncovered ops).

   Note in the recommendation that all of these lag WeKan itself and may need to be supplemented with raw HTTP for the newest routes.
4. **When something doesn't work**, check in this order: server has `WITH_API=true`; base URL has no trailing `/api`; body is JSON not form data; the token is still valid and belongs to a user with the needed permission (401 vs 403 tells you which); endpoint exists in the pinned version's `api.py`/`models/*.js`; response body doesn't contain an embedded error despite HTTP 200.

## Local test instance

If the user wants to test without touching production, spin up a local instance with Docker. See `references/config-reference.md` for a minimal `docker-compose.yml` and the required env vars. The first registered user becomes the global admin.

## SpencersLab instances

- `wekan.spencerslab.com` — the **bot instance** (`OIDC_REDIRECTION_ENABLED=false`, so password login via `/users/login` works). Target for API scripts and MCP clients; use a dedicated password-based bot account.
- `boards.spencerslab.com` — the **human instance** (Keycloak SSO via proxy-local).
- Both releases share one MongoDB, so the data behind them is the same.
- In-lab MCP access: the `wekan-readonly` / `wekan-admin` tier servers on `mcp.<domain>` (deployed via `charts/hivetools`, image `ghcr.io/ownyourio/wekan-mcp` from `containers/wekan-mcp`) — see "Prefer the wekan MCP server when it is available" above.
- **Observed quirk**: unauthenticated `GET /api/user` returns **502** (not 401) on these instances — treat a 502-on-`/api/user` as an auth failure (missing/invalid/expired token).
