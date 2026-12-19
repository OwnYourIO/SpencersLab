# PLAN: agent-dep-mgr fine tune: rename, PR-CI test posture, research-HITL notes, branch discipline
feature: 2026/2026-12-ad-309-chore-dep-mgr-fine-tune

## Goal

Rename `agent-dependency-manager` → `agent-dep-mgr` across every live surface, correct the
Human-in-the-Loop roster doctrine (item 8: the live cards carry the 11-name mirror; define a
pruned stop-set that INCLUDES Research), and land the dep-mgr role doctrine edits (items 4–7:
Research-stop behavior, research-findings sharing, branch discipline with the renovate.json
exception, update-recommendation close-out) plus the dep-mgr test-agent PR-CI posture change
(item 3, research-dependent).

## Out of scope

- Dated-history surfaces keep the old name verbatim: `.agents/plans/**` past folders,
  `.agents/notes/**`, QUESTIONS.md (coord re-statuses the superseded intake entry).
- Any live board mutation — the corrected roster's checklist-artifact change is recorded as an
  owner-applied follow-up, never agent-executed.
- The loop task's OpenChamber fingerprint re-approval and model placeholder — owner-owned legs.
- Merging/pushing anything: this is a `-pr` run; branch push rides the run's PR, merge is human.

## Commands

- rename grep: `grep -rn 'agent-dependency-manager' .rulesync .opencode tests scripts .agents/loops renovate.json skills .forgejo AGENTS.md` => zero hits
  (dated-history paths excluded by design)
- rulesync: `rulesync generate && rulesync generate && rulesync generate --check` => second run no-op, check green
- pinned suites (per-directory, `export PATH=$HOME/.local/bin:$PATH`): `bash tests/agent-perms/surface.sh`,
  `bash tests/agent-dependency-manager/surface.sh` (C01 renames the dir), `bash tests/cf178-loops/surface.sh`,
  `bash tests/agent-narratives/surface.sh`, `bash tests/ad-298/surface.sh`,
  `bash tests/agent-board-coord/rulesync-surface.sh`, `bash tests/cf178-vocabulary/surface.sh`,
  `bash tests/ad296-final/surface.sh`, `bash tests/cf194/surface.sh`, `bash tests/wekan-mcp/board-context.sh`
- engine syntax: `python3 -c "import importlib.util; s=importlib.util.spec_from_file_location('p','scripts/provision-board.py'); m=importlib.util.module_from_spec(s); s.loader.exec_module(m)"`
- quality gate: `npx aislop ci --changes` (CI parity; every touched file clears the floor)
- C04b plugin gates (C04b only): the `plugin-lanes-ts` law — pinned tsc (never bare
  `npx tsc`) + `node --test` per the suite under `tests/opencode/`

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Rename agent-dependency-manager → agent-dep-mgr (all surfaces, one commit) | M | 1 | [] | — |
| C02 | Corrected HITL stop-set roster (item 8 + item 2 concretization + item 4) | L | 2 | [C01] | every text C02 writes names the NEW agent; boards skill is renamed in C01 |
| C03 | dep-mgr role doctrine: research-sharing, branch discipline, close-out (items 5/6/7) | M | 2 | [C01] | same reason — pipeline-role-dependency is renamed in C01 |
| C04 | dep-mgr test-agent PR-CI posture (item 3) | M | 3 | [C01] | text lands on renamed files |
| C04b | agent-dep-mgr posture plugin (context-hook injection) | M | 3 | [C01] | the plugin's agent key is `agent-dep-mgr` — it must not land before the rename commit |

C02 and C03 are independent of each other (disjoint files), run in id order. C04 and C04b are
independent of each other (skills text vs plugin) but both wait on C01. The research round
LANDED (`RESEARCH.md`, 2026-12-18): the "never writes tests" half is already host-enforced on
the dep lane (the agent's deny rows on all three test-path subtrees), the positive duty is
contract text (C04), and an optional agent-keyed `ctx.session.hook("context")` plugin gives
deterministic delivery (C04b — added per the research's rank-2 recommendation).

## Wave order

1. C01
2. C02, C03 (independent; id order)
3. C04, C04b (independent; id order)

## Risks / assumptions

- The rename moves byte-pinned test pins (tests/agent-perms A16 census = 19 permission-bearing
  sources — unchanged by a rename; the roster lines and `stem ==` checks DO name the agent) —
  every copy must move in ONE commit per the agents-sync law.
- The loop file `.agents/loops/renovate-followup.md` is fingerprint-protected: editing the
  `agent:` line rotates the task's loopFingerprint (owner-ruled: edit NOW, Q3). The task ships
  `enabled: false` with the Q11 PLACEHOLDER model, so nothing live loses approval; the
  consequence is RECORDED for owner re-approval (DECISIONS).
- `list_repo_pull_requests` has NO `head` parameter (RESEARCH.md contradiction) — every text
  that speaks of the create-or-update deciding read spells it "list open PRs and filter by
  head ref", never "list by head".
- C04b's plugin must capability-gate every seam and never throw (the shipped plugins' pattern),
  load `plugin-lanes-ts` + `typescript-strict`, and key on `agent-dep-mgr` — it must not land
  before the rename commit (wave order enforces).
- No new permission grants anywhere in C04/C04b: the dep lane already carries the `readonly*`
  allow and the test-path denies (RESEARCH.md §2/§4).

## Open questions

None — all seven joined the batched round and came back resolved (QUESTIONS.md, 2026-12-18):
Q1 roster = `Research`/`Planning`/`Final Review`/`Deployment`; Q2 new artifact
`board-rules-v12.99-hitl-corrected.json`, hitl-trim stays history, owner applies; Q3 loop file
edited now in C01, fingerprint rotation recorded; Q4 contract text now + the research round's
rank-2 plugin added as C04b (the rank-4 permission-evaluate hard block stays a follow-up —
owner's call, not this ticket); Q5 close-out = comment → worktree removal → session
self-archive, branch/PR never touched; Q6 renovate.json config edits ARE allowed on the
renovate branch WHEN ASKED (owner's answer, superseding the run's best guess), ask-if-unclear
stays; Q7 dated history keeps the old name, grep validation carries the exclusion list.