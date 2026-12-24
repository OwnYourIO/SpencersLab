# feat-voice-pipecat-ha rework C06 — drop the Radiance token leg
# (chunks/C06.md AC1-AC6; agent-test, 2026-12-23).
#
# Static arms are DESIGNED-RED on the pre-rework tree: the Radiance
# ExternalSecret, its bitwardenIds key, its custom-values leg and
# bot.py's RADIANCE_API_KEY lookup all still exist. The negative
# scans exclude this tests/ directory — the arms themselves name the
# banned tokens, so scanning them would self-match. Helm arms skip
# only when the binary or the vendored app-template tarball is
# unavailable.

from __future__ import annotations

import ast
import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
RELEASE_NAME = "gpu-pipecat"
BOT = REPO_ROOT / "containers" / "pipecat" / "bot.py"
CUSTOM_VALUES = REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"
REMAINING_KEYS = {"pipecat-litellm-key", "pipecat-ha-voice-token"}

helm_skip = pytest.mark.skipif(
    shutil.which("helm") is None
    or not CHART_DIR.is_dir()
    or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary, chart, or app-template dependency not available",
)


def _chart_values() -> dict:
    assert (CHART_DIR / "values.yaml").is_file(), "charts/pipecat/values.yaml missing"
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def _chart_non_test_text() -> dict[str, str]:
    out: dict[str, str] = {}
    for path in sorted(CHART_DIR.rglob("*")):
        if not path.is_file() or "tests" in path.parts or "charts" in path.parts:
            continue
        out[str(path.relative_to(CHART_DIR))] = path.read_text(errors="ignore")
    return out


def _custom_values() -> dict:
    assert CUSTOM_VALUES.is_file(), "custom-values/gpu/prod-values.yaml missing"
    return yaml.safe_load(CUSTOM_VALUES.read_text())


def _bot_source() -> str:
    assert BOT.is_file(), "containers/pipecat/bot.py missing"
    return BOT.read_text()


def _bot_tree() -> ast.AST:
    return ast.parse(_bot_source())


def _calls(tree) -> list[ast.Call]:
    return [n for n in ast.walk(tree) if isinstance(n, ast.Call)]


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


# --- Removal (static — red until C06 lands) -------------------------------


def test_radiance_template_and_tokens_gone_from_chart():
    """C06 AC1: no secret-pipecat-radiance.yaml, and no
    pipecat-radiance-key / RADIANCE_API_KEY / pipecat-radiance
    (secret name, incl. any envFrom) residue in non-test chart files."""
    assert not (CHART_DIR / "templates" / "secret-pipecat-radiance.yaml").exists(), (
        "C06 AC1: charts/pipecat/templates/secret-pipecat-radiance.yaml "
        "still exists — Radiance is keyless")
    for rel, text in _chart_non_test_text().items():
        for token in ("pipecat-radiance-key", "RADIANCE_API_KEY", "pipecat-radiance"):
            assert token not in text, (
                f"C06 AC1: {token!r} still present in charts/pipecat/{rel}")


def test_radiance_leg_gone_from_custom_values_gpu():
    """C06 AC1: the pipecat-radiance-key leg (incl. its OWNER-MINT
    placeholder) is gone from custom-values/gpu."""
    assert "pipecat-radiance-key" not in CUSTOM_VALUES.read_text(), (
        "C06 AC1: pipecat-radiance-key still present in "
        "custom-values/gpu/prod-values.yaml")
    cv = _custom_values()
    assert "pipecat-radiance-key" not in (cv.get("bitwardenIds") or {}), (
        "C06 AC1: top-level bitwardenIds still carries pipecat-radiance-key")
    assert "pipecat-radiance-key" not in ((cv.get("pipecat") or {}).get("bitwardenIds") or {}), (
        "C06 AC1: pipecat: slice still carries pipecat-radiance-key")


def test_bitwarden_ids_are_exactly_the_two_remaining_legs():
    """C06 task 2: only the LiteLLM and HA voice-token legs remain,
    each still an OVERRIDE_VIA_CUSTOM_VALUES sentinel."""
    ids = _chart_values().get("bitwardenIds") or {}
    assert set(ids) == REMAINING_KEYS, (
        f"C06: bitwardenIds keys are {sorted(ids)}, want {sorted(REMAINING_KEYS)}")
    for key in REMAINING_KEYS:
        assert ids[key] == "OVERRIDE_VIA_CUSTOM_VALUES", (
            f"C06 AC6: bitwardenIds.{key} is {ids[key]!r}, want the sentinel")


def test_custom_values_gpu_matches_chart_one_to_one():
    """C06 AC6: every remaining OVERRIDE_VIA_CUSTOM_VALUES key maps
    1:1 onto the pipecat: slice in custom-values/gpu, now holding
    the exact Bitwarden UUIDs the owner handed on 2026-12-23."""
    handed = {
        "pipecat-litellm-key": "6e3553d2-4533-40b0-a71f-b52a0019236a",
        "pipecat-ha-voice-token": "25146464-d755-48e8-9972-b52a001a6de8",
    }
    chart_keys = set(_chart_values().get("bitwardenIds") or {})
    slice_keys = (( _custom_values().get("pipecat") or {}).get("bitwardenIds") or {})
    assert set(slice_keys) == chart_keys == set(handed), (
        f"C06 AC6: custom-values/gpu pipecat: keys {sorted(slice_keys)} "
        f"!= chart bitwardenIds {sorted(chart_keys)} "
        f"!= handed legs {sorted(handed)}")
    for key, value in slice_keys.items():
        assert str(value) == handed[key], (
            f"C06 AC6: custom-values/gpu leg {key} is {value!r}, "
            f"want the handed UUID {handed[key]!r}")


# --- The legs that must survive -------------------------------------------


def test_litellm_leg_survives_chart_custom_values_and_bot():
    """C06 AC2: LITELLM_API_KEY (ai-router virtual key) is untouched
    in chart, custom-values and bot.py."""
    assert (CHART_DIR / "templates" / "secret-pipecat-litellm.yaml").is_file(), (
        "C06 AC2: secret-pipecat-litellm.yaml missing — the LiteLLM leg "
        "must survive")
    litellm_template = (CHART_DIR / "templates" / "secret-pipecat-litellm.yaml").read_text()
    assert "LITELLM_API_KEY" in litellm_template
    assert "pipecat-litellm-key" in litellm_template
    values_text = (CHART_DIR / "values.yaml").read_text()
    assert "pipecat-litellm" in values_text, (
        "C06 AC2: values.yaml no longer mounts the pipecat-litellm secret")
    assert "LITELLM_API_KEY" in _bot_source(), (
        "C06 AC2: LITELLM_API_KEY no longer read in bot.py")
    assert "pipecat-litellm-key" in CUSTOM_VALUES.read_text(), (
        "C06 AC2: custom-values/gpu lost the pipecat-litellm-key leg")


def test_wyoming_openai_keeps_its_token():
    """C06 task 5 (guard): wyoming-openai goes through LiteLLM, so
    its token leg is not part of this removal."""
    secret = REPO_ROOT / "charts" / "wyoming-openai" / "templates" / "secret-wyoming-openai.yaml"
    assert secret.is_file(), "C06: wyoming-openai ExternalSecret missing"
    text = secret.read_text()
    assert "STT_OPENAI_KEY" in text and "TTS_OPENAI_KEY" in text, (
        "C06: wyoming-openai key emissions were removed with the "
        "pipecat Radiance leg — wyoming-openai keeps its token")


# --- bot.py: literal "none" on the keyless Radiance leg -------------------


def test_bot_stt_passes_literal_none_api_key():
    """C06 AC3: OpenAIRealtimeSTTService gets api_key="none" as a
    literal (Pipecat 1.19.0 requires the arg; Radiance ignores
    'Bearer none'), still dialing Radiance directly."""
    source = _bot_source()
    assert "RADIANCE_API_KEY" not in source, (
        "C06 AC1: RADIANCE_API_KEY still read in bot.py")
    stt_calls = [c for c in _calls(_bot_tree())
                 if isinstance(c.func, ast.Name)
                 and c.func.id == "OpenAIRealtimeSTTService"]
    assert len(stt_calls) == 1, (
        f"C06 AC3: want one OpenAIRealtimeSTTService call, found {len(stt_calls)}")
    api_key = next((kw for kw in stt_calls[0].keywords if kw.arg == "api_key"), None)
    assert api_key is not None, "C06 AC3: STT call has no api_key argument"
    assert isinstance(api_key.value, ast.Constant) and api_key.value.value == "none", (
        "C06 AC3: STT api_key is not the literal \"none\" — env lookup "
        "would re-introduce the deleted Radiance token leg")
    base_url = next((kw for kw in stt_calls[0].keywords if kw.arg == "base_url"), None)
    assert base_url is not None and isinstance(base_url.value, ast.Name) \
        and base_url.value.id == "RADIANCE_REALTIME_URL", (
            "C06: STT base_url must stay the direct Radiance realtime URL — "
            "only the key leg is dropped")


def test_bot_other_services_still_read_litellm_key_from_env():
    """C06 AC2: LLM/TTS still read LITELLM_API_KEY from the
    environment — the literal applies to Radiance only."""
    getenvs = [c for c in _calls(_bot_tree())
               if isinstance(c.func, ast.Attribute) and c.func.attr == "getenv"
               and c.args and isinstance(c.args[0], ast.Constant)
               and c.args[0].value == "LITELLM_API_KEY"]
    assert len(getenvs) >= 2, (
        f"C06 AC2: want LITELLM_API_KEY getenv on LLM and TTS, found {len(getenvs)}")


# --- Render (helm — skips until vendored) ---------------------------------


@helm_skip
def test_helm_lint_passes():
    out = subprocess.run(["helm", "lint", str(CHART_DIR)],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr


@helm_skip
def test_render_has_two_externalsecrets_and_no_radiance_residue():
    """C06 AC4: render carries exactly the LiteLLM and HA
    ExternalSecrets, the workload mounts only those two secrets,
    and no OVERRIDE_ / Radiance residue leaks."""
    values = _chart_values()
    docs = _helm_template(values)
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR)] + _set_args(values)
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    for token in ("OVERRIDE_", "RADIANCE_API_KEY", "pipecat-radiance"):
        assert token not in out.stdout, f"C06 AC4: {token!r} in rendered output"
    eses = {d["metadata"]["name"] for d in docs if d.get("kind") == "ExternalSecret"}
    assert eses == {"pipecat-litellm", "pipecat-ha"}, (
        f"C06 AC4: rendered ExternalSecrets are {sorted(eses)}, want "
        "exactly pipecat-litellm and pipecat-ha")
    workloads = [d for d in docs if d.get("kind") in ("Deployment", "StatefulSet")]
    assert len(workloads) == 1
    container = workloads[0]["spec"]["template"]["spec"]["containers"][0]
    mounted = {(ref.get("secretRef") or {}).get("name")
               for ref in container.get("envFrom") or []}
    assert mounted == {"pipecat-litellm", "pipecat-ha"}, (
        f"C06 AC4: workload envFrom mounts {sorted(mounted)}, want the "
        "two surviving secrets only")