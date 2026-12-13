# cf-161 C03 — the i4r acceptance criterion, in-repo NOW (chunks/C03.md
# acceptance task + AC6: "an i4r acceptance criterion + i6r fallback exists
# in-repo (a file/test asserts the bar)"). There is no published accuracy data
# for the smaller-KV class on these model families (RESEARCH §4 records the
# dtype as new to 2.4.0 with no upstream benchmarks), so the criterion cannot
# quote a number from thin air — what CAN exist in-repo now is the METHOD, the
# shape of the BAR, and the FALLBACK law, and that is what this file owns:
#
#   METHOD  — the owner-run tool-calling A/B carries across from U-6 (D-23):
#             the i4r lane receives NO routed traffic until the A/B is on
#             record; the capacity side of the pair is the D8 receipt gate's
#             own per-lane pool print (M full-length sessions + the backing
#             N%), read from the lane's first boot.
#   BAR     — two parts, both machine-visible at Deployment:
#             (q) quality: the owner-executed tool-calling A/B shows no
#                 regression against the i8 TP2 sibling at the same context —
#                 the A/B's recorded verdict is the receipt; this repo encodes
#                 the LAW (a recorded non-regression gates routing), never an
#                 invented numeric floor, because inventing one would be a
#                 pass-on-absence value (the D49 class).
#             (c) capacity: the smaller KV must actually fund MORE — the
#                 i4r lane's printed M at its own bar (8, the fallback) must
#                 strictly exceed the i8 sibling's printed M, both read under
#                 the receipt gate's M>=bar law. No derived figure is a pass
#                 condition NOWHERE (the receipt law); the prints adjudicate.
#   FALLBACK — if either part misses, the ruled response (owner 2026-11-30)
#             is a ONE-LINE edit of the lane's passed-in RADIANCE_KV_CACHE_-
#             DTYPE to the fallback VALUE i6r (same 2.4.0 origin), plus a
#             DECISIONS line. It is never a FORM change, never a profile
#             change, never a gate change — the mechanism leg proving
#             "one-line edit renders i6r with no other key moving" lives in
#             test_tp2_variants (the i6r-swap arm).
#
# Red state at handoff (designed): the roster-note byte (the human-readable
# publication of the same criterion) lands with C03-dev's docs task — those
# legs are the designed reds naming C03. The ruling-constant legs are green
# today by construction and must stay green: a future wave that quietly
# deletes the fallback constant or re-names the A/B gate reddens here first.
#
# Run per-directory: python3 -m pytest charts/radiance/tests -v

from __future__ import annotations

import re

import radiance_testlib as R

ROSTER_NOTE = R.REPO_ROOT / ".agents" / "notes" / "radiance-multi-instance-roster.md"


def test_c03_the_ruling_constants_encode_the_fallback_law():
    """The criterion's load-bearing constants, machine-readable in the
    testlib (single source): the fifth lane's AUTHORED value is i4r, the ruled
    fallback VALUE is i6r, both are 2.4.0-origin accepted dtypes for our
    families, and the fallback is NOT a lane anywhere (it is a value awaiting
    a ruled edit, not a topology change)."""
    assert R.Q27_I4R_KV_DTYPE == "i4r"
    assert R.Q27_I4R_KV_FALLBACK == "i6r"
    for dtype in (R.Q27_I4R_KV_DTYPE, R.Q27_I4R_KV_FALLBACK):
        assert dtype in R.KV_DTYPES_ACCEPTED, (
            f"cf-161 C03 AC6: {dtype} must be an ACCEPTED dtype for our families — a fallback "
            "that cannot boot is not a fallback"
        )
    authored = set(R.LANE_KV_AUTHORED.values())
    assert R.Q27_I4R_KV_FALLBACK not in authored, (
        "i6r is the FALLBACK VALUE of the fifth lane's input, not a sixth posture; if a lane "
        "now authors it, the fallback was exercised — that is a DECISIONS line and a re-pin "
        "of THIS leg through the test session, not a silent constant flip"
    )


def test_c03_no_live_surface_routes_the_i4r_lane_by_default():
    """The METHOD's gate half: the i4r lane rests at 0 (a C03 block shape the
    resting-lanes suite pins) AND no catalog routing bypasses the A/B law —
    here that is the bar that the lane's catalog rows exist only as the D-22
    trio (checked in test_tp2_variants) and the outer llama-swap models/matrix
    never name the wire id (the resting-lanes outer-list leg covers the
    service file; this leg covers the CHART defaults, the second carrier)."""
    chart_text = R.chart_values_text()
    assert R.Q27_I4R_SERVED_ID not in chart_text, (
        "cf-161 C03: the chart's own defaults name the i4r wire id — lane-specific ids are "
        "lane DATA (the D43 fork-class bar), and the A/B gate presumes the id routes nowhere "
        "by chart default"
    )


def test_c03_roster_note_publishes_the_acceptance_criterion():
    """AC6's human-readable half: the roster note (the prose-parity carrier
    C03 owns) publishes the SAME criterion this file encodes — the tool-calling
    A/B gate before routing, the printed-M capacity comparison against the i8
    sibling, and the i6r one-line fallback with its DECISIONS-line rider.
    Designed-red naming C03-dev until the note byte lands; the needles are the
    criterion's own vocabulary, so a re-worded note that keeps the law passes
    and one that drops any part of it reddens."""
    assert ROSTER_NOTE.is_file(), f"cf-161 C03: {ROSTER_NOTE} missing — the prose carrier is gone"
    flat = " ".join(ROSTER_NOTE.read_text().split())
    assert re.search(r"(?i)tool[ -]calling", flat) and re.search(r"(?i)\bA/B\b|A-B", flat), (
        "cf-161 C03 AC6: the roster note carries no tool-calling A/B sentence — the acceptance "
        "METHOD must be readable where the roster is read (designed-red naming C03-dev)"
    )
    assert re.search(r"(?i)i4r[^.]{0,160}(fallback|i6r)|(fallback|i6r)[^.]{0,160}i4r", flat), (
        "cf-161 C03 AC6: the note never states the i4r -> i6r one-line fallback law "
        "(designed-red naming C03-dev)"
    )
    assert re.search(r"(?i)one[ -]line|passed[ -]in|DECISIONS", flat), (
        "cf-161 C03 AC6: the fallback is published without its shape (one-line edit of the "
        "passed-in value + a DECISIONS line) — the FORM-change misreading the owner's ruling "
        "exists to prevent (designed-red naming C03-dev)"
    )


# =============================================================================
# cf-161 rework round C03/C04/C05 — the FLASH pair laws, aimed at the
# fn↔radiance-i4r and fn↔radiance-long-context sibling pairs (this file is the
# pair-law home; test_tp2_variants keeps the TP2-geometry pair). The allowed
# delta set is DATA (radiance_testlib.FLASH_PAIR_LAW) shared by all three
# sibling pairs, so the q27 pair's count, the i4r pair's TWO authored
# differences and the long-context pair's FOUR coexist without any
# generalized fleet count — pair-scoped wording, C03 AC1. [2026-12-02: the
# admission ruling D24 adds a THIRD authored leaf to the i4r pair (its seqs
# 12) — the fold leg names the ruled leaf set as DATA; this banner keeps the
# shipped C03 pair's count as its historical wording.]
# [2026-12-06 owner ruling D38, dated: the two counts above are era — the rows
# now read 4 (fn↔radiance-i4r, unchanged) and 7 (fn↔radiance-long-context, the
# park-tier raise authored the depth lane's prefix-cache-mib). Still pair-scoped
# DATA, still no generalized fleet count — the law this banner guards is unchanged.]
# =============================================================================

import yaml  # noqa: E402  (module-top imports above predate this append)

FN_LANE_KEY = "radiance"
KV_LEAF = "models.<ID>.kv-cache-dtype"
CTX_LEAF = "models.<ID>.max-model-len"
ROPE_LEAF = "models.<ID>.rope-scaling"


def _law(pair: tuple) -> dict:
    law = R.FLASH_PAIR_LAW[pair]
    return law


def _leaves_of(deltas: dict) -> set:
    return {p.split(".")[-1] for p in deltas}


def _fold_leg(base: str, var: str, expected_values: dict, expected_added: set, why: str):
    diff = R.pair_fold_diff(base, var)
    assert not diff["only_base"], (
        f"cf-161 pair fold [{base}↔{var}]: {base}-only leaves {sorted(diff['only_base'])} — "
        f"the variant lost a sibling leaf ({why})"
    )
    got_added = {p.split(".")[-1] for p in diff["only_var"]}
    assert got_added == expected_added, (
        f"cf-161 pair fold [{base}↔{var}]: variant-only leaves {sorted(got_added)}, want "
        f"exactly {sorted(expected_added)} ({why})"
    )
    got_values = {p.split(".")[-1]: v for p, v in diff["value_deltas"].items()}
    assert got_values == expected_values, (
        f"cf-161 pair fold [{base}↔{var}]: value deltas {got_values}, want exactly "
        f"{expected_values} ({why})"
    )


def test_c03_flash_i4r_pair_fold_allows_kv_seqs_and_identity_only():
    """C03 AC1 (the owner's anti-duplication criterion for the flash pair):
    the fn↔radiance-i4r rendered-config pair deltas EXACTLY kv-cache-dtype
    ("i8" → "i4r") plus the folded identity; max-model-len and rope-scaling
    are provably NOT among the deltas (same window, no rotary), and there is
    no structural side. Designed-red until C03 lands the lane. [2026-12-02 owner
    ruling, dated: the ruled seqs raise adds max-num-seqs (8 to 12; 20 since
    [2026-12-03, D26: the session-cap ruling raised the authored seqs, the
    delta SET this leg carries is unchanged — the digits derive]) to the
    delta set; ctx and rope stay refused and the added side stays empty.]
    [2026-12-05 owner ruling D33, dated: the RAM-ngram ruling adds the PAIRED
    ngram-placement leaf — fn keeps the fallback disk, i4r authors ram
    (I4R_NGRAM_PLACEMENT) — the values derive from the two ruled profiles;
    ctx and rope STAY refused and the added side stays empty. The leg's name
    carries the pre-D33 set; this rider is the current law.]
    [2026-12-05 owner ruling D34, dated: the capacity ruling re-unifies seqs at
    the fallback 8 — the fold compares RENDERED VALUES, so an equal-8 seqs is
    not a delta and the max-num-seqs LEAF LEAVES the set (the seqs env RETIRES
    with the move — fallback-equal authors nothing, the D-20 law — and the
    composed 8==8 is fold-invisible). The set returns to the two ruled value
    leaves below; the 8-to-12-to-20 wordings above are labeled record.]
    [2026-12-05 owner ruling D35, dated: the capacity cap RE-FORMS the seqs leaf
    — the lane authors seqs 4 (below the fallback, env back per ENV_DEFAULTED),
    so fn 8 <-> i4r 4 is a rendered value delta again; the leaf re-joins the set
    and the values below derive. The D34 equal-8 era is record.] [2026-12-06
    cf-161 D37, dated: the cap steps 4 -> 3 — fn 8 <-> i4r 3; the
    leaf set and this leg's shape are unchanged, the values ride the
    constants.]"""
    _fold_leg(FN_LANE_KEY, R.I4R_APP_NAME,
              {"kv-cache-dtype": ("i8", R.I4R_KV_DTYPE),
               "max-num-seqs": (R.MAX_NUM_SEQS_DEFAULT, R.I4R_MAX_NUM_SEQS),
               "ngram-placement": (R.FULL_PROFILE["--ngram-placement"], R.I4R_NGRAM_PLACEMENT)},
              set(),
              "same pack, same window, the smaller-KV input, the capped admission seqs, the "
              "ruled RAM placement and identity only — D12 + owner 2026-12-02 + D33 + D35")
    law = _law((FN_LANE_KEY, R.I4R_APP_NAME))
    assert law["value_leaves"] == {"kv-cache-dtype", "max-num-seqs", "ngram-placement"} \
        and not law["added_leaves"]


def test_c03_flash_i4r_pair_plants_redden_both_ways():
    """Falsifications both ways (C03 AC1): a planted context bump to the
    SIBLING's figure and a planted rope line are smuggled axes the pair does
    not own — each must push the fold diff OUT of the allowed set."""
    law = _law((FN_LANE_KEY, R.I4R_APP_NAME))
    planted_ctx = R.pair_fold_diff(FN_LANE_KEY, R.I4R_APP_NAME,
                                   var_env={R.ENV_PREFIX + "MAX_MODEL_LEN": str(R.LONGCTX_CTX)})
    moved = _leaves_of(planted_ctx["value_deltas"])
    assert moved - law["value_leaves"], (
        f"C03 AC1 tooth: a planted ctx move stayed inside the allowed set {sorted(moved)} — "
        "the fold cannot refuse a smuggled context bump"
    )
    planted_rope = R.pair_fold_diff(FN_LANE_KEY, R.I4R_APP_NAME,
                                    var_env={"RADIANCE_ROPE_SCALING": "yarn:" + "2"})
    added = {p.split(".")[-1] for p in planted_rope["only_var"]}
    assert added - law["added_leaves"], (
        f"C03 AC1 tooth: a planted rope line stayed inside the allowed added set {sorted(added)} — "
        "this lane does not own a rotary override (the native window is its point)"
    )


def test_c03_i4r_profile_is_the_fn_profile_plus_exactly_three_values():
    """i4r_profile() = fn's FULL_PROFILE + EXACTLY the three authored value
    deltas (kv input, served id, ruled seqs 20 [2026-12-03, D26: 12 at the
    D24 admission ruling, raised by the session-cap ruling]) — the clone-shape derivation,
    fourth values refused. [2026-12-02 owner ruling, dated: the seqs arm is
    inverted from this leg's shipped shape — the ruling MAKES the flash pair
    own a seqs delta (admission 12 on the owner's live short-prompt
    observation — 20 since [2026-12-03, D26]), fn keeps the fallback 8, and a
    fourth value stays the duplicated-block class.] [2026-12-05 owner ruling D33,
    dated: the RAM placement (I4R_NGRAM_PLACEMENT) is the ruled FOURTH delta —
    the leg's name keeps the three-value era, this rider is the current law; a
    fifth value is the refusal class now, and the in-memory tooth below keeps
    its off-set plants exactly as written. [2026-12-05 owner ruling D34, dated:
    the seqs DELTA dissolves — the constant equals the fallback 8 again, so the
    profile still carries the KEY at the composed 8 (env retired, D-20 law) but
    only TWO value deltas remain (kv, ngram) beside the identity; the seqs arm
    below re-senses from split-pins to byte-pins.]]"""
    parent = dict(R.FULL_PROFILE)
    want = dict(parent)
    want["--kv-cache-dtype"] = R.I4R_KV_DTYPE
    want["--max-num-seqs"] = R.I4R_MAX_NUM_SEQS
    want["--served-model-name"] = R.I4R_SERVED_ID
    want["--ngram-placement"] = R.I4R_NGRAM_PLACEMENT
    got = {f: str(v) for f, v in R.lane_profile(R.I4R_APP_NAME).items()}
    assert got == want, (
        "cf-161 C03 (seqs co-move 2026-12-02): the radiance-i4r ruled profile is NOT "
        "(fn profile + kv input + own id + ruled seqs): "
        f"differing flags {sorted(f for f in set(got) | set(want) if got.get(f) != want.get(f))}"
    )
    assert got["--kv-cache-dtype"] == R.I4R_KV_DTYPE != parent["--kv-cache-dtype"], \
        "the kv split is gone — the flash i4r lane serves its parent's cache class (duplication)"
    # [2026-12-05 owner ruling D34, dated — arm re-sensed] [2026-12-05 owner
    # ruling D35, dated — the split class RETURNS]: the capacity cap authors
    # i4r seqs 4, below the fallback, so the lane SPLITS from fn (4 vs 8) by
    # ruling again; the D34 equal-8 window is era. [2026-12-06 cf-161 D37: the
    # split holds at 3 vs 8 — the digit rides the constant, the law is the
    # same.] The arm pins BOTH sides to their constants:
    # drift on either byte (or a smuggled value) reddens here and in the fold.
    assert (got["--max-num-seqs"], parent["--max-num-seqs"]) == (
        R.I4R_MAX_NUM_SEQS, R.MAX_NUM_SEQS_DEFAULT
    ), (
        f"radiance-i4r's seqs byte is off its ruled value — want the lane's "
        f"{R.I4R_MAX_NUM_SEQS} ([2026-12-05 D35: owner capacity cap — \"degrades after 4\" — "
        f"authored below the fallback; the 12/20/equal-8/4 eras are record, 3 since "
        f"[2026-12-06 D37]]) and fn's fallback "
        f"{R.MAX_NUM_SEQS_DEFAULT}; drift on either side is a ruling, not a fix"
    )
    # the next-value cannot-move tooth, in-memory (FOURTH post-2026-12-02): any
    # further flag swap breaks the derived equality the lane's spec must satisfy.
    for extra_flag, extra_value in (("--max-model-len", str(R.LONGCTX_CTX)),
                                    ("--rope-scaling", "yarn:" + "2")):
        third = dict(want)
        third[extra_flag] = extra_value
        assert third != got, (
            f"cf-161 C03 teeth: a child profile carrying the extra {extra_flag} passed the "
            "two-delta equality — the count cannot bite"
        )


def test_c03_flash_i4r_one_line_kv_input_edit():
    """The ruled FALLBACK VALUE through the same input (mirror of the q27
    i6r arm): planting i6r on radiance-i4r moves the kv key and NOTHING
    else — a fallback edit is one input line, never a FORM change."""
    authored = R.lane_rendered_config(R.I4R_APP_NAME)
    swapped = R.lane_rendered_config(R.I4R_APP_NAME,
                                     env_over={R.ENV_KV_CACHE_DTYPE: R.I4R_KV_FALLBACK})
    a = R.config_leaf_paths(authored["cfg"])
    b = R.config_leaf_paths(swapped["cfg"])
    assert b.get(KV_LEAF) == R.I4R_KV_FALLBACK, \
        f"planting {R.I4R_KV_FALLBACK} rendered {b.get(KV_LEAF)!r} — the fallback must be servable"
    deltas = {p for p in a if p in b and a[p] != b[p]}
    assert deltas == {KV_LEAF}, f"the fallback swap moved {sorted(deltas)} — one input line only"
    assert not set(b) - set(a), "the fallback swap grew keys — fallbacks never grow the config"


def test_c04_long_context_pair_fold_kv_ctx_rope_and_identity():
    """C04 AC1: the fn↔radiance-long-context pair deltas are the THREE value
    leaves (kv, ctx) + the ROPE leaf present on the variant side only (a
    present-vs-absent byte is structural, never a value delta) — FOUR authored
    differences counting identity (D1/D2). [2026-12-06 owner ruling D38, dated:
    five value leaves now — kv, ctx, seqs, ngram, prefix-cache-mib — plus rope
    and the folded identity, the ruled seven; the body riders carry the chain.]"""
    # [2026-12-05 owner ruling D35, dated]: seqs 4 authored (capacity cap) adds
    # the max-num-seqs value leaf (fn 8 <-> lc 4) — five authored differences,
    # the rope byte stays the only structural (added) leaf.
    # [2026-12-05 owner ruling D36, dated — the D33 i4r precedent]: the RAM-
    # ngram ruling adds the PAIRED ngram-placement leaf — fn keeps the fallback
    # disk, the depth lane authors ram (LONGCTX_NGRAM_PLACEMENT) — the values
    # derive from the two ruled profiles and the authored count moves five ->
    # six. The leg's name keeps the C04 three-leaf era; this rider is the
    # current law.
    # [2026-12-06 cf-161 D37, dated: the seqs digit rides the constant (3 now,
    # fn 8 <-> lc 3) — the six authored differences and the leaf sets stand;
    # the "seqs 4" wording above is the D35-era print.]
    # [2026-12-06 owner ruling D38, dated — the SAME data channel the D36 rider
    # rode: the park-tier raise authors --prefix-cache-mib 30720 on the depth
    # lane while fn keeps the fleet 16384, so a PAIRED prefix-cache-mib value leaf
    # joins and the authored count moves six -> seven (5 value leaves + the rotary
    # added leaf + identity). The values below derive from the two ruled profiles;
    # the leg's "THREE value leaves" name stays the C04 era, this rider is the law.]
    _fold_leg(FN_LANE_KEY, R.LONGCTX_APP_NAME,
              {"kv-cache-dtype": ("i8", R.LONGCTX_KV_DTYPE),
               "max-model-len": (str(R.I4R_CTX), str(R.LONGCTX_CTX)),
               "max-num-seqs": (R.MAX_NUM_SEQS_DEFAULT, R.LONGCTX_MAX_NUM_SEQS),
               "ngram-placement": (R.FULL_PROFILE["--ngram-placement"],
                                   R.LONGCTX_NGRAM_PLACEMENT),
               "prefix-cache-mib": (R.FULL_PROFILE["--prefix-cache-mib"],
                                    R.LONGCTX_PREFIX_CACHE_MIB)},
              {"rope-scaling"},
              "same pack, depth lane: the ruled seven authored differences, the rotary the "
              "only added leaf (chunks/C04.md + D35 + D36 + D38)")
    law = _law((FN_LANE_KEY, R.LONGCTX_APP_NAME))
    assert law["value_leaves"] == {"kv-cache-dtype", "max-model-len", "max-num-seqs",
                                   "ngram-placement", "prefix-cache-mib"} \
        and law["added_leaves"] == {"rope-scaling"}
    diff = R.pair_fold_diff(FN_LANE_KEY, R.LONGCTX_APP_NAME)
    rope_vals = [v for p, v in diff["only_var"].items() if p == ROPE_LEAF]
    assert rope_vals == [R.LONGCTX_ROPE], \
        f"the variant rope leaf reads {rope_vals}, want the ruled {R.LONGCTX_ROPE!r}"


def test_c04_long_context_pair_plants_redden_both_ways():
    """Both plants on the depth pair: erasing the rope (the env removed) must
    fall OUT of the allowed added set — the pair law refuses a lane that lost
    its own axis; planting an undeclared axis must fall out of the value set
    [2026-12-05 D35, dated: the seqs plant this docstring shipped with became
    ruled data — seqs 4 is a declared leaf now — the outside-set plant moved to
    the ngram axis below; 2026-12-05 D36, dated: the ngram plant became RULED
    data in turn — the depth lane authors ram now — and the outside-set plant
    moved again, to the host-pool axis (U-40). [2026-12-06 cf-161 D37: the
    seqs leaf stays declared at 3 — the digit moves, the sets do not.]
    [2026-12-06 owner ruling D38, dated: the park-tier raise moved the prefix-
    cache tier INTO this pair's declared set (fn 16384 <-> lc 30720), so the
    tier is no longer a smuggle candidate; the host-pool axis stays the outside-
    set plant — it is still the most-frozen byte the pair declares no leaf for,
    exactly as the paragraph below recites.]]"""
    law = _law((FN_LANE_KEY, R.LONGCTX_APP_NAME))
    no_rope = R.pair_fold_diff(FN_LANE_KEY, R.LONGCTX_APP_NAME,
                               var_env={"RADIANCE_ROPE_SCALING": None})
    added = {p.split(".")[-1] for p in no_rope["only_var"]}
    assert added != law["added_leaves"], (
        "the depth lane's rope disappeared and the fold still conformed — the added-leaf "
        "half of the pair law is not enforced"
    )
    # [2026-12-05 owner ruling D36, dated — U-40 RE-FORGE]: the ngram-ram plant
    # this leg shipped since D35 is DECLARED data now (D36 authored the lane's
    # ram byte, ngram-placement joined the value leaves), so the smuggled-axis
    # tooth moves to the host-pool axis: 24576 family-wide, "Host pool 24576
    # ... UNTOUCHED per ruling" from D32 through D36 — no ruling has ever let a
    # TP2 lane author its own pool. The plant byte 43000 is the pool the TP1
    # sibling radiance-flash-TP1 actually rides: a real smuggle shape, planted
    # outside every set this pair declares.
    smuggled = R.pair_fold_diff(FN_LANE_KEY, R.LONGCTX_APP_NAME,
                                var_env={R.ENV_PREFIX + "HOST_POOL_MIB": "43000"})
    moved = _leaves_of(smuggled["value_deltas"])
    assert moved - law["value_leaves"], \
        f"a planted host-pool move stayed inside the allowed set {sorted(moved)} — the pair law " \
        f"must refuse any axis it does not declare (D36 re-forged from the ngram era)"


def test_c04_long_context_one_line_input_edits():
    """The 'one-line input edit' arms for the DEPTH pair: a rope change and a
    ctx change each render through the env channel moving their own key and
    nothing else (C04 Tests) — no FORM change is ever the shape of a data
    move."""
    authored = R.lane_rendered_config(R.LONGCTX_APP_NAME)
    a = R.config_leaf_paths(authored["cfg"])
    rope2 = R.lane_rendered_config(R.LONGCTX_APP_NAME,
                                   env_over={"RADIANCE_ROPE_SCALING": "yarn:" + "3"})
    b = R.config_leaf_paths(rope2["cfg"])
    assert b.get(ROPE_LEAF) == "yarn:" + "3", \
        f"planting the rope value rendered {b.get(ROPE_LEAF)!r} — the channel is the source"
    assert {p for p in a if p in b and a[p] != b[p]} == {ROPE_LEAF}, \
        "the rope edit moved more than the rope — one input line only"
    ctx2 = R.lane_rendered_config(R.LONGCTX_APP_NAME,
                                  env_over={R.ENV_PREFIX + "MAX_MODEL_LEN": "65536"})
    c = R.config_leaf_paths(ctx2["cfg"])
    assert {p for p in a if p in c and a[p] != c[p]} == {CTX_LEAF}, \
        "the ctx edit moved more than the ctx — one input line only"


def test_flash_pair_delta_sets_are_pair_scoped_data():
    """C03 AC1 pair-scoped-wording leg, as data: every sibling pair carries
    its OWN allowed delta set in FLASH_PAIR_LAW; no generalized fleet-wide
    count exists (the pairs' sets — tp-geometry, kv-only, kv+ctx+rope —
    coexist), and a fifth leaf on any pair is refused by the equality the
    fold legs assert. The counts are derived from the map, never spelled.
    [2026-12-01 C04 — dated]: the map grows to FOUR pairs; the original
    TP2 pair (q27↔q27-TP2, ruled 3 authored differences) joins as DATA per
    chunks/C04.md ("the set is DATA in the testlib, not an `if lane ==`
    branch"); the generalized all-pairs walk with the ruled counts lives in
    test_tp2_variants (C04 Tests). [2026-12-06 owner ruling D38, dated: the
    depth pair's set spelled now is kv + ctx + seqs + ngram + prefix-cache-mib
    values + the rope added leaf — the "kv+ctx+rope" above is the C03-era shape;
    still derived from the map, still no generalized fleet count.]"""
    law = R.FLASH_PAIR_LAW
    # [2026-12-10 cf-161 D55, dated: 4 -> 5 — the qwen4 TP pair (radiance-q435,
    # radiance-q435-tp2) joins as DATA, mirroring the (q27, q27-TP2) row's shape:
    # same family at two ranks, tp-wire the only added leaf, and five moved value
    # leaves (model/tp/ctx/seqs/spec) where the q27 pair moved two. The pair-
    # scoped law is unchanged: the map stays the only count site.]
    # [2026-12-12 cf-255, dated: 5 -> 6 — the STOCK Swift Qwen4-35B-A3B IQ4R PAIR
    # (radiance-swift, radiance-swift-tp2) joins as DATA, mirroring the q435 TP
    # pair's shape: same finetune family at two ranks, tp-wire the only added leaf.
    # Its moved value leaves are three, not four — the owner's 1M-on-both ruling
    # puts BOTH members at 1048576, so max-model-len does NOT diff (it was a q435-
    # pair leaf only because that TP2 shipped the 262144 family figure): tp, seqs
    # (12 vs 16), spec (0 vs 3). The pair-scoped law is unchanged: the map stays
    # the only count site.]
    assert len(law) == 6, f"six sibling pairs share the fold law, found {sorted(law)}"
    sizes = {pair: (len(v["value_leaves"]), len(v["added_leaves"])) for pair, v in law.items()}
    assert len({*map(tuple, sizes.values())}) > 1, \
        f"all pairs state the same delta-set size {sizes} — a generalized count crept back in"
    # the q27 pair's existing fold (owned by test_tp2_variants) must conform to
    # the DATA too — one law, one source:
    q27 = R.tp2_variant_diff()
    q27_law = law[(R.Q27_TP2_APP_NAME, R.Q27_I4R_APP_NAME)]
    assert not q27["only_base"] and not q27["only_var"]
    assert _leaves_of(q27["value_deltas"]) <= q27_law["value_leaves"], \
        f"the q27 pair's fold moved leaves outside its data-declared set: {_leaves_of(q27['value_deltas'])}"


def test_c03_i4r_peer_floor_tracks_its_routed_state():
    """The floor pair law (C03 Tasks 2 + C04 Tests): the peers hop's
    priority? byte and the lane's catalog rows move TOGETHER and the
    EVIDENCE file agrees at every commit. Unrouted (today through C03): the
    D-22 inherited-fn-rung placeholder while no row exists. Routed (C04):
    the ruled default rung 0 of the 4/0/0 trio, named in the diagnostic.
    Any half-move — rows without the flip, the flip without rows, or an
    evidence file that disagrees — reddens."""
    doc = yaml.safe_load(R.SERVICE_VALUES.read_text())
    peer = (((doc.get("llama-swap") or {}).get("config") or {}).get("peers") or {}).get(R.I4R_APP_NAME)
    assert peer is not None, (
        f"C03: llama-swap.config.peers.{R.I4R_APP_NAME} missing — the hop is lane data dev "
        "conforms to the evidence file (designed-red naming C03-dev)"
    )
    floor = ((peer.get("filters") or {}).get("setParams") or {}).get("priority?")
    ev = R.lane_peers_evidence_from(R.I4R_PEERS_EVIDENCE, R.I4R_APP_NAME)
    ev_floor = ((ev.get("filters") or {}).get("setParams") or {}).get("priority?")
    routed = R.lane_catalog_trio(R.I4R_APP_NAME) is not None
    if routed:
        trio = R.lane_catalog_trio(R.I4R_APP_NAME)
        assert trio == (R.I4R_CATALOG_PRIOS["urgent"], R.I4R_CATALOG_PRIOS["default"],
                        R.I4R_CATALOG_PRIOS["low"]), \
            f"the landed trio {trio} disagrees with the ruled 4/0/0 constants"
        assert floor == ev_floor == R.I4R_PEER_FLOOR_ROUTED, (
            f"C04 AC6: floor is {floor} / evidence {ev_floor}, want the ruled default rung "
            f"{R.I4R_PEER_FLOOR_ROUTED} (the D18 4/0/0 trio's default class) — rows and floor "
            "move in ONE commit or the pair law reddens"
        )
    else:
        assert floor == ev_floor == R.I4R_PEER_FLOOR_UNROUTED, (
            f"C03: unrouted lane's floor is {floor} / evidence {ev_floor}, want the held "
            f"{R.I4R_PEER_FLOOR_UNROUTED} — a floor of 0 before the rows land would route "
            "an unruled queue (the C04-flip-ahead class)"
        )


def test_c04_long_context_peer_floor_at_its_ruled_rung():
    """The long-context hop ships routed (C04 lands rows + floor 0 in one
    commit — the lane has no unrouted era): floor == evidence == 0, and the
    trio agrees. Designed-red until C04."""
    doc = yaml.safe_load(R.SERVICE_VALUES.read_text())
    peer = (((doc.get("llama-swap") or {}).get("config") or {}).get("peers") or {}).get(R.LONGCTX_APP_NAME)
    assert peer is not None, f"C04: peers.{R.LONGCTX_APP_NAME} missing (designed-red naming C04-dev)"
    floor = ((peer.get("filters") or {}).get("setParams") or {}).get("priority?")
    ev = R.lane_peers_evidence_from(R.LONGCTX_PEERS_EVIDENCE, R.LONGCTX_APP_NAME)
    ev_floor = ((ev.get("filters") or {}).get("setParams") or {}).get("priority?")
    assert floor == ev_floor == R.LONGCTX_PEER_FLOOR, (
        f"floor {floor} / evidence {ev_floor}, want the ruled default rung "
        f"{R.LONGCTX_PEER_FLOOR} of the 3/0/0 trio (D18: the default rung is 0 either way)"
    )
    trio = R.lane_catalog_trio(R.LONGCTX_APP_NAME)
    assert trio == (R.LONGCTX_CATALOG_PRIOS["urgent"], R.LONGCTX_CATALOG_PRIOS["default"],
                    R.LONGCTX_CATALOG_PRIOS["low"]), f"catalog trio {trio} disagrees with the ruled 3/0/0"


def test_c05_flash_pair_acceptance_law_is_published_in_the_roster_note():
    """C05 pair-law extension: the roster note must publish the FLASH pair's
    acceptance law in all three parts — METHOD (owner-run A/B through the
    routed traffic), BAR (non-regression at the same window AND the i4r
    lane's printed M strictly EXCEEDING fn's print, not just meeting the bar
    8 — D13's arithmetic made machine-visible), FALLBACK (the one-line i6r
    data edit + DECISIONS line, never a shortfall band for this lane).
    Designed-red until C03's note rows land."""
    note = (R.REPO_ROOT / ".agents" / "notes" / "radiance-multi-instance-roster.md").read_text()
    flat = re.sub(r"\s+", " ", note)
    assert re.search(re.escape(R.I4R_SERVED_ID), flat), \
        "C05: the roster note never names the radiance-i4r lane (designed-red naming C03-dev)"
    # cf-161 C05 mechanical repair (test-side, dated): a sentence boundary is
    # a period NOT inside a decimal — the raw "." split cut every model id
    # ("qwen3.8-...") in half, making this arm unsatisfiable for ANY prose.
    # One full stop still bounds the law, so strictness survives the fix.
    # cf-161 C05 mechanical repair, second arm (dated): EXISTENCE over
    # first-occurrence. The roster table's period-free cells glue the lane's
    # name and fn's served id into one fragment before any prose, so a
    # first-match reading can never reach the law sentence — the AC is that
    # the law is PUBLISHED, so any both-named sentence carrying it closes.
    # C05 fix round MAJOR-2 (2026-12-01, review-proven): the loose id-substring
    # match ("qwen3.8-flash-next-radiance" inside the sibling ids) plus the
    # wide strictly|exceed|beat disjunction (both words already sit in table
    # cells) made this leg green-on-absence — the reviewer carved the ENTIRE
    # bar clause and it stayed green. Teeth per adjudication: the bar is the
    # COLLOCATION strictly+(exceed|beat), and both ids must appear as whole
    # tokens.
    para = next((p for p in re.split(r"(?<=\D)\.|\.(?=\D)", flat)
                 if re.search(re.escape(R.I4R_APP_NAME) + r"(?![-\w])", p)
                 and re.search(re.escape(R.SERVED_ID) + r"(?![-\w])", p)
                 and re.search(r"(?i)strictly\s+(?:exceed|beat)", p)), "")
    assert re.search(r"(?i)strictly\s+(?:exceed|beat)", para), (
        f"C05 AC2/pair law: the flash-pair note must state the STRICT-EXCEED bar (beating "
        f"fn's printed M, not just the bar 8): paragraph={para[:220]!r}"
    )
    assert re.search(r"(?i)i4r[^.]{0,200}(fallback|i6r)|(fallback|i6r)[^.]{0,200}i4r", flat), \
        "C05: the flash pair's i6r one-line fallback law is not published beside the lane"
