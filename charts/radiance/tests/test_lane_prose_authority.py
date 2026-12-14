"""cf-161 C02 — the lane-header prose guard (chunks/C02.md).

SCOPE (C02 AC6, stated so nobody mistakes this for whole-file prose coverage):
lane-HEADER claims only — the contiguous comment block above each lane's
top-level key plus its in-block header paragraphs. The duplicated Q9/co-boot
tables elsewhere in the file stay under the enumerate-by-content rule and are
NOT bound here.

The law: prose that states an authority-checkable fact must agree with the
AUTHORITY for it — LANE_POOL_CLAIM, LANE_KV_AUTHORED, lane_context() (C01's
per-lane context authority) and the catalog's body.priority triple for the
lane's trio read from .opencode/opencode.jsonc. Silence cannot green a lane
(D49): every lane must carry at least one checkable claim, and a lane with no
catalog trio may not state rungs at all — prose may not claim a rung the rows
do not carry, in either direction. That is what binds the amended ladder as
ruled (five strict trios + the two named no-cheap-queue trios, D11 + D18) to
the rows rather than to a reviewer's memory.

No second authority and no second literal (C02 AC4): every expectation here
resolves through the authority maps or the catalog file, and the plant
fixtures compose their stale values FROM the authorities (another lane's pool,
a foreign dtype word, authority ctx + 1, a planted triple). The guarded
tokens therefore appear NOWHERE in this source — an assertion below holds
that, so a future edit cannot smuggle an expected value in as a literal.

Pair prose (the house law the reader enforces mechanically): a header
sentence may state a SIBLING's values only when it names the sibling lane;
claims in a sentence naming no other lane bind to the lane whose header they
sit in. That is the difference between the q27 pair note (green: it names its
sibling) and a drifted number (red: it is stated as this lane's own).
"""

from __future__ import annotations

import re
from pathlib import Path

import radiance_testlib as R

# ---------------------------------------------------------------------------
# Pure checkers: the legs run them over the live tree, the teeth run them
# over temp-copy texts and synthetic ones (one body, both directions — a
# guard and its teeth must not drift apart). Each returns diagnostics.
# ---------------------------------------------------------------------------


def _check_lane(lane: str, values_text: str) -> list[str]:
    diags: list[str] = []
    claims = R.lane_prose_claims(lane, values_text)
    own = claims["own"]

    if not claims["sentences"]:
        diags.append(
            f"{lane}: header carries ZERO authority-checkable claims "
            f"(covered lanes: {R.ALL_LANE_NAMES}) — silence cannot green a lane (D49, C02 AC1/a)"
        )
        return diags

    want_pool = R.LANE_POOL_CLAIM[lane]
    for token in sorted(own["pool"]):
        if token != want_pool:
            diags.append(
                f"{lane}: prose says {token}, LANE_POOL_CLAIM says {want_pool} (C02 AC2/b)"
            )

    want_kv = R.LANE_KV_AUTHORED[lane]
    for word in sorted(own["kv"]):
        if word != want_kv:
            diags.append(
                f"{lane}: prose kv claim {word}, LANE_KV_AUTHORED says {want_kv} (C02 AC2/c)"
            )

    if own["ctx"]:
        lane_context = getattr(R, "lane_context", None)
        if lane_context is None:
            diags.append(
                f"{lane}: prose states context figures {sorted(own['ctx'])} but the per-lane "
                "context authority radiance_testlib.lane_context() has not landed (C01) — the "
                "claim is unbound, which is the drift class this guard exists to catch"
            )
        else:
            want_ctx = lane_context(lane)
            for fig in sorted(own["ctx"]):
                if fig != want_ctx:
                    diags.append(
                        f"{lane}: prose context figure {fig}, lane_context() says {want_ctx} (C02 AC2/d)"
                    )

    diags += _check_rungs(lane, own["rungs"])

    # Shared (sibling-named) sentences: every claim must belong to SOME lane
    # the sentence names — this lane included. A value belonging to no named
    # lane is a drifted figure riding pair prose.
    for s in claims["shared"]:
        named = {lane} | s["lanes_named"]
        ok_pool = {R.LANE_POOL_CLAIM[l] for l in named}
        ok_kv = {R.LANE_KV_AUTHORED[l] for l in named}
        for token in sorted(s["pool"] - ok_pool):
            diags.append(
                f"{lane}: pair sentence claims pool {token}, which belongs to no lane the "
                f"sentence names ({sorted(s['lanes_named'])} + this lane) (C02 AC2/b)"
            )
        for word in sorted(s["kv"] - ok_kv):
            diags.append(
                f"{lane}: pair sentence claims kv {word}, which belongs to no lane the "
                f"sentence names ({sorted(s['lanes_named'])} + this lane) (C02 AC2/c)"
            )
    return diags


def _check_rungs(lane: str, rungs: list[tuple[int, int, int]]) -> list[str]:
    """The C02 AC5 rung law in either direction: stated rungs must equal the
    catalog trio, and an unrouted lane (no trio) may not state rungs at all."""
    if not rungs:
        return []
    trio = R.lane_catalog_trio(lane)
    served = R._LANE_SERVED_IDS[lane]
    if trio is None:
        return [
            f"{lane}: prose states rungs {rungs} but the catalog carries NO trio for "
            f"{served!r} — an unrouted lane may not claim rungs (C02 AC5/e)"
        ]
    return [
        f"{lane}: prose rung triple {triple}, the catalog rows {served} carry {trio} (C02 AC5/e)"
        for triple in rungs if triple != trio
    ]


# ---------------------------------------------------------------------------
# Plant fixtures ONLY below this line (C02 AC4): stale values are composed
# FROM the authorities, never spelled as literals.
# ---------------------------------------------------------------------------

_UNUSED_POOL_TOKEN = "amd.com/gpu-" + "zz-unlisted"  # a pool no lane claims


def _plant_sentence(lane: str, sentence: str, values_text: str) -> str:
    """Insert a comment line directly above the lane's key (the reader's
    header-above region) in a TEMP copy — the tree is never touched."""
    lines = values_text.splitlines(keepends=True)
    key = re.compile(r"^" + re.escape(lane) + r":")
    idx = next(i for i, ln in enumerate(lines) if key.match(ln))
    lines.insert(idx, "# " + sentence + "\n")
    return "".join(lines)


def _stale_kv_word(lane: str) -> str:
    own = R.LANE_KV_AUTHORED[lane]
    return next(d for d in R.KV_DTYPES_ACCEPTED if d != own and d != "fp8")


def _opposite_pool_lane(lane: str) -> str:
    return next(l for l in R.ALL_LANE_NAMES if R.LANE_POOL_CLAIM[l] != R.LANE_POOL_CLAIM[lane])


# --- legs over the live tree -------------------------------------------------


def test_lane_headers_agree_with_their_authorities():
    """C02 AC1/(a)-(e) over the live tree: iteration is over
    radiance_testlib.ALL_LANE_NAMES, so both new lanes join the guard the
    moment their spec lands — no C02 edit is needed when a lane arrives (AC3).
    Today's expected reds are C02-dev's worklist, enumerated by content in
    the diagnostic (a header with no checkable claim, or a claim that
    disagrees with its authority, is the site to fix comment-only)."""
    diags: list[str] = []
    for lane in R.ALL_LANE_NAMES:
        diags += _check_lane(lane, R.SERVICE_VALUES.read_text())
    assert not diags, ("lane-header prose disagrees with its authorities:\n  " + "\n  ".join(diags)
                       + "\n  [cf-205 C12 era, dated: radiance-q435-tp2's header still claims the D55 "
                         "family figure while lane_context() now serves the native 1M (D-P39) — "
                         "designed-red naming C12 until the dated supersession rider lands; the "
                         "rider must state the native (seven-digit) figure and keep the superseded "
                         "six-digit number out of ctx/window sentences, or the claim reader "
                         "regenerates the red]")


def test_guard_covers_every_registered_lane():
    """AC3: the covered set is the live registry — every lane in
    ALL_LANE_NAMES is walked (this list is what a failure message prints, so
    a lane silently missing from the guard cannot hide)."""
    covered = set(R.ALL_LANE_NAMES)
    assert covered == set(R.LANE_POOL_CLAIM) == set(R.LANE_KV_AUTHORED), (
        f"the guard iterates {sorted(covered)} but the authority maps cover "
        f"{sorted(R.LANE_POOL_CLAIM)} / {sorted(R.LANE_KV_AUTHORED)}"
    )


def test_no_second_literal_in_this_file():
    """C02 AC4: the guarded tokens appear nowhere in this source — plants
    compose stale values from the authorities, expected values resolve through
    the authority maps and the catalog."""
    src = Path(__file__).read_text()
    # assembled (the FP8V4_TOKEN house idiom) so the guard's own source does
    # not contain the tokens it forbids:
    guarded = tuple("".join(parts) for parts in (("w79", "00"), ("r97", "00"), ("i", "4", "r"), ("2621", "44")))
    offenders = [tok for tok in guarded if tok in src]
    assert not offenders, (
        f"unguarded literal(s) {offenders} in this file — compose values FROM the "
        "authorities instead (AC4)"
    )


# --- teeth: plants on temp copies and synthetic texts (never the tree) -------


def test_planted_stale_pool_claim_reddens_naming_the_lane():
    base = R.SERVICE_VALUES.read_text()
    lane = "radiance-flash-tp1"
    stale = R.LANE_POOL_CLAIM[_opposite_pool_lane(lane)]
    text = _plant_sentence(lane, f"what binds this lane today is the {stale} claim", base)
    assert stale in R.lane_prose_claims(lane, text)["own"]["pool"], \
        "the plant never became a claim — the reader extracted nothing and the guard is vacuous"
    diags = _check_lane(lane, text)
    assert any(lane in d and stale in d and R.LANE_POOL_CLAIM[lane] in d for d in diags), \
        f"planted stale pool claim passed, or did not name both sides: {diags}"


def test_planted_stale_kv_claim_reddens_naming_the_lane():
    base = R.SERVICE_VALUES.read_text()
    lane = "radiance-flash-tp1"
    stale = _stale_kv_word(lane)
    text = _plant_sentence(lane, f"this lane authors the kv cache dtype {stale} for its sessions", base)
    assert stale in R.lane_prose_claims(lane, text)["own"]["kv"], \
        "the planted kv word never registered as a claim — vacuous reader"
    diags = _check_lane(lane, text)
    assert any(lane in d and stale in d and R.LANE_KV_AUTHORED[lane] in d for d in diags), \
        f"planted stale kv claim passed: {diags}"


def test_planted_stale_context_figure_reddens_naming_the_lane():
    base = R.SERVICE_VALUES.read_text()
    lane = "radiance-flash-tp1"
    stale = (R.lane_context(lane) if hasattr(R, "lane_context") else 2 ** 18) + 1
    text = _plant_sentence(lane, f"the served context window here is {stale} tokens", base)
    assert stale in R.lane_prose_claims(lane, text)["own"]["ctx"], \
        "the planted context figure never registered as a claim — vacuous reader"
    diags = _check_lane(lane, text)
    assert any(lane in d and str(stale) in d for d in diags), \
        f"planted stale context figure passed: {diags}"


def test_planted_stale_rung_triple_reddens_naming_the_lane_and_the_row():
    base = R.SERVICE_VALUES.read_text()
    lane = "radiance"
    real = R.lane_catalog_trio(lane)
    assert real is not None, "fn's catalog trio unreadable — the rung teeth cannot plant"
    stale = (real[0] + 1, real[1] + 1, real[2] + 1)
    text = _plant_sentence(lane, f"the rungs for this family are {stale[0]} / {stale[1]} / {stale[2]}", base)
    assert stale in R.lane_prose_claims(lane, text)["own"]["rungs"], \
        "the planted triple never registered as a rung claim — vacuous reader"
    diags = _check_lane(lane, text)
    assert any(lane in d and str(stale) in d and str(real) in d for d in diags), \
        f"planted stale rung triple passed, or did not name the disagreeing row: {diags}"


def test_rung_claim_on_an_unrouted_lane_reddens_naming_the_missing_trio():
    """Either direction of the C02 AC5 law, through the REAL checker: today
    C03's lane is the unrouted one (constant exists, no values block yet, no
    rows yet — the synthetic temp text is exactly the shape C03-dev's first
    commit lands). After C04 the same plant reads as a TRIPLE MISMATCH (9/9/9
    is no lane's ruling), so this tooth holds across both eras. If C03's real
    header states rungs before the rows land, the live guard catches it with
    the same diagnostic — no edit needed here."""
    text = (f"# the rungs for this lane are 9 / 9 / 9 — see the ladder\n"
            f"{R.I4R_APP_NAME}:\n")
    claims = R.lane_prose_claims(R.I4R_APP_NAME, text)
    assert claims["own"]["rungs"], "the planted triple never registered — vacuous reader"
    diags = _check_rungs(R.I4R_APP_NAME, claims["own"]["rungs"])
    assert diags and R.I4R_APP_NAME in diags[0], \
        f"an unrouted lane's rung claim passed: {diags}"


def test_lane_with_zero_claims_reddens():
    """(a)'s teeth: a header that extracts nothing is a refusal — guards
    against a reader that never contradicts because it never claims."""
    text = f"# this lane exists for vibes and history\n{R.FLASH_TP1_APP_NAME}:\n"
    claims = R.lane_prose_claims(R.FLASH_TP1_APP_NAME, text)
    assert claims["sentences"] == [], \
        f"a vibes sentence became a checkable claim — the extractor over-claims: {claims['sentences']}"
    diags = _check_lane(R.FLASH_TP1_APP_NAME, text)
    assert diags and "ZERO" in diags[0] and R.FLASH_TP1_APP_NAME in diags[0], \
        f"a silent header must redden naming the lane: {diags}"


def test_non_vacuity_synthetic_lane_claiming_an_unlisted_pool_reddens():
    """C02 Tests: run the leg body against a synthetic header claiming a pool
    no lane uses — the guard must go RED, proving extraction feeds
    adjudication (a reader that extracts nothing never contradicts)."""
    base = R.SERVICE_VALUES.read_text()
    lane = "radiance-q27-tp2"
    text = _plant_sentence(lane, f"what binds this lane today is the {_UNUSED_POOL_TOKEN} claim", base)
    diags = _check_lane(lane, text)
    assert any(lane in d and _UNUSED_POOL_TOKEN in d for d in diags), \
        f"synthetic unlisted pool claim passed the guard: {diags}"


def test_c04_lane_block_windows_partition_the_file():
    """The block/header BOUNDARY law (cf-161 C04 bleed ruling): every lane's
    block window ends exactly where the NEXT top-level key's header begins —
    the excluded tail is header material only. The era before the fix let a
    lane's block swallow its neighbour's whole header comment, so a token
    ban read across lanes (the ban on rotary tokens in the KV-sibling
    header was the stopgap; this leg is the permanent teeth, load-bearing
    for the next EOF lane and the reason the ban can stay a guard instead
    of a crutch)."""
    lines = R._values_lines()
    own_key = re.compile(r"^[^\s#]")
    for lane in R.ALL_LANE_NAMES:
        start, end = R.lane_block_bounds(lane)
        assert lines[start] == f"{lane}:", f"{lane}: window does not start at its own key line"
        nxt = next((i for i in range(start + 1, len(lines)) if own_key.match(lines[i])), len(lines))
        assert start < end <= nxt, f"{lane}: empty or overreaching block window"
        for i in range(end, nxt):
            ln = lines[i]
            assert ln.strip() == "" or ln.lstrip().startswith("#"), (
                f"{lane}: block window stopped before its own DATA line {ln!r} — the reader "
                "may exclude header material, never lane content"
            )
    # Cross-lane bleed refusal: no lane's block ever contains a neighbour's
    # header (claim surface), and the rope env token sits ONLY on the lane
    # that authors it.
    for a in R.ALL_LANE_NAMES:
        for b in R.ALL_LANE_NAMES:
            if a == b:
                continue
            assert R.lane_header_text(b).strip() not in R.lane_block_text(a), (
                f"bleed: {b}'s header claims appear inside {a}'s block window"
            )
    rope = R.ENV_PREFIX + "ROPE_SCALING"
    # [2026-12-08 cf-161 D40, dated — the check moves from "the token string
    # appears anywhere in the block" to "the block AUTHORS a RADIANCE_ROPE_SCALING
    # env line". The eighth lane (radiance-q435) carries the rope channel in its
    # ABSENCES paragraph (an absence law: "no RADIANCE_ROPE_SCALING ... the model
    # is trained at the window below"), which a bare substring scan read as
    # authoring — the same class this file's block-boundary law exists to police.
    # The law is unchanged: exactly ONE lane authors the rope env; naming its
    # absence is not authoring. Matching the env-list line is the faithful read.]
    authors = [l for l in R.ALL_LANE_NAMES
               if re.search(r"name:\s*" + re.escape(rope) + r"\b", R.lane_block_text(l))]
    # [2026-12-13 owner ruling D-P41 (cf-205 C12), dated — THE AUTHOR SET MOVES TO
    # TWO: radiance-flash-tp1 authors yarn:2 beside its moved LEN (the fleet's
    # second rope byte), joining the depth lane. The bleed law is UNCHANGED: only
    # an authored env LINE counts, naming an absence never does, and the set is
    # exactly the two ruling lanes. DESIGNED-RED naming C12 until the flash-TP1
    # env line lands.]
    assert sorted(authors) == sorted([R.LONGCTX_APP_NAME, R.FLASH_TP1_APP_NAME]), (
        f"the rotary env token is authored on {authors}, want exactly the two ruled authors "
        "(radiance-long-context since D18, radiance-flash-tp1 by D-P41) — the block reader "
        "cannot fake it with neighbour bleed"
    )
