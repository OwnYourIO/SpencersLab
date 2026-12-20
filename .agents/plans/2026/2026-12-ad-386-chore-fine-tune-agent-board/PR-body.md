AD-386 — Fine-tune the agent-board family contracts. Implementation COMPLETE, review-full APPROVED (base 1f6d397ef → HEAD, 101 files +2265/−2969).

## What shipped
- **C01** — explore/research scouts are RESTRICTED FROM WRITING on the main branch/main worktree (checkout-based: on main they write nothing even with a feature folder handed; detection `git branch --show-current` == main; the coord persists findings in-message). Law single-authored in `pipeline-conventions`, cited from `agent-explore`, `pipeline-role-research`, `pipeline-role-coord` and the coord Callable rows. Permission rows byte-unchanged.
- **C02** — CLASS A one-coord-per-session ceiling STRUCK (count words out of `agent-board.md`, boards SKILL, overview.md:228; the spawn-shape sentence survives). CLASS C (one card per session / already_held) + S6 (per-tick spawn budget) byte-untouched.
- **C03** — ask-on-unlabeled provider question REMOVED entirely: no `Provider:` label ⇒ assume `Local`, every entry; `Provider:` label + specific answers + `Difficulty: Large` overrides survive; the human-owned label law intact.
- **C04** — coord roster collapsed to TWO names: `agent-board-coord` (renamed `-pr`, today's duties) + `agent-variant-coord` (the merge; the plain family folds in); all four old sources retired (source + twins); commands operands, gate liveness set, card-runner rosters swept; twin-pair law replaced repo-wide by the single-source/generated-twin law; loop file untouched (no coord name in it — no fingerprint rotation).

## Validation
All plan Commands green except the recorded knowns: b11 (pre-existing AD-194, blame-proven identical at base), five junk-rooted scope-guard arms (workspace junk — green on clean checkouts), the deferred red-at-base stale-pin class (pre-existing). review-full APPROVED 2026-12-19 (ses_d6ec800cefferFM786zZIBFHmd).

## Open questions
- [x] Which coord names survive the rename? — why: the owner's answer was garbled; the roster decides every C04 surface
  - [ ] a single merged name
  - [x] `agent-board-coord` (renamed from `agent-board-coord-pr`, today's duties) + `agent-variant-coord` (the merge) — both survive, ALL FOUR coord sources retire
- [x] What happens to the plain family (`agent-coord-local`/`-pr`)? — why: the best-guess reading left it unresolved
  - [ ] untouched (deferred)
  - [x] folds into `agent-variant-coord` — the twin-pair law dies repo-wide
- [x] Who edits `.agents/loops/card-reconcile.md`'s agent-name rows? — why: loop files are normally byte-frozen
  - [ ] owner-only leg
  - [x] this run edits the name rows only — MOOT: the loop file carries NO coord name (VACUOUS finding), no fingerprint rotation owed
- [x] Provider ask on unlabeled cards? — why: the live owner instruction generalizes AD-308's reconciler-only assumption
  - [ ] keep a silent one-time ask
  - [x] ask REMOVED entirely — no `Provider:` label ⇒ assume `Local`, no question, every entry; label + specific answers still route
- [x] Is the scout write restriction checkout-based or folder-based? — why: cards run uncommitted-in-place, the checkout can be main
  - [ ] folder-based (a handed feature folder exempts)
  - [x] checkout-based — on main the scouts write NOTHING even with a feature folder handed; the coord persists the findings
- [x] Which signal detects "launched on main"? — why: no existing script detects it; three candidates were grounded
  - [ ] session `location.directory`
  - [ ] branch == worktree basename
  - [x] `git branch --show-current` in the scout's own working directory == `main` (one signal covers both readings)
- [x] Does the ceiling removal also retire S6's per-tick spawn budget (boards/SKILL.md:248)? — why: two distinct axes
  - [ ] strike S6 too
  - [x] keep S6 — the struck law is the per-session agent-board ceiling (class A)
- [x] overview.md:228 "spawning ONE top-level … session" — count word or whole sentence? — why: the sentence is the AGENTS.md spawn-authority description
  - [ ] strike the count word
  - [x] remove the ceiling reading, keep the spawn-shape description
- [x] Are the test pins (B9, explore t1/t4, card-runner g4) in ticket scope? — why: a pin that reddens on the struck sentence is part of the change
  - [ ] out of scope
  - [x] in scope — class-C pins (already_held / g4) stay byte-untouched
- [x] What is the card's type (Type checklist unchecked)? — why: the slug needs it
  - [ ] docs / refactor / feat
  - [x] chore — contract-surface fine-tune, no feature surface
- [ ] Deferred stale-pin class (ad308 t3, cf197 t5, coord-inwork i4 + siblings — pin retired names/pre-C04 shapes, red at BOTH base and HEAD) — why: pre-existing, out of this ticket's scope
  - [ ] follow-up card
  - [ ] dated history
- [ ] Untracked workspace junk (.agents/skills/storm/storm-runs/, containers/warpgate-ssh-mcp/, seatvals.yaml — none from this ticket) reddens five scope-guard arms in the live workspace — why: not this run's to delete or admit
  - [ ] clean up
  - [ ] admit into guards
  - [ ] leave as known-baseline (the run's choice)
- [ ] b11 (card-runner board-context pin, pre-existing AD-194) — why: predates this run
  - [ ] follow-up card
  - [ ] dated history
- [ ] C01 nits not folded by C04 (research step 4 / Hard-rules bullet 1 unconditional wording; agent-research.md frontmatter description) — why: minor, recorded in chunks/C01.md
  - [ ] follow-up card
  - [ ] leave minor
- [ ] pipeline-worker.md:38 stale ask cite (retired loop file, owner-frozen) — why: cites the law C03 retired
  - [ ] follow-up card
  - [ ] dated history

## Friction
- [x] 2026-12-19 · plan(plan) · QUESTIONS.md lacked a trailing newline so the first append glued two lines together — resolution used: fixed with a follow-up edit
- [x] 2026-12-19 · coord(kickoff) · compound shell command (set -e + worktree add + mint script in one call) denied by the scoped shell grants — resolution used: split into single commands
- [x] 2026-12-19 · coord(kickoff) · kickoff-warm-location.sh REJECTED the relative worktree path — resolution used: re-ran with the absolute path → WARMED
- [x] 2026-12-19 · dev(C02) · rulesync-surface.sh refuses to run with CHUNK_BASE unset — resolution used: ran with CHUNK_BASE=$(git merge-base main HEAD)
- [x] 2026-12-19 · dev(C04) · git floor denied the commit message containing the token 'merge' — resolution used: reworded via a -F message file
- [x] 2026-12-19 · dev(C04) · stash round-trip tangled with a foreign ad-252 stash — resolution used: recovered cleanly, tree integrity re-proven
- [x] 2026-12-19 · review(C04) · sweep lists derived from 'what reddened in my run' are incomplete for roster-collision chunks — resolution used: base-vs-HEAD suite comparison on clean worktrees is the complete detector (recorded for future roster-collision chunks)

wekan-card: AD-386 · ad-386-chore-fine-tune-agent-board · card=5MtkREA97vnwYf6TX · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/5MtkREA97vnwYf6TX

Lineage: card [AD-386 · Fine Tune agent-board](https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/5MtkREA97vnwYf6TX) · coord session [ses_d6f64e175ffeHZWbn4Sx23fVwh](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d6f64e175ffeHZWbn4Sx23fVwh)