# Shared helpers for the charts/warpgate suites (C09 instance split +
# secrets/SSO + database shape, C10 seed job). Pattern home:
# charts/litellm/tests/airouter_testlib.py — extract-and-render over
# `helm template`, parsed-YAML comparisons, never bytes.
#
# The two instance renders follow the plan's Commands shape
# (`helm template warpgate-dev charts/warpgate -f <values>`): the overlay is
# the seat's sibling values block from services/gpu/prod/values.yaml (the
# same merge the ApplicationSet performs — charts/base/templates/
# appset-charts.yaml merges the seat block over the shared values) plus the
# identity keys the ApplicationSet injects: appName, namespace, domain,
# clusterName. Before C09 lands the seat blocks, the overlay carries the
# identity keys alone and the identity-graded legs fail red by design.
#
# Pinned identity contract (chunks C02/C09): `appName` selects the instance,
# `sshPort` is the per-instance listener port key (2222 admin / 2223 dev),
# `gitops:` carries the desired state, `seed:` gates the PostSync Job.
#
# Red posture: every render leg is DESIGNED RED until C09/C10 dev lands.
# Environment gating: skip ONLY on missing helm/dependency; a missing chart
# is implementation-missing and fails loudly naming the chunk.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import functools
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
GPU_VALS = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"

INSTANCES = {
    "warpgate-admin": {"namespace": "warpgate-admin", "sshPort": 2222},
    "warpgate-dev": {"namespace": "warpgate-dev", "sshPort": 2223},
}
PG_IMAGE = "ghcr.io/cloudnative-pg/postgresql:17.5-19-bookworm"


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


def chart_ready() -> bool:
    return (CHART_DIR / "Chart.yaml").is_file()


def deps_ready() -> tuple[bool, str]:
    if not chart_ready():
        return True, ""
    if not list(CHART_DIR.glob("charts/warpgate-*.tgz")):
        return False, (
            "warpgate OCI subchart missing "
            "(run: helm dependency update charts/warpgate)"
        )
    return True, ""


def seat_block(app_name: str) -> dict:
    """The seat's sibling values block from services/gpu/prod/values.yaml —
    the values the ApplicationSet merges for this instance. Empty before
    C09 lands the blocks (the identity overlay then stands alone)."""
    if not GPU_VALS.is_file():
        return {}
    doc = yaml.safe_load(GPU_VALS.read_text()) or {}
    blk = doc.get(app_name)
    return dict(blk) if isinstance(blk, dict) else {}


def render(
    app_name: str, overlay: dict | None = None, release: str | None = None
) -> list[dict]:
    assert chart_ready(), (
        f"charts/warpgate/Chart.yaml absent — C09 has not landed yet "
        f"(designed-red: agent-test authored this contract before dev; run C09 first)"
    )
    ident = INSTANCES[app_name]
    base = {
        "appName": app_name,
        "namespace": ident["namespace"],
        "domain": "spencerslab.com",
        "clusterName": "gpu",
        "sshPort": ident["sshPort"],
    }
    base.update(seat_block(app_name))
    if overlay:
        base.update(overlay)
    cmd = ["helm", "template", release or app_name, str(CHART_DIR)]
    with tempfile.TemporaryDirectory(prefix="warpgate-test-") as tmp:
        ov = Path(tmp) / "overlay.yaml"
        ov.write_text(yaml.safe_dump(base))
        cmd += ["-f", str(ov)]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
        if out.returncode != 0:
            raise AssertionError(
                f"helm template {app_name} failed (rc={out.returncode}):\n{out.stderr[-3000:]}"
            )
        return [d for d in yaml.safe_load_all(out.stdout) if d]


@functools.lru_cache(maxsize=None)
def _render_cached(app_name: str, overlay_json: str) -> tuple:
    overlay = json.loads(overlay_json) if overlay_json else None
    docs = render(app_name, overlay)
    return tuple(json.dumps(d, sort_keys=True, default=str) for d in docs)


def docs_for(app_name: str, overlay: dict | None = None) -> list[dict]:
    return [
        json.loads(s)
        for s in _render_cached(
            app_name, json.dumps(overlay, default=str) if overlay else ""
        )
    ]


def _doc_name(d: dict):
    md = d.get("metadata")
    return md.get("name") if isinstance(md, dict) else None


def find(docs: list[dict], kind: str, name: str | None = None) -> list[dict]:
    out = [d for d in docs if d.get("kind") == kind]
    if name is not None:
        out = [d for d in out if _doc_name(d) == name]
    return out


def one(docs: list[dict], kind: str, chunk: str) -> dict:
    got = find(docs, kind)
    assert len(got) == 1, f"expected exactly one {kind}, got {len(got)} ({chunk})"
    return got[0]


def blob(docs: list[dict]) -> str:
    return json.dumps(docs, sort_keys=True, default=str)


def walk_diffs(a, b, path="$"):
    """Yield (path, a_value, b_value) for every leaf where two parsed trees
    differ (lists compared positionally; length mismatch yields the whole
    subtree)."""
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            yield from walk_diffs(a.get(k), b.get(k), f"{path}.{k}")
    elif isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            yield path, a, b
            return
        for i, (x, y) in enumerate(zip(a, b)):
            yield from walk_diffs(x, y, f"{path}[{i}]")
    else:
        if a != b:
            yield path, a, b
