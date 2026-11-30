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

## Final whole-plan review — 2026-11-30, fresh-context reviewer → **APPROVED**

Scope: the whole plan, `git diff 826ba99d1..HEAD` (HEAD `8cb190994`; the launch brief's
`89cda4cd1` is C04's chunk commit — the C04 round-3 review-ledger commit landed above it,
plus one uncommitted coord FRICTION row and this section). 90 files. Files were the bus:
STATE.json, CARD.yaml, DECISIONS, RESEARCH, EXPLORE, all four chunk files, FRICTION — every
claim below is from my own command runs or byte reads, never from a summary.

### 1. Card-item completeness — all four asks land; nothing silently dropped

| Card ask | Chunk | Evidence in the tree (this review's own greps/renders) |
|---|---|---|
| 1. current radiance version | C02 | Pin trio atomic: `values.yaml:427-428` renovate comment + `tag: "2.4.1"`; digest ledger = 2.4.1 pair (`31011253951c…831f` amd64 / `35eeee1966…7db7` index, live-verified at C02 review vs Docker Hub); `Chart.yaml:8 appVersion: "2.4.1"`. Serve FORM is rad-yaml: `:?` guards incl. kv at `:246`, unconditional kv render `:328`, `exec radiance --config`; zero `exec radiance "$@"` bytes. Both refused packs replaced (`iqr-v4` ×10, `iq8r-dflash` ×12 hits; refused names absent from live lines). |
| 2. TP1 lanes → W7900 | C04 | `charts/amd-gpu/values.yaml:270` = `7448⇥00⇥w7900` (literal tabs, byte-checked), r9700 row `:269` + all nine 1586 rows survive, exactly one row added; the four TP1 claim lines are the ONLY `amd.com/gpu` deltas in the whole plan (4× `- r9700 "1"` / 4× `+ w7900 "1"`); TP2 pairs zero-delta; Q5/Q6 compute-and-go recorded in DECISIONS; deploy STOP leg at `radiance-q27-boot.md:354-365`. |
| 3. TWO TP2 versions | C03 | Five lanes authored their kv: 4× `i8` (`:1617/:1980/2189/:2344`) + `radiance-q27-i4r` at `i4r` (`:2490`); lane block RESTING (`replicas: 0`), claims `"2"` both maps; trio wired (appset `:206`, peers hop `:735` byte-equal to the new evidence file, catalog trio `:906+` 5/1/0 — M9 explicit green); anti-duplication owner law enforced non-vacuously by `test_tp2_variants.py` (pair delta EXACTLY {kv, identity}; drift-plant teeth verified at C03 review); NOTES `:66-76` states the pair law + the in-repo i4r acceptance bar with the one-line i6r fallback. |
| 4. defaults → radiance flash | C01 | `openrouter/qwen/qwen3.8-27b` = 0 hits in sources AND mirrors; exactly 7 source files carry the radiance flash default; rulesync `--check` rc=0 (C01 regen still matches). |

KEEP decisions correctly reflected: `3-plan.md:12` / `6-review.md:13` still
`openrouter/qwen/qwen3.8-2.4t-a95b` (Q7 flip-7-keep-2 exact); the pipeline-models/kickoff
explicit-choice posture untouched (`.rulesync/skills/` 0-diff plan-wide, 9-ok). The Q5/Q6
assumption posture ships as ruled: computed 48 GB figures KEPT behind dated computed-
unchanged rationales, zero invented throughput anywhere (the only t/s text is carried
cf-144-era bytes), STOP legs wired at boot-note level.

### 2. Plan `## Commands` re-run in full — floor reproduced exactly

My run (`PATH=$HOME/.local/bin:$PATH`): radiance pytest **273P/0F** · llama-swap **521P/9S/0F**
· amd-gpu **1F/36P** · receipt gate **18P** · roster **5-ok** · runbook **5-ok** · q27-boot **6-ok**
· relocation **8-ok** · amd-gpu-naming **5-ok** · pipeline-models default **9-ok** (+ explicit M9
1-ok green: five-trio fleet) · legacy-agent-routes **7-ok** · bash form for the bash-only dirs per
the DECISIONS law: provider-loops **11-ok**, kickoff-branch **7-ok** (the FRICTION-ledged `:1295`
backtick noise reproduces), card-reconcile **6-ok** · `helm lint`/`helm template` ×3 clean,
**0** `OVERRIDE_*` in render · `npx aislop ci --changes` **0e/0w**, 160 files ·
`npx rulesync generate --check` **rc=0**. (Plan Commands line 94 still names pytest for the
three bash-only dirs — DECISIONS records the bash-form law; quoted, not held; the plan-file
line stays a known-stale letter for coord.)

**Three pre-existing reds — QUOTED, NOT HELD; none caused by this plan (deliverable, proven):**
1. `charts/amd-gpu/tests/test_provenance.py::test_chart_yaml_first_party_floors` —
   `AssertionError: Chart.yaml version is '2026.11.1'` vs the leg's `1.0.0` literal. Proof of
   pre-existence: `charts/amd-gpu/Chart.yaml` is **0-diff** across the whole plan (already
   `2026.11.1` at base) and the `== "1.0.0"` assertion is byte-identical at base — the leg was
   red at base (calendar-shape law vs a first-party calendar-bumped chart; another ticket's class).
2. `tests/notes/cf160-pointers.sh` **p3** — reproduces FAIL (`the dispatch literal moved`);
   the suite is **0-diff** in the plan and its subject file `.agents/loops/pipeline-dispatch.md`
   was deleted by cf-140 (`7a3aa3e30`), before the plan base. p1/p2 green.
3. `tests/pipeline-models/surface.sh M8[C05]` — reproduces FAIL **only under the explicit-subset
   run**; it demands cf-143-era `qwen3.8-27b-radiance-*` class rows that contradict the shipped,
   green M5 fn rows. Proof of non-causation: the demand text exists 5× at base, the plan diff has
   **zero** `+/-` lines touching it, and `.rulesync/skills/` is 0-diff; the arm is absent from the
   default 9-leg run and from plan Commands — unmasked by C03's rows, not caused.

### 3. Cross-chunk coherence — one story, with one ledger-wording correction

Five lanes ↔ FORM ↔ catalog ↔ NOTES ↔ the two notes files ↔ test authorities ↔ plan claims all
agree: two pools (`gpu-r9700` TP2 ×3 at claim 2 / `gpu-w7900` TP1 ×2 at claim 1), every lane
authoring its own kv (`:?`-required passed-in input, zero shipped `:-` byte anywhere; `:-`
survives only as refusal needles in tests), at-most-one-TP2-up + at-most-one-TP1-up stated
identically at NOTES `:78-94`, the roster steady-state block (table fenced as history + dated
C04 re-rule block), the 13 services-file brackets, and chart plugin prose `:63-71`
("expected to advertise … the deploy-time advertisement verifies"). Fleet cardinality has one
home (`llama_swap_testlib.RESTING_RADIANCE_LANES`); per-lane pool authority has one python home
(`radiance_testlib.LANE_POOL_CLAIM`) + the two declared bash twins with the land-in-both law.
My own era sweeps: zero non-comment one-pool claim hits and zero `1.17` live tokens in the
services file, chart values, NOTES, `.opencode/`, monitoring values; every survivor is bracketed,
true-in-two-pool-era, or fenced history.

**Correction the PR body must carry (ledger-wording slip, not a tree defect):** the launch
brief and the C04 round-3 review say "all lanes RESTING (replicas: 0)". The tree says: **fn
(`radiance`) is `replicas: 1` — at base AND at HEAD** (the plan's own C02 chunk states
"fn UP=1"; the `replicas: 10` hit is `forgejo-runner-gpu`). The true law this plan delivers is
**zero replicas deltas — nothing NEW goes UP in this commit** — but merging + ArgoCD sync
rolls the LIVE fn lane (the default-route engine) onto 2.4.1 + the new pack; its first boot
on target is the de-facto first 2.x boot and the owner's boot-receipt moment. Do not copy
"all lanes RESTING" into the PR body; say "fn stays UP exactly as before, and the sync itself
boots 2.4.1 on it."

### 4. Hard rules — all compliant (verified bytes)

No Chart.yaml `version` delta ANYWHERE in the plan (only radiance's `appVersion` moved); CI
keeps the calendar bump. `renovate:` comments intact where managers parse them (radiance
`values.yaml:427`, curl `:535`; the monitoring dashboard is a raw-URL entry with its own
"bump WITH the image pin" comment, kept). Secrets: zero Bitwarden-shaped UUIDs added (the one
UUID-format hit is STATE.json's claim `set_id`), zero secret-shaped value lines,
`custom-values/` 0-diff; render sentinel-clean. TP2 claim pairs byte-identical to base
(the only `amd.com/gpu` non-comment deltas are the four TP1 swaps + the i4r lane's own pair);
`services/gpu/prod/values.yaml` non-comment delta = 100 lines, every one attributable to C02
packs/env/kv, C03's pure-addition lane block, or C04's eight claim lines; C04's own rounds
reproduced the comment-only proof (I re-derived the claim-line count from base). `.rulesync` ↔
generated surfaces consistent (`rulesync generate --check` rc=0); `.opencode/agents` delta =
exactly the 7 mirrors; nothing under `agents|commands|skills` hand-edited.

### 5. Test-surface integrity of the whole run

Every test delta maps to the authored whole-plan test wave or a routed mechanical filing
(C01×2, C02×5, C03×3, C04 A–D — all ledgered with proofs). Spot-audit: 6 deleted test functions
= exactly the owner-ruled-away laws (2× the kv shipped-fallback law, 2× the fp8v4 profile laws
re-frozen to i4r, the 4-of-5 SMOKE exemption, the 3-value transcription cap RENAMED to the dated
4-value twin at `test_resting_lanes.py:243`); only 2 added skips = the standard helm-guard
skipif; re-forged laws survive with teeth (YAML-key "exactly once" at `test_serve_args.py:77`,
`ABSENT_FLAGS_BY_LANE` testlib `:820`, D49 completeness kept in `receipt_gate.py`). No
designed-red deleted without a replacement law; no assertion found weakened. **Out-of-scope
file naming (the brief's ask):** `.github/workflows/radiance-render-tests.yaml` (+10) remains
the ONE formally-adjudicated deviation (C03 APPROVE WITH NOTE — I re-read the diff: one
per-lane step, pattern-verbatim, trigger paths untouched). Three further non-test files sit
outside any chunk's declared Files-in-scope and are named here for the record, all disclosed
in dev RESULTs and reviewed in their chunk rounds, none a surprise:
`services/monitoring/prod/values.yaml` (dashboard URL v1.17.0→2.4.1 — mandated by the file's
own tag-coupling law), `.agents/notes/radiance-on-target-acceptance.md` +
`.agents/notes/radiance-q27-boot.md` (C02 witness re-freezes, C03 Q7→Q2 fold-in, C04 STOP leg
— coord-dispatched docs legs whose bytes the test witnesses demanded). Future plans: declare
docs/runbook co-moves in Files-in-scope at planning so the scope ledger is exact.

### 6. Deferred / owner-decision ledger — one-line advice per row (owner decides)

- (a) **amd-gpu calendar leg red** — leave parked; rides its own ticket's test-debt; quote in PR body.
- (a) **cf160-pointers p3 red** — leave parked; a cf-140 follow-up re-pin owns its subject; quote in PR body.
- (a) **M8[C05] arm** — leave parked; re-forging the cf-143-era class-table expectation is a tested-law decision for its own ticket (contradicts green M5); quote in PR body.
- (b) **`.agents/notes/radiance-on-target-acceptance.md` :120/:248/:349** — follow-up card (dated two-pool pointer pass); until then the PR body must tell the owner to take deploy advert reads from `radiance-q27-boot.md` step 6, not the runbook's pre-C04 pool expectations. **`charts/radiance/values.yaml:2`** header (stale "gpu-ai R9700s" since cf-160) — fold into the same follow-up card (one header line). **tp2/host-tuning historical framing** — accept as history; no action.
- (c) **prose-guard test leg** (FRICTION open row; 8 sites cost three review rounds) — follow-up card, NOT a fold-in: the guard's law (what counts as an un-bracketed present-tense claim) is itself a tested-law design decision, and the tree is green now.
- (d) **machine-local `~/.config/opencode/opencode.json` + `~/.config/kilo/kilo.jsonc` `anthropic/*` per-agent routes** — record in the PR body, edit by owner only (cf-143 D27 record-not-edit); no agent touches them.
- (e) **deploy-time legs owed before ANY lane goes UP** (owner/deploy legs — `readonly-gpu-ai-kubernetes` is absent from agent catalogs, so no dev gate can ever certify these): node advertises `amd.com/gpu-w7900: 1` before a TP1 lane scales up (missing print = ruled STOP); first boot print books the Q6 receipt incl. the 24576 model-total host-pool reading; 180 s drain observation after the Recreate roll; marker-skip refetch check; free-space re-read for the 28.76 GiB q27 pack at the scale act (shared by q27-tp2 and i4r); fn's first 2.4.1 boot receipt at sync.

### 7. Verdict: **APPROVED** — nothing must change before the card moves to Review

The whole plan's floor reproduces fresh; every pre-existing red is proven pre-existing; all
hard rules hold at byte level; the four card asks are demonstrably delivered; the cross-chunk
story is single. No blocker, no major. Minors/nits recorded above (scope-declaration hygiene
for docs co-moves; the "all lanes RESTING" ledger-wording correction; plan Commands line 94
stale pytest letter) — none blocks, none needs a tree change.

**PR-body-ready summary:** *Ships:* radiance 2.4.1 conversion on the rad-yaml engine (FORM
renders `radiance.yaml`; kv is a required per-lane passed-in input; upstream replacement packs
with registry-grounded sizes/sha), the W7900 pool (`7448/00→gpu-w7900`, owner-assumed Q5) with
both TP1 lanes repointed off the R9700s, the fifth `radiance-q27-i4r` TP2 lane completing the
two-TP2-versions pair (`i8` current + `i4r` smaller, differing ONLY by passed-in kv), and the
seven legacy default routes flipped to the radiance flash (3-plan/6-review kept on the hosted
a95b per Q7). *Stays resting:* q27, flash-TP1, q27-tp2, i4r at `replicas: 0`; fn stays UP=1
exactly as before — the merge+sync itself boots 2.4.1 on the live fn lane. *Owner legs:*
merge + ArgoCD sync are human-owned; before any lane goes UP run the advert/boot-receipt legs
of §6(e); i4r carries an in-repo acceptance bar with a one-line i6r fallback; a W7900 variant
print contradicting `7448/00` means STOP-and-re-rule, never widen. *Explicitly NOT verified
here:* any live boot (no docker daemon in agent sessions; engine never booted in CI), node
hardware facts (Q5 posture), throughput/capacity claims (none asserted — first boot prints the
receipt), and the three quoted pre-existing reds + parked M8[C05] leg (each owned by another
ticket). *Carry also:* the C03 CI-workflow deviation note (approve-with-note), the machine-local
`anthropic/*` record-not-edit note, and the deferred prose-pointer follow-up-card calls.
