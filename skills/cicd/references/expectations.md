# Expectations — charts, containers, dependencies

The quality bar for work under `skills/cicd/`, drawn from the card's
expectations for this repo. A reference file, read on demand: it is not
a loadable skill. The `cicd` parent points here; the four `cicd-*`
subskills carry the mechanics that satisfy it.

## Pinning

- Pin every version concretely — image tags, Dockerfile base images,
  chart dependencies, Renovate-tracked pins. Never default to `latest`
  or a rolling branch tag (`main`) when a published version exists.
- A bump updates every pin consistently: chart values, Dockerfile, and
  the version-pinned tests that assert them. A pin left stale is a
  defect even when CI does not catch it.
- Never bump versions or image tags by hand. Chart releases and
  container calendar tags (`yy.mm.N`) are minted by the Forgejo lanes
  from their git-tag ledgers; hand-editing a version or tag breaks the
  ledger the next build reads. The only hand-set version is
  `version: Y.M.1` on a brand-new chart.

## Charts

- Every chart is built on the bjw-s `app-template` library and deployed
  by an ArgoCD ApplicationSet. A new service lands as the trio: chart,
  ApplicationSet entry, proxy entry — plus a `custom-values/` entry
  only when it has secrets.
- Every container drops ALL capabilities, sets
  `allowPrivilegeEscalation: false`, and runs non-root.
- Validate before finishing: `helm lint charts/<name>` and
  `helm template charts/<name>` pass, and no `OVERRIDE_*` sentinel
  string survives in the rendered output.

## Containers

- Custom images live in `containers/<name>/` with a `Dockerfile`;
  build only when no usable upstream image exists.
- Non-root runtime (uid 65532), a clear `ENTRYPOINT`, apt cleanup in
  the same `RUN` as the install, no secrets baked into layers.
- The Forgejo `build-containers.yaml` lane is the build gate — agent
  sessions have no docker daemon, so a local build is never the proof.

## Dependencies

- Renovate is the update mechanism: `renovate.json` rules track pins,
  and a missing changelog source is wired with a validated
  `sourceUrl` + link-only `changelogUrl` rule rather than asked about.
- Never invent release notes. A Renovate PR whose notes are missing
  or compare-links-only is a finding to hunt down, not prose to
  paraphrase from memory.
- Validate every `renovate.json` change before it lands.

## Secrets and application

- Secrets: ExternalSecret + Bitwarden only. Placeholder
  `OVERRIDE_VIA_CUSTOM_VALUES` in `services/**/values.yaml`; the real
  Bitwarden UUID lives in `custom-values/<category>/prod-values.yaml`.
  Never commit a real secret.
- Application: ArgoCD applies everything — never `kubectl apply` from
  this repo. Changes reach the cluster through a merged commit and
  ArgoCD sync, not through a direct apply.