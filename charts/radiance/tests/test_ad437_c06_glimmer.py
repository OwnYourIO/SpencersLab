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
}


@lru_cache(maxsize=1)
def doc():
    return yaml.safe_load(GPU_VALUES.read_text())


def lane_env(lane):
    env = doc()[lane]["app-template"]["controllers"]["radiance"]["containers"]["radiance"]["env"]
    return {e["name"]: e["value"] for e in env}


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
    assert "w7900" not in lane_block_text(lane).lower(), \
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
    fetch = doc()[lane]["app-template"]["radianceFetch"]
    assert want["pack"] in fetch.get("url", "") + fetch.get("marker", ""), \
        f"{lane} radianceFetch does not ride the {want['pack']} pack"


@pytest.mark.parametrize("lane", sorted(LANES))
def test_ac3_window_filled_everywhere_placeholder_only_lfs(lane):
    """AC3: the window scalar is 1048576 at EVERY site of the subtree — no
    placeholder on the window (Q1 FILLED it); the only remaining placeholder
    is the lfsSha (a marked hole, never a guessed digest)."""
    env = lane_env(lane)
    assert env["RADIANCE_MAX_MODEL_LEN"] == WINDOW, \
        f"{lane} window {env['RADIANCE_MAX_MODEL_LEN']} != {WINDOW} (Q1-filled)"
    assert "PLACEHOLDER" not in yaml.safe_dump(
        {k: v for k, v in env.items()}, default_flow_style=True), \
        f"{lane} carries a placeholder outside the lfsSha leg"
    # [AD-437 C15/C16, dated: R2 re-grounded both oids against the HF tree API
    # ([R11][R12], triple-confirmed with results.json model_sha256) and C15
    # filled them — the marked hole retires to the REAL 64-hex, never a guess.]
    lfs = doc()[lane]["app-template"]["radianceFetch"].get("lfsSha", "")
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