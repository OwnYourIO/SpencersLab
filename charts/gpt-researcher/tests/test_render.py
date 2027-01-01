# Helm-render contract tests for the gpt-researcher chart:
#   - every path of templates/ingress-backend.yaml targets a Service
#     name+port the chart actually renders (Kubernetes does not validate
#     Ingress backends, so a values.yaml rename would otherwise 502 at
#     runtime with every layer of CI green)
#   - the backend ingress host is the top-level research.<domain> (matches
#     the umbrella generic-ingress `research` entry, user decision 2026-10-13)
#   - the frontend service exposes the port the umbrella generic-ingress
#     `research` entry expects
#   - AD-388 C01: the LLM endpoint is the LiteLLM front composed from the
#     chart's own domain machinery (owner ruling Q6 — no hardcoded
#     cross-domain literal), the ai-router virtual key rides an
#     ExternalSecret seat (Q4), the model roster is the AD-382 tier
#     mapping (Q5), the images are immutable calendar-tag pins, and the
#     outputs volume consumes the SeaweedFS-backed `research` PVC (C02)
#
# Skipped when the helm binary or the chart's app-template dependency is
# missing (run `helm dependency update charts/gpt-researcher` first; the
# GitHub workflow does).

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
RELEASE_NAME = "dev-gpt-researcher"
# Distinct from every other rendered UUID so a test can tie the rendered
# remoteRef.key back to the --set that resolved it.
KEY_UUID = "test-uuid-llm-key"
FAST_LLM = "openai:Fast"  # AD-437 C20 OQ1: tier groups, not parked lane ids
SMART_LLM = "openai:Smart"
# Owner-direct 2026-12-20 (DECISIONS): ghcr calendar tags are absent — the
# forge registry is the fleet's own output — so the pins are the registry-
# proven yy.mm.N form on git.spencerslab.com/curatedforest. Owner-directed
# tag bump (same date): 26.12.5 carries the PYTHONPATH + re-layering fixes.
BACKEND_TAG = "26.12.5"
FRONTEND_TAG = "26.12.5"

pytestmark = pytest.mark.skipif(
    shutil.which("helm") is None or not list(CHART_DIR.glob("charts/app-template-*.tgz")),
    reason="helm binary or app-template dependency not available",
)


def helm_template(extra: list[str] | None = None) -> list[dict]:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR),
           "--set", "domain=scifi.farm", "--set", "clusterName=dev",
           "--set", f"bitwardenIds.gpt-researcher-llm-key={KEY_UUID}"]
    if extra:
        cmd += extra
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return [d for d in yaml.safe_load_all(out.stdout) if d]


def helm_render_text(extra: list[str] | None = None) -> str:
    cmd = ["helm", "template", RELEASE_NAME, str(CHART_DIR),
           "--set", "domain=scifi.farm", "--set", "clusterName=dev",
           "--set", f"bitwardenIds.gpt-researcher-llm-key={KEY_UUID}"]
    if extra:
        cmd += extra
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"helm template failed:\n{out.stderr}"
    return out.stdout


def services(docs):
    return {d["metadata"]["name"]: d for d in docs if d.get("kind") == "Service"}


def by_kind_name(docs, kind, name):
    return [d for d in docs
            if d.get("kind") == kind and d.get("metadata", {}).get("name") == name]


def service_ports(svc):
    return {p["port"] for p in svc["spec"]["ports"]}


def backend_ingress(docs):
    matches = [d for d in docs if d.get("kind") == "Ingress"
               and d["metadata"]["name"] == "gpt-researcher-backend-ingress"]
    assert len(matches) == 1
    return matches[0]


def backend_env(docs):
    deps = [d for d in docs if d.get("kind") == "Deployment"]
    assert len(deps) == 1
    containers = {c["name"]: c
                  for c in deps[0]["spec"]["template"]["spec"]["containers"]}
    return {e["name"]: e for e in containers["backend"]["env"]}


def test_ingress_backend_targets_rendered_service():
    docs = helm_template()
    svcs = services(docs)
    paths = backend_ingress(docs)["spec"]["rules"][0]["http"]["paths"]
    assert paths, "backend ingress renders no paths"
    for p in paths:
        backend = p["backend"]["service"]
        name, port = backend["name"], backend["port"]["number"]
        assert name in svcs, (
            f"ingress path {p['path']} targets unknown Service {name!r}; "
            f"rendered Services: {sorted(svcs)}")
        assert port in service_ports(svcs[name]), (
            f"ingress path {p['path']} targets {name}:{port}, but that "
            f"Service exposes {sorted(service_ports(svcs[name]))}")


def test_backend_ingress_host_is_top_level():
    docs = helm_template()
    ingress = backend_ingress(docs)
    host = ingress["spec"]["rules"][0]["host"]
    # Same host as the umbrella generic-ingress `research` entry:
    # top-level <name>.<domain> (NOT cluster-scoped since 2026-10-13).
    assert host == "research.scifi.farm"
    # Top-level hosts are covered by wildcard-cert (*.scifi.farm).
    assert ingress["spec"]["tls"][0]["secretName"] == "wildcard-cert"
    assert ingress["spec"]["tls"][0]["hosts"] == ["research.scifi.farm"]


def test_frontend_service_matches_umbrella_ingress_entry():
    # services/dev/prod routes the `research` subdomain at
    # dev-gpt-researcher:3000.
    docs = helm_template()
    svcs = services(docs)
    assert RELEASE_NAME in svcs
    assert 3000 in service_ports(svcs[RELEASE_NAME])


def test_backend_container_lab_env():
    docs = helm_template()
    env = backend_env(docs)
    assert env["RETRIEVER"]["value"] == "searx"
    # C04-4 (owner ruling 2026-12-19): the backend repin was DECLINED — the
    # backend keeps its baked MiniLM exactly as C01 landed it; the embedding
    # route scopes to gptr-mcp only. Exact values, so a C04 ride-through
    # reddens here.
    assert env["EMBEDDING"]["value"] == "huggingface:sentence-transformers/all-MiniLM-L6-v2"
    assert env["HF_HOME"]["value"] == "/app/.hf-cache"


def test_endpoints_secret_is_ai_router_composed_from_domain():
    # C01 AC2 + owner ruling Q6 (binding): OPENAI_BASE_URL composes from
    # the chart's own .Values.domain — rendered here with domain=scifi.farm
    # it must be the ai-router front on THAT domain, never the
    # cross-domain literal ai-router.spencerslab.com and never the old
    # llama-swap host.
    docs = helm_template()
    secrets = by_kind_name(docs, "Secret", "gpt-researcher-endpoints")
    assert len(secrets) == 1
    string_data = secrets[0]["stringData"]
    assert string_data["OPENAI_BASE_URL"] == "https://ai-router.scifi.farm/v1"
    # Item-4 confirmation: SearXNG URL unchanged, still the dev-local
    # searxng host composed from the same domain.
    assert string_data["SEARX_URL"] == "https://searxng.scifi.farm"

    env = backend_env(docs)
    for key in ("OPENAI_BASE_URL", "SEARX_URL"):
        ref = env[key]["valueFrom"]["secretKeyRef"]
        assert ref["name"] == "gpt-researcher-endpoints"
        assert ref["key"] == key


def test_key_externalsecret_seat():
    # C01 AC2 + Q4: the ai-router virtual key rides a dedicated
    # ExternalSecret gpt-researcher-llm-key resolving the
    # bitwardenIds.gpt-researcher-llm-key sentinel; deletionPolicy Delete
    # per the credential-seat convention (mcp-servers.md).
    docs = helm_template()
    eses = by_kind_name(docs, "ExternalSecret", "gpt-researcher-llm-key")
    assert len(eses) == 1
    es = eses[0]
    assert KEY_UUID in yaml.safe_dump(es), (
        "ExternalSecret does not resolve the --set bitwardenIds UUID")
    assert es["spec"].get("deletionPolicy") is None, (
        "spec-level deletionPolicy is pruned by the served ESO CRD; "
        "it belongs only under spec.target")
    assert (es["spec"].get("target") or {}).get("deletionPolicy") == "Delete"
    # Owner-direct 2026-12-20: the key comes from the item's built-in
    # password field via the bitwarden-login store — the pre-ruling
    # bitwarden-fields/api_key shape was wrong (DECISIONS 2026-12-20).
    dump = yaml.safe_dump(es)
    assert "bitwarden-login" in dump
    assert "password" in dump
    assert "bitwarden-fields" not in dump


def test_backend_api_key_comes_from_externalsecret_target():
    # C01 AC2: OPENAI_API_KEY is a secretKeyRef onto the key seat's target
    # Secret — no literal (the old `dummy` must be gone) — and the ref
    # name equals the ExternalSecret's own target name so the two surfaces
    # cannot drift apart in a values edit.
    docs = helm_template()
    env = backend_env(docs)
    ref = env["OPENAI_API_KEY"]["valueFrom"]["secretKeyRef"]
    es = by_kind_name(docs, "ExternalSecret", "gpt-researcher-llm-key")[0]
    assert ref["name"] == es["spec"]["target"]["name"]
    assert "dummy" not in helm_render_text()


def test_tier_roster_is_ad382_mapping():
    # C01 AC2 + Q5 provenance: FAST = flash-TP1 lane, SMART and STRATEGIC
    # = swift-TP2 lane, raw served ids colon-free after the provider
    # prefix (a colon inside the id would break gpt-researcher's
    # provider:model split).
    docs = helm_template()
    env = backend_env(docs)
    assert env["FAST_LLM"]["value"] == FAST_LLM
    assert env["SMART_LLM"]["value"] == SMART_LLM
    assert env["STRATEGIC_LLM"]["value"] == SMART_LLM


def test_images_are_calendar_tag_pins():
    # C01 AC2: both images pinned to their newest immutable calendar tags,
    # not the rolling :main. Owner-direct 2026-12-20 (DECISIONS): the pins
    # live on the forge registry — ghcr calendar tags are absent — in the
    # registry-proven yy.mm.N form.
    docs = helm_template()
    deps = [d for d in docs if d.get("kind") == "Deployment"]
    containers = {c["name"]: c
                  for c in deps[0]["spec"]["template"]["spec"]["containers"]}
    assert containers["backend"]["image"] == (
        f"git.spencerslab.com/curatedforest/gpt-researcher:{BACKEND_TAG}")
    assert containers["frontend"]["image"] == (
        f"git.spencerslab.com/curatedforest/gpt-researcher-frontend:{FRONTEND_TAG}")


def test_outputs_volume_consumes_research_pvc():
    # C01 AC2 + C02 AC4 (cross-chunk): the outputs volume leaves emptyDir
    # for the SeaweedFS-backed `research` claim, mounted at the same path
    # the backend resolves outputs/ against.
    docs = helm_template()
    vol_claims = set()
    outputs_mount = None
    deps = [d for d in docs if d.get("kind") == "Deployment"]
    pod = deps[0]["spec"]["template"]["spec"]
    for v in pod.get("volumes", []):
        if "persistentVolumeClaim" in v:
            vol_claims.add(v["persistentVolumeClaim"]["claimName"])
    backend = [c for c in pod["containers"] if c["name"] == "backend"][0]
    for m in backend.get("volumeMounts", []):
        if m["mountPath"] == "/app/backend/outputs":
            outputs_mount = m["name"]
    assert outputs_mount is not None, "no mount at /app/backend/outputs"
    assert outputs_mount in vol_claims, (
        f"outputs mount {outputs_mount!r} does not ride a PVC claim")
    assert "research" in vol_claims


def test_no_sentinel_leaks_into_render():
    # C01 AC2: every sentinel the render consumes was resolved by the
    # --set layer — a leaked OVERRIDE_ in rendered output is the deploy
    # crash this test exists to catch.
    assert "OVERRIDE_" not in helm_render_text()


def test_bitwarden_sentinel_parity_with_custom_values():
    # C01 AC4: the chart carries exactly ONE OVERRIDE_VIA_CUSTOM_VALUES
    # sentinel — the new key seat — and custom-values/dev has the
    # counterpart entry (placeholder marker until the owner mints, per Q4;
    # the test asserts the KEY exists, never its value).
    chart_values = yaml.safe_load((CHART_DIR / "values.yaml").read_text())
    ids = chart_values.get("bitwardenIds") or {}
    sentinels = {k for k, v in ids.items() if v == "OVERRIDE_VIA_CUSTOM_VALUES"}
    assert sentinels == {"gpt-researcher-llm-key"}
    dev_cv = REPO_ROOT / "custom-values/dev/prod-values.yaml"
    if dev_cv.exists():
        cv = yaml.safe_load(dev_cv.read_text())
        assert "gpt-researcher-llm-key" in (cv.get("bitwardenIds") or {})


def test_trio_unchanged_no_new_seats():
    # C01 AC5: the dev service trio for gpt-researcher is untouched — the
    # chart entry and the `research` ingress subdomain, no new seats.
    dev_values = yaml.safe_load(
        (REPO_ROOT / "services/dev/prod/values.yaml").read_text())
    assert "gpt-researcher" in (dev_values.get("charts") or {})
    sub = (dev_values.get("ingress", {}).get("subdomains", {})
           .get("research", {}))
    assert sub.get("service") == "dev-gpt-researcher"
    assert sub.get("port") == 3000