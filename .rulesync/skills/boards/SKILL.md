---
name: boards
description: "Generic board-surface contract: overview, load order, generic laws and the site-facts pointer contract for the WeKan board flow. MUST-loaded by the board-coord variants and agent-card-reconcile at run start; never auto-selected."
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

# Boards

Board-driven intake and exit for the board-coord family and the shared scheduled session (the `agent-card-reconcile` reconciler — the sole scheduled walker since the cf-140 Q-B retirement). The pipeline machinery (plan folders, chunks, gates, RESULT handoffs) is unchanged from `agents` and `agents-role-coord`; this skill defines only the board surface — where work comes from, what the card already answers, how a card moves, and how questions reach the user. The doctrine lives in the five subskills below; this parent carries only the Discovery MAP, the generic laws and the site-facts pointer contract.

## Discovery MAP

The MAP is the discovery surface: one row per load decision, keyed by agent or
board-facts topic. It enforces nothing by itself — no OpenCode mechanism forces
a sub-skill or a `references/` read when a parent loads. The enforcement
surface is the `## Skills` list in each agent body, which must agree with its
row here. Load the exact ID in the Load column, at the Gate named, and leave
the Proof the row names.

| Agent/stage | Load (exact ID) | Gate | Reference | Proof |
|---|---|---|---|---|
| agent-board | `boards`, `boards-intake` | Run start — carve-out: owns no plan folder, loads no `agents` parent | `boards-intake` — Intake assistant, the four intake gates and kickoff/mutation authority; `boards` — Generic laws and the site-facts pointer contract | The `## Skills` list in `.rulesync/subagents/agent-board.md` carries `/boards` and `/boards-intake` |
| agent-board-coord | `boards`, `boards-pickup`, `boards-kickoff`, `boards-lifecycle`, `boards-reconcile` | Run start — load the parent first, then all four subskills, all at once | `boards-pickup` — Card pickup and Intake paths; `boards-kickoff` — Card-driven kickoff; `boards-lifecycle` — Stage map and Card lifecycle; `boards-reconcile` — Reconcile loop and Parallel pipeline loops | The `## Skills` list in `.rulesync/subagents/agent-board-coord.md` carries exactly these five board loads |
| agent-variant-coord | `boards`, `boards-pickup`, `boards-kickoff`, `boards-lifecycle`, `boards-reconcile` | Run start — load the parent first, then all four subskills, all at once | `boards-pickup` — Card pickup and Intake paths; `boards-kickoff` — Card-driven kickoff; `boards-lifecycle` — Stage map and Card lifecycle; `boards-reconcile` — Reconcile loop and Parallel pipeline loops | The `## Skills` list in `.rulesync/subagents/agent-variant-coord.md` carries exactly these five board loads |
| agent-card-reconcile | `boards`, `boards-reconcile`, `boards-pickup` | Run start — carve-out: loads no `agents` parent; the scheduled reconciler owns no plan folder | `boards-reconcile` — Reconcile loop, spawn contract and Parallel pipeline loops; `boards-pickup` — Card pickup walk steps 2–5 and the preload consumer | The `## Skills` list in `.rulesync/subagents/agent-card-reconcile.md` carries exactly these three board loads |
| agent-dep-coord | `boards`, `boards-reconcile` | Run start — its boards load set is owned by another branch (Q26, owner answer 2026-12-24: do not decide it here); mirror the current body list exactly | `boards-reconcile` — Parallel pipeline loops and the Preload consumer dep-lane carve-out (AD-416); `boards-pickup`, `boards-kickoff`, `boards-lifecycle` — owned by another branch, not decided in this row | The `## Skills` list in `.rulesync/subagents/agent-dep-coord.md` carries exactly `/boards` and `/boards-reconcile`; the pickup/kickoff/lifecycle status is left to that other branch |
| agent-board — `dev-boards` call shape unclear | `wekan` | Before any `dev-boards` call whose shape is unclear; on demand, never at run start | Load `/wekan`, then read `skills/wekan/wekan-api/SKILL.md` for WeKan API semantics | Cite a call-shape fact present only in the mirrored file read |
| Board facts — lists | `boards-pickup` | Run start, with `boards-pickup`; resolve list ids live by title | `boards-pickup` — `## Board facts — lists` (walk Rework → Not Started → Low Priority; list membership by title; Timeout and Awaiting Answers are read-only pause/dead-run lists) | Cite the live-resolved list title; no hard-coded list or swimlane id |
| Board facts — labels | `boards-pickup` | Run start, with `boards-pickup` | `boards-pickup` — `## Board facts — labels` (Research, Pipeline:, Repo:; labels human-owned; one creation-time Research carve-out) | Name the label-doctrine home before applying or citing a label posture |
| Board facts — custom fields | `boards-kickoff` | Run start, with `boards-kickoff` | `boards-kickoff` — `## Board facts — custom fields` (sixteen-field roster; `get_card_details` is the value source; a blank field is an answer) | Cite the field roster home before reading or writing a custom field |
| Board facts — checklists | `boards-lifecycle` | Run start, with `boards-lifecycle` | `boards-lifecycle` — `## Board facts — checklists` (the five standard checklists; the Creation law; the Stage map and Blank defaults own consumption) | Cite the checklist home before creating, ticking or consuming a checklist |
| Board facts — access | `boards-pickup` | Run start, with `boards-pickup` | `boards-pickup` — `## Board facts — access` (the `dev-boards` MCP surface; login-mint server-side auth; the agent never handles credentials) | Cite the `dev-boards` surface before a board call; never handle credentials |
| Any board agent — site-facts read | `references/site-facts.schema.md` | Read before any site-facts read; absent file, absent entry, or absent/unresolvable ID stops the run (FAIL LOUD, pointer contract) | `references/site-facts.schema.md` — the `control.yaml` controls list and the `site-facts:` block schema (a supporting file, not a skill) | Cite an identifiers-only or `get_card_details`-by-ID fact from the schema in the RESULT or handoff |


## Generic laws

- **Claim before anything else.** `pipeline_claim` registers the session for the card before any board move or code edit; the sequencing and the registration answers are `boards-reconcile`'s Parallel pipeline loops — cited, never restated here.
- **Review is the final destination.** A run hands its card to **Review**; **Finished** is human-owned and no agent moves a card there. `boards-lifecycle`'s Card lifecycle owns the move sequence.
- **Labels are human-owned.** Agents never create or mutate labels, with the one creation-time `Research` carve-out named in Board facts below. Board structure, checklists and rules stay human-owned.
- **No hard-coded site facts.** No skill hard-codes a host, a board key, a field id, a list/swimlane id or a label/field/checklist roster value: hosts, keys and rosters are site facts read live from the control card (pointer contract below); list and swimlane ids resolve live by title. A value that is neither read nor recorded stops the run and is reported — never guessed.

## Site-facts pointer contract

Site facts have exactly one home: the control card, read live. The shared YAML at `/home/coder/control.yaml` is a POINTER ONLY — it tells an agent which card holds the facts, and nothing else. The full schema is `references/site-facts.schema.md` (a supporting file, not a skill).

- **Pointer schema.** One shared `/home/coder/control.yaml` carries a `controls` list of `{project, board_id, control_card_id}` — identifiers only, no facts, no cache, no precedence chain. Selection is by repo identity. The owner alone writes `control.yaml` and facts on the card; an agent never writes either.
- **Control-card block.** The facts live in a structured fenced `site-facts:` YAML block in the control-card description (hosts, board key, swimlane/list titles, label/field/checklist rosters, forge and inference hosts), on the control card in Inbox (In Process swimlane, far left). Prose is never parsed.
- **Read law.** Read `/home/coder/control.yaml`, select the `controls` entry by repo identity, then read the control card live by ID — `get_card_details` carrying only the entry's `board_id` and `control_card_id`; no list/swimlane id is needed and there is no title discovery. Absent file, absent entry, or an absent/unresolvable ID = stop-and-report (FAIL LOUD) — never a title search, never a hard-coded host, never a plugin-default fallback for discovery. Parse the `site-facts:` block from the resolved card only.
