# cf-143 C04 — the radiance peer join contract (chunks/C04.md Tests,
# bullets 1-2; the Q5 coexistence rule made executable from the SPEC side),
# RE-AIMED by 2026-11-cf-160 C02 (2026-11-28): the fleet relocated to the gpu
# cluster, so this suite's radiance legs run against the GPU outer llama-swap
# render and the evidence-sanctioned hosts are gpu-radiance-* (D13 — dev
# conforms values to the evidence files, never the reverse).
#
# [AD-437 convergence, dated: the peer-join contract below is dated history —
# the Q11 all-peers-out law emptied the peers maps and retired every hop, and
# the T1/T2 legs went with them. The ONE surviving law is T4: the gpu-ai render
# stays radiance-free (the strip is complete).]
#
# The gpu outer llama-swap render must carry peers.{radiance-q27,
# radiance-flash-tp1, radiance-q27-tp2, radiance-q27-i4r, radiance-i4r,
# radiance-long-context} EXACTLY as those lanes' evidence files sanction, PLUS
# the one cross-cluster peers.strata hop to gpu-ai's ai-llama-swap host
# (batched Q3; the no-precedent hop — AC6). It must NOT carry peers.radiance:
# the peer was retired by the cf-178 owner ruling D35, because two peers
# advertising one bare model id leave that id with no unqualified route in the
# pinned router. The gpu-ai render keeps ONLY its in-cluster strata hop,
# byte-unchanged (AC8): the radiance join moved WITH the fleet, not beside two
# clusters.
#
# The T3 golden legs mirror the cf-105 T4 capture pattern: re-capture is the
# landing round's paired obligation; they are red until values + goldens land
# together and re-align automatically after.
#
# Red state at handoff (designed): every relocation leg is red until C02 lands
# (gpu has no radiance config yet; gpu-ai still carries the hops). The
# strata-unchanged leg on gpu-ai is green now and MUST stay green — a red
# there names a chunk that touched the strata surface (review rejects
# outright), and C03's public-host cutover must not disturb the hop target.
#
# Run with the suite (per-directory): python3 -m pytest charts/llama-swap/tests -v

from __future__ import annotations

import pytest

import llama_swap_testlib as L
import strata_testlib as S

_ok, _ok_reason = L.helm_ready()
pytestmark = pytest.mark.skipif(not _ok, reason=_ok_reason)

# [AD-437 convergence, dated: the SERVED_ID/RETIRED_PUBLIC_ID pair retired —
# their T1/T2 peer legs died with the Q11 all-peers-out law (the peers map is
# live-empty on both clusters; cf178-hop H2-H7 retired the same round), and the
# honest-id law they carried now pins elsewhere: cf178-hop H1 re-anchors onto
# each lane's own RADIANCE_SERVED_ID env, and tests/pipeline-models M8-B pins
# the per-lane served scalars. The stale literals named the pre-cascade
# radiance-long-context pod — renamed by the card's C07 cascade — so keeping
# them would pin a dead engine id in a suite that grades nothing with it.]


def _peers(cfg: dict) -> dict:
    return cfg.get("peers") or {}


# --- T1: the retired hop is ABSENT, the survivor hop is exact -------------------


def yaml_strata_evidence() -> dict:
    import yaml

    return yaml.safe_load((L.TESTS_DIR / "evidence" / "strata-peers-expected.yaml").read_text())["strata"]


# --- T3: the re-captured goldens carry the post-move shapes ---------------------


def test_t4_gpu_ai_render_stays_radiance_free():
    """cf-160 C02 AC4 render-side twin of the parity grep: the strip removed the
    hops, so NO radiance peer key survives in the gpu-ai render (a stale hop
    answers 502 against a service that no longer exists there)."""
    cfg = L.rendered_config("gpu-ai")
    leftovers = [k for k in _peers(cfg) if k.startswith("radiance")]
    assert not leftovers, (
        f"cf-160 C02 AC4: radiance peer keys {leftovers} survive the gpu-ai render — the relocation "
        "strip is incomplete (comments may keep history; the config may not)"
    )


