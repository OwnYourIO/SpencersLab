# feat-voice-pipecat-ha C10 (b) — wyoming-openai Service name pin
# (chunks/C10.md AC2/AC3; agent-test, 2026-12-27).
#
# The Service was release-derived (dev-wyoming-openai), so the
# in-cluster host HA had to enter was an accident of release naming
# and a wrong host presents silently as "unknown device"
# (EXPLORE Rework III Scout A). The pin is
# app-template.global.fullnameOverride: wyoming-openai — beside the
# existing nameOverride, ANTI-HYBRID shape — and the static arm is
# DESIGNED-RED on the pre-C10 tree (no fullnameOverride). The helm
# arms skip only when the binary or the vendored app-template
# tarball is unavailable, the repo's chart-test idiom; they then
# grade the render under the dev release name itself, so a
# release-derived name fails by name, not by absence. The secret
# wiring is a non-collision guard (Scout A verified the
# ExternalSecret / target Secret / secretKeyRef are literal
# wyoming-openai, not release-derived): it stays green pre-C10 and
# goes red if the pin is ever implemented by renaming those too.
# The runbook arms cover AC3/AC5 and are static — red until dev
# corrects the host and adds the picker-fallback note.

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
RELEASE_NAME = "dev-wyoming-openai"
KEY_UUID = "test-uuid-wyoming-openai"
RUNBOOK = REPO_ROOT / ".agents" / "notes" / "ha-voice-runbook.md"
DEV_VALUES = REPO_ROOT / "services" / "dev" / "prod" / "values.yaml"

helm_skip = pytest.mark.skipif(
    shutil.which("helm") is None
    or not CHART_DIR.is_dir()
    or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary, chart, or app-template dependency not available",
)


def _chart_values() -> dict:
    assert (CHART_DIR / "values.yaml").is_file(), (
        "charts/wyoming-openai/values.yaml missing — C10 has not landed the chart")
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def helm_template() -> list[dict]:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR),
           "--set", "domain=test.example.com",
           "--set", f"bitwardenIds.wyoming-openai={KEY_UUID}"]
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return [d for d in yaml.safe_load_all(out.stdout) if d]


def helm_render_text() -> str:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR),
           "--set", "domain=test.example.com",
           "--set", f"bitwardenIds.wyoming-openai={KEY_UUID}"]
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return out.stdout


def _runbook() -> str:
    assert RUNBOOK.is_file(), (
        ".agents/notes/ha-voice-runbook.md missing — C04 has not landed the runbook")
    return RUNBOOK.read_text()


def _section(text: str, start: str, end: str) -> str:
    """The runbook slice from a heading to the next heading — the
    note must live where the owner acts, not anywhere in the file."""
    assert start in text, f"runbook has no {start!r} heading"
    body = text[text.index(start):]
    return body[:body.index(end)] if end in body else body


# --- Pin (static — red until C10 lands) -----------------------------------


def test_values_pin_fullname_override_under_app_template_global():
    """C10 AC2: app-template.global.fullnameOverride is exactly
    wyoming-openai, beside the existing nameOverride — the pin
    moves the bjw-s-rendered names, it does not replace the
    chart-name anchor the envFrom / service blocks key on."""
    global_block = ((_chart_values().get("app-template") or {})
                    .get("global") or {})
    assert global_block.get("fullnameOverride") == "wyoming-openai", (
        f"C10 AC2: app-template.global.fullnameOverride is "
        f"{global_block.get('fullnameOverride')!r}, want 'wyoming-openai' "
        "— without it the Service renders release-derived "
        "(dev-wyoming-openai) and the HA host is unstable")
    assert global_block.get("nameOverride") == "wyoming-openai", (
        f"C10 AC2: app-template.global.nameOverride is "
        f"{global_block.get('nameOverride')!r} — the pin goes beside "
        "nameOverride, not in its place")
    assert "global" not in _chart_values(), (
        "C10 AC2: top-level global: in values.yaml — the pin nests "
        "under app-template: in this repo (ANTI-HYBRID shape)")


# --- Render under the dev release name (helm) -----------------------------


@helm_skip
def test_render_service_is_named_wyoming_openai_not_release_derived():
    """C10 AC2: rendering with release name dev-wyoming-openai still
    renders the single Service as wyoming-openai on ClusterIP:10300
    — the host HA enters stops depending on release naming."""
    services = [d for d in helm_template() if d.get("kind") == "Service"]
    assert len(services) == 1, (
        f"C10 AC2: want exactly one Service, rendered "
        f"{[s['metadata']['name'] for s in services]}")
    name = services[0]["metadata"]["name"]
    assert name == "wyoming-openai", (
        f"C10 AC2: Service is {name!r} under release {RELEASE_NAME!r} — "
        "release-derived; fullnameOverride did not pin it")
    assert services[0]["spec"].get("type", "ClusterIP") == "ClusterIP", (
        f"C10 AC2: Service type is {services[0]['spec'].get('type')!r}")
    assert 10300 in {p["port"] for p in services[0]["spec"]["ports"]}, (
        f"C10 AC2: Service ports are "
        f"{[p['port'] for p in services[0]['spec']['ports']]}, want 10300")


@helm_skip
def test_render_secret_wiring_still_reads_literal_wyoming_openai():
    """C10 AC2 / Scout A non-collision: the ExternalSecret, its
    target Secret and the env secretKeyRefs already read the
    literal wyoming-openai — the pin must move only the
    bjw-s-rendered names, never these."""
    docs = helm_template()
    externals = [d for d in docs if d.get("kind") == "ExternalSecret"]
    assert len(externals) == 1, (
        f"C10 AC2: want exactly one ExternalSecret, rendered "
        f"{[d['metadata']['name'] for d in externals]}")
    assert externals[0]["metadata"]["name"] == "wyoming-openai", (
        f"C10 AC2: ExternalSecret is "
        f"{externals[0]['metadata']['name']!r}, want the literal wyoming-openai")
    assert externals[0]["spec"]["target"]["name"] == "wyoming-openai", (
        f"C10 AC2: ExternalSecret target is "
        f"{externals[0]['spec']['target']['name']!r}, want wyoming-openai")
    workloads = [d for d in docs if d.get("kind") in ("Deployment", "StatefulSet")]
    assert len(workloads) == 1, f"C10 AC2: want one workload, rendered {len(workloads)}"
    env = {}
    for container in workloads[0]["spec"]["template"]["spec"]["containers"]:
        for entry in container.get("env") or []:
            env[entry["name"]] = entry
    for key in ("STT_OPENAI_URL", "TTS_OPENAI_URL"):
        ref = ((env.get(key) or {}).get("valueFrom") or {}).get("secretKeyRef") or {}
        assert ref.get("name") == "wyoming-openai" and ref.get("key") == key, (
            f"C10 AC2: rendered {key} secretKeyRef is {ref!r}, want "
            "wyoming-openai/" + key)
        assert "value" not in (env.get(key) or {}), (
            f"C10 AC2: rendered {key} carries a plain value")


@helm_skip
def test_helm_lint_passes_and_no_sentinel_leaks():
    """C10 AC2: lint-clean, sentinel-free render — the pin must not
    break the chart it names."""
    out = subprocess.run(["helm", "lint", str(CHART_DIR)],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr
    assert "OVERRIDE_" not in helm_render_text(), (
        "C10 AC2: OVERRIDE_ sentinel leaked into the render")


# --- Runbook + dev-values host (AC3/AC5, static) --------------------------


def test_runbook_and_dev_values_carry_the_pinned_host_only():
    """C10 AC3: wyoming-openai:10300 is the host in both files and
    the release-derived dev-wyoming-openai appears in neither — the
    grep in the chunk's Commands must come back empty."""
    for path, text in ((RUNBOOK, _runbook()), (DEV_VALUES, DEV_VALUES.read_text())):
        assert "dev-wyoming-openai" not in text, (
            f"C10 AC3: {path} still carries dev-wyoming-openai — the "
            "release-derived host is the wrong host to enter")
        assert "wyoming-openai:10300" in text, (
            f"C10 AC3: {path} does not carry wyoming-openai:10300")


def test_runbook_step1_enters_the_pinned_host():
    """C10 AC3: the Wyoming endpoint row and Step 1 name
    wyoming-openai on 10300 — the owner acts from Step 1, so the
    corrected host must be there, not only in a table."""
    text = _runbook()
    assert "| Wyoming endpoint | `wyoming-openai:10300`" in text, (
        "C10 AC3: the Decided-shape Wyoming endpoint row still "
        "carries the release-derived host")
    step1 = _section(text, "## Step 1", "## Step 2")
    assert "wyoming-openai" in step1 and "10300" in step1, (
        "C10 AC3: Step 1 does not enter wyoming-openai:10300")
    assert "dev-wyoming-openai" not in step1, (
        "C10 AC3: Step 1 still enters the release-derived host")


def test_runbook_step3_carries_the_picker_fallback_note():
    """C10 AC5: if the Assist pipeline picker will not offer the
    Listen/Speak groups, Step 3 names the bare rows
    qwen3-asr-1.7b (STT) / ming3-tts-0.5b (TTS) as the fallback —
    a deploy-side pick, never a values default. The note must sit
    in Step 3, where the pipeline is built."""
    step3 = _section(_runbook(), "## Step 3", "## Step 4")
    assert "Listen" in step3 and "Speak" in step3, (
        "C10 AC5: Step 3 no longer names the Listen/Speak groups")
    lowered = step3.lower()
    assert ("picker" in lowered
            or "will not offer" in lowered
            or "does not offer" in lowered
            or "not offered" in lowered), (
        "C10 AC5: Step 3 carries no picker-fallback wording — the "
        "owner needs the fallback only when the picker refuses the groups")
    assert "qwen3-asr-1.7b" in step3 and "ming3-tts-0.5b" in step3, (
        "C10 AC5: Step 3 does not name the bare fallback rows "
        "qwen3-asr-1.7b (STT) / ming3-tts-0.5b (TTS)")
    assert "fallback" in lowered, (
        "C10 AC5: the bare rows in Step 3 are not marked as a fallback")