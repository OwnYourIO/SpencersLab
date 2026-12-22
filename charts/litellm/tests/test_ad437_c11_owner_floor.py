# AD-437 C11 owner-floor ingest contract (agent-test, 2026-12-22).
#
# The owner re-added four gpu-ai catalog rows UNCOMMITTED in the main checkout
# as OpenChamber's model-mapping floor (DECISIONS REWORK lines 42/44: they
# "must survive in the repo file"); C11 lands them verbatim per EXPLORE REWORK
# §3's recorded bytes. C11 LANDED (9b18ea5d4, approved — byte-identical to the
# owner's working file): the rows are present in their ruled shapes, gpu-ai
# totals 93 = 77 + 12 + 4, and the AC3 group-match holds — every arm green.
#
# The collision is DATA, not a defect to repair: qwen3-embedding-0.6b exists
# in gpu-ai AND the gpu-llama keep-list because that string is the live model
# GROUP name on the ai-router front (row-fact, scout §3) — a "fix" that
# re-keys or deletes either row is what this file refuses. The D-P47
# globally-unique-id era leg in the bash surfaces gets its scoped disposition
# in C13 (the owner floor wins the era); these pytest legs read per-provider
# on purpose, so they grade the floor without tripping on the duplicate.
# Likewise row 4 resolves NOTHING on either front (retired llama-swap compound
# form) — kept verbatim per the floor ruling; this file pins its bytes, never
# its resolvability.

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
    "radiance-long-context/qwen3.8-flash-next-radiance-long-context": {
        "modelID": "radiance-long-context/qwen3.8-flash-next-radiance-long-context",
        "name": "radiance-long-context/qwen3.8-flash-next-radiance-long-context",
    },
}


def _strip_jsonc(text: str) -> str:
    return re.sub(r"^\s*//.*$", "", text, flags=re.MULTILINE)


def providers() -> dict:
    doc = json.loads(_strip_jsonc(A.CATALOG.read_text()))
    return doc.get("providers") or doc.get("providerMetas") or {}


def test_c11_the_four_owner_floor_rows_are_ingested_verbatim():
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
        # "modelID==key" is the floor's law on every one of the four rows.
        assert got.get("modelID") == key, f"floor row {key}: modelID drifted from the key"


def test_c11_gpu_ai_map_totals_route_trio_floor():
    models = (providers().get("gpu-ai") or {}).get("models") or {}
    assert len(models) == 95, (
        f"gpu-ai map is {len(models)} rows, want 95 = 77 route + 12 trio + 4 owner floor + 2 tier picks (Fast/Smart, AD-437 C20)"
    )
    route = sum(1 for k in models if k.startswith("route:"))
    floor = sum(1 for k in models if k in FLOOR_ROWS)
    assert (route, floor) == (77, 4), f"composition drift: route={route}, floor={floor}, want 77/4"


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
