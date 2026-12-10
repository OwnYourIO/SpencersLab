# 2026-12-10-bug-proxy-local-argocd-api-oidc-bypass

## Goal

Make the proxy-local ArgoCD route usable with bearer-token API calls.
The sync fan-out (`scripts/argocd-fanout.py`, cf-139 R7) dials
`https://cluster.proxy-local.spencerslab.com/api/v1/applications[/<name>/sync]`
with an ArgoCD local-account bearer token; the hub's `oidc-keycloak`
middleware (`charts/traefik/templates/middleware-oidc-keycloak.yaml`,
keycloakopenid plugin, `UseAuthHeader: "false"`, `TokenCookieName:
AUTH_TOKEN`) consults only the session cookie and 307-redirects every
bearer call to Keycloak before it reaches argocd-server — the ruled
`target=proxy-local result=failed` / `applications list HTTP 307` row in
the fan-out runbook §5a.

## Design history

- Revision 1 (this ticket's first push): an `apiPaths` values key + a new
  higher-priority `/api` exemption IngressRoute (`proxy-ingress-api.yaml`)
  — OIDC kept on the UI paths, shed only on the API prefix.
- **OWNER RULING 2026-12-10 supersedes revision 1: REJECT the added
  higher-priority /api router and the apiPaths mechanism; remove the OIDC
  middleware from the `cluster` subdomain's ingress completely — one
  router, all paths, no userAuth — structural parity with proxy-remote,
  whose cluster ingress carries no OIDC concept at all.** Accepted
  consequence, owner-accepted: the human UI at `cluster.proxy-local` logs
  in through ArgoCD's own auth (Keycloak via ArgoCD's `oidc.config`)
  instead of the hub cookie wall; the fan-out and any API/CLI client
  converge on the identical posture the other clusters already have.
  Revision 1's template file was deleted before merge; the landed change
  is data-only.

## Change (data-only, one file)

`services/proxy-local/prod/values.yaml` — the `proxy.subdomains.cluster`
entry gains the established skip-userAuth pair, crowdsec-only, exactly as
written on `git`/`forgejo`/`forms`/`paste`:

```yaml
      middlewares: "kube-system-crowdsec@kubernetescrd"
      ingressRoute:
        middlewares:
          - "kube-system-crowdsec@kubernetescrd"
```

No template change: `proxy-ingress.yaml`'s existing
`{{- if $config.middlewares }}` branch uses the explicit list verbatim
(overrides the entrypoint+userAuth default on the catch-all Ingress), and
`proxy-ingress-local.yaml`'s `ingressRoute.middlewares` dig branch does
the same for the LAN IngressRoute — the template already expresses the
exemption data-side.

## Why this pattern is the established one

- `git`, `forgejo`, `forms`, `paste`, `help`, `login`, `scifi-farm` all
  skip `userAuth` this way; the comment on `git` states the same trust
  model (self-authenticating app, hub forward-auth breaks API clients).
- Structural parity with the fleet: proxy-remote's `proxy-ingress.yaml`
  defaults its whole slice to the entrypoint chain (geoblock + https
  redirect, no userAuth concept); per-cluster `generic-ingress.yaml`
  renders no middleware unless the entry sets one. The hub's `cluster`
  host was the lone OIDC-fronted ArgoCD route; it now matches.

## Safety proof (OIDC removal delegates auth, it does not remove it)

- ArgoCD enforces its own auth on every API call: "You'll need to
  authorize your API requests using a bearer token"
  (https://argo-cd.readthedocs.io/en/stable/developer-guide/api-docs);
  tokens are "signed & issued by the Argo CD API server itself"
  (https://argo-cd.readthedocs.io/en/stable/operator-manual/security).
  Unauthenticated `/api/v1/applications` answers
  `401 {"error":"no session information","code":16}` — verified live on
  `cluster.proxy-remote.spencerslab.com` and `cluster.gpu.spencerslab.com`
  (2026-12-10 probes; proxy-local answered 307 — the bug being fixed).
- Auth now delegates entirely to ArgoCD RBAC, which the fan-out token is
  subject to: `mcp-bot` is an `apiKey`-only local account (cannot log in
  interactively) under `policy.default: ""` (deny-by-default), get/sync-
  only (`charts/base/values.yaml` `argo-cd.configs`).
- The host stays mesh-scoped: clusterBase entries carry no external-dns
  target annotation (proxying.md: cluster-scoped hosts are mesh-only).
- UI posture (owner-accepted change): unauthenticated browsers reach the
  argocd-server UI directly and authenticate through ArgoCD's own
  Keycloak SSO (`argo-cd.configs.cm.oidc.config`) or local accounts —
  the same chain every other cluster's ArgoCD UI already runs.
- Crowdsec stays on the route (entrypoint middleware kept).

## proxy-remote verdict

NOT broken and NOT touched: `services/proxy-remote/prod/templates/proxy-ingress.yaml`
defaults its router to `proxy.middlewares.entrypoint` (geoblock +
redirect-to-https) with no OIDC anywhere in the slice — which is why its
fan-out row is `ok` (live 401 proves it). This PR's diff touches only
`services/proxy-local/prod/values.yaml` (+ this plan); proxy-remote and
all shared charts are byte-identical.

## Commands

- `helm lint services/proxy-local/prod` — pass (pre-existing
  sentinel-name warnings only).
- `helm template proxy-local services/proxy-local/prod -f <values>
  --set domain=spencerslab.com --set clusterName=proxy-local --set
  authRealm=SpencersLab` — cluster host: exactly one router object,
  middlewares `kube-system-crowdsec@kubernetescrd` only, no
  `oidc-keycloak`, no second router; spot-checked `documents` and
  `traefik` (cluster) entries keep `userAuth`; every other object
  byte-identical to the origin/main render (modulo the values-dump
  ConfigMap and proven map-order noise).
- `bash tests/argocd-fanout/behavior.sh` 15/15;
  `bash tests/argocd-fanout/disposal.sh` 7/7;
  `bash tests/notes/argocd-fanout-runbook.sh` green on the clean tree;
  `tests/services/{ai-router-trio,infra-forgejo,llama-cutover}.sh` green;
  pre-existing reds (actual-budget-wuulf-mcp 116/5, ai-router-contract
  c3, media-slskd-conflict t3, renovate kubernetes-mcp-version-floor k2)
  identical to the origin/main baseline.
- `npx aislop ci --changes` — clean; values parse with pyyaml, rendered
  docs parse with pyyaml.
- Follow-up (owner, post-merge): re-truth the runbook §5a/§6
  "expected failed (ruled)" proxy-local rows (+ `tests/notes/
  argocd-fanout-runbook.sh` re-pin) once the fan flips failed→ok.
