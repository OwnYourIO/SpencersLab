# Radiance on gpu — host prep + on-target acceptance runbook (operator-owned)

**Posture (read first).** This file is operator-run: every step is an
observation, a receipt, or an OWNER-EXECUTED command — nothing in it mutates
the cluster repo-side, and the MANDATORY step-0 gates pass BEFORE anything
radiance-shaped runs. The owner's strata scale-down/restore is an
OWNER-EXECUTED protocol (Q10 verbatim: "I will manually scale down strata
when testing and using radiance") — the exact commands are recorded here for
convenience and are never a GitOps change (Q5's letter, DECISIONS D17).
Deployment stage is unchecked on this card: the cf-143 run ships no cluster
operation; this document is the owner's one-command-away on-target round
after the ticket branch merges and ArgoCD applies it.

> **[2026-11-28 cf-160 C02 — the fleet relocated; annotate, never rewrite.]**
> The R9700s moved with the GPU VM: fn and the parked lanes now live on the **gpu** cluster (`services/gpu/prod/values.yaml`, releases `gpu-radiance*`, hop `http://gpu-radiance.default.svc.cluster.local:8000`). [2026-12-03 cf-161 D28, dated: the ROUTE FLIPPED — the llama-swap peers.radiance hop now proxies `http://gpu-radiance-i4r.default.svc.cluster.local:8000` under owner ruling (DECISIONS D28); the hop URL above stays the fn lane's own svc fact, unreferenced by the router since the flip.] Live cells below (names table, commands, URLs) re-derive to that home; the cf-143 gpu-ai-era incident records, the §D6.2 sums and the strata handshake narrative stay as written history — strata shares this node no longer (it stays APU-side on gpu-ai; its R9700 claim retires with cf-160 C04).

**Provenance.** WeKan card #143 (`cf-143-feat-radiance-replaces-strata`);
feature folder `.agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/`
— plan of record `2026-11-11-feat-cf-143-feat-radiance-replaces-strata.md`,
`DECISIONS.md` (D15–D24 + the owner Q7/Q9/Q10/Q11/Q12 rulings), `RESEARCH.md`
(cited below as `RQ<n>`, `§R6`, `R6-Q<n>`, `§R7`, `OQ<n>`,
`R6 OQ<n>` — every
reference resolves to a heading of that file), `EXPLORE.md`, `chunks/C06.md`,
`chunks/C08.md`. This file is C06 (its name/gate prose re-pointed by the C08
T-E docs sweep); the shipped values (`charts/radiance/values.yaml`,
`services/gpu-ai/prod/values.yaml`, `charts/amd-gpu/values.yaml`,
`.opencode/opencode.jsonc`) are the other numeric authority. Nothing is
quoted from the card's deployment guide — the guide's stale items are
corrected in RESEARCH's Guide-corrections table and stay corrected here.
Anything neither source answers is an `OPEN — measure` line, never a guess.

**TP2 provenance (cf-144, dated 2026-11-21).** WeKan card #144
(`cf-144-feat-radiance-tp2-expansion`, folder
`.agents/plans/2026/2026-11-cf-144-feat-radiance-tp2-expansion/`) flipped the
fn lane to tensor-parallel 2 on the second R9700: the card-doc §7 profile
(tp 2, tp-wire wht6, per-rank pool 12288, prefix tier 4096 IN, kv-resident
OUT, chunk 2048) and the claim of 2 (`amd.com/gpu-r9700: "2"`, shape A).
The memory scalar is HELD at 110 by the owner's batched ruling "Hold 110,
re-pin after the print" (cf-144 DECISIONS P11) — the DOWN re-pin to the
first-boot printed class is a POST-TP2-BOOT owner-receipt leg, and the
step-5 block plus the step-1 scalars line carry that hold. TP2-shaped
sentences added here ride the annotate-never-rewrite law; the single-card
text above and below them stays as written history.

**Ground rules.** The cluster's only input is git: ArgoCD applies everything,
no step here runs a repo-side mutation and nothing instructs applying
manifests directly with kubectl (the repo's first hard rule). Host-side
commands run on the `ai-gpu` node (Tumbleweed + k3s); every kubectl line
here is READ-ONLY (`get`, `describe`, `logs`, `top`); pod-internal checks
run through the operator's own pod access — no agent tier grants pod exec
(RESEARCH RQ3; AGENTS MCP law). The two cluster mutations in the protocol
— the strata scale-down (step 3) and restore (step 10) — are OWNER-EXECUTED
out-of-band commands marked as such; at the shipped 110 (D29) they are not a
freely reversible sequence — restore-back is the either/or step 10 states
(radiance's request must leave the node first); the sync itself is ArgoCD's
own reconciliation, never a runbook instruction line.

**Scope belt (D21/B1).** Every gate here is gpu-ai-scoped. The gpu cluster's
plugin posture — the EXTERNAL amd-gpu chart 0.22.0 at 1.31.0.9, single
naming, bare `amd.com/gpu` claims — is INTENTIONAL per the owner's B1 shield
(DECISIONS D21), not drift; it owes no gates and no sysfs research in this
runbook.

## Step 0 — MANDATORY pre-deploy gates (gpu host since cf-160 C02 — gpu-ai before it; run these before anything boots)

Nothing boots before these pass. Record every receipt in place (fill the
`[VERIFY:]` cells the way `strata-host-prep-gpu-ai.md` does); they are the
acceptance evidence trail, and several decide whether shipped values stay
correct or move by the ONE-scalar edits of step 6. The post-boot HOST-TUNING
loop — the fifteen owner-executed families (link, memlock, governor, n-gram
DIO, swap/zram, huge-pages/TTM, runtime-PM, iommu, clocks/power, …) with the
PROVEN-DONE list — lives in `.agents/notes/radiance-host-tuning.md` (C12):
the gates below stay the pre-deploy bar; the tuning note is the one-variable-
at-a-time loop AFTER the boot receipts, and the iommu/ReBAR/CWSR/ECC/zram
reads it shares with this file carry the SAME corrected posture in both.

**(a) — NAMING receipt (sysfs device+revision, BOTH R9700s).** The amd-gpu
plugin's product naming maps each card to a resource name from the MINIMAL
PATCHED `amdgpu.ids` table — the ConfigMap `charts/amd-gpu` ships and mounts
over the image's baked file (the D24 lane ruling; derivation and mechanism
verified in the §R7 round, sanitizer §R6-Q1) — keyed by the PCI (device,
revision) pair the plugin
itself reads (§R6-Q1; RESEARCH RQ3 documents the enumeration). Prove
the pair from sysfs first — the TP2 gate (cf-144 C01) reads EVERY card on
the driver bus, not one position:

```bash
for d in /sys/module/amdgpu/drivers/pci:amdgpu/0000:*; do
    printf '%s device=%s revision=%s\n' "${d##*/}" "$(cat "$d/device")" "$(cat "$d/revision")"
done
```

Expected-name derivation — match the reads against the PATCHED table rows
(the ledger at `charts/amd-gpu/values.yaml`):

| read `device` | read `revision` | card | materialized pool name |
|---|---|---|---|
| `0x7551` | `0xc0` | Radeon AI PRO R9700 | `amd.com/gpu-r9700` |
| `0x1586` | one of `0xc1`/`0xc3`/`0xc6`/`0xd1` | Radeon 8060S (Strix APU) | `amd.com/gpu-8060s` |

The TP2 expectation (dated 2026-11-21, card 2 landed): the two R9700 BDFs
read `0x7551` / `0xc0` — the 7551/C0 pair ×2, i.e. BOTH discrete cards
carry the same pair and the APU reads a carried 1586 row (the device-plugin
witness names `c3:00.0` + `c7:00.0` as the two 7551 devices and `c8:00.0`
as the APU — EXPLORE §0). Derive the names from the device reads, not from
BDF position: the pre-TP2 read expected `c4:00.0`/`c5:00.0` and enumerated
the APU-first (RESEARCH RQ3 — the nodeId-ascending class that crash-looped
the vLLM lane); card 2 shifted host enumeration, which is exactly WHY the
pair, not the position, is the authority.
The revision expectation itself is the §R6 residual this gate closes (R6
OQ1).

Then assert the POOL (the TP2 form of doc §6's re-verification law — the
same-name card joined the same pool, no table edit was needed):

```bash
kubectl describe node ai-gpu | grep -E "amd\.com"
```

Expect `amd.com/gpu-r9700: 2` AND `amd.com/gpu-8060s: 1`. The bare
`amd.com/gpu` key reads PRESENT AT COUNT 0 — kubelet retention of the
pruned single-naming advertisement (§D2.2), not a capacity-absent signal:
read it as 0, never as "missing". A NONZERO bare capacity means a
gate-(a) fallback fired → decision tree below, step 0.

**Fallback trap + decision tree.** A (device, revision) pair the MINIMAL
patched table does not carry — by construction that is every pair beyond
this node's two cards' ten rows — lands THAT card under the bare
`amd.com/gpu` name (§R6-Q4's gate list, item a; RESEARCH RQ3 names the
reserved fallback). The pair is silently downgraded, the pod claiming the
named pool then never schedules. If a card reads a name you did not expect,
this is a decision tree, not a bug hunt — the owner's on-target call, two
sanctioned remedies:

- **Pin the claim by the materialized name**: one git edit moves the claim
  lines to the names the node ACTUALLY advertises (radiance's `requests`/
  `limits` in `charts/radiance/values.yaml`, llama-swap's gpu-ai overlay in
  `services/gpu-ai/prod/values.yaml`) — the flip list stays as-is.
- **Fix the table**: change what produces the names — add the actual
  (device, revision) row to the patched `amdgpu.ids` ConfigMap in
  `charts/amd-gpu/values.yaml` (git edit, then the receipts re-run; the
  rows' product string is what the sanitizer turns into the pool name,
  §R6-Q1). A bare-claiming node makes every named claim Pending, so this
  remedy must land before step 2 is called a pass.

Do NOT improvise a third path (hostPath env tricks would re-privileged the
pod against the Q7 ruling). Record the reads either way.

**(b) — request-sum receipt (the Pending-by-design gate).** Node allocatable
is ~125.08 GiB (RESEARCH RQ3, live S14 read). Sum the resident requests
against the new pod:

```bash
kubectl describe node ai-gpu | sed -n '/Allocated resources/,/Events/p'
kubectl -n default get deploy gpu-ai-llama-swap-strata \
  -o jsonpath='{.spec.replicas} {range .spec.template.spec.containers[*]}{.name}={.resources.requests.memory} {end}'
```

The shipped arithmetic (`charts/radiance/values.yaml` comment, restated at
the C12 value: `guaranteedMemoryGi: 110` — the owner ruling "110 GiB (your
figure)", D29): strata UP — radiance Guaranteed 110 + strata's 64Gi REQUEST
(its limits are 110Gi — requests are what schedule) + router and system
≈ 6.3 → 110 + 64 + 6.3 = 180.3 > 125.08, so a radiance pod beside a LIVE
strata sits Pending with "Insufficient memory" — that is the DESIGNED
handshake of the owner's manual scale-down protocol, loud and safe, never a
bug to fix by shrinking the chart (the 64-era 64+64+4=132 pair died with the
scalar; the handshake now INVERTS — at a scheduled 110, strata's
restore-back can never co-reside). Strata DOWN: 110 + router 4.125 + system
floor 1.158 = 115.28 ≤ 125.08 → it fits, 9.80 GiB free (§D6.2's exact live
terms; engine rule 110 − 71.04 printed = 38.96 ≥ 4). Radiance scheduling
REQUIRES step 3. Record the actual allocatable figure in place.

The TP2 claim side (cf-144 C01 dated addition — the memory terms above are
UNCHANGED, the scalar is HELD at 110 through the flip, P11): fn now asks
`amd.com/gpu-r9700: 2` — TWO of the node's two cards — so a second
radiance pod (the q27 lane) cannot schedule while fn is UP even though the
pool doubled: blocker (a) moved from pool CAPACITY to claim MATH, and the
swap law (fn DOWN first) survives as that claim math. Beside-fn stays
RAM-dead too at the held value: 110 + q27 24 + router 4.125 + system 1.158
= 139.3 > 125.08.

**(c) — GID resolution.** `/dev/kfd` and the render nodes decide the
service-block extension question:

```bash
getent group render video kfd
ls -l /dev/kfd /dev/dri/
```

Expected: this node's `/dev/kfd` and `/dev/dri/renderD*` are group **486**,
mode 660 (RESEARCH RQ3, live-verified; the GID-486 witness). The chart ships
`supplementalGroups: [486]` on that finding. Decision this receipt closes:
if the render nodes the plugin injects turn out to need a group BEYOND 486
for the dedicated UID, that is the one-edit `supplementalGroups` extension
through the service overlay (Deferred line) — record the groups, do not
pre-edit.

**(d) — memlock / nofile posture.** k3s inherits the systemd default:

```bash
systemctl show k3s -p LimitMEMLOCK -p LimitNOFILE
```

Expected receipts: `LimitNOFILE=1048576` — the k3s unit already sets 1M, no
drop-in owed (RESEARCH RQ3; the fd risk is llama-swap-CHILD only, and this
lane is a peer). `LimitMEMLOCK` unset → 8 MiB default: the card-path pins are
driver-locked user memory NOT charged to the ulimit; only the io_uring rings
are, and rings count per UID — the pod's dedicated runAsUser 65532 gets a
fresh 8 MiB budget (the llmkube/dsluo precedent, RESEARCH RQ3; the lab's own
strata pod pins ~100+ GiB arena on the same default, live RSS 73.9 GiB /
workingSet 109.05 GiB). Posture: SUPERSEDED 2026-12-01 by the dated
correction below (owner ruling D18) — at authoring time the drop-in read
as optional insurance for every lock; the ruled route is in that block.
The `k3s.service.d`
`LimitMEMLOCK` drop-in is OPTIONAL insurance — host-side, owner's lane, and
explicitly not a repo change. Post-boot re-read: inside the running
container (operator's own access) `grep -E 'Max locked memory|Max open
files' /proc/1/limits`.

[2026-12-01 cf-161 C06 DATED CORRECTION (cf-161 RESEARCH round 2 — the
R2.x block in that ticket's RESEARCH.md; owner ruling D18) — the memlock
posture above is SUPERSEDED, one link per hop; the text is kept as
written history and the card-path truth inside it stands:

- What round 2 settled: the kernel still exempts a CAP_IPC_LOCK holder
  from RLIMIT_MEMLOCK at the node's 7.3 line, but the serve process does
  NOT hold the cap — containerd v2.3.4 clears the ambient set and the
  execve into uid 65532 clears the permitted/effective sets
  (capabilities(7)) — so the 8 MiB soft limit really bites. The io_uring
  half of the rationale above is retired (rings are not charged on
  kernels carrying b59cabf9b4ac, present at v7.3) and the "fresh 8 MiB
  budget per UID" reading conflated the per-UID usage counter with the
  process soft limit that is the ceiling. What actually failed is the
  SWAP-LOCK (the engine's mlock2 over the pinned range; it warns once per
  process, so a second refused range prints nothing); the card-reachable
  DRIVER pin measures GOOD, and the KV host mirror admits with
  mlocks = false — no lane boot or capacity figure reads memlock. Same
  chain, same hops, in radiance-host-tuning.md §2: the two docs answer
  as one.
- RULED route (D18): the OWNER-EXECUTED node drop-in — a
  `k3s.service.d` drop-in with `LimitMEMLOCK=infinity`, daemon-reload and
  a k3s restart. BLAST RADIUS, verbatim and load-bearing: the restart
  ROLLS EVERY POD ON NODE gpu, fn serving-included — scheduling that
  window is owner-owned. It is a node act and stays outside the repo:
  this run ships zero chart and zero node edits, and the SPEC caps
  (drop-ALL + IPC_LOCK on every release the chart renders) stay exactly
  as rendered — the caps witness reads the SPEC and must still pass
  after the leg.
- PRE-LEG BASELINE (owner-executed, read-only, taken BEFORE the
  drop-in):

  ```bash
  cid=$(crictl ps --name radiance -q | head -1)
  pid=$(crictl inspect "$cid" | python3 -c \
    'import json,sys;print(json.load(sys.stdin)["info"]["pid"])')
  grep CapEff /proc/$pid/status                       # bit 14 = CAP_IPC_LOCK
  grep 'Max locked memory' /proc/$pid/limits          # soft AND hard
  grep VmLck /proc/$pid/status
  grep '^Locked:' /proc/$pid/smaps_rollup
  cg=$(awk -F: '$1==0{print "/sys/fs/cgroup"$3}' /proc/$pid/cgroup)
  grep unevictable $cg/memory.stat
  wc -l /proc/$pid/maps; cat /proc/sys/vm/max_map_count
  ```

  On the round-2 hypothesis these read: no bit 14 in CapEff, 8388608
  soft/hard, zero VmLck/Locked/unevictable — the read is what turns the
  hypothesis to fact. STOP rule (RESEARCH round 2): CapEff WITH bit 14
  and VmLck at zero means the rlimit is not the cause — report before
  taking the leg.
- POST-LEG ACCEPTANCE (after the drop-in and the restart): the
  `RLIMIT_MEMLOCK is 8.00 MiB` boot warning must NOT reappear AND VmLck
  on the serve process must read > 0. Those two lines — not a git diff —
  are the acceptance of the owner's leg: the raise lives host-side,
  invisible to the repo by construction. This is also the record of why
  no CI check can witness it.
- D33-WAVE PRE-LEG (2026-12-05, owner-executed read at the radiance-i4r
  lane's post-sync boot — the wave moved the n-gram table into RAM): the boot
  must echo the placement line with ram, show NO mlock2/RLIMIT refusal lines,
  cost +12-40 s over the disk-era class, and read VmLck at GiB scale on the
  serve process — that GiB-scale VmLck IS the D18 node drop-in's receipt
  (the drop-in landed; its acceptance is no-warning plus pinned-GiB —
  EXPLORE §D32 epoch B).
  [2026-12-05 dated rider, EXPLORE §D34: this PRE-LEG had NO SUBJECT at
  the 23:05Z saturation event — the running pod booted 22:03Z on the
  PRE-D33 disk/110Gi shape (the D33 wave was pushed 23:19Z, branch-only;
  ArgoCD renders only synced revisions, so the ram shape never deployed).
  The D18 half DID read live and PASSED: memlock unlimited, zero
  mlock2/RLIMIT refusals, 61.51 GiB pinned by the serve process with node
  Unevictable 61.53 GiB corroborating. The next sync carries D33 + D34
  together — the PRE-LEG read runs there (seqs 8 rides the same wave).]
  [2026-12-05 cf-161 D35 dated rider — the honest consequence: the flip
  moved the default-boot identity to radiance-long-context (i4r replicas
  1 -> 0), so with i4r at 0 the D33 ram PRE-LEG STILL has no subject —
  the ram/120Gi shape boots only if the owner scales i4r up manually.
  The next sync boots LONG-CONTEXT; its boot expectation list: (1) the
  placement line echoes disk (authored), NO ram echo anywhere; (2) zero
  mlock2/RLIMIT refusals and GiB-scale VmLck — the D18 receipts read on
  any lane; (3) the rope line echoes yarn:2 and the 524288 window prints
  — this lane's first default-boot print also feeds the U-2/U-3 asks;
  (4) `--max-num-seqs 4` echoes with its auto-derivatives consistent
  (queue line 8x4=32, --max-n 8 at its floor, checkpoint slots auto 9/seq
  = 36, print-adjudicated); (5) the M print reads against the lane's own
  bar 4 — the predicted ~4.2 CLEARS it (the G2 [4,8) shortfall window is
  pre-D35 bar-8-era record); (6) boot duration in the disk-era class,
  not the ram +12-40 s class. The ram PRE-LEG stays open until an owner
  i4r scale-up (the (seqs 8...) phrase above is same-day era record —
  D35 moved both class lanes' envs to authored 4).]
  [2026-12-05 cf-161 D36 owner ruling dated rider — the RAM era for this
  lane's boot list. This lane now authors `RADIANCE_NGRAM_PLACEMENT` ram and
  pairs 120Gi/120Gi, so it IS the ram PRE-LEG's first subject (the "no
  subject" and "stays open until an owner i4r scale-up" sentences above are
  the pre-D36 record): the fleet's first ram boot runs at the DEFAULT boot,
  not at a manual scale-up. Six points, re-authored; the D35 list above stands
  as the disk-era record, and its "echoes disk, NO ram echo anywhere" and
  "boot duration in the disk-era class" points close here:
  (1) the placement line echoes ram — `I placement: n-gram table (47.68 GiB)
  ram: as asked`, with the argv echo `--ngram-placement ram` and its sub-line
  `the table is 47.68 GiB: as asked`;
  (2) the load line the disk class NEVER prints — `I placement: n-gram table
  copied into locked memory, 47.68 GiB in NN.N s` — and that `NN.N s` IS the
  +12-40 s receipt;
  (3) zero mlock2/RLIMIT refusals, `memlock unlimited` and GiB-scale VmLck on
  the serve process — the D18 receipts, read on the lane that boots by
  default; the same `system` line is this lane's band receipt and must read
  `cgroup memory 120.00 GiB`;
  (4) GiB-scale pin — `pinned by this process ~93.8 GiB` (the disk-era i4r
  print read 61.51), corroborated node-side by `Unevictable ≈ 94`; the
  `/proc/$pid/VmLck` read stays an owner leg (no agent exec);
  (5) the slots line reads `auto: 40 linear-state snapshot(s) of 112.73 MiB in
  pinned host memory (4.40 GiB) … 10 a sequence for --max-num-seqs 4:
  geometric-backoff keeps 9 for a 524288-token session at a 4096-token
  interval` — the D35 list's `auto 9/seq = 36` was WRONG for this lane, it is
  the 262144 ladder (EXPLORE §D36 replays the ladder against the live print);
  keeps 9 / per-seq 10 / 40 slots is the corrected triple. The rope line
  (`yarn:2`) and `--max-model-len 524288` still feed the U-2/U-3 asks;
  (6) the M print reads against this lane's own bar 4 — the predicted ~4.2
  CLEARS it and the wave does not move it (the ram table is host-side; the
  device KV pool and its predicted ~4.2 are unchanged).
  ORDER (U-39, owner leg): the placement gate wants ~94.3 GiB of node
  MemAvailable while the pre-sync node still carries i4r's ~61.5 GiB pin
  (guest MemAvailable ~83.65 GiB at the scout read) — take i4r DOWN, read
  MemAvailable >~ 100 GiB, THEN let this lane boot; otherwise expect exactly
  ONE CrashLoop cycle of `E --ngram-placement ram: the n-gram table (47.68
  GiB) cannot be held in memory as a locked copy` on the lane the
  fleet-default id routes to (it self-heals on the retry, and the retry window
  is a visible routing gap). Full forensics: EXPLORE §D36.]
   [2026-12-06 cf-161 D37 owner ruling dated rider — the cap step 4 -> 3 on
   both capped lanes re-authors the seqs-dependent digits of the six points
   above; points (1)-(3) do not move (the placement echo, the locked-memory
   load line and the refusal/VmLck/`cgroup memory 120.00 GiB` band reads are
   all cap-blind), point (4)'s pin figure shifts only through the store term
   below, and the cap rides points (5) and (6):
   (5') the slots line now expects `auto: 30 linear-state snapshot(s) of
   112.73 MiB in pinned host memory (3.30 GiB) … 10 a sequence for
   --max-num-seqs 3: geometric-backoff keeps 9 for a 524288-token session at
   a 4096-token interval` — keeps 9 and per-seq 10 are WINDOW-driven and
   unchanged, the COUNT is what the cap moves; the 40-slot / 4.40 GiB shape
   above is the seqs-4-era read, and the pin expectation follows the smaller
   store to ~= 92.7 GiB where point (4) prices ~93.8 (the `cgroup memory
   120.00 GiB` band receipt and the >= 4 GiB PIN law are unaffected — the
   slack only widens);
   (6') the queue derivative is 8 x 3 = 24 with --max-n at its floor 8, and
   the M print reads against this lane's own bar 3. DECISIONS D37 words the
   expectation as a ~3.x-class print against that bar; the §D36 pool-side
   figure (~4.2) is cap-blind, so the two readings differ only in the class
   they expect — either way the print CLEARS the moved bar, and the print,
   never this list, is the authority (PROVISIONAL stays open until the
   owner's dated act). The U-39 drain-first order and both co-boot laws
   above are unchanged by this wave.]
   [2026-12-06 cf-161 D38 owner ruling O2 dated rider — the park-tier
   raise re-prices the tier and pin rows only: this lane's
   `RADIANCE_PREFIX_CACHE_MIB` moves 16384 -> 30720 (DECISIONS D38 — 10
   offloaded sessions; the live boot printed `I kv tiers: ... 16.00 GiB,
   509848 entries, 2039392 tokens of context` and the scout read those as
   the CURRENT-boot live receipt — they stand here as dated live reads,
   never erased). Forward expectation, print-adjudicated: the `I kv
   tiers:` line reads ~(28.00-30.00 GiB, ~955,800 entries, ~3,823,000
   tokens) and the pin lands in the ~102 GiB class (the live 88.19 +
   ~14; the >= 4 GiB PIN slack sits ~17.8 — it only has to stay clear of
   4, the UNTOUCHED 120Gi pair funds it, gate demand 77.87 + T ~= 107.9
   against the 128.05 lane-less print). Points (1)-(3) and (5)-(6) do not
   move: the tier byte is host-side, the store stays the engine-auto 30
   slots (--checkpoint-slots has NO FORM arm and none was commissioned —
   EXPLORE §D38; U-42 ruled tail-recompute returns ACCEPTED beyond the
   park ceiling), and the boot print remains the authority for every row
   here.]
- The in-pod twin above stays right: for the card pin the no-charge
  truth stands untouched; for the swap-lock, /proc/1/limits now reads
  "capability requested, inert in this pod shape, the 8 MiB soft limit
  really bites".]

**(e) — classic host gates (the rig checklist).** Engine-side verification is
built-in — the STARTUP REPORT prints BAR size, per-hop link widths,
ttm.pages_limit, cwsr_enable, memlock limits, cgroup limits and swap usage,
and `/diagnostics` re-reads live (RESEARCH RQ3) — but these host reads come
first:

| Check | Command (on the node) | Gate / record |
|---|---|---|
| ReBAR / BAR0 | `lspci -vv -d 1002:7551 \| grep -E "Region 0"` per card | TP2 gate (doc §10 item 1): the printed window must read size=32G on BOTH cards (per-card receipts — P2P needs the large BAR; at TP1 the no-ReBAR tax was only 0.4–1.8% decode, it is "critical only for TP2") — `[VERIFY: printed Region 0 size per card]` |
| P2P kernel config | `zcat /proc/config.gz \| grep -E "CONFIG_(HSA_AMD_P2P\|PCI_P2PDMA)"` | both `=y` (or `=m` loaded) — the TP2 card↔card P2P path wants both (doc §10 item 2, RESEARCH RQ3); record what is in effect — `[VERIFY: config lines]` |
| P2P bandwidth | `rocm-bandwidth-test` on the node (owner-run, card↔card) | the P2P witness sampled UNDER LOAD — expect the switch-fabric class ~13.4 GB/s symmetric (RQ4 direction-only; the guide's precise switch numbers stay UNVERIFIABLE, do not quote them); the host-memory mailbox fallback is the engine's own probe-and-fallback and costs only decode noise / prefill −2–10% — `[VERIFY: bandwidth table]` |
| CWSR | `cat /sys/module/amdgpu/parameters/cwsr_enable` | must read `1` — the engine REFUSES startup otherwise (RESEARCH RQ3) |
| ECC off | `cat /sys/module/amdgpu/parameters/ras_enable; cat /sys/class/drm/card*/device/mem_info_vram_total` | expect `0` and `34208743424` bytes = 32,624 MiB (~31.86 GiB usable — the ECC-off recovery, RESEARCH RQ3) |
| iommu | `cat /proc/cmdline` | CORRECTED GATE (C12/§D6.6 — the old C06 line expected `iommu=pt`; the gate was WRONG, not the host): `amd_iommu=off` is the proven working posture for this engine's host-staging path (`dma copy lists` ACTIVE on DMA engine 0; no RCCL in radiance; the strata trio carrier strata-host-prep-gpu-ai.md §1.2) — record which is in effect; re-verify `rocm-bandwidth-test` + `HSA_AMD_P2P`/`PCI_P2PDMA` before any TP2/P2P experiment. Side effect: off also bars the NPU driver (`amdxdna … Running without IOMMU not supported`) — the owner's fact, their call, no radiance action |
| zram | `cat /proc/cmdline; zramctl` | `systemd.zram=0` is the real lever — masking the generator units RE-ENABLES zram (RESEARCH Guide-corrections); expect no active zram devices |
| swap | `swapon --show` | expect empty — swap-off/zram-off is the pinned-RAM discipline; the pod's containment is its cgroup ALONE (the 110Gi pair, C12/D29; [2026-12-05 cf-161 D32/D33, dated: the steady i4r lane pairs 120Gi since the RAM-placement ruling — the cgroup-is-the-only-containment law this states is unchanged] [2026-12-05 cf-161 D36, dated: the default-boot long-context lane pairs 120Gi too since its own RAM-placement ruling, so both 110+-class lanes now ride a 120Gi cgroup — law unchanged]; strata's own cgroup-is-the-only-containment law). The engine's shared-memory tier ships capped at 2Gi emptyDir (chart `shm` block) — no host action |
| O_DIRECT (ngram disk tier) | `dd if=/dev/zero of="$(ls -d /var/lib/rancher/k3s/storage/*llama-swap* \| head -1)/.odirect-probe" bs=1M count=8192 oflag=direct && rm -f "$(ls -d /var/lib/rancher/k3s/storage/*llama-swap*)/.odirect-probe"` | the disk ngram tier REQUIRES an O_DIRECT-capable fs and the rig checklist wants ≥5 GB/s class (RESEARCH RQ1/RQ3) — record the MB/s; `[VERIFY: dd result]` |
| claim free space | `df -h "$(ls -d /var/lib/rancher/k3s/storage/*llama-swap* \| head -1)"` | ≥120 GiB free on the 500Gi claim before the 113.60 GiB pack stages (plan arithmetic; RESEARCH RQ0 pack bytes) [2026-11-28 cf-160 Q11: superseded-for-gpu — the relocated fleet stages into gpu's EXISTING 300Gi claim, the stay-300Gi owner ruling with the headroom risk accepted (U-3 first-refetch observation; expansion a later owner option); the 500Gi figure is the gpu-ai-era claim] |
| kernel pin | `uname -r` | lab sits at 7.3.0-1-default; the 7.3.3 `mem_info_vram_vis_total` regression is a CAUTION — re-check this gate before adopting any 7.3.3+ snapshot (RESEARCH Guide-corrections) |

The pinned-RAM ceiling all of this rides on: RAM − RAM/64 − 1.5 GiB ≈
**120.6 GiB** on this host (README-verbatim formula, RESEARCH RQ1).

## Step 1 — Names block + pin ledger (no placeholders)

| Name / pin | Value |
|---|---|
| Node / namespace / release | `gpu` / `default` / `gpu-radiance` (Deployment + Service carry the release name; gpu home since cf-160 C02 — was `ai-gpu` / `gpu-ai-radiance`) |
| Served id (single authority, D7) | `qwen3.8-flash-next-radiance` — plus the wire-siblings `-urgent` / `-low` sharing the modelID (catalog rows, C05) |
| Peer URL (the ONE client route) | `http://gpu-radiance.default.svc.cluster.local:8000` — no `/v1` suffix (request paths append verbatim; the gpu-ai host was the pre-move route) [2026-12-03 cf-161 D28, dated: the LIVE proxy behind the fleet-default id is now `http://gpu-radiance-i4r.default.svc.cluster.local:8000` — same port, same no-/v1 law (owner ruling, DECISIONS D28); the fn svc URL this cell names is the lane's own address, unreferenced by the router since the flip. This cell's exact fn string is the radiance-runbook guard's needle — it stays as record, do not remove] |
| Public chain (through llama-swap only) | `https://llama.spencerslab.com/v1` |
| GPU pools (product naming on BOTH clusters since cf-160 C01 lifted D21's shield; gpu-ai flipped at cf-143 C08) | radiance claims `amd.com/gpu-r9700` (the patched-table name, D24; at TP2 the claim COUNT is 2 — cf-144 shape A: one pod, both cards); gpu-ai's llama-swap claims `amd.com/gpu-8060s`; bare `amd.com/gpu` carries **zero capacity** there (§D2.2 kubelet retention: the key sits at 0 after the single-naming plugin was pruned — "absent" was the wrong word; the claim carrier moved per-cluster, C10/D26) — a stray bare claim on gpu-ai is still Pending-forever, the scheduler text literally `Insufficient amd.com/gpu`, loud by design |
| Shipped sizing scalars | `guaranteedMemoryGi: 110` (C12/AC1 — the owner ruling over D28's 96; the live receipt that moved it: the engine printed `pinned by this process 71.04 GiB` vs the old 64.00 cgroup; cf-144 P11 2026-11-21, annotate-never-rewrite: the TP2 flip HELD this scalar — the DOWN re-pin to the first-boot printed class is a POST-TP2-BOOT owner-receipt leg and this line re-pins only when that print exists) / `hostPoolMib: 12288` per rank at TP2 (2×12288 MiB ≈ 24 GiB pinned; the single-card era read 43000) [2026-11-30 cf-161 R5: 2.4.1 reads ONE model-total knob — the single source is now the lane env `RADIANCE_HOST_POOL_MIB: 24576` (= 2 × 12288, the same ruling restated as the total; the step-5 witness carries it, the derivation is documented there)] / `maxModelLen: 262144` / `maxNumSeqs: 8` / `tp: 2` (`charts/radiance/values.yaml` — the ladder moves these, one scalar per rung; cf-144 dated annotation 2026-11-21 — that tail is TP1-era scope: the live ladder rungs are pool/ctx/prefix-tier, `tp` is now a ledgered SHAPE constant, not a rung, and `guaranteedMemoryGi` ships HELD at 110 until the post-boot print (P11)). **[2026-11-23 C02 follow-up, re-pin wave — the context scalar moved 200000 → 262144 with the C02 ruling wave (D5/D9 for this fn lane; PROVISIONAL until the C04 receipt close, D8): the pre-C02 line read `maxModelLen: 200000`; the scalar now rides the `RADIANCE_MAX_MODEL_LEN` lane env (D43 re-aim), so this figure tracks the env, not the chart.]** **[2026-12-01 cf-161 C01 (D3): this figure is per-lane env data — every lane authors its own `RADIANCE_MAX_MODEL_LEN` and the cf-161 ruling admits two contexts on one pack, so this cell records the five shipped lanes' fact, not a fleet constant; a lane of another context carries its own.]** |
| Engine image | `docker.io/stilldeadcode/radiance:2.12.0` — amd64 IMAGE-MANIFEST digest `sha256:492916619739d14bfa5fb972c5e6a87f0d8e0637e65044f7b3daf2873d4460e8`, and at this tag the image is SINGLE-PLATFORM: the tag resolves STRAIGHT to that manifest (layer 517,790,285 B), so no tag INDEX pairs with it — the manifest-list wrapper form ended at the D58 pair; which-is-which per RESEARCH RQ0, llmkube pins the manifest form. **[2026-11-30 cf-161 C02: Q1 pin-trio re-anchor — tag and both digests are the 2.4.1 trio, re-verified live against the registry (Docker Hub index + amd64 manifest, 2026-11-30); the 1.17.0-era pair `sha256:6fb0e99b…5330` / `sha256:c2acbaa3…7100` retired with the tag, recorded here as history, naming no ledger — the chart's values ledger is the pairing authority the T3 arm mirrors]** **[2026-12-07 cf-161 D39-A, dated: owner ruling A moved this pin 2.4.1 -> 2.6.0 fleet-wide — the q27 first boot failed `shape this kernel does not serve` (2-plane dflash weights vs host avx kernels, RESEARCH round 6); the row re-anchors to the 2.6.0 trio READ from the chart's values ledger (the pairing authority this row mirrors — Docker Hub read 2026-12-07 [S16]); the 2.4.1 trio `sha256:31011253…831f` / `sha256:35eeee19…7db7` retired with the pin, CLOSED provenance, recorded here as history, naming no live ledger]** **[2026-12-08 cf-161 D44, dated: owner ruling moved this pin 2.6.0 -> 2.7.0 fleet-wide so the parked q435 lane can boot (RESEARCH round 10: 2.7.0 closes both gfx1100 kernel gaps — the trellis MoE row and the gqa8/bs4 gated-attention row — upstream #989 same-file boot); this row re-anchors to the 2.7.0 trio READ from the chart's values ledger (Docker Hub index + amd64 manifest, re-verified live 2026-12-08); the 2.6.0 trio `sha256:faa9d6fd…f8f6a` / `sha256:b613c282…a39c4e` retired with the pin, CLOSED provenance, recorded here as history, naming no live ledger]** **[2026-12-10 cf-161 D58, dated: owner ruling ("retire a patch of ours, I think go up to 3 with mtp, and update to 2.8.0, may be others") moved this pin 2.7.0 -> 2.9.0 fleet-wide — EVIDENCE OVERRODE THE 2.8.0 TARGET: the #1038 libr3d hc_write_read_bf16 row that the ruling's retirement waits on is source-absent at v2.8.0 and source-present at v2.9.0 (r3d_rows.cpp:3247), and the #949 decode/prefill logit fix is measured at 2.8.0 chain-forward (AUDIT-949); no (h128, gqa 8, i8) windowed drafter row in either tag, so the q435 spec byte stays 0 and its hc env entry retires at this pin; this row re-anchors to the 2.9.0 trio READ from the chart's values ledger (Docker Hub index + amd64 manifest, re-verified live 2026-12-10, tag pushed 16:35:48Z); the 2.7.0 trio `sha256:f5f8d668…a890` / `sha256:bb04d773…4a14` retired with the pin, CLOSED provenance, recorded here as history, naming no live ledger]** **[2026-12-22 AD-437 RQ6, dated: owner directive (DECISIONS :55, shipped by the C15 fleet bump) moved this pin 2.9.0 -> 2.12.0 fleet-wide — owner-ordered, which outranks the never-hand-bump default (it governs agent-initiated bumps) and supersedes the renovate lane's own 2.12.0 PR (REPORT class, no repo reaction); no rider bracket sits between D58 and this line because the byte drifted stale two eras deep under the riderless renovate bumps 2.10.1/2.11.0 (RESEARCH R2 [R17]); TRIGGER: the RDNA3 lattice PRs #1442/#1443 (closed 2026-12-20 as manually merged — an API blind spot, [R1][R2]) plus the rotated-KV TP2 engine fix the glimmer i4r TP2 lane needs shipped only in 2.12.0 (released 2026-12-21T20:14Z, [R9]); this row re-anchors to the 2.12.0 digest READ from the chart's values ledger (Docker Hub tags API + registry manifest re-read 2026-12-21, [R10] — single-platform, hence no index digest at this tag); the D39-A single-composing-site law holds, so one byte moves every radiance lane's template and the next sync rolls each release onto 2.12.0 — the UP swift-tp1 lane included, the owner accepting that fleet-wide roll in the ruling, each lane's boot print adjudicating; the 2.9.0 pair `sha256:e89e74c1…df13` / `sha256:cd312e7a…58ca` retired with the pin, CLOSED provenance, recorded here as history, naming no live ledger]** |
| Plugin image | `docker.io/rocm/k8s-device-plugin:1.31.0.12` — amd64 digest `sha256:6437c74f6566e5d11c20c42369fca7194315943aea91f7bd6c98de1b19caf117` (`charts/amd-gpu/values.yaml`, §R6-Q5's verification receipts; the chart is first-party app-template since C08/D23 and ships the patched `amdgpu.ids` ConfigMap per D24) |
| Patched table | the `amdgpu-ids` ConfigMap in `charts/amd-gpu/values.yaml` — 10 data rows (1 renamed 7551/C0 `r9700-1` row + 9 carried 1586 rows), rows spliced from the fetched v1.31.0.12 baked file (authority `sha256:382ef0d5282fd8f5c17872c9f3641518d08a93e8c8e12b190e37005d48f3b1fa`, recorded in the test fixture header) |
| Pack | `/models/radiance/qwen3.8-next-flash-iqr-v4.rad` — 113.32 GiB (121,678,372,864 B), lfs `sha256:25aff8c950f4b823bc8b77c8184ed48827cb47058ffce08ae2c83b12e021fea0`, ungated (registry tree API, LFS pointer — re-verified 2026-11-30; the provenance method stays RESEARCH RQ0's); staged on the shared `llama-swap` 500Gi claim [2026-11-28 cf-160 Q11: superseded-for-gpu — the pack stages on gpu's EXISTING 300Gi claim (stay-300Gi owner ruling, accepted headroom, U-3 observation); the 500Gi size and the strata co-residency on that shared claim are the gpu-ai era] [2026-11-30 cf-161 C02, ruling R3 pack swap: the 1.x trunk `qwen3.8-next-flash-fp8-iq4r-moe.rad` (113.60 GiB, 121,969,901,568 B, lfs `sha256:0af5e962…4d20`) is startup-REFUSED on 2.4.1 and retired — its byte and size stay recorded here as history, naming no live ledger; every lane's service ledger carries the iqr-v4 trio and the step-4 receipt compares against it] |
| Peer route constants | `timeouts.responseHeader: 1800` (absorbs the cold-load class), `connect: 30`, set-if-undefined floor `"priority?": 5` (`services/gpu-ai/prod/values.yaml` peers.radiance, C04 evidence file) [2026-11-28 cf-160 C02: the home moved — these constants ride `services/gpu/prod/values.yaml` peers.radiance now (the gpu render carries the same 1800/30 + floor 5); the gpu-ai path above is the pre-move home] |
| Strata (stays live, Q5) | Deployment `gpu-ai-llama-swap-strata` — request 64Gi/8 cpu, limit 110Gi; runner route `gpu-ai/qwen3.8-flash-next-strata-q4` |

> **[2026-11-22 C06 — the Strata row above is landing-era; annotate, never
> rewrite.]** Three moves since: strata carries a REAL claim (1 of the pool of 2) and
> parks at `replicas: 0` in the same wave (this ticket's D17 answering OQ-K —
> the "stays live" half is superseded, the MoE bring-up order takes its place); the
> gpu-ai overlay mirrors its memory REQUEST to the 110Gi ceiling (the pod classes
> Burstable — cpu requests 8 with no cpu limit, per the D44 correction of the earlier
> "Guaranteed" label); and the runner route moved — the hourly-loop literal is
> `gpu-ai/qwen3.8-flash-next-radiance` since the 2026-11-22 ruling (chain cf-106
> OQ-14 → 2026-11-09 strata-q4 → 2026-11-22). The five-claimant roster and the
> combination table live in `.agents/notes/radiance-multi-instance-roster.md` — the
> single prose authority.
>
> **[2026-12-01 cf-161 C04, dated — "five-claimant" above is the landing-era
> count; annotate, never rewrite.]** The authority has since re-frozen twice:
> SIX claimants at the cf-161 C03 rework round (strata exited, `radiance-i4r`
> joined) and SEVEN with this wave, when `radiance-long-context` landed as the
> flash family's depth lane — the fleet's second served context (524288 via the
> YaRN x2 rotary override, every other lane still at the trained 262144). Read
> every per-combination cell there against the two pools and the per-lane
> context; the roster note carries the dated corrections.
>
> **[2026-12-08 cf-161 D40, dated — the count is EIGHT now, same law.]** The
> roster authority re-froze a third time with the eighth release, `radiance-q435`
> (Qwen4-35B-A3B TP1 on the single-card W7900 pool, its native 1048576 window —
> the fleet's THIRD served context). Two cells of this note's own arithmetic are
> unchanged by it and one is not: the pool still holds three TP1 claimants
> against one card, so the at-most-one-UP rule per pool is what governs, and the
> q435 lane ships at replicas 1 by the owner's dated boot-now ruling — the fleet's
> only exception to the resting-lane law, which the note records as an exception
> and not a new default.
>
> **[2026-12-08 cf-161 D42, dated — that exception is CLOSED; the lane is PARKED.]**
> The bracket above is the boot-now day's record. `radiance-q435` now rests at
> `replicas: 0`: its receipt boot printed the refusal — the loaded kernel libraries
> have no gfx1100 row for this model's trunk op forms and the published image bundles
> no gfx1100 target, so no byte in git boots it on that card at 2.6.0 (DECISIONS D42;
> U-58 watches upstream). Nothing in this note's runbook steps changes: booting a lane
> is still an owner scale act and its boot print is still the receipt, the pack stays
> staged so a scale-up downloads nothing, and the census is back to ONE release booting
> by default (`radiance-long-context`) with SEVEN of EIGHT at 0.

Digest pairing law: each ledger digest above appears 1:1 in its chart
(`charts/radiance/values.yaml`, `charts/amd-gpu/values.yaml`) beside the
`# renovate: datasource=docker` pin comment, or — for the patched-table
authority — in its test-evidence fixture header; runbook, chart ledger and
renovate pin pair the same way at every retarget; a digest retarget is a
DECISIONS line, not a drive-by (D2 posture; tag-rebuild caution on record).

## Step 2 — Flip-wave watch (post-merge, the naming receipts b–d)

The merge makes ArgoCD apply the flip wave: C07's naming commit plus C08's
first-party conversion land on main together, so one sync (1) retires the
old plugin DaemonSet and creates the renamed object (D23's documented
one-sync prune+create — the rename-set is enumerated in
`charts/amd-gpu/values.yaml`), (2) applies the patched `amdgpu.ids`
ConfigMap for the first time, and (3) flips llama-swap's overlay in the
same wave. Expect, in order:

1. The plugin pod rolls under the NEW object names — running GPU
   pods keep their allocations (container-creation-time; the plugin's own
   19-restart history proves no pod churn, RESEARCH RQ3). A seconds-long
   deregistration window between the old DaemonSet's prune and the new
   pod's registration is acceptable — it is the D23 strain, not an
   incident (lockstep law, §R6-Q4's row 4).

   ```bash
   kubectl -n default get pods \
     -l app.kubernetes.io/name=amd-gpu,app.kubernetes.io/instance=gpu-ai-amd-gpu -w
   ```

   THE C09 EXEC RECEIPT (D25 — the live crashloop class the fix closes):
   the pinned image ships no ENTRYPOINT, so without the chart's `command`
   key the args-only container execs its first flag and dies
   RunContainerError exit 128; the log and pool receipts below only fire
   once the binary actually starts. After the sync —

   ```bash
   kubectl -n default describe pod -l app.kubernetes.io/controller=device-plugin-daemonset \
     | grep -A4 -E "Command:|Args:|State:|Reason:|Restart Count"
   ```

   — expect `Command: /root/k8s-device-plugin`, the four `Args:` (the -v=5
   trio + the strategy flag), State: Running. Consequence while the plugin
   crashloops: NO node advertises `amd.com/gpu-r9700` or
   `amd.com/gpu-8060s`, and the radiance + gpu-ai llama-swap pods sit
   Pending on pool starvation (§D1.1) — after this fix, Pending there
   means the plugin is NOT Running, not a name defect (the pool names are
   the patched-table pair, D24; the step-0(a) receipts stand). D26
   supersedes the converse reading: a healthy plugin does NOT end the
   Pending story — item 4's third class exists.

2. Plugin log receipt — `-v=5` is what makes it runbook-log-bearing (the
   law lives in `charts/amd-gpu/values.yaml` now):

   ```bash
   kubectl -n default logs daemonset/gpu-ai-amd-gpu-device-plugin-daemonset --tail=200 \
     | grep -E "amdgpu.ids|Reporting .*devices as amd"
   ```

   Expect `Loaded 10 GPU products from /usr/share/libdrm/amdgpu.ids` —
   TEN, the MINIMAL patched table's data-row count (1 renamed 7551/C0 row
   + the 9 carried 1586 rows; source of the override: the rendered
   ConfigMap `gpu-ai-amd-gpu-amdgpu-ids`, data sha256
   `864da8694ab58ed8096e31dd49983736a130309b0ce058dfdf8bbe4fd843c6f5`
   (455 bytes as rendered — recompute from `helm template charts/amd-gpu`
   on any table edit) — plus "Reporting 1 devices as amd.com/gpu-…" per pool
   (§R6-Q4's fifth-receipt list, receipt b; cf-144 dated: at TP2 the R9700
   pool prints "Reporting 2 devices as amd.com/gpu-r9700" [transcription
   correction 2026-11-22, per the D21 rename wave: token moved in place; the
   print then carried the retired `-1` suffix on this string] — the live
   witness of card 2 joining the same name, EXPLORE §0 — while the APU pool
   stays at 1). Any other count means the
   overlay did not apply (or the table moved): the stock file is a
   different number — re-run the step-0 tree, do not proceed.

3. Node-status assert:

   ```bash
   kubectl describe node ai-gpu | grep -E "amd\.com"
   ```

   Expect `amd.com/gpu-r9700: 2` AND `amd.com/gpu-8060s: 1` at the TP2
   shape (cf-144 dated: the R9700 pool reads 2 since card 2 joined the same
   7551/C0 name — gate (a)'s per-BDF receipts above; the pre-TP2 reading was
   one device per pool), and the bare
   `amd.com/gpu` at COUNT 0 — the key is PRESENT at zero, not literally
   absent (§D2.2: kubelet retention of the pruned single-naming 1.31.0.9
   advertisement; "ABSENT" was the pre-C10 wording's wrong expectation).
   Read it as: a zero bare residue with the named pools at their TP2 counts
   (2 + 1) = every card matched the patched table; a NONZERO bare capacity
   without a single-naming history = a gate-(a) fallback fired → decision
   tree, step 0. Receipt c of the same five-receipt list.

4. llama-swap post-rollout check: its Deployment template changed in the
   same wave, so the running pod serves until the replacement with
   `gpu-8060s` is Ready — then the startup log must STILL name the
   unified-vulkan APU serving path (receipt d; the image ledger line
   `charts/llama-swap/values.yaml`):

   ```bash
   kubectl -n default get deploy gpu-ai-llama-swap -o jsonpath='{.spec.template.spec.containers[0].resources}'
   kubectl -n default logs deploy/gpu-ai-llama-swap --tail=100 | grep -i vulkan
   ```

THE THIRD PENDING CLASS (C10/§D2.6.7 — supersedes the reading that a
healthy plugin ends the Pending story): plugin Running + both pools
advertised is NOT sufficient — `gpu-ai-llama-swap` can still sit Pending on
`Insufficient amd.com/gpu`, the CARRIER class. A bare claim inherited from
the chart's old tree-global default survived onto gpu-ai even where the
overlay "null"ed it, because deletion instructions are dropped in the
ApplicationSet→Application valuesObject chain before helm runs (D26), and
demanding a pool the node holds at capacity 0 is Pending-forever. Under
C10's claim-less chart + per-cluster positive ADDs the class is
structurally closed; if a claim-Pending ever recurs with healthy pools the
needle diagnostic is a valuesObject-vs-service-file diff — a `null` in a
service overlay does NOT retire an inherited claim, so check through the
live Application, never through a local `helm template`:

```bash
kubectl -n default get application gpu-ai-llama-swap \
  -o jsonpath='{.spec.sources[1].helm.valuesObject}'
```

The Applications live in namespace `default` — ai-gpu has no `argocd`
namespace, so a `-n argocd` read errors out. The shared appset
template gives every Application two sources in this order: source [0]
is the `ref: services` git source (values repo, no helm key), source [1]
is the chart's helm source whose `helm.valuesObject` ArgoCD renders
(`charts/base/templates/appset-charts.yaml:53-71`). If that order ever
changes, pick the source carrying the helm block.

Receipt e of that list — the radiance PCI/gfx1201 assert — is the step-7
belt-and-braces. If any of these watches fails, stop: this is still the
pre-deploy world (strata serves, radiance is Pending or absent), and the
rollback class for a failed naming wave is step 11(ii).

The overlay applies because the plugin plain-`os.Open`s the const
IDsPath
baked into the image by the Dockerfile COPY — the mechanism the §R7 round
verified. If a
future plugin image ever moves that file's location, the ConfigMap silently
stops applying and the baked-table name returns; radiance's claim then sits
Pending-forever. The receipts above are the catch: gate (a) expects the
patched pool names and receipt (b) counts the patched rows. A table edit
propagates with the DaemonSet rollout anyway — kubelet `subPath` never
live-updates and `LoadProductIndex` reads the file once at startup (the
chart values carry the same watch law, D24).

## Step 3 — Owner protocol: strata scale-down (Q10 verbatim)

Q10 verbatim: "I will manually scale down strata when testing and using
radiance." It is out-of-band by ruling — never a GitOps change, never a
repo artifact (Q5 letter). Record the RSS/workingSet baseline first —
`kubectl top pod` for the strata pod plus this node's `free -h` — because
the before/after delta IS the owner's "good metrics from Radiance" window
(step 10 records the other half).

Sync-posture note (ground truth: the LIVE Application reads, §D7 — repo
templates emit DEFAULTS that the cluster-registration knob then overrides,
and that knob is out-of-band): NO gpu-ai Application carries an `automated`
sync policy (live-verified twice, 0 of 7), so nothing auto-syncs and a hand
scale-down STICKS across reconciliations. The real hazard is a human click:
ANY sync re-applies git over hand-edits — the 16:29:51Z sync of
`gpu-ai-radiance` (gpu-ai era, pre-cf-160 — the release is `gpu-radiance` on the gpu node now) proved the law by replacing the 94 GiB hand-limit with
git's 110/110 pair. Git renders strata at `replicas: 1` (no `replicas:` key
exists in the chart, the service values or custom-values — the app-template
default), so do NOT click Sync on `gpu-ai-llama-swap` while strata must stay
down — a sync re-resurrects it, and beside radiance at 110 the newcomer
would sit Pending with preemption pressure landing on strata (priority,
D17's class).
The app reading OutOfSync all through the window is EXPECTED — that red-ish
marker IS the parked scale-down, not a defect to "fix" with a Sync click.

The scale-down itself (the exact command recorded for convenience; OWNER-EXECUTED on the owner's own kubeconfig):

```bash
# OWNER-EXECUTED — operator runs this, the repo never scripts it (Q10):
kubectl -n default scale deploy/gpu-ai-llama-swap-strata --replicas=0
```

The strata arenas drain and the ~110Gi working set releases (the ttl/cgroup
law of strata-host-prep-gpu-ai.md explains why the node breathes). [2026-11-28
cf-160: this handshake was the gpu-ai-era co-residency — strata and fn share no
node after the move, so the pairing survives as the record that explains the
parked posture, not as a live sequence.] Only NOW
does the pending `gpu-ai-radiance` pod schedule — the step-0(b) arithmetic
flips green the moment strata's 64Gi request leaves the node. Bring it up by
the normal route: ArgoCD's own reconciliation (or a UI-led sync of
`gpu-ai-radiance`) — the sync is the controller's job, never a runbook
command line here.

Live-grounded numbers (§D2.4 history — priced the 64-era pair: Σ running
effective requests 65.158 Gi against 125.08 Gi allocatable → free 59.92 Gi,
~4.08 Gi short of the then-shipped 64Gi, the designed `Insufficient memory`
to the byte with MemoryPressure=False). Restated at the C12 value: the
scale-down frees strata's 64Gi REQUEST → 110 + router 4.125 + system floor
1.158 = 115.28 ≤ 125.08 with 9.80 GiB free (§D6.2) and radiance schedules
on its own; the reverse never co-resides (110 + 64 + 6.3 = 180.3 > 125.08 —
the handshake inverts at 110, the cutover is a real either/or, D29).

OUTAGE TRUTH (D26): step 3 does not restore the router — with the pre-C10
carrier the outer llama-swap simply sits Pending on the third class (item
4; §D2.6.7 records the router down from 2026-11-13T01:52:09Z on exactly
this shape), and no scale-down moves a capacity-0 pool. The router returns
only with the C10 merge+sync: the Recreate replacement then claims
`amd.com/gpu-8060s`, which the node advertises at 1.

## Step 4 — Staging receipts (fetch-init + pack provenance)

The `radiance-fetch` init container stages the pack curl-resume style and
writes the `.staged-<lfs-sha>` marker ONLY after the portable `sha256sum`
equality gate passes (compute + shell compare, BusyBox-safe — the init
image's applets know no GNU long options, §D3b/D27) against
`25aff8c950f4b823bc8b77c8184ed48827cb47058ffce08ae2c83b12e021fea0`
(the chart's own script, the ledger above; [2026-11-30 cf-161 C02: the
IQR-V4 replacement pack's lfs pointer — the trunk-era `0af5e962…4d20`
retired with the REFUSED pack, history, never a comparison target]).
Receipts:

```bash
kubectl -n default logs deploy/gpu-radiance -c radiance-fetch | tail -5
ls -ln "$(ls -d /var/lib/rancher/k3s/storage/*llama-swap* | head -1)/radiance/"
```

Expect the "radiance staging: complete" (or marker-skip) line and a listing
where the `.rad` and its marker are owner/group `65532:65532`. A re-check of
the 113.32 GiB file with `sha256sum` (cf-161 dated: the iqr-v4 pack — the
113.60 GiB trunk figure retired with the refused pack; the §D4 read
arithmetic is size-class invariant) is a tens-of-minutes full read under a
throttled init (§D4: the busybox applet is single-threaded, no SHA-NI path,
CPU-quota-bound — 30–70 min at the 200m cap C11 ran under; the C12 1000m
cap is ÷5 of that ⇒ ~5.8–13.6 min — one core is the whole gain, D30(6),
the drafted 8–23 was §D4.4's un-quoted full-feed-disk counterfactual; not
disk-bound at either) — run it
only if the marker is doubted (the init already gate-verified it).

Non-privileged-class FIRST TRAP — loud by design, not silent: the file must
be readable by the dedicated UID/gid through the fsGroup (`OnRootMismatch`,
`charts/radiance/values.yaml`). If the landed tree comes back root-owned
0600, the ENGINE container fails its model open at startup with a permission
error in the pod events/log — that failure is the receipt that the posture
is real; the fix is the init/ownership path, never a privileged shortcut
(Q7). The pod must NEVER mount hostPath device nodes — `/dev/kfd` and the
R9700 render node arrive via the named pool's `Allocate()` injection only
(RESEARCH RQ3; the chart's absence law).

## Step 5 — DRY_RUN rendered-config capture (rendered == booted, read-only)

The single source is the lane's rendered env. The chart-owned FORM renders it
into `/tmp/radiance.yaml` at boot and the container's whole command is
`exec radiance --config /tmp/radiance.yaml` (2.4.1 rad-yaml transport,
cf-161 C02 — the flat pre-2.0 flag line is refused outright). The live read
is therefore the arg pair, which must be exactly that:

```bash
kubectl -n default get deploy gpu-radiance \
  -o jsonpath='{.spec.template.spec.containers[?(@.name=="radiance")].args}' | tr ',' '\n'
```

Expect `--config` and `/tmp/radiance.yaml` — nothing else. The profile itself
lives in the rendered file, and pod exec is outside every MCP tier, so the
repo-side witness is the contract suite: it boots the shipped FORM from
`charts/radiance/values.yaml` on the fn lane's rendered env in a sandbox
shell and machine-diffs the booted `radiance.yaml` against the expectation
block below (leaf for leaf, one witness per key, the served id as the
`models:` entry key — the equality source re-aimed with the transport,
cf-161 R2). The on-target receipt is the FORM's receipt echo — the log line
naming the rendered file and the pack, printed before the exec:

```bash
kubectl -n default logs deploy/gpu-radiance -c radiance | head -20
```

```yaml
# The booted radiance.yaml — what the shipped FORM renders at boot from the
# fn lane's rendered env, and what the engine boots via
# `exec radiance --config /tmp/radiance.yaml` (2.4.1 rad-yaml transport,
# cf-161 C02). The 1.x argv era retired with the transport, flag by flag:
# `--model` became the models entry's model key, `--served-model-name qwen3.8-flash-next-radiance`
# became the models: entry key (R6: the served id IS the key), `--tp-wire wht6`
# became tp-wire (the P04 lever unchanged), and every remaining flag became
# its config key. The contract suite boots this exact FORM on the env and
# machine-diffs the result against this block (T2 equality).
server:
  port: 8000
  host: "::"
models:
  qwen3.8-flash-next-radiance:
    model: "/models/radiance/qwen3.8-next-flash-iqr-v4.rad"
    tp: 2
    max-model-len: 262144
    max-num-seqs: 8
    kv-cache-dtype: "i8"
    tp-wire: wht6
    host-pool-mib: 24576
    prefix-cache-mib: 16384
    prefix-cache-ttl: 0
    placement: expert_tiered
    ngram-placement: disk
    num-speculative-tokens: 3
    max-num-batched-tokens: 2048
    checkpoint-interval: 4096
memory:
  gpu-headroom-mib: 96
```

**[2026-12-03 D26 re-pin wave — current-law witness, same law.]** The block
above now renders the fn lane's post-D26 boot: the flash-tier host pool
`prefix-cache-mib` 4096 → **16384** (owner U-29 ruling; +12 GiB host RAM,
priced in the RAM ledger) and the new OPTIONAL retention channel
`prefix-cache-ttl: 0` authors fleet-wide (owner "keep until memory wanted" —
the engine's silent 3600 s expiry sweep OFF; EXPLORE D26 knob-truth read,
ttl_ns==0 short-circuit). fn's `max-num-seqs` stays the fallback 8 — the D26
session-cap raise 12 → 20 is radiance-i4r's lane alone. The T2 contract suite
machine-diffs this block against the booted config, so it IS the re-pin
witness; nothing in the surrounding paragraphs' law moved.

**[2026-11-23 C02 follow-up, re-pin wave — current-law witness, not
history.]** This block is the T2 rendered==shipped witness (the contract
suite diffs it against the compose vector), so it carries the post-C02
figure: `--max-model-len 262144` (rulings D5/D9 moved the fn lane's
`RADIANCE_MAX_MODEL_LEN` 200000 → 262144; PROVISIONAL until the C04
receipt close, D8). The pre-C02 block read `--max-model-len 200000`; that
form stays visible in git history and in the quoted fn print (cf-143
D28(1)/D30(1): "8.0 sessions at 200000") — a witness that restated the
past would fail its own equality law, so the value is re-pinned here while
the history stays quoted, not erased.

**[2026-11-30 cf-161 C02, R2 re-aim — current-law witness again.]** The
equality source moved once more with the transport (the subtree args → the
composed vector at D43 → the BOOTED `radiance.yaml` on the rad-yaml FORM):
the block above is the rendered file, not a flag list, and the 2026-11-23
figure survives inside it as the `max-model-len: 262144` key. Two more
bytes moved under ruled cf-161 changes, dated here: the pack became
`/models/radiance/qwen3.8-next-flash-iqr-v4.rad` (ruling R3's swap —
registry-grounded in the step-1 table and the service ledger), and
`host-pool-mib: 24576` enters as the MODEL TOTAL — 2.4.1 reads one total
knob, and the TP2-era per-rank `12288` × 2 ranks = `24576` is the SAME
ruling restated (the roster ledger keeps the per-rank reading; this line
is the derivation). `max-num-seqs: 8` is the shipped FORM fallback byte:
the lane envs omit `RADIANCE_MAX_NUM_SEQS` and the engine's own default
(256) is a number this pool cannot fund — the fallback law is stated in
`charts/radiance/values.yaml`. The 1.x flat-vector form this block replaced,
including its REFUSED bytes (the `fp8` kv dtype and the trunk pack), retired
with the 2.4.1 re-anchor and lives only in git history and in the brackets
above.

Absence law is part of the needle (cf-144 P04 polarity flip baked in,
cf-161 restated for the config shape): NO `serve` verb anywhere (the engine
has no serve verb — RESEARCH RQ0 — and 2.x refuses even the flat flag line,
so the only CLI token is `--config`), NO fp8 kv dtype (the startup-REFUSED
1.x default era — kv is a REQUIRED lane input now, rendered from
`RADIANCE_KV_CACHE_DTYPE`), NO `kv-resident` key (the mirror is RETIRED at
TP2 — it is mutually exclusive with the prefix tier, and the tier now ships:
`prefix-cache-mib: 4096` is IN [2026-12-03 D26: the tier FIGURE now ships
16384 on the flash lanes — the block above is the live witness; the IN-vs-OUT
law this sentence carries is unchanged [2026-12-06 cf-161 D38, dated: the
16384 FIGURE is the D26-era fleet tier; the fleet is two-tier now — fn and
radiance-i4r keep 16384 by ruling and radiance-long-context authors 30720
(DECISIONS D38), so this fn-block witness stays byte-true for ITS lane]],
one lever or the other, never both,
card doc §7), no api-key key (keyless, D8), and the stale guide's
`expert-vs-cache-ratio` knob is absent because no engine release has carried
such a flag (RESEARCH Guide-corrections; still absent at 2.4.1). A mismatch
here means the service overlay or the chart drifted — stop, this is a
git-class fix.

## Step 6 — Startup watch + the 8-session acceptance gate at FULL sizing

Watch the cold start: `kubectl -n default get pod -l app.kubernetes.io/name=radiance -w`
then follow the engine log. Expect, in this order:

- init `radiance-fetch` completes (step 4 receipts) → engine container
  starts;
- the engine loads its ~66 GiB class working set — the 113.60 GiB pack
  minus the 47.7 GiB n-gram table that stays streamed from disk (RESEARCH
  RQ0/ Guide-corrections arithmetic). cf-144 dated: at TP2 this class
  SPLITS across both ranks (tensor-parallel weights per card, per-rank
  host pool 12288 MiB staging), the minutes-class read law is unchanged.
  That read is MINUTES-class: the readiness
  gate is the startupProbe hitting `/health` every 10s for up to 180
  failures (the chart's 30-minute envelope — the llmkube probe law; probe a
  model endpoint and you run real inference on every kubelet tick, so the
  chart never does). The peer route's `responseHeader: 1800` absorbs the
  same class on the first request;
- a pod stuck Pending at this point is step-0(b)'s arithmetic still in
  effect — strata's request has not actually left the node (re-check step
  3 — and whether anyone Synced `gpu-ai-llama-swap`); that is the
  Pending-by-design handshake state, not
  an engine failure;
- the cgroup-limit WARNING line class (llmkube's observed "at 44Gi Radiance
  warned cgroup-limit" shape, RESEARCH RQ1): the engine refuses to start
  unless ≥4 GiB stays free under the memory cgroup after its reservations —
  at the shipped `guaranteedMemoryGi: 110` (D29) the printed 71.04 budget
  leaves 38.96 GiB of slack, so if THIS warning fires the PROFILE moved:
  read the printed tiers, sum them, compare to the limit (the budget-line
  class law, D28) before any scalar edit — a limit below the printed budget
  is a defect, never a ladder shortcut.

**The gate (RESEARCH OQ3 closes here):** the profile must START and then
HOLD 8 CONCURRENT 200K-class sessions on THIS host — at the TP2 profile
(cf-144 C01: tp 2, per-rank pool 12288, chunk 2048). The cache lever the
gate runs on changed with the flip: the gate now exercises the prefix tier
`--prefix-cache-mib 4096` (P04 "tier back, mirror gone"), and the TP1-era
mirror lever cannot return beside it under the same mutual-exclusion law.
The published refusal
("2×262k host copy does not fit beside the weights") was the reference rig,
a smaller host (RESEARCH RQ1) — the 124 GiB box is the ruling's bet; this
run is the datum. Pin the expectation for the receipt: the engine's own
printed budget is the authority — report 2 read `pinned by this process
71.04 GiB`. The named tier words (pool 42.70, kv-resident host mirror ~32,
arena 2.00, placement-flag 1.18, staging) OVERLAP — they sum to 77.88
against the printed whole 71.04; price the bounded 71.04, never a
re-added decomposition (D30(2)), and note the disk n-gram tier is O_DIRECT:
its table never enters page cache (host footprint ~85 MiB io_uring row
cache), so "raise the limit starves the cache" is REFUTED (D30(3)). The
D17-era per-token arithmetic (mirror ≈19.3
at the ~12 KiB/token class → "60–70 GiB-class pins", the owner's
"60Gi-class" words) UNDER-RESERVED the mirror shipped 1.17.0 books
(~20 KiB/token at 8×200K) — D28 records the slip; the shipped scalar is
110 on the printed receipt (D29), never a per-token figure. Cf-144 dated
(P11): report 2 is TP1-print history, and the shipped 110 rode that print —
the TP2 acceptance run walks the SAME law on ITS OWN print (the budget-line
law, D28 class): the first TP2 boot's printed budget is the authority for
the memory DOWN re-pin, which is a post-TP2-boot owner-receipt leg, never
a number predicted ahead of it.

**The 8-session gate's receipt list (§R8, D30(4) — owner-run, all
read-only during the fill):** cgroup `memory.peak` ≤ 100 (the cap the ramp
must not touch); `memory.events` — `oom_kill = 0` (the no-kill proof;
`max` hits count how close the limit bit); cgroup `file` ≈ 0 — the O_DIRECT
falsifier (D30(3): the n-gram table never enters page cache, so a big
`file` would falsify the disk-tier claim); node `MemAvailable` ≥ 8 GiB at
peak; `/proc/buddyinfo` plus `compact_stall`/`compact_fail` deltas across
the ramp; and the engine's own `pinned by this process …` inside the
71–78 GiB window. The standing law rides the list: **the receipt decides,
never the rate** (D17/D28/D30(2) — don't plan off any per-token figure).

TP2 receipt adds (cf-144 C01): the prefix tier SHIPS now, so the Wilde
pinned-demotion-burst class is LIVE on this profile — watch the fill for
the pinned reclaim burst shape, because this class needs ≥ 15 GiB genuinely
free pinned headroom for demotions to land without an OOM hit (doc §7 tier
caveat), and if the tier's demotions go hostile on the receipts the escape
hatch is `--prefix-cache-mib 0` (an owner-sign-off serveArgs edit, never a
pre-emptive softening). The /dev/shm 2Gi emptyDir cap must likewise cover
the TP2 two-rank staging envelope — the OQ-G accepted posture is that the
value ships unchanged and the first-boot shm usage is the receipt item
that confirms or moves it (owner ruling, not a guess).

Eight-session fill skeleton (through the peer hop, long-context bodies,
step 9's chain): drive 8 concurrent sessions to the 200K-class depth while
`/stats` shows running/waiting fill; PASS = eight admitted without
refusal-class errors and decode steady.

The honest-envelope line, stated before any number is celebrated: the TP2
shape INVERTS this paragraph's lever (cf-144 P04) — what ships now is the
`--prefix-cache-mib 4096` host TIER, which lets an idle session's return
RESUME instead of re-prefilling, and what retired is the TP1 mirror that
bought 8×200K RAM-fit by excluding that tier in the same motion. The wall
is still real where the tier misses: a miss re-prefills against the
Gen4-x4 wall (the 450–600 tok/s @55k class), the residual cost this
acceptance window pays knowingly (RESEARCH RQ1, the plan's risk law).

If the gate refuses, the ladder (every rung a DOCUMENTED OPTION, never a
shipped value; every rung is a ONE-scalar edit of the `charts/radiance/values.yaml`
scalars above, landed as a git change human-run and picked up by ArgoCD's
own reconciliation; re-run the gate after each):

- ladder UP (the ≥4-GiB-free rule or pin arithmetic bites): the C08-era plan
  `64 → 72 → 80 → 96` is CLOSED at the top — C12 landed the ceiling-plus
  outright (`guaranteedMemoryGi: 110`, the owner ruling D29: 110 + 4.125 +
  1.158 = 115.28 ≤ 125.08 strata-down, slack 110 − 71.04 printed = 38.96 ≥
  4). If a PROFILE change bites the rule again, re-walk the printed sums
  before choosing any new rung (budget-line law, not the old rungs). One
  scalar.
- ladder DOWN by pool first: the TP1-era rungs `hostPoolMib` 43000 → 40000
  → 36000 are single-card-envelope history (cf-144 dated, annotate-never-
  rewrite: that ladder predates the per-rank pool). The TP2 pool ships at
  12288 PER RANK; its DOWN rungs are ruled by the first-boot receipts under
  the receipt law (never a pre-emptive softening), same mechanics: one
  scalar, experts spill back onto the card, KV room shrinks — measure the
  receipt line change.
  **[2026-11-30 cf-161 C02 R5 — the semantics moved: 2.0 redefines
  host-pool-mib as the MODEL TOTAL split across the ranks, so the fn lane
  now ships 24576 total (the same ~24 GiB, stated the way 2.4.1 reads it)
  and the flash-TP1 lane's 43000 is one envelope's number under both
  readings. The rungs above stay the ruled ladder — DOWN moves halve the
  shipped number, whatever its unit reading.]**
- ladder DOWN by context next: `maxModelLen` 262144 → 200000 → 128K-class (131072) →
  64K-class (65536) at 8 seqs. One scalar — but the catalog `limit.context`
  rows MUST follow the engine (true-axis law: the advertisement holds only
  while the shipped ctx does — a re-pin of 262144 is a paired edit).
  **[2026-11-23 C02 follow-up, re-pin wave — the rung start moved with the
  ruling: D5/D9 moved the shipped ceiling 200000 → 262144 (PROVISIONAL
  until the C04 receipt close, D8), so the ladder now runs
  262144 → 200000 → 131072 → 65536; the pre-C02 ladder ran
  200000 → 131072 → 65536 and its top rung stays visible here, not
  rewritten away.]**
- fewer live sessions: `maxNumSeqs` 8 → 4 — halves the reserved per-slot
  footprint. Cf-144 dated, annotate-never-rewrite: the TP1 wording named
  the kv-resident host copy here (reserved as max-num-seqs ×
  max-model-len however short the requests, RESEARCH RQ1); that mirror
  retired with the lever, and at TP2 the halving releases card-KV funding
  and prefix-tier pressure instead. This CONCEDES the 8-session acceptance
  target; it is a redefinition, an owner call recorded.
- LAST resort, explicit OWNER SIGN-OFF recorded: the tier swap this rung
  used to describe SHIPPED at TP2 — dropping `--kv-resident 32768` and
  adding `--prefix-cache-mib 4096` (the v1.17.0 published 4-seq recipe:
  "few live + host-tier for idle", pool backs ~301K tokens ≈ 1.5×200K at
  4 seqs, RESEARCH RQ1/Serving envelope) became the chart DEFAULT via
  cf-144 P04, annotate-never-rewrite: the text above is how it landed, not
  a live rung anymore. The remaining last-resort cache lever on the TP2
  profile is the tier escape hatch `--prefix-cache-mib 0` — dropping the
  tier (a serveArgs edit, not a scalar; the mirror must NOT come back
  beside the tier under the same mutual-exclusion law, doc §7). It re-pays
  the honest-envelope re-prefill wall (this step's line above) and is a
  redefinition of the acceptance shape, owner-recorded.

Every rung moves ONE scalar (D15's single-source law is why the chart keeps
them as scalars); record which rung the receipts chose.

## Step 7 — STARTUP REPORT capture (the belt-and-braces naming assert)

The engine prints the STARTUP REPORT on success and on refusal (RESEARCH
Adjacent: unsupported configs print it and the pod fails LOUD — the repo's
exec-form boot-guard idiom mapped onto the engine). Capture from the pod log
and re-read live via `/diagnostics`:

- HARDWARE section PCI id == the R9700 (gfx1201) — the fifth naming receipt
  of §R6-Q4's list, kept as belt-and-braces: with
  per-name pools the scheduler choice is deterministic (§R6-Q4; D18 — the
  round-2 retry gate superseded), so a wrong-card read here means the
  fallback trap (step 0(a)) fired anyway;
- BAR size (ReBAR receipt corroboration) and per-hop PCIe link widths —
  SAMPLE UNDER LOAD: idle links park at Gen1 and a cold read misreports the
  fabric (RESEARCH RQ3; `/diagnostics` re-reads);
- the pool tokens line and the "the pool backs N% … M full-length sessions"
  elastic-pool line — per-token cost across ALL paged groups is what the
  startup log prints; PIN TO THAT RECEIPT, not to any per-token constant in
  the docs (the 7.32-vs-30-vs-60 KiB/token contradiction, RESEARCH RQ1, is
  resolved operationally exactly this way);
- the ttm / memlock / cgroup / swap lines (step 0(d)/(e) corroboration);
- the TP2 adds (cf-144, doc §8): the STARTUP REPORT now also prints the
  card↔card P2P and tp-wire lines — capture those UNDER LOAD as well (the
  idle links park at Gen1 exactly like the PCIe widths, so a cold read
  misreports the wire); pair the capture with the node-level
  `rocm-bandwidth-test` card↔card witness from step 0(e);
- the two-rank staging shape: the pool tokens line prints per rank —
  record BOTH ranks and the /dev/shm usage alongside them (the OQ-G
  receipt item above).

The TP2 pre-registered expectations (doc §8 — the Wilde Gen4 column is
THIS lab's plan column; the creator-rig numbers are the ceiling, the
llmkube line the production-class witness): single-stream decode
142–146 t/s; prefill 2,816–3,552 tok/s; the ~15.7 GiB KV-pool class
(~60 KB/token — one 262k whale or ~4×64k); 8×64k aggregate ~252 t/s (278
with speculation off). Expectations, not claims — pin the startup receipt,
not any per-token constant (RQ1's standing law). The documented override
lever for the wire: `--p2p off|on|auto` — the engine probes P2P per-pair at
launch and falls back to host-memory mailboxes by itself (decode noise /
prefill −2–10%, RQ4); forcing the lever is an owner on-target call for the
acceptance run, never a shipped chart flag (cf-144 P04's flag set is fixed).

Bands, not constants, for what the run should measure (pre-registered —
these are expectations, not claims; RESEARCH RQ1/Serving envelope):
prefill on the OCuLink Gen4 x4 expects **450–600 tok/s at 55k-class depth**
(the 454-tok/s measurement on the same link class is the anchor; cf-144
dated: that band was priced while the shipped chunk read 4096 — the TP2
profile ships chunk 2048 (P04), so the band RE-READ at the shipped chunk
is itself a measurement item); single-stream decode ~30–35 t/s WITHOUT
speculation, higher with MTP accepted (the fn pack's native MTP-3 head,
RESEARCH RQ0). Record the measured numbers — they feed the follow-up cards
and the owner's metrics file.

## Step 8 — Priority/preemption live check (Q2 — the polarity proof)

Radiance's polarity is **higher-wins**: the catalog ships 9/5/1 (urgent 9 /
default 5 / low 1), the peer floor `"priority?": 5` is radiance's DEFAULT
class, and preemption takes victims from the sorted list's back — the
LOWEST priority first (RESEARCH RQ2). Proof on the live pod, through the
peer hop so the whole chain is exercised:

```bash
curl -sS https://llama.spencerslab.com/v1/chat/completions -H 'Content-Type: application/json' \
  -d '{"model":"qwen3.8-flash-next-radiance-urgent","priority":9,"max_tokens":8,"messages":[{"role":"user","content":"ack"}]}'
curl -sS https://llama.spencerslab.com/v1/chat/completions -H 'Content-Type: application/json' \
  -d '{"model":"qwen3.8-flash-next-radiance-low","priority":1,"max_tokens":8,"messages":[{"role":"user","content":"ack"}]}'
```

Then saturate the pool: concurrent bodies mixing priority 9 and priority 1
(long-context low, short urgent) under step 6's fill pressure. Expect the
URGENT (priority 9) traffic to schedule first and survive; read the victim
order through `/stats` plus `radiance:num_requests_preempted` /
`preempt_forced_total` (RESEARCH RQ2 names both; the vLLM-compat family
`vllm:num_requests_running/waiting`, `vllm:num_preemptions_total`,
`vllm:gpu_cache_usage_perc` rides `/metrics`). Overflow past
`--max-queued-requests` (default 8×max-num-seqs = 64 queued, RESEARCH RQ2)
answers 429 with a Retry-After header — a PASS on that is the graceful
degradation the card asked for.

**FAILS LOUDLY detector:** if the priority-9 urgent class is the one being
PREEMPTED while priority-1 low survives, the retired vLLM 1/5/9 numbers
were ported UNFLIPPED somewhere (the RQ2 inversion bug made real) — stop,
file it, do not "fix" the live check. Same stop if urgent shows
zero-pathology while a preemption sweep hits low last: the order must be
low(1)-first victims, urgent(9)-last, never the reverse.

## Step 9 — Serving smoke through the peer hop

Outer → `peers.radiance` → engine is the only client route (no ingress,
D8/internal-only trio skip). From the operator's node or any client:

```bash
kubectl -n default port-forward svc/gpu-radiance 8000:8000 &
curl -s http://127.0.0.1:8000/health
curl -s http://127.0.0.1:8000/metrics | grep -m5 -E "^vllm:|^radiance:"
kill %1
```

Through the chain (`https://llama.spencerslab.com/v1`): one tools-body
request (tool call parses and the round-trip function name returns) and one
reasoning-parse request — both prove the peer hop does not mangle the
payloads the catalog rows advertise (`tools: true` on all three radiance
rows). The eight-session fill skeleton from step 6 counts as chain smoke at
depth.

**Image-request leg (Q8 — the honesty leg).** The catalog rows advertise
`input: [text, image]` and the fn pack carries a vision tower (RESEARCH RQ0
pack facts / Adjacent: vision ships on) — but nobody in the corpus has a
published image-response receipt for THIS pack on THIS shape. Send one
image-bearing chat body through the chain. PASS = a parsed image response.
On FAIL: retire the catalog image-input claim right there — a
one-row-class edit flipping `"input": ["text", "image"]` to `"input":
["text"]` on the three radiance lines, recorded as the sanctioned rollback
of the Q8 ruling's marketing half (owner ruling Q8 + C05's stake: both
shipped surfaces point at THIS leg). The engine still serves text
perfectly; the advertisement is what moves.

**Scrape + dashboard wiring (cf-145 D-8..D-10).** `/metrics` reaches the
central Prometheus through the `k8s.grafana.com/scrape` +
`k8s.grafana.com/metrics.portNumber` pod-annotation pair in the
`charts/radiance` chart defaults — all four roster releases carry it
(fn, q27, flash-tp1, q27-tp2; no per-lane nameOverride, so the label
fallback below unifies every lane into the one job). gpu-ai's
k8s-monitoring annotationAutodiscovery consumes the pair at `podIP:8000`
`/metrics` on gpu-ai's 15 s scrape override (owner directive 2026-11-25 on
the umbrella values; k8s-monitoring 4.5.5's global default is 60 s) into job
`radiance` — the pair is
exactly two keys, no third annotation; the job identity is the
`app.kubernetes.io/name` label fallback, not a monitor-object `<ns>/<name>`
shape. The vllm-compat plus native `radiance:` families behind the curl
above are live-verified on this build (owner pair read 2026-11-15, RESEARCH
§R15). The engine dashboard ships at tag `v2.12.0`, coupled to the image
pin, as the `grafana.dashboards.inference.radiance` url entry in
`services/monitoring/prod/values.yaml` — provider folder `inference`,
display `Inference`. [2026-11-30 cf-161 C02, tag-coupling bump: the byte was
`v1.17.0` with the 1.17.0 image pin this runbook verified; the Q1 re-anchor
moved pin and dashboard together in one ruling, and the v2.4.1 raw URL is
verified live upstream before the bump.] [2026-12-07 cf-161 D39-A, dated:
the sentence above rides the pin — ruling A re-anchored the image trio to
2.6.0 and the coupling law moved the dashboard URL with it, the v2.6.0 raw
URL verified HTTP 200 upstream 2026-12-07; the v2.4.1 cite in the C02
bracket above stands as that era's record.] [2026-12-08 cf-161 D44, dated:
the fleet pin moved 2.6.0 -> 2.7.0 (RESEARCH round 10 — closes both gfx1100
kernel gaps so the parked q435 lane can boot) and the coupling law moved this
URL with it; the v2.7.0 raw URL verified HTTP 200 upstream 2026-12-08 before
the bump; the v2.6.0 cite in the D39-A bracket above stands as that era's
record.] [2026-12-10 cf-161 D58, dated: the fleet pin moved 2.7.0 -> 2.9.0
(AUDIT-949: the #949 decode/prefill logit fix lands at 2.8.0, and the #1038
libr3d hc bf16 row that retires the q435 patch exists only at 2.9.0) and the
coupling law moved this URL with it; the v2.9.0 raw URL verified HTTP 200
upstream 2026-12-10 before the bump; the v2.7.0 cite in the D44 bracket above
stands as that era's record.] [2026-12-22 AD-437 RQ6, dated: owner directive
(DECISIONS :55, shipped by the C15 fleet bump) moved the fleet pin 2.9.0 ->
2.12.0 — owner-ordered, which outranks the never-hand-bump default (it governs
agent-initiated bumps) and supersedes the renovate lane's own 2.12.0 PR — and
the coupling law moved this URL with it; the byte had drifted stale two eras
deep under the riderless renovate bumps 2.10.1/2.11.0 (RESEARCH R2 [R17]) and
this bracket closes the drift at the ruled tag; the v2.12.0 raw URL verified
HTTP 200 upstream 2026-12-22 before the bump (dashboard JSON parsed: title
radiance, 49 panels — the receipt rides the monitoring entry's comment in
`services/monitoring/prod/values.yaml`); the v2.9.0 cite in the D58 bracket
above stands as that era's record.] Nothing is live until the owner's two unconditional
manual syncs (plan OE-2/OE-3): sync the LANE Application —
`gpu-radiance` for the steady fn target (gpu cluster since cf-160 C02). The shared appset renders one
Application per `charts:` entry and nothing auto-syncs (§D7), so an
umbrella sync only regenerates the lane children and applies nothing; a
parked lane (`-q27`, `-flash-tp1`, `-q27-tp2`) has no live objects until
its own Application is synced too — step 12's scale act presumes that
sync. Then confirm the running radiance pod's target under job `radiance`
on the central Prometheus — fn is the git steady-state lane (replicas: 1)
[2026-12-03 cf-161 D29, dated: the git steady-state lane is now the i4r
lane (replicas: 1) and fn rests at 0 by default — the D28 route flip moved
the fleet-default id; the rest of this sentence's law rides unchanged],
a parked lane contributes a target only inside its synced Step-12 window,
and the job's target set swaps podIP on any lane swap or restart — that
sync is also the annotation path's own live proof (enabled on gpu-ai, never
yet exercised by an annotated pod: R5a); sync the `monitoring-grafana`
Application and confirm its `download-dashboards` init ran at the rollout —
url JSONs download only at pod start, so dashboard `radiance` appears in
`Inference` only after it. The same grafana sync also loads the two
vllm-era dashboards: pre-existing cf-105 gap, empty panels while the vllm
lane is dormant, not an incident. The curl above remains the owner-exec
endpoint sanity — with the job `radiance` target green, the scrape itself
needs no curl. Contingency, never the default: if that curl ever returns
404 or the pair turns out absent engine-side, point the dashboard question
at `/stats` step-time series (L1T-witnessed, RESEARCH §R14; exact field
table UNVERIFIED) and retire the `/metrics` claims rather than restate
them. A scrape-side failure of the annotation path on gpu-ai specifically —
no target after the sync — is the same stop: report and re-rule, never
flip the mechanism in this runbook.

**Coexistence envelope (Q11 — observe, no auto-mitigate).** During
radiance-resident windows strata's R9700 arenas are UNAVAILABLE BY THE
OWNER'S OWN SCALE-DOWN PROTOCOL (step 3), not by contention — naming settles
cross-card choice, never VRAM arbitration (§R6-Q4; Q11's law). The one
engine-per-card observation still belongs in the owner's metrics file:
record `kubectl top pod` splits before/after each transition. The Wilde
pinned-demotion-burst class (RESEARCH Contradictions: experts reclaim VRAM
→ idle sessions demote PINNED in one burst, invisible to reclaim) applies
ONLY if the step-6 last-resort prefix-tier shape was adopted — it is MOOT
on the shipped `--kv-resident` profile. Cf-144 dated, annotate-never-
rewrite: that mootness ENDED with the TP2 flip — the tier now SHIPS and
the mirror is retired (P04), so this class is LIVE on the shipped profile
and step 6's ≥ 15 GiB genuinely-free watch is its receipt. No GitOps
mitigation exists for any of it and none may be improvised.

## Step 10 — Restore-back (Q10's other half — an either/or at 110)

At the shipped `guaranteedMemoryGi: 110` (D29), restore-back is NOT "finish
testing, scale strata back up": a scheduled radiance holds 110 GiB of
request and strata's 64 GiB beside it sums 110 + 64 + 6.3 = 180.3 > 125.08
— strata can never co-reside beside a radiance at 110 (the same
arithmetic step-0(b) and step 3 restate; the handshake inverts for whoever
starts second). The protocol reverses only in that order: radiance's
request must first leave the node — the owner scales it down in this same
human-owned lane, or the engine rolls back via step 11(i) — and only then
does strata's restore land. Durability law for that scale-down leg (§D7,
corrected guard — §D7's reads were gpu-ai-era; the same no-automated posture rides
gpu's apps since cf-160 C02): nothing auto-syncs, so radiance at 0 sticks
across reconciliations — but only until `gpu-radiance` is next synced;
sync nothing radiance-owned while it must stay at 0, because a later sync
resurrects it at 110/110 Guaranteed (Recreate) — the 16:29:51Z sync
already demonstrated sync-overwrites-hand-edits on the 94 GiB hand-limit;
the durable route remains step 11(i), a git change. The
cutover decision (D26-era, Deferred row) is now a real either/or; while
radiance stays scheduled, strata remains at 0 and this step waits.

The restore itself, taken AFTER radiance's request is off the node (the
scale command recorded for convenience; OWNER-EXECUTED out-of-band):

```bash
# OWNER-EXECUTED — operator runs this, the repo never scripts it (Q10):
kubectl -n default scale deploy/gpu-ai-llama-swap-strata --replicas=1
```

The ordering law (§D7.4(4)): a hand scale-down of EITHER app sticks only
until that app's NEXT manual sync — so (1) radiance's 110 request off the
node first, as above, (2) THEN bring strata back and/or sync
`gpu-ai-llama-swap` — the sync IS the restore moment: git and live must
agree on `replicas: 1` before the click (scale first, then sync, and the
standing OutOfSync clears honestly), (3) verify the runner route below.
There is nothing to resume in the UI (0 of 7 apps carry `automated`, §D7)
— the old suspend counterpart clause was part of that dead machinery.
Strata's arenas re-pin ON DEMAND — the first
requests after restore pay the cold-pin minutes class (the ttl:3600
time-share law in strata-host-prep-gpu-ai.md), so verify the runner route
serves again through the chain:

```bash
curl -sS https://llama.spencerslab.com/v1/chat/completions -H 'Content-Type: application/json' \
  -d '{"model":"qwen3.8-flash-next-strata-q4","max_tokens":8,"messages":[{"role":"user","content":"ack"}]}'
```

In that radiance-down order, a 200 completion means the hourly loop's runner
literal survived the whole
ticket (Q5 kept strata live; Q4 kept radiance a NEW honest id — nobody
quietly moved the fleet's model). If the strata pod instead sits Pending
here, radiance's 110 request never left the node — that is the designed
arithmetic, not a defect to chase (the old unconditional "restore
afterwards" shape predates 110 and no longer describes this node).
Record the workingSet/RSS split after
restore against step 3's baseline — that pair of deltas is the acceptance
file's tail: the owner's "good metrics from Radiance" set is complete only
with the before/after both sides.

**[2026-11-22 C06 — the runner check above moved; annotate, never rewrite.]** The
curl above still verifies the RESTORED strata lane after the handshake; what it no
longer verifies is the hourly runner — the 2026-11-22 ruling (chain cf-106 OQ-14 →
2026-11-09 strata-q4 → 2026-11-22) moved the runner literal to
`gpu-ai/qwen3.8-flash-next-radiance`, so a strata-lane 200 and a radiance-lane 200
are now two separate receipts, and the roster note carries the routing table.

## Step 11 — Rollback

Three classes, cheapest first — and the command law holds here too: this
step's repo moves are git changes human-run, picked up by ArgoCD's own
reconciliation.

**(i) radiance-only.** [2026-11-28 cf-160: this recipe is the gpu-ai era — the
lanes, hops and entries moved to services/gpu/prod/values.yaml with the fleet, so
after the relocation the radiance rollback is a revert of the cf-160 C02 wave (gpu
gains the entries/hops/lanes, gpu-ai's strip rides the same commit), never a
re-comment of the gpu-ai blocks.] C04 wired radiance ADDITIVELY (every strata byte
untouched), so rolling the engine back was exactly two comment flips in
`services/gpu-ai/prod/values.yaml` — the `charts.radiance` entry and the
`peers.radiance` block — as a git revert/change PR. ArgoCD's prune removed
the `gpu-ai-radiance` Application on its own; llama-swap simply lost the
peer route (its own pods never depended on it). No naming-wave bytes move.

**(ii) NAMING WAVE — the lockstep-revert law.** One `git revert` RANGE over
the wave reverts the WHOLE of it — the flip shipped as a single commit
(D20: flip + chart + entry swap in one) and C08's first-party conversion is
the wave's second naming-bearing commit, so the range covers BOTH. NEVER
SPLIT THE PAIR: reverting the plugin entry alone restores `amd.com/gpu: 2`
on gpu-ai
but the gpu-ai OVERLAY flip leg (the `gpu-8060s` resources block, D21/B1)
must revert IN LOCKSTEP in the same range — a node advertising the named
pools beside a llama-swap already flipped to the APU name is fine, but a
reverted plugin beside an UN-reverted overlay flip strands the next
llama-swap restart on a name the node no longer offers (§R6-Q4's row 4 is
the migration/rollback authority). The C08 half reverts the same way on its
own when only the conversion must roll back: the DaemonSet swap is
name-mirror-image (the prune+create lands back on the old object names in
one sync). Check-out discipline: `git revert` of the wave's commits, one
range, one sync cycle.

**(iii) vllm re-enable (unrelated lane, for completeness).** The C01 disable
is fully reversible by uncomment: `charts.vllm` + `peers.vllm` in the
service file + the three `qwen3.8-27b-vllm` catalog rows, one PR. History
record: `gpu-ai-vllm` sat at 0 replicas out-of-band BEFORE the ticket —
this repo never added a `replicas: 0` key (owner Q3 ruling) — so whoever
zeroed it owns that fact (RESEARCH OQ6) and a re-enable sync returns one
replica with no GitOps archaeology.

## Step 12 — per-lane scale-up acceptance (added by the multi-instance wave, 2026-11-22)

The roster wave parked three more radiance releases (`radiance-q27`,
`radiance-flash-tp1`, `radiance-q27-tp2`) and turned strata into a claimed lane at 0 —
the roster table, the claim math and the combination verdicts are in
`.agents/notes/radiance-multi-instance-roster.md`. Accept any parked lane with this
shape; it adds no repo-side mutation — reads, curls, and the OWNER-EXECUTED scale acts
per lane.

**(a) 502-idle receipt first.** While a lane rests at `replicas: 0` its peers hop must
answer the 502 peer-proxy error (cf-143 D57's loud-refusal law — the idle lane answers
loudly, never silently). Through the outer chain:

```bash
curl -sS -o /dev/null -w '%{http_code}\n' https://llama.spencerslab.com/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"qwen3.8-27b-radiance","max_tokens":8,"messages":[{"role":"user","content":"ack"}]}'
```

Expect `502`. A 200 here means the lane is UP out of band (an owner scale act — not a
repo change), and git-vs-live needs reconciling before anything else is accepted.

**(b) Scale up (OWNER-EXECUTED), then the boot-print capture.** The capture is the leg
the lane's numbers ride on — the cf-143 D28(6)/D30(2) printed-budget law: read the
printed tiers, sum them, and pin the held value against the print. The held values are
OQ-F (110, the fn-class pair flash-TP1 rides) and OQ-G (24Gi, the q27-class pair; the
q27 lane's own 24Gi is the cf-144 P05 pin); an UP move happens ONLY by a fresh owner
ruling, never by a console edit or a chart tweak.

[2026-12-03 cf-161 D27 — dated rider: that fresh owner ruling LANDED the same
day for the q27 class — OQ-G moves 24Gi -> 40Gi (radiance-q27, -q27-tp2,
-q27-i4r), so at this step the print pins against a 40 limit (pinned-pinned bar
<= ~36, tier 16, printed 28-32 inside 40, boot print adjudicates); the 110 + 40
= 150 SCHEDULE-BLOCK against a 110-class lane is directly in force here — scale
q27 up only with the 110-class lanes DOWN. One ledger, once: the radiance-q27
lane's D27 bracket in services/gpu/prod/values.yaml. OQ-F's 110 pairs are
unchanged. The 24Gi sentences above are the pre-D27 record.]
[2026-12-05 cf-161 D32/D33, dated — epoch-B recompute of that SCHEDULE-BLOCK:
the gpu guest was enlarged to 172.65 GiB (capacity/allocatable 181035592Ki;
allocatable-class ~171, not ~140; U-35 owner-confirmed physically backed), so
at this step the RAM face no longer refuses the pair — i4r-at-120 + a q27-at-40
pair (160) is SCHEDULABLE again — while any two 110+-class lanes stay blocked
and the deliberate scale-up discipline is UNCHANGED. The 150 > ~140 sentence
above is the ~140-era record.]
[2026-12-05 cf-161 D36, dated — CO-BOOT LAW CORRECTION of the rider above
(annotate never rewrite), and it is this step's operating rule: that (160)
verdict priced only the two lanes. This node books 22.60 GiB of standing
co-tenant requests (46 non-radiance pods), so the scale-up row is 120 + 40 +
22.60 = 182.60 against 172.65 allocatable (181035592Ki exactly) — the pair
Pends unless the co-tenants drain first. At this step still read the scale
discipline as: one 110+-class lane up, everything else down, co-tenants
counted.]

```bash
# OWNER-EXECUTED — operator runs this, never GitOps-ized (Q10; git stays parked):
kubectl -n default scale deploy/gpu-ai-radiance-q27 --replicas=1
```

Wait out the startupProbe envelope (30-minute class, `/health`), then read the boot:

```bash
kubectl -n default logs deploy/gpu-ai-radiance-q27 --tail=-1 \
  | grep -iE 'pinned|budget|argv|wire|P2P'
```

The wrapper's startup echo is the D43 visibility receipt for the COMPOSED argv —
`kubectl describe` shows wrapper + env, never the final vector, so this echo (not the
render) is what the engine actually received. Compare the printed budget terms against
the lane's held value and record the pair; the git-side twin of the equality is the
suite's composed-vector law.

**(c) The 502 → 200 flip.** Repeat leg (a)'s curl: expect a 200 completion on the
lane's own served id. The flip 502 → 200 with no git change IS the acceptance artifact
for the lane's route; a lane answering 200 while the roster table says 0 is git drift,
not health.

**(d) Park it back (OWNER-EXECUTED).** Return the lane to its rendered resting value;
git is authority, so a lane that stays UP past its recorded acceptance is drift:

```bash
# OWNER-EXECUTED — operator runs this:
kubectl -n default scale deploy/gpu-ai-radiance-q27 --replicas=0
```

**(e) Strata extra leg — the ROCr receipt before any restore-back.** Before restoring
strata, re-check the C04 determinism receipt on the CURRENT host state: host `rocminfo`
first, and remember the claim pins WHO may schedule beside the lane, not WHICH chip the
container enumerates (the `/dev/dri` hostPath half stays outside plugin accounting; the
UUID arm only bites where the host reports nonzero `unique_id`s — a zero renders
`Invalid-UUID` and the ordinal law alone decides). Then the step-10 handshake and the
roster note's bring-up order (fn's request off the node first) govern.

## OPEN — measure (nothing above answered it)

- The 8×200K concurrent start on THIS host (OQ3) — step 6's run is the
  first known datum anywhere; whatever it prints replaces the envelope
  arithmetic as the authority for the scalars. Cf-144 dated: at TP2 the
  lever is the prefix tier, and the first TP2 boot's print is additionally
  the authority for the memory DOWN re-pin of the HELD scalar (P11 — a
  post-boot owner-receipt leg, never a number predicted ahead of it).
- Prefill/decode measured on the lab's x4 at the shipped chunk — step 7's
  bands are expectation classes, not lab numbers (the shipped chunk moved
  4096→2048 at TP2, cf-144 P04: the re-read at 2048 is the live item).
- Power cap — whether this board caps the OCuLink-mounted cards at the
  ~120 W class stays OPEN (doc §3): read sclk ramp and `power_cap_usd`
  under sustained decode in the TP2 acceptance run and compare against the
  slot-mounted 210 W norm; expectation, not claim — decode falls with the
  ceiling, prefill mostly not.
- Whether the `ram=DIR` shared n-gram-table form (doc §10 item 4) pays off
  across the two ranks — OPEN — measure per doc §7; the default `disk`
  placement is what ships, and `amdgpu.no_system_mem_limit=1` belongs only
  to a ram=DIR adoption decision.
- Whether a second concurrent image-pair request behaves differently from
  the single image leg — not sourced anywhere; record if tested.

*(end of runbook — every constant above mirrors the shipped charts/values at
merge time; if a file disagrees with this document, the chart is authority
and this document is the bug.)*
