# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- ...

## Decisions
- 2026-12-15 plan: ONE chunk (C01) — the same-commit law (source + generated
  mirror + cf178-reconcile K7 pin) forbids splitting; rejected a two-chunk
  split (row vs. docs) because any split leaves the tree red between commits.
- 2026-12-15 plan: row slot = immediately after `dev-boards*` (EXPLORE §8 best
  guess; MCP grants stay together, engine-verb block and shell tail untouched);
  rejected inserting at the shell tail or before pipeline rows — K7 exact-order
  equality makes the slot pure convention, so the reading-slot wins.
- 2026-12-15 plan: permissions.md gets BOTH an inline cell/paragraph edit and a
  new dated incidents entry (cf-254 precedent); rejected cell-only — a dated
  entry is what keeps future t34-style greps honest.
- 2026-12-15 plan: body prose untouched apart from the frontmatter comment
  reword — the body pins (N12/N13, cf178-reconcile body arms) must not be
  disturbed by a docs-completeness nicety.
- 2026-12-15 human: batched round answered all four open questions on their
  recommended options (Q1 slot after dev-boards*; Q2 cell + dated entry;
  Q3 ID "AD-272"; Q4 frontmatter comment only) and approved the plan
  ("Approve with best guesses") — plan_status → approved.
- 2026-12-15 coord: test author's BLOCKED routing ruled — tests/services/
  forgejo-mcp.sh t11 BOARDS_ONLY arm joins C01's same-commit scope (drop
  agent-card-reconcile from BOARDS_ONLY, keep agent-board, dated AD-272-era
  note; the line-1362 global-forgejo census already guards the write tier).
  Rejected routing it as a separate follow-up commit — it would leave the
  tree red between commits, the same law that made this a one-chunk plan.
  Plan session amends C01 (task + Files in scope + battery); scope bounds
  (read tier only, no shell widening) unchanged — the t11 re-pin is the
  pinning-suite leg of the same grant, not new surface. cf197 t19 base-red
  is attributed pre-existing (AD-194); C01's AC reads cf197 named legs
  (t10/t34/t18) green, never suite exit.
- 2026-12-15 coord: dev returned BLOCKED — the two sanctioned tests/ re-pins
  sit behind a HARD `edit tests/** deny` on agent-dev-pr (launch premise of
  "ask rows" was wrong). Routing: both re-pins go to the test session
  (ses_d832578cbffeAYTN5kdc6BKkx6 — holds tests/** edit rights and the
  verified edit points in its Test notes); the coord then single-commits the
  integrated chunk (source + mirrors + AGENTS.md + both test files, one
  commit, card trailer) per the sole-committer contract. Rejected: launching
  code-pr as the second implementer — its `.rulesync/**` and `tests/**`
  posture is no better for this chunk.
- 2026-12-15 plan (amendment, coord-routed): C01 amended in place — new task +
  Files-in-scope entry for the tests/services/forgejo-mcp.sh t11 BOARDS_ONLY
  re-pin, AC4 rewritten (cf197 = named legs t10/t34/t18 green, suite exit not
  the gate; t19 pre-existing base-red attributed), Tests section points at the
  authoring session's Test notes, permissions.md cell task carries the
  cf197_carry constraint; plan Commands battery gains services/forgejo-mcp.sh.
  No re-pin executed by plan — re-pins stay dev tasks. plan_status stays
  approved (coord-routed chunk-detail amendment, goal and scope bounds
  unchanged — no user re-approval needed per the ruling above).

## Deferred
- ...