# RESEARCH — AD-279: gpt-researcher git-refs digest 5cdad9c → 38bfe68 (PR #1)

Research round C01, 2026-12-16, `agent-research`. All claims sourced: GitHub API /
raw.githubusercontent.com fetches at the named commits, PyPI JSON API, and
file:line in this repo. Renovate mechanics cited from the `dependency-management`
skill (verify-and-cite per C01 notes; not re-derived).

## TL;DR

- Upstream **does** maintain a changelog source — rich GitHub Releases (v3.6.0 …
  v3.8.1) — but no CHANGELOG file; standing-policy trigger is **YES** (link-only
  rule viable; embedded notes structurally impossible under a git-refs digest).
- The range is **559 commits / ~5 months**, spanning upstream releases v3.6.0,
  v3.6.1, v3.7.0, v3.8.0 plus mainline up to the pin.
- No hard break to this repo's build/deploy: every Dockerfile structural
  assumption re-verified at the target commit; several in-range security fixes.
- One genuine behavior change: v3.7.0's context filter defaults to keyword/BM25
  (embeddings become opt-in via `CONTEXT_FILTER=embeddings`) — the chart's
  "embeddings unconditionally" premise goes stale.
- Recommendation: **needs review** (see Recommendation section).

## Round 1 — external changelog source

**Does upstream maintain a changelog?** Yes, as GitHub Releases — not a file.
The repo root at `38bfe68` has no CHANGELOG/RELEASES-style file (root tree
listing, 45 entries, zero changelog-name matches:
`api.github.com/repos/assafelovic/gpt-researcher/git/trees/38bfe68…`). GitHub
Releases are actively maintained with detailed, auto-generated "What's Changed"
bodies plus curated "Changes to note" sections: v3.8.1 (2026-12-16), v3.8.0
(2026-11-09), v3.7.0 (2026-09-26), v3.6.1 (2026-08-23), v3.6.0 (2026-07-18) —
fetched live from `api.github.com/repos/assafelovic/gpt-researcher/releases`.
Release tag family is `v<semver>` (`v3.8.1`…`v3.4.0`, older `v.X.Y.Z`; tags API).

**Is the source repo accessible?** Yes — public on github.com
(`api.github.com/repos/assafelovic/gpt-researcher`: `private: false`,
`default_branch: main`, 31.2k stars, Apache-2.0). The repo's own CI clones from
github.com at build time (`containers/gpt-researcher/Dockerfile:26`), so egress
from builds is proven; this session reached the GitHub API unauthenticated.

**Could Renovate be configured to track external changelogs for this dep?**
Partly — link-only, never embedded:

- The pin shape is a **git-refs digest**: this repo's customManager
  (`renovate.json:147-154`) uses the no-branch twin — version = default branch
  `main`, digest = the pinned commit SHA. The PR's "version" is therefore
  `main`, which matches no `v3.x` release tag on any of Renovate's four
  release-matcher paths (dependency-management skill, AD-207/AD-214 findings —
  `tag.endsWith(version)`, exact, `v`-prefixed, gitRef). Zero resolved releases
  suppresses the whole Release Notes section, compare links included (the
  wekan precedent recorded at `renovate.json`'s wekan rule description,
  AD-166 D33). This is cf-166's structural finding and it re-verifies:
  **embedded notes are impossible for this dep under a git-refs digest pin**,
  at any config. `extractVersion` is the known trap here and stays out (it
  would break the lookup gate — dependency-management skill).
- **Link-only is viable and zero-risk**: a packageRule with `sourceUrl` +
  `changelogUrl` (`https://github.com/assafelovic/gpt-researcher/releases`) is
  pure PR-body link rendering with no lookup impact (AD-207's shipped shape;
  `changelogUrl` never fetches). A rule would need to match the customManager
  dep's fully-qualified git packageName (`renovate.json:114` note) — the
  appended config chunk should confirm the matcher with
  `global-renovate test_package_rules` (inline `configContent`; 44.x validator
  is a schema checkbox only, prod runs 45.28.5).
- **GitHub-token caveat**: this dep's source is github.com while Renovate runs
  self-hosted on Forgejo, so any actual *fetch* from github.com needs a
  github.com PAT (card text + dependency-management skill: the lab's donor
  token is already wired for github.com fetches — it served llama-swap). A
  link-only `changelogUrl` needs **no token at all** (nothing is fetched),
  which makes it the only shape that works regardless of token state — and
  also the only shape that works given the matcher mismatch above.

**Standing-policy trigger: YES** — "does this dep have an upstream changelog
source that a renovate.json rule could point at?" is answered **YES**: the
GitHub Releases page is a real, actively-maintained changelog source (verified
live above), and the dep currently has **no** renovate.json rule of its own
(only the python-base hold at `renovate.json:318-327`), so the standing
policy's "no rule at all" clause applies. The rule to add is the AD-207
`sourceUrl` + link-only `changelogUrl` shape — with the explicit caveat that
the ceiling is a link, not embedded notes (git-refs digest, matcher mismatch).
cf-166's prior "NO" is contradicted on the source-existence half — see
Contradictions below; the trigger wording is about a *pointable source*, and
one exists.

## Round 2 — version-change analysis (5cdad9c → 38bfe68)

**Scope.** GitHub compare API
(`compare/5cdad9cb…38bfe681…`): **559 commits**, status `diverged`
(behind_by 15 — normal for a point-to-point compare), file list truncated at
300. Pin dates (commits API): `5cdad9c` = 2026-06-23 ("Merge PR #1795, docs:
upgrade MiniMax default model to M3"), `38bfe68` = 2026-11-28 ("Merge PR #2376,
fix(scraper): stream and cap response size in BeautifulSoupScraper" — the pin
tip IS a security-adjacent scraper hardening merge). The range therefore spans
upstream releases **v3.6.0 + v3.6.1 + v3.7.0 + v3.8.0** (release notes above)
plus mainline commits toward v3.8.1 (released 2026-12-16, after the pin).
Areas touched (file-list census): frontend 87, deep_agents 73, docs 57, evals
39, backend 13, plus root Dockerfile/docker-compose/.env.example.

**Breaking changes / deprecations / migrations — repo-grounded:**

1. **Context-filter default flip (v3.7.0) — the one real behavior change.**
   At `5cdad9c` there is no `gpt_researcher/context/select.py`/`lexical.py`
   (both 404 at the old pin, 200-era modules at the new) and no CONTEXT_FILTER
   in config — embeddings were the only path, exactly as
   `charts/gpt-researcher/values.yaml:71-77` documents ("context pipeline
   calls embeddings unconditionally"). At `38bfe68`, `select.py` defines
   `CONTEXT_FILTERS = (auto, jev, keyword, embeddings, none)` and `auto`
   resolves to **keyword BM25** without `TYPESAFE_API_KEY` (select.py:45);
   the chart sets no TYPESAFE key (values.yaml env list). Net: research-run
   context selection silently switches from embedding similarity to keyword
   ranking; the baked-in `all-MiniLM-L6-v2` model
   (`containers/gpt-researcher/Dockerfile:41`, `EMBEDDING` env at
   values.yaml:77) becomes unused on the default path. Upstream benchmarks it
   as "matched or beat embeddings" (v3.7.0 release notes) and every failure
   degrades to keyword (select.py docstring), so this is a quality-behavior
   change, not a break. **Preserve-old-behavior knob: set
   `CONTEXT_FILTER=embeddings`** (select.py:29-35) — a chart-values decision,
   human's call, not required for the container to run.
2. **`/outputs` proxy moved from build-time rewrite to runtime route handler.**
   At `5cdad9c`, `frontend/nextjs/next.config.mjs` rewrote `/outputs/*` via
   `NEXT_PUBLIC_BACKEND_URL` (the shape the frontend Dockerfile comment and
   values.yaml:7 describe). At `38bfe68` the rewrite is **gone** from
   next.config.mjs and replaced by `app/outputs/[...path]/route.ts` — a
   force-dynamic runtime proxy with fallback chain
   `GPTR_API_URL → NEXT_PUBLIC_GPTR_API_URL → NEXT_PUBLIC_BACKEND_URL →
   localhost:8000` plus a path-traversal guard. The chart sets
   `NEXT_PUBLIC_BACKEND_URL=http://localhost:8000` (values.yaml:126), which
   still lands on the fallback chain's terminal value → **function preserved**,
   but the Dockerfile/values comments describing the rewrite are stale.
3. **Embedding env deprecation runs the chart's way.** `EMBEDDING_PROVIDER`
   is deprecated in favor of the `EMBEDDING` string (config.py at both pins —
   the old pin already accepted `EMBEDDING`, values.yaml:77 uses it) — no
   chart change needed.
4. **Python floor 3.12** (pyproject `requires-python = ">=3.12"`,
   `.python-version` = 3.12.1 at `38bfe68`; v3.7.0 notes) — the chart's
   `python:3.13-slim-bookworm` base (Dockerfile:17) satisfies it, and the
   renovate python-3.13 hold (`renovate.json:318-327`) stays correct.
5. **numpy pin widened, hold rationale goes stale.** requirements.txt at
   `5cdad9c`: `numpy>=2.0.0,<2.3.0`; at `38bfe68`: `numpy>=2.0.0,<2.5.0` —
   pip may now resolve numpy 2.4.x, where the hold rule's description
   ("upstream requirements transitively pin numpy 2.2.6") is outdated.
   Verified on PyPI JSON API: numpy **2.4.6 ships cp313 wheels**, so the
   3.13 base still installs wheels, no source build, no compiler need — the
   hold remains *correct*, only its stated premise drifts.
6. **LangChain v1 is NOT in range** — `langchain>=1.0.0` is present at both
   pins (requirements.txt at `5cdad9c`), so the big v1 jump predates the old
   pin; no new major framework migration here.
7. **Frontend build assumptions all re-verified at `38bfe68`**
   (`frontend/nextjs/package.json`): `@ducanh2912/next-pwa` still a
   **devDependency** `^10.0.1` (the Dockerfile:39 `--save-prod` promotion is
   still required and still correct), `framer-motion ^9.0.2`, `react ^18`,
   `next ^14.2.28`, `helpers/getHost.ts` present; csstype is not a direct
   dependency, so the Dockerfile:50 `csstype@3.2.3 --no-save` overlay stays a
   harmless no-op-or-fix. New: `package-lock.json` now exists at `38bfe68`
   (404 at the old pin) — `npm install` becomes lockfile-deterministic, a
   stability improvement, though the resolved tree shifts vs the old build.

**Backend deploy facts re-verified at `38bfe68`:** `backend/server/app.py`
exists (ENTRYPOINT `uvicorn server.app:app` from WORKDIR `/app/backend`,
Dockerfile:52-54), the `/files/` endpoint the liveness/readiness probes hit
(values.yaml:87,94) is present in server/app.py, and `backend/run_server.py`
exists. No entrypoint or probe-path breakage.

**Security fixes in range** (verified at the target commit where noted):

- `brotli>=1.2.0` pin with the CVE-2025-6176 decompression-bomb comment
  (requirements.txt at `38bfe68`; landed with v3.6.0's "security: sanitize
  untrusted content, add SECURITY.md, pin brotli", #1820).
- URL guard blocks `100.64.0.0/10` shared address space — verified present in
  `gpt_researcher/utils/url_security.py` at `38bfe68` (#2349).
- `validate_url` backslash rejection (#2382) — backslash guard verified in
  url_security.py at `38bfe68`.
- BeautifulSoupScraper bounded streaming reads (#2376) — this IS the pin's
  tip commit (diff reviewed: `stream=True`, chunked cap at MAX_CONTENT_BYTES,
  response close on all paths).
- PyMuPDF (AGPL) replaced by pypdfium2/pypdf (#2353) — verified: requirements
  at `38bfe68` carry `pypdf>=5.5.0` + `pypdfium2>=4.30.0`, no PyMuPDF.
- NOT in range (post-pin, v3.8.1-only): WebSocket Origin validation and
  `RESTRICT_CLIENT_MCP_STDIO` (#2382/#2383 tail; `RESTRICT_CLIENT_MCP_STDIO`
  absent from server/app.py at `38bfe68`) — the pin predates them; a future
  bump to v3.8.1+ would pick them up.

**Other v3.8.0 behavior changes touching this deployment:** LLM idle timeout
— a call silent for 300 s now fails (tune `LLM_TIMEOUT`, `0` disables); the
chart sets no `LLM_TIMEOUT`, and the lab llama-swap models stream tokens, so
expected risk is low but worth a watch on slow 27B lanes. `generate_report`
now raises when every LLM attempt fails instead of returning an empty report
(#2219). Default `SMART_LLM` changed to `openai:gpt-6-sol` — **no effect**:
the chart pins all three LLM envs explicitly (values.yaml:60-62). The root-`.env`-no-longer-copied change
(#1517-era Docker work) does not touch this repo's own Dockerfiles.

## Contradictions

- **cf-166 vs live Round 1:** cf-166 classified this dep's changelog source
  "NO". The embeddable-notes half re-verifies (git-refs digest → version
  `main` matches no `v3.x` tag → no section, cf-166 correct on mechanics), but
  the **source-existence half is refuted**: rich GitHub Releases exist and are
  actively maintained. The standing-policy trigger wording ("a source a
  renovate.json rule could point at") is satisfied by a link-only rule — the
  exact shape AD-207 shipped under a fired trigger. Weighing: trigger = YES,
  with the link-only ceiling stated explicitly so the appended config chunk
  sets expectations (link, not embedded notes).

## Implications for the plan

- The standing policy fires: coord should append the conditional renovate.json
  config chunk (Q1 answer) — `sourceUrl` + link-only `changelogUrl` on a rule
  matching the git-refs dep, with the 41→42 count re-pins same wave, matcher
  confirmed via `test_package_rules` first.
- PR comment should carry: the link-only ceiling (why no Release Notes will
  ever appear for this dep), the 559-commit/4-release scope, the
  CONTEXT_FILTER behavior flip as the one decision-worthy item, and the
  security-fix list.
- Optional human decisions to surface (not required to merge): set
  `CONTEXT_FILTER=embeddings` to preserve today's context behavior; refresh
  the stale comments (frontend Dockerfile:8-9, values.yaml:7,71-77,
  renovate.json:320 numpy premise).

## Open questions

- Whether the lab wants keyword BM25 (upstream default, benchmarked equal-or-
  better, embeddings model then removable from the image) or
  `CONTEXT_FILTER=embeddings` (preserves current behavior exactly) — human/
  owner call, surfaced via the PR comment; not a blocker for the digest bump.
- The exact packageRule matcher for the customManager git-refs dep (fully-
  qualified packageName shape) — for the appended config chunk to confirm
  with `test_package_rules`; out of C01 scope.

## Adjacent

- The PR branch's base drift (`python:3.15-slim`/`node:24` context lines vs
  main's 3.13-hold/`node:26`) is Renovate/human rebase hygiene per the plan's
  Risks — untouched by this research; the digest lines themselves apply
  cleanly (`mergeable: true` per the plan).
- `evals/context_filter/` (39 files in range) is upstream's benchmark harness
  for the context-filter change — useful if the owner wants to evaluate
  keyword vs embeddings on lab workloads.

## Recommendation

**needs review.** Not an unqualified pass: 559 commits across four upstream
releases with one silent behavior flip (context selection: embeddings →
keyword BM25, with an opt-in knob to preserve the old path), a frontend
proxy-architecture change whose in-repo comments go stale, a widened numpy
range that outdates the hold rule's stated premise, and a now-lockfile-driven
frontend build — none of which break the build or the deployment, all of
which deserve a human look (plus a post-merge smoke of a research run and a
report-image fetch). No configuration edits are required either: the container
builds and runs at `38bfe68` with zero changes — every Dockerfile structural
assumption re-verified at the target commit, probes intact, chart envs all
still valid — `CONTEXT_FILTER=embeddings` is optional preservation, not a
requirement.