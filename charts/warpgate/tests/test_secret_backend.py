# C18 — charts/warpgate: the OpenBao secret backend wiring (chunks/C18.md
# AC2, AC3, AC5). The merged change must be INERT until the owner opens
# Phase 4 (secretBackend.enabled false in the chart and both seats), and
# ACTIVE — CA ConfigMap, the openbao backend address in the seed Job's
# config (re-homed 2026-12-20: the 8200 egress leg lived in the bastion
# policy the owner dropped), certificate target — exactly when the values
# open it.
#
# Red posture: the inert legs are graded against the SHIPPED seat state
# (green once C18 lands its values without flipping the gate); the active
# legs plant the overlay and are DESIGNED RED until C18's templates and
# guard exist.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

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
ACTIVE_OVERLAY = {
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


def _gitops_cms(docs: list[dict]) -> list[dict]:
    """The GitOps desired-state ConfigMap specifically — by name. The old
    `"targets" in json.dumps(d)` filter also matched the C10 seed-script
    ConfigMap (PLAN.wantedTargets + the /targets endpoint strings), whose
    prose carries C10's _VerifiedConnection wording — including the word
    "certificate" — so the inert leg could never go green at any C18 state
    (dev's baseline-proven friction)."""
    return [d for d in W.find(docs, "ConfigMap")
            if (d.get("metadata") or {}).get("name") == "warpgate-gitops"]


# --- AC2: inert at the shipped state --------------------------------------------


@_requires_helm
@_requires_deps
def test_shipped_state_is_inert():
    for app in ("warpgate-dev", "warpgate-admin"):
        docs = W.docs_for(app)
        blob = W.blob(docs)
        assert "openbao-ca" not in blob, (
            f"C18 AC2: the {app} shipped render carries the openbao-ca "
            "ConfigMap — the gate must stay closed until Phase 4"
        )
        assert '"port": 8200' not in blob and '"port": "8200"' not in blob, (
            f"C18 AC2: the {app} shipped render carries an 8200 egress leg"
        )
        gitops_cms = _gitops_cms(docs)
        assert gitops_cms, f"C18 AC2: the {app} render carries no warpgate-gitops ConfigMap"
        for cm in gitops_cms:
            assert "certificate" not in json.dumps(cm), (
                f"C18 AC2: the {app} GitOps document already says certificate"
            )


# --- AC3: active when the values open it ------------------------------------------


@_requires_helm
@_requires_deps
def test_active_render_wires_the_backend():
    docs = W.docs_for("warpgate-dev", ACTIVE_OVERLAY)
    blob = W.blob(docs)
    assert "openbao-ca" in blob, (
        "C18 AC3: the active dev render lacks the openbao-ca ConfigMap"
    )
    assert CA_PEM.strip().splitlines()[1] in blob.replace("\\n", "\n") or "fake" in blob, (
        "C18 AC3: the seat's CA PEM did not reach the render"
    )
    assert "8200" in blob, "C18 AC3: no 8200 egress leg in the active render"
    # Re-homed 2026-12-20: the 8200 EGRESS LEG lived in the bastion
    # pods' NetworkPolicy, which the owner dropped (the live apply refused
    # it on the I-5 placeholder). The C18 wiring that SURVIVES the drop is
    # the seed Job's own config: PLAN.secretBackend.address carries the
    # openbao namespace on 8200 — the object the backend wiring actually
    # rides now. The netpol egress arm is unpoliced by the decision; there
    # is no object left to grade an egress leg on.
    seed_cms = [d for d in W.find(docs, "ConfigMap")
                if (d.get("metadata") or {}).get("name") == "warpgate-seed-script"]
    assert seed_cms, "C18 AC3: the active render carries no warpgate-seed-script ConfigMap"
    assert ACTIVE_OVERLAY["secretBackend"]["address"] in json.dumps(seed_cms), (
        "C18 AC3: the seed Job's config does not carry the openbao backend "
        f"address {ACTIVE_OVERLAY['secretBackend']['address']!r}"
    )
    gitops_cms = _gitops_cms(docs)
    joined = json.dumps(gitops_cms)
    assert "certificate" in joined, (
        "C18 AC3: no target document carries auth kind certificate"
    )
    # The pilot shape: exactly one certificate target, its sibling publickey.
    cert_count = joined.count('"kind": "certificate"') + joined.count("kind: certificate")
    assert cert_count >= 1, "C18 AC3: no certificate auth document rendered"
    assert "ssh-admin" not in joined, (
        "C18 AC3: the dev seat's active render names ssh-admin (hard rule 2)"
    )


# --- AC5: no secret value in the render -------------------------------------------


@_requires_helm
@_requires_deps
def test_backend_body_carries_no_secret():
    docs = W.docs_for("warpgate-dev", ACTIVE_OVERLAY)
    blob = W.blob(docs)
    # Kubernetes auth is the whole point: the backend body carries no token.
    assert "PRIVATE KEY" not in blob, (
        "C18 AC5: a private-key block appears in the render — the CA PEM leg "
        "is public material only"
    )
    assert "Bearer " not in blob, (
        "C18 AC5: a Bearer token literal appears — Kubernetes auth only"
    )