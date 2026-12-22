"""cf-161 C03/C04 — the catalog family legs (chunks' "Catalog legs" bullets).

The radiance family's contract against the live catalog in
.opencode/opencode.jsonc, stated as a STATE MACHINE so every intermediate
commit of the run is green:

  unrouted (today → C03):   15 rows, neither new trio present;
  routed   (C04 onward):    21 rows, BOTH trios present with the ruled rungs
                            and per-trio ctx (the D18 swap: radiance-i4r
                            4/0/0 at 262144, radiance-long-context 3/0/0 at
                            524288 — i4r is the concurrency lane, so it ranks
                            above the depth specialist).

A half-landing (one trio without the other, rows without the peer-flip —
whose own leg lives in test_i4r_acceptance — a rung or ctx off the ruling)
reddens here. The five landed trios are BYTE-PINNED (D27: no live-lane
re-rank, no existing-row limit.context edit); the tie law is checked BOTH
directions against the M9 ACCEPTED_LOW_TIES array so prose, array and rows
cannot drift apart in either direction (C04's five new pairs close the
zero-low set — the pairwise law reddens CI on an omitted pair, so the
equality leg is what tells dev the set is complete BEFORE boot luck does).

Home note: these legs live in the radiance suite because their authorities
are radiance_testlib constants and the radiance catalog reader (D20's frozen
facts included); test_catalog_contract.py keeps its phantom/serving-authority
waves, which already extend to the new lanes automatically through
RESTING_RADIANCE_LANES and the evidence files.
"""

from __future__ import annotations

import re

import radiance_testlib as R

BASE_IDS = {
    "radiance": R.SERVED_ID,
    R.Q27_APP_NAME: R.Q27_SERVED_ID,
    R.FLASH_TP1_APP_NAME: R.FLASH_TP1_SERVED_ID,
    R.Q27_TP2_APP_NAME: R.Q27_TP2_SERVED_ID,
    R.Q27_I4R_APP_NAME: R.Q27_I4R_SERVED_ID,
}

# D27 byte pin: the five landed trios' (urgent, default, low) rungs and ctx —
# the M8 ladder 9/8/7/6/5 with the documented low ties. Any move here is a
# live-lane re-rank, which no chunk of this run may perform.
LANDED_TRIO_RUNGS = {
    R.SERVED_ID: (9, 5, 1),
    R.Q27_SERVED_ID: (8, 4, 0),
    R.FLASH_TP1_SERVED_ID: (7, 3, 2),
    R.Q27_TP2_SERVED_ID: (6, 2, 1),
    R.Q27_I4R_SERVED_ID: (5, 1, 0),
}
LANDED_TRIO_CTX = 262144  # the owner's figure for every landed row (b3d7fada8)

NEW_TRIOS = {
    R.I4R_SERVED_ID: ((R.I4R_CATALOG_PRIOS["urgent"], R.I4R_CATALOG_PRIOS["default"],
                       R.I4R_CATALOG_PRIOS["low"]), R.I4R_CTX),
    R.LONGCTX_SERVED_ID: ((R.LONGCTX_CATALOG_PRIOS["urgent"], R.LONGCTX_CATALOG_PRIOS["default"],
                           R.LONGCTX_CATALOG_PRIOS["low"]), R.LONGCTX_CTX),
    # [2026-12-08 cf-161 D40, dated: the eighth trio — the q435 lane, rungs
    # 2/0/0 (the THIRD named no-cheap-queue lane, ladder option O1) at the
    # native 1M ctx (1048576, the family's SECOND ctx divergence). The routed
    # row count moves 21 -> 24.]
    R.Q435_SERVED_ID: ((R.Q435_CATALOG_PRIOS["urgent"], R.Q435_CATALOG_PRIOS["default"],
                        R.Q435_CATALOG_PRIOS["low"]), R.Q435_CTX),
    # [2026-12-10 cf-161 D55, dated: the ninth trio — the q435 TP2 lane, rungs
    # 2/0/0 mirroring its TP1 sibling by ruling (the FOURTH named no-cheap-queue
    # lane; re-ranking the qwen4 pair is the owner's lever) at the FAMILY ctx
    # figure 262144 (the pair geometry prices the window, not the model). The
    # routed row count moves 24 -> 27.]
    # [2026-12-13 owner rulings D-P39/D-P43, dated: the ctx cell reads the CATALOG
    # family figure constant — the SERVE face moved to the native 1M (D-P39) while
    # D-P43 rules the raw trio UNMOVED; a catalog move would be its own dated era.]
    R.Q435_TP2_SERVED_ID: ((R.Q435_TP2_CATALOG_PRIOS["urgent"], R.Q435_TP2_CATALOG_PRIOS["default"],
                            R.Q435_TP2_CATALOG_PRIOS["low"]), R.Q435_TP2_CATALOG_CTX),
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # trios — the STOCK Swift Qwen4-35B-A3B IQ4R PAIR, rungs 1/0/0 on BOTH ids (the
    # Swift PAIR shares urgent rung 1 by the mirror precedent — one model family, like
    # q435/q435-tp2 sharing rung 2; the urgent ladder 9/8/7/6/5/4/3/2 is exhausted, so
    # rung 1 is the strict next rung; default 0 == low 0 by the dated NAMED no-cheap-
    # queue amendment, the FIFTH named lane). ctx 1048576 on BOTH (the owner's 1M-on-
    # both ruling — the TP2 DIVERGES from the q435-tp2's 262144 family figure and at 1M
    # it is TERMINAL, no context_window_fallbacks hop). The routed row count moves
    # 27 -> 33.]
    R.SWIFT_SERVED_ID: ((R.SWIFT_CATALOG_PRIOS["urgent"], R.SWIFT_CATALOG_PRIOS["default"],
                         R.SWIFT_CATALOG_PRIOS["low"]), R.SWIFT_CTX),
    R.SWIFT_TP2_SERVED_ID: ((R.SWIFT_TP2_CATALOG_PRIOS["urgent"], R.SWIFT_TP2_CATALOG_PRIOS["default"],
                             R.SWIFT_TP2_CATALOG_PRIOS["low"]), R.SWIFT_TP2_CTX),
}


def _family(catalog: dict) -> dict:
    return {k: v for k, v in catalog.items() if "radiance" in k}


def _routed(catalog: dict) -> bool:
    return any(served in catalog for served in NEW_TRIOS)


def _row(catalog: dict, key: str):
    return catalog.get(key)


def _prio(entry: dict) -> int:
    return int(entry["body"]["priority"])


def test_radiance_family_row_count_tracks_the_routed_state():
    """15 today (five trios), 21 from C04 (seven), 24 from D40 (eight), 27 from
    D55 (nine) — and
    NEVER a state where only one of a wave's trios landed (D20: C04 lands SIX rows
    in one commit; the count IS the delta's teeth beside surface.sh's M9 freeze).
    [2026-12-08 cf-161 D40, dated: the q435 trio (three rows) rides the D40 wave,
    so the routed count is 21 + 3 = 24 once its served id is present; the
    flash-pair half-landing guard (i4r/LONGCTX) is UNTOUCHED — q435 is its own
    later wave, not part of the C04 pair-law.]
    [2026-12-10 cf-161 D55, dated: the q435-tp2 trio rides this wave — 24 + 3 = 27
    once its served id is present; it is its own pair-mirror wave, not part of
    the C04 flash-pair guard either.]"""
    rows = R.catalog_rows()
    fam = _family(rows)
    present = {served: all(k in rows for k in (served, served + "-urgent", served + "-low"))
               for served in NEW_TRIOS}
    assert present[R.I4R_SERVED_ID] == present[R.LONGCTX_SERVED_ID], (
        f"half the flash family landed: {present} — C04 lands BOTH trios and the peer flip "
        "in one commit; the frozen delta bars half-moves"
    )
    # The count derives from the trios present: five landed + one trio per routed
    # NEW_TRIOS entry (3 rows each). 15 unrouted, 21 from C04, 24 from D40.
    want = len(BASE_IDS) * 3 + sum(3 for served, ok in present.items() if ok)
    assert len(fam) == want, (
        f"radiance family has {len(fam)} rows, want {want} in the current routed state "
        f"(new-row presence {present}); D20: the family has shipped non-negative rungs only"
    )


def test_landed_five_trios_are_byte_pinned_under_d27():
    """D27 holds through every chunk of this run: the landed rows' modelID,
    limit.context and body.priority triple NEVER move — no re-rank, no ctx
    edit, no variant dropped."""
    rows = R.catalog_rows()
    drift = []
    for served, (urgent, default, low) in LANDED_TRIO_RUNGS.items():
        for key, want in ((served + "-urgent", urgent), (served, default), (served + "-low", low)):
            e = _row(rows, key)
            if e is None:
                drift.append(f"{key}: MISSING")
                continue
            if e.get("modelID") != served:
                drift.append(f"{key}: modelID {e.get('modelID')!r}")
            if (e.get("limit") or {}).get("context") != LANDED_TRIO_CTX:
                drift.append(f"{key}: ctx {(e.get('limit') or {}).get('context')}")
            if _prio(e) != want:
                drift.append(f"{key}: priority {_prio(e)} != {want}")
    assert not drift, f"D27 pin broken (the fifteen landed rows never move): {drift}"


def test_new_trio_rungs_and_per_trio_ctx_match_the_ruling():
    """C04's six rows: rungs 4/0/0 (i4r, ctx 262144) and 3/0/0 (long-context,
    ctx 524288 — the run's ONLY ctx divergence), modelID == the served id.
    Green today (both absent); green from C04; red on any off-ruling shape."""
    rows = R.catalog_rows()
    if not _routed(rows):
        absent = [k for k in rows for served in NEW_TRIOS if k.startswith(served)]
        assert not absent, f"catalog rows for an unlanded lane (the unlanded-lane teeth): {absent}"
        return
    drift = []
    for served, ((urgent, default, low), ctx) in NEW_TRIOS.items():
        for key, want in ((served + "-urgent", urgent), (served, default), (served + "-low", low)):
            e = _row(rows, key)
            if e is None:
                drift.append(f"{key}: MISSING")
                continue
            if e.get("modelID") != served:
                drift.append(f"{key}: modelID {e.get('modelID')!r} != {served!r}")
            if (e.get("limit") or {}).get("context") != ctx:
                drift.append(f"{key}: ctx {(e.get('limit') or {}).get('context')} != {ctx}")
            if _prio(e) != want:
                drift.append(f"{key}: priority {_prio(e)} != {want}")
    assert not drift, f"C04 ruled rows drift (D18 swap: i4r 4/0/0, long-context 3/0/0): {drift}"


def _accepted_low_ties() -> set:
    """The M9 array, read from the surface that enforces it (tests/pipeline-
    models/surface.sh is the authority; reading it here makes the python leg
    an equality, not a re-spelling).
    [2026-12-08 cf-161 D40, dated: the reader drops `//` comment lines before the
    pair scan — a dated rider that spells a bracketed era tag (the house style)
    was itself being read as an empty pair by the bracket walk. Comment lines
    carry no pairs in any era, so skipping them is not a loosening: an omitted
    PAIR still reddens, in this direction and in M9's.]"""
    text = (R.REPO_ROOT / "tests" / "pipeline-models" / "surface.sh").read_text()
    block = re.search(r"const ACCEPTED_LOW_TIES = \[(.*?)\];", text, re.DOTALL)
    assert block, "ACCEPTED_LOW_TIES array not found in tests/pipeline-models/surface.sh"
    body = "\n".join(ln for ln in block.group(1).splitlines() if not ln.strip().startswith("//"))
    return {frozenset(re.findall(r"'([^']+)'", pair))
            for pair in re.findall(r"\[([^\]]+)\]", body)}


def test_tie_set_equals_the_live_low_column_both_directions():
    """Every accepted tie is real and every real tie is accepted — an omitted
    pair reddens the M9 leg in CI, a stale pair reddens HERE (the pair set is
    exactly C(k,2) over the lanes sharing a low rung, no more and no less).
    Today: fn↔q27-tp2 at low 1 and q27↔q27-i4r at low 0. From C04 the four
    zero-low lanes close C(4,2)=6 pairs plus the low-1 pair = SEVEN.
    [2026-12-08 cf-161 D40, dated: five zero-low lanes → C(5,2)=10 + 1 = ELEVEN.
    2026-12-10 cf-161 D55, dated: six zero-low lanes (the q435 TP2 sibling joins
    at the ruled low 0, mirroring its TP1 trio) → C(6,2)=15 + 1 = SIXTEEN — the
    five new pairs are tp2 against every other zero-low lane, derived here and
    enumerated pairwise in surface.sh's ACCEPTED_LOW_TIES.]"""
    rows = R.catalog_rows()
    lows = {}
    for served in list(LANDED_TRIO_RUNGS) + list(NEW_TRIOS):
        if served in rows:
            lows[served] = _prio(rows[served + "-low"])
    live_ties = set()
    ids = sorted(lows)
    for i, a in enumerate(ids):
        for b in ids[i + 1:]:
            if lows[a] == lows[b]:
                live_ties.add(frozenset((a, b)))
    accepted = _accepted_low_ties()
    assert live_ties == accepted, (
        "low-column ties and the M9 ACCEPTED_LOW_TIES array diverged — "
        f"live (unaccepted): {sorted(sorted(t) for t in live_ties - accepted)}, "
        f"accepted (not live): {sorted(sorted(t) for t in accepted - live_ties)}"
    )


def test_default_column_named_zero_law():
    """The no-cheap-queue amendment stays NAMED, never general: default ==
    low happens ONLY on the two lanes D18/D19 name (C03 era the column had
    no zero among the landed five; C04 lands both flash siblings at 0/0 —
    the dated amendment, AC5). A third lane collapsing default into low is
    exactly what M9's planted-non-strict tooth refuses — this leg is its
    python twin. Cross-lane default uniqueness is asserted OUTSIDE the two
    named lanes (AC5: "their 0s are the exception; every other lane's
    default is unique" — the two named rungs may share the floor)."""
    rows = R.catalog_rows()
    named_zero = {R.I4R_SERVED_ID, R.LONGCTX_SERVED_ID, R.Q435_SERVED_ID,
                  R.Q435_TP2_SERVED_ID,
                  # [2026-12-12 cf-255 owner batched-round answers, dated: the Swift
                  # PAIR joins the named no-cheap-queue set with its ruled 1/0/0 (default
                  # == low == 0 by the dated amendment, the FIFTH named lane — the pair
                  # shares urgent rung 1 by the mirror precedent). The law is unchanged:
                  # default collapses into low ONLY on the named lanes; an unnamed collapse
                  # still reddens.]
                  R.SWIFT_SERVED_ID, R.SWIFT_TP2_SERVED_ID}
    # [2026-12-08 cf-161 D40, dated: the named no-cheap-queue set grows to THREE
    # lanes — q435 joins with its ruled 2/0/0 (default == low == 0 by the dated
    # amendment, the third named exception per owner ladder ruling O1, D18/Q1
    # precedent). The law is unchanged: default collapses into low ONLY on the
    # named lanes; an unnamed collapse still reddens.]
    # [2026-12-10 cf-161 D55 owner ruling, dated: FOUR named lanes — the q435 TP2
    # sibling joins with its ruled 2/0/0 MIRROR of the TP1 trio (named by the
    # same amendment's mechanism, not derived from it); the strict comparison
    # stands for the five strict trios.]
    collapse = []
    defaults = {}
    for served in list(LANDED_TRIO_RUNGS) + list(NEW_TRIOS):
        if served not in rows:
            continue
        defaults[served] = _prio(rows[served])
        if _prio(rows[served]) == _prio(rows[served + "-low"]) and served not in named_zero:
            collapse.append(served)
    assert not collapse, (
        f"lanes whose default collapses into low outside the named amendment: {collapse} "
        "(five strict trios + the TWO named no-cheap-queue trios — never a relaxed check)"
    )
    unnamed = {s: v for s, v in defaults.items() if s not in named_zero}
    assert len(set(unnamed.values())) == len(unnamed), (
        f"default column carries a tie outside the named lanes: {unnamed} — every non-amended "
        "trio keeps its own default rung (the two named 0/0 lanes are the exception, never a law)"
    )
