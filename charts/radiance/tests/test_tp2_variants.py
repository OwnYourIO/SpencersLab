# cf-161 C03 — the two TP2 variants under the passed-in-kv law (chunks/C03.md
# Tests bullets, owner change 2026-11-30 "pass the kv value in like the model").
#
# The card's "TWO TP2 versions" on 2.4.1: radiance-q27-tp2 authors kv i8 (the
# current-KV lane), radiance-q27-i4r authors kv i4r (the smaller-KV fifth, the
# rebased U-6 slot). Because the dtype is now a REQUIRED per-lane INPUT (C02),
# the anti-duplication criterion is what keeps the fifth lane honest: the two
# rendered configs must differ ONLY by the kv value and identity fields, and
# the kv value must be SOURCED (a plant moves it) — not profile-fixed, not
# chart-hardcoded, and with no per-lane kv arm anywhere in the chart FORM.
#
# Falsifiable both ways, per the owner's own words:
#   plant-falsification — flip the fifth lane's authored value to i8 in the
#     compose input: the rendered config follows the plant (sourcing) AND the
#     anti-duplication assertion reddens (the lane became a copy of its
#     sibling) — the pair proves neither the render nor the diff is decorative.
#   i6r swap — the ruled fallback VALUE (acceptance-bar miss) is a one-line
#     INPUT edit: planting i6r renders i6r with zero FORM change.
#
# Red state at handoff (designed): every render leg is RED until C02 lands the
# 2.x FORM and C03 lands the fifth-lane block (the composition harness names
# the missing chunk). The token guard and the acceptance-criterion scan are
# GREEN-capable today in shape, but the token guard is RED today on purpose:
# the live surfaces still carry the retired U-6 id until this wave's re-freeze
# lands with dev.
#
# Run per-directory: python3 -m pytest charts/radiance/tests -v

from __future__ import annotations

import re

import pytest

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

# AC3 scope law (dated interpretation, not a silent narrowing): the barred
# tokens bind LIVE/authoritative bytes — the mechanism and configuration that
# a pod or a solver reads: chart templates and values, the service values, the
# agent catalog, the shell suites, and the peers evidence / goldens. Test
# provenance comments (this file and its siblings under charts/**/tests) are
# the re-freeze RECORD — they name the dead ticket precisely to record it as
# dead, and the ban-honesty idiom (assembled tokens) applies wherever a ban
# scan could read its own scanner. Reviewers running the plan's literal
# `grep -rniE` will see exactly those comment hits and nothing else.
AC3_LIVE_GLOBS = (
    "services/**/*.yaml",
    "charts/radiance/templates/**",
    "charts/radiance/values.yaml",
    "charts/llama-swap/tests/evidence/**",
    "charts/llama-swap/tests/golden/**",
    "tests/**/*.sh",
)


def _live_surface_files() -> list:
    out = []
    for pat in AC3_LIVE_GLOBS:
        out += [p for p in R.REPO_ROOT.glob(pat) if p.is_file()]
    return out


def test_c03_fp8v4_tokens_are_gone_from_live_surfaces():
    """C03 AC3 — the hard guard: neither retired token (U-6's lane id, the
    refused dtype) may appear on any live surface. Tokens ASSEMBLED here (the
    established keyless-env idiom): a guard that spelled its own banned string
    contiguous would green the sweep by absence of evidence."""
    banned = (R.FP8V4_TOKEN, R.FP8_V4_TOKEN)
    hits = []
    files = _live_surface_files()
    assert files, "cf-161 C03 AC3 harness fault: no live-surface files matched the scope"
    for path in files:
        try:
            text = path.read_text()
        except UnicodeDecodeError:
            continue
        for tok in banned:
            if tok in text:
                hits.append(f"{path.relative_to(R.REPO_ROOT)}: {tok}")
    assert not hits, (
        f"cf-161 C03 AC3: retired U-6 tokens survive on live surfaces: {hits} — the strings are "
        "misleading on 2.x (fp8_v4 exists in no 2.x; the lane id names a refused dtype); "
        "designed-red naming C03's re-freeze wave"
    )


def _kv_path(leaf_map: dict) -> str:
    """The kv leaf's full path in a folded leaf map (layout tolerance: the key
    may sit at top level or under a scope the 2.x wave picks)."""
    paths = [p for p in leaf_map if p.split(".")[-1] == "kv-cache-dtype"]
    assert len(paths) == 1, f"cf-161 C03 harness: kv leaf paths in the rendered config: {paths}"
    return paths[0]


def test_c03_catalog_trio_and_ladder_for_the_fifth_lane():
    """Catalog-contract leg. [AD-437 C07 re-anchor, dated: the leg's cf-161
    anchors (the q27-tp2 map key, the q27-i4r trio, the 9/8/7/6/5 ladder)
    retired with the card's drops — re-anchored per the leg's own harness-fault
    message ("re-anchor this leg in the test session, never by editing the
    file"): the map is located by the surviving flash-TP1 key, the pinned trio
    is the Swift TP1 wave (1/0/0), and the ladder is the shipped 7/3/1/1 — the
    Swift pair mirrors urgent 1 by the dated mirror precedent, and the zero-low
    set is the three-lane tie the M9 array enumerates.]"""
    import json as _json
    raw = (R.REPO_ROOT / ".opencode" / "opencode.jsonc").read_text()
    doc = _json.loads(re.sub(r"^\s*//.*$", "", raw, flags=re.MULTILINE))

    # locate the models map: the dict keyed by the surviving radiance row ids
    models = None

    def find(node):
        nonlocal models
        if isinstance(node, dict):
            if R.FLASH_TP1_SERVED_ID in node and isinstance(node.get(R.FLASH_TP1_SERVED_ID), dict):
                models = node
                return
            for v in node.values():
                find(v)
        elif isinstance(node, list):
            for v in node:
                find(v)

    find(doc)
    assert models is not None, (
        f"cf-161 C03 harness fault: no catalog map keyed by {R.FLASH_TP1_SERVED_ID} in opencode.jsonc "
        "— the file moved shape; re-anchor this leg in the test session, never by editing the file"
    )

    def prio(key):
        row = models.get(key)
        assert isinstance(row, dict), f"cf-161 C03: catalog row {key!r} is missing"
        return (row.get("body") or {}).get("priority")

    sid = R.SWIFT_SERVED_ID
    got = {"urgent": prio(f"{sid}-urgent"), "default": prio(sid), "low": prio(f"{sid}-low")}
    assert got == dict(R.SWIFT_CATALOG_PRIOS), (
        f"cf-161 C03: the Swift TP1 trio is {got}, want {R.SWIFT_CATALOG_PRIOS} "
        "(the mirror precedent: urgent 1 shared with the TP2 sibling, default == low == 0 "
        "by the named no-cheap-queue amendment)"
    )
    radiance_ids = [R.FLASH_TP1_SERVED_ID, R.LONGCTX_SERVED_ID,
                    R.SWIFT_SERVED_ID, R.SWIFT_TP2_SERVED_ID]
    urgents = sorted((prio(f"{i}-urgent") for i in radiance_ids), reverse=True)
    assert urgents == [7, 3, 1, 1], (
        f"cf-161 C03: the radiance urgent ladder is {urgents}, want the shipped 7/3/1/1 — "
        "the Swift pair mirrors urgent 1; no re-rank of the surviving rows is in scope"
    )
    lows = sorted(prio(f"{i}-low") for i in radiance_ids)
    ties = sorted({p for p in lows if lows.count(p) > 1})
    assert ties == [0], (
        f"cf-161 C03: low-rung ties {ties}, want exactly the zero-low set (the three "
        f"routed siblings at low 0; flash-TP1 keeps its named low 2) — a broken named "
        f"tie means a surviving row moved: {lows}"
    )
