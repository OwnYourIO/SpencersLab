# EXPLORE — AD-415: reconciler spawn routes Coord=Dep Mgr cards to agent-dep-coord

Scout section (agent-explore, 2026-12-20). Grounding for: owner ruling 2026-12-20 — when a card's `Coord` dropdown is set to Dep Mgr, the reconciler's spawn must set the initial session's agent to `agent-dep-coord` instead of the `agent-board-coord` default. Edits live in `.rulesync/` sources only, then `rulesync generate`. Branch checked: `ad-415-chore-reconciler-spawn-coord-dep-mgr` (not main) via `git branch --show-current`.

## 1. Named-scope surfaces (exact anchors, current text quoted)

### 1a. `.rulesync/skills/boards/SKILL.md` — Reconcile section

**Spawn contract paragraph — L250** (one long paragraph; the role-selection sentence inside it):

> read the checked Lifecycle `Deployment` bit for the role the new session takes — **prefer `agent-board-coord` by default (owner directive 2026-12-14)**: checked ⇒ the PR end-state lane; unchecked ⇒ still `agent-board-coord-pr` unless the card or launch explicitly asks for the commit-only `agent-variant-coord` — resolve the successor chain before any spawn (M2: ...)

- The paragraph enumerates the routing inputs the spawn reads today: routing dropdowns (Model cells) via `pipeline-models`, the Model(s) checklist fallback, the Lifecycle `Deployment` bit, the `Provider:` label. **It does NOT read the `Coord` dropdown anywhere** — that read is net-new.
- **Stale-name observation for the planner:** the same sentence names `agent-board-coord-pr`, a name RETIRED by AD-386 C04 (2026-12-19; corroborated in `.rulesync/skills/agents-sync/references/permissions.md` L40: "`agent-coord-pr` and `agent-board-coord-pr` row 102 — both retired 2026-12-19 by AD-386 C04"). Whoever rewrites this sentence should fix the stale name in the same pass or leave a deliberate record — planner's call.
- The paragraph's `POST /api/session` body carries `agent` + `model` + `location` + small `metadata` (card id, cardNumber, slug, parent, provider answer, "which coord role") — the `agent` field is where the dep-coord routing lands.

**"Creation roster and verbs" paragraph — L277**, full quote:

> **Creation roster and verbs (grant facts, cf-197 Q2).** Those two are the whole set this role creates — `agent-board-coord`, `agent-variant-coord` — every one TOP-LEVEL through its session-API rows (the deploy follow-up is not in this set: the spawned coord launches its own step-10 deploy watcher). It holds no in-session `subagent` privs and gains none (`subagent` is denied at its baseline). Its `pipeline_*` rows are `pipeline_status` and `pipeline_reconcile_state` alone; `pipeline_claim` and `pipeline_release` stay ungranted, which is the never-claims law above read as rows. The `re-point` leg (AD-351 C01) rides the reconcile row: it re-points a card's tracked session row with supersession forensics — never registers a run — so the rows stay exactly two.

"Those two are the whole set" becomes false the moment `agent-dep-coord` joins the roster — this paragraph must move with the spawn contract.

**Fleet usage table — L202-220** (context, likely no change per the ticket's exclusion, but two facts the planner should see):
- L208: `| agent-board-coord | the board-driven family — the reconciler's spawn roster | coord grants + board surface |` — the phrase "the reconciler's spawn roster" is attached to `agent-board-coord` alone.
- The table has **no `agent-dep-coord` row** (neither does the third full-table home `pipeline-role-plan`, L50-67; only `pipeline-role-coord` L91 carries it). If the table is touched at all, adding the row is the parity move — planner decides (ticket says fleet-usage hits are excludable).

**Dep-card carve-out — L228** (context, no change expected): the renovate sweep paragraph already stamps sweep-created dep cards with "`Coord` dropdown set to `Coord: Dep Mgr` (option resolved live by name, never a hardcoded option id) and the `Pipeline: Dependencies` label" — the tracking value AD-415 consumes as routing signal already exists board-side.

**L765** (context): agent-board's kickoff-authority paragraph — "running the Reconcile section's spawn contract (cited, never restated here) with `agent-board-coord` the default". Agent-board's OWN direct-spawn default, not the reconciler's; changes only if the owner wants the two spawn surfaces consistent (planner/coord call).

### 1b. `.rulesync/subagents/agent-card-reconcile.md` — "Spawn roster and engine verbs" section, L200-207

Bullets L204-205, full quote:

> - `agent-board-coord` — the DEFAULT coordinator (owner directive 2026-12-14): the spawn for every pickable card unless the card or launch explicitly asks otherwise; a checked `Lifecycle` `Deployment` bit keeps the PR end-state depth (remote build/test).
> - `agent-variant-coord` — the commit-only variant, only when the card or launch explicitly asks for it. Variant selection is single-authored in the /boards spawn contract.

Followed by L207: "No other agent is launchable here — ... `subagent` is denied at your baseline and stays denied — you create sessions, you do not run subagents." A third roster bullet (or a routing clause inside the first) is the edit shape here. Note L202 cites the boards skill's spawn contract as single authority ("both mechanics are single-authored there and cited here, never restated") — the bullet should stay a citation-shaped summary.

Context inside the same file: L187 carries the dep-card carve-out cite (`Coord: Dep Mgr` + `Pipeline: Dependencies` tracking values, AD-379 Q4) — the reconciler already knows the value; AD-415 adds the consume-as-routing-signal leg.

### 1c. `.rulesync/rules/overview.md` — the spawn-roster sentence, L471-477

> walks `Rework → Not Started → Low Priority`, pre-filters candidates by registry and **Executing** membership, and spawns a fresh TOP-LEVEL `agent-board-coord` session per pickable card — the commit-only `agent-variant-coord` only when the card or launch explicitly asks for it (owner directive 2026-12-14; the checked Lifecycle `Deployment` bit keeps its PR end-state depth and its deploy-fixer meaning), setting its model tiers from the routing dropdowns ...

This is THE spawn-roster mention in rules (→ generated `AGENTS.md`). Other `agent-board-coord`/`agent-dep-coord` hits in overview.md are context-only: L22 (gate script path), L185/L201/L211 (agent-family description), L214 (hourly-gate name count), L240 + L646 (agent-board spawn / coord-family permission paragraphs).

### 1d. `agent-dep-coord`'s own definition — EXISTS, untouched

`.rulesync/subagents/agent-dep-coord.md` — present, `name: agent-dep-coord` (L4), `mode: primary` (L7). Its subagent rows (L432-447): `subagent * deny`, then exactly TWO allows — `agent-deploy` (L438-440) and `agent-dep-mgr` (L445-447); the `## Callable subagents` section (L527-534) mirrors exactly those two ("Two rows, nothing else"). No change needed for AD-415 — it is already spawn-ready as a target.

## 2. Every OTHER `.rulesync/` place stating the reconciler spawn roster / naming agent-board-coord as reconciler default

From a full `.rulesync/` grep of `agent-board-coord` (38 matches) + `Creation roster` + `spawn roster` phrasing:

| File : line | What it says | Verdict |
|---|---|---|
| `.rulesync/skills/agents-sync/references/permissions.md` : L29 | the `agent-card-reconcile` matrix row: "its creation roster is exactly `agent-board-coord` / `agent-variant-coord` (the card's checked `Lifecycle` `Deployment` bit picks the variant) plus the post-final-review `agent-deploy`, all created TOP-LEVEL through the session-creation API rows" | **Spawn-roster statement — candidate surface.** Not in the ticket's named scope; planner decides. (Also note the sentence's "plus the post-final-review `agent-deploy`" leg reads against the retired deploy-spawn path — if touched, reconcile with the coord-launches-everywhere law.) |
| `.rulesync/subagents/agent-board.md` : L151 | agent-board's OWN kickoff-spawn paragraph: "The default coord is `agent-board-coord` (owner directive 2026-12-14); the commit-only `agent-variant-coord` only when the card or launch explicitly asks" — cites the boards spawn contract as single authority | **Context, likely no change** — a different spawn surface (agent-board, not the reconciler); consistency is the coord's call |
| `.rulesync/skills/boards/SKILL.md` : L765 | same agent-board default inside the boards skill | **Context, likely no change** (same reasoning as above) |
| `.rulesync/skills/pipeline-role-coord/SKILL.md` : L3, L77, L89-91 | coord-family description + single-source law + fleet row incl. `agent-dep-coord` | **Context, no change** — role contract, not spawn roster; already knows dep-coord |
| `.rulesync/skills/pipeline-role-plan/SKILL.md` : L55 | fleet table row for agent-board-coord | **Context, likely no change** (fleet-usage table) |
| `.rulesync/commands/pipeline-boards*.md` : L4/L6 | command `agent:` operand — the /pipeline-boards command targets agent-board-coord | **Context, no change** — command operand, not reconciler spawn |
| `.rulesync/skills/pipeline-push-pr/SKILL.md` : L16, L40 | push-carrier roster + historical row citations | **Context, no change** |
| `.rulesync/skills/agents-sync/references/permissions.md` : L25-27, L59, L120, L328, L516, L543 | permission-matrix facts (coord rows, git floor, test citations) | **Context, no change** |
| `.rulesync/rules/overview.md` : L22, L185, L201, L211, L214, L240, L522, L646 | family description / gate / permissions prose | **Context, no change** |

## 3. Generated twins a `rulesync generate` rewrites (existence confirmed)

| Source edited | Generated twin | Exists? |
|---|---|---|
| `.rulesync/skills/boards/SKILL.md` | `.opencode/skills/boards/SKILL.md` | ✓ |
| `.rulesync/subagents/agent-card-reconcile.md` | `.opencode/agents/agent-card-reconcile.md` | ✓ |
| `.rulesync/rules/overview.md` | `AGENTS.md` | ✓ |
| (if permissions.md touched) `.rulesync/skills/agents-sync/references/permissions.md` | `.opencode/skills/agents-sync/references/permissions.md` | ✓ |
| (if agent-board.md touched) `.rulesync/subagents/agent-board.md` | `.opencode/agents/agent-board.md` | ✓ |
| `.rulesync/subagents/agent-dep-coord.md` (NOT edited) | `.opencode/agents/agent-dep-coord.md` | ✓ (untouched by this change) |

`rulesync.jsonc` confirms the target mapping (rules → AGENTS.md, subagents → `.opencode/agents/`, skills → `.opencode/skills/`).

## 4. `agent-dep-coord` in spawn-roster enumerations today

**No.** Grep `.rulesync/` for `agent-dep-coord` (11 matches): its own definition (L4 name), overview.md family/gate/permission prose (L185/201/214/646), `pipeline-role-coord` description + single-source law + fleet row (L3/77/91), agents-sync permissions.md matrix facts (L27/39/41/59), and its own L540 intake prose. It appears in ZERO spawn-roster/creation-roster enumerations — matching the ticket's expectation. `agent-dep-coord` is also absent from both the boards fleet-usage table and the pipeline-role-plan fleet table (§1a).

## 5. Tests that pin the rosters (keep green)

- `tests/agent-narratives/surface.sh` N13 (~L877-889): pins the reconciler file (source AND mirror) roster posture — REQUIRES `agent-board-coord` and `agent-variant-coord` present ("spawn roster lost {tgt}"), REJECTS `agent-dev-deploy-pr`; posture tokens ("ONLY file writes", "HANDOFF-scoped", "launch no subagents", "~3.0 KB") must sit in one bullet ≤700 chars. **Adding** `agent-dep-coord` stays green (presence-only pin) as long as the existing bullets and the posture bullet survive.
- `tests/cf267-spawn-docs/surface.sh` s5: the "Spawn roster and engine verbs" section must exist in both homes and cite location + 1.2 KB ceiling + HANDOFF + the spawn contract; mechanics tokens must not leak in. Section must survive the edit; no name pin beyond that.
- `tests/feat-step10-deploy-watch/surface.sh` t4: the "whole set this role creates" line must not name a deploy agent — `agent-dep-coord` is safe against this guard.
- `tests/ad-298/surface.sh` t5: era-gated (AD-298 suite, against its own BASE) — `.rulesync/subagents/agent-card-reconcile.md` byte-frozen except the exact AD-386 name substitution. Not a permanent gate on new branches, but it reddens IF that era suite is ever re-run against a tree carrying AD-415's edit; noted for completeness.
- `tests/agent-perms/surface.sh`: pins permission rows (A15/C03 pipeline_* grantees, A22 reconciler frontmatter shape, ROSTER census L3580 — already includes `agent-dep-coord`). AD-415 changes no permission rows, so unaffected unless the planner touches frontmatter.
- `tests/card-reconcile/surface.sh` r4: pins the gate script's nine-name liveness set — out of scope (gate script untouched).

## 6. The `Coord` field / option spelling

- `scripts/provision-board.py` CUSTOM_FIELD_SPEC L298-303: `{"name": "Coord", "type": "dropdown", "options": ["Board PR", "Local", "Dep Mgr"], "option_ids": ["coord-board-pr", "coord-local", "coord-dep-mgr"]}`. Comments L272-277/L294-297/L326-327: created board-side 2026-12-19 OUTSIDE the engine (live field id `TJqSSy8QyNxbB4k5Q`), ids are NON-cf259, carried verbatim. So the card's `coord-dep-mgr` is the stored option ID; the display label is `Dep Mgr`; the field name is `Coord`.
- `.rulesync/` references the value only as a STAMP label `Coord: Dep Mgr` (boards SKILL.md L228; agent-card-reconcile.md L187; agent-board.md L147; agent-dep-coord.md L540). **Zero hits for `coord-dep-mgr` (or `coord-board-pr`/`coord-local`) anywhere in `.rulesync/`** — grep confirmed. The boards law for consuming such fields (SKILL.md L228): option ids resolved LIVE by name via `list_custom_fields`/`get_custom_field`, never hardcoded — the spawn contract's new Coord read should follow the same shape.
- `tests/wekan-board-provision/surface.sh` L788 pins the three live ids (`COORD_IDS = ["coord-board-pr", "coord-local", "coord-dep-mgr"]`) — provision spec, untouched by AD-415.

## Open questions for the planner (not scout answers)

1. Does the Coord-dropdown routing outrank or compose with the Lifecycle `Deployment` bit and the variant-ask clause (e.g. Coord=Dep Mgr ⇒ agent-dep-coord regardless of Deployment bit?), or does it slot in as a third branch? The owner ruling text ("set the initial session's agent to `agent-dep-coord`") reads as an override, but the composition with the existing default/variant sentence is a ruling detail the card should pin.
2. Whether `agent-dep-coord` runs commit-only posture on the reconciler lane (it is commit-only by definition, AD-379 Q5) — i.e. does the checked `Deployment` bit/PR end-state depth apply to a dep-coord spawn at all.
3. Whether to sweep the fleet-usage tables (boards SKILL.md L202-220, pipeline-role-plan L50-67) with an `agent-dep-coord` row in the same pass, and whether to fix the stale `agent-board-coord-pr` name at SKILL.md L250 while the sentence is being rewritten.
