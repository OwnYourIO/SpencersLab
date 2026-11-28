# PLAN: Move GPUs back to GPU cluster (AD-160) — FINAL (batched round applied 2026-11-28)
feature: 2026/2026-11-cf-160-feat-move-gpus-to-gpu-cluster
kickoff: cf-160-feat-move-gpus-to-gpu-cluster · type feat (CONFIRMED, batched Q1) · branch==worktree (minted at e11e0d6196c8) · models plan/code openrouter/qwen/qwen3.8-flash

## Goal
The GPU VM moved to the host carrying the two passed-through R9700s; relocate the radiance fleet from the gpu-ai cluster to gpu — lanes, peers hops, the sole public `llama.spencerslab.com` endpoint — and leave gpu-ai an APU-only strata box. Repo-side: claim names, roster entries, hops, ingress/proxy routes, tests/evidence, notes and routing prose all move together; memory pairs are RE-PINNED to the 150 GB premise by owner ruling (batched Q9), gated on the receipt print.

## Out of scope
- Hypervisor legs: VM resize to 150 GB, passthrough, in-guest visibility (user-owned receipts gate sync timing and the Q9 pair numbers).
- gpu's 780M-tuned vulkan catalog re-fit and the parked `gpu-llama-swap` un-park decision (follow-up ticket).
- The fp8v4 fifth lane (`feat-radiance-multi-instance`, 24 commits unmerged; main already carries its evidence + re-frozen test base): its values leg lands on gpu via that ticket's own re-target/fuse, not here (batched Q4).
- `.opencode/opencode.jsonc` / machine-local `~/.config/opencode/opencode.json` edits (cf-143 D27 — owner-landed), including the `gpu-moe` provider row disposition after its `llama-moe` endpoint is retired (batched Q7); loop model literals (owner-ruling-only; the ids keep resolving).
- PVC growth: `modelsPvcSize` stays 300Gi by owner ruling (batched Q11); vllm commented lane (dormant on gpu-ai), strata inner-arena pruning (batched Q10: rungs stay defined), chart-version hand-bumps, any `kubectl`/merge-to-main action.

## Background (read order)
`EXPLORE.md` is the grounding (file/line map, live-gpu probes, §8 flags). gpu-ai live state was NOT re-verifyable from this session (no `readonly-ai-gpu-kubernetes` MCP — §7 premises are owner-verify legs). Decision log incl. the three batched-round overrides: `DECISIONS.md`.

## Commands
Every chunk's validation runs from the repo root; no unit-test suite exists — these ARE the tests (`agent-test` writes/repins, dev runs, review re-runs first):
```bash
export PATH=$HOME/.local/bin:$PATH
helm lint charts/amd-gpu charts/llama-swap charts/radiance charts/base
helm template charts/amd-gpu >/dev/null && helm template charts/llama-swap >/dev/null && helm template charts/radiance >/dev/null
helm template charts/base -f services/gpu/prod/values.yaml --set domain=example.com --set clusterName=gpu | grep -v OVERRIDE_   # + gpu-ai twin
bash tests/services/amd-gpu-naming.sh
bash tests/notes/radiance-roster.sh
bash tests/notes/radiance-tp2.sh ; bash tests/notes/radiance-runbook.sh ; bash tests/notes/radiance-q27-boot.sh ; bash tests/notes/radiance-host-tuning.sh
bash tests/pipeline-models/surface.sh ; bash tests/provider-loops/surface.sh
bash tests/agent-board-coord/agents-md.sh ; bash tests/agent-board-coord/rulesync-surface.sh
python -m pytest charts/llama-swap/tests -q   # per-directory: basenames duplicate across chart suites
python -m pytest charts/radiance/tests -q ; python -m pytest charts/amd-gpu/tests -q ; python -m pytest charts/vllm/tests -q
rulesync generate --check                     # after C05 (commit sources + generated together)
```
Parity greps (per chunk file): radiance trio present in `services/gpu/prod/values.yaml` and absent (active) from gpu-ai; no `gpu-ai-radiance` literal under `services/` or `charts/llama-swap/tests/evidence/` (fp8v4 evidence file exempt); no bare `amd.com/gpu:` claim left in `services/gpu/prod/values.yaml`; **no `llama-moe` ingress/host/route surviving in `services/gpu*`, `services/proxy-local`, `services/proxy-remote` (batched Q7)**; memory-pair numbers == the Q9 re-pin table; no new `OVERRIDE_VIA_CUSTOM_VALUES` without a `custom-values/gpu` twin.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | gpu device plugin: product-naming flip + router claim retirement | M | 1 | [] | — |
| C02 | Radiance fleet relocation: lanes/roster/peers + Q9 memory re-pin → gpu; strip gpu-ai; evidence+roster tests+notes | L | 2 | [C01] | lanes claim `amd.com/gpu-r9700` — only schedulable once gpu advertises named pools; peers evidence hosts are the single-source law D13 |
| C03 | Public llama endpoint cutover; llama-moe retired fleet-wide | M | 3 | [C02] | review/deploy ordering: gpu router must serve the radiance ids before the public host flips, else the cutover state 404s the catalog |
| C04 | gpu-ai strata → APU-only (claim pair + memory mirror retired) | S | 3 | [C02] | same-file region serialization in gpu-ai values; the naming-suite claim multiset is cleaner post-radiance-strip |
| C05 | Routing/prose/board surface: skills + AGENTS.md (rulesync), notes annotations, provision-board | M | 4 | [C01,C02,C03,C04] | prose must describe the final shipped state; its test surfaces read every file the earlier chunks move |

## Wave order
1. C01
2. C02
3. C03, C04 (independent regions; run in id order)
4. C05
Final review re-runs the whole Commands block. Chunk count/waves re-verified sound after the batched overrides: still C01–C05 in order (Q9's re-pin math lands inside C02's existing lane/roster scope — no split needed; Q7's llama-moe retirement extends C03's already-listed proxy files from verify to edit, still M).

## User-owned legs (never agent-executed chunks)
- U-1 receipts: in gpu guest `lspci` shows 2× R9700 (and whether a 780M-class iGPU also stayed), node reports `amd.com/gpu-r9700: 2` after the C01 sync, **`free -m` + `kubectl describe node gpu` allocatable print — this receipt STANDS the C02 Q9 pair table; materially below the 150 GB premise → the pair table returns via NEEDS_INFO before sync**; in gpu-ai guest `lspci` shows the 8060S present and R9700s gone. These gate sync ORDER and the router-claim line.
- U-2 ArgoCD sync approval + ordering (repo rule: ArgoCD applies, agents never `kubectl apply`): C01 is a documented one prune+create DaemonSet swap; fn-lane boot on gpu is minutes-class before gpu-ai's strip matters.
- U-3 (re-scoped by Q11): observe the first marker-gated refetch of the ~132 GiB packs into the existing 300Gi PVC; expansion, if headroom ever runs short, remains a later owner call — no repo leg.
- U-4 post-cutover verification: `curl https://llama.spencerslab.com/v1/models` and the strata-id hop from LAN + remote; DNS/external-dns follows the proxy flip; expect `llama-moe.spencerslab.com` to go dark (host retired).
- U-5 provider configs: any `.opencode/opencode.jsonc` or machine-local `~/.config/opencode/opencode.json` re-pin/rename (cf-143 D27) — no repo edit required by this plan (provider `gpu-ai` baseURL hostname unchanged, it just repoints clusters). NOTE: the machine-local `gpu-moe` provider's endpoint `llama-moe.spencerslab.com` disappears when C03 lands — its disposition (drop the provider, or repoint it at `llama.spencerslab.com`) is the owner's alone, never agent-executed.
- U-6 fp8v4 branch: decide merge-rebase onto gpu or fuse after this lands (batched Q4: four lanes now).
- U-7 (re-scoped by Q9): the `free -m`/allocatable receipt print itself — no separate follow-up re-pin ticket; the numbers ship in C02.
- U-8 card `Finished` move.

## Risks / assumptions
- Hourly-runner model `gpu-ai/qwen3.8-flash-next-radiance` briefly 502s across the cutover window (fn lane cold boot on gpu). Provider name and ids are preserved, so the literal, loops, provider-loops suite and provider baseURL all stay byte-unchanged.
- Q9 re-pin assumes 150 GB decimal ≈ 139.7 GiB allocatable-class total with ~110 GiB usable for the fn requests alongside gpu's resident system stack (coder workspaces, CNPG, 10× forgejo-runner, open-webui, argocd, monitoring); the arithmetic is explicit in C02 and the numbers are receipt-gated — the plan never syncs ahead of U-1.
- Q11 stay-300Gi is an owner-accepted headroom risk: the relocated lanes' ~132 GiB packs land on one 300Gi PVC that already holds gpu's existing catalog. The plan must not silently grow it (no values leg; U-3 observation only).
- `llama-moe` retirement breaks the machine-local `gpu-moe` provider endpoint (503 today — router parked anyway); U-5 covers the owner disposition.
- gpu-ai live state unverified from this session; premises ride repo-as-of-2026-11-25 + U-1 receipts.
- Patched `amdgpu.ids` maps device 1586→`gpu-8060s`; a 780M in the gpu guest may share that id — harmless while the router is claim-less, noted in C01.
- The gpu router's cross-cluster strata hop targets gpu-ai's `ai-llama-swap.spencerslab.com` — deliberately NOT the `llama`-family hosts (gpu-ai's public llama retires in C03; `llama-moe` never existed on gpu-ai) — no repo precedent; reachability failure is C02's first NEEDS_INFO trigger.

## Resolved open questions (batched round, 2026-11-28 — owner answers final)
| # | Question | Owner answer | Where applied |
|---|----------|--------------|---------------|
| Q1 | Type | `feat` confirmed (no naming change) | STATE.json kickoff note; plan header |
| Q2 | gpu naming flip | PLANNED best-guess: internal product-naming `charts/amd-gpu` | C01; DECISIONS (unchanged) |
| Q3 | Peers seam | PLANNED: in-cluster radiance hops on gpu + ONE cross-cluster strata hop | C02 tasks/AC6; DECISIONS |
| Q4 | fp8v4 fifth lane | PLANNED: four lanes now; branch re-targets later | Out-of-scope; U-6; DECISIONS |
| Q5 | Hardware receipts | PLANNED: proceed; receipts gate sync | U-1/U-2; C01/C02 notes |
| Q6 | Cutover mechanism | PLANNED: repo-side hub flip + ingress move | C03; DECISIONS |
| Q7 | gpu public names | **OVERRIDE: collapse to ONE public host — `llama.spencerslab.com` only; no `llama-moe` on gpu; llama-moe retired fleet-side; gpu-moe machine-local row = owner disposition** | C03 rework; C05 prose/greps; plan parity greps; U-5; DECISIONS override line |
| Q8 | Parked TP1 variants | PLANNED: relocate parked, as-is | C02; DECISIONS |
| Q9 | Memory pairs | **OVERRIDE: re-pin NOW against 150 GB premise with explicit headroom math, receipt-gated (boot-print default superseded for this ticket only)** | C02 re-pin table + AC5; DECISIONS override line; U-7 re-scoped to the print; Out-of-scope amended |
| Q10 | strata R9700-arena rungs | PLANNED: keep defined, strix-only bootable | C04; DECISIONS |
| Q11 | modelsPvcSize 500Gi | **OVERRIDE: stay 300Gi — no values bump; expand leg dropped; later expansion remains an owner option** | C02 task removed (comment-only record); Risks accepted-headroom line; U-3 re-scoped; DECISIONS override line |
