# cf-168 live-board probe record — pre-deploy arm (AD-168)

Evidence for chunks/C03.md: what actually positions a created card on the **deployed** `dev-boards`
build, recorded through the real MCP tools. The **pre-deploy arm ran**; the post-deploy arm could
not (the image pin is still `v162`) and is written below as the owner-run checklist. Two trace-row
divergences are recorded loudly — see the final Verdicts section — and are reported in RESULT per
C03 AC8.

## Scope and ground rules

- The coordinator's run performed every board **write** (the creates and moves logged under "Run
  log"). This session added no writes: its legs are the read-only verification reads (chunk Tests
  t2/t3/t5) and this file.
- Probes live in **Cancelled** (a non-walk list, so no probe can enter the hourly pickup walk).
  One probe was created into **Inbox** — the flow's real intake destination — and moved out again.
- Nothing else was touched: no list, label, rule, checklist or custom-field write, no non-probe
  card move, nothing deleted or archived (no such verb exists on the surface — the sweep is
  owner-owned).
- Clock note: the coordinator probe window carries its launch-log stamp (2026-12-03T21:20Z); the
  after-the-fact reads below carry this session's workspace clock (2026-12-03T19:27Z, same day).
  The two clocks disagree; the before/after ordering taken here is the launch log's.

## Resolved board map (live `list_lists`)

`list_lists(board_id="TNQJ2BrXenZovngTS")` read at this run — the ids the probes used, each with
its live `swimlane_id` (the kickoff snapshot in `STATE.json` matched, so nothing had moved):

| List | list_id | swimlane_id (live) |
|---|---|---|
| Cancelled | `52dS3k7Kdk9EB5cJj` | `jLzy39L7djCRr67SF` (In Process) |
| Inbox | `PjEZ39rXBdpNcpncs` | `MoZHQz3C4dSW4Atya` (Backlog) |
| Rework | `y9tsvb3AguKWhzCoF` | `jLzy39L7djCRr67SF` |
| Not Started | `XhDyShvuwhGWzWH2z` | `jLzy39L7djCRr67SF` |
| Low Priority | `M4JS9LfaypJbB97At` | `jLzy39L7djCRr67SF` |

## tools/list verdict — the arm selector

The deployed `create_card` schema read from the live server (`tools/list`, surfaced through the
session's tool search) advertises exactly: `board_id`, `list_id`, `swimlane_id`, `title`,
`description`, `default_checked`, `parent_id`. It does **not** advertise `position` — verdict:
**no**, absent. So the **pre-deploy arm** is the arm that ran. Consistent build facts: this
session's `dev-boards` catalog lists 39 tools against the repo registry's 41 (the cf-140 C11 pair
is still undeployed), and both service pins read `ghcr.io/ownyourio/wekan-mcp:v162`
(`services/dev/prod/values.yaml:485`, `services/gpu/prod/values.yaml:1156` and `:1193`).

## Run log — coordinator probes (live writes, 2026-12-03)

Transcribed from the coordinator's launch record; card and list ids verified against the reads
below.

| # | Call | Verbatim-shape answer |
|---|---|---|
| P1 | `tools/list` read of the deployed surface | `create_card` carries no `position` argument (schema above) |
| P2 | `create_card("PROBE cf-168 top-insert (delete me) A")` into **Inbox** (`PjEZ39rXBdpNcpncs`, swimlane `MoZHQz3C4dSW4Atya`) | id `y5YEMrCH7rfHyMKbH`; list grew 23→24; the new card read back **LAST** — the deployed create **APPENDS** (CONFIRMED through the tool itself) |
| P3 | `move_card(card_id=A, from_list_id=Inbox, to_list_id=Inbox)` — the **self-move** | A became card **FIRST** of 24 — the fallback head-insert law works on the deployed build |
| P4 | `create_card(…, position="top")` into **Cancelled** (`52dS3k7Kdk9EB5cJj`, swimlane `jLzy39L7djCRr67SF`) | The card was **ACCEPTED — no schema error** (extra kwargs pass through the deployed wrapper) and it **APPENDED LAST of 8 at `sort: 7`** (`get_card_details`): `7 == currentCards.length` of 8, the trace row 1 create-route arithmetic. `position` was **silently IGNORED, not rejected** |
| P5 | Disposal (OQ-3): `move_card(card_id=A, from_list_id=Inbox, to_list_id=Cancelled)` | The moved card also landed at the **destination head** (A first of 9). Both probes now parked in **Cancelled**, titled `PROBE cf-168 top-insert (delete me) A` / `… B`; deletion is owner-owned (no delete verb on the surface) |

P4 is the chunk's step-4 degrade check, and its answer is not the one the plan expected: the plan
(trace row 8) predicted the deployed build **rejects** an unknown argument; it does not. That
divergence is recorded in the Verdicts section and reported in RESULT, not smoothed.

The chunk's step-3 race pair (C/D back-to-back creates) was folded into P4 by the coordinator's
run and was therefore **not exercised**: no two cards were created near-simultaneously in this
window. The distinct-sorts half reads green today (A `-4` vs B `7`, below); the head-ordering
half of that probe is carried into the post-deploy checklist (step D4) and is **unproven** until
then.

## After-the-fact reads (this run, read-only)

Reads at the workspace stamp above; response order from `list_cards_in_list` IS board order, top
first.

**Cancelled** (`52dS3k7Kdk9EB5cJj`) — 9 cards, sorts from `get_card_details` per card:

| Board position | Card | sort |
|---|---|---|
| 1 | `y5YEMrCH7rfHyMKbH` — `PROBE cf-168 top-insert (delete me) A` | **-4** |
| 2 | `tiwGojZz3faRaQ4b7` | -3 |
| 3 | `8vioodG5qCeCrWLgd` | -2 |
| 4 | `Qtg6ugujrHLhZHQXQ` | -1.5 |
| 5 | `Cwv6gxBn3fA4bAXdT` | -1 |
| 6 | `uhPq6TRd9bEQ8Gnoc` | 0 |
| 7 | `y6PxArduWZhjF2Gaq` | 1 |
| 8 | `vD7nERo2r573bQRpN` | 2 |
| 9 | `sQnogKaMiPRFmNiiT` — `PROBE cf-168 top-insert (delete me) B` | **7** |

- Head-insert strict bound (Tests t2): A's sort is **strictly below every other live card** in the
  list (`-4 < -3 = min(siblings)`) — the `min - 1` law still readable live. B sits last at `sort 7`
  with the list at 9 cards: the count-derived create sort never moved it.
- Drift, unattributed: the coordinator measured A at `sort: -1` right after its move; this re-read
  measures `-4`, and the column now also carries a fractional `-1.5` (a UI drag-between value).
  Other head arrivals and drags touched this list after the probe window. The probe-moment numbers
  stand as the probe evidence; this table is current state for the sweep, and the negative walk
  feeds the DIVERGED arithmetic row below.

**Inbox** (`PjEZ39rXBdpNcpncs`) — 23 cards, **no `PROBE cf-168 …` title** in the list (head
`B72dXGJbjdh8zC4tS`, tail `3WumuuiR2LiLKWy6x` are normal follow-ups): the Inbox probe is no longer
sitting in the intake queue (AC5), and 24→23 confirms A left.

**Walk lists** (the pickup guard, Tests t5): `Rework` 0 cards; `Not Started` 1 card, head
`TismxTZmcfLRfB6pY` ("Alerting for Forgejo" — a normal card); `Low Priority` 0 cards. No probe
could sit in a walk list — the probes were created into Inbox/Cancelled and moved only within
those two lists. The walk lists' heads are recorded as after-the-fact guard reads.

**Structure reads, blast radius (AC6)** — after-the-fact state review can re-read:

- `list_lists`: 37 lists; the 12 named lists carry ids **identical** to the kickoff `board_context`
  snapshot (`STATE.json`, collectedAt 2026-12-03T00:40:16.780Z), so no list appeared, vanished or
  re-keyed across the probe window.
- `list_rules`: 23 rules — the provisioned shape (Auto-label Research, nine `Bucket:`
  createCard/moveCard pairs, four Std-checklists rules).
- `list_custom_fields`: 3 fields — `slug`, `session`, `Priority`.

No before-probe `list_rules`/`list_custom_fields` read was taken at kickoff; the no-drift claim is
grounded in the write surface instead — the probe window's only calls were `create_card` and
`move_card`, which touch no structure — plus the identical list-id set above.

## Post-deploy arm checklist (owner-run)

Only runnable after the owner's redeploy leg (merge → forge `build-containers.yaml` main-sync fan
publishes `:main` / `:yy.mm.N` → the `wekan-mcp:v162` pins in `services/dev/prod/values.yaml` and
`services/gpu/prod/values.yaml` move — Renovate proposes, never a hand bump → ArgoCD syncs). Every
step below is the exact call against board `TNQJ2BrXenZovngTS`; the Cancelled ids keep every
future card off the walk lists. The race pair here closes the pre-deploy half that was not
exercised.

- [ ] D0 Precondition: the two values files no longer show `wekan-mcp:v162` and ArgoCD is synced.
- [ ] D1 Re-read `tools/list` for `create_card` (the session's tool search): it must now advertise
      `position` (verdict **yes**) and the catalog should reach 41 tools. If `position` is still
      absent, the redeploy has not landed — stop; nothing below is valid.
- [ ] D2 Default arm (the OQ-1 ruling-A default): `create_card(board_id="TNQJ2BrXenZovngTS",
      list_id="52dS3k7Kdk9EB5cJj", swimlane_id="jLzy39L7djCRr67SF", title="PROBE cf-168 top-insert
      (delete me) PD-1")` with `position` omitted → response carries `position="top"`,
      `positioned=true`, `position_error=null`, and a `sort` value; `list_cards_in_list(board_id=…,
      list_id="52dS3k7Kdk9EB5cJj")` reads PD-1 as the **first** entry.
- [ ] D3 Opt-out arm: same call titled `… PD-2` with `position="bottom"` → response
      `position="bottom"`, `positioned=true`; `list_cards_in_list` reads PD-2 **last**;
      `get_card_details(board_id=…, card_id=PD-2)` shows the count-derived `sort` read back.
- [ ] D4 Race pair (closes the unexercised pre-deploy step 3): two back-to-back `create_card`
      calls (`… PD-3`, `… PD-4`, `position` omitted) → both head-insert; `get_card_details` for
      each shows **distinct** `sort` values (no identical-sort collision — the C01 de-tie leg's
      guarantee); `list_cards_in_list` shows the pair at the head. Then
      `move_card(board_id=…, card_id=PD-3, from_list_id="52dS3k7Kdk9EB5cJj",
      to_list_id="52dS3k7Kdk9EB5cJj")` and the same self-move for PD-4 → PD-4 first, PD-3 second
      (the head-ordering law a run may rely on).
- [ ] D5 Re-check the sort arithmetic (closes the DIVERGED row): `get_card_details` on PD-1…PD-4
      and on the two pre-deploy probes — are the head values **floored** (the v12.99 `minSafeSort`
      reading, never below 0) or **negative** (the old-style `computeTopSort` `min - 1` this run
      measured: A at `-1` probe-time, `-4` on re-read)? Record which, and re-stamp the DIVERGED
      row in the Verdicts section accordingly.
- [ ] D6 Response-keys check (plan OQ-2): every `create_card` answer on this arm carries all four
      keys `position`, `sort`, `positioned`, `position_error`.
- [ ] D7 Stamp flip (the doc ride named by the plan's owner-owned legs): flip the `source-only`
      evidence stamps to a dated live-probed stamp in
      `skills/wekan-mcp/references/call-shapes.md` (the `create_card` row's evidence cell + the
      legend) and in `skills/wekan-mcp/SKILL.md` (C02's stamped posture rows). Companion required:
      `tests/wekan-mcp/create-card-position.sh` t11 pins the `source-only` stamp and rejects
      live-availability tells, so a test round must re-pin that arm in the same change or the
      suite reads the truthful stamp as a violation.
- [ ] D8 Sweep: delete every `PROBE cf-168 …` card in **Cancelled** through the UI — the two
      parked ids below plus PD-1…PD-4 created here. Owner-owned: the surface has no delete verb.

## Parked probe cards — owner sweep

Both pre-deploy cards end in **Cancelled**; neither sits in Inbox. Full id context of this probe:
board `TNQJ2BrXenZovngTS`; destination lists Cancelled `52dS3k7Kdk9EB5cJj` (swimlane
`jLzy39L7djCRr67SF`) and Inbox `PjEZ39rXBdpNcpncs` (swimlane `MoZHQz3C4dSW4Atya`).

| Card id | Title (verbatim) | Location / state |
|---|---|---|
| `y5YEMrCH7rfHyMKbH` | `PROBE cf-168 top-insert (delete me) A` | Cancelled, head (sort -4); created into Inbox, self-moved there, then moved in |
| `sQnogKaMiPRFmNiiT` | `PROBE cf-168 top-insert (delete me) B` | Cancelled, last of 9 (sort 7); the `position="top"` degrade probe |

## Verdicts per plan trace row

Divergence summary (C03 AC8): rows 4 and 5 below contradict the plan's trace — the deployed build
does **not** reject an unknown `position` kwarg (it silently ignores it), and the live head-sort
arithmetic is negative on a build the chart pins as wekan chart `12.99.0`, where the v12.99
`minSafeSort` reading expects a floor at 0. Both are reported in RESULT; they are the coordinator's
replan call, not a wording fix.

1. Trace row 1 — create `sort = currentCards.length` (the live card count; a body `sort` is ignored) — **CONFIRMED**: A read back LAST of 24 on creation; B read back `sort: 7` while Cancelled held 8 — the count-derived value, equal to the create-route arithmetic.
2. Trace row 3 — a move recomputes the head `sort = computeTopSort = min - 1`, so a self-move is a head-insert — **CONFIRMED**: the P3 self-move made A first of 24 in Inbox; the P5 move-in made A first of 9 in Cancelled with `sort` strictly below every sibling (probe-time `-1`, re-read `-4 < -3`).
3. Trace row 1 race class — near-simultaneous creates can read the same live count and **tie** on identical sorts — **CONFIRMED (mechanism; live race pair deferred)**: both creates drew their sort from the uncoordinated live count, so two creates reading one count tie by construction; the C/D back-to-back pair was not exercised this window (folded into P4) and runs post-deploy as checklist step D4; the two live probes carry distinct sorts (`-4` vs `7`).
4. Trace row 8 — the deployed build rejects unknown arguments, so a `position="top"` create fails on v162 (the C02 degrade sentence's error shape) — **DIVERGED**: the call was ACCEPTED, not rejected — no pydantic/unexpected-keyword error; the extra kwarg passed through the deployed wrapper and `position` was silently ignored (B appended at `sort: 7`). No unknown-argument guard exists on the deployed surface: an early caller gets silence, not an error.
5. The v12.99 sort-arithmetic expectation (chart pins wekan chart `12.99.0`; the `minSafeSort(0)`-floor reading of `parseCardScalarFields`/`#5399` expects head sorts floored at 0) — **DIVERGED / needs-post-deploy-recheck**: head inserts produced negatives on the running build (`-1` measured probe-time, `-4` on re-read; the walked column also carries `-1.5` drags), i.e. old-style `computeTopSort` `min - 1` behavior on a build labeled 12.99.0. Re-measure against the floored expectation in checklist step D5 before stamping anything live.
