# PLAN: Step 10 — deploy-watch launch on every -pr run; legacy cleanup removed
feature: 2026/2026-12-feat-step10-deploy-watch
card: none — chat-launched ticket (non-board folder; no `CARD.yaml`).

## Goal

Replace `pipeline-role-coord` step 10 (work-complete cleanup): on `-pr` runs the coord now launches its class deploy variant (`agent-dev-deploy-pr`) after the step-9 report to watch CI tests and the deployment and report back once verified; on `-local` runs step 10 keeps the landed pattern (stay in the ticket worktree, surfaces persist) with the legacy cleanup sequence (warm → `session_move` home → `worktree_remove` → branch-delete) and the NOT-landed once-ask removed entirely. The reconciler's top-level deploy spawn path is retired by the same change — the coord launches everywhere.

## Out of scope

- The deploy MECHANICS (CI tier workflows, test-env chart loading, playwright walks, kopia restores — ledger cards L7–L12). The watcher contract states the duty without depending on those mechanics existing, exactly as `pipeline-role-deploy` already does.
- Permission-row changes to the deploy agents themselves (their grants already cover push + CI reads; no new tool rows are minted here).
- The coord's opencode grant rows (`worktree_remove`/`session_move` become vestigial once the cleanup sequence is gone — narrowing them is a follow-up, recorded in Open questions Q3, not this ticket).
- Any change to `.agents/loops/**` (byte-frozen) or to the machine-local global config.
- The deploy agents' own worktree self-close at hand-back (`pipeline-role-deploy` hand-back paragraph) — that stays; only the branch-deletion citation pointing at step 10 moves.

## Commands

- test (surface suites that pin the edited prose — run each, expect pass):
  `bash tests/coord-inwork/surface.sh` · `bash tests/pipeline-gates/validation-fix.sh` · `bash tests/cf251-pr-endstate/surface.sh` · `bash tests/agent-dev-deploy/surface.sh` · `bash tests/agent-board-coord/rulesync-surface.sh` · `bash tests/agent-board-coord/agents-md.sh` · `bash tests/card-reconcile/surface.sh` · `bash tests/cf267-spawn-docs/surface.sh` · `bash tests/cf197-permissions-audit/surface.sh` · `bash tests/agent-narratives/surface.sh` · `bash tests/agent-perms/surface.sh` (whichever of these reds after the source edit — the full known-red set is the reviewer's to confirm by running the suites named here)
- generation: `rulesync generate` then `rulesync generate --check` (idempotence: a second `generate` is a no-op; `--check` exits clean)
- scoping: `git status --porcelain` — only `.rulesync/**` sources, their generated mirrors (`.opencode/skills/**`, `.opencode/agents/**`, `AGENTS.md`), the re-pinned surface suites, and this ticket folder may appear
- quality: `npx aislop scan --changes --json` — no error-severity findings on touched files

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Step-10 contract rewrite across the twin-law surface, regenerate, re-pin the surface suites | L | 1 | [] | single commit or the pin families go red |

## Wave order

1. C01 (alone)

## Risks / assumptions

- **Pin-family blast radius.** The prose this ticket edits is pinned by the surface suites listed under Commands (`tests/coord-inwork/surface.sh`'s i8 block pins the step-10 landed bullet verbatim; `tests/pipeline-gates/validation-fix.sh:185` pins the NOT-landed "delete the branch" ask). Source and pins must land in ONE commit or the repo's own validation gate is red between commits — this is why the whole contract edit is one chunk.
- **Twin law.** `pipeline-role-coord` is one shared skill (no twins), but the launch-surface sentences ride four coord agent sources (`agent-coord-local/pr`, `agent-board-coord-local/pr` — each carries the `agent-dev-deploy*` roster line "a checked `Lifecycle` `Deployment` stage is its only launch surface") and `agent-card-reconcile` (roster + creation-verbs + spawn-ceiling sentence). Shared-row edits land on every half in the same commit; the suites pin the pair delta.
- **Deploy contract widening.** `pipeline-role-deploy` is a fixer loop ("expect the initial deployment to be broken"); the owner's watch-and-report duty adds a watching mode. The widened contract must not lose the fixer loop — unchecked-fix runs still route back via NEEDS_INFO + research.
- **Definition-only status.** cf-90's "ships as DEFINITION ONLY — nothing fires it" survives in kind: the step-10 launch makes the firing CONDITION new (every `-pr` run), still unexecuted until a real `-pr` run happens. Do not delete that sentence's history claim; rewrite its launch-condition half.
- "tests and deployment" for the watcher = the `pipeline-push-pr` Verify-after-push CI reads on the head sha (tests) plus the deploy surfaces (ArgoCD sync/health) — mechanics stay cited, never restated.
- The coord-stays-alive rule (Q5's addition) is the step-9 done-write doctrine restated at the watcher's hand-back, not a new mechanism: the run's session stays In-work for follow-up work regardless of the watcher's report, and only the USER's explicit completion word ends it.

## Open questions

All six RESOLVED in the 2026-12-16 batched answer round (owner answers folded in; the plan was approved on the fold-in). Record kept so no later agent re-asks:

- **Q1 (step-8b collision) — RESOLVED: ABSORB.** On `-pr` runs the step-8b deploy launch is retired; step 10's deploy-watch launch (after the step-9 report, every `-pr` run) is the single deploy surface. `-local` keeps step 8b unchanged. A broken deployment the watcher finds routes back through the existing NEEDS_INFO/research loop.
- **Q2 (the checked `Deployment` bit) — RESOLVED: the bit NAMES THE DEPTH.** The watcher fires on every `-pr` run regardless of the bit; the checked bit's read-back (CI green + deployment healthy through the watcher) is the verification that names a run's VERIFIED depth — an unchecked `-pr` run gets the watcher but claims no verified depth ("PR open, review it there").
- **Q3 (vestigial cleanup grants) — RESOLVED: LEAVE.** The coord's now-unused `worktree_remove`/`session_move`/warm-cleanup grants stay untouched this ticket; narrowing is a follow-up (grants carry their own audit duty per `agents-sync` references/permissions.md).
- **Q4 (NOT-landed once-ask) — RESOLVED: DIES on both lanes.** Step 10 asks nothing on either lane; no agent removal path remains for ticket surfaces (the deploy agents' own-worktree self-close is the only removal left).
- **Q5 (watcher termination, owner-refined) — RESOLVED: bounded watch, never parks; the COORD stays alive after hand-back.** If the merge has not happened by hand-back, the watcher hands back "PR open, merge human-owned" and the run never parks on the merge. ADDITIONALLY (owner): even after the merge the coord session stays alive — follow-up work is frequent — so the coord does NOT auto-end at the watcher's hand-back; it stays In-work for follow-up, which the step-9 done-write doctrine already carries (the session stays In-work until the USER explicitly indicates the ticket is complete). The plan STATES this explicitly; no new mechanism is invented.
- **Q6 (content-landing gate survival) — RESOLVED: KEEP as a reported fact** on both lanes (`-local` where it IS the landed pattern; `-pr` as the corroborating read beside the watcher's report). Nothing downstream consumes it — no cleanup follows.