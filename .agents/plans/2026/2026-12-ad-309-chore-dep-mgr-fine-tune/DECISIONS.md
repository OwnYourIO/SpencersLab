# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Rename lands in ONE commit: sources (`.rulesync/`), generated surfaces (regenerate), and every
  pinned test copy together (agents-sync law; tests/agent-perms census/roster pins name the agent).
- Dated history keeps the old name: `.agents/plans/**` past folders, `.agents/notes/**`,
  QUESTIONS.md entries — frozen records, never rewritten.

## Decisions
- 2026-12-18 plan: item 8 supersedes the QUESTIONS.md intake resolution (coord-side-only Research
  reconcile) — Research becomes a real HITL stop item on a CORRECTED roster. Rejected: keeping the
  three-item stop set and documenting Research as coord-side behavior only (the owner's item-8
  directive outranks it; the coord re-statuses the QUESTIONS entry).
- 2026-12-18 plan: recommended corrected stop-set = `Research`, `Planning`, `Final Review`,
  `Deployment`. Rationale: HITL stops are direction-decision points; the seven pruned mirror
  names (Exploration, Agent Decides Research, Pre Plan Research, Post Plan Research, Test
  Writing, Chunk Development, Chunk Review, Single Session) are stage-execution records, not
  stops — research TIMING stays the coord's loop, research DIRECTION is the new stop. Rejected:
  re-instating all eleven (no prune — contradicts "prune some of them"); three-item set + coord-
  side Research (superseded above). Joins the batched round as Q1 only because the roster is a
  define-task the owner rules on.
- 2026-12-18 plan: loop file `.agents/loops/renovate-followup.md` — EDIT the `agent:` line in
  C01; record the loopFingerprint-rotation consequence for owner re-approval. Rejected: deferring
  the edit (leaves the loop naming a nonexistent agent definition; the task ships `enabled: false`
  with the Q11 PLACEHOLDER, so no live approval is lost either way).
- 2026-12-18 plan: corrected-roster artifact is a NEW generation file
  `board-rules-v12.99-hitl-corrected.json`; the hitl-trim artifact stays as applied history
  (README re-issue-by-generation law). Board-side apply is an owner-applied follow-up record.
- 2026-12-18 plan: item 3 (test posture) planned from contract facts — `pipeline-role-test`
  dep-mgr posture + `pipeline-role-coord` Test Writing hand-off exception; the deterministic
  force mechanism (prehook candidate) waits on the coord's research round (C04 flag). Rejected:
  guessing a plugin mechanism now.
- 2026-12-18 plan: item 7 close-out wording — "archive" = worktree removal + session self-archive
  + stop working on the branch; the PR is never closed/deleted by the agent (never-close hard
  rule stands). Owner-leg flagged as Q5 if the owner means PR closure.

- 2026-12-18 human (owner directive, fourth round): (1) agent-deploy gains a checklist item — the branch must not conflict with main; if it does, the agent addresses it (catch-up). (2) The branch must be updated before the owner can merge — the prepared catch-up recipe executes once the merge grant exists. Implemented as chunk C05 (checklist item in pipeline-role-deploy + the coord-pattern merge re-allow row on agent-deploy's floor, so the duty is executable), then a FRESH agent-deploy launch runs the prepared recipe.
- 2026-12-18 human (owner ruling, fifth round — catch-up route): the floor is AMENDED — agent-deploy gains the `git merge origin/main` re-allow alongside the existing local-main-ref spelling (tests/agent-dep-mgr t1/t2-style pins re-scoped to sanction both forms). The stale-local-main gap (local main 10 behind, un-updatable from a worktree while the main checkout holds the branch) has no agent-side path, so the origin/main form is the executable catch-up spelling. The canonical floor block stays byte-identical; the re-allow rows sit after it per the coord pattern.

## Deferred
- Plugin prehook for deterministic PR-CI verification (item 3) — deferred to the research round's
  conclusion; may become a follow-up chunk/ticket.
- Board-side checklist artifact apply (corrected roster) — owner-applied follow-up, recorded in
  C02's acceptance criteria, never agent-mutated.

## Batched-round answers + research record (2026-12-18, plan replan)
- 2026-12-18 human (Q1): corrected HITL stop-set RULED = `Research`, `Planning`, `Final Review`,
  `Deployment`; the seven other 11-name mirror items pruned. The plan's recommendation stood.
- 2026-12-18 human (Q2): board-side artifact = NEW `charts/wekan/rules/board-rules-v12.99-hitl-corrected.json`
  per the README re-issue-by-generation law; hitl-trim stays history; owner applies, never agent.
- 2026-12-18 human (Q3): loop file edited NOW in C01 (`agent:` line → `agent-dep-mgr`);
  loopFingerprint rotation recorded for owner re-approval — task ships enabled:false + Q11
  PLACEHOLDER, nothing live breaks.
- 2026-12-18 human + research (Q4): contract-text posture now (C04); RESEARCH.md (2026-12-18)
  reports the "no tests" half already host-enforced (the agent denies all three test-path
  subtrees) and ranks an agent-keyed `ctx.session.hook("context")` plugin second — ADOPTED as
  C04b (must land after C01's rename; agent key `agent-dep-mgr`). The rank-4
  `permission.hook("evaluate")` hard block on agent-test-on-dep-mgr stays a follow-up — owner's
  call, not this ticket. Contradiction recorded: `list_repo_pull_requests` has NO `head`
  parameter — the deciding read filters client-side; every text spells "list open PRs, filter
  by head ref".
- 2026-12-18 human (Q5): close-out RULED = post comment → local worktree removal → session
  self-archive; branch/PR NEVER closed or deleted by the agent.
- 2026-12-18 human (Q6): renovate.json exception RULED — config edits ARE allowed on the
  renovate branch WHEN ASKED (owner's answer, superseding the plan's best guess of
  own-ticket-branch routing); ask-if-unclear stays the runtime behavior.
- 2026-12-18 human (Q7): dated-history surfaces keep the old name; the grep validation carries
  the exclusion list.
- 2026-12-18 plan: plan finalized to `approved` — this board run's HITL set is Deployment-only
  (Planning unchecked), so no plan-approval pause fires; coord proceeds straight to Test
  Writing per the boards Stage map's Planning row.
- 2026-12-18 coord: C01 review APPROVED — two minor findings routed: minor-1 (cf197 t5 locale
  crash, sort/comm collation inversion) silently to the test session as a mechanical repair;
  minor-2 recorded HERE as the coord's note: the plan Commands' AC1 zero-hit grep must EXCLUDE
  the tests/ era-gate fixtures (14 current hits name the old name deliberately so the era-gates
  can detect the rename era) — a future plan edit folds the exclusion into the Commands text;
  until then the AC1 evidence is the b6ae58928-tree git grep (zero live hits), per the review.
- 2026-12-18 human (owner directive, third round — RECORDED ONLY, no review per the owner):
  the dep-mgr lane — "though probably the reconcile agent" per the owner — should ADD to the
  cards it handles: the `Provider: Local` label, the `Difficulty: Easy` dropdown value, and the
  `Pipeline: CICD` label. This is a future duty for the reconciler/dep-mgr doctrine (its current
  board-write bounds are comments + pause-list moves; label application and the dropdown write
  extend that bounds set — the reconcile text and the dep-mgr role skill are where it lands).
  The owner waived review for this record; the Inbox follow-up card carries it forward.