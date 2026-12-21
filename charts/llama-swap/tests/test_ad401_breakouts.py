# AD-401 breakout contracts (chunks C02/C03/C04, tests written before any dev
# edit — DESIGNED-RED naming each chunk until its surfaces land).
#
# The three breakouts land INERT (plan DECISIONS 2026-12-20: family blocks
# `enabled: false`, no matrix-var wiring, Radiance lanes `replicas: 0`; every
# enablement lever is an owner leg). These tests grade the inert shape on the
# VALUES side (chart families, service enablement tables, gpu lane blocks) —
# the surfaces that exist the moment a chunk lands — plus one helm-gated render
# leg for the "rung in NO matrix set" clauses (AC3/AC2), which only a render
# can prove.
#
# Identity is anchored on chunk-pinned facts, never on dev's naming picks:
# C02 by its hfRepo, C03 by its ruled served id (Q5), C04 by its ruled rung
# (Q6 owner override IQ4_M, NOT R4's IQ3_S). Rung ids are DERIVED with the
# chart's own `f"{fam}-{quant}"` grammar (TEST_SPEC §7bis-I CR1.1) so a dev
# rename of the family key reddens the wiring legs instead of slipping past
# them.
#
# Golden/roster re-pins for the new render ids are a post-landing test-session
# wave (coord routes the re-capture after values land — the cf-255 C02
# precedent); this file does not pre-fabricate render shapes.

from __future__ import annotations

import re

import pytest
import yaml

import llama_swap_testlib as L

_ok, _ok_reason = L.helm_ready()
helm_mark = pytest.mark.skipif(not _ok, reason=_ok_reason)

CHART_VALUES = L.CHART_DIR / "values.yaml"

# C02 — R1 NemoChonk facts pinned by chunks/C02.md (hfRepo, rung, .rad pack).
C02_HF_REPO = "mrfakename/NemoChonk-Nano-95B-A7B-Preview-GGUF"
C02_RAD_FILE = "nemochonk-nano-iq8r.rad"
C02_RAD_SHA_PREFIX = "d56c59db"
C02_RAD_SHA_SUFFIX = "61c4da29"
# C02 preconditions (RESEARCH.md F2/F4): GGUF load needs llama-swap >=285,
# .rad load needs radiance >=2.11.0 — AC5 makes both comments load-bearing.
C02_ENGINE_PIN_NEEDLE = "285"
C02_RADIANCE_PIN_NEEDLE = "2.11.0"
# C03 — Q5-ruled identity (QUESTIONS.md): served id + placeholder artifact.
C03_SERVED_ID = "swift-spellbreaker-q6k"
C03_QUANT = "Q6_K"
# C04 — Q6 owner override: the authored rung is IQ4_M; R4's IQ3_S primary is
# REFUSED (the override is the ruling, a block carrying IQ3_S re-opens it).
C04_QUANT_NEEDLES = ("IQ4_M", "IQ4M")
C04_REFUSED_QUANTS = ("IQ3_S", "IQ3S")

GPU_VALUES = L.REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"


def _families() -> dict:
    return (L.chart_values().get("config") or {}).get("families") or {}


def _family_by(predicate, label: str) -> tuple[str, dict]:
    """The exactly-one family block a chunk-pinned fact identifies — a zero or
    two-hit match is the identity anchor broken (not landed, or two blocks
    claim one breakout), never a silent pick."""
    hits = [(k, v) for k, v in _families().items() if predicate(k, v)]
    assert len(hits) == 1, (
        f"{label}: expected exactly 1 family block, found {len(hits)} "
        f"({[k for k, _ in hits]}) — the chunk's identity fact does not name one block"
    )
    return hits[0]


def _c02_family():
    return _family_by(lambda k, v: (v or {}).get("hfRepo") == C02_HF_REPO, "C02 NemoChonk")


def _c03_family():
    # The served id is the Q5-ruled identity; it rides the block's key, a rung
    # key, an `id:` override or the hfRepo — any of those spellings names it.
    return _family_by(lambda k, v: C03_SERVED_ID in k or C03_SERVED_ID in yaml.safe_dump(v or {}),
                      "C03 swift-spellbreaker")


def _c04_family():
    # Q6 pins the authored rung; the block carrying it IS the flash-swift
    # family (the only place IQ4_M may appear pre-enablement).
    blob = {k: yaml.safe_dump(v or {}) for k, v in _families().items()}
    return _family_by(lambda k, v: any(n in blob[k].upper() for n in C04_QUANT_NEEDLES),
                      "C04 flash-swift")


def _derived_rung_ids(family_key: str, block: dict) -> set[str]:
    """The rung ids the chart's derivation grammar produces for a family
    (`f"{fam}-{quant}"`, an explicit `id:` replacing it) — the ids the wiring
    legs and the render leg scan for."""
    ids = set()
    for quant, rung in ((block or {}).get("quants") or {}).items():
        rung = rung or {}
        ids.add(str(rung.get("id") or f"{family_key}-{quant}"))
    return ids


def _matrix_surface(cfg: dict) -> str:
    matrix = cfg.get("matrix") or {}
    return yaml.safe_dump({"vars": matrix.get("vars") or {}, "sets": matrix.get("sets") or {}})


def _gpu_lane_blocks() -> dict[str, dict]:
    """Top-level Radiance lane subtrees of services/gpu (key -> app-template
    block) — the cf-255 C01 template home every parked lane rides."""
    doc = yaml.safe_load(GPU_VALUES.read_text())
    out = {}
    for key, val in doc.items():
        if isinstance(val, dict) and isinstance(val.get("app-template"), dict):
            out[str(key)] = val["app-template"]
    return out


def _lane_served_id(lane: dict) -> str | None:
    for ctr in ((lane.get("controllers") or {}).get("radiance") or {}).get("containers", {}).values():
        for env in ctr.get("env") or []:
            if env.get("name") == "RADIANCE_SERVED_ID":
                return str(env.get("value"))
    return None


def _replicas(lane: dict) -> object:
    return ((lane.get("controllers") or {}).get("radiance") or {}).get("replicas")


# --- C02: NemoChonk — disabled family, parked lane, precondition comments ---


def test_c02_ac3_family_disabled_and_rung_unwired():
    key, block = _c02_family()
    assert block.get("enabled") is False, (
        f"C02 AC3: NemoChonk family {key!r} is not enabled:false — the breakout must land inert "
        "(GGUF load needs the llama-swap >=285 merge, an owner leg; RESEARCH.md F2)"
    )
    quants = (block or {}).get("quants") or {}
    assert any("MXFP4" in str(q).upper() for q in quants), (
        f"C02 AC3: family {key!r} carries no MXFP4_MOE rung — the chunk authors exactly that rung"
    )
    for rung_id in sorted(_derived_rung_ids(key, block)):
        assert rung_id not in _matrix_surface(L.chart_values().get("config") or {}), (
            f"C02 AC3: rung {rung_id!r} is wired into the chart matrix — the breakout lands "
            "run-alone-disabled (no matrix var into any set until enablement)"
        )


def test_c02_ac3_no_enablement_row():
    key = _c02_family()[0]
    for cluster in ("gpu", "gpu-ai"):
        fams = (L.service_overlay(cluster).get("config") or {}).get("families") or {}
        assert key not in fams, (
            f"C02 AC3: enablement row for {key!r} added on {cluster} — enablement is a "
            "post-precondition follow-up (owner legs), never a landing act"
        )


def test_c02_ac5_precondition_comments_land():
    chart_text = CHART_VALUES.read_text()
    gpu_text = GPU_VALUES.read_text()
    m = re.search(re.escape(C02_HF_REPO), chart_text)
    assert m, f"C02 AC5: {C02_HF_REPO} absent from the chart values — family not landed"
    region = chart_text[max(0, m.start() - 2000): m.end() + 2000]
    assert C02_ENGINE_PIN_NEEDLE in region, (
        "C02 AC5: no llama-swap >=285 precondition comment near the NemoChonk family — "
        "the blocking precondition must be recorded on the surface (RESEARCH.md F2)"
    )
    lane = next((blk for blk in _gpu_lane_blocks().values()
                 if str(blk.get("modelPath", "")).endswith(C02_RAD_FILE)), None)
    assert lane is not None, (
        f"C02 AC5: no gpu lane block stages {C02_RAD_FILE} — the R1 lane has not landed"
    )
    lane_text = yaml.safe_dump(lane)
    assert C02_RADIANCE_PIN_NEEDLE in lane_text or C02_RADIANCE_PIN_NEEDLE in GPU_VALUES.read_text(), (
        "C02 AC5: no radiance >=2.11.0 precondition recorded for the NemoChonk lane (RESEARCH.md F4)"
    )


def test_c02_ac4_radiance_lane_parked_with_r1_facts():
    lane = next(((k, blk) for k, blk in _gpu_lane_blocks().items()
                 if str(blk.get("modelPath", "")).endswith(C02_RAD_FILE)), None)
    assert lane is not None, (
        f"C02 AC4: no gpu lane block stages {C02_RAD_FILE} — the parked lane has not landed"
    )
    key, blk = lane
    assert _replicas(blk) == 0, (
        f"C02 AC4: lane {key!r} replicas is {_replicas(blk)!r}, want 0 — the parked-lane law "
        "(boot + disk are owner legs, cf-255 precedent)"
    )
    fetch = blk.get("radianceFetch") or {}
    sha = str(fetch.get("lfsSha", ""))
    assert sha.startswith(C02_RAD_SHA_PREFIX) and sha.endswith(C02_RAD_SHA_SUFFIX), (
        f"C02 AC4: lane {key!r} lfsSha {sha[:12]}…{sha[-8:]} does not carry the R1 fact "
        f"{C02_RAD_SHA_PREFIX}…{C02_RAD_SHA_SUFFIX} verbatim (2026-12-20 rebuild)"
    )
    assert fetch.get("url"), f"C02 AC4: lane {key!r} carries no radianceFetch url"
    assert fetch.get("marker"), f"C02 AC4: lane {key!r} carries no radianceFetch marker"


# --- C03: swift-spellbreaker — disabled family, placeholder artifact --------


def test_c03_ac2_family_disabled_q6k_unwired():
    key, block = _c03_family()
    assert block.get("enabled") is False, (
        f"C03 AC2: swift-spellbreaker family {key!r} is not enabled:false — the artifact does "
        "not exist yet (owner/executable-outside-repo build); the wiring lands inert"
    )
    blob = yaml.safe_dump(block or {})
    assert C03_QUANT.upper() in blob.upper(), (
        f"C03 AC2: family {key!r} carries no Q6_K rung — the chunk authors the Q6_K rung"
    )
    assert "PLACEHOLDER" in blob.upper(), (
        f"C03 AC2/AC3: family {key!r} names no <PLACEHOLDER> artifact location — Q5 ruled the "
        "artifact location is a marked placeholder until the owner publishes it"
    )
    for rung_id in sorted(_derived_rung_ids(key, block)):
        assert rung_id not in _matrix_surface(L.chart_values().get("config") or {}), (
            f"C03 AC2: rung {rung_id!r} is wired into the chart matrix — run-alone-disabled "
            "until the artifact lands and the owner rules enablement"
        )


def test_c03_ac3_no_guessed_artifact_url():
    key, block = _c03_family()
    hf = str((block or {}).get("hfRepo", ""))
    assert "PLACEHOLDER" in hf.upper(), (
        f"C03 AC3: hfRepo {hf!r} is not a marked placeholder — a guessed real URL would "
        "bless an artifact nobody published (AC3: placeholders only)"
    )
    assert not re.search(r"https?://", hf), (
        f"C03 AC3: hfRepo {hf!r} carries a real-looking URL — the artifact does not exist"
    )


# --- C04: flash-swift — disabled family at IQ4_M, parked placeholder lane ---


def test_c04_ac2_family_disabled_iq4m_not_iq3s_unwired():
    key, block = _c04_family()
    assert block.get("enabled") is False, (
        f"C04 AC2: flash-swift family {key!r} is not enabled:false — the rung is "
        "no-enablement class (disk gate binds harder at IQ4_M, Q6)"
    )
    blob = yaml.safe_dump(block or {}).upper()
    assert any(n in blob for n in C04_QUANT_NEEDLES), (
        f"C04 AC2: family {key!r} carries no IQ4_M rung — the Q6 owner override pins IQ4_M"
    )
    assert not any(n in blob for n in C04_REFUSED_QUANTS), (
        f"C04 AC2/Q6: family {key!r} carries an IQ3_S rung — the owner override replaced R4's "
        "IQ3_S primary with IQ4_M; the refused quant must not re-appear"
    )
    for rung_id in sorted(_derived_rung_ids(key, block)):
        assert rung_id not in _matrix_surface(L.chart_values().get("config") or {}), (
            f"C04 AC2: rung {rung_id!r} is wired into the chart matrix — over-budget/no-"
            "enablement class, run-alone per the L919–922 note"
        )


def test_c04_ac2_lane_parked_with_placeholder_facts():
    lanes = [(k, blk) for k, blk in _gpu_lane_blocks().items()
             if "PLACEHOLDER" in yaml.safe_dump(blk.get("radianceFetch") or {}).upper()]
    assert len(lanes) == 1, (
        f"C04 AC2: expected exactly 1 gpu lane carrying PLACEHOLDER fetch facts, found "
        f"{[k for k, _ in lanes]} — no public .rad pack exists (owner/pack-builder leg)"
    )
    key, blk = lanes[0]
    assert _replicas(blk) == 0, (
        f"C04 AC2: lane {key!r} replicas is {_replicas(blk)!r}, want 0 — parked-lane law "
        "(disk ruling Q8 pending, .rad legs stay parked)"
    )
    fetch = blk.get("radianceFetch") or {}
    sha = str(fetch.get("lfsSha", ""))
    assert "PLACEHOLDER" in sha.upper() or not re.fullmatch(r"[0-9a-f]{64}", sha), (
        f"C04 AC3: lane {key!r} lfsSha {sha[:12]}… is a guessed sha — no public pack exists, "
        "the fetch scalars stay marked placeholders until a pack-builder leg ships one"
    )


# --- render leg: the rung rides no matrix set on either box -----------------


@pytest.mark.parametrize("cluster", ["gpu", "gpu-ai"])
@helm_mark
def test_ad401_rungs_absent_from_matrix_sets_render(cluster):
    """The AC3/AC2 clause only a render proves: no breakout rung appears in any
    matrix set expression (vars included) on either box — the families' ids
    exist as echo entries while disabled, never as set members."""
    cfg = L.rendered_config(cluster)
    surface = _matrix_surface(cfg)
    sets = L.matrix_all_sets(cfg)
    for label, fam_finder in (("C02", _c02_family), ("C03", _c03_family), ("C04", _c04_family)):
        key, block = fam_finder()
        for rung_id in sorted(_derived_rung_ids(key, block)):
            assert rung_id not in surface, (
                f"{label} {cluster}: rung {rung_id!r} joined the rendered matrix surface — "
                "the breakout must stay run-alone-disabled until its owner legs land"
            )
            for set_name, members in sets.items():
                assert rung_id not in members, (
                    f"{label} {cluster}: rung {rung_id!r} is a member of matrix set {set_name!r}"
                )