# C25 move-harness shared machinery: the eight `services/gpu/prod` AD-252
# templates that move into the merged chart's tokenProxy role (D-U), the
# per-seat object sets, and the AC3 projection.
#
# Why this module exists: the move test (test_c25_move.py) and the baseline
# capture (tests/ad-252-feat-warpgate-implementation/capture_c25_baseline.py)
# must normalize renders with the SAME projection — one module, two callers
# (the C24 harness lesson, c24_identity.py's header). The seat element
# builder and the diff printer are reused from c24_identity verbatim.
#
# AC3 (chunks/C25.md): the rendered {kind, name, namespace} set and the
# data-carrying fields — ES remoteRef.key+property, target.deletionPolicy,
# netpol podSelector/egress port sets, ConfigMap data — must come out
# IDENTICAL between the pre-move umbrella render (the frozen fixture) and
# the post-move proxy-seat render. Unlike C24's projection, ConfigMap
# comparison grades the full data map: the known_hosts value IS the
# data-carrying field for a host-key ConfigMap, and a dataKeys-only
# comparison would let an emptied file pass.
#
# Red posture: the fixtures carry the PRE-move umbrella renders (captured by
# capture_c25_baseline.py before C25 dev lands); every harness leg is
# DESIGNED RED until the move lands — the proxy seats render none of the
# eight objects today.

from __future__ import annotations

import json
import subprocess
import tempfile
from pathlib import Path

import yaml

import c24_identity as ci

REPO_ROOT = ci.REPO_ROOT
GPU_TPL = REPO_ROOT / "services" / "gpu" / "prod" / "templates"
CHART_TPL = REPO_ROOT / "charts" / "warpgate" / "templates"
FIXTURE_DIR = (
    REPO_ROOT
    / "tests"
    / "ad-252-feat-warpgate-implementation"
    / "fixtures"
    / "c25_baseline"
)
MERGED_CHART = ci.MERGED_CHART

# The eight objects, per the chunk's scope table: one credential ES, one
# host-key ConfigMap and two netpols per path — the dev/admin pairs are
# twins, never shared (AC2 grades the twin's absence from a seat's render).
SEAT_OBJECTS = {
    "warpgate-token-proxy-dev": {
        "ExternalSecret": ["warpgate-mcp-dev-key"],
        "ConfigMap": ["warpgate-host-key-pub-dev"],
        "NetworkPolicy": ["mcp-ssh-dev", "mcp-ssh-dev-proxy"],
    },
    "warpgate-token-proxy-admin": {
        "ExternalSecret": ["warpgate-mcp-admin-key"],
        "ConfigMap": ["warpgate-host-key-pub-admin"],
        "NetworkPolicy": ["mcp-ssh-admin", "mcp-ssh-admin-proxy"],
    },
}

# AC2's twin-absence strings: a seat's render must name NONE of the twin
# path's object names (the chunk names the three classes: host-key
# ConfigMap, mcp-ssh netpol pair, key ES).
TWIN_FORBIDDEN = {
    "warpgate-token-proxy-dev": [
        "warpgate-host-key-pub-admin",
        "mcp-ssh-admin",
        "warpgate-mcp-admin-key",
    ],
    "warpgate-token-proxy-admin": [
        "warpgate-host-key-pub-dev",
        "mcp-ssh-dev",
        "warpgate-mcp-dev-key",
    ],
}

# The eight template file names the move carries into charts/warpgate/templates
# (task A: byte-stable move, file names unchanged).
TEMPLATE_FILES = [
    "secret-warpgate-mcp-dev.yaml",
    "secret-warpgate-mcp-admin.yaml",
    "configmap-warpgate-host-key-pub-dev.yaml",
    "configmap-warpgate-host-key-pub-admin.yaml",
    "netpol-mcp-ssh-dev.yaml",
    "netpol-mcp-ssh-admin.yaml",
    "netpol-mcp-ssh-dev-proxy.yaml",
    "netpol-mcp-ssh-admin-proxy.yaml",
]


def object_names(seat: str) -> set:
    return {n for names in SEAT_OBJECTS[seat].values() for n in names}


def project(d: dict) -> dict:
    """AC3's projection for the eight moved objects. c24_identity.project
    already carries the ExternalSecret field list (secretStoreRef/target/
    refreshInterval/data remoteRef) and keeps whole specs for kinds outside
    its named list (NetworkPolicy); the one widening is ConfigMap — full
    data map instead of data keys."""
    out = ci.project(d)
    if d.get("kind") == "ConfigMap":
        out["data"] = d.get("data") or {}
    return out


def project_all(docs: list) -> list:
    return sorted(
        (project(d) for d in docs),
        key=lambda p: (str(p.get("kind")), str(p.get("name")), str(p.get("namespace"))),
    )


def select_seat_objects(docs: list, seat: str) -> list:
    want = object_names(seat)
    return [d for d in docs if (d.get("metadata") or {}).get("name") in want]


def blob(docs: list) -> str:
    return json.dumps(docs, sort_keys=True, default=str)


def render_umbrella() -> list:
    """The pre-move consumer's render: the whole gpu umbrella with the real
    custom-values, exactly the plan's Commands shape
    (`helm template gpu services/gpu/prod -f custom-values/gpu/prod-values.yaml`)."""
    cmd = [
        "helm",
        "template",
        "gpu",
        str(REPO_ROOT / "services" / "gpu" / "prod"),
        "-f",
        str(REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"),
        "--set",
        "domain=spencerslab.com",
        "--set",
        "clusterName=gpu",
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    assert proc.returncode == 0, (
        f"helm template gpu (umbrella) failed:\n{proc.stderr[-3000:]}"
    )
    return [d for d in yaml.safe_load_all(proc.stdout) if d]


def render_seat(seat: str, mutate=None) -> list:
    """The post-move consumer's render: the seat at the merged chart with
    the appset-built element. `mutate` receives the element dict and may
    inject values (the AC4 leg-injection leg); the render fails loudly —
    a seat that cannot render is a defect, never a skip."""
    element = ci.seat_element(seat)
    if mutate:
        mutate(element)
    cmd = [
        "helm",
        "template",
        seat,
        str(REPO_ROOT / MERGED_CHART),
        "--set",
        "domain=spencerslab.com",
        "--set",
        "clusterName=gpu",
        "--set",
        "serviceName=gpu",
        "--set",
        f"appName={seat}",
        "--set",
        f"namespace={ci.SEATS[seat]}",
    ]
    with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as tf:
        tf.write(yaml.safe_dump(element))
        element_path = tf.name
    try:
        proc = subprocess.run(
            cmd + ["-f", element_path], capture_output=True, text=True, timeout=600
        )
    finally:
        Path(element_path).unlink(missing_ok=True)
    assert proc.returncode == 0, (
        f"helm template {seat} at {MERGED_CHART} failed:\n{proc.stderr[-3000:]}"
    )
    return [d for d in yaml.safe_load_all(proc.stdout) if d]
