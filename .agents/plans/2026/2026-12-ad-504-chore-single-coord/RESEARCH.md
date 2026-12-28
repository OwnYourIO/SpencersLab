# RESEARCH — AD-504 chore-single-coord

## Research round 2 of 2 — Initial Deployment `version:` overload

Card: AD-504 (`xx3gdi6an4Jtjfy4y`). Landing branch (declared fact):
`ad-504-chore-single-coord` (not `main`). Date: 2026-12-26.

Ask: does setting `version: <branch>` on an internal chart entry make
`charts/base/templates/appset-charts.yaml` render a working
branch-pointing source? What does the rendered Application point at
(`repoURL`, `path` vs `chart`, `targetRevision`, the `ref: services`
source)? Also check the `stage` → `targetRevision` derivation in
`services/gpu/prod/templates/appset.yaml`. Conclude works /
works-with-caveats / broken, and if broken propose the explicit-field
fallback shape.

### TL;DR

- **Verdict: BROKEN.** `version:` presence is a source-type switch, not
  a revision pointer: an internal entry with `version: <branch>` renders
  a Helm-repo `chart:` source against the git `services.repo` URL.
- Even `version: main` flips the source the same way — the `dig …
  "main"` default applies only when the key is absent.
- The `ref: services` source in the same template is hard-pinned to
  `main`, so a branch `targetRevision` on the manifest source also
  collides with Argo CD's one-revision-per-repository rule.
- A real `helm template` render of `charts/base` was obtained (deps
  fetched in a scratch copy); the ApplicationSet-controller render of
  the `templatePatch` was simulated by faithful transcription, not run
  live. No live cluster read was made.
- The plan must use an explicit git-revision field (proposed:
  `revision:`) that keeps the internal `path:` source; see Fallback
  shape below.

### Method and render attempts

1. Read `EXPLORE.md` (its §5 flagged exactly this mechanism as
   unverified and reported `helm template charts/base` failing on
   missing chart dependencies).
2. Re-tried the render in a scratch copy outside the repo tree:
   `cp -a charts/base /tmp/opencode/ad504-render/base`, then
   `helm dependency update .` (exit 0; downloaded `argo-cd`
   10.20.14, `cert-manager` v1.22.0, `gateway-api-crds` 1.3.1 —
   the three deps EXPLORE could not fetch). Then
   `helm template base . --show-only templates/appset-charts.yaml`
   (baseline, exit 0) and the same with a scratch override file adding
   `version: ad-504-chore-single-coord` to internal entries
   (`llama-swap`, `radiance-flash-tp1` with `chart: radiance`,
   `forgejo-runner-gpu` with `chart: forgejo-runner`) plus a
   no-`version` control (`langflow`). A second override with
   `version: main` on `llama-swap` was rendered too.
3. `helm template gpu services/gpu/prod --show-only
   templates/appset.yaml` also rendered cleanly (no dependencies), so
   the root appset's `templatePatch` was read in rendered form.
4. The ApplicationSet `templatePatch` is a second Go-template layer
   evaluated by the ApplicationSet controller against cluster-secret
   annotations (`services.repo`, `chart.repo.path`, …) — those
   annotation values are not in this repo, and no live controller
   render was obtained. The resulting Application sources below were
   produced by transcribing the `templatePatch` branches
   (`hasKey`/`dig`/defaults) over the *real* generator elements from
   step 2, with `services.repo` kept symbolic as a git URL and
   `chart.repo.path` assumed `charts` (the only value consistent with
   the `charts/<name>` layout). This is labelled simulation, not a
   live render; the helm-template layer itself is real.
5. Argo CD source semantics were checked against the official
   Application specification and multiple-sources documentation
   (fetched, below), corroborated by an upstream issue report.

Nothing was committed; only this `RESEARCH.md` was written in the
feature folder. All scratch files live under `/tmp/opencode/ad504-render/`.

### Key findings

1. **The generator propagates `version` verbatim, and nothing else
   changes.** In `charts/base/templates/appset-charts.yaml:21-23` the
   element gains `version: {{ $chartConfig.version }}` only when the
   entry has a `version` key; `repository`/`chart` are emitted only
   when present (lines 24-29). Real render: the branch override
   produced elements `- appName: llama-swap / version:
   ad-504-chore-single-coord` (no `repository`, no `chart`), and
   `- appName: radiance-flash-tp1 / version:
   ad-504-chore-single-coord / chart: radiance`. The `version: main`
   override produced the same shape with `version: main`. So the
   first layer does exactly what the card describes — the failure is
   entirely in the second layer.

2. **The `templatePatch` flips on `hasKey . "version"`, not on the
   value.** Lines 64-70: the second source gets
   `targetRevision: "{{ dig "version" "main" . }}"`, then
   `{{- if hasKey . "version" }}` → `chart: {{ .chart | default
   .appName }}`; `{{- else }}` → `path:
   {{ chart.repo.path }}/{{ .chart | default .appName }}`. Presence
   alone selects the `chart:` branch; `main`, a semver, or a branch
   name are indistinguishable to the switch. Lines 97-100 drop the
   `values.yaml` valueFile in the `chart:` branch too. The repo's own
   reference doc states the same rule:
   `skills/cicd-helm-chart-creation/references/values-and-appset.md:87-91`
   ("`hasKey . "version"` → Helm repo source …; no `version` → git
   path source").

3. **What the branch-valued Application actually points at.**
   Transcribed `templatePatch` evaluation, branch-valued internal
   entry (`llama-swap`):

   ```yaml
   sources:
     - repoURL: <services.repo annotation: git URL>
       targetRevision: main
       ref: services
     - repoURL: <services.repo annotation: git URL>   # no repository key
       targetRevision: ad-504-chore-single-coord
       chart: llama-swap                              # bare name, no path
       helm: { valueFiles: [] }                       # values.yaml dropped
   ```

   With `chart: radiance` the manifest source is `chart: radiance`
   (same shape). The no-`version` control (`langflow`) renders
   `targetRevision: main`, `path: charts/langflow`,
   `helm.valueFiles: [- values.yaml]` on the same `services.repo`.
   An external entry (`reloader`) renders the *intended* Helm-repo
   shape: `repoURL: https://stakater.github.io/stakater-charts`,
   `chart: reloader`, `targetRevision: 2.2.21`. The branch form is
   therefore the external shape with a git URL substituted for the
   Helm-repo URL and a branch name substituted for the chart version.
   The `helm.parameters` (domain/clusterName/serviceName/appName/
   namespace) and the `valuesObject` from the generator element are
   present in both branches — that part of the overload is harmless.

4. **A `chart:` source against a git `repoURL` is not a working
   Argo CD source.** The official Application specification states,
   verbatim: "`chart: chart-name  # Set this when pulling directly
   from a Helm repo. DO NOT set for git-hosted Helm charts.`" and
   "`path: … # This has no meaning for Helm charts pulled directly
   from a Helm repo instead of git."
   (https://argo-cd.readthedocs.io/en/stable/user-guide/application-specification,
   fetched). A git-hosted chart is addressed by `path:`, never
   `chart:`. Corroborating failure report (secondary source): with
   `chart:` against a git repo, Argo CD treats the URL as a Helm
   repository and runs `helm pull`, failing with `… is not a valid
   chart repository … failed to fetch …/index.yaml : 404 Not Found`
   (https://openillumi.com/en/en-argocd-multi-source-helm-chart-path-fix).
   `services.repo` is a git URL by construction: the no-`version`
   branch uses the same annotation as a `path:` source, and the root
   appsets use it for `path: services/<cat>/<stage>` (see finding 6).
   So a branch `version:` does not point the existing path source at
   a branch; it asks Argo CD to `helm pull` a chart named after the
   app from a git repository at a branch name that is not a chart
   version. That will not render.

5. **The `ref: services` source is a second, independent blocker.**
   `appset-charts.yaml:54-56` hardcodes the first source to
   `targetRevision: main`, `ref: services`, on the same `services.repo`
   as the manifest source. Argo CD documents: "A repository can only
   be referenced at one revision per Application … `main` and `dev`
   are rejected unless they point to the same commit"
   (https://argo-cd.readthedocs.io/en/latest/user-guide/multiple_sources,
   fetched). An upstream report validates the error on Argo CD
   v3.2.1: "cannot reference a different revision of the same
   repository ($valuesRef references "main" … while the application
   references …)" for a ref source at `main` beside a manifest
   source at another revision
   (https://github.com/argoproj/argo-cd/issues/25605, fetched).
   Caveat, stated plainly: in `appset-charts.yaml` the `$services`
   reference appears only if a cluster annotation supplies a
   `services.<cat>.<app>.customValuesUrl` beginning `$services/`
   (template lines 92-95); whether an *unused* `$services` ref
   triggers the one-revision check in this template was not proven
   live. The pin is nevertheless a design defect for any
   branch-pointing form: the template cannot express "manifest
   source at branch, ref source at main" safely, and the plan should
   not rely on the ref being unused. In the root appset the same
   pattern is *used* (`$serviceValuesFile`, finding 6), so the rule
   is definitely in play there.

6. **`services/gpu/prod/templates/appset.yaml` cannot express a
   branch either.** Lines 52-55:
   `{{- $stage := .metadata.annotations.stage }}`,
   `{{- $targetRevision := (eq $stage "prod") | ternary "main" $stage }}`,
   `{{- $servicePath := printf "%s/%s/%s" $servicesRepoPath .serviceName $stage }}`.
   So `stage == "prod"` → `main`; any other stage value is used
   verbatim as both `targetRevision` *and* the path segment
   (`services/gpu/<stage>`). The third source (lines 97-99) reads
   `path: $servicePath` at `$targetRevision`, with
   `valueFiles: [$services/services/gpu/<stage>/values.yaml]` from
   the `ref: services` source pinned to `main` (lines 91-93; the
   `values` ref is likewise `main`, lines 94-96). The fourth source
   is the published `base` chart at `$baseChartVersion` (default
   `1.0.198`, lines 62, 115-117) from `chart.repo` — a Helm-repo
   pin, not a git revision. No non-`prod` stage directory exists in
   the repo (`services/*/` are all `prod`), and the `stage` value
   itself is a cluster-secret annotation, not in-repo. Consequence:
   even if the per-app `revision` fallback below worked, a branch
   edit to `services/gpu/prod/values.yaml` (where the `charts:`
   entries live) would not be seen, because the root `gpu`
   Application still reads `services/gpu/prod` at `main` (and the
   `base` chart at its published pin). Setting `stage` to a ticket
   branch name would also break the path, since
   `services/gpu/<branch>` does not exist. The same shape exists in
   all 11 service appsets (identical `stage` derivation, verified by
   grep).

7. **Splitting `version` from a git-revision field is safe on the
   current census.** Every live `charts:` entry carrying `version:`
   also carries `repository:` (verified by parsing all
   `services/*/prod/values.yaml` + `charts/base/values.yaml`:
   `reloader`, `cloudnative-pg`, `open-webui`, `coder`,
   `external-secrets-bitwarden`, `grafana`, `exporter-mikrotik`,
   `kube-prometheus-stack` — all with a Helm-repo URL). `version:`
   is therefore, in practice, exactly "external Helm chart version".
   No internal entry uses `version:` today, so reserving it for
   that meaning and adding a separate field for git revisions
   changes no live entry.

### Contradictions and how to weigh them

- Card shorthand "version-overload of chart version field default
  `main`" vs the template: the `dig "version" "main"` default is
  real, but only for the *absent* case. Presence switches source
  type (findings 2-4). EXPLORE.md §5 already flagged this; this
  round confirms it with a render instead of leaving it a
  suspicion.
- `skills/cicd-helm-chart-creation/references/values-and-appset.md`
  describes the `version` branch as a Helm-repo source — consistent
  with the template, inconsistent with any branch-overload reading.
- The `values.yaml` valueFile drop (line 97-100) looks like a third
  failure but is not fatal on its own: Helm loads a chart's own
  `values.yaml` by default, and the per-app `valuesObject` still
  carries the service values slice. The fatal defects are the
  `chart:`-against-git-repoURL shape and the `ref: services` pin.

### Verdict

**Broken** — as an Initial Deployment mechanism, `version:
<branch>` on an internal chart entry does not work, and it is not
a caveat-sized defect: it produces an Application Argo CD cannot
manifest-generate (Helm-repo `chart:` source against a git URL at a
branch "version"), and the `main`-pinned `ref: services` source
adds a second revision conflict. The plan must not rely on it, and
must not "fix" it by writing `version: main` either — that flips
the source the same way (finding 1).

### Fallback shape (explicit field, proposed for the plan)

Use a new `revision:` field on internal entries only, mirroring
Argo CD's own `targetRevision` vocabulary (branch, tag, or SHA).
`version:` stays reserved for external Helm-repo chart versions
with `repository:`.

Entry shape (in `services/<cat>/prod/values.yaml`):

```yaml
charts:
  llama-swap:
    namespace: default
    ServerSideApply: "false"
    revision: ad-504-chore-single-coord   # NEW: git revision, internal only
```

Generator (`appset-charts.yaml`, beside the existing
`version`/`repository`/`chart` emits):

```yaml
{{- if hasKey $chartConfig "revision" }}
revision: {{ $chartConfig.revision }}
{{- end }}
```

`templatePatch` second source (internal branch only — no
`version`, i.e. no Helm-repo source):

```yaml
- repoURL: '{{ index .metadata.annotations "services.repo" }}'
  targetRevision: "{{ dig "revision" "main" . }}"
  path: {{ index .metadata.annotations "chart.repo.path" }}/
         {{ if hasKey . "chart" }}{{ .chart }}{{ else }}{{ .appName }}{{ end }}
  helm:
    valueFiles:
      - values.yaml
    # … existing parameters / valuesObject unchanged …
```

Rules the plan should pin:

1. `version` present ⇒ existing external Helm-repo branch
   (`chart:` + `repository`); `revision` is ignored there. An
   entry carrying both `version` and `revision` is a
   misconfiguration — a test pin should forbid it (finding 7 makes
   this cheap to enforce).
2. No `version` ⇒ internal git `path:` source, `targetRevision` =
   `revision` when present, else `main` (the current default,
   preserved).
3. The `ref: services` source must move with the manifest source:
   `targetRevision: "{{ dig "revision" "main" . }}"` there too, so
   both sources on `services.repo` resolve to one revision (finding
   5). Trade-off to record: a `$services/…` `customValuesUrl`
   annotation would then also read the branch — for Initial
   Deployment that is the consistent reading, and it disappears
   with the entry.
4. "Set back" at Deployment = *remove* `revision:` (return to the
   `main` default), not `revision: main`.

Still owed by the plan, not decided here: whether Initial
Deployment also needs a root-appset lever for
`services/<cat>/prod/templates/appset.yaml` (finding 6 shows the
`stage` mechanism cannot express a branch without breaking its
path). A per-app `revision:` alone changes only the per-app
Application; the root Application that feeds the `charts:` list
into `charts/base` still reads `services/<cat>/prod` at `main`
from the published `base` chart. The plan must either add a
separate revision field to the root appset (decoupled from
`stage`/`$servicePath`) or explicitly scope Initial Deployment to
what a per-app `revision:` can achieve.

### Implications for the plan

- Do not author Initial Deployment as a `version:` edit. Author it
  as the `revision:` field above, with generator + `templatePatch`
  changes in `charts/base/templates/appset-charts.yaml` only
  (plus a root-appset decision per finding 6).
- Tests: a `helm template` render of `charts/base` with a
  `revision:` internal entry asserting `path:` +
  `targetRevision: <branch>` and no `chart:` key in the
  `templatePatch` evaluation; a negative pin that `version:`
  without `repository:` never appears on an internal entry; and a
  pin that all live `version:` entries keep `repository:`.
- The "Deployment sets it back" half is a field *removal*, so its
  acceptance test is the absence of `revision:`, not a new value.

### Open questions

1. Root appset: add a `revision`-style field to
   `services/<cat>/prod/templates/appset.yaml` (decoupled from
   `stage`), or is Initial Deployment per-app only by design?
2. Should `revision:` accept only branch names, or any
   `targetRevision` (tag/SHA too)? The fallback above accepts any;
   pinning to SHA would make the Initial Deployment state
   reproducible but complicates the "set back" story.
3. Live confirmation (owner/cluster read, not done here): the
   actual `services.repo` / `chart.repo.path` / `stage` annotation
   values, and the Argo CD version running in the fleet, so the
   predicted repo-server failure text can be confirmed against a
   real Application rather than inferred from docs.

### Sources

- Repo: `charts/base/templates/appset-charts.yaml` (lines 16-36,
  50-100); `charts/base/Chart.yaml` (deps); `charts/base/values.yaml`
  (`charts:` — `hivetools`, `reloader`).
- Repo: `services/gpu/prod/templates/appset.yaml` (lines 51-55,
  89-137); all `services/*/prod/templates/appset.yaml` (identical
  `stage` derivation); `services/gpu/prod/values.yaml` (`charts:`
  internal/external census).
- Repo: `skills/cicd-helm-chart-creation/references/values-and-appset.md:87-91`
  (source-selection rule); `EXPLORE.md` §5 (prior unverified flag).
- Argo CD Application specification (fetched):
  https://argo-cd.readthedocs.io/en/stable/user-guide/application-specification
- Argo CD multiple sources (fetched):
  https://argo-cd.readthedocs.io/en/latest/user-guide/multiple_sources
- Argo CD issue #25605, same-repo different-revision error,
  validated on v3.2.1 (fetched):
  https://github.com/argoproj/argo-cd/issues/25605
- Secondary corroboration, `chart:` against git repo → `helm pull`
  `index.yaml` 404:
  https://openillumi.com/en/en-argocd-multi-source-helm-chart-path-fix

### Commands run

- `helm dependency update` in scratch copy of `charts/base` => pass
  (deps fetched; EXPLORE's failure reproduced and fixed by fetching)
- `helm template base . --show-only templates/appset-charts.yaml`
  (baseline + `version: <branch>` override + `version: main`
  override, scratch) => pass (generator layer)
- `helm template gpu services/gpu/prod --show-only
  templates/appset.yaml` => pass
- `templatePatch` transcription over rendered generator elements
  (Python, scratch) => pass (simulation; labelled as such)
- Census: parse all `services/*/prod/values.yaml` +
  `charts/base/values.yaml` for `version:` entries => all carry
  `repository:`
- No commit; no repo file changed other than this `RESEARCH.md`.