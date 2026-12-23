# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Validations = the plan `## Commands` renders/greps (no unit-test suite — AGENTS.md pipeline specifics); suite file `tests/ad-438-bug-rallly-guest-session-bypass/surface.sh`, t-legs with subset args, `export PATH="$HOME/.local/bin:$PATH"` first.
- Cites upstream docs instead of restating: mechanism → EXPLORE.md §1, path sourcing → RESEARCH.md Q1, run-shapes → EXPLORE.md §4.

## Decisions
- 2026-12-21 coord(kickoff): stage scope = standard default loop, all nine stages (checklists arrived blank); Exploration + Agent-Decides-Research already done; model = openrouter/qwen/qwen3.8-flash for EVERY role per the owner directive of 2026-12-21 (explicit hosted choice overrides the blank dropdown/checklist inherit).
- 2026-12-21 coord(kickoff): HITL stops = Planning (plan-approval pause fires) + Deployment, per the owner ruling — the card's Human-in-the-Loop boxes were deliberately NOT mutated (creation law); the directive is the intake authority for stop intent. Interactive unset → Async: written asks, no live question calls from the plan session.
- 2026-12-21 coord(kickoff): riders resolved as recorded NO-OPS — home cluster has no `polls-sso-ingress` and no `ssoAllowedPaths` copy; proxy-remote has no twin path list (edge geoblock is path-blind, covers the new paths without a repo-side exception). Run scope is `services/proxy-local` + `charts/rallly` ONLY (fact 3; EXPLORE.md §3).
- 2026-12-21 plan: two independent wave-1 chunks (C01 values list / C02 chart env) over a single bundled chunk — two subsystems, two ArgoCD apps and deploy paths (EXPLORE.md gotchas: hub `proxy-local` sync vs `home-rallly` path-source), and C02's value is owner-gated on Q3 so it must not hold C01 hostage.
- 2026-12-21 plan: both CONSIDER paths ride the best guesses (og-image-poll: include; /api/event/: include, with the event-og route only after dev verifies its exact name at the pinned 4.18.0 source) — reversible one-line entries; owner veto at the Planning stop simply shrinks C01 before dev and the test authoring.
- 2026-12-21 plan: TRUSTED_PROXIES placement = chart default `env:` map (plaintext CIDRs, single consumer, no secret path) over the `custom-values/home/prod-values.yaml` per-cluster block — both sanctioned (EXPLORE.md §2), chart default is the simpler truth since the chart deploys to home only. Value carried as `<PLACEHOLDER>` at the C02 site pending Q3's owner answer; dev refuses to ship an unanswered hole (NEEDS_INFO).
- 2026-12-21 plan: live cellular-vote acceptance + the one-external-login IP read are recorded owner-handoff items on the PR/Deployment report, not agent-runnable Commands (fact 7; RESEARCH O-1).
- 2026-12-21 plan: rejected widening `/api/better-auth/` to a prefix — admin()/credential/email-OTP routes live under it (RESEARCH Q1(c)); encoded as the always-green t7 guard instead.
- 2026-12-21 human(batched round): PLAN APPROVED — "Approve — proceed" (coord sets `plan_status`; the plan file stays `pending` until then).
- 2026-12-21 human(batched round): Q1 answered **INCLUDE** — `/api/og-image-poll` is confirmed C01 scope, no longer a best guess.
- 2026-12-21 human(batched round): Q2 answered **INCLUDE** — `/api/event/` confirmed; the answer covers that path only, the event-og route stays unapproved and source-verification-gated (RESEARCH [11]).
- 2026-12-21 human(batched round): Q3 answered by **DESCOPING C02** — "Skip C02 env for now": the `TRUSTED_PROXIES` value waits on the live one-login IP read proving what guests actually appear as; deferred work + that verification ride a follow-up board card (Inbox, parent AD-438), not this run. Run scope is now the C01 values edit alone.
- 2026-12-21 plan(rework): executed the descope record — chunks/C02.md kept with a DESCOPED header (its brief transfers to the follow-up card); suite legs t1/t5 retired, t2/t3/t4/t6/t7 remain with numbers reserved; t6 sanctioned set narrowed to `services/proxy-local/prod/values.yaml` + the suite (any `charts/rallly/**` move is now a review red); plan Commands/Out-of-scope/acceptance updated; STATE.json `chunks.C02.status: descoped`.
- 2026-12-21 test(writing): t4 slice target corrected — the LAN PathPrefix bypasses render in the `polls-local-sso-ingress` document (proxy-ingress-local.yaml:44-79), not the chunk-literal `polls-local-ingress` (that doc holds only the priority-100 gated catch-all); AC4's one-list-edit intent is pinned against the right object. Chunk file text stays as dated history; dev/review read this line + the STATE handoff. Not a replan (scope and acceptance unchanged, object identity fixed).
- 2026-12-21 test(writing): t6 diff base = `merge-base HEAD origin/main` (worktree-local `main` lags the kickoff base — FRICTION line). Suite + PR-body committed as `a6a591468`; branch pushed; FIRST PR of the run LIST: #533 (base main, head a6a59146..., CI runs 3130+3131 green; designed-red legs are local bash, green CI + red t2/t3/t4 is the correct FIRST-PR posture).

## Deferred
- 2026-12-21 (rework): `TRUSTED_PROXIES` env on `charts/rallly` + the RESEARCH O-1 one-login IP-fidelity read — C02 descoped by owner in the batched round; follow-up board card (Inbox, parent AD-438) carries both.
- Sidecar event-arm work (LOGIN/CODE_TO_TOKEN/REFRESH_TOKEN validation) and `KC_PROXY_TRUSTED_ADDRESSES` hardening — RESEARCH "Card B"/Q3 list: sibling hardening card territory, explicitly out of this ticket.
- RESEARCH O-2/O-3/O-4 (deployed jar identity, captcha envs, organizer-side tRPC intent) — recorded, no action on this lane; O-4 intent stands as designed (tRPC stays gated).
