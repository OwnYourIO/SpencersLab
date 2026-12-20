# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- ...

## Decisions
- 2026-12-19 plan: Fix posture = card option 1 (unauthenticated SMTP — comment out `SMTP_USER`, keep `SMTP_HOST`/`SMTP_PORT` on the internal `smtp-relay-mail`), carried as best guess with owner confirmation in batched round Q2. Rejected: option 2 (authenticated, `SMTP_PWD` via ExternalSecret+Bitwarden) — needs an owner-minted Bitwarden entry and a data-entry wiring the plan cannot assume; left as a replan leg if chosen. Rejected: leaving the half-pair in place — the 4.18.0 validator crash-loops the process.
- 2026-12-19 plan: One S chunk (C01), single-file chart edit; validations chart-scoped (`helm lint` + `helm template charts/rallly`) per the `-pr` run brief. Rejected: splitting test/fix into separate chunks — one cohesive subsystem, no interface consumers.
- 2026-12-19 plan: `Chart.yaml` untouched — the pre-existing `appVersion: v4.5.14` vs image tag `4.18.0` drift is Renovate-owned (no hand bumps, repo hard rule) and out of scope for a startup-validator fix.
- 2026-12-19 plan: Type taken as `bug` (slug best guess; Type checklist unchecked) — naming-only impact, confirmed in batched round Q1.
- 2026-12-19 human: batched-round outcome — Q2 answered option 1 (unauthenticated SMTP, chart-only; C01 stands as drafted); Q1 not explicitly selected, best guess `bug` stands with no surface renames (frozen-history law). plan_status → approved; no further questions.
- 2026-12-19 human: Q3 ruling — adapt now, in the managed way: research aislop's sanctioned reconciliation mechanism for the ExternalSecret→Bitwarden secret-template pattern (config-level exclusion in `.aislop/config.yml` vs inline suppression comment) and apply it as recorded chunk C02; prefer the durable config-level exclusion where aislop supports it. Context: CI quality-gate RED on pre-existing template key-names (secret-rallly.yaml:17/:47), not locally reproducible (identical aislop@0.20.0 ci --changes exits 0). Rejected: accept-as-false-positive with the red standing (owner chose to fix, not absorb); per-line suppression as first choice (less managed than a config exclusion).

## Deferred
- ...