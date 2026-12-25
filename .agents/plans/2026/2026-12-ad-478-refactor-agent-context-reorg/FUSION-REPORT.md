# FUSION-REPORT — agent-context reorg (AD-478 / AD-479 / AD-480)

Written by `agent-fuser`, 2026-12-24. Base confirmed by the owner: **AD-478 (PR 572)**.
Runs compared from git (merge-base `d16bead56`), live runtime state, and session records —
not from the runs' own claims. No run commissioned deep research (no `RESEARCH.md`);
all three used `agent-explore` scouts, so grounding is judged under planning.

## Run set

| PR | Branch | Card | Coord model | Dev model | Commits | Diff |
|----|--------|------|-------------|-----------|---------|------|
| 572 | `ad-478-refactor-agent-context-reorg` | AD-478 | `openrouter/meta/muse-glimmer-1.5` | `gpu-ai/Medium` | 36 | 297 files, +10316/−4520 |
| 570 | `ad-479-chore-agent-context-reorg` | AD-479 | `gpu-ai/Small` | `gpu-ai/Small` | 33 | 227 files, +5312/−6075 |
| 578 | `ad-480-refactor-agent-context-reorg` | AD-480 | `gpu-ai/Medium` | `gpu-ai/Small` (review-full Medium) | 8 (landed live during review) | ~53 files, +369/−515 + 8 new paths |

All three: final-review APPROVED, CI green (aislop + rulesync-drift), same goal.
AD-480 ran uncommitted-in-place on `main` (Kickoff unchecked); its step-8b deploy-fixer
committed C02–C08 + ticket folder and pushed mid-review (head `339be1a59`).

## Planning quality across runs

- **AD-478 (trust most):** 14 chunks / 7 waves, discovery as a hard gate before any rename.
  Two batched owner rounds (Q1–Q23) recorded verbatim with guess-vs-answer deltas. The C02
  per-tree fallback (agents flat, cicd nested) and the C06 parent-shadowing fix are exemplary
  adaptive planning. Nits: Q23 left UNDECIDED (owner "not sure what's being asked") and executed
  on a best guess; some plan Commands greps mis-specified.
- **AD-479:** 6 chunks / 4 waves, clean; all 9 questions owner-answered and folded; proper
  `QUESTIONS.md` ledger. But it seeded the firewall collapse and remove-failing test posture as
  owner confirmations rather than surfacing their cost.
- **AD-480:** 8 chunks / 4 waves with a spent probe gate (C01 blocked) and a full owner re-plan
  mid-run. Best grounding discipline: EXPLORE "Corrections to the prior audit (8 items)". Nits:
  `QUESTIONS.md` left an empty template; the `mindepth-2` flat check mis-specified (flat IS depth 2),
  adjudicated to `mindepth-3` in C08.

## Code differences between the branches

### Overlap (all three)
- An `agents` orientation/parent skill named `agents` (contents differ).
- `cicd` and `wekan` orientation parents in `skills/`.
- boards de-hosting: site tokens (`spencerslab.com|scifi.farm|AI-Dev`) driven to **zero**; facts
  relocated to a machine-local `/home/coder/SpencersLab-board.yaml` + control card.
- Agent-body thinning toward frontmatter + paragraph + skill list.
- An explore role contract (478 `agents-role-explore`, 480 `pipeline-role-explore`; 479 condensed into body).
- Global-config audit; all three observed the same drift — **caused by AD-479**, which executed the
  owner-signed cleanup (18-id fleet + dead `./skill/` removed). 478/480 audited the aftermath.
- Test re-pins for moved surfaces; `.gitattributes` attention; baseline-red discipline.

### Unique — AD-478 (base)
Full rename to flat `agents-*`/`boards-*`/`cicd-*` siblings; the only run that de-hosted
**AGENTS.md/overview.md** and **externalized card-runner plugin host defaults to null** (C09, TS gate
green). Superseded vendored `ci-cd` by MUST-load order (read-only, hash-pinned). Recorded the
machine-global `opencode` skill as a virtual/bundled dependency. Strongest artifacts: `AUDIT.md`
(30KB pin/host/baseline tables), `DISCOVERY-PROOF.md` (binary probe evidence), `GLOBAL-CONFIG-AUDIT.md`
(per-key KEEP/REMOVE/OWNER-DECIDE), `OWNER-LEGS.md` (4-step runbook). 14 new test suites.
**Port in:** keep all (it is the base). **Fix:** stale transitional prose (below).

### Unique — AD-479
Only run that **executed** the machine-global cleanup (owner-signed, recorded in AGENTS.md). Deepest
consolidation: 25→7 rulesync skills, 9→4 `skills/`, net-negative diff. Folded standalone `role-*` into
marked subskill sections, retired the family. Owner-ruled loop-cite edit (Q7). **Port in:** the AGENTS.md
AD-479 cleanup record line (edit already live — no re-execution), questions-ledger discipline.
**Drop:** firewall dissolution, Q4 test deletions, file-form subskills, shallow boards split.

### Unique — AD-480
Only run that **probe-gated** the architecture: C01 measured nested parent/child discovery does not exist
(rulesync depth-1 only; OpenCode catalog depth-1 only; `skill://parent/child` serves children only as
supporting files), stopped per the card ruling, owner ruled **"Flat, defer nesting."** Codified
`cicd-placement-law`. Byte-preserved `wekan-mcp-ops.md` dedup (cmp-verified) + re-pinned all 6 consumers.
Resolved tests-deny friction **structurally** (owner-accepted 9-row permission bridge + follow-up removal
card). Never deleted/invented UNPLACED homes — landed follow-up cards. Lowest churn, firewall intact.
**Port in:** probe record (cross-ref), ops dedup, UNPLACED follow-up discipline, FAIL-LOUD board-config
elements. **Adapt/drop:** `cicd-placement-law` (its "originals stay, no renaming" law contradicts the
478 base shape — do not port verbatim).

## Research differences
Omitted — no run produced `RESEARCH.md`. EXPLORE grounding compared under planning above.

## Friction differences
- **Shared:** `tests/**` + `.agents/plans/` denies blocking dev sessions; global-config drift; baseline reds.
- **AD-478:** resolved denies with shell heredoc / python fallbacks repeatedly; one bulk re-pin
  "initially corrupted the OLD list… fixed by hand." Left `open`, never structurally fixed.
- **AD-479:** routed test sweeps to the test session; **two Small-tier backend crashes** lost hand-back
  evidence (work intact); six stale-test reds fell between chunks (review-full round 1 CHANGES_REQUESTED);
  temp worktrees left for owner.
- **AD-480:** resolved tests-deny **structurally** (permission bridge, review-adjudicated, follow-up card).
  F1/F3 recorded as recurring permission-drift class with candidate fixes. Cleanest resolution.

## Grading — strength of solution (/10)

| Dimension | AD-478 | AD-479 | AD-480 |
|-----------|--------|--------|--------|
| Reorg outcome (original vision) | 9 | 8 | 4 |
| Runtime safety / firewall | 6 | 5 | 9 |
| Content preservation | 9 | 7 | 10 |
| Regression net (tests) | 9 | 5 | 6 |
| Governance / owner-ruling fidelity | 7 | 8 | 9 |
| Churn efficiency | 5 | 7 | 9 |
| Deployment readiness | 6 | 7 | 8 |
| **Overall** | **7.5 (A−)** | **6.8 (B)** | **7.4 (B+)** |

478 = completeness; 480 = safety/judgment; 479 = reduction.

## Weaknesses & cross-run conflicts
1. **Shared board-config schema war.** `/home/coder/SpencersLab-board.yaml` created by AD-479 C04,
   trimmed by AD-480 to 6 keys. 479 needs 12 keys (missing = STOP); 478 needs pointer-only
   (`board.{id,title}`, `control_card.{id,title}`, no facts); 480 needs its 6. Live file satisfies only 480.
2. **AD-478 site-facts discovery mismatch (CORRECTED 2026-12-24 — owner caught the fuser's error).**
   The control card DOES exist: `fyNzWeZWtvq4MaXXt` ("Pipeline Control card — reconcile concurrency cap +
   active pipelines"), a machine-config card (AD-178 owner directive, "NOT auto-pickup work") carrying the
   **Pipelines** checklist the reconciler already reads on spawn-decision ticks. The fuser initially reported
   "no control card" after searching only Inbox titles — wrong. The real gaps: (a) the card drifted from its
   documented Inbox/Backlog home to In Process/Not Started (reconciler record 2026-12-18), and its title is
   NOT the exact "Pipeline Control" the 478 skill discovers by — so the skill's discovery-by-title would MISS
   the existing card; (b) it still carries retired-era `pipeline_cap: 3` prose (AD-296 C06 Q8 retired the cap);
   (c) it does NOT yet carry the `site-facts:` block (hosts/board/lists/rosters) the pointer-only design reads.
   C09 nulled the plugin fallback. Finishing = reconcile the discovery contract (title/location) + add the
   site-facts block to the EXISTING card — not create a card from scratch.
3. **Firewall divergence.** 478/480 preserve per-role skill denies; 479 dissolved them (`skill '*' allow`).
4. **Shape rulings conflict.** 478 renames vs 479 absorption vs 480 "flat, originals stay" placement law.
   Base=478 resolves this in favor of renames; the 480 placement law must be adapted or dropped.
5. **AD-479 boards split shallow** (parent still 167KB). 478 parent 30KB + selective stage-loading
   (reconciler ~155K, intake ~44K; full coord set ~224K, slightly above monolith due to split overhead).
6. **AD-479 subskills are files, not skills** — no `/skill` load, no permission gating; explore has no subskill.
7. **Test posture diverges** — 479 deleted failing/obsolete assertions (Q4) + one suite.
8. **Loop governance** — both 478/479 edited byte-frozen `renovate-followup.md`; 479 owner-ruled (Q7),
   478's chunk sweep included loops with no explicit owner ruling recorded.
9. **AD-478 stale prose** — `agents` parent load-index still says "(renamed in C04; still … until then)" /
   "(split in C05; still `boards` until then)"; overview.md "the hidden `pipeline-*` skills (`agents`…)".
10. **AD-480 doc drift** — AGENTS.md never names the new skills; 9 bridge rows a standing residual risk.

## Suggested base branch and why
**AD-478 (PR 572)** — most complete, greenest, safest reorg: proven flat-sibling loads, firewall preserved,
regression net intact, real boards modularization, best audit/runbook artifacts. Confirmed by owner.
Ports: 480 probe/dedup/UNPLACED-discipline/FAIL-LOUD; 479 cleanup record + questions ledger. Drops: 479
firewall dissolution + test deletions. The one genuine conflict to source: **site-facts mechanism**
(478 pointer-only/control-card-sole vs 479/480 machine-local value YAML). NOTE: the control card already
exists (`fyNzWeZWtvq4MaXXt`) and is the live Running-Pipelines gate — keeping 478's design means reconciling
its discovery contract + adding the site-facts block to that card, not creating one.