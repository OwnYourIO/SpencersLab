# PLAN: Reconcile per-tick PR conflict-watch (AD-387)
feature: 2026/2026-12-chore-reconcile-conflict-watch
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Give the reconcile agent (`agent-card-reconcile`) a per-tick PR conflict-watch duty: every tick, sweep open PRs through the typed forge list leg, flag `mergeable === false` PRs, and route each catch-up ask to the right session — the existing C13 prompt path for a live tracked run, or the ORIGINAL coordinator resolved via the card's `Sessions` stack when the run is dead/untracked — without the reconciler ever touching a branch.

## Out of scope

- **Loop file body edit** — `.agents/loops/card-reconcile.md` body is byte-frozen to agent runs (body edits rotate the loopFingerprint, an owner leg, and break the two body-hash pins at `tests/cf178-loops/surface.sh:175` + `tests/cf178-reconcile/surface.sh:195`). The existing tick sentence already says "run exactly one Reconcile iteration per the boards skill's Reconcile section" — the new duty rides that sentence. NO loop-file edit unless the chunk proves a one-line duty pointer is unavoidable (coord decision, DECISIONS.md).
- **Plugin code** — no new `pipeline_*` verb, no change to `.opencode/plugin/card-runner/` (the registry-keyed read stays as-is; the new duty is a per-tick forge read independent of the registry, per coord decision). `tests/agent-perms` A15 (the two-row `pipeline_*` pair) must stay green.
- **Forge writes** — the reconciler creates/updates nothing on the forge; the duty reads only (`readonly-forgejo`, AD-272 row).
- **The renovate sweep lane** — `renovate/…` heads are excluded from the new sweep (AD-298's lane owns them).
- **Merging PRs / touching main** — human-owned; the duty's prompt text names the owner push authorization, never executes it from the reconciler.

## Commands

- test: `bash tests/ad-387/surface.sh` (new suite — pins the duty paragraph in source + mirror, K10-style needle shape)
- test: `bash tests/cf178-reconcile/surface.sh` (K10 conflict-watch needles + K11 must stay green; no C13 paragraph regression)
- test: `bash tests/cf178-loops/surface.sh` (S1/S2 frontmatter + body-hash pins — proves the loop file is untouched)
- test: `bash tests/ad-298/surface.sh` and `bash tests/ad-374/surface.sh` (the standing-duty precedent suites — the new paragraph must not disturb their needles)
- test: `bash tests/dispatcher/surface.sh` and `bash tests/agent-perms/surface.sh` (A15 pipeline_* row pair green)
- lint: `rulesync generate --check` (committed output current) — then a second `rulesync generate` must be a NO-OP (idempotence, agents-sync step 4)
- lint: `npx aislop ci --changes` on the changed files (score floor + no error findings)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Conflict-sweep standing duty in the boards skill Reconcile section (+ regenerate + test pin) | M | 1 | [] | — |

## Wave order

1. C01 (single chunk — parity pins force source + mirror + test pin to land together)

## Risks / assumptions

- **K10 needle regression**: the new paragraph sits INSIDE the `## Reconcile loop` section that K10 greps; every existing C13 needle (field reference, prompt-to-coordinator leg, catch-up ask, bounded cadence, no-branch-write bound) must survive untouched — the new paragraph ADDS needles, it never rewords the C13 paragraph.
- **Run-state → delivery collision**: the card asks to prompt the original coord even when its run is dead; the owner's batched-round ruling ("Prompt archived anyway") settles it — the duty ATTEMPTS the session-API prompt on archived/dead records too; the never-recreate law stands, and an undelivered/prompt-failed attempt costs only the attempt and degrades to the card comment + owner leg (the wake contract's shape). Supersedes D-3's liveness-first ordering on the archived leg (DECISIONS.md append line).
- **`mergeable === null` honesty**: lazy-compute, never a conflict — the C13 honesty law extends to the new sweep (scout gotcha).
- **`cardLink` is null today** (`.pipeline/config.json` absent): duty reports inherit that degrade — slug + card id ride instead of a link, never a minted host.
- **Fingerprint freeze**: any slip that edits the loop-file body trips the S2 hash pin AND the owner re-approval leg — the chunk's first verification is `git diff --stat .agents/loops/` empty.

## Open questions

All four entries were answered in the 2026-12-19 batched plan-question round (ledger: `QUESTIONS.md`, coord-written). No open input remains; `plan_status: approved`.

- **Q1 (scout EXPLORE.md §4) — RESOLVED.** The card's "#450 (AD-368)" precedent mapping is contradicted by live forge. — user answer: "Use them all AD-###,AD-### — it's a bunch of tickets together": ALL FOUR cited precedents (#334/AD-271, #388/AD-252, #390/AD-256, #450/AD-368) stand as the precedent cluster; the card text is kept verbatim; NO typo adjudication, no contradiction resolution — the duty's precedent reference names all four as cited.
- **Q2 (scout EXPLORE.md gotcha) — RESOLVED, SUPERSEDES D-3 on the archived leg.** The dead-session prompt target collides with the Run-state → delivery table's "gone/archived → never recreate" row. — user answer: **"Prompt archived anyway"**: the duty attempts the session-API prompt on the original coord session even when its record is archived/dead (never recreates — that law stands); an undelivered/prompt-failed attempt costs only the attempt and degrades to the card comment + owner leg (the wake contract's shape). DECISIONS.md carries the supersession append line.
- **Q3 (plan) — RESOLVED.** Dirty PRs with no resolvable tracking card. — user answer: **report-only** via the tick counter confirmed — no card comment, no prompt, no silent drops.
- **Q4 (kickoff) — RESOLVED.** Type checklist blank. — user answer: **chore** confirmed; folder/branch/session surfaces stay as minted.