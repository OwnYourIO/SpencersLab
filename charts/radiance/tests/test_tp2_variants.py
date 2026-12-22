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


@helm_skip
def test_c03_the_two_tp2_variants_render_their_authored_kv():
    """C03 AC2 first half: exactly one q27-TP2 lane renders i8 (radiance-q27-
    tp2, authored by C02), the new lane renders i4r; each EXACTLY ONCE. The
    sibling dtype assertions for the other three lanes ride the C02 suite
    (test_serve_args sourcing leg); this leg owns the PAIR law the card asked
    for."""
    want = {R.Q27_TP2_APP_NAME: "i8", R.Q27_I4R_APP_NAME: R.Q27_I4R_KV_DTYPE}
    for name, kv in want.items():
        rendered = R.lane_rendered_config(name)
        leaves, _ = R.config_walk(rendered["cfg"])
        hits = leaves.get("kv-cache-dtype", [])
        assert len(hits) == 1 and hits[0][1] == kv, (
            f"cf-161 C03 [{name}]: rendered kv-cache-dtype is {hits!r}, want EXACTLY one at the "
            f"authored input {kv!r} — the two TP2 versions ARE their passed-in kv values"
        )


@helm_skip
def test_c03_plant_falsification_i4r_flipped_to_i8_reddens_the_pair():
    """C03 Tests (owner 2026-11-30), arm one — falsifiable BOTH ways at once:
    flip the fifth lane's authored kv input to i8 (fixture render, tree
    untouched). (a) SOURCING: the rendered config must FOLLOW the plant —
    a FORM that hardcoded i4r for the lane would render i4r anyway and fail
    here. (b) ANTI-DUPLICATION: with both TP2 lanes now authored i8, the pair
    law must REDDEN — the fifth lane has become a byte-copy of its sibling,
    the exact duplication the lane exists to refuse. A diff leg that cannot
    refuse a copy is an inventory print, not a proof."""
    flipped = R.lane_rendered_config(R.Q27_I4R_APP_NAME,
                                     env_over={R.ENV_KV_CACHE_DTYPE: "i8"})
    leaves, _ = R.config_walk(flipped["cfg"])
    hits = leaves.get("kv-cache-dtype", [])
    assert len(hits) == 1 and hits[0][1] == "i8", (
        f"cf-161 C03 teeth: planted i8 did not reach the fifth lane's config (rendered {hits!r}) — "
        "the kv key is HARDCODED in the FORM, not sourced from the lane's input"
    )
    base = R.config_leaf_paths(R.lane_rendered_config(R.Q27_TP2_APP_NAME)["cfg"])
    var = R.config_leaf_paths(flipped["cfg"])
    value_deltas = {p for p in base if p in var and base[p] != var[p]}
    kv_paths = {p for p in value_deltas if p.split(".")[-1] == "kv-cache-dtype"}
    assert not kv_paths, (
        "cf-161 C03 teeth: with both TP2 lanes authored i8 the configs still differ by a kv value — "
        "the pair law's refusal cannot fire (the diff is not reading the authored input)"
    )
    assert value_deltas == set(), (
        f"cf-161 C03 AC2: with equal kv inputs the two TP2 configs must be IDENTICAL up to folded "
        f"identity, surviving deltas {sorted(value_deltas)} — a per-lane difference OUTSIDE the "
        "kv+identity allowance means a duplicated profile block or a smuggled per-lane arm; the "
        "pair is a copy and the fifth lane must refuse it"
    )


@helm_skip
def test_c03_i6r_fallback_value_is_a_one_line_input_edit():
    """C03 acceptance task, mechanism half: i6r is the ruled FALLBACK VALUE of
    the same passed-in input. Planting it (the one-line edit's render effect)
    must move the kv key and NOTHING else: the config diff vs the lane's own
    authored render is exactly the kv path. If the fallback ever needed a FORM
    change (a new key, an env rename, a chart byte), that diff would carry the
    extra path and this leg reddens — which is the owner's 'never a FORM
    change' law made executable."""
    authored = R.lane_rendered_config(R.Q27_I4R_APP_NAME)
    swapped = R.lane_rendered_config(R.Q27_I4R_APP_NAME,
                                     env_over={R.ENV_KV_CACHE_DTYPE: R.Q27_I4R_KV_FALLBACK})
    a = R.config_leaf_paths(authored["cfg"])
    b = R.config_leaf_paths(swapped["cfg"])
    kv = _kv_path(a)
    assert b[kv] == R.Q27_I4R_KV_FALLBACK, (
        f"cf-161 C03 [{R.Q27_I4R_APP_NAME}]: planting i6r rendered {b.get(kv)!r} at {kv!r} — "
        "the ruled fallback VALUE must be servable through the same input"
    )
    deltas = {p for p in a if p in b and a[p] != b[p]}
    assert deltas == {kv}, (
        f"cf-161 C03: the i6r swap moved {sorted(deltas)} — a fallback-value edit is ONE input "
        "line; anything else moving is the FORM-change the ruling forbids"
    )
    extra = set(b) - set(a)
    assert not extra, (
        f"cf-161 C03: the i6r swap grew keys {sorted(extra)} — fallbacks never grow the config"
    )


@helm_skip
def test_c04_pair_delta_sets_are_generalized_data_all_pairs_green_at_once():
    """C04 AC1/Tests: the fold law's allowed-delta set is generalized per-pair
    DATA (FLASH_PAIR_LAW), not an `if lane ==` branch — this leg walks EVERY
    sibling pair in ONE run and asserts each render conforms to its own row
    of the data: allowed value leaves, allowed present-only leaves, and the
    ruled authored-difference count INCLUDING the folded identity
    (q27↔q27-TP2 3, fn↔radiance-i4r 2, fn↔radiance-long-context 4, the
    q27 kv-pair precedent 2). [2026-12-02 owner ruling, dated: fn↔radiance-i4r
    is 3 now — the ruled seqs delta (12 at D24, 20 since 2026-12-03 D26; the
    delta COUNT the rows carry is what this leg pins, and the raise leaves it
    3).] [2026-12-05 D35, dated: fn↔radiance-i4r is 4 again (seqs re-authored at
    4) and fn↔radiance-long-context is 5 (the depth lane's first authored value);
    the rows' counts are the data this leg pins.] [2026-12-06 cf-161 D37,
    dated: the counts this leg reads are the rows' DATA — 4 (fn↔i4r) and 6
    (fn↔long-context, the D36 ngram leaf) — and the seqs digits inside them are
    3 on both capped lanes since the D37 cap step; the 4/5 wording above is the
    D35-era print. The default plant below is the seqs axis and reaches only
    the two q27 rows, the only ones carrying no fifth_plant; both compose the
    fallback 8, so its planted 4 stays a real delta outside their declared
    sets.] [2026-12-06 owner ruling D38, dated: fn↔radiance-long-context is 7
    now (the park-tier raise authors prefix-cache-mib 30720 on the depth lane
    while fn keeps 16384 — the row's DATA carries it, this leg reads the rows);
    fn↔radiance-i4r STAYS 4 (both tiers 16384 — the raise is lc-only); the
    6 above is the D36/D37-era print; the fn↔long-context fifth_plant stays the
    host-pool axis (the now-declared tier is no longer a smuggle candidate).
    The default plant below is still the seqs axis reaching only the two q27
    rows — unchanged.] [2026-12-10 cf-161 D55 owner rulings, dated: the map is
    FIVE pairs now — the qwen4 TP pair joins at authored 7 (moved model/tp/ctx/
    seqs/spec + added tp-wire + folded identity), carrying its OWN fifth_plant on
    the KV axis because the default seqs plant landed INSIDE its declared set
    (the D36 lesson, same mechanism). The generalized walk below reads the rows,
    so the pair arrives with no leg edit.] The fifth-leaf refusal the plants exercise
    per pair is asserted here once more through the data channel: a planted
    off-set axis (row["fifth_plant"] — seqs unless the row's own leaves own
    seqs) lands OUTSIDE the declared set. All pairs green at once, or the
    pair-scoped DATA is a fiction."""
    law = R.FLASH_PAIR_LAW
    for (base, var), row in sorted(law.items()):
        diff = R.pair_fold_diff(base, var)
        assert not diff["only_base"], (
            f"cf-161 C04 pair data [{base}↔{var}]: the variant lost sibling leaves "
            f"{sorted(diff['only_base'])} — the fold is not the pair's declared shape"
        )
        added = {p.split(".")[-1] for p in diff["only_var"]}
        assert added == row["added_leaves"], (
            f"cf-161 C04 pair data [{base}↔{var}]: present-only leaves {sorted(added)}, want "
            f"exactly {sorted(row['added_leaves'])} (the data's added set is the pair's law)"
        )
        moved = {p.split(".")[-1] for p in diff["value_deltas"]}
        assert moved == row["value_leaves"], (
            f"cf-161 C04 pair data [{base}↔{var}]: value leaves {sorted(moved)}, want exactly "
            f"{sorted(row['value_leaves'])} — a fifth leaf is a duplicated profile or a "
            "smuggled per-lane arm, and a missing one is a lane that lost its own axis"
            "\n  [cf-205 C12 era, dated: radiance-q435↔radiance-q435-tp2 co-render the native 1M "
            "only once the D-P39 reconfig bytes land — until then this pair's extra "
            "max-model-len leaf is a DESIGNED-RED naming C12; drift on any other pair is a "
            "regression.]"
        )
        authored = len(moved) + len(added) + 1  # +1: the folded served identity (D1/D2)
        assert authored == row["authored"], (
            f"cf-161 C04 AC1: [{base}↔{var}] states {authored} authored differences, want the "
            f"ruled {row['authored']} — the rows' counts are DATA (D35: fn↔i4r 4, "
            "fn↔long-context 5; [2026-12-06 D38: that pair is 7 since the park-tier "
            "raise authored the depth lane's tier leaf]; the leg's docstring "
            "carries the era list), drift is a ruling, not a fix"
        )
        plant_env, plant_val = row.get("fifth_plant", (R.ENV_PREFIX + "MAX_NUM_SEQS", "4"))
        fifth = R.pair_fold_diff(base, var, var_env={plant_env: plant_val})
        fmoved = {p.split(".")[-1] for p in fifth["value_deltas"]}
        assert fmoved - row["value_leaves"], (
            f"cf-161 C04 pair data [{base}↔{var}]: a planted {plant_env} move stayed inside "
            f"the declared set {sorted(fmoved)} — the fifth-leaf refusal has no teeth for "
            "this pair"
        )


def _kv_path(leaf_map: dict) -> str:
    """The kv leaf's full path in a folded leaf map (layout tolerance: the key
    may sit at top level or under a scope the 2.x wave picks)."""
    paths = [p for p in leaf_map if p.split(".")[-1] == "kv-cache-dtype"]
    assert len(paths) == 1, f"cf-161 C03 harness: kv leaf paths in the rendered config: {paths}"
    return paths[0]


@helm_skip
def test_c03_anti_duplication_diff_allows_only_kv_and_identity():
    """C03 AC2/Tests — the anti-duplication diff: render BOTH q27-TP2 variants
    and diff the identity-folded leaf maps (the served-id entry name folds to
    <ID>, so identity paths disappear). Allowed: value_deltas EXACTLY the kv
    path; NO structural-only side (one config carrying a key the other lacks)
    — a per-lane kv arm in the chart FORM or a duplicated profile block shows
    up as one of those two shapes and fails."""
    diff = R.tp2_variant_diff()
    assert not diff["only_base"] and not diff["only_var"], (
        "cf-161 C03 AC2: the two TP2 renders differ STRUCTURALLY — "
        f"tp2-only {sorted(diff['only_base'])}, i4r-only {sorted(diff['only_var'])}. The variants "
        "share one FORM and one profile derivation; a key present on one side only is a "
        "duplicated profile block or a per-lane arm in the chart"
    )
    # cf-161 C03 review nit (diagnostics-only, meaning unchanged): the old
    # form indexed value_deltas[p] over kv_paths — on a byte-copy pair the
    # deltas are EMPTY while the kv PATH still exists on both sides, so the
    # copy-refusal crashed with a KeyError instead of speaking. Same law,
    # now stated without indexing: nothing outside the kv path may differ.
    outside = {p: v for p, v in diff["value_deltas"].items() if p not in diff["kv_paths"]}
    assert not outside, (
        f"cf-161 C03 AC2: value deltas outside the kv path: {sorted(outside)} — the allowed "
        "delta set is {kv-cache-dtype} after identity folding (served id/model-path/pool names "
        "fold away or are legitimately shared: both variants serve the same pack)"
    )
    assert len(diff["kv_paths"]) == 1 and diff["value_deltas"] == {
        p: ("i8", "i4r") for p in diff["kv_paths"]
    }, (
        "cf-161 C03 AC2 (anti-duplication law): the kv delta is not exactly i8 -> i4r: "
        f"{diff['value_deltas']!r} — an EMPTY delta set here means the fifth lane is a byte-copy "
        "of its TP2 sibling (the duplication this criterion exists to refuse); any other shape is "
        "a kv value off the ruled pair"
    )


def test_c03_catalog_trio_and_ladder_for_the_fifth_lane():
    """C03 task 3 + Tests 'catalog-contract leg': the fifth lane's catalog trio
    5/1/0 is present in .opencode/opencode.jsonc (rows <served-id>{,-urgent,-low}
    with body.priority) and the radiance urgent ladder stays 9/8/7/6/5 (D-22
    carries: unique urgents, the second NAMED low tie, the twelve existing rows
    never move). The file is JSONC — strip line comments before parsing, same
    idiom as the pipeline-models suite reads it."""
    import json as _json
    raw = (R.REPO_ROOT / ".opencode" / "opencode.jsonc").read_text()
    doc = _json.loads(re.sub(r"^\s*//.*$", "", raw, flags=re.MULTILINE))

    # locate the models map: the dict keyed by the existing radiance row ids
    models = None

    def find(node):
        nonlocal models
        if isinstance(node, dict):
            if R.Q27_TP2_SERVED_ID in node and isinstance(node.get(R.Q27_TP2_SERVED_ID), dict):
                models = node
                return
            for v in node.values():
                find(v)
        elif isinstance(node, list):
            for v in node:
                find(v)

    find(doc)
    assert models is not None, (
        f"cf-161 C03 harness fault: no catalog map keyed by {R.Q27_TP2_SERVED_ID} in opencode.jsonc "
        "— the file moved shape; re-anchor this leg in the test session, never by editing the file"
    )

    def prio(key):
        row = models.get(key)
        assert isinstance(row, dict), f"cf-161 C03: catalog row {key!r} is missing"
        return (row.get("body") or {}).get("priority")

    sid = R.Q27_I4R_SERVED_ID
    got = {"urgent": prio(f"{sid}-urgent"), "default": prio(sid), "low": prio(f"{sid}-low")}
    assert got == dict(R.Q27_I4R_CATALOG_PRIOS), (
        f"cf-161 C03: the fifth lane's trio is {got}, want {R.Q27_I4R_CATALOG_PRIOS} "
        "(D-22 ladder: urgent 5 unique, default 1 = this lane's own floor, low 0 = the second "
        "NAMED low tie); designed-red naming C03's wiring trio"
    )
    radiance_ids = [R.SERVED_ID, R.Q27_SERVED_ID, R.FLASH_TP1_SERVED_ID, R.Q27_TP2_SERVED_ID, sid]
    urgents = sorted((prio(f"{i}-urgent") for i in radiance_ids), reverse=True)
    assert urgents == [9, 8, 7, 6, 5], (
        f"cf-161 C03: the radiance urgent ladder is {urgents}, want the unique 9/8/7/6/5 (D-22) — "
        "no re-rank of the existing rows is in this ticket's scope"
    )
    lows = sorted(prio(f"{i}-low") for i in radiance_ids)
    ties = sorted({p for p in lows if lows.count(p) > 1})
    assert ties == [0, 1], (
        f"cf-161 C03: low-rung ties {ties}, want exactly the two NAMED ties (0: q27/i4r, "
        f"1: fn/tp2) — a third tie or a broken named tie means an existing row moved: {lows}"
    )
