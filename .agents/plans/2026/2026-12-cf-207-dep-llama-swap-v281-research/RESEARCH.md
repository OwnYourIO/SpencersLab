# RESEARCH — cf-207 / AD-207: llama-swap image bump `unified-vulkan-266` → `unified-vulkan-281` (Renovate PR #240)

Research run: 2026-12-11, `agent-research` (fresh session, storm method — survey → perspectives → grounded interviews → source-merged findings). Intermediates (release JSON, schema dumps, image manifests, Renovate source) kept in `/tmp/opencode/cf207/` per the launch rule (no file edits outside this RESEARCH.md). Every external claim carries a source URL; verified facts are marked, inferences are marked.

Prior art read first: the lab's own **cf-166** Renovate-release-notes research (`.agents/plans/2026/2026-12-cf-166-feat-renovate-release-notes/RESEARCH.md`, on branch `origin/cf-166-feat-renovate-release-notes`, NOT merged to main) — it already established the Renovate changelog-fetch mechanics for this Forgejo-hosted lab and explicitly lists `llama-swap → mostlygeek/llama-swap` as a candidate. This run re-verifies its load-bearing claims against the **currently deployed Renovate 45.28.5** (cf-166 was verified against 44.181.5) and against live upstream data.

---

## TL;DR (≤5 lines)

1. **Current pin = `unified-vulkan-266`** at `charts/llama-swap/values.yaml:1007` and `containers/strata/Dockerfile:52`; PR #240 moves both to `unified-vulkan-281` — a 15-release jump (v267…v281, 2026-10-26 → 2026-12-11).
2. **Round 1:** upstream DOES maintain a changelog (root `CHANGELOG.md` + per-release `changelog/vNNN.md` + rich GitHub Releases) and the repo is public — but Renovate produces **no Release Notes** for this dep today, and a structural version-string mismatch (`unified-vulkan-281` vs GitHub tag `v281`) blocks the matcher **even with a correct `sourceUrl`**.
3. **Round 2:** the config schema is **backward-compatible** (zero removals, zero new required fields; `peers` even relaxed) — **no config change is required** for the upgrade to function, and the `/usr/local/bin/llama-swap` binary path the strata Dockerfile harvests is stable across both versions.
4. **Recommendation: NEEDS REVIEW** — functionally compatible, but the bundled llama.cpp moved (re-audit the chart's flags per the repo's own practice), a version-pinned chart test goes stale, and v278 changed `/metrics`. Upside: v277 security fix + v280 LiteLLM loading-state fix.

---

## Current pin — established first (the card's "find current" requirement)

- **Chart pin:** `charts/llama-swap/values.yaml:1005-1007` — `repository: ghcr.io/mostlygeek/llama-swap`, `tag: unified-vulkan-266`, with the inline `# renovate: datasource=docker depName=ghcr.io/mostlygeek/llama-swap` annotation. (verified, read in-repo)
- **Second pin:** `containers/strata/Dockerfile:52` — `FROM ghcr.io/mostlygeek/llama-swap:unified-vulkan-266 AS supervisor`; line 119 harvests `COPY --from=supervisor /usr/local/bin/llama-swap /usr/local/bin/llama-swap`. (verified, read in-repo)
- **PR #240 diff** (branch `origin/renovate/ghcr.io-mostlygeek-llama-swap-281.x`, merge-base `92eae298c`): exactly those two lines change, `unified-vulkan-266` → `unified-vulkan-281`. The PR body's Updates table shows two rows (chart values + Dockerfile "stage"), confirming Renovate caught both pins. (verified via `git diff`)
- **No other live pins.** A repo-wide sweep for `mostlygeek/llama-swap` image/FROM/tag references outside tests/evidence/archived-workflows returns only the two files above. (verified)
- **Tag family note:** the "v281" in the PR title/branch is Renovate's shorthand for the release number; the actual image tag is `unified-vulkan-281`. GHCR publishes **no plain `v281` tag** for this repo — only variant tags (`unified-vulkan-N`, `unified-cuda-N`, `cpu`, `rocm`, …). (verified: GHCR tags/list — 6,943 tags, zero `^v\d+$`)
- **Versioning rule:** `renovate.json` packageRules scopes this dep to `versioning: "regex:^unified-vulkan-(?<major>\d+)$"` (the built-in docker versioning can't parse the tag). That rule is why Renovate proposes the bump at all. (verified, read in-repo)

---

## Round 1 — External changelog source investigation

### Summary

A viable changelog source **exists upstream** (GitHub Releases + a real `CHANGELOG.md` + a per-release `changelog/` package), and the lab already has the machinery (a GitHub donor token + the cf-166 `sourceUrl` packageRule pattern). **But** two independent problems keep PR #240 note-less today: (a) Renovate resolves the dep's `sourceUrl` to the **wrong repo** (`ggml-org/llama.cpp`, not `mostlygeek/llama-swap`) from a stray OCI label, and (b) even with the correct `sourceUrl`, the docker version string `unified-vulkan-281` can never match the GitHub release tag `v281` under Renovate 45.28.5's matcher. Fixing (a) alone is insufficient; a version bridge is required, and that bridge needs empirical validation.

### Findings (each with its source)

**R1.1 — Upstream maintains a changelog. VERIFIED.**
- Root `CHANGELOG.md` exists: https://github.com/mostlygeek/llama-swap/blob/main/CHANGELOG.md
- A `changelog/` directory holds per-release markdown (`v200.md` … `v281.md`, 85 entries) packaged as an importable Go package (`changelog.go` with `Versions()/Latest()/Get()`) — added in v272 ("changelog: make into package"). Source: https://github.com/mostlygeek/llama-swap/tree/main/changelog + the v272 release note.
- GitHub Releases carry rich, hand-written bodies (verified by fetching all 15 in-range releases — see Round 2). Source: https://api.github.com/repos/mostlygeek/llama-swap/releases

**R1.2 — Source repository is accessible. VERIFIED.**
- `github.com/mostlygeek/llama-swap`, public, default branch `main`, actively pushed (last push 2026-12-11). Homepage `https://llama-swap.ai`. Source: https://api.github.com/repos/mostlygeek/llama-swap
- Releases API reachable unauthenticated for reads (used throughout this run).

**R1.3 — Renovate produces NO Release Notes for this dep today. VERIFIED (empirical).**
- PR #240's body (fetched from the Forgejo API) has **no `### Release Notes` section** — only the Updates table, config block, and rebase checkbox. Source: https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/240
- The running Renovate is **45.28.5** (decoded from the PR body's `<!--renovate-debug:...-->` footer: `createdInVer/updatedInVer = 45.28.5`). cf-166's mechanics research was against 44.181.5; the load-bearing facts below were re-verified against the 45.28.5 tree.

**R1.4 — Renovate resolves the dep's `sourceUrl` to the WRONG repo (`ggml-org/llama.cpp`). VERIFIED.**
- PR #240's Updates table links the dep as `[ghcr.io/mostlygeek/llama-swap](https://github.com/ggml-org/llama.cpp)` — i.e. Renovate holds `sourceUrl = https://github.com/ggml-org/llama.cpp` (llama.cpp's upstream, not llama-swap's).
- Mechanism: the docker datasource reads `sourceUrl` from the `org.opencontainers.image.source` / `org.label-schema.vcs-url` label of the **latest-stable** tag (source: https://github.com/renovatebot/renovate/blob/45.28.5/lib/modules/datasource/docker/index.ts L1290-1320 + readme https://github.com/renovatebot/renovate/blob/45.28.5/lib/modules/datasource/docker/readme.md).
- The `unified-vulkan-266`/`-281` manifests carry **no source label** (only `org.opencontainers.image.version: 24.04`) — verified by pulling both image configs from GHCR. But the **`cpu` tag** in the same repo carries `org.opencontainers.image.source: https://github.com/ggml-org/llama.cpp`, `title: llama.cpp`, `version: b13186` — a leaked llama.cpp-base label. Renovate's latest-stable label resolution lands on that value. (verified: GHCR manifest/config pulls; the exact tag `findLatestStable` selects is inferred, the resulting sourceUrl is verified from the PR body.)
- Renovate's curated `source-urls.json` has **no** llama-swap/mostlygeek entry (verified: https://github.com/renovatebot/renovate/blob/45.28.5/lib/data/source-urls.json — 10 entries, none matching), so the wrong URL is label-derived, not curated.
- Consequence: the changelog fetcher (if it ran) would query `ggml-org/llama.cpp`, whose releases are tagged `b####` — never matching `unified-vulkan-###`.

**R1.5 — Even with the CORRECT sourceUrl, the version strings cannot match. VERIFIED (source-level).**
- Renovate 45.28.5's release-notes matcher (`getReleaseNotes`, https://github.com/renovatebot/renovate/blob/45.28.5/lib/workers/repository/update/pr/changelog/release-notes.ts L174-248) tries, in order:
  1. `getExactReleaseMatch` — filters releases whose `tag.endsWith(version)` then regex-matches a name pattern. `version` = `unified-vulkan-281`; GitHub tags are `v281` → `endsWith` fails → empty candidate set.
  2. Fallback: `r.tag === version` (`v281 === unified-vulkan-281`? no), `r.tag === 'v'+version` (`v281 === vunified-vulkan-281`? no), `r.tag === gitRef` / `'v'+gitRef` (gitRef unset for the vulkan tags). No match.
  3. `extractVersion` path — only runs if `config.extractVersion` is set (it is not for this dep), and even then it extracts from `r.tag` and compares to `version`; no regex can extract `unified-vulkan-281` from `v281`.
- **Bottom line:** the docker tag family (`unified-vulkan-N`) and the GitHub release-tag family (`vN`) are structurally different strings; no current matcher path bridges them. This is the same class of failure cf-166 round-2 found for wekan (tag-vs-version mismatch ⇒ no section at all, not even compare links).
- **Correction to cf-166:** cf-166 round-1 listed `llama-swap → mostlygeek/llama-swap (tags unified-vulkan-278 match … tag-equality via fallback r.tag === version)`. That claim is **wrong** — `r.tag === version` requires a GitHub tag literally equal to `unified-vulkan-278`, and no such tag exists (verified: `git/ref/tags/unified-vulkan-281` → 404; GitHub tags are `v281`-style only). cf-166's own round-2 wekan finding (tag mismatch ⇒ no section) is the correct precedent here.

**R1.6 — What a fix would look like (and its cost).**
- The sanctioned lever (cf-166, schema-verified for 44.x; `sourceUrl` is a packageRules option in 45.x too) is a packageRule pointing `sourceUrl` at `https://github.com/mostlygeek/llama-swap`. The lab's donor GitHub token is already wired (cf-166: "GitHub donor token (wired ✓)"; github.com changelog fetches need it because GitHub blocks unauthenticated GraphQL).
- **But** that alone does not produce notes (R1.5). A version bridge is required. The plausible lever is `extractVersion` (e.g. reduce `unified-vulkan-N` → `N` so the matcher's `v${version}` fallback hits `vN`) — **but** this interacts with the existing `versioning` regex and with how Renovate reconstructs the tag on write-back, and was **not verified live** here. It needs `validate_config` + a live dry-run before anyone relies on it. (inference — flagged UNVERIFIED)
- Low-effort alternative: `changelogUrl` (packageRules option) adds a **link-only** `[changelog]` reference to the PR body without fetching/embedding notes (source: https://docs.renovatebot.com/configuration-options/#changelogurl + cf-166 Q2). This would at least surface the releases page on every llama-swap PR.
- `fetchChangeLogs` needs **no** change — it defaults to `pr` (fully enabled) in 44.x/45.x; the repo sets nothing and already runs `pr` (cf-166 Q1). The card's premise that `fetchChangeLogs` might be "off" does not hold for this version.

### Round 1 bottom line

**A viable external changelog source exists and is accessible, but Renovate cannot currently embed it for this dep, and a correct `sourceUrl` alone will not fix it.** The blocker is a version-string mismatch (`unified-vulkan-N` vs `vN`) that the 45.28.5 matcher cannot bridge; the wrong-repo `sourceUrl` (from a leaked `cpu`-tag OCI label) is a second, independent defect. Any config fix must address both, and the version-bridge leg is UNVERIFIED pending a live dry-run. Cheapest honest improvement today: a `changelogUrl` link-only rule. Full embedded notes are a research-and-validate project, not a one-line rule.

---

## Round 2 — Version change analysis (`unified-vulkan-266` → `unified-vulkan-281`)

### Summary

15 upstream releases (v267…v281). The **config schema is backward-compatible** — every top-level key, model key and peer key the chart uses still exists in v281; v281 only *adds* optional keys and *relaxes* one requirement. The image's `llama-swap` binary stays at `/usr/local/bin/llama-swap`, so the strata Dockerfile harvest is safe. The real risks are operational, not config-breaking: the **bundled llama.cpp moved** (flag re-audit), **v278 rewrote performance monitoring + changed `/metrics`**, and **v281 refactored auth**. Two releases are outright benefits for this lab: **v277 (security fix)** and **v280 (LiteLLM loading-state fix)**.

### Changes between versions (release-by-release, from GitHub Releases)

Source for all: https://github.com/mostlygeek/llama-swap/releases (fetched via API; bodies summarized).

- **v267** (2026-10-26) — capacity-based router (`evict_cost`, resource pools) as an alternative to hand-maintained matrix combinations; Help Agent can search source. *Additive.*
- **v268** (2026-10-28) — pause/resume inference endpoints; CUDA13 Turing (sm75) support. *Additive.*
- **v269** (2026-11-01) — captures persist to disk; metrics-capture backend refactor; capability-derived model categories; `capabilities.embeddings` flag. *Additive.*
- **v270** (2026-11-05) — `v1/realtime` API + LFM3 voice chat; configurable token-rate sources; kubeswap annotations/serviceAccount. *Additive.*
- **v271** (2026-11-08) — mobile sidebar, websocket model parsing, TensorFold metrics, help-agent tuning. *Additive.*
- **v272** (2026-11-10) — `changelog/` made into a Go package; UI render-rate throttle; decision-model badge. *Additive.*
- **v273** (2026-11-15) — new `fit` selector strategy (capacity-aware); UI polish; Docker build fixes. *Additive.*
- **v274** (2026-11-18) — **⚠ Docker container changes:** ik-llama build reworked; **"the unified container also carries a custom llama.cpp that shows loading progress in standalone mode… its easier to maintain a fork with llama-swap tweaks… rebased on top [of upstream] a few times a day so it's still llama-server."** Chat history → IndexedDB. *The bundled llama.cpp is now a fork — see risk R2.2.*
- **v275** (2026-11-20) — Playground chat defaults to not sending sampler params; Makefile release-tarball build. *Additive/UI.*
- **v276** (2026-11-26) — **peers discover models from their `/v1/models` catalog** (`peers.*.models` accepts `add/remove <regex>`; new `peers.*.catalog` block; `GET /api/peers`). *Additive — existing `proxy`+`models` peers unaffected; `models` is no longer required (schema relaxation).*
- **v277** (2026-11-27) — **🔒 SECURITY FIX:** reject cross-site requests using Basic auth (a hostile page could unload models / start generations with the user's browser-stored Basic credentials); NVIDIA fractional-temperature parse fix. Release note: "Make sure you update to this release to pick up a security fix." *Security — see R2.4.*
- **v278** (2026-11-30) — **⚠ Performance monitoring rewritten** (pluggable monitors, auto mode, `performance.monitors`, `performance.disableIdlePause`, mixed-GPU support, UI rewrite). **"The prometheus endpoint has new metric definitions so setups may need to be updated to match changes."** *See risk R2.3.*
- **v279** (2026-12-04) — speculative-decoding draft stats; preload success judged by process state (fixes misleading "failed to preload" for UI-less upstreams); metrics fixes. *Additive/fix.*
- **v280** (2026-12-07) — **✅ LiteLLM-relevant fix:** loading-state chunks now carry `choices[].index: 0` + `object: chat.completion.chunk` (LiteLLM computed `index+1` over chunks missing the value and **crashed the stream**); multipart temp-file cleanup; schema consolidated to `docs/config-schema.json`. *Benefit — the lab has a LiteLLM front (`ai-router`) provisioned.*
- **v281** (2026-12-11) — **⚠ Auth refactor:** API-key sign-in for the UI (replaces browser Basic auth), `authFile` auth hook (per-key access, hot-reload), Unix-socket listener (`-listen`), single-capture delete. *See risk R2.5.*

### Risk assessment grounded in how THIS repo deploys llama-swap

The chart (`charts/llama-swap/values.yaml`) renders the llama-swap config via `llama-swap.declaredConfig` and runs the unified image with env `LLAMA_SWAP_CONFIG=/app/config/config.yaml`, `LLAMA_SWAP_WATCH_CONFIG=true`, probes on `/health:8080`, `apiKeys: []`. The config surfaces it uses: `healthCheckTimeout`, `performance{enable,every}`, `logLevel`, `logToStdout`, `startPort`, `sendLoadingState`, `includeAliasesInList`, `apiKeys: []`, `globalTTL`, `unloadTimeout`, `macros`, `matrix`, per-model `ttl/checkEndpoint/proxy/env/filters`, and `peers` (in `services/gpu/prod/values.yaml`).

**Schema compatibility (v266 → v281) — VERIFIED by diffing the two schemas** (v266 root `config-schema.json`, 50,822 B; v281 `docs/config-schema.json`, 89,701 B — the schema moved root→`docs/` in v280, so the v281 root URL 404s):
- Top-level: v281 **adds** `auth`, `helpagent`; **removes nothing**. Every top-level key the chart uses still exists.
- `models.<name>`: v281 **adds** `capacities`, `evict_cost`; **removes nothing**; required stays `['cmd']`. Every model key the chart uses still exists.
- `peers.<name>`: v281 **adds** `catalog`; **removes nothing**; required **relaxed** from `['proxy','models']` → `['proxy']`. Existing peers (proxy+models) remain valid.
- `performance`: v266 `{disabled, every}`; v281 `{disabled, every, disableIdlePause, monitors}`. The chart's `every: 5s` is still valid (v281 default is now 5s, min 5s).
- **Conclusion: no config change is required for the upgrade to function.** (verified)

**R2.1 — `performance.enable: true` is not a real schema key (pre-existing, not an upgrade risk).** The chart sets `performance: {enable: true, every: 5s}`, but neither v266 nor v281 has an `enable` key (both use `disabled`, default false). The chart works today, proving llama-swap's runtime is lenient about unknown keys (the JSON schema is editor-facing). `enable: true` is a harmless no-op in both versions; `every: 5s` is the effective key. (verified: both schemas; inference on runtime leniency is backed by the chart being deployed and healthy.)

**R2.2 — Bundled llama.cpp moved to a fork; re-audit the chart's flags. ⚠ MODERATE.**
- The chart's `macros` pass many llama-server flags (`-ot`, `--load-mode`, `--n-cpu-moe`, `--flash-attn`, `--jinja`, `-hfd`, `--spec-type`, `--cache-reuse`, `--cache-ram`, `--no-mmproj`, …). The values.yaml comment (L999-1004) records that v266's llama.cpp (`b11810`, commit `e3797b18`) was **audited 2026-10-25 against `ggml-org/llama.cpp@b11810` for every flag used**.
- v274 made the unified container carry a **custom llama.cpp fork**; the v281 image's build args show `LLAMA_COMMIT_HASH=26f27a09cb386723c11b77611d3b0ce7a6a2fc45` (verified from the v281 image config history) — a **different commit** than v266's `e3797b18`.
- The flags are standard llama.cpp flags and the fork "is still llama-server" (rebased on upstream frequently), so breakage is unlikely — but the repo's own practice is to re-audit flags when the bundled llama.cpp moves. This is a production inference router (the sole public inference host), so the caution is warranted. (verified: commit hashes; the "unlikely to break" is inference.)

**R2.3 — v278 performance rewrite + `/metrics` definition change. ⚠ LOW-MODERATE (monitoring).**
- The chart uses `performance{enable,every}` — still valid in v281 (R2.1 + schema diff). The new `monitors`/`disableIdlePause` are optional.
- v278 changed the **prometheus `/metrics` metric definitions** ("setups may need to be updated"). **No ServiceMonitor/PodMonitor or scrape config for llama-swap was found in the repo** (verified: grep across `services/` + `charts/` — no llama-swap metrics scrape). So the in-repo blast radius is ~zero; if any external Grafana dashboard/Alloy pipeline scrapes `llama-swap:8080/metrics`, its queries may need updating. (verified: no in-repo scrape; external dependence UNVERIFIED.)

**R2.4 — v277 security fix. ✅ BENEFIT (update recommended).**
- Rejects cross-site Basic-auth requests (CSRF-style: a hostile page could unload models / pause-resume / start generations using browser-stored Basic credentials). The lab's llama-swap is a **public** host (`llama.spencerslab.com`), so picking up the fix is desirable. Caveat: the chart runs `apiKeys: []` (no auth), which limits the Basic-auth attack surface, but the fix is still a strict improvement. (verified: release note; the apiKeys posture is verified in-repo.)

**R2.5 — v281 auth refactor. ⚠ LOW (given `apiKeys: []`).**
- v281 replaces UI browser Basic auth with an API-key sign-in form, adds `authFile` (hot-reloadable per-key access) and a Unix-socket listener. The chart uses `apiKeys: []` (default-allow, no auth) and does not use the UI for auth, so the refactor should not break the rendered config or the API surface. The new `auth` top-level key is optional and unused by the chart. (verified: schema + chart config; "should not break" is inference.)

**R2.6 — strata Dockerfile harvest is safe. ✅ VERIFIED.**
- `containers/strata/Dockerfile:119` harvests `/usr/local/bin/llama-swap`. The unified image's `runtime.Dockerfile` copies the binary to `/usr/local/bin/` in **both** v266 (L174) and v281 (L184): `COPY --from=llama-swap-download /install/bin/llama-swap /usr/local/bin/`. Path stable. (verified: https://github.com/mostlygeek/llama-swap/blob/v281/docker/unified/runtime.Dockerfile + v266 twin)

**R2.7 — Version-pinned chart test goes stale (maintenance, not a merge blocker). ⚠ MAINTENANCE.**
- `charts/llama-swap/tests/strata_testlib.py:1077` pins `CF141_SUPERVISOR_TAG = "unified-vulkan-266"`, and `test_strata_cf141_bump.py::test_cf141_c04_supervisor_pin_untouched` asserts the Dockerfile's supervisor tag equals it. Bumping the Dockerfile to `unified-vulkan-281` **reddens that test**.
- **CI does not run the chart pytest suite:** the only workflow that did (`.github_old/workflows/llama-swap-tools-tests.yaml`) is archived (GitHub Actions retired 2026-12-09), and no `.forgejo/workflows/*` runs `pytest charts/llama-swap/tests` (`build-charts.yaml` runs `helm lint` + package smoke only). So the stale test will **not block the merge**, but it should be updated (`CF141_SUPERVISOR_TAG` → `unified-vulkan-281`) as part of the bump, and other `unified-vulkan-266` references in test comments/evidence will go stale. (verified: in-repo reads)
- The chart's config-parity tests validate the rendered config against the **vendored v266 schema** (`charts/llama-swap/tests/schema/config-schema.v266.json`, sha256-pinned via `PROVENANCE.json`). Since the config is unchanged by an image bump and v281 is backward-compatible, those tests still pass — but they no longer validate against the *deployed* version's schema. Re-vendoring the v281 schema (`docs/config-schema.json`) is a sensible follow-up. (verified: in-repo reads)

### Round 2 recommendation

**NEEDS REVIEW.**

- **Not "needs configuration changes":** the config schema is backward-compatible (zero removals, zero new required fields, `peers` relaxed) — the chart's rendered config loads fine on v281 with **no edits**. The binary path is stable; the strata build is safe.
- **Not "safe to merge" (blindly):** three items warrant a human look before merging this production router bump:
  1. **Re-audit the chart's llama-server flags** against the new bundled llama.cpp (`26f27a09`, vs the `b11810`/`e3797b18` they were audited against) — the repo's own recorded practice (values.yaml L999-1004), and v274 moved the engine to a fork.
  2. **Confirm no external monitoring depends on llama-swap `/metrics`** (v278 changed metric definitions; no in-repo scrape found, but an external dashboard/Alloy query could exist).
  3. **Update the stale version-pinned test** (`CF141_SUPERVISOR_TAG`) and consider re-vendoring the v281 schema — CI won't catch it, so it's a human/discretion leg.
- **Upside that argues for merging soon:** v277 ships a security fix for a public host, and v280 fixes a LiteLLM stream crash (the lab has an `ai-router` LiteLLM front provisioned). Delaying has a cost.

Suggested disposition: a reviewer confirms (1) and (2) — both are cheap checks — then merges; the test/schema updates (3) can ride the same change or a fast follow-up.

---

## Contradictions and how to weigh them

- **cf-166 round-1 vs live data on llama-swap tag matching.** cf-166 round-1 claimed `llama-swap` tags "match … via fallback `r.tag === version`". Live GitHub data (tags are `v281`-style; `unified-vulkan-281` ref → 404) and the 45.28.5 matcher source refute it. Weighed: **live data + source code win**; cf-166's own round-2 wekan finding (tag mismatch ⇒ no section) is the correct precedent. This run's R1.5 stands.
- **cf-166 verified against 44.181.5; the lab now runs 45.28.5.** The changelog mechanics (sourceUrl-driven, donor-token-gated, `fetchChangeLogs` default `pr`, packageRules `sourceUrl` lever) are stable across both (re-checked the 45.28.5 tree for the load-bearing files). Weighed: cf-166's mechanics are carried forward **with** the 45.28.5 re-verification noted; anything cf-166 flagged "UNVERIFIED for 45" stays flagged.
- **Docs vs code on `fetchChangeLogs` platform list.** Renovate docs list only Bitbucket/GitHub/GitLab; the code registers gitea/forgejo sources too. Immaterial here (the source is github.com). Noted for completeness (cf-166 Q1).
- **The `cpu`-tag label leak.** The wrong-repo sourceUrl traces to a `cpu`-tag OCI label, but which tag `findLatestStable` selects is inferred (the resulting sourceUrl is verified from the PR body). Weighed: the effect (wrong repo, no notes) is verified regardless of the exact selection path.

## Implications for the plan

1. **The merge decision is a review, not a config edit.** No chart/values change is required for v281 to function. The plan should treat the bump as "merge after a flag re-audit + a monitoring check," not "needs config changes."
2. **Round 1's changelog fix is a separate, larger piece of work** (sourceUrl override + an UNVERIFIED version bridge, or a link-only `changelogUrl`). It should NOT be conflated with this dep bump — it's a renovate.json change with its own validation leg (cf-166's pattern), and the version-bridge needs a live dry-run. If the owner wants notes on llama-swap PRs, that's a follow-up card, not a rider on #240.
3. **Test/schema hygiene rides with the bump:** update `CF141_SUPERVISOR_TAG` and (optionally) re-vendor the v281 schema (`docs/config-schema.json`) so the chart suite validates against the deployed version. CI won't enforce it.
4. **The flag re-audit (R2.2) is the one genuine pre-merge gate** — it's the repo's own recorded practice and this is the sole public inference host.

## Open questions

1. Does any **external** Grafana dashboard / Alloy pipeline scrape `llama-swap:8080/metrics`? (No in-repo scrape found; v278 changed metric definitions.) — owner/monitoring check.
2. Do the chart's llama-server flags all still behave on the v281 bundled llama.cpp (`26f27a09`)? — needs a re-audit against that commit (the repo's b11810 audit precedent).
3. Is the `extractVersion` version-bridge (R1.6) actually viable for Renovate 45.28.5 (tag write-back reconstruction)? — UNVERIFIED; needs `validate_config` + a live dry-run before anyone relies on it.
4. Does the owner want the Round-1 changelog fix pursued at all (separate card), or is the link-only `changelogUrl` enough?

## Sources

External (all fetched/read this run):
- Upstream repo / releases / changelog: https://github.com/mostlygeek/llama-swap · https://api.github.com/repos/mostlygeek/llama-swap/releases · https://github.com/mostlygeek/llama-swap/blob/main/CHANGELOG.md · https://github.com/mostlygeek/llama-swap/tree/main/changelog
- Per-release notes v267–v281: https://github.com/mostlygeek/llama-swap/releases/tag/v267 … /v281 (bodies fetched via API)
- Config schemas: https://raw.githubusercontent.com/mostlygeek/llama-swap/v266/config-schema.json · https://raw.githubusercontent.com/mostlygeek/llama-swap/v281/docs/config-schema.json (v281 root URL 404s — schema moved in v280)
- Image build (binary path): https://github.com/mostlygeek/llama-swap/blob/v281/docker/unified/runtime.Dockerfile (+ v266 twin) · https://github.com/mostlygeek/llama-swap/blob/v281/docker/unified/install-llama-swap.sh
- GHCR manifests/labels/configs for `unified-vulkan-266`, `unified-vulkan-281`, `cpu`, `unified-cuda` (pulled via registry API this run)
- Renovate 45.28.5 source: https://github.com/renovatebot/renovate/blob/45.28.5/lib/workers/repository/update/pr/changelog/release-notes.ts · https://github.com/renovatebot/renovate/blob/45.28.5/lib/modules/datasource/docker/index.ts · https://github.com/renovatebot/renovate/blob/45.28.5/lib/modules/datasource/docker/readme.md · https://github.com/renovatebot/renovate/blob/45.28.5/lib/data/source-urls.json
- Renovate docs: https://docs.renovatebot.com/configuration-options/#fetchchangelogs · https://docs.renovatebot.com/configuration-options/#changelogurl · https://docs.renovatebot.com/key-concepts/changelogs/
- PR #240 (body + debug footer): https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/240

In-repo (read this run):
- `charts/llama-swap/values.yaml` (pin L1005-1007; config surfaces L14-88, matrix L874; flag-audit note L999-1004)
- `containers/strata/Dockerfile` (pin L52; harvest L119)
- `renovate.json` (llama-swap versioning packageRule)
- `charts/llama-swap/tests/strata_testlib.py:1077` (`CF141_SUPERVISOR_TAG`), `test_strata_cf141_bump.py` (`test_cf141_c04_supervisor_pin_untouched`), `tests/schema/PROVENANCE.json`
- `.forgejo/workflows/build-charts.yaml` (helm lint + package smoke; no pytest), `.github_old/workflows/llama-swap-tools-tests.yaml` (archived)
- Prior art: `.agents/plans/2026/2026-12-cf-166-feat-renovate-release-notes/RESEARCH.md` (branch `origin/cf-166-feat-renovate-release-notes`, not merged)