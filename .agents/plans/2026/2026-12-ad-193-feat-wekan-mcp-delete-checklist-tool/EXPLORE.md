# EXPLORE.md — AD-193 `delete_checklist` verb in wekan-mcp

Scouted by `agent-explore`, 2026-12-17, at the worktree tip of
`ad-193-feat-wekan-mcp-delete-checklist-tool`. Read-only pass; every fact below
was read off disk (paths + line anchors quoted). Nothing here is live-probed
against the deployed board — the deployed-build lag law applies (see §8).

## 0. Headline correction to the brief: the count is 43, not 41

The card text says `"full, 41 tools" -> 42, 20 reads + 22 writes`. That was
true before **AD-284 C01 landed 2026-12-16** (`archive_card` + `unarchive_card`
joined WRITES: `20+21 -> 20+23`, 43 distinct — recorded in
`tests/wekan-mcp/tools.sh` header and its t2 block,
`tests/wekan-mcp/tools.sh:79`). Measured at this tip:

```
$ python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py
20 23 43
```

So AD-193's arithmetic is **43 -> 44 = 20 reads + 24 writes**, and every count
claim listed in §4 must carry 44, not 42. The suites read counts from the
registry (`registry-parity.py` is "the single reader", `tests/wekan-mcp/README.md:14-26`),
so the number "moves without a suite edit" everywhere EXCEPT the two literal
pins named in §5 (tools.sh t2, preload-folds.sh a0).

## 1. `containers/wekan-mcp/wekan_mcp/server.py` — registry and the shapes to copy

File is 2472 lines. Registration mechanism:

- `mcp = FastMCP("wekan")` — line 97.
- Reads register with `@mcp.tool` (20 occurrences, first at line 193).
- Writes register with `@_write_tool` (23 occurrences, first at line 858).
- The readonly exclusion is one line — **line 101**:
  `_write_tool = (lambda fn: fn) if READ_ONLY else mcp.tool`
  fed by `READ_ONLY = os.environ.get("WEKAN_MCP_READ_ONLY", ...)` (lines 55-57).
  In READ_ONLY mode write tools are *defined but never registered*: absent from
  `tools/list`, uncallable (module docstring lines 21-22; section header line
  637: `# WRITE TOOLS (skipped entirely when WEKAN_MCP_READ_ONLY is set)`).
  **Card requirement #4 needs no new code** — decorating `delete_checklist`
  with `@_write_tool` is the whole posture.

The three bounded destructive verbs (the discipline to copy verbatim):

| tool | lines | shape notes |
|---|---|---|
| `delete_checklist_item` | 1360-1377 | `@_write_tool`; docstring opens `DESTRUCTIVE: permanently remove one checklist item...There is no undo`; body is a single `_wekan.delete(f"/api/boards/{board_id}/cards/{card_id}/checklists/{checklist_id}/items/{item_id}")` then `return {"deleted": True, "item_id": item_id}`; card-scoping is route-delegated — docstring: "WeKan rejects the delete (404) when the item does not belong to that card/checklist" |
| `remove_rule` | 1428-1436 | `DESTRUCTIVE: ... There is no undo ... Only use for rules the user explicitly asked to delete`; returns `{"removed": True, "rule_id": rule_id}` |
| `remove_card_dependency` | 2006-2023 | docstring names the house posture: "Bounded to one edge per call, the house destructive-op posture shared with remove_rule and delete_checklist_item" |

**Slot-in point**: the checklist write block ends with `delete_checklist_item`
at 1377; `create_rule` starts at 1380. A `delete_checklist` placed between them
(lines 1378-1379 seam) groups the checklist family. Registration order is
cosmetic (catalog is a set), so this is tidiness, not contract.

**The module docstring (lines 15-20) is itself a stale surface** once the verb
lands — it currently says: *"Three destructive ops ARE exposed — remove_rule,
delete_checklist_item, and remove_card_dependency — each bounded to a single
rule/item/card-edge... their docstrings mark them as destructive."* It must say
four, naming `delete_checklist`. (The suites treat server.py's docstring as the
design home: call-shapes.md's "Surface deliberately absent" cites it, §4.)

### Error surfacing — "200 does not mean success" is two layers

1. **Central (automatic)** — `containers/wekan-mcp/wekan_mcp/wekan.py`
   `WekanClient.request()`: raises `WekanError` on 4xx/5xx (lines 208-213,
   sanitized via `_sanitize_error`, lines 39-49) and on HTTP 200 bodies that
   carry BOTH `error` and `reason` keys (lines 215-221). Every `_wekan.delete()`
   call rides this for free.
2. **Tool-layer belt (explicit)** — `_embedded_error(resp, what)` at
   `server.py:1555-1572`: raises on a 200 answer carrying a *single-key*
   `{"error": msg}` body, which the central check misses (the v9.88 catch-route
   fact, RESEARCH §5 cited in its docstring). Convention since cf-89/cf-96: the
   newer tools call it on their response (`update_board` 1656, `create_swimlane`
   1713, `create_label` 1771, `add_card_dependency` 1949, `preload_board` 2112,
   `set_card_labels` 2336, `get_card_details` legs 305/334/379/450/498). The
   older trio (`delete_checklist_item`, `remove_rule`, `remove_card_dependency`)
   predates the helper and does NOT call it. **The new verb should follow the
   newer convention**: capture the DELETE answer and run
   `_embedded_error(resp, "delete_checklist")` before returning — that is what
   card requirement #3 actually means at code level.

### "Refuse cleanly when the checklist is not on that card" — two shipped precedents, one gap

- **Route-trust** (the destructive trio): rely on WeKan 404ing a cross-card id
  (`delete_checklist_item` docstring, `add_checklist_item` docstring line 1350:
  "WeKan answers 404 when the checklist does not belong to that card").
- **Resolve-then-act, fail loud** (AD-284's `unarchive_card`, lines ~1195-1222):
  a `_wekan.get()` first, then `raise WekanError(f"card {card_id} is not
  archived; refusing a redundant unarchive")` **before any PUT**.

**Grounded gap**: the repo has NO recorded fact that the checklist-level
`DELETE .../checklists/:cl` handler validates `checklist.cardId == cardId`.
cf-178 RESEARCH §R1 Q3 verified the route EXISTS and its cascade
(`Checklists.after.remove` hook → `ChecklistItems.direct.removeAsync({checklistId})`,
upstream `server/models/checklists.js` L173-180) and that checklist routes
require `checkBoardWriteAccess` — but it did not pin the mismatch-arm behavior.
The cheap belt that is shape-independent: before deleting,
`_wekan.get(f"/api/boards/{board_id}/cards/{card_id}/checklists")` (the
`list_checklists` route) and fail with a named WekanError if the id is absent —
this doubles as the "clean refusal" without depending on undocumented route
behavior. (Open question OQ-2, §9.)

## 2. The ticket already has a design brief on disk — read it

`.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/FOLLOW-UP-CARD-B-delete-checklist.md`
(186 lines) is the AD-178 follow-up-card payload this very card implements.
Planning should treat it as upstream intent. Key contents (line anchors):

- L39-57: the change — one `@_write_tool delete_checklist` over
  `DELETE /api/boards/:boardId/cards/:cardId/checklists/:checklistId`; the
  cascade (items go, ticks die) re-verified upstream per RESEARCH §R1 Q3
  (`RESEARCH.md:46-58`, marked `[V]`); "the cascade is a property of the
  server, not of this client" — the RESULT must name the WeKan revision verified
  against (the repo pin is chart 12.99 — see `tests/wekan-mcp/rest-overview-v102.sh`
  t5 note in the suite README about `services/home/prod/Chart.yaml` carrying
  wekan chart 12.99.0).
- L59-77: bounded-discipline law (fourth bounded destructive op; no globs, no
  title matching, no bulk; four deletions = four calls; docstring-marked;
  readonly-hiding via `server.py` L21/L51-54; **no relaxation of the prevention
  law** — the verb is "a janitor's bucket, not a workflow").
- L79-100: doc/pin ripple ("all of it, not some") — its count literals (41→42)
  are STALE at this tip (§0), but its file list is right and its warning stands:
  call-shapes' "Surface deliberately absent" section **becomes false the day
  this ships**; re-word availability, never licence.
- L102-116: the ghost-clear recipe for AD-177 (`f2zQ9NF74AB6Akc5N`, four 0-item
  ghosts): read fresh via `get_card_details`, delete only exact 0-item ghosts,
  one call per id, re-read and report. Anything else stays and is reported.
- L155-186: validation commands, incl. the readonly-tier proof via
  `WEKAN_MCP_READ_ONLY=true python3 -c 'from wekan_mcp.server import mcp; ...'`
  and `rulesync generate && rulesync generate --check` (because a boards-skill
  source moves — §4).
- Provenance rulings: `DECISIONS.md:65` ruling 19 — owner will NOT hand-run raw
  REST, the verb is load-bearing; `DECISIONS.md:492` P1 — the prevention fact is
  **agent-scoped, not a platform claim** (the text must keep saying raw REST can
  delete; the fix is that agents now can too, bounded).

## 3. The REST route as documented

- `skills/wekan-api/references/rest-api-overview.md:327`:
  `### DELETE /api/boards/:boardId/cards/:cardId/checklists/:checklistId`
  (bare entry, no inline note; the section header is
  `## Checklists and checklist items` at L322). The global "200 ≠ success" rule
  is stated at L32: *"**HTTP 200 does not mean success.** Many routes return 200
  with an embedded error object. Parse the body."*
- Working raw call already exists:
  `skills/wekan-api/scripts/checklists_comments.py:48-49`
  `def delete_checklist(s, board_id, card_id, checklist_id)` →
  `s.delete(...)`; CLI `delete-checklist <boardId> <cardId> <checklistId>`
  (L13, L131, L181).
- `skills/wekan-api/SKILL.md:136-143` lists "whole-checklist removal
  (`DELETE /api/boards/:boardId/cards/:cardId/checklists/:checklistId`, which
  cascades the checklist's items — **the MCP surface carries only the
  item-scoped delete**, so emptying a duplicate through it leaves the empty
  shell on the card)" as a raw-REST-fallback trigger — that clause becomes false
  on ship and must be re-worded.

## 4. Doc surfaces carrying claims that move (exact current text)

All count claims verified by `registry-parity.py claims/rows` (modes per
`tests/wekan-mcp/registry-parity.py:1-10`): `claims` regexes cover the spellings
`<n> typed tools`, `<n>-tool surface`, `full, <n> tools`, `all <n> tools`,
`<n>-tool`; `rows` compares the table-row name set against the registry, with
README scoped to its `## Tools exposed` section (`registry-parity.py:20-29`).

1. **`skills/wekan-mcp/SKILL.md`**
   - L45 + L46 (tier table): `full, 43 tools` ×2 (`dev-boards`,
     `admin-global-wekan`). L47 readonly row: "with `WEKAN_MCP_READ_ONLY=true`
     write tools are never registered..." — stays true, no move.
   - L53-56: `(43 = 20 reads + 23 writes, repo source; the C11 rows NOT deployed
     until the owner's C19 probe chain...)`.
   - L140-141 (C11 section): repeats `(43 = 20 reads + 23 writes, repo source...)`.
   - L111-120 **Creation law paragraph**: "...hand-adding one of those lands a
     duplicate **that the MCP surface has no verb to remove** — ... The law, its
     one sanctioned exception ... and **the raw-REST route that recovers a
     duplicate** are the `boards` skill's Board facts Creation law". Both halves
     need re-wording once the verb ships (availability, not licence — card B
     L87-93).
   - L486-492 **"Intentionally omitted" paragraph** (the one the card names),
     verbatim: *"Intentionally omitted from every tier's surface: attachments,
     webhooks, member/user administration, imports/exports, and entity-level
     deletion (`delete_board`, `delete_card`, `delete_list`, `remove_member`).
     The destructive ops that ARE exposed stay bounded to one object each —
     `remove_rule`, `delete_checklist_item`, and the cf-96 single-card-edge
     removal — every one docstring-marked; `references/call-shapes.md` carries
     the row per tool."* → the bounded list gains `delete_checklist`.
   - L66: the preload per-card shape enumeration
     `checklists being [{id, title, items: [{title, finished}]}]` (only moves
     under preload arm B, §6).
2. **`skills/wekan-mcp/references/call-shapes.md`**
   - L3: "Tool → args → response shape for **all 43 tools** registered by...".
   - Row format: `| \`tool\` | required args | optional args | response shape
     and gotchas | evidence |`; evidence stamps are the legend at L6-27
     (`live probe 2026-10-27`, `source-only`, `source-only 2026-11`,
     `source-only 2026-2026-12` family — a new row lands as
     `source-only 2026-12 (...)`). Example destructive row (L90):
     `| \`remove_rule\` | \`board_id\`, \`rule_id\` | — | \`{removed, rule_id}\` — DESTRUCTIVE, no undo; recreation only via \`create_rule\`. | source-only |`
     and the dependency twin at L98 (`remove_card_dependency`, "the third
     bounded destructive op").
   - L47-48: `list_checklists` row ("checklist ids cannot be pre-collected
     board-wide; item ids come from `get_checklist`") and `get_checklist` row
     ("the item ids are what `toggle_checklist_item` and `delete_checklist_item`
     require").
   - L56: `preload_board` row (full shape + the `[{title, finished}]` item
     claim + "Lean shape" law; arm-B touch surface).
   - L84: `add_checklist` row — "...this surface registers **no whole-checklist
     delete**, so the duplicate stays as an empty ghost once its items are
     removed one by one..." becomes false.
   - L87: `delete_checklist_item` row (the item-id requirement, again).
   - **L101-113 "## Surface deliberately absent"** section, current text lists
     "whole-checklist delete (`delete_checklist_item` is bounded to one item,
     and emptying a checklist that way leaves the empty shell on the card)" as
     absent, pointing at raw REST / `checklists_comments.py delete-checklist`
     ("a duplicated checklist is owner-recoverable through that route and **never
     through this surface**") — this is the "intentionally omitted" paragraph's
     table-side twin; the new tool's own row goes into the WRITE TOOLS table
     (the `rows` parity arm demands exactly one stamped row per registered tool,
     `skill-surface.sh` t4).
3. **`containers/wekan-mcp/README.md`**
   - L9: "**43 typed tools** covering..." and the L23-27 sentence: "Entity-level
     destructive operations (`delete_board`, `delete_card`, ...) are
     intentionally omitted — `remove_rule`, `delete_checklist_item` and
     `remove_card_dependency` are the **three marked-destructive exceptions**".
   - `## Tools exposed` table (L113+): one row per tool, format
     `| \`tool\` | read|write | blurb |`; the destructive style exemplar is L142:
     `| \`delete_checklist_item\` | write | **Destructive** — remove a checklist item |`.
     The `rows` parity arm reads THIS file's section too (README_SECTION,
     registry-parity.py:26-29) — a missing row reddens archive-card t6.
4. **`skills/wekan-api/SKILL.md`** — L40 "the full **43-tool** surface", L48
   "The server exposes **43 typed tools**", the tool name lists that follow, and
   the L136-143 fallback clause (§3).
5. **`skills/wekan-board-provision/references/checklist-backfill-runbook.md`** —
   `## Anomaly triage (human-owned)` at L100; the bullet at L105-107 verbatim:
   *"**#65, #66** — cards carrying duplicated checklist sets (one title twice
   over). **Deduping is a human merge: removing a checklist cascades its items
   and their ticks, which is why the engine offers no removal.**"*; plus L93-95
   ("the backfill reported them and never touched them") and L56 (anomaly cards
   report-only). Card scope item 5: dedupe becomes agent-capable **only under
   explicit owner direction** — the engine itself (`scripts/provision-board.py`)
   stays additive-only (its L40: "delete verb, so a drifted list is raw-REST/owner
   territory" and `skills/wekan-board-provision/SKILL.md` L242 "Additive-only:
   the flow never deletes, archives, or empties anything"); re-word the runbook's
   *why*, don't loosen the engine.
6. **`boards` skill (rulesync source + generated mirror)** —
   `.rulesync/skills/boards/SKILL.md:19` (mirror
   `.opencode/skills/boards/SKILL.md:54`, byte-identical sentence): "Prevention
   is the only clean AGENT path — `dev-boards` registers no `delete_checklist`
   verb, and emptying a duplicate item by item leaves an empty ghost checklist
   behind — while raw REST does remove a whole checklist..., so a duplicate is
   owner-recoverable and **never agent-recoverable**." That sentence flips to
   "agent-recoverable under owner direction" wording on ship. **Edit only the
   `.rulesync` source, then `rulesync generate`** (AGENTS.md hard rule; card B
   L94-95 repeats it). There is no `.agents/skills/boards` copy — rulesync skills
   generate into `.opencode/skills/`.
   (Also note boards L69/§: `delete_checklist_item` is already a sanctioned
   agent write-back leg — the *prune of unchecked items on the held card*; the
   checklist-level delete is new and its licence wording is what the runbook +
   creation law must bound: explicit owner direction only.)

## 5. Tests — `tests/wekan-mcp/` layout, style, and what AD-193 must re-pin

Layout (`tests/wekan-mcp/README.md`): bash static + offline-exec batteries, no
server start, no network, no pytest; each suite takes check ids
(`bash tests/wekan-mcp/card-details.sh t2 t3`) and **aborts at first red**
(FRICTION note, README L76 — run id-subsets when debugging).
`tests/wekan-mcp/registry-parity.py` is the single count/row reader (modes
`counts | claims | rows`; exit 2 = harness fault, distinct from a contract red).

**Measured base state at this tip (scout-run):**

```
$ python3 tests/wekan-mcp/registry-parity.py counts .../server.py  => 20 23 43, pass
$ python3 tests/wekan-mcp/registry-parity.py claims $S containers/wekan-mcp/README.md skills/wekan-mcp/SKILL.md skills/wekan-mcp/references/call-shapes.md skills/wekan-api/SKILL.md => pass
$ python3 tests/wekan-mcp/registry-parity.py rows $S containers/wekan-mcp/README.md skills/wekan-mcp/references/call-shapes.md => pass
$ bash tests/wekan-mcp/tools.sh            => PASS (10 ok)
$ bash tests/wekan-mcp/archive-card.sh     => PASS (7 ok)
$ bash tests/wekan-mcp/skill-surface.sh    => PASS (10 ok)
$ bash tests/wekan-mcp/preload-folds.sh a0 => FAIL: "the registry has 23 writes, want 21" (exit 1)
```

⚠️ **`preload-folds.sh` a0 is a PRE-EXISTING designed-or-orphaned RED at the
base** (its arms hard-compare the derived counts against literals `20`/`21`/`41`
at `preload-folds.sh:337-344`, while AD-284 moved writes to 23; the suite died
at a0 so nobody saw it). Its own fail-text claims the numbers are "derived,
never a literal to re-pin" — internally contradictory. Per the folder README's
attribution law, AD-193 must **attribute, not silently fix** (or explicitly
decide to absorb the re-pin): when the verb lands, a0 goes from "want 21" to a
24-write reality and the suite stays red at a0 for the same reason.

**Two literal pins that DO move with a sanctioned +1 write tool** (everything
else reads the live registry):

1. `tests/wekan-mcp/tools.sh` t2 (lines 160-161, 163-177): `READS = 20`,
   `WRITES = 23` → `WRITES = 24`; add `'delete_checklist'` to the `NEW` name
   list with the dated comment (the AD-284 precedent block at L79 and the t2
   comment style). t2's env-var enumeration arm (allowed set at L221-227) is
   unaffected — no new env var belongs to this change.
2. `preload-folds.sh` a0's three literals (see ⚠️ above — attribution decision).

**Template suite for the new verb: `tests/wekan-mcp/archive-card.sh`** (AD-284,
the freshest single-commit write-tool+docs round). Style it copies:

- Header AC trace `t1..t7` mapped to chunk ACs (L1-24); env override
  `WEKAN_SERVER=<path>` so arms can run against scratch trees (L38-41); doc-path
  vars `README/SKILL_MCP/CALLS/SKILL_API` (L46-49); counts read via
  `$PARITY counts` (L72).
- t1 registry arms (verb under `@_write_tool` only; READ_ONLY gate intact);
  t2/t3 route + body-shape arms via **offline exec**: "AST-extract the ...
  surfaces into a stubbed [client]" (L236-239) — no imports of fastmcp, the
  harness feeds a fake `_wekan`; t4 loud-refusal arms ("raise ... BEFORE any
  PUT", green paths still write); t5 docstring ledger pinned **as properties,
  not verbatim sentences** (cf-168 lesson, L20); t6 count/doc parity —
  `registry-parity.py claims $SERVER $README $SKILL_MCP $CALLS $SKILL_API` +
  `rows $SERVER $README $CALLS` (L537-550); t7 **non-vacuity controls**: a
  compliant synthetic fixture that must satisfy every arm PLUS N fabricated
  drifts, each reddening exactly one arm (L553-695; e.g. its "stale count"
  control writes a doc claiming `$REG_TOTAL - 1` tools and demands the claims
  arm reject it, L691-692). The folder law: "t7 proves the arms are satisfiable
  AND responsive ... so a red names missing implementation, never a broken
  harness" (`archive-card.sh` header; README "Red posture" §).
- Designed-red posture is sanctioned for the test round: docs/suite land red
  before the server verb (cf-68 precedent, archive-card header L27-31).

Card scope item 6 ("extend tests/wekan-mcp/ with the new tool's argument shape +
a fabricated non-vacuity control") maps to: either new arms in an
`archive-card.sh`-style suite (name it e.g. `delete-checklist.sh`) covering
signature/route/refusal/readonly-gate/doc-parity, plus the tools.sh t2 re-pin —
the existing suites already cover the claims/rows ripple transitively
(archive-card t6 fails if any of the four docs keeps a stale count).

Not to touch: `tests/cf96-deploy/readback-runbook.md` L120/L136 ("`tools/list`
on `dev-boards` = **39 tools**...") is the HISTORIC C10 probe record of the then
deployed build, pinned by `tests/cf96-deploy/surface.sh` t3 — stale-looking but
correct-as-history. A post-deploy probe for THIS build is ticket-local evidence
(the card's "probe tools/list after deploy" note; cf. create-card-position t19-t20
`live-probe.md` precedent for probe-record shape).

## 6. The preload decision material (card's "also decide")

Facts, measured:

- `preload_board` per-card checklist dict is built at
  `server.py:2197-2205`: `{"id": cl.get("_id"), "title": ..., "items": [{"title": i.get("title"), "finished": bool(i.get("isFinished"))} ...]}`
  — **the checklist carries its `id`; the ITEMS do not** (lines 2200-2204).
  Docstring claim at 2051, constants `_PRELOAD_CHECKLIST_TITLES` (1805) and
  `_PRELOAD_LEGACY_LIFECYCLE_ITEMS = 8` (1814).
- `get_card_details` has the same item shape: `server.py:499-510` builds
  checklists `{"id": cl_id, "title": ..., "items": [{title, finished}]}` —
  checklist ids YES, item ids NO. Its key set is byte-pinned by
  `card-details.sh` t2 ("checklist items project to {title, finished}", L203/220).
- **The ONLY tool that answers item ids is `get_checklist`**
  (`server.py:564-578`, items `{id, title, finished}` at 573-577; call-shapes
  L48: "the item ids are what `toggle_checklist_item` and
  `delete_checklist_item` require"; L47: "checklist ids cannot be pre-collected
  board-wide"). The 61-call `item_id: Missing key` wave failed because callers
  read ids from a preload/get_card_details payload that never carried them —
  and the consumer law already says claim-time reads never consume per-card
  checklists at all (boards skill: "**Never consumed at claim**: the per-card
  `checklists` ... the claimed card's checklist truth comes from its
  `get_card_details` read").
- **The new verb is NOT blocked by the id gap**: `delete_checklist` needs only
  `checklist_id`, which preload AND `get_card_details` both carry. The gap
  affects item-level verbs (`delete_checklist_item`/`toggle_checklist_item`)
  only. So the preload decision is about the *dedupe/item-prune workflow*, not
  about this tool's registrability.
- **Arm B blast radius** (adding `"id"` to `server.py:2201`): the preload
  docstring (2051), SKILL.md L66, call-shapes L56, README L153, wekan-api SKILL
  L61, and it collides head-on with `dependencies.sh` t9's pins ("a
  checklist-item projection carrying {title, finished}" — EXACT shape,
  dependencies.sh:876, arm text 1131) and `preload-folds.sh` vocabulary;
  `card-details.sh` t2 would stay green (get_card_details untouched) unless its
  shape is moved too. **Payload-size note: there is NO sentence anywhere
  justifying the item-id absence by size** — the documented payload bounds are
  the attachments=false trim, the `fields=` section trim, and the
  `with_checklists` lean default ("the second payload bound", docstring
  2058-2066; the measured fat reads — ~117 KB / ~260 KB — are in the boards
  skill's Preload-consumer paragraph). Adding a 24-char Mongo id per item is a
  real but undocumented-size regression against the AD-254 Q2 "fat tree must be
  impossible by accident" posture, and it re-shapes a byte-pinned read surface
  across three suites for a verb that does not need it.
- Scout's reading for the plan (decision stays with plan/coord): **Arm A —
  document the requirement** (state in the `delete_checklist_item` /
  `get_checklist` / `preload_board` rows that item ids come ONLY from
  `get_checklist`, so an item-level wave must `get_checklist` per checklist
  first; preload ids are checklist-level). It satisfies "do not leave it
  implicit" with zero blast radius. Arm B would additionally force the t9/t2
  shape re-pins and a fresh size ruling.

## 7. Deploy pins (names only, per the brief — no change proposals)

- **dev-boards pin**: `services/dev/prod/values.yaml` — MCPServer entry `boards:`
  (~L488-490), `image: ghcr.io/ownyourio/wekan-mcp:v162`; header comment
  (~L482-484): "Admin tier: `WEKAN_MCP_READ_ONLY` is deliberately NOT set —
  server-side read-only is not enforced on dev (user decision 2026-10-24)".
  Pull policy `Always` on the pinned tag (fleet contract). Credentials:
  `services/dev/prod/templates/secret-wekan-mcp.yaml` (Bitwarden LOGIN item,
  base URL rides the item URI).
- **gpu tiers**: `services/gpu/prod/values.yaml` — `wekan-readonly:` entry
  (image `ghcr.io/ownyourio/wekan-mcp:v162` at ~L1496, `WEKAN_MCP_READ_ONLY`
  env at ~L1505) and `wekan-admin:` entry (~L1533, same image, no flag).
- **The chain that makes a source change live** (SKILL.md L133-136, recorded):
  source merge → `build-containers.yaml` calendar fan → Renovate re-pins the
  `:v<new>` image tag → human merge → ArgoCD sync → MCPServer env entry; then
  the `tools/list` probe. The card's deploy note matches; SKILL.md's lag law
  (L55, L92-97: "the deployed build can lag the repo source") means every doc
  claim for the new verb must ship stamped `source-only 2026-12` (call-shapes
  legend, L6-27).

## 8. Gotchas

- **`ghcr.io/ownyourio/...` pins vs the forge-only fleet ruling** — AGENTS.md
  records the container fleet as forge-only since 2026-12-10, yet the live pins
  are ghcr `:v162`. Whatever the registry-migration state is, AD-193 does not
  decide it: the rebuild fan publishes to the enumerated `PUSH_CONTAINER_*`
  fleet; the pin bump is Renovate's/owner's leg. Don't "fix" the pin shape here.
- **The brief's numbers are stale** (§0) — plan against 43→44 / 20+24.
- **More stale sentences than the card lists** (§4): SKILL.md Creation-law
  paragraph, call-shapes `add_checklist` row + "Surface deliberately absent",
  wekan-api SKILL fallback clause, server.py module docstring, README
  exceptions sentence, boards-skill creation law (source + regenerate mirror).
  A claims/rows green run does NOT catch prose like these — they are manual
  sweeps (the `git grep -n "41"`-style completeness check in card B L177-179
  generalizes to `git grep -in 'no verb\|never through this surface\|no delete_checklist\|no whole-checklist'`).
- **rulesync**: touching `.rulesync/skills/boards/SKILL.md` obliges
  `rulesync generate && rulesync generate --check` in the same commit (AGENTS.md
  hard rule + card B validation step 5). Never hand-edit `.opencode/skills/`.
- **Suite abort-at-first-red** — run id-subsets; attribute the preload-folds a0
  red before reading anything else (§5).
- **Deployed `:v162` does not even advertise `with_checklists`** (boards skill
  measured fact) — so post-deploy probes must treat "absent" as normal for
  anything newer than v162; `delete_checklist`'s presence in `tools/list` is the
  ONLY done-proof for the deploy leg, per the card and SKILL.md L33-39.
- **Cascade is a server property**: the deletion takes items and their ticks —
  the runbook's "which is why the engine offers no removal" becomes
  "why removal stays owner-directed", not deleted (§4 item 5).
- **AD-177's ghosts** (`f2zQ9NF74AB6Akc5N`, four 0-item checklists) + the five
  cards in the request (#177, #64, #67, #65, #66) are the named beneficiaries;
  the clear-out runs post-deploy, one call per id, ids read FRESH (card B
  L102-116) — never from a saved list.

## 9. Open questions for plan/coord

- OQ-1: Confirm the corrected arithmetic 44 = 20 reads + 24 writes in the plan
  text (the card's 41/42 is pre-AD-284).
- OQ-2: Refusal mechanism for "checklist not on that card": route-404 trust
  (destructive-trio precedent) vs pre-read membership via the card's checklists
  route (archive_card's fail-loud precedent, belt that does not depend on
  undocumented upstream DELETE scoping). Scout recommends the pre-read +
  `_embedded_error` pattern; either way pin it in the docstring. (A live
  upstream-source read of `server/models/checklists.js` DELETE handler is NOT
  in-repo fact — if plan wants route-level truth, that is a research/fetch
  leg.)
- OQ-3: Preload decision — Arm A (document: item ids only from `get_checklist`)
  vs Arm B (add `id`; full blast radius §6). Scout reading: A; verb needs no
  item ids.
- OQ-4: Does the run also re-pin `preload-folds.sh` a0's stale literals as part
  of this ticket (defensible: it's the folder's count-literal debt the +1
  exposes), or attribute it as pre-existing and leave it red? The folder README
  says attribute; tools.sh t2 says re-pin. Needs a coord call in the plan.
- OQ-5: Whether the ghost-clear wave on the five cards runs inside this ticket
  post-deploy (owner-directed) or stays a separate owner step — card B's recipe
  is ready (L102-116) and ruling 19 says the ghosts wait on this verb.

RESULT
status: DONE
chunk: explore
files_changed: [.agents/plans/2026/2026-12-ad-193-feat-wekan-mcp-delete-checklist-tool/EXPLORE.md]
commands_run: [python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py => pass (20 23 43), python3 tests/wekan-mcp/registry-parity.py claims $S README/SKILL/call-shapes/wekan-api => pass, python3 tests/wekan-mcp/registry-parity.py rows $S README/call-shapes => pass, bash tests/wekan-mcp/tools.sh => pass (10 ok), bash tests/wekan-mcp/archive-card.sh => pass (7 ok), bash tests/wekan-mcp/skill-surface.sh => pass (10 ok), bash tests/wekan-mcp/preload-folds.sh a0 => fail (pre-existing: 23 writes vs pinned 21), git grep delete_checklist across repo => pass, reads/greps of server.py, wekan.py, tests, skills, services values => pass]
deviations: none — the only unrequested finding is the stale 41-vs-43 count in the launch brief itself, plus a richer stale-doc list (§4) and a pre-existing designed red (preload-folds.sh a0); all grounded, nothing changed outside the ticket folder.
friction: card text predates AD-284 (41/42 vs measured 43/44) — resolution: EXPLORE §0 carries the measured truth with parity-reader evidence; card B's FOLLOW-UP payload (cf-178 folder) is the design brief but its literals age the same way — cited with the same caveat.
open_questions: OQ-1 confirm 44=20+24 arithmetic (needs research: no); OQ-2 DELETE refusal mechanism — route-404 trust vs pre-read membership belt, upstream DELETE scoping is not in-repo fact (needs research: yes — an upstream source read of server/models/checklists.js would settle it); OQ-3 preload arm A vs arm B (needs research: no); OQ-4 absorb or attribute the preload-folds.sh a0 pre-existing red (needs research: no); OQ-5 whether the five-card ghost clear runs inside this ticket post-deploy (needs research: no).
next_suggested: plan reads EXPLORE.md + cf-178 FOLLOW-UP-CARD-B + RESEARCH §R1 Q3, decides OQ-1..OQ-5, and chunks the verb + the §4 doc sweep + the §5 test round (tools.sh t2 re-pin + archive-card-style new suite) with the deploy probe as a post-pin-bump owner/user leg.
