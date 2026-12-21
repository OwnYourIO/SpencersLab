# RESEARCH.md — AD-401 gptr-mcp embedding lane

## AD-401 engine-support round (coord-commissioned, 2026-12-20)

Round: `agent-research`, one scoped ask — can the fleet's CURRENTLY PINNED serving engines serve the R1 NemoChunk (NemoChonk) breakouts and the swift-spellbreaker requantize output? Storm lane: repo pin reads + live GHCR blob pulls + GitHub API + Docker Hub API. `dev-gptr-mcp` NOT used (hard constraint honored — zero calls). Prior art extended, not redone: cf-207 RESEARCH.md (`.agents/plans/2026/2026-12-cf-207-dep-llama-swap-v281-research/RESEARCH.md`), R1 (`/tmp/opencode/gptr-model-breakouts/RESEARCH-r1-nemochunk.md`), R2/R5 (same folder).

### TL;DR

1. **NemoChonk GGUF: NOT servable at the pinned `unified-vulkan-284`.** Its llama.cpp base (commit `e903ca76`, 2026-12-16) predates ALL THREE NemoChonk PRs. Servable at **v285** (base + MTP landed), but v285 lacks the #35206 recurrent-rollback fix — that rides a future release (v286+).
2. **NemoChonk `.rad`: blocked on the radiance pin 2.10.1 → 2.11.0**, which exists on Docker Hub (2026-12-19); no renovate hold — the bump rides a renovate PR whose merge is a human/owner leg.
3. **swift-spellbreaker Q6_K requantized GGUF: servable at the PINNED v284** — qwen4exp arch has been upstream since 2026-08-27, far inside the pinned engine's base.
4. **R1 citation correction:** llama.cpp PR #35025 was CLOSED and superseded; the landed PRs are #35028 + #35052 + #35206.

### Key findings

**F1 — The pinned engine and its llama.cpp base (verified: GHCR config blob, this run).**
- Chart pin: `charts/llama-swap/values.yaml` L1008–1010 — `ghcr.io/mostlygeek/llama-swap:unified-vulkan-284` with the renovate annotation. (cf-207 recorded the pin at 266→281; the repo has since moved to **284** — the current pin, re-read this run.)
- Pulling the `unified-vulkan-284` amd64 image config from GHCR: build arg **`LLAMA_COMMIT_HASH=e903ca76022b9136667d7fcb87209d85f96138fe`** — the "mg: llama-swap unified fork configuration" commit, dated **2026-12-16T21:11:46Z**, living in `ggml-org/llama.cpp` (the v274-era fork cf-207 R2.2 documented: the unified image carries a llama-swap-maintained fork rebased on upstream frequently).
- llama-swap release cadence (GitHub releases API): v282 2026-12-12, v283 2026-12-15, v284 2026-12-17, **v285 2026-12-20T02:56Z** (current latest). v285's config blob: `LLAMA_COMMIT_HASH=98633fbb0bc3ed0f9358b8a927c6b053dd1deaac` ("mg: llama-swap unified fork configuration", 2026-12-19T12:26:11Z).

**F2 — The NemoChonk llama.cpp PR chain, and what each engine base carries (verified: GitHub API).**
- **R1's PR #35025 citation is stale**: PR #35025 ("support the recurrent replay in the NemoChonk GDP layers") was **closed 2026-12-19 as superseded** by ggerganov's ruling — it never landed as-is. Its content landed via:
  - **#35028** "model : add Mistral NemoChonk Nano and Flash support" — merged **2026-12-17T22:02:16Z** (base arch).
  - **#35052** "model : support built-in MTP for NemoChonk" — merged **2026-12-18T00:21:20Z**.
  - **#35206** "models : enable NemoChonk recurrent rollback" — merged **2026-12-19T15:16:29Z** (merge commit `67c5ad3`). Per #35025's own bench table, WITHOUT #35206 MTP still works but every rejected draft restores a checkpoint (33.6 tok/s, 36 restores vs 35.4 tok/s, 0 with the fix) — a performance/rollback-efficiency fix, not a load blocker.
- **Ancestry checks (GitHub compare API, this run):**
  - v284 base `e903ca76` vs `67c5ad3`: `diverged, ahead_by 118, behind_by 1` — **none of #35028/#35052/#35206 is in the pinned v284 engine.** The model would fail to load (unknown arch).
  - v285 base `98633fbb`: `#35028 → v285base: behind_by 0` and `#35052 → v285base: behind_by 0` — **both IN**; `98633fbb...67c5ad3: ahead_by 2` = exactly `075e6c75d` (server: drop u8path #35218) + `67c5ad3dd` (#35206) — **#35206 is NOT in v285** (the v285 fork base was cut ~3 h before the merge).
- Open upstream, not merged: #35165 (NemoChonk tensor parallelism), #35176 (indexer_top_k as n_kv_max) — relevant only if a future multi-GPU llama.cpp lane is ever wanted.

**F3 — qwen4exp arch: present long before both engine bases (verified: GitHub API).** First merged PR "model: add Qwen3.8-Flash-Next (qwen4exp)" #27742 merged **2026-08-27** (35 merged qwen4exp PRs total, follow-up fixes through September). The swift-spellbreaker requantize route (R2/R5: Stage A tensor substitution → Stage B convert with qwen4exp support + `llama-quantize` Q6_K with the published imatrix; output arch = qwen4exp, the same 180B-class family arch as fn per R4) therefore needs **no engine bump**: the pinned v284 base (2026-12-16) carries qwen4exp by a ~4-month margin, comfortably past R5's "b12986+" floor. Conversion tooling (the Stage-B convert script + `llama-quantize`, the `llama_tools.py convert-cyber` precedent) is a tooling concern on its own leg — not an engine-support blocker; the pinned image ships `llama-server`/`llama-cli`/`llama-bench`/`llama-tts` (config-blob COPY lines).

**F4 — Radiance side (verified: repo + Docker Hub).**
- Pin: `charts/radiance/values.yaml` L497–500 — `docker.io/stilldeadcode/radiance` tag `"2.10.1"` with the inline renovate annotation (`datasource=docker`).
- `docker.io/stilldeadcode/radiance` **2.11.0 exists on Docker Hub** (published 2026-12-19T14:44Z; `latest` = same). R1's precondition (mistrallarge5 arch via radiance PR #1394, shipped 2.11.0 2026-12-19) is satisfied by a real published image — the 2026-12-20-rebuilt `.rad` containers load on ≥2.11.0 only.
- **Bump mechanics:** `renovate.json` carries **no** packageRule for `docker.io/stilldeadcode/radiance` (grep: zero hits; the only docker holds are helm/busybox/node/docker-dind/n8n etc.) — the inline annotation is handled by the default docker manager, so the 2.10.1 → 2.11.0 bump rides a **renovate PR**, and its merge + ArgoCD sync is the human/owner leg (repo hard rule: never hand-bump image tags; no agent edits the pin by initiative). No owner-only blocker beyond the ordinary merge decision.

**F5 — Renovate posture on llama-swap (verified: repo).** The packageRule (renovate.json L299–308) scopes versioning to `unified-vulkan-<N>` with `sourceUrl` + link-only `changelogUrl` — **no `allowedVersions` hold** — so a 284 → 285 (or newer) PR is proposed mechanically. Whether one is open on the forge right now is a coord read (`readonly-forgejo`), not established here.

### Contradictions and how to weigh them

- **R1's "PR #35025 carries the arch" vs the live PR state.** #35025 is closed-unmerged; the landed trio is #35028/#35052/#35206. Weighed: live GitHub API state wins; R1's substance (arch support exists, dates around 2026-12-17..19) survives, its citation does not.
- **cf-207's pin facts (266→281) vs today's pin (284).** cf-207 is history, not drift: the chart advanced to 284 since; its engine-fork mechanics (v274 fork, flag re-audit practice) extend cleanly — a 284→285 bump moves the engine base `e903ca76`→`98633fbb`, so the repo's own flag re-audit practice (cf-207 R2.2; values.yaml L1002–1007 records the precedent, currently describing the older b11810 era) is due with any llama-swap bump that carries this breakout.
- **v285 "serves NemoChonk" vs "v285 lacks #35206".** Not a contradiction: base load+generate works on v285; the rollback fix only removes checkpoint-restore overhead under MTP draft rejection. Verdict wording keeps both true.

### Verdict per build

| Build | At pinned engine/pin | At next bump | Lever |
|---|---|---|---|
| **NemoChonk GGUF family** (`mrfakename/...-GGUF`, MXFP4_MOE et al.) | **NOT servable** — v284 base (2026-12-16) predates #35028/#35052/#35206; arch unknown → load fails | **Servable at v285** (base + MTP); full MTP rollback efficiency at the first llama-swap release whose base includes #35206 (v286+, uncut as of 2026-12-20) | Merge the renovate llama-swap 284→285 PR (rule exists, no hold); flag re-audit per repo practice |
| **NemoChonk `.rad`** (`1337Hero/nemochonk-nano-native-radiance`) | **Blocked** — pin 2.10.1 < required 2.11.0; the 2026-12-20-rebuilt containers do not load on 2.10.1 | **Unblocked at radiance 2.11.0** (published 2026-12-19; on Docker Hub) | Renovate PR for `docker.io/stilldeadcode/radiance` (default manager; merge = human/owner leg), then the parked-lane boot (R1's lane, owner legs) |
| **swift-spellbreaker Q6_K requantized GGUF** (R2/R5 ROUTE 1 output, qwen4exp arch) | **Servable at pinned v284** — qwen4exp upstream since 2026-08-27, ~4 months inside the base; R5's b12986+ floor met with margin | n/a — no bump needed for engine support | None engine-side; the open work is the conversion recipe legs (R5 Stage A/B), not the engine |

### Implications for the plan

1. The NemoChonk GGUF breakout must sequence a **llama-swap image bump (≥285) BEFORE any family block lands** — same "blocking dependency, not rider" shape R1 gave the radiance bump; and if the MTP draft sidecar (`draft-mtp` spec, R1 §d Track 1) is in scope, note v285 lacks #35206 so draft-rejection overhead is real until a later release.
2. The radiance track's precondition is now concretely satisfiable: 2.11.0 is a real published tag with no renovate hold; the plan can state "renovate PR + owner merge" as the mechanic, no bespoke owner leg beyond the usual merge decision.
3. The swift-spellbreaker requantize breakout has **no engine gate** — its risks live entirely in the conversion recipe (R5) and disk/VRAM arithmetic (R2/R4), so the planner should not couple it to any bump.
4. Any llama-swap bump riding this work re-triggers cf-207 R2.2's flag re-audit practice (the engine base moves `e903ca76`→`98633fbb`); the values.yaml audit comment (L1002–1007) is already stale relative to the 284 pin and should be refreshed in the same change.

### Open questions

- Does a renovate llama-swap 284→285 PR already exist on the forge (coord: one `readonly-forgejo` read settles it)?
- Which upcoming llama-swap release first carries #35206 (v286+)? Watch, don't wait — v285 is serviceable for base + MTP.
- Does the chart's flag set behave on the `98633fbb` base (cf-207 R2.2 re-audit) — rides whichever change bumps the pin.

### Adjacent

- The pinned image ships `llama-server`, `llama-cli`, `llama-bench`, `llama-tts` (config-blob COPY history); whether `llama-quantize` is present for an on-pod Stage-B conversion was not verified — the lab's conversion precedent (`llama_tools.py convert-cyber`, services/gpu-ai) is the shape to check at implementation time.
- `IK_LLAMA_COMMIT_HASH` (ik-llama.cpp) is in the image but the chart runs the vulkan `llama-server` path; no ik-lane check needed for these builds.

### Sources (this run)

- Repo reads: `charts/llama-swap/values.yaml` L990–1019 (pin 284 + audit precedent comment), `charts/radiance/values.yaml` L490–509 (pin 2.10.1 + annotation), `renovate.json` (llama-swap rule L299–308; no radiance rule; docker holds list).
- GHCR (pulled this run, 2026-12-20): `unified-vulkan-284` + `unified-vulkan-285` amd64 image configs → `LLAMA_COMMIT_HASH` build args `e903ca76…` / `98633fbb…`.
- GitHub API: `ggml-org/llama.cpp` commits `e903ca76` (2026-12-16), `98633fbb` (2026-12-19); PRs #35025 (closed/superseded), #35028 (merged 2026-12-17T22:02Z), #35052 (merged 2026-12-18T00:21Z), #35206 (merged 2026-12-19T15:16Z, merge `67c5ad3`), #27742 (qwen4exp, merged 2026-08-27), open #35165/#35176; compare API ancestry checks (`e903ca76...67c5ad3` diverged; `80ca635→98633fbb` behind_by 0; `3ea58b1→98633fbb` behind_by 0; `98633fbb...67c5ad3` ahead_by 2 = `075e6c75d`+`67c5ad3dd`); PR #35025 page (supersede thread, ggerganov ruling).
- `mostlygeek/llama-swap` releases API: v282–v285 dates.
- Docker Hub API: `stilldeadcode/radiance` tags — 2.11.0 published 2026-12-19T14:44Z.
- Prior art cited, not redone: `.agents/plans/2026/2026-12-cf-207-dep-llama-swap-v281-research/RESEARCH.md`; `/tmp/opencode/gptr-model-breakouts/RESEARCH-r1-nemochunk.md` (R1), `RESEARCH-r2-swift-spellbreaker.md` (R2), `RESEARCH-r5-swift-spellbreaker-deep.md` (R5).

### Reliability notes

- F1 (pins + engine commits): 10/10 — direct image-config pulls this run.
- F2 (PR chain + ancestry): 9/10 — GitHub API state + compare math; one caveat: the compare API's "diverged" verdicts were cross-checked with per-PR behind_by reads, both agree.
- F3 (qwen4exp): 9/10 — merged-PR search grounded; the "servable" verdict assumes the conversion recipe produces a standard qwen4exp GGUF (R5's Stage B), which was not re-verified here.
- F4 (radiance): 10/10 for tag existence; the 2.11.0-loads-the-pack claim rides R1's fetched 1337Hero page (not re-fetched this round).
- Verdict table: GGUF-at-v284-negative 9/10; GGUF-at-v285-positive 8/10 (base+MTP in, rollback fix out — verified by ancestry, load behavior inferred from the PR chain, not run).