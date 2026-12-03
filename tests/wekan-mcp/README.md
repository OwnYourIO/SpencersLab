# tests/wekan-mcp — the wekan-mcp contract batteries

Static + offline-exec checks over `containers/wekan-mcp/wekan_mcp/server.py`
(the tool registry and payload shapes), the MCP catalog docs
(`skills/wekan-mcp/SKILL.md`, `references/call-shapes.md`), and the
the card runner prompt-hook + the wekan board context collector surfaces that
consume them. No suite here starts
a server or touches the network: the live `tools/list` readbacks stay
USER-owned (the deployed image lags the repo source).

Each suite takes check ids (`bash tests/wekan-mcp/card-details.sh t2 t3`); run
one whole only when none of its legs is a designed red for another chunk.

## Count literals: derived from the registry, never re-typed

Every tool-count claim in this tree is checked against the `@mcp.tool` /
`_write_tool` decorators in `server.py` by `tests/wekan-mcp/registry-parity.py`
(the single reader — modes `counts`, `claims`, `rows`). It answers
`20 21 41` today: cf-140 C11's two read tools (`list_card_activities`, `whoami`)
grew the read side off C07's 18, so 20 reads + 21 writes = 41 is the current
fact, and a future +1 moves the number without a suite edit. **Do not chase the
number when a count arm reddens** — the registry
is the source, so the doc or runbook that drifted is what gets fixed
(cf-68 FRICTION: hard-coded parity literals; DECISIONS 2026-11-04 C07 routing,
OQ-13: re-pinning counts in the pre-ticket `cf96-deploy` suite is allowed and
expected).

Six suites read it (`tools.sh`, `dependencies.sh`, `create-list.sh`,
`board-provisioning.sh`, `skill-surface.sh`, `create-card-position.sh`) plus
`tests/cf96-deploy/surface.sh`
t3 — the counts are read into `REG_READS/REG_WRITES/REG_TOTAL`, and doc claims
and table rows are compared against the registry rather than against prose.

Three consequences worth knowing before editing a suite:

- A claim is checked on the **line that makes it** where the suite scopes it
  (`tests/cf96-deploy/surface.sh` t3 over the deploy runbook): a stale
  `38 tools` / `17 reads` may not pass because a correct `39-tool` line sits
  elsewhere on the page (cf-106 C07 round 2, N5).
- `claims` deliberately skips a bare "the 5 dependency tools" — that names a
  subset, not the surface. The count-presence arms require one house-spelling
  claim per doc, so a doc cannot dodge the scan by rewording.
- A doc-facing arm that demands a literal token can collide with another suite's
  vocabulary ban over the same file. `create-card-position.sh` t12 used to
  require the string `moveCard` in the `create_card` row while
  `skill-surface.sh` t7 forbids every camelCase rules-engine token under
  `skills/wekan-mcp/` — no wording satisfied both (cf-168 C02 found it). Pin the
  **property** ("the row denies any move-card activity") and let the spelling
  follow the ban; a token pin is a coupling neither suite can see alone.

## Red posture in this tree (2026-12-03, after cf-168 C01 + C02 + C03)

C01's `create_card position` code (`f1abd056f`) and C02's documentation round
(`0956ce599`) landed, so every arm written before them is green, and C03's
`live-probe.md` plus the three plan-folder admit rows cleared the last two
cf-168 legs: **no designed red is left in this folder** — all 20
`create-card-position.sh` arms, `board-context.sh` and the full `gate.sh` are
green at this tree state (re-measured 2026-12-03). The two reds the table still
carries are both pre-existing and owned elsewhere — cf-85's c19 and cf-106's
c24, both inside `rulesync-surface.sh`, whose other 24 arms (c1-c18, c20-c23,
c25, c26) are green per-arm. Neither belongs to this folder. When a suite
reddens, attribute it before reading it as a defect here (FRICTION 2026-11-04:
these bash batteries abort at the first red, so run id-subsets). Arm counts
move when an arm is re-pinned, not when a doc changes:
`create-card-position.sh` 20 arms, `tools.sh` 10, `dependencies.sh` 11,
`board-provisioning.sh` 9, `card-activities.sh` 9, `rest-overview-v102.sh` 8
(since the cf-168 repair split its t5 into three legs), `preload-folds.sh` 7,
`create-list.sh` 6, `skill-surface.sh` 8, `card-details.sh` 5, `slug-stack.sh` 5.

| Leg | Status | Why |
|---|---|---|
| `create-card-position.sh` t1-t17 | green — C01 + C02 landed | the `position` argument, its two pure helpers (`_top_sort_target`, `_detie_sort`), the two legs (a target-gated `sort` PUT with no move-shaped body key, bounded de-tie), the four response keys, and every doc surface that describes them. Each was proven satisfiable against a scratch `server.py` carrying the chunk-described implementation, and each reddens again on its own fabricated drift, so green here means shipped, not untested |
| `tools.sh` t9, `dependencies.sh` t5, and the suites that nest `tools.sh` | green since `f1abd056f` | the sanctioned `create_card` signature-tail re-pin: every extension appends its optional argument last, so the tail is `default_checked`, `parent_id`, `position` and both arms read the two `None` defaults **by name** (the cf-123 lesson) so the next tail append cannot redden them for the wrong reason |
| `create-card-position.sh` t18 + `board-context.sh` (its t6 nests `agent-board-coord/gate.sh` t14) | green — the cf-168 plan-folder admit rows landed | the scope guard enumerates plan-folder admits one per ticket and had no `2026/2026-12-cf-168-*` row, so it read this ticket's own bookkeeping as a scope escape. The admit row now sits in all three suites that carry that list (`gate.sh` t14, `rulesync-surface.sh` c8, `agents-md.sh` c7 — the cf-85/cf-106/cf-140/cf-161 precedent), and both legs turned green together (`board-context.sh` 8 ok, the position suite 20 ok) |
| `create-card-position.sh` t19-t20 | green — C03's `live-probe.md` landed | they pin the shape of the ticket's probe record (arm verdict keyed on the `tools/list` reading, a self-contained post-deploy checklist, the parked probe ids under the probe title, the structure reads and a CONFIRMED/DIVERGED line per trace row); the landed file satisfies both. C03's live `dev-boards` reads stay outside this folder by design: no suite here starts a server or touches the network |
| `rest-overview-v102.sh` t5 | green, and now version-independent | it used to grep the literals `12.65` and `2026-10-30`, which reddened the doc fix it existed to police (`services/home/prod/Chart.yaml` carries wekan chart 12.99.0). It now asserts the header NAMES its chart-pinned version with a re-stamp date and that the Cards window stays traced against BOTH tags — the general rule for this folder: pin the property, never the literal a future round is entitled to move |
| `card-details.sh` t5 | green — C07's dev round landed the fail-the-call | a shipped-behaviour pin now: the executed half distinguishes a failed items read from a genuinely empty checklist offline; the mechanism half bans the swallow shapes, with a swallow-free /tmp copy as the green-side control, five fabricated degradations as red controls, and the typed `isinstance`-guard + raise spelling accepted at synthetic and file level (round-3 R3-M1) |
| `agent-perms/surface.sh` A15 | green (re-verified 2026-12-03) | the board context suite t6 (filename retained) still runs A15 as its own arm and prints a fold-back note when it is green |
| `agent-board-coord/gate.sh` t17 | green (re-verified 2026-12-03) | the row this table used to carry — "red, warm-location permissions drift, tracked outside cf-106" — is stale: the arm passes at this tree state (twelve coord-family files carry the family contract, committed files line-twinned at the pinned position, all four wrong-form mutants reject) |
| `agent-board-coord/rulesync-surface.sh` c19 | red — **unmasked, pre-existing, cf-85-owned**; nothing in this folder reddens it | c19 is cf-85's designed red for the single combined `slug` field, and `.rulesync/skills/boards/SKILL.md` still declares "exactly TWO board-level fields (`slug`, `Priority`)". It was neither fixed nor new here: the battery aborted at c8 until this ticket's admit row landed in that same list, so c19 had been **masked**, not absent — HEAD's own copy of the suite fails the identical arm against this tree. The flip is cf-85's own (boards source + mirrors + this arm in one commit, its DECISIONS D5). General lesson for this folder: a first-red abort hides every later designed red, so an arm that reddens the first time a battery reaches it is usually old, not caused |
| `agent-board-coord/rulesync-surface.sh` c24 | red — **unmasked, pre-existing, cf-106-owned**; nothing in this folder reddens it | c24's `pipeline-role-coord` window arm needs the sole-committer rule and the bounded `code-pr` push (`sole committer` + `ticket branch` + `never main`) inside a 900-character window of that skill's Git section, and cf-140's Git-section rewrite scattered those needles: measured with the suite's own `window.py`, the smallest span that satisfies the arm is **1554** (1500 fails, 1554 passes), so no wording is missing — the window is too tight for the reflowed prose. Pre-existing on two independent proofs: HEAD's copy of the suite fails the same arm against this tree, and C03's reviewer reproduced it at the `fab8d374a` blob. The re-pin belongs to cf-106's window (or to cf-140's rewrite, whichever the owner rules owns the span), never to a cf-168 edit |
