# PLAN: Generic-k8s definition chart; homepage on start.<cluster> + central proxy homepage with widgets

feature: 2026/2026-12-ad-538-feat-generic-k8s-homepage
card: `CARD.yaml` (AD-538, board run, Coord mode = PR)

REWORK 2026-12-30 (post-approval round): the plan was approved subject to the owner's batched
answers; overturned items Q1/Q4/Q6/Q11/Q16/Q17 are folded below. Chunks are RENUMBERED to the
wave-order law — the old C01..C07 map to the new C02/C04/C05/C06/C07/C03/C08 respectively (all
were pending; nothing done was touched).

## Goal

Integrate Homepage into `start.<CLUSTER>.<DOMAIN>` on every in-repo cluster category plus the
central hub dashboard at `start.<DOMAIN>`, with the full requested widget set split across a
FUN landing tab and an INFRA tab. Build the generic-k8s definition chart as the repo's dep-less
sibling compiler for the gateway/pvc/eso/homepage-annotation vocabulary so per-service
definitions live once, with chart defaults overridable per cluster through the expanded
custom-values files. Land the app-template pin bump repo-wide in the same ticket (owner ruling Q1).

Out of scope (explicit): migrating the umbrella `generic-ingress.yaml` copies onto generic-k8s
(v1 authors the vocabulary; the nine umbrella copies stay, the hub/edge proxy legs stay
umbrella-rendered); rewriting the ~100 existing hand-written ExternalSecret templates onto the
native `externalSecrets:` key (the bump lands the FLOOR; migration is a separate lane);
deploying the hub plugin stack (P1/P4) into per-cluster k3s (R2 §E — parked owner decision);
backups/personal appset inclusion (external published appsets — owner legs/follow-up cards per
Q5); Keycloak client/realm provisioning and Bitwarden mints (owner legs, runbook below); any
merge to main or push beyond the PR lane.

## Grounding (cite, never restate)

R4 §B composition verdict (dep-less sibling + borrowed app-template keys), R2 §E per-role SSO
enum, R1 §A/§B/§D (tabs = per-group `tab:` strings; widget config keys; `HOMEPAGE_VAR_*`
substitution incl. annotations — zero native secret refs), R3 §A/§E (widget→secret master
table + owner action list), EXPLORE A (9 ingress-copy shapes, clusterBase law, `<name>.<name>`
fallback trap), B (static-named PVC idiom, B.3 shared PV+PVC recipe, B.6 `shared-storage` gate
at appset-charts.yaml:35), C (shape-A ES idiom, quartet + `1h` + `Owner`, per-app-block law,
1:1 sentinel parity, C.5 store topology + thin-store warpgate precedent), D (chart state, appset
roster D.3, constraints D.6).

## Key design rulings (DECISIONS.md carries the rejected alternatives)

1. **generic-k8s is a real subchart, resolved via `repository: file://../generic-k8s`** in the
   consumer's `Chart.yaml` dependencies (verified experimentally 2026-12-30: `helm dependency
   update` fetches the sibling directory, `helm template` renders it; the vendored tgz stays
   gitignored per `.gitignore:3`). ArgoCD builds children from the repo checkout
   (`manifest-generate-paths: ".;.."`, appset-charts.yaml:47), so the relative dep resolves at
   manifest generation; fallback leg (recorded, not chosen) = oci:// forge-registry dep with a
   pinned `version:`. Cross-cluster facts arrive **inside the `generic-k8s:` subtree** (the
   subchart cannot see the appset-injected top-level `domain`/`clusterName` parameters) — the
   per-category custom-values `homepage:`-style app blocks carry
   `generic-k8s: {domain, clusterName, subDomain?}` exactly like today's gpu
   `shared-storage.knowledge` re-point precedent (EXPLORE B.4). The appset-charts dotted-parameter
   variant was ruled a base-lane follow-up; **superseded 2027-01-01 by owner ruling** ("those should
   in fact be coming from the appset/values on the cluster secret") — it lands IN the ticket as C10,
   with the C05 mirror lines kept as the transition layer until the base pins advance (C10-b).
2. **app-template pin uniformity at 5.5.2 lands in this ticket (owner ruling Q1)** — chosen
   target: **5.5.2** (upstream latest, published 2026-12-28, R4 §0; carries native
   `externalSecrets:` from 5.2.0, the loader-robustness/perf fixes of 5.3.0/5.4.0, and collapses
   the 57×5.0.1 + 6×5.4.0 split). 63 charts bump (Chart.yaml dep line + `helm dep up` lock
   regen); chart `version:` fields stay CI-minted — only the dependency PIN moves, per the
   owner-ruled exception recorded in DECISIONS. **ESO shape after the floor move:** the
   widget-keys generator STAYS generic-k8s's own template — the leg roster is a per-leg MAP
   whose entries must vanish while their item UUID is unfilled (guard shape, ruling 6), and
   app-template's native `externalSecrets:` takes LIST-shaped `data` (replace-wholesale, no
   per-leg disable) and does not own the guard; the native key is documented as the
   simple-consumer path instead. rawResources is used by this design for NOTHING generic-k8s
   emits (its templates are plain manifests) and stays the escape hatch only for what native
   classes cannot render (Traefik IngressRoute/Middleware, SeaweedFS PV, extra SecretStores).
3. **generic-k8s renders only what the bans keep outside app-template**: static-named PVCs (default
   + shared SeaweedFS PV+PVC pair), ExternalSecrets from a leg list (+ optional thin per-namespace
   SecretStore, ruling 6a), Ingress/IngressRoute objects from the gateway vocabulary, and the
   homepage annotation helpers (plain `_helpers.tpl` defines inside generic-k8s — not a
   `type: library` chart, Q3). Everything workload-shaped stays borrowed
   through each chart's existing `app-template:` block (R4 §B "WHAT TO BORROW"). Empty definition
   lists render nothing. `values.schema.json` authored so shorthand mistakes fail loud.
4. **SSO enum is role-keyed** per R2 §E (Q2/Q10 confirmed): `cluster: [none|app-oidc]`;
   `proxy-local: [hub-default|redirect|none|ip-wall|app-oidc]` (redirect carries the P2 key set);
   `proxy-remote: [inherited]` (+`paths[]`); free-string `middlewares:` stays the escape hatch.
   The enum is a CHOICE the definition records — the middleware objects stay hub-owned; the
   Gateway-API `gateway` type is a DORMANT enum value that fails loud at render (Q2).
5. **Homepage seats: per-category explicit entries, 9 new categories** (dev, gpu, gpu-ai, grow,
   home, infra, media, monitoring, proxy-backup) + existing proxy-local; **proxy-remote is
   carved out** (no ESO operator, Q9); **backups/personal are owner legs/follow-up cards** (Q5).
   The base-`charts:` auto-everywhere shape is rejected (unasked clusters + proxy-remote
   inexpressible).
6. **Widget secrets ride the R1 §D law**: ESO renders a Secret whose keys are literally
   `HOMEPAGE_VAR_*`; the existing `envFrom` feeds substitution; ConfigMaps/annotations carry
   `{{HOMEPAGE_VAR_*}}` placeholders only. One widget-keys ES per homepage instance, generated by
   generic-k8s from a leg list (`{secretKey, itemKey, store, property}`). Un-minted items ship
   GUARDED-OFF: leg renders only when its item UUID resolves (sentinel-guarded) and the widget
   card rides commented with an `# OWNER-MINT:` marker — the hub never renders an unfilled
   sentinel.
   **6a — thin per-namespace SecretStores (owner ruling Q17):** the `eso_provider: bitwarden`
   vocabulary gains an optional `store:` leg — `{create: bool, name: bitwarden-login, url:
   http://bitwarden-cli.<store-ns>.svc.cluster.local:8087, …}` rendering the
   `external-secrets.io/v1` SecretStore CR with `provider.webhook` (cited fleet prior art: `charts/external-secrets-bitwarden/templates/bitwarden-secret-store.yaml` + warpgate `secret-store-bitwarden.yaml:23-39`,
   Scout C C.5) inside the chart that needs it. The pilot (all seats in `default`,
   RBAC-pinned, D.6.1) consumes the existing stores and keeps `store.create: false` — the leg
   ships as vocabulary + probe render, unused by the pilot; bw-cli NetworkPolicy reach for a
   real out-of-`default` seat is that seat's problem when it comes (recorded).
7. **Tab split is layout, not files**: per-group `tab: Home` / `tab: Infra` strings in the
   tabs-enabled settings layout; the chart's shipped default layout is the proxy-local 8 groups
   translated (Players, Apps, Budgets, Farm, Videos, Music, Downloads → Home; Infra → Infra),
   `services.yaml: []` / `bookmarks.yaml: []` — cards populate upstream via custom-values.
8. **FUN vs INFRA placement** (R1/R3 + owner Q4/Q11/Q16 answers): landing = media/apps/budgets
   cards + jellyfin/*arr/slskd/karakeep/paperless/immich/ABS/mailcow/ntfy/yourspotify/esphome
   cards; Infra tab = cluster/argocd/traefik/prometheus/**grafana (KEPT — Q4)**/proxmox/pbs/
   mikrotik/opnsense/healthchecks cards; header info widgets (logo/datetime/search/kubernetes/
   **both weathers — Q16: keyless open-meteo default AND openweathermap live**) are tab-global
   (R1 §A constraint); kubernetes + traefik on every instance, resources skipped fleet-wide
   (container-scoped on k8s, R1 §B).
9. **Calendar (owner ruling Q11):** *arr legs (sonarr/radarr/lidarr, existing plan) PLUS the
   WeKan feed — `GET /api/boards/<boardId>/calendar.ics?authToken=<loginToken>` on the lab WeKan
   AI-Dev board (boardId `TNQJ2BrXenZovngTS`, recorded in STATE.json kickoff). The whole
   tokenized URL IS the secret → one `wekan-homepage` Bitwarden item (login PASSWORD property =
   full .ics URL) → `HOMEPAGE_VAR_ICS_WEKAN` → calendar `ical` integration (plain server-side
   fetch, no auth header — R1 §B). Hub card live once minted; per-cluster instances ship the
   card commented until URL reachability from their cluster is verified. API-shape verification
   against the deployed WeKan build is a recorded needs-research flag (plan NQ1).
10. **Widget URLs** (unchanged law): same-cluster widgets use in-cluster service DNS; hub
    cross-cluster widgets use the mesh `clusterBase` hosts — never the SSO-fronted public hosts a
    server-side fetch cannot pass (R3 §C); per-cluster instances use their own local names.

## Commands

(export PATH=$HOME/.local/bin:$PATH first — helm lives at ~/.local/bin; AGENTS.md recipe.)

- test (bump sweep, C01): for every chart dir whose Chart.lock names app-template (63):
  `helm dep up charts/<name>` + `helm lint charts/<name>`; `helm template charts/<name>` smoke on
  the charts that render without filled sentinels; the rest via extracted per-app block renders
- test: `bash tests/renovate/chart-lock-consistency.sh` + `bash tests/renovate/chart-yaml-legs.sh`
  (lock/dep-line consistency arms directly guarding the sweep)
- test: relevant chart pytest suites, per-directory runs: `pytest charts/ntfy/tests
  charts/litellm/tests charts/pipecat/tests charts/radiance/tests` (the suites with app-template
  surface assertions) => C01
- test: `helm lint charts/generic-k8s` and `helm template charts/generic-k8s` — bare render must
  emit zero objects (empty default definitions)
- test: `helm lint charts/homepage && helm dep up charts/homepage && helm template homepage
  charts/homepage --set domain=test.example.com --set-json
  'bitwardenIds={"homepage":"u1","homepage-sso":"u2"}'` — valid manifests, no `OVERRIDE_*` string
  anywhere in the output (`grep -c OVERRIDE_` on the render == 0)
- test: generic-k8s full-definition probe — `helm template` charts/generic-k8s with the reference
  definition values (`chunks/c02-reference-values.yaml`, committed in C02): Ingress with clusterBase
  host + `cluster-wildcard-cert`, IngressRoute LAN leg, default PVC, shared PV+PVC pair, widget-keys
  ES with literal `HOMEPAGE_VAR_*` keys + quartet + `refreshInterval: 1h` + `creationPolicy: Owner`,
  thin-SecretStore probe leg, and the guard case (unresolved item → leg absent)
- test: sibling-shape render — `helm dep up charts/homepage` then `helm template` renders BOTH
  trees (app-template workload + generic-k8s objects), no loader/top-level-key regressions
  (ANTI-HYBRID)
- test: subchart-consumption probe — scratch parent in /tmp with a `file://` dep on
  charts/generic-k8s; `helm dep up && helm template` succeed (schema admits the Helm-injected
  `global`; root `additionalProperties:false` stays)
- test: per-app block extraction renders — extract each touched category's `homepage:` block to
  a temp file (`python3 -c "import yaml,sys; …"`, the `references/mcp-servers.md` worked example)
  and `helm template charts/homepage -f <temp>` sentinel-free
- grep: trio checks per category in {dev gpu gpu-ai grow home infra media monitoring
  proxy-backup}: `charts:` entry `grep -n "^  homepage:" services/<cat>/prod/values.yaml`,
  `start` clusterBase entry under `ingress.subdomains` with `clusterBase: true` +
  `service: <cat>-homepage`, and the custom-values block `grep -n "homepage:"
  custom-values/<cat>/prod-values.yaml`; proxy-remote must show NO new homepage chart seat
- grep: 1:1 sentinel parity — every `OVERRIDE_VIA_CUSTOM_VALUES` under charts/homepage
  `bitwardenIds:` (+ nested `generic-k8s.eso.items`) matched by a UUID in every consuming
  `custom-values/<cat>/prod-values.yaml` (mirrors the test-enforced law)
- test: `bash tests/argocd-fanout/disposal.sh` and the `tests/ad-294/release-notes-mcp-deploy.sh`
  parity arm (sentinel/UUID invariants the rollout must not degrade)
- test: `bash tests/ad-438-bug-rallly-guest-session-bypass/surface.sh` after the hygiene chunk
  (P2 callback-arm regression) and `PATH=$HOME/.local/bin:$PATH rulesync generate --check` after
  the docs chunk; monitoring render after the grafana flip: `helm template
  services/monitoring/prod`-shape grep for `auth.basic` config (see C06 Validation)
- CI read-back (`-pr`): forge `aislop.yaml` on the PR; deploy watcher confirms the hub Application
  renders from the branch (`revision: ad-538-feat-generic-k8s-homepage`) — including the
  repo-server `file://` sibling fetch (fallback leg ruling §1 if it refuses)

## Initial Deployment PR entry (one charts: entry, -pr law)

`services/proxy-local/prod/values.yaml`, `charts:` key, entry `homepage`
(`services/proxy-local/prod/values.yaml:64-69`) — `agent-deploy` sets
`revision: ad-538-feat-generic-k8s-homepage` (replacing the stale `ad-521-feat-homepage-proxy-local`
pin; the post-merge drop of `revision:` back to main is recorded as an owner-visible final-report
note). The hub seat is the pilot: it exercises the rewritten chart first while per-category seats
keep riding main after merge. NOTE: the C01 bump reaches `charts/homepage/Chart.yaml` too — the
bump lands BEFORE the branch pin takes effect on sync (same PR, one chart), so the hub seat runs
5.5.2 + generic-k8s together from the first branch sync.

## Chunks (RENUMBERED — old→new: C01→C02, C02→C04, C03→C05, C04→C06, C05→C07, C06→C03, C07→C08)

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | app-template pin bump 5.0.1/5.4.0 → 5.5.2 (63 charts) — BUMP PRODUCT ONLY | L | 1 | [] | owner ruling Q1; the design floor for everything after |
| C02 | charts/generic-k8s — definition chart v1 | L | 1 | [] | dep-less sibling: renders no app-template classes, so it is independent of C01 (owner's precede-or-same-wave test met) |
| C03 | hygiene fold-ins | S | 1 | [] | independent one-liners |
| C04 | charts/homepage — values-drive + first generic-k8s consumer | L | 2 | [C01, C02] | needs the bumped homepage lock (C01 edits the same Chart.yaml) and the generic-k8s interface (C02) |
| C05 | per-category rollout trio (9 categories) | M | 3 | [C04] | the chart's sentinel roster + per-app override keys must exist before seats reference them |
| C06 | widget-credential plumbing + grafana basic-auth flip | M | 4 | [C05] | legs fan into the per-category custom-values blocks C05 creates; keeps 1:1 parity green per chunk |
| C07 | dashboard content: FUN/INFRA tab config, widget cards, calendar incl. WeKan, both weathers | L | 5 | [C04, C06] | cards reference `HOMEPAGE_VAR_*` env C06 names and the values shape C04 ships |
| C08 | docs surfaces | M | 6 | [C07] | documents the final shape; rulesync regeneration after prose facts settle |
| C09 | owner lane-grant + test-path re-pins (C01+C03 sets) — TRACKING, no dev session | S | 4 | [C01, C03] | nothing downstream waits; it records the owner leg and gates review-full's clean-suite claim |
| C10 | appset dotted-parameter injection of generic-k8s host facts (owner ruling 2027-01-01; supersedes the base-lane deferral) | S | 7 | [C02, C05] | replan on the completed set: injects what C05 mirrored, gated by the base rollout lag with the C10-b close-out row |

(2026-12-31: the C02 full-definition probe file is staged at `chunks/c02-reference-values.yaml` in the ticket folder — the validation command path C02 review re-runs.)

Waves: 1 → C01, C02, C03 (mutually independent); 2 → C04; 3 → C05; 4 → C06, C09; 5 → C07; 6 → C08; 7 → C10 (+ gated C10-b close-out row, coord-tracked).
(C01 is a large mechanical sweep — coord may run it first in-wave; the per-chart smoke is its
own review unit.)
(2026-12-31 replan: C04's `depends_on: [C01, C02]` is unchanged but now refers to the REDEFINED C01
= the bump product, landed 5237e5075; the test-path re-pins moved to C09 so the run does not idle on
the owner lane-grant leg. C09 is coord-closed, dev-less; blocks nothing except review-full's
clean-suite claim, with the designed-red attribution record standing if the owner defers.)

## Owner legs (runbook — batched, not chunks; full paste-ready table authored in C06's
`chunks/c06-owner-legs.md`)

Per R3 §E, repo item-naming law `<service>-homepage`, bitwarden-login items (single secret in the
PASSWORD property), feeding ONE `HOMEPAGE_VAR_*`-keyed ES per instance:

- **Mints (~16 after the rework):** paperless-homepage, sonarr, radarr, slskd-homepage (read-only
  key; second `api_keys` entry rides C06's charts/slskd edit), karakeep-homepage, immich-homepage
  (scoped `server.statistics`), jellyfin-homepage, audiobookshelf-homepage, homeassistant-homepage
  (Viewer user, grow HA; dev twin only if dev gets the card), ntfy-homepage (read-only `tk_`,
  owner exec leg — pick the topic), proxmox (PVEAuditor tokenid+secret), **grafana-homepage (KEPT
  per Q4 — after C06's basic-auth flip: local server-admin user + strong password)**,
  **wekan-homepage (NEW per Q11 — full tokenized .ics URL, AI-Dev board, login token from a WeKan
  account)**, **openweathermap (live per Q16 — One Call 3.0 key + the seat's lat/long as
  non-secret config)**, argocd-homepage-hub (after the base `homepage-bot` account edit lands via
  the base lane), qbittorrent-homepage (hub qb, dedicated per Q14), mailcow/mikrotik/lidarr =
  FREE re-wires (existing committed UUIDs, no mint; Mikrotik REST-enablement check stays).
- **Existence confirms (5):** PBS host, OPNsense box, healthchecks instance, ESPHome dashboard
  URL/auth, Your-Spotify deployment; plus the mediarium-qb URI look (informational — hub gets its
  own item regardless per Q14).
- **Keycloak (kcadm script leg, repo shape per `scripts/warpgate-keycloak/`):** per Q6 (overturned)
  add per-host PATH-WILDCARD redirect URIs `https://start.<cluster>.<domain>/*` for each new seat
  host to the `homepage` client, realm SpencersLab (one realm per Q7); hub host entry unchanged.
  Recorded risk: trailing `/*` deviates from OAuth 2.1 strict-equality BCP — owner accepted.
- **ArgoCD:** per-cluster `homepage-bot` token mints deferred (hub-only per Q15).
- **Cluster annotations:** verify each seat cluster's `services.<cat>.customValuesUrls` already
  fetches the category's prod-values file (it does for existing apps).
- **Post-merge:** drop `revision: ad-538-…` from the proxy-local homepage entry once merged;
  backups/personal seats are follow-up cards (Q5).
- **C10-b (2027-01-01 owner ruling follow-up, gate in chunks/C10.md §Follow-up row):** once
  charts/base publishes past C10 AND every homepage category's `baseChartVersion` has advanced
  (live parameter read-back per category), strip the `generic-k8s: {domain, clusterName,
  subDomain}` mirror lines from the seat custom-values blocks in one hygiene commit; timing
  (immediate-on-gate vs bundled hygiene pass) is the owner's open call.

## Risks / assumptions

- **Pin bump blast radius:** 63 charts move two minors-plus; app-template stays minor-versioned
  upstream (R4 §0) but schema strictness tightened across 5.x — per-chart `helm lint/template`
  in C01 is the gate; a chart needing a values fix gets the mechanical fix in C01 (same chunk);
  a chart needing a FUNCTIONAL change comes back to coord as CHANGES_REQUESTED (never silently
  excluded — pin uniformity is the ruling). Main-lane belt: build-charts smokes per-object and
  an un-credited chart re-covers on the next fan (AGENTS recovery law).
- The appset hands each child only its own app block (appset-charts.yaml:39) — all per-instance
  facts ride the `<appName>:` custom-values block, including `generic-k8s.domain/clusterName`.
- ArgoCD repo-server `file://` sibling resolution: locally proven 2026-12-30; the branch render
  at Initial Deployment is the live test; fallback = oci:// published dep (only post-merge
  available — hence the hub entry stays on the branch pin regardless).
- Homepage substitution caches env in-process: rotation needs a pod restart — the reloader
  annotation covers env-referenced Secrets.
- WeKan calendar route (`/api/boards/<id>/calendar.ics?authToken=`) and the deployed WeKan build's
  auth behavior are owner-stated, not yet verified in-repo — needs-research flag NQ1 (probe leg in
  C07, no chart code depends on it: worst case the ical card stays commented).
- gpu-ai has no readonly-kubernetes MCP — its seat's live read-back is ArgoCD-side only.
- Sentinel-guarded legs change the majority UNGUARDED idiom locally in charts/homepage only —
  intentional (hub must render before mints land); documented in the chart.
- Grafana basic-auth flip (Q4) changes the deployed hub Grafana's auth surface (login form stays
  oauth_auto_login; basic enabled globally) — recorded as an owner-visible posture change in the
  PR body (C06 note), reversible one-line.

## Open questions

(2026-12-30 rework: Q1–Q20 of the first round are ANSWERED — outcomes folded into the rulings
above; `resolved` status lives in coord's QUESTIONS.md. The rework raised NEW items only.)

- **NQ1 (owner answer Q11, needs-research flag).** WeKan `/api/boards/<boardId>/calendar.ics
  ?authToken=<loginToken>` against the deployed lab build (wekan-mcp reports a v162-era server):
  does the route serve unauthenticated-with-query-token (calendar.ics exists since WeKan 1.9-ish,
  authToken is the login-token pattern), and which URL does each seat reach (hub: home-cluster
  mesh host vs in-cluster DNS — homepage's hub release is NOT on the wekan cluster, so the ics
  fetch needs the mesh host `wekan.home.<domain>`-shape or the public `boards.<domain>` behind
  its own SSO wall — R3 §C says server-side fetches cannot pass P1)? — best guess taken: item
  stores the FULL working URL the owner verifies at mint time (any host that answers 200 to the
  homepage pod), hub card live after mint, other seats commented — impact: card placement only;
  no chart code rides the answer. A one-call live probe (readonly-home-kubernetes) settles it at
  C07 time — flagged for coord, not a launch-blocking ask.
- **NQ2 (Q6 answer).** Per-host `/*` wildcards: the `homepage` client's hub entry today is the
  exact callback (AD-521 precedent) — best guess taken: ADD the wildcard per new cluster host,
  LEAVE the existing exact hub entry untouched (no regression risk) — impact: runbook line shape.
- **NQ3 (Q16 answer).** Openweathermap lat/long per seat (non-secret config values the owner must
  state; geolocation fallback needs HTTPS per R1 §B) — best guess taken: ship one
  `weather.lat/lon` config key defaulting to the lab site with an `# OWNER-VALUE:` marker —
  impact: one values line in C07, trivially corrected.
- **NQ4 (Q1 answer).** Bump target recorded as CHOSEN, not asked: **5.5.2**; if C01's smoke finds
  a chart where 5.5.x schema rejects previously-valid values with no mechanical fix, the chunk
  falls back to 5.4.0 (already-partial floor, native ES present) and reports — impact: one
  Chart.yaml line sweep either way.

## review-full record

### 2026-12-31 · review-full (agent-review ses_d33a04b12ffeF9LybUdiw8U2ju; model read from session record: openrouter/qwen/qwen3.8-flash, variant default, inherited) — **APPROVED**

Scope: full diff `60bae793..f76abfc78` (211 files, +7991/-494; only AGENTS.md outside the
charts/services/custom-values/tests/.agents/skills/.rulesync/.opencode/.aislop zones — the
rulesync-generated mirror, committed with its source). Tree clean; pushed head == local head.

**1. Commands suite — re-run by me, whole.** Every red matches a recorded attribution map;
nothing unattributed:
- Census: 63 Chart.yaml + 63 Chart.lock all app-template **5.5.2**, zero stragglers (AC1/AC2);
  zero stale pins outside sanctioned comment/history lines.
- Helm: lint 19-chart + template 18-chart fleet sample all green (full 63×3 proven hermetic at
  C01 r1; no drift since).
- generic-k8s: lint pass; bare render **0 objects**; reference probe **8 objects** with AC2 shapes
  (clusterBase host, cert split, priority-100 IR, static PVC, shared PV+PVC volumeName bind,
  3 literal HOMEPAGE_VAR_* keys + quartet/1h/Owner, SecretStore `external-secrets.io/v1` + login
  jsonPath, guard legs absent, OVERRIDE_ 0); schema refusals (bogus sso at lint; role×sso at
  schema; dormant `type: gateway` loud fail at ingress.yaml:9 naming Q2); store toggle 8→7.
- Consumption-shape arms: scratch parent `file://` dep — bare 0 objects, nested probe renders the
  8 kind-identical; homepage Chart.yaml:16 carries the `file://../generic-k8s` stanza; vendored
  tgz untracked.
- Homepage: plan-form render green; **extraction renders ×10 unwrapped** with real appset root
  facts — every seat host-exact (`start.dev.scifi.farm`, `start.home-lab.spencerslab.com`,
  7× `start.<cat>.spencerslab.com`, hub `start.spencerslab.com` + release trio reproduced),
  OVERRIDE_ 0 everywhere, ES count 1 per seat / 2 at hub, widgets ES = exactly the 4 minted legs,
  0 SecretStore objects (pilot store.create false).
- Trio greps ×9 programmatic-exact + proxy-remote seat-free/carve-out ✓; 1:1 parity sweep:
  21 items ↔ 28 legs zero orphans, 10 consumer blocks all real UUIDs, all 12 `generic-k8s:`
  blocks jsonschema-VALID against the C02 schema (seam: vocabulary consistency holds).
- Harness arms: lock-consistency 3/3; chart-yaml-legs k11×4+k15 (recorded drift);
  pin-extraction-guard g3 at services/gpu:472 — blame proves main-side AD-252 shape (line moved
  by C05, shape pre-existing); base-appset-revision 6/6; disposal 7/7 (BASE=HEAD); ad-294 t3 pass;
  rallly surface t2/t3/t4/t7 green, t6 = recorded branch-scope class verbatim; agent-perms **33
  ok**; seaweedfs t7 full-run red = exactly the recorded planner/review x4, narrow-roster
  (grant-moved lanes only) **t7.1–t7.5 all ok** incl t7.3 flipped control and t7.5 re-pin byte.
- Suites: pipecat 33/0, wyoming 29/0, litellm 121/0, ntfy 14/1 (image-drift v2.39.0 — verified
  main-side), amd-gpu 33/4 (stamp + notes x3), radiance 319/13 **EXACT**, audio-ad 32/11 EXACT,
  llama-swap 398/10 (all ten names land in the recorded classes; radiance-key red proven
  main-side via cd72b2e08 — branch never touches the line). llama-cutover 5/5 post-re-pin;
  ai-router-trio c3/c4 green with teeth, c1/c2/c5 = recorded re-freeze class; mosquitto t2 /
  ha-chart t1 recorded. agents-map 6/6; cicd-map t1/t2/t4/t5/t6 ok, t3 = recorded agent-dep-mgr
  FileNotFoundError; cicd t1/t2/t3 ok. rulesync `--check` clean; aislop `ci --changes --base
  origin/main` 0/0/0 over 264 files.
- CI read (`-pr` shape, reads only): runs **4366/4367 success** at head f76abfc78; PR **#702
  open, mergeable, non-draft, base main**. Commit law: 61/61 commits carry the `AD-538:` subject
  and parse-verifiable `Card:` trailer.

**2. Cross-chunk seams.** (a) C01 pins vs C09 test truth: suites re-pin-consistent (arms green,
OLD_VERSION/dated-history hits only). (b) C02 vocabulary vs C04-C07 consumption: all 12 blocks
schema-valid; seats never author legs the README/limits don't cover; single-store + login-jsonPath
limitation respected (store.create false fleet-wide). (c) Host mesh-hop law end-to-end: hub live
widget urls are auth-transparent owning-cluster hops (mail/prometheus/lidarr + mikrotik IP —
C07-r1 live evidence stands, my URL walk finds no other live server-side fetches; grafana/argocd/
OWM/sonarr/radarr/ical all commented with flip markers; search hub-hop is the sanctioned,
byte-preserved exception; seat defaults carry only in-cluster svc DNS + `__DOMAIN__` token).
(d) aislop `custom-values/**` exclusion vs reality: subtree scan — UUID pointers +
`{{HOMEPAGE_VAR_*}}` placeholders only, zero secret-shaped blobs, `f7b628ec` absent from every
homepage block (13 repo-wide hits are pre-existing warpgate consumers). (e) Docs vs shipped: 6
claims spot-probed, all true (uniform-pin sentence 63/63; file:// clause Chart.yaml:16;
generic-k8s.md role/SSO matrix == _helpers.tpl:65-69 + schema enums; homepage-dashboard.md
start-host law == configmap-homepage-env.yaml:25-27 incl the serviceName=proxy-local hub keying;
v2.11.0 substitution law == C07-r2 live-brace proof; native-externalSecrets floor text == 5.5.2).
(f) **Hub parity end-to-end** (pre-branch 60bae793 render vs HEAD hub-shape render): object delta
= +1 optional widgets ES; env delta = DOMAIN→BASE retarget + envFrom trio only; workload/image/
probes/securityContext/volumes EQUAL; kubernetes.yaml EQUAL; bookmarks `[]` both; settings delta =
the 8 `tab:` keys only (group order preserved); services/widgets = the intended C07 population.
The hub stays a no-drama upgrade — tab: keys and cards aside, nothing unintended moved.
(g) Initial Deployment entry: `revision: ad-538-feat-generic-k8s-homepage` at
services/proxy-local/prod/values.yaml:68, one entry, runbook final line records the post-merge
drop. (h) Owner-legs runbook vs shipped set: complete — 16 mints + 3 free re-wires + 2
confirm-first items (proxmoxbackupserver/healthchecks — the two remaining chart item keys) = the
21-item roster; 5 unconfirmed instances ship comment-before-leg; the §4 kcadm loop's nine hosts
equal the nine measured seat hosts (r1 home-lab correction verified in place).

**3. Between-chunks / ledger accuracy.** The 8 STATE-deferred rows all verify accurate against
the tree (umbrella pins: exactly 15 stanzas/4 files, hub child renders unaffected; backups/personal:
no custom-values dirs; evidence arms reproduced as designed-reds; trio c1/c2/c5 re-freeze class
reproduced; t7/agent-perms residuals named). No claimed-deferred item is broken. Zero leftovers:
no repo-prose leaks in renders, no /tmp-path references in shipped surfaces, no untracked
strays, no scratch files committed. DECISIONS-vs-code: no contradictions (dated corrections —
SecretStore apiVersion, README-at-root, rulesync-lane — all match shipped bytes).

**Findings (none verdict-bearing):**
- minor-1 (ledger): `chunks/C01-repin-hunks.md` §Post-re-pin residual reds reads "llama-swap 9"
  while its own class list enumerates 10 arms and 10 reddened at HEAD (cf141 x2, c15/c05 x2,
  radiance-key x1, evidence x5). Fix the count in the close-out record; radiance-key red is
  main-side (cd72b2e08) — worth naming in the same line.
- minor-2 (plan NQ3 vs shipped): seat openmeteo coords ship 0.0/0.0, not the NQ3 "lab site"
  default — reviewed-accepted at C07 r2 with the corrected falsy-prompt comment, but the hub
  shows the geolocation prompt until OWNER-VALUE coords land. One close-out line for the owner.
- minor-3 (bookkeeping): STATE C01 `review_rounds: 0` though a recorded review-chunk r1 ran
  (APPROVED); line-ref drift in the C06 records for the grafana flip (:204-207 now).
- nit: `custom-values/dev/prod-values.yaml` still lacks the trailing newline (pre-existing quirk,
  C05 noted; normalize on a future touch).

**Verdict: APPROVED** — goal met as a whole (generic-k8s v1 shipped + consumed, hub parity
preserved, 10 seats live-shaped sentinel-free, widget roster guarded, pin floor uniform at 5.5.2,
docs/mirrors regenerated); no blockers, no majors; the four minors are close-out record items.
Merge of PR #702 stays human-owned; owner-legs (mints, kcadm, ntfy exec, argocd post-base-lane)
and the step-10 deploy watch (incl. gpu-ai/proxy-backup first live reads + file:// repo-server
branch render) ride the runbook.
