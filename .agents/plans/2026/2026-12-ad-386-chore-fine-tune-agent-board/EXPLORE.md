# EXPLORE.md — AD-386 (ad-386-chore-fine-tune-agent-board)

## Scout: contract-surface grounding for the three ticket topics (explore/research write access, one-coord-per-session ceiling, repo facts)

Date: 2026-12-19. Scout ran read-only in worktree `.agents/worktrees/ad-386-chore-fine-tune-agent-board` (branch `ad-386-chore-fine-tune-agent-board`). All paths below are repo-relative to that worktree root. No file was edited except this one.

---

### Topic 1 — Where the write capability of `agent-explore` / `agent-research` lives today

**The grant is a permission-block row, NOT a named EXPLORE.md/RESEARCH.md row.** Both sources carry, in the `opencode.permissions` array (last-match-wins):

- `.rulesync/subagents/agent-explore.md:72-77`:
  ```yaml
  - action: edit
    resource: '*'
    effect: deny
  - action: edit
    resource: .agents/plans/**
    effect: allow
  ```
- `.rulesync/subagents/agent-research.md:70-75` — byte-identical two-row shape.

Neither source names `EXPLORE.md` or `RESEARCH.md` in a permission row; the whole-plan-folder glob `.agents/plans/**` is the write capability. The contract prose (below) is where the artifact naming lives.

**Generated twins** (regenerate after any source edit; never hand-edit):
- `.opencode/agents/agent-explore.md:72-73` — same deny/allow pair (allow at line 73).
- `.opencode/agents/agent-research.md:69-70` — same pair (allow at line 70).

**Contract prose carrying the artifact law:**
- `.rulesync/skills/pipeline-conventions/SKILL.md:20` — RESEARCH.md bullet: "`RESEARCH.md` — optional: the deep-research summary `agent-research` writes on demand, next to the plan file …"
- `.rulesync/skills/pipeline-conventions/SKILL.md:21` — EXPLORE.md bullet, the multi-scout shape's single home: "`EXPLORE.md` — optional: the exploration summary `agent-explore` writes next to the plan file … Multi-scout shape, stated once HERE: when the coord commissions several scouts, they all write the ONE file — one section per scout …"
- `.rulesync/skills/pipeline-conventions/SKILL.md:39-40` — read-order entries 6 (`RESEARCH.md`) and 7 (`EXPLORE.md`).
- `.rulesync/subagents/agent-explore.md:311` — body deliverable law: "`EXPLORE.md`, written by YOU next to the plan file at the exact feature-folder path in your launch message (the same posture as `agent-research`'s `RESEARCH.md`) … per the multi-scout shape in `pipeline-conventions`' EXPLORE.md contract (cite it, never restate the shape)".
- `.rulesync/skills/pipeline-role-research/SKILL.md:12,14,18,21,31` — research write law; key sentences: line 12 "write the result to `RESEARCH.md` in the feature folder, next to the plan file — and nowhere else"; line 18 "If the launch message does not name the feature folder, return `NEEDS_INFO` … never write `RESEARCH.md` anywhere on the strength of a guess"; line 31 "The summary goes ONLY to the exact feature folder path from the launch message … never to the repo root, never to the `.agents/plans/` root, never anywhere else."
- There is **no `pipeline-role-explore` skill** (`.rulesync/skills/` listing: role skills are dependency/test/coord/review/research/push-pr/models/plan/kickoff/fuser/gates/dev/conventions/deploy only). `agent-explore`'s contract is inline in its body; `agent-explore.md` denies `pipeline-role-research` (lines 51-53) among the role firewall, and `permissions.md:42` names it as one of the three "contract-less agents … deny all nine".
- Permission matrix home: `.rulesync/skills/agents-sync/references/permissions.md` — line 89 ("No-git-write roster: … `agent-plan`/`agent-research`/`agent-explore`/`agent-review` carry no [git write]"), line 42 (role-skill firewall; MCP posture: `readonly*`/`global*`/`dev*` allowed, `admin*` denied for explore/research).

**Launch-brief language handing the feature-folder path:**
- `.rulesync/skills/pipeline-role-coord/SKILL.md:65` (Research section): "each launch carries that ask's own scope and questions plus **the absolute path of the feature folder**, and every session writes into the SAME `RESEARCH.md` next to the plan file and nowhere else".
- `.rulesync/skills/pipeline-role-coord/SKILL.md:47` (stage gate): "`agent-explore` is NOT board-stage-only … you may commission several scouts at once, each its own launch carrying ONE ask, their findings landing as one named section each in the ONE `EXPLORE.md`".
- `.rulesync/skills/pipeline-role-coord/SKILL.md:92,107` — roster rows naming both agents.
- `.rulesync/subagents/agent-coord-local.md:534` / `agent-coord-pr.md:563` / `agent-board-coord-local.md:568` / `agent-board-coord-pr.md:597` — `## Callable subagents` rows: "`agent-explore` — the read-only scout of the `Exploration` stage; writes `EXPLORE.md` next to the plan file." (subagent allow rows at local:461 / pr:487 in each coord source; twin pairs must move together.)
- `.rulesync/skills/boards/SKILL.md:37` (Stage map `Exploration` row) and `:211` (roster row).
- `.rulesync/subagents/agent-board.md:117-124` — the two sanctioned delegation allow rows (`subagent agent-explore` / `subagent agent-research`, AD-296 C11, after the `subagent *` deny) and `:159` Delegation law; twin law at `boards/SKILL.md:761`.
- `.rulesync/skills/pipeline-role-plan/SKILL.md:58,88` — plan-side NEEDS_INFO routing through coord.
- `.rulesync/skills/agents-sync/references/plan-and-result.md:79` — "coord launches `agent-research` (storm + `global-searxng`) with the scope, the questions AND the absolute feature-folder path".

**Where a main-branch/main-worktree condition could be detected at launch time** (grounded facts, no existing script does this detection today):
- Session `location.directory`: the card-runner plugin reads `ctx.location.directory` (`.opencode/plugin/card-runner/index.ts:250-251`); aislop-gate too (`.opencode/plugin/aislop-gate/index.ts:45`); the boards skill resolves a run's folder "through the run's session `location.directory` + the slug convention" (`boards/SKILL.md:617`); the fuser verifies a base session by "title and `location.directory` match the base worktree" (`pipeline-role-fuser/SKILL.md:38`). `POST /api/session` honors `location: {"directory": <absolute path>}` and nothing else (`boards/SKILL.md:250` spawn contract) — so a spawned session's placement is knowable from its session record.
- `git branch --show-current`: appears ONLY in `tests/kickoff-branch/script.sh` (lines 123,151,178,198,306); no `.rulesync/` prose or `scripts/` helper uses it.
- Branch == worktree basename is the existing naming invariant: `scripts/kickoff-mint-branch.sh:11,76` ("branch must equal the worktree basename"), echoed in `pipeline-conventions/SKILL.md:66` and `pipeline-kickoff/SKILL.md:33`.
- Observed landing branch is already recorded as a fact by kickoff: `kickoff.branch` + `kickoff.branch_source: "launch-checkout (kickoff stage unchecked)"` on the Kickoff-stage-unchecked path (`pipeline-kickoff/SKILL.md:33,44`).
- `scripts/kickoff-warm-location.sh` resolves a directory's location via `GET /api/location?location[directory]=…` (line 75) — the existing location-API probe pattern a launch-time check would ride.
- No script or contract surface today detects "launched on main" — that detection is net-new; the three candidate signals above are the grounded options.

---

### Topic 2 — Every spawn-ceiling / card-registration sentence (both classes, no strike decision made)

**CLASS A — AGENT SPAWN ceiling ("one coord per session"; AD-351 C03). This is the class the owner removed:**

1. `.rulesync/subagents/agent-board.md:142` — verbatim: "At most ONE spawned coord per agent-board session: you handle one card request, you never walk the board and never burst spawns."
2. `.rulesync/subagents/agent-board.md:5` (frontmatter description) — verbatim fragment: "on user direction it may spawn ONE top-level coord session per request under the AD-351 C03 direct-spawn contract".
3. `.rulesync/skills/boards/SKILL.md:757` (AD-351 C03 section) — verbatim fragment: "the direct-spawn shape, at most one spawned coord per session, running the Reconcile section's spawn contract (cited, never restated here)".
4. `.rulesync/rules/overview.md:228-229` (AGENTS.md source) — verbatim: "user direction it may kick off a card by spawning ONE top-level `agent-board-coord-pr` session under the boards skill's Reconcile spawn contract" — note this says "spawning ONE top-level … session" without the per-session qualifier; a reader must judge whether it reads as the ceiling or just the spawn shape.
5. Generated twin of 1: `.opencode/agents/agent-board.md:124` (carries the same "At most ONE spawned coord per agent-board session" sentence — regenerate, don't hand-edit).
6. **Test pin on class A:** `tests/agent-board/surface.sh:310-333` — B9 (AD-351 C03 AC1/Q4/Q6) fails unless the agent source matches `re.search(r"(?i)(at most )?one spawned coord|one spawn per|a single spawn|ONE coord session", text)` (line 327); the fail message at line 317 names "the one-spawn ceiling". Striking the sentence without touching this test turns B9 red.

**CLASS A-adjacent — per-TICK spawn budget (different axis; report, do not assume in scope):**

7. `.rulesync/skills/boards/SKILL.md:248` — "Spawn ceiling (S6): ONE new coordinator session per tick or wake — one spawn, never a burst over the walk's find." This is the reconciler walk's per-tick budget, not a per-session cap; S6 is cited elsewhere (e.g. `boards/SKILL.md:238` "per the spawn ceiling (S6)").

**CLASS C — CARD registration rule ("one card per session"; must survive):**

8. `.rulesync/rules/overview.md:554-555` — "One card per session; never pick or restart a card already in **Executing** — pickup walks `Rework → Not Started → Low Priority`."
9. `.rulesync/rules/overview.md:556-561` — "`pipeline_claim` BEFORE any board move or code edit (the card is the registration — `already_held` refuses a second card for one session, and a card whose row names another LIVE run answers `already_registered` naming the holder …). A run never claims over a card the walk found owned, and one session never holds two cards."
10. `.rulesync/skills/boards/SKILL.md:326` — "One card per session: a second registration answers `already_held` and is refused until this session retires the first."
11. `.rulesync/subagents/agent-board-coord-local.md:584` and `agent-board-coord-pr.md:613` (twin pair, identical text) — "one session holds one card, so a second registration answers `already_held`, and a card whose row names another LIVE run answers `already_registered` naming the holder — informative, never forced, never routed around."
12. Engine implementation of the same law: `.opencode/plugin/card-runner/registry.ts:130` — `return { ok: false, reason: "already_held", cardId: held, error: "one card per session — release it first" };` (comment at :171 "one-card-per-session is the posture"; tool description at :404). Hand-managed plugin, not rulesync-generated.
13. Test pin on class C: `tests/opencode/card-runner-registry.test.ts:555` — "a re-claim of the SAME card by the same session refreshes (the already_held posture kept); a DIFFERENT card is refused (one card per session)" (suite g4, lines 554-641).

Nothing in `.rulesync/commands/` and nothing in `.agents/loops/` carries a per-session coord-spawn ceiling (the loops' only spawn-adjacent line is `renovate-followup.md:40` "research/exploration asks ride the RESULT and the card comment, never a spawn" — a no-spawn duty for dep-mgr, unrelated to the ceiling).

---

### Topic 3 — Repo facts the plan needs

- **Generated-surface law:** sources in `.rulesync/` (`subagents/`, `commands/`, `rules/`, `skills/`) → `rulesync generate` → tracked twins under `.opencode/agents/`, `.opencode/commands/`, `.opencode/skills/`, `AGENTS.md`; never hand-edit twins; `rulesync generate --check` verifies currency; second generate run must be a no-op (`agents-sync/SKILL.md` "Editing the pipeline"). The `-local`↔`-pr` twin pairs move shared rows in ONE commit (Twin-law comments in source; AGENTS.md Hard rules context).
- **`agent-board.md` surfaces:** subagent rows at `.rulesync/subagents/agent-board.md:110-124` (`subagent *` deny + the two AD-296 C11 allows after it); delegation law at `:157-159` ("## Delegation law" section) with its boards-skill twin at `boards/SKILL.md:761`; matrix home row at `agents-sync/references/permissions.md:29`.
- **Test suites pinning these surfaces:**
  - `tests/agent-explore/surface.sh` — t1 (lines 97-121): asserts `edit` is "`*` deny followed by `.agents/plans/**` allow — the EXPLORE.md grant, same posture as research's RESEARCH.md"; t2 (lines 185-187): twin must exist in the same commit; t4 (lines 228-231): the permissions.md matrix's explore row must name the EXPLORE.md artifact. Any permission-row change here must keep or update these pins.
  - `tests/agent-board/surface.sh` — B9 (lines 310-333) pins the class-A spawn sentence (see above); B10 pins the "Board Agent" title law.
  - `tests/agent-perms/surface.sh` — the permission matrix suite (A-series; e.g. A15 at :2260 for the reconciler's pipeline_* rows, A23 at :2478-2499 for the coord boards-citation quirk); grep found no explore/research edit-row pin beyond `tests/agent-explore`.
  - `tests/opencode/card-runner-registry.test.ts` — g4 (lines 554-641) pins the class-C already_held engine behavior.
- **`pipeline-conventions` is single-authored** for the EXPLORE.md/RESEARCH.md bullets (lines 20-21) and the read order (39-40); every other surface cites by name.
- **Rules → AGENTS.md:** the AGENTS.md text about agent-board's spawn authority is generated from `.rulesync/rules/overview.md` (lines 218-232 block); the card-registration bullets from lines 554-561. Edit the source, regenerate.

---

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-ad-386-chore-fine-tune-agent-board/EXPLORE.md]
commands_run: [grep/read probes over .rulesync/, .opencode/agents/, tests/, scripts/, .agents/loops/ => pass]
deviations: none
friction: none
open_questions: (1) Does the owner's ceiling removal also retire the S6 per-TICK spawn budget (boards/SKILL.md:248), or only the per-session agent-board ceiling (class A)? The two are distinct axes; the brief named the per-session one. (2) overview.md:228's "spawning ONE top-level … session" phrasing — strike the count word only, or the whole sentence? (3) tests/agent-board B9's regex and tests/agent-explore t1/t4 pins must move with any sentence/row change — confirm test updates are in ticket scope (they are contract surfaces by pin). (4) No existing script detects "launched on main"; the detection mechanism is net-new — the plan must pick among session location.directory, branch==basename, and git branch --show-current of the launch dir (all three grounded in Topic 1).
next_suggested: plan the strikes from the class-A list (items 1-5) plus the test pins, and design the main-worktree detection on one of the three grounded signals.