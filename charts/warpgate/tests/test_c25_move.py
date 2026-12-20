# C25 — the eight `services/gpu/prod` AD-252 templates move into the merged
# chart's tokenProxy role (owner directive 3, D-U): the move legs the
# chunk's Tests list names, plus AC2's per-seat object set and AC3's
# identity harness against the frozen PRE-move baseline.
#
# Contract summary (chunks/C25.md ACs):
#   AC1  services/gpu/prod/templates carries no warpgate|mcp-ssh file
#   AC2  each proxy seat renders its OWN four objects and none of its twin's
#   AC3  {kind, name, namespace} + data-carrying fields identical to HEAD
#        for all eight objects (fixtures: fixtures/c25_baseline/)
#   AC4  the two warpgate-mcp-*-key legs read from their seat blocks; no
#        top-level leg remains; the pair still names the bastion seat's
#        `-mcp-key` item (one item, two readers)
#   AC5  the placeholder census is unchanged at the published 62
#   AC7  no leg key renamed, no Secret name changed (the identity fixture
#        grades both — names and keys are IN the projection)
#
# Red posture: DESIGNED RED until C25 dev lands the move — today the eight
# objects render from the umbrella, not the chart, and the two legs sit at
# the custom-values top level. The fixture belt and the AC5 census leg are
# green at base and stay pinned.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import shutil
import sys
from pathlib import Path

import pytest
import yaml

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import c25_moved as c25  # noqa: E402

REPO_ROOT = c25.REPO_ROOT
GPU_CV = REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"
RUNBOOK = REPO_ROOT / ".agents" / "notes" / "warpgate-runbook.md"

_ok, _reason = (
    (False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)")
    if shutil.which("helm") is None
    else (True, "")
)
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)

# Built, never spelled: this file lives under charts/, and the t19 census
# greps charts/ for the literal placeholder prefix — a spelled constant
# here would inflate the census the AC5 leg grades.
PH_PREFIX = "<" + "PLACEHOLDER:"

# AC4's injection: a UUID that names no real item — the leg grades that the
# rendered remoteRef.key RESOLVES FROM the seat block, not which value it
# carries (the real placeholder string travels verbatim; AC3 grades that).
TEST_UUID = "c25-test-0000-0000-0000-000000000001"


def _fixture(seat: str) -> dict:
    path = c25.FIXTURE_DIR / f"{seat}.yaml"
    assert path.is_file(), (
        f"C25: baseline fixture {path.relative_to(REPO_ROOT)} missing — run "
        "capture_c25_baseline.py on the pre-move tree (the harness has no "
        "reference without it)"
    )
    return yaml.safe_load(path.read_text())


# --- AC1: the service side is empty ---------------------------------------------------------


def test_service_templates_left_behind():
    """AC1: `ls services/gpu/prod/templates | grep -E 'warpgate|mcp-ssh'`
    has no hits after the move — the service keeps only its values wiring,
    appset.yaml, generic-ingress.yaml and the pre-existing non-AD-252
    objects."""
    hits = sorted(
        p.name
        for p in c25.GPU_TPL.glob("*.yaml")
        if "warpgate" in p.name or "mcp-ssh" in p.name
    )
    assert not hits, (
        f"C25 AC1: services/gpu/prod/templates still carries {hits} — the "
        "eight AD-252 templates have not moved into charts/warpgate"
    )


def test_chart_templates_present():
    """Task A's eight arrivals: the merged chart's templates dir carries the
    moved files (byte-stable move — file names unchanged)."""
    missing = [f for f in c25.TEMPLATE_FILES if not (c25.CHART_TPL / f).is_file()]
    assert not missing, (
        f"C25 task A: charts/warpgate/templates lacks {missing} — the move "
        "has not landed"
    )


# --- AC2: per-seat object set, twin absent ---------------------------------------------------


@pytest.mark.parametrize("seat", sorted(c25.SEAT_OBJECTS))
@_requires_helm
def test_seat_renders_own_four_objects(seat):
    """AC2: the seat renders its own ES + host-key ConfigMap + two netpols,
    and names none of the twin path's objects."""
    docs = c25.render_seat(seat)
    by_kind = {}
    for d in docs:
        by_kind.setdefault(d.get("kind"), []).append(
            (d.get("metadata") or {}).get("name")
        )
    for kind, names in c25.SEAT_OBJECTS[seat].items():
        have = set(by_kind.get(kind, []))
        assert set(names) <= have, (
            f"C25 AC2: seat {seat} renders {sorted(have)} of kind {kind}, "
            f"want at least {sorted(names)}"
        )
    blob = c25.blob(docs)
    for forbidden in c25.TWIN_FORBIDDEN[seat]:
        assert forbidden not in blob, (
            f"C25 AC2: seat {seat}'s render names the twin path's "
            f"{forbidden!r} — the twin's objects leaked into this seat"
        )


# --- AC3: object-for-object identity against the frozen baseline ------------------------------


@pytest.mark.parametrize("seat", sorted(c25.SEAT_OBJECTS))
@_requires_helm
def test_identity_against_baseline(seat):
    """AC3: the moved objects' projection at the seat == the captured
    pre-move umbrella render, field for field (the shared projection in
    c25_moved.py is the single definition of 'identical')."""
    fixture = _fixture(seat)
    docs = c25.select_seat_objects(c25.render_seat(seat), seat)
    errs = c25.ci.diff_reports(fixture["objects"], c25.project_all(docs))
    assert not errs, (
        f"C25 AC3: seat {seat} is NOT identical to its pre-move baseline "
        f"(captured at {fixture['capture']['commit']}):\n"
        + "\n".join(f"  {e}" for e in errs)
    )


def test_baseline_fixtures_complete_and_dated():
    """Green-at-base belt: both fixtures exist, each names its seat and a
    non-empty source commit, and carries exactly the seat's four objects —
    a fixture captured from the POST-move tree would void the contract
    silently, so the capture's own metadata is graded here."""
    for seat in c25.SEAT_OBJECTS:
        fixture = _fixture(seat)
        capture = fixture.get("capture") or {}
        assert capture.get("seat") == seat, (
            f"C25: {seat}.yaml captures seat {capture.get('seat')!r}"
        )
        sha = str(capture.get("commit") or "")
        assert len(sha) >= 7 and all(c in "0123456789abcdef" for c in sha), (
            f"C25: {seat}.yaml carries no source commit ({sha!r})"
        )
        objects = fixture.get("objects") or []
        assert len(objects) == 4, (
            f"C25: {seat}.yaml carries {len(objects)} objects, want the seat's 4"
        )


# --- AC4: the legs live in their seat blocks ---------------------------------------------------


def test_legs_live_in_seat_blocks():
    """AC4: no `<path>-warpgate-mcp-key` key remains at the top level of
    custom-values/gpu; each lives in its proxy seat block, is UUID/
    placeholder-shaped, and is the SAME key (one item, two readers — D-U) as
    the bastion seat's twin leg. Owner ruling 2026-12-20 moved the leg keys
    to `<legPath>-warpgate-<suffix>`; the produced Secret name
    (warpgate-mcp-<path>-key) did NOT move (C21 AC5)."""
    cvv = yaml.safe_load(GPU_CV.read_text()) or {}
    top = cvv.get("bitwardenIds") or {}
    errs = []
    for path in ("dev", "admin"):
        key = f"{path}-warpgate-mcp-key"
        slug = key  # one item, two readers: the same key on both seat blocks
        if key in top:
            errs.append(
                f"AC4: top-level {key} leg survives — C25 moves it "
                f"into warpgate-token-proxy-{path}.bitwardenIds (D-P/D-U)"
            )
        seat_leg = (
            (cvv.get(f"warpgate-token-proxy-{path}") or {}).get("bitwardenIds") or {}
        ).get(key)
        if seat_leg is None:
            errs.append(f"AC4: warpgate-token-proxy-{path} block lacks the {key} leg")
            continue
        s = str(seat_leg)
        if not (s.startswith(PH_PREFIX) or (len(s) == 36 and s.count("-") == 4)):
            errs.append(
                f"AC4: the seat {key} leg {s!r} is neither a UUID nor a {PH_PREFIX} …"
            )
        elif s.startswith(PH_PREFIX) and slug not in s:
            # The slug-inclusion check grades UNFILLED legs only: a filled
            # UUID leg never contains the slug, so the check fired on every
            # handed leg (the 2026-12-20 O-1 hand's shape flaw). Filled legs
            # are graded by the UUID equality below — one item, two readers.
            errs.append(
                f"AC4: the seat {key} leg {s!r} does not name the "
                f"shared PM item {slug!r} — the two readers must "
                "resolve to one item"
            )
        twin = ((cvv.get(f"warpgate-{path}") or {}).get("bitwardenIds") or {}).get(slug)
        if twin is None:
            errs.append(
                f"AC4: the bastion warpgate-{path} block lacks the {slug} twin leg"
            )
        elif str(twin).startswith(PH_PREFIX) and slug not in str(twin):
            errs.append(
                f"AC4: the bastion twin leg {str(twin)!r} does not "
                f"name item {slug!r} — the pair no longer reads one item"
            )
        elif (
            s.startswith(PH_PREFIX) is False
            and len(s) == 36 and s.count("-") == 4
            and isinstance(twin, str)
            and len(twin) == 36 and twin.count("-") == 4
            and s != twin
        ):
            # Both legs filled with UUIDs: "one item, two readers" is the
            # UUID equality itself (the owner's hand records it as the whole
            # guarantee — custom-values' own comment says so).
            errs.append(
                f"AC4: the seat leg {s!r} and the bastion twin {twin!r} "
                f"are different UUIDs — the pair no longer reads one item"
            )
    assert not errs, "C25 AC4:\n" + "\n".join(f"  {e}" for e in errs)


@pytest.mark.parametrize("path", ["dev", "admin"])
@_requires_helm
def test_remote_ref_resolves_from_seat_block(path):
    """AC4's render leg: with a test UUID injected at
    `warpgate-token-proxy-<path>.bitwardenIds.<path>-warpgate-mcp-key`, the
    rendered ES's remoteRef.key RESOLVES FROM THAT SEAT BLOCK — a leg left
    at the umbrella top level cannot reach the chart-level template. The leg
    KEY moved to `<path>-warpgate-mcp-key` (owner ruling 2026-12-20); the
    produced Secret NAME stays `warpgate-mcp-<path>-key` (C21 AC5)."""
    seat = f"warpgate-token-proxy-{path}"
    leg_key = f"{path}-warpgate-mcp-key"
    secret_name = f"warpgate-mcp-{path}-key"

    def mutate(element):
        ids = element.setdefault("bitwardenIds") or {}
        ids[leg_key] = TEST_UUID
        element["bitwardenIds"] = ids

    docs = c25.render_seat(seat, mutate=mutate)
    es = [
        d
        for d in docs
        if d.get("kind") == "ExternalSecret"
        and (d.get("metadata") or {}).get("name") == secret_name
    ]
    assert es, (
        f"C25 AC4: seat {seat} renders no ExternalSecret {secret_name} — the moved "
        "template is not gated on the seat-block leg"
    )
    refs = [
        (i.get("remoteRef") or {}).get("key") for i in (es[0]["spec"].get("data") or [])
    ]
    assert refs == [TEST_UUID], (
        f"C25 AC4: {leg_key} remoteRef keys {refs!r}, want [{TEST_UUID!r}] — "
        f"the leg must resolve from {seat}.bitwardenIds.{leg_key}"
    )


# --- AC5: the placeholder census is unchanged --------------------------------------------------


def test_placeholder_census_unchanged():
    """AC5: the legs moved, none added — the repo census stays at the
    published number (t19's; 33 as re-counted 2026-12-20 after the O-10 hand
    filled the two token-proxy client legs and one services comment mention,
    36 -> 33, following the host-token removal 39 -> 36; __pycache__ excluded
    per FRICTION 2026-12-18 C13: compiled .pyc copies are not sources) and
    the runbook's published number equals the grep's number, never the
    arithmetic one. NOTE: this census grades charts/ — test files included —
    so the prefix stays built (PH_PREFIX), never spelled, in every file under
    it."""
    import subprocess

    census = subprocess.run(
        [
            "grep",
            "-rF",
            PH_PREFIX,
            "charts/",
            "services/",
            "custom-values/",
            "containers/",
            "scripts/",
        ],
        capture_output=True,
        text=True,
        cwd=REPO_ROOT,
    ).stdout
    lines = [l for l in census.splitlines() if l and "__pycache__" not in l]
    assert len(lines) == 33, (
        f"C25 AC5: placeholder census is {len(lines)}, want 33 — a leg was "
        "added, dropped or renamed in transit"
    )
    assert RUNBOOK.is_file(), "C25 AC5: the runbook is missing"
    rb = RUNBOOK.read_text()
    import re

    doc_count = re.search(
        r"[0-9]+ placeholders|placeholders: [0-9]+|[0-9]+ <PLACEHOLDER", rb
    )
    assert doc_count, "C25 AC5: the runbook publishes no placeholder count"
    published = int(re.findall(r"[0-9]+", doc_count.group(0))[0])
    assert published == len(lines), (
        f"C25 AC5: the runbook publishes {published}, the grep counts {len(lines)}"
    )
