# PLAN: agent-dep lane tweaks — kickoff branch checkout, conditional safe-to-merge cleanup, dep-mgr approve+merge, post-merge verification
feature: 2026/2026-12-chore-agent-dep-lane-tweaks
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Four tweaks to the dependency-lane agent machinery, all landing as edits in `.rulesync/` sources with regenerated twins: (1) a dep run's kickoff checks out the card/PR's existing renovate head branch instead of minting a fresh one; (2) `agent-dep-coord` performs a conditional safe-to-merge cleanup (session archive + worktree + local branch) as its LAST step, gated on clean deploy verification, and makes NO claim-time board preload — it reads its own card and works from it (owner directive 2026-12-20); (3) `agent-dep-mgr` gains a narrow approve+merge duty for safe-to-merge dep PRs — the merge itself GATED ON A GREEN CI READ BEFORE MERGING (owner ruling, batched round 2026-12-20: "It should not be merged until ALL stages pass, thus no red possible"); (4) after the merge the coord launches `agent-deploy` to watch the job and verify the cluster state — per the owner direction of 2026-12-20 that post-merge verification is the cleanup gate. Chain order (owner-ruled): dep-mgr verdict LOW or SAFE (treated identically for the merge decision — owner directive 2026-12-20) → CI/build+test read back GREEN (pre-merge gate) → THEN merge → post-merge watch of the job + cluster verification → conditional cleanup only if all clean (and on the safe path the coord moves its OWN dep card to **Finished** as an owner-directed exception to the boards Finished-is-human-owned law, scoped strictly to the dep-lane coord's own card); not clean → stop and report, no cleanup.

## Out of scope

- No new permission rows: every duty must be expressible under existing allow rows (curl forge row, `opencode api patch /api/session/*`, `opencode_worktree_remove`, `git *` with main-only denies). If a duty turns out to need a new row, that is a finding, not a silent grant.
- No `renovate.json` changes (no new automerge/shortlist rules), no scheduler/loop-file changes, no boards-skill changes.
- No remote-branch or PR deletion anywhere: cleanup removes LOCAL surfaces only; the PR and the remote branch are never closed or deleted (the dep-mgr Q5 ruling stands for everything except the approve+merge duty).
- No approve/merge authority for `agent-deploy` — its post-merge duty is watch/verify/fix-on-red, never approve or merge.
- No changes to the board/variant coords' Q4 posture ("step 10 moves nothing") beyond naming the dep-coord cleanup as the VESTIGIAL-narrowing follow-up.
- Q1 and Q2 are RULED (owner, batched plan round 2026-12-20 — see Open questions): Q1 = narrow dated amendment; Q2 = merge gated on a green CI read BEFORE merging. No open inputs remain.

## Commands

- test: `bash tests/agent-perms/ad-379-dep-coord.sh && bash tests/agent-perms/surface.sh && bash tests/ad-352-dep-update-note/surface.sh && bash tests/ad-309/surface.sh && bash tests/ad-298/surface.sh && bash tests/ad-306/surface.sh && bash tests/ad-416/*.sh` (the ad-416 arms are new — see the chunk Tests lists; `PATH=$HOME/.local/bin:$PATH` first if any helm-guarded step appears)
- lint: `bash -n scripts/kickoff-mint-branch.sh`
- typecheck: n/a (no TS surfaces)
- generate: `rulesync generate && rulesync generate && rulesync generate --check` (run twice — the second must be a no-op — then `--check` clean) plus `git status` showing only the implied generated files (twins under `.opencode/`, `AGENTS.md`)
- smoke: `aislop ci --changes` clean on the diff before hand-back (AGENTS.md quality rule)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Kickoff checks out the PR's branch (tweak 1) | M | 1 | [] | none — independent surface (mint script + kickoff skill) |
| C02 | Dep-lane merge/verify/cleanup chain (tweaks 2+3+4 + owner direction) | L | 2 | [C01] | both chunks edit `.rulesync/subagents/agent-dep-coord.md` (C01 the grant-containment comment, C02 the cleanup section + roster bullet) — the sole-writer law forbids two writers of one file in one run; C02's cleanup gate also cites the merge duty C01's chunk order precedes |
| C03 | Dep-lane extension — merge authority to dep-coord, dep-mgr WIP/changelog duties, dep-coord routing loop (owner 2026-12-21) | L | 3 | [C02] | amends the LANDED C02 wording preserve-and-append (same file set + `agent-dep-coord.md` sole-writer); the merge-clause move amends the duty C02 authored |

## Wave order

1. C01
2. C02
3. C03 (extension round 2026-12-21; C01/C02 done and deployed — C03 amends their landed wording, never re-opens them)

## Risks / assumptions

- ~~Q1 risk (C12 override recording)~~ — RESOLVED (owner, batched round 2026-12-20): (a) narrow dated amendment, exactly as planned.
- ~~Q2 risk (post-merge red shape)~~ — RESOLVED with an owner REDIRECT (2026-12-20): the merge is gated on a GREEN CI read BEFORE merging, so the "red post-merge with no PR to fix on" shape the plan deferred is designed out — the leanest expressible gate is dep-mgr's OWN existing PR-CI verification duty (`pipeline-role-dependency`'s three-read shape over `readonly-forgejo`, already granted, zero new rows, zero new launches) read as the merge precondition; the post-merge watch/cluster-check remains the cleanup gate.
- **AD-352 no-commit interaction.** A merge produces no commit, so the merge duty is compatible with the no-commit law; the amendment wording states the interaction rather than leaving it to inference (planning note from the scout).
- **Shared-coord-prose fork risk.** The VESTIGIAL sentence in `pipeline-role-coord` is shared by board/variant coords; the narrowing is scoped to dep-coord so the Q4 posture of the other two is untouched (DECISIONS D4).
- **branch==basename invariant.** Scoped to MINTED branches only; the checkout arm attaches an existing `renovate/…` branch whose name contains a slash and cannot equal the slug basename (DECISIONS D3).
- **Regeneration blast radius.** Edits to `rules/overview.md` regenerate `AGENTS.md`; six tests pin text on the touched sources — every chunk ends by re-grading them, never by editing pins to fit.

## Open questions

One line per entry: every question planning raised and continued past rather than parked on, with the guess the plan was built on. The plan-approval round presents this list whole, in one batch; the answers come back the same way. `None` when the plan carries no open input.

Both entries are RESOLVED (owner, batched plan round 2026-12-20) — recorded here with the owner's wording so the round's outcome travels with the plan of record. Three further live owner directives (2026-12-20, folded as refinements within the approved shape, not a replan): the FINISHED-move exception (dep-coord moves its OWN card to Finished on the safe path, owner-directed exception to the boards Finished-is-human-owned law), verdict equivalence (LOW == SAFE for merge decisions), and the claim-time preload removal (dep-coord makes no `preload_board` call — it reads its own card and works from it; scoped carve-out in the boards consumer law per the D4 precedent) — all appended to DECISIONS.md and reflected in C02.

- **Q1 (card's own deferral) — RESOLVED, option (a).** How the AD-296 C12 "never merges, closes or rebases" posture is overridden for the dep-mgr approve+merge duty: **NARROW dated amendment on all three surfaces** (`agent-dep-mgr` frontmatter description, `pipeline-role-dependency` skill, `.rulesync/rules/**` behind `AGENTS.md`) plus the permissions-row prose — dep-mgr may approve+merge ONLY SAFE-verdict dep PRs under the AD-297 ready-flip precedent; close/rebase stay forbidden; zero new permission rows; mirrors the AD-347 amendment pattern.
- **Q2 (post-merge red CI) — RESOLVED, owner redirect.** "It should not be merged until ALL stages pass, thus no red possible." The merge is GATED ON GREEN *BEFORE* merging: the chain is dep-mgr SAFE verdict → CI/build+test read back GREEN (the deploy watcher's CI reads, pre-merge) → THEN merge → post-merge watch of the job + cluster verification (the owner's live direction already recorded on the card) → conditional cleanup (archive session, remove worktree, delete local branch) only if all clean; not clean → stop and report, no cleanup. The pre-merge green gate is the dep-mgr's merge precondition — leanest shape under the zero-new-permission-rows constraint and the surfaces' existing grants is dep-mgr's OWN existing PR-CI verification duty (its three-read shape over `readonly-forgejo`, already granted) read as the gate.
- **Q3 (extension round 2026-12-21 — the zero-new-rows finding).** Owner directive 2 ("agent-dep-coord needs to call plan, dev, and review agents") requires subagent rows dep-coord does not carry (AD-379 shipped it with `agent-dep-mgr` + `agent-deploy` ONLY) — a permission-block change the card's zero-new-rows constraint does not cover. Options: (a) add `agent-plan`/`agent-dev`/`agent-review` subagent allow rows + roster bullets, amending the "Two rows, nothing else" sentence with the owner-directive cite, and update the `ad-379-dep-coord.sh` P2 expectation in the same commit — RECOMMENDED, the owner's literal ask, dep-lane-scoped; (b) route change-work through dep-mgr (zero new rows) — contradicts the directive's wording. — recommended/best-guess taken: (a) — impact: the only permission-block change in the card; one test expectation updated; if the batched round rules (b), C03's routing-loop task is dropped and the rest stands.

## Planning notes (carried, not asked — scout caveats, resolved as DECISIONS entries)

- dep-coord-only cleanup semantics vs shared `pipeline-role-coord` prose → D4 (scope the narrowing to dep-coord).
- branch==basename invariant vs `renovate/…` checkout → D3 (scope the invariant to minted branches).
- AD-352 no-commit law vs merge duty → merge needs no commit; the amendment states the compatibility.
