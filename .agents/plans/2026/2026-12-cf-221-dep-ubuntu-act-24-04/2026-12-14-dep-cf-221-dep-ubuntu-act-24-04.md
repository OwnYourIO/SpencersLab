# PLAN: cf-221 — AD-221 dep research deliverable: PR #106 comment + changelogUrl rule (catthehacker act-24.04 digest bump)
feature: 2026/2026-12-cf-221-dep-ubuntu-act-24-04
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

Research is DONE — `RESEARCH.md` (both rounds, SAFE TO MERGE) is upstream of this plan and is not re-run. The card's deliverable is its PR #106 comment; the batched round additionally approved the link-only `changelogUrl` renovate rule (Q1 = YES) with its re-pin wave.

## Goal

Deliver the research findings the card demands — a comment on PR #106 with the Round 1 (changelog-source) and Round 2 (change/risk) findings and the SAFE TO MERGE recommendation, drafted as `COMMENT-PR106.md` (AD-218 precedent) for the coord to post on the forge at run end — and close the Round-1 gap repo-side: the link-only `changelogUrl` rule for `ghcr.io/catthehacker/ubuntu` in renovate.json, landed together with the re-pin wave that repairs the stale tests/renovate count pins (34 → 37) and the stale census shape, in one commit per the pair-whole law.

## Out of scope

- The Dockerfile digest swap itself, merging PR #106, and the manual chart-label pin — owner/CI legs; the runtime pin effect is deferred by design (RESEARCH.md).
- Re-running the research round (Agent Decides Research stage already satisfied by RESEARCH.md).
- Any tests/renovate repair BEYOND the counts and census shape this C02 wave re-pins — anything else the base red carries stays report-only (Q3 = report-only).
- A `sourceUrl` override for the dead OCI label — RESEARCH.md assessed it as buying nothing beyond the changelogUrl link; not adopted.

## Commands

- test: `tests/renovate` suite green — `bash tests/renovate/forgejo-move-config.sh`, `bash tests/renovate/chart-yaml-legs.sh`, `bash tests/renovate/services-values-pins.sh` (and the rest of the directory) after C02's rule + re-pins; `export PATH=$HOME/.local/bin:$PATH` first (helm lives there)
- test: grep checks on `COMMENT-PR106.md` — required sections (Round 1, Round 2, risk, recommendation), both digest short-forms (`7bf3a8a`, `b619571`) and the PR link, and the `SAFE TO MERGE` line (agent-test writes them as a check script in this folder; review re-runs)
- lint/typecheck: n/a — no chart or code changes in this run
- smoke: n/a

`tests/containers/*` is deliberately NOT a validation command here: this run touches no Dockerfile pin.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Draft `COMMENT-PR106.md` — Round 1 + Round 2 findings for PR #106 | S | 1 | [] | only task in the chunk; the posting (forge act, coord) consumes its text |
| C02 | renovate.json `changelogUrl` rule for catthehacker/ubuntu + tests/renovate re-pin wave (counts → 37, census → live set) | M | 1 | [] | independent of C01 — one touches a doc artifact, the other renovate.json + tests; no shared files |

## Wave order

1. C01, C02 (independent; run in id order)
2. Final whole-plan review (coord), then the coord's end-state legs: post the comment on PR #106 (authority confirmed by the user — Q2 = YES, DECISIONS.md), push the ticket branch + PR for this ticket under `pipeline-push-pr`.

## Risks / assumptions

- The re-pin must land in the SAME commit as the rule (pair-whole law, AD-214 lesson): counts move 34 → 37 in all three pins (forgejo-move-config.sh, chart-yaml-legs.sh, services-values-pins.sh) and the census shape (chart-yaml-legs.sh) moves from the stale 19/2/1 to the LIVE set recomputed from the file after the rule is added (planning measured 22/5/1 pre-rule; link becomes 6 with the new rule — dev recomputes, never trusts the arithmetic).
- The new rule appends at the END of packageRules — the `.agents/**` kill-switch ordering law (rules carrying release-notes fields must sit after the kill-switch; earlier rules keep the slots the byte-identity pins rely on).
- The comment must be faithful to RESEARCH.md — no findings beyond it, both rounds represented, recommendation stated verbatim ("SAFE TO MERGE").
- Owner note (2026-12-12, id xQdBLkcaYHavNvRyS) satisfied in the negative: no viable changelog FILE exists upstream (zero releases/tags/CHANGELOG); the approved changelogUrl link is the remaining gap-filler — provenance recorded in DECISIONS.md.

## Open questions

All three answered in the batched round (2026-12-14) — recorded, none outstanding:

- **Q1 (RESEARCH.md open q1). Adopt the link-only `changelogUrl` renovate.json rule with the re-pin wave?** — ANSWER: YES — C02 added: rule + re-pin wave, counts to 37, census re-pinned to the live set in the same commit.
- **Q2 (launch scope note). Does the card's explicit "post a comment on PR #106" instruction authorize the coord's forge comment on that non-ticket PR under `pipeline-push-pr`?** — ANSWER: YES — DECISIONS.md reading stands, confirmed by the user.
- **Q3 (planning discovery). tests/renovate base-red: report-only or fold-in?** — ANSWER: report-only — except the count pins this C02 wave re-pins anyway; the drift the C02 commit touches is fixed by that commit, anything else stays report-only.