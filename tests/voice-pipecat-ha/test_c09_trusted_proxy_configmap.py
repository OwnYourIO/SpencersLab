# feat-voice-pipecat-ha C09 — HA trusted-proxy ConfigMap contract
# (chunks/C09.md AC1/AC2/AC3; agent-test).
#
# Designed-red on the pre-C09 tree: the static arms parse the chart's
# values.yaml and ConfigMap template directly and fail until dev lands
# them; the helm arms skip only when the helm binary or the vendored
# app-template dependency is missing (run
# `helm dependency update charts/home-assistant` first), the repo's
# chart-test idiom. HA 2026.12.3 imports configuration.yaml's http:
# block exactly once, on first boot, so the block must reach the pod
# as a read-only single-file shadow — a PVC edit would arrive after
# the one-shot window and silently do nothing.

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).resolve().parents[2]
CHART_DIR = REPO_ROOT / "charts" / "home-assistant"
CONFIGMAP_TEMPLATE = CHART_DIR / "templates" / "configmap-home-assistant.yaml"
RELEASE_NAME = "dev-home-assistant"
BITWARDEN_KEYS = (
    "home-assistant-pg",
    "mcp-pg-grow-assistant",
    "mcp-pg-grow-assistant-sensors",
)

EXPECTED_HTTP_BLOCK = {
    "http": {
        "server_port": 8123,
        "use_x_forwarded_for": True,
        "trusted_proxies": ["10.42.0.0/16"],
    }
}

# The pod CIDR only: Traefik runs hostNetwork:false, so HA sees the
# proxy as a pod IP. The service CIDR, loopback, and the wider
# 10.0.0.0/8 would each admit peers HA must not trust.
FORBIDDEN_TRUSTED_PROXIES = (
    "10.43.0.0/16",
    "127.0.0.1",
    "::1",
    "10.0.0.0/8",
)

helm_skip = pytest.mark.skipif(
    shutil.which("helm") is None
    or not CHART_DIR.is_dir()
    or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary, chart, or app-template dependency not available",
)


def _chart_values() -> dict:
    assert (CHART_DIR / "values.yaml").is_file(), (
        "charts/home-assistant/values.yaml missing")
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def _persistence(values: dict) -> dict:
    return ((values.get("app-template") or {}).get("persistence") or {})


def _plain_yaml_or_none(path: Path):
    """Parsed YAML when the file carries no Helm templating, else None.

    The fallback keeps the static arm honest for a templated template:
    literal checks there, exactness stays the helm arm's job.
    """
    try:
        parsed = yaml.safe_load(path.read_text())
    except yaml.YAMLError:
        return None
    return parsed if isinstance(parsed, dict) else None


def _base_set_args() -> list[str]:
    # The app-template dependency is gated on homeAssistant.enabled
    # (default off), so the Deployment only renders when flipped on;
    # every bitwardenIds key is set so no OVERRIDE_ sentinel leaks.
    args = [
        "--set", "domain=test.example.com",
        "--set", "homeAssistant.enabled=true",
    ]
    for key in BITWARDEN_KEYS:
        args += ["--set", f"bitwardenIds.{key}=test-uuid"]
    return args


def helm_template(extra: list[str] | None = None) -> list[dict]:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR)] + _base_set_args()
    if extra:
        cmd += extra
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return [d for d in yaml.safe_load_all(out.stdout) if d]


def helm_render_text(extra: list[str] | None = None) -> str:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR)] + _base_set_args()
    if extra:
        cmd += extra
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return out.stdout


def _configuration_configmaps(docs: list[dict]) -> list[dict]:
    return [
        d for d in docs
        if d.get("kind") == "ConfigMap"
        and "configuration.yaml" in (d.get("data") or {})
    ]


# --- Static arms (red until dev lands the chart changes) -------------------


def test_configmap_template_declares_exact_http_block():
    """C09 AC1 (static): the parent-template ConfigMap carries
    data.configuration.yaml with exactly the http: block — one-entry
    trusted_proxies, no service CIDR, no loopback, no 10.0.0.0/8."""
    assert CONFIGMAP_TEMPLATE.is_file(), (
        "charts/home-assistant/templates/configmap-home-assistant.yaml "
        "missing — C09 has not landed the ConfigMap template")
    text = CONFIGMAP_TEMPLATE.read_text()
    assert "kind: ConfigMap" in text, "C09: template does not render a ConfigMap"
    assert "configuration.yaml" in text, (
        "C09: template carries no data.configuration.yaml key")
    for forbidden in FORBIDDEN_TRUSTED_PROXIES:
        assert forbidden not in text, (
            f"C09 AC1: {forbidden} appears in the ConfigMap template — "
            "trusted_proxies is the pod CIDR only")

    parsed = _plain_yaml_or_none(CONFIGMAP_TEMPLATE)
    if parsed is not None and isinstance(parsed.get("data"), dict):
        assert parsed.get("apiVersion") == "v1"
        assert (parsed.get("metadata") or {}).get("name"), (
            "C09: ConfigMap template has no static metadata.name")
        assert parsed["data"].get("configuration.yaml") is not None, (
            "C09: parsed template has no data.configuration.yaml")
        assert yaml.safe_load(parsed["data"]["configuration.yaml"]) == \
            EXPECTED_HTTP_BLOCK, (
                "C09 AC1: data.configuration.yaml is not exactly the "
                f"http: block, got {parsed['data']['configuration.yaml']!r}")
        return
    # Templated template: exactness is the helm arm's assertion, but
    # the required literals must at least be present.
    for literal in ("server_port: 8123", "use_x_forwarded_for: true",
                    "10.42.0.0/16"):
        assert literal in text, f"C09 AC1: template lacks {literal!r}"


def test_values_persistence_configuration_is_single_file_configmap_shadow():
    """C09 AC2 (static): app-template persistence.configuration is a
    configMap whose one globalMount shadows only
    /config/configuration.yaml, readOnly, via subPath — the static
    name must match the ConfigMap template's rendered name."""
    persistence = _persistence(_chart_values())
    configuration = persistence.get("configuration")
    assert isinstance(configuration, dict), (
        "C09 AC2: app-template.persistence has no configuration item")
    assert configuration.get("type") == "configMap", (
        f"C09 AC2: persistence.configuration.type is "
        f"{configuration.get('type')!r}, want configMap")
    name = configuration.get("name")
    assert isinstance(name, str) and name and "{{" not in name \
        and "{%" not in name, (
            f"C09 AC2: persistence.configuration.name is {name!r}, want a "
            "static name matching the ConfigMap template literally")
    mounts = configuration.get("globalMounts")
    assert isinstance(mounts, list) and len(mounts) == 1, (
        f"C09 AC2: persistence.configuration.globalMounts is {mounts!r}, "
        "want exactly one entry")
    mount = mounts[0]
    assert mount.get("path") == "/config/configuration.yaml", (
        f"C09 AC2: globalMount path is {mount.get('path')!r}, "
        "want /config/configuration.yaml")
    assert mount.get("subPath") == "configuration.yaml", (
        f"C09 AC2: globalMount subPath is {mount.get('subPath')!r}, "
        "want configuration.yaml")
    assert mount.get("readOnly") is True, (
        f"C09 AC2: globalMount readOnly is {mount.get('readOnly')!r}, "
        "want true")

    parsed = _plain_yaml_or_none(CONFIGMAP_TEMPLATE)
    if parsed is not None:
        template_name = (parsed.get("metadata") or {}).get("name")
        if template_name:
            assert name == template_name, (
                f"C09 AC2: persistence.configuration.name {name!r} does "
                f"not match the ConfigMap template name {template_name!r}")


def test_values_persistence_config_pvc_mount_still_present():
    """C09 AC2 backstop: the existing-claim /config mount stays — the
    ConfigMap shadow covers one file, not the whole PVC."""
    persistence = _persistence(_chart_values())
    config = persistence.get("config")
    assert isinstance(config, dict), "C09: persistence.config is gone"
    assert config.get("existingClaim"), (
        "C09: persistence.config lost its existingClaim")
    mounts = config.get("globalMounts") or []
    assert any(isinstance(m, dict) and m.get("path") == "/config"
               for m in mounts), (
        f"C09: persistence.config globalMounts {mounts!r} carry no "
        "/config mount")


# --- Render arms (helm; skip only on missing binary/dependency) ------------


@helm_skip
def test_render_configmap_configuration_yaml_is_exact_http_block():
    """C09 AC1: the rendered ConfigMap's data.configuration.yaml
    parses to exactly the http: block — no other keys."""
    docs = helm_template()
    configmaps = _configuration_configmaps(docs)
    found_names = [(d.get("metadata") or {}).get("name") for d in configmaps]
    assert len(configmaps) == 1, (
        "C09 AC1: want exactly one rendered ConfigMap carrying "
        f"data.configuration.yaml, found {found_names}")
    raw = configmaps[0]["data"]["configuration.yaml"]
    parsed = yaml.safe_load(raw)
    assert parsed == EXPECTED_HTTP_BLOCK, (
        f"C09 AC1: rendered configuration.yaml parses to {parsed!r}, "
        f"want exactly {EXPECTED_HTTP_BLOCK!r}")
    assert parsed["http"]["trusted_proxies"] == ["10.42.0.0/16"], (
        "C09 AC1: trusted_proxies is not the single pod-CIDR entry")
    for forbidden in FORBIDDEN_TRUSTED_PROXIES:
        assert forbidden not in parsed["http"]["trusted_proxies"], (
            f"C09 AC1: {forbidden} in trusted_proxies")
        assert forbidden not in raw, (
            f"C09 AC1: {forbidden} appears in the rendered configuration.yaml")


@helm_skip
def test_render_deployment_mounts_configmap_single_file_and_keeps_pvc():
    """C09 AC2: the Deployment mounts the ConfigMap at
    /config/configuration.yaml with subPath + readOnly, while the
    PVC-backed /config mount remains on a different volume."""
    docs = helm_template()
    configmaps = _configuration_configmaps(docs)
    assert len(configmaps) == 1, (
        "C09 AC2: no rendered ConfigMap with data.configuration.yaml "
        "for the Deployment to mount")
    cm_name = configmaps[0]["metadata"]["name"]

    workloads = [d for d in docs
                 if d.get("kind") in ("Deployment", "StatefulSet")]
    assert len(workloads) == 1, (
        f"C09 AC2: want exactly one workload, rendered "
        f"{[(d.get('kind'), d.get('metadata', {}).get('name')) for d in docs]}")
    pod_spec = workloads[0]["spec"]["template"]["spec"]

    volumes = pod_spec.get("volumes") or []
    cm_volumes = [v for v in volumes
                  if (v.get("configMap") or {}).get("name") == cm_name]
    volume_summary = [(v.get("name"), v.get("configMap")) for v in volumes]
    assert len(cm_volumes) == 1, (
        f"C09 AC2: want one volume referencing ConfigMap {cm_name!r}, "
        f"rendered volumes are {volume_summary}")
    cm_volume_name = cm_volumes[0]["name"]

    mounts = []
    for container in (pod_spec.get("containers") or []) \
            + (pod_spec.get("initContainers") or []):
        mounts.extend(container.get("volumeMounts") or [])

    single_file = [m for m in mounts
                   if m.get("mountPath") == "/config/configuration.yaml"]
    assert len(single_file) == 1, (
        f"C09 AC2: want one mount at /config/configuration.yaml, "
        f"found {single_file}")
    assert single_file[0].get("name") == cm_volume_name, (
        f"C09 AC2: /config/configuration.yaml mount is on "
        f"{single_file[0].get('name')!r}, want the ConfigMap "
        f"volume {cm_volume_name!r}")
    assert single_file[0].get("subPath") == "configuration.yaml", (
        f"C09 AC2: mount subPath is {single_file[0].get('subPath')!r}, "
        "want configuration.yaml")
    assert single_file[0].get("readOnly") is True, (
        f"C09 AC2: mount readOnly is {single_file[0].get('readOnly')!r}, "
        "want true")

    config_mounts = [m for m in mounts if m.get("mountPath") == "/config"]
    assert config_mounts, "C09 AC2: the /config PVC mount vanished"
    assert all(m.get("name") != cm_volume_name
               for m in config_mounts), (
        "C09 AC2: /config is mounted from the ConfigMap volume — the "
        "shadow must cover one file, not the whole PVC")
    config_volume = next((v for v in volumes
                          if v.get("name") == config_mounts[0]["name"]),
                         None)
    assert config_volume is not None and \
        "persistentVolumeClaim" in config_volume, (
            f"C09 AC2: /config volume {config_mounts[0].get('name')!r} "
            "is not PVC-backed")


@helm_skip
def test_helm_lint_passes():
    """C09 AC3: helm lint charts/home-assistant exits 0."""
    out = subprocess.run(["helm", "lint", str(CHART_DIR)],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr


@helm_skip
def test_render_has_no_override_sentinel():
    """C09 AC3: every sentinel the render consumes was resolved by
    the --set layer — a leaked OVERRIDE_ is the deploy crash."""
    assert "OVERRIDE_" not in helm_render_text()