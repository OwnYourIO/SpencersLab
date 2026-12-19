# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions

- This ticket adds no chart and touches no `charts/wekan/` file: the lane-inert law
  (`tests/wekan-board-provision/lane-inert.sh`) must stay green by NOT being disturbed.
- Vocabulary single-homes stay where they are: `CHECKLIST_SPEC` / `RULES_ARTIFACT` live in
  `scripts/provision-board.py`; a consumer imports them (the
  `scripts/board-checklist-backfill.py` `load_generation()` precedent), never copies them.
- Suite shape: per-directory bash scripts run as `bash tests/<dir>/<file>.sh [arm ids]`,
  scratch under `/tmp/opencode/`, static/offline where the subject is a file, planted-mutant
  controls on every negative grep.

## Decisions

- 2026-12-18 cord: **Test Writing resolved with zero test files** — the approved plan's C01
  carries "Tests: None — docs-only per the owner's pivot ruling; the validation is the plan's
  Commands block." No `agent-test` session is launched; `test_session` stays null and every
  later agent validates via the Commands block (dev runs them, review re-runs them).

- 2026-12-18 plan: **D1 — detect-only, machine-enforced.** The job performs no write call in
  any branch: no apply, no sync, no enabling flag, and not even an alert written to the board.
  Rejected: the decomposed five-single-action REST apply (cf-178 R1 Q4 — extras have no REST
  write path and the split shape loses deterministic checklist order); DDP apply (protocol risk
  the owner has not authorised an agent to hold; cf-178 card A). Why: the board's rule set is
  what the whole AI pipeline reads at kickoff, so a wrong unattended write is an outage. The
  ban is a test, not a comment (C01 AC2 / C02 w8).
- 2026-12-18 plan: **D2 — one new script, the engine's normalization imported.**
  `scripts/wekan-rules-drift.py` owns capture + normalization + diff; the comparison law
  (items ordered, checked sorted) is mirrored in one helper and PINNED to agree with the
  engine's `checklist_extras_drift` (C01 s8). Rejected: refactoring `provision-board.py` to
  expose a reusable comparator (blast radius on another ticket's pinned surfaces —
  `surface.sh`/`checklist-cutover.sh` grade the engine as an interface); feeding a synthesised
  schema-2 snapshot through `provision-board.py --fixture` (the engine requires the whole board
  snapshot — swimlanes, lists, labels — so a rules-only capture would emit list/label/rule
  creates the CI job has no basis to claim).
- 2026-12-18 plan: **D3 — canonical side = `RULES_ARTIFACT`, superseded artifacts are read for
  classification only.** The README's "the snapshot of production the drift diff is measured
  against" line about `kickoff-merge` describes what production RUNS, not what it SHOULD; the
  engine's pointer is the desired state and the drift job follows the engine. Rejected:
  diffing against `CHECKLIST_SPEC` alone (it would miss an artifact that drifted from the spec
  — the equality is pinned by `checklist-cutover.sh` t8, which no CI lane runs) — so the job
  runs BOTH legs itself: live-vs-artifact (the verdict) and artifact-vs-spec (a self-check that
  reports a repo fault as a repo fault).
- 2026-12-18 plan: **D4 — match on enabled + createCard + the title prefix, never the rule
  `_id`.** `--rule-id` exists as an operator override only. Rejected: the README's recorded id
  `KXjnRdcYeYMyrHa6q` as a default (a README fact that goes stale on the owner's next import);
  matching all rules (the board legitimately carries dozens of `Pipeline: <list>` pairs).
- 2026-12-18 plan: **D5 — env pair `WEKAN_BASE_URL` + `WEKAN_TOKEN`, site-root form with the
  `/api`-suffix refusal.** These are the deployed readonly MCP server's env names and the
  provision skill's. Recorded, not unified: `scripts/board-checklist-backfill.py` reads
  `WEKAN_URL` for its apply leg — a divergence this ticket does not touch, because renaming a
  working apply tool's env contract is not this job's blast radius.
- 2026-12-18 plan: **D6 — three exit codes with fail-closed as a hard rule.** 0 clean or
  known-generation, 1 drift, 2 cannot-grade (missing credential, unreachable host, unreadable
  rule shape, absent `enabled` data). Rejected: skipping green when unconfigured — the parent
  follow-up card's ruling that "a silently-skipped drift job is the same as no drift job".
- 2026-12-18 plan: **D7 — the suite never touches the network.** `--rules-file` takes a
  captured rules array, so every drift mode is proven from fixtures offline; the live read is
  proven only by a `workflow_dispatch` fire, which is owner-gated behind the mint. Rejected:
  a live-reading test (it would be flaky, credential-bearing and a board read from CI on every
  review).
- 2026-12-18 plan: **D8 — alert-shaped output now, alert transport later.** The text report's
  first line is ≤240 chars, the ceiling the repo's two HA-push surfaces already use, so an
  alert step is a one-step add; the transport itself is plan Q1 and the plan ships on job-red.
- 2026-12-18 plan: **D9 — generation classification decides the exit, `--strict` opts out.**
  A live rule that byte-for-byte matches a tracked superseded artifact is a known, recorded,
  owner-pending state; an unknown generation is the accident. Rejected: red on any drift from
  CURRENT (plan Q4 option (a)) — it would burn the alert nightly on a gap the README already
  tracks. The warning line always names the matched file and the CURRENT file, so nothing is
  hidden.
- 2026-12-18 plan: **D10 — two chunks, on the fence-parity law, not on file count.** The
  workflow file's existence is what makes `forgejo-ci-surface.sh` t1's family census and the
  three changed-path admit unions false, so those fences move in the same commit set as the
  file; the prose census in `.rulesync/rules/overview.md` + regenerated `AGENTS.md` is true
  only once the file exists. Rejected: a third docs-only chunk (a chunk that cannot merge
  green without its sibling is not a chunk); one mega-chunk (the script's behaviour surface is
  reviewable alone, and the workflow adds nothing to review there).
- 2026-12-18 plan: **D11 — schedule shape mirrors the family.** Daily `'23 7 * * *'` + an
  input-free `workflow_dispatch` (branch testing needs it: schedules read from the default
  branch only), `contains(vars.ROLE, 'dev')` narrow on unset, `runs-on: ubuntu-26.04`,
  `timeout-minutes: 10`, no container, python3 and jq from the job image's inherited
  inventory. Rejected: no ROLE guard (the `aislop.yaml`/`rulesync.yaml` posture is justified by
  reading only the checkout; this job reads an external production board with a credential that
  exists on one instance); a `select` input (fenced out of the family by
  `forgejo-ci-surface.sh` t10).
- 2026-12-18 plan: **D12 — two new suites, one per convention.** `tests/ad-184-rules-drift/`
  for the script's behaviour (the per-ticket convention) and
  `tests/services/forgejo-wekan-rules-drift.sh` for the workflow's static shape (the
  per-workflow family convention beside `forgejo-renovate.sh` etc.). Rejected: one suite doing
  both, which would leave the workflow unfenced in the directory its siblings live in.
- 2026-12-18 plan: **D13 — the card's blocked-on line is re-worded, not dropped.** The
  already-authenticating PAT AD-178 established is a Forgejo credential; the gate here is a
  WeKan read token minted in WeKan's own UI. Same class of owner leg, different surface.
- 2026-12-18 cord: **owner in-session directive — easy models for ALL work.** Every subagent
  launch on this run takes its `route:<role>-easy` cell (plan-easy, test-easy, dev-easy,
  review-chunk-easy, final review on plan-easy, explore/research/deploy-easy as launched).
  Recorded as the run's model override; the planner restart (fresh `agent-plan` on
  route:plan-easy) supersedes the prior session.
- 2026-12-18 plan (restart verify-pass): restored the blank `FRICTION.md` template into the
  ticket folder — the prior plan session minted every other template file but this one, and
  the folder contract has every agent read it at run start. Pure template copy, no content;
  the restart verification found every other artifact (plan file, C01/C02, STATE.json,
  DECISIONS.md D1-D13, CARD.yaml, QUESTIONS.md, EXPLORE.md) coherent: chunk table == chunk
  files == STATE.json chunks, both chunks carry ACs + Tests lists, the plan's Commands
  covers every new/regression suite, and Q1-Q5 each carry options + a taken best guess.
  No other edits; `plan_status` stays `draft`.
- 2026-12-18 plan (replan round, PIVOT): **D14 — the owner pivoted the ticket mid-replan:
  context artifact only, no automation of any shape.** The owner's ruling (QUESTIONS.md's
  DIRECTION PIVOT entry) supersedes the whole Forgejo-job reframe AND the Q1-Q5 answers that
  shaped it (they stand as history only, moot): NO workflow file, NO schedule, NO script, NO
  Actions secret, NO drift-detection automation — "drift detection is whatever agent work
  surfaces". Dropped with it, this same replan round: the C01 script + coverage-leg design
  and the C02 guardless workflow + fence/prose re-fences (both chunk files reworked before
  landing any of it — the mid-round writes to the plan/chunks were re-shaped, not carried
  forward), D1-D13's machinery survives only as history (D13's lane-inert law and D2's
  citation-not-restatement discipline carry into the new chunk). The GAP the ticket now
  serves: agent sessions read the LIVE board's checklists at claim and get the drifted
  `kickoff-merge` generation with no signal that git holds the newer canonical generation
  awaiting the owner's re-import. The design: `charts/wekan/rules/AGENT-CONTEXT.md` (the
  canonical-generation + live-lag + consumption-law doc, citing the README §CURRENT as its
  single truth) + ONE hook sentence in `.rulesync/skills/boards/SKILL.md`'s
  checklist-consumption area (the boards skill is MUST-loaded at run start by both
  board-coord variants and the intake assistant — the one surface every checklist-reading
  agent passes) + one additive README pointer. ONE docs-only chunk. Rejected hook
  placements: `pipeline-kickoff` (coord-only — misses the intake assistant and non-coord
  board readers), a CARD.yaml annotation (the schema home is the wekan-mcp skill's block —
  a per-card stamp goes stale per card and the schema is not this ticket's to widen), and
  the agent sources' load lists (18 generated surfaces for one sentence — blast radius the
  pivot's "minimal" law forbids). Rejected: an on-demand diff script (the round's option 1 —
  still automation the owner dropped). The standing owner leg is unchanged: the re-import
  itself (cf-196 D21); when it lands, the artifact's one dated-fact line refreshes from the
  README it cites.

## Deferred

- An HA REST (or any) alert transport, if the owner answers plan Q1 with (a): one step plus one
  secret, riding the script's already alert-shaped first line and its dedup-free single-fire
 -per-run posture.
- Unifying `WEKAN_URL` (backfill script) with `WEKAN_BASE_URL` (MCP + skill + this script) into
  one repo env vocabulary — needs its own ticket because it touches a working apply tool.
- Whole-board rule coverage (the per-list `Pipeline:` pairs, labels, lists, custom fields) in
  CI, if plan Q5 comes back yes; today that is the offline engine's and the skill's procedure.
- The live first-fire read-back, which cannot happen until the owner mints (plan Q3).
