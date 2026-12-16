# PLAN: docker.io/magiccodingman/vllm-radiance — dependency-update research + staged bump for Renovate PR #8 (1.0.397 → v1.0.736)
feature: 2026/2026-12-ad-249-dep-vllm-radiance-v1-0-736
card: `CARD.yaml` — board run (AD-249, card `EuetTDFwbTDZ8DoKA`); coord-minted from `get_card_details` at 2026-12-16T00:10-07:00 (the folder was absent at planner launch — recorded in FRICTION). Schema + writer law: the wekan-mcp skill's CARD.yaml section.

Research grounded upstream of this plan: `RESEARCH.md` (read in full; both rounds probed live 2026-12-16 — Round 1 verdict NOT VIABLE, Round 2 = two engine major-steps vLLM 0.30.0 → 0.34.0, recommendation NEEDS REVIEW; the plan below is written against its findings, and dev verifies its load-bearing claims live before building on them).

## Goal

Deliver the research for Renovate PR #8 (`docker.io/magiccodingman/vllm-radiance` 1.0.397 → v1.0.736, pin at `containers/vllm-radiance-mxfp4/Dockerfile:37`) — Round 1 changelog-source verdict (RESEARCH: no viable source, no renovate.json rule) and Round 2 change/risk analysis — as `FINDINGS.md`, the text the coord posts as the PR #8 comment at run end (owner Q4) — AND stage the version bump itself on the ticket branch (owner Q3 ruling: "also prepare the bump"): the full pin sweep (Dockerfile + README ledger + charts/vllm test literals + values comment + containers suite literals + notes), uncommitted for the coord, with the 0.34 config-edit list recorded (not applied — re-enable stays out of scope).

## Out of scope

- **Lane re-enable**: the 0.34 config edits (`AITER_ROOT_DIR`→`AITER_JIT_DIR`, `--mamba-cache-mode` pair-out, `VLLM_USE_V2_MODEL_RUNNER` action, capacity re-read) are RECORDED in FINDINGS.md + the ledger notes, never applied to `charts/vllm/values.yaml` in this ticket (planner judgment on research OQ2; the values file is the re-enable surface and the owner did not rule re-enable in scope).
- Chart/service deployment changes — Services checklist unchecked (`helm lint`/`helm template` run only as the bump's comment-change gate, never as a service-wiring check).
- renovate.json changes — Round 1 resolved NOT VIABLE (owner Q2 AGREED): no packageRule, no suite-count re-pin (41 stays 41).
- PR #8 body edits, branch rebase, merge/close — owner-owned; the run only ADDS a comment. An `ignore` rule for the dep is not added — the manual-bump-law tension is REPORT-ONLY in the findings.
- A follow-up card for the 2026-12-08 GHSA batch — per the follow-up-card protocol no card is created (the card text does not request one); it rides the PR comment's `## Open questions` block instead (planner judgment on research OQ4).

## Commands

- test (C01): the V2-env verify-or-drop probe — raw.githubusercontent reads of the vLLM 0.34 tree at `62d4bc3c` for `VLLM_USE_V2_MODEL_RUNNER` handling (verdict recorded, see C01 AC4).
- test (C02): `PATH=$HOME/.local/bin:$PATH bash tests/containers/vllm-radiance-mxfp4.sh` (t1–t6 — its t6 live probes re-verify the new pin against Hub/registry; the suite literals ride the sweep).
- test (C02): `PATH=$HOME/.local/bin:$PATH helm lint charts/vllm` + `PATH=$HOME/.local/bin:$PATH helm template vllm charts/vllm` (values change is comment-only; the gate is the suite literals + render sanity).
- test (C02): `grep -rn "1\.0\.397\|b73bf3e4" containers/vllm-radiance-mxfp4 charts/vllm tests/containers .agents/notes/vllm-on-target-acceptance.md` → zero live-pin hits after the sweep (historical plan folders cf-131/cf-143/cf-166 keep their literals — never re-pin history).
- smoke (C02): container build is CI-primary — `docker build` is no-daemon/CI-deferred (cf-77 shape); dev captures build-critical facts from the registry reads and reports them honestly in `commands_run`.
- lint: `npx aislop` on every edited surface — resolve every error and fixable warning, or explain the finding as a false positive (AGENTS.md quality-gate law).
- typecheck: N/A (no compiled surface).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | FINDINGS.md — the PR-comment body (Round 1 + Round 2 verdicts, risk assessment, recommendation, config-edit list, V2-env verify-or-drop, open-questions block) | M | 1 | [] | none — the deliverable text; grounded in RESEARCH.md + live verification reads |
| C02 | The staged bump — full pin sweep (Dockerfile, README ledger, charts/vllm tests, values comment, containers suite, notes) | M | 1 | [] | none — the pin set is grounded in RESEARCH.md (already written); no data flows from C01 |

## Wave order

1. C01, C02 (independent of each other; run in id order — C01's FINDINGS.md notes the bump is staged by C02 on the same branch, the comment posts at run end after both). Test Writing stage: documented N/A for new assertions (no config rule fired; the bump's test surface is literal re-pins inside the EXISTING suites — agent-test records the N/A and the red-green command shape, review re-runs the suites as its first step).

## Risks / assumptions

- **The span is two engine major-steps, not a patch** (RESEARCH: vLLM 0.30.0 → 0.34.0; ROCm 7.14→10.0, torch 2.12→2.13, triton 3.7.1→3.8, AITER 0.1.20→0.1.26). The recommendation is NEEDS REVIEW; the findings comment must carry the upstream's own "not production-qualified" banner (stale-but-conservative read weighed against the 12-05 TP2 qualification commit record) and the eight 2026-12-08 GHSAs patched in 0.35.0 that 1.0.736 does NOT carry.
- **Q5 owner directive — no dormancy mitigation.** The risk assessment does NOT cite the dormant lane (cf-143 Q3) as a mitigating factor; engine-level risks are graded on their merits. The manual-bump-law tension (Renovate tracks the FROM line despite the inherited manual-bump law) stays a REPORT-ONLY note in the findings.
- **`VLLM_USE_V2_MODEL_RUNNER: "1"` acceptance at 0.34 is genuinely unverified** (research OQ3 — the V1-removal table names only `=0` as fatal). C01 carries it as a verify-or-drop task: dev reads the 0.34 tree at `62d4bc3c` and records the verdict + the values action (keep or drop) on the config-edit list; the env is never edited in this ticket (re-enable out of scope).
- **The bump is mechanical but crosses six surfaces** (RESEARCH Implications items 1–7): one drift in the pin set (tag/digest/revision) reddens the suite literals or the ledger. The grep sweep + the containers suite t6 live probes are the drift gate.
- **PR #8 digest is current** (RESEARCH cross-checked three ways: Hub API, registry manifest, PR diff) — the findings state this; no rebase ask.
- Owner model directive (2026-12-15): every role runs its `-easy` cell — `route:plan-easy` / `route:dev-easy`, both `gpu-ai/swift-qwen4-35b-radiance-tp2` (STATE.json `kickoff`).

## Open questions

One line per entry: every question planning raised and continued past rather than parked on, with the guess the plan was built on. Presented whole in the batched plan round; answers come back the same way and the plan session is re-launched before final approval. Round ran 2026-12-16: all five answered (Q3 + Q5 diverged; the plan is rewritten against the answers); the research round's four open questions were resolved as planner judgment (recorded in DECISIONS.md, not re-asked).

- **Q1 (coord kickoff — Agent Decides Research stage).** Commission `agent-research` for Round 2? — **ANSWERED: YES** — commissioned and DONE; RESEARCH.md is in the ticket folder and grounds both chunks.
- **Q2 (Round 1 prediction).** Viable changelog source? — **ANSWERED: AGREED (no)** — RESEARCH probed both candidates (gitlab.sayou.io unfetchable/private; GitHub mirror 0 tags/releases); no renovate.json rule; Test Writing N/A confirmed.
- **Q3 (scope).** Research-only? — **ANSWERED: DIVERGED — "No — also prepare the bump"**: the run stages the version bump (C02). The DECISIONS row "no version-side work" is SUPERSEDED by a dated append (never deleted).
- **Q4 (PR-comment transport).** Coord posts FINDINGS.md at run end? — **ANSWERED: YES** — coord via `global-forgejo` `create_issue_comment`; C01 delivers the text.
- **Q5 (risk framing).** Cite the dormant lane as mitigation? — **ANSWERED: DIVERGED — "No — omit it"**: the risk assessment carries no dormancy mitigation; the manual-bump-law tension stays REPORT-ONLY.