# PLAN: Node Exporter Full (gnetId 1860) dashboard rev 45 → 46 — AD-227
feature: 2026/2026-12-ad-227-dep-node-exporter-full-v46
card: `CARD.yaml` — board run (WeKan AD-227, card tyaw7CtM22GXsQJCa). The card this run holds; coordinator-written at kickoff. Board reads were degraded during kickoff (WeKan 503/timeouts on list_lists/preload_board, succeeded on retry); no board_context block was present.

Grounding: `RESEARCH.md` (agent-research, 2026-12-14) — read it first; it is the
whole research deliverable (Round 1 changelog-source investigation + Round 2
version-change analysis). Skills: `dependency-management` (standing policy +
mechanics), `helm-chart-creation` (repo validation idiom).

## Goal

Bump the two `node-exporter-full` grafana.com dashboard revision pins
(`gnetId: 1860`) in `services/monitoring/prod/values.yaml` from `revision: 45`
to `revision: 46` — the dep behind Renovate PR #79 — gated by a YAML pin-check
test, and land the research findings as a committed comment draft the
coordinator posts on PR #79 at run end. Recommendation carried from
RESEARCH.md: **SAFE TO MERGE** (zero config risk; one cosmetic regression in
rev 46 — 5 stat panels ship with empty titles — display-only, reversible).

## Out of scope

- **renovate.json changes** — ~~none~~ REVERSED by the owner's
  2026-12-15 directive: the per-dep `sourceUrl` rule IS added as chunk C02
  (commit 526fb8e2c); the count re-pins landed in the same wave; the class
  rule's `changelogUrl` is untouched.
- **Merging PR #79 or any `main` advance** — human-owned, always.
- **Grafana UI verification** of the Quick CPU/Mem/Disk row (the rev-46
  empty-titles eyeball) — post-deploy human leg; noted in the PR comment.
- **Reverting or pinning around the rev-46 cosmetic regression** — accepted
  per Q2 best guess; a rev-45 revert is a one-line follow-up if the owner
  objects after the eyeball.

## Commands

No chart directory is touched (the change is two scalar YAML lines in a
service values file), so `helm lint`/`helm template` have no chart target —
the repo's chart-lint law does not apply; the pinned gate is the YAML pin
check below (RESEARCH.md "Implications for the plan" ruling).

- test: `python3 -c "import yaml; d=yaml.safe_load(open('services/monitoring/prod/values.yaml')); b=[d['grafana']['dashboards'][f]['node-exporter-full'] for f in ('system','default')]; assert len(b)==2 and all(x['gnetId']==1860 and x['revision']==46 for x in b), b"` → pass (both blocks parse, gnetId 1860, revision 46; currently FAILS at revision 45 — the red-then-green gate)
- lint (sweep): `grep -rn "gnetId: 1860" --include="*.yaml" services/ charts/ containers/ custom-values/ | wc -l` → `2` (no other pin exists anywhere; both are the bumped blocks)
- test file: `bash tests/services/monitoring-node-exporter-full-rev46.sh` → pass (wraps the two checks above as the chunk's test script; review re-runs it first)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Bump both node-exporter-full pins to rev 46 + pin-gate test + PR-comment draft | S | 1 | [] | — (single chunk; the two bump lines and their gate cannot land separately) |
| C02 | Add the per-dep sourceUrl packageRule for gnetId 1860 + re-pin the rule-count tests (owner override of Q1, 2026-12-15) | S | 2 | [C01] | rides the same branch/PR; the count re-pin must land with the rule per the AD-214 pair-whole law |

## Wave order

1. C01
2. C02 (owner-directed amendment)

## Run end-state legs (coordinator-owned, NOT dev file edits)

- **PR comment**: post the findings (RESEARCH.md Rounds 1+2, verdict SAFE TO
  MERGE, the rev-46 empty-titles caveat) as a comment on Renovate PR #79
  (https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/79) via the
  pinned transport under `pipeline-push-pr` (`global-forgejo`
  `create_issue_comment` — a PR comment is an issue comment). C01 commits the
  draft (`COMMENT-PR79.md` in the ticket folder, AD-223 precedent) so the
  posted text is reviewable; the POST itself is the coordinator's end leg.
- **Board end state**: validations green → card to Review →
  `pipeline_release(outcome:"done")`. Merge of PR #79 stays human-owned.

## Risks / assumptions

- Rev 46 is live and downloadable from grafana.com (470,325 B, valid JSON —
  verified in RESEARCH.md Round 2); provisioning cannot fail on a missing
  revision.
- Rev 46's new panels reference metrics the lab's node-exporter may not
  export (throttles, hung tasks, edac, zswap) — non-risk: missing metrics
  render empty panels, no failure mode.
- The one known defect (5 untitled stat panels, ids 14/15/18/23/75) is
  display-only; accepted per Q2.
- Pre-existing suite baseline reds outside this dep's blast radius are
  report-only (one-branch-one-concern), per the AD-221/AD-223 precedent.

## Open questions

- **Q1 (RESEARCH.md Round 1).** Should the optional per-dep `sourceUrl`
  packageRule (`matchPackageNames: ["1860"]` →
  `https://github.com/rfmoz/grafana-dashboards`) be added? — best-guess
  taken: **No** — REVERSED by the owner 2026-12-15 (**Yes** — worked as C02,
  commit 526fb8e2c; the rule-count churn concern absorbed by re-pinning all
  five pin suites in the same wave) — impact: none on the bump itself.
- **Q2 (RESEARCH.md Round 2).** Is the rev-46 empty-titles regression
  acceptable, or should the run hold at rev 45 pending an upstream fix? —
  best-guess taken: **merge 46 and accept the cosmetic regression** (rev 46
  carries the Grafana v13 stat-text fix); one-line revert to 45 if the
  post-deploy eyeball bothers the owner — impact: display-only either way.

## Approval

Pre-authorized: the owner's launch directive for this run pre-authorizes plan
approval (no pause); recorded by the coordinator in DECISIONS.md.