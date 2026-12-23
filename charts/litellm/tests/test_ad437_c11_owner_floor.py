# AD-437 C11 owner-floor ingest contract, re-pinned by AD-441 C01
# (agent-test, 2026-12-22).
#
# The owner re-added four gpu-ai catalog rows UNCOMMITTED in the main
# checkout as OpenChamber's model-mapping floor (DECISIONS REWORK
# lines 42/44: they "must survive in the repo file"); C11 lands them
# verbatim per EXPLORE REWORK §3's recorded bytes. C11 LANDED
# (9b18ea5d4, approved — byte-identical to the owner's working file):
# the rows are present in their ruled shapes and the AC3 group-match
# holds — those arms stay green.
#
# AD-441 C01 re-pins the census arm only: the 77 route:* picks and the
# 2 Fast/Smart tier picks are replaced by the 4 tier picks
# (Small/Medium/Large/Experiment, C03), so the gpu-ai map falls from
# 95 to 20 rows — 4 tiers + 12 trio + 4 owner floor — and the route
# count falls to 0. The floor rows, the keep-list arm and the lane
# group-match arm are unchanged.
#
# AD-441 follow-up (owner ruling 2026-12-22): the fourth floor row —
# the record-only `radiance-long-context/...` pick, which resolves
# nothing on either front — is pruned from the gpu-ai map only. The
# floor is now 3 rows and the map is 19 rows; the gpu-llama Q9
# keep-list is untouched.
#
# The collision is DATA, not a defect to repair: qwen3-embedding-0.6b
# exists in gpu-ai AND the gpu-llama keep-list because that string is
# the live model GROUP name on the ai-router front (row-fact, scout
# §3) — a "fix" that re-keys or deletes either row is what this file
# refuses.

from __future__ import annotations

import json
import re

import airouter_testlib as A

FLOOR_ROWS = {
    # key -> the EXPLORE §3 recorded shape (provenance: owner working-tree edit
    # at .opencode/opencode.jsonc lines 1314–1351, main checkout, 2026-12-22).
    "lane:flash-tp1-524k": {
        "modelID": "lane:flash-tp1-524k", "name": "lane:flash-tp1-524k",
        "limit": {"context": 524288, "output": 524288},
    },
    "lane:swift-tp2-1m": {
        "modelID": "lane:swift-tp2-1m", "name": "lane:swift-tp2-1m",
        "limit": {"context": 1048576, "output": 1048576},
    },
    "qwen3-embedding-0.6b": {
        "modelID": "qwen3-embedding-0.6b", "name": "Qwen3 Embedding 0.6B",
        "capabilities": {"input": ["text"], "output": ["text"], "tools": False},
        "limit": {"context": 8000, "output": 1024},
    },
}

# [AD-441 C03, dated: the four tier picks replacing the 77 route picks
# and the Fast/Smart pair — each a bare pick at the 1M client window
# (the Medium primary glimmer-q4 and swift-tp1 both serve 1048576;
# Large/Experiment windows are placeholder assumptions, flagged in
# the block comment above the picks). The AD-441 follow-up (owner
# direction 2026-12-22, third round) removes the effort config from
# opencode entirely: the picks are bare {modelID, name, limit} and
# the effort declaration lives solely in charts/litellm
# (model_info.reasoning_effort_levels) — no `capabilities` block and
# no `variants` array is authored here.]
TIER_PICKS = ("Small", "Medium", "Large", "Experiment")


def _strip_jsonc(text: str) -> str:
    return re.sub(r"^\s*//.*$", "", text, flags=re.MULTILINE)


def providers() -> dict:
    doc = json.loads(_strip_jsonc(A.CATALOG.read_text()))
    return doc.get("providers") or doc.get("providerMetas") or {}


def test_c11_the_three_owner_floor_rows_are_ingested_verbatim():
    models = (providers().get("gpu-ai") or {}).get("models") or {}
    missing = sorted(k for k in FLOOR_ROWS if k not in models)
    assert not missing, f"owner floor rows absent from the gpu-ai map: {missing} — C11 owes them (EXPLORE §3)"
    for key, want in FLOOR_ROWS.items():
        got = models[key]
        for field, expect in want.items():
            actual = got.get(field)
            if isinstance(expect, list):
                actual = list(actual or [])
            assert actual == expect, f"floor row {key}: {field} is {actual!r}, want the owner's {expect!r} — verbatim, not re-keyed"
        # "modelID==key" is the floor's law on every one of the three rows.
        assert got.get("modelID") == key, f"floor row {key}: modelID drifted from the key"


def test_c11_gpu_ai_map_totals_tier_trio_floor():
    gpu_ai = providers().get("gpu-ai") or {}
    # AD-441 fourth round: OpenCode pulls reasoning-effort variants from the
    # gateway's /v1/model/info, so discovery rides beside settings and the
    # hand-authored models map below stays the authority on name/modelID/
    # limit. Exact equality also bars a path/canonical override.
    assert gpu_ai.get("discovery") == {"format": "litellm"}, (
        f"gpu-ai discovery is {gpu_ai.get('discovery')!r}, want exactly "
        "{'format': 'litellm'} — gateway discovery, no path or canonical"
    )
    models = gpu_ai.get("models") or {}
    # [AD-437 round-8, dated 2026-12-23: the C25 merge kept the round-5
    # Fast/Smart picks alongside the AD-441 19 — the shipped map is 21.
    # Fast/Smart are legacy picks (no model_list groups of those names
    # exist on the AD-441 surface); this arm pins their presence and
    # shape only, it does not claim they resolve.]
    assert len(models) == 21, (
        f"gpu-ai map is {len(models)} rows, want 21 = 4 tiers + 2 legacy Fast/Smart "
        "+ 12 trio + 3 owner floor (AD-441: the 77 route picks are gone; "
        "follow-up: the record-only radiance-long-context floor pick is pruned)"
    )
    assert "radiance-long-context/qwen3.8-flash-next-radiance-long-context" not in models, \
        "record-only radiance-long-context pick survived the AD-441 follow-up prune"
    for pick, display in (("Fast", "Fast (semantic tier)"), ("Smart", "Smart (semantic tier)")):
        got = models.get(pick)
        assert got is not None and got.get("modelID") == pick and got.get("name") == display \
            and (got.get("limit") or {}).get("context") == 1048576, (
            f"legacy pick {pick!r} drifted: {got!r}")
    route = sum(1 for k in models if k.startswith("route:"))
    floor = sum(1 for k in models if k in FLOOR_ROWS)
    tiers = sum(1 for k in models if k in TIER_PICKS)
    assert (route, floor, tiers) == (0, 3, 4), \
        f"composition drift: route={route}, floor={floor}, tiers={tiers}, want 0/3/4"
    # The remaining 12 rows are exactly the trio rows (base + -urgent +
    # -low per served id, derived from the priority-bearing catalog
    # rows — never recalled).
    trio_keys = {key for rows in A.catalog_trio_table().values() for key in rows}
    assert len(trio_keys) == 12, f"trio census is {len(trio_keys)} keys, want 12"
    assert trio_keys <= set(models), f"trio rows missing from the gpu-ai map: {sorted(trio_keys - set(models))}"
    assert set(models) == trio_keys | set(FLOOR_ROWS) | set(TIER_PICKS) | {"Fast", "Smart"}, \
        f"gpu-ai map carries rows outside tiers/trio/floor/legacy: {sorted(set(models) - trio_keys - set(FLOOR_ROWS) - set(TIER_PICKS) - {'Fast', 'Smart'})}"


def test_c11_the_four_tier_picks_are_present_at_the_1m_window():
    models = (providers().get("gpu-ai") or {}).get("models") or {}
    for pick in TIER_PICKS:
        got = models.get(pick)
        assert got is not None, f"tier pick {pick!r} absent from the gpu-ai map — C03 owes it"
        assert got.get("modelID") == pick, f"tier pick {pick}: modelID {got.get('modelID')!r}, want {pick!r}"
        assert got.get("name") == pick, \
            f"tier pick {pick}: name {got.get('name')!r}, want the bare '{pick}'"
        assert (got.get("limit") or {}).get("context") == 1048576, \
            f"tier pick {pick}: limit.context {(got.get('limit') or {}).get('context')!r}, want 1048576"
        assert "capabilities" not in got, \
            f"tier pick {pick}: a `capabilities` block survives — effort lives in charts/litellm only"
        assert "variants" not in got, \
            f"tier pick {pick}: a `variants` array survives — effort lives in charts/litellm only"
        assert set(got) == {"modelID", "name", "limit"}, \
            f"tier pick {pick}: keys {sorted(got)!r}, want the bare {{modelID, name, limit}} shape"


def test_c11_the_floor_keeps_the_keep_list_row_too():
    # The duplicate KEY is the ruled shape: gpu-ai carries the live model-GROUP
    # name for the pick surface, gpu-llama keeps the serving-row mirror (Q9
    # keep-list). Deleting either side to silence the uniqueness era leg is the
    # fail class this arm exists for.
    provs = providers()
    assert "qwen3-embedding-0.6b" in ((provs.get("gpu-llama") or {}).get("models") or {}), (
        "the gpu-llama keep-list lost qwen3-embedding-0.6b — the owner floor does not license "
        "pruning the Q9 keep-list"
    )


def test_c11_lane_floor_rows_name_rendered_litellm_groups():
    # Chunk AC3: the two lane-name rows must match real litellm model-group
    # names exactly (OpenChamber resolves them through the front). Read from
    # the chart values — the model_name bytes are the group names, anchor
    # resolution is irrelevant to them.
    names = {str(e.get("model_name")) for e in A.model_list(A.chart_values()["config"])}
    for row in ("lane:flash-tp1-524k", "lane:swift-tp2-1m"):
        assert row in names, f"floor row {row} names no litellm group — the OpenChamber pick resolves nothing (AC3)"