# AD-437 C01 fleet-restructure contract (agent-test, 2026-12-21).
#
# Grades the card's radiance-fleet shape in services/gpu/prod/values.yaml:
# 8 drops, the 2 renames with the Q3 CASCADE served ids, the single-UP-TP1
# rescale, MTP on swift-tp1 (Q6) and the open-webui repoint. DESIGNED-RED
# until C01 dev lands — every pin here asserts the POST-card shape, and the
# implementation does not exist yet.
#
# Frozen-surface law (DECISIONS Q3 rider): the owner-gated runner-literal
# pins keep the OLD served id by design; test_frozen_surfaces_untouched
# proves C01 did NOT move them (AC8) — their staleness is a REPORT, never
# an edit.

from __future__ import annotations

import re
from functools import lru_cache
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).resolve().parents[3]
GPU_VALUES = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"

DROPPED = [
    "radiance",
    "radiance-q27",
    "radiance-q27-tp2",
    "radiance-q27-i4r",
    "radiance-i4r",
    "radiance-q435",
    "radiance-q435-tp2",
    "radiance-nemochonk-tp2",
]
SURVIVING = [
    "radiance-flash-tp1",
    "radiance-flash-tp2",
    "radiance-swift-tp1",
    "radiance-swift-tp2",
    "radiance-swift-flash-tp2",
    "radiance-glimmer-q4-tp2",
    "radiance-glimmer-q8-tp2",
    # AD-519: the parked spellbreak lane joins the roster (revision: pinned
    # from the start — never version:, D17).
    "radiance-glimmer-spellbreak-tp2",
]
# Q3 cascade targets (DECISIONS 2026-12-21 human Q3, the -tpN served-id law).
SERVED_TARGETS = {
    "radiance-swift-tp1": "swift-qwen4-35b-tp1",
    "radiance-flash-tp2": "qwen3.8-flash-next-tp2",
}
OLD_SERVED = {
    "radiance-swift-tp1": "swift-qwen4-35b-radiance",
    "radiance-flash-tp2": "qwen3.8-flash-next-radiance-long-context",
}
# AD-437 C20 (dated): the five radiance-bearing served ids retired by the
# served-id radiance drop; live bytes must carry none of them (HIST comment
# lines are dated history and stay byte-frozen).
OLD_RADIANCE_BEARING_IDS = (
    "qwen3.8-flash-next-radiance-tp1", "qwen3.8-flash-next-radiance-tp2",
    "swift-qwen4-35b-radiance-tp1", "swift-qwen4-35b-radiance-tp2",
    "swift-flash-radiance-tp2",
)
REPLICAS = {
    "radiance-swift-tp1": 1,
    "radiance-flash-tp1": 0,
    "radiance-swift-tp2": 0,
    "radiance-swift-flash-tp2": 0,
}
LITELLM_FRONT = "http://gpu-litellm.default.svc.cluster.local:4000/v1"
# The owner-gated frozen surfaces that keep the OLD runner literal (DECISIONS
# Q3 rider + the plan's frozen-literal hit map). C01 REPORTS their staleness;
# it never edits them.
FROZEN = [
    ".agents/loops/card-reconcile.md",
    ".agents/loops/pipeline-worker.md",
    "tests/card-reconcile/surface.sh",
    "tests/provider-loops/surface.sh",
    "tests/pipeline-models/surface.sh",
]


@lru_cache(maxsize=1)
def doc():
    return yaml.safe_load(GPU_VALUES.read_text())


@lru_cache(maxsize=1)
def raw():
    return GPU_VALUES.read_text()


def lane_env(lane):
    # [AD-437 C27/C26, dated: fleet lanes author serving specifics on the
    # first `models:` entry, not the container env list — read the entry.]
    entries = doc()[lane]["app-template"].get("models")
    if entries:
        return {k: v for k, v in entries[0].items() if k.startswith("RADIANCE_")}
    env = doc()[lane]["app-template"]["controllers"]["radiance"]["containers"]["radiance"]["env"]
    return {e["name"]: e["value"] for e in env}


def lane_block_text(lane):
    # Slice the top-level subtree block for comment-level pins (boot-print
    # adjudication, Q6) that a parsed doc cannot carry.
    lines = raw().splitlines()
    start = next(i for i, l in enumerate(lines) if l.startswith(f"{lane}:"))
    end = next((i for i in range(start + 1, len(lines))
                if re.match(r"^[A-Za-z][\w-]*:", lines[i])), len(lines))
    return "\n".join(lines[start:end])


def test_ac1_dropped_releases_absent():
    """AC1: the 8 dropped releases leave NO roster entry and NO lane subtree."""
    roster = doc()["charts"]
    for key in DROPPED:
        assert key not in roster, f"dropped release {key} still has a roster entry"
        assert key not in doc(), f"dropped release {key} still has a lane subtree"


def test_ac2_roster_is_exactly_the_five_survivors():
    """AC2: the roster carries exactly the 5 surviving lanes, each chart: radiance."""
    rad = {k: v for k, v in doc()["charts"].items()
           if isinstance(k, str) and (k == "radiance" or k.startswith("radiance-"))}
    assert sorted(rad) == sorted(SURVIVING), f"roster lanes drifted: {sorted(rad)}"
    for key, entry in rad.items():
        assert entry.get("chart") == "radiance", f"{key} lost its chart: override"
        assert entry.get("namespace") == "default", f"{key} left the default namespace"


@pytest.mark.parametrize("lane", sorted(SERVED_TARGETS))
def test_ac3_served_ids_are_cascade_targets(lane):
    """AC3: the renamed lanes' RADIANCE_SERVED_ID is the Q3 cascade target."""
    assert lane_env(lane)["RADIANCE_SERVED_ID"] == SERVED_TARGETS[lane]


def test_ac3_old_served_ids_appear_nowhere_in_gpu_values():
    """AC3: neither OLD served id survives anywhere in the gpu values file.

    The bare swift id is a PREFIX of both swift served ids that stay, so the
    absence check needs the boundary lookahead, not a substring grep."""
    assert not re.search(r"swift-qwen4-35b-radiance(?![-\w])", raw()), \
        "old served id swift-qwen4-35b-radiance still present (bare, not a -tpN target)"
    assert "qwen3.8-flash-next-radiance-long-context" not in raw(), \
        "old served id qwen3.8-flash-next-radiance-long-context still present"
    # AD-437 C20: the five radiance-bearing ids are gone from live bytes;
    # HIST comment lines keep their dated spellings.
    live = "\n".join(ln for ln in raw().splitlines() if not ln.lstrip().startswith("#"))
    for old in OLD_RADIANCE_BEARING_IDS:
        assert old not in live, f"old served id {old} still present in live gpu values"


@pytest.mark.parametrize("lane,expected", sorted(REPLICAS.items()))
def test_ac4_replica_map(lane, expected):
    """AC4: swift-tp1 is the single UP lane (W7900 single-card alternation)."""
    replicas = doc()[lane]["app-template"]["controllers"]["radiance"]["replicas"]
    assert replicas == expected, f"{lane} replicas {replicas} != {expected}"


def test_ac5_swift_tp1_mtp_authored_at_three():
    """AC5 (Q6): RADIANCE_NUM_SPECULATIVE_TOKENS = "3" with the boot-print
    receipt comment — depth is boot-print adjudicated, never guessed."""
    assert lane_env("radiance-swift-tp1")["RADIANCE_NUM_SPECULATIVE_TOKENS"] == "3"
    assert "boot print" in lane_block_text("radiance-swift-tp1"), \
        "swift-tp1 subtree lacks the boot-print-adjudication comment (Q6)"


def test_ac6_open_webui_repoints_at_the_litellm_front():
    """AC6: open-webui rides the litellm front (Service gpu-litellm port 4000)."""
    owui = doc()["open-webui"]
    assert owui["openaiBaseApiUrl"] == LITELLM_FRONT
    assert owui["enableOpenaiApi"] is True


def test_ac8_frozen_surfaces_untouched():
    """AC8: the owner-gated frozen surfaces keep the OLD runner literal —
    C01 reports their staleness (RESULT + card comment), it never edits them.
    A hit here means a frozen file was touched: stop, revert, report."""
    old = "gpu-ai/qwen3.8-flash-next-radiance-long-context"
    for rel in FROZEN:
        text = (REPO_ROOT / rel).read_text()
        assert old in text, (
            f"{rel} no longer carries the frozen runner literal — frozen "
            "surfaces are owner-gated (DECISIONS Q3 rider); the literal moves "
            "only by a fresh owner ruling")


def test_c01_testlib_follows_the_cascade():
    """C01 Tests: radiance_testlib.py's lane constants follow the rename —
    new lane keys + cascade-target served ids in, old keys and old served
    ids out (the memory ledger and replica expectations ride the same pass)."""
    text = (REPO_ROOT / "charts" / "radiance" / "tests" / "radiance_testlib.py").read_text()
    for lane in ("radiance-swift-tp1", "radiance-flash-tp2"):
        assert lane in text, f"testlib lacks the renamed lane key {lane}"
    for old in OLD_SERVED.values():
        if old == "swift-qwen4-35b-radiance":
            assert not re.search(r"swift-qwen4-35b-radiance(?![-\w])", text), \
                "testlib still pins the old bare swift served id"
        else:
            assert old not in text, f"testlib still pins old served id {old}"
    for old in OLD_RADIANCE_BEARING_IDS:
        assert old not in text, f"testlib still pins old served id {old}"
    assert not re.search(r"(?<![-\w])radiance-swift(?![-\w])", text), \
        "testlib still carries the old lane key radiance-swift"
    assert not re.search(r"(?<![-\w])radiance-long-context(?![-\w])", text), \
        "testlib still carries the old lane key radiance-long-context"