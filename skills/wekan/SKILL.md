---
name: wekan
description: Use when an agent calls the lab's WeKan board servers through MCP (dev-boards, admin-global-wekan, readonly-global-wekan), drives a WeKan instance through its raw REST API, or (re-)provisions the AI-Dev board structure, or when such a call fails on argument shape, a stale list id, a tools/call timeout, or a rejected parameter.
---

# WeKan

Router for the lab's WeKan mechanics. This parent carries the server
and tier facts and the boundary below; the three mirrored reference
documents under `skills/wekan/<source>/` carry the detail. Those
mirrored files are reference documents, not loadable skills — read the
one that matches the path in front of you after loading `/wekan`.

## Servers and tiers

| Server id | Deployment | Write surface | Credential |
|---|---|---|---|
| `dev-boards` | dev cluster `mcp.dev.scifi.farm/boards` — the pipeline board-intake endpoint | full, 51 tools (23 reads + 28 writes, repo source) | login-minted server-side: `WEKAN_USERNAME` + `WEKAN_PASSWORD` from a Bitwarden LOGIN item (the base URL rides that item's URI field) — the agent never handles credentials |
| `admin-global-wekan` | gpu `wekan-admin` deployment | full, 51 tools | one long-lived service-user bearer in the pod env |
| `readonly-global-wekan` | gpu `wekan-readonly` deployment | none — with `WEKAN_MCP_READ_ONLY=true` write tools are never registered, so they are absent from `tools/list` and uncallable even by accident | same bearer story as the admin tier |

All three run the image built from `containers/wekan-mcp`. The
deployed build can lag the repo source, so docs are claims and the
live `tools/list` is fact — probe it before trusting any tool.

## Mechanics vs. process

Tool shapes, call-shape tables, schemas, degrade laws and evidence
stamps live here, in the mirrored reference documents below. Pickup,
kickoff, reconcile, intake and card lifecycle live in the `boards-*`
homes (`boards-pickup`, `boards-kickoff`, `boards-reconcile`,
`boards-intake`, `boards-lifecycle`) — this tree never restates them,
and a process question is answered there, not here.

## Discovery MAP

The MAP is the discovery surface: one row per read decision, keyed by
trigger. It enforces nothing by itself — no OpenCode mechanism forces a
`read` of a mirrored document when a parent loads. The enforcement
surface is the pinned `/wekan` in the `agent-board` and
`agent-card-reconcile` bodies and the `boards` unclear-shape gate.
Read the exact path in the Read column at the Gate named, and leave the
Proof the row names.

| Trigger | Read (exact path) | Gate | Reference subtree | Proof |
|---|---|---|---|---|
| MCP call shapes, projections, failure modes, the board-context block and `CARD.yaml` schemas | `skills/wekan/wekan-mcp/SKILL.md` | Read before the first `dev-boards` call in a session | `skills/wekan/wekan-mcp/references/` — `call-shapes.md` and `reconcile-context.md` | Cite a call-shape fact that exists only in the file read, in the handoff/RESULT |
| Raw REST semantics, server internals, the rules-engine vocabulary and MCP-over-HTTP recipe | `skills/wekan/wekan-api/SKILL.md` | Read only for REST/server-internals questions, and under the D02 unclear-shape gate | `skills/wekan/wekan-api/references/` plus `skills/wekan/wekan-api/scripts/` | Cite a call-shape fact that exists only in the file read, in the handoff/RESULT |
| Board provisioning — the `scripts/provision-board.py` engine spec and its apply procedure | `skills/wekan/wekan-board-provision/SKILL.md` | Read only for provisioning | `skills/wekan/wekan-board-provision/references/` — `checklist-backfill-runbook.md` | Cite a call-shape fact that exists only in the file read, in the handoff/RESULT |