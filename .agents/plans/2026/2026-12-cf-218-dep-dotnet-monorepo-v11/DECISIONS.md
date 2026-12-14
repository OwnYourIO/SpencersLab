# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- ...

## Decisions
- 2026-12-14 plan: C01 is ONE paired chunk (Dockerfile + csproj + test pins land together) — rejected: splitting the Dockerfile pin from the csproj retarget into separate chunks, because any intermediate state merges a CrashLooping worker or a knowingly-red suite (RESEARCH.md round 2's roll-forward law is the whole reason the PR alone is merge-hostile).
- 2026-12-14 plan: C02 (renovate.json rule) stays a separate chunk from C01 — rejected: folding it into C01, because it is a different file with a different validation axis (validate_config vs the container test suite) and a reviewer can meaningfully reject one while approving the other.
- 2026-12-14 plan: C03 drafts the PR #125 comment in the ticket folder and the coordinator posts it at run end via its `global-forgejo` write row — rejected: dev posting mid-run (the comment must report the LANDED state of C01/C02, so it is written last) and rejected: dropping the deliverable (the card text promises it).
- 2026-12-14 plan: plan FOR v11 (the card commits the run to the update) with the stay-on-10 alternative recorded as Open question Q1 — rejected: parking the plan on the owner call, because the no-questions law says best-guess and batch.
- 2026-12-14 plan: no `versioning`/`extractVersion`/`sourceUrl` change for the dotnet deps, and no nuget manager — rejected alternatives per RESEARCH.md §1.3/§1.4 (AD-207 trap list) and §2.2 #4 (csproj stays manually pinned).
- 2026-12-14 plan: batched round folded — Q1 MOVE to v11, Q2 coordinator posts the PR comment, Q3 cpuinfo check rides the hand-back, Q4 record-only; Q5 stays the approval-pause clarification (session fact: `agent-board-coord-local`, Deployment unchecked, push-free surface — CI-deferred default, owner push/PR leg explicit, no push chunk planned). Chunk shape unchanged.
- 2026-12-14 coord: plan APPROVED at the approval pause (Q1–Q4 confirmed; Q5 answered "Want -pr end state").
- 2026-12-14 coord (owner directive, in-session "as pr" after the approval pause): this run proceeds to the **-pr end state** despite the session's `agent-board-coord-local` identity and the card's unchecked `Deployment`. Satisfied via the roster's -pr-class slots: `agent-dev-pr` is the chunk implementer (commits its own chunk work, pushes the ticket branch under `pipeline-push-pr` — the owner's explicit in-session request is the authorization), and the coordinator creates the ticket PR at end state through its `global-forgejo` write row. Rejected: relaunching a fresh `-pr` coord session (the claim + Executing membership are this session's; a second pickup would race the live registration) and the owner-pushes-by-hand fallback (the owner asked for the run to reach the PR). Merge stays human-owned unconditionally; `pipeline-push-pr` is loaded and governs the push/PR mechanics.
- 2026-12-14 coord: OWNER NOTE comment (id ephqeJJa2Wg4wuBMq, dated 2026-12-12, landed on the card after the launch brief — the brief reported "comments: none") directs Round 1 to prefer an existing changelog source over reconstructing changelog info manually. RESEARCH.md round 1 already establishes NO viable changelog file exists for this dep (no CHANGELOG in dotnet/{runtime,sdk,dotnet}, no v11 GitHub releases), so the note's condition is unmet and the plan stands unchanged; the C03 PR comment names the note and the finding that closes it.

## Deferred
- ...