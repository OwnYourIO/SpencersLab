# RESEARCH — AD-249: `docker.io/magiccodingman/vllm-radiance` 1.0.397 → 1.0.736 (Renovate PR #8)

Round 1 (external changelog source) + Round 2 (version-change analysis) + bump grounding.
All probes live-read 2026-12-16 (UTC) against Docker Hub / registry-1 / GitHub API / gitlab.sayou.io.
Repo grounding: `containers/vllm-radiance-mxfp4/{Dockerfile,README.md}`, cf-131 RESEARCH.md §R10,
cf-166 EXPLORE row 8, `skills/dependency-management/SKILL.md`.
Write provenance: first attempt was refused by the card-runner zombie firewall (RUN SUPERSEDED — the
launching coord session read dead); the sanctioned continue-anyway question was answered YES by the
owner, the coord re-registered fresh under the card (takeover recorded), and this write is the replay.

## TL;DR (5 lines)

- **Round 1 verdict: NO viable external changelog source — the plan's Q2 best guess is CONFIRMED.**
  Both candidate sources probed: `gitlab.sayou.io/lance-wright/vllm-radiance` (the OCI-label sourceUrl
  on both pins; self-hosted GitLab, redirects to sign-in, API 404 unauthenticated) and
  `github.com/magiccodingman/vllm-radiance` (mirror; 0 tags / 0 releases today; no CHANGELOG file at
  any candidate revision). The standing add-without-asking policy does NOT fire; no renovate.json rule.
- **Round 2: the span is not a patch bump — it is TWO engine major-steps**: vLLM 0.30.0 → **0.34.0**
  (the cf-131 R10 0.33/RDNA4 upgrade IS inside the span — published as 1.0.423 — and the fork then
  moved to 0.34.0 at 1.0.468). Stack: ROCm 7.14→10.0, torch 2.12→2.13, triton 3.7.1→3.8,
  AITER 0.1.20→0.1.26, transformers →5.18.0. 397 commits.
- **HIGH-RISK config-breaking changes confirmed** against the lab's own `charts/vllm/values.yaml`:
  `AITER_ROOT_DIR` is dead (→`AITER_JIT_DIR`), `--mamba-cache-mode` is ignored, Model Runner V1 is
  REMOVED at 0.34 (our `VLLM_USE_V2_MODEL_RUNNER: "1"` needs verification), default block size 64
  (was 16), extensible-KV default ON with `gpu_memory_utilization` default 1.0.
- **Security: nothing patched inside the span; eight vLLM GHSAs published 2026-12-08 (AFTER this
  image) are patched in 0.35.0 — 1.0.736 does not carry them.** Upstream's own banner still reads
  "Upgrade candidate; not production-qualified".
- **Recommendation: NEEDS REVIEW** for merging PR #8 (dormant lane makes the merge itself low-risk;
  the decision is human-owned) — and any bump/re-enable to 1.0.736 must carry the recorded config-edit
  list before first boot. The owner's "also prepare the bump" scope change means the plan's
  no-version-side-work DECISIONS row needs coord re-ruling; the complete pin set is below.

## Round 1 — external changelog source: NOT VIABLE (both candidates probed)

### The resolved sourceUrl is real but closed

- Both pins' config blobs carry `org.opencontainers.image.source: https://gitlab.sayou.io/lance-wright/vllm-radiance`
  (1.0.397 revision `5b99d66c844f…`, 1.0.736 revision `4f576cb329c3…` — registry manifest + config-blob
  reads, anon-token flow, 2026-12-16). Renovate's PR #8 sourceUrl resolution is therefore CORRECT, not
  a wrong-repo leak (the AD-207 trap does not apply here).
- `https://gitlab.sayou.io/lance-wright/vllm-radiance` → HTTP 302 → `https://gitlab.sayou.io/users/sign_in`
  (private project, interactive login wall). `https://gitlab.sayou.io/api/v4/projects/lance-wright%2Fvllm-radiance`
  → `{"message":"404 Project Not Found"}`. It is a self-hosted GitLab instance (cf-131 R10 [261] already
  established development happens there; GitHub is the mirror). Renovate's changelog fetcher supports
  github.com and GitLab with a token; the lab's donor token is GitHub-only and there is no GitLab token
  anywhere in the lab config — **unfetchable without an owner-provisioned credential, and even then the
  project is private**. Verdict: not a viable Renovate changelog source.

### The GitHub mirror has nothing to fetch

- `api.github.com/repos/magiccodingman/vllm-radiance/tags` → `[]` (0 tags) and `/releases` → `[]`
  (0 releases) — re-probed 2026-12-16; unchanged since cf-131 R10 [259] (2026-11-09). The publish law
  (`.gitlab-ci.yml` @ `4f576cb3`, re-read): release-branch-only builds tagging `1.0.<CI_PIPELINE_IID>` +
  `1.0` + `sha-<12>` + `latest` on Docker Hub; nothing is ever tagged or released on GitHub.
- No changelog file at the image revision: `CHANGELOG.md` / `RELEASES.md` / `CHANGELOG` / `NEWS.md` /
  `docs/CHANGELOG.md` @ `4f576cb3` all → HTTP 404 (raw.githubusercontent probes).
- Even a hypothetical `sourceUrl` override to the GitHub mirror would find a repo with zero releases and
  zero changelog filenames → no section, no link (the cf-166/wekan tag-mismatch law: no aligned tag ⇒
  nothing renders). cf-166's "no aligned tag" verdict for this dep stands.

### What DOES exist (human-readable, not Renovate-usable)

- The mirror's commit log is the de-facto changelog: `compare/5b99d66c...4f576cb3` → **397 commits**
  (2026-11-09 → 2026-12-05), each a conventional-shaped one-liner, plus per-upgrade qualification docs
  `docs/V033_UPGRADE.md` and `docs/V034_UPGRADE.md` and `DOCKERHUB.md`. A human reading the bump's risk
  reads those; Renovate cannot embed any of them.
- The Docker Hub `full_description` (24.7 KB) is a copy of the README — same "not production-qualified"
  banner; commit `3730f23` ("Move historical benchmark detail out of Docker Hub overview", 2026-12-04)
  shows the overview is actively curated but is not a per-tag release-notes channel.

**Round-1 mechanics conclusion:** no renovate.json packageRule fires (the standing policy's trigger is a
viable source; there is none). `renovate.json` currently carries 41 packageRules, **zero** matching this
dep — consistent with the Dockerfile's manual-bump law (cf-131 D12-amended). The tension (Renovate's
docker manager tracks the `FROM` line and opened PR #8 anyway) is REPORTED ONLY; the ignore-rule
disposition stays owner-owned (plan Out of scope).

## Round 2 — what changed between the pins

### The version ladder (live Docker Hub tag list, 2026-12-16; count 42)

| Hub tag | pushed | source revision | engine (Dockerfile ARGs at that revision) |
|---|---|---|---|
| `1.0.397` (= our pin, was `latest`) | 2026-10-18 | `5b99d66c844f` | vLLM **0.30.0** @ `ced6857a`, ROCm 7.14, torch 2.12.0, triton 3.7.1, AITER 0.1.20 |
| `1.0.423` | 2026-11-09 | `fc9d4a263df9` | vLLM **0.33.0** @ `4ba787ec` — the cf-131 R10 release tip, published ~4 h after its merge |
| `1.0.425` | 2026-11-10 | `a996fb32375e` | vLLM 0.33.0 (transformers 5.16.1) |
| `1.0.468` | 2026-12-01 | `ff9d5b5ed558` | vLLM **0.34.0** @ `62d4bc3c`, transformers 5.18.0 |
| `1.0.736` (= PR #8's target, now `latest`=`1.0`) | 2026-12-05 | `4f576cb329c3` | vLLM 0.34.0, ROCm 10.0.0-full, torch 2.13.0, triton 3.8.0, AITER 0.1.26, transformers 5.18.0, xgrammar 0.2.8, flydsl 0.4.0; `VERSION` = `1.2.0-rc1.vllm0.34.0` |

**The cf-131 R10 0.33/RDNA4 upgrade question: VERIFIED INSIDE THE SPAN** — and not the end of it: the
fork moved again to 0.34.0 before publishing 1.0.736. R10's "watch trigger" (next `1.0.<n>`/`sha-` pair)
fired on 2026-11-09 with 1.0.423; PR #8's 1.0.736 is the current head of that line. Digest cross-check:
PR #8's `bb1989fb…` == the live Hub digest for `1.0.736` (and for `latest`/`1.0`/`sha-4f576cb329c3`) —
the PR is current, not stale on its digest.

### (a) HIGH-RISK config-breaking changes — confirmed, mapped onto the lab's own values

Upstream v0.34.0 "Before you upgrade" table (release body, published 2026-11-16) + the fork's own
recorded 0.33 edits (cf-131 R10.4) + live compose/Dockerfile reads at `4f576cb3`:

1. **`AITER_ROOT_DIR` is dead → `AITER_JIT_DIR`.** Fork compose @ `4f576cb3` L199 sets
   `AITER_JIT_DIR: /cache/aiter`; the lab's `charts/vllm/values.yaml:324` still sets `AITER_ROOT_DIR`.
   R10 pre-recorded this edit; the testlib 21-var exact-set re-pin follows. **CONFIRMED breaking.**
2. **`--mamba-cache-mode` is ignored** (deprecation-warning class; fork compose deleted the line,
   comment at @ `4f576cb3` L43: "conv/recurrent cache state follows this flag; --mamba-cache-mode is
   ignored"). The lab's values carry `--mamba-cache-mode` at :193 (the carried-0.30 pair). **CONFIRMED —
   drop the pair on the bump.**
3. **Model Runner V1 REMOVED at 0.34** (upstream #63373: `VLLM_USE_V2_MODEL_RUNNER=0` "now fails at
   startup"). The lab's values set `"1"` (:359) — not the failing value, and R10 verified 0.33 honors
   it — but the flag's survival at 0.34 was NOT verified in this round; the fork's own compose no longer
   pins it either way. **VERIFY-or-remove on the bump** (open question below).
4. **Default `--block-size` 64 (was 16)** (#63231; "ROCm paged attention still uses 16"). The lab's
   f1 grouped-sizing law / kv-group markers were derived at block 16-era arithmetic; R10's D37
   print-is-the-authority law already covers the re-read, but the re-read is mandatory on first boot.
5. **Extensible KV cache ON by default; `gpu_memory_utilization` default 1.0** (#56492; upstream advice:
   remove the flag in most cases). The lab pins `--gpu-memory-utilization` (:182) and the fork's own
   compose keeps `GPU_UTIL:-0.85` — capacity-law re-read at first boot, not necessarily an edit.
6. **`huggingface_hub >= 2.0.0` required** (#64779) — already handled upstream-side by the fork's
   transformers 5.18.0 bump (V034_UPGRADE.md: the 5.16.1 pin "conflicted with vLLM's Hugging Face Hub
   2.x requirement"). No lab action.
7. **QuTLASS/`fp_quant` and Marlin W4A8 removed** (#65230, #65542) — the lab's checkpoint family is
   Quark `QuarkW4A8_MXFP4_FP8`; the fork's 12-04/05 commit log carries repeated "Quark MXFP4 oracle /
   scoped Quark dispatch … on the (native Qwen4 = 0.34) stack" qualification records, so the Quark
   scheme survived the move. No lab action; noted for completeness.

### (b) Breaking changes / deprecations / migrations

- The **int4×non-causal assert** (`INT4_PER_TOKEN_HEAD only supports causal attention`): R10 verified it
  verbatim at the 0.33 tag and that the fork's patches never touch it; its status at 0.34 was NOT
  re-verified this round (out of scope — the lab's lane is dormant and R11's
  `--kv-cache-dtype-skip-layers sliding_window` shape is the surviving fix, recorded as valid at 0.33).
  If the lane is ever re-enabled at 0.34, the R11 boot law arbitrates.
- Migrations: none beyond the env/flag renames above; the fork's overlays are idempotent per
  V034_UPGRADE.md; no data-format migration is recorded at 0.33/0.34.

### (c) Security fixes

- **None inside the span that helps, and a fresh un-patched batch behind it:** eight vLLM GHSAs published
  **2026-12-08** (three days AFTER 1.0.736 was pushed; all medium; DoS/OOM/input-validation class —
  multimodal preprocessing unbounded allocations, `/rerank`+`/score` length checks, `chat_template_kwargs`
  padding OOM, `/v1/responses` event-loop block, image-placeholder crash) are **patched in 0.35.0** —
  i.e. 1.0.736 (vLLM 0.34.0) does NOT carry them. The lab's surface is text-only Qwen serving (LMO),
  so most rows are low-relevance, but `/v1/responses` and `chat_template_kwargs` touch the OpenAI
  surface the llama-swap hop rides. Recorded as a follow-up-card candidate when upstream publishes
  0.35.x on this fork's line (watch: next `1.0.<n>` pair).
- Within the span: v0.33.0 has NO GitHub release (the rc3-tag quirk R10 [266] recorded); v0.34.0's
  release body leads with robustness hardening ("allocator fragmentation, startup OOMs and KV
  connectors" fixes) — quality, not security.

### Production-readiness signal (contradictory — weighed)

- The fork's README + Hub overview banner (both read live @ `4f576cb3`/Hub API) still says
  "**Upgrade candidate; not production-qualified** … TP2, full performance, capacity and release
  qualification are deferred" — though the banner text still references 0.33 and the 12-04/05 commit log
  shows extensive dual-R9700 TP2 Qwen4 qualification (soaks, MTP parity, 128K capacity, GDN/QSA oracles)
  on the 0.34 stack. The banner is stale relative to the commit record; neither side claims
  production qualification of THIS checkpoint family at TP2 beyond the recorded smokes.
- Mitigating repo fact (Q5): **the lane is dormant** — cf-143 Q3 retired `charts/vllm`'s serving lane
  (rows commented, one edit from re-enable); the pin lives only in the re-export container + ledger +
  tests; nothing live deploys this image today. A re-enable is one edit away, so engine-level risks are
  graded on their merits, not discounted away.

## Contradictions (and how to weigh them)

1. **DOCKERHUB.md @ `4f576cb3` says the source candidate is `1.2.0-rc1.vllm0.33.0` / vLLM 0.33.0**, while
   the same revision's `VERSION` says `1.2.0-rc1.vllm0.34.0` and the Dockerfile ARGs pin
   `VLLM_VERSION=0.34.0 @ 62d4bc3c`. Weigh: the Dockerfile ARGs + VERSION are build-authoritative
   (they ARE the build inputs); DOCKERHUB.md is a stale doc. The engine identity for the ledger row is
   **0.34.0 @ 62d4bc3c**.
2. **"Not production-qualified" banner vs the 12-05 qualification commit record** — see above; the
   banner is the conservative read and the merge decision weighs it accordingly.
3. **cf-131 R10's expectation ("1.0.398-class tag within days, carrying 0.33") vs reality** — the first
   publish was 1.0.423 (0.33) as predicted, but the target tag 1.0.736 overshoots to 0.34; R10's
   amendment list (mamba/AITER edits) is necessary but NOT sufficient — the 0.34 breaking table adds
   block-size, extensible-KV/gpu-util and the V1-removal rows.

## Implications for the plan

- **Round-1 conditional task: DO NOT FIRE.** No viable source ⇒ no renovate.json packageRule, no
  suite-count re-pin (41 stays 41), Test Writing stage = documented N/A (plan Q2's expected branch).
- **Scope diverged from the plan:** the owner answered the batched round with "also prepare the bump"
  — the plan's DECISIONS row "no version-side work in this ticket" and Out-of-scope bullet need a coord
  re-ruling; C01 as written excludes every pin below.
- **The correct bump touches (repo-wide pin sweep, 2026-12-16 — this is the chunk's file list):**
  1. `containers/vllm-radiance-mxfp4/Dockerfile` — `FROM` (:37) → `1.0.736@sha256:bb1989fbfd55f2c5c7b862c6ac75e7e29d6f5fa1a28855f0b06cf6cb4f166069` (matches PR #8's diff and the live Hub digest) + the ledger comment (:27-29).
  2. `containers/vllm-radiance-mxfp4/README.md` — ledger row (:22: digest, `full_size` 4,244,977,756 B, `tag_last_pushed` 2026-12-05T16:14Z, source commit `4f576cb329c3…`, engine vLLM 0.34.0 @ `62d4bc3c`) + the references at :73, :94, :162.
  3. `charts/vllm/tests/vllm_testlib.py:85-86` — `UPSTREAM_TAG` + `UPSTREAM_DIGEST`.
  4. `charts/vllm/tests/test_contract.py:154` — the `"sha256:b73bf3e4"` fragment.
  5. `charts/vllm/values.yaml:275-278` — comment-only pin record (no functional image change; the chart pulls the re-export, `&engineImage` at :272).
  6. `tests/containers/vllm-radiance-mxfp4.sh:54-55` — `TAG` + `DIGEST` (its t6 live probes then re-verify against Hub/registry).
  7. `.agents/notes/vllm-on-target-acceptance.md` — note-level references (docs; judgment, not a gate).
  Historical plan folders (cf-131/cf-143/cf-166) keep their literals — never re-pin history.
- **Config-edit list that must ride any re-enable/boot at 1.0.736** (from (a) above): `AITER_ROOT_DIR`→
  `AITER_JIT_DIR` (values :324 + testlib exact-set re-pin), drop the `--mamba-cache-mode` pair
  (:193 + :157 comment), verify/remove `VLLM_USE_V2_MODEL_RUNNER` (:359), re-read block-size/grouped
  sizing + gpu-util capacity law at first boot (D37 print-is-authority). Whether these land in THIS
  ticket's bump chunk or are deferred to re-enable is a coord/owner scope call.
- **Validation for the bump chunk:** `bash tests/containers/vllm-radiance-mxfp4.sh` (t1–t6, live
  probes), `helm lint charts/vllm` + render (comment-only change, but the suite literals gate), and the
  CI-primary container build (`build-containers.yaml` on push — no daemon locally, cf-77 shape).
- **Recommendation for PR #8: NEEDS REVIEW.** Not "safe to merge" (the upstream's own banner, the
  0.35.0-patched advisory batch sitting behind this image, and the config-edit list all argue against a
  blind merge), not "needs configuration changes" in the renovate.json sense (no rule is warranted —
  Round 1 found no source); the config edits are chart-values-side and fire only at re-enable. The
  merge decision stays human-owned either way; the findings comment should carry all of the above.

## Adjacent (recorded, out of scope)

- The fork's mirror is active past the image (main head `eb98eb0f`, 2026-12-09 — "codex/ie-026-checkpoint"),
  so the next `1.0.<n>` publish is likely; the watch trigger stays armed for a 0.35.x-carrying tag.
- `charts/vllm` tests reference the fork lane in comments (test_trio.py:12, vllm_testlib.py:84) — no
  change needed, the literals ride items 3–4 above.
- The fork ships `.github/workflows/publish-docker.yml.disabled` (renamed in-span) — the GitHub-side
  publish channel stays dead; Docker Hub via their GitLab CI is the only publication route (R10 [261]
  re-confirmed).

## Open questions (for coord — never asked of the user by this agent)

1. **Scope re-ruling:** the owner's "also prepare the bump" contradicts the plan's DECISIONS row
   ("no version-side work") and C01's file scope. Does the bump ride C01 (dev edits the pins + ledger +
   test literals, leaves the tree uncommitted for coord), or does coord mint a second chunk? Best guess:
   fold into C01 as a dev task list (the pins are mechanical; the research grounding is already here).
2. **Config-edit list placement:** do the four 0.34 config edits (AITER_JIT_DIR, mamba pair-out,
   V2-env verify, capacity re-read note) land in this ticket's values comments now (cf-131 C02's
   "copy-back, not archaeology" shape) or wait for re-enable? Best guess: record them in the FINDINGS
   comment + ledger notes now; edit values only if the owner rules the re-enable is in scope.
3. **`VLLM_USE_V2_MODEL_RUNNER` at 0.34:** is `"1"` still accepted (the V1-removal table only names
   `=0` as fatal)? Unverified this round — dev should grep the 0.34 tree at `62d4bc3c` (or drop the env
   entirely, matching the fork's own compose) before any boot.
4. **Follow-up card candidate:** when the fork publishes a 0.35.x-carrying tag, the eight 2026-12-08
   GHSAs (patched 0.35.0) become relevant — worth an owner-visible note in the findings comment.

## Sources (live reads, 2026-12-16)

1. Docker Hub tags API (count 42, ordered by last_updated) — `https://hub.docker.com/v2/repositories/magiccodingman/vllm-radiance/tags/?ordering=last_updated&page_size=25`
2. Hub tag record `1.0.736` (digest `sha256:bb1989fb…`, size 4,244,977,756, pushed 2026-12-05T16:14:18Z, active) — `…/tags/1.0.736`
3. Registry manifests + config blobs (anon token flow): `https://registry-1.docker.io/v2/magiccodingman/vllm-radiance/{manifests,blobs}/…` for 1.0.397 (config `c8059c55…`, revision `5b99d66c844f…`) and 1.0.736 (config `cbc907d1…`, revision `4f576cb329c3…`); both carry `org.opencontainers.image.source: https://gitlab.sayou.io/lance-wright/vllm-radiance`; ENV `RADIANCE_VERSION` 1.0.397/1.0.736
4. GitHub API: `repos/magiccodingman/vllm-radiance/tags` → `[]`; `/releases` → `[]`; repo record (pushed_at 2026-12-09T21:18:30Z, 203★, fork:false); `commits?per_page=5` (main head `eb98eb0f`)
5. `https://gitlab.sayou.io/lance-wright/vllm-radiance` → 302 → `/users/sign_in`; `…/api/v4/projects/lance-wright%2Fvllm-radiance` → 404 Project Not Found
6. GitHub compare API `5b99d66c…4f576cb3` → ahead_by 397, total_commits 397, 300 files; commit list 2026-11-09→2026-12-05 (Qwen4/DFlash2/Quark/Engram qualification records + `8ee3ec66`/`40f2015e` merges + `4f576cb3` main→release merge)
7. Raw file reads @ `4f576cb3`: `Dockerfile` (ARG ROCM_BASE 10.0.0-full@`a90cf047…`, TORCH 2.13.0@`0e8e47fd…`, TRITON 3.8.0@`669b31ac…`, AITER 0.1.26@`84077b3c…`, VLLM_COMMIT `62d4bc3c…`/0.34.0, TRANSFORMERS 5.18.0), `VERSION` (`1.2.0-rc1.vllm0.34.0`), `docker-compose.yml` (L43 mamba-ignore comment, L199 `AITER_JIT_DIR`, L34 `GPU_UTIL:-0.85`, L38 `--kv-cache-dtype=fp8`), `.gitlab-ci.yml` (release-branch-only, `1.0.<CI_PIPELINE_IID>` tag law), `docs/V034_UPGRADE.md` (47 lines; hub-2.x conflict note; LFM3 batch-parity limitation), `DOCKERHUB.md` (stale at 0.33.0), `README.md` ("Upgrade candidate; not production-qualified" banner)
8. Raw file reads @ intermediate revisions: `VERSION`+`Dockerfile` @ `fc9d4a26` (0.33.0), `a996fb32` (0.33.0), `ff9d5b5e` (0.34.0)
9. CHANGELOG-file probes @ `4f576cb3`: CHANGELOG.md/RELEASES.md/CHANGELOG/NEWS.md/docs/CHANGELOG.md → all 404
10. vLLM releases API: `releases/tags/v0.33.0` → None (no release); `releases/tags/v0.34.0` (published 2026-11-16, breaking-changes table: V1 removed #63373, block-size 64 #63231, extensible-KV default #56492, ROCm 7.2 dropped #61939, hf-hub>=2 #64779, QuTLASS/Marlin-W4A8/Keye-VL removed)
11. vLLM security advisories API: 8 GHSAs published 2026-12-08 (sampled GHSA-6gwm-4grm-wq99, GHSA-8gqf-xp94-xwp3, GHSA-44jf-4chf-6hmq — all `patched: 0.35.0`)
12. Repo sweeps (this worktree): `grep -rn "1\.0\.397\|b73bf3e4"` pin inventory (items 1–7 of Implications); `renovate.json` 41 packageRules, zero vllm/radiance matches; `charts/vllm/values.yaml` env/flag surface (:182, :193, :324, :359, :381)

## Reliability notes (self-review)

- High: every Round-1 verdict and every stack/engine identity — live-read today from the exact
  revisions the images carry, digest cross-checked three ways (Hub API, registry manifest, PR #8's diff).
- Medium: the 0.34 config-breaking mapping onto the lab's values assumes the values file is the
  re-enable surface (it is, per the chart's commented-lane shape) — but the lane's re-enable path was
  not exercised; the V2-env acceptance at 0.34 is genuinely unverified (open question 3).
- Weakest claim: that the fork's Quark-MXFP4 qualification records cover OUR checkpoint family at
  TP2 — the records name "Qwen4" and "Quark MXFP4 oracle" on the native stack; our exact ckpt
  (Qwen3.8-27B Quark AWQ MXFP4 + DFlash2) matches their 0.33-era qualification fixture family, but no
  record read today names our exact pair at 0.34. The D37 boot law absorbs this if the lane re-enables.