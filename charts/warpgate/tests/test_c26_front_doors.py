# C26 — every Warpgate HTTP front door on the generic-config route (the
# A-Q20 owner override), and the certificate roster re-graded.
#
# Contract graded here (chunks/C26.md AC1-AC6, AC8), the numbers asserted
# as ONE set: 0 chart Ingresses, 4 default-namespace ExternalName aliases
# (gpu-ntfy from C23 — graded in charts/ntfy/tests — plus
# gpu-warpgate-approvals, gpu-warpgate-admin, gpu-warpgate-dev here),
# 2 Certificates + 2 solver legs (the bastions' tls_cert_secret mounts
# stay; no Ingress reads them), 5 namespace-local bitwarden-login stores.
#
# The load-bearing leg is AC3's serversscheme arm: Traefik reads service
# annotations off the Service it routes to, and the generic backend is the
# ALIAS, not the pod's Service — the two bastion aliases must carry
# traefik.ingress.kubernetes.io/service.serversscheme: https or the failure
# is a browser-side break no render catches. Its falsifier runs in-test
# (strip the annotation from a copy; the grader must reject).
#
# Hosts do not move: the generic keys warpgate-admin/warpgate-dev with
# clusterBase: true reproduce <namespace>.<clusterName>.<domain> word for
# word, and neither entry gets a serviceName: (publication is C27's single
# act — the umbrella leg reddens a second Ingress).
#
# Red posture: DESIGNED RED until C26 dev lands — today the chart owns
# three Ingress templates, the scaffold roster issues four Certificate
# pairs, and no alias Service exists at the three warpgate seats. The
# AC8 no-rename arm is GREEN AT BASE by design (it pins the leg-key set
# the move must not touch).
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import copy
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
GPU_CV = REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"

DOMAIN = "spencerslab.com"
SERVERSSCHEME = "traefik.ingress.kubernetes.io/service.serversscheme"

# The four moved front doors: host -> (release-named alias, namespace,
# pod Service HTTP port). ntfy's alias is C23's (its suite grades the
# alias shape and its base-url); the three warpgate seats are graded here.
DOORS = {
    "approvals": ("approvals.gpu.spencerslab.com", "gpu-warpgate-approvals",
                  "warpgate-approvals", 8080),
    "warpgate-admin": ("warpgate-admin.gpu.spencerslab.com",
                       "gpu-warpgate-admin", "warpgate-admin", 8888),
    "warpgate-dev": ("warpgate-dev.gpu.spencerslab.com", "gpu-warpgate-dev",
                     "warpgate-dev", 8888),
}
NTFY_DOOR = ("ntfy.gpu.spencerslab.com", "gpu-ntfy", "ntfy", 8080)
# The bastions terminate TLS at the pod (tls_cert_secret mount); the two
# HTTP pods speak plain HTTP, so their aliases carry NO serversscheme.
BASTION_SEATS = ("warpgate-admin", "warpgate-dev")


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


_ok, _reason = helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)


def _deps_ok() -> tuple[bool, str]:
    if not list(CHART_DIR.glob("charts/*.tgz")):
        return False, "warpgate subcharts missing (run: helm dependency update charts/warpgate)"
    if not list((REPO_ROOT / "charts" / "ntfy").glob("charts/*.tgz")):
        return False, "ntfy subchart missing (run: helm dependency update charts/ntfy)"
    if not list((REPO_ROOT / "charts" / "openbao").glob("charts/*.tgz")):
        return False, "openbao subchart missing (run: helm dependency update charts/openbao)"
    return True, ""


_deps_ok, _deps_reason = _deps_ok()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)


def render_seat(seat: str, overlay: dict | None = None) -> list[dict]:
    """The seat at its DEPLOY release (gpu-<seat> — the release the generic
    entry's `service:` string names), with the appset-built element."""
    assert (CHART_DIR / "Chart.yaml").is_file(), "charts/warpgate/Chart.yaml absent"
    element = ci.deep_merge(ci.seat_element(seat), overlay or {})
    ns = {"warpgate-ns": "default", "warpgate-approvals": "warpgate-approvals",
          "warpgate-admin": "warpgate-admin", "warpgate-dev": "warpgate-dev"}[seat]
    cmd = ["helm", "template", f"gpu-{seat}", str(CHART_DIR),
           "--set", f"appName={seat}", "--set", f"namespace={ns}",
           "--set", f"domain={DOMAIN}", "--set", "clusterName=gpu",
           "--set", "serviceName=gpu"]
    with tempfile.TemporaryDirectory(prefix="c26-test-") as tmp:
        ov = Path(tmp) / "overlay.yaml"
        ov.write_text(yaml.safe_dump(element))
        cmd += ["-f", str(ov)]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
        if out.returncode != 0:
            raise AssertionError(
                f"helm template gpu-{seat} failed (rc={out.returncode}):\n{out.stderr[-3000:]}"
            )
        return [d for d in yaml.safe_load_all(out.stdout) if d]


@functools.lru_cache(maxsize=None)
def _canonical(seat: str) -> tuple:
    return tuple(json.dumps(d, sort_keys=True, default=str)
                 for d in render_seat(seat))


def canonical_docs(seat: str) -> list[dict]:
    return [json.loads(s) for s in _canonical(seat)]


def find(docs: list[dict], kind: str, namespace: str | None = None,
         name: str | None = None) -> list[dict]:
    out = [d for d in docs if d.get("kind") == kind]
    if namespace is not None:
        out = [d for d in out if (d.get("metadata") or {}).get("namespace") == namespace]
    if name is not None:
        out = [d for d in out if (d.get("metadata") or {}).get("name") == name]
    return out


def aliases(docs: list[dict]) -> list[dict]:
    return [d for d in find(docs, "Service", "default")
            if (d.get("spec") or {}).get("type") == "ExternalName"]


def render_umbrella() -> list[dict]:
    # The gpu service umbrella as the appset deploys it (the ntfy suite's
    # _umbrella_render construction — sentinel roots resolved by --set).
    cmd = ["helm", "template", "gpu", str(REPO_ROOT / "services" / "gpu" / "prod"),
           "-f", str(GPU_CV), "--set", f"domain={DOMAIN}", "--set", "clusterName=gpu"]
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    assert out.returncode == 0, (
        f"helm template gpu services/gpu/prod failed (rc={out.returncode}):\n"
        f"{out.stderr[-3000:]}"
    )
    return [d for d in yaml.safe_load_all(out.stdout) if d]


@functools.lru_cache(maxsize=None)
def _umbrella_cached() -> tuple:
    return tuple(json.dumps(d, sort_keys=True, default=str) for d in render_umbrella())


def umbrella_docs() -> list[dict]:
    return [json.loads(s) for s in _umbrella_cached()]


# --- AC1: zero chart-owned Ingress at every warpgate seat ------------------------------


@_requires_helm
@_requires_deps
def test_zero_chart_ingress_at_every_seat():
    """AC1: the merged chart renders zero kind: Ingress objects at every
    seat — the three HTTP doors' seats here, the scaffold seat (its roster
    no longer issues a Certificate an Ingress would read), plus the proxy
    seats (C16 AC4 leg) and charts/ntfy (C23 AC2 leg), which carry the
    same law already."""
    for seat in ("warpgate-approvals", "warpgate-admin", "warpgate-dev", "warpgate-ns"):
        ing = find(canonical_docs(seat), "Ingress")
        assert not ing, (
            f"C26 AC1: the {seat} seat renders {len(ing)} chart Ingress(es) "
            f"({[i['metadata'].get('name') for i in ing]}) — the front doors "
            f"moved onto the generic route; re-adding a chart Ingress is "
            f"the falsifier this arm reddens"
        )


# --- AC3: the alias Services ------------------------------------------------------------


def _alias_errors(docs: list[dict], seat: str) -> list[str]:
    """The AC3 grading predicate, factored out so the falsifier can run it
    against a mutated copy: a vacuous arm (one that never reads the
    annotation) would pass both the live render and the falsifier, which is
    exactly the browser-side break class this leg exists to catch."""
    errs = []
    host, alias, ns, port = DOORS[seat]
    got = aliases(docs)
    if len(got) != 1:
        errs.append(f"ALIAS: the {seat} seat renders {len(got)} ExternalName "
                    f"Services in default, want exactly 1")
        return errs
    a = got[0]
    meta, spec = a["metadata"], a["spec"]
    if meta.get("name") != alias:
        errs.append(f"ALIAS-NAME: alias is {meta.get('name')!r}, want {alias!r} "
                    f"(the release name the generic entry's service: names)")
    want_ext = f"{alias}.{ns}.svc.cluster.local"
    if spec.get("externalName") != want_ext:
        errs.append(f"EXTERNAL-NAME: {spec.get('externalName')!r}, want {want_ext!r}")
    ports = spec.get("ports") or []
    if len(ports) != 1 or ports[0].get("port") != port:
        errs.append(f"PORT: alias ports {ports!r}, want exactly one on {port} "
                    f"(the pod Service's HTTP port)")
    ann = meta.get("annotations") or {}
    if seat in BASTION_SEATS and ann.get(SERVERSSCHEME) != "https":
        errs.append(f"SERVERSSCHEME: the bastion alias carries {ann!r} — "
                    f"Traefik reads service annotations off the Service it "
                    f"routes to, so the ALIAS must carry "
                    f"{SERVERSSCHEME}: https or the backend hop goes "
                    f"cleartext against a TLS listener (browser-side break, "
                    f"no render catches it)")
    if seat not in BASTION_SEATS and SERVERSSCHEME in ann:
        errs.append(f"SERVERSSCHEME: the HTTP pod's alias carries "
                    f"{SERVERSSCHEME} — this pod speaks plain HTTP")
    # AC3's collision arm, scoped to what the seat renders into default.
    others = [d for d in docs
              if (d.get("metadata") or {}).get("namespace") == "default"
              and (d.get("metadata") or {}).get("name") != alias]
    if others:
        errs.append(f"ALIAS-COLLISION: {len(others)} other object(s) render "
                    f"into default beside the alias — the alias name must "
                    f"not collide: "
                    f"{[(o.get('kind'), o['metadata'].get('name')) for o in others]}")
    return errs


@_requires_helm
@_requires_deps
@pytest.mark.parametrize("seat", BASTION_SEATS)
def test_bastion_alias_carries_serversscheme(seat):
    """AC3 + the chunk's falsifier: each bastion alias carries the
    serversscheme annotation, and stripping it from a copy reddens the
    same predicate — the arm is proven non-vacuous in the same run."""
    docs = canonical_docs(seat)
    errs = _alias_errors(docs, seat)
    assert not errs, f"C26 AC3 ({seat}): " + "; ".join(errs)
    mutated = copy.deepcopy(docs)
    for a in aliases(mutated):
        # pop on the live annotations dict when present; a missing key is
        # already the stripped state, so a throwaway dict is correct there.
        (a.setdefault("metadata", {}).get("annotations") or {}).pop(SERVERSSCHEME, None)
    assert _alias_errors(mutated, seat), (
        f"C26 AC3 ({seat}) falsifier: dropping {SERVERSSCHEME} from the "
        f"alias copy did NOT redden the grader — the leg is vacuous"
    )


@_requires_helm
@_requires_deps
def test_approvals_alias_is_plain_http():
    """AC3: the approvals alias exists with the same shape law as the
    bastions' (release name, namespace target, pod port) but carries NO
    serversscheme — the approval pod speaks plain HTTP (C26 task A)."""
    errs = _alias_errors(canonical_docs("warpgate-approvals"), "approvals")
    assert not errs, "C26 AC3 (approvals): " + "; ".join(errs)


@_requires_helm
@_requires_deps
@pytest.mark.parametrize("seat", BASTION_SEATS)
def test_pod_service_keeps_its_copy(seat):
    """The chunk keeps the annotation on the pod's ClusterIP Service too
    (harmless, and it keeps a namespace-local router correct if anyone
    ever adds one) — the alias carrying it is the LEG, not the only copy."""
    host, alias, ns, port = DOORS[seat]
    # The pod Service carries no namespace field at chart-render time (the
    # appset injects it at deploy); the alias — post-C26 — carries
    # namespace: default. Select the pod's by exclusion.
    pod = [d for d in find(canonical_docs(seat), "Service", name=alias)
           if (d.get("metadata") or {}).get("namespace") != "default"]
    assert pod, f"C26: the {seat} seat renders no pod Service {alias!r} outside default"
    ann = pod[0]["metadata"].get("annotations") or {}
    assert ann.get(SERVERSSCHEME) == "https", (
        f"C26: the {seat} pod Service lost its serversscheme copy — the "
        f"alias is the leg, the pod copy stays for a hypothetical "
        f"namespace-local router"
    )


# --- AC2: the generic entries and the umbrella render -----------------------------------


def _subdomain_entries() -> dict:
    gv = yaml.safe_load(GPU_VALS.read_text()) or {}
    subs = (gv.get("ingress") or {}).get("subdomains") or {}
    assert isinstance(subs, dict), "services/gpu/prod/values.yaml carries no ingress.subdomains"
    return subs


@pytest.mark.parametrize("seat", ["approvals", "warpgate-admin", "warpgate-dev"])
def test_generic_entry_shape(seat):
    """AC2 + AC8's publication law: one generic entry per moved host,
    clusterBase so the host string does not move, service naming the alias
    the chart emits, the pod's HTTP port, and NO serviceName — these stay
    LAN/mesh hosts; C27's ssh is the only public name this ticket grows."""
    host, alias, ns, port = DOORS[seat]
    entry = _subdomain_entries().get(seat)
    assert isinstance(entry, dict), (
        f"C26 AC2: no ingress.subdomains.{seat} entry — the front door has "
        f"not moved onto the generic route"
    )
    assert entry.get("clusterBase") is True, (
        f"C26 AC2: entry clusterBase {entry.get('clusterBase')!r}, want true "
        f"(host {host} is the <namespace>.<clusterName>.<domain> form)"
    )
    assert entry.get("service") == alias, (
        f"C26 AC2/AC3: entry service {entry.get('service')!r} != the alias "
        f"the chart emits {alias!r} — the two strings are the coupling"
    )
    assert entry.get("port") == port, (
        f"C26 AC2: entry port {entry.get('port')!r}, want {port} (the pod "
        f"Service's HTTP port)"
    )
    assert not entry.get("serviceName"), (
        f"C26 AC2: entry carries serviceName {entry.get('serviceName')!r} — "
        f"publication is C27's single act (the ssh entry alone)"
    )


@pytest.mark.parametrize("seat", ["approvals", "warpgate-admin", "warpgate-dev"])
def test_umbrella_renders_exactly_one_ingress_per_moved_host(seat):
    """AC2: the umbrella render carries exactly one default-namespace
    Ingress per moved host — host word-for-word, TLS from
    cluster-wildcard-cert, backend the alias — and no second Ingress
    (a serviceName word would render one; that is C27's job, not this
    chunk's)."""
    host, alias, ns, port = DOORS[seat]
    ingresses = [d for d in umbrella_docs() if d.get("kind") == "Ingress"]
    seat_docs = [d for d in ingresses
                 if any(r.get("host") == host for r in (d.get("spec") or {}).get("rules") or [])]
    assert len(seat_docs) == 1, (
        f"C26 AC2: the umbrella renders {len(seat_docs)} Ingress(es) for "
        f"{host}, want exactly 1 — a second is the serviceName class the "
        f"entry must not carry"
    )
    d = seat_docs[0]
    meta, spec = d["metadata"], d["spec"]
    assert meta.get("namespace") == "default", (
        f"C26 AC2: the host's Ingress sits in {meta.get('namespace')!r}, "
        f"want default (the generic route renders there)"
    )
    tls = [t.get("secretName") for t in spec.get("tls") or []]
    assert tls == ["cluster-wildcard-cert"], (
        f"C26 AC2: TLS secrets {tls!r}, want ['cluster-wildcard-cert'] — "
        f"default's wildcard cert terminates the edge"
    )
    backends = [p.get("backend", {}).get("service", {})
                for r in spec.get("rules") or [] for p in r.get("http", {}).get("paths") or []]
    assert backends and all(b.get("name") == alias and b.get("port", {}).get("number") == port
                            for b in backends), (
        f"C26 AC2/AC3: backends {backends!r}, want every one {alias}:{port} "
        f"(the alias the chart emits)"
    )


def test_umbrella_renders_the_ntfy_host_unchanged():
    """AC2's host-word-for-word law across all four doors, ntfy included:
    the C23 entry still renders its host off the same generic template
    (the string must not move with the C26 additions beside it)."""
    host = NTFY_DOOR[0]
    seat_docs = [d for d in umbrella_docs() if d.get("kind") == "Ingress"
                 and any(r.get("host") == host
                         for r in (d.get("spec") or {}).get("rules") or [])]
    assert len(seat_docs) == 1, (
        f"C26 AC2: the umbrella renders {len(seat_docs)} Ingress(es) for "
        f"{host}, want exactly 1"
    )


# --- AC4: the certificate roster re-graded -------------------------------------------------


@_requires_helm
@_requires_deps
def test_certificate_roster_is_two_bastion_pairs():
    """AC4: the scaffold seat issues exactly two Certificates —
    warpgate-admin-tls and warpgate-dev-tls, dnsNames unchanged — because
    the bastion PROCESS mounts the pair (warpgate.tls_cert_secret);
    ntfy-tls and warpgate-approvals-tls retire because nothing reads them.
    Removing a bastion Certificate from the roster reddens this arm (the
    count), which is the chunk's falsifier."""
    docs = canonical_docs("warpgate-ns")
    certs = find(docs, "Certificate")
    assert len(certs) == 2, (
        f"C26 AC4: the scaffold roster issues {len(certs)} Certificate(s) "
        f"({sorted(c['metadata'].get('name') for c in certs)}), want exactly "
        f"2 — the two bastions"
    )
    want = {"warpgate-admin": ("warpgate-admin", "warpgate-admin-tls",
                               "warpgate-admin.gpu.spencerslab.com"),
            "warpgate-dev": ("warpgate-dev", "warpgate-dev-tls",
                             "warpgate-dev.gpu.spencerslab.com")}
    got = {c["metadata"].get("name"): c for c in certs}
    assert set(got) == set(want), (
        f"C26 AC4: Certificate names {sorted(got)}, want {sorted(want)}"
    )
    for name, (exp_name, exp_secret, exp_dns) in want.items():
        c = got[name]
        assert c["metadata"].get("namespace") == name
        assert c["spec"].get("secretName") == exp_secret, (
            f"C26 AC4: {name} secretName {c['spec'].get('secretName')!r}, "
            f"want {exp_secret!r} (unchanged — the pod mounts it)"
        )
        assert c["spec"].get("dnsNames") == [exp_dns], (
            f"C26 AC4: {name} dnsNames {c['spec'].get('dnsNames')!r}, want "
            f"[{exp_dns!r}] (unchanged)"
        )
        issuer = c["spec"].get("issuerRef") or {}
        assert (issuer.get("name"), issuer.get("kind")) == ("letsencrypt-prod", "ClusterIssuer")
    retired = find(docs, "Certificate", "ntfy") + find(docs, "Certificate", "warpgate-approvals")
    assert not retired, (
        f"C26 AC4: {len(retired)} Certificate(s) still render for the "
        f"retired ntfy/approvals doors — nothing reads them after the move"
    )


@_requires_helm
@_requires_deps
def test_solver_legs_shrink_with_the_roster():
    """AC4: two solver ExternalSecrets — exactly where C22 put the leg
    (the reused login item, bitwarden-login/SecretStore, property
    password), in the two bastion namespaces only. The sentinel↔custom-
    values pairing does not move (the sweep's named pair stays; the
    roster shrinks around it)."""
    docs = canonical_docs("warpgate-ns")
    ess = [e for e in find(docs, "ExternalSecret")
           if e["metadata"].get("name") == "cert-manager-solver-token"]
    assert len(ess) == 2, (
        f"C26 AC4: {len(ess)} solver ExternalSecrets render, want 2 (the "
        f"two bastion namespaces — ntfy/approvals have no Certificate to "
        f"solve for)"
    )
    for e in ess:
        ns = e["metadata"].get("namespace")
        assert ns in ("warpgate-admin", "warpgate-dev"), (
            f"C26 AC4: solver ES in unexpected namespace {ns!r}"
        )
        spec = e["spec"]
        assert {"name": spec.get("secretStoreRef", {}).get("name"),
                "kind": spec.get("secretStoreRef", {}).get("kind")} == {
                    "name": "bitwarden-login", "kind": "SecretStore"}
        for d in spec.get("data") or []:
            assert (d.get("remoteRef") or {}).get("property") == "password"


@_requires_helm
@_requires_deps
def test_five_namespace_local_stores():
    """AC4's launch constraint: 5 namespace-local bitwarden-login stores —
    4 from the scaffold roster (the stores stand even where the
    Certificate retires) + 1 from charts/openbao."""
    stores = find(canonical_docs("warpgate-ns"), "SecretStore")
    assert len(stores) == 4, (
        f"C26 AC4: the scaffold roster renders {len(stores)} stores, want 4 "
        f"(one per namespace — the store set is untouched by the roster "
        f"shrink)"
    )
    assert {s["metadata"].get("namespace") for s in stores} == {
        "warpgate-admin", "warpgate-dev", "ntfy", "warpgate-approvals"}
    out = subprocess.run(
        ["helm", "template", "openbao", str(REPO_ROOT / "charts" / "openbao"),
         "--set", f"domain={DOMAIN}", "--set", "clusterName=gpu",
         "--set", "namespace=openbao"],
        capture_output=True, text=True, timeout=600)
    assert out.returncode == 0, out.stderr[-2000:]
    ob = [d for d in yaml.safe_load_all(out.stdout)
          if d and d.get("kind") == "SecretStore"
          and (d.get("metadata") or {}).get("name") == "bitwarden-login"]
    assert len(ob) == 1 and ob[0]["metadata"].get("namespace") == "openbao", (
        f"C26 AC4: charts/openbao renders {len(ob)} bitwarden-login store(s), "
        f"want 1 in openbao — the ticket's five-store total"
    )


@_requires_helm
@_requires_deps
def test_guard_still_fails_on_a_wrong_tls_word():
    """AC4: guard-warpgate.yaml's tls_cert_secret check still fails the
    render when the bastion's word is wrong — the guard is the contract
    (C09 AC) and survives the move that takes the Ingress away."""
    for seat, bad in (("warpgate-admin", "warpgate-dev-tls"),
                      ("warpgate-dev", "warpgate-admin-tls")):
        try:
            render_seat(seat, {"warpgate": {"tls_cert_secret": bad}})
        except AssertionError:
            continue  # the guard fired: the render failed, as AC demands
        pytest.fail(
            f"C26 AC4: the {seat} seat RENDERED with tls_cert_secret "
            f"{bad!r} — the guard is not armed"
        )


# --- AC6: the host word is the same string everywhere it is read -------------------------


@_requires_helm
@_requires_deps
def test_host_word_agreement():
    """AC6: APPROVALS_BASE_URL, the bastion configs' externalHost and the
    rendered Ingress hosts all name the same strings (the ntfy base-url
    leg lives in charts/ntfy/tests; the C09 externalHost guard is the
    drift leg — falsified below)."""
    umb = umbrella_docs()

    def host_of(expected_alias: str, expected_host: str) -> str:
        # C27's ssh Ingresses share the bastion aliases' backend, so the
        # backend name alone is ambiguous — the match must name the host
        # word under test too.
        docs = [d for d in umb if d.get("kind") == "Ingress"
                and (d.get("metadata") or {}).get("namespace") == "default"]
        for d in docs:
            for r in (d.get("spec") or {}).get("rules") or []:
                for p in r.get("http", {}).get("paths") or []:
                    if (p.get("backend", {}).get("service", {}).get("name") == expected_alias
                            and r.get("host") == expected_host):
                        return r.get("host")
        raise AssertionError(
            f"no umbrella Ingress routes to {expected_alias!r} at host "
            f"{expected_host!r}")

    # The approvals word: the env the pod stamps into Approve/Deny URLs.
    approvals_docs = canonical_docs("warpgate-approvals")
    dep = find(approvals_docs, "Deployment")[0]
    ctr = dep["spec"]["template"]["spec"]["containers"][0]
    base_url = next(e.get("value") for e in ctr.get("env") or []
                    if e.get("name") == "APPROVALS_BASE_URL")
    assert base_url == f"https://{host_of(DOORS['approvals'][1], DOORS['approvals'][0])}", (
        f"C26 AC6: APPROVALS_BASE_URL {base_url!r} does not name the "
        f"rendered Ingress host for the approvals alias"
    )
    # The bastion words: the seat's externalHost is the host the generic
    # entry renders (the guard cross-checks the same expression).
    for seat in BASTION_SEATS:
        ext = (ci.seat_element(seat).get("warpgate", {}).get("configInputs") or {}).get("externalHost")
        assert ext == host_of(DOORS[seat][1], DOORS[seat][0]), (
            f"C26 AC6: {seat} externalHost {ext!r} != the rendered Ingress "
            f"host {DOORS[seat][0]!r} — the SSO return URL would "
            f"leave the bastion"
        )


@_requires_helm
@_requires_deps
def test_guard_still_fails_on_a_wrong_external_host():
    """AC6's drift leg: the C09 externalHost guard fails the render on a
    wrong word — it grades the same host construction the generic entry
    now renders, so it keeps catching drift after the Ingress moved."""
    try:
        render_seat("warpgate-admin",
                    {"warpgate": {"configInputs": {"externalHost": "wrong.gpu.spencerslab.com"}}})
    except AssertionError:
        return  # the guard fired: the render failed, as AC demands
    pytest.fail("C26 AC6: the warpgate-admin seat RENDERED with a wrong "
                "externalHost — the C09 guard is not armed")


# --- AC8: no leg renames, no new mint (green at base — the move must not touch) -----------

PINNED_CV_LEGS = {
    "warpgate-ns": ["cert-manager-solver-token"],
    # The two approvals host-token legs were dropped with the per-host tokens
    # (owner ruling 2026-12-20); the pin keeps the surviving ntfy leg — a
    # rename or a new mint of it still reddens this arm.
    "warpgate-approvals": ["ntfy-publish-token"],
    # Owner ruling 2026-12-20: every instance-scoped leg key moved to the
    # vault-item convention <path>-warpgate-<suffix>. The pin tracks the new
    # keys — the arm's teeth (redden on the NEXT unruled rename) are kept.
    "warpgate-admin": ["admin-warpgate-api-token", "admin-warpgate-db",
                       "admin-warpgate-encryption-key", "admin-warpgate-mcp-key",
                       "admin-warpgate-password", "admin-warpgate-sso-client-id",
                       "admin-warpgate-sso-client-secret"],
    "warpgate-dev": ["dev-warpgate-api-token", "dev-warpgate-db",
                     "dev-warpgate-encryption-key", "dev-warpgate-mcp-key",
                     "dev-warpgate-password", "dev-warpgate-sso-client-id",
                     "dev-warpgate-sso-client-secret"],
}


def test_no_leg_key_renames_or_new_mint():
    """AC8: C26 renames no leg key, mints nothing and changes no
    custom-values — the two C22 legs and the five stores are where
    C22/C25 left them. The pinned key set is the pin; a rename or a new
    leg reddens here (green at base by design)."""
    cv = yaml.safe_load(GPU_CV.read_text()) or {}
    for seat, keys in PINNED_CV_LEGS.items():
        got = sorted((cv.get(seat) or {}).get("bitwardenIds") or {})
        assert got == sorted(keys), (
            f"C26 AC8: custom-values {seat} leg keys {got} != pinned {sorted(keys)}"
        )
    gv = yaml.safe_load(GPU_VALS.read_text()) or {}
    chart_sentinels = yaml.safe_load((CHART_DIR / "values.yaml").read_text()) or {}

    def walk(node, out):
        if isinstance(node, dict):
            for v in node.values():
                walk(v, out)
        elif isinstance(node, list):
            for v in node:
                walk(v, out)
        elif isinstance(node, str) and node == "OVERRIDE_VIA_CUSTOM_VALUES":
            out.append(1)

    hits = []
    walk(chart_sentinels, hits)
    assert not hits, (
        f"C26 AC8: charts/warpgate/values.yaml carries {len(hits)} "
        f"OVERRIDE_VIA_CUSTOM_VALUES sentinel(s) — the move adds no leg"
    )