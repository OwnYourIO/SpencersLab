# EXPLORE.md — AD-374 `ad-374-chore-reconcile-low-priority-context`

## AD-374 scout — Low Priority in the reconcile walk's considered context (agent-explore, 2026-12-19)

Multi-scout shape per `pipeline-conventions` (one file, one named section per scout). Everything below is grounded on disk in this worktree unless marked "live probe".

### 1. Every source location that enumerates the walk / considered lists

**Home: `.rulesync/skills/boards/SKILL.md`** (source; generated mirror `.opencode/skills/boards/SKILL.md` — never hand-edit the mirror):

- **L3 (frontmatter description)** — "THIRD the coord's own top-card walk of `Rework → Not Started → Low Priority`, kept as the fallback path for the boards-command entries".
- **L14 (Board facts, Lists bullet)** — the list enumeration: **Low Priority** described as "(deprioritised work — picked up last)", then "Pickup walks only **Rework → Not Started → Low Priority**". This is the sentence a "considered context" change would most directly contradict or refine.
- **L117 (Card pickup step 2)** — "Otherwise walk the lists in order **Rework → Not Started → Low Priority**, each list top-to-bottom … take the first card found". The walk-order law.
- **L170 (Card pickup, S7 fall-through)** — "The walk takes the highest-list **eligible** card; a skipped **Not Started** card is remaining work, retried there on a later tick, **so Low Priority is entered only when Not Started is empty or every card in it is ineligible** (the `no-claimable-cards` test)." — this is the fall-through the card describes; Low Priority is already nominally in the walk, the S7 law is what starves it.
- **L222 (Reconcile loop intro)** — the reconciler "runs Card pickup steps 2-5 exactly as written … The walk is SHARED authority, not a copy". No walk text here; a boards-skill change propagates to the reconciler by citation.
- **L323 (Parallel pipeline loops, "Pick per registry and membership")** — "run the existing pickup walk (Rework → Not Started → Low Priority, top first …)". A third verbatim-ish copy of the sequence inside the same file.
- **L724 (Follow-up cards, Destination)** — AD-298 exception: renovate-PR cards land in **Low Priority** "because coord pickup IS the consumption mechanism there". Bears directly on the ask (see §5).
- **L734 (friction cards)** — "the pickup walk never visits the Backlog swimlane" — a *location* never-visits sentence, not a Low Priority one; included for completeness, it does not change under this ticket.

**Other sources carrying the sequence (each would need review if the walk-order or considered-context text changes):**

- `.rulesync/rules/overview.md` (the `AGENTS.md` source) — three spots: **L357** ("pickup walks `Rework → Not Started → Low Priority` (top card first)"), **L445** ("the reconciler itself walks `Rework → Not Started → Low Priority`, pre-filters candidates by registry and **Executing** membership"), **L538** (worker-rules bullet, same literal).
- `.rulesync/commands/pipeline-boards.md` **L16** and `.rulesync/commands/pipeline-boards-pr.md` **L16** — identical sentence: "otherwise take the first card walking Rework → Not Started → Low Priority, each list top-to-bottom (boards skill Card pickup, confirmed via `get_card`)".
- `.rulesync/subagents/agent-board-coord-local.md` **L584** and `.rulesync/subagents/agent-board-coord-pr.md` **L613** — identical fallback-walk sentence ("the fallback walk (Rework → Not Started → Low Priority, each list top-to-bottom, first card found) or PROPOSE …").
- `.rulesync/skills/pipeline-role-dependency/SKILL.md` **L21** — Low Priority framed as a tracking queue: "The **Low Priority** card queue is a tracking artifact of this walk, never a second work list … This walk's PR list through `readonly-forgejo` remains the authoritative work list … The walk may read the Low Priority queue for dedupe/status context … never a gate on the forge read and never a forge write." If Low Priority becomes coord-pickup work, this paragraph's posture is the one most likely to need a planner ruling.
- `.rulesync/subagents/agent-dep-mgr.md` **L5** (description) and **L468** (body) — same queue-is-tracking-artifact posture, citing `pipeline-role-dependency`.

**Change-shape reading for the planner** (intent per location, so the shape choice is judgeable):

- *Walk-order change* (e.g. reorder, or interleave) touches: boards SKILL L14/L117/L170/L323 + overview.md ×3 + both commands + both coord agent bodies. Highest blast radius; every literal is test-pinned (§4).
- *Context-scope change* (S7 amended so Low Priority is always evaluated, e.g. alongside Not Started) touches: boards SKILL L170 (S7) + L14's "picked up last" gloss; the other copies are order literals that stay true.
- *Bounded per-tick Low Priority consideration pass* (a new reconciler duty beside the walk) touches: the Reconcile loop section (new paragraph, near L222/L226) + possibly L14's gloss; the walk literals stay byte-identical, which minimizes test churn. Note the S6 spawn ceiling (L244, "ONE new coordinator session per tick") bounds any pass regardless of shape.

### 2. Reconciler agent source and loop file — copies or citations?

Neither carries its own walk/list-order text; both cite the boards skill:

- `.rulesync/subagents/agent-card-reconcile.md` — body (post-frontmatter) says "The RECONCILE loop and its board-write bounds are the /boards skill's Reconcile section — that section is the single authority; this file names your posture, it never restates the section's mechanics" (L175) and repeats the cite at L213. Grep for `Low Priority|Not Started|Rework` finds only L72 (a permissions comment about forge reads). **No drift copy.**
- `.agents/loops/card-reconcile.md` — body (L46) delegates: "load the boards skill and run exactly one Reconcile iteration per its Reconcile section". **No walk text, no list order.**

Consequence for the loopFingerprint law: a change confined to the boards skill source (+ agent/commands/rules sources) regenerates `.opencode/` mirrors via `rulesync generate` and forces **no loop-file body edit** — so **no loopFingerprint rotation** (`.agents/loops/card-reconcile.md` L41-43: body edits rotate the approved fingerprint). If the planner decides the loop file itself must say something new, that is the owner re-approval leg — record it as such in the plan.

### 3. Live board state (probe 2026-12-19, `dev-boards` MCP, board `TNQJ2BrXenZovngTS` "AI-Dev")

- **Low Priority**: id `M4JS9LfaypJbB97At`, **In Process swimlane** — it IS in the walk's swimlane. **40 cards**, top of list are renovate tracking cards ("Update gotenberg/gotenberg Docker tag to v9.16.0 (renovate PR #409)", … #408, #407, #406, #405 — head-insert order).
- **Not Started**: id `XhDyShvuwhGWzWH2z`, In Process — **1 card**: "Pipeline Control card — reconcile concurrency cap + active pipelines". This is the drifted control card (the skill's control-card law, boards SKILL L228, says the `Pipeline Control` card lives in **Inbox**, Backlog swimlane — this copy sits in Not Started). It is the concrete mechanism behind "Not Started always held a card": as long as it is eligible, S7 never enters Low Priority.
- **Rework**: id `y9tsvb3AguKWhzCoF`, empty.
- Board drift beyond the ask: live In Process also carries **Test, Resume Later, Awaiting Answers, Timeout**; "Resume Later" appears nowhere in the boards skill's 2026-11-01 list enumeration (L14) — the enumeration is context-never-freeze by its own law, so this is tolerable, but a planner touching L14 should not "fix" it.
- Contradicting text for a change: L14's "(deprioritised work — picked up last)" stays compatible with most shapes (a bounded consideration pass keeps "picked up last" true; a walk reorder breaks it). No text says Low Priority is *never* considered — the walk nominally includes it; only S7's fall-through starves it.

### 4. Validation surfaces pinning this text

- **`rulesync generate --check`** — generated mirrors must stay current (`.opencode/skills/boards/SKILL.md`, `.opencode/agents/*`, `.opencode/commands/*`, `AGENTS.md` from `.rulesync/rules/overview.md`). Pinned in CI-adjacent suites (e.g. `tests/ad-273/surface.sh` t5, `tests/ad-286/surface.sh` t6).
- **`tests/agent-board-coord/rulesync-surface.sh`** — c10 (L1067-1073): `order.py` asserts first-occurrence order Rework < Not Started < Low Priority inside the "Card pickup" passage of `$SKILL_GEN` (`.opencode/skills/boards/SKILL.md`, vars at L127-129); c16 (L1305-1310): the literal `Rework → Not Started → Low Priority` must be present in the agent body (`agent-board-coord-local.md`) and `/pipeline-boards` command.
- **`tests/agent-board-coord/agents-md.sh`** c3 (L252-253): same literal pinned in agent files.
- **`tests/cf194/c09-boards-prose.sh`** — pins "S7 Not Started drains" via pattern `entered only when Not Started is empty` occurring **exactly once** in both `BOARD_SRC` and `BOARD_GEN` (single-authority law, lib.sh L28-29). **Any reword of the S7 sentence fails this test unless the test is re-pinned in the same change.**
- **`tests/ad-298/surface.sh`** — t3 (L234-258): the Reconcile write-bounds sentence must name Low Priority card creation with the never-claims/never-pickup tail; t4 (L263-271): the Follow-up Destination exception pins 'Low Priority' + 'renovate' + the three non-transfers + AD-298 cite; t7 (L345-353): `pipeline-role-dependency` must carry the queue/walk reconciliation with the AD-298 cite.
- **`tests/wekan-mcp/create-card-position.sh`** (L928): a live-probe record must name all three walk lists ('Rework', 'Not Started', 'Low Priority').
- **`tests/cf90-ledger/surface.sh`** t4 (L199): NEGATIVE pin — the runbook must NOT send ledger cards to Low Priority (destination law; separate axis, unchanged by this ticket but adjacent text).
- **`tests/wekan-board-provision/fixtures/*.json`**: Low Priority present in every expected board snapshot — provisioning shape, unaffected by prose changes.

### 5. Renovate-sweep interplay (how today's text reads)

- Boards SKILL **L226** (The renovate sweep, AD-298): the reconciler creates a card in **Low Priority** per untracked renovate PR; tracked-check is a text-scan of the Low Priority list itself.
- Boards SKILL **L724** (Follow-up Destination): the AD-298 named exception — renovate cards land in Low Priority "because **coord pickup IS the consumption mechanism there** (no gating label; the created cards self-describe the work)". This sentence asserts a consumption path that S7's fall-through currently starves — the owner's ask is, in effect, making this sentence true.
- Counter-posture: `pipeline-role-dependency` **L21** and `agent-dep-mgr` L468 call the same cards "a tracking artifact of this walk, never a second work list", with the forge PR read authoritative and the walk allowed to read the queue for dedupe only. If Low Priority cards become genuinely pickup-able, the planner must decide how these two postures coexist (e.g. the renovate tracking cards stay non-eligible by some marker vs. the dep-mgr wording widening). The live top-of-list evidence (40 renovate cards, §3) makes this the ticket's sharpest design question.

### Probes run

- `dev-boards` `list_boards` / `list_swimlanes` / `list_lists` / `list_cards_in_list` on board `TNQJ2BrXenZovngTS` (read-only; `readonly-global-wekan` was DNS-unreachable from this session — `mcp-mcp-wekan-readonly-headless.default` ENOTFOUND — `dev-boards` answered everything needed).
- Repo greps/reads as cited above; no mutations.