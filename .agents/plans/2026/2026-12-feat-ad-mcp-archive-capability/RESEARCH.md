# RESEARCH.md — AD-284: which WeKan route archives a card, and what it costs

Deep-research answers to the four questions in the research ask, grounded in the
upstream `wekan/wekan` source at tag **v12.99** (the deployed generation — see
§3) with v9.99 and `main` cross-checked, plus this repo's `skills/wekan-api/`
references and `containers/wekan-mcp/wekan_mcp/server.py`. Read EXPLORE.md
first; it holds the codebase facts this builds on. Upstream line anchors below
are against raw files fetched at tag v12.99 (fetched 2026-12-16):
`server/models/cards.js`, `models/cards.js`, `server/lib/restCardHelpers.js`,
`server/rulesHelper.js`, `api.py`.

## 1. Which route accepts an archive write — and the card's cited route does not exist

**The bare card route `PUT /api/boards/:boardId/cards/:cardId` does not exist
upstream — in any generation checked.** In v12.99 the card-route handlers in
`server/models/cards.js` are: list-scoped GET/POST/PUT/DELETE, `GET
/api/cards/:cardId` (single-card read), counts, `cards/bulk` POST/DELETE,
`cards/labels` POST — there is **no bare-card PUT** (handler inventory at
v12.99 L1365-2717; `main` re-checked 2026-12-16: only
`PUT /api/boards/:boardId/lists/:listId/cards/:cardId` and
`PUT /api/boards/:boardId/cards/bulk` exist). The repo's own `server.py`
already says so in `get_card`'s comment ("WeKan has no
/api/boards/:boardId/cards/:cardId route — the single-card lookup is
/api/cards/:cardId"). So the AD-284 card description's citation ("PUT
/api/boards/:boardId/cards/:cardId with archived:true") is wrong twice: wrong
route, and wrong body key (§1b).

**The canonical single-card archive route is the existing list-scoped update
PUT: `PUT /api/boards/:boardId/lists/:fromListId/cards/:cardId`, body key
`archive`** — v12.99 `server/models/cards.js` L2137-2146:

```js
// Issue #5546: archive / de-archive a card. The selector intentionally does
// NOT pin listId: a caller who only wants to set archived=false cannot
// reliably supply the archived card's listId (the list-scoped GET hides
// archived cards), so matching on board + card id is enough. `archived:
// !archive` still guards against a redundant no-op write.
if ('archive' in req.body) {
  const archive = String(req.body.archive).toLowerCase() === 'true';
  await Cards.direct.updateAsync(
    { _id: paramCardId, boardId: paramBoardId, archived: !archive },
    { $set: { archived: archive } },
  );
  updated = true;
}
```

Facts from that branch:

- **Key is `archive`, not `archived`.** Value coercion is
  `String(req.body.archive).toLowerCase() === 'true'` — a JSON boolean `true`
  works (`String(true) === 'true'`); everything else means false (unarchive).
  Case-insensitive strings work too.
- **No dedicated archive endpoint exists.** The official `api.py` CLI has no
  archive command either — its only archive mention is a rules-engine example
  (`addrule … '{"actionType":"archive"}'`, v12.99 `api.py` L1743-1747). The
  rules engine's `archive`/`unarchive` actions (v12.99 `server/rulesHelper.js`
  L913-921) call the model methods `card.archive()`/`card.restore()`, which
  are a *different* code path (§4).
- **Archiving does NOT require moving the card out of its list.** The write's
  selector pins `{_id, boardId}` only — not `listId`. But the handler's
  before-edit lookup at the top of the same PUT **does** pin listId
  (L1785: `Cards.findOneAsync({_id, boardId, listId: paramListId})`), and a
  miss 404s before any branch runs — so the URL's `fromListId` must equal the
  card's current `listId` (which an archived card keeps, and which the
  single-card GET publishes, §2). Net: the list-scoped route works for
  archive and unarchive; the caller just has to name the card's live list.
- **Idempotence guard, loose response.** `archived: !archive` prevents a
  redundant write, but `updated = true` is set unconditionally inside the
  branch — archiving an already-archived card still answers 200.
- The same branch exists verbatim in **v9.99** (v9.99
  `server/models/cards.js` L1305-1316) — the shape is stable across both
  generations and `main`.

### 1b. Sending `archived: true` is not ignored — it 404s

`archived` is not read anywhere in the PUT handler, and it is not in
`parseCardScalarFields` (which covers only `sort`, `isOverTime`,
`description` — v12.99 `server/lib/restCardHelpers.js`, #6877). A body of
`{archived: true}` alone therefore leaves `updated === false` and hits the
handler tail: `sendJsonResult(res, { code: 404, data: { message: 'Error' } })`
(v12.99 L2192-2195). Through `WekanClient` that raises `WekanError` — so a
mis-keyed archive attempt fails loud, it does not silently no-op. (The
silent-no-op class applies only to *field* branches on an already-archived
card — §2.)

### 1c. Contradiction with EXPLORE.md: `create_card`'s parent_id leg

EXPLORE.md §5 says the bare route is "proven to accept a targeted single-field
body" via `create_card`'s `parent_id` leg (`server.py` L1075-1078 PUTs
`{"parentId": …}` to `/api/boards/{board_id}/cards/{card_id}`). No such route
exists at v9.99, v12.99 or `main` (§1), so that leg must be 404ing and
reporting `parent_id_set: false` (the branch catches `WekanError` and never
rolls back — the failure is designed to be soft). Not in AD-284's scope to
fix; flagged so the plan does not cite that leg as evidence the bare route
works, and so nobody builds the archive verb on the same phantom route.

## 2. Reversibility — yes, via the same route; what archiving breaks

**Unarchive is the same list-scoped PUT with `archive: false`.** No dedicated
restore route exists. Upstream documents the exact flow in the single-card GET
(v12.99 `server/models/cards.js` L1426-1428, #5546):

```js
// Issue #5546: this single-card GET looks up by id ONLY (no archived filter),
// so it returns archived cards too — letting a caller inspect an archived card
// (e.g. to read its listId) and then de-archive it via PUT archive=false.
```

That is the repo's existing `get_card` (`GET /api/cards/:cardId`), which
projects `listId` — so the recover loop is `get_card` → list-scoped PUT
`{archive: false}` with the card's current list in the URL. One REST
unarchive path, one route, reversible.

**What an archived card stops answering** (all v12.99
`server/models/cards.js`):

- **List-scoped GET** `/lists/:listId/cards` filters `archived: false`
  (L1397-1408) — archived cards vanish from `list_cards_in_list` and from
  board-context collection (which is why `preload_board`/board exports, a
  different route family, flag them instead — EXPLORE §4).
- **Every field-write branch of the PUT** (title, sort, parentId, description,
  labelIds, dates, spentTime, customFields, members, assignees, move branches)
  selects `{…, archived: false}` — on an archived card each `$set` matches
  nothing, while the branch still sets `updated = true` and answers **200**:
  a silent no-op. This is the mechanics behind `set_card_custom_field`'s
  docstring ("the attach leg silently updates nothing") and why `move_card`
  on an archived card is a no-op that reports success.
- **Custom-field value POST** filters `archived: false` (the "update leg
  errors" half of the same docstring).
- **Exceptions — branches that still act on archived cards:** `archive`,
  `dueComplete`, `stickers`, `locations` (their selectors do not pin
  `archived`). So an archived card's "complete" flag remains writable.
- The single-card GET and `GET /api/boards/:boardId/cards_count`-family reads
  behave as documented elsewhere (single-card GET returns archived cards).

## 3. Version context — the fleet runs v12.99; the archive branch predates the v9.99 selector notes

- Deploy pin: `services/home/prod/Chart.yaml` pins wekan chart **12.99.0**
  (both the `wekan` and `boards`-aliased entries) → upstream **v12.99**.
  `rest-api-overview.md` L305 already treats v12.99 as the live spelling.
- The "v9.99 selectors filter archived:false" phrasing in the codebase
  (EXPLORE §4, `set_card_custom_field` docstring) records the lab's *older
  deployed generation* at check time (rest-api-overview L351: rules were
  verified on v9.99, "the lab's deployed version at check time"). The
  archive-relevant selector facts are identical at v9.99 and v12.99: the
  `archive` branch, its `archived: !archive` guard and the field branches'
  `archived: false` selectors all exist in both (v9.99 L1305-1316 verified
  against the fetched v9.99 file). **No behavior-generation difference for
  archiving** — the v12.99 refactor (`parseCardScalarFields`, #6877) touched
  sort/isOverTime/description only, not the archive branch.
- There are no `archiveCard`/`unarchiveCard` upstream methods. The model
  methods are `archive()`/`restore()` (v12.99 `models/cards.js` L3043-3059):
  they cascade to sole-parent children and stamp `archivedAt` on archive —
  and they are what the **rules engine** (`archive`/`unarchive` actions,
  rulesHelper L913-921) and the UI/meteor-method path call. REST does not go
  through them (§4).

## 4. Design fact — `archive` is a dedicated branch, not a plain field; side-effect ledger

`archive` is **not** a plain card field like the ones `update_card` already
maps. It is a discrete branch with its own selector, coercion and write path
(`Cards.direct`), and that path skips everything the collection-hook path
does:

| Effect | REST `archive` branch | UI / rules path (`card.archive()`/`restore()`) |
|---|---|---|
| Card activity (`archivedCard`/`restoredCard` via `cardState`, v12.99 `models/cards.js` L3860-3889, fired from `Cards.after.update`, `server/models/cards.js` L1087-1090) | **No** — `Cards.direct` bypasses the after-update hook | Yes |
| Webhook (`act-archivedCard`/`act-restoredCard`, `skills/wekan-api/references/webhook-data.md` L105-106) | **No** — no activity means no webhook | Yes |
| `archivedAt` stamp | **No** (branch `$set`s only `archived`) | Yes |
| Sole-parent subtask cascade (#3626) | **No** | Yes |
| Audit trail | Change-history only: handler tail calls `recordUpdate` into the changeHistory store (L2199-2207) — visible in admin change history, NOT the card activity feed | Activity feed |
| Board position / list | Unchanged — the card stays in its list; no `moveCard` activity, no rules fire | Same |
| Member notifications | None on either path | None |

So the same-update-route question answers itself: using the existing
list-scoped PUT costs nothing extra — there is no "dedicated endpoint with
fewer side effects" to prefer, and the REST path's *lack* of activity/webhook/
cascade/archivedAt is inherent to the route, not to which MCP verb carries
it.

**Implications for the plan's route decision** (extend `update_card` vs a
bounded verb):

1. Whichever shape wins, the body key must be **`archive`**, never `archived`
   — a mis-keyed `archived` 404s (§1b). An `update_card(archived=…)`
   parameter whose mapping is invisible in its own name is a trap; the tool
   arg would have to be documented as "maps to the upstream `archive` key".
2. The upstream branch's tri-state feel (key absent = no-op, `true` =
   archive, anything else = unarchive) fits a bounded verb cleanly: a
   `archive_card`/`set_card_archived` tool taking a boolean (or `restore`
   flag) sending `{archive: <bool>}` to the existing PUT is one body line on
   the route `update_card` already uses, needs no new route, and is reversible
   by the same call with `false`.
3. The tool must resolve `from_list_id` itself (from `get_card`, which
   returns archived cards' `listId`) — the caller cannot be trusted to
   supply the archived card's list, exactly the case #5546 designed for.
4. The docstring/README must state the §4 ledger honestly: REST archive
   writes no card activity, no webhook, no `archivedAt`, no subtask cascade —
   the board's activity feed and any `archivedCard`-triggered rules will not
   see a REST archive. `list_card_activities` on the card will not show it.
5. Both shapes move the same doc surfaces (count law, EXPLORE §7) — the
   doc-parity reds redden either way; a bounded verb moves the registry count
   (41 → 42), an `update_card` extension does not.

## Contradictions / honest gaps

- Card description's "PUT /api/boards/:boardId/cards/:cardId with
  archived:true" — **refuted** (§1): no bare route, and the key is `archive`.
- EXPLORE.md's "bare route proven to accept a targeted single-field body"
  (create_card's parent_id leg) — **not supported** by any upstream
  generation checked; the leg must be 404ing softly (§1c). Left unfixed
  (out of scope), flagged for coord.
- The upstream comment justifying the archive selector ("a caller … cannot
  reliably supply the archived card's listId") slightly overstates: the
  handler's before-edit lookup *does* require the URL listId to match, so the
  listId is needed after all — it just comes from the single-card GET (§2).
  Behavior confirmed from code, not live-probed (no bearer in a pipeline
  session — same evidence posture as the cf-140 rows).
- Webhook `act-` prefix mapping taken from webhook-data.md's catalog; the
  server-side activity types are `archivedCard`/`restoredCard` (no prefix) —
  consistent, both cited.

## RESULT

```
RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-feat-ad-mcp-archive-capability/RESEARCH.md]
commands_run: [curl raw.githubusercontent wekan v12.99/v9.99/main source fetch + grep => pass (files under /tmp/opencode/wekan-upstream, kept for re-check)]
deviations: none
friction: none
open_questions: (1) EXPLORE §5's create_card parent_id leg PUTs a route that does not exist upstream (server.py L1075-1078) — coord to decide whether AD-284 notes it or a separate card fixes it; (2) plan decision now fully informed: bounded verb sending {archive: bool} on the list-scoped PUT is the route with the fewest surprises — coord/plan to lock extend-vs-bounded (both defensible; RESEARCH §4 implications list the trade).
next_suggested: agent-plan reads RESEARCH.md + EXPLORE.md, picks the verb shape (bounded archive/restore verb recommended per §4), and writes the plan with the archive-key + no-activity ledger in the docstring contract.
```