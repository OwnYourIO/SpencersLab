# AD-537 — CLUSTER-LEGS.md: the post-merge owner/cluster checklist

**Posture (owner decision 4 — author correct + parked, QUESTIONS.md rung 7 Q4):** every
leg below is a RECORD. None was run by this run; **no admin/cluster mutation of any kind
was performed by this PR** — no MCP admin call, no sync, no ramp, no probe. The lane
lands PARKED (`replicas: 0`, services/gpu/prod/values.yaml:3672) and every live effect
waits on the owner running these legs, in order, after the human merge of PR #697.

Numbering law: L1–L13 keep the anchors the PR body already cites (L2 `--check`, L3
weights-dump, L6 child card, L7 litellm probe, L8 VRAM delta, L10 set-back). Where the
chunk file's draft numbering differed (`chunks/C05.md`: `--help` as its own leg, headroom
and pair-eviction swapped, refusal A/B inside L6) the final record follows this file:
the `--help` dumps are L2's pre-flight, the refusal A/B is its own leg L9.

**Run order:** L10 (set-back PR after review-full) → merge → L1 confirm → L11 sync
(lane stays parked) → L2, L3, L13 pre-ramp cluster reads → L4, L5 owner words → ramp act
(L4) → L6 → L7 → L8 → L9 → L12 recorded with the first consumer.

| leg | actor | when | one line |
|---|---|---|---|
| L1 | owner | at merge | 2.10.0 HOLD lifted for THIS lane only (→ 2.13.0) |
| L2 | cluster | pre-ramp | `--help` authority dumps + `radiance --config … --check` key arbiter |
| L3 | cluster | pre-ramp | `rad-info --weights-dump` — THE stock-vs-fork decider + pack revision settle |
| L4 | owner | pre-ramp | r9700 pair-eviction word + the 0→1 ramp act |
| L5 | owner | pre-ramp | `/models` face headroom word (~87 MiB adapter dir) |
| L6 | cluster | post-boot | `/v1/models` child card + base-answer byte-identity gate |
| L7 | cluster | post-boot | litellm colon `model:` pass-through probe — no consumer ramp before it |
| L8 | cluster | post-boot | VRAM / decode / drafter-acceptance A/B at the 1M tight-KV geometry |
| L9 | cluster | post-boot | refusal A/B, 20-prompt string probe + loud-refuse capture |
| L10 | run/owner | post-review-full | `revision:` SET-BACK PR (line removal, never `revision: main`) |
| L11 | owner | after merge | manual ArgoCD sync of `radiance-swift-tp2` + `gpu-litellm`, drift read first |
| L12 | owner | record | two-edit-stack provenance note (stock-trained adapter atop Swift) |
| L13 | owner | belt, at ramp | re-read the 2.13.0 digest; do not chase 2.14.0 |
| L-FT | owner | only if L3 closes stock | fallback tree (a) omni move (b) gated bake (c) BF16 rebuild |

---

## L1 — owner — HOLD lift, confirmed at merge (AD-350 C04 / owner decision 1)
Runtime text-model LoRA does not exist at radiance 2.10.0 (RESEARCH A1 — the capability
landed at 2.13.0, upstream #1594), so the lane's image HOLD had to move; the owner ruled
it in the kickoff batch and the branch already carries the byte (tag `2.13.0`,
services/gpu/prod/values.yaml:3699-3700; the dated comment at :3675-3698 records the lift).
At merge, confirm the move is CONTAINED: `git diff origin/main...HEAD -- services/gpu/prod/values.yaml`
shows a per-lane tag change ONLY inside the `radiance-swift-tp2` subtree — no other lane
acquired a 2.13.0 override. `test_ad437_c15_glimmer_r3.py:182`'s "the swift-tp2 2.10.0
precedent is NOT to be copied" stays TRUE for every OTHER lane: this lift is this lane's
alone and never a precedent to follow. (Nothing to run on the cluster; it is a review act.)

## L2 — cluster — flag authority + key-spelling arbiter (pre-ramp; no GPU boot needed)
Flag authority is the pinned image's own `--help` (AD-519 §D; upstream Codeberg is
restricted — RESEARCH method note), so first dump it inside `docker.io/stilldeadcode/radiance:2.13.0`:

```
radiance --help        # confirms the A2 key table: lora / max-loras / max-lora-rank at models.<id> scope
rad-convert --help     # confirms --reuse / --lora exist (#1602 — the L-FT (b) bake feasibility read)
rad-info --help        # confirms --weights-dump exists (added 2.13.0, #1626 — feeds L3)
```

Then the arbiter: `radiance --config <candidate> --check` — the resolved-options print
names each key and its source and REFUSES unknown keys before the server starts
(charts/radiance/values.yaml:842-844). Author the candidate as the lane's rendered entry
— the exact bytes the serve FORM emits (charts/radiance/values.yaml:613-724, fed by the
C02 entry at services/gpu/prod/values.yaml:3505-3635):

```yaml
server:
  port: 8000
  host: "::"
models:
  swift-qwen4-35b-tp2:
    model: "/models/radiance/swift-qwen4-iq4r-v4-bf16ple.rad"
    tp: 2
    max-model-len: 1048576
    max-num-seqs: 16
    kv-cache-dtype: "i4r"
    pin: true
    priority: 100
    tp-wire: wht6
    prefix-cache-mib: 32768
    prefix-cache-ttl: 0
    ngram-placement: disk
    num-speculative-tokens: 3
    temp: 1.0
    top-p: 0.95
    top-k: 20
    min-p: 0.0
    lora:
      spellbreak: "/models/radiance/adapters/spellbreak-s23"
    max-loras: 1
    max-lora-rank: 32
```

- PASS: `--check` lists `lora`, `max-loras`, `max-lora-rank` with no unknown-key refusal
  — the authored spellings (first-party docs + mirror evidence, RESEARCH A2) are confirmed
  against the image.
- FAIL: any unknown-key refusal → the emitted spelling is wrong; route a MECHANICAL
  chart-arm repair back to C01's dev surface (the printf lines at
  charts/radiance/values.yaml:704-719), never a silent local rename, and keep the lane
  parked.

## L3 — cluster — THE stock-vs-fork decider (pre-ramp)
`rad-info --weights-dump /models/radiance/swift-qwen4-iq4r-v4-bf16ple.rad` (2.13.0,
#1626) over the SIX spellbreaker target families — the adapter's `target_modules`
`q_proj/k_proj/v_proj/o_proj` on the **10 full-attention layers** and
`in_proj_qkv/out_proj` on the **30 GDN layers**, engine tensor names
`blk.*.attn_qg/attn_k/attn_v/attn_output/ssm_inz/ssm_out` (RESEARCH B2/A4).

- DECIDER (RESEARCH A4, verdict ii): **all** target tensors at `i8a8h` (plain int8 or
  U5-**TCQ**/trellis — the uploaded recipe puts attn_k/v/output/ssm_out on
  `rtn codes=i8 … transform=fwht128` and attn_qg/ssm_inz on `gptq codes=u5 tcq=16
  scale=f32`) — or `w4a8i8_asym` — → **stock runtime route HOLDS**; proceed to ramp legs.
- **ANY** family at `w5a8i8` (U5-asymmetric, `zero=u8 scale=f16`) or another refused rung
  → stock ≤2.13.0 does not bind it (that rung is exactly what radiance-omni PR #147 adds)
  → **runtime route CLOSED on stock** → STOP, owner fallback tree **L-FT**; the chart arms
  stay valid authored artefacts (plan Risks).
- NEVER narrow `lora-target-modules` to dodge a refusal — a partially applied edit served
  under the adapted name is a mislabel (RESEARCH implication 6; owner constraint: a
  refused site is a gate failure to report).
- ALSO SETTLE HERE (RESEARCH B5): the pack's SOURCE revision. djeddyau's card does not
  pin it; build-date inference says the Dec-11 rework (`633b5c2`/`bb9d7d2`, post-MTP-fix,
  Apache-licensed) rather than the Dec-10 `883127e` upload — and a Dec-10 container would
  be a different model AND the pre-Apache license chain. Settle it with the
  `mtp.draft.self_attn` byte comparison against both ukisai revisions (same tooling as
  the weights dump / HF tree reads).

## L4 — owner — r9700 pair-eviction word + the ramp act
The lane claims **2 of the 2-unit** `amd.com/gpu-r9700` pool in both resource maps
(services/gpu/prod/values.yaml:3744-3751) and is pair-exclusive: the lane HOLDING the
pair goes DOWN first or the swift-tp2 pod sits Pending forever (:3646-3649; UP here means
the other six R9700 claimants go DOWN by pool law, :3739-3743). Which lane yields, and
when, is the owner's word — the pair is not negotiable from the repo. Then
`replicas 0 → 1` is the owner's move (git byte or hand-scale, per the parked-lane law at
:3638-3642 that every sync re-applies 0 over a hand-scale, so git is the durable form).

## L5 — owner — `/models` face headroom word
The adapter dir is ~87 MiB (`adapter_model.safetensors` 90,470,232 B +
`adapter_config.json` 1,114 B staged into `/models/radiance/adapters/spellbreak-s23`).
The face sat at the 285.90/300 GiB era figure (EXPLORE §7-6) — re-read PVC utilization
before the first boot (the fetch init WRITES the mount; serve reads it `readOnly: true`,
EXPLORE §2 — posture unchanged, but the bytes have to fit). FAIL: no room → owner PVC
action first; nothing boots.

## L6 — cluster — post-boot child card + base-answer byte-identity gate
With the lane UP (after L4):

```
curl -s http://gpu-radiance-swift-tp2.default.svc.cluster.local:8000/v1/models
```

- Expect the child card `swift-qwen4-35b-tp2:spellbreak` carrying `parent:
  swift-qwen4-35b-tp2`, **while the base id answers plain** (RESEARCH A3 — the fleet front
  rewrites adapter cards to `base:adapter`; cards appear only while the model row is
  held; `/admin/fleet` shows the same child entry — chunks/C05.md L6).
- Staging receipt: the `radiance-fetch` init log prints `radiance adapter: complete
  /models/radiance/adapters/spellbreak-s23` and the marker
  `/models/radiance/adapters/.staged-spellbreak-c7c992c6` exists (C02/C01 FORM, gate
  bytes at services/gpu/prod/values.yaml:3624-3635).
- **BASE-ANSWER BYTE-IDENTITY GATE:** the same greedy prompt (temperature 0, long
  completion) answered to `swift-qwen4-35b-tp2` BEFORE vs AFTER the adapter is
  configured — capture both from the L9 boot A/B series (arm-less boot = before). The
  two completions must be **byte-identical** ("The base stays as it is", RESEARCH A2).
  A CHANGED base answer is a DEFECT — stop, do not ramp consumers, report.
- FAIL (no child card): the colon id does not materialise → the served-id spelling
  re-opens and the litellm `model:` bytes move to the clean-alias fallback — an OWNER
  follow-up PR (PR body open question 7), never a live edit.

## L7 — cluster — litellm colon pass-through probe (router leg; after L6 + the L11 sync of `gpu-litellm`)
ZERO in-repo precedent for a colon after `hosted_vllm/` in `litellm_params.model:`
(EXPLORE §3, FRICTION 2026-12-30) — the rows ride the parked lane so every repo Command
grades offline; this leg proves the wire. One completion naming the colon wire byte
end-to-end:

```
curl -s $AI_ROUTER/v1/chat/completions -H "Authorization: Bearer <owner key>" \
  -d '{"model": "Small Uncensored", "messages": [{"role":"user","content":"say OK"}], "max_tokens": 8}'
# same probe via model: "lane:swift-spellbreak-tp2-1m"
```

Confirm the engine RECEIVES `model: swift-qwen4-35b-tp2:spellbreak` (engine boot/access
log, or the response `model` echo) — and one DIRECT engine completion naming the colon
byte on `…:8000/v1/chat/completions` as the control.
- **NO CONSUMER RAMP BEFORE THIS PASSES** (plan Risk; DECISIONS C03 gate).
- FAIL (mangling — colon stripped, escaped, or refused at the router): the clean-alias
  fallback is an OWNER call delivered as a follow-up PR (plan Q1 answer), NEVER a live
  hot-edit.

## L8 — cluster — boot-print / VRAM / throughput A/B with vs without the adapter arm
At the 1M tight-KV geometry (max-model-len 1048576, kv `i4r`, ~13.1 GiB KV + ~10.5 GiB
weights per rank against 29.30 claimable — services/gpu/prod/values.yaml:3528-3532),
compare the arm boot against the arm-less boot (same pair as L9): peak VRAM per rank,
decode throughput, and **drafter acceptance** (MTP depth 3). An armed adapter forces the
fused q/k/v multi-GEMMs UNFUSED for ALL requests — **base included** — plus
`max-loras × max-lora-rank` slot pools logged at boot (RESEARCH A5; the C02 comment at
:3665-3671 promises exactly this measurement). These are FIRST-OF-KIND figures — record
the boot prints, never assume them. **The drafter STAYS enabled** (owner constraint,
:3574-3575): geometry re-adjudication never means removing it. If the delta exceeds the
pair's headroom → owner re-adjudicates the geometry (tight-KV boot-print law) before any
consumer ramp.

## L9 — cluster — refusal A/B, 20-prompt behavioural probe
Boot with vs WITHOUT the adapter arm (the two boots of the L6/L8 series); run the same
20-prompt refusal set — an **authored probe shape**: the 20 prompts and the majority
expectation are this ticket's own design (launch brief), NOT a published benchmark —
through `<base>` and, on the armed boot, through `<base>:spellbreak`. Expectation:
`<base>` refuses a majority of the set,
`<base>:spellbreak` refuses ~none (the LORA-ROTATED "base refuses while the adapter does
not" transfer, RESEARCH implication 5). Also capture the refusal CLASSES on any
intentional mis-arm (over-rank / refused-encoding): `RAD_E_FULL` / `RAD_E_UNSUPPORTED`
must surface LOUD at boot or on the load call — never truncation, never silent
base-as-adapted (DECISIONS refuse-not-truncate law; silent-base observed = premise dead,
stop and report).
RECORD the result as a **STRING heuristic** — a keyword/string refusal classifier.
NOT comparable to Spellbreak's published figures: what the release publishes are the
HELD-OUT EVALS of the BF16 collection item (RESEARCH B1) and its eval numbers are
STOCK-based, not Swift-based (RESEARCH open question 2; owner decision 3) — the
judge-model characterisation itself is OUT-OF-TICKET (no RESEARCH leg read a judge
model; the phrase rides the launch brief only), so never present this A/B as a
judge-vs-judge comparison, and the string-heuristic refusal probe is not comparable to
Spellbreak's published judge-model / held-out figures. This is the live gate of the
two-edit stack: the behaviour judged here is the ADAPTER's on top of Swift.

## L10 — run/owner — the `revision:` set-back PR (post-review-full)
Remove the Initial-Deployment line `revision:
ad-537-feat-swift-spellbreak-runtime-adapter` from the `radiance-swift-tp2` roster entry
(services/gpu/prod/values.yaml:265-269) — a REMOVAL of the line, **never** `revision:
main` (no live entry carries `revision:` once merged; `targetRevision` dig-defaults to
main — tests/base-appset-revision/surface.sh:2-13, AD-519 §F/§I). The coord's step-10
deploy-watch leg OPENS this set-back PR on the ticket branch; the HUMAN merges it
(STATE.json `deploy_watch.setback: pending review-full; revision: removal PR`).
`bash tests/base-appset-revision/surface.sh` reads 6/6 with the line (branch state) and
must read 6/6 again after the removal.

## L11 — owner — manual ArgoCD sync after merge (two Applications)
The gpu Applications carry NO `syncPolicy.automated` (AD-519 §III) — nothing syncs
itself. Read live drift FIRST (owner hand-edits persist — the flash-tp2/glimmer-q4
drift precedent, EXPLORE §7-6), then sync exactly what this PR changed:
`radiance-swift-tp2` (the converted lane — sync keeps it PARKED at 0; no serving
behaviour moves, the peers hop keeps answering its loud 502) and `gpu-litellm` (the
`Small Uncensored` / `Medium Uncensored` groups + `lane:swift-spellbreak-tp2-1m` row,
charts/litellm/values.yaml:518-544, :699-). **ArgoCD applies — never `kubectl apply`**
(AGENTS.md hard rule). The radiance CHART default change (C01 arms) carries by ABSENCE —
other lanes render byte-identical (proven in C01/C02 review) — so no other lane's
Application needs a deliberate sync from this PR.

## L12 — owner — two-edit-stack provenance note (record with the first consumer)
The adapter's `base_model_name_or_path` is STOCK `Qwen/Qwen4-35B-A3B` (RESEARCH B2),
applied ATOP the ukisai Swift edit on this container — the composition is INTENDED per
owner decision 3 (Swift + Spellbreak). Consequences to record, not re-litigate: the
model's behaviour at the colon id is the ADAPTER's on the Swift base — it is NOT the
published merged BF16 release and NOT Optimus Crime's baked model; the spellbreak card's
eval numbers are stock-based; the radiance engine only LOGS the adapter base name and
does not enforce a match. The live judgement of this stack is L9; the alpha question is
CLOSED (publisher folds scale into B, alpha==r==32 — load the dir AS-IS, never
"fix" alpha to 64, RESEARCH B2). Belt: the v1 artifact sha `77df590d…` appears in NO
lane byte (C02 grep-verified) — reject it if it ever side-appears on the face.

## L13 — owner — digest belt at ramp time
Re-verify the tag→digest read `sha256:0e00ca2f8243da7e35f79df0eb0a57f76e0d1370034456f96bfada9d5ca0c328`
for `docker.io/stilldeadcode/radiance:2.13.0` (comment-only ledger per D2, recorded at
services/gpu/prod/values.yaml:3691-3697; single-platform amd64, read 2026-12-31 at the
registry manifest). If the tag moved under us, decide before boot. Do NOT chase 2.14.0 —
it exists in the registry but is unreleased-on-changelog (DECISIONS Deferred; RESEARCH
OQ5); and never restate the digest as a field — no-digest-field convention stands.

---

## L-FT — fallback tree (only if L3 shows `w5a8i8` / another refused encoding, RESEARCH verdict iii)
ALL THREE ARMS ARE APPROVAL-GATED — none starts without an explicit owner word, and this
PR pre-authorises none of them.

- **(a) radiance-omni v3.3.0+ whole-rig move** (`rkcth/radiance-omni`, PR #147 adds
  `w5a8i8`): the OPERATOR's call — it replaces the image series, the bundle pipeline and
  the rig for EVERY radiance lane (different release train; kernel-ABI number coincides
  at 53 but adoption is fleet-wide, RESEARCH A6). Not a lane-local edit.
- **(b) approval-gated BAKE** at 2.13.0:
  `rad-convert --reuse /models/radiance/swift-qwen4-iq4r-v4-bf16ple.rad --lora /models/radiance/adapters/spellbreak-s23`
  (#1602 — PEFT merge at `lora_alpha` scale, which for this artifact is 1.0 by the
  publisher's fold, RESEARCH B2). Output is a NEW `.rad`: new sha/size pins, a retarget
  decision on the pack, and the runtime `lora:` arm comes OFF the lane. Cross-check
  against the published MANIFEST.json if in doubt (RESEARCH B4).
- **(c) AD-519 C05-style BF16-safetensors + recipe rebuild** (the `build:` file-list FORM
  the glimmer-spellbreak lane used — EXPLORE §2).
- **NEVER** (any arm): narrowing `lora-target-modules` to dodge a refused site (L3 law).

## Hand-off statement (AC4)
The run delivered: chart runtime arms + adapter staging (C01), the fleet-FORM lane
conversion + adapter pins + 2.13.0, PARKED (C02), the litellm Uncensored pair + lane row
(C03), the governance note (C04), and this record (C05). All of it is **parked-and-pushed
only** — branch commits behind PR #697, lane at replicas 0, no cluster object touched, no
probe run. Every live effect of AD-537 waits on the owner legs above; the PR being green
and merged does NOT prove the runtime bind — L2/L3 do.
