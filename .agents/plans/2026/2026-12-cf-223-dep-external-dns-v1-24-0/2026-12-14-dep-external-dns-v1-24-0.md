# PLAN: external-dns chart 1.23.0 → 1.24.0 — research delivery (PR #95 findings comment + renovate changelogUrl rule)

feature: 2026/2026-12-cf-223-dep-external-dns-v1-24-0
card: CARD.yaml not yet written — coordinator writes at kickoff (board run; card `j9qiAd8hbAhQHsAoM`, AD-223, cardNumber 223). Kickoff answers ride in `STATE.json` `kickoff`.

## Goal

Deliver the AD-223 research as its repo-side artifacts: a zero-regression link-only `changelogUrl` addition to the existing external-dns packageRule in `renovate.json` (C01), a findings comment for Renovate PR #95 (Round 1 + Round 2) drafted in the ticket folder for the coordinator to post at run end via `global-forgejo` (C02), and — per the owner's Q4 answer — a suite re-pin wave bringing the stale renovate.json count pins to the post-C01 live census (C03). The version bump itself (PR #95's Chart.yaml edit + the Chart.lock refresh it is missing) stays a Renovate/human leg — this repo never hand-bumps versions, and the merge decision is human-owned.

## Out of scope

- **Merging PR #95, editing `services/proxy-local/prod/Chart.yaml`, or editing `services/proxy-local/prod/Chart.lock`.** Renovate owns the bump (hard rule: never hand-bump versions/image tags); PR #95 is the bump vehicle and its missing Chart.lock leg is recorded for the human/Renovate merge step, not executed here (DECISIONS D2).
- **The kubectl DNSEndpoint check** (`kubectl get dnsendpoints.externaldns.k8s.io -A`) — human leg; the readonly proxy-local MCP SA is RBAC-forbidden from listing `dnsendpoints` (RESEARCH open question 1). Recorded in the PR comment.
- ~~Re-pinning the stale renovate suite pins~~ — REMOVED from out-of-scope at the approval round (Q4 YES): the re-pin rides as C03 (wave 2, after C01). The five `== 34` count pins are stale at main's 36 since the AD-207/217/218 waves; C03 re-pins them to the post-C01 live census (DECISIONS D7).
- **Any `extractVersion` / `versioning` change** — the AD-207 trap: for this dep shape it empties the lookup and the update PR itself disappears (RESEARCH Round 1).
- **Upstream tag-shape change requests** (embedded notes are unreachable without upstream renaming chart tags — an upstream ask, not a repo ask).

## Commands

No chart is edited by this run, so no `helm lint`/`helm template` leg applies (helm lives at `~/.local/bin` if ever needed — `export PATH=$HOME/.local/bin:$PATH`).

- test (C01): `bash tests/renovate/external-dns-changelog-rule.sh` — T1–T4 static+diff suite (agent-test writes it at Test Writing; T2/T3 designed-RED until C01 lands, cf-133/cf-217 idiom).
- test (C02): no suite — review leg verifies every factual claim in `COMMENT-PR95.md` traces to RESEARCH.md / the landed C01 commit (cf-218 C03 idiom).
- test (C03): the pinned suites ARE the test — `bash tests/renovate/chart-yaml-legs.sh` and `bash tests/services/forgejo-renovate.sh` (ruling core) plus the three discovered same-class scripts `bash tests/renovate/forgejo-move-config.sh`, `bash tests/renovate/kubernetes-mcp-version-floor.sh`, `bash tests/renovate/services-values-pins.sh` (extension) must all run GREEN after C03; they are red before it (pre-existing, stale at 34 vs main's 36) — that red→green flip is the tripwire.
- lint (C01, MCP legs in the chunk's Test notes): `global-renovate` `validate_config` + `lint_config` on the **inline `configContent`** (the MCP runs an isolated filesystem — `configPath`/`repoPath` fail; content transfer per the cf-214 C04 law: push, then read via `readonly-forgejo get_file_content` (`filePath` param, double-JSON-encoded Result) into execute — never hand-typed base64) + `test_package_rules` positive probe (helm/external-dns matches the rule, picks up `changelogUrl`) and negative probe (helm/wekan does not hit the external-dns rule). Schema checkbox on the bundled 44.181.5; mechanics claims already grounded in 45.28.5 by RESEARCH.
- smoke (C01): `python3 -m json.tool renovate.json` + census non-regression — packageRules 36→36, sourceUrl-carrying 22→22, changelogUrl-carrying 5→6, exactly one rule (index 13, the external-dns rule) differs from merge-base, `sourceUrl` byte-identical, description non-empty.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | renovate.json: link-only changelogUrl on the existing external-dns rule | S | 1 | [] | — |
| C02 | Draft COMMENT-PR95.md (Round 1 + Round 2 findings; coord posts at run end) | S | 2 | [C01] | the comment names C01's landed rule as the utilization path (cf-218 C03 idiom) |
| C03 | Suite re-pin wave: the stale renovate.json count pins to the post-C01 live census | S | 2 | [C01] | the re-pin counts the post-C01 census delta (changelogUrl 5→6); recount live, never assume |

## Wave order

1. C01
2. C02, C03 (independent of each other; run in id order)

## Coord steps (not chunks)

- **Run end:** post `COMMENT-PR95.md` to PR #95 (`CuratedForest/SpencersLab`, issue/PR 95) via `global-forgejo create_issue_comment`. The dev agent carries no forge-write row (coord family only — AGENTS.md MCP privilege rules), so posting is the coordinator's step, after final review (cf-218 precedent: "Not posted — coord posts at run end").

## Risks / assumptions

- The `changelogUrl` addition is zero-regression by construction: packageRules `changelogUrl` is PR-body link rendering only (`pr/body/index.ts`), zero lookup impact (dependency-management skill; AD-207 shipped the same shape). It does not embed notes and cannot.
- **PR #95 is incomplete as it stands** (Chart.yaml only; prior bumps `10fb60401`/`02254db7d` updated Chart.yaml + Chart.lock). Merging it unmodified leaves a `helm dependency build` mismatch — the PR comment states the human leg (Renovate re-run refreshes the lock, or `helm dependency update services/proxy-local/prod` + commit before merge).
- Pre-existing suite reds (k11 census, t8 count, and the three discovered same-class pins) are re-pinned to the post-C01 live census by C03 (wave 2) — until C03 lands they stay red, and test/review must not attribute them to C01 or C02. C01's own validation rides the targeted checks above, not the stale suites.
- Assumption (Q2): the repo pin (chart 1.23.0 / app v0.23.0) is the authoritative diff baseline — the deployed pod version could not be confirmed via MCP (RESEARCH open question 2).
- Assumption (Q1): the proxy-local cluster defines no DNSEndpoint objects (repo grep: none) — out-of-repo objects unverified; the PR comment carries the one-command check regardless.
- Recommendation carried from RESEARCH: **NEEDS REVIEW** — merge PR #95 only after the lock refresh and the DNSEndpoint check; upside modest (stability fix + hardening), risk low once both pass.

## Open questions

All five resolved at the approval round (2026-12-14, batched); the answers taken are recorded per entry.

- **Q1 (RESEARCH OQ1) — RESOLVED (human).** Do existing DNSEndpoint objects in the proxy-local cluster violate the new CRD admission validation? — answer taken: HUMAN LEG — the `kubectl get dnsendpoints.externaldns.k8s.io -A` check stays documented in the PR #95 comment; best guess (clean — repo defines none) stands.
- **Q2 (RESEARCH OQ2) — RESOLVED (human).** Currently deployed external-dns app version unconfirmed via MCP — answer taken: ACCEPTED — the repo pin (app v0.23.0) is the authoritative baseline; recorded for honesty, no action.
- **Q3 (RESEARCH OQ3) — RESOLVED (human).** Does a Renovate rebase/retry of PR #95 regenerate its body with the post-hoc sourceUrl rule (and refresh Chart.lock)? — answer taken: ACCEPTED — stays a non-load-bearing observation the merge leg verifies; not load-bearing for the plan.
- **Q4 (new) — RESOLVED (human).** Should a suite re-pin wave for the pre-existing stale census reds ride this run? — answer taken: YES — C03 added, riding before final review; re-pin to the post-C01 counts, recount live never assume, validation runs the pinned scripts green. Approval-round grounding found three MORE same-class `== 34` count pins beyond the two named (`forgejo-move-config.sh:210`, `kubernetes-mcp-version-floor.sh` k2, `services-values-pins.sh` v3); the wave covers the class per the pair-whole-law lesson — DECISIONS D7 records the extension as rejectable at final review.
- **Q5 (new) — RESOLVED (human).** Is the optional changelogUrl edit (deliverable a) in scope? — answer taken: YES — C01 ships as drafted.
