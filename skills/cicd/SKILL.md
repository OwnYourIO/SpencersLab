---
name: cicd
description: Use when working in charts/, containers/, renovate.json, or on a Renovate PR in the SpencersLab GitOps repo — chart, image, dependency-pin, or release-notes work.
---

# CI/CD (SpencersLab)

Router for the repo's own build and deploy tooling. This parent carries
repo organization and tool use only; agent process lives in the
`agents` / `agents-role-*` skills, cited from there, never restated here.
Load the subskill that matches the path in front of you.

## Discovery MAP

The MAP is the discovery surface: one row per load decision, keyed by
trigger path. It enforces nothing by itself — no OpenCode mechanism
forces a sub-skill or a `references/` read when a parent loads. The
enforcement surface is the `## Skills` list in each agent body, which
must agree with its row here. Load the exact ID in the Load column, at
the Gate named, and leave the Proof the row names.

**Pairing rule:** loading `cicd` alone is incomplete — always pair it
with the `cicd-<source>` subskill(s) whose trigger path(s) are in
scope, before editing that path.

| Trigger/path | Load (exact ID) | Gate | Reference | Proof |
|---|---|---|---|---|
| `charts/` — Helm charts, ApplicationSets, proxy/ingress, ExternalSecrets | `/cicd-helm-chart-creation` | Before editing `charts/` or adding a chart — the helm read-before gates inside the subskill apply at each workflow step | `skills/cicd-helm-chart-creation/references/` deep-dives (`proxying.md`, `chart-templates.md`, `storage-and-secrets.md`, `values-and-appset.md`, `mcp-servers.md`) — read the specific deep-dive at its workflow step | The `## Skills` list pins `/cicd-helm-chart-creation` unconditionally; when a chart is added, the `commands_run` entry names the exact reference path read, e.g. `read skills/cicd-helm-chart-creation/references/proxying.md => read` |
| `containers/` — Dockerfiles and custom images | `/cicd-container-creation` | Before editing `containers/` | `skills/cicd-container-creation/references/image-size-and-cache.md` for layering and size; `skills/cicd/references/expectations.md` before adding a container | The `## Skills` list carries `/cicd-container-creation` only as a path-conditional MUST-load keyed on `containers/`; when a container is added, the `commands_run` entry names the exact reference path read |
| `renovate.json`, image/chart/Dockerfile pins, Renovate config | `/cicd-dependency-management` | Before editing `renovate.json`, a pin, or dependency config | `skills/cicd-dependency-management/SKILL.md`; `skills/cicd/references/expectations.md` before adding a dependency rule | The `## Skills` list carries `/cicd-dependency-management` only as a path-conditional MUST-load keyed on `renovate.json`, a pin, or dependency work; when a dependency rule is added, the `commands_run` entry names the exact reference path read |
| A Renovate PR with missing or compare-links-only Release Notes | `/cicd-renovate-changelog` | Before acting on a Renovate PR release-notes work | `skills/cicd-renovate-changelog/SKILL.md` — the changelog-hunting ladder | The `## Skills` list carries `/cicd-renovate-changelog` only as a path-conditional MUST-load keyed on a Renovate PR or Release Notes work |
| Adding a chart, a container, or a dependency rule — `references/expectations.md` | Read `references/expectations.md` (a reference, not a skill load) | Read before adding a chart, a container, or a dependency rule | `skills/cicd/references/expectations.md` itself — the quality bar for pinning, ArgoCD-only application, and ExternalSecret + Bitwarden secrets | The `commands_run` entry names the read, e.g. `read skills/cicd/references/expectations.md => read` |

Read attestation uses the existing `commands_run` field only — no new
field. When a chart, a container, or a dependency rule is added, the
`commands_run` entry names the exact reference path read, e.g.
`read skills/cicd-helm-chart-creation/references/proxying.md => read`.

## Repo organization

- `charts/<name>/` — Helm charts, all built on the bjw-s `app-template`
  library. A new service is a trio: the chart entry, the ApplicationSet
  entry under `services/<category>/prod/values.yaml` (`charts:` key plus
  proxy entry), and a `custom-values/<category>/prod-values.yaml` entry
  only when the chart has Bitwarden secrets (`OVERRIDE_VIA_CUSTOM_VALUES`
  placeholders in the chart, real UUIDs in `custom-values/`).
- `containers/<name>/` — one directory per custom image, `Dockerfile`
  required. The Forgejo `build-containers.yaml` lane builds and pushes
  them; there is no manual release step.
- `renovate.json` — the Renovate rules that track every pin below.
- `services/<category>/prod/` — per-category ApplicationSet templates
  and values (`charts:` entries + proxy config).
- `custom-values/<category>/` — private per-cluster overrides, only for
  services with secrets.

## Validation

- Charts: `helm lint charts/<name>` and `helm template charts/<name>`
  (with test values for any `OVERRIDE_*` sentinel) must pass, and the
  rendered output must contain no sentinel strings.
- Containers: no local docker daemon exists in agent sessions, so the
  Forgejo `build-containers.yaml` run on the pushed branch is the build
  gate; verify base-image facts offline from registry layer listings.
- Dependency config: validate a `renovate.json` change with the
  `global-renovate` MCP tools (inline `configContent`, never a path).

## Pin locations

Pin versions concretely everywhere Renovate can see them; never default
to `latest` or a rolling tag:

- Chart image: `charts/<name>/values.yaml` — `repository:` + `tag:`.
- Dockerfile base: `containers/<name>/Dockerfile` — `FROM` pin, plus an
  ARG + `# renovate:` comment for git-pinned build sources.
- Renovate rule: `renovate.json` `packageRules` — `matchPackageNames`,
  `versioning`, `sourceUrl` / `changelogUrl` where a changelog source
  exists.
- Version-pinned tests: `charts/<name>/tests/*` constants asserted
  against the Dockerfile.

The quality bar for all of the above — pinning, no hand-bumped versions,
ExternalSecret + Bitwarden secrets, ArgoCD-only application — lives in
`references/expectations.md`. Read it before adding a chart, a
container, or a dependency rule.

## Third-party ci-cd

The vendored third-party `ci-cd` skill at `.agents/skills/ci-cd/` is
read-only and superseded for this repo's work. Its provenance is the
`skills-lock.json` entry for `ci-cd` — source
`ahmedasmar/devops-claude-skills`, `skillPath` `ci-cd/skills/SKILL.md`,
`computedHash`
`bec1f79d1209f2a6d256f0e1d5ee2a939d757ef4fdac65dbf1cd47560ea9ae7a`.
It is tracked by the lockfile, so never edit, delete, or re-fetch it
here; a fetch that changes it changes the lockfile, which is out of
scope for this repo's skills.

For SpencersLab repo work, load `cicd` plus the relevant
`cicd-<source>` subskill first — the `cicd` family wins by MUST-load
order. The third-party `ci-cd` skill is only for generic CI/CD design
outside this repo's conventions.
