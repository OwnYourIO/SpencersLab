# PLAN: docker.io/alpine/helm — sourceUrl override on the v3 hold (changelog source → helm/helm)
feature: 2026/2026-12-cf-214-dep-alpine-helm-v3-22-2
card: `CARD.yaml` — board run. The card this run holds (AD-214, dep research on docker.io/alpine/helm → v3.22.2); coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

Research grounded upstream of this plan: `RESEARCH.md` (read in full; every load-bearing claim verified in-session against the live registry, GitHub and renovate 45.28.5 sources).

## Goal

Extend the existing docker.io/alpine/helm hold rule in `renovate.json` (packageRules index 5) with a `sourceUrl` override pointing at `https://github.com/helm/helm` — the only viable changelog source, since the image's OCI label points at alpine-docker/helm, an auto-build repo with no releases and no changelog — so future Renovate PRs for this dep resolve and embed the upstream release notes (tag families match: `v3.22.2` ↔ `3.22.2`). The v3.22.2 bump itself already landed on main via PR #172 and research rates it SAFE; no version-side work remains.

Follow-up (2026-12-14, post-release, current-session mode per pipeline-role-coord step 11 — never reopening C01): three owner directives fold into this plan as C02-C04 — re-pin the two coord-ruled known-reds (C02, test-session routed), expand the dependency-management skill with the AD-214 findings (C03), and resolve the execute-runtime configContent friction with a grounded design decision (C04). The card stays Review; the work rides PR #290 on the ticket branch.

## Out of scope

- The version bump / digest / Dockerfile / README / test literals for 3.22.2 — landed on main (PR #172), digest re-verified against the registry during research.
- PR #177 — closed/autoclosed, branch deleted; per owner directive it stays EXACTLY as-is (findings already posted as comment id 2101, 2026-12-14); its body is never edited.
- No new packageRule (count pins at 34 in `tests/renovate/services-values-pins.sh` + `tests/renovate/forgejo-move-config.sh` must stay green on a field-add, not a rule-add); no `versioning` / `extractVersion` / top-level `fetchChangeLogs` / `changelogUrl` changes.
- `helm lint` / `helm template` — N/A (no chart change).
- The PR end state — push of the ticket branch + fresh PR with the card-link footer (`wekan-card: AD-214 · cf-214-dep-alpine-helm-v3-22-2 · card=ebZsaMeoQvaRc2gsT · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/ebZsaMeoQvaRc2gsT`) — coord-owned at run end per `pipeline-push-pr`; the plan names it, does not chunk it.

## Commands

- test: `PATH=$HOME/.local/bin:$PATH bash tests/renovate/services-values-pins.sh` (34-rule count, index-5 hold field pins incl. the new `sourceUrl` assertion agent-test adds, calendar-rule byte-pin)
- test: `PATH=$HOME/.local/bin:$PATH bash tests/renovate/forgejo-move-config.sh` (34-rule count + the 13-key top-level keyset guard — a top-level `fetchChangeLogs` arrival reddens it)
- test: `PATH=$HOME/.local/bin:$PATH bash tests/services/forgejo-renovate.sh`
- schema: global-renovate `validate_config` with the modified renovate.json passed as inline `configContent` (the MCP runs in an isolated filesystem — `configPath` fails "File does not exist"); `test_package_rules` on the same config, reading only the matched-rule verdict (its unmatchedRules dump is noise — FRICTION.md)
- lint: `npx aislop renovate.json` — resolve every error and fixable warning, or explain the finding as a false positive (AGENTS.md quality-gate law)
- smoke: `python3 -m json.tool renovate.json > /dev/null` (JSON parses)
- typecheck: N/A (JSON config; no compiled surface)

Follow-up validation (C02-C04):

- test (C02): `PATH=$HOME/.local/bin:$PATH bash tests/renovate/services-values-pins.sh && PATH=$HOME/.local/bin:$PATH bash tests/services/forgejo-renovate.sh` — both FULLY green after the re-pins (v7 + t8 were the known-reds); forgejo-move-config.sh stays green
- generate (C03): `rulesync generate --check` exit 0 after the overview.md rider (sources + generated output commit together)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | renovate.json — `sourceUrl` override + description extension on the index-5 docker.io/alpine/helm hold | S | 1 | [] | none — single file, single rule |
| C02 | re-pin the two coord-ruled known-reds (v7 playwright v0.0.87, t8 count 34) — owner directive 1 | S | 2 | [] | none — test-session-owned test files; independent of C03/C04 |
| C03 | dependency-management skill — AD-214 known-findings + AGENTS.md list rider — owner directive 2 | S | 2 | [] | none — hand-written skill + rulesync rider |
| C04 | execute-runtime configContent access — design decision: separate ticket + interim convention — owner directive 3 | S | 2 | [] | none — decision artifact, no code |

## Wave order

1. C01 (DONE 2026-12-14 — APPROVED; ee94f1e + 37ca427; never reopened)
2. C02, C03, C04 (independent of each other; run in id order — C02 routes to the TEST session, C03 is dev-owned on the `-pr` lane, C04 is a recorded decision the coord surfaces at hand-off)

## Risks / assumptions

- **Embedded-notes delivery is expected, not guaranteed.** The expectation rests on 45.28.5 matcher-path analysis (`v3.22.2`.endsWith(`3.22.2`) and `r.tag === 'v'+version` both true) plus the wekan precedent (releases-only sources render sections). Final confirmation is the NEXT Renovate alpine/helm PR — post-merge observable; no dry-run exists on the isolated fs. Wording law: state it as expected-with-rationale, never promised (Open questions Q4).
- **Test-pin safety verified at field level.** `services-values-pins.sh` pins the index-5 hold field-by-field (matchPackageNames, matchDatasources, allowedVersions, `'helm/helm' in description`) — NOT full-shape (unlike the calendar rule's byte-pin) — so a `sourceUrl` add and a description extension keep it green provided the description keeps the `helm/helm` substring (it does; the extension appends). agent-test adds one `sourceUrl` assertion to that suite; dev runs it.
- **Index-5 position law and the 34 count are untouched** — the change is one field inside one existing rule object.
- **aislop on JSON:** if the gate does not parse JSON config surfaces, report that honestly (finding explained, never suppressed).
- Owner model override (DECISIONS.md): every tier and subagent launch runs `gpu-ai/swift-qwen4-35b-radiance-tp2` — do not re-derive model routing from the card's blank Model(s) checklist.
- **C02 supersedes the C01 gate ruling's ride-untouched half** (owner directive 1, 2026-12-14 post-release): the two known-reds are now fixed as their own chunk; the gate ruling stands as dated history (DECISIONS append-only). The re-pins are mechanical expectation updates verified against live files, never from memory.
- **C04 is a decision artifact** — no code; its AC is the recorded decision + the coord surfacing the follow-up-card recommendation at hand-off. The durable fix is a separate-card candidate (owner spins); the interim convention (push-then-read post-push; http.server bridge pre-push) needs no machinery change.

## Open questions

One line per entry: every question planning raised and continued past rather than parked on, with the guess the plan was built on. Presented whole in the batched plan round; answers come back the same way and the plan session is re-launched before final approval. Round ran 2026-12-14: all four answered, every answer confirming the recorded best guess — plan approved.

- **Q1 (coord kickoff — endpoint drift).** The brief's assumed endpoint (update PR #177) has drifted: #177 is closed/autoclosed and its branch deleted, so it cannot be updated. Best-guess taken: proceed as the card comment records — research findings stay as comments on #177 (done, id 2101); the config change lands on ticket branch `cf-214-dep-alpine-helm-v3-22-2` with a FRESH PR at the `-pr` end state. Impact: run end state only. — **ANSWERED (2026-12-14):** proceed as planned — finish the card out; the fresh PR on the ticket branch is the `-pr` end state; #177 stays closed as the findings record. The owner's "move it to finished" half is recorded with the doctrine note: Finished is human-owned — the card's agent-side destination stays Review; the coord surfaces the Finished move to the owner at hand-off.
- **Q2 (research R1.4 / open Q1).** Should `sourceUrl` point at helm/helm (upstream — the only viable changelog source) rather than leaving the label-derived alpine-docker/helm (no notes, ever)? Best-guess taken: yes — the owner note (2026-12-12) directs preferring an existing changelog source, and helm/helm's GitHub Releases are the only viable one; tag families match so notes embed. Impact: low — link/changelog-only field, zero update-behavior change. — **ANSWERED (2026-12-14):** YES — `sourceUrl` points at helm/helm (recommended confirmed).
- **Q3 (research open Q2).** Extend the hold rule's `description` with the sourceUrl rationale (repo convention for the 12+ "Point the changelog fetcher at …" rules)? Best-guess taken: yes, one sentence — the suites pin the rule's index, matchPackageNames and individual fields, and only require the description to keep naming `helm/helm`, not its text. Impact: test-maintenance only (the new assertion rides in the same commit). — **ANSWERED (2026-12-14):** YES — extend the description with one rationale sentence (recommended confirmed).
- **Q4 (research open Q3).** Is embedded-notes delivery certain enough to promise in the PR body? Best-guess taken: state it as "expected, confirm on next Renovate PR" (matcher paths + wekan precedent), never guaranteed. Impact: PR-body wording only. — **ANSWERED (2026-12-14):** "Expected, confirm next Renovate PR", never guaranteed (recommended confirmed).
- **Q5 (plan — C03 rider scope).** The AGENTS.md "Keep these lists current" hard rule mandates listing `dependency-management` (missing since its AD-207 addition) — ride it with C03, or split it out? Best-guess taken: ride (one-line docs rider, same concern — skill maintenance). Impact: C03's blast radius extends to `.rulesync/rules/overview.md` + regeneration. — OPEN (best guess taken; batched round confirms).
- **Q6 (plan — C04 follow-up-card timing).** Does the owner spin the execute-access card now, later, or not at all? Best-guess taken: the coord surfaces the recommendation at hand-off; the owner decides — no card move by this run. Impact: none on this branch — the interim convention covers the near term. — OPEN (best guess taken; batched round confirms).
