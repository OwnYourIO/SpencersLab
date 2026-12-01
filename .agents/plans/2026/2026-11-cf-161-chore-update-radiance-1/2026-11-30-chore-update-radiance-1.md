# PLAN: cf-161 rework — TWO new radiance releases: `gpu-radiance-i4r` and `gpu-radiance-long-context`

feature: 2026/2026-11-cf-161-chore-update-radiance-1
card: none in this folder — AD-161 (`n7khRwJN3SLdiKCLc`) is the coordinator's card; the
kickoff facts it supplied are recorded in `STATE.json.kickoff`. Board-run read order
position 2 → `STATE.json`, then the chunk file.
plan of record: this file. Run 0's folder
(`.agents/plans/2026/2026-11-cf-161-chore-update-radiance/`) is the FROZEN predecessor —
read its DECISIONS/chunks/FRICTION for the Q1–Q7 rulings, the C03 two-TP2 precedent and the
C04 prose class; never edit it (DECISIONS §Conventions).
Scope history: this plan was first minted for ONE lane, then re-scoped by the owner on
2026-11-30 to TWO ("I noticed you've combined i4r and rope 2. I actually wanted an -i4r and a
separate -long-context (with i4r)") — DECISIONS D12. The chunk ids shifted by the re-scope:
the receipt-gate chunk is now C05 and the memlock chunk (HELD at that moment, un-held by D18) is
C06; the owner's later scrape-cadence ask became C07 (DECISIONS D17 records the id map).

## Goal

Keep `gpu-radiance` (fn) exactly as it serves today (kv `i8`, ctx 262144) and ADD TWO
releases on the byte-identical `qwen3.8-next-flash-iqr-v4.rad` pack:

- **`gpu-radiance-i4r`** serving `qwen3.8-flash-next-radiance-i4r` — kv `i4r` at the NATIVE
  context 262144 and NO rotary override, so it is the live proof that the new optional rope
  channel really is optional; fn's KV sibling (the q27 i8↔i4r pair law, applied to flash).
- **`gpu-radiance-long-context`** serving `qwen3.8-flash-next-radiance-long-context` — kv
  `i4r` with `max-model-len 524288` reached by `rope-scaling: "yarn:2"`.

Both RESTING at `replicas: 0`, both TP2 on `amd.com/gpu-r9700` "2", both 110Gi-class. The rope
value is passed-in lane DATA through a new optional env channel, so the five existing lanes
render byte-identically, and the fleet's one-context assumptions (receipt gate, catalog)
become per-lane before a different-context lane exists.

Two independent owner asks ride the same branch: **memlock** (G3) lands as a decision record with
route-agnostic witnesses and doc corrections — decoupled from lane acceptance, because the host
mirror admits with `mlocks = false` (D15) — and **scrape cadence** moves the gpu cluster from the
upstream 60s default to 15s the way gpu-ai already does, via a per-cluster umbrella block (D16,
C07).

## Out of scope

- Nothing goes UP: all lanes stay `replicas: 0` (fn stays 1); no scale act, no owner receipt
  run, no node change.
- No pack change, no new fetch, no re-bake (D1); no fn-side change of any kind (its kv, ctx,
  seqs, trio and pairing all stand).
- No `Chart.yaml version` bump, no secrets, no ingress/proxy entry, no machine-local config
  edit, no merge/push (AGENTS.md Hard rules).
- No W7900 work: the node does not advertise that pool (D10); both new lanes are TP2/r9700.
- No `ACCEPTED_SHORTFALL` entry for `radiance-i4r` — the boot print adjudicates it (D13).
- The three pre-existing reds and the M8[C05] parked arm: quoted, never "fixed".

## Commands

`export PATH=$HOME/.local/bin:$PATH` first (helm lives there; without it pytest silently
mass-skips its helm-guarded tests). Run from the repo root. pytest runs PER DIRECTORY
(basenames duplicate across chart suites). Bash-only dirs run the bash harness — pytest on
them returns rc=5 (no tests collected) which is a VACUOUS non-signal, never a green
(run-0 DECISIONS convention).

Per-chunk commands live in each chunk's `## Tests`; the whole-plan gate is:

- chart+lane renders: `helm lint charts/radiance` · `helm template radiance charts/radiance
  --set domain=spencerslab.com --set clusterName=gpu` · same pair for `charts/llama-swap`
  → expected GREEN, no `OVERRIDE_*` string in output.
- radiance suite: `pytest charts/radiance/tests -q` → GREEN except the quoted reds below
  (run 0's last full run: 265P/0F; `test_receipt_gate.py` alone 18P → gains legs).
- router suite: `pytest charts/llama-swap/tests -q` → GREEN (run 0: 521P/9S/0F).
- bash surfaces: `bash tests/services/radiance-relocation.sh` (p1..p8) ·
  `bash tests/notes/radiance-roster.sh` (T1..T5) · `bash tests/notes/radiance-runbook.sh` ·
  `bash tests/notes/radiance-host-tuning.sh` · `bash tests/notes/radiance-q27-boot.sh` ·
  `bash tests/notes/radiance-tp2.sh` · `bash tests/services/amd-gpu-naming.sh` → all rc=0.
- model/catalog surfaces: `bash tests/pipeline-models/surface.sh` (bare run = **M1..M7** — the
  runner's default, `surface.sh:196-204`) and `bash tests/pipeline-models/surface.sh M9` (the
  radiance fleet/ladder/frozen-delta contract; C03 leaves it byte-unchanged, C04 re-freezes it
  past both trios so `wantAdded` goes empty and the family goes 15 → **21** rows) → rc=0.
- CI shape: the per-lane steps of `.github/workflows/radiance-render-tests.yaml` run the file's
  own extract+`helm template gpu-<lane>` pattern, and gain TWO steps; the file triggers on
  `charts/radiance/**`, `services/gpu/prod/values.yaml` and itself. No `.forgejo` workflow runs
  these tests (verified: no radiance/pytest reference in `.forgejo/workflows/`).
- quality/meta: `npx aislop ci --changes` → 0 errors · `npx rulesync generate --check` → no-op
  (the only `.rulesync` surface this run touches is `.opencode/opencode.jsonc`, which is
  hand-managed, not generated).
- owner-only, NOT a CI gate: `python3 charts/radiance/tests/receipt_gate.py --commands` (prints
  the block) and `--gate` (refuses while `tests/radiance-receipt/` holds no logs — correct
  behaviour, the block has never been run).

Quoted, NOT held (pre-existing reds — final review quotes them, this run must neither re-red
nor "fix" them):
1. `charts/amd-gpu/tests/test_provenance.py` calendar-shape 1F/35P (run-0 FRICTION row 9).
2. `bash tests/notes/cf160-pointers.sh` p3 — its subject file was deleted by cf-140 (row 18).
3. `bash tests/pipeline-models/surface.sh M8` — the parked cf-143-era [C05] class-table arm
   (run-0 STATE `deferred[]`, row 20). Not in the bare run, not owed by this plan.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | The rope channel + the per-lane context authority (no new lane) | L | 1 | [] | interface first: the FORM arm and the per-lane ctx authority are what C03/C04/C05 consume |
| C02 | The prose guard: lane-header prose bound to the per-lane authorities (G4) | M | 2 | [C01] | it must guard the 5→7 prose churn C03/C04 write, so it lands before them; it also needs C01's ctx authority to read |
| C03 | First new release: `radiance-i4r` (fn's KV sibling) + fleet totals 5→6 | L | 3 | [C01, C02] | needs the rope channel + per-lane ctx; lands the absent-means-absent proof lane and every count authority at six |
| C04 | Second new release: `radiance-long-context` (YaRN ×2) + catalog 15→21 + totals 6→7 | L | 4 | [C03] | lands on the six-lane tree; carries the routed half (both trios) and the last count move |
| C05 | The receipt gate adjudicates both new lanes honestly (G2 + witnesses) | M | 5 | [C04] | the gate reads names/ctx/accepted-shortfall and the pair law — no adjudicating lanes that do not exist |
| C06 | memlock: decision record + route-agnostic witnesses + doc corrections (G3) — **un-held: owner ruled the NODE DROP-IN (D18); the node leg itself is owner-executed** | M | 5 | [C04] | the witness enumerates every release the chart renders, so it counts seven |
| C07 | Scrape cadence: gpu joins gpu-ai's 15s umbrella (owner ask, D16) | S | 4 | [C01] | independent of the lanes; the dependency is same-branch ordering only, to keep the two `services/gpu/prod/values.yaml` writers in a known order |

Wave order: 1 → C01 · 2 → C02 · 3 → C03 · 4 → C04, C07 · 5 → C05, C06 (independent; run in id
order). **All seven chunks are launchable** (D18 closed the last gate); C06's repo legs are
witnesses and doc corrections only — the `LimitMEMLOCK=infinity` drop-in is the owner's node act.
C07 can land any time after C01, and wave 4 is a scheduling placement that keeps it clear of the
lane chunks' values-file churn.

**Why two lane chunks and not one, and which chunk moves each fleet-total authority.** The
cardinality authorities are mutually pinned (`receipt_gate.LANES == COMPOSITION_LANES`; the
blast-radius wave derives from `RESTING_RADIANCE_LANES`; `radiance-roster.sh` T1/T5 bind
note↔NOTES↔values; relocation p8 counts rendered Applications; M9 counts catalog rows), so
whatever chunk adds a lane must move EVERY total in the same commit — but the totals are
COUNTS, so they can be re-frozen twice, once per lane, with a leg at each. C03 moves them to
six; C04 moves them to seven and additionally moves the catalog (six rows = two trios, the
per-row ctx map, `ACCEPTED_LOW_TIES`, the named within-lane exception, the M9 delta re-freeze)
because the catalog is deliberately routed in C04 only: an unrouted lane is inert (nothing
selects a priority no route offers), while a catalog row naming a non-existent Application is
the lie the M9 `missing` assertion already refuses. Full map in DECISIONS D12. C05/C06 add no
fleet count at all.

## Boot-time receipts the Deployment stage owes (adjudicators, never assumptions)

Nothing in C01–C06 asserts a figure these prints have not produced. Each names the exact print
line; the owner captures them with `receipt_gate.py --commands` (agent tiers have no pod exec).

- **U-1** — does `kv-cache-dtype: i4r` reach the QSA indexer group? Read the per-group KV
  lines: `I kv: … <n> KiB a token at kv-cache-dtype i4r` and the group table naming
  `kv_qsa_bkey`'s dtype. RESEARCH A1 assumes bf16 (4.12 KiB/token); the ±10 % capacity figure
  follows this line, and so does D13's prediction for `radiance-i4r`.
- **U-2** — does the bundled MTP drafter inherit the factor? Read the `rope:` line(s):
  `rope: YaRN factor 2 over 262144 trained positions -- the rotary reaches 524288;
  --max-model-len 524288 (--rope-scaling)` — one such line per object that got the factor.
- **U-3** — is 524288 covered warning-free? Absence of the "past what the rotary covers" /
  "past the trained length" warnings on the long-context lane (RESEARCH §2: warn-only).
- **U-4** — does `radiance --config X --check` run cardless? Owner-run inside the pod
  (`radiance --config /tmp/radiance.yaml --check`); a green answer opens a future CI leg
  (D9: not this run).
- **U-5** — does the YaRN lane share an engine tune/prefix store with the unscaled fn lane?
  Read the tune/prefix paths in the two pods' logs (`$RADIANCE_HOME/tune/…`, any
  `memory.disk-tier` path). Now also across the `radiance-i4r` lane, which shares fn's exact
  context and pack. `rope_identity()` fingerprints rope keys into persisted prefix stores
  (RESEARCH §5).
- **M bar + pool, per lane** — `I kv: the pool backs N% of the worst case (8 sequences all at
  <ctx> tokens), M full-length sessions`. Long-context: predicted M ≈ 4.2 against bar 8,
  recorded through the G2 accepted-shortfall band (D4), which refuses below 4.
  `radiance-i4r`: predicted to MEET and BEAT the bar (D13), and `test_i4r_acceptance.py`'s
  capacity arm requires its printed M to **strictly exceed** fn's printed M — meeting 8 is not
  sufficient. No band is authorized for it; the ruled response to a miss is the `i6r` one-liner.
- **memlock/pin** — `W[0] device: the pinned range … could not be locked against swap (mlock2:
  …), RLIMIT_MEMLOCK is 8.00 MiB` → owner-read warning; the node-side first reads are
  `cat /proc/sys/vm/memlock_cap_mode` and `grep 'Max locked memory' /proc/<pid>/limits`.
- **U-9 … U-14 → PRE-LEG BASELINE (D18); U-15 decided plan-side.** The owner chose the node
  drop-in, so `CapEff` bit 14 of the live serve process, soft AND hard `Max locked memory`,
  `VmLck`/`memory.stat unevictable`, `vm.max_map_count` vs the map count, and the node kernel's
  provenance/config are now the reads the owner takes **before** the drop-in, so before/after is
  attributable. **POST-LEG acceptance:** the `RLIMIT_MEMLOCK is 8.00 MiB` boot warning must NOT
  reappear and `VmLck` must be **> 0**. None of these is agent-takeable, and the drop-in's restart
  rolls every pod on `gpu` (fn serving-included) on the owner's schedule. U-15, the warn-once
  blind spot, is decided in DECISIONS D15: no CI leg can see `VmLck`, so the second witness is
  this boot-receipt list, never a fake CI check.

## Risks / assumptions

- **The ladder is fully ruled (D18): `radiance-i4r` 4 / 0 / 0, `radiance-long-context` 3 / 0 / 0,**
  the named amendment covering both lanes and five new tie pairs closing the zero-low set (D19).
  The residual risk is transcription, not decision: C04 must author the swapped order, and the
  tie-pair closure must be complete, because a pairwise tie law reddens on the one pair nobody
  enumerated.
- **G2's shortfall is arithmetic, not mood** (RESEARCH §4.3: 8 × 524288 at i4r needs ~16.5 GiB
  per card against a measured 9.52 GiB envelope). The long-context lane is a
  depth-not-breadth product; catalog prose and NOTES must say so, not pretend uniformity.
- **The i4r pair's premise is a prediction** (D13, DERIVED): ≈8.24 GiB per card against the
  9.52 GiB envelope. If the print disagrees, the acceptance file's ruled `i6r` fallback is the
  response — this plan does not tune capacity to fit a prediction.
- **The 512k concurrency cost is unpriced**: the indexer is dense-read (~0.83 KiB/token,
  ~416 MiB/row/step at 524288, RESEARCH §4.4). A throughput collapse at concurrency is
  plausible; the receipt table, not this plan, owns that judgement.
- **No two 110Gi TP2 flash lanes co-boot**: three such lanes now exist (fn, `radiance-i4r`,
  `radiance-long-context`), claims 2+2 > 2 and RAM 110+110+~25 > 137.5. Resting lanes make this
  academic in git; NOTES/roster state it so a scale-up is arithmetic, not a surprise.
- **The 15s cadence has a measured price** (C07/D16): gpu-ai's identical move cost +7.4 % central
  ingest (0.7 → 3 GB/7d), and gpu carries more radiance lanes than gpu-ai now does. The
  recommendation is per-cluster and reversible in one line; the fleet-wide shared-chart variant is
  rejected on cf-145's ~85 GB receiver projection.
- The live `gpu-radiance` app is OutOfSync/Healthy and the W7900 pool is absent; both are owner
  legs (D8) that gate any future lane-UP, not this run's chunks.

## Owner round status — ALL GATES RULED (final round 2026-12-01); plan APPROVED

- **NEEDS_INFO-1 + NEEDS_INFO-3 (ladder, D11/D14 → D18) — RULED, with a SWAP.** The final round
  put **`radiance-i4r` at 4 / 0 / 0** and **`radiance-long-context` at 3 / 0 / 0** (i4r is the
  concurrency lane with higher expected traffic, so it ranks above the depth specialist). The
  dated NAMED amendment names BOTH lanes; `ACCEPTED_LOW_TIES` needs the FIVE new pairs that close
  the zero-low set (D19). Teeth unchanged: the exception is a named list, and a planted third
  non-strict trio still reddens. This supersedes the earlier 4/0/0-for-long-context value.
- **NEEDS_INFO-2 (memlock, D6/D15 → D18) — RULED: NODE DROP-IN NOW.** C06 is un-held. The route is
  an owner-executed node leg — `LimitMEMLOCK=infinity` on `k3s.service` on node `gpu`, then a k3s
  restart. **The restart rolls every pod on `gpu`, fn serving-included; the owner owns that
  window.** The repo run ships zero chart and zero node edits: the witnesses stay SPEC witnesses
  (they must still pass after the drop-in) and the `runAsUser: 0` alternative stays un-authored.
  Baseline reads before, and after: the 8 MiB warning gone and `VmLck` > 0.
- **NEEDS_INFO-4 (scrape cadence, D16 → D18) — CONFIRMED.** The per-cluster umbrella block lands
  gpu at 15s; the measured price is accepted (gpu-ai's same move: +7.4 % central ingest, 0.7 →
  3 GB/7d; gpu comparable-or-more); **gpu-ai's existing block STAYS, with no repo change to it.**
- **`plan_status: approved`.** No chunk waits on an owner decision. The owner legs that remain
  (the drop-in, the receipt runs, the Argo diff, the W7900 advertisement, the tool-calling A/B)
  are Deployment-stage and node-side acts listed in `STATE.json.deferred` — none gates a chunk.

## Gate hygiene for this plan's own artifacts

`aislop` scores these markdown artifacts' bullets as comment surface, so a `## Files in scope`
path list reads as "sentence fragments" and a fenced shell literal reads as a long comment
line. The same class covers the chunks table (markdown tables cannot wrap), the `FRICTION.md`
one-line-per-entry format that the template mandates, and inline code spans such as a shell
snippet or a brace-expanded path list, which cannot break without losing their meaning. Run 0's
own chunk files carry the same class of finding and merged green; these are genre artifacts of
the plan format, not code findings, and the CI criterion (score floor + no error-severity
diagnostic) is unaffected. Real prose in these files stays ≤100 columns and carries no trailing
whitespace (checked). `EXPLORE.md` and `RESEARCH.md` carry long table rows from their own
authors; this stage does not reformat them — the instruction is to leave them untouched.

## Final whole-plan review — 2026-12-01, CHANGES_REQUESTED (one blocking leg, everything else exact)

Solo review of the complete artifact `ba51d9788..20d880bb9` per D21 (the reviewer ran alone;
all numbers below are solo-measured on the tip tree). The seven-lane end state is verified
correct at every authority; ONE validation the plan's own `## Commands` lists rc=0 is
deterministically red at the tip, introduced by the run's last commit, and attributed nowhere.
Per the no-unattributed-red rule this is CHANGES, not APPROVE-with-a-note — the plan's quoted-reds
list is closed and T2 is not in it.

**BLOCKER — `bash tests/notes/radiance-q27-boot.sh` T2 (red at tip, 5/5 deterministic).**
20d880bb9's D21 isolation fix (`e["TMPDIR"] = str(root)` in `compose_serve_argv.run`) makes the
sandboxed serve FORM write the config at `$TMPDIR/radiance.yaml` = `/tmp/radiance-serve-XXXXXX/…`,
so the composed argv no longer reads `--config /tmp/radiance.yaml`; q27-boot T2 compares the
note block's flag/VALUE multiset against the composed argv, so the path rides the equality and
the leg reddens (`note-side {'--config /tmp/radiance.yaml': 1}, composed-side
{'--config /tmp/radiance-serve-XXXX/radiance.yaml': 1}`). Proven introduced by that commit: T2
passes (rc 0) on f0f5dbb04 and b94a0e973 with the app-template dep vendored; the fix round's only
behavioural delta is the TMPDIR line. Blast radius is exactly this leg: the runbook T2 twin walks
`facts["config"]` (path-free) and stays green; the 391-test suite is green. The note itself is
PRODUCTION-truth (a pod boots `/tmp/radiance.yaml` — TMPDIR unset) and must NOT be edited; the
re-aim is test-side (normalise the sandbox root out of the compared `--config` value, or compare
`facts["config"]` bytes and the `--config` flag token, keeping the one-block law and the planted
teeth). Repair rides the test lane, one leg; the FRICTION row attributing the side effect lands
with it. Re-run after: q27-boot full (6 ok) + the relocation/runbook twins (blast-radius pair).

**Exact measurements (all solo, PATH=$HOME/.local/bin:$PATH).** radiance suite 391 passed / 0 failed
(27.75 s); llama-swap 521 passed / 9 skipped; `receipt_gate.py --commands` rc 0, `--gate` rc 1 with
EXACTLY seven refusals; surface.sh bare 9-ok rc 0; M9 rc 0 (seven trios, two named zero-lanes,
21 rows, per-row ctx, seven pairwise-named ties, planted-collision teeth hold); roster 5-ok;
relocation 8-ok; runbook 5-ok; host-tuning 4-ok; q27-boot T1+T3–T6 5-ok (T2 = the blocker);
tp2 3-ok; amd-gpu-naming 5-ok; `helm lint` + `helm template` green for charts/radiance and
charts/llama-swap, zero `OVERRIDE_*` bytes in either render; base-umbrella render rc 0 over the
gpu values with exactly the seven radiance appNames in the charts appset and the k8s-monitoring
element carrying `scrapeInterval: 15s` at the inner alias path (zero `kind: Application` docs in
any state, per the re-aimed C07 witness); golden↔render peers byte-equal across all eight keys;
the six per-lane evidence files structurally byte-equal to the render, floors 4/3/2/1 + named 0/0;
`npx aislop ci --changes` score 100 / 0 errors / 0 warnings (163 files); `rulesync generate
--check` no-op.

**Owner-ruled end state — verified.** Fleet 5→7, all new lanes `replicas: 0` (fn stays 1); the
five-lane byte-identity holds at fleet scope (the whole `services/gpu/prod/values.yaml` diff has
exactly FOUR minus lines, all in the sanctioned q27 comment-era rewrite, zero value bytes); i4r =
pack `qwen3.8-next-flash-iqr-v4.rad`, kv `i4r`, native 262144, NO rope env, TP2 r9700 "2", 110Gi,
trio 4/0/0; long-context = same pack, `i4r`, quoted `rope-scaling: "yarn:2"` (the fleet's ONLY
rope byte and ONLY ctx divergence, 524288), TP2, 110Gi, trio 3/0/0; catalog 15→21 rows with the
two named no-cheap-queue lanes exactly, seven ACCEPTED_LOW_TIES pairs pairwise-closed with the
live `lowTieErrors` call restored; memlock ships ZERO pod-spec/node bytes (the whole-diff security
grep lands only in test witnesses and decision prose; the chart template delta is NOTES.txt only);
scrape = the gpu umbrella 15s block mirroring gpu-ai verbatim (diff-verified), gpu-ai and every
other cluster at zero diff bytes; the band = record-only, keys exactly {radiance-long-context},
floor 4, bar 8 intact for the six, zero runtime behaviour change.

**Quoted reds — hold exactly, unedited.** charts/amd-gpu 14F/23P here (calendar-shape + unvendored
app-template in a fresh checkout; the chart is zero-diff in the range); `cf160-pointers.sh` p3 still
fails on the cf-140-deleted subject (script zero-diff in the range); `surface.sh M8` rc 1 still
naming C05 — the wave widened the M8 fail TEXT honestly (FIVE→SEVEN trios) without touching the
parked arm's verdict, SKILL.md last touched pre-run (cf-160 C05), no silent fix; named in
`deferred[]` for the PR body.

**Non-blocking findings.** (1) `deferred[]` carries every owner-executed leg cold-executable
(drop-in with pre/post receipts + stop rule, U-1..U-5 + M prints, argocd diff, W7900, 84-day
plugin, tool-calling A/B, gpu-moe row) but not the chunk-level next-touch carry-overs (C04 nits
1–3, C05 pair-law proximity + band-below nit, C06 nits 1–3 + D1/D2, C07 tmp_path migration) —
they live honestly in the chunk rows and D21; folding them into one deferred[] row would make the
next test-lane touch greppable. (2) cosmetic: `ACCEPTED_LOW_TIES` carries one self-pair
(`qwen3.8-27b-radiance-i4r` × itself) that the pairwise matcher can never consult (a lane never
ties itself) — noise in the named set, next test-lane touch. (3) M8's parked-arm deferred row
could name the regeneration (SKILL.md re-pin) more explicitly for the PR body.

**Laws held simultaneously (whole-plan lens).** absent-means-absent rope (one authoring lane,
quoted, positive-both-ways boot witness); named no-cheap-queue exception (exactly two lanes, the
planted third non-strict trio reddens); pairwise tie closure (seven pairs, both-direction teeth);
fractional M truth (4.7 parses 4.7, refusals quote the log's own figure); band-is-the-only-bend
(the six unruled lanes refuse at 6.5); zero pod-spec change; single-ctx divergence; every authority
at seven — values file, NOTES, roster, acceptance note, receipt block, M9, CI steps, no home left
at five/six. No open NEEDS_INFO; every chunk row carries its verdict trail.

### Round 2 — 2026-12-01: APPROVED. The one blocker is repaired and re-proved.

Repaired in the tree (`tests/notes/radiance-q27-boot.sh` +21/−2 + the FRICTION attribution row):
a dated, narrow canon inside T2's `flag_multiset` — `--config` values only, stripping only
`^<tempdir>/radiance-serve-[^/]+/` (the harness's own `TemporaryDirectory` prefix). Probe-verified:
literal `/tmp/radiance.yaml` in → unchanged; `/elsewhere.yaml` and `/var/lib/…` pass through
untouched; non-`--config` flags untouched. Flip evidence (all solo): full script **6 ok, rc 0**;
before-state honestly reproduced — a canon-neutralised /tmp copy reddens with the EXACT round-1
multiset diff (`note-side {'--config /tmp/radiance.yaml': 1}, composed-side
{'--config /tmp/radiance-serve-XXXX/radiance.yaml': 1}`); teeth via `$RAD_Q27_NOTE` — planted
`/elsewhere.yaml` → red quoting the planted value, `--config` removed → red (note-side empty),
unmodified control → green. The note itself is byte-untouched (zero-diff; last commit 89cda4cd1,
pre-run — production truth intact). Battery re-read at the tip+repair: radiance **391P/0F** exact
(27.59 s); runbook 5-ok, roster 5-ok, host-tuning 4-ok, tp2 3-ok, amd-gpu-naming 5-ok,
relocation 8-ok, all rc 0; surface bare 9-ok, M9 rc 0; `--commands` rc 0, `--gate` rc 1 with the
seven refusals; aislop score 100 / 0 errors (163 files). Quoted reds unchanged: amd-gpu 14F/23P,
cf160-pointers p3, M8[C05] (its deferred row now names the rulesync regeneration for the PR
body). Recorded edge (accepted, non-blocking): the canon runs inside `flag_multiset`,
which both sides pass, so a note asserting a `/tmp/radiance-serve-*/…` path would canon-match —
that path class is
the harness's own artifact name, never a serving truth a note can assert; the real drift class
(the production literal moving) reddens, proven by the planted-path tooth. Round 1's three
non-blocking findings are booked in `deferred[]` (M8 regeneration wording, next-touch roll-up,
blocker attribution). **Final verdict: APPROVED — the seven-lane end state verified in round 1
stands; `plan_status: complete`.** Everything that remains is owner-executed: the memlock drop-in
window, the receipt run that closes PROVISIONAL, the Argo diff, the W7900 advertisement, the
tool-calling A/B — the landing itself (merge/PR) is owner-owned per the Hard rules.
