# feat-voice-pipecat-ha rework C07 — STT/TTS URLs into the
# ExternalSecret (chunks/C07.md AC1-AC5; agent-test, 2026-12-23).
#
# Static arms are DESIGNED-RED on the pre-rework tree: the URLs sit
# as plain env values in values.yaml and the ExternalSecret emits
# only the key. Helm arms skip only when the binary or the vendored
# app-template tarball is unavailable. The URL-source arms accept
# either ExternalSecret shape that emits the keys — secretKey
# directly, or a target.template mapping from a spec.data
# secretKey — because both deliver STT_OPENAI_URL / TTS_OPENAI_URL
# from the same Bitwarden item's URI field via the bitwarden-uri
# store (jsonPath $.data.login.uris[0].uri, no remoteRef property);
# what they pin is the source (store + item), not the plumbing. The
# direct shape additionally needs mergePolicy: Merge (or a template
# re-emit of both URL keys): ESO v2 defaults to Replace, which
# drops fetched keys the template does not re-emit.

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
RELEASE_NAME = "dev-wyoming-openai"
KEY_UUID = "test-uuid-wyoming-openai"
URL_KEYS = {"STT_OPENAI_URL", "TTS_OPENAI_URL"}

helm_skip = pytest.mark.skipif(
    shutil.which("helm") is None
    or not CHART_DIR.is_dir()
    or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary, chart, or app-template dependency not available",
)


def _chart_values() -> dict:
    assert (CHART_DIR / "values.yaml").is_file(), (
        "charts/wyoming-openai/values.yaml missing")
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def _template_doc() -> dict:
    path = CHART_DIR / "templates" / "secret-wyoming-openai.yaml"
    assert path.is_file(), "charts/wyoming-openai/templates/secret-wyoming-openai.yaml missing"
    return yaml.safe_load(path.read_text())


def _walk_containers(node, found):
    if isinstance(node, dict):
        if "image" in node and isinstance(node["image"], dict):
            found.append(node)
        for value in node.values():
            _walk_containers(value, found)
    elif isinstance(node, list):
        for item in node:
            _walk_containers(item, found)


def _containers(values: dict) -> list[dict]:
    found: list[dict] = []
    _walk_containers(values.get("app-template") or {}, found)
    return found


def _secret_key_ref(env_value):
    """The secretKeyRef dict inside an app-template env entry, in
    either the bare {secretKeyRef: ...} or the {valueFrom:
    {secretKeyRef: ...}} spelling; None for a plain value."""
    if not isinstance(env_value, dict):
        return None
    if isinstance(env_value.get("secretKeyRef"), dict):
        return env_value["secretKeyRef"]
    value_from = env_value.get("valueFrom")
    if isinstance(value_from, dict) and isinstance(value_from.get("secretKeyRef"), dict):
        return value_from["secretKeyRef"]
    return None


def _url_entries(doc: dict) -> list[dict]:
    # The URI field, not a custom field: the bitwarden-uri store's
    # jsonPath reads uris[0].uri and takes no remoteRef property.
    return [entry for entry in (doc.get("spec") or {}).get("data") or []
            if ((entry.get("sourceRef") or {}).get("storeRef") or {}).get("name") == "bitwarden-uri"]


def _assert_url_emissions(doc: dict, *, expression: bool, where: str) -> None:
    """AC2: two bitwarden-uri data entries (the item's URI field, no
    remoteRef property), both reading the chart's wyoming-openai
    bitwardenIds item, and the emitted keys covering
    STT_OPENAI_URL and TTS_OPENAI_URL."""
    entries = _url_entries(doc)
    assert len(entries) >= 2, (
        f"C07 AC2: {where} has {len(entries)} bitwarden-uri data "
        f"entries, want two (one per URL key)")
    assert not any(
        ((entry.get("sourceRef") or {}).get("storeRef") or {}).get("name") == "bitwarden-fields"
        and ((entry.get("remoteRef") or {}).get("property")) == "url"
        for entry in (doc.get("spec") or {}).get("data") or []), (
            f"C07 AC2: {where} still reads a bitwarden-fields `url` "
            "custom field — the URL belongs in the item's URI field "
            "(bitwarden-uri, no property)")
    for entry in entries:
        store_ref = (entry.get("sourceRef") or {}).get("storeRef") or {}
        assert store_ref.get("kind") == "SecretStore", (
            f"C07 AC2: {where} url entry storeRef kind is {store_ref.get('kind')!r}, "
            "want SecretStore")
        remote_ref = entry.get("remoteRef") or {}
        assert "property" not in remote_ref, (
            f"C07 AC2: {where} url entry remoteRef carries "
            f"property={remote_ref.get('property')!r} — the bitwarden-uri "
            "store reads uris[0].uri and takes no property")
        if expression:
            key = str(remote_ref.get("key", ""))
            assert "bitwardenIds" in key and "wyoming-openai" in key, (
                f"C07 AC2: {where} url entry remoteRef.key is {key!r}, "
                "want the chart's bitwardenIds.wyoming-openai item")
        else:
            assert remote_ref.get("key") == KEY_UUID, (
                f"C07 AC2: rendered url entry remoteRef.key is "
                f"{remote_ref.get('key')!r}, want the --set bitwardenIds "
                f"value {KEY_UUID!r}")
    template_data = (((doc.get("spec") or {}).get("target") or {})
                     .get("template") or {}).get("data") or {}
    data_keys = {entry.get("secretKey") for entry in (doc.get("spec") or {}).get("data") or []}
    assert URL_KEYS <= (data_keys | set(template_data)), (
        f"C07 AC2: {where} emits neither secretKey nor template key "
        f"{sorted(URL_KEYS)} (data keys {sorted(data_keys)}, "
        f"template keys {sorted(template_data)})")
    template = (((doc.get("spec") or {}).get("target") or {})
                 .get("template") or {})
    if template and not URL_KEYS <= set(template_data):
        # Direct secretKey legs only survive a template that does not
        # re-emit them under mergePolicy: Merge — ESO v2's Replace
        # default would drop them from the target Secret.
        assert template.get("mergePolicy") == "Merge", (
            f"C07 AC2: {where} template mergePolicy is "
            f"{template.get('mergePolicy')!r}, want 'Merge' (or a "
            "template re-emit of both STT/TTS_OPENAI_URL keys)")
    url_secret_keys = {entry.get("secretKey") for entry in entries}
    if URL_KEYS <= set(template_data):
        for key in URL_KEYS:
            rendered = str(template_data[key])
            assert any(f".{secret_key}" in rendered for secret_key in url_secret_keys), (
                f"C07 AC2: {where} template {key} is {rendered!r}, which "
                f"does not draw from a bitwarden-uri secretKey "
                f"{sorted(url_secret_keys)}")
    else:
        assert URL_KEYS <= url_secret_keys, (
            f"C07 AC2: {where} url data entries emit {sorted(url_secret_keys)}, "
            f"want {sorted(URL_KEYS)} as secretKeys")


def _helm_template() -> tuple[str, list[dict]]:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR),
           "--set", "domain=test.example.com",
           "--set", f"bitwardenIds.wyoming-openai={KEY_UUID}"]
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return out.stdout, [d for d in yaml.safe_load_all(out.stdout) if d]


# --- Plain values (static — red until C07 lands) --------------------------


def test_values_yaml_has_no_url_literal():
    """C07 AC1: the ai-router URL literal is gone from plain values."""
    text = (CHART_DIR / "values.yaml").read_text()
    assert "ai-router.spencerslab.com" not in text, (
        "C07 AC1: ai-router URL literal still present in "
        "charts/wyoming-openai/values.yaml")


def test_values_env_uses_secretkeyref_for_both_urls():
    """C07 AC3: STT/TTS URL env entries are secretKeyRefs onto the
    wyoming-openai secret (no plain-value fallback), while the
    Listen/Speak model lists stay plain."""
    containers = _containers(_chart_values())
    assert len(containers) == 1, f"C07: want one container, found {len(containers)}"
    env = containers[0].get("env") or {}
    assert isinstance(env, dict), "C07: container env is not a mapping"
    for key in URL_KEYS:
        ref = _secret_key_ref(env.get(key))
        assert ref is not None, (
            f"C07 AC3: env {key} is {env.get(key)!r}, want a secretKeyRef "
            "onto the ExternalSecret's emitted key")
        assert ref.get("name") == "wyoming-openai", (
            f"C07 AC3: {key} secretKeyRef name is {ref.get('name')!r}, "
            "want 'wyoming-openai'")
        assert ref.get("key") == key, (
            f"C07 AC3: {key} secretKeyRef key is {ref.get('key')!r}, want {key!r}")
    assert env.get("STT_MODELS") == "Listen", (
        f"C07: STT_MODELS is {env.get('STT_MODELS')!r}, want 'Listen'")
    assert env.get("TTS_MODELS") == "Speak", (
        f"C07: TTS_MODELS is {env.get('TTS_MODELS')!r}, want 'Speak'")
    assert env.get("WYOMING_URI") == "tcp://0.0.0.0:10300"


# --- ExternalSecret shape (static template — red until C07 lands) ---------


def test_secret_template_emits_urls_from_bitwarden_uri():
    """C07 AC2: the ExternalSecret carries two bitwarden-uri
    entries (no remoteRef property) on the wyoming-openai item."""
    _assert_url_emissions(_template_doc(), expression=True,
                          where="secret-wyoming-openai.yaml")


def test_secret_template_keeps_the_key_emissions():
    """C07 task 4: the existing STT/TTS key emissions (bitwarden-login
    password -> api_key -> STT_OPENAI_KEY / TTS_OPENAI_KEY) stay."""
    doc = _template_doc()
    login_entries = [entry for entry in (doc.get("spec") or {}).get("data") or []
                     if ((entry.get("sourceRef") or {}).get("storeRef") or {}).get("name") == "bitwarden-login"
                     and ((entry.get("remoteRef") or {}).get("property")) == "password"]
    assert login_entries, (
        "C07 task 4: no bitwarden-login/password data entry — the "
        "STT/TTS key leg was dropped with the URL move")
    template_data = (((doc.get("spec") or {}).get("target") or {})
                     .get("template") or {}).get("data") or {}
    for key in ("STT_OPENAI_KEY", "TTS_OPENAI_KEY"):
        assert key in template_data, (
            f"C07 task 4: template no longer emits {key}")
        assert ".api_key" in str(template_data[key]), (
            f"C07 task 4: template {key} is {template_data[key]!r}, "
            "want it drawn from {{ .api_key }}")


# --- Render (helm — skips until vendored) ---------------------------------


@helm_skip
def test_helm_lint_passes():
    out = subprocess.run(["helm", "lint", str(CHART_DIR)],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr


@helm_skip
def test_render_externalsecret_and_env_use_secretkeyref():
    """C07 AC2-AC4: rendered ExternalSecret sources both URLs from
    the bitwarden-uri store; rendered container env references them
    via valueFrom.secretKeyRef; no OVERRIDE_ sentinel leaks."""
    text, docs = _helm_template()
    assert "OVERRIDE_" not in text, "C07 AC4: OVERRIDE_ sentinel in render"
    assert "ai-router.spencerslab.com" not in text, (
        "C07 AC1: ai-router URL literal leaked into the render")
    eses = [d for d in docs if d.get("kind") == "ExternalSecret"]
    assert len(eses) == 1 and eses[0]["metadata"]["name"] == "wyoming-openai", (
        f"C07 AC2: rendered ExternalSecrets are "
        f"{[(e.get('kind'), e.get('metadata', {}).get('name')) for e in eses]}")
    _assert_url_emissions(eses[0], expression=False,
                          where="rendered ExternalSecret")
    workloads = [d for d in docs if d.get("kind") in ("Deployment", "StatefulSet")]
    assert len(workloads) == 1
    containers = workloads[0]["spec"]["template"]["spec"]["containers"]
    assert len(containers) == 1
    rendered_env = {entry["name"]: entry for entry in containers[0].get("env") or []}
    for key in URL_KEYS:
        entry = rendered_env.get(key)
        assert entry is not None, f"C07 AC3: rendered env has no {key}"
        ref = ((entry.get("valueFrom") or {}).get("secretKeyRef")) or {}
        assert ref.get("name") == "wyoming-openai" and ref.get("key") == key, (
            f"C07 AC3: rendered {key} is {entry!r}, want "
            "valueFrom.secretKeyRef onto wyoming-openai/" + key)
        assert "value" not in entry, (
            f"C07 AC3: rendered {key} carries a plain value — no "
            "plain-value fallback is allowed")
    assert "Listen" in rendered_env.get("STT_MODELS", {}).get("value", "")
    assert "Speak" in rendered_env.get("TTS_MODELS", {}).get("value", "")