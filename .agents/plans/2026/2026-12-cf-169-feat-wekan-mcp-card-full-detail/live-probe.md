# cf-169 live-board probe record — pre-deploy arms (AD-169)

Evidence for `chunks/C04.md` and DECISIONS D7: what the **deployed** `dev-boards`
build actually answers today, recorded through read-only MCP calls, plus the
owner's post-deploy checklist for the card's live-verify AC and the
dependency-gate evidence line (card AC 4). The pre-deploy arms ran; the
post-deploy arms cannot run before merge → build → tag/pin move → ArgoCD sync,
so they are written below as the owner-run checklist (cf-168 OQ-4 pattern).

Provenance: staged by the C04 dev session (`ses_d9ceb8546ffe7ntYs7hTe1TOZ9`) at
`/tmp/opencode/cf169-stage/live-probe.md` because the implementer permission
floor denies `agent-dev-*` any `.agents/plans/*/*` write; the coordinator lands
this file into the ticket folder byte-identically (cf-168 C03 landing pattern).

## Scope and ground rules

- Every arm below is a **read-only** `dev-boards` call (the tier this pipeline
  carries). This chunk wrote nothing to the board: no claim, no move, no
  comment, no field write (chunk Notes law — the claim itself is the coord's).
- Deployed-build note (identical for all three arms): the fleet pins
  `ghcr.io/ownyourio/wekan-mcp:v162` at this tip —
  `services/dev/prod/values.yaml:486` (the `dev-boards` endpoint),
  `services/gpu/prod/values.yaml:1251` (wekan-readonly), `:1288` (wekan-admin).
  The C01 `comments` block exists only in repo source (tip `7e9b04bb6` + the
  uncommitted C04 carry), so per the deployed-build lag law the live answers
  below are the pre-C01 shape BY DESIGN — the lag law is a claim, the probe is
  the fact.
- Clocks: workspace-local ISO-8601 with offset (the cf-96 OQ4 stamp law).

## Pre-deploy arms (run 2026-12-10T20:11–20:13-07:00)

### Arm 1 — `get_card_details(TNQJ2BrXenZovngTS, yzaKBabEzknsBhfaE)` — 16 keys, no `comments`

Run 2026-12-10T20:11:00-07:00 (Code Mode `tools["dev-boards"].get_card_details`,
`dev-boards` session catalog). The answer carried EXACTLY the 16-key set, in
stored order:

`id, card_number, title, description, list_id, swimlane_id, archived, sort,
parent_id, label_ids, labels, custom_fields, slug_stack, current_slug,
checklists, dependencies`

No `comments` key — the `:v162` baseline EXPLORE §8 measured, re-confirmed
after C01–C03 landed on the branch, exactly as the lag law predicts. The
unexpected arm (a 17-key payload WITH `comments`, i.e. someone deployed ahead
of the plan) did NOT occur.

### Arm 2 — `list_comments` on the same card — items + `created_at: null`

Run 2026-12-10T20:11:00-07:00 (same call batch). 8 items, each exactly
`{id, comment, author_id, created_at}` with **`created_at: null` on every
item** — the RESEARCH F1 symptom (pinned wekan 12.99 thin serialization,
upstream #6961) live on this card. Item ids in array order:
`cSeu4iwwZ67jMDMJq, zeaKXPJbgG8oQdZBy, 5a6LwgZpGQTrDY2Xk, GsaC5hEBGNBc6PG7S,
GKdFDjMywmrhjaFbJ, HLtvejbwk59XKMWgB, RqLXEJWmukiDa2DYq, otb39s3t46JQ3wpBw`.

The thread grew from the 3 items EXPLORE §8 / RESEARCH F1 recorded (the card
accumulated the coord's claim/takeover/plan/progress comments); the SHAPE fact
is unchanged. The array again read newest-first — head is the newest coord
progress comment, tail is the RUN CLAIMED comment (own text stamps it
`2026-12-09T07:04:20-07:00`, the earliest self-stamped) — corroborating RESEARCH
F6: the route passes no sort, so array order is an index-order accident, never
a time contract. The C01 `get_card_details.comments` block is the time-ordered
read that replaces this.

### Arm 3 — `tools/list` census — 39 (the 39-vs-41 lag fact)

Run 2026-12-10T20:12:30-07:00, direct tokenless streamable-HTTP handshake
against `https://mcp.dev.scifi.farm/boards/mcp` (recipe home:
`skills/wekan-api/references/wekan-mcp-ops.md` "Verifying a server directly"),
session `eb4f4f694bf242298c0375e40f9f59a3`. Census: **39 tools** — matching
this session's `dev-boards` catalog view (also 39). `list_card_activities` and
`whoami` are ABSENT (cf-140 C11 reads still undeployed; the 39-deployed vs
41-source delta), the advertised `get_card_details` schema is `(board_id,
card_id)` with no comments in its docstring. Repo source registers
`20 21 41` (`registry-parity.py counts`, re-run this sweep) — a build carrying
the cf-169 block will answer 41 with the 17-key payload; until then consumers
ride the `tools/list`-probe degrade law.

## POST-deploy owner checklist (card AC 2 live half)

Owner: the owner, or the next board run whose `dev-boards` catalog carries the
new build (D7). Window: after merge → forge `build-containers.yaml` fan →
`services/{dev,gpu}/prod/values.yaml` move off `:v162` (Renovate/owner leg,
never a hand bump) → ArgoCD sync.

1. Re-run `get_card_details` on a card WITH comments — expect the 17th key, the
   `comments` block: joined non-null `created_at` (or the named degrade arms
   `timestamps: "per-comment"` / `"unavailable"`), and `author_name` filled or
   null — run the anonymize caveat check (if names read as `user1`-style
   placeholders, `anonymizeExportUsers` is on and the tool cannot tell from the
   answer). Bearer legs P1 (scoped-export curl on this card: rows + `users[]`
   shape) and P2 (Admin Panel Security: `disableAllExport` /
   `disableExportAvatars` / `anonymizeExportUsers`) ride RESEARCH's
   Open-questions section in the same window.
2. Consume it in a claim: kickoff answers + intake amendments read from the ONE
   call, with NO `get_card` and NO `list_comments` for the claimed card (the
   card's live-verify AC — a claim that still spends the extra reads is a
   finding).
3. Flip `source-only 2026-12` → live stamps (date + probe note) in
   `skills/wekan-mcp/references/call-shapes.md` — the evidence-stamp upgrade the
   rows carry in waiting.
4. Record whether the export names came back real or placeholdered
   (`anonymizeExportUsers`), so the docs caveat gains its live state.

## Dependency-gate evidence (card AC 4)

The AD-169 → AD-165 `related-to` edge exists and gated correctly: CARD.yaml
`dependencies` carries `{to_id: KJERuwGaafRWc6jWT, type: related-to, color:
"#eb144c"}`; at claim AD-165 sat in Test (RUN CLAIMED comment, the card's own
gate record — Test/Finished/archived is the satisfied test), and it stands
unmerged in Review at `5c5a036a0` at C04 time, which is why the merge ORDER is
an owner leg: D6 — the owner lands cf-165 first, this branch then rebases onto
`main` and re-runs the full battery. This run's claim rode the human-approved
RUN SUPERSEDED takeover recorded in STATE.kickoff.claim (fresh set
`f1bac63a-1185-455e-84ca-d3e845a5b079` over dead generation
`7266ffa6-7183-4638-876c-ce900820f190`, owner answer via the one sanctioned
question, 2026-12-10).

## Full-battery sweep (2026-12-10 20:12–20:45-07:00, tip `7e9b04bb6` + C04 landing)

Plan Commands block, glob form per FRICTION. Green: `py_compile`;
`registry-parity.py counts` = `20 21 41`; `claims` (4-file);
`card-details.sh` 7 ok; `tools.sh` 10 ok; `skill-surface.sh` 8 ok;
`slug-stack.sh` 5 ok; `board-provisioning.sh` 9 ok; `card-activities.sh` 9 ok;
`create-list.sh` 6 ok; `dependencies.sh` 11 ok; `preload-folds.sh` 7 ok;
`rest-overview-v102.sh` 8 ok; `containers/wekan-mcp-login.sh` 6 ok;
`boards-deps/surface.sh` 14 ok; `gate.sh` full (23 ok, rc 0);
`agents-md.sh` full (14 ok, rc 0); `rulesync generate` twice (second a no-op) +
`--check` clean; `node --test tests/opencode/*.test.ts` 530 pass / 0 fail;
`npm ci` + pinned tsc gate (`typescript@7.0.2` + `@types/node@26.6.6`, NEVER
bare tsc) rc 0; `npx aislop ci --changes` 0 errors / 0 warnings / 0 fixable.
`docker build => no-daemon, CI-deferred` (designed passing shape, cf-77 —
`.forgejo/workflows/build-containers.yaml` is authoritative).

Attributed-red roster, VERBATIM, each proven pre-existing vs plan base
`5b968ceb7` (the test round measured all five there — FRICTION rows 9–10;
re-verified cheaply below):

| # | Line | Owner ticket | Pre-existence proof vs `5b968ceb7` |
|---|------|--------------|-----------------------------------|
| 1 | `tests/cf96-deploy/surface.sh` t3 — runbook deployed-39 ledger vs registry-41 | cf-165 C02 (`ae530f77c` repairs it on that branch) | EXPLORE §9 measured it RED at base; this branch touches no `tests/cf96-deploy/` file (`git diff --name-only 5b968ceb7..HEAD` empty for that dir) |
| 2 | `tests/agent-board-coord/rulesync-surface.sh` c19 — boards skill still counts "exactly TWO board-level fields" | cf-85 designed red (the flip is cf-85's lane) | trigger string present at base (`git show 5b968ceb7:.rulesync/skills/boards/SKILL.md` matches) |
| 3 | `tests/agent-board-coord/rulesync-surface.sh` c24 — `pipeline-role-coord` Git section push-bound clause | cf-106 window | this branch touches neither `.rulesync/skills/pipeline-role-coord/` nor the suite |
| 4 | `tests/wekan-mcp/board-context.sh` — A11[C02]: `.rulesync/subagents/agent-dev-pr.md` devpr git rows | agent-perms A11 chain | offender byte-identical base↔HEAD (md5 `30ae1bd462714eca2ad2d52daeeebcbc` both); proven at base checkout, FRICTION row 10 |
| 5 | `tests/wekan-mcp/create-card-position.sh` t18 — nests `board-context.sh` | same A11 chain (inherits row 4's red) | follows row 4; t18's only input is `board-context.sh` |

Attribute, never fix (D6 + plan Out-of-scope). `rulesync-surface.sh` full-suite
rc 1 is rows 2–3 only (aborts at c19, c24 proven by id-subset).

Surface guard: `git diff --name-only $(git merge-base main HEAD)..HEAD`
(merge-base = `5b968ceb7`) answers the 12 ticket-folder files + C01
`containers/wekan-mcp/wekan_mcp/server.py` + C02's six doc homes + C03's
`detect.ts`/`detect-render.ts`/`card-runner-detect.test.ts` + the test round's
`card-details.sh`/`tests/wekan-mcp/README.md`; the uncommitted diff adds only
the boards source+generated pair (this chunk's carry row (b)) — everything ⊆
the four chunks' declared files + the TEST-stage files + the ticket folder:
CLEAN.

## Notes

- Sweep NOTES (DECISIONS Deferred, FRICTION row 13): `containers/wekan-mcp/README.md`
  "Tools exposed" sits exactly ONE key short of a full payload enumeration
  (only `list_id` absent) — the day an edit adds `list_id` there it mints a
  second full-enumeration home and reddens `card-details.sh` t4's sole-home
  scan. The single home stays `skills/wekan-mcp/SKILL.md`'s Card details block
  section; no prose change to that README this ticket.
- Arm 2's 8-vs-3 item count is the thread growing under the run, and it is the
  D2 cap-keeps-the-newest law in miniature: intake amendments ride the tail, so
  a 50-cap dropping the oldest head keeps what a claim must read.
- The admit rows for this ticket folder (`gate.sh` t14, `rulesync-surface.sh`
  c8, `agents-md.sh` c7) and the two `card-details.sh` t4 message strings
  ("16-field" → "17-field", prose only, pins untouched) land via
  `/tmp/opencode/cf169-stage/cf169-c04-tests.patch` (`git apply`), staged here
  because the implementer floor denies `tests/**` — same routing as cf-168 C03.
  Verified: patch copies run green against this repo (gate 23 ok, agents-md 14
  ok, c8 ok, card-details 7 ok) and every review-time changed path admits.
