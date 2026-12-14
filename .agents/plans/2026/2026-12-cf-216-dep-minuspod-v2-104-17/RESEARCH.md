# RESEARCH — AD-216 / cf-216: ttlequals0/minuspod external changelog source (Round 1)

Research run 2026-12-14, `agent-research`. All facts below grounded against live data
fetched this session (Forgejo PR 129 via readonly-forgejo, live `renovate.json`,
GitHub API, Docker Hub registry API, Renovate 45.31.0 source tree). Sources inline.

## TL;DR

Upstream is a **good changelog citizen** (CHANGELOG.md + rich GitHub Releases), but
Renovate currently **cannot see it**: the Docker Hub image carries **no OCI source
label** (only inherited Ubuntu base labels), so Renovate resolves no `sourceUrl` and
skips changelog fetching entirely — which is exactly why the live PR body has no
Release Notes section. A `sourceUrl` + link-only `changelogUrl` packageRule is
validatable and safe (validated: `valid: true`, lint clean), but **embedded notes stay
blocked** by the tag-family mismatch (`2.104.N-cpu` docker tags vs `v2.104.N` GitHub
release tags) — the same mismatch class as wekan (cf-166) and llama-swap (AD-207).
The 45.31.0 matcher bridges none of the four fallback cases.

## Q1 — Does upstream maintain a changelog? YES.

- Repo: `ttlequals0/MinusPod` on GitHub — public, not archived, actively pushed
  (pushed_at 2026-12-14T17:22:59Z). (GitHub API `repos/ttlequals0/minuspod`.)
- **`CHANGELOG.md` at repo root** — Keep-a-Changelog format, per-version
  `## [2.104.N] - YYYY-MM-DD` headings, plus a "Breaking" section convention for
  stable releases. (raw.githubusercontent, `main`.)
- **GitHub Releases exist with substantive bodies**: latest five tags
  `v2.104.23` / `v2.104.20` / `v2.104.18` / `v2.104.17` / `v2.104.16`.
  - `v2.104.17` is the newest **non-prerelease (STABLE)** release; its body is a
    13 KB cumulative note ("Changes since 2.103.8, covering 2.104.0 through
    2.104.17") **with a Breaking-changes section** (sponsor/podcast tag vocabulary
    removed; several routes gone). Directly relevant to the chart's merge-gate
    comment ("only merge Renovate bumps that match upstream STABLE release notes").
  - `v2.104.23` (the live PR's current target) is flagged **prerelease = true**
    upstream — an edge release. (GitHub API releases.)

## Q2 — Source accessible? What sourceUrl does Renovate resolve? NONE — no labels.

- The image is on **Docker Hub** (`ttlequals0/minuspod`, public) — the chart pin has
  no registry prefix (`charts/minuspod/values.yaml:24`), so docker.io is the
  registry. (ghcr.io token request for the same path returns DENIED — it is not a
  ghcr image.)
- OCI labels inspected on the amd64 child config of tags `2.102.26-cpu` (current
  pin), `2.104.17-cpu` and `2.104.23-cpu` via the Docker Hub registry API: every
  tag carries **only the inherited Ubuntu base-image labels** (`org.opencontainers.
  image.title: ubuntu`, description, created, revision, version). **No
  `org.opencontainers.image.source`, no `org.label-schema.vcs-url`** on any of them.
- Consequence: Renovate's docker datasource resolves **no `sourceUrl`** for this dep
  (label lookup `sourceLabels = [org.opencontainers.image.source,
  org.label-schema.vcs-url]`, `lib/modules/datasource/docker/common.ts` @45.31.0).
  Renovate's curated `lib/data/source-urls.json` @45.31.0 holds **10 entries, none
  for ttlequals0/minuspod** — no fallback mapping either.
- This is the **"missing label" variant** of the wrong-repo trap the
  dependency-management skill documents (llama-swap had a *stray* wrong label;
  here there is *no* label — same outcome, silent note-less PRs).
- Confirmed on the live PR: the body (fetched 2026-12-14 via
  `readonly-forgejo.get_pull_request_by_index`) contains **no Release Notes section
  and no changelog link**.

## Q3 — Could Renovate fetch/embed changelogs? Partly — link yes, embed no.

Existing rules: **`renovate.json` has no rule matching this dep** (grep for
`minuspod`/`ttlequals` → zero hits). Precedent rules in-file: llama-swap
(`sourceUrl` + `changelogUrl`, lines ~305-306), wekan (`versioning: semver-coerced`
+ `sourceUrl`, ~339-349), external-dns (`sourceUrl`, ~353-360).

Proposed packageRule — **validated via global-renovate `validate_config`
(inline configContent; `valid: true`) and `lint_config` (clean)**; the MCP's RE2
warning is a bundled-env quirk, not a config defect:

```json
{
  "description": "MinusPod changelog source: image tags are <ver>-cpu on Docker Hub while upstream publishes GitHub releases as v<ver> — point the changelog fetcher at the GitHub repo (link-only changelogUrl; sourceUrl enables fetching, embedding blocked by the tag-family mismatch).",
  "matchPackageNames": ["ttlequals0/minuspod"],
  "sourceUrl": "https://github.com/ttlequals0/MinusPod",
  "changelogUrl": "https://github.com/ttlequals0/MinusPod/releases"
}
```

Expected behavior of that rule, per the 45.31.0 source:

- `changelogUrl` → link-only `[changelog]` reference in the PR body; pure body
  rendering, zero lookup impact, zero regression risk (AD-207 precedent).
- `sourceUrl` → enables the changelog fetcher (GitHub is a supported platform; the
  lab's GitHub donor token is already wired for github.com fetches per the
  dependency-management skill).
- **Embedded notes: still blocked.** `getReleaseNotes` @45.31.0
  (`lib/workers/repository/update/pr/changelog/release-notes.ts`) tries, in order:
  1. `getExactReleaseMatch` — candidates `r.tag?.endsWith(version)`: GitHub tag
     `v2.104.23` does not end with `2.104.23-cpu` → empty;
  2. fallback `r.tag === version | 'v'+version | gitRef | 'v'+gitRef`:
     `v2.104.23` ≠ `2.104.23-cpu`, ≠ `v2.104.23-cpu`; `gitRef` (from the
     `image.revision` label, e.g. `74289b3ab84d…`) is a SHA, never a GitHub tag;
  3. `extractVersion` pass — not configured, and per the AD-207 warning
     `extractVersion` is **not a safe bridge** on mismatched tag families.
  Same zero-correspondence class as wekan: with zero matches the whole section is
  suppressed (cf-166 round-2 finding), so with the `-cpu` pin family the expected
  visible outcome of the sourceUrl fix is **nothing embedded, and possibly not even
  compare links** — the changelogUrl link is the guaranteed deliverable.

Levers that could unlock embedding (round-2 material, none free):

- **Pin the plain (non-`-cpu`) Docker Hub tag family** — plain `2.104.17`-style tags
  exist on Docker Hub; then `r.tag === 'v'+version` matches `v2.104.17` and notes
  embed. Open question: whether the plain tag is the same image content the chart
  wants (the chart deliberately runs the `-cpu` variant; `Dockerfile.cpu` exists
  upstream).
- **wekan-style `versioning: semver-coerced`** — precedent exists in this repo's
  renovate.json and resolved 38/38 pairs for wekan; here it would coerce
  `2.104.23-cpu` → `2.104.23` and bridge the match — but it changes lookup/compare
  semantics for the dep (plain and `-cpu` tags collapse to one version), so it needs
  the AD-207-style safety analysis before adoption, not a blind add.
- Upstream change (tag GitHub releases `<ver>-cpu` or add the OCI source label) —
  not ours to make.

`fetchChangeLogs` needs nothing: it defaults to enabled (`pr`) in 44.x/45.x and the
repo sets nothing (skill-documented; consistent with the PR existing and simply
lacking notes).

## Q4 — Running Renovate version context

PR 129 `<!--renovate-debug:-->` footer (base64-decoded): **createdInVer 44.181.5,
updatedInVer 45.31.0**, targetBranch main, labels ["dependencies"]. The
dependency-management skill recorded prod at 45.28.5 — the running version has moved
to 45.31.0; all mechanics claims above were read from the **45.31.0 source tree**.
Also noted: the PR body carries the standing warning "Some dependencies could not be
looked up. Check the Dependency Dashboard (issues/92)" — scope uninvestigated,
likely unrelated to this dep.

## Discrepancy vs the card brief

The brief says "Docker tag update to **v2.104.17**"; the **live PR head is
`2.102.26-cpu` → `2.104.23-cpu`** (updated 2026-12-14T06:30:24Z). v2.104.17 is the
latest STABLE release; v2.104.23 is an upstream-flagged prerelease (edge). Branch
name matches (`renovate/ttlequals0-minuspod-2.x`). The coordinator should decide
which target the card means — the chart's own CAUTION comment argues for the stable
one.

## Open questions (for the coordinator / round 2)

1. Target version: card brief says v2.104.17 (stable, has Breaking changes), live
   PR says 2.104.23-cpu (edge/prerelease). Which does the card intend?
2. Is the plain (non-`-cpu`) Docker Hub tag the same image content as the `-cpu`
   variant? Gates the only low-risk embedding lever (pin-family switch).
3. Does the github-releases changelog source include prerelease-flagged releases
   (v2.104.23) in its fetched list? Delegation chain not verified in source
   (`source.getReleaseList` → datasource internals); matters only if the target is
   the edge release.
4. Scope of the PR's "some dependencies could not be looked up" warning (Dependency
   Dashboard issue 92) — assumed unrelated; unverified.

## Sources

- Forgejo PR 129 + debug footer — `readonly-forgejo.get_pull_request_by_index`
  (CuratedForest/SpencersLab), fetched 2026-12-14.
- Live config: `renovate.json`, `charts/minuspod/values.yaml` (this worktree).
- GitHub API: `repos/ttlequals0/minuspod`, `/releases`, `/releases/tags/v2.104.23`,
  `/releases/tags/v2.104.17`, `/contents/`; raw `CHANGELOG.md` @main.
- Docker Hub: `hub.docker.com/v2/repositories/ttlequals0/minuspod/tags/`;
  registry-1.docker.io manifest/config walk for `2.102.26-cpu`, `2.104.17-cpu`,
  `2.104.23-cpu` (amd64 children).
- Renovate 45.31.0 source: `lib/modules/datasource/docker/common.ts`,
  `lib/data/source-urls.json`, `lib/workers/repository/update/pr/changelog/release-notes.ts`.
- global-renovate MCP: `validate_config` (valid: true), `lint_config` (clean) on the
  proposed rule, inline configContent.
- `dependency-management` skill (AD-207 findings, tooling gotchas, donor-token fact).

---

# RESEARCH — Round 2: Version Change Analysis (2.102.26-cpu → 2.104.17-cpu, delta to 2.104.23-cpu)

Research run 2026-12-14, `agent-research`, Round 2. Scope: the ONLY version pin is
`charts/minuspod/values.yaml:29` (`tag: 2.102.26-cpu`). Primary target per the card
text is **2.104.17 STABLE**; the live PR head (2.104.23-cpu) is an upstream-flagged
**prerelease** and is covered only as a flagged secondary delta. Sources inline;
upstream changelog fetched live from raw `CHANGELOG.md` @main, releases/tags re-verified
via the GitHub API this session.

## TL;DR

The range 2.102.26 → 2.104.17 spans 2.103.0–2.104.17 and carries **three Breaking
sections** (2.103.1 reviewer backend, 2.104.1 `community_sync_cron` retirement,
2.104.7 tag vocabulary removal + four API routes gone) — **none of them touch any
in-repo surface**: the chart passes no reviewer, no community-sync and no tag
configuration, and the repo has no Dockerfile, no pinned test and no renovate rule
for this dep. The bump is **configuration-compatible in-repo**; the risks are
operator-facing (one-time SQLite table rebuilds on a tight-disk node, adaptive
refresh defaulting on, an AdSieve contract gate if the live instance uses it). The
range also carries a heavy security tailwind (6 CVE-bearing rebuilds/updates +
2.103.1 setup-token fix + 2.103.5 prompt-injection hardening). **Recommendation:
NEEDS REVIEW** — mergeable after operator checks, no repo edits required; and the
target itself is contested (stable vs the PR's prerelease head) — see below.

## Version range and what changed (2.102.26 → 2.104.17)

GitHub git tags are sparse (`v2.102.26` does not exist; nearest below is `v2.102.25`
— verified via the tags API), so the CHANGELOG is the authoritative range record.
Per-version digest, repo-relevant items only:

- **2.103.0** (2026-11-27): API tokens; **adaptive refresh ON by default after
  upgrade** (feeds polled as rarely as 60 min — behavior change for existing
  installs, toggle under Global defaults); served feeds/chapters/transcripts/OPML
  now send `Cache-Control: private, no-cache` (good behind the traefik ingress —
  the chart fronts MinusPod with it); `MINUSPOD_PRIVATE_FEED_HOSTS` escape hatch.
- **2.103.1** (2026-11-28): **BREAKING** — System One/TypeSafe reviewer dropped
  (below). Security fix: `MINUSPOD_SETUP_TOKEN` now always protects first-time
  password setup even with `MINUSPOD_REQUIRE_AUTH` off.
- **2.103.2–2.103.5**: fixes/feature adds; 2.103.5 **Security**: community-sync
  created sponsor names no longer sent to detection/review prompts (prompt-
  injection hardening).
- **2.104.0** (2026-12-02): platform-scoped patterns; **first start after upgrade
  rebuilds the patterns table once** — needs free disk for a second copy (~2 s per
  100k patterns); AdSieve groundwork; `max`/`step` bounds on settings API.
- **2.104.1** (2026-12-03): **BREAKING** — `community_sync_cron` retired (below);
  AdSieve sync relaunched; `WHISPER_CPU_THREADS` setting.
- **2.104.2–2.104.3**: AdSieve stats/Share UI; upgrade adds an episodes index
  (built once at start); feeds-list load fix.
- **2.104.4** (2026-12-04): **transcription chunk sizing now respects the container
  memory limit (cgroup v1+v2)** — directly relevant: the chart sets `limits.memory:
  12Gi` and previously MinusPod read host free memory inside the limited container
  (OOM-kill risk removed). **Security**: `filelock` 4.3.0 fixes 30 advisories
  (5 medium, 25 low). Removed a legacy startup backfill.
- **2.104.7** (2026-12-05): **BREAKING** — tag vocabulary removal (below); Pattern
  Cleanup "Fix new patterns automatically"; export-readiness perf.
- **2.104.9** (2026-12-07): date/time format settings; **OpenAI-compatible provider
  now sends `max_tokens`** (OpenAI/Azure/OpenRouter keep `max_completion_tokens`,
  400→other-name retry kept); **fix: max-tokens now reaches self-hosted
  OpenAI-compatible servers** (the lab's llama-swap `OPENAI_BASE_URL` class) —
  net-positive for this chart; anthropic/openai/certifi dep updates.
- **2.104.10** (2026-12-07): bundled libsndfile rebuilt on Ubuntu security update —
  **CVE-2025-52194, CVE-2026-109828**.
- **2.104.14** (2026-12-07): libsndfile rebuilt again — **CVE-2024-50613,
  CVE-2026-37555, CVE-2026-88386**; cryptography 51.0.1.
- **2.104.15** (2026-12-09): gPodder sync; image no longer carries its patched tar —
  **CVE-2026-18477, CVE-2026-18508** (image build now fails on older tar); matcher
  index cache under data dir.
- **2.104.16** (2026-12-09): local transcription moved to a helper process
  (faster-whisper/Parakeet only — the chart runs `WHISPER_BACKEND=openai-api`,
  remote whisper via llama-swap, so **no impact**); hard processing timeout
  re-enforced; cancel semantics.
- **2.104.17** (2026-12-10): block-reach audio cue (off by default); transcription
  language-detection acceptance fix; confirmed-ad re-download guard; YouTube
  metadata backfill index (perf); ONNX log color fix. **STABLE release**
  (re-verified: `prerelease: false`, published 2026-12-10T22:41:03Z, 13 KB body
  "Changes since 2.103.8, covering 2.104.0 through 2.104.17").

## Breaking changes in the range — enumerated (core artifact)

1. **2.103.1 — reviewer backends.** System One and TypeSafe no longer supported as
   the ad reviewer; it needs an LLM provider. On upgrade, a saved review provider
   or model naming System One resets to default (Same as pass); standby review
   models are cleared. The System One reviewer tuning fields (`refineBoundaries`,
   `reviewEvidenceEnter`, `reviewChoiceEnter`, `reviewProgrammeVeto`,
   `reviewBoundaryCapSeconds`, `reviewContextSeconds`) are removed from
   `GET /api/v1/settings` and config exports (older payloads still accepted,
   ignored). Detection/verification on System One unaffected.
2. **2.104.1 — `community_sync_cron` retired.** AdSieve syncs daily/weekly via
   `frequency` on `PUT /api/v1/settings/community-sync`; that route answers `cron`
   with 400 (`cron_retired`) and `enabled` with 400 (`use_consent`). A config
   import carrying `community_sync_cron` lists it as skipped.
3. **2.104.7 — tag vocabulary removed.** Sponsor tags, podcast tags and the tag
   vocabulary are removed; sharing tiers decide where a shared pattern applies.
   Stored tags stay in the DB, unused; nothing deleted. **Routes gone:**
   `GET /api/v1/tags/vocabulary`, `GET`/`PUT /api/v1/feeds/{slug}/tags`,
   `PUT /api/v1/sponsors/{id}/tags`; plus the `tags` field on sponsors,
   `sponsor_tags` in export overrides/submissions, `missing_tag` readiness warning
   and related fields. This build needs an **AdSieve server on client contract
   0.16.0** — an instance on an older server keeps receiving patterns but pauses
   votes/submissions until it upgrades. Config exports no longer contain feed tags
   (old exports with tags still import).

## In-repo pin/consumer inventory (re-verified this session)

| Surface | Finding |
|---|---|
| Chart image pin | `charts/minuspod/values.yaml:29` — `tag: 2.102.26-cpu`; the **only** version pin in the repo (grep `minuspod` repo-wide) |
| Chart env surface | `LLM_PROVIDER=openai-compatible`, `OPENAI_API_KEY=not-needed`, `OPENAI_MODEL=qwen3.6-27b-q6`, `WHISPER_BACKEND=openai-api`, `WHISPER_API_MODEL=whisper-large-v3`, `WHISPER_DEVICE=cpu`, `MINUSPOD_TRUSTED_PROXY_COUNT=1`, `AUTO_PROCESS_ENABLED`, `FEED_AUTH_ENABLED`, `TZ`; secret env: `MINUSPOD_MASTER_PASSPHRASE`, `OPENAI_BASE_URL`/`WHISPER_API_BASE_URL` (`https://llama.<domain>/v1`), `BASE_URL` (`https://minuspod.<domain>`) — **none intersects a Breaking-changes surface** |
| Probes | liveness/readiness `GET /api/v1/health:8000`; startup failureThreshold 60×5 s = 300 s headroom for migrations. `/api/v1/health` is not in any Removed list in the range |
| Dockerfile | none — no `containers/` consumer (unlike llama-swap/strata) |
| Version-pinned tests | none — `charts/minuspod/` has no `tests/` dir (glob: values, 3 templates, Chart.yaml, Chart.lock only) |
| renovate.json | **zero rules** matching `minuspod`/`ttlequals` (re-grepped) |
| Consumers (non-version) | `services/media/prod/values.yaml` (appset values entry + `media-minuspod` proxy entry), `custom-values/media/prod-values.yaml` (Bitwarden UUID) — ingress/secret wiring, no version coupling |
| Storage | PVC `charts/minuspod/templates/pvc-minuspod-default.yaml` — 10Gi request, RWO local-path; comment: node has ~16.5 GB free of 75 GB, shared; local-path does not enforce capacity |

## Risk assessment grounded in this repo's deployment

**No in-repo configuration change is required by any Breaking item** — the chart
seeds no reviewer provider (LLM is `openai-compatible`, so the 2.103.1 reviewer
rule is inert), no `community_sync_cron`, no tags, and the removed routes are
server-side only (nothing in-repo calls them). The genuine risks:

1. **HIGH-attention: one-time upgrade rebuilds on a tight node.** 2.104.0 rebuilds
   the patterns table (second copy needs free disk), 2.103.x/2.104.2–3 add indexes
   and tables at first start; 2.104.18 (secondary target) rebuilds the patterns
   table again for the `sponsorblock` source. The media node has ~16.5 GB free
   (PVC comment) and the chart's startup probe allows 300 s. Not a config edit,
   but a post-merge observation item: watch first boot, disk and probe.
2. **MEDIUM: behavior defaults flip on existing installs.** Adaptive refresh ON by
   default after upgrade (2.103.0) and the hard-timeout re-enforcement (2.104.16)
   change runtime behavior without any config change; both are upstream-intended
   and reversible in the Settings UI, not in the chart.
3. **LOW-MEDIUM: AdSieve contract gate (2.104.7).** If the live instance has
   community patterns/AdSieve enabled in its Settings DB, the 0.16.0 server
   contract requirement applies (votes/submissions pause otherwise). The chart
   configures nothing here — whether the running instance uses AdSieve is app-state,
   not repo-state → open question.
4. **LOW: llama-swap endpoint interaction.** 2.104.9's `max_tokens` switch for
   OpenAI-compatible endpoints carries the documented 400→retry-with-other-name
   fallback and fixes max-tokens reach for self-hosted servers — net positive for
   the `https://llama.<domain>/v1` seed. 2.104.4's cgroup memory fix directly
   benefits the 12Gi-limited pod. The 2.104.16 helper-process change does not
   apply (remote whisper backend).
5. **LOW: trusted-proxy posture.** `MINUSPOD_TRUSTED_PROXY_COUNT=1` predates the
   range (2.102.13, already in the current pin); no change in range touches it.
6. **Security upside (range):** filelock 4.3.0 (30 advisories), libsndfile
   rebuilds ×2 (5 CVEs), tar CVEs ×2, cryptography 51.0.1, setup-token protection
   fix (2.103.1), synced-sponsor prompt-injection hardening (2.103.5). The chart's
   hardened securityContext + `not-needed` keys posture benefits; nothing in the
   range invalidates the chart's env or securityContext.

## Secondary delta: 2.104.17 → 2.104.23 (the live PR head) — FLAGGED

2.104.18–2.104.23 carry **no Breaking sections**: SponsorBlock voting/stats/recut
(2.104.18, incl. the second patterns-table rebuild and **ad reviewer on by default
for NEW installs only** — existing installs keep their setting), reviewer-trim hold
rebalance (2.104.19), `audioRemoved` chip (2.104.20), `preciseCutEdges` off-by-
default (2.104.21), corrections DELETE route (2.104.22), reviewer fixes (2.104.23).
`v2.104.23` is **prerelease: true** upstream (re-verified via API). The chart's own
CAUTION comment (values.yaml:26-28) says *"only merge Renovate bumps that match
upstream STABLE release notes"* — merging the live PR head contradicts that rule;
retargeting to the stable 2.104.17 tag honors it. Coordinator/owner call.

## Recommendation

**NEEDS REVIEW** (AD-207 precedent shape): not "safe to merge" blind — the upgrade
carries one-time DB rebuilds on a tight-disk node, default flips and (if applicable)
the AdSieve contract gate — but **no repo configuration changes are required**, and
the security tailwind argues for moving soon. Two decisions precede the merge:
(i) target = stable `2.104.17-cpu` (recommended, matches the chart's CAUTION rule)
vs the live PR's prerelease head `2.104.23-cpu`; (ii) operator confirms the media
node has disk headroom for the patterns-table rebuild before the pod rolls.
Post-merge watch: first-boot startup probe (300 s budget), disk, and feed refresh
cadence (adaptive refresh default).

## Open questions (carried from Round 1 + new)

1. **Target version** — stable 2.104.17 vs live-PR prerelease 2.104.23: the card
   brief says v2.104.17; the chart's CAUTION comment and the upstream prerelease
   flag both argue stable. Coordinator/owner decision (Round-1 OQ1 stands).
2. **AdSieve usage in the live instance** — the 2.104.7 0.16.0 contract gate only
   bites if community patterns are enabled in the running Settings DB; app-state,
   not visible in-repo.
3. **Media-node disk headroom** — the patterns-table rebuilds (2.104.0, and 2.104.18
   on the secondary target) need free disk for a second copy; node state at ~16.5 GB
   free is the PVC comment's figure, unverified live (readonly k8s could not size
   node disks; owner/operator check).
4. Round-1 OQ2–4 (plain-tag content parity, prerelease inclusion in changelog
   fetches, Dependency Dashboard scope) unchanged.

## Sources (Round 2)

- raw `CHANGELOG.md` @main (fetched live this session; range 2.103.0–2.104.23
  read in full) — the authoritative range record given sparse git tags.
- GitHub API re-verification: `releases/tags/v2.104.17` (prerelease false,
  published 2026-12-10T22:41:03Z, 13 KB body with Breaking-changes section),
  `releases/tags/v2.104.23` (prerelease true, published 2026-12-13T22:23:05Z),
  `tags` listing (no `v2.102.26` tag; sparse ledger).
- Repo files (this worktree): `charts/minuspod/values.yaml` (full),
  `charts/minuspod/templates/secret-minuspod.yaml`, `pvc-minuspod-default.yaml`,
  `Chart.yaml`/`Chart.lock` (glob), `renovate.json` (grep: zero hits),
  `services/media/prod/values.yaml`, `custom-values/media/prod-values.yaml`.
- Round 1 section above (its fetches were same-session; load-bearing facts
  re-verified per the brief).

---

# RESEARCH — Round 3: Plain-tag parity (2.104.23) + Dependency Dashboard issue 92 scope

Research run 2026-12-14, `agent-research`, Round 3 — coordinator-commissioned
verification round on the owner's batched-round answers (Q4: verify plain-tag
parity in this run; Q5: investigate issue 92's scope). Both asks are live-source
verifications. Owner-ruled target stays **2.104.23-cpu**. Sources inline.

## TL;DR

1. **Plain-tag parity: FAIL — the lever is CLOSED.** Plain `2.104.23` and
   `2.104.23-cpu` are **different images**: the plain tag is the GPU/CUDA build
   (NVIDIA_* env, cudnn/cuBLAS LD_LIBRARY_PATH, whisper `small`, 2.8 GB / 26
   layers, amd64-only, **no `image.revision` label**); `-cpu` is the CPU build
   (no NVIDIA surface, `WHISPER_DEVICE=cpu`/`tiny`, 850 MB / 23 layers,
   amd64+arm64). Same upstream version, same entrypoint, same Ubuntu base — but
   switching the pin family would deploy a CUDA image onto the CPU media node.
   Round 1's "pin the plain tag → `v2.104.23` matcher hit → notes embed" lever is
   **not viable**; it does not re-open the embedding analysis. Embedding stays
   blocked for the `-cpu` family; the link-only `changelogUrl` (Round 1's
   validated rule) remains the guaranteed deliverable.
2. **Issue 92: UNRELATED to minuspod.** The dashboard's lookup failures are six
   **NuGet** packages (`no-result`) all from
   `containers/audio-ad-detection/src/AudioAdDetection.csproj` — a C# project in
   this repo. minuspod appears in the dashboard only as a **successful** lookup
   (Open updates list, `2.102.26-cpu → 2.104.23-cpu`; PR 129 listed with a
   rebase checkbox). PR 129's "Some dependencies could not be looked up" banner
   is Renovate's repo-wide warning attached when the dashboard carries ANY lookup
   failure — it is not about this dep and needs no action for AD-216.

## Ask 1 — plain-tag parity for 2.104.23 (owner Q4): verdict NOT viable, lever closed

Registry walk via `registry-1.docker.io` (token from `auth.docker.io`,
scope `repository:ttlequals0/minuspod:pull`), fetched this session:

| | `2.104.23` (plain) | `2.104.23-cpu` |
|---|---|---|
| index mediaType | oci.image.index | oci.image.index |
| platforms | linux/amd64 + 1 attestation (`unknown/unknown`) | linux/amd64 + linux/arm64 + 2 attestations |
| amd64 child digest | `sha256:4dbd2276…bdc` | `sha256:6055ff5f…c6` (**different image**) |
| layers / total size | 26 / **2,805,688,317 B (~2.8 GB)** | 23 / **847,823,852 B (~848 MB)** |
| `WHISPER_MODEL` / `WHISPER_DEVICE` | `small` / (unset → GPU default `cuda`) | `tiny` / `cpu` |
| NVIDIA surface | `NVIDIA_VISIBLE_DEVICES=all`, `NVIDIA_DRIVER_CAPABILITIES=compute,utility`, `NVIDIA_REQUIRE_CUDA=cuda>=12.0`, `LD_LIBRARY_PATH=…nvidia/cudnn/lib:…cublas/lib:…cuda_runtime/lib:…cufft/lib:…curand/lib:…cuda_nvrtc/lib` | none |
| `org.opencontainers.image.revision` label | **absent** | present (`74289b3ab84d…`) |
| Entrypoint / base labels | `/app/entrypoint.sh`; Ubuntu base labels only (same as `-cpu`, Round 1) | same |

- **Different digests, different images** — not a manifest aliasing.
- Build provenance confirmed from the upstream repo (`raw.githubusercontent.com/
  ttlequals0/MinusPod/main/`): `Dockerfile` installs the `nvidia-*-cu12` pip
  wheels and documents "GPU access is injected by the NVIDIA container runtime,
  driven by the NVIDIA_* env vars"; `Dockerfile.cpu` is the CPU-only base with
  "WHISPER_DEVICE=cpu and WHISPER_MODEL=tiny: defaults tuned for CPU hosts".
  The plain tag family is the GPU build; the `-cpu` family is Dockerfile.cpu.
- Matcher note (moot given the content verdict): had the content matched, a plain
  `2.104.23` pin WOULD hit `getExactReleaseMatch` (`v2.104.23`.endsWith(`2.104.23`))
  and notes would embed — but the plain image is a CUDA build the media node
  cannot run (the chart seeds `WHISPER_BACKEND=openai-api`, remote whisper via
  llama-swap, on a non-GPU node). Also note the plain config lacks the
  `image.revision` label, so the `gitRef` fallback branch that exists for `-cpu`
  configs doesn't even exist there.
- **VERDICT: plain tags are a DIFFERENT image → the pin-family-switch lever is
  CLOSED. Round 1's embedding analysis is NOT re-opened.** For the owner-ruled
  `2.104.23-cpu` target, embedded notes remain blocked by the tag-family
  mismatch (Round 1 Q3); the Round-1 validated `sourceUrl` + link-only
  `changelogUrl` rule stays the shipped-safe shape (link-only, zero lookup risk).
- Consistency checks: both tag families exist for the target version (the plain
  walk resolved, no 404); `2.104.23` labels carry `image.version: 2.104.23` in
  both, so the version string itself is shared — only the build differs.

## Ask 2 — Dependency Dashboard issue 92 scope (owner Q5): UNRELATED to minuspod

Read via `readonly-forgejo.get_issue_by_index({owner: "CuratedForest",
repo: "SpencersLab", index: 92})` (fetched this session; body 41 KB, opened by
the dashboard itself, user `tms`):

- **The failure list is explicit and complete.** "Repository Problems → ⚠️ WARN:
  Package lookup failures", followed by exactly six lookups, all `no-result`:
  `Microsoft.Extensions.Logging.Console`, `Microsoft.Extensions.Logging`,
  `Microsoft.Extensions.Hosting`, `MQTTnet`, `SoundFingerprinting`,
  `NAudio.Core` — "Files affected:
  `containers/audio-ad-detection/src/AudioAdDetection.csproj`".
- **In-repo corroboration:** that csproj exists in this worktree and its six
  `<PackageReference>` entries are exactly those six packages
  (`NAudio.Core 3.3.0`, `SoundFingerprinting 18.0.0`, `MQTTnet 5.2.0.1603`,
  three × `Microsoft.Extensions.* 10.0.15`). One-to-one match — the failures are
  the audio-ad-detection C# project's NuGet lookups, nothing else.
- **minuspod's dashboard status is a SUCCESS.** The issue body lists PR 129 under
  "Open — the following updates have all been created" with a rebase checkbox
  (`renovate/ttlequals0-minuspod-2.x` → v2.104.23), and the managed-deps section
  shows `charts/minuspod/values.yaml: ttlequals0/minuspod 2.102.26-cpu →
  [Updates: 2.104.23-cpu]` — a resolved lookup with a concrete update, i.e. the
  opposite of a lookup failure. No minuspod line appears in any failure section.
- **PR 129's banner explained:** "Some dependencies could not be looked up.
  Check the Dependency Dashboard (issues/92)" is Renovate's repo-wide warning
  appended to PR bodies whenever the dashboard carries any lookup failure; it is
  not dependency-specific. The dashboard proves the only failures are the six
  audio-ad-detection NuGet packages.
- **Verdict: issue 92 does NOT touch ttlequals0/minuspod.** No action for AD-216.
  (Separate, out-of-scope observation for the coordinator: those six NuGet
  lookups failing `no-result` is a real repo-hygiene item — the audio-ad-detection
  dep gets no Renovate updates until it's fixed — but it belongs to a different
  dep, not this ticket.)

## Open questions after Round 3

- Round-2 OQ1–3 unchanged (target is owner-ruled 2.104.23-cpu per this brief;
  AdSieve usage and media-node disk headroom remain app-state/operator checks).
- Round-1 OQ2 CLOSED (this round, verdict above). Round-1 OQ4 CLOSED (this
  round, verdict above). Round-1 OQ3 (prerelease inclusion in changelog fetches)
  remains unverified and matters only if the link-only rule is later upgraded to
  embedding — with the lever closed, embedding is unreachable for the `-cpu`
  family anyway, so OQ3 is now moot-in-practice.

## Sources (Round 3)

- registry-1.docker.io manifest/config walk for `2.104.23` and `2.104.23-cpu`
  (token via auth.docker.io; index + amd64 child manifests + both image configs:
  labels, env, entrypoint, layers, sizes) — fetched this session.
- raw.githubusercontent.com `ttlequals0/MinusPod/main/Dockerfile` and
  `Dockerfile.cpu` (build-provenance grep: NVIDIA wheels vs CPU-only base).
- `readonly-forgejo.get_issue_by_index` CuratedForest/SpencersLab issue 92
  (full body, both failure section and managed-deps section) — fetched this session.
- This worktree: `containers/audio-ad-detection/src/AudioAdDetection.csproj`
  (six PackageReference entries, one-to-one with the failure list).
- Round 1 + Round 2 sections above (mechanics claims: matcher fallbacks,
  validated packageRule, tag-family mismatch).