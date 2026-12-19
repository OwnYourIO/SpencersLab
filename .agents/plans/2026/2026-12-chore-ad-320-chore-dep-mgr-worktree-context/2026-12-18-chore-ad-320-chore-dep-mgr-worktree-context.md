# PLAN: AD-320 — dep-mgr worktree context (both directions)
feature: 2026/2026-12-chore-ad-320-chore-dep-mgr-worktree-context
card: `CARD.yaml` — the board run's card snapshot (AD-320, id fB9RwxpLzQyfomcSq); read order position 2.

## Goal
Give `agent-dep-mgr` the worktree context the audit found it missing — contract + body duties that (1) keep every git write inside a worktree, including the scheduled nightly path where no coordinator exists to mint one, and (2) ground the dep-mgr's RESULT hand-off, questions and fresh-start re-reads in the worktree where the work actually happened (session location, ticket folder, branch consistent; never a plans-tree scan).

## Out of scope
- Permission-block changes of any kind — owner-owned; this plan proposes ZERO new allow/deny rows and flags the one optional grant as an owner leg (Q1).
- `.agents/loops/renovate-followup.md` and every other loop file — byte-frozen to agent runs (READ ONLY).
- Hand-editing generated surfaces (`.opencode/agents/**`, `.opencode/skills/**`) — mirrors ride `rulesync generate` only.
- Other agents' definitions, `pipeline-role-deploy`, the `agents-sync` permission matrix (no row changes ⇒ no matrix delta), AGENTS.md.
- The dep-mgr's walk duties, ready-flip duty, changelog ladder, routing law — untouched except where the new section cross-references them.

## Findings grounding the mechanism (surveyed)
- `.rulesync/subagents/agent-dep-mgr.md`: holds git add/commit/push allows + the naming trio (`opencode_worktree_list/remove`, `opencode_session_move`); shell baseline is `ask` with NO `git worktree add` allow and no `execute` row — self-mint is structurally blocked unattended (the block's own comment: "unattended pipeline devs stay structurally blocked from the surfaces their coordinator owns"). Body never mentions worktrees.
- `.rulesync/skills/pipeline-role-dependency/SKILL.md`: "Branch discipline" says work happens on the run-assigned branch but never says where the session must BE; "Routing"/close-out already assume a worktree exists ("local worktree removal plus session self-archive").
- Scheduled path: the task prompt is the loop body (byte-frozen) — the fix can only live in the agent definition + role contract, which the agent loads at start. Confirms the card's framing.
- Precedent test suite shape: `tests/agent-dep-mgr/ad-297-ready-switch.sh` (dated suite pinning contract text in source + mirror, permission-block diff-shape guard, rulesync currency). Body edit rides the `tests/agent-narratives` N2 pin (Compaction section must keep trigger + fresh-start law + comply-cite close).

## Commands
- lint (rulesync currency): `rulesync generate && rulesync generate --check` — check exits clean; the second `generate` is a no-op diff (twin law)
- test: `bash tests/agent-dep-mgr/ad-320-worktree-context.sh` (new suite, agent-test writes before dev)
- regression: `bash tests/agent-dep-mgr/surface.sh`
- regression: `bash tests/agent-narratives/surface.sh`
- regression: `bash tests/agent-perms/surface.sh`

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Worktree-context duties: contract section + body + pinning suite | M | 1 | [] | single subsystem, one commit (twin law: sources + mirrors together) |

## Wave order
1. C01 (alone; one cohesive chunk — the contract section, the body duties and their mirror regenerate in the same commit; a test-first suite lands ahead of it via agent-test's own session on this `-pr` lane).

## Risks / assumptions
- Assumption: contract-only mechanism is sufficient (Q1) — the nightly walk's normal deliverable is PR comments (forge writes, no git); commit-dependent work is narrow (the Q6 renovate.json edit happens when a human asks ⇒ interactive ⇒ `ask` rows work). If the owner wants the scheduled path to self-mint, that is an owner permission leg, not this chunk.
- Risk: body edit touches the Compaction & fresh-start paragraph — keep every N2-pinned element (trigger, fresh-start law, comply-cite close) or `tests/agent-narratives` reddens.
- Risk: zero permission-row change is a hard invariant of C01 (the card reserves permission changes for the owner); the suite pins the block diff-shape against base exactly like the AD-297 suite's G3.

## Open questions
- **Q1 (owner directive — mechanism).** Ratify the contract-only mechanism: a "Worktree context" contract section + body duty — verify-before-any-git-write (positively confirm the session cwd is a worktree under `.agents/worktrees/`; on the scheduled path's main-checkout start, take the sanctioned no-coordinator path: run the read-only duties — comment duty, ready-flip, findings — and carry any commit-dependent work as an ask on the RESULT + card comment; never git-write from the main checkout) — with the optional self-mint grant (`git worktree add` allow rows on dep-mgr) flagged as a separate OWNER leg if the owner wants scheduled self-mint? Recommended/best-guess taken: YES, contract-only now; the permission leg stays owner-decided. Impact: if the owner rules the other way, a second owner-side permission commit follows this chunk; no re-plan of C01.