# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- ...

## Decisions
- 2026-12-16 plan: research round commissioned and complete — RESEARCH.md is the grounding; next chunk = implementation (C01). (Verbatim research RESULT line per launch brief; the research session's full output is RESEARCH.md.)
- 2026-12-16 plan: rule shape is link-only `changelogUrl: https://busybox.net/news.html`, NO `sourceUrl`, NO top-level `fetchChangeLogs`, NO `versioning`/`extractVersion` change — RESEARCH Round 1: no OCI label, no curated source-url entry, zero GitHub releases in either candidate repo; `extractVersion` is the AD-207 trap class. Rejected: `sourceUrl` override (nothing fetchable exists to resolve).
- 2026-12-16 plan: insert the busybox rule at index 40, immediately before catthehacker (which stays last) — tail-position law; `catthehacker-changelog-url-rule.sh` pins catthehacker as the last entry, and every count-pin provenance message records catthehacker-last. Rejected: append-at-END (reddens the catthehacker test).
- 2026-12-16 plan: re-pin ALL SIX count literals asserting 41 in one wave (kubernetes-mcp-version-floor.sh, chart-yaml-legs.sh, forgejo-move-config.sh, services-values-pins.sh, github-runners-hold-rule.sh EXPECTED_RULES, tests/services/forgejo-renovate.sh) — RESEARCH named one; the repo carries six and github-runners-hold-rule.sh T3 greps the five pin literals against EXPECTED_RULES. Rejected: research's single-pin scope (reds the suite — AD-214 lesson generalized).
- 2026-12-16 plan: PR #257 comment is a planned task (C02), posted via `global-forgejo` `create_issue_comment` (the coord-family write row covers all four variants, AGENTS.md owner directive 2026-12-12) with `readonly-forgejo` read-back verification; fallback = record the comment text as an owner-leg deliverable if the runtime denies the write. Flagged as open question Q1 rather than parked.
- 2026-12-16 plan: add a dedicated `tests/renovate/busybox-changelog-url-rule.sh` (the catthehacker/external-dns/mariadb per-dep precedent) instead of relying on count pins alone — the card's durable assertion that the rule exists with the right shape. Q4.

- 2026-12-16 plan: Q4 answered — COUNT PINS ONLY; the dedicated `tests/renovate/busybox-changelog-url-rule.sh` is DROPPED from C01, the six re-pins are the test surface. Cites: user batched round 2026-12-16; deviates from the plan's guess (dedicated script per the catthehacker/external-dns precedent) — the owner preferred the lighter surface.
- 2026-12-16 plan: Q5 answered — ANNOTATE the playsms `busybox:stable` pin IN THIS RUN, folded into C01 (same renovate.json/test concern, same wave); standalone `# renovate: datasource=docker depName=…` line above the pin, never trailing (chart-pin-extraction-guard g4 class); no new packageRule — the busybox rule already matches `docker.io/library/busybox`. Cites: user batched round 2026-12-16; deviates from the plan's out-of-scope guess (RESEARCH had flagged it optional).

- 2026-12-16 plan: RULING F1 — busybox rule lands at index **39** (immediately before the github-runners hold; the hold shifts to 40 = len-2), NOT index 40. Cites: test-writer RESULT pre-flight (C01.md ## Test notes, finding F1 — `github-runners-hold-rule.sh` T2 asserts the hold sits at `cat[0]-1`, immediately before catthehacker; busybox@40 reddens T2 even after the EXPECTED_RULES re-pin) + the batched round's Q3 (user, 2026-12-16). Rationale: Q3's stated impact was only catthehacker's tail law — index 39 preserves it AND T2, with mid-tail precedent (AD-227's index-32 rule); option (b) (amend T2's assertion) rejected — it edits a test assertion's meaning for a placement preference, and option (c) (escalate) rejected — the conflict is mechanical within the tail, not user-level. No test assertion moves; no test-session routing. F2 folded into C01's task list (chart-yaml-legs k11 census literal 9→10 at :250 + messages/:233 comment; k15 follows automatically).

- 2026-12-16 plan: RULING F3 — replan C01 against origin/main 92f719189 (dev route (b), the
  dev-recommended route); busybox lands at index **43**, immediately before the github-runners
  hold (busybox==hold-1, the AD-240 docker==hold-1 precedent recorded in main's own k2/m5/t8
  messages); counts 46→47, census 14→15 (27/15/1); the owner-owned tika/catthehacker tail is
  never touched. Cites: dev RESULT (agent-dev-pr round 1, STATE.json chunks.C01.handoffs) +
  planner re-verification against `origin/main` file-by-file (46 rules, census 27/14/1, six pins
  at :261/:259+:255/:217/:156/:35/:403, no busybox rule, main carries busybox:1.38, playsms
  unannotated). SUPERSEDES the F1 index-39 ruling and the Q3 index-40 letter (both measured on the
  stale 41-rule base a17d595).
- 2026-12-16 plan: KNOWN PRE-EXISTING red — `github-runners-hold-rule.sh` T2 is red on main
  itself (AD-228 tika is last; T2 demands catthehacker == len-1; the hold-adjacency half holds:
  hold@43 == cat@44-1). Outside this ticket's repair scope: C01's AC3 sanctions T2-red-for-the-
  same-reason + T3-green; the chunk must not expand to fix the owner-owned tail. Cites: dev
  RESULT measurement + planner verification against origin/main.
- 2026-12-16 plan: RULING F4 — C02 still POSTS on merged PR #257 as a retrospective record (the
  card's ask + the owner's Q1 POST-IT answer survive the merge; the target does not move). The
  comment frames the merged state, the findings as the safety record, and the config leg as
  landing on this branch. Rejected: declaring C02 moot (the deliverable is the comment, not the
  merge decision). Cites: planner consult #2 + dev RESULT ("PR #257 MERGED").

## Deferred
- ...