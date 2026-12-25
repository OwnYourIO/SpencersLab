# FUSION PLAN: agent-context reorg — fuse AD-479 + AD-480 into AD-478 (base)

feature: 2026/2026-12-ad-478-refactor-agent-context-reorg
base: `ad-478-refactor-agent-context-reorg` (PR 572)
fusion of: AD-478 (base) + AD-479 (PR 570) + AD-480 (PR 578)

## Consumption note

This is a **fusion plan**, confirmed by the owner, to be executed by THIS branch's pipeline
session (`coord_session` in `STATE.json`) via an `agent-plan` **replan**. **Owner approval:
2026-12-24, "Approve (incl. P5)"** — F01–F04 approved, P5 included; site-facts ruling locked
via confirmed multi-round sourcing. The base run's 13
`done` chunks (C01–C09, C11–C14) **stay done**; C10 stays **deferred post-merge**. The fusion
chunks below (F01–F04) carry **only the deltas** ported from the other runs plus the fixes the
fusion review surfaced. Read `FUSION-REPORT.md` (this folder) for the full comparison and grading.
Do not re-do base work; do not merge/push to `main` (user-owned).

## Task

The ticket set out to audit and reorganize agent context into the owner's target shape: thin
agent bodies, an `agents` contract family, `boards` de-hosted + split, `cicd`/`wekan` consolidation,
plugin/AGENTS.md de-hosting, `.gitattributes` reconciliation, and a global-config audit. Three
parallel runs (different models per stage) attacked it; the owner chose **AD-478 as base** (most
complete, proven flat-sibling loads, firewall + regression net intact). This fuses the best deltas
of AD-479 and AD-480 into it and closes the gaps the review found.

## Base and ports

**Base: AD-478** — flat `agents-*`/`boards-*`/`cicd-*` siblings (discovery-proven), role firewall
preserved, 14 test suites + same-chunk re-pins, boards stage-split (30KB parent + 5 subskills),
plugin host defaults nulled, AGENTS.md de-hosted, strongest audit artifacts.

### Ported from AD-479
- **P1 — global-cleanup record line.** AD-479 *executed* the owner-signed machine-global edit
  (removed the retired 18-id `agents` block + dead `./skill/` path). That edit is **already live**
  on the machine — do NOT re-execute it. Port only the **AGENTS.md/overview.md record line** so the
  repo stops claiming the 18-id fleet still exists owner-side (478's AD-296 RECORD-ONLY prose is now
  stale). Source: AD-479 `.rulesync/rules/overview.md` "AD-479 record (2026-12-23)" paragraph.
- **P2 — questions-ledger discipline.** Keep `QUESTIONS.md` populated (479 maintained it; 480 left
  it empty). Process note for the replan, not a code port.

### Ported from AD-480
- **P3 — nested-discovery probe evidence.** Cross-reference 480's C01 probe (rulesync depth-1 only;
  OpenCode catalog depth-1 only; `skill://parent/child` serves children only as supporting files)
  into 478's `DISCOVERY-PROOF.md` as corroborating evidence. 478 already proved + went flat; this
  adds the binary `skill://` finding, no re-work.
- **P4 — UNPLACED discipline + follow-up cards.** Never delete/invent homes for content with no
  skill home; flag UNPLACED and land follow-up Inbox cards (480's pattern). Audit 478's thinned
  bodies for any UNPLACED prose; flag/follow-up rather than drop.
- **P5 — placement-law (REWRITTEN, CONFIRMED included).** 480's `cicd-placement-law` insight (flat-only
  discovery is real; nesting is not) is durable, but its "originals stay, no renaming" law
  contradicts the 478 base shape. REWRITE it to sanction the **flat renamed-sibling** shape
  (depth-1, discovery-proven), not "originals stay." Owner approved incl. P5 (2026-12-24).

### Rejected (with reasons)
- **479 firewall dissolution** (`skill '*' allow`, per-role denies removed) — REJECTED. Keep 478's
  preserved role firewall; the dissolution is a security-posture regression.
- **479 Q4 remove-failing tests** — REJECTED. Keep 478's regression net (14 suites + re-pins).
- **479 file-form subskills / role-* fold / cicd-wekan absorption / shallow boards split** —
  REJECTED. Keep 478's flat siblings, mirrored wekan, and stage-based boards split.
- **480 value-YAML site-facts mechanism** — REJECTED per the owner's confirmed ruling (below).
- **480 ops-file move** (`wekan-mcp-ops.md` wekan-api → wekan-mcp) — REJECTED to respect 478's Q22
  mirror-source-layout ruling; the file is already single-copy, just mirrored. (Revisit only if the
  owner overturns Q22.)
- **480 orientation-only minimal shape** — REJECTED; the base is the full reorg.
- **480 `cicd-placement-law` verbatim** — REJECTED (contradicts renames); see P5 rewrite.

### Conflict ruling — site-facts mechanism (CONFIRMED + follow-up, final round "Yes, write the plan")
The owner ruled, across a confirmed multi-round sourcing: **KEEP 478's control-card-sole-store
design (Q4 "no duplicated facts" stands)**, with these tweaks:
1. **ID-based linking, not title.** The control card is referenced by card **ID** read from the
   config file; no title-based discovery. Supports multiple control cards per board. Absent
   file/ID → stop-and-report, never title-search.
2. **One shared `/home/coder/control.yaml`** with a `controls` list — one sub-entry per control
   card carrying `project` + `board_id` + `control_card_id` (identifiers only). A run selects its
   entry by **repo identity**, then reads the card by ID via `get_card_details`. **NO list/swimlane
   id needed** (verified: `get_card`/`get_card_details` take only `board_id`+`card_id`; route
   `/api/cards/{card_id}`; the response itself returns list_id/swimlane_id).
3. **Control card lives in Inbox; Inbox moves to the In Process swimlane, far left.** Both are
   board-structure changes = **owner legs**. The skill's "Inbox (Backlog swimlane)" prose and the
   reconciler's control-card read update to match.
4. **Owner writes** the `site-facts:` block on the card, the `control.yaml`, and the plugin
   board/forge baseUrl. **Agent fixes** the skill's ID-based discovery, the `control.yaml`
   schema/citers, and the Inbox-location prose. **No value-YAML port.**

**Live-state facts grounding this ruling (verified 2026-12-24):** the control card EXISTS —
`fyNzWeZWtvq4MaXXt` ("Pipeline Control card — reconcile concurrency cap + active pipelines"), a
machine-config card (AD-178 directive) carrying the **Pipelines** checklist the reconciler already
reads. It drifted from Inbox/Backlog to In Process/Not Started (reconciler record 2026-12-18), its
title is not the exact "Pipeline Control" the skill discovers by, it still carries retired-era
`pipeline_cap: 3` prose, and it does NOT yet carry the `site-facts:` block. So finishing = reconcile
discovery + add the block to the EXISTING card, not create one.

## Changes (fusion chunks — deltas only)

### F01 — Site-facts: control.yaml + ID-based discovery + Inbox prose  (size L, wave 1)
Tasks:
- Rework the boards site-facts pointer contract to the **control.yaml** shape: one shared
  `/home/coder/control.yaml`, `controls` list of `{project, board_id, control_card_id}`; selection
  by repo identity; **ID-based** card read (`get_card_details`), no title discovery; absent
  file/entry/ID = stop-and-report (FAIL LOUD).
- Rewrite `references/site-facts.schema.md`: the control.yaml schema (identifiers only) + the
  control-card `site-facts:` block schema (facts live on the card; owner writes them).
- Update the parent's Config constants / Board facts / pointer-contract sections and every
  `boards-*` subskill that cites the old `<PROJECT>-board.yaml` pointer or title-based discovery.
- Fix Inbox-location prose: "Inbox (Backlog swimlane)" → "Inbox (In Process swimlane, far left)";
  reconciler reads the control card from Inbox (retire the Not-Started drift workaround prose).
- Sweep all citers of the old file name/schema (grep `<PROJECT_NAME>-board.yaml`, `board.yaml`,
  "Pipeline Control" title-discovery) across `.rulesync/`, `tests/`, plugin comments, overview.md.
Files in scope: `.rulesync/skills/boards/SKILL.md`, `.rulesync/skills/boards/references/site-facts.schema.md`,
`.rulesync/skills/boards-{pickup,kickoff,lifecycle,reconcile,intake}/SKILL.md`,
`.rulesync/rules/overview.md`, affected `tests/**`, generated twins via `rulesync generate`.
Acceptance: `rulesync generate --check` green; no citer of the old file name/title-discovery remains
(grep empty); boards-split + agents-md suites re-pinned green; a planted control.yaml entry resolves
the card by ID (test); absent-entry path stops-and-reports (test).
Tests: re-pin `tests/boards-split`, `tests/agents-md`; add control.yaml schema + ID-discovery +
fail-loud assertions.

### F02 — Record line + stale-prose fixes  (size S, wave 2, after F01 — shares overview.md)
Tasks:
- Port P1: add the AD-479 global-cleanup record line to overview.md (the 18-id fleet + `./skill/`
  were removed owner-signed 2026-12-23; audit of record = AD-479 DECISIONS GLOBAL-CONFIG-AUDIT).
  Correct the stale AD-296 RECORD-ONLY present-tense claim.
- Fix 478 stale transitional prose: `agents` parent load-index "(renamed in C04; still … until then)"
  / "(split in C05; still `boards` until then)" → settled present-tense; overview.md "the hidden
  `pipeline-*` skills (`agents` …)" → the renamed `agents`/`agents-role-*` family.
Files: `.rulesync/skills/agents/SKILL.md`, `.rulesync/rules/overview.md`, generated twins.
Acceptance: `rulesync generate --check` green; no "until then"/"pipeline-* skills" stale prose;
agents-md suite green; record line present.

### F03 — Governance artifacts: probe cross-ref + UNPLACED audit + placement-law  (size M, wave 3)
Tasks:
- P3: cross-reference 480's C01 probe evidence into `DISCOVERY-PROOF.md` (corroboration, no re-work).
- P4: audit 478's thinned agent bodies for UNPLACED prose; flag + land follow-up Inbox cards
  (parent_id + fixes edge) rather than drop. (480 already landed AD-388 + bridge-row follow-ups;
  reconcile, don't duplicate.)
- P5 (CONFIRMED): add a REWRITTEN `cicd-placement-law` skill sanctioning the flat
  renamed-sibling shape (depth-1, discovery-proven), NOT "originals stay."
Files: ticket folder `DISCOVERY-PROOF.md`, agent sources if UNPLACED found, optional
`.rulesync/skills/cicd-placement-law/` (or `skills/`), generated twins.
Acceptance: probe cross-ref present; UNPLACED items flagged/followed (none silently dropped);
P5 placement-law matches the base flat renamed-sibling shape and loads by bare leaf name.

### F04 — Loop-governance record + final parity sweep + review-full  (size M, wave 4)
Tasks:
- Record the `renovate-followup.md` loopFingerprint rotation as an **owner re-approval leg**
  (478 edited the byte-frozen loop cite without an explicit owner ruling; 479 had Q7). No schedule
  is live; flag for the owner.
- Final whole-plan parity sweep: flat-shape proof, deny-row census (firewall intact), generate
  no-op, host-leak grep, full affected-suite run; then **review-full**.
Files: ticket folder records, `.agents/loops/renovate-followup.md` (record only, no further edit).
Acceptance: all fusion chunks green; review-full APPROVED; firewall byte-identical; baseline reds
dispositioned (not newly broken).

## Wave order
1. F01
2. F02 (after F01 — both touch overview.md; one writer at a time)
3. F03
4. F04

## Validation (Commands)
From the base plan + the ports' needs (run from repo root; `export PATH=$HOME/.local/bin:$PATH`):
- `rulesync generate` then `rulesync generate --check` (second generate a no-op).
- `grep -rn '<PROJECT_NAME>-board.yaml\|SpencersLab-board.yaml' .rulesync skills tests` → empty after F01.
- `grep -rn 'pipeline-\(conventions\|role-\|kickoff\|models\|gates\|push-pr\|model-map\)' .rulesync .opencode/skills .opencode/agents .opencode/commands tests` → only sanctioned history residue.
- `grep -rn 'spencerslab\.com\|scifi\.farm' .rulesync/skills/boards* .rulesync/skills/agents* skills/cicd* skills/wekan*` → empty (host census).
- `bash tests/boards-split/surface.sh`, `bash tests/agents-md/surface.sh`, `bash tests/agent-perms/surface.sh`,
  `bash tests/agent-narratives/surface.sh`, `bash tests/cicd/surface.sh`, `bash tests/wekan/surface.sh`,
  `bash tests/gitattributes/surface.sh`, `bash tests/nested-discovery/surface.sh` + the F01 control.yaml assertions.
- `npx aislop ci --changes` on every touched file.
- Firewall census: each agent source denies every `agents-role-*` except its own (byte-identical floor).

## User-owned next steps (NOT agent work)
- **Board structure (owner legs):** move the Inbox list to the In Process swimlane, far left; move
  the control card `fyNzWeZWtvq4MaXXt` into Inbox; retire its `pipeline_cap: 3` prose.
- **Site facts (owner writes):** author the `site-facts:` block on the control card (hosts, board key,
  swimlane/list titles, label/field/checklist rosters, forge/inference hosts); write
  `/home/coder/control.yaml` (controls entry: SpencersLab + board_id + control_card_id); set the
  plugin `board.baseUrl`/`forge.baseUrl`.
- **loopFingerprint re-approval** for `renovate-followup.md` (rotation from the cite edit).
- **C10 re-dispatch post-merge** (`{env:}` conversion of `.opencode/opencode.jsonc`, `GPU_AI_*` vars,
  supplier = Coder templates) — stays deferred.
- **Q23 overturn** (agents parent scope) if the owner wants the role-* overlap summary moved.
- Commits, the PR merge to `main`, and closing PRs 570/578 (the non-base runs) are the owner's alone.