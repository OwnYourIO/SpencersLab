# PLAN: Post-compaction skill-load-first step in reconcile agent instructions

feature: 2026/2026-12-ad-286-chore-reconcile-skill-load-first
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Add an explicit post-compaction FIRST step — load the MUST-load skills (`/wekan-mcp`, `/boards`, `/opencode`) — to `agent-card-reconcile`'s re-grounding order, so the ordered sequence becomes (1) load the MUST-load skills, (2) make the tracked state current per the hook note, (3) re-consume the loop body / marker lookup / board reads at the step boundary, (4) continue the tick — no successor spawn, no handoff release. Then regenerate the generated agent surface via `rulesync generate` so source and output land together. Per the user's answer in the batched round (Q1, 2026-12-16), the SAME skill-load-first leg extends to the boards skill's two reconcile re-grounding sentences (`.rulesync/skills/boards/SKILL.md`, Context handoff ~line 247 and Reconcile ~line 390), regenerated alongside as `.opencode/skills/boards/SKILL.md`.

## Out of scope

- `.agents/loops/card-reconcile.md` — stays byte-frozen (owner-owned, fingerprint rotation; it contains no compaction text anyway, per EXPLORE Gotchas).
- `.opencode/plugin/card-runner/**` — the hook note already carries the skill-load leg (EXPLORE §3); no plugin edit.
- `question-notify` plugin — no changes.
- Permission blocks — none: the source already carries `skill` allow (source lines 26–28).
- Sibling agent sources (`agent-board-coord-*`, `agent-coord-*`) — their compaction passages also name no skill-load step, but they are covered via the boards skill's coord protocol (line 387: "read the plan folder in the read order, then load the MUST-load skills"); the user's Q1 answer widened scope to the boards skill ONLY, not to sibling agents (EXPLORE §6).
- Hand-editing `.opencode/agents/agent-card-reconcile.md` — never; it is rulesync output.

## Commands

- generate: `rulesync generate` (targets/features per `rulesync.jsonc`; CLI present at `/home/coder/.nvm/versions/node/v26.5.0/bin/rulesync`, v37.0.0 — verified 2026-12-16)
- idempotence: `rulesync generate --check` exits clean (second run is a no-op; agents-sync "Editing the pipeline" step 4)
- diff scoping: `git status --porcelain` shows ONLY `.rulesync/subagents/agent-card-reconcile.md` + `.opencode/agents/agent-card-reconcile.md` + `.rulesync/skills/boards/SKILL.md` + `.opencode/skills/boards/SKILL.md` (plus this ticket folder's own files)
- byte-freeze: `git diff --stat -- .agents/loops/card-reconcile.md` is EMPTY
- content gate 1: `grep -n "MUST-load skills" .rulesync/subagents/agent-card-reconcile.md` inside the `## Compaction & fresh-start` paragraph shows the load step now precedes "make the tracked state current"
- content gate 2: `grep -n "MUST-load" .rulesync/skills/boards/SKILL.md` shows the load step present in BOTH amended passages (Context handoff ~line 247, Reconcile ~line 390) ahead of the re-consumption clause
- generated-surface parity: `.opencode/agents/agent-card-reconcile.md` body == source body, and `.opencode/skills/boards/SKILL.md` carries the amended text (rulesync output, never hand-edited)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Reorder reconcile post-compaction sequence (agent source + boards skill): skill-load first + regenerate | M | 1 | [] | — |

## Wave order

1. C01 (single chunk — both source edits and their generated surfaces are one commit by the parity law: generated files are tracked and must stay current with sources; the boards-skill widening landed in the SAME subsystem, so it joins C01 rather than minting a second chunk)

## Risks / assumptions

- **Working tree drift since scout.** EXPLORE recorded a clean tree at HEAD `cd655bc35`; current `git log` tip is still `cd655bc35` (verified 2026-12-16), so the quoted line numbers (source 181–185) hold. Dev re-greps before editing regardless; line numbers are anchors, not law — the paragraph text is.
- **Generated-surface fan-out.** `targets: '*'` in the source frontmatter means rulesync may write more than `.opencode/agents/`. The diff-scoping command above catches any unexpected rewrite — per agents-sync, "a rewrite you didn't expect means a source you didn't know about"; dev investigates before committing, never blind-commits.
- **Wording-only risk.** The amendment reorders/inserts inside one paragraph; no mechanics are re-derived (the paragraph's own closing law: mechanics live in the boards skill, "load them, never re-derive from this paragraph").

## Open questions

One line per entry: every question planning raised and continued past rather than
parked on, with the guess the plan was built on. The plan-approval round presents
this list whole, in one batch; the answers come back the same way. `None` when the
plan carries no open input.

- **Q1 (scope parity — boards skill).** The boards skill's two reconcile re-grounding sentences (`.rulesync/skills/boards/SKILL.md`, Context handoff ~line 247 and Reconcile ~line 390) also name no skill-load step — should THIS card add it there too? — ANSWERED (batched round 2026-12-16): YES, extend — the same skill-load-first leg applies to both boards-skill passages, regenerated alongside as `.opencode/skills/boards/SKILL.md`. Scope widening beyond the card's literal text per explicit user answer; recorded in DECISIONS.md. RESOLVED.
- **Q2 (exact wording).** The ordered clause's final phrasing — ANSWERED (batched round 2026-12-16): best guess AS STATED — the four-step order exactly as the card's ask, surrounding text and the "no successor spawn, no handoff release, no end" tail verbatim. RESOLVED.

## Kickoff (recorded in STATE.json)

slug `ad-286-chore-reconcile-skill-load-first`, type chore, Provider Local, models: plan `route:plan-easy` / code `route:dev-easy` (owner directive 2026-12-16 easy tier), local run, coord session `ses_d7eaca805ffeQpHWmCN8QmwXXR`, card `ptSf49Xj7KEZmifg7`.