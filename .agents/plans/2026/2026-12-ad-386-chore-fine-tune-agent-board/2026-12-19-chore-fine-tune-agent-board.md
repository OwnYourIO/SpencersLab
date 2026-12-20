# 2026-12-19-chore-fine-tune-agent-board — Fine-tune the agent-board family contracts

Ticket: AD-386 (card `5MtkREA97vnwYf6TX`). Folder: `.agents/plans/2026/2026-12-ad-386-chore-fine-tune-agent-board/`.
Grounding: `EXPLORE.md` (read first — every surface below is cited there), `QUESTIONS.md` (question ledger). The batched round answered 2026-12-19 (owner); all ten answers are folded — resolutions recorded in `DECISIONS.md`, ledger re-statused by coord.

## Goal (two sentences)

Close the four agent-family fine-tunes the owner asked for on 2026-12-19: (1) an explore/research scout that runs on the main branch/main worktree may not write files — it hands findings back in-message to the launching coord; (2) strike the one-coord-per-agent-board-session spawn ceiling (CLASS A only); (3) default the provider to `Local` on unlabeled cards instead of asking; (4) collapse the four coord sources into the confirmed two-name roster — `agent-board-coord` (renamed from `-pr`, today's duties) and `agent-variant-coord` (the merge/flexible one absorbing the `-local` variants AND the plain family).

## Out of scope

- CLASS C laws (one card per session / `already_held` — overview.md:554-561, boards/SKILL.md:326, card-runner `registry.ts:130`, g4 test) — a different law, MUST survive untouched (g4 test byte-unchanged).
- S6 per-tick spawn budget (boards/SKILL.md:248) — KEPT per owner answer #7.
- `.agents/loops/card-reconcile.md` model line and schedule — byte-frozen; ONLY the agent-name rows are edited (answer #3), and that edit rotates the `loopFingerprint` — fingerprint approval and every scheduler toggle stay owner-owned (DECISIONS.md records the owed owner leg).
- Permission-matrix semantics for explore/research (`edit` deny + `.agents/plans/**` allow rows) — unchanged; enforcement for scope item 1 is brief/contract-level, not row-level.
- Any chart/service/container surface — this ticket touches only `.rulesync/`, generated twins, tests, `scripts/agent-board-coord-gate.sh`, `scripts/board-preload-probe.sh`, and repo prose.

## Design decisions (owner-confirmed 2026-12-19; full record in DECISIONS.md)

1. **Item 1 enforcement is contract/brief-level.** Permission rows are static and cannot branch on git state; the write grant stays. The law: when the scout's checkout is the main branch/main worktree, the scout writes NOTHING (not even an handed feature folder's EXPLORE.md/RESEARCH.md — checkout-based, answer #5) and returns findings in its RESULT-bearing message; the launching coord persists them into the ticket folder. Detection: `git branch --show-current` in the scout's own working directory equal to `main` — owner deferred to the grounded-best signal and endorsed it ("branch --show-current is good too"); one signal covers both readings, because a linked worktree can never hold `main` while the main checkout does. The launch brief also carries the landing checkout's branch as a declared fact.
2. **Item 2**: strike the count words ("At most ONE", "ONE top-level … per request", "at most one spawned coord per session") on the four CLASS A surfaces, keeping the spawn-shape sentence (answer #8). Regenerate the twin. B9's regex moves to pin the spawn-shape sentence. S6 and CLASS C untouched (answers #7, #9).
3. **Item 3**: the ask-on-unlabeled question is REMOVED ENTIRELY (answer #4): unlabeled card ⇒ assume `Provider: Local`, no question, every entry; a `Provider:` label or a specific ask/answer/contradiction still routes (the Q13 `Difficulty: Large` path survives). Labels stay human-owned. Surfaces: boards SKILL Provider filtering + 482 + 783-exception, pipeline-models:240, both board-coord sources' card-driven-kickoff paragraphs, overview.md:521. `pipeline-kickoff` carries no ask sentence (grep-verified) — untouched.
4. **Item 4 — confirmed roster (answers #1/#2)**: ALL FOUR coord sources retire — `agent-coord-local`, `agent-coord-pr`, `agent-board-coord-local`, `agent-board-coord-pr`. Surviving names: **`agent-board-coord`** (renamed from `agent-board-coord-pr`, keeping today's board-driven duties) and **`agent-variant-coord`** (the merge — the flexible one: board `-local` duties + the plain family's duties fold into it). The twin-pair law dies repo-wide (no `-local`/`-pr` pairs survive); its replacement, stated where the Twin-law comments were: one source per agent, generated twin, no pair to move together. The gate script's liveness set becomes the two surviving names + `agent-card-reconcile`; the old names ride the existing legacy-kept pattern. The loop file's agent-name rows are edited by this run (name-only; fingerprint rotation owed to the owner).

## Chunks

| Chunk | Size | Wave | Depends on | What |
|---|---|---|---|---|
| C01 | M | 1 | — | Main-branch/main-worktree write restriction for `agent-explore`/`agent-research`: contract prose in `pipeline-conventions` (single-authored EXPLORE.md/RESEARCH.md bullets), `agent-explore.md` body deliverable law, `pipeline-role-research` SKILL, `pipeline-role-coord` Research/Exploration launch-brief law; test pin in `tests/agent-explore/surface.sh`. |
| C02 | S | 1 | — | Strike the CLASS A one-coord-per-session ceiling: `agent-board.md` (:5 frontmatter, :142), `boards/SKILL.md:757`, `overview.md:228-229`, regenerate twin, move `tests/agent-board/surface.sh` B9. |
| C03 | S | 1 | — | Provider defaults to `Local` on unlabeled cards (ask removed entirely): boards SKILL (192/195-196/482/783), `pipeline-models/SKILL.md:240`, both board-coord sources' kickoff paragraphs, `overview.md:521`, regenerate. |
| C04 | L | 2 | C01, C02, C03 | Rename/merge to the confirmed roster: all four coord sources retire → `agent-board-coord` + `agent-variant-coord`; commands, boards SKILL, permissions matrix, overview, gate + probe scripts, card-runner plugin refs, loop-file name rows (fingerprint note), twin regeneration with orphan sweep, full test sweep. Lands LAST so C01-C03 content edits ride the rename mechanically. |

Dependency rationale: C01-C03 are independent of each other (disjoint surfaces; the only shared files are the coord sources, touched by C03 at the kickoff paragraph and C04 by the rename — different lines). C04 depends on C01-C03 because the rename sweeps the same files C01-C03 edit — content first, rename last, one mechanical pass, no rebase conflicts.

## Commands (validation)

```bash
export PATH=$HOME/.local/bin:$PATH
bash tests/agent-perms/surface.sh
bash tests/agent-explore/surface.sh
bash tests/agent-board/surface.sh
bash tests/agent-board-coord/gate.sh        # C04 (name set)
bash tests/agent-board-coord/rulesync-surface.sh
node --test tests/opencode/                 # card-runner suite (name refs)
rulesync generate && rulesync generate --check   # then a second generate must be a no-op
npx aislop ci --changes                     # touched .md/.ts files
```

Every chunk names the subset that proves it (see each chunk file). No helm/chart validation applies — no chart surface moves. C04 additionally verifies the loop file's model line and schedule are byte-unchanged (`git diff .agents/loops/` shows name-rows only).

## HITL

Lifecycle blank ⇒ the nine-name default loop. Planning-HITL judge: containers/charts/services touched = 0 (< 4) ⇒ no Planning stop; `Deployment` stop always stands.

## Open questions

All ten batched-round questions ANSWERED 2026-12-19 and folded (resolutions in DECISIONS.md; ledger re-statused by coord in QUESTIONS.md): roster confirmed (#1/#2 — both surviving names, all four sources retire, plain family folds in), loop-file leg is an agent edit with owner-owned fingerprint approval (#3), provider ask removed entirely (#4), checkout-based restriction (#5), detection signal `git branch --show-current` endorsed (#6), S6 kept (#7), overview.md:228 count-word strike (#8), test pins in scope (#9), type chore (#10). None remain open; the plan is final and approved.