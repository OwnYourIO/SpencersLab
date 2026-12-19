# AD-351 — Reconciler: session override + card reuse; agent-board: kickoff + board-mutation authority

The run's FIRST PR carries the **test wave** for the approved plan (C01–C03): the tests every chunk's dev session must later satisfy. All three chunks (C01–C03) are implemented, reviewed and APPROVED; the review-full passed with the full suite green except the declared pre-existing reds (cf251 X2 base-era, gate t17 documented). The test wave landed first (designed-red by contract) and turned green chunk by chunk; two validation faults (K11 control; A15/t1/N7 stale pins) were repaired test-side en route.

## Chunks and test surfaces

| id | scope | test surface (new arms) |
|----|-------|-------------------------|
| C01 | Ask 1 — reconciler session-override mechanism (a): new `pipeline_reconcile_state` `re-point` action + supersession forensics, doctrine texts moved together | `tests/opencode/card-runner-registry.test.ts` — g20 family (4 arms) + g19 doctrine arm; K7 untouched (its green pass IS the AC5 no-row-moved proof) |
| C02 | Ask 2 — generalized read-only reuse-before-create check | `tests/cf178-reconcile/surface.sh` — K11 arm (WANT K1..K11) |
| C03 | Asks 3+4+5 — agent-board authority package (direct spawn, "Board Agent" title, request-gated label/tick authority) | `tests/agent-board/surface.sh` — B1 census extension + B7 needle + B9/B10/B11 arms |

## Open questions

- [x] Q1 (Ask 1) — reconciler session-override mechanism — RESOLVED mechanism (a) — why: the card's open item; the ruling decides the plugin leg and the four doctrine texts that move with it
  - [x] (a) new `pipeline_reconcile_state` write leg re-pointing the row's `sessionID` with supersession forensics — taken 2026-12-18 (never-claims intact, K7 28-row pin frozen, no fifth verb)
  - [ ] (b) grant `pipeline_claim` to `agent-card-reconcile`
- [x] Q2 (Ask 2) — card-reuse scope — RESOLVED generalized — why: decides whether the reuse check guards only the renovate sweep or every creation
  - [x] generalized pre-creation check (any card creation / the pre-spawn re-check) — taken 2026-12-18
  - [ ] sweep-only (renovate sweep)
- [x] Q3 (Ask 2) — what "take over a card's config" means — RESOLVED read-only — why: a mutating reading collides with the Creation law, human-owned labels and owner-set dropdowns
  - [x] read-only consumption of an existing card's checklist/field answers — taken 2026-12-18
  - [ ] mutating takeover of an existing card
- [x] Q4 (Ask 3) — agent-board kickoff shape — RESOLVED direct spawn — why: delegated kickoff depends on a live reconciler session, which intake time does not guarantee
  - [x] direct spawn (agent-board runs the spawn contract itself) — taken 2026-12-18
  - [ ] delegated kickoff (hand the card to the live reconciler / wake it)
- [x] Q5 (Ask 3) — does agent-board gain a read-only `pipeline_status` row for the pre-spawn unowned check — RESOLVED yes — why: a `pipeline_claim` row would register agent-board as a run
  - [x] yes, `pipeline_status` only — taken 2026-12-18
  - [ ] no row
- [x] Q6 (Ask 3) — spawn ceiling — RESOLVED one — why: an intake assistant handling one card request must never burst against the hourly walk's own spawn
  - [x] one spawn per agent-board session — taken 2026-12-18
  - [ ] other
- [x] Q7 (Ask 4) — how the "Board Agent" title is kept — RESOLVED doctrine-only — why: S3 posture — title is recognition, never identity
  - [x] doctrine-only instruction (never rename to a slug/run name) — taken 2026-12-18
  - [ ] rename-at-start
  - [ ] guard machinery
- [x] Q8 (Ask 5) — reach of label-mutation + checkbox-ticking authority — RESOLVED any-on-direction — why: owner-held-only reach blocks the card's own stated case (tick the Type item on request)
  - [x] any card on explicit user direction, tick-state protections surviving (true-only, five standard checklists, never HITL/Single-Session items; Type tickable) — taken 2026-12-18
  - [ ] owner-held cards only
- [x] Q9 (Type) — confirm `feat` — RESOLVED feat — why: the Type checklist arrived unchecked; the slug/folder are provisional until ruled
  - [x] feat — taken 2026-12-18
  - [ ] chore
  - [ ] refactor
  - [ ] other
- [ ] Q10 (C01 review, non-blocking) — `repointRun` omits a `heldCardOf` guard for the NAMED session: a caller-error re-point at a session already holding another live card leaves two rows naming one session (claim path enforces one-card-per-session via `already_held`; this path does not, by design, documented in code, no AC requires it) — why: one-card-per-session is a doctrine invariant the claim path enforces and the re-point path does not
  - [ ] accept as ruled (coord best guess — caller-error edge, documented; follow-up if wanted)
  - [ ] guard in a follow-up card
  - [ ] fold a guard into a new chunk

## Friction

- [x] coord's STATE.json `updated_at` stamp (22:25) ran ~5 min ahead of the workspace clock the planner read (22:20/22:21) — display-only skew, no verdict depended on it — resolution used: kept the coord's newer stamp; coord stamps henceforward from a fresh `date` read
- [x] forge list endpoints ignore their sha/run filters — resolution: per-run REST reads keyed on commit_sha + prettyref
- [ ] dev(C03 r2) revert used `git checkout -- .` and swept the coord's uncommitted STATE.json edit — resolution: coord re-recorded from hand-backs; dev instructed to revert only its own paths (open — process note)
- [x] dev(C03 r2) round-1 probe omitted agent-perms, hiding A15's conflict — resolution: full battery run in round 2

wekan-card: AD-351 ad-351-reconciler-override-agent-board-kickoff · card=adoRzAbGRjvftp8Kj · https://boards.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/adoRzAbGRjvftp8Kj

**Lineage:** [Card AD-351](https://boards.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/adoRzAbGRjvftp8Kj) · [coord session](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d735cef60ffeiAz9CHZ7OIxTSa)