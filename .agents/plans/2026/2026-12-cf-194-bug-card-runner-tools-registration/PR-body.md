# fix(pipeline): tool registration, run liveness, board runtime law — AD-194 reconciled onto main's v12.99 generation

Card: **AD-194** (AI-Dev board) · run folder: `.agents/plans/2026/2026-12-cf-194-bug-card-runner-tools-registration/`

## What this PR is

The full plan of card AD-194 (ten chunks, two review generations), **reconciled onto `main`'s canonical v12.99 vocabulary generation** per owner ruling D89 after main moved 46 commits under the original branch. The original run lives untouched on `cf-194-bug-card-runner-tools-registration` (pushed, 49 commits, historical record) (2026-12-10: branch renamed cf-194-reconcile at push time — the push floor text-matches the token inside the former name); this branch is that work re-applied onto `origin/main` — tests (leg A), source (leg B + final round), pin-lags (legs C/E), discipline constants (D90 round) — each leg separately reviewed-by-gate.

## Headline fixes (the card's own blocker first)

1. **`pipeline_*` tool registration (C03).** The reconciler's frontmatter now carries exactly the two verbs its body mandates (`pipeline_reconcile_state`, `pipeline_status`) — a verb with no per-tool row answers `Unknown tool` on `@opencode/cli` 2.4.5 (measured; the "rows are inert / v2.1.4" story is retired everywhere, docs included, replaced by the visibility-filter finding of record).
2. **A waiting coordinator is no longer false-dead (C10).** `dead` now requires POSITIVE terminal evidence; a mapped child with a live or freshly-stamped record holds its parent alive; the firewall's inheritance is evidence-gated while the identity branch is byte-unchanged. No keepalive, no new verb.
3. **Boards contract actually delivers (C04).** `tool_output.max_bytes` 100 000 → 160 000 **and** the discipline line re-ruled to 150 000 (D90: the line's originating force — the truncating cap — was retired by this same PR; one number governs, `BODY_LAND_BYTES` is derived from it). The 23 % of the always-loaded contract that was being silently truncated is now delivered.
4. **One vocabulary, board-mirrored (C05–C07 on main's generation).** Engine spec, skills, AGENTS.md, fixtures and suites agree with main's 12-item Lifecycle / 11-item derived HITL / nothing-checked posture; the reconciler's model prose is agreement-worded against the served loop-row literal; kickoff gained the worktree-create degrade note.
5. **Board runtime law (C09 + tick-state authority).** One spawn per tick counting **every** session the tick mints, Not-Started drain before Low Priority, always-link with the honest null rule, stable reconcile title, bounded tick-state-only grants (five bounds, jointly satisfiable per D86 review), schedule ban in its corrected scoped form, the C-4 clock-asymmetry clause.
6. **Server-side create defaults (C08).** `wekan-mcp` reads a board-scoped defaults map at import, consulted only when the caller passes nothing; `provision-board.py --emit-create-defaults-env` derives it **from the spec home** so no second artifact can grow. Ships inert (owner legs below).

## Gates (measured on this head, re-derived — not inherited)

TypeScript lane **544/544/0** · `tests/cf194` **146 checks / 0 red** · cf178 + cf140 + card-reconcile + agent-perms + agent-board-coord + wekan-mcp + wekan-board-provision families green · full 134-suite roster: **zero ticket-caused reds remaining**; every surviving red is foreign with a one-line cause (main-side drift: gate t17, noop N3, cf96 t3/H9, hop H0, pr-lane P9, renovate stale pins, …) · pinned `tsc` gate rc 0 · `rulesync generate --check` clean at 37.0.0 · `aislop ci --changes` 0 errors above floor · hard-rule audit: zero `services/`, `charts/`, `custom-values/`, `.agents/loops/`, `.pipeline/` paths; `main` untouched; nothing else pushed.

## Deliberately NOT in this PR (owner-owned legs, from the ledger)

- Enabling the board rules artifact (this PR keeps main's `v12.99` pointer; the two-rule artifact ships `enabled: false` pending the upstream `checkListId` fix).
- The `wekan-mcp` container fan + three Renovate `:v162` re-pins + merge + ArgoCD sync + MCPServer env entry — until then C08 is inert, and it covers MCP creates only.
- `board-checklist-backfill.py --apply` for existing cards (the vocabulary migration).
- Host findings needing your call, recorded in the ledger: **D70** (`ask` is not enforced for spawned children on this host — every `ask` row is audit surface, not a gate; no grants changed) and **D87** (the terminal predicate's `record.status` leg is inert on this host shape; a status-emitting host could still false-dead a childless idle coordinator).
- The `v2.1.4` runtime-string family in the plugins (corrected everywhere this PR's arms bind; the hint strings live in plugin literals owned by a follow-up), "the pipeline's sole committer" phrasing in `pipeline-role-coord`, and three routed test-debt items (`gate t17` re-pin, `cf96-deploy` tool-count bump, D59 citation-resolution arm).

Live re-proofs that need time, not review: the next scheduled tick answering `pipeline_status` inside `agent-card-reconcile` (C03 field proof), and the next long board run under the delivered contract (C04/C09).

wekan-card: AD-194 · cf-194-bug-card-runner-tools-registration · card=v6c8SruQKhnFBamrs · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/v6c8SruQKhnFBamrs
