# feat-voice-pipecat-ha C03 — pipecat container image contract
# (chunks/C03.md AC1/AC5; agent-test, 2026-12-23).
#
# Plain pytest over the Dockerfile/requirements surface — no docker
# daemon in agent sessions, so the build itself is CI-deferred
# (cf-77 designed-passing shape: `docker build => no-daemon,
# CI-deferred`); the last arm probes the daemon and only builds
# when one is actually present. Every arm is DESIGNED-RED until
# dev lands containers/pipecat/ (Dockerfile, requirements.txt).

from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path

import pytest

CONTAINER_DIR = Path(__file__).resolve().parent.parent  # containers/pipecat
DOCKERFILE = CONTAINER_DIR / "Dockerfile"
REQUIREMENTS = CONTAINER_DIR / "requirements.txt"


def _dockerfile() -> str:
    assert DOCKERFILE.is_file(), (
        "containers/pipecat/Dockerfile missing — C03 has not landed the container")
    return DOCKERFILE.read_text()


def _requirements() -> str:
    assert REQUIREMENTS.is_file(), (
        "containers/pipecat/requirements.txt missing — C03 has not landed the container")
    return REQUIREMENTS.read_text()


def _steps(text: str) -> list[str]:
    """Logical Dockerfile steps, continuations joined, comments out."""
    steps: list[str] = []
    current: list[str] | None = None
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if re.match(r"^(FROM|RUN|COPY|CMD|ENTRYPOINT|ENV|ARG|WORKDIR|USER|LABEL|ADD)\b", line):
            if current:
                steps.append(" ".join(current))
            current = [line]
        elif current is not None:
            current.append(line)
    if current:
        steps.append(" ".join(current))
    return steps


def test_base_is_python_3_12_slim_bookworm_pinned_to_minor():
    dockerfile = _dockerfile()
    """C03 task 1: python:3.12-slim-bookworm-class base, pinned to
    the minor — never a floating latest."""
    froms = [s for s in _steps(dockerfile) if s.startswith("FROM")]
    assert froms, "C03: Dockerfile has no FROM line"
    assert any(re.match(r"FROM\s+python:3\.12-slim-bookworm\b", s) for s in froms), (
        f"C03: base image is {froms!r}, want python:3.12-slim-bookworm (pinned minor)")
    assert not any(":latest" in s for s in froms), "C03: a FROM uses :latest"


def test_runs_as_non_root_uid_65532():
    dockerfile = _dockerfile()
    """C03 task 1: collision-safe uid-65532 user, and the final USER
    is that non-root user — never root."""
    assert re.search(r"(?:useradd|groupadd)[^\n]*(?:--uid|--gid| -u | -g )?\s*65532|65532", dockerfile), (
        "C03: no uid-65532 user creation found in the Dockerfile")
    users = [s for s in _steps(dockerfile) if s.startswith("USER")]
    assert users, "C03: Dockerfile sets no USER"
    assert users[-1] not in ("USER root", "USER 0"), (
        f"C03: final USER is {users[-1]!r} — the container must not run as root")


def test_entrypoint_runs_bot_py():
    dockerfile = _dockerfile()
    """C03 task 1: ENTRYPOINT (not CMD) launches the bot app —
    uvicorn takes module:app, so the form is `uvicorn bot:app …`."""
    eps = [s for s in _steps(dockerfile) if s.startswith("ENTRYPOINT")]
    assert eps, "C03: Dockerfile has no ENTRYPOINT"
    assert "bot:app" in eps[-1], (
        f"C03: ENTRYPOINT {eps[-1]!r} does not launch bot:app")


def test_apt_install_cleans_lists_in_the_same_run():
    dockerfile = _dockerfile()
    """C03 task 1: apt cleanup rides the install RUN, not a later
    layer — one apt-get install step, lists removed in it."""
    apt_steps = [s for s in _steps(dockerfile)
                 if s.startswith("RUN") and "apt-get" in s and "apk" not in s]
    assert apt_steps, "C03: no apt-get RUN step"
    assert all("rm -rf /var/lib/apt/lists" in s for s in apt_steps), (
        "C03: an apt-get RUN does not clean /var/lib/apt/lists in the same step")
    assert all("--no-install-recommends" in s for s in apt_steps
               if "apt-get install" in s), (
        "C03: apt-get install without --no-install-recommends")


def test_no_secrets_baked_into_the_image():
    dockerfile = _dockerfile()
    """C03: credentials arrive via env/ExternalSecret at runtime,
    never as Dockerfile assignments."""
    offenders = [ln.strip() for ln in dockerfile.splitlines()
                 if re.search(r"^\s*(ENV\s+)?[A-Z_]*(TOKEN|API_KEY|SECRET)[A-Z_]*\s*=", ln)
                 and not ln.strip().startswith("#")]
    assert not offenders, f"C03: credential assignments baked in the Dockerfile: {offenders}"


def test_requirements_pin_pipecat_1_19_with_local_smart_turn_and_mcp():
    requirements = _requirements()
    """C03 task 1: pipecat pinned exactly (1.19.0, the chunk's
    API target) with the `local-smart-turn` and `mcp` extras — the
    bare `smart-turn` extra is a different, wrong extra."""
    lines = [ln.strip() for ln in requirements.splitlines()
             if ln.strip() and not ln.strip().startswith("#")]
    pipecat_lines = [ln for ln in lines if re.match(r"(?i)^pipecat-ai", ln)]
    assert pipecat_lines, "C03: requirements.txt has no pipecat-ai pin"
    assert any(re.search(r"^pipecat-ai\[([^\]]*)\]==1\.19\.0", ln) for ln in pipecat_lines), (
        f"C03: pipecat-ai pin is {pipecat_lines!r}, want pipecat-ai[...] ==1.19.0")
    extras = set()
    for ln in pipecat_lines:
        m = re.match(r"(?i)^pipecat-ai\[([^\]]*)\]", ln)
        if m:
            extras.update(part.strip() for part in m.group(1).split(","))
    assert "local-smart-turn" in extras, (
        f"C03: extras {sorted(extras)} lack local-smart-turn (the VAD extra)")
    assert "mcp" in extras, f"C03: extras {sorted(extras)} lack mcp"
    assert "smart-turn" not in extras, (
        "C03: bare smart-turn extra present — the 1.19.0 extra is local-smart-turn")


def test_docker_build_is_ci_deferred_without_a_daemon():
    """C03 AC1: the designed passing shape in a session with no
    daemon is `docker build => no-daemon, CI-deferred` — this arm
    skips with that reason rather than faking a build, and only
    runs a real build when a daemon is actually present."""
    if shutil.which("docker") is None:
        pytest.skip("docker build => no-daemon, CI-deferred (no docker binary)")
    probe = subprocess.run(["docker", "info"], capture_output=True, text=True, timeout=60)
    if probe.returncode != 0:
        pytest.skip("docker build => no-daemon, CI-deferred (no daemon — forge build-containers.yaml is authoritative)")
    out = subprocess.run(["docker", "build", "-t", "pipecat-test:local", str(CONTAINER_DIR)],
                         capture_output=True, text=True, timeout=900)
    assert out.returncode == 0, f"docker build failed:\n{out.stdout}\n{out.stderr}"