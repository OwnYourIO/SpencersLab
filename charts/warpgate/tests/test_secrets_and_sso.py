# C09 — secrets and SSO: credential sweep, ConfigMap scan, listener toggles,
# URL composition, SSO shape (chunks/C09.md AC2, AC5, AC6, AC7, AC9).
#
# Red posture: DESIGNED RED until C09 dev lands. See warpgate_testlib.py.
#
# AC7's literal plant (`p@ss:w/rd` renders as `p%40ss%3Aw%2Frd`) needs a
# values hook for the DB password that the chunk does not pin, so this suite
# grades the template's encoding FILTER CHAIN (urlquery + replace "+" "%20")
# plus sslmode=require and the host pattern; the literal-input plant is a
# review-run leg until dev records the hook name in the Review notes.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import json
import re

import pytest

import warpgate_testlib as W

_ok, _reason = W.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = W.deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)


# --- AC2: no WARPGATE_ADMIN_TOKEN; credentials ride envFromSecret refs ------------


@_requires_helm
@_requires_deps
def test_no_admin_token_and_credential_refs():
    for name in ("warpgate-admin", "warpgate-dev"):
        docs = W.docs_for(name)
        assert "WARPGATE_ADMIN_TOKEN" not in W.blob(docs), (
            f"C09 AC2: the {name} render contains WARPGATE_ADMIN_TOKEN — inert on "
            "the official chart (RESEARCH Ask 1), it must not appear anywhere"
        )
        # The four credentials arrive through secret refs, never as literals:
        # the Deployment's setup env references the secret by name.
        dep = W.one(docs, "Deployment", "C09 AC2")
        pod = dep["spec"]["template"]["spec"]
        ctr = pod["containers"][0]
        setup_env = json.dumps(ctr.get("env") or []) + json.dumps(ctr.get("envFrom") or [])
        for init in (pod.get("initContainers") or []):
            setup_env += json.dumps(init.get("env") or []) + json.dumps(init.get("envFrom") or [])
        assert "WARPGATE_SECRET" in setup_env or "warpgate-secret" in setup_env, (
            f"C09 AC2: the {name} workload does not reference warpgate-secret via env/envFrom"
        )
        for secret_name in ("WARPGATE_ADMIN_PASSWORD", "WARPGATE_ENCRYPTION_KEY",
                            "WARPGATE_DB_URL", "WARPGATE_API_TOKEN"):
            assert secret_name in setup_env, (
                f"C09 AC2: {secret_name} does not ride a secret ref in the {name} render"
            )


# --- AC5: the rendered config ConfigMap carries no credential ----------------------


@_requires_helm
@_requires_deps
def test_configmap_no_credentials():
    for name in ("warpgate-admin", "warpgate-dev"):
        docs = W.docs_for(name)
        cms = W.find(docs, "ConfigMap")
        assert cms, f"C09 AC5: the {name} render carries no ConfigMap"
        for cm in cms:
            data_blob = json.dumps(cm.get("data") or {})
            # No URL with userinfo anywhere in the config data.
            assert not re.search(r"://[^\s\"']*:[^\s\"'@]*@", data_blob), (
                f"C09 AC5: the {name} ConfigMap {cm['metadata']['name']} carries a "
                "credential-bearing URL"
            )
            # The DB URL is a $VAR reference, not a composed secret.
            if "WARPGATE_DB_URL" in data_blob:
                assert "$WARPGATE_DB_URL" in data_blob or "$(WARPGATE_DB_URL)" in data_blob, (
                    f"C09 AC5: the {name} ConfigMap names WARPGATE_DB_URL without a $VAR form"
                )
            # The SSO client secret, when present in the config, is a $VAR
            # named in config_env_var_replace — never a value.
            sso_blob = json.dumps([s for s in _walk_sso(cm.get("data") or {})])
            if "client_secret" in sso_blob:
                assert re.search(r"client_secret\"?\s*[:=]\s*\"?\$[A-Z_]+", sso_blob), (
                    f"C09 AC5: the {name} ConfigMap carries a literal client_secret"
                )


def _walk_sso(data: dict):
    for key, val in data.items():
        if isinstance(val, str) and "sso_providers" in val:
            try:
                parsed = json.loads(val)
            except ValueError:
                import yaml
                parsed = yaml.safe_load(val)
            yield parsed
        elif isinstance(val, dict):
            yield from _walk_sso(val)


# --- AC6: all five non-SSH/HTTP listeners disabled ----------------------------------


@_requires_helm
@_requires_deps
def test_listener_toggles_off():
    for name in ("warpgate-admin", "warpgate-dev"):
        docs = W.docs_for(name)
        flat = W.blob(docs)
        for listener in ("mysql", "pgsql", "kubernetes", "rdp", "vnc"):
            assert not re.search(rf"{listener}[\"']?\s*[:=]\s*[\"']?1\b", flat), (
                f"C09 AC6/AC9: the {name} render enables the {listener} listener — "
                "all five non-SSH/HTTP listeners stay off (the #3071 mitigation)"
            )


# --- AC7: fsGroup, PVC, no PDB, URL composition -------------------------------------


@_requires_helm
@_requires_deps
def test_url_composition_and_pod_shape():
    for name in ("warpgate-admin", "warpgate-dev"):
        docs = W.docs_for(name)
        dep = W.one(docs, "Deployment", "C09 AC7")
        psc = dep["spec"]["template"]["spec"].get("securityContext") or {}
        assert psc.get("fsGroup") == 1000, (
            f"C09 AC7: the {name} podSecurityContext.fsGroup is {psc.get('fsGroup')!r}, want 1000"
        )
        assert not W.find(docs, "PodDisruptionBudget"), (
            f"C09 AC7: the {name} render carries a PodDisruptionBudget"
        )
        # data.pvc.enabled true: the workload mounts a data volume.
        pod = dep["spec"]["template"]["spec"]
        vols = json.dumps(pod.get("volumes") or [])
        assert "pvc" in vols.lower() or "persistentVolumeClaim" in vols, (
            f"C09 AC7: the {name} workload mounts no PVC volume (data.pvc.enabled)"
        )
        # The ES template composes the DB URL with the percent-encoding chain.
        # The chain is graded on the RAW template string: json.dumps escapes
        # the filter's inner quotes, so the literal `replace "+" "%20"` can
        # never appear in a serialized blob.
        def _template_strings(node):
            if isinstance(node, str):
                yield node
            elif isinstance(node, dict):
                for v in node.values():
                    yield from _template_strings(v)
            elif isinstance(node, list):
                for v in node:
                    yield from _template_strings(v)

        ess = W.find(docs, "ExternalSecret")
        assert ess, f"C09 AC7: the {name} render carries no ExternalSecret"
        # The composition rides spec.target.template.data.databaseUrl — the
        # KEY names it, the VALUE string carries the URL + filter chain.
        composed = [s for e in ess for s in _template_strings(e)
                    if "postgresql://" in s]
        assert composed, (
            f"C09 AC7: no ExternalSecret template composes databaseUrl in the {name} render"
        )
        for s in composed:
            assert "sslmode=require" in s, "C09 AC7: the composed URL lacks sslmode=require"
            assert "urlquery" in s and 'replace "+" "%20"' in s, (
                "C09 AC7: the composed URL lacks the percent-encoding filter chain "
                '(urlquery + replace "+" "%20")'
            )
            assert "warpgate-db-rw" in s and ":5432/warpgate" in s, (
                "C09 AC7: the composed URL lacks the warpgate-db-rw host/db pattern"
            )


# --- AC9: the SSO shape, both ways ----------------------------------------------------


@_requires_helm
@_requires_deps
def test_sso_shape():
    providers_seen = {}
    for name in ("warpgate-admin", "warpgate-dev"):
        docs = W.docs_for(name)
        sso_docs = list(_walk_sso_docs(docs))
        assert sso_docs, (
            f"C09 AC9: the {name} render carries no sso_providers config — "
            "owner answer 11 requires one provider per instance"
        )
        blob = json.dumps(sso_docs)
        assert '"match_by": "subject"' in blob or "match_by: subject" in blob, (
            f"C09 AC9: the {name} SSO block lacks match_by: subject"
        )
        assert re.search(r"auto_create_users[\"']?\s*[:=]\s*[\"']?false", blob), (
            f"C09 AC9: the {name} SSO block lacks auto_create_users: false"
        )
        assert "realms/SpencersLab" in blob, (
            f"C09 AC9: the {name} issuer_url does not name the realm SpencersLab"
        )
        assert name in blob, (
            f"C09 AC9: the {name} SSO block does not carry the instance identity "
            "(its own external_host)"
        )
        providers_seen[name] = blob
    assert providers_seen["warpgate-admin"] != providers_seen["warpgate-dev"], (
        "C09 AC9: the two instances share one SSO provider block"
    )


def _walk_sso_docs(docs):
    for d in docs:
        if d.get("kind") != "ConfigMap":
            continue
        for key, val in (d.get("data") or {}).items():
            if not isinstance(val, str):
                continue
            try:
                parsed = json.loads(val)
            except ValueError:
                import yaml
                try:
                    parsed = yaml.safe_load(val)
                except Exception:
                    continue
            if isinstance(parsed, dict) and "sso_providers" in parsed:
                yield parsed
