# .forgejo `runs-on:` labels are lab-routing labels — github-runners dep updates are inapplicable

AD-226, 2026-12-14 (Renovate PR #80 "Update dependency ubuntu to v26" disposition).

The `runs-on:` values in `.forgejo/workflows/` are **Forgejo runner-routing
labels** resolved against the lab's self-hosted runner pool declared in
`charts/forgejo-runner/values.yaml` — not GitHub-hosted runner selectors.
Renovate's `github-runners` datasource and GitHub's hosted-runner label
vocabulary (the `github-actions` manager's read of `runs-on:`) are therefore
categorically inapplicable to this repo: a "ubuntu to vN" Renovate PR against
these labels is a misfire (PR #80 is the precedent — no lab runner advertises
`ubuntu-26.04`, and merging would strand every Forgejo CI job unschedulable).

The guard is the `github-runners` hold packageRule in `renovate.json`
(`matchDatasources: ["github-runners"], enabled: false`, AD-226). A real
Ubuntu-generation migration would be a feat-scale project: rebuild
`containers/forgejo-runner` on a new base, update the values.yaml label set,
and re-point the workflow labels plus their suites in one coordinated change —
never a Renovate label bump.