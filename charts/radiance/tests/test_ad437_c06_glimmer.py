# AD-437 C06 glimmer-lanes contract (agent-test, 2026-12-21).
#
# Grades the two parked glimmer releases (Q1: Muse Glimmer 1.5 community
# packs, window 1048576 FILLED on both lanes) in the gpu roster + lane
# subtrees, their litellm lane rows, and the radiance testlib constants.
# [AD-437 C16 re-status, dated 2026-12-22: C15 LANDED (2980f8f98, DECISIONS
# :54-:56) — the park-shape/MTP/placeholder arms flipped per the R2 recipe:
# q8 replicas 1 / q4 0 pair-ramp, drafter 15 both lanes, lfsShas filled with
# the re-grounded card oids [R11][R12]. No placeholder survives on the glimmer
# pair; the swift-flash marked holes belong to the pack-builder leg.]
#
# RDNA3 wall (RESEARCH §5, DECISIONS): both lanes claim amd.com/gpu-r9700
# ONLY — a W7900 claim is a boot-time failure class until Radiance PRs
# #1442/#1443 merge, so the no-W7900 arm is a real pin, not a style note.
# [AD-519 C04: the spellbreak lane joins the census parked at replicas 0
# with the build: class (pack: None) — its pack is built at boot from the
# pinned GGUF, no fetch: sub-map.]

from __future__ import annotations

import re
import subprocess
from functools import lru_cache
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).resolve().parents[3]
GPU_VALUES = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
LITELLM_VALUES = REPO_ROOT / "charts" / "litellm" / "values.yaml"
TESTLIB = REPO_ROOT / "charts" / "radiance" / "tests" / "radiance_testlib.py"

WINDOW = "1048576"  # Q1 ruling — the 1.5-native window; FILLED, never a guess

LANES = {
    "radiance-glimmer-q4-tp2": {
        "served": "muse-glimmer-30b-i4r",
        "kv": "i8",
        "pack": "Muse-Glimmer-1.5-30B-IQ4R",
        "litellm_row": "lane:glimmer-q4-tp2-1m",
    },
    "radiance-glimmer-q8-tp2": {
        "served": "muse-glimmer-30b-i8",
        "kv": "i8",
        "pack": "Muse-Glimmer-1.5-30B-IQ8R",
        "litellm_row": "lane:glimmer-q8-tp2-1m",
    },
    # [AD-519 C04: the spellbreak lane joins the census PARKED — pack: None
    # now marks the build: class (boot-built from the pinned GGUF), not an
    # unbuilt pack: no fetch: sub-map, the real output path, no PLACEHOLDER.]
    "radiance-glimmer-spellbreak-tp2": {
        "served": "muse-glimmer-30b-spellbreak",
        "kv": "i8",
        "pack": None,
        "litellm_row": "lane:glimmer-spellbreak-tp2-1m",
    },
}


@lru_cache(maxsize=1)
def doc():
    return yaml.safe_load(GPU_VALUES.read_text())


def lane_env(lane):
    # [AD-437 C29, dated 2026-12-23: glimmer-q4-tp2 converted to the C27
    # `models:` list — its serving bytes now live on the primary fleet
    # entry, not the container env list. q8 stays single-entry.]
    entries = (doc()[lane].get("app-template") or {}).get("models")
    if isinstance(entries, list) and entries:
        return {k: str(v) for k, v in entries[0].items() if str(k).startswith("RADIANCE_")}
    env = doc()[lane]["app-template"]["controllers"]["radiance"]["containers"]["radiance"]["env"]
    return {e["name"]: e["value"] for e in env}


def lane_fetch(lane):
    """The primary entry's fetch sub-map on a fleet lane, else radianceFetch."""
    entries = (doc()[lane].get("app-template") or {}).get("models")
    if isinstance(entries, list) and entries:
        return entries[0].get("fetch") or {}
    return doc()[lane]["app-template"]["radianceFetch"]


def lane_block_text(lane):
    lines = GPU_VALUES.read_text().splitlines()
    start = next(i for i, l in enumerate(lines) if l.startswith(f"{lane}:"))
    end = next((i for i in range(start + 1, len(lines))
                if re.match(r"^[A-Za-z][\w-]*:", lines[i])), len(lines))
    return "\n".join(lines[start:end])


def resources(lane):
    return doc()[lane]["app-template"]["controllers"]["radiance"]["containers"]["radiance"]["resources"]


@pytest.mark.parametrize("lane", sorted(LANES))
def test_ac2_roster_and_park_shape(lane):
    """AC2: roster entry with the radiance chart override; replicas per
    the AD-441 flip (q4 UP at 1, q8 parked at 0)."""
    entry = doc()["charts"][lane]
    assert entry.get("chart") == "radiance", f"{lane} roster lacks chart: radiance"
    assert entry.get("namespace") == "default", f"{lane} roster left the default namespace"
    assert entry.get("ServerSideApply") == "false", f"{lane} roster lost SSA-false"
    ctrl = doc()[lane]["app-template"]["controllers"]["radiance"]
    # [AD-441 C02, dated 2026-12-22: the owner hand-flipped live to verify
    # (q4 replicas 1, q8 replicas 0) and git catches up — q4 is the UP
    # lane (Medium order: 1), q8 rests at 0. The r9700 pool stays
    # pair-exclusive, so exactly one of the pair is at 1.]
    want_replicas = 1 if lane == "radiance-glimmer-q4-tp2" else 0
    assert ctrl["replicas"] == want_replicas, (
        f"{lane} replicas {ctrl['replicas']}, want {want_replicas} (AD-441 q4-up/q8-rest flip)")


@pytest.mark.parametrize("lane", sorted(LANES))
def test_ac2_gpu_claim_r9700_only(lane):
    """AC2: both cards of the TP2 claim are amd.com/gpu-r9700; NO W7900
    anywhere in the lane block (the RDNA3 wall makes it a boot-failure class)."""
    for map_name in ("requests", "limits"):
        r = resources(lane)[map_name]
        assert r.get("amd.com/gpu-r9700") == "2", \
            f"{lane} {map_name} does not claim 2x r9700: {r}"
    # Comment lines document history (C29's rider names the W7900 fleet
    # ming left); the ban grades authored bytes, so comments are dropped
    # before the scan — the resource maps above are the claim itself.
    authored = "\n".join(ln for ln in lane_block_text(lane).splitlines()
                        if not ln.lstrip().startswith("#"))
    assert "w7900" not in authored.lower(), \
        f"{lane} subtree names a W7900 claim — the RDNA3 wall forbids it"


@pytest.mark.parametrize("lane", sorted(LANES))
def test_ac4_kv_dtype_and_served_id(lane):
    """AC4: both lanes serve i8 KV (ROUND 6 follow-up: i4r refused at boot
    on q4); the q4/q8 distinction is the pack quant — IQ4R vs IQ8R; served
    ids per DECISIONS (dtype-rides-the-served-id precedent)."""
    want = LANES[lane]
    env = lane_env(lane)
    assert env["RADIANCE_KV_CACHE_DTYPE"] == want["kv"], f"{lane} KV dtype drift"
    assert env["RADIANCE_SERVED_ID"] == want["served"], f"{lane} served id drift"
    assert env["RADIANCE_TP"] == "2", f"{lane} must be TP2"
    # [AD-437 C15/C16, dated: Q7 drafter OFF superseded by RQ7 (DECISIONS :56) —
    # the DFlash2 drafter runs at 15 on both lanes (every published measurement
    # used 15; C06's authored 0 diverged from the tested shape).]
    assert env["RADIANCE_NUM_SPECULATIVE_TOKENS"] == "15", \
        f"{lane} drafter {env['RADIANCE_NUM_SPECULATIVE_TOKENS']!r}, want 15 (RQ7, RESEARCH R2 [R11][R12])"
    fetch = lane_fetch(lane)
    if want["pack"] is None:
        # [AD-519 C05: build: class — no fetch: sub-map at all; the pinned
        # safetensors facts (HF tree API LFS table) and the real output
        # path are the pin. The GGUF pin retired with the GGUF path:
        # both --quant probes fail on gguf_ftype_15 (DECISIONS
        # 2026-12-28), so the build sources the merged BF16 checkpoint
        # through the chart-owned recipe instead.]
        assert fetch == {}, f"{lane} build: lane still carries a fetch sub-map: {fetch}"
        entry = doc()[lane]["app-template"]["models"][0]
        build = entry["build"]
        assert build["arch"] == "museglimmer"
        assert build["recipe"] == "museglimmer-ct-spellbreak"
        assert build["kvCacheDtype"] == "i8"
        assert build["maxCtx"] == "1048576"
        assert build["output"] == entry["RADIANCE_MODEL_PATH"] == \
            "/models/radiance/muse-glimmer-30b-spellbreak-museglimmer-ct.rad"
        assert len(build["safetensors"]) == 12
        assert build["safetensors"][0]["sha256"] == \
            "92cbecd24438599fc8600ded73eb185ed89abc1dc4fb92d8613cbc9ae98bdcb9"
        assert build["safetensors"][0]["size"] == "2689663104"
        assert build["safetensors"][-1]["sha256"] == \
            "68cc6443d86514da71439eb6e6cc2a320f34600d2c903b2e6ef226c67801e9f3"
        assert sum(int(f["size"]) for f in build["safetensors"]) == 59553432752
        assert [c["rfilename"] for c in build["companions"]] == [
            "model.safetensors.index.json", "config.json",
            "generation_config.json", "processor_config.json",
            "tokenizer.json", "tokenizer_config.json",
            "chat_template.jinja"]
        for banned in ("ggufUrl", "ggufSha256", "quant"):
            assert banned not in build, f"{lane} build still carries {banned}"
    else:
        assert want["pack"] in fetch.get("url", "") + fetch.get("marker", ""), \
            f"{lane} fetch does not ride the {want['pack']} pack"
    if lane == "radiance-glimmer-q4-tp2":
        # [AD-437 C29, dated 2026-12-23: the fleet conversion preserves
        # every env byte as an entry field and makes seqs explicit at
        # the FORM default — pin 100, seqs "8", not a retune.]
        entries = doc()[lane]["app-template"]["models"]
        assert entries[0].get("pin") is True and entries[0].get("priority") == 100, \
            f"{lane} glimmer entry pin/priority drifted: {entries[0]}"
        assert entries[0].get("RADIANCE_MAX_NUM_SEQS") == "8", \
            f"{lane} glimmer seqs {entries[0].get('RADIANCE_MAX_NUM_SEQS')!r}, want explicit '8'"


@pytest.mark.parametrize("lane", sorted(LANES))
def test_ac3_window_filled_everywhere_placeholder_only_lfs(lane):
    """AC3: the window scalar is 1048576 at EVERY site of the subtree — no
    placeholder on the window (Q1 FILLED it); the only remaining placeholder
    is the lfsSha (a marked hole, never a guessed digest)."""
    env = lane_env(lane)
    assert env["RADIANCE_MAX_MODEL_LEN"] == WINDOW, \
        f"{lane} window {env['RADIANCE_MAX_MODEL_LEN']} != {WINDOW} (Q1-filled)"
    if LANES[lane]["pack"] is None:
        # [AD-519 C04: build: lane — the model path is the real build output,
        # no PLACEHOLDER anywhere in the authored env.]
        assert "PLACEHOLDER" not in env.get("RADIANCE_MODEL_PATH", ""), \
            f"{lane} build: lane still carries a PLACEHOLDER model path: {env['RADIANCE_MODEL_PATH']!r}"
    else:
        assert "PLACEHOLDER" not in yaml.safe_dump(
            {k: v for k, v in env.items()}, default_flow_style=True), \
            f"{lane} carries a placeholder outside the lfsSha leg"
    # [AD-437 C15/C16, dated: R2 re-grounded both oids against the HF tree API
    # ([R11][R12], triple-confirmed with results.json model_sha256) and C15
    # filled them — the marked hole retires to the REAL 64-hex, never a guess.]
    lfs = lane_fetch(lane).get("lfsSha", "")
    if LANES[lane]["pack"] is None:
        # [AD-519 C04: build: lane authors no fetch lfsSha at all — the
        # sha256 gate rides build.ggufSha256, pinned in the test above.]
        assert lfs == "", f"{lane} build: lane still carries an lfsSha: {lfs!r}"
        return
    EXPECT_OID = {
        "radiance-glimmer-q8-tp2": "1dcb04ba0680497be7d375e76ef7cd98fe1340496ced504318a0522866307c48",
        "radiance-glimmer-q4-tp2": "ab4b0d5df3a23d80851ef94325d73519c2d259b972a2940c7cf20bf5e6fb5a09",
    }
    assert re.fullmatch(r"[0-9a-f]{64}", lfs) and lfs == EXPECT_OID[lane], (
        f"{lane} lfsSha {lfs!r}, want the R2-grounded card oid {EXPECT_OID[lane]}")


@pytest.mark.parametrize("lane", sorted(LANES))
def test_ac6_staging_gate_comment_present(lane):
    """AC6 (Q2 owner leg): the subtree comment records the staging gate —
    the owner frees the PVC space OUTSIDE this ticket; staging is blocked
    until the owner says space exists."""
    text = lane_block_text(lane).lower()
    assert "staging" in text and "owner" in text, \
        f"{lane} subtree lacks the staging-gate comment (Q2 owner leg)"


def test_ac3_litellm_rows_carry_the_filled_window():
    """AC3: both litellm lane rows exist on the D-P38 grammar with the
    1048576 window scalar filled into their rung (-1m)."""
    cfg = yaml.safe_load(LITELLM_VALUES.read_text())
    rows = {e.get("model_name"): e for e in cfg["config"]["model_list"]}
    for lane in LANES.values():
        row = lane["litellm_row"]
        assert row in rows, f"litellm lane row {row} missing"
        info = rows[row].get("model_info") or {}
        assert info.get("max_input_tokens") == 1048576, \
            f"{row} window rung not 1048576: {info}"


def test_ac1_glimmer_hits_are_the_new_surfaces_only():
    """AC1: repo-wide 'glimmer' scan — the new surfaces plus the PRE-EXISTING
    vendored gguf-py tooling and this ticket's own paper trail (plans, the
    ad-437 test surfaces, research notes); anything else is a stray hit."""
    allow = re.compile(
        r"^("
        r"services/gpu/prod/values\.yaml"
        r"|charts/litellm/values\.yaml"
        r"|charts/litellm/tests/"          # [AD-437 C06: C05's own committed test
        #                                 # surfaces (golden + the Experiment row's
        #                                 # muse-glimmer-30b-i8 id) — sanctioned, not strays]
        r"|charts/radiance/tests/radiance_testlib\.py"
        r"|charts/llama-swap/scripts/"
        r"|\.agents/(plans|notes)/"
        r"|charts/radiance/tests/test_ad437_"
        r"|tests/services/ad-437-"
        # [AD-437 C07: the doctrine doc's lane roster names the glimmer packs
        # (source + generated mirror) — sanctioned, not strays]
        r"|\.(rulesync|opencode)/skills/pipeline-models/SKILL\.md"
        # [AD-437 C07: the M8-B per-lane served-scalar table names the glimmer
        # lanes — sanctioned, not strays]
        r"|tests/pipeline-models/surface\.sh"
        # [AD-437 C22, dated: the trio c2 re-freeze names the glimmer pair's
        # roster keys — sanctioned, not strays]
        r"|tests/services/ai-router-trio\.sh"
        # [AD-437 C07: the cf178-hop honest-id re-anchor names the glimmer
        # breakout engines — sanctioned, not strays]
        r"|tests/cf178-hop/surface\.sh"
        # [AD-437 C16, dated: the tier inventory map carries the glimmer pair's
        # R2 prefix-cache bytes — sanctioned, not strays]
        r"|charts/radiance/tests/test_cf269_prefix_cache_tier\.py"
        # [AD-519 C03: the containerised import tool names the spellbreak
        # glimmer lane — sanctioned, not strays]
        r"|containers/radiance-glimmer-import/"
        # [AD-519 C04: the build-form tests name the spellbreak glimmer
        # lane — sanctioned, not strays]
        r"|charts/radiance/tests/test_ad519_c04_build\.py"
        # [AD-519 C05: the safetensors build-form tests name the
        # spellbreak glimmer lane — sanctioned, not strays]
        r"|charts/radiance/tests/test_ad519_c05_build\.py"
        # [AD-537 C01: the runtime-adapter FORM tests name the glimmer
        # lanes in their absence needles — sanctioned, not strays]
        r"|charts/radiance/tests/test_ad537_lora_form\.py"
        r"|storm-runs/"
        r")")
    files = subprocess.run(
        ["git", "ls-files"], capture_output=True, text=True, check=True,
        cwd=REPO_ROOT).stdout.splitlines()
    # untracked-but-authored test files join the scan so a same-session
    # write is graded too
    for extra in ("charts/radiance/tests/test_ad437_c06_glimmer.py",):
        if extra not in files:
            files.append(extra)
    strays = []
    for rel in files:
        path = REPO_ROOT / rel
        if not path.is_file() or allow.match(rel):
            continue
        try:
            if "glimmer" in path.read_text(errors="ignore").lower():
                strays.append(rel)
        except OSError:
            continue
    assert not strays, f"glimmer strings outside the sanctioned surfaces: {strays}"


def test_c29_glimmer_q4_fleet_is_glimmer_pin_plus_ming_flex():
    """AD-437 C29 AC2: glimmer-q4-tp2 is exactly two fleet entries —
    glimmer first (pin 100, preserved bytes, seqs "8") then ming
    (flex 80, TP1, window 512, seqs 4, bf16, gostar77 oid) — and the
    single-entry remnants (modelPath/radianceFetch/container env) are gone."""
    lane = "radiance-glimmer-q4-tp2"
    app = doc()[lane]["app-template"]
    assert "modelPath" not in app and "radianceFetch" not in app, (
        f"{lane} still carries single-entry remnants: {sorted(app)}")
    entries = app["models"]
    assert [e.get("RADIANCE_SERVED_ID") for e in entries] == [
        "muse-glimmer-30b-i4r", "ming3-tts-0.5b"], (
        f"{lane} fleet order {[e.get('RADIANCE_SERVED_ID') for e in entries]}, want glimmer then ming")
    glimmer, ming = entries
    assert glimmer.get("pin") is True and glimmer.get("priority") == 100 \
        and "flex" not in glimmer, f"glimmer entry knob drifted: {glimmer}"
    assert glimmer.get("fetch", {}).get("lfsSha") == \
        "ab4b0d5df3a23d80851ef94325d73519c2d259b972a2940c7cf20bf5e6fb5a09"
    assert ming.get("flex") is True and ming.get("priority") == 80 \
        and "pin" not in ming, f"ming entry knob drifted: {ming}"
    assert ming.get("RADIANCE_TP") == "1" \
        and ming.get("RADIANCE_MAX_MODEL_LEN") == "512" \
        and ming.get("RADIANCE_MAX_NUM_SEQS") == "4" \
        and ming.get("RADIANCE_KV_CACHE_DTYPE") == "bf16" \
        and ming.get("RADIANCE_MODEL_PATH") == "/models/radiance/ming3-tts-bf16.rad", \
        f"ming entry bytes drifted: {ming}"
    assert ming.get("fetch", {}).get("lfsSha") == \
        "eb797fd5bb38fbea81bbeea82d5c8b6ac1c6f759b678fb8545a7b867fd55e807", \
        f"ming fetch oid drifted: {ming.get('fetch')!r}"
    assert ming.get("fetch", {}).get("url") == \
        "https://huggingface.co/gostar77/ming-3.0-tts-0.5b-bf16-radiance/resolve/main/ming3-tts-bf16.rad"
    # The release claim stays TP2 even though ming is TP1 per entry.
    assert resources(lane)["requests"].get("amd.com/gpu-r9700") == "2"
    assert resources(lane)["limits"].get("amd.com/gpu-r9700") == "2"