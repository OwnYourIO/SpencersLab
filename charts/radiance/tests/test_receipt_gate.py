"""D8 receipt-gate proof legs — bug-radiance-27b-context-window (2026-11-23;
gate-fix round: the per-lane fit adjudication).

The gate is the anti-drift half of parent-ruling D49 (a gate which can pass
on absence is not a gate). These legs prove the gate's three-state law with
SYNTHETIC prints — the real print is PRINT-PENDING (plan OQ 1-5) and arrives
at the owner's scale act: a complete print passes; a partial one refuses and
NAMES the missing item; a block-detected FAIL/MISMATCH marker refuses with
the block's reason; a missing log file refuses with the missing lane named.
The shape independence is the point: the gate does not parse print prose, it
requires the OK marker with embedded evidence, so the first owner run
calibrates the block's greps without the gate's law moving.

The gate-fix round (the final-review defect): the pre-fix gate certified
item 3 by the PRESENCE of the pool-backs line and parsed the M figure for
fn only — a non-fn lane's POOL_OK at 4 full-length sessions (75% of the
worst case) passed, which is exactly the unobserved-value completeness gate
the D49 lesson exists to catch. The legs below prove the fix both
directions: the machine bar refuses on a short or unparseable M on ANY lane
and on an unreadable/ambiguous fallback; N% < 100 (or the N% figure absent)
is surfaced as an owner-read warning — visible, attributable, never a
refusal; the fn loud checks (D9(a) M bar, the admitted-sessions smoke) stay
intact.

[2026-11-feat-radiance-fp8v4-lane D-16/D-20 — the per-lane bar RE-CUT]:
--max-num-seqs became per-lane data in the U-6 design, so the M bar is not the
whole chart's single FORM-fixed digit — it is resolved PER LANE as the chart
fallback overridden by that lane's RADIANCE_MAX_NUM_SEQS env, and the old
"two distinct = ambiguous" rule is re-pinned: per-lane bars are the DESIGNED
state, while an undecidable FALLBACK (unreadable chart, absent flag, two
distinct fallbacks) or a malformed lane env still REFUSES (the D49 absence law
survives in its new form).

[cf-161 re-anchor, 2026-11-30 — dated, supersedes the D-16/D-20 lane facts,
keeps every mechanism]: the authored-5 split never landed on this branch (git
log -S over services/ is empty), so on the current tree every lane's bar is
the shipped fallback 8 and NO lane authors a seqs env; fn's smoke returns to
D9(b)'s eight. The fifth lane is the rebased radiance-q27-i4r, and D-20's
"accepted deficit" is NOT carried across the rebase: the i4r lane gets the
plain per-lane M bar (8 from the fallback), its first boot print adjudicates,
a sub-bar print REFUSES naming its own bar, and the bar is never lowered —
the ruled kv fallback VALUE (i6r) is the response to a miss, not a gate edit.
The gate's reader gained the YAML FORM shapes with cf-161 R2 (rad-yaml), which
these legs re-pin: argv and YAML shapes must agree or the fallback refuses.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import pytest

import receipt_gate as G
import radiance_testlib as R

# cf-161 rework round (C03/C04 fixtures): the two flash siblings join the
# held map at 110 (fn's working-set class) and the served-id map gains their
# ids. Entries are inert until the lanes join G.LANES (dev moves that in
# C03/C04). C05's fractional print shapes exist as EXPLICIT per-leg plants,
# not as fixture defaults — _DEFAULT_M below stays empty; the pair's D13
# figures (8.0 at the bar, 6.5 in-band) are print shapes, never verdict
# figures, and ride only where a leg plants them. [2026-12-02: superseded for
# radiance-i4r ALONE by the admission ruling — D24 — the map below gained ONE
# INTEGER entry at that lane's own bar 20; the six fallback lanes and the
# fractional-class law above are untouched.] [2026-12-05 D35, dated: FIVE
# fallback lanes now — the two capped lanes author 4; the fractional-class
# law above stands.] [2026-12-06 cf-161 D37, dated: the two capped lanes author
# 3 now (the cap step 4 -> 3); the five fallback lanes and the fractional-class
# law stand.]
# [2026-12-05 cf-161 D36, dated — ERA FIXTURE, NOT AN AUTHORITY: these held
# bytes synthesize boot logs for the gate legs and carry their ERA, not the
# ruled band (radiance-i4r 110 = pre-D33, radiance-long-context 110 = pre-D36
# — both lanes ride ruled 120Gi bands in radiance_testlib now). The real
# command block is import-pinned against the testlib pair table by
# receipt_gate's cross-check; this fixture map deliberately stays OUTSIDE it —
# the D33 proof: the i4r entry rode 110 through the band move with the suite
# green, so moving bytes here would decide nothing that the cross-check does
# not already pin.]
HELD_GIB = {"radiance": "110", "radiance-q27": "24", "radiance-flash-tp1": "110",
            "radiance-q27-tp2": "24", "radiance-q27-i4r": "24",
            "radiance-i4r": "110", "radiance-long-context": "110",
            # [2026-12-08 cf-161 D40, dated: the eighth lane's fixture held byte
            # is its OWN limit face 40Gi (the boot-now lane that boots at 1). This
            # is the era fixture map, NOT the cross-checked authority — the real
            # block is import-pinned against Q9_PAIR_TABLE by receipt_gate's
            # cross-check; the byte here only synthesizes the gate-leg boot log.]
            "radiance-q435": "40",
            # [2026-12-10 cf-161 D55, dated: the ninth lane's limit face 40Gi
            # (its 20Gi/40Gi class pair); same era-fixture role, same law.]
            "radiance-q435-tp2": "40",
            # [2026-12-12 cf-255, dated: the TENTH + ELEVENTH lanes' limit faces —
            # swift TP1 40Gi (mirror q435 D40-A), swift TP2 60Gi (mirror q435-tp2 D57);
            # same era-fixture role, same law.]
            "radiance-swift": "40",
            "radiance-swift-tp2": "60"}

# The fractional print shapes (i4r's 8.0 AT the bar, long-context's 6.5 in the
# ruled G2 band floor-4<=M<8) ride the C05 legs as EXPLICIT plants — the
# deferral's landing wave considered default entries here and SHIPPED THE MAP
# EMPTY (C05 fix round MINOR-3, dated): every lane's fixture default stays the
# fleet's integer 8, the fractional coverage lives in the plants (AC1/AC3),
# and a fractional default may join only in a wave that retires the
# integer-printed positive controls — never half-migrated.
# [2026-12-02 owner ruling, dated]: radiance-i4r's admission raise to 12 moves
# its receipt bar to 12, 20 since [2026-12-03, D26: the session-cap ruling]
# (the D-16 per-lane law), so the map gains ONE entry —
# an INTEGER default at the lane's own bar, not the fractional class the law
# above bars: the positive controls print every lane at its own bar, and the
# five lanes that author no seqs env keep the fleet integer 8 ([2026-12-05
# D35: five, not six — the cap moved two lanes onto authored 4s; era D34 was
# the seven-at-8 fleet, D24-D26 the one-authored shape] [2026-12-06 cf-161
# D37, dated: those two authored seqs are 3 now — the 4s above are the
# D35-era print]).
# [2026-12-03, D26: the admission ruling raised the lane's env 12 -> 20 and
# this fixture follows its own bar — the fully-funded print must sit AT the
# bar the gate resolves from the shipped values, per the D-16 per-lane law]
# [2026-12-05 D34, dated — fixture re-forged 20 -> 8 with the env's DOWN move:
# the gate resolves the i4r bar to 8 from the shipped env, and this positive
# control keeps its meaning "print AT the lane's own bar, integer class". The
# live print is PREDICTED ~8.4 (the derived M on the seqs-8 slot math) and the
# BOOT PRINT adjudicates: PROVISIONAL closes as CONSEQUENCE if it lands >= 8,
# stays open if the state-slot pools do not scale (7.1 < 8 stays a refusal —
# the D49 tampering bar stands; the ruled response to a miss is lane data).]
# [2026-12-05 D35, dated — the owner capacity cap re-forges BOTH flipped lanes
# to their own bars: i4r 8 -> 4 (env re-authored) and long-context gains its
# FIRST INTEGER entry at ITS bar 4 (it authored no seqs env before D35; the
# fixture keeps its "print AT the lane's own bar, integer class" meaning for
# both). The five no-env lanes keep the class default 8. Boot prints (owner
# leg U-33 class) adjudicate: a print below a bar stays a refusal — D49.]
# [2026-12-06 cf-161 D37, dated — the cap steps 4 -> 3 on BOTH capped lanes:
# the re-forged entries keep their "print AT the lane's own bar, integer
# class" meaning at 3; the era chain is 12 -> 20 -> 8 -> 4 -> 3 and the five
# no-env lanes keep the class default 8.]
_DEFAULT_M: dict[str, str] = {"radiance-i4r": "3", "radiance-long-context": "3",
                              "radiance-q435": "12",  # [2026-12-09 cf-161 D54 owner ruling,
                              # dated: q435 authors seqs 12 ("on the 435 w7900 do 12 lanes" —
                              # lanes = concurrent sessions); the synthetic print keeps its
                              # "print AT the lane's own bar, integer class" meaning at 12.
                              # The class default 8 now carries the five no-env lanes.]
                              "radiance-q435-tp2": "16",  # [2026-12-10 cf-161 D55 owner ruling,
                              # dated: the q435 TP2 sibling at ITS OWN bar 16 (D-16), the fourth
                              # entry in the map; the five no-env lanes keep the class default 8.]
                              # [2026-12-12 cf-255 owner batched-round answers, dated: the Swift
                              # PAIR at their OWN bars (D-16) — swift TP1 mirrors q435 D54 at 12,
                              # swift TP2 mirrors q435-tp2 D55 at 16; the fleet's no-env class
                              # keeps the default 8.]
                              "radiance-swift": "12",
                              "radiance-swift-tp2": "16"}
ROPE_MARKER = "rope: YaRN factor 2 over 262144 trained positions -- the rotary reaches 524288"


# The two flash siblings have RULED windows (D18 swap: i4r 262144,
# long-context 524288) but join R.LANE_CONTEXT only in their own waves
# (C03/C04). The C05 fixture legs print those lanes' receipts BEFORE they
# land, so the builder resolves them through their own ruled constants —
# per-lane authorities, never a fleet figure. The import-time check below
# makes this map self-retiring: the moment a lane joins LANE_CONTEXT, the
# fixture follows the map and the two must agree.
# [cf-161 C04 — dated retirement]: radiance-long-context joined LANE_CONTEXT
# at its ruled 524288 and radiance-i4r landed at 262144 at C03 — the map
# emptied, the co-move check and the fallback stay as the generic mechanism
# for the next pre-landed fixture lane.
_PRELANDED_CTX: dict[str, int] = {}
for _ln, _ruled in _PRELANDED_CTX.items():
    if _ln in R.LANE_CONTEXT:
        assert R.LANE_CONTEXT[_ln] == _ruled, (
            f"C01 AC6 co-move: {_ln} joined LANE_CONTEXT at {R.LANE_CONTEXT[_ln]} but the "
            f"ruled figure is {_ruled} — fix the map or the ruling, and this fixture map"
        )


def _lane_ctx(lane: str) -> int:
    # The map first, always: the accessor's presence IS the C01 tooth (Spec
    # A) — a genuinely unknown lane KeyErrors naming the map, never a fleet
    # figure. The named pre-landed lanes above are the only pre-map reads.
    try:
        return R.lane_context(lane)
    except KeyError:
        if lane in _PRELANDED_CTX:
            return _PRELANDED_CTX[lane]
        raise


def _lane_authors_rope(lane: str) -> bool:
    """The rope witness direction is read from the lane's OWN authored env —
    never a site list, never a constant of this file.
    [2026-12-08 cf-161 D40, dated: the read moves from a block-text substring to
    the parsed env list, the same authority receipt_gate.lane_authors_rope uses.
    The eighth lane names RADIANCE_ROPE_SCALING in its ABSENCES paragraph (an
    absence law), which a raw substring read as authoring — the fixture would
    then print ROPE_OK for a lane that authors no rope env and the gate's own
    parsed check would refuse the print. The law is unchanged: authorship is an
    env entry, naming an absence is not. Deriving it from the doc also means the
    next lane that rules rope follows automatically.]"""
    try:
        block = R.lane_block(lane)
    except AssertionError:
        return False
    return G.lane_authors_rope(lane, {lane: block} if block else {})


def _lane_print(lane: str, *, pool_m: str | None = "auto", pool_pct: str = "41", smoke: int = 8,
                rope: bool | None = None, pin_warn: bool = False,
                with_items_10_11: bool = True, near_full: str | None = None) -> str:
    held = HELD_GIB[lane]
    # "auto" = the lane's own default shape (the C05 fractional defaults for
    # the two new lanes, the shipped 8 elsewhere); an explicit None is the
    # pool-missing plant and must keep that meaning.
    if pool_m == "auto":
        m = _DEFAULT_M.get(lane, "8")
    else:
        m = pool_m
    shows_rope = _lane_authors_rope(lane) if rope is None else rope
    lines = [f"=== lane {lane} (held {held} GiB) @ synthetic ==="]
    lines.append(f"ITEM1: DIAG_OK max-model-len {_lane_ctx(lane)}")
    lines.append("ITEM2: VRAM_OK weights 39.5GiB | kv pool 12.48GiB | drafter 0.42GiB")
    if m is None:
        lines.append("ITEM3: POOL_MISSING no 'pool backs' line in the boot log")
    elif m == "":
        lines.append(f"ITEM3: POOL_OK kv: the pool backs {pool_pct}% of the worst case (no session figure)")
    else:
        lines.append(f"ITEM3: POOL_OK kv: the pool backs {pool_pct}% of the worst case ... {m} full-length sessions")
    lines.append(f"ITEM4: PIN_OK pinned=71.04GiB held={held}GiB diff={float(held) - 71.04 if held == '110' else float(held) - 9.2}")
    lines.append("ITEM5: SLOTS_OK checkpoint slots 9 per 200K-class session (log-scaled)")
    lines.append("ITEM6: WARN_OK prefix cache tier (4 GiB) is smaller than one full conversation (16.0 GiB)")
    lines.append("ITEM7: MEM_OK peak=88.2GiB oom_kill=0")
    lines.append("ITEM8: PEER_HOP_OK " + _served_id(lane))
    lines.append(f"ITEM9: NEAR_FULL_OK {near_full or _lane_ctx(lane) - 1}")
    if with_items_10_11:
        if shows_rope:
            lines.append("ITEM10: ROPE_OK " + ROPE_MARKER)
        else:
            lines.append("ITEM10: NO_ROPE native window, no rotary override authored")
        if pin_warn:
            lines.append("ITEM11: PINRLIMIT_WARN RLIMIT_MEMLOCK is 8.00 MiB"
                         " (io_uring locked buffers could not be locked against swap)")
        else:
            lines.append("ITEM11: PINRLIMIT_OK RLIMIT_MEMLOCK is unlimited (owner drop-in landed)")
    if lane == G.FN_LANE:
        for i in range(1, smoke + 1):
            lines.append(f"SMOKE: ADMITTED {i} 200")
    return "\n".join(lines) + "\n"


def _served_id(lane: str) -> str:
    return {
        "radiance": "qwen3.8-flash-next-radiance",
        "radiance-q27": "qwen3.8-27b-radiance",
        "radiance-flash-tp1": "qwen3.8-flash-next-radiance-tp1",
        "radiance-q27-tp2": "qwen3.8-27b-radiance-tp2",
        "radiance-q27-i4r": "qwen3.8-27b-radiance-i4r",
        "radiance-i4r": R.I4R_SERVED_ID,
        "radiance-long-context": R.LONGCTX_SERVED_ID,
        # [2026-12-08 cf-161 D40, dated: the eighth entry, from the testlib
        # constant — ITEM8's print is the lane's own served id and the gate
        # compares it against the block's per-lane id, so the fixture follows
        # the ruling with no literal of its own.]
        "radiance-q435": R.Q435_SERVED_ID,
        # [2026-12-10 cf-161 D55, dated: the ninth entry, same idiom.]
        "radiance-q435-tp2": R.Q435_TP2_SERVED_ID,
        # [2026-12-12 cf-255, dated: the TENTH + ELEVENTH entries, same idiom — the
        # Swift PAIR's served ids from the testlib constants.]
        "radiance-swift": R.SWIFT_SERVED_ID,
        "radiance-swift-tp2": R.SWIFT_TP2_SERVED_ID,
    }[lane]


def _write_logs(tmp_path: Path, prints: dict[str, str]) -> Path:
    # write exactly the lanes given — the missing-lane legs omit one on purpose
    for name, text in prints.items():
        (tmp_path / f"{name}.log").write_text(text)
    return tmp_path


def _complete_prints() -> dict[str, str]:
    return {lane: _lane_print(lane) for lane in G.LANES}


def test_receipt_gate_passes_on_a_complete_synthetic_print(tmp_path):
    """The positive control + the M>=bar/N%<100 plant: every item present on
    every lane (M at each lane's own bar at 41% — FIVE lanes print the fallback
    8 and the two capped lanes (radiance-i4r, radiance-long-context) print
    THEIR OWN bar 4 since [2026-12-05 D35: the capacity cap authored seqs 4 on
    both]; [2026-12-06 cf-161 D37, dated: both capped bars are 3 now and the
    fixture rides the constants]; era record — the fallback 8 everywhere was
    the D34 shape (i4r's bar
    12 at owner ruling 2026-12-02, 20 since [2026-12-03, D26], 8 at D34, 4
    since D35, 3 since D37) — eight
    admitted on fn) — the gate closes (no
    refusals) AND every lane's 41% figure surfaces as an owner-read warning:
    N% < 100 is recorded and surfaced (visible, attributable), not silently
    accepted and not a close bar."""
    _write_logs(tmp_path, _complete_prints())
    diags, warnings = G.gate(tmp_path)
    assert diags == []
    # [cf-161 C05 fixture move, dated]: the strict one-warning-per-lane pin
    # predates the accepted-shortfall band. The law it pinned (every lane's
    # N% figure surfaces, visible and attributable, never silent) survives
    # regrouped: exactly one 41% warning per lane, and EVERY extra warning is
    # the named band warning of a lane whose M sits in its ruled band — an
    # unexpected extra warning reddens here.
    band = getattr(G, "ACCEPTED_SHORTFALL", {})
    fit = [w for w in warnings if "41%" in w]
    assert len(fit) == len(G.LANES), f"every lane's 41% figure must be surfaced: {warnings}"
    for lane in G.LANES:
        assert any(lane in w for w in fit), f"{lane}'s 41% figure must be NAMED: {warnings}"
    extras = [w for w in warnings if "41%" not in w]
    for w in extras:
        lane = next((l for l in G.LANES if l in w), None)
        assert lane in band, f"warning beyond the fit read on an unruled lane: {w}"


def test_receipt_gate_passes_clean_with_a_fully_funded_pool(tmp_path):
    """The no-false-alarm control: M at the bar and N% = 100 on every lane —
    the gate closes with ZERO warnings (a fully-funded pool is not an
    owner-read concern to surface; a warning here would be noise the owner
    learns to ignore)."""
    _write_logs(tmp_path, {lane: _lane_print(lane, pool_pct="100") for lane in G.LANES})
    diags, warnings = G.gate(tmp_path)
    assert diags == []
    assert warnings == []


def test_receipt_gate_refuses_a_non_fn_lane_with_an_underfunded_pool(tmp_path):
    """The gate-fix plant (the final-review defect, both directions): the
    pre-fix gate certified item 3 by PRESENCE, so a non-fn lane's POOL_OK
    at 4 full-length sessions (75% of the worst case) passed — the lane the
    evidence PREDICTS will not fit (V3/S10). The machine bar is now
    per-lane: the refusal NAMES the lane, the parsed M, and the required
    bar."""
    prints = _complete_prints()
    prints["radiance-q27"] = _lane_print("radiance-q27", pool_m="4", pool_pct="75")
    _write_logs(tmp_path, prints)
    diags, _ = G.gate(tmp_path)
    assert diags, "an under-funded NON-FN lane must REFUSE (presence is not a pass)"
    assert any("radiance-q27" in d and "M=4" in d and "M >= 8" in d for d in diags), f"the lane, the parsed M and the bar must all be NAMED: {diags}"
    # the other lanes' items are complete and their M holds at their own bar — only the
    # under-funded lane is refused (the fifth lane is a funded synthetic here;
    # its real first print adjudicates, exercised by its own leg)
    assert not any(d.startswith("radiance:") or d.startswith("radiance-flash-tp1") or d.startswith("radiance-q27-tp2") or d.startswith("radiance-q27-i4r") for d in diags), f"the funded lanes must not be named: {diags}"


def test_receipt_gate_refuses_a_non_fn_lane_whose_pool_line_lacks_an_m_figure(tmp_path):
    """The D49 class, non-fn side: the POOL_OK line is present but carries
    no M figure on a NON-FN lane — pre-fix a presence pass; the bar cannot
    be evaluated, so it cannot pass (absence is not a pass)."""
    prints = _complete_prints()
    prints["radiance-flash-tp1"] = _lane_print("radiance-flash-tp1", pool_m="")
    _write_logs(tmp_path, prints)
    diags, _ = G.gate(tmp_path)
    assert any("radiance-flash-tp1" in d and "cannot be evaluated" in d for d in diags), diags


def test_gate_refuses_the_i4r_lane_below_8_naming_its_own_bar(tmp_path):
    """The fifth lane's M bar after the cf-161 rebase, re-forged from the
    D-20 deficit leg (dated — the U-6 'accepted deficit' is NOT carried over):
    the i4r lane's configured --max-num-seqs is 8 (the chart fallback; it
    authors no seqs env), and its first boot print adjudicates its funding.
    [2026-12-05 D34, dated naming note: this leg's lane is RADIANCE-Q27-I4R
    (the fifth), which has NEVER authored a seqs env — true in every era. Do
    not conflate it with radiance-i4r, which since D34 rides the SAME fallback
    law with its seqs env retired; the leg below reads each lane's own bar
    through the D-16 resolver either way.]
    This leg asserts exactly two things: (a) the machine bar for this lane is
    the fallback 8 and is NEVER lowered to make a short print pass (D49 — the
    ruled response to a miss is the kv fallback VALUE i6r as lane data, not a
    gate edit), and (b) a print showing fewer than 8 REFUSES, naming the
    lane's own 8 bar. It asserts NOTHING about what number the print will
    show. No derived funding figure may appear as a pass condition anywhere;
    the below-bar value planted here ("3") is an arbitrary sub-bar stand-in to
    fire the refusal, never a predicted outcome."""
    chart_text, err = G._read_chart_text(G.chart_values_path())
    assert err is None, err
    services = G._read_services_doc(G.services_values_path())
    bar, bar_err = G.lane_max_num_seqs(R.Q27_I4R_APP_NAME, chart_text, services)
    assert bar == 8, f"cf-161: the i4r lane's bar is the fallback 8, never lowered: {bar} ({bar_err})"
    prints = _complete_prints()
    prints[R.Q27_I4R_APP_NAME] = _lane_print(R.Q27_I4R_APP_NAME, pool_m="3", pool_pct="60")
    _write_logs(tmp_path, prints)
    diags, _ = G.gate(tmp_path)
    assert any(R.Q27_I4R_APP_NAME in d and "M >= 8" in d for d in diags), (
        f"a sub-bar print on the fifth lane must REFUSE naming its own 8 bar: {diags}")
    verdicts = " ".join(diags)
    assert "6.77" not in verdicts and "84.7" not in verdicts, (
        f"D-20/receipt LAW: a derived figure leaked into a gate verdict as if it were a pass value: {verdicts}")
    assert R.Q27_I4R_KV_FALLBACK not in verdicts, (
        "the kv fallback VALUE is lane data for a ruled edit after a miss — naming it in a gate "
        f"verdict would turn the M bar into a kv recommendation channel: {verdicts}")


def test_receipt_gate_refuses_a_planted_partial_print_and_names_the_items(tmp_path):
    """The D49 core: a partial print REFUSES and the diagnostic NAMES the
    missing item — flash-TP1's pool-backs line removed, fn's pool backs
    M=7 (< 8, D9(a)). Both are named, and the refusal does not silently
    pass on the absence."""
    prints = _complete_prints()
    flash = [ln for ln in prints["radiance-flash-tp1"].splitlines() if not ln.startswith("ITEM3:")]
    prints["radiance-flash-tp1"] = "\n".join(flash) + "\n"
    prints["radiance"] = _lane_print("radiance", pool_m="7")
    _write_logs(tmp_path, prints)
    diags, _ = G.gate(tmp_path)
    assert diags, "a partial print must refuse"
    assert any("radiance-flash-tp1: item 3" in d for d in diags), f"the missing item must be NAMED: {diags}"
    assert any("D9(a)" in d and "M=7" in d for d in diags), f"the fn M bar miss must be NAMED: {diags}"
    assert any("C03 trigger, not a close" in d for d in diags), f"M < 8 is a C03 trigger, not a close: {diags}"
    # the other three lanes' items are complete and must not be named
    assert not any(d.startswith("radiance-q27") or d.startswith("radiance-q27-tp2") for d in diags)


def test_receipt_gate_names_a_missing_log_file(tmp_path):
    """A lane the block never ran (missing file) is NAMED — absence of the
    whole log is a refusal, never a pass."""
    prints = _complete_prints()
    _write_logs(tmp_path, {k: v for k, v in prints.items() if k != "radiance-q27"})
    diags, _ = G.gate(tmp_path)
    assert diags
    assert any("radiance-q27" in d and "no log file" in d for d in diags), diags


def test_receipt_gate_names_a_seven_of_eight_admitted_smoke(tmp_path):
    """The fn loud check at the cf-161 re-anchored count (D9(b)'s eight,
    restored after D-16's five): seven of eight near-full sessions admitted —
    the silent failure mode (Radiance warns, does not refuse) is named, not
    waved through. Four-of-eight would wave through under the D-16 fixture
    shape; the count itself is part of what this leg pins."""
    prints = _complete_prints()
    prints["radiance"] = _lane_print("radiance", smoke=7)
    _write_logs(tmp_path, prints)
    diags, _ = G.gate(tmp_path)
    assert diags
    assert any("D9(b)/cf-161" in d and "7/8" in d and "missing: ['8']" in d for d in diags), diags


def test_receipt_gate_names_a_non_2xx_admission(tmp_path):
    """The same bar's other end: eight entries but one 503 — 'admitted' means
    2xx; a funded-but-refused session is the refutation the bar prices."""
    prints = _complete_prints()
    lines = prints["radiance"].splitlines()
    lines = ["SMOKE: ADMITTED 8 503" if ln == "SMOKE: ADMITTED 8 200" else ln for ln in lines]
    assert any(ln == "SMOKE: ADMITTED 8 503" for ln in lines), "the planted 503 did not land on an fn smoke line"
    prints["radiance"] = "\n".join(lines) + "\n"
    _write_logs(tmp_path, prints)
    diags, _ = G.gate(tmp_path)
    assert any("D9(b)/cf-161" in d and "503" in d for d in diags), diags


def test_receipt_gate_names_a_block_detected_fail_marker(tmp_path):
    """The three-state law's middle state: the block RAN and DETECTED a
    failure (MEM_FAIL) — the gate refuses with the block's reason embedded,
    distinct from the 'no line at all' refusal."""
    prints = _complete_prints()
    lines = [ln for ln in prints["radiance-q27"].splitlines() if not ln.startswith("ITEM7:")]
    lines.append("ITEM7: MEM_FAIL peak=<none> oom=oom_kill=2")
    prints["radiance-q27"] = "\n".join(lines) + "\n"
    _write_logs(tmp_path, prints)
    diags, _ = G.gate(tmp_path)
    assert any("radiance-q27: item 7" in d and "MEM_FAIL" in d for d in diags), diags


def test_receipt_gate_refuses_when_the_pool_line_lacks_an_m_figure(tmp_path):
    """D9(a) parse arm (fn side, kept intact): the pool-backs line is
    present but carries no 'M full-length sessions' figure — the bar cannot
    be evaluated, so it cannot pass (a gate that cannot evaluate is a gate
    that can pass on absence — the D49 class)."""
    prints = _complete_prints()
    prints["radiance"] = _lane_print("radiance", pool_m="")
    _write_logs(tmp_path, prints)
    diags, _ = G.gate(tmp_path)
    assert any("D9(a)" in d and "cannot be evaluated" in d for d in diags), diags


def test_receipt_gate_refuses_when_the_configured_seqs_cannot_be_read(tmp_path):
    """The D49 no-fallback law: the bar is READ from the chart's FORM (D6),
    and when it cannot be read the gate refuses with the read failure
    NAMED — it never falls back to a hardcoded 8, because an unverified bar
    is the pass-on-absence class (the M=8 print would pass a fallback bar;
    it must still refuse)."""
    _write_logs(tmp_path, _complete_prints())
    diags, _ = G.gate(tmp_path, values_path=tmp_path / "no-such-values.yaml")
    assert diags, "an unreadable bar must REFUSE (never a fallback to a hardcoded 8)"
    assert any("--max-num-seqs" in d and "cannot be evaluated" in d for d in diags), f"the read failure must be NAMED: {diags}"


def test_gate_bar_is_read_from_the_chart_fallback_and_overridden_per_lane():
    """The per-lane bar RE-CUT (D-16). The baseline follows the FORM, not a
    hardcoded 8: read_configured_max_num_seqs on the real chart returns the
    shipped fallback (8 today, whether the literal or the ${...:-8} expansion),
    and a planted chart with fallback 5 moves the default bar for env-less
    lanes. Then the per-lane override: a lane that authors
    RADIANCE_MAX_NUM_SEQS "5" has bar 5 while its env-less sibling stays at the
    chart fallback — the mechanism D-16 built and cf-161 keeps verbatim: a lane
    env moves one bar, the fallback carries every env-less lane."""
    chart8 = '  set -- --max-num-seqs "${RADIANCE_MAX_NUM_SEQS:-8}"\n'
    bar, err = G.read_configured_max_num_seqs(G.chart_values_path())
    assert err is None, err
    assert bar == 8, f"the shipped fallback byte today is 8 (parent-D46, FORM fallback); got {bar}"
    assert G.chart_seqs_fallback('  --max-num-seqs "${RADIANCE_MAX_NUM_SEQS:-5}"') == (5, None), \
        "a planted fallback-5 chart must move the baseline bar for env-less lanes"
    services = {"radiance-flash-tp1": {"app-template": {"controllers": {"radiance":
                {"containers": {"radiance": {"env": [
                    {"name": "RADIANCE_MAX_NUM_SEQS", "value": "5"}]}}}}}}}
    assert G.lane_max_num_seqs("radiance-flash-tp1", chart8, services) == (5, None), \
        "the env-authoring lane's bar is its own 5"
    assert G.lane_max_num_seqs("radiance-q27-tp2", chart8, services) == (8, None), \
        "an env-less sibling keeps the chart fallback — per-lane, not shared"


def test_gate_per_lane_bars_are_the_designed_state_not_an_ambiguity(tmp_path):
    """The re-pin of the old "two distinct = ambiguous" rule (D-16). Per-lane
    resolution makes different bars across lanes the DESIGNED state, never an
    ambiguity — but the ambiguity guard keeps teeth for the case that still
    means ambiguity: a fallback that cannot be decided for the whole FORM (two
    distinct expansion matches), and the D49 absence law (a missing fallback)
    both still refuse."""
    chart8 = '  --max-num-seqs "${RADIANCE_MAX_NUM_SEQS:-8}"'
    env_5 = {"app-template": {"controllers": {"radiance": {"containers": {"radiance": {"env": [
        {"name": "RADIANCE_MAX_NUM_SEQS", "value": "5"}]}}}}}}
    services = {lane: env_5 for lane in ("radiance", "radiance-q27",
                                         "radiance-flash-tp1", "radiance-q27-tp2")}
    bars = {G.lane_max_num_seqs(l, chart8, services)[0] for l in G.LANES}
    assert bars == {5, 8}, (f"four env-authored lanes at 5 and the fifth lane at the fallback 8 is the "
                            f"designed per-lane state, not an ambiguity: {bars}")
    two = 'a --max-num-seqs "${RADIANCE_MAX_NUM_SEQS:-8}" b --max-num-seqs "${RADIANCE_MAX_NUM_SEQS:-32}"'
    fb, err = G.chart_seqs_fallback(two)
    assert fb is None and err is not None and "--max-num-seqs" in err, \
        f"a FORM whose fallback is undecided must REFUSE, naming the flag: {err}"
    none_fb, none_err = G.chart_seqs_fallback("nothing that configures seqs here")
    assert none_fb is None and none_err is not None and "cannot be evaluated" in none_err, \
        f"a missing fallback still refuses (the D49 absence law, re-cut's new form): {none_err}"
    # cf-161 R2 teeth — the YAML FORM shapes read exactly like their argv twins,
    # and the reader does not DOUBLE-COUNT an expansion line as a literal.
    yaml_exp = '    max-num-seqs: "${RADIANCE_MAX_NUM_SEQS:-8}"\n'
    assert G.chart_seqs_fallback(yaml_exp) == (8, None), \
        "the YAML-era expansion must read as the same fallback digit"
    assert G.chart_seqs_fallback("    max-num-seqs: 8\n") == (8, None), \
        "the YAML-era literal must read as the same fallback digit"
    fb_x, err_x = G.chart_seqs_fallback('a --max-num-seqs "${RADIANCE_MAX_NUM_SEQS:-8}"\n    max-num-seqs: 5\n')
    assert fb_x is None and err_x is not None, \
        "a FORM whose argv-era and YAML-era shapes disagree is an undecided fallback — refusal, not pick-one"
    fb_y, err_y = G.chart_seqs_fallback('set -- --max-num-seqs "${RADIANCE_MAX_NUM_SEQS:-8}"\n    max-num-seqs: "${RADIANCE_MAX_NUM_SEQS:-8}"\n')
    assert (fb_y, err_y) == (8, None), \
        f"agreeing shapes across the transport move must read as one bar, not an ambiguity: {fb_y} {err_y}"


def test_gate_resolves_every_bar_to_the_chart_fallback_on_the_current_tree():
    """AC2a — the re-cut never invents bars. The fact this leg shipped with
    (no lane authors a seqs env, every bar the fallback 8) is pre-ruling
    history. [2026-12-02 owner ruling, dated]: radiance-i4r authors its
    admission seqs env (12 at that ruling, 20 since [2026-12-03, D26: the
    session-cap ruling]), so six bars still resolve from the chart fallback to
    the shipped 8 and the seventh resolved to its then-authored seqs value
    (12, then 20 — era; through the same D-16 env-override law, never an
    invented bar). [2026-12-05 D34, dated:
    the seventh's seqs env RETIRES (fallback-equal authors nothing) — all seven
    bars resolve from the chart fallback 8 and the authored-env window D24-D33
    is record; the want derives from R.I4R_MAX_NUM_SEQS so the leg stays honest
    across moves. The assertion above and that leg's C05 AC2 prose carry the
    same era list.] [2026-12-06 cf-161 D37, dated: the same derived want now
    reads 3 for the two capped lanes — the cap step moved both envs 4 -> 3 on
    the shipped values and the resolver follows (D-16), so the leg stays honest
    across this move exactly the way the rider above says.] [2026-12-09 cf-161
    D54 owner ruling, dated: the era chain gains a THIRD author — q435 at 12,
    ABOVE the fallback (the two capped lanes sit below it); the want follows the
    constant like the two riders above, and the all-8 census this leg shipped
    with stays era.]"""
    chart_text, err = G._read_chart_text(G.chart_values_path())
    assert err is None, err
    services = G._read_services_doc(G.services_values_path())
    want_bar = {lane: 8 for lane in G.LANES}
    # [2026-12-05 D35, dated: TWO lanes author seqs envs now (i4r re-authored,
    # long-context first-authored — both at 4); want derives from the constants,
    # honest across future moves; the D34 all-fallback era is record]
    want_bar[R.I4R_APP_NAME] = int(R.I4R_MAX_NUM_SEQS)
    want_bar[R.LONGCTX_APP_NAME] = int(R.LONGCTX_MAX_NUM_SEQS)
    want_bar[R.Q435_APP_NAME] = int(R.Q435_MAX_NUM_SEQS)  # [2026-12-09 cf-161 D54 owner ruling,
    # dated: the THIRD authoring lane — q435 at 12, ABOVE the fallback (the two D35-capped lanes
    # sit below it). Fleet split: FIVE compose 8, THREE author (3, 3, 12). Derived from the
    # constant so the leg stays honest, exactly as the riders above law.]
    want_bar[R.Q435_TP2_APP_NAME] = int(R.Q435_TP2_MAX_NUM_SEQS)  # [2026-12-10 cf-161 D55 owner
    # ruling, dated: the FOURTH authoring lane — the q435 TP2 sibling at 16 ("on the R9700 tp 2
    # do 16 lanes"), ABOVE the fallback like its TP1 mirror. Fleet split: FIVE compose 8, FOUR
    # author (3, 3, 12, 16). Derived from the constant, same law.]
    # [2026-12-12 cf-255 owner batched-round answers, dated: the Swift PAIR join as the
    # FIFTH + SIXTH authoring lanes — swift TP1 at 12 (mirror q435 D54), swift TP2 at 16
    # (mirror q435-tp2 D55), both ABOVE the fallback. Fleet split: FIVE compose 8, SIX author
    # (3, 3, 12, 16, 12, 16). Derived from the constants, same law.]
    want_bar[R.SWIFT_APP_NAME] = int(R.SWIFT_MAX_NUM_SEQS)
    want_bar[R.SWIFT_TP2_APP_NAME] = int(R.SWIFT_TP2_MAX_NUM_SEQS)
    got_bar = {lane: G.lane_max_num_seqs(lane, chart_text, services)[0] for lane in G.LANES}
    assert got_bar == want_bar, (
        f"per-lane bars {got_bar}, want the fallback 8 except the D35-capped lanes "
        f"({R.I4R_APP_NAME} at {R.I4R_MAX_NUM_SEQS}, {R.LONGCTX_APP_NAME} at "
        f"{R.LONGCTX_MAX_NUM_SEQS}), the D54-authored lane ({R.Q435_APP_NAME} at "
        f"{R.Q435_MAX_NUM_SEQS}) and the D55-authored lane ({R.Q435_TP2_APP_NAME} at "
        f"{R.Q435_TP2_MAX_NUM_SEQS}) — bars resolve from the shipped values (D-16)"
    )


def test_receipt_gate_lanes_are_exactly_the_nine_ruled_lanes():
    """D8: the block and the gate share the lane set — and it is exactly the
    ruled lanes (the four context-window lanes, cf-161's rebased fifth, the
    rework round's sixth, C04's depth seventh, the D40 eighth q435, the D55 ninth
    q435 TP2 sibling, and — since [2026-12-12 cf-255] — the TENTH + ELEVENTH Swift
    PAIR), nothing
    more, nothing less. Cross-pinned against
    testlib's composition lanes so a lane rename cannot drift the two artifacts
    apart. [2026-12-12 cf-255, dated: 9 -> 11 — the Swift PAIR joins the held set
    as PARKED-at-landing lanes (disk deferred); the gate's job is their log absence
    too (absence is never a pass, D49). The function name keeps its era spelling
    (the test inventory's citation stability); the count leg below is the live
    truth.]"""
    assert set(G.LANES) == set(R.COMPOSITION_LANES), (
        "the gate's lane set and the testlib roster diverged — the fifth lane is the cf-161 "
        f"i4r rebase on both sides: {set(G.LANES) ^ set(R.COMPOSITION_LANES)}")
    assert R.Q27_I4R_APP_NAME in G.LANES, "the rebased fifth lane must ride the gate (U-6's slot is retired)"
    # [2026-12-08 cf-161 D40, dated: 7 -> 8 — the q435 lane joins the held set
    # because it is a live lane that BOOTS now (the owner boot-now ruling), and
    # the receipt gate enumerates every live lane's boot receipt.]
    # [2026-12-10 cf-161 D55, dated: 8 -> 9 — the q435 TP2 sibling joins the held
    # set as a PARKED-at-landing lane: the gate's job is its log absence too
    # (absence is never a pass, D49), and a parked lane owes its receipt at the
    # first owner scale act.]
    # [2026-12-12 cf-255, dated: 9 -> 11 — the Swift PAIR (TP1 + TP2) join the held
    # set as PARKED-at-landing lanes (disk deferred — boot + PVC expansion are
    # post-review owner legs); each owes its receipt at the first owner scale act.]
    assert len(G.LANES) == len(set(G.LANES)) == 11
    # cf-161 rework: the lanes join by name, not by count drift.
    assert "radiance-i4r" in G.LANES and "radiance-long-context" in G.LANES
    assert R.Q435_APP_NAME in G.LANES, "the eighth (D40) lane must ride the gate"
    assert R.Q435_TP2_APP_NAME in G.LANES, "the ninth (D55) lane must ride the gate"
    assert R.SWIFT_APP_NAME in G.LANES, "the tenth (cf-255) Swift TP1 lane must ride the gate"
    assert R.SWIFT_TP2_APP_NAME in G.LANES, "the eleventh (cf-255) Swift TP2 lane must ride the gate"


def test_command_block_enumerates_all_nine_lanes_and_the_receipt_dir():
    """The pre-authored block: every lane enumerated with held + served
    facts, the eight-session smoke gated to fn (cf-161 re-anchor restoring
    D9(b)), the logs written to tests/radiance-receipt/ — and NEVER to
    evidence/ (the C03 pin's territory; a log there breaks the pin)."""
    block = G.RECEIPT_COMMAND_BLOCK
    for lane in G.LANES:
        assert f'"{lane}|' in block, f"the block must enumerate {lane}"
    assert "tests/radiance-receipt" in block
    assert "SMOKE: ADMITTED" in block and 'if [ "$name" = "radiance" ]' in block
    assert f'while [ "$i" -le {G.SMOKE_SESSIONS}" ]' in block or f'while [ "$i" -le {G.SMOKE_SESSIONS} ]' in block, \
        "the fn smoke loop must run exactly SMOKE_SESSIONS admitted sessions (cf-161: 8, D9(b) restored)"
    assert "262143" in block  # the fn smoke loop's literal (item 9 derives ctx-1;
    # the enumeration leg pins that this is the block's ONLY executable near-full six-digit token)
    # evidence/ must be a comment-only mention (the warning), never a write target
    for ln in block.splitlines():
        if "evidence/" in ln:
            assert ln.lstrip().startswith("#"), f"a block line writes into evidence/: {ln!r}"


def test_command_block_cli_refuses_a_missing_file_and_exits_1(tmp_path):
    """The CLI surface the C04 closing leg runs: a missing lane file is a
    refusal with exit 1 and the missing lane NAMED — not a silent 0."""
    prints = _complete_prints()
    _write_logs(tmp_path, {k: v for k, v in prints.items() if k != "radiance-flash-tp1"})
    out = subprocess.run(
        [sys.executable, str(Path(__file__).parent / "receipt_gate.py"), "--gate", "--logs-dir", str(tmp_path)],
        capture_output=True, text=True, timeout=120,
    )
    assert out.returncode == 1, f"refusal must exit 1 (got {out.returncode}): {out.stdout}"
    assert "radiance-flash-tp1" in out.stdout and "REFUSED" in out.stdout, out.stdout
    assert "PROVISIONAL stays open" in out.stdout, out.stdout


# =============================================================================
# cf-161 rework round — C01 gate legs (per-lane context authority) and C05
# legs (fractional M parse honesty, the accepted-shortfall band, the rope and
# pin-limit witnesses, the seven-lane block surface). Designed reds name the
# chunk that greens them; everything green today must stay green across every
# chunk of this run.
# =============================================================================

import re as _rx  # noqa: E402
import tempfile  # noqa: E402


def _run_gate(tmp_path, prints):
    _write_logs(tmp_path, prints)
    return G.gate(tmp_path)


# --- C01: the documented shape and the per-lane ctx authority -----------------


def test_c01_gate_shape_on_the_synthetic_print(tmp_path):
    """C01 Tests: the (diags, warnings) pair equals the documented shape.
    Documented, dated: PRE-C05 it was exactly one 41% fit-warning per lane and
    nothing else; the C05 band ruling adds exactly one extra class (the named
    shortfall warning of a ruled lane below its bar). Both eras asserted from
    the live map, so this leg greens C01 and keeps its teeth through C05."""
    diags, warnings = _run_gate(tmp_path, _complete_prints())
    band = getattr(G, "ACCEPTED_SHORTFALL", {})
    assert diags == []
    fit = [w for w in warnings if "41%" in w]
    assert len(fit) == len(G.LANES)
    if not band:
        assert len(warnings) == len(G.LANES), \
            f"pre-C05 documented shape: one warning per lane, found {warnings}"
    else:
        for w in warnings:
            if "41%" in w:
                continue
            lane = next((l for l in G.LANES if l in w), None)
            assert lane in band, f"off-shape warning from an unruled lane: {w}"


def test_c01_block_carries_the_per_lane_ctx_field_and_no_bare_near_full(tmp_path):
    """C01 AC6: every lane's spec line spells its OWN ctx (four fields:
    name|held|id|ctx), and the near-full ask derives from that field — a
    hard-coded 262143 echo means the per-lane authority is decoration, not
    read. Designed-red until C01 lands the field; ctx expectations come from
    the lane authority (262144 fleet-wide today, 524288 for long-context from
    C04), never a literal here."""
    block = G.RECEIPT_COMMAND_BLOCK
    for lane in G.LANES:
        line = next((ln for ln in block.splitlines() if f'"{lane}|' in ln), "")
        fields = line.split("|")
        # field 4 is followed by `"` and the shell line-continuation, so read
        # the digits, never a strip-the-quotes dance: the field is the digits.
        fig = _rx.match(r"\s*(\d+)", fields[3]) if len(fields) >= 4 else None
        assert fig, f"C01 AC6: the {lane} spec line has no per-lane ctx field: {line!r}"
        want = str(_lane_ctx(lane))
        assert fig.group(1) == want, (
            f"C01 AC6: {lane} spec ctx field is {fields[3].strip()!r}, the lane authority says {want}"
        )
    near_fulls = [ln for ln in block.splitlines()
                  if "NEAR_FULL_OK" in ln and _rx.search(r"\d{6}", ln)]
    assert not near_fulls, (
        f"C01 AC6: the block echoes a SIX-DIGIT literal at item 9 — the near-full ask "
        f"must derive from the per-lane ctx field: {near_fulls}"
    )



def test_c01_fn_smoke_loop_keeps_its_literal_near_full_token():
    """The fn-only admitted-sessions smoke is fn's OWN enumeration (fn's
    window minus one, SMOKE_SESSIONS of them) — by ruling its near-full token
    stays the literal 262143 while item 9 derives from the ctx field. The
    enumeration leg pins that literal's presence AND its uniqueness: exactly
    one six-digit near-full token survives in the block, inside the fn arms
    (any second one is a per-lane channel re-hardcoding)."""
    block = G.RECEIPT_COMMAND_BLOCK
    # Command bytes only: a comment may EXPLAIN the literal, the law pins the
    # token's survival in the executable shape.
    holders = [ln for ln in block.splitlines()
               if "262143" in ln and not ln.lstrip().startswith("#")]
    assert len(holders) == 1, (
        f"C01: the block carries {len(holders)} executable six-digit near-full tokens — "
        "the fn smoke loop's literal stays (enumeration), item 9's must be derived"
    )
    assert "s$i" in holders[0], (
        f"C01: the surviving literal sits outside the fn smoke loop: {holders[0][:120]!r}"
    )


def test_c01_planted_near_full_figure_off_the_map_refuses(tmp_path):
    """C01 AC6's resolver tooth: an item-9 figure that is not the LANE's ctx-1
    refuses — a gate that only checks the marker's presence would pass it,
    hiding the exact drift (one lane's window moved, the receipt block still
    asks the fleet figure). Designed-red until C01 makes item 9 per-lane."""
    prints = _complete_prints()
    victim = "radiance-q27"
    prints[victim] = _lane_print(victim, near_full=str(_lane_ctx(victim) + 1))
    diags, _ = _run_gate(tmp_path, prints)
    assert any(victim in d for d in diags), (
        f"C01 AC6 tooth: a planted near-full figure ({_lane_ctx(victim) + 1}) on {victim} "
        f"passed — the per-lane resolver is not read: {diags}"
    )


# --- C05: parse honesty, the band, the two witnesses, the block surface -------


def test_c05_fractional_m_parses_exactly_and_fn_verdict_stays_honest(tmp_path):
    """C05 AC1: 4.7 parses 4.7 (not 7), 4.2 parses 4.2, 8.0 parses 8.0 and
    PASSES; the fn verdict on 4.7 is UNCHANGED (still a refusal, 4.7 < 8) and
    the diagnostic must carry the log's own figure — no verdict may print a
    figure the log did not carry (the truncation the whole chunk exists to
    kill). Designed-red until C05 rewires _M_RE."""
    m = G._M_RE.search("kv: the pool backs 52% of the worst case ... 4.7 full-length sessions")
    assert m and float(m.group(1)) == 4.7, f"4.7 parsed as {m.group(1) if m else None!r} — fractional M unread"
    m2 = G._M_RE.search("... 4.2 full-length sessions")
    assert m2 and float(m2.group(1)) == 4.2, f"4.2 parsed as {m2.group(1) if m2 else None!r}"
    prints = _complete_prints()
    prints[G.FN_LANE] = _lane_print(G.FN_LANE, pool_m="4.7")
    diags, _ = _run_gate(tmp_path, prints)
    fn_refusals = [d for d in diags if d.startswith(G.FN_LANE)]
    assert fn_refusals, f"the 4.7 fn print must still refuse (4.7 < 8): {diags}"
    assert any("4.7" in d for d in fn_refusals), (
        f"C05 AC1: the refusal must quote the log's own 4.7, not a truncated read: {fn_refusals}"
    )
    passing = _complete_prints()
    passing["radiance-q27"] = _lane_print("radiance-q27", pool_m="8.0")
    diags2, _ = _run_gate(tmp_path, passing)
    assert not any(d.startswith("radiance-q27") for d in diags2), \
        f"an 8.0 print meets the bar 8 and must pass: {diags2}"


def test_c05_band_cannot_weaken_the_non_band_lanes(tmp_path):
    """C05 AC2: for every lane OUTSIDE the band map — the five originals AND
    radiance-i4r — an M BELOW THAT LANE'S OWN BAR produces a refusal naming the
    lane (6.5 under the 8-bar lanes; 2.5 under radiance-i4r's 4-bar since
    [2026-12-05 D35: the capacity cap — the plant derives bar-1.5 per lane so
    the sub-bar class is tested at every bar]; 1.5 under i4r's 3-bar since
    [2026-12-06 cf-161 D37]), and a print AT THAT LANE'S OWN
    BAR passes (8 for the five fallback lanes; 4 for radiance-i4r — era: 12 at
    D24, 20 at D26, 8 at D34 — 3 since [2026-12-06 cf-161 D37] — the bar always
    follows the env, D-16) for
    radiance-i4r. radiance-i4r
    gets no band: the boot print adjudicates it (D13); a sub-bar print refuses
    exactly like fn's. The i4r arms green at
    C03+C05; the five originals' arms are green today (the band must not
    change their behavior at all)."""
    for lane in [l for l in G.LANES if l not in getattr(G, "ACCEPTED_SHORTFALL", {})]:
        bar = int(R.I4R_MAX_NUM_SEQS) if lane == R.I4R_APP_NAME else int(R.MAX_NUM_SEQS_DEFAULT)
        prints = _complete_prints()
        prints[lane] = _lane_print(lane, pool_m=f"{bar - 1.5:.1f}")
        diags, warnings = _run_gate(tmp_path, prints)
        assert any(d.startswith(lane) for d in diags), \
            f"C05 AC2: {lane} at {bar - 1.5:.1f} below its own bar {bar} ({R.MAX_NUM_SEQS_DEFAULT} for the fallback lanes; {R.I4R_MAX_NUM_SEQS} for radiance-i4r — D35 capacity cap, 3 since the D37 cap step; era 12/20/8 in the docstring) must REFUSE (band consulted implicitly?): {diags}"  # era list lives in the docstring: 12 D24 / 20 D26 / 8 D34 / 4 D35 / 3 D37
        assert not any(lane in w and "shortfall" in w.lower() for w in warnings), \
            f"C05 AC2: an unruled lane got a shortfall warning: {warnings}"
    i4r_pass = _complete_prints()
    i4r_pass[R.I4R_APP_NAME] = _lane_print(R.I4R_APP_NAME)  # default rides the lane's bar (3 since [2026-12-06 D37]; era 12/20/8/4), AT it
    diags, _ = _run_gate(tmp_path, i4r_pass)
    assert not any(d.startswith(R.I4R_APP_NAME) for d in diags), \
        f"C05 AC2: radiance-i4r's default print ({R.I4R_MAX_NUM_SEQS} — the lane's own bar, re-authored below the fallback since [2026-12-05 D35] and capped to 3 by [2026-12-06 D37]; era: 12 D24, 20 D26, 8 D34, 4 D35) must pass like any lane's (fractional coverage: AC1's q27 arm): {diags}"


def test_c05_band_directions_all_four(tmp_path):
    """C05 AC3, the ruled lane (radiance-long-context, floor 4): with the bar
    at 8 — 6.5 → NAMED warning (lane + ruling date + raw line), NO refusal;
    3 → refusal naming floor and bar; 8.0 → no shortfall warning at all; and
    the map-consultation-is-never-implicit arm runs on the plain lane above.
    Designed-red until C04 lands the lane and C05 the band.
    [2026-12-05 owner ruling D35, dated: the capacity cap authored the lane's
    seqs at 4, so its bar RESOLVES TO 4 (D-16) — floor == bar and the G2
    in-band window [floor, bar) is EMPTY: the warning class is unreachable
    while the cap stands, and the leg branches on the derived bar instead of
    the shipped digits. Below-floor refuses (names floor and bar); exactly-at-
    bar is clean; 6.5 now rides ABOVE the bar — clean, no warning (the closed
    window is the ruling, not a lost tooth: the map key and floor stay).]
    [2026-12-06 cf-161 D37, dated: the cap steps to 3 and the floor follows
    the cap to 3 (DECISIONS D37 addendum — floor-4 is the bar-8 era record,
    2026-11-30..2026-12-05) — the bar==floor closed form returns at 3/3; the
    below-bar refuse plant re-forges 3 -> 2.9 (an M of 3 is AT the new bar,
    a pass, not a refusal), and the refusal keeps naming the floor and the
    bar, both 3.]"""
    band = getattr(G, "ACCEPTED_SHORTFALL", None)
    assert band is not None, "C05: ACCEPTED_SHORTFALL has not landed (designed-red naming C05-dev)"
    lane = R.LONGCTX_APP_NAME
    assert set(band) == {lane}, f"band key set is {sorted(band)}, want exactly [{lane}]"
    floor, ruling = band[lane]
    assert floor == 3 and "2026-11-30" in ruling, \
        f"the ruled entry moved: floor {floor}, ruling {ruling!r} (G2, 2026-11-30; " \
        f"floor 3 since the D37 cap step — follows the env, D37 addendum)"
    bar = int(R.LONGCTX_MAX_NUM_SEQS)  # [D35]: derived, never the shipped 8 digit

    prints = _complete_prints()
    prints[lane] = _lane_print(lane, pool_m="6.5")
    diags, warnings = _run_gate(tmp_path, prints)
    if bar > floor:
        assert not any(d.startswith(lane) for d in diags), \
            f"C05 AC3: in-band M=6.5 must NOT refuse: {diags}"
        assert any(w.startswith(lane) and "2026-11-30" in w and "6.5" in w for w in warnings), \
            f"C05 AC3: no warning naming lane+ruling+raw line: {warnings}"
    else:
        assert not any(d.startswith(lane) for d in diags), \
            f"C05 AC3 (D35 window closed): 6.5 >= bar {bar} must NOT refuse: {diags}"
        assert not any(w.startswith(lane) and "shortfall" in w.lower() for w in warnings), \
            f"C05 AC3 (D35 window closed): bar == floor {floor} — the warning class is " \
            f"unreachable, a shortfall warning here means the map was consulted implicitly: {warnings}"

    prints = _complete_prints()
    # [2026-12-06 cf-161 D37]: the plant sits STRICTLY below the new bar/floor
    # 3 (the pre-D37 3 was below-floor 4; 3 itself is now AT the bar — a pass).
    prints[lane] = _lane_print(lane, pool_m="2.9")
    diags, _ = _run_gate(tmp_path, prints)
    assert any(d.startswith(lane) and str(floor) in d and str(bar) in d for d in diags), \
        f"C05 AC3: M=2.9 must refuse naming the floor {floor} and the bar {bar}: {diags}"

    prints = _complete_prints()
    prints[lane] = _lane_print(lane, pool_m=str(bar))
    diags, warnings = _run_gate(tmp_path, prints)
    assert not any(d.startswith(lane) for d in diags) \
        and not any(w.startswith(lane) and "shortfall" in w.lower() for w in warnings), \
        f"C05 AC3: at the bar ({bar}, derived per D35) there must be NO shortfall warning: {diags} {warnings}"


def test_c05_rope_witness_is_positive_both_ways(tmp_path):
    """C05 AC4: the rope witness separates the two flash siblings and is a
    positive marker in BOTH directions (absence of a line is never a pass,
    D49): long-context without the rope line refuses; any of the other six
    printing a rope line refuses (a rope byte leaking between siblings is
    exactly what only a per-lane witness can catch); a missing ITEM10
    refuses. Designed-red until C05 lands the witness.
    [2026-12-13 owner ruling D-P41, dated — the expected set: the fleet now
    ships TWO rope authors, radiance-long-context and radiance-flash-tp1
    (yarn:2 by ruling — the "other six" above was the seven-lane era). The
    third leg below drives the NEW authoring sibling from the NO_ROPE side:
    once the C12 bytes land, a flash-TP1 print claiming NO_ROPE must refuse
    (its authored block carries the rope channel). DESIGNED-RED naming C12
    until the reconfig lands — before it the lane authors nothing and the
    print is honest.]"""
    lc = R.LONGCTX_APP_NAME
    prints = _complete_prints()
    prints[lc] = _lane_print(lc, rope=False)
    diags, _ = _run_gate(tmp_path, prints)
    assert any(d.startswith(lc) and "ROPE" in d.upper() for d in diags), \
        f"C05 AC4: the depth lane without its rope line must refuse: {diags}"
    prints = _complete_prints()
    prints[G.FN_LANE] = _lane_print(G.FN_LANE, rope=True)
    diags, _ = _run_gate(tmp_path, prints)
    assert any(d.startswith(G.FN_LANE) and "ROPE" in d.upper() for d in diags), \
        f"C05 AC4: a rope line on a native-window lane must refuse (byte leak class): {diags}"
    # [2026-12-13 D-P41, dated: the second rope author's direction — designed-red naming
    # C12 until radiance-flash-tp1 authors yarn:2 (its NO_ROPE plant is the shape the
    # witness exists to catch once the ruling's byte lands).]
    prints = _complete_prints()
    prints[R.FLASH_TP1_APP_NAME] = _lane_print(R.FLASH_TP1_APP_NAME, rope=False)
    diags, _ = _run_gate(tmp_path, prints)
    assert any(d.startswith(R.FLASH_TP1_APP_NAME) and "ROPE" in d.upper() for d in diags), \
        (f"D-P41: the flash-TP1 lane prints NO_ROPE — designed-red naming C12 while the "
         f"lane still authors no rope byte; a refusal required once it does: {diags}")
    prints = _complete_prints()
    prints["radiance-q27"] = _lane_print("radiance-q27", with_items_10_11=False)
    diags, _ = _run_gate(tmp_path, prints)
    assert any(d.startswith("radiance-q27") for d in diags), \
        f"C05 AC4: a print missing ITEM10 must refuse (absence is not a pass): {diags}"


def test_c05_pin_witness_reports_and_missing_item_refuses(tmp_path):
    """C05 AC5: the RLIMIT_MEMLOCK line is captured per lane and lands as an
    OWNER-READ warning quoting the line (the D6/D18 owner node leg is why the
    witness reports and never decides); a missing ITEM11 is a refusal.
    Designed-red until C05."""
    prints = _complete_prints()
    victim = "radiance"
    prints[victim] = _lane_print(victim, pin_warn=True)
    diags, warnings = _run_gate(tmp_path, prints)
    assert not any(d.startswith(victim) for d in diags), \
        f"C05 AC5: the pin witness must never refuse: {diags}"
    assert any(w.startswith(victim) and "RLIMIT_MEMLOCK" in w for w in warnings), \
        f"C05 AC5: no owner-read warning quoting the line: {warnings}"
    prints = _complete_prints()
    lines = prints[victim].splitlines()
    prints[victim] = "\n".join(l for l in lines if not l.startswith("ITEM11")) + "\n"
    diags, _ = _run_gate(tmp_path, prints)
    assert any(d.startswith(victim) for d in diags), \
        f"C05 AC5: a print missing ITEM11 must refuse (D49): {diags}"


def test_c05_no_predicted_or_derived_figure_reaches_any_output(tmp_path):
    """C05 AC6: the D13 predictions (M ~4.2, 8.24 GiB) and the ruled fallback
    VALUE (i6r) are DECISIONS prose, never gate output. Run the widest output
    surface (fn refusal + the band warning + the pin warning) and sweep every
    produced string; the empty-logs refusal stays too (absence is not a
    pass)."""
    band = getattr(G, "ACCEPTED_SHORTFALL", None)
    band_present = band is not None
    # [2026-12-05 owner ruling D35, dated: the cap put the lane's bar AT the
    # band floor, so the in-band M class is EMPTY and the shortfall warning —
    # the only verdict string embedding the G2 prose — is unreachable while the
    # cap stands. The leg keeps its D49 non-vacuity law on the outputs the
    # current tree CAN produce (fn refusal + pin warning); the in-band producer
    # and its prose assert stay wired behind the window test — a future seqs
    # re-rule wakes them automatically.]
    # [2026-12-06 cf-161 D37, dated: the floor followed the cap to 3 (D37
    # addendum), so the window is still CLOSED at bar==floor==3 and this leg
    # runs the same window-closed non-vacuity arms as in D35.]
    window_open = band_present and int(R.LONGCTX_MAX_NUM_SEQS) > band[R.LONGCTX_APP_NAME][0]
    prints = _complete_prints()
    prints[G.FN_LANE] = _lane_print(G.FN_LANE, pool_m="4.7")
    if band_present:
        # C05 fix round MAJOR-1 (2026-12-01, review-proven): plant 6.5 so the
        # band warning — the ONLY verdict string embedding the ruling prose —
        # is actually produced during the sweep its docstring claims covers it.
        # [D35: only while the window is open; closed, the lane prints at its
        # bar with the pin warning so the sweep still sees a warning line.]
        m = "6.5" if window_open else str(int(R.LONGCTX_MAX_NUM_SEQS))
        prints[R.LONGCTX_APP_NAME] = _lane_print(R.LONGCTX_APP_NAME, pool_m=m, pin_warn=True)
    diags, warnings = _run_gate(tmp_path, prints)
    if band_present and window_open:
        # Round-2 MAJOR close (2026-12-01, reviewer recipe verbatim): D49 applied
        # to the leg itself — absence of the policed string is not a pass.
        assert any(w.startswith(R.LONGCTX_APP_NAME) and "shortfall" in w.lower() for w in warnings), \
            "C05 AC6: the band warning was not produced — the hygiene sweep is vacuous"
    elif band_present:
        # [D35 window-closed form of the same non-vacuity law]: the sweep must
        # still see BOTH verdict classes it can reach — a refusal (fn 4.7 < 8)
        # and a warning naming the band lane (the pin warning).
        assert any(d.startswith(G.FN_LANE) for d in diags), \
            "C05 AC6 (D35): no refusal produced — the hygiene sweep is vacuous"
        assert any(w.startswith(R.LONGCTX_APP_NAME) for w in warnings), \
            "C05 AC6 (D35): no warning naming the band lane produced — the hygiene " \
            "sweep is vacuous (the in-band class is unreachable per D35; the pin " \
            "warning stands in, absence of BOTH classes is not a pass)"
    blob = "\n".join(diags + warnings)
    for banned in ("4.2", "8.24", R.I4R_KV_FALLBACK, R.Q27_I4R_KV_FALLBACK):
        assert banned not in blob, \
            f"C05 AC6: predicted/fallback figure {banned!r} in gate output: {blob}"
    empty_dir = Path(tempfile.mkdtemp(prefix="rad-gate-empty-"))
    diags_empty, _ = G.gate(empty_dir)
    assert diags_empty, "the gate must still refuse when the logs dir holds nothing"


def test_c05_block_surface_nine_lanes_both_ctx_and_both_items():
    """C05 AC7: the block enumerates the ruled lanes, spells ALL THREE context
    figures across the fleet (262144 seven times, 524288 once, 1048576 THREE times
    — the q435 TP1 + the cf-255 Swift PAIR all at the native 1M window — the
    proof the per-lane authority never collapsed back to uniform), emits BOTH new
    witness items, keeps the smoke loop fn-only, and still never writes
    under evidence/. Designed-red across C03/C04/C05, green at C05 close.
    [2026-12-12 cf-255, dated: 9 -> 11 spec lines — the Swift PAIR's two parked
    lanes join the enumeration (the gate's job is their log absence too, D49);
    the 1048576 seat grows one -> three (q435 TP1 + both Swift members share the
    native 1M window), the family figure stays seven and 524288 stays exactly
    once. The function name keeps its era spelling (test-inventory citation
    stability); the counts below are the live truth.]
    [2026-12-13 owner rulings D-P39/D-P41 (cf-205 C12), dated: the census moves —
    flash-TP1 joins the 524288 seat (yarn:2, D-P41) and q435-TP2 joins the native
    1M (D-P39): family figure FIVE, 524288 TWICE, 1048576 FOUR. Block and table
    are both test-surface, so this leg is green at the re-pin, not dev-gated.]"""
    block = G.RECEIPT_COMMAND_BLOCK
    for lane in (*G.LANES, R.I4R_APP_NAME, R.LONGCTX_APP_NAME):
        assert f'"{lane}|' in block, f"C05 AC7: the block does not enumerate {lane}"
    # [2026-12-05 cf-161 D36, dated — the ctx census DERIVED, the held-band
    # digit needles retired]: this leg used to SELECT the spec lines through
    # "|110|"/"|24|" literals — the 24Gi needle died at D27 and the last
    # "|110|" spec line died at D36 (radiance-i4r and radiance-long-context
    # both ride ruled 120 pairs now), so the era filter starved the census it
    # claimed to read. The law is what the docstring always spelled: parse
    # EVERY name|held|id|ctx line, then count ctx figures across every lane.
    # [2026-12-08 cf-161 D40, dated: 7 -> 8 lines, and a THIRD ctx figure — the
    # eighth lane's native 1048576 (the family's second ctx divergence). The
    # census stays an exact count: family figure six times, 524288 once, 1048576
    # once — each divergence spelled EXACTLY once, never a fleet collapse.]
    # [2026-12-10 cf-161 D55, dated: 8 -> 9 lines — the q435 TP2 sibling takes the
    # FAMILY figure (its trio ctx is the family 262144), so the census reads the
    # family figure SEVEN times; the two divergence figures keep EXACTLY-once seats.]
    # [2026-12-12 cf-255, dated: 9 -> 11 lines — the Swift PAIR's two parked lanes
    # join at the native 1048576 window (the owner's 1M-on-both ruling), so the
    # 1048576 seat reads THREE (q435 TP1 + swift + swift-tp2); the family figure
    # stays seven and 524288 stays exactly once.]
    spec_lines = [ln for ln in block.splitlines() if _rx.match(r'\s*"[a-z0-9-]+\|\d+\|', ln)]
    assert len(spec_lines) == 11, (
        f"C05 AC7: the block spells {len(spec_lines)} name|held|id|ctx spec lines, want "
        "EXACTLY 11 — the census walker reads every lane, never a band-digit subset")
    ctxs = [_rx.match(r"\s*(\d+)", ln.split("|")[3]).group(1) for ln in spec_lines]
    # [2026-12-13 cf-205 C12 (D-P39/D-P41), dated: FIVE family, 524288 TWICE
    # (long-context D18 + flash-TP1 yarn:2), 1048576 FOUR (q435 TP1, q435-TP2
    # by D-P39, the Swift PAIR by cf-255) — every divergence spelled, the
    # seven/one/three cf-255-era count is record.]
    assert ctxs.count(str(R.FULL_PROFILE["--max-model-len"])) == 5 \
        and ctxs.count(str(R.LONGCTX_CTX)) == 2 \
        and ctxs.count(str(R.Q435_CTX)) == 4, \
        f"C05 AC7: ctx census {sorted(ctxs)}, want the family figure five times, the 524288 " \
        f"TWICE and the 1048576 FOUR times (q435 TP1 + q435-TP2 by D-P39 + the Swift PAIR) — " \
        f"every ctx divergence spelled, never a fleet collapse"
    assert "ITEM10" in block and "ITEM11" in block, "C05 AC7: the witness item lines are absent"
    assert "NO_ROPE" in block, "C05 AC7: the block must EMIT the explicit NO_ROPE marker when absent"
    assert 'if [ "$name" = "radiance" ]' in block, "C05 AC7/D9(b): the smoke stays fn-only"
    for ln in block.splitlines():
        if "evidence/" in ln:
            assert ln.lstrip().startswith("#"), f"a block line writes into evidence/: {ln!r}"
