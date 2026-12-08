# cf-143 C02 — the served-id single authority (chunks/C02.md Tests bullet 4).
# `--served-model-name qwen3.8-flash-next-radiance` is THE id: C04's peer
# models list, C05's catalog rows and C06's runbook all consume exactly this
# string (DECISIONS D7 — the honest new id; reusing …-strata-q4 is the
# three-way-collision confusion the naming law warns about). One pin here,
# every downstream surface conforms — the evidence/anchor pattern the repo
# already runs for modelPath.
#
# Red state at handoff (designed): red until C02; the peer-evidence leg reads
# the test-session fixture (exists) against the render (lands with C02/C04).
#
# Run per-directory: python3 -m pytest charts/radiance/tests -v

from __future__ import annotations

import pytest

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)


@helm_skip
def test_served_model_name_is_the_pinned_id():
    """The id is byte-unchanged by the C03 move — and its CARRIER moved twice
    since: D43 (2026-11-22) to the chart-owned wrapper's composed vector, then
    cf-161 R2/R6 to the boot-composed radiance.yaml, where the served id is
    the models: entry KEY (2.x argv is exactly ['--config', <path>] — there is
    no --served-model-name flag to read). The authority is proven at BOTH:
    the rendered env names it exactly, and the booted config carries it as
    its single models key."""
    comp = R.lane_composition("radiance")
    assert comp["env"].get(R.ENV_SERVED_ID) == R.SERVED_ID, (
        f"C03/D43: rendered env {R.ENV_SERVED_ID} is {comp['env'].get(R.ENV_SERVED_ID)!r}, want "
        f"{R.SERVED_ID!r} — env is the lane's id channel"
    )
    rendered = R.lane_rendered_config("radiance")
    assert list(rendered["cfg"]["models"]) == [R.SERVED_ID], (
        f"C02/R6: the booted config's models keys {list(rendered['cfg']['models'])}, want "
        f"EXACTLY ['{R.SERVED_ID}'] — the single id authority for C04/C05/C06 (D7; the 2.x "
        "carrier is the models KEY, not a flag)"
    )


@helm_skip
def test_served_id_matches_the_peer_evidence_single_source():
    """The radiance peer evidence (test-session single source, D13) names the
    same id the engine serves: if the chart flips --served-model-name without
    the evidence re-author, this reds BEFORE any render-time mismatch can
    reach the cluster.

    [2026-12-06 cf-178 ruling 4, dated — HONEST-ID re-aim]: this arm compared
    models_allowed against the FN lane's served id, which only held while the hop
    kept advertising the fn id across a proxy aimed at another lane — the D28/D35
    premise R2 falsified at the engine. The hop now advertises the id of the lane
    its proxy addresses, so the served-id equality moves to the present-tense
    field and is resolved against THAT lane's render, and models_allowed (the
    union of the append-only chain, DECISIONS D26) keeps the fn id as record.
    [2026-12-07 cf-178 owner ruling D35, dated]: this evidence file is now the
    RETIREMENT RECORD of the `radiance` peer key — charts/llama-swap's loader
    requires its peer_retired marker and the render legs assert the key's
    ABSENCE. What stays true of a retired hop is exactly what this chart reads:
    the honest id it last advertised, and the union that records it; nothing
    here treats the file as a live hop spec any more.]"""
    ev = R.radiance_peers_evidence()
    served_here = R.lane_composition(R.LONGCTX_APP_NAME)["env"].get(R.ENV_SERVED_ID)
    assert ev["models_must_include"] == [served_here], (
        f"cf-178 ruling 4: evidence present-tense list {ev['models_must_include']} != "
        f"[{served_here!r}] — the id the {R.LONGCTX_APP_NAME} engine this hop proxies actually "
        "serves (the honest-id law; a hop naming another id is refused at the router)"
    )
    assert sorted(ev["models_allowed"]) == sorted([R.SERVED_ID, R.LONGCTX_SERVED_ID]), (
        f"cf-178 D26: evidence models_allowed {ev['models_allowed']} is not the union of the "
        f"append-only chain ([{R.SERVED_ID}, {R.LONGCTX_SERVED_ID}]) — the fn lane's served id "
        "stays listed as ever-legitimately-served history, and a third entry is unauthored. "
        "Compared as sets: the loader's union law (llama_swap_testlib) is order-insensitive, so "
        "an order-only re-wrap of the file is not a change in meaning and must not redden here"
    )
    # [2026-12-03 D28, dated — DECOUPLING re-aim]: this arm held proxy ==
    # the fn lane's OWN svc DNS because pre-D28 those were ONE fact. D28
    # rules the fleet id to SERVE FROM a lane svc, not the fn svc — the
    # router proxy and the fn lane svc are two DIFFERENT facts, both pinned
    # here. [2026-12-05 owner ruling D35, dated: the boot-lane flip moved the
    # router home to the LONG-CONTEXT svc (i4r rests; its own dedicated peer
    # evidence keeps the i4r svc) — the arm re-aims to the derived
    # LONGCTX_PEER_URL, the D28 i4r era is record.] The fn svc string stays
    # rendered-but-unrouted either way (restoring a proxy==fn equality here
    # would silently undo D28/D35; EXPLORE D28 §1 exhausts the consumers).
    assert ev["proxy"] == R.LONGCTX_PEER_URL, (
        f"C04 evidence proxy {ev['proxy']!r} != the D35 router home {R.LONGCTX_PEER_URL!r} "
        "(the radiance-long-context lane svc, appset name law; D28's i4r home is era)"
    )
    assert ev["proxy"] != R.PEER_URL, (
        f"D28: evidence proxy equals the fn lane svc {R.PEER_URL!r} — the route flip is undone"
    )


def test_served_id_never_contains_strata():
    """The naming landmine made mechanical: a radiance-served id carrying
    "-strata" would collide the three-way record (engine-radiance vs
    vllm-radiance fork vs Strata) — the id must be exactly the honest new
    one, substring-clean of both retired names."""
    assert R.SERVED_ID == "qwen3.8-flash-next-radiance"
    for retired in ("strata", "vllm"):
        assert retired not in R.SERVED_ID, f"C02 D7: the served id embeds the {retired} era"


# --- cf-143 C15: the q27 peer, the same per-peer law at the second release -------


@helm_skip
def test_q27_served_id_matches_the_q27_peer_evidence_single_source():
    """C15 T2 ("extend per-peer"): the q27 evidence file (D13 per-key
    sibling — its own models_states chain) names the served id the q27
    subtree's --served-model-name renders, and the proxy equals the
    appset-derived q27 cluster DNS (no /v1 — the request path appends
    verbatim, the peer law is release-independent). Designed-red until
    C15-dev lands the radiance-q27 subtree: the render raises naming C15."""
    ev = R.radiance_q27_peers_evidence()
    assert ev["models_allowed"] == [R.Q27_SERVED_ID], (
        f"cf-143 C15: q27 evidence models_allowed {ev['models_allowed']} != [{R.Q27_SERVED_ID!r}]"
    )
    assert ev["proxy"] == R.Q27_PEER_URL, (
        f"cf-143 C15: q27 evidence proxy {ev['proxy']!r} != {R.Q27_PEER_URL!r} "
        "(gpu + appName radiance-q27 since cf-160 C02, the peers hop's host)"
    )
    R.render_q27()  # fail fast (naming C15) if the subtree never landed
    comp = R.lane_composition(R.Q27_APP_NAME)
    env_id = comp["env"].get(R.ENV_SERVED_ID)
    assert env_id == ev["models_allowed"][0], (
        f"C15/D43: q27 rendered env {R.ENV_SERVED_ID}={env_id!r}, want the evidence id — env is "
        "the lane's id channel"
    )
    rendered = R.lane_rendered_config(R.Q27_APP_NAME)
    assert list(rendered["cfg"]["models"]) == ev["models_allowed"], (
        f"cf-143 C15: q27 booted config carries models keys {list(rendered['cfg']['models'])}, "
        "want the evidence id — the q27 lane gets ONE served-id authority (the fn D7 pattern; "
        "2.x carrier = the models KEY, R6)"
    )
    for retired in ("strata", "vllm"):
        assert retired not in R.Q27_SERVED_ID, f"cf-143 C15: the q27 id embeds the {retired} era"
