#!/usr/bin/env bash
# 2026-11-cf-160 C02 — the relocation parity + Q9 pair-table checker
# (chunks/C02.md Tests: "parity grep script ↔ AC4", "sentinel/placeholder 1:1
# grep ↔ AC7", falsifiers (a) pair-skew and (b) stale-host plant). This is the
# tests/services/ grep-parity surface the plan's Commands block names — the
# relocated lanes' steady state, checked against the tree WITHOUT helm unless a
# leg explicitly renders (those SKIP loudly when the binary is missing).
#
# AC map (each leg names the criterion it covers):
#   p1 gpu trio entries + four Applications      ↔ AC4
#   p2 gpu-ai radiance strip (parsed-absent)     ↔ AC4
#   p3 gpu-ai-radiance literal sweep (NO
#      exemption since cf-161 C03)                   ↔ AC4
#   p4 Q9 pair table + premise arithmetic
#      + byte-unchanged lane substance           ↔ AC5
#   p5 stay-300Gi (no 500Gi anywhere, no
#      modelsPvcSize values leg)                 ↔ C02 task 2 / Q11
#   p6 no new OVERRIDE placeholder without a
#      custom-values/gpu twin; no hf-token ADD   ↔ AC7 / D8
#   p7 gpu strata hop + gpu-ai strata hop        ↔ AC6 / AC8
#   p8 render leg: charts/base over services/gpu renders exactly the nine
#      gpu-radiance* Applications, zero OVERRIDE_ sentinels leak   ↔ AC4 / AC7
#
# Designed-RED at test-write: every relocation leg is red until C02 lands (the
# lanes still ride gpu-ai today). Falsifier plants run on TEMP copies only.
#
# Run from the repo root:
#   bash tests/services/radiance-relocation.sh          # p1..p8
#   bash tests/services/radiance-relocation.sh p4       # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
export PATH=$HOME/.local/bin:$PATH

GPU_VALS="services/gpu/prod/values.yaml"
AI_VALS="services/gpu-ai/prod/values.yaml"
CUSTOM_GPU="custom-values/gpu/prod-values.yaml"
BASE_CHART="charts/base"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8; do WANT["p$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^p[1-8]$ ]] || fail "unknown check id '$a' (expected P1..P8)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- p1: the gpu charts: roster carries all nine entries (AC4 trio legs) ---------
# Seven since C04 (six at rework C03), EIGHT since cf-161 D40 when the eighth
# release (radiance-q435) landed with its charts: entry — and NINE since cf-161
# D55, when the q435 TP2 sibling landed the same way. The cf-161 first round's
# q27-i4r joins the shape check too (the p8 wave has pinned it since landing).
if want p1; then
  python3 - "$GPU_VALS" <<'PY' || fail "p1: the gpu charts: roster is not the relocated eleven (C02 AC4 / rework C03 / C04 / D40 / D55 / cf-255)"
import sys, yaml
doc = yaml.safe_load(open(sys.argv[1])) or {}
charts = doc.get("charts") or {}
errs = []
want = {
    "radiance": None,                      # keyless: the chart dir matches the appName
    "radiance-q27": "radiance",
    "radiance-flash-tp1": "radiance",
    "radiance-q27-tp2": "radiance",
    "radiance-q27-i4r": "radiance",
    "radiance-i4r": "radiance",
    "radiance-long-context": "radiance",
    # [2026-12-08 cf-161 D40, dated: the eighth release rides the same chart dir;
    # its entry is the p8 appset wave's peer, so a missing key here is a hop that
    # routes to a release which does not exist.]
    "radiance-q435": "radiance",
    # [2026-12-10 cf-161 D55, dated: the ninth release — the q435 TP2 sibling —
    # rides the same chart dir, same appset-name law as its sibling's row above.]
    "radiance-q435-tp2": "radiance",
    # [2026-12-12 cf-255, dated: the TENTH + ELEVENTH releases — the STOCK Swift
    # Qwen4-35B-A3B IQ4R PAIR (radiance-swift TP1 W7900 + radiance-swift-tp2 TP2
    # R9700) — ride the same chart dir, same appset-name law as their q435 siblings.]
    "radiance-swift": "radiance",
    "radiance-swift-tp2": "radiance",
}
for key, chart in want.items():
    entry = charts.get(key)
    if not isinstance(entry, dict):
        errs.append(f"charts.{key} ABSENT on gpu — the release that peers.{key} proxies to does not exist "
                    "(the appset law: key drift silently breaks the hop routes)")
        continue
    if entry.get("namespace") != "default" or str(entry.get("ServerSideApply")) != "false":
        errs.append(f"charts.{key} = {entry}, want namespace default + ServerSideApply \"false\" (llama-swap family shape, gotcha 6)")
    if chart is None:
        if "chart" in entry:
            errs.append(f"charts.{key} carries a chart: override — the fn entry is keyless (chart==appName)")
    elif entry.get("chart") != chart:
        errs.append(f"charts.{key} chart= {entry.get('chart')!r}, want {chart!r} (one chart dir, eleven releases)")
    if "version" in entry or "repository" in entry:
        errs.append(f"charts.{key} carries external keys — internal entries only")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  ok "p1: gpu charts: roster carries radiance (keyless) + the ten chart:radiance overrides, internal shape, SSA false (C02 AC4 / rework C03 / C04 / D40 / D55 / cf-255)"
fi

# --- p2: the gpu-ai strip, parsed-absent (AC4) ----------------------------------
if want p2; then
  python3 - "$AI_VALS" <<'PY' || fail "p2: active radiance config remains in services/gpu-ai (C02 AC4)"
import sys, yaml
text = open(sys.argv[1]).read()
doc = yaml.safe_load(text) or {}
errs = []
for key in ("radiance", "radiance-q27", "radiance-flash-tp1", "radiance-q27-tp2"):
    if key in (doc.get("charts") or {}):
        errs.append(f"charts.{key} still ACTIVE in the gpu-ai roster")
    if key in doc:
        errs.append(f"top-level {key}: subtree still ACTIVE in the gpu-ai file")
peers = (((doc.get("llama-swap") or {}).get("config") or {}).get("peers") or {})
for key in ("radiance", "radiance-q27", "radiance-flash-tp1", "radiance-q27-tp2"):
    if key in peers:
        errs.append(f"config.peers.{key} hop still ACTIVE on gpu-ai — routes the relocated ids to a dead host")
# The commented vllm lane is gpu-ai's own dormant history (C02 keeps it).
live_radiance = [ln for ln in text.splitlines()
                 if not ln.lstrip().startswith("#") and "radiance" in ln]
# Comments/history exempt by pattern — but a live line naming radiance must
# not survive; allow the strata hop's own lines (they never name radiance).
if live_radiance:
    errs.append(f"{len(live_radiance)} live (non-comment) line(s) name radiance in the gpu-ai file: "
                + " | ".join(ln.strip()[:70] for ln in live_radiance[:4]))
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  ok "p2: gpu-ai carries no ACTIVE radiance entry/subtree/hop — only comments and the retained strata + dormant vllm history (C02 AC4)"
fi

# --- p3: the gpu-ai-radiance literal sweep (AC4 parity grep) --------------------
sweep_hits() {  # $1 = repo-root-ish dir -> offending (non-annotated) hits
  grep -rn 'gpu-ai-radiance' "$1/services/" "$1/charts/llama-swap/tests/evidence/" 2>/dev/null \
    | while IFS= read -r h; do
        line=${h#*:*:}
        case "$line" in \#*) continue ;; esac
        printf '%s\n' "$line" | grep -qiE 'cf-160|formerly|was|pre-move|histor|re-?pin|relocat|era' || printf '%s\n' "$h"
      done || true
}
if want p3; then
  bad=$(sweep_hits .)
  [ -z "$bad" ] || fail "p3 (C02 AC4): un-annotated gpu-ai-radiance literals survive under services/ or the peers evidence (cf-161 C03 deleted the last exempt evidence file — no exempt surface remains):
$bad"
  # Falsifier (b) — the stale-host plant (T4 law): a temp tree whose gpu values
  # carry a planted gpu-ai-radiance hop must redden the sweep BY FILE.
  probe=$(mktemp -d)
  mkdir -p "$probe/services/gpu" "$probe/charts/llama-swap/tests/evidence"
  printf 'charts:\n  radiance:\n    namespace: default\nllama-swap:\n  config:\n    peers:\n      radiance:\n        proxy: http://gpu-ai-radiance.default.svc.cluster.local:8000\n' \
    > "$probe/services/gpu/prod.tmp.yaml"
  mkdir -p "$probe/services/gpu/prod"
  mv "$probe/services/gpu/prod.tmp.yaml" "$probe/services/gpu/prod/values.yaml"
  hits=$(sweep_hits "$probe")
  printf '%s' "$hits" | grep -q 'services/gpu/prod/values.yaml' \
    || { rm -rf "$probe"; fail "p3 teeth: a planted live gpu-ai-radiance host in the gpu values escaped the AC4 sweep — the pattern is text-blind (an always-pass)"; }
  rm -rf "$probe"
  ok "p3: no live gpu-ai-radiance host literal under services/ or charts/llama-swap/tests/evidence/ except annotated history lines (cf-161 C03: the U-6-era exempt artifacts are deleted); the planted stale host reddens the sweep (C02 AC4)"
fi

# --- p4: the Q9 pair table + byte-carried lane substance (AC5) ------------------
pair_check() {  # $1 = gpu values path
  GPU_VALS_ARG="$1" python3 - <<'PY'
import os, sys, yaml
doc = yaml.safe_load(open(os.environ["GPU_VALS_ARG"])) or {}
# The Q9 re-pin table (cf-160 batched ruling) + the lane facts (TP, claims,
# replicas, MAX_MODEL_LEN, packs). cf-161 C02 re-anchor, dated: the PACK
# columns move with the 2.4.1 ruling — the 1.x trunks (block-FP8 flash, MXFP4
# q27) are startup-REFUSED on every 2.x (RESEARCH §5: refusal by the name of
# the first such weight), so the byte-unchanged set ends at the pack ledger:
# the replacements are IQR-V4 (flash) and IQ8R-DFlash (q27), LFS shas
# registry-grounded 2026-11-30. Designed-red until C02 lands the swap.
# [2026-12-03 D27, dated: the q27 trio mem cells re-pin 24Gi -> 40Gi with the
# owner band ruling (DECISIONS D27) — guard-side staleness, the p4 diagnostic
# named exactly these three rows; TP/claim/pack columns are unmoved.]
# [2026-12-03 D29, dated: the REPLICAS column re-pins with the owner default
# ruling (DECISIONS D29) — fn 1 -> 0, radiance-i4r 0 -> 1: the D28 route flip
# moved the fleet-default id onto the i4r lane, so the git default boots i4r
# and the endpointless fn svc rests. The other five cells are unmoved.
# Python-side authority is charts/radiance/tests/radiance_testlib.py
# D29_DEFAULT_REPLICAS (bash-twin law, the LANE_POOL_CLAIM precedent below).]
# [2026-12-05 D33, dated: the i4r MEM cell re-pins 110Gi -> 120Gi with the owner
# RAM-ngram ruling (DECISIONS D32/D33, shape (a′) — PIN-law-mandatory 120 for
# the ~111 GiB runtime anon); the six sibling cells are unmoved. Python-side
# authority is radiance_testlib.I4R_MEMORY (bash-twin law again); p4's memory
# comparison stays byte-identical.]
# [2026-12-05 D36, dated: the long-context MEM cell re-pins 110Gi -> 120Gi with
# the owner RAM-ngram ruling on the lane that BOOTS (DECISIONS D36, owner
# CHOICE D36-A — 110 funds the ~93.8 GiB printed pin with 16.2 GiB of slack;
# 120 buys symmetry with the resting i4r lane and seqs headroom; boot print
# adjudicates); the five other cells are unmoved. Python-side authority is
# radiance_testlib.LONGCTX_MEMORY (bash-twin law again); p4's memory comparison
# stays byte-identical, and p4's pair-skew sed tooth stays fn-scoped: the
# FIRST memory: "110Gi" hit is fn's block, above every flash sibling.]
# [2026-12-07 cf-161 D39-B, dated: the q27 MEM cell becomes the fleet's first
# owner-ruled SPLIT — "20Gi", "40Gi" (request 20Gi by "Do 20GB", limit holds the
# cgroup ceiling; DECISIONS D39). The tuple was already (requests, limits), so
# p4's comparison logic stays byte-identical; the python twin is
# radiance_testlib.Q9_PAIR_TABLE (bash-twin law). SCOPE AMENDMENT (DECISIONS
# D39): -q27-tp2 and -q27-i4r take the same split in a follow-on DEV micro-lane
# — their cells stay uniform at today's bytes and re-pin on the next test-lane
# touch. [2026-12-07 cf-161 TEST-micro, dated: LANDED — the two trio-pair
# cells below re-pin to the split with the python twin table, the roster T2
# dict and the c05 pair arm; one band law now reads across three rows here.]]
TABLE = {
    "radiance":         {"tp": "2", "claim": "2", "replicas": 0, "mem": ("110Gi", "110Gi"),
                         "pack": "qwen3.8-next-flash-iqr-v4.rad", "lfs": "25aff8c9"},
    "radiance-q27":     {"tp": "1", "claim": "1", "replicas": 0, "mem": ("20Gi", "40Gi"),
                         # [2026-12-08 cf-161 D40, dated: the owner pack swap
                         # retargets THIS lane to the iq8r-v4 rung (29,618,270,208 B,
                         # lfs 474cb9fc…) to restore the drafter. The two TP2
                         # siblings keep the dflash rung by the same ruling, so
                         # their rows below are untouched — one lane's pack.]
                         # [2026-12-08 cf-161 D43, dated: the same lane drops to
                         # that ladder's i4r rung at its large depth (18,700,496,896 B,
                         # lfs d57d1428…); the sibling rows below stay on dflash by
                         # the same non-move ruling.]
                         "pack": "qwen3.8-27b-iq4r-l-v4.rad", "lfs": "d57d1428"},
    # [2026-12-13 owner ruling D-P41, dated — the ctx cell JOINS this row and the
    # default flips for it: radiance-flash-tp1 moves RADIANCE_MAX_MODEL_LEN
    # 262144 -> 524288 AND authors RADIANCE_ROPE_SCALING yarn:2 beside it (the
    # fleet's SECOND rope byte; the flash-next pack trains at 262144, YaRN x2 makes
    # 524288 legal — the long-context lane's own shape at TP1). The lane stays
    # PARKED (replicas cell unmoved); the TP1+rope boot is an owner leg. The p4 ctx
    # arm grades the byte; the rope byte's rendering is the radiance chart suite's
    # (rope-channel/receipt) law. Designed-red naming C12 until the env lands.]
    # [2026-12-13 cf-205 D-P44 owner ruling, dated: the REPLICAS cell moves with the
    # boot-state switch — 0 -> 1. This lane is now the fleet's one 110+-class default
    # boot (the identity moves off radiance-long-context, D29's exactly-one law
    # unchanged); the same commit evicts radiance-q435 for the W7900 card. The bind-
    # the-byte law is the same one the D35 riders below bind: an unruled flip reddens.]
    "radiance-flash-tp1": {"tp": "1", "claim": "1", "replicas": 1, "mem": ("110Gi", "110Gi"),
                         "pack": "qwen3.8-next-flash-iqr-v4.rad", "lfs": "25aff8c9",
                         "ctx": "524288"},
    "radiance-q27-tp2": {"tp": "2", "claim": "2", "replicas": 0, "mem": ("20Gi", "40Gi"),
                         # [2026-12-07 cf-161 TEST-micro, dated: 40Gi/40Gi ->
                         # the ruled split, DECISIONS D39 scope amendment]
                         "pack": "qwen3.8-27b-iq8r-dflash.rad", "lfs": "9388f4c0"},
    # cf-161 first round's rebased fifth (geometry identical to its q27-TP2
    # sibling) joins the pair read at rework C03, closing the loop that
    # predates it; the rework sixth mirrors fn (D12).
    "radiance-q27-i4r": {"tp": "2", "claim": "2", "replicas": 0, "mem": ("20Gi", "40Gi"),
                         # [2026-12-07 cf-161 TEST-micro, dated: the same
                         # split by the same ruling — trio-symmetric, row
                         # above]
                         "pack": "qwen3.8-27b-iq8r-dflash.rad", "lfs": "9388f4c0"},
    # [2026-12-05 owner ruling D35, dated]: replicas cells move with the boot-
    # lane flip — i4r 1 -> 0 (RESTS), long-context 0 -> 1 (default boot); the
    # exactly-ONE-110+-class law is unchanged, only the identity (D29 era).
    "radiance-i4r": {"tp": "2", "claim": "2", "replicas": 0, "mem": ("120Gi", "120Gi"),
                     "pack": "qwen3.8-next-flash-iqr-v4.rad", "lfs": "25aff8c9"},
    # C04's depth lane: fn's pack at the DOUBLED window — the first per-lane
    # RADIANCE_MAX_MODEL_LEN divergence in the fleet (524288 via yarn:2).
    # [2026-12-05 D36: mem cell 110Gi -> 120Gi, owner RAM-ngram ruling on the
    # boot lane (DECISIONS D36, CHOICE D36-A) — see the TABLE-head rider.]
    # [2026-12-13 cf-205 D-P44 owner ruling, dated: the REPLICAS cell moves with the
    # boot-state switch — 1 -> 0. R9700 pair exclusivity: this lane steps down so
    # radiance-swift-tp2 can claim BOTH cards; the D35 default-boot identity above is
    # the era record and the lane's shape (120Gi pair, yarn:2, seqs 3) is untouched.]
    "radiance-long-context": {"tp": "2", "claim": "2", "replicas": 0, "mem": ("120Gi", "120Gi"),
                              "pack": "qwen3.8-next-flash-iqr-v4.rad", "lfs": "25aff8c9",
                              "ctx": "524288"},
    # [2026-12-08 cf-161 D40, dated: the eighth row. TP1 on the W7900 pool at
    # claim 1, the ruled iq4r-v4-df2 pack (43,512,446,976 B), the SECOND per-lane
    # ctx divergence (native 1048576, no rope), and replicas 1 — the fleet's one
    # dated BOOT-NOW exception (DECISIONS D40). The replicas law below stays
    # exact: this row binds the ruling to the byte, so an unruled flip in either
    # direction reddens here.]
    # [2026-12-08 cf-161 D42, dated: the cell below re-pins 1 -> 0 — the park, by
    # owner ruling on the boot receipt (no gfx1100 kernel for this model's trunk op
    # forms; RESEARCH ROUND 9). Same law, other direction: this row now binds the
    # resting ruling, so a scale-up that skips the ruling reddens here too.]
    # [2026-12-08 cf-161 D46 owner ruling, dated: the cell re-pins 0 -> 1 — "set the
    # scale for q435 to 1". The boot is safe because the lane also authors the
    # engine process env that clears the LOAD-phase hyper-connection pin (RESEARCH
    # ROUND 13), and the byte makes the already-hand-scaled live release permanent
    # (no automated syncPolicy fights it, so the lane boots BY SYNC). The law is
    # the same one the D40 and D42 riders bind: an unruled flip either way reddens
    # here.]
    # [2026-12-13 cf-205 D-P44 owner ruling, dated: the REPLICAS cell moves with the
    # boot-state switch — 1 -> 0. The W7900 single card goes to radiance-flash-tp1 (one
    # 1/1 claimant UP per pool), so this lane's third ruling in the D40/D42/D46 chain is
    # an eviction, not a refusal: nothing about the lane's shape changed and its hop goes
    # endpointless (the loud 502) while it rests.]
    "radiance-q435": {"tp": "1", "claim": "1", "replicas": 0, "mem": ("24Gi", "40Gi"),
                      "pack": "qwen4-35b-a3b-iq4r-v4-df2.rad", "lfs": "22a77600",
                      "ctx": "1048576"},
    # [2026-12-10 cf-161 D55 owner rulings, dated: the NINTH row — the q435 TP2
    # sibling. TP2 on the R9700 pair at claim 2 (the tp/q27-tp2 cell shape), the
    # ruled iq5r-df2 bf16-PLE pack (67,977,080,832 B, lfs 2185b1f3… — a pack no
    # sibling shares), the FAMILY ctx figure (no ctx cell: 262144 is the row-less
    # default here — the pair geometry prices the window, this lane is NOT a ctx
    # divergence), and replicas 0 — PARKED AT LANDING by the ruling ("that
    # scale=0"), the same bind-the-byte law: an unruled flip either way reddens
    # here. Memory: the q27 TP2 class pair 20Gi/40Gi (the 16 GiB parking tier is
    # no addend of the 120-class; the disk-placed table streams).]
    # [2026-12-10 cf-161 D55a owner ruling, dated — the pack cells MOVED with the
    # lane's quad the same day the lane landed: "Ok, I don't want ANY i5 or i6 or 8"
    # (scoped "Sorry, just meant for 435, leave i8 in q27 and fn") reverted the tp2
    # file to the q435 lane's OWN ledger — this row now reads the SAME pack path and
    # lfs prefix as radiance-q435 (the q27 pair above is the pack-share precedent:
    # one ledger, two claimants, shared marker, ZERO fetch ever — the "pack no
    # sibling shares" sentence above is the D55-day record). The lfsSha ledger
    # machinery the D55 teeth round armed keeps its bite on the new prefix.]
    # [2026-12-10 cf-161 D57 owner ruling, dated — the memory pair MOVED with the
    # boot: "The TP2 lane actually took a little more ram than it was limited to, so
    # you'll need to increase that." The pod exceeded the 40Gi limit; the cell rises
    # to 40Gi/60Gi (the Q9_PAIR_TABLE twin re-pinned the same round; the tp/claim/
    # replicas/pack cells are untouched by the ruling).]
    # [2026-12-13 owner ruling D-P39, dated — the row GETS A CTX CELL: the "no ctx
    # cell: 262144 is the row-less default" D55 shape above is era record — this lane
    # now serves the model's NATIVE 1M ("BOTH FACES": the litellm lane row and this
    # env move together), no rope byte (native), PARKED, boot owner leg, declare-
    # solvable but tight against the buffers (the cf-255 swift-tp2 precedent class).
    # The raw catalog trio keeps the family figure (D-P43) — that surface is not
    # this table. Designed-red naming C12 until the env lands.]
    "radiance-q435-tp2": {"tp": "2", "claim": "2", "replicas": 0, "mem": ("40Gi", "60Gi"),
                          "pack": "qwen4-35b-a3b-iq4r-v4-df2.rad", "lfs": "22a77600",
                          "ctx": "1048576"},
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # rows — the STOCK Swift Qwen4-35B-A3B IQ4R PAIR. BOTH ride the djeddyau
    # swift-qwen4-iq4r-v4-bf16ple.rad pack (62,602,891,264 B = 58.30 GiB, lfs
    # f72cfdae… — the repo's own SHA256SUMS confirm it; shared marker, the pair
    # stages it once), the owner's 1M window on BOTH (ctx cell 1048576 — the TP2
    # DIVERGES from the q435-tp2's family figure), and replicas 0 — PARKED (disk
    # deferred; boot + PVC expansion are post-review owner legs). TP1 mirrors q435
    # D40-A (24Gi/40Gi), TP2 mirrors q435-tp2 D57 (40Gi/60Gi). The bind-the-byte
    # law: an unruled flip of any cell reddens here.]
    "radiance-swift": {"tp": "1", "claim": "1", "replicas": 0, "mem": ("24Gi", "40Gi"),
                       "pack": "swift-qwen4-iq4r-v4-bf16ple.rad", "lfs": "f72cfdae",
                       "ctx": "1048576"},
    # [2026-12-13 cf-205 D-P44 owner ruling, dated: the REPLICAS cell moves with the
    # boot-state switch — 0 -> 1. "Swift TP2 (feeds the 30 agents)" is ruled over the
    # stock q435-tp2 lane, so this becomes the fleet's one small-class default boot and
    # radiance-long-context is evicted for the R9700 pair in the same commit; the cf-255
    # disk/PVC owner legs ride the boot.]
    "radiance-swift-tp2": {"tp": "2", "claim": "2", "replicas": 1, "mem": ("40Gi", "60Gi"),
                           "pack": "swift-qwen4-iq4r-v4-bf16ple.rad", "lfs": "f72cfdae",
                           "ctx": "1048576"},
}
POOL = "amd.com/gpu-r9700"
# cf-161 C04 (Q5/Q6 wave, dated): the pool claim is PER LANE — the two TP1
# lanes repointed onto the W7900 pool, the TP2 lanes stay here. Python-side
# authority is charts/radiance/tests/radiance_testlib.py LANE_POOL_CLAIM;
# a lane-composition change lands in both (bash-twin law), unmapped = TP2.
# [2026-12-08 cf-161 D40, dated: three TP1 claimants on the W7900 pool — the
# eighth lane rides it too (twin of radiance_testlib.LANE_POOL_CLAIM).]
# [2026-12-12 cf-255, dated: the Swift TP1 sibling joins — FOUR claimants on the
# W7900 pool now (twin of radiance_testlib.TP1_LANE_NAMES).]
POOL_BY_LANE = {"radiance-q27": "amd.com/gpu-w7900",
                "radiance-flash-tp1": "amd.com/gpu-w7900",
                "radiance-q435": "amd.com/gpu-w7900",
                "radiance-swift": "amd.com/gpu-w7900"}
errs = []
for lane, want in TABLE.items():
    block = doc.get(lane)
    if not isinstance(block, dict):
        errs.append(f"{lane}: no top-level subtree in services/gpu — the relocated lane has not landed (AC5)")
        continue
    ctrl = (((block.get("app-template") or {}).get("controllers") or {}).get("radiance") or {})
    cont = ((ctrl.get("containers") or {}).get("radiance") or {})
    res = cont.get("resources") or {}
    req, lim = res.get("requests") or {}, res.get("limits") or {}
    if (str(req.get("memory")), str(lim.get("memory"))) != want["mem"]:
        errs.append(f"{lane}: memory pair {req.get('memory')!r}/{lim.get('memory')!r} != the Q9 table "
                    f"{want['mem'][0]}/{want['mem'][1]} — AC5 (each side against its OWN table column; "
                    "uniform pairs keep the Guaranteed booking, [2026-12-07 D39-B] the q27 row is the "
                    "owner-ruled 20Gi/40Gi SPLIT — a side moved without its ruling reddens here)")
    pool = POOL_BY_LANE.get(lane, POOL)
    if str(req.get(pool)) != want["claim"] or str(lim.get(pool)) != want["claim"]:
        errs.append(f"{lane}: claim {req.get(pool)!r}/{lim.get(pool)!r} on pool {pool!r} != the byte-moved {want['claim']!r} "
                    "(the claim COUNT is the TP shape and never moved; the pool KEY is per-lane since "
                    "cf-161 C04: TP1 lanes ride the W7900 pool, TP2 lanes the R9700 pool)")
    if str(ctrl.get("replicas")) != str(want["replicas"]):
        errs.append(f"{lane}: replicas {ctrl.get('replicas')!r}, want {want['replicas']} ([2026-12-13 cf-205 D-P44]: flash-tp1 is the one 110+-class boot and swift-tp2 the ruled small-class boot; long-context and q435 are evicted to rest by pool exclusivity; the D35/D46 pair this line used to name is the era record; the rest park)")
    envs = {e.get("name"): str(e.get("value")) for e in cont.get("env") or []}
    if envs.get("RADIANCE_TP") != want["tp"]:
        errs.append(f"{lane}: RADIANCE_TP {envs.get('RADIANCE_TP')!r}, want {want['tp']!r}")
    # PER-LANE window since C04: the family ships 262144 (the PROVISIONAL
    # figure that moves with the bug ticket, never silently here); the depth
    # lane's row states its ruled 524288 in the TABLE — the first fleet
    # divergence, D18. No per-lane key in the row means the family figure.
    # [2026-12-13 owner rulings D-P39/D-P41, dated: the table now states per-lane
    # figures for THREE lanes — long-context 524288 (D18), flash-TP1 524288 via
    # yarn:2 (D-P41) and q435-TP2 native 1M (D-P39); the rest ride the family
    # figure as before. The row-less default stays 262144.]
    want_len = want.get("ctx", "262144")
    if envs.get("RADIANCE_MAX_MODEL_LEN") != want_len:
        errs.append(f"{lane}: RADIANCE_MAX_MODEL_LEN {envs.get('RADIANCE_MAX_MODEL_LEN')!r}, want {want_len!r} — "
                    "per-lane ctx authority: the family figure moves with the bug ticket, the depth lane's "
                    "524288 is C04's ruling; never a silent move")
    if want["pack"] not in " ".join(envs.values()):
        errs.append(f"{lane}: pack path {want['pack']} absent from the lane env (digest/LFS pointers byte-moved)")
    # [2026-12-10 cf-161 D55 teeth round, dated: the TABLE's lfs column was a carried
    # column — nothing consumed it, so a planted one-char lfsSha drift passed p4.
    # The column is the ledger prefix of the parsed radianceFetch.lfsSha byte (the
    # init gate's verification authority); read it as bytes now, python-twin of
    # test_resting_lanes' pack-ledger binding.]
    fetch = ((block.get("app-template") or {}).get("radianceFetch") or {})
    if not str(fetch.get("lfsSha", "")).startswith(want["lfs"]):
        errs.append(f"{lane}: radianceFetch.lfsSha {fetch.get('lfsSha')!r} does not carry the ledger "
                    f"prefix {want['lfs']!r} — the fetch gate verifies the pack against THIS byte, so a "
                    "drifted one re-fetches forever or blesses the wrong file (the D55 planted-sha tooth)")
# The premise arithmetic rides each lane subtree's resources comment (C02:
# "carried verbatim in each lane subtree's resources comment"). Text scan is
# the honest layer — YAML parses no comments.
text = open(os.environ["GPU_VALS_ARG"]).read()
for term in ("139.7", "137.5", "112.5"):
    if term not in text:
        errs.append(f"the Q9 premise term {term} GiB is absent from services/gpu — the pair table must carry "
                    "its arithmetic at the site (receipt-gated wording stays in comments; U-1 gates sync)")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
}
if want p4; then
  pair_check "$GPU_VALS" || fail "p4: Q9 pair-table conformance failed on the gpu lane subtrees (diagnostics above) — AC5"
  # Falsifier (a) — pair-table skew (T4 law): fn limits 110Gi -> 128Gi in a TEMP
  # copy must redden the checker by name.
  vprobe=$(mktemp)
  sed '0,/memory: "110Gi"/s//memory: "128Gi"/' "$GPU_VALS" > "$vprobe"
  grep -q 'memory: "128Gi"' "$vprobe" || { rm -f "$vprobe"; fail "p4 teeth: the skew plant found no fn memory line — the checker's fixture read is blind (lane subtrees not landed? this is the designed-red shape)"; }
  rc=0; diag=$(pair_check "$vprobe" 2>&1) || rc=$?
  rm -f "$vprobe"
  [ "$rc" -ne 0 ] || fail "p4 teeth: a fn memory skew to 128Gi passed the AC5 checker — the pair table is an always-pass"
  printf '%s' "$diag" | grep -qE 'radiance: memory pair .* != the Q9 table' \
    || fail "p4 teeth: the pair skew reddened for the WRONG reason: $diag"
  # [2026-12-13 cf-205 C12, dated — STALE-CTX plant (chunks/C12.md Tests-5): every
  # RADIANCE_MAX_MODEL_LEN byte in the temp copy moves to an unrulled 331776; the
  # diagnostic must carry the PLANTED figure by name. Anchoring on 331776 keeps the
  # tooth non-vacuous in every window: a designed-red on the two reconfig lanes (the
  # pre-dev tree) cannot manufacture the planted digit — only reading the plant can.]
  cprobe=$(mktemp)
  sed '/name: RADIANCE_MAX_MODEL_LEN/{n;s/"262144"/"331776"/}' "$GPU_VALS" > "$cprobe"
  grep -q '"331776"' "$cprobe" || { rm -f "$cprobe"; fail "p4 teeth: the ctx plant found no family-figure MAX_MODEL_LEN byte to move — the env shape moved and the tooth silently vanished"; }
  rc=0; cdiag=$(pair_check "$cprobe" 2>&1) || rc=$?
  rm -f "$cprobe"
  [ "$rc" -ne 0 ] || fail "p4 teeth: a fleet-wide ctx skew to 331776 passed the AC5 checker — the per-lane ctx arm is an always-pass"
  printf '%s' "$cdiag" | grep -q '331776' \
    || fail "p4 teeth: the ctx plant reddened WITHOUT naming the planted figure — the ctx arm did not read the plant: $cdiag"
  # [2026-12-03 D27/D29, dated]: the DISPLAYED pair truth re-derives with the
  # rulings — the q27 trio rides the 40Gi band (D27) and the replicas law is
  # D29's (fn rests 0, i4r boots 1, five park). Comparison logic byte-identical;
  # this string is the ok-line's display truth, never a check.
  # [2026-12-07 cf-161 D39-B, dated: q27's cell is the ruled 20Gi/40Gi SPLIT —
  # the trio-scope amendment moves -tp2/-i4r the same way (DEV micro-lane); the
  # replicas law is D35's since (long-context boots). Display string only.]
  # [2026-12-08 cf-161 D46 owner ruling, dated: the display replicas truth is TWO
  # booted rows again — long-context and q435. Display only; the p4 comparison
  # reads the table above, which re-pinned with the ruling.]
  # [2026-12-13 cf-205 D-P44 owner ruling, dated: still TWO booted rows, NEW identities —
  # flash-tp1 (the 110+-class boot) and swift-tp2 (the ruled small-class boot); the D46
  # pair above is the era record between it and today. Display only, same as then.]
  ok "p4: the relocated lanes carry EXACTLY the Q9 pair table (fn 110/110, q27 20/40 per [2026-12-07 D39-B], flash-TP1 110/110, q27-TP2 20/40 AND q27-i4r 20/40 per the [2026-12-07 D39-B scope amendment] TEST-micro re-pin, i4r + long-context 120/120, q435 24/40 per [2026-12-08 D40 owner option A], q435-tp2 20/40 per [2026-12-10 D55 — the q27 TP2 class band at the ninth lane]; replicas per [2026-12-13 cf-205 D-P44]: flash-tp1 1 (the one 110+-class boot, the identity moved off long-context) and swift-tp2 1 (\"Swift TP2 (feeds the 30 agents)\", ruled over stock q435-tp2 — the small-class boot the D46 era named q435), long-context and q435 evicted to 0 by pool exclusivity in the same commit (the [2026-12-05 D35] + [2026-12-08 D46] chain above is that era record), the rest 0 including the D55 ninth (PARKED AT LANDING, ruling with no exception) — D29's i4r-boot era is record) with TP/claims/replicas/MAX_MODEL_LEN/packs byte-moved, the premise arithmetic at the site, and the planted pair skew reddened by name (C02 AC5)"
fi

# --- p5: Q11 stay-300Gi — the relocation introduces no 500Gi on the GPU side ----
if want p5; then
  # Scope: services/gpu (the relocation target) + the chart default. gpu-ai's
  # OWN modelsPvcSize 500Gi is that cluster's pre-ticket fact, untouched by
  # cf-160 — this leg refuses the ticket GROWING a PVC, not the neighbour
  # cluster's history.
  bad=$(grep -rn "500Gi" services/gpu/ charts/llama-swap/values.yaml 2>/dev/null | grep -vE ':[0-9]+:\s*#' || true)
  [ -z "$bad" ] || fail "p5 (Q11 stay-300Gi): a live 500Gi figure survives on the GPU side — PVC growth was CUT by the owner ruling; expansion is an owner leg (U-3), never a values bump:
$bad"
  gpu_pvc=$(python3 -c "import yaml;d=yaml.safe_load(open('$GPU_VALS'));print((d.get('llama-swap') or {}).get('modelsPvcSize'))" 2>/dev/null || echo parse-fail)
  [ "$gpu_pvc" = "None" ] || [ "$gpu_pvc" = "300Gi" ] \
    || fail "p5 (Q11): services/gpu llama-swap modelsPvcSize is $gpu_pvc — the chart default 300Gi stands; do NOT re-grow it here"
  chart_pvc=$(python3 -c "import yaml;print(yaml.safe_load(open('charts/llama-swap/values.yaml')).get('modelsPvcSize'))" 2>/dev/null || echo parse-fail)
  [ "$chart_pvc" = "300Gi" ] || fail "p5: charts/llama-swap default modelsPvcSize moved off 300Gi — the chart half is out of cf-160 scope"
  ok "p5: no 500Gi anywhere; gpu carries no modelsPvcSize values leg; the chart default stands at 300Gi (Q11 stay-300Gi accepted-headroom ruling)"
fi

# --- p6: placeholder 1:1 — no new OVERRIDE_VIA_CUSTOM_VALUES without a twin ------
if want p6; then
  python3 - "$GPU_VALS" "$CUSTOM_GPU" <<'PY' || fail "p6: the OVERRIDE_VIA_CUSTOM_VALUES 1:1 law broke on the relocation (C02 AC7)"
import sys, yaml
vals = sys.argv[1]
gpu_text = open(vals).read()
custom = yaml.safe_load(open(sys.argv[2])) or {}
errs = []
# Relocation rule (C02): keyless lanes => NO new placeholders and NO
# hf-token bitwardenIds ADD on gpu. A placeholder without a custom-values twin
# renders a broken ExternalSecret; a twin without a placeholder is drift.
live_ph = [ln for ln in gpu_text.splitlines()
           if "OVERRIDE_VIA_CUSTOM_VALUES" in ln and not ln.lstrip().startswith("#")]
for ln in live_ph:
    # Existing gpu placeholders (coder/open-webui/MCP ids) are owned by THEIR
    # legs; this suite only refuses NEW ones in the relocated subtrees.
    low = ln.lower()
    if "llama-swap" in low or "hf" in low or "radiance" in low:
        errs.append(f"NEW llama-swap/radiance-side placeholder line in services/gpu: {ln.strip()[:80]} — "
                    "relocated packs are ungated (D8); an hf-token ADD breaks the trio law")
if "hf-token" in (custom.get("llama-swap") or {}).get("bitwardenIds", {}):
    errs.append("custom-values/gpu gained a llama-swap hf-token entry — the relocation ships no secret (D8)")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  ok "p6: no new OVERRIDE_VIA_CUSTOM_VALUES without a custom-values/gpu twin; no hf-token ADD anywhere on the relocation (C02 AC7, keyless D8)"
fi

# --- p7: the two strata hops (AC6 / AC8) ----------------------------------------
if want p7; then
  python3 - "$GPU_VALS" "$AI_VALS" <<'PY' || fail "p7: the strata hop pair is not the ruled shape (C02 AC6/AC8)"
import sys, yaml
gpu = yaml.safe_load(open(sys.argv[1])) or {}
ai = yaml.safe_load(open(sys.argv[2])) or {}
STRATA_IDS = ["qwen3.8-flash-next-strata", "qwen3.8-flash-next-strata-strix",
              "qwen3.8-flash-next-strata-orca", "qwen3.8-flash-next-strata-q4",
              "ornith-1.5-122b-strata-q4"]
errs = []
g = ((gpu.get("llama-swap") or {}).get("config") or {}).get("peers", {}).get("strata")
if not isinstance(g, dict):
    errs.append("services/gpu config.peers.strata ABSENT — the public gpu router must serve the strata ids "
                "cross-cluster or the gpu-ai/qwen3.8-flash-next-strata-* literals silently 404 (no-precedent hop)")
else:
    if g.get("proxy") != "https://ai-llama-swap.spencerslab.com":
        errs.append(f"gpu strata hop proxy {g.get('proxy')!r} — DECISIONS fix it at gpu-ai's ai-llama-swap host "
                    "(NOT the retiring llama public host, NOT llama-moe which never existed on gpu-ai)")
    if sorted(g.get("models") or []) != sorted(STRATA_IDS):
        errs.append(f"gpu strata hop models {g.get('models')!r} != the five strata ids verbatim")
    if "/v1" in (g.get("proxy") or ""):
        errs.append("gpu strata hop proxy carries /v1 — paths append verbatim")
    if g.get("apiKey"):
        errs.append("gpu strata hop carries an apiKey — keyless both sides")
    if (g.get("timeouts") or {}).get("responseHeader") != 1800:
        errs.append(f"gpu strata hop timeouts {g.get('timeouts')!r} — want responseHeader 1800 (cold arena) / connect 30")
a = ((ai.get("llama-swap") or {}).get("config") or {}).get("peers", {}).get("strata")
if not isinstance(a, dict):
    errs.append("services/gpu-ai config.peers.strata GONE — gpu-ai's router still serves its own strata ids locally (AC8); "
                "gpu's cross-cluster hop TARGETS that router")
elif sorted(a.get("models") or []) != sorted(STRATA_IDS):
    errs.append(f"gpu-ai strata hop models drifted ({a.get('models')!r}) — byte-unchanged is the AC8 rule")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
  ok "p7: gpu carries the cross-cluster strata hop (five ids verbatim, 1800/30, keyless) and gpu-ai keeps its in-cluster hop byte-unchanged (C02 AC6/AC8 — the stale-host plant is p3's arm)"
fi

# --- p8: the appset GENERATOR read (AC4) + render shape hygiene (AC7) -----------
# Validation round 2 (2026-11-28): the Application NAME is a Go template
# ({{serviceName}}-{{appName}}) evaluated by ArgoCD at generation time — the
# string `name: gpu-radiance` appears in NO helm render, in any tree state
# (dev-proven on both the pre-move and the current content), so the old
# `name: gpu-radiance$` grep could neither pass nor fail on truth:
# unfalsifiable by construction. The derivation is re-read where it IS
# renderable: the ApplicationSet list-generator elements (- appName / chart /
# namespace / ServerSideApply) are the exact inputs the template concatenates
# with serviceName, so the eleven entries (four cf-160 hops + cf-161's fifth +
# the rework C03 sixth + the C04 seventh + the D40 eighth + the D55 ninth + the
# cf-255 tenth + eleventh Swift PAIR) + their chart
# overrides ARE the
# gpu-radiance-* release expectation. Teeth:
# p8_check runs against the current tree AND against HEAD (pre-move) temp
# copies, each side must redden by name.
p8_check() {  # $1 gpu values, $2 gpu-ai values -> 0 when the relocation shape holds
  local raw out ai_raw ai_out names want key leak
  if ! raw=$(helm template "$BASE_CHART" -f "$1" --set domain=example.com --set clusterName=gpu 2>&1); then
    printf 'RENDER-FAIL: charts/base over %s — fresh-tree law: helm dependency update charts/base (raw: %s)\n' "$1" "$(printf '%s' "$raw" | head -1)" >&2
    return 1
  fi
  out=$(grep -v '^[[:space:]]*#' <<<"$raw")
  names=$(grep -E '^[[:space:]]*- appName: radiance' <<<"$out" | sed 's/.*appName: //' | sort)
  # [2026-12-08 cf-161 D40, dated: the eighth appName joins the generator wave;
  # the list stays sorted, exactly as the generator emits it.]
  # [2026-12-10 cf-161 D55, dated: the ninth joins — radiance-q435-tp2 sorts
  # right after radiance-q435, as the generator emits it.]
  # [2026-12-12 cf-255, dated: the tenth + eleventh join — radiance-swift +
  # radiance-swift-tp2 sort right after radiance-q435-tp2 ('s' > 'q'), as the
  # generator emits them. ELEVEN appNames, the count the owner named.]
  want=$'radiance\nradiance-flash-tp1\nradiance-i4r\nradiance-long-context\nradiance-q27\nradiance-q27-i4r\nradiance-q27-tp2\nradiance-q435\nradiance-q435-tp2\nradiance-swift\nradiance-swift-tp2'
  if [ "$names" != "$want" ]; then
    printf 'GPU-APPNAME-WAVE: the gpu generator lists radiance appNames [%s] — want exactly the eleven relocated releases (the four cf-160 hops + the cf-161 fifth + the rework C03 sixth + the C04 seventh + the D40 eighth + the D55 ninth + the cf-255 tenth + eleventh; appName+serviceName derive the Application names the peers hops route to)\n' "$(printf '%s' "$names" | tr '\n' ' ')" >&2
    return 1
  fi
  # release-name expectation, per element: the chart-dir siblings carry
  # `chart: radiance`; the fn entry is keyless (chart==appName); a missing
  # override points the git-path branch at a non-existent charts/<key> dir.
  for key in radiance-q27 radiance-flash-tp1 radiance-q27-tp2 radiance-q27-i4r radiance-i4r \
             radiance-long-context radiance-q435 radiance-q435-tp2 radiance-swift radiance-swift-tp2; do
    if ! grep -A2 "^\s*- appName: $key\$" <<<"$out" | grep -q "^\s*chart: radiance$"; then
      printf 'GPU-CHART-OVERRIDE: - appName: %s without a chart: radiance line — the appset git-path branch would resolve charts/%s (no such dir; the release cannot source)\n' "$key" "$key" >&2
      return 1
    fi
  done
  if grep -A2 '^\s*- appName: radiance$' <<<"$out" | grep -q '^\s*chart:'; then
    printf 'GPU-FN-KEYLESS: the fn generator element carries a chart: override — fn is keyless by the roster (chart==appName)\n' >&2
    return 1
  fi
  if ! ai_raw=$(helm template "$BASE_CHART" -f "$2" --set domain=example.com --set clusterName=gpu-ai 2>&1); then
    printf 'RENDER-FAIL: charts/base over %s (raw: %s)\n' "$2" "$(printf '%s' "$ai_raw" | head -1)" >&2
    return 1
  fi
  ai_out=$(grep -v '^[[:space:]]*#' <<<"$ai_raw")
  if grep -qE '^[[:space:]]*- appName: radiance' <<<"$ai_out"; then
    printf 'GPUAI-STRIP: the gpu-ai generator still lists radiance appName entries — the strip is incomplete at the values level (gpu-ai-radiance* Applications would still be generated)\n' >&2
    return 1
  fi
  # AC7 shape hygiene at the render: substitution is deploy-time (custom-values
  # valueFiles merge), so sentinels MAY ride the render — but only as whole
  # key-values behind a colon; any other position is template shape drift
  # (same corrected convention as llama-cutover c5, validation round 1).
  leak=$(grep -n 'OVERRIDE_VIA_CUSTOM_VALUES' <<<"$raw
$ai_raw" | grep -vE ':[[:space:]]*#' | grep -vE '[:][[:space:]]*["'\'']?OVERRIDE_VIA_CUSTOM_VALUES' || true)
  if [ -n "$leak" ]; then
    printf 'SENTINEL-SHAPE: a placeholder renders outside a key-value position:\n%s\n' "$leak" >&2
    return 1
  fi
  return 0
}
if want p8; then
  if ! command -v helm >/dev/null 2>&1; then
    skip "p8: helm binary not on PATH (~/.local/bin/helm — export PATH before the run; the grep legs above still fired)"
  else
    p8_check "$GPU_VALS" "$AI_VALS" \
      || fail "p8 (C02 AC4/AC7): the gpu-umbrella appset generator does not carry the relocation shape (reason above)"
    # Teeth, both directions. VALIDATION ROUND 3 LESSON (carried): before-states
    # NEVER ride HEAD — the chunk's own commit (4c64537a9) turned the round-2
    # HEAD-pin into a post-move copy and both arms went vacuous. The reference is
    # the FIXED pre-move rev: the branch mint (main tip e11e0d6196c8, content
    # identical at the 2451e89cb baseline — both arms verified at both), env-
    # overridable like AMD_GPU_FLIP_COMMIT.
    tdir=$(mktemp -d)
    PREREV="${RAD_PRE_REV:-e11e0d6196c8}"
    git cat-file -e "$PREREV:services/gpu/prod/values.yaml" 2>/dev/null \
      || fail "p8 teeth harness: $PREREV lacks services/gpu values — pinned before-state unreadable (set RAD_PRE_REV), never proceed on empty temp copies"
    git show "$PREREV:services/gpu/prod/values.yaml" > "$tdir/gpu-pre.yaml"
    git show "$PREREV:services/gpu-ai/prod/values.yaml" > "$tdir/gpu-ai-pre.yaml"
    [ -s "$tdir/gpu-pre.yaml" ] && [ -s "$tdir/gpu-ai-pre.yaml" ] \
      || fail "p8 teeth harness: empty before-state copy at $PREREV"
    rc=0; diag=$(p8_check "$tdir/gpu-pre.yaml" "$AI_VALS" 2>&1) || rc=$?
    [ "$rc" -ne 0 ] || { rm -rf "$tdir"; fail "p8 teeth: the pre-move GPU values (no radiance entries at the pinned rev) passed the generator read — the AC4 arm is an always-pass"; }
    printf '%s' "$diag" | grep -q 'GPU-APPNAME-WAVE' \
      || { rm -rf "$tdir"; fail "p8 teeth: the pre-move gpu side reddened for the wrong reason: $diag"; }
    rc=0; diag=$(p8_check "$GPU_VALS" "$tdir/gpu-ai-pre.yaml" 2>&1) || rc=$?
    [ "$rc" -ne 0 ] || { rm -rf "$tdir"; fail "p8 teeth: the pre-move GPU-AI values (radiance entries still at the pinned rev) passed the strip negative — the AC4 negative is text-blind"; }
    printf '%s' "$diag" | grep -q 'GPUAI-STRIP' \
      || { rm -rf "$tdir"; fail "p8 teeth: the pre-move gpu-ai side reddened for the wrong reason: $diag"; }
    rm -rf "$tdir"
    ok "p8: the gpu appset generator carries exactly the eleven radiance appNames (ten chart: radiance siblings, fn keyless — cf-161 fifth + rework C03 sixth + C04 seventh + D40 eighth + D55 ninth + cf-255 tenth + eleventh included) and gpu-ai carries none; sentinel shape clean; both pre-move copies reddened by name (C02 AC4/AC7)"
  fi
fi

printf 'PASS: cf-160 radiance relocation parity checks (%d ok)\n' "$checks"
