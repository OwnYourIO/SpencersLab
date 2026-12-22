# cf-143 C02 — charts/radiance render contract (chunks/C02.md Tests bullet 1;
# AC1/AC2). The shape: a NON-privileged Guaranteed peer Deployment claiming
# the R9700 by its named product pool, Q7 verbatim. The absence needles here
# are LOAD-BEARING per the owner ruling — privileged and hostPath kfd/dri are
# the strata/vllm-era device access this chart must NOT carry (the named-pool
# plugin Allocate() injects /dev/kfd + the card/render); a pod that grows
# them back is a silent Q7 violation, so they assert as reds, not style.
#
# Red state at handoff (designed): every leg red until C02 lands — the chart
# does not exist (missing chart = loud red naming C02; only a missing helm
# binary skips, LOUDLY with the PATH-export reason).
#
# 2026-11-feat-radiance-multi-instance C03 carrier move: the claim/memory pair
# and both fetch scripts are lane-block data now — those legs read the
# block-fed renders (the Guaranteed pair at the fn render; the staging shape,
# image-identity, grammar, and checksum legs PARAMETERIZED over both live
# lanes, because D27's law guards each lane's own script). Bare-render legs
# stay bare: they pin the chart-side mechanism (security, probes, PVC, init
# image + budget), which did not move. D35 moves the SCRIPT BODY again — to
# the chart-owned configMap carrier — so the staging parse anchor is the
# rendered ConfigMap script and the init command is only its invocation; the
# image-identity premise stays on the container and the chart values.
#
# Run per-directory: python3 -m pytest charts/radiance/tests -v

from __future__ import annotations

import re

import subprocess

import pytest

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)
c04_wiring = pytest.mark.skipif(
    not R.SERVICE_VALUES.is_file() or not R.service_block_present(),
    reason="cf-143 C04: the service radiance: subtree is not on this commit yet "
           "(chart-default legs run without it — AC6)",
)


# --- AC1: lint + template run clean --------------------------------------------


@helm_skip
def test_ac1_helm_lint_passes():
    out = subprocess.run(["helm", "lint", str(R.CHART_DIR)],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr


@helm_skip
def test_ac1_chart_defaults_template_renders():
    R.render(service=False)  # raises AssertionError naming C02 on any failure


# --- AC2: the non-privileged security shape (Q7) ---------------------------------


@helm_skip
def test_ac2_privileged_and_hostpath_absent_everywhere():
    """The load-bearing absence legs of Q7: NO privileged anywhere, NO
    hostPath at all (the plugin injects /dev/kfd + card/render — the strata
    kfd/dri hostPath class and the vllm privileged shape are both out)."""
    docs, raw = R.render(service=False)
    deploy = R.deployment(docs)
    assert "privileged" not in raw or "privileged: false" in raw, (
        "C02 AC2: a privileged field reached the render — Q7 ships NON-privileged; "
        "do not copy charts/vllm's privileged block"
    )
    spec = R.pod_spec(deploy)
    host_paths = [v for v in spec.get("volumes", []) if "hostPath" in v]
    assert not host_paths, (
        f"C02 AC2: hostPath volumes rendered {host_paths} — the named pool makes kfd/dri "
        "hostPaths obsolete (and illegal): RESEARCH §R6-Q1, plugin Allocate injects devices"
    )
    for c in spec.get("containers", []) + spec.get("initContainers", []):
        sc = c.get("securityContext") or {}
        assert not sc.get("privileged"), f"C02 AC2: container {c['name']} is privileged"
    pod_sc = spec.get("securityContext") or {}
    assert not pod_sc.get("privileged"), "C02 AC2: pod-level privileged"


@helm_skip
def test_ac2_pod_security_context():
    """seccomp Unconfined (io_uring/NUMA law), supplementalGroups [486] (kfd —
    live-verified GID, RESEARCH RQ3; render/video join is the C06 receipt,
    one-edit service override), dedicated non-root UID/GID + fsGroup (the
    staged .rad stays group-readable; fresh per-UID io_uring memlock budget,
    llmkube precedent)."""
    docs, _ = R.render(service=False)
    spec = R.pod_spec(R.deployment(docs))
    pod_sc = spec.get("securityContext") or {}
    assert (pod_sc.get("seccompProfile") or {}).get("type") == "Unconfined", (
        f"C02 AC2: seccompProfile is {pod_sc.get('seccompProfile')} — io_uring needs Unconfined (Q7)"
    )
    assert pod_sc.get("supplementalGroups") == R.SUPPLEMENTAL_GROUPS, (
        f"C02 AC2: supplementalGroups {pod_sc.get('supplementalGroups')} — kfd GID 486 is the "
        "live-verified non-privileged device access (RQ3); render/video join per the C06 receipt"
    )
    assert isinstance(pod_sc.get("runAsUser"), int) and pod_sc["runAsUser"] != 0, (
        f"C02 AC2: runAsUser {pod_sc.get('runAsUser')!r} — dedicated non-root UID (per-UID "
        "io_uring memlock budget, llmkube/witness precedent)"
    )
    assert isinstance(pod_sc.get("runAsGroup"), int) and pod_sc["runAsGroup"] != 0, (
        "C02 AC2: runAsGroup must name the dedicated group"
    )
    assert isinstance(pod_sc.get("fsGroup"), int), (
        "C02 AC2: fsGroup missing — the serve container reads the staged 113.6 GiB .rad group-readable"
    )


@helm_skip
def test_ac2_container_capabilities_and_escalation():
    docs, _ = R.render(service=False)
    ctr = R.serve_container(R.deployment(docs))
    sc = ctr.get("securityContext") or {}
    caps = sc.get("capabilities") or {}
    assert caps.get("drop") == ["ALL"], f"C02 AC2: capabilities.drop is {caps.get('drop')}, want exactly [ALL]"
    assert "IPC_LOCK" in (caps.get("add") or []), (
        f"C02 AC2: capabilities.add {caps.get('add')} lacks IPC_LOCK — io_uring/locked buffers (Q7)"
    )
    assert sc.get("allowPrivilegeEscalation") is False, "C02 AC2: allowPrivilegeEscalation must be false"


# --- AC2: Guaranteed QoS via named-pool claim -----------------------------------


@helm_skip
@c04_wiring
def test_ac2_guaranteed_pair_with_named_pool():
    """requests == limits EXACTLY on the serve container, extended resource
    included: {cpu 8, memory 110Gi (C12 AC1 amendment: the 64 era died at the
    live OOM — the engine printed a 71.04 GiB budget — and the owner ruled 110
    "your figure", D29; cf-144 P11: the TP2 wave HELPS 110 — the DOWN re-pin
    awaits the first-boot print, no 48 anywhere), GPU_CLAIM: "2" (cf-144 C01
    shape A: one pod claims BOTH R9700s — the extended resource requires the
    equal integer pair, Guaranteed law; Q7 + D15 + Q9 named pool). C03 carrier
    re-aim: the chart ships no resources at all, so the pair is pinned at the
    fn-BLOCK render — the shape production feeds the pod."""
    docs, _ = R.render(release=R.FN_RELEASE, service=True)
    ctr = R.serve_container(R.deployment(docs))
    res = R.resources(ctr)
    want = {"cpu": str(R.SCALARS["cpuCores"]), "memory": f"{R.SCALARS['guaranteedMemoryGi']}Gi",
            R.GPU_CLAIM: R.FN_GPU_CLAIM_COUNT}
    assert res.get("requests") == want, (
        f"cf-144 C01 AC1: serve requests {res.get('requests')} != Guaranteed pair {want} "
        "(the fn block authors the pair; claim 2 = the TP2 pair)"
    )
    assert res.get("limits") == want, f"cf-144 C01 AC1: serve limits {res.get('limits')} != {want}"
    assert R.GPU_CLAIM_BARE not in (res.get("requests") or {}) and R.GPU_CLAIM_BARE not in (res.get("limits") or {}), (
        "C02 AC2: a bare amd.com/gpu claim — after C07's flip the name does not exist on the "
        f"node; the claim is {R.GPU_CLAIM}, the product pool (Q9 naming, D24-renamed)"
    )


@helm_skip
def test_ac2_init_container_is_guaranteed_too():
    """D15: Guaranteed is a POD-class property — ANY container without equal
    pairs silently downgrades the pod to Burstable. The radiance-fetch init
    carries the equal pair (1000m/2Gi — C12 raises the cpu knob on §D4's
    CPU-quota-bound hash law; separable revert is one line) and the matching
    UID posture."""
    docs, _ = R.render(service=False)
    init = R.fetch_init(R.deployment(docs))
    res = R.resources(init)
    want = {"cpu": R.INIT_PAIR["cpu"], "memory": R.INIT_PAIR["memory"]}
    assert res.get("requests") == want and res.get("limits") == want, (
        f"C02 AC2/D15: init resources {res} — must be the equal {want} pair; without it the "
        "whole pod silently leaves the Guaranteed class (comment the law where it renders)"
    )
    sc = init.get("securityContext") or {}
    assert not sc.get("privileged"), "C02 AC2: the init must not be privileged (Q7)"


@helm_skip
def test_ac2_pod_law_recreate_grace_and_no_placement_keys():
    docs, _ = R.render(service=False)
    deploy = R.deployment(docs)
    assert deploy["spec"].get("strategy", {}).get("type") == "Recreate", (
        "C02 AC2: strategy must be Recreate (a second radiance pod would double-pin the host pool)"
    )
    assert R.pod_spec(deploy).get("terminationGracePeriodSeconds") == R.GRACE_SECONDS, (
        f"C02 AC2: grace {R.pod_spec(deploy).get('terminationGracePeriodSeconds')} — 180 s, the "
        "engine drains ~60-120 s on SIGTERM; NOT strata's 420 child-choreography number"
    )
    spec = R.pod_spec(deploy)
    assert not spec.get("nodeSelector"), "C02 AC2: nodeSelector on a single untainted k3s node — the named pool does the placement"
    assert not spec.get("tolerations"), "C02 AC2: tolerations not sanctioned by the plan"


# --- AC2: probes / service / absence surfaces -----------------------------------


@helm_skip
def test_ac2_probes_are_plain_health_on_8000():
    """Probe law (gotcha 10): /health only, key-exempt; startup 180x10s."""
    docs, _ = R.render(service=False)
    ctr = R.serve_container(R.deployment(docs))
    for kind in ("startupProbe", "livenessProbe", "readinessProbe"):
        p = ctr.get(kind) or {}
        http = (p.get("httpGet") or {})
        assert http.get("path") == "/health", f"C02 AC2: {kind} path {http.get('path')!r}, want /health"
        assert http.get("port") in (8000, "http"), f"C02 AC2: {kind} port {http.get('port')!r}, want 8000 (or the named http port)"
    sp = ctr.get("startupProbe") or {}
    assert sp.get("failureThreshold") * sp.get("periodSeconds", 1) >= 1800, (
        f"C02 AC2: startupProbe budget {sp.get('failureThreshold')}x{sp.get('periodSeconds')} — "
        "the shipped envelope is 180x10s (cold-load minutes-class, llmkube probe law R6-S9)"
    )


@helm_skip
def test_ac2_no_serviceaccount_secret_or_ingress():
    """D8: no secret surface; internal-only: no ingress; tokenless SA: none
    (global.createDefaultServiceAccount false)."""
    docs, _ = R.render(service=False)
    for kind, why in (("Ingress", "internal-only — the peer URL is the only route (Q4 mirror)"),
                      ("Secret", "keyless D8 — no secret surface anywhere on this lane"),
                      ("ExternalSecret", "keyless D8 + ungated packs — no bitwarden leg"),
                      ("ServiceAccount", "createDefaultServiceAccount=false (vllm tokenless precedent)")):
        found = [d["metadata"]["name"] for d in docs if d.get("kind") == kind]
        assert not found, f"C02 AC2: {kind} rendered ({why}): {found}"


@helm_skip
def test_ac2_service_is_clusterip_8000_only():
    docs, _ = R.render(service=False)
    svcs = R.services(docs)
    assert len(svcs) == 1, f"C02 AC2: expected exactly one Service, got {[s['metadata']['name'] for s in svcs]}"
    svc = svcs[0]
    assert svc["spec"].get("type") == "ClusterIP", f"C02 AC2: Service type {svc['spec'].get('type')}"
    ports = svc["spec"].get("ports") or []
    assert len(ports) == 1 and ports[0].get("port") == 8000, (
        f"C02 AC2: Service ports {ports}, want exactly port 8000 (the engine's OpenAI-compat surface)"
    )


# --- AC2: storage shape -----------------------------------------------------------


@helm_skip
def test_ac2_models_claim_shared_and_shm():
    """models: existingClaim llama-swap (the shared 500Gi claim; serve RO,
    fetch RW — advancedMounts, the vllm mount law with its do-not-delete
    warning); shm: emptyDir medium Memory 2Gi at /dev/shm; NO kfd/dri."""
    docs, _ = R.render(service=False)
    spec = R.pod_spec(R.deployment(docs))
    vols = {v["name"]: v for v in spec.get("volumes", [])}
    assert not [n for n, v in vols.items() if "hostPath" in v], f"C02 AC2: hostPath volumes: {sorted(vols)}"
    shm = [v for v in vols.values()
           if (v.get("emptyDir") or {}).get("medium") == "Memory"]
    assert shm and shm[0]["emptyDir"].get("sizeLimit") == "2Gi", (
        f"C02 AC2: no /dev/shm emptyDir Memory 2Gi among {sorted(vols)}"
    )
    pvc_claims = {v.get("persistentVolumeClaim", {}).get("claimName") for v in vols.values()}
    assert "llama-swap" in pvc_claims, (
        f"C02 AC2: the models volume must reuse the shared llama-swap claim, claims: {pvc_claims} "
        "(the 113.6 GiB .rad stages there; do-not-delete GGUF warning mirrors vllm 542-552)"
    )
    # Mount polarity: serve reads /models read-only; the init writes it.
    serve_mounts = {m["mountPath"]: m for m in R.serve_container(R.deployment(docs)).get("volumeMounts", [])}
    init_mounts = {m["mountPath"]: m for m in R.fetch_init(R.deployment(docs)).get("volumeMounts", [])}
    assert serve_mounts.get("/models", {}).get("readOnly") is True, (
        f"C02 AC2: serve /models mount {serve_mounts.get('/models')} — must be READ-ONLY "
        "(advancedMounts: serve RO, fetch RW)"
    )
    assert init_mounts.get("/models") and not init_mounts["/models"].get("readOnly"), (
        f"C02 AC2: fetch-init /models mount {init_mounts.get('/models')} — staging needs WRITE"
    )
    assert "/dev/shm" in serve_mounts, "C02 AC2: /dev/shm not mounted into the serve container"


@helm_skip
def test_ac2_no_rocr_hip_env():
    """The named pool selects the card; the plugin injects devices and sets
    NO env — host enumeration is irrelevant inside the container (C02
    absence-law: NO ROCR/HIP env, do not copy charts/vllm 307/310)."""
    docs, _ = R.render(service=False)
    deploy = R.deployment(docs)
    for c in R.pod_spec(deploy).get("containers", []) + R.pod_spec(deploy).get("initContainers", []):
        leaked = sorted(set(R.env_map(c)) & set(R.ABSENT_ENV))
        assert not leaked, f"C02 AC2: {c['name']} carries {leaked} — named pools make host enumeration illegal here"


# --- AC2 + C11: the staging init, PER LANE (the C03 carrier move) -----------------
# The fetch scripts live in the lane blocks now (each script names its own pack),
# so every staging-shape/grammar/checksum leg runs against BOTH live renders:
# D27's law guards both radiance gates, and a parse leg that reads only one
# render leaves the sibling script unparsed — the fork class gotcha 11 names.
# The image + digest + applet premise stay chart-side (mechanism), read from
# whichever render (identical bytes there).

# [AD-437 C01 ruling (a): the staging-init shape legs retarget to two surviving
# real-pack lanes (the flash pair, fn pack) — fn/q27 retired with their drops.]
_STAGING_LANES = {
    "flash-tp1": (lambda: R.render_lane(R.FLASH_TP1_APP_NAME), R.PACK_LFS_SHA, R.PACK_REPO),
    "flash-tp2": (lambda: R.render_lane(R.LONGCTX_APP_NAME), R.PACK_LFS_SHA, R.PACK_REPO),
}


@helm_skip
@pytest.mark.parametrize("lane", sorted(_STAGING_LANES))
def test_ac2_staging_init_shape(lane):
    """D10 staging contract, per live lane (D35 carrier move: the script FORM
    rides the chart-owned configMap now, so the parse runs on the rendered
    script — which carries THIS lane's substituted scalars): the radiance-fetch
    init stages the ungated HF pack by curl-resume onto the shared claim with
    the `.staged-<lfs-sha>` marker (vllm setup-init idiom), loud-failing at
    container start; the init image is the pinned curl staging image OR the
    engine image — nothing else (a third image smuggles a build story this
    ticket does not own)."""
    render, lfs_sha, pack_repo = _STAGING_LANES[lane]
    docs, _ = render()
    init, body = _staging_script(lane)
    assert body, f"C02/D10 [{lane}]: the rendered fetch script is empty"
    assert f".staged-{lfs_sha[:8]}" in body or (
        ".staged-" in body and lfs_sha in body
    ) or (".staged-" in body and any(ln.count("$") >= 1 for ln in body.splitlines() if ".staged-" in ln)), (
        f"C02/D10 [{lane}]: no .staged-<lfs-sha> marker (literal, full-sha, or $-interpolated — the vllm "
        "marker law) in the staging script"
    )
    assert lfs_sha in body or lfs_sha[:8] in body, (
        f"C02/D10 [{lane}]: the staging script never names the pack lfs sha {lfs_sha[:8]}… — the marker IS "
        "the landed-file provenance (C06 step 4 sha256sums against it)"
    )
    assert f"{pack_repo}/resolve" in body or "huggingface.co" in body, (
        "C02/D10: no HF resolve URL for the ungated pack — staging reads the ledgered repo "
        f"{pack_repo}"
    )
    assert "curl" in body.lower() or "curl" in str(init.get("image", "")).lower(), (
        "C02/D10: curl-resume staging is the ruled mechanism (the resume flag is what survives "
        "an interrupted 113.6 GiB fetch)"
    )
    image = str(init.get("image", ""))
    assert image.startswith(("docker.io/curlimages/curl", "curlimages/curl", R.IMAGE_REPO)), (
        f"C02/D10 [{lane}]: init image {image!r} must be the pinned curl staging image or the engine "
        "image (the chunk's two sanctioned shapes)"
    )
    if "curlimages" in image:
        values_text = R.CHART_DIR.joinpath("values.yaml").read_text()
        assert "renovate: datasource=docker depName=" in values_text, (
            "C02: the curl staging image is pinned without its renovate docker comment"
        )


# --- C11: applet-family + checksum-GRAMMAR legs (D27; §D3b) ---------------------


def _staging_script(lane):
    """(init_container, script_text) — one live lane's parse anchor. D35 moved
    the script body out of the init command into the chart-owned configMap, so
    the anchor is the rendered ConfigMap script (with the lane's scalars
    substituted); the command must be the invocation of that script. The legs
    refuse to go vacuous when the shape moves (C11 law) — a missing carrier or
    an inline body fails loudly here, naming C03 round 2."""
    render, _sha, _repo = _STAGING_LANES[lane]
    docs, _ = render()
    return R.fetch_script_and_init(docs)


@helm_skip
@pytest.mark.parametrize("lane", sorted(_STAGING_LANES))
def test_ac2_staging_image_identity_pinned_and_digest_ledged(lane):
    """C11 AC4.1/AC4.3 image-identity gate: the grammar law's premise is the
    init image's applet FAMILY. The repo must stay inside the BusyBox-family
    set AND the family must be PINNED, not inferred from a floating tag — a
    64-hex digest-ledger comment beside the init image block (repo D2
    posture; seed = the live imageID 3fb7e13e…, §D3b.1). If someone swaps to
    a GNU-family image, THIS leg reddens and forces the re-ruling of the
    grammar ban (AC1's equality survives both families — the swap is then
    allowed only with the premise pinned anew; the ban leg refuses to
    silently pass on a swapped family).

    Honest split: the family half is GREEN today (curlimages/curl is in the
    set); the digest-ledger half is DESIGNED-RED until dev adds the one
    comment line (AC4.3). The leg reads the init CONTAINER and the chart
    values only — under D35 the image premise rides the container while the
    script FORM rides the configMap, and a carrier absence must not hide a
    family swap."""
    render, _sha, _repo = _STAGING_LANES[lane]
    docs, _ = render()
    init = R.fetch_init(R.deployment(docs))
    image = str(init.get("image", ""))
    repo = image.rsplit(":", 1)[0]
    assert repo in R.BUSYBOX_FAMILY_REPOS, (
        f"C11 premise-pin [{lane}]: init image repo {repo!r} left the BusyBox-family set {R.BUSYBOX_FAMILY_REPOS} "
        "— the option-grammar law below must be re-ruled against the new family, not pass vacuously"
    )
    lines = R.chart_values_text().splitlines()
    idx = [i for i, ln in enumerate(lines) if R.BUSYBOX_FAMILY_REPOS[0] in ln and "repository" in ln]
    assert idx, "C11 AC4.3: the curl staging image block vanished from values.yaml"
    # flattened window join (the str.join-of-lists class, 12.6 law applies to itself)
    window = " ".join(ln for i in idx for ln in lines[max(0, i - 6):i + 14])
    assert re.search(re.escape(R.INIT_IMAGE_ID_SEED) + r"[0-9a-f]{48}", window), (
        f"C11 AC4.3 (DESIGNED-RED): no 64-hex digest ledger comment seeded {R.INIT_IMAGE_ID_SEED} "
        "beside the init image — the applet set the grammar law guards must be PINNED (repo D2 "
        "tag+digest-in-comment posture); dev adds the ledger line naming the live imageID"
    )


@helm_skip
@pytest.mark.parametrize("lane", sorted(_STAGING_LANES))
def test_ac2_staging_grammar_matches_the_init_image_applets(lane):
    """C11 AC4.1 grammar ban — per live lane (both scripts are lane-owned now,
    D27 law is each gate's own):
    inside a BusyBox-family image, GNU LONG options die at option parse
    (getopt32 "^" "scwbt" short-only, md5_sha1_sum.c; live banner v1.37.0
    bracketed by 1_36_1<->master byte-identity) → exit 1 → set -e → marker
    unreachable → CrashLoop (§D3b/D27). Therefore: NO `--…` long option on
    any hash-applet line; NO lone -s/-w (BusyBox-only quiet/warn — GNU has
    no short -s, its own FIXME says so); NO -c without an explicit operand
    (GNU stdin-implicit asymmetry half-dies). D27's rejected forms
    (--check/--status/-cs/-c -s) are asserted absent outright: nobody may
    'fix' the gate into either family's exclusive shape.

    Parse-based (rendered script lines), never a whole-file grep — vocabulary
    legs are exactly what failed to catch this defect for four review rounds.
    Runtime end-to-end proof belongs to CI/on-target (AC6 receipt walk) — this
    repo has no docker daemon in agent sessions; what CAN be proven offline —
    image family + option grammar — is proven here."""
    import re as _re

    init, script = _staging_script(lane)
    repo = str(init.get("image", "")).rsplit(":", 1)[0]
    if repo not in R.BUSYBOX_FAMILY_REPOS:
        pytest.fail(
            f"C11 [{lane}]: init repo {repo!r} is off the family set — the identity gate leg owns that "
            "swap; the grammar ban refuses to pass vacuously on an unruled premise"
        )
    problems = []
    for ln in script.splitlines():
        if not R.HASH_APPLET_RE.search(ln):
            continue
        stripped = ln.strip()
        if _re.search(r"--[A-Za-z-]+", stripped):
            problems.append(("GNU long option dies in BusyBox (exit 1 → no marker)", stripped))
        if _re.search(r"(?<!\S)-[sw](?![a-zA-Z])", stripped) and "-c" not in stripped:
            problems.append(("BusyBox-only short -s/-w without -c (GNU has no short -s)", stripped))
        for bad_form in R.REJECTED_GATE_FORMS:
            if bad_form in stripped:
                problems.append((f"rejected D27 shape {bad_form!r}", stripped))
        if _re.search(r"(?<!\S)-c(?=\s|$)", stripped) and not _re.search(r"-c[ \t]+[^ \t-]", stripped):
            problems.append(("-c without an explicit operand (GNU implicit-stdin asymmetry)", stripped))
    assert not problems, (
        f"C11 AC1/§D3b/D27 [{lane}]: checksum-gate grammar vs the pinned BusyBox image family —\n  "
        + "\n  ".join(f"{why}: {line}" for why, line in problems[:6])
        + "\nPortable AC1 shape: compute + shell equality, touch marker AFTER the guard."
    )


@helm_skip
@pytest.mark.parametrize("lane", sorted(_STAGING_LANES))
def test_ac2_staging_checksum_gate_is_the_portable_equality(lane):
    """C11 AC4.1 positive arms — the ONE replacement shape, per live lane
    (green only when the lane's script lands AC1 verbatim): the equality gate computes via
    `sha256sum "$PACK" | cut -d' ' -f1` (the two-space output form both
    families print), tests [ "$actual" != "$LFS_SHA" ], echoes MISMATCH
    naming BOTH expected= and actual=, exits non-zero, and `touch "$MARKER"`
    sits AFTER the guard — marker-unreachable-on-failure asserted as
    RENDER-SHAPE ordering. Missing/partial file needs no extra guard: the
    applet's error goes to stderr, the pipeline's stdout is empty, and an
    empty actual can never equal the 64-hex ledger value (loud MISMATCH) —
    the D27 adjudication. Loud-failure EXECUTION is CI/on-target territory
    (no docker daemon here — stated honestly, not faked); the render-order
    assertions below are the offline share of it."""
    _init, script = _staging_script(lane)
    lines = script.splitlines()
    def _has_all(tokens, line):
        return all(tok in line for tok in tokens)

    eq_line = next((ln for ln in lines if _has_all(R.EQ_GATE_TOKENS, ln)), None)
    assert eq_line is not None, (
        f"C11 AC1: no compute line {' '.join(R.EQ_GATE_TOKENS)!r} in the staging script — "
        "the equality gate is absent (this is the live CrashLoop shape)"
    )
    neq_line = next((ln for ln in lines if _has_all(R.NEQ_TEST_TOKENS, ln) and ln.strip().startswith("if")), None)
    assert neq_line is not None, (
        'C11 AC1: no [ "$actual" != "$LFS_SHA" ] test — the gate cannot fail loudly without it'
    )
    echo_line = next((ln for ln in lines if _has_all(R.MISMATCH_ECHO_TOKENS, ln)), None)
    assert echo_line is not None, (
        "C11 AC1: the MISMATCH echo must name BOTH expected= and actual= on ONE line — the "
        "owner-facing digests-on-one-line requirement (D27; -c - rejected for exactly this)"
    )
    idx = {ln: i for i, ln in enumerate(lines)}
    touch_i = next((i for i, ln in enumerate(lines) if 'touch "$MARKER"' in ln), None)
    assert touch_i is not None, "C02/C11: touch $MARKER vanished (success artifact must survive)"
    exit_i = next((i for i, ln in enumerate(lines) if "exit 1" in ln and i > idx[neq_line]), None)
    assert exit_i is not None, "C11 AC1: no `exit 1` after the mismatch test — set -e alone is not the guard"
    assert exit_i < touch_i, (
        "C11 AC1 loud-failure shape: exit-1 must PRECEDE touch — on mismatch the marker stays "
        "unreachable (the CrashLoop-without-marker class returns otherwise)"
    )
    curl_line = next((ln for ln in lines if ln.strip().startswith("curl ")), None)
    assert curl_line is not None and "--continue-at -" in curl_line and \
        '-output "$PACK"' in curl_line, (
        "C11 AC1 invariants: the curl download part is BYTE-UNCHANGED — resume no-op is proven, "
        "flag churn is out of contract (§D3.6: the failure was never a timeout)"
    )


# --- AC6: sentinel-free renders ----------------------------------------------------


@helm_skip
def test_ac6_chart_default_render_is_sentinel_free():
    docs, raw = R.render(service=False)
    assert "OVERRIDE_" not in raw, (
        f"C02 AC6: the chart-default render leaks sentinels: {[ln for ln in raw.splitlines() if 'OVERRIDE_' in ln][:3]}"
    )


@c04_wiring
@helm_skip
def test_ac6_service_level_render_is_sentinel_free():
    """AC6 + the radiance workflow's second leg, run early here: the extracted
    radiance: service subtree overlays cleanly and the render stays clean
    (D8: no bitwardenIds leg to wake a secret template)."""
    docs, raw = R.render(release=R.FN_RELEASE, service=True)
    assert "OVERRIDE_" not in raw, (
        f"C04 AC7: the service-level render leaks sentinels: {[ln for ln in raw.splitlines() if 'OVERRIDE_' in ln][:3]}"
    )


@helm_skip
def test_reloader_annotation_absent():
    """C02: reloader annotation OFF, and it stays off under D35. C02 shipped
    configless; C03 round 2 mounts the init script via ConfigMap, and the
    designed roll path for that carrier is the checksum/configMaps annotation
    moving the template under the Recreate strategy — the serve container
    consumes no ConfigMap, so a stakater reloader here would reload nothing
    and its presence would be drift either way."""
    docs, _ = R.render(service=False)
    ann = (R.deployment(docs)["spec"]["template"].get("metadata") or {}).get("annotations") or {}
    assert not [k for k in ann if "reloader.stakater.com" in k], f"C02: reloader annotations present: {ann}"


@helm_skip
def test_main_container_now_invokes_the_wrapper_and_carries_no_args():
    """C09 AC5's witness, INVERTED by owner ruling D43 (2026-11-22), history
    intact: the era leg banned a command key because the image's own
    Entrypoint ["radiance"] (EXPLORE §D1.5, registry-verified at the pinned
    digest 6fb0e99b…) made args-only safe. D43 removes the args the entrypoint
    consumed — the serve container must now INVOKE the chart-owned compose
    wrapper, exactly like the init container invokes fetch.sh (ConfigMap files
    mount 0644: the command is a shell + the mounted path, never a body). The
    §D1.5 law survives INSIDE the wrapper: the bare-name exec receipt is proved
    by the sandbox probe (test_c03_generic_shell), which fails if the wrapper
    ever re-paths the engine. Designed-red naming dev round 3 until the chart
    command lands."""
    docs, _ = R.render(service=False)
    ctr = R.serve_container(R.deployment(docs))
    command = ctr.get("command") or []
    assert command and all(isinstance(t, str) for t in command), (
        f"D43 §D1.6-inverted: the radiance serve container carries no wrapper invocation "
        f"(command={command!r}) — with the args ruled out of the render, a command-less "
        "container boots the ENTRYPOINT with an EMPTY argv; designed-red naming dev round 3"
    )
    assert not any("\n" in t for t in command), (
        "D43: the serve command embeds a script body — invocation only, the FORM is the "
        "mounted carrier (the D35 init law, serve side)"
    )
    assert "args" not in ctr, (
        "D43: the serve container still renders an args key — the vector moved into the "
        "wrapper's composition; whatever remains here is a second argv source"
    )


# =============================================================================
# cf-161 C06 — the caps SPEC witness over every release, the securityContext
# 0-diff guard, and the note-consistency / decoupling / no-effectiveness legs
# (chunks/C06.md Tests). The caps leg asserts the SPEC (drop/add) and nothing
# more: the ruled rlimit raise is a NODE drop-in the owner executes (D18/R2),
# no PodSpec field sets RLIMIT_MEMLOCK, and no leg, note or message may imply
# IPC_LOCK makes mlock work in this pod shape (RESEARCH R2.8). These legs
# pass before AND after the owner's drop-in — they read the SPEC and the
# print, never the host rlimit — which is the point.
# =============================================================================

import yaml as _yaml  # noqa: E402

MEMLOCK_TOKENS = ("mlocks", "IPC_LOCK", "RLIMIT_MEMLOCK")

# The SHIPPED securityContext maps, pinned byte-for-byte at C06 test
# authoring (values.yaml :374-410 / :507-521 / :579-586 as rendered). C06
# ships NO rlimit or capability change; any edit to these values reddens the
# guard below (AC2's 0-diff law expressed as a rendered-equality, not a git
# diff, so it holds for every later session too).
PIN_POD_SC = {
    "fsGroup": 65532, "fsGroupChangePolicy": "OnRootMismatch",
    "runAsGroup": 65532, "runAsUser": 65532,
    "seccompProfile": {"type": "Unconfined"}, "supplementalGroups": [486],
}
PIN_SERVE_SC = {
    "allowPrivilegeEscalation": False,
    "capabilities": {"add": ["IPC_LOCK"], "drop": ["ALL"]},
}
PIN_INIT_SC = {
    "allowPrivilegeEscalation": False,
    "capabilities": {"drop": ["ALL"]},
}

BLAST_RADIUS = ("this container securityContext lives in the chart FORM, so any edit "
                "lands on every release the chart renders and every pod template they have")


def _lane_docs(name: str):
    if name == "radiance":
        return R.render(service=False)[0]
    if name == R.Q27_APP_NAME:
        return R.render_q27()[0]
    return R.render_lane(name)[0]


def _caps_diags(lane: str, sc: dict, *, serve: bool) -> list[str]:
    """The SPEC-only caps check — the planted-removal tooth runs the planted
    map through this same function, so the tooth and the leg cannot drift."""
    diags = []
    caps = sc.get("capabilities") or {}
    if caps.get("drop") != ["ALL"]:
        diags.append(f"{lane}: capabilities.drop is {caps.get('drop')}, want exactly [ALL] — "
                     f"{BLAST_RADIUS}")
    add = caps.get("add") or []
    if serve and "IPC_LOCK" not in add:
        diags.append(f"{lane}: capabilities.add {add} lacks IPC_LOCK (the SPEC the owner's "
                     f"node receipt rides) — {BLAST_RADIUS}")
    if not serve and add:
        diags.append(f"{lane}: the fetch init carries capabilities.add {add} — the init is "
                     f"the unprivileged staging shape; {BLAST_RADIUS}")
    return diags


@pytest.mark.parametrize("lane", list(R.ALL_LANE_NAMES))
@helm_skip
def test_c06_caps_spec_witness_reaches_every_release(lane):
    """C06 AC1: the witness runs for EVERY release the chart renders (five
    today, SEVEN once C03/C04 land — ALL_LANE_NAMES is the registry, so the
    parameterization grows with the fleet and no lane can hide). Serve
    container: drop ALL + IPC_LOCK + no escalation; fetch init: drop ALL and
    NO add. SPEC only — never an effectiveness claim."""
    docs = _lane_docs(lane)
    dep = R.deployment(docs)
    diags = _caps_diags(lane, (R.serve_container(dep).get("securityContext") or {}), serve=True)
    diags += _caps_diags(lane, (R.fetch_init(dep).get("securityContext") or {}), serve=False)
    diags += [f"{lane}: serve allowPrivilegeEscalation must be false"
              for sc in [R.serve_container(dep).get("securityContext") or {}]
              if sc.get("allowPrivilegeEscalation") is not False]
    assert not diags, "cf-161 C06 caps witness:\n  " + "\n  ".join(diags)


def test_c06_planted_cap_removal_reddens_naming_the_lane():
    """AC1's teeth: dropping IPC_LOCK from a copy of the shipped serve caps
    reddens naming the lane, and the message carries the blast-radius
    sentence (the FORM is shared — this is not one lane's edit)."""
    planted = _yaml.safe_load(_yaml.safe_dump(PIN_SERVE_SC))
    planted["capabilities"]["add"] = []
    diags = _caps_diags("radiance-plant", planted, serve=True)
    assert diags and "radiance-plant" in diags[0] and "every release" in diags[0], \
        f"planted removal must name the lane and state the blast radius: {diags}"


@helm_skip
def test_c06_security_context_zero_diff_guard():
    """AC2: the rendered pod template's securityContext regions EQUAL the
    shipped constant maps — this chunk (and this run) carries no rlimit or
    capability change; the guard holds for every later edit too, and a prose-
    only COMMENT change inside the block cannot trip it (the VALUES are the
    law, the commit message carries any prose diff — C06 Notes (b))."""
    docs = _lane_docs("radiance")
    dep = R.deployment(docs)
    pod_sc = R.pod_spec(dep).get("securityContext") or {}
    serve_sc = R.serve_container(dep).get("securityContext") or {}
    init_sc = R.fetch_init(dep).get("securityContext") or {}
    assert pod_sc == PIN_POD_SC, f"C06 AC2: pod securityContext moved from the shipped bytes:\n{_yaml.safe_dump(pod_sc)}"
    assert serve_sc == PIN_SERVE_SC, f"C06 AC2: serve securityContext moved:\n{_yaml.safe_dump(serve_sc)}"
    assert init_sc == PIN_INIT_SC, f"C06 AC2: init securityContext moved:\n{_yaml.safe_dump(init_sc)}"


HOST_TUNING_NOTE = R.REPO_ROOT / ".agents" / "notes" / "radiance-host-tuning.md"
ON_TARGET_NOTE = R.REPO_ROOT / ".agents" / "notes" / "radiance-on-target-acceptance.md"
ROSTER_NOTE = R.REPO_ROOT / ".agents" / "notes" / "radiance-multi-instance-roster.md"


def _flat(p):
    return re.sub(r"\s+", " ", p.read_text())


def test_c06_note_states_the_settled_chain_and_the_seven_lanes():
    """AC3/AC4: the touched note paragraphs carry the settled chain and the
    three claims — (i) no PodSpec field sets RLIMIT_MEMLOCK, (ii) the
    capability ships and is live-verified, (iii) the raise is a NODE drop-in
    the owner executes with a full-node pod roll — and the note says the
    host mirror admits with mlocks = false (why boot and capacity math stay
    memlock-free, AC6's note half). AC4's fleet half: the roster note names
    every release the chart renders (five today, seven from C03/C04 — the
    same registry-driven growth, no lane-count literal here).
    Designed-red until C06 rewrites §2 and C03/C04 grow the roster."""
    tuning = _flat(HOST_TUNING_NOTE)
    missing = []
    if not re.search(r"(?i)no PodSpec field[^.]{0,80}RLIMIT_MEMLOCK|RLIMIT_MEMLOCK[^.]{0,80}(no|not)[^.]{0,40}(PodSpec|chart|pod)", tuning):
        missing.append("claim (i): no PodSpec field sets RLIMIT_MEMLOCK")
    if not re.search(r"(?i)(IPC_LOCK|capabilit[^.]{0,30})[^.]{0,120}(live[- ]verif|shipped|ships)", tuning):
        missing.append("claim (ii): the capability ships and is live-verified")
    if not re.search(r"(?i)drop[- ]in[^.]{0,160}(owner|rolls every pod|full[- ]node)", tuning):
        missing.append("claim (iii): the raise is a node drop-in, owner-executed, full-node roll")
    if not re.search(r"(?i)mlocks\s*=\s*false|mlocks = false", tuning):
        missing.append("the mlocks=false admission (why boot and capacity are memlock-free)")
    assert not missing, "cf-161 C06 note contract (designed-red naming C06-dev):\n  " + "\n  ".join(missing)
    roster = _flat(ROSTER_NOTE)
    absent = [lane for lane in R.ALL_LANE_NAMES if lane not in roster]
    assert not absent, f"C06 AC4: the roster note never names {absent} (registry-driven, no lane-count literal)"


def test_c06_no_effectiveness_claim_anywhere_touched():
    """AC7: no touched surface may assert or imply 'IPC_LOCK ⇒ mlock works'
    or 'no host drop-in needed' FOR THE SWAP-LOCK. The kernel-rule sentence
    stays legal (true-as-a-rule, inert in this pod shape per C06 §(a)), and
    the card-pin 'no drop-in needed' stays legal (it is right for the card
    pin); only the swap-lock scoping is refused. Today's on-target note still
    carries the retired inference — designed-red naming C06."""
    diags = []
    for path in (HOST_TUNING_NOTE, ON_TARGET_NOTE):
        text = _flat(path)
        for sentence in re.split(r"(?<=[.;])\s+", text):
            if re.search(r"(?i)ipc_lock[^.]{0,120}(mlock[^.]{0,30}works|makes[^.]{0,20}mlock[^.]{0,20}work)", sentence):
                diags.append(f"{path.name}: effectiveness claim: {sentence[:140]!r}")
        # The window, not just the sentence: the retired inference today reads
        # "Posture: no drop-in needed." with LimitMEMLOCK discussion on both
        # sides — a sentence-bounded grep would miss it. A no-drop-in-needed
        # phrase whose neighborhood discusses the locked-memory/swap-lock
        # question is the refused inference; C06's rewrite drops it (the
        # card-pin correctness is kept in words that do not need the phrase).
        for m in re.finditer(r"(?i)no[^.]{0,20}drop[- ]in[^.]{0,20}(needed|required)", text):
            window = text[max(0, m.start() - 260): m.end() + 260]
            if re.search(r"(?i)memlock|locked memory|io_uring|swap", window):
                diags.append(f"{path.name}: swap-lock 'no drop-in needed' inference at "
                             f"offset {m.start()}: ...{window[max(0, len(window)//2 - 90):len(window)//2 + 90]!r}")
    notes_txt = (R.REPO_ROOT / "charts" / "radiance" / "templates" / "NOTES.txt").read_text()
    assert "no drop-in needed" not in notes_txt.lower(), "NOTES.txt carries the retired inference"
    assert not diags, "cf-161 C06 AC7 (no effectiveness claims):\n  " + "\n  ".join(diags)


def test_c06_decoupling_no_memlock_condition_in_the_lane_surfaces():
    """AC6, the machine-visible half: no DATA surface a lane ships through —
    neither lane's values subtree nor its catalog rows — reads
    mlocks/IPC_LOCK/RLIMIT_MEMLOCK. The receipt gate REPORTS the pin line
    (C05) and the notes DISCUSS it; the lanes' own data never conditions on
    it. Green today and must stay green: this is the proof the drop-in route
    does not leak conditions into lane data."""
    doc = _yaml.safe_load(R.SERVICE_VALUES.read_text())
    blobs = {}
    for lane in R.ALL_LANE_NAMES:
        if lane in doc:
            blobs[f"values:{lane}"] = _yaml.safe_dump(doc[lane])
    rows = R.catalog_rows()
    blobs["catalog:radiance-family"] = _yaml.safe_dump(
        {k: v for k, v in rows.items() if "radiance" in k})
    offenders = [f"{name} carries {token!r}"
                 for name, blob in blobs.items()
                 for token in MEMLOCK_TOKENS if token in blob]
    assert not offenders, f"C06 AC6 decoupling broken: {offenders}"
