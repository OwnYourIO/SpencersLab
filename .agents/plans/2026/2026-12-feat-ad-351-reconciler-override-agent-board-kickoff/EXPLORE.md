# EXPLORE.md — AD-351 grounding scout (multi-scout shape: `pipeline-conventions`)

## Scout 1 — AD-351 card surfaces: verify existence, record actual anchors, call drift

Ask: verify the card's grounded surfaces exist and record ACTUAL current locations/anchors; note drift. Read-only scout, 2026-12-18. Every finding below is path + anchor + one-line fact, read directly in this worktree. **Net drift: NONE found** — all nine cited surfaces exist at the cited paths with the cited symbols; details that would make a planner guess wrong are called out inline.

### 1. card-runner plugin: row shape, re-point law, reconcile dispatch, verb schemas, SANCTIONED_STOP_TEXT

- `.opencode/plugin/card-runner/registry.ts:62` — `buildNextRow(env, row, displaced, sessionID, now, cardId)`: row shape is `{cardId, cardNumber, slug, sessionID, location, setId (fresh randomUUID), registeredAt, lastSeenAt, status:"live", at}` plus forensics-only `supersededSessionID/supersededSetId/supersededAt` (+ carried `seeded`) when displaced. The row ALWAYS states the CURRENT occupant; supersession lives in the lineage fields, never a status word (MAJOR-1 repair comment at :63-71).
- `.opencode/plugin/card-runner/registry.ts:99` — `claimRun`: re-point law at :141-152 — a foreign LIVE holder answers `ok:false reason:"already_registered"` NAMING the holder, but the row records the newest registration REGARDLESS (refusing the write = stale "who runs this card", the split-brain class). Own-row paths first: re-claim refreshes (:121-123), dead-row own re-claim is the sanctioned takeover (:113-119). `already_held` (one card per session) at :126-129.
- `.opencode/plugin/card-runner/reconcile.ts:873` — `reconcileAction(env, args, context)`: dispatch is `read | record-awaiting | clear-question | settle-form | rename` (:875-879); unknown action refused BY NAME (:880). The "never a run row, never the board" bound is the comment at :865-872 (write legs mutate plugin-owned `.pipeline` files, one session Form, one session title + worktree branch title — never a run row, never the board).
- `.opencode/plugin/card-runner/reconcile.ts:71` — `SANCTIONED_STOP_TEXT` (module-level const): the stop-cleanly spelling; :749 uses it as `settle-form`'s default message via `shortStr(args?.message) ?? SANCTIONED_STOP_TEXT`. The SECOND spelling (`-pr`-with-PR breach branch) is NOT a plugin constant — it rides `settle-form`'s `message` argument per boards SKILL.md:298.
- Verb schema home: `.opencode/plugin/card-runner/registry.ts:331` `verbDefinitions()` (the FOUR verb schemas + blurbs; `pipeline_reconcile_state` schema at :358-380 with its 12 properties: action, scope, cards, cardId, includeSubagents, sessionID, questionExcerpt, reason, formId, message, interrupt, title) bound by `registry.ts:394` `buildVerbSpecs(env)` (handler map :395-400 → `claimRun/releaseRun/reconcileAction/registryStatus`; uniform `content` JSON string on every verb :406-419). Mounted via `index.ts:406` (`for (const spec of buildVerbSpecs(env)) editor.add(spec)`).
- `rename` action (the session-title route AD-351 will lean on): `reconcile.ts` `renameAction` ends at :862 answering `{ok:true, renamed:true, via, stores, notes}`; stores are `session.title` + `branch.description` (PUT `/api/git/worktrees/title`, never overwriting a user-authored description — :855-857). Full law in the verb blurb at `registry.ts:374` and :379.

### 2. g-pin test suites

- `tests/opencode/card-runner-registry.test.ts` — the g-suite (node --test, `tests/opencode/package.json` is `{"type":"module"}`). Pins relevant here: **g1** (:416-417) row shape/atomic write/bounded life; **g4** (:553-554) claim/already_held/already_registered/release+wake/status; **g5** (:755-760) inventory EXACTLY FOUR `pipeline_*` tools; **g16** (:963-964) reconcile READ leg; **g17** (:1840-1841) reconcile WRITE legs record-awaiting/clear-question/settle-form — the SANCTIONED_STOP_TEXT byte-check against the boards skill is g17's first test (:1919 "byte-equal to the ONE spelling in the boards skill — the test reads the skill document, never a copy", assertion :1934; helper reading `.rulesync/skills/boards/SKILL.md` + references at :926-945); **g18** (:2015-2016) rename leg; **g19** (:2191-2192) doctrine sync (FOUR-verb flip, canonical card-link form); **g10** (:2492-2493) negative lease-vocabulary greps; **g6** (:2229/2269) zombie firewall + pinned stop literal.
- **Drift call-out on "28-row pin baseline"**: that is NOT a card-runner test — it is `tests/cf178-reconcile/surface.sh:68` / K7 arm (:396-463): `agent-card-reconcile`'s PARSED PERMISSION LIST must equal the shipped 28-row baseline in source AND mirror (baseline moves only under an owner ruling; cf-197 Q2 pair + cf-196 + AD-254 + AD-272 rows named in the fail text). A permission-row edit for AD-351 reddens K7 until the baseline is re-pinned in the same commit.
- Stop-text sibling belts outside the g-suite: `tests/cf254-agent-context-tuning/surface.sh:218-221` (s5 — `reconcile.ts` SANCTIONED_STOP_TEXT must be the stored literal on one line, grep for `LEGACY_STOP`); `tests/cf251-pr-endstate/surface.sh:60,322` (X4 — the byte-identical stop text in the coord-side files).
- `tests/agent-perms/surface.sh:3674-3818` — A25 EXISTS: canonical never-advance-main floor parity across all git-carrying carriers; the reconciler and `agent-board` are EXCLUDED from the carrier census (permissions.md:40 — "every source except `agent-board` and `agent-card-reconcile`").

### 3. `.rulesync/subagents/agent-card-reconcile.md`

- Exists. Frontmatter description (:5) carries "never claims a run-registration for itself, never runs a card itself". Permission rows: `pipeline_reconcile_state` (:87) and `pipeline_status` (:90) — the only two `pipeline_*` rows; the never-claims comment at :84-85 ("No pipeline_claim or pipeline_release row: this session never registers a run…") and the body law at :203 (cf-197 Q2: "the only two rows you hold"). Body: :177-179 tick order (`pipeline_status` first), :207 read-verbs law.

### 4. `.rulesync/subagents/agent-board.md`

- Exists. MCP grant: `dev-boards*` ONLY (:67-71, OQ7 note — no admin-global-wekan fallback, no fleet `dev*`). Subagent rows: exactly `agent-explore` (:99) + `agent-research` (:102) — offer-not-decide (:133). **No session-API row today**: the frontmatter carries no `opencode api` / session row of any shape (grep for session/opencode-api in the file hits only body prose); `shell` is deny-all except one `ls *`; `edit` denied outside `charts/wekan/rules/**` (permissions.md:29 confirms the same cell). If AD-351 gives agent-board a session surface, that is a NEW row — nothing exists to amend.

### 5. AGENTS.md rules-source home

- `.rulesync/rules/overview.md` — the `## Agents` section (:133) carries the `agent-board` bullet; the "never launches a coord" sentence lives at :227 ("Not a pipeline coordinator — it never launches a coord, owns no …"). (AGENTS.md root is generated from this file; edit the source.)

### 6. `.rulesync/skills/boards/SKILL.md` sections

- `## Reconcile loop (agent-card-reconcile)` — :198. Sub-anchors: **Stable title (S3)** :240 (title `Agent Card Reconcile Loop`, keeps it; lookup keys on agent name + `metadata.pipelineDispatcher`, never the title); **spawn contract** :246 (pre-spawn re-check, `POST /api/session` shape, `agent-board-coord-pr` default per owner directive 2026-12-14, inherit case omits `model`); **Creation roster and verbs** :271 (exactly `agent-board-coord-local`/`-pr`, TOP-LEVEL, `pipeline_status`+`pipeline_reconcile_state` rows only); reconcile brief :186 (spawn contract, consumed never re-asked).
- **Transport holders line**: :320, inside `## Parallel pipeline loops` (:316) — "Holders: the coord trio (claim/release/status), the reconciler (reconcile_state/status)." (The card cites this as Reconcile-section text; actual home is the Parallel pipeline loops Transport bullet — same wording, adjacent section.)
- `### Awaiting Answers` :292 — breach procedure steps (1)-(6) at :296, both sanctioned stop spellings (:296 stop-cleanly, :298 `-pr`-with-PR second spelling passed via `settle-form` `message`).
- `## Intake assistant and skill packs (agent-board)` — :742; **Creation-time Research flag** :751 (the carve-out, owner directive 2026-12-18, cited-not-restated).
- `## Board facts` — :11; label human-owned posture + the ONE creation-time Research carve-out; **tick-state law**: `### Tick state only` at :67 (under `## Stage map` :30).

### 7. `.rulesync/skills/agents-sync/references/permissions.md`

- Matrix rows exist: `agent-board` at :29, `agent-card-reconcile` at :30 (cells quoted in §2/§4 above); canonical-floor row :40 (excludes both). Dated-append log: `## Drift incidents (history …)` at :103 — entries are dated bold-head bullets (e.g. :119 "**2026-10-29 — the `ls *` ruling …**"); role matrix heading `## Role matrix (who may write what)` at :21.

### 8. rulesync generate output

- `rulesync.jsonc` targets include `subagents` (:27) → `.opencode/agents/`. Both generated twins exist and are current: `.opencode/agents/agent-board.md` (7855 B) and `.opencode/agents/agent-card-reconcile.md` (15455 B), both dated Dec 18 21:58 in this worktree. `.agents/agents` symlinks into the same dir.

### 9. Session-title-keeping precedent

- Authored home: boards SKILL.md :240 (S3 stable-title law, quoted in §6). Loop file `.agents/loops/card-reconcile.md` frontmatter: `name: card-reconcile`, `schedule: 0 * * * *`, `enabled: true`, `model: gpu-ai/qwen3.8-flash-next-radiance-long-context`, `agent: agent-card-reconcile` — NO title field in the frontmatter; the OpenChamber task title is owner-created from this file (body comment: "The owner creates this OpenChamber task from this frontmatter"). The runtime title-keeping mechanism for a run is the reconcile verb's `rename` action (§1) — there is no frontmatter-side title key today.

### Planner gotchas (adjacent facts the card didn't name)

- `settle-form`'s `interrupt:true` only acts on the HTTP-fallback leg; the mounted Form-cancel path never interrupts (verb blurb `registry.ts:373`).
- The reconcile read's `cardLink` is precomputed from plugin config; the plugin default answers `https://wekan.spencerslab.com` when nothing is configured (owner ruling Q14) — SKILL.md:83.
- Any permission-row change must move source `.rulesync/subagents/*`, the generated `.opencode/agents/*` twin AND the pin suites (cf178-reconcile K7 for the reconciler; agent-perms for git carriers) in one commit-set — permissions.md:119 records exactly that lesson.
- g10's negative greps bind lease vocabulary ("occupied/shared/Pipeline:/heartbeat") across every card-runner file, comments included — new comments must not reintroduce those words (registry.ts:21-22).

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-feat-ad-351-reconciler-override-agent-board-kickoff/EXPLORE.md]
commands_run: [ls .agents/plans/2026/2026-12-feat-ad-351… && ls .opencode/plugin/card-runner/ => pass, read/grep passes on all nine cited surfaces => pass]
deviations: none
friction: none
open_questions: none — one wording note for the coord: the card's "Transport holders" quote lives at boards SKILL.md:320 under "Parallel pipeline loops", not inside the Reconcile section; same sentence, adjacent home (EXPLORE.md §6).
next_suggested: planner reads EXPLORE.md §1-§9 as the anchor set; the two permission-sensitive edits (agent-board frontmatter, if AD-351 adds a session row there) must move cf178-reconcile K7 baseline + permissions.md matrix cells + regenerated twins in the same commit.