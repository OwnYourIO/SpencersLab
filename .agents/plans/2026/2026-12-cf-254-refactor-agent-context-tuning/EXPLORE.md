# EXPLORE.md — cf-254-refactor-agent-context-tuning (AD-254, Agent Context Tuning)

Scout grounding by `agent-explore`, 2026-12-12, worktree
`/home/coder/SpencersLab/.agents/worktrees/cf-254-refactor-agent-context-tuning`
(branch `cf-254-refactor-agent-context-tuning`, main@75c82a35a). All paths below are
repo-relative to that root unless absolute. Line numbers are at this revision.
Read-only scout facts only — no design opinions beyond "here is where each thing
lives today"; decisions belong to agent-plan/coord/owner.

Layout law (agents-sync): the edit surfaces are ALL `.rulesync/` sources
(`subagents/`, `skills/`, `rules/`, `commands/`); `.opencode/agents/`,
`.opencode/commands/`, `.opencode/skills/`, `AGENTS.md` are `rulesync generate`
output — never hand-edit. `.agents/agents`/`.agents/commands` are symlinks into
`.opencode/`. Generated mirrors carry the same text at DIFFERENT line offsets
(e.g. boards source :194 == `.opencode/skills/boards/SKILL.md` :225) — always
anchor on the source file.

---

## 1. `agent-card-reconcile` (items 1, 2, 6-reconciler-side)

Source: `.rulesync/subagents/agent-card-reconcile.md` (157 lines).
Frontmatter permission rows (`opencode.permissions`, array of
`{action, resource, effect}`, ordered, LAST MATCH WINS):

- `:10-12` `* *` deny baseline. `:17-19` `read *` allow; `:20-25` env read denies;
  `:26-28` `skill *`; `:29-31` `question *`; `:32-34` `execute *`.
- `:41-43` `dev-boards*` allow (single MCP grant). `:50-55` `pipeline_status` +
  `pipeline_reconcile_state` (no claim/release rows — cf-197 Q2 comment `:44-49`).
- `:56-58` `shell *` deny, then literal-prefix allows `:61-99`
  (`opencode api get/patch/post ...`, breach trio `:76-84`, `date *`, `ls`, `ls *`, `pwd`, `pwd *`).
- **ITEM 2 EDIT SURFACE** — `:100-102`:
  ```yaml
  - action: edit
    resource: '*'
    effect: deny
  ```
  followed immediately by the in-repo **scoped-allow precedent** `:103-108`:
  ```yaml
  # The board family may maintain the tracked rules-import artifact FILE
  # (charts/wekan/rules/**). ...
  - action: edit
    resource: charts/wekan/rules/**
    effect: allow
  ```
  A scoped HANDOFF.md allow must ride AFTER the `edit *` deny (last-match-wins;
  cf-196 D18 law, restated in `.opencode/skills/agents-sync/references/permissions.md`
  :30 "placed AFTER the `edit *` deny catch-all ... a before-deny allow would be
  swallowed"). Folder creation needs no extra verb: the file tools create parent
  dirs, and the `edit` action covers the `write` tool too — evidence: coord's
  `edit .agents/plans/**/CARD*.yaml` row is what let the AD-254 coord WRITE this
  ticket's `CARD.yaml` (new file), and the 2026-10-26 drift incident
  (`permissions.md` :106) fixed agent-test's inability to WRITE new suites with an
  `edit tests/** allow`. Matcher is flat/whole-value: `*` matches `/` as well, so
  `.agents/plans/**/HANDOFF.md` and `.agents/plans/*/HANDOFF.md` differ only in
  literal-segment counting (`permissions.md` :6).
- `:109-111` `subagent *` deny (stays — the narrowness comment is AD-194 D2 /
  CARD.yaml `:54` "Do not widen the reconciler's permissions beyond
  HANDOFF.md/folder creation").

Body (same file):

- `:115-123` **Skills section**: MUST-load `/wekan-mcp`, `/boards`, `/opencode`
  (`wekan-api` on demand).
- `:125-139` "The reconciler (scheduled loop)" — posture bullets that repeat the
  law "the boards skill's Reconcile section is the single authority; this file
  names your posture, it never restates the section's mechanics" (`:127`).
  **`:132` contains the sentence item 2 must reword**: "You write no files and
  launch no subagents: spawns are TOP-LEVEL sessions…".
- `:141-151` Spawn roster (`agent-board-coord-local`, `agent-board-coord-pr`,
  `agent-dev-deploy-pr`) + engine-verb paragraph. `:153-157` Compaction.

**Item 1 documentation home.** Convention on disk today is strict single-authority:
mechanics live in `.rulesync/skills/boards/SKILL.md` § "Reconcile loop
(agent-card-reconcile)" (`:190-262`), posture-only bullets in the agent body.
Examples: breach mechanics `boards:256-262`; the reconciler body `:136` says "the
section's order is law … never restates the mechanics". The boards skill has NO
`references/` files (single SKILL.md, 676 lines) — a new reference file would be a
new pattern; precedent instead: verbatim carry-blocks exist (boards `:669-676`
"Launch prompt to agent-plan"). Candidate homes for the long-text-handoff process:
(a) a new subsection in boards § Reconcile (fits the single-authority pattern,
reconciler MUST-loads /boards); (b) the reconciler body's own loop section (only a
posture bullet per its own law); (c) new reference file (no precedent in this skill).
The spawn-a-coord workaround path is partially described nowhere today — no source
mentions HANDOFF.md as a pipeline artifact (see next).

**Where AD-252/AD-253 HANDOFF.md files landed: nowhere reachable.** Exhaustive
find across `/home/coder/SpencersLab` (main checkout, clean tree), all git
worktrees (`git worktree list` — 100+), `/tmp`, plus `git log --all --diff-filter=A
-- '*HANDOFF*'` (only hit ever: below) and branch grep (no `cf-252/cf-253/warpgate/
wordpress` branches except `cf-257-feat-wordpress-mcp` @ 75c82a35a, no commits).
The ONLY handoff artifact on disk: `.agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/HANDOFF-runbook.md`
(the naming precedent: `HANDOFF-runbook.md`, `:1` title, owner-leg index §12).
The AD-202 STATE claim comment + this card's CONTEXT say the reconciler loaded the
runbook into the CARD DESCRIPTION and spawned `-pr` coords to transcribe HANDOFF.md;
no such files exist in any checkout, so the transcriptions landed elsewhere
(unknown — an isolated-space session or never persisted). OPEN POINT for the plan:
the documented process should pin the destination (precedent = ticket-folder
`HANDOFF*.md` under `.agents/plans/<yyyy>/<yyyy-mm>-<slug>/`).

**Test suites that pin the reconciler grant census (re-pin candidates for item 2):**
`tests/card-reconcile/surface.sh` (`:210` loops over `row("edit","*","deny")`
membership; `:234-249` asserts the scoped `charts/wekan/rules/**` allow is the
EFFECTIVE verdict and that "EFFECTIVE edit of a non-rules path is not deny — the
edit '*' catch-all must keep swallowing everything the scoped grant does not
name (cf-196 C02 boundary)" — an added HANDOFF allow re-pins this arm);
`tests/cf197-permissions-audit/surface.sh` (grant census / t-legs, header `:1-20`
shows per-chunk leg selection); `tests/agent-narratives/surface.sh` (body-section
shape incl. `:699-713` reconciler handoff-variant pins);
`tests/agent-board-coord/{agents-md,gate,rulesync-surface}.sh`;
`tests/cf178-reconcile`, `tests/cf178-loops`, `tests/cf140-*` lanes mention the
role. `.opencode/plugin/card-runner/compaction.ts:38` `HANDOFF_FULL_AGENTS` roster
(4 coord names + `agent-card-reconcile`) is plugin-owned and stays byte-correct
(cf-197 C10 already folded it 7→5).

## 2. Coord pair + coord role skill (items 3, 4, 5, 6; Additional-request 1/2/3)

Sources: `.rulesync/subagents/agent-board-coord-local.md` (532 lines) and
`agent-board-coord-pr.md` (564 lines). Twin law (`pipeline-role-coord` :67):
shared rows move in ONE commit; the sanctioned `-pr` delta = the PR-transport pair,
the push tail, the roster slots, the `/pipeline-push-pr` MUST-load.

- **Permission-block shape** (both twins): same ordered array, e.g. `-pr`
  `:10-12` `* *` deny; `:17-19` `read *`; `:47-49` `question *`; MCP fleet rows
  `:55-96` (six global + `readonly-forgejo*` `:83-85` + `global-forgejo*` `:94-96`);
  session-API shell rows `:100-115`; script rows `:116-130`; curl/credential rows
  `-pr only` `:158-168`; `git *` allow `:178-180` + deny floor `:181+`; push tail
  `-pr` `:383-402` (`git push*main*`, `git * push *main*`, `git * push`, force
  spellings) vs `-local` unconditional `git push*`/`git *push*` denies (`:372-375`
  region); `subagent` roster `:403-440`; `execute *` `:441-443`; opencode namespace
  `:452-463`; `dev-boards*` `:464-466`; `pipeline_claim/release/status` `:473-481`;
  scoped `edit` allows `:482-502` — `.agents/plans/**/STATE.json`,
  `…/DECISIONS.md`, `…/FRICTION.md`, `charts/wekan/rules/**`,
  `.agents/plans/**/CARD*.yaml` (there is NO `edit *` catch-all row in the coords;
  the leading `* *` deny is the catch-all).
- **Q-D verification: `opencode_worktree_create` is GONE.** `-pr` `:444-451`
  comment: "the reachable set of `tools.opencode.*` is pinned by the four
  per-tool allows (worktree list/remove, session rename/move; create retired
  2026-12-11 under owner gate ruling Q-D — the kickoff mints with git)". Same
  record: `pipeline-kickoff` `:33` ("the `worktree_create` tool named by older
  revisions … is gone from current hosts and its grant rows were retired"),
  boards Stage-map `Kickoff` row `:35`, permissions.md `:25/:27`. ⇒ CARD.yaml
  Additional-request #3 is ALREADY CLOSED at this revision (option (b) shipped:
  git `worktree add` + `kickoff-mint-branch.sh` are the standard route;
  `pipeline-role-coord` step 0 `:16` names the fallback route). Nothing to edit —
  record it as landed.
- **Roster rows** (both twins, `-pr` `:527-540`): agent-explore, agent-research,
  agent-plan, agent-test, agent-dev-pr|agent-dev-local, agent-review,
  code-pr|code, agent-dev-deploy-pr|agent-dev-deploy.
- **Standing-instruction homes:** the coord AGENT BODIES carry only digests with
  "cite, never restate" (`-pr` `:542-556` Boards section; `:525` push/PR tiers);
  the process authority is `.rulesync/skills/pipeline-role-coord/SKILL.md`
  (77 lines — loop steps 0-11, Git `:63`, Twin law `:67`, Hard rules `:69-78`).
  Items 3/4/6 land in `pipeline-role-coord` (family-wide) + possibly the coord
  bodies' one-line digests; item 5 is mostly in `pipeline-push-pr` (below).

### Item 3 — placeholders until end of planning

- `pipeline-role-coord` step 1 `:17`: intake asks "targeted questions … batched,
  at most 3" BEFORE planning, and "Only when the request is sufficient, continue"
  — this is the upfront-stall sentence item 3 generalizes away from.
- `pipeline-role-plan` `.rulesync/skills/pipeline-role-plan/SKILL.md` step 1 `:16`:
  "If the request is ambiguous in a way that would change the plan, ask at most 3
  questions, then proceed." Step 9 `:30`: present + approve.
- The board family ALREADY has the accumulate-then-batch law: boards "Batched
  question protocol" `:652-667` ("Until the plan is finalized, no one in this flow
  calls the `question` tool… Every question is recorded in the plan file's
  **Open questions** section — the question, the best-guess answer taken, and its
  impact — and work continues on the best guess… then ONE `question` call with the
  ENTIRE built-up list") + verbatim launch-prompt block `:669-676`.
- **GAP FOUND:** `.agents/plans/templates/PLAN.md` (27 lines) has NO
  `## Open questions` section (sections: Goal, Out of scope, Commands, Chunks,
  Wave order, Risks/assumptions) — the protocol cites a plan-file section the
  boilerplate does not ship. Template edits are agent-plan's folder-machinery; the
  template is a plain tracked file (`.agents/plans/templates/`, per AGENTS.md).

### Item 4 — question is never a blocking wait

Mechanisms that exist today (inventory for the edit):
- The 15-min breach: `question-notify`/reconciler — sanctioned stop text is a
  FOUR-HOME byte-equal string: `boards:258` (breach step 3), `boards:658`
  (Sanctioned stop), board-coord bodies `:556`(-pr)/`-local` counterpart (quoted
  in the Batched question protocol paragraph), and the plugin constant
  `.opencode/plugin/card-runner/reconcile.ts:71` (`SANCTIONED_STOP_TEXT` —
  hand-managed plugin, NOT rulesync-generated; tests/cf140-* pin byte-equality).
  Today that stop means: "make plan-folder state current and STOP CLEANLY" —
  i.e. the session parks until an answer lands as a card change
  (boards `:254-264` Awaiting Answers: clock, currency re-stamp, clock-jump
  withhold, six-step breach, resume procedure).
- NON-blocking precedents already shipped: (a) `-pr`-with-PR breach branch —
  boards `:260` "The `-pr`-with-PR breach branch (cf-251 Item 5)" + second
  byte-equal message (boards `:260`, `pipeline-push-pr:175-179`) → self-select +
  POST to PR + CONTINUE, card stays Executing; (b) PR checklist blocks
  `## Open questions`/`## Friction` (`pipeline-push-pr:153-169`) REPLACE the
  end-of-run question round on that lane; (c) board comments (record channel,
  boards `:264` "the comment channel stays a record, the Form stays the answer");
  (d) `pipeline-role-coord` step 9 `:30` "Ask live only where the card's Human in
  the Loop stops demand an answer". Item 4 = generalize "surface + continue" and
  forbid parking; note the tension: the Awaiting Answers machinery + `question`
  frontmatter allow stay (CARD.yaml `:29,:47` hard rules).

### Item 5 — -pr end-of-run push + PR (cf-251 already landed)

`pipeline-push-pr` (185 lines) IS the single authority and already carries:
- `:20` "the `-pr` invocation is itself the standing user request for that branch
  push"; push-tail rows above; `:12` "-local agents never load this skill".
- Route 1 push-options measured IGNORED `:32-42`; **Route 2 pinned curl create**
  `:44-58` (single-call quote, PR #192 proof); update/close/comment legs `:60-66`
  (documented-not-verified); `:68-74` **Always-link rule** (PR links full URL,
  never bare number) + the `wekan-card:` PR-body footer line.
- USER-OWNED policy `:80-86`: owner ruling 2026-12-11 (cf-251 OQ-3) RELEASED
  create/update/comment to a `-pr` run whose card checked `Deployment`, "on that
  ticket's own PR — the three verbs the PR end state needs, and nothing wider";
  merge + any main-advance stay human-owned unconditionally.
- `-pr testing flow` `:130-145`; Verify-after-push + CI read-back through
  `readonly-forgejo` `:147-151` ("Deployment reached = runs read back GREEN on
  the head sha"); **PR end state** `:153-169`: coordinator creates the PR "once
  the final review lands — after step 8's APPROVED verdict, on the `-pr` class
  only", body from `PR-body.json` ending in the two checklist blocks; Question
  timeout `:171-181`; Deployment stage hook `:183-185`.
- Coord-side restatements are all CITE-only, no contradiction found:
  `pipeline-role-coord` step 8 `:28`, step 9 `:30`, step 10 `:31`, Git `:63`
  ("it is a PR that EXISTS with its CI tiers read back GREEN … `pipeline-push-pr`
  owns the create call … cite, never restate"), boards Stage map `Deployment` row
  `:45` ("since cf-251 the row's meaning is a PR that is OPEN with its builds AND
  tests VERIFIED"), board-coord-pr body `:525`.
  ⇒ What is NOT today's shape: PR creation on a `-pr` run WITHOUT the checked
  `Deployment` bit (stays an owner act per the ruling) and the timing "Final Code
  Review passes ⇒ push+PR" is today gated on `Deployment` being checked. Whether
  item 5 widens it to every `-pr` run is an owner-ruling question (the 2026-12-11
  ruling is explicit "nothing wider") — flag for the plan-approval round.

### Item 6 — always link cards/PRs (coord-side gap)

- Reconciler side EXISTS: boards `:252` "**Always-link rule.** Every reconciler
  board comment … names its card as a LINK — never a bare card id. The canonical
  form is `https://wekan.spencerslab.com/b/<board_id>/ai-dev/<card_id>`; the
  short `/cards/<number>` form is wrong and banned …" (cross-cites push-pr:68).
- PR-mention side EXISTS for -pr lanes: `pipeline-push-pr:68` (RESULT, board
  comments, final summary — but the skill is never loaded by `-local`).
- COORD GAP: `pipeline-role-coord` (loaded by all four variants) has no link rule
  ("Keep your own messages short" `:77` is the only message-shape rule); the coord
  bodies carry only the incident-specific session-link law (board-coord `-pr`
  `:554`: claim comment "carrying the session as the full … link (never a raw
  id)"; boards Card lifecycle `:559`/`:564` — claim line, `PR: <url> (<state>)`
  summary line). A family-wide standing instruction lands naturally in
  `pipeline-role-coord` Hard rules; boards `:252` already states the URL forms to
  cite (session-link forms live in boards Config constants `:70-76`).

### Additional-request 1/2 — claim-time preload leanness

- Consumer rule home: boards `:514` "**Preload consumer at claim.**" — key quote:
  the claim read "additionally passes `with_checklists: false` **when** the
  claim-time `tools/list` probe … shows the deployed tool advertising
  `with_checklists` — on a build predating the arg the ask stays exactly today's"
  (D16). Degrade law at the paragraph foot: probe first; absent/failed
  `preload_board` → per-list reads + skip gate + RESULT note, ONE retry.
  Reconciler per-tick input already says the same conditionally: boards `:194`
  "`with_checklists: false` when advertised". Field consumption today is
  described narratively (`:514`: gate edges, Provider/Pipeline label derivations,
  resume slug check, title-beside-id membership) — NOT an explicit
  consumed-vs-dead-weight list (that's the ask). STATE stamp law `:514` tail:
  "LEAN stamp — `{preload: {at, tool, cards, degraded}}`"; STATE.json `:32` of
  this run shows `cards: 174, degraded: false`.
- Server source: `containers/wekan-mcp/wekan_mcp/server.py:1891-1895`
  `def preload_board(board_id, swimlane_titles=None, with_checklists=True)`;
  docstring contract `:1921-1924` ("DROPPED, never emptied"); pop-after-build
  `:2099-2101`. README tool table: `containers/wekan-mcp/README.md:151`.
  Skill contract home: `skills/wekan-mcp/SKILL.md:62-74` (seven-of-eight shape).
- **Deployed build LAGS (measured this session):** live `dev-boards`
  `tools/list` `preload_board` input schema = `{board_id, swimlane_titles?}` only
  — no `with_checklists` (and its description still promises the 8-field
  per-card shape). Deploy pins: `services/dev/prod/values.yaml:490` and
  `services/gpu/prod/values.yaml:1353` + `:1390` — all `ghcr.io/ownyourio/wekan-mcp:v162`
  (dev entry comment `:485-486`: "`:main` + Always pull per user decision; pinning
  to a `:v<run>` build is a renovate-managed follow-up"). README `:69-72`: the
  `:v162` values pins are legacy; "the one-time bump to the `:yy.mm.N` calendar
  tag … is a Renovate PR, not a manual bump". So the skill's "when advertised"
  gate is currently TRUE-in-negative (never advertised → never lean), which is
  exactly the AD-202 fat-preload cause. The plugin hook leg already asks lean
  with build-tolerant fallback: `.opencode/plugin/card-runner/block-fetch.ts:79`
  + `tests/opencode/card-runner-block.test.ts:687/1117`. Server-side lean default
  = a `containers/wekan-mcp` change (owner green-lit in CARD.yaml `:95`) +
  redeploy/pin bump — cross-surface (container + services values + the boards/
  wekan-mcp skills). CI leg: `.forgejo/workflows/build-containers.yaml` per-object
  ledger (AGENTS.md).
- wekan-mcp tests pin the arg shape: `tests/wekan-mcp/dependencies.sh:286`
  (`argn == ["board_id","swimlane_titles","with_checklists"]`), `:296`
  (default must stay `True` — "so today's bytes hold for callers that pass
  nothing (D11)"). A server-side lean-DEFAULT change re-pins these legs.

## 3. `agent-plan` (item 3)

`.rulesync/subagents/agent-plan.md` (103 lines; NO -pr/overlay variants — the
subagents roster shows one `agent-plan`). Body is thin: Skills `:84-97` (MUST-load
includes `/pipeline-role-plan`, `/writing-plans`), permissions `edit .agents/plans/**
allow` `:15-17` over `edit * deny` `:12-14`, `question * allow` `:39-41`. Item 3's
placeholder instruction lands in `.rulesync/skills/pipeline-role-plan/SKILL.md`
(Process step 1 `:16`, step 8-9 `:29-30`, Planning rules `:48-55`) + the
`## Open questions` template gap above; the boards-family accumulation law already
exists (`boards:652-667`) and its launch-prompt block `:671-676` is where the
coord already carries the protocol "verbatim".

## 4. AGENTS.md source + loop file

- `.rulesync/rules/overview.md` (705 lines) generates the root `AGENTS.md`:
  `## Where things live` `:15`, `## Agents` `:109`, `## Feature pipeline` `:199`,
  `## Pipeline worker iterations` `:335`, `## MCP servers` `:488` (the forge-row
  table incl. `global-forgejo`/`readonly-forgejo`/`dev-forgejo` rows),
  `## Hard rules` `:577`. Companion source `.rulesync/rules/00-comments-and-slop.md`
  (21 lines) generates the header section. Item 2/5/6 doc-side touchpoints (the
  reconciler "file-READ-ONLY" characterization lives in CARD.yaml only — AGENTS.md
  `## Pipeline worker iterations` describes the reconciler duties, no edit-grant
  prose to fix; re-check after editing).
- `.agents/loops/card-reconcile.md` (46 lines, HAND-MANAGED, fingerprint-gated):
  frontmatter `schedule: 0 * * * *`, `enabled: true`, runner row `:5`
  `model: gpu-ai/qwen3.8-flash-next-radiance-long-context`, `:6`
  `agent: agent-card-reconcile`; body `:46` = the proxy-forward/marker/walk
  sentence. `:41-43`: **"Body edits rotate this task's approved loopFingerprint; a
  fingerprint-mismatched task sits loopApproval:'outdated' with enabled forced
  false until the owner re-approves it."** Items 1/2 should NOT need to touch this
  file (it names no file-write posture); if the plan wants the handoff process
  mentioned there, that is an owner leg (fingerprint + re-approval +
  `tests/cf178-loops` S3 body-hash pins).

## 5. Validation surface (Commands for the plan)

- Generator: global `rulesync` 37.0.0 (`/home/coder/.nvm/versions/node/v26.5.0/bin/rulesync`;
  NO repo `node_modules/.bin/rulesync`). Config `rulesync.jsonc`: targets
  `["opencode"]`, features `rules,subagents,commands,skills`, `delete: true`.
  Invoke: `rulesync generate` (from repo root), then `rulesync generate --check`;
  run generate twice — the second must be a no-op (agents-sync `:Editing the
  pipeline` 4). NEVER `rulesync gitignore` (AGENTS.md hard rule). Commit sources +
  generated output together.
- Suites are self-contained bash: `bash tests/<lane>/surface.sh` (some lanes carry
  extra scripts, e.g. `tests/agent-board-coord/{agents-md.sh,gate.sh,rulesync-surface.sh}`,
  `tests/wekan-mcp/dependencies.sh`, `tests/cf140-handoff/surface.sh`,
  `tests/card-reconcile/surface.sh`). Lanes most relevant per item (from the
  grep census; per-chunk legs are selected, cf197 header `:12-20`):
  items 1/2 → `card-reconcile`, `cf197-permissions-audit`, `agent-perms`,
  `agent-narratives`, `cf178-reconcile`, `agent-board-coord/*`, `cf140-*`;
  items 3/4 → `agent-narratives`, `boards-deps`, `cf96-coord`, `pipeline-gates`,
  `cf140-intake`; item 5 → `cf251-pr-endstate`, `pipeline-push-pr`, `cf178-pr-lane`,
  `cf140-forge`; item 6 → `agent-narratives`, `boards-deps`, `cf178-reconcile`,
  `agent-board-coord/agents-md`; model/loop rows → `cf178-model-routes`,
  `cf178-loops`, `provider-loops`, `legacy-agent-routes`; template → `templates`;
  plugin-leg pins → `node --test tests/opencode/…` (plugin-lanes-ts lane;
  `tests/opencode/card-runner-block.test.ts` pins the lean preload ask).
  `helm` lives at `~/.local/bin` (export PATH first) — irrelevant unless a chart
  chunk lands (none expected).
- Quality gate: `npx aislop ci --changes` (config `.aislop/config.yml`,
  `ci.failBelow: 80`, error-severity gate; CI leg `.forgejo/workflows/aislop.yaml`).
  Also `aislop` skill run before hand-back (AGENTS.md Comments rule).
- `rulesync generate --check` + the surface suites are what CARD.yaml `:45,:52`
  name as this ticket's gates.

## 6. Kickoff facts (from STATE.json — machine state, trust these)

Folder `.agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning`;
variant `pr`; branch/worktree `cf-254-refactor-agent-context-tuning` (minted from
main@75c82a35, `kickoff-mint-branch.sh` MINTED); coord session
`ses_d930a1f92ffeWBzdsblmbYIEJa`; route `route:flash-local`→served
`gpu-ai/qwen3.8-flash-next-radiance-long-context` (declared 524288); card checked
Lifecycle = Kickoff, Exploration, Agent Decides Research, Planning, Test Writing,
Chunk Development, Chunk Review, Final Review, **Deployment** (so this run's OWN
end state is the item-5 shape: PR created at end, CI read back green, friction/
questions ride PR boxes); HITL stops = Final Review, Deployment. Card labels:
`Bucket: Context`, `Provider: Local`, `Pipeline: Context`.

## 7. Drift-risk map (two+ sources restating one rule)

1. **Sanctioned stop text** — byte-equal in 4 homes: `boards:258`, `boards:658`,
   board-coord bodies `:556`/twin, plugin `reconcile.ts:71`; plus
   `pipeline-push-pr:177` carries the SECOND (‑pr‑with‑PR) message byte-equal in
   its two homes (`pipeline-push-pr:175-181` ↔ `boards:260`). Any item-4 wording
   move must rotate all homes in one commit (cf140 test lanes pin equality).
2. **Batched question protocol** — authority `boards:652-667`; digest in each
   coord body (single paragraph `:556`); verbatim block re-carried into every
   agent-plan launch `boards:671-676`. Item 3 edits must move all three shapes.
3. **Always-link** — `boards:252` (reconciler) and `pipeline-push-pr:68` (PR
   mentions) already cross-cite; adding the coord rule to `pipeline-role-coord`
   must cite, not restate, their URL forms (canonical card URL + session-link
   law `boards:70-76`).
4. **PR end state** — authority `pipeline-push-pr:153-169`; cited (not restated)
   at `pipeline-role-coord:28/:30/:31/:63`, `boards:45`, board-coord-pr `:525`.
5. **Permission truth triad** — every grant change moves (a) the subagent source,
   (b) `.opencode/skills/agents-sync/references/permissions.md` role-matrix cell
   (`:25-30` coord/reconciler cells enumerate every row — the cf-197 lesson "a
   permission-block change is only done when its matrix row moved too"), and
   (c) the pinning suites (`card-reconcile/surface.sh`, `agent-perms`,
   `cf197-permissions-audit`). Note the matrix file lives under
   `.opencode/skills/agents-sync/` — but it is a rulesync-managed skill source at
   `.rulesync/skills/agents-sync/references/permissions.md` (verify path before
   editing; `.opencode/skills/**` is generated).
   **Correction/anchor:** the source is `.rulesync/skills/agents-sync/` (listed in
   `.rulesync/skills/`); its references/ files were not enumerated this session —
   agent-test/plan should `ls` before editing.
6. **Twin law** — board-coord `-local`↔`-pr` shared rows in one commit (role-coord
   `:67`); AGENTS.md-source `agents-sync` mirror rows in `.rulesync/rules/overview.md`
   (the `agent-*` bullet `:199+` region) restate rosters/permissions at summary depth.

## 8. Open points (no questions asked, per no-questions rule)

- O1: Where the AD-252/AD-253 HANDOFF.md transcriptions actually landed — NOT in
  any checkout on this machine (evidence §1). The documented process should pin the
  destination; best-guess per repo precedent = the ticket folder (`HANDOFF*.md`
  naming, cf-140 precedent `HANDOFF-runbook.md`).
- O2: Item 5 vs the 2026-12-11 ruling — "Final Code Review pass ⇒ push+PR" is
  today released only on `Deployment`-checked `-pr` runs; widening to all `-pr`
  runs contradicts a live owner ruling. Plan should present this as a batched
  question with the recommendation to keep the ruled gate (ruling is explicit
  "nothing wider").
- O3: Item 2's exact grant shape (paths + folder creation) — mechanics grounded in
  §1; the scoped pattern is `edit .agents/plans/**/HANDOFF*.md allow` (or a
  narrower `HANDOFF.md` literal) riding after `edit * deny`; whether to ALSO grant
  sibling names (`HANDOFF-runbook.md`-style) is a plan choice; `*` matches `/` in
  this matcher, so over-broad prefixes silently widen — the `cf196` boundary test
  (`card-reconcile/surface.sh:247-249`) will demand non-named paths stay denied.
- O4: `agents-sync` role-matrix reference file path under `.rulesync/skills/agents-sync/`
  (references/ mirror of the `.opencode` copy seen this session) — confirm before edit.
- O5: Additional-request #1's "make lean unconditional" vs reality: deployed
  `:v162` does NOT advertise `with_checklists` (probed), so an unconditional
  lean ask today would fail the call on the deployed build (the card-runner
  `preloadRejectsLean` test models exactly that error shape). The honest choices
  are (a) keep the probe-gate wording but make the PROBE non-skippable, or
  (b) server-side lean default + redeploy (owner green-lit). Plan decision, not a
  scout call.
- O6: Whether item 1's process doc also needs the reconciler SHELL route (none:
  writes go through `edit`; spawn-a-coord fallback stays the documented escape for
  non-HANDOFF content).

RESULT
status: DONE
chunk: exploration
files_changed: [.agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning/EXPLORE.md]
commands_run: [read CARD.yaml/STATE.json => pass, grep HANDOFF across repo (+find /home/coder /tmp, git log --all --diff-filter=A, worktree list) => pass (no AD-252/253 HANDOFF.md on disk; only cf-140 HANDOFF-runbook.md), read agent-card-reconcile.md/agent-plan.md/agent-board-coord-pr.md + diff -local|-pr => pass, read pipeline-role-coord/pipeline-role-plan/pipeline-kickoff/pipeline-push-pr/pipeline-gates/boards SKILL.md => pass, grep with_checklists repo-wide + read server.py:1891-2101 anchors => pass (arg in source, default True), dev-boards tools/list probe via execute => pass (deployed preload_board has NO with_checklists — :v162 lags), read services dev/gpu values wekan-mcp pins => pass (:v162 x3), read .agents/loops/card-reconcile.md => pass, read rulesync.jsonc + rulesync --version => pass (37.0.0 global, no local bin), ls tests/ + head agent-perms/cf197 suites + grep card-reconcile pins => pass, read .opencode/opencode.jsonc permissions array + .aislop/config.yml + templates/PLAN.md + agent-board/agent-explore rows + reconcile.ts:71 => pass]
deviations: none
friction: HANDOFF.md artifacts for AD-252/253 absent everywhere on disk — recorded as open point O1 rather than blocking; `.opencode/skills/agents-sync/references/` was read but the `.rulesync/skills/agents-sync/references/` sibling was not enumerated (O4) since the exploration edit-scope only needed the matrix content.
open_questions: [O1 where AD-252/253 transcriptions landed (needs owner recall; not research), O2 item-5 widening vs the 2026-12-11 "nothing wider" ruling — batched plan question, O3 exact HANDOFF grant shape choice, O4 confirm .rulesync agents-sync references path before editing, O5 lean-preload wording-vs-server-default choice (needs research: no), O6 none beyond above]
next_suggested: agent-plan drafts chunks keyed per CARD.yaml item with EXPLORE §1-§7 as the file/line map; the batched plan round carries O2 (owner ruling) and O5; Exploration HITL is unchecked on the card, so proceed straight to Planning.
