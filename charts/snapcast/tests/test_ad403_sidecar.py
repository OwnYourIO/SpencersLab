# AD-403 C03 contract: snapcast wiring + the shairport-sync AirPlay sidecar.
# Q3 seats the trio entry in services/dev; Q4 rules the sidecar shape (second
# container piping into the existing snapfifo); the card's item-2 ruling bans
# any second mDNS daemon in-repo. Written before the dev edit: the sidecar and
# trio arms are designed-red until C03 lands; never weaken them.

from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
DEV_VALUES = REPO_ROOT / "services" / "dev" / "prod" / "values.yaml"

SNAPFIFO = "pipe:///tmp/snapfifo?name=default"
MDNS_DAEMON_RE = re.compile(r"avahi|mdns-repeater")


def _helm() -> str | None:
    return shutil.which("helm")


def _render() -> list[dict]:
    helm = _helm()
    assert helm, "helm not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    proc = subprocess.run(
        [helm, "template", "snapcast", str(CHART_DIR)],
        capture_output=True, text=True, cwd=REPO_ROOT,
    )
    assert proc.returncode == 0, f"helm template failed:\n{proc.stderr}"
    return [d for d in yaml.safe_load_all(proc.stdout) if d]


def _deployment(docs: list[dict]) -> dict:
    deps = [d for d in docs if d.get("kind") == "Deployment"]
    assert len(deps) == 1, f"expected exactly one Deployment, got {len(deps)}"
    return deps[0]


def _sidecar(dep: dict) -> dict:
    ctrs = dep["spec"]["template"]["spec"]["containers"]
    others = [c for c in ctrs if c.get("name") != "main"]
    assert len(others) == 1, (
        f"expected exactly ONE non-main (shairport-sync) container, got "
        f"{len(others)} — the C03 sidecar has not landed")
    return others[0]


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_sidecar_joins_the_snapserver_pod_with_drop_all_and_shared_tmp():
    # AC 1: both containers in one pod, the sidecar drops ALL capabilities and
    # mounts the shared /tmp where the snapfifo pipe lives (Q4: localhost
    # intra-pod, never cross-pod).
    dep = _deployment(_render())
    sidecar = _sidecar(dep)
    sc = sidecar.get("securityContext", {})
    dropped = (sc.get("capabilities") or {}).get("drop", [])
    assert "ALL" in dropped, (
        f"sidecar securityContext must drop ALL capabilities, got drop={dropped}")
    mounts = {m.get("mountPath") for m in sidecar.get("volumeMounts", [])}
    assert "/tmp" in mounts, (
        "sidecar does not mount the shared /tmp — it cannot write the snapfifo "
        "the snapserver conf declares")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_sidecar_image_is_resolved_not_a_placeholder():
    # The one value no ruling settled: dev resolves the image per the
    # image-tag law. A PLACEHOLDER left in values is exactly the failure this
    # arm catches.
    sidecar = _sidecar(_deployment(_render()))
    image = sidecar.get("image", "")
    assert image and "PLACEHOLDER" not in image, (
        f"sidecar image {image!r} still carries the chunk placeholder — dev "
        "must resolve a real repository:tag")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_snapserver_pipe_source_unchanged_and_no_second_mdns_daemon():
    # AC 1 (snapfifo source survives) + AC 3 (the no-second-daemon rule is
    # checkable: nothing mDNS-shaped in the rendered manifests or the chunk's
    # own files).
    docs = _render()
    confs = [d for d in docs if d.get("kind") == "ConfigMap"
             and "snapserver.conf" in (d.get("data") or {})]
    assert len(confs) == 1, f"expected exactly one snapserver.conf ConfigMap, got {len(confs)}"
    conf = confs[0]["data"]["snapserver.conf"]
    assert SNAPFIFO in conf, (
        f"the ruled pipe source {SNAPFIFO!r} no longer renders (Q4 shape broken)")
    out = "\n".join(yaml.safe_dump(d) for d in docs)
    assert not MDNS_DAEMON_RE.search(out), (
        "an avahi/mdns-repeater daemon appeared in the rendered manifests — "
        "the OPNsense os-mdns-repeater is the ONE repeater (card item 2)")
    for f in (CHART_DIR / "values.yaml", DEV_VALUES):
        assert not MDNS_DAEMON_RE.search(f.read_text()), (
            f"{f} names an avahi/mdns-repeater daemon — banned in-repo")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_dev_trio_entry_exists_without_sentinels():
    # AC 2: the services/dev trio legs — charts: entry + ingress.subdomains
    # entry for the snapweb port — with no OVERRIDE_* sentinel (snapcast has
    # no Bitwarden secrets, so no custom-values entry is expected either).
    vals = yaml.safe_load(DEV_VALUES.read_text())
    charts = vals.get("charts") or {}
    assert "snapcast" in charts, (
        "services/dev/prod/values.yaml has no charts.snapcast entry — the "
        "C03 trio wiring has not landed (Q3 target)")
    subs = (vals.get("ingress") or {}).get("subdomains") or {}
    entry = subs.get("snapcast")
    assert entry, "services/dev has no ingress.subdomains.snapcast entry (AC 2)"
    assert entry.get("port") == 1780, (
        f"snapcast ingress port is {entry.get('port')!r}; the snapweb "
        "websocket port is 1780")
    blob = yaml.safe_dump({"charts": {"snapcast": charts["snapcast"]},
                           "ingress": {"subdomains": {"snapcast": entry}}})
    assert "OVERRIDE" not in blob, (
        "a new snapcast trio entry carries an OVERRIDE sentinel — snapcast "
        "has no secrets, none may appear")