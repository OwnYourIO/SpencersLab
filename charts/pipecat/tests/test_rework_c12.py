# feat-voice-pipecat-ha rework C12 — HA_MCP_URL / HA_TOKEN_ENDPOINT
# into the pipecat-ha ExternalSecret (chunks/C12.md AC1-AC3, AC6).
#
# Mirrors charts/wyoming-openai/tests/test_rework_c07.py's arm shape:
# the item's URI field (bitwarden-uri, jsonPath
# $.data.login.uris[0].uri, no remoteRef property) holds the HA base
# URL, and the ESO v2 template composes both endpoint keys from
# .ha_uri — two distinct paths off one owner-managed value, so no
# plain chart env and no bitwarden-fields `url` custom field. Static
# arms parse the template directly; helm arms skip only when the
# binary or the vendored app-template tarball is unavailable.

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
RELEASE_NAME = "gpu-pipecat"
KEY_UUID = "test-uuid-pipecat-ha-voice-token"
# Template key -> path suffix composed from the URI-field base.
ENDPOINT_KEYS = {"HA_MCP_URL": "/api/mcp", "HA_TOKEN_ENDPOINT": "/auth/token"}

helm_skip = pytest.mark.skipif(
    shutil.which("helm") is None
    or not CHART_DIR.is_dir()
    or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary, chart, or app-template dependency not available",
)


def _chart_values() -> dict:
    assert (CHART_DIR / "values.yaml").is_file(), (
        "charts/pipecat/values.yaml missing")
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def _template_doc() -> dict:
    path = CHART_DIR / "templates" / "secret-pipecat-ha.yaml"
    assert path.is_file(), "charts/pipecat/templates/secret-pipecat-ha.yaml missing"
    return yaml.safe_load(path.read_text())


def _uri_entries(doc: dict) -> list[dict]:
    # The URI field, not a custom field: the bitwarden-uri store's
    # jsonPath reads uris[0].uri and takes no remoteRef property.
    return [entry for entry in (doc.get("spec") or {}).get("data") or []
            if ((entry.get("sourceRef") or {}).get("storeRef") or {}).get("name") == "bitwarden-uri"]


def _template_data(doc: dict) -> dict:
    return ((((doc.get("spec") or {}).get("target") or {})
             .get("template") or {}).get("data") or {})


def _assert_uri_shape(doc: dict, *, expression: bool, where: str) -> None:
    """C12 AC2: exactly one bitwarden-uri data entry (secretKey
    ha_uri, no remoteRef property) on the pipecat-ha-voice-token
    item, and the template composing HA_MCP_URL / HA_TOKEN_ENDPOINT
    from .ha_uri with the /api/mcp and /auth/token suffixes."""
    entries = _uri_entries(doc)
    assert len(entries) == 1, (
        f"C12 AC2: {where} has {len(entries)} bitwarden-uri data "
        f"entries, want exactly one (ha_uri)")
    assert not any(
        ((entry.get("sourceRef") or {}).get("storeRef") or {}).get("name") == "bitwarden-fields"
        and ((entry.get("remoteRef") or {}).get("property")) == "url"
        for entry in (doc.get("spec") or {}).get("data") or []), (
            f"C12 AC2: {where} still reads a bitwarden-fields `url` "
            "custom field — the base URL belongs in the item's URI "
            "field (bitwarden-uri, no property)")
    entry = entries[0]
    assert entry.get("secretKey") == "ha_uri", (
        f"C12 AC2: {where} uri entry secretKey is "
        f"{entry.get('secretKey')!r}, want 'ha_uri'")
    store_ref = (entry.get("sourceRef") or {}).get("storeRef") or {}
    assert store_ref.get("kind") == "SecretStore", (
        f"C12 AC2: {where} uri entry storeRef kind is "
        f"{store_ref.get('kind')!r}, want SecretStore")
    remote_ref = entry.get("remoteRef") or {}
    assert "property" not in remote_ref, (
        f"C12 AC2: {where} uri entry remoteRef carries "
        f"property={remote_ref.get('property')!r} — the bitwarden-uri "
        "store reads uris[0].uri and takes no property")
    if expression:
        key = str(remote_ref.get("key", ""))
        assert "bitwardenIds" in key and "pipecat-ha-voice-token" in key, (
            f"C12 AC2: {where} uri entry remoteRef.key is {key!r}, "
            "want the chart's bitwardenIds.pipecat-ha-voice-token item")
    else:
        assert remote_ref.get("key") == KEY_UUID, (
            f"C12 AC2: rendered uri entry remoteRef.key is "
            f"{remote_ref.get('key')!r}, want the --set bitwardenIds "
            f"value {KEY_UUID!r}")
    assert remote_ref.get("conversionStrategy") == "Default", (
        f"C12 AC2: {where} uri entry conversionStrategy is "
        f"{remote_ref.get('conversionStrategy')!r}, want 'Default'")
    assert remote_ref.get("decodingStrategy") == "None", (
        f"C12 AC2: {where} uri entry decodingStrategy is "
        f"{remote_ref.get('decodingStrategy')!r}, want 'None'")
    assert remote_ref.get("metadataPolicy") == "None", (
        f"C12 AC2: {where} uri entry metadataPolicy is "
        f"{remote_ref.get('metadataPolicy')!r}, want 'None'")
    template_data = _template_data(doc)
    for key, suffix in ENDPOINT_KEYS.items():
        assert key in template_data, (
            f"C12 AC2: {where} template no longer emits {key} "
            f"(template keys {sorted(template_data)})")
        rendered = str(template_data[key])
        assert ".ha_uri" in rendered, (
            f"C12 AC2: {where} template {key} is {rendered!r}, "
            "want it drawn from {{ .ha_uri }}")
        assert suffix in rendered, (
            f"C12 AC2: {where} template {key} is {rendered!r}, "
            f"want the {suffix} suffix composed from .ha_uri")


def _helm_template() -> tuple[str, list[dict]]:
    values = _chart_values()
    args = ["helm", "template", RELEASE_NAME, str(CHART_DIR),
            "--set", "domain=test.example.com"]
    for key in (values.get("bitwardenIds") or {}):
        args += ["--set", f"bitwardenIds.{key}=test-uuid-{key}"]
    out = subprocess.run(args, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return out.stdout, [d for d in yaml.safe_load_all(out.stdout) if d]


def _workload(docs: list[dict]) -> dict:
    workloads = [d for d in docs if d.get("kind") in ("Deployment", "StatefulSet")]
    assert len(workloads) == 1, (
        f"C12: want one workload, rendered "
        f"{[(d.get('kind'), d.get('metadata', {}).get('name')) for d in docs]}")
    return workloads[0]


# --- Plain values (static — red until C12 lands) ---------------------------


def test_values_yaml_has_no_ha_mcp_url_literal():
    """C12 AC1: HA_MCP_URL is gone from plain values.yaml — the
    secret supplies it, not a chart env line."""
    text = (CHART_DIR / "values.yaml").read_text()
    assert "HA_MCP_URL" not in text, (
        "C12 AC1: HA_MCP_URL still present in "
        "charts/pipecat/values.yaml — it belongs in the pipecat-ha "
        "ExternalSecret")
    assert ":8123" not in text, (
        "C11 AC1: :8123 survives in charts/pipecat/values.yaml")


# --- ExternalSecret shape (static template — red until C12 lands) ---------


def test_secret_template_composes_urls_from_bitwarden_uri():
    """C12 AC2: the ExternalSecret reads the item's URI field via
    bitwarden-uri (no remoteRef property) and composes both HA
    endpoint keys from .ha_uri."""
    _assert_uri_shape(_template_doc(), expression=True,
                      where="secret-pipecat-ha.yaml")


def test_secret_template_keeps_the_password_emissions():
    """C12 AC5: the HA_TOKEN / PIPECAT_AUTH_TOKEN emissions
    (bitwarden-login password -> .ha_token) stay unchanged."""
    doc = _template_doc()
    login_entries = [entry for entry in (doc.get("spec") or {}).get("data") or []
                     if ((entry.get("sourceRef") or {}).get("storeRef") or {}).get("name") == "bitwarden-login"
                     and ((entry.get("remoteRef") or {}).get("property")) == "password"]
    assert login_entries, (
        "C12 AC5: no bitwarden-login/password data entry — the "
        "HA_TOKEN leg was dropped with the URL move")
    template_data = _template_data(doc)
    for key in ("HA_TOKEN", "PIPECAT_AUTH_TOKEN"):
        assert key in template_data, (
            f"C12 AC5: template no longer emits {key}")
        assert ".ha_token" in str(template_data[key]), (
            f"C12 AC5: template {key} is {template_data[key]!r}, "
            "want it drawn from {{ .ha_token }}")


# --- Render (helm — skips until vendored) ---------------------------------


@helm_skip
def test_helm_lint_passes():
    out = subprocess.run(["helm", "lint", str(CHART_DIR)],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr


@helm_skip
def test_render_externalsecret_composes_urls_from_bitwarden_uri():
    """C12 AC2: the rendered pipecat-ha ExternalSecret sources
    ha_uri from bitwarden-uri and composes both endpoint keys
    from it; no OVERRIDE_ sentinel leaks."""
    text, docs = _helm_template()
    assert "OVERRIDE_" not in text, "C12 AC2: OVERRIDE_ sentinel in render"
    eses = [d for d in docs
            if d.get("kind") == "ExternalSecret"
            and (d.get("metadata") or {}).get("name") == "pipecat-ha"]
    rendered_eses = [(e.get("kind"), (e.get("metadata") or {}).get("name"))
                     for e in docs if e.get("kind") == "ExternalSecret"]
    assert len(eses) == 1, (
        f"C12 AC2: rendered pipecat-ha ExternalSecrets are {rendered_eses}")
    _assert_uri_shape(eses[0], expression=False,
                      where="rendered ExternalSecret")


@helm_skip
def test_rendered_deployment_uses_envfrom_without_plain_ha_mcp_url():
    """C12 AC3: the rendered main container carries no plain
    HA_MCP_URL env, the envFrom pipecat-ha secretRef is present,
    and no :8123 env value survives."""
    _, docs = _helm_template()
    containers = _workload(docs)["spec"]["template"]["spec"]["containers"]
    assert len(containers) == 1
    raw_env = [entry for entry in containers[0].get("env") or []
               if isinstance(entry, dict) and "name" in entry]
    assert "HA_MCP_URL" not in {entry["name"] for entry in raw_env}, (
        "C12 AC3: rendered main container carries a plain HA_MCP_URL "
        "env entry — it must come from the pipecat-ha secret via envFrom")
    assert not any(":8123" in str(entry.get("value"))
                   for entry in raw_env), (
        "C11 AC1: a :8123 value survives in the rendered container env")
    env_from_names = {
        (entry.get("secretRef") or {}).get("name")
        for entry in containers[0].get("envFrom") or []
        if isinstance(entry, dict)
    }
    assert "pipecat-ha" in env_from_names, (
        f"C12 AC3: rendered envFrom secretRefs are "
        f"{sorted(env_from_names, key=str)}, want pipecat-ha")