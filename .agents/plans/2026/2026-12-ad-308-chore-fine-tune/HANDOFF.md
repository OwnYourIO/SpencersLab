# HANDOFF — AD-308 launch brief (reconciler spawn, 2026-12-18)

Launch brief for the `agent-board-coord-pr` run of card AD-308 "Fine Tune".
Provenance: authored by the scheduled reconciler (`agent-card-reconcile`,
session ses_d757b172affeiGwGaeYumlwRuQ) at the owner's direct instruction of
2026-12-18.

- Card: [AD-308](https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/ARkFv3LzeQzyuYxPj) (`ARkFv3LzeQzyuYxPj`, card_number 308, Context list, Backlog swimlane)
- PR: null (does not exist yet — minted by the run's end state)
- Card comments: none at spawn time.

## Card description (verbatim, current)

Fine Tune — agent card-creation defaults and the Interactive default (owner directive 2026-12-18).

**Directive 1 — agent card creation for update processing:** when the reconcile (agent-card-card-reconcile), board (agent-board) or dependency-manager (agent-dependency-manager) agents create a card for processing an update (renovate/dependency-update cards, update follow-ups), the created card carries Interactive = None and Difficulty = Easy.

**Directive 2 — Interactive default:** the default Interactive level when the field is unset is currently Real Time; it must become Async.

**Directive 3 — reconcile provider default (owner, 2026-12-18):** the reconcile agent assumes Provider **Local** for unlabeled cards unless the card carries a `Provider:` label or a specific ask/answer says otherwise — this relaxes the ask-on-unlabeled round for reconciler spawns (the ask fires only on a specific reason). Doctrine home: the /boards skill's Provider filtering section.

Doctrine homes to reconcile: the /boards skill (the Interactive field semantics — "An unset field is an answer: Real Time governs" — the Provider filtering ask-on-unlabeled rule, and the card-creation paths: Follow-up cards, the renovate sweep, friction cards), the dependency lane's surface (pipeline-role-dependency), the reconcile agent's own surface (agent-card-reconcile body / the /boards Reconcile loop spawn contract), and any plugin/agent surface that stamps these defaults. Rules law: edit the .rulesync/ sources and rulesync generate; never hand-edit generated surfaces.

## Pre-resolved answers (consumed, never re-asked)

- Provider: **Local** — owner answer to the reconciler's ask-on-unlabeled question, 2026-12-18.
- Type: **chore** — reconciler's own recommendation (doctrine tuning, no defect); the run may adjust only if it disagrees.
- Difficulty: **Easy** (card field set, option cf259a1) — whole-run lock carried onto the coord session's own model: `route:coord-easy`.
- Interactive: **None** (card field set, option cf259k2) — question handling: collect on the PR, no expectation, continue on best guess.
- Model(s) checklist: blank; Effort cells unset → per-role tiers resolve through pipeline-models from the base rows (no `-easy` spread beyond the coord lock unless the run's Effort cells say so — they are unset).
- Lifecycle / Human in the Loop: blank → standard default loop (nine names), HITL default `Deployment` always.
- Services: blank — the work targets `agent context` + `.rulesync/skills/boards/` (and the agent bodies the directives name).
- Sibling group: none.
- Repo: default picker SpencersLab (no `Repo:` label).

## Board context (resolved 2026-12-18, board TNQJ2BrXenZovngTS / AI-Dev)

swimlane In Process `jLzy39L7djCRr67SF`; lists: Not Started
`XhDyShvuwhGWzWH2z`, Executing `qZ9CLZqCRbv7NQQ6R`, Review `2B6wWGJ8Tetp5QWDJ`,
Rework `y9tsvb3AguKWhzCoF`, Low Priority `M4JS9LfaypJbB97At`, Test
`jNYNdCPPkX8Bs95s4`, Finished `DHw56fMKy3qyfudz4`, Awaiting Answers
`W39pzZXaTrNepMWAY`, Timeout `j8oCkEMX2Y2r8BiYS`; Inbox (Backlog swimlane)
`PjEZ39rXBdpNcpncs`; Context (Backlog swimlane) `Cu6sY5CNYSdXMNsZH` (the
card's list at spawn). Snapshot — re-resolve on any id-shaped error.

## Run surfaces

- Slug: `ad-308-chore-fine-tune` (folder, worktree, branch, session title).
- Variant: `agent-board-coord-pr` (default; PR end state at Deployment).
- Parent (reconciler session): ses_d757b172affeiGwGaeYumlwRuQ.