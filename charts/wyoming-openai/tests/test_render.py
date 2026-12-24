# feat-voice-pipecat-ha C02 — wyoming-openai chart contract
# (chunks/C02.md AC1/AC2/AC3/AC4; agent-test, 2026-12-23).
#
# The chart does not exist yet: every arm below is DESIGNED-RED on the
# pre-C02 tree and green only when dev lands charts/wyoming-openai/
# (bjw-s app-template bundle, ANTI-HYBRID shape) plus the dev trio
# wiring. Static arms parse values.yaml / Chart.yaml directly, so they
# fail on a missing chart rather than skip; helm arms skip only when
# the helm binary or the app-template dependency is unavailable
# (run `helm dependency update charts/wyoming-openai` first), the
# repo's chart-test idiom.
#
# Wyoming is TCP 10300, not HTTP: the mosquitto dev exemplar's
# ClusterIP-only, no-ingress.subdomains posture is the exposure shape
# pinned here (C02 task 2). Q4: STT/TTS point at the renamed
# Listen/Speak groups via ai-router; the bare-row fallback is a
# deploy-side smoke outcome, not a values default, so no fallback
# model name is asserted here.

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

# Only the helm arms skip on a missing binary/dependency; the static
# arms above assert the chart's files directly and go red (not skip)
# until the chart exists.
helm_skip = pytest.mark.skipif(
    shutil.which("helm") is None
    or not CHART_DIR.is_dir()
    or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary, chart, or app-template dependency not available",
)


def _chart_values() -> dict:
    assert (CHART_DIR / "values.yaml").is_file(), (
        "charts/wyoming-openai/values.yaml missing — C02 has not landed the chart")
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def _walk_containers(node, found):
    """Every app-template container dict in the values tree, whatever
    controller/container names dev chooses — the contract is on the
    workload, not on the key names."""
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


def _env_of(container: dict) -> dict:
    env = container.get("env") or {}
    if isinstance(env, dict):
        return {str(k): str(v) for k, v in env.items()}
    return {str(e.get("name")): str(e.get("value", "")) for e in env}


def _service_block(values: dict) -> dict:
    return ((values.get("app-template") or {}).get("service") or {})


def helm_template(extra: list[str] | None = None) -> list[dict]:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR),
           "--set", "domain=test.example.com",
           "--set", f"bitwardenIds.wyoming-openai={KEY_UUID}"]
    if extra:
        cmd += extra
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return [d for d in yaml.safe_load_all(out.stdout) if d]


def helm_render_text(extra: list[str] | None = None) -> str:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR),
           "--set", "domain=test.example.com",
           "--set", f"bitwardenIds.wyoming-openai={KEY_UUID}"]
    if extra:
        cmd += extra
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return out.stdout


def _workload(docs) -> dict:
    workloads = [d for d in docs if d.get("kind") in ("Deployment", "StatefulSet")]
    assert len(workloads) == 1, (
        f"C02 AC1: want exactly one workload, rendered "
        f"{[(d.get('kind'), d.get('metadata', {}).get('name')) for d in docs]}")
    return workloads[0]


def _pod_containers(workload: dict) -> list[dict]:
    return workload["spec"]["template"]["spec"]["containers"]


# --- Chart shape (static — red until the chart exists) --------------------


def test_chart_yaml_is_app_template_5_4_0_bundle():
    """C02 task 1: ANTI-HYBRID app-template bundle — app-template 5.4.0
    dependency, no parent-side common loader, no catalogVersion."""
    assert (CHART_DIR / "Chart.yaml").is_file(), "charts/wyoming-openai/Chart.yaml missing"
    chart = yaml.safe_load((CHART_DIR / "Chart.yaml").read_text())
    assert chart.get("name") == "wyoming-openai"
    deps = {d.get("name"): d for d in chart.get("dependencies") or []}
    assert deps.get("app-template", {}).get("version") == "5.4.0", (
        f"C02: app-template dep is {deps.get('app-template')!r}, want version 5.4.0")
    assert deps["app-template"].get("repository") == \
        "https://bjw-s-labs.github.io/helm-charts/"
    assert "catalogVersion" not in chart, "C02: catalogVersion is not a repo chart field"
    assert not (CHART_DIR / "templates" / "common.yaml").exists(), (
        "C02: parent-side common.yaml loader — the ANTI-HYBRID shape, "
        "the workload must nest under app-template:")
    values = _chart_values()
    assert "app-template" in values, "C02: values.yaml has no app-template: subtree"
    for top_level in ("controllers", "service", "persistence", "defaultPodOptions"):
        assert top_level not in values, (
            f"C02: top-level {top_level}: in values.yaml — workload keys "
            "nest under app-template: in this repo")


def test_values_pin_upstream_image_0_11_0():
    """C02 AC3: ghcr.io/roryeckel/wyoming_openai pinned at 0.11.0 —
    a concrete version, never latest."""
    containers = _containers(_chart_values())
    assert len(containers) == 1, f"C02: want one container, found {len(containers)}"
    image = containers[0].get("image") or {}
    assert image.get("repository") == "ghcr.io/roryeckel/wyoming_openai", (
        f"C02 AC3: image repository is {image.get('repository')!r}")
    assert image.get("tag") == "0.11.0", (
        f"C02 AC3: image tag is {image.get('tag')!r}, want the pinned 0.11.0")


def test_values_env_points_at_listen_speak_groups_via_ai_router():
    """C07 / C02 Q4: WYOMING_URI on 10300, STT/TTS URLs via
    secretKeyRef onto the ExternalSecret (bitwarden-fields `url`
    property — no plain ai-router URL literal in values.yaml), and
    model lists naming the renamed Listen/Speak groups."""
    containers = _containers(_chart_values())
    assert len(containers) == 1
    raw_env = containers[0].get("env") or {}
    assert isinstance(raw_env, dict), "C07: container env is not a mapping"
    assert "ai-router.spencerslab.com" not in (CHART_DIR / "values.yaml").read_text(), (
        "C07 AC1: ai-router URL literal still present in "
        "charts/wyoming-openai/values.yaml")
    env = _env_of(containers[0])
    assert env.get("WYOMING_URI") == "tcp://0.0.0.0:10300", (
        f"C02: WYOMING_URI is {env.get('WYOMING_URI')!r}, want tcp://0.0.0.0:10300")
    assert env.get("WYOMING_LANGUAGES"), "C02: WYOMING_LANGUAGES missing or empty"
    for key in ("STT_OPENAI_URL", "TTS_OPENAI_URL"):
        ref = ((raw_env.get(key) or {}).get("valueFrom") or {}).get("secretKeyRef") or {}
        assert ref.get("name") == "wyoming-openai" and ref.get("key") == key, (
            f"C07 AC3: {key} is {raw_env.get(key)!r}, want "
            "valueFrom.secretKeyRef onto wyoming-openai/" + key)
    assert "Listen" in str(env.get("STT_MODELS", "")), (
        f"C02 Q4: STT_MODELS {env.get('STT_MODELS')!r} must name the Listen group")
    assert "Speak" in str(env.get("TTS_MODELS", "")), (
        f"C02 Q4: TTS_MODELS {env.get('TTS_MODELS')!r} must name the Speak group")
    assert "Voice" not in str(env.get("STT_MODELS", "")) \
        and "Speech" not in str(env.get("TTS_MODELS", "")), (
        "C02 Q4: pre-rename Voice/Speech names survive in the wyoming env")


def test_values_security_context_drops_all_and_no_root():
    """C02 AC4: every container drops ALL capabilities and does not
    escalate privilege; the pod does not run as root."""
    values = _chart_values()
    for container in _containers(values):
        sc = container.get("securityContext") or {}
        assert sc.get("allowPrivilegeEscalation") is False, (
            f"C02 AC4: allowPrivilegeEscalation is {sc.get('allowPrivilegeEscalation')!r}")
        assert "ALL" in ((sc.get("capabilities") or {}).get("drop") or []), (
            f"C02 AC4: capabilities drop is {(sc.get('capabilities') or {}).get('drop')!r}")
    pod_sc = ((values.get("app-template") or {}).get("defaultPodOptions") or {}).get("securityContext") or {}
    assert pod_sc.get("runAsNonRoot") is True or pod_sc.get("runAsUser", 0) != 0, (
        "C02 AC4: pod securityContext carries no non-root posture")


def test_values_service_is_clusterip_on_10300():
    """C02 task 2 (mosquitto shape): ClusterIP Service on the Wyoming
    port — TCP, so no HTTP exposure belongs in this chart."""
    services = _service_block(_chart_values())
    assert services, "C02: no app-template.service block in values.yaml"
    found = []
    for name, svc in services.items():
        if not isinstance(svc, dict):
            continue
        ports = [p.get("port") for p in (svc.get("ports") or {}).values()
                 if isinstance(p, dict)]
        if 10300 in ports:
            found.append((name, svc))
    assert len(found) == 1, f"C02: want one Service exposing 10300, found {found}"
    assert (found[0][1].get("type") or "ClusterIP") == "ClusterIP", (
        f"C02: Service type is {found[0][1].get('type')!r}, want ClusterIP "
        "(mosquitto dev exemplar — Wyoming is in-cluster TCP)")


def test_values_bitwarden_key_is_a_sentinel():
    """C02 task 1: the ai-router key rides an ExternalSecret from a
    sentinel bitwardenIds key (plan render command names it)."""
    ids = _chart_values().get("bitwardenIds") or {}
    assert ids.get("wyoming-openai") == "OVERRIDE_VIA_CUSTOM_VALUES", (
        f"C02: bitwardenIds.wyoming-openai is {ids.get('wyoming-openai')!r}, "
        "want the OVERRIDE_VIA_CUSTOM_VALUES sentinel")


# --- Render (helm — skips until the chart + deps exist) -------------------


@helm_skip
def test_helm_lint_passes():
    out = subprocess.run(["helm", "lint", str(CHART_DIR)],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr


@helm_skip
def test_render_has_workload_and_clusterip_service_with_env():
    """C07 / C02 AC1: render carries the workload and a ClusterIP
    Service on 10300, with the Wyoming env present and the STT/TTS
    URLs via valueFrom.secretKeyRef (no plain ai-router value)."""
    docs = helm_template()
    workload = _workload(docs)
    containers = _pod_containers(workload)
    assert len(containers) == 1
    env = {}
    for container in containers:
        for entry in container.get("env") or []:
            env[entry["name"]] = entry
    assert env.get("WYOMING_URI", {}).get("value") == "tcp://0.0.0.0:10300"
    for key in ("STT_OPENAI_URL", "TTS_OPENAI_URL"):
        entry = env.get(key) or {}
        ref = (entry.get("valueFrom") or {}).get("secretKeyRef") or {}
        assert ref.get("name") == "wyoming-openai" and ref.get("key") == key, (
            f"C07 AC3: rendered {key} is {entry!r}, want "
            "valueFrom.secretKeyRef onto wyoming-openai/" + key)
        assert "value" not in entry, (
            f"C07 AC3: rendered {key} carries a plain value — no "
            "plain-value fallback is allowed")
    assert "Listen" in env.get("STT_MODELS", {}).get("value", "")
    assert "Speak" in env.get("TTS_MODELS", {}).get("value", "")
    assert containers[0].get("image", "").endswith(":0.11.0"), (
        f"C02 AC3: rendered image is {containers[0].get('image')!r}")
    services = [d for d in docs if d.get("kind") == "Service"]
    assert len(services) == 1, f"C02 AC1: rendered Services: {[s['metadata']['name'] for s in services]}"
    assert services[0]["spec"].get("type", "ClusterIP") == "ClusterIP"
    assert 10300 in {p["port"] for p in services[0]["spec"]["ports"]}


@helm_skip
def test_no_sentinel_leaks_into_render():
    """C02 AC1: every sentinel the render consumes was resolved by
    the --set layer — a leaked OVERRIDE_ is the deploy crash."""
    assert "OVERRIDE_" not in helm_render_text()


# --- Trio / custom-values parity (static — red until wired) ----------------


def test_dev_values_carry_the_charts_entry_and_no_http_ingress():
    """C02 AC2: services/dev/prod/values.yaml carries the
    `wyoming-openai` charts: entry, and NO ingress.subdomains HTTP
    entry — Wyoming is TCP 10300 (mosquitto shape), so an HTTP
    subdomain would be a dead route, not a proxy leg."""
    dev_values = yaml.safe_load(
        (REPO_ROOT / "services" / "dev" / "prod" / "values.yaml").read_text())
    entry = (dev_values.get("charts") or {}).get("wyoming-openai")
    assert entry is not None, "C02 AC2: no wyoming-openai entry under charts: in services/dev"
    assert entry.get("namespace") == "default", (
        f"C02 AC2: charts entry namespace is {entry.get('namespace')!r}")
    subdomains = (dev_values.get("ingress") or {}).get("subdomains") or {}
    wyoming_entries = {k: v for k, v in subdomains.items()
                       if isinstance(v, dict)
                       and (v.get("service") == "dev-wyoming-openai"
                            or "wyoming" in str(v.get("service", "")).lower())}
    assert not wyoming_entries, (
        f"C02: ingress.subdomains entry {wyoming_entries} — Wyoming is TCP "
        "10300; the mosquitto exemplar carries no HTTP ingress")


def test_custom_values_dev_has_a_wyoming_openai_key():
    """C02: the chart's sentinel needs a counterpart in
    custom-values/dev (per-app slice or top-level map — the appset
    hands a chart only its own slice). The test asserts the KEY,
    never its value (owner-minted, may be a placeholder marker)."""
    cv = yaml.safe_load(
        (REPO_ROOT / "custom-values" / "dev" / "prod-values.yaml").read_text())
    candidates = []
    candidates.append((cv.get("bitwardenIds") or {}).get("wyoming-openai"))
    candidates.append(((cv.get("wyoming-openai") or {}).get("bitwardenIds") or {}).get("wyoming-openai"))
    present = [v for v in candidates if v]
    assert present, (
        "C02: custom-values/dev carries no wyoming-openai bitwardenIds "
        "key (top-level bitwardenIds or wyoming-openai: slice)")
    assert all(v != "OVERRIDE_VIA_CUSTOM_VALUES" for v in present), (
        "C02: a custom-values leg still carries the sentinel — the leg "
        "must hold the item id (or an owner-mint placeholder marker)")