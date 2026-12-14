# PLAN: Document reconciler spawn mechanics (session-create location shape, prompt body shape/ceiling, HANDOFF route; stale route citations)
feature: 2026/2026-12-cf-267-chore-document-reconciler-spawn-mechanics
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Reconcile the agent-context documentation with the card's four-item 2026-12-14 friction record: document the session-create placement shape (`location:{"directory": <absolute path>}` — the only honored one, everything else silently ignored) and the prompt-body shape/ceiling (flat `{"text": ...}`, ~1.2 KB payload per shell command, HANDOFF files as the named escape) in the boards skill's Reconcile spawn contract + Long-form handoff subsection with a cite-only clause in `agent-card-reconcile`; and retire two stale route citations (`route:flash-local`, `route:dense-local`) that contradict `pipeline-models`' retired-alias table. All fixes are `.rulesync/` source edits plus one `rulesync generate` regeneration — sources and generated output land in the same commit.

## Out of scope
- Item 3 (shell literal-prefix grants): documented in both homes already (boards "Session-API shell spellings" ¶ ≈ line 216, agent file bullet ≈ line 146 per EXPLORE.md) — confirm-only, no edit, per the card's own instruction.
- `pipeline-models` — already records the D-P34 retirements (retired-alias table lines 110–111) and the live combination rule (Kickoff picker mapping line 214); byte-untouched.
- Generated surfaces (`.opencode/**`, root `AGENTS.md`) are never hand-edited — `rulesync generate` only. `.rulesync/rules/` is not touched (no item touches the AGENTS.md source).
- No permission-array changes anywhere — every agent's `question` allow stays byte-identical (card constraint); the agent-file change is prose-only.
- No board structure changes; no loop-file edits (byte-frozen); no engine/plugin/container code — documentation-only ticket.

## Commands
Repo validation vocabulary for docs-in-`.rulesync` work — no helm, no pytest. `rulesync` 37.0.0 is on PATH (verified 2026-12-14).
- regen: `rulesync generate && rulesync generate` — the second run must be a no-op (idempotence check, agents-sync law)
- check: `rulesync generate --check` => pass (generated output current with sources)
- test: `bash tests/cf267-spawn-docs/surface.sh` (agent-test's grep-span suite, source+mirror parity arms; designed red until the owning chunk lands)
- suites (run at test tip, pre-existing reds ledgered; zero new reds attributable to this ticket): `bash tests/boards-deps/surface.sh`, `bash tests/cf197-permissions-audit/surface.sh`, `bash tests/card-reconcile/surface.sh`, `bash tests/agent-narratives/surface.sh`
- ratchet: `wc -c .rulesync/skills/boards/SKILL.md` stays within `tests/cf197-permissions-audit/surface.sh`'s `BOARDS_SRC_MAX` (base: 152,992 B source vs cap 154,988 B = 1,996 B headroom; test round pre-re-pins the era baseline with a dated comment — see Risks)
- lint: `npx aislop ci --changes` => pass (repo quality gate over every touched file)
- typecheck: n/a (no TypeScript in scope)

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Document spawn placement + prompt-body mechanics (items 1–2; confirm 3) | M | 1 | [] | — |
| C02 | Reconcile the stale retired-route citations in boards + pipeline-kickoff (item 4) | S | 2 | [C01] | shares `.rulesync/skills/boards/SKILL.md` and its `.opencode` mirror with C01 — serial edits avoid a same-file conflict and keep each chunk's regen atomic |

## Wave order
1. C01
2. C02 (independent in content; ordered after C01 for the shared boards source + mirror only)

Commit shape (`-local` lane): the coordinator is the sole committer and lands each approved chunk as ONE commit carrying the `.rulesync/` sources and their regenerated `.opencode/` output together (rulesync law). Dev sessions make no commits.

## Risks / assumptions
- **boards byte ratchet (named, with numbers):** the cf197 suite pins `BOARDS_SRC_MAX = BOARDS_SRC_PRE_C04(150892) + 4096 = 154,988 B`; source sits at 152,992 B at base → 1,996 B headroom. C01's additions must stay terse (~1.2–1.5 KB target); agent-test pre-re-pins the era baseline (dated comment, cf-254 C01 precedent — the measurement baseline is sized generously, the budget stays +4,096) at test tip, BEFORE dev grows the file, so dev never edits tests. C02 is size-neutral-ish.
- **boards-deps span pins** (t2/t6/t9/t10–t13 min-span checks) key on pinned passages; if an edit lands inside one, the test round re-measures — per that suite's own law the prose bends, not the strictness.
- **Line anchors drift:** all line numbers cited here (and in EXPLORE.md) are base-tip (`7fd5f519b`) anchors; after C01 they shift — anchor edits on section headings + unique prose, never on line numbers.
- **Mirror delta:** the boards mirror runs source + 51 B (re-wrap; verified 152,992 / 153,043 at base); `--check` is the arbiter, not manual byte math.
- Assumption: `rulesync generate` rewrites only the four mirrors of the three touched sources; a diff touching anything else means an unknown source moved — stop and report (agents-sync: "a rewrite you didn't expect means a source you didn't know about").
- The card's own note frames item 4 as text-alignment, not doctrine re-adjudication — no model-routing ruling changes.

## Open questions
One line per entry: every question planning raised and continued past rather than parked on, with the guess the plan was built on. The plan-approval round presents this list whole, in one batch; the answers come back the same way. `None` when the plan carries no open input.

- **Q1 (card Type checklist, unchecked).** Which `<type>` for this ticket? — best-guess taken: `chore` (agent-context documentation maintenance; `docs` is the alternate) — impact: plan filename and folder/branch/worktree/slug naming only, zero content impact.
- **Q2 (slug confirmation).** `cf-267-chore-document-reconciler-spawn-mechanics` — confirm? — best-guess taken: keep (it is already minted as folder, branch, worktree and session title) — impact: a `docs` answer renames those four keyed surfaces and the card slug stack; plan content unchanged.
- **Q3 (card item 4 scope).** The card names the boards `route:flash-local` citation (≈ line 401) and kickoff line 26's two citations; boards line 403 additionally cites the equally-retired `route:dense-local` as a live target (retired per pipeline-models line 111) — fold it into the same alignment edit? — best-guess taken: yes, include (leaving it keeps a live citation that contradicts the authority — the exact drift class this item exists to close) — impact: C02 scope drops one clause if declined; the drift survives in the boards models bullet.
