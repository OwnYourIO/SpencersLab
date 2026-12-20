# EXPLORE — ad-376-feat-mcp-board-coord-batch

Multi-scout shared file (pipeline-conventions EXPLORE.md contract): one section per
scout, each scout appends only its own named section.

## Scout A — wekan-mcp custom-field verb surface (AD-376)

Scout date 2026-12-19, worktree
`/home/coder/SpencersLab/.agents/worktrees/ad-376-feat-mcp-board-coord-batch`,
base `3b6d080d`. All line numbers from this checkout; upstream facts fetched from
`github.com/wekan/wekan` at tag `v12.99` AND `main` (both cited per fact).

### 1. Source layout and registration pattern

- `containers/wekan-mcp/wekan_mcp/server.py` (2702 lines) — the whole tool surface.
  Reads register via `@mcp.tool`; writes via `@_write_tool`, defined at server.py
  L102: `_write_tool = (lambda fn: fn) if READ_ONLY else mcp.tool`. `READ_ONLY` is
  the env gate at L56-58 (+ log line L94-95); a write verb under `@_write_tool` is
  auto-hidden on the readonly tier — no per-tier tool list exists.
- Module docstring design principles L7-23: destructive verbs are intentionally
  bounded and docstring-marked; L15-21 names the four exposed destructive ops
  (`remove_rule`, `delete_checklist_item`, `remove_card_dependency`,
  `delete_checklist`) — a new destructive verb extends this enumeration.
- Client `containers/wekan-mcp/wekan_mcp/wekan.py` (228 lines): `WekanClient` with
  `get/post/put/delete` helpers L225-228; raises `WekanError` on 4xx (L208-213) and
  on HTTP-200-embedded `{error, reason}` bodies (L216-221); errors sanitized via
  `_sanitize_error` L39-49. Startup credential validation L84-92 (fail-fast).
- Bounded-destructive verb precedents (the shapes a new verb copies):
  - `delete_checklist` server.py L1385-1415 (AD-193): docstring opens
    `DESTRUCTIVE:`, states the one-object-per-call bound and the no-glob/no-title-
    matching/no-bulk rule, pins the route's refusal behavior, carries the
    `_embedded_error(resp, "delete_checklist")` belt (L1414; belt defined L1593-
    1610 — rejects a 200 answer carrying a single-key `{"error": …}` body, the
    v9.88 low-bound guard), returns `{"deleted": True, "<obj>_id": …}`.
  - `archive_card` / `unarchive_card` L1170-1225 (AD-284): resolve current state
    from a single-object GET, then `raise WekanError` naming BOTH states before
    any write on redundant state (L1190-1191, L1218-1219) — the fail-loud pattern
    the card's scope note invokes; side-effect ledger documented in the docstring.
  - `remove_rule` L1466-1474: short DESTRUCTIVE docstring + `_wekan.delete`.
  - Partial-update precedent: `update_rule` L1443-1463 (None args = unchanged;
    empty body answers `{"updated": False, "reason": …}` instead of raising).
- Registry count today (measured, not recalled): `python3
  tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py`
  → `22 25 47` (22 reads, 25 writes). Every new verb moves this and the count
  claims in four docs (see §6).

### 2. Existing custom-field tools (server.py)

- `list_custom_fields` L605-616: `GET /api/boards/{b}/custom-fields`, projected to
  `{id, name, type}` (board list route returns only these three — v9.99 fact in
  the docstring).
- `get_custom_field` L619-639: `GET /api/boards/{b}/custom-fields/{id}`, returns
  `{id, name, type, settings, show_on_card, automatically_on_card, always_on_card}`;
  docstring L623-624 records `type` vocabulary and `settings.dropdownItems` as the
  dropdown-option home; `always_on_card` documented read-only through this server.
- `create_custom_field` L1477-1517: `POST /api/boards/{b}/custom-fields` with body
  keys `name,type,settings,showOnCard,automaticallyOnCard,showLabelOnMiniCard,
  showSumAtTopOfList,authorId` (authorId = `_wekan.user_id`, L1514). Two load-
  bearing facts in the docstring L1488-1503: settings is stored VERBATIM (never
  the json.dumps string form), and REST create ignores `alwaysOnCard` + does not
  backfill existing cards.
- `set_card_custom_field` L1520-1571: upsert — reads the card, then POSTs the
  dedicated value route `/api/boards/{b}/lists/{l}/cards/{c}/customFields/{cf}`
  when attached, else PUTs the whole `customFields` array (L1555-1565); dropdown
  values are option IDs (L1544-1547).
- Collection-shape knowledge the server carries: dropdown options are OBJECTS
  `{_id, name}` (not bare strings — bare-string create is refused
  `ValidationError … settings.dropdownItems.0` → HTTP 500, measured live on the
  pinned instance 2026-12-14, cf-259 C02, pinned at upstream
  `server/models/customFields.js:137`; call-shapes.md L94). Option ids are
  CALLER-MINTED because create stores items verbatim (cf-259 C02) — the reason
  "replace options preserving ids" matters: stored card values ARE option ids.
- `scripts/provision-board.py` is the options data home: `CUSTOM_FIELD_SPEC` L268
  (Difficulty/Effort:×9/Interactive/Parallel Sessions dropdowns + PRs text),
  `dropdown_items()` L478-490 mints ids with the `OPTION_ID_PREFIX<letter><index>`
  grammar (`cf259a0`… under the AD-296 roster). Its `custom_field_drift()`
  docstring L496-506 states the gap verbatim: "Option lists are final at creation
  through the sanctioned surface (`dev-boards` registers no field update or delete
  verb), so the second shape is HUMAN-EXECUTED" — the option-drift report is the
  surface AD-376 makes agent-executable.

### 3. Raw-REST ground for rename / options-replace / delete

Upstream route home: `server/models/customFields.js` (WebApp.handlers; NOT
`models/customFields.js`, which is the schema/hooks file). All eight routes exist
at BOTH tag `v12.99` (the deployed server — chart pin `12.99.0` at
`services/home/prod/Chart.yaml` L39-45) and `main`. Semantics that differ
between the two, all verified by fetching both tags:

- **Field rename / partial update** — `PUT /api/boards/:b/custom-fields/:id`.
  v12.99: per-key `$set` for each present body key among
  `name,type,settings,showOnCard,automaticallyOnCard,alwaysOnCard,
  showLabelOnMiniCard,showSumAtTopOfList`; NO 404 guard — a missing/wrong-board
  field answers **200 `{_id}` having updated nothing**. main adds a pre-404 guard
  and validates the whole body into one atomic `$set`. Rename = body `{"name": …}`
  (upstream e2e `tests/playwright/specs/rest-custom-field-update.e2e.js`: full
  body persists together; invalid `settings`/`type` → 500 with the definition
  unchanged; card values survive a rename untouched).
- **Field delete** — `DELETE` same path. v12.99: `CustomFields.removeAsync`, NO
  404 guard (repeat delete answers 200). The `CustomFields.before.remove` hook
  (identical at v12.99 and main) writes a `deleteCustomField` activity, removes
  the field's activities, and **`$pull`s the field entry from EVERY card on the
  board** — so a field delete REMOVES stored card values, it does not orphan them.
  This CORRECTS the card's scope-note line 19 ("leaves stored card values
  orphaned"): upstream ground says the opposite; the plan should record the
  cascade, and the docstring ledger should state it.
- **Dropdown item rename** — `PUT …/custom-fields/:id/dropdown-items/:itemId`,
  body `{"name": …}`. v12.99: positional `$` match on `_id` replacing the WHOLE
  item object with `{_id, name}` (extra item keys would be dropped — harmless for
  this board's `{_id, name}`-only options); NO 404 guard (missing item → 200
  no-op); card selections unchanged because option ids persist (e2e
  `rest-dropdown-item-update.e2e.js`). main switched to index-match `$set` of
  `.name` only + a 404 guard.
- **Dropdown item delete** — `DELETE …/dropdown-items/:itemId`. v12.99: `$pull`,
  NO 404 guard, answers 200 `{_id: fieldId}`. It does NOT clean card values that
  reference the removed option id — THOSE become orphaned values on cards
  (no cleanup route exists on either tag).
- **Dropdown item add** — `POST …/dropdown-items`, body `{"items": [names]}`:
  appends string names as `{_id: Random.id(6), name}` — server-minted ids, and
  non-string entries are silently filtered (both tags). This is the ONLY route
  that mints ids; the field-level create path stores caller objects verbatim.
- Authorization: every write route runs
  `Authentication.checkBoardWriteAccess` — an ordinary board writer may rename,
  re-option and delete (upstream e2e
  `rest-custom-field-delete.e2e.js`: non-member 401/403, board member 200).
- **The load-bearing gotcha for the verb design**: on the DEPLOYED v12.99 server
  every one of these write routes answers 200-no-op for a nonexistent id. The
  house fail-loud pattern therefore requires each new verb to pre-read the field
  (and for options verbs, the option) via `get_custom_field` and raise
  `WekanError` itself on absent/redundant state — exactly the `archive_card`
  shape (§1) — not to trust a server-side refusal.
- Skill reference: `skills/wekan-api/references/rest-api-overview.md` L448-452
  lists `GET/PUT/DELETE /api/boards/:boardId/custom-fields/:id` and points at
  `models/customFields.js` for dropdown-item endpoints (imprecise — the routes
  live in `server/models/customFields.js`; worth a doc correction while in there).
  `skills/wekan-api/references/wekan-mcp-ops.md` "Custom fields in practice"
  (~L157-167) carries the create/upsert learnings a new verb's docstring should
  stay consistent with.

### 4. Test harness for wekan-mcp

- `tests/wekan-mcp/` — bash static + offline-exec batteries; NO server start, NO
  network, NO pytest (README L1-12); each suite takes check ids
  (`bash tests/wekan-mcp/delete-checklist.sh t2 t3`); `WEKAN_SERVER=<path>`
  re-points every arm at a scratch tree (non-vacuity probe). Live `tools/list`
  readbacks stay OWNER-owned (deployed-build lag law).
- `tests/wekan-mcp/registry-parity.py` is the single count reader (modes
  `counts`/`claims`/`rows`); a new verb moves 22/25/47 and every doc claim, and
  the count arms re-pin in the same commit (README L14-33; AD-284's un-re-pinned
  drift reddened three arms — the README records it).
- The two precedent suites to copy: `tests/wekan-mcp/delete-checklist.sh` (AD-193)
  and `tests/wekan-mcp/archive-card.sh` (AD-284). Shape (archive-card.sh header
  L1-50): t1 registry arms (`@_write_tool` only + READ_ONLY gate + sanctioned
  count arithmetic), t2 route legs / body shape proven by OFFLINE EXEC WITH A
  STUB CLIENT, t3 belt (`_embedded_error` + WekanError propagation), t4/t5
  redundant-state + docstring-ledger arms pinned as PROPERTIES (cf-168 lesson:
  never pin camelCase tokens — `skill-surface.sh` t7 bans them under
  `skills/wekan-mcp/`), t6 doc/count parity over README/SKILL/call-shapes/
  wekan-api (the file list is archive-card.sh L44-50), t7 red controls against a
  compliant synthetic fixture. Designed-red windows are sanctioned (cf-68
  precedent, README L52-74).
- Docs the parity suites read (from archive-card.sh L44-50 + README L28-33):
  `containers/wekan-mcp/README.md`, `skills/wekan-mcp/SKILL.md`,
  `skills/wekan-mcp/references/call-shapes.md`, `skills/wekan-api/SKILL.md`,
  plus `tests/cf96-deploy/surface.sh` t3.

### 5. Deploy-chain facts

- Image pin `ghcr.io/ownyourio/wekan-mcp:v162` at THREE lines:
  `services/dev/prod/values.yaml:490` (boards), `services/gpu/prod/values.yaml:1500`
  (wekan-readonly) and `:1537` (wekan-admin). Renovate's docker manager tracks the
  `:v<run>` bumps (values comment at gpu L1495-1497; the "Pinned to :v60" comment
  there is stale history — the literal is v162).
- Build detection: per-object git-tag ledger; newest ledger tag today is
  `containers/wekan-mcp/2026.12.8` (`git tag -l 'containers/wekan-mcp/*'`),
  resolved by `scripts/forgejo-tag-state.sh` in `.forgejo/workflows/build-containers.yaml`
  (AGENTS.md "Hard rules" — a directory lagging its own ledger IS changed; CI-
  primary since no docker daemon exists in sessions).
- Deployed WeKan server is chart `12.99.0` (`services/home/prod/Chart.yaml`
  L39-45) = upstream v12.99 — the tag every §3 fact was checked against.
- Chain (card line 20, corroborated by wekan-mcp SKILL.md): source merge →
  build-containers calendar fan → Renovate re-pin `:v162` → human merge → ArgoCD
  sync → MCPServer env entry; until it lands, restructures fall back to the
  owner UI pass. The MCP servers themselves are ToolHive MCPServer entries in the
  hivetools wiring (secrets at `services/{dev,gpu}/prod/templates/secret-wekan-mcp.yaml`).

### 6. Doc surfaces a new verb must extend

- `containers/wekan-mcp/README.md`: header counts + destructive inventory (L21,
  L27), tool table rows (custom-field rows L133-134 read side, L151-152 write
  side; destructive rows L146-147), destructive-ops list L172.
- `skills/wekan-mcp/SKILL.md`: evidence-posture header, "Servers and tiers"
  counts (47-tool claims), the writes enumeration paragraph (archive/
  delete_checklist precedent sentences), and the final "Pointers" section's
  bounded-destructive list ("the destructive ops that ARE exposed stay bounded
  to one object each — … every one docstring-marked").
- `skills/wekan-mcp/references/call-shapes.md`: Write-tools table (section at
  L75; custom-field rows L94-95), and check "Surface deliberately absent" (L105)
  — field update/delete is no longer absent once these land.
- `skills/wekan-api/SKILL.md`: the write-tool enumeration and the raw-REST-
  fallback list (parity suite reads it — archive-card.sh t6).
- `skills/wekan-api/references/wekan-mcp-ops.md` + `rest-api-overview.md`:
  custom-field sections (§3 corrections: route home file, v12.99 no-404 posture).
- `scripts/provision-board.py` L496-506 docstring: the "no field update or delete
  verb / HUMAN-EXECUTED" statement goes stale when the verbs land (comment-only
  touch; the engine itself is owner-facing and unchanged by this ticket).
- server.py module docstring L15-21 destructive enumeration.

## Scout B — provision spec + field-name docs sweep (AD-377/378)

Scout: agent-explore, 2026-12-19. Ask: ground the board-field restructure (Difficulty→`Model Map` with Default/Easy/Hard/Fast; nine `Effort: <role>`→`Model: <role>`; live `Coord`+`Variant` into spec; retired `Provider` dropdown removal; `Parallel sessions` vs `Parallel Sessions` naming). Read-only repo reads + one read-only dev-boards probe; nothing mutated.

### 1. scripts/provision-board.py — CUSTOM_FIELD_SPEC exact shape

- `CUSTOM_FIELD_SPEC` — **lines 268–289**, 12 entries in apply order:
  1. `Difficulty` (dropdown) options `["Default","Easy","Hard","Small","Medium","Large"]` (line 272).
  2–10. Nine `Effort: <role>` cells generated at lines 274–277 from `EFFORT_ROLES` (lines 231–241: `coord, explore, research, plan, test, code, review-chunk, review-full, deploy` — `dev` deliberately unaddressable, reached via `code`), each carrying `EFFORT_OPTIONS` (lines 242–255: `Default, Easy, Hard, Low, High, Urgent, Interactive, Skip, Medium` — `Medium` APPENDED never inserted, AD-296 C04 comment lines 251–254: insertion would shift every later option-id index).
  11. `Interactive` (dropdown) `["Real Time","Async","None"]` (lines 278–282).
  12. `Parallel Sessions` (dropdown) `["1","2","4","6","8"]` (line 283) — strings, consumers coerce (comment lines 229–230).
  13. `PRs` (text, `options: []`) (line 288) — no dropdownItems, mints no ids.
- Option-id mint: `OPTION_ID_PREFIX = "cf259"` (line 303); grammar `cf259<letter><index>`, letter = field POSITION (a=Difficulty … l=Parallel Sessions, m=PRs; `Provider`'s freed letter noted lines 262–267); mint code `dropdown_items()` lines 478–490 (fails loud past field #26).
- `Provider` dropdown: **deleted from the roster** (dated-retirement comment lines 256–260, AD-296 C04 owner Q7/Q9 2026-12-17) — per-card routing rides `Provider:` LABELS (`PROVIDER_LABELS`, untouched). The `slug`/`Priority` pair was never in the spec; their removal is an owner-applied board leg.
- `CHECKLIST_SPEC` coupling: separate constant, **lines 156–197** (Services/Type/Model(s)/Lifecycle/Human in the Loop) over list literals `LIFECYCLE_ITEMS`/`HITL_ITEMS` (lines ~130–155 — HITL roster AD-309 C02: `Research, Planning, Final Review, Deployment`); checklist drift is its own function (lines 440–456) and custom-field drift its own (`custom_field_drift`, lines 493–551). The literals-stay-literals law (lines 153–154) exists because `scripts/board-checklist-backfill.py` resolves `CHECKLIST_SPEC` via AST (`module.CHECKLIST_SPEC`, backfill line 75) and only list literals survive. Any spec edit must keep both constants' shapes import-safe.
- Drift semantics that matter for the restructure (`custom_field_drift` docstring, lines 494–507): absent field → create; present dropdown whose stored texts differ → `custom_field_options_drift`, **HUMAN-EXECUTED, never applicable** — "Option lists are final at creation through the sanctioned surface (`dev-boards` registers no field update or delete verb)". This is exactly the gap AD-377's verbs close. Presence is judged by NAME **case-insensitively** (lines 504–506) — the `Parallel sessions`/`Parallel Sessions` case-drift earns no create.
- Prose/data coupling gate: `tests/wekan-board-provision/surface.sh` **f8** (line 1149: "engine spec == skill bullet, option lists per field"; SPEC table assembled line 780) reddens when `skills/wekan-board-provision/SKILL.md`'s inline roster bullet diverges from the data; f1 control line 875. A rename must touch BOTH the spec and that bullet in one change.

### 2. Live board field ids (dev-boards probe, board `TNQJ2BrXenZovngTS`, 2026-12-19)

`list_custom_fields` → **17 fields**; `get_custom_field` on four:

| Field | Live id | Live type/options | Spec status |
|---|---|---|---|
| Difficulty | `jET57ce259kTBLZYs` ✓ (matches batch context) | dropdown `cf259a0..a5` = Default/Easy/Hard/Small/Medium/Large | IN spec, options match spec exactly |
| Effort: coord (sample) | `r3QuyJ3BT9utTPLtJ` | dropdown `cf259b0..b7` = Default/Easy/Hard/Low/High/Urgent/Interactive/Skip — **8 options, NO `Medium`** | spec carries appended `Medium` (9th) — **drift confirmed** |
| Coord | `TJqSSy8QyNxbB4k5Q` ✓ | dropdown, NON-cf259 ids: `coord-board-pr`="Board PR", `coord-local`="Local", `coord-dep-mgr`="Dep Mgr" | **NOT in spec** (created outside the engine) |
| Variant | `okb6HMDKNJkqdY3Bc` ✓ | **text** field | **NOT in spec** |
| Provider | `gH27Gc2pGB5tRXYbZ` ✓ | dropdown | **spec-deleted but LIVE** (owner-removal leg owed) |
| Parallel sessions | `Lbm8reGeh67wsvwM4` | dropdown 1/2/4/6/8 | spec names it `Parallel Sessions` — **live name is lowercase "s"**; engine's case-insensitive presence match absorbs it, CARD.yaml:41 records the live spelling |

- Provenance of the two known ids: `.agents/plans/2026/2026-12-cf-259-feat-drop-down-support/APPLY-LOG.md:80` (Difficulty) and `:84` (Provider); the same log records `update_custom_field`/`delete_custom_field` as **absent** at apply time — the reason the Medium append and the Provider removal never landed.
- The `Medium`-append drift is fixture-encoded: `tests/wekan-board-provision/fixtures/ai-dev-schema3-matching.json:4` (zero-action ideal state carries `Medium` on all nine Effort cells — designed red against the then-unlanded apply) and `apply-readback.sh:258–261` (9-option effort list). `ai-dev-schema3-option-drift.json:4` encodes a Difficulty-without-Medium single-drift case.
- `slug` and `Priority` are gone from live (owner applied); live = Sessions, Difficulty, 9×Effort, Interactive, Parallel sessions, Provider, PRs, Coord, Variant.
- New-target note: `Model Map` options Default/Easy/Hard/**Fast** drop `Small/Medium/Large` and add `Fast` — a full replace-options operation (AD-377 verb), and `Fast` has no row in pipeline-models' Difficulty collapse table yet (§4 below); the lane-word vocabulary is `pipeline-models`-owned.

### 3. Complete docs-sweep file list (field names `Difficulty` / `Effort:` / `Provider` dropdown / `Parallel sessions`)

Sources to edit (`.rulesync/` + `skills/`); `.opencode/skills/`, `.opencode/agents/`, `.opencode/commands/` and `AGENTS.md` are rulesync-generated mirrors — regenerate, never hand-edit:

**Skills:**
- `.rulesync/skills/boards/SKILL.md` — L16 (fourteen-field roster bullet naming `Difficulty` + nine `Effort: <role>` + `Parallel Sessions`; AD-308 stamp sentence), L192 + L195 + L480 (provider chain — LABEL-only, dropdown FIELD retired), L228 (renovate sweep stamp leg), L250 (spawn contract: `Difficulty` whole-run lock), L495, L728, L730 (follow-up stamp leg), L781; frontmatter description names the roster too.
- `.rulesync/skills/pipeline-models/SKILL.md` — L231, L239, L242–246 (Difficulty collapse table), L269 (Effort-cell resolution law + `Medium` append note), L273 (Difficulty-wins + Large>Provider precedence), L277, L284, L290; Provider bullets L240, L243.
- `.rulesync/skills/pipeline-kickoff/SKILL.md` — L47 (Stage map `Effort` `Skip` cells), intake field mentions.
- `.rulesync/skills/pipeline-role-coord/SKILL.md` — L47 (stage gate), Effort mentions.
- `.rulesync/skills/pipeline-role-dependency/SKILL.md` — L21 (renovate sweep / AD-308 stamp citation).
- `skills/wekan-mcp/SKILL.md` — L292–294 (`Priority`/`Provider` dropdown FIELD retirement; `Difficulty` + `Effort: <role>` inheritance; option-id storage).
- `skills/wekan-board-provision/SKILL.md` — L3 description (twelve-dropdown roster), L39–41 (`Provider:` LABELS — labels, not the dropdown), L101–110 (roster bullet with INLINE option lists — the f8 parity target), L195.

**Subagents (`.rulesync/subagents/`; mirrors in `.opencode/agents/`):**
- `agent-board-coord-pr.md` — L383 (AD-308 C02 catch-up comment), L617 (card-driven kickoff: `Difficulty` + nine `Effort: <role>` cells).
- `agent-board-coord-local.md` — L372, L588 (twin of the above).
- `agent-board.md` — L138 (intake field mentions).
- `agent-coord-pr.md` L383 / `agent-coord-local.md` L372 (AD-308 C02 catch-up comments — non-board twins).

**Commands (`.rulesync/commands/`; mirrors in `.opencode/commands/`):**
- `pipeline-boards.md` L16, `pipeline-boards-pr.md` L16 (intake roster paragraphs), `wekan-board-provision.md` L4 (description).

**Rules:**
- `.rulesync/rules/overview.md` — L355, L390 (`Parallel Sessions` ceiling), L518–521 (Provider label routing). No `Difficulty`/`Effort:` cell names here; the AGENTS.md mirror follows.

**Engine + tests:**
- `scripts/provision-board.py` — the data home (§1). No `.md` files exist under `scripts/` (the ask's "scripts/*.md" has no referent; the script's own comments carry the roster prose).
- `tests/wekan-board-provision/surface.sh` (14 Difficulty hits; f8 parity L1149), `tests/pipeline-models/surface.sh` (L973, L1001, L3225–3311 — incl. a teeth check that prose never pastes the Difficulty option list), `tests/ad308-fine-tune/surface.sh` (6 hits), `tests/wekan-board-provision/apply-readback.sh` (L258–261), `tests/agent-board-coord/rulesync-surface.sh` (5 hits), fixtures `ai-dev-schema3-matching.json` / `ai-dev-schema3-option-drift.json`.

### 4. AD-308 stamp wording (`Difficulty` = `Easy`)

The creation-defaults stamp "`Interactive` = `None` + `Difficulty` = `Easy`" lives at:
- `.rulesync/skills/boards/SKILL.md:16` — the normative sentence ("Dated 2026-12-18 (AD-308, owner directive): cards an agent CREATES for update processing … carry the creation defaults … never a mutation of an existing card's fields").
- `.rulesync/skills/boards/SKILL.md:228` — renovate-sweep stamp leg (option ids resolved live by name, never hardcoded; per-leg probe+degrade).
- `.rulesync/skills/boards/SKILL.md:730` — follow-up-card Mechanics stamp leg (same wording, cited).
- `.rulesync/skills/pipeline-role-dependency/SKILL.md:21` — citation of the sweep.
- Tests: `tests/ad308-fine-tune/surface.sh` (6 Difficulty hits).
- Distinct AD-308 clause (C02 catch-up tail, not the stamp): `agent-board-coord-pr.md:383`, `agent-board-coord-local.md:372`, `agent-coord-pr.md:383`, `agent-coord-local.md:372`.
A `Difficulty`→`Model Map` rename must update all stamp sites plus the ad308 test, keeping the "creation carries defaults, never mutation" law intact.

### 5. Home for the new board-routing-semantics skill (AD-378) + MUST-load joins

- **Layout precedent:** hidden contract skills live as `.rulesync/skills/<name>/SKILL.md` (rulesync `skills` feature ON in `rulesync.jsonc`, target `opencode` → generated to `.opencode/skills/<name>/`; commit source + generated together, `rulesync generate --check` gates). Two naming families exist: `boards` (board doctrine, no prefix) and `pipeline-*` (role/workflow contracts). A board-routing-semantics skill is board doctrine about field semantics — the `boards` sibling precedent (unprefixed, or `pipeline-board-routing` if composed as a hidden contract) both fit; `agents-sync` owns the layout decision. No permission row needed: all three target agents carry `skill * allow`.
- **MUST-load lists it must join** (line-anchored):
  - `.rulesync/subagents/agent-board-coord-pr.md` — Skills section L574–585 (current list: /agents-sync, /executing-plans, /opencode, /pipeline-conventions, /pipeline-kickoff, /pipeline-models, /pipeline-gates, /pipeline-role-coord, /pipeline-push-pr, /boards).
  - `.rulesync/subagents/agent-board-coord-local.md` — L548–558 (same minus /pipeline-push-pr). Twin law: the pair moves the shared row in one commit.
  - `.rulesync/subagents/agent-card-reconcile.md` — L169–173 (/wekan-mcp, /boards, /opencode).
- If the skill becomes a named repo surface, AGENTS.md's "Keep these lists current" rule (via `.rulesync/rules/overview.md`) is the mirror path.

### Gotchas for the restructure

- Option ids are the storage truth: a rename/replace must preserve existing option ids where cards store answers (cf-259 C02; stored values are ids, boards SKILL.md L16) — `Fast` as a NEW option needs a fresh id; dropping Small/Medium/Large orphans any stored answers on those options (document the consequence, per AD-376's own scope note). Scout A's §3 corrects the orphan claim for FIELD delete (the before-remove hook `$pull`s card entries) — option-level delete is the one that orphans (Scout A §3, dropdown item delete leg).
- The `Medium` append drift means live effort cells and spec disagree TODAY; a replace-options apply via the new verbs would reconcile them — sequence the spec edit and the board apply so the f8 parity test and the drift report don't fight mid-flight.
- `Coord`/`Variant` have NO repo provenance (no plan folder, skill, or script mentions them — grep-verified); they were created board-side outside the engine (non-cf259 ids, Variant as text). Adding them to `CUSTOM_FIELD_SPEC` needs a deliberate type/option decision (Variant is text live — spec's text entry shape at L288 is the precedent) and letter-position accounting for the mint grammar.
- Live name `Parallel sessions` vs spec `Parallel Sessions`: a rename verb should pick one canonical spelling; the engine tolerates case-drift, prose does not.
## Scout C — agent-definition machinery (AD-379/380/383)

Scout: `agent-explore`, read-only. All line numbers anchored on this worktree's checkout (`.rulesync/` sources; `.opencode/` generated mirrors cited where they carry the same text).

### AD-379 — new `agent-dep-coord` coord variant

**1. `.rulesync/subagents/agent-dep-mgr.md` current shape (485 lines).**
- Frontmatter: `targets: ['*']`, `mode: all`, color `#10b981` (:2-8). Edit block: `edit *` allow (:10-12) → test-path denies (:13-21) → `.agents/plans/*/*` deny (:28-30) → context allows/asks (`.rulesync/**` ask :37-39, `skills/**`/`.rulesync/rules/**`/`.rulesync/skills/**` allows :32-55) → **explicit `edit .rulesync/subagents/**` DENY** (:62-64, the A24-census delta vs agent-deploy's dev-lane grant) → generated-surface denies (:66-77) → `.agents/**` denies + `.agents/notes/**` allow (:85-99).
- Reads: one `read *` allow (:100-102). Skill firewall: `skill *` allow then the eight non-own `pipeline-role-*` denies (:118-146; holds `pipeline-role-dependency` alone). `question` allow (:147-149). `subagent *` deny (:150-152) — never spawns.
- Shell: `shell *` ask baseline + git-read allows (:153-164); Forgejo curl transport `curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*` + `git credential fill*` (:172-177); git add/commit/push allow + force denies + the 63-row canonical never-advance-main floor + main/dev push denies ordered last, `--force-with-lease` allow at :398-399 (:178-405); `ls`/`helm lint`/`helm template` (:406-414).
- MCP: `admin*` deny, `readonly*`/`global*`/`global-renovate*`/`dev*` allow (:415-432); workspace-isolation rows `opencode_worktree_list`/`opencode_worktree_remove`/`opencode_session_move` (:442-450), NO `execute` row (Code Mode falls to global ask — :433-441 comment).
- Body: MUST-load `/pipeline-conventions` `/pipeline-role-dependency` `/dependency-management` (:460-462); contract paragraph :468-474 (AD-352 cite at :468/:470).

**2. Coord-family baseline rows a new coord variant inherits.**
- Prose home: `.rulesync/skills/agents-sync/references/permissions.md:25` (coord-local row — "the canonical commit-only coord block"; `:26` coord-pr; `:27-28` the board pair; `:40` the canonical 63-row git floor row: "ONE byte-identical 63-row … on all seventeen git-carrying sources … Parity is proven … `tests/agent-perms` A25 and `tests/cf197-permissions-audit` t36"). A new git-carrying coord variant becomes the eighteenth floor carrier and must carry the block byte-identical.
- Twin convention: `.rulesync/skills/pipeline-role-coord/SKILL.md:77` — "the coord family is four variants … Any change to a shared row must land on both halves of the pair in the same commit … The dev/deploy family has NO twin pair since AD-296 C03: `agent-dev` and `agent-deploy` ship once each and serve every coord variant" — the solo-ship precedent a pair-less `agent-dep-coord` would follow.
- Live reference implementation: `.rulesync/subagents/agent-coord-local.md` — subagent allow rows `agent-deploy` (:467) and `agent-dep-mgr` (:474); roster bullets :541-542.

**3. Subagent-allow-row pattern (agent-dep-mgr / agent-deploy).** `.rulesync/subagents/agent-board-coord-local.md:463-475`: comment block + `- action: subagent / resource: agent-deploy / effect: allow` (:466-468) then `agent-dep-mgr` (:473-475); the same two rows with the same comments are byte-identical across all four coord sources (agent-coord-pr.md:500, agent-coord-local.md:474, agent-board-coord-local.md:474, agent-board-coord-pr.md:500 — grep-verified), and the roster bullet text travels with them (e.g. agent-board-coord-local.md:576). A new coord variant's roster needs the same frontmatter-row + roster-bullet pairing in one commit.

**4. `Coord: Dep Mgr` / `Pipeline: Dependencies` at card creation — TODAY SET NOWHERE.**
- Grep for `Coord:` and `Pipeline: Dependencies` across `.rulesync/`: zero matches. The label vocabulary exists (`Pipeline:` labels enumerated live off `get_board`, boards SKILL.md:232; step-4b pickup gate) but no creation surface writes a `Coord:` or `Pipeline: Dependencies` label.
- The renovate-sweep creation code path: `.rulesync/skills/boards/SKILL.md:228` (AD-298 sweep paragraph — reconciler creates the card in **Low Priority**; created-card content = title/description carry PR number, branch, link, dep name/versions; **"no labels, no checklists (Creation law, cited)"**; AD-308 stamp `Interactive`=`None`/`Difficulty`=`Easy` via `set_card_custom_field`, option ids resolved live). Preceded by `:226` (reuse-before-creation, AD-351 C02) and followed by `:230` (AD-374 Low Priority consideration pass) and `:728` (Destination exception — sweep cards land in Low Priority, not Inbox). Agent-side mirror: `.rulesync/subagents/agent-card-reconcile.md:186` (reuse-before-create cite-only).
- The ONLY creation-time label write sanctioned anywhere is agent-board's Board-facts carve-out (one `Research` label via `set_card_labels`) — `.rulesync/subagents/agent-board.md:138`. So a sweep-created card carrying `Coord: Dep Mgr`/`Pipeline: Dependencies` would be a NEW behavior at SKILL.md:228 (which today says no labels) — a wording change there, plus the reconcile-side cite in agent-card-reconcile.md if the label law needs an agent-side anchor. (Scout B §2 corroborates from the live-board side: a `Coord` DROPDOWN exists live — id `TJqSSy8QyNxbB4k5Q`, options `coord-board-pr`/`coord-local`/`coord-dep-mgr`, non-cf259 ids, NOT in the engine spec — so the coord-routing signal may ride that field rather than a label; the ticket should say which.)

**5. AD-352 no-commit law wording location.** Single home: `.rulesync/skills/pipeline-conventions/SKILL.md:67` ("**Dep-update no-commit law.** AD-352 … three named agents (the coord family, `agent-deploy`, `agent-dep-mgr`)"). Citing surfaces (each cites the section by name, none restates): `pipeline-role-coord/SKILL.md:73`, `pipeline-role-deploy/SKILL.md:38` + `:51`, `pipeline-role-dependency/SKILL.md:25` + `:87`, `agent-deploy.md:503`, `agent-dep-mgr.md:468` + `:470`, `rules/overview.md:283-285` (→ AGENTS.md). A reconcile wording change anchored to AD-352 cites `pipeline-conventions` "Committers' laws" and would extend the three-named-agents roster only if the owner rules it.

**6. Twin-law constraint for a pair-less coord variant.**
- The pair-delta arms compare specific pairs and do NOT apply to a solo variant: `tests/dispatcher/surface.sh:1357` (body comparison of `agent-board-coord-local.md` vs `-pr`), `tests/cf194/c03-reconcile-grants.sh:96-109` (g4: the board-coord twins' registration rows + one shared block hash), `tests/cf140-intake/surface.sh:283-290` (k5 RETIRED — the alias≡-local law has no subject; "-pr delta law rides agent-perms A12 and cf197 t22").
- The NAME-SET / census arms DO pin the family and must be re-pinned when a fifth coord variant lands: `tests/agent-perms/surface.sh:3547` (A24 ROSTER — "19 lane files"; an unpinned new subagent source is a designed fail: "a new lane writing subagent sources is a grant-surface change"), `tests/cf197-permissions-audit/surface.sh:86` (COORDS four-name set) + `:661` (want_set) + `:736`/`:794` (per-target loops), `tests/cf254-agent-context-tuning/surface.sh:66` (COORD4), `tests/agent-narratives/surface.sh:423` (COORD4), `tests/cf140-retire/surface.sh:222`, `tests/agent-board-coord/rulesync-surface.sh:338-339` (name pin), `scripts/agent-board-coord-gate.sh:73`/`:117`/`:256` (liveness set), `.opencode/plugin/card-runner/core.ts:419` + `compaction.ts:41` (variant rosters), `scripts/session-noop-audit.sh:75`.
- Canonical-floor parity (permissions.md:40): `tests/agent-perms` A25 + `tests/cf197-permissions-audit` t36 compare the 63-row floor per carrier as ordered-subsequence containment — the new source must carry it byte-identical or the suites redden.

### AD-380 — `agent-board-coord-local` → `agent-local-coord` conversion

**1. Every citation of `agent-board-coord-local`.**
- `.rulesync/` sources (15 hits): `subagents/agent-board-coord-local.md:4` (the `name:` itself); `subagents/agent-card-reconcile.md:204`; `subagents/agent-board.md:142`; `rules/overview.md:192,200,365,459,462`; `skills/boards/SKILL.md:209` (fleet table), `:250` (spawn contract — "unless the card or launch explicitly asks for the commit-only `agent-board-coord-local`"), `:275` (Creation roster); `skills/agents-sync/references/permissions.md:30` (reconcile creation-roster cell); `skills/pipeline-role-plan/SKILL.md:56`; `skills/pipeline-role-coord/SKILL.md:77` (twin convention) + `:90` (family table).
- Generated mirrors: `AGENTS.md:198,206,371,465,468`; `.opencode/agents/agent-board-coord-local.md` (whole file, `name:` at :8), `.opencode/agents/agent-card-reconcile.md:163`, `.opencode/agents/agent-board.md:124`; `.opencode/skills/boards/SKILL.md:243,284,309`, `.opencode/skills/pipeline-role-coord/SKILL.md:79,92`, `.opencode/skills/pipeline-role-plan/SKILL.md:57`, `.opencode/skills/agents-sync/references/permissions.md:30`.
- Plugin + scripts: `.opencode/plugin/card-runner/core.ts:419`, `.opencode/plugin/card-runner/compaction.ts:41`; `scripts/agent-board-coord-gate.sh:4,73,117,256`; `scripts/session-noop-audit.sh:75`.
- Rulesync command surfaces: `.rulesync/commands/pipeline-boards.md`, `pipeline-boards-pr.md`, `pipeline-boards-hourly.md` each carry `agent: agent-board-coord-pr` at :6 — NONE references `-local`; `.opencode/commands/` has zero hits (grep-verified); `tests/agent-board-coord/gate.sh:819-822` (t11) actively pins that no SOURCE targets `agent-board-coord-local` anymore (owner directive 2026-12-12 made -pr the default launch). A rename therefore does not touch the command `agent:` operands — only the name-bearing sources above.
- Test files pinning the literal (re-pin surface, non-exhaustive from the repo-wide grep): `tests/agent-perms/surface.sh:235,239,1497,1967,2137,2246,3547`; `tests/agent-board-coord/{rulesync-surface.sh,gate.sh,agents-md.sh}` (many, incl. rulesync-surface.sh:338-339 name pin); `tests/dispatcher/surface.sh:240-242,296,1314,1357`; `tests/cf194/lib.sh:34` + c03/c06; `tests/cf197-permissions-audit/surface.sh:86,661,736,794`; `tests/cf251-pr-endstate:320`; `tests/cf254-agent-context-tuning:66,213`; `tests/cf140-intake:40-42`; `tests/cf140-retire:222`; `tests/cf178-model-routes:567`; `tests/cf179-router-doctrine:59,229-230`; `tests/card-reconcile:614`; `tests/coord-inwork:159-170`; `tests/feat-step10-deploy-watch:49,56`; `tests/handoff:470-474`; `tests/kickoff-branch/{surface.sh:168-169,worktree-route.sh:59,65}`; `tests/board-preload-probe:40-44`; `tests/ad-273:58`; `tests/ad-308-fine-tune:330-335`; `tests/ad-374:230`; `tests/agent-deploy:56-60`; `tests/agent-dep-mgr/ad-347-routing-posture.sh:43-47`; `tests/agent-explore:48,181`; `tests/agent-narratives:158,276,423,873`; `tests/cf106-noop:552`; `tests/multi-repo/{port-lbf:49,port-homeassistant:46,port-brother-ptouch:44,hourly-board-check:121,166,ha-overlay-agents:256,308}`; `tests/noop-marker:602-613`; `tests/provider-loops:193,353`; `tests/seaweedfs-debug:631`; `tests/session-origin:162-163,1726,1758`; `tests/wekan-mcp/board-context.sh:820,857`; `tests/cf178-loops:17`; `tests/opencode/card-runner-{registry,core,compaction,block}.test.ts` (many fixture rows); `tests/services/forgejo-mcp.sh:85,91`. (`.agents/plans/**` history folders also match — dated history, never re-pinned.)

**2. Permission-block shape of `agent-board-coord-local.md` (:1-604 read) — where a worktree-denial row would attach.**
- Baseline: `* * deny` (:10-12); ONE `read *` allow (:17-19) with `*.env`/`*.env.*` denies after (:20-25) — the D12/OQ8 ordering law (comment :13-16); `skill *` allow + eight role denies (:26-52); `question` (:53-55).
- Fleet: eight explicit MCP rows (:56-103 — global six :61-78, `readonly-forgejo*` :90-92, `global-forgejo*` :101-103); `opencode` anchor (:104-106); session shell family (:107-131); script grants (:123-137); `ls`/`pwd` pairs (:143-154).
- Git block: `git *` allow (:174-176) → the 63-row canonical floor (:177-365, includes `git worktree add * main*` deny at :321-326) → 16 exception re-allows (:366-425, includes `git worktree add -b * main*` allow at :420-425) → push tail `git push*`/`git *push*` denies LAST (:426-431). **A worktree-denial row must attach OUTSIDE the floor** (the floor is byte-identical across seventeen sources — permissions.md:40; an in-floor edit breaks A25/t36 parity); the sanctioned attachment points are the exception re-allow area after the floor (:366-425) or the MCP rows.
- MCP worktree surface: `opencode_worktree_list` (:487-489) / `opencode_worktree_remove` (:490-492) allows — marked VESTIGIAL since the step-10 removal sequence retired (comment :484-486); `opencode_session_move` (:493-495), `opencode_session_rename` (:496-498).
- Tail: `subagent *` deny (:432-434) + nine allows (:435-475); `execute` allow (:476-478); `dev-boards*` (:499-501); `pipeline_claim`/`pipeline_release`/`pipeline_status` (:510-518); edit allows STATE/DECISIONS/FRICTION/QUESTIONS (:519-530), `charts/wekan/rules/**` (:534-536), `CARD*.yaml` (:540-542).

### AD-383 — agent-board read grant

**1. `.rulesync/subagents/agent-board.md` current permission block (:9-121).** Master deny `* * deny` (:10-12) → enumerated read allows ONLY: `.agents/plans/**` (:13-15), `.opencode/skills/**` (:16-18), `.agents/skills/**` (:19-21), `skills/**` (:22-24) → `*.env`/`*.env.*` read denies (:25-30) → `skill *` allow + all nine `pipeline-role-*` denies (:31-60) → `question` (:61-63) → `execute` allow (:64-66) → `dev-boards*` (:71-73, the ONLY MCP grant, OQ7) → `pipeline_status` (:79-81) → `shell *` deny (:82-84) + `ls *` (:87-89) + the two AD-351 C03 `opencode api post` rows (:94-99) → `edit *` deny (:100-102) + `charts/wekan/rules/**` allow (:106-108) → `subagent *` deny (:109-111) + `agent-explore`/`agent-research` allows (:116-121).

**2. The exact denied read paths.** `.rulesync/subagents/*.md` and `scripts/provision-board.py` carry NO explicit deny row — they are denied by ABSENCE under the master deny-all (:10-12): the four read allows (:13-24) do not name them, so reads fall through to the baseline deny. (Flat-matcher law: `*` spans `/`, permissions.md:6 — `.rulesync/subagents/*.md` reads as "one segment under `.rulesync/subagents/`", which covers the flat `agent-*.md` sources.) A grant adds read-allow rows INSIDE the read-allow family (:13-24 area); the `*.env` denies must stay after any `read *`-shaped widening (D12/OQ8), though with the enumerated-allow shape here the new rows are order-free against the env denies (disjoint paths).

**3. Dev-context read rules the agents-sync permissions reference describes.** permissions.md:25 (coord-local): "starts from `* * deny`, then ONE `read *` allow directly after it with the `*.env`/`*.env.*` denies riding AFTER that — the D12/OQ8 context-read widening of cf-126 C02, replacing the six enumerated context read rows"; permissions.md:30 (reconcile): "deny-all baseline, then ONE `read *` allow with the `*.env`/`*.env.*` denies AFTER it (D12/OQ8 — the coord family's ordering law, the shape this role ships)". NOTE: the agent-board matrix cell (:29) documents edit/subagent/shell/MCP but NOT its read shape — agent-board ships the narrower ENUMERATED allow (four rows), a shape the reference describes only in the source file; a grant change should state whether agent-board converges on the coord `read *` shape or keeps enumeration (owner call — flagged in open_questions).

**4. Applicable audit-checklist rows (permissions.md:95-101).** Row 1 (:97 — resource-extraction census grep over `agent-*.md`); row 2 (:98 — path-shaped resources confirmed to exist in the layout: `scripts/provision-board.py` exists, engine for `/wekan-board-provision` per AGENTS.md); row 4 (:100 — context-file denies ordered AFTER `edit * allow`, `.rulesync/**` ask before the rules/skills allows — the ordering law a new row must not disturb). Plus the standing law from the 2026-10-26 drift incident (:112): "a permission-block change is only done when its matrix row moved too" — the agent-board matrix cell (:29) is the single-authored home and must move in the same commit.

## Scout D — card-runner + reconcile runtime (AD-381)

Scout: `agent-explore`, read-only. All facts line-anchored on this worktree's checkout.

### 1. card-runner compaction hook (`.opencode/plugin/card-runner/compaction.ts`, 148 lines)

- **Note text / skills-list home.** `HANDOFF_FULL_NOTE` (compaction.ts:64-68) is a static constant string; its re-grounding sentence is: "first make the plan-folder state current (STATE.json), then re-read the plan folder in the read order, **re-load the MUST-load skills**, and continue at the step boundary." The skills are NOT named in the note — a skills-list has no carrier today. Variants: `HANDOFF_FULL_SUMMARY` (compaction.ts:49-54, HEAD + POINTER_BODY) for the summary leg; `HANDOFF_GENERIC_SUMMARY` (:55-59) / `HANDOFF_GENERIC_NOTE` (:69-71) for every non-FULL agent. The agent selects the leg by `HANDOFF_FULL_AGENTS.includes(event.agent)` (:82) against the exact-value roster (:38-44: the four coord names + `agent-card-reconcile`) — so a per-agent skills-list would ride either an extension of the constants or a branch on `event.agent`; `handleCompaction` already has `event.agent` in hand (:82).
- **Keyed instructions note composition.** Key `HANDOFF_ENTRY_KEY = "pipeline-handoff"` (:29); delivery via `env.instructions.entry.put({ sessionID, key, value })` in the verified v2.3.0 `{sessionID, key, value}` shape (:102-103) — the legacy `{key, text}` shape throws on the host (:8-11 comment). Capability-gated: a host without the seam degrades to the summary leg alone (:104-106); a throwing seam costs the note only (:107-111). The seam itself is wired in `mount.ts`: `buildRuntimeEnv` (:143) takes `entryKey` in `MountDeps` (:27,:32) and wraps `ctx.session.instructions.entry.put/remove` at :215/:218; the barrel passes `entryKey: HANDOFF_ENTRY_KEY` at index.ts:266.
- **Summary-leg weave.** `request.text` is rewritten in place, appended after any prior text (:92-97); cardId weaves in from the RUN REGISTRY via `joinRun` (:84-91) — never a leaked null.

### 2. Block-hook + once-mark + prefetch payload (`block-hook.ts` 175 lines, `block-fetch.ts` 275 lines, `core.ts`, `index.ts`)

- **Once-mark (no-TTL).** Module in `core.ts`: `ONCE_DIR = "once"` (:15), mark file `<canonical root>/.pipeline/once/<sessionID>.json` carrying `{ at: epoch-ms }`, **NO TTL** — "a mark of any age still suppresses" (:149-155 comment); `writeOnceMark` (:174, tmp sibling + rename) / `readOnceMark` (:199, tolerant decode; a broken mark reads "no mark"). Hook flow in `block-hook.ts` `createPromptHandler`: agent filter BEFORE any board work (:49-51); canonical-header scan marks-without-injecting as the second belt (:66-69); `seen = once.read(sessionID)`; `if (seen != null) return` (:70-71); **write BEFORE fetch** — a failed/hanging attempt still consumes the mark (:73-77); append-only injection `event.prompt.text = text + "\n\n" + block` (:89). No in-memory fallback — the mark is the ONLY suppression state (:53-59). Barrel wires the mark into the handler at index.ts:328-331 (`once: { write, read }` → `writeOnceMark/readOnceMark`).
- **Scope predicate.** `isBoardCoordAgent` (core.ts:434-438) = EXACT-name `includes` over `BOARD_COORD_AGENTS` (:418-432) = `["agent-board-coord-local", "agent-board-coord-pr", "agent-card-reconcile"]` — **yes, `agent-card-reconcile` falls inside it** (added cf-140 C06, :421-423: "a reconciler tick is board-decision context, so its first prompt may ride the block").
- **Prefetch payload shape.** Constants (core.ts): `MCP_SERVER_KEY = "dev-boards"` (:376), `BOARD_TITLE = "AI-Dev"` (:378), `SWIMLANE_TITLE = "In Process"` (:379), `CANONICAL_HEADER = "Board context (collected"` (:382), `FETCH_TIMEOUT_MS = 8_000` (:385), `DEFAULT_ENABLED = true` (:414). `formatBlock` (block-fetch.ts:17-61) renders header + `board_id`, `swimlane_id`, `lists:` (each with nested `cards:` of `card_number`/`card_id`/`labels`), `custom_fields:`, `labels:`, plus `#`-comment footer (schema's normative home: `skills/wekan-mcp/SKILL.md` "Board context block schema" section, cited at index.ts:65-68). Resolution = six MCP legs (block-fetch.ts:75-152: `list_boards` → `get_board` → `list_swimlanes` → `list_lists` → `list_custom_fields` → `preload_board {board_id, with_checklists:false}` with ONE build-tolerant retry :107-116); transport is MCP-over-HTTP `initialize → notifications/initialized → tools/call` (:237-275); URL discovery from live catalog then project config text (:211-232). Both consumers share one `resolveBlock` seam (index.ts:312-323); reload command `reload-board-context` (block-hook.ts:126-175) never marks on execute (:122-125 comment).

### 3. Loop tick text + reconciler MUST-load list

- **Loop file** `.agents/loops/card-reconcile.md` (46 lines; frontmatter :1-7 `schedule: 0 * * * *`, `enabled: true`, model `gpu-ai/qwen3.8-flash-next-radiance-long-context`, agent `agent-card-reconcile`; owner-approval comment block :9-44 — body edits rotate the loopFingerprint, :41-43). The entire tick text is line 46 — one prose paragraph. It names **only "the boards skill"**: "load the boards skill and run exactly one Reconcile iteration per its Reconcile section". No mention of `/wekan-mcp`, `/opencode` or any MUST-load enumeration.
- **Subagent source** `.rulesync/subagents/agent-card-reconcile.md`. MUST-load block at :165-175: "load them before doing anything else… You MUST load: `/wekan-mcp` / `/boards` / `/opencode`" (:171-173), plus "load further task-relevant skills as you go. `wekan-api` is not in the MUST-load list" (:175). Compaction & fresh-start section :214-218 ("load the MUST-load skills first, make the tracked state current per the hook note" :216). Mirror: `.opencode/agents/agent-card-reconcile.md` (generated; same content shifted — :160 carries the ~1.2 KB cite clause).

### 4. `tests/openchamber-project/` pins on `session.summary.instructions`

- Suite: `tests/openchamber-project/surface.sh` (223 lines), fixture `tests/openchamber-project/default-summary-instructions.txt`. Pins on `.openchamber/project.json`:
  - **P1/P2 key-shape** (:118-125, checker :75-90): file tracked in git, parses, top-level keys EXACTLY `["magicPrompts","version"]`, `version == 1`, `magicPrompts` carries EXACTLY the one dotted key `"session.summary.instructions"` — one wrong entry voids the whole project scope (:81-87).
  - **P3–P6 value law** (:128-133, checker :91-113): value must contain the safety substring `"Do NOT compact or mutate"` (:99-100) and the literal `{{topic_block}}` (:101-102), must END with the verbatim POINTER sentence (:41, :103-104: "When this request carries hook-injected compaction instructions, follow them as the law: produce exactly the pointer summary they specify. The non-destruction rule above always stands."), and must equal **fixture + blank line + pointer byte-true** (:105-107 — `template-drift` reddens any reworded default bullet).
  - **P7** (:137-177): `.opencode/opencode.jsonc` `compaction` block stays knobs-only (`auto/background/buffer/keep`; no instruction-sized strings >40 chars, no unknown keys).
  - **P8** (:185-221): five fabricated-drift fixtures must redden (dropped-safety, unknown-key, malformed-JSON, missing-pointer, template-drift) through the same shipped checkers.
- **Implication for this batch:** any change that touches `.openchamber/project.json` or the fixture's default portion must keep every needle green; compaction-note TEXT changes in the plugin do NOT touch this suite (the POINTER's "hook-injected compaction instructions" wording is generic — it does not name the note's skills-list), so plugin-side note edits stay green against it as long as the note still "specifies" a pointer summary the POINTER sentence can obey.

### 5. Prompt-size ceilings (~1.2 KB / ~3.0 KB) — recorded homes

- **Single authority:** `.rulesync/skills/boards/SKILL.md` Reconcile spawn contract (line 250 in source): flat `{"text": ...}` body, parts-shape fails `Missing key at ["text"]`, body past roughly **1.2 KB of payload fails bare `Expected a valid JSON body`** (caller-side argument truncation); **~1.2 KB per shell command** practical ceiling, longer content rides the Long-form handoff HANDOFF-file route (:312 Route paragraph — "cannot be delivered in one command"); **~3.0 KB PATCH metadata bound** is a separately-named bound (:250). Mirror: `.opencode/skills/boards/SKILL.md` :284/:346.
- **Test pins:** `tests/cf267-spawn-docs/surface.sh` — s3 checks both literals + the unblended separation statement (:225-246), s4/s5 check the 1.2 KB citations in agent-card-reconcile source+mirror (:258-276); `tests/dispatcher/surface.sh` :278-290 pins "~3.0 KB" metadata-bound wording; `tests/agent-narratives/surface.sh` :852-884 pins "~3.0 KB" in the spawn-roster bullet. Any edit to the boards spawn-contract prose must keep these literals in both source AND mirror (`rulesync generate`).
- Related agent-side cites: `.rulesync/subagents/agent-card-reconcile.md` :185 (~3.0 KB PATCH bound), :201 (~1.2 KB cite-only); `.rulesync/skills/pipeline-role-deploy/SKILL.md` :34 (~1.2 KB on the message leg).

### 6. On-demand reference-doc home (repo conventions)

- `.agents/notes/` — "free-form repo notes (SpencersLab-specific extra)" per AGENTS.md; convention is date-prefixed (`2026-12-14-forgejo-runs-on-labels.md`) or topic-named (`ad-297-merge-observability.md`, `radiance-host-tuning.md`); 22 files today. This is the natural home for a standalone on-demand reconcile reference note.
- Skill-owned references ride `skills/<name>/references/` (precedents: `skills/wekan-mcp/references/call-shapes.md`; `skills/wekan-api/references/wekan-mcp-ops.md` — the latter is cited by card-runner block-fetch.ts:65/:174 as the result-shape authority). A doc that is skill-law belongs there, not in notes.
- `.agents/plans/templates/` is boilerplate-only; ticket-folder `HANDOFF*.md` is run-scoped (grant-limited), not a reference-doc home.

### 7. plugin-lanes-ts status of card-runner

- **card-runner IS TypeScript under the plugin-lane contract.** 19 `.ts` files under `.opencode/plugin/card-runner/` (260–884 lines each); local imports carry `.ts` extensions (compaction.ts:26 `from "./core.ts"`), builtins use `node:` prefixes (compaction.ts:25 `node:path`), no `enum`/parameter-properties/decorators (erasable-only; index.ts:99-103 records the R1 F4 contract, index.ts:94-97 the LEAF-IMPORT law, index.ts:153-156 the barrel-first cycle law). Root `package.json` + `tsconfig.opencode.json` present (the npm posture of plugin-lanes-ts); runtime suite `tests/opencode/card-runner-*.test.ts` (13 card-runner suites incl. `card-runner-compaction.test.ts`, `card-runner-block.test.ts`) on `node --test`. Gate: pinned `npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json` — never bare `npx tsc`.
- Compaction test pins relevant to note-text edits: `card-runner-compaction.test.ts` asserts `put.key == "pipeline-handoff"` (:210), `value` field shape (:211), note opens `/compaction just fired/i` (:213) and matches `/successor/i`, `/STATE\.json/`, `/handoff/i` (:214-216); summary leg must match `/omit what has been done/i` (:262). A skills-list addition to `HANDOFF_FULL_NOTE` stays green if those anchors survive; a reword that drops "successor"/"STATE.json"/"handoff" reddens h1.

### Gotchas for the batch

- `HANDOFF_FULL_NOTE`/`HANDOFF_GENERIC_NOTE` are compile-time constants — no seam exists today to pass a per-agent skills-list; the cheapest travel is a new constant branch (agent already known at :82) or extending `HANDOFF_FULL_NOTE` text, both inside compaction.ts, no mount.ts change needed.
- The loop file body is ONE line (line 46) — any tick-text reword is a one-line edit but rotates the loopFingerprint (owner re-approval leg, :41-43) — flag to coord: a tick-text change is owner-touching at deploy time.
- `isBoardCoordAgent` is EXACT-name — widening the roster to a new agent name requires editing `BOARD_COORD_AGENTS` (core.ts:418) AND the mirror comment law ("a retired name in a live injection filter is the stale-present-tense class").
- `.opencode/skills/` and `.opencode/agents/` are rulesync-generated — all prose edits land in `.rulesync/` sources first, then `rulesync generate` (`--check` verifies).
- The boards skill's spawn-contract prose is the ~1.2/3.0 KB single authority with three test suites pinning its literals (cf267-spawn-docs, dispatcher, agent-narratives) — reword risk is high; prefer cite-only additions.
