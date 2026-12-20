# C09 — the two bastion instances: identity split, ports, admin-target ban,
# netpol flow sets (chunks/C09.md AC1, AC4, AC8, AC10).
#
# Red posture: DESIGNED RED until C09 dev lands the wrapper chart and the
# two seat blocks. See warpgate_testlib.py for the render contract.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import json
import re

import pytest

import warpgate_testlib as W

_ok, _reason = W.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = W.deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)


def _both(chunk: str):
    admin = W.docs_for("warpgate-admin")
    dev = W.docs_for("warpgate-dev")
    assert admin and dev, f"{chunk}: one of the two renders came back empty"
    return admin, dev


# --- AC1: two complete, different instances; identical non-identity shape -------


@_requires_helm
@_requires_deps
def test_two_renders_differ_only_in_identity():
    admin, dev = _both("C09 AC1")
    akinds = {d.get("kind") for d in admin}
    dkinds = {d.get("kind") for d in dev}
    assert akinds == dkinds, (
        f"C09 AC1: the two instances render different kind sets: "
        f"admin-only {sorted(akinds - dkinds)}, dev-only {sorted(dkinds - akinds)}"
    )
    # Every difference must carry the instance identity — a non-identity
    # divergence (a shared resource, a hardcoded port, one instance's secret
    # leaking into the other) reddens. The checksum/config pod annotation is
    # EXCLUDED: it is a content hash of a config that MUST carry instance
    # identity, so a hash value can never contain an identity substring —
    # comparing it adds nothing (different content never hashes equal).
    identity = re.compile(r"admin|dev|2222|2223")
    diffs = [(p, a, b) for p, a, b in W.walk_diffs(admin, dev)
             if "checksum/" not in p]
    assert diffs, "C09 AC1: the two renders are identical — the instance split has not landed"
    for path, a, b in diffs:
        sa, sb = json.dumps(a, default=str), json.dumps(b, default=str)
        if not (identity.search(path) or identity.search(sa) or identity.search(sb)):
            pytest.fail(
                f"C09 AC1: non-identity divergence at {path}: "
                f"admin={sa[:120]} dev={sb[:120]}"
            )


# --- AC4: the port pair, the traffic policy, no VIP -------------------------------


@_requires_helm
@_requires_deps
def test_ssh_ports_and_traffic_policy():
    for name, want_port in (("warpgate-admin", 2222), ("warpgate-dev", 2223)):
        docs = W.docs_for(name)
        svcs = W.find(docs, "Service")
        ssh = [s for s in svcs if any(
            p.get("port") == want_port for p in (s["spec"].get("ports") or []))]
        assert ssh, (
            f"C09 AC4: the {name} render has no Service exposing SSH port {want_port} "
            f"(C02's contract: admin 2222, dev 2223 on the one shared address)"
        )
        for s in ssh:
            spec = s["spec"]
            assert spec.get("type") == "LoadBalancer", (
                f"C09 AC4: {name} SSH Service type {spec.get('type')!r}"
            )
            assert spec.get("externalTrafficPolicy") == "Local", (
                f"C09 AC4: {name} SSH Service externalTrafficPolicy "
                f"{spec.get('externalTrafficPolicy')!r}, want Local"
            )
            assert "loadBalancerIP" not in spec and "externalIPs" not in spec, (
                f"C09 AC4: {name} SSH Service carries a VIP spelling (owner answer 2)"
            )
            ann = json.dumps(s["metadata"].get("annotations") or {})
            assert not re.search(r"kube-vip|loadbalancerip|egress", ann, re.I), (
                f"C09 AC4: {name} SSH Service carries a VIP/egress annotation"
            )


# --- AC8: the dev instance carries no admin-target login ---------------------------


@_requires_helm
@_requires_deps
def test_dev_state_has_no_admin_target():
    dev = W.docs_for("warpgate-dev")
    cms = [d for d in W.find(dev, "ConfigMap")
           if "gitops" in json.dumps(d).lower() or "targets" in json.dumps(d).lower()]
    assert cms, "C09 AC8: the dev render carries no GitOps desired-state ConfigMap"
    for cm in cms:
        assert "agent-admin" not in json.dumps(cm), (
            "C09 AC8: the dev desired state names the agent-admin login"
        )
    # The falsifier: a plant adding an agent-admin target must redden the
    # suite — the render must either refuse (structural guard) or drop it.
    plant = {"gitops": {"targets": [{"name": "plant", "login": "agent-admin",
                                     "host": "<PLACEHOLDER: I-5 target>"}]}}
    try:
        planted = W.docs_for("warpgate-dev", plant)
    except AssertionError:
        return  # the structural guard failed the render: the plant is refused
    for d in planted:
        if d.get("kind") == "ConfigMap":
            assert "agent-admin" not in json.dumps(d), (
                "C09 AC8 (plant): the dev desired state renders an agent-admin target"
            )


# --- C18 extension: the cross-path negative on the dev seat ------------------------
#
# The C18 guard covers three admin-side names on the dev seat: ssh-admin,
# agent-admin and admin-warpgate. agent-admin legitimately appears once —
# in the seat's denyLogins list — so the shipped-render check grades the
# other two, and every plant must FAIL the render (the guard is the only
# place addendum hard rule 2 is written as code).


@_requires_helm
@_requires_deps
def test_dev_seat_names_no_admin_side_values():
    dev = W.docs_for("warpgate-dev")
    blob = W.blob(dev)
    for banned in ("ssh-admin", "admin-warpgate"):
        assert banned not in blob, (
            f"C18: the shipped dev render names {banned!r} — the dev seat "
            "must not reach the admin path"
        )


@_requires_helm
@_requires_deps
@pytest.mark.parametrize(
    "plant, label",
    [
        ({"secretBackend": {"enabled": True, "caPem": "x",
                            "allowedPaths": ["ssh-admin/sign/agent-admin"],
                            "role": "dev-warpgate",
                            "address": "https://openbao.openbao.svc:8200"}},
         "backend allowedPaths"),
        ({"secretBackend": {"enabled": True, "caPem": "x",
                            "allowedPaths": ["ssh-dev/sign/agent-dev"],
                            "role": "admin-warpgate",
                            "address": "https://openbao.openbao.svc:8200"}},
         "backend role"),
        ({"gitops": {"targets": [
            {"name": "vm-a", "group": "lab", "login": "agent-dev",
             "host": "<PLACEHOLDER: I-5 target>", "roles": ["agents-dev"],
             "auth": {"kind": "certificate", "backend": "openbao-admin",
                      "mount": "ssh-admin", "role": "agent-admin"}}]}},
         "target auth"),
    ],
)
def test_dev_seat_guard_rejects_admin_side_plants(plant, label):
    try:
        W.docs_for("warpgate-dev", plant)
    except AssertionError:
        return  # the guard fired: the render failed, as C18 AC4 demands
    pytest.fail(
        f"C18 AC4: the planted {label} RENDERED on the dev seat — the "
        "cross-path guard is not armed"
    )


# --- AC10: the netpol flow set + the three forbidden edges --------------------------


@_requires_helm
@_requires_deps
def test_netpol_flow_sets():
    for name, own_toolhive, peer_toolhive, ssh_port in (
            ("warpgate-admin", "mcp-ssh-admin", "mcp-ssh-dev", 2222),
            ("warpgate-dev", "mcp-ssh-dev", "mcp-ssh-admin", 2223)):
        docs = W.docs_for(name)
        nps = W.find(docs, "NetworkPolicy")
        assert nps, f"C09 AC10: the {name} render carries no NetworkPolicy"
        flat = json.dumps([np["spec"] for np in nps])
        # The runbook's Phase 4 rows for this instance.
        assert own_toolhive in flat, (
            f"C09 AC10: the {name} netpol lacks the {own_toolhive} proxy from-leg"
        )
        # The egress legs are graded structurally: a NetworkPolicy names
        # PODS, so the warpgate-db-rw Service leg is the podSelector of that
        # Service's endpoint set (cnpg.io/cluster), never the Service name;
        # ports serialize as integers, so the string spellings '"22"'/":22"
        # never appear in a json.dumps blob.
        legs = []
        for np in nps:
            for rule in np["spec"].get("egress") or []:
                tos = rule.get("to") or []
                ports = [p.get("port") for p in rule.get("ports") or []]
                legs.append((tos, ports, rule))
        db_leg = any(
            5432 in ports and any(
                (t.get("podSelector") or {}).get("matchLabels", {}).get("cnpg.io/cluster")
                == "warpgate-db"
                or "warpgate-db-rw" in json.dumps(t)
                for t in tos
            )
            for tos, ports, _ in legs
        )
        assert db_leg, (
            f"C09 AC10: the {name} netpol lacks the warpgate-db-rw:5432 egress leg "
            "(podSelector of the CNPG cluster's endpoint set + port 5432)"
        )
        assert any(
            22 in ports and any("ipBlock" in t for t in tos)
            for tos, ports, _ in legs
        ), f"C09 AC10: the {name} netpol lacks the target-CIDR:22 egress leg"
        assert any(53 in ports for _, ports, _ in legs), (
            f"C09 AC10: the {name} netpol lacks the DNS egress leg"
        )
        # Forbidden edges: no rule from the peer MCP server to this instance.
        assert peer_toolhive not in flat, (
            f"C09 AC10: the {name} netpol admits the peer proxy ({peer_toolhive})"
        )
        # No agent-reachable pod to the 8888 admin listener: the 8888 leg is
        # the Traefik plane only, never a default-namespace pod selector.
        for np in nps:
            for rule in np["spec"].get("ingress") or []:
                rule_blob = json.dumps(rule)
                if "8888" in rule_blob:
                    assert '"namespace": "default"' not in rule_blob, (
                        f"C09 AC10: the {name} netpol admits a default-namespace pod to 8888"
                    )
