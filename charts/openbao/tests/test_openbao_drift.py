# C14 — charts/openbao: the repo-side drift contract (chunks/C14.md AC1, AC8;
# the unseal read RE-ANCHORED by chunks/C21.md AC3/AC4/AC6 — the 2026-12-19
# Password-Manager-only ruling: the lab's PM stores are namespaced in
# `default`, so this chart renders its own bitwarden-login SecretStore into
# `openbao` and reads the item's password, no custom field, no project list).
#
# Graded here:
#   the sentinel↔custom-values pairing for openbao-unseal-key is 1:1;
#   the base appset carries the ticket's declared elements (each exactly
#   once — a DELTA grade, never an absolute snapshot, per the final-review
#   finding), with the openbao element carrying namespace: openbao;
#   this chart renders NO kind: Namespace (the scaffold role (charts/warpgate) stays the
#   only namespace owner in the ticket — C06's rule);
#   the unseal ExternalSecret reads the namespace-local bitwarden-login
#   SecretStore with property: password at spec level (C21).
#
# Red posture: DESIGNED RED until C14 dev lands. Skip ONLY on missing
# helm/dependency.
#
# Run per-directory: python3 -m pytest charts/openbao/tests -q

from __future__ import annotations

import json
import subprocess
import tempfile
from pathlib import Path

import pytest
import yaml

import openbao_testlib as O

_ok, _reason = O.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
REPO = O.REPO_ROOT
GPU_VALS = REPO / "services" / "gpu" / "prod" / "values.yaml"
GPU_CV = REPO / "custom-values" / "gpu" / "prod-values.yaml"


def test_sentinel_pairing_is_one_to_one():
    gv = yaml.safe_load(GPU_VALS.read_text()) or {}
    cv = yaml.safe_load(GPU_CV.read_text()) or {}
    chart_vals_path = O.CHART_DIR / "values.yaml"
    sentinels = 0
    if chart_vals_path.is_file():
        blob = yaml.safe_dump(yaml.safe_load(chart_vals_path.read_text()) or {})
        sentinels += blob.count("OVERRIDE_VIA_CUSTOM_VALUES")
    seat = gv.get("openbao") or {}
    sentinels += json.dumps(seat).count("OVERRIDE_VIA_CUSTOM_VALUES")
    assert sentinels >= 1, (
        "C14: no OVERRIDE_VIA_CUSTOM_VALUES sentinel for the openbao seat — "
        "the bitwardenIds triple is not wired"
    )
    legs = (cv.get("openbao") or {}).get("bitwardenIds") or {}
    unseal_legs = [k for k in legs if "unseal" in str(k)]
    assert len(unseal_legs) == 1, (
        f"C14: custom-values carries {unseal_legs!r} unseal legs, want exactly 1"
    )
    val = str(legs[unseal_legs[0]])
    assert val.startswith("<PLACEHOLDER:") or (
        len(val) == 36 and val.count("-") == 4
    ), f"C14: the unseal leg {val!r} is neither a UUID nor a <PLACEHOLDER: …>"


@_requires_helm
def test_appset_names_openbao_and_ticket_delta():
    base = REPO / "charts" / "base"
    if not list((base / "charts").glob("argo-cd-*.tgz")):
        pytest.skip("base subcharts missing (run: helm dependency build charts/base)")
    with tempfile.TemporaryDirectory(prefix="openbao-drift-") as tmp:
        out = subprocess.run(
            ["helm", "template", "base", str(base), "-f", str(GPU_VALS),
             "--set", "serviceName=gpu", "--set", "domain=spencerslab.com",
             "--set", "clusterName=gpu",
             "--show-only", "templates/appset-charts.yaml"],
            capture_output=True, text=True, timeout=600,
        )
        assert out.returncode == 0, out.stderr[-2000:]
    doc = yaml.safe_load(out.stdout)
    els = doc["spec"]["generators"][0]["matrix"]["generators"][1]["list"]["elements"]
    names = [e["appName"] for e in els]
    by = {e["appName"]: e for e in els}
    # DELTA, never a snapshot (final-review finding): a whole-tree ABSOLUTE
    # count cannot coexist with a later chunk's AC — C16's two token-proxy
    # seats moved the tree from 36 to 38 after C14's own commit. The
    # durable arms are the ticket's declared additions, each present
    # exactly once (openbao's +1 is its single element), and no duplicate.
    TICKET_ADDED = {
        "ntfy", "openbao", "warpgate-admin", "warpgate-approvals",
        "warpgate-dev", "warpgate-ns",
        "warpgate-token-proxy-admin", "warpgate-token-proxy-dev",
    }
    missing = TICKET_ADDED - set(names)
    assert not missing, (
        f"C14 AC8: ticket-declared appset elements missing: {sorted(missing)}"
    )
    dups = {n for n in names if names.count(n) > 1}
    assert not dups, f"C14 AC8: duplicate appset elements: {sorted(dups)}"
    e = by.get("openbao")
    assert e, "C14 AC8: no appName openbao element"
    assert e.get("namespace") == "openbao", (
        f"C14 AC8: element namespace {e.get('namespace')!r}, want openbao"
    )


def test_chart_renders_no_namespace_object():
    tpl_dir = O.CHART_DIR / "templates"
    if not tpl_dir.is_dir():
        pytest.fail(
            "charts/openbao/templates absent — C14 has not landed yet "
            "(designed-red)"
        )
    for p in tpl_dir.glob("*.yaml"):
        assert "kind: Namespace" not in p.read_text(), (
            f"C14: {p.name} renders a Namespace — the scaffold role stays "
            "the only namespace owner in the ticket"
        )


@_requires_helm
def test_unseal_reads_the_local_login_store():
    """C21 AC3/AC4/AC6: the unseal ES hoists to a spec-level
    secretStoreRef {bitwarden-login, SecretStore}, the store renders in the
    SAME namespace with the bw-cli FQDN, and the read is the item's
    password (D-O retires the addendum's unseal_key custom field). The
    store-presence arm is the falsifier's guard: delete the store template
    and this leg reddens — no vacuous pass on the ES alone."""
    docs = O.render(seat=True)
    ess = [d for d in docs if d.get("kind") == "ExternalSecret"
           and d["metadata"]["name"] == "openbao-unseal"]
    assert ess, "C21: the openbao-unseal ExternalSecret does not render"
    spec = ess[0]["spec"]
    sr = spec.get("secretStoreRef") or {}
    assert {"name": sr.get("name"), "kind": sr.get("kind")} == {
        "name": "bitwarden-login", "kind": "SecretStore"
    }, f"C21 AC3: spec-level secretStoreRef {sr!r}, want bitwarden-login/SecretStore"
    data = spec.get("data") or []
    assert len(data) == 1 and data[0].get("secretKey") == "unsealKey", (
        f"C21 AC3: data legs {[d.get('secretKey') for d in data]}, want one 'unsealKey'"
    )
    item = data[0]
    assert not item.get("sourceRef"), (
        "C21 AC3: a per-item sourceRef wrapper survived — one store needs a "
        "spec-level secretStoreRef only"
    )
    rr = item.get("remoteRef") or {}
    assert rr.get("property") == "password", (
        f"C21 AC6: remoteRef property {rr.get('property')!r}, want password "
        "(D-O: the unseal key is the item's password, no custom field)"
    )
    target = spec.get("target") or {}
    tmpl = target.get("template") or {}
    assert tmpl.get("engineVersion") == "v2", (
        f"C21 AC3: template engineVersion {tmpl.get('engineVersion')!r}, want v2"
    )
    assert target.get("deletionPolicy") == "Delete", (
        f"C21 AC3: target.deletionPolicy {target.get('deletionPolicy')!r}, want Delete"
    )
    stores = [d for d in docs if d.get("kind") == "SecretStore"]
    assert len(stores) == 1, (
        f"C21 AC4: {len(stores)} SecretStores render, want exactly one bitwarden-login"
    )
    store = stores[0]
    md = store.get("metadata") or {}
    assert md.get("name") == "bitwarden-login", (
        f"C21 AC4: the store is named {md.get('name')!r}, want bitwarden-login"
    )
    assert md.get("namespace") == "openbao", (
        f"C21 AC4: the store lands in {md.get('namespace')!r}, want openbao — "
        "the lab's default-namespace stores cannot serve another namespace"
    )
    hook = ((store.get("spec") or {}).get("provider") or {}).get("webhook") or {}
    url = str(hook.get("url", ""))
    assert "bitwarden-cli.default.svc.cluster.local:8087" in url, (
        f"C21 AC4: store URL {url!r} does not dial the shared bw-cli by FQDN"
    )