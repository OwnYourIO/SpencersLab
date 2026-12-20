# C24 task C — the scaffold role of the consolidated charts/warpgate: the
# contract the retired scaffold suite (test_ns_surface.py) carried (C06 AC1-AC5,
# C21 store legs, C22 AC2), re-anchored to the merged chart's `scaffold` role
# block (chunks/C24.md Notes-for-dev names the role-section order: scaffold,
# warpgateInstance, approvals, tokenProxy).
#
# Plus C24 AC4's scaffold leg: the scaffold seat renders ZERO workloads —
# every controller is `enabled: false` at chart default, so the seat needs no
# turn-off values and app-template emits no library object.
#
# Rendering path: the seat element exactly as the ApplicationSet builds it
# (c24_identity.seat_element) against charts/warpgate — the deployed shape,
# the same construction the identity harness grades.
#
# Red posture: DESIGNED RED until C24 dev lands the merged chart — the
# pre-merge tree renders the bastion chart at the warpgate-ns seat, carrying
# no scaffold role at all.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import functools
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import pytest
import yaml

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import c24_identity as ci  # noqa: E402

CHART_DIR = HERE.parent
RELEASE = "warpgate-ns"

NS_NAMES = {"warpgate-admin", "warpgate-dev", "ntfy", "warpgate-approvals"}
# The secretName contract C07/C08/C09 pin against, RE-GRADED by C26 (task
# C / AC4): the roster shrinks to the two bastions — warpgate.tls_cert_secret
# is mounted into the pod for its own listener, so those two pairs stay with
# unchanged names and dnsNames, while ntfy-tls and warpgate-approvals-tls
# retire because nothing reads them after the front doors moved.
TLS_SECRET_CONTRACT = {"warpgate-admin-tls", "warpgate-dev-tls"}
PSS_LABELS = ("pod-security.kubernetes.io/enforce",
              "pod-security.kubernetes.io/audit",
              "pod-security.kubernetes.io/warn")


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


def merged_chart_ready() -> bool:
    return (CHART_DIR / "Chart.yaml").is_file()


def scaffold_values() -> dict:
    """The merged chart's `scaffold` role block (task A moves the roster
    under it). Absent pre-merge — the loud fail names the chunk."""
    vals = yaml.safe_load((CHART_DIR / "values.yaml").read_text()) or {}
    blk = vals.get("scaffold")
    assert isinstance(blk, dict), (
        "C24: charts/warpgate/values.yaml carries no scaffold: role block — "
        "the consolidation has not landed (designed red)"
    )
    return blk


def _render(overlay: dict | None = None) -> list[dict]:
    assert merged_chart_ready(), "charts/warpgate/Chart.yaml absent"
    cmd = ["helm", "template", RELEASE, str(CHART_DIR)]
    with tempfile.TemporaryDirectory(prefix="scaffold-test-") as tmp:
        if overlay is not None:
            element = ci.deep_merge(ci.seat_element(RELEASE), overlay)
            ov = Path(tmp) / "overlay.yaml"
            ov.write_text(yaml.safe_dump(element))
            cmd += ["-f", str(ov)]
        else:
            ov = Path(tmp) / "overlay.yaml"
            ov.write_text(yaml.safe_dump(ci.seat_element(RELEASE)))
            cmd += ["-f", str(ov)]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
        if out.returncode != 0:
            raise AssertionError(f"helm template failed (rc={out.returncode}):\n{out.stderr[-3000:]}")
        return [d for d in yaml.safe_load_all(out.stdout) if d]


@functools.lru_cache(maxsize=None)
def _canonical() -> tuple:
    return tuple(json.dumps(d, sort_keys=True, default=str) for d in _render())


def canonical_docs() -> list[dict]:
    return [json.loads(s) for s in _canonical()]


def find(docs: list[dict], kind: str) -> list[dict]:
    return [d for d in docs if d.get("kind") == kind]


def namespace_list() -> list[str]:
    entries = scaffold_values().get("namespaces")
    assert isinstance(entries, list) and entries, (
        "C24: the scaffold role block carries no namespaces: list"
    )
    return [str(e.get("name")) for e in entries]


def lab_login_json_path() -> str:
    """The login store's jsonPath read out of the lab chart's RENDERED output
    (carried verbatim from test_ns_surface.py: a paraphrase passes a naive
    test and fails at refresh)."""
    esb = CHART_DIR.parent / "external-secrets-bitwarden"
    out = subprocess.run(
        ["helm", "template", "esb", str(esb),
         "--show-only", "templates/bitwarden-secret-store.yaml",
         "--set", "namespace=default"],
        capture_output=True, text=True, timeout=300,
    )
    assert out.returncode == 0, out.stderr[-2000:]
    for d in yaml.safe_load_all(out.stdout):
        if not d:
            continue
        if (d.get("kind") == "SecretStore"
                and (d.get("metadata") or {}).get("name") == "bitwarden-login"):
            hook = ((d.get("spec") or {}).get("provider") or {}).get("webhook") or {}
            path = (hook.get("result") or {}).get("jsonPath")
            assert path, "the lab chart's rendered bitwarden-login store carries no jsonPath"
            return path
    raise AssertionError("the lab chart renders no bitwarden-login SecretStore")


_ok, _reason = helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)


# --- C06 AC1: four namespaces with PSS labels + the per-entry override plant ----


@_requires_helm
def test_four_namespaces_with_pss_labels():
    docs = canonical_docs()
    nss = find(docs, "Namespace")
    names = {n["metadata"]["name"] for n in nss}
    assert names == NS_NAMES, f"C06 AC1: rendered Namespaces {sorted(names)} != {sorted(NS_NAMES)}"
    for n in nss:
        labels = n["metadata"].get("labels") or {}
        for lbl in PSS_LABELS:
            assert lbl in labels, f"C06 AC1: Namespace {n['metadata']['name']} lacks label {lbl}"
        assert labels[PSS_LABELS[0]] == "restricted", (
            f"C06 AC1: Namespace {n['metadata']['name']} enforces {labels[PSS_LABELS[0]]!r}, want restricted"
        )
        assert labels.get("pod-security.kubernetes.io/enforce-version"), (
            f"C06 AC1: Namespace {n['metadata']['name']} lacks a pss-version pin"
        )
    entries = scaffold_values().get("namespaces")
    planted = [dict(e) for e in entries]
    planted[0]["pss"] = "baseline"
    plant_docs = _render({"scaffold": {"namespaces": planted}})
    plant_nss = {n["metadata"]["name"]: n for n in find(plant_docs, "Namespace")}
    changed = [name for name in NS_NAMES
               if (plant_nss[name]["metadata"].get("labels") or {}).get(PSS_LABELS[0]) != "restricted"]
    assert changed == [str(entries[0].get("name"))], (
        f"C06 AC1: the pss plant changed {sorted(changed)}, want exactly {entries[0].get('name')!r}"
    )


# --- C06 AC2 + C21 AC2/AC6: one solver-token ExternalSecret per CERTAIN namespace ------
# C26 re-grade (task C / AC4): the solver leg exists only where a Certificate
# exists, so the pair shrinks to the two bastions — the sentinel↔custom-values
# leg does not move (C22's pairing site stands; the roster shrinks around it).


@_requires_helm
def test_solver_secret_per_namespace():
    docs = canonical_docs()
    ess = find(docs, "ExternalSecret")
    want_ns = {"warpgate-admin", "warpgate-dev"}
    assert len(ess) == 2, (
        f"C26 AC4: expected one solver ExternalSecret per certificate-issuing "
        f"namespace (the two bastions), got {len(ess)}"
    )
    seen_ns = set()
    for es in ess:
        ns = es["metadata"].get("namespace")
        assert ns in want_ns, f"C26 AC4: ExternalSecret lands in unexpected namespace {ns!r}"
        seen_ns.add(ns)
        spec = es["spec"]
        sr = spec.get("secretStoreRef") or {}
        assert sr.get("kind") == "SecretStore", (
            f"C21 AC2: secretStoreRef kind {sr.get('kind')!r} — namespace-local "
            "SecretStores only, no cluster-scoped kind"
        )
        assert sr.get("name") == "bitwarden-login", (
            f"C21 AC2: secretStoreRef names {sr.get('name')!r}, want bitwarden-login"
        )
        target = spec.get("target") or {}
        assert target.get("name") == "cert-manager-solver-token", (
            f"C06 AC2: target Secret is {target.get('name')!r}, want cert-manager-solver-token"
        )
        for d in spec.get("data") or []:
            rr = d.get("remoteRef") or {}
            assert rr.get("property") == "password", (
                f"C21 AC6: remoteRef carries property {rr.get('property')!r}, want password (D-O)"
            )
    assert seen_ns == want_ns, f"C26 AC4: namespaces covered {sorted(seen_ns)}, want {sorted(want_ns)}"


# --- C06 AC3, re-graded by C26 (task C / AC4): two Certificates, the bastion pairs -------


@_requires_helm
def test_certificate_per_host_and_secret_name():
    docs = canonical_docs()
    certs = find(docs, "Certificate")
    assert len(certs) == 2, (
        f"C26 AC4: the scaffold roster issues {len(certs)} Certificate(s) "
        f"({sorted(c['metadata'].get('name') for c in certs)}), want exactly 2 "
        f"— ntfy-tls and warpgate-approvals-tls retire with the front doors"
    )
    secrets = {c["spec"].get("secretName") for c in certs}
    assert secrets == TLS_SECRET_CONTRACT, (
        f"C26 AC4: Certificate secretNames {sorted(secrets)} != contract {sorted(TLS_SECRET_CONTRACT)}"
    )
    for c in certs:
        ns = c["metadata"].get("namespace")
        assert ns in ("warpgate-admin", "warpgate-dev"), (
            f"C26 AC4: Certificate lands in unexpected namespace {ns!r}"
        )
        issuer = c["spec"].get("issuerRef") or {}
        assert issuer.get("name") == "letsencrypt-prod" and issuer.get("kind") == "ClusterIssuer", (
            f"C06 AC3: issuerRef {issuer!r} != letsencrypt-prod/ClusterIssuer"
        )
        dns = c["spec"].get("dnsNames") or []
        assert dns and all(h.endswith(".gpu.spencerslab.com") for h in dns), (
            f"C06 AC3: dnsNames {dns!r} are not resolved cluster-scoped hosts"
        )
    # The two bastions keep their dnsNames unchanged (C26 AC4); the roster's
    # other entries keep their Namespace/store rows but issue no Certificate.
    for e in scaffold_values().get("namespaces") or []:
        ns = str(e.get("name"))
        if ns not in ("warpgate-admin", "warpgate-dev"):
            continue
        for host in e.get("hosts") or []:
            want_dns = f"{host}.gpu.spencerslab.com"
            matching = [c for c in certs
                        if c["metadata"].get("namespace") == ns
                        and want_dns in (c["spec"].get("dnsNames") or [])]
            assert matching, (
                f"C26 AC4: no Certificate in namespace {ns} carries dnsName {want_dns}"
            )


# --- C06 AC4: createNamespaces gate -------------------------------------------------


@_requires_helm
def test_create_namespaces_gate():
    docs = _render({"scaffold": {"createNamespaces": False}})
    nss = find(docs, "Namespace")
    assert not nss, f"C06 AC4: createNamespaces=false still renders {len(nss)} Namespace objects"
    assert find(docs, "ExternalSecret"), "C06 AC4: the gate removed the ExternalSecrets too"
    assert find(docs, "Certificate"), "C06 AC4: the gate removed the Certificates too"


# --- C06 AC5: no sentinel in the resolved render ------------------------------------


@_requires_helm
def test_no_sentinels_when_overridden():
    for d in canonical_docs():
        blob = json.dumps(d)
        assert "OVERRIDE_" not in blob, (
            f"C06 AC5: OVERRIDE_ sentinel renders in {d.get('kind')} "
            f"{d.get('metadata', {}).get('name')}"
        )


# --- C21 AC4/AC7: one namespace-local bitwarden-login store per listed namespace ----


@_requires_helm
def test_per_namespace_pm_stores():
    docs = canonical_docs()
    stores = find(docs, "SecretStore")
    listed = namespace_list()
    by_ns = {}
    for s in stores:
        md = s.get("metadata") or {}
        by_ns.setdefault(md.get("namespace"), []).append(md.get("name"))
        assert md.get("name") == "bitwarden-login", (
            f"C21 AC4: store {md.get('name')!r} renders — exactly one store kind"
        )
        hook = ((s.get("spec") or {}).get("provider") or {}).get("webhook") or {}
        url = str(hook.get("url", ""))
        assert "bitwarden-cli.default.svc.cluster.local:8087" in url, (
            f"C21 AC4: store URL {url!r} does not dial the shared bw-cli by FQDN"
        )
        got_path = (hook.get("result") or {}).get("jsonPath")
        assert got_path == lab_login_json_path(), (
            f"C21 AC4: jsonPath {got_path!r} != the lab chart's rendered login spelling"
        )
    assert sorted(by_ns) == sorted(listed), (
        f"C21 AC4: stores land in {sorted(by_ns)}, want one per listed namespace"
    )
    for ns, names in by_ns.items():
        assert len(names) == 1, f"C21 AC4: namespace {ns} carries {len(names)} stores, want 1"
    kinds = {d.get("kind") for d in docs}
    assert "ClusterSecretStore" not in kinds, (
        "C21 AC4: a cluster-scoped store kind renders — namespace-local stores only"
    )


@_requires_helm
def test_no_store_outside_the_namespace_list():
    """The store set is list-driven: a planted entry moves the store set with
    it, and no store renders outside the list (C21 AC4/AC7)."""
    entries = [dict(e) for e in scaffold_values().get("namespaces") or []]
    assert entries, "scaffold role block carries no namespaces: list to plant into"
    planted = [*entries, {"name": "extra-ns", "pss": "restricted", "hosts": ["extra-host"]}]
    docs = _render({"scaffold": {"namespaces": planted}})
    store_nss = {str((s.get("metadata") or {}).get("namespace")) for s in find(docs, "SecretStore")}
    listed = {str(e.get("name")) for e in planted}
    assert store_nss <= listed, f"C21 AC4/AC7: stores render outside the list: {sorted(store_nss - listed)}"
    assert store_nss == listed, (
        f"C21 AC4: the planted entry 'extra-ns' did not move the store set "
        f"({sorted(store_nss)} vs {sorted(listed)}): hard-coded names"
    )


# --- C22 AC2: the app element carries the solver leg (no helm) ----------------------


def test_app_element_carries_the_solver_leg():
    """Carried verbatim from test_ns_surface.py: the element the ApplicationSet
    builds carries the cert-manager-solver-token leg, UUID-shaped — a
    top-level custom-values leg never reaches a per-app chart (D-P). The seat
    KEY survives the merge (C24 task B keeps release/appName identities)."""
    gv = yaml.safe_load((ci.REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml").read_text()) or {}
    cv = yaml.safe_load((ci.REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml").read_text()) or {}
    element = ci.deep_merge({"shared-storage": gv.get("shared-storage")},
                            ci.deep_merge(gv.get(RELEASE) or {}, cv.get(RELEASE) or {}))
    leg = (element.get("bitwardenIds") or {}).get("cert-manager-solver-token")
    assert leg, (
        "C22 AC2: the warpgate-ns app element carries no "
        "bitwardenIds.cert-manager-solver-token leg (D-P)"
    )
    assert re.match(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",
                    str(leg), re.I), (
        f"C22 AC2: the element's solver leg {leg!r} is not UUID-shaped"
    )


# --- C24 AC4: the scaffold seat renders zero workloads -------------------------------


@_requires_helm
def test_scaffold_seat_renders_zero_workloads():
    """C24 AC4: the scaffold seat has no workload at all — every controller
    `enabled: false` at chart default is the default render, and app-template
    emits no library object (a stray Deployment/Service here is the disabled-
    controller leak class services.<name> has no enabled word for)."""
    docs = canonical_docs()
    deps = find(docs, "Deployment")
    svcs = find(docs, "Service")
    assert not deps, f"C24 AC4: the scaffold seat renders {len(deps)} Deployment(s) — zero workloads"
    assert not svcs, f"C24 AC4: the scaffold seat renders {len(svcs)} Service(s) — zero workloads"