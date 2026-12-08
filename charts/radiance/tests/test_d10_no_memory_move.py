"""D10 (bug-radiance-27b-context-window 2026-11-23, coord-note): NO memory
value changes anywhere in this ticket.

C02 moves the four per-lane RADIANCE_MAX_MODEL_LEN env entries (the context
bound) and nothing else; the held 24Gi/110Gi pairs stay print-gated by
D7 / cf-143 D28(6) / cf-144 P11 — memory moves only on a contradicting
print, never pre-emptively (F2's arithmetic closed the sizing question, so
nothing pre-empts those prints). This leg pins the memory VALUES in the
values file — the edit site, so a later "helpful" re-pin is caught here
rather than trusted — for ALL FIVE lanes, and it is green pre- and
post-C02 (C02 does not touch it). The existing render-side legs (fn
110Gi in test_serve_args/test_render, the resting lanes' pairs in
test_resting_lanes, q27 24Gi in test_q27_lane) pin the rendered half;
this one pins the authored scalars the render splices from.

[2026-11-feat-radiance-fp8v4-lane D-16/D10 — dated annotation, the law is
unchanged]: the fifth lane joined the HELD set at 24Gi, designed-red until
the block lands; no memory value moves anywhere. Its seqs-5 checkpoint-slot
shrink note (RESEARCH §2.7: ~4.5 GiB host slack appears on the 27b lanes at
seqs 5) is CLOSED history by the cf-161 re-anchor — the authored-5 never
landed on this branch, every lane rides the fallback 8 (slot math unchanged).
[2026-12-02: superseded for radiance-i4r alone by the admission ruling — D24 —
that lane rides 12 then, 20 since [2026-12-03, D26], and its slot math follows
its own seqs; no memory value moves.]

[2026-12-03 human **D27 — THE OWNED EXCEPTION PATH, dated authority**: the
q27 TRIO (radiance-q27, -q27-tp2, -q27-i4r) moves 24Gi -> 40Gi (request==
limit) with the tier flip 4096 -> 16384 — owner-ruled (option B of the D26
hold, DECISIONS D27). This is the law's OWN owner-gated band-move path, not a
violation: the D10 rule bars an agent moving a memory value, and the owner
ruled this move with its printed-budget pricing (28-32 GiB inside 40, boot
print adjudicates under D28(6)/D30). The pins below DERIVE the new pairs from
Q9_PAIR_TABLE — a leg that still demanded 24Gi would be the pass-on-stale
class; the 110Gi-class rows stay unmoved and the no-helpful-re-pin teeth bite
every UNRULED byte exactly as before.]
[2026-12-05 human **D32/D33 — THE OWNED BAND MOVE RIDES THE SAME PATH, dated
authority**: radiance-i4r ALONE moves 110Gi -> 120Gi (request==limit) with the
RAM-ngram placement ruling — owner-gated (shape (a′): the PLE table 47.68 GiB
resident prices runtime anon ~111 GiB, so the >=4 GiB PIN law makes 120
MANDATORY and 110 would OOM-class the pod; boot print adjudicates under
D28(6)/D30). This is the law's OWN owner-gated path again — the D27 trio
rider's shape, one lane, priced by its PIN law, no agent discretion. The pins
DERIVE the new pair from R.I4R_MEMORY (HELD_MEMORY below — one source); a leg
still demanding 110 for i4r would be the pass-on-stale class. Every OTHER
lane's row, fn's 110 scalar leg, and all no-helpful-re-pin teeth bite exactly
as before.]
[2026-12-05 human **D36 — THE OWNED BAND MOVE RIDES THE SAME PATH AGAIN, dated
authority**: radiance-long-context ALONE moves 110Gi -> 120Gi (request==limit)
with the RAM-ngram placement ruling on the lane that BOOTS (DECISIONS D36,
owner CHOICE D36-A: the ram-era printed pin ~= 93.8 GiB already PASSES the
>= 4 GiB PIN law at 110 with 16.2 GiB of slack — the move to 120 is the owner's
CHOICE for symmetry with the resting i4r lane and seqs headroom to ~24, not
arithmetic; boot print adjudicates under D28(6)/D30). The D33 rider's shape
again — one lane, owner-priced, no agent discretion. The pins DERIVE the pair
from R.LONGCTX_MEMORY (one source); a leg still demanding 110 for this lane
would be the pass-on-stale class. Every OTHER lane's row, fn's 110 scalar leg,
and all no-helpful-re-pin teeth bite exactly as before.]
[2026-12-07 human **cf-161 D39-B — THE OWNED SPLIT, dated authority**: the
radiance-q27 pair moves request-side ONLY — 40Gi -> 20Gi requests beside the
held 40Gi limit (owner "Do 20GB", DECISIONS D39; the live pod had run a manual
10Gi/40Gi Burstable shape, the ruling prices the reservation face). The D27
rider's path again — owner-gated, no agent discretion — with one new shape: the
pair is NOT uniform, so this leg pins each SIDE against the pair table's own
column ([0]/[1] from Q9_PAIR_TABLE, the single source; radiance-q27-i4r's row
joined the table here, the MEMORY-constant completion retires for it alone).
SCOPE AMENDMENT (DECISIONS D39, owner 2026-12-07): -q27-tp2 and -q27-i4r take
the same split in a follow-on DEV micro-lane — their cells stay at today's
bytes here and re-pin on the next test-lane touch. [2026-12-07 TEST-micro,
dated: LANDED — the micro's values bytes and the table cells moved together,
so these two ids now read radiance-q27-tp2-20Gi-40Gi and
radiance-q27-i4r-20Gi-40Gi by DERIVATION, no literal here.] Every OTHER lane's
row, fn's 110 scalar leg, and all no-helpful-re-pin teeth bite exactly as
before.]
[cf-161 C03 re-freeze, dated: the rebased fifth lane radiance-q27-i4r keeps
the 24Gi band — the D10 law carries verbatim across the rebase; its leg is
designed-red naming C03 until the block lands.]

[2026-11-28 cf-160 batched Q9 — OWNER OVERRIDE of the D7/D10 boot-print
default FOR THIS TICKET ONLY: the pairs re-pin NOW against the 150 GB
premise (C02's table), receipt-gated by the U-1 print. The table's NUMBERS
are identical to the held figures — fn 110/110 RE-DERIVED (not inherited),
flash-TP1 110/110, q27 24/24, q27-TP2 24/24 — so what moves is the
justification, not the bytes, and this values-file pin stays as the drift
bar of the Q9 table itself. R.SERVICE_VALUES is the GPU file since C02: the
four relocated legs read the new home (designed-red naming C02 until the
lane subtrees land); the fifth stays designed-red naming C03 (the rebased
i4r lane).]
"""

from __future__ import annotations

import pytest
import yaml

import radiance_testlib as R

# The pair table (cf-160 Q9; the D10/D7 era name HELD_MEMORY survives as the
# leg's identity): fn + flash-TP1 hold the 110Gi working-set class, the 27b
# lanes their RULED band ([2026-12-03 D27: 40Gi, was the 24Gi era; [2026-12-07
# D39-B, dated: the values below are (requests, limits) PAIRS now — q27's row
# is the owner-ruled 20Gi/40Gi split, the uniform rows still pin request==limit
# through equal columns.]]). Values
# match R.Q9_PAIR_TABLE — the SINGLE source; a
# divergence here reddens the Q9 conformance legs, this dict no longer
# duplicates it for the four relocated lanes. The rebased q27-i4r lane holds
# the 24Gi band with its q27-TP2 sibling (D-4 carries); the rework-round flash
# i4r lane mirrors fn's 110Gi (D12 — same pack, pool and posture). [2026-12-05
# D33, dated: that mirroring STANDS as the labeled record of the rework round —
# the owner RAM-ngram ruling moved the i4r band 110Gi -> 120Gi (DECISIONS
# D32/D33, PIN-law pricing ~111 GiB runtime anon makes 120 mandatory); the
# dict below DERIVES the lane's pair from R.I4R_MEMORY, so the current truth
# flows with the constant and this sentence is era from this wave on.]
HELD_MEMORY = dict(R.Q9_PAIR_TABLE)
# [2026-12-07 cf-161 D39-B, dated — pair form, per-side pinning: the dict's
# values are now the ruled (requests, limits) PAIRS, not one held scalar. The
# q27 row is the fleet's first owner-ruled SPLIT (20Gi/40Gi, "Do 20GB"); the
# uniform rows still express request==limit, so the leg's drift teeth bite
# exactly as before on every unruled byte. radiance-q27-i4r completes through
# the table now (its row joined it at D39 — the constant override retired);
# the two 120Gi lanes complete from their own MEMORY constants as before,
# pair-shaped. SCOPE AMENDMENT (DECISIONS D39, owner 2026-12-07): -tp2 and
# -i4r take the same split via a follow-on DEV micro-lane — the table cells
# and the guard twins re-pin on the next test-lane touch. [2026-12-07
# TEST-micro, dated: LANDED — the cells, the guard twins (roster T2,
# relocation p4) and the c05 pair arm re-pinned on this touch together.]]
HELD_MEMORY[R.I4R_APP_NAME] = (R.I4R_MEMORY, R.I4R_MEMORY)
# C04's depth lane mirrors fn's 110Gi band too (D12: same pack, pool, posture —
# the doubled window changes what the context COSTS, not the admitted band).
# [2026-12-05 D36, dated: that mirroring STANDS as the labeled D12 record — the
# owner RAM-ngram ruling moved this lane's band 110Gi -> 120Gi (DECISIONS D36,
# CHOICE D36-A — the D33 i4r shape); the dict below DERIVES the pair from
# R.LONGCTX_MEMORY, so the current truth flows with the constant and this
# sentence is era from this wave on.]
HELD_MEMORY[R.LONGCTX_APP_NAME] = (R.LONGCTX_MEMORY, R.LONGCTX_MEMORY)


def _lane_app(name: str) -> dict:
    svc = yaml.safe_load(R.SERVICE_VALUES.read_text())
    block = svc.get(name)
    assert isinstance(block, dict), f"D10/cf-160 C02: no top-level {name}: block in the gpu service values"
    return block.get("app-template") or {}


@pytest.mark.parametrize(
    "lane,pair", sorted(HELD_MEMORY.items()),
    # Tuple values lose pytest's readable id (the old [lane-40Gi] shape came
    # from the scalar); the ids keep the leg's cross-handoff naming stable.
    ids=[f"{lane}-{req}-{lim}" for lane, (req, lim) in sorted(HELD_MEMORY.items())])
def test_d10_held_memory_pair_is_unmoved_in_the_values_file(lane, pair):
    """Q9 pair pin (era: D10 held memory): the authored resource pair equals
    the re-pin table on BOTH maps — each side against its OWN column. Under
    cf-160 the justification moved (150 GB premise, receipt-gated), the numbers
    did not; a later un-ruled re-pin reddens this leg in the values file before
    it ever reaches the render. U-1's allocatable print materially below premise
    sends the table back via NEEDS_INFO — a test-session edit, never a dev
    value tweak past this bar.
    [2026-12-07 cf-161 D39-B, dated: "both maps equal" was the Guaranteed-era
    spelling of the law; the owner ruling B split made it false for q27 (the
    20Gi/40Gi pair IS the ruled shape there), so the leg pins per side from
    the pair table — same drift coverage, and a split moved without a ruling
    reddens exactly the side that moved.]"""
    app = _lane_app(lane)
    cont = (((app.get("controllers") or {}).get("radiance") or {}).get("containers") or {}).get("radiance") or {}
    res = cont.get("resources") or {}
    req_want, lim_want = pair
    for side, mem in (("requests", req_want), ("limits", lim_want)):
        got = (res.get(side) or {}).get("memory")
        assert got == mem, (
            f"cf-160 Q9/D10: {lane} resources.{side}.memory is {got!r}, want the table's {mem!r} — "
            "the pairs move only by the batched Q9 ruling riding the U-1 receipt (D7/D10 boot-print "
            "law stands for every OTHER wave; cf-143 D28(6)/cf-144 P11; [2026-12-07 D39-B] the q27 "
            "request face is owner-ruled 20Gi beside its 40Gi limit — a split pair, not drift). The "
            "context figure (RADIANCE_MAX_MODEL_LEN) is the bug ticket's own print-gated lever"
        )


def test_d10_fn_guaranteed_memory_scalar_is_the_held_110():
    """D10 (Q9-annotated 2026-11-28): fn's block scalar is the 110 — RE-DERIVED
    against the 150 GB premise by batched Q9 (the value matches the old P11 held
    figure; the receipt-gate moved from a boot print to the U-1 allocatable
    print). The render-side legs splice from it — pinning the scalar pins the
    whole chain, source to render."""
    app = _lane_app("radiance")
    got = app.get("guaranteedMemoryGi")
    assert got == R.SCALARS["guaranteedMemoryGi"] == 110, (
        f"D10: radiance-block app-template.guaranteedMemoryGi is {got!r}, want the held "
        "110 (P11; the DOWN re-pin is post-boot, print-gated) — the context move does not "
        "pre-empt that print"
    )
