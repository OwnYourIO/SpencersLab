# AD-403 C03 contract: snapcast wiring + the shairport-sync AirPlay sidecar.
# Q3 seats the trio entry in services/dev; Q4 rules the sidecar shape (second
# container piping into the existing snapfifo); the card's item-2 ruling bans
# any second mDNS daemon in-repo. Written before the dev edit: the sidecar and
# trio arms are designed-red until C03 lands; never weaken them.
#
# AD-403 run 2 (C01/C02) adds, below, the 0.35.0 fleet pin and the
# shared-/run single-starter pod shape. The run-1 arm that banned every
# avahi mention is rewritten to allow exactly one starter: a second
# dbus/Avahi daemon is still banned, and ENABLE_AVAHI=0 is only ever
# paired with that starter, never alone (run.sh's pid wait hangs).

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


def _pod_spec(dep: dict) -> dict:
    return dep["spec"]["template"]["spec"]


def _container_by_name(spec: dict, name: str) -> dict:
    for ctr in spec.get("containers", []):
        if ctr.get("name") == name:
            return ctr
    raise AssertionError(f"no regular container named {name!r} in the pod spec")


def _env_map(ctr: dict) -> dict:
    # app-template renders env as a name/value list; values are compared as
    # text so a numeric 0 in values.yaml and "0" render identically here.
    return {e.get("name"): str(e.get("value")) for e in ctr.get("env", [])}


def _image_parts(ctr: dict) -> tuple[str, str]:
    image = ctr.get("image", "")
    repo, _, tag = image.rpartition(":")
    assert repo and tag, f"container {ctr.get('name')!r} has no repo:tag image: {image!r}"
    return repo, tag


def _volume_for_mount(spec: dict, ctr: dict, mount_path: str) -> dict:
    # Look the volume up by mountPath, never by volume name: the persistence
    # id is a values choice, the /run mount is the contract.
    mounts = [m for m in ctr.get("volumeMounts", []) if m.get("mountPath") == mount_path]
    assert len(mounts) == 1, (
        f"{ctr.get('name')} must mount {mount_path} exactly once, got {len(mounts)} mounts")
    name = mounts[0].get("name")
    volumes = [v for v in spec.get("volumes", []) if v.get("name") == name]
    assert len(volumes) == 1, f"volume {name!r} for {mount_path} not found in pod spec"
    return volumes[0]


def _is_daemon_starter(ctr: dict) -> bool:
    # A starter is identified by its name or by a command that launches a
    # daemon, so a renamed or entrypoint-free second starter still counts.
    if ctr.get("name") == "dbus-avahi":
        return True
    invocation = " ".join(
        str(x) for x in list(ctr.get("command") or []) + list(ctr.get("args") or []))
    return "dbus-daemon" in invocation or "avahi-daemon" in invocation


def _starter_occurrences(spec: dict) -> list[dict]:
    containers = list(spec.get("containers", [])) + list(spec.get("initContainers", []))
    return [c for c in containers if _is_daemon_starter(c)]


def _values_starter_occurrences() -> int:
    # Count starters in the chart's own values, where a second daemon would
    # be authored before it ever renders.
    vals = yaml.safe_load((CHART_DIR / "values.yaml").read_text())
    controller = (((vals.get("app-template") or {}).get("controllers") or {}).get("snapcast") or {})
    count = 0
    for section in ("containers", "initContainers"):
        entries = controller.get(section) or {}
        items = entries.items() if isinstance(entries, dict) else (
            ((e.get("name"), e) for e in entries if isinstance(e, dict)))
        for name, entry in items:
            if not isinstance(entry, dict):
                continue
            command = entry.get("command") or []
            invocation = command if isinstance(command, str) else " ".join(str(x) for x in command)
            if name == "dbus-avahi" or "dbus-daemon" in invocation or "avahi-daemon" in invocation:
                count += 1
    return count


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
def test_snapserver_pipe_source_unchanged_and_exactly_one_dbus_avahi_starter():
    # C02 AC 3 (rewritten from the run-1 no-avahi arm): the snapfifo source
    # survives, no [server] announce-off key is smuggled in, and the pod
    # carries exactly one dbus/Avahi starter — the C02 initContainer — while
    # mdns-repeater stays banned everywhere. The OPNsense os-mdns-repeater
    # is the ONE repeater (card item 2).
    docs = _render()
    confs = [d for d in docs if d.get("kind") == "ConfigMap"
             and "snapserver.conf" in (d.get("data") or {})]
    assert len(confs) == 1, f"expected exactly one snapserver.conf ConfigMap, got {len(confs)}"
    conf = confs[0]["data"]["snapserver.conf"]
    assert SNAPFIFO in conf, (
        f"the ruled pipe source {SNAPFIFO!r} no longer renders (Q4 shape broken)")
    assert "[server]" not in conf, (
        "snapserver.conf gained a [server] section — 0.35.0 defaults "
        "mdns_enabled=true and the starter makes it work; no announce-off key")
    out = "\n".join(yaml.safe_dump(d) for d in docs)
    assert "mdns-repeater" not in out, (
        "an mdns-repeater appeared in the rendered manifests — the OPNsense "
        "os-mdns-repeater is the ONE repeater (card item 2)")
    starters = _starter_occurrences(_pod_spec(_deployment(docs)))
    assert len(starters) == 1, (
        f"expected exactly ONE dbus/Avahi starter in the pod, got {len(starters)}: "
        f"{[s.get('name') for s in starters]}")
    assert _values_starter_occurrences() == 1, (
        "values.yaml must author exactly one dbus/Avahi starter (the "
        "dbus-avahi initContainer) — zero means C02 has not landed, two "
        "means a second daemon slipped in")
    for f in (CHART_DIR / "values.yaml", DEV_VALUES):
        assert "mdns-repeater" not in f.read_text(), (
            f"{f} names an mdns-repeater daemon — banned in-repo")
    assert "dbus-daemon" not in DEV_VALUES.read_text(), (
        "services/dev/prod/values.yaml must not start a dbus daemon — the "
        "starter lives in the chart only")
    assert "avahi-daemon" not in DEV_VALUES.read_text(), (
        "services/dev/prod/values.yaml must not start an Avahi daemon — the "
        "starter lives in the chart only")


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


# --- AD-403 run 2: C01 image baseline -------------------------------------

@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_main_image_is_fleet_registry_calendar_pin():
    # C01 AC 2: main is repointed off the stale ghcr :main (0.28.0) onto the
    # fleet-registry calendar pin the containers/snapcast ledger proves.
    # Designed-red until the repoint lands; never weaken to accept :main.
    docs = _render()
    main = _container_by_name(_pod_spec(_deployment(docs)), "main")
    repo, tag = _image_parts(main)
    assert repo == "git.spencerslab.com/curatedforest/snapcast", (
        f"main image repository is {repo!r} — expected the fleet registry "
        "git.spencerslab.com/curatedforest/snapcast, not ghcr.io/ownyourio")
    assert repo.endswith("/curatedforest/snapcast"), (
        f"main image repository {repo!r} is not a curatedforest snapcast pin")
    assert re.fullmatch(r"26\.\d+\.\d+", tag), (
        f"main image tag {tag!r} is not a yy.mm.N calendar pin "
        "(the registry form of a containers/snapcast/2026.<M>.<N> ledger tag)")
    assert main.get("imagePullPolicy") == "IfNotPresent", (
        f"main imagePullPolicy is {main.get('imagePullPolicy')!r} — an "
        "immutable calendar pin must not use Always (the mutable :main policy)")
    out = "\n".join(yaml.safe_dump(d) for d in docs)
    assert "ghcr.io/ownyourio/snapcast" not in out, (
        "the stale ghcr.io/ownyourio/snapcast image still renders — C01 "
        "repoint has not landed")
    assert "ghcr.io/ownyourio/snapcast" not in (CHART_DIR / "values.yaml").read_text(), (
        "charts/snapcast/values.yaml still names ghcr.io/ownyourio/snapcast — "
        "the stale comment and pin must be replaced, not left behind")


# --- AD-403 run 2: C02 pod shape ------------------------------------------

@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_sidecar_shares_run_emptyDir_as_root_consumer():
    # C02 AC 2: the sidecar consumes the shared /run emptyDir as root, so
    # dbus-daemon can drop to messagebus and Avahi to root/avahi — a
    # writable /run alone, as uid 1000, cannot. ENABLE_AVAHI=0 pairs it
    # with the starter instead of starting a second daemon pair.
    dep = _deployment(_render())
    spec = _pod_spec(dep)
    sidecar = _sidecar(dep)
    volume = _volume_for_mount(spec, sidecar, "/run")
    assert "emptyDir" in volume, (
        f"the /run volume for shairport-sync is {volume!r} — expected an "
        "emptyDir shared with the starter and main")
    assert "/tmp" in {m.get("mountPath") for m in sidecar.get("volumeMounts", [])}, (
        "sidecar lost the shared /tmp mount — it cannot write the snapfifo")
    sc = sidecar.get("securityContext", {})
    assert sc.get("runAsUser") == 0, (
        f"sidecar runAsUser is {sc.get('runAsUser')!r} — the root starter's "
        "daemons need a root consumer, not the pod uid 1000")
    assert sc.get("runAsNonRoot") is False, (
        "sidecar must explicitly set runAsNonRoot: false under the pod-level "
        "runAsNonRoot: true, or the kubelet refuses the root override")
    assert sc.get("allowPrivilegeEscalation") is False, (
        "sidecar must keep allowPrivilegeEscalation: false")
    assert "ALL" in ((sc.get("capabilities") or {}).get("drop", [])), (
        "sidecar lost capabilities.drop: [ALL] — root here is for the "
        "daemon socket, not for extra capabilities")
    assert sc.get("readOnlyRootFilesystem") in (None, False), (
        "readOnlyRootFilesystem must stay off the sidecar — its entrypoint "
        "and the shared /run need a writable root filesystem")
    assert _env_map(sidecar).get("ENABLE_AVAHI") == "0", (
        "sidecar must set ENABLE_AVAHI=0 paired with the dbus-avahi starter; "
        "alone it hangs on run.sh's unconditional avahi pid wait")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_exactly_one_dbus_avahi_initcontainer_starter():
    # C02 AC 3: exactly one starter, an initContainer so the daemons are up
    # before main's one-shot publish(), sharing the /run emptyDir with
    # main and the sidecar. A regular-container starter would race main.
    spec = _pod_spec(_deployment(_render()))
    init_containers = spec.get("initContainers", [])
    assert len(init_containers) == 1, (
        f"expected exactly one initContainer (dbus-avahi), got "
        f"{[c.get('name') for c in init_containers]}")
    starter = init_containers[0]
    assert starter.get("name") == "dbus-avahi", (
        f"initContainer is {starter.get('name')!r}, expected 'dbus-avahi'")
    assert starter.get("restartPolicy") == "Always", (
        "dbus-avahi must run as a sidecar initContainer (restartPolicy: "
        "Always) so it stays foreground for the pod's lifetime")
    assert starter.get("image") == "docker.io/mikebrady/shairport-sync:5.8.2", (
        f"starter image is {starter.get('image')!r} — expected the "
        "registry-verified shairport-sync 5.8.2 carrying both daemons")
    sc = starter.get("securityContext", {})
    assert sc.get("runAsUser") == 0, (
        f"starter runAsUser is {sc.get('runAsUser')!r} — dbus/Avahi need a "
        "root starter (messagebus and root/avahi ownership)")
    assert sc.get("runAsNonRoot") is False, (
        "starter must explicitly set runAsNonRoot: false under the pod-level "
        "runAsNonRoot: true")
    assert "ALL" in ((sc.get("capabilities") or {}).get("drop", [])), (
        "starter lost capabilities.drop: [ALL]")
    invocation = " ".join(
        str(x) for x in list(starter.get("command") or []) + list(starter.get("args") or []))
    assert "dbus-daemon" in invocation and "avahi-daemon" in invocation, (
        f"starter command/args {invocation!r} must start both dbus-daemon "
        "and avahi-daemon and stay foreground")
    run_volumes = {
        name: _volume_for_mount(spec, ctr, "/run")
        for name, ctr in (
            ("main", _container_by_name(spec, "main")),
            ("shairport-sync", _container_by_name(spec, "shairport-sync")),
            ("dbus-avahi", starter),
        )
    }
    assert len({v.get("name") for v in run_volumes.values()}) == 1, (
        f"main, shairport-sync and dbus-avahi must share one /run volume, "
        f"got { {k: v.get('name') for k, v in run_volumes.items()} }")
    assert "emptyDir" in next(iter(run_volumes.values())), (
        "the shared /run volume must be an emptyDir, not a PVC or configMap")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_hostnetwork_and_clusterip_services_pod_context_unchanged():
    # C02 AC 4: hostNetwork puts the pod's 0.0.0.0 binds on the host, so
    # the three svclb LoadBalancer binders must go — all three Services
    # render ClusterIP — while the pod-level uid/fsGroup context stays
    # 1000, untouched by the container-level root overrides.
    docs = _render()
    spec = _pod_spec(_deployment(docs))
    assert spec.get("hostNetwork") is True, (
        f"pod hostNetwork is {spec.get('hostNetwork')!r} — mDNS/AirPlay "
        "need the host network on the single node")
    pod_sc = spec.get("securityContext", {})
    assert pod_sc.get("runAsUser") == 1000 and pod_sc.get("runAsGroup") == 1000, (
        f"pod-level runAsUser/runAsGroup changed: {pod_sc!r} — the root "
        "overrides belong on the containers, not the pod")
    assert pod_sc.get("runAsNonRoot") is True, (
        f"pod-level runAsNonRoot changed: {pod_sc!r}")
    assert pod_sc.get("fsGroup") == 1000, (
        f"pod-level fsGroup changed: {pod_sc!r}")
    services = [d for d in docs if d.get("kind") == "Service"]
    by_id = {}
    for svc in services:
        name = (svc.get("metadata") or {}).get("name", "")
        if name == "snapcast":
            by_id["snapcast"] = svc
        elif name.endswith("snapcast-http"):
            by_id["snapcast-http"] = svc
        elif name.endswith("roc-streaming"):
            by_id["roc-streaming"] = svc
    assert set(by_id) == {"snapcast", "snapcast-http", "roc-streaming"}, (
        f"expected the three snapcast Services, got {[ (d.get('metadata') or {}).get('name') for d in services ]}")
    for svc_id, svc in by_id.items():
        assert (svc.get("spec") or {}).get("type") == "ClusterIP", (
            f"Service {svc_id} renders as "
            f"{(svc.get('spec') or {}).get('type')!r} — with hostNetwork the "
            "svclb LoadBalancer binders collide with the pod's own binds")
    assert "OVERRIDE" not in "\n".join(yaml.safe_dump(d) for d in docs), (
        "an OVERRIDE_* sentinel leaked into the rendered manifests")
    for ctr in list(spec.get("containers", [])) + list(spec.get("initContainers", [])):
        for port in ctr.get("ports", []):
            assert "hostPort" not in port, (
                f"{ctr.get('name')} declares a hostPort — the apps bind "
                "0.0.0.0 from their own config; no hostPorts are declared")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_enable_avahi_zero_is_paired_with_the_starter():
    # Pairing invariant (Q5): ENABLE_AVAHI=0 on the sidecar is only ever
    # paired with the starter — alone, run.sh hangs forever waiting for a
    # pid file no daemon writes. Both halves must land together.
    spec = _pod_spec(_deployment(_render()))
    sidecar = _container_by_name(spec, "shairport-sync")
    assert _env_map(sidecar).get("ENABLE_AVAHI") == "0", (
        "sidecar must set ENABLE_AVAHI=0 as the starter's consumer")
    init_containers = spec.get("initContainers", [])
    assert len(init_containers) == 1 and init_containers[0].get("name") == "dbus-avahi", (
        f"ENABLE_AVAHI=0 without the dbus-avahi initContainer hangs: "
        f"initContainers are {[c.get('name') for c in init_containers]}")


# --- AD-403 run 3: C01 idempotent starter ----------------------------------
# The shared /run emptyDir outlives the starter process, so a restart
# inherits stale pid/socket files the daemons refuse, and drop: [ALL]
# removes the capabilities the daemons need to chown and drop privileges.
# These arms pin the cleanup, the order, and the exact capability set;
# arms 1-2 are expected-red until the starter lands, arm 3 is green by
# design and pins the grant to the starter alone.

def _dbus_avahi_starter(spec: dict) -> dict:
    # The starter is the pod's sole initContainer; naming it here keeps
    # the three run-3 arms from each re-asserting that shape.
    init_containers = spec.get("initContainers", [])
    assert len(init_containers) == 1 and init_containers[0].get("name") == "dbus-avahi", (
        f"expected the sole dbus-avahi initContainer, got "
        f"{[c.get('name') for c in init_containers]}")
    return init_containers[0]


def _starter_shell_command(starter: dict) -> str:
    # The starter runs as `sh -c <script>`; segmenting the joined
    # command would put the `sh -c` prefix on the first segment and
    # hide the script's own first step. Extract the -c payload, and
    # fall back to the joined command/args if the wrapper ever changes.
    command = list(starter.get("command") or [])
    if len(command) >= 3 and command[1] == "-c":
        return str(command[2])
    return " ".join(str(x) for x in command + list(starter.get("args") or []))


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_starter_capabilities_are_exactly_the_daemon_set():
    # C01 AC 2: CHOWN lets avahi's make_runtime_dir chown
    # /run/avahi-daemon to avahi:avahi instead of failing its stat check
    # with exit 255; SETUID/SETGID let dbus drop to messagebus and avahi
    # drop to avahi after binding. The set is exact — a superset would
    # re-admit capabilities no evidenced path needs.
    starter = _dbus_avahi_starter(_pod_spec(_deployment(_render())))
    caps = (starter.get("securityContext", {}) or {}).get("capabilities") or {}
    assert "ALL" in caps.get("drop", []), (
        f"starter lost capabilities.drop: [ALL], got drop={caps.get('drop')!r}")
    assert set(caps.get("add") or []) == {"CHOWN", "SETUID", "SETGID"}, (
        f"starter capabilities.add is {caps.get('add')!r} — expected exactly "
        "{CHOWN, SETUID, SETGID} under drop: [ALL]")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_starter_command_cleans_stale_run_state_in_order():
    # C01 AC 3: dbus refuses any pre-existing pid file with no liveness
    # check on Linux, a stale socket blocks the bind, and the sidecar's
    # wait tests only pid-file existence — so cleanup must precede the
    # daemons, directories must be recreated before they, and avahi
    # stays the foreground exec. No pre-chown: avahi's own chown, now
    # possible under CHOWN, is the sole ownership mechanism (Q1).
    starter = _dbus_avahi_starter(_pod_spec(_deployment(_render())))
    invocation = _starter_shell_command(starter)
    segments = [s.strip() for s in invocation.split(";")]
    assert segments and segments[0].startswith("rm -f "), (
        f"starter command must open with stale-state cleanup, got {invocation!r}")
    rm_segment = segments[0]
    for stale_path in (
        "/run/dbus/dbus.pid",
        "/run/dbus/system_bus_socket",
        "/run/avahi-daemon/pid",
        "/run/avahi-daemon/socket",
    ):
        assert stale_path in rm_segment, (
            f"stale-state cleanup does not remove {stale_path} — a restart "
            f"inherits it from the shared /run emptyDir: {invocation!r}")
    assert invocation.index("rm -f") < invocation.index("dbus-daemon"), (
        f"stale-state cleanup must precede dbus-daemon: {invocation!r}")
    mkdir_segment = next((s for s in segments if s.startswith("mkdir -p")), "")
    assert "/run/dbus" in mkdir_segment and "/run/avahi-daemon" in mkdir_segment, (
        f"mkdir -p must recreate both daemon directories: {invocation!r}")
    assert invocation.index("rm -f") < invocation.index("mkdir -p") < invocation.index("dbus-daemon"), (
        f"mkdir -p must follow the cleanup and precede dbus-daemon: {invocation!r}")
    assert "chown" not in invocation, (
        f"starter must not pre-chown /run/avahi-daemon — avahi's own "
        f"make_runtime_dir chown is the sole mechanism (Q1): {invocation!r}")
    assert invocation.index("dbus-uuidgen --ensure") < invocation.index("dbus-daemon --system"), (
        f"dbus-uuidgen --ensure must precede dbus-daemon --system: {invocation!r}")
    assert segments[-1] == "exec avahi-daemon --no-chroot", (
        f"starter must end with foreground exec avahi-daemon --no-chroot, "
        f"got last segment {segments[-1]!r}: {invocation!r}")
    # Last occurrence, not first: the cleanup segment names the
    # /run/avahi-daemon paths before any daemon starts.
    assert invocation.index("exec") < invocation.rindex("avahi-daemon"), (
        f"avahi-daemon must be exec'd, not merely invoked: {invocation!r}")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_sidecar_gains_no_capabilities_add():
    # C01 AC 4 (negative, preservation): the sidecar starts no daemons
    # (ENABLE_AVAHI=0), so it needs none of the starter's capabilities.
    # Granting it any would be cap creep on a root consumer that only
    # reads the starter's sockets over the shared /run.
    spec = _pod_spec(_deployment(_render()))
    sidecar = _container_by_name(spec, "shairport-sync")
    caps = (sidecar.get("securityContext", {}) or {}).get("capabilities") or {}
    assert not caps.get("add"), (
        f"sidecar gained capabilities.add={caps.get('add')!r} — the "
        "CHOWN/SETUID/SETGID grant belongs to the dbus-avahi starter alone")
    assert "ALL" in caps.get("drop", []), (
        f"sidecar lost capabilities.drop: [ALL], got drop={caps.get('drop')!r}")
    assert _env_map(sidecar).get("ENABLE_AVAHI") == "0", (
        "sidecar must keep ENABLE_AVAHI=0 paired with the starter")