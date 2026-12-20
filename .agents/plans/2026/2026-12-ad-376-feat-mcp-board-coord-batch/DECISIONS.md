# DECISIONS.md — append-only (coord/plan-worn)

## D1 — 2026-12-19 — batch registration shape (owner ruling via sanctioned question)
The owner directed an 8-card batch (AD-376..AD-383) into ONE coord session with ONE
agent-plan pass, max 5 concurrent subagents, related-to edges honored (377 waits 376;
378+380 wait 377). The one-card-per-session law collides; resolved by ask:
**anchor-claim AD-376 only** (`setId 6c8864f9-9e67-4984-b188-f636c928e58c`); the other
seven cards run unregistered under this anchor — their Executing→Review moves and
intake ride HANDOFF.md + card comments, per the owner's fallback route. Rejected:
zero-claim handoff dispatch (owner wants this session to handle all at once),
anchor-claim with no board moves (loses per-card visibility).

## D2 — 2026-12-19 — kickoff facts
Slug `ad-376-feat-mcp-board-coord-batch` (provisional type segment — QUESTIONS Q2);
worktree + branch minted detached at `3b6d080d9ac588eb697f2d97cbc9cb8191f656b5`;
coord session `ses_d705444e5ffeeX7KAbWs6xlgND` (agent-board-coord-pr); session origin
`https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com`
(resolved via scripts/session-origin.sh); in-work mark already open (no write needed).
Session record carries NO model field — every launch is INHERIT (no `model` passed),
consistent with blank Model(s) + provider-Local ruling (QUESTIONS Q3).

## D6 — 2026-12-19 — C05 coord-appended decisions (from the dev RESULT)
- Variant-run contract HOME: a new boards-skill subsection "Variant-run contract (AD-380)" — parent_id lineage + `Variant` field + Q6 replay semantics + registration against the VARIANT card + awareness cites (agent-board/reconciler/coord). Trimmed to the boards 200000 B discipline line (base headroom was 701 B); every contract element survives.
- Worktree-confinement expression: `read` + `edit` deny rows on `.agents/worktrees/**`, ordered after the `read *` allow family and OUTSIDE the byte-frozen never-advance-main floor (floor untouched; permissions.md carries no worktree-deny idiom — verified, not invented; a `*`-action row was tried and rejected by A18's resource-blind probe). This conflicts with c2perm's six-row edit enumeration → test-lane re-pin (7th row).

## D5 — 2026-12-19 — owner replan directive (supersedes the draft plan's launch model)
Owner (live message 2026-12-19, after dismissing the Q1–Q10 batched round): replan on
the PLAN model — the first agent-plan launch ran on inherit, which the owner did not
want. The replan launches fresh on `route:plan`'s resolved served id
(`gpu-ai/qwen3.8-flash-next-radiance-tp1`, per pipeline-models' alias table). The plan
of record must carry: (a) a note that the coordinator maintains a COMPLETE agent↔model
mapping map for the batch and follows it unless asked otherwise; (b) an explicit
"reuse current model (inherit)" option in that map. Q1–Q10 stay open — they ride the
replan's accumulated open_questions for a re-batched round at finalization.

## D4 — 2026-12-19 — exploration/research fan-out split
4 explore scouts (A: wekan-mcp verbs/AD-376; B: provision spec + docs sweep/AD-377-378;
C: agent machinery/AD-379-380-383; D: card-runner runtime/AD-381) + 1 research round
(LiteLLM tier indirection/AD-382). Split by surface separation — one ask per card
cluster, no round consumes another's output, all read-only, launched together at the
ceiling of 5. All five DONE 2026-12-19; findings in EXPLORE.md (one named section each)
and RESEARCH.md.

## D3 — 2026-12-19 — Parallel Sessions ceiling = 5 (owner-set for this batch)
Raw 5 (owner brief), effective 5. Writer-overlap prohibition unchanged: one session
at a time holds the tracked files; the ceiling sizes read-only fan-out only.

## D5 — 2026-12-19 — chunk/wave shaping (agent-plan)
Eight chunks, one per card ask (brief's minimum), ids in card order C01=AD-376 …
C08=AD-383. Waves from the verified edges: W1 {C01,C04,C06,C07,C08} independent;
W2 {C02←C01}; W3 {C05←C02}; W4 {C03←C02,C05}. REJECTED: merging AD-376+AD-377 into
one chunk (the apply leg is deploy-gated; splitting keeps the repo-side chunks
completable without the chain) and eight independent chunks (the edges are real:
the apply leg needs the verbs, the Variant contract needs the roster, the MUST-load
list needs the post-rename id).

## D6 — 2026-12-19 — derived dependency C03←C05 (beyond the card edges)
AD-378's MUST-load list names "agent-local-coord post-conversion"; the conversion
IS C05. Wiring the skill before the rename would name a dead id, so C03 depends on
C05 in addition to its card edge on C02. Recorded as plan judgment, not a card ask.

## D7 — 2026-12-19 — apply legs are recorded, not repo-executed
C02's board mutations (renames preserve ids, Provider delete cascade, live
`Parallel sessions` normalization) run through the C01 verbs AFTER the deploy chain
lands, or through the owner UI as the interim fallback. The repo-side chunk is
complete without the chain; the chain legs (build fan, :v162 re-pin, ArgoCD sync,
loopFingerprint rotation for C06) are CI/owner legs — each recorded in its chunk.

## D8 — 2026-12-19 — rev-2 replan revision (agent-plan on route:plan, per the D5 replan directive)
Revised the plan of record IN PLACE (one plan; no second file). Changes: (a) NEW
"Model routing map" section per the owner directive — coord maintains it and follows
it unless asked otherwise; `plan` CONFIRMED on `route:plan`
(`gpu-ai/qwen3.8-flash-next-radiance-tp1`, the replan's own launch); every other
role's default posture inherit with the explicit "reuse current model (inherit)"
fallback where discovery cannot confirm; provider Local (Q3 ruling). (b) Risks
corrected — EXPLORE.md verified to carry ALL FOUR scout sections (F2 recovery
landed); the rev-1 "Scout A only" risk retired. (c) Chunk re-pins from the landed
scouts: C02 option-id safety (trailing-Medium drop is id-safe; Fast takes `cf259b8`)
+ apply-leg orphan scan on `cf259a3..a5`; C03 MUST-load line anchors; C04 the full
fifth-coord-variant census re-pin list (Scout C §6) + board-surface baseline
correction + floor carrier 17→18; C05 rename-ripple list + twin-arm rewire
(dispatcher :1357, cf194 g4) + outside-the-floor attachment law; C06 per-prompt
fetch-with-degrade design + reference-doc home DECIDED
(`skills/wekan-mcp/references/reconcile-context.md`) + frozen-loop preference. (d)
Q1–Q10 carried OPEN (the round was dismissed unanswered); Q11 added (dep-coord in
the board-runtime rosters; guess YES). (e) Wave order gains the C04→C06
serialization note (shared core.ts/compaction.ts rosters + reconcile wording).
REJECTED: re-waving the chunks (the verified edges and the rev-1 D5-shaping stand);
passing `model` anywhere despite a blank Model(s) card without discovery
confirmation (inherit is the sanctioned floor). Clerical: DECISIONS.md carries two
"D5" headings (this file's append-only law forbids renumbering) — read entries by
heading TEXT; the replan directive is the "owner replan directive" entry.

## D9 — 2026-12-19 — batched round ANSWERED; plan finalized at rev 3 (agent-plan)
All eleven open questions ruled by the owner (live question round); answers folded
in place and `plan_status: approved` (the HITL Planning pause is satisfied by the
round). Three owner OVERRIDES of planning guesses — recorded here as the decision
trail: (1) **Q2 KEEP `Medium`** — the nine rebuilt `Model: <role>` lists are the
spec's nine + `Fast` appended (ten options; `Medium` stays at `cf259b8`, `Fast`
takes `cf259b9`); the live-vs-spec drift resolves by the apply-leg ADDING
Medium+Fast (additive — supersedes D8's drop-Medium id-safety analysis);
(2) **Q8 CONVERGE on `read *`** — agent-board adopts the coord-family read shape
(one `read *` after the deny-all, `*.env` denies after), replacing the enumerate
guess; edit posture unmoved; matrix cell :29 states the read shape (C08 rewritten);
(3) **Q9 FULL expanded block every message** — `sessions:`/`prs:` compact sections
ride every prompt inside the trimming law (caps + overflow + per-section degrade +
block byte budget pinned by the test); the reference doc survives for the deepest
shapes (C06 reshaped). One owner WIDENING: **Q4 creation + later APPLY** — the
sweep stamps `Coord: Dep Mgr` + `Pipeline: Dependencies` on created dep cards AND
may apply both to pre-existing untracked dep cards at reconcile time (C04).
Confirmed as guessed: Q1 (`feat`), Q3 (rename live field to spec spelling),
Q5 (single dep-coord name), Q6 (variant replay design), Q7 (appVersion rider IN),
Q10 (per-card trailer of the work landed), Q11 (dep-coord joins all four rosters).
REJECTED: re-opening any answered question; new questions this fold (none arose —
every answer landed inside a chunk's existing scope).