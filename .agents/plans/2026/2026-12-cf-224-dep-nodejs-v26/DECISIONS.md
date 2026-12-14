# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions
- Files are the bus; plan file is the plan of record; one plan per piece of work.

## Decisions
- 2026-12-14 plan: C01 is ONE atomic change — Dockerfile line 17 (`node:22-bookworm-slim` → `node:26-bookworm-slim`), the lines 33–34 netlify-floor comment refresh, and the `tests/containers/forgejo-host-runner.sh` t1 re-pin (`node:22` → `node:26` assertion + ok-message) — per RESEARCH.md's plan implications. Rejected: splitting the test re-pin from the Dockerfile (leaves the suite red in between; AD-214 re-pin lesson).
- 2026-12-14 plan: C02 adopts the link-only `changelogUrl` packageRule for `docker.io/library/node` (https://github.com/nodejs/node/releases) as a chunk, NOT optional — the OWNER NOTE (CARD.yaml comment Ec9xhKWou93C7eimQ, 2026-12-12) directs using a viable existing changelog source, and the t8 rule-count re-pin rides the rule in the same commit (pair-whole law, AD-214). Rejected: deferring the rule as optional (owner note); a `sourceUrl` override, `versioning`/`extractVersion` change, or top-level `fetchChangeLogs` (AD-207 traps — RESEARCH §Round 1: embedding is blocked by the tag-vs-version mismatch, link-only is the honest ceiling).
- 2026-12-14 plan: pre-existing test reds at the branch base are triaged — forgejo-renovate t8 (36 rules vs 34 expected) is repaired BY C02's re-pin to 37; container-suite t4 (hugo 0.151.0 assertion vs 0.172.2 pin) stays OUT OF SCOPE, recorded as friction + follow-up candidate. Rejected: drive-by t4 re-pin (one branch one concern; drift predates and is unrelated to node — open question Q3).
- 2026-12-14 plan: the merge/automerge decision for PR #91 stays human/owner-owned; this ticket lands the repo-side legs on branch `cf-224-dep-nodejs-v26` only. Runtime proof (CI build + one Hugo-pipeline deploy smoke) is a post-merge owner leg.
- 2026-12-14 human (batched round, plan approved): Q1 YES (adopt the changelogUrl rule as C02), Q2 YES (t8 count 37 with drift-repair message), Q3 OVERRIDE — the pre-existing container-suite t4 hugo drift is fixed IN C01 (assertion re-pin 0.151.0 → 0.172.2, verified against Dockerfile:23) and C01's validation runs the FULL container suite. Supersedes the plan's out-of-scope ruling on t4; the deferred follow-up-card line below is retired by this answer.

## Deferred
- (retired by the 2026-12-14 human OVERRIDE) ~~Follow-up card candidate: re-pin container-suite t4's hugo assertion to 0.172.2~~ — now C01's drive-by.