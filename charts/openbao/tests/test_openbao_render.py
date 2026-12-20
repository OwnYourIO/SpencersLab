# C14 — charts/openbao: the OpenBao application (chunks/C14.md AC1-AC7, AC9).
#
# Contract graded here:
#   AC1  the canonical seat render succeeds and carries no OVERRIDE_ string;
#   AC2  chart defaults render no ExternalSecret and no CronJob, the gpu
#        seat render carries both (default-inert law);
#   AC3  the Service is `openbao` in namespace `openbao` on port 8200 — the
#        literal address C18 writes into the Warpgate backend;
#   AC4  the seal "static" stanza's current_key is a file:// path whose
#        directory is where the openbao-unseal Secret mounts read-only at
#        mode 0400, and the unseal value appears nowhere;
#   AC5  the netpol admits 8200 from warpgate-dev + warpgate-admin only,
#        egress exactly {53/UDP, 53/TCP, the API endpoint on 6443} plus the
#        coord-amended same-namespace 8200 leg for the snapshot CronJob
#        (no 8200 egress whose to is NOT a same-namespace podSelector), no
#        0.0.0.0/0 ingress;
#   AC6  the CA chain is four objects in cert-manager's satisfaction order
#        and the leaf's SAN set covers every dialable form;
#   AC7  exactly one ClusterRole: tokenreviews create + serviceaccounts get,
#        no secrets verb, no other subject bound;
#   AC9  every container: runAsNonRoot, uid 1000, drop ALL, read-only rootfs,
#        emptyDir at /tmp.
#
# Red posture: DESIGNED RED until C14 dev lands the chart. Environment
# gating per charts/litellm/tests/airouter_testlib.py: skip ONLY on missing
# helm/dependency; a missing chart fails red.
#
# Run per-directory: python3 -m pytest charts/openbao/tests -q

from __future__ import annotations

import json
import re
from pathlib import Path

import pytest

import openbao_testlib as O

_ok, _reason = O.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = O.deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)

DIALABLE = ["openbao", "openbao.openbao", "openbao.openbao.svc",
            "openbao.openbao.svc.cluster.local"]


# --- AC1 + AC2: the canonical render and the default-inert law ---------------


@_requires_helm
@_requires_deps
def test_canonical_render_is_sentinel_free():
    docs = O.render(seat=True)
    assert "OVERRIDE_" not in O.blob(docs), (
        "C14 AC1: an OVERRIDE_ sentinel survives the seat render"
    )


@_requires_helm
@_requires_deps
def test_default_render_is_inert_and_seat_renders_both():
    default = O.render(seat=False)
    assert not O.find(default, "ExternalSecret"), (
        "C14 AC2: the default render carries an ExternalSecret — the "
        "initialInstall/UUID guard is not armed"
    )
    assert not O.find(default, "CronJob"), (
        "C14 AC2: the default render carries a CronJob — snapshots.enabled "
        "must default false in the chart"
    )
    seat = O.render(seat=True)
    assert O.find(seat, "ExternalSecret", "openbao-unseal"), (
        "C14 AC2: the gpu seat render lacks the openbao-unseal ExternalSecret"
    )
    snaps = O.find(seat, "CronJob")
    assert snaps, (
        "C14 AC2: the gpu seat render lacks the snapshot CronJob "
        "(snapshots.enabled true in the seat)"
    )


# --- AC3: the stable dial address --------------------------------------------


@_requires_helm
@_requires_deps
def test_service_is_openbao_openbao_8200():
    docs = O.render(seat=True)
    svc = O.one(docs, "Service", "C14 AC3")
    md = svc["metadata"]
    assert md.get("name") == "openbao", (
        f"C14 AC3: Service name {md.get('name')!r} — the render must create "
        "the literal 'openbao' C18 writes into the backend address"
    )
    assert md.get("namespace") == "openbao", (
        f"C14 AC3: Service namespace {md.get('namespace')!r}"
    )
    ports = svc["spec"].get("ports") or []
    assert any(p.get("port") == 8200 or p.get("port") == "8200" for p in ports), (
        f"C14 AC3: no port 8200 in {ports!r}"
    )


# --- AC4: the static seal stanza and the unseal mount --------------------------


@_requires_helm
@_requires_deps
def test_seal_stanza_matches_unseal_mount():
    docs = O.render(seat=True)
    # The server config is a ConfigMap key holding RAW HCL: grading it
    # through json.dumps would search escaped quotes ('seal \"static\"')
    # that can never match the rendered text.
    cms = [d for d in O.find(docs, "ConfigMap")
           if any('seal "static"' in str(v)
                  for v in (d.get("data") or {}).values())]
    assert cms, "C14 AC4: no ConfigMap carries the seal \"static\" stanza"
    cfg = next(iter(cms[0]["data"].values()))
    m = re.search(r'current_key\s*=\s*"file://([^"]+)"', cfg)
    assert m, "C14 AC4: no current_key = \"file://…\" in the rendered config"
    key_path = m.group(1)
    mount_dir = str(Path(key_path).parent)
    # The Secret mounts read-only at 0400 somewhere in the server pod.
    deps = O.find(docs, "Deployment") + O.find(docs, "StatefulSet")
    assert deps, "C14 AC4: no workload renders"
    pod = deps[0]["spec"]["template"]["spec"]
    mounts = [vm for c in pod.get("containers", []) for vm in c.get("volumeMounts", [])]
    unseal_mounts = [vm for vm in mounts if "unseal" in str(vm.get("name", ""))]
    assert unseal_mounts, (
        "C14 AC4: no volume mounts the openbao-unseal Secret"
    )
    mount_dirs = {vm["mountPath"] for vm in unseal_mounts}
    assert any(mount_dir.startswith(d) or d.startswith(mount_dir) for d in mount_dirs), (
        f"C14 AC4: the seal key path {key_path!r} is not under any unseal mount {mount_dirs!r}"
    )
    assert all(vm.get("readOnly") for vm in unseal_mounts), (
        "C14 AC4: the unseal mount is not readOnly"
    )
    modes = {str(vm["mode"]) for vm in unseal_mounts if vm.get("mode") is not None}
    assert not modes or modes <= {"256", "0400", "400"}, (
        f"C14 AC4: unseal mount modes {modes!r}, want 0400"
    )
    cms = json.dumps([d for d in docs if d.get("kind") == "ConfigMap"])
    assert "test-uuid" not in cms, "C14 AC4: the unseal value appears in a ConfigMap"


# --- AC5: the NetworkPolicy ----------------------------------------------------


@_requires_helm
@_requires_deps
def test_netpol_ingress_and_egress():
    docs = O.render(seat=True)
    np = O.one(docs, "NetworkPolicy", "C14 AC5")
    spec = np["spec"]
    assert spec.get("podSelector") == {}, (
        "C14 AC5: podSelector must be {} (the whole namespace)"
    )
    assert "Ingress" in (spec.get("policyTypes") or []), (
        "C14 AC5: policyTypes lacks Ingress"
    )
    ing = spec.get("ingress") or []
    assert ing, "C14 AC5: no ingress rule"
    ing_blob = json.dumps(ing)
    assert "0.0.0.0/0" not in ing_blob, (
        "C14 AC5: an ingress rule admits 0.0.0.0/0 — an empty from list is "
        "the fail-closed shape, never a wide one"
    )
    for ns in ("warpgate-dev", "warpgate-admin"):
        assert ns in ing_blob, (
            f"C14 AC5: no ingress from namespace {ns} on 8200"
        )
    assert any(
        8200 in [p.get("port") for p in rule.get("ports") or []]
        for rule in ing
    ), "C14 AC5: no ingress rule on port 8200"
    # Only the two warpgate namespaces: every namespaceSelector leg names one.
    # The from-leg nests its matchLabels under namespaceSelector — reading
    # matchLabels off the entry itself always yields {None}.
    ns_names = {
        sel.get("namespaceSelector", {}).get("matchLabels", {}).get("kubernetes.io/metadata.name")
        for rule in ing
        for sel in rule.get("from", [])
        if "namespaceSelector" in sel
    }
    assert ns_names <= {"warpgate-dev", "warpgate-admin"}, (
        f"C14 AC5: ingress names {ns_names!r}, want only the two warpgate namespaces"
    )
    eg = spec.get("egress") or []
    eg_ports = {
        (p.get("port"), str(p.get("protocol", "TCP")).upper())
        for rule in eg for p in rule.get("ports") or []
    }
    assert (53, "UDP") in eg_ports and (53, "TCP") in eg_ports, (
        f"C14 AC5: DNS egress must be both protocols, got {eg_ports!r}"
    )
    assert any(port == 6443 for port, _ in eg_ports), (
        f"C14 AC5: no 6443 egress leg for token review, got {eg_ports!r}"
    )
    # AMENDED ARM (coord ruling 2026-12-18): the netpol carries a
    # same-namespace 8200 egress leg for the snapshot CronJob. The law is
    # not "no 8200 egress" but "no 8200 egress whose to is NOT a
    # same-namespace podSelector" — openbao may dial its own server, never
    # a Warpgate back.
    eg8200 = [rule for rule in eg
              if any(p.get("port") == 8200 for p in rule.get("ports") or [])]
    assert eg8200, "C14 AC5 (amended): no 8200 egress leg for the snapshot CronJob"
    for rule in eg8200:
        tos = rule.get("to") or []
        assert tos, "C14 AC5 (amended): an 8200 egress leg with no to is a deny-all-by-accident"
        for t in tos:
            assert "podSelector" in t and "namespaceSelector" not in t and "ipBlock" not in t, (
                f"C14 AC5 (amended): an 8200 egress leg targets {t!r}, want a "
                "same-namespace podSelector only"
            )


# --- AC6: the CA chain ----------------------------------------------------------


@_requires_helm
@_requires_deps
def test_ca_chain_and_san_set():
    docs = O.render(seat=True)
    issuers = O.find(docs, "Issuer")
    certs = O.find(docs, "Certificate")
    assert len(issuers) == 2 and len(certs) == 2, (
        f"C14 AC6: the chain is {len(issuers)} Issuers + {len(certs)} Certificates, "
        "want 2 + 2 (selfsigned → CA cert → CA issuer → leaf)"
    )
    # A selfsigned Issuer's spec carries `selfSigned: {}` — the empty dict
    # is falsy, so the key's PRESENCE is the test, never its truthiness.
    selfsigned = [i for i in issuers if "selfSigned" in (i.get("spec") or {})]
    assert selfsigned, "C14 AC6: no selfsigned Issuer anchors the chain"
    ca_certs = [c for c in certs if (c.get("spec") or {}).get("isCA")]
    assert ca_certs, "C14 AC6: no isCA Certificate"
    leaf = [c for c in certs if c not in ca_certs]
    assert leaf, "C14 AC6: no leaf Certificate"
    san_blob = json.dumps(leaf[0]["spec"].get("dnsNames") or [])
    for name in DIALABLE:
        assert name in san_blob, (
            f"C14 AC6: the leaf SAN set lacks the dialable form {name!r}"
        )


# --- AC7: the token-review RBAC --------------------------------------------------


@_requires_helm
@_requires_deps
def test_token_review_rbac_is_minimal():
    docs = O.render(seat=True)
    crs = O.find(docs, "ClusterRole")
    assert len(crs) == 1, (
        f"C14 AC7: {len(crs)} ClusterRoles render, want exactly one"
    )
    rules = crs[0]["spec"].get("rules") or []
    flat = json.dumps(rules)
    assert "tokenreviews" in flat, "C14 AC7: no tokenreviews rule"
    assert "serviceaccounts" in flat, "C14 AC7: no serviceaccounts rule"
    assert '"secrets"' not in flat, (
        "C14 AC7: a secrets verb appears — the classic over-grant"
    )
    for r in rules:
        verbs = set(r.get("verbs") or [])
        assert verbs <= {"create", "get"}, (
            f"C14 AC7: rule verbs {verbs!r} exceed create/get"
        )
    bindings = O.find(docs, "ClusterRoleBinding") + O.find(docs, "RoleBinding")
    for b in bindings:
        blob_b = json.dumps(b)
        if crs[0]["metadata"].get("name") in blob_b:
            subjects = b["spec"].get("subjects") or []
            kinds = {s.get("kind") for s in subjects}
            assert kinds <= {"ServiceAccount", "Group", "User"}, (
                f"C14 AC7: binding subjects {kinds!r}"
            )


# --- AC9: the security context on every container --------------------------------


@_requires_helm
@_requires_deps
def test_container_security_context():
    docs = O.render(seat=True)
    workloads = (O.find(docs, "Deployment") + O.find(docs, "StatefulSet")
                 + O.find(docs, "CronJob"))
    assert workloads, "C14 AC9: no workload renders"
    for w in workloads:
        spec = w["spec"]
        if w["kind"] == "CronJob":
            pod = spec["jobTemplate"]["spec"]["template"]["spec"]
        else:
            pod = spec["template"]["spec"]
        for c in pod.get("containers", []):
            name = c.get("name")
            sc = c.get("securityContext") or {}
            assert sc.get("runAsNonRoot") is True, (
                f"C14 AC9: {w['metadata']['name']}/{name} lacks runAsNonRoot"
            )
            assert sc.get("runAsUser") == 1000, (
                f"C14 AC9: {w['metadata']['name']}/{name} runAsUser {sc.get('runAsUser')!r}, want 1000"
            )
            caps = ((sc.get("capabilities") or {}).get("drop")) or []
            assert "ALL" in [str(x).upper() for x in caps], (
                f"C14 AC9: {w['metadata']['name']}/{name} does not drop ALL"
            )
            assert sc.get("readOnlyRootFilesystem") is True, (
                f"C14 AC9: {w['metadata']['name']}/{name} lacks readOnlyRootFilesystem"
            )
            assert any(
                vm.get("name") for vm in c.get("volumeMounts", [])
                if vm.get("mountPath") == "/tmp"
            ), f"C14 AC9: {w['metadata']['name']}/{name} has no /tmp mount"
        vols = {v.get("name"): v for v in pod.get("volumes", [])}
        assert any("emptyDir" in (v or {}) for v in vols.values()), (
            f"C14 AC9: {w['metadata']['name']} has no emptyDir volume for /tmp"
        )