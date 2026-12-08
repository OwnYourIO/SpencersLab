# cf-178 C03 fix round 2 — the cross-peer model-id uniqueness invariant
# (DECISIONS D36, from the D32 review blocker; chunks/C03.md "Tests" H8).
#
# Why this suite exists: the C03 review found that `peers.radiance` and
# `peers.radiance-long-context` both advertising
# qwen3.8-flash-next-radiance-long-context leaves that id with NO unqualified
# route. The rule lives in the PINNED router build
# (ghcr.io/mostlygeek/llama-swap unified-vulkan-266, internal/router/peer.go
# 177-185 — `if len(routes) != 1 { continue }`), and `ValidatePeerNamespace` does
# NOT reject the pair because the two fully-qualified names differ. So the config
# validates, the ArgoCD sync SUCCEEDS, and the breakage appears only when a
# client asks for the bare id — the worst failure shape a routing change can
# have. The base tree already held uniqueness and nothing pinned it: chart pytest
# 530 + the radiance chart's 392 + cf178-hop's arms all stayed green through the
# change that broke it.
#
# Scope: both cluster renders and both captured goldens, so the invariant guards
# the fleet rather than one cluster, and a re-capture cannot smuggle a second
# provider in through a fixture — the parity legs compare golden-vs-render
# subtree by subtree and neither side carries the cross-peer view.
#
# Run with the suite (per-directory): python3 -m pytest charts/llama-swap/tests -v

from __future__ import annotations

import copy

import pytest

import llama_swap_testlib as L

_ok, _ok_reason = L.helm_ready()
pytestmark = pytest.mark.skipif(not _ok, reason=_ok_reason)

# label -> reader. Goldens are read too: they are fixtures, but a golden holding
# a duplicate provider is a golden that will be copied back into values.
SOURCES = {
    "gpu-render": lambda: L.rendered_config("gpu").get("peers") or {},
    "gpu-golden": lambda: L.golden_config("gpu").get("peers") or {},
    "gpu-ai-render": lambda: L.rendered_config("gpu-ai").get("peers") or {},
    "gpu-ai-golden": lambda: L.golden_config("gpu-ai").get("peers") or {},
}

SHADOW_PEER = "cf178-fabricated-shadow-peer"


def _donor(peers: dict) -> str:
    """Name-ordered first peer that advertises at least one id — the peer whose id
    the fabricated control copies."""
    return sorted(k for k, v in peers.items() if (v.get("models") or []))[0]


def _fabricate_duplicate(peers: dict):
    """(peers-with-a-planted-duplicate, planted id, second provider name).

    A synthetic second hop advertising an id a REAL peer already carries — the
    cf-178 D32 shape (two Service-backed hops, one bare id) reproduced without
    needing a cluster that already has two peers, so the control also runs on the
    one-peer gpu-ai render. Nothing on disk is touched.
    """
    fake = copy.deepcopy(peers)
    donor = _donor(fake)
    victim = fake[donor]["models"][0]
    fake[SHADOW_PEER] = {
        "proxy": "http://cf178-fabricated.default.svc.cluster.local:8000",
        "models": [victim],
        "timeouts": {"responseHeader": 1800, "connect": 30},
        "filters": [],
    }
    return fake, victim, SHADOW_PEER


@pytest.mark.parametrize("label", sorted(SOURCES))
def test_h8_no_two_peers_advertise_the_same_model_id(label):
    """D36/AC8: every model id a peer advertises has EXACTLY ONE provider peer.

    The arm ends by re-running the same check against a fabricated duplicate, so a
    checker softened to always return empty cannot pass here (F16: a control that
    cannot fire is worse than none)."""
    peers = SOURCES[label]()
    assert peers, f"{label}: no peers subtree — the surface moved, this arm would pass vacuously"
    dupes = L.duplicate_peer_models(peers)
    assert not dupes, (
        f"{label}: model ids with more than one provider peer: {dupes} — the pinned router gives a "
        "bare id advertised by two peers NO unqualified route (internal/router/peer.go:177-185), "
        "ValidatePeerNamespace cannot see it, and the request fails after a clean sync (cf-178 D32)"
    )

    fabricated, victim, shadow = _fabricate_duplicate(peers)
    caught = L.duplicate_peer_models(fabricated)
    assert sorted(caught.get(victim) or []) == sorted([shadow, _donor(peers)]), (
        f"{label}: the fabricated duplicate was not caught with both providers "
        f"(victim {victim!r}, caught {caught}) — the uniqueness checker is vacuous"
    )
    # Only the planted id may be flagged: a checker that flags everything would
    # satisfy the leg above while telling the reader nothing about what moved.
    assert list(caught) == [victim], f"{label}: unrelated ids were flagged too: {caught}"


def test_h8_control_fabricated_duplicate_is_refused_naming_peers_and_id(tmp_path):
    """The land-assert for the arm above, standing on its own: two hops, one id,
    and the refusal message must name BOTH provider peers and the id.

    Written to disk in the pytest tmp dir first, so the plant is proven to
    round-trip and the check is proven to fire on a file — not only on an object
    built in memory."""
    import yaml

    real = L.rendered_config("gpu").get("peers") or {}
    assert not L.duplicate_peer_models(real), (
        "precondition broken: the shipped gpu render already has a duplicate provider"
    )

    victim = "qwen3.8-flash-next-radiance-long-context"
    host = "radiance-q27"  # a live peer keeps its own id; only the duplicate is added
    assert victim in real["radiance-long-context"]["models"], (
        "precondition broken: the honest id is no longer on radiance-long-context — update the plant"
    )
    fake = copy.deepcopy(real)
    fake[host]["models"] = list(fake[host]["models"]) + [victim]

    path = tmp_path / "gpu-peers-duplicate.yaml"
    path.write_text(yaml.safe_dump(fake, sort_keys=True))
    assert yaml.safe_load(path.read_text()) == fake, "fabricated peers did not survive the round-trip"

    dupes = L.duplicate_peer_models(yaml.safe_load(path.read_text()))
    assert list(dupes) == [victim], f"expected exactly {victim!r} to be flagged, got {dupes}"
    assert sorted(dupes[victim]) == sorted([host, "radiance-long-context"]), (
        f"the flag must name both provider peers, got {dupes[victim]}"
    )
    message = f"model ids with more than one provider peer: {dupes}"
    assert victim in message and host in message and "radiance-long-context" in message, (
        f"the refusal does not name both peers and the id: {message}"
    )


def test_h8_control_d35_retirement_legs_both_fire():
    """The D35 side of the same topology, both directions: the retired key coming
    BACK, and the honest id losing its sole provider, must each be refused — and
    the shipped tree must pass. Uniqueness alone would not catch the first (the
    retired hop plus the survivor is exactly one provider per id only when the
    survivor is dropped), so the retirement leg and the uniqueness leg are
    separate guards and both are proven able to fire."""
    ev = L.radiance_peers_evidence()
    real = L.rendered_config("gpu").get("peers") or {}
    L.retired_peer_absent(real, ev)  # the shipped tree passes

    readded = copy.deepcopy(real)
    readded["radiance"] = copy.deepcopy(readded["radiance-long-context"])
    with pytest.raises(AssertionError) as exc:
        L.retired_peer_absent(readded, ev)
    assert "peers.radiance is rendered" in str(exc.value), (
        f"the retired key coming back was refused for the wrong reason: {exc.value}"
    )
    # and the duplicate the re-add creates is ALSO caught by the uniqueness law
    assert L.duplicate_peer_models(readded), (
        "the D35 shape re-added without a uniqueness flag — the two laws disagree"
    )

    orphaned = copy.deepcopy(real)
    del orphaned["radiance-long-context"]
    with pytest.raises(AssertionError) as exc2:
        L.retired_peer_absent(orphaned, ev)
    assert "radiance-long-context" in str(exc2.value), (
        f"losing the sole provider was refused for the wrong reason: {exc2.value}"
    )


def test_h8_control_loader_refuses_an_unmarked_retirement_record(tmp_path, monkeypatch):
    """The retirement record's own guard: without `peer_retired` the file reads as
    a live hop spec, and the next reader would conform values to a peer that must
    not exist. Proven against a patched copy in the tmp dir — the shipped file is
    never modified."""
    raw = L.RADIANCE_PEERS_EVIDENCE.read_text()
    assert "peer_retired: true" in raw, "the shipped record lost its machine-readable marker"
    stripped = "\n".join(ln for ln in raw.splitlines() if not ln.strip().startswith("peer_retired:"))
    path = tmp_path / L.RADIANCE_PEERS_EVIDENCE.name
    path.write_text(stripped)
    monkeypatch.setattr(L, "RADIANCE_PEERS_EVIDENCE", path)
    with pytest.raises(AssertionError) as exc:
        L.radiance_peers_evidence()
    assert "peer_retired" in str(exc.value), (
        f"an unmarked record was refused for the wrong reason: {exc.value}"
    )
