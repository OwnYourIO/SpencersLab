# PLAN: chore — flip gpu/home/grow/media/monitoring (plus proxy-local + infra residual) from GitHub/gh-pages to git.spencerslab.com (Forgejo)
feature: 2027/2027-01-chore-git-spencerslab-cluster-flip
card: none — non-board run (no CARD.yaml; nothing to read).

## Goal

Point the five remaining clusters — gpu, home, grow, media, monitoring — at
`https://git.spencerslab.com/CuratedForest/SpencersLab.git` for their git
sources and `https://git.spencerslab.com/api/packages/curatedforest/helm`
for the base chart, following the infra (#251, #493) and dev precedents,
and align the repo with the live state already achieved on proxy-local and
infra. Each cluster's flip is proven by a live read-back of its root
Application's four sources before the next cluster is touched, because a
pin that the forge index never published breaks the cluster (dev field
failure, 7af69c56c #489).

## Out of scope (owner rulings 2027-01-01 — do not re-ask)

- **dev git source**: stays on `git.scifi.farm/CuratedForest/Dev.git`
  (separate-instance model; dev is chart-only, done). Its
  `services/dev/prod/values.yaml:414` PAT clone script is coder/researcher
  tooling, not an ArgoCD source — untouched.
- **proxy-backup**: permanently out — its own `git.scifi.farm` repo is the
  intended model.
- **proxy-remote**: excluded (user's original call).
- **gpu-ai**: unknown root Application, no readable cluster — excluded.
- **backups / personal / cherry**: legacy/unclear — excluded.
- External chart repos (bjw-s, cloudnative-pg, wekan, seaweedfs,
  kubernetes-sigs, bubylou, lmatfy), `charts/base/templates/k3s-system-upgrade-controller.yaml:11`
  (rancher upstream), image registries (`ghcr.io/*`,
  `git.spencerslab.com/curatedforest/*` images), app-level git clones
  (`charts/coder/.../main.tf:170`, `charts/hugo/values.yaml:10`,
  `custom-values/{grow,home}/prod-values.yaml` hugo paths),
  `services/{dev,gpu}/prod/values.yaml` GitHub-PAT clone scripts
  (dev:414, gpu:2018).
- Still load-bearing, do not retire: the GitHub mirror in
  `push-mirrors.yaml`, `scripts/argocd-fanout.json:3` `tracked_repos`
  GitHub floor, `build-charts.yaml:377` gh-pages `PUBLISHED_INDEX`
  fallback, Renovate `RENOVATE_GITHUB_COM_TOKEN`.
- No hand-bumped chart versions or image tags; no `kubectl apply` from
  this repo; no live annotation patch without the explicit-confirmation
  decision in Open questions Q1.

## The two flips (re-verified in this worktree, base 60bae793)

"Pointing at" is two independent flips, and only the second is repo-visible:

1. **Git sources** — annotation-only, zero repo files. The appsets
   hard-code no host; the four rendered sources read cluster-secret
   annotations (`services.repo`, `values.repo`, `chart.repo`, and
   `services.<cat>.customValuesUrls` when present). Census re-verified:
   `rg -n 'github\.com/OwnYourIO' services charts` hits only the two PAT
   clone scripts above plus one prose comment
   (`services/home/prod/values.yaml:1162`). A repo commit can never prove
   this flip; only a live read-back can.
2. **Helm chart source** — repo-visible: the `# renovate: … registryUrl=`
   annotation + `baseChartVersion` generator default in each
   `templates/appset.yaml`, the `repository:` pins (active and commented)
   in `services/*/prod/values.yaml`, and `Chart.yaml`/`Chart.lock`
   internal deps (home only among the five).

**Bump-then-flip ordering law** (every cluster chunk): first verify the
target `chart@version` exists in the forge index by anonymous read
(`#251` method); only then flip the repository/`registryUrl` and bump the
pin to a verified stamp. A pin that the forge index never published
(e.g. `base@1.0.198`, `external-secrets-bitwarden@1.0.10`) is jumped to
the latest verified forge stamp — never left pointing at a repo that
cannot serve it. Commented pin pairs flip URL only, versions unchanged
(infra precedent); active pins bump. The `customValuesUrls` example
comment at each `appset.yaml:61` is documentation, not a source — leave
it (infra precedent).

**Initial Deployment**: no `charts:` entry and no `revision:` edit
applies. The deployable is the `services/<cat>/prod/templates/appset.yaml`
itself (the `<cat>-appset` ApplicationSet, rendered from `services.repo`
at `main`) — a branch's appset change is invisible until it merges to
`main`. So the live half of every chunk gates on merge-to-`main` first,
then the annotation patch, then read-back. `agent-deploy`'s step-3
`revision:` edit is a no-op for this ticket; the first-PR step still
applies on `-pr` runs.

**Live read-back** (per cluster, `readonly-<cluster>-kubernetes`
`resources_get Application <cat> default`): all four sources — `services`
ref, `values` ref, path source, and `chart: base` — show the forge
`repoURL`s and the expected `targetRevision`, and the Application is
Synced/Healthy. The readonly tier cannot read ArgoCD cluster secrets
(2026-10-21 friction precedent), so read-back is via the rendered
Application, never the cluster secret. Forge clone access is assumed
anonymous — verify per cluster, per flip (Q3).

## Commands

Run from the worktree root. Helm is `v3.16.4+g7877b45` (verified 2027-01-01)
at `$HOME/.local/bin` — export `PATH=$HOME/.local/bin:$PATH` first.

- census: `rg -n 'ownyourio\.github\.io|github\.com/OwnYourIO' services charts`
  — per cluster, every load-bearing hit classified (appset `registryUrl`,
  values pin, `Chart.yaml`/`Chart.lock`) and flipped or explicitly
  excluded; the `:61` example comment and prose comments are the only
  permitted survivors.
- forge index (anonymous, per pin, before any flip):
  `curl -fsSL https://git.spencerslab.com/api/packages/curatedforest/helm/index.yaml`
  — assert `chart@version` present; `#251` also tarball-fetched. Record
  the stamp chosen per chart in the chunk's commands_run.
- home deps: `export PATH=$HOME/.local/bin:$PATH; helm dependency update services/home/prod`
  then `helm lint services/home/prod` (warning-only baseline: icon
  recommended; missing-dep warning disappears after dependency update).
  Other clusters: `helm lint services/<cat>/prod` (warning-only baseline).
  Note: `services/*/prod/templates/appset.yaml` is not pure YAML
  (Go-template flow) — do not `yaml.safe_load` it; validate by diff + the
  suites below.
- `bash tests/base-appset-revision/surface.sh` — baseline PASS (6 ok,
  verified 2027-01-01); must stay PASS.
- `bash tests/renovate/chart-pin-extraction-guard.sh` — baseline RED at
  g3 `services/gpu/prod/values.yaml:467` only (verified 2027-01-01).
  Do not fix it here; a chunk passes by showing no NEW failures versus
  that baseline (later legs unrun in baseline — record full output).
- `bash tests/argocd-fanout/behavior.sh` — baseline RED at t15 only
  (32 ok; byte-lock vs the `tracked_repos` rename, verified 2027-01-01).
  Pre-existing and unrelated; do not fix it here.
- live read-back: `readonly-<cluster>-kubernetes resources_get Application <cat> default`
  — four sources + Synced/Healthy, before and after the patch.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | infra residual: drop the stale `services.infra.baseChartVersion` annotation (live 2026.12.10 → repo default 2026.12.15) | S | 1 | [] | — |
| C02 | proxy-local repo alignment: flip the appset `registryUrl` + commented pins to forge; prove `base@1.0.202` (or bump) | M | 1 | [] | Independent of C01 (repo-only, live already flipped). Runs in wave 1 alongside C01; read-back confirms no live change needed. |
| C03 | gpu flip: base bump off never-on-forge `1.0.198` + pin flips + live annotation patch + read-back | M | 2 | [C01] | Highest-risk first: annotation-patch + read-back method must be proven on infra's residual before the first real live flip. |
| C04 | home flip: appset + values pins + `Chart.yaml`/`Chart.lock` internal deps + live patch + read-back | M | 3 | [C03] | Reuses the base-bump/read-back shape proven on gpu; home adds the `Chart.lock` digest work, so it follows the first full flip. |
| C05 | grow flip: appset + values pins (incl. active `external-secrets-bitwarden@1.0.10` bump) + live patch + read-back | S | 4 | [C04] | Active-pin bump shape proven on home; run in id order within wave 4. |
| C06 | media flip: appset + values pins (incl. active `external-secrets-bitwarden@1.0.10` bump) + live patch + read-back | S | 4 | [C04] | Same shape as C05; run in id order within wave 4. |
| C07 | monitoring flip: appset + values pins (incl. active `external-secrets-bitwarden@1.0.10` + `exporter-mikrotik@1.0.25`) + live patch + read-back | S | 4 | [C04] | Same shape as C05/C06, plus one extra active pin to verify; run in id order within wave 4. |

## Wave order

1. C01, C02 (independent; run in id order)
2. C03
3. C04
4. C05, C06, C07 (independent of each other; run in id order — each
   read-back gate must pass before the next starts)

Each chunk's live half gates on: repo half merged to `main` → forge-index
verification of every new pin → annotation patch (Q1 ownership) →
read-back. A failed read-back stops the wave; do not start the next
cluster on a red read-back.

## Risks / assumptions

- No chicken-and-egg: Forgejo is hosted on infra, already flipped and
  Synced (owner ruling 2027-01-01).
- Anonymous Forgejo clone access is assumed (Q3) — a non-anonymous
  read would break every ArgoCD source at once; verify per cluster.
- The live `baseChartVersion` annotation may override a freshly bumped
  repo default on any cluster (infra: 2026.12.10 live vs 2026.12.15 in
  repo; #493's post-merge owner leg). Dev must read the live value in
  the pre-flip read-back and drop/update the annotation in the same
  patch, or the bump never takes effect.
- `customValuesUrls` presence varies per cluster; flipping an absent
  annotation is a no-op, flipping a present one wrong breaks values
  loading. Pre-flip read-back decides; never invent an annotation.
- Commented pin pairs are Renovate-tracked templates, not live pins —
  flipping their URL without a version change is correct; uncommenting
  or version-bumping them is not.
- The two baseline-red suites (guard g3, fanout t15) must not be
  "fixed" by touching unrelated code; they are recorded friction.

## Open questions

- **Q1 (admin-tier patch ownership).** Who patches the cluster-secret
  annotations (`services.repo`/`values.repo`/`chart.repo`/
  `services.<cat>.baseChartVersion`/`services.<cat>.customValuesUrls`)?
  — best guess taken: dev patches under ONE explicit user confirmation
  at the plan-approval round covering all clusters (admin-*
  kubernetes), with a per-cluster read-back gate before moving on; if
  the user prefers owner-only, every chunk degrades to recorded owner
  legs (exact patch text in the chunk) and no chunk is marked done on
  repo work alone. — impact: determines whether chunks can complete
  end-to-end or stop at the live half; the #251/#493 precedent was
  owner-run, so this is the single decision the whole plan rests on.
- **Q2 (base stamp choice).** Which forge stamp do the five
  `baseChartVersion` defaults land on? — best guess taken: the latest
  `base` stamp present in the forge index at chunk time, floored at
  `2026.12.15` (first stamp with the `redisSecretInit` fix, #492/#493);
  `1.0.202`/`1.0.198` are never used as the target. — impact: a stale
  pick reintroduces the redis-secret-init race; a pick above the
  published index breaks the cluster. Dev records the evidence per chunk.
- **Q3 (anonymous access).** Is Forgejo anonymous-read confirmed for
  ArgoCD's clone path on each cluster? — best guess taken: yes (owner
  ruling 2027-01-01 "assume anonymous, verify per cluster after each
  flip"); dev verifies after each patch and reports any auth failure
  immediately instead of proceeding. — impact: if wrong, every flip
  breaks sync at once; the per-cluster read-back gate is the containment.
- **Q4 (run mode).** The launch message gives models but no `local`/`-pr`
  flag. — best guess taken: `-pr` (board-family default; first PR after
  Planning, no `revision:` edit applies — see Initial Deployment above).
  — impact: only affects push/PR handling; the merge-to-`main` gate
  before any live patch applies either way.
- **Q5 (proxy-local base).** Does proxy-local keep `baseChartVersion:
  1.0.202` with only the `registryUrl` flipped, or bump to a forge
  stamp like the others? — best guess taken: keep `1.0.202` iff it is
  present in the forge index (verified for infra in #251), else bump to
  the latest verified stamp; live read-back decides. — impact: if
  `1.0.202` is absent from forge, a URL-only flip breaks proxy-local.