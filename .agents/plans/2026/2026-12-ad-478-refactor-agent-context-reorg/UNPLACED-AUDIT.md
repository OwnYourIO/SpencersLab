# AD-478 F03 P4 — UNPLACED audit of thinned agent bodies

Audited 2026-12-24 against the current `.rulesync/subagents/*.md` bodies and
their MUST-load skills. A body is UNPLACED where prose carries no home in a
skill it loads. Method: read every body below frontmatter; grep each
non-skill-list sentence's distinctive phrase in `.rulesync/skills/`; a
phrase homed only in a skill the agent does not load, or in a differently
scoped section, counts as UNPLACED. No home was invented for any flagged
item; flagged items stay in their bodies until a follow-up card gives them
one.

## Bodies checked

The eight C08-thinned bodies, audited first and in full:

- agent-board-coord — intro load-order and hourly-gate sentence homed in
  `boards` / `boards-pickup`; `## Compaction & fresh-start` is the
  sanctioned exception, homed in `boards` Context handoff. Placed.
- agent-variant-coord — same shape as agent-board-coord. Placed.
- agent-dep-coord — intro load-order homed in `agents` / `boards`;
  compaction sanctioned, homed in `boards`. Placed.
- agent-board — intro and skill list only; no extra prose. Placed.
- agent-card-reconcile — `pipelineDispatcher` marker sentence homed in
  `boards-reconcile`; compaction sanctioned, homed in `boards`. Placed.
- agent-explore — compaction sanctioned, homed in `agents`. Placed.
- agent-dep-mgr — runtime-pick sentence and compaction homed in
  `agents-role-dependency` / `agents`. Placed.
- agent-deploy — one flagged item (below). Otherwise placed.

Completeness sweep over the remaining subagent sources (so every body in
`.rulesync/subagents/` is named):

- admin — Working contract homed in `role-admin` / `role-dev` discipline;
  compaction sanctioned. Placed.
- dev — Working contract homed in `role-dev`. Placed.
- planner — folded ask discipline homed in `role-planner`. Placed.
- review — advisory / review-record surface homed in `role-review`. Placed.
- agent-dev — plugin-lane and other-run table homed in `agents` /
  `agents-role-coord` / `plugin-lanes-ts`. Placed.
- agent-plan — research-request right homed in `agents-role-plan`. Placed.
- agent-research — one flagged item (below). Otherwise placed.
- agent-review — review-chunk / review-full split homed in
  `agents-role-review`. Placed.
- agent-test — other-run table homed in `agents` / `agents-role-coord`.
  Placed.
- agent-fuser — load-the-runs'-skills rule homed in `agents-role-fuser`.
  Placed.

## Flagged UNPLACED items

- UNPLACED (follow-up: AD-481) — agent-research `## Deep-research tooling (AD-388)`: the
  `dev-gptr-mcp` `deep_research` trigger, sibling-tool shape, and
  feed-into-`RESEARCH.md`-never-as-the-report / citation-discipline rules
  have no home in `agents-role-research` (the skill it loads). The only
  skill mention is `boards-intake`'s intake-scoped offer posture, which is
  not this run-scoped rule. Follow-up: already landed by AD-480 as
  **AD-481** (`jCuP6Hz3FKitt8y5N`, "Home AD-388 deep-research paragraphs
  in pipeline-role-research (AD-480 UNPLACED)", `fixes` edge to AD-480) —
  not duplicated here; the AD-478 run re-homes it under the renamed
  `agents-role-research` when that card is picked up. No home invented.
- UNPLACED (follow-up: AD-500) — agent-deploy `## Compaction & fresh-start` hand-back line:
  "when done or out of context, notify the reconciler (or let the user do
  it) and leave a card comment naming where you stopped". No skill home:
  `agents-role-deploy` Hand-back covers the coordinator message leg
  (AD-310) only, and `boards-reconcile` covers deploy launch and catch-up,
  not this reconciler-notification plus card-comment stop line.
  Follow-up: **AD-500** (`Nc63bGnW3LT7KH9fN`, "Home agent-deploy
  out-of-context hand-back line (AD-478 F03 UNPLACED)") created 2026-12-24
  in the board's Inbox list (`PjEZ39rXBdpNcpncs`) with a `fixes` edge to
  AD-478 (`FDm3BL7ZRFYiEZjAf`); `parent_id` was requested on create but the
  WeKan PUT answered 405 (`parent_id_set: false`), so the `fixes` edge is
  the recorded lineage until the owner sets parentId by hand. No home
  invented.

## Reconciliation against AD-480 follow-ups

Board dependency search 2026-12-24 found exactly two AD-480 follow-ups:
AD-481 (deep_research / AD-388, above — covers the agent-research item, so
no duplicate was created) and AD-482 (`sn67dJtCcW6GrznBF`, remove the nine
agent-dev permission-bridge rows from AD-480 C08). The bridge rows do not
exist in this base (no bridge was added on AD-478), so AD-482 has no
counterpart here and nothing was filed for it. The Inbox list was also
scanned for an existing deploy hand-back item — none found; AD-500 is new.

## Result

Not "none found": two UNPLACED items, both flagged above with follow-up
card references (AD-481 existing, AD-500 new). Every other checked body
has a skill home or carries only the sanctioned `## Compaction &
fresh-start` exception. No prose was dropped and no home was invented.
