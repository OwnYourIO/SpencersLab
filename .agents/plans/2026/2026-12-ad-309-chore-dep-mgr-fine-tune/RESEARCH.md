# RESEARCH — AD-309 item 3: deterministic PR-CI posture for the dep-mgr test lane

Research round commissioned by the coord (card AD-309, ticket exZi8JS4h5AxnrRZj). Ask: how to
force the dep-mgr lane's test/verification posture DETERMINISTICALLY — no locally authored
tests; instead (a) create the PR if none exists, (b) check the existing PR's CI state via
Forgejo Actions — and rank the candidate mechanisms.

## TL;DR

- The "never writes tests" half is ALREADY deterministic on the dep-mgr lane: `agent-dependency-manager`'s shipped permission block denies all three test-path subtrees, host-enforced and pinned by `tests/agent-perms`.
- The positive duty (create-or-check PR; CI read via `readonly-forgejo`) is a duty, and permission rows cannot express duties — it lands in contract text; the three-read CI shape already exists in `pipeline-push-pr` and all three tools verify on the live `readonly-forgejo` surface.
- The OpenCode plugin API offers two hook surfaces the repo's plugins don't use that fit this exactly: `ctx.session.hook("context")` (per-model-call system-instruction injection, keyed on `event.agent`) and `ctx.permission.hook("evaluate")` (can flip allow→deny on a path+agent match; configured denies stay final).
- Recommendation: C04 = contract text (role skills + coord hand-off) as the mechanism, plus one small optional plugin chunk injecting the posture via a `context` hook keyed on agent identity — deterministic delivery, no marker protocol; a permission-evaluate gate for `agent-test`-on-dep-mgr-lane is feasible but ranked a follow-up, not C04.
- Contradiction found: `pipeline-push-pr`'s "list-by-head read" has no matching tool parameter — `list_repo_pull_requests` carries no `head` filter; the deciding read must filter client-side.

## Key findings

### 1. Hook surfaces that exist today (repo precedent + official docs)

Repo-shipped, hand-written plugins (`.opencode/plugin/`, all hand-managed — `rulesync.jsonc`
keeps the hooks feature OFF):

- `ctx.session.hook("prompt", handler)` — card-runner's board-block leg
  (`.opencode/plugin/card-runner/index.ts:336-344`); the event carries
  `{prompt:{text}, agent?, sessionID}` and the handler appends to `event.prompt.text`
  (`block-hook.ts:42-89`). Runs ONCE per prompt at admission, not per model call.
  card-runner's design notes claim "EXACTLY ONE prompt hook … two live prompt hooks would
  double-inject" (`index.ts:282-297`) — that law is about the board-block leg's double
  injection; it is a repo convention, not a host limit (see docs below).
- `ctx.tool.hook("execute.before", handler)` — two registrants shipped in card-runner
  (question-recorder at `index.ts:421-428`; zombie firewall at `index.ts:438-454`) plus a
  third in question-notify (`.opencode/plugin/question-notify/index.ts:567`). The firewall
  proves the BLOCK pattern: throwing from `execute.before` stops the call ("a before-blocked
  call never runs the after leg", `index.ts:444-448`; stop literal
  `RUN_SUPERSEDED_STOP` at `firewall.ts:44,241`). Multiple registrants on the same hook are
  sanctioned when their filters are disjoint and suites locate hooks BY BEHAVIOUR.
- `ctx.tool.hook("execute.after", handler)` — aislop-gate mutates `event.result`
  (`.opencode/plugin/aislop-gate/index.ts:49-76`).
- Also shipped: `ctx.tool.transform` (registers the `pipeline_*` verbs,
  `card-runner/index.ts:403-413`), `ctx.command.register/transform`,
  `ctx.session.hook("compaction")`, `ctx.event.subscribe` (form.created pump).

Official plugin docs (https://opencode.ai/docs/build/plugins/server/, fetched 2026-12-18)
add two surfaces the repo does NOT use — both directly on-point:

- **`ctx.session.hook("context")`** — modifies the assembled system instructions/messages
  **before every model dispatch** of the agent loop ("`context` runs for the agent loop,
  including tool-driven continuations"); the event carries `agent` and a mutable `system`
  part list (`event.system.push({type:"text",text})`). "Multiple plugins can register the
  same hook. OpenCode runs them in plugin order" — a second plugin's context hook is
  explicitly supported and does NOT touch card-runner's prompt-hook surface. This is
  deterministic, compaction-surviving, per-call posture injection — strictly stronger than
  a prompt-hook append (which runs once at admission and, per card-runner's own compaction
  law, depends on the summary carrying the directive forward).
- **`ctx.permission.hook("evaluate")`** — runs after configured rules, can change `effect`
  to allow/ask/deny; the event carries `{sessionID, agent?, action, resources}`. Crucially:
  "An explicit configured `deny` is final and does not invoke the hook" — so a static
  deny can never be flipped back by a hook, and a hook can only ADD denials (allow→deny),
  which is exactly the "force" posture. Path gating uses `resources` (unlike tool hooks,
  which carry no cwd — noted in upstream issue anomalyco/opencode#50133).

Known host caveat (same docs): tool `execute.before/after` input is
`{tool, sessionID, callID}` (+args) — no agent, no cwd; resolve the agent via
`ctx.session.get({sessionID})` as card-runner does (`index.ts:325`), or use the
permission hook, which carries `agent` natively.

### 2. "No test writes" is already deterministic on the dep-mgr lane

`.rulesync/subagents/agent-dependency-manager.md:13-21` — baseline `edit '*' deny` with
three explicit denies that survive the broad allow: `charts/**/tests/**`,
`containers/**/tests/**`, `tests/**`. Its shell block (lines 153-435) allows only git/curl/
ls/helm verbs — no shape writes test files. So `agent-dep-mgr` CANNOT author tests today,
host-enforced, and the `tests/agent-perms` census pins those rows. What the permission
rows cannot do is add the POSITIVE duty (create PR / read CI) — permissions remove access;
duties live in contract text.

Contrast: `agent-test` (`.rulesync/subagents/agent-test.md:64-78`) is the mirror image —
baseline deny with the three test paths explicitly ALLOWED (writing tests IS its job) and
explicit `readonly-forgejo*` + `global-forgejo*` rows (lines 348-358) for exactly the
CI-read/PR-create legs. A static permission row cannot express "don't write tests on the
dep-mgr lane" for a lane-agnostic agent — that asymmetry is the whole enforcement problem.

### 3. How per-run posture is steered today (no plugin exists for this)

- **Launch-message instruction**: the pipeline's existing per-run steering lever — the
  commit-or-not decision rides the launch message (AD-296 Q4; `pipeline-role-test` step 4:
  "the launch message carries the commit-or-not decision, as for `agent-dev`").
- **Contract text**: role skills are MUST-loaded per agent source
  (`agent-test.md:371-372` loads `/pipeline-conventions` + `/pipeline-role-test`), and the
  coord's step-3 Test Writing hand-off text is fixed in `pipeline-role-coord/SKILL.md:19`.
- **Card/lane fields**: the boards Stage map's `Effort: Skip` cell can remove a role's
  stage entirely (`pipeline-role-coord` Stage gate) — a card-level way to make the dep-mgr
  lane not run `agent-test` at all, if that is ever the chosen shape.
- `pipeline-role-dependency` names NO CI read today: the walk is PR/diff/changelog
  (`.rulesync/skills/pipeline-role-dependency/SKILL.md:14-25,37-47`); `pipeline-role-test`
  has no dep-mgr posture. Both are greenfield text for item 3.
- `agent-dep-mgr` denies `subagent '*'` (`.rulesync/subagents/agent-dependency-manager.md:150-152`)
  — it never launches `agent-test`; the only launcher of `agent-test` is a coordinator
  (`pipeline-role-coord` step 3). So "agent-test on the dep-mgr lane" only arises when a
  coord run targets a dep-mgr-ticket — a different shape from the nightly walk. The ask
  spans both readings; the mechanism analysis covers both (see Contradictions).

### 4. The CI-read shape, verified on the live surface

`pipeline-push-pr/SKILL.md:159` (Verify after push) already names the three-read shape:
"`list_workflow_runs` scoped to the head sha, `get_workflow_run` for a run that list names,
`get_action_job_logs` on the job that failed — never by assuming a tier ran because a branch
moved." Verified against the live `readonly-forgejo` catalog (2026-12-18, via Code Mode
search):

- `list_workflow_runs({owner, repo, head_sha?, event?, status?, run_number?, …})` — has a
  first-class `head_sha` filter. ✔
- `get_workflow_run({owner, repo, run_id})` ✔; `list_action_run_jobs({run_id})` ✔ (the
  skill's shape omits it; jobs come from here between run and log);
  `get_action_job_logs({job_id, …})` ✔ (bounded byte ranges). Extras:
  `get_commit_statuses`, `list_action_run_artifacts`.
- PR-side: `list_repo_pull_requests`, `get_pull_request_by_index`, `list_pull_request_files`,
  `get_pull_request_diff` all exist — matching `pipeline-role-dependency`'s walk vocabulary.
- All three CI tools are reachable by `agent-dep-mgr` through its `readonly*` allow
  (`agent-dependency-manager.md:418-420`) and by `agent-test` through its explicit
  `readonly-forgejo*` row — no new grants for either reading.

### 5. Mechanism ranking (determinism × drift-resistance)

1. **Static permission rows (deny test paths)** — strongest enforcement class (host-side,
   final — "an explicit configured deny is final and does not invoke the hook"), pinned by
   `tests/agent-perms`. Already in place for `agent-dep-mgr`. Cannot express duties; cannot
   be lane-scoped for `agent-test`. → keeps the "no tests" half for free; zero C04 work.
2. **Plugin `context`-hook injection keyed on agent identity** — deterministic DELIVERY
   (fires on every model call of every session whose agent is `agent-dep-mgr`; no marker
   protocol, no launch-text dependency, compaction-proof). Compliance is still the model's,
   but the directive is unavoidable and re-asserted every call. Cost: one new hand-written
   plugin + a suite arm, following the shipped capability-gating/never-throw patterns.
3. **Contract text** (`pipeline-role-test` dep-mgr posture section + `pipeline-role-coord`
   step-3 lane exception + a PR-CI verification section in `pipeline-role-dependency`) —
   carries the positive duty (the only mechanism that can), MUST-load + launch-message
   marker give it real pull; failure mode is model drift/skimming with NO block behind it.
   This is the plan's Q4 best guess and the right backbone regardless of enforcement.
4. **Plugin `permission.hook("evaluate")` gate** (deny test-path edits when the session is
   flagged) — deterministic BLOCK for `agent-test`-on-dep-mgr-lane, precedent-supported
   (firewall throw pattern + documented evaluate hook). Cost is the marker protocol (the
   hook sees agent+resources, not lane; lane must be derivable — session-context scan for
   the launch marker, or a keyed instruction entry) plus the hook-vs-firewall disjointness
   law. Worthwhile only if the owner wants a hard block on that lane, not just a posture.
5. **Launch-message instruction alone** — weakest: coord must remember, no enforcement,
   drifts whenever step-3's fixed text changes.

## Contradictions and how to weigh them

- **card-runner's "EXACTLY ONE prompt hook" law vs the docs' multi-plugin support.** The
  repo law (`card-runner/index.ts:282-297`) governs the PROMPT-hook surface's board-block
  leg; the docs explicitly allow multiple plugins on the same hook in registration order.
  Weight: for this ticket the conflict is moot — the recommended injection uses the
  `context` hook (a different surface, unowned today), not a second prompt hook. Do not
  add a second prompt-hook registrant without an owner ruling.
- **The ask's phrasing** ("the `agent-test` role on dep-mgr runs") vs the lane's actual
  wiring: `agent-dep-mgr` denies `subagent` and never launches `agent-test`; a coord run on
  a dep-mgr ticket CAN launch it. Weight: cover both readings in the contract text (a
  `pipeline-role-test` posture section handles the coord-launch shape; a
  `pipeline-role-dependency` PR-CI section handles the nightly shape) — the enforcement
  analysis is unchanged either way.
- **`pipeline-push-pr`'s "list-by-head read" (line 70) vs the live tool surface.**
  `list_repo_pull_requests` has NO `head` parameter (verified in its signature, 2026-12-18);
  no dedicated by-head PR tool exists on `readonly-forgejo`. Weight: the create-or-update
  deciding read must be implemented as list-open-PRs + client-side filter on the PR's head
  ref; any C04 text that says "list by head" should say "list open PRs and filter by head
  ref" so no agent hunts for a parameter that does not exist.
- **aislop-gate's unverified notes** (tool IDs for patch-style edits, `result.content` vs
  `result.output`) show the repo's own plugins were written against an evolving host API —
  weight: any C04 plugin must capability-gate every seam and degrade with one log line,
  exactly as all three shipped plugins do.

## Implications for the plan

**Recommend C04 = contract text backbone + optional agent-keyed context-hook plugin:**

1. **Contract text (must, this is the duty carrier):**
   - `pipeline-role-test`: a "dep-mgr lane posture" section — when the run's lane is
     dep-mgr, write NO tests; instead (a) create the PR if none exists (create-or-update per
     `pipeline-push-pr`, with the by-head read spelled as filter-by-head-ref), (b) read the
     PR's CI state through the three-read shape (cite `pipeline-push-pr` Verify-after-push,
     never restate) and adjudicate; PR CI state IS the verification.
   - `pipeline-role-coord` step 3: the Test Writing hand-off carries the dep-mgr-lane
     exception (the launch text names the lane; the posture section owns the behavior).
   - `pipeline-role-dependency`: a PR-CI verification duty for the nightly walk (the
     verification the dep-mgr agent itself performs), same three-read citation.
2. **Deterministic reinforcement (optional chunk C04b, owner's call):** one small
   hand-written plugin (`.opencode/plugin/<name>/index.ts`, plain default export, capability-
   gated, never-throw, per the shipped precedents) registering
   `ctx.session.hook("context")`; when `event.agent === "agent-dep-mgr"` (post-C01 rename),
   push the posture block into `event.system`. No marker protocol needed — agent identity is
   the key; fires on every model call; invisible to card-runner's prompt-hook law. A
   `permission.hook("evaluate")` gate for `agent-test`-on-dep-mgr-lane sessions is feasible
   (rank 4 above) but needs a lane-marker protocol — keep it out of C04 unless the owner
   demands a hard block.
3. **No new grants anywhere**: both agents already carry `readonly*`/explicit
   `readonly-forgejo*` rows; the CI reads and PR transport need nothing new.
4. Whatever lands, the "never writes tests" half needs NO mechanism for `agent-dep-mgr` —
   cite its existing deny rows in the role text so reviewers don't re-add grants.

## Open questions

- Does the owner want the hard block (permission-evaluate gate) on `agent-test`-on-dep-mgr
  sessions, or is deterministic injection + contract text sufficient? (Rank 4 vs rank 2+3.)
- Is the dep-mgr-lane trigger for the `agent-test` posture the ticket type (dep-mgr chore
  tickets run through coord), the card's Lifecycle unchecked `Test Writing`, or the launch
  text? The contract text should name one authority; the boards Stage map's `Effort: Skip`
  is the existing card-level lever if a stage-removal reading is preferred.
- Post-C01 rename: the plugin's agent key must be `agent-dep-mgr` — C04 lands after C01 by
  the plan's wave order, so this is consistent, but the plugin chunk must not land before
  the rename commit.