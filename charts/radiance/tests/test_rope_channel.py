"""cf-161 C01 — the rope env channel (chunks/C01.md).

The rotary override is OPTIONAL lane data: a lane that authors
RADIANCE_ROPE_SCALING gets `rope-scaling: "<value>"` inside its own `models:`
entry; a lane that does not gets the key ABSENT (the shipped five prove it,
and C03's radiance-i4r re-proves it beside C04's long-context). The value is
SOURCED (a plant renders verbatim), never defaulted: the channel carries no
`:-` fallback byte, the required-guard count does not grow for it, and the
pair `rope-scaling: yarn:2` is banned from the FORM the moment any ruled
profile carries it (C04's) — the ban generator already does that, so the
C01-side tooth is synthetic (build the ban list from a rope-bearing profile
and prove the shipped bytes are clean of it).

The quoting law has a parser tooth: bare `rope-scaling: yarn:2` is a YAML
"mapping values are not allowed here" shape, so the rendered line MUST carry
the quoted byte — a FORM that dropped the quotes could not parse, and this
file pins both directions.

The full-leaf pins below are the PRE-CHUNK byte-identity authority (captured
at C01 test authoring, plan AC1): the five shipped lanes render exactly these
leaves today, after C01, and after every later chunk — a leaf added, removed
or re-valued on a shipped lane is a regression, not a side effect. New lanes
get their own pins when they land (C03/C04 tests); this file never edits them.
[2026-12-03, D26: the pins carry one DATED re-pin BY RULING — the flash-tier
host pool 4096 -> 16384 (fn; the q27 trio holds, the band ledger rules only
the flash tiers) and the new prefix-cache-ttl 0 added on all five — the
identity law itself is untouched: an UNRULED move still reddens it.
[2026-12-03 D27: second dated re-pin BY RULING — the q27 trio's tier byte
flips 4096 -> 16384 (owner band ruling, DECISIONS D27; the trio's 40Gi pair
rides with it); flash-tp1's mib ABSENCE law stands unchanged.]]
[2026-12-13 owner ruling D-P41, cf-205 C12: third dated re-pin BY RULING —
radiance-flash-tp1 becomes the fleet's SECOND rope author (yarn:2) and its
SERVE face moves to 524288; its pin carries the rope leaf and the moved digit
(designed-red naming C12 until the reconfig lands). The absence law stays the
law — it just follows the AUTHORED env, where it always pointed.]
"""

from __future__ import annotations

import pytest
import yaml

import radiance_testlib as R
import receipt_gate as G

# [AD-437 C01: the shipped-five rope census trims to the survivor that carries a
# PRE_CHUNK_LEAVES pin — flash-tp1. The fn/q27/q27-tp2/q27-i4r drops are gone; the
# other survivors (flash-tp2/swift-tp1/swift-tp2) join when their leaf pins are
# authored — flash-tp2 is the depth lane that AUTHORS rope, so its pin is the
# authored-branch case, not the absence case this census grades.]
SHIPPED_LANES = (R.FLASH_TP1_APP_NAME,)

ROPE_ENV = "RADIANCE_ROPE_SCALING"

# --- the pre-chunk leaf-set authority (C01 AC1) -------------------------------

PRE_CHUNK_LEAVES = {
    "radiance": {
        "memory.gpu-headroom-mib": "96",
        "models.<ID>.checkpoint-interval": "4096",
        "models.<ID>.host-pool-mib": "24576",
        "models.<ID>.kv-cache-dtype": "i8",
        "models.<ID>.max-model-len": "262144",
        "models.<ID>.max-num-batched-tokens": "2048",
        "models.<ID>.max-num-seqs": "8",
        "models.<ID>.model": "/models/radiance/qwen3.8-next-flash-iqr-v4.rad",
        "models.<ID>.ngram-placement": "disk",
        "models.<ID>.num-speculative-tokens": "3",
        "models.<ID>.placement": "expert_tiered",
        # [2026-12-03, D26: flash-tier host pool 4096 -> 16384 (U-29) and the
        # new OPTIONAL retention channel authors 0 fleet-wide — dated re-pin
        # of this ruled DATA, the identity law below unchanged]
        "models.<ID>.prefix-cache-mib": "16384",
        "models.<ID>.prefix-cache-ttl": "0",
        "models.<ID>.tp": "2",
        "models.<ID>.tp-wire": "wht6",
        "server.host": "::",
        "server.port": "8000",
    },
    R.Q27_APP_NAME: {
        "models.<ID>.kv-cache-dtype": "i8",
        "models.<ID>.max-model-len": "262144",
        "models.<ID>.max-num-seqs": "8",
        # [2026-12-03, D26: tier HELD at 4096 — the band ledger rules the flash
        # lanes up, not this one — TTL 0 joins. [2026-12-03 D27: the trio flip
        # D26 pre-authorized is FUNDED — this byte moves 4096 -> 16384 inside
        # the ruled 40Gi band, owner ruling DECISIONS D27]]
        # [2026-12-08 cf-161 D40, dated — the SECOND ruled re-pin of this pin:
        # the owner's pack swap moves the q27 LANE's --model to the iq8r-v4 file
        # (29,618,270,208 B). The two TP2 siblings below keep the dflash path by
        # the same ruling (a trio move is one later wave), which is why their
        # model leaves are NOT touched — one lane's pack, not the family's.]
        # [2026-12-08 cf-161 D43, dated — the THIRD ruled re-pin: the same owner
        # route drops this lane to the v4 ladder's i4r rung at its large depth
        # (18,700,496,896 B), the siblings' leaves untouched again.]
        "models.<ID>.model": "/models/radiance/qwen3.8-27b-iq4r-l-v4.rad",
        "models.<ID>.prefix-cache-mib": "16384",
        "models.<ID>.prefix-cache-ttl": "0",
        "models.<ID>.tp": "1",
        "server.host": "::",
        "server.port": "8000",
    },
    R.FLASH_TP1_APP_NAME: {
        "memory.gpu-headroom-mib": "96",
        "models.<ID>.checkpoint-interval": "4096",
        "models.<ID>.host-pool-mib": "43000",
        "models.<ID>.kv-cache-dtype": "i8",
        "models.<ID>.kv-resident": "32768",
        # [2026-12-13 owner ruling D-P41, dated — ruled re-pin BY RULING: the lane's
        # SERVE face moves to 524288 and authors RADIANCE_ROPE_SCALING yarn:2 (the
        # fleet's SECOND rope byte — the rope leaf joins this pin beside the ctx digit;
        # the 262144/no-rope shape above is the pre-D-P41 era record at the other rows).
        # Designed-red naming cf-205 C12 until the reconfig bytes land.]
        "models.<ID>.max-model-len": "524288",
        "models.<ID>.rope-scaling": "yarn:" + "2",
        "models.<ID>.max-num-batched-tokens": "4096",
        "models.<ID>.max-num-seqs": "8",
        "models.<ID>.model": "/models/radiance/qwen3.8-next-flash-iqr-v4.rad",
        "models.<ID>.ngram-placement": "disk",
        "models.<ID>.num-speculative-tokens": "3",
        "models.<ID>.placement": "expert_tiered",
        # [2026-12-03, D26: TTL 0 joins; mib stays ABSENT — this lane's law]
        "models.<ID>.prefix-cache-ttl": "0",
        "models.<ID>.tp": "1",
        "server.host": "::",
        "server.port": "8000",
    },
    R.Q27_TP2_APP_NAME: {
        "models.<ID>.kv-cache-dtype": "i8",
        "models.<ID>.max-model-len": "262144",
        "models.<ID>.max-num-seqs": "8",
        "models.<ID>.model": "/models/radiance/qwen3.8-27b-iq8r-dflash.rad",
        # [2026-12-03, D26: tier HELD at 4096 — band ledger — TTL 0 joins.
        # [2026-12-03 D27: trio flip funded — 4096 -> 16384, DECISIONS D27]]
        "models.<ID>.prefix-cache-mib": "16384",
        "models.<ID>.prefix-cache-ttl": "0",
        "models.<ID>.tp": "2",
        "models.<ID>.tp-wire": "wht6",
        "server.host": "::",
        "server.port": "8000",
    },
    R.Q27_I4R_APP_NAME: {
        "models.<ID>.kv-cache-dtype": "i4r",
        "models.<ID>.max-model-len": "262144",
        "models.<ID>.max-num-seqs": "8",
        "models.<ID>.model": "/models/radiance/qwen3.8-27b-iq8r-dflash.rad",
        # [2026-12-03, D26: tier HELD at 4096 — band ledger — TTL 0 joins.
        # [2026-12-03 D27: trio flip funded — 4096 -> 16384, DECISIONS D27]]
        "models.<ID>.prefix-cache-mib": "16384",
        "models.<ID>.prefix-cache-ttl": "0",
        "models.<ID>.tp": "2",
        "models.<ID>.tp-wire": "wht6",
        "server.host": "::",
        "server.port": "8000",
    },
}

ROPE_PLANT = "yarn:" + "2"          # the C04 lane's ruled value, planted (assembled idiom)
ROPE_SENTINEL = "yarn:" + "3"       # ruled by NO lane — the sourcing tooth


# --- AC1: absence + byte identity over the shipped five -----------------------


@pytest.mark.parametrize("lane", SHIPPED_LANES)
def test_c01_shipped_lane_composes_without_rope_and_its_leaves_are_pinned(lane):
    """No shipped lane authors the rope env, so the key is absent AND the
    whole folded leaf set equals the pin — the byte-identity law the C03 AC7
    re-assertion inherits, re-pinned once BY RULING (D26, dated above).
    [2026-12-13 owner ruling D-P41, dated: the ABSENCE direction is now read from
    the lane's authored env (the receipt-gate witness law — direction from data,
    never a site list): radiance-flash-tp1 authors yarn:2 from the C12 wave and
    its leaf pin carries the rope byte; every still-unauthored lane keeps the
    absence assert unchanged.]"""
    leaves = R.config_leaf_paths(R.lane_rendered_config(lane)["cfg"])
    if ROPE_ENV in R.lane_authored_env_names(lane):
        assert leaves.get("models.<ID>.rope-scaling") == ROPE_PLANT, (
            f"D-P41: {lane} authors the rope env but the config carries "
            f"{leaves.get('models.<ID>.rope-scaling')!r} — the authored byte must render quoted-verbatim"
        )
    else:
        assert "models.<ID>.rope-scaling" not in leaves, (
            f"C01 AC1: {lane} composes rope-scaling without authoring the env — a shipped "
            "rotary default is exactly the hidden FORM value this channel replaces"
        )
    assert leaves == PRE_CHUNK_LEAVES[lane], (
        f"C01 AC1: {lane} leaf set drifted from the pre-chunk pin — "
        f"added {sorted(set(leaves) - set(PRE_CHUNK_LEAVES[lane]))}, "
        f"dropped {sorted(set(PRE_CHUNK_LEAVES[lane]) - set(leaves))}, "
        f"moved {sorted(p for p in set(leaves) & set(PRE_CHUNK_LEAVES[lane]) if leaves[p] != PRE_CHUNK_LEAVES[lane][p])}"
        " [cf-205 C12 era, dated: radiance-flash-tp1's pin carries the D-P41 reconfig (524288 + "
        "the yarn:2 rope leaf) — designed-red naming C12 until the env bytes land]"
    )


def test_c01_rope_is_an_absent_flag_rule_not_a_leaf_path():
    """AC1/AC2's absence law, asserted on the rendered document rather than a
    word grep: NO landed lane's rendered config carries a rope-scaling leaf
    at all, except a lane whose own values subtree authors the rope env
    (the C03-capture today: none — all six lanes then, the fresh radiance-i4r
    included, are the SHIPPED proof C03 owes; from C04 the sole authoring lane
    is radiance-flash-tp2 and it is legitimately exempt [2026-12-05 D35:
    seven lanes now — six no-rope plus the depth lane's ruled rope, the count
    law unchanged])). A chart that
    hardcoded an empty leaf, or a FORM that shipped a rotary default to
    everyone, lands here — the companion plant legs prove the channel DOES
    render when a lane authors a value."""
    for lane in R.ALL_LANE_NAMES:
        try:
            # [2026-12-08 cf-161 D40, dated: authorship is the PARSED env, not a
            # block-text substring — the eighth lane names RADIANCE_ROPE_SCALING
            # in its ABSENCES paragraph, and a text read would have exempted it
            # from this very check (a fail-open the eighth lane's prose creates).
            # The exemption law is unchanged: only a lane that AUTHORS the env may
            # carry the leaf.]
            if ROPE_ENV in R.lane_authored_env_names(lane):
                continue
        except AssertionError:
            pass  # no values block on disk: the render below cannot carry the leaf either
        res = R.profile_config_check(lane, R.lane_rendered_config(lane))
        rope_leaf = "rope-scaling"
        assert rope_leaf not in res["leaves"] or not res["leaves"][rope_leaf], (
            f"C01 AC1 / C03 AC2: {lane} carries a rope-scaling leaf — absent means NOWHERE (D49)"
        )


# --- AC2: the compose channel, both directions --------------------------------


def test_c01_planted_rope_env_composes_quoted_inside_the_models_entry():
    """Plant the ruled shape through the env channel: the key lands inside
    the lane's own models entry (never server:/memory:), renders as a
    STRING, and the document parses. Red until C01's arm exists — a compose
    that ignores an unknown env proves the channel was never built."""
    rendered = R.lane_rendered_config(R.FLASH_TP1_APP_NAME, env_over={ROPE_ENV: ROPE_PLANT})
    leaves = R.config_leaf_paths(rendered["cfg"])
    path = "models.<ID>.rope-scaling"
    assert leaves.get(path) == ROPE_PLANT, (
        f"C01 AC2: planted {ROPE_ENV}={ROPE_PLANT} but the config carries "
        f"{leaves.get(path)!r} at {path} (all leaves: {sorted(leaves)}) — the value must "
        "render inside the models entry, quoted"
    )
    assert all(not p.startswith(("server.rope", "memory.rope")) for p in leaves), \
        f"C01 AC2: rope escaped the models entry: {sorted(p for p in leaves if 'rope' in p)}"
    # The quoting byte itself (D2(c)): the rendered config text must carry the
    # QUOTED line; every rope line in the composed file is quoted, never bare.
    raw = rendered["raw"]
    assert f'rope-scaling: "{ROPE_PLANT}"' in raw, (
        f"C01 AC2/D2(c): the composed config has no quoted rope line — raw:\n{raw}"
    )
    import re as _re
    bare = [ln for ln in raw.splitlines()
            if _re.search(r"rope-scaling:\s+[^\"']\S", ln)]
    assert not bare, f"C01 AC2/D2(c): unquoted rope line(s) in the composed config: {bare}"


def test_c01_quoting_is_what_makes_the_rope_value_class_parse():
    """D2(c)'s parser probe, stated where it is TRUE: an unquoted rope value
    of the colon-bearing class with a space (`yarn: 2` — the upstream-doc
    shape families) is a ScannerError, while the quoted byte parses. (The
    exact ruled value `yarn:2` happens to also parse unquoted in PyYAML —
    a colon not followed by a space is a legal plain scalar — so the law for
    THAT byte is held by the raw-bytes tooth above, not by the parser;
    quoting keeps the whole value class renderable and matches the FORM's
    existing quoting of model/kv-cache-dtype.)"""
    with pytest.raises(yaml.YAMLError):
        yaml.safe_load("rope-scaling: yarn: 2")
    assert yaml.safe_load('rope-scaling: "yarn: 2"') == {"rope-scaling": "yarn: 2"}
    assert yaml.safe_load('rope-scaling: "' + ROPE_PLANT + '"') == {"rope-scaling": ROPE_PLANT}


# --- AC3: sourcing, not defaulting --------------------------------------------


def test_c01_sentinel_rope_renders_verbatim_and_no_fallback_byte_exists():
    """A value ruled by NO lane must render verbatim (sourcing), and the
    FORM must carry no `:-` fallback for the channel and must NOT grow a
    sixth :? required guard (rope is OPTIONAL — a guard would make every
    lane author it, which is the dual-channel move C02's prose guard refuses)."""
    rendered = R.lane_rendered_config(R.FLASH_TP1_APP_NAME, env_over={ROPE_ENV: ROPE_SENTINEL})
    leaves = R.config_leaf_paths(rendered["cfg"])
    assert leaves.get("models.<ID>.rope-scaling") == ROPE_SENTINEL, (
        f"C01 AC3: the sentinel {ROPE_SENTINEL!r} did not render verbatim — the value is "
        f"not sourced from the env (leaf set: {sorted(leaves)})"
    )
    chart = G.chart_values_path().read_text()
    assert f"${{{ROPE_ENV}:-" not in chart, (
        "C01 AC3: the FORM carries a ${RADIANCE_ROPE_SCALING:-...} fallback — an optional "
        "channel with a shipped default re-sizes every unenv-ed lane (the D-16 lesson)"
    )
    # The guards are the ${VAR:?message} shape — a message follows every :?,
    # so the count token is ":?" itself (authoring correction, coord ruling
    # 2026-12-01: the original ":?}" counted zero of a shape the FORM never
    # had; same law, same bite).
    guards = chart.count(":?")
    assert guards == 5, (
        f"C01 AC3: the FORM has {guards} :? required guards, want exactly 5 — rope joins as "
        "the OPTIONAL arm; a sixth guard makes an unauthored lane a boot failure (C01 law)"
    )


# --- AC5: the ban law has a shipped tooth before C04 needs it -----------------


def test_c01_rope_pair_bans_generate_and_the_form_is_clean_of_them():
    """The authority is data_pair_bans(all_ruled_profiles()) — the rope pair
    joins automatically the moment a ruled profile carries --rope-scaling
    (C04's long_ctx_profile does). In C01 the tooth is synthetic: build the
    ban list from a rope-bearing profile and assert (a) the pair IS banned
    and (b) the shipped FORM bytes carry neither shape, and (c) no lane
    identity literal lives in the FORM."""
    synthetic = dict(R.FULL_PROFILE)
    synthetic["--rope-scaling"] = ROPE_PLANT
    bans = R.data_pair_bans((synthetic,))
    assert f"rope-scaling: {ROPE_PLANT}" in bans and f'rope-scaling: "{ROPE_PLANT}"' in bans, \
        "the ban generator does not produce the rope pair shapes — AC5's authority moved"
    chart = G.chart_values_path().read_text()
    for banned in (f"rope-scaling: {ROPE_PLANT}", f'rope-scaling: "{ROPE_PLANT}"',
                   f"rope-scaling: '{ROPE_PLANT}'"):
        assert banned not in chart, f"C01 AC5: the shipped FORM carries the banned pair {banned!r}"
    for literal in R.LANE_IDENTITY_LITERALS:
        assert literal not in chart, (
            f"C01 AC5: lane identity literal {literal!r} in the chart FORM — the generic shell "
            "renders identity only from env"
        )


# --- AC4: the seqs digit laws never eat the rope line -------------------------


def test_c01_seqs_reader_ignores_rope_shapes():
    """chart_seqs_fallback still reads the fallback 8 from the live FORM, and
    no seqs reader (argv/YAML, literal/expansion) matches any rope line
    shape — the 'yarn:2' digit must never be misread as a seqs digit."""
    chart = G.chart_values_path().read_text()
    assert G.chart_seqs_fallback(chart) == (8, None), (
        "the live FORM's seqs fallback is not the single 8 the gate bars are built from"
    )
    rope_shapes = [
        f'    rope-scaling: "{ROPE_PLANT}"',
        f"    rope-scaling: ${{{ROPE_ENV}}}",
        f'    rope-scaling: "${{{ROPE_ENV}}}"',
        f"  - rope-scaling={ROPE_PLANT}",
    ]
    for shape in rope_shapes:
        for rx in (G._SEQS_EXPANSION_RE, G._SEQS_LITERAL_RE,
                   G._SEQS_YAML_EXPANSION_RE, G._SEQS_YAML_LITERAL_RE):
            assert not rx.search(shape), (
                f"C01 AC4: seqs reader {rx.pattern!r} matched the rope shape {shape!r} — "
                "a digit eaten from the rotary value would move a lane's bar"
            )


# --- AC7: the per-row catalog ctx law over the radiance families --------------


_CAT_CTX_BASE = 262144  # the owner's catalog figure for every radiance family
#                       row (b3d7fada8, protected by D27); the admitted
#                       divergences are the long-context trio's per-lane figure
#                       and — since D40 — the eighth lane's native 1M window.
#                       The D55 ninth lane (q435 TP2) is NOT a divergence: the
#                       family figure covers it — but it needs its OWN arm below,
#                       spelled BEFORE the q435 arm, because its row prefix
#                       CONTAINS q435's (qwen4-35b-radiance-tp2 starts with
#                       qwen4-35b-radiance) and a prefix walk that tests the
#                       shorter key first misreads the tp2 trio as the 1M lane
#                       (the red this arm closes: three drift rows at 262144).


def _expected_catalog_ctx(row_key: str) -> int:
    """Per-lane ctx authority for the catalog rows: every radiance family row
    is the base figure EXCEPT the long-context trio (524288 once C04 lands
    it), the q435 trio (1048576 once D40 lands it), and — since cf-255 — the
    Swift PAIR's two trios (1048576 on BOTH, the owner's 1M-on-both ruling;
    the Swift TP2 DIVERGES from the q435-tp2 family-figure posture) — the ctx
    divergences the rulings admit. Derived from constants, never a site-list.
    The q435-tp2 trio resolves through its OWN family-figure arm, placed FIRST
    of the qwen4 pair for the prefix-containment reason spelled above; the
    Swift -tp2 arm likewise precedes its TP1 sibling."""
    if row_key.startswith(R.LONGCTX_SERVED_ID):
        return R.LONGCTX_CTX
    # [2026-12-10 cf-161 D55 owner ruling, dated: the ninth lane's trio at the
    # FAMILY figure 262144 — the pair geometry (two R9700s) is what prices the
    # window under the model's trained 1M, so the same model legitimately reads
    # 1048576 on the TP1 sibling and 262144 here; neither figure is drift.]
    # [2026-12-13 owner rulings D-P39/D-P43, dated: the SERVE face moved to the
    # native 1M but the RAW TRIO STAYS at the family figure (D-P43 closed law —
    # the client-facing ladder is a separate surface), so this arm reads the
    # CATALOG constant, not the serve ctx. The flash-TP1 trio likewise stays on
    # the base figure below while its serve face reads 524288 (D-P41/D-P43).]
    if row_key.startswith(R.Q435_TP2_SERVED_ID):
        return R.Q435_TP2_CATALOG_CTX
    # [2026-12-08 cf-161 D40, dated: the eighth lane's family prefix is
    # qwen4-35b-radiance — the Qwen4 model family at its native 1M window, the
    # second ctx divergence the owner ruled. The 1048576 figure is 7 digits, so
    # the 6-digit _PROSE_CTX_RE census never reads it; only this per-row arm and
    # the leaf arms do.]
    if row_key.startswith(R.Q435_SERVED_ID):
        return R.Q435_CTX
    # [2026-12-12 cf-255 owner batched-round answers, dated: the Swift PAIR's two
    # trios at the owner's 1M-on-both window — BOTH members read 1048576 (the TP2
    # DIVERGES from the q435-tp2 family-figure posture above; here both legs of the
    # pair are ctx divergences). swift-qwen4-35b-radiance-tp2 CONTAINS the
    # swift-qwen4-35b-radiance-tp1 prefix, so the -tp2 arm is spelled FIRST (the q435
    # prefix-containment pattern above) — both arms return the same 1048576 here,
    # but the order keeps the arm correct if the pair's windows ever diverge.]
    if row_key.startswith(R.SWIFT_TP2_SERVED_ID):
        return R.SWIFT_TP2_CTX
    if row_key.startswith(R.SWIFT_SERVED_ID):
        return R.SWIFT_CTX
    return _CAT_CTX_BASE


def test_c01_radiance_catalog_rows_carry_the_ruled_per_row_ctx():
    rows = R.catalog_rows()
    # [AD-437 C13 re-pin: the slashed compound owner-floor row
    # (radiance-long-context/…, C11 verbatim ingest per DECISIONS REWORK) is a
    # pick-surface entry with no trio lane and no limit block — the per-row ctx
    # law grades trio rows by shape, so the compound form is excluded, not
    # excused by a growing list.]
    # AD-437 C20 (dated): trio keys are radiance-free served ids now, so the
    # family is keyed by the surviving trio served ids, not the word.
    trio_ids = {R.FLASH_TP1_SERVED_ID, R.LONGCTX_SERVED_ID,
                R.SWIFT_SERVED_ID, R.SWIFT_TP2_SERVED_ID}
    fam = {k: v for k, v in rows.items()
           if k.split("-urgent")[0].split("-low")[0] in trio_ids and "/" not in k}
    assert fam, "no radiance rows in the catalog — the reader is broken"
    drift = {k: (v.get("limit") or {}).get("context")
             for k, v in fam.items()
             if (v.get("limit") or {}).get("context") != _expected_catalog_ctx(k)}
    assert not drift, (
        f"C01 AC7: radiance rows with a ctx other than their lane's ruling: {drift} — "
        "a per-row ctx move is a ruling, not a side effect (D27 protects the five landed trios)"
    )


def test_c01_planted_per_row_ctx_change_reddens():
    """The teeth M9 demands, run on a synthetic copy: changing one shipped
    row's ctx against its authority must produce a drift entry (a check that
    cannot refuse a change is an inventory print)."""
    rows = dict(R.catalog_rows())
    trio_ids = {R.FLASH_TP1_SERVED_ID, R.LONGCTX_SERVED_ID,
                R.SWIFT_SERVED_ID, R.SWIFT_TP2_SERVED_ID}
    victim = next(k for k in sorted(rows)
                  if k.split("-urgent")[0].split("-low")[0] in trio_ids)
    rows[victim] = {**rows[victim], "limit": {**(rows[victim].get("limit") or {}),
                                              "context": _expected_catalog_ctx(victim) + 1}}
    drift = {k for k, v in rows.items()
             if k.split("-urgent")[0].split("-low")[0] in trio_ids
             and (v.get("limit") or {}).get("context") != _expected_catalog_ctx(k)}
    assert victim in drift, "a planted +1 ctx on a shipped radiance row passed the per-row check"
