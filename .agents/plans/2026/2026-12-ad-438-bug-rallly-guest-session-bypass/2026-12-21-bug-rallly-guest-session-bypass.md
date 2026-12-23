# PLAN: Rallly guest session SSO bypass — polls hub route (AD-438)
feature: 2026/2026-12-ad-438-bug-rallly-guest-session-bypass
card: `CARD.yaml` — BOARD RUN (schema + writer law: the wekan-mcp skill's CARD.yaml section — cite, never restate). Snapshot; re-read the live card before any board write.

## Goal

External Rallly guests on `polls.spencerslab.com` are bounced into a 307→Keycloak loop because the hub `polls` bypass set misses the guest-session paths — fix it by editing `proxy.subdomains.polls.ssoAllowedPaths` in `services/proxy-local/prod/values.yaml` (add the guest paths, delete the dead tRPC path, never widen the `/api/better-auth/` prefix). The `TRUSTED_PROXIES` rider (C02) was DESCOPED by the owner in the 2026-12-21 batched round — a follow-up board card carries it (DECISIONS.md; chunks/C02.md).

Mechanism, evidence and route-surface detail are grounded upstream — **cite, do not restate**: EXPLORE.md §1 (priority-15 `polls-sso-ingress` crowdsec-only router beats the priority-10 SSO chain; one list feeds public Prefix routes + LAN `PathPrefix()` matchers), §2–§5, and RESEARCH.md Q1 (guest path set, dead tRPC, prefix-widening danger) + Q3 (IP-fidelity chain).

**Out of scope:** the `TRUSTED_PROXIES` env (C02 — DESCOPED by owner 2026-12-21, batched round; follow-up board card, Inbox, parent AD-438, carries it plus the one-login IP-fidelity read); the Keycloak-event sidecar arms (LOGIN/CODE_TO_TOKEN/REFRESH_TOKEN validation — sibling hardening card, RESEARCH "Card B"); `KC_PROXY_TRUSTED_ADDRESSES` hardening; any home-cluster or proxy-remote edit (riders resolved as recorded no-ops — DECISIONS.md, from EXPLORE.md §3 + fact 3 of the kickoff brief); the `/api/better-auth/` prefix; image tag / chart `version:` bumps (CI-owned); live cluster mutations (ArgoCD applies on merge — never kubectl apply).

## Commands

Run from repo root; `helm` lives at `~/.local/bin` — export first or helm-guarded legs mass-skip (AGENTS.md; EXPLORE.md §4).

- env: `export PATH="$HOME/.local/bin:$PATH"`
- suite: `bash tests/ad-438-bug-rallly-guest-session-bypass/surface.sh` (subsets: `... surface.sh t2 t3`; legs **t2,t3,t4,t6,t7** — t1/t5 retired with the C02 descope, numbers kept stable so pre-descope records still resolve)
- hub render: `helm dependency update services/proxy-local/prod` to fetch the gitignored `charts/` tarballs when absent, then **immediately `git restore services/proxy-local/prod/Chart.lock`** — the umbrella's committed lock is stale vs its Chart.yaml on main (see Risks), so `dependency build` fails on a fresh checkout and `update` is the only fetch path, but it rewrites the tracked lock (that diff belongs to renovate, never to this run). `helm template` reads the vendored tarballs, not the lock, so the restored-lock render still works (verified 2026-12-21: 8 base Prefix paths slice out of `polls-sso-ingress` with the tree clean). Then `helm template proxy-local services/proxy-local/prod --set "domain=spencerslab.com" --set clusterName=proxy-local` — awk-slice the `polls-sso-ingress` / `polls-local-ingress` objects and grep inside (llama-cutover.sh:185-198 shape; ad-252 surface.sh:2726-2728 shows the full-merge `-f custom-values/...` variant if ever needed)
- no unit-test suite exists — these renders/greps ARE the validations (AGENTS.md pipeline specifics); `docker build` is CI-deferred and irrelevant here.

**Live acceptance (post-merge, owner/human — NOT agent-runnable, rides the PR + Deployment-stage report):** open an invite link from a phone on cellular → vote end-to-end; hub access log shows zero 307s on `/api/better-auth/*`; LAN flows unchanged. (The one-external-login IP-fidelity read — RESEARCH O-1 — travels with the C02 descope to the follow-up card; it is not a gate on this run.)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | polls `ssoAllowedPaths` set — adds, dead-path delete, guards | S | 1 | [] | — |
| C02 | `TRUSTED_PROXIES` env on charts/rallly | — | — | — | **DESCOPED by owner 2026-12-21 (batched round): "Skip C02 env for now"** — row kept as a pointer; chunks/C02.md carries the deferred brief for the follow-up board card |

Pre-descope the two were independent (different subsystems, different ArgoCD apps/deploy paths — EXPLORE.md gotchas); the descope resolves the old C02 owner-gate note (Q3 answered by deferral).

## Wave order
1. C01 (sole run chunk; C02 descoped 2026-12-21 — the run executes no chart change, so no `charts/rallly` leg is in scope or in the suite)

## Risks / assumptions
- The list feeds BOTH the public bypass router and the LAN matchers with no normalization (EXPLORE.md §1) — entries land byte-for-byte as `pathType: Prefix`, so a trailing-slash entry is a prefix match and a bare path like `/favicon.ico` already works that way today; the render legs (t3/t4) prove both sides from one edit.
- Deleting `/api/trpc/polls.participants.add` is safe on the deployed pin (`lukevella/rallly:4.18.0`, fact 4): the router no longer exists, voting is Next server actions POSTing to the already-bypassed `/invite/` (RESEARCH Q1 [8][9]). Organizer-side `/api/trpc/*` stays gated.
- `/api/storage/` ADD stands because `NEXT_PUBLIC_CDN_BASE_URL` is unset repo-wide (fact 2, scout census in EXPLORE.md §2).
- Live hub state == git state was verified 2026-12-21 (EXPLORE.md §1); if it drifts before sync, that is an owner/deploy attention note, not a plan change.
- Crowdsec + edge geoblock intentionally stay in front of every guest path (EXPLORE.md §5) — this fix bypasses SSO, never the security chain.
- **Pre-existing repo fact (verified 2026-12-21 at base 7d8fcd32, not caused by this run):** `services/proxy-local/prod/Chart.lock` on main pins external-dns 1.23.0 while `Chart.yaml` pins 1.24.0 — the lock is stale, so `helm dependency build` fails on that umbrella from a fresh checkout. This run's Commands/chunks carry the update+restore workaround; regenerating that lock is renovate/owner hygiene, out of AD-438's scope (worth a line on the follow-up card if the owner opens one anyway).
- The owner batched round of 2026-12-21 ANSWERED Q1/Q2 both INCLUDE — the five ADD lines are confirmed scope, not best guesses; the test suite pins the final approved set (t2/t3/t4 enumerate it). The one still-conditional line: any extra event-og route rides dev's source verification at the pinned 4.18.0 (RESEARCH [11]) — it was not separately approved, so shipping the approved five without it is always correct.

## Open questions
**All three RESOLVED by the owner batched round, 2026-12-21 — no open input remains.** Kept here as the answer ledger for readers; decisions also in DECISIONS.md, machine state in STATE.json.

- **Q1 (card CONSIDER / RESEARCH Q1(b)).** Include `/api/og-image-poll` in the bypass set? — **RESOLVED: INCLUDE** (owner answer 2026-12-21). C01 carries the line as confirmed scope.
- **Q2 (card CONSIDER / RESEARCH Q1(b) `/api/event/` row).** Include `/api/event/` (public ICS / add-to-calendar)? — **RESOLVED: INCLUDE** (owner answer 2026-12-21). C01 carries the line as confirmed scope; any additional event-og route is NOT approved by this answer and stays gated on dev source-verification at the pinned 4.18.0 (RESEARCH [11]) — shipping without it is correct.
- **Q3 (RESEARCH Q3 + [10]; EXPLORE.md §5).** Exact `TRUSTED_PROXIES` value? — **RESOLVED BY DESCOPING C02** (owner answer 2026-12-21, verbatim: "Skip C02 env for now" — set it later once the live one-login IP read proves what guests actually appear as). The deferred env work + the RESEARCH O-1 IP-fidelity verification ride a follow-up board card (Inbox, parent AD-438); nothing on this run.
