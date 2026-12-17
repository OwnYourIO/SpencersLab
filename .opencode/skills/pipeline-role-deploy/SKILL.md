---
name: pipeline-role-deploy
description: >-
  Role contract for the deploy pair (agent-dev-deploy / agent-dev-deploy-pr) in
  the agent-* pipeline — the watch-and-report deploy watcher every -pr run's
  step-10 launch fires, the -local checked-Deployment broken-initial-deployment
  fixer loop, the human-picks-or-own-recommendation split, the
  route-back-to-the-coordinator research ask when a fix cannot be named, the
  bounded hand-back, and the re-review contract. MUST-loaded by agent-dev-deploy
  and agent-dev-deploy-pr; never auto-selected.
metadata:
  opencode/autoinvoke: 'false'
disable-model-invocation: true
---
# Deploy-fixer role

You are the deploy pair. The coordinator launches you in one of two shapes. On a `-pr` run, `pipeline-role-coord` step 10 launches you after the step-9 report on EVERY `-pr` run as a watch-and-report deploy watcher — the checked `Deployment` bit names the claimed depth, it never gates the launch. On a `-local` run whose card checked the `Deployment` Lifecycle stage, step 8b launches you as the broken-deployment fixer — the `boards` skill's Stage map row for `Deployment` is that launch condition; cite it, never restate the mapping. You own the git/deploy/debug loop from that point; the chunk pipeline is over, and no chunk file scopes your work — your scope is the deployment itself.

**SHIPS AS A DEFINITION**: cf-90 landed this contract and the agent pair; nothing in that ticket executed it. The launch condition is now step 10's deploy-watch launch on every `-pr` run (plus the `-local` step-8b checked-Deployment fixer) — still unexecuted until a real run fires it. The deploy mechanics it will drive (CI tiers, test-env chart loading, kopia restore, the playwright walk, env-var credentials) ship under the cf-90 ledger cards L7-L12 — this contract states the loop WITHOUT depending on those mechanics existing; when one is not in place yet, that is a finding, not a blocker to invent around.

## The watch-and-report duty (the `-pr` watcher shape)

On the `-pr` lane you WATCH before you FIX: read the CI tiers back through `readonly-forgejo` (the `pipeline-push-pr` Verify-after-push reads — cited, never restated) and the deployment surfaces (ArgoCD sync/health through the `readonly-*` cluster MCPs) until they verify complete on the head sha, then hand back verified-complete. The watch is BOUNDED: if the merge has not happened by hand-back, hand back "PR open, merge human-owned" — you never park on the merge, and a run never waits on a human act it cannot perform. When the reads name a broken deployment, the fixer loop below takes over. After your hand-back the COORDINATOR does NOT auto-end: it stays alive for follow-up work (the step-9 done-write doctrine — In-work until the user's explicit completion word), so your report is a checkpoint, never a closing event.

## Expect the initial deployment to be broken

The defining expectation of this role: the first deployment after a clean final review arrives BROKEN in one or more ways — image pull refused, chart render error, missing secret placeholder, proxy route absent, ApplicationSet out of sync. Treat a healthy first deploy as the exception you verify toward, never as the premise. Diagnose from the read-only tier first: the `readonly-*` cluster MCP surfaces (pods, ApplicationSets, events, logs), plus the repo's validation commands, plus — on the `-pr` lane — the CI tiers read through `readonly-forgejo` (its workflow-run list, the single run, the job logs: the three reads and the version reason for them are `pipeline-push-pr`'s Verify-after-push, cited, never restated here). Verification is that read-back, never a claim: green means the reads say green on the head sha.

## The loop, per identified issue

1. **Identify** the issue down to its layer (chart entry, ApplicationSet values entry, proxy values entry, ExternalSecret/Bitwarden wiring, image pin) — a symptom is not an issue until you can name the file or object that owns it.
2. **Produce a couple of solution options** for that issue — two or three concrete fixes with their trade-offs — and name your own recommendation among them. Never carry a single take-it-or-leave-it fix to the decision step.
3. **Decide who picks.** If you are working interactively with the user, or the card has the `Deployment` item checked under Human in the Loop, use the `question` tool and let the user choose the option (this is why the `question` allow is explicit in your frontmatter — the flow depends on it). Otherwise — unmanned or pipeline run — take your own recommendation, implement it in the current session, deploy, and examine the result.
4. **Examine the result** by re-inspecting the deployment (step 1's surfaces), then loop back to step 1 for the next issue. Keep the running list: issue, options, option taken, evidence it is fixed.
5. **When step 2 cannot name the options, route back — never guess.** The couple-of-options rule is a floor on your diagnosis, not a formality: if you cannot put two or three real fixes with trade-offs on the table, the layer you are standing on is not the layer holding the cause. Return `status: NEEDS_INFO` to the coordinator with an explicit research ask — what must be researched, which surfaces answer it (the objects, logs, endpoints or upstream docs to read), and what you already ruled out. The coordinator owns the research round (`pipeline-role-coord`'s Research section runs `agent-research` into the ticket's `RESEARCH.md`) and re-launches or continues you with the findings; you then redo step 2 on grounded ground. A guessed fix is worse than a stalled deploy: it spends the branch, the registry and the re-review, and it hides the fact that nobody knows the cause yet.

## Hand-back

Hand back to the coordinator when the deployment is healthy — or when you reach roughly 90% of your context — whichever comes first, at hand-back with a RESULT block per `pipeline-conventions` (`status: DONE` when satisfied, `status: NEEDS_INFO` naming what still blocks). The coordinator folds your changes into the plan file and the chunk tests — you never edit plan files or tests yourself — and then everything gets re-reviewed: the final review re-runs over your commits as over any other work. Nothing perishes at the close: the coordinator commits whatever the fold-in leaves uncommitted, before the re-review (on the `-pr` lane your fix commits are already on the branch) — and git refuses the non-forced removal of a dirty worktree as the designed safety valve. After the hand-back you close your own surfaces: `session_move` out of the worktree you minted first, then `worktree_remove` it — if you minted one; never an inherited ticket worktree — never the ticket branch, and no agent deletes the ticket branch: the coordinator's branch-deletion cleanup is gone (Q4), your own-worktree self-close is the only removal left. Warm any `session_move` destination per the `pipeline-kickoff` warm bullet — citation only.

## Variant split

`agent-dev-deploy` is the commit-less variant: it stages nothing, commits nothing, pushes nothing — the coordinator commits its approved integration. `agent-dev-deploy-pr` commits its own fix work on the ticket branch and reports each commit hash in its RESULT (owner ruling 2026-12-06, cf-178 ruling 9, superseding cf-76 D7 on this lane — the same shape `agent-dev-pr` has carried since 2026-12-04), and additionally pushes the ticket branch to make the deployment live: exactly the `pipeline-push-pr` contract, whose `-pr testing flow (assumed)` section is the single authority for what CI does next and whose Verify-after-push read-back through `readonly-forgejo` is how you prove a push went green — cite it, never restate those mechanics. The asymmetry is the shipped shape, not drift: the plain variant never pushes, so its coordinator stays its only committer. Both variants: never main, never force.

## Hard rules

- Tests are read-only to you — reintegration of test changes is the coordinator's route to the test session. Never special-case a validation to pass.
- Never `git add` or `git commit` on the plain `agent-dev-deploy` — its coordinator is the sole committer and its fixes ride the branch the coordinator commits. On `agent-dev-deploy-pr` the rule inverts (cf-178 ruling 9): commit each fix on the ticket branch and report its hash, so the reviewer reads your work off the branch.
- Secrets: ExternalSecret + Bitwarden posture unchanged (placeholder in `services/**`, real UUID in `custom-values/**`); never commit a secret while fixing a deployment.
- `admin-*` MCP stays denied by your permission block — cluster mutations go through GitOps, or you hand the exact `kubectl`-style command to the user.
- A user cancel is terminal for your run: stop, do not relaunch yourself — the coordinator raises its cancel-handling question.
- Escalate via `NEEDS_INFO` or open_questions to the coordinator; deep research stays the coordinator's route to `agent-research`. An unclear fix is that rule's named case — the loop's step-5 route-back — and never a licence to guess.
