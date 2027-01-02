# generic-k8s — the definition chart (SpencersLab)

Repo pattern reference for `charts/generic-k8s`: the dep-less sibling
compiler for the four object vocabularies the fleet repeats — gateway,
pvc, eso (ExternalSecret leg rosters + thin SecretStores), and the
centralized homepage annotation library (AD-538). The chart-root
`charts/generic-k8s/README.md` is the chart-level vocabulary doc; this
file is the WORKFLOW reference: when to reach for the chart, how a
consumer wires it, and which laws its shapes encode. Grounding lives
in the AD-538 ticket folder: `EXPLORE.md` scouts A–D and `RESEARCH.md`
R2 §E (SSO matrix), R4 §A/§B (capability audit and composition ruling).

## Composition ruling: dep-less sibling

generic-k8s is NOT a wrapper, NOT a loader, and carries ZERO
dependencies (`charts/generic-k8s/Chart.yaml:12-15`): a nested
app-template sibling is a measured crash and re-introduces the
version-skew hazard (R4 §B), and the parent-side loader hybrid is
forbidden repo-wide (ANTI-HYBRID, `SKILL.md` Known gotchas). It
renders ONLY the object classes the repo bans keep outside the
workload library — static-named claims + the SeaweedFS PV+PVC pair,
leg-list ExternalSecrets, Ingress/IngressRoute legs, thin
SecretStores, annotation helpers. Workload/services/configMaps stay
in each chart's own `app-template:` block (R4 §A borrow matrix).
Consumers add it as a sibling dep beside their app-template stanza.

Every object roster is a MAP keyed by its identifier — Helm
deep-merges maps and replaces lists, so a seat EXTENDS or re-points a
single leg instead of overwriting the set (R4 §1b;
`charts/generic-k8s/values.yaml:1-4`). All defaults are empty: a bare
render emits zero objects (`values.yaml` empty maps + per-file range
gates), which is what lets the chart sit under charts that define
nothing.

## The vocabulary (root keys)

- `role: cluster | proxy-local | proxy-remote` — gates the SSO enum,
  the DNS posture and the host shape (§Role switches).
- `domain` / `clusterName` / `subDomain` — host facts INSIDE this
  subtree. The appset injects its helm parameters at the PARENT chart
  root and a subchart cannot see them (AD-538 ruling 1), so every
  seat fills these via its custom-values app block. An empty
  `domain` with an enabled leg fails loud rather than rendering a
  half-host (`templates/ingress.yaml:12`).
- `local` — accounted flag (proxied service lives in this cluster);
  no v1 template branches on it.
- `gateway: {<name>: {type, clusterBase, serviceNameHost, paths, port,
  targetService, sso, middlewares, externalDns, ingressRoute,
  annotations}}` — `templates/ingress.yaml` +
  `templates/ingressroute.yaml`. `type: gateway` (Gateway API) is
  schema-accepted but refuses loudly at render: dormant v1, zero
  HTTPRoute consumers repo-wide (owner Q2).
- `pvc: {<name>: {type: default|shared, enabled, size, accessMode,
  mountPath, storageClass, keep, shared: {collection, replication,
  diskType, path}}}` — `templates/pvc.yaml` (static-named claim, the
  repo's hand-written idiom) and `templates/pv-shared.yaml`
  (SeaweedFS CSI PV + `volumeName`-bound claim, `storageClassName:
  ""` — the immich recipe). Rendered names are the LITERAL leg key so
  consumers mount via app-template `persistence.<x>.existingClaim`
  (R4 §3: consume the claim, never a library render). A same-named
  `shared-storage:` entry suppresses a default leg — the base-injected
  gate of the storage law (`values.yaml:31-35`).
- `eso: {provider, target, items, legs, store}` —
  `templates/externalsecret.yaml` renders ONE ExternalSecret per
  release whose data keys are the LITERAL env names (`HOMEPAGE_VAR_*`
  class, R1 §D); `templates/secretstore.yaml` renders the optional
  thin namespaced SecretStore (owner Q17) when `store.create: true`.
  The leg guard: an `items` key absent or still at the
  `OVERRIDE_VIA_CUSTOM_VALUES` sentinel renders NO entry — unfilled
  mints stay inert instead of bricking the pod (plan ruling 6).
  Thin-store limitation: exactly ONE store, bitwarden-LOGIN jsonPath
  fixed — keep `store.name: bitwarden-login`; uri/fields legs on a
  `store.create: true` seat reference stores the leg does not create
  (the fleet's stores live in `default`) — README §eso records it.
- `homepage: {<gateway-leg>: {homepage* keys}}` — the annotation
  inputs composed by `gk.homepage.annotations`
  (`templates/_helpers.tpl:137-196`) into the 19-key
  `gethomepage.dev/*` map, byte-aligned with the three live umbrella
  emitters (EXPLORE D.4). Placeholder values pass through untouched.

## Role switches and the SSO enum

The enum records WHICH MIDDLEWARE NAMES a chain references; the
Middleware objects stay hub-owned (all six IdP plugins live in
`charts/traefik` on proxy-local — R2 §0), so a `proxy-local` leg
composes chain annotations only under the explicit `emitHubObjects`
opt-in (default off: the umbrella's live templates keep rendering
their own docs, nothing double-renders). Role×pattern authority:
RESEARCH R2 §E. Matrix shipped in `gk.sso.chain`
(`templates/_helpers.tpl:54-125`) and enum-gated in
`values.schema.json:7,80`:

| role | sso values | chain composed (names from `hub.middlewares`) |
|---|---|---|
| `cluster` | `none`, `app-oidc` | no chain — auth is app-native or absent |
| `proxy-local` | `hub-default` | under `emitHubObjects`: `entrypoint,userAuth` |
| `proxy-local` | `redirect` | `entrypoint,default-redirect-<name>@kubernetescrd,allowListRemote` |
| `proxy-local` | `ip-wall` | `entrypoint,allowListRemote` |
| `proxy-local` | `none`, `app-oidc` | `entrypoint` |
| `proxy-remote` | `inherited` | no chain — the edge runs no plugins; posture inherits from the hub hop (R2 §C) |

Off-role pairs fail loud at render naming the role; a free-string
`middlewares:` escape hatch wins over the enum but also refuses under
`proxy-local` + `emitHubObjects: false` (double-render guard).
proxy-remote renders NOTHING for the P1–P5 patterns by construction —
no plugins, no ESO operator on that cluster.

## Host law: subDomain-if-set-else-clusterName

`gk.hostBase` (`templates/_helpers.tpl:1-16`): the cluster-scoped
host base is `subDomain` when non-empty, else `clusterName` — the
same formula the umbrella clusterBase ingresses apply
(`charts/base/templates/cert-manager-wildcard-cert.yaml:24`,
`charts/hivetools/templates/generic-mcp-ingress.yaml:5-8`). The
helper tests non-emptiness rather than key presence because this
chart's values ship `subDomain: ""` explicitly. This single-sourcing
kills the home `<name>.<name>` fallback trap (leg name as base,
Scout A OQ4). Consequence for every consumer: the ingress host and
the pod-side host guard MUST derive from the same pair —
`homepage-dashboard.md` §Per-cluster seats applies it to dashboard
seats, and the seat's custom-values mirror must carry the `subDomain`
wherever the umbrella honors one (home renders
`start.home-lab.<domain>`, not `start.home.<domain>`).

TLS follows the generic-ingress law (`gk.tlsSecret`,
`templates/_helpers.tpl:37-41`): `clusterBase` legs get
`cluster-wildcard-cert` and NEVER an external-dns label; public legs
get `wildcard-cert` and the label only with `externalDns: true`.

## Consumption: the file:// sibling dep

Consumer `charts/<service>/Chart.yaml` dependencies gain, beside
app-template (charts/homepage is the live exemplar,
`charts/homepage/Chart.yaml:14-16`):

```yaml
- name: generic-k8s
  version: ">=2026.12.1"
  repository: file://../generic-k8s
```

The version is a FLOOR-RANGE (`">=<first-publish>"`), never exact: the
sibling bumps on its own calendar ledger and the build-charts credit leg
resolves dependencies against the moved remote tip, so an exact pin is
unsatisfiable from the first sibling bump on — the 2026.12.1 exact pin
died at credit when the fan moved generic-k8s to 2027.1.1 (AD-538 fan
witness, 2027-01-01). This law covers same-repo `file://` siblings only;
registry deps (app-template) keep the strict uniform pin.

then `helm dependency update charts/<service>`; the vendored tgz
stays gitignored (`.gitignore:3`) and Chart.lock is committed. The
relative path resolves at manifest generation because the Applications
carry `manifest-generate-paths: ".;.."` — ArgoCD builds children from
the repo checkout, so no published artifact is needed pre-merge
(DECISIONS 2026-12-30). Recorded fallback if the repo-server ever
refuses `file://`: pivot the stanza to the published forge-registry
`oci://` dep with a `version:` pin (one-line Chart.yaml edit, not a
redesign). The definition block lives under the subchart key
(`generic-k8s:`) in the consumer's values.yaml. Root
`additionalProperties: false` stays fail-loud, with one admitted
exception: `global` (Helm injects it into every subchart's values —
a parent without one still injects the empty map; C02 review r1
blocker, `values.schema.json`).

## custom-values per-app block (what a seat overrides)

The appset hands each child only its own app block
(`charts/base/templates/appset-charts.yaml:39`), so per-seat facts —
including everything the subchart needs — ride
`custom-values/<category>/prod-values.yaml` under the app key:

```yaml
homepage:
  generic-k8s:
    domain: spencerslab.com
    clusterName: gpu
    pvc:
      config:
        type: shared
        enabled: true        # the leg templates skip an un-enabled leg —
                             # silently rendering NOTHING
        size: 5Gi            # REQUIRED when the seat authors the leg —
                             # charts/homepage ships pvc: {}, no default
                             # leg merges here; on a consumer that DOES
                             # ship a default leg, fields override it
                             # one by one (map deep-merge)
        shared:              # collection/replication/path required;
          collection: documents   # diskType optional — absent means the
          replication: "003"      # PV attribute is simply not rendered
          path: /buckets/documents/homepage
    eso:
      items:
        paperless-homepage: <uuid>   # resolved mint -> leg renders
        # unfilled keys stay at the chart sentinel -> legs stay inert
```

Overrides merge onto the chart's default legs — a seat FLIPS fields
of an existing leg and never re-authors it; a wholly new leg must
carry its schema-required fields (e.g. `pvc.<name>.size`,
`values.schema.json`). Live shapes to copy: `custom-values/gpu`
(mirror facts, all legs inert) and `custom-values/proxy-local`
(three free-re-wire UUIDs filled under the same path). Same block
channel as the gpu `langflow` existingClaim re-point precedent.

## Sentinel / placeholder law

`OVERRIDE_VIA_CUSTOM_VALUES` in chart defaults means "a seat fills
this or the leg stays out". Three consequences the tests enforce:

1. A rendered manifest must never CONTAIN a sentinel — the guard
   drops the entry instead (`templates/externalsecret.yaml` skip
   law), so pre-mint seats render sentinel-free and Ready.
2. Every sentinel needs its consuming `custom-values/` entry 1:1
   (the AGENTS.md placeholder law; `tests/argocd-fanout/disposal.sh`
   and the `tests/ad-294` parity arm).
3. `custom-values/**` is excluded from the aislop hardcoded-secret
   scan (`.aislop/config.yml`, dated AD-385-Q3-class comment): the
   subtree carries Bitwarden item UUIDs — pointers, never secrets —
   and the real values live in the vault. The exclusion is honest by
   construction; a literal secret in a custom-values file would be a
   law violation, not something the scan catches.

## Why the ES roster stays a generic-k8s template

At the 5.5.2 floor app-template's native `externalSecrets:` key is
available (since 5.2.0) and IS the right path for simple consumers —
one Secret, static data list, schema-validated. The widget roster
stays template-side because the ticket needs a per-leg MAP whose
entries vanish while their item UUID is unfilled (guard + extend
shape, plan rulings 2/6): native `data:` is a LIST — replace-wholesale,
no per-leg disable. `rawResources` remains the escape hatch for
one-off objects native classes cannot render (Traefik CRDs, PVs,
extra SecretStores); generic-k8s itself renders plain manifests, never
`rawResources`, and recurring multi-seat vocabulary belongs here rather
than in per-chart one-offs.

## Validation workflow

- Probe: the `c02-reference-values.yaml` fixture in the AD-538 ticket
  folder exercises every leg class (clusterBase Ingress, LAN
  IngressRoute priority 100, default PVC, shared PV+PVC pair, guarded
  widget-keys ES, thin SecretStore, guard case). Bare render must
  emit zero objects; schema mistakes must fail LINT (`helm lint
  --set gateway.demo.sso=bogus`), dormant `type: gateway` must fail
  RENDER.
- Subchart-consumption regressions render through a scratch parent or
  through charts/homepage with `helm dep up` first — a top-level
  render alone misses the Helm-injected-`global` schema class
  (C02 review r1).
- Per-seat render checks extract the app block to a temp file and run
  `helm template charts/<chart> -f <temp>` with the block CONTENTS
  UNWRAPPED — a wrapped `{homepage: {...}}` file renders chart
  defaults with rc=0, silently proving nothing; assert on rendered
  content, never on the exit code (FRICTION 2026-12-31).
- aislop locally on an unpushed branch: `npx aislop ci --changes
  --base origin/main` — the default `--changes` form diffs against
  HEAD and reports zero files pre-push, gating nothing (C07 engine
  note).
