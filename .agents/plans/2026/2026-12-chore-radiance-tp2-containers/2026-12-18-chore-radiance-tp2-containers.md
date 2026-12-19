# PLAN: AD-350 chore — radiance tp2 containers (version/memory/MTP) + W7900 load & GPU-VM memory investigation
feature: 2026/2026-12-chore-radiance-tp2-containers
card: `CARD.yaml` — the card this run holds (AD-350, `MmrkZrwqduYCb7raa`), including the owner's mid-run scope-expansion comment.

## Goal

Land the card's radiance config ask per the repo's pin law — the 2.9.0→2.10.1 version move via the Renovate-owned pin path (never a hand-bumped tag byte), MTP confirmed already-authored, memory band held pending owner disambiguation — and deliver an evidence-based finding on the slow W7900 model load (0.4–0.5 GB/s vs peer ~6 GB/s) plus the owner's expanded asks: GPU-VM memory inventory (~93%), ngram placement SSD→RAM pricing, KV-ceiling quantification, and Grafana past-usage evidence.

## Out of scope

- Editing the image `tag:` byte in `charts/radiance/values.yaml` (Renovate lane owns the pin; hard rule).
- Any `admin-*` tier call; all live reads are `readonly-*`.
- Boot receipts / owner scale acts (PRINT ADJUDICATES is an owner leg).
- The parked flash TP2 lanes (fn/i4r/long-context) unless Q1 answers otherwise.
- `containers/vllm-radiance-mxfp4` — separate vLLM artifact, unrelated (EXPLORE §1).

## Commands

- lint: `export PATH=$HOME/.local/bin:$PATH && helm lint charts/radiance`
- render: `export PATH=$HOME/.local/bin:$PATH && helm template radiance charts/radiance >/dev/null` (chart is keyless — cf-143 D8 — no sentinel sets needed)
- test: `export PATH=$HOME/.local/bin:$PATH && python3 -m pytest charts/radiance/tests -q` (per-directory run; basenames duplicate across chart suites)
- pin-parity grep: `grep -n 'tag: "2.10.1"' charts/radiance/values.yaml` — merge-base-relative: the branch cut at main 582cd5377 reads 2.9.0; main carries 2.10.1 since Renovate #371 merged 2026-12-19T01:56Z. This run edits no tag byte on either side.
- env-parity grep: `grep -c 'RADIANCE_NUM_SPECULATIVE_TOKENS' services/gpu/prod/values.yaml` and the swift-tp2 band lines (`memory: "40Gi"` / `memory: "60Gi"` near :5915/:5919) unchanged
- live reads (C01): `readonly-gpu-kubernetes` (`pods_log`, `pods_top`, `nodes_stats_summary`, `resources_get`), `readonly-global-grafana` (PromQL on ds `prometheus`; Loki ds `P8E80F9AEF21F6940` with `startRfc3339`/`endRfc3339`)
- C03 leg (test session writes into `tests/ad-350/surface.sh`): the leg's contract = (1) a scoped no-byte-diff guard — `git diff --stat charts/ services/` empty of any C03 byte; (2) a dated live-read receipt — a fresh `readonly-gpu-kubernetes` `pods_list` (label `app.kubernetes.io/name=radiance`) re-resolving the swift-tp2 pod name, then `pods_get` asserting the container image tag is `2.10.0`, plus the `apps/v1 Deployment gpu-radiance-swift-tp2` spec cross-read, timestamp and image string recorded in the receipt file the leg greps (no kubeconfig in the agent shell — the script guards the recorded receipt, the agent performs the MCP read).
- C04 validations: `helm lint charts/radiance` + `helm template radiance charts/radiance` (t7 holds), PLUS the rendered-values check — extract the `radiance-swift-tp2` and `radiance-flash-tp1` lane subtrees from `services/gpu/prod/values.yaml` to temp values files (strip the top key), `helm template <release> charts/radiance -f <temp>` each, assert swift-tp2 renders `docker.io/stilldeadcode/radiance:2.10.0` and flash-tp1 renders the chart base tag (2.9.0 at this worktree; 2.10.1 post-rebase) and never 2.10.0. The test session RESHAPES t3 for C04: from a no-byte guard to "charts/ untouched AND the services/ diff shows ONLY the swift-tp2 image override" (the earlier no-byte guard is obsoleted by design); t4/t5 keep guarding the chart tag byte and the env/band parity, which C04 does not touch.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Load-path + memory/KV/ngram investigation (live evidence → FINDINGS.md) | M | 1 | [] | |
| C02 | Version-move prep + dated no-change records + findings card comment | S | 2 | [C01] | the records and the card comment cite C01's findings as evidence |
| C03 | swift-tp2 on 2.10.0 — verify live, record SATISFIED or NEEDS_INFO (post-C02 owner directive, ledger Q5/OQ5) | S | 3 | [C02] | its FINDINGS §7 record and card-comment leg extend C02's dated records |
| C04 | per-lane image override — swift-tp2 pinned at 2.10.0 (owner-ruled D39-A revival, Q5 option (a)) | S | 4 | [C03] | the override makes durable the state C03 verified; its FINDINGS §8 record extends the same chain |

## Wave order

1. C01
2. C02 (after C01 — its dated records and the findings summary ride C01's evidence)
3. C03 (after C02 — appends its verdict to the same dated record chain)
4. C04 (after C03 — git-backs the state C03 verified; owner ruling is its authority)

## How the version move actually lands (the pin law)

`docker.io/stilldeadcode/radiance` at `charts/radiance/values.yaml:497-502` is the image's
ONLY composing site (D39-A): one tag byte moves all nine radiance releases; the lane
subtrees carry no per-release image override and none is introduced here (no in-repo
precedent — DECISIONS). The tag is Renovate-owned (annotation at :499). The 2.9.0→2.10.1
byte therefore moves via a **Renovate bump PR that the owner merges** — this run edits no
tag byte. What this run prepares so the move is clean when it lands: the 2.10.1 digest
provenance (amd64 manifest + tag index, re-derived live from the Docker Hub tags API at
C02 time) recorded as pending-bump provenance in FINDINGS.md/DECISIONS.md, so the D2
digest-ledger comment update at pin time is a transcription, not a re-derivation. Note:
swift-tp2 is ALREADY on 2.9.0 (the current pin) — the card's "swift tp2 → 2.9.0" needs no
byte; a fleet-wide move to 2.10.1 carries swift-tp2 along (open question OQ4).

> Dated rider (2026-12-19, plan replan for C03): the fleet has already moved fleet-side —
> Renovate #371 merged 2.10.1 onto main 01:56Z, and the live swift-tp2 Deployment reads
> 2.10.0 (a live act not git-backed; FINDINGS/C03 own the evidence). The premise above
> stands as written at plan time; the coord re-status lives in DECISIONS.
>
> Dated rider (2026-12-19, plan replan for C04): the owner ruled Q5 option (a) — the
> per-lane override shape above ("none is introduced here") is revived for swift-tp2 ONLY
> by that explicit ruling; C04 lands it as a values-layer override in the lane subtree,
> the chart's composing site and base pin untouched, all siblings riding the base.

## Risks / assumptions

- The 2.10.1 bump is an MTP/kernel-refresh move, NOT a load-speed fix: the load path
  (`core/engine_load.cpp`, directio) is byte-identical 2.9.0→2.10.1 (RESEARCH §2). The plan
  promises no faster loads from the bump.
- flash-tp1's explicit `RADIANCE_KV_RESIDENT 32768` is auto-raised to the new ≥49152 floor
  on 2.10.1 — VRAM, not host RAM; boot print adjudicates (RESEARCH §5).
- Node `gpu` is at ~93% of 206.3 GiB; no finding in this plan may recommend adding RAM
  consumers without pricing them against the ~16.8 GiB available.
- Q1/Q2 answers can redirect C02's records; the records are written against the best
  guesses and re-statused if the owner answers otherwise (QUESTIONS.md ledger).
- The PR body's Friction block rides coord's close-out PATCH — it is not a plan or chunk
  edit, and no agent edits the PR body mid-run (review-full minor, plan-side note).
- C03's live state is drift-prone: pod names churn within hours (re-resolve via
  `pods_list`, never reuse a FINDINGS-era name), and the git-unbacked 2.10.0 Deployment
  reverts on the next ArgoCD sync of the gpu app to main's 2.10.1 pin.

## Open questions

- **OQ1 (QUESTIONS Q1 — which pod "flash tp2" names).** Live flash pod is flash-TP1 (W7900, matches the load-log quote); flash TP2 lanes are parked. Best guess: **flash-TP1** gets the 2.10.1+MTP rider — impact: C02's dated records and the digest-prep name the flash-tp1 subtree; a different answer re-points the records only, no code churn.
- **OQ2 (QUESTIONS Q2 — "28 GB system memory").** Below swift-tp2's 40Gi request and its ~47Gi actual RSS. Best guess: **no band change this run** (anchor 40Gi/60Gi) — impact: if the owner means a lower/other surface, that is a one-line band edit in a follow-up, not this plan.
- **OQ3 (QUESTIONS Q3 — load-speed expectation).** Confirm the owner does not expect 2.10.1 to fix the 0.4–0.5 GB/s load — best guess: **confirmed no** (RESEARCH §2 byte-identical load path); the finding rides live evidence — impact: none on bytes; sets the finding's framing.
- **OQ4 (new — fleet-wide vs per-lane version).** The card's split (swift 2.9.0 / flash 2.10.1) meets the D39-A single composing site. Best guess: **fleet-wide 2.10.1 via one Renovate PR; swift-tp2 rides at 2.10.1** (supersedes the owner's 2.9.0 figure; RESEARCH: load path + MTP surface unchanged, low risk) — impact: a per-lane image override would break the D39-A law and has no precedent; the owner's split answer decides. (Coord re-status 2026-12-19: effectively settled fleet-side by #371 — DECISIONS.)
- **OQ5 (QUESTIONS Q5 — post-C02 owner directive: "make the swift tp2 pod run radiance 2.10.0 actually").** RESOLVED (2026-12-19, owner ruled option (a) — QUESTIONS.md Q5 Taken line, Q5 closed): the per-lane override is revived by explicit owner ruling against D39-A and executes as C04; the SATISFIED-at-read record and the two-option residue live in FINDINGS.md §7.