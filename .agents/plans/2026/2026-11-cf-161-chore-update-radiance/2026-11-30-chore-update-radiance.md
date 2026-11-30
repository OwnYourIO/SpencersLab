# PLAN: Update Radiance — 2.x engine conversion, TP2 KV pair, W7900 repoint, default routes
feature: 2026/2026-11-cf-161-chore-update-radiance
card: `CARD.yaml` — BOARD RUN (card n7khRwJN3SLdiKCLc, AD-161). Coordinator-written at kickoff; a snapshot, never a freeze. Schema + writer law: the wekan-mcp skill's CARD.yaml section.

**Goal:** Convert the radiance deployment from the 1.17.0 CLI-arg engine to the 2.x
**2.4.1** rad-yaml engine (Q1 answered 2026-11-30), so the card's four asks land: current
version (item 1), TP1 lanes on the W7900 (item 2, compute-and-go), two coexisting TP2
lanes on the 2.x KV pair `i8` + `i4r` (item 3), and the seven flash-class legacy default
routes on the radiance flash (item 4).

**Reality note:** the card tags this `chore`; the substance is a **BREAKING engine
migration** — 2.0.0 deleted every CLI serve flag and startup-refuses both shipped
`.rad` packs (RESEARCH §2/§5, R1–R7). Plan carries the chore tag; DECISIONS.md
records the breakage reality.

**Read order note:** `EXPLORE.md` (grounded file:line map) and `RESEARCH.md`
(round 1: conversion briefing + risk table R1–R11 + six open questions) are upstream
of this plan; everything below cites them rather than restating.

## Out of scope
- Machine-local configs — `~/.config/opencode/opencode.json`, `~/.config/kilo/kilo.jsonc`
  are owner-only, record-not-edit (AGENTS.md, cf-143 D27). Item 4 stops at the repo edge.
- Merging to `main` / pushing the PR — user-owned per Hard rules; branch
  `cf-161-chore-update-radiance` ends at local commits + the ready branch.
- `charts/vllm` (the separate vllm-radiance fork) and Strata — different engines (EXPLORE §1).
- The `gpu-moe` provider disposition (machine-local, U-5) and any scheduler/loop toggles.
- W7900 hardware installation/pass-through itself — physical, owner-side; C04 only
  consumes the receipt.
- Digest-pin the image (`digest:` field) — D2 posture stays digests-in-comment.

## Grounded facts this plan encodes (do not re-litigate; cite EXPLORE/RESEARCH)
1. **Pin trio** = `charts/radiance/values.yaml:345` (tag `1.17.0`, renovate comment `:344`
   stays), digest-ledger comment `:347-360`, `charts/radiance/Chart.yaml:8` `appVersion`.
   Chart `version:` is CI-bumped — **never hand-bump**; `appVersion` IS hand-editable.
   The stale branch `renovate/docker.io-stilldeadcode-radiance-2.x` (one-line tag bump,
   pre-cf-160 merge-base) must NOT be merged as the conversion (R7).
2. **2.0.0 deleted the CLI surface** — the serve FORM (`values.yaml:235-251`, verified)
   boot-refuses on any 2.x; conversion = render a `radiance.yaml` and `exec radiance
   --config` (R1). Key names mostly survive; the breaks are transport, `served-model-name`
   → the `models.<id>:` entry key (R6), `host-pool-mib` → model-total semantics (R5), and
   the `memory:` scope (RESEARCH §3). There is no `--tensor-parallel` flag in 1.x either —
   the launch brief's example is wrong; only `--tp` exists (RESEARCH §3).
3. **KV on 2.4.1:** accepted set `bf16|i8|i6r|i4r|fp8`; for our two model families `fp8`
   is refused and `fp8_v4` exists in no 2.x (RESEARCH §4). Card pair maps to **`i8`
   (current) + `i4r` (smaller)** (Q2). **Owner change 2026-11-30 (post-approval): kv is
   a REQUIRED passed-in per-lane input mirroring the model mechanism** — lane-authored
   `RADIANCE_KV_CACHE_DTYPE` env guarded `:?` beside `RADIANCE_MODEL_PATH`'s guards
   (`values.yaml:215-216`), replacing the shipped `:-fp8` fallback byte (`:237`); no
   lane rides a default (DECISIONS "Post-approval requirement change").
4. **Both packs are startup-refused** on 2.x (`qwen3.8-next-flash-fp8-iq4r-moe.rad`
   at `services/gpu/prod/values.yaml:1351/:1949`; `qwen3.8-27b-mxfp4.rad` at `:1730/:2078`);
   upstream replacements `StillDeadcode/qwen3.8-next-flash-iqr-v4` and
   `StillDeadcode/qwen3.8-27b-iq8r-dflash` (RESEARCH §5). New packs ⇒ re-pin byte sizes +
   sha256 from the HuggingFace registry **before the pack chunk finalizes** (Q3; round-2
   research is the NEEDS_INFO route).
5. **Fifth TP2 lane exists reviewed-but-unmerged** on `feat-radiance-multi-instance`
   (U-6): `radiance-q27-fp8v4` pattern, pre-cf-160 gpu-ai paths, `fp8_v4` now refused.
   Item 3 = rebase that pattern onto the post-cf-160 gpu layout AND the 2.4.1 KV pair (Q4).
6. **GPU identity flows only through the named resource** `amd.com/gpu-r9700` — TP1
   claims at `services/gpu/prod/values.yaml:1904/1908` (q27) and `:2057/2061`
   (flash-tp1); pools from the patched amdgpu.ids ConfigMap `charts/amd-gpu/values.yaml:227-243`
   (minimality law `:211-216`: an unlisted (device,revision) pair Pending-forevers).
   W7900 = gfx1100, PCI `1002:7448` rev `00` → row `7448,\t00,\tAMD Radeon Pro W7900`
   (RESEARCH §6) — but the variant may be 744A/744B and **no W7900 is advertised on any
   node** in git (EXPLORE §9). **Q5/Q6 ruled (2026-11-30): owner confirms the card is in
   the gpu node; C04 plans on `7448,00` + pool token `w7900`, ships computed 48 GB
   re-pricing, first boot print = the receipt (compute-and-go).** Deploy-time node-advert
   verification is the safety net (blocks lane-UP, not dev); a 744A/744B variant or
   missing pass-through → lanes Pending (loud).
7. **Item 4 is nearly a no-op:** every live default already rides
   `gpu-ai/qwen3.8-flash-next-radiance` (EXPLORE §5). The remaining agent-editable rows
   are the legacy `0-pipeline`/`1-7b` frontmatter model lines in `.rulesync/subagents/`.
   **Q7 ruled (2026-11-30): flip the seven `openrouter/qwen/qwen3.8-27b` rows**
   (file:line in C01); **KEEP `3-plan`/`6-review` (`openrouter/qwen/qwen3.8-2.4t-a95b`)**
   — the hosted large/reasoning route stays for the legacy plan/review stages. The
   `pipeline-models`/`pipeline-kickoff` SKILL.md openrouter rows
   are the pinned explicit-choice/fallback posture (`tests/pipeline-models/surface.sh:414-456`)
   and stay.

## Commands
All from repo root; `export PATH=$HOME/.local/bin:$PATH` first (helm guard — without
it pytest silently mass-skips its helm-guarded tests). Per-directory pytest only
(basenames duplicate across suites).

- test (radiance chart): `python3 -m pytest charts/radiance/tests -q`
- test (llama-swap chart): `python3 -m pytest charts/llama-swap/tests -q`
- test (amd-gpu chart, C04): `python3 -m pytest charts/amd-gpu/tests -q` (plus whatever suite dir that chart carries)
- render: `helm lint charts/radiance && helm template charts/radiance` — same pair for
  `charts/llama-swap` and `charts/amd-gpu`; per-lane renders use an extracted roster
  block (`helm template <name> charts/<chart> -f <temp>`; qualified
  `--set app-template.<path>` for nested gates)
- suites: `bash tests/services/radiance-relocation.sh`; `bash tests/services/amd-gpu-naming.sh`;
  `bash tests/notes/radiance-roster.sh`; `bash tests/pipeline-models/surface.sh`;
  `python3 -m pytest tests/provider-loops tests/card-reconcile tests/kickoff-branch -q` (per dir)
- rulesync (C01): `npx rulesync generate` then `npx rulesync generate --check` — sources
  and generated `.opencode/agents/` commit together
- grep guards (pin trio, `i8`/`i4r` presence, `fp8_v4`-absent on live surfaces,
  `amd.com/gpu-` claims, residual `openrouter` rows in `.rulesync/subagents/`): the
  concrete greps live in each chunk's Tests list
- quality gate: `npx aislop ci --changes`

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Item 4: default routes → radiance flash (legacy agent rows) | S | 1 | [] | — |
| C02 | Item 1: 2.4.1 engine + rad-yaml conversion (the spine) | L | 1 | [] | — |
| C03 | Item 3: two TP2 lanes — q27-tp2→i8 + new i4r fifth lane (U-6 rebase) | M | 2 | [C02] | needs the 2.x serve FORM, the required passed-in kv input (authored `i8` by C02) and the replacement 27b pack from C02; the i4r dtype only parses there |
| C04 | Item 2: W7900 pool + TP1 repoint (`7448,00`/`w7900` ruling; deploy-verified) | M | 3 | [C02, C03] | C02: W7900 value exists only on 2.3.0+/2.4.x kernels; C03: same services file + shared roster/NOTES authority — serialized to avoid same-file conflict, not a data dependency |

Independent pairs: C01 ∥ C02 (disjoint surfaces: `.rulesync`+generated agents vs
charts/services). C03 ∥ nothing (needs C02). Wave order: 1. C01, C02 · 2. C03 · 3. C04.

Reversible-first: C01 is seven frontmatter lines (trivially revertible, live serving
untouched); the spine C02 lands one atomic boot-green conversion; C03 adds capacity;
C04 rides the owner's Q5/Q6 compute-and-go ruling, verified at deploy.

## Gates & HITL (checked Lifecycle: … Final Review, Deployment)
- **Q1–Q7 ANSWERED 2026-11-30** (DECISIONS.md "HUMAN RULINGS"): 2.4.1 · `i8`+`i4r` ·
  upstream packs · q27-tp2→`i8` + ADD `i4r` lane · W7900 `7448,00`/`w7900` compute-and-go
  · flip-7-keep-2 defaults. C02/C03/C04 literals are fixed; no plan question is open.
- **C04 deploy-time leg** (per Q5/Q6): the node must advertise `amd.com/gpu-w7900`
  (readonly-MCP advert check / first boot print) before any W7900 lane goes UP. This
  verifies at deploy, it does NOT gate dev.
- Boot-level acceptance (`radiance --config … --check`, startup receipts on target) is
  Deployment-stage and owner-run; no lane goes UP on plan evidence alone (RESEARCH §8).
- ArgoCD applies everything; repo-side work ends at commits on
  `cf-161-chore-update-radiance`. Landing on `main` is the owner's.

## Risks / assumptions
- **2.4.1 is one day old** (RESEARCH §1): mitigated by `--check` validation + boot
  receipts before any lane goes UP; Rival plan (pin 1.17.0, land U-6 as-is) rejected —
  serves item 3 only (RESEARCH §8, DECISIONS).
- **Pack facts ungrounded:** replacement-pack byte sizes/sha256 unknown at plan time;
  C02 dev grounds them via the HuggingFace API or returns NEEDS_INFO (round-2 research).
  Until then C02's pack tasks are placeholders-by-law, not mergeable.
- **i4r accuracy has no published data** (RESEARCH §4): in-repo acceptance measurement
  is an explicit C03 task; `i6r` stays the named fallback if it fails the bar.
- **W7900 assumption risk, owner-accepted (Q5/Q6):** no node advertises the pool in git
  (EXPLORE §9) and zero W7900 perf data exists; the plan rides `7448,00`/`w7900` +
  computed 48 GB re-pricing, and a wrong variant or missing pass-through surfaces at
  deploy as Pending lanes / a loud print, fixed by a follow-up commit.
- EXPLORE §9.7 dual-advertisement (`amd.com/gpu` + `gpu-r9700` both live on the gpu
  node) deserves a one-line confirmation before claim-name edits (C04 test leg).
- The profile-law suite (argv replay) has no 2.x analogue — re-authoring it as
  rendered-YAML assertions (R2) is part of the spine, not a follow-up.
