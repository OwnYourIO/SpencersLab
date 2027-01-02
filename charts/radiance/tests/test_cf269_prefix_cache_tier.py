# cf-269 (AD-269) — the swift-tp2 park-tier raise 16384 -> 32768: the test-lane
# teeth pinning the moved tier at its surfaces. The 16 GiB host tier could not
# hold the W-tier working set (723 entries / 2892 tokens evicted without a host
# copy and re-prefilled), so the lane's host parking tier doubles; every other
# lane keeps its figure by the do-not-harmonize ruling (D38 precedent).
#
# Deliberately NOT re-asserted here (the existing legs own them): the pair-fold
# walk (test_tp2_variants) asserts moved == row value_leaves and the authored
# identity for EVERY FLASH_PAIR_LAW row, and the render-vs-profile legs
# (test_c03_generic_shell, parameterized over COMPOSITION_LANES) bind the ruled
# profile to the rendered env and config. The legs below add what those leave
# unpinned: the literal digits at the constant, the profile spread, the swift
# pair-law row and the services-values inventory (criterion 1's grep as a test).

from __future__ import annotations

import pytest
import yaml

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

ENV_TIER = R.ENV_PREFIX + "PREFIX_CACHE_MIB"

# The ruled tier inventory (AC1), EXPLORE §1's lane map: radiance-swift-tp2
# carries the raised 32768 (AD-269), radiance-flash-tp2 stands alone at
# 30720 (D38), the other eight keep the family figure 16384. radiance-flash-tp1
# authors no tier byte (its streaming gate), so it is absent from the ten.
# [AD-437 C01: the tier inventory trims to the survivors that author a tier byte
# (values.yaml HEAD): flash-tp2 30720 (D36 depth lane), swift-tp1 16384, swift-tp2
# 32768 (cf-269 raise). flash-tp1 + swift-flash-tp2 author no tier env.]
# [AD-437 C16, dated 2026-12-22: C15 landed the glimmer pair with the R2
# measured env set — RADIANCE_PREFIX_CACHE_MIB 4096 on BOTH lanes (RESEARCH R2
# Step 1 [R11][R12]: the pack cards' own prefix-cache figure).]
TIER_INVENTORY = {
    "radiance-flash-tp2": "30720",
    "radiance-swift-tp1": "16384",
    "radiance-swift-tp2": "32768",
    "radiance-glimmer-q4-tp2": "4096",
    "radiance-glimmer-q8-tp2": "4096",
    # [AD-519, dated 2026-12-27: the spellbreak lane joins at the glimmer
    # pair's measured 4096 — parked, same C27 fleet FORM, same tier byte.]
    "radiance-glimmer-spellbreak-tp2": "4096",
}


def _env_entries(node):
    """Every {name, value} env entry anywhere under a parsed node — the lane's
    env rides app-template controllers/containers paths that move, so the walk
    is generic (the receipt_gate shape, kept local so the inventory reads the
    whole document, not one lane's cached block)."""
    if isinstance(node, dict):
        for key, val in node.items():
            if key == "env" and isinstance(val, list):
                for entry in val:
                    if isinstance(entry, dict):
                        yield entry
            else:
                yield from _env_entries(val)
    elif isinstance(node, list):
        for item in node:
            yield from _env_entries(item)


def test_cf269_services_values_tier_inventory():
    """AC1 as a test: the RADIANCE_PREFIX_CACHE_MIB inventory of
    services/gpu/prod/values.yaml is exactly ten lanes, exactly one "32768" —
    the radiance-swift-tp2 row — and the other nine at their EXPLORE §1 figures
    (16384 x8, 30720 for long-context). A lane that lost its tier byte, a
    harmonized sibling or an eleventh tier lane reddens this map."""
    doc = yaml.safe_load(R.SERVICE_VALUES.read_text())
    inventory: dict[str, list] = {}
    for lane, block in doc.items():
        for entry in _env_entries(block):
            if entry.get("name") == ENV_TIER:
                inventory.setdefault(lane, []).append(entry.get("value"))
        # [AD-437 C27, dated: fleet lanes author the tier on the `models:`
        # entries, not the env list — the primary entry carries it.]
        entries = ((block or {}).get("app-template") or {}).get("models") if isinstance(block, dict) else None
        if isinstance(entries, list) and entries and ENV_TIER in entries[0]:
            inventory.setdefault(lane, []).append(entries[0][ENV_TIER])
    want = {lane: [value] for lane, value in TIER_INVENTORY.items()}
    assert inventory == want, (
        "cf-269 AC1: the services-values tier inventory is not the ruled map — "
        f"found {inventory}, want {want}"
    )


def test_cf269_swift_tp2_profile_carries_the_raised_tier():
    """AC4: the override actually bites — the TP2 profile reads the raised
    tier while the TP1 sibling keeps the family figure (do-not-harmonize). The
    constant is pinned beside the profile dict: a spread that hardcodes "32768"
    and leaves SWIFT_TP2_PREFIX_CACHE_MIB dangling renders green everywhere
    else, and only the constant pin names the inert-constant trap."""
    assert R.SWIFT_TP2_PREFIX_CACHE_MIB == "32768", (
        "cf-269 AC4: the TP2 tier constant was not raised (the family figure is "
        "TP1's by the do-not-harmonize ruling)"
    )
    assert R.swift_tp2_profile()["--prefix-cache-mib"] == "32768", (
        "cf-269 AC4: swift_tp2_profile() does not carry the raised tier — the "
        "constant bump is inert without the profile-spread override key"
    )
    assert R.SWIFT_PREFIX_CACHE_MIB == "16384" and R.swift_profile()["--prefix-cache-mib"] == "16384", (
        "cf-269 AC4: TP1 moved with TP2 — the raise is swift-tp2 alone"
    )


def test_cf269_flash_pair_law_swift_row_repin():
    """AC3's data side: the swift FLASH_PAIR_LAW row carries "prefix-cache-mib"
    in value_leaves — the row grammar post-AD-437-C01 read 3 moved + 1 added + 1
    folded identity (the swift-tp1 MTP rescale 0 -> 3 brought its
    num-speculative-tokens level to swift-tp2's, so that leaf stopped diffing the
    pair and left value_leaves; the D38 precedent shape (fn<->long-context went
    6->7 the same way) holds, the count law authored = len(moved)+len(added)+1).
    [AD-537 C02, dated: the TP2 member converted to the fleet `models:` FORM and
    armed the runtime adapter — the moved set is UNCHANGED (serve geometry still
    diffs tp/seqs/tier) and the added set grew by the three adapter leaves the
    TP1 does not author: the row now reads 3 moved + 4 added (tp-wire beside
    spellbreak/max-loras/max-lora-rank) + 1 folded identity = 8. The fleet-class
    pin/priority ride neither side as pair geometry (the C27 carve-out, now
    applied to both fleet sides).] The generic fold walk reads the row as data;
    this leg pins the re-pinned literals the ruling names."""
    row = R.FLASH_PAIR_LAW[(R.SWIFT_APP_NAME, R.SWIFT_TP2_APP_NAME)]
    assert "prefix-cache-mib" in row["value_leaves"], (
        "cf-269 AC3: the swift row's value_leaves lack prefix-cache-mib — a "
        "TP2-only tier raise is a MOVED leaf of the pair"
    )
    assert row["authored"] == 8, (
        f"cf-269 AC3 / AD-537 C02: the swift row states authored {row['authored']}, want the "
        "ruled 8 (3 moved + 4 added + 1 folded identity — the AD-537 conversion added the "
        "adapter leaves beside tp-wire)"
    )


@helm_skip
def test_cf269_swift_pair_fold_grammar_identity():
    """AC3's law read live: the row's authored count equals
    len(moved) + len(added) + 1 computed from the rendered pair-fold diff, and
    the moved tier renders the ruled digits 16384 -> 32768 — the only leg that
    pins the rendered pair's tier digits (the generic walk pins set equality)."""
    row = R.FLASH_PAIR_LAW[(R.SWIFT_APP_NAME, R.SWIFT_TP2_APP_NAME)]
    diff = R.pair_fold_diff(R.SWIFT_APP_NAME, R.SWIFT_TP2_APP_NAME)
    assert not diff["only_base"], (
        "cf-269 AC3: the swift TP1 sibling lost leaves the TP2 does not carry — "
        "the fold is no longer the pair's declared shape"
    )
    moved = {p.split(".")[-1]: v for p, v in diff["value_deltas"].items()}
    added = {p.split(".")[-1] for p in diff["only_var"]}
    assert len(moved) + len(added) + 1 == row["authored"], (
        f"cf-269 AC3: the live fold computes {len(moved)} + {len(added)} + 1 "
        f"authored differences, the swift row rules {row['authored']}"
    )
    assert moved.get("prefix-cache-mib") == ("16384", "32768"), (
        f"cf-269 AC3: the swift pair renders prefix-cache-mib "
        f"{moved.get('prefix-cache-mib')!r}, want the ruled raise (16384, 32768)"
    )