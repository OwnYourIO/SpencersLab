# DECISIONS

- **D1 (plan):** The bump is ONE line — `charts/base/values.yaml:46`
  `reloader.version: 2.2.18` → `2.2.21`. Verified by repo-wide grep: no
  Dockerfile, test, services values or second pin carries the reloader
  version; consumer charts hold only `reloader.stakater.com/*` annotations.
  Rejected: treating this like the AD-207 multi-pin llama-swap bump (no pin
  sweep needed here).
- **D2 (plan):** Rounds 1 + 2 are commissioned research, not chunk-carried
  prose: `Needs research: yes` with two distinct asks (R1 changelog source /
  Renovate fetch config; R2 version-change risk analysis), findings landing in
  `RESEARCH.md`. The card's `Agent Decides Research` stage is checked and the
  asks are web/upstream-grounded — planning on guesses would violate the
  plan-role rule.
- **D3 (plan):** Two S chunks, both wave 1, independent. Rejected: a third
  chunk for the renovate.json rule fix — it is conditional on R1's verdict and
  rides C01 (same research artifact, same review gate), never minted as its
  own S chunk (pipeline-role-plan: never mint a chunk a single S task could
  have joined).
- **D4 (plan):** PR #17 comment is posted through `global-forgejo`
  `create_issue_comment` (PRs are issues on Forgejo) at the end of the `-pr`
  lane, after final review — not mid-chunk. The comment text is drafted and
  reviewed in-tree (`PR-COMMENT.md` in the ticket folder) so review can read
  what will be posted.
- **D5 (plan):** Merge/rebase of PR #17, ArgoCD/cluster actions and the
  build-charts ledger bump are out of scope — human/CI-owned. The run ends at
  push + PR comment (pipeline-push-pr end state; no Deployment checked).
- **D6 (plan):** Any renovate.json rule C01 adds re-pins the
  `tests/renovate/chart-yaml-legs.sh` census counts in the same wave
  (AD-214 lesson: a count re-pin must ride every rule-adding wave).
- **D7 (coord):** C01's `PR-COMMENT.md` cannot exist as a ticket-folder file:
  agent-dev-pr's floor denies `edit .agents/plans/*/*` and the coordinator's
  edit grant covers only STATE.json / DECISIONS.md / FRICTION.md /
  QUESTIONS.md / CARD*.yaml — both write attempts were rejected by design
  (permission.rejected is the firewall working, not a broken environment).
  Resolution: the POSTED comment is the deliverable surface (id 2496,
  https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/17#issuecomment-2496,
  read-back verified by dev), and its verbatim body is recorded below as the
  AC2 equivalence record for review to compare against the read-back. AC2's
  file-shape is waived as floor-blocked; the equivalence it audits (posted
  body == the record of review) is preserved by this entry.

  Posted body, verbatim (get_issue_comment 2496, 2026-12-16):

  > ## Dependency research: Reloader 2.2.18 → 2.2.21
  >
  > ### Round 1 — external changelog source
  >
  > - A viable source exists: `stakater/Reloader` is public and has no CHANGELOG.md — GitHub Releases are the only changelog, and the chart releases [chart-v2.2.19](https://github.com/stakater/Reloader/releases/tag/chart-v2.2.19), [chart-v2.2.20](https://github.com/stakater/Reloader/releases/tag/chart-v2.2.20), [chart-v2.2.21](https://github.com/stakater/Reloader/releases/tag/chart-v2.2.21) all carry substantive bodies.
  > - Why this PR has no Release Notes: the `chart-vX.Y.Z` tag family matches no Renovate release-matcher path (the exact-match regex needs the chart name inside the tag; no plain `v2.2.21` release exists; the helm datasource sets no `gitRef`; there is no changelog file to read). Proven from Renovate's source, identical on 44.181.5 and main. This is the tag-mismatch trap, not a token or config gap: the lab's GitHub donor token is wired and proven working on the live app (PR #349 embeds github.com notes), and `fetchChangeLogs` defaults to `pr` (enabled).
  > - Embedding is unreachable by config: an `extractVersion` bridge would make the helm lookup skip the dep entirely and the update PR would disappear. The honest ceiling is a link-only `changelogUrl` on the existing reloader rule, landing on branch `ad-247-dep-reloader-v2-2-21` alongside the pin bump (standing add-without-asking policy).
  >
  > ### Round 2 — changes 2.2.18 → 2.2.21
  >
  > Three patch releases (app line v1.4.22 → v1.4.25), 42 commits: all bug fixes, dependency/CVE bumps and chart additions — zero breaking changes, zero deprecations, zero migrations. `Chart.yaml` moves version/appVersion only (no `dependencies:` key — no base-chart or library change rides this bump); the values diff is one additive inert `netpol.egress` block (netpol defaults off and is unused here).
  >
  > Security drivers: golang.org/x/net v0.62.0 (CVE-2026-78661, CVE-2026-97045) and Go 1.26.10 (CVE-2026-111943).
  >
  > ### Risk assessment
  >
  > Graded against this repo's usage (`reloadStrategy: annotations`, `readOnlyRootFileSystem: true`, hardened securityContext, cluster-wide watch): no changed code path intersects our configuration. The exclude-annotation pod-template fix (#1274), monitor namespaceSelector fix (#1275), scoped-mode reloadOnCreate fix (#1283), webhook-status handling (#1269) and the pause-path fixes all sit on paths this repo never activates. Every default the reloader block in `charts/base/values.yaml` consumes is byte-identical in-range, and the ArgoCD `ignoreDifferences` contract is unaffected. No HIGH-risk findings.
  >
  > One adjacent note: upstream shipped Reloader v2 (Operator SDK rebuild) and feature-froze v1/master to security + critical fixes only — the 2.2.x line is a maintenance line; a future v2 migration is a separate owner decision, unrelated to this bump.
  >
  > ### Recommendation
  >
  > **SAFE TO MERGE** — no configuration changes required. The one-line pin bump (C02) lands in parallel on branch `ad-247-dep-reloader-v2-2-21`, matching this PR exactly. The merge decision is human-owned.
  >
  > Research record: `.agents/plans/2026/2026-12-ad-247-dep-reloader-v2-2-21/` (plan of record + RESEARCH.md, both rounds).
- **D8 (rebase follow-up):** Renovate PR #17 MERGED upstream (`ca0d9bc44`) — main's `charts/base/values.yaml` already carries `reloader.version: 2.2.21`, so C02's bump hunk is subsumed (its commit now carries only the pin test). Meanwhile main gained AD-248 (erpnext) + AD-228 (tika) churn: 45 packageRules, census 26/12/1 — and main's `chart-yaml-legs.sh` k11/k15 was left stale/red by those waves (pair-whole omission). The branch was rebased onto the moved main; remaining unique diff = the reloader link-only `changelogUrl` enrichment (in-place, 45 rules, no new rule) + the census re-pin to the true post-rebase state (45 rules / 26/13/1 — repairs main's pre-existing red) + `tests/renovate/reloader-pin.sh` + ticket records. Force-push of the rebased branch is owner-executed.