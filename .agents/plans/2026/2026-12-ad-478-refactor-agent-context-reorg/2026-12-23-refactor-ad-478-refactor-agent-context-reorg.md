# PLAN: Audit and reorganize agent context — agents, boards, cicd/wekan consolidation

feature: 2026/2026-12-ad-478-refactor-agent-context-reorg
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Audit first, then reorganize agent context into the owner-ruled shape
(batched round, 2026-12-23 — recorded verbatim in `DECISIONS.md`):
agents as frontmatter/permissions + ~1-paragraph body + skill list;
`pipeline-*` becomes a **nested** `agents/` parent with subskills nested
inside (`agents/<sub>/SKILL.md`, frontmatter names `agents-*` /
`agents-role-*`), with nested discovery proven as a hard gate before any
rename ships; `boards` splits into a generic parent + five flat
`boards-*` subskills, with site facts living only on the control card and
`/home/coder/<PROJECT_NAME>-board.yaml` reduced to a pointer (identifiers
only); `skills/cicd` becomes a parent with four nested subskills
(helm/container/renovate-changelog/dependency) and
`references/expectations.md`; `skills/wekan` folds the three wekan
sources into `references/`; the `.gitattributes` targets reconcile with
`.opencode/agents` + `.opencode/commands` kept expanded; the global
config is audited read-only for the owner; and the five Q13 items
(plugin defaults, `opencode.jsonc`, `AGENTS.md` prose, third-party
`ci-cd`, global `opencode` skill) are absorbed as real chunks with
bounded outcomes. Every chunk lands mergeable: `rulesync generate --check`
green, suites that pin moved surfaces re-pinned in the same chunk, no
generated surface hand-edited.

## Out of scope

- Editing `~/.config/opencode/opencode.json` (or any `~/.config/` file) —
  read-only audit in C14, removal is an owner leg. No chart, service,
  container, ApplicationSet or proxy change (0 containers/charts/services
  by the LARGE test — see Risks).
- Hand-editing generated surfaces (`.opencode/**`, `AGENTS.md`,
  `.agents/skills/**`) or changing the third-party skills in
  `.agents/skills/` (read-only, `skills-lock.json`-tracked — C12 absorbs
  `ci-cd` by supersession only, never by edit); editing machine-global
  files for the global `opencode` skill (C13 absorbs it by audit +
  dependency record only).
- Board-structure changes on the live WeKan board (lists/labels/checklists/
  rules stay human-owned); `scripts/provision-board.py` title constants
  and option-id mints stay.
- Behaviour changes to the pipeline, the reconciler or the Forgejo lanes:
  this is a context reorganization. Content moves verbatim unless a
  chunk's acceptance criteria explicitly say a section was
  process-vs-mechanics re-homed. Anything that fits no home is RAISED in
  the audit (C01) and the Open questions — never guessed into a home.

## Commands

Global gates every chunk must leave green (run from the repo root):

- regenerate: `rulesync generate` — then a second run must be a no-op
  (`git status --porcelain` empty after the second run); `rulesync generate --check`.
- nested-discovery proof (C02, then re-run at C03/C06 close-out):
  `rulesync generate` emits `.opencode/skills/agents/<sub>/SKILL.md` for
  every subskill, and an OpenCode session lists/loads the nested skills
  by their frontmatter `name:` (evidence recorded in
  `DISCOVERY-PROOF.md` — generation alone is not discovery).
- rename census: `grep -rn 'pipeline-\(conventions\|role-\|kickoff\|models\|gates\|push-pr\|model-map\)' .rulesync .opencode/skills .opencode/agents .opencode/commands tests --include='*.md' --include='*.sh' --include='*.ts' | grep -v '2026-12-23-refactor'` (must be empty from C04 on; historical prose in `tests/` re-pins and `DECISIONS.md` are the only sanctioned residue, named per chunk).
- host census: `grep -rn 'spencerslab\.com\|scifi\.farm' .rulesync/skills/boards* .rulesync/skills/agents* skills/cicd skills/wekan* .opencode/plugin/card-runner .opencode/opencode.jsonc` (must be empty from C05/C09/C10 on, per chunk, except the required-vars comment in C10; the dated records in `.rulesync/rules/overview.md` are residue only — see C11).
- gitattributes: `git check-attr linguist-generated linguist-vendored -- .opencode/skills/boards/SKILL.md .opencode/agents/agent-dev.md .opencode/commands/pipeline.md .agents/skills/ci-cd/SKILL.md skills/cicd/SKILL.md .rulesync/skills/boards/SKILL.md` + `git status --porcelain` after a fresh `git checkout -- .gitattributes` (no renormalization).
- test suites (bash, from repo root, per chunk — full affected set in the chunk's Tests):
  `bash tests/agent-perms/surface.sh`, `bash tests/agent-narratives/surface.sh`,
  `bash tests/standalone-agents/surface.sh`, `bash tests/agent-board-coord/surface.sh`,
  `bash tests/agent-board-coord/gate.sh`, `bash tests/agent-deploy/surface.sh`,
  `bash tests/agent-dep-mgr/surface.sh`, `bash tests/agent-explore/surface.sh`,
  `bash tests/pipeline-models/surface.sh`, `bash tests/pipeline-push-pr/surface.sh`,
  `bash tests/pipeline-gates/validation-fix.sh`, `bash tests/wekan-mcp/*.sh`,
  `bash tests/wekan-board-provision/*.sh`, `bash tests/opencode/*.test.ts` via the
  repo's existing TypeScript gate (see `plugin-lanes-ts`).
- `npx aislop` on every file a chunk touches (repo quality gate; see AGENTS.md).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Audit inventory, mapping tables, test baseline | M | 1 | [] | every later chunk consumes its classification tables and baseline-red list |
| C02 | Nested-skill discovery proof: `agents/<sub>/` + `cicd/<sub>/` | M | 2 | [C01] | hard gate: renames ship only on proven nested generation + OpenCode discovery |
| C03 | Rename process skills `pipeline-*` → nested `agents/<sub>/` | L | 3 | [C02] | the parent + process homes the role rename and boards split cite |
| C04 | Rename role skills `pipeline-role-*` → nested `agents/role-*`; role-* bake-in assessment | L | 4 | [C03] | firewall deny rows and `agents` parent index must exist before the role rename |
| C05 | Split `boards` into generic parent + `boards-*` subskills; site facts → control card + pointer YAML | L | 5 | [C03, C04] | boards cites `agents-*`/`agents-role-*` names; pointer contract is its input |
| C06 | `skills/cicd` parent + four nested subskills + expectations | L | 5 | [C02, C04] | nested shape proven in C02; process sections re-home into `agents/role-*` |
| C07 | Fold wekan sources into `skills/wekan/` (mirrored source trees) | L | 5 | [C01] | mechanics-only fold preserving each source's layout; re-pins its own test pins; independent of the agents renames |
| C08 | Thin the flagged agent bodies to frontmatter + paragraph + skill list | M | 6 | [C03, C04, C05, C06, C07] | body content moves into the settled subskill homes, never into a new home |
| C09 | Q13(a): `card-runner` plugin defaults externalization | M | 5 | [C01] | plugin `BOARD_DEFAULTS`/`FORGE_DEFAULTS` hosts leave the code; TS gate is its own |
| C10 | Q13(b): `.opencode/opencode.jsonc` `{env:}` host interpolation | M | 5 | [C01] | hosts move to `{env:VAR}` values supplied by the workspace env; unset behaviour is probed first, never assumed |
| C11 | Q13(c): `AGENTS.md` (`overview.md`) site-fact de-hosting | M | 6 | [C05, C10] | prose cites the control-card pointer + C10 `{env:}` var names instead of restating hosts |
| C12 | Q13(d): third-party `ci-cd` supersession (read-only, no edit) | S | 6 | [C06] | cicd subskills must exist to supersede the vendored skill by load order |
| C13 | Q13(e): global `opencode` skill audit + dependency record | S | 5 | [C01, C03] | machine-global — read-only audit, repo-side record only; the `agents` parent it cites is created in C03 |
| C14 | `.gitattributes` four-target reconciliation + global-config audit + owner-leg runbook | M | 7 | [C01, C06, C07, C13] | visibility targets judged against the final `skills/` tree; audit needs C01's inventory |
| F01 | Site-facts: `control.yaml` + ID-based discovery + Inbox prose | L | 8 | [] | fusion delta (owner-approved 2026-12-24); control-card-sole-store design locked — identifiers only, selection by repo identity, `get_card_details` by ID, absent = stop-and-report |
| F02 | Record line + stale-prose fixes | S | 9 | [F01] | fusion delta P1; both touch `overview.md` — one writer at a time, after F01 |
| F03 | Governance artifacts: probe cross-ref + UNPLACED audit + placement-law | M | 10 | [F01] | fusion deltas P3–P5; rewritten placement-law sanctions the flat renamed-sibling base shape |
| F04 | Loop-governance record + final parity sweep + review-full | M | 11 | [F01, F02, F03] | closes the fusion run; `renovate-followup.md` loopFingerprint rotation recorded as an owner re-approval leg, no loop edit |
| D01 | `agents` parent as a role-keyed Discovery MAP + `references/opencode-global.md` gated row | M | 12 | [F04] | first MAP; its shape and agreement-test pattern are the template D02–D04 mirror; `agents` board-runs row must point at the D02 MAP, not duplicate boards doctrine |
| D02 | `boards` parent slimmed to MAP + generic laws + site-facts pointer contract; dep-coord carve-out resolved | L | 13 | [D01] | consumes D01's MAP pattern; resolves the dep-coord load-set divergence the D01 audit surfaces; D04's `/wekan` pointer gate is settled here |
| D03 | `cicd` five-column MAP + pairing rule + path-conditional MUST-loads in agent bodies | M | 14 | [D01] | uses D01's MAP/agreement-test pattern; agent-body edit discipline only — no rulesync-skill doctrine moves |
| D04 | `wekan` Router converted to exact read paths with gates; mirrored documents stay demoted | M | 15 | [D02] | the `/wekan` pointer gate and intake read-attestation home are settled in D02; re-promoting the mirrored documents would revert C07 |

## Wave order

1. C01
2. C02
3. C03
4. C04
5. C05, C06, C07, C09, C10, C13 (independent of each other; run in id order, one writer at a time)
6. C08, C11, C12
7. C14
8. F01 (fusion, owner-approved 2026-12-24)
9. F02
10. F03
11. F04
12. D01
13. D02
14. D03
15. D04

Fusion adoption (2026-12-24, owner-approved incl. P5): the base run's
13 done chunks (C01–C09, C11–C14) stay done and C10 stays deferred
post-merge; only the fusion deltas F01–F04 are executed, per
`2026-12-23-refactor-ad-478-refactor-agent-context-reorg-fusion.md`
and `FUSION-REPORT.md`. The site-facts ruling is LOCKED: keep the
control-card-sole-store design; one shared `/home/coder/control.yaml`
with a `controls` list of `{project, board_id, control_card_id}`
(identifiers only); selection by repo identity; ID-based discovery
via `get_card_details` (no list/swimlane id, no title discovery;
absent file/entry/ID = stop-and-report); the control card lives in
Inbox with Inbox moved to In Process far-left (owner legs — skill
prose only in F01). No value-YAML port. See `DECISIONS.md`.

Discovery rework (owner directive 2026-12-24): centralize the
split-out skills — `agents` and `boards` (and the same for `cicd` and
`wekan`) — into parent skills with a MAP in `SKILL.md` for agents to
discover, plus a mechanism to force loading of subpages/references.
`RESEARCH.md` §5 (R-Review, this replan's research basis) established
that no OpenCode mechanism forces a sub-skill or `references/` load:
loading is one `skill` call by exact ID, supporting-file contents
never auto-load, frontmatter controls advertisement only, and
permission `ask`/`deny` can block or friction a load, never require
one. The only enforcement that reaches an agent is the `## Skills`
MUST-load list in the agent's system prompt, plus gated read-before
steps inside the owning skill and review-detectable attestation.
The design therefore keeps the flat prefixed-sibling homes proven in
C02/C06 and turns each parent into a uniform MAP — trigger/path/stage
→ exact load ID (or exact read path) → gate → reference file → proof —
enforced from agent bodies, not from the parent alone. D01–D04, one
chunk per family, land after F04; C01–C09/C11–C14 and F01–F04 stay
done, C10 stays deferred post-merge. Each chunk pins, with a surface
test, that its parent MAP and the agent-body `## Skills` lists agree.
No chunk introduces nesting, a force-load flag, an `@skill` link, a
plugin, or a permission row as a load mechanism.

## Risks / assumptions

- **Discovery is the hard risk, not generation.** Rulesync may emit a
  nested tree that OpenCode never discovers (or vice versa). C02 proves
  both legs with evidence before C03/C06 move anything; if either leg
  fails, C02 records the smallest proven fallback as a DECISION and the
  rename chunks execute the fallback — never a silent revert to flat.
- **Test pins are the real work.** Dozens of `tests/**` suites hard-code
  `.rulesync/skills/pipeline-*/SKILL.md` and `.rulesync/skills/boards/SKILL.md`
  paths and grep needles (EXPLORE, verified). A rename that does not re-pin its
  suites in the same chunk reddens the tree. Each rename chunk therefore owns its
  re-pins, and C01 records the pre-existing reds so a chunk is never blamed for them.
- **Human in the Loop:** blank default. This work touches agent machinery only —
  0 containers/charts/services, so the ruled LARGE test (4+) is not met and
  `Planning` is NOT a stop; `Deployment` always is. Recorded here per the
  Blank-defaults duty.
- **Site facts have one home now.** The control card (owner-maintained,
  read live) is the only fact store; `/home/coder/<PROJECT_NAME>-board.yaml`
  is a pointer (board/control-card identifiers only). No cache, no
  precedence chain, no conflict surface (Q4). If the control card is
  unreadable, skills degrade to the `card-runner` plugin defaults as
  last-resort fallback and report — never a hard-coded host (Q5).
- **The global config may be load-bearing.** `~/.config/opencode/opencode.json`
  carries the 39-server regular MCP fleet (Scout 2 §4), not only the retired
  agents/`gpu-moe` provider. Removal is therefore an owner decision after the
  C14 audit, not a chunk deliverable; the run never edits it.
- **Name collisions are checked, not assumed.** `agents`, `boards`, `wekan`,
  `cicd` do not exist as skill names today (EXPLORE §2/§4); `cicd` must not
  collide with the third-party `ci-cd` skill in `.agents/skills/` (C12).

## Open questions

Q1–Q13 (first batched round) and Q14–Q22 (second batched round, both
2026-12-23) were answered and are recorded verbatim, with
guess-vs-answer deltas, in `DECISIONS.md`. Q23, Q24, Q25 and the
discovery-rework questions Q26–Q27 below stay open on best guesses —
the plan proceeds on each guess and the owner may overturn it later
via the PR/Friction blocks. `None` when the plan carries no open input.

- **Q24 (fusion `cicd-placement-law` home) — best guess taken, no
  question asked (fusion replan, no-questions rule).** The fusion plan
  left the rewritten `cicd-placement-law` home as
  `.rulesync/skills/cicd-placement-law/` (or `skills/`). Best guess:
  `.rulesync/skills/cicd-placement-law/SKILL.md`, generated twin via
  `rulesync generate`, loading by its bare leaf name — it is a
  contract skill like every other `.rulesync/skills/` member. If
  generation drops it, F03 moves it to `skills/` and records the
  deviation. What changes either way: only the load path and who owns
  the twin; the law text is identical.
- **Q25 (fusion UNPLACED follow-up cards) — best guess taken, no
  question asked.** F03 must land follow-up Inbox cards for UNPLACED
  prose, but board writes are not an agent-dev grant. Best guess:
  F03 records the audit and the exact card list in the ticket folder
  and hands it to the coordinator/board intake to land (parent_id +
  fixes edge); a chunk with flagged-but-unlanded items is not done
  until the list is handed, and never until the prose is dropped.
  What changes either way: only who presses "create" on the card.
- **Q23 (agents parent scope) — UNDECIDED, best guess taken.** In plain
  language: every pipeline agent loads one shared parent skill called
  `agents`. The question is what that parent file should contain. The
  best guess taken is: only (a) the shared pipeline conventions that
  every agent needs (plan-folder layout, read order, RESULT handoff,
  committers' laws) plus (b) a short load-order index saying which
  subskills to load next. The standalone `role-*` skills (the
  non-pipeline `dev`/`planner`/`review`/`admin` contracts) would be
  discussed only in `DECISIONS.md`, with a one-line pointer in the
  parent — NOT copied into it. What changes either way: if the
  overlap summary is instead put inside the parent, every pipeline
  agent loads a few extra paragraphs about standalone agents it will
  never use, and there are two places to keep the summary in sync;
  if it stays out (the guess), the parent stays lean and the summary
  lives in exactly one place (`DECISIONS.md`, written in C04). The
  owner answered "Not sure what's being asked here?" — so this is
  recorded as UNDECIDED, the guess above is what the chunks execute
  (C03/C04), and overturning it later only means moving one section
  into or out of `agents/SKILL.md`.
- **Q26 (dep-coord `boards-*` load-set carve-out) — best guess taken,
  no question asked (discovery rework, no-questions rule).** In plain
  language: the `boards` parent says every coord loads all five
  `boards-*` subskills, but `agent-dep-coord`'s body loads only
  `/boards` + `/boards-reconcile`. The question is whether to add
  `boards-pickup`/`boards-kickoff`/`boards-lifecycle` to its body
  list, or to carve the dep lane out explicitly in the MAP. Best
  guess: carve it out — D02's MAP carries a separate dep-coord row
  naming `/boards` + `/boards-reconcile` as its load set and
  `pickup`/`kickoff`/`lifecycle` as NOT loaded, with reasons (AD-416:
  no claim-time `preload_board`; it reads its own card once via
  `get_card_details`; dep work routes to `agent-dep-mgr`; its
  tracking values arrive reconciler-stamped). What changes either
  way: only the body list, the MAP row, and the surface test's
  carve-out allowlist — no doctrine moves, and adding the three
  subskills would bloat a lane that already has a scoped carve-out
  pattern. D02 overturns the guess only on evidence that dep-coord
  actually walks pickup/kickoff/lifecycle, and records the
  overturn in `DECISIONS.md`.
- **Q27 (`cicd`/`wekan` hidden like `agents`/`boards`?) — best guess
  taken, no question asked (discovery rework, no-questions rule).**
  In plain language: `agents` and `boards` are hidden from
  auto-selection (`autoinvoke: false`), so they load only when an
  agent body names them; `cicd` and `wekan` are still auto-selectable
  by description. The question is whether to hide them too. Best
  guess: keep them auto-selectable — D03/D04 compensate with the
  pairing rule, path-conditional MUST-loads and gated read paths,
  which keep description-driven discovery for non-pipeline callers
  while still forcing the pair/read in pipeline agents. What
  changes either way: only two frontmatter flags per parent and the
  surface tests that pin their absence/presence; hiding them would
  strengthen enforcement but break runtime discovery for any caller
  whose body does not pin them, and no chunk may add a force-load
  flag in either case (none exists).