# C26 identity-harness shared machinery: the four seats whose object set
# changes when the HTTP front doors move, and the named allowed deltas.
#
# Why this module exists (the C24 law): the harness (test_c26_identity.py)
# and the baseline capture (tests/ad-252-feat-warpgate-implementation/
# capture_c26_baseline.py) must normalize renders with the SAME projection —
# a projection that drifts between the two sides would silently widen or
# narrow AC5's diff. One module, two callers. Both reuse c24_identity's
# appset-shaped element builder and AC3 projection, so the C26 diff grades
# exactly the fields C24 AC3 graded, at the merged chart's paths.
#
# AC5 (chunks/C26.md): the seat renders are otherwise unchanged — the CNPG
# cluster, the seed Job, the ssh LoadBalancer with its 2222/2223 split and
# externalTrafficPolicy: Local, the SSO config, the netpols and the ES set
# match the pre-C26 render except for the deleted Ingress. The allowed
# delta set below is the WHOLE delta: one removed chart Ingress per HTTP
# seat, one added default-namespace alias Service per HTTP seat, and on the
# scaffold seat the two retired Certificate/solver pairs. Every surviving
# object must project byte-identical — a changed field is a failure, never
# an allowed delta (the identity law is "except for the deleted Ingress",
# not "except for whatever moved").
#
# Red posture: the fixtures carry the PRE-C26 renders (captured by
# capture_c26_baseline.py before the front-door move lands); every harness
# leg is DESIGNED RED until the move lands — the pre-move tree renders the
# chart Ingresses and the full four-pair certificate roster, which are
# non-empty deltas by construction.

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import yaml

import c24_identity as ci

REPO_ROOT = ci.REPO_ROOT
FIXTURE_DIR = (REPO_ROOT / "tests" / "ad-252-feat-warpgate-implementation"
               / "fixtures" / "c26_baseline")

# The seats whose object set C26 moves. The proxy seats and charts/ntfy are
# NOT here: their object sets do not change (C23 already moved ntfy's door,
# the proxies never had one), and a seat outside this map is graded by the
# front-doors suite's render legs, not by the identity diff.
SEATS = {
    "warpgate-ns": "default",
    "warpgate-admin": "warpgate-admin",
    "warpgate-dev": "warpgate-dev",
    "warpgate-approvals": "warpgate-approvals",
}

# The alias name law (C23/C26 AC3): the alias is named after the RELEASE,
# and the deploy-time release is <serviceName>-<appName> = gpu-<seat>. The
# capture and the harness both render at that release so the fixture records
# the real shape — a seat-keyed release would name the alias the seat key
# and hide a release-name drift from the diff.
def release_for(seat: str) -> str:
    return f"gpu-{seat}"


# Pre-C26 proof for the capture script: the two chart-owned Ingress
# templates stand until C26 dev deletes them. Their absence is the move
# having landed, and a capture after that point would freeze the POST-move
# renders and void the contract.
PRE_MOVE_TEMPLATES = (
    "charts/warpgate/templates/ingress-warpgate.yaml",
    "charts/warpgate/templates/ingress-warpgate-approvals.yaml",
)

# The named allowed deltas per seat, as (kind, name, namespace) keys.
# Names at the DEPLOY release (gpu-<seat>) and the deploy app identities:
# the bastion Ingress is named by appName in the instance namespace, the
# approvals Ingress by the host label (owner answer 7's `approvals`), the
# aliases in default.
ALLOWED_REMOVED = {
    "warpgate-ns": {
        ("Certificate", "ntfy", "ntfy"),
        ("Certificate", "approvals", "warpgate-approvals"),
        ("ExternalSecret", "cert-manager-solver-token", "ntfy"),
        ("ExternalSecret", "cert-manager-solver-token", "warpgate-approvals"),
    },
    "warpgate-admin": {
        ("Ingress", "warpgate-admin", "warpgate-admin"),
        # Owner decision 2026-12-20: the bastion pods' NetworkPolicy is
        # dropped (the live apply refused it on the I-5 placeholder; the
        # owner accepted the regression). warpgate-db/warpgate-seed stay.
        ("NetworkPolicy", "warpgate", "warpgate-admin"),
    },
    "warpgate-dev": {
        ("Ingress", "warpgate-dev", "warpgate-dev"),
        ("NetworkPolicy", "warpgate", "warpgate-dev"),
    },
    "warpgate-approvals": {
        ("Ingress", "approvals", "warpgate-approvals"),
        # Owner decision 2026-12-20 (second ruling of the bastion-policy
        # class): the approvals NetworkPolicy is dropped — it rendered
        # I-5/I-8 into ipBlock.cidr and would have refused the live apply.
        ("NetworkPolicy", "warpgate-approvals", "warpgate-approvals"),
    },
}

ALLOWED_ADDED = {
    "warpgate-ns": set(),
    "warpgate-admin": {
        ("Service", "gpu-warpgate-admin", "default"),
    },
    "warpgate-dev": {
        ("Service", "gpu-warpgate-dev", "default"),
    },
    "warpgate-approvals": {
        ("Service", "gpu-warpgate-approvals", "default"),
    },
}


def render_seat(seat: str, chart_dir: str) -> list[dict]:
    """helm template the seat at chart_dir with the appset-built element,
    at the DEPLOY release name (release_for). Raises AssertionError on a
    failed render — a seat that cannot render is a defect, never a skip."""
    ns = SEATS[seat]
    cmd = ["helm", "template", release_for(seat), str(REPO_ROOT / chart_dir),
           "--set", "domain=spencerslab.com", "--set", "clusterName=gpu",
           "--set", "serviceName=gpu", "--set", f"appName={seat}",
           "--set", f"namespace={ns}"]
    with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as tf:
        tf.write(yaml.safe_dump(ci.seat_element(seat)))
        element_path = tf.name
    try:
        proc = subprocess.run(cmd + ["-f", element_path],
                              capture_output=True, text=True, timeout=600)
    finally:
        Path(element_path).unlink(missing_ok=True)
    assert proc.returncode == 0, (
        f"helm template {release_for(seat)} at {chart_dir} failed:\n"
        f"{proc.stderr[-3000:]}"
    )
    return [d for d in yaml.safe_load_all(proc.stdout) if d]


def _keys(objs: list[dict]) -> set:
    return {(o.get("kind"), o.get("name"), o.get("namespace")) for o in objs}


def identity_diff(fixture_objects: list[dict], rendered_objects: list[dict],
                  seat: str) -> list[str]:
    """AC5's diff: removed keys must equal ALLOWED_REMOVED[seat], added keys
    must equal ALLOWED_ADDED[seat], and every surviving object's projection
    must be byte-identical. Returns human-readable lines, empty when the
    identity holds."""
    # Collision-awareness (the front-doors suite's _alias_errors law, applied
    # to the diff): the approvals pod Service is library-rendered at the
    # DEFAULT release namespace, so it shares the (kind, name, namespace) key
    # with the seat's alias (Service, gpu-<seat>, default) — the alias could
    # never register as `added` and the surviving compare read CHANGED. Drop
    # the library-rendered pod Service (the non-ExternalName Service sitting
    # on an allowed-added alias key) from BOTH sides; the ExternalName alias
    # is the object AC5 grades. Bastion pod Services sit at namespace None,
    # off every alias key, so they stay compared (C25 exclusion precedent).
    alias_keys = {k for k in ALLOWED_ADDED[seat] if k[0] == "Service"}

    def drop_pod_collisions(objs: list[dict]) -> list[dict]:
        return [o for o in objs if not (
            o.get("kind") == "Service"
            and (o.get("kind"), o.get("name"), o.get("namespace")) in alias_keys
            and (o.get("service") or {}).get("type") != "ExternalName"
        )]

    fixture_objects = drop_pod_collisions(fixture_objects)
    rendered_objects = drop_pod_collisions(rendered_objects)
    # The sanctioned host-token drop (owner ruling 2026-12-20), both sides —
    # the same strip c24's diff_reports applies.
    fixture_objects = ci.strip_host_token_delta(fixture_objects)
    rendered_objects = ci.strip_host_token_delta(rendered_objects)
    fby = {(o.get("kind"), o.get("name"), o.get("namespace")): o
           for o in fixture_objects}
    rby = {(o.get("kind"), o.get("name"), o.get("namespace")): o
           for o in rendered_objects}
    errs = []
    removed = _keys(fixture_objects) - _keys(rendered_objects)
    added = _keys(rendered_objects) - _keys(fixture_objects)
    for k in sorted(removed - ALLOWED_REMOVED[seat]):
        errs.append(f"UNEXPECTED-REMOVED {k}: not in the allowed delta set "
                    f"(AC5: only the chart Ingress, plus the scaffold seat's "
                    f"retired Certificate/solver pairs, may leave)")
    for k in sorted(ALLOWED_REMOVED[seat] - removed):
        errs.append(f"INGRESS-SURVIVES {k}: the allowed delta names it removed "
                    f"but the render still carries it")
    for k in sorted(added - ALLOWED_ADDED[seat]):
        errs.append(f"UNEXPECTED-ADDED {k}: not in the allowed delta set "
                    f"(AC5: only the seat's default alias Service may arrive)")
    for k in sorted(ALLOWED_ADDED[seat] - added):
        errs.append(f"ALIAS-MISSING {k}: the allowed delta names it added but "
                    f"the render lacks it")
    for k in sorted(set(fby) & set(rby)):
        if fby[k] != rby[k]:
            errs.append(f"CHANGED {k}: a surviving object's projection moved — "
                        f"AC5 grades 'otherwise unchanged'")
    return errs