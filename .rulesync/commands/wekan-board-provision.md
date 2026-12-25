---
targets:
  - '*'
description: "Provision or update the AI-Dev board structure (Backlog→Planning list mirror, Pipeline: labels + per-list rule pairs, the `Provider:` and `Research: Parallel` label ensures, Inbox ensure, the thirteen-dropdown + two-text-field custom-field roster ensure with its option-drift report) through the mirrored wekan-board-provision reference under skills/wekan/"
---
Scope note (optional): $ARGUMENTS

Load `/wekan` and read the mirrored `skills/wekan/wekan-board-provision/SKILL.md`, then run its four-step procedure
against the AI-Dev board: collect the snapshot through read-only
`dev-boards` calls, run `python3 scripts/provision-board.py --fixture
<snapshot> --dry-run` and present the printed action plan for my explicit
confirmation BEFORE any apply, then apply in plan order (tool-probe the
live dev-boards catalog first; raw-REST fallback recipes where a tool is
absent), and verify with a re-collect + engine re-run expecting zero
actions.

Hard rules: dry run first, nothing applied without my confirmation of the
printed plan; additive-only — never delete or rename an existing list,
label, or rule; `Inbox` stays a Backlog-only parking list (never mirrored
into Planning, never Pipeline-labeled or ruled). Anything the plan does not
cover stays untouched; report anomalies in the second verify run instead
of improvising around them.
