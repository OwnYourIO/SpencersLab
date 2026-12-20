# C09 — database shape: no backup/VIP spellings anywhere, the CNPG Cluster
# fields (chunks/C09.md AC3, AC7).
#
# Red posture: DESIGNED RED until C09 dev lands. See warpgate_testlib.py.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import json
import re

import pytest
import yaml

import warpgate_testlib as W

_ok, _reason = W.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = W.deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)


# --- AC11: helm lint clean (the plan's Commands per chart) ---------------------------


@_requires_helm
@_requires_deps
def test_helm_lint_passes():
    import subprocess as sp
    out = sp.run(["helm", "lint", str(W.CHART_DIR)], capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"C09 AC11: helm lint failed:\n{out.stdout[-2000:]}\n{out.stderr[-2000:]}"


# --- AC3: no backup, no VIP, no Barman seat ----------------------------------------


@_requires_helm
@_requires_deps
def test_no_backup_or_vip_spellings():
    banned = ("loadBalancerIP", "externalIPs", "barmanObjectStore", "ObjectStore",
              "ScheduledBackup", "plugin-barman-cloud")
    for name in ("warpgate-admin", "warpgate-dev"):
        blob = W.blob(W.docs_for(name))
        for word in banned:
            assert word not in blob, (
                f"C09 AC3: the {name} render contains {word!r} — owner answers 2 and 10 "
                "drop every VIP and backup spelling (D-7/D-8)"
            )
        # No Cluster `backup:` block.
        for cl in W.find(W.docs_for(name), "Cluster"):
            assert "backup" not in (cl.get("spec") or {}), (
                f"C09 AC3: the {name} Cluster carries a backup block"
            )
    # The seat values carry no Barman plugin seat.
    gpu = yaml.safe_load(W.GPU_VALS.read_text()) or {}
    assert "plugin-barman-cloud" not in json.dumps(gpu.get("charts") or {}), (
        "C09 AC3: services/gpu/prod values carry a plugin-barman-cloud seat"
    )


# --- AC7: the Cluster fields ----------------------------------------------------------


@_requires_helm
@_requires_deps
def test_cluster_fields():
    for name in ("warpgate-admin", "warpgate-dev"):
        docs = W.docs_for(name)
        cl = W.one(docs, "Cluster", "C09 AC7")
        spec = cl["spec"]
        assert spec.get("instances") == 1, f"C09 AC7: {name} Cluster instances {spec.get('instances')!r}"
        assert spec.get("imageName") == W.PG_IMAGE, (
            f"C09 AC7: {name} Cluster imageName {spec.get('imageName')!r}, want {W.PG_IMAGE!r}"
        )
        storage = spec.get("storage") or {}
        assert storage.get("storageClass") == "local-path", (
            f"C09 AC7: {name} storageClass {storage.get('storageClass')!r}"
        )
        assert storage.get("size") == "10Gi", f"C09 AC7: {name} storage size {storage.get('size')!r}"
        assert spec.get("primaryUpdateStrategy") == "unsupervised", (
            f"C09 AC7: {name} primaryUpdateStrategy {spec.get('primaryUpdateStrategy')!r}"
        )
        mon = spec.get("monitoring") or {}
        assert mon.get("enablePodMonitor") is True, (
            f"C09 AC7: {name} monitoring.enablePodMonitor {mon.get('enablePodMonitor')!r}"
        )
        boot = spec.get("bootstrap") or {}
        initdb = boot.get("initdb") or {}
        assert initdb.get("database") == "warpgate", f"C09 AC7: {name} initdb database {initdb.get('database')!r}"
        assert initdb.get("owner") == "warpgate", f"C09 AC7: {name} initdb owner {initdb.get('owner')!r}"
        secret = initdb.get("secret") or {}
        assert secret.get("name") == "warpgate-db-app", (
            f"C09 AC7: {name} initdb secret {secret.get('name')!r}, want warpgate-db-app"
        )
        # The DB secret is basic-auth with the literal username.
        es = [e for e in W.find(docs, "ExternalSecret")
              if "warpgate-db-app" in json.dumps(e)]
        assert es, f"C09 AC7: the {name} render carries no warpgate-db-app ExternalSecret"
        tpl = json.dumps(es[0].get("spec", {}).get("target", {}))
        assert "basic-auth" in tpl, f"C09 AC7: {name} warpgate-db-app is not kubernetes.io/basic-auth"
