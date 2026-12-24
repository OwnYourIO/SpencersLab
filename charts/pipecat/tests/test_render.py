# feat-voice-pipecat-ha C03 — pipecat chart + gpu trio contract
# (chunks/C03.md AC2/AC3/AC5/AC6; agent-test, 2026-12-23).
#
# The chart does not exist yet: every arm is DESIGNED-RED on the
# pre-C03 tree and green only when dev lands charts/pipecat/
# (bjw-s app-template bundle, ANTI-HYBRID shape), the
# services/gpu/prod wiring, and the three <PLACEHOLDER: OWNER-MINT>
# legs in custom-values/gpu. Static arms parse values.yaml /
# Chart.yaml directly and fail on a missing chart; helm arms skip
# only when the helm binary or the app-template dependency is
# unavailable (run `helm dependency update charts/pipecat` first).
#
# The three Bitwarden keys are keyed by CONCERN, not by a guessed
# name — the chunk fixes the three fresh items (Radiance key,
# LiteLLM/ai-router key, HA voice token) but not their key names,
# so the arms read the names from the chart and pin the
# chart <-> custom-values pairing instead of inventing literals.

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
RELEASE_NAME = "gpu-pipecat"

# Only the helm arms skip on a missing binary/dependency; the static
# arms assert the chart's files directly and go red until it exists.
helm_skip = pytest.mark.skipif(
    shutil.which("helm") is None
    or not CHART_DIR.is_dir()
    or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary, chart, or app-template dependency not available",
)

# Pre-existing gpu items the fresh-mint ruling (Q8) forbids reusing.
EXISTING_GPU_KEYS = {"litellm", "litellm_salt_key", "litellm_pg", "litellm_sso"}


def _chart_values() -> dict:
    assert (CHART_DIR / "values.yaml").is_file(), (
        "charts/pipecat/values.yaml missing — C03 has not landed the chart")
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def _bitwarden_keys(values: dict) -> list[str]:
    ids = values.get("bitwardenIds") or {}
    assert ids, "C03: charts/pipecat/values.yaml has no bitwardenIds map"
    return list(ids)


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


def _service_ports(values: dict) -> set[int]:
    ports: set[int] = set()
    for svc in ((values.get("app-template") or {}).get("service") or {}).values():
        if not isinstance(svc, dict):
            continue
        for port in (svc.get("ports") or {}).values():
            if isinstance(port, dict) and isinstance(port.get("port"), int):
                ports.add(port["port"])
    return ports


def _set_args(values: dict) -> list[str]:
    args = ["--set", "domain=test.example.com"]
    for key in _bitwarden_keys(values):
        args += ["--set", f"bitwardenIds.{key}=test-uuid-{key}"]
    return args


def helm_template(values: dict, extra: list[str] | None = None) -> list[dict]:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR)] + _set_args(values)
    if extra:
        cmd += extra
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return [d for d in yaml.safe_load_all(out.stdout) if d]


# --- Chart shape (static — red until the chart exists) --------------------


def test_chart_yaml_is_app_template_5_4_0_bundle():
    """C03 task 3: ANTI-HYBRID app-template bundle — app-template
    5.4.0 dependency, no parent-side common loader."""
    assert (CHART_DIR / "Chart.yaml").is_file(), "charts/pipecat/Chart.yaml missing"
    chart = yaml.safe_load((CHART_DIR / "Chart.yaml").read_text())
    assert chart.get("name") == "pipecat"
    deps = {d.get("name"): d for d in chart.get("dependencies") or []}
    assert deps.get("app-template", {}).get("version") == "5.4.0", (
        f"C03: app-template dep is {deps.get('app-template')!r}, want version 5.4.0")
    assert "catalogVersion" not in chart, "C03: catalogVersion is not a repo chart field"
    assert not (CHART_DIR / "templates" / "common.yaml").exists(), (
        "C03: parent-side common.yaml loader — the ANTI-HYBRID shape")
    values = _chart_values()
    assert "app-template" in values, "C03: values.yaml has no app-template: subtree"
    for top_level in ("controllers", "service", "persistence", "defaultPodOptions"):
        assert top_level not in values, (
            f"C03: top-level {top_level}: in values.yaml — workload keys "
            "nest under app-template: in this repo")


def test_image_is_new_container_main_with_pull_policy_always():
    """C03 AC5: brand-new container — :main + pullPolicy: Always
    (no calendar tag yet; pin to yy.mm.N once the first build
    publishes), on the fleet registry path."""
    containers = _containers(_chart_values())
    assert len(containers) == 1, f"C03: want one container, found {len(containers)}"
    image = containers[0].get("image") or {}
    assert str(image.get("repository", "")).endswith("/curatedforest/pipecat"), (
        f"C03 AC5: image repository is {image.get('repository')!r}, "
        "want <instance-host>/curatedforest/pipecat")
    assert image.get("tag") == "main", (
        f"C03 AC5: image tag is {image.get('tag')!r}, want :main for a "
        "brand-new container with no calendar tag yet")
    assert image.get("pullPolicy") == "Always", (
        f"C03 AC5: pullPolicy is {image.get('pullPolicy')!r}, want Always "
        "while the :main tag is unpinned")


def test_security_context_drops_all():
    """C03 AC5: every container drops ALL capabilities and does not
    escalate privilege."""
    for container in _containers(_chart_values()):
        sc = container.get("securityContext") or {}
        assert sc.get("allowPrivilegeEscalation") is False, (
            f"C03 AC5: allowPrivilegeEscalation is {sc.get('allowPrivilegeEscalation')!r}")
        assert "ALL" in ((sc.get("capabilities") or {}).get("drop") or []), (
            f"C03 AC5: capabilities drop is {(sc.get('capabilities') or {}).get('drop')!r}")


def test_two_fresh_bitwarden_keys_by_concern():
    """C06 / C03 AC6 / Q8: TWO new bitwardenIds keys — LiteLLM/ai-router
    key and HA voice token (the Radiance key is dropped: Radiance is
    keyless) — each an OVERRIDE_VIA_CUSTOM_VALUES sentinel, none
    reusing an existing gpu litellm item (mint fresh, do not reuse)."""
    values = _chart_values()
    ids = values.get("bitwardenIds") or {}
    keys = list(ids)
    assert set(keys) == {"pipecat-litellm-key", "pipecat-ha-voice-token"}, (
        f"C06: want exactly the two surviving pipecat bitwardenIds keys "
        f"(pipecat-litellm-key, pipecat-ha-voice-token), found {keys}")
    for key in keys:
        assert ids[key] == "OVERRIDE_VIA_CUSTOM_VALUES", (
            f"C03 AC6: bitwardenIds.{key} is {ids[key]!r}, want the sentinel")
        assert key not in EXISTING_GPU_KEYS, (
            f"C03 Q8: bitwardenIds.{key} reuses an existing gpu item — "
            "the two pipecat items must be minted fresh")


def test_service_exposes_a_port():
    """C03 task 3: the chart exposes the bot's FastAPI websocket
    port as a Service (the exact number is bot.py's, so the test
    pins presence, and the trio test pins ingress parity)."""
    ports = _service_ports(_chart_values())
    assert ports, "C03: no app-template.service port declared in values.yaml"


# --- Render (helm — skips until the chart + deps exist) -------------------


@helm_skip
def test_helm_lint_passes():
    out = subprocess.run(["helm", "lint", str(CHART_DIR)],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr


@helm_skip
def test_render_has_workload_service_and_two_externalsecrets():
    """C06 / C03 AC2: render carries the workload + Service with the
    :main/Always image, drop-ALL securityContext, and one
    ExternalSecret per surviving bitwardenIds key (pipecat-ha and
    pipecat-litellm; the Radiance leg is dropped — keyless)."""
    values = _chart_values()
    docs = helm_template(values)
    workloads = [d for d in docs if d.get("kind") in ("Deployment", "StatefulSet")]
    assert len(workloads) == 1, (
        f"C03 AC2: want one workload, rendered "
        f"{[(d.get('kind'), d.get('metadata', {}).get('name')) for d in docs]}")
    containers = workloads[0]["spec"]["template"]["spec"]["containers"]
    assert len(containers) == 1
    assert containers[0].get("image", "").endswith(":main"), (
        f"C03 AC5: rendered image is {containers[0].get('image')!r}")
    assert containers[0].get("imagePullPolicy") == "Always", (
        f"C03 AC5: rendered imagePullPolicy is {containers[0].get('imagePullPolicy')!r}")
    sc = containers[0].get("securityContext") or {}
    assert "ALL" in ((sc.get("capabilities") or {}).get("drop") or []), (
        "C03 AC5: rendered container does not drop ALL capabilities")
    services = [d for d in docs if d.get("kind") == "Service"]
    assert len(services) == 1, f"C03 AC2: rendered Services: {[s['metadata']['name'] for s in services]}"
    assert {p["port"] for p in services[0]["spec"]["ports"]} & _service_ports(values), (
        "C03 AC2: rendered Service port does not match values.yaml service ports")
    eses = [d for d in docs if d.get("kind") == "ExternalSecret"]
    assert {e["metadata"]["name"] for e in eses} == {"pipecat-ha", "pipecat-litellm"}, (
        f"C06: want exactly two ExternalSecrets (one per surviving "
        f"bitwardenIds key), rendered {[e['metadata']['name'] for e in eses]}")


@helm_skip
def test_no_sentinel_leaks_into_render():
    """C03 AC2: every sentinel the render consumes was resolved by
    the --set layer — a leaked OVERRIDE_ is the deploy crash."""
    values = _chart_values()
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR)] + _set_args(values)
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    assert "OVERRIDE_" not in out.stdout


# --- Trio / custom-values parity (static — red until wired) ----------------


def test_gpu_values_carry_charts_entry_and_voice_ingress():
    """C03 AC3 / Q7: services/gpu/prod/values.yaml carries the
    `pipecat` charts: entry and an ingress.subdomains entry at
    serviceName voice (public voice.spencerslab.com) targeting
    gpu-pipecat on the chart's service port. The
    default-llama-timeouts ServerTransport is inherited from the
    shared generic-ingress template, so no per-entry annotation
    is asserted here."""
    values = _chart_values()
    gpu_values = yaml.safe_load(
        (REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml").read_text())
    entry = (gpu_values.get("charts") or {}).get("pipecat")
    assert entry is not None, "C03 AC3: no pipecat entry under charts: in services/gpu"
    assert entry.get("namespace") == "default", (
        f"C03 AC3: charts entry namespace is {entry.get('namespace')!r}")
    subdomains = (gpu_values.get("ingress") or {}).get("subdomains") or {}
    matches = {k: v for k, v in subdomains.items()
               if isinstance(v, dict) and v.get("service") == "gpu-pipecat"}
    assert len(matches) == 1, (
        f"C03 AC3/Q7: want exactly one ingress.subdomains entry for "
        f"gpu-pipecat, found {sorted(matches)}")
    sub = next(iter(matches.values()))
    assert sub.get("serviceName") == "voice", (
        f"C03 Q7: ingress serviceName is {sub.get('serviceName')!r}, want 'voice' "
        "(public voice.spencerslab.com)")
    assert sub.get("port") in _service_ports(values), (
        f"C03 AC3: ingress port {sub.get('port')!r} does not match the "
        f"chart's service ports {_service_ports(values)}")


def test_custom_values_gpu_carries_the_two_handed_uuids():
    """C03 AC6 / C06: custom-values/gpu carries the same two keys
    the chart declares (Radiance leg dropped, keyless), each as the
    exact Bitwarden UUID the owner handed on 2026-12-23 — no
    <PLACEHOLDER: OWNER-MINT> remains."""
    handed = {
        "pipecat-litellm-key": "6e3553d2-4533-40b0-a71f-b52a0019236a",
        "pipecat-ha-voice-token": "25146464-d755-48e8-9972-b52a001a6de8",
    }
    values = _chart_values()
    keys = _bitwarden_keys(values)
    assert set(keys) == set(handed), (
        f"C06: chart bitwardenIds keys are {keys}, want the two "
        f"handed legs {sorted(handed)}")
    cv = yaml.safe_load(
        (REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml").read_text())
    maps = [(cv.get("bitwardenIds") or {}),
            ((cv.get("pipecat") or {}).get("bitwardenIds") or {})]
    for key in keys:
        present = [m[key] for m in maps if key in m]
        assert present, (
            f"C03 AC6: custom-values/gpu carries no leg for {key} "
            "(top-level bitwardenIds or pipecat: slice)")
        for value in present:
            assert str(value) == handed[key], (
                f"C03 AC6: custom-values/gpu leg {key} is {value!r}, "
                f"want the handed UUID {handed[key]!r}")