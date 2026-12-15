# Findings — external-dns chart 1.23.0 → 1.24.0 (app v0.23.0 → v0.24.0)

Research for PR #95 (https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/95), dated 2026-12-14. Card: [AD-223 · cf-223-dep-external-dns-v1-24-0](https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/j9qiAd8hbAhQHsAoM)

## Round 1 — changelog source

- Upstream is `github.com/kubernetes-sigs/external-dns`, GitHub-Releases-only: no CHANGELOG.md (404 at both the chart tag and master); chart releases carry structured bodies (Added/Changed/Contributors) and are tagged `external-dns-helm-chart-<version>`.
- This repo's renovate.json `sourceUrl` rule for the dep landed 2026-12-14 (commit `4afd0c037`) — 24 days AFTER this PR opened (2026-11-20) — which is why the PR body has no Release Notes section at all.
- Embedded notes are unreachable under the current tag shape: Renovate 45.28.5's exact-match release matcher (`release-notes.ts`) requires a single separator between dep name and version, and the `-helm-chart-` infix defeats it → compare-links-only ceiling (the wekan/cf-166 class, NOT the AD-214 tag-family-match class). `extractVersion` is not a safe bridge: it empties the lookup and the update PR itself disappears (the AD-207 trap).
- Per the owner's note (prefer an existing changelog source over reconstructing manually): the utilization path is the link-only `changelogUrl` added to the same rule (commit `5dee38fed`, 2026-12-14) → https://github.com/kubernetes-sigs/external-dns/releases — PR-body link rendering, zero lookup impact. Embedded notes would require an upstream chart-tag-shape change (an upstream ask, not a repo one).

## Round 2 — version change

- Pin surface is `services/proxy-local/prod` Chart.yaml + Chart.lock only — no Dockerfile or version-pinned test consumes the chart's image.
- **PR #95 is incomplete as it stands:** it touches Chart.yaml only, while the two prior external-dns bumps (`10fb60401`, `02254db7d`) updated Chart.yaml + Chart.lock together. Merging unmodified leaves Chart.lock at 1.23.0 with a stale digest — a `helm dependency build` mismatch.
- Only genuine touch: the bundled `DNSEndpoint`/`DNSRecord` CRDs gain admission validation (upstream #6620). This repo runs `sources: [ingress, crd]` with DNSEndpoint, defines zero DNSEndpoint CRs, and the CRD apiVersion is unchanged at the 1.24.0 tag — the one unverified piece is existing cluster objects (the readonly MCP is RBAC-denied from listing them).
- Everything else is inert or benign here: webhook securityContext hardening (no webhook sidecar), Gateway API v1 + provider changes (unused providers), `.Metadata` deprecation (no `--fqdn-template`), `$KUBECONFIG` handling (no `--server` arg), endpoints-without-targets skip (stability fix — favors the bump). No CVE-flagged fixes in v0.24.0.
- Keep the `annotationPrefix` pin (2026-10-25 outage guard); the 1.24.0 chart default stays null, so the override keeps applying.

## Recommendation: NEEDS REVIEW

Merge only after both human legs pass: (a) Chart.lock refresh — a Renovate re-run refreshes both files, or `helm dependency update services/proxy-local/prod` + commit (Renovate owns the bump; no hand-bump); (b) `kubectl get dnsendpoints.externaldns.k8s.io -A` returns clean (MCP RBAC-denied, so this is a human leg). Upstream's playbook recommends a `--dry-run=true` first pass for v0.24.0. Upside is modest (stability fix + hardening, no urgency driver); risk is low once both legs pass.
