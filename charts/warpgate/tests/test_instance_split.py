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
    # Owner decision 2026-12-20 (DECISIONS.md): the bastion pods'
    # NetworkPolicy is DROPPED — the live apply refused it on the I-5
    # operator placeholder, kube-router's policy agent on Flannel is
    # unproven on gpu, and the owner accepted the regression on the
    # namespace / per-instance DB / per-instance credentials as the real
    # boundaries. What remains polices the SATELLITES. This arm grades the
    # properties that survive the drop; the properties ONLY the removed
    # document had (the Traefik proxy from-leg, the db:5432 and
    # target-CIDR:22 egress legs, the 8888 ingress isolation) no longer
    # exist anywhere — the bastion's ingress/egress are unpoliced by
    # decision, so there is no object left to grade them on.
    for name, peer_toolhive in (
            ("warpgate-admin", "mcp-ssh-dev"),
            ("warpgate-dev", "mcp-ssh-admin")):
        docs = W.docs_for(name)
        nps = {np["metadata"]["name"]: np["spec"]
               for np in W.find(docs, "NetworkPolicy")}
        # The removed document must not come back: the render carries
        # exactly the two satellite policies.
        assert set(nps) == {"warpgate-db", "warpgate-seed"}, (
            f"C09 AC10 (post-drop): the {name} render carries {sorted(nps)}, "
            "want exactly warpgate-db + warpgate-seed — the bastion pods' "
            "policy was dropped by owner decision 2026-12-20"
        )
        # warpgate-db: Ingress ONLY (egress left unpoliced rather than
        # guessed at — allow-listing a CNPG pod's egress blind is not
        # safe), podSelector on the cluster's pods, and the Phase 2 gate's
        # ingress set: this namespace AND the CNPG operator namespace on
        # 5432 + 8000, every other namespace denied.
        db = nps["warpgate-db"]
        assert db.get("policyTypes") == ["Ingress"], (
            f"C09 AC10: warpgate-db policyTypes {db.get('policyTypes')!r}, "
            "want Ingress only"
        )
        assert not db.get("egress"), (
            "C09 AC10: warpgate-db carries an egress rule — the drop left "
            "CNPG egress unpoliced by decision, not guessed at"
        )
        assert (db["podSelector"].get("matchLabels") or {}).get(
            "cnpg.io/cluster") == "warpgate-db", (
            "C09 AC10: warpgate-db does not select the CNPG cluster's pods"
        )
        ing = db.get("ingress") or []
        own_ns = [r for r in ing
                  if any("podSelector" in f for f in r.get("from") or [])]
        op_ns = [r for r in ing
                 if any("namespaceSelector" in f for f in r.get("from") or [])]
        assert len(own_ns) == 1 and len(op_ns) == 1 and len(ing) == 2, (
            f"C09 AC10: warpgate-db ingress is {ing!r} — want exactly one "
            "own-namespace leg and one operator-namespace leg"
        )
        for rule in (own_ns[0], op_ns[0]):
            ports = {p.get("port") for p in rule.get("ports") or []}
            assert ports == {5432, 8000}, (
                f"C09 AC10: warpgate-db ingress leg ports {ports!r}, want "
                "5432 + 8000 (the bastion's connections and the operator's "
                "instance-manager API)"
            )
        # The operator namespace leg names the operator's namespace —
        # values.yaml's netpol.cnpgOperatorNamespace (default on this
        # fleet, deviation D-1); it must NOT name the peer bastion's.
        op_label = (op_ns[0]["from"][0]["namespaceSelector"]["matchLabels"] or {})
        assert op_label.get("kubernetes.io/metadata.name") == "default", (
            f"C09 AC10: warpgate-db operator leg names {op_label!r}"
        )
        assert peer_toolhive not in json.dumps(op_label), (
            f"C09 AC10: warpgate-db names the peer ({peer_toolhive})"
        )
        # warpgate-seed: the pod holding this instance's admin API token
        # listens on NOTHING (ingress []) and its egress ceiling is
        # exactly DNS + the same instance's bastion admin port — the
        # surviving ceiling on the token holder.
        seed = nps["warpgate-seed"]
        assert seed.get("policyTypes") == ["Ingress", "Egress"], (
            f"C09 AC10: warpgate-seed policyTypes {seed.get('policyTypes')!r}"
        )
        assert seed.get("ingress") == [], (
            "C09 AC10: warpgate-seed admits ingress — the token holder "
            "must listen on nothing"
        )
        eg = seed.get("egress") or []
        assert len(eg) == 2, (
            f"C09 AC10: warpgate-seed egress is {eg!r} — the ceiling is "
            "exactly DNS + the bastion admin port"
        )
        dns_ports = {p.get("port") for p in eg[0].get("ports") or []}
        assert dns_ports == {53} and len(eg[0].get("ports") or []) == 2, (
            f"C09 AC10: warpgate-seed DNS leg ports {dns_ports!r}, want "
            "53 UDP + 53 TCP"
        )
        assert not (eg[0].get("to") or []), (
            "C09 AC10: the DNS leg is cluster-wide (no to), ports-only"
        )
        ceil_ports = {p.get("port") for p in eg[1].get("ports") or []}
        assert ceil_ports == {8888}, (
            f"C09 AC10: warpgate-seed ceiling ports {ceil_ports!r}, want "
            "the bastion's admin API port 8888"
        )
        ceil_to = (eg[1].get("to") or [{}])[0].get("podSelector", {})
        assert (ceil_to.get("matchLabels") or {}).get(
            "app.kubernetes.io/name") == "warpgate", (
            "C09 AC10: the ceiling leg does not target the same instance's "
            "bastion pods"
        )
        assert (ceil_to.get("matchLabels") or {}).get(
            "app.kubernetes.io/instance") == name, (
            f"C09 AC10: the ceiling leg targets instance "
            f"{(ceil_to.get('matchLabels') or {}).get('app.kubernetes.io/instance')!r}, "
            f"want {name!r} — the seed pod talks to ITS OWN bastion"
        )
        # AC10's peer-proxy-name rule, surviving form: with the bastion
        # policy gone, the peer separation rests on the ToolHive server
        # names and the credentials — the remaining objects must still
        # name no peer proxy anywhere.
        flat = json.dumps(list(nps.values()))
        assert peer_toolhive not in flat, (
            f"C09 AC10: the {name} satellite policies name the peer proxy "
            f"({peer_toolhive}) — the peer separation has no object left "
            "to rest on but the names and the credentials"
        )
        # The 8888 admin API's isolation from `default` was the removed
        # policy's ingress leg; no surviving object may reintroduce an
        # 8888 INGRESS rule without a belt to grade it.
        for np_name, spec in nps.items():
            for rule in spec.get("ingress") or []:
                assert "8888" not in json.dumps(rule), (
                    f"C09 AC10: {np_name} admits ingress to 8888 — the "
                    "admin API is unpoliced by owner decision 2026-12-20; "
                    "an ingress leg here needs a graded isolation belt"
                )
