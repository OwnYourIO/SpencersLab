# RESEARCH.md — AD-193 `delete_checklist`: upstream DELETE scoping + cascade (OQ-2)

Run 2026-12-17 by `agent-research` (board-coord research round, single ask OQ-2 of
EXPLORE.md §9). Method: five evidence lanes read serially — deployed-revision pin,
route-handler source, error-transport source, hook/cascade source, live read-only
probe — in the cf-178 R1 precedent (a one-session source audit, not a multi-perspective
fan-out; this ask has one expert question: what does the server actually do).

Upstream anchors pinned this run: deployed revision = WeKan **v12.99**
(tag commit `1f12b20291dc`, 2026-11-06) [U1][C1][L1][L2]; upstream HEAD comparison =
`main` @ the v13.68 era (latest tag `v13.68`, commit `cd61d225a5`) [U2][U9].
**V** = verified by reading the cited file at the cited revision this run;
**I** = inferred from cited verified facts.

## TL;DR (≤5 lines)

1. The route **does validate card membership before deleting**: the checklist is looked
   up with the compound selector `{_id: checklistId, cardId: cardId}` and a miss answers
   **HTTP 404** `{"error":"Checklist not found or does not belong to the specified card"}`
   — the card-scoped URL is NOT cosmetic [V].
2. Wrong-card and nonexistent ids are **indistinguishable**: same 404, same body [V].
   Success is **HTTP 200** `{"_id":"<checklistId>"}`. **No 200-with-embedded-error arm
   exists on this route** — its transport always sets a real HTTP status [V].
3. The cascade is the `Checklists.after.remove` hook (`ChecklistItems.direct.removeAsync
   ({checklistId: doc._id})`), **unconditional** bar a trivial `!doc` guard; tick state
   dies because it lives on the item docs [V].
4. All of the above holds at the deployed v12.99 AND at today's `main` (handler logic
   byte-stable; main only adds a list-permission guard) [V].
5. Implication: the MCP tool can **TRUST the route** — the destructive-trio route-404
   posture is code-backed for this exact route; no pre-read membership belt is required
   (recommendation §I1; keep the cheap `_embedded_error` transport belt per convention).

## Key findings

### F1 — The deployed revision is identified exactly: WeKan v12.99 [V]

- `services/home/prod/Chart.yaml` L39-46 pins the `wekan` chart **12.99.0** on BOTH
  instances (main + alias `boards`) [L1].
- The chart repo index states chart 12.99.0 → `appVersion: '12.99'`, image
  `ghcr.io/wekan/wekan:v12.99` [C1].
- `services/home/prod/values.yaml`'s `wekan:`/`boards:` sections carry **no image
  override** (the sha-pinned image at L395-397 belongs to `generic-device-plugin`,
  not wekan) [L2].
- Upstream tag `v12.99` = commit `1f12b20291dc` (2026-11-06) [U1].
  → Reading `server/models/checklists.js` at tag `v12.99` IS reading the live server's
  code. (Deployed-build lag applies to the MCP image — `:v162` — not to the WeKan
  server itself.)

### F2 — The DELETE handler validates card scoping before it deletes [V]

`server/models/checklists.js` @ v12.99, DELETE route registered at L374-414 [U1]. Order
of operations, every arm quoted from source:

1. L380 `await Authentication.checkBoardWriteAccess(req.userId, paramBoardId)` — board
   write capability required (throws on refusal; see F3 guard arms).
2. L382-392 card lookup `ReactiveCache.getCard({_id: paramCardId, boardId: paramBoardId})`;
   miss → `sendJsonResult(res, {code: 404, data: {error: 'Card not found or does not
   belong to the specified board'}})`.
3. L394-397 **the membership check**: `ReactiveCache.getChecklist({_id: paramChecklistId,
   cardId: paramCardId})` — a compound-conjunction selector passed straight to
   `Checklists.findOneAsync` (server ReactiveCache is a passthrough:
   `imports/reactiveCache.js` L116-119 [U5]).
4. L398-404 miss (wrong card OR nonexistent — one branch) →
   `sendJsonResult(res, {code: 404, data: {error: 'Checklist not found or does not
   belong to the specified card'}})`.
5. L406 only now: `await Checklists.removeAsync({_id: paramChecklistId})`.
6. L407-412 success → `sendJsonResult(res, {code: 200, data: {_id: paramChecklistId}})`.

So the final removal is indeed `_id`-only, **but it is unreachable unless the compound
`(_id, cardId)` lookup just succeeded** — the answer to the ask's either/or is:
*validates*, the URL scope is enforced server-side. (The theoretical check→act window —
`moveChecklist` moving the checklist between L394 and L406 — is closed no better by a
client-side pre-read; it is a same-request race either way, negligible, and NOT an
argument for a belt. [I from V steps])

Cross-card case detail [V]: a checklist that exists on ANOTHER card of the SAME board
fails the selector exactly like a nonexistent one — the server gives no signal of which.

### F3 — Wire shape per case; the route has no 200-with-embedded-error arm [V]

The transport is `sendJsonResult` → `writeJsonResult` (`server/apiMiddleware.js`
@v12.99): L176 `res.statusCode = options.code || 200`, JSON body = `options.data`
(L179-187) [U3]. Every `code:` the handler passes therefore sets the REAL HTTP status.

| case | HTTP status | body | source |
|---|---|---|---|
| (a) checklist id exists, different card (same or other board) | **404** | `{"error":"Checklist not found or does not belong to the specified card"}` | [U1] L394-404 |
| (b) checklist id nonexistent | **404** | identical to (a) — indistinguishable | same branch |
| (c) success | **200** | `{"_id":"<checklistId>"}` | [U1] L406-412 |
| card id unknown / card on another board | **404** | `{"error":"Card not found or does not belong to the specified board"}` | [U1] L382-392 |
| no/invalid token (throws `Meteor.Error('Unauthorized')`, `statusCode=401`) | **401** | Express 5 error page, `text/html` "Unauthorized" | [U4] L45-51; live probe [P1]; Express 5 via webapp@2.3.1-rc360.1 / METEOR@3.6-rc.1 [U7][U8] |
| board id unknown (throws `Meteor.Error('NotFound')`, `statusCode=404`) | **404** | `text/html` "Board not found" | [U4] L134-140 |
| logged in, no board-write capability (throws `Meteor.Error('Forbidden')`, `statusCode=403`) | **403** | `text/html` error page | [U4] (checkBoardWriteAccess, L84+); Express-5 rendering [V via the empirical 401 arm, I for 403] |

Two notes on the thrown-guard arms [V/U3]: the checklist DELETE route is NOT wrapped in
`safeRoute` (grep: `safeRoute` appears nowhere in `server/models/checklists.js`;
`WebApp.handlers.delete(` at L374 takes the bare handler) — a thrown `Meteor.Error`
reaches Express 5's final error handler, which honors `error.statusCode` and answers
`text/html` (empirically confirmed for 401 by [P1]). That is still a real 4xx:
`WekanClient.request()` raises `WekanError` on every `>= 400` answer
(`containers/wekan-mcp/wekan_mcp/wekan.py` L208-213) [L3], so the MCP tool surfaces all
guard arms as errors automatically.

**No arm of this route returns HTTP 200 carrying an error body.** The repo's
"200 ≠ success" doctrine (rest-overview L32; `_embedded_error` docstring) is a
v9.88-era low-bound guard and the docstring itself already records
"the live v12.65 server answers real 4xx" (`server.py` L1555-1572) [L3]. This round
extends that recorded fact to v12.99 and `main`, at line level, for THIS route.

### F4 — Cascade: `Checklists.after.remove`, unconditional, swallows only DB errors [V]

`server/models/checklists.js` @ v12.99 L163-177 [U1] — the #6816 fix:

```js
Checklists.after.remove(async (userId, doc) => {
  if (!doc || !doc._id) return;
  try {
    await ChecklistItems.direct.removeAsync({ checklistId: doc._id });
  } catch (e) {
    console.error('[Checklists.after.remove] could not remove the items of checklist', doc._id, e);
  }
});
```

- **Unconditional** for membership — no board/card/title/flag condition; the only guard
  is the trivial doc-shape one. Every collection-level removal of a Checklist fires it.
- It fires on THIS route because the handler calls the collection-level
  `Checklists.removeAsync` (L406) — `removeAsync` is Meteor's async `remove`
  ("Async version of remove that returns a Promise", Meteor API reference [U10]), which
  runs the collection hooks; only `direct.*` ops bypass them (which is what the hook
  itself uses for ITEMS, deliberately, so no per-item activity — the comment says the
  checklist's own activity covers it). The upstream comment states the fix covers the
  card UI, the REST API and rules: "deleting a checklist - in the card, through the
  REST API or by a rule - left every item..." (describing the pre-fix leak of 2335
  orphaned items) [U1 L163-169]. **V — code + upstream's own statement.**
- **Ticks die with it**: `isFinished` is a per-item field on the ChecklistItems docs
  (`models/checklistItems.js` shape; confirmed by the lab's own item PUT shape,
  cf-178 §R1 Q3); there is no separate card-level tick store to clean [V+I].
- Best-effort nuance (honest, for the docstring): if the DB-level item removal throws,
  the hook logs `console.error` and the DELETE still answers 200 — the only way the
  cascade can fail is a server-side DB error, invisible to the caller. Plan needs no
  client answer for this (a retry re-404s the gone checklist anyway). [V]
- The sibling `Checklists.before.remove` (L134-161) records the `removeChecklist`
  activity (audit trail + rules trigger); its `deferSyncChecklistRecording` guard
  defers ACTIVITY recording for durable rule plans only — it does not gate the cascade. [V]
- cf-178 §R1 Q3 re-confirmed: its claim (hook exists, cascades, ticks die) is TRUE at
  the deployed tag; its citation anchors (`L173-180`) were the then-`main` line numbers
  and drift to **L170-177 at v12.99** (its route-string cites likewise drift by ~4
  lines). Same facts, older anchors — no substantive contradiction.

### F5 — Stability: v12.99 vs today's `main`, and the item-level precedent [V]

Diff of `server/models/checklists.js` v12.99 vs `main` (fetched today, v13.68 era) [U1][U2]:

- DELETE handler logic **identical** — same auth call, same card lookup, same compound
  `{_id, cardId}` checklist lookup, same 404/200 bodies, same `removeAsync({_id})`.
  The ONLY addition on `main` inside the delete route is
  `await assertListNotRefused(...)` (the ListLockBleed GHSA-4734-8vrg-8j3w / #4527
  guard, placed after the card lookup): on a future 13.x upgrade, a checklist sitting in
  a list that REFUSES the caller's write starts answering a thrown refusal (non-200)
  before the membership check. The AI-Dev board carries no such list refusals for the
  bot today; the MCP client raises on it like any other 4xx. **Upgrade-watch note,
  no action.**
- The `after.remove` cascade block is **byte-identical** across the two revisions (the
  only diff in the hook region is an unrelated planka-remote line added inside
  `before.remove`).
- The **item-level twin route** that today's `delete_checklist_item` docstring trusts
  ("WeKan rejects the delete (404) when the item does not belong to that
  card/checklist") is code-backed the same way: `server/models/checklistItems.js`
  @v12.99 L257-289 explicitly tests
  `!checklistItem || checklistItem.cardId !== paramCardId || checklistItem.checklistId !== paramChecklistId`
  → `sendJsonResult(res, {code: 404})` (bare 404, no body), and likewise removes by
  `_id` only after that gate [U6]. The destructive-trio route-trust precedent rests on
  verified upstream behavior for both levels — checklist-level scoping is real, and
  since v9.x-era transport (F3 note) it arrives as a real 4xx on any current server.

## Contradictions and how they were weighed

- **Repo doctrine "200 does not mean success" vs this route's real-4xx transport.** Not
  a conflict once scoped: the doctrine is a floor-wide guard (rest-overview L32,
  `_embedded_error` "v9.88 low bound", RESEARCH §5 of cf-96 era as cited in the
  docstring); this route at v12.99/main provably has no 200-with-error arm (F3). Weighed:
  source at the deployed tag over prose doctrine; the repo's own docstring already
  anticipated this ("The live v12.65 server answers real 4xx"). Keep the belt, plan on
  real 4xx.
- **cf-178 §R1 Q3 line anchors vs this run's anchors** — drift, not disagreement (§F4).
- **`getChecklist` could have been an id-only sugar (making the selector cosmetic)?**
  Checked the implementation: server-side ReactiveCache passes the selector through to
  `Checklists.findOneAsync` verbatim (`imports/reactiveCache.js` L116-119 [U5]) — the
  `{_id, cardId}` conjunction is applied as written. Resolved V.

## Implications for the plan

1. **Recommendation: TRUST THE ROUTE (EXPLORE OQ-2 option A).** At the deployed
   revision (v12.99, line-cited) and at upstream HEAD, the server itself refuses the
   cross-card delete with a real 404 and a descriptive single-key error body;
   `WekanClient` raises on it centrally. A pre-read membership belt duplicates the
   server's own check, costs a second round-trip per delete, and — per the race note in
   F2 — is not MORE correct. Follow the destructive-trio posture (`delete_checklist_item`,
   `remove_rule`, `remove_card_dependency`) and pin the docstring claim honestly, e.g.:
   *"WeKan answers 404 (`Checklist not found or does not belong to the specified card`)
   when the checklist is not on that card — verified against WeKan v12.99 (upstream
   commit `1f12b20291dc`, `server/models/checklists.js` L394-404), re-verified against
   `main` at the v13.68 era."* That also satisfies card B's
   "RESULT must name the WeKan revision verified against" in its source-of-truth sense.
2. **Still call `_embedded_error(resp, "delete_checklist")`** on the DELETE answer
   before returning (EXPLORE §1 newer-convention belt). It is transport-level, not
   membership-level: it costs nothing and catches any future/older-build delivery of
   the single-key `{"error": ...}` body at 200 (exactly the shape this route's failure
   arms carry). This is card requirement #3 at code level and does NOT contradict
   option A.
3. **Return shape**: upstream success body is `{"_id": "<checklistId>"}` — map it to
   the house style `{"deleted": True, "checklist_id": checklist_id}` (sibling verbs'
   precedent), don't pass the raw echo through.
4. **The 404 needs no body-parsing in the tool**: `_sanitize_error` already folds the
   response body into `WekanError`; the refusal message the operator sees will read
   "Checklist not found or does not belong to the specified card" — a clean refusal
   with zero extra code. The docstring can promise it.
5. **Ghost-clear recipe (card B L102-116) stands as written**: its step-2 "confirm 0
   items" read is the recipe's own blast-radius check, not a scoping necessity; ids
   read fresh from `get_card_details`, four route-trusted calls, re-read to report.
6. **If plan/coord still wants belt-and-braces** (owner-risk appetite), the membership
   pre-read IS implementable via `list_checklists` (`GET …/cards/:cardId/checklists`,
   v12.99 L179-211 [U1]) — but the evidence above says it is ceremony; this round
   recommends against it and against spending a test arm on simulating it.
7. **Upgrade-watch** (one doc line at most, no code): the 13.x `assertListNotRefused`
   arm adds a new refusal path for list-refused writers; the readonly/agent posture is
   unaffected (it answers 4xx, the client raises).

## Open questions

- None blocking. The OQ-2 decision is now an evidence-backed recommendation (plan
  item 1); if coord rules the pre-read belt anyway, it is implementable (item 6) and
  costs one extra GET per delete + one extra test arm.
- (Out of this round's scope, unchanged from EXPLORE): OQ-1/3/4/5 arithmetic, preload
  arm, preload-folds a0 attribution, ghost-clear timing — no research input needed.

## Sources (all fetched/read 2026-12-17 this run)

- [U1] https://raw.githubusercontent.com/wekan/wekan/v12.99/server/models/checklists.js
  (414 lines; tag commit `1f12b20291dc` per GitHub API commits/v12.99; DELETE route
  L374-414, cascade hook L163-177, before.remove L134-161, GET routes L179-249)
- [U2] https://raw.githubusercontent.com/wekan/wekan/main/server/models/checklists.js
  (420 lines; diffed against [U1] locally; DELETE handler at main L378-420)
- [U3] https://raw.githubusercontent.com/wekan/wekan/v12.99/server/apiMiddleware.js
  (221 lines; `sendJsonResult` L153-159, `writeJsonResult` L161-190 with
  `res.statusCode = options.code || 200` at L176, `safeRoute` L201-219; auth token
  middleware L104-116)
- [U4] https://raw.githubusercontent.com/wekan/wekan/v12.99/server/authentication.js
  (`checkLoggedIn` L45-51 → 401; `checkBoardExists` L134-140 → 404 'Board not found';
  `checkBoardWriteAccess` L84+ → 403 class; site-admin note L23-24)
- [U5] https://raw.githubusercontent.com/wekan/wekan/v12.99/imports/reactiveCache.js
  (`ReactiveCacheServer.getChecklist` L116-119 → `Checklists.findOneAsync(selector)`)
- [U6] https://raw.githubusercontent.com/wekan/wekan/v12.99/server/models/checklistItems.js
  (item DELETE route L257-289)
- [U7] https://raw.githubusercontent.com/wekan/wekan/v12.99/.meteor/release
  (`METEOR@3.6-rc.1`) + .meteor/versions (`webapp@2.3.1-rc360.1`)
- [U8] https://raw.githubusercontent.com/meteor/meteor/release-3.6/packages/webapp/package.js
  (`express: "5.1.0"`)
- [U9] https://api.github.com/repos/wekan/wekan/tags (latest v13.68 = `cd61d225a5`)
- [U10] https://docs.meteor.com/api/collections.html — `Collection.removeAsync`:
  "Async version of remove that returns a Promise" (page fetched this run)
- [P1] LIVE READ-ONLY PROBE (changes nothing on the board):
  `curl GET https://wekan.spencerslab.com/api/boards/does-not-exist/cards/does-not-exist-either/checklists`
  → `HTTP 401`, `content-type: text/html`, body `<pre>Unauthorized</pre>`
  (2026-12-17; no token sent, no state touched). No mutating probe was run or is
  needed — source at the deployed tag is the authority.
- [C1] https://wekan.github.io/charts/index.yaml — entry `version: 12.99.0`:
  `appVersion: '12.99'`, image `ghcr.io/wekan/wekan:v12.99`
- [L1] repo `services/home/prod/Chart.yaml` L39-46 (chart pin 12.99.0, both instances)
- [L2] repo `services/home/prod/values.yaml` — `wekan:` L283+ / `boards:` L343+
  (no image override; L395-397 sha-tag image is generic-device-plugin)
- [L3] repo `containers/wekan-mcp/wekan_mcp/server.py` L1555-1572 (`_embedded_error` +
  its v9.88/v12.65 docstring) and `wekan.py` L208-221 (central raise on ≥400 and on
  200 bodies carrying BOTH `error` and `reason`)
- [L4] repo ticket-folder priors read, not re-derived: this ticket's EXPLORE.md
  (§1, §2, §9 OQ-2), cf-178 `FOLLOW-UP-CARD-B-delete-checklist.md` (L39-57, L102-116,
  L172-175), cf-178 `RESEARCH.md` §R1 Q3 (L46-55)

RESULT
status: DONE
chunk: research
files_changed: [.agents/plans/2026/2026-12-ad-193-feat-wekan-mcp-delete-checklist-tool/RESEARCH.md]
commands_run: [raw fetch+line-read of wekan@v12.99 server/models/checklists.js, server/apiMiddleware.js, server/authentication.js, imports/reactiveCache.js, server/models/checklistItems.js, .meteor/release, .meteor/versions, package.json => pass; raw fetch of wekan@main checklists.js + local diff vs v12.99 => pass; GitHub tags/commits API (v13.68 latest, v12.99 commit 1f12b20291dc) => pass; meteor webapp release-3.6 express pin => pass; wekan charts index 12.99.0 appVersion/image => pass; live READ-ONLY unauthenticated GET probe of wekan.spencerslab.com API (401, zero mutation) => pass; local reads (Chart.yaml, values.yaml, server.py _embedded_error, wekan.py request) => pass; zero writes outside RESEARCH.md, zero board writes]
deviations: none — the storm fan-out was collapsed into serial evidence lanes per the cf-178 R1 precedent (a single-fact source audit has no genuine multi-perspective cast); one permitted live probe run, read-only GET only, no token.
friction: docs.meteor.com renders hook-semantics prose in JS (mechanical grep missed the direct-ops sentence) — resolution: relied on the API reference's removeAsync="Async version of remove" plus the upstream code itself (route calls collection-level removeAsync; #6816 comment names the REST path as cascading) as the authority, marked [V] accordingly.
open_questions: none blocking — OQ-2 is answered with a route-trust recommendation (RESEARCH §I1-2); the pre-read belt stays an available owner-risk alternative (§I6). OQ-1/3/4/5 remain coord/plan calls with no research input needed.
next_suggested: plan reads RESEARCH.md §Implications — chunk the verb on route-trust + `_embedded_error` + house return shape with the v12.99-pinned docstring claim, plus the §4 doc sweep and §5 test round per EXPLORE (44 = 20 reads + 24 writes).
