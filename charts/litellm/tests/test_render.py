# C01 render contract — charts/litellm chart machinery (chunks/C01.md AC1-AC7).
# Every arm names its acceptance criterion; the render is the plan-Commands
# canonical trio (airouter_testlib). Designed-red while charts/litellm is
# absent: the red message names C01, never a harness error.

from __future__ import annotations

import re

import pytest

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

UUID_RE = re.compile(r"\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b")


def test_ac1_helm_lint_and_canonical_render_pass():
    """AC1: dependency+lint+template pass on the tree (lint runs here so a
    lint-only break cannot hide behind a cached render)."""
    import subprocess

    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    lint = subprocess.run(["helm", "lint", str(A.CHART_DIR)], capture_output=True, text=True, timeout=300)
    assert lint.returncode == 0, f"helm lint failed:\n{lint.stdout}{lint.stderr}"
    assert A.render_raw(), "canonical render produced no output"


def test_ac2_no_override_sentinels_in_render():
    """AC2: with the test UUID set, no OVERRIDE_VIA_*/OVERRIDE_NEEDED string
    survives into any rendered object."""
    raw = A.render_raw()
    hits = [ln for ln in raw.splitlines() if re.search(r"OVERRIDE_(VIA|NEEDED)", ln)]
    assert not hits, f"sentinel leak into the render: {hits[:5]}"


def test_ac3_configmap_directory_mount_no_subpath():
    """AC3: the config arrives as a DIRECTORY mount at /app/config — a subPath
    mount silently never receives ConfigMap updates, killing the D2 swap path
    (EXPLORE gotcha 2)."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    docs = A.render_docs()
    dep = A.deployment(docs)
    mounts = A.main_container(dep).get("volumeMounts") or []
    cfg_mounts = [m for m in mounts if m.get("mountPath") == "/app/config"]
    assert cfg_mounts, f"no /app/config mount; mounts={mounts}"
    for m in cfg_mounts:
        assert not m.get("subPath"), f"/app/config mounted via subPath ({m}) — hot-reload dies"
    vol_names = {m["name"] for m in cfg_mounts}
    vols = {v["name"]: v for v in dep["spec"]["template"]["spec"].get("volumes", [])}
    for name in vol_names:
        assert "configMap" in (vols.get(name) or {}), f"volume {name} is not ConfigMap-backed: {vols.get(name)}"


def test_ac3_reloader_annotation_on_pod():
    """AC3 (D2 swap path): reloader.stakater.com/auto: "true" on the pod
    template — the Git→ConfigMap→restart sync the owner approved."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    dep = A.deployment(A.render_docs())
    ann = A.pod_annotations(dep)
    assert ann.get("reloader.stakater.com/auto") == "true", f"reloader annotation missing/wrong: {ann}"


def test_ac4_image_port_probes_and_strategy():
    """AC4: pinned image (no latest/main), port 4000, the cheap lane-
    independent probe pair (/health fans per-lane checks once D15 health
    routing is on — S19/S23, so it is deliberately NOT a probe), and
    maxSurge1/maxUnavailable0 (a config swap never blanks the front, D2)."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    dep = A.deployment(A.render_docs())
    ctr = A.main_container(dep)
    assert ctr["image"] == A.IMAGE, f"image is {ctr['image']!r}, want exactly {A.IMAGE}"
    ports = [c.get("containerPort") for c in ctr.get("ports", [])]
    assert A.PORT in ports, f"no containerPort {A.PORT}: {ports}"
    for probe, path in (("readinessProbe", "/health/readiness"), ("livenessProbe", "/health/liveness")):
        p = ctr.get(probe) or {}
        assert (p.get("httpGet") or {}).get("path") == path, f"{probe} is {p.get('httpGet')}, want {path}"
    su = ((dep["spec"].get("strategy") or {}).get("rollingUpdate") or {})
    assert str(su.get("maxSurge")) == "1" and str(su.get("maxUnavailable")) == "0", f"strategy is {su}"
    svc = A.one_kind(A.render_docs(), "Service")
    sp = svc["spec"]["ports"][0]
    assert sp["port"] == A.PORT and str(sp.get("targetPort")) == str(A.PORT), f"service port pair is {sp}"


def test_ac4_service_name_matches_ingress_literal():
    """C01 task naming law, AM-17 owner-review rename shape: at the umbrella
    seat the rendered Service must come out gpu-litellm — the C03 ingress
    `service:` literal (host ai-router.spencerslab.com UNCHANGED, backend
    renamed with the chart) and the appset name law (serviceName+appName)
    both pin it. The test release renders the plain `litellm` identity
    (values nameOverride litellm, charts/litellm/values.yaml:712) — the
    seat release renders gpu-litellm; both names are stable under their own
    release name."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    for release, want in (("litellm", "litellm"), ("gpu-litellm", "gpu-litellm")):
        names = [s["metadata"]["name"] for s in A.find_kind(A.render_docs(release=release), "Service")]
        assert want in names, (
            f"release {release!r} renders services {names} — no {want!r}; "
            "the ingress service: literal would 502 (naming law, AM-17)"
        )


def test_ac5_master_key_secret_shape():
    """AC5: LITELLM_MASTER_KEY arrives ONLY via secretKeyRef; the External
    Secret reads .Values.bitwardenIds.litellm (remoteRef.key == the render's
    test UUID), the bitwarden-login store, the item's built-in password
    field (AM-18 reopen #3: each secret is its OWN LOGIN item — the
    searxng precedent; the bitwarden-fields store would only resolve custom
    fields), and the key
    the container consumes exists on the secret it references."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    docs = A.render_docs()
    ctr = A.main_container(A.deployment(docs))
    envs = {e["name"]: e for e in ctr.get("env", [])}
    mk = envs.get("LITELLM_MASTER_KEY")
    assert mk, f"LITELLM_MASTER_KEY env absent: {sorted(envs)}"
    assert "value" not in mk, "master key shipped as a plain env value (D8 forbids)"
    ref = (mk.get("valueFrom") or {}).get("secretKeyRef") or {}
    assert ref.get("key") == "LITELLM_MASTER_KEY", f"secretKeyRef.key is {ref.get('key')!r}"
    es = A.find_kind(docs, "ExternalSecret")
    assert len(es) == 1, f"expected exactly one ExternalSecret, got {len(es)}"
    spec = es[0]["spec"]
    assert spec["target"]["name"] == ref.get("name"), (
        f"container consumes secret {ref.get('name')!r}, ExternalSecret writes {spec['target']['name']!r}"
    )
    data = spec["data"]
    # NIT-R5-2: both data entries are bitwarden-login/password post-mint and
    # CANONICAL_SETS feeds both the same test-uuid — a store-name selector no
    # longer discriminates the master leg. Select it by secretKey explicitly.
    entry = next((d for d in data if d.get("secretKey") == "LITELLM_MASTER_KEY"), None)
    assert entry, f"no LITELLM_MASTER_KEY data entry: {data}"
    rr = entry["remoteRef"]  # item-level sibling of sourceRef (external-secrets v1; the nested path is CRD-pruned)
    assert rr["key"] == "test-uuid", f"remoteRef.key {rr['key']!r} is not .Values.bitwardenIds.litellm"
    assert rr.get("property") == "password", (
        f"remoteRef.property is {rr.get('property')!r} (AM-18: the LOGIN item's built-in password)")
    rendered_secret_keys = {d.get("secretKey") for d in data} | set((spec["target"].get("template") or {}).get("data", {}))
    assert "LITELLM_MASTER_KEY" in rendered_secret_keys, (
        f"secret keys {rendered_secret_keys} never carry LITELLM_MASTER_KEY — the pod would boot-loop"
    )


def test_ac5_no_hardcoded_uuid_in_chart_dir():
    """AC5 (2): the UUID is custom-values property — no Bitwarden-style UUID
    literal anywhere under charts/litellm (dependency tgz subtree excepted,
    it is vendored payload)."""
    A.require_chart("C01")
    offenders = []
    for path in A.CHART_DIR.rglob("*"):
        if not path.is_file() or path.suffix in {".tgz"} or "charts/" in str(path.relative_to(A.CHART_DIR)) + "/":
            continue
        try:
            text = path.read_text()
        except (UnicodeDecodeError, PermissionError):
            continue
        for ln, line in enumerate(text.splitlines(), 1):
            if UUID_RE.search(line):
                offenders.append(f"{path.relative_to(A.CHART_DIR)}:{ln}")
    assert not offenders, f"hardcoded UUID literals (belongs in custom-values/gpu): {offenders}"


def test_ac6_d8_scrape_pair_gated():
    """AC6: the D-8 pair renders on the pod, gated by
    app-template.monitoring.annotations (qualified --set law); gate-off keeps
    the keys with inert empty values (app-template tpl semantics — cf. the
    radiance comment), gate-on carries port 4000."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    on = A.pod_annotations(A.deployment(A.render_docs()))
    assert on.get("k8s.grafana.com/scrape") == "true", f"scrape annotation off by default: {on}"
    assert str(on.get("k8s.grafana.com/metrics.portNumber")) == "4000", f"portNumber: {on}"
    off_docs = A.render_docs(extra_sets=("app-template.monitoring.annotations=false",))
    off = A.pod_annotations(A.deployment(off_docs))
    for key in ("k8s.grafana.com/scrape", "k8s.grafana.com/metrics.portNumber"):
        assert key in off and not off[key], f"gate-off left {key}={off.get(key)!r} live (want inert empty)"


def test_ac7_security_context():
    """AC7: drop ALL + no privilege escalation."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    dep = A.deployment(A.render_docs())
    scs = [dep["spec"]["template"]["spec"].get("securityContext") or {},
           A.main_container(dep).get("securityContext") or {}]
    merged = {k: v for sc in scs for k, v in sc.items()}
    assert merged.get("allowPrivilegeEscalation") is False, f"allowPrivilegeEscalation: {merged}"
    drops = ((merged.get("capabilities") or {}).get("drop")) or []
    assert "ALL" in drops, f"capabilities.drop is {drops}"


def test_env_posture_flags():
    """C01 task env block: docs/OpenAPI off (RESEARCH Q7 posture), cost map
    local (D9 — no startup egress dependency). Plain env values are fine here;
    only the master key is secret-gated."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    envs = {e["name"]: e for e in A.main_container(A.deployment(A.render_docs())).get("env", [])}
    for name in ("NO_DOCS", "NO_OPENAPI", "LITELLM_LOCAL_MODEL_COST_MAP"):
        assert str(envs.get(name, {}).get("value", "")).lower() == "true", f"{name} not env-true: {envs.get(name)}"


def test_starter_config_master_key_ref():
    """C01 starter config floor (survives C02): general_settings.master_key is
    the os.environ/LITELLM_MASTER_KEY reference and at least one model_list
    entry renders — anything richer is C02's contract, not pinned here."""
    A.require_chart("C01")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    cfg = A.rendered_config()
    gs = cfg.get("general_settings") or {}
    assert str(gs.get("master_key", "")).endswith("LITELLM_MASTER_KEY") and "os.environ" in str(gs.get("master_key")), (
        f"master_key is {gs.get('master_key')!r}, want os.environ/LITELLM_MASTER_KEY"
    )
    assert A.model_list(cfg), "starter config carries no model_list"
