# EXPLORE.md — cf-169-feat-wekan-mcp-card-full-detail (card AD-169, repo SpencersLab)

Scouted 2026-12-10 by agent-explore at branch tip `5b968ceb7` (== local main;
origin/main is `1ac5ed6b1`). All `server.py` line refs are this tree; the
wekan-mcp skill's own law is to anchor docs on **function names, not line
numbers** — this file carries lines for the launch's evidence ask, the plan
should cite names.

## 1. Ask #1 VERDICT — `get_card_details` is ALREADY a composing tool → extend in place

`get_card_details` (`containers/wekan-mcp/wekan_mcp/server.py:237`) is **not** a
thin 1:1 wrapper over a single card endpoint. It is documented and implemented
as "One MCP call, several REST reads" (docstring, server.py:250–253) and
performs, per call:

| # | REST read | server.py site | purpose |
|---|---|---|---|
| 1 | `GET /api/cards/{card_id}` | :260 | the card document (`_embedded_error` guard :261; fail-the-call on non-card :262–266) |
| 2 | `GET /api/boards/{board_id}` | :268 | board document → `label_names` id→name map (:269–272) |
| 3 | `GET /api/boards/{board_id}/custom-fields` | :273 | field id→name map (:274–277); `slug` field located BY NAME (:280) |
| 4 | `GET /api/boards/{board_id}/cards/{card_id}/checklists` | :297–299 | checklist headers |
| 5..N | `GET /api/boards/{board_id}/cards/{card_id}/checklists/{cl_id}` | :306–308 | per-checklist items fan-out (fail-the-call ruling; items sorted by `_sort_key`, :315–318) |

Dependency edges ride read #1's document (`cardDependencies` → `[{to_id, type,
color}]`, :348–356). The slug stack is parsed by the single authority pair
`_slug_stack_from_combined_value` / `_slug_from_combined_value` (:1527/:1557).

Per the ticket's own rule ("if it already composes, extend it in place"): the
plan should **extend `get_card_details` in place with a comments section — do
NOT add a `get_card_full` tool.** A new tool would move the registry count
(41→42) and flip every count claim (§7); an in-place field extension moves no
count (cf-165's precedent wording: "an argument is not a tool" — equally, a
payload key is not a tool).

What it lacks today (the ticket's gap): **comments** and, strictly, dates
beyond none — `_slim_card`'s `due_at`/`start_at`/`end_at`/`member_ids`/
`assignee_ids` (:104–107) are NOT re-exposed by `get_card_details`; the ticket's
"dates/attachment metadata as already present" = keep the 16-key shape's
existing set (there is no attachment metadata anywhere on the MCP surface —
attachments are intentionally omitted, README "What this gives you").

## 2. Current payload contract and EVERY rig that pins it

The 16-key set (server.py:322–357, live-confirmed §6): `id, card_number,
title, description, list_id, swimlane_id, archived, sort, parent_id, label_ids,
labels, custom_fields, slug_stack, current_slug, checklists, dependencies`.

Rigs that must move in lockstep if the payload grows (all re-pinnable by
agent-test — the house law is docs/tests land in the SAME commit as the tool
change, cf-165 "chunk-boundary law"):

1. `tests/wekan-mcp/card-details.sh`
   - t2 `KEYS` literal (lines 153–155) — the response key set is pinned EXACT
     (a key can neither go missing nor sneak in).
   - t4 cross-parity: `if len(ks) != 16` (line 397) — the count literal.
   - t1 arg pin: `argn != ["board_id", "card_id"]` (lines 106–108) — **adding
     ANY argument (e.g. a comment cap) reddens t1 and must be re-pinned.**
   - t1 bans write verbs AND `list_checklists`/`get_checklist(` sibling-tool
     fan-out (lines 110–116) — comments must be composed from `_wekan.get` at
     the route, not by calling the `list_comments` tool (same law: `comments`
     and `get_card` names are NOT in the t1 ban string, but the principle
     "compose from the client/routes, not by calling sibling tools" is the arm
     text — keep composing at the route).
   - t1 byte-pins `get_card` + `_slim_card` unchanged vs plan base — the fix
     must not touch them (use `_slim_comment` or a local projection instead).
   - t5 fail-the-call machinery (checklist items route) — a comments read that
     fails faces the same ruling family: decide explicitly whether a failed
     comments read fails the call (house law: "the payload carries no
     degradation flag" → fail) or reports bounded (needs a visible flag).
2. `skills/wekan-mcp/SKILL.md` — "Card details block schema" section: "exactly
   the `get_card_details` response key set — the sixteen fields, in stored
   order" (line 235) and "the sixteen fields, in the rendered order" (line 292),
   plus the rendered CARD.yaml block itself and the field-semantics bullets.
   card-details.sh t4 scans repo-wide for a section carrying the FULL key
   enumeration and demands EXACTLY ONE home = this file.
3. `skills/wekan-mcp/references/call-shapes.md` line 42 — the `get_card_details`
   row enumerates the key set in prose; t4 also pins that this row exists and
   carries NO `L\d+` line-number reference (card-details.sh:474).
4. `containers/wekan-mcp/README.md` line 122 — the `get_card_details` tool table
   row describes the payload; `registry-parity.py claims` scans count claims
   (`41 typed tools` line 9) — unchanged by an in-place extension.
5. `.rulesync/skills/boards/SKILL.md` line 472 — "the full **16-field**
   enumeration … is the `wekan-mcp` skill's Card details block section" (cites,
   but the literal "16-field" must move with the count). Mirror:
   `.opencode/skills/boards/SKILL.md` (rulesync-generated).
6. `tests/boards-deps/surface.sh` t9 (lines ~478–494) greps the boards skill
   source for co-located `get_card_details`+`claim`, `get_card_details`+`get_card`
   (degrade family), `get_card_details`+`checklist` — wording changes must keep
   these greps green.
7. `tests/opencode/card-runner-detect.test.ts` — see §5 (plugin coupling).

## 3. Comment read — route, shape, live facts

- Route: `GET /api/boards/{board_id}/cards/{card_id}/comments`
  (`list_comments`, server.py:361–364; documented in
  `skills/wekan-api/references/rest-api-overview.md:334–339`).
- Projection `_slim_comment` (server.py:136–142):
  `{id: _id, comment: text||comment, author_id: userId||authorId,
  created_at: createdAt}` — the body key is `comment` (call-shapes rule 3).
- LIVE, re-probed 2026-12-10 via `dev-boards` on this very card
  (board `TNQJ2BrXenZovngTS` / card `yzaKBabEzknsBhfaE`): 3 comments, each item
  exactly `{id, comment, author_id, created_at}` with **`created_at: null` on
  every item** — re-confirming the 2026-10-26 observation recorded as
  call-shapes rule 9 ("treat listing order as time order"). The REST comments
  projection does not carry timestamps for this service user.
- Consequence for the ticket's "author" ask: only `author_id` (Mongo user id)
  is available. Username resolution is site-admin-gated REST
  (`GET /api/users[/:userId]`) and the service user is NOT site admin — the
  `list_board_members` docstring (server.py:1281–1285) documents exactly this
  and its `username: null` + note pattern is the house anti-silent-null model
  the plan should copy (carry `author_id` + a note, never invent names).
- Ordering: the route's array order IS the usable time order (house rule 9).
  Sorting by `created_at` is vacuous (all null).
- Cap + overflow: no cap precedent inside `get_card_details`; the nearest house
  shapes are `preload_board`'s explicit payload bounds and
  `create_card`'s never-silent `positioned`/`position_error` reporting. A capped
  comments list needs a visible overflow count key (e.g.
  `comments_overflow: <dropped-count>` or a total + `comments_truncated` flag)
  — naming is the plan's call; the law is "never silent truncation".
- Alternative timestamp source (UNPROVEN, do not assume): the board export's
  `comments` section (`GET /api/boards/{board_id}/export?fields=comments...` —
  the `fields=` vocabulary is upstream `models/lib/exportFields.js`;
  `preload_board` server.py:1736–1740 says unselected sections including
  comments come back as EMPTY arrays, i.e. a `comments` section EXISTS to
  select). Whether export-side comment rows carry `createdAt` is a v12.99
  source question the pipeline never answered — this is a
  `Needs research`/owner-probe candidate, not scout ground.

## 4. Read-only tier mechanics, registration, client

- `READ_ONLY` env gate (server.py:54–56, `WEKAN_MCP_READ_ONLY`): when true,
  `_write_tool = (lambda fn: fn)` (:77) — write functions are defined but never
  registered, absent from `tools/list`, uncallable. Reads use plain
  `@mcp.tool` and register on EVERY tier. So an in-place extension of
  `get_card_details` automatically serves readonly-global-wekan,
  admin-global-wekan and dev-boards alike, same startup-validated
  `WekanClient`, no new credentials.
- Registry counts (repo source): 20 reads + 21 writes = 41
  (`python3 tests/wekan-mcp/registry-parity.py counts ...` answers
  `20 21 41`; decorator census: 20 `@mcp.tool`, 21 `@_write_tool`).
- Client: `wekan_mcp/wekan.py` `WekanClient` — httpx, `WEKAN_BASE_URL` +
  (`WEKAN_TOKEN` or login-mint `POST /users/login` from
  `WEKAN_USERNAME`+`WEKAN_PASSWORD` with refresh-on-401 re-mint, wekan.py:104–144,
  189–194). `get/post/put/delete` helpers at :225–228. dev-boards runs the
  login-mint flavor (README "Deployment": Bitwarden LOGIN item; gpu tiers share
  one bearer). Embed-error helper `_embedded_error(resp, what)`
  (server.py:1253) is the guard house pattern for 200-with-error bodies.
- `_embedded_error` + fail-the-call + the `_slim_*` projection census:
  `_slim_board/get_card/get_card_details/list_comments/...` all read
  Mongo `_id` → `id` normalization (call-shapes rule 8).

## 5. Cross-surface coupling: the card-runner plugin CONSUMES this payload

`.opencode/plugin/card-runner/detect.ts` `projectCard` (:79–156) hashes a
key-by-key projection of the **get_card_details snake payload** — ONE call per
tracked card per reconciler tick — to detect human card changes:

- It reads `c.checklists`, `c.custom_fields`/`customFields`, `c.label_ids`,
  `c.dependencies`, `c.parent_id`… and ALREADY has a comments arm:
  `commentIds` (:125–127) built from `c.comments` keyed on **`x._id`**. Today
  the snake payload has no `comments`, so that arm is camel-REST-document-only
  (and `newestComment` rides it, :148).
- If `get_card_details` grows slim comments (`{id, ...}`, NOT `_id`), the arm
  falls through to `String(x)` → `"[object Object]"` for every comment. The
  content hash then churns on comment-COUNT changes (incl. the run's OWN claim
  comment) and `newestComment` becomes a constant. Attribution exists (the
  published-hash backstop + activity `userId` self-filter, detect-classify.ts),
  but the plan should decide deliberately: fix the arm (`x.id ?? x._id`) +
  re-pin, or exclude `comments` from the projection — NOT fall into it by
  accident.
- `tests/opencode/card-runner-detect.test.ts:624` asserts the fixture's
  16-key tool payload carries NO `comments` key ("a comment edit is not a
  payload case variant"); :360 pins the fixture carries all 16 keys VERBATIM.
  A payload extension re-pins these (`node --test
  tests/opencode/card-runner-detect.test.ts`).

## 6. AD-165 (cf-165-feat-wekan-mcp-update-card) — UNMERGED, and its shape

- Card AD-165 sits in **Review**; its branch `cf-165-feat-wekan-mcp-update-card`
  tip `5c5a036a0` is NOT an ancestor of main (6 commits ahead:
  `ec8a90a02` plan folder + EXPLORE, `dbd4b514f` feat(parent_id lineage on
  update_card), `ae530f77c` docs parity, `8e3a44fab`/`307e3562d`/`5c5a036a0`
  bookkeeping). Worktree:
  `/home/coder/.local/share/opencode/worktree/e32e19/cf-165-feat-wekan-mcp-update-card`.
- `update_card` itself is NOT what AD-165 added — it exists on main since the
  package's initial commit `27a86c093` (server.py:876). The branch's code
  delta: `parent_id` arg + by-list PUT lineage (31-line `server.py` diff,
  v12.99 route facts in the docstring), plus docs/tests/values comments.
- Overlap with cf-169: `containers/wekan-mcp/wekan_mcp/server.py`,
  `containers/wekan-mcp/README.md`, `skills/wekan-mcp/SKILL.md`,
  `skills/wekan-mcp/references/call-shapes.md`, `tests/cf96-deploy/*`,
  `tests/wekan-mcp/dependencies.sh`+README, `tests/agent-board-coord/*`,
  `services/{dev,gpu}/prod/values.yaml` (its values edits are COMMENT-ONLY —
  pins stay `:v162`). Merge order matters; cf-169 rebases onto whatever lands
  first and must re-run the parity batteries after the rebase.
- Its delivered pattern (reuse for cf-169): (C01) tool change + the doc rows
  that describe the tool contract + suite re-pins in ONE commit; (C02) a
  separate evidence/doc-parity commit; (C03) board-surface work held for the
  owner's redeploy. Its ruling that "an argument is not a tool" (no count
  move) is the direct precedent for "a payload key is not a tool".
- Its batched rulings: the deployed-vs-source posture note (39 deployed vs 41
  source, dated 2026-12-02 probe) and the `:v60`→`:v162` comment rewrite are
  on the branch, NOT main.

## 7. Container lane + deploy path (how a wekan-mcp change ships)

- `containers/wekan-mcp/Dockerfile`: `python:3.15-slim`, `pip install .`,
  non-root uid 65532, `EXPOSE 8080`, entrypoint `wekan-mcp`
  (`pyproject.toml` console script; deps `fastmcp>=4.1,<5`, `httpx>=0.27,<1`).
  (Minor doc drift: README "Upgrading" still says fastmcp `>=3.4,<4` — stale
  vs pyproject; touch it or leave it, it is not pinned by any suite.)
- CI: `.forgejo/workflows/build-containers.yaml` (paths `containers/**`),
  per-object detection on the `containers/<name>/<20yy.M.N>` git-tag ledger via
  `scripts/forgejo-tag-state.sh`; a `prod`-role main fan publishes
  `yy.mm.N` + `:latest` + `:main` to `ghcr.io/ownyourio/wekan-mcp` AND the
  instance registry `curatedforest/wekan-mcp`. **No docker daemon in agent
  sessions**: `docker build => no-daemon, CI-deferred` is the designed passing
  gate shape (cf-77 ruling).
- Deployment: `services/dev/prod/values.yaml:486` (`hivetools…boards`, the
  dev-boards endpoint), `services/gpu/prod/values.yaml:1251` (wekan-readonly)
  and `:1288` (wekan-admin) all pin `ghcr.io/ownyourio/wekan-mcp:v162`
  (LEGACY run-number tag). containers README:68–71: the bump off `:v162` to a
  calendar tag is a **Renovate PR / owner leg**, not an agent edit (AGENTS.md
  never-hand-bump rule). ArgoCD syncs; nothing else.
- **Deployed-build lag law**: the fleet today runs `:v162` = 39 tools
  (18 reads + 21 writes); repo source registers 41. A cf-169 payload extension
  is INVISIBLE on live boards until merge → build → owner/renovate tag bump →
  sync. Until then, board runs ride the `tools/list`-probe degrade law (absent
  fields ⇒ keep `get_card` + `list_comments` reads, degrade noted in RESULT).
  Docs are claims; live `tools/list` is fact.

## 8. Live dev-boards probe results (2026-12-10, read-only, this session)

- Session catalog for `dev-boards`: exactly 39 tools — the deployed-build
  count. `get_card_details`, `list_comments`, `get_card`, `preload_board`,
  `update_card` present; `list_card_activities` and `whoami` ABSENT (cf-140
  C11 reads still not deployed — matches the 39-vs-41 delta fact).
- `get_card_details(TNQJ2BrXenZovngTS, yzaKBabEzknsBhfaE)` (AD-169's own card)
  answered EXACTLY the 16 documented keys, NO `comments` key, confirming the
  ticket's prior read. `custom_fields` keys: `slug`, `Priority` (the legacy
  `session` field is absent on this card; boards-skill line 16 declares it
  retired: never read, never written — note `get_card_details` name-maps
  whatever the BOARD defines, so a lingering legacy field WOULD ride the dict;
  "never read" is flow doctrine, not tool filtering).
- `list_comments` on the same card: 3 items, `{id, comment, author_id,
  created_at}`, all `created_at: null` (see §3).

## 9. Validation: test homes + baseline at this tip (measured, not assumed)

No pytest suite for the package. Validation = the bash/AST batteries under
`tests/wekan-mcp/` (README: statics + offline exec, NO server, NO network;
`mcp`/`httpx` are NOT importable in agent sessions — cf-168 plan records this;
suites ABORT at first red, so run id subsets). Baseline run 2026-12-10 on this
tree:

- `python3 -m py_compile containers/wekan-mcp/wekan_mcp/{server,wekan}.py` — PASS
- `python3 tests/wekan-mcp/registry-parity.py counts ...` — `20 21 41`
- `bash tests/wekan-mcp/card-details.sh` — PASS (5 ok)
- `bash tests/wekan-mcp/tools.sh` — PASS (10 ok)
- `bash tests/wekan-mcp/skill-surface.sh` — PASS (8 ok)
- `bash tests/wekan-mcp/slug-stack.sh` — PASS (5 ok)
- `bash tests/cf96-deploy/surface.sh` — **RED at base**, t3: the runbook's
  deployed-39 ledger claims vs registry-41 (claims at readback-runbook.md
  lines 68/74/120/131/136). This is the pre-existing red cf-165's C02
  (`ae530f77c`) repairs ON ITS BRANCH. cf-169 must ATTRIBUTE it (or land after
  cf-165) — per-line count pins with negative-control seds; do not blind-edit.
- Known pre-existing reds elsewhere (tests/wekan-mcp README red table):
  `rulesync-surface.sh` c19 (cf-85's designed red: boards skill still says
  "exactly TWO board-level fields") and c24 (cf-106 window). Attribute, never
  "fix" in this ticket.

Prior-ticket Commands patterns to copy (cf-68/cf-75/cf-89/cf-168 plans, all in
`.agents/plans/2026/`): `py_compile`; `registry-parity.py counts|claims|rows`
over `server.py + README + skills/wekan-mcp/SKILL.md + references/call-shapes.md`
(cf-165 adds `skills/wekan-api/SKILL.md` to the claims list); the ten-suite
regression loop + `tests/containers/wekan-mcp-login.sh`; `rulesync generate`
then `rulesync generate --check` after any `.rulesync/` touch; `npx aislop
ci --changes` (or comment-slop rules manually — aislop via npx per AGENTS.md);
surface guard `git diff --name-only $(git merge-base main HEAD)..HEAD` ⊆
declared files; new-ticket-folder ADMIT ROWS in `agent-board-coord/gate.sh`
t14, `rulesync-surface.sh` c8, `agents-md.sh` c7 (cf-85/106/140/161/168
precedent) — otherwise the scope guards read this ticket's own plan folder as
a scope escape; `docker build => no-daemon, CI-deferred`; live-fire readbacks
stay USER-owned per the deployed-build lag law.

## 10. Docs leg — source/generated pairing (rulesync mechanics)

- `skills/wekan-mcp/` (SKILL.md + references/call-shapes.md) and `skills/` in
  general: SELF-WRITTEN, not rulesync-owned — edit directly; no generated twin.
- `skills/wekan-api/`: same (only route-table wording is touched, if at all).
- `containers/wekan-mcp/README.md`: hand-managed (its tools table +
  "41 typed tools" claim).
- The **boards** skill IS rulesync-owned: edit
  `.rulesync/skills/boards/SKILL.md`, then run `rulesync generate` at the repo
  root (binary on PATH, v37.0.0; cf-75 recipe: run TWICE, second must be a
  no-op, then `rulesync generate --check`), and commit `.opencode/skills/boards/`
  output IN THE SAME COMMIT as the source (cf-75 scope rule). `.agents/skills/`
  is third-party — never hand-edit.
- Boards-skill sentences cf-169 must reconcile (source lines):
  - line 16 (Board facts): "`get_card` is the only value source for
    `Priority` … read from the single `get_card` confirm at kickoff" — an
    extended `get_card_details` carries `custom_fields["Priority"]` (NUMBER;
    live-confirmed §8), so the claim read and this sentence must agree.
  - line 472: "the full 16-field enumeration" literal.
  - lines 474–476: what the read REPLACES / its degrade family — comments join
    the replaces list (`list_comments` at kickoff retires); keep the t9 greps
    green (§2.6).
  - line 107/158: the scheduled spawn brief already carries "title, description
    and comments" — consistent with a comments-carrying claim read.

## 11. Gotchas & decisions left to plan (open_questions)

1. **CARD.yaml scope decision**: the schema renders "exactly the
   get_card_details response key set". Growing the payload forces a choice —
   render `comments` into CARD.yaml (bigger dumps, sibling dumps too) or
   reword the schema to "rendered subset" (then t4's cross-parity still
   requires the schema section to ENUMERATE the full payload keys, comments
   included). Either way the 16→17/18 count literals move (§2). Needs research:
   no.
2. **Comments cap/shape naming + overflow key** — design choice for plan;
   evidence inputs in §3.
3. **Timestamp honesty**: `created_at` is null on the live route today. Either
   ship `created_at` as-is (null, documented — house "absent data, not no
   comments"), or source timestamps from the board export's `comments` section
   (UNVERIFIED whether export rows carry `createdAt` — a web/owner-probe
   question; Needs research: yes IF the plan insists on real timestamps).
4. **card-runner projection arm**: decide whether cf-169 patches
   `detect.ts` `commentIds` (`x.id ?? x._id`) + re-pins
   `card-runner-detect.test.ts`, or hands it to the owner/reconciler ticket.
   Leaving it untouched is safe-ish (stable garbage strings) but the test pin
   at :624 still reddens on fixture updates — recommend the in-scope patch.
5. **Fail-the-call vs bounded for the comments read** (§3/§4 t5 family).
6. **Priority source re-wording** in the boards skill (§10) — a rulesync
   source+generated pair, one commit.
7. cf-165 overlap/merge order (§6): rebase-onto-whichever-lands-first and
   re-run all batteries post-rebase; `cf96-deploy/surface.sh` stays red at
   base until cf-165's C02 lands — attribute, never fix here.

## Commands (probes this scout ran)

```bash
python3 -m py_compile containers/wekan-mcp/wekan_mcp/server.py containers/wekan-mcp/wekan_mcp/wekan.py  # PASS
python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py  # 20 21 41
bash tests/wekan-mcp/card-details.sh        # PASS 5 ok
bash tests/wekan-mcp/tools.sh               # PASS 10 ok
bash tests/wekan-mcp/skill-surface.sh       # PASS 8 ok
bash tests/wekan-mcp/slug-stack.sh          # PASS 5 ok
bash tests/cf96-deploy/surface.sh           # RED at base (t3 runbook 39-vs-41, cf-165 C02-owned)
git branch -a; git worktree list; git log --grep AD-165; git merge-base --is-ancestor 5c5a036a0 HEAD  # NO
# MCP read-only via Code Mode: dev-boards list_boards / get_card_details / list_comments
# + session catalog census (39 tools; no list_card_activities, no whoami)
```
