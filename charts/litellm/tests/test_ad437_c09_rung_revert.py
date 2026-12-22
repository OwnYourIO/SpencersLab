# AD-437 C09 rung-revert contract (agent-test, 2026-12-22).
#
# The owner rejected the route-row 1M→524k conversion ("Those should all
# remain 1m", DECISIONS REWORK) and the replan adjudicated the three-way
# lockstep (plan "Rework risks"; DECISIONS-43): every route row's rendered
# max_input_tokens returns to 1048576 via the EXISTING *mi-fast-1m anchor,
# context_window_fallbacks collapses to the 3 lane sources, and the 36
# opencode route twins move their limit.context in lockstep. The parked
# swift-flash LANE keeps its 524288 served window at its own site (the
# anchor definition — the boot-print law), and the 12 trio rows' ctx bytes
# never move.
#
# C09 LANDED (a6f43c63b, approved): every arm is green — the 36 route refs moved
# to *mi-fast-1m, the fallback map collapsed to the 3 lane hops, and the 36
# catalog twins flipped in lockstep; the parked-lane, anchor-definition and
# trio-preservation guards held through the wave (they are the "must not touch"
# half of the ruling and keep their teeth for future moves).
#
# Anchors: EXPLORE REWORK §1a/§1b line refs cite the 2026-12-21 scout read;
# the values are parsed (yaml.safe_load resolves the anchor tree, so
# model_info reads ARE the render byte for this surface). The one render-
# gated leg rides the suite's existing helm gate (skip with a loud reason
# when the gitignored dep tgz is absent — F1's known workaround).

from __future__ import annotations

import json
import re

import pytest

import airouter_testlib as A

FAST_RUNG = 1048576
SMART_RUNG = 524288
TERMINAL = "lane:swift-tp1-1m"

# EXPLORE §1a/§1b, read off the shipped shape: the three real 524288 LANE
# rows (the only sanctioned rung members post-revert) and the trio ctx map
# the revert must leave byte-untouched (the -tp2 trio's lane genuinely
# renders 524288 — its own served window, not a route rung).
SMART_LANE_ROWS = ["lane:flash-tp1-524k", "lane:flash-tp2-524k", "lane:swift-flash-tp2-524k"]
TRIO_CTX = {
    "qwen3.8-flash-next-tp1": 262144,
    "qwen3.8-flash-next-tp2": SMART_RUNG,
    "swift-qwen4-35b-tp1": FAST_RUNG,
    "swift-qwen4-35b-tp2": FAST_RUNG,
}

_vals = None


def vals():
    global _vals
    if _vals is None:
        _vals = A.chart_values()["config"]
    return _vals


def _strip_jsonc(text: str) -> str:
    # Line-comment strip anchored at line start: "https://" inside string
    # values never matches (the repo's established idiom, tp2_variants/c05).
    return re.sub(r"^\s*//.*$", "", text, flags=re.MULTILINE)


def catalog_providers() -> dict:
    doc = json.loads(_strip_jsonc(A.CATALOG.read_text()))
    return doc.get("providers") or doc.get("providerMetas") or {}


# --- AC1: every route row renders the 1M rung ---------------------------------

def test_c09_all_77_route_rows_render_1m():
    # [AD-437 C16, dated: F4 renamed the grammar rows to the impl class
    # (DECISIONS :52) — the rung law rides the route name wherever it lives,
    # so the census accepts both name classes (pre-F4 route:x, F4 impl:route:x).]
    rows = {str(e.get("model_name")): e for e in A.model_list(vals())
            if re.match(r"^(?:impl:)?route:", str(e.get("model_name", "")))}
    assert len(rows) == 77, f"route-row census moved: {len(rows)} groups, want 77 (the grammar is 77 rows)"
    off = {name: (e.get("model_info") or {}).get("max_input_tokens")
           for name, e in rows.items()
           if (e.get("model_info") or {}).get("max_input_tokens") != FAST_RUNG}
    assert not off, (
        f"route rows below the 1M rung: {off} — the owner's revert puts EVERY route row on "
        f"*mi-fast-1m ({FAST_RUNG}); the rung-VALUE law then makes them fallback-map non-members"
    )


def test_c09_524k_rung_belongs_only_to_the_three_lane_rows():
    holders = sorted(str(e.get("model_name")) for e in A.model_list(vals())
                     if (e.get("model_info") or {}).get("max_input_tokens") == SMART_RUNG)
    assert holders == sorted(SMART_LANE_ROWS), (
        f"rows rendering {SMART_RUNG}: {holders}, want exactly the 3 lane rows {sorted(SMART_LANE_ROWS)} — "
        "the parked swift-flash lane's OWN window is the only 524288 truth left (route refs must all move)"
    )


def test_c09_smart_anchor_definition_stays_at_the_lane_value():
    # The revert reuses the existing anchors: &mi-smart-524k DEFINES 524288 on
    # the swift-flash lane row and keeps it (a "revert" that rewrites the
    # anchor value would flip the lane's served window — DECISIONS rework
    # line: no new anchor, no lane-window edit).
    text = (A.CHART_DIR / "values.yaml").read_text()
    m = re.search(r"&mi-smart-524k\b[^\n]*\n\s*max_input_tokens:\s*(\d+)", text)
    assert m, "&mi-smart-524k anchor definition not found — the values shape moved; re-anchor this file (test-session property)"
    assert int(m.group(1)) == SMART_RUNG, f"anchor value moved to {m.group(1)} — the lane window must stay {SMART_RUNG}"
    refs = re.findall(r"model_info:\s*\*mi-smart-524k", text)
    assert not refs, (
        f"{len(refs)} rows still ref *mi-smart-524k — the 36 route refs must move to *mi-fast-1m "
        "(the lane row keeps its OWN model_info block, not the anchor ref)"
    )


# --- AC2: fallback map collapses to the 3 lane entries ------------------------

def test_c09_fallback_map_is_exactly_the_three_lane_hops():
    fb = (vals().get("router_settings") or {}).get("context_window_fallbacks") or {}
    want = {lane: TERMINAL for lane in SMART_LANE_ROWS}
    assert fb == want, (
        f"context_window_fallbacks is {len(fb)} entries, want exactly the 3 lane sources → {TERMINAL}: "
        f"diverged {sorted(set(fb.items()) ^ set(want.items()))[:8]} — with every route row on the 1M rung "
        "the chain-VALUE law makes them non-members (DECISIONS-43: deleted, not retained-empty)"
    )


# --- AC3: the catalog twins move in lockstep, the trios never move ------------

def test_c09_route_twins_limit_context_is_1m():
    models = (catalog_providers().get("gpu-ai") or {}).get("models") or {}
    picks = {k: ((v.get("limit") or {}).get("context")) for k, v in models.items()
             if k.startswith("route:")}
    assert len(picks) == 77, f"route-pick census moved: {len(picks)}, want 77"
    off = sorted(k for k, ctx in picks.items() if ctx != FAST_RUNG)
    assert not off, (
        f"{len(off)} route twins below 1M (census {off[:8]}…): the three-way lockstep law — the c2 parity "
        "arm grades pick.ctx against the rendered group rung, so a half-flip is a c2 red in the other direction"
    )


def test_c09_trio_ctx_bytes_untouched():
    models = (catalog_providers().get("gpu-ai") or {}).get("models") or {}
    for base, ctx in TRIO_CTX.items():
        for key in (base, f"{base}-urgent", f"{base}-low"):
            e = models.get(key)
            assert e is not None, f"{key} vanished — the revert touches route twins only, never the trios"
            got = (e.get("limit") or {}).get("context")
            assert got == ctx, f"{key}: limit.context {got}, want the shipped trio figure {ctx} (byte-untouched)"


def test_c09_jsonc_still_parses():
    json.loads(_strip_jsonc(A.CATALOG.read_text()))


# --- rendered belt (suite gate): the render must agree with the file reads ----

_ok, _reason = A.deps_ready()


@pytest.mark.skipif(not _ok, reason=_reason)
def test_c09_rendered_rung_census_agrees():
    cfg = A.rendered_config()
    rows = [e for e in A.model_list(cfg)
            if re.match(r"^(?:impl:)?route:", str(e.get("model_name", "")))]
    assert len(rows) == 77, f"render carries {len(rows)} route rows, want 77"
    off = [str(e.get("model_name")) for e in rows
           if (e.get("model_info") or {}).get("max_input_tokens") != FAST_RUNG]
    assert not off, f"rendered rungs below 1M: {off[:8]}"
    fb = (cfg.get("router_settings") or {}).get("context_window_fallbacks") or {}
    assert len(fb) == 3, f"rendered fallback map is {len(fb)} entries, want 3"
