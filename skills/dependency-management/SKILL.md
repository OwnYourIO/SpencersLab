---
name: dependency-management
description: Use when researching or acting on a Renovate dependency-update PR in this repo, tracing where a container/image/chart version is pinned, working out why Renovate shows no Release Notes for a dep — or why Release Notes are present but compare-links-only — configuring Renovate changelog/release-notes tracking, or validating a renovate.json change. Primary worked example is ghcr.io/mostlygeek/llama-swap on the Forgejo-hosted lab (git.spencerslab.com), but the mechanics generalize to any docker/chart dep.
---

# Dependency Management

Knowledge base for dependency-update research in this repo, seeded from card AD-207
(llama-swap `unified-vulkan-266` → `unified-vulkan-281`, Renovate PR #240, 2026-12-11/13).
It captures **where versions live, how Renovate's changelog tracking actually behaves, the
traps that silently kill notes or updates, and the MCP tooling that validates it all.**
This is a growing reference — expand it as new deps are worked.

## When to use

- A Renovate PR opened for a docker/chart/image bump and you need to research it.
- "Why does this dep's PR have no Release Notes / changelog?"
- Locating every pin for an image before a bump (chart values **and** Dockerfile **and** tests).
- Deciding whether a bump is config-safe vs needs-review vs needs-config-changes.
- Editing `renovate.json` (packageRules, versioning, sourceUrl, changelog options) and needing
  to validate the change.

## The dependency-update research workflow (what this run did, and why)

1. **Identify the dep + PR.** Read the PR body's Updates table (it lists every pin Renovate
   caught) and its `<!--renovate-debug:-->` footer for the running Renovate version.
2. **Find every pin.** Grep the repo for the image name (`mostlygeek/llama-swap`) — pins hide in
   chart values, Dockerfiles, and version-pinned tests. A repo-wide sweep outside
   tests/evidence/archived-workflows is the authoritative set.
3. **Round 1 — changelog source.** Does upstream maintain a changelog? Is the source repo
   accessible? Can Renovate fetch/embed it? (See "Renovate changelog mechanics" below — this is
   where the traps live.) **Verify the source actually has prose before believing any notes
   verdict.** After resolving `sourceUrl`, read the target release via the platform API
   **using the upstream tag form** (`releases/tags/<tag>` — never the dep-version form, never a
   guessed `v` prefix: a 404 error JSON read as "empty body" is itself a trap, and AD-235's
   kickoff brief carried exactly that misread), assert the response is a release object
   (`tag_name` present), and check the body length. Also scan the repo root for a CHANGELOG
   file. Outcomes: **body rich** → the ceiling is the matcher (trap 2 levers apply, with
   AD-207's `extractVersion` caveat); **body empty/absent or no CHANGELOG and no bodies** →
   trap 3, record the compare-links ceiling, ship no config change; **404 on the tag form you
   tried** → you have the wrong tag form or the wrong repo, go back to trap 1/2, do not
   conclude "empty".
4. **Round 2 — version-change analysis.** Diff the config schema between the two versions, read
   the release notes, ground risks in how THIS repo deploys the dep. Produce a recommendation:
   **safe to merge / needs review / needs configuration changes.**
5. **Deliver.** Post findings as a comment on the PR (Forgejo), not as a code change — the merge
   decision is human-owned. One exception: the standing add-without-asking changelog-rule policy
   below ("Renovate changelog mechanics") — a missing `sourceUrl`/`changelogUrl` rule is added,
   never asked about.

## Where versions are pinned (this repo)

| Surface | Location pattern | llama-swap instance (AD-207) |
|---|---|---|
| Chart image pin | `charts/<name>/values.yaml` — `repository:` + `tag:` + inline `# renovate: datasource=docker depName=…` | `charts/llama-swap/values.yaml:1005-1007` |
| Dockerfile pin | `containers/<name>/Dockerfile` — `FROM <image>:<tag> AS supervisor`; a later `COPY --from=supervisor <binary>` harvests the artifact | `containers/strata/Dockerfile:52` (harvest at `:119`) |
| Renovate rule | `renovate.json` packageRules — `matchPackageNames`, `versioning` | the `^unified-vulkan-(?<major>\d+)$` versioning rule |
| Version-pinned test | `charts/<name>/tests/*` — a `*_TAG = "…"` constant asserted against the Dockerfile | `charts/llama-swap/tests/strata_testlib.py:1077` (`CF141_SUPERVISOR_TAG`) |
| Vendored schema | `charts/<name>/tests/schema/*.json` (+ `PROVENANCE.json` sha256 pin) | `config-schema.v266.json` |

**A bump must update every pin consistently** (chart + Dockerfile + the pinned test), or the
pinned test reddens. In this repo CI does **not** run the chart pytest suite (the only workflow
that did is archived; `.forgejo/workflows/build-charts.yaml` runs `helm lint` + package smoke
only), so a stale pin will NOT block the merge — it is a human/discretion leg.

## Renovate changelog mechanics (and the traps)

How Renovate decides to embed Release Notes: it resolves a `sourceUrl` for the dep, checks the
platform is supported, looks for Releases metadata / known changelog filenames, filters releases
to the PR's version, and embeds. Three failure modes each silently produce a note-less or
compare-links-only PR:

1. **Wrong-repo `sourceUrl`.** The docker datasource reads `sourceUrl` from the
   `org.opencontainers.image.source` / `org.label-schema.vcs-url` label of the **latest-stable**
   tag. A sibling tag's stray label leaks it. For llama-swap the `unified-vulkan-*` manifests carry
   **no** source label, but the `cpu` tag carries `…source: https://github.com/ggml-org/llama.cpp`
   — so Renovate links the dep to llama.cpp, not llama-swap. Renovate's curated `source-urls.json`
   has no entry for it, so the wrong URL is label-derived. **Fix:** a packageRule `sourceUrl`
   override (the lab's GitHub donor token is already wired for github.com fetches).

2. **Version-string mismatch.** The docker tag family (`unified-vulkan-N`) and the GitHub release
   tag family (`vN`) are structurally different strings. Renovate 45.28.5's matcher
   (`release-notes.ts` `getReleaseNotes`) tries `tag.endsWith(version)`, then `r.tag === version`,
   `r.tag === 'v'+version`, `r.tag === gitRef` — none bridge `unified-vulkan-281` to `v281`. This
   is the same class as the wekan finding in cf-166 — but trap 2's PR output VARIES by dep:
   wekan yielded **no section at all**, not even compare links, while AD-235's seaweedfs yields a
   section of **compare links only** (45.35.2's compare-URL fallback), so bullet 3's output is
   indistinguishable from trap 2's.

3. **Matched release, no prose (the compare-links ceiling).** The association succeeds — or
   the changelog-FILE path finds nothing — and the source simply has no prose to embed: empty
   release bodies, or a repo with no CHANGELOG file and no release notes. 45.35.2's
   `addReleaseNotes` falls back under `// If there is no release notes, at least try to show
   the compare URL`, so the PR renders a Release Notes section of compare links only —
   **output-identical to trap 2**, which is why the PR alone cannot tell you which trap you
   are in. **No renovate.json option manufactures prose**: `sourceUrl` only re-points,
   `changelogUrl` is link-only, `extractVersion` only adds a matcher arm (and is unsafe — see
   above), `fetchChangeLogs` is an on/off + truncation gate. Compare-links (or a hand-curated
   summary distilled from the commit/PR history between the two tags) is the ceiling; the only
   path to an auto-embedded changelog is upstream writing one.

**`extractVersion` is NOT a safe bridge here.** It transforms only the datasource's releases, never
`currentValue`; no single `versioning` satisfies both the lookup `isValid` gate (needs
`unified-vulkan-266`) and the release matcher (needs extracted `281`). Simulated on live GHCR tags:
`extractVersion` + the existing versioning regex → **allVersions empty → the dep is skipped → the
update PR itself disappears.** Never reach for it on a dep whose GHCR tags don't match its GitHub
release tags.

**The honest, safe config improvement** (what AD-207 shipped): keep `versioning` unchanged, add
`sourceUrl` + a **link-only** `changelogUrl` — `changelogUrl` is pure PR-body link rendering
(`pr/body/index.ts`), zero lookup impact, so zero regression risk. It surfaces the releases page;
it does **not** embed notes. Embedded notes for this dep would require an upstream change (publish
GHCR tags in a `vN`-matching form, or tag GitHub releases `unified-vulkan-N`).

**Standing policy — add the changelog-source rule without asking** (owner directive 2026-12-14,
in-session): when a dependency-updated dep has an upstream changelog source but its renovate.json
rule lacks `sourceUrl`/`changelogUrl` — or has no rule at all — add the validated packageRule
(the shape above: `sourceUrl` + link-only `changelogUrl`) as part of the work. No question.
The policy does not fire when the check finds no prose source (trap 3): there is then nothing
to wire, and shipping a rule that pretends otherwise is worse than the compare-links ceiling.

## Renovate config options that matter

| Option | Scope | What it does |
|---|---|---|
| `fetchChangeLogs` | top-level | When to fetch changelogs; defaults to `pr` (enabled) in 44.x/45.x — the repo sets nothing and already runs `pr`. Don't assume it's "off". |
| `changelogUrl` | packageRules | Adds a link-only `[changelog]` reference to the PR body; does not fetch/embed. |
| `sourceUrl` | packageRules | Overrides the resolved source repo (fixes a wrong-repo link). |
| `extractVersion` | lookup | Extracts a version from the tag — see the warning above; unsafe for mismatched tag families. |
| `versioning` | packageRules | e.g. `regex:^unified-vulkan-(?<major>\d+)$` when built-in docker versioning can't parse the tag. Keep it unchanged when adding changelog options. |

## Tooling (MCP surfaces)

- **`global-renovate`** — `validate_config`, `test_package_rules`, `resolve_config`, `dry_run`,
  `check_setup`. **Gotchas:** it runs in an isolated filesystem — `configPath` / `dry_run(repoPath)`
  fail with "File does not exist"; validate an **inline `configContent`** instead. It bundles Renovate
  **44.181.5** while prod runs **45.28.5** — ground schema/mechanics claims in the live version's
  source tree, using the 44.x validator only for the schema checkbox.
- **`readonly-forgejo`** — PR/CI reads: `get_pull_request_by_index`, `list_pull_request_files`,
  `get_pull_request_diff`, `list_repo_pull_requests`. The `list_repo_pull_requests` response
  envelope is `{"Result": [...]}` — capital-R `Result` the only key, lowercase `result`/`data`
  keys as tolerated fallbacks only; an empty parse is never trusted as clean without a
  corroboration check (count/truncation cross-check) — a silent empty is a parse-miss suspect,
  reported as such (AD-306).
- **`global-forgejo`** — prod-forge writes (owner directive 2026-12-12): `create_pull_request`,
  `create_issue_comment` (a PR comment = an issue comment; PRs are issues), `create_pull_review`.
  Boundary is the mounted PAT's write scopes.
- **`skills/renovate-changelog/SKILL.md`** — the changelog-hunting ladder for turning a note-less Renovate PR into links and version-tagged upstream items; it builds on this skill's traps and never duplicates them.

## The dependency-manager lane (AD-296 C12)

The nightly post-renovate worker (`agent-dependency-manager`, contract `pipeline-role-dependency`) walks the new and updated renovate PRs after the scheduled pass, assesses deployment risk and POSTS its findings on each PR — it never merges, closes or rebases one. The tool shapes this lane uses:

- **`global-renovate`** — config/rule validation of a PR's dep: `validate_config` + `test_package_rules` for a candidate `renovate.json` change (the standing add-without-asking policy above), `resolve_config` / `explain_config` for rule-provenance questions ("which packageRule matched this dep?"), `dry_run` for what the pass would actually do. The isolated-filesystem gotcha applies in full: validate an inline `configContent`, never a `configPath`.
- **`readonly-forgejo`** — the walk's reads: `list_repo_pull_requests` (envelope shape per Tooling above, AD-306), `get_pull_request_by_index`, `list_pull_request_files`, `get_pull_request_diff`.
- **`global-forgejo`** — the only writes this lane makes: `create_issue_comment` (a PR comment = an issue comment), including the rung-3 changelog comment.

The changelog-source knowledge above IS this lane's assessment material — the release-notes traps (wrong-repo `sourceUrl`, version-string mismatch, the compare-links ceiling) decide which rung of the contract's five-rung ladder a PR lands on, and the known-findings sections (AD-207, AD-214, AD-235) are worked examples of exactly that read. The `execute`-runtime `configContent` transfer friction (AD-214's resolution: push-then-read via `readonly-forgejo get_file_content`, param `filePath`, Result double-JSON-encoded) is the same trap this lane hits whenever it validates a rule change — the config flows forge→execute with zero transcription.

## Known findings: llama-swap `unified-vulkan-266` → `unified-vulkan-281` (AD-207)

- **GHCR tag family:** `unified-vulkan-N` (also `unified-cuda-N`, `cpu`, `rocm`, …). **No plain
  `vN` tag exists** (6,943 tags, zero `^v\d+$`). The "v281" in the PR title is Renovate shorthand.
- **Config schema is backward-compatible** v266→v281: zero removals, zero new required fields,
  `peers.<name>.models` relaxed to optional. **No config change required** for the bump to function.
  (Schema moved root → `docs/config-schema.json` in v280; the v281 root URL 404s.)
- **Binary path stable:** `/usr/local/bin/llama-swap` in both versions — the strata Dockerfile
  harvest is safe.
- **Bundled llama.cpp moved to a fork** (v274): commit `e3797b18`/`b11810` (v266) → `26f27a09`
  (v281). The repo's own practice is to re-audit the chart's llama-server flags when the engine
  moves — this is the one genuine pre-merge gate (production router, sole public inference host).
- **v277 = security fix** (reject cross-site Basic-auth requests) — relevant, the host is public.
- **v280 = LiteLLM fix** (loading-state chunks carry `choices[].index: 0`; LiteLLM had been crashing
  the stream) — relevant, the lab runs an `ai-router` LiteLLM front.
- **v278 changed `/metrics` definitions** — no in-repo scrape config found; external Grafana/Alloy
  dependence is unverified.
- **v281 auth refactor** — low risk here (chart runs `apiKeys: []`).
- **Recommendation: NEEDS REVIEW** — not "needs config changes" (config is compatible), not a blind
  "safe to merge" (flag re-audit + monitoring check first). Upside (security + LiteLLM fixes) argues
  for merging soon.

## Known findings: docker.io/alpine/helm 3.22.1 → 3.22.2 (AD-214)

- **The OCI-label trap:** the image's `org.opencontainers.image.source` label points Renovate at
  `alpine-docker/helm` — an auto-trigger build repo (README: cron checks upstream releases,
  rebuilds on a new one) with **zero GitHub releases and no CHANGELOG file**. The served image
  carries the label, but the master Dockerfile has **no `LABEL` directive** — the build pipeline
  injects it. Renovate reads the served image, so PR #177 had no Release Notes because the source
  repo has nothing to fetch, not because the fetcher was off.
- **The viable source is helm/helm GitHub Releases:** helm/helm has **no root CHANGELOG.md** at
  any tag — the release notes ARE the changelog, and a github `sourceUrl` fetcher reads GitHub
  Releases (the wekan/external-dns/seaweedfs pattern already in renovate.json).
- **Tag families MATCH — AD-207's link-only ceiling does NOT transfer:** dep version `3.22.2` vs
  release tag `v3.22.2` matches on two of the four 45.28.5 matcher paths
  (`tag.endsWith(version)`, `r.tag === 'v'+version`), so `sourceUrl` alone yields **embedded**
  release notes (the v3.22.2 security-release body), not merely a link. AD-207's structural
  mismatch (`unified-vulkan-N` vs `vN`) caused its ceiling; no `extractVersion` bridge is needed
  or wanted here.
- **Shipped fix shape:** `sourceUrl` on the EXISTING renovate.json index-5 docker.io/alpine/helm
  hold rule + a one-sentence description extension. No new packageRule (count pins stay at 34),
  no `versioning`/`extractVersion` change, no top-level `fetchChangeLogs` (default `pr` already
  on), no `changelogUrl` (redundant second link).
- **Two pre-existing suite reds re-pinned in the same wave** (services-values-pins.sh v7
  playwright `v0.0.83`→`v0.0.87`; forgejo-renovate.sh t8 rule count 12→34, stale since cf-166).
  Lesson: a count re-pin must ride every rule-adding wave, or the suite reds out and masks real
  regressions. (Resolved on the cf-214 branch — C02.)
- **Execute-runtime configContent transfer friction:** `global-renovate validate_config` runs in
  an isolated filesystem (no `configPath`), so the 23.5KB renovate.json had to be transferred as
  inline `configContent` — hand-typed base64 corrupted twice. Resolutions: one-shot localhost
  http.server + in-execute byte-exact fetch pre-push; post-push, push-then-read via
  `readonly-forgejo get_file_content` (param is `filePath`, not `file_path`; Result is
  double-JSON-encoded) — content flows forge→execute with zero transcription. C04's recorded
  decision: `.agents/plans/2026/2026-12-cf-214-dep-alpine-helm-v3-22-2/DECISIONS.md`; the durable
  fix (execute runtime filesystem access) is a separate agent-context card candidate.

## Known findings: seaweedfs 4.50 → 4.58.0 (AD-235)

- **Release bodies are RICH — the kickoff brief's "all bodies empty (length 0)" claim was a
  misread, overridden by live re-verification (2026-12-16):** every `4.50`–`4.58` release body
  is a 1.5 KB–46 KB `## What's Changed` PR list ending `**Full Changelog**: …/compare/…`. The
  brief's "empty" traced to querying the releases API in the dep-version form
  (`releases/tags/4.58.0`) or a guessed v-prefix (`releases/tags/v4.58`) — a 404 error JSON
  carries no `body` field, so an extraction defaulting to 0 reports "empty" — and to response
  truncation on the asset-heavy payloads. This is exactly the misread the workflow's Round-1
  CHECK guards against: query in the upstream tag form, assert a release object.
- **No CHANGELOG-shaped file at repo root** (46 root entries verified); tags are 2-segment
  `4.58`…`4.00` (plus legacy `v3.33`/`v0.70beta`) — no `v4.x`, no 3-segment `4.x.y` tag exists.
- **The PR's compare-links-only section is trap 2, not trap 3:** the 2-segment tag `4.58` vs
  the 3-segment chart version `4.58.0` bridges no matcher arm at 45.35.2 (`endsWith`, the four
  equality arms, and the unset `extractVersion` arm — none engage), so the embedded body cannot
  match; the section itself renders from the compare-URL fallback. Seaweedfs is thus the trap-2
  instance whose output VARIES from cf-166's wekan (no section at all) — the variance that makes
  the PR alone unable to distinguish trap 2 from trap 3.
- **Verdict shipped: no config change** (C02 no-op-with-record) — the index-14 rule already
  carries `sourceUrl` + `semver-coerced` and demonstrably renders the section; `changelogUrl`
  would be a redundant second link (AD-214's reasoning), `extractVersion` unsafe (AD-207).

## Prior art

- **cf-166** — the lab's earlier Renovate-release-notes research
  (`.agents/plans/2026/2026-12-cf-166-feat-renovate-release-notes/RESEARCH.md`, branch
  `origin/cf-166-feat-renovate-release-notes`, **not merged**). It established the changelog-fetch
  mechanics for this Forgejo lab and listed llama-swap as a candidate. **Caution:** its round-1 claim
  that llama-swap tags "match via `r.tag === version`" is **wrong** (AD-207 refuted it against live
  data + the 45.28.5 source); its round-2 wekan finding (tag mismatch ⇒ no section) is the correct
  precedent. Its mechanics were verified against 44.181.5 — re-verify anything load-bearing against
  the running version.
- **cf-214 (AD-214)** — alpine/helm changelog-source research
  (`.agents/plans/2026/2026-12-cf-214-dep-alpine-helm-v3-22-2/`): the link-only-ceiling
  counterexample — when tag families match, a `sourceUrl` override embeds notes; see the AD-214
  Known findings above.