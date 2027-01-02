# AD-437 C09 rung-revert contract, re-pinned by AD-441 C01
# (agent-test, 2026-12-22).
#
# The owner rejected the route-row 1M→524k conversion ("Those should all
# remain 1m") and the 77 route rows are gone with AD-441, so the rung
# law now grades the surviving surface only: the 524288 rung belongs
# exactly to the three 524k lane rows plus the two 524k Medium members,
# the 1048576 rung to Small, the 1M lanes, vision, the glimmer lane
# rows and the three 1M local tier members — and no *mi-* anchor exists
# anywhere (Q-V3 zero anchors). The 3-entry fallback map and the 12
# trio catalog ctx bytes never move.
#
# Values are parsed (yaml.safe_load resolves any anchor tree, so a
# dangling merge key raises before any assertion runs); the one
# render-gated leg rides the suite's helm gate (skip with a loud
# reason when the dep tgz is absent).

from __future__ import annotations

import json
import re

import pytest

import airouter_testlib as A

RUNG_1M = 1048576
RUNG_524K = 524288
TERMINAL = "lane:swift-tp1-1m"

# The rows carrying 524288 after AD-441: the three 524k lane rows and
# the two 524k Medium members (swift-flash, flash), identified by
# (model_name, model_info.id) — Medium appears three times, so a bare
# name set cannot distinguish its members.
RUNG_524K_HOLDERS = {
    ("lane:flash-tp1-524k", None),
    ("lane:flash-tp2-524k", None),
    ("lane:swift-flash-tp2-524k", None),
    ("Medium", "medium-swift-flash-tp2"),
    ("Medium", "medium-flash-tp2"),
}
RUNG_1M_HOLDERS = {
    ("Small", None),
    # AD-503 C03, dated 2026-12-25: Quick rides the Small backend with
    # max_input_tokens 1048576, so it is a 1M holder like Small.
    ("Quick", None),
    ("lane:swift-tp1-1m", None),
    ("lane:swift-tp2-1m", None),
    ("lane:glimmer-q4-tp2-1m", None),
    ("lane:glimmer-q8-tp2-1m", None),
    # AD-519: the spellbreak lane row renders the 1M rung (1.5-trained window).
    ("lane:glimmer-spellbreak-tp2-1m", None),
    ("vision", None),
    ("Medium", "medium-glimmer-q4-tp2"),
    # AD-519 C07, dated 2026-12-30: the Medium spellbreak seat renders the same
    # 1M rung as its lane row and its glimmer-q4 sibling.
    ("Medium", "medium-glimmer-spellbreak-tp2"),
    ("Experiment", "experiment-glimmer-q8-tp2"),
    # AD-537 (dated 2026-12-30): the runtime-adapter trio — the child lane row
    # and both single-member Uncensored groups serve the 1M rung (the swift
    # child inherits its base lane's window, RESEARCH A3; the glimmer child
    # its own 1.5-trained one).
    ("lane:swift-spellbreak-tp2-1m", None),
    ("Small Uncensored", "small-uncensored-swift-spellbreak-tp2"),
    ("Medium Uncensored", "medium-uncensored-glimmer-spellbreak-tp2"),
}
# Cloud members carry no window at all (Q-V2): their model_info has no
# max_input_tokens key. [AD-437 C31, dated 2026-12-23: the four
# Listen/Speak/Embedding group rows are id-only model_info — windowless
# by the same shape, audio rows take no chat window.]
WINDOWLESS = {("Large", "large-qwen3.8-2.4t-a95b"), ("Experiment", "experiment-qwen3.8-27b"),
              ("Listen", "listen-qwen3-asr-1.7b"), ("Speak", "speak-ming3-tts-0.5b"),
              ("Speak", "speak-breeze-tts-2"), ("Embedding", "embedding-qwen3-embedding-4b")}
TRIO_CTX = {
    "qwen3.8-flash-next-tp1": 262144,
    "qwen3.8-flash-next-tp2": RUNG_524K,
    "swift-qwen4-35b-tp1": RUNG_1M,
    "swift-qwen4-35b-tp2": RUNG_1M,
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


def _holder_key(entry):
    info = entry.get("model_info") or {}
    return (str(entry.get("model_name")), info.get("id"))


# --- AC1: the rung law on the tier surface ------------------------------------

def test_c09_524k_rung_belongs_only_to_the_lane_rows_and_medium_members():
    holders = {_holder_key(e) for e in A.model_list(vals())
               if (e.get("model_info") or {}).get("max_input_tokens") == RUNG_524K}
    assert holders == RUNG_524K_HOLDERS, (
        f"rows rendering {RUNG_524K}: {sorted(holders, key=str)}, want exactly "
        f"{sorted(RUNG_524K_HOLDERS, key=str)} — the 524k lane rows and the two "
        "524k Medium members only"
    )


def test_c09_1m_rung_belongs_only_to_the_1m_surface():
    holders = {_holder_key(e) for e in A.model_list(vals())
               if (e.get("model_info") or {}).get("max_input_tokens") == RUNG_1M}
    assert holders == RUNG_1M_HOLDERS, (
        f"rows rendering {RUNG_1M}: {sorted(holders, key=str)}, want exactly "
        f"{sorted(RUNG_1M_HOLDERS, key=str)} — Small, the 1M lanes, vision and "
        "the three local 1M tier members"
    )


def test_c09_cloud_members_carry_no_window():
    # Windowless means a model_info block present with max_input_tokens
    # absent — the bare rows carry no model_info block at all, so they
    # are not windowless members of the Q-V2 law.
    windowless = {_holder_key(e) for e in A.model_list(vals())
                  if isinstance(e.get("model_info"), dict)
                  and "max_input_tokens" not in e["model_info"]}
    assert windowless == WINDOWLESS, (
        f"windowless rows: {sorted(windowless, key=str)}, want exactly the two "
        "cloud members (Q-V2: no max_input_tokens ships until a probe) and the "
        "four id-only C31 group rows"
    )
    assert not [str(e.get("model_name")) for e in A.model_list(vals())
                if str(e.get("model_name", "")).startswith("route:")], \
        "route:* rows survive — the 77-row rung law is retired with them"


def test_c09_reasoning_effort_levels_census():
    """AD-441 follow-up: the rung census's sibling — every reasoning
    row declares exactly its ruled levels (none first), the bare rows
    declare none, and no row carries a params default."""
    assert not A.check_reasoning_effort_levels(vals()), \
        f"level census failed: {A.check_reasoning_effort_levels(vals())}"


def test_c09_no_mi_anchor_exists_anywhere():
    # Q-V3: every *mi-* anchor definition and ref dies with the route
    # rows. The scan reads the model_list authoring only (non-comment
    # lines) — the root &litellm* checksum anchors are out of scope.
    text = (A.CHART_DIR / "values.yaml").read_text().splitlines()
    start = next(i for i, ln in enumerate(text) if ln.strip() == "model_list:")
    end = next((i for i in range(start + 1, len(text))
                if re.match(r"^[A-Za-z][\w-]*:", text[i])), len(text))
    body = "\n".join(ln for ln in text[start:end] if not ln.lstrip().startswith("#"))
    assert not re.search(r"&mi-[A-Za-z0-9_-]*", body), \
        "an &mi-* anchor definition survives in the model_list authoring"
    assert not re.search(r"\*mi-[A-Za-z0-9_-]*", body), \
        "a *mi-* alias back-ref survives in the model_list authoring"
    assert not re.search(r"&[A-Za-z_][A-Za-z0-9_-]*", body), \
        "an anchor definition of any name survives in the model_list authoring"
    assert not re.search(r"(?m)^\s*<<:", body), "a <<: merge key survives in the model_list"


# --- AC2: fallback map stays the 3 lane hops ----------------------------------

def test_c09_fallback_map_is_exactly_the_three_lane_hops():
    fb = (vals().get("router_settings") or {}).get("context_window_fallbacks") or {}
    want = {"lane:flash-tp1-524k": TERMINAL, "lane:flash-tp2-524k": TERMINAL,
            "lane:swift-flash-tp2-524k": TERMINAL}
    assert fb == want, (
        f"context_window_fallbacks is {len(fb)} entries, want exactly the 3 lane "
        f"sources → {TERMINAL}: diverged {sorted(set(fb.items()) ^ set(want.items()))[:8]}"
    )


# --- AC3: the catalog picks — no route twins, trios never move -----------------

def test_c09_no_route_picks_in_the_catalog():
    models = (catalog_providers().get("gpu-ai") or {}).get("models") or {}
    picks = sorted(k for k in models if k.startswith("route:"))
    assert not picks, f"{len(picks)} route:* picks survive in the catalog: {picks[:8]}…"
    # The tier picks replace them (C03) at the 1M client window.
    for pick in ("Small", "Medium", "Large", "Experiment"):
        got = (models.get(pick) or {}).get("limit") or {}
        assert got.get("context") == RUNG_1M, \
            f"tier pick {pick}: limit.context {got.get('context')!r}, want {RUNG_1M}"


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
    holders_524k = {_holder_key(e) for e in A.model_list(cfg)
                    if (e.get("model_info") or {}).get("max_input_tokens") == RUNG_524K}
    assert holders_524k == RUNG_524K_HOLDERS, \
        f"rendered 524k holders {sorted(holders_524k, key=str)}, want {sorted(RUNG_524K_HOLDERS, key=str)}"
    holders_1m = {_holder_key(e) for e in A.model_list(cfg)
                  if (e.get("model_info") or {}).get("max_input_tokens") == RUNG_1M}
    assert holders_1m == RUNG_1M_HOLDERS, \
        f"rendered 1M holders {sorted(holders_1m, key=str)}, want {sorted(RUNG_1M_HOLDERS, key=str)}"
    assert not [str(e.get("model_name")) for e in A.model_list(cfg)
                if str(e.get("model_name", "")).startswith("route:")], \
        "render carries route:* rows"
    fb = (cfg.get("router_settings") or {}).get("context_window_fallbacks") or {}
    assert len(fb) == 3, f"rendered fallback map is {len(fb)} entries, want 3"
    assert not A.check_reasoning_effort_levels(cfg), \
        f"rendered level census failed: {A.check_reasoning_effort_levels(cfg)}"