# EXPLORE — cf-164 feat: `pipeline_reconcile_state` (one-call reconcile read + the missing write legs)

Scout grounding for card **AD-164**, branch `cf-164-feat-reconcile-lean-session-read`, worktree
`/home/coder/.local/share/opencode/worktree/e32e19/cf-164-feat-reconcile-lean-session-read`.
Host: opencode **v2.3.2** (`opencode --version`, `GET /api/info` → `{"version":"2.3.2","pid":200562,"urls":["http://127.0.0.1:49374"]}`),
OpenChamber `@openchamber/web@2.8.0`. Every claim below carries the file:line / command it was read from;
items I could **not** ground are named as such with where I looked.

All paths are repo-relative unless prefixed `/home/coder` or `/home/coder/.nvm` (installed runtimes).

---

## A. `.opencode/plugin/card-runner/` — files, declaration, registration, Code-Mode exposure, cross-process reach

### A.1 The module set (18 files, 11 269 lines) and each one's job

| File | Lines | Job (from its own header) |
|---|---|---|
| `index.ts` | 635 | **The barrel + the sole plugin entry.** The `localIso` formatter (L183-216), the `{id:"local.card-runner", async setup(ctx)}` plugin object (L218-496) holding ALL registrations, the seam object (`export default Object.assign(plugin, {...})`, L500-588) and the pure re-export lines (L590-635). Module map + the four laws (two-process topology, zero-storage-binding, leaf-import, Node erasable-syntax) at L78-153 |
| `core.ts` | 394 | `.pipeline/` filesystem surface: `RUNTIME_DIR=".pipeline"` L14, `resolveRoot` L88-113 (canonical-root chain), `storeFs` L127, `logNote` L134, once-mark L140-225, `readConfig` L235-309, `appendAudit` L320-333, `MCP_SERVER_KEY="dev-boards"` L335, `BOARD_TITLE`/`SWIMLANE_TITLE` L337-338, `FETCH_TIMEOUT_MS=8_000` L344, `BOARD_COORD_AGENTS` L377-388 |
| `block-fetch.ts` | 275 | Board-leg six-leg resolve + raw MCP-over-HTTP transport (see E.1) |
| `block-hook.ts` | 175 | The prompt-hook handler + the board-block reload command |
| `question.ts` | 385 | C08 question record module: `recordQuestionAsk`, `handleFormCreated`, `readQuestionRecord`, `clearQuestionRecord` (see D) |
| `detect.ts` + `detect-classify.ts` + `detect-forward.ts` + `detect-render.ts` | 382+213+193+183 | C12/C22 card-change detection, classification, bounded forward, CARD.yaml render; `detect.ts` owns the ONE atomic `.pipeline/cards/` row write |
| `forge.ts` | 362 | C13 branch→PR lookup + per-tick forge pass (see E.2) |
| `registry-store.ts` | 427 | Durable run registry rows + cutover seed + restart scan + **session-record refresh & dead classification** (see B) |
| `registry.ts` | 383 | The `pipeline_*` verbs (`claimRun`/`releaseRun`/`registryStatus`), `joinRun`, the hash publisher, and **`buildVerbSpecs`** — the tool-declaration home (see A.2) |
| `firewall.ts` | 327 | Zombie firewall guard, wake delivery, event pump, `kickClassifyPass` |
| `clock.ts` | 190 | `elapsedJumpChecked` — the ONE jump-checked elapsed helper (see C) |
| `alerts.ts` | 260 | Dead-run HA push, Timeout board leg, `timeouts.jsonl` + `awaiting-answers.jsonl` writers (see D) |
| `commands.ts` | 89 | `/pipeline-status`, `/pipeline-tick` command specs + `TICK_PROMPT` |
| `compaction.ts` | 147 | Compaction pointer handler + wedge recorder + `HANDOFF_ENTRY_KEY` |
| `mount.ts` | 247 | `buildRuntimeEnv` (the injected seam env) + `startEventPump` + the composed `applyCardTick` |

Discovery is **directory-index-only** (`index.ts` is the plugin; a nested `.ts` is never an entry) — pinned by
`tests/opencode/card-runner-barrel.test.ts:1-15`.

### A.2 How the three existing tools are DECLARED and REGISTERED

**Declaration** — `registry.ts:325-383` `buildVerbSpecs(env)` builds a `definitions` array of
`{name, schema, blurb}` (claim L327-340, release L341-351, status L352-361), then maps each to the host shape:

```
const spec = { name, description: `${blurb} On OpenCode v2.1.4+ plugin tools are reachable ONLY through
  Code Mode: call tools.<name> from inside the execute tool (probe fact, D29) …`,
  inputSchema: d.schema,
  execute: async (args, context) => { … } }          // registry.ts:363-377
return { ...spec, input: spec.inputSchema };         // L381 — dual key on purpose
```

Handler dispatch is a **name ternary** at `registry.ts:371`
(`pipeline_claim` → `claimRun`, `pipeline_release` → `releaseRun`, else `registryStatus`), wrapped in a
never-throw try/catch that returns `{...result, content: JSON.stringify(result)}` (L372-375).
Calling session identity comes from `callingSession(context)` = `context?.session?.id ?? context?.sessionID`
(L33-39) — both host shapes are tolerated.

**Registration** — `index.ts:393-408`, capability-gated:

```
if (typeof ctx?.tool?.transform === "function") {
  await ctx.tool.transform((editor) => { for (const spec of buildVerbSpecs(env)) editor.add(spec); });
} else { log("setup degraded: no ctx.tool.transform — the registration verbs are not registered…"); }
```

**Adding a fourth tool** therefore means: (1) a 4th `definitions` entry + a dispatch arm (or a name→fn map)
in `registry.ts:325-383`; (2) no new `index.ts` registration line (the loop already adds every spec).
Re-pin duties a 4th tool triggers (all are exact pins, not counts):
- `tests/opencode/card-runner-registry.test.ts:699-706` — `assert.deepEqual(names, ["pipeline_claim","pipeline_release","pipeline_status"])` on `seen.toolSpecs.map(s=>s.name).sort()`.
- `…registry.test.ts:982-993` — negative token grep over `pluginSource()` (the whole module set, comments included, L162-169) for retired vocabulary; a new tool name must not collide with that vocabulary.
- Doctrine text homes that literally say **THREE**: `​.rulesync/skills/boards/SKILL.md:224` ("The THREE `pipeline_*` tools…", plus "`pipeline_claim` registers, `pipeline_release` retires, `pipeline_status` reads"), `.rulesync/rules/overview.md:324` and `:431` (AGENTS.md's Pipeline-worker-iterations and the "pipeline_* tools are Code-Mode only" bullets), `index.ts:393` comment ("EXACTLY THREE pipeline_* tools") and `registry.ts:1-7,321-324`.

### A.3 Code-Mode exposure (flat ids)

The plugin specs set **no** `options` block — they ride the host default. The repo's proven fact (and the text
the tool description itself carries, `registry.ts:366`): on v2.1.4+ these tools are reachable **only** inside
`execute`, at flat ids — `tools.pipeline_claim({...})`. This session's live Code-Mode catalog corroborates:
the namespaces `pipeline_claim`, `pipeline_release`, `pipeline_status` each appear as a one-tool namespace and
none appear in the native tool snapshot. A fourth spec added through the same `editor.add` loop inherits the
same exposure; the plan should re-prove the flat-id call form with `search({namespace:"pipeline_reconcile_state"})`
after the change (the `wekan-mcp`/`boards` R-1 duty is exactly this re-prove: `SKILL.md:224`).

### A.4 How the plugin reaches the OpenCode HTTP API and other server processes — the crux of requirement 1

There is **no HTTP client to another opencode process anywhere in the plugin.** The full outbound surface is:

| Reach | Where | What it can see |
|---|---|---|
| `ctx.session.get({sessionID})` → `env.getSession` | `mount.ts:111-117`, consumed `registry-store.ts:64-71` (`getSessionSafe`) | **One session record by id**, db-backed → cross-process truth for a *record* (this is why `refreshAndClassify` can classify a run started by the other process) |
| `ctx.session.form.list({sessionID})` → `env.sessionForms` | `mount.ts:125`, consumed `registry-store.ts:291-316` | Pending Forms of one session (capability-gated; absent → `null` = unknown) |
| `ctx.session.prompt` → `env.sessionPrompt` | `mount.ts:118`, `firewall.ts:104-117` | The release wake |
| `ctx.session.instructions.entry.put/remove` | `mount.ts:155-167` | Compaction note |
| `ctx.event.subscribe({signal})` | `mount.ts:199-247` | Volatile event stream of **this** process |
| `ctx.mcp.list()` + global `fetch` | `mount.ts:38-50`, `block-fetch.ts:237-275` | MCP servers (board, HA) over JSON-RPC |
| `env.fetch` | **never mounted in production** — see I.2 | `forge.ts` only |

**No `ctx.session.list` is used today, but it exists.** The server-plugin contract (docs/build/plugins/server,
`SessionContext` interface) exposes `ctx.session.list({directory, parentID, archived, project, subpath, limit,
cursor})` returning `{data: Session.Info[], cursor:{previous,next}}` — page-at-a-time, cursor remembers the
filters — plus `ctx.session.update({sessionID, title|metadata|permissions|archived})` (rename), `remove`,
`context`, `synthetic`, `prompt`, `interrupt`, `wait`, `compact`, `instructions.entry.*`. The same filters are
documented in the live OpenAPI (`GET /api/session` params `limit, order, search, parentID, archived, directory,
project, subpath, cursor`; verified against `GET /openapi.json` on the running server).

**Session RECORDS are already cross-process** (one shared SQLite db); only the **active/running map is
process-local**: `GET /api/session/active` — `operationId session.active`, description
*"Retrieve foreground Session drains currently owned by this OpenCode process. Sessions absent from the result
are inactive"*, response `{"data": {"^ses": {"type":"running"}}}` (OpenAPI, verified live). That is the API-level
proof of the doctrine line `.rulesync/skills/boards/SKILL.md:172` ("`GET /api/session/active` is PROCESS-LOCAL
(the two opencode servers share one db): absence means 'not running here', never 'idle'").

The two processes on this host (read from `/proc`, read-only):
- PID **800** `opencode serve --hostname 127.0.0.1 --port 4096` — started by the Coder workspace init script; **this is the server OpenChamber is attached to** (`OPENCODE_HOST=http://127.0.0.1:4096 OPENCODE_SKIP_START=true openchamber serve --port 3000 --host 127.0.0.1`, PID 821).
- PID **200562** `opencode.exe` on `127.0.0.1:49374` — the CLI-managed background service (`opencode service status` → that URL; registration file `/home/coder/.local/state/opencode/service.json`, mode `0600`, keys `{id, version, url, pid, password}`).

Concrete mechanisms available for requirement 1's "merged liveness", ranked:

1. **`ctx.session.list()` (+ paging) for records, per-process `active` for the running flag.** Cheapest, sanctioned, no new transport. Records carry `time.busy`/`time.idle`/`outcome` (see A.5) so `busy ⇔ time.busy fresh`, `finished ⇔ time.idle present ∧ outcome present` — exactly the derivation `registry-store.ts:154-186` already implements (`recordTimeUpdated`, `recordTerminal`). The plugin can additionally read **this process's** active set only if a `ctx` surface exists — **none is documented and none is used in the repo** (`grep` over the module set: the only active-map mention is the doctrine comment, not code). Not found: any `ctx.session.active` / `ctx.runtime.active` capability. Looked at: the docs' `SessionContext` interface, `mount.ts`'s mounted seams, the OpenAPI path list.
2. **Shared SQLite db** — `/home/coder/.local/share/opencode/opencode.db` (+ `-wal`, `-shm`; 1.9 GB today). Tables (read-only probe): `session_v2, session_message, session_part, session_inbox, kv, event, event_sequence, project, project_directory, workspace, worktree, instruction_entry, instruction_state, permission, job, blob, migration, …`. `session_v2` columns: `id, project_id, workspace_id, parent_id, fork_session_id, fork_boundary, slug, directory, path, title, version, share_url, summary_*, metadata, cost, tokens_input, tokens_output, tokens_reasoning, tokens_cache_read, tokens_cache_write, revert, permission, agent, model, time_created, time_updated, time_idle, time_viewed, idle_outcome, time_compacting, time_archived, time_suspended, resume_attempts, time_busy` (1 861 rows). Reading it is **technically reachable from the plugin lane with zero new deps**: `node:sqlite` is in Node 26 — verified in this session: `new DatabaseSync(path,{readOnly:true})` opened the live db and returned `session_v2` rows. Caveats the plan must decide on: WAL readers against a live writer, the 1.9 GB file, XDG path resolution, and that no in-repo code reads the db (there is **no precedent** in the repo).
3. **HTTP fan-out to both ports.** Ports are discoverable only from `/home/coder/.local/state/opencode/service.json` (one URL + a `password`) and from the *machine's* init script (the fixed `4096`) — no repo surface carries the second port, and the auth secret would have to be read off disk. Flag as available-but-ugly; prefer 1 (+2 only if the active-map is genuinely required).

Also relevant to 1: the reconciler today does the session walk with `opencode api get /api/session` shell calls
per `.agents/loops/card-reconcile.md:40` and `boards/SKILL.md:170`, and the same section calls the gate script's
hand-rolled tree walk "redundant machinery for new code" — i.e. the skill already wants the tool to own this read.

### A.5 The `Session.Info` record shape (the source of the slim shape's fields)

From the live `/openapi.json`, `components.schemas.Session.Info`:
`id, parentID, fork, projectID, agent, model, cost (Money.USD), tokens (TokenUsage.Info), outcome
(enum "succeeded"|"failed"|"interrupted"), time {created, updated, busy, idle, viewed, archived — created &
updated required}, title, subpath, metadata (free-form object), permissions, revert,
location (Location.PublicRef = {directory})`.
So the ticket's hard-bounded shape maps 1:1 to real fields, and the exclusion list (tokens/cost/`openchamber.*`)
is a **projection the tool must perform**, not something the API hides. Live evidence that `metadata` is exactly
where the reconcile keys live (one row, read-only db probe):
`{"card":"KJERuwGaafRWc6jWT","cardNumber":165,"slug":"cf-165-feat-wekan-mcp-update-card","parent":"ses_…","provider":"Local","variant":"coord-local","openchamber":{"turn":{"endedAt":…,"durationMs":…}}}`.
Note `Session.Info` has **no `cardNumber`/`slug` at top level** — those are `metadata.*`, and the registry row is
the other copy (`registry.ts:69-93`).

---

## B. The registry (`registry-store.ts` rows, `registry.ts` verbs) — row shape, `setId`, dead forensics, liveness, the firewall

- **Row storage**: one JSON file per card at `<canonical root>/.pipeline/runs/<safeName(cardId)>.json`
  (`registry-store.ts:34` `RUNS_DIR="runs"`, path L77, `safeName` L60-62). Write = tmp+rename atomic
  (`writeRunRow` L110-133, returns boolean); read = tolerant decode, corrupt ⇒ `null`, never throws
  (`readRowSync` L73-89); `listRunRows` L91-108 (missing dir = empty registry).
- **Row shape** (`buildNextRow`, `registry.ts:69-93`): `cardId, cardNumber|null, slug, sessionID,
  location (from `getSessionSafe(...).location.directory`, falling back to `env.runtimeDir`), setId
  (fresh `randomUUID()` per registration), registeredAt, lastSeenAt, status:"live", at (localIso)`,
  plus on displacement `supersededSessionID / supersededSetId / supersededAt (+seeded)`. Lazily added by
  `resolveRunFolders` (`registry-store.ts:397-427`): `planFolder` (one readdir per year dir, matched by
  `endsWith(slug)`) and `dumpFile:"CARD.yaml"`. Written by the firewall: `stoppedSets[]`, `firewallStopAt`
  (`firewall.ts:179`). Written by alerts: `alertedAt` (`alerts.ts:248-260`, re-read-then-write to avoid a
  lost-update resurrection). Takeover heal: `registry.ts:110-117` (`setId` fresh, `takeover:true`,
  `deadAt:null`, `stoppedSets:[]`).
- **Liveness today**: derived, never pulsed. `recordTimeUpdated` (L154-162) reads `time.updated ?? time.idle`
  (number or parseable string). `recordTerminal` (L164-186) is a **field-presence disjunction**
  (`outcome != null` ∨ `time.idle != null` ∨ `status ∈ {idle,finished}`). `refreshAndClassify` (L329-395):
  per live row → record → identity bind (`recordIdentityOk` L318-327) → `lastSeen = max(row.lastSeenAt,
  recordTimeUpdated)` → `elapsedJumpChecked(env, lastSeen, {sessionID, corroborated: terminal||active})` →
  `reclaimed = clk.withHeld ? terminal : terminal && stampOk && clk.elapsedMs > RUN_STALE_MS` (L374) →
  **blocked by a pending Form** (`formPending` L291-316, row-1 precedence) → else `status:"dead"` +
  `run_dead` audit. `RUN_STALE_MS = 2 h` (L40, "NOT a lease"), `ENDED_LIFE_MS = 24 h` bounded retirement in
  `scanRegistry` (L43, L253-289). In-process view = `globalThis.__cardRunnerRegistryViews` keyed by
  `env.runtimeDir` (`registryView` L50-54) — a **cache, disk is truth**.
- **Dead-run forensics**: `registryStatus` (`registry.ts:203-213`) returns `{ok, sessionID, self, card,
  runs:[{cardId,sessionID,status,lastSeenAt}], dead:[{cardId,sessionID,setId,deadAt}]}`; audit rows in
  `.pipeline/events.log` (`appendRunAudit`, L135-152) with `ev ∈ {setup, seeded, registered, retired,
  superseded, stale_mapping_cleared, run_dead, firewall_stop, exec_terminal, child_mapped, tick, …}`.
- **Zombie firewall / `RUN SUPERSEDED`**: `firewall.ts:136-189` (`execute.before`, tools `GUARDED_TOOLS =
  ["edit","write","bash"]` L35): child→root inheritance via `.pipeline/children/<session>.json` (L120-134),
  verdict by **identity** against the row's current occupant + `supersededSessionID`, one stop pin per
  `(cardId, blockedSetId)` (`view.stopped` + `row.stoppedSets`), and **one single literal**
  `RUN_SUPERSEDED_STOP` (L44-45) re-thrown on every blocked call; only that literal may reach the host
  (`index.ts:435-446`). Read-side tools are never blocked — a 4th read tool needs no firewall change.
- **Wake**: `wakeOnRelease` (`firewall.ts:73-118`) reads `.pipeline/tracked/*.json`, filters
  `WAKE_AGENTS = ["agent-card-reconcile"]` (L41), prompts through `env.sessionPrompt`; tracking is written in
  `handleEvent` when a `session.created|updated` carries `agent ∈ WAKE_AGENTS` **and**
  `metadata.pipelineDispatcher === true` (L283-288).

Implication for the new tool: **the registry half of the answer is a `listRunRows(env)` call plus the row
fields already present** (`sessionID`, `at`, `status`, `slug`, `cardNumber`, `planFolder`, `location`), and the
`{holder, at, state}` the ticket asks for is `row.sessionID / row.at / row.status`.

---

## C. The clock helper — exact signature and how the new tool must use it

```
export async function elapsedJumpChecked(env: any, sinceWallMs: number, ctx?: any): Promise<{
  elapsedMs: number;
  direction: "clean" | "forward" | "backward" | "restart-gap";
  jumped: boolean; needsCorroboration: boolean; withHeld: boolean;
  mode: "seam-pair" | "live" | "synthetic";
}>
```
`clock.ts:112-190`. `ctx = {sessionID?, corroborated?}` where `corroborated` is a boolean **or a throw-safe
provider**; if absent it falls back to `env.getSession(sessionID) != null` (L132-138). Never throws; a failing
corroborator reads "not corroborated" (L124-130). Rules the tool must obey (L12-34 header + L159-189):
`elapsedMs` is **advisory — read `withHeld` before acting**; a detected jump or an unconfirmed restart-gap
**withholds** the arithmetic (with a `clock_jump_detected` audit row + a loud log line, awaited before return);
evidence-backed verdicts proceed under a dirty clock; the synthetic mode exists only for injected `env.now`
seams. Tolerance `DEFAULT_CLOCK_JUMP_TOLERANCE_MS = 60_000` (`core.ts:47`), config key
`clockJumpToleranceMs` (`core.ts:272`).

Existing call sites to copy: `registry-store.ts:269` (`{corroborated:true}`), `:364` (record-derived
corroboration), `question.ts:201`, `forge.ts:135`. **Display rule for a tool answer**: `commands.ts:52-58` is
the sanctioned pattern — render **stamps**, never a locally-subtracted age, because a displayed delta would
smuggle arithmetic outside the helper. If the tool wants an `ageMs`, it must come from `elapsedJumpChecked` and
ship `withHeld` alongside it, or ship only stamps.

---

## D. Question / Form legs — the record clear, the Form read/settle, the two jsonl writers, `haNotify`

- **C08 record** = `<root>/.pipeline/questions/<sessionID>.json`, `{sessionID, cardId, askedAt, questionText,
  callId, at, source:"hook"|"event"}` (`question.ts:60` dir, `:260-268` hook record, `:324-332` event record).
  Read `readQuestionRecord` L346-364 (tolerant, never throws, **no TTL**).
  **Remove verb = `clearQuestionRecord(env, sessionID)`** — `question.ts:366-385`, idempotent `fs.rm(force)`,
  degrade-with-a-line, never throws. This is the C10 breach step (5) the ticket wants folded in; it is already
  exported on the barrel (`index.ts:523`, `:598`).
- **Form READ**: `ctx.session.form.list({sessionID})` mounted as **`env.sessionForms`** (`mount.ts:120-125` —
  the comment pins that a reader/mount name split silently un-arms every verdict, the C15 blocker class);
  consumer `registry-store.ts:291-316`, predicate `metadata.kind === "question" && (state.status === "pending"
  || status === "pending")`, tolerant of `res | res.data | res.forms`, `null` = unknown (R-8 conservative
  degrade). HTTP twin: `GET /api/session/{sessionID}/form` (live OpenAPI).
- **Form SETTLE**: **no plugin verb exists.** Doctrine-side it is `DELETE /api/session/:id/form/:formID?message=<sanctioned stop text>` firing `form.cancelled` (`boards/SKILL.md:214` step 3, plus the exact
  one-spelling message text), optional `POST /api/session/:id/interrupt?resume=false`. Live OpenAPI confirms
  `/api/session/{sessionID}/form/{formID}` is `DELETE`+`GET` and `/api/session/{sessionID}/form/{formID}/reply`
  is `POST`. The docs' `SessionContext` interface lists **no** form methods at all (only `mount.ts`'s
  `ctx.session.form.list` proves a `form` namespace exists beyond the docs) — so whether a
  `ctx.session.form.cancel` exists is **NOT GROUNDED**: the plan must probe at runtime (log
  `Object.keys(ctx.session?.form ?? {})` once in a scratch session) or keep the settle leg doctrine-side over
  the reconciler's already-granted shell row `opencode api delete /api/session*/form*`
  (`.rulesync/subagents/agent-card-reconcile.md:64-69`).
- **`awaiting-answers.jsonl`** writer = `recordAwaitingAnswer(env, info)` (`alerts.ts:209-222`), row shape
  `{at, cardId, sessionID, questionExcerpt, reason}`, appended via `appendJsonlRow` (L77-94) to
  `<root>/.pipeline/awaiting-answers.jsonl` (`AWAITING_FILE` L31); `timeouts.jsonl` = `TIMEOUTS_FILE` L30,
  rows from `appendTimeoutRow` L105-127 `{at, cardId, setId, sessionID, reason, takeover}`. Both paths resolve
  through `env.runtimeDir` (the canonical root) + `RUNTIME_DIR` — never `cwd` of the session. Barrel exports:
  `index.ts:585-587`, `:635`.
- **Alert gating**: `haNotifyGate` (`alerts.ts:43-50`) = `.pipeline/config.json` `haNotify` (default `true`,
  `core.ts:40`) overlaid by `env.config.haNotify` (wrong type dropped, never coerced); transport
  `env.callHA("call_service", {domain:"notify", service:"mobile_app_pixel_6", …})` (`alerts.ts:52-69`) to the
  **admin** HA server `HA_SERVER_KEY = "admin-global-homeassistant"` (L20) discovered at first use
  (`mount.ts:148-152` + `:38-50`). 240-char ceiling `MAX_OUTBOUND_MESSAGE` (L25). Dead-run trigger chain
  `alertDeadRuns(rows)` (L224-246) is fired from `refreshAndClassify`'s tail (`registry-store.ts:393`).
- **`.pipeline/config.json` keys** (closed shape, `core.ts:73-81, 235-309`): `forwardCap`, `questionWindowMs`
  (900 000), `questionDedupeWindowMs` (30 000), `clockJumpToleranceMs`, `haNotify`, `forge{enabled,baseUrl,
  owner,repo}`, `board{boardTitle,swimlaneTitle,timeoutListTitle}`. A new bound (e.g. the tool's caps) should
  ride this loader — the closed shape **drops unknown keys silently**, so a new key needs a `CardRunnerConfig`
  field + a read arm + a default constant.

---

## E. The reuse legs the card names

### E.1 `block-fetch.ts` (board leg)

- `makeCallTool(url)` → `(name, args) => Promise<any>` (L237-275): one MCP session per factory — `initialize`
  (`protocolVersion "2025-06-18"`) → `notifications/initialized` → `tools/call`, `Mcp-Session-Id` header
  carried, `AbortSignal.timeout(FETCH_TIMEOUT_MS=8000)`, **raw global `fetch`**, **no credential** (OIDC is
  disabled on the wekan-mcp deployments — `index.ts:29-36`).
- `resolveMcpUrl({mcpList, readConfig})` (L211-232): live `ctx.mcp.list()` first (handles `[[name,cfg]]` and
  `[{name,url}]`), else parses `.opencode/opencode.jsonc` for the `"dev-boards"` block's first `"url"`.
- `resolveBoardContext({callTool,log}, {boardTitle, swimlaneTitle, serverId, collectedAt})` (L91-152): the
  six legs `list_boards → get_board (→ board.key = the card_number prefix) → list_swimlanes → list_lists
  (filtered by swimlane) → list_custom_fields → preload_board` with exactly one build-tolerant
  `preload_board(board_id)`-only retry; returns the formatted block string, throws on unknown titles.
- `formatBlock` (L17-61) mirrors the schema fence in `skills/wekan-mcp/SKILL.md` (normative home;
  `tests/wekan-mcp/skill-surface.sh t3` pins it).
- **Board id at runtime**: `makeBoardClient` (`mount.ts:56-85`) caches the `callTool` and resolves
  `env.boardId` once by matching `list_boards` against `readConfig(env).board.boardTitle` ("AI-Dev",
  `core.ts:52,337`). So the tool gets `board_id` from `env.boardId` (may be `null` → the degrade path already
  logged "board id unresolved").
- **Card URL**: the repo builds **no** card URL today — `grep -rn "wekan.spencerslab.com/b/"` and
  `"/b/<board"` return **nothing** outside prose. The only constants: instance `https://wekan.spencerslab.com`
  (`boards/SKILL.md:13`), board title **AI-Dev**, and the boards link format for *sessions*
  `$(SESSION_URL_BASE)/?session=<sessionID>` (`SKILL.md:70-76`). The ticket's
  `https://wekan.spencerslab.com/b/<board_id>/ai-dev/<card_id>` is therefore **new code**: the plan must either
  hardcode the `ai-dev` slug or derive it (WeKan's URL slug of the board title) and verify one live card link
  (a `dev-boards` `get_card` + the browser) before shipping it — nothing in-repo settles the path shape.

### E.2 `forge.ts` (branch → PR lookup)

- `lookupForgePr(env, slug, base?) → Promise<ForgeObservation>` where
  `ForgeObservation = {state:"landed"|"pending"|"none"|"unknown", reason?, pr_number?, pr_url?, head_sha?,
  merged_sha?}` (L77-84, L143-197). Route: `GET <baseUrl>/api/v1/repos/<owner>/<repo>/pulls/<base>/<head>`
  with `head = slug` (the branch name **is** the slug), `base = DEFAULT_FORGE_BASE = "main"` (L64). `404 →
  {state:"none"}`; non-200/unreadable → `{state:"unknown", reason}`; `merged_at → landed`;
  `state==="open" → pending`. **Credential-free, no token anywhere** (O4 ruling, L21-26), and label filters are
  **banned** (X6, L70-75).
- Config `FORGE_DEFAULTS = {enabled:true, baseUrl:"https://git.spencerslab.com", owner:"CuratedForest",
  repo:"SpencersLab"}` (`core.ts:58`) overlaid by `.pipeline/config.json` `forge.*` and by
  `env.config.forge` (`forgeSettings` L104-114). TTL `FORGE_RECHECK_MS = 3_600_000` (L69) with
  `forgeSlotFresh` (L122-141) clock-law routed.
- `forgeTickPass(env, ctx, opts, store)` (L288-338) and `fetchPullsDelta(env, sinceIso)` (L345-362) — the
  accelerator the tick never calls.
- **Both are gated on `env.fetch`** (L158-160, L296) which the production env never mounts → see I.2.
- **`{branch, remote, prUrl}` derivation**: `prUrl` = `lookupForgePr(env, slug).pr_url` (needs a fetch transport
  — see I.2). `branch` is NOT the registry row's field: the row carries `slug` and `location`
  (`registry.ts:71-74`), and the doctrine is that the branch **equals the slug** (`forge.ts:145-146`;
  `boards/SKILL.md` D10 mint flow; `.rulesync/skills/pipeline-kickoff/SKILL.md` L33). Real-branch facts I
  verified: `session_v2` has **no branch column**, the db `worktree` table is only
  `(project_id, directory, strategy)` (`time_created`), and `git -C <dir> symbolic-ref --quiet --short HEAD`
  returns exactly the slug for every cf-run worktree I probed (cf-165/164/160/161/159/126). Options for
  `remote`: read `.git/config` + `.git/HEAD` through the injected fs seams (star-shape-safe, zero new
  capability), or `ctx.vcs.get()` / `ctx.vcs.branch.list({search,limit})` which the plugin docs expose
  (`Vcs.Info` → `info.branch.current/default`) — **no repo code uses `ctx.vcs` yet** (grep: no hits in
  `.opencode/plugin/`), so it is unproven here; `child_process` is used nowhere in the plugin lane.

---

## F. The rename puzzle — what OpenChamber actually reads (grounded, with one live check left)

Facts, in order, each verified this session:

1. **The only title-writing route in opencode is `PATCH /api/session/{sessionID}`** — `operationId
   `session.update``, body `{title?, metadata?, permissions?, archived?}`, `additionalProperties:false`,
   response 204 (live `/openapi.json`; the binary's client table shows the same:
   `"session.update","/api/session/:sessionID",{params:{sessionID},payload:({title,metadata,permissions})}`).
   There is **no** `/rename` route anywhere in the OpenAPI session path list. So the sanctioned
   `session_rename` leg and `opencode api patch /api/session/<id> -d '{"title":…}'` are the **same call** —
   and the plugin can make it directly as `ctx.session.update({sessionID, title})` (docs `SessionContext`).
2. **OpenChamber's own rename is that same call**: `openchamber-control/service.js:299-301`
   `renameSession: async (sessionID, title) => { const client = await getClient(resolveSessionDirectory(sessionID) ?? ''); await client.session.update({sessionID, title}); }`
   (path: `/home/coder/.nvm/versions/node/v26.5.0/lib/node_modules/@openchamber/web/build/server/lib/`).
   So the *route* is not the bug.
3. **The UI's title is pushed, not polled**: OpenChamber renders a rename only when it translates the durable
   `session.renamed` event — `event-stream/translate-v2.js:80-86` maps `session.renamed` → its own
   `session.updated` with `info:{id, title: data.title, directory, time:{updated: created}}`; `session.moved`
   and `session.usage.updated` map to the same UI event **without a title**. There is no title poll for an
   already-listed row. ⇒ If no `session.renamed` arrives on the stream OpenChamber is subscribed to, the db
   title changes and the sidebar keeps the old label — **exactly the reported symptom**.
   Corroboration: OpenChamber creates its client per **directory** (`openchamber-control/service.js:282-289`,
   `x-opencode-directory` header) and only one opencode port is its `OPENCODE_HOST` (127.0.0.1:4096) — a rename
   executed through the *other* server process (`:49374`, the CLI-managed service) cannot fan out on the
   `:4096` stream OpenChamber listens to. This is the plugin's own known fan-out fact (`firewall.ts:200-206`,
   "#56290's fan-out re-delivers one event to every subscription **in the process**").
4. **OpenChamber has a second, independent title store for worktree-backed tasks**, and it is *not* the session
   record: `git/service.js:4479-4530 setWorktreeTaskTitle(directory, {title, by})` writes git config
   `branch.<branch>.description` (+ `branch.<branch>.openchamberAgentTitle` as the agent-authored shadow so a
   user-authored description is never overwritten — `applyBranchTaskTitle` returns `{applied:false}` in that
   case); the read side is `branch.*.description` via `config -z --get-regexp '^branch\..*\.description$'`
   (`service.js:4364-4380`); the HTTP leg is `PUT /api/git/worktrees/title` (`git/routes.js:1694-1710`);
   `metadata.openchamber.workTitle={title,by:"user"}` marks a user-named session title at creation
   (`openchamber-sessions/create-session.js:22-25`), and `openchamber-sessions/work-naming.js:57-88` is the
   precedence logic: a **lead** session renames through `renameSession` (the PATCH), a **worktree-backed task**
   writes the *branch* task title, and "tasks in the main checkout or a plain folder use their session titles".
   Frontend consumes `taskTitle` as a field of its space/worktree entries
   (`dist/assets/useProjectsStore-*.js`, `worktreeManager-*.js`: `{id, name, taskTitle, …}`).
   Measured on this host, the pipeline's runs have **no** branch task title at all: for the six most recent
   `cf-1*`-titled sessions, `branch.<slug>.description` and `.openchamberAgentTitle` are both unset while
   `session_v2.title` **is** the slug (e.g. `cf-165-feat-wekan-mcp-update-card`) — the worktrees come from
   `worktree_create`, not OpenChamber's create-with-`taskTitle` path.

**Answer to "which single call makes the new title visible in OpenChamber's list":** the one call is
`ctx.session.update({sessionID, title})` = `PATCH /api/session/{sessionID} {"title": "…"}` — but it must be
issued **through the opencode process OpenChamber is attached to** (127.0.0.1:4096 here) so the durable
`session.renamed` event lands on the stream OpenChamber translates (`translate-v2.js:80-86`). A rename driven
from the other server process updates the record and emits only on that process's stream, which is why the API
reads new and the UI reads old. A plugin tool is loaded in **both** processes (each process loads its own copy
of `card-runner`), so a tool-driven rename from inside the session's own process satisfies this by construction;
a shell `opencode api patch` from a session whose CLI resolves to the *other* service does not.
For a worktree-backed task there is a **second half** the pipeline currently never writes: the branch task title
in git config (`branch.<branch>.description`) — OpenChamber's own worktree/space label. Writing it needs either
`PUT /api/git/worktrees/title` on the OpenChamber server (auth is Coder's app proxy) or a direct
`git config branch.<b>.description <title>` (agent-side, and the agent's `git` surface is denied today).

**Not settled from the repo (needs one live write — not my remit):** whether `PATCH /api/session/:id` emits
`session.renamed` **on the same process's stream** in 2.3.2 (the event name exists in the OpenAPI event list:
`session.renamed`, `session.metadata.updated`, `session.moved`, `session.archived`, …), and whether OpenChamber
also needs the branch task title to update the row for a worktree run. Settling commands (owner/dev, run in a
scratch session — they are writes):

```
# 1. pick a scratch session, watch the record, rename through the SAME port OpenChamber uses
curl -s -u "opencode:$OPENCODE_SERVER_PASSWORD" http://127.0.0.1:4096/api/session/<id> | jq '.data.title'
curl -s -u "opencode:$OPENCODE_SERVER_PASSWORD" -X PATCH http://127.0.0.1:4096/api/session/<id> \
     -H 'content-type: application/json' -d '{"title":"rename-probe-4096"}'
# 2. then: does the sidebar change without a reload? Does `GET /api/session/<id>` show it? (record always shows it)
# 3. repeat step 1 against 127.0.0.1:$(jq -r .url ~/.local/state/opencode/service.json) → expect record-yes / UI-no
# 4. on the worktree branch: git config branch.<branch>.description "task-title-probe" → does the worktree label move?
```

---

## G. Skill / agent / loop surfaces to sync afterwards (with line numbers)

| Surface | What must move | Notes |
|---|---|---|
| `.rulesync/skills/boards/SKILL.md` **L166-196** (Reconcile loop): **L170** "**Per-tick inputs**" (currently `(1) ONE scoped preload_board … (2) Live session status: the session-listing walk with `?directory=&archived=&parentID=` … busy/finished DERIVED … no busy/idle/pending enum`) and **L172** "The liveness floor is process-agnostic" (`/api/session/active` PROCESS-LOCAL) | point both at the new tool as the read; keep the derivation law where it lives | The section is the single authority (`agent-card-reconcile.md:109` says so) |
| same file **L197-206** "**Run-state → delivery**" table (rows at L201-206: running / idle-resumable / no-op ended / legacy successor / gone-archived / wedged) | the state column becomes the tool's derived state names; the delivery shapes stay | L208 keeps the M6 bounded-forward law |
| same file **L180-188** decision matrix (rows 1-6, "the order is law (B1)"), **L210-218** Awaiting Answers (**L214** steps (3) Form settle + (5) clear the C08 record), **L224** Transport (says **THREE** `pipeline_*` tools), **L227** "Call `pipeline_status` first" | add the tool as the one read, and the write legs (awaiting-answers row / record clear / Form settle) as tool verbs where they move in | L216 carries the row shape `{at, cardId, sessionID, questionExcerpt, reason}` |
| generated mirror | `.opencode/skills/boards/SKILL.md` (regenerate, never hand-edit) | CI drift check: `.github/workflows/rulesync.yaml:26` = `npx --yes rulesync@37.0.0 generate --check` |
| `.rulesync/subagents/agent-card-reconcile.md` | shell allow-list shape = **`{action: "shell", resource: "<literal glob>", effect: allow}` rows, ordered, last-match-wins**, sitting AFTER the `shell *` deny (L44-46). Current session rows: L49-57 `opencode api get /api/session*`, `patch /api/session/*`, `post /api/session*`, `post /api/session/*`; L61-72 `delete /api/session*/form*`, `post /api/session*/form*`, `post /api/session*/interrupt*`; L73-87 `date *`, `ls`, `ls *`, `pwd`, `pwd *`. Also `execute *` (L32-34) = the Code-Mode grant that already reaches `pipeline_*`; `read *` allow (L17-19) with `.env` denies after it; `dev-boards*` (L41-43); `edit *` deny (L88-90), `subagent *` deny (L91-93) | **A tool that owns the write legs needs NO new permission row** (Code Mode `execute` is already allowed). Only a new *shell* verb would touch this list, and the body text at L111/L116 (`pipeline_status` first; the `metadata.pipelineDispatcher` self-mark) would gain a sentence |
| `.agents/loops/card-reconcile.md` | `loopFingerprint` is **not stored in the repo**: L22-26 + L35-37 state that the owner creates the OpenChamber task from the frontmatter and approves the **sha256 of the body** once; "**Body edits rotate this task's approved loopFingerprint**; a fingerprint-mismatched task sits `loopApproval:"outdated"` with **enabled forced false** until the owner re-approves". Frontmatter today: `schedule: 0 * * * *`, `enabled: true`, `model: gpu-ai/qwen3.8-flash-next-radiance`, `agent: agent-card-reconcile` (L1-7); the whole duty is **one body paragraph, L40** | ⇒ Editing the loop body is an **owner re-approval leg**, so the plan should keep the loop body change minimal (or stage it) and record the re-approval as a human-owned leg, exactly as `tests/card-reconcile/surface.sh` r2/r3 pin the body tokens (`delegated`, `metadata.pipelineDispatcher`, "exactly one Reconcile iteration") |
| Generated agent mirror + AGENTS | `.opencode/agents/agent-card-reconcile.md`; `.rulesync/rules/overview.md` L324 + L431 (the `pipeline_*` sentences) → regenerated `AGENTS.md` | one commit: sources + generated (`rulesync generate`, verified with `--check`) |
| Suites that pin these surfaces (run them after the sync) | `bash tests/card-reconcile/surface.sh` (r1-r6, header L1-40); `bash tests/agent-board-coord/rulesync-surface.sh`; `bash tests/agent-perms/surface.sh` (its coord/reconciler row pins at L712, L2754); `tests/agent-board-coord/gate.sh`; `tests/board-preload-probe/surface.sh` (`FAMILY` L231); `tests/kickoff-branch/surface.sh`; `tests/session-origin/surface.sh`; `tests/coord-inwork/surface.sh`; `tests/dispatcher/surface.sh` | Many pin the exact shell-row set and the boards/loop token windows — a wording change reddens them; a **narrow** wording change (name the tool, keep every pinned substring) is what the past tickets did |

---

## H. Validation shapes

- **Runtime suite (behaviour floor)**: `node --test tests/opencode/*.test.ts` from the repo root — Node v26
  type-strips the `.ts` directly, no build, no deps, offline (`card-runner-registry.test.ts:23-28`). There is
  **no pytest and no unit-test suite** in this repo; the bash `surface.sh` scripts under `tests/<ticket>/` are
  the contract tier. Runner law per `plugin-lanes-ts`: `node --test` runs, types never run; a gate failure is a
  type defect, not a runtime one.
- **Pinned type gate (never bare `npx tsc`)** — from `plugin-lanes-ts`:
  `npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json`
  `tsconfig.opencode.json` includes exactly `.opencode/plugin/**/*.ts` + `tests/opencode/**/*.test.ts` with
  `noEmit, module:nodenext, target:esnext, allowImportingTsExtensions, erasableSyntaxOnly,
  verbatimModuleSyntax, strict, types:["node"]`. `npm ci` is a **precondition** (fresh tree → `TS2688`, not a
  defect). Pins are the contract: `package.json` devDeps `typescript@7.0.2`, `@types/node@26.6.6`.
- **How a new plugin tool gets a test** (the C14 pattern to copy): `tests/opencode/card-runner-registry.test.ts`
  — `makeEnv(overrides)` (L183-219: real fs into a `mkdtemp` dir, `now()` frozen at
  `2026-11-24T12:00:00Z`, `eventsPath`, `locksDir`, `getSession`, `config`, `fetch`), `fakeSetupCtx(opts)`
  (L224-317: captures `toolSpecs` via `tool.transform(editor.add)`, `hookFns` via `tool.hook`/`session.hook`,
  `promptCalls`, a pushable async-iterator `event.subscribe`, `session.get` **and** `session.form.list` — the
  g13 "reader/mount name split reddens by name" pattern — `command.register`, `mcp.list`, `log`),
  `setupBounded` (L319-326: setup must return within 3 s), `callTool(seen,name,args,sessionID)` →
  `spec.execute(args, {session:{id:sessionID}})` (L328-332), `auditRows`/`readRow` helpers (L342-357), and the
  `seam()` helper that fails loudly when a seam is not exported (L173-181). A two-process arm = the two-env
  shape over one `runtimeDir` (L151-160 header).
- **Payload/cost evidence today**: **no test asserts a token/byte bound on a tool answer.** The only size pins
  are the outbound-message bound `MAX_OUTBOUND_MESSAGE = 240` (`alerts.ts:25`) and the forward-line bound
  asserted as `f.text.length > 0 && f.text.length < 300` (`card-runner-detect.test.ts:1344`, citing the 240
  precedent), plus `forge.ts:236-240`'s `while (message.length >= 300)` trim. `preload_board` payload cost is
  doctrine prose only (`boards/SKILL.md:464`: the unfiltered read "paid ~117 KB of checklist trees"). ⇒ The
  new tool's caps + overflow counts have **no precedent to copy** — the plan defines the bound (and its
  `readConfig` key + default, per D) and adds the first size arm.
- Quality gates unchanged: `aislop-gate` on edits, `aislop ci --changes` (`AGENTS.md` "Comments and code
  quality", config `.aislop/config.yml`), `comment-slop` before hand-back.

---

## I. Gotchas (each one grounded)

1. **Erasable-syntax-only plugin lane** (`plugin-lanes-ts`, mirrored in `index.ts:98-102`): no `enum`, no
   runtime `namespace`, no constructor parameter properties, no decorators; `.ts` extensions mandatory in local
   imports; `import type` mandatory for type-only imports (`verbatimModuleSyntax`); `node:` prefixes mandatory.
   Star shape: a leg imports `core.ts` + the barrel (`index.ts`), **never a sibling leg**; the barrel is the sole
   entry (a leg-first child import crashes on the `Object.assign` TDZ — measured per leg).
2. **`env.fetch` is never mounted in production** — `buildRuntimeEnv` (`mount.ts:91-169`) has no `fetch` key
   (verified by grep: the only `fetch` in the module set is the global inside `block-fetch.ts:250` and the
   `env?.fetch` gates in `forge.ts:158,296,353`; tests inject it, e.g. `card-runner-forge.test.ts:148,251-510`).
   Consequence: **the forge pass is inert live today** — `lookupForgePr` answers
   `{state:"unknown", reason:"no fetch transport on the env"}` and `forgeTickPass` returns at its first line.
   A new tool that wants `prUrl` must mount a transport (global `fetch` + an `AbortSignal.timeout` budget) on
   the env — a `mount.ts` change — and say so in the plan; today's `prUrl` reality is `none`/`unknown`.
3. **Two servers, one db; one plugin copy per process.** In-repo proof: `index.ts:80-84` ("TWO-PROCESS
   TOPOLOGY — this host runs two opencode server processes sharing one db…"), the once-mark rationale at
   `index.ts:48-53` ("two live opencode process(es) load this plugin independently and share the filesystem"),
   `registry-store.ts:45-48` (globalThis views keyed by canonical root), `firewall.ts:196-206` (event fan-out is
   per-process), `boards/SKILL.md:172`, `AGENTS.md`/`.rulesync/rules/overview.md:324` ("visible to every server
   process of the repo"). Live confirmation: PIDs 800 (`:49374` CLI service) and 4096 (`opencode serve`, the
   OpenChamber host) both up; db at `/home/coder/.local/share/opencode/opencode.db`.
4. **`pipeline_*` is `execute`-only** (v2.1.4+, still true on 2.3.2 as far as this session's catalog shows) —
   flat ids `tools.pipeline_claim`, never native provider tools; the operative permission is `execute *`
   (`agent-card-reconcile.md:32-34`), the per-tool permission rows are inert
   (`boards/SKILL.md:224`; `.rulesync/rules/overview.md:431`). **Invisibility risk for the new tool**: any
   process that fails the `ctx.tool.transform` capability check logs one degrade line and registers nothing
   (`index.ts:398-408`) — so a broken spec (bad `inputSchema`, throw in the map loop) silently leaves the other
   process as the only place the verb exists. The suites' negative-inventory arms (`pluginSource()` greps,
   `registry.test.ts:699-706`) are what catch a half-registration.
5. **`.pipeline/**` is plugin-owned — agents never read/write it** (`boards/SKILL.md:224`, `core.ts:11-13`);
   the new tool is a sanctioned *plugin-side* reader/writer; nothing may move these files into doctrine reach.
   Never `read`/`cat` them from an agent (this scout deliberately did not).
6. **Never-throw + never-stall** is correctness, not style: a prompt hook that throws/hangs blocks admission
   (`index.ts:38-44`); every leg degrades to one `logNote` line; the event pump caps in-flight legs at 32 and
   drops with a line (`mount.ts:203-226`); `setup` returns the cleanup and aborts the pump (`index.ts:472-494`).
   A reconcile-state read must therefore have per-leg try/catch and a budget if it touches network/db.
7. **Stamps vs instants**: every displayed stamp goes through `localIso` (the single home, `index.ts:183-216`;
   doctrine `boards/SKILL.md:85`); epoch-ms fields stay values (`time.busy`, marker `at`); `STATE.json
   updated_at` follows the same rule. Never subtract two wall stamps outside `elapsedJumpChecked`.
8. **Registry law a read-only tool must not break**: `claimRun` re-points the row on contention (the re-point
   law, `registry.ts:12-19,138-150`) and the firewall keys on identity, not status words; the tool must stay a
   **pure read** (the guard blocks only `edit/write/bash`, `firewall.ts:35,140`) and must not "repair" rows.
9. **Session `metadata` is replaced whole on PATCH** — read-merge-write is mandatory
   (`pipeline-kickoff/SKILL.md:36`; `boards/SKILL.md:174` carries the ~3.0 KB metadata PATCH bound). A tool
   that ever writes metadata must merge, and stay under that bound.
10. **Production emits no status enum**: `session.idle`/`session.status` are never depended on
    (`registry-store.ts:171-186,356-363`; `boards/SKILL.md:170,178`); the durable event list does contain
    `session.renamed` / `session.metadata.updated` / `session.moved` in 2.3.2, but the repo's lived fact is that
    `session.updated`/`session.idle` were not observable on the pinned hosts — derive from record fields, not
    events (events are "volatile-by-contract", `index.ts:454-458`).
11. **`Session.Info` has no `cardNumber`/`slug`/`variant`/`provider` at top level** — they are `metadata.*`
    (live row quoted in A.5), while the registry row carries `cardNumber`/`slug` separately
    (`registry.ts:71-72`). The tool must state which source wins per field when they disagree (the doctrine:
    the row is the run-identity channel, `registry.ts:1-7`).
12. **Adding a new leg module is a re-pin event**: `tests/opencode/card-runner-barrel.test.ts` re-derives the leg
    set from the barrel's own imports (L53-60), pins the **seventeen** named legs (L82-88), the TDZ/clean
    partition (L118-131) and a cover-equality arm (L132+) — a new leg must be measured TDZ-side per leg and
    announced in **both** lists or that arm reddens. Adding the tool inside `registry.ts` sidesteps all of it.

---

## Not grounded / open (for the planner)

1. **`ctx.session.form.*` beyond `list`** — whether a cancel/settle verb exists on the plugin ctx (docs list
   none; the repo only mounts `ctx.session.form.list`). Probe: log `Object.keys(ctx.session?.form ?? {})` in a
   scratch load, or keep the settle leg as the doctrine HTTP `DELETE /api/session/:id/form/:formID?message=…`.
2. **`session.renamed` fan-out + OpenChamber's worktree task title** (F.4) — needs the four live commands in F
   (they are writes; outside a read-only scout's remit).
3. **The WeKan card-URL path shape** — nothing in-repo builds `/b/<board_id>/<board-slug>/<card_id>`; verify
   one live card link before shipping `cardLink`.
4. **Whether the tool should read the shared db** (`node:sqlite`, verified working read-only) or stay on
   `ctx.session.list` + record derivation. There is **no in-repo precedent** for a db read; the doctrine
   (process-agnostic liveness floor) is satisfiable from record fields + the row, so a db read buys only the
   live "active right now" bit.
5. **`ctx.vcs.get()` as the branch/remote source** — documented, unused here, unproven in this repo.

RESULT
status: DONE
chunk: exploration
files_changed: [.agents/plans/2026/2026-12-cf-164-feat-reconcile-lean-session-read/EXPLORE.md]
commands_run: [ls+wc .opencode/plugin/card-runner => pass; node --test suite NOT run (read-only scout) => n/a; opencode --version => pass (v2.3.2); opencode service status => pass; opencode api get /api/info => pass; opencode api get /openapi.json (paths + session PATCH body + Session.Info + /api/session list/active) => pass; node -e node:sqlite read-only open of ~/.local/share/opencode/opencode.db (tables, session_v2 columns+row, worktree/kv columns) => pass; git -C <6 worktrees> symbolic-ref + git config branch.*.description => pass (all <none>); grep/rg over plugin, tests, .rulesync, .agents/loops, @openchamber/web build => pass; webfetch opencode.ai/docs/build/plugins + /server => pass]
deviations: none — read-only throughout; nothing outside the ticket folder touched, no git writes, no `.pipeline/**` reads (doctrine), no rename/write probes run (they mutate state — handed back as commands instead)
friction: the rename question has no in-repo answer and OpenChamber's own answer lives in the installed package (336 MB, minified dist) — resolved by reading @openchamber/web@2.8.0's server lib instead of guessing
open_questions: needs research: no (all five open items above are live-probe / owner-decision items, not research); the planner should decide (a) db-read vs ctx.session.list, (b) whether the write legs move into the tool or stay doctrine-side pending a ctx.session.form probe, (c) how to sequence the loop-body edit against the owner's loopFingerprint re-approval, and (d) the exact reconcile-shape caps since no payload-bound precedent exists
next_suggested: coordinator runs agent-plan with this EXPLORE.md (sections A.4, D, F, I.2 are the decision-critical ones), then agent-test writes the suite re-pin set (registry g5/g-inventory, barrel leg set if a new leg appears, tests/card-reconcile/surface.sh) before any dev chunk
