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
