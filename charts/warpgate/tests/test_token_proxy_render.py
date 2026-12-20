# C24 task C — the tokenProxy role of the consolidated charts/warpgate: the
# contract the retired token-proxy suite (test_token_proxy_render.py)
# carried (C16 AC4-AC7), re-anchored to the merged chart's `tokenProxy` role
# block and the two proxy seat elements (A-Q22: the proxy joins the merge).
#
# Plus C24 AC4's proxy legs: each seat renders exactly ONE Deployment (its
# own proxy — no approvals or bastion object beside it), and the chart's
# DEFAULT render carries no tokenProxy object at all (the role is off unless
# a seat turns it on — the controllers.<name>.enabled mechanism).
#
# Red posture: DESIGNED RED until C24 dev lands the merged chart.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import functools
import json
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
REPO_ROOT = ci.REPO_ROOT
GPU_VALS = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
GPU_CV = REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"

SEATS = {
    "warpgate-token-proxy-dev": {
        "port": 8611,
        "peer_toolhive": "mcp-ssh-dev",
        "forbidden": "mcp-ssh-admin",
    },
    "warpgate-token-proxy-admin": {
        "port": 8612,
        "peer_toolhive": "mcp-ssh-admin",
        "forbidden": "mcp-ssh-dev",
    },
}
ENV_ROSTER = {"UPSTREAM_URL", "TOKEN_URL", "LISTEN_PORT",
              "CLIENT_ID_FILE", "CLIENT_SECRET_FILE", "REFRESH_MARGIN_S"}


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


_ok, _reason = helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)


def token_proxy_values() -> dict:
    vals = yaml.safe_load((CHART_DIR / "values.yaml").read_text()) or {}
    blk = vals.get("tokenProxy")
    assert isinstance(blk, dict), (
        "C24: charts/warpgate/values.yaml carries no tokenProxy: role block — "
        "the consolidation has not landed (designed red)"
    )
    return blk


def render(app_name: str, seat: bool) -> list[dict]:
    assert (CHART_DIR / "Chart.yaml").is_file(), "charts/warpgate/Chart.yaml absent"
    if seat:
        docs = ci.render_seat(app_name, ci.MERGED_CHART)
        return docs
    # The chart-default render: identity keys alone, no seat element — the
    # role must stay off (the controllers.<name>.enabled default).
    vals = {"domain": "spencerslab.com", "clusterName": "gpu",
            "namespace": "default", "appName": app_name}
    cmd = ["helm", "template", app_name, str(CHART_DIR)]
    with tempfile.TemporaryDirectory(prefix="token-proxy-test-") as tmp:
        ov = Path(tmp) / "overlay.yaml"
        ov.write_text(yaml.safe_dump(vals))
        out = subprocess.run(cmd + ["-f", str(ov)],
                             capture_output=True, text=True, timeout=600)
        assert out.returncode == 0, f"helm template {app_name} failed:\n{out.stderr[-3000:]}"
        return [d for d in yaml.safe_load_all(out.stdout) if d]


def find(docs, kind, name=None):
    out = [d for d in docs if d.get("kind") == kind]
    if name is not None:
        out = [d for d in out if (d.get("metadata") or {}).get("name") == name]
    return out


# --- C16 AC4: the seat render objects, ports and path isolation ------------------------


@pytest.mark.parametrize("app", sorted(SEATS))
@_requires_helm
def test_seat_render_objects_and_port(app):
    want = SEATS[app]
    docs = render(app, seat=True)
    blob = json.dumps(docs, sort_keys=True, default=str)
    assert "OVERRIDE_" not in blob, f"C16 AC4: {app} render carries a sentinel"
    svc = find(docs, "Service", app)
    assert svc, f"C16 AC4: no Service named {app} — the names must be stable"
    assert any(p.get("port") == want["port"] for p in svc[0]["spec"]["ports"]), (
        f"C16 AC4: {app} Service lacks port {want['port']}"
    )
    assert find(docs, "Deployment", app), f"C16 AC4: no Deployment {app}"
    assert find(docs, "ExternalSecret"), f"C16 AC4: no ExternalSecret for {app}"
    assert find(docs, "NetworkPolicy"), f"C16 AC4: no NetworkPolicy for {app}"
    assert not find(docs, "Ingress"), (
        f"C16 AC4: {app} renders an Ingress — nothing here is published"
    )
    assert want["peer_toolhive"] in blob, (
        f"C16 AC4: {app} does not name its ToolHive proxy ({want['peer_toolhive']})"
    )
    assert want["forbidden"] not in blob, (
        f"C16 AC4: {app} names the peer path ({want['forbidden']}) — the secrets must never share a pod"
    )


# --- C16: the env roster, security context and probes ------------------------------------


@pytest.mark.parametrize("app", sorted(SEATS))
@_requires_helm
def test_seat_env_roster_and_security_context(app):
    docs = render(app, seat=True)
    dep = find(docs, "Deployment", app)[0]
    c = dep["spec"]["template"]["spec"]["containers"][0]
    env = {e.get("name") for e in c.get("env", []) if isinstance(e, dict)}
    missing = ENV_ROSTER - env
    assert not missing, f"C16: {app} container env lacks {sorted(missing)}"
    sc = c.get("securityContext") or {}
    assert sc.get("runAsNonRoot") is True and sc.get("runAsUser") == 1000, (
        f"C16: {app} security context is not the uid-1000 non-root shape"
    )
    assert "ALL" in [str(x).upper() for x in
                     ((sc.get("capabilities") or {}).get("drop") or [])], (
        f"C16: {app} does not drop ALL capabilities"
    )
    assert sc.get("readOnlyRootFilesystem") is True, (
        f"C16: {app} lacks readOnlyRootFilesystem"
    )
    assert any(vm.get("mountPath") == "/tmp" for vm in c.get("volumeMounts", [])), (
        f"C16: {app} has no /tmp mount"
    )
    probes = [k for k in ("startupProbe", "readinessProbe") if c.get(k)]
    assert len(probes) >= 2, (
        f"C16: {app} carries probes {probes}, want startup + readiness"
    )


# --- C16 AC5 (re-anchored): the chart default carries no tokenProxy object ---------------


@_requires_helm
def test_default_render_has_no_token_proxy_object():
    """The role-gating leg the merge adds: with no seat element the
    tokenProxy role is OFF — the pre-merge AC5 ('no ExternalSecret, no
    Deployment at chart defaults') is graded here in the merged chart's
    shape, where other roles may render: the law is that no object named for
    the proxy path exists unless a seat turns the role on."""
    docs = render("warpgate-token-proxy-dev", seat=False)
    blob = json.dumps(docs, sort_keys=True, default=str)
    assert "warpgate-token-proxy" not in blob, (
        "C24/C16 AC5: the chart-default render carries a tokenProxy object — "
        "the role is not off at chart default"
    )


# --- C16 AC6: the netpol egress set -------------------------------------------------------


@_requires_helm
def test_netpol_egress_set():
    app = "warpgate-token-proxy-dev"
    docs = render(app, seat=True)
    # C25 moved the MCP-path netpols into the seat render (helm orders parent
    # templates by filename, so an index-0 find grades mcp-ssh-dev first);
    # the token-proxy netpol is named for the seat ({{ .Values.appName }}),
    # so key by NAME — the moved netpols must not shift this grade.
    np = find(docs, "NetworkPolicy", app)[0]
    spec = np["spec"]
    assert "Ingress" in (spec.get("policyTypes") or []), (
        "C16 AC6: policyTypes lacks Ingress"
    )
    ing = spec.get("ingress") or []
    assert ing, "C16 AC6: no ingress rule"
    ing_blob = json.dumps(ing)
    assert "coder" in ing_blob, "C16 AC6: the ingress does not name the Coder workspace from-legs"
    assert "from: []" not in ing_blob and '"from": []' not in ing_blob, (
        "C16 AC6: an empty from rule admits everyone"
    )
    eg = spec.get("egress") or []
    ports = {p.get("port") for r in eg for p in r.get("ports") or []}
    assert 53 in ports, "C16 AC6: no DNS egress"
    assert 8080 in ports, "C16 AC6: no egress to the ToolHive proxy on 8080"
    assert 443 in ports, "C16 AC6: no ports-only 443 ceiling for the Keycloak issuer"
    eg_blob = json.dumps(eg)
    peer = SEATS[app]["forbidden"]
    assert peer not in eg_blob, f"C16 AC6: the egress names the peer ToolHive proxy ({peer})"


# --- C16 AC7: the sentinel pairing and placeholder shape (values-level, carried) ----------


def test_sentinel_pairing_and_placeholder_shape():
    gv = yaml.safe_load(GPU_VALS.read_text()) or {}
    cv = yaml.safe_load(GPU_CV.read_text()) or {}
    ids = cv.get("bitwardenIds") or {}
    legs = {k: str(v) for k, v in ids.items() if "openchamber" in str(k)}
    assert len(legs) == 2, (
        f"C16 AC7: custom-values carries {sorted(legs)} openchamber legs, want 2"
    )
    for k, v in legs.items():
        assert v.startswith("<PLACEHOLDER:"), (
            f"C16 AC7: leg {k}={v!r} is not a <PLACEHOLDER: …> — no invented UUID"
        )
    for app in SEATS:
        blk = gv.get(app)
        assert isinstance(blk, dict), f"C16 AC7: no sibling {app}: block"
        e = (gv.get("charts") or {}).get(app)
        assert e, f"C16 AC7: no charts: entry for {app}"
        assert e.get("namespace") == "default", (
            f"C16 AC7: {app} namespace {e.get('namespace')!r}, want default (D-J)"
        )


# --- C24 AC4: exactly one Deployment per seat, no approvals or bastion object --------------


@pytest.mark.parametrize("app", sorted(SEATS))
@_requires_helm
def test_proxy_seat_renders_only_its_own_role(app):
    """C24 AC4: each proxy seat renders its one Deployment and no approvals
    object; the seat blob names neither the approvals secret nor a bastion
    kind."""
    docs = render(app, seat=True)
    deps = find(docs, "Deployment")
    assert len(deps) == 1, (
        f"C24 AC4: {app} renders {len(deps)} Deployments, want exactly 1"
    )
    img = str(deps[0]["spec"]["template"]["spec"]["containers"][0].get("image", ""))
    assert "warpgate-token-proxy" in img, (
        f"C24 AC4: the one Deployment is {img!r}, not the token proxy"
    )
    blob = json.dumps(docs, sort_keys=True, default=str)
    assert "warpgate-approvals-tokens" not in blob, (
        f"C24 AC4: {app} renders the approvals token Secret — approvals objects leaked"
    )
    kinds = {d.get("kind") for d in docs}
    assert "Cluster" not in kinds and "Job" not in kinds, (
        f"C24 AC4: {app} renders bastion kinds (Cluster/Job) — bastion objects leaked"
    )