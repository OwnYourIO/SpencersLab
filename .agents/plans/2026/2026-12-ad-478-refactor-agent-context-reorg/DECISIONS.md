# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- One plan per piece of work: this dated file is the plan of record for AD-478; chunk detail lives in `chunks/`, audit output in `AUDIT.md` (C01).
- Every rename chunk owns its test re-pins in the same commit set; a chunk that reddens a suite it did not re-pin is incomplete, not a follow-up.
- Content moves verbatim unless a chunk's acceptance criteria name a re-home; drift noticed during a move is friction, not a fix.

## Decisions
- 2026-12-23 plan: flat sibling skill names (`agents`, `agents-*`, `agents-role-*`, `boards-*`) over nested directories — alternatives rejected: nested `agents/<sub>/SKILL.md` (no repo precedent; discovery unproven, Scout 2 §5) and `references/`-only homes (load granularity and single-authority grep homes would be lost). Why: every load stays a `/skill` a test can pin.
- 2026-12-23 plan: `pipeline-conventions` → `agents` (parent: conventions verbatim + load-order index) — alternatives rejected: keeping a separate `agents-conventions` subskill (duplicates the parent) and folding all process skills into the parent (agents would load every role's process). Why: parent-first, subskill-on-demand is the card's shape.
- 2026-12-23 plan: standalone `role-*` are NOT baked into `agents` and keep their names — alternatives rejected: bake-in (forces pipeline conventions onto standalone `dev`/`planner`/`review`/`admin`) and rename to `agents-standalone-*` (churns `tests/standalone-agents` pins for no behaviour gain). Why: the two families never share an agent; the overlap assessment is recorded in C03 instead. Full assessment is Q2, open until the batched round.
- 2026-12-23 plan: cicd folds the four sources into `skills/cicd/references/` and deletes the entry points; wekan keeps its three named skills behind a new parent — alternatives rejected: symmetric fold for wekan (breaks the `wekan-mcp` schema homes dozens of suites pin) and symmetric keep for cicd (four overlapping loads, no single router). Why: cicd sources overlap on repo organization; wekan sources have distinct audiences and test pins.
- 2026-12-23 plan: the expectations home is `skills/cicd/references/expectations.md`, not a loadable skill — alternatives rejected: nested `skills/cicd/expectations/SKILL.md` (first nested precedent) and flat `cicd-expectations` (no trigger distinct from cicd work). Why: read-on-demand deep-dive, matching the `helm-chart-creation/references/` precedent; promotion later is a pure move. Q8, open.
- 2026-12-23 plan: `## Compaction & fresh-start` is a sanctioned exception in thinned bodies — alternatives rejected: deleting it from all 18 bodies (compaction hook contract would need re-homing into every role skill) and thinning only `## Skills` (flagged extra sections would survive). Why: Q9's best guess thins only the flagged extras; the hook contract stays verbatim.
- 2026-12-23 plan: `agent-explore` gets a new `agents-role-explore` subskill, superseding the pinned "no explore skill" design — alternatives rejected: keeping its inline contract in the body (the fattest remaining body section, 489 words). Why: the card's parent-plus-subskills shape covers every role; `tests/agent-explore` t6 is re-pinned in C03. Q12, open.
- 2026-12-23 plan: site facts live in `/home/coder/<PROJECT_NAME>-board.yaml` + the control card, read live-first, written (YAML only) at init/board update — alternatives rejected: a committed repo file (leaks one repo's facts into all repos) and skill literals (the 26 constants the card removes). Why: Q4's best guess; agents never write the control card's description.
- 2026-12-23 plan: `Human in the Loop` is `Deployment` only — the ruled LARGE test (4+ containers/charts/services) is not met (0), so `Planning` is not a stop. Alternatives rejected: defaulting `Planning` in for "large file count" (the test is blast radius, not chunk count). Why: Blank-defaults duty; recorded in `STATE.json` kickoff.
- 2026-12-23 plan: the global `~/.config/opencode/opencode.json` audit is read-only and its removal is an owner leg (C08) — alternatives rejected: editing or deleting it in-run (owner-gated, and the 39-server MCP fleet may be load-bearing), and correcting the `AGENTS.md` record from the same run (record corrections need the owner's answer to Q11). Why: the card's "audited BY THE USER, then removed (owner leg)".

## Batched-round answers (owner, 2026-12-23)

Answers recorded verbatim; the delta column names the plan's earlier
best guess and what the answer overrides. These answers supersede the
first-draft decisions above where they differ.

- Q1 — Answer: "Nested agents/<sub>/ — the pipeline-* family becomes a nested agents/ parent with subskills nested inside (agents/<sub>/SKILL.md). Discovery is now a HARD requirement: prove rulesync generate emits the nested tree and that OpenCode discovers nested skills; if discovery fails, design the smallest proven fallback and record it as a DECISION, do not silently revert to flat." — Delta: OVERRIDES the first-draft flat guess; adds the C02 discovery-proof gate before any rename.
- Q2 — Answer: "Leave role-* unchanged, document the overlap in C03." — Delta: confirms the first-draft guess.
- Q3 — Answer: "Parent + five flat boards-* subskills (pickup/kickoff/lifecycle/reconcile/intake)." — Delta: confirms the first-draft guess.
- Q4 — Answer: "The YAML is a POINTER ONLY: /home/coder/<PROJECT_NAME>-board.yaml points to the control card (card/board identifiers only) — no duplicated facts, no precedence cache, no conflict surface. Site facts live on the control card and are read live; the YAML only tells an agent which card holds them." — Delta: OVERRIDES the first-draft precedence-cache guess (live > YAML cache > control card); the YAML is now identifiers only and the control card is the sole fact store.
- Q5 — Answer: "All 26 spencerslab.com constants externalized (incl. models/push-pr), plugin defaults as last-resort fallback." — Delta: confirms the first-draft guess.
- Q6 — Answer: "Keep as subskills: skills/cicd is a parent with subskills for helm/container/renovate-changelog/dependency (do NOT fold into references/; the four sources become cicd subskills — decide their exact names/homes and prove discovery the same way as Q1)." — Delta: OVERRIDES the first-draft fold-into-references guess; cicd subskills are nested `skills/cicd/<source>/` (names decided as `cicd-<source>`, Q21) with the same discovery proof.
- Q7 — Answer: "Fold into skills/wekan/references/ — one wekan parent, mechanics as references; the three named entry points are removed (re-pin whatever pins them)." — Delta: OVERRIDES the first-draft keep-three-named-skills guess.
- Q8 — Answer: "skills/cicd/references/expectations.md." — Delta: confirms the first-draft guess.
- Q9 — Answer: "Keep ## Compaction & fresh-start as the sanctioned exception; thin only the flagged fat extras." — Delta: confirms the first-draft guess.
- Q10 — Answer: "Keep .opencode/agents and .opencode/commands expanded in PR diffs (explicit linguist-generated=false or equivalent, asserted by check-attr test); .opencode/skills stays generated, .agents/skills generated+vendored." — Delta: OVERRIDES the first-draft mark-all-.opencode guess; agents/commands get explicit `linguist-generated=false`.
- Q11 — Answer: "Audit-only for the global config: the run produces the audit artifact + owner-leg runbook; never edit ~/.config/opencode/opencode.json; do not correct the AGENTS.md record until the owner approves." — Delta: confirms the first-draft guess (now C14).
- Q12 — Answer: "Create agents-role-explore (nested agents/role-explore under the Q1 shape — reconcile the naming with Q1), re-pin the t6 test that pinned its absence." — Delta: confirms creation, reconciles the name to the nested `agents/role-explore/` home.
- Q13 — Answer: "Absorb the unplaceables into scope as real chunks: (a) card-runner plugin defaults (BOARD_DEFAULTS/FORGE_DEFAULTS host externalization), (b) .opencode/opencode.jsonc host entries, (c) AGENTS.md prose carrying site facts, (d) third-party ci-cd skill (read-only — decide what "absorb" can legally mean for a vendored skill), (e) the global opencode skill (machine-global — decide what is in scope without editing machine-global files). Each must get a concrete, bounded outcome, not a shrug." — Delta: OVERRIDES the first-draft leave-and-raise guess; adds C09–C13 (plugin defaults, opencode.jsonc inventory, overview de-hosting, ci-cd supersession, global-opencode dependency record).

## Batched-round answers, second round (owner, 2026-12-23)

Answers recorded verbatim; the delta column names the rework's earlier
best guess and what the answer overrides. These answers supersede the
rework's guesses where they differ; Q23 is recorded UNDECIDED.

- Q14 — Answer: "Structured YAML block (fenced site-facts block in the control-card description; prose never parsed)." — Delta: confirms the rework guess; C05's site-facts contract uses a structured `site-facts:` block only.
- Q15 — Answer: "Agent writes the pointer (identifiers-only /home/coder/<PROJECT>-board.yaml); owner alone writes facts on the card." — Delta: confirms the rework guess; C05's read law writes the pointer (identifiers only) and never writes facts.
- Q16 — Answer: "Null defaults + fail-open report after C09." — Delta: confirms the rework guess; C09 drops host literals to `null` defaults with the existing fail-open report.
- Q17 — Answer: "${ENV} interpolation for .opencode/opencode.jsonc hosts (OVERRIDES the guess — C10 must design the env-interpolation shape, what supplies the values, and what breaks if unset; record the delta)." — Delta: OVERRIDES the rework guess (keep literals behind an inventory pin); C10 now converts every host to `{env:VAR}` (the file's existing `GPU_AI_API_KEY` form), probes unset/default semantics first, names the supplier (workspace env, owner leg), and states the unset contract. No inventory-pin fallback remains.
- Q18 — Answer: "Leave third-party ci-cd fetched; supersede by MUST-load order." — Delta: confirms the rework guess; C12 supersedes by load order with a hash pin, no lockfile change.
- Q19 — Answer: "Document only for the global opencode skill dependency; no vendoring." — Delta: confirms the rework guess; C13 is a dependency record + degrade only.
- Q20 — Answer: "Prefixed unique names at nested paths." — Delta: confirms the rework guess; frontmatter `name:` is `agents-<sub>` / `agents-role-<role>` / `cicd-<source>` at nested paths.
- Q21 — Answer: "Source-stem prefixed cicd subskill names." — Delta: confirms the rework guess; `cicd-helm-chart-creation`, `cicd-container-creation`, `cicd-renovate-changelog`, `cicd-dependency-management`.
- Q22 — Answer: "Mirror source trees for skills/wekan (OVERRIDES the guess — preserve each source's internal layout under wekan/)." — Delta: OVERRIDES the rework flatten guess (one file per source under `references/*.md`, scripts under `skills/wekan/scripts/`); C07 mirrors each source tree under `skills/wekan/<source>/` preserving its internal `references/` and `scripts/` layout, with the mirrored `SKILL.md` demoted to a reference document (frontmatter dropped) so the three top-level entry points are still removed (Q7's shape, mirrored layout).
- Q23 — Answer: "Not sure what's being asked here?" — Delta: UNDECIDED. Best guess taken (and executed): the nested `agents` parent holds only the former `pipeline-conventions` content + a load-order index; the standalone `role-*` overlap assessment stays in `DECISIONS.md` (written in C04) with a one-line pointer in the parent. The question is restated in plain language in the plan's Open questions section (what the parent would contain, what changes either way) so the owner can overturn it later via the PR/Friction blocks; the run does not block on it.

- 2026-12-23 dev(C02): nested-skill discovery proof — FALLBACK DECISION (leg 1 FAILED, leg 2 passed; evidence verbatim in `DISCOVERY-PROOF.md`). Leg 1 (rulesync-generated `agents/<sub>/`): rulesync 37.0.0 emits only top-level skill directories — with no parent `.rulesync/skills/agents/SKILL.md`, `rulesync generate` exits 1 ("SKILL.md not found in …/.rulesync/skills/agents"); with a throwaway parent present it writes only the parent and silently drops the nested `agents/probe/SKILL.md` (no nested-skill option exists in the CLI/docs). Leg 2 (hand-written `skills/cicd/<sub>/`): PASSED — OpenCode announced `cicd-probe` in its catalog and a `skill` load returned the marker sentence verbatim. Fallback, smallest proven: PER-TREE — `agents` goes FLAT sibling skills (`agents` parent + top-level `agents-<sub>` / `agents-role-<role>` under `.rulesync/skills/`, prefixed names preserved per Q20, generated normally by rulesync); `cicd` STAYS NESTED (`skills/cicd/<sub>/`, hand-written discovery proven). Alternatives rejected: nested parent with flat subskills (a subdir under a generated skill dir is dropped, so it cannot hold generated subskills); nested directory + top-level shim (adds indirection for an unproven OpenCode nested discovery of the generated tree — hand-placing the probe under `.opencode/skills/agents/probe/` produced no catalog announcement). C03/C06 execute this shape; never a silent flat revert — the cicd tree keeps its nested form on proof.
- 2026-12-23 coord: C02 fallback ADOPTED after review APPROVED. Execution shape for the rest of the run: `agents` = flat top-level siblings (`agents`, `agents-<sub>`, `agents-role-<role>`); `cicd` = nested `skills/cicd/<sub>/`. C03/C04 re-pin `tests/agents-rename` + `tests/agents-role-rename` from the nested paths to flat siblings; C06 re-checks discovery by frontmatter name (`/cicd-<source>`), not catalog leaf-dir id.

- 2026-12-23 coord: cicd shape is FLAT siblings — `skills/cicd/` (parent) + top-level `skills/cicd-<source>/` (frontmatter names `cicd-<source>`), superseding the nested `skills/cicd/<sub>/` shape (Q6/Q21). Why: C06 Review 1 reproduced that the parent shadows the nested subskills in the runtime catalog — all four `/cicd-<source>` loads fail with the parent present; the flat shape re-proved all five loads in a fresh session (C06 fix round `a8309b1`, Review 2 APPROVED). The nested discovery C02 leg 2 proved leaf-id loads only; frontmatter-name loads require the flat homes. Alternatives rejected: keeping nested and ruling un-loadable MUST-loads acceptable (rejected — the MUST-load lines are the load contract).

- 2026-12-23 coord (owner instruction): C10 (`{env:}` host interpolation in `.opencode/opencode.jsonc`) is DEFERRED until after this run's PR merges. The first C10 attempt broke the session config with unset env vars; the relaunched session was halted before any edit (verified: worktree clean, literal URLs intact). Variable naming is now `GPU_AI_...` for ALL of them (owner: "they should be called GPU_AI_... for all of them"), supplier = Coder templates. Re-dispatch C10 after merge, on the merged tree, with the probe-first shape in chunks/C10.md. C11 proceeds citing the planned `GPU_AI_*` names only.

- 2026-12-24 coord (owner batched round, discovery rework): Q26 (dep-coord boards load-set) — owner: "Don't worry about this actually, have those changes coming in another branch." D02 does NOT carve out or add subskills; the dep-coord/boards-parent load-set divergence is owned by that other branch. Q27 (cicd/wekan hidden?) — owner confirmed keep auto-selectable (pairing rule + conditional pins, D03/D04).

## Deferred
- Whether `tests/` suite directory names (`pipeline-models/`, etc.) should be renamed with their skills — each rename chunk records the choice; names are not load-bearing.
- Whether `skills/cicd/references/expectations.md` should ever promote to a loadable skill (Q8's answer fixes its home as a reference file; promotion would be a follow-up card, not this run).
- Q23's undecided parent-scope choice, if overturned on the PR/Friction blocks: moving the `role-*` overlap summary into or out of `agents/SKILL.md` is a one-section move, not a re-plan.
- 2026-12-23 dev(C04): role-skill rename to flat `agents-role-<role>` siblings (coord-adopted C02 fallback, superseding the nested `agents/role-*` shape in the chunk text) and the `role-*` bake-in assessment. The nine `pipeline-role-*` skills became `.rulesync/skills/agents-role-<role>/` with frontmatter `name: agents-role-<role>` (Q20 prefixed names, flat discovery proven in C02 leg 2 / C03); `agents-role-explore` was created from `agent-explore`'s `## Role: read-only scout` contract moved verbatim, leaving a one-paragraph pointer. The firewall now covers all 18 sources against the ten-role roster: each source denies every `agents-role-*` except its own (coords hold `agents-role-coord` alone, `agent-dep-mgr` holds `agents-role-dependency` alone, `agent-explore` holds `agents-role-explore` alone), and contract-less sources (`agent-board`, `agent-card-reconcile`, standalone `admin`/`dev`/`planner`/`review`) deny all ten. Bake-in assessment (Q2: leave `role-*` unchanged, document the overlap): the parallel pairs overlap in topic only, not in contract — `agents-role-dev` (37 lines, chunk-scoped, formerly `pipeline-role-dev`) vs `role-dev` (130 lines, one-session), `agents-role-plan` (93, formerly `pipeline-role-plan`) vs `role-planner` (151), `agents-role-review` (45, formerly `pipeline-role-review`) vs `role-review` (135); `role-admin` has no pipeline counterpart (no pipeline `agents-role-admin`, and it defers to `role-dev`). The families never share an agent: pipeline agents load `agents` plus their own `agents-role-*`, standalone agents load only their `role-*` plus domain skills. Baking `role-*` into `agents` would force pipeline conventions (plan folders, chunk/RESULT handoffs, committers' laws) onto standalone `dev`/`planner`/`review`/`admin`, which run no pipeline and are user-supervised in one session; renaming them to `agents-standalone-*` would churn `tests/standalone-agents` pins for no behaviour gain. Alternatives rejected: bake-in and rename. Why: one home per family, names unchanged, overlap recorded here (and a short `## Standalone role-*` pointer in `agents/SKILL.md`).

- 2026-12-23 dev(C12): removing `ci-cd` from the upstream fetch is an owner decision (Q18, owner-confirmed 2026-12-23, second round: leave it fetched; supersede by MUST-load order). Alternatives rejected: editing/deleting the vendored `.agents/skills/ci-cd/` tree or changing its `skills-lock.json` entry in-run (read-only provenance; the hash pin exists to prove byte-unchanged). Why: govern by load order — `skills/cicd` + the relevant `cicd-<source>` subskill first for SpencersLab repo work, `ci-cd` only for generic CI/CD design outside this repo's conventions; any fetch removal needs a fresh owner ruling.

## Fusion adoption (owner, 2026-12-24)

- 2026-12-24 plan (fusion replan): adopt the owner-approved fusion plan
  (`2026-12-23-refactor-ad-478-refactor-agent-context-reorg-fusion.md`,
  approval "Approve (incl. P5)", 2026-12-24) into the plan of record.
  The base run's 13 done chunks (C01–C09, C11–C14) stay done; C10 stays
  deferred post-merge. Only the fusion deltas F01–F04 are executed:
  F01 site-facts `control.yaml` + ID-based discovery + Inbox prose,
  F02 record line + stale-prose fixes, F03 governance artifacts
  (probe cross-ref + UNPLACED audit + rewritten `cicd-placement-law`),
  F04 loop-governance record + final parity sweep + review-full.
  Wave order F01 → F02 → F03 → F04 (waves 8–11); dependencies F02 on
  F01, F03 on F01, F04 on F01–F03. No base chunk is re-opened.
  Alternatives rejected (per fusion plan): AD-479 firewall dissolution
  and Q4 test removals; AD-480 value-YAML site-facts, ops-file move,
  orientation-only shape, and verbatim `cicd-placement-law`.
- 2026-12-24 plan (fusion replan, site-facts ruling LOCKED): keep the
  control-card-sole-store design (Q4 "no duplicated facts" stands).
  One shared `/home/coder/control.yaml` with a `controls` list of
  `{project, board_id, control_card_id}` (identifiers only); selection
  by repo identity; ID-based discovery via `get_card_details` (no
  list/swimlane id needed, no title discovery; absent file/entry/ID =
  stop-and-report). The control card lives in Inbox, with Inbox moved
  to the In Process swimlane far-left — board-structure owner legs;
  agents fix only the skill prose/schema/citers. Owner writes the
  `site-facts:` block, `control.yaml`, and plugin `baseUrls`; agents
  fix ID-based discovery, the `control.yaml` schema/citers, and
  Inbox-location prose. No value-YAML port. Alternatives rejected:
  AD-480's value-YAML fact store (duplicated facts, precedence surface)
  and title-based control-card discovery (misses the existing card
  `fyNzWeZWtvq4MaXXt`, whose title is not the discovered string).

## Discovery rework (owner directive 2026-12-24)

- 2026-12-24 plan (discovery rework): centralize the split-out
  skills — `agents` and `boards`, and the same for `cicd` and
  `wekan` — into parent skills with a MAP in `SKILL.md`, plus a
  mechanism to force loading of subpages/references. Research
  (`RESEARCH.md` §5, R-Review) established that no OpenCode
  mechanism forces a sub-skill or `references/` load: loading is
  one `skill` call by exact ID, supporting-file contents never
  auto-load, frontmatter controls advertisement only
  (`autoinvoke`/`disable-model-invocation`), and permission
  `ask`/`deny` can block or friction a load, never require one.
  The only enforcement that reaches an agent is the `## Skills`
  MUST-load list in the agent's system prompt, plus gated
  read-before steps inside the owning skill and review-detectable
  attestation. Design: keep the flat prefixed-sibling homes
  (placement law; C02/C06 proof), turn each parent into a uniform
  MAP — trigger/path/stage → exact load ID (or exact read path) →
  gate → reference file → proof — and enforce from agent bodies,
  not from the parent alone. D01–D04, one chunk per family, after
  F04 (waves 12–15); C01–C09/C11–C14 and F01–F04 stay done, C10
  stays deferred post-merge. Each chunk pins MAP ↔ agent-body
  agreement with a surface test. Alternatives rejected: nested
  `parent/child` skills (structurally impossible — a directory
  containing `SKILL.md` is one skill), frontmatter force-load
  flags (none exists), `@skill` force-load links (burn context
  before need), and a plugin that calls the `skill` tool (still
  model compliance, unproven, separate mechanism).
- 2026-12-24 plan (discovery rework, Q26 dep-coord carve-out):
  best guess — carve `agent-dep-coord` out explicitly in the
  `boards` MAP (`boards` + `boards-reconcile` only;
  `pickup`/`kickoff`/`lifecycle` NOT loaded), do not add the
  three subskills to its body list. Why: AD-416 already carves
  the dep lane out of claim-time `preload_board` (it reads its
  own card once via `get_card_details`), dep work routes to
  `agent-dep-mgr`, and its tracking values arrive
  reconciler-stamped. Adding three large subskills would bloat
  the lane for doctrine it does not walk. What changes if the
  owner overturns: only the body list, the MAP row, and the
  surface-test allowlist — no doctrine moves. Recorded as an
  Open question with best guess; no question asked
  (no-questions rule).
- 2026-12-24 plan (discovery rework, Q27 cicd/wekan hidden?):
  best guess — keep `cicd` and `wekan` auto-selectable, unlike
  the hidden `agents`/`boards`. Why: the pairing rule (D03) and
  path-conditional MUST-loads, plus gated exact read paths
  (D04), compensate inside pipeline agents while preserving
  description-driven discovery for non-pipeline callers; hiding
  them would break every caller whose body does not pin them.
  What changes if the owner overturns: only two frontmatter
  flags per parent and the tests pinning their
  presence/absence. Recorded as an Open question with best
  guess; no question asked (no-questions rule).
