# AD-297 merge-observability contract — the AD-206 boundary

Contract boundary, not a design doc: AD-297 ships the observable, AD-206 ships
the email. This note is the whole in-repo surface of that handoff — AD-206 has
zero in-repo surface today (ticket folder
`.agents/plans/2026/2026-12-ad-297-chore-renovate-auto-update/`, RESEARCH.md Q4
/ EXPLORE.md §5).

## The observable

A shortlist PR (openchamber, opencode, renovate, keycloak — the automerge
rules C01 landed in `renovate.json`) reaching **merged** state after the
dependency-manager's SAFE ready-flip. The dependency-manager's boundary
(comments + the bounded WIP-strip, never merge/close/rebase) is AD-296 C12's
design: `.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/chunks/C12.md`
— cited, never restated.

## Trigger (ruled — batched round Q7): Forgejo Actions, no webhook

A Forgejo Actions workflow on `pull_request:` types `[closed]` — fires when a
PR is closed **or merged**, runs on the lab's own runner, zero external
listener. This is the ONLY trigger; no webhook. Mechanism facts:
`.agents/plans/2026/2026-12-ad-297-chore-renovate-auto-update/RESEARCH.md` Q4
option 2. The workflow file itself is an owner-side artifact — this note
states its shape, the owner applies it:

- event: `pull_request` with types `[closed]`;
- payload: the full event JSON at `FORGEJO_EVENT_PATH` (forgejo.event);
- AD-206 consumes: the payload's merged flag decides merged-vs-closed; the
  email leg is AD-206's to build.

Timing: a ready-flip merges on Renovate's next daily pass — expect ~24 h
post-flip merge latency (cron `17 6 * * *`, `.forgejo/workflows/renovate.yaml`).
Approval semantics come from C01's ruled design (draftPR + automerge + the
SAFE ready-flip) plus branch-protection required checks (Q6).

## Cross-checks (recorded, not triggers)

1. PR API `merged` / `merged_at` / `merged_by` fields
   (`GET /repos/CuratedForest/SpencersLab/pulls/{index}`) — what the repo's
   reconciler already reads via `pipeline_reconcile_state`'s `merge_state`.
2. push-to-main `Card: AD-<n>` trailer grep (committers' laws, AGENTS.md) —
   answers "did it land" from main's log with no forge API; observes the
   merge, not the approval.

## Owner-legs runbook

Every owner-side leg of this lane, nothing implicit:

1. **Branch protection on `main`** — required status checks default to the
   existing PR CI lanes (the aislop gate `.forgejo/workflows/aislop.yaml` and
   the repo's tests suites — Q6); the owner picks the exact required set at
   apply time.
2. **Enable the AD-206 Actions trigger workflow** (`pull_request` types
   `[closed]`, shape above) on `git.spencerslab.com`.
3. **Review and merge this ticket's PR** — landing on `main` is the user's
   decision alone.
4. **Decide AD-206's consumer side** (the email trigger) once this contract
   lands.

Workflow enablement and merge decisions stay owner-owned.