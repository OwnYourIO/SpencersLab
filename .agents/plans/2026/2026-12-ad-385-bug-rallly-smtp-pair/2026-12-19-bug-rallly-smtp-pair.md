# PLAN: rallly — clear the SMTP_USER/SMTP_PWD pair-validator startup failure
feature: 2026/2026-12-ad-385-bug-rallly-smtp-pair
card: `CARD.yaml` — see ticket folder (board run AD-385); coordinator-written at kickoff.

## Goal
Rallly (home cluster, ns `default`) never serves despite Ready 1/1 because image
4.18.0's startup env validation rejects a half-configured SMTP pair — the chart's
ExternalSecret sets `SMTP_USER` while `SMTP_PWD` stays commented out
("SMTP_USER and SMTP_PWD must be set together"). Fix the chart to the
unauthenticated posture the card offers as the lab-simplest option: comment out
`SMTP_USER`, keeping `SMTP_HOST`/`SMTP_PORT` pointed at the internal
`smtp-relay-mail`, so "neither" satisfies the validator and the process starts.
The earlier Prisma P3009 crash-loop phase is RESOLVED (card comment 2026-12-19)
and is out of scope.

## Out of scope
- The Prisma migration P3009 backlog fix (resolved per the card comment; nothing
  to do).
- Option 2 — authenticated SMTP (`SMTP_PWD` via ExternalSecret + Bitwarden).
  Carried as open question Q2; if the owner picks it, this plan gets a replan
  leg (new data entry wiring + owner-minted Bitwarden password — the plan never
  assumes a secret exists).
- `charts/rallly/Chart.yaml` version/appVersion bumps — Renovate-owned; the
  pre-existing `appVersion: v4.5.14` vs image tag `4.18.0` drift is noted, not
  touched (no hand bumps, repo hard rule).
- Cluster-side verification (pod Ready with zero restarts, polls page serving) —
  the human/Deployment stage leg; repo-side work ends at green validations.

## Commands
- deps (once per worktree, before renders): `helm dependency build charts/rallly`
  (the app-template tarball is not vendored; the download is gitignored)
- lint: `export PATH=$HOME/.local/bin:$PATH && helm lint charts/rallly`
- template: `helm template rallly charts/rallly`
- gate (C02): `npx aislop@latest ci --changes`
- test: `bash tests/ad-385-bug-rallly-smtp-pair/surface.sh` (agent-test writes it)

Baseline verified 2026-12-19 on branch `ad-385-bug-rallly-smtp-pair`: lint passes,
template renders; the rendered ExternalSecret currently carries
`SMTP_USER: "lab@OVERRIDE_VIA_APPSET"` (the domain sentinel leaking into the SMTP
user — a pre-existing quirk this fix removes along with the line).

## Chunks
| id  | title                                             | size | wave | depends_on | why the dependency |
|-----|---------------------------------------------------|------|------|------------|--------------------|
| C01 | Unauthenticated SMTP posture — comment out SMTP_USER | S | 1 | [] | single-file chart edit; no interface consumers |
| C02 | aislop secret-template exclusion — reconcile the quality gate with the ExternalSecret pattern (owner-ruled Q3) | S | 2 | [C01] | C01 put secret-rallly.yaml into the PR scan scope, exposing the gate conflict |

## Wave order
1. C01 (unauthenticated SMTP posture — the chart edit)
2. C02 (aislop secret-template exclusion — depends on C01: C01 put secret-rallly.yaml into the PR scan scope, exposing the gate conflict)

## Risks / assumptions
- The plan is built on option 1 (best guess, Q2). Option 2 is additive and would
  replan, not invalidate structure: a new `data:` entry sourcing `SMTP_PWD` from
  a Bitwarden item plus uncommenting the target line.
- Unauthenticated SMTP against `smtp-relay-mail` is the card's stated lab posture;
  the relay performs any downstream auth itself. If email turns out to need
  auth, that is a follow-up card, not a blocker here.
- No `services/` or `custom-values/` changes: no new secret, no trio work.
- `-pr` run: agent-test commits/pushes its test commits and opens the run's first
  PR after plan approval; validations stay chart-scoped as recorded above.

## Open questions
Rounds closed 2026-12-19 — all entries answered, none outstanding.

- **Q1 (coord intake).** Card Type confirmation — the Type checklist is unchecked;
  slug best-guess is `bug`. Recommended/best-guess taken: `bug` — impact: folder
  and plan-file naming only; no plan content changes. **Answered (not
  explicitly selected in the round):** the best guess `bug` stands; no surface
  renames (frozen-history law).
- **Q2 (coord intake).** Which SMTP fix option? (1) unauthenticated — comment out
  `SMTP_USER`, chart-only; (2) authenticated — add `SMTP_PWD` via
  ExternalSecret+Bitwarden (new data entry; owner must mint the Bitwarden
  password first). Recommended/best-guess taken: option 1 — impact: option 2
  triggers a replan of C01 (new `data:`/`remoteRef` wiring + an owner-owned
  Bitwarden entry); option 1 keeps C01 as written. **Answered: option 1** —
  owner's selection in the batched round; C01 stands as drafted, no
  ExternalSecret/Bitwarden wiring.
- **Q3 (review-full round 2 / owner ruling).** C01 puts `secret-rallly.yaml`
  into the PR's aislop scan scope, and the quality gate conflicts with the
  ExternalSecret pattern. **Answered (owner ruling):** adapt now via the managed
  mechanism — a config-level exclude glob `charts/*/templates/secret-*.yaml`
  applied in `.aislop/config.yml`; the security engine stays untouched.
  Alternatives rejected: per-rule kill, inline suppression, baseline. Lands as
  chunk C02.