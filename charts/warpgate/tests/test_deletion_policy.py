# C22 — charts/warpgate: the deletionPolicy path arms the suite lacked.
#
# Contract graded here (chunks/C22.md AC4, D-Q): the served ESO CRD has
# `deletionPolicy` ONLY under `spec.target` — a `spec.deletionPolicy` line
# is silently pruned, so the retired-credential law ("a retired seat must
# not leave a live credential behind") silently does not hold. This suite
# had zero deletionPolicy arms, which is why the pruned declarations in
# secret-warpgate.yaml and secret-db-warpgate.yaml never reddened.
#
# Every ExternalSecret the chart owns must therefore carry
# `target.deletionPolicy == "Delete"` and NO spec-level `deletionPolicy`.
# Falsifier: a plant moving one line back to spec level reddens this arm —
# the reason the arm exists at all is that no arm did.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import pytest

import warpgate_testlib as W

# Per-seat leg overlay, same marking shape as test_pm_store_legs (the legs
# are not what this arm grades, but the render must resolve them).
def _legs(inst: str) -> dict:
    return {f"{inst}-{s}": f"{inst}-mark-{s}"
            for s in ("db", "password", "encryption-key", "api-token",
                      "sso-client-id", "sso-client-secret", "mcp-key")}


_ok, _reason = W.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = W.deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)


def _seat_docs(inst: str) -> list[dict]:
    return W.docs_for(inst, {"bitwardenIds": _legs(inst)})


@_requires_helm
@_requires_deps
def test_deletion_policy_sits_at_target_only():
    """C22 AC4: every chart-owned ExternalSecret of both seats declares
    Delete at spec.target and nothing at spec level — the path the served
    CRD actually prunes against."""
    for inst in ("warpgate-admin", "warpgate-dev"):
        ess = W.find(_seat_docs(inst), "ExternalSecret")
        assert ess, f"C22 AC4: {inst} renders no ExternalSecret — the chart lost its secrets"
        for d in ess:
            name = d["metadata"]["name"]
            spec = d.get("spec") or {}
            assert spec.get("deletionPolicy") is None, (
                f"C22 AC4/D-Q: {inst}/{name} declares deletionPolicy at spec "
                "level — the served CRD prunes it; the retired-credential law "
                "only holds at spec.target"
            )
            target = spec.get("target") or {}
            assert target.get("deletionPolicy") == "Delete", (
                f"C22 AC4: {inst}/{name} target.deletionPolicy "
                f"{target.get('deletionPolicy')!r}, want Delete"
            )