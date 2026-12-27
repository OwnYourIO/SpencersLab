---
name: agents-models
description: Model routing contract — the Routes section (the route-centric alias table agents call verbatim, the agent-type→route map, discovery-first procedure, launch and confirmation rules; the only place a model id literal lives), the class-lane priority floors, research multi-provider policy, the post-relocation topology and the retired routes with dates. MUST-loaded by the coord variants; never auto-selected.
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

# Models for subagents — Routes, not ids

Model routing is split by audience, and this file is where the two halves meet (the split cf-178 settled after a silent lane move made a hardcoded id unlaunchable fleet-wide — the owner ruling recorded at D35):

- **Callers never hardcode an id.** A launcher names a tier pick (`gpu-ai/Small`, `gpu-ai/Medium`, `gpu-ai/Large`, `gpu-ai/Experiment`) or names nothing and inherits. Only the owner, editing a client config, writes an id literal. **Dated 2026-12-22 (AD-441 C03): the `route:*` alias surface is retired — the 77 agent-based rows are removed from `charts/litellm` and the client catalog; the retirement record below is the only live statement of that removal.**
- **This file is the only place the radiance/priority ids appear in pipeline prose** (AC1 — the AD-437 C12 route-centric redo named ROUTES in the alias table; the AD-441 C03 retirement removes that table, so the ids survive here only in the dated retirement records, the lane-row law and the owner's favorited catalog). One deliberate exception carries other ids: the three `openrouter/qwen/…` kickoff **picker rows** in `agents-kickoff` (M2-pinned, explicit-choice only). Everything else speaks aliases; a radiance model move is then the front's config edit plus this file's prose, and prose can never drift again.
- **How a route is addressed:** every client — OpenCode, the forge templates, the API — addresses the **bare id** against the provider (`gpu-ai/<bare id>`; a variant as `<id>[variant]`). The compound `<peer>/<model>` spelling is llama-swap's internal peer addressing and is **not** a client format; no pipeline caller anywhere uses it (the fact that made the D35 rename safe to the fleet).
- **A model id is a property of a peer, not of the fleet.** Two peers may serve the same underlying pack under different ids; one peer's rename is invisible to another peer's ids. Never infer a sibling's id from a rename you observed elsewhere.

> **Site facts, read live.** Hosts named below as `<ai-router-front-host>`, `<llama-swap-host>` or `<retired llama-moe host>` are site facts, read live from the control-card `site-facts:` block via the `boards` pointer contract; the `card-runner` plugin defaults are the last-resort fallback. No host is hard-coded in this file.

## Alias table — the routes, called verbatim

The table is the **77-row grammar**: the 70-row grid of 2026-12-13 (owner rulings D-P34/D-P35; the backend column re-targeted the same day by owner rulings D-P40/D-P42 — see the dated note under the table) — the ten bases `coord`, `explore`, `research`, `plan`, `test`, `code`, `dev`, `review-full`, `deploy`, `debug` in the owner's role order (dated 2026-12-17, AD-296 owner ruling Q11: the base `review` was RENAMED to `review-full` IN PLACE — a rename, not a growth, 11 bases and 77 rows before and after, the owner's order keeps its bytes with `review-full` sitting where `review` sat, and the seven old keys ride the dated retirement row below), each carrying the variants `-low`, `-high`, `-urgent`, `-interactive`, `-hard`, `-easy` — grown by one dated addition on 2026-12-14: the eleventh base `review-chunk` with its own seven keys, appended last so the owner's cf-205 role order above keeps its bytes (cf-259 owner ruling Q12 / DECISIONS D18). **Every row is a `route:<name>` ALIAS — call it verbatim against the `gpu-ai` provider.** Row identity is the route, never a served id: callers address the bare alias, resolution happens front-side (the router config behind `<ai-router-front-host>` maps every `route:*` group to its lane row), and callers never write ids (cf-178 D35; the T1 flip of 2026-12-14 made the alias surface the shipped call path — the cf179 c3 "raw ids on both sides of T1" law retires with the owner's REWORK ruling). The table opens `route:coord`, and the `(hosted)` row stays the table's ceiling. The pack words (long-context / q435) name the RESEARCH R1 §1 vocabulary-and-ladder FAMILIES the cells' effort words and rungs belong to; the backend a leg rides is the Lane rows section's prose, and the rung figures inside the cells are the engine `priority` rungs, not the served windows. **Dated 2026-12-22 (AD-437 C12, owner REWORK ruling 44): the old "Resolves to `gpu-ai/<served-id>`" column is retired — this alias table is routes-only.** Two cells keep a raw-id spelling as backend-read pins, graded row-by-row against the chart render: the `plan` and `code` base rows; every other row carries the backend fact as leg/pack prose.

**How the card's difficulty/effort words load (dated 2026-12-22, AD-437 C12):** the `Model Map` word and the nine `Model: <role>` dropdown words COMPOSE the route NAME at spawn — the role's grammar base plus the word's difficulty/tier suffix (`Hard` → `route:<role>-hard`, `Urgent` → `route:<role>-urgent`, …) — never a stitched difficulty+tier name (the rejected D-P32 class) and never an id. The resolution law's single home is the Board routing dropdowns section below: cross-cite, no second copy.

**Dated backend note (2026-12-13, cf-205 C13, owner rulings D-P40 + D-P42):** 40 rows (the long-context-pack cells: the six long-context-family roles' base/tier cells + every `-hard` cell) resolve to `gpu-ai/qwen3.8-flash-next-radiance-tp1`, the reconfigured TP1 524k lane (D-P42 — same 524288 rung, the flash vocabulary carries, same pack family); 30 rows (the q435-pack cells: the four q435-family roles' base/tier cells + every `-easy` cell) resolve to `gpu-ai/swift-qwen4-35b-radiance-tp2` (D-P40 — same 1048576 rung, the TP2 leg over the TP1 leg by the owner's addendum). No grammar row stays on the q435 or the long-context TP2 served id: those backends keep their router lane rows and their chain roles with zero route consumers — per owner ruling, NOT omission (D-P42). LOUD: both legs are PARKED (replicas 0) — these routes answer the loud 502-class on the llama-swap path and the cooled 429/502-class on the router until the OWNER boots them (the D-P44 switch set is the owner's own leg; the alias surface is inert pre-T1 anyway — authoring truth per owner law). **Dated 2026-12-14 (cf-259 Q12 / DECISIONS D18): the eleventh base moves these two figures to 41 + 36 — six of `review-chunk`'s cells ride the Swift-TP2 leg on the card's review-easy steer and only its `-hard` cell joins the flash-TP1 leg.** **Dated 2026-12-21 (AD-437 C05, owner card): the TIER SWAP moves the backends beneath the same two legs — the Fast leg (the 41 top-rung rows, long-context pack) now rides `gpu-ai/swift-qwen4-35b-radiance-tp1` at the 1048576 rung, and the Smart leg (the 36 rows, q435 pack) rides `gpu-ai/swift-flash-radiance-tp2` at 524288; the chain terminal is `lane:swift-tp1-1m` (Q4 CONFIRMED). The pack words in the cells are the R1 vocabulary families the cells' effort words and rungs belong to — unchanged by the swap (the retarget moves backends, not row-to-pack grammar), and the then-resolves-to column was at that date the graded truth (read row-by-row from the render).** **Dated 2026-12-22 (AD-437 C12, owner REWORK ruling 44 + the C09 rung revert): backend truth as the front ships it — every route row again DECLARES the 1048576 window (the owner's "Those should all remain 1m" revert), the 41 Fast-grammar rows resolve on the swift-TP1 lane `lane:swift-tp1-1m` (UP at replicas 1 — this supersedes the LOUD-parked sentence above for that leg), and the 36 Smart-grammar rows on the parked `lane:swift-flash-tp2-524k` (the lane row itself still serves 524288 by its boot print — its boot stays an owner leg). The raw-id spellings in the dated sentences above stand as backend HISTORY; the table itself now lists routes (only the two backend-read cells keep a live id).** **Dated 2026-12-22 (AD-437 round 3, owner rulings RQ2 = F4 + RQ3 = retarget, DECISIONS :52/:53 — C14 shipped; the two-clause shape above is the pre-F4 record): the 77 `route:*` names are no longer `model_list` rows — they are `model_group_alias` keys onto 77 renamed `impl:route:*` groups carrying each row's `reasoning_effort` / `extra_body.priority` / 1048576 bytes (callers still say `route:*` verbatim — the call law is unchanged; row identity moved to the impl class). And the 36 Smart routes do NOT resolve on the parked `lane:swift-flash-tp2-524k` any more: they ride the owner-designated WORKING lane `lane:flash-tp2-524k` through its `&leg-smart-live` anchor, the parked-lane clause above standing as dated history; the 41 Fast groups stay on `lane:swift-tp1-1m`. The declared-vs-served seam (Smart groups declare 1048576 over a lane serving 524288) is the owner-ordered RQ2+RQ3+C09 shape — an overlong Smart request passes the router and dies at the backend, no hop (the 3-entry fallback map unmoved); boot prints plus the owner probes are the receipts. The fleet radiance engine pin is 2.12.0 by the owner directive of the same date (RQ6, DECISIONS :55).** **Dated 2026-12-22 (AD-437 RQ8, owner ruling DECISIONS :59 — the F4 alias clause above is same-day dated history): the 77 `route:*` names are back as `model_list` rows — plain `route:x` groups carrying each row's `reasoning_effort` / `extra_body.priority` / 1048576 bytes DIRECTLY — and `model_group_alias` holds only the 4 trio renames (raw served id → lane row), no route key among them. The call law is unchanged: callers still say `route:*` verbatim; the group itself is the routing row and readers grade it directly (c2 direct resolve). RQ3's retarget stands beside the revert: the 36 Smart groups ride `lane:flash-tp2-524k` through its `&leg-smart-live` anchor, the 41 Fast groups ride `lane:swift-tp1-1m`; the seam, the boot-print receipts and the 2.12.0 pin are unmoved.**

## Alias table — retired with AD-441 (dated 2026-12-22, C03)

**The 77-row `route:*` alias table is retired.** All 77 agent-based rows
are removed from `charts/litellm` (`model_list` falls to the 18-row tier
surface) and from `.opencode/opencode.jsonc` (the gpu-ai map falls from
95 to 19 rows: 4 tier picks + 12 trio + 3 owner floor — the AD-441
follow-up pruned the record-only fourth floor pick). The removal set
is every one of the 11 bases × 7 variants — base plus `-low`, `-high`,
`-urgent`, `-interactive`, `-hard`, `-easy` — for `coord`, `explore`,
`research`, `plan`, `test`, `code`, `dev`, `review-full`, `deploy`,
`debug` and `review-chunk`; the keep set is 0 route rows. Every base
mapped to an agent role, so no route row survives as a role surface.
The dated AD-437 history paragraphs above and below this record are
untouched: they describe what the rows rode before the removal, not a
live surface.

The replacement is the tier surface, called directly against `gpu-ai`:

| Tier pick | What it is |
|---|---|
| `gpu-ai/Small` | the `Small` row — `lane:swift-tp1-1m` (`swift-qwen4-35b-tp1`), 1048576 |
| `gpu-ai/Medium` | the `Medium` three-member `order` failover group — `order: 1` glimmer-q4 (`muse-glimmer-30b-i4r`, 1048576), `order: 2` swift-flash-tp2 (524288), `order: 3` flash-tp2 (524288) |
| `gpu-ai/Large` | placeholder — `openrouter/qwen/qwen3.8-2.4t-a95b`, inert until the owner wires the OpenRouter secret |
| `gpu-ai/Experiment` | `order: 1` the renamed bare glimmer-q8 row (1048576) + `order: 2` the `openrouter/qwen/qwen3.8-27b` placeholder |

Former coord cells, re-expressed in tiers (see the coord/reconcile/
agent-board table in the tier section below): the `route:coord` base
and `route:coord-hard` ride **Medium**; `route:coord-easy` rides
**Small**. Former `route:plan` / `route:code` rendered on the swift-tp1
backend (`gpu-ai/swift-qwen4-35b-tp1`) — the planning lane is **Small**;
the pre-AD-441 prose calling those rows a long-context / flash-TP1 leg
was stale against the render (RESEARCH §4), and no backend-read pin
survives the removal.



**Dated provision note (2026-12-09, cf-179 C04/D16/D19-T1):** the catalog now provisions `route:*` alias rows on the ai-router front (`charts/litellm` config; chart renamed 2026-12-10, cf-179 D33). They are provisioned, not live for clients: every row above keeps its raw served id as its resolution target because all consumers still ride llama-swap, and the alias ids become the targets when the owner's transition card T1 moves the gpu-ai endpoint to ai-router. Launching an alias before that fails discovery — an unconfirmed candidate is skipped with a note and the launch inherits, never a force. **Dated T1-flip rider (2026-12-14, cf-205 C15, owner ruling D-P46): T1 EXECUTED — the `gpu-ai` endpoint is the ai-router front now, so these alias rows are launchable and resolve at discovery. The resolves-to cells stay the raw served ids: the front's own alias table maps an alias to its lane, and a rewrite of these cells to `route:*` targets is a separate owner ruling (Q-E), not part of the flip.** **Dated 2026-12-22 (AD-437 C12, owner REWORK ruling 44): that Q-E rewrite is now RULED — the table reads route-centric and the raw-id spelling survives only in the two backend-read cells and the dated records. A called `route:*` resolves at the front: C10's chart leg (the checksum/config pod annotation) rolls the proxy whenever its config applies, so the mounted file and the loaded roster stay one fact; the wire-400 closure's remaining legs are the owner's roll-probe legs named on the AD-437 card.**

**Resolution is front-side, never from memory.** The pick IS the call; the front's config maps it to its lane. Where a surface still lists candidate ids — the `(hosted)` row — preference order resolves through discovery, never from memory: walk the candidates and stop at the first one discovery confirms at the provider; an unconfirmed candidate is skipped with a note. `fail loud` means: report the failure, never launch a remembered or guessed id and never substitute a "similar" one (cf-181: two clients of one cataloged pair launched a different model each from memory, and an assumed `-long-context` suffix on an unconfirmed id).

Retired alias rows stay with dates — the 2026-12-13 rows are the D-P34 round of the third reopen (the 70-row grammar rewrite; chunks/C11.md):

| Route | Retired id | Disposition |
|---|---|---|
| `route:fn` (retired 2026-12-07) | `gpu-ai/qwen3.8-flash-next-radiance` | never resolves on its own authority — a remembered hit resolves through the ALIAS TABLE above to the served id, never through this row |
| `route:planning` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | superseded by `route:plan` — the grammar base carries the same lane and the same `xhigh` byte; a remembered hit resolves through the ALIAS TABLE above |
| `route:runner` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | the loop row keeps its served literal until the owner's transition — the D17 effective-at-transition ruling of 2026-12-09 stands unchanged (the move is transition card T1's); the recorded T1-successor recommendation is `route:coord`, the reconcile-High lineage; the route itself had no live referent. TRANSITION EXECUTED 2026-12-14 (cf-205 C15, D-P46): the front is live, so the loop-row move is due — the owner's edit, and the loop files stay byte-frozen to every agent run until they make it |
| `route:flash-local` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | the Flash + Local combination IS the fleet-default long-context lane — the rewritten combination bullet in Kickoff picker mapping routes it directly; no plain-flash local route exists |
| `route:dense-local` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-27b-radiance` | no route in the 70-row grammar — the q27 trio rides explicit raw-trio requests only, owner-gated, unless another quant is requested; boot consequences unchanged (the lane rests at `replicas 0` and answers 502-loud until a manual scale-up — accepted at D20) |
| `route:large-context` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | the OLD D15 chain target — C08 re-pointed `context_window_fallbacks` at the lane rows (`lane:524k`/`lane:1m`, the lane law below), so this row had zero live references when it retired; the lane rows serve the same backends |
| `route:urgent` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | standalone tier addressing retired — urgency addresses per role through `route:<role>-urgent`; the composed row on the lane a run needs carries the same rung |
| `route:low` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | standalone tier addressing retired — urgency addresses per role through `route:<role>-low`; the composed row on the lane a run needs carries the stamped 0 |
| `route:interactive` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | standalone tier addressing retired — urgency addresses per role through `route:<role>-interactive` |
| `route:high` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | standalone tier addressing retired — urgency addresses per role through `route:<role>-high` |
| `route:normal` (retired 2026-12-13, D-P34) | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | standalone tier addressing retired — no `-normal` row exists: each role's BASE row IS Normal |
| `route:interactive-q435` (retired 2026-12-13, D-P34) | `gpu-ai/qwen4-35b-radiance` | standalone tier addressing retired — urgency addresses per role through `route:<role>-interactive` (the q435 roles carry the lane's top rung 2) |
| `route:urgent-q435` (retired 2026-12-13, D-P34) | `gpu-ai/qwen4-35b-radiance` | standalone tier addressing retired — urgency addresses per role through `route:<role>-urgent` |
| `route:high-q435` (retired 2026-12-13, D-P34) | `gpu-ai/qwen4-35b-radiance` | standalone tier addressing retired — urgency addresses per role through `route:<role>-high` |
| `route:normal-q435` (retired 2026-12-13, D-P34) | `gpu-ai/qwen4-35b-radiance` | standalone tier addressing retired — no `-normal` row exists: each role's BASE row IS Normal |
| `route:low-q435` (retired 2026-12-13, D-P34) | `gpu-ai/qwen4-35b-radiance` | standalone tier addressing retired — urgency addresses per role through `route:<role>-low` |
| `route:coord-normal` (retired 2026-12-13, D-P34) | `gpu-ai/qwen4-35b-radiance` | the C07 minus-row law is superseded by the uniform grammar: no `-normal` variant exists — `route:coord` sits on the lane's High rung and the base is Normal (D-P34) |
| `route:review` + its six tier cells (retired 2026-12-17, AD-296 owner ruling Q11) | `gpu-ai/swift-qwen4-35b-radiance-tp1` / `gpu-ai/swift-qwen4-35b-radiance-tp2` (the review-full family's legs) | RENAMED in place to `route:review-full` + its six tier cells — the whole-plan reviewer's name; a rename, not a growth (11 bases / 77 rows before and after): the seven new keys sit in the ALIAS TABLE above in the same base slot, and the chart, the client catalog and the golden config moved in the same commit as this row |

- The `gpu-moe` provider rows → retired 2026-11-28 (`<retired llama-moe host>` went dark fleet-side with the batched-Q7 collapse; cf-160).
- The `qwen3.8-27b-vllm` lane → retired 2026-11 (cf-143 C01 disable, owner Q3 ruling); its rows return only when the owner re-enables the lane.

The fleet default has NO dedicated alias: blank Model(s) means **inherit** — pass no `model` (launch rules below). **Dated 2026-12-22 (AD-441 C03): the `route:*` rows are retired; everything not inheriting names a tier pick (`gpu-ai/Small` / `Medium` / `Large` / `Experiment`) or inherits.**

## Tier models — direct tier addressing (dated 2026-12-22, AD-441 C03)

Call a tier directly, against the `gpu-ai` provider, as `gpu-ai/Small`,
`gpu-ai/Medium`, `gpu-ai/Large` or `gpu-ai/Experiment`. The called law
above stands: callers never hardcode a served id and address the bare
name against the provider — a tier name is a `model_list` group on the
ai-router front, not an id. The 77 agent-based `route:*` rows are
removed (see the alias-table retirement record above); the tier picks
replace them, and every surviving row is literal and unanchored.

- Small: `lane:swift-tp1-1m` (swift-tp1, UP at replicas 1) — 1048576
  served.
- Medium: a three-member `order` failover group, unanchored and
  Git-owned so a future backend change can be made dynamically via
  API/MCP — `order: 1` glimmer-q4 (`muse-glimmer-30b-i4r`, 1048576,
  `xhigh` proven live by the q4 boot print), `order: 2`
  swift-flash-tp2 (524288), `order: 3` flash-tp2 (524288). Only
  glimmer-q4 is up (q4 replicas 1, q8 replicas 0 after AD-441 C02);
  the failover members rest at replicas 0.
- Large: placeholder — `openrouter/qwen/qwen3.8-2.4t-a95b`, inert
  until the owner wires the OpenRouter secret.
- Experiment: `order: 1` the renamed bare glimmer-q8 row
  (`muse-glimmer-30b-i8`, 1048576) + `order: 2` the
  `openrouter/qwen/qwen3.8-27b` placeholder, likewise inert without
  the secret.

Pick Small for speed and full 1M context; pick Medium for depth.
**Dated 2026-12-22 (AD-437 round 6 follow-up, history): Smart then
rode glimmer-q8, whose former `lane:flash-tp2-524k` seam — declared
1M, serving 524288, overlong requests dying at the backend — was
gone. That seam and the Fast/Smart names are both retired now;
Medium's primary is glimmer-q4, not q8.**

### Large / Experiment placeholder semantics (dated 2026-12-22, AD-441 C03)

Large and Experiment ship as placeholder rows, not documented-only
intent. Large is one row, `openrouter/qwen/qwen3.8-2.4t-a95b`; the
Experiment `order: 2` member is `openrouter/qwen/qwen3.8-27b`. Both
cloud members carry `api_key: os.environ/OPENROUTER_API_KEY`, omit
`max_input_tokens` (Q-V2: no window ships before a probe) and carry
no `reasoning_effort` byte (the cf-259 precedent: none until the word
set is probed — RESEARCH §3 records `variant xhigh` for both picks,
unproven live). They are inert until the owner wires the OpenRouter
secret. Down the road: wire the secret, probe effort words per pick,
then confirm the placeholder windows — no chart shape change is
needed. The local members keep their windows (glimmer 1048576).

### Coord / reconcile / agent-board default-easy-hard table

Thinking level `xhigh` is assumed (adjust later) — proven on glimmer
and swift, template-grounded on flash. Source: RESEARCH §4,
re-expressed in tiers after the route removal.

| Role | Default | Easy | Hard | Thinking level |
|---|---|---|---|---|
| **coord** (coord family) | `Medium` (glimmer-q4 primary, `high`, priority 2 — former `route:coord`) | `Small` (swift-tp1, `high`, priority 2 — former `route:coord-easy`) | `Medium` (`xhigh`, priority 3 — former `route:coord-hard`) | `xhigh` (assumed; `high`/`xhigh` both proven on glimmer and swift) |
| **agent-board** (planning lane) | `Small` (swift-tp1, `xhigh` — former `route:plan`) | `Small` (`high` — former `route:plan-easy`) | `Medium` (`xhigh` — former `route:plan-hard`) | `xhigh` (proven on both backends) |
| **reconcile** (`agent-card-reconcile`, runner lane) | Loop frontmatter literal `gpu-ai/qwen3.8-flash-next-radiance-long-context` (`.agents/loops/card-reconcile.md:5`) — **retired served id** (lane renamed to `radiance-flash-tp2`, served id now `qwen3.8-flash-next-tp2`) | n/a (no easy/hard cells; the reconciler spawns on the runner's own lane) | n/a | **UNPROVEN** — the literal names a dead id, so no backend is addressed; if the owner re-points it, the flash family takes `xhigh` (template-grounded) — but the flash lanes rest at replicas 0, so it stays unproven until a boot print lands |

Reconcile law (recorded, never acted on): `.agents/loops/card-reconcile.md`
is byte-frozen for every agent run — a body edit rotates the approved
`loopFingerprint`; the `model:` row moves only by a fresh owner ruling.
The rename does not touch it.

## Agent types → routes — every roster role resolves (dated 2026-12-22, AD-437 C12, owner REWORK ruling; **retired with AD-441 C03, dated 2026-12-22**)

**Dated 2026-12-22 (AD-441 C03): the 77 `route:*` rows this map resolved are removed.** Launches now name tier picks (`gpu-ai/Small` / `Medium` / `Large` / `Experiment`); the coord and agent-board rows below are re-expressed in tiers, and the rest of this map is dated history of the retired grammar, kept so the pre-AD-441 addressing is auditable. The coord/reconcile/agent-board default-easy-hard table in the tier section above is the current-truth replacement.

The eleven grammar bases carry ROLE names; an `agent-*` role in `.agents/agents/` whose name matches a base resolves there with no extra row — `agent-explore` → `route:explore`, `agent-research` → `route:research`, `agent-plan` → `route:plan`, `agent-test` → `route:test`, `agent-dev` → `route:dev`, `agent-review` → `route:review-chunk` on a chunk diff and `route:review-full` on the generic whole-plan run (its FINAL whole-plan review rides `route:plan`, the launch-rules law), `agent-deploy` → `route:deploy`. The roles with no same-name base resolve through the map below, which enumerates from the roster, not from memory — every pipeline agent answers from the ALIAS TABLE or from this map, and either way it answers with a route name, never an id:

| Agent type (no same-name base row) | Launches on | Reading |
|---|---|---|
| `agent-board-coord` · `agent-variant-coord` · `agent-dep-coord` | `gpu-ai/Medium` | the coord family — the run's own brain rides the coordinator default. Dated 2026-12-22 (AD-437 C23): the coord base and `-hard` rows rode Smart, `-easy` rode Fast. **Dated 2026-12-22 (AD-441 C03): base and hard ride `Medium`, easy rides `Small` (tier section table)** |
| `agent-board` | `gpu-ai/Small` | the board-intake assistant — card ops, board reads and light planning are planning-lane work. **Dated 2026-12-22 (AD-441 C03): former `route:plan` (planning lane, swift-tp1); hard rides `Medium`** |
| `agent-dep-mgr` | `route:dev` | the owner's ruling names this row as the map's example: the nightly renovate follow-up worker launches on the dev lane (dated 2026-12-22, AD-437 rework — supersedes AD-296 C12 brief M's code-tier rider; the dev row above records the move, no twelfth base is minted) |
| `agent-fuser` | `route:plan` | cross-run comparison whose deliverable is a fusion PLAN — planning-lane work |
| `agent-card-reconcile` | the runner lane — not a route row | the scheduled reconciler runs on the loop frontmatter's byte-frozen `model:` literal (`.agents/loops/card-reconcile.md`, owner-gated: this line RECORDS the lane and never moves it); the retired `route:runner` row keeps the dated record, and the recorded T1-successor recommendation there is `route:coord`. The Spawned runs section owns the spawn-scoped law |

## The role/difficulty/urgency grammar — how a name resolves (dated 2026-12-12, restated 2026-12-13 for the 70-row grammar — cf-205 owner rulings D-P1/D-P10/D-P12/D-P18/D-P32/D-P34/D-P35)

The addressable name is two segments: `<role>`, `<role>-<hard|easy>` or `<role>-<tier>`, over the eleven bases **coord, explore, research, plan, test, code, dev, review-full, deploy, debug, review-chunk** (the owner's cf-205 order, with cf-259's eleventh base appended last — owner ruling Q12 / DECISIONS D18, dated 2026-12-14; dated 2026-12-17, AD-296 owner ruling Q11: the `review` base was renamed to `review-full` IN PLACE, keeping the order's bytes) × the six variants `-low`, `-high`, `-urgent`, `-interactive`, `-hard`, `-easy` — exactly the 77 ALIAS TABLE rows above. NO `-normal` variant exists (the base IS Normal, D-P34) and no difficulty×urgency combo is authored (the owner plays those later; the 90-row rejection of D-P32 stands). Every leg of a name is ROUTE- or ALIAS-addressable — a name is never an id, and no name becomes an alias by assembly: only the ruled grammar is alias rows. `review-chunk` is the first two-segment base, so a name reads as the LONGEST base it starts with plus one optional variant suffix — `review-chunk-easy` is the base `review-chunk` at `-easy`, never a split at the base's own hyphen (the cf-259 C03 lesson; the AD-296 rename retired the only prefix collision the longest-base rule guarded against). The client catalog spells each row as a picker name — `<Role>`, `<Role> [Low]`, `<Role> [High]`, `<Role> [Urgent]`, `<Role> [Interactive]`, `<Role> Hard`, `<Role> Easy` (the D-P29 picker-name convention, grown to the 70 picks by D-P34 and to the 77 by cf-259's eleventh base, which spells `Review-chunk`; the AD-296 rename's family spells `Review-full`) — one row, two spellings.

- **role + difficulty → one ALIAS TABLE row above** (`route:<role>`, `route:<role>-easy`, `route:<role>-hard`). The **base form is that role's DEFAULT**: naming a role alone resolves its `route:<role>` row, which is the "defined model" the card asks for — doctrine-compliant because it stays a route, so no agent definition gains a `model:` row (D-P5/D-P18; `tests/cf178-model-routes` R1/R7 pin the agent files model:-free, and cf-178 D35's "callers never hardcode an id" law calls a hardcoded default exactly what broke the fleet). The per-role lane and effort byte are the D-P35 matrix: each base copies its legacy row's bytes (plan carries the retired planning row's long-context `xhigh`; explore/research long-context `medium`; code long-context with the effort omitted so the lane default answers), `-easy` switches to the q435 pack at `high`, `-hard` to the long-context pack at `xhigh` (dated 2026-12-13, D-P40/D-P42: the packs ride the Swift-TP2 and flash-TP1 legs — the Lane rows section names those legs' backends in prose; the AD-437 C12 route-centric rework ruling retired the table's raw-id column) (D-P10: the card's `flash medium` cell was a typo — the byte is `xhigh`; `plan-hard` is intentionally byte-identical to its base).
- **urgency addresses PER ROLE** — a session that must carry a role and an urgency at once names the composed `route:<role>-<tier>` row (owner ruling D-P32, 2026-12-12, re-cut by D-P34 on 2026-12-13) rather than trading its role away for a bare tier alias. Eleven roles × {`-interactive`, `-urgent`, `-high`, `-low`} = the 44 tier rows above (D-P34 ruled the ten cf-205 roles at 40; cf-259's eleventh base adds its four tier cells, dated 2026-12-14), each that role's base-row lane and effort byte with the tier's rung stamped, at the role's BASE difficulty. The ten standalone tier aliases (`route:interactive` … `route:low-q435`) retired 2026-12-13 with D-P34 — the composed name stands alone, and the old prose collision (`route:coord-urgent` vs the tier alias `route:urgent`) is gone with it: no standalone tier key survives to collide. Tiers 1/2/3 sit on the SAME engine rung today because Option A collapses {interactive, urgent, high} onto the lane's top rung and {normal, low} onto the stamped 0 (D-P12) — the name-level distinction is honest, engine-distinct ordering would need the owner's Option B ladder re-ruling, declined for this run.
- **the two axes compose CLIENT-side, not in the alias name.** A request's catalog `variants` entry (`body.reasoning_effort: <word>`) sets the effort for that call over the alias default; the tier rides the alias the session launched on. LiteLLM aliases do not compose at runtime (RESEARCH R2 §3), so the difficulty×urgency enumeration stays rejected exactly as D-P32 ruled it and a stitched name (`route:dev-hard-high`) is a defect — the no-composition arm refuses it. **Accepted limit of the role×tier rows, owner-accepted with D-P32 and continued verbatim by D-P34:** a composed DIFFICULTY+tier request rides the role's BASE lane — the client variant changes effort, never lane. So `dev-hard-urgent` needs no row: launch `route:dev-urgent` (the dev base leg, long-context pack) and send the `xhigh` variant; effort arrives, the lane does not move. Want a different lane at a given tier: name the difficulty (`route:dev-hard`), or accept the base lane.

Defaults: **everything Normal**, i.e. no `extra_body.priority` stamp, except the `coord` lineage: `coord`, `coord-easy` and coord's three top-tier rows carry the q435 top rung 2 as their High, `coord-hard` carries the long-context top rung 3, and only `coord-low` drops to the stamped 0 (D-P6, the card's "coord and reconcile agents default to High"; the intake ruling keeps the coord base on High, D-P34). The reconcile runner keeps its served literal until the transition — the dated `route:runner` retirement row owns that record (D17). A blank Model(s) answer stays **inherit** — the grammar adds addressable names, it retires no default. The whole surface is AUTHOR-ONLY until the owner's transition card T1 moves the gpu-ai endpoint to the ai-router front (D-P16): until then no client reaches these aliases at all — the gpu-ai endpoint still rides llama-swap, which serves none of these names, so an alias launch today fails discovery and the run inherits (the dated provision note above is the authority). **Dated 2026-12-14 (cf-205 C15, D-P46): that window is closed — the AUTHOR-ONLY limit lifted with the endpoint move, so an alias launch resolves at the front now; inherit stays the answer only where discovery cannot confirm a candidate.**

The five-tier ladder — each tier answers on the role's own base lane (the serving-class → tier mapping stays the Class-lane model table's alone — this table names tiers and rungs, never board values):

| Tier | Addressing (the role's own base lane) | Engine `priority` rung: long-context / q435 |
|---|---|---|
| 1 Interactive | `route:<role>-interactive` | top / top (3 / 2) |
| 2 Urgent | `route:<role>-urgent` | top / top (3 / 2) |
| 3 High | `route:<role>-high` | top / top (3 / 2) |
| 4 Normal | the role's `route:<role>` — NO `-normal` (the base IS Normal, D-P34) | unstamped 0 / 0 |
| 5 Low | `route:<role>-low` | stamped 0 / 0 |

| Lane (served id) | Settable effort words | Lane default (client sends nothing) | Refused |
|---|---|---|---|
| flash `qwen3.8-flash-next-tp2` | `low` · `medium` · `xhigh` | `xhigh` | `high`, `max` → loud 400 `unsupported_value` |
| 35b `swift-qwen4-35b-tp1` | `low` · `high` · `xhigh` | `high` | `medium`, `max` → loud 400, same shape |

[AD-437 C07 re-key, dated 2026-12-21: the vocabulary follows the PACK family — the flash row keys the fleet-default depth lane's cascaded id (the `…-tp1` flash sibling carries the same pack vocabulary), and the 35b row keys the swift pair's TP1 id: the stock Swift Qwen4-35B-A3B releases are the Qwen4-35B-A3B family's surviving lanes after the card's q435 drop, so the q435-era words carry per the family — the per-lane boot receipt (D-P19) re-confirms on the swift pack.]

The two vocabularies are DISJOINT — no word is legal on both lanes (RESEARCH R1 §1, vendor card + the v2.9.0 boot-probe reading, doubly sourced), which is why a card word like `35b medium` re-spells to `high` and a "default" cell OMITS the key rather than spelling it (D-P11, the D21 no-override idiom). `off` is engine-side thinking-off handling, a client variant word, never an alias default. The per-lane `/server_info` boot receipt is an OWNER probe still owed (D-P19): if a receipt contradicts this table, the table and the C01 lane-vocabulary arm move together in one change.

**Polarity landmine, restated:** the radiance engine is higher-wins since cf-143 — the bigger `priority` is served sooner — while the retired board serving-class NUMBER field ran the other way (1 was the most urgent, `10`+ the background leg; AD-296 Q7, 2026-12-17). The Class-lane model table below stays the single authority for the serving-class mapping; the retired vLLM lane's lower-wins numbers (1/5/9) belong to no live lane, never port them.

The variants `body` shape (top-level `reasoning_effort` on the AI-SDK `openai-compatible` path) is RESEARCH-class INFERRED (R1 §3); the one-capture probe (R1 §5.5) is an owner leg and `chat_template_kwargs` is the fallback the engine reads identically — stated once here, it blocks nothing.

## Lane rows and the D15 context chain — the `lane:<model>[-i4r]-<tp>-<window>` law (dated 2026-12-13, cf-205 owner rulings D-P38..D-P43)

The router-internal lane rows of the ai-router front carry the three-slot law: every name carries MODEL + TP + WINDOW (model ∈ {flash, 27b, 35b}, plus the `swift` tag word for the stock Swift pair per D-P39), and `-i4r` sits in the KV slot ONLY to break a KV-class collision between sibling lanes — never a decoration. The C08/D-P35 table (nine two-part pipe names over a `family|qualifier` split) was ruled a MISREAD by the owner's own later reading (D-P38): the format string it printed was the model|tp|ctx VOCABULARY, not literal names. The pipes retire with this rewrite, hops are hyphenated, and window-only words are dead. The owed PIPE BOOT PROBE is MOOTED BY SUPERSESSION — every name below carries only the colon form the booted router already serves (the `route:*` precedent) — and the ruled hyphen-qualifier fallback never runs; an optional colon-name receipt stays an owner leg, never a gate. The cf-255 Swift pair joins the grammar here (D-P39), closing its dash-era spellings as same-ticket history.

| Lane row | Names | Served window |
|---|---|---|
| `lane:flash-tp1-524k` | the flash pack on a single W7900, YaRN ×2 (D-P41) — zero route rows ride it since the AD-437 C05 tier swap (the Fast leg moved to the swift-TP1 backend); it keeps its chain-source role (524288 → terminal). **Dated 2026-12-22 (AD-441 C03): no route rows remain at all; this lane row is a chain source only** | 524288 |
| `lane:flash-tp2-524k` | the depth lane (ex radiance-long-context; AD-437 C07 rename + Q3 cascade — served id `qwen3.8-flash-next-tp2` — AD-437 RQ9 (owner ruling 2026-12-22, DECISIONS :69): the C21 release rename is reverted, so this lane's release is `radiance-flash-tp2` and host `gpu-radiance-flash-tp2` again; the grammar name and served id are untouched), YaRN ×2 over the trained 262144 — the chain's 262k-hop role successor: zero route rows ride it, chain-source role — **Dated 2026-12-22 (AD-437 RQ3 + RQ8, owner rulings DECISIONS :53/:59): the zero-consumers clause above is the C05-era dated history — the 36 Smart plain `route:x` groups ride this lane through its `&leg-smart-live` anchor (the groups carry their per-row effort/priority bytes directly, `model_group_alias` holds only the 4 trio renames, readers grade the group directly — c2 direct resolve); the chain-source role stands**. **Dated 2026-12-22 (AD-441 C03): the route rows are removed; this lane row backs the `Medium` `order: 3` member** | 524288 |
| `lane:swift-tp1-1m` | the stock Swift pair, TP1 on a W7900 — the ONE lane the card rescales UP at replicas 1 (the single UP TP1 lane); the chain TERMINAL (AD-437 C05, Q4 CONFIRMED); the 41 Fast-pack route rows resolve on its backend. **Dated 2026-12-22 (AD-441 C03): those route rows are removed; the `Small` tier row rides this backend** | 1048576 |
| `lane:swift-tp2-1m` | the stock Swift pair, TP2 on the R9700 pair — parked; zero route rows ride it since the tier swap | 1048576 |
| `lane:swift-flash-tp2-524k` | swift-flash breakout (AD-401 C04, 2026-12-21; C05 flash-swift→swift-flash rename+524k) — enablement-ready at replicas 0, pack facts PLACEHOLDER (owner/pack-builder leg), GGUF-direct fallback recorded. **Dated 2026-12-22 (AD-437 round 3, owner ruling RQ3, DECISIONS :53 — C14 shipped): NO route-class row rides this backend any more — the C05-era claim "the 36 Smart-pack route rows resolve on its backend" and its C09 rung parenthetical (rows DECLARE 1048576 while this lane serves 524288 by its boot print) stand as that era's record; the 36 Smart `impl:route:*` groups now merge `*leg-smart-live` on `lane:flash-tp2-524k`, and the `&leg-smart` anchor stays as this lane's own params.** **Dated 2026-12-22 (AD-437 RQ8, owner ruling DECISIONS :59): the merge class named above is the plain `route:x` groups — the `impl:route:*` renames and their 77 alias keys were dropped the same day, `model_group_alias` holds only the 4 trio renames, each group carries its per-row effort/priority bytes directly and readers grade the group directly (c2 direct resolve). The RQ3 retarget clause stands unchanged: no route row rides this backend**. **Dated 2026-12-22 (AD-441 C03): this lane row backs the `Medium` `order: 2` member** | 524288 |
| `lane:glimmer-q4-tp2-1m` | Muse Glimmer 30B q4 lane (AD-437 C06, Q1: 1.5 community IQ4R pack) — parked at replicas 0 (Q2 staging gate), R9700-claim-only (the RDNA3 wall). **Dated 2026-12-22 (AD-441 C02/C03): replicas 1 — the `Medium` `order: 1` primary; `xhigh` proven live by its boot print** | 1048576 |
| `lane:glimmer-q8-tp2-1m` | Muse Glimmer 30B q8 lane (AD-437 C06; IQ8R pack — the KV-dtype comparison pair's i8 leg, purpose-only wording per Q7) — **Dated 2026-12-22 (AD-437 round 6): replicas 1, shipped since C15**. **Dated 2026-12-22 (AD-441 C02/C03): replicas 0; the q8 member is dropped from `Medium` — this lane row backs only the `Experiment` `order: 1` member** | 1048576 |

**The D15 chain, terminal ruled (AD-437 C09 rung-revert re-derivation + C12 route-centric restatement, dated 2026-12-22):** context_window_fallbacks walks 524288 → `lane:swift-tp1-1m` terminal, and the map as shipped carries exactly 3 lane sources (`lane:swift-flash-tp2-524k`, `lane:flash-tp2-524k`, `lane:flash-tp1-524k` — the front comment's census of the same date): after the owner's rung revert every route row declares 1048576, so the chain-VALUE law (each source falls to the rung ABOVE its own) leaves NO route row a member — the 36 Smart-rung entries C05 had added go with the revert, not kept empty, since a 1M row falling to the 1M lane is the inert same-rung hop the rework ruling rejects and the top rung overflow errors instead of self-hopping. The 1048576 rung (all route rows, the terminal and the 1M lane rows) stays entry-free — the top rung errors, it does not hop (D-P39) — and the terminal is `lane:swift-tp1-1m` (Q4 CONFIRMED; the plan-era `lane:35b-tp1-1m` terminal died with the card's q435 drop; the D15 ladder's 262144 rung has no surviving source lane after the drops — a documented collapse, recorded in the litellm chain-law comment, not papered over). Chain targets name `model_list` entries: the lane rows are router-internal chain slots, **not the client's call surface** — callers address the `route:*` aliases (dated 2026-12-22, AD-437 C11 owner floor: `lane:flash-tp1-524k` and `lane:swift-tp2-1m` additionally ride the client catalog as owner-registered picks of two parked lanes — a record-only exception to this sentence; the route table lists no ids).

**Backend posture (AD-437 C05 tier swap, dated 2026-12-21; C09 addendum dated 2026-12-22):** the 41 top-rung (Fast) rows ride the swift-TP1 backend `gpu-radiance-swift-tp1` — the one lane the card rescales UP at replicas 1 — and the 36 Smart-tier rows ride the parked `gpu-radiance-swift-flash-tp2` backend at replicas 0 (its boot and the replica flip are owner legs). The rung revert moves the DECLARED windows only: all 77 route rows now declare 1048576, so "Fast"/"Smart" read as pack/leg vocabulary words, not window classes — the backend split above stays what the front resolves. **Dated 2026-12-22 (AD-437 round 3, owner rulings RQ2 = F4 + RQ3 = retarget + RQ6 fleet bump, DECISIONS :52/:53/:55 — C14/C15 shipped): the split above is the pre-F4 posture — the route NAMES are `model_group_alias` keys onto the `impl:route:*` groups, and it is those groups that resolve: the 41 Fast ride `gpu-radiance-swift-tp1` (unchanged), the 36 Smart ride the owner-designated working `gpu-radiance-flash-tp2` backend (`lane:flash-tp2-524k`, `&leg-smart-live`) instead of the parked swift-flash one, at the declared-1M/served-524288 seam the owner ordered (no hop — the fallback map stays the 3 lane entries). The fleet radiance engine pin is 2.12.0 by owner directive.** **Dated 2026-12-22 (AD-437 RQ8, owner ruling DECISIONS :59 — supersedes the alias-keys clause above the same day, the retarget stands): the route surface ships as plain `route:x` `model_list` groups carrying their per-row effort/priority bytes directly; `model_group_alias` holds only the 4 trio renames; readers grade the group directly (c2 direct resolve). It is the groups that resolve: the 41 Fast ride `gpu-radiance-swift-tp1`, the 36 Smart ride the owner-designated working `gpu-radiance-flash-tp2` backend (`lane:flash-tp2-524k`, `&leg-smart-live`) at the declared-1M/served-524288 seam, no hop — the fallback map stays the 3 lane entries; the 2.12.0 pin is unmoved.** Two lanes on this fleet author a rope byte (dated 2026-12-13, D-P41 — the owner's amendment to the one-rope-byte law; the count survives the card): the depth lane's YaRN ×2 and the flash-TP1 lane's yarn:2 beside its doubled RADIANCE_MAX_MODEL_LEN; TP1+rope is a new combination, adjudicated by boot print, owner leg.

## Discovery-first procedure — how a route resolves

1. **Ask the catalog** (`route:*` → id). The authority ORDER is fixed: the live provider `/v1/models` probe outranks everything, then the declared catalog (`opencode models`, `.opencode/opencode.jsonc`), then prose — never memory. For an unattended role the catalog read its grant allows is the session record: `GET /api/session/$OPENCODE_SESSION_ID` (via `opencode api get`) → `data.model.{providerID,id,variant}` — the config layer resolved at spawn, valid for THIS pipeline model. An unattended run cannot probe the provider any other way — the `opencode models` enumeration and a curl of the provider `/v1/models` sit on the owner/interactive legs and are outside the unattended shell grant — so for a run the session record is the catalog, and only steps that ran are proof.
2. **Check the ceiling** (context). A peers proxy can advertise an id its engine refuses — advertising is not serving, which is exactly the cf-178 incident: `peers.radiance` advertised the **suffix-less public id** while its proxy pointed at the `-long-context` Service, and that engine **refused the advertised name by NAME** (`serving: qwen3.8-flash-next-radiance-long-context`) — a name mismatch, not a window mismatch (the long-context engine is built above 262144). Only a step that actually ran is proof: the llama-swap peer config (`limit`, per-model), the engine's own `n_ctx` line in its startup log, or one completed request that actually used the room. An unattended run cannot probe the provider for anything else — a window is proven only by a step that ran.
3. **Bind**: route → bare id → launch. If resolution cannot be confirmed, inherit (pass no `model`) and say so in the RESULT — never invent an id, never force a dead route to stay alive.

`limit.context` is **declared vs resolved**: the table figures are DECLARED catalog values; the effective window resolves once at kickoff from the catalog row of the RESOLVED id into `kickoff.resolved_models.context`, with the drift note — a read that reports a figure other than the row's declared value is reporting something else (a default, an injected override, a trained base), and the two disagreeing is a CONFIG BUG you report (a drift note in RESULT), not headroom you plan on. Named case (owner-reported, cf-178): the long-context trio **declares `limit.context: 524288`** (`.opencode/opencode.jsonc` catalog rows) while 262144 is only the pack's **TRAINED base** — the figure a stale or defaulted read returns, extended to the declared value by the lane's YaRN ×2. Direction, never to be inverted: the trained base is the smaller figure; the declared catalog value is the served window. Do NOT hardcode either number into a caller; read the pair at the session record.

Two `/api/model` traps, one line: `GET /api/model` needs BOTH `?providerID=` and `?variant=` (missing variant → an empty `[]` that reads as "not cataloged"), and it reports the model's `limit` **after** injecting the global `limit.context` — never the catalog's declared value. (Both legs sit behind owner/interactive grants.)

## Launch rules

- **Blank Model(s) → pass NO `model`.** The child inherits the session's model — the resolver is the provider config, not this file — and the RESULT line says "inherited" (plus what the session record shows for the record leg).
- **Explicit Model(s) check → resolve the alias** through discovery (procedure above). **If resolution cannot be confirmed, fall back to inherit and say so** — inheritance is the safe shape; a guessed id is not.
- **Set the route explicitly on every subagent launch — the coordinator sets the map's model** (dated 2026-12-22, AD-437 owner REWORK ruling): pass `model` naming the role's route row above, not an id, UNLESS the launch was explicitly asked to pass the coord's own model through (inherit) or the user directed otherwise; Kickoff choices (the `agents-kickoff` skill) override the defaults for the run; `agent-review`'s FINAL whole-plan review runs on `route:plan`, not the code route — it is the last judgment call of the run.
- Provider posture: `gpu-ai` is the **default** provider; `openrouter` is the explicit-choice provider (a model checked without `Local`) and the fallback when the local route is unavailable or the user asks for a hosted model; a run that falls back says so in RESULT instead of silently switching. Endpoint home (2026-11-28 cf-160 C02/C03): the provider NAME is the routing identity, not a cluster — the radiance fleet serves on the **gpu** cluster since the 2026-11-28 relocation, and `<llama-swap-host>` is the SOLE public inference host (batched Q7 collapse: no `llama-moe` endpoint survives fleet-side; dated 2026-12-14, cf-205 C15: sole for llama-swap-hosted inference — `<ai-router-front-host>` is the alias front the `gpu-ai` provider addresses). Strata keeps the gpu-ai box, APU-only; its ids reach clients through the gpu router's single cross-cluster `peers.strata` hop. Ai-router topology (owner AD-179 batched round, 2026-12-09, cf-179 D14): the LiteLLM front `gpu-litellm` (chart `charts/litellm`, public `<ai-router-front-host>`; names renamed 2026-12-10, cf-179 D33 — the public front name `ai-router` is unchanged by that ruling) is DEPLOYED and validated and serves no client traffic until the owner's transition — every route above resolves on the llama-swap path this run. When the transition moves the endpoint, a model move becomes one chart-config edit behind the stable aliases, and the cf-178 F1 class (a silent lane move behind a hardcoded id) shrinks structurally. Discovery-first is unchanged for both paths: the aliases ride the same `/v1/models` probe once live. **Dated 2026-12-14 (cf-205 C15, owner rulings D-P46/D-P47): the endpoint move executed. `gpu-ai` addresses `<ai-router-front-host>`, so every `route:*` above resolves there, and the second provider `gpu-llama` carries the ids that front does not answer — the 83 llama-swap-only picks at `<llama-swap-host>`, package `aisdk:@ai-sdk/openai-compatible`, the same header/chunk timeouts, NO apiKey (that front is keyless; the virtual key belongs to `gpu-ai` alone). A pick of that set addresses `gpu-llama/<id>`: the same id string under the two providers means two different fronts, so name the provider with the id.** **Dated 2026-12-21 (AD-437 C07, owner card Q9): the `gpu-llama` map prunes with the C04-pruned llama-swap catalog to EXACTLY the four keep-list ids (`whisper-large-v3`, `swift-spellbreaker-q6k`, `swift-flash-iq4m`, `qwen3-embedding-0.6b`) — the 83-pick era left with the pruned families; the keyless `<llama-swap-host>` referent and the credential-class split stand. And the strata sentence above's `peers.strata` hop died with the card's all-peers-out law (Q11 HOPPER ONLY: the strata controller/data stay, both clusters' strata hops die) — strata ids no longer reach clients through any router hop.** **Dated 2026-12-22 (AD-437 C10/C11, owner rework round): the `gpu-ai` pick surface ships the C11 owner floor — the 77 `route:*` picks, the 4 surviving served-id trios, and the three rows OpenChamber's model mapping needs (`lane:flash-tp1-524k`, `lane:swift-tp2-1m`, `qwen3-embedding-0.6b`). **Dated 2026-12-22 (AD-441 follow-up, owner ruling): the fourth C11 floor pick — the retired llama-swap-era compound `radiance-long-context/qwen3.8-flash-next-radiance-long-context`, ingested verbatim because it resolves nothing and RECORDS only — is pruned from the gpu-ai map; the floor is 3 rows.** The two `lane:` picks name parked lanes — owner-direct registered picks, not new route rows. And the route alias surface is a live call path per C10: the litellm chart now rolls the proxy on every config apply (checksum/config pod annotation), so the mounted config and the loaded model roster stay one fact; closing the live wire 400 remains the owner's roll-probe legs named on the AD-437 card.**

## Post-launch confirmation (F4)

After each launch, the coordinator reads ONE field: `opencode api get /api/session/<child>` → `data.model.id` equals the served id it launched, or records `inherited`. A model mismatch is recorded and REPORTED — never silently re-launched on a "known-good" literal (the F2 class of mistake: hiding a routing break behind a remembered id). And the law that keeps the run honest at boundaries: **no deliverable at a step boundary is FAILED, not pending** — a step that produced nothing is a failure to report, never a result to wait on.

## Spawned runs and the runner lane

Owner ruling 2026-12-09 (AD-194 S8, spawn-scoped): a session the reconciler spawns runs on the **same model the reconciler itself runs on** — the spawn takes the runner's lane, it does not re-resolve the picker mapping below. The literal is **cited, never re-typed** here: `gpu-ai/qwen3.8-flash-next-tp2` is the runner's served lane post-cascade (AD-437 C07, Q3 CASCADE — the fleet default's served id moved with the lane rename; the `route:runner` row is retired history; AD-437 RQ9 (owner ruling 2026-12-22, DECISIONS :69): the C21 release rename is reverted — release/host keep radiance, the served id stays radiance-free per the C20 law), and this skill grows no separate route row for it. The id's home is the loop frontmatter `.agents/loops/card-reconcile.md`, whose single `model:` row still carries the PRE-CASCADE served id `gpu-ai/qwen3.8-flash-next-radiance-long-context` — the byte-frozen file is OWNER-GATED (Q3 rider: the move is a fresh owner ruling; the staleness is REPORTED here and in the RESULT, never edited by an agent run), so the row and this citation DISAGREE until that ruling lands, and the spawn brief's value — not either file — is what the boards spawn contract checks. The reconcile session-state read (`pipeline_reconcile_state`) carries **no `model` field on any record** (verified against the live payload 2026-12-09), so no session read is the source of the value; the spawn brief states it and the `boards` spawn contract is where every spawn answer's `model` is checked against the brief's value, so a mismatch surfaces in the first turn, not mid-run. Boundary: the loop file's `model:` row and body stay owner-gated (a body edit rotates the approved `loopFingerprint`) and this skill edits neither.

## Kickoff picker mapping

Dated scope note (2026-12-14, cf-259 C03 review fold-in): this section is the LIVE, card-less kickoff path — the question a plain `pipeline` run asks a human — and the Model(s)-transition consumer for a board card whose routing dropdowns are still unset. A board run with populated dropdowns reads the Board routing dropdowns section AFTER this one instead; rewiring the picker itself is the P3 wave, which lands with the Model(s) checklist's retirement (DECISIONS D17 — the picker keeps its four rows until then, because a card-less run has no field to read).

The kickoff's model question is one multi-select over `Qwen Large` / `Qwen Dense` / `Qwen Flash` / `Local (gpu-ai)`. `Qwen Dense` is this lab's label for the 27B dense family — a vocabulary change, never a model id: no served catalog carries a "Dense" id, so every route below keeps its alias. Size order for routing (largest → smallest):

1. `qwen/qwen3.8-2.4t-a95b` (Qwen Large)
2. `qwen/qwen3.8-27b` (Qwen Dense)
3. `qwen/qwen3.8-flash` (Qwen Flash)

- One model checked → both tiers. Several checked → largest checked = planning tier, smallest checked = code tier, anything between is unused.
- `Qwen Dense` checked without `Local` → the hosted dense route (picker row 2 above).
- Combination rule (`Qwen Flash` alone stays the hosted flash row): `Qwen Flash` + `Local` checked together → assume Qwen Flash Next: the fleet-default lane, `gpu-ai/qwen3.8-flash-next-tp2` (dated 2026-12-13, D-P34: the `route:flash-local` alias retired — the combination IS that lane, so the bullet routes it directly; AD-437 C07: the served id cascades with the lane rename — the pre-card `…-long-context` id left with the drops; AD-437 RQ9 (owner ruling 2026-12-22, DECISIONS :69): the C21 release rename is reverted — release/host keep radiance, the served id stays radiance-free per the C20 law). There is no plain-flash local route. Documented alternates, explicit request only: **none live** — the Strata lane (`qwen3.8-flash-next-strata-q4`) and the `qwen3.8-flash-next-q3` pick left the provider maps with the AD-437 C04 catalog prune (the strata id stays DEFINED in the chart's strata inner config, Q11 hopper-only, but no provider map answers it as a pick). Dated 2026-12-14 (cf-205 C15, D-P47): both ids served on the llama-swap front, so their pick prefix moved `gpu-ai/` → `gpu-llama/` with the provider split; the lanes, the rungs and the explicit-request rule are unchanged.
- `Local (gpu-ai)` checked → provider `gpu-ai` by picker row: Dense → the q27 lane on an explicit raw-trio request only — `gpu-ai/qwen3.8-27b-radiance` unless another quant is requested (dated 2026-12-13, D-P34: `route:dense-local` retired, no route in the 70-row grammar; boot consequences unchanged — the lane rests at `replicas 0` and answers 502-loud until a manual scale-up, accepted at D20); Large → the cataloged local planning candidate (alias rule); Flash → the combination rule above.
- Only `Local` checked, no model → every role takes the fleet default — **pass no `model`** and let the provider config's peer priority decide; an explicit `Qwen Dense` check is what selects the dense lane.
- NO item checked at all (a blank Model(s) answer) → **inherit for both tiers — pass no `model`** (D35c: the provider config's priority floor picks the serving lane; a hardcoded default id is what broke the fleet in the first place). The class table below still applies as the class lane for the spawned roles when a `Model Map` or `Model: <role>` dropdown lands a class there (AD-296 Q7 — the dropdowns inherited the retired NUMBER field's input).

## Board routing dropdowns — field value → alias (dated 2026-12-14, cf-259 owner rulings Q9/Q11/Q12/Q13 + DECISIONS D3/D18/D19)

The AI-Dev board carries drop-down custom fields whose values route a run. Their names and option lists are DATA in `scripts/provision-board.py`'s `CUSTOM_FIELD_SPEC` — cited here, never duplicated; a field whose stored list differs from that constant is drift the provision engine reports, not a list to re-type. The front stays a static alias surface and the coordinator is the mapping engine: a field value resolves to a `route:` alias at spawn, so a Model Map or provider change is a card edit and never a model-id move (DECISIONS D2 — tag routing, generic fallbacks and Auto Router are all rejected there, with cites). Which intake input is consulted first is the `boards` skill's precedence law; what a winning input resolves to is this section's; neither restates the other.

**Coexistence precedence (the P1 transition law, dated 2026-12-14).** Two positional chains, each read once per role at spawn and reported in the RESULT:

- Model routing: the dropdowns when populated win first — `Model Map` plus the nine `Model: <role>` cells; else the checked Model(s) checklist, which stays live and four-item through this transition (DECISIONS D14 — an in-flight card's checked items still route it); else no name at all, and the run takes the inherited session model under the inherit law above (the Launch rules section — this section sits after it).
- Provider (Dated 2026-12-17, AD-296 C04, owner Q7: the provider dropdown FIELD is retired — LABEL-only): the card's `Provider:` label routes exactly as today; else (Dated 2026-12-19, AD-386 C03, owner instruction: the ask-on-unlabeled question is removed entirely) assume `Provider: Local` — an unlabeled card is a default, never a question; a specific ask/answer still routes.

**Model Map — the collapse (DECISIONS D3; restructured 2026-12-19, AD-377 C02, owner Q2).** The field word is owner-facing vocabulary; the alias stays the grammar. The lane words cover a two-lane front, so the collapse is the design, not an omission. Dated 2026-12-19 (AD-377 C02): the Small and Large options retired with the restructure — no option names a hosted endpoint any more, and the retired letters (`cf259a3`–`cf259a5`) stay retired on the apply leg:

| `Model Map` value | Resolves to | Why |
|---|---|---|
| `Default` | no lane override — the role's own cell decides | the field stays silent and the per-role row (or its `Model:` cell) picks the lane. Serving-class definition (AD-296 C04, owner Q7 — the dropdowns inherited the retired NUMBER field's class input): `Model Map: Default` is easy/light serving for every role EXCEPT plan and review-full, which take the normal model |
| `Easy` | `route:<role>-easy` | the q435 pack on the Swift-TP2 leg |
| `Hard` | `route:<role>-hard` | the long-context pack on the flash-TP1 leg at `xhigh` |
| `Fast` | the role's `Easy` reading for coord/explore/research/code/review-chunk/deploy — `Default` (no lane override) for plan and review-full | owner ruling Q2 (AD-377 C02, 2026-12-19): Fast names the quick lane for the card-driven roles, and the planning-lane roles keep the normal model — the same split `Default` already draws |

The named eleventh base is what the card's "may need to add review-chunk to litellm — use the review-easy model" became: `route:review-chunk` and its six variant cells are provisioned rows (owner ruling Q12 / DECISIONS D18), so a card's `Model: review-chunk` cell resolves inside the grammar instead of borrowing another row's meaning. `route:review-full` keeps its generic meaning for runs that name it directly (renamed from the retired `review` base in place, dated 2026-12-17, AD-296 owner ruling Q11), and the FINAL whole-plan review still launches on the plan row, unchanged.

**`Model: <role>` — the nine cells (owner ruling Q11; renamed 2026-12-19, AD-377 C02).** Each cell is one role of the run; the value is the word, the target is the grammar base:

| `Model` cell | Grammar base it resolves on | Notes |
|---|---|---|
| `Model: explore` | `route:explore` | the `agent-explore` scout |
| `Model: research` | `route:research` | the commissioned `agent-research` round |
| `Model: plan` | `route:plan` | `agent-plan`, and the final whole-plan review's lane |
| `Model: test` | `route:test` | retired with AD-504 C04 — the board cell remains for stored cards; no agent launches on it |
| `Model: code` | `route:dev` | in a board run the chunk implementer is `agent-dev-*`; the card's word `code` names that implementer, and the standalone `route:code` lane is not what a chunk needs (DECISIONS D6) |
| `Model: review-chunk` | `route:review-chunk` | cf-259's eleventh base |
| `Model: review-full` | `route:plan` at the tier, `route:plan`-`<tier>` for the final review | the final review's launch law stays on the plan row (Q12); only its tier word moves. Cell renamed from the retired bare `review` spelling in place, dated 2026-12-17 (AD-296 owner ruling Q11) |
| `Model: deploy` | `route:deploy` | the deploy fixer under a checked `Deployment` stage |
| `Model: coord` | `gpu-ai/Medium` | the run's own brain, which is why its `Skip` value is a reported no-op (the `boards` Stage map owns that adjudication). Dated 2026-12-22 (AD-437 C23): the base resolved Smart via `route:coord`, the `-hard` cells rode Smart too, and `-easy` rode Fast. **Dated 2026-12-22 (AD-441 C03): base and hard ride `Medium`, easy rides `Small`; the `route:*` rows are retired** |

A cell's value COMPOSES the route NAME — the role's grammar base plus the word's suffix — the same way in every case (dated 2026-12-22, AD-437 C12 wording tightening per the owner's rework ruling; the composition fact, the mapping law itself unchanged): `Default` → the base row; `Medium` → the base row (per role family, every `Model` cell maps `Medium` to that role's BASE row); `Easy` → the base row's `-easy` cell; `Fast` → the base row's `-easy` cell for coord/explore/research/code/review-chunk/deploy and `Default` for plan and review-full (owner ruling Q2, AD-377 C02); `Hard` → its `-hard` cell; `Low` / `High` / `Urgent` / `Interactive` → the matching tier cell `route:<role>-low|-high|-urgent|-interactive`; `Skip` → routes nothing, because `Skip` is not a routing word at all (DECISIONS D4/D22). The ten-option list is DATA in `CUSTOM_FIELD_SPEC` (`Medium` appended 2026-12-17 and `Fast` appended 2026-12-19, AD-296 C04 / AD-377 C02 — never inserted: the minted option ids must not shift); this sentence is the resolution law, never a second option list.

**`Skip` routes nothing and removes a stage.** `Skip` has no alias, no lane and no model: it takes that role's STAGE out of the run, which outranks a checked `Lifecycle` box, with the removal named in the claim comment (owner ruling Q10 / DECISIONS D22). The precedence lives in the `boards` Stage map — the single stage authority — and this section cites it rather than restating it; `Model: coord` set to `Skip` is the one self-collapsing case the `boards` rows adjudicate as a reported no-op.

**When the two fields carry words at once (owner rulings Q9 / Q13).** `Model Map` wins the lane: a non-`Default` Model Map word sets the cell every role rides. A per-role tier word then arrives only as the client-side effort variant on that row — never as a stitched alias, because the difficulty×urgency concatenation is the rejected class (D-P32/D-P34) and LiteLLM aliases do not compose at runtime. A `Model Map: Hard` card whose `Model: review-chunk` cell reads `Urgent` therefore launches `route:review-chunk-hard` and sends the urgent word as that call's effort variant: effort arrives, the lane does not move (the same accepted limit the grammar section states for `route:dev-urgent`). Dated 2026-12-19 (AD-377 C02): the Large option retired with the restructure, so the Q13 Large-outranks-label contradiction has no subject any more — the surviving precedence is the non-`Default` lane word over the `Provider:` LABEL (AD-296 C04 already dropped its FIELD clause with the retired provider field; Model-Map-beats-LABEL stands).

## Class-lane model table (board runs — serving class → llama-swap peer priority)

The single authority for the serving-class → tier mapping; `boards` and `agents-kickoff` cite this table, never duplicate it. Dated 2026-12-17 (AD-296 C04, owner Q7): the class word arrives from the `Model Map` + `Model: <role>` dropdowns — they INHERITED the retired serving-class NUMBER field's input — and NO board NUMBER feeds a class any more; the tier ladder, the model-row and the engine-rung cells are byte-unchanged (the ladder is not retired, only the numeric card field was).

| Class input (dropdown word) | Tier (class) | Model row (ladder rung id — q27 ledger, BYTE-UNCHANGED) | Radiance `body.priority` — live lanes long-context / q435 | q27 ledger rung |
|---|---|---|---|---|
| `Model: <role>` = `Interactive` | 1 Interactive | `qwen3.8-27b-radiance-urgent` | 3 / 2 | 8 |
| `Model: <role>` = `Urgent` | 2 Urgent | `qwen3.8-27b-radiance-urgent` | 3 / 2 | 8 |
| `Model: <role>` = `High` | 3 High | `qwen3.8-27b-radiance-urgent` | 3 / 2 | 8 |
| blank / `Default` (or `Model Map: Default` with no tier word) | 4 Normal (default class) | `qwen3.8-27b-radiance` | 0 / 0 | 4 |
| `Model: <role>` = `Low` | 5 Low | `qwen3.8-27b-radiance-low` | 0 / 0 | 0 |
| background leg — no dropdown intake; the retired NUMBER field's `10`+ leg (AD-296 Q7) | background (not a tier) | `qwen3.8-27b-q4` (llama.cpp leg) | n/a | n/a |

The Model-row column carries the ladder RUNG ids — the canonical id each queue rung is cataloged under — and never picks a run's model family: model selection is the alias table above (a board run's tiers resolve there or inherit), and the ladder decides only where the request queues on the gpu router (tiers 1–3 urgent, 4 default, 5 low, the llama.cpp background leg). The set-if-undefined floor sits on `peers.radiance-q27.filters.setParams "priority?" = 4`, so a client that sends no `priority` lands on the default rung — the same rung the unset class selects; this is the live fleet ladder recorded as description (M8-C15 verified the serving side directly — verify, never re-derive), the re-pin of 2026-12-07, not a policy change.

Polarity is per-engine, and the value column belongs to the engine it names: radiance is higher-wins since cf-143, so the resolved row's `body.priority` rides the 8/4/0 ladder urgent/default/low, 1:1. The 1/5/9 numbers are the polarity of the RETIRED vLLM lane (lower-wins) — never port those numbers to radiance: urgent would sit near-idle and low would take the preemption-proof top lane. The fn ladder 9/5/1 is likewise a **retired route's** ladder (its peer was retired 2026-12-07 by the owner ruling; rank 5 is EMPTY fleet-wide — no live peer's floor sits at 5 any more, the fleet-default route answers on `peers.radiance-long-context` at floor 0, and the rungs between belong to the other lanes' own filter floors: q27-i4r 1, q27-tp2 2, flash-tp1 3, q27 4). Dated retirement (2026-12-17, AD-296 C04, owner Q7): the board serving-class NUMBER field is retired — with it its free-NUMBER interval snapping (the old midpoints 1–3→urgent, 4–7→default, 8–9→low, 10+→background) — and the class word arrives from the `Model Map` + `Model: <role>` dropdowns instead. The fleet-default peer filter floor (`peers.radiance-long-context` setParams `"priority?" = 0`) is set-if-undefined: non-priority clients land in the default class, never outrank it, and a client-sent `priority` still wins.

Dated retirement (2026-12-17, AD-296 C04, owner Q7): the field this paragraph once described (agent-writable under the D20 boundary, bulk values from the owner-run backfill) is retired — the write permission and the backfill leg went with it, and `kickoff.priority` now records the retirement (`raw` always `null`). This table decides the CLASS from the dropdown words whatever any stored NUMBER once said.

**Dated router-path note (owner AD-179 batched round, 2026-12-09, cf-179 D4/D15/D16):** on the ai-router path the class is an alias property, not a client field: each route alias carries its lane's rung in the front's config (`litellm_params.extra_body: {priority: N}`, same higher-wins rungs), a client-sent `body.priority` is consumed by the proxy and not forwarded, and the client-side `body.priority` trios retire with transition card T1 — clients move to the alias rows first, and D16 keeps every trio byte-unchanged until then. The table and paragraphs above are the live law for every client today: all consumers still ride the llama-swap path. **Dated 2026-12-14 (cf-205 C15, D-P46): the endpoint move ended that window — client traffic rides the alias front, where the class is an alias property. The paragraphs above stay the law for the llama-swap path, which the `gpu-llama` provider addresses for its own picks, and D16's byte-unchanged trio law survives the flip (D-P47 kept all 33 rows).**

**Dated class-lane re-rule (owner cf-205 batched round, 2026-12-11, D-P12/D-P14):** the table is RE-RULED, not annotated, onto the five-tier ladder — `1 Interactive`, `2 Urgent`, `3 High`, `4 Normal (default class)`, `5 Low` — with the board intervals mapping one-to-one (`1`/`2`/`3`/unset+`4`–`7`/`8`–`9`) and `10`+ kept as the llama.cpp background leg. The live-lane column carries the Option-A rungs ruled at D-P12: tiers 1–3 collapse onto each lane's own top rung (long-context 3, q435 2) and tiers 4–5 onto its 0 rung, so the three top rows are the SAME engine class today and their distinction is name-level until the owner re-rules a lane ladder (Option B — the design note `.agents/notes/2026-12-11-cf-205-urgency-tier-design-note.md` carries it). The polarity landmine in one sentence: the board field runs lower-numbered = more urgent while the engine is higher-wins — the two inverted scales coexist here by design, and the LiteLLM beta queue's own lower-wins stays unused. The ledger law bounds the last column: `body.priority` values are per-lane identity on per-pod queues, cross-lane ordering is meaningless, so the rung cells quote only the q27 ledger the Model-row ids have always carried. D16's law stands through the move: the q27 catalog trio rows stay byte-unchanged — only this doctrine table moved. Dated addendum (2026-12-13, D-P34): the five-tier CUT stands unchanged; the tier ADDRESSING moved — a session reaches a tier through its role's composed `route:<role>-<tier>` row (the grammar-section ladder names them), the standalone tier aliases retired with the round.

## Favorited models in this lab

This table is the **owner's catalog** — the fleet's peers, their serving state, and their quirks. It is the only place in the pipeline skills where radiance/priority route ids appear (the `agents-kickoff` picker's openrouter rows are the one sanctioned carrier elsewhere); callers resolve from it through discovery, and nothing in it is a default: blanks inherit. Local first: the self-hosted `gpu-ai` rows are the default provider's serving inventory (dated 2026-12-14, cf-205 C15/D-P47: the `gpu-llama` rows are that same self-hosted inventory on the llama-swap front — local-first is unchanged); the `openrouter` rows are the explicit-choice models and the fallback when the local route is unavailable. Dated 2026-12-09 (cf-179 D14), name re-dated 2026-12-10 (cf-179 D33): the alias front `gpu-litellm` is provisioned beside this router and serves no client traffic until transition card T1 — every row below describes the llama-swap path that is still live law for clients (dated 2026-12-14, cf-205 C15/D-P46: T1 executed, so a `gpu-ai` row reaches its lane through that front's alias table and a `gpu-llama` row is the llama-swap path addressed directly):

| Provider | Model | Usual role |
|---|---|---|
| `gpu-ai` | `qwen3.8-2.4t-a95b-q6` | local planning (kickoff `Local` option; q6 assumed, not catalog-verified — pre-existing) |
| `gpu-llama` | `qwen3.8-flash-next-strata-q4` | local fast — the documented alternate lane (explicit request only, per the combination bullet above) — 180B-class MoE served by the dedicated Strata pod through the outer llama-swap `peers` seam (UD-Q4_K_XL arena on the R9700; the first request pays a minutes-long arena pin, so cold start is expected; the `-strix` sibling is a manual/secondary fallback only, never an agent route) (2026-11-28 cf-160 C02/C03/C04: the pod keeps the gpu-ai box — APU-only now; the R9700s left the guest with the VM and the lane's claim pair retired with C04, the R9700-arena rungs stay DEFINED per the batched Q10 ruling, so the arena figures above read as claim-era history — and public reach rides the gpu router's single cross-cluster `peers.strata` hop) — **Dated 2026-12-21 (AD-437 C04, Q11 HOPPER ONLY): the `peers.strata` hop died with the card's all-peers-out law (both clusters'); the strata controller/data stay, but the id no longer reaches clients through any router hop** |
| `gpu-ai` | `qwen3.8-flash-next-tp2` | **the fleet default** (every long-context-pack grammar row was authored here — `route:plan`, `route:code`, `route:dev`, `route:review-full`, the hard rungs and the reconcile runner's served literal alike; dated 2026-12-13, D-P42: on the ai-router face the 40 long-context-pack grammar rows now resolve to the flash-TP1 lane `qwen3.8-flash-next-radiance-tp1` and this id keeps its router lane row + the chain's 262k-hop role with zero route consumers — per owner ruling, NOT omission; the llama-swap fleet default and the runner's served literal are unchanged, blank Model(s) inherits it through the provider config rather than naming it) — the long-context lane of the dedicated radiance pod, served through the `peers.radiance-long-context` peer at priority floor 0; its `-urgent`/`-low` catalog siblings are the same pack at other priority classes, not further models (gpu cluster since the 2026-11-28 relocation: the R9700s moved with the GPU VM, the lane serves behind gpu's llama-swap router on the sole public `<llama-swap-host>` host; the rows declare `limit.context: 524288` — YaRN ×2 over the pack's 262144 trained base — and the session's effective window is the number to plan on, read from the session record, never assumed) — dated 2026-12-09 (cf-179 D14), renamed 2026-12-10 (cf-179 D33): the provisioned alias front `gpu-litellm` takes no client traffic until transition card T1, and the llama-swap path described here stays live law for this row's clients until then — dated 2026-12-14 (cf-205 C15, D-P46): clients reach this id through that front now, and its `model_group_alias` table resolves the served literal to the lane above; the row stays a `gpu-ai` pick (D-P47 kept the served-id trios there) and the lane's serve is unchanged — **Dated 2026-12-21 (AD-437 C07, owner card Q3 CASCADE): the lane renamed radiance-long-context → radiance-flash-tp2 and its served id cascades to `qwen3.8-flash-next-radiance-tp2` (the Q3 target under the -tpN served-id law); the litellm alias key, the catalog trio keys and this row's id cell moved together. The byte-frozen loop literal (`.agents/loops/*` runner row) keeps the OLD served id until a fresh owner ruling moves it — that staleness is REPORTED (Q3 rider), never edited here.** |
| `gpu-ai` | `qwen3.8-flash-next-radiance` | **Retired public id** (owner ruling 2026-12-07, D35) — it named the suffix-less lane the fleet has since renamed; a remembered hit here resolves through the ALIAS TABLE above to the cascade target `qwen3.8-flash-next-radiance-tp2` (AD-437 C07; the pre-card alias key `…-long-context` left with the card's drops), `route:fn` is retired and resolves nothing, nothing launches on it |
| `gpu-ai` | `peers.radiance` (peer — retired 2026-12-07, owner ruling D35) | **Retired hop** — it was the pre-move hop carrying the public id above; its models are now served by the long-context peer and the hop is gone from the fleet map entirely |
| `gpu-ai` | `qwen3.8-27b-radiance` | **Retired with AD-437 (owner card 2026-12-21: drop 8)** — the q27 dense lane (`gpu-radiance-q27`) left the fleet: roster, subtree, peers hop, router lane row and catalog trio all gone; the measured opt-in candidate posture is dated history, and the id resolves nothing — **Dated 2026-12-21 (AD-437 C07): the retired rows' resting-lane law stays VERBATIM for every surviving resting lane (the flash-TP1 lane, the Swift pair, the glimmer pair — all at replicas 0): routing to a resting lane's hop while it rests fails with a 502 peer proxy error — the Service has no endpoints and llama-swap neither health-checks nor hides peers — loud, never silent; the id's retirement retires no behavior of the lanes that remain** |
| `gpu-ai` | `qwen3.8-flash-next-tp1` | resting opt-in lane, never a default route — the flash pack as a second single-card release `gpu-radiance-flash-tp1` (gpu home since 2026-11-28 cf-160 C02 — was `gpu-ai-radiance-flash-tp1`) (the cf-143 TP1-era recipe) through the `peers.radiance-flash-tp1` seam: git renders it at `replicas 0` (owner scale act to boot; routing there while it rests answers the same loud 502 as its siblings — no endpoints, no health-check, no hiding). Dated 2026-12-13 (D-P41/D-P42): the lane is RECONFIGURED to the 524288 serve — yarn:2 beside the doubled RADIANCE_MAX_MODEL_LEN, the fleet's second rope byte, TP1+rope a boot-print-adjudicated first boot — and the router's 40 long-context-pack grammar rows now ride it (`lane:flash-tp1-524k`); it stays parked, its boot and the replica flip are owner legs (D-P44). No runner tier points here: the trio rides 7/3/2 urgent/default/low (`-urgent` 7, base 3, `-low` 2; `peers.radiance-flash-tp1` floor 3 = its OWN default slot) under the same higher-wins polarity, strictly below the live lanes (D19 ladder, TEST_SPEC §3); coexistence with any TP2 lane is claim math, not policy — see the lane subtree — **Dated 2026-12-21 (AD-437 C05 tier swap): the router's long-context-pack grammar rows left this leg (the Fast leg rides the swift-TP1 backend now); the lane keeps its router lane row (`lane:flash-tp1-524k`) + its chain-source role (524288 → `lane:swift-tp1-1m`) with zero route consumers** |
| `gpu-ai` | `qwen3.8-27b-radiance-tp2` | **Retired with AD-437 (owner card 2026-12-21: drop 8)** — the q27 TP2 engine (`gpu-radiance-q27-tp2`) left the fleet with its family; the id resolves nothing |
| `gpu-llama` | `whisper-large-v3` | the whisper rung (whisper.cpp ggml-large-v3) — audio transcription (minuspod/AudioMuse); the keep-list's oldest member, byte-for-byte across the AD-437 C07 prune |
| `gpu-llama` | `swift-spellbreaker-q6k` | Swift-Spellbreaker Qwen4-35B-A3B (Q6_K) — DISABLED placeholder in the chart catalog (artifact owner-built outside the repo, AD-401 C03); routable echo until the owner publishes it |
| `gpu-llama` | `swift-flash-iq4m` | Swift1.5 Qwen3.8 Flash Next (IQ4_M) — DISABLED placeholder (IQ4_M GGUF owner-produced from the BF16 source, AD-401 C04); the GGUF-direct fallback of the radiance-swift-flash-tp2 lane |
| `gpu-llama` | `qwen3-embedding-0.6b` | the always-ready embedding sidecar (Qwen3-Embedding-0.6B, Q8_0, 8k ctx) — RAG workloads never evict the chat models; gpu-ai runs the tuned CPU seat (AD-388 C04) |
| `gpu-moe` | `qwen3.6-35b-a3b-q8` | local MoE fallback (gpu-moe cluster) — 2026-11-28 cf-160 C03 record: machine-local PROVIDER, not a cluster; its `<retired llama-moe host>` endpoint went dark with the batched-Q7 fleet-side retirement (no `llama-moe` ingress survives in GitOps), and the row stands until the owner's drop-or-repoint disposition (U-5; cf-143 D27 — no agent touches `~/.config/opencode/opencode.json`) |
| `openrouter` | `qwen/qwen3.8-2.4t-a95b` | large/reasoning default (variant `xhigh`) |
| `openrouter` | `qwen/qwen3.8-27b` | code/fast default (variant `xhigh`) |
| `openrouter` | `openai/gpt-6-astra` | alternate large |
| `openrouter` | `qwen/qwen3.8-max-0902` | alternate large |
| `openrouter` | `qwen/qwen3.6-35b-a3b` | general MoE |
| `openrouter` | `qwen/qwen3.8-flash` | cheap/fast triage |
| `openrouter` | `deepseek/deepseek-v4.1-flash-1017` | cheap/fast triage |

**Dated amendment — loud-502, scoped to the ai-router path (owner AD-179 batched round, 2026-12-09, cf-179 D15; chain literals read through the three-slot finals 2026-12-13, cf-205 D-P38..D-P43):** the loud-502 law above is REVOKED for the ai-router path: behind the LiteLLM front, health-check routing cools and hides resting lanes and the `context_window_fallbacks` chain walks 262k providers to `lane:flash-tp2-524k` and 524k providers to the `lane:35b-tp1-1m` terminal (the lane law above), so an overflowing prompt or a resting lane is re-routed instead of failing loud (the owner-accepted cost: hidden capacity jumps, longer tails). The revocation is scoped to that path — the llama-swap path, still every client's path this run, keeps the loud behavior quoted above VERBATIM until its retirement: a scale-to-zero lane there still fails loud, never silent. **Dated 2026-12-14 (cf-205 C15, D-P46/D-P47): the llama-swap path is no longer every client's path — `gpu-ai` rides the front now — and it is not retired either: the `gpu-llama` provider addresses it directly, so this loud law stays verbatim for every pick that front answers.**

Retired lanes stay named, never re-listed: the three `qwen3.8-27b-vllm` rows left both tables above with the cf-143 C01 disable of that lane (`charts/vllm` — the magiccodingman vllm-radiance FORK, a different engine from cf-143's radiance). The lane is dormant by the owner's Q3 ruling and its provider rows are commented, one edit from a re-enable, so they return to the tables only when the owner re-enables it.

## Voice stack — the Radiance fleet on the W7900 (dated 2026-12-23, AD-437 C29–C32)

Final fleet shape: in the `radiance-swift-tp1` release on host
`gpu-radiance-swift-tp1`, swift is the pinned entry and ASR, embed-4B
and breeze are flex entries; ming is a flex entry on
`gpu-radiance-glimmer-q4-tp2` (C29). Served ids: `qwen3-asr-1.7b`,
`ming3-tts-0.5b`, `breeze-tts-2` and `qwen3-embedding-4b`. LiteLLM
carries the `Listen` / `Speak` / `Embedding` groups (C31) beside the
bare rows — `Speak` is ming (`order: 1`) then breeze (`order: 2`),
so a `Speak` call gets ming first and breeze on failover.

**"Transcription" IS the streaming protocol.** Radiance's
`/v1/realtime` with `session.type: "transcription"` is the live,
chunked form: base64 or binary PCM16 mono (24 kHz default, resampled
server-side to the model's 16 kHz) via `input_audio_buffer.append`,
`delta` events while audio arrives, and a `completed` transcript per
committed turn. Whole-file upload is the separate
`POST /v1/audio/transcriptions` route. Never frame the two as
"whole-file vs chunked": in this protocol the chunked form is called
transcription.

**Realtime goes direct to Radiance — bypass the LiteLLM proxy.** The
client is Pipecat's `OpenAIRealtimeSTTService`
(`services/openai/stt.py`), pointed directly at the Radiance host:
`base_url="ws://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1/realtime"`,
`model="qwen3-asr-1.7b"`. The client appends `?intent=transcription`
to the URL; Radiance ignores it. Not `OpenAIRealtimeLLM` (the
conversation form, which expects `response.*` events) and not the
LiteLLM UI mic. Record both turn-detection shapes and decide neither:
client commit — Pipecat's default, `turn_detection: null` / `False`,
the client commits the buffer; or `server_vad` —
`{"type": "server_vad"}`, Radiance pause detection (threshold 0.5 /
500 ms silence defaults) that auto-commits, bracketed by
`input_audio_buffer.speech_started` / `.speech_stopped`.

LiteLLM DOES mount `/v1/realtime` (plus `/openai/v1/realtime`,
`/realtime` and the translations paths) as a key-gated WS in both
pins, 1.114.2 and 1.115.0, and its OpenAI handler forwards client
frames verbatim to the row's `api_base` (`RealTimeStreaming` with no
`provider_config`; only the nested/flat `transcription.model` is
rewritten when `intent=transcription`). Direct stays the
recommendation for the corrected reason: without `?model=`,
`intent=transcription` resolves to `gpt-realtime-whisper`, and
Pipecat sends no `?model=` (only `?intent=transcription`) — a proxy
pass-through would miss the Radiance row. The UI's mic is a
chat-realtime client sending `session.type: "realtime"` (modalities
text+audio, a voice) — the exact rejected shape; its transcriptions
page is file-only batch.

**Pass-through probe outcome: not-yet-run.** Owner ruling OQ6 (C32)
ruled one `?model=qwen3-asr-1.7b` WS through the ai-router front
against the running fleet to settle whether the `_arealtime`
pre-call gate admits the bare row. From this workspace the front was
reachable but answered 401 / "No api key passed in" on
`/health` and `/v1/models`, and no LiteLLM virtual key was present
(`LITELLM_VIRTUAL_KEY` / `GPU_AI_API_KEY` unset) — the gate could not
be reached, so no outcome is claimed. Owner command (one-off probe
script kept outside the repo, not a permanent surface):

```sh
LITELLM_VIRTUAL_KEY=<virtual key> python3 /tmp/opencode/ad437-c32-realtime-probe.py
```

It connects to `wss://ai-router.spencerslab.com/v1/realtime?model=qwen3-asr-1.7b`,
sends a GA `session.update` (`session.type: "transcription"`,
`audio.input.format { type: "audio/pcm", rate: 24000 }`), appends
PCM16 audio and commits. Admitted = frames forwarded and
`delta` / `completed` observed; rejected = gate / 1008 / auth error.
Direct stays recommended either way.

**Boot status (2026-12-23).** The fleet booted: swift loaded and
serving (29.44 GiB), embed-4B loaded (4.76 GiB) and ASR loaded and
batch-served (4.80 GiB) — 39.00 GiB of 47.98 GiB resident. Realtime
was rejected on `session.type` with 1 session and 0 turns: a present
value other than `"transcription"` (unlogged — the beta
`transcription_session.update` form skips the check, so the rejected
client was GA-form with a wrong `type`). Ming FAILED on gfx1100
(145 device bands) and is relocated to glimmer-q4-tp2 (gfx1201, C29);
breeze is authored on swift as a receipt probe (C30, predicted
`conv1d` / `conv_t1d` bf16 refuse — its load is still boot-print
gated and unproven).

**Batch goes through LiteLLM.** Call the ai-router front with the
groups or the bare rows: transcriptions via
`POST /v1/audio/transcriptions` and `qwen3-asr-1.7b`; speech via
`POST /v1/audio/speech` and `ming3-tts-0.5b` / `breeze-tts-2`;
embeddings via `POST /v1/embeddings` and `qwen3-embedding-4b`. The
pre-existing `qwen3-embedding-0.6b` row still points at
`gpu-llama-swap` — it is not part of the Radiance fleet, and its
0.6B Radiance pack stays unshipped. WS `/v1/audio/speech/stream`
stays Radiance-direct: no LiteLLM forwarding evidence exists for it.

**Real-audio receipt re-run (owner-run leg — no receipt yet).** With
the owner-side client swap to `OpenAIRealtimeSTTService`, expect in
order: connect → `session.created` (`type: "transcription"`,
`audio.input.format { type: "audio/pcm", rate: 24000 }`) → client
`session.update` → `session.updated` → per append, `delta` events
every ~0.5 s of new audio (settled text; nothing settles in the
first 1.0 s) interleaved with
`radiance.input_audio_transcription.tentative` (unsettled tail) →
on commit, `input_audio_buffer.committed` then
`conversation.item.input_audio_transcription.completed` with
`transcript` + `usage`; with `server_vad`,
`input_audio_buffer.speech_started` / `.speech_stopped` bracket each
utterance and auto-commit. Failure readings: `failed` instead of
`completed` = server-side turn error; zero `delta` / `completed`
with a `session.updated` ack = the client never appended audio; an
`error` with `param: "session.type"` = the chat form again.
