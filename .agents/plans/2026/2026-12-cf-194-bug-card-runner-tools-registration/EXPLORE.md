> Scout header — written by `agent-explore` (second scout pass, 2026-12-09) for card AD-194
> (`v6c8SruQKhnFBamrs`), run `cf-194-bug-card-runner-tools-registration`, worktree
> `/home/coder/SpencersLab/.agents/worktrees/cf-194-bug-card-runner-tools-registration`.
> The body below is the first scout pass's findings block, landed verbatim as handed to this pass.

# EXPLORE.md — AD-194 cf-194-bug-card-runner-tools-registration

Grounded by agent-explore on 2026-12-09 for card AD-194 (v6c8SruQKhnFBamrs). Facts and anchors only;
no fixes. Writer note: the first scout pass was blocked by the firewall (its coordinator's registry row
read `dead` after a ~3 h background wait, so the mapped child inherited the verdict — `firewall.ts:153-159,
173,182`); the findings survived in-chat and are landed here by the re-scout.

## 1. Registration surface (D1 is not a plugin bug)
- Verbs declared in `registry.ts`, not `index.ts`: `verbDefinitions()` :331; names :334 claim, :348 release,
  :359 reconcile_state, :382 status; handlers :394-400; spec build :401-425 (uniform `content` wrapper
  :406-419, `input` alias :424).
- Registration = ONE loop in ONE capability gate: `index.ts:403-413`
  `if (typeof ctx?.tool?.transform === "function") … for (const spec of buildVerbSpecs(env)) editor.add(spec)`;
  degrade lines :409, :412. `setup` legs are independently gated (:360-364, :376-395, :403-413, :421-457,
  :465-473); nothing reads agent/permissions/model/size. No early return.
- Suite already pins four: `tests/opencode/card-runner-registry.test.ts:760-768` (g5 deepEqual),
  :772-790 (every verb wraps `content`).
- Verb history: `ad6f0601f` 2026-12-03, `57da5601f` 2026-12-05. Worktree vs main-checkout plugin copies are
  byte-identical, both four verbs.
- Size discriminator (only the reconcile verb is big): blurbs 849 / 557 / 5187 / 178 bytes; schema props
  2 / 1 / 13 / 1. A host size cap would drop it in every process, so it cannot explain the reconciler's 0/4.

## 2. Agent-scoping is the crux — deny-all baseline × missing rows
- Live probe (agent-explore, same worktree, same server pid):
  `tools.pipeline_reconcile_state({action:"read",scope:"cards",cardId:"nonexistent-probe"})` returned a full
  payload (`reconcileByteCap 16384`, `clockJumpToleranceMs 60000`, `activeMapSource:"unreachable"`,
  `activeMapCount:0`, `activeHere:true`, sessions incl. the coord + reconciler).
- Pattern: `agent-explore` (no deny-all, 0 pipeline rows) = 4/4 · `agent-board-coord-pr` (deny-all + rows
  :440/:443/:446) = 3/4 · `agent-card-reconcile` (deny-all :10-12, 0 rows) = 0/4. Best fit: the host drops
  unlisted tools under a `*`-deny baseline before Code Mode sees them.
- Allow ≠ existence: `agent-board-coord-pr.md:416` allows `opencode_worktree_create`, yet
  `tools.opencode.worktree_create` is absent (the `opencode` namespace = exactly 7 tools here). Not host
  2.4.5's surface.
- Wording now false: `agent-board-coord-pr.md:434-439` "INERT on v2.1.4"; `boards/SKILL.md:230` "those rows
  are inert future-proofing and the operative grant is the `execute` allow"; mirrored via
  `.rulesync/rules/overview.md:448-450` → `AGENTS.md`.
- Other mechanism, already logged: cf-164 `FRICTION.md:22` (whole surface incl. `pipeline_status` →
  `Unknown tool`, and status IS allowed there) and `:31` + `DECISIONS.md:47,56` (catalog churned twice in one
  session; "the host loads the plugin from the session's own worktree").
- Host `@opencode/cli` **2.4.5**; all `v2.1.4` literals in the repo are stale-pinned.

## 3. Code Mode / `Did you mean`
- Compiled-binary string: ``Unknown tool '${g}'. Did you mean ${M_(k.description.path)}?`` thrown by the path
  lookup over a trie built from `n7(n).root`, with `n.tools` supplied by the host (`n7(n.tools ?? {})`). So the
  suggestion proves `pipeline_claim` was in that session's callable set while `pipeline_reconcile_state` was
  not; a bare `Unknown tool '${g}'.` (the worktree_create shape) means nothing similar. The filter site is host
  code, not pinnable to file/line here (272 MB minified binary).
- Topology today: one `opencode serve` (pid 796, since 2026-12-07 18:26) + `openchamber serve` (pid 826,
  `OPENCODE_HOST=…:4096`). Registry is shared at canonical root `/home/coder/SpencersLab/.pipeline/`
  (`core.ts:171`); the worktree has no `.pipeline/`. ~142 per-location plugin loads in the host log.

## 4. Edit surfaces + anchors
- **S1** `boards/SKILL.md:214` (Always-link, scoped today to reconciler comments + tick report; carries the
  hard-coded `https://wekan.spencerslab.com`); host also hard-coded `core.ts:72` `BOARD_DEFAULTS`, options ride
  `.pipeline/config.json` only (`core.ts:17,19,259-280`); composition `reconcile.ts:574`; log leg
  `reconcile.ts:651-654`. `.pipeline/config.json` does not exist and `BOARD_DEFAULTS.boardId=null` ⇒ `cardLink`
  is null for every row today, so the null rule is the only live path. Real board id `TNQJ2BrXenZovngTS` is
  available only from the injected block (`block-fetch.ts:38` emits `board_id:`, :145) or STATE history.
  `dev-boards` has no `list_boards` (`get_board` requires `board_id`).
- **S1 pointer bullet**: `agent-card-reconcile.md` bullets 109-119 (:111 status-first, :112 names
  `pipeline_reconcile_state`); `## Compaction & fresh-start` starts at :121; `## Skills` :97,
  `## The reconciler (scheduled loop)` :107.
- **S2 shell allow-set**: :44-46 `shell '*'` deny; allows :49-72 (seven `opencode api`
  session/form/interrupt rows), :73-75 `date *`, :76-81 `ls`/`ls *`, :82-87 `pwd`/`pwd *`; :88-90 `edit *`
  deny, :91-93 `subagent *` deny. No `bash scripts/*` row ⇒ the reported `session-origin.sh` denial is correct
  by permission (`agent-board-coord-pr.md:99-100` has it). Traps to state: an `Unknown tool` for a verb is a
  *visibility* verdict, not a registry/closed-surface verdict; `typeof tools.<verb>` is not liveness
  (`pipeline_status` works while `activeMapSource:"unreachable"`).
- **S3**: the tick lookup is `agent == "agent-card-reconcile" && metadata.pipelineDispatcher` (loop body :40),
  NOT the title ⇒ a `no-op <ts>` rename costs only the breadcrumb. Rename leg to exempt:
  `boards/SKILL.md:266-269`; precedent for skipping it :277-280 and :193; stamp rule :81. Loop body edits rotate
  loopFingerprint (`card-reconcile.md:35-37`) ⇒ record the title in the boards Reconcile section only. Live
  proof: `ses_da6c1e807ffetPtSR3J9oolmc5`, title `Agent Card Reconcile Loop`, `pipelineDispatcher:true`,
  directory `/home/coder/SpencersLab` (main checkout).
- **S4**: `boards/SKILL.md:20` (Model(s) default `Qwen Dense`, extras DORMANT — upstream `checkListId` typo
  v12.64→main), :21-22, :50 nine blanks + HITL default `Final Review`, :52 "`Deployment` and `Single Session`
  never enter the default", :43 "owner declined #124's ask to default Deployment (OQ3, D16)", :62
  **"Agents never mutate board checklists or rule extras"**. Mirror spec: `provision-board.py:94-106`
  LIFECYCLE_ITEMS, :145 `"checked": ["Qwen Dense"]`, :147-148 Lifecycle/HITL `checked: []`, :159 RULES_ARTIFACT.
- **S5**: `wekan_mcp/server.py:669-695` `create_card(default_checked=…)` (race-free, ~10 s poll,
  `PUT isFinished`, reports `missing/failed`, no rollback), :449-478 `_apply_default_checked`. Config is
  env-only (`server.py:45,54,2156-2157`; `wekan.py:68-78`) — a board-scoped default map would be a new env var
  ⇒ container rebuild; `dev-boards` is the deployed image (`.forgejo` fan + pin), so source-only edits do
  nothing live. `board-checklist-backfill.py:1-31` is additive-only and "tick state is never written"
  (:52 MANAGED_CHECKLISTS, :75 imports the spec, :378-393 apply flags) ⇒ cannot implement a tick repair today.
- **S6**: `boards/SKILL.md:178` spawn contract is "per pickable card" with NO per-tick bound; also :189 (row 4)
  and :195 (deploy spawn).
- **S7**: `:110-117` walk order + "take the first card found"; :142 exclusions; :172 reconciler runs steps 2-5;
  :233 "A walk that finds nothing eligible reports no eligible work" (`no-claimable-cards`); :133-138
  `no-cards` exit.
- **S8**: loop :5 `model: gpu-ai/qwen3.8-flash-next-radiance`; the reconcile read's records carry NO `model`
  field (verified in the live payload), so the literal must be cited from the loop frontmatter (the reconciler
  has `read *`, :17-19), never re-typed.
- **gate**: `scripts/agent-board-coord-gate.sh:243` four-name set; usage
  `bash scripts/agent-board-coord-gate.sh [--self <id>] [--threshold <min>] [--grace <min>] [--json <file|->]`
  (:39, :84); marker-blind (`SKILL.md:282-284`).
- Generated (never hand-edit): `AGENTS.md`, `.opencode/agents/**`, `.opencode/commands/**`,
  `.opencode/skills/**`.

## 5. Validation — verified runnable here, unattended
`rulesync 37.0.0` installed; `--check` and `--dry-run` exist; `rulesync generate --check` → "All files are up
to date" (rc 0). `node v26.5.0`; `node --test tests/opencode/card-runner-barrel.test.ts` → 22 pass.
`bash tests/card-reconcile/surface.sh` → 6 checks passed (writes only under /tmp/opencode mktemp, :85).
`npx --yes aislop --version` → 0.24.1; CI floor `.aislop/config.yml` `failBelow: 80`. Type gate
(`plugin-lanes-ts:58`): `npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc
--noEmit -p tsconfig.opencode.json` (never bare `npx tsc`).
Pins a fix must move: `tests/agent-perms/surface.sh:746-775` `locktools` — LOCK is the THREE-verb tuple and any
extra `pipeline_*` row fails "grew unsanctioned pipeline_* rows" (its own comment at :748 already says "four" —
the drift, visible in the test); `tests/card-reconcile/surface.sh:127-175` `contract.py` pins the reconciler's
exact grant rows; `tests/opencode/card-runner-registry.test.ts:2155-2191` keeps `pipeline_reconcile_state`
named, bans `THREE pipeline_*`/`three tools` across the five files, and requires `/b/<board_id>/ai-dev/` + a
`/cards/…wrong|banned|never` sentence + `always-link|cardLink`. Re-run also: `agent-narratives`, `cf140-drift`,
`cf96-lifecycle`, `cf106-noop`, `noop-marker`, `pipeline-models`, `provider-loops`, `wekan-board-provision`,
`boards-deps`, `dispatcher`.
Note: `agent-explore` and `agent-dev-pr` both carry `shell '*' → ask` (`agent-dev-pr.md:135-137`); everything
above ran unattended here, but a plan should name `bash tests/…` / `node --test` explicitly or they can stall
in an interactive run.

## 6. Hard size constraint
`.opencode/opencode.jsonc:1479-1487` set `tool_output.max_bytes: 100000` because the boards body (~75 KB then)
truncated. Today `boards/SKILL.md` = 129 592 B / 632 lines source, 129 643 B / 663 lines generated — already
over the 100 KB cap (next-largest skill 31 KB). S1+S3+S4+S6+S7+S8 all add text to this one file: the plan must
trim, raise the cap, or split; verify with `wc -c` and one real skill load.

## 7. Precedent (one line each)
- `2026-12-cf-164-…/FRICTION.md:22` — whole card-runner surface `Unknown tool` mid-run on a board-coord;
  resolved as host/plugin-load, "not an allow-list problem"; open.
- `…/FRICTION.md:31` + `DECISIONS.md:47,56` — catalog churned twice in one session; plugin loads from the
  session's own worktree; re-observe a capability before relying on it.
- `…/DECISIONS.md:29` — verb deliberately added inside `registry.ts` to dodge the barrel re-pin; lists every
  re-pin trigger.
- `2026-10-cf-90-…/FRICTION.md` — `session_rename`→`session.rename` churn; "pin by live evidence, not by a
  quoted name".
- No FRICTION/DECISIONS anywhere mentions the always-link rule or the reconciler's tool grants;
  `tests/card-reconcile/surface.sh` r1 is the only grant pin.

## 8. This run's own D1 kickoff evidence (coordinator, agent-board-coord-pr, same host)
- `tools.pipeline_status` → ok; `tools.pipeline_claim` → ok (`setId 710fb855-…`, later re-registered
  `38d91c59-…` with `takeover:true` after the false `dead` verdict).
- `tools.pipeline_reconcile_state` → `Unknown tool 'pipeline_reconcile_state'. Did you mean
  tools.pipeline_claim?`
- `tools.opencode.worktree_create` → `Unknown tool 'opencode.worktree_create'. Did you mean
  tools.opencode.worktree_remove?` — the kickoff used the sanctioned git fallback
  (`git worktree add --detach` + `scripts/kickoff-mint-branch.sh` → `MINTED`).
- `scripts/session-origin.sh` → resolved
  `https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com` for this run (the
  reconcile session's UNRESOLVED was its own missing `bash scripts/*` grant).
- New defect observed live (candidate D3 for the plan): a coordinator that idles while a background subagent
  runs gets its registry row classified `dead` from `lastSeenAt` staleness (deadAt ~2 h after the last verb
  call, `alertedAt` set), and `firewall.ts` inherits that verdict onto mapped children, refusing a read-only
  stage's ONLY deliverable write. The card stayed in Executing, so the verdict was false in every leg.

## Verification (2026-12-09, second scout pass)

Five load-bearing anchors re-read against this live tree (branch
`cf-194-bug-card-runner-tools-registration`). Nothing else was re-verified; the sections above stand as
handed.

- **(a) `registry.ts` verb declarations — CONFIRMED.** `function verbDefinitions(): any[] {` is at **:331**;
  verb names at **:334** `pipeline_claim`, **:348** `pipeline_release`, **:359** `pipeline_reconcile_state`,
  **:382** `pipeline_status`. Handler map :395-400 inside `buildVerbSpecs` (:394), spec build :401-425 with the
  uniform `content` wrapper at :406-419 (`return { ...result, content: JSON.stringify(result) }` at :418) and
  the `input` alias at :424. Blurb sizes: measured **849 / 557 / 5187 / 178 bytes as the source-literal length**
  — exactly as quoted. Decoded-string lengths are 847 / 557 / 5185 / 178 (the −2 on claim and reconcile_state is
  the one escaped `\"` pair each carries); either way the reconcile blurb is ~6× the next largest, so the size
  discriminator holds. Schema top-level `properties` counts differ per verb (2 / 1 / 13 / 1 props) — unchanged.
- **(b) `index.ts:403-413` — CONFIRMED, no gate, no early return.** **:403** `if (typeof ctx?.tool?.transform
  === "function") {`, **:405** `await ctx.tool.transform((editor: any) => {`, **:406** the single loop
  `for (const spec of buildVerbSpecs(env)) editor.add(spec);`, degrade lines **:409**
  (`registration verbs degraded: …`) and **:412** (`setup degraded: no ctx.tool.transform — …`). Nothing in the
  block reads agent, permissions, model or size; the only `editor.add` calls in the file are :360 (the
  *command* surface) and :406. The whole `setup` body is wrapped in one `try` whose `catch` is at :474-476 —
  a degrade logs a line, it never returns early out of the other legs.
- **(c) Agent grant rows — CONFIRMED, with one file-attribution correction.**
  `.rulesync/subagents/agent-card-reconcile.md`: deny-all baseline `- action: '*' / resource: '*' / effect:
  deny` at :10-12; `shell '*'` **deny** at **:44-46**; `pipeline_*` **allow rows: zero** (a `pipeline_` grep in
  that file hits only prose at :111 and :112). `.opencode/agents/agent-board-coord-pr.md` carries exactly the
  three rows `pipeline_claim` / `pipeline_release` / `pipeline_status` and **no** `pipeline_reconcile_state`
  row — confirmed in the generated file and in its `.rulesync/subagents/` twin.
  **Correction:** the line numbers cited in §2 (`:440/:443/:446`) and in §2/§4 (`:416`, `:434-439`, `:99-100`)
  are the **`.rulesync/subagents/agent-board-coord-pr.md` source** numbers, not the generated file's — the
  generated `.opencode/agents/agent-board-coord-pr.md` rows sit at **:381/:384/:387**. Verified: source :416 =
  `- action: opencode_worktree_create`, source :434-439 = the "INERT on v2.1.4 …" comment, source :99-100 = the
  `bash scripts/session-origin.sh*` allow. A plan must cite and edit the source; the generated surface is
  rulesync output.
- **(d) boards size vs the tool-output cap — CONFIRMED, file already over the cap.**
  `.rulesync/skills/boards/SKILL.md` = **129 592 B / 632 lines** (source), `.opencode/skills/boards/SKILL.md` =
  **129 643 B / 663 lines** (generated) — both figures exactly as stated. `.opencode/opencode.jsonc`:
  `"tool_output": { "max_bytes": 100000 }` at **:1485-1487** (the `max_bytes` literal at :1486), with the
  explanatory comment at :1480-1484 naming the "~75 KB body" and OpenCode's 51200-byte default. So the cap is
  100 000 B and the source body is **1.30×** over it; the §6 constraint is real. (§6's "`:1479-1487`" spans the
  comment's first line plus the object — same block.)
- **(e) `tests/agent-perms/surface.sh` locktools drift — CONFIRMED.** The `elif op == "locktools":` block runs
  **:746-775**. `LOCK` is the **three**-verb tuple at **:758-759**
  (`("pipeline_claim", "pipeline_release", "pipeline_status")`), while its own comment at **:748** reads
  "Exactly the **four** pipeline_* allow rows (resource '*'), in the declared order". The extra-row guard at
  :767-769 fails any added `pipeline_*` row with `grew unsanctioned pipeline_* rows`, and the order guard is at
  :764-766. So a fix that grants the reconciler `pipeline_reconcile_state` must move this tuple *and* the :748
  comment in the same change.

Verification commands run: `read` on `registry.ts:320-426` and `index.ts:355-479`; a Node one-liner measuring
the four blurb literals (raw and decoded) and schema `properties` counts; `grep -n` for `ctx?.tool?.transform`,
`editor.add`, `buildVerbSpecs`, `return;` in `index.ts`; `grep -c` for `pipeline_*` allow rows plus
`sed -n` on `agent-card-reconcile.md:8-20,42-47`; `grep -n pipeline_*` on both `agent-board-coord-pr` files;
`wc -c -l` on both `boards/SKILL.md` copies; `sed -n '1476,1488p' .opencode/opencode.jsonc`;
`sed -n '740,790p' tests/agent-perms/surface.sh` plus `grep -n` for its `locktools` / `LOCK` / comment lines.
