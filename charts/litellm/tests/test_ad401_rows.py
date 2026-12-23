# AD-401 breakout litellm rows (chunks C02/C03/C04 tests — written before any
# dev edit; DESIGNED-RED naming each chunk until its rows land).
#
# The breakouts author lane rows per the existing lane grammar
# (`litellm_params.model: hosted_vllm/<served-id>`, parked-leg posture per the
# D-P40/D-P42 comment block) — inert until their lanes boot. The served ids
# are DERIVED from the landed surfaces (the chunk-pinned C02 pack file, the
# Q5-ruled C03 served id, the C04 placeholder lane) so the contract grades the
# wire id a row MUST carry without pre-pinning dev's row-name pick; the row
# NAME (lane: grammar spelling) stays dev's within that grammar.
#
# Uniqueness is the collision class C03 AC2 names: the new wire ids must not
# collide with any existing exposed name (model_name ∪ alias keys — the
# testlib's own arbiter).
#
# The golden-parity leg follows the cf-255 C02 precedent: the golden re-capture
# is a post-landing test-session act (coord routes it), so the pin that the
# golden CARRIES the new rows is designed-red until the re-capture lands.

from __future__ import annotations

import re

import pytest
import yaml

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

GOLDEN = A.GOLDEN_DIR / "config.yaml"
GPU_VALUES = A.REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"

C02_RAD_FILE = "nemochonk-nano-iq8r.rad"
C03_WIRE = "hosted_vllm/swift-spellbreaker-q6k"  # Q5-ruled served id (QUESTIONS.md)


def _gpu_lanes() -> dict[str, dict]:
    doc = yaml.safe_load(GPU_VALUES.read_text())
    return {str(k): (v or {}).get("app-template") or {}
            for k, v in doc.items()
            if isinstance(v, dict) and isinstance(v.get("app-template"), dict)}


def _lane_served_id(lane: dict) -> str | None:
    for ctr in ((lane.get("controllers") or {}).get("radiance") or {}).get("containers", {}).values():
        for env in ctr.get("env") or []:
            if env.get("name") == "RADIANCE_SERVED_ID":
                return str(env.get("value"))
    return None


def _c02_lane() -> tuple[str, dict]:
    hits = [(k, b) for k, b in _gpu_lanes().items()
            if str(b.get("modelPath", "")).endswith(C02_RAD_FILE)]
    assert len(hits) == 1, (
        f"C02: expected exactly 1 gpu lane staging {C02_RAD_FILE}, found {len(hits)} — "
        "the R1 lane has not landed (designed-red naming C02-dev)"
    )
    return hits[0]


def _c04_lane() -> tuple[str, dict]:
    hits = [(k, b) for k, b in _gpu_lanes().items()
            if "PLACEHOLDER" in yaml.safe_dump(b.get("radianceFetch") or {}).upper()]
    # [AD-437 C06 census convergence, coord ruling 2026-12-21: the placeholder
    # census reads THREE legitimate holders — the C04 flash-swift breakout plus
    # the two glimmer lfsShas C06 shipped per contract (count read from the
    # values files, never invented). The callers need the C04 lane, so the
    # helper returns the non-glimmer placeholder — the glimmer lanes are told
    # apart by their own C06 lane names, read from the same values.]
    # [AD-437 C16 re-pin, dated 2026-12-22: C15 filled the two glimmer lfsShas
    # with the R2-card oids (DECISIONS :54/:55, RESEARCH R2 [R11][R12]) — the
    # placeholder-lane census drops 3->1; the remaining hole is the swift-flash
    # pack-builder leg (never a guessed digest).]
    # [AD-437 C22 re-pin, dated 2026-12-22: the C21b swift-flash fill (wimmmm
    # IQR-V4, the lane parked at replicas 0 by the owner's fill ruling) closed
    # that last hole — the PLACEHOLDER census is ZERO and stays a GRADED arm:
    # any lane re-authoring a placeholder fetch reddens here. The C04 lane is
    # pinned by NAME now (the flash-swift breakout, roster key radiance-swift-
    # flash-tp2 standing through the round-5 renames) since the census class
    # it was discovered by no longer exists.]
    assert not hits, (
        f"C04-era census: PLACEHOLDER-fetch lanes survived the C21b fill: "
        f"{[k for k, _ in hits]}"
    )
    lane = "radiance-swift-flash-tp2"
    body = _gpu_lanes().get(lane)
    assert body, f"the C04 breakout lane {lane!r} left the gpu values — the consumer contract's premise moved"
    return lane, body


def _wire_ids(cfg: dict) -> set[str]:
    return {A.engine_id(e) for e in A.model_list(cfg)
            if str((e.get("litellm_params") or {}).get("model", "")).startswith("hosted_vllm/")}


def _rows_with_wire(cfg: dict, wire: str) -> list[dict]:
    return [e for e in A.model_list(cfg)
            if str((e.get("litellm_params") or {}).get("model", "")) == wire]


def _render():
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    return A.rendered_config()


# --- presence: one row per breakout surface, at its derived wire id ---------


def test_c02_nemochonk_lane_and_row_are_dropped():
    """[AD-437 C01, dated: the NemoChonk lane is one of the eight dropped
    releases — no gpu lane stages its pack and no litellm row carries its
    wire id. The old presence leg graded a lane the card dropped; the
    drop itself is now the graded fact.]"""
    cfg = _render()
    hits = [(k, b) for k, b in _gpu_lanes().items()
            if str(b.get("modelPath", "")).endswith(C02_RAD_FILE)]
    assert not hits, f"the dropped NemoChonk lane survived in services values: {[k for k, _ in hits]}"
    assert not _rows_with_wire(cfg, "hosted_vllm/nemochonk-nano-radiance-tp2"), (
        "a litellm row still carries the dropped NemoChonk wire id")


def test_c03_row_present_at_ruled_served_id():
    cfg = _render()
    rows = _rows_with_wire(cfg, C03_WIRE)
    assert rows, (
        f"C03 AC2: no litellm row carries {C03_WIRE} — the Q5-ruled served id keeps the "
        "consumer contract a one-line change when the artifact lands"
    )


def test_c04_row_present():
    cfg = _render()
    served = _lane_served_id(_c04_lane()[1])
    assert served, "C04: the flash-swift lane authors no RADIANCE_SERVED_ID — lane shape drift"
    rows = _rows_with_wire(cfg, f"hosted_vllm/{served}")
    assert rows, (
        f"C04: no litellm row carries hosted_vllm/{served} — the rung/lane rows "
        "(cf-255 C02 terminal law: one per authored rung) have not landed"
    )


# --- collision class (C03 AC2): the new wire ids stay unique ----------------


def test_ad401_wire_ids_collision_free():
    cfg = _render()
    # [AD-441 C01, dated: the uniqueness law narrows to the sanctioned
    # Medium ×3 / Experiment ×2 duplicates — plus Speech ×2 (AD-437
    # C31) — the raw duplicate counter flags those pairs by design, so
    # this arm grades the narrowed violations view
    # (airouter_testlib.uniqueness_violations).]
    dups = A.uniqueness_violations(cfg)
    assert not dups, (
        f"C03 AC2: exposed-name collisions after the breakout rows land: {dups} — a bare "
        "name carried twice has no clean route (cf-178 D13); the served ids must not "
        "collide with any existing surface"
    )
    served = {
        _lane_served_id(_c04_lane()[1]),
        "swift-spellbreaker-q6k",
    }
    wires = _wire_ids(cfg)
    missing = sorted(s for s in served if s and s not in wires)
    assert not missing, (
        f"C03 AC2: breakout served ids {missing} serve no hosted_vllm row — a row per "
        "served id is the consumer contract (C04 lane row, C03 pinned id; the "
        "C02 NemoChonk lane dropped at AD-437 C01)"
    )


# --- golden parity (C03 AC1): the re-capture must carry the new rows --------


def test_golden_carries_ad401_rows():
    """cf-255 C02 precedent: the pin reads the GOLDEN (the captured bytes), so a
    stale golden that dropped the breakout rows reddens here by name. Designed-
    red until the post-landing re-capture carries them (coord routes the
    capture; the equality arm in test_config_golden.py is the generic backstop)."""
    served = {
        _lane_served_id(_c04_lane()[1]),
        "swift-spellbreaker-q6k",
    }
    assert GOLDEN.is_file(), "golden not captured (test_config_golden.py owns it)"
    golden = yaml.safe_load(GOLDEN.read_text())
    golden_wires = {A.engine_id(e) for e in (golden.get("model_list") or [])
                    if str((e.get("litellm_params") or {}).get("model", "")).startswith("hosted_vllm/")}
    missing = sorted(s for s in served if s and s not in golden_wires)
    assert not missing, (
        f"C02/C03/C04 AC1: the golden's model_list lacks hosted_vllm rows for {missing} — "
        "re-capture it through the CAPTURE recipe (test_config_golden.py) after the breakout "
        "rows land; a stale golden blesses a breakout-less router"
    )