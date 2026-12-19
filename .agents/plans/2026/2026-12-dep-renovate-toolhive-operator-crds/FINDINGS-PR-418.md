# Consumer assessment: toolhive-operator-crds 0.80.0 → 0.81.0 (Renovate PR #418)

**Verdict: safe to merge** (low risk) — with the #417 pairing note below. Merge is human-owned.

Assessed 2026-12-18 against live PR reads (readonly-forgejo, PR #418 head `94ddc6bede`, PR #417 head `d48dc692c8`, both open and mergeable) and a live upstream compare `v0.80.0...v0.81.0`.

## Evidence

- **PR scope is exactly two files.** #418 touches `charts/hivetools/Chart.yaml` (crds pin `0.80.0` → `0.81.0`; the `toolhive-operator` dependency stays at `0.80.0`) and `charts/hivetools/Chart.lock` (matching lock version + regenerated digest `sha256:24ab50af…` and generated stamp). Nothing else in the repo moves.
- **The changelog ladder is at its ceiling — no renovate config change.** The AD-230 toolhive rule (`renovate.json`, matchDepNames-keyed `sourceUrl: https://github.com/stacklok/toolhive`) demonstrably works: PR #418's body already embeds the full v0.81.0 release notes (30-change "What's Changed" list, compare link v0.80.0...v0.81.0). The standing add-without-asking changelog-source policy does not fire — there is no missing source rule — and no `changelogUrl` (redundant second link, AD-214/AD-235) or `extractVersion` (unsafe, AD-207) is warranted. Verified: exactly one toolhive packageRule exists, with both dep names in `matchDepNames`.
- **No repo test or floor breaks.** Zero exact-version pins exist under `tests/` for this dep; `tests/services/forgejo-mcp.sh` t10 asserts only the `>=0.63.0` floor (`OPERATOR_FLOOR='0.63.0'`, the ToolHive #6684 tool-filter fix), and the matching `services/infra/prod/values.yaml` floor comment is intact. 0.81.0 is well above the floor.
- **Release contents are operator-runtime + one additive CRD.** The v0.81.0 changes (OAuth provider migration to Authelia, auth-server audit events, WAG token lifetime, proxy/proxy-transport hardening, vMCP scope-authorization settings #7446) land in the operator binary — which this chart consumes only through the separate `toolhive-operator` pin (#417). The CRD chart itself changes once, additively (below).

## CRD delta

Upstream compare `v0.80.0...v0.81.0`, filtered to the chart paths: within `deploy/charts/operator-crds/` the ONLY changed CRD is `toolhive.stacklok.dev_virtualmcpservers.yaml` (+388/−2, plus its template — the vMCP scope-authorization settings from #7446) and chart metadata/README/doc regen. The two CRDs this fleet's hivetools actually serve — `mcpservers` and `mcptoolconfigs` (the forgejo-mcp t10 path) — are untouched. The delta is purely additive and lands on a CRD type this fleet does not deploy.

## Skew read and #417 pairing

**Operator 0.80.0 + CRDs 0.81.0 is safe** to run on this skew: the CRD delta is additive on a CRD type this fleet does not deploy, and no existing CRD schema changes. PR #417 (`toolhive-operator` 0.80.0 → 0.81.0) is also open and mergeable, so the pair converges when both merge — the operator features above (auth migration, audit events) only arrive with #417. Merge order and whether to merge the pair together or one at a time is a human decision; this assessment records the skew facts, it does not prescribe an order.

## Precedent

Same shape as AD-229 (toolhive-operator-crds v0.79.1): findings ride the PR comment, no repo code change, merge is human-owned.
