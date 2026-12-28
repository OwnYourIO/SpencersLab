# feat-voice-pipecat-ha rework C11 — chart HA_MCP_URL, no :8123
# (chunks/C11.md AC1/AC3, re-pinned by C12).
#
# C12 moved HA_MCP_URL out of plain chart env into the pipecat-ha
# ExternalSecret (supplied via envFrom secretRef pipecat-ha), so both
# arms now pin the absence of a plain HA_MCP_URL and keep the :8123
# negative pins. Static arm parses values.yaml directly; the helm
# arm renders the chart and pins the env on the Deployment. Helm
# arms skip only when the binary or the vendored app-template
# tarball is unavailable.

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
RELEASE_NAME = "gpu-pipecat"

helm_skip = pytest.mark.skipif(
    shutil.which("helm") is None
    or not CHART_DIR.is_dir()
    or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary, chart, or app-template dependency not available",
)


def _chart_values() -> dict:
    assert (CHART_DIR / "values.yaml").is_file(), "charts/pipecat/values.yaml missing"
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def _main_container(values: dict) -> dict:
    container = (
        ((values.get("app-template") or {}).get("controllers") or {})
        .get("pipecat", {})
        .get("containers", {})
        .get("main")
    )
    assert isinstance(container, dict), (
        "C11: app-template.controllers.pipecat.containers.main missing")
    return container


def _set_args(values: dict) -> list[str]:
    args = ["--set", "domain=test.example.com"]
    for key in (values.get("bitwardenIds") or {}):
        args += ["--set", f"bitwardenIds.{key}=test-uuid-{key}"]
    return args


def _helm_template(values: dict) -> list[dict]:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR)] + _set_args(values)
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return [d for d in yaml.safe_load_all(out.stdout) if d]


def test_values_env_carries_no_ha_mcp_url():
    """C12 re-pin of C11 AC1/AC3: the main container env carries no
    plain HA_MCP_URL (the pipecat-ha secret supplies it via envFrom),
    and no :8123 literal survives in values.yaml."""
    container = _main_container(_chart_values())
    env = container.get("env") or {}
    assert "HA_MCP_URL" not in env, (
        f"C12: main container env still sets HA_MCP_URL={env.get('HA_MCP_URL')!r} "
        "as a plain value — it belongs in the pipecat-ha ExternalSecret")
    env_from_names = {
        (entry.get("secretRef") or {}).get("name")
        for entry in container.get("envFrom") or []
        if isinstance(entry, dict)
    }
    assert "pipecat-ha" in env_from_names, (
        f"C12: main container envFrom secretRefs are {sorted(env_from_names, key=str)}, "
        "want pipecat-ha (the secret-supplied HA_MCP_URL source)")
    assert ":8123" not in (CHART_DIR / "values.yaml").read_text(), (
        "C11 AC1: :8123 survives in charts/pipecat/values.yaml")


@helm_skip
def test_rendered_deployment_env_carries_no_ha_mcp_url():
    """C12 re-pin of C11 AC3: helm template renders no plain
    HA_MCP_URL on the Deployment's main container, the envFrom
    pipecat-ha secretRef is present, and no :8123 env value survives."""
    docs = _helm_template(_chart_values())
    workloads = [d for d in docs if d.get("kind") in ("Deployment", "StatefulSet")]
    assert len(workloads) == 1, (
        f"C11: want one workload, rendered "
        f"{[(d.get('kind'), d.get('metadata', {}).get('name')) for d in docs]}")
    containers = workloads[0]["spec"]["template"]["spec"]["containers"]
    assert len(containers) == 1
    raw_env = [entry for entry in containers[0].get("env") or []
               if isinstance(entry, dict) and "name" in entry]
    assert "HA_MCP_URL" not in {entry["name"] for entry in raw_env}, (
        "C12: rendered main container carries a plain HA_MCP_URL env "
        "entry — it must come from the pipecat-ha secret via envFrom")
    env = {entry["name"]: entry.get("value") for entry in raw_env}
    assert not any(":8123" in str(value) for value in env.values()), (
        "C11 AC1: a :8123 value survives in the rendered container env")
    env_from_names = {
        (entry.get("secretRef") or {}).get("name")
        for entry in containers[0].get("envFrom") or []
        if isinstance(entry, dict)
    }
    assert "pipecat-ha" in env_from_names, (
        f"C12: rendered envFrom secretRefs are "
        f"{sorted(env_from_names, key=str)}, want pipecat-ha")