# AD-197 — Audit and consolidate all agent permissions + skills

Two-phase board run: Phase 1 produced the canonical, line-cited permissions inventory; Phase 2 executed the owner's eight gate rulings plus the two named requirements through the chunk pipeline (tests-first, per-chunk + final whole-plan reviews), followed by an owner-directive addendum (rebase onto the cf-251-era main; global-forgejo write-tier grant). 60 commits.

## Phase 1 — deliverable
`PERMISSIONS-INVENTORY.md` (621 lines) under `.agents/plans/2026/2026-12-cf-197-refactor-agent-permissions-skills-audit/` — census of the then-36 agent definitions plus the machine-global runtime roster, 40-row gap ledger, six git-posture classes, corrected AD-194 premise; §13 restates the live state after all rulings.

## Phase 2 — the eight rulings + named requirements
- **Q-A** alias retirement: `agent-coord`, `agent-board-coord`, `dev` deleted (sources + mirrors); every address migrated (command operands, card-runner rosters 5/3, gate legacy-keep with comment-only delta, loop operand, docs). Coord family = four variants.
- **Q-C** the nine V1 `#-pipeline` stage agents deleted; 36→24 sources, name-parity 24/24.
- **Q-D** every `opencode_worktree_create` row removed; kickoff PRIMARY is the git worktree mint (`kickoff-mint-branch.sh`).
- **Q-E** `agent-test`: `.rulesync/rules|skills` allows made live + `edit .agents/plans/**` row scoped to its own test records.
- **Q-F** `tool_output.max_bytes` 100000→200000 — the boards contract loads un-truncated (~50 KB headroom).
- **Q-G** the 4-row MCP tier block (`admin*` deny → `readonly*` → `global*` → `dev*`) on all six standalone lanes, byte-identical to the dev-family shape.
- **Q2** `agent-card-reconcile` carries exactly `pipeline_status` + `pipeline_reconcile_state` — never claim/release; it registers no runs.
- **Q-B/Q-H** keeps: plan/research/explore/review and ask/planner/review stay separate.
- Named req 1: `## Callable subagents` rosters on the four coord variants. Named req 2: reconcile spawn-roster + engine-verb docs in three places.

## Addendum (owner directives, 2026-12-12)
- Rebased onto cf-251-era main with union conflict resolution — cf-251 content AND every ruling above verified present after the replay (round-2 review: 86-lane sweep, every red a named base-existing ledger member).
- **global-forgejo write tier**: explicit `global-forgejo*` allow row on all four coord variants (fleet block now eight, byte-identical twins, push tail last); every other PR-capable lane reaches it via its `global*` family allow (18-file census); `agent-board` and `agent-card-reconcile` stay ungranted — no PR duty.

## Validation at HEAD (real)
`rulesync generate --check` rc 0 · cf197 31 ok · agent-perms 24 ok · standalone 12 ok · node 530/530 · `aislop ci --changes` 0 errors / 0 warnings (score 100) · pinned tsc clean · zero lag-class skips. Review trail: C01–C10 each approved, final whole-plan review APPROVED (pre-rebase tag `cf197-approved-a6916c71c`), addendum review round 2 APPROVED.

## CI on this PR
No `charts/` or `containers/` changes — the effective tier is the aislop gate; container/chart legs detecting nothing is the expected shape.

## Open questions
None outstanding — every question round (planning batch, owner gate, two HITL addendum rounds) closed.

## Friction
- [x] Kickoff grant-vs-host fiction (`worktree_create` rows) — resolved: Q-D zeroed the rows, git mint is PRIMARY.
- [x] Implementer lanes depth-2-denied from ticket folders — resolved via the documented Class C mechanic; Q-E closed the durable half.
- [ ] Plan-lane battery `ask`-as-deny posture (ledger L1) — OPEN BY DESIGN (owner posture; no grant widening).
- [x] boards SKILL over the 100 KB output cap — resolved: cap 200000 (Q-F).
- [ ] Post-plan `Priority` custom-field stamp unexecutable through the typed board surface (NUMBER) — OPEN tool-side gap, inventory gap column.
- [x] Fail-fast lanes masking later reds — fixed: per-leg posture standard.
- [x] K7 red at baseline (live suite red had shipped) — healed at C06; process note stands.
- [ ] G-28 supply-site citation unverified — OPEN, documented in the inventory.
- [x] RUN SUPERSEDED mid-wave-3 — owner-authorized takeover, recorded.
- [ ] Suites executing real `rulesync generate` — permanent per-leg-only posture; suite-side guard proposed, OPEN.
- [ ] w5 whole-row substring fact-detection (legacy matrix row could escape census; alias resurrection pinned by cf197 t22/A24) — inherited limitation, noted.

wekan-card: AD-197 · cf-197-refactor-agent-permissions-skills-audit · card=oAZb63wTwyTKbgj4h · https://wekan.spencerslab.com/TNQJ2BrXenZovngTS/jLzy39L7djCRr67SF/qZ9CLZqCRbv7NQQ6R/oAZb63wTwyTKbgj4h
