# C27 — the `ssh` alias: the values-only pair that publishes Warpgate's
# web front door at ssh.<domain> (owner directive 2026-12-19, D-V).
#
# Contract graded here (chunks/C27.md AC1-AC3 + task D's pairing law):
# - the hub entry: proxy-local's proxy.subdomains.ssh — target: gpu (the
#   gpu cluster apex, the llama/ai-router gpu-row shape), crowdsec +
#   user-allowlist-remote chain (A-Q19), NO ssoRedirectPath (the hub SSO
#   hop was rejected; Warpgate's own login is the Keycloak round trip),
#   and no clusterBase/service word (the host string is ssh.<domain> and
#   the backend is the <name>-service ExternalName the template derives).
# - the owning-cluster entry: gpu's ingress.subdomains.ssh — clusterBase
#   (host ssh.gpu.<domain>), serviceName: ssh (the public host, the ONLY
#   publication this ticket grows), service naming the C26 alias, port
#   8888 (the bastion pod's HTTP port).
# - the pairing law: the entry's `service:` string equals the ExternalName
#   alias the merged chart renders at the gpu-warpgate-admin seat — the
#   two strings are the coupling, and the alias it names (serversscheme
#   https, externalName into warpgate-admin) is C26's object consumed as a
#   dependency, asserted here as the dependency it is.
# - no chart object: C27 adds no chart object — the seat render keeps
#   zero Ingress (C26 AC1's law) and no chart values names an ssh route;
#   a chart-side ssh object would be the fix belonging to C26, not here.
# - the boundary (A-Q18, shipped shape): the alias carries the web front
#   door over HTTPS only; nothing in this chunk publishes a port.
#
# Red posture: DESIGNED RED until C27 dev lands — neither values entry
# exists yet, so every leg reddens and flips green with dev's commit.
# The falsifiers run in-test against --set overlays (they work on the
# pre-dev tree too: they grade the grader, not the entry).
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import functools
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

import pytest
import yaml

import c24_identity as ci

HERE = Path(__file__).resolve().parent
REPO_ROOT = ci.REPO_ROOT
CHART_DIR = HERE.parent
GPU_VALS = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
PROXY_LOCAL_VALS = REPO_ROOT / "services" / "proxy-local" / "prod" / "values.yaml"
PROXY_LOCAL_DIR = REPO_ROOT / "services" / "proxy-local" / "prod"
PROXY_LOCAL_CV = REPO_ROOT / "custom-values" / "proxy-local" / "prod-values.yaml"

DOMAIN = "spencerslab.com"
SERVERSSCHEME = "traefik.ingress.kubernetes.io/service.serversscheme"
HUB_HOST = f"ssh.{DOMAIN}"
CLUSTER_HOST = f"ssh.gpu.{DOMAIN}"
ALIAS = "gpu-warpgate-admin"
MIDDLEWARES = "kube-system-crowdsec@kubernetescrd,user-allowlist-remote@file"


def _helm() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


_ok, _reason = _helm()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)


def _deps_ok(*dirs: Path) -> tuple[bool, str]:
    for d in dirs:
        if not list(d.glob("charts/*.tgz")):
            return False, (f"{d.relative_to(REPO_ROOT)} subcharts missing "
                           f"(run: helm dependency update {d.relative_to(REPO_ROOT)})")
    return True, ""


_warpgate_deps, _wg_reason = _deps_ok(CHART_DIR)
_proxy_deps, _pl_reason = _deps_ok(PROXY_LOCAL_DIR)
_requires_warpgate = pytest.mark.skipif(not _warpgate_deps, reason=_wg_reason)
_requires_proxy = pytest.mark.skipif(not _proxy_deps, reason=_pl_reason)


def _run(cmd: list[str]) -> list[dict]:
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    assert out.returncode == 0, (
        f"{' '.join(cmd[:4])}... failed (rc={out.returncode}):\n{out.stderr[-3000:]}"
    )
    return [d for d in yaml.safe_load_all(out.stdout) if d]


def render_bastion_seat(extra_sets: list[str] | None = None) -> list[dict]:
    """The gpu-warpgate-admin seat at its DEPLOY release (the release the
    generic entry's `service:` string names) — C26's construction. The
    alias Service is named .Release.Name, so the release IS the ALIAS
    string; prefixing it again (gpu-gpu-warpgate-admin) would render an
    alias name the entry never names."""
    element = ci.seat_element("warpgate-admin")
    cmd = ["helm", "template", ALIAS, str(CHART_DIR),
           "--set", "appName=warpgate-admin", "--set", "namespace=warpgate-admin",
           "--set", f"domain={DOMAIN}", "--set", "clusterName=gpu",
           "--set", "serviceName=gpu"]
    with tempfile.TemporaryDirectory(prefix="c27-test-") as tmp:
        ov = Path(tmp) / "overlay.yaml"
        ov.write_text(yaml.safe_dump(element))
        cmd += ["-f", str(ov)]
        if extra_sets:
            cmd += extra_sets
        return _run(cmd)


def render_proxy_local(extra_sets: list[str] | None = None) -> list[dict]:
    cmd = ["helm", "template", "proxy-local", str(PROXY_LOCAL_DIR),
           "-f", str(PROXY_LOCAL_CV),
           "--set", f"domain={DOMAIN}", "--set", "clusterName=hub"]
    if extra_sets:
        cmd += extra_sets
    return _run(cmd)


def render_gpu_umbrella(extra_sets: list[str] | None = None) -> list[dict]:
    cmd = ["helm", "template", "gpu", str(REPO_ROOT / "services" / "gpu" / "prod"),
           "-f", str(REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"),
           "--set", f"domain={DOMAIN}", "--set", "clusterName=gpu"]
    if extra_sets:
        cmd += extra_sets
    return _run(cmd)


@functools.lru_cache(maxsize=None)
def _bastion_cached(sets: tuple) -> tuple:
    return tuple(json.dumps(d, sort_keys=True, default=str)
                 for d in render_bastion_seat(list(sets) if sets else None))


def bastion_docs(sets: list[str] | None = None) -> list[dict]:
    return [json.loads(s) for s in _bastion_cached(tuple(sets) if sets else ())]


@functools.lru_cache(maxsize=None)
def _proxy_cached(sets: tuple) -> tuple:
    return tuple(json.dumps(d, sort_keys=True, default=str)
                 for d in render_proxy_local(list(sets) if sets else None))


def proxy_docs(sets: list[str] | None = None) -> list[dict]:
    return [json.loads(s) for s in _proxy_cached(tuple(sets) if sets else ())]


@functools.lru_cache(maxsize=None)
def _umbrella_cached(sets: tuple) -> tuple:
    return tuple(json.dumps(d, sort_keys=True, default=str)
                 for d in render_gpu_umbrella(list(sets) if sets else None))


def umbrella_docs(sets: list[str] | None = None) -> list[dict]:
    return [json.loads(s) for s in _umbrella_cached(tuple(sets) if sets else ())]


def _lift_rosters(path: Path) -> list[tuple[str, dict]]:
    """Every `subdomains:` roster in a values file as (label, entries).

    Textual lift, not a whole-file load: proxy-local's values carry a
    duplicate YAML anchor (&port defined twice) that PyYAML's whole-file
    load rejects while helm tolerates it, so each roster is lifted as its
    indented block and parsed on its own. Label = the parent key of the
    roster (proxy.subdomains, ingress.subdomains, …)."""
    lines = path.read_text().splitlines()
    out = []
    for i, l in enumerate(lines):
        s = l.strip()
        if not s or s.startswith("#") or not s.endswith("subdomains:"):
            continue
        indent = len(l) - len(l.lstrip())
        parent = ""
        for j in range(i - 1, -1, -1):
            m = lines[j]
            if not m.strip() or m.strip().startswith("#"):
                continue
            if (len(m) - len(m.lstrip())) < indent and m.rstrip().endswith(":"):
                parent = m.strip()[:-1]
                break
        block = []
        for j in range(i + 1, len(lines)):
            m = lines[j]
            if not m.strip() or m.strip().startswith("#"):
                continue
            if (len(m) - len(m.lstrip())) <= indent:
                break
            block.append(m)
        if not block:
            out.append((f"{parent}.subdomains", {}))
            continue
        base = min(len(m) - len(m.lstrip()) for m in block)
        out.append((f"{parent}.subdomains",
                    yaml.safe_load("\n".join(m[base:] for m in block)) or {}))
    return out


def _hub_entry() -> dict:
    rosters = dict(_lift_rosters(PROXY_LOCAL_VALS))
    entry = (rosters.get("proxy.subdomains") or {}).get("ssh")
    assert isinstance(entry, dict), (
        "C27 task A: services/proxy-local/prod/values.yaml carries no "
        "proxy.subdomains.ssh entry — the hub half of the alias has not landed"
    )
    return entry


def _gpu_entry() -> dict:
    v = yaml.safe_load(GPU_VALS.read_text()) or {}
    entry = ((v.get("ingress") or {}).get("subdomains") or {}).get("ssh")
    assert isinstance(entry, dict), (
        "C27 task B: services/gpu/prod/values.yaml carries no "
        "ingress.subdomains.ssh entry — the owning-cluster half has not landed"
    )
    return entry


# --- the two entries, values-only ----------------------------------------------------------------


def test_proxy_local_entry_shape():
    """Task A / AC1's values contract: the llama/ai-router gpu-row shape —
    target: gpu, the A-Q19 chain, and NO ssoRedirectPath (an edge SSO hop
    would fight Warpgate's own Keycloak round trip). No clusterBase and no
    `service` word: the host string is ssh.<domain> and the backend is the
    template-derived ssh-service ExternalName."""
    entry = _hub_entry()
    assert entry.get("target") == "gpu", (
        f"C27 task A: target {entry.get('target')!r}, want 'gpu' (the gpu "
        f"cluster apex — the chain the ExternalName + external-dns follow)"
    )
    mws = str(entry.get("middlewares") or "")
    assert "kube-system-crowdsec@kubernetescrd" in mws, (
        f"C27/A-Q19: middlewares {mws!r} lack the crowdsec leg"
    )
    assert "user-allowlist-remote@file" in mws, (
        f"C27/A-Q19: middlewares {mws!r} lack the user-allowlist-remote leg"
    )
    assert not entry.get("ssoRedirectPath"), (
        "C27/A-Q19: the entry carries ssoRedirectPath — the hub SSO hop was "
        "rejected (Warpgate's login is its own Keycloak round trip); the "
        "no-SSO-callback render leg reddens with this key present"
    )
    assert entry.get("loginSubDomain") == "login", (
        f"C27 task A: loginSubDomain {entry.get('loginSubDomain')!r}, want "
        f"'login' (the shape task A names for the gpu-row entry)"
    )
    assert not entry.get("clusterBase"), (
        f"C27: clusterBase {entry.get('clusterBase')!r} — the hub host is "
        f"ssh.{DOMAIN}, never cluster-scoped"
    )
    assert not entry.get("service"), (
        f"C27: service {entry.get('service')!r} — the hub backend must stay "
        f"the template-derived ssh-service ExternalName (AC1)"
    )


def test_gpu_entry_shape():
    """Task B / AC2's values contract: clusterBase (the mesh hop
    ssh.gpu.<domain>), serviceName: ssh (THE public host — this ticket's
    only publication), service naming the C26 alias, port 8888 (the
    bastion pod's HTTP port)."""
    entry = _gpu_entry()
    assert entry.get("clusterBase") is True, (
        f"C27 task B: clusterBase {entry.get('clusterBase')!r}, want true "
        f"(mesh hop {CLUSTER_HOST})"
    )
    assert entry.get("serviceName") == "ssh", (
        f"C27 task B: serviceName {entry.get('serviceName')!r}, want 'ssh' "
        f"— the public host {HUB_HOST} is the alias's whole point"
    )
    assert entry.get("service") == ALIAS, (
        f"C27 task B: service {entry.get('service')!r}, want {ALIAS!r} "
        f"(the C26 alias the merged chart renders)"
    )
    assert entry.get("port") == 8888, (
        f"C27 task B: port {entry.get('port')!r}, want 8888 (the bastion "
        f"pod Service's HTTP port)"
    )


# --- the pairing law + the consumed C26 dependency ----------------------------------------------


def test_entry_pair_names_the_alias_the_chart_renders():
    """Task D's pairing leg: the gpu entry's `service:` string equals the
    ExternalName alias the merged chart actually renders at the
    gpu-warpgate-admin seat — a rename on either side splits the public
    route. The alias itself (externalName into warpgate-admin, port 8888,
    serversscheme: https) is C26's object consumed as the dependency it
    is: if it is missing or mis-annotated, the fix belongs in C26."""
    entry = _gpu_entry()
    docs = bastion_docs()
    als = [d for d in docs
           if d.get("kind") == "Service"
           and (d.get("metadata") or {}).get("namespace") == "default"
           and (d.get("spec") or {}).get("type") == "ExternalName"]
    assert len(als) == 1, (
        f"C27/C26: the seat renders {len(als)} default-namespace ExternalName "
        f"Services, want exactly 1 ({ALIAS}) — C27 consumes C26's alias"
    )
    alias_name = als[0]["metadata"].get("name")
    assert alias_name == entry.get("service"), (
        f"C27 pairing: the chart emits alias {alias_name!r} but "
        f"ingress.subdomains.ssh names {entry.get('service')!r} — the two "
        f"strings are the coupling; a split leaves the public host with no "
        f"backend"
    )
    spec = als[0]["spec"]
    assert spec.get("externalName") == f"{ALIAS}.warpgate-admin.svc.cluster.local", (
        f"C26 dependency: externalName {spec.get('externalName')!r}, want "
        f"{ALIAS}.warpgate-admin.svc.cluster.local"
    )
    ports = spec.get("ports") or []
    assert len(ports) == 1 and ports[0].get("port") == 8888, (
        f"C26 dependency: alias ports {ports!r}, want exactly one on 8888"
    )
    ann = als[0]["metadata"].get("annotations") or {}
    assert ann.get(SERVERSSCHEME) == "https", (
        f"C26 dependency: the alias carries {ann!r} — the public hop fronts "
        f"a TLS-terminating listener, so serversscheme: https must ride the "
        f"ALIAS (Traefik reads service annotations off the Service it "
        f"routes to)"
    )


def test_no_chart_object_for_ssh():
    """'No chart object in scope': the bastion seat keeps zero chart
    Ingress (C26 AC1's law — C27 adds no chart object of its own), and no
    chart values file names an ssh subdomain route (the route lives in the
    two services values files, nowhere else)."""
    ing = [d for d in bastion_docs() if d.get("kind") == "Ingress"]
    assert not ing, (
        f"C27: the bastion seat renders {len(ing)} chart Ingress(es) "
        f"({[i['metadata'].get('name') for i in ing]}) — C27 is values-only; "
        f"a chart-side ssh object is the fix belonging to C26, not here"
    )
    hits = []
    for cv in sorted((REPO_ROOT / "charts").glob("*/values.yaml")):
        for label, doc in _lift_rosters(cv):
            if isinstance(doc, dict) and "ssh" in doc:
                hits.append(f"{cv.relative_to(REPO_ROOT)}:{label}")
    assert not hits, (
        f"C27: a chart values file names an ssh subdomains route ({hits}) — "
        f"the alias is values-only across the two services rosters"
    )


# --- the renders (AC1 + AC2) ---------------------------------------------------------------------


def _ssh_ingresses(docs: list[dict]) -> list[dict]:
    return [d for d in docs if d.get("kind") == "Ingress"
            and any(r.get("host", "").startswith("ssh.")
                    for r in (d.get("spec") or {}).get("rules") or [])]


def test_proxy_local_render_serves_the_front_door():
    """AC1: the proxy-local render carries the whole hub chain for ssh —
    the ExternalName hop to the gpu apex, the hub Ingress on
    ssh.<domain> with the A-Q19 middleware annotation, the external-dns
    publication (label + target annotation), the LAN-bypass route — and
    NO SSO callback Ingress (the entry carries no ssoRedirectPath)."""
    docs = proxy_docs()
    svc = [d for d in docs if d.get("kind") == "Service"
           and (d.get("metadata") or {}).get("name") == "ssh-service"]
    assert len(svc) == 1, (
        f"C27 AC1: {len(svc)} ssh-service ExternalName Service(s) render, "
        f"want 1"
    )
    spec = svc[0]["spec"]
    assert spec.get("type") == "ExternalName", "C27 AC1: ssh-service is not ExternalName"
    assert spec.get("externalName") == f"gpu.{DOMAIN}", (
        f"C27 AC1 target chain: externalName {spec.get('externalName')!r}, "
        f"want gpu.{DOMAIN} (the gpu cluster apex the mesh DNS resolves)"
    )
    ports = spec.get("ports") or []
    assert len(ports) == 1 and ports[0].get("port") == 443, (
        f"C27 AC1: ssh-service ports {ports!r}, want exactly one on 443 "
        f"(the hub fan-out law — one HTTPS tunnel)"
    )
    ings = _ssh_ingresses(docs)
    assert len(ings) == 1, (
        f"C27 AC1: proxy-local renders {len(ings)} ssh Ingress(es), want 1 "
        f"(the hub Ingress; an SSO callback would be a second)"
    )
    ing = ings[0]
    meta, ispec = ing["metadata"], ing["spec"]
    assert meta.get("namespace") == "default", (
        f"C27 AC1: the hub Ingress sits in {meta.get('namespace')!r}, want default"
    )
    rules = ispec.get("rules") or []
    assert [r.get("host") for r in rules] == [HUB_HOST], (
        f"C27 AC1: hub Ingress hosts {[r.get('host') for r in rules]}, want [{HUB_HOST}]"
    )
    ann = meta.get("annotations") or {}
    assert ann.get("traefik.ingress.kubernetes.io/router.middlewares") == MIDDLEWARES, (
        f"C27/A-Q19: middleware annotation {ann.get('traefik.ingress.kubernetes.io/router.middlewares')!r}, "
        f"want {MIDDLEWARES!r}"
    )
    tls = [t.get("secretName") for t in ispec.get("tls") or []]
    assert tls == ["wildcard-cert"], (
        f"C27 AC1: TLS secrets {tls!r}, want ['wildcard-cert'] (the hub edge)"
    )
    backends = [p.get("backend", {}).get("service", {})
                for r in rules for p in r.get("http", {}).get("paths") or []]
    assert backends and all(b.get("name") == "ssh-service" and b.get("port", {}).get("number") == 443
                            for b in backends), (
        f"C27 AC1: backends {backends!r}, want every one ssh-service:443"
    )
    labels = meta.get("labels") or {}
    assert labels.get("external-dns") == "enabled", (
        "C27: the hub Ingress lacks the external-dns label — the deploy-window "
        "CNAME publication is not armed"
    )
    assert ann.get("external-dns.alpha.kubernetes.io/target") == f"proxy-remote.{DOMAIN}", (
        f"C27: external-dns target {ann.get('external-dns.alpha.kubernetes.io/target')!r}, "
        f"want proxy-remote.{DOMAIN}"
    )
    routes = [d for d in docs if d.get("kind") == "IngressRoute"
              and (d.get("metadata") or {}).get("name") == "ssh-local-ingress"]
    assert len(routes) == 1, (
        "C27 AC1: no ssh-local-ingress IngressRoute — LAN clients would ride "
        "the remote-auth chain"
    )
    assert not [d for d in docs if d.get("kind") == "Ingress"
                and (d.get("metadata") or {}).get("name") == "ssh-sso-ingress"], (
        "C27/A-Q19: an ssh-sso-ingress renders — the hub SSO hop must not exist"
    )


def test_gpu_umbrella_renders_exactly_two_ssh_ingresses():
    """AC2: the gpu render yields exactly two ssh-named Ingresses —
    ssh.gpu.<domain> (cluster-wildcard-cert, the mesh hop) and
    ssh.<domain> (wildcard-cert, the public host) — both backend
    gpu-warpgate-admin:8888 — and the warpgate-admin LAN host is UNMOVED
    (the alias adds a route; it does not move the bastion's LAN host)."""
    docs = umbrella_docs()
    ings = _ssh_ingresses(docs)
    by_host = {}
    for d in ings:
        for r in (d.get("spec") or {}).get("rules") or []:
            by_host.setdefault(r.get("host"), []).append(d)
    assert set(by_host) == {CLUSTER_HOST, HUB_HOST}, (
        f"C27 AC2: ssh Ingress hosts {sorted(by_host)}, want "
        f"{sorted([CLUSTER_HOST, HUB_HOST])} — one entry, two hosts"
    )
    for host, secret in ((CLUSTER_HOST, "cluster-wildcard-cert"),
                         (HUB_HOST, "wildcard-cert")):
        group = by_host[host]
        assert len(group) == 1, (
            f"C27 AC2: {len(group)} Ingress(es) for {host}, want 1"
        )
        d = group[0]
        ispec = d["spec"]
        tls = [t.get("secretName") for t in ispec.get("tls") or []]
        assert tls == [secret], (
            f"C27 AC2: {host} TLS secrets {tls!r}, want [{secret!r}]"
        )
        backends = [p.get("backend", {}).get("service", {})
                    for r in ispec.get("rules") or []
                    for p in r.get("http", {}).get("paths") or []]
        assert backends and all(b.get("name") == ALIAS and b.get("port", {}).get("number") == 8888
                                for b in backends), (
            f"C27 AC2: {host} backends {backends!r}, want every one "
            f"{ALIAS}:8888 (the C26 alias)"
        )
    lan = [d for d in docs if d.get("kind") == "Ingress"
           and any(r.get("host") == "warpgate-admin.gpu." + DOMAIN
                   for r in (d.get("spec") or {}).get("rules") or [])]
    assert len(lan) == 1, (
        f"C27 AC4: the umbrella renders {len(lan)} Ingress(es) for the "
        f"bastion LAN host, want exactly 1 — the alias adds a route, it "
        f"does not move the LAN host"
    )


# --- falsifiers (the chunk's Tests list: each reddens its live leg) ------------------------------


def test_falsifier_target_flip_moves_the_hop():
    """The chunk's falsifier: point the hub entry's target at another
    cluster — the ExternalName hop follows, so the target-chain leg
    reddens. Graded against an overlay (works on the pre-dev tree too:
    the leg reads the field, not the entry's existence)."""
    docs = proxy_docs(["--set", "proxy.subdomains.ssh.target=gpu-ai"])
    svc = [d for d in docs if d.get("kind") == "Service"
           and (d.get("metadata") or {}).get("name") == "ssh-service"]
    assert svc and svc[0]["spec"].get("externalName") == f"gpu-ai.{DOMAIN}", (
        "C27 falsifier: flipping target to gpu-ai did NOT move the "
        "ExternalName hop — the target-chain leg is vacuous"
    )


def test_falsifier_sso_key_renders_a_callback_ingress():
    """The chunk's falsifier: add ssoRedirectPath to the hub entry — the
    'no SSO callback Ingress' assertion must redden, which is the point:
    the chain is a decision (A-Q19), not an accident."""
    docs = proxy_docs(["--set", "proxy.subdomains.ssh.ssoRedirectPath=/realms/x/auth"])
    sso = [d for d in docs if d.get("kind") == "Ingress"
           and (d.get("metadata") or {}).get("name") == "ssh-sso-ingress"]
    assert sso, (
        "C27 falsifier: adding ssoRedirectPath rendered no ssh-sso-ingress — "
        "the no-SSO leg is vacuous"
    )


def test_falsifier_service_name_removal_stops_the_public_host():
    """The chunk's falsifier: remove serviceName from the gpu entry — the
    public host ssh.<domain> stops rendering (the clusterBase mesh hop
    stays), so the host-string leg reddens."""
    # serviceName: null is load-bearing: helm's set/set-json MERGES keys on
    # a map path, so an overlay that simply omits serviceName keeps the
    # values file's — the falsifier would grade the unmodified entry.
    docs = umbrella_docs(["--set-json",
                          f'ingress.subdomains.ssh={{"clusterBase": true, "serviceName": null, "service": "{ALIAS}", "port": 8888}}'])
    assert not _ssh_ingresses(docs) or all(
        not any(r.get("host") == HUB_HOST
                for r in (d.get("spec") or {}).get("rules") or [])
        for d in _ssh_ingresses(docs)
    ), (
        f"C27 falsifier: with serviceName removed the public host {HUB_HOST} "
        f"still renders — the host-string leg is vacuous"
    )