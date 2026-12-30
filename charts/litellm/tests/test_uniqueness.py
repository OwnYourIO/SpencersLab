# AD-441 C01 uniqueness contract — exposed-name uniqueness, narrowed law
# (chunks/C01.md Tests, DECISIONS D19/D27): every name the front lists on
# /v1/models (model_name groups ∪ model_group_alias keys) resolves exactly
# once, EXCEPT the sanctioned group duplicates — Medium ×4 (AD-519 C07),
# Experiment ×2 and Speak ×2 (C31), each with distinct model_info.ids and the ruled
# order set inside litellm_params. Two providers of one bare id silently
# strand it — the config validates, the sync succeeds, and the breakage
# surfaces only when a client asks for the name — so a fabricated
# control that cannot fire is worse than none: every control below
# plants exactly one violation and asserts it is caught alone.

from __future__ import annotations

import copy

import pytest

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)


def _cfg():
    A.require_chart("C02")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    return A.rendered_config()


def _one(cfg, name):
    """The single row for a singleton name — a missing row is a
    designed-red (C01 has not renamed the surface yet), not a harness
    error."""
    hits = [e for e in cfg["model_list"] if str(e.get("model_name")) == name]
    assert len(hits) == 1, f"teeth harness: {name} ×{len(hits)} — C01's tier surface has not landed"
    return hits[0]


def _group_member(cfg, name, want):
    """A donor member of a sanctioned group, which legitimately carries
    `want` rows — the count arm, not a singleton assert, is what the
    control then breaks by appending one more member."""
    hits = [e for e in cfg["model_list"] if str(e.get("model_name")) == name]
    assert len(hits) == want, \
        f"teeth harness: {name} ×{len(hits)}, want the sanctioned ×{want} — C01's tier surface has not landed"
    return hits[0]


def test_ac2_exposed_names_unique_under_the_narrowed_law():
    cfg = _cfg()
    surface = A.exposed_surface(cfg)
    assert surface, "empty exposed surface — the config moved shape, this arm would pass vacuously"
    violations = A.uniqueness_violations(cfg)
    assert not violations, (
        f"exposed names breaking the narrowed law: {violations} — Medium ×4, "
        "Experiment ×2 and Speak ×2 (distinct ids, ruled order sets) are the "
        "only sanctioned duplicates; every other name resolves exactly once"
    )
    # The raw counter still flags the sanctioned pairs by design — the
    # narrowed view above, not the counter, is the law.
    assert set(A.duplicate_exposed(cfg)) == {"Medium", "Experiment", "Speak"}, (
        f"raw duplicate counter flags {sorted(A.duplicate_exposed(cfg))}, want exactly the "
        "sanctioned Medium/Experiment/Speak pairs")


def test_ac2_control_second_small_is_caught_alone():
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    twin = copy.deepcopy(_one(planted, "Small"))
    planted["model_list"].append(twin)
    violations = A.uniqueness_violations(planted)
    assert list(violations) == ["Small"], \
        f"a second Small escaped (flagged {violations}) — the uniqueness checker is vacuous"


def test_ac2_control_fifth_medium_is_caught_alone():
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    twin = copy.deepcopy(_group_member(planted, "Medium", 4))
    planted["model_list"].append(twin)
    violations = A.uniqueness_violations(planted)
    assert list(violations) == ["Medium"], \
        f"a fifth Medium escaped (flagged {violations}) — the sanctioned count is exactly 4"


def test_ac2_control_third_experiment_is_caught_alone():
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    twin = copy.deepcopy(_group_member(planted, "Experiment", 2))
    planted["model_list"].append(twin)
    violations = A.uniqueness_violations(planted)
    assert list(violations) == ["Experiment"], \
        f"a third Experiment escaped (flagged {violations}) — the sanctioned count is exactly 2"


def test_ac2_control_third_speech_is_caught_alone():
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    twin = copy.deepcopy(_group_member(planted, "Speak", 2))
    planted["model_list"].append(twin)
    violations = A.uniqueness_violations(planted)
    assert list(violations) == ["Speak"], \
        f"a third Speak escaped (flagged {violations}) — the sanctioned count is exactly 2 (C31)"


def test_ac2_control_medium_as_alias_key_is_caught_alone():
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    planted.setdefault("router_settings", {}).setdefault("model_group_alias", {})["Medium"] = "Small"
    violations = A.uniqueness_violations(planted)
    assert list(violations) == ["Medium"], \
        f"Medium as an alias key escaped (flagged {violations}) — alias keys stay disjoint"


def test_ac2_control_duplicate_member_id_is_caught_alone():
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    medium = [e for e in planted["model_list"] if str(e.get("model_name")) == "Medium"]
    assert len(medium) == 4, "teeth harness: Medium is not a four-member group"
    medium[1].setdefault("model_info", {})["id"] = medium[0]["model_info"]["id"]
    violations = A.uniqueness_violations(planted)
    assert list(violations) == ["Medium"], \
        f"a duplicated Medium model_info.id escaped (flagged {violations}) — members collide on identity"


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
    violations = A.uniqueness_violations(cfg)
    assert list(violations) == [donor], (
        f"the alias-shadows-group plant did not survive helm into the render (flagged {violations})"
    )