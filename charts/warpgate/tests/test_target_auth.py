# C18 — charts/warpgate: per-target authentication and the render-time
# guards (chunks/C18.md AC3, AC4). The guard is addendum hard rule 2
# expressed as a build gate: each condition below must FAIL THE RENDER with
# its own named message — a plant that renders is a guard that is not armed.
#
# The falsifier pattern is C09's guard tests: plant via overlay, expect the
# render to fail (W.docs_for raises AssertionError on a helm error).
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import copy
import json

import pytest

import warpgate_testlib as W

_ok, _reason = W.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = W.deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)

CA_PEM = ("-----BEGIN CERTIFICATE-----\n"
          "MIIBfake\n"
          "-----END CERTIFICATE-----\n")
BASE_ACTIVE = {
    "secretBackend": {
        "enabled": True,
        "caPem": CA_PEM,
        "allowedPaths": ["ssh-dev/sign/agent-dev"],
        "role": "dev-warpgate",
        "address": "https://openbao.openbao.svc:8200",
        "tlsSkipVerify": False,
    },
    "gitops": {
        "defaultTargetAuth": {"kind": "publickey"},
        "targets": [
            {"name": "vm-a", "group": "lab", "login": "agent-dev",
             "host": "<PLACEHOLDER: I-5 target>", "roles": ["agents-dev"],
             "auth": {"kind": "certificate", "backend": "openbao-dev",
                      "mount": "ssh-dev", "role": "agent-dev"}},
            {"name": "vm-b", "group": "lab", "login": "agent-dev",
             "host": "<PLACEHOLDER: I-5 target>", "roles": ["agents-dev"]},
        ],
    },
}


def _plant(mutate) -> dict:
    overlay = copy.deepcopy(BASE_ACTIVE)
    mutate(overlay)
    return overlay


def _expect_render_fail(overlay: dict, chunk: str):
    try:
        W.docs_for("warpgate-dev", overlay)
    except AssertionError:
        return  # the guard fired: the render failed, as AC demands
    pytest.fail(
        f"{chunk}: the planted value RENDERED — the guard is not armed"
    )


# --- AC3: the pilot shape, side by side ------------------------------------------


@_requires_helm
@_requires_deps
def test_pilot_and_nonpilot_side_by_side():
    docs = W.docs_for("warpgate-dev", BASE_ACTIVE)
    # By name: the seed-script ConfigMap also matches a content filter on
    # "targets" and carries prose the inert leg must not grade (dev's
    # baseline-proven friction, recorded in test_secret_backend._gitops_cms).
    cms = [d for d in W.find(docs, "ConfigMap")
           if (d.get("metadata") or {}).get("name") == "warpgate-gitops"]
    assert cms, "C18 AC3: no warpgate-gitops ConfigMap in the active render"
    joined = json.dumps(cms)
    assert '"kind": "certificate"' in joined or "kind: certificate" in joined, (
        "C18 AC3: no target document carries auth kind certificate"
    )
    assert "openbao-dev" in joined and "ssh-dev" in joined and "agent-dev" in joined, (
        "C18 AC3: the certificate document lacks backend/mount/role"
    )
    # The sibling target keeps publickey: the default governs it.
    assert "publickey" in joined, (
        "C18 AC3: the non-pilot target lost its publickey auth"
    )


# --- AC4: the five guard conditions, each failing the render ----------------------


@_requires_helm
@_requires_deps
def test_guard_empty_allowed_paths():
    _expect_render_fail(
        _plant(lambda o: o["secretBackend"].update(allowedPaths=[])),
        "C18 AC4 (empty allowedPaths)",
    )


@_requires_helm
@_requires_deps
def test_guard_empty_role():
    _expect_render_fail(
        _plant(lambda o: o["secretBackend"].update(role="")),
        "C18 AC4 (empty role)",
    )


@_requires_helm
@_requires_deps
def test_guard_empty_address():
    _expect_render_fail(
        _plant(lambda o: o["secretBackend"].update(address="")),
        "C18 AC4 (empty address)",
    )


@_requires_helm
@_requires_deps
def test_guard_tls_skip_verify():
    _expect_render_fail(
        _plant(lambda o: o["secretBackend"].update(tlsSkipVerify=True)),
        "C18 AC4 (tlsSkipVerify)",
    )


@_requires_helm
@_requires_deps
def test_guard_cross_path_on_dev_seat():
    # A plant adding ssh-admin to the dev seat's backend or target auth
    # must redden the render, not a review note (hard rule 2).
    def plant_backend(o):
        o["secretBackend"]["allowedPaths"] = ["ssh-admin/sign/agent-admin"]

    def plant_target(o):
        o["gitops"]["targets"][0]["auth"] = {
            "kind": "certificate", "backend": "openbao-admin",
            "mount": "ssh-admin", "role": "agent-admin"}

    _expect_render_fail(_plant(plant_backend), "C18 AC4 (cross-path backend)")
    _expect_render_fail(_plant(plant_target), "C18 AC4 (cross-path target)")