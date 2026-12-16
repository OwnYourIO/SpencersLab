# Findings — Renovate PR #8: `docker.io/magiccodingman/vllm-radiance` 1.0.397 → 1.0.736

Dependency-update research for this PR (the pin lives at `containers/vllm-radiance-mxfp4/Dockerfile:37`,
the re-export container this repo builds on top of). Two rounds were probed live against Docker Hub /
the registry API / GitHub / gitlab.sayou.io on 2026-12-16; the load-bearing claims below carry their
probe evidence (URL + date), including re-probes run on 2026-12-16 for this write-up.

**Recommendation up front: NEEDS REVIEW.** The merge decision is human-owned; nothing here is actioned.

## Summary of changes

This is not a patch bump. The span crosses **two engine major-steps**: vLLM **0.30.0 → 0.34.0**, with a
full stack move under it.

| Hub tag | pushed | source revision | engine / stack |
|---|---|---|---|
| `1.0.397` (current pin) | 2026-10-18 | `5b99d66c844f` | vLLM **0.30.0**, ROCm 7.14, torch 2.12.0, triton 3.7.1, AITER 0.1.20 |
| `1.0.423` | 2026-11-09 | `fc9d4a263df9` | vLLM **0.33.0** |
| `1.0.468` | 2026-12-01 | `ff9d5b5ed558` | vLLM **0.34.0**, transformers 5.18.0 |
| `1.0.736` (PR #8 target) | 2026-12-05 | `4f576cb329c3` | vLLM 0.34.0, ROCm 10.0.0-full, torch 2.13.0, triton 3.8.0, AITER 0.1.26, transformers 5.18.0, xgrammar 0.2.8 |

- **397 commits** between the two source revisions (2026-11-09 → 2026-12-05), read from the GitHub
  compare API (`compare/5b99d66c...4f576cb3` → ahead_by 397, re-checked for this write-up's grounding).
- The digest is current: PR #8's diff moves the pin to
  `1.0.736@sha256:bb1989fbfd55f2c5c7b862c6ac75e7e29d6f5fa1a28855f0b06cf6cb4f166069`, and the live Hub
  tag record for `1.0.736` carries exactly that digest (size 4,244,977,756 B, pushed
  2026-12-05T16:14:18Z — `https://hub.docker.com/v2/repositories/magiccodingman/vllm-radiance/tags/1.0.736`,
  re-probed 2026-12-16). **No rebase ask; the PR is not stale on its digest.**
- The human-readable changelog exists but is not Renovate-embeddable (see Round-1 verdict below): the
  mirror's commit log plus the fork's per-upgrade qualification docs `docs/V033_UPGRADE.md` and
  `docs/V034_UPGRADE.md`. A reader assessing this bump's risk should read those two docs and the
  397-commit span.

## Risk assessment

### Config-breaking changes at 0.34, mapped to this repo's `charts/vllm/values.yaml`

From upstream vLLM v0.34.0's "Before you upgrade" table (release body, published 2026-11-16), the
fork's own compose/Dockerfile reads at `4f576cb3`, and the repo's recorded 0.33-era edit list:

1. **`AITER_ROOT_DIR` is dead → `AITER_JIT_DIR`.** The fork's compose sets `AITER_JIT_DIR: /cache/aiter`
   (compose @ `4f576cb3` L199); this repo's values still set `AITER_ROOT_DIR`
   (`charts/vllm/values.yaml:324`). Breaking at 0.34 — edit required at re-enable.
2. **`--mamba-cache-mode` is ignored** (deprecation-warning class; the fork's compose deleted the flag
   with a comment at L43: "conv/recurrent cache state follows this flag; --mamba-cache-mode is
   ignored"). This repo's values carry the flag pair at `values.yaml:193` (a 0.30-era carry). Drop the
   pair on the bump/re-enable.
3. **Model Runner V1 removed at 0.34** (upstream #63373: `VLLM_USE_V2_MODEL_RUNNER=0` "now fails at
   startup"). This repo's values set `VLLM_USE_V2_MODEL_RUNNER: "1"` (`values.yaml:359`) — not the
   failing value — and its survival at 0.34 was **verified for this write-up** (verdict + evidence in
   the config-edit list below). The fork's own compose no longer pins it either way.
4. **Default `--block-size` 64 (was 16)** (#63231; "ROCm paged attention still uses 16"). Any grouped
   sizing / kv-group arithmetic derived at block-16 needs a re-read at first boot (see item 5's law).
5. **Extensible KV cache ON by default; `gpu_memory_utilization` default 1.0** (#56492; upstream advice:
   remove the flag in most cases). This repo pins `--gpu-memory-utilization 0.98` (`values.yaml:182`);
   the fork's own compose keeps `GPU_UTIL:-0.85`. Capacity-law re-read at first boot, not necessarily
   an edit — governed by the repo's D37 law (the engine's own printed startup capacity output is the
   authority; pre-computed arithmetic never overrides it).
6. **`huggingface_hub >= 2.0.0` required** (#64779) — already handled upstream-side by the fork's
   transformers 5.18.0 bump (V034_UPGRADE.md records the 5.16.1 pin conflicting with vLLM's HF Hub 2.x
   requirement). No action here.
7. **QuTLASS/`fp_quant` and Marlin W4A8 removed** (#65230, #65542) — this repo's checkpoint family is
   Quark `QuarkW4A8_MXFP4_FP8`; the fork's 12-04/05 commit log carries repeated Quark-MXFP4 oracle /
   scoped-dispatch qualification records on the native (0.34) stack, so the Quark scheme survived the
   move. No action; noted for completeness.

Items 1–5 are the config-breaking concerns that require action or a first-boot re-read (plus the
V2-env action under item 3); items 6–7 need no action.

### int4×non-causal assert at 0.34 — UNVERIFIED

The `INT4_PER_TOKEN_HEAD only supports causal attention` assert was verified verbatim at the 0.33 tag
and the fork's patches never touch it; its status at 0.34 was **not** re-verified. The surviving fix
shape (`--kv-cache-dtype-skip-layers sliding_window`, carried in `values.yaml`) was recorded valid at
0.33. If the lane is ever re-enabled at 0.34, the repo's boot law arbitrates — this is stated as an
open verification item, not a resolved one.

### Security posture

- **Nothing patched inside the span that helps.** v0.34.0's release body leads with robustness
  hardening (allocator fragmentation, startup OOMs, KV connectors) — quality, not security.
- **Eight vLLM GHSAs published 2026-12-08 — three days AFTER 1.0.736 was pushed — are patched in
  0.35.0 and are NOT carried by this image.** All eight are medium-severity DoS/OOM/input-validation
  class (multimodal preprocessing unbounded allocations, `/rerank`+`/score` length checks,
  `chat_template_kwargs` padding OOM, `/v1/responses` event-loop block, image-placeholder crash;
  sampled GHSA-6gwm-4grm-wq99, GHSA-8gqf-xp94-xwp3, GHSA-44jf-4chf-6hmq — all `patched: 0.35.0`).
  This repo's surface is text-only Qwen serving, so most rows are low-relevance — but `/v1/responses`
  and `chat_template_kwargs` touch the OpenAI surface the llama-swap hop rides. The 0.35.x watch lives
  in the Open-questions block below.

### Production-readiness signal (contradictory — weighed, both reads carried)

- The fork's README and the Hub overview banner (both read live at `4f576cb3` / Hub API) still say
  "**Upgrade candidate; not production-qualified** … TP2, full performance, capacity and release
  qualification are deferred". The banner text still references 0.33, while the 12-04/05 commit log
  shows extensive dual-R9700 TP2 Qwen4 qualification (soaks, MTP parity, 128K capacity, GDN/QSA
  oracles) on the 0.34 stack. The banner is the stale-but-conservative read; the commit record shows
  qualification work. Neither side claims production qualification of THIS checkpoint family at TP2
  beyond the recorded smokes. The recommendation below weighs the banner as it reads.
- `DOCKERHUB.md` @ `4f576cb3` says the source candidate is vLLM 0.33.0 while the same revision's
  `VERSION` (`1.2.0-rc1.vllm0.34.0`) and Dockerfile ARGs pin 0.34.0 @ `62d4bc3c`. Weigh: the
  Dockerfile ARGs + VERSION ARE the build inputs and are build-authoritative; DOCKERHUB.md is a stale
  doc. The engine identity for any ledger row is **0.34.0 @ 62d4bc3c**.
- Repo fact (stated, not used as a risk discount — per the owner's ruling for this analysis): the pin
  lives in the re-export container (`containers/vllm-radiance-mxfp4/`), its ledger and tests; the
  `charts/vllm` serving-lane rows are commented, one edit from re-enable. Engine-level risks above are
  graded on their merits, not discounted by that position.

## Recommendation

**NEEDS REVIEW.**

Not "safe to merge": the upstream's own "not production-qualified" banner, the eight 2026-12-08 GHSAs
patched only in 0.35.0 sitting behind this image, and the config-edit list below all argue against a
blind merge. Not "needs configuration changes" in the Renovate-sense either: no renovate.json rule is
warranted (Round 1 found no viable changelog source — below); the config edits are chart-values-side
and fire only at lane re-enable. The merge/close decision stays human-owned.

## Round 1 — changelog source verdict: NOT VIABLE (both candidates probed)

- **`gitlab.sayou.io/lance-wright/vllm-radiance`** — the `org.opencontainers.image.source` label on
  both pins' config blobs (registry manifest + config-blob reads, anon-token flow). Renovate's
  sourceUrl resolution is therefore CORRECT, not a wrong-repo leak. But the project is private:
  `https://gitlab.sayou.io/lance-wright/vllm-radiance` → HTTP 302 → `/users/sign_in`, and
  `https://gitlab.sayou.io/api/v4/projects/lance-wright%2Fvllm-radiance` →
  `{"message":"404 Project Not Found"}` (both re-probed 2026-12-16). Renovate's changelog fetcher
  supports GitLab with a token, but the lab's donor token is GitHub-only and no GitLab token exists in
  lab config — unfetchable without an owner-provisioned credential, and even then the project is
  private.
- **`github.com/magiccodingman/vllm-radiance`** (the mirror) — has nothing to fetch:
  `api.github.com/repos/magiccodingman/vllm-radiance/tags` → `[]` and `/releases` → `[]` (re-probed
  2026-12-16). The fork's publish law (`.gitlab-ci.yml` @ `4f576cb3`, re-read): release-branch-only
  builds tag `1.0.<CI_PIPELINE_IID>` + `1.0` + `sha-<12>` + `latest` on Docker Hub; nothing is ever
  tagged or released on GitHub. No changelog file exists at the image revision: `CHANGELOG.md` /
  `RELEASES.md` / `CHANGELOG` / `NEWS.md` / `docs/CHANGELOG.md` @ `4f576cb3` all → HTTP 404 (raw
  probes). Even a hypothetical `sourceUrl` override to the mirror would find zero releases and zero
  changelog filenames → no section, no link (the tag-mismatch law recorded in the lab's earlier
  Renovate-release-notes work: no aligned tag ⇒ nothing renders).
- **Consequence:** no renovate.json packageRule fires. The standing add-changelog-rule policy's trigger
  is a viable source; there is none. `renovate.json` carries 41 packageRules, zero matching this dep —
  unchanged.

### Manual-bump-law tension — REPORT-ONLY

The Dockerfile carries an inherited manual-bump law (a prior ticket's amended ruling: this image is
bumped by hand, not managed by Renovate), yet Renovate's docker manager tracks the `FROM` line and
opened PR #8 anyway. That tension is reported for owner awareness only. The disposition — an `ignore`
rule, continued tracking, or anything else — is the owner's decision and is not actioned here.

## Config-edit list (recorded now; deferred to lane re-enable — NOT applied in this ticket)

| # | Item | values.yaml ref | Action at re-enable |
|---|------|-----------------|---------------------|
| 1 | `AITER_ROOT_DIR` → `AITER_JIT_DIR` | `:324` | Rename; the chart's test-suite exact env-set re-pin follows |
| 2 | `--mamba-cache-mode` pair (ignored at 0.34) | `:193` (+ `:157` comment) | Drop the pair |
| 3 | `VLLM_USE_V2_MODEL_RUNNER: "1"` | `:359` | **Drop the env** (verdict below) |
| 4 | `--gpu-memory-utilization 0.98` + block-size-64 default + extensible-KV-ON | `:182` (+ startup flags) | First-boot capacity re-read under the D37 print-is-authority law — the engine's own printed startup capacity output governs; pre-computed arithmetic never overrides it. Not necessarily an edit. |

### `VLLM_USE_V2_MODEL_RUNNER` — verify-or-drop verdict (verified against the 0.34 tree)

Read live 2026-12-16 against the vLLM tree at `62d4bc3c7e33b1b6c906e233e6af2d3506c482ca` — the exact
commit the fork's Dockerfile clones (`ARG VLLM_COMMIT`, from `github.com/vllm-project/vllm`):

- `vllm/platforms/interface.py`, `validate_environ()`: `VLLM_USE_V2_MODEL_RUNNER` with value `"1"` →
  **warning only** ("VLLM_USE_V2_MODEL_RUNNER=1 is redundant and can be unset: Model Runner V1 has
  been removed") and never fatal — the tree's own test `test_model_runner_v2_env_only_warns` asserts
  it survives `hard_fail=True`. Any other value (`"0"`, `""`, `"true"`) → `ValueError` at startup
  ("no longer supported: Model Runner V1 has been removed. Unset this variable.").
- **Verdict: ACCEPTED (redundant)** — not removed, not renamed. The lab's `"1"` passes 0.34 startup;
  the upstream removal table naming only `=0` as fatal is accurate at this commit.
- **Values action: DROP the env** at re-enable — matching the fork's own compose, which no longer pins
  it — which also silences the per-boot redundancy warning. No functional loss: V2 is the only runner
  at 0.34.
- The env is NOT edited in this ticket (re-enable is out of scope).

## Bump staged (prepared, not merged)

Per the owner's scope ruling for this run ("also prepare the bump"), the mechanical pin sweep is
staged on this ticket branch as a separate chunk: `Dockerfile` `FROM` →
`1.0.736@sha256:bb1989fb…`, the README ledger row (digest, size, push date, source revision, engine
identity), the `charts/vllm` test literals, the values comment-only pin record, the containers-suite
literals, and the acceptance-note references. Honest state: **prepared for review on the ticket
branch, not merged.** The config-edit list above rides the lane re-enable, not the sweep.

## Open questions

- **0.35.x watch:** the fork's mirror is active past 1.0.736 (main head `eb98eb0f`, 2026-12-09), so
  the next `1.0.<n>` publish is likely and would carry vLLM 0.35.x — closing the gap on the eight
  2026-12-08 GHSAs, all patched in 0.35.0. When such a tag lands, its advisory posture and config
  delta deserve a review pass. No follow-up card was created for this (per the follow-up-card
  protocol); it is recorded here, owner-visible.
- **Manual-bump-law disposition** (above): owner decision — `ignore` rule vs continued Renovate
  tracking vs leaving the tension as-is.
