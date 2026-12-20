# Shared helpers for the charts/openbao suite (C14: the OpenBao application).
# Pattern home: charts/warpgate/tests/warpgate_testlib.py — extract-and-render
# over `helm template`, parsed-YAML comparisons, never bytes.
#
# Render shapes follow the plan's Commands section:
#   default:  helm template openbao charts/openbao --set domain=... --set
#             clusterName=gpu --set namespace=openbao   (no bitwardenIds —
#             the initialInstall/UUID guard must render nothing secret)
#   seat:     the same plus the gpu seat's sibling block (openbao:) and
#             --set bitwardenIds.openbao-unseal-key=test-uuid.
#
# Red posture: every render leg is DESIGNED RED until C14 dev lands the
# wrapper chart. Environment gating: skip ONLY on missing helm/dependency;
# a missing chart is implementation-missing and fails loudly naming C14.
#
# Run per-directory: python3 -m pytest charts/openbao/tests -q

from __future__ import annotations

import json
import shutil
import subprocess
import tempfile
from pathlib import Path

import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
GPU_VALS = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"

IDENTITY = {"domain": "spencerslab.com", "clusterName": "gpu", "namespace": "openbao"}


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


def chart_ready() -> bool:
    return (CHART_DIR / "Chart.yaml").is_file()


def deps_ready() -> tuple[bool, str]:
    if not chart_ready():
        return True, ""
    if not list(CHART_DIR.glob("charts/openbao-*.tgz")):
        return False, (
            "openbao subchart missing "
            "(run: helm dependency update charts/openbao)"
        )
    return True, ""


def seat_block() -> dict:
    """The gpu seat's sibling `openbao:` values block — the values the
    ApplicationSet merges for this application."""
    if not GPU_VALS.is_file():
        return {}
    doc = yaml.safe_load(GPU_VALS.read_text()) or {}
    blk = doc.get("openbao")
    return dict(blk) if isinstance(blk, dict) else {}


def render(seat: bool, extra_sets: list[str] | None = None) -> list[dict]:
    assert chart_ready(), (
        "charts/openbao/Chart.yaml absent — C14 has not landed yet "
        "(designed-red: agent-test authored this contract before dev; run C14 first)"
    )
    vals: dict = dict(IDENTITY)
    if seat:
        vals.update(seat_block())
        vals.setdefault("bitwardenIds", {})["openbao-unseal-key"] = "test-uuid"
    cmd = ["helm", "template", "openbao", str(CHART_DIR)]
    with tempfile.TemporaryDirectory(prefix="openbao-test-") as tmp:
        ov = Path(tmp) / "overlay.yaml"
        ov.write_text(yaml.safe_dump(vals))
        cmd += ["-f", str(ov)]
        for s in extra_sets or []:
            cmd += ["--set", s]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
        if out.returncode != 0:
            raise AssertionError(
                f"helm template openbao failed (rc={out.returncode}):\n{out.stderr[-3000:]}"
            )
        return [d for d in yaml.safe_load_all(out.stdout) if d]


def blob(docs: list[dict]) -> str:
    return json.dumps(docs, sort_keys=True, default=str)


def find(docs: list[dict], kind: str, name: str | None = None) -> list[dict]:
    out = [d for d in docs if d.get("kind") == kind]
    if name is not None:
        out = [d for d in out
               if (d.get("metadata") or {}).get("name") == name]
    return out


def one(docs: list[dict], kind: str, chunk: str) -> dict:
    got = find(docs, kind)
    assert len(got) == 1, f"expected exactly one {kind}, got {len(got)} ({chunk})"
    return got[0]