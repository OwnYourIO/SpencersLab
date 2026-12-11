# RESEARCH.md — cf-169: per-comment metadata (timestamp, author) for one card

Researched 2026-12-10 by agent-research (storm-light, per the launch's scoping),
at branch tip `5b968ceb7`. Answers EXPLORE.md §3's open leg and §11 item 3
("Needs research: yes IF the plan insists on real timestamps").

Version ground: the lab's WeKan is **chart-pinned wekan 12.99.0 = upstream
v12.99** (repo `services/home/prod/Chart.yaml` [14], re-stamped in the wekan-api
skill [15]); every upstream claim below is read from the **v12.99 tag**, not from
`main` — that distinction is the whole answer.

## TL;DR

1. The `created_at: null` is a **hand-written projection omission** in the list
   route, not a schema gap: upstream v12.99 `server/models/cardComments.js`
   returns exactly `{_id, comment, authorId}` while the stored document carries
   `createdAt` [1][3]. Upstream filed it as **#6961** and **fixed it 2026-12-01**
   (commit `4d7e6e06c`); the fix first ships in **v13.38 / chart 13.39.0** — the
   lab's 12.99 pin predates it, so the null is the *expected* behavior of the
   pinned server [10][11][12][13].
2. The route that answers the ask today is the **card-scoped board export**:
   `GET /api/boards/{boardId}/export?fields=comments&cardId={cardId}&attachments=false`.
   Its `comments[]` section is the **raw `card_comments` documents** — `_id`,
   `createdAt`, `modifiedAt`, `parentId`, `userId`, `text` — so the ids join 1:1
   onto `list_comments` items [6][7]. One GET, no fan-out.
3. Second, switch-proof route: the **single-comment GET**
   `GET /api/boards/{boardId}/cards/{cardId}/comments/{commentId}` already returns
   the **whole document** (`createdAt` included) at v12.99 — upstream's issue text
   says so and the source confirms it [2][11]. Cost: 1 + N calls (the tool already
   fans out per checklist, so there is house precedent).
4. Activities are the **wrong** join as the tool surface stands: the row type is
   `addComment` (there is **no `commentedCard`** activity type in v12.99), its
   join key is `commentId`, and `list_card_activities`'s seven-key slim **drops
   `commentId`** [8][9][17][21].
5. Verdict: **(a)** — join real timestamps from the scoped export in the composed
   `get_card_details` comments block, with (b)'s honest nulls as the degrade arm
   and the per-comment GET as the fallback for a small count. Author **names** are
   reachable too: `GET /api/users*` is site-admin-gated, but the export's
   ungated `users[]` section carries `username` + `profile.fullname` for the
   people its cards/comments reference (unless an admin turned export
   anonymization on) [6][16].

## Angles consulted

Route-author (what the handler actually serializes) · schema/store (what the
document holds) · exporter (what the export streams and under which `fields=`) ·
activity-log (join keys and kill switches) · deployment (which release the lab
runs, and when the fix arrives). Each is grounded in the pinned tag plus a live
read where an agent session can reach one.

## Key findings

### F1 — Q3 upstream truth: serialization omission, fixed upstream after the lab's pin

- v12.99 `server/models/cardComments.js`, `GET /api/boards/:boardId/cards/:cardId/comments`:
  the response is built by an explicit map —
  `{ _id: doc._id, comment: doc.text, authorId: doc.userId }` (L122–125). No
  `createdAt` is ever read, so the MCP `_slim_comment`'s `c.get("createdAt")`
  gets an absent key and answers `null` [1][17]. The list call passes
  `ReactiveCache.getCardComments({cardId})` with **no `sort` and no date
  projection** [24] — the field is dropped at serialization, not at the query.
- The stored document *does* carry the stamp: `CardComments.attachSchema`
  declares `createdAt` (`type: Date`, `autoValue` → `new Date()` on insert),
  plus `modifiedAt`, `userId`, `text`, `parentId` [3]. So: **not a schema gap**.
- Upstream issue **#6961** "REST: the comments list could return `createdAt`,
  `modifiedAt` and `parentId`, and POST could accept `parentId`" (opened
  2026-11-30, closed 2026-12-01) reports this lab symptom verbatim ("List:
  `models/cardComments` handler maps `_id, comment, authorId`", tested v13.37)
  and states the workaround shape: "The single-comment GET already returns
  `createdAt`, `modifiedAt` and `parentId` to the same caller" [11].
- Fixed by commit **`4d7e6e06c`** (2026-12-01, Lauri Ojansivu), *"Expose REST
  comment timestamps and accept threaded replies — Fixes #6961"*, which adds
  `createdAt: doc.createdAt ?? null`, `modifiedAt: doc.modifiedAt ?? null`,
  `parentId: doc.parentId ?? ''` to that same projection [10]. Same class of fix
  landed earlier for the by-list cards route (**#6928**, 2026-11-19), i.e. this
  thin-projection style is a known upstream API pattern [11].
- **Release math**: `createdAt: doc.createdAt` is absent at tags v13.36/v13.37
  and present from **v13.38** (per-file check of the tag contents) [12]. The lab
  pins chart **12.99.0** (upstream v12.99, tagged 2026-11-06) [14]; the chart
  index publishes **13.39.0** (13.38.0 was never published) up through 13.51.0
  [13]. So a plain Renovate chart bump to **≥ 13.39.0** makes
  `list_comments.created_at` non-null **with no wekan-mcp code change at all** —
  `_slim_comment` already reads `createdAt` [17].
- Corroboration, live: 2026-12-10 `dev-boards.list_comments` on this ticket's own
  card returned 3 items, all `created_at: null`, ids
  `HLtvejbwk59XKMWgB` / `RqLXEJWmukiDa2DYq` / `otb39s3t46JQ3wpBw` [18].

### F2 — Q1: the card-scoped export's `comments` section carries real `createdAt` and joinable ids

`GET /api/boards/{boardId}/export` (v12.99 `models/export.js`, L80+) answers
through `Exporter.buildStream()` (`models/exporter.js`), which writes each
section by streaming the **raw Mongo collection** — no projection map of the
list-route kind [5][6]:

```js
await streamArray('comments', cardCommentsRaw,
  this.hasField('comments') ? { cardId: { $in: cardIds } } : { _id: '__none__' },
  noBoardId, /* noBoardId = { projection: { boardId: 0 } } */, …)
```

So with `comments` selected, each row is the stored document minus `boardId`:
`_id`, `cardId`, `text`, `userId`, **`createdAt`**, `modifiedAt`, `parentId`
(+ the two server-only `webhookResponse*` fields, which the raw path does not
filter the way `publicCommentOptions` does for ordinary reads) [3][6][24].
`_id` is the same string `list_comments` returns as `id`, so the join is exact,
not a text match [17][18].

`fields=` values (v12.99 `models/lib/exportFields.js`) [7]:

| value | effect on this read |
|---|---|
| `comments` | the section this ask needs. **This is the answer to "under which `fields=`".** |
| `activities` | activity sections (F3) |
| *(omitted, or none of the names valid)* | `parseExportFields` returns `null` = **everything** — a typo like `fields=comment` silently widens the export to all sections. Use the exact key. |
| `board-header,labels,custom-fields,dependencies,sort,checklists` | today's `preload_board` selection — `comments` unselected ⇒ **present but empty array** [17] |

`cardId` is one of the four `EXPORT_SCOPE_KEYS` (`swimlaneId`, `listId`,
`cardId`, `checklistId`) validated by `isId` `[A-Za-z0-9_-]{1,64}`; a scoped
export "is the same document with fewer rows in it", and the streaming path
builds `cardIds` from the scoped card selector **before** streaming comments, so
`fields=comments&cardId=<card>` returns exactly that card's comment rows [5][6][7].
This is the same route `preload_board` already rides successfully in this
session (F6), so nothing new is being asked of the transport.

Gates: `refuseDisabledExport` first (403 `text/plain`, "Export is disabled by the
administrator.") when the site-wide `disableAllExport` setting is on; then
`exporter.canExport(user)` = `canExportBoardData` = board visibility, with
assigned-only members refused [5][22][23]. All settings default off when unset
[23]. **Live: exports are enabled for the service user on this board** (F6).

### F3 — Q2: activities carry the timestamps too, but the tool surface drops the join key

- The type is **`addComment`**, not `commentedCard`: no `commentedCard`
  activityType exists anywhere in v12.99 (grep) [9]. Comment edits write
  `editComment`, removals `deleteComment` — both also carry `commentId` (and
  `commentText`, per #3606) [9].
- `Activities` has **no schema** ("they are always set from … the server"), and
  `before.insert` stamps `doc.createdAt = new Date()` — so an `addComment` row's
  `createdAt` is the comment's creation instant to within the hook's write
  latency (ms), which is *earlier* than the comment's own `createdAt` only by
  that gap [8].
- Join quality is genuinely good: the insert names `commentId: doc._id`, so
  `activity.commentId → comment._id` is exact, and `userId` + `createdAt` come
  with it [9]. Caveats: a deleted comment's `addComment` row is **removed** with
  it, and `CardComments.before.remove` deletes the matching activity, so an
  activity-less comment is normal, not an error [1][9]. And if an admin sets the
  `disableActivities` feature flag, `before.insert` returns false and **no
  activity rows exist at all** — a second kill switch the export-`comments`
  source does not depend on [8].
- **The blocker is the tool, not the data**: `list_card_activities` slim-projects
  to exactly `{id, activityType, userId, cardId, value, oldValue, createdAt}` —
  **`commentId` is not in that set**, and `addComment` rows carry no `value`/
  `oldValue` at all [9][17][21]. So the existing C11 tool cannot stamp comments;
  an activities-based join would have to read the raw export inside
  `get_card_details` — which is exactly what the export-`comments` read does
  better and smaller. This also keeps the plan inside `card-details.sh` t1's
  "compose from the client/routes, not by calling sibling tools" law, and off the
  undeployed-tool path (F5).

### F4 — Q4c: author names — site-admin on `/api/users*`, but the export is the non-admin path

- `GET /api/users` and `GET /api/users/:userId` both call
  `Authentication.checkUserId(req.userId)`, which requires the **caller's own**
  user document to have `isAdmin: true` (401 anonymous, 403 non-admin). The
  service user is not site admin, so the `list_board_members`
  `username: null` + note posture is correct for those routes [16][15].
- The board export's `users[]` section is a different gate: it streams, for every
  userId its sections referenced — board members, card `userId`s/`members`,
  **comment authors** (`userIds.add(d.userId)` in the comments `onDoc`) — the
  projection `{_id, username, 'profile.fullname', 'profile.initials',
  'profile.avatarUrl'}`, and the card/comment authors are added unconditionally
  [6]. Gated by board visibility + export enabled, **not** by site admin.
- Two caveats the payload design must respect: (i) unless the admin flag
  `disableExportAvatars` is on, each entry inlines `profile.avatarFile` as
  **base64** — the reason `list_card_activities` already strips `users[]`, and
  any composed read must strip or narrow it too [6][17]; (ii) if
  `anonymizeExportUsers` is on, `anonymizeUserDoc` replaces names with
  `user1`/`käyttäjä1` placeholders, and the tool **cannot tell** that state from
  the answer (the settings document is site-admin-gated) — the flag's live value
  on the lab instance has never been read (the O6 probe leg) [6][23].

### F5 — Q4 risk: the deployed 39-tool build is not a blocker for this design

- Live catalog census 2026-12-10: neither `dev-boards` nor
  `readonly-global-wekan` exposes `list_card_activities` or `whoami` — both run
  image `:v162`, 39 tools; repo source registers 41 [20][17]. EXPLORE §8 says the
  same for dev-boards.
- Consequence: any plan that satisfies the ask **by calling
  `list_card_activities`** is dead twice over — the tool is absent fleet-wide
  today, and its slim has no `commentId` (F3). A composed `get_card_details` that
  makes its **own** `_wekan.get` of the scoped export depends on nothing that
  `:v162` lacks: the route is WeKan's, the WeKan side is 12.99 where both routes
  exist [1][2][5], and the credentials/client are the ones `preload_board`
  already uses successfully [17].
- Residual deploy risk is the ordinary lag law, not a route gap: the new field is
  invisible until merge → build → `:v162`→calendar tag → ArgoCD sync; consumers
  keep the `tools/list`-probe degrade law (EXPLORE §7).
- Failure-shape notes for the degrade decision. (i) An export blocked by the
  site-wide switch answers **403 with a `text/plain` body**, not JSON. (ii)
  `buildStream` first calls
  `adminOnlyCustomFields.assertFieldExport(boardId, userId)`, which **throws**
  `not-authorized — "This export requires board administrator access"` whenever
  the board carries an admin-only custom-field definition and the caller is not
  a board admin [6][26]. Either way the leg must be caught and degraded, or the
  whole `get_card_details` call fails on a card whose comments cannot be stamped.
  Both arms are provably clear **today** on this board for this service user: the
  F6 `preload_board` call rides the same route with the same gate and succeeded
  [19] — but the AI-Dev board gaining an admin-only field later would flip arm
  (ii), so the degrade arm is not hypothetical paperwork.

### F6 — live probes this session (read-only, no writes)

- `dev-boards.list_comments(TNQJ2BrXenZovngTS, yzaKBabEzknsBhfaE)` → 3 items, all
  `created_at: null`, and **the array is not oldest-first**: the item whose own
  text stamps it `2026-12-09T07:04:20-07:00` is the **last** element [18]. That is
  consistent with MongoDB answering an unsorted `{cardId}` find through the
  `{cardId: 1, createdAt: -1}` index the route file itself builds at startup —
  i.e. **newest-first** [4][24]. Either way: upstream specifies **no sort** on
  that route, so array order is not a documented contract, and house rule 9's
  "treat listing order as time order" is only safe if read as "an index-order
  accident", never as oldest-first.
- `dev-boards.preload_board(TNQJ2BrXenZovngTS, swimlane_titles=["__no_such_swimlane__"],
  with_checklists=false)` → answered normally (`swimlanes: []`, 25 dependency
  lines, 21 label names, `field_names` = `slug` + `Priority`): one real,
  successful GET of `/api/boards/{id}/export?...&attachments=false` by the service
  user on this board — the export path is live and not admin-disabled today
  [19]. It does **not** prove the `comments` section's content (that selection
  excludes comments); F2 is the source proof for that, and P1 below is the live
  confirmation leg.

## Contradictions, and how to weigh them

| Claim A | Claim B | Weight |
|---|---|---|
| House rule 9 / call-shapes: "`list_comments` items carry `created_at: null` … treat listing order as time order" [21] | Upstream source: the route passes no `sort`; the read can come back newest-first [1][4][18] | **Source wins.** Keep the null fact; downgrade the order claim to "unspecified order, observed newest-first" — the plan should sort on the joined `created_at`, not inherit array order. |
| EXPLORE §3: "whether export-side comment rows carry `createdAt` is … UNPROVEN" [25] | v12.99 `models/exporter.js` streams `cardCommentsRaw` docs whole under `fields=comments` [6] | **Resolved here by source at the pinned tag**, with the transport half live-proved (F6). Still worth the one-command owner probe (P1) before shipping. |
| wekan-api skill: "No route at board-member privilege publishes usernames" [15] | The export's `users[]` publishes `username`/`fullname` for referenced users at board-visibility privilege [6] | Both true in scope: the sentence is about the **user-lookup routes**. The export is a real, gated-by-board-visibility exception — record it as one (docs-parity item below), and carry the anonymization caveat. |
| "`created_at: null` looks like a WeKan data bug" | The document has `createdAt`; upstream serialized it deliberately and fixed the route in #6961 [3][10][11] | **Not a bug in the store**; a thin-projection gap on a version older than the fix. Frame it in docs as "pinned-version limitation with a dated upstream fix and a named chart release". |

## Verdict for the plan (Q4)

**Recommend (a): join timestamps from the card-scoped export inside the composed
`get_card_details` comments block** — concretely, after the existing reads, one

```
GET /api/boards/{board_id}/export?fields=comments&cardId={card_id}&attachments=false
```

take `doc["comments"]` → `{_id: (createdAt, modifiedAt, userId, parentId)}`, join
onto the `list_comments`-shaped items by `id`, and **order the block by
`created_at`** (F6 kills the array-order assumption). Optionally, from the same
response, `doc["users"]` → `{_id: username|fullname}` for author display names —
narrowed to `{user_id, username}` at minimum and **always** stripped of
`profile.avatarFile`/`avatarUrl`, exactly the strip `list_card_activities`
already documents [6][17].

Why not the others alone:

- **(b) ship `created_at: null`** is a *fallback*, not the answer: it is honest
  but knowingly throws away data one already-reachable GET away, and its premise
  ("no route carries it") is now falsified [2][6]. Keep it as the degrade arm —
  with a visible flag or note, never a silent one (EXPLORE §3's
  "never silent" law) — and note the version stamp: it becomes the *native*
  answer as soon as the chart pin passes 13.39.0 [12][13].
- **(c) author names via `/api/users*`** is genuinely site-admin-gated, so
  carry `author_id` + the `list_board_members`-style note if names are not taken
  from the export [15][16]. If names *are* taken from `users[]`, label them for
  what they are (they may be `user1` placeholders under export anonymization —
  undetectable from the answer) [6][23].
- **Per-comment GET (new option (d))** —
  `GET /api/boards/{board_id}/cards/{card_id}/comments/{commentId}` per id — is
  the switch-proof alternative: full document, `createdAt` included, no export
  kill switch, no avatar/anonymization handling, and the same board-access gate
  as the list route [2][11]. Cost is 1 + N GETs; `get_card_details` already does
  an N+1 per-checklist fan-out, so the shape is precedented [17]. Use it as the
  bounded fallback when the export leg fails, or as the primary if the plan
  weighs the admin-switch surface above payload size. A hard cap on the fan-out
  (N ≤ some bound with a visible overflow key) is then mandatory.

**Confidence**

| Finding | Conf. | Why / what would raise it |
|---|---|---|
| F1 (null = route projection; schema has it; #6961 fixed it; v13.38/chart 13.39.0 first release) | **10/10** | Read at the pinned tag + the upstream patch + tag-content check. Nothing further needed. |
| F2 (export `comments` rows carry `createdAt` and join by `_id`; `fields=comments`; `cardId` scope) | **9/10** | Source at the pinned tag; transport live-proved (F6); rows themselves not read live (no bearer in an agent session). P1 closes it. |
| F3 (`addComment` carries `commentId`/`createdAt`/`userId`; `commentedCard` does not exist; the C11 slim drops `commentId`) | **8/10** | Source-grep at the tag; live activity rows never read (tool undeployed). |
| F4 (names: `/api/users*` site-admin-gated; export `users[]` is the non-admin path) | **8/10** | Gate read in source; the lab's `anonymizeExportUsers`/`disableExportAvatars` state has never been read (O6 leg) [23]. |
| F5 (design has no dependency the deployed build lacks) | **9/10** | Live catalog census + source; the only unknowns are ordinary deploy-chain lag. |
| F6 order hazard (array is not oldest-first; likely index-order newest-first) | **7/10** | One live read + the startup index. Direction is inference; the *conclusion* (do not trust array order) holds under either. |

## Implications for the plan

1. **Add the comments leg as an export join, not as a sibling-tool call.** One
   `_wekan.get` of `?fields=comments&cardId={card_id}&attachments=false`;
   `get_card_details` already composes five REST reads, so this fits its
   documented "one MCP call, several REST reads" shape and moves no registry
   count (EXPLORE §1). No new **arguments** are needed (both ids are already
   args), so `card-details.sh` **t1's arg pin stays green**; only the payload key
   set (t2 `KEYS`, t4's `!= 16`), the docs homes, and the CARD.yaml wording move
   (EXPLORE §2).
2. **Decide the comments-read failure posture with eyes open**: the leg has two
   realistic failure arms — the site-wide export switch (**403, `text/plain`
   body**) and `assertFieldExport` throwing when the board gains an **admin-only
   custom field** and the caller is no board admin (F5) [5][23][26]. Either catch
   them and ship nulls with a visible `comments_timestamps: "unavailable"`-style
   flag (then the key set grows by that flag too), or fail the call. Precedent
   says the payload carries no silent degradation flag either way
   (EXPLORE §3/§4).
3. **Sort the composed block by the joined `created_at`**, not by the route's
   array order, and say so in the docstring — F6 + F1 show order is unspecified
   upstream (no `sort` in the handler) [1][4][18].
4. **Do not build on `list_card_activities`** for this (F3/F5): absent fleet-wide
   today and its slim drops the only join key. If the plan wants the export
   `activities` section instead of `comments` for some reason, it must read the
   raw route and keep `commentId`, which the C11 tool cannot give.
5. **Author field**: carry `author_id` always; a name is optional and comes only
   from the export `users[]` (narrowed, avatar-stripped, anonymization-labeled)
   or not at all with the `list_board_members` `username: null` + note pattern
   copied verbatim [6][15][16]. Never invent names.
6. **Payload bounds**: comment text is already the biggest thing on these cards
   (this ticket's own three comments run ~3 KB of text, the largest ~1.2 KB) [18],
   so EXPLORE §3's cap + visible overflow key is still mandatory; the export leg
   adds the board header + `users[]`, both of which must be trimmed server-side
   in the tool, never returned [6][17].
7. **Docs-parity legs this research creates** (house law: docs land in the same
   commit as the tool change):
   - `skills/wekan-api/references/rest-api-overview.md` Card Comments section —
     record that at the 12.99 pin the list route serializes only
     `{_id, comment, authorId}`, that `createdAt`/`modifiedAt`/`parentId` exist
     on the document and on the single-comment GET, that the export's
     `comments` section carries the raw docs, and that upstream **#6961**
     (fixed `4d7e6e06c`) lands in **chart ≥ 13.39.0** [10][11][12][13].
   - `skills/wekan-mcp/SKILL.md` rule 9 — replace the loose "listing order is
     time order" with "unsorted upstream; observed newest-first; use the joined
     `created_at`", and stamp the null as a pinned-version limitation with the
     dated upstream fix rather than a permanent fact [21].
   - `skills/wekan-mcp/references/call-shapes.md` `get_card_details` row —
     describe the comments block, its source route and its degrade; the
     `list_comments` row keeps the null note with the reason attached.
   - The board export's `users[]` username exception to the "no route at
     board-member privilege publishes usernames" line — one clause, cited [6][15].
8. **Self-heal framing for the owner**: cf-169's join is the *now* fix; a wekan
   chart bump to ≥ 13.39.0 fixes `list_comments.created_at` server-side for every
   consumer, after which the join is a no-op (ids match; a non-null
   `created_at` from the list route simply wins). Write the join so it prefers a
   non-null list-route value — then the code retires itself instead of rotting
   [10][12][17].

## Adjacent (out of scope, recorded only)

- The raw export path bypasses `publicCommentOptions`, so a `fields=comments`
  export row can include the server-only `webhookResponsePending` /
  `webhookResponseRevision` fields that ordinary comment reads exclude — the
  composed block must whitelist its keys, not pass rows through [6][24].
- `parseExportFields` treats an all-invalid `fields=` as "no selection ⇒
  everything", so a typo in the section name silently multiplies the payload
  (attachments are still trimmed by `attachments=false`) [7].
- Upstream also now accepts `parentId` on the comment POST (same commit as
  #6961); irrelevant to cf-169, but it is the reason threading facts differ
  between 12.99 and any newer pin [10].

## Open questions (owner-probe legs, not agent legs)

- **P1 (closes F2's last point; ~1 minute with a bearer on the bot instance):**
  `curl -H "Authorization: Bearer $WEKAN_TOKEN"
  "https://wekan.spencerslab.com/api/boards/TNQJ2BrXenZovngTS/export?fields=comments&cardId=yzaKBabEzknsBhfaE&attachments=false"`
  — expect `comments[]` rows for the three ids in F18 with non-null `createdAt`
  (ISO strings), and check whether `users[]` entries come back with real
  `username`s and with/without `profile.avatarFile` (closes F4's flag unknown and
  the O6 leg) [6][23].
- **P2:** confirm the site's Admin Panel Security settings
  (`disableAllExport`, `disableExportAvatars`, `anonymizeExportUsers`) so the plan
  can state the degrade probability instead of assuming defaults [23].
- **P3 (plan decision, not a probe):** export-primary vs per-comment-GET-primary
  (F-verdict (a) vs (d)) — the trade is one scoped export with admin-switch and
  payload-trim surface, versus N small route-exact reads with none.
- **P4 (plan decision):** whether CARD.yaml renders the comments block at all
  (EXPLORE §11 item 1) — timestamps make comment-count churn detectable, which
  also decides the `detect.ts` `commentIds` arm fix (EXPLORE §5, item 4).

## Sources

1. upstream **v12.99** `server/models/cardComments.js` — list handler L99–133
   (projection L122–125),
   <https://raw.githubusercontent.com/wekan/wekan/v12.99/server/models/cardComments.js>
2. upstream v12.99 `server/models/cardComments.js` — single-comment GET L135–161
   (`data: comment` at L153), same file
3. upstream v12.99 `models/cardComments.js` — `CardComments.attachSchema`
   L101–178 (`createdAt` autoValue, `modifiedAt`, `userId`, `text`, `parentId`)
4. upstream v12.99 `server/models/cardComments.js` — `ensureIndex(CardComments,
   { cardId: 1, createdAt: -1 })` at startup (L43–46)
5. upstream v12.99 `models/export.js` — `GET /api/boards/:boardId/export` L80+
   (`refuseDisabledExport` L82, `exportOptions` L102–106, `canExport` L158)
6. upstream v12.99 `models/exporter.js` — `buildStream()`: `streamArray` raw-doc
   writer L520–531, `comments` L656–661, `activitySelector` L665–670, `users[]`
   projection + avatar + anonymize L696–747,
   <https://raw.githubusercontent.com/wekan/wekan/v12.99/models/exporter.js>
7. upstream v12.99 `models/lib/exportFields.js` — `CARD_EXPORT_FIELDS` (incl.
   `comments`), `BOARD_EXPORT_FIELDS` (adds `board-header`, `activities`),
   `parseExportFields` (null ⇒ everything), `EXPORT_SCOPE_KEYS` incl. `cardId`
8. upstream v12.99 `models/activities.js` — no-schema note (L7–13),
   `before.insert` `disableActivities` + `doc.createdAt = new Date()` (L85–98)
9. upstream v12.99 `server/models/cardComments.js` — `commentCreation()` L22–35
   (`activityType: 'addComment'`, `commentId: doc._id`); `editComment` L58 /
   `deleteComment` L79 inserts; same shape in `server/emailToCard.js` L271–277
   and `server/routes/inboundEmail.js` L92–102
10. upstream commit `4d7e6e06c` (2026-12-01, Lauri Ojansivu), "Expose REST
    comment timestamps and accept threaded replies — Fixes #6961" (adds
    `createdAt`/`modifiedAt`/`parentId` to the list projection),
    <https://github.com/wekan/wekan/commit/4d7e6e06c>
11. upstream issue **#6961** (2026-11-30 → closed 2026-12-01, filed by `rmb82`),
    <https://github.com/wekan/wekan/issues/6961>; sibling
    **#6928** (2026-11-19, same class on the by-list cards route),
    <https://github.com/wekan/wekan/issues/6928>
12. tag-content check (`createdAt: doc.createdAt` present): v13.36 no, v13.37
    no, **v13.38 yes**, v13.39–v13.51 yes (raw file fetches, 2026-12-10)
13. wekan Helm chart index <https://wekan.github.io/charts/index.yaml> —
    `13.36.0`, `13.37.0`, **no `13.38.0`**, `13.39.0` … `13.51.0`
14. repo `services/home/prod/Chart.yaml` L38–47 — `wekan` pinned `12.99.0` twice
    (bot instance + `boards` alias)
15. repo `skills/wekan-api/references/rest-api-overview.md` L3 (pin stamp),
    L198 (usernames site-admin-gated)
16. upstream v12.99 `server/models/users.js` L2642–2680 (`/api/users`,
    `/api/users/:userId` → `checkUserId`); `server/authentication.js` L28–40
    (`checkUserId` requires own `isAdmin: true`, else 403)
17. repo `containers/wekan-mcp/wekan_mcp/server.py` — `_slim_comment` L136–142,
    `list_comments` L361–364, `get_card_details` L237–357, `preload_board` export
    GET L1802–1806 + docstring L1735–1742, `list_card_activities` L2056–2121
18. **live probe** 2026-12-10, `dev-boards.list_comments` on board
    `TNQJ2BrXenZovngTS` / card `yzaKBabEzknsBhfaE` — 3 items, all
    `created_at: null`; the internally-earliest comment is the array's last item
19. **live probe** 2026-12-10, `dev-boards.preload_board` with an unmatched
    `swimlane_titles` entry — success (`swimlanes: []`, 25 dependencies, 21
    labels, fields `slug` + `Priority`): the board-export route answers a real
    document for the service user on this board
20. **live catalog** 2026-12-10 — `list_card_activities` and `whoami` absent from
    both `dev-boards` and `readonly-global-wekan` (image `:v162`, 39 tools)
21. repo `skills/wekan-mcp/SKILL.md` rule 9; repo
    `skills/wekan-mcp/references/call-shapes.md` L54 (`list_card_activities`
    seven slim keys, `users[]` stripped)
22. upstream v12.99 `models/lib/exportAccess.js` — `canExportBoardData`
23. upstream v12.99 `models/lib/importExportSecurity.js` — `disableAllExport`,
    `disableExportAvatars`, `anonymizeExportUsers` (default false),
    `refuseDisabledExport` 403 `text/plain`
24. upstream v12.99 `models/lib/commentPrivateFields.js` — `publicCommentOptions`
    (excludes only `webhookResponsePending`/`webhookResponseRevision`; adds no
    sort); `imports/reactiveCache.js` L156–168
25. repo `…/2026-12-cf-169-feat-wekan-mcp-card-full-detail/EXPLORE.md` §1–§8,
    §11 (this ticket)
26. upstream v12.99 `server/lib/adminOnlyCustomFields.js` — `assertFieldExport`
    L49–60 (throws `not-authorized`, "This export requires board administrator
    access", when the board has an admin-only custom-field definition the caller
    cannot read and they are not a board admin); called from `models/exporter.js`
    `buildStream` L441 and `Exporter.canExport` L931
