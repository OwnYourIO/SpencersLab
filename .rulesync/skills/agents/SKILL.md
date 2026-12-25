---
name: agents
description: Shared operational contract of the agent-* pipeline — plan-folder layout, file semantics, read order, and the RESULT handoff block. MUST-loaded by every pipeline agent at run start; never auto-selected.
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

# Pipeline shared conventions

The operational contract for every `agent-*` pipeline session.

## Discovery MAP

The MAP is the discovery surface: one row per load decision, keyed by
role or stage. It enforces nothing by itself — no OpenCode mechanism
forces a sub-skill or a `references/` read when a parent loads
(RESEARCH.md §5). The enforcement surface is the `## Skills` list in
each agent body, which must agree with its row here; `tests/agents-map`
pins that agreement. Load the exact ID in the Load column, at the Gate
named, and leave the Proof the row names.

| Role/stage | Load (exact ID) | Gate | Reference | Proof |
|---|---|---|---|---|
| Every pipeline agent | `agents` | Run start, before any other work | This file — plan-folder layout, read order, question channel, committers' laws, RESULT schema | The `## Skills` list in `.rulesync/subagents/<agent>.md` opens with `/agents` |
| `agent-board` (board intake) | `boards`, `boards-intake` | Run start — carve-out: owns no plan folder, loads no `agents` parent | `boards` and `boards-intake` — intake doctrine; no pipeline contract applies | The `## Skills` list carries no `/agents` line and the two board loads above |
| `agent-card-reconcile` (scheduled reconciler) | `agents-model-map` | Run start — carve-out: loads no `agents` parent; the scheduled reconciler owns no plan folder | `boards`, `boards-reconcile`, `boards-pickup`, `agents-model-map` — reconcile doctrine; board loads are not `agents`-family | The `## Skills` list carries `/agents-model-map` only among `agents`-family loads |
| `agent-board-coord` | `agents`, `agents-kickoff`, `agents-models`, `agents-model-map`, `agents-gates`, `agents-push-pr`, `agents-role-coord` | Run start — all at once, do not stage-gate coords; `agents-push-pr` on `-pr` runs only | `agents-role-coord` — coord step loop; `agents-models` (85 KB) stays all-at-once, proven behaviour, RESEARCH.md §5(a) trade-off. `agents-sync` is not an `agents`-family load; coords reach it by description when syncing or auditing permissions | The `## Skills` list in `.rulesync/subagents/agent-board-coord.md` carries the same seven loads |
| `agent-variant-coord` | `agents`, `agents-kickoff`, `agents-models`, `agents-model-map`, `agents-gates`, `agents-push-pr`, `agents-role-coord` | Run start — all at once, do not stage-gate coords; `agents-push-pr` on `-pr` runs only | `agents-role-coord` — coord step loop; `agents-models` (85 KB) stays all-at-once, proven behaviour, RESEARCH.md §5(a) trade-off. `agents-sync` is not an `agents`-family load; coords reach it by description when syncing or auditing permissions | The `## Skills` list in `.rulesync/subagents/agent-variant-coord.md` carries the same seven loads |
| `agent-dep-coord` | `agents`, `agents-kickoff`, `agents-models`, `agents-gates`, `agents-role-coord` | Run start — all at once (coord shape, minus the named carve-outs in Reference) | Carve-out: no `agents-model-map` (board-side Model Map kickoff semantics; dep-coord routes via `agents-models` and reads its own card once) and no `agents-push-pr` (commit-only; push legs ride its `agent-deploy` launch, which loads `agents-push-pr`). Its `boards-*` set is cross-referenced to the D02 MAP (Q26), decided there, not here. `agents-sync` is not an `agents`-family load; coords reach it by description when syncing or auditing permissions | The `## Skills` list in `.rulesync/subagents/agent-dep-coord.md` carries exactly the five loads above |
| `agent-plan` | `agents`, `agents-role-plan` | Run start, with `agents` | `agents-role-plan` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-plan.md` carries the same two loads |
| `agent-test` | `agents`, `agents-role-test` | Run start, with `agents` | `agents-role-test` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-test.md` carries the same two loads |
| `agent-dev` | `agents`, `agents-role-dev` | Run start, with `agents` | `agents-role-dev` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-dev.md` carries the same two loads |
| `agent-review` | `agents`, `agents-role-review` | Run start, with `agents` | `agents-role-review` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-review.md` carries the same two loads |
| `agent-deploy` | `agents`, `agents-role-deploy`, `agents-push-pr` | Run start, with `agents`; `agents-push-pr` on `-pr` runs only | `agents-role-deploy` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-deploy.md` carries the same three loads |
| `agent-research` | `agents`, `agents-role-research` | Run start, with `agents` | `agents-role-research` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-research.md` carries the same two loads |
| `agent-explore` | `agents`, `agents-role-explore` | Run start, with `agents` | `agents-role-explore` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-explore.md` carries the same two loads |
| `agent-fuser` | `agents`, `agents-role-fuser` | Run start, with `agents` | `agents-role-fuser` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-fuser.md` carries the same two loads |
| `agent-dep-mgr` (dependency) | `agents`, `agents-role-dependency` | Run start, with `agents` | `agents-role-dependency` — the role contract for the agent's own role | The `## Skills` list in `.rulesync/subagents/agent-dep-mgr.md` carries the same two loads |
| Board runs (any board-driven run) | `boards`, `boards-*` | Run start, with the coord's `agents` set above | The D02 MAP in `boards/SKILL.md` — board load sets, gates and references live there by name; boards doctrine is not duplicated here | The `## Skills` list in the board agent's body carries the board loads named by the D02 MAP |
| Machine-global `opencode` question | Read `references/opencode-global.md` (a reference, not a skill load) | Read before answering any global-config / machine-global `opencode` question | `references/opencode-global.md` itself — audit record, degrade path, and owner leg | Cite an audit-record, degrade, or owner-leg fact that exists only in that file, in the RESULT / handoff |

## Standalone role-*

The standalone `role-*` skills (`role-dev`, `role-planner`, `role-review`, `role-admin`) are a separate family for the standalone `dev`/`planner`/`review`/`admin` agents: they keep their names and are not baked into this parent (Q2/Q23). They never share an agent with an `agents-role-*` contract — pipeline agents load `agents` plus their own `agents-role-*`, standalone agents load only their `role-*` — and baking them in would force pipeline conventions onto agents that run no pipeline. The overlap assessment (line counts and pairs) lives in `DECISIONS.md` (AD-478 C04).

## Plan folders

Every feature gets its own folder under the plan root `.agents/plans/`, named `<yyyy>/<yyyy-mm>-<type>-<slug>/` (e.g. `.agents/plans/2026/2026-10-feat-searxng-rate-limits/`), where `<type>` is one of feat|bug|debug|dep|refactor|chore|docs:
- The plan file (`<yyyy-mm-dd>-<type>-<slug>.md` — the `templates/PLAN.md` boilerplate, renamed on copy) is the plan of record: goal, scope, chunk table, order/waves. Everyone reads it; only plan/coord write it. The one sanctioned second plan file is `<plan-file>-fusion.md`, written by `agent-fuser` when parallel runs of the ticket are fused; the base session executes it as a replan.
- `STATE.json` — machine state: feature folder, current wave, per-chunk status, retries, verdicts, last handoff. Only coord writes it. Its `updated_at` is a displayed stamp, so it follows the workspace clock — workspace-local ISO-8601 WITH offset, the UTC `Z` form when `$TZ` is unresolvable (cf-96 OQ4) — and never an epoch-ms value, because instants are values, not stamps.
- `DECISIONS.md` — append-only log of decisions, rejected alternatives, conventions. Read it before acting; add to it only if you are plan or coord.
- `RESEARCH.md` — optional: the deep-research summary `agent-research` writes on demand, next to the plan file (findings with sources, contradictions, implications for the plan). The main-checkout carve-out of the `EXPLORE.md` bullet governs this file the same way. Everyone reads it at run start if it exists.
- `EXPLORE.md` — optional: the exploration summary `agent-explore` writes next to the plan file before research and planning (grounded file locations, MCP/cluster ids, call shapes, gotchas). Multi-scout shape, stated once HERE: when the coord commissions several scouts, they all write the ONE file — one section per scout, each scout appending only its own named section — so parallel writers never collide in the shared file; the `agent-explore` body cites this shape, never restates it. Main-checkout carve-out, also stated once HERE (AD-386): when the scout's checkout is the main branch or main worktree — `git branch --show-current` in the scout's own working directory equal to `main` is the detection, one signal covering both readings because a linked worktree never holds `main` — the scout writes nothing, even when a feature-folder path is handed, and hands its section back in the RESULT-bearing message; the launching coord persists the findings into the ticket folder. The motivating case is a card run without `Kickoff (rename + worktree)` — uncommitted-in-place on the landing checkout, `main` included. Everyone reads it at run start if it exists.
- `FRICTION.md` — append-only friction log: what blocked or slowed agents down, each with the resolution used. Everyone reads it at run start so known workarounds are not rediscovered; agents report new items via RESULT `friction:`; only coord appends.
- `QUESTIONS.md` — append-only question ledger: every question the coord considered while triaging it, with its options and the answer taken. Only coord writes it; it is minted into the ticket folder at intake from `.agents/plans/templates/QUESTIONS.md`. Everyone reads it at run start so a recorded question is never re-asked.
- `chunks/<chunk-id>.md` — one file per chunk: tasks, files in scope, acceptance criteria, test list, review notes.
- `CARD.yaml` — board runs only: the card this run holds — request text, checklists, labels, edges, slug stack, attachment NAMES (never their content — the file stays a card snapshot, not a file store); coordinator-written at kickoff (from one `get_card_details` call), reconciler-refreshed on human changes. A non-board run has no card and no such file. The format's single normative home is the mirrored `skills/wekan/wekan-mcp/SKILL.md` Card details block section — cited, never restated here.
- `STATE.json` `kickoff.parallel_sessions {raw, effective}` — the card's `Parallel Sessions` ceiling (the STATE key moved with the field rename, AD-296 C04): unset defaults to **4** for FAN-OUT sizing; the writer-overlap prohibition (one session at a time holds the tracked files) is unchanged and independent of the number. `agents-role-coord` step 4 owns the law — the split is stated there, cited here.
- `STATE.json` `kickoff.session_model` and `kickoff.resolved_models {route, plan, code, context}` — coordinator-written machine state (cf-178): the session record read once at Hand-off (the `agents-kickoff` skill owns the read), carrying what the run ACTUALLY runs on — the session's own model, the alias route (or `inherited`), the resolved plan/code ids, and the declared-vs-effective context pair. Every later agent READS these instead of re-deriving model facts from memory or prose; only coord writes them. The template line-set lives in `.agents/plans/templates/STATE.json`; the resolution law lives in `agents-models` (Routes).

Blank templates live in `.agents/plans/templates/`; `agent-plan` copies them into the new feature folder.

## Files are the bus

You never receive another agent's conversation and you must not assume shared memory. Read first, then act:
1. `STATE.json` (inside the feature folder)
2. `CARD.yaml` (board runs only, if it exists — the card this run holds; a non-board run has no card and reads straight to the chunk file)
3. the chunk file you were given
4. the parts of the plan file you need
5. `DECISIONS.md`
6. `RESEARCH.md` (if it exists — research grounded upstream of you)
7. `EXPLORE.md` (if it exists — exploration grounding from `agent-explore`)
8. `FRICTION.md` (known workarounds — do not rediscover them)
9. `QUESTIONS.md` (questions already considered and the answers taken — do not re-ask them)

Any agent consuming a card includes that card's COMMENTS in its handoff — follow-up information lives there; the comments block's shape stays the mirrored `skills/wekan/wekan-mcp/SKILL.md` Card details block schema's (cited, never restated).

## Question channel

The ONE question-channel table (AD-296 brief K-e): asker type × run shape → the channel an ask takes. Single-authored HERE; `agents-role-coord`, `agents-gates`, `boards`, `agents-push-pr` and `agents-role-plan` cite this table by name and carry no second copy. The table states WHERE an ask travels, never WHETHER one happens — `agents-role-coord`'s "Question triage" ladder owns that, and no channel cancels a pipeline gate.

| Asker | Interactive `-local` | `-pr` with an open PR | Board `Interactive: Real Time` | Board `Async` / `None` | Scheduled tick |
|---|---|---|---|---|---|
| coord | live `question` (sanctioned stops only) | PR check-box block | live `question` + question-notify push | card comment; PR check-box block once a PR exists | RESULT open_questions + continue |
| plan | RESULT open_questions — coord carries the round | RESULT open_questions — coord carries the round | card comment via the coord's batched round | written ask, never waited on | written ask, never waited on |
| test / dev / deploy / review | RESULT open_questions — coord routes | RESULT open_questions — coord routes | card comment via the coord | RESULT open_questions + continue | RESULT open_questions + continue |
| reconcile | n/a — it asks nothing live; escalations ride the card comment | n/a | card comment | card comment | card comment + tick report |
| board-intake | live `question` (the PROPOSE round — sanctioned) | live `question` (PROPOSE) | live `question` (PROPOSE) | card comment | card comment |

Named exception (AD-310, route-back-ask shape only): the deploy watcher's route-back ask additionally travels the session-prompt route to the run's `kickoff.coord_session` — the message leg `agents-role-deploy` owns, cited here, never restated. It adds one delivery leg to that one ask shape; every other cell of the "test / dev / deploy / review" row keeps the table's answer, and no citer gains a second table copy.

## Committers' laws

The laws that travel with the COMMIT right — whoever commits obeys them. Every other surface CITES this section by name, never restates it (AD-296 C07, brief K(d)/K(b)/L). Who HOLDS the commit right is lane-scoped and single-homed: on `-local` the coordinator alone; on `-pr` a roster of FOUR — coord (bookkeeping), `agent-dev` (chunk commits), `agent-test` (test commits and the run's FIRST PR) and `agent-deploy` (fix commits) — named once in `agents-role-coord`'s Git section (AD-296 C10, Q10) and cited everywhere else, never restated.

- **Model-read law.** The session record read at hand-off (`opencode api get /api/session/$OPENCODE_SESSION_ID` → `data.model.{providerID,id,variant}`) is the sole authority on what a run actually executes; an agent never re-derives a model fact from memory or prose, and reports "not read" instead of guessing.
- **Trailer law.** On a board run every commit carries the card-link trailer `Card: AD-<cardNumber> <slug>`, appended with `git interpret-trailers --trailer "Card: AD-<cardNumber> <slug>"`, never a hand-typed footer line: the trailer survives squash-merge and answers "did it land?" from merged main by grepping the log for the `AD-<cardNumber>` id, with no forge API (the R5 layer-2 join — layer 1 is the reconciler's branch→PR lookup, layer 3 the `agents-push-pr` PR-body footer; the card identity is `_id`-keyed there because `card_number` re-counters on board moves). Non-board runs (no card) carry no trailer.
- **Card-id naming.** On a board run a committer starts its branch name AND its commit-message subject with the card id in the form `AD-<n>`; a non-board run keeps the existing slug-naming law. The kickoff mint already agrees with this law — `scripts/kickoff-mint-branch.sh` mints branch == worktree basename, and this board's kickoff mints `ad-<n>-…` slugs — so the naming law describes the slug the kickoff mints and adds no second rule.
- **Dep-update no-commit law.** AD-352 (owner ask 2026-12-18, reading A): a dependency update that needs no functional code changes for tests to pass — the change confined to tests and/or context — earns NO commit from the three named agents (the coord family, `agent-deploy`, `agent-dep-mgr`): each withholds the commit it would otherwise make and delivers its findings as a comment on the PR; where an agent holds no PR-comment write channel the deliverable degrades to RESULT + card comment, never a new grant.

## RESULT block

End every hand-back with exactly this block (the coordinator parses it):

```
RESULT
status: DONE | BLOCKED | NEEDS_INFO | CHANGES_REQUESTED
chunk: <chunk-id, "plan", or "fusion">
files_changed: [<paths>]
commands_run: [<cmd> => pass|fail]
deviations: <anything you did differently from the chunk/plan, or "none">
friction: <one line per item: what blocked/slowed the run + resolution used, or "none">
open_questions: <questions for coord/human, or "none">
next_suggested: <what you think should happen next, one line>
```
