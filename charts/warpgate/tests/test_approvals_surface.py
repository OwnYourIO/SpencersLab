# C24 task C — the approvals role of the consolidated charts/warpgate: the
# contract the retired approvals suite (test_approvals_surface.py) carried
# (C08 AC1-AC7, C21/C22 store legs), re-anchored to the merged chart's
# `approvals` role block and the approvals seat element.
#
# Plus C24 AC4's approvals leg: the seat renders exactly ONE Deployment
# (the approval service — no bastion, no proxy object beside it) and no
# stray Service for a disabled controller.
#
# Red posture: DESIGNED RED until C24 dev lands the merged chart.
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
REPO_ROOT = ci.REPO_ROOT
APPROVALS_CONTAINER = REPO_ROOT / "containers" / "warpgate-approvals"

RELEASE = "warpgate-approvals"
# C26 re-grade (task A / AC1): the chart-owned Ingress retires — the front
# door moves onto the generic route behind the gpu-warpgate-approvals alias
# (graded in test_c26_front_doors.py). The kind SET then loses one more
# member: owner decision 2026-12-20 dropped the approvals NetworkPolicy
# (the second ruling of the bastion-policy class — it rendered I-5/I-8 into
# ipBlock.cidr and would have refused the live apply minutes after the
# bastion one did), leaving exactly three kinds.
EXPECTED_KINDS = {"Deployment", "Service", "ExternalSecret"}
HOST_TOKEN_DIR = "/etc/approvals/hosts"
PINNED_ENV = {"NTFY_BASE_URL", "NTFY_PUBLISH_TOKEN", "TOPIC_DEV", "TOPIC_ADMIN",
              "REQUEST_TTL_S", "HOST_TOKEN_DIR"}
APPROVALS_TLS = "warpgate-approvals-tls"
LOGIN_STORE = {"name": "bitwarden-login", "kind": "SecretStore"}


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


def chart_values() -> dict:
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text()) or {}


def approvals_values() -> dict:
    blk = chart_values().get("approvals")
    assert isinstance(blk, dict), (
        "C24: charts/warpgate/values.yaml carries no approvals: role block — "
        "the consolidation has not landed (designed red)"
    )
    return blk


def sentinel_legs() -> list[str]:
    """The bitwardenIds key names the merged chart's values carry as
    sentinels under the approvals role (besides ntfy-publish-token, which
    the element's custom-values leg already fills)."""
    out = []

    def walk(node):
        if isinstance(node, dict):
            for k, v in node.items():
                if isinstance(v, str) and v == "OVERRIDE_VIA_CUSTOM_VALUES":
                    out.append(str(k))
                else:
                    walk(v)
        elif isinstance(node, list):
            for v in node:
                walk(v)

    walk(approvals_values())
    return [k for k in out if k != "ntfy-publish-token"]


def _render(overlay: dict | None = None) -> list[dict]:
    assert (CHART_DIR / "Chart.yaml").is_file(), "charts/warpgate/Chart.yaml absent"
    element = ci.deep_merge(ci.seat_element(RELEASE), overlay or {})
    ids = element.setdefault("bitwardenIds", {})
    for k in sentinel_legs():
        ids.setdefault(k, "test-uuid")
    ids.setdefault("ntfy-publish-token", "test-uuid")
    cmd = ["helm", "template", RELEASE, str(CHART_DIR)]
    with tempfile.TemporaryDirectory(prefix="approvals-test-") as tmp:
        ov = Path(tmp) / "overlay.yaml"
        ov.write_text(yaml.safe_dump(element))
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


def find(docs: list[dict], kind: str, name: str | None = None) -> list[dict]:
    out = [d for d in docs if d.get("kind") == kind]
    if name is not None:
        out = [d for d in out if (d.get("metadata") or {}).get("name") == name]
    return out


def main_container(docs: list[dict]) -> dict:
    dep = find(docs, "Deployment")[0]
    ctrs = dep["spec"]["template"]["spec"]["containers"]
    assert len(ctrs) == 1, f"the approval service ships exactly one container, got {len(ctrs)}"
    return ctrs[0]


def hosts_list() -> list[dict]:
    hosts = approvals_values().get("hosts")
    assert isinstance(hosts, list) and hosts, (
        "C24: the approvals role block carries no hosts: list — owner answer 5's "
        "two sample targets must be the seeded inventory"
    )
    return hosts


_ok, _reason = helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)


# --- C08 AC1, re-graded by C26 + the 2026-12-20 approvals drop: the kind set is exactly three ---------------------------


@_requires_helm
def test_kind_set_is_exactly_three():
    docs = canonical_docs()
    kinds = {d.get("kind") for d in docs}
    assert kinds == EXPECTED_KINDS, (
        f"C08 AC1: rendered kinds {sorted(kinds)} != {sorted(EXPECTED_KINDS)}"
    )
    ctr = main_container(docs)
    img = str(ctr.get("image", ""))
    assert "curatedforest/warpgate-approvals" in img, (
        f"C08 AC1: image {img!r} is not the forge-registry C03 image path"
    )
    assert ":main" in img or re.search(r":\d{4}\.\d+\.\d+", img), (
        f"C08 AC1: image {img!r} carries neither the :main brand-new pin nor a calendar tag"
    )
    assert ctr.get("imagePullPolicy") == "Always", (
        f"C08 AC1: imagePullPolicy {ctr.get('imagePullPolicy')!r}, want Always"
    )
    vals_text = (CHART_DIR / "values.yaml").read_text()
    assert re.search(r"yy\.mm\.N|calendar tag|follow-up", vals_text), (
        "C08 AC1: the values carry no named follow-up to the first calendar tag"
    )


# --- C08 AC2 + C21 AC6 + C22/D-Q: the ExternalSecret shape and store -----------------


@_requires_helm
def test_secret_shape_and_store():
    docs = canonical_docs()
    es = find(docs, "ExternalSecret")
    assert len(es) == 1, f"C08 AC2: expected exactly one ExternalSecret, got {len(es)}"
    spec = es[0]["spec"]
    sr = spec.get("secretStoreRef") or {}
    assert {"name": sr.get("name"), "kind": sr.get("kind")} == LOGIN_STORE, (
        f"C21 AC6: secretStoreRef {sr!r}, want {LOGIN_STORE}"
    )
    target = spec.get("target") or {}
    assert target.get("deletionPolicy") == "Delete", (
        f"C08 AC2: target.deletionPolicy {target.get('deletionPolicy')!r}, want Delete"
    )
    assert spec.get("deletionPolicy") is None, (
        "C22/D-Q: a spec-level deletionPolicy is pruned by the served CRD"
    )
    assert not spec.get("dataFrom"), "C08 AC2: dataFrom present — one read per leg"
    data = spec.get("data") or []
    keys = [d.get("secretKey") for d in data]
    assert "NTFY_PUBLISH_TOKEN" in keys, f"C08 AC2: no NTFY_PUBLISH_TOKEN key ({keys})"
    for h in hosts_list():
        assert h.get("name") in keys, f"C08 AC2: no per-host key {h.get('name')!r} ({keys})"
    for d in data:
        rr = d.get("remoteRef") or {}
        assert rr.get("property") == "password", (
            f"C21 AC6: remoteRef carries property {rr.get('property')!r}, want password (D-O)"
        )
    planted = {"approvals": {"hosts": [*hosts_list(),
                                       {"name": "plant-host", "bitwardenIdKey": "plant-key"}]}}
    docs2 = _render(planted)
    es2 = find(docs2, "ExternalSecret")[0]
    keys2 = [d.get("secretKey") for d in (es2["spec"].get("data") or [])]
    assert "plant-host" in keys2 and len(keys2) == len(keys) + 1, (
        f"C08 AC2: the planted host did not add a Secret key ({keys2})"
    )


@_requires_helm
def test_empty_leg_plant_and_retired_host_delete():
    """The fail-closed pair C08 shipped, unchanged by C21/C24: an empty leg
    renders an empty remoteRef key, and a retired host loses its key under
    deletionPolicy Delete."""
    element = ci.seat_element(RELEASE)
    element.setdefault("bitwardenIds", {})["ntfy-publish-token"] = ""
    for k in sentinel_legs():
        element["bitwardenIds"].setdefault(k, "test-uuid")
    with tempfile.TemporaryDirectory(prefix="approvals-empty-") as tmp:
        ov = Path(tmp) / "overlay.yaml"
        ov.write_text(yaml.safe_dump(element))
        out = subprocess.run(["helm", "template", RELEASE, str(CHART_DIR),
                              "-f", str(ov)],
                             capture_output=True, text=True, timeout=600)
        assert out.returncode == 0, out.stderr[-2000:]
        docs = [d for d in yaml.safe_load_all(out.stdout) if d]
    es = find(docs, "ExternalSecret")[0]
    refs = {d.get("secretKey"): (d.get("remoteRef") or {}).get("key")
            for d in es["spec"].get("data") or []}
    assert refs.get("NTFY_PUBLISH_TOKEN") == "", (
        f"C08: the empty-leg plant rendered {refs.get('NTFY_PUBLISH_TOKEN')!r}, "
        "want an empty id (NotReady-by-construction)"
    )
    hosts = [h for h in hosts_list() if h.get("name") != "host-vm-b"]
    docs2 = _render({"approvals": {"hosts": hosts}})
    es2 = find(docs2, "ExternalSecret")[0]
    keys2 = {d.get("secretKey") for d in es2["spec"].get("data") or []}
    assert "host-vm-b" not in keys2, f"C08: a retired host's key survived ({sorted(keys2)})"
    target2 = es2["spec"].get("target") or {}
    assert target2.get("deletionPolicy") == "Delete", (
        f"C08: the retired-host Delete law moved — {target2.get('deletionPolicy')!r}"
    )
    assert es2["spec"].get("deletionPolicy") is None, "C22/D-Q: spec-level deletionPolicy is pruned"


# --- C08 AC3: no secret literals, sentinel sweep --------------------------------------


@_requires_helm
def test_no_secret_literals():
    for d in canonical_docs():
        blob = json.dumps(d)
        assert "OVERRIDE_" not in blob, (
            f"C08 AC3: OVERRIDE_ sentinel renders in {d.get('kind')} "
            f"{d.get('metadata', {}).get('name')}"
        )
        assert not re.search(r"test-uuid[0-9a-f]", blob), "C08 AC3: a token-shaped literal renders"
    cv = yaml.safe_load((REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml").read_text()) or {}
    legs_home = [cv.get("bitwardenIds") or {},
                 (cv.get("warpgate-approvals") or {}).get("bitwardenIds") or {}]
    for k in sentinel_legs() + ["ntfy-publish-token"]:
        n = sum(1 for home in legs_home if home.get(k) is not None)
        assert n == 1, f"C08 AC3: sentinel key {k!r} has {n} custom-values legs, want exactly 1"


# --- C08 AC4: host tokens are files, not env -------------------------------------------


@_requires_helm
def test_host_tokens_are_files_not_env():
    docs = canonical_docs()
    ctr = main_container(docs)
    dep = find(docs, "Deployment")[0]
    pod = dep["spec"]["template"]["spec"]
    env_names = [e.get("name") for e in (ctr.get("env") or [])]
    assert "NTFY_PUBLISH_TOKEN" in env_names, (
        f"C08 AC4: NTFY_PUBLISH_TOKEN does not ride the environment ({env_names})"
    )
    for h in hosts_list():
        assert h.get("name") not in env_names, (
            f"C08 AC4: host token {h.get('name')!r} rides the environment — files only"
        )
    ht = [e for e in (ctr.get("env") or []) if e.get("name") == "HOST_TOKEN_DIR"]
    assert ht and ht[0].get("value") == HOST_TOKEN_DIR, (
        f"C08 AC4: HOST_TOKEN_DIR is {ht!r}, want {HOST_TOKEN_DIR}"
    )
    vol_blob = json.dumps(pod.get("volumes") or [])
    mounts = {m.get("mountPath") for m in (ctr.get("volumeMounts") or [])}
    assert HOST_TOKEN_DIR in mounts, (
        f"C08 AC4: no volumeMount at {HOST_TOKEN_DIR} ({sorted(m for m in mounts if m)})"
    )
    assert "warpgate-approvals-tokens" in vol_blob, (
        "C08 AC4: no volume sources the warpgate-approvals-tokens Secret"
    )


# --- C08 AC5, re-graded by the 2026-12-20 approvals drop: the policy is gone; grade its ABSENCE -------------------------


@_requires_helm
def test_no_network_policy_exists():
    """Owner decision 2026-12-20 (the second ruling of the bastion-policy
    class): the approvals NetworkPolicy is DROPPED — it rendered I-5/I-8
    into ipBlock.cidr and would have refused the live apply minutes after
    the bastion one did. INVERTED arm, not a deleted one: the C08 AC5
    egress shape (DNS + ntfy port, nothing else) graded on an object that
    no longer exists; the surviving property is the ABSENCE, and the
    falsifier is re-adding any NetworkPolicy to this seat."""
    docs = canonical_docs()
    nps = find(docs, "NetworkPolicy")
    assert not nps, (
        f"C08 AC5 (post-drop): the approvals seat renders {len(nps)} "
        f"NetworkPolicy(ies) "
        f"({[n['metadata'].get('name') for n in nps]}) — the approvals "
        "policy was dropped by owner decision 2026-12-20; a policy here is "
        "the falsifier this arm reddens"
    )


# --- C08 AC6, re-graded by C26 (task A / AC1): the Ingress contract retires -------------


@_requires_helm
def test_ingress_contract_moved_to_the_generic_route():
    """C26: the approvals seat renders ZERO Ingress — the host contract
    moves to the service's generic entry (graded against the umbrella
    render in test_c26_front_doors.py) and the retired
    warpgate-approvals-tls Certificate leaves no reference behind. The
    chunk's falsifier is re-adding a chart Ingress: this arm reddens."""
    docs = canonical_docs()
    ing = find(docs, "Ingress")
    assert not ing, (
        f"C26 AC1: the approvals seat renders {len(ing)} Ingress(es) "
        f"({[i['metadata'].get('name') for i in ing]}) — the front door "
        f"moved onto the generic route; a chart Ingress here is the "
        f"falsifier this arm reddens"
    )
    blob = json.dumps(docs)
    assert APPROVALS_TLS not in blob, (
        f"C26: the retired {APPROVALS_TLS!r} Certificate is still referenced "
        f"in the approvals render — nothing reads it after the move"
    )


# --- C08 AC7: the env matches the C03 README roster ---------------------------------------


@_requires_helm
def test_env_matches_service_contract():
    readme = APPROVALS_CONTAINER / "README.md"
    assert readme.is_file(), "C08 AC7: containers/warpgate-approvals/README.md absent"
    roster = set(re.findall(r"`([A-Z][A-Z0-9_]{2,})`", readme.read_text()))
    assert PINNED_ENV <= roster, f"C08 AC7: the README roster lacks {sorted(PINNED_ENV - roster)}"
    docs = canonical_docs()
    ctr = main_container(docs)
    env_names = {e.get("name") for e in (ctr.get("env") or [])}
    for n in env_names:
        if n is None:
            continue
        assert n in roster or re.match(r"^RATE_LIMIT_", n), (
            f"C08 AC7: rendered env {n!r} is not in the C03 README roster"
        )
    missing = PINNED_ENV - env_names
    dep = find(docs, "Deployment")[0]
    envfrom = json.dumps(dep["spec"]["template"]["spec"]
                         .get("containers", [{}])[0].get("envFrom") or [])
    for n in sorted(missing):
        assert n in envfrom, f"C08 AC7: rendered env lacks {n!r} and no envFrom carries it"


# --- C24 AC4: exactly one Deployment, no bastion or proxy object beside it ---------------


@_requires_helm
def test_approvals_seat_renders_only_its_own_role():
    """C24 AC4: the approvals seat renders one Deployment (the approval
    service) and no proxy/bastion objects — the role-gating mechanism
    (controllers.<name>.enabled + the dependency condition) leaving a stray
    object here is the defect class this leg grades."""
    docs = canonical_docs()
    deps = find(docs, "Deployment")
    assert len(deps) == 1, (
        f"C24 AC4: the approvals seat renders {len(deps)} Deployments, want exactly 1"
    )
    img = str(deps[0]["spec"]["template"]["spec"]["containers"][0].get("image", ""))
    assert "warpgate-approvals" in img, (
        f"C24 AC4: the one Deployment is {img!r}, not the approval service"
    )
    blob = json.dumps(docs, sort_keys=True, default=str)
    for stray in ("mcp-ssh-dev", "mcp-ssh-admin", "warpgate-token-proxy",
                  "openchamber-dev", "openchamber-admin"):
        assert stray not in blob, (
            f"C24 AC4: the approvals seat render names the token-proxy path {stray!r}"
        )
    kinds = {d.get("kind") for d in docs}
    assert "Cluster" not in kinds, (
        "C24 AC4: a CloudNativePG Cluster renders on the approvals seat — bastion objects leaked"
    )
    assert "Job" not in kinds, (
        "C24 AC4: a Job renders on the approvals seat — the bastion seed leaked"
    )