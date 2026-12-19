# EXPLORE — AD-352 dep-update-note scout (single scout; one section)

Scout: `agent-explore`, launched 2026-12-18 by coord for card AD-352 (WeKan QRJmWcWoHS2H3WReQ).
Ask: ground the homes for a "non-functional dep update ⇒ no commit, findings-as-PR-comment" note.
All paths relative to repo root `/home/coder/SpencersLab/.agents/worktrees/ad-352-dep-update-note` (worktree, branch `ad-352-dep-update-note`). Read-only scouting; nothing edited except this file.

## 1. Skill inventory under `.rulesync/skills/` (confirmed names)

`pipeline-role-*` — exactly nine: `coord`, `deploy`, `dependency`, `dev`, `fuser`, `plan`, `research`, `review`, `test` (each a single `SKILL.md`).
Other `pipeline-*`: `pipeline-conventions`, `pipeline-gates`, `pipeline-kickoff`, `pipeline-models`, `pipeline-push-pr`.
**`.rulesync/skills/pipeline-role-dependency/` EXISTS** (the card's ask-1 guess is right; no alternate name). Note `.rulesync/skills/role-planner/` also exists (non-pipeline, unrelated).

## 2. `pipeline-role-coord` — where a no-commit note fits

File: `.rulesync/skills/pipeline-role-coord/SKILL.md` (114 lines). Relevant sections:

- **`## Git` (line 71–77)** — the committers-laws home. Current wording:
  - "You remain the pipeline's sole committer on the `-local` lane…";
  - the `-pr` roster of FOUR (line 73): "the committers there are FOUR — you (the ticket bookkeeping after each review plus anything you stage for a post-review fix), `agent-dev` (its own chunk commits…), `agent-test` (its own test commits and the run's FIRST PR…) and `agent-deploy` (its own fix commits, and the agent that pushes a sibling branch…)";
  - the zero-commit board shape already exists here (same section): "On a board run whose checked set left `Kickoff (rename + worktree)` unchecked… the sole-committer rule takes its zero form: the coordinator commits NOTHING". A "non-functional dep update ⇒ no commit" note is a sibling of this zero-commit rule — the Git section is its natural home (plus `pipeline-conventions`' Committers' laws section as the single-authority source it would cite).
- **Twin convention (line 77)**: "The dev/deploy family has NO twin pair since AD-296 C03: `agent-dev` and `agent-deploy` ship once each and serve every coord variant — there is nothing to twin them across." Only the coord family (`-local`↔`-pr`) carries pair laws: "Any change to a shared row must land on both halves of the pair in the same commit."
- **Hard rules (line 108)**: coord never loads another role's contract skill — so coord-side wording can only CITE `pipeline-role-dependency`/`pipeline-role-deploy`, never restate their contracts.
- Coord's step-3 already carries the dep-mgr lane exception: "the dep-mgr-lane exception: when the run's lane is dep-mgr the launch text NAMES THE LANE and the session writes no tests at all — the dep-mgr lane posture section in `pipeline-role-test` owns the behavior (cite, never restate)" (line 19). A no-commit note follows the same cite-don't-restate pattern.

**"Coord bookkeeping commits" concretely** (Git section, line 73): the coord's `-pr` roster slot is "the ticket bookkeeping after each review plus anything you stage for a post-review fix" — i.e. after each APPROVED chunk review the coord "stage[s] ALL of the chunk's files — implementation, tests, and the tracking files — and commit[s] them in ONE commit on the ticket branch". **`agent-deploy` pushing the ticket branch concretely**: "No `agent-dev` push: the ticket branch's push rides the deploy carrier (force form included — `agent-deploy`'s alone, under that contract…)" — see §3.

## 3. `pipeline-role-deploy` — deploy watcher's commit duty

File: `.rulesync/skills/pipeline-role-deploy/SKILL.md` (55 lines). Note-fit locations:

- **`## One agent, three duties` (line 36–38)**: "It commits its own fix work on the ticket branch and reports each commit hash in its RESULT… and pushes — force-push included — its OWN ticket branch only, under the `pipeline-push-pr` contract". A no-commit-for-non-functional-dep-updates note belongs beside this commit/push duty sentence.
- **Hard rules (line 51)**: "You commit each fix on the ticket branch and report its hash (you are the ticket's second committer…), so the reviewer reads your work off the branch. Never push any branch but the run's own ticket branch…" — the second place the commit duty is stated.
- **`## Catch-up duty` (line 44–46)**: pushes the caught-up branch before hand-back — another push surface a dep-update note may need to qualify (catch-up pushes exist only when there ARE commits).
- Frontmatter `description` (line 3) enumerates the duties; the watch-and-report duty (§ line 16–18) is read-mostly (`readonly-forgejo` reads) — a no-commit posture fits the watcher shape naturally.

## 4. `pipeline-role-dependency` — changelog ladder + POST-findings posture

File: `.rulesync/skills/pipeline-role-dependency/SKILL.md` (88 lines). Sections:

- **`## The comment duty` (line 23–25)** — the existing no-commit-adjacent posture: "Every finding is POSTED on the PR as a comment — the comment is the deliverable, the merge decision stays human-owned… You never merge, close or rebase a renovate PR — 'assess deployment risk' is one word away from 'then fix it', and the fix is never yours on this lane." A no-commit note for non-functional dep updates extends this: the lane already treats the PR comment as the end of reach; it just lacks an explicit "no commit" law.
- **`## The changelog ladder` (line 41–51)** — five rungs (verify present changelog → follow machine-readable link → POST changelog → own research → two-round exit). The note's landing spot if it touches what the ladder posts.
- **`## Branch discipline` (line 57–59)**: "All work happens on the branch the run assigns you… The one exception is RULED (owner ruling Q6, AD-309): config edits to `renovate.json` ARE allowed on the renovate branch WHEN ASKED" — the only git-write the lane does today, and only on a human ask.
- **`## Worktree context` (line 61–65)**: scheduled path = loop checkout is the main checkout, "Never git-write from the main checkout; self-mint would need a permission row the owner owns".
- **Hard rules (line 81–88)**: "Your commits (when you make any) obey the committers' laws — … and push only the run's own ticket branch, never main, never dev." The "(when you make any)" parenthetical is the existing hedge a no-commit note would sharpen.
- Sibling contract for the coord-launch shape: `.rulesync/skills/pipeline-role-test/SKILL.md` line 30 — dep-mgr lane writes no tests (host-enforced by the source's test-path deny rows); cites `pipeline-role-dependency`'s PR-CI verification duty.

**Does agent-dep-mgr ever commit today?** Yes — its permission block allows `git add *`/`git commit *`/`git push*` (`agent-dep-mgr.md` lines 187–195, comment: "this agent is the ticket's second committer… AD-296 C03"), and `pipeline-role-dependency` Hard rule 87 says "Your commits (when you make any)…" — but the walk itself is read-mostly: writes are PR comments, the one `WIP: `-strip PATCH, and (when asked) `renovate.json` edits. So the capability exists; the no-commit note would be a behavior law, not a permission change (permission rows stay as-is; only prose changes).

## 5. `agent-dep-mgr.md` and `agent-deploy.md` current commit/push wording

- `.rulesync/subagents/agent-dep-mgr.md` (485 lines): description line 5 — "commits its own work and pushes its OWN ticket branch (never main, never dev) under pipeline-push-pr". Body line 470: "Commits on this run's surfaces obey the committers' laws…"; line 468: "The walk is read-mostly: your writes are PR comments, the occasional changelog comment, and — only on the ready-flip duty's narrow scope — the one `WIP: ` title strip". Git-write rows at lines 178–208 (add/commit/push allow; force plain forms deny; `--force-with-lease` allow at line 398; main/dev denies last).
- `.rulesync/subagents/agent-deploy.md` (516 lines): description line 5 — "commits its own fix work and pushes/force-pushes its OWN ticket branch (never main, never dev…) under pipeline-push-pr"; body line 503: committers'-laws cite. Same git-write row shape (lines 181–198) plus the catch-up merge allow rows (lines 400–421).
- Both descriptions are the frontmatter `description:` field — a no-commit clause would ride there and/or in the body prose; description text is regenerated into `.opencode/agents/`.

## 6. `.rulesync/rules/` — AGENTS.md doctrine placement

Two files: `00-comments-and-slop.md`, `overview.md` (the AGENTS.md source). A doctrine line fits **`.rulesync/rules/overview.md` → `### Pipeline specifics in this repo`** (line 260), which already carries the committers-law summary: "on a `-pr` run … its committers are coord (bookkeeping), `agent-dev`, `agent-test` and `agent-deploy` (named once in `pipeline-role-coord`'s Git section); `-local` keeps its sole-committer law unchanged" (lines 268–276). The same file's `## Agents` bullet for `agent-dep-mgr` (line 174: "`agent-dep-mgr` is the renovate follow-up worker (AD-296 C12) — it walks the new and updated renovate PRs… POSTS its findings on each PR (never merges, closes or rebases one)") is the second candidate spot. AGENTS.md is GENERATED — edit `.rulesync/rules/overview.md`, then `rulesync generate` (hard rule: never hand-edit AGENTS.md).

## 7. rulesync generate flow / validation

- `rulesync.jsonc` (repo root): `targets: ["opencode"]`, `features: ["rules","subagents","commands","skills"]`, `outputRoots: ["."]`, `delete: true`; MCP/permissions/hooks deliberately OFF (comment lines 9–17).
- Flow per `.rulesync/skills/agents-sync/SKILL.md` line 55: edit sources under `.rulesync/` → run `rulesync generate` → commit generated surfaces (`.opencode/agents/`, `.opencode/commands/`, `.opencode/skills/`, `AGENTS.md`) alongside sources.
- Validation command: **`rulesync generate --check`** (AGENTS.md hard rules: "verifies the committed output is current"; also cited in `role-planner` SKILL.md line 107). Never run `rulesync gitignore` (rulesync.jsonc lines 41–43).
- Surface test suites pin permission/twin facts (e.g. `tests/agent-perms` — A24 grades dep-mgr's subagents-source DENY verdict; A25 pins the canonical never-advance-main floor) — a prose-only change to `.rulesync/skills/**` and `description:` fields does not touch permission rows, but the plan should re-run `tests/agent-perms` if any row order shifts.

## 8. Twin-law / paired sources — current reality (AD-296 collapse confirmed)

- `.rulesync/subagents/` contains 19 files; the dev/deploy family ships **once each**: `agent-dev.md`, `agent-deploy.md` exist; **`agent-dev-pr.md`, `agent-deploy-pr.md`, `agent-dev-local.md`, `agent-deploy-local.md` do NOT exist** (checked by directory listing). Twin law therefore applies only to the coord family (`agent-coord-local`/`agent-coord-pr`, `agent-board-coord-local`/`agent-board-coord-pr` — the four exist).
- Twin-convention prose homes: `pipeline-role-coord` SKILL.md line 77 ("Twin convention" paragraph) and `.rulesync/skills/agents-sync/references/permissions.md` (the role × permission matrix, twin-law comments per row). A note landing identically in paired sources would target the coord pairs; for agent-dev/agent-deploy/agent-dep-mgr there is nothing to twin — one edit each.
- `agent-dep-mgr.md` deliberately has `.rulesync/subagents/**: deny` (its own source is closed to it — comment at lines 56–64); the plan's edits to that file are dev-lane work, not dep-mgr work.

## Gotchas for the plan

- Three prose homes must agree without restating: the single-authority pattern is "named once in `pipeline-role-coord`'s Git section" (coord roster) + `pipeline-conventions` Committers' laws (the laws themselves) — a new note should pick ONE home and cite from the others, per the repo's cite-never-restate convention (visible in every skill read here).
- `pipeline-conventions`' Committers' laws section says the roster is "named once in `pipeline-role-coord`'s Git section … and cited everywhere else, never restated" — if the note changes WHO commits when (dep updates), that sentence is the anchor.
- Generated mirrors (`.opencode/skills/pipeline-role-*/`, `.opencode/agents/agent-*.md`, `AGENTS.md`) must NOT be hand-edited; `rulesync generate` regenerates them.
- The ticket folder `.agents/plans/2026/2026-12-chore-ad-352-dep-update-note/` did not exist before this write; no other scout section, STATE.json or plan file was present at scout time.

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-chore-ad-352-dep-update-note/EXPLORE.md]
commands_run: [ls .agents/plans/2026/2026-12-chore-ad-352-dep-update-note + ls .rulesync/subagents grep dev|deploy => pass]
deviations: none
friction: none
open_questions: none — grounding covered all six asks; pipeline-role-dependency confirmed to exist under that exact name; no agent-dev-pr/agent-deploy-pr sources exist (collapse confirmed). Needs research: no.
next_suggested: coord proceeds to agent-plan with EXPLORE.md as the grounding; note homes = pipeline-role-coord Git section (roster anchor), pipeline-role-deploy "One agent, three duties" + Hard rules, pipeline-role-dependency comment duty/Hard rules, agent-dep-mgr.md + agent-deploy.md descriptions/prose, overview.md Pipeline specifics — one home authored, others cite; validate with rulesync generate --check.