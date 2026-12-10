# cf-143 C04 — the radiance peer join contract (chunks/C04.md Tests,
# bullets 1-2; the Q5 coexistence rule made executable from the SPEC side),
# RE-AIMED by 2026-11-cf-160 C02 (2026-11-28): the fleet relocated to the gpu
# cluster, so this suite's radiance legs run against the GPU outer llama-swap
# render and the evidence-sanctioned hosts are gpu-radiance-* (D13 — dev
# conforms values to the evidence files, never the reverse).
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

# [2026-12-06 cf-178 ruling 4] Re-pinned to the id the radiance-long-context pod
# actually serves: a peer hop advertises exactly its engine's --served-model-name
# (the honest-id law), and the suffix-less public id is retired — it still names
# a declared catalog row, so an old literal fails loudly at the router.
SERVED_ID = "qwen3.8-flash-next-radiance-long-context"
# The id the fleet retired (cf-178 ruling 4b): still a declared catalog row, now
# served by NO peer, so an old runner literal fails loudly at the router instead
# of silently landing on a lane that does not hold its context window.
RETIRED_PUBLIC_ID = "qwen3.8-flash-next-radiance"


def _peers(cfg: dict) -> dict:
    return cfg.get("peers") or {}


# --- T1: the retired hop is ABSENT, the survivor hop is exact -------------------


def test_t1_gpu_peers_radiance_hop_retired():
    """cf-178 owner ruling D35 (from the D32 review blocker): `peers.radiance` is
    RETIRED — the key must not render at all.

    The pinned router (llama-swap unified-vulkan-266, internal/router/peer.go
    177-185) gives a bare model id advertised by more than one peer NO unqualified
    route, and ValidatePeerNamespace cannot see the pair because the two FQNs
    differ: the config validates, the sync succeeds, requests fail. So the
    cf-178 ruling-4 hop — a second provider of the honest id beside the
    lane-named hop — was retired in favour of the lane-named one. This arm
    enforces the absence AND the sole-provider fact on the survivor, plus the
    accepted shape of the retired public id (no provider, loud refusal)."""
    peers = _peers(L.rendered_config("gpu"))
    ev = L.radiance_peers_evidence()
    L.retired_peer_absent(peers, ev)
    assert RETIRED_PUBLIC_ID not in {m for hop in peers.values() for m in (hop.get("models") or [])}, (
        f"{RETIRED_PUBLIC_ID!r} is advertised by a peer — the retirement ruled it provider-less "
        "(a hop advertising an id its engine does not serve is the dishonest-id shape cf-178 "
        "ruling 4 removed)"
    )


def test_t1_gpu_survivor_radiance_long_context_block_exact():
    """cf-160 C02 AC2 (era: cf-143 C04 T1 at gpu-ai), re-aimed by cf-178 D35 onto
    the hop that now serves the honest id ALONE: proxy URL with NO /v1
    (request-path-appends law), single model id, timeouts responseHeader 1800 /
    connect 30, filters.setParams "priority?" = 0 (radiance-long-context's OWN
    DEFAULT class — the D35 boot lane, which rests nothing and serves at the
    bottom of the higher-wins ladder), no apiKey (D8 keyless).

    The duties are the ones the retired `peers.radiance` row used to hold; they
    did not shrink, they moved to the hop whose proxy, models and floor are the
    present tense (evidence/radiance-long-context-peers-expected.yaml, D13)."""
    peers = _peers(L.rendered_config("gpu"))
    assert "radiance-long-context" in peers, (
        "cf-178 D35: rendered gpu config has no peers.radiance-long-context — the sole provider of "
        f"{SERVED_ID!r} is gone, so the honest id has no route at all"
    )
    ev = L.radiance_lane_peers_evidence("radiance-long-context")
    peer = peers["radiance-long-context"]
    assert peer == L.expected_radiance_lane_peer(ev, peer.get("models")), (
        "cf-178 D35: peers.radiance-long-context is not the evidence-derived sanctioned block "
        "(evidence/radiance-long-context-peers-expected.yaml is the single source; dev conforms values)"
    )
    assert "/v1" not in peer.get("proxy", ""), (
        f"cf-178 D35: peer proxy {peer.get('proxy')!r} carries a /v1 suffix — the request "
        "path is appended verbatim, a suffix would double-prefix every route"
    )
    assert peer.get("proxy") == "http://gpu-radiance-long-context.default.svc.cluster.local:8000", (
        "cf-178 D35: proxy is not the gpu-radiance-long-context Service cluster DNS — the roster key "
        "and the svc must agree (appset name law gpu-<appName>), and D35 kept this lane as the "
        "honest id's only home"
    )
    assert peer.get("models") == [SERVED_ID], (
        f"cf-178 D35: models {peer.get('models')!r} must be exactly [{SERVED_ID!r}] — "
        "explicit ids (peers is not a blanket URL proxy) and the id equals the lane's "
        "RADIANCE_SERVED_ID: the pod validates the requested name, so any other id — the retired "
        "public one included — answers a loud unknown-model refusal at the router (cf-178 ruling 4)"
    )
    assert peer.get("timeouts") == {"responseHeader": 1800, "connect": 30}, (
        f"cf-178 D35: timeouts {peer.get('timeouts')!r}, want 1800/30 (cold-load first-byte knob)"
    )
    floor = ((peer.get("filters") or {}).get("setParams") or {}).get("priority?")
    assert floor == 0, (
        f"cf-178 D35: filters.setParams 'priority?' floor is {floor!r}, want 0 — this lane's own "
        "default class under radiance's higher-wins polarity (D19 ladder, ranks not stolen)"
    )
    assert floor == ((ev.get("filters") or {}).get("setParams") or {}).get("priority?"), (
        f"cf-178 D35: the rendered floor {floor!r} left the evidence's {ev.get('filters')!r} — the "
        "evidence file is the single source (D13)"
    )
    assert "apiKey" not in peer, "cf-178 D35: a peer apiKey contradicts the keyless ruling D8"


# --- T2a: gpu-ai peers.strata PRESENT-and-UNCHANGED (AC8) -----------------------


def test_t2a_gpu_ai_peers_strata_present_unchanged():
    cfg = L.rendered_config("gpu-ai")
    peers = _peers(cfg)
    assert "strata" in peers, (
        "cf-160 C02 T2a: peers.strata MISSING from the gpu-ai render — the APU-only strata box keeps "
        "serving its own ids locally (C04); removing the hop here breaks gpu's cross-cluster hop target (AC8)"
    )
    strata_ev = yaml_strata_evidence()
    s = peers["strata"]
    assert set(s) == {"proxy", "models", "timeouts"}, (
        f"cf-160 C02 T2a: the strata peer keys are {sorted(set(s))}, want exactly "
        "{proxy, models, timeouts} — the block is byte-stable through the relocation (AC8)"
    )
    assert s["proxy"] == strata_ev["proxy"] and s["timeouts"] == strata_ev["timeouts"], (
        "cf-160 C02 T2a: strata proxy/timeouts moved — the gpu-ai strata peer block must be "
        "identical to its evidence file before AND after the relocation"
    )
    served = set(S.inner_config(L.render_docs("gpu-ai"))["models"])
    assert s["models"] == S.expected_strata_peers(served), (
        "cf-160 C02 T2a: strata models left the sanctioned wave — the relocation never moves the "
        "MoE lane's arena routing"
    )


# --- T2b: gpu peers.strata — THE cross-cluster hop (C02 AC6) --------------------


def test_t2b_gpu_peers_strata_cross_cluster():
    """One deliberate no-precedent hop (DECISIONS 2026-11-28): all other hops in
    the repo are *.svc.cluster.local release names. gpu's strata hop targets
    gpu-ai's ai-llama-swap host — the ONLY gpu-ai router host surviving the
    C03 public cutover (never the retiring `llama` public host, and `llama-moe`
    never existed on gpu-ai). The five strata ids ride VERBATIM so the loop
    literals (gpu-ai/qwen3.8-flash-next-strata-q4 et al.) resolve through the
    gpu router. Keyless; timeouts 1800/30."""
    cfg = L.rendered_config("gpu")
    peers = _peers(cfg)
    s = peers.get("strata") or {}
    assert s.get("proxy") == "https://ai-llama-swap.spencerslab.com", (
        f"cf-160 C02 AC6: gpu peers.strata proxy is {s.get('proxy')!r}, want "
        "https://ai-llama-swap.spencerslab.com — the cross-cluster hop target is fixed by DECISIONS; "
        "a stray hop to llama.gpu-ai or a cluster-DNS name routes strata into a retiring host"
    )
    strata_ev = yaml_strata_evidence()
    assert s.get("models") in strata_ev["models_states"], (
        f"cf-160 C02 AC6: gpu strata hop models {s.get('models')!r} left the sanctioned strata wave "
        f"{strata_ev['models_states']} — five ids verbatim, no drift"
    )
    assert "https://ai-llama-swap" in s.get("proxy", "") and "/v1" not in s.get("proxy", ""), (
        "cf-160 C02 AC6: hop-shape law survives the cross-cluster move (no /v1 — paths append verbatim)"
    )
    assert "apiKey" not in s, (
        "cf-160 C02 AC6: an apiKey on the cross-cluster hop contradicts the keyless-both-sides ruling"
    )
    assert s.get("timeouts") == {"responseHeader": 1800, "connect": 30}, (
        f"cf-160 C02 AC6: strata hop timeouts {s.get('timeouts')!r}, want 1800/30"
    )


def yaml_strata_evidence() -> dict:
    import yaml

    return yaml.safe_load((L.TESTS_DIR / "evidence" / "strata-peers-expected.yaml").read_text())["strata"]


# --- T3: the re-captured goldens carry the post-move shapes ---------------------


def test_t3_golden_relocation_shapes():
    """cf-160 C02 AC2/AC8 golden halves (era: cf-radiance C05 + the U-6
    six-peer gpu-ai capture — CLOSED by the relocation; cf-161 C03 re-freezes
    the gpu shape again): gpu-ai's golden peers collapse to the strata hop
    alone; gpu's golden carries the EIGHT-key subtree (seven radiance hops —
    the four relocated, cf-161's rebased radiance-q27-i4r, the rework round's
    radiance-i4r, C04's radiance-long-context and D40's radiance-q435 — plus
    strata), and the i4r hop's floor byte at the routed 0 (the golden equals the
    peers block after the C04 flip — AC6). The capture update rides the landing
    round as this leg's paired obligation, per TEST_SPEC §1 (never a dev edit):
    chunks/C03.md/C04.md scope the change EXACTLY ("the golden carries only the
    new hop"), so the landing move is the surgical peers-block edit of the
    rendered bytes — a full re-render would fold unrelated model-roster drift
    into the parity baseline; these arms are red until values + goldens land in
    one wave.
    [2026-12-07 cf-178 owner ruling D35, dated]: `radiance` is retired, so its
    ABSENCE is part of the capture (a golden that still held it would bless the
    doubly-provided id the pinned router cannot route). Read beside cf-161 D40's
    radiance-q435 that makes the capture EIGHT keys, not nine. The per-lane loop
    walks the evidenced-lane tuple instead of a hand-list, which restores the
    golden leg for radiance-q27-i4r: cf-161's fifth hop joined the constant, this
    literal tuple was never updated.
    [2026-12-10 cf-161 D55, dated]: the q435 TP2 sibling's hop joins the capture —
    NINE keys now, eight radiance hops + strata; the EIGHT-key sentence above is
    the D40-day record. The re-capture of this wave rode the test lane's golden
    edit (paired obligation, TEST_SPEC §1)."""
    gpu_golden = L.golden_config("gpu")
    gp = _peers(gpu_golden)
    # DERIVED, so the landing round that adds a lane cannot leave this literal
    # behind: the q27 era hop + strata + every lane that owns a peers evidence
    # file (cf-161 D40). The retired `radiance` has no lane tuple to join — the
    # absence leg below is what enforces its staying out.
    assert set(gp) == {"radiance-q27", "strata"} | set(L.EVIDENCED_RADIANCE_LANES), (
        f"cf-160 C02 / cf-161 C03+C04+D40+D55 + cf-178 D35: golden/gpu peers keys {sorted(gp)} — gpu's "
        "golden is not the nine-peer capture (eight radiance hops + strata, peers.radiance retired); "
        "re-capture rides the landing round"
    )
    ai_golden = L.golden_config("gpu-ai")
    ap = _peers(ai_golden)
    assert set(ap) == {"strata"}, (
        f"cf-160 C02 AC8: golden/gpu-ai peers keys {sorted(ap)} — the gpu-ai golden must lose exactly "
        "the four radiance hops and keep strata byte-unchanged"
    )
    gpu_cfg = L.rendered_config("gpu")
    assert gp == _peers(gpu_cfg), (
        "cf-160 C02 T3: the gpu golden's peers subtree diverges from the fresh render — "
        "re-capture per TEST_SPEC §1 with the landing round (paired obligation)"
    )
    assert ap == _peers(L.rendered_config("gpu-ai")), (
        "cf-160 C02 AC8: the gpu-ai golden's peers diverge from the fresh render"
    )
    # cf-178 D35: the golden's radiance leg is now an ABSENCE leg — a capture
    # that still carried the retired hop would bless a second provider of the
    # honest id, and the parity pair law (golden == render, above) means this is
    # also where a re-added hop in the golden reddens.
    L.retired_peer_absent(gp, L.radiance_peers_evidence())
    ev27 = L.radiance_q27_peers_evidence()
    assert gp["radiance-q27"] == L.expected_radiance_q27_peer(ev27, gp["radiance-q27"].get("models")), (
        "cf-160 C02 T3: the golden's radiance-q27 block is not ITS OWN evidence-sanctioned shape "
        "(D13 per-key; floor 4, no /v1, no apiKey)"
    )
    for lane in L.EVIDENCED_RADIANCE_LANES:
        ev_lane = L.radiance_lane_peers_evidence(lane)
        assert gp[lane] == L.expected_radiance_lane_peer(ev_lane, gp[lane].get("models")), (
            f"cf-160 C02 T3: the golden's {lane} block is not ITS OWN evidence-sanctioned shape "
            "(D13 per-key; its own default-class floor, no /v1, no apiKey)"
        )


# --- T4: the other cluster stays clean (parity negatives) -----------------------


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


def test_t4_gpu_golden_gains_radiance_text():
    """The era inversion: cf-143 C04's HOLD said the gpu golden must carry NO
    radiance text. cf-160 C02 relocates the fleet, so the gpu golden MUST carry
    it — the golden names gpu-radiance-* hop hosts, and gpu-ai's golden may
    name them only as removed history (which a rendered config.yaml never
    does — comments do not render, so a bare absence check is exact).
    [2026-12-07 cf-178 owner ruling D35, dated]: the anchor hop moved from the
    retired `radiance` key to the lane-named hop that serves the honest id, and
    the derived equality now reads THAT lane's own evidence file."""
    path = L.GOLDEN_DIR / "gpu.config.yaml"
    text = path.read_text()
    # [2026-12-03 D28, dated — MEANINGFUL RE-PIN]: the era check below was the
    # substring "gpu-radiance" in the golden — after the route flip EVERY host
    # in the file contains it, so the substring went VACUOUS (a check that
    # cannot fail). The replacement is derived, not literal: the golden hop's
    # proxy must EQUAL the evidence-sanctioned proxy exactly (parsed equality —
    # an evidence-only drift reddens here even when the render-side pair law is
    # elsewhere satisfied), and the exact URL string must be legible in the text.
    anchor = "radiance-long-context"
    ev_proxy = L.radiance_lane_peers_evidence(anchor)["proxy"]
    golden_peer_proxy = (_peers(L.golden_config("gpu")).get(anchor) or {}).get("proxy")
    assert golden_peer_proxy == ev_proxy, (
        f"cf-178 D35 T4: the golden peers.{anchor}.proxy is {golden_peer_proxy!r}, want the "
        f"evidence-sanctioned {ev_proxy!r} — the evidence file is the single source (D13) and the "
        "golden's paired byte must ride the same wave"
    )
    assert ev_proxy in text, (
        "cf-178 D35 T4: the gpu golden carries no gpu-radiance hop host matching the evidence "
        "proxy — it is not the current-era capture (designed-red until the landing round)"
    )
    assert "gpu-ai-radiance" not in text, (
        "cf-160 C02 AC4: a gpu-ai-radiance host sits in the GPU golden — the golden would bless "
        "the stale hop (parity grep twin; after cf-161 C03's re-freeze no evidence file names "
        "gpu-ai radiance hosts either — this check has no exempt surface anymore)"
    )
