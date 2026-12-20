# C10 — the PostSync seed Job: gate/hook/security, export ConfigMaps, secret
# hygiene, known-hosts fail-closed, dev-state admin ban, idempotency replay
# (chunks/C10.md AC1, AC3-AC7).
#
# Testability contract the chunk itself demands ("the script keeps its
# read/plan/apply phases in separable functions so a session can exercise
# them without a cluster"): the extracted seed script is run as a subprocess
# against a stub admin-API transport. The contract the stub honors:
#   - the script takes its API base from `WARPGATE_API_URL` (the test
#     override; in-cluster it derives the instance Service);
#   - the token rides `WARPGATE_API_TOKEN` (C09's pinned secret key name).
# A script that ignores the override fails this suite loudly — that is the
# alignment point, not a test defect.
#
# Red posture: DESIGNED RED until C10 dev lands. See warpgate_testlib.py.
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import json
import os
import re
import subprocess
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import pytest

import warpgate_testlib as W

_ok, _reason = W.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = W.deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)

SEED_CM_TEMPLATE = "configmap-seed-script.yaml"


def _seed_script(docs: list[dict]) -> str:
    cms = [d for d in W.find(docs, "ConfigMap")
           if d["metadata"]["name"].find("seed") >= 0]
    assert cms, "C10: the render carries no seed-script ConfigMap"
    datas = [v for d in cms for v in (d.get("data") or {}).values() if isinstance(v, str)]
    assert datas, "C10: the seed-script ConfigMap carries no script data"
    return max(datas, key=len)


class _StubAPI:
    """Records every request; serves reads per a mode flag ('absent' -> 404,
    'present' -> 200 with a generic object)."""

    def __init__(self):
        self.mode = "absent"
        self.calls: list[tuple[str, str]] = []
        outer = self

        class Handler(BaseHTTPRequestHandler):
            def _record(self):
                length = int(self.headers.get("Content-Length") or 0)
                if length:
                    self.rfile.read(length)
                outer.calls.append((self.command, self.path))

            def do_GET(self):
                self._record()
                if outer.mode == "present":
                    body = json.dumps({"id": "existing-1", "name": "existing"}).encode()
                    self.send_response(200)
                    self.send_header("Content-Type", "application/json")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)
                else:
                    self.send_response(404)
                    self.send_header("Content-Length", "0")
                    self.end_headers()

            def do_POST(self):
                self._record()
                body = json.dumps({"id": "created-1"}).encode()
                self.send_response(200)
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *args):
                pass

        self._server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.port = self._server.server_address[1]
        threading.Thread(target=self._server.serve_forever, daemon=True).start()

    def stop(self):
        self._server.shutdown()


def _run_script(script: Path, stub: _StubAPI, env_extra: dict | None = None) -> subprocess.CompletedProcess:
    env = dict(os.environ)
    env.update({
        "WARPGATE_API_URL": f"http://127.0.0.1:{stub.port}",
        "WARPGATE_API_TOKEN": "stub-token-not-a-real-credential",
    })
    env.update(env_extra or {})
    return subprocess.run(["python3", str(script)], capture_output=True, text=True,
                          timeout=120, env=env)


# --- AC1: the gate, the hook, the security context ----------------------------------


@_requires_helm
@_requires_deps
def test_job_gate_hook_and_security():
    off = W.docs_for("warpgate-admin", {"seed": {"enabled": False}})
    assert not W.find(off, "Job"), "C10 AC1: the seed Job renders with seed.enabled false"
    on = W.docs_for("warpgate-admin", {"seed": {"enabled": True}})
    jobs = W.find(on, "Job")
    assert jobs, "C10 AC1: the seed Job does not render with seed.enabled true"
    job = jobs[0]
    ann = job["metadata"].get("annotations") or {}
    assert ann.get("argocd.argoproj.io/hook") == "PostSync", (
        f"C10 AC1: hook annotation {ann.get('argocd.argoproj.io/hook')!r}, want PostSync"
    )
    assert "hook-delete-policy" in json.dumps(ann), (
        "C10 AC1: the Job carries no ArgoCD delete policy"
    )
    pod = job["spec"]["template"]["spec"]
    ctr = pod["containers"][0]
    sc = ctr.get("securityContext") or {}
    assert sc.get("runAsNonRoot") is True and sc.get("runAsUser") not in (None, 0), (
        f"C10 AC1: the seed Job container is not non-root ({sc!r})"
    )
    caps = sc.get("capabilities") or {}
    assert caps.get("drop") == ["ALL"], f"C10 AC1: capabilities.drop is {caps.get('drop')!r}"
    assert sc.get("readOnlyRootFilesystem") is True, (
        f"C10 AC1: readOnlyRootFilesystem is {sc.get('readOnlyRootFilesystem')!r}"
    )
    vols = json.dumps(pod.get("volumes") or [])
    assert "emptyDir" in vols, "C10 AC1: no emptyDir for the ssh-keygen scratch"
    # The token rides an env var only — never a file mount of the secret.
    env_blob = json.dumps(ctr.get("env") or []) + json.dumps(ctr.get("envFrom") or [])
    assert "WARPGATE_API_TOKEN" in env_blob or "warpgate-secret" in env_blob, (
        "C10 AC1: the seed Job does not take the token from warpgate-secret via env"
    )
    for v in pod.get("volumes") or []:
        assert "warpgate-secret" not in json.dumps(v.get("secret") or {}), (
            "C10 AC1: the seed Job mounts the token secret as a volume"
        )


# --- AC4: both export ConfigMaps render with the expected key names -------------------


@_requires_helm
@_requires_deps
def test_export_configmaps_contract():
    docs = W.docs_for("warpgate-admin", {"seed": {"enabled": True}})
    flat = W.blob(docs)
    assert "warpgate-client-key-pub" in flat, (
        "C10 AC4: the render lacks the warpgate-client-key-pub ConfigMap (C05's input)"
    )
    assert "warpgate-host-key-pub" in flat, (
        "C10 AC4: the render lacks the warpgate-host-key-pub ConfigMap (C11 pins it)"
    )


# --- AC5: no secret in the script text or the render -----------------------------------


@_requires_helm
@_requires_deps
def test_no_secret_in_script_or_render():
    docs = W.docs_for("warpgate-admin", {"seed": {"enabled": True}})
    script = _seed_script(docs)
    assert not ("BEGIN " in script and "PRIVATE KEY" in script), (
        "C10 AC5: the seed script text carries a private-key block"
    )
    assert not re.search(r"[A-Za-z0-9+/]{100,}={0,2}", script), (
        "C10 AC5: the seed script carries a key-shaped literal"
    )
    # No key_base64 value from values renders into the script or the Job.
    vals = yaml_safe_load(W.CHART_DIR / "values.yaml")
    for kb in _find_key_base64(vals):
        assert kb not in script, "C10 AC5: a key_base64 value from values renders in the script"
        assert kb not in W.blob(docs), "C10 AC5: a key_base64 value from values renders in the render"


def yaml_safe_load(p: Path) -> dict:
    import yaml
    return yaml.safe_load(p.read_text()) or {}


def _find_key_base64(node) -> list[str]:
    out = []
    if isinstance(node, dict):
        for k, v in node.items():
            if k == "key_base64" and isinstance(v, str) and len(v) > 20:
                out.append(v)
            out += _find_key_base64(v)
    elif isinstance(node, list):
        for v in node:
            out += _find_key_base64(v)
    return out


# --- AC6: known-hosts required when targets exist ---------------------------------------


@_requires_helm
@_requires_deps
def test_known_hosts_required_when_targets_exist():
    docs = W.docs_for("warpgate-admin", {"seed": {"enabled": True}})
    script = _seed_script(docs)
    assert "/@warpgate/admin/api/ssh/known-hosts" in script, (
        "C10 AC6: the seed script does not POST the known-hosts endpoint"
    )
    assert "/@warpgate/admin/api/gitops/sync" in script, (
        "C10 AC6: the seed script does not call the gitops sync endpoint"
    )
    assert "x-warpgate-token" in script.lower(), (
        "C10 AC6: the seed script does not authenticate with x-warpgate-token"
    )
    # Fail-closed shape: an empty known-hosts list with targets present must
    # die, not proceed.
    assert re.search(r"(?s)(empty|no known|missing).{0,200}(fail|exit|die|abort|raise)",
                     script, re.I) or re.search(r"(fail|exit|die|abort|raise).{0,200}(empty|known)",
                                                script, re.I), (
        "C10 AC6: the script shows no fail-closed vocabulary for an empty known-hosts list"
    )


# --- AC7: the dev seed state carries no agent-admin ----------------------------------------


@_requires_helm
@_requires_deps
def test_dev_state_has_no_admin_login():
    docs = W.docs_for("warpgate-dev", {"seed": {"enabled": True}})
    flat = W.blob(docs)
    assert "agent-admin" not in flat, (
        "C10 AC7: the dev instance's seed state references agent-admin"
    )


# --- AC3: idempotency — the second pass creates nothing -------------------------------------


@_requires_helm
@_requires_deps
def test_idempotency_sequence():
    docs = W.docs_for("warpgate-admin", {"seed": {"enabled": True}})
    script_text = _seed_script(docs)
    stub = _StubAPI()
    try:
        with tempfile.NamedTemporaryFile("w", suffix=".py", delete=False) as fh:
            fh.write(script_text)
            script_path = Path(fh.name)
        try:
            stub.mode = "absent"
            stub.calls.clear()
            first = _run_script(script_path, stub)
            first_posts = [c for c in stub.calls if c[0] == "POST"]
            assert first.returncode == 0 or first_posts, (
                "C10 AC3: the first pass neither created anything nor exited clean "
                f"(rc={first.returncode}, stderr tail: {first.stderr[-400:]})"
            )
            stub.mode = "present"
            stub.calls.clear()
            second = _run_script(script_path, stub)
            second_posts = [c for c in stub.calls if c[0] == "POST"]
            assert not second_posts, (
                f"C10 AC3: the second pass issued POSTs for existing objects: {second_posts}"
            )
        finally:
            os.unlink(script_path)
    finally:
        stub.stop()
