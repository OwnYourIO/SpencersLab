## Summary

Board run **AD-438** (`agent-board-coord`, `-pr` lane): Rallly external guests on `polls.spencerslab.com` bounce in a 307→Keycloak loop ("cookies blocked") because the hub `polls` bypass set misses the guest-session paths. C01 completes `proxy.subdomains.polls.ssoAllowedPaths` in `services/proxy-local/prod/values.yaml`: **5 owner-approved ADDs** (`/api/better-auth/get-session`, `/api/asset-load`, `/api/storage/`, `/api/og-image-poll`, `/api/event/` — the last two INCLUDE per the 2026-12-21 batched round), **7 KEEPs**, **1 DELETE** (`/api/trpc/polls.participants.add` — dead router on the pinned `lukevella/rallly:4.18.0`), and the hard invariant: **never widen to the bare `/api/better-auth/` prefix** (admin()/credential/email-OTP live behind it).

One list edit feeds both sides (no normalization, entries land byte-for-byte): the public `polls-sso-ingress` crowdsec-only Prefix routes at router priority 15 (beating the priority-10 SSO chain) and the LAN `polls-local-sso-ingress` `PathPrefix()` matchers at priority 150.

C02 (`TRUSTED_PROXIES` on `charts/rallly`) was **DESCOPED by the owner 2026-12-21** — it rides a follow-up board card with the one-external-login IP-fidelity read. No chart change belongs on this branch.

This PR is opened by the test-writing session (AD-296 C10/Q10 first-PR duty): it carries the validation suite `tests/ad-438-bug-rallly-guest-session-bypass/surface.sh` (legs t2,t3,t4,t6,t7; t1/t5 retired with the C02 descope, ids reserved) plus the ticket-folder artifacts. The values fix lands in the C01 dev commits on this branch.

## Validation + expected-red adjudication

Run from repo root: `export PATH="$HOME/.local/bin:$PATH"` then `bash tests/ad-438-bug-rallly-guest-session-bypass/surface.sh` (per-leg subsets supported). Umbrella render: `helm dependency update services/proxy-local/prod` + immediate `git restore services/proxy-local/prod/Chart.lock` when the gitignored tarballs are absent, then `helm template proxy-local services/proxy-local/prod --set domain=spencerslab.com --set clusterName=proxy-local` and awk-slice `polls-sso-ingress` / `polls-local-sso-ingress`.

| leg | AC | state at PR opening | verdict |
|---|---|---|---|
| t2 | AC1/AC2 values grep of the final list | **RED** — `/api/better-auth/get-session` missing from entries | expected-red: the ADDs/DELETE are not landed; dev satisfies them in C01 |
| t3 | AC3 rendered `polls-sso-ingress` Prefix routes | **RED** — no verbatim `- path: /api/better-auth/get-session` Prefix route | expected-red: same reason; crowdsec-only + priority 15 + Exact-callback guard arms pass at base |
| t4 | AC4 LAN `PathPrefix()` matchers @150 | **RED** — LAN twin misses the get-session matcher | expected-red: same reason (LAN bypasses render in `polls-local-sso-ingress`, the SSO host's twin document) |
| t6 | AC5 scoped-diff guard | **GREEN** | must stay green — any repo file outside `values.yaml` + the suite (esp. `charts/rallly/**`) reddens review |
| t7 | AC2 never-widen guard | **GREEN** | holds at base and after — bare `/api/better-auth/` forbidden, better-auth entries stay within get-session + `sign-in/anonymous` |

**No missing-red:** every red leg was proven green-satisfiable before dev — the whole render-assert set passes against a simulated final list rendered with `helm template -f` (12 Prefix routes, 13 LAN priority-150 routes, tRPC gone; fails=0), so each turns green exactly when C01 lands.

## Acceptance notes (owner hand-off)

- **Post-merge, owner/human (not agent-runnable, not a gate on this run):** open an invite link from a phone on cellular → vote end-to-end; hub access log shows zero 307s on `/api/better-auth/*`; LAN flows unchanged.
- The one-external-login **IP-fidelity read** (RESEARCH O-1) rides the follow-up card with the deferred `TRUSTED_PROXIES` work (card `PM43v8gf9zz2tuMxz`, Inbox, parent AD-438).
- ArgoCD applies the hub change after merge — no cluster commands from this lane.

## Open questions

- [x] Q1: Include `/api/og-image-poll` in the bypass set (chat-link previews)? — owner answer 2026-12-21: **INCLUDE**
  - [x] include
  - [ ] exclude
- [x] Q2: Include `/api/event/` (public ICS / add-to-calendar)? — owner answer 2026-12-21: **INCLUDE** (event-og route stays unapproved/source-gate)
  - [x] include
  - [ ] exclude
- [x] Q3: Exact `TRUSTED_PROXIES` value for C02? — owner answer 2026-12-21: **skip** — "set it later once the live one-login IP read proves what guests actually appear as"; C02 descoped, follow-up card carries it
  - [ ] `10.42.0.0/16`
  - [ ] owner-supplied list
  - [x] skip (defer with C02 to the follow-up card)
- [x] Q4: Plan approval at the Planning stop — owner answer 2026-12-21: **APPROVE — proceed**
  - [x] approve — proceed
  - [ ] revise

## Friction

- [ ] `services/proxy-local/prod/Chart.lock` on main is stale vs its `Chart.yaml` (external-dns 1.23.0 vs 1.24.0), so `helm dependency build` fails from a fresh checkout — resolution used: every render leg fetches via `helm dependency update` + immediate `git restore` of the lock; regeneration is pre-existing owner/renovate hygiene, deliberately out of AD-438's scope

---

wekan-card: AD-438 · ad-438-bug-rallly-guest-session-bypass · card=oZz4bsD6BxcfESdmg

Lineage: card `AD-438` (slug `ad-438-bug-rallly-guest-session-bypass`, `card=oZz4bsD6BxcfESdmg`) · coord session: [agent-board-coord AD-438 run](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d6475a668ffe9PsOfPuRdWBSmA)
