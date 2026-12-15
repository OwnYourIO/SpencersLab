# Shared helpers for the charts/radiance render-contract suite
# (2026-11-cf-143-feat-radiance-replaces-strata, C02).
#
# radiance here is the ENGINE: docker.io/stilldeadcode/radiance v1.17.0 — the
# standalone C++/HIP engine (RESEARCH RQ0), NOT the magiccodingman/vllm-radiance
# fork behind charts/vllm, and unrelated to Strata (Niko1221/Strata). Naming
# law per DECISIONS.
#
# [2026-11-30 cf-161-chore-update-radiance — dated re-freeze, the v1.17.0 line
# above stays as the suite's provenance]: the engine moves 1.17.0 -> 2.4.1
# (Q1 ruling) and the SERVE FORM moves from argv compose to a rendered
# radiance.yaml (`radiance --config`, RESEARCH §2 [11][13][16]). The profile
# maps below KEEP their flag-keyed shape — 2.x carries the same key names
# (RESEARCH §3, the breakage is transport, not vocabulary) — and the YAML
# harness at the file's end maps each ruled flag onto its rendered key. KV
# becomes a REQUIRED lane-authored input (owner 2026-11-30 "pass the kv value
# in like the model"): no shipped kv byte exists anymore; the seqs fallback
# (8) is UNTOUCHED.
#
# Contract surface: the service-level render uses the documented
# extract-and-render pattern (the `radiance:` subtree of
# services/gpu/prod/values.yaml dumped and overlaid with -f) — and per
# AC6 the CI extraction leg is `d.get('radiance') or {}`: the chart-default
# render (service=False) is always available; service-level legs are gated
# on the block's existence and name C04 when it is missing (cf-131
# generation-witness law, vllm_testlib header: the next wave's contract
# never runs early and never needs a hand edit between chunks).
#
# cf-160 C02 (2026-11-28): the lanes relocated from the gpu-ai cluster to gpu.
# The service-values host, the release-name prefix (appset law
# serviceName+appName) and the render's clusterName all re-aim to gpu. The
# fifth release (radiance-q27-fp8v4) stays gpu-ai-named: its values leg rides
# the unmerged fp8v4 branch, which re-targets itself after this ticket (U-6).
# [cf-161 update, dated: U-6 never landed and is SUPERSEDED — the fifth lane
# rebases onto this gpu layout as radiance-q27-i4r (no "cluster" override
# anywhere in the lane registry below; the re-target happened here, at the
# constants block, with its U-6 test surface re-frozen).]
#
# helm_ready is the vllm law: binary absence is the ONLY skip (loudly, with
# the PATH-export reason); a missing chart is implementation state — the
# render legs RED naming C02, never a silent skip (repo mass-skip trap,
# EXPLORE §4; the app-template tgz is asserted by test_contract).

from __future__ import annotations

import functools
import json
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

import yaml

CHART_DIR = Path(__file__).resolve().parent.parent      # charts/radiance
REPO_ROOT = CHART_DIR.parent.parent
# cf-160 C02: the lanes live on the gpu cluster (services/gpu/prod/values.yaml).
# receipt_gate's kubectl legs stay gpu-ai-pinned until the owner's U-2 sync
# re-homes the watch — that script's cluster note names the split.
SERVICE_VALUES = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
CLUSTER = "gpu"                               # render --set clusterName + release prefix
FN_RELEASE = CLUSTER + "-radiance"            # the appset-derived fn Application
WORKFLOW = REPO_ROOT / ".github" / "workflows" / "radiance-render-tests.yaml"
AMD_GPU_VALUES = REPO_ROOT / "charts" / "amd-gpu" / "values.yaml"
RAD_PEERS_EVIDENCE = REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-peers-expected.yaml"

# --- the served id (C02 single authority; C04/C05 consume it) -------------------
SERVED_ID = "qwen3.8-flash-next-radiance"

# --- the FULL serving profile (Q10 ruling / DECISIONS D17; the plan "Key pinned
# facts" line is the authority, numbers from RESEARCH "Serving envelope") --------
# [cf-161 C02 (R3) — pack swap BY RULING]: the 1.x fp8-trunk pack is refused
# at startup by every 2.x (RESEARCH §5: "block FP8 … refused at startup by the
# name of the first such weight"); the upstream replacement is the IQR-V4
# container. The byte count and LFS sha below are REGISTRY-GROUNDED (fetched
# 2026-11-30 from https://huggingface.co/api/models/StillDeadcode/qwen3.8-next-
# flash-iqr-v4/tree/main?recursive=true, LFS pointer) — never invented, per the
# C02 precondition (an ungroundable pack fact is NEEDS_INFO, not a number).
MODEL_PATH = "/models/radiance/qwen3.8-next-flash-iqr-v4.rad"
PACK_REPO = "StillDeadcode/qwen3.8-next-flash-iqr-v4"
PACK_FILE = MODEL_PATH.rsplit("/", 1)[1]
PACK_URL = f"https://huggingface.co/{PACK_REPO}/resolve/main/{PACK_FILE}"
PACK_BYTES = 121_678_372_864
PACK_LFS_SHA = "25aff8c950f4b823bc8b77c8184ed48827cb47058ffce08ae2c83b12e021fea0"
# The retired 1.x pack identity (startup-refused on 2.x; kept as the ban
# needle — no live surface may still name these, RESEARCH §5):
REFUSED_PACKS = ("qwen3.8-next-flash-fp8-iq4r-moe", "qwen3.8-27b-mxfp4")
SCALARS = {
    # C12 AC1 (amendment 2026-11-13, D29) — SHIPPED VALUE 110, OWNER RULING.
    # The 64 shipped at C02/D17 was a PLANNING miss: the live boot printed its
    # own budget — "pinned by this process 71.04 GiB" (report 2) against a 64.00
    # cgroup => OOM. The tier words (pool 42.70, kv-resident host mirror ~32,
    # arena 2.00, placement 1.18, staging) OVERLAP: the printed parts sum to
    # 77.88 against the printed whole 71.04 — 71.04 is a BOUNDED residual, the
    # figure to price against, never a decomposition to re-add (D30(2)); the
    # disk n-gram tier is O_DIRECT — its table never enters page cache, so the
    # page-cache-starvation claim D30(3) records ("would STARVE the host page
    # cache") stands REFUTED. D28 planned the ladder ceiling 96; asked
    # "Which value should charts/radiance ship for gpu-ai?", the owner answered
    # verbatim "110 GiB (your figure)" — D29 records the ruling (D28's reasoning
    # stands as history, append-only). 110 is NOT a radiance plan figure in the
    # repo (§D6.1): it is STRATA's own limit on this node (charts/llama-swap/
    # values.yaml:1319-1325, the owner's proven "container must die BEFORE the
    # node" envelope) — the ruling EXTENDS that node law to radiance. Slack: 110 -
    # 71.04 = 38.96 >= 4 with margin (vs 96's 24.96); the RAM-ngram tier is
    # DEAD at BOTH (71.04+47.68 = 118.72 > 110, §D6/AC2-iv) — 110 is slack,
    # not a tier enabler. [2026-12-05 D33: that DEAD ledger is the OLD node's
    # arithmetic — the RAM placement later LANDED on i4r alone, funded by the
    # enlarged 172.65 GiB guest and that lane's OWN 120Gi band (I4R_MEMORY),
    # never by this scalar; fn stays 110 and authors no placement env.]
    # [2026-12-05 cf-161 D36, dated: "i4r alone" is that wave's census — the
    # placement joined radiance-long-context the same week (D36), the lane that
    # BOOTS, making the fleet's default boot its first ram boot; funded the
    # same way — the guest and that lane's OWN 120Gi band (LONGCTX_MEMORY),
    # never this scalar. fn still ships 110 with no placement env of its own.]
    # Schedulability (§D6.2 exact terms): strata DOWN
    # 110 + router 4.125 + system floor 1.158 = 115.28 <= 125.08, 9.80 GiB
    # free; strata UP 110 + 64 + 6.3 = 180.3 > 125.08 => designed Pending
    # (step-3 handshake unchanged, inverted restore-back at 110). The live 94
    # is a LIMIT-ONLY hand-edit (req 64) => the pod is Burstable RIGHT NOW;
    # the 110 PAIR restores Guaranteed at sync (AC6) — repo is the source of
    # truth, 94 exists nowhere in git. Class law: sum the tiers the engine
    # PRINTS before shipping a memory scalar.
    #
    # cf-144 C01 (TP2 flip; P11 OWNER ruling 2026-11-21 "Hold 110, re-pin
    # after the print"): guaranteedMemoryGi STAYS 110 through this wave — the
    # draft-shipped 48 is REJECTED (P11 supersedes P03), so no 48 memory value
    # appears anywhere in this test set; the DOWN re-pin to the printed class
    # (~30-35 GiB; the llmkube req 40 / lim 48 witness stays the recorded
    # bracket) is a POST-TP2-BOOT OWNER-RECEIPT leg, never a shipped value —
    # the first-boot PRINT is the budget authority (D30(2) applied to the TP2
    # topology). hostPoolMib moves 43000→12288: the TP2 pool is PER RANK
    # (2×12288 MiB ≈ 24 GiB pinned, doc §7/P04).
    "guaranteedMemoryGi": 110,
    # D43 (2026-11-22) retired "maxNumSeqs", "hostPoolMib" and "maxModelLen"
    # from this map — it keeps only the POD-RESOURCES scalars, which are still
    # block-authored. The retired three were argv/sizing carriers: --max-num-
    # seqs is FORM-fixed in the serve wrapper (FORM_FIXED_FLAGS below, so the
    # lane may not size it at all), and the pool/ctx values are per-lane ENV
    # now — their authority is the ruled profile (FULL_PROFILE → expected_env),
    # which the env-authority legs compare against the render. A scalar here
    # for an env-fed value would be a dead second home.
    # [2026-11-feat-radiance-fp8v4-lane D-16 (2026-11-23 owner R2) — dated, this
    # claim is now HALF stale and kept for provenance, not rewritten: seqs left
    # FORM_FIXED_FLAGS for the ENV_DEFAULTED channel (fallback 8), so the lane
    # MAY now size it, by authoring one env line; the "dead second home" law is
    # unchanged — a seqs scalar here would still be a second home, the profile
    # is the single authority. port/host stay FORM-fixed; only seqs/dtype moved.]
    "cpuCores": 8,
}
# KV_RESIDENT_TOKENS RETIRED at cf-144 C01 (P04): the TP2 recipe drops
# --kv-resident outright — tier back, mirror gone (mutual exclusion, doc §7).
# The 32768 lever was the single-card shape (D3/D17 history above); no fn leg
# may demand it again. Its polarity replacement lives in ABSENT_FLAGS.

# The serve-profile contract — ORDER-INSENSITIVE set equality (AC3): every pair
# once; the model path splices the values anchor. `--host ::` (IPv6-any),
# keyless (no --api-key), ngram on disk, spec 3. D43 (2026-11-22) re-anchors
# what this map is EQUAL to: no longer the rendered container args (those
# bytes leave the render) but the vector the chart-owned serve wrapper COMPOSES
# at boot from this lane's rendered env — proven by sandbox execution, see the
# D43 harness at the file's end.
# cf-144 C01 re-pin (P04/OQ-C "Confirm as specced"): the doc §7 TP2 recipe —
# `--tp 2`, `--tp-wire wht6` (a PURE ADD, present nowhere in the TP1 set;
# verified verbatim against flashnext.yaml/HF card per RQ4), per-rank pool
# 12288, chunk 4096→2048, `--prefix-cache-mib 4096` IN (the tier is
# affordable again), `--kv-resident` OUT (tier/mirror mutual exclusion);
# [2026-12-03 D26 (U-29): the flash-tier lanes' mib now rides 16384 and every
# lane authors the new prefix-cache-ttl 0 — the historical 4096 IN-statement
# stays true of its own wave]
# retained at TP2: checkpoint-interval 4096, ngram disk, served-name, host::,
# port 8000, the model anchor. maxModelLen/maxNumSeqs/headroom/spec unchanged
# (P09: the profile move is tp-pinned, not ctx-pinned).
# [2026-11-23 bug-radiance-27b-context-window D9 — CONSTANT RE-PIN BY RULING]:
# --max-model-len 200000 -> 262144. This is a constant re-pin ONLY — fn has no
# git-diff transcription leg (its provenance is the comment at
# services/gpu/prod/values.yaml radiance lane, the cf-144 §7 recipe re-homed
# by cf-160 C02), so the
# change is CHEAPER in test terms and MORE expensive in risk terms (D9): fn's
# 200000 was the one MEASURED value in this ticket — the cf-143 D28(1)/D30(1)
# boot print priced it ("8.0 sessions at 200000", out of memory at cgroup 64
# GiB vs 71.04 GiB observed pinned) — and ruling D9 (informed, risk accepted)
# OVERTURNS that measurement on the live default route. The measurement's
# provenance is preserved in DECISIONS (the cf-143 D28(1)/D30(1) print stays
# quoted, not erased) — the accepted risk is precisely that a measurement is
# being overturned. The loud checks attached to the ruling: the M >= 8 bar on
# the `kv: pool backs N% … M full-length sessions` line (D9(a)) and the
# eight-admitted-sessions smoke (D9(b)), both inside the D8 receipt block.
FULL_PROFILE = {
    "--model": MODEL_PATH,
    "--port": "8000",
    "--host": "::",
    "--tp": "2",
    "--tp-wire": "wht6",
    "--max-model-len": "262144",
    # [2026-11-feat-radiance-fp8v4-lane D-16 (2026-11-23 owner R2) — CONSTANT
    # RE-PIN BY RULING, dated, never a silent move]: --max-num-seqs 8 -> 5. seqs
    # left FORM_FIXED_FLAGS (now the ENV_DEFAULTED channel, fallback 8), so this
    # profile value projects one env line (RADIANCE_MAX_NUM_SEQS "5") onto the fn
    # block and is the lane's whole intended delta. The fallback keeps today's
    # byte for every lane that authors nothing; the 5 is this lane's ruling, and
    # RESEARCH §2.3 measures fn's M ~4.1 STILL refuting it (R5 — the bar is
    # honest, not funded; no leg here reads a predicted M as a pass).
    # [cf-161 re-freeze — dated, the D-16 "5" RETIRED not rewritten]: the
    # seqs-5 authoring (D-16/R2) rode the unmerged U-6 branch and never landed
    # on the gpu roster (git log -S over services/ is empty — verified
    # 2026-11-30). cf-161 keeps the seqs SHIPPED FALLBACK (8) untouched per the
    # owner 2026-11-30 change (it names kv only), and the fn lane authors no
    # seqs line — so the ruled value is the fallback byte 8. If the owner still
    # wants fn at 5, that is a fresh ruling + one env line, priced through the
    # receipt gate; this constant is the single home either way.
    "--max-num-seqs": "8",
    "--placement": "expert_tiered",
    # [cf-161 C02 (R5)]: 2.0 redefined host-pool-mib as the MODEL TOTAL split
    # across ranks (RESEARCH §3 [5][11][16] — "16 GiB in all, 8 GiB a rank");
    # the fn lane shipped 12288 PER RANK, so the total-preserving value is
    # 24576. Re-verified against the boot print at Deployment (C02 AC7).
    "--host-pool-mib": "24576",
    "--gpu-headroom-mib": "96",
    # [cf-161 (Q2 + owner 2026-11-30 "pass the kv in like the model")]: fp8 is
    # REFUSED for these model families on 2.x (RESEARCH §4) and no shipped
    # fallback byte exists — "i8" is this lane's AUTHORED, required input,
    # guarded beside the model guards and rendered unconditionally.
    "--kv-cache-dtype": "i8",
    # [2026-12-03 D26 (U-29) + TTL]: the host tier 4096 -> 16384 on the flash
    # tiers (fn here, i4r and long-context by derivation; the q27 trio stays
    # 4096 per the band ledger — +12 GiB host RAM each, single global, no x tp
    # multiplier, EXPLORE D26 Q1) — and the new OPTIONAL TTL channel authors 0
    # (owner "keep until memory wanted": the engine's silent 3600 s expiry
    # sweep off; rad_core.h:1149-1151, prefix.cpp ttl_ns==0 short-circuit).
    "--prefix-cache-mib": "16384",
    "--prefix-cache-ttl": "0",
    "--num-speculative-tokens": "3",
    "--max-num-batched-tokens": "2048",
    "--checkpoint-interval": "4096",
    "--ngram-placement": "disk",
    "--served-model-name": SERVED_ID,
}

# Absence law (AC3 — each is a named bar, RESEARCH 'Guide corrections' + D8;
# cf-144 C01 polarity flip per P04): the engine has NO `serve` verb;
# --expert-vs-cache-ratio is a stale guide flag (never ship); --kv-resident
# NOW joins the fn absence list — the TP2 recipe ships the prefix-cache tier
# and the mirror is mutually exclusive with it (tier back, mirror gone,
# doc §7) — while --prefix-cache-mib LEAVES it (it ships); no --api-key
# (keyless); NO ROCR/HIP env (the named pool selects the cards — plugin
# injects devices, sets no env; TP2's two-card claim changes nothing here).
ABSENT_FLAGS = (
    "--expert-vs-cache-ratio",
    "--kv-resident",
    "--api-key",
    "--api-key-env",
)
# (Lane-scoped exemptions live with the lane constants — ABSENT_FLAGS_BY_LANE.)
ABSENT_ENV = ("ROCR_VISIBLE_DEVICES", "HIP_VISIBLE_DEVICES")

# TP2_LEDGER_KEYS RETIRED by owner ruling D43 (2026-11-22). Its era law — "dev
# may ledger recipe constants as block scalars instead of list literals, and a
# ledgered key must equal the rendered arg" — presupposed a rendered ARGS
# array. D43 moves the serve argv into the chart-owned compose wrapper (the
# lane supplies ENV, app-template renders env through tpl while args never
# were), so there is no rendered arg to ledger against and no scalar-vs-list
# carrier choice left to guard. The single-source law it served is carried by
# the D43 env contract below (ENV_TO_FLAG: a flag has ONE channel; unmapped
# RADIANCE_* names and FORM-flag envs both redden).

# The fn GPU claim COUNT (cf-144 C01, shape A ruling OQ-A/P02): one pod
# claiming BOTH R9700s — the extended-resource equal-integer pair renders
# "2" in requests AND limits. ONE edit site (the pool NAME resolves through
# the amd_gpu_testlib canonical block above; the count is this wave's move).
FN_GPU_CLAIM_COUNT = "2"

# --- pod shape (Q7 verbatim + Q9 named pools; AC2) --------------------------------
# The GPU resource-name constants resolve from the CANONICAL block in
# charts/amd-gpu/tests/amd_gpu_testlib.py (the D24 lane ruling — the R9700
# pool was renamed via the patched-table mount; a future lane change edits
# that ONE block, never needles here). The sys.path join is the §12.4/12.5
# sanctioned cross-chart read: this suite's cross-chart identity leg IS the
# join point, so the names must not be forked.
import sys as _sys

_amd_tests = REPO_ROOT / "charts" / "amd-gpu" / "tests"
assert _amd_tests.is_dir(), (
    "radiance suite: charts/amd-gpu/tests (the GPU-name canonical block home) missing — "
    "the constants have no other source by design (one edit site per the C08 ruling)"
)
if str(_amd_tests) not in _sys.path:
    _sys.path.insert(0, str(_amd_tests))
import amd_gpu_testlib as AMDNAMES  # noqa: E402

GPU_CLAIM = AMDNAMES.R9700_CLAIM                  # pending-lane resolved by D24: the renamed pool
GPU_CLAIM_BARE = AMDNAMES.BARE_GPU_CLAIM         # claimed NOWHERE since cf-160 C01 (gpu router claim-less;
# the name only ever rode the gpu overlay ADD, now deleted)
APU_CLAIM = AMDNAMES.APU_CLAIM                  # llama-swap's pool (must NOT be radiance's)
W7900_CLAIM = AMDNAMES.W7900_CLAIM              # cf-161 C04 (Q5 ruling): the W7900 pool the TP1
# lanes move ONTO — 7448/00 patched-table row, sanitizer output; name resolves
# through the same canonical block (one edit site), never a forked literal.
SUPPLEMENTAL_GROUPS = [486]                 # kfd, live-verified (RESEARCH RQ3); render/video join per C06 receipt
GRACE_SECONDS = 180                         # engine drains ~60-120 s on SIGTERM — NOT strata's 420 child-choreography number
INIT_NAME = "radiance-fetch"
SERVE_NAME = "radiance"
# --- C11 applet-grammar law constants (ONE site; DECISIONS D27, EXPLORE §D3b) ----
# A container image's coreutils-applet FAMILY is part of the image contract:
# BusyBox hash applets (md5_sha1_sum.c getopt32 "^" "scwbt" — argv elided from
# the §D3b call quote; short options only,
# byte-identical 1_36_1<->master so v1.37.0 is bracketed) reject GNU LONG
# options at parse (exit 1, "unrecognized option"), while GNU coreutils has no
# BusyBox `-s` (quiet) — the portable shape is neither flag, it is shell
# EQUALITY on the two-space compute output. The live authority for the init
# image's family is the container's own banner ("BusyBox v1.37.0", §D3b) —
# vocabulary legs (tokens present) NEVER proved grammar; these constants let
# the suite gate on IMAGE IDENTITY + OPTION GRAMMAR (the §12.10 class law).
BUSYBOX_FAMILY_REPOS = (
    "docker.io/curlimages/curl",  # the pinned init image (values 313-317); live
    #                                imageID seed sha256:3fb7e13e… (§D3b.1) — digest
    #                                ledgered in values by AC4.3's upgrade
    "curlimages/curl", "docker.io/alpine", "alpine", "busybox",
)
INIT_IMAGE_ID_SEED = "sha256:3fb7e13e"           # live forensic anchor (§D3b.1/AC4.3)
import re as _c11_re
HASH_APPLET_RE = _c11_re.compile(r"\b(?:md5|sha1|sha224|sha256|sha384|sha512)sum\b")
# AC1's portable gate — TOKEN needles anchored on the §D3b.4 block dev lands
# verbatim (plain substrings survive every quoting layer; a shape change must
# touch this ONE site, never scattered regexes). The two-space compute form +
# cut is what BOTH applet families print, so equality is portable grammar.
EQ_GATE_TOKENS = ("actual=$(sha256sum", "$PACK", "| cut", "-f1)")
NEQ_TEST_TOKENS = (f'$actual" != "$LFS_SHA',)  # inside [ ... ]
MISMATCH_ECHO_TOKENS = ("MISMATCH", "expected=", "actual=")
# D27's rejected shapes — each dies on one family or the other (or both):
REJECTED_GATE_FORMS = ("--check", "--status", "-cs", "-c -s")

# D15: Guaranteed is a POD-class property — the init must carry the equal pair
# too or the pod silently downgrades to Burstable.
# C12 AC1 raises the cpu knob 200m -> 1000m on §D4's measured law: the
# first-ever hash is CPU-QUOTA-bound, not disk-bound (busybox sha256sum is
# single-threaded, no SHA-NI path; live 0.2000 core exactly + io PSI 0).
# Wall = 121,969,901,568 B / (cores x 150-350 MB/s): 200m => 30-70 min,
# 1000m => ~5.8-13.6 min (30-70 ÷ 5, D30(6): the drafted 8-23 was §D4.4's
# UN-QUOTED counterfactual — an unthrottled core on a FULL-FEED disk — re-used
# as if cap-bound, ~1.5x wrong; C13 AC1 same-wave correction). MORE THAN 1
# CORE IS POINTLESS (single-threaded applet).
# Every pod loss before completion throws the whole elapsed away (the hash
# restarts at byte 0; only the download resumes). SEPARABLE KNOB: reverting
# this pair is a one-line no-op to the memory fix (owner's call if the
# 30-70 min status quo is preferred). Memory stays 2Gi/2Gi (measured
# workingSet 4.1 MB — generous by design; do not shrink).
INIT_PAIR = {"cpu": "1000m", "memory": "2Gi"}

# --- image ledger (D2: tag + digest-in-comment, NO digest field) ------------------
IMAGE_REPO = "docker.io/stilldeadcode/radiance"
# [cf-161 C02 (Q1 ruling / R7)]: tag + digests re-stamped to 2.4.1, grounded
# against the Docker Hub API (amd64 manifest + tag index, fetched 2026-11-30;
# EXPLORE §9 captured the same pair — re-verified per the C02 precondition).
# [2026-12-07 cf-161 D39-A, dated — owner ruling A, option a: the pin trio moves
# 2.4.1 -> 2.6.0 fleet-wide. Trigger: q27's first 2.4.1 boot died "shape this
# kernel does not serve" (abi/rad_planes.h 2-plane dflash tensors vs the avx
# kernels); RESEARCH round 6 — 2.5.0 landed the libgeneric plane kernels, 2.6.0
# (2026-12-05, tag 63965a4e, Docker `latest`) is the qwen4-35b-a3b pack floor.
# The bytes below are READ from charts/radiance/values.yaml (Docker Hub,
# 2026-12-07, [S16]) — the values ledger is the authority, this is its mirror.
# The 2.4.1 trio (31011253/35eeee19) retires with the tag per the file's own
# CLOSED-provenance ledger law; the coupling bytes (Chart.yaml appVersion,
# services/monitoring dashboard url) move per the G6 one-commit law — the D39
# wave carries them in its follow-on dev leg.]
# [2026-12-08 cf-161 D44, dated — owner ruling: the pin trio moves 2.6.0 ->
# 2.7.0 fleet-wide so the parked q435 lane can boot. RESEARCH round 10: 2.7.0
# closes both gfx1100 kernel gaps that gated the q435 boot at 2.6.0 (the trellis
# MoE row's R3D_EXPERT_IQR gate and the gqa8/bs4 gated-attention row), upstream
# #989 same-file boot. The bytes below are re-READ from charts/radiance/values.yaml
# (Docker Hub index bb04d773 + amd64 manifest f5f8d668, verified live 2026-12-08)
# — the values ledger stays the authority, this is its mirror; the 2.6.0 trio
# faa9d6fd/b613c282 retires to the ban needles below; coupling bytes (Chart.yaml
# appVersion, services/monitoring dashboard url) ride the G6 one-commit law here.]
# [2026-12-10 cf-161 D58, dated — owner ruling: the pin trio moves 2.7.0 -> 2.9.0
# fleet-wide. The bytes below are re-READ from charts/radiance/values.yaml
# (Docker Hub index cd312e7a + amd64 manifest e89e74c1, tag pushed 2026-12-10T16:35:48Z,
# re-read live 2026-12-10) — the values ledger stays the authority, this is its
# mirror; the 2.7.0 pair f5f8d668/bb04d773 retires to the ban needles below; the
# coupling bytes (Chart.yaml appVersion, services/monitoring dashboard url) rode
# the G6 one-commit law in the bump commit.]
IMAGE_TAG = "2.9.0"
AMD64_IMAGE_MANIFEST = "sha256:e89e74c1905f7ec25c75a37af7921d4cc0859ee003ac391edb5cb974c5e6df13"
INDEX_DIGEST = "sha256:cd312e7a25a0b4f2d1e7a56c3a456d9eab5ba96baf088077af081227213c58ca"
# The retired 1.17.0, 2.4.1, 2.6.0 and 2.7.0 digests: ban needles — the digest
# ledger must name the 2.9.0 pair above, never these (C02 AC3; [2026-12-07 cf-161 D39-A,
# dated: the 2.4.1 pair joined the needles as its tag closed — short-prefix
# form, so the chart's D39 rider naming 31011253/35eeee19 as retired provenance
# stays outside the needle match by design] [2026-12-08 cf-161 D44, dated: the
# 2.6.0 pair faa9d6fd/b613c282 joined the needles as its tag closed; the chart's
# D44 rider names it bare-hex, so it stays outside the needle match by design]
# [2026-12-10 cf-161 D58, dated: the 2.7.0 pair f5f8d668/bb04d773 joined the
# needles as its tag closed; the chart's D58 rider names it bare-hex, so it stays
# outside the needle match by design — the same pattern]).
REFUSED_IMAGE_DIGESTS = ("sha256:6fb0e99b", "sha256:c2acbaa3", "sha256:31011253", "sha256:35eeee19", "sha256:faa9d6fd", "sha256:b613c282", "sha256:f5f8d668", "sha256:bb04d773")

# The peer URL the NOTES print + C04's evidence consume (appset name
# derivation: serviceName + appName (gpu + radiance since cf-160 C02), no
# /v1 — the request
# path appends verbatim).
PEER_URL = f"http://{FN_RELEASE}.default.svc.cluster.local:8000"   # cf-160 C02: gpu home

# --- cf-143 C15 q27 lane (D54 owner rulings; §R19; §D54 file-map) ------------
# The q27 truth lives in the SERVICE OVERLAY (the top-level radiance-q27:
# subtree of services/gpu/prod/values.yaml since cf-160 C02), never in the
# chart: the
# topology is one chart dir, two releases (D56 — roster `chart: radiance`
# override), and charts/radiance/values.yaml stays a ZERO-DIFF file by
# design so the fn suite's 46 green legs cannot move (DECISIONS D56(1)).
# Every value here is the owner-ruled constant (C15/D54) — dev conforms the
# subtree to it, never the reverse.
Q27_APP_NAME = "radiance-q27"
Q27_RELEASE = CLUSTER + "-radiance-q27"      # Application name = serviceName+appName (gpu since cf-160 C02);
#                                             # renders fn's own Service+Deployment name
Q27_SERVED_ID = "qwen3.8-27b-radiance"       # honest-id law (D7 pattern): the served
#                                             # name is the model, not fn's trio
# [cf-161 C02 (R3) — pack swap BY RULING]: the MXFP4 trunk is startup-refused
# on 2.x (RESEARCH §5); the upstream replacement is IQ8R-DFlash, which KEEPS
# the "DFlash2 head ships inside the .rad" property (services note :1749
# carries onto the replacement). Size + LFS sha REGISTRY-GROUNDED 2026-11-30
# (HF tree API, LFS pointer of qwen3.8-27b-iq8r-dflash.rad) — never invented.
# [2026-12-08 cf-161 D40 — PACK SWAP BY OWNER RULING ("go straight to O2"),
# dated, annotate never rewrite]: radiance-q27 retargets to the ladder's iq8r
# RUNG — qwen3.8-27b-iq8r-v4.rad, the v4 recipe that merges the DFlash2 drafter
# as OCP-MXFP4 (RESEARCH ROUND 7/8: the old iq8r-dflash file's 16-level table-
# codebook drafter has no join layout on any host/device kernel 2.6.0 ships, so
# it cannot boot anywhere; the v4 rung is the fix). The four pack bytes move
# TOGETHER (modelPath, env RADIANCE_MODEL_PATH, radianceFetch.url, radianceFetch.
# lfsSha) or the dual-edit legs redden. SIBLING LANES: radiance-q27-tp2 and
# radiance-q27-i4r keep the RETIRED iq8r-dflash file UNTOUCHED by this ruling
# (owner: a trio move rides one later wave; U-53's same-file TP2 A/B stays
# owner-optional) — so the family now serves TWO packs and the shared pack
# constant splits: the Q27_* set below is the q27 lane's OWN (v4) pack, and
# Q27_DFLASH_* below is the retired file the two TP2 siblings still serve.
# [2026-12-08 cf-161 D43 — PACK RUNG DROP BY OWNER RULING, dated, annotate never
# rewrite: the same lane moves again inside the same card — to that ladder's
# i4r rung at its large (-l) depth, qwen3.8-27b-iq4r-l-v4.rad. The card publishes
# a 15-rung ladder whose 4-bit band is three files (plain, -s and -l), so the rung
# word alone does not name a byte and the four pack constants below are the pin.
# Only Q27_* moves: Q27_DFLASH_* and the two TP2 siblings' pack bytes stay as D40
# left them, so the family still serves two packs and the split stays load-bearing.]
Q27_MODEL_PATH = "/models/radiance/qwen3.8-27b-iq4r-l-v4.rad"   # the chart's model dir idiom;
#                                             # the anchor trap runs in REVERSE here: the
#                                             # overlay carries the path LITERALLY
Q27_PACK_REPO = "StillDeadcode/qwen3.8-27b-iqr-v4"
Q27_PACK_FILE = "qwen3.8-27b-iq4r-l-v4.rad"
Q27_PACK_BYTES = 18_700_496_896              # ~17.42 GiB (exact quotient; HF tree API)
Q27_PACK_LFS_SHA = "d57d1428218e20a4cd578c3e286f30a2e566e589c832bf5004f49e164cb48ae4"
Q27_PACK_URL = f"https://huggingface.co/{Q27_PACK_REPO}/resolve/main/{Q27_PACK_FILE}"

# The retired iq8r-dflash file: still SERVED by radiance-q27-tp2 and radiance-
# q27-i4r (their pack bytes are UNCHANGED by the D40 ruling — owner, 2026-12-08).
# This is the q27 lane's OWN retired ledger kept live as the TP2 siblings'
# single source; a later trio move retires it to REFUSED_PACKS with its ruling.
Q27_DFLASH_MODEL_PATH = "/models/radiance/qwen3.8-27b-iq8r-dflash.rad"
Q27_DFLASH_PACK_REPO = "StillDeadcode/qwen3.8-27b-iq8r-dflash"
Q27_DFLASH_PACK_FILE = "qwen3.8-27b-iq8r-dflash.rad"
Q27_DFLASH_PACK_BYTES = 30_876_340_224       # ~28.76 GiB (registry-grounded, D35 era)
Q27_DFLASH_PACK_LFS_SHA = "9388f4c0d1a050b1254f5a9c0e47b7fbf753248792a29b5072f9698957badfcc"

# The D54-ratified serving profile (owner recipe MINUS the --api-key rider —
# D54(2) keyless; host normalized to the lane's `::` idiom — plan OQ-15
# resolved; served-name added per the honest-id law). Set equality is
# EXACT and order-insensitive (AC2, the fn AC3 idiom): an extra flag is as
# red as a missing one.
# [2026-11-23 bug-radiance-27b-context-window D1/D2 — DEVIATION BY RULING,
# annotated, never rewritten]: --max-model-len moves 200000 -> 262144 (the
# trained ceiling). The 200000 was TRANSCRIBED from the cf-143 D54(1) owner
# recipe verbatim (matching the upstream compose profile, RESEARCH V4/S8) and
# never measured on our node (V4 — the 27b lanes rest at replicas 0, no boot
# print exists) — so the move is a ruling, not a correction: this profile now
# DEVIATES from the D54-ratified recipe on that one flag, recorded here with
# the cites (D1 27b-TP2; D2 27b-TP1, the boot print adjudicates the attempt),
# not pretended verbatim. q27_tp2_profile() inherits the move by derivation
# (no second literal). PROVISIONAL until the C04 D8 receipt gate closes it.
Q27_PROFILE = {
    "--model": Q27_MODEL_PATH,
    "--tp": "1",
    # [cf-161 re-freeze — dated]: 5 -> 8. The D-16 seqs-5 authoring never
    # landed on the gpu roster (see FULL_PROFILE); the ruled value is the
    # shipped fallback 8 again, inherited by the TP2 and i4r derivations with
    # NO seqs line authored anywhere (fallback-equal values project no env).
    "--max-num-seqs": "8",
    "--max-model-len": "262144",
    # [cf-161 (Q2 + owner 2026-11-30)]: fp8 refused on 2.x for this family
    # (RESEARCH §4); i8 is the lane's AUTHORED required input (C02 authors it
    # beside RADIANCE_MODEL_PATH; the :? guard refuses a lane that rides
    # nothing).
    "--kv-cache-dtype": "i8",
    "--prefix-cache-mib": "16384",            # [2026-12-03 D27, dated: the tier flip D26
    #                                          # pre-authorized is FUNDED — 4096 -> 16384
    #                                          # on the q27 trio, inside the ruled 40Gi
    #                                          # band (16 GiB >= the ~8 GiB one-conversation
    #                                          # cost, so the below-one-conversation boot
    #                                          # warning the 4096 era EXPECTED is retired as
    #                                          # EXPECTED-true; the boot print adjudicates).
    #                                          # Wilde's operational patch history (§R19-Q2)
    #                                          # and the D26 HELD statement are 4096-era truth.]
    "--prefix-cache-ttl": "0",                # [2026-12-03 D26: TTL 0 fleet-wide]
    "--host": "::",
    "--port": "8000",
    "--served-model-name": Q27_SERVED_ID,
}

# Each absence is a named bar with its reason (AC2; §R19-Q1/Q5, D54/D8):
# --api-key/--api-key-env — keyless ruling, the four D8 bans inherited;
# --kv-resident — the arch REFUSES it ("dense attention reads the whole
# history every step", §R19-Q1(iii)); --ngram-placement + --placement +
# --host-pool-mib — q27's family has no n-gram/PLE layer and no experts
# (§R19-Q7, D56(7)); --gpu-headroom-mib — co-residency etiquette only,
# moot in a pod-swap; --num-speculative-tokens — the DFlash2 drafter is
# in-pack, "the flag simply doesn't own the drafter" (§R19-Q5).
Q27_ABSENT_FLAGS = (
    "--api-key",
    "--api-key-env",
    "--kv-resident",
    "--ngram-placement",
    "--placement",
    "--host-pool-mib",
    "--gpu-headroom-mib",
    "--num-speculative-tokens",
)

Q27_REQUEST = "20Gi"    # [2026-12-07 cf-161 D39-B, dated: owner band ruling B
#                        # ("Do 20GB") — the fleet's FIRST ruled request/limit SPLIT:
#                        # the requests side moves 40Gi -> 20Gi, the limits side
#                        # STAYS 40Gi (DECISIONS D39; the live pod had run request
#                        # 10Gi / limit 40Gi Burstable — the ruling prices the
#                        # reservation face down, the cgroup ceiling holds). The
#                        # pair rides Q9_PAIR_TABLE below; per-side legs derive.]
Q27_MEMORY = "40Gi"     # [2026-12-03 D27, dated: owner-ruled band move 24Gi -> 40Gi —
#                        # the D10/Q9 owner-gated path, authority DECISIONS D27 (option B
#                        # of the D26 hold); printed budget 28-32 GiB (tier 16 + slot store
#                        # ~11.25 at fallback seqs 8 + base ~1-5) rides inside 40 with ~8
#                        # GiB slack; boot print adjudicates (D28(6), D30 print-vs-cgroup).]
#                        # request==limit Guaranteed pair (D54(3)); cpu "8" was
#                        # chart-INHERITED while the chart shipped a resources
#                        # map (map deep-merge adds/updates, never removes —
#                        # D26). C03 moved the chart to a mechanism-only shell:
#                        # the subtree now AUTHORS cpu beside the pair, so the
#                        # exactness leg must count it.
#                        # [2026-12-07 cf-161 D39-B, dated: ruling B splits the
#                        # pair — this constant is the LIMIT/ceiling face (the
#                        # receipt gate's held figure, item-4's `limit - printed
#                        # >= 4` law); the requests side is Q27_REQUEST beside it.
#                        # The D54(3) request==limit reading is pre-D39 era.]
Q27_CPU = "8"           # the subtree's authored cpu pair value (post-C03)
Q27_REPLICAS = 0        # the shipped resting state (D54(1) pod-swap); the
#                        # 125.08-110-4.125-1.158 = 9.80 GiB node-free headroom
#                        # made co-scheduling arithmetically dead on the OLD
#                        # gpu-ai node — SUPERSEDED as live law by the cf-160
#                        # Q9 re-pin below (both-up still lands Pending: CLAIMS
#                        # 2+1 over a pool of 2).
Q27_HEADROOM_GIB = "9.80"   # ERA CONSTANT — the gpu-ai-node figure, history only;
#                        # cf-160 legs read the Q9 block below.

# --- cf-160 batched Q9 (2026-11-28 OWNER ruling) — the 150 GB premise ----------
# Supersedes the D7/D10 keep-byte-unchanged boot-print default FOR THIS TICKET
# ONLY: the pairs re-pin against the resized gpu VM, receipt-gated by U-1's
# free -m / allocatable print (materially below premise — working rule < ~135
# GiB — the table returns via NEEDS_INFO BEFORE any sync). The NUMBERS ride the
# same cells (fn 110/110 RE-DERIVED, flash-TP1 110/110, q27 24/24, q27-tp2
# 24/24); the PREMISE and the co-boot verdict move: flash-TP1 + q27 becomes a
# schedulable AND RAM-feasible pair on the new node.
# [2026-12-03 D27, dated: the cells above are the 24Gi-era table — the trio
# pairs moved to 40Gi and the q27-co-boot verdict above re-derives to
# SCHEDULE-BLOCKED (110 + 40 = 150 > ~140 allocatable-class); the premise
# terms themselves are unmoved.]
# [2026-12-05 D32 epoch-B — SCHEDULING RE-COMPUTE, dated: the gpu guest grew
# 143.81 -> 172.65 GiB (allocatable ~171), so the ~140 denominator above is the
# OLD-GUEST ledger. On the enlarged guest the 150 (flash 110 + q27 40) and the
# 160 (i4r-at-120 + q27-at-40, [2026-12-05 D33]) pairs are SCHEDULABLE again,
# while 120 + 120 (any two 110+-class lanes) stays BLOCKED. The deliberate-
# scale-up discipline law itself is UNCHANGED — only the arithmetic verdicts
# moved. No suite leg consumes these sums (grep-verified at D27): ledger prose.]
# [2026-12-05 cf-161 D36 — CO-BOOT LAW CORRECTION of that epoch-B rider, dated
# (annotate, never rewrite): the "150/160 SCHEDULABLE again" verdicts priced
# only the LANES and dropped the co-tenant term every other row in this ledger
# carries. The node books 22.60 GiB of standing requests across 46
# non-radiance pods, and allocatable measures 172.65 EXACTLY (181035592Ki —
# the rider's ~171 was low). The honest rows: 120 + 40 + 22.60 = 182.60 >
# 172.65 — the i4r/q27 pair Pends as the fleet stands and clears only on a
# DRAINED node (160 <= 172.65); 110 + 40 + 22.60 = 172.60 clears 172.65 by
# 0.05 GiB — §D36 Q3 rules it NO in practice. The schedule law (exactly one
# 110+-class boot, deliberate scale-up) is UNCHANGED — the rider's verdicts
# were the arithmetic slip. Still ledger prose: no leg consumes these sums.]
PREMISE_TOTAL_GIB = "139.7"        # 150 GB decimal
PREMISE_ALLOCATABLE_GIB = "137.5"  # total minus ~2 GiB k3s/kernel reservations
RESIDENT_SYSTEM_BUDGET_GIB = "25"  # generous budget of gpu's resident stack
USABLE_ONE_GPU_POD_GIB = "112.5"   # 137.5 - 25: one big GPU pod's envelope
Q27_NODE_ALLOCATABLE_GIB = PREMISE_ALLOCATABLE_GIB
FN_COBOOT_MARGIN_GIB = "2.5"       # 137.5 - (110 + 25): fn + resident stack
# [2026-12-03 D27, dated — RETIRED AS DEAD TRUTH, re-pinned as the BLOCKED row:
# the 134 sum (110 + 24) and its "unlocked YES" verdict were the 24Gi-era
# ledger. The trio pairs now ride 40Gi (DECISIONS D27), so the flash + q27
# co-boot sums 110 + 40 = 150 against ~140 allocatable-class: SCHEDULE-BLOCKED
# outright (it was RAM-marginal before), and the resting-at-0 + deliberate
# scale-up discipline is load-bearing for SCHEDULING, not just KV. No suite
# leg consumed the old 134 value (grep-verified at retirement) — the constant
# stays as the ledger of the BLOCKED fact, never deleted silently.]
FLASH_Q27_COBOOT_SUM_GIB = "150"   # 110 + 40 = 150 vs ~140 OLD-GUEST allocatable —
#                        # SCHEDULE-BLOCKED there; [2026-12-05 D32 epoch-B: the enlarged
#                        # ~171 guest makes this sum SCHEDULABLE — rider above the table]
#                        # [2026-12-05 cf-161 D36, dated: the SCHEDULABLE verdict holds only
#                        # with the co-tenants drained — add the 22.60 GiB of standing
#                        # requests and the row reads 172.60 vs 172.65 allocatable, a 0.05
#                        # GiB margin §D36 Q3 rules NO in practice; ledger prose]
Q9_PAIR_TABLE = {
    # [2026-12-03 D27, dated: the q27 trio rows re-pin 24Gi -> 40Gi by the owner
    # band ruling (DECISIONS D27) — the SINGLE source the d10 params and the
    # q27 pair legs derive; the 110Gi-class rows are unmoved.]
    # [2026-12-07 cf-161 D39-B, dated: owner ruling B splits the q27 row to
    # 20Gi/40Gi (request/limit, "Do 20GB") — the trio's first non-Guaranteed
    # pair; per-side legs read [0]/[1] now, never one column for both. SCOPE
    # AMENDMENT (DECISIONS D39, owner 2026-12-07): the -tp2 and -i4r rows take
    # the SAME split in a follow-on DEV micro-lane — these cells are pinned at
    # the current bytes; the next test-lane touch re-pins them together with
    # the roster T2 dict, the relocation p4 TABLE, the guard Q9_PAIRS array,
    # the Q27_TP2/I4R_MEMORY constants and test_resting_lanes' c05 pair arm.]
    # [2026-12-07 cf-161 TEST-micro, dated: LANDED — the two cells below ride
    # the trio constants with the q27 row (one band law, three lanes, one
    # constant pair: a future trio move edits the constants, never a cell
    # here); the guard twins and the c05 arm re-pin on the same touch.]
    "radiance": ("110Gi", "110Gi"),
    "radiance-q27": (Q27_REQUEST, Q27_MEMORY),
    "radiance-flash-tp1": ("110Gi", "110Gi"),
    "radiance-q27-tp2": (Q27_REQUEST, Q27_MEMORY),
    # [2026-12-07 cf-161 TEST lane, dated: q27-i4r joins the table so the trio's
    # ruled pair lives in ONE source — the consumer that completed it from
    # Q27_I4R_MEMORY (test_d10/receipt_gate) folds here; today's bytes are the
    # uniform 40Gi pair, the D39-amendment split rides the micro-lane.]
    "radiance-q27-i4r": (Q27_REQUEST, Q27_MEMORY),
    # [2026-12-08 cf-161 D40, dated: the eighth lane joins with its OWN ruled
    # Burstable pair — requests 24Gi (the lane's reservation: 16 GiB park tier +
    # the engine-auto slot store + engine anon) beside the 40Gi cgroup ceiling
    # (owner option A, the shape D39-B set for the 27B trio). The literals mirror
    # Q435_MEMORY_REQUEST / Q435_MEMORY_LIMIT in the q435 constant block below;
    # the anti-drift import cross-check (receipt_gate _HELD_BAND + test_d10)
    # binds this row to those constants. The claim pair stays EQUAL 1/1.]
    "radiance-q435": ("24Gi", "40Gi"),
    # [2026-12-10 cf-161 D55 owner rulings, dated: the ninth lane — the q435 TP2
    # sibling — took the q27 TP2 CLASS band (20Gi requests / 40Gi limits) at landing:
    # the 16 GiB parking tier lands inside the cgroup and the disk-placed n-gram table
    # is no addend of either face (D55 said ~38.14 GiB bf16 for the iq5r pack;
    # [2026-12-10 cf-161 D55a, dated: the pack reverted to the q435 file, so the
    # streamed table is the e4m3 ~19.07 GiB one — same law, smaller table, still
    # disk-placed]). [2026-12-10 cf-161 D57 owner ruling, dated — THE PAIR MOVED with
    # the boot: "The TP2 lane actually took a little more ram than it was limited to,
    # so you'll need to increase that." The booted pod EXCEEDED the 40Gi limit, so
    # this row rises to 40Gi/60Gi and NO LONGER rides the q27 CLASS band — the 27B
    # trio genuinely runs 20/40 and stays there; the reservation face is now
    # 40 + 24 (q435) + 22.60 = 86.60 of 172.65 and the limits face 60 + 40 + 22.60 =
    # 122.60 inside the guest, and neither is the binding face at this claim shape
    # (the r9700 pair claim is).] The literals mirror Q435_TP2_MEMORY_REQUEST /
    # Q435_TP2_MEMORY_LIMIT in the constant block below (the D40 row's idiom —
    # the table sits above the block); the receipt gate's _HELD_BAND import
    # cross-check binds this row to those constants, a one-sided edit dies at
    # import.]
    "radiance-q435-tp2": ("40Gi", "60Gi"),
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # rows — the Swift PAIR. TP1 mirrors q435 D40-A (24Gi requests / 40Gi limits),
    # TP2 mirrors q435-tp2 D57 (40Gi requests / 60Gi limits — the raised pair). The
    # literals mirror SWIFT_MEMORY_REQUEST / SWIFT_MEMORY_LIMIT / SWIFT_TP2_MEMORY_*
    # in the constant block below (the D40 row's idiom — the table sits above the
    # block); the receipt gate's _HELD_BAND import cross-check binds these rows to
    # those constants, a one-sided edit dies at import.]
    "radiance-swift": ("24Gi", "40Gi"),
    "radiance-swift-tp2": ("40Gi", "60Gi"),
}
Q27_CATALOG_PRIOS = {   # OQ-16 approved: each STRICTLY below fn's 9/5/1,
    "urgent": 8,        # higher-wins polarity NOT inverted, fn rows
    "default": 4,       # byte-unchanged. priority-0 SEMANTICS UNVERIFIED —
    "low": 0,           # C16's smoke read confirms; the arms pin the
}                       # AUTHORED value, not a claimed behaviour.
Q27_CTX = 262144        # per-session ceiling (--max-model-len); the
#                        # ~335-409K aggregate is a CONCURRENCY caveat, not a
#                        # context number (§R19-Q1).
#                        # [2026-11-23 bug-radiance-27b-context-window D1/D2 —
#                        # re-pinned by ruling, contract carrier]: defined here,
#                        # referenced by no other leg. Pre-move it carried the
#                        # transcribed 200000 (V4). If C03's 27b-TP1 refutation
#                        # fires, this constant becomes the per-lane pair (TP1
#                        # 200000 / TP2 262144) — that split is C03's
#                        # pre-authored contract, not C01's.
Q27_CAPS_INPUT = ["text", "image"]           # in-pack vision tower (Q8 pattern);
#                                             # the C16 smoke retires the claim on failure
Q27_PEER_FLOOR = 4      # q27's default class; fn's 5 floor is NOT reused
#                        # (D54 records "fn's ranks are NOT stolen")
Q27_PEER_URL = f"http://{Q27_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
Q27_PEERS_EVIDENCE = REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-q27-peers-expected.yaml"
Q27_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}

# AC4's keyless ban scopes `tests` too, so this suite may not embed the env
# name contiguously — the token is ASSEMBLED at read time. A source that
# spells it out would green the ban by absence of evidence; assembling keeps
# the grep leg honest about its own files.
_KEYLESS_ENV_TOKEN = "RADIANCE_API" + "_KEY"


def keyless_env_token() -> str:
    return _KEYLESS_ENV_TOKEN


def q27_service_block() -> dict | None:
    """The top-level radiance-q27: block of the gpu service values, or
    None while C15-dev's D2 has not landed (designed-red naming C15, never a
    skip — the subtree and these legs ship in ONE commit-wave)."""
    if not SERVICE_VALUES.is_file():
        return None
    return yaml.safe_load(SERVICE_VALUES.read_text()).get(Q27_APP_NAME)


def q27_region_text() -> str:
    """Raw text of the radiance-q27: subtree INCLUDING its law comments —
    YAML parses no comments, and AC8's switch discipline is comment-carried,
    so the comment arms read this window (the leading comment block plus the
    subtree lines up to the next top-level key)."""
    assert SERVICE_VALUES.is_file(), (
        "cf-160 C02: services/gpu/prod/values.yaml missing — the q27 overlay has no host"
    )
    lines = SERVICE_VALUES.read_text().splitlines()
    start = next((i for i, ln in enumerate(lines) if re.match(r"^" + Q27_APP_NAME + r":", ln)), None)
    assert start is not None, (
        "cf-160 C02: no top-level radiance-q27: subtree in the gpu service values — dev's "
        "has not landed (comment legs are designed-red until the overlay block exists; C15 owns it)"
    )
    top = start
    while top > 0:
        prev = lines[top - 1]
        if prev.strip() == "" or prev.lstrip().startswith("#"):
            top -= 1
            continue
        break
    end = next((i for i in range(start + 1, len(lines)) if re.match(r"^[^ \t#]", lines[i])), len(lines))
    return "\n".join(lines[top:end])


def radiance_q27_peers_evidence() -> dict:
    """Load + self-validate the q27 peer evidence (the fn loader's model laws:
    a non-empty duplicate-free models_states chain whose last state equals
    models_allowed). D13 per-key law: the fn file stays byte-untouched; this
    sibling is the q27 block's single source, and dev conforms values to it."""
    assert Q27_PEERS_EVIDENCE.is_file(), (
        f"cf-143 C15: {Q27_PEERS_EVIDENCE} missing — the q27 peer evidence is the "
        "test-session single source (D13 per-key extension)"
    )
    data = yaml.safe_load(Q27_PEERS_EVIDENCE.read_text())
    assert isinstance(data, dict) and isinstance(data.get(Q27_APP_NAME), dict), \
        "radiance-q27-peers-expected.yaml must carry a radiance-q27: mapping"
    ev = data[Q27_APP_NAME]
    states = ev.get("models_states")
    assert isinstance(states, list) and states, \
        "q27 evidence needs models_states — every wave's exact peer list is pinned"
    final = ev.get("models_allowed")
    assert isinstance(final, list) and final and states[-1] == final, \
        "q27 evidence: last models_states must equal models_allowed"
    for i, ids in enumerate(states):
        assert isinstance(ids, list) and ids and len(set(ids)) == len(ids), \
            f"models_states[{i}] must be a non-empty duplicate-free list"
    return ev


def expected_radiance_q27_peer(ev: dict, models: list) -> dict:
    """The sanctioned rendered peers.radiance-q27 block for one models list —
    proxy/timeouts/filters verbatim from the evidence, models one of the
    states (the wave law). Derives nothing it does not read."""
    assert models in ev["models_states"], (
        f"peers.radiance-q27 models {models} is not one of the sanctioned waves "
        f"{ev['models_states']} — wave changes route through the test session"
    )
    return {
        "proxy": ev["proxy"],
        "models": models,
        "timeouts": ev["timeouts"],
        "filters": ev["filters"],
    }


@functools.lru_cache(maxsize=None)
def _render_q27_cache() -> tuple:
    """Render the SAME chart dir with release name gpu-radiance-q27 (cf-160
    C02; gpu-ai-radiance-q27 before it) and
    the extracted radiance-q27 subtree (the appset-merge shape: per-app
    values = merge $extraValues (index $.Values $appName)). Missing subtree
    is a RED naming C15, not a skip: the subtree is C15-dev's own landing."""
    block = q27_service_block()
    assert isinstance(block, dict), (
        "cf-160 C02: services/gpu/prod/values.yaml carries no top-level radiance-q27: "
        "subtree — dev's relocation has not landed; the q27 render legs are designed-red until it does "
        "(no gpu-side q27 subtree exists against today's tree — §12 red-first law)"
    )
    with tempfile.TemporaryDirectory(prefix="radiance-q27-test-") as tmp:
        vals = Path(tmp) / "vals.yaml"
        with vals.open("w") as fh:
            yaml.safe_dump(block, fh)
        out = subprocess.run(
            [
                "helm", "template", Q27_RELEASE, str(CHART_DIR),
                "-f", str(vals),
                "--set", "domain=spencerslab.com",
                "--set", f"clusterName={CLUSTER}",
            ],
            capture_output=True, text=True, timeout=300,
        )
        if out.returncode != 0:
            raise AssertionError(
                f"C15: helm template failed for the q27 release ({Q27_RELEASE}):\n{out.stderr}"
            )
        docs = tuple(d for d in yaml.safe_load_all(out.stdout) if d)
        return docs, out.stdout


def render_q27():
    """(docs, raw stdout) for the gpu-radiance-q27 release render."""
    ok, reason = helm_ready()
    assert ok, reason
    return _render_q27_cache()


def helm_ready() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, ("helm binary not on PATH (~/.local/bin/helm — export PATH; "
                       "without it the helm-guarded tests skip silently, EXPLORE §4)")
    return True, ""


def chart_values() -> dict:
    return yaml.safe_load(chart_values_text())


def chart_values_text() -> str:
    path = CHART_DIR / "values.yaml"
    assert path.is_file(), (
        "C02: charts/radiance/values.yaml missing — the radiance engine chart is not "
        "implemented yet (missing chart reads as a named red, never a bare trace)"
    )
    return path.read_text()


def service_block() -> dict | None:
    """The top-level radiance: block of the gpu service values, or None
    while C04 has not landed (d.get-style, mirroring the workflow's hardened
    extraction — AC6: the CI leg works BEFORE and AFTER the block lands)."""
    if not SERVICE_VALUES.is_file():
        return None
    return yaml.safe_load(SERVICE_VALUES.read_text()).get("radiance")


def service_block_present() -> bool:
    return isinstance(service_block(), dict)


def radiance_peers_evidence() -> dict:
    assert RAD_PEERS_EVIDENCE.is_file(), (
        f"cf-143 C02/C04: {RAD_PEERS_EVIDENCE} missing — the radiance peer evidence is the "
        "test-session single source (D13)"
    )
    data = yaml.safe_load(RAD_PEERS_EVIDENCE.read_text())
    assert isinstance(data, dict) and isinstance(data.get("radiance"), dict), \
        "radiance-peers-expected.yaml must carry a radiance: mapping"
    return data["radiance"]


@functools.lru_cache(maxsize=None)
def _render_cache(release: str, service: bool, extra: str) -> tuple:
    with tempfile.TemporaryDirectory(prefix="radiance-test-") as tmp:
        cmd = [
            "helm", "template", release, str(CHART_DIR),
            "--set", "domain=spencerslab.com",
            "--set", f"clusterName={CLUSTER}",
        ]
        if service:
            block = service_block()
            assert block is not None, (
                "cf-160 C02: services/gpu/prod/values.yaml has no top-level radiance: block — "
                "the relocated lane subtree has not landed (the chart-default legs run without it)"
            )
            vals = Path(tmp) / "vals.yaml"
            with vals.open("w") as fh:
                yaml.safe_dump(block, fh)
            cmd += ["-f", str(vals)]
        if extra:
            cmd += extra.split()
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        if out.returncode != 0:
            raise AssertionError(
                f"C02: helm template failed (release={release}, service={service}):\n{out.stderr}"
            )
        docs = tuple(d for d in yaml.safe_load_all(out.stdout) if d)
        return docs, out.stdout


def render(release: str = "radiance", service: bool = False, extra_set: str = ""):
    """(docs, raw stdout); raises AssertionError on helm failure. Default is
    the CHART-DEFAULTS render (C02's own surface); service=True is the C04-
    gated overlay leg (AC6)."""
    return _render_cache(release, service, extra_set)


def deployment(docs) -> dict:
    deps = [d for d in docs if d.get("kind") == "Deployment"]
    assert deps, "C02: no Deployment rendered"
    assert len(deps) == 1, f"C02: expected one Deployment, got {[d['metadata']['name'] for d in deps]}"
    return deps[0]


def pod_spec(deploy: dict) -> dict:
    return deploy["spec"]["template"]["spec"]


def serve_container(deploy: dict) -> dict:
    for c in pod_spec(deploy).get("containers", []):
        if c.get("name") == SERVE_NAME:
            return c
    raise AssertionError(
        f"C02: no container named {SERVE_NAME!r}; got {[c.get('name') for c in pod_spec(deploy).get('containers', [])]}"
    )


def fetch_init(deploy: dict) -> dict:
    inits = pod_spec(deploy).get("initContainers") or []
    assert len(inits) == 1, f"C02: expected exactly one init container, got {[i.get('name') for i in inits]}"
    assert inits[0].get("name") == INIT_NAME, f"C02: the init container is named {inits[0].get('name')!r}, want {INIT_NAME}"
    return inits[0]


def env_map(container: dict) -> dict:
    return {e["name"]: e.get("value") for e in container.get("env", [])}


def flag_pairs(args: list) -> dict:
    """Rendered args as {flag: value-or-None} (duplicates would clobber — the
    set-equality test asserts uniqueness separately)."""
    out: dict = {}
    i = 0
    while i < len(args):
        tok = args[i]
        if not isinstance(tok, str) or not tok.startswith("--"):
            i += 1
            continue
        if "=" in tok:
            flag, val = tok.split("=", 1)
            out[flag] = val
            i += 1
        elif i + 1 < len(args) and not str(args[i + 1]).startswith("--"):
            out[tok] = args[i + 1]
            i += 2
        else:
            out[tok] = None
            i += 1
    return out


def resources(container: dict) -> dict:
    return container.get("resources") or {}


def services(docs) -> list:
    return [d for d in docs if d.get("kind") == "Service"]


def amd_gpu_ledger_names() -> dict:
    """The device->pool map from the vendored chart's expected-names ledger
    (C07's values-comment authority — RESEARCH §R6-Q1). Line-scoped: a
    comment line that names the PCI device id (7551/1586) must also name the
    pool (`gpu-...` token, with or without the amd.com/ prefix) on the same
    line — so the cross-chart identity leg reads ONE authority, no second
    copy. Returns {"7551": <pool-name-without-prefix>, "1586": ...} for the
    ledger rows found (the R9700 row additionally expected to name C0)."""
    assert AMD_GPU_VALUES.is_file(), (
        "C02 AC4: charts/amd-gpu/values.yaml missing — the vendored plugin chart (C07) must "
        "land first; it is the sole producer of the pool names this chart claims"
    )
    out: dict[str, str] = {}
    for ln in AMD_GPU_VALUES.read_text().splitlines():
        if not ln.lstrip().startswith("#"):
            continue
        m = re.search(r"(amd\.com/)?(gpu-[a-z0-9][a-z0-9.-]*)", ln)
        if not m:
            continue
        # cf-161 C04: 7448 (W7900) joins the ledger grammar once the patched
        # table grows its row — the cross-chart identity leg reads the third
        # pairing from this same single authority.
        for device in ("7551", "1586", "7448"):
            if device in ln and device not in out:
                out[device] = m.group(2)
    return out


# --- 2026-11-feat-radiance-multi-instance C05: the four-lane roster -------------
# Two RESTING releases join fn + q27 (ask 4's 4x deployment). The values here are
# the ticket's SPECS, authored in the test session; dev conforms
# services/gpu/prod/values.yaml to them (cf-160 C02; the D13 single-source law
# the evidence
# YAMLs carry). Priority classes come from
# tests/pipeline-models/TEST_SPEC.md §3 as resolved by the coordinator's follow-up
# ruling (urgent/def cross-lane unique and strictly below the live lanes, trios
# strictly decreasing per lane, no negative rung, the fn/27b-tp2 low tie ACCEPTED
# — separate engines never compete for queue slots); keys are the catalog SUFFIX
# classes: urgent > default > low under higher-wins, matching surface.sh M9-A's
# table. Do not "simplify" a row without re-running that proof.
FLASH_TP1_APP_NAME = "radiance-flash-tp1"
FLASH_TP1_RELEASE = CLUSTER + "-" + FLASH_TP1_APP_NAME   # gpu home since cf-160 C02
FLASH_TP1_SERVED_ID = "qwen3.8-flash-next-radiance-tp1"
FLASH_TP1_MEMORY = "110Gi"          # the fn pair held: same working set, same cgroup price
FLASH_TP1_CLAIM_COUNT = "1"         # one card, quoted string (the shipped claim shape)
FLASH_TP1_PEER_FLOOR = 3            # == this lane's own default class, never fn's 5
FLASH_TP1_CATALOG_PRIOS = {"urgent": 7, "default": 3, "low": 2}
FLASH_TP1_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
FLASH_TP1_PEER_URL = f"http://{FLASH_TP1_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
# Lane-scoped absence exemption (cf-161 C02 repair, dated — the latent hazard
# the transcription re-count exposed): ABSENT_FLAGS is the FN-era law, but the
# ruled TP1 recipe SHIPS the host mirror (kv-resident 32768, derived from the
# immutable cf-143 TP1 array — the OQ-F transcription mandates it), and no leg
# may bar a key the lane's ruled profile requires. The exemption NAMES this
# lane and drops exactly the one key: fn keeps all four bars byte-identical,
# the never-ship trio (ratio, api-key pair) stays barred here too, and the
# q27 dense lanes keep their own Q27_ABSENT_FLAGS bar. The mirror's VALUE here
# stays policed by the transcription equality + the profile set-equality (a
# render that drops kv-resident is a MISSING key, not an absent one).
ABSENT_FLAGS_BY_LANE = {
    FLASH_TP1_APP_NAME: ("--expert-vs-cache-ratio", "--api-key", "--api-key-env"),
}
FLASH_TP1_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-flash-tp1-peers-expected.yaml"
)
# The transcription source, named by commit: the cf-143 TP1-era array (the file as
# it stood BEFORE e7536b2c9 flipped the fn lane to TP2). [2026-11-23
# bug-radiance-27b-context-window D5/D9 — the fidelity claim is BOUNDED BY
# RULING; cf-161 re-count, dated]: the lane is that array with exactly FOUR
# values swapped — the served id (the lane's own, OQ-F), the context (262144,
# per ruling D5/D9), the kv dtype (fp8 → i8, per cf-161 Q2; the D-16 seqs
# swap retired with the re-freeze — see flash_tp1_profile), and the model pack
# (fp8-iq4r-moe → IQR-V4, per cf-161 Q3: the 1.x trunk is startup-REFUSED on
# every 2.x, so the pack swap moved all four lanes — the earlier "no FOURTH
# value" cap counted a world where the pack held, and is superseded by that
# ruling, dated, not silently). The source commit is immutable and the lane
# moves by ruling, so this leg is a four-swap deviation-with-ruling and NEVER
# AGAIN described as verbatim.
FLASH_TP1_TRANSCRIPTION = ("e7536b2c9^", "charts/radiance/values.yaml")

Q27_TP2_APP_NAME = "radiance-q27-tp2"
Q27_TP2_RELEASE = CLUSTER + "-" + Q27_TP2_APP_NAME       # gpu home since cf-160 C02
Q27_TP2_SERVED_ID = "qwen3.8-27b-radiance-tp2"
Q27_TP2_MEMORY = Q27_MEMORY         # [2026-12-03 D27: trio band move 24Gi -> 40Gi, owner-ruling
#                        # authority DECISIONS D27 — same ruling as Q27_MEMORY beside it]
                        # q27's pair held (D28(6): the boot print adjudicates)
# [2026-12-07 cf-161 D39-B + scope amendment, dated: the trio-split ruling
# extends to this lane — today's bytes are still the uniform 40Gi pair, the
# micro-lane's bytes are 20Gi/40Gi; the pair law lives in Q9_PAIR_TABLE (the
# per-side legs derive), this constant stays the ceiling-face and the
# LANES-spec scalar until the micro re-pin flips both together.]
# [2026-12-07 cf-161 TEST-micro, dated: the re-pin LANDED, and the RESOLUTION
# on this constant is ALIASING, not flipping — it stays the ceiling face (one
# literal, at Q27_MEMORY, the trio's shared band law) and never becomes a
# request expectation. Grep-verified at this touch: the LANES memory key
# feeds only the shape leg's boot-face class read and the c05 pair arm, and
# that arm now derives per-side from Q9_PAIR_TABLE — no consumer reads the
# scalar on the request face. The flip above predates that derivation and is
# its era record.]
Q27_TP2_CLAIM_COUNT = "2"           # both cards: the TP2 shape of the same pool
Q27_TP2_PEER_FLOOR = 2              # == this lane's own default class
Q27_TP2_CATALOG_PRIOS = {"urgent": 6, "default": 2, "low": 1}
Q27_TP2_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
Q27_TP2_PEER_URL = f"http://{Q27_TP2_RELEASE}.default.svc.cluster.local:8000"        # NO /v1
Q27_TP2_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-q27-tp2-peers-expected.yaml"
)
Q27_TP2_EXTRA_FLAGS = ("--tp", "2", "--tp-wire", "wht6")   # the ONLY add over the q27 array

# --- cf-161 C03: the fifth release (U-6 rebased + converted) --------------------
# [2026-11-30 cf-161 Q4 ruling — the fp8v4 block RETIRED here, annotated not
# silently deleted]: the U-6 `radiance-q27-fp8v4` pattern returns as the
# SMALLER-KV TP2 variant, rebased onto the post-cf-160 gpu layout and
# converted: fp8_v4 exists in no 2.x (refused by name, RESEARCH §4) and the
# strings fp8v4/fp8_v4 are barred from every live surface (C03 AC3). The lane
# name and served id are i4r-BEARING per C03 ("KV-neutral or i4r-bearing");
# the dtype travels as the lane's AUTHORED required input — the two TP2 lanes
# differ ONLY by that passed-in value plus identity (owner 2026-11-30 anti-
# duplication criterion). q27-TP2 geometry, resting 0 (D-4 rationale carries:
# TP1 funds M ~1.9 at any in-family dtype), seqs 8 by the shipped fallback —
# the U-6 D-20 seqs-8 ruling SURVIVES, it just no longer needs an authored
# line because the fallback is 8 (cf-161 re-freeze). Served id follows the
# sibling idiom (`<model>-radiance-<variant>`); a rename routes through the
# test session (D13 single-source law).
Q27_I4R_APP_NAME = "radiance-q27-i4r"
Q27_I4R_RELEASE = CLUSTER + "-" + Q27_I4R_APP_NAME   # gpu home — U-6's gpu-ai naming is retired with the rebase
Q27_I4R_SERVED_ID = "qwen3.8-27b-radiance-i4r"
Q27_I4R_MEMORY = Q27_MEMORY         # [2026-12-03 D27: trio band move 40Gi pair, owner-ruling
#                                      # authority DECISIONS D27 — the D10 exception path, not a violation]
#                                      # the q27-TP2 held pair (D10 law: no memory value moves in C03;
#                                      the C04 48 GB re-pricing is that chunk's own receipt-gated act)
# [2026-12-07 cf-161 D39-B + scope amendment, dated: this lane's row now lives
# IN Q9_PAIR_TABLE (the pair's single source, uniform 40Gi/40Gi at today's
# bytes); the amendment's 20Gi/40Gi split rides the micro-lane, which flips the
# table row and this ceiling-face constant together — the d10/receipt_gate
# constant-completion overrides retired with the row joining the table.]
# [2026-12-07 cf-161 TEST-micro, dated: the micro landed, and its RESOLUTION
# on this constant is ALIASING, not flipping — the table row split, this
# ceiling face held (aliased to Q27_MEMORY: the trio's one band law keeps one
# literal). The pair expectation for every per-side leg derives from
# Q9_PAIR_TABLE now; grep-verified, no consumer reads this scalar on the
# request face, and the boot-face class read only ever sees a booted lane —
# the trio rests at 0. The flip above was the pre-derivation expectation.]
Q27_I4R_CLAIM_COUNT = "2"            # both cards: the TP2 shape of the same pool (NOTES at-most-one-TP2-up)
Q27_I4R_KV_DTYPE = "i4r"             # the lane's AUTHORED RADIANCE_KV_CACHE_DTYPE value (C03)
# i6r is the ruled FALLBACK VALUE for this same input (acceptance bar miss ->
# one-line data edit + DECISIONS line, owner 2026-11-30); never a FORM change.
Q27_I4R_KV_FALLBACK = "i6r"
Q27_I4R_PEER_FLOOR = 1               # == this lane's own default class (D45/D-22 carries)
# D-22 trio re-adopted for the rebased lane (cf-161 C03): fifth trio 5/1/0 —
# urgent 5 (unique, below 27b-TP2's 6), default 1, low 0 (the named low tie in
# ACCEPTED_LOW_TIES). The twelve existing rows never move; ladder 9/8/7/6/5.
Q27_I4R_CATALOG_PRIOS = {"urgent": 5, "default": 1, "low": 0}
Q27_I4R_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
Q27_I4R_PEER_URL = f"http://{Q27_I4R_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
Q27_I4R_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-q27-i4r-peers-expected.yaml"
)

I4R_APP_NAME = "radiance-i4r"
I4R_RELEASE = CLUSTER + "-" + I4R_APP_NAME
I4R_SERVED_ID = "qwen3.8-flash-next-radiance-i4r"
I4R_MEMORY = "120Gi"                    # [2026-12-05 D33, dated: the owner RAM-ngram
#                        # ruling (DECISIONS D32/D33, shape (a′)) moves THIS lane's held
#                        # band 110Gi -> 120Gi: with the 47.68 GiB PLE table resident in
#                        # RAM the runtime anon prices ~111 GiB, so the >=4 GiB PIN law
#                        # makes 120 MANDATORY (110 would OOM-class the pod; boot print
#                        # adjudicates). Host pool 24576 and prefix tier 16384 UNTOUCHED
#                        # as ruled. The D12 fn-byte mirror is history at the band: fn
#                        # holds 110, this lane rides its own ruled figure now.]
I4R_CLAIM_COUNT = "2"                   # TP2 on the r9700 pair — D10's FORCED geometry
I4R_KV_DTYPE = "i4r"                    # the lane's AUTHORED required input (the pair's axis)
I4R_KV_FALLBACK = "i6r"                 # the ruled one-line fallback VALUE, same law as q27's pair
I4R_CTX = 262144                        # the NATIVE window — the lane authors no rotary override
# [2026-12-05 D33, dated: RADIANCE_NGRAM_PLACEMENT=ram, THIS lane alone (the D32/D33
# ruling, shape (a′)): the PLE table (47.68 GiB — RESEARCH Round 5) goes host-RAM
# resident instead of the disk/mmap face; both engine gates pass on the enlarged
# 172.65 GiB guest (U-35 cleared by the owner: "172GB is real") and the band above
# funds the PIN law. [2026-12-05 review-R1 truth fix, dated — replaces this
# bracket's first-draft "siblings author nothing" sentence, which was FALSE as
# written:] the posture is per family — i4r is the ONLY lane authoring "ram";
# the flash family (fn, flash-TP1, long-context) each author "disk" EXPLICITLY
# in their lane env (and FULL_PROFILE carries the same byte), and only the q27
# trio authors NO ngram env at all (BAR class — test_q27_lane). The explicit
# disk lines are PAIR-LAW WITNESSES — a reader must not delete them to
# "conform" a lane; the fn<->i4r pair's ngram leaf delta reads exactly those
# authored bytes.]
# [2026-12-05 owner ruling D36, dated — the CURRENT census: TWO lanes author
# "ram" now — radiance-i4r (D33) and radiance-long-context (D36, the lane that
# actually boots — the fleet's first ram boot). The explicit-disk witnesses
# are fn and flash-TP1 only; the q27 trio still authors no ngram env at all
# (BAR class). Both flash TP2 pairs carry their own ngram leaf delta (fn disk
# against each ram sibling) — the witness law is unchanged.]
I4R_NGRAM_PLACEMENT = "ram"
# The ruled per-lane seqs (owner ruling 2026-12-02, dated): admission raised
# to 12 on the owner's live observation — scaled up, sessions stalled at 4
# running with the KV pool at ~33%. The ONLY lane authoring a seqs env; the
# fallback 8 (MAX_NUM_SEQS_DEFAULT) still carries the other six, and the D-16
# per-lane law moves THIS lane's receipt bar to 12 only — 20 since
# [2026-12-03, D26: the session-cap ruling], rider at the constant below.
# [2026-12-05 D34: the lane's value DOWN to 8 — the fallback byte; per the
# ENV_DEFAULTED law that retires its env line too, so NO lane authors a seqs
# env again and all seven bars ride the fallback; the D24-D33 env window is
# record.] [2026-12-05 D35, dated: RE-AUTHORED — the owner capacity cap
# ("performance degrades after 4" on a real workload) puts the value BELOW the
# fallback, and the same ENV_DEFAULTED law now requires the env line again
# (D34's reverse move, moved forward: the projection is lawful in both
# directions). The fleet is NO LONGER seqs-uniform: FIVE lanes compose the
# fallback 8, TWO (i4r, long-context) each author 4 [2026-12-05 D35, dated
# count fix: this rider's first draft said "six lanes at the fallback" — that
# counted the two capped lanes twice; seven = five + two is the fleet truth];
# "the ONLY lane authoring" above is D24-D34 era.]
# [2026-12-06 cf-161 D37, dated: the cap steps ONE slot down on both capped
# lanes — the two authored seqs are 3 now, so the era chain reads
# 12 -> 20 -> 8 (fallback-era retirement) -> 4 (D35) -> 3 (D37). The five/two
# census above is UNCHANGED (3 is still below the fallback 8, so the same
# ENV_DEFAULTED/D-20 law keeps both envs authored); the receipt bars follow
# the envs to 3 (D-16) and the boot print adjudicates.]
# Pool math unchanged:
# the worst-case full-length overcommit is accepted on the owner's
# observation, not funded by new pool capacity.
I4R_MAX_NUM_SEQS = "3"   # [2026-12-05 D34, dated: owner CAPACITY ruling after the
                         # 23:05:00Z KV-saturation event (preemptions GAUGE 0->2, total 3 per
                         # vllm:num_preemptions_total, KV peak
                         # 0.98, aggregate 200-260 -> 72-86 tok/s, self-recovered;
                         # EXPLORE D34 Q2/Q5) — i4r seqs 20 -> 8. This is a
                         # CAPACITY directive, not the closed seqs-12 sweep class:
                         # 8 slots at the observed mix price ~43% of the pool (the
                         # event class becomes impossible), worst-case overcommit
                         # ~12%. The receipt bar follows the value DOWN to 8 by
                         # the D-16 read-don't-write law, and the lane's
                         # PROVISIONAL-open status CLOSES AS CONSEQUENCE if the
                         # boot print lands at the derived ~8.4 — never by
                         # tampering: the gate-tampering bar stands (D49 — the
                         # ruled response to a miss is lane data, not a gate edit).
                         # The env LINE RETIRES with the move (ENV_DEFAULTED law:
                         # fallback-equal authors nothing — the D-20 re-override
                         # trap); the config still composes 8 through the FORM
                         # fallback and the fold leaf dissolves (values equal).
                         # Era record: 12 at D24, 20 at D26 above — the only
                         # env-authoring window this lane ever had.] [2026-12-05 D35,
                         # dated: owner capacity cap after real-workload days —
                         # "performance degrades after 4" — value 8 -> 4, BELOW
                         # the fallback so the env line is RE-AUTHORED (the
                         # ENV_DEFAULTED/D-20 law requires it; the D34 retirement
                         # stands as era record). The receipt bar follows to 4
                         # (D-16 read-don't-write); 4 slots make the D34
                         # saturation class structurally impossible on this
                         # lane. The lane RESTS meanwhile (replicas 0, D35).]
                         # [2026-12-06 cf-161 D37, dated: owner cap step 4 -> 3 — the
                         # same law one slot lower: 3 stays BELOW the fallback 8, so the
                         # env line stays authored (ENV_DEFAULTED/D-20), the receipt bar
                         # follows the env to 3 (D-16), and the D34 saturation class stays
                         # structurally impossible per-lane — the cap only tightened. The
                         # print arrives on an owner scale-up (replicas 0).]
I4R_PEER_FLOOR_UNROUTED = 1             # C03's inert state: the D-22 inherited-fn-rung byte
#                                       held while NO catalog row carries the id (no route can
#                                       select a priority the catalog does not offer)
I4R_PEER_FLOOR_ROUTED = 0               # the ruled trio's default rung (D18's 4/0/0); C04 lands
#                                       rows and floor 0 TOGETHER — a floor is never a free
#                                       knob, only the two states above (the pair law the
#                                       floor-flip leg executes)
I4R_CATALOG_PRIOS = {"urgent": 4, "default": 0, "low": 0}
I4R_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
I4R_PEER_URL = f"http://{I4R_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
I4R_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-i4r-peers-expected.yaml"
)
I4R_PACK = (MODEL_PATH, PACK_REPO, PACK_BYTES, PACK_LFS_SHA)   # fn's tuple, byte-identical (D12)

LONGCTX_APP_NAME = "radiance-long-context"
LONGCTX_RELEASE = CLUSTER + "-" + LONGCTX_APP_NAME
LONGCTX_SERVED_ID = "qwen3.8-flash-next-radiance-long-context"
LONGCTX_MEMORY = "120Gi"               # [2026-12-05 owner ruling D36 — CHOICE D36-A,
#                        # dated: the pair moves 110Gi -> 120Gi (request==limit kept
#                        # EQUAL, Guaranteed) with THIS lane's RAM-ngram ruling. The move
#                        # is the owner's CHOICE — symmetry with the resting radiance-i4r
#                        # lane and seqs headroom — NOT arithmetic: the ram-era printed
#                        # pin ~= 93.8 GiB (host pool 25.19 + prefix tier 16.00 + the
#                        # 40-slot store 4.40 — 10 a sequence, geometric-backoff keeps 9
#                        # at the 524288 window, EXPLORE §D36 replay — + staging 0.50 +
#                        # the 47.68 table) already passes the >= 4 GiB PIN law at 110
#                        # with 16.2 GiB of slack (break-evens: 110 to seqs ~15, 120 to
#                        # ~24). Host pool 24576 and prefix tier 16384 UNTOUCHED per
#                        # ruling; the boot print adjudicates. The D12 fn-byte mirror is
#                        # history at the band — the D33 I4R_MEMORY shape, the SECOND
#                        # owner-gated move on the D10 owned path (test_d10 rider).]
#                        # [2026-12-06 owner ruling D38, dated: the "prefix tier 16384
#                        # UNTOUCHED" clause above is the D36-era state at the BAND move — the
#                        # band still stands 120Gi untouched, but D38 later moved THIS lane's
#                        # prefix-cache tier 16384 -> 30720 (LONGCTX_PREFIX_CACHE_MIB), the
#                        # park-tier raise for ~10 offloaded sessions. The host pool 24576 is
#                        # the byte that stayed; the tier is now this lane's own.]
LONGCTX_CLAIM_COUNT = "2"
LONGCTX_KV_DTYPE = "i4r"
LONGCTX_CTX = 524288                    # authored DATA (env line + one ctx constant, D3)
LONGCTX_ROPE = "yarn:2"                 # the lane's ONLY rotary override (D1/D2); quoted in the
#                                       rendered YAML — bare `rope-scaling: yarn:2` is a YAML
#                                       "mapping values" shape (D2(c)), so tests pin the quoted byte
LONGCTX_MAX_NUM_SEQS = "3"              # [2026-12-05 D35, dated: owner capacity cap —
# "performance degrades after 4" on a real workload. The lane's FIRST authored
# seqs line: BELOW the fallback 8, so the ENV_DEFAULTED/D-20 law REQUIRES the
# env (absent-means-default would silently admit 8). Receipt bar follows to 4
# (D-16). This lane now carries the default-boot replicas (D35 flip).]
# [2026-12-06 cf-161 D37, dated: owner cap step 4 -> 3 — the era chain is
# 12 -> 20 -> 8 (fallback-era retirement) -> 4 (D35) -> 3 (D37); 3 stays BELOW
# the fallback 8 so the env law is unchanged (ENV_DEFAULTED/D-20 keeps the
# line authored) and the receipt bar follows the env to 3 (D-16). The
# accepted-M-shortfall FLOOR follows the cap to 3 too (DECISIONS D37
# addendum — the floor-4 band was the bar-8 era record); this lane BOOTS by
# default, so the next sync's print adjudicates.]
# [2026-12-05 owner ruling D36, dated: RADIANCE_NGRAM_PLACEMENT=ram on THIS
# lane too — the D33 i4r posture MIRRORED, the constant pattern at
# I4R_NGRAM_PLACEMENT followed exactly (single source: the profile below and
# the env-authority legs derive from this byte). This is the lane that BOOTS
# (D35), so the ruling makes the fleet's DEFAULT BOOT its first ram boot: the
# 47.68 GiB PLE table pins as a PRIVATE locked copy (+12-40 s at boot; this
# pack refuses ram=DIR table sharing, so two ram lanes can never share a table
# — the exactly-one-boot law is a HARD RAM constraint now, EXPLORE §D36). The
# band above funds the PIN law with the CHOICE margin (D36-A); fn and
# flash-TP1 keep their explicit-disk witnesses, the q27 trio its BAR class;
# the boot print adjudicates.]
LONGCTX_NGRAM_PLACEMENT = "ram"
LONGCTX_PREFIX_CACHE_MIB = "30720"      # [2026-12-06 owner ruling D38, dated — the park-tier
#                        # raise: the fleet authored one 16384 tier fleet-wide since D26; this
#                        # lane moves OFF-family to 30720 so the host prefix-cache tier — the
#                        # ONLY authorable parking knob (the engine's session store is auto-30
#                        # and --checkpoint-slots has no FORM arm, D34 class) — funds ~10
#                        # offloaded sessions at the 524288 window (DECISIONS D38 DECIDED O2).
#                        # fn and radiance-i4r and the q27 trio STAY 16384 BY RULING (lc-only):
#                        # the raise is AUTHORABLE truth for this lane, tail-recompute returns
#                        # beyond the park ceiling are ACCEPTED (U-42). The band (120Gi) is
#                        # UNTOUCHED — a tier move, not a band move. The boot print (~30.00 GiB
#                        # nominal / ~28 conservative prose) adjudicates; the post-sync
#                        # `I kv tiers:` line is this row's receipt.]
LONGCTX_PEER_FLOOR = 0                  # the ruled trio's default rung (D18's 3/0/0)
LONGCTX_CATALOG_PRIOS = {"urgent": 3, "default": 0, "low": 0}
LONGCTX_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
LONGCTX_PEER_URL = f"http://{LONGCTX_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
LONGCTX_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-long-context-peers-expected.yaml"
)
LONGCTX_PACK = (MODEL_PATH, PACK_REPO, PACK_BYTES, PACK_LFS_SHA)   # same pack, same kv, different ctx

# --- cf-161 D40: the EIGHTH release (radiance-q435) -----------------------------
# The PARKED lane (parked by DECISIONS D42, 2026-12-08; landed under DECISIONS
# D40's boot-now ruling): Qwen4-35B-A3B on the single-card W7900 pool, iq4r-v4
# rung, native 1M window with NO rotary override, the family 16384 park tier,
# disk ngram (the 19.07 GiB PLE table streams through a bounded O_DIRECT row
# cache, so it carries NO host-RSS term), spec depth 3 — the DFlash2 legal block
# (drafts + 1 is a power of two; the byte is 2^k - 1). seqs is UNAUTHORED because
# the owner's 8 IS the FORM fallback (ENV_DEFAULTED/D-20 — a fallback-equal byte
# would pin the lane if the chart fallback ever moves). replicas 0: the boot
# receipt refused the card (no gfx1100 kernel for this model's trunk op forms),
# so the D40 boot-now exception to the resting-lane law is CLOSED and the fleet
# again rests SEVEN of EIGHT lanes with exactly one default boot.
# [2026-12-08 cf-161 D45 owner ruling, dated: the "spec depth 3" the paragraph
# above recites is the D42-era record — the constant below now reads 0 (drafting
# off), because on 2.7.0 the drafter's own attn_paged band is the only refusal
# left and depth 0 is the only depth that boots (RESEARCH ROUND 12).]
# [2026-12-08 cf-161 D46 owner rulings, dated: this lane BOOTS — the paragraph's
# "PARKED" and "replicas 0" and "SEVEN of EIGHT" are the D42-era record. The
# kernel-scope refusal closed at the 2.7.0 bump; what stopped the lane after it
# was LOAD placing the fused hyper-connection op's weights on the mapped tier,
# which the owner ruled off with the engine process env below
# (Q435_HC_WRITE_READ) and back on at replicas 1 ("set the scale for q435 to 1").
# The fleet census is therefore TWO default boots — this lane and
# radiance-long-context — and SIX of EIGHT resting.]
Q435_APP_NAME = "radiance-q435"
Q435_RELEASE = CLUSTER + "-" + Q435_APP_NAME
Q435_SERVED_ID = "qwen4-35b-radiance"
Q435_MODEL_PATH = "/models/radiance/qwen4-35b-a3b-iq4r-v4-df2.rad"   # the ruled iq4r rung
Q435_PACK_REPO = "StillDeadcode/qwen4-35b-a3b-iqr-v4"
Q435_PACK_FILE = "qwen4-35b-a3b-iq4r-v4-df2.rad"
Q435_PACK_BYTES = 43_512_446_976             # 40.52 GiB (HF tree API read 2026-12-08)
Q435_PACK_LFS_SHA = "22a77600f3848e6697bef8ca68754bc30a5f8e51a539c4a38ae07a61c35d2c43"
Q435_PACK_URL = f"https://huggingface.co/{Q435_PACK_REPO}/resolve/main/{Q435_PACK_FILE}"
Q435_PACK = (Q435_MODEL_PATH, Q435_PACK_REPO, Q435_PACK_BYTES, Q435_PACK_LFS_SHA)
Q435_KV_DTYPE = "i4r"                        # [2026-12-09 cf-161 D52 owner ruling, dated: the lane
#                        # moves i8 -> i4r, the rotated 4-bit trunk cache — rows source-proven on
#                        # gfx1100 at the bs4/gqa8 geometry (r3d_rows.cpp:2481/:2529/:2783) and the
#                        # drafter band keeps int8 under a rotated trunk by engine law
#                        # (rad_arch.h:2059-2062). The pack card's own serve example named above
#                        # is the landing-era byte; required input either way.]
Q435_CTX = 1048576                           # the native 1M window — the family's SECOND ctx divergence
Q435_TP = "1"                                # single W7900, EQUALS the pod claim (cross-channel law)
Q435_CLAIM_COUNT = "1"                       # one of the one-card W7900 pool
Q435_NGRAM_PLACEMENT = "disk"                # the bounded row-cache posture (RESEARCH ROUND 8)
Q435_PREFIX_CACHE_MIB = "16384"             # the family figure by ruling (fn/i4r/q27 trio keep it)
Q435_PREFIX_CACHE_TTL = "0"                 # the fleet-wide retention era (D26)
Q435_NUM_SPECULATIVE_TOKENS = "0"           # [2026-12-08 cf-161 D42, dated: 2 -> 3. DFlash2's query
#                        # block is drafts + 1 and must be a power of two, so the legal depths are
#                        # 2^k - 1 (0/1/3/7) and "2" was never representable on this pack; 3 is the
#                        # pack card's own serve example and every other lane's byte. U-46 ANSWERED
#                        # by the boot receipt — the old "upstream's dated single-card ruling" was
#                        # the SERIAL-MTP depth in docs/QWEN4-35B.md, a head this pack replaces.]
#                        # [2026-12-08 cf-161 D45 owner ruling, dated: 3 -> 0 —
#                        # drafting off, and on 2.7.0 this is the boot byte. The
#                        # image bump closed the MoE class; the ONE band the stock
#                        # receipt still refuses is the drafter's own attn_paged
#                        # (h128 gqa8 window 2048 i8, q_len = drafts + 1). libr3d
#                        # at 2.7.0 registers no (h128, gqa8, i8) row at ANY
#                        # q_len and depth 7 cuts TWO bands, so 0 is the only
#                        # depth whose drafter is never declared (RESEARCH ROUND
#                        # 12). The leaf is a genuine delta over fn from here —
#                        # restoration is the 2.7.1 image byte plus 0 -> 7.]
Q435_MAX_NUM_SEQS = "12"                     # [2026-12-09 cf-161 D54 owner ruling, dated:
#                        # "on the 435 w7900 do 12 lanes" — the owner's "lanes" is CONCURRENT
#                        # SESSIONS (the max-num-seqs channel). 12 differs from the FORM
#                        # fallback 8, so the ENV_DEFAULTED/D-20 law REQUIRES the authored env
#                        # line; the "UNAUTHORED because 8 IS the fallback" line this constant
#                        # replaces was the D40-era record (fallback-equal authors nothing).
#                        # By the D-16 per-lane law this byte moves ONLY q435's receipt bar,
#                        # to 12; the boot print adjudicates (pool-backs M >= 12 against the
#                        # doubled i4r cache, ~3.1M cached tokens expected at the D52 receipt.)]
# [2026-12-10 cf-161 D58 owner ruling, dated — RETIRED: the constant this line
#                        # carried, Q435_HC_WRITE_READ = "0" (authored by the 2026-12-08 D46
#                        # ruling, whose reasoning the D46 bracket above keeps as the record:
#                        # stock 2.7.0 declared the fused hc_write_read op for a bf16-mixer
#                        # pack, libr3d registered it under its e4m3 geometry only, the op
#                        # resolved host-only, pin_mapped put the hyper-connection weights on
#                        # the mapped tier, and LOAD refused with RAD_E_STATE — RESEARCH ROUND
#                        # 13), is gone with the 2.9.0 trio above. The boot receipt at this
#                        # pin is the hc band resolving ON DEVICE with no mapped-tier line,
#                        # so the switch runs at its engine default and the lane's rendered
#                        # env is FOURTEEN again (5 REQUIRED + 9 OPTIONAL — the D48/D54
#                        # TEN->FOURTEEN->FIFTEEN counts recited above are era records). A
#                        # boot refusal at 2.9.0 re-opens D46: restoration is this constant,
#                        # its LANE_ENV_PASSTHROUGH row and the one env entry, and the revert
#                        # rides the ledger law if the whole pin must drop.]
# THE VENDOR SAMPLING SET (cf-161 D48, owner ruling 2026-12-09 — the four OPTIONAL
# leaves this lane authors beside its four sizing leaves). Values are the base
# model's published THINKING-mode numbers [S149]; the key spellings are the engine's,
# not the env names' (RADIANCE_TEMPERATURE composes `temp`, [S145][S151]). Strings,
# like every other authored numeric here: the FORM interpolates them verbatim and the
# profile law compares the parsed leaf against this text.
# [2026-12-09 cf-161 D49 owner ruling, dated — the four bytes now carry the FALLBACK SET:
# temp 0.7, top-p 0.8, top-k 20 (unchanged), min-p 0.05. The owner's real-use test saw the
# vendor thinking-mode set loop almost immediately on the quantized pack — the condition D48
# reserved for authoring ("author it as env if loops show up in practice"). The vendor
# numbers above are the D48 landing record; DECISIONS D49 carries the ladder if this set
# also loops.]
# [2026-12-12 cf-161 D59 owner ruling, dated — VENDOR SET RESTORED, the D49 bracket above
# stands as its era's record: "Ok so that does seem to work. Now I'd like you to restore
# the suggested temp, top_k, etc." The owner ruled on the first real turns at the 2.9.0
# pin (D58) — the loop class was the #949 decode defect the bump fixed, so the D49 swap
# was a configure-around of an engine bug, not a quant property. The four bytes return to
# the base model's published THINKING-mode numbers [S149]: temp 1.0, top-p 0.95, top-k 20,
# min-p 0.0. The D49 fallback set above stays the DOCUMENTED FALLBACK — if loops return
# at 2.9.0 those four values plus the DECISIONS D49 ladder are the route back.]
Q435_TEMP = "1.0"
Q435_TOP_P = "0.95"
Q435_TOP_K = "20"
Q435_MIN_P = "0.0"
Q435_MEMORY_REQUEST = "24Gi"                 # [2026-12-08 cf-161 D40-A, dated: owner option A —
#                        # the requests face reserves this lane's own class (tier 16 + the engine-
#                        # auto slot store + engine anon, order 20-24 GiB); Burstable BY RULING,
#                        # the shape D39-B set for the 27B trio. SCHEDULABILITY binds: 120 (lc) +
#                        # 24 + 22.60 co-tenants = 166.60 <= 172.65; a 40Gi request would sum
#                        # 182.60 and Pend (the D36 class).]
Q435_MEMORY_LIMIT = "40Gi"                   # the cgroup ceiling — keeps the >= 4 GiB PIN-law slack
Q435_REPLICAS = 0                            # [2026-12-13 cf-205 D-P44 owner ruling, dated: 1 -> 0 —
#                        # the boot-state switch EVICTS this lane: pool exclusivity lets only one
#                        # 1/1 W7900 claimant be UP, and the switch rules radiance-flash-tp1 over it.
#                        # No shape byte moves; the lane's raw trio and the fleet-default ids answer
#                        # the loud resting-lane shape until the pools alternate back. The D46/D42
#                        # chain below is the era record of the two earlier moves of this one cell.]
#                        # [2026-12-08 cf-161 D46 owner ruling, dated: 0 -> 1 —
#                        # "set the scale for q435 to 1". The park below answered a kernel-scope refusal
#                        # the 2.7.0 bump closed; what stopped the lane after the bump is a LOAD-phase
#                        # placement fault, and the lane now carries the byte that clears it (the hc
#                        # passthrough env, Q435_HC_WRITE_READ). The live release is already hand-scaled
#                        # to 1 with no automated syncPolicy behind it, so this cell is what removes the
#                        # OutOfSync trap and the lane boots BY SYNC — no owner scale act is owed.]
#                        # [2026-12-08 cf-161 D42, dated: 1 -> 0 — the PARK, by
#                        # owner ruling after the boot receipt (the lane booted once; 81 trunk op forms
#                        # have no kernel on gfx1100 or on the host, and the published image bundles no
#                        # gfx1100 target — RESEARCH ROUND 9). The D40 boot-now ruling this byte carried
#                        # at LANDING stands as history, not drift: this was the fleet's first landing
#                        # commit to ship replicas 1 by rule, and the print it asked for closed the rule.
#                        # The resting-lane law needs no exception any more.]
Q435_PEER_FLOOR = 0                          # the ruled trio's default rung (named 2/0/0, ladder O1)
Q435_CATALOG_PRIOS = {"urgent": 2, "default": 0, "low": 0}   # the THIRD named no-cheap-queue trio
Q435_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
Q435_PEER_URL = f"http://{Q435_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
Q435_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-q435-peers-expected.yaml"
)


def q435_profile() -> dict:
    """The eighth lane's ruled profile, DERIVED from fn's FULL_PROFILE by
    EXACTLY the authored deltas this lane carries (no smuggled per-lane arm):
    TP 2->1 (one W7900, no tp-wire — one card splits nothing), the iq4r-v4 pack,
    the native 1M window, the lane's own served id, and — the three OPTIONAL
    leaves this lane authors that fn shares the value of by coincidence, listed
    so the fold sees them: ngram-placement disk (fn disk too — same value, NOT a
    delta), prefix-cache-mib 16384 (fn 16384 — same, NOT a delta), and
    --num-speculative-tokens 3 (fn 3 — same since cf-161 D42 legalised this
    lane's depth, NOT a delta; the 2 this lane shipped with was never a legal
    DFlash2 ask). The ONE genuine delta over fn is the pack/ctx/served-id
    identity. The expert family (placement, host-pool, gpu-headroom,
    max-num-batched-tokens, checkpoint-interval) is ABSENT — at TP1 iq4r the
    routed experts sit inside the resident weights, so no host tier to size; a
    byte here would be the inert-lever class the suite refuses. seqs is NOT in
    this dict: the lane authors no env and composes the fallback 8 through the
    FORM, the ENV_DEFAULTED/D-20 law. [2026-12-08 cf-161 D45 owner ruling, dated
    — the spec sentence above is the D42-era record: this lane now authors 0
    while fn authors 3, so --num-speculative-tokens JOINS the genuine deltas
    over fn (the drafter is off to boot — libr3d@2.7.0 serves no windowed
    h128/gqa8/i8 row at any q_len, RESEARCH ROUND 12). FLASH_PAIR_LAW needs no
    move: q435 is not a member of any declared pair.] [2026-12-08 cf-161 D46,
    dated — this dict is the COMPOSED-CONFIG vector: every key is a flag the FORM
    renders. The lane's rendered env carries a TENTH entry, RADIANCE_HC_WRITE_READ
    (Q435_HC_WRITE_READ), that is NOT a key here — the engine reads that name from
    its own process environment, 2.7.0 has no --hc-* flag to render it into, and
    the radiance.yaml this vector projects therefore holds no hc leaf, which is
    the passthrough proof the C03 render legs charge. expected_env adds it through
    the ENV_PASSTHROUGH class, never through a flag.] [2026-12-09 cf-161 D48 owner
    ruling, dated — the vector gains FOUR leaves, the vendor sampling set (Q435_TEMP
    and siblings): keys the engine does have flags for, at models.<ID> scope, so they
    belong in this dict exactly as the sizing leaves do, and the rendered env grows
    TEN -> FOURTEEN with the sampler channels last. They are a genuine delta over fn,
    which authors no sampler byte and therefore serves the model card's own numbers —
    the `model` default the engine's docs column names [S151].] [2026-12-09 cf-161 D49
    owner ruling, dated — the four leaves now carry the FALLBACK SET (the owner's real-use
    test looped under the vendor set on the quantized pack); only the constants moved and
    this dict derives from them, so no key and no derivation law moves here.] [2026-12-09
    cf-161 D54 owner ruling, dated: seqs RE-FORMS as a genuine delta over fn — the lane
    authors RADIANCE_MAX_NUM_SEQS 12 (above the fallback, ENV_DEFAULTED-required), the
    rendered env grows FOURTEEN -> FIFTEEN, and the dict's --max-num-seqs key now carries
    the AUTHORED 12 (Q435_MAX_NUM_SEQS), composing no more. "seqs is NOT in this dict"
    above is the D40-era record.] [2026-12-10 cf-161 D58 owner ruling, dated — the hc
    entry this docstring's D46 clause recites (the TENTH env entry, closing the count at
    FIFTEEN per D54) is RETIRED at the 2.9.0 pin: the boot receipt is the hc band
    resolving ON DEVICE with no mapped-tier line. This dict never carried an hc key —
    process env composes no flag — so no key and no derivation moves here; the lane's
    rendered env is FOURTEEN again (5 REQUIRED + 9 OPTIONAL).]"""
    return {
        "--model": Q435_MODEL_PATH,
        "--port": "8000",
        "--host": "::",
        "--tp": Q435_TP,
        "--max-model-len": str(Q435_CTX),
        "--max-num-seqs": Q435_MAX_NUM_SEQS,      # [2026-12-09 cf-161 D54: authored 12 — above the
                                                  # fallback, so ENV_DEFAULTED projects the env line;
                                                  # the composed leaf and the bar both follow the byte]
        "--kv-cache-dtype": Q435_KV_DTYPE,
        "--prefix-cache-mib": Q435_PREFIX_CACHE_MIB,
        "--prefix-cache-ttl": Q435_PREFIX_CACHE_TTL,
        "--ngram-placement": Q435_NGRAM_PLACEMENT,
        "--num-speculative-tokens": Q435_NUM_SPECULATIVE_TOKENS,
        # cf-161 D48: the four sampler leaves. This dict is the COMPOSED-CONFIG
        # vector, so an authored env must appear here as its engine key or the
        # set-equality law reads the render as carrying an unruled leaf.
        "--temp": Q435_TEMP,
        "--top-p": Q435_TOP_P,
        "--top-k": Q435_TOP_K,
        "--min-p": Q435_MIN_P,
        "--served-model-name": Q435_SERVED_ID,
    }

# --- cf-161 D55: the NINTH release (radiance-q435-tp2), D55a pack amendment ----------
# THE TP2 SIBLING OF THE q435 LANE (owner rulings 2026-12-09/10: "implement a
# qwen435-tp2 that scale=0 using the r9700 set at i4 with ngram at 16fb", "on the
# R9700 tp 2 do 16 lanes"). Qwen4-35B-A3B at world 2 on the two-card R9700 pool,
# PARKED at replicas 0 by the ruling ("that scale=0" — git state, not a suggestion;
# every sync re-applies the 0 over a hand-scale).
# [2026-12-10 cf-161 D55a owner ruling, dated — THE PACK SUPERSEDED, same day the
# lane landed: "Ok, I don't want ANY i5 or i6 or 8", scoped by "Sorry, just meant
# for 435, leave i8 in q27 and fn." The iq5r-df2 pack D55 authored (67,977,080,832 B
# = 63.31 GiB, lfs 2185b1f3…, repo gosta77/qwen4-35b-a3b-iq5r-radiance — the D55
# recitation below is that era's record, kept per annotate-never-rewrite) is BARRED
# with i5/i6, and the 16-bit n-gram ask is VOID for i4 rungs: the ruling is
# pack-domain (e4m3 vs bf16 stored forms, rad_block_ple.h:214-225; ROUND 19 [S167]
# — no serve-time or env knob), and the published bf16-PLE containers are exactly
# the IQ5R/IQ6R rungs. The lane now rides the q435 lane's OWN pack byte-for-byte
# (file qwen4-35b-a3b-iq4r-v4-df2.rad, 43,512,446,976 B = 40.52 GiB, lfs
# 22a77600f3848e6697bef8ca68754bc30a5f8e51a539c4a38ae07a61c35d2c43, repo
# StillDeadcode/qwen4-35b-iqr-v4) — so the pack below is NOT re-spelled, it IS
# Q435_PACK (the D12 I4R_PACK single-source idiom), and the CONSEQUENCE, stated
# honestly: the marker is q435's sha, so this lane's first boot fetches NOTHING —
# the shared-marker skip class the q27 TP2 pair already states for its pack, not the
# D55 "REAL FETCH" posture. The shared claim stays at the D54 face 227.60/300 GiB
# (not the 290.91 D55 priced), U-3 demotes to hygiene, the runtime is unmoved (the
# host gather emits bf16 rows either way), and the depth-2 one-edit route via the
# -mtp sibling is barred too (it is an iq5r-rung file) — the real spec choice is
# 3 / 7 / 0. The q435 lane itself byte-untouched: only the tp2 quad moved.]
# THE WINDOW sits UNDER the model's trained 1048576 at the FAMILY figure (pair
# geometry prices it: ~0.63 GiB/rank of paged KV at 262144 vs ~13.1 GiB/rank at
# native 1M) — the lane is NOT a ctx divergence, no rope byte, and the catalog
# trio maps through the family figure. [2026-12-13 owner ruling D-P39, dated —
# THE SERVED FACE MOVED: this lane now serves the NATIVE 1M (1048576, Q435_TP2_CTX
# above — "BOTH FACES" with the litellm lane row), so the two sentences above are
# the D55-era record: the lane IS a ctx divergence BY RULING, the catalog trio
# still maps through the family figure (D-P43, Q435_TP2_CATALOG_CTX), and the rope
# byte stays unauthored — native needs no extension. The 13.1 GiB/rank pricing the
# family figure was avoiding is now accepted, declare-solvable but tight against
# the buffers (the cf-255 swift-tp2 precedent class, same geometry).] SPEC 3 is the DFlash2 block law (drafts + 1
# power of two; the legal set {0,1,3,7}, the D42/U-46 boot receipt — drafting ON:
# libr4d registers the drafter's windowed rows this card needs, the family libr3d
# lacks). SEQS AUTHORED 16 (D54's concurrent-sessions ruling; above the fallback,
# ENV_DEFAULTED/D-20 commands the byte; the receipt bar follows to 16, D-16).
# FIFTEEN env entries: the five REQUIRED inputs, then the TP2 wire (sibling
# grammar — EVERY TP2 lane authors RADIANCE_TP_WIRE wht6 beside RADIANCE_TP and no
# TP1 lane does), the sizing leaves, the four sampler channels. NO hc byte: the
# fused hyper-connection pair is native on RDNA4 (qwen4exp_fp8.cpp:321-324 runs
# the fuse unless the env reads exactly "0"; a "0" here would be a downgrade), so
# LANE_ENV_PASSTHROUGH stays WITHOUT this lane — the hc passthrough is the W7900
# lane's lane-scoped entry, never a family one. [2026-12-10 cf-161 D58, dated: the
# trio move retired even the W7900 lane's entry — the map is EMPTY fleet-wide now —
# so this lane's NO-hc byte stands unchanged and its count stays FIFTEEN.]
Q435_TP2_APP_NAME = "radiance-q435-tp2"
Q435_TP2_RELEASE = CLUSTER + "-" + Q435_TP2_APP_NAME
Q435_TP2_SERVED_ID = "qwen4-35b-radiance-tp2"         # honest-id law: distinct from
#                        # qwen4-35b-radiance — one id advertised by two peers gets no
#                        # route at all (internal/router/peer.go, cf-178 D35 era)
# PACK [2026-12-10 cf-161 D55a owner ruling, dated]: the six Q435_TP2_PACK_* constants
# D55 spelled are RETIRED by the amendment — the pack now IS the q435 lane's file
# byte-for-byte, so the tuple is the reference, never a re-spelling (the file's
# single-source law, the D12 I4R_PACK idiom). Consequence: the staging marker is
# q435's sha — shared-marker skip, this lane's first boot fetches NOTHING (the q27
# TP2 pair's posture, not the D55 lone-sha REAL-FETCH era, which the supersession
# bracket above records).
Q435_TP2_PACK = Q435_PACK                    # (modelPath, repo, 43,512,446,976 B,
#                        # lfs 22a77600…2c43) — read from these bytes; the values
#                        # quad must equal this tuple (p4 + the pack leg bind it)
Q435_TP2_KV_DTYPE = "i4r"                    # the owner's "r9700 set at i4": the rotated
#                        # 4-bit cache, rows source-proven at the TP2 geometry (each rank
#                        # holds one KV head, ratio 8, r4d_rows.cpp:998-1009)
Q435_TP2_CTX = 1048576                       # [2026-12-13 owner ruling D-P39, dated — the SERVED face
#                        # moves to the model's NATIVE 1M ("BOTH FACES": the litellm lane row rung and this
#                        # env move in one chunk): the D55 pair-geometry pricing (below) is the era record,
#                        # the window is now the trained length. NO rope byte — native, nothing to reach
#                        # past. The lane stays PARKED; the boot is an owner leg.]
#                        # The FAMILY figure 262144 (~0.63 GiB/rank paged KV vs ~13.1 GiB/rank at 1M, the
#                        # pair geometry pricing the window UNDER the trained 1M) is the D55-day record:
Q435_TP2_CATALOG_CTX = 262144                # [2026-12-13 owner batched round, dated — D-P43: the RAW catalog
#                        # trio KEEPS the family figure while the served face moves. The client-facing ladder
#                        # is a separate surface; a follow-the-serve trio move would be its own dated era and
#                        # the batch round ruled it UNMOVED. The catalog-row ctx expectations read through
#                        # this constant; the serve-side ctx reads Q435_TP2_CTX above.]
Q435_TP2_TP = "2"                            # EQUALS the pod claim (cross-channel law)
Q435_TP2_TP_WIRE = "wht6"                    # the TP2 family grammar (5 TP2 siblings before
#                        # this lane authored it, zero TP1 lanes; one card splits nothing)
Q435_TP2_CLAIM_COUNT = "2"                   # both R9700 cards: the strictest cell in the
#                        # roster — claim-exclusive of every other 2/2 claimant
Q435_TP2_NGRAM_PLACEMENT = "disk"            # the ~19.07 GiB e4m3 table (the q435 pack's,
#                        # D55a) streams through the bounded row cache, shared across
#                        # ranks, never pod RSS
Q435_TP2_PREFIX_CACHE_MIB = "16384"          # the family figure (the q27 TP2 pair carries it
#                        # in the same 20Gi/40Gi band)
Q435_TP2_PREFIX_CACHE_TTL = "0"              # the fleet-wide retention era (D26)
Q435_TP2_NUM_SPECULATIVE_TOKENS = "3"        # drafting ON: the nearest legal DFlash2 depth
#                        # above the ruled-and-refused 2 (block law, D42/U-46); the pack
#                        # card's own serve example and the four drafting lanes' byte
Q435_TP2_MAX_NUM_SEQS = "16"                 # [2026-12-10 cf-161 D54/D55 owner ruling, dated:
#                        # "on the R9700 tp 2 do 16 lanes" — CONCURRENT SESSIONS; above the
#                        # fallback 8 so the byte is commanded and the receipt bar resolves
#                        # to 16 through it (D-16); the print adjudicates (16 x 262144 ~
#                        # 4.2M tokens worst case against the pool-backs line). [2026-12-13
#                        # D-P39, dated: the window move re-prices the arithmetic — 16 x
#                        # 1048576 ~ 16.8M tokens worst case; print adjudicates.]]
Q435_TP2_TEMP = "1.0"                        # the vendor set, the TP1 sibling's — same model,
Q435_TP2_TOP_P = "0.95"                      # same quantized-pack loop experiment already
Q435_TP2_TOP_K = "20"                        # run; this lane does not re-run it. [2026-12-12
Q435_TP2_MIN_P = "0.0"                       # cf-161 D59 owner ruling, dated: "restore the
#                        # suggested temp, top_k, etc." — these four carry the restored vendor
#                        # thinking-mode set [S149] beside the TP1 sibling; the D49 fallback
#                        # (0.7/0.8/20/0.05) was the #949 loop era, documented above, and it
#                        # returns by that record if loops come back at 2.9.0]
Q435_TP2_MEMORY_REQUEST = "40Gi"             # [2026-12-10 cf-161 D57 owner ruling,
#                        # dated: "The TP2 lane actually took a little more ram than it
#                        # was limited to, so you'll need to increase that." — the booted
#                        # pod EXCEEDED the D55 40Gi LIMIT, so the q27 TP2 CLASS pair
#                        # (20Gi/40Gi) is superseded FOR THIS LANE: requests 40Gi fund
#                        # the working set the boot proved (park tier 16 + slot store +
#                        # anon), limits 60Gi restore the >= 4 GiB PIN-law slack above
#                        # the proven peak. Burstable by design; the next boot print
#                        # adjudicates (a print materially under 40 makes the REQUEST a
#                        # re-tune-DOWN candidate — owner read, no repo byte rides it)]
Q435_TP2_MEMORY_LIMIT = "60Gi"               # the raised cgroup ceiling; the ~19.07 GiB
#                        # e4m3 table is still NOT an addend (disk placement streams it)
Q435_TP2_REPLICAS = 0                        # the D55 park: PARKED AT LANDING, the owner's
#                        # "that scale=0"; boots only by hand-scale, sync re-applies the 0
Q435_TP2_PEER_FLOOR = 0                      # the ruled trio's default rung (named 2/0/0,
#                        # the FOURTH no-cheap-queue lane, mirrors the TP1's 0 by ruling)
Q435_TP2_CATALOG_PRIOS = {"urgent": 2, "default": 0, "low": 0}   # mirrors q435's 2, NOT
#                        # rung 1 — a ruled MIRROR (re-ranking the pair is the owner's lever)
Q435_TP2_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
Q435_TP2_PEER_URL = f"http://{Q435_TP2_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
Q435_TP2_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-q435-tp2-peers-expected.yaml"
)


def q435_tp2_profile() -> dict:
    """The ninth lane's ruled profile, DERIVED from its TP1 sibling's dict by
    EXACTLY the authored deltas the lane carries (the q27_tp2_profile idiom —
    the base profile plus the TP pair applied and the lane's own served id):
    --tp 1->2 with the tp-wire JOINING as the only structurally ADDED leaf (the
    TP2 family grammar), --max-model-len 1048576->262144 (the family figure;
    the pair geometry prices the window), --max-num-seqs 12->16 (the D54/D55
    concurrent-sessions ruling), --num-speculative-tokens 0->3 (drafting ON:
    libr4d carries the drafter's windowed rows libr3d refused — the TP1 lane's
    0 is a libr3d constraint this card does not share), and the served id.
    --model is NOT a delta: the D55 lane shipped it on the iq5r-df2 pack (the
    16-bit ruling's pack-domain read, D55-era record), and the D55a owner
    amendment — "Ok, I don't want ANY i5 or i6 or 8", scoped "just meant for
    435" — reverted the quad to the q435 lane's own file, so the pair now
    derives the model leaf UNCHANGED through the sibling (shared marker, zero
    fetch). The UNAUTHORED families stay the pair's shared law: kv i4r on both,
    disk ngram, tier 16384, TTL 0, the sampler four — a shared value is NOT a
    delta and appears here only through the derivation. No hc key and no hc
    env: the fused pair is native here (see the constant block above)."""
    return {**q435_profile(), "--tp": Q435_TP2_TP, "--tp-wire": Q435_TP2_TP_WIRE,
            "--max-model-len": str(Q435_TP2_CTX), "--max-num-seqs": Q435_TP2_MAX_NUM_SEQS,
            "--num-speculative-tokens": Q435_TP2_NUM_SPECULATIVE_TOKENS,
            "--served-model-name": Q435_TP2_SERVED_ID}

# --- cf-255: the TENTH + ELEVENTH releases (the Swift PAIR) -----------------------
# [2026-12-12 cf-255 owner batched-round answers, dated: "We actually need 2
# instances of the deployment tp2 for the R9700s and tp1 for the w7900" + "Qwen4
# 35b is 1m kv, so switft would be too. Would like to keep that." — the STOCK
# Swift Qwen4-35B-A3B (ukisai finetune) at the IQ4R rung lands as a PAIR mirroring
# the radiance-q435 / radiance-q435-tp2 shapes: radiance-swift (TP1, single-card
# W7900) + radiance-swift-tp2 (TP2, two-card R9700). BOTH stage the SAME djeddyau
# file — shared marker, no double fetch (the q435 pair precedent). ctx 1048576 on
# BOTH (the owner's 1M-on-both ruling — NOT the q435-tp2's 262144), KV i4r, parked
# at replicas 0 (disk deferred: boot + PVC expansion are post-review owner legs,
# DECISIONS cf-255 "disk"). The pack is registry-grounded (RESEARCH §Q2(B): the
# djeddyau repo's own SHA256SUMS confirms the lfs oid) — never invented. The
# dbstraffin df2 pack stays a DOCUMENTED DATED FALLBACK in prose only, never a
# second pack entry here (DECISIONS cf-255 "pack").]
SWIFT_APP_NAME = "radiance-swift"
SWIFT_RELEASE = CLUSTER + "-" + SWIFT_APP_NAME
SWIFT_SERVED_ID = "swift-qwen4-35b-radiance"      # honest-id law (D7): the Swift
#                        # finetune is a distinct model from the original-Qwen q435
#                        # lane, so its served id is its own — the one-hop-per-id
#                        # law forces the -tp2 sibling's id too (below).
# THE PACK-TRUTH TRIPLE (D43) — modelPath, RADIANCE_MODEL_PATH and the fetch
# url/lfsSha/marker move together or not at all, and are BYTE-IDENTICAL on both
# pair members (the shared-marker pair precedent: the TP2's radianceFetch is the
# TP1's byte-for-byte, so the TP2's first boot fetches NOTHING).
SWIFT_MODEL_PATH = "/models/radiance/swift-qwen4-iq4r-v4-bf16ple.rad"
SWIFT_PACK_REPO = "djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R"
SWIFT_PACK_FILE = "swift-qwen4-iq4r-v4-bf16ple.rad"
SWIFT_PACK_BYTES = 62_602_891_264          # 58.30 GiB (HF tree API, RESEARCH §Q2(B))
SWIFT_PACK_LFS_SHA = "f72cfdae26f5f1dca2c2d664078aa88905a00681ed5e4f81d14fb542a94f2100"
SWIFT_PACK_URL = f"https://huggingface.co/{SWIFT_PACK_REPO}/resolve/main/{SWIFT_PACK_FILE}"
SWIFT_PACK = (SWIFT_MODEL_PATH, SWIFT_PACK_REPO, SWIFT_PACK_BYTES, SWIFT_PACK_LFS_SHA)
# 58.30 GiB > the 48 GB W7900 VRAM — radiance STREAMS the BF16 PLE table from disk
# (the q435 precedent: the table never enters host RSS); the ~21.5 GiB GPU-resident
# weights fit the card. TP1 feasibility is boot-print-adjudicated by the owner at
# boot (a deferred leg, dated risk rider in the lane-block prose — NOT an AC).
SWIFT_KV_DTYPE = "i4r"                        # the fleet ladder's KV rung (owner: i4r both)
SWIFT_CTX = 1048576                           # the owner's 1M-on-both ruling — the native
#                        # window, no rotary override (the model is trained that long)
SWIFT_TP = "1"                                # single W7900, EQUALS the pod claim (cross-channel law)
SWIFT_CLAIM_COUNT = "1"                       # one of the one-card W7900 pool
SWIFT_NGRAM_PLACEMENT = "disk"                # the BF16 PLE table streams through the bounded
#                        # O_DIRECT row cache — disk placement, never a host-pool term
#                        # (the q435 family keeps routed experts inside resident weights)
SWIFT_PREFIX_CACHE_MIB = "16384"             # the family figure by ruling
SWIFT_PREFIX_CACHE_TTL = "0"                 # the fleet-wide retention era (D26)
SWIFT_NUM_SPECULATIVE_TOKENS = "0"           # mirror q435 TP1: drafting OFF. The native-MTP
#                        # drafter's spec depth is boot-print-adjudicated (the q435 pair's
#                        # 0/3 were priced for a DFlash2 pack; depth 0 is always safe — the
#                        # drafter is never declared). Dated risk rider, not an AC.
SWIFT_MAX_NUM_SEQS = "12"                    # mirror q435 D54 (the concurrent-sessions ruling);
#                        # ABOVE the fallback 8, so the ENV_DEFAULTED/D-20 law REQUIRES the
#                        # authored env line and the D-16 receipt bar resolves to 12 through it
# THE VENDOR SAMPLING SET (the D59 restored thinking-mode numbers, the q435 pair's bytes —
# same finetune family, same quantized-pack loop experiment; this pair does not re-run it).
SWIFT_TEMP = "1.0"
SWIFT_TOP_P = "0.95"
SWIFT_TOP_K = "20"
SWIFT_MIN_P = "0.0"
SWIFT_MEMORY_REQUEST = "24Gi"                # mirror q435 D40-A (the requests face reserves the
#                        # lane's own class); Burstable BY RULING, the D39-B shape
SWIFT_MEMORY_LIMIT = "40Gi"                  # the cgroup ceiling — keeps the >= 4 GiB PIN-law slack
SWIFT_REPLICAS = 0                           # PARKED (disk deferred — boot + PVC expansion are
#                        # post-review owner legs; the resting-lane law with no exception)
SWIFT_PEER_FLOOR = 0                         # the ruled trio's default rung (named 1/0/0 — the
#                        # FIFTH no-cheap-queue lane, urgent rung 1 the strict next rung)
SWIFT_CATALOG_PRIOS = {"urgent": 1, "default": 0, "low": 0}   # the Swift PAIR shares urgent
#                        # rung 1 by the mirror precedent (one model family, like q435/q435-tp2
#                        # sharing rung 2); default 0 == low 0 by the dated NAMED amendment
SWIFT_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
SWIFT_PEER_URL = f"http://{SWIFT_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
SWIFT_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-swift-peers-expected.yaml"
)


def swift_profile() -> dict:
    """The tenth lane's ruled profile, DERIVED from fn's FULL_PROFILE by EXACTLY
    the authored deltas this lane carries (the q435_profile idiom — the composed-
    config vector, every key a flag the FORM renders): TP 2->1 (one W7900, no
    tp-wire — one card splits nothing), the djeddyau IQ4R pack, the native 1M
    window (the owner's 1M-on-both ruling), the lane's own served id, and the
    OPTIONAL leaves this lane authors (seqs 12 above the fallback, ngram disk,
    the 16384 park tier, TTL 0, spec 0, the four sampler bytes). The expert
    family (placement, host-pool, gpu-headroom, max-num-batched-tokens,
    checkpoint-interval) is ABSENT — at TP1 iq4r the routed experts sit inside the
    resident weights, and the BF16 PLE table is ngram-placement: disk, not a
    host-pool term; a byte here would be the inert-lever class the suite refuses.
    No rope: the owner's 1M ruling is the native window, no extension to author.
    No hc key: retired at the 2.9.0 pin (the map is EMPTY fleet-wide)."""
    return {
        "--model": SWIFT_MODEL_PATH,
        "--port": "8000",
        "--host": "::",
        "--tp": SWIFT_TP,
        "--max-model-len": str(SWIFT_CTX),
        "--max-num-seqs": SWIFT_MAX_NUM_SEQS,      # authored 12 — above the fallback, so
                                                   # ENV_DEFAULTED projects the env line (D-16 bar)
        "--kv-cache-dtype": SWIFT_KV_DTYPE,
        "--prefix-cache-mib": SWIFT_PREFIX_CACHE_MIB,
        "--prefix-cache-ttl": SWIFT_PREFIX_CACHE_TTL,
        "--ngram-placement": SWIFT_NGRAM_PLACEMENT,
        "--num-speculative-tokens": SWIFT_NUM_SPECULATIVE_TOKENS,
        "--temp": SWIFT_TEMP,
        "--top-p": SWIFT_TOP_P,
        "--top-k": SWIFT_TOP_K,
        "--min-p": SWIFT_MIN_P,
        "--served-model-name": SWIFT_SERVED_ID,
    }


# THE TP2 SIBLING (owner: "2 instances of the deployment tp2 for the R9700s"). The
# pair stages the SAME pack byte-for-byte (SWIFT_TP2_PACK IS SWIFT_PACK — the
# D55a shared-marker idiom), so the TP2's first boot fetches NOTHING; the REAL
# FETCH happens once, at the first boot of whichever lane comes up. ctx 1048576 on
# BOTH (the owner's 1M ruling — this TP2 DIVERGES from the q435-tp2's 262144 and at
# 1M it is TERMINAL: no context_window_fallbacks hop, the litellm chunk's law).
SWIFT_TP2_APP_NAME = "radiance-swift-tp2"
SWIFT_TP2_RELEASE = CLUSTER + "-" + SWIFT_TP2_APP_NAME
SWIFT_TP2_SERVED_ID = "swift-qwen4-35b-radiance-tp2"   # honest-id law: distinct from
#                        # swift-qwen4-35b-radiance — one id advertised by two peers gets
#                        # no route at all (internal/router/peer.go, cf-178 D35 era)
SWIFT_TP2_PACK = SWIFT_PACK                 # (modelPath, repo, 62,602,891,264 B, lfs
#                        # f72cfdae…2100) — read from these bytes; the values quad must
#                        # equal this tuple (the p4 + pack legs bind it). Shared marker:
#                        # the TP2's first boot fetches NOTHING (the q435 pair precedent).
SWIFT_TP2_KV_DTYPE = "i4r"                  # the pair shares the rotated 4-bit trunk class
#                        # (each rank keeps one KV head at ratio 8 — r4d_rows.cpp:998-1009)
SWIFT_TP2_CTX = 1048576                     # the owner's 1M-on-both ruling — NOT the
#                        # q435-tp2's 262144; at 1M the lane is TERMINAL (no fallback hop)
SWIFT_TP2_TP = "2"                          # EQUALS the pod claim (cross-channel law)
SWIFT_TP2_TP_WIRE = "wht6"                  # the TP2 family grammar (one card splits nothing;
#                        # two cards split the wire — the pair precedent)
SWIFT_TP2_CLAIM_COUNT = "2"                 # both R9700 cards: claim-exclusive of every other
#                        # 2/2 claimant, exactly one UP at a time (the pair-exclusivity law)
SWIFT_TP2_NGRAM_PLACEMENT = "disk"          # the BF16 PLE table streams through the bounded
#                        # row cache, shared across ranks, never pod RSS
SWIFT_TP2_PREFIX_CACHE_MIB = "32768"        # [2026-12-14 cf-269 AD-269, dated: the family
#                        # figure 16384 was this lane's tier until the raise — swift-tp2
#                        # ALONE moves (do-not-harmonize, the D38 precedent); the 16 GiB
#                        # host tier could not hold the W-tier working set (723 entries /
#                        # 2892 tokens evicted without a host copy). TP1 keeps 16384.]
SWIFT_TP2_PREFIX_CACHE_TTL = "0"            # the fleet-wide retention era (D26)
SWIFT_TP2_NUM_SPECULATIVE_TOKENS = "3"      # mirror q435-tp2: drafting ON. The native-MTP
#                        # drafter's depth is boot-print-adjudicated (the q435 pair's 0/3 were
#                        # for DFlash2; depth 0 is always safe). Dated risk rider, not an AC.
SWIFT_TP2_MAX_NUM_SEQS = "16"               # mirror q435-tp2 D55 (the concurrent-sessions
#                        # ruling); above the fallback 8, so the byte is commanded and the
#                        # D-16 receipt bar resolves to 16 through it
SWIFT_TP2_TEMP = "1.0"                      # the vendor set, the TP1 sibling's — same model,
SWIFT_TP2_TOP_P = "0.95"                    # same quantized-pack loop experiment already run;
SWIFT_TP2_TOP_K = "20"                      # this lane does not re-run it (the D59 restore).
SWIFT_TP2_MIN_P = "0.0"
SWIFT_TP2_MEMORY_REQUEST = "40Gi"           # mirror q435-tp2 D57 (the raised reservation face)
SWIFT_TP2_MEMORY_LIMIT = "60Gi"             # the raised cgroup ceiling; the BF16 PLE table is
#                        # still NOT an addend (disk placement streams it)
SWIFT_TP2_REPLICAS = 1                      # [2026-12-13 cf-205 D-P44 owner ruling, dated: 0 -> 1 —
#                        # the boot-state switch ("Swift TP2 (feeds the 30 agents)" ruled over the stock
#                        # q435-tp2 lane). R9700 pair exclusivity evicts radiance-long-context in the
#                        # SAME commit, and the cf-255 disk/PVC owner legs ride this boot, so the
#                        # first-boot receipt is owed at the sync that lands the switch. The parked
#                        # wording below is the cf-255 landing record.]
#                        # PARKED (disk deferred — the resting-lane law,
#                        # no boot-now exception this time)
SWIFT_TP2_PEER_FLOOR = 0                    # the ruled trio's default rung (named 1/0/0 —
#                        # mirrors the TP1's 0 by ruling, the q435/-tp2 precedent)
SWIFT_TP2_CATALOG_PRIOS = {"urgent": 1, "default": 0, "low": 0}   # mirrors the TP1's 1 —
#                        # the Swift PAIR shares urgent rung 1 (one model family, the mirror
#                        # precedent); re-ranking the pair is the owner's lever alone
SWIFT_TP2_ROSTER = {"namespace": "default", "ServerSideApply": "false", "chart": "radiance"}
SWIFT_TP2_PEER_URL = f"http://{SWIFT_TP2_RELEASE}.default.svc.cluster.local:8000"   # NO /v1
SWIFT_TP2_PEERS_EVIDENCE = (
    REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence" / "radiance-swift-tp2-peers-expected.yaml"
)


def swift_tp2_profile() -> dict:
    """The eleventh lane's ruled profile, DERIVED from its TP1 sibling's dict by
    EXACTLY the authored deltas the lane carries (the q435_tp2_profile idiom):
    --tp 1->2 with the tp-wire JOINING as the only structurally ADDED leaf (the
    TP2 family grammar), --max-num-seqs 12->16 (the D54/D55 concurrent-sessions
    ruling), --num-speculative-tokens 0->3 (drafting ON), and the served id.
    --max-model-len is NOT a delta: the owner's 1M-on-both ruling puts BOTH pair
    members at 1048576 (this TP2 DIVERGES from the q435-tp2's 262144 sibling, but
    within THIS pair the window is shared). --model is NOT a delta: the pair stages
    the SAME djeddyau pack byte-for-byte (shared marker, zero fetch). The UNAUTHORED
    families stay the pair's shared law: kv i4r on both, disk ngram, tier 16384,
    TTL 0, the sampler four — a shared value is NOT a delta.
    [2026-12-14 cf-269 AD-269, dated: the tier LEFT the shared law — swift-tp2
    alone raised its park tier to 32768 (the eviction-storm raise), so
    --prefix-cache-mib is a MOVED leaf of the pair and joins the spread below;
    the "tier 16384" wording above is the pre-raise record and stays true of
    TP1.]"""
    return {**swift_profile(), "--tp": SWIFT_TP2_TP, "--tp-wire": SWIFT_TP2_TP_WIRE,
            "--max-num-seqs": SWIFT_TP2_MAX_NUM_SEQS,
            "--num-speculative-tokens": SWIFT_TP2_NUM_SPECULATIVE_TOKENS,
            "--prefix-cache-mib": SWIFT_TP2_PREFIX_CACHE_MIB,
            "--served-model-name": SWIFT_TP2_SERVED_ID}

# The KV dtype vocabulary (RESEARCH §4, 2.4.1): accepted for our families and
# refused. The refused set is a BAN list for rendered configs AND chart bytes;
# the accepted set is what the i4r acceptance spec may name.
KV_DTYPES_ACCEPTED = ("bf16", "i8", "i6r", "i4r")          # + "fp8" (E4M3-plugin
#                                      families only — NONE of ours; see refused)
# ASSEMBLED ban tokens (the keyless-env idiom above): a refusal guard that
# spelled its own banned string contiguously would green the C03 AC3 sweep by
# absence of evidence; assembling keeps the ban honest about the scanning code.
FP8_V4_TOKEN = "fp8" + "_v4"
FP8V4_TOKEN = "fp8" + "v4"
K6_V4_TOKEN = "k6" + "_v4"
KV_DTYPES_REFUSED = ("fp8", FP8_V4_TOKEN, K6_V4_TOKEN)
# The sentinel the sourcing legs plant (C02 Tests: "plant a sentinel (e.g.
# bf16)"): accepted by the engine, ruled by NO lane — a render that follows it
# proves the value is SOURCED from the passed-in input, never hardcoded.
KV_SENTINEL = "bf16"

# The roster's releases, in ladder order. `resting` lanes ship replicas 0 and
# are never a default route; `live` lanes are the ones the tables name today.
# [2026-12-03 D29, dated: the owner replicas ruling makes radiance-i4r the
# roster's live default-boot lane — the flag below follows, and the authored
# defaults themselves live in D29_DEFAULT_REPLICAS after NEW_LANE_NAMES.]
LANES = {
    FLASH_TP1_APP_NAME: {
        "release": FLASH_TP1_RELEASE,
        # [2026-12-13 owner ruling D-P41, dated: 262144 -> 524288 — the lane authors
        # RADIANCE_ROPE_SCALING yarn:2 beside the moved LEN (the fleet's SECOND rope
        # byte; the flash-next pack trains at 262144 and the YaRN extension makes the
        # doubled window legal, exactly the long-context lane's shape). TP1+rope is a
        # NEW fleet combination — boot-print-adjudicated, owner leg; the lane stays
        # PARKED. The old figure is the pre-D-P41 era record.]
        "ctx": 524288,
        "served_id": FLASH_TP1_SERVED_ID,
        "memory": FLASH_TP1_MEMORY,
        "claim": FLASH_TP1_CLAIM_COUNT,
        "floor": FLASH_TP1_PEER_FLOOR,
        "prios": FLASH_TP1_CATALOG_PRIOS,
        "roster": FLASH_TP1_ROSTER,
        "peer_url": FLASH_TP1_PEER_URL,
        "evidence": FLASH_TP1_PEERS_EVIDENCE,
        "pack": (MODEL_PATH, PACK_REPO, PACK_BYTES, PACK_LFS_SHA),
        # [2026-12-13 cf-205 D-P44 owner ruling, dated: True -> False — the boot-state switch raises
        # this lane to replicas 1. It takes the fleet's one 110+-class default-boot slot (the law is
        # D29's, only the identity moves off radiance-long-context); the W7900 eviction of
        # radiance-q435 funds the card. This flag and D29_DEFAULT_REPLICAS move together, and the
        # TP1+524k+yarn boot receipt is an owner leg.]
        "resting": False,
    },
    Q27_TP2_APP_NAME: {
        "release": Q27_TP2_RELEASE,
        "ctx": 262144,
        "served_id": Q27_TP2_SERVED_ID,
        "memory": Q27_TP2_MEMORY,
        "claim": Q27_TP2_CLAIM_COUNT,
        "floor": Q27_TP2_PEER_FLOOR,
        "prios": Q27_TP2_CATALOG_PRIOS,
        "roster": Q27_TP2_ROSTER,
        "peer_url": Q27_TP2_PEER_URL,
        "evidence": Q27_TP2_PEERS_EVIDENCE,
        # [2026-12-08 cf-161 D40, dated: this TP2 sibling keeps the RETIRED
        # iq8r-dflash pack — the q27 pack swap moved radiance-q27 to iq8r-v4 but
        # the ruling leaves -tp2/-i4r untouched (a trio move is one later wave).
        # So this lane's pack tuple is the retained dflash set, NOT the q27
        # lane's now-v4 Q27_* pack constants.]
        "pack": (Q27_DFLASH_MODEL_PATH, Q27_DFLASH_PACK_REPO,
                 Q27_DFLASH_PACK_BYTES, Q27_DFLASH_PACK_LFS_SHA),
        "resting": True,
    },
    Q27_I4R_APP_NAME: {
        "release": Q27_I4R_RELEASE,
        "ctx": 262144,
        "served_id": Q27_I4R_SERVED_ID,
        "memory": Q27_I4R_MEMORY,
        "claim": Q27_I4R_CLAIM_COUNT,
        "floor": Q27_I4R_PEER_FLOOR,
        "prios": Q27_I4R_CATALOG_PRIOS,
        "roster": Q27_I4R_ROSTER,
        "peer_url": Q27_I4R_PEER_URL,
        "evidence": Q27_I4R_PEERS_EVIDENCE,
        # pack-shared with its q27-TP2 sibling (D-4 carries): the same
        # RETIRED iq8r-dflash pack on one PVC, marker-skip makes a co-boot a
        # no-download — not a new pack. The q27 lane moved to iq8r-v4 (D40);
        # these two TP2 siblings stay on dflash by ruling.
        "pack": (Q27_DFLASH_MODEL_PATH, Q27_DFLASH_PACK_REPO,
                 Q27_DFLASH_PACK_BYTES, Q27_DFLASH_PACK_LFS_SHA),
        "resting": True,
    },
    I4R_APP_NAME: {
        "release": I4R_RELEASE,
        "served_id": I4R_SERVED_ID,
        "memory": I4R_MEMORY,
        "claim": I4R_CLAIM_COUNT,
        "ctx": I4R_CTX,
        # [2026-12-01 C04 — dated, the flip LANDED]: C03 shipped the INERT
        # floor (no row could select it); this commit carries the 4/0/0 trio
        # AND the hop/evidence flip to the trio's default rung together (the
        # pair law the floor leg executes) — a lane is never free to park its
        # floor at a rung it does not own, and never to keep one it outgrew.
        "floor": I4R_PEER_FLOOR_ROUTED,
        "prios": I4R_CATALOG_PRIOS,
        "roster": I4R_ROSTER,
        "peer_url": I4R_PEER_URL,
        "evidence": I4R_PEERS_EVIDENCE,
        # fn's pack, byte-identical (D12): same PVC, marker-skip makes a
        # co-boot a no-download — not a new pack.
        "pack": I4R_PACK,
        # [2026-12-03 D29, dated]: False — the route flip (D28) moved the
        # fleet-default id onto this lane and the owner ruled its git default
        # 0 -> 1; this lane now BOOTS by default. The fn lane rests instead.
        # [2026-12-05 D35, dated]: True again — the owner moved the default-boot
        # lane to radiance-long-context; this lane RESTS (replicas 0), its ruled
        # shape (ram ngram, 120Gi, seqs 4) intact for a manual scale-up.
        # [2026-12-06 cf-161 D37, dated: the seqs digit in that shape is 3
        # since the cap step; the rest of the shape stands unchanged.]
        "resting": True,
    },
    LONGCTX_APP_NAME: {
        "release": LONGCTX_RELEASE,
        "served_id": LONGCTX_SERVED_ID,
        "memory": LONGCTX_MEMORY,
        "claim": LONGCTX_CLAIM_COUNT,
        # The family's FIRST ctx divergence (D18/D47): the lane ships the
        # doubled window; every other landed row stays at the trained figure.
        "ctx": LONGCTX_CTX,
        "floor": LONGCTX_PEER_FLOOR,
        "prios": LONGCTX_CATALOG_PRIOS,
        "roster": LONGCTX_ROSTER,
        "peer_url": LONGCTX_PEER_URL,
        "evidence": LONGCTX_PEERS_EVIDENCE,
        # fn's pack, byte-identical (D12): one served file on the PVC; the
        # marker-skip makes a co-boot a no-download — not a new pack.
        "pack": LONGCTX_PACK,
        # [2026-12-05 D35, dated]: False — the D29 default-boot identity moved
        # to this lane (replicas 0 -> 1); the D35 generic-route home.
        # [2026-12-13 cf-205 D-P44 owner ruling, dated: False -> True — the boot-state switch evicts
        # this lane so radiance-swift-tp2 can claim the R9700 pair (claim-exclusivity: one 2/2 lane
        # UP). The lane's shape rests intact and the D35 generic-route home keeps its ROUTER rows over
        # a DOWN pod — the owner-accepted loud resting-lane shape until the pools alternate back.]
        "resting": True,
    },
    Q435_APP_NAME: {
        "release": Q435_RELEASE,
        "ctx": Q435_CTX,
        "served_id": Q435_SERVED_ID,
        "memory": Q435_MEMORY_LIMIT,        # the ceiling face (a SPLIT pair; the request
        #                        # face is Q435_MEMORY_REQUEST, riding Q9_PAIR_TABLE — per-side
        #                        # legs derive, never this scalar on the request face)
        "claim": Q435_CLAIM_COUNT,
        "floor": Q435_PEER_FLOOR,
        "prios": Q435_CATALOG_PRIOS,
        "roster": Q435_ROSTER,
        "peer_url": Q435_PEER_URL,
        "evidence": Q435_PEERS_EVIDENCE,
        "pack": Q435_PACK,                   # a NEW pack no sibling shares — a REAL fetch
        # [2026-12-10 cf-161 D55a owner ruling, dated: the tp2 sibling now carries
        # THIS pack byte-for-byte (the amendment reverted its quad), so the marker
        # is shared — the REAL FETCH stays q435's own first-boot fact and tp2's
        # first boot fetches nothing. The lane's own bytes are untouched.]
        # [2026-12-08 cf-161 D46 owner ruling, dated]: False — the lane boots by
        # default again at replicas 1 ("set the scale for q435 to 1"). The boot byte
        # that makes it survivable is the hyper-connection passthrough env
        # (Q435_HC_WRITE_READ), not a change in posture: the sync brings the pod up,
        # so this flag and D29_DEFAULT_REPLICAS move together, as every boot-state
        # move does.
        # [2026-12-08 cf-161 D42, dated]: True — the park. The D40 owner boot-now
        # ruling (below, kept as the record) landed this lane at replicas 1 from
        # its LANDING COMMIT, the fleet's first commit to carry 1 by rule; the boot
        # print that ruling asked for refused the card — the loaded kernel
        # libraries have no gfx1100 row for this model's trunk op forms — so the
        # exception closed itself and the lane rests like its seven siblings. Its
        # w7900 pool alternation with radiance-q27 and radiance-flash-tp1 is
        # unchanged law: whichever of the three goes UP, the other two rest.
        # [2026-12-13 cf-205 D-P44 owner ruling, dated: False -> True — the boot-state switch evicts
        # this lane from the W7900 card: radiance-flash-tp1 takes the single-card slot in the commit
        # that boots it. Nothing else about the lane moves; its raw trio and the fleet-default ids
        # answer the loud resting-lane shape, and the q435 hop goes endpointless (502-loud).]
        "resting": True,
    },
    # [2026-12-10 cf-161 D55 owner rulings, dated: the NINTH lane, the TP2 sibling
    # of q435 on the R9700 pair, PARKED AT LANDING at replicas 0 by the ruling
    # ("that scale=0") — the resting-lane law with no exception this time, so it
    # joins resting TRUE and the shape leg reads it with no small-class boot.]
    Q435_TP2_APP_NAME: {
        "release": Q435_TP2_RELEASE,
        "ctx": Q435_TP2_CTX,             # [2026-12-13 D-P39, dated: now the NATIVE 1M serve
        #                        # face — the pair geometry priced the D55 family figure, the
        #                        # owner reconfigured the lane to its trained window (catalog
        #                        # trio stays at Q435_TP2_CATALOG_CTX per D-P43)
        "served_id": Q435_TP2_SERVED_ID,
        "memory": Q435_TP2_MEMORY_LIMIT,  # the ceiling face (a SPLIT pair; the request
        #                        # face is Q435_TP2_MEMORY_REQUEST, riding Q9_PAIR_TABLE —
        #                        # per-side legs derive, never this scalar on the request face)
        "claim": Q435_TP2_CLAIM_COUNT,    # 2 of the 2-unit r9700 pool: claim-exclusive
        #                        # of every other 2/2 claimant, exactly one UP at a time
        "floor": Q435_TP2_PEER_FLOOR,
        "prios": Q435_TP2_CATALOG_PRIOS,  # the ruled MIRROR trio 2/0/0 (urgent mirrors the
        #                        # TP1 sibling by ruling — the owner's re-ranking lever stands)
        "roster": Q435_TP2_ROSTER,
        "peer_url": Q435_TP2_PEER_URL,
        "evidence": Q435_TP2_PEERS_EVIDENCE,
        "pack": Q435_TP2_PACK,            # D55a: the q435 pack shared byte-for-byte —
        # (shared marker, first boot fetches NOTHING; the D55 "REAL FETCH" quad this
        # row first carried was superseded the same day — see the block header)
        "resting": True,
    },
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # lanes — the STOCK Swift Qwen4-35B-A3B IQ4R PAIR (radiance-swift TP1 W7900 +
    # radiance-swift-tp2 TP2 R9700). BOTH PARK at replicas 0 (disk deferred — boot +
    # PVC expansion are post-review owner legs), so both join resting TRUE and the
    # fleet census reads ELEVEN lanes with exactly TWO default boots (long-context +
    # q435) — the one-110+-class-boot law is untouched (both Swift lanes are small-class).]
    SWIFT_APP_NAME: {
        "release": SWIFT_RELEASE,
        "ctx": SWIFT_CTX,
        "served_id": SWIFT_SERVED_ID,
        "memory": SWIFT_MEMORY_LIMIT,       # the ceiling face (a SPLIT pair; the request
        #                        # face is SWIFT_MEMORY_REQUEST, riding Q9_PAIR_TABLE — per-side
        #                        # legs derive, never this scalar on the request face)
        "claim": SWIFT_CLAIM_COUNT,
        "floor": SWIFT_PEER_FLOOR,
        "prios": SWIFT_CATALOG_PRIOS,
        "roster": SWIFT_ROSTER,
        "peer_url": SWIFT_PEER_URL,
        "evidence": SWIFT_PEERS_EVIDENCE,
        "pack": SWIFT_PACK,                 # the djeddyau IQ4R pack — a REAL fetch on the
        #                        # first boot of whichever pair member comes up (the pair
        #                        # stages it once; the TP2 sibling's marker is shared)
        "resting": True,
    },
    SWIFT_TP2_APP_NAME: {
        "release": SWIFT_TP2_RELEASE,
        "ctx": SWIFT_TP2_CTX,             # the owner's 1M-on-both ruling — NOT the
        #                        # q435-tp2's 262144; at 1M the lane is TERMINAL (no
        #                        # context_window_fallbacks hop — the litellm chunk's law)
        "served_id": SWIFT_TP2_SERVED_ID,
        "memory": SWIFT_TP2_MEMORY_LIMIT,  # the ceiling face (a SPLIT pair; the request
        #                        # face is SWIFT_TP2_MEMORY_REQUEST, riding Q9_PAIR_TABLE)
        "claim": SWIFT_TP2_CLAIM_COUNT,    # 2 of the 2-unit r9700 pool: claim-exclusive
        #                        # of every other 2/2 claimant, exactly one UP at a time
        "floor": SWIFT_TP2_PEER_FLOOR,
        "prios": SWIFT_TP2_CATALOG_PRIOS,  # the ruled MIRROR trio 1/0/0 (urgent mirrors the
        #                        # TP1 sibling by ruling — the owner's re-ranking lever stands)
        "roster": SWIFT_TP2_ROSTER,
        "peer_url": SWIFT_TP2_PEER_URL,
        "evidence": SWIFT_TP2_PEERS_EVIDENCE,
        "pack": SWIFT_TP2_PACK,            # cf-255: the TP1 sibling's pack shared byte-for-byte
        # (shared marker, first boot fetches NOTHING — the q435 pair precedent)
        # [2026-12-13 cf-205 D-P44 owner ruling, dated: True -> False — the boot-state switch boots
        # this lane ("Swift TP2 (feeds the 30 agents)"), the fleet's one small-class default boot now
        # that radiance-q435 rests. R9700 pair exclusivity evicts radiance-long-context in the same
        # commit; the cf-255 disk/PVC legs ride this boot and its 1M tight-KV receipt is an owner leg.]
        "resting": False,
    },
}
NEW_LANE_NAMES = tuple(LANES)

# [2026-12-03 D29, dated — the SINGLE source for each lane's AUTHORED default
# replicas (DECISIONS D29)]: the D28 route flip makes the fleet-default public
# id qwen3.8-flash-next-radiance serve from the i4r lane, so the git defaults
# encode that reality — radiance-i4r boots (0 -> 1), the fn lane rests (1 -> 0,
# the endpointless svc's honest state: the flip's 502-receipt class can never
# recur as a ghost-boot expectation). The other five lanes are UNCHANGED at 0.
# The scheduling note rides the ruling: the default shape boots exactly ONE
# 110-class lane, consistent with the D27 schedule-block law. Consumers: the
# c03 invariance leg's replicas arm (the C03 fixtures keep their pre-move
# bytes — capture law, the D27 memory precedent — so ruled-table equality
# replaces fixture equality for the replicas KEY alone), the resting/boot legs
# in test_resting_lanes, and the shape leg there pinning the one-boot law.
# [2026-12-05 D35, dated: the boot-lane IDENTITY moved (i4r 1 -> 0, long-context
# 0 -> 1, owner ruling after the real-workload days); the exactly-ONE-110+-
# class-boot law this dict encodes is UNCHANGED — fn 0 and the five zeros stand,
# the booted slot just names a different lane. D29's own wording above is era.]
# [2026-12-13 cf-205 D-P44 owner ruling, dated — THE BOOT-STATE SWITCH. The dict's TWO booted rows
# are now radiance-flash-tp1 (the one 110+-class boot — the identity moves off radiance-long-context,
# D29's exactly-one-110+-class law itself unchanged) and radiance-swift-tp2 (the one small-class boot
# — the identity moves off radiance-q435, the D46-era pin). Pool exclusivity forces the evictions in
# the SAME commit that boots the new pair — radiance-q435 1 -> 0 frees the W7900 single card,
# radiance-long-context 1 -> 0 frees the R9700 pair — or the new pods Pend forever. The owner was
# shown and accepted the consequence: the chain's 524k hop and its 1M terminal keep their ROUTER rows
# over DOWN pods, and so do the q435 raw trio and the fleet-default ids — the loud resting-lane shape
# until the pools alternate back. Schedule face: 110 + 40 + 22.60 = 172.60 <= 172.65 allocatable, the
# D27/D36 co-tenant term included, so the pair fits undrained. Both first-boot shapes
# (flash-tp1 TP1+524k+yarn, swift-tp2 1M tight-KV) are owner receipts, loud 502 until UP.]
D29_DEFAULT_REPLICAS = {
    "radiance": 0,               # the fn lane — rests by default since D29
    Q27_APP_NAME: 0,
    FLASH_TP1_APP_NAME: 1,       # [2026-12-13 cf-205 D-P44, dated: 0 -> 1 — the switch's 110+-class
                                 # boot; TP1 + 524288 via yarn:2 is a first boot of an adjudicated
                                 # shape, so the receipt is an owner leg at the sync that lands it]
    Q27_TP2_APP_NAME: 0,
    Q27_I4R_APP_NAME: 0,
    I4R_APP_NAME: 0,             # [2026-12-05 D35]: 1 -> 0 — the lane RESTS;
                                 # ram ngram, the 120Gi pair and the authored
                                 # seqs 4 stay intact as its boot shape
                                 # [2026-12-06 cf-161 D37: the authored seqs
                                 # digit above is 3 since the cap step]
    LONGCTX_APP_NAME: 0,         # [2026-12-13 cf-205 D-P44, dated: 1 -> 0 — evicted by R9700 pair
                                 # exclusivity so radiance-swift-tp2 can boot; the lane's shape and
                                 # its D35 generic-route ROUTER rows stand over a DOWN pod]
                                 # [2026-12-05 D35]: 0 -> 1 — the default-boot
                                 # lane identity MOVED here (the D29 law itself
                                 # is PRESERVED: exactly ONE 110+-class lane
                                 # boots by default; the five-zero shape holds)
    Q435_APP_NAME: 0,            # [2026-12-13 cf-205 D-P44, dated: 1 -> 0 — evicted from the W7900
                                 # single card by the switch's flash-tp1 boot. The D46 rider below is
                                 # the era record of "the dict now holds TWO booted rows": the TWO are
                                 # now flash-tp1 (110+-class) and swift-tp2 (small-class).]
                                 # [2026-12-08 cf-161 D46 owner ruling, dated]: 0 -> 1 — the scale
                                 # ruling "set the scale for q435 to 1". The park below is the record
                                 # of the refusal that caused it, and that refusal (no gfx1100 kernel
                                 # for the trunk op forms) closed at the 2.7.0 bump; what stopped the
                                 # lane after the bump was the fused hyper-connection pin at LOAD, and
                                 # the lane now authors the byte that runs that pair unfused
                                 # (Q435_HC_WRITE_READ). The live release is already hand-scaled to 1
                                 # and the Application has no automated syncPolicy, so this row is what
                                 # removes the OutOfSync trap: the lane boots BY SYNC and the owner owes
                                 # no scale act. The dict now holds TWO booted rows — the 110+-class
                                 # depth lane and this small-class one — which is the shape the
                                 # schedule law funds (120 + 24 + 22.60 = 166.60 of 172.65).
                                 # [2026-12-08 cf-161 D42, dated]: 1 -> 0 — the PARK by owner
                                 # ruling, after the boot receipt (the loaded kernel libraries have no
                                 # gfx1100 row for this model's trunk op forms; RESEARCH ROUND 9). The
                                 # dict is back to its pre-D40 shape: exactly ONE booted row, and it is
                                 # the 110+-class one. [2026-12-08 cf-161 D40, dated — the row as it
                                 # landed: the BOOT-NOW ruling put replicas 1 in the first sync, the
                                 # fleet's one dated exception to the resting-lane law and its first
                                 # LANDING COMMIT to carry 1 by ruling. That exception is what the
                                 # shape leg's small-class arm reads; with the park it derives to the
                                 # empty set, and the arm still refuses any new small-class boot.]
    Q435_TP2_APP_NAME: 0,          # [2026-12-10 cf-161 D55 owner ruling, dated]: the ninth
                                 # lane PARKS AT LANDING — "that scale=0" — the first lane whose
                                 # landing commit carries no boot-now exception at all, so the
                                 # dict stays at exactly ONE booted row (the 110+-class depth
                                 # lane) and the D27 schedule-block law is untouched.
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # rows — the Swift PAIR both PARK at landing (disk deferred: boot + PVC expansion
    # are post-review owner legs). Both rest at 0, so the dict stays at exactly ONE
    # 110+-class booted row and the D27 schedule-block law is untouched (both Swift
    # lanes are small-class).]
    SWIFT_APP_NAME: 0,
    SWIFT_TP2_APP_NAME: 1,       # [2026-12-13 cf-205 D-P44, dated: 0 -> 1 — the switch's small-class
                                 # boot ("Swift TP2 (feeds the 30 agents)"), ruling it over the stock
                                 # q435-tp2 lane. The cf-255 disk/PVC owner legs ride this boot and
                                 # its 1M tight-KV receipt is owed at the sync that lands it]
}

# The AUTHORED kv input per lane (owner 2026-11-30): every lane passes its
# value like its model path — the four existing lanes i8 (Q2 current-KV), the
# fifth i4r (smaller-KV). There is no shipped default to consult; a lane
# missing this entry trips the FORM's :? guard at boot.
LANE_KV_AUTHORED = {
    "radiance": "i8",
    Q27_APP_NAME: "i8",
    FLASH_TP1_APP_NAME: "i8",
    Q27_TP2_APP_NAME: "i8",
    Q27_I4R_APP_NAME: Q27_I4R_KV_DTYPE,
    I4R_APP_NAME: I4R_KV_DTYPE,
    LONGCTX_APP_NAME: LONGCTX_KV_DTYPE,
    Q435_APP_NAME: Q435_KV_DTYPE,   # [2026-12-08 cf-161 D40: the eighth lane authors i8]
    # [2026-12-10 cf-161 D55, dated: the ninth lane — the q435 TP2 sibling — authors
    # the same rotated 4-bit trunk class (the owner's "r9700 set at i4"; the rows
    # resolve at both ranks because each rank keeps one KV head at ratio 8).]
    Q435_TP2_APP_NAME: Q435_TP2_KV_DTYPE,
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # lanes — the Swift PAIR both author i4r (the owner's 1M-on-both ruling keeps the
    # fleet ladder's KV rung; the pair shares the rotated 4-bit trunk class).]
    SWIFT_APP_NAME: SWIFT_KV_DTYPE,
    SWIFT_TP2_APP_NAME: SWIFT_TP2_KV_DTYPE,
}
ALL_LANE_NAMES = ("radiance", Q27_APP_NAME) + NEW_LANE_NAMES
assert set(LANE_KV_AUTHORED) == set(ALL_LANE_NAMES), (
    "cf-161: the per-lane kv authority map and the lane roster diverged — "
    "every lane authors its kv input, no lane may be missing from this map"
)

# The PER-LANE GPU POOL authority (cf-161 C04, Q5/Q6 rulings 2026-11-30; the
# TP2 tuple grew to FOUR at rework-round C03 (radiance-i4r) and to FIVE at
# C04 (radiance-long-context)): the two TP1 lanes repoint onto the single-card
# W7900 pool; the TP2 lanes stay on the two-card R9700 pool. This map is the ONE place the lane->pool
# pairing is spelled; every claim leg reads it (a lane's authored claim that
# disagrees with its map entry reddens — both directions: a TP1 left on
# r9700, a TP2 drifted onto w7900). The card arithmetic the map encodes:
# TP2 claim 2 of the 2-card r9700 pool (at most one TP2 UP), TP1 claim 1 of
# the 1-card w7900 pool (at most one TP1 UP), and both TP1s off r9700 free
# the two R9700 cards for the TP2 tier — the arithmetic C04's NOTES/roster
# co-move states.
# [2026-12-08 cf-161 D40, dated: q435 JOINS TP1_LANE_NAMES — a single-card
# W7900 TP1 lane (claim 1, RADIANCE_TP 1). Every per-TP1 leg now reads it: the
# M-bar loop, the kv-as-given loop (it authors i8), and the host-premise loop
# (its block names the W7900 pool token + the 48 GB card figure). The boot-now
# ruling then made q435 the ONE TP1 lane shipped at replicas 1 (the q27/resting
# TP1 lanes stayed 0), so the "no W7900 lane marked up" leg named it as the dated
# exception rather than a drift.]
# [2026-12-08 cf-161 D42, dated: the park closes that exception — all three TP1
# lanes now ship at 0, so the "no W7900 lane marked up" leg admits no exception at
# all. Its membership is unchanged: the lane keeps its W7900 claim, its TP1
# geometry and its routed id while it rests.]
TP1_LANE_NAMES = (Q27_APP_NAME, FLASH_TP1_APP_NAME, Q435_APP_NAME, SWIFT_APP_NAME)
# [2026-12-12 cf-255 owner batched-round answers, dated: the Swift TP1 sibling joins
# the W7900 alternation — FOUR claimants on the one-card pool now (q27, flash-tp1,
# q435, swift), at most one UP at 1 of 1. The TP2 tuple below grows to SEVEN.]
# [2026-12-10 cf-161 D55, dated: the q435 TP2 sibling joins — SIX TP2 lanes now,
# all six 2/2 claimants on the r9700 pair; the at-most-one-2/2-up arithmetic runs
# on the CLAIM, so the pool's exclusivity list grew by exactly one name (the
# values hop-comment and the roster pair-law sentence name the same five
# siblings + this lane).]
TP2_LANE_NAMES = ("radiance", Q27_TP2_APP_NAME, Q27_I4R_APP_NAME, I4R_APP_NAME,
                  LONGCTX_APP_NAME, Q435_TP2_APP_NAME, SWIFT_TP2_APP_NAME)
LANE_POOL_CLAIM = {
    **{lane: W7900_CLAIM for lane in TP1_LANE_NAMES},
    **{lane: GPU_CLAIM for lane in TP2_LANE_NAMES},
}
assert set(LANE_POOL_CLAIM) == set(ALL_LANE_NAMES), (
    "cf-161 C04: the per-lane pool authority map and the lane roster diverged — "
    "every lane rides exactly one pool in this map"
)

# The PER-LANE served-context authority (cf-161 C01 AC6): the figure each
# lane's receipt, near-full ask and catalog/served leg resolve against — a
# per-lane map, never a fleet constant (a different-context lane is a ROW
# here, not a new law). The future long-context lane joins with its own
# figure in its own wave, co-moving with its values block, its LANES spec
# (the ctx key) and the receipt gate's LANE_CONTEXT table.
LANE_CONTEXT = {
    "radiance": 262144,
    Q27_APP_NAME: 262144,
    # [2026-12-13 owner ruling D-P41, dated: the flash-TP1 row moves 262144 -> 524288 —
    # the lane authors yarn:2 (the fleet's SECOND rope byte) and serves the doubled
    # window; the spec row above carries the full ruling. PARKED lane, boot owner leg.]
    FLASH_TP1_APP_NAME: 524288,
    Q27_TP2_APP_NAME: 262144,
    Q27_I4R_APP_NAME: 262144,
    I4R_APP_NAME: 262144,
    # The first fleet divergence (D18: the depth lane's doubled window; the
    # anti-drift cross-pin below and the receipt block row carry the figure).
    LONGCTX_APP_NAME: LONGCTX_CTX,
    # [2026-12-08 cf-161 D40, dated: the SECOND ctx divergence — the eighth
    # lane's native 1M window (qwen4 is trained at 1048576, no rope override).
    # A different-context lane is a ROW here, not a new law.]
    Q435_APP_NAME: Q435_CTX,
    # [2026-12-10 cf-161 D55, dated: the ninth lane takes the FAMILY figure, not
    # a divergence row — the same qwen4 model served at world 2 prices the window
    # by pair geometry (~0.63 GiB/rank paged KV at 262144), which is how the same
    # model sits at 1048576 on its TP1 sibling and 262144 here without either
    # move being drift.] [2026-12-13 owner ruling D-P39, dated: the SERVED face moves
    # to the native 1M — this row follows Q435_TP2_CTX (now 1048576); the divergence
    # this row states is SERVE-side, the raw catalog trio keeps the family figure
    # (Q435_TP2_CATALOG_CTX, D-P43). The D55 recitation above is era record.]
    Q435_TP2_APP_NAME: Q435_TP2_CTX,
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # rows — the Swift PAIR both serve the owner's 1M window (1048576 on BOTH; the
    # TP2 DIVERGES from the q435-tp2's 262144 family figure and at 1M it is TERMINAL,
    # no context_window_fallbacks hop). A different-context lane is a ROW here, not a
    # new law — these two rows are the pair's shared native window.]
    SWIFT_APP_NAME: SWIFT_CTX,
    SWIFT_TP2_APP_NAME: SWIFT_TP2_CTX,
}
# [cf-161 C01-minor2]: the registry's per-spec ctx and the LANE_CONTEXT row
# are one fact stated twice — they must agree wherever both surfaces carry a
# lane (C03-minor2 cross-pin; a new lane lands both or neither).
for _ln, _spec in LANES.items():
    if _ln in LANE_CONTEXT:
        assert _spec["ctx"] == LANE_CONTEXT[_ln], (
            f"cf-161: LANES[{_ln!r}][\"ctx\"] = {_spec['ctx']} disagrees with "
            f"LANE_CONTEXT[{_ln!r}] = {LANE_CONTEXT[_ln]} — one fact, two sites, drift forbidden"
        )
assert set(LANE_CONTEXT) == set(ALL_LANE_NAMES), (
    "cf-161 C01: the per-lane context authority and the lane roster diverged — "
    "every lane carries its own ctx row in this map"
)


def lane_context(lane: str) -> int:
    """The lane's ruled served-context. The KeyError NAMES the map on purpose:
    a lane missing from LANE_CONTEXT is a co-move miss in that lane's own
    wave, and silently falling back to a fleet figure would re-create the
    uniformity C01 AC6 removes — the tooth IS the KeyError."""
    if lane not in LANE_CONTEXT:
        raise KeyError(
            f"lane_context: {lane!r} is not in radiance_testlib.LANE_CONTEXT — "
            "the lane joins that map in the same wave as its values block; "
            "there is no fleet fallback figure"
        )
    return LANE_CONTEXT[lane]


def lane(name: str) -> dict:
    spec = LANES.get(name)
    assert spec is not None, f"no C05 lane spec named {name!r} (known: {sorted(LANES)})"
    return spec


def lane_block(name: str) -> dict | None:
    """The top-level <lane>: block of the gpu service values (cf-160 C02), or
    None while
    C03-dev has not landed it — a designed red naming C03 (cf-161's rebased
    fifth lane), never a skip."""
    if not SERVICE_VALUES.is_file():
        return None
    return yaml.safe_load(SERVICE_VALUES.read_text()).get(name)


def _env_entries(node):
    """Every {name, value} env entry anywhere under a parsed node — the lane's
    env rides app-template controllers/containers paths that move, so the walk
    is generic (the same shape receipt_gate uses for its M bar)."""
    if isinstance(node, dict):
        for key, val in node.items():
            if key == "env" and isinstance(val, list):
                for entry in val:
                    if isinstance(entry, dict):
                        yield entry
            else:
                yield from _env_entries(val)
    elif isinstance(node, list):
        for item in node:
            yield from _env_entries(item)


def lane_authored_env_names(name: str) -> set[str]:
    """The env token names this lane's parsed block ACTUALLY AUTHORS.
    [2026-12-08 cf-161 D40, dated: the reason this exists as a helper is the
    eighth lane — its ABSENCES paragraph names tokens it does not set (no rope,
    no seqs, no placement), so a block-text substring read reports an absent env
    as authored. Authorship is an env entry in the parsed document; naming an
    absence in prose is not. Any "does this lane set X?" question goes through
    here so the eighth lane's prose never fakes authorship again.]"""
    block = lane_block(name)
    if block is None:
        return set()
    return {e.get("name") for e in _env_entries(block) if e.get("name")}


def lane_region_text(name: str) -> str:
    """Raw text (comments included) of one lane's top-level subtree — the
    comment-carried laws (skip paragraph, 502-idle sentence, switch discipline)
    are only visible here."""
    lines = SERVICE_VALUES.read_text().splitlines()
    start = next((i for i, ln in enumerate(lines) if re.match(r"^" + re.escape(name) + r":", ln)), None)
    assert start is not None, (
        f"cf-160 C02: services/gpu/prod/values.yaml carries no top-level {name}: block — the relocated "
        "lane has not landed (comment legs are designed-red until it does)"
    )
    top = start
    while top > 0:
        prev = lines[top - 1]
        if prev.strip() == "" or prev.lstrip().startswith("#"):
            top -= 1
            continue
        break
    end = next((i for i in range(start + 1, len(lines)) if re.match(r"^[^ \t#]", lines[i])), len(lines))
    return "\n".join(lines[top:end])


@functools.lru_cache(maxsize=None)
def _render_lane_cache(name: str) -> tuple:
    block = lane_block(name)
    assert isinstance(block, dict), (
        f"C03: no {name}: subtree to render — the lane is designed-red until its owning "
        "chunk lands it (cf-161's fifth lane is C03; the four-lane roster landed with cf-160 C02)"
    )
    with tempfile.TemporaryDirectory(prefix=f"radiance-lane-{name}-") as tmp:
        vals = Path(tmp) / "vals.yaml"
        with vals.open("w") as fh:
            yaml.safe_dump(block, fh)
        out = subprocess.run(
            ["helm", "template", lane(name)["release"], str(CHART_DIR),
             "-f", str(vals), "--set", "domain=spencerslab.com",
             "--set", f"clusterName={lane(name).get('cluster', CLUSTER)}"],
            capture_output=True, text=True, timeout=300,
        )
        if out.returncode != 0:
            raise AssertionError(
                f"C05: helm template failed for the {name} lane ({lane(name)['release']}):\n{out.stderr}"
            )
        return tuple(d for d in yaml.safe_load_all(out.stdout) if d), out.stdout


def render_lane(name: str):
    """(docs, raw stdout) for one resting lane's release render."""
    ok, reason = helm_ready()
    assert ok, reason
    return _render_lane_cache(name)


def lane_peers_evidence_from(path, name: str) -> dict:
    """Path-based twin of lane_peers_evidence: the C03/C04 floor legs must be
    able to read a NOT-yet-registered lane's evidence (the D13 files are
    test-authored before the lane lands), with the same self-validations."""
    assert path.is_file(), (
        f"peer evidence: {path} missing — the resting lanes' peer evidence is "
        "test-session-authored (the D13 per-key single source dev conforms to)"
    )
    data = yaml.safe_load(path.read_text())
    assert isinstance(data, dict) and isinstance(data.get(name), dict), f"{path.name} must carry a {name}: mapping"
    ev = data[name]
    states = ev.get("models_states")
    assert isinstance(states, list) and states, f"{name} evidence needs models_states (the wave law)"
    final = ev.get("models_allowed")
    assert isinstance(final, list) and final and states[-1] == final, \
        f"{name} evidence: last models_states must equal models_allowed"
    return ev


def lane_peers_evidence(name: str) -> dict:
    """Load + self-validate a resting lane's peer evidence (the q27 loader's laws,
    the D13 per-key scope: each lane owns one file, siblings stay untouched)."""
    path = lane(name)["evidence"]
    assert path.is_file(), (
        f"C05: {path} missing — the resting lanes' peer evidence is test-session-authored "
        "(the D13 per-key single source dev conforms to)"
    )
    data = yaml.safe_load(path.read_text())
    assert isinstance(data, dict) and isinstance(data.get(name), dict), f"{path.name} must carry a {name}: mapping"
    ev = data[name]
    states = ev.get("models_states")
    assert isinstance(states, list) and states, f"{name} evidence needs models_states (the wave law)"
    final = ev.get("models_allowed")
    assert isinstance(final, list) and final and states[-1] == final, \
        f"{name} evidence: last models_states must equal models_allowed"
    for i, ids in enumerate(states):
        assert isinstance(ids, list) and ids and len(set(ids)) == len(ids), \
            f"{name} models_states[{i}] must be a non-empty duplicate-free list"
    return ev


# --- 2026-11-feat-radiance-multi-instance C03 round 2 (D35) ------------------
# D35 rules the chart owns the generic init-script FORM (a configMap carrier,
# consumed by the init container) and the lane blocks supply PACK/LFS_SHA/URL/
# MARKER as DATA — app-template 5.0.1 renders container command/args via plain
# toYaml (no tpl), so a chart-side script cannot ride values. These helpers
# read the carrier WITHOUT pinning dev's naming choices: the script is found by
# its content, the scalars' block home is dev's choice, and each lane's facts
# are asserted against that lane's constants only (D35's cross-lane drift law).


def configmap_docs(docs) -> list:
    return [d for d in docs if d.get("kind") == "ConfigMap"]


def init_script_from_render(docs):
    """(configmap_name, data_key, script_text) of the fetch-script ConfigMap in
    one release render, or None while the D35 carrier has not landed (the legs
    name C03 — a designed red, never a skip). Content-identified: a data value
    carrying a hash-applet line AND the $PACK gate variable — the generic FORM,
    whatever dev names it. Two hits are themselves a red: one shell, one script
    FORM (the fork class gotcha 11 names)."""
    hits = []
    for d in configmap_docs(docs):
        for k, v in (d.get("data") or {}).items():
            if isinstance(v, str) and HASH_APPLET_RE.search(v) and "$PACK" in v:
                hits.append((d["metadata"]["name"], k, v))
    assert len(hits) <= 1, (
        f"C03/D35: {len(hits)} ConfigMap entries look like fetch scripts {[(n, k) for n, k, _ in hits]} — "
        "the shell ships exactly ONE generic script FORM; per-lane script copies are "
        "the class D35 closed"
    )
    return hits[0] if hits else None


def fetch_script_and_init(docs) -> tuple:
    """(init_container, script_text) — the D35 parse anchor pair, refusing to
    go vacuous when the shape moves (the C11 law carried onto the carrier):
    (a) the chart-owned script ConfigMap renders; (b) the init command is an
    INVOCATION, not a body — no multi-line token, and it names the script's
    data key. Red until round 2 lands the carrier; the interim shape (script
    literal in the block command) fails (a) loudly."""
    init = fetch_init(deployment(docs))
    hit = init_script_from_render(docs)
    assert hit is not None, (
        "C03/D35: no chart-owned fetch-script ConfigMap in this render — the generic script FORM "
        "has not landed (the interim shape carries the script inside the lane block's command, "
        "which D35 rules out; designed-red naming C03 round 2)"
    )
    _name, key, script = hit
    command = init.get("command") or []
    assert command and all(isinstance(t, str) for t in command), (
        f"C03/D35: init command renders {command!r} — the exec-form invocation of the mounted script "
        "must be a non-empty string list (loud fail at start, never a sleeping container)"
    )
    assert not any("\n" in t for t in command), (
        "C03/D35: the init command still embeds a multi-line script body — under D35 the command "
        "invokes the mounted script and carries no bytes of the FORM (this is the budget's "
        "command path)"
    )
    assert any(key in t for t in command), (
        f"C03/D35: init command {[str(t) for t in command]} never references the script key {key!r} — "
        "the mounted ConfigMap would be decoration; the init must exec the mounted file"
    )
    return init, script


def chart_carrier_text() -> str:
    """All chart-owned text — values.yaml plus every templates/ file. After
    D35 this is where the script FORM must live and where lane pack literals
    must NEVER appear."""
    parts = [(CHART_DIR / "values.yaml").read_text()]
    parts += [p.read_text() for p in sorted((CHART_DIR / "templates").glob("*")) if p.is_file()]
    return "\n".join(parts)


def lane_pack_literals(lane: str) -> tuple:
    """One lane's pack identity: (lfs sha, model path, url). The drift-guard
    legs read ONE lane's tuple per arm — a lane is never validated against the
    sibling's values (D35: scalar sets asserted independently); the sibling's
    tuple enters only the negative arm."""
    if lane == "radiance":
        return (PACK_LFS_SHA, MODEL_PATH, PACK_URL)
    if lane == Q27_APP_NAME:
        return (Q27_PACK_LFS_SHA, Q27_MODEL_PATH, Q27_PACK_URL)
    raise AssertionError(f"no live-lane pack literals for {lane!r} (known: radiance, {Q27_APP_NAME})")


# --- 2026-11-feat-radiance-multi-instance C03 round 3 (owner ruling D43) --------
# D43 extends D35's carrier class to the SERVE side: the CHART owns the serve-argv
# FORM (a compose wrapper shipped as a second ConfigMap script beside fetch.sh —
# proposed key "serve.sh") and the lane blocks supply the specifics as container
# ENV. The ruling's leverage is templating: app-template renders env through tpl,
# args never (the exact reason per-block args went stale on the pool rename).
# The rendered serve container therefore carries NO literal argv, and the only
# proof that the composed vector equals the ruled profile is a RUNTIME one —
# execute the carrier bytes against the lane's rendered env in a sandbox POSIX
# shell and diff the vector the engine receives.
#
# Image receipts: the 1.x wave pinned the busybox-based rootfs + BARE-name
# ENTRYPOINT ["radiance"] from the registry config blob and layer listing at
# digest 6fb0e99b… [cf-161 re-stamp, dated: those layer receipts age with the
# pin]. For 2.4.1 the bare-name law is sourced (RESEARCH §2 [15]: "the image
# ENTRYPOINT is radiance, reading --config"; rad-yaml ships on PATH beside it);
# the 2.4.1 rootfs shell family is NOT re-captured in this session — the
# sandbox law stays deliberately POSIX-class (busybox ash when present, dash
# otherwise, bash NEVER), which is stricter than the pod under every plausible
# rootfs, and the first boot at Deployment re-verifies the exact shell family
# (receipt-gated, like every other unprinted figure).

ENV_PREFIX = "RADIANCE_"
ENV_MODEL_PATH = ENV_PREFIX + "MODEL_PATH"
ENV_SERVED_ID = ENV_PREFIX + "SERVED_ID"
ENV_TP = ENV_PREFIX + "TP"
ENV_MAX_MODEL_LEN = ENV_PREFIX + "MAX_MODEL_LEN"
# Required: absent env must make the wrapper FAIL LOUD (the :? guard), never
# silently drop the key — a serve without its model is not a serve.
# [cf-161 owner 2026-11-30 — "pass the kv value in like the model"]: the kv
# dtype channel MOVES HERE from the shipped-fallback class. It sits beside the
# model guards in the FORM and is consumed unconditionally; no `:-` byte may
# survive anywhere (C02 AC5). ENV_MAX_NUM_SEQS stays in the fallback class —
# the owner change names kv only.
ENV_KV_CACHE_DTYPE = ENV_PREFIX + "KV_CACHE_DTYPE"
ENV_REQUIRED = {
    ENV_MODEL_PATH: "--model",
    ENV_SERVED_ID: "--served-model-name",
    ENV_TP: "--tp",
    ENV_MAX_MODEL_LEN: "--max-model-len",
    ENV_KV_CACHE_DTYPE: "--kv-cache-dtype",
}
# Optional: absent env ⇒ absent flag (this is what lets the dense q27 lane omit
# every expert-family flag without the FORM knowing which lane it serves).
ENV_OPTIONAL = {
    ENV_PREFIX + "TP_WIRE": "--tp-wire",
    ENV_PREFIX + "HOST_POOL_MIB": "--host-pool-mib",
    ENV_PREFIX + "GPU_HEADROOM_MIB": "--gpu-headroom-mib",
    ENV_PREFIX + "KV_RESIDENT": "--kv-resident",
    ENV_PREFIX + "PREFIX_CACHE_MIB": "--prefix-cache-mib",
    # [2026-12-03 D26]: the retention channel had NO chart arm before this
    # wave (the engine's 3600 s default rode silently — EXPLORE D26 answer
    # table); OPTIONAL-class like its neighbours: absent env -> absent flag.
    ENV_PREFIX + "PREFIX_CACHE_TTL": "--prefix-cache-ttl",
    ENV_PREFIX + "PLACEMENT": "--placement",
    ENV_PREFIX + "NGRAM_PLACEMENT": "--ngram-placement",
    ENV_PREFIX + "NUM_SPECULATIVE_TOKENS": "--num-speculative-tokens",
    ENV_PREFIX + "MAX_NUM_BATCHED_TOKENS": "--max-num-batched-tokens",
    ENV_PREFIX + "CHECKPOINT_INTERVAL": "--checkpoint-interval",
    # cf-161 D48 (2026-12-09): the four sampler channels join the OPTIONAL class on
    # the same absent-means-absent law. The flag spelling is the ENGINE key spelling
    # — 2.7.0 names these temp / top-p / top-k / min-p at models.<id> scope and has
    # no temperature/penalty/seed keys at all [S145][S151] — so a lane that authors
    # nothing serves the model card's sampler, which is what seven of nine lanes do
    # (the qwen4 pair authors the vendor set since the D59 restore — the D49 fallback
    # bytes are that era's record; D55 census).
    ENV_PREFIX + "TEMPERATURE": "--temp",
    ENV_PREFIX + "TOP_P": "--top-p",
    ENV_PREFIX + "TOP_K": "--top-k",
    ENV_PREFIX + "MIN_P": "--min-p",
    # cf-161 C01 (D2): the rotary-override channel joins the OPTIONAL class
    # exactly like its neighbours — a lane that authors no override renders no
    # rope byte, and a :? guard here would force every lane to author one (the
    # FORM's guard count stays the required-class five).
    ENV_PREFIX + "ROPE_SCALING": "--rope-scaling",
}
# ENV_DEFAULTED (2026-11-feat-radiance-fp8v4-lane, DECISIONS D-3/D-16; HALVED by
# cf-161 owner 2026-11-30): the SEQS channel keeps the shipped-fallback law —
# the engine's 2.x default moved 256 -> 32 (RESEARCH §3 [11]), so an absent-
# means-absent seqs arm would STILL re-size every parked lane against an engine
# default the chart does not ship; the fallback byte 8 stays (C02 task: re-stamp
# the rationale comment 256->32, change no byte). The DTYPE half of this class
# is RETIRED: kv moved to ENV_REQUIRED above (no shipped byte, every lane
# authors, unset trips the :? guard). A profile value equal to the fallback
# projects no env — under the cf-161 re-freeze EVERY lane's seqs equals the
# fallback, so no lane authors a seqs line; a future seqs ruling adds one env
# line and moves that lane's receipt bar by itself. [2026-12-02: that future
# arrived for radiance-i4r ALONE — the admission ruling D24 authors its seqs
# 12, 20 since [2026-12-03, D26: the session-cap ruling]; the six fallback
# lanes are unchanged (five since [2026-12-05 D35]).] [2026-12-05 D34, dated: the law exercised in REVERSE —
# the owner capacity ruling returned radiance-i4r's seqs value to the fallback
# 8 and its authored env line RETIRED with it (the D24-D33 window is record);
# every lane rides the fallback again, so both projection directions — off-
# fallback authors one line, fallback-equal authors none — now have history.]
ENV_MAX_NUM_SEQS = ENV_PREFIX + "MAX_NUM_SEQS"
MAX_NUM_SEQS_DEFAULT = "8"
ENV_DEFAULTED = {
    ENV_MAX_NUM_SEQS: ("--max-num-seqs", MAX_NUM_SEQS_DEFAULT),
}
# Inverse view the projection and ban legs read: flag -> (env name, fallback).
ENV_DEFAULTED_BY_FLAG = {flag: (name, default) for name, (flag, default) in ENV_DEFAULTED.items()}
# k6_v4 is the declined dtype (R1/D-15) AND a refused token on 2.x (RESEARCH
# §4): never a ruled value, so its name is barred from chart bytes outright
# rather than only from the profile union. Assembled (ban-honesty idiom).
REJECTED_DTYPE_VALUE = K6_V4_TOKEN
ENV_TO_FLAG = {**ENV_REQUIRED, **ENV_OPTIONAL,
               **{name: flag for name, (flag, _default) in ENV_DEFAULTED.items()}}
# ENGINE PROCESS ENV (cf-161 D46): a name the engine reads out of its own process
# environment with getenv, so the serve FORM renders no config flag for it and the
# composed radiance.yaml carries no leaf for it. These keys are AUTHORED in a lane's
# env list like any other entry, but they live outside ENV_TO_FLAG on purpose —
# mapping one to a flag would state an option the engine does not have (2.7.0
# docs/GUIDE.md:335 lists this switch as env only, and its option dump contains no
# --hc-* name; the shipped FORM composes no --hc-* arm at the 2.9.0 pin either —
# the render legs prove it). The tuple is the value vocabulary the projection
# accepts; an RADIANCE_* name outside this class stays the unmapped-env red the
# C03 leg charges.
ENV_HC_WRITE_READ = ENV_PREFIX + "HC_WRITE_READ"
ENV_PASSTHROUGH = {ENV_HC_WRITE_READ: ("0", "1")}
assert not (set(ENV_PASSTHROUGH) & set(ENV_TO_FLAG)), (
    "D46: an engine process env is also mapped to a config flag — one name cannot be "
    "both channels, and this class exists exactly for the keys the FORM has no arm for"
)

# Which engine process env each lane authors. A lane with no entry runs the
# engine's own default for every such switch. Joining is a ruling, and the C03
# and C05 single-source legs compare this map against the rendered env.
LANE_ENV_PASSTHROUGH = {
    # [2026-12-08 cf-161 D46 owner ruling, dated]: the fused hyper-connection pair
    # has no bf16 device row in the library this W7900 loads, so leaving the switch
    # at its default parks the lane at LOAD (RESEARCH ROUND 13). The one member this
    # map ever shipped was radiance-q435's RADIANCE_HC_WRITE_READ "0".
    # [2026-12-10 cf-161 D58 owner ruling, dated — EMPTY: that entry is RETIRED at
    # the 2.9.0 pin — the boot receipt is the hc band resolving ON DEVICE with no
    # mapped-tier line, so the switch runs at its engine default and no lane authors
    # an engine process env. The map, the ENV_PASSTHROUGH vocabulary and the class
    # law stay warm — joining remains a ruling, and a q435 refusal at 2.9.0 re-opens
    # D46 with the "0" byte restored through this row.]
}


def lane_env_passthrough(name: str) -> dict:
    """The engine process env this lane authors — the names that reach the pod but
    compose no config flag. Returns an empty dict for a lane that authors none.
    A name missing from ENV_PASSTHROUGH is a contract gap, so it fails here."""
    authored = dict(LANE_ENV_PASSTHROUGH.get(name, {}))
    unknown = sorted(k for k in authored if k not in ENV_PASSTHROUGH)
    assert not unknown, (
        f"D46: {name} authors engine process env {unknown} outside the ENV_PASSTHROUGH class "
        f"{sorted(ENV_PASSTHROUGH)} — widen the class before a lane can carry the name"
    )
    return authored
# FORM-fixed: shipped by the wrapper itself, identical for every lane; a lane
# that supplies one of these through env is a dual-channel edit and reddens.
# [2026-11-feat-radiance-fp8v4-lane D-16 (2026-11-23 owner R2) — dated, the class
# shrinks while the law holds: --max-num-seqs and --kv-cache-dtype moved out of
# here into ENV_DEFAULTED above, so they stay env-channeled with a shipped-byte
# fallback rather than absent-when-unenv-ed. port/host remain here because they
# are not per-lane rulings. The former 8/fp8 entries are byte-identical today
# through the ENV_DEFAULTED fallbacks, not by being pinned in this map.]
FORM_FIXED_FLAGS = {
    "--port": "8000",
    "--host": "::",
}


def expected_env(profile: dict, passthrough: dict | None = None) -> dict:
    """Project one ruled profile onto the ruled env contract: every non-FORM
    flag must have exactly one env name; FORM-fixed flags must carry their
    FORM value in the profile (a profile that re-prices a FORM flag is a
    ruling contradiction caught here, not a lane freedom); an ENV_DEFAULTED flag
    equal to its shipped fallback projects NO env — the lane takes the fallback
    and authors nothing (so an existing lane's only projected line is the seqs
    move, and the new lane projects the dtype and no seqs), and only a value
    that differs from the fallback becomes an env line.

    `passthrough` is the lane's engine process env (lane_env_passthrough): names
    that reach the pod but compose no flag, so they are not keys of `profile`.
    It is optional and an omitted or empty mapping projects nothing, which is
    every lane that runs the engine defaults. A name here must be in
    ENV_PASSTHROUGH, carry a value from that name's vocabulary, and not collide
    with a flag-projected name — one value, one channel."""
    out = {}
    for flag, value in profile.items():
        if flag in FORM_FIXED_FLAGS:
            assert value == FORM_FIXED_FLAGS[flag], (
                f"D43: profile carries {flag} {value!r} but the FORM fixes it at "
                f"{FORM_FIXED_FLAGS[flag]!r} — FORM flags are ruled, not lane-sized"
            )
            continue
        if flag in ENV_DEFAULTED_BY_FLAG:
            env_name, fallback = ENV_DEFAULTED_BY_FLAG[flag]
            if str(value) == fallback:
                continue
            out[env_name] = str(value)
            continue
        names = [n for n, f in ENV_TO_FLAG.items() if f == flag]
        assert len(names) == 1, (
            f"D43: profile flag {flag!r} has no single env channel in the contract "
            f"(hits {names}) — every non-FORM flag of every ruled profile must be env-fed"
        )
        out[names[0]] = str(value)
    for env_name, value in (passthrough or {}).items():
        assert env_name in ENV_PASSTHROUGH, (
            f"D46: {env_name!r} is not an engine process env of the contract "
            f"({sorted(ENV_PASSTHROUGH)}) — widen ENV_PASSTHROUGH before a lane carries it"
        )
        assert str(value) in ENV_PASSTHROUGH[env_name], (
            f"D46: {env_name} carries {value!r}, want one of "
            f"{list(ENV_PASSTHROUGH[env_name])} — the engine parses this switch itself"
        )
        assert env_name not in out and env_name not in ENV_TO_FLAG, (
            f"D46: {env_name} is projected both as process env and through a flag — "
            "one value must have one channel"
        )
        out[env_name] = str(value)
    return out


@functools.lru_cache(maxsize=None)
def flash_tp1_profile() -> dict:
    """The flash-TP1 ruled profile, DERIVED never recalled: the cf-143 TP1-era
    chart array at FLASH_TP1_TRANSCRIPTION, with exactly FOUR values swapped —
    the served id becomes the lane's own (OQ-F), --max-model-len becomes 262144
    (per ruling D5/D9, 2026-11-23 bug-radiance-27b-context-window),
    --kv-cache-dtype becomes i8 (per cf-161 Q2: fp8 is refused for this family
    on 2.x, RESEARCH §4), and --model becomes the IQR-V4 pack (per cf-161 Q3:
    the source's fp8-iq4r-moe trunk is startup-REFUSED on every 2.x — the pack
    swap moved all four lanes, superseding the "no FOURTH value" cap, dated).
    The D-16 seqs swap is RETIRED with the re-freeze (never silently): the
    source ships seqs 8, the cf-161 ruled value IS the fallback 8 — swap #3
    was undone by the owner's 2026-11-30 seqs-untouched ruling, dtype took its
    slot. The fidelity claim is bounded by ruling x4 — the source commit
    e7536b2c9^ is immutable (ctx 200000, dtype fp8, fn-era id, 1.x pack), so
    this leg is never again described as verbatim and no FIFTH value may move.
    git absence or a source that does not resolve fails the legs loudly (the
    transcription has no other authority). [2026-12-13 owner ruling D-P41, dated:
    the ctx swap now carries 524288 and ONE more ruled KEY ADDITION joins the TTL —
    --rope-scaling yarn:2 (the fleet's second rope byte); the four ruled swaps
    stay inviolate, the "262144" above is the D5/D9-era digit.]"""
    commit, path = FLASH_TP1_TRANSCRIPTION
    assert shutil.which("git"), "D43: git binary absent — the transcription source cannot resolve"
    shown = subprocess.run(["git", "show", f"{commit}:{path}"], capture_output=True, text=True,
                           timeout=120, cwd=str(REPO_ROOT))
    assert shown.returncode == 0, f"D43: transcription source {commit}:{path} does not resolve ({shown.stderr.strip()})"
    source = (yaml.safe_load(shown.stdout).get("app-template") or {}).get("serveArgs")
    assert isinstance(source, list) and source, f"D43: no serveArgs array at {commit}:{path}"
    want = {source[i]: str(source[i + 1]) for i in range(0, len(source) - 1, 2)}
    assert "--model" in want, f"D43: the {commit} array is not a serve profile: {sorted(want)}"
    assert "--max-model-len" in want, (
        f"D43/D5: the {commit} array carries no --max-model-len — the D5/D9 context swap "
        "has no key to apply to; the pin names the wrong revision or the array moved"
    )
    assert want.get("--max-num-seqs") == MAX_NUM_SEQS_DEFAULT, (
        f"D43/cf-161: the {commit} array's seqs is {want.get('--max-num-seqs')!r}, want the fallback "
        f"{MAX_NUM_SEQS_DEFAULT!r} the lane now rides — the derivation inherits seqs unchanged; "
        "if the source's seqs moved, the re-freeze needs re-deriving, not a silent copy"
    )
    assert "--kv-cache-dtype" in want, (
        f"D43/cf-161: the {commit} array carries no --kv-cache-dtype — the Q2 dtype swap has "
        "no key to apply to; the pin names the wrong revision or the array moved"
    )
    # [2026-12-03 D26]: the TTL 0 is a KEY ADDITION from the owner ruling, not
    # a moved transcription value — the four ruled swaps above stay inviolate
    # and --prefix-cache-mib stays this lane's absence law (no mib env, no
    # mib flag; the TTL alone joins the vector).
    # [2026-12-13 owner ruling D-P41, dated — the SECOND sanctioned KEY ADDITION
    # joins on the same mechanism: --rope-scaling yarn:2 (the fleet's second rope
    # byte, the long-context lane's own constant — the flash-next pack trains at
    # 262144 and YaRN x2 makes the doubled window legal). Still NO fifth MOVED
    # value: the ctx swap just carries its digit 262144 -> 524288; the rope byte is
    # the one added leaf beside the TTL. TP1+rope is a new fleet combination —
    # boot-print-adjudicated, owner leg, lane stays PARKED.]
    return {**{f: (FLASH_TP1_SERVED_ID if f == "--served-model-name"
                   else "524288" if f == "--max-model-len"
                   else "i8" if f == "--kv-cache-dtype"
                   else MODEL_PATH if f == "--model" else v) for f, v in want.items()},
            "--prefix-cache-ttl": "0", "--rope-scaling": LONGCTX_ROPE}


def q27_tp2_profile() -> dict:
    """27b-TP2 = the q27 array with the TP pair applied and its own served id
    (OQ-G) — derived from Q27_PROFILE, never a fourth literal.
    [2026-11-23 bug-radiance-27b-context-window D1 — dated derivation note]:
    the context bound (262144) reaches this lane BY DERIVATION from the
    re-pinned Q27_PROFILE — no second literal, so the TP2 lane is visibly
    accounted for by the same ruling (D1), not silently carried; the TP2
    fit is the MEASURED one (RESEARCH V3/S10: full 262144 fits the card
    with ~100 MiB headroom per card).
    [cf-161 re-freeze — dated]: the seqs value reaches this lane the same way
    (by derivation from Q27_PROFILE, now the fallback 8), no second literal;
    the retired U-6 child re-override trap (fp8v4 back to 8) is gone with the
    re-freeze — the i4r sibling changes ONLY kv + identity (q27_i4r_profile),
    which is the owner's anti-duplication criterion.
    [2026-12-08 cf-161 D40, dated — the pack SPLIT forces a model override here:
    the D40 ruling retargets radiance-q27 to the iq8r-v4 file but leaves this
    TP2 sibling on iq8r-dflash (a trio move is a later wave). The q27-tp2 model
    can no longer ride the Q27_PROFILE --model by inheritance (that constant is
    now the q27 lane's v4 pack); this lane authors its OWN model leaf = the
    retained dflash pack. tp-wire/tp/served-id stay the only other deltas; the
    -i4r sibling inherits the dflash model by derivation, unchanged.]"""
    return {**Q27_PROFILE, "--model": Q27_DFLASH_MODEL_PATH, "--tp": "2",
            "--tp-wire": "wht6", "--served-model-name": Q27_TP2_SERVED_ID}


def q27_i4r_profile() -> dict:
    """The cf-161 fifth release, DERIVED never recalled (the OQ-G idiom of the
    sibling TP2 lane): the q27-TP2 profile with this lane's served id and its
    AUTHORED smaller-KV input `i4r` — and NOTHING else. That "nothing else" is
    the owner's 2026-11-30 anti-duplication criterion in profile shape: the two
    TP2 variants differ ONLY by the kv value and identity, so a seqs or context
    re-override here would be a duplicated profile block smuggled as a
    derivation. The U-6 D-20 seqs-8 ruling survives through the fallback (the
    cf-161 re-freeze put every lane's seqs at 8, so this lane authors no seqs
    line; [2026-12-02, D24: radiance-i4r alone authors seqs 12, 20 since
    [2026-12-03, D26: the session-cap ruling] — a different
    lane; this q27-i4r derivation and the other lanes ride the fallback 8]);
    the retired fp8v4 re-override trap is annotated history above, not a
    live shape. Context stays 262144 by derivation (D4 — no context move)."""
    return {**q27_tp2_profile(), "--kv-cache-dtype": Q27_I4R_KV_DTYPE,
            "--served-model-name": Q27_I4R_SERVED_ID}


def i4r_profile() -> dict:
    """fn's FULL_PROFILE + EXACTLY the three authored value deltas: the
    passed-in kv input and the lane's own served id (D12) and — [2026-12-02
    owner ruling, dated] — the ruled admission seqs (I4R_MAX_NUM_SEQS, raised
    on the owner's live short-prompt observation; pool math unchanged;
    [2026-12-03 D26: 12 -> 20 on the session-cap ruling]).
    A fourth moved value is the duplicated-profile class the fold criterion
    refuses; every OTHER lane's seqs stays the fallback. [2026-12-05 D33, dated:
    the owner RAM-ngram ruling (D32/D33, shape (a′)) MAKES the refused fourth the
    ruled fourth — --ngram-placement disk -> ram (I4R_NGRAM_PLACEMENT), this lane
    only — so the refusal class shifts fourth -> fifth and the FLASH_PAIR_LAW row
    carries the same move as DATA. The band move (120Gi) rides resources, not
    argv, and never joins this delta set.] [2026-12-05 D34, dated: the seqs delta
    DISSOLVES — I4R_MAX_NUM_SEQS now EQUALS the fallback 8 (the owner capacity
    ruling). The profile still carries the --max-num-seqs KEY AT 8 (composed
    through the FORM fallback — the ENV_DEFAULTED projection emits NO env at a
    fallback-equal value, the D-20 law), and the fold compares rendered VALUES,
    so the seqs leaf leaves FLASH_PAIR_LAW with the row's dated re-rule. The
    authored VALUE set returns to {kv, ngram} + identity.] [2026-12-05 D35,
    dated: the seqs delta RE-FORMS — I4R_MAX_NUM_SEQS is 4, below the fallback,
    so the env is authored again and the fold's seqs leaf returns (the pair-law
    row carries it); authored values are {kv, seqs, ngram} + identity, three
    values + id, the refusal class stays fifth.] [2026-12-06 cf-161 D37, dated:
    the cap steps again — I4R_MAX_NUM_SEQS is 3 now, still below the fallback;
    every law in this docstring is unchanged, only the digit rides, and the
    4 above is the D35-era print.]"""
    return {**FULL_PROFILE, "--kv-cache-dtype": I4R_KV_DTYPE,
            "--max-num-seqs": I4R_MAX_NUM_SEQS, "--served-model-name": I4R_SERVED_ID,
            "--ngram-placement": I4R_NGRAM_PLACEMENT}


def longctx_profile() -> dict:
    """fn's FULL_PROFILE + EXACTLY the four authored deltas (D1/D2): the
    smaller-KV input, the doubled window, the rotary override that makes the
    window legal, and the lane's own served id. A fifth moved value is the
    duplicated-profile class the fold criterion refuses; a missing rope byte
    is the depth lane losing its own axis. [2026-12-05 owner ruling D35, dated:
    the capacity cap MAKES the refused fifth the ruled fifth — --max-num-seqs
    4 (LONGCTX_MAX_NUM_SEQS, below the fallback so the env is authored, the
    ENV_DEFAULTED/D-20 law) — this lane's first authored value delta after D34
    left it profile-pure; the refusal class shifts fifth -> sixth and the
    FLASH_PAIR_LAW row carries the move as DATA. The lane also becomes the
    default-boot lane (D35 replicas flip).] [2026-12-05 owner ruling D36,
    dated — the SAME data channel the D33 i4r move rode: the owner RAM-ngram
    ruling (CHOICE D36-A) MAKES the refused sixth the ruled sixth —
    --ngram-placement disk -> ram (LONGCTX_NGRAM_PLACEMENT), the lane that
    actually boots carrying the posture — so the refusal class shifts sixth ->
    seventh and the FLASH_PAIR_LAW row carries the same move as DATA. The
    band move (120Gi) rides resources, not argv, and never joins this delta
    set (the I4R_MEMORY precedent).] [2026-12-06 cf-161 D37, dated: the cap
    steps 4 -> 3 — --max-num-seqs is 3 (LONGCTX_MAX_NUM_SEQS), still below the
    fallback so the env stays authored; the refusal class and every law here
    are unchanged, only the digit rides.] [2026-12-06 owner ruling D38, dated —
    the SAME data channel the D33/D36 moves rode: the park-tier raise MAKES the
    refused seventh the ruled seventh — --prefix-cache-mib 16384 -> 30720
    (LONGCTX_PREFIX_CACHE_MIB), the lane's own off-family tier while fn keeps the
    fleet 16384, so the refusal class shifts seventh -> eighth and the
    FLASH_PAIR_LAW row carries the same move as DATA. The band move is NOT this
    ruling — 120Gi rides resources untouched; the tier is argv-fed here.]"""
    return {**FULL_PROFILE, "--kv-cache-dtype": LONGCTX_KV_DTYPE,
            "--max-model-len": str(LONGCTX_CTX), "--rope-scaling": LONGCTX_ROPE,
            "--max-num-seqs": LONGCTX_MAX_NUM_SEQS,
            "--ngram-placement": LONGCTX_NGRAM_PLACEMENT,
            "--prefix-cache-mib": LONGCTX_PREFIX_CACHE_MIB,
            "--served-model-name": LONGCTX_SERVED_ID}


def _docs_radiance_service():
    return render(release=FN_RELEASE, service=True)[0]


def _docs_q27():
    return render_q27()[0]


# Every landed lane (five through cf-161's first round; six from rework C03),
# each with its ruled profile resolver and rendered-docs resolver. Legs parameterize over this map: profiles come from the constants/
# transcriptions above, vectors come from executing the shipped carrier.
COMPOSITION_LANES = {
    "radiance": (lambda: FULL_PROFILE, _docs_radiance_service),
    Q27_APP_NAME: (lambda: Q27_PROFILE, _docs_q27),
    FLASH_TP1_APP_NAME: (flash_tp1_profile, lambda: render_lane(FLASH_TP1_APP_NAME)[0]),
    Q27_TP2_APP_NAME: (q27_tp2_profile, lambda: render_lane(Q27_TP2_APP_NAME)[0]),
    Q27_I4R_APP_NAME: (q27_i4r_profile, lambda: render_lane(Q27_I4R_APP_NAME)[0]),
    I4R_APP_NAME: (i4r_profile, lambda: render_lane(I4R_APP_NAME)[0]),
    LONGCTX_APP_NAME: (longctx_profile, lambda: render_lane(LONGCTX_APP_NAME)[0]),
    Q435_APP_NAME: (q435_profile, lambda: render_lane(Q435_APP_NAME)[0]),
    # [2026-12-10 cf-161 D55, dated: the ninth lane rides the same resolver pair
    # as its siblings — derived profile, block render for the docs.]
    Q435_TP2_APP_NAME: (q435_tp2_profile, lambda: render_lane(Q435_TP2_APP_NAME)[0]),
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # lanes — the Swift PAIR ride the same resolver pair as their q435 siblings:
    # derived profile, block render for the docs.]
    SWIFT_APP_NAME: (swift_profile, lambda: render_lane(SWIFT_APP_NAME)[0]),
    SWIFT_TP2_APP_NAME: (swift_tp2_profile, lambda: render_lane(SWIFT_TP2_APP_NAME)[0]),
}


def lane_profile(name: str) -> dict:
    return COMPOSITION_LANES[name][0]()


def lane_docs(name: str):
    return COMPOSITION_LANES[name][1]()


def serve_script_from_render(docs):
    """(configmap_name, data_key, script_text) of the serve FORM in one release
    render, or None while the 2.x FORM has not landed (legs name C02 — designed
    red, never a skip). Content-identified by the cf-161 law (plan C02 AC4): a
    ConfigMap data value that execs the engine as `radiance --config` and is
    not the fetch script. The D43-era locator needle (--served-model-name) is
    RETIRED with the argv transport: on 2.x a FORM carrying flag tokens is the
    boot-refused shape RESEARCH §2 warns about, so it must NOT be found by the
    sanctioned locator — the argv-era carrier reads as "no serve FORM" and the
    legs say so. Two hits are themselves a red: one serve FORM per chart."""
    hits = []
    for d in configmap_docs(docs):
        for k, v in (d.get("data") or {}).items():
            if isinstance(v, str) and "radiance --config" in v and not (
                HASH_APPLET_RE.search(v) and "$PACK" in v
            ):
                hits.append((d["metadata"]["name"], k, v))
    assert len(hits) <= 1, (
        f"C02/D43: {len(hits)} ConfigMap entries exec `radiance --config` {[(n, k) for n, k, _ in hits]} — "
        "the shell ships exactly ONE serve FORM; per-lane config copies are the class D43 closed"
    )
    return hits[0] if hits else None


def legacy_argv_form_present(docs) -> str | None:
    """Diagnostic for the designed-red message: the DATA-free token shape of
    the 1.x compose FORM (`exec radiance "$@"` — plan C02 AC4: this byte must
    be GONE). Returns the (cm/key) pair still carrying it, else None."""
    for d in configmap_docs(docs):
        for k, v in (d.get("data") or {}).items():
            if isinstance(v, str) and 'exec radiance "$@"' in v:
                return f"{d['metadata']['name']}/{k}"
    return None


def container_env(container: dict) -> dict:
    """Rendered container env as {name: value} (plain values only), with the
    single-sourcing law charged at the parse point: an env name authored twice
    is a dual-channel edit before any comparison even runs."""
    out = {}
    for e in container.get("env") or []:
        name = e.get("name")
        assert name not in out, (
            f"C03/D43: serve container env {name!r} is authored twice — one authority per value; "
            "the second write silently wins per runtime and no leg downstream can see which one did"
        )
        out[name] = e.get("value")
    return out


def radiance_env(env: dict) -> dict:
    return {k: v for k, v in env.items() if str(k).startswith(ENV_PREFIX)}


def sandbox_shell() -> list:
    """busybox ash when present (the image's exact shell), dash otherwise — the
    two POSIX-class shells available to this suite; bash is deliberately NOT a
    fallback (it would bless wrapper bash-isms the pod's ash refuses)."""
    bb = shutil.which("busybox")
    if bb:
        return [bb, "ash"]
    dash = shutil.which("dash")
    if dash:
        return [dash]
    raise AssertionError(
        "C03/D43: no POSIX sandbox shell (busybox or dash) — the compose proof cannot "
        "run, and skipping it would pass vacuously on the exact bash-ism class it exists for"
    )


def compose_serve_argv(script: str, env: dict) -> dict:
    """Execute the serve FORM in the sandbox against `env` (plus a PATH that
    points ONLY at the stub dir — the image-law env is RADIANCE_* + PATH, and a
    wrapper that needs anything else is a lie the pod would catch at boot).

    Two runs, in order:
      probe  — stub dir empty: the exec fails with 127 and the shell names the
               token it could not resolve (the bare-name receipt: the image
               resolves the engine by PATH through ENTRYPOINT ["radiance"];
               cf-161 keeps that law for 2.x — the FORM execs `radiance
               --config`, the engine is STILL reached by bare name).
      compose— the dir carries a stub radiance that dumps each "$@" line AND
               cats the file named after `--config`: `argv` is the vector the
               engine receives (on 2.x: the --config invocation itself),
               `config` is the rendered radiance.yaml the engine parses — the
               cf-161 profile law asserts against THAT document.

    Returns {probe_rc, probe_token, rc, stdout, stderr, argv, config}; argv/
    config are None when the engine never started (the loud-guard runs,
    including the cf-161 kv `:?` refusal, prove THAT shape)."""
    shell = sandbox_shell()
    with tempfile.TemporaryDirectory(prefix="radiance-serve-") as tmp:
        root = Path(tmp)
        bindir = root / "bin"
        bindir.mkdir()
        # PATH inside the sandbox is bindir-only, and the stub's BusyBox-grammar
        # discipline needs one external: `cat` (argv/printf/`[` are shell builtins).
        # Without this symlink the stub's config dump silently stayed empty —
        # every config-reading leg structurally red (cf-161 C02 repair).
        (bindir / "cat").symlink_to(shutil.which("cat"))
        script_path = root / "serve.sh"
        script_path.write_text(script)
        dump = root / "argv.dump"
        cfg_dump = root / "config.dump"
        stub = bindir / "radiance"   # created only AFTER the probe run — the probe needs it absent

        def run(with_stub: bool) -> subprocess.CompletedProcess:
            e = {k: str(v) for k, v in env.items()}
            e["PATH"] = str(bindir)
            # D21 (2026-12-01): the serve FORM writes "${TMPDIR:-/tmp}/radiance.yaml";
            # with PATH overridden the caller's TMPDIR never arrives, so concurrent
            # suite runs clobbered one machine-wide file (reviewer-proven 8/8 pairs
            # red). Per-run TMPDIR = this sandbox's own root.
            e["TMPDIR"] = str(root)
            if with_stub:
                e["RAD_ARGV_DUMP"] = str(dump)
                e["RAD_CONFIG_DUMP"] = str(cfg_dump)
            return subprocess.run([*shell, str(script_path)], capture_output=True,
                                  text=True, env=e, timeout=60, cwd=str(root))

        probe = run(False)
        token = None
        m = re.search(r"([^:]+): not found\b", probe.stderr.strip())
        if m:
            token = m.group(1).strip()
        # The stub dumps argv and, for a `--config <file>` invocation, dumps
        # the file's bytes too — BusyBox-grammar only (the image's own shell
        # class), same law as the fetch FORM's applet discipline.
        stub.write_text(
            '#!/bin/sh\n'
            'for a in "$@"; do printf "%s\\n" "$a" >> "$RAD_ARGV_DUMP"; done\n'
            'prev=""\n'
            'for a in "$@"; do\n'
            '  if [ "$prev" = "--config" ] && [ -f "$a" ]; then cat "$a" >> "$RAD_CONFIG_DUMP"; fi\n'
            '  prev="$a"\n'
            'done\n'
        )
        stub.chmod(0o755)
        composed = run(True)
        argv = dump.read_text().splitlines() if dump.is_file() else None
        config = cfg_dump.read_text() if cfg_dump.is_file() else None
        return {"probe_rc": probe.returncode, "probe_token": token,
                "rc": composed.returncode, "stdout": composed.stdout,
                "stderr": composed.stderr, "argv": argv, "config": config}


def lane_composition(name: str, env_over: dict | None = None) -> dict:
    """Render lane -> env -> sandbox -> (profile, env, facts). The three-tuple
    every composition leg compares; raises loudly at the first missing
    ingredient, naming the ruling (carrier absent, lane not landed, env not
    authored). `env_over` plants authored-env edits on the RENDERED env (the
    cf-161 falsification teeth: a sentinel value, or None to drop a key and
    prove the refusal) — it edits the COMPOSE input only, never the tree."""
    docs = lane_docs(name)
    hit = serve_script_from_render(docs)
    assert hit is not None, (
        f"C02/D43 [{name}]: no chart-owned serve FORM (`radiance --config`) in the render — "
        f"{'the FORM still composes argv at ' + str(legacy_argv_form_present(docs)) + ' — the rad-yaml move is cf-161 C02 (plan AC4)' if legacy_argv_form_present(docs) else 'the lane carries nothing'}. "
        "D43 rules the FORM chart-owned and env-fed; designed-red naming C02"
    )
    _cm, _key, script = hit
    env = radiance_env(container_env(serve_container(deployment(docs))))
    if env_over:
        env = {k: v for k, v in {**env, **env_over}.items() if v is not None}
    return {"docs": docs, "script": hit, "env": env, "facts": compose_serve_argv(script, env)}


def data_pair_bans(profiles: tuple) -> list:
    """The cheap-fake ban list, re-forged for the YAML serve FORM (cf-161 R2;
    the argv-era `--flag value` forms retire with the transport): for every
    DATA (key, value) pair of every ruled profile, the YAML pair forms
    `key: value` and `key: "value"` (plus the legacy argv forms) must not
    appear in the serve FORM's bytes. Key NAMES may live in the FORM — a FORM
    that restates the VALUES does not render from env, and a restated config
    drifts the moment the lane's authored input moves (the exact staleness
    class D43 exists to kill; the owner 2026-11-30 kv change makes this bite
    for the kv key: a hardcoded `kv-cache-dtype: i8` is exactly the global
    hardcode the model-parity ruling rejects).
    A pair the FORM itself ships stays legal: a FORM-fixed pair (key AND value
    equal to the ruling) and the SEQS fallback pair (the ${...:-8} byte — whose
    rendered text `max-num-seqs: "${RADIANCE_MAX_NUM_SEQS:-8}"` no banned
    string matches anyway). kv has NO fallback pair anymore: every lane authors
    it, so `kv-cache-dtype: i8`/`i4r` are DATA and banned in the FORM. The
    refused dtypes' NAMES are barred outright (RESEARCH §4 + C03 AC3)."""
    out = []
    for p in profiles:
        for flag, value in p.items():
            if flag in FORM_FIXED_FLAGS and str(value) == FORM_FIXED_FLAGS[flag]:
                continue
            if flag in ENV_DEFAULTED_BY_FLAG and str(value) == ENV_DEFAULTED_BY_FLAG[flag][1]:
                continue
            key = flag.lstrip("-")
            out += [f"{flag} {value}", f"{flag}={value}",
                    f"{key}: {value}", f"{key}: \"{value}\"", f"{key}: '{value}'"]
    out += [REJECTED_DTYPE_VALUE, FP8_V4_TOKEN]
    return sorted(set(out))


def all_ruled_profiles() -> tuple:
    """Every lane's ruled profile — the cheap-fake ban scans the union so a
    carrier cannot restate a SIBLING's values to fake the compose."""
    return (FULL_PROFILE, Q27_PROFILE, flash_tp1_profile(), q27_tp2_profile(),
            q27_i4r_profile(), i4r_profile(), longctx_profile(), q435_profile(),
            q435_tp2_profile())


# Identities no serve-FORM byte (or comment) may carry: the FORM renders paths
# and ids from env, so one literal here is a lane pinned into the chart.
# [cf-161: the pack identities gained the RETIRED pack file names — a FORM that
# still names a startup-refused pack is the boot-killer RESEARCH §5 records].
# [2026-12-08 cf-161 D40, dated: the eighth lane's served id + the iq8r-v4 pack
# path join the ban — a FORM carrying qwen4-35b-radiance or the q435 model path
# is a lane pinned into the mechanism (D35 teeth); the iq8r-dflash path the two
# TP2 siblings still serve is Q27_DFLASH_MODEL_PATH, not a FORM byte either.]
LANE_IDENTITY_LITERALS = (MODEL_PATH, Q27_MODEL_PATH, SERVED_ID, Q27_SERVED_ID,
                          FLASH_TP1_SERVED_ID, Q27_TP2_SERVED_ID, Q27_I4R_SERVED_ID,
                          I4R_SERVED_ID, LONGCTX_SERVED_ID,
                          Q435_MODEL_PATH, Q435_SERVED_ID, Q27_DFLASH_MODEL_PATH,
                          # [2026-12-10 cf-161 D55, dated: the ninth lane's served id
                          # joins the ban. D55a dated note: its pack file NO LONGER
                          # joins — the tp2 quad is Q435_PACK itself (shared pack),
                          # so Q435_MODEL_PATH above already bars the byte.]
                          Q435_TP2_SERVED_ID)
REFUSED_PACK_LITERALS = REFUSED_PACKS + tuple(f"{p}.rad" for p in REFUSED_PACKS)


# --- cf-161 C02: the rendered-YAML profile law (2.x set equality) ----------------
# The argv-replay era is retired by ruling (plan C02: "the argv-replay suites
# are retired"; RESEARCH §2: the 2.x engine has no CLI surface to replay into —
# pre-2.0 flags are REFUSED). The same profile law survives with its teeth in
# the only witness 2.x offers: the radiance.yaml the FORM renders at boot, read
# out of the sandbox stub's capture. The law, verbatim across the transport
# change: every ruled key EXACTLY ONCE with the ruled value, an extra key as
# fatal as a missing one (values.yaml "profile law" comment, RESEARCH "Guide
# corrections"), the served id is the `models.<id>:` ENTRY KEY (R6), and
# absence is checked as a named bar. Leaf-name matching gives the assertions
# layout tolerance (a key may sit at top level or under a scope the wave picks
# — `gpu-headroom-mib` moved under `memory:` at 2.0 exactly like this); the
# exactly-once / value / absence laws themselves stay strict.
YAML_KEY_BY_FLAG = {
    "--model": "model",
    "--port": "port",
    "--host": "host",
    "--tp": "tp",
    "--tp-wire": "tp-wire",
    "--max-model-len": "max-model-len",
    "--max-num-seqs": "max-num-seqs",
    "--kv-cache-dtype": "kv-cache-dtype",
    "--host-pool-mib": "host-pool-mib",
    "--gpu-headroom-mib": "gpu-headroom-mib",
    "--kv-resident": "kv-resident",
    "--prefix-cache-mib": "prefix-cache-mib",
    "--prefix-cache-ttl": "prefix-cache-ttl",  # [2026-12-03 D26]
    "--placement": "placement",
    "--ngram-placement": "ngram-placement",
    "--num-speculative-tokens": "num-speculative-tokens",
    "--max-num-batched-tokens": "max-num-batched-tokens",
    "--checkpoint-interval": "checkpoint-interval",
    # cf-161 D48: the sampler leaves compose at models.<ID> under the engine's own
    # hyphen spellings, which are NOT the flag-shaped names the env channels carry
    # (RADIANCE_TEMPERATURE renders `temp`, [S145][S151]) — the table, not the env
    # name, is what pins the leaf.
    "--temp": "temp",
    "--top-p": "top-p",
    "--top-k": "top-k",
    "--min-p": "min-p",
    # cf-161 C01: the FORM composes this key under models.<ID> when the lane
    # authors the env; the token NEVER appears in the serve FORM bytes (the
    # arm writes the YAML key), so the legacy-token scan keeps passing.
    "--rope-scaling": "rope-scaling",
}
# The served id is NOT a config key any more (R6): it is the entry key under
# the `models:` mapping — structural, handled by served_models_keys().
STRUCTURAL_FLAGS = ("--served-model-name",)
# Structural scope keys a renderer may use (never DATA — their VALUES are
# containers, and the leaf walk never lists them as config leaves).
CONFIG_SCOPE_KEYS = ("models", "server", "memory")


def _norm(value) -> str:
    return str(value).strip().lower() if isinstance(value, bool) else str(value).strip()


def profile_to_yaml_keys(profile: dict) -> dict:
    """One ruled profile projected onto its rendered-YAML leaves: flag -> leaf
    name is RESEARCH §3's survival table (the 2.x keys carry the same names —
    transport is the rename); the served-model-name entry rides STRUCTURAL_FLAGS
    and enters the entry-key legs instead. An UNMAPPED profile flag is a loud
    fault: the table above must be extended by the next re-freeze, a flag may
    not silently drop out of the YAML assertions."""
    out = {}
    for flag, value in profile.items():
        if flag in STRUCTURAL_FLAGS:
            continue
        assert flag in YAML_KEY_BY_FLAG, (
            f"cf-161: ruled profile carries {flag!r}, which YAML_KEY_BY_FLAG does not map — "
            "the profile/YAML contract needs re-freezing in the test session, never a silent skip"
        )
        out[YAML_KEY_BY_FLAG[flag]] = _norm(value)
    return out


def config_walk(cfg):
    """Walk a parsed radiance.yaml: scalar leaves index by LEAF NAME (the
    layout-tolerant read), plus the `models:` entry keys (served ids, R6).
    Lists walk by index for the path."""
    leaves: dict[str, list] = {}
    models_keys: list[str] = []

    def walk(node, path):
        if isinstance(node, dict):
            for k, v in node.items():
                here = f"{path}.{k}" if path else str(k)
                if k == "models" and isinstance(v, dict):
                    models_keys.extend(str(x) for x in v)
                if isinstance(v, (dict, list)):
                    walk(v, here)
                else:
                    leaves.setdefault(str(k), []).append((here, _norm(v)))
        elif isinstance(node, list):
            for i, v in enumerate(node):
                walk(v, f"{path}[{i}]")

    walk(cfg, "")
    return leaves, models_keys


def lane_rendered_config(name: str, env_over: dict | None = None) -> dict:
    """Render lane -> env (optionally planted) -> sandbox boot -> the parsed
    radiance.yaml the engine would parse, plus its facts. The designed-red
    messages ride lane_composition (no 2.x FORM -> names C02)."""
    comp = lane_composition(name, env_over=env_over)
    facts = comp["facts"]
    assert facts["rc"] == 0 and facts["config"] is not None, (
        f"C02 [{name}]: the serve FORM did not boot a config (rc {facts['rc']}, "
        f"stderr {facts['stderr'][:200]!r}) — nothing to assert the profile law against"
    )
    cfg = yaml.safe_load(facts["config"])
    assert isinstance(cfg, dict) and cfg, (
        f"C02 [{name}]: the rendered radiance.yaml is not a mapping:\n{facts['config'][:240]!r}"
    )
    return {"comp": comp, "raw": facts["config"], "cfg": cfg}


def profile_config_check(name: str, rendered: dict) -> dict:
    """The set-equality law over one rendered config: for every ruled leaf —
    present EXACTLY once, value equal; every leaf present in the config but not
    ruled is EXTRA (as fatal as missing); the served id is the single `models:`
    entry key; every absent flag must be nowhere in the document."""
    profile = lane_profile(name)
    want = profile_to_yaml_keys(profile)
    leaves, models_keys = config_walk(rendered["cfg"])
    missing = {leaf: want[leaf] for leaf, value in want.items()
               if len(leaves.get(leaf, [])) != 1 or leaves[leaf][0][1] != value}
    dupes = {leaf: hits for leaf, hits in leaves.items() if len(hits) > 1}
    allowed = set(want) | {YAML_KEY_BY_FLAG[f] for f in FORM_FIXED_FLAGS}
    extra = {leaf: hits for leaf, hits in leaves.items() if leaf not in allowed}
    served = lane(name)["served_id"] if name in LANES else {
        "radiance": SERVED_ID, Q27_APP_NAME: Q27_SERVED_ID,
    }[name]
    absent_flags = ABSENT_FLAGS_BY_LANE.get(name, ABSENT_FLAGS)
    absent = {flag.lstrip("-"): hits for flag in absent_flags
              for leaf, hits in leaves.items() if leaf == flag.lstrip("-")}
    return {"missing": missing, "dupes": dupes, "extra": extra, "absent": absent,
            "models_keys": models_keys, "served": served, "leaves": leaves}


def config_leaf_paths(cfg) -> dict:
    """Flat {path: value} over the config with the models entry name folded to
    `<ID>` — the anti-duplication diff's normalized view (C03: the two TP2
    lanes differ ONLY by kv value + identity; identity paths fold away, so the
    ONLY surviving delta may be the kv-cache-dtype value).

    The fold happens at WALK time, where the served id IS the dict key — a
    join-then-re-split fold mis-parses our ids (qwen3.8-* CONTAIN dots), left
    the identity path unfolded on both sides, and made the flip-to-i8
    falsification vacuous (cf-161 C03 repair: no shared keys, no bite)."""
    out: dict[str, str] = {}

    def walk(node, path):
        if isinstance(node, dict):
            for k, v in node.items():
                if path == "models":
                    here = "models.<ID>"   # k is the served id — folded, never path-joined
                else:
                    here = f"{path}.{k}" if path else str(k)
                if isinstance(v, (dict, list)):
                    walk(v, here)
                else:
                    out[here] = _norm(v)
        elif isinstance(node, list):
            for i, v in enumerate(node):
                walk(v, f"{path}[{i}]")

    walk(cfg, "")
    return out


def tp2_variant_diff() -> dict:
    """C03 AC2/Tests (owner 2026-11-30): render BOTH q27-TP2 variants and diff
    the folded leaf maps. Allowed delta set: EXACTLY the kv-cache-dtype path —
    the lane-identity fields (served id, model path, pool names) fold away or
    are legitimately shared (both variants serve the same pack from the same
    PVC). Any other divergence is a duplicated profile block or a per-lane kv
    arm in the chart FORM — the class the anti-duplication criterion refuses."""
    base = config_leaf_paths(lane_rendered_config(Q27_TP2_APP_NAME)["cfg"])
    var = config_leaf_paths(lane_rendered_config(Q27_I4R_APP_NAME)["cfg"])
    only_base = {p: v for p, v in base.items() if p not in var}
    only_var = {p: v for p, v in var.items() if p not in base}
    value_deltas = {p: (base[p], var[p]) for p in base if p in var and base[p] != var[p]}
    return {"only_base": only_base, "only_var": only_var, "value_deltas": value_deltas,
            "kv_paths": {p for p in set(base) | set(var) if p.split(".")[-1] == "kv-cache-dtype"}}


# --- cf-161 REWORK (2026-12-01): the two FLASH siblings, TEST-authored constants --
# chunks/C03.md + C04.md Tests assign these blocks and the lane evidence to the
# test session (D13 single source: dev conforms services/gpu/prod/values.yaml to
# the constants and evidence files, never the reverse). Constants ONLY, by
# design: the lane registry (LANES, COMPOSITION_LANES, LANE_KV_AUTHORED,
# LANE_POOL_CLAIM, LANE_CONTEXT, RESTING_RADIANCE_LANES) is the fleet-total
# authority the lane chunks move in their own commits (DECISIONS D12's
# authority map, 5->6 at C03 and 6->7 at C04) — a spec entry landing before its
# values block would redden every parameterized leg at once instead of only the
# lane's own, breaking the every-intermediate-commit-green law.
# [cf-161 C03: the I4R_* block moved above LANES — the registry entry
#  reads it; this site keeps the C04 sibling and the pair laws.]

# [cf-161 C04: the LONGCTX_* block moved above LANES — the registry entry
#  reads it, exactly as the I4R_* block moved at C03. This site keeps the
#  pair laws — the fold diff and the per-pair delta data below.]


# The anti-duplication fold law as DATA (C04 task: "the set is DATA in the
# testlib, not an `if lane ==` branch"). One entry per fn-derived sibling pair:
# which VALUE leaves may delta after identity folding (config_leaf_paths folds
# the models.<ID> entry key), and which leaves may exist on the variant side
# ONLY (a present-vs-absent rope byte is structural, never a value delta).
# A fifth leaf on any pair is a duplicated profile block or a smuggled per-lane arm.
FLASH_PAIR_LAW = {
    # "authored" = the ruled authored-difference count of the pair INCLUDING
    # the folded identity (AC1: q27 3 / radiance-i4r 2 / radiance-long-context
    # 4). [2026-12-02 owner ruling, dated: radiance-i4r moves 2 -> 3 with its
    # ruled seqs delta (12 at that ruling, 20 since [2026-12-03, D26]; the
    # authored COUNT this data carries is unaffected by the raise) — see the
    # row and fifth_plant below.] The original TP2
    # pair joins the data at C04 so ONE generalized leg
    # walks every sibling pair — the set stays DATA, never an `if lane ==`
    # branch, and a fifth leaf on any pair still reddens.
    (Q27_APP_NAME, Q27_TP2_APP_NAME): {"value_leaves": {"tp", "model"},
                                       "added_leaves": {"tp-wire"}, "authored": 4,
                                       # [2026-12-08 cf-161 D40, dated — the pair-
                                       # law DATA moves because ONE member moved:
                                       # the owner pack swap retargets radiance-q27
                                       # to the iq8r-v4 file while radiance-q27-tp2
                                       # keeps the iq8r-dflash file (the ruling
                                       # names the q27 block; the trio move is a
                                       # later wave). So the rendered --model leaf
                                       # is now a genuine value delta for this pair
                                       # — the model joins value_leaves and authored
                                       # moves 3 -> 4 (moved {tp, model} + added
                                       # {tp-wire} + folded identity). This is DATA
                                       # (the pair genuinely differs on model now),
                                       # not a weakened check: a planted ctx or kv
                                       # move is still outside this declared set.]
                                       # [2026-12-08 cf-161 D43, dated — the q27
                                       # member moved its pack again (iq8r-v4 ->
                                       # iq4r-l-v4) while this sibling kept the
                                       # dflash file, so the row's shape is
                                       # unchanged: {tp, model} value leaves, one
                                       # added leaf, authored 4. The model leaf
                                       # stays a delta by the SAME mechanism, and
                                       # the leg compares rendered values, so the
                                       # new byte needs no data move here.]
                                       },
    # [2026-12-02 owner ruling, dated]: the lane authors RADIANCE_MAX_NUM_SEQS
    # 12, 20 since [2026-12-03, D26: the session-cap ruling], so max-num-seqs
    # joins this pair's value leaves and the authored
    # count moves 2 -> 3. fifth_plant: planted seqs is now INSIDE the declared
    # set, so this pair's smuggled-axis tooth plants the context axis the pair
    # does not own (the same class test_i4r_acceptance plants per pair).
    # [2026-12-05 owner ruling D33, dated — the SAME data channel the 2026-12-02
    # seqs move rode]: the RAM-ngram ruling makes i4r author --ngram-placement
    # ram while fn keeps the fallback disk, so ngram-placement joins this pair's
    # VALUE leaves and the authored count moves 3 -> 4. fifth_plant unchanged:
    # the ctx axis stays OUTSIDE every declared set of this pair, so the
    # smuggled-axis tooth keeps biting (the now-declared ngram leaf is the ruling;
    # a planted ram on any pair that does NOT declare it still reddens).
    # [2026-12-05 owner ruling D34, dated — the row re-unifies seqs]: the owner
    # capacity ruling moves i4r seqs back to the fallback 8, and the fold diffs
    # RENDERED VALUES (the leaf vanishes when 8 == 8) — max-num-seqs LEAVES the
    # value-leaf set and authored moves 4 -> 3. The 12/20 wordings above and at
    # the constant are the labeled RECORD of those rulings, never live data; a
    # seqs value off 8 is now an undeclared leaf and reddens the fold.
    # [2026-12-05 owner ruling D35, dated — the leaf RE-FORMS]: the capacity cap
    # authors seqs 4 (< fallback, env back per ENV_DEFAULTED), so fn 8 <-> i4r 4
    # is a rendered value delta again — max-num-seqs RE-JOINS the value leaves
    # and authored moves 3 -> 4. The 3 of D34 is era. fifth_plant unchanged:
    # the ctx axis stays outside every declared set of this pair.
    # [2026-12-06 cf-161 D37, dated: the leaf stays declared — the digit rides
    # the constant (fn 8 <-> i4r 3), the leaf set and the authored count are
    # unchanged, and the "seqs 4" wording above is the D35-era print.]
    ("radiance", I4R_APP_NAME): {"value_leaves": {"kv-cache-dtype", "max-num-seqs",
                                                  "ngram-placement"},
                                 "added_leaves": set(), "authored": 4,
                                 "fifth_plant": (ENV_PREFIX + "MAX_MODEL_LEN", str(LONGCTX_CTX))},
    # [2026-12-05 owner ruling D35, dated]: seqs 4 authored (capacity cap) —
    # max-num-seqs JOINS this pair's value leaves (fn 8 <-> lc 4); authored
    # moves 4 -> 5. The rope byte stays the ONLY added (structural) leaf.
    # [2026-12-05 owner ruling D36, dated — the SAME data channel the D33 move
    # on the i4r row rode]: the RAM-ngram ruling authors --ngram-placement ram
    # on the depth lane while fn keeps the fallback disk, so ngram-placement
    # JOINS this pair's value leaves and authored moves 5 -> 6 — the count law
    # authored = len(moved) + len(added) + 1 (identity) reads 4 + 1 + 1.
    # fifth_plant RE-FORGED (U-40): this row's ngram-ram plant became DECLARED
    # data the moment the ruling landed, so the smuggled-axis tooth moves to
    # the host-pool axis — the fleet's most frozen knob (24576 family-wide;
    # "Host pool 24576 ... UNTOUCHED per ruling" recites at every D32/D33/D36
    # bracket; no ruling has ever let a TP2 lane author its own pool), planted
    # at 43000 — the pool byte the TP1 sibling radiance-flash-TP1 rides, so
    # the plant is a real smuggle shape, and the pair declares no pool leaf on
    # either side, so it lands OUTSIDE the value set exactly as the ngram
    # plant did pre-D36 (ctx stays unusable here: the pair DECLARES it).
    # [2026-12-06 cf-161 D37, dated: the seqs digit rides the constant — fn 8
    # <-> lc 3 now; the leaf set, the authored count (6) and the re-forged
    # fifth_plant are unchanged, and the "seqs 4" wording above is the
    # D35-era print.]
    # [2026-12-06 owner ruling D38, dated — the SAME data channel the D36 ngram
    # move on this row rode]: the park-tier raise authors --prefix-cache-mib
    # 30720 on the depth lane while fn keeps the fleet 16384, so prefix-cache-mib
    # JOINS this pair's value leaves and authored moves 6 -> 7 — the count law
    # authored = len(moved) + len(added) + 1 (identity) reads 5 + 1 + 1. This is
    # DATA only: no `if lane ==` branch, the row STRUCTURE bytes are untouched.
    # fn <-> radiance-i4r stays UNTOUCHED (both tiers 16384 — the raise is lc-only
    # by ruling). fifth_plant NOT re-forged (U-40 rationale moved in-place, see
    # below): the pool axis is still the most-frozen byte strictly outside this
    # pair's declared sets.
    ("radiance", LONGCTX_APP_NAME): {"value_leaves": {"kv-cache-dtype", "max-model-len",
                                                      "max-num-seqs", "ngram-placement",
                                                      "prefix-cache-mib"},
                                     "added_leaves": {"rope-scaling"}, "authored": 7,
                                     # the pair declares no host-pool axis (both members
                                     # compose the family 24576) — a planted pool move is
                                     # the smuggled-axis tooth since D36 (was: ngram ram,
                                     # which D36 RULED into the declared set). [2026-12-06
                                     # D38 rationale, dated: the prefix-cache tier moved
                                     # INTO the declared set this ruling (fn 16384 <-> lc
                                     # 30720), so planting it would collide with real
                                     # authored state, not smuggle; the host pool stays the
                                     # most-frozen byte outside every set — 24576 family-wide,
                                     # no ruling has ever let a lane author its own pool —
                                     # so the axis stays 43000 (the TP1 sibling's real byte).]
                                     "fifth_plant": (ENV_PREFIX + "HOST_POOL_MIB", "43000")},
    (Q27_TP2_APP_NAME, Q27_I4R_APP_NAME): {"value_leaves": {"kv-cache-dtype"},
                                           "added_leaves": set(), "authored": 2},
    # [2026-12-10 cf-161 D55 owner rulings, dated: the qwen4 TP pair joins as DATA,
    # mirroring the (q27, q27-TP2) row's shape — same family at two ranks, the
    # tp-wire the only structurally ADDED leaf (the TP2 family grammar). The
    # family-shaped pair is NOT family-identical: the 16-bit n-gram ruling is
    # pack-domain (model), the pair geometry prices the window (max-model-len),
    # the D54/D55 session rulings differ per card shape (max-num-seqs 12 vs 16),
    # and drafting stands ON here but OFF on the W7900 sibling (num-speculative-
    # tokens 0 vs 3, the libr3d/libr4d row-availability split, RESEARCH ROUNDS
    # 12/19) — five moved value leaves + one added + the folded identity = 7.
    # fifth_plant: this pair DECLARES the seqs axis, so the DEFAULT seqs plant
    # would be a declared leaf and the tooth would not bite (the fn rows' D36
    # lesson, same mechanism); the plant moves the KV class to i8 — the fleet's
    # other ruled trunk byte, identical (i4r) on both qwen4 members and undeclared
    # by this pair, so a planted per-lane kv move lands outside the declared set
    # exactly like a smuggled profile would.]
    # [2026-12-10 cf-161 D55a owner ruling, dated — the row's DATA moves one step:
    # "Ok, I don't want ANY i5 or i6 or 8" (scoped "just meant for 435") reverted
    # the tp2 pack to the q435 lane's OWN file, so the twins now SHARE the pack and
    # the model leaf no longer diffs — model LEAVES value_leaves and the authored
    # count follows the row's own grammar: 4 moved (tp, ctx, seqs, spec) + 1 added
    # (tp-wire) + the folded identity = 6. This is now the fleet's pair whose twins
    # share BOTH the pack AND the KV class (i4r on both, undeclared) — the pack-
    # share makes its fold the strictest twin test in the file: everything the pair
    # declares is serve-shape, nothing is identity-by-pack. fifth_plant unchanged
    # and STILL bites: the KV axis remains outside every declared set of this row.]
    # [2026-12-13 owner ruling D-P39, dated — THE ROW'S DATA MOVES BECAUSE ONE MEMBER
    # MOVED: the q435-tp2 serve face rises to the native 1048576, so the twins now render
    # the SAME --max-model-len — the ctx leaf VANISHES from the fold (rendered values, the
    # D34 mechanism). value_leaves drops max-model-len and the authored count follows the
    # row's own grammar: 3 moved (tp, seqs, spec) + 1 added (tp-wire) + the folded identity
    # = 5, the swift pair's shape exactly (that row's 2026-12-12 note — "a q435-pair leaf
    # only because that TP2 shipped the 262144 family figure" — is now history for both
    # pairs). fifth_plant unchanged and STILL bites: the KV axis remains outside every
    # declared set of this row.]
    (Q435_APP_NAME, Q435_TP2_APP_NAME): {"value_leaves": {"tp", "max-num-seqs",
                                                          "num-speculative-tokens"},
                                         "added_leaves": {"tp-wire"}, "authored": 5,
                                         "fifth_plant": (ENV_KV_CACHE_DTYPE, "i8")},
    # [2026-12-12 cf-255 owner batched-round answers, dated: the Swift PAIR joins as
    # DATA, mirroring the q435 TP pair's shape — same finetune family at two ranks,
    # the tp-wire the only structurally ADDED leaf (the TP2 family grammar). The pair
    # is NOT q435-identical on the ctx axis: the owner's 1M-on-both ruling puts BOTH
    # members at 1048576, so max-model-len does NOT diff (it was a q435-pair value
    # leaf only because that TP2 shipped the 262144 family figure). The moved leaves
    # are therefore three — tp (1->2), max-num-seqs (12->16, the D54/D55 session
    # rulings), num-speculative-tokens (0->3, drafting ON) — plus the added tp-wire
    # plus the folded identity = 5. The twins SHARE the djeddyau pack byte-for-byte
    # (shared marker, the D55a pack-share idiom), so the model leaf does not diff
    # either — this is the fleet's strictest twin test: everything declared is
    # serve-shape, nothing is identity-by-pack. fifth_plant: the pair DECLARES the
    # seqs axis, so the default seqs plant would not bite; the plant moves the KV
    # class to i8 — identical (i4r) on both members and undeclared by this pair, so a
    # planted per-lane kv move lands outside the declared set exactly like a smuggled
    # profile would.]
    # [2026-12-14 cf-269 AD-269, dated — the SAME data channel the D38 fn<->long-context
    # move rode: the swift-tp2 park-tier raise (16384 -> 32768) makes --prefix-cache-mib a
    # MOVED leaf of the pair (TP1 keeps 16384), so prefix-cache-mib JOINS this row's value
    # leaves and authored moves 5 -> 6 — the count law authored = len(moved) + len(added) + 1
    # (identity) reads 4 + 1 + 1. This is DATA only: no `if lane ==` branch, the row's
    # structure bytes are untouched. The twins still SHARE the pack and KV class, so the
    # model leaf does not diff.]
    (SWIFT_APP_NAME, SWIFT_TP2_APP_NAME): {"value_leaves": {"tp", "max-num-seqs",
                                                            "num-speculative-tokens",
                                                            "prefix-cache-mib"},
                                           "added_leaves": {"tp-wire"}, "authored": 6,
                                           "fifth_plant": (ENV_KV_CACHE_DTYPE, "i8")},
}


def pair_fold_diff(base_lane: str, var_lane: str, var_env: dict | None = None) -> dict:
    """Identity-folded rendered-config diff between any pair of releases — the
    generalized home of the tp2_variant_diff shape (that leg predates the flash
    pairs and keeps its own history). env_over plants on the VARIANT side only,
    the falsification teeth's temp-edit channel (never the tree)."""
    base = config_leaf_paths(lane_rendered_config(base_lane)["cfg"])
    var = config_leaf_paths(lane_rendered_config(var_lane, env_over=var_env)["cfg"])
    only_base = {p: v for p, v in base.items() if p not in var}
    only_var = {p: v for p, v in var.items() if p not in base}
    value_deltas = {p: (base[p], var[p]) for p in base if p in var and base[p] != var[p]}
    return {"only_base": only_base, "only_var": only_var, "value_deltas": value_deltas}


# --- cf-161 C02: the lane PROSE reader ----------------------------------------
# chunks/C02.md Tasks — the reader half of the prose-authority guard. This is
# a READER, never a second authority: it extracts CLAIMS from the lane headers
# in services/gpu/prod/values.yaml and carries NO expected values (the
# comparison against LANE_POOL_CLAIM / LANE_KV_AUTHORED / lane_context() / the
# catalog rows lives in test_lane_prose_authority.py). Extract generously and
# refuse narrowly: an unparseable sentence is not a claim; a lane with NO
# parseable claim is the refusal (that leg, not this reader, makes silence
# red — D49).
_PROSE_POOL_RE = re.compile(r"amd\.com/gpu-[A-Za-z0-9][A-Za-z0-9-]*")
_PROSE_CTX_RE = re.compile(r"\b\d{6}\b")
_PROSE_RUNGS_RE = re.compile(r"\b(\d{1,2})\s*/\s*(\d{1,2})\s*/\s*(\d{1,2})\b")
_PROSE_KV_SENT_RE = re.compile(r"(?i)(\bkv\b|\bcache\b|kv_cache|kv-cache)")
_PROSE_CTX_SENT_RE = re.compile(r"(?i)\b(context|window|max[- ]model[- ]len|ctx)\b")
_PROSE_RUNGS_SENT_RE = re.compile(r"(?i)\b(rungs?\b|ladder|priority|queue|urgent|cheap)")
# The dtype vocabulary the claim reader recognizes (the required-input values
# a lane header may state beside a kv word). Word-boundary matched, so pack
# names like iq8r-dflash never claim.
_PROSE_DTYPE_WORDS = ("i8", "i6r", "i4r", "bf16")
# The hyphen in the lookarounds keeps a LANE NAME (radiance-q27-i4r) from
# claiming its sibling's dtype: only a standalone dtype token is a claim.
_PROSE_DTYPE_RES = {d: re.compile(rf"(?<![\w.\-]){re.escape(d)}(?![\w.\-])") for d in _PROSE_DTYPE_WORDS}


def prose_words(*words: str) -> re.Pattern:
    """ONE tolerant phrase builder for the whole prose guard (the house builder
    is phrased() in tests/pipeline-models/surface.sh — bash, not importable
    here; the chart libs only carry re.escape matchers, so this is the python
    twin): re.escape per word, joined on \\s+, case-insensitive. Every guard
    leg matches through this helper — no per-leg regex, no second builder."""
    return re.compile(r"\s+".join(re.escape(w) for w in words), re.IGNORECASE)


def _prose_sentences(text: str) -> list[str]:
    """Sentence split for header prose: whitespace is flattened first (headers
    wrap mid-sentence), then split after . and ; — the two terminators the
    lane headers actually use."""
    flat = re.sub(r"\s+", " ", text).strip()
    return [s.strip() for s in re.split(r"(?<=[.;])\s+", flat) if s.strip()]


def _values_lines(values_text: str | None = None) -> list[str]:
    return (SERVICE_VALUES.read_text() if values_text is None
            else values_text).splitlines()


def _lane_key_line(lines: list[str], lane: str) -> int:
    key = re.compile(r"^" + re.escape(lane) + r":")
    hits = [i for i, ln in enumerate(lines) if key.match(ln)]
    assert len(hits) == 1, (
        f"prose reader: {lane!r} top-level key found {len(hits)}x in "
        "services/gpu/prod/values.yaml — the guard binds exactly one lane block"
    )
    return hits[0]


def lane_block_bounds(lane: str, values_text: str | None = None) -> tuple[int, int]:
    """(first, past-the-last) line indices of the lane's OWN block window.
    The window ends where the NEXT top-level key's header begins — the same
    contiguous comment run lane_header_text claims — so a lane's block never
    swallows its neighbour's header (cf-161 C04 bleed ruling: the old window
    ran to the next KEY line, which read the next lane's whole header comment
    as part of this lane's block; the ban on rotary tokens inside the i4r
    header was the era's safeguard, this bound is the permanent fix). The
    file's last top-level key runs to EOF by definition."""
    lines = _values_lines(values_text)
    start = _lane_key_line(lines, lane)
    nxt = re.compile(r"^[^\s#]")
    key = len(lines)
    for i in range(start + 1, len(lines)):
        if nxt.match(lines[i]):
            key = i
            break
    end = key
    while end > start + 1 and (lines[end - 1].strip() == "" or lines[end - 1].lstrip().startswith("#")):
        end -= 1
    return start, end


def lane_block_text(lane: str, values_text: str | None = None) -> str:
    """The lane's whole block: key line through the lane's last own line —
    comments included, the NEXT lane's header comment EXCLUDED (see
    lane_block_bounds for why that half is law). Reads DATA (the env lines the
    receipt fixture asks about); the CLAIM reader below reads the header only."""
    start, end = lane_block_bounds(lane, values_text)
    return "\n".join(_values_lines(values_text)[start:end])


def lane_header_text(lane: str, values_text: str | None = None) -> str:
    """The lane's HEADER: the contiguous comment lines above the block key
    plus the in-block header paragraphs (comments between the key and its
    first content line) — chunks/C02.md's claim surface, exactly."""
    lines = _values_lines(values_text)
    start = _lane_key_line(lines, lane)
    top = start
    while top > 0:
        prev = lines[top - 1]
        if prev.strip() == "" or prev.lstrip().startswith("#"):
            top -= 1
            continue
        break
    inner = []
    i = start + 1
    while i < len(lines):
        ln = lines[i]
        if ln.strip() == "" or ln.lstrip().startswith("#"):
            inner.append(ln)
            i += 1
            continue
        break
    return "\n".join(lines[top:start] + [lines[start]] + inner)


_LANE_SERVED_IDS = {
    "radiance": SERVED_ID,
    Q27_APP_NAME: Q27_SERVED_ID,
    **{lane: spec["served_id"] for lane, spec in LANES.items()},
    # Test-authored names for the lanes that have not landed yet (C03/C04):
    # the prose guard and the rung teeth must be able to speak of the
    # UNROUTED state before a spec entry exists — that is the state C03
    # ships. A landed lane keeps its registry entry; these two lines are
    # then redundant by value, not in conflict with it.
    I4R_APP_NAME: I4R_SERVED_ID,
    LONGCTX_APP_NAME: LONGCTX_SERVED_ID,
}


def _lane_alias_res() -> dict[str, re.Pattern]:
    """One token-guarded matcher per lane: app name, served id, and (fn only)
    the house alias `fn`. The guards stop radiance from matching inside
    radiance-q27-i4r (and the base ids from matching inside the -i4r/-tp2
    ids), so a sentence names exactly the lanes it spells. Registry-fed: a
    lane that joins ALL_LANE_NAMES joins the alias set with it — there is no
    second list to forget when C03/C04 land the flash siblings."""
    aliases = {}
    for lane in ALL_LANE_NAMES:
        names = {lane, _LANE_SERVED_IDS[lane]}
        if lane == "radiance":
            names.add("fn")
        alts = "|".join(re.escape(x) for x in sorted(names, key=len, reverse=True))
        aliases[lane] = re.compile(rf"(?<![\w.\-])(?:{alts})(?![\w.\-])", re.IGNORECASE)
    return aliases


def lane_prose_claim_sentences(lane: str, values_text: str | None = None) -> list[dict]:
    """Sentence-scoped claims from the lane header. Each entry: sentence text,
    the pool/kv/ctx/rungs claims that sentence makes, and which OTHER lanes
    the sentence names. Pair prose that states a sibling's values must NAME
    the sibling (the house prose law this reader enforces mechanically): a
    claim in a sentence naming no other lane binds to THIS lane alone."""
    header = lane_header_text(lane, values_text)
    others = {l: rx for l, rx in _lane_alias_res().items() if l != lane}
    out = []
    for sentence in _prose_sentences(header):
        pool = set(_PROSE_POOL_RE.findall(sentence))
        kv = set()
        ctx = set()
        rungs = []
        if _PROSE_KV_SENT_RE.search(sentence):
            kv = {d for d, rx in _PROSE_DTYPE_RES.items() if rx.search(sentence)}
        if _PROSE_CTX_SENT_RE.search(sentence):
            ctx = {int(m) for m in _PROSE_CTX_RE.findall(sentence)}
        if _PROSE_RUNGS_SENT_RE.search(sentence):
            rungs = [tuple(int(x) for x in m) for m in _PROSE_RUNGS_RE.findall(sentence)]
        named = {l for l, rx in others.items() if rx.search(sentence)}
        if pool or kv or ctx or rungs:
            out.append({"sentence": sentence, "pool": pool, "kv": kv,
                        "ctx": ctx, "rungs": rungs, "lanes_named": named})
    return out


def lane_prose_claims(lane: str, values_text: str | None = None) -> dict:
    """CLAIMS extracted from the lane header, bucketed by attribution — a
    READER, never an adjudication (the comparison lives in the guard legs).
    own: claims from sentences naming no other lane (fully bound to this
    lane); shared: the per-sentence entries naming at least one sibling (the
    leg checks every claim there against the union of this lane's and the
    named lanes' authorities). Generous extraction, no expected values here:
    an unparseable sentence is not a claim; a header with zero claim
    sentences is the refusal that the (a) leg makes red — D49."""
    sentences = lane_prose_claim_sentences(lane, values_text)
    own = {"pool": set(), "kv": set(), "ctx": set(), "rungs": []}
    shared = []
    for s in sentences:
        if s["lanes_named"]:
            shared.append(s)
            continue
        own["pool"] |= s["pool"]
        own["kv"] |= s["kv"]
        own["ctx"] |= s["ctx"]
        own["rungs"] += s["rungs"]
    return {"own": own, "shared": shared, "sentences": sentences}


# --- cf-161 C02: the catalog reader the prose guard binds rung claims to -----
# The rung authority is the live catalog in .opencode/opencode.jsonc (the same
# file tests/pipeline-models/surface.sh and the llama-swap suite read). The
# comment stripper is a duplicate of the llama-swap suite's on purpose: the
# two suites share no helper (C02 Notes law), and the radiance suite must not
# import across test dirs. Semantics identical: comments stripped OUTSIDE
# strings, then json.loads.
_OPENCODE_JSONC = REPO_ROOT / ".opencode" / "opencode.jsonc"


def _strip_jsonc_comments(text: str) -> str:
    out: list[str] = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            out.append(c)
            i += 1
            while i < n:
                out.append(text[i])
                if text[i] == "\\" and i + 1 < n:
                    out.append(text[i + 1])
                    i += 2
                    continue
                if text[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            end = text.find("\n", i)
            i = n if end == -1 else end
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            end = text.find("*/", i + 2)
            i = n if end == -1 else end + 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def catalog_rows() -> dict:
    doc = json.loads(_strip_jsonc_comments(_OPENCODE_JSONC.read_text()))
    models = ((doc.get("providers") or {}).get("gpu-ai") or {}).get("models")
    assert isinstance(models, dict) and models, "providers.gpu-ai.models missing or empty"
    return models


def lane_catalog_trio(lane: str) -> tuple[int, int, int] | None:
    """The lane's (urgent, default, low) body.priority triple from the live
    catalog rows, or None when the catalog carries no row for the lane's
    served id — the UNROUTED state (C03 ships radiance-i4r exactly there).
    Half-trios (base row present, a variant missing) are drift, not None."""
    rows = catalog_rows()
    served = _LANE_SERVED_IDS[lane]
    if served not in rows:
        return None
    want = (served + "-urgent", served, served + "-low")
    missing = [k for k in want if k not in rows]
    assert not missing, (
        f"catalog trio incomplete for {served}: {missing} missing — a half-trio is drift, "
        "not an unrouted lane"
    )
    return tuple(int(rows[k]["body"]["priority"]) for k in want)
