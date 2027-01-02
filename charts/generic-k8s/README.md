generic-k8s — the definition chart (AD-538)

Dep-less sibling compiler for the four vocabularies the card named: gateway,
pvc, eso_provider, local — plus the centralized homepage annotation library.
It renders ONLY what the repo bans keep outside app-template (static-named
claims + SeaweedFS PV pairs, leg-list ExternalSecrets + thin SecretStores,
Ingress/IngressRoute legs, annotation helpers). Everything workload-shaped
stays in each chart's own app-template: block. Empty default maps mean a bare
render emits zero objects; values.schema.json rejects shorthand mistakes and
unknown keys at lint time.

The vocabulary (values.yaml)

- role: cluster | proxy-local | proxy-remote — gates the SSO enum, the DNS
  posture and the host shape (RESEARCH R2 §E matrix).
- domain / clusterName / subDomain: host facts INSIDE this subtree. The appset
  injects its parameters at the parent chart root, which a subchart cannot see
  (AD-538 ruling 1) — every seat fills them via its custom-values block.
- local: accounted flag; no v1 template branches on it.
- emitHubObjects: default-off double-render guard. proxy-local legs compose
  the middleware-chain ANNOTATION strings only when true; the Middleware
  objects themselves stay hub-owned.
- gateway.<name>: {type: ingress|gateway, clusterBase, serviceNameHost, paths,
  port, targetService, sso, middlewares, externalDns, ingressRoute: {enabled,
  priority, middlewares}, annotations}. type: gateway is vocabulary-only in v1
  (schema-accepted, refuses loudly at render — dormant per owner Q2). SSO enum
  by role: cluster none|app-oidc; proxy-local hub-default|redirect|none|
  ip-wall|app-oidc; proxy-remote inherited. The LAN route's middleware list is
  fed by the same PUBLIC chain helper, so under proxy-local+emitHubObjects the
  redirect/ip-wall arms name allowListRemote where the live hub LAN mirror
  uses allowList (proxy-ingress-local.yaml:57-60) — dormant for every v1 seat
  (both arms double-gated); wire the LAN chain against allowList when a real
  consumer lands rather than inheriting the deviation.
- pvc.<name>: {type: default|shared, enabled, size, accessMode, mountPath,
  storageClass, keep, shared: {collection, replication, diskType, path}}. The
  rendered name is the literal leg key (static-name idiom) so consumers mount
  it through app-template.persistence.<x>.existingClaim — never this chart
  rendering a workload.
- eso: {provider: bitwarden, target, items, legs, store}. legs maps the
  LITERAL env name (HOMEPAGE_VAR_*) to {itemKey, store, property}; items maps
  itemKey to the Bitwarden UUID (custom-values fills it). A leg whose item is
  missing or still the OVERRIDE_VIA_CUSTOM_VALUES sentinel renders NO entry —
  the hub stays Ready before the mints land. Thin-store limitation: the
  store.create leg renders exactly ONE SecretStore with the bitwarden-LOGIN
  jsonPath fixed — keep store.name as bitwarden-login. uri/fields legs on a
  seat that sets store.create true reference stores the leg does not create
  (the fleet's five stores live in default only), so the pilot stays in
  default with create false; a real out-of-default seat is that seat's later
  problem per owner Q17.
- homepage.<gateway-leg-name>: the annotation inputs with the exact homepage*
  key semantics of the three live emitters (EXPLORE D.4); gk.homepage.
  annotations composes the gethomepage.dev/* map, per-key truthiness, widget
  headers/extra fans included. href is REQUIRED for IngressRoute discovery.
- hub.middlewares: the four chain names (entrypoint, userAuth, allowList,
  allowListRemote) used only under emitHubObjects.

Consumer stanza (file:// sibling dep — AD-538 ruling 1)

charts/<service>/Chart.yaml dependencies gain, beside app-template:

  - name: generic-k8s
    version: ">=2026.12.1"
    repository: file://../generic-k8s

The version is a floor-range, never exact: this chart bumps on its own
calendar ledger and the build lane's credit leg resolves against the moved
tip, so an exact consumer pin breaks at the first bump here (AD-538).

then helm dependency update charts/<service> (the vendored tgz stays
gitignored; ArgoCD builds children from the repo checkout, so the relative dep
resolves at manifest generation). In that chart's values.yaml the definition
block lives under the subchart key, e.g. generic-k8s.gateway.start with type
ingress, clusterBase true, targetService homepage, port 3000, and its
ingressRoute enabled. The root schema admits the `global` map because Helm
injects it into every subchart's values (a seat's app-template `global.*`
lands here too); the chart's own templates never read it — everything else
at the root stays fail-loud-rejected.

custom-values per-app block (what a seat overrides)

custom-values/<category>/prod-values.yaml carries the app block; under its
generic-k8s: key the seat sets domain, clusterName (and subDomain when it
differs), fills eso.items with real Bitwarden UUIDs, and flips the legs it
wants. The seat keeps its own OVERRIDE_VIA_CUSTOM_VALUES sentinels in the
parent chart's generic-k8s.eso.items defaults; the appset valuesObject merge
fills the UUIDs 1:1 (the placeholder law every consuming category must
satisfy). Same block shape as the gpu `langflow` existingClaim re-point
(services/gpu/prod/values.yaml:1579-1583):

  homepage:
    generic-k8s:
      domain: spencerslab.com
      clusterName: gpu
      pvc:
        config:
          # authors a fresh leg, so `size` is schema-required and the
          # leg renders only with `enabled` true (the templates skip an
          # un-enabled leg); a seat that only FLIPS fields of a
          # consumer-shipped default leg may omit what the default
          # already carries (map deep-merge)
          type: shared
          enabled: true
          size: 5Gi
          shared:
            collection: documents
            replication: "003"
            path: /buckets/documents/homepage
      eso:
        items:
          paperless-homepage: 0f8504eb-0000-4000-8000-000000000000

ESO alternative after the 5.5.2 floor

Consumers with simple needs may use app-template's native externalSecrets: key
instead of this roster (available since 5.2.0, floor landed in C01): same
objects, schema-validated. The roster leg stays generic-k8s's own template
because native data: is a LIST — replace-wholesale, no per-leg disable — while
the ticket needs the sentinel-guarded MAP (plan rulings 2/6).

Probe

chunks/c02-reference-values.yaml in the ticket folder renders every leg class
(clusterBase Ingress, LAN IngressRoute, default PVC, shared PV+PVC, guarded
widget-keys ES, thin SecretStore) with exact names; validations run against it.
