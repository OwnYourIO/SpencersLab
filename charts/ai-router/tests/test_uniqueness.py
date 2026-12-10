# C02 config-behaviour contract, part 2 — exposed-name uniqueness
# (chunks/C02.md AC2, the cf-178 law D13 makes mandatory): every name the
# front lists on /v1/models (model_name groups ∪ model_group_alias keys)
# resolves EXACTLY ONCE. Two providers of one bare id silently strand it —
# the config validates, the sync succeeds, and the breakage surfaces only
# when a client asks for the name (test_peer_uniqueness.py is the precedent
# this suite mirrors, including its fabricated-control law: an arm that
# cannot fire is worse than none).
#
# Live re-probes backing this ticket's contracts: airouter_testlib.py header
# (agent-test, 2026-12-09).

from __future__ import annotations

import copy

import pytest

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

SHADOW = "cf179-fabricated-shadow"


def _cfg():
    A.require_chart("C02")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    return A.rendered_config()


def test_ac2_exposed_names_unique():
    cfg = _cfg()
    surface = A.exposed_surface(cfg)
    assert surface, "empty exposed surface — the config moved shape, this arm would pass vacuously"
    dupes = A.duplicate_exposed(cfg)
    assert not dupes, (
        f"exposed names with more than one provider: {dupes} — LiteLLM resolves the first matching "
        "kind and a twice-carried name gets no clean route (cf-178 D32 class, D13 law)"
    )
    # Fabricated control on the live surface: the SAME name as a second
    # model_name group AND as a model_group_alias key — both collision kinds
    # must be caught, and only the planted name may be flagged.
    planted = copy.deepcopy(cfg)
    donor = sorted(surface)[0]
    shadow_entry = copy.deepcopy(next(e for e in planted["model_list"] if str(e.get("model_name")) == donor))
    shadow_entry["model_name"] = SHADOW
    planted["model_list"].append(shadow_entry)
    planted.setdefault("router_settings", {}).setdefault("model_group_alias", {})[SHADOW] = donor
    caught = A.duplicate_exposed(planted)
    assert list(caught) == [SHADOW], f"the fabricated shadow was not caught alone (caught {caught}) — vacuous checker"
    assert caught[SHADOW] == ["model_name", "model_group_alias"], caught[SHADOW]


def test_ac2_control_group_shadowing_group():
    """The second collision kind, standing on its own: a planted duplicate of
    a REAL group name (the classic double-provider shape)."""
    cfg = _cfg()
    real = A.exposed_surface(cfg)
    assert not A.duplicate_exposed(cfg), "precondition broken: the shipped config already double-carries a name"
    victim = next(n for n, src in real.items() if src == ["model_name"])
    planted = copy.deepcopy(cfg)
    twin = copy.deepcopy(next(e for e in planted["model_list"] if str(e.get("model_name")) == victim))
    planted["model_list"].append(twin)
    dupes = A.duplicate_exposed(planted)
    assert list(dupes) == [victim] and dupes[victim] == ["model_name", "model_name"], (
        f"the planted group twin escaped (flagged {dupes}) — the uniqueness checker is vacuous"
    )


def test_ac2_round_trip_through_helm(tmp_path):
    """The plant must survive the REAL render, not just memory: overlay the
    chart's own config plus a shadow alias, re-render, re-check (proves the
    checker fires on the ConfigMap DATA the proxy will actually load)."""
    A.require_chart("C02")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    base = A.chart_values().get("config") or {}
    assert base, "chart values carry no config yet (C01 starter missing — see test_render)"
    donor = str(base["model_list"][0]["model_name"])
    mutated = copy.deepcopy(base)
    mutated["router_settings"] = dict(mutated.get("router_settings") or {})
    mutated["router_settings"]["model_group_alias"] = dict(mutated["router_settings"].get("model_group_alias") or {})
    mutated["router_settings"]["model_group_alias"][donor] = donor  # name shadows its own group
    docs = A.render_docs_overlay({"config": mutated})
    import yaml
    cms = [d for d in docs if d.get("kind") == "ConfigMap" and "config.yaml" in (d.get("data") or {})]
    assert len(cms) == 1, f"plant render lost the config ConfigMap ({len(cms)} found)"
    cfg = yaml.safe_load(cms[0]["data"]["config.yaml"])
    dupes = A.duplicate_exposed(cfg)
    assert donor in dupes and len(dupes[donor]) >= 2, (
        f"the alias-shadows-group plant did not survive helm into the render (flagged {dupes})"
    )
