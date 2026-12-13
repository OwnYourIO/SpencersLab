# PLAN: Agent Context Tuning (AD-254)
feature: 2026/2026-12-cf-254-refactor-agent-context-tuning
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Tune the agent doctrine and permissions for the reconcile and coord families per the card's six items plus the context-footprint addendum: give `agent-card-reconcile` a SCOPED `HANDOFF*.md` write grant with a documented long-text-handoff process, generalize placeholders-until-end-of-planning and the non-blocking-question posture to the plan/coord roles, implement the owner's 2026-12-12 re-ruling that the `-pr` end-of-run shape (Final Review APPROVED ⇒ push branch ⇒ open PR) releases to EVERY `-pr` run, make the always-link rule family-wide for the coord agents, make the claim-time lean preload probe non-skippable with an explicit consumed-fields statement, and flip `containers/wekan-mcp` `preload_board` to a server-side lean default so a fat checklist tree can never ship by accident. All doctrine edits land in `.rulesync/` sources + the hand-managed `skills/wekan-mcp/` + `.agents/plans/templates/`, regenerated with `rulesync generate`, sources and generated output per chunk together.

## Out of scope
- No chart, service, or cluster changes (`helm lint`/`template` not relevant; ArgoCD law untouched).
- No fleet pin move for the wekan-mcp build: the three legacy `:v162` values pins (`services/dev/prod/values.yaml:490`, `services/gpu/prod/values.yaml:1353`+`:1390`) move by the documented Renovate/owner lane after merge (container README "Image" section: the one-time bump to the `:yy.mm.N` calendar tag is a Renovate PR, never a manual bump; CI mints calendar tags — no hand-bumped versions, AGENTS.md hard rule). This run ends at the PR with its build leg read back.
- No change to the four-home byte-equal sanctioned stop text (`boards:258`/`:658`, coord bodies, `reconcile.ts:71`) nor to the SECOND (-pr-with-PR) message in its two homes — the cf140 pin families stay byte-green; the re-ruling moves the breach branch's ELIGIBILITY gate, not its spellings.
- No edit to `.agents/loops/card-reconcile.md` (body edits rotate the owner-approved loopFingerprint — owner leg only).
- No reconciler permission widening beyond the HANDOFF-scoped allow (AD-194 D2); no removal of any agent's `question` allow (AGENTS.md hard rule).
- `worktree_create` (CARD.yaml Additional #3): ALREADY CLOSED at HEAD (owner gate ruling Q-D — grant rows retired, git `worktree add` + `kickoff-mint-branch.sh` are the standard route). C05 runs a residue-census check only.
- Merge/landing, ArgoCD sync, board Finished moves: human-owned as always.

## Commands
Run from the repo root of the ticket worktree. Global `rulesync` 37.0.0 (`~/.nvm/versions/node/v26.5.0/bin/rulesync`; there is no repo-local bin).

- regen: `rulesync generate && rulesync generate && rulesync generate --check` (second generate must be a no-op; `--check` exit 0) + `git diff --stat` review — only the files the chunk touched and their generated mirrors.
- permission suites (items 1–2, family census): `bash tests/card-reconcile/surface.sh`, `bash tests/cf197-permissions-audit/surface.sh`, `bash tests/agent-perms/surface.sh`
- narrative/shape suites (items 3–6): `bash tests/agent-narratives/surface.sh`, `bash tests/cf96-coord/surface.sh`, `bash tests/pipeline-gates/validation-fix.sh`, `bash tests/boards-deps/surface.sh`
- `-pr` lane (items 5–6): `bash tests/cf251-pr-endstate/surface.sh`, `bash tests/pipeline-push-pr/surface.sh`, `bash tests/cf178-pr-lane/surface.sh`
- reconcile surface (items 1–2, 6): `bash tests/cf178-reconcile/surface.sh`, `bash tests/cf140-handoff/surface.sh`
- contract surfaces (all chunks, C05 gate): `bash tests/agent-board-coord/agents-md.sh`, `bash tests/agent-board-coord/gate.sh`, `bash tests/agent-board-coord/rulesync-surface.sh`
- preload leanness (Additional #1–2): `bash tests/board-preload-probe/surface.sh`, `bash tests/wekan-mcp/skill-surface.sh`, `bash tests/wekan-mcp/preload-folds.sh`, `bash tests/wekan-mcp/board-context.sh`, `node --test tests/opencode/card-runner-block.test.ts` (plugin hook leg unchanged — it already asks lean with a build-tolerant fallback)
- container lane (Additional #1, C06): `bash tests/wekan-mcp/dependencies.sh` (re-pinned for the default flip), the full `tests/wekan-mcp/` suite, `python3 -m py_compile containers/wekan-mcp/wekan_mcp/server.py`, `docker build` => `no-daemon, CI-deferred` (cf-77 designed passing gate shape — the forge `build-containers.yaml` PR arm builds `pr-<branch>-<sha>` on the pushed ticket branch, read back through `readonly-forgejo`)
- quality gate: `npx aislop ci --changes` (every touched file clears the floor, no error findings)
- census greps (C03 + C05): `grep -rn "Deployment-checked\|Deployment\` checked\|nothing wider\|Deployment-stage end" .rulesync/` → after C03, every remaining hit is history prose (dated rulings, superseded posture) or a still-gated duty (deploy-fixer spawn, CI-green depth, Stage-map row); `grep -rn "worktree_create" .rulesync/` → retired-history records only; `grep -c "SANCTIONED_STOP\|make plan-folder state current and stop cleanly" .opencode/plugin/card-runner/reconcile.ts .rulesync/skills/boards/SKILL.md .rulesync/subagents/agent-board-coord-{local,pr}.md` → byte-equal homes intact; `question *` allow row present in every `.rulesync/subagents/*.md`.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Reconciler HANDOFF grant + long-text handoff process (items 1–2) | M | 1 | [] | |
| C02 | Placeholders + consolidated input list; non-blocking question doctrine (items 3–4) | M | 1 | [] | |
| C03 | `-pr` end-of-run re-ruling: PR release widened to every `-pr` run + family-wide always-link (items 5–6) | M | 2 | [C02] | same file (`pipeline-role-coord/SKILL.md`) and doctrine layering: the PR check-boxes C03 re-homes are one of the sanctioned surface-and-continue channels C02 establishes |
| C04 | Claim-time lean-preload law + consumed-fields statement (Additional #1–2, doctrine side) | M | 1 | [] | |
| C05 | Contract-surface parity recheck + full regeneration/audit sweep | S | 3 | [C01,C02,C03,C04,C06] | audits the final combined state of every surface; must run after all content chunks |
| C06 | wekan-mcp server-side lean default for `preload_board` (Additional #1, server side) | M | 2 | [C04] | doc-parity: `skills/wekan-mcp/SKILL.md` carries C04's consumer cross-ref; the server flip re-homes the shape doc, so it lands after the law wording |

## Wave order
1. C01, C02, C04 (independent; run in id order — C01/C04 share `boards/SKILL.md`, C02/C03 share `pipeline-role-coord/SKILL.md`, so same-file chunks never run concurrently; the pipeline runs one chunk at a time anyway)
2. C03, C06 (independent of each other; C03 depends on C02, C06 depends on C04 — both deps land in wave 1)
3. C05

Chunk-id note: C06 joins after the approval round (owner re-ruling Q2); ids stay stable for the references already recorded in DECISIONS — wave order governs execution, not id numbering.

## Risks / assumptions
- EXPLORE line anchors are byte-current at main@75c82a35; dev/review anchor on SOURCE files (generated mirrors carry the same text at different offsets) and re-locate by section if the tree moved.
- The matcher law (`*` matches `/`) means a sloppier pattern (e.g. `HANDOFF*` without `.md`, or dropping the `.agents/plans/` prefix) would silently widen the grant — the cf-196 C02 boundary arm (non-named path ⇒ deny) is the belt and must be kept by C01's tests.
- The deployed `dev-boards` build (`:v162`) does NOT advertise `with_checklists` (measured in EXPLORE): the probe law (C04) governs BOTH build shapes, and the server-side lean default (C06) reaches the fleet only after merge ⇒ CI build ⇒ the Renovate/owner pin move out of `:v162`. Nothing may phrase the lean ask as unconditional-on-deployed-builds; the belt is probe-first + lean-when-advertised until the pins move.
- Item 6's coord-side rule cites `boards:252` (card URL form) and `pipeline-push-pr:68` (PR URL) — it must NOT restate their URL literals (drift-risk map §7.3).
- Adding `## Open questions` to `templates/PLAN.md` retro-affects no live ticket folder; resumed runs simply hand-write the section when needed. `tests/templates/` is an UNRELATED lane (coder chart templates) — the new plan-template pin lands in `tests/agent-narratives/surface.sh` (agent-test's call).
- The re-ruling is doctrine, not permission: no agent row changes in C03 (the `curl`/`credential fill` rows and the eight-row coord forge grant already cover every `-pr` end state); the boundary stays policy, exactly as the USER-OWNED section states it.
- The C06 default flip is behavior-visible only to callers that pass nothing; the repo's own consumers all pass explicitly (`block-fetch.ts` leans with a `board_id`-only fallback; probe-led claim reads pass `with_checklists: false` when advertised) and no repo consumer reads the preload's per-card checklist tree at claim/tick (C04's statement), so the flip's blast radius is: the D11 default-literal arm of `dependencies.sh`, the docstring/skill/README wording, and any suite arm assuming the eight-field default payload shape.

## Open questions — NONE REMAINING (owner batched round answered all five, 2026-12-12)
- **Q1 (item 5 / EXPLORE O2) — RESOLVED BY RE-RULING.** "Final Review APPROVED ⇒ push branch + open PR" WIDENS to EVERY `-pr` run. The 2026-12-11 release ("the three verbs the PR end state needs, and nothing wider") is superseded for create/update/comment on the run's OWN ticket PR; merge and every main-advance stay unconditionally human-owned; close and not-this-ticket PRs stay owner acts; the checked `Deployment` bit still gates the deploy-fixer spawn and the CI-green stage depth. Landed by C03 across all homes (DECISIONS D12).
- **Q2 (Additional #1 / EXPLORE O5) — RESOLVED: BOTH legs.** Doctrine (C04: probe mandatory + lean-ask non-skippable when advertised, consumed-fields statement) AND the server-side change (C06: `containers/wekan-mcp` `preload_board` flips to a server-side LEAN DEFAULT — `with_checklists: bool = False`, `true` an explicit opt-in; chosen over a parallel `lean` arg — single vocabulary, matches the hook leg and the skill docs). Fleet adoption stays the CI-mints-tags + Renovate/owner-pin lane (Out of scope); no hand-bumped calendar tags.
- **Q3 (item 2 grant shape / O3) — RESOLVED.** `.agents/plans/**/HANDOFF*.md` glob adopted (D2 stands).
- **Q4 (O1) — RESOLVED.** (a) ticket-folder destination law adopted (D3 stands); (b) owner: the AD-252/AD-253 transcriptions are NOT NEEDED ANYMORE — closed here, no follow-up card, FRICTION entry stands marked ignored.
- **Q5 (item 4 mechanism) — RESOLVED.** The shipped non-blocking channels reading adopted exactly as recommended (batched plan round; `-pr` PR check-box blocks; card-comment + self-select; live `question` only at sanctioned stops; `question` stays allowed everywhere). C02 stands as written.

## Commands placeholder note
Per item 3 (which this run applied to itself): the batched round resolved every input — the plan carries no `<PLACEHOLDER>` values and no open questions.
