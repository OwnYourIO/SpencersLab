# AD-437 C27 chart FORM multi-model fleet extension (agent-test).
#
# Grades the C27 FORM contract from chunks/C27.md: a release may author
# `app-template.models:` instead of the single modelPath/radianceFetch/env
# shape; the fetch and serve FORMs then expand one stage / one `models:`
# entry per list member, in list order. When `models:` is absent both FORMs
# render the single-entry bytes (the five required envs stay the path).
# Fleet knobs (pin/park/flex/priority) emit only when set; every entry
# requires the five RADIANCE_* fields plus fetch lfsSha/url/marker, and a
# missing one fails the render loudly (Helm `required`), never silently.

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import pytest
import yaml

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)


def _entry(**over):
    base = {
        "RADIANCE_MODEL_PATH": "/models/radiance/fixture-a.rad",
        "RADIANCE_SERVED_ID": "fixture-a",
        "RADIANCE_TP": "1",
        "RADIANCE_MAX_MODEL_LEN": "4096",
        "RADIANCE_KV_CACHE_DTYPE": "bf16",
        "RADIANCE_MAX_NUM_SEQS": "8",
        "fetch": {
            "lfsSha": "a" * 64,
            "url": "https://example.invalid/fixture-a.rad",
            "marker": "/models/radiance/.staged-$LFS_SHA",
        },
    }
    base.update(over)
    return base


def _rendered_docs(entries):
    rc, stdout, stderr = R.render_models_overlay(entries)
    assert rc == 0, f"fleet fixture render failed (rc={rc}):\n{stderr}"
    return [d for d in yaml.safe_load_all(stdout) if d]


def _composed_config(docs):
    hit = R.serve_script_from_render(docs)
    assert hit is not None, "no serve FORM in the fleet fixture render"
    facts = R.compose_serve_argv(hit[2], {})
    assert facts["rc"] == 0 and facts["config"], (
        f"fleet serve FORM did not compose (rc={facts['rc']}, stderr={facts['stderr'][:200]!r})")
    return yaml.safe_load(facts["config"]), hit[2]


@helm_skip
def test_c27_multi_entry_render_shape_and_knob_emission():
    """AC2: a 3-entry fixture (pin, park, flex) renders a models: file with
    one entry per member, in list order, knobs emitted only when set, and
    priority as any integer (including a negative one)."""
    entries = [
        _entry(pin=True, priority=100),
        _entry(RADIANCE_SERVED_ID="fixture-b", RADIANCE_MODEL_PATH="/models/radiance/fixture-b.rad",
               park=True, priority=-5),
        _entry(RADIANCE_SERVED_ID="fixture-c", RADIANCE_MODEL_PATH="/models/radiance/fixture-c.rad",
               flex=True),
    ]
    cfg, _ = _composed_config(_rendered_docs(entries))
    assert list(cfg["models"]) == ["fixture-a", "fixture-b", "fixture-c"], (
        f"fleet models keys {list(cfg['models'])}, want authored list order")
    assert cfg["models"]["fixture-a"] == {
        "model": "/models/radiance/fixture-a.rad", "tp": 1, "max-model-len": 4096,
        "max-num-seqs": 8, "kv-cache-dtype": "bf16", "pin": True, "priority": 100}, (
        f"pin entry drifted: {cfg['models']['fixture-a']}")
    assert cfg["models"]["fixture-b"]["park"] is True \
        and cfg["models"]["fixture-b"]["priority"] == -5 \
        and "pin" not in cfg["models"]["fixture-b"] \
        and "flex" not in cfg["models"]["fixture-b"], (
        f"park entry knob emission drifted: {cfg['models']['fixture-b']}")
    assert cfg["models"]["fixture-c"]["flex"] is True \
        and "priority" not in cfg["models"]["fixture-c"] \
        and "pin" not in cfg["models"]["fixture-c"] \
        and "park" not in cfg["models"]["fixture-c"], (
        f"flex entry knob emission drifted: {cfg['models']['fixture-c']}")
    assert cfg["server"] == {"port": 8000, "host": "::"}, (
        f"fleet server spine drifted: {cfg['server']}")


@helm_skip
def test_c27_fetch_form_expands_one_stage_per_entry():
    """AC2 fetch side: the fetch FORM carries one stage per entry, in order,
    each with its own PACK/LFS_SHA/URL/MARKER bytes."""
    entries = [_entry(),
               _entry(RADIANCE_SERVED_ID="fixture-b", RADIANCE_MODEL_PATH="/models/radiance/fixture-b.rad",
                      fetch={"lfsSha": "b" * 64,
                             "url": "https://example.invalid/fixture-b.rad",
                             "marker": "/models/radiance/.staged-$LFS_SHA"})]
    docs = _rendered_docs(entries)
    hit = R.init_script_from_render(docs)
    assert hit is not None, "no fetch FORM in the fleet fixture render"
    script = hit[2]
    assert script.count('PACK="/models/radiance/fixture-a.rad"') == 1 \
        and script.count('PACK="/models/radiance/fixture-b.rad"') == 1, (
        "fetch FORM did not expand one stage per entry")
    assert script.index("fixture-a.rad") < script.index("fixture-b.rad"), (
        "fetch stages are out of authored list order")
    assert 'LFS_SHA="' + "b" * 64 + '"' in script, "second entry's lfsSha missing from fetch FORM"


@pytest.mark.parametrize("drop,needle", [
    ("RADIANCE_MODEL_PATH", "models entry missing RADIANCE_MODEL_PATH"),
    ("RADIANCE_SERVED_ID", "models entry missing RADIANCE_SERVED_ID"),
    ("RADIANCE_TP", "models entry missing RADIANCE_TP"),
    ("RADIANCE_MAX_MODEL_LEN", "models entry missing RADIANCE_MAX_MODEL_LEN"),
    ("RADIANCE_KV_CACHE_DTYPE", "models entry missing RADIANCE_KV_CACHE_DTYPE"),
])
@helm_skip
def test_c27_missing_required_field_fails_loud(drop, needle):
    """AC1 fail-loud: an entry missing a required field refuses the render
    with a named error, never a partial fleet."""
    entry = _entry()
    del entry[drop]
    rc, _stdout, stderr = R.render_models_overlay([entry])
    assert rc != 0, f"render succeeded with {drop} missing — the required law is dead"
    assert needle in stderr, f"render refusal does not name {drop}: {stderr[:400]!r}"


@pytest.mark.parametrize("drop", ["lfsSha", "url", "marker"])
@helm_skip
def test_c27_missing_fetch_scalar_fails_loud(drop):
    """AC1 fail-loud: an entry missing a fetch scalar refuses the render."""
    entry = _entry()
    del entry["fetch"][drop]
    rc, _stdout, stderr = R.render_models_overlay([entry])
    assert rc != 0, f"render succeeded with fetch.{drop} missing"
    assert f"fetch.{drop} required" in stderr, f"refusal does not name fetch.{drop}: {stderr[:400]!r}"


@helm_skip
def test_c27_seqs_defaults_to_8_when_entry_omits_it():
    """The fleet FORM's seqs default is the shipped byte 8 — an entry that
    omits RADIANCE_MAX_NUM_SEQS renders 8, never an engine default."""
    entry = _entry()
    del entry["RADIANCE_MAX_NUM_SEQS"]
    cfg, _ = _composed_config(_rendered_docs([entry]))
    assert cfg["models"]["fixture-a"]["max-num-seqs"] == 8, (
        f"seqs-less entry rendered {cfg['models']['fixture-a']}, want max-num-seqs 8")


@helm_skip
def test_c27_fleet_headroom_is_flat_and_single_entry_keeps_top_level_memory():
    """Headroom FORM fix (EXPLORE glimmer fleet render, 2026-12-23): a
    fleet entry authoring RADIANCE_GPU_HEADROOM_MIB renders a flat
    `gpu-headroom-mib` directly under `models.<id>` — the engine's
    per-model allowance — never a nested `memory:` sub-block, which
    the parser refuses (`models.<id>.memory is not a key`). The
    assertions read the parsed radiance.yaml by path, not by leaf
    name: a leaf-tolerant read would bless the nested shape again,
    since `memory.gpu-headroom-mib` and `gpu-headroom-mib` share the
    leaf. The single-entry FORM keeps its top-level `memory:` block
    untouched."""
    entries = [
        _entry(RADIANCE_GPU_HEADROOM_MIB="256", pin=True, priority=100),
        _entry(RADIANCE_SERVED_ID="fixture-b", RADIANCE_MODEL_PATH="/models/radiance/fixture-b.rad",
               flex=True),
    ]
    cfg, _ = _composed_config(_rendered_docs(entries))
    assert cfg["models"]["fixture-a"].get("gpu-headroom-mib") == 256, (
        f"headroom entry rendered {cfg['models']['fixture-a']}, want flat gpu-headroom-mib: 256")
    for served, entry in cfg["models"].items():
        assert "memory" not in entry, (
            f"models.{served} carries a nested memory: block — the engine rejects "
            "models.<id>.memory; headroom is flat per model")
    assert "memory" not in cfg, "fleet render grew a top-level memory: block"
    assert "gpu-headroom-mib" not in cfg["models"]["fixture-b"], (
        "headroom leaked onto the entry that did not author it — the flat key "
        "is per-entry, not fleet-wide")

    # Regression guard for the untouched arm: flash-tp1 (single-entry,
    # env-fed) still emits its top-level memory: block, with no
    # memory: key under its models entry.
    rendered = R.lane_rendered_config(R.FLASH_TP1_APP_NAME)
    single = rendered["cfg"]
    assert single.get("memory") == {"gpu-headroom-mib": 96}, (
        f"single-entry memory: block drifted: {single.get('memory')!r}")
    assert "memory" not in next(iter(single["models"].values())), (
        "single-entry models entry gained a nested memory: block")
    assert R.config_leaf_paths(single)["memory.gpu-headroom-mib"] == "96", (
        "single-entry headroom is no longer at the top-level memory: path")


@helm_skip
def test_c27_single_entry_lanes_stay_env_fed():
    """AC1: a release without `models:` keeps the env-fed single-entry FORM
    — the :? guards and env channels are present, and no fleet printf
    expansion appears in its serve script."""
    hit = R.serve_script_from_render(R.lane_docs(R.LONGCTX_APP_NAME))
    assert hit is not None
    script = hit[2]
    assert ":?RADIANCE_MODEL_PATH" in script or "RADIANCE_MODEL_PATH:?" in script, (
        "single-entry serve FORM lost its required-env guard")
    assert "for fleet of" not in script and "$RADIANCE_SERVED_ID" in script, (
        "single-entry FORM picked up fleet expansion bytes — the default path moved")
    rendered = R.lane_rendered_config(R.LONGCTX_APP_NAME)
    leaves, keys = R.config_walk(rendered["cfg"])
    assert len(keys) == 1, f"single-entry lane renders {keys}, want exactly one models entry"