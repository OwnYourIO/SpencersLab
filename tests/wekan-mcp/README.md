# tests/wekan-mcp — the wekan-mcp contract batteries

Static + offline-exec checks over `containers/wekan-mcp/wekan_mcp/server.py`
(the tool registry and payload shapes), the MCP catalog docs
(`skills/wekan/wekan-mcp/SKILL.md`, `references/call-shapes.md`), and the
the card runner prompt-hook + the wekan board context collector surfaces that
consume them. No suite here starts
a server or touches the network: the live `tools/list` readbacks stay
USER-owned (the deployed image lags the repo source).

Each suite takes check ids (`bash tests/wekan-mcp/card-details.sh t2 t3`); run
one whole only when none of its legs is a designed red for another chunk.

## Count literals: derived from the registry, never re-typed

Every tool-count claim in this tree is checked against the `@mcp.tool` /
`_write_tool` decorators in `server.py` by `tests/wekan-mcp/registry-parity.py`
(the single reader — modes `counts`, `claims`, `rows`). Run it for the live
`reads writes total` fact and never re-type the number here: a future +1
moves the number without a suite edit. **Do not chase the
number when a count arm reddens** — the registry
is the source, so the doc or runbook that drifted is what gets fixed
(cf-68 FRICTION: hard-coded parity literals; DECISIONS 2026-11-04 C07 routing,
OQ-13: re-pinning counts in the pre-ticket `cf96-deploy` suite is allowed and
expected).

Eight suites read it (`tools.sh`, `dependencies.sh`, `create-list.sh`,
`board-provisioning.sh`, `skill-surface.sh`, `create-card-position.sh`,
`archive-card.sh`, `card-search.sh`) plus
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
  `skills/wekan/wekan-mcp/` — no wording satisfied both (cf-168 C02 found it). Pin the
  **property** ("the row denies any move-card activity") and let the spelling
  follow the ban; a token pin is a coupling neither suite can see alone.

## Red posture in this tree (2026-12-10, cf-169 test-writing round)

AD-193 window (2026-12-17, delete-checklist test round): `delete-checklist.sh`
t1-t6 and `tools.sh` t2 (with its t5/skill-surface t5 cascade) are DESIGNED RED
until C01's server.py + doc sweep land (the sanctioned half-change, cf-68
precedent; t7's non-vacuity controls pass at this tip). The AD-284 count drift
went un-re-pinned in THREE arms, all absorbed under the coord ruling of
2026-12-17 (extending DECISIONS D4's absorb style): `preload-folds.sh` a0,
`card-activities.sh` a1 and `create-card-position.sh` t2 each re-pin
21/41 -> 24/44 with a dated two-cause attribution comment (AD-284's missed
re-pin + AD-193's +1) and are red at base until the same landing.

AD-384 window (2026-12-19, AD-384 C01 test round): `card-search.sh` a1-a7 are
DESIGNED RED until the `search_cards` read tool + the doc/count re-pin sweep
(22/28/50 -> 23/28/51) land in `server.py`; a8 is green at HEAD by design (the
no-new-dependency guard) and a9's non-vacuity controls are green at this tip
(compliant fixture satisfies every checker; eleven drifts each redden exactly
their arm), so a red in a8/a9 names a broken harness, never a missing
implementation. **Window CLOSED**: dev's `9a7ab4c0b` landed the tool + doc
sweep and the suite reads 9/9 green; the review-round repair re-pinned the
six inherited count literals (tools.sh t2 — the arithmetic home four nested
suites read — create-card-position.sh, delete-checklist.sh,
custom-field-mgmt.sh, preload-folds.sh, card-activities.sh) onto 23/28/51
with the dated attribution the folder's absorb pattern carries.

This folder carries a pre-declared designed-red window for cf-169 (plan
cascade note, cf-168 precedent): `card-details.sh` t2/t6/t7 are red until C01
lands the 17-key comments block in `server.py`, and t4's doc-parity half stays
red until C02 moves the SKILL.md enumeration. AD-376 window (2026-12-19,
AD-376 C01 test round): `custom-field-mgmt.sh` t1-t6 are DESIGNED RED until
the three custom-field verbs (rename/replace-options/delete) land in
`server.py` + the doc sweep re-pins the counts 47 -> 50; t7's non-vacuity
controls pass at this tip (compliant fixture + five drifts). The window
closes the same way once the chunk lands. t1/t3/t5 and every other suite
here are green at this tip except the two attributed pre-existing reds noted
below; the cf-169 arms were proven satisfiable against
scratch implementations (`/tmp/opencode/cf169-t7-proof/`,
`/tmp/opencode/cf169-c03-proof/`) and their synthetic controls pass at this
tip, so a red names missing implementation, never a broken harness. The cf-168
round ended with no designed red left in this folder; this window closes the
same way once C01–C03 land.

Re-measured at the plan base `5b968ceb7` (2026-12-10): two pre-existing reds
postdate the 2026-12-03 measurements this section carried — `board-context.sh`
(t6 nests `agent-perms/surface.sh`, whose A11 arm fails on
`.rulesync/subagents/agent-dev-pr.md` git-rows drift) and
`create-card-position.sh` t18 (which nests `board-context.sh`). Both fail at the
base checkout, neither belongs to cf-169: attribute, never fix here. The two
older table-carried reds stand as measured: cf-85's c19 and cf-106's c24, both
inside `rulesync-surface.sh`, whose other arms are green per-arm. Neither
belongs to this folder. When a suite reddens, attribute it before reading it
as a defect here (FRICTION 2026-11-04: these bash batteries abort at the first
red, so run id-subsets). Arm counts move when an arm is re-pinned, not when a
doc changes: `create-card-position.sh` 20 arms, `tools.sh` 10,
`dependencies.sh` 11, `board-provisioning.sh` 9, `card-activities.sh` 9,
`rest-overview-v102.sh` 8 (since the cf-168 repair split its t5 into three
legs), `preload-folds.sh` 7, `create-list.sh` 6, `skill-surface.sh` 8,
`card-details.sh` 7, `archive-card.sh` 7 (AD-284 C01), `delete-checklist.sh` 7
(AD-193 C01), `custom-field-mgmt.sh` 7 (AD-376 C01), `card-search.sh` 9
(AD-384 C01), `slug-stack.sh` 5.

| Leg | Status | Why |
|---|---|---|
| `create-card-position.sh` t1-t17 | green — C01 + C02 landed | the `position` argument, its two pure helpers (`_top_sort_target`, `_detie_sort`), the two legs (a target-gated `sort` PUT with no move-shaped body key, bounded de-tie), the four response keys, and every doc surface that describes them. Each was proven satisfiable against a scratch `server.py` carrying the chunk-described implementation, and each reddens again on its own fabricated drift, so green here means shipped, not untested |
| `tools.sh` t9, `dependencies.sh` t5, and the suites that nest `tools.sh` | green since `f1abd056f` | the sanctioned `create_card` signature-tail re-pin: every extension appends its optional argument last, so the tail is `default_checked`, `parent_id`, `position` and both arms read the two `None` defaults **by name** (the cf-123 lesson) so the next tail append cannot redden them for the wrong reason |
| `create-card-position.sh` t18 + `board-context.sh` (its t6 nests `agent-perms/surface.sh`) | red again — re-measured 2026-12-10, pre-existing at plan base `5b968ceb7`, owned elsewhere | the cf-168 admit-row repair still holds (plan-folder admits sit in `gate.sh` t14, `rulesync-surface.sh` c8, `agents-md.sh` c7 — the cf-85/cf-106/cf-140/cf-161/cf-168 precedent cf-169's C04 extends). The new red is one level deeper: `agent-perms/surface.sh` A11 fails on `.rulesync/subagents/agent-dev-pr.md` declared git-rows drift — nothing cf-169 touches. C04's sweep attributes it; the fix belongs to whatever ticket moved those git rows |
| `create-card-position.sh` t19-t20 | green — C03's `live-probe.md` landed | they pin the shape of the ticket's probe record (arm verdict keyed on the `tools/list` reading, a self-contained post-deploy checklist, the parked probe ids under the probe title, the structure reads and a CONFIRMED/DIVERGED line per trace row); the landed file satisfies both. C03's live `dev-boards` reads stay outside this folder by design: no suite here starts a server or touches the network |
| `rest-overview-v102.sh` t5 | green, and now version-independent | it used to grep the literals `12.65` and `2026-10-30`, which reddened the doc fix it existed to police (`services/home/prod/Chart.yaml` carries wekan chart 12.99.0). It now asserts the header NAMES its chart-pinned version with a re-stamp date and that the Cards window stays traced against BOTH tags — the general rule for this folder: pin the property, never the literal a future round is entitled to move |
| `card-details.sh` t5 | green — C07's dev round landed the fail-the-call | a shipped-behaviour pin now: the executed half distinguishes a failed items read from a genuinely empty checklist offline; the mechanism half bans the swallow shapes, with a swallow-free /tmp copy as the green-side control, five fabricated degradations as red controls, and the typed `isinstance`-guard + raise spelling accepted at synthetic AND file level (round-3 R3-M1); its offline transport learned the cf-169 comments/export routes so the shipped legs stay readable once the tool grows the block |
| `card-details.sh` t2/t4/t6/t7 | designed red — cf-169 Test Writing round (2026-12-10), per the plan cascade note | t2's KEYS and t4's count re-pin to the 17-key contract (the comments block, DECISIONS D2/D3 — the key-set home is t2's literal alone, t4 reads it, so no parallel truth); t6 pins the comments-leg statics (constants 50/10 by value, the three routes with the EXACT `fields=comments&cardId=…&attachments=false` query, the block/item key sets, the timestamps vocabulary, the `/api/users` and webhookResponse/avatar bans — twelve mutations plus two synthetic green shapes all pass at this tip) and turns green with C01; t7 runs the tool offline through the eleven AC4 scenario arms (join, stamp-wins, both degrade arms, cap, fail-the-call, leak, empty, stability, modified_at) — green-side-proven against the scratch reference in `/tmp/opencode/cf169-t7-proof/`; t4's SKILL.md enumeration half closes only with C02 |
| `agent-perms/surface.sh` A15 | green (re-verified 2026-12-03) | the board context suite t6 (filename retained) still runs A15 as its own arm and prints a fold-back note when it is green |
| `agent-board-coord/gate.sh` t17 | green (re-verified 2026-12-03) | the row this table used to carry — "red, warm-location permissions drift, tracked outside cf-106" — is stale: the arm passes at this tree state (twelve coord-family files carry the family contract, committed files line-twinned at the pinned position, all four wrong-form mutants reject) |
| `agent-board-coord/rulesync-surface.sh` c19 | red — **unmasked, pre-existing, cf-85-owned**; nothing in this folder reddens it | c19 is cf-85's designed red for the single combined `slug` field, and `.rulesync/skills/boards/SKILL.md` still declares "exactly TWO board-level fields (`slug`, `Priority`)". It was neither fixed nor new here: the battery aborted at c8 until this ticket's admit row landed in that same list, so c19 had been **masked**, not absent — HEAD's own copy of the suite fails the identical arm against this tree. The flip is cf-85's own (boards source + mirrors + this arm in one commit, its DECISIONS D5). General lesson for this folder: a first-red abort hides every later designed red, so an arm that reddens the first time a battery reaches it is usually old, not caused |
| `agent-board-coord/rulesync-surface.sh` c24 | red — **unmasked, pre-existing, cf-106-owned**; nothing in this folder reddens it | c24's `agents-role-coord` window arm needs the sole-committer rule and the bounded `code-pr` push (`sole committer` + `ticket branch` + `never main`) inside a 900-character window of that skill's Git section, and cf-140's Git-section rewrite scattered those needles: measured with the suite's own `window.py`, the smallest span that satisfies the arm is **1554** (1500 fails, 1554 passes), so no wording is missing — the window is too tight for the reflowed prose. Pre-existing on two independent proofs: HEAD's copy of the suite fails the same arm against this tree, and C03's reviewer reproduced it at the `fab8d374a` blob. The re-pin belongs to cf-106's window (or to cf-140's rewrite, whichever the owner rules owns the span), never to a cf-168 edit |
