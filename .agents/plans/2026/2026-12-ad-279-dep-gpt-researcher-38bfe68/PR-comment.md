# Research findings — assafelovic/gpt-researcher git-refs digest `5cdad9c` → `38bfe68`

Card: [AD-279](https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/DGP6fHAQwQFxuY8Fi) · PR: <https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/1> · Branch: `renovate/assafelovic-gpt-researcher-digest`

## Round 1 — external changelog source

- Upstream **does** maintain a changelog source: rich GitHub Releases (v3.6.0 … v3.8.1, actively maintained, detailed release bodies) — but **no CHANGELOG file** (root tree at `38bfe68` has zero changelog-name matches).
- **Embedded Release Notes are structurally impossible for this dep.** The pin is a git-refs digest (repo customManager): the PR "version" is `main`, which matches none of Renovate's four release-tag matcher paths against the `v3.x` tag family. Zero resolved releases suppresses the whole Release Notes section, compare links included (the wekan precedent). `extractVersion` is the known trap and stays out — it would break the lookup gate.
- **Link-only is the viable, zero-risk shape:** a packageRule with `sourceUrl` + `changelogUrl` (`https://github.com/assafelovic/gpt-researcher/releases`) is pure PR-body link rendering — no lookup impact, and no github.com token needed (nothing is fetched).
- **Finding:** this dep has no renovate.json rule of its own, so the standing policy fires — the rule above gets added (matcher confirmed against the live config first). Ceiling stated explicitly: a link, never embedded notes.

## Round 2 — version-change analysis (559 commits, 2026-06-23 → 2026-11-28)

Range spans upstream releases v3.6.0, v3.6.1, v3.7.0, v3.8.0 plus mainline up to the pin (the pin tip itself is a scraper-hardening merge).

| Area | Change | Risk to this repo |
|---|---|---|
| Context filter (v3.7.0) | Default silently flips from embeddings to keyword BM25; `CONTEXT_FILTER=embeddings` preserves the old path | The one real behavior change — quality-behavior, not a break; the chart's "embeddings unconditionally" premise goes stale |
| Frontend `/outputs` proxy | Build-time rewrite replaced by a runtime route handler with fallback chain | Chart's `NEXT_PUBLIC_BACKEND_URL` still lands on the chain's terminal value — function preserved; Dockerfile/values comments go stale |
| Python floor | `requires-python >=3.12` | Chart base `python:3.13-slim-bookworm` satisfies it; the python-3.13 hold stays correct |
| numpy pin | Widened to `<2.5.0`; numpy 2.4.x ships cp313 wheels | No source build, no compiler need; the hold rule stays correct, its stated premise drifts |
| Frontend build | `package-lock.json` now exists → deterministic `npm install` | Stability improvement; resolved tree shifts vs the old build |
| Security fixes in range | brotli CVE-2025-6176 pin, URL guard for 100.64/10 + backslash rejection, bounded scraper streaming, PyMuPDF (AGPL) → pypdf/pypdfium2 | Positive — several fixes ride this bump |

Backend facts re-verified at `38bfe68`: entrypoint module, `/files/` probe endpoint, `run_server.py` all present — no build/deploy breakage. Watch items (no action required): v3.8.0's 300 s LLM idle timeout (the chart pins all LLM envs explicitly and llama-swap streams tokens, so risk is low); v3.8.1-only security fixes (WebSocket Origin validation, `RESTRICT_CLIENT_MCP_STDIO`) are NOT in this range — a future bump picks them up.

## Recommendation

**needs review.** Not an unqualified pass: 559 commits across four releases with one silent behavior flip (context selection), a frontend proxy-architecture change, and a widened numpy range — none of which break the build or the deployment, all of which deserve a human look, plus a post-merge smoke of a research run and a report-image fetch. No configuration edits are required: the container builds and runs at `38bfe68` with zero changes. Optional owner decision to surface: set `CONTEXT_FILTER=embeddings` to preserve today's context behavior exactly (keyword BM25 is upstream's benchmarked default; embeddings would then be removable from the image).
