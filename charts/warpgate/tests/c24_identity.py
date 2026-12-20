# C24 identity-harness shared machinery: the six warpgate seats, the
# appset-shaped element builder, and the AC3 object projection.
#
# Why this module exists: the identity harness (test_c24_identity.py) and the
# baseline capture (tests/ad-252-feat-warpgate-implementation/
# capture_c24_baseline.py) must normalize renders with the SAME projection —
# a projection that drifts between the two sides would silently widen or
# narrow AC3's diff. One module, two callers.
#
# AC3 (chunks/C24.md): diffing {kind, metadata.name, metadata.namespace} plus
# the data-carrying fields — spec.remoteRef.key/property, spec.target,
# spec.secretStoreRef, controller image/env/labels, netpol port sets,
# Certificate dnsNames/secretName — between the pre-consolidation renders and
# the consolidated ones must come out EMPTY. The launch brief widens the
# named field list with labels, selectors, ports, env, volumes and secret
# refs; kinds outside the named list project their whole spec (small objects,
# strongest comparison).
#
# Red posture: the fixtures carry the PRE-consolidation renders (captured by
# capture_c24_baseline.py before C24 dev lands); every harness leg is DESIGNED
# RED until the consolidated chart exists — the pre-merge tree renders the
# bastion chart at every seat, which is a non-empty diff by construction.

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import yaml

REPO_ROOT = Path(__file__).resolve().parent.parent.parent.parent
GPU_VALS = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
GPU_CV = REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"
FIXTURE_DIR = REPO_ROOT / "tests" / "ad-252-feat-warpgate-implementation" / "fixtures" / "c24_baseline"

# The six warpgate seats (chunks/C24.md AC1's six shapes: scaffold, admin,
# dev, approvals, proxy-dev, proxy-admin). Seat key == appName == the
# ApplicationSet element key, which C24 task B keeps unchanged. Value: the
# release's destination namespace (the appset parameter).
SEATS = {
    "warpgate-ns": "default",
    "warpgate-admin": "warpgate-admin",
    "warpgate-dev": "warpgate-dev",
    "warpgate-approvals": "warpgate-approvals",
    "warpgate-token-proxy-dev": "default",
    "warpgate-token-proxy-admin": "default",
}

# The pre-merge chart basenames per seat (the capture side). Basenames only,
# never full paths: the AC6 grep grades `charts/<retired>` literals across
# charts/ and tests/, and this module lives in charts/warpgate/tests. The
# full-path map lives in the capture script (suite-dir tooling). After C24
# every seat renders from MERGED_CHART.
PRE_MERGE_CHART_BASE = {
    "warpgate-ns": "warpgate-ns",
    "warpgate-admin": "warpgate",
    "warpgate-dev": "warpgate",
    "warpgate-approvals": "warpgate-approvals",
    "warpgate-token-proxy-dev": "warpgate-token-proxy",
    "warpgate-token-proxy-admin": "warpgate-token-proxy",
}

MERGED_CHART = "charts/warpgate"

# C25 (D-U) moved the four MCP-path objects per seat into the tokenProxy
# role; the C24 baseline froze the PRE-C25 proxy-seat object set, and the
# belt leg forbids a re-capture, so the harness excludes the moved set from
# BOTH sides of the diff — the move's own identity is graded by the C25
# harness against tests/.../fixtures/c25_baseline. Every other object and
# field stays strictly compared.
C25_MOVED = {
    "warpgate-token-proxy-dev": {
        ("ConfigMap", "warpgate-host-key-pub-dev"),
        ("ExternalSecret", "warpgate-mcp-dev-key"),
        ("NetworkPolicy", "mcp-ssh-dev"),
        ("NetworkPolicy", "mcp-ssh-dev-proxy"),
    },
    "warpgate-token-proxy-admin": {
        ("ConfigMap", "warpgate-host-key-pub-admin"),
        ("ExternalSecret", "warpgate-mcp-admin-key"),
        ("NetworkPolicy", "mcp-ssh-admin"),
        ("NetworkPolicy", "mcp-ssh-admin-proxy"),
    },
}


def without_c25_moved(seat: str, objs: list[dict]) -> list[dict]:
    moved = C25_MOVED.get(seat, set())
    return [o for o in objs
            if (o.get("kind"), o.get("name")) not in moved]


# C26 (the front-door move) legitimately changes four seats' object sets
# AFTER the C24 consolidation: it deletes the chart Ingresses, retires two
# scaffold Certificate/solver pairs and adds a default-namespace alias
# Service per HTTP seat. The C24 belt's diff is pre-C24-baseline vs the
# CURRENT render, so those deltas show as unexpected unless excluded here
# (the sanctioned C25_MOVED pattern). Keys are (kind, name, namespace) and
# the alias name is the C24 belt's RELEASE name — this harness renders at
# release=<seat>, so the alias is <seat>, NOT the deploy gpu-<seat> the C26
# harness grades. For warpgate-approvals the (Service, …, default) key also
# drops the colliding library-rendered pod Service (same key as the alias);
# that exclusion is sanctioned — the pod Service is graded by the C26
# harness and the front-doors suite.
C26_DELTA = {
    "warpgate-ns": {
        ("Certificate", "approvals", "warpgate-approvals"),
        ("Certificate", "ntfy", "ntfy"),
        ("ExternalSecret", "cert-manager-solver-token", "ntfy"),
        ("ExternalSecret", "cert-manager-solver-token", "warpgate-approvals"),
    },
    "warpgate-admin": {
        ("Ingress", "warpgate-admin", "warpgate-admin"),
        ("Service", "warpgate-admin", "default"),
    },
    "warpgate-dev": {
        ("Ingress", "warpgate-dev", "warpgate-dev"),
        ("Service", "warpgate-dev", "default"),
    },
    "warpgate-approvals": {
        ("Ingress", "approvals", "warpgate-approvals"),
        ("Service", "warpgate-approvals", "default"),
    },
}


def without_c26_delta(seat: str, objs: list[dict]) -> list[dict]:
    delta = C26_DELTA.get(seat, set())
    return [o for o in objs
            if (o.get("kind"), o.get("name"), o.get("namespace")) not in delta]


# Owner decision 2026-12-20 (DECISIONS.md): the bastion pods' NetworkPolicy
# is DROPPED after the live apply refused it on the I-5 operator placeholder.
# The frozen baselines still carry the captured object; the delta is named
# here — the same belt mechanism C25_MOVED/C26_DELTA use for legitimate
# post-capture deltas — and the capture scripts refuse to re-run (their
# pre-merge proofs are gone), so a re-capture is not an available repair.
# Only the bastion seat's own policy leaves; warpgate-db and warpgate-seed
# stay and keep grading.
# Second ruling 2026-12-20: the approvals seat's policy (gpu-warpgate-
# approvals) is dropped the same way — it rendered I-5/I-8 into ipBlock.cidr
# and would have refused the live apply minutes after the bastion one did.
NETPOL_DROPPED = {("NetworkPolicy", "warpgate"),
                  ("NetworkPolicy", "warpgate-approvals")}


def without_dropped_netpol(seat: str, objs: list[dict]) -> list[dict]:
    return [o for o in objs
            if (o.get("kind"), o.get("name")) not in NETPOL_DROPPED]


# Owner ruling 2026-12-20: the per-host approval tokens are DROPPED, which
# legitimately removed the HOST_TOKEN_DIR env, the host-tokens volume +
# volumeMount, the fsGroup that existed only to make those files group-readable,
# and the ExternalSecret's per-host legs. The frozen identity baselines still
# carry the captured (pre-decision) render, so this strip removes EXACTLY those
# fields from BOTH sides of the identity diff — every other field stays graded
# field-for-field. Same belt spirit as NETPOL_DROPPED/ALLOWED_REMOVED, at the
# field level. Re-introducing any of it reddens the approvals-surface arm
# (test_host_tokens_are_gone), which is the falsifier for the drop.
HOST_TOKEN_ENV = "HOST_TOKEN_DIR"
HOST_TOKEN_VOLUME = "host-tokens"
HOST_TOKEN_LEG_MARK = "approvals-host"


def _strip_host_token_pod(pod: dict) -> dict:
    pod = dict(pod)  # shallow copy; the sub-lists are rebuilt below

    def _set_or_drop(container: dict, key: str, value: list) -> None:
        # An emptied list is dropped, not left as [] — the render carries no
        # such key once the host-token plumbing is gone, and {"volumes": []}
        # != {} would read as a spurious CHANGED.
        if value:
            container[key] = value
        else:
            container.pop(key, None)

    containers = []
    for c in pod.get("containers") or []:
        c = dict(c)
        if "env" in c:
            _set_or_drop(c, "env", [e for e in c["env"]
                                    if (e.get("name") if isinstance(e, dict) else None) != HOST_TOKEN_ENV])
        if "volumeMounts" in c:
            _set_or_drop(c, "volumeMounts", [m for m in c["volumeMounts"]
                                             if not (isinstance(m, dict) and m.get("name") == HOST_TOKEN_VOLUME)])
        containers.append(c)
    if "containers" in pod:
        pod["containers"] = containers
    _set_or_drop(pod, "volumes", [v for v in pod.get("volumes") or []
                                  if not (isinstance(v, dict) and v.get("name") == HOST_TOKEN_VOLUME)])
    # fsGroup existed only for the host-token files; with no volumes left it
    # goes too. A pod that still has volumes keeps its fsGroup graded.
    sc = pod.get("securityContext")
    if isinstance(sc, dict) and "fsGroup" in sc and "volumes" not in pod:
        sc = {k: v for k, v in sc.items() if k != "fsGroup"}
        pod["securityContext"] = sc
    return pod


def strip_host_token_delta(objs: list[dict]) -> list[dict]:
    """Apply the sanctioned host-token drop to PROJECTED identity objects (the
    shape diff_reports/identity_diff compare): the workload podSpec loses the
    host-token env/volume/mount/fsGroup, the ExternalSecret loses its
    approvals-host legs. Idempotent; the render side has none of the fields to
    strip, so this is a no-op there and a precise edit on the frozen baseline."""
    out = []
    for o in objs:
        o = dict(o)
        if o.get("kind") in ("Deployment", "Job", "StatefulSet") and isinstance(o.get("workload"), dict):
            wl = dict(o["workload"])
            if isinstance(wl.get("podSpec"), dict):
                wl["podSpec"] = _strip_host_token_pod(wl["podSpec"])
            o["workload"] = wl
        elif o.get("kind") == "ExternalSecret" and isinstance(o.get("data"), list):
            o["data"] = [leg for leg in o["data"]
                         if HOST_TOKEN_LEG_MARK not in str(leg.get("remoteRefKey"))]
        out.append(o)
    return out


def deep_merge(base: dict, over: dict) -> dict:
    out = dict(base)
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k] = deep_merge(out[k], v)
        else:
            out[k] = v
    return out


def seat_element(seat: str) -> dict:
    """The seat's values exactly as charts/base/templates/appset-charts.yaml
    builds the appset element: `merge $extraValues (index $.Values $appName)`
    over the merged umbrella root (the seat block with the custom-values app
    block merged over it). Same construction t32's element sweep uses."""
    gv = yaml.safe_load(GPU_VALS.read_text()) or {}
    cvv = yaml.safe_load(GPU_CV.read_text()) or {}
    extra = {"shared-storage": gv.get("shared-storage")}
    if "subDomain" in gv:
        extra["subDomain"] = gv["subDomain"]
    return deep_merge(extra, deep_merge(gv.get(seat) or {}, cvv.get(seat) or {}))


def render_seat(seat: str, chart_dir: str) -> list[dict]:
    """helm template the seat at chart_dir with the appset-built element.
    Raises AssertionError on a failed render — a seat that cannot render is
    a defect, never a skip."""
    ns = SEATS[seat]
    cmd = ["helm", "template", seat, str(REPO_ROOT / chart_dir),
           "--set", "domain=spencerslab.com", "--set", "clusterName=gpu",
           "--set", "serviceName=gpu", "--set", f"appName={seat}",
           "--set", f"namespace={ns}"]
    with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as tf:
        tf.write(yaml.safe_dump(seat_element(seat)))
        element_path = tf.name
    try:
        proc = subprocess.run(cmd + ["-f", element_path],
                              capture_output=True, text=True, timeout=600)
    finally:
        Path(element_path).unlink(missing_ok=True)
    assert proc.returncode == 0, (
        f"helm template {seat} at {chart_dir} failed:\n{proc.stderr[-3000:]}"
    )
    return [d for d in yaml.safe_load_all(proc.stdout) if d]


def _project_workload(d: dict) -> dict:
    """Deployment/Job/StatefulSet shape: selector, pod labels, full pod spec
    (containers with image/env/volumeMounts, volumes, initContainers — the
    launch brief's labels/selectors/ports/env/volumes law) and the container
    images."""
    spec = d.get("spec") or {}
    tmpl = spec.get("template") or {}
    pod = tmpl.get("spec") or {}
    return {
        "selector": spec.get("selector"),
        "podLabels": (tmpl.get("metadata") or {}).get("labels") or {},
        "podSpec": pod,
    }


# Coord repair (option (c), DECISIONS.md Coord additions 2026-12-19): the
# merged chart re-vendors app-template at 5.4.0 (A-Q21), and Helm stamps
# `helm.sh/chart: <rendering-chart>-<version>` onto every library-rendered
# object — so the label moves 5.0.1 -> 5.4.0 across the merge for reasons of
# packaging, not workload identity. project() strips that one label; every
# other label comparison stays strict.
HELM_CHART_LABEL = "helm.sh/chart"


def _labels(md: dict) -> dict:
    labels = dict(md.get("labels") or {})
    labels.pop(HELM_CHART_LABEL, None)
    return labels


def project(d: dict) -> dict:
    """AC3's normalized projection of one rendered object. Unknown kinds keep
    their whole spec — every ticket kind outside the named list is small."""
    kind = d.get("kind")
    md = d.get("metadata") or {}
    spec = d.get("spec") or {}
    out = {
        "kind": kind,
        "name": md.get("name"),
        "namespace": md.get("namespace"),
        "labels": _labels(md),
    }
    if kind == "ExternalSecret":
        out["secretStoreRef"] = spec.get("secretStoreRef")
        out["target"] = spec.get("target")
        out["refreshInterval"] = spec.get("refreshInterval")
        out["data"] = sorted(
            [
                {
                    "secretKey": item.get("secretKey"),
                    "remoteRefKey": (item.get("remoteRef") or {}).get("key"),
                    "remoteRefProperty": (item.get("remoteRef") or {}).get("property"),
                }
                for item in spec.get("data") or []
            ],
            key=lambda x: str(x.get("secretKey")),
        )
    elif kind == "Service":
        s = spec
        out["service"] = {
            k: s.get(k)
            for k in ("type", "selector", "ports", "externalName", "clusterIP")
            if s.get(k) is not None
        }
    elif kind in ("Deployment", "Job", "StatefulSet"):
        out["workload"] = _project_workload(d)
    elif kind == "ConfigMap":
        out["dataKeys"] = sorted((d.get("data") or {}).keys())
    elif kind == "Secret":
        out["dataType"] = d.get("type")
        out["dataKeys"] = sorted((d.get("data") or {}).keys())
    else:
        # Namespace, SecretStore, NetworkPolicy, Certificate, CNPG Cluster …
        out["spec"] = spec
    return out


def project_all(docs: list[dict]) -> list[dict]:
    return sorted((project(d) for d in docs),
                  key=lambda p: (str(p.get("kind")), str(p.get("name")), str(p.get("namespace"))))


def diff_reports(fixture_objects: list[dict], rendered_objects: list[dict]) -> list[str]:
    """Human-readable diff lines between two projected object lists, keyed on
    (kind, name, namespace) so an added/removed object reads as a line and a
    changed field reads as a path. Both sides pass through the sanctioned
    host-token strip first (owner ruling 2026-12-20)."""
    fixture_objects = strip_host_token_delta(fixture_objects)
    rendered_objects = strip_host_token_delta(rendered_objects)

    def key(p):
        return (str(p.get("kind")), str(p.get("name")), str(p.get("namespace")))

    fby = {key(p): p for p in fixture_objects}
    rby = {key(p): p for p in rendered_objects}
    errs = []
    for k in sorted(set(fby) - set(rby)):
        errs.append(f"REMOVED {k}: in the baseline fixture, gone from the render")
    for k in sorted(set(rby) - set(fby)):
        errs.append(f"ADDED {k}: not in the baseline fixture, present in the render")
    for k in sorted(set(fby) & set(rby)):
        a, b = fby[k], rby[k]
        for field in sorted(set(a) | set(b)):
            if a.get(field) != b.get(field):
                errs.append(f"CHANGED {k} .{field}: {a.get(field)!r} != {b.get(field)!r}")
    return errs