# C07 + C23 — charts/ntfy: the approval channel.
#
# Contract graded here (chunks/C07.md AC1-AC7, re-anchored by chunks/C23.md
# task E — the chart Ingress of C07 is retired by the owner's restructure
# directive, so the ingress arms grade the generic-config route instead):
#   - the render is exactly Deployment + Service (app) + Service (ExternalName
#     alias) + ConfigMap + PVC + NetworkPolicy and NOTHING else — zero
#     chart-owned Ingress (C23 AC2);
#   - the alias Service: default namespace, type ExternalName, name equal to
#     the seat release name gpu-ntfy, externalName <release>.<ns>.svc.cluster.local,
#     port 8080 (C23 AC3), and its name EQUALS the `ingress.subdomains.ntfy`
#     `service:` string in services/gpu/prod (the leg that fails first if a
#     rename splits them);
#   - the gpu service umbrella renders exactly one Ingress for the seat:
#     host ntfy.gpu.spencerslab.com (unchanged), TLS from default's
#     cluster-wildcard-cert, namespace default, backend = the alias name
#     (C23 AC2);
#   - the app-template dependency is pinned 5.4.0 in Chart.yaml AND Chart.lock
#     AND the vendored tarball (C23 AC1, A-Q21), and the workload the bump
#     must not change keeps its image pin v2.38.4, pod labels
#     app.kubernetes.io/{name,instance}, probes and the existingClaim mount
#     (C23 AC4 — the netpol selects on the labels, so a label drift is a break);
#   - server.yml carries auth-default-access: deny-all, base-url
#     https://ntfy.gpu.spencerslab.com (C23 AC6) and the PVC-backed
#     cache/auth paths, and NO credential surface at any values setting
#     (a smuggle plant must redden, not render);
#   - upstream keys appear only with the iOS gate on;
#   - no `ntfy-tls` reference survives in the live tree (C23 AC5 — dated
#     history under .agents/plans/** and the scaffold roster row
#     C26 owns are excepted from the swept files);
#   - no OVERRIDE_* sentinel on the alias path (C23 task B);
#   - the netpol flows are exactly the approvals namespace + approver CIDR
#     in, DNS (+ gated upstream) out (C07 AC5, unchanged by the move — it
#     selects pods, not the Ingress).
#
# Values contract (pinned by the chunk): the `ntfy.iosUpstream.enabled` gate;
# the four verified server.yml keys (base-url, cache-file, auth-file,
# auth-default-access) plus upstream-base-url/upstream-access-token under the
# gate. The gate-on plant uses iosUpstream.baseUrl/accessToken — if dev's
# values spell the url legs differently, the gate-on leg reddens and the two
# are reconciled there (the OFF leg is strict either way: AC3's "only with
# the gate on" is the security-relevant half).
#
# Red posture: DESIGNED RED for the C23 re-anchored arms (kind set, alias
# detail, umbrella entry + backend equality, 5.4.0 pin, ntfy-tls sweep)
# until C23 dev lands; the C07 arms (server.yml, credentials, iOS gate,
# image/security, netpol flows) and the C23 regression arms (base-url,
# no-sentinel) are green at base and stay pinned. Environment gating per
# charts/litellm/tests/airouter_testlib.py: skip ONLY on missing
# helm/dependency; a missing chart is implementation-missing and fails red.
#
# Run per-directory: python3 -m pytest charts/ntfy/tests -q

from __future__ import annotations

import functools
import json
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parents[1]

RELEASE = "ntfy"
# The seat's real release name (<serviceName>-<appName>), the shape the
# generic-config `service:` string carries and the alias must equal.
ALIAS_RELEASE = "gpu-ntfy"
# The plan-Commands canonical render.
CANONICAL_SETS = ["--set", "domain=spencerslab.com", "--set", "clusterName=gpu",
                  "--set", "namespace=ntfy"]

# C23: the chart renders no Ingress any more — the kind set drops it and the
# two Services are the app Service plus the default-namespace alias.
EXPECTED_KINDS = {"Deployment", "Service", "ConfigMap", "PersistentVolumeClaim",
                  "NetworkPolicy"}
SERVER_YML_KEYS = {"base-url", "cache-file", "auth-file", "auth-default-access"}
UPSTREAM_KEYS = {"upstream-base-url", "upstream-access-token"}
NTFY_HOST = "ntfy.gpu.spencerslab.com"
APP_TEMPLATE_PIN = "5.4.0"


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


def chart_ready() -> bool:
    return (CHART_DIR / "Chart.yaml").is_file()


def deps_ready() -> tuple[bool, str]:
    if not chart_ready():
        return True, ""
    if not list(CHART_DIR.glob("charts/app-template-*.tgz")):
        return False, "app-template dependency missing (run: helm dependency update charts/ntfy)"
    return True, ""


_ok, _reason = helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)


def _render(overlay: dict | None = None, release: str = RELEASE) -> list[dict]:
    assert chart_ready(), (
        "charts/ntfy/Chart.yaml absent — the chart has not landed "
        "(designed-red: agent-test authored this contract before dev)"
    )
    cmd = ["helm", "template", release, str(CHART_DIR), *CANONICAL_SETS]
    with tempfile.TemporaryDirectory(prefix="ntfy-test-") as tmp:
        if overlay is not None:
            ov = Path(tmp) / "overlay.yaml"
            ov.write_text(yaml.safe_dump(overlay))
            cmd += ["-f", str(ov)]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        if out.returncode != 0:
            raise AssertionError(f"helm template failed (rc={out.returncode}):\n{out.stderr[-3000:]}")
        return [d for d in yaml.safe_load_all(out.stdout) if d]


@functools.lru_cache(maxsize=None)
def _canonical() -> tuple:
    return tuple(json.dumps(d, sort_keys=True) for d in _render())


def canonical_docs() -> list[dict]:
    return [json.loads(s) for s in _canonical()]


@functools.lru_cache(maxsize=None)
def _alias_release_render() -> str:
    # The seat-shaped render whose raw text the no-sentinel arm also reads.
    cmd = ["helm", "template", ALIAS_RELEASE, str(CHART_DIR), *CANONICAL_SETS]
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, (
        f"helm template {ALIAS_RELEASE} failed (rc={out.returncode}):\n{out.stderr[-3000:]}"
    )
    return out.stdout


@functools.lru_cache(maxsize=None)
def _umbrella_render() -> list[dict]:
    # The gpu service umbrella as the appset deploys it (sentinel roots
    # resolved by --set, the repo's render convention for OVERRIDE_VIA_APPSET).
    cmd = ["helm", "template", "gpu", str(REPO_ROOT / "services/gpu/prod"),
           "-f", str(REPO_ROOT / "custom-values/gpu/prod-values.yaml"),
           "--set", "domain=spencerslab.com", "--set", "clusterName=gpu"]
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    assert out.returncode == 0, (
        f"helm template gpu services/gpu/prod failed (rc={out.returncode}):\n{out.stderr[-3000:]}"
    )
    return [d for d in yaml.safe_load_all(out.stdout) if d]


def find(docs: list[dict], kind: str) -> list[dict]:
    return [d for d in docs if d.get("kind") == kind]


def server_yml(docs: list[dict]) -> dict:
    cms = [d for d in find(docs, "ConfigMap") if "server.yml" in (d.get("data") or {})]
    assert len(cms) == 1, f"expected exactly one ConfigMap carrying server.yml, got {len(cms)}"
    cfg = yaml.safe_load(cms[0]["data"]["server.yml"])
    assert isinstance(cfg, dict), "server.yml does not parse as a YAML mapping"
    return cfg


def main_container(docs: list[dict]) -> dict:
    dep = find(docs, "Deployment")[0]
    ctrs = dep["spec"]["template"]["spec"]["containers"]
    assert len(ctrs) == 1, f"ntfy ships exactly one container, got {len(ctrs)}"
    return ctrs[0]


def alias_services(docs: list[dict]) -> list[dict]:
    return [d for d in find(docs, "Service")
            if (d.get("spec") or {}).get("type") == "ExternalName"]


# --- C23 AC1/AC4: the 5.4.0 pin, three places -----------------------------------


@_requires_helm
@_requires_deps
def test_app_template_pin_is_540():
    chart = yaml.safe_load((CHART_DIR / "Chart.yaml").read_text()) or {}
    deps = [d for d in (chart.get("dependencies") or []) if d.get("name") == "app-template"]
    assert len(deps) == 1, f"exactly one app-template dependency expected, got {len(deps)}"
    assert str(deps[0].get("version")) == APP_TEMPLATE_PIN, (
        f"C23 AC1 (A-Q21): Chart.yaml pins app-template {deps[0].get('version')!r}, "
        f"want {APP_TEMPLATE_PIN}"
    )
    lock = yaml.safe_load((CHART_DIR / "Chart.lock").read_text()) or {}
    lock_deps = [d for d in (lock.get("dependencies") or []) if d.get("name") == "app-template"]
    assert lock_deps and str(lock_deps[0].get("version")) == APP_TEMPLATE_PIN, (
        f"C23 AC1: Chart.lock does not agree with the {APP_TEMPLATE_PIN} pin"
    )
    tgz = [p.name for p in (CHART_DIR / "charts").glob("app-template-*.tgz")]
    assert tgz == [f"app-template-{APP_TEMPLATE_PIN}.tgz"], (
        f"C23 AC1: vendored tarball {tgz} is not app-template-{APP_TEMPLATE_PIN}.tgz "
        "(helm dependency update charts/ntfy must re-vendor)"
    )


# --- C23 AC4: the bump changed nothing the workload contract depends on ----------


@_requires_helm
@_requires_deps
def test_workload_unchanged_by_the_bump():
    docs = canonical_docs()
    dep = find(docs, "Deployment")[0]
    ctr = main_container(docs)
    # The netpol selects on these labels (C07 AC5 arm below) — drift is a break.
    pod_labels = dep["spec"]["template"]["metadata"].get("labels") or {}
    assert pod_labels.get("app.kubernetes.io/name") == "ntfy", (
        f"C23 AC4: pod label app.kubernetes.io/name is {pod_labels.get('app.kubernetes.io/name')!r}"
    )
    assert pod_labels.get("app.kubernetes.io/instance") == RELEASE, (
        f"C23 AC4: pod label app.kubernetes.io/instance is "
        f"{pod_labels.get('app.kubernetes.io/instance')!r}, want {RELEASE!r} (release name)"
    )
    assert ctr.get("image") == "binwiederhier/ntfy:v2.38.4", (
        f"C23 AC4: image pin moved to {ctr.get('image')!r}, want binwiederhier/ntfy:v2.38.4"
    )
    assert ctr.get("livenessProbe") and ctr.get("readinessProbe"), (
        "C23 AC4: a probe disappeared across the 5.0.1 -> 5.4.0 bump"
    )
    claims = [(v.get("persistentVolumeClaim") or {}).get("claimName")
              for v in dep["spec"]["template"]["spec"].get("volumes") or []]
    assert "ntfy" in claims, (
        f"C23 AC4: the existingClaim ntfy mount is gone (volumes carry {claims!r})"
    )


# --- C23 AC2: zero chart-owned Ingress -------------------------------------------


@_requires_helm
@_requires_deps
def test_chart_renders_zero_ingress():
    docs = canonical_docs()
    ing = find(docs, "Ingress")
    assert not ing, (
        f"C23 AC2: the chart renders {len(ing)} Ingress object(s) — the route moved "
        "to the service's generic config (ingress.subdomains.ntfy); a chart-local "
        "Ingress back is the falsifier this arm reddens"
    )


# --- C23 AC1: the kind set is exactly five, two Services --------------------------


@_requires_helm
@_requires_deps
def test_kind_set_is_exactly_five_with_two_services():
    docs = canonical_docs()
    kinds = {d.get("kind") for d in docs}
    assert kinds == EXPECTED_KINDS, (
        f"C07 AC1/C23 AC2: rendered kinds {sorted(kinds)} != {sorted(EXPECTED_KINDS)}"
    )
    svcs = find(docs, "Service")
    assert len(svcs) == 2, (
        f"C23: expected the app Service + the ExternalName alias, got {len(svcs)}"
    )


# --- C23 AC3: the alias Service's shape -------------------------------------------


@_requires_helm
@_requires_deps
def test_alias_service_shape():
    docs = _render(release=ALIAS_RELEASE)
    aliases = alias_services(docs)
    assert len(aliases) == 1, (
        f"C23 AC3 (task B): charts/ntfy/templates/service-ntfy-alias.yaml must render "
        f"exactly one ExternalName Service at the seat release, got {len(aliases)}"
    )
    alias = aliases[0]
    meta = alias.get("metadata") or {}
    spec = alias.get("spec") or {}
    assert meta.get("name") == ALIAS_RELEASE, (
        f"C23 AC3: alias name is {meta.get('name')!r}, want {ALIAS_RELEASE!r} "
        "(the seat's <serviceName>-<appName> release name)"
    )
    assert meta.get("namespace") == "default", (
        f"C23 AC3: alias namespace is {meta.get('namespace')!r}, want default — "
        "a default Ingress cannot back a Service in another namespace, so the alias "
        "must live in default (never 'fix' it into ntfy)"
    )
    assert spec.get("externalName") == f"{ALIAS_RELEASE}.ntfy.svc.cluster.local", (
        f"C23 AC3: externalName is {spec.get('externalName')!r}, want "
        f"{ALIAS_RELEASE}.ntfy.svc.cluster.local"
    )
    ports = spec.get("ports") or []
    assert len(ports) == 1 and ports[0].get("port") == 8080, (
        f"C23 AC3: alias ports are {ports!r}, want exactly one on 8080 (.Values.port)"
    )


# --- C23 AC3: the generic entry names the alias the chart emits -------------------


@_requires_helm
@_requires_deps
def test_service_entry_names_the_alias():
    gv = yaml.safe_load((REPO_ROOT / "services/gpu/prod/values.yaml").read_text()) or {}
    entry = ((gv.get("ingress") or {}).get("subdomains") or {}).get("ntfy")
    assert isinstance(entry, dict), (
        "C23 task C (AC3): services/gpu/prod/values.yaml has no ingress.subdomains.ntfy "
        "entry — the generic-config route the chart's alias exists for"
    )
    assert entry.get("clusterBase") is True, (
        f"C23 AC2: the entry's clusterBase is {entry.get('clusterBase')!r}, want true "
        "(the falsifier: clusterBase false moves the host off ntfy.gpu.<domain>)"
    )
    assert entry.get("port") == 8080, f"C23 AC3: entry port is {entry.get('port')!r}, want 8080"
    assert not entry.get("serviceName"), (
        "C23 task C: the entry carries serviceName — owner answer 7 keeps ntfy off the "
        "public edge and C27 is the only public alias this ticket grows"
    )
    alias = alias_services(_render(release=ALIAS_RELEASE))
    assert len(alias) == 1, f"C23 AC3: {len(alias)} ExternalName Services rendered"
    assert entry.get("service") == alias[0]["metadata"]["name"], (
        f"C23 AC3: the generic entry's service: {entry.get('service')!r} != the alias "
        f"the chart emits {alias[0]['metadata']['name']!r} — a rename that splits them "
        "reddens here first"
    )


# --- C23 AC2: the umbrella renders the seat's one Ingress --------------------------


@_requires_helm
@_requires_deps
def test_umbrella_renders_the_seat_ingress():
    docs = _umbrella_render()
    seat = [d for d in find(docs, "Ingress")
            if any(r.get("host") == NTFY_HOST for r in (d.get("spec") or {}).get("rules") or [])]
    assert len(seat) == 1, (
        f"C23 AC2: services/gpu/prod renders {len(seat)} Ingress(es) for {NTFY_HOST}, want 1"
    )
    ing = seat[0]
    meta = ing.get("metadata") or {}
    assert meta.get("namespace") == "default", (
        f"C23 AC2: the seat Ingress sits in {meta.get('namespace')!r}, want default"
    )
    tls = [t.get("secretName") for t in (ing.get("spec") or {}).get("tls") or []]
    assert tls == ["cluster-wildcard-cert"], (
        f"C23 AC2: TLS secret is {tls!r}, want cluster-wildcard-cert (default's cert — "
        "the per-namespace ntfy-tls dependency retires with this chunk)"
    )
    backends = [p.get("backend", {}).get("service", {})
                for r in (ing.get("spec") or {}).get("rules") or []
                for p in r.get("http", {}).get("paths") or []]
    assert backends and all(b.get("name") == ALIAS_RELEASE for b in backends), (
        f"C23 AC2/AC3: backends are {backends!r}, want every one {ALIAS_RELEASE!r} "
        "(the alias name the chart emits)"
    )


# --- C23 AC5: no ntfy-tls reference survives in the live tree ----------------------


@_requires_helm
@_requires_deps
def test_no_ntfy_tls_reference_survives():
    # Dated history (.agents/plans/**) and the scaffold roster row
    # C26 owns are excepted by the AC itself — neither is swept here.
    swept = [CHART_DIR / "Chart.yaml", CHART_DIR / "values.yaml", CHART_DIR / "README.md",
             REPO_ROOT / "services/gpu/prod/values.yaml",
             REPO_ROOT / ".agents/notes/warpgate-runbook.md"]
    swept += sorted((CHART_DIR / "templates").glob("*"))
    swept += sorted((REPO_ROOT / "services/gpu/prod/templates").glob("*"))
    hits = []
    for p in swept:
        if p.is_file() and "ntfy-tls" in p.read_text():
            hits.append(str(p.relative_to(REPO_ROOT)))
    assert not hits, (
        f"C23 AC5: 'ntfy-tls' survives outside dated history and the C26 roster row: {hits}"
    )


# --- C23 task B: no sentinel on the alias path ------------------------------------


@_requires_helm
@_requires_deps
def test_no_sentinel_on_the_alias_path():
    raw = _alias_release_render()
    assert "OVERRIDE_" not in raw, (
        "C23 task B: an OVERRIDE_* sentinel renders with the alias path resolved — "
        "the alias carries no secret and no appset-resolved root of its own"
    )


# --- C07 AC2: server.yml keys and deny-all -----------------------------------------


@_requires_helm
@_requires_deps
def test_server_yml_keys_and_deny_all():
    cfg = server_yml(canonical_docs())
    extra = set(cfg) - SERVER_YML_KEYS
    assert not extra, (
        f"C07 AC2: server.yml carries keys beyond the verified four: {sorted(extra)} "
        "(an invented key reddens)"
    )
    assert cfg.get("auth-default-access") == "deny-all", (
        f"C07 AC2: auth-default-access is {cfg.get('auth-default-access')!r}, want deny-all"
    )
    assert cfg.get("base-url"), "C07 AC2: server.yml has no base-url"
    paths = {}
    for key in ("cache-file", "auth-file"):
        val = str(cfg.get(key, ""))
        assert val.startswith("/"), f"C07 AC2: {key} is not an absolute path ({val!r})"
        paths[key] = val
    assert paths["cache-file"] != paths["auth-file"], (
        f"C07 AC2: cache-file and auth-file share the path {paths['cache-file']!r}"
    )
    # The two paths live on the PVC (the Deployment mounts it somewhere):
    dep = find(canonical_docs(), "Deployment")[0]
    mounts = dep["spec"]["template"]["spec"]["containers"][0].get("volumeMounts") or []
    assert mounts, "C07 AC2: the ntfy container mounts no volume — the PVC-backed paths dangle"


# --- C23 AC6: the base-url the ConfigMap writes is unchanged -----------------------


@_requires_helm
@_requires_deps
def test_base_url_unchanged():
    cfg = server_yml(canonical_docs())
    assert cfg.get("base-url") == f"https://{NTFY_HOST}", (
        f"C23 AC6: base-url is {cfg.get('base-url')!r}, want https://{NTFY_HOST!r} — "
        "the host the seat's APPROVALS_BASE_URL/README topics and the C08 publisher "
        "depend on must not move with the ingress route"
    )


# --- C07 AC2: no credential surface at any values setting ---------------------------


@_requires_helm
@_requires_deps
def test_no_credential_surface():
    docs = canonical_docs()
    cfg = server_yml(docs)
    for banned in ("auth-users", "auth-access", "token", "upstream-access-token"):
        assert banned not in cfg, f"C07 AC2: server.yml carries {banned!r} at defaults"
    # The values source itself carries no credential keys (the chart renders
    # an explicit key set; a values-level credential surface is a violation).
    vals_text = (CHART_DIR / "values.yaml").read_text()
    for banned in ("auth-users", "auth-access"):
        assert banned not in vals_text, (
            f"C07 AC2: charts/ntfy/values.yaml carries {banned!r} — tokens never reach a ConfigMap"
        )
    # Smuggle plant: values trees that try to pass auth-users/auth-access
    # through must NOT land them in the ConfigMap.
    plants = [
        {"ntfy": {"auth-users": ["evil:topic:rw"], "auth-access": ["evil:topic:rw"]}},
        {"auth-users": ["evil:topic:rw"]},
        {"config": {"auth-users": ["evil:topic:rw"]}},
    ]
    for plant in plants:
        cfg2 = server_yml(_render(plant))
        assert "auth-users" not in cfg2 and "auth-access" not in cfg2, (
            f"C07 AC2: the smuggle plant {plant!r} landed credential keys in server.yml"
        )


# --- C07 AC3: the iOS upstream gate --------------------------------------------------


@_requires_helm
@_requires_deps
def test_ios_upstream_gate():
    # Gate OFF (owner answer 8): neither key may appear.
    cfg = server_yml(canonical_docs())
    leaked = UPSTREAM_KEYS & set(cfg)
    assert not leaked, f"C07 AC3: upstream keys {sorted(leaked)} render with the gate off"
    # Gate ON: the keys appear only with a url to render — consistency, not
    # invention: if the chart's own values (or the plant) supply a url, the
    # rendered server.yml must carry both keys.
    vals = yaml.safe_load((CHART_DIR / "values.yaml").read_text()) or {}
    ios = (vals.get("ntfy") or {}).get("iosUpstream") or {}
    url = ios.get("baseUrl") or ios.get("url")
    on_docs = _render({"ntfy": {"iosUpstream": {"enabled": True,
                                                "baseUrl": "https://ntfy.sh",
                                                "accessToken": "plant-token"}}})
    cfg_on = server_yml(on_docs)
    if url or ios.get("baseUrl") or ios.get("url"):
        assert UPSTREAM_KEYS <= set(cfg_on), (
            f"C07 AC3: the gate is on and a url exists, but server.yml lacks {sorted(UPSTREAM_KEYS)}"
        )
    for banned in ("auth-users", "auth-access"):
        assert banned not in cfg_on, f"C07 AC3: the gate-on render smuggles {banned}"
    # The values comment states what the upstream discloses (AC3's second half).
    vals_text = (CHART_DIR / "values.yaml").read_text()
    assert re.search(r"poll request|topic name|disclos", vals_text), (
        "C07 AC3: the values comment does not state what the upstream discloses"
    )


# --- C07 AC4: pinned image + security context ----------------------------------------


@_requires_helm
@_requires_deps
def test_pinned_image_and_security_context():
    docs = canonical_docs()
    ctr = main_container(docs)
    img = str(ctr.get("image", ""))
    m = re.match(r"^binwiederhier/ntfy:v(\d+)\.(\d+)\.(\d+)$", img)
    assert m, f"C07 AC4: image {img!r} is not binwiederhier/ntfy:vX.Y.Z (never latest)"
    ver = tuple(int(g) for g in m.groups())
    assert ver >= (2, 38, 4), f"C07 AC4: image {img!r} is older than the verified stable v2.38.4"
    sc = ctr.get("securityContext") or {}
    caps = sc.get("capabilities") or {}
    assert caps.get("drop") == ["ALL"], f"C07 AC4: capabilities.drop is {caps.get('drop')!r}, want [ALL]"
    assert sc.get("allowPrivilegeEscalation") is False, (
        f"C07 AC4: allowPrivilegeEscalation is {sc.get('allowPrivilegeEscalation')!r}"
    )
    assert sc.get("readOnlyRootFilesystem") is True, (
        f"C07 AC4: readOnlyRootFilesystem is {sc.get('readOnlyRootFilesystem')!r}"
    )


# --- C07 AC5: netpol flows (unchanged by C23 — it selects pods, not the Ingress) -----


@_requires_helm
@_requires_deps
def test_netpol_flows():
    docs = canonical_docs()
    np = find(docs, "NetworkPolicy")[0]
    spec = np["spec"]
    dep = find(docs, "Deployment")[0]
    dep_labels = dep["spec"]["selector"]["matchLabels"]
    sel = spec.get("podSelector", {}).get("matchLabels", {})
    assert sel and all(dep_labels.get(k) == v for k, v in sel.items()), (
        f"C07 AC5: the netpol selector {sel!r} does not select the ntfy pod labels {dep_labels!r}"
    )
    ing_flat = json.dumps(spec.get("ingress") or [])
    # From-legs: exactly two — the approvals namespace and an ipBlock.
    assert "warpgate-approvals" in ing_flat, "C07 AC5: no warpgate-approvals from-leg"
    assert "ipBlock" in ing_flat, "C07 AC5: no approver ipBlock from-leg"
    legs = len((spec.get("ingress") or [{}])[0].get("from", [])) if spec.get("ingress") else 0
    assert legs == 2, f"C07 AC5: the ingress rule carries {legs} from-legs, want exactly 2"
    eg_flat = json.dumps(spec.get("egress") or [])
    assert "53" in eg_flat, "C07 AC5: no DNS egress leg"
    assert "443" not in eg_flat, (
        "C07 AC5: an upstream 443 egress leg renders with the iOS gate off"
    )