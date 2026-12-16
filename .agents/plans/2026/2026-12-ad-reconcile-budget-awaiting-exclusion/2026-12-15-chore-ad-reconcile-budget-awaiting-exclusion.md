# PLAN: Reconcile budget — Awaiting Answers / question-paused runs excluded from N (AD-275)
feature: 2026/2026-12-ad-reconcile-budget-awaiting-exclusion
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Amend the boards skill's Reconcile running-set/spawn-budget law so a question-paused run — and a card parked in **Awaiting Answers** — does not count toward `N` (owner ruling 2026-12-15, AD-275: a parked card is not running and must not freeze the walk at `running=2/2` with zero work running). Matrix row 1's dead-verdict precedence and the never-spawn-replacement law stay byte-intact; the card-runner plugin's derivations are verified and deliberately left unchanged (the exclusion lives doctrine-side).

## Out of scope

- Matrix row 1 (`tests/dispatcher/surface.sh` D10's target) and every never-displace / never-spawn-replacement law (SKILL.md:230/:232/:266) — precedence untouched; the ruling is budget counting only.
- The liveness floor (SKILL.md:216), the Awaiting Answers clock/breach/resume procedure (:264-274), and the R-8 conservative-degrade wording (:272) — adjacent doctrines, not counting text.
- Any file under `.opencode/plugin/**` — the plugin's `scope:running`, `runningCount` and schema descriptions are verified and left as-is (the exclusion is doctrine-side; see DECISIONS D1).
- `.agents/loops/card-reconcile.md` — byte-frozen (loopFingerprint), carries no counting text, needs no edit.
- Historical ticket records restating the old law (`.agents/plans/2026/2026-12-cf-178-…/chunks/C06.md:19`, `RECONCILE-SCOPE.md:19`) — dated history, never edited.
- `pipeline_cap` paragraph (SKILL.md:202, cf96-coord t14 freeze) — a different paragraph; edits must not drift into it.

## Commands

- generate: `rulesync generate && rulesync generate --check` (source `.rulesync/skills/boards/SKILL.md` → mirror `.opencode/skills/boards/SKILL.md`; a second `generate` must be a no-op)
- test: `bash tests/cf178-reconcile/surface.sh` (K3 budget-law pins + the new exclusion arm this chunk adds)
- test: `bash tests/dispatcher/surface.sh` (D10 matrix order, W4, W5 — must stay green untouched)
- test: `bash tests/cf96-coord/surface.sh` (t14 `pipeline_cap` freeze — must stay green)
- test: `node --test tests/opencode/card-runner-registry.test.ts` (g16 prose cross-checks read the source SKILL.md)
- smoke: `grep -c` the amended counting sentence in source AND mirror (two homes, one truth); `git diff --stat` shows no `.opencode/plugin/**` and no matrix-row-1 line change

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Amend the running-set counting law (source + regenerate) and pin it | S | 1 | [] | — |

## Wave order

1. C01 — the only chunk. One subsystem (the Reconcile budget doctrine): the source edit, its regenerated mirror, and the test arm that pins the new sentence must land together; parity pins (K3 reads BOTH source and mirror) force them into one commit.

## Risks / assumptions

- K3's regexes window over the whole Reconcile section for pinned tokens (`max(0,`, the at-most-budget clause, the never-spawn-over-Executing clause, `running=<N>/<cap>`). The amended sentence carries none of them — the arithmetic and report sentences stay byte-identical, so K3 stays green; the new exclusion arm must be written to survive a sentence-erase control (redens when the clause is deleted).
- `rulesync generate` shifts mirror line numbers; every pinning suite keys on content, not line numbers (verified: K3/D10/W4/W5/t14 are regex/literal matches).
- The plugin's flat `runningCount` is diagnostic, never `N` — `N` is derived doctrine-side from registry rows whose card sits in **Executing** plus the verdict rule (SKILL.md:208's first sentence), so no plugin change is needed for the exclusion to take effect; the Form-pending discriminator is row 1's existing per-tick read.
- ASSUMPTION (Q1-Q4 below): exclusion locus doctrine-side; "otherwise blocked" keeps counting; the derivation never reads `awaiting-answers.jsonl`; the exclusion applies from the pending-Form moment, not only after the Awaiting Answers move.

## Open questions

One line per entry: every question planning raised and continued past rather than parked on, with the guess the plan was built on. The plan-approval round presents this list whole, in one batch; the answers come back the same way.

- **Q1 (EXPLORE §6.1 — exclusion locus).** Doctrine-side (the reconciler derives N with board-membership + Form knowledge it already reads) or plugin-side (`scope:running` / `runningCount` change)? Best guess taken: **doctrine-side only, plugin untouched** — the plugin's read path makes zero board calls (reconcile.ts:651-657 law) and `awaiting-answers.jsonl` is append-only/stale (rows outlive resumes), so a plugin-side exclusion would either break that law or key on a signal that cannot answer live membership. Impact: if the owner wants plugin-side enforcement, the chunk grows into a plugin change (schema descriptions at registry.ts:364/:379 move too) and needs a trustworthy parked-run signal that does not exist today.
- **Q2 (EXPLORE §6.2 — "otherwise blocked").** Does the exclusion extend past question-paused runs to every blocked class? Best guess taken: **no — question-paused (pending question Form / Awaiting Answers membership) is excluded; "otherwise blocked" keeps counting in N** — the ruling names parked/question runs only, and keeping the other class conservative preserves the pre-ruling posture everywhere the ruling is silent. Impact: one clause in the amended sentence flips if the owner rules the exclusion broader.
- **Q3 (EXPLORE §6.3 — resume path / jsonl).** Confirm the chosen derivation never reads `.pipeline/awaiting-answers.jsonl`. Best guess taken: **confirmed — it never does**: the doctrine derives N from board membership (preload_board) plus the row-1 Form read; the jsonl stays what it is today (append-only degrade evidence, plugin-owned, agents never read `.pipeline/**`). Impact: none on the guess; it forecloses the plugin-side variant of Q1, whose only plugin-visible signal is that stale file.
- **Q4 (exclusion window).** Does a question-paused run stop counting from the pending-Form moment (card still in **Executing**, ≤15 min window) or only after the Awaiting Answers move? Best guess taken: **from the pending-Form moment** — the card's ask says "question-paused runs generally", and row 1's Form read is the discriminator that exists at both moments. Impact: a within-window parked run either consumes budget (guess: it does not) or not.