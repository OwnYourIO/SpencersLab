## Goal

Deploy Homepage on proxy-local via the M0NsTeRRR OCI chart (chart `5.13.0`, `appVersion: v2.11.0`) through a versioned `charts:` entry, with hub-side ExternalSecret/ConfigMap templates supplying the config and OIDC secrets the chart does not, reachable through the hub ingress as `homepage.<domain>` (direct, resident) with `start.<domain>` as a hub alias fronting `homepage`, and make proxied services discoverable by it through `gethomepage.dev/*` annotations emitted on the hub Ingresses that a proxy-local Homepage can actually see. The result is a generic, annotation-driven baseline (no custom `widgets.yaml`/`settings.yaml` content) that a later rollout can copy per cluster.

This is the run's **Initial Deployment** PR. It opens the run's first PR so the work can proceed on the ticket branch; it is not a finished feature, and the merge stays human-owned.

## What is approved / planned

The plan was approved after a batched owner round on 2026-12-28 (Q1–Q13 all answered; `DECISIONS.md` D14–D20, `QUESTIONS.md` all `resolved`). Four chunks, in wave order:

- **C01 — M0 OCI chart wiring** (wave 1, independent): hub-side secret/config/env templates plus the `homepage:` values block for the external chart. The five config files (`settings.yaml`, `kubernetes.yaml`, `services.yaml`, `bookmarks.yaml`, `widgets.yaml`) are delivered as read-only `subPath` file mounts over the chart's hardcoded `emptyDir` `/app/config` base (D16); the chart's `rbac.enabled` read-only ClusterRole/ClusterRoleBinding set is enabled explicitly and render-verified (D17). The image tag is left empty so the Deployment template defaults it to `Chart.AppVersion` and the image follows the chart `version:` pin; Renovate tracks the chart via the key-as-chart-name regex manager.
- **C02 — Homepage annotation emitter growth** (wave 1, independent): grow the hub `proxy-ingress.yaml` emitter and the existing gpu/grow `generic-ingress.yaml` emitters to the full grounded D6 schema (core keys plus `href`, `app`, `siteMonitor`, `ping`, `statusStyle`, `external`, and grounded `widget.*` passthrough), gated on `dashboardProvider: homepage` with `enabled: "true"`.
- **C03 — Wire Homepage into proxy-local** (wave 2, depends on C01, C02): the versioned `charts:` entry in `services/proxy-local/prod/values.yaml` (`version: 5.13.0`, `repository: oci://ghcr.io/m0nsterrr/helm-charts`, `namespace: default`, `ServerSideApply: "false"`), the `homepage` (port 80, backend `proxy-local-homepage:80`) and `start` (`target: homepage`) `proxy.subdomains` hosts, proxy-remote edge entries for both hosts, and the top-level `bitwardenIds.homepage` / `homepage-sso` sentinels with their `custom-values/proxy-local/prod-values.yaml` entries.
- **C04 — Populate the full D6 `homepage*` schema** (wave 3, depends on C02, C03): verification-first population for proxied services (including widgets only where an upstream widget and its parameters are grounded; `widget.fields` / `widget.options` scalar encoding is verified first and omitted and listed if it cannot be grounded), keeping the documented exclusions (identity infra, API-only hosts, `start`, `homepage` itself, cluster dashboards), and verifying the single-dashboard auth baseline (hub `userAuth` + app OIDC, no `ssoRedirectPath`).

Baseline shape, decided in the plan: one Homepage instance, one dashboard, hub `userAuth` plus app OIDC under one Keycloak SSO session (Homepage never returns 403, so the `ssoRedirectPath` 403-bounce cannot fire, and `keycloakopenid` v0.1.40 has no group/role check — an admin/user split is a deferred follow-up needing an owner-named admin host and a downstream enforcement mechanism). Resident LAN handling is accepted as-is (the `<name>-service:443` ExternalName hairpin, D18/Q10); validation asserts LAN IngressRoute existence/host only and claims no LAN correctness.

## What is NOT yet implemented

Chunks C01–C04 are all `pending` in `STATE.json`. **No chunk code has landed on this branch yet.** This PR carries only the coord-approved plan folder (commit `a8d8951b6`, "AD-521 feat: approve Homepage plan") plus this PR-body commit. In particular:

- No `revision:` edit was made — deliberately. This is a versioned external OCI entry, and `charts/base/templates/appset-charts.yaml` uses `version` (not `revision`) as the chart source `targetRevision` for versioned entries. A `revision:` edit does not apply here (plan Initial Deployment section; `DECISIONS.md` D15).
- No values file was edited, and no `charts/homepage` chart was created. C03 creates the `charts:` entry; the `proxy-local-homepage` Application only syncs after the human merge, when the hub umbrella and `valuesObject` render from `main`.
- No hub emitter, host, proxy-remote, or `homepage:` values changes exist yet; those land in C01–C04 on this branch.

The run proceeds on the ticket branch without waiting for the human merge; questions ride this PR, and the merge is reported at close-out, never gated.

## Owner legs

- **Keycloak Homepage OIDC client** — owner manual leg, no GitOps path exists. Confidential, standard flow on, PKCE S256, direct/implicit off, redirect URIs exact for both hosts (`https://<host>/api/auth/callback/homepage-oidc`), modelled on the existing browser clients (`traefik`, `grafana`); the client secret lands in the `homepage-sso` Bitwarden login item. Documented exactly in C03/C04.
- **Live `traefik` Keycloak client redirect-URI set** — the hub `userAuth` middleware uses the request URL as `redirect_uri`, so the live set must allow `homepage.<domain>` and `start.<domain>` for hub `userAuth`. Unverified at planning (Q9); the owner leg above covers it.

## Lineage

- Card: AD-521 (`ad-521-feat-homepage-proxy-local`, `card=6mXpRYzXAciHSeQAe`). `cardLink` read via `pipeline_reconcile_state` returned `null` (board `baseUrl` unconfigured), so no card URL is minted here.
- Coord session: https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d45c67275ffeVFhG1zUe7OJmEA

wekan-card: AD-521 · ad-521-feat-homepage-proxy-local · card=6mXpRYzXAciHSeQAe

## Open questions

None — plan Q1–Q13 all resolved by the user on 2026-12-28 (batched round; `DECISIONS.md` D14–D20, `QUESTIONS.md` all `resolved`).

## Friction

- [ ] `services/proxy-local/prod/Chart.lock` is stale vs `Chart.yaml` on main (external-dns 1.23.0 vs 1.24.0) — a fresh checkout cannot `helm dependency build` the umbrella — resolution used: `helm dependency update` to fetch the gitignored `charts/` tarballs, then immediately `git restore` the lock; the regenerated lock is never committed (status: open)
- [ ] Resident `proxy.subdomains` entries render a stray `<name>-service` ExternalName and a LAN IngressRoute hardcoding `<name>-service:443`, ignoring `service`/`port`/`namespace` — resolution used: accepted as-is by owner ruling Q10 (DECISIONS D18); leave the hairpin, validation claims no LAN correctness, generic fix is a follow-up (status: accepted 2026-12-28)
- [ ] No official Homepage Helm chart exists, and the only current third-party chart (M0NsTeRRR, OCI, personal-use) ships `emptyDir` config and no persistence — resolution used: M0 OCI chart chosen by owner Q4 (DECISIONS D14); config handled by `subPath` overlays over the chart's `emptyDir` base (D16), RBAC by the chart's `rbac.enabled` (D17) (status: resolved 2026-12-28)
- [ ] M0 OCI chart render needs GHCR access (`helm template`/`helm pull oci://ghcr.io/m0nsterrr/helm-charts/homepage --version 5.13.0`) — a sandbox without registry access cannot prove the C01 OCI leg — resolution used: C01 falls back to `helm pull` into `/tmp/opencode/` and templates the local tarball; a failed OCI fetch is recorded as friction, never as a pass (status: open)
- [ ] `RUN SUPERSEDED` guard fired on the first plan-file write of the rework round — resolution used: single sanctioned "may I continue anyway?" question, answered yes; session re-claimed the card via `pipeline_claim` (fresh setId recorded in `STATE.json`) (status: fixed)
- [ ] Classless Ingresses rely on the Traefik Helm chart's upstream `isDefaultClass: true` default, which repo values omit — resolution used: verify by rendering `charts/traefik` that the `IngressClass` carries `is-default-class: "true"`; the hub/generic templates need no `ingressClassName` change either way (status: open)
