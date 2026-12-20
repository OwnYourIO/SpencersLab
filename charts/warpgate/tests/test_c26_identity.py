# C26 AC5 — the seat-identity diff: the front-door move may ONLY delete the
# chart Ingress (plus the scaffold roster's two retired pairs) and add the
# alias Service; every surviving object stays byte-identical under the C24
# projection.
#
# Harness: the fixtures under tests/.../fixtures/c26_baseline were captured
# PRE-move by capture_c26_baseline.py (which refuses once the move lands);
# this file re-renders each seat at the deploy release and diffs through
# c26_identity (shared projection + the named allowed deltas).
#
# Red posture: DESIGNED RED until C26 dev lands — the pre-move tree still
# renders the chart Ingresses (INGRESS-SURVIVES) and the full four-pair
# certificate roster, and carries no alias Service (ALIAS-MISSING).
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import functools
import json
from pathlib import Path

import pytest
import yaml

import c24_identity as ci
import c26_identity as c26

FIXTURE_DIR = c26.FIXTURE_DIR
CHART_DIR = ci.REPO_ROOT / "charts" / "warpgate"


def helm_available():
    import shutil
    ok = shutil.which("helm") is not None
    return ok, "" if ok else "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"


_ok, _reason = helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = (True, "") if list(CHART_DIR.glob("charts/*.tgz")) \
    else (False, "warpgate subcharts missing (run: helm dependency update charts/warpgate)")
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)


def fixture_objects(seat: str) -> list[dict]:
    path = FIXTURE_DIR / f"{seat}.yaml"
    assert path.is_file(), (
        f"C26 AC5: the identity baseline fixture {path.name} is absent — "
        f"capture_c26_baseline.py has not been run (or was run after the "
        f"move landed, which voids the contract)"
    )
    return yaml.safe_load(path.read_text())["objects"]


@functools.lru_cache(maxsize=None)
def _projected(seat: str) -> tuple:
    docs = c26.render_seat(seat, "charts/warpgate")
    return tuple(json.dumps(d, sort_keys=True, default=str)
                 for d in ci.project_all(docs))


def projected(seat: str) -> list[dict]:
    return [json.loads(s) for s in _projected(seat)]


@pytest.mark.parametrize("seat", sorted(c26.SEATS))
@_requires_helm
@_requires_deps
def test_seat_identity_except_the_front_door(seat):
    """AC5: the render minus the allowed delta set must be IDENTICAL to the
    pre-move baseline — removed keys exactly ALLOWED_REMOVED[seat], added
    keys exactly ALLOWED_ADDED[seat], no surviving object changed."""
    errs = c26.identity_diff(fixture_objects(seat), projected(seat), seat)
    assert not errs, (
        f"C26 AC5 ({seat}): the seat render moved outside the allowed delta "
        f"set:\n  " + "\n  ".join(errs)
    )


@_requires_helm
@_requires_deps
def test_bastion_named_objects_survive_unchanged():
    """AC5's named list, graded directly: the CNPG cluster, the seed Job, the
    ssh LoadBalancer with its port split + traffic policy, the SSO config and
    the ES set are present in the post-move render with the same projection
    the fixture froze (the diff leg above covers them; this leg names them so
    a fixture that lost an object entirely cannot pass by subtraction)."""
    for seat in ("warpgate-admin", "warpgate-dev"):
        fx = {(o.get("kind"), o.get("name")) for o in fixture_objects(seat)}
        pr = {(o.get("kind"), o.get("name")) for o in projected(seat)}
        for want in (("Cluster", "warpgate-db"), ("Job", f"gpu-{seat}-seed"),
                     ("Service", f"gpu-{seat}-ssh"),
                     ("ConfigMap", "warpgate-gitops"),
                     ("ExternalSecret", "warpgate-secret"),
                     ("ExternalSecret", "warpgate-db-app")):
            assert want in fx and want in pr, (
                f"C26 AC5 ({seat}): {want} missing from baseline "
                f"({want in fx}) or from the render ({want in pr})"
            )