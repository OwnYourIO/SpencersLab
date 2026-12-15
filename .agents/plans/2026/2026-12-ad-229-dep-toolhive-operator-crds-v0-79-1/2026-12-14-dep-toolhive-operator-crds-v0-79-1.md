# PLAN: AD-229 — toolhive changelog sourceUrl rule fix (PR #75 research delivery)
feature: 2026/2026-12-ad-229-dep-toolhive-operator-crds-v0-79-1
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Replace the never-firing toolhive `sourceUrl` packageRule in `renovate.json` with the validated corrected shape from `RESEARCH.md` (full OCI `packageName`s instead of bare chart names), so the next Renovate tick's toolhive PRs actually carry Release Notes. Research (both rounds) is done and grounded in `RESEARCH.md`; the risk record rides the PR #75 comment, not a code change.

## Out of scope
- **No version bump.** v0.79.1 is already on main (AD-251 C02, c39254002); hard rule: never hand-bump. PR #75 is closed/superseded — no action on it beyond the findings comment.
- No merge of #302/#303 (0.80.0 successors) — merge decision is human-owned.
- No `changelogUrl`, `extractVersion`, `versioning`, or top-level `fetchChangeLogs` changes (AD-214 precedent: sourceUrl alone; tag families match here).
- No chart/values/test changes: 0.79.1 is pinned consistently already (Chart.yaml + Chart.lock + t10 floor test).

## Commands
- test: `bash tests/services/forgejo-renovate.sh` (t8 pins `packageRules` count at 38 — replace-in-place keeps it; verify, do not assume)
- lint: `global-renovate` `validate_config` with the edited `renovate.json` as **inline `configContent`** (isolated filesystem — `configPath` fails; byte-exact transfer per the AD-214 lesson, no hand-typed base64)
- smoke: `npx aislop` on `renovate.json` (repo quality gate; JSON config may be out of aislop's file classes — record the outcome honestly)
- grep: `python3 -m json.tool renovate.json >/dev/null` (parses) + assert the corrected rule exists exactly once, bare names `toolhive-operator`/`toolhive-operator-crds` are gone from `matchPackageNames`, and no other rule moved

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Fix toolhive sourceUrl rule in place (renovate.json) | S | 1 | [] | none — single-file config edit |

## Wave order
1. C01 (only chunk; single S task)

## Coord-side end-state actions (NOT dev chunks)
1. Post the merged Round 1 + Round 2 findings (condensed from `RESEARCH.md`) as a comment on PR #75 — the card's explicit ask; `global-forgejo` `create_issue_comment` (PRs are issues), degrade to a card comment if denied.
2. Push the ticket branch + create THIS ticket's PR per `pipeline-push-pr` (every `-pr` run reaches the PR end state). PR body carries the `## Open questions` + `## Friction` checklist blocks and the card-link footer.

## Risks / assumptions
- Replace-in-place keeps the t8 count pin (38) green — **verified by reading** `tests/services/forgejo-renovate.sh:383` (count-only assertion; no shape pin on the toolhive rule anywhere in `tests/`). If dev finds any other pin, re-pin rides the same commit (AD-214 pair-whole law).
- The behavior fix (embedded Release Notes on future toolhive PRs) is **not verifiable in-repo**; the next Renovate run's PR body is the witness (#302/#303 are the natural candidates). Plan claims config correctness only.
- Model tiers per owner directive: all non-coord roles on easy variants (`plan: gpu-ai/route:plan-easy`, `code: gpu-ai/route:dev-easy`, research/test/review per `pipeline-models`).

## Open questions
One line per entry: every question planning raised and continued past rather than parked on, with the guess the plan was built on. The plan-approval round presents this list whole, in one batch; the answers come back the same way.

- **Q1 (research).** Card premise is stale — PR #75 closed, v0.79.1 already on main; is the ticket still "rule-fix + risk record" (optionally extended to #302/#303)? — recommended/best-guess taken: yes, rule-fix + risk record; standing policy makes the rule fix a no-ask add — impact: low, both research rounds answered either way.
- **Q2 (research).** Rule-fix vehicle: add the corrected rule on this ticket's branch, one-commit replace-in-place? — recommended/best-guess taken: yes — impact: none on research.
- **Q3 (research).** Does the suite pin a packageRule count a replacement would break? — recommended/best-guess taken: verified during planning — t8 asserts `len(rules) == 38`, count-only; replace-in-place keeps it, no re-pin needed — impact: trivial (resolved).
- **Q4 (plan).** `RESEARCH.md` is dated 2026-12-15 while the workspace clock reads 2026-12-14 — plan-of-record named per workspace clock (2026-12-14) — recommended/best-guess taken: workspace clock wins — impact: plan filename only.
- **Q5 (coord).** Post the findings comment on the closed/superseded PR #75 anyway? — recommended/best-guess taken: yes, the card explicitly asks for it and it is informational — impact: none on code; degrade to card comment if the write is denied.