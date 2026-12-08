# RESEARCH — cf-178

## R1 — WeKan automation rules: REST surface, the `checkItem` defect, and whether a Forgejo pipeline can apply the rules file

*Run 2026-12-06 by `agent-research` (serial round, ask R1 of D9). Upstream state at research time: wekan/wekan default branch `main` @ `45a5e973eb` (committed 2026-12-06T03:09Z), latest release **v13.46** (published 2026-12-06) [S1]. Lab pin at run time: WeKan Helm chart **12.99.0** (`services/home/prod/Chart.yaml` L39-48) [S-L1]. Everything below was fetched/verified **today** against `main`; the cf-124 audit of 2026-11-11 (v12.77→v13.06 era) is cited as corroboration [S-R]. **V** = verified (read at source), **I** = inferred from cited verified facts.*

### TL;DR

1. **Rules REST exists and is complete for single-action rules**: `GET/POST/PUT/DELETE /api/boards/:boardId/rules[/:ruleId]`, Bearer-token auth — but the **multi-action extras** (the `extraActionIds` that carry our five checklist provisions) are **readable via REST, never writable** [V].
2. The `checkListId` typo is **still in WeKan `main` today** (three spots), still **unfiled and unfixed** upstream — rule-driven auto-tick is impossible on any released WeKan [V].
3. Checklist **REST DELETE does exist** (`DELETE …/checklists/:checklistId`, cascades items) — the AD-177 ghost checklists are fully recoverable with one raw REST call per checklist; only the MCP surface lacks the verb [V].
4. CI-applying **our multi-action createCard rule: not doable via API — UI only.** A decomposed shape (5 single-action rules) is REST-applicable today but loses deterministic checklist order; that is the clear NO the owner asked for, with one honest partial.

### Q1 — Rules via REST API  **[V]**

Endpoints exist, in `server/models/rules.js` (all fetched from `main` today) [S2]:

| Verb + route | Handler line | Gate |
|---|---|---|
| `GET /api/boards/:boardId/rules` | L94 | `Authentication.checkBoardAccess` (board member) |
| `GET /api/boards/:boardId/rules/:ruleId` | L119 | `checkBoardAccess` |
| `POST /api/boards/:boardId/rules` | L153 | `checkBoardAdmin` |
| `PUT /api/boards/:boardId/rules/:ruleId` | L209 | `checkBoardAdmin` |
| `DELETE /api/boards/:boardId/rules/:ruleId` | L254 | `checkBoardAdmin` |

Payloads: POST body `{title?, trigger{activityType,…}, action{actionType,…}}` → `{_id, triggerId, actionId}`; omitted trigger matching fields are normalized to the `'*'` wildcard server-side (L52-63, the #2674 fix). PUT accepts `title`, `enabled` (pause switch), `trigger`, `action` — a supplied trigger/action **replaces** the stored document (L219-237). The official doc `docs/API/Rules.md` @main confirms this contract verbatim ("All endpoints require a Bearer token; write endpoints require board admin") [S3].

**The decisive limit** [V]: POST destructures **only `{ title, trigger, action }`** (L157) — it inserts one trigger + one action (L167-182). PUT has the same single-slot shape. `extraTriggerIds`/`extraActionIds` (schema `models/rules.js` L64-70, maxCount 10) are **serialized into GET responses** by `serializeRule` (L76-81, `extraTriggers`/`extraActions`) but **no REST route writes them**. The extras write-path is the DDP methods `rules.createRule`, `rules.addPart`, `rules.removePart` (`server/rulesButton.js` L77/L281/L320) [S4], called only from the browser: the rules wizard and the UI import client (`client/components/rules/rulesImportExport.js` L61-93 — `Meteor.call('rules.createRule',…)` then a sequential `Meteor.call('rules.addPart',…)` per extra; since #6472 the import deliberately routes through these server methods because client-side inserts were rejected for non-admins) [S5]. So: **rule mutation through anything but the UI (or DDP) is impossible for any rule with extras.**

Auth mechanism [V]: every `/api/` route is gated by `WITH_API=true` (`server/apiMiddleware.js` L59/L77), then `Authorization: Bearer <token>` (or `?access_token=`) is resolved by `activeUserByToken` — the token is a **Meteor login token** (`services.resume.loginTokens.hashedToken` lookup, `server/lib/activeUser.js` L33-38) minted by `POST /users/login` JSON `{username,password}` (`server/apiAuthRoutes.js` L95; the lab's bot instance supports password login) or by admin `POST /api/createtoken/:userId` (`server/models/users.js` L3139) [S6][S7][S8][S9]. New on current main: **Personal API Tokens** — `wkp_` + 64 hex, SHA-256-at-rest, **`scope: read|write`, per-board list (≤100 boards), mandatory expiry** (`server/personalApiTokens.js`; authenticated in the middleware at L65-66) — minted via the DDP method `personalApiTokens.create`, i.e. once through a logged-in session/UI [S10]. The legacy `userId`+`authToken` query pair survives only in auxiliary resolvers (`server/lib/requestUser.js` — `?authToken=`, `X-Auth-Token`, login cookies), not as the primary `/api/` gate [S8].

### Q2 — createCard rule: provisions work, `checkItem` dormant; defect still open  **[V]**

Confirmed on `main`@`45a5e973eb` (and unchanged since v12.64; cf-124 verified the same at v9.99/v12.65/v12.77/v13.06) [S-R]:

- `checkItem` queries `ReactiveCache.getChecklistItems`→`{title, checkListId: …}` with capital-L (`server/rulesHelper.js` **L1075**, and `uncheckItem` **L1086**) while stored items use `checklistId` (`models/checklistItems.js` schema L55) and `getChecklistItem` is a **pass-through** to `findOneAsync` with no key normalization (`imports/reactiveCache.js` L127-130) [S11][S12][S13]. The selector can never match → the action is a silent no-op.
- Third spot unchanged: `server/notifications/storedRulePlans.js` **L1747** (durable-plan capture keeps the typo, so the synced command checks nothing) [S14].
- The working contrast is real today: `checkAll`/`uncheckAll` call `checkList.checkAllItems()` (correct path, `rulesHelper.js` ~L1054 block) and `addChecklistWithItems` inserts checklist + items with correct `checklistId` (L1113-1128) [S11]. Lab-side empirical confirmation (v12.64 live probes: addComment→checkItem silent vs addComment→checkAll fired) and the AD-177 creation on 2026-12-06 (five checklists arrived, nothing ticked) agree [S-R][S-CARD].

**Filed/fixed?** No. GitHub searches today: `repo:wekan/wekan checkListId` → 14 hits, **none** reporting this (closest #6816 checklist-delete cascade, #1396 2017 route paste — both unrelated); `is:pr checkItem` → **0 PRs**; commits touching `server/rulesHelper.js` since 2026-11-11 are two unrelated fixes (`ee24453d` role-refused skip, `f23695cc` scheduled-rule author) [S15]. SearxNG sweep found no outside-GitHub report or fix [S16]. So: **unfiled, unfixed, no PR, no ETA** — consistent with cf-124 D18 (owner ruled "Leave it", no issue filed).

Two-stage "tick the item when it appears" rules also remain impossible [V]: items emit activity `addChecklistItem` (`models/checklistItems.js` L171) while the trigger vocabulary only knows `addedChecklistItem` (`server/triggersDef.js` L70) — the names never match [S12][S17].

Documented workarounds: **none in upstream docs** (`docs/API/Rules.md` lists `checkItem` without caveat [S3]). Functional workarounds, in order of practicality: (a) post-create per-item `PUT {isFinished:true}` — exactly what the lab MCP `create_card default_checked` does (repo `containers/wekan-mcp/wekan_mcp/server.py`; proven on AD-177) [V-local]; (b) `checkAll`/`uncheckAll` as rule extras — works but ticks **all** items, useless for selective defaults; (c) the `dispatchBot` rule action could in principle ping an external bot that ticks via REST — heavy, unverified, and still not a rule-native tick [S11]. **There is no rule action that ticks one named item on current upstream.**

### Q3 — Programmatic checklist create + tick + **DELETE**  **[V]**

All routes verified on `main` today (`server/models/checklists.js` route strings L183/217/255/325/382; `server/models/checklistItems.js` L109/138/200/265); checklist routes require `checkBoardWriteAccess` [S18][S19]:

- create (with items): `POST /api/boards/:b/cards/:c/checklists` — body `{title, items: ["a","b"]}` (items = string array)
- tick: `PUT /api/boards/:b/cards/:c/checklists/:cl/items/:item` — body `{isFinished: true}` (also `title`, `dueAt`; **no `sort`** — no reorder API)
- add item: `POST …/items` — `{title, sort?, dueAt?}`; explicit `sort` honored incl. negatives (#6544)
- **delete checklist: `DELETE /api/boards/:b/cards/:c/checklists/:cl` — EXISTS**, and the server-side `Checklists.after.remove` hook **cascades every item** (`ChecklistItems.direct.removeAsync({checklistId})`, `server/models/checklists.js` L173-180) — no orphans, but all tick state dies with it [S18].

**Ghost-checklist verdict:** the four empty checklists on AD-177 are removable with four `DELETE` calls using the board service token — the incident **is** recoverable; only the `dev-boards`/wekan-mcp surface lacks the verb (its checklist paths cover GET/POST/PUT and item-delete only — verified by route grep in `server.py`) [S-L2]. Per cf-124's rule: for *mutating* existing checklists prefer in-place ops (rename PUT, sorted item inserts); DELETE-and-recreate only when the checklist is genuinely junk (ticks die with it).

### Q4 — Forgejo pipeline applying a rules JSON file: **verdict**

**For the board's actual shape — one multi-action `createCard` rule with five `addChecklistWithItems` extras: not doable via API — UI only.** The REST create path structurally cannot write extras (Q1), so any pipeline that creates "the rule" via REST would land a rule missing all five checklist provisions — worse than not running. Nothing in REST (`rules.js` full file) or the docs offers an extras or part-import route [S2][S3]. That is the clear NO the owner asked for.

What a pipeline **can** do today via REST, each verified above: read/reconcile **single-action** rules; pause/resume (`PUT enabled`); create/edit/delete them; export the whole board including full rules-with-extras (`GET /api/boards/:boardId/export` — `models/exporter.js` L330-366 + streaming section L747-751, extras travel with their rule) [S20]; and *recreate a board* from such an export (`POST /api/boards/import`, `server/models/boards.js` L1228 — creates a **new** board with fresh ids, not a reconcile of the existing one, so it is a migration tool, not an apply path) [S21].

The one honest partial **[I from V pieces]**: decomposing the artifact into five sibling single-action `createCard` rules (one `addChecklistWithItems` each) is REST-applicable today, because rules sharing a trigger all fire on one `createCard` activity and REST-created cards fire rules (`cardCreation()` → activity → `executeRules`, verified cf-124 §1c) [S-R]. Cost: checklist **order becomes nondeterministic per card** — `addChecklistWithItems` hardcodes `sort: 0` for its checklist (`rulesHelper.js` L1116-1120) and the engine iterates matching triggers **unsorted** (`executeRules` L435+ has no sort; `getTriggers` unsorted) [S11]. The current single multi-action rule runs extras strictly in stored order (L392-410 era comment, #4294) — the decomposition trades the exact property the kickoff vocabulary depends on. Risks either way: rule-id churn (POST mints new `_id` every apply — reconcile must key on title), blind overwrite of human edits (PUT replaces trigger/action wholesale), and a board-admin-scoped secret in Forgejo (a `wkp_` PAT with `scope: write`, `boards: [AI-Dev]`, and an expiry is the right shape — [S10]).

Unsanctioned routes deliberately not recommended: driving the DDP methods from a headless script (works in principle — login token + `rules.createRule`/`rules.addPart` over the websocket — unofficial, brittle to Meteor protocol churn), and direct Mongo writes (bypasses SimpleSchema, wildcard normalization, and the new rule-history capture — ruled out).

### Q5 — Idempotency / versioning practice

- **Upstream artifact format exists** [V]: the UI export writes `{_format: "wekan-rules-1.0.0", boardId, rules: [{title, trigger, action, extraTriggers?, extraActions?}]}` and the import consumes the same (`client/components/rules/rulesImportExport.js` L6, L17-38, L313) [S5]. It is board-independent (ids stripped) and exactly what a git-canonical rules file should be. REST `GET /api/boards/:boardId/rules` returns the same shape inline, so CI can produce/verify it too.
- **Import is append-only, non-idempotent, un-deduplicated** [V]: `importRules` creates everything, every time; there is no "apply diff" — reconciling means deleting stale rules first (UI, or REST DELETE for single-action rules) [S5].
- **Server-side rule history now exists upstream** [V]: every rule change through the REST routes or the methods is captured as a snapshot (rule+trigger+action+extras) in a `ChangeHistory` collection (`server/lib/ruleHistory.js` `withRuleHistory`/`ruleSnapshot`) — an audit trail, useful to tell whether the board drifted from git [S22].
- **Community practice: none found.** No third-party git-sync/reconcile tooling surfaced in the GitHub issue/PR searches or the SearxNG sweep [S15][S16]. The nearest existing practice is the lab's own `scripts/provision-board.py` offline action-plan engine (diff → additive apply) for lists/labels; the same "canonical JSON in git + explicit apply step" philosophy ports to rules, with the apply step UI-owned for anything with extras.

### Contradictions and how they were weighed

- *`api.py`/wiki vs code*: the generated docs and `api.py` never covered rules at all; the route source + `docs/API/Rules.md` @main agree with each other and with the lab's deployed MCP behavior — source code taken as authority (per the wekan-api skill's precedence order).
- *Card wording "extras … auto-ticking items dormant"*: precise — extras run and are read; only the `checkItem`/`uncheckItem` extras are inert; `addChecklistWithItems` extras are alive. Verified today; no conflict once separated.
- *cf-124 refs (v12.77–v13.06/`master`) vs today*: nothing regressed or moved — the two post-11-11 `rulesHelper` commits are unrelated, the branch was renamed `master`→`main`, and the lab pin advanced 12.77→12.99 — all earlier line-number claims re-confirmed at new line numbers (L1049/1060 → L1075/1086).

### Implications for the plan

1. **Keep the D7 boundary for rule application** and say it plainly to the owner: a Forgejo pipeline cannot apply the createCard rules file (extras) — **UI import stays the apply step**; the pipeline can watch/validate/diff the JSON and *alert*, not apply. If the owner's "alternative approach" is DDP scripting, that matches exactly the one technically-open door.
2. **The rules-file deliverable is feasible as data**: adding `Pre Plan Research` / `Post Plan Research` to the Lifecycle provision and dropping the HITL-mirror/`Follow-up cards created` entries is a pure items-list change to the `wekan-rules-1.0.0` artifact — works on today's engine (`addChecklistWithItems`), applied by human UI import. Pre-ticked states remain **impossible** via rule; kickoff defaults stay the mechanism (already the card's own conclusion).
3. **The auto-check follow-up card (D6) has its research answer**: rule-native auto-tick is not doable on any released/upstream WeKan (typo unfixed, unfiled, no ETA; two-stage trigger trick also dead). Achievable today only agent-side (`default_checked` / per-card REST `PUT {isFinished}`), which the new context rules restrict to explicit human requests. The card should record exactly that, and the 3-token upstream issue/PR option stays the owner's open decision (cf-124 D18).
4. **AD-177 ghost cleanup is solvable**: one `DELETE /api/boards/:b/cards/:c/checklists/:cl` per ghost checklist with the board token — a candidate owner-directed raw-REST leg (or a `wekan-mcp` `delete_checklist` tool extension, cf-124 §3a precedent); prevention (ask 1) remains the primary fix either way.
5. **Optional CI leg that IS safe**: a scheduled read job that `GET`s the board rules (or board export), diffs against the git artifact, and files/alerts on drift — read-only token (`wkp_`, `scope: read`), zero mutation risk.

### Open questions

1. Owner: does the "alternative approach" for rule application mean direct DDP/Mongo? If yes, the partial CI story changes shape (still never promise multi-action REST).
2. Owner: file the 3-token upstream issue/PR for `checkListId` now (twice-deferred: upgrade ticket 2026-10-26, cf-124 D18)?
3. Is a drift-alert read job (implication 5) wanted as part of this ticket's Forgejo ask, or does "pipeline that applies" strictly mean apply?

### Sources (fetched 2026-12-06)

- [S1] https://api.github.com/repos/wekan/wekan (default_branch=main) · https://api.github.com/repos/wekan/wekan/releases/latest (v13.46) · commits/main → `45a5e973eb`
- [S2] https://raw.githubusercontent.com/wekan/wekan/main/server/models/rules.js
- [S3] https://raw.githubusercontent.com/wekan/wekan/main/docs/API/Rules.md
- [S4] https://raw.githubusercontent.com/wekan/wekan/main/server/rulesButton.js
- [S5] https://raw.githubusercontent.com/wekan/wekan/main/client/components/rules/rulesImportExport.js
- [S6] https://raw.githubusercontent.com/wekan/wekan/main/server/apiMiddleware.js
- [S7] https://raw.githubusercontent.com/wekan/wekan/main/server/lib/activeUser.js
- [S8] https://raw.githubusercontent.com/wekan/wekan/main/server/apiAuthRoutes.js
- [S9] https://raw.githubusercontent.com/wekan/wekan/main/server/models/users.js
- [S10] https://raw.githubusercontent.com/wekan/wekan/main/server/personalApiTokens.js
- [S11] https://raw.githubusercontent.com/wekan/wekan/main/server/rulesHelper.js
- [S12] https://raw.githubusercontent.com/wekan/wekan/main/models/checklistItems.js
- [S13] https://raw.githubusercontent.com/wekan/wekan/main/imports/reactiveCache.js
- [S14] https://raw.githubusercontent.com/wekan/wekan/main/server/notifications/storedRulePlans.js
- [S15] GitHub search: https://api.github.com/search/issues?q=repo:wekan/wekan+checkListId · …+is:pr+checkItem · https://api.github.com/repos/wekan/wekan/commits?path=server/rulesHelper.js&since=2026-11-11T00:00:00Z
- [S16] global-searxng sweeps (checkListId typo; rules JSON import), 2026-12-06 — no relevant hits outside GitHub
- [S17] https://raw.githubusercontent.com/wekan/wekan/main/server/triggersDef.js
- [S18] https://raw.githubusercontent.com/wekan/wekan/main/server/models/checklists.js
- [S19] https://raw.githubusercontent.com/wekan/wekan/main/server/models/checklistItems.js
- [S20] https://raw.githubusercontent.com/wekan/wekan/main/models/exporter.js
- [S21] https://raw.githubusercontent.com/wekan/wekan/main/server/models/boards.js
- [S22] https://raw.githubusercontent.com/wekan/wekan/main/server/lib/ruleHistory.js
- [S-R] repo: `.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/RESEARCH.md` (2026-11-11 audit + its sources)
- [S-L1] repo: `services/home/prod/Chart.yaml` (pin 12.99.0) · [S-L2] repo: `containers/wekan-mcp/wekan_mcp/server.py` (route grep) · [S-CARD] CARD.yaml (AD-177 live-verified provisioning 2026-12-06)

RESULT
status: DONE
chunk: R1
files_changed: [.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/RESEARCH.md]
commands_run: [upstream state resolution (repo/releases/commits APIs => main@45a5e973eb, v13.46) => pass; raw-file fetch+grep of rules.js, rulesHelper.js, rulesButton.js, rulesImportExport.js, checklists.js, checklistItems.js (server+models), triggersDef.js, storedRulePlans.js, reactiveCache.js, exporter.js, boards.js, apiMiddleware.js, apiAuthRoutes.js, personalApiTokens.js, activeUser.js, ruleHistory.js, docs/API/Rules.md @main => pass; GitHub issue/PR + path-commit searches (checkListId=14 irrelevant, is:pr checkItem=0, rulesHelper since 11-11 = 2 unrelated) => pass; global-searxng sweeps => pass; local reads (wekan-api skill+overview, wekan-mcp server.py route grep, cf-124 RESEARCH/DECISIONS, Chart.yaml pin) => pass; zero writes outside RESEARCH.md, zero board writes]
deviations: none (storm fan-out collapsed into one session per launch; perspectives = the four evidence lanes; intermediates kept out of the ticket folder per scope)
friction: wekan.github.io/api 404s (docs moved — used repo docs/API + source as ground truth, per the wekan-api skill's precedence rule); `master`/`devel` branches are gone upstream (renamed `main`) so cf-124's refs needed re-anchoring before reuse
open_questions: 1) owner's "alternative approach" — is it DDP scripting (would reopen the apply story)? 2) file the 3-token upstream issue/PR for checkListId (twice-deferred)? 3) is a read-only rules-drift alert job in scope for the Forgejo ask?
next_suggested: planner — take R1's clear-NO as the D7 ruling input (artifact+runbook+human UI import; optional read-only drift job), shape the D6 follow-up card around the rule-native auto-tick impossibility, and note the AD-177 ghost cleanup as an owner-directed raw-REST (or wekan-mcp-extension) candidate.

---

## R2 — OpenCode V2 model discovery, the current-session model, subagent model semantics, and the durable route-id pattern

*Run 2026-12-06 by `agent-research` (serial round, ask R2 of the same plan round as R1). Host under research: OpenCode **v2.4.4** [X-L3], this session `ses_db395f148fferZMccNsdrt7Ug2` (agent `agent-research`, parent `ses_db3b54cc9ffez8ZDSgOcLdsLgr` = the coord named in `CARD.yaml`) [X-L4]. Sources are R2-local `[X*]`; R1's `[S*]` numbering is independent. **V** = verified (read at the doc/source, or executed against the live server/provider this run), **I** = inferred from cited verified facts.*

### TL;DR

1. **The incident is not a discovery bug, it is a live wiring bug.** `gpu-ai/qwen3.8-flash-next-radiance` is a *declared* id and a *valid llama-swap route key*, but the peer hop behind it is pointed at the `gpu-radiance-long-context` pod, whose engine only serves `qwen3.8-flash-next-radiance-long-context` [X-L7][X-L10]. The public id has been dead across **two** hop repoints (12-04 `…-i4r`, 12-06 `…-long-context`) [X-L2].
2. **No OpenCode-side check can catch it.** Catalog surfaces are config-derived; the provider's own `/v1/models` advertises the route key too. Only the backing engine refuses, **at the first model step — after the launch already returned a `sessionID`** [X-L2][X3]. That is why it reads as "agents keep getting this wrong" and why F4's silent child happened.
3. **"What am I running" has one exact answer**: `GET /api/session/$OPENCODE_SESSION_ID` → `data.model.{providerID,id,variant}`. Verified on this session: `gpu-ai` / `qwen3.8-flash-next-radiance-long-context` / `default` [X-L4][X-L5].
4. **The owner's new rule is OpenCode's documented default.** "A subagent … inherits the parent session's model when none is configured" [X2] — so "no Model(s) checked → current model" is implemented by *passing no model at all*, which needs zero catalog knowledge and structurally cannot drift.
5. **Stop hardcoding ids in prose.** 22 lines in 13 rulesync sources (×2 generated mirrors) carry the dead literal today [X-L12], including the scheduled reconciler's own runner model.

### Q1 — Served-model discovery: the sanctioned surfaces  **[V]**

| # | Invocation | Returns | Live provider state? |
|---|---|---|---|
| 1 | `opencode models` (run **in the project/worktree dir** — location-scoped) [X4] | one `provider/modelID` per line. Measured here: 503 lines, 104 `gpu-ai/…`, **includes** `gpu-ai/qwen3.8-flash-next-radiance` [X-L6] | **No.** Config/catalog-derived; never probes the endpoint |
| 2 | `opencode api GET /api/model --param 'location={"directory":"<abs>"}'` (opId `model.list`; optional `types`) [X6] | `Model.Info[]` for that location, each with `id`, `modelID`, `providerID`, `limit`, `variants` | **No** — same catalog as #1 |
| 3 | `… GET /api/model/default --param 'location=…'` [X5][X6] | the location's default `Model.Info` (measured for `/home/coder`: `openrouter/qwen/qwen4-35b-a3b`) [X-L8] | No |
| 4 | `… GET /api/provider` / `/api/provider/{providerID}` [X5] | providers + their model maps | No |
| 5 | `… GET /api/config` [X5][X6] | the merged config document — i.e. the *declared* ids | No |
| 6 | **`curl -s <provider baseURL>/v1/models`** (here `https://llama.spencerslab.com/v1/models`) | the OpenAI model list. Measured: **101 ids**, each with `status.value` (`loaded`/`unloaded`) and llama-swap's `meta.llamaswap.type` = `model` \| `alias` \| `peer` [X-L1] | **Yes** — the only live surface |
| 7 | *an agent-facing `models` tool* | **does not exist in V2's built-in catalog** — `shell`, `webfetch`, `subagent`, `execute`, `question`, `skill` … are documented, no model lister [X3]. Verified against this session's own catalog. Agents reach #1–#6 via `shell`/`fetch` | — |

Two operational gotchas, both measured [X-L8]: `GET /api/model` **without** `location` returns `{"location":…,"data":[]}` — silently empty, never an error; and `location` is an **object**, so `?location=/abs/path` answers `400 InvalidRequestError: Expected object at ["location"]`. Use `--param 'location={"directory":"…"}'`. Note also that `GET /v1/models/<id>` is **not** implemented by llama-swap (404 for every id, including served ones) [X-L1] — do not design a probe on it.

**Authoritative order when they disagree:** provider `/v1/models` (live) > `/api/model` / `opencode models` (declared) > skill/agent prose. **But the ordering has a proven ceiling**: `/v1/models` lists `radiance/qwen3.8-flash-next-radiance` as a routable peer [X-L1], and llama-swap really does resolve that unqualified name to the hop (peer.go: `PeerModelFQN = peerID + "/" + modelID`; `ResolvePeerModel` accepts "an unqualified model name provided by exactly one peer") [X11] — yet the request still failed, because **the engine behind the hop** validates the name [X-L2][X-L10]. A peers proxy therefore makes *advertised* ≠ *acceptable*, and no read-only surface closes that gap. Ultimate authority is a step that actually ran, i.e. the session record (Q2).

### Q2 — The current-session model, and one's own session id  **[V]**

```
GET /api/session/{sessionID}      →  data.model.providerID
                                      data.model.id
                                      data.model.variant
```

Verified on this live session [X-L4]: `model = {id: "qwen3.8-flash-next-radiance-long-context", providerID: "gpu-ai", variant: "default"}`, alongside `agent`, `parentID`, `projectID`, `location.directory`, and `metadata.variant` (`coord-local`). Note `model.variant` **is** present on the session record even when the config carries no variant — it reads `default`.

*Own session id, reliably:* the harness injects `OPENCODE_SESSION_ID` into every agent shell (this run: `ses_db395f148fferZMccNsdrt7Ug2`, plus `OPENCODE_BINARY`, `OPENCODE=1`, `OPENCODE_SERVER_USERNAME`/`PASSWORD` — the latter pair means raw `curl -u` against the server works without the CLI) [X-L5]. That is the sanctioned answer; do not scrape `session list` for "the newest".

*Per-message model info exists:* `GET /api/session/{id}/message` returns message infos each carrying their own `model` object plus `agent` and `type` — measured on a message of this session: `{id: "qwen3.8-flash-next-radiance-long-context", providerID: "gpu-ai", variant: "default"}` [X-L9]. So a mid-session model switch is auditable per turn, and a reconciler can prove what a run *actually* used rather than what it was asked to use. The matching durable events are `session.model.selected` / `Session.Message.ModelSelected`, and `POST /api/session/{id}/model` is the switch verb [X5].

### Q3 — Subagent model assignment  **[V]**

- **Format.** `provider/model` with an optional `#variant` (`openai/gpt-6.1-sol#high`). Grammar: provider ends at the *first* `/` and may contain neither `/` nor `#`; **the model part may contain further `/`** (so `gpu-ai/local/qwen3.8-27b` is well-formed); variant follows `#`; both ids are case-sensitive [X1][X2]. Expanded JSON form is also accepted: `{providerID, model, variant}` [X2] — this is the shape to use for generated/programmatic config.
- **Where the model comes from.** The V2 `subagent` tool takes **the agent ID, a short `description`, and a `prompt`** — it documents **no `model` argument** [X3]. Model resolution is: the *agent definition's* `model:`, else **inherit the parent session's model** — "A subagent uses its configured model, or inherits the parent session's model when none is configured" [X2]. A session's model is stored separately; selecting an agent by id does not change it [X2]. (Hosts may still expose an explicit per-launch override — this run's launch did — but it is not part of the documented V2 tool contract, and relying on it is what broke.)
- **Unknown id ⇒ hard failure, no fallback — and it is *late*.** Measured in the server log: `AI.Error: no model 'qwen3.8-flash-next-radiance' is served here (serving: qwen3.8-flash-next-radiance-long-context)` raised at `SessionStep.attempt` → `SessionRunner.runStep` → `drain`, once re-raised as `Session.StepFailedError` [X-L2]. Consequences: (a) the launch call has already returned a `sessionID`, so the parent sees *success* and the child produces nothing — F4's exact symptom [X-L13]; (b) there is no silent fallback to a default; (c) an unknown `#variant` likewise produces a model-resolution error [X1]. The phrase is absent from both the OpenCode binary and llama-swap `main` [X-L3][X-L12], and its `serving:` value equals the target pod's own `RADIANCE_SERVED_ID` [X-L10] — so the emitter is the engine pod (**I**, from those three verified facts).
- Nesting depth defaults to one; children always run in the background and report at idle [X3].

### Q4 — Why static literals drift, and the durable pattern

**Why it drifts (verified).** Auto-discovery exists for exactly three providers — Ollama, LM Studio, vLLM — each at its default address [X1]. A generic OpenAI-compatible provider (`gpu-ai` is `package: "aisdk:@ai-sdk/openai-compatible"` [X-L7]) has **none**: "define its provider package, endpoint, and **at least one model**" [X1]. Explicit `models:` is therefore mandatory here, and doubly so for context windows — a model not already in the catalog gets the fallback assumptions **"a 200,000-token context limit and 32,000-token output limit"** [X1], which is precisely the 200k fallback the repo fixes with per-row `limit.context`. Declared ids are static text; the *served* set is runtime state behind a proxy; those two drift by construction. On this lab the drift mechanism is specific and intentional: `peers.<name>.models` advertises a **public id** while `peers.<name>.proxy` is **repointed** to whichever lane is live (D28 → i4r, D35 → long-context), and the rules keep the `models:` byte "UNCHANGED — the public id … ride[s] untouched" [X-L10]. That is sound **only if the engine ignores the requested name**. The D35 note asserts exactly that — "the engine's chat handler reads the request's model field as ECHO-ONLY (v2.4.1 oai.cpp:552-555)" — and the 12-06 log line falsifies it for this call path (see Contradictions).

**Durable pattern, in priority order.**

1. **Keep declaring models explicitly, one row per real served id, and make the row's `modelID` byte-exact.** `modelID` is "the ID sent to the provider" while the map key is the selectable reference [X1]. That split is the lever: the **key** is a stable alias the skills may name, the **`modelID`** is the volatile wire id. A lane change is then one line in one file, not a prose sweep across 13 sources. llama-swap's own `aliases` / `useModelName` and `includeAliasesInList` are the provider-side equivalent [X13]; its debugging rule #1 is literally "Model 404s → ID mismatch between request and `models:` key" [X13].
2. **Treat `peers.<hop>.models` and `peers.<hop>.proxy` as one atomic change.** Repointing a hop without moving its advertised id is what created the dead route; the repo's own comment warns of the mirror image ("an id drifting here silently routes … to a dead hop") [X-L10].
3. **Discovery-first in agent instructions, with inheritance as the default.** Skills should name *routes*, not ids (below), and a run should learn its model from the session record rather than from a literal.
4. **Collapse the priority trios into `variants`.** Each of the seven radiance trios today is three map rows sharing one `modelID` and differing only in `body.priority` [X-L7]. The docs support exactly this with a `variants` array whose entries carry `settings`/`headers`/`body`, applied last after provider and model values, selected as `#variant` [X1]. One row + three variants removes 2/3 of the ids that can drift, and priority selection becomes `…#urgent` instead of a separate catalogue entry. (**I** — docs-verified shape, not exercised here; note the root `model` field "does not retain a variant", so variants must be chosen per session/run/agent, never as the config default [X1].)
5. `limit.context` stays a **client budget**, not a served guarantee — the repo already records both numbers and the knob-truth annotation [X-L7]; keep the pair stated at the row, per D47.

### Q5 — Repo check: what `gpu-ai` declares vs what is actually served, today

- **`.opencode/opencode.jsonc`** (project half, version-controlled) declares provider `gpu-ai` → `package: "aisdk:@ai-sdk/openai-compatible"`, `baseURL: https://llama.spencerslab.com/v1`, and the radiance rows at L727–L1022 — **`qwen3.8-flash-next-radiance` IS declared** (L727–733, `limit.context` 262144, `body.priority` 5), plus `-urgent`/`-low`, the `tp1`/`tp2`/`i4r` trios, and `qwen3.8-flash-next-radiance-long-context{,-urgent,-low}` at `limit.context` **524288** [X-L7]. `opencode models` reports **104** `gpu-ai/…` ids, 21 of them containing `radiance` [X-L6].
- **`~/.config/opencode/opencode.json`** (machine-global, read-only here) declares **only** `gpu-moe` (`baseURL: https://llama-moe.spencerslab.com/v1`) with **no radiance rows at all**, and `disabled_providers: [kilo, llama, opencode, spencerslab]` [X-L10]. So `gpu-ai` comes solely from the project file — which means a run outside this project/worktree has **no** `gpu-ai` ids.
- **Live provider, right now**: 101 ids; **no bare `qwen3.8-flash-next-radiance`**; peer lanes appear only in fully-qualified form — `radiance/qwen3.8-flash-next-radiance`, `radiance-long-context/qwen3.8-flash-next-radiance-long-context`, `radiance-i4r/…`, `radiance-q27/…`, `radiance-q27-tp2/…`, `radiance-q27-i4r/…`, `radiance-flash-tp1/…`, `strata/…` [X-L1].
- **Which lane is actually up**: `radiance-long-context` at `replicas: 1`; every other radiance lane at `replicas: 0` [X-L10]. That lane's engine has `RADIANCE_SERVED_ID = qwen3.8-flash-next-radiance-long-context`, and `peers.radiance` is repointed at its Service while still advertising `models: [qwen3.8-flash-next-radiance]` [X-L10]. `charts/llama-swap/tests/golden/gpu-ai.config.yaml` confirms the gpu-ai instance's own `models:` block carries **no** radiance id (peers only, strata) [X-L11].

**Verdict on the literal:** `qwen3.8-flash-next-radiance` is **valid in config and routable in llama-swap, but not served by anything today** — it is a dead public id. `qwen3.8-flash-next-radiance-long-context` is the **only** live radiance id and the one this whole run is executing on [X-L4]. The same is true of the sibling default `gpu-ai/qwen3.8-27b-radiance` (its lane rests, `replicas: 0`) — so `pipeline-kickoff`'s "Dense+Local → `qwen3.8-27b-radiance`" route is very likely dead too [X-L10][X-L12].

### The correct procedure (copy-pasteable)

```bash
# A. What am I running? (authoritative, works in any agent shell)
opencode api GET /api/session/"$OPENCODE_SESSION_ID" \
  | jq -r '.data.model | "\(.providerID)/\(.id)#\(.variant)"'
#   -> gpu-ai/qwen3.8-flash-next-radiance-long-context#default

# B. What does the provider ACTUALLY serve right now? (the only live list)
curl -s https://llama.spencerslab.com/v1/models | jq -r '.data[].id'

# C. What does OpenCode's catalog offer HERE? (config-derived, location-scoped)
opencode models | grep '^gpu-ai/'

# D. A route id is only launchable if it survives BOTH lists:
comm -12 <(opencode models | sed 's|^gpu-ai/||' | sort) \
         <(curl -s https://llama.spencerslab.com/v1/models | jq -r '.data[].id' | sort)
```

Then, at kickoff: resolve once → record → reuse (never re-poll per chunk). And the load-bearing rule, because D still cannot see a peers-proxy mismatch: **when the answer is "inherit", pass no model at all** — never re-declare the parent's id as a literal. After any launch that carried an explicit model, the parent must confirm the child lived (`GET /api/session/<childID>` → its `model` + absence of a `StepFailedError`); a child with no expected output file at a step boundary is failed, not pending (already adopted in F4 [X-L13]).

### Recommendation — how `pipeline-models` should express routes

1. **Replace id literals with route aliases**: `route:planning`, `route:code`, `route:runner`, `route:dense-local`, `route:flash-local`. The skill keeps a single mapping table alias → *candidate id(s) in preference order*; prose elsewhere names only the alias. Today's 22 literal lines become ~7 alias mentions.
2. **Resolve at kickoff, stamp the result.** The coord runs A–D once, picks each alias's live winner, and writes it into `STATE.json` (`resolved_models: {planning: "gpu-ai/…", …}, session_model: "…"`). Every later agent reads the resolution from `STATE.json`/`CARD.yaml` — files are the bus — so one resolution serves all chunks and a mid-run catalog change cannot split a run in half.
3. **Fallback ladder per alias**: exact id present in live catalog → a declared sibling of the same family that is live (compare `status.value`/`replicas`) → **inherit the coordinator's session model**, and comment on the card which rung was taken. Never launch on a rung the intersection rejected.
4. **Fix the literal that walks the board**: `.agents/loops/card-reconcile.md` `model: gpu-ai/qwen3.8-flash-next-radiance` is the scheduled runner and points at a dead id [X-L12] — the hourly tick itself is exposed. Owner input needed (it is an owner-ruled literal per cf-140 Q-A).
5. Regenerate: edit `.rulesync/` sources only, then `rulesync generate` and commit sources + generated mirrors together (Hard rule).

### Recommendation — "no Model(s) checked → the session's current model", mechanically

Implement it as **inheritance, not resolution** — the card's blank-Model(s) case then needs no catalog knowledge at all:

1. Kickoff reads `GET /api/session/$OPENCODE_SESSION_ID` and stores `session_model` in `STATE.json` (evidence, and what the RESULT/report cites).
2. If the Model(s) checklist has **no** checked item (and no `Priority`-class override): launch children **without** a `model` argument. V2 then inherits by design [X2] — no id, so nothing can drift, and the child provably matches the parent.
3. Delete the `default_checked` Model(s) behaviour already targeted by card item 2 — consistent, since a blank checklist is now a *meaningful* state (inherit), not a gap to paper over with `Qwen Dense`.
4. If an item **is** checked: map it to an alias (step 1 above) and validate against B/C before launch; on a miss, fall back to inherit and say so on the card.
5. For the reconciler's own spawn brief: pass the resolved alias, and keep the "no `Pipeline:*`/no Model(s) → inherit" case explicit in `boards` so the two skills cannot disagree.

### Contradictions and how they were weighed

- **D35 "engine is echo-only, the public id rides unchanged" vs the live log.** The 2026-12-05 prose [X-L10] asserts the requested model name is accepted and echoed (`v2.4.1 oai.cpp:552-555`); the 2026-12-06T16:29/16:57 server log shows that exact route refused, twice, by a pod whose `RADIANCE_SERVED_ID` is `…-long-context` [X-L2][X-L10]. **Runtime error beats prose** — the claim does not hold on OpenCode's path (`POST /v1/chat/completions` with tools). Either the engine changed or the receipt used another endpoint; the `serving:` value also equals the pod's served id on both dates, which is what a name-checking engine prints. The same error at 12-04/12-05 named `…-i4r` [X-L2] — so the route has been dead across both repoints, i.e. the echo-only property has never held for this client.
- **`opencode models` / config vs provider `/v1/models`.** The catalog says the id exists; the provider's list does not contain it at all (only the peer-prefixed FQN) [X-L6][X-L1]. Provider list wins for "served"; neither wins for "the engine will accept it" (Q1 ceiling).
- **The ask's premise of a `models` tool.** Not present in V2's documented or this host's actual tool catalog [X3]; discovery is `shell`/HTTP. Recorded so the plan does not build a step on a non-existent tool.
- **llama-swap docs unreachable this run.** `api.github.com/repos/{argon2004,mostlygeek}/llama-swap` and `raw…/docs/configuration.md` returned 404/401 [X-L12]; the authoritative `peers` prose was therefore **not** read. Grounding substituted: the upstream source file `internal/config/peer.go` (FQN + unqualified-resolution semantics) [X11] and the repo's own `llama-swap` skill [X13]. Flagged as the weakest evidence leg.

### Implications for the plan

1. **The card's model item has a concrete root cause, and it is not agent stupidity.** Chunk the fix as (a) context: discovery-first procedure + inheritance rule (this section's two blocks), and (b) **wiring**: `peers.radiance.models` no longer matches its proxy, or the public id is retired in favour of the lane's real id. (b) is a GitOps change in `services/gpu/prod/values.yaml`, outside the agent-context scope — flag it to the owner as the *only* change that makes `gpu-ai/qwen3.8-flash-next-radiance` work again; no amount of skill text can.
2. **Retire literals from all 13 sources, generated mirrors included** — `pipeline-models` (5 lines), `pipeline-kickoff` (2), `boards` (3), 7 `.rulesync/subagents/*.md` stage agents, `.rulesync/rules/overview.md` (→ `AGENTS.md`), both `.agents/loops/*.md`. Adopt alias→id table + `STATE.json` `resolved_models`.
3. **Design the new rule as "pass no model"**, per [X2]. This is the cleanest possible implementation of the owner's ask and needs no provider access; write it into `pipeline-kickoff`, `pipeline-models` and `boards` in one pass so the three cannot diverge.
4. **Add a reconcile duty**: the reconciler reads `data.model.{providerID,id,variant}` from each tracked session (`GET /api/session/:id`) — the answer to "the current model being used" — and per-message `model` objects make a run's actual model auditable [X-L4][X-L9]. Ban inferring it from prose or from a stale `STATE.json` field.
5. **Fold this into F4's rule.** A doomed child returns a `sessionID` and dies at step one, so "launch succeeded" is not a signal: check the deliverable **and** the child's session record. Make that an explicit coord step, not a lesson re-learned.
6. **Do not trust the config's radiance rows as a menu.** Every `-urgent`/`-low`/`-tp1`/`-tp2`/`-i4r` id whose lane is at `replicas: 0` is advertised but refuses (loud 502 at the peers hop, per the repo's own idle law). The plan should state the one live id explicitly, plus the two always-on CPU rows, and mark the rest opt-in-after-scale.
7. **Priority-as-variant is a real simplification** for the planner to consider (one row + `variants` carrying `body.priority`, selected `#urgent`) [X1] — fewer ids, one less drift surface. Owner ruling territory; do not bundle it silently with the context fix.
8. **Verify the sibling dead routes before shipping the table**: `gpu-ai/qwen3.8-27b-radiance` (Dense+Local route) sits on a `replicas: 0` lane and is very likely dead too [X-L10]; so is the `strata` family unless the cross-cluster hop is live.

### Open questions

1. **Owner (highest value):** restore `qwen3.8-flash-next-radiance` by fixing `peers.radiance.models` to the lane's real served id, or retire the public id and re-point the skills at `qwen3.8-flash-next-radiance-long-context`? The D28/D35 "repurpose a public id by repointing the proxy" mechanism does not survive a name-checking engine.
2. **Owner:** the scheduled runner literal in `.agents/loops/card-reconcile.md` is the dead id and is owner-ruled (cf-140 Q-A) — move it, and to which value? `pipeline-worker.md` stays byte-frozen by AGENTS.md; say explicitly whether that freeze outranks a dead model row.
3. Is `qwen3.8-27b-radiance` (Dense+Local) intended to serve at all right now, or should `pipeline-kickoff`'s D20 combination rule be marked opt-in?
4. Should the resolution step be a repo script (`scripts/resolve-model-route.sh`) so every coord runs identical logic, or prose the model follows? (Script is testable under this repo's pytest-per-directory convention.)
5. Do we want `limit.context` reconciled against the *live* lane at kickoff (262144 vs 524288 follows whichever lane answers), or is a per-row static figure still the ruling?

### Sources (R2-local [X*], fetched/executed 2026-12-06)

- [X1] https://opencode.ai/docs/models/ — variants `#variant`; `variants[]` with `settings`/`headers`/`body`; `modelID` alias indirection; generic OpenAI-compatible "…at least one model"; 200k/32k fallback assumptions; `disabled`; provider/model/variant grammar; `limit.input`/`limit.context` and compaction
- [X2] https://opencode.ai/docs/agents/ — subagent `model:` string + expanded `{providerID,model,variant}`; **"A subagent uses its configured model, or inherits the parent session's model when none is configured"**; session stores its model separately; `subagent` permission action
- [X3] https://opencode.ai/docs/tools/ — `subagent` tool inputs (agent ID, `description`, `prompt`; no `model`), always-background, returns `sessionID`, depth one; full built-in tool catalog (no `models` tool); `execute` Code Mode
- [X4] https://opencode.ai/docs/cli/commands/ — `opencode models` ("Lists every available model"), `opencode api GET …`, `session list/export`, `debug config`, `--standalone`, `service status`
- [X5] https://opencode.ai/docs/build/api/ — operation index incl. `GET /api/model`, `/api/model/default`, `/api/provider[/{id}]`, `/api/config`, `GET|PATCH /api/session/{id}`, `POST /api/session/{id}/model`, `GET /api/session/{id}/message`; schemas `Session.Info`, `Model.Info`, `Session.Message.ModelSelected`, `SessionStats.ModelUsage`, `UnsupportedModelError`, `ModelNotFoundError`
- [X6] https://opencode.ai/docs/openapi.json — `model.list(location?, types?)`, `model.default(location?)`, `provider.list(location?)`, `config.get(location?)`, `session.get(sessionID)`
- [X7] https://opencode.ai/docs/llms.txt — V2 doc index (version policy: V2 docs authoritative)
- [X-L1] live `GET https://llama.spencerslab.com/v1/models` → 101 ids; peer entries as `<peer>/<model>` FQNs with `meta.llamaswap.type: peer`; `local/qwen3.8-27b` + `qwen3.8` as `type: alias`; no bare `qwen3.8-flash-next-radiance`; `GET /v1/models/<id>` → 404 for all three probed ids
- [X-L2] `~/.local/share/opencode/log/opencode.log`, grep `is served here` → 2026-12-04T04:00:06Z ×2 and 2026-12-05T18:28:41Z/18:30:03Z `AI.Error: … (serving: qwen3.8-flash-next-radiance-i4r)`; 2026-12-06T16:29:36Z `Session.StepFailedError` and 16:57:07Z `AI.Error`, both `(serving: qwen3.8-flash-next-radiance-long-context)`; frames `SessionStep.attempt` / `SessionRunner.runStep` / `SessionRunner.drain`
- [X-L3] `opencode --version` = v2.4.4; binary string audit: `served here` absent as a model error, `model_not_found` / `ModelNotFoundError` / `UnsupportedModelError` present
- [X-L4] `opencode api GET /api/session/ses_db395f148fferZMccNsdrt7Ug2` → `data.model.{id,providerID,variant}`, `data.agent`, `data.parentID`, `data.projectID`, `data.location.directory`, `data.metadata.{provider,variant}`
- [X-L5] agent-shell environment: `OPENCODE_SESSION_ID`, `OPENCODE_BINARY`, `OPENCODE`, `OPENCODE_SERVER_USERNAME`, `OPENCODE_SERVER_PASSWORD`
- [X-L6] `opencode models` in the ticket worktree → 503 lines; `grep -c '^gpu-ai/'` = 104; 21 `radiance` ids incl. the bare one; no `<peer>/<model>` FQNs
- [X-L7] repo `.opencode/opencode.jsonc` — `providers.gpu-ai` L86–L1145 (`package: "aisdk:@ai-sdk/openai-compatible"`, `baseURL` L91); radiance rows L727–L1022; bare row L727–733; `…-long-context` rows L1002–1022 (`limit.context` 524288); trio shape = shared `modelID` + `body.priority`
- [X-L8] live API probes: `GET /api/model` (no `location`) → `data: []`; `?location=<string>` → `400 InvalidRequestError "Expected object at [\"location\"]"`; `--param 'location={"directory":"/home/coder"}'` → 399 models, `location.directory: /home/coder`, `gpu-ai` count 0 (wrong location → silently non-matching catalog)
- [X-L9] `GET /api/session/$OPENCODE_SESSION_ID/message` → 28 items, each `info.model = {id, providerID, variant}` + `agent`, `type`, `snapshot`
- [X-L10] repo `services/gpu/prod/values.yaml` — `peers.radiance` proxy `http://gpu-radiance-long-context…:8000` with `models: [qwen3.8-flash-next-radiance]` and the D28/D35 comment brackets; `peers.radiance-long-context` `models: [qwen3.8-flash-next-radiance-long-context]`; `radiance-long-context: replicas: 1` (L3561) vs `replicas: 0` for `radiance` L1713, `radiance-q27` L2154, `radiance-flash-tp1` L2471, `radiance-q27-tp2` L2685, `radiance-q27-i4r` L2866, `radiance-i4r` L3109; `RADIANCE_SERVED_ID=qwen3.8-flash-next-radiance-long-context` L3607-3608
- [X-L11] repo `~/.config/opencode/opencode.json` — provider `gpu-moe` only, zero radiance rows; `disabled_providers: [kilo, llama, opencode, spencerslab]`
- [X-L11b] repo `charts/llama-swap/tests/golden/gpu-ai.config.yaml` — `models:` block has no radiance id; `peers:` = `strata` only (L1374–1385)
- [X-L12] blast-radius grep for the bare literal in `.rulesync/` + `.agents/loops/` → 22 lines / 13 files: `rules/overview.md` 1, `skills/boards/SKILL.md` 3, `skills/pipeline-kickoff/SKILL.md` 2, `skills/pipeline-models/SKILL.md` 5, `subagents/{0-pipeline,1-feature-generation,2-dependency-map,4-tdd,5-write-code,7a-docs-user,7b-docs-dev}.md` 7, `loops/{card-reconcile,pipeline-worker}.md` 4. Negative checks: `"served here"` absent from llama-swap `main` tarball; `api.github.com/repos/{argon2004,mostlygeek}/llama-swap` and `raw…/docs/configuration.md` → 404/401 this run
- [X-L13] ticket `FRICTION.md` F1 (the incident + the workaround used) and F4 (silent successful-but-empty child)
- [X-L14] ticket `CARD.yaml` (AD-178 request text lines 30–40; Model(s) checklist has `Qwen Flash` + `Local (gpu-ai)` checked)
- [X11] https://raw.githubusercontent.com/mostlygeek/llama-swap/main/internal/config/peer.go — `PeerModelFQN` = `peerID + "/" + modelID`; `ResolvePeerModel` accepts an exact FQN **or an unqualified name provided by exactly one peer**; `ValidatePeerNamespace`; peer `models:` accepts literal ids plus `add <regex>` / `remove <regex>`
- [X13] repo `skills/llama-swap/SKILL.md` — `peers` proxies remote llama-swaps or any OpenAI-compatible provider with per-peer `models`/`filters`; `aliases` globally unique (impersonate a fixed client name); `includeAliasesInList`; debugging rule 1 "Model 404s → ID mismatch between request and `models:` key, or an inactive profile pin"; `/v1/models` in the HTTP surface

RESULT
status: DONE
chunk: R2
files_changed: [.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/RESEARCH.md]
commands_run: [opencode --version => v2.4.4; opencode models => 503 lines / 104 gpu-ai (pass); opencode api GET /api/session/$OPENCODE_SESSION_ID => model.{id,providerID,variant} verified (pass); opencode api GET /api/session/$OPENCODE_SESSION_ID/message => 28 msgs, per-message model verified (pass); opencode api GET /api/model + /api/model/default + /api/provider with and without location => empty/400/object-form behaviours measured (pass, no server mutation); GET https://llama.spencerslab.com/v1/models => 101 ids enumerated (pass); GET /v1/models/<id> x3 => 404 (pass, negative result); server-log grep "is served here" => 6 hits / 3 dates (pass); binary string audit for the error phrase => absent (pass); llama-swap main tarball + internal/config/peer.go read => FQN semantics grounded (pass); GitHub API/raw probes for llama-swap docs => 404/401 (fail, documented as the weak leg); repo greps: .opencode/opencode.jsonc, ~/.config/opencode/opencode.json, services/gpu/prod/values.yaml replicas+peers, charts/llama-swap golden config, blast-radius grep => pass; storm fan-out collapsed into this session; zero writes outside RESEARCH.md, zero board writes, zero provider mutations]
deviations: Ran the STORM loop serially as five evidence lanes (docs / live server API / provider+engine / repo wiring / incident forensics) instead of a subagent fan-out — this session is itself a subagent and cannot launch children (V2 depth one [X3]). Kept R1's section byte-identical and appended with a separator per the role contract. Went beyond the ask's framing in one direction: the root cause turned out to be live GitOps wiring (`peers.radiance` proxy vs its advertised id), not a discovery-surface gap; reported it because the context fix alone cannot restore the id.
friction: api.github.com/raw.githubusercontent for both llama-swap repo spellings returned 404/401 this run (wekan fetches of the same shape worked earlier the same day), so the upstream `peers` prose could not be read — recovered via the source file in a tarball plus the vendored llama-swap skill. `GET /api/model --param location=…` silently resolved to $HOME rather than the passed directory, so the location-scoped catalog could not be pinned to this worktree (recorded as a procedure gotcha; `opencode models` from cwd is the reliable path). The ask's premise of an agent-facing `models` tool does not hold in V2 — answered as a verified negative.
open_questions: 1) owner: fix `peers.radiance.models` to the live served id, or retire the public id and re-point skills at `-long-context`? (the only change that actually revives the literal) 2) owner: move the dead runner literal in `.agents/loops/card-reconcile.md`, and does the `pipeline-worker.md` byte-freeze outrank a dead model row? 3) is `qwen3.8-27b-radiance` (Dense+Local route) meant to serve now, or mark opt-in? 4) resolution logic as a testable `scripts/resolve-model-route.sh` or as skill prose? 5) reconcile `limit.context` against the live lane at kickoff, or keep per-row static figures?
next_suggested: planner — take R2 as the input for the model-routing chunks: (a) adopt the copy-pasteable discovery procedure + the "pass no model to inherit" implementation of the blank-Model(s) rule across `pipeline-models`/`pipeline-kickoff`/`boards`, (b) convert the 22 literal sites to alias→id routes with a kickoff-time `resolved_models` stamp in `STATE.json`, (c) add the reconciler's `GET /api/session/:id` → `data.model` duty, and (d) raise the `peers.radiance` models-vs-proxy mismatch to the owner as a separate GitOps decision it alone can rule.


---

## R3 — Programmatic rule-extras writes: DDP inside `wekan-mcp` vs a Meteor SDK, with the full alternative menu

*Run 2026-12-06 by `agent-research` (follow-up ask R3, serial round per D9). Owner question: **"Can you do more research, this time on what it'd take to add that to the MCP server? Or would something like a Meteor SDK make more sense?"** Upstream anchors: wekan/wekan `main` @ `45a5e973eb` (v13.46 era, same SHA R1 pinned today) **and** the deployed tag `v12.99` (chart 12.99.0 per R1 [S-L1]) — this round deliberately read BOTH, because DDP method availability is what the lab actually runs. Method names/arg shapes below were fetched byte-for-byte from those refs; Meteor internals from `meteor/meteor` `devel` (the deployed tag is `METEOR@3.6-rc.1`, same DDP package family [T15]). Sources are R3-local `[T*]`; R1 `[S*]` and R2 `[X*]` numbering independent. **V** = verified (read at source / executed), **I** = inferred from cited verified facts.*

### TL;DR

1. **The UI's "Rules → Import JSON" is nothing more than a sequence of DDP method calls** — `rules.createRule(boardId, title, trigger, action)` then one `rules.addPart(ruleId, 'action'|'trigger', doc)` per extra — and the **rules wizard uses the same methods**. A scripted DDP client does byte-identical writes to the UI; there is no hidden fourth write path [T1][T2][T3].
2. **Route A (DDP leg inside `wekan-mcp`) is the only route that fits the lab**: ~400–500 LOC, ONE new dependency (`websocket-client`, maintained), reuses the server's existing login-minted token — WeKan's `POST /users/login` writes the *same* `services.resume.loginTokens` store the DDP `login {resume}` handler reads, so no password ever reaches the DDP layer [T12][T13][T14]. The full `rules.*` method family already exists at the **deployed** v12.99 tag [T16].
3. **Route B (Meteor SDK / existing DDP client libs) is dead on arrival**: every DDP client library found last moved 2014–2019 (node `ddp-client` 2015, `ddp.js` 2017/2018, `python-ddp` 2015/2016, `pyddp`/`ddp_asyncio` 2018, ruby `asteroid`-era tools gone); none is tested against Meteor 3.x accounts (2FA brakes, version negotiation, resume changes). There is **no official external Meteor SDK** — the official `ddp-client` is Meteor-package-internal (`@meteorjs/ddp` does not exist on npm, verified negative [T17]). Hand-rolled DDP (~1 message vocabulary, 4 message types) is *smaller* than taming any of them.
4. **Even with writable extras, auto-TICK stays impossible**: the `checkListId` typo sits in the **execution** path (`rulesHelper.js` L1075/L1086, re-verified today at `main`, unchanged since R1 ran hours ago) and in `storedRulePlans.js` — a DDP-written `checkItem` extra is stored perfectly and fires as a silent no-op, exactly like the UI-written one. DDP unlocks checklist *provisioning/vocabulary* automation only [T5].
5. **Verdict: the follow-up card should carry Route A, scoped honestly** (apply/vocabulary automation, not auto-tick), plus two cheap upstream issue filings (extras-over-REST feature request — currently **nobody has filed it** — and the 3-token typo fix). Playwright stays a one-off owner-triggered fallback; raw Mongo writes stay ruled out, and in THIS lab even more so (FerretDB + no oplog → polling-only reactivity) [T23].

### Q1 — DDP fundamentals for this exact case

**Connection.** Meteor serves DDP over a websocket at the site root plus path `/websocket`: `toWebsocketUrl(url) = translateUrl(url, 'ws', 'websocket')` — so `wss://<WEKAN_BASE_URL-host>/websocket` (https→wss) [T6]. Handshake (Meteor 3.x ddp-client, which the deployed `METEOR@3.6-rc.1` matches [T15]): client opens the socket and sends `{"msg":"connect","version":"1","support":["1","pre2","pre1"]}` (resume adds `session`+`receivedCount`); server answers `{"msg":"connected","session":"…"}`; version-negotiation failure arrives as `{"msg":"failed"}` and the client retries at the proposed version [T7][T8]. Keepalives: client heartbeat 17 500 ms interval / 15 000 ms timeout (server also pings; a `ping` is answered with `{"msg":"pong","id":…}`) [T9][T7].

**Method call.** `{"msg":"method","id":"<client-id>","method":"<name>","params":[<positional args>]}` → server responds `{"msg":"result","id":…,"result":…}` (or `"error":{…}`) plus `{"msg":"updated","fields":{"methodId","resultId"}}` [T9]. Subscriptions are NOT needed for a pure method writer [T9].

**Login.** A method's `this.userId` gate (every `rules.*` write method checks it — see table) requires logging in on the connection first. The DDP method is literally named `login` (`accounts._attemptLogin(this, "login", …)`) with two relevant option shapes [T10][T11][T12]:
1. **Password**: `params:[{"user":{"username":"bot"}|"<user>","password":{"digest":"<hex SHA-256 of password>","algorithm":"sha-256"}}]` — the client-side hash is `Accounts._hashPassword` [T10]. (Selector accepts username, email, or `{id}`; the server bcrypt-verifies over the digest.)
2. **Resume**: `params:[{"resume":"<token>"}]` — the server hashes the token SHA-256 and looks it up in `services.resume.loginTokens.hashedToken` [T11][T12].

(WeKan adds REST-side brakes only: `authn.password-login-disabled` and a per-account failure delay on `POST /users/login` [T13]; a REQUIRE_2FA account is refused a REST token [T13] — the lab's service user works over REST today, so neither blocks us [V-local].)

**Key reuse fact for this lab [V]:** WeKan's REST login mints exactly a Meteor resume token — `Accounts._generateStampedLoginToken()` + `insertActiveLoginToken`, which pushes `{hashedToken: Accounts._hashLoginToken(token), when}` into `services.resume.loginTokens` ([T13][T14], both at `main` and at tag `v12.99`), the *same store* the DDP `resume` handler queries [T12]. So the token `wekan_mcp/wekan.py` already holds is directly `login {resume: <token>}`-able over DDP — no extra credential. And the lab set `ACCOUNTS_COMMON_LOGIN_EXPIRATION_IN_DAYS: "10950"` (~30 y) for the service token [T23], so a long-lived DDP resume session is realistic. Watch the rate limiter: Meteor's default DDPRateLimiter rule caps `login` at **5 calls per 10 000 ms** [T12] — a reconnect loop must back off.

**The `rules.*` method manifest** — fetched in full from `server/rulesButton.js`, present **with the identical eight-method surface at both `main` and the deployed `v12.99` tag** [T1][T16]:

| DDP method (positional args) | Gate | Writes | Returns |
|---|---|---|---|
| `rules.createRule(boardId, title?, trigger: Object, action: Object)` | `board.hasAdmin(this.userId)` | Trigger+Action+Rule inserts; strips caller `_id`s; action `boardId` = destination-board semantics (#5536/#6472); untitled rules auto-named (#4294) | `{_id, triggerId, actionId}` |
| `rules.updateRule(ruleId, title?, trigger, action)` | board admin | **in-place content replace** of primary trigger/action (#2713), shared components privately copied; `withRuleHistory` | `{_id, triggerId, actionId}` |
| `rules.addPart(ruleId, kind, doc)` — `kind ∈ {'trigger','action'}` | board admin | inserts doc into Triggers/Actions and `$push`es its id onto `extraTriggerIds`/`extraActionIds`; cap `MAX_EXTRA_RULE_PARTS = 10` → `too-many-rule-parts` error; a button can never be an extra trigger; `withRuleHistory` | `{_id: ruleId, partId}` |
| `rules.removePart(ruleId, kind, partId)` | board admin | `$pull` from the extra array; deletes the part doc if no rule references it anymore; `withRuleHistory` | `{_id: ruleId}` |
| `rules.deleteRule(ruleId)` | board admin (via `canDeleteBoardRule`) | removes rule + trigger + action with history | `{_id}` |
| `rules.setEnabled(ruleId, enabled: Boolean)` | board admin | flips `enabled` only — pause/resume keeps every part | `{_id, enabled}` |
| `rules.runButton(ruleId, cardId?)` | user + list-permission gate | runs a button rule now | `true` |
| `rules.importWrikeWorkflow(boardId, text)` | board admin | Wrike-workflow importer (lists+rules) | summary |

**Ordering / re-sort [V, verified negative]:** there is **no reorder method**. Execution order is fixed as `[actionId, ...extraActionIds]` (deduped) by `ruleActionIds`, extras run "after the rule's others, in order" ($push append order) [T4]. Re-ordering means `rules.removePart` + `rules.addPart` round-trips. The five-checklist rule fits the cap (5 ≤ 10) [T4].

**What the UI does when importing** (this is the script's spec, [T2] `rulesImportExport.js` `importRules`): per entry → `Meteor.call('rules.createRule', boardId, title, normalizeTrigger(stripDoc(trigger)), stripDoc(action))`, then sequentially per extra → `Meteor.call('rules.addPart', created._id, 'trigger'|'action', stripDoc(doc))`. `stripDoc` removes `_id/boardId/createdAt/modifiedAt/updatedAt`; **`normalizeTrigger` — the `'*'` wildcard defaulting over `TRIGGER_MATCHING_FIELDS` (`userId, username, cardTitle, listName, oldListName, swimlaneName, checklistName, checklistItemName, labelId, attachmentName`) — runs CLIENT-side on the method path** (the REST route normalizes server-side instead, R1 [S2]). A DDP writer MUST replicate it or triggers silently never match (#6472 lesson) [T2].

**Does the `checkListId` typo touch the write path? No — only execution. [V]** The write methods store docs verbatim; `rulesButton.js` contains no `checkListId` usage at all. The defect is in the action runner: `performAction` queries `ReactiveCache.getChecklistItem({title, checkListId: …})` (capital-L) at `server/rulesHelper.js` **L1075/L1086** against stored items keyed `checklistId` (`models/checklistItems.js` L55) — the selector can never match → `checkItem`/`uncheckItem` are silent no-ops; `storedRulePlans.js` L1747 keeps the same typo in the durable-plan capture (re-verified today, same anchors R1 recorded hours ago — F6 drift risk is low within a day) [T5]. By contrast `addChecklistWithItems` inserts items with correct `checklistId` (L1113-1132) and lives. **Therefore: a DDP-written rule EXECUTES exactly what a UI-written rule executes — checklist provisions fire, `checkItem` extras stay dormant. Writing extras does not resurrect auto-tick; and it newly breaks nothing either (same code the UI already drives).**

### Q2 — Route A: implement it in `wekan-mcp`

**What the server already has** [V-local, T21]: `WekanClient` with `WEKAN_BASE_URL` + `WEKAN_TOKEN` or `WEKAN_USERNAME`/`WEKAN_PASSWORD` (startup `POST /users/login` mint, single re-mint on 401, token never a tool parameter); typed 41-tool FastMCP surface (`@mcp.tool`+`@_write_tool` count = 41, matching README "41 typed tools" and the skill tier table 41 = 20 reads + 21 writes [T21][T22]); `WEKAN_MCP_READ_ONLY=true` registers no write tools at all (absent from `tools/list`, uncallable) [T21]; `list_rules`/`get_rule` already pass extras through as REST returns them [T21]; deps `fastmcp>=4.1,<5` + `httpx>=0.27,<1` only [T21].

**The gap is transport, not auth.** httpx does not do WebSockets (open tracking issue encode/httpx#304 [T20]), so one new dep is unavoidable. Options: `websocket-client` 1.9.2 (2026-08) — sync, matches the server's synchronous tool handlers; `websockets` 17.4 (2026-10, needs py≥3.11 — the image is `python:3.15-slim`, fine, but async); `httpx-ws` 0.10.0 (2026-11) — shares the httpx stack but is still 0.x. **Pick `websocket-client`** [maintained-ness V [T19]; suitability judgment I].

**Tool design** (naming per the brief's `update_rule_extras`/`set_rule_actions`):
- `apply_rules(board_id, rules[])` — mirror of `importRules`: per entry `createRule` + sequential `addPart`, client-side `stripDoc`+`normalizeTrigger` copied from [T2]. Append-style like the UI import itself (which is non-idempotent — dedupe stays with the caller).
- `update_rule_actions(board_id, rule_id, extra_actions[])` — reconcile ONE rule's extras in place: `removePart` the stale ids, `addPart` the new docs in order (rule id and primary trigger/action survive). This is the verb the vocabulary change on this ticket needs (Pre/Post-Plan-Research items, drops).
- Both are **`@_write_tool`** → automatically invisible on the readonly tier; on `dev-boards`/admin tiers they behave like `create_rule` (login-minted board-admin identity — the same identity that already created the proven single-action rules on AI-Dev [T22]). Verify-after-write is free: re-`get_rule` over REST and diff extras.

**Change surface, honestly estimated** [I from the cited files]: new `wekan_mcp/ddp.py` ~250–350 lines (socket open, connect handshake with version '1', `login {resume}` with password-digest fallback, id-correlated `method` calls with timeouts, ping/pong + single reconnect-with-backoff respecting the 5/10 s login limiter [T12]); +2 tools ~120–150 lines in `server.py`; `pyproject.toml` +1 dep; README/skill docs; image rebuild through the existing `containers/` Forgejo CI lane + ToolHive MCPServer redeploy [V-local AGENTS.md]. Class: **S→M chunk (~400–500 LOC)**, not a project.

**Risks**: (1) *undocumented signatures* — the method set churned recently (`createRule` added for #5536, import re-pointed #6472, both within v12.x) and can move again on WeKan upgrades; mitigation: the UI is pinned to the same methods, so a rename breaks UI and script together — loud, not silent — and the tool's error path surfaces `Meteor.Error` details. (2) *wildcard-normalization drift*: upstream adds a matching field → the copied `TRIGGER_MATCHING_FIELDS` list silently under-defaults; mitigation: re-read the array from upstream at each WeKan bump. (3) *session lifetime*: resume-token expiry effectively never (10950 d [T23]); DDP reconnect+resume otherwise, REST 401 re-mint unchanged. (4) *blast radius*: a bad multi-action createCard rule degrades **every card creation on the board the pipeline intake depends on** — keep the additive shape (never touch the primary action of rules you didn't author), rely on upstream `withRuleHistory` audit snapshots on every method write [T1], and (doctrine) keep applies owner-directed. (5) The **DDP posture of the service user was never probed** (rule rows carry `source-only` stamps); first fire must prove board-admin over DDP on a scratch rule.

**Doctrine fit**: the 41-tool surface already carries `create_rule`/`update_rule`/`remove_rule` (two writes + one bounded destructive) — rule authoring is INSIDE the doctrine; the transport was the platform limit [T21][T22]. The two new tools are bounded rule writes, not entity deletions: the doctrine (bounded destructive ops, entity deletion excluded) holds unchanged; the tier table goes 41→43 (42 if only `apply_rules` ships first). **Docs/skill surface to update when it ships**: `containers/wekan-mcp/README.md` (tool count, DDP note), `skills/wekan-mcp/SKILL.md` tier table + `references/call-shapes.md` rows + the "Surface deliberately absent" text, `skills/wekan-api/references/rest-api-overview.md` rules section (extras: REST-read-only, DDP-writable — cross-reference), `skills/wekan-board-provision/SKILL.md` L151-162 + `scripts/provision-board.py` docstring ("creatable only through the UI wizard" → "…or the MCP rule tools"), `.rulesync/skills/boards/SKILL.md` cutover wording, and the tool-registry pins (`tests/wekan-board-provision/board-provisioning.sh:111-112` per EXPLORE A1). The standing **cf-124 D11 doctrine** ("rules artifacts modify-only, never applied by an agent") and D7's boundary are *doctrine*, and R3 removes only the technical half — widening it is the owner's ruling, not the implementer's.

### Q3 — Route B: a Meteor SDK / existing DDP client library

Surveyed via npm registry, PyPI, GitHub API and a `global-searxng` sweep (queries: wekan rules automation CLI; DDP clients python/rust/go; external meteor clients; ddp npm), 2026-12-06 [T17][T18][T26]:

| Library | Lang | Last activity | Status for us |
|---|---|---|---|
| `ddp-client` (npm, hharnisc/node-ddp-client) | node | npm 0.1.2 **2015-08**; repo push **2017-02** | predates Meteor 1.3+ entirely |
| `ddp.js` (npm, mondora/ddp.js) | node | npm 2.2.1 **2017-10**; repo push **2018-03** | unmaintained ~8 y |
| `python-ddp` (PyPI / hharnisc) | py | 0.1.5 **2015-04**; repo push 2016-05 | unmaintained ~10 y |
| `pyddp` (foxdog-studios), `ddp_asyncio`, `insiight/ddpclient` | py | 2018-03 / 2018-06 / 2019-01 | all dead |
| `pymeteor` (PyPI) | py | 0.0.5 **2014** | not a DDP client anyway |
| `ddp` (PyPI) | py | 0.16 (2015) | name-squatter — "process vtr files" (verified negative) |
| `asteroid` (ruby) | rb | referenced only as *gone* in the Meteor forum thread on DDP-client alternatives [T18] | dead |
| `@meteorjs/ddp`, Rust `ddp` crate (0.0.3 stub on docs.rs) | — | none usable (verified negatives) | — |
| **WeKan-specific** rules/API wrapper | — | **none found** (sweep + R1 "community practice: none found" [S16]) | — |

Protocol support: all are DDP "1"-era clients — DDP v1 itself is unchanged (the modern client still *proposes* '1' first [T8]), so several would probably still interoperate — but none handles the Meteor 3.x accounts surface as it now ships (2FA brakes, the HttpOnly-cookie resume option [T11], the `support`-field version negotiation [T7] all postdate them), none is tested against a current server, none is CI-viable unattended. **"Meteor SDK" in the official sense does not exist for external clients**: Meteor's own ddp-client is package-internal to the build toolchain (its `.npm` vendoring is a build stub, not a published library [T27]) — you'd import the whole Meteor toolchain to get a websocket. **Verdict [I from V rows]: hand-rolled DDP (one file, four message types, three methods) is strictly smaller and safer than taming any listed library. There is no SDK-shaped middle ground.**

### Q4 — Route C: the alternatives, evaluated for the full menu

**(a) Headless browser (Playwright) against the Rules UI.** Mechanically it lands the *same* `rules.createRule`/`addPart` calls (Q1) — it is "reach DDP via a 200 MB browser", with Blaze/i18n/popup fragility (`.js-rules-import-text` textarea, the Rules → Import/Export popup, Meteor subscription timing, rate-limited form login) [T2][T3]. It exists in the lab fleet (`global-playwright`/`dev-playwright`, AGENTS.md MCP table), so **a one-off, owner-triggered apply through an interactive agent session needs zero new code today** — that is its honest niche (and even then it re-runs the import as append-only [T2], the exact property the scripted `update_rule_actions` improves). It is NOT machinery for recurring applies or CI shape: no headless-cred story in Forgejo runners, selectors churn with UI work, failures are timeouts on a UI with no API contract. **More fragile than A, same wire result → rejected as machinery.** [I from V rows]

**(b) Direct MongoDB write to `rules`+`triggers`+`actions`.** R1 already ruled it out (bypasses SimpleSchema, wildcard normalization, rule-history capture) [S2][S22]; R3 adds the lab-specific aggravators: the deployed DB path is **FerretDB-backed with a standalone `mongodb://home-mongodb:27017` URL and `MONGO_OPLOG_URL` commented out** (`METEOR_REACTIVITY_ORDER: "oplog,polling"`, changeStreams variant commented too [T23]) — Meteor's oplog tailer cannot run against a non-replica-set FerretDB, so publications fall to **polling**: a raw-inserted rule reaches the engine's live `findOneAsync` reads (server ReactiveCache is a passthrough, R1 [S13]) but UI/publication freshness lags, and a hand-built `extraActionIds` reference into a malformed Action doc (the #6472 hand-written-JSON failure class — matching fields absent → the rule never fires) lands with zero validation error and zero history entry [T2][T23]. **No.**

**(c) Upstream feature request / small patch.** Searched today [T24]: `repo:wekan/wekan "rules api" in:title` → **0**; `extraActions` → **0**; open `rule REST` → **0**; body search `REST rules` → 31 hits, top-10 all unrelated; the `checkListId` typo remains unfiled (R1 [S15]). **The REST-extras gap has never been asked upstream**, and the maintainer team (which shipped #5536/#6472/#4294 precisely to centralize rule writes server-side) is the natural audience for a ~30–60-line PR letting REST POST/PUT reuse the `rules.createRule`/`addPart` logic. WeKan releases extremely fast (v13.46 published the same day R1 pinned [S1]), but merge/ETA is not something a plan can depend on. The **3-token typo filing is cheaper and higher-value** (it gates auto-tick for everyone; cf-124 D18 has twice deferred this owner call). Note: upstream fixes *application* and *ticking* independently — extras-over-REST never fixes `checkItem` execution.

### Recommendation (decisive)

**The follow-up card carries Route A: a DDP write leg inside `wekan-mcp`** — new `wekan_mcp/ddp.py` (hand-rolled, `websocket-client`, resume with the existing login-minted token) plus `apply_rules` and `update_rule_actions` as `@_write_tool` registrations, with read-after-write verification through the existing REST reads. Reject Route B outright (every library 8–11 y dead; a "Meteor SDK" for external clients does not exist). Keep Playwright only as the zero-code one-off fallback an owner can trigger today. File the two upstream issues alongside (typo fix + extras-over-REST request) so an eventual upstream landing RETIRES the DDP leg — that is the plan's exit ramp from protocol risk.

Why A, against the owner's own frame: **maintenance cost** — one bounded file with 4 message types + 3 methods, vs a browser stack or a museum library; **upgrade fragility** — pinned to the same methods the UI itself calls (breaks loudly together, never silently); **blast radius** — identical to clicking Import in the UI (same methods, same board-admin identity, same `withRuleHistory` audit trail), and the readonly-tier posture is untouched because DDP writes ride the `_write_tool` gate; **goal fit** — it delivers the owner's actual asks: rule *application* becomes a scripted, auditable step instead of UI clicking, vocabulary changes land via `update_rule_actions`, while CI keeps the read-only drift-alert role (R1 implication 5).

**The caveat the owner asked for explicitly ("I _think_ it's possible now… if it's not, do let me know"): auto-TICK is still not possible.** DDP makes the rule *writable*; the `checkListId` execution typo (V, re-verified today) keeps every `checkItem` extra — UI- or DDP-written — a dormant no-op on every released WeKan. Route A automates checklist **creation/vocabulary**, never ticking; the blank-checklist kickoff defaults remain the only working mechanism (R1, P3/P8).

### Implications for the plan

1. **The D6 follow-up card's content upgrades from "finding + two routes" to a decided design**: Route-A spec (Q2's tool pair, Q1's method table + gates) + the scope note "this automates rule application/vocabulary (e.g. Pre/Post-Plan-Research item lists), NOT auto-tick" + "applies stay owner-directed until the owner widens cf-124 D11 / cf-178 D7". The card should NOT carry the vocabulary deltas themselves (OQ-2/OQ-3 owner-gated per P8) — the card gives the *how*, the owner gives the *what*.
2. **Nothing changes inside THIS ticket's chunks**: C01-C06 stand; C06's follow-up-card text cites R3 for the feasibility verdict; the never-`add_checklist`/never-tick law is unaffected (R1 stays its authority).
3. **The literal Forgejo "rule file changes → auto-apply" stays a NO even with Route A** (report honestly): Forgejo runners hold zero WeKan credential (EXPLORE C4: no `WEKAN_*` hits in any workflow) and minting one is a fresh O4-shaped PAT ruling. Realistic shapes: (i) CI *reads* rules via existing REST GETs and alerts on drift vs git (safe today); (ii) *application* becomes a one-call agent action (`dev-boards.apply_rules`) when the owner directs it, replacing UI import.
4. **New doctrine line to record (owner ruling, not agent text)**: rule extras gain a second canonical write path (DDP methods), to be documented in `wekan-api` beside REST. Until the tools actually ship, the "UI only" prose in `provision-board.py`/`wekan-board-provision` remains correct and needs no edit in this ticket.
5. **AD-177 ghost-cleanup and the drift-job legs are unchanged** by R3 (R1 stands).

### Open questions

1. **Owner (the D6 ask, now answerable):** ship Route A as the follow-up card? (Recommended: yes, scoped as above.)
2. **Owner:** file the two upstream issues — the 3-token `checkListId` fix (thrice-deferred, cf-124 D18) and a "REST should accept extras/parts via the same server-method logic" feature request? R3 proved neither is filed.
3. **Owner ruling before any apply ships:** does D11/D7 "artifacts never agent-applied" widen to "owner-directed agent-applied via `apply_rules`", or stay UI-only with the tools reserved for scratch/backup boards?
4. First-fire probe for the implementer: board-admin posture of the login-mint user over DDP (REST precedent [T22] says yes; the `source-only` stamps say verify).

### Sources (R3-local [T*], fetched 2026-12-06; upstream refs `main`@`45a5e973eb` + tag `v12.99` + `meteor/meteor`@`devel`)

- [T1] https://raw.githubusercontent.com/wekan/wekan/main/server/rulesButton.js — full method manifest + gates + args (fetched in full today)
- [T2] https://raw.githubusercontent.com/wekan/wekan/main/client/components/rules/rulesImportExport.js — importRules sequence, TRIGGER_MATCHING_FIELDS/normalizeTrigger, RULES_FORMAT (fetched in full)
- [T3] https://raw.githubusercontent.com/wekan/wekan/main/client/components/rules/ rulesSaveHelper.js `:14,:20,:22`, rulesBlocks.js `:122-124`, rulesList.js `:91,:104` — wizard uses createRule/updateRule/addPart/deleteRule/setEnabled
- [T4] https://raw.githubusercontent.com/wekan/wekan/main/models/lib/ruleParts.js — MAX_EXTRA_RULE_PARTS=10, `[actionId, …extraActionIds]` order, dedup (fetched in full)
- [T5] https://raw.githubusercontent.com/wekan/wekan/main/server/rulesHelper.js — L1068-1088 `checkListId` typo (checkItem/uncheckItem), L1113-1132 addChecklistWithItems correct (re-fetched today)
- [T6] https://raw.githubusercontent.com/meteor/meteor/devel/packages/socket-stream-client/urls.js `:67-69` + browser.js `:176-191` — ws endpoint = site root + `/websocket`, native WebSocket
- [T7] https://raw.githubusercontent.com/meteor/meteor/devel/packages/ddp-client/common/connection_stream_handlers.js — `_buildConnectMessage` (connect/version/support/session/receivedCount), `failed` negotiation, pong
- [T8] https://raw.githubusercontent.com/meteor/meteor/devel/packages/ddp-common/utils.js `:41` — `SUPPORTED_DDP_VERSIONS = ['1','pre2','pre1']`
- [T9] https://raw.githubusercontent.com/meteor/meteor/devel/packages/ddp-client/common/livedata_connection.js — method envelope `:806-812`, `sub :501`, heartbeat defaults `:50-51`, `disconnect :1111`
- [T10] https://raw.githubusercontent.com/meteor/meteor/devel/packages/accounts-password/password_client.js — `:10-18` login params, `:73-76` `{digest: SHA256(password), algorithm:'sha-256'}`
- [T11] https://raw.githubusercontent.com/meteor/meteor/devel/packages/accounts-base/accounts_client.js — `{resume: result.token}` `:393,:617`; HttpOnly-cookie flow `:17,:627`
- [T12] https://raw.githubusercontent.com/meteor/meteor/devel/packages/accounts-base/accounts_server.js — `login` via `_attemptLogin` `:720`; resume handler queries `services.resume.loginTokens.hashedToken` `:1698-1725`; DDPRateLimiter default 5 per 10 000 ms for login `:1535-1546`
- [T13] https://raw.githubusercontent.com/wekan/wekan/main/server/apiAuthRoutes.js — POST /users/login: disabled-brake `:153`, account delay, LDAP, 2FA `:258-262`, `_generateStampedLoginToken`+`insertActiveLoginToken` → `{id, token, tokenExpires}` `:265-285`
- [T14] https://raw.githubusercontent.com/wekan/wekan/v12.99/server/lib/activeUser.js `:36,:43-55` — insertActiveLoginToken pushes into `services.resume.loginTokens` (deployed tag)
- [T15] https://raw.githubusercontent.com/wekan/wekan/v12.99/.meteor/release (`METEOR@3.6-rc.1`) + `/.meteor/versions` (accounts-password@3.3.2, ddp 1.4.3 family)
- [T16] https://raw.githubusercontent.com/wekan/wekan/v12.99/server/rulesButton.js — all eight methods present at the deployed tag (method-line grep)
- [T17] npm registry: ddp-client 0.1.2 published 2015-08-27 (hharnisc/node-ddp-client pushed 2017-02-16) · ddp.js 2.2.1 published 2017-10-26 (mondora/ddp.js pushed 2018-03-17) · verified negative: `@meteorjs/ddp` does not exist
- [T18] PyPI: python-ddp 0.1.5 (2015-04-04), pymeteor 0.0.5 (2014), ddp 0.16 = unrelated "vtr files"; GitHub: hharnisc/python-ddp 2016, foxdog-studios/pyddp 2018, hunternet93/ddp_asyncio 2018, insiight/ddpclient 2019; forum corroboration https://forums.meteor.com/t/alternative-to-asteroid-as-a-ddp-client-for-meteor-backend/59948 ; https://docs.rs/crate/ddp/latest (0.0.3 stub)
- [T19] PyPI maintained transports: websocket-client 1.9.2 (2026-08-31), websockets 17.4 (2026-10-30), httpx-ws 0.10.0 (2026-11-14)
- [T20] https://github.com/encode/httpx/issues/304 — "WebSockets support." still OPEN → httpx cannot carry DDP (wekan.py is httpx-only [T21])
- [T21] repo: containers/wekan-mcp/ — pyproject.toml (deps), Dockerfile (python:3.15-slim), server.py:1-90 (design principles, READ_ONLY gate; 41 tools counted), :391-408 (rule reads), :1078-1134 (rule writes), wekan.py:4-19,68-153 (login mint, 401 re-mint, env)
- [T22] repo: skills/wekan-mcp/SKILL.md:41-50 (tier table; 41 = 20+21; login-mint), skills/wekan-api/references/wekan-mcp-ops.md:84-86 (AI-Dev `create_rule` recipes PROVEN → service user is board-admin)
- [T23] repo: services/home/prod/values.yaml:295-330 (ferretdb enabled, MONGO_URL standalone, MONGO_OPLOG_URL commented, `METEOR_REACTIVITY_ORDER: "oplog,polling"`, WITH_API=true, ACCOUNTS_COMMON_LOGIN_EXPIRATION_IN_DAYS="10950")
- [T24] GitHub API searches 2026-12-06: `repo:wekan/wekan "rules api" in:title` → 0 · `extraActions` → 0 · `is:open rule REST` → 0 · `REST rules` → 31 (top hits unrelated); re-confirms R1 [S15] (typo unfiled)
- [T26] global-searxng sweeps (wekan rules automation CLI · DDP clients python/rust/go · external meteor clients · ddp npm) — no maintained external client, no WeKan rules wrapper
- [T27] https://api.github.com/repos/meteor/meteor/contents/packages/ddp-client — package layout; `.npm/package` is a vendored build stub (Meteor's ddp-client is package-internal)
- [S*]/[X*]/repo records: R1 (REST/extras/typo/verdicts), R2, EXPLORE.md §C/§H, DECISIONS D6/D7/D9b, FRICTION F5/F6, and `board-rules-v12.78-kickoff-merge.json` (read this round: trigger `{activityType:"createCard"}`, 5 `addChecklistWithItems` extras + 1 `checkItem` — the exact doc shapes the DDP tool must emit)

RESULT
status: DONE
chunk: R3
files_changed: [.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/RESEARCH.md]
commands_run: [raw fetches+grep of wekan main@45a5e973eb: rulesButton.js, rulesImportExport.js, rulesSaveHelper.js, rulesBlocks.js, rulesList.js, ruleParts.js, rulesHelper.js, apiAuthRoutes.js => pass; tag-v12.99 fetches (.meteor/release + versions, rulesButton.js, activeUser.js, rulesImportExport.js) => pass (full rules.* method family + resume-token store present at the DEPLOYED pin); meteor devel fetches: password_client.js, accounts_client.js, accounts_server.js (login/resume/rate-limit), socket-stream-client urls.js+browser.js, ddp-client connection_stream_handlers.js+livedata_connection.js+message_processors.js, ddp-common utils => pass (handshake, SUPPORTED_DDP_VERSIONS, method envelope, heartbeat, digest+resume login all quoted); registry metadata npm ddp-client/ddp.js + PyPI python-ddp/pymeteor/ddp/websocket-client/websockets/httpx-ws + GitHub pushed_at for every DDP lib + encode/httpx#304 => pass; GitHub issue searches (rules api / extraActions / rule REST) => pass (all zero); global-searxng sweeps x8 => pass; repo reads: containers/wekan-mcp full surface, skills/wekan-mcp + wekan-api tables/recipes, services/home/prod/values.yaml, v12.78 artifact bytes, STATE.json => pass; zero writes outside RESEARCH.md, zero board writes, zero DDP connections opened against the live instance]
deviations: none — storm executed serially as four evidence lanes (upstream method manifest / Meteor protocol+accounts / library survey / lab wiring) because this session cannot fan out subagents (V2 depth one, per R2 [X3]); perspectives map to Q1-Q4
friction: grep.app code search sits behind a Vercel challenge and docs.meteor.com/api/ddp.html 404s (docs restructure) — DDP shapes sourced from meteor/meteor devel sources instead; unauthenticated GitHub code search is unavailable, so client-side call sites located via directory listings; searxng compact-JSON mode returned empty lists this session (text mode works) — recorded so a later run does not chase a phantom outage
open_questions: 1) owner: ship Route A as the D6 follow-up card (recommended yes) 2) owner: file the two upstream issues (checkListId fix + extras-over-REST), both proven unfiled 3) owner ruling: widen D11/D7 doctrine to owner-directed MCP-applies, or keep UI-only with the tools on scratch boards 4) first-fire probe: board-admin posture of the login-mint user over DDP (REST precedent says yes, source-only stamps say verify)
next_suggested: planner/coord — feed the Route-A decision + the two upstream filings + the doctrine-widen ruling into the batched plan-question round as C06's follow-up-card inputs; this ticket's chunks unchanged; on owner GO, draft the follow-up card from R3 Q2 (spec) + the Recommendation (scope, incl. the explicit "extras become writable, ticking stays impossible" line)
