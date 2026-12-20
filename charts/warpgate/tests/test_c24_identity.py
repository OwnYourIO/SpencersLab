# C24 AC3 — the object-for-object identity harness: the chunk's centre of
# gravity (chunks/C24.md AC3 + its Tests list).
#
# Contract: rendering each of the six warpgate seats at the CONSOLIDATED
# charts/warpgate must produce, per seat, an object set identical to the
# pre-consolidation baseline frozen in
# tests/.../fixtures/c24_baseline/ — same kinds, names, namespaces, labels,
# selectors, ports, env, volumes, secret refs (the AC3 field list; the shared
# projection in c24_identity.py is the single definition of "identical"). A
# non-empty diff is a defect: C24's dev brief is byte-stable template bodies,
# and this harness is how the review grades that promise.
#
# The fixtures were captured from the pre-merge tree by
# capture_c24_baseline.py (committed with this suite); the capture records the
# source commit, so a later re-capture is visible in git history.
#
# Red posture: DESIGNED RED until C24 dev lands the merged chart — the
# pre-merge tree renders the bastion chart (or nothing role-gated) at every
# seat, which is a non-empty diff by construction. The fixture-presence leg
# is green at base and stays pinned.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import sys
from pathlib import Path

import pytest
import yaml

sys.path.insert(0, str(Path(__file__).resolve().parent))

import c24_identity as ci  # noqa: E402


def _fixture(seat: str) -> dict:
    path = ci.FIXTURE_DIR / f"{seat}.yaml"
    assert path.is_file(), (
        f"C24: baseline fixture {path.relative_to(ci.REPO_ROOT)} missing — run "
        "capture_c24_baseline.py on the pre-consolidation tree (the harness "
        "has no reference without it)"
    )
    return yaml.safe_load(path.read_text())


@pytest.mark.parametrize("seat", sorted(ci.SEATS))
def test_seat_identity_against_baseline(seat):
    """AC3: the consolidated chart's render of this seat == the captured
    pre-merge render, object for object on the projected fields. The C25
    moved object set AND the C26 front-door delta are excluded from both
    sides (c24_identity.C25_MOVED / C26_DELTA — the pre-C24 baseline never
    carried them and the belt forbids a re-capture; those moves' own
    identity is the C25/C26 harnesses' grade)."""
    fixture = _fixture(seat)
    docs = ci.render_seat(seat, ci.MERGED_CHART)
    errs = ci.diff_reports(
        ci.without_dropped_netpol(
            seat, ci.without_c26_delta(
                seat, ci.without_c25_moved(seat, fixture["objects"]))),
        ci.without_dropped_netpol(
            seat, ci.without_c26_delta(
                seat, ci.without_c25_moved(seat, ci.project_all(docs)))))
    assert not errs, (
        f"C24 AC3: seat {seat!r} is NOT object-for-object identical to its "
        f"pre-merge baseline (captured at {fixture['capture']['commit']}):\n"
        + "\n".join(f"  {e}" for e in errs)
    )


def test_baseline_fixtures_complete_and_dated():
    """Green-at-base belt: all six fixtures exist, each names the seat, the
    pre-merge chart it was captured from, and a non-empty source commit — a
    fixture captured from the POST-merge tree would void the contract
    silently, so the capture's own metadata is graded here."""
    assert ci.FIXTURE_DIR.is_dir(), (
        f"C24: fixture dir {ci.FIXTURE_DIR.relative_to(ci.REPO_ROOT)} missing"
    )
    for seat in ci.SEATS:
        fixture = _fixture(seat)
        capture = fixture.get("capture") or {}
        assert capture.get("seat") == seat, f"C24: {seat}.yaml captures seat {capture.get('seat')!r}"
        assert capture.get("chart") == ci.PRE_MERGE_CHART_BASE[seat], (
            f"C24: {seat}.yaml was captured from {capture.get('chart')!r}, "
            f"want the pre-merge chart {ci.PRE_MERGE_CHART_BASE[seat]!r}"
        )
        sha = str(capture.get("commit") or "")
        assert len(sha) >= 7 and all(c in "0123456789abcdef" for c in sha), (
            f"C24: {seat}.yaml carries no source commit ({sha!r})"
        )
        objects = fixture.get("objects") or []
        assert objects, f"C24: {seat}.yaml captured an empty render"