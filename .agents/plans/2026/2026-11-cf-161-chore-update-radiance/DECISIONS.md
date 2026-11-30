# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions
- Citations point at `EXPLORE.md`/`RESEARCH.md` sections and verified `file:line` in
  this worktree (branch `cf-161-chore-update-radiance` @ `826ba99d1`); RESEARCH `[S#]`
  keys resolve in `storm-runs/radiance-engine-1170-to-241-version-conversion-flag/sources.md`.
- R1–R11 = RESEARCH §7 conversion risk table ids; U-6 = the unmerged
  `feat-radiance-multi-instance` fp8v4-lane work; D-numbers = prior ticket DECISIONS
  (cf-143/144/145, multi-instance, fp8v4-yarn, cf-160).
- Chart `version:` stays untouched in every chunk — CI bumps it (`build-charts.yaml`);
  `appVersion` is the hand-editable half (AGENTS.md Hard rule).

## Decisions
- 2026-11-30 plan: keep the card's `chore` tag for the ticket slug/plan name while
  stating plainly that the substance is a BREAKING engine migration (2.0.0 deleted the
  CLI surface and refuses both shipped packs — RESEARCH §2/§5). Rejected: retagging as
  `feat`/`dep` — the tag is the card's/owner's, and the folder/branch are already minted;
  the breakage reality is recorded here instead.
- 2026-11-30 plan: **target 2.4.1** (pending human Q1). Rejected: 2.3.0 — identical
  conversion cost (R1–R7 are 2.0-driven) but 2.3.0 cannot deliver item 3's smaller-KV
  variant (`i4r`/`i6r` exist only from 2.4.0) and lacks libhalo's whole-gfx11 extension
  that makes the W7900 real (RESEARCH §8). Rejected: merge the stale
  `renovate/docker.io-stilldeadcode-radiance-2.x` branch (`f6390b599`, tag-only,
  pre-cf-160) as the conversion — it ships a boot-refusing pair (R7); the pin trio moves
  in one atomic commit with a DECISIONS line (D2 ledger law).
- 2026-11-30 plan: **KV pair `i8` (current-KV TP2) + `i4r` (smaller-KV TP2)** on 2.4.1
  (pending human Q2), fallback law re-stamped `RADIANCE_KV_CACHE_DTYPE:-i8` (R4).
  Rejected: staying on `fp8`/`fp8_v4` — refused on 2.x for these models (RESEARCH §4).
  `i6r` stays the named fallback if `i4r` fails the in-repo acceptance measurement
  (no published i4r accuracy data exists).
- 2026-11-30 plan: **pack strategy = swap to upstream replacement containers**
  `StillDeadcode/qwen3.8-next-flash-iqr-v4` + `StillDeadcode/qwen3.8-27b-iq8r-dflash`
  (pending human Q3). Rejected: in-image `rad-convert` re-pack of current weights —
  self-built artifacts with the same new size/sha chain, no upstream accuracy story, and
  a build surface this repo doesn't carry. Byte sizes + sha256 must be registry-grounded
  (HuggingFace API) before the pack tasks finalize; else NEEDS_INFO → round-2 research.
- 2026-11-30 plan: **item 3 shape = convert existing `radiance-q27-tp2` to 2.4.1/`i8`
  (current-KV lane) + land the U-6 fifth-lane pattern, rebased onto the post-cf-160 gpu
  layout, as the `i4r` smaller-KV lane** so the two TP2 variants coexist (pending human
  Q4, incl. replace-vs-keep of the old fp8 tp2 lane). Rejected: authoring a fresh pair
  from scratch (the reviewed U-6 pattern already fixed geometry/seqs/ladder rulings
  D-15/D-20/D-22, restamped to 2.x). Rejected rival from RESEARCH §8: pin 1.17.0 and
  land U-6 verbatim (fp8+fp8_v4) — serves item 3 only, contradicts card items 1–2 and
  the owner's "2.3 supports [the W7900]" framing.
- 2026-11-30 plan: **item 4 scope = the nine legacy `0-pipeline`/`1-7b` frontmatter
  model rows** in `.rulesync/subagents/` flipped to `gpu-ai/qwen3.8-flash-next-radiance`
  (+ `rulesync generate`, sources and generated output in one commit). Rejected: also
  editing the `openrouter` rows in `pipeline-models`/`pipeline-kickoff` SKILL.md — those
  are the pinned explicit-choice/fallback posture (EXPLORE §5, tests/pipeline-models/
  surface.sh:414-456), not default routes. Rejected: touching machine-local configs
  (`~/.config/opencode/opencode.json`, `~/.config/kilo/kilo.jsonc`) — owner-only,
  record-not-edit (AGENTS.md, cf-143 D27).
- 2026-11-30 plan: **W7900 work is its own final chunk, hard-gated** on an owner
  physical receipt (`lspci -d 1002:` → `7448` vs `744A`/`744B`, which node, ROCm-class
  driver) + explicit go-ahead; the amdgpu.ids row token is owner-confirmed at receipt
  time (proposed `w7900`). Rejected: planning a W7900 lane claim now — the minimality
  law Pending-forevers any unlisted (device,revision) pair
  (`charts/amd-gpu/values.yaml:211-216`) and no node advertises the card (EXPLORE §9).
- 2026-11-30 plan: the profile-law suite (argv replay) is re-authored as
  rendered-YAML assertions inside the spine chunk, not a follow-up (R2 — the old
  assertions test a surface 2.x has no analogue of).
- 2026-11-30 plan: launch-brief flag list corrected — there is no 1.x
  `--tensor-parallel` flag (only `--tp`); plan cites RESEARCH §3's verified table
  (RESEARCH §3 last paragraph, GUIDE @ v1.17.0).

## Deferred
- W7900 pool count on the node — boot-advertisement-derived (Q5 ruling: token assumed
  `w7900`, row `7448,00`; count read from the node's allocation at deploy).
- `i4r` vs `i6r` final choice — after C03's in-repo acceptance measurement.
- gpu-ai cluster live state + gpu-node dual-advertisement semantics (EXPLORE §9.6/§9.7)
  — confirm in-session or owner-side before C04 claim edits.
- Machine-local `gpu-moe` provider row disposition — owner's alone (cf-143 D27, U-5).

## Batched plan-question round — HUMAN RULINGS 2026-11-30 (plan approved)
- 2026-11-30 human Q1: **target 2.4.1** — recommendation accepted; the stale
  `renovate/...-2.x` branch stays unmerged (R7).
- 2026-11-30 human Q2: **`i8` + `i4r`** with the in-repo acceptance measurement;
  `i6r` stays the named fallback — recommendation accepted.
- 2026-11-30 human Q3: **upstream replacement packs** (`iqr-v4` + `iq8r-dflash`),
  sizes/sha registry-grounded; `rad-convert` re-pack rejected — recommendation accepted.
- 2026-11-30 human Q4: **convert `radiance-q27-tp2` to 2.4.1/`i8` AND ADD the `i4r`
  fifth lane** (U-6 pattern rebased); both TP2 variants coexist — recommendation accepted.
- 2026-11-30 human Q5: **deviation from recommendation accepted by the owner** — the
  card is in the **gpu node**; C04 plans on `7448,00` + pool token **`w7900`** WITHOUT a
  pre-landed lspci paste. Owner accepts the stated risk (a 744A/744B variant or missing
  pass-through makes the row wrong and the lane Pending — loud, caught at boot).
  Verification moves to deploy: node advertisement / first-boot print checks the row.
- 2026-11-30 human Q6: **"compute and go"** — C04 ships the computed 48 GB re-pricing
  and the repointed lanes claim at deploy; the **first boot print IS the receipt**
  (post-hoc), replacing the plan's pre-claim receipt gate. Deviation from the plan
  recommendation, owner-owned risk.
- 2026-11-30 human Q7: **flip the seven `qwen3.8-27b` rows only; KEEP
  `3-plan`/`6-review` on `openrouter/qwen/qwen3.8-2.4t-a95b`** — the legacy SDLC
  plan/review stages keep the hosted large/reasoning route. Rejected: flipping all nine
  (the plan's recommendation) — quality-tier parity with agent-* defaults declined.

## Post-approval requirement change (2026-11-30, mid-run, before any dev)
- 2026-11-30 human: **"I'd like to have the kv value passed in like the model is."**
  Plan delta folded; no Q1–Q7 value re-opened (2.4.1 · i8+i4r(i6r fallback) · packs ·
  lane shape · W7900 · flip-7-keep-2 all stand) — only HOW kv reaches the config.
- 2026-11-30 plan: **chosen mechanism = promote the existing
  `RADIANCE_KV_CACHE_DTYPE` env channel to the MODEL's required-input law.** Model
  parity, grounded: `RADIANCE_MODEL_PATH`/`RADIANCE_SERVED_ID` are lane-authored env
  entries in each roster block (e.g. `services/gpu/prod/values.yaml:1529-1532`) guarded
  by the serve FORM's `:?` hard-fail (`charts/radiance/values.yaml:215-216`) and
  consumed unconditionally (`:235`). KV today rides the opposite law — optional channel
  with a shipped fallback byte `:-fp8` (`:237`), authored by no lane. Post-delta: a
  `:?`-required guard beside the model guards, unconditional render into the 2.x
  config's kv key, every lane authors its value (`i8` on the four C02 lanes; `i4r` on
  C03's fifth lane; TP1 lanes author `i8` too). Rationale: the two TP2 variants then
  differ ONLY by passed-in data (chart stays MECHANISM, roster stays DATA — the D35/D43
  FORM-vs-DATA split honored, no duplicated profile blocks), and swapping
  `i4r`→`i6r` is a one-line DATA edit.
- 2026-11-30 plan: REJECTED alternatives — (a) the R4 "re-stamp the shipped fallback to
  `:-i8`" (superseded: a shipped byte is a global hardcode and a silent ride, the exact
  asymmetry vs the model the owner called out); (b) a Helm root-value channel
  (`kvCacheDtype:`) mirroring the FETCH FORM's `modelPath:` (`values.yaml:144`) —
  declined because the SERVE-side model input IS the required-env channel; the fetch
  FORM never sees kv. Revisit only if the owner re-frames "like the model" at the fetch
  layer.
- 2026-11-30 plan: SCOTCHED collateral — only the kv half of the D-3/D-16
  shipped-fallback law (2026-11-23 R1/R2 rulings) is superseded; the
  `RADIANCE_MAX_NUM_SEQS` shipped fallback (8) and the receipt-gate digit-reading rule
  are UNTOUCHED (owner change names kv only). C01 unaffected; C04 note-only (M-bar
  consumes the lane's authored kv as given).

## Coord log — C01 validation_at_fault routing (2026-11-30, wave 1)
- 2026-11-30 coord: C01 code ACCEPTED-COMPLETE (14 `model:` swaps, AC1–AC5 green incl.
  AC3 deep bar); C01 BLOCKED only by a stale test literal. Per pipeline-gates the
  validation repair routes SILENTLY (no user question) to `test_session` — both faults are
  mechanical, neither changes tested functionality: (1) `legacy-agent-routes/surface.sh`
  t5 arm1 greps an unbackticked literal that matches 0× at HEAD and worktree on a file
  C01 never touched (fail-fast at t1 hid t5 at authoring); (2) the cf-161 plan folder lacks
  a gate admit (cf-106 plan-line-13 class) so provider-loops t6 / agents-md c7 /
  rulesync-surface c8 stay red for reasons unrelated to any chunk. If either had been
  functionality-changing the test session returns NEEDS_INFO and only then does it reach
  the owner; neither is.
- 2026-11-30 coord (convention, for later chunks + the plan Commands wording nit):
  `tests/kickoff-branch/`, `tests/provider-loops/`, `tests/card-reconcile/` are **bash-only**
  — they ship `surface.sh`, no Python tests. `python3 -m pytest <dir>` returns rc=5
  (no tests collected) which is a VACUOUS non-signal, NOT a pass. The real gate for these
  three is `bash tests/<dir>/surface.sh`. Plan-file line 94 names pytest for them — treat
  that as a stale Commands line; run the bash harness (cf-161 runs the bash form; the
  pytest-vs-bash mismatch must never be recorded as a green).

## C04 landing of the Q5/Q6 rulings (2026-11-30, wave 3)
- 2026-11-30 C04 landed Q5/Q6: gpu gains the third pool `amd.com/gpu-w7900` — the
  `7448,00` patched-table row with token `w7900`, count 1, **assumed** per Q5 (:85-89)
  without a pre-landed lspci paste; compute-and-go per Q6 (:90-93) — the node's
  deploy-time advertisement is the pool verification and the **first boot print IS the
  receipt**; a print lacking `gpu-w7900` (or advertising 744A/744B rows) STOPs lane-UP for
  a row re-ruling and never blocks dev. Both TP1 lanes repointed onto the 1-card pool (at
  most one TP1 UP; the repoint frees both R9700s to the TP2 tier). All memory figures KEPT
  behind dated computed-unchanged rationales; no throughput/capacity figure asserted
  (RESEARCH §6, confidence 2/10).
- 2026-11-30 coord: the Q9 co-boot matrix is DUPLICATED prose across all three lane blocks,
  so a topology change must be enumerated by CONTENT grep over every block, never by a
  reviewer's site list — rounds 1/2/3 found 5, 1 and 2 sites of the same one-pool class;
  lane-HEADER prose is read by no test leg (FRICTION open row, prose-guard leg candidate).
- 2026-11-30 coord: `test_resting_lanes.py`'s do-not-touch ban was LIFTED for filing D only
  (stale single-pool pin) — a ban scoped to a wave, not to a chunk; the same round also
  proved the shipped TP1 memory figures unchanged, so no cf-143 transcription re-anchor was
  owed (the D5 precedent stays unused).
- 2026-11-30 coord: C04 consumed each TP1 lane's authored `i8` kv **as given** — the Q2
  mechanics delta makes the pool change and the KV channel orthogonal, so no kv byte moved
  in this chunk and the chart FORM stays 0-diff.
