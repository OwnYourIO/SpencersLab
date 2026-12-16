# RESEARCH.md — AD-243: privatebin/nginx-fpm-alpine 2.1.0 → 2.1.1 (Renovate PR #23)

Researched 2026-12-15 by `agent-research` (storm method + global GitHub/Docker Hub fetches + readonly-home-kubernetes live check).

## TL;DR

1. **PR #23 is ALREADY MERGED** — commit `073bcb12b` (2026-12-14 15:22 UTC) landed `2.1.0 → 2.1.1` in `charts/privatebin/values.yaml`; main (and this worktree) is already at `2.1.1`.
2. **Round 1 (changelog source): solved and already shipped.** renovate.json carries a `sourceUrl` rule (added by cf-166 #279) pointing at `github.com/PrivateBin/PrivateBin`; tag families match exactly, so Renovate **embeds** the v2.1.1 release notes in the PR body (they are there). No further config needed.
3. **Round 2: the bump itself is a safe security patch** — 3 GHSA advisories fixed, zero breaking changes, zero migration steps.
4. **BUT the chart config is broken and the live service is DOWN.** `conf.php` pins `template = "bootstrap-dark"`, a template **removed in 2.1.0** (Bootstrap-3 family gone; only `bootstrap5.php` ships). Both live pods are in **CrashLoopBackOff** (755 / 3524 restarts) with `Uncaught Exception: Template bootstrap-dark not found in file /srv/tpl/bootstrap.php!` on every probe.
5. **Recommendation: NEEDS CONFIGURATION CHANGE** — not to the version pin, but to `charts/privatebin/values.yaml`: `bootstrap-dark` → `bootstrap5` (see Open questions for the dark-theme preference). The research-only loop ends at Review; the fix + deploy is a follow-up card.

## Current state on main (verified in-repo)

- `charts/privatebin/values.yaml:6` — `tag: 2.1.1  # Latest stable version` (pin).
- Pin history: `b9daae19f` bumped `2` → `2.1.0` on **2026-10-24**; `073bcb12b` (PR #23) bumped `2.1.0` → `2.1.1` on **2026-12-14**. PR #23's body already carries the embedded Release Notes section (source: `git show 073bcb12b`).
- `renovate.json` ~line 486: packageRule `matchPackageNames: ["privatebin/nginx-fpm-alpine"]`, `sourceUrl: https://github.com/PrivateBin/PrivateBin`, description "the image carries no OCI source label". Added by cf-166 (#279, 2026-12-14; `git log -S`).
- No top-level `fetchChangeLogs` in renovate.json (only a `matchUpdateTypes: ["digest"]` rule sets `off` — irrelevant here); default `pr` applies.

## Round 1 — External changelog source

**Q: Does the upstream maintain a changelog? Where does its source live?**
Yes, two layers:
- **Application repo: `github.com/PrivateBin/PrivateBin`** — maintains `CHANGELOG.md` at HEAD (the PR body's anchor `CHANGELOG.md#211-2026-11-04` resolves there) **and** GitHub Releases tagged with bare semver (`2.1.1`, no `v` prefix — verified via `api.github.com/repos/PrivateBin/PrivateBin/releases`: `tag_name: "2.1.1"`, published 2026-11-04).
- **Image-build repo: `github.com/PrivateBin/docker-nginx-fpm-alpine`** — the Dockerfile/resources repo for the Docker Hub image (Docker Hub repo description: "This repository contains the Dockerfile and resources needed to create a Docker image…"). It tracks Alpine-level rebuilds, not app releases. Pointing Renovate at the **app** repo is the correct choice — app changelog is what matters for the bump decision.

**Q: Is the source repository accessible?**
Yes — public GitHub, releases API reachable (fetched directly during this research).

**Q: Could Renovate fetch/embed changelogs for this dep (this repo's renovate.json)?**
It already does. Three conditions all hold:
1. `sourceUrl` override present (the image manifest carries no OCI source label, so the rule is load-bearing — same class as the AD-207/postiz rules around it).
2. **Tag families match exactly**: docker tag `2.1.1` == GitHub release tag `2.1.1` (and == CHANGELOG anchor) — no `extractVersion` bridge needed (contrast AD-207's `unified-vulkan-N` vs `vN` mismatch, which capped that dep at link-only).
3. GitHub Releases + CHANGELOG.md both exist at the matching tag.
Empirical proof: PR #23's merged body contains the full embedded Release Notes block.

**Q: What would the config look like concretely?**
Already shipped — nothing to add. Per the standing add-without-asking policy: the rule exists, so no action. Explicitly **not** needed: `changelogUrl` (redundant second link when embedding works — the AD-214 precedent), `fetchChangeLogs` (default `pr` already on), `extractVersion`/`versioning` (tags parse as plain semver and match).

**Round 1 verdict: gap closed, no work.**

## Round 2 — Version change analysis (2.1.0 → 2.1.1)

Patch release, published 2026-11-04, titled "Fix SVG attachment preview, sizelimit circumvention & Markdown attribute vulnerabilities". Full bullet list is embedded in PR #23's body (authoritative); grouped:

### Security fixes (the reason to merge — all three directly relevant to this instance)

| Advisory | Issue | Relevance to SpencersLab |
|---|---|---|
| GHSA-6vvp-q86m-cp8q | SVG attachment previews could sanitize into markup enabling same-origin script execution when opened in a new tab; now data-URL based | Instance is publicly reachable (`services/proxy-local/prod/values.yaml:225` → `target: privatebin`) with `fileupload = true` — real exposure |
| GHSA-9rmv-j9gp-6vc5 | `sizelimit` circumvention: only `ct` was checked while `adata` was stored/served unbounded → disk-filling DoS | Chart sets `sizelimit = 10485760` (10 MiB) and `fileupload = true` — the DoS path this fixes is exactly the enabled feature |
| GHSA-c4gc-8mcm-hh65 | The 2.1.0 Markdown-sanitization fix was ineffective (`USE_PROFILES` discarded `ALLOWED_ATTR`); CSS classes/inline styles still strippable | 2.1.1 is the release that actually completes the 2.1.0 fix — staying on 2.1.0 keeps a known-broken security patch |

Plus a backward-compatible correctness fix: passwords above U+00FF were truncated before key derivation; now UTF-8 encoded, **existing documents remain readable**.

### Breaking changes / migrations

**None in 2.1.1 itself.** All entries are ADDED/CHANGED/FIXED; no update-procedure section (unlike 2.1.0, which had one). One new option, `discussionrequireauthenticatedids`, defaults to **false** — older comments without authenticated IDs are still accepted and shown; enabling it is optional hardening, not required.

All conf keys the chart uses (`name`, `discussion`, `opendiscussion`, `password`, `fileupload`, `burnafterreadingselected`, `defaultformatter`, `syntaxhighlightingtheme`, `sizelimit`, `template`, `languageselection`, `languagedefault`) remain valid in 2.1.1's `cfg/conf.sample.php` (fetched at tag 2.1.1).

### HIGH-RISK finding: the `template` key — config broke at 2.1.0, service is down NOW

- The 2.1.0 release removed jQuery + the Bootstrap-3 template family; its release notes carried an explicit **Update procedure**: "key `template`: If set to `bootstrap` replace this with `bootstrap5`… Remove any of the `bootstrap` derived entries."
- The chart's `conf.php` sets `template = "bootstrap-dark"` (`charts/privatebin/values.yaml:38`, from commit `165949152` "Move to dark theme for privatebin", 2026-02-28 — the owner's dark-theme preference). `bootstrap-dark` is a Bootstrap-3-derived template.
- At tag 2.1.1, `tpl/` contains **only** `bootstrap5.php` (verified via GitHub contents API). `lib/View.php:53` maps any `bootstrap-*` name to `bootstrap.php`, which no longer exists → `View::draw()` throws `Exception: Template bootstrap-dark not found` (code 80) on **every request**.
- **Live evidence (readonly-home-kubernetes, 2026-12-15/16):** both `home-privatebin` pods in **CrashLoopBackOff** — `home-privatebin-5889b88db-mwghh` (38 h old, 755 restarts, the 2.1.1 rollout) and `home-privatebin-5f69c68765-jckvn` (7 d 9 h, 3524 restarts) — logs show `PHP Fatal error: Uncaught Exception: Template bootstrap-dark not found in file /srv/tpl/bootstrap.php! in /srv/lib/View.php:56` on every `kube-probe` GET → 500 → readiness failure → php-fpm terminated → crash loop. The service has been down since the 2.1.0-era rollout; the 2.1.1 PR did not cause it, it just rode along.

### Recommendation

**NEEDS CONFIGURATION CHANGES** — with the nuance that the *version bump* is safe-and-urgent (security), and the *config* is what needs fixing:

1. `charts/privatebin/values.yaml`: `template = "bootstrap-dark"` → `template = "bootstrap5"` (the only template 2.1.x ships; it is also the default). This is a config change a dev chunk must make; the pod crash-loops until it lands, so it is not optional polish.
2. Optional follow-up hardening (owner's call, not required): set `discussionrequireauthenticatedids = true` once all clients are 2.1.x.
3. No renovate.json work (Round 1 closed).
4. Since PR #23 is merged, the "safe to merge" question is moot; the actionable output is the template fix + redeploy (ArgoCD applies it — never kubectl).

## Contradictions / weighing

- **None material.** One timing note: the 2.1.0 bump merged 2026-10-24, but the older pod's age (7 d 9 h) suggests the crash-looping pod object was recreated ~2026-12-07; whether the outage started 2026-10-24 or ~2026-12-07 (e.g. node event, reschedule) is not established and does not change the fix. The restart counts (3524 over ~8 days ≈ one per ~3 min) are consistent with continuous probe-driven crash-looping for the pod's whole life.
- The PR body's "⚠️ Some dependencies could not be looked up" warning refers to the repo-wide Dependency Dashboard (other deps), not privatebin — privatebin's lookup clearly succeeded (notes embedded, tag bumped).

## Implications for the plan

- The planner should treat this as a **config-fix ticket, not a bump-review ticket**: the bump is landed; the deliverable is the one-line `values.yaml` template change plus verification that the pod recovers (ArgoCD sync → pod Ready → HTTP 200).
- Validation for the fix: `helm lint charts/privatebin` + `helm template charts/privatebin`, then live pod/log check via `readonly-home-kubernetes` (no more `bootstrap-dark` exception; probes green).
- The dark-theme preference (commit `165949152`) is an owner concern the `bootstrap5` switch may regress — flag in the plan question batch, do not block the fix on it.

## Open questions (recorded per no-questions rule; best guesses carried)

1. **Q:** Switch `template` to `bootstrap5` and accept the light default, or chase a dark look (custom template / CSS)? **Best guess:** ship `bootstrap5` now to restore service; dark-theme restoration is a separate owner decision (the 2026-02-28 dark-theme commit shows the owner cared). **Impact:** cosmetic only; service restoration must not wait on it.
2. **Q:** Enable `discussionrequireauthenticatedids = true` in the same change? **Best guess:** no — keep the change minimal and mechanical; optional hardening goes in a follow-up if the owner wants it. **Impact:** none on function (default false preserves old-comment compatibility).
3. **Q:** Was the outage noticed/reported earlier (it predates this card)? **Best guess:** not via this card's channel; irrelevant to the fix. **Impact:** none.

## Adjacent

- `charts/privatebin/Chart.yaml` consumes the upstream helm chart from `privatebin.github.io/helm-chart` (source: `github.com/PrivateBin/helm-chart`, referenced by the Docker Hub K8s section). The template fix lives in our `values.yaml` override, not upstream.
- The `sourceUrl`-without-OCI-label pattern now covers postiz-app, privatebin and playwright-mcp side by side in renovate.json — a third instance of the cf-166 class; no new pattern to extract.
- The dependency-management skill's "Known findings" could gain a privatebin entry (tag families match → embedded notes; template-family removal is the config-break class to grep for on major/minor bumps of web-app images). Left for the coordinator/dev leg — research role writes only RESEARCH.md.