# EXPLORE.md — AD-284: archive capability for wekan-mcp

Scout grounding for WeKan AD-284 (`im4B4hxzK8SNKMCt8`): add an archive verb to
`containers/wekan-mcp` (extend `update_card` with `archived`, or a bounded
`archive_card` tool). Write tier only; no delete verbs; one card per call.
Line anchors are against this worktree's tip and drift with every edit — the
function-name anchors are the stable ones. Facts only; no design proposed.

## 1. Source layout and tool inventory

`containers/wekan-mcp/`:

- `wekan_mcp/server.py` (2381 lines) — FastMCP server + all tool definitions.
  Entrypoint `main()` at L2370: streamable-http on `0.0.0.0:8080`
  (`WEKAN_MCP_HOST`/`WEKAN_MCP_PORT` env), console script
  `wekan-mcp = wekan_mcp.server:main` in `pyproject.toml`;
  `Dockerfile` `ENTRYPOINT ["wekan-mcp"]`, python:3.15-slim, non-root uid
  65532. Startup validates the credential once (L83-91, `WekanClient()` +
  `validate()`, `SystemExit(1)` on failure).
- `wekan_mcp/wekan.py` (228 lines) — `WekanClient` REST wrapper (see §5).
- `README.md` — the container's own doc surface (§7).

Tools register via two decorators: `@mcp.tool` (reads, 20) and `@_write_tool`
(writes, 21). Current count measured: `python3
tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py`
→ `20 21 41`.

Reads (20): `list_boards`, `get_board`, `list_lists`, `list_swimlanes`,
`list_cards_in_list`, `get_card`, `get_card_details`, `list_comments`,
`list_checklists`, `get_checklist`, `list_rules`, `get_rule`,
`list_custom_fields`, `get_custom_field`, `list_board_members`,
`list_board_dependencies`, `list_card_dependencies`, `preload_board`,
`list_card_activities`, `whoami`.

Writes (21): `create_card`, `update_card`, `move_card`, `create_list`,
`add_comment`, `add_checklist`, `toggle_checklist_item`,
`add_checklist_item`, `delete_checklist_item`, `create_rule`, `update_rule`,
`remove_rule`, `create_custom_field`, `set_card_custom_field`, `update_board`,
`create_swimlane`, `create_label`, `add_card_dependency`,
`edit_card_dependency`, `remove_card_dependency`, `set_card_labels`.

## 2. `update_card` allowed-field set and the "no fields provided" shape

`update_card` (server.py L1086-1110): signature kwargs are exactly
`board_id`, `list_id`, `card_id` (required) + `title`, `description`,
`due_at`, `start_at`, `end_at` (all `Optional[str] = None`). The body is built
by five `if x is not None` guards (L1102-1106); there is **no `archived`
parameter** — it is not rejected by name, it simply does not exist in the
signature or the body map, so an archive intent yields an empty body:

```python
    if not body:
        return {"updated": False, "reason": "no fields provided"}
    _wekan.put(f"/api/boards/{board_id}/lists/{list_id}/cards/{card_id}", json_body=body)
    return {"updated": True, "card_id": card_id, "fields": list(body.keys())}
```

(the identical empty-body guard shape also lives in `update_rule`,
L1331-1332). The exclusion is structural, not a named rejection — the
docstring says "Update mutable fields"; nothing in the code marks `archived`
as deliberately excluded (the module header L15-20 marks only entity-level
DELETIONS as intentionally omitted; archiving is absent from that list too).

## 3. Readonly-tier gating pattern (`WEKAN_MCP_READ_ONLY`)

- Read site: server.py L55-57 —
  `READ_ONLY = os.environ.get("WEKAN_MCP_READ_ONLY", "").strip().lower() in ("1","true","yes","on")`.
- Effect: L93-94 logs the mode; L99-101 defines
  `_write_tool = (lambda fn: fn) if READ_ONLY else mcp.tool` — under readonly,
  write functions are defined but **never registered** (absent from
  `tools/list`, uncallable). Every write verb decorates `@_write_tool`; a new
  write-tier verb follows that decorator and nothing else.
- Module docstring L21-22 states the contract.
- Deployment side: `WEKAN_MCP_READ_ONLY: "true"` is set only on the gpu
  `wekan-readonly` MCPServer entry (§6); dev `boards` and gpu `wekan-admin`
  deliberately do not set it.

## 4. Existing archive-adjacent verbs; `unarchive`

- No verb touches archive state. `move_card` (L1113-1129) PUTs
  `{listId, [swimlaneId]}` only. `grep -ri unarchive containers/wekan-mcp` →
  zero hits. `archived` appears in server.py only as a READ-side projection /
  docstring fact: `_slim_board` L112, `_slim_card` L132, `get_card` note L256
  ("this route also returns archived cards; check the `archived` field"),
  `get_card_details` L416/L518, `preload_board` L2010/L2143 ("Archived cards
  are FLAGGED (archived: true), never silently dropped"), dependency reads
  L1787.
- Caveat grounded in `set_card_custom_field`'s docstring (L1408-1413): "Both
  legs exclude archived cards (v9.99 selectors filter archived:false): the
  update leg errors, the attach leg silently updates nothing" — i.e. an
  archived card changes which routes still act on it; a reversible archive
  verb must reckon with the v9.99-style `archived:false` selector on the
  list-scoped update route.
- Upstream evidence both directions exist: webhook activity names
  `act-archivedCard` and `act-restoredCard`
  (`skills/wekan-api/references/webhook-data.md` L105-106); the rule-action
  vocabulary includes `archive` (`rest-api-overview.md` L384).

## 5. REST helper a new verb would reuse

`wekan_mcp/wekan.py` — `WekanClient.request(method, path, json_body, params)`
(L175-223) with sugar `get/post/put/delete` (L225-228); bearer from
`WEKAN_TOKEN` or minted from `WEKAN_USERNAME`/`WEKAN_PASSWORD` via
`POST /users/login` (L104-144), refresh-once-on-401; raises `WekanError` on
4xx and on HTTP-200 embedded `{error, reason}` bodies.

Card-update routes already exercised in this codebase, two shapes:

- List-scoped (what `update_card`/`move_card` use):
  `PUT /api/boards/{board_id}/lists/{list_id}/cards/{card_id}` (L1109, L1128).
  Documented in `skills/wekan-api/references/rest-api-overview.md` L301 as
  "Update any subset of fields", with the v12.65-vs-v12.99 `sort` gate facts
  and the same-board `listId` move-branch side effects; the live wekan pin is
  chart 12.99.0 (`services/home/prod/Chart.yaml`, per rest-overview L303).
- Bare card route (what `create_card`'s `parent_id` leg uses, L1075-1078):
  `PUT /api/boards/{board_id}/cards/{card_id}` with `{"parentId": …}` —
  proven to accept a targeted single-field body on the bare route.

**Gap for research**: the card request cites "PUT
/api/boards/:boardId/cards/:cardId with archived:true (wekan-api skill)", but
`rest-api-overview.md` does NOT document that bare route as a card-update
route (only its `/checklists/...` subpaths appear) and nowhere states whether
the upstream update route accepts `archived` in the body (upstream allowlist
unverified here). Whether `archived:true` rides the list-scoped route, the
bare route, or needs a dedicated upstream archive route is an upstream-source
question — flagged as an open question below.

## 6. Test harness and deployment wiring

Tests — `tests/wekan-mcp/`, bash contract batteries + one python parity
reader; **no pytest, no server start, no network** (suite README: live
`tools/list` readbacks stay USER-owned):

- `registry-parity.py` — single reader of the registry (`counts` / `claims` /
  `rows` modes; parses the decorators in server.py via ast); answers
  `20 21 41` today and a new verb moves the numbers with **no suite edit**.
- Suites (`bash tests/wekan-mcp/<suite>.sh [tN …]`, arm counts in
  `tests/wekan-mcp/README.md`): `tools.sh` (10), `create-card-position.sh`
  (20), `dependencies.sh` (11), `board-provisioning.sh` (9),
  `card-activities.sh` (9), `rest-overview-v102.sh` (8), `skill-surface.sh`
  (8), `preload-folds.sh` (7), `card-details.sh` (7), `create-list.sh` (6),
  `slug-stack.sh` (5), `board-context.sh`; plus `tests/cf96-deploy/surface.sh`
  t3 reads the counts. The doc-parity arm (`board-provisioning.sh` t6,
  L480-547) compares README/SKILL/call-shapes/wekan-api count claims against
  the live registry — a new verb reddens every doc that still says 41 until
  the docs move in the same change. Known pre-existing reds to attribute,
  never fix, per the suite README's red-posture section (`create-card-position.sh`
  t18 + `board-context.sh` t6, `agent-perms/surface.sh` A11 drift;
  cf-169-designed reds in `card-details.sh` t2/t4/t6/t7).
- CI: no dedicated workflow for this container's tests found under
  `.forgejo/workflows/`; the container build lane is
  `.forgejo/workflows/build-containers.yaml` (per-container directory
  detection on the tag ledger). Fleet-shape guards live in
  `tests/services/dev-mcp-fleet.sh` (t7/t9 pin the dev `boards` image
  equality and the wekan-mcp ExternalSecret three-key shape).

Deployment wiring — the three servers are `hivetools` MCPServer entries (no
standalone chart dir), all on image `ghcr.io/ownyourio/wekan-mcp:v162`:

- dev `boards` (write tier): `services/dev/prod/values.yaml` L486-527 —
  `transport: streamable-http`, `mcpPort: 8080`, `envFrom` secretRef
  `wekan-mcp` (username/password/url from ONE Bitwarden LOGIN item;
  template `services/dev/prod/templates/secret-wekan-mcp.yaml`);
  `WEKAN_MCP_READ_ONLY` deliberately NOT set (comment L480-485).
- gpu `wekan-readonly`: `services/gpu/prod/values.yaml` L1494-1530 — sets
  `WEKAN_BASE_URL` + `WEKAN_MCP_READ_ONLY: "true"`, `secrets:` maps the
  `wekan-mcp` Secret's `WEKAN_TOKEN` (ExternalSecret
  `services/gpu/prod/templates/secret-wekan-mcp.yaml`, bitwardenIds
  `wekan-mcp`).
- gpu `wekan-admin`: same block L1531-1568, no `WEKAN_MCP_READ_ONLY`.

## 7. Doc surfaces a new verb must move together

Count-claim law: registry-parity `claims`/`rows` modes + `board-provisioning.sh`
t6 mean every surface below stating a count must move to the new number in
the same change (stale-count residue is a designed red):

- `containers/wekan-mcp/README.md` — L9 "41 typed tools" + the write-side
  summary paragraph; tool table (one row per registered name; `update_card`
  row L133 "Edit title/description/dates"); the intentionally-omitted
  paragraph after the table.
- `skills/wekan-mcp/SKILL.md` — tier table L45-47 ("full, 41 tools" cells —
  t6 pins exactly two such cells, readonly stays "none"); the evidence
  paragraph "41 = 20 reads + 21 writes" (around L33-43); the "Pointers"
  section's intentionally-omitted list (deletions — archive is not a
  deletion, but the surface list is where a reader looks).
- `skills/wekan-mcp/references/call-shapes.md` — L3 "all 41 tools" and the
  per-tool arg table (`update_card` row L78: "Covers title/description/dates
  only — no label or custom-field parameters exist here").
- `skills/wekan-api/SKILL.md` — L40 "full 41-tool surface", L48 "The server
  exposes 41 typed tools".
- `AGENTS.md` — the `skills/` self-written-skills line (L52-54, already
  names `wekan-mcp`) and the MCP server table row for
  `readonly-global-wekan`/`admin-global-wekan` (L586). Reminder: `AGENTS.md`
  is rulesync-generated — edits go to `.rulesync/rules/` and regenerate.
- `tests/wekan-mcp/README.md` — arm-count table and any suite that pins the
  new tool's shape (precedent: each landed verb re-pinned its suite in the
  same commit, cf-68 friction).

## RESULT

```
RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-feat-ad-mcp-archive-capability/EXPLORE.md]
commands_run: [python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py => pass (20 21 41)]
deviations: none
friction: none
open_questions: Needs research: yes — (1) upstream route facts: which PUT accepts archived:true (list-scoped /lists/:fromListId/cards/:cardId vs bare /api/boards/:boardId/cards/:cardId vs a dedicated archive route), whether the bare route's allowlist includes archived, and the v9.99 archived:false selector's effect on reversibility (unarchive) — rest-api-overview.md does not document the bare card-update route at all; (2) whether the deployed fleet (:v162 pin, lag law) matters for the validation AC "verb appears in tools/list on an admin-tier build" — the validation presumably runs against a fresh build, not the pinned deploy; coord/plan to decide.
next_suggested: agent-plan reads EXPLORE.md; commission agent-research for the upstream archived-route question before locking the update_card-extension vs archive_card choice.
```