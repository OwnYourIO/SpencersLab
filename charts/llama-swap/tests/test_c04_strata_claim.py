"""2026-11-feat-radiance-multi-instance C04 — strata's REAL claim, parked —
AMENDED by 2026-11-cf-160 C04 (2026-11-28): with the R9700s moved to the gpu
guest, strata goes APU-only. D17's claim half is SUPERSEDED: the
amd.com/gpu-r9700 pair retires by DELETION (valuesObject law — not a null) and
the 110Gi requests mirror that rode it returns to the chart's claim-less
packing default (64Gi request / 110Gi limit). Everything else stays
byte-identical: seven enable flags, replicas 0, the privileged + hostPath
runtime (b1), rocrVisibleDevices "0", the inner arenas (Q10: rungs stay
DEFINED, strix-only bootable), the peers hop (gpu-ai's router serves its own
strata ids locally — AC8).

Original era law kept where still true: every claim-shape leg runs through the
PROJECTION layer (cf-143 D26) — the ApplicationSet chain drops nulls before
helm sees them, so a helm-only proof blesses a shape production never renders.

Red state at handoff (designed): the claim-retirement legs are RED naming
cf-160 C04 (the gpu-ai overlay still carries the pair today). The KEEP-list
arms (privileged, both hostPaths, the rocr carriers, the seven flags) are
GREEN today and are the drift bars. The gpu-ai pool-claim absence (AC1) is
designed-red until C02 (radiance) AND C04 (strata) have both landed.

Run per-directory: python3 -m pytest charts/llama-swap/tests -v
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

import pytest
import yaml

import llama_swap_testlib as L
import strata_testlib as S

# The canonical name block (the one edit site; C01's rename lands there) — the
# cross-chart import idiom test_cf143_naming_flip.py already uses.
_amd_tests = Path(L.REPO_ROOT) / "charts" / "amd-gpu" / "tests"
if str(_amd_tests) not in sys.path:
    sys.path.insert(0, str(_amd_tests))
import amd_gpu_testlib as A  # noqa: E402

_ok, _reason = S.env_ready()
helm = pytest.mark.skipif(not _ok, reason=_reason)

GPU_AI = "gpu-ai"
GPU = "gpu"
OVERLAY = L.REPO_ROOT / "services" / "gpu-ai" / "prod" / "values.yaml"

# The chart claim-less packing defaults the retired pair falls back to
# (values.yaml ~1290/1351 — requests 64Gi, limits = the 110Gi cgroup ceiling).
CHART_REQ_MEMORY = str(((S.chart_values_dict().get("app-template") or {}).get("controllers", {})
                        .get("strata", {}).get("containers", {}).get("strata", {})
                        .get("resources", {}).get("requests", {}) or {}).get("memory"))
assert CHART_REQ_MEMORY == "64Gi", (
    "cf-160 C04: the chart claim-less requests.memory moved off 64Gi — re-read "
    "charts/llama-swap/values.yaml before trusting the retirement posture"
)


def _projection(cluster):
    docs, _raw, _rv = L.render_via_projection(cluster)
    return docs


def _strata_container(cluster=GPU_AI):
    return S.strata_container(_projection(cluster))


def _strata_resources(cluster=GPU_AI):
    res = _strata_container(cluster).get("resources", {})
    return res.get("requests") or {}, res.get("limits") or {}


def _claimless_posture_violations(res: dict) -> list:
    """The single predicate behind the posture legs (falsifier-proven): no
    amd.com/* key in either map, requests.memory at the chart default, limits
    at the ceiling. Takes a resources map so a planted mutant runs the SAME
    code the live render does (the §12.9 one-checker law coexistence uses)."""
    bad = []
    req, lim = res.get("requests") or {}, res.get("limits") or {}
    for name, m in (("requests", req), ("limits", lim)):
        claims = sorted(k for k in m if str(k).startswith("amd.com/"))
        if claims:
            bad.append(f"{name} carries GPU pool claim(s) {claims} — cf-160 C04: strata went "
                       "APU-only; the r9700 pair must be GONE (deletion, not null — D26)")
    if str(req.get("memory")) != CHART_REQ_MEMORY:
        bad.append(f"requests.memory {req.get('memory')!r} != the chart claim-less default "
                   f"{CHART_REQ_MEMORY!r} — the 110Gi mirror rode the retired claim")
    if str(lim.get("memory")) != S.STRATA_CGROUP_LIMIT:
        bad.append(f"limits.memory {lim.get('memory')!r} != the {S.STRATA_CGROUP_LIMIT} cgroup "
                   "ceiling — the retirement sheds the claim, not the envelope")
    return bad


def _overlay_strata_region() -> str:
    """The service file's strata region WITH comments (the laws this chunk ships
    are comment-carried, so a parsed read cannot see them)."""
    lines = OVERLAY.read_text().splitlines()
    hits = [i for i, ln in enumerate(lines) if re.match(r"^\s+strata:", ln)]
    assert hits, "no strata: controller in the gpu-ai llama-swap overlay"
    start = hits[0]
    top = start
    while top > 0 and (lines[top - 1].strip().startswith("#") or not lines[top - 1].strip()):
        top -= 1
    indent = len(lines[start]) - len(lines[start].lstrip())
    end = start + 1
    while end < len(lines):
        ln = lines[end]
        stripped = ln.strip()
        if stripped and (len(ln) - len(ln.lstrip())) <= indent and not stripped.startswith("#"):
            break
        end += 1
    return "\n".join(lines[top:end])


# --- AC1/AC2: the claim-less posture, at the projection layer --------------------


@helm
def test_c160_strata_drops_the_pool_claim_and_keeps_the_memory_defaults():
    """cf-160 C04 AC2 (supersedes the C04 AC1 'claims the pool in both maps'
    bar): the gpu-ai overlay-merged strata container carries NO amd.com/*
    claim in either map, requests.memory back to the chart default (64Gi) and
    limits at the 110Gi ceiling — the claim-less packing posture the chart
    ships for clusters without named-pool bookings."""
    req, lim = _strata_resources()
    bad = _claimless_posture_violations({"requests": req, "limits": lim})
    assert not bad, "cf-160 C04 AC1/AC2: " + "; ".join(bad)


def test_c160_strata_posture_falsifier_re_adds_the_claim_pair():
    """AC2's teeth (chunk Tests): re-adding the D17 pair to a copy of the live
    resources map must redden the predicate BY NAME — a posture bar nobody
    probes is decoration. No helm needed: the predicate is pure, the plant
    mirrors the projection-layer shape."""
    planted = {"requests": {"cpu": "8", "memory": CHART_REQ_MEMORY, A.R9700_CLAIM: 1},
               "limits": {"memory": S.STRATA_CGROUP_LIMIT, A.R9700_CLAIM: 1}}
    bad = _claimless_posture_violations(planted)
    assert any("GPU pool claim" in b for b in bad), (
        f"cf-160 C04 teeth: a re-added claim pair passed the predicate: {bad}"
    )
    skew = {"requests": {"cpu": "8", "memory": S.STRATA_CGROUP_LIMIT},
            "limits": {"memory": S.STRATA_CGROUP_LIMIT}}
    assert any("requests.memory" in b for b in _claimless_posture_violations(skew)), (
        "cf-160 C04 teeth: the surviving 110Gi requests mirror passed the predicate — "
        "the mirror half of D17 is not being retired"
    )


def test_c160_gpu_ai_values_carry_no_r9700_claim_anywhere():
    """cf-160 C04 AC1: with radiance gone (C02) and the strata pair deleted
    (C04), services/gpu-ai/prod/values.yaml names the R9700 pool ONLY in
    comments — zero live claim lines of that name. Text-level: a claim line
    is `amd.com/gpu-r9700:` with an integer (quoted or bare) at column-live
    code, comments exempt — the claim_grep idiom of the bash naming suite."""
    live = []
    for i, ln in enumerate(OVERLAY.read_text().splitlines(), 1):
        if re.match(r"^\s*amd\.com/gpu-r9700:\s*[\"']?[0-9]+[\"']?\s*(#.*)?$", ln) and not ln.lstrip().startswith("#"):
            live.append(f"{i}: {ln.strip()[:90]}")
    assert not live, (
        f"cf-160 C04 AC1: live amd.com/gpu-r9700 claim line(s) remain in the gpu-ai file: {live} — "
        "the radiance lanes left in C02 and strata's pair retires here; what stays is COMMENT history"
    )


# --- AC4: the parked, enabled, hostPath lane — everything NOT the claim --------


@helm
def test_c04_strata_parks_still_zero_replicas():
    """Era: 'parks in the same wave as the claim' (OQ-K). cf-160 C04: the
    claim left; the PARK stands — git renders replicas 0 for the APU-only
    lane (seven enable flags on, nobody flips them; Q10 keeps the rungs
    defined but only strix boots here)."""
    dep = S.strata_deployment(_projection(GPU_AI))
    got = dep.get("spec", {}).get("replicas")
    assert got == 0, (
        f"cf-160 C04 AC4: the gpu-ai strata Deployment renders replicas {got!r}, want 0 — the parked "
        "posture is unchanged by the claim retirement (a scale-up stays an owner act)"
    )


@helm
def test_c04_b1_runtime_posture_survives_the_claim():
    """C04 KEEP-list (b1, and the reason it is b1 and not b2): privileged, hostPath
    `/dev/kfd` + `/dev/dri` and the rocr carriers all stay. A claim buys SCHEDULING
    exclusivity only — the patched plugin mounts no `/dev/dri`, so a claim-only pod
    would have no render node at all (R-Q5). cf-160 C04 retires the SCHEDULING half
    and keeps this half untouched: a test that asks strata to LOSE these is a faulty
    test under the ticket and must be routed back to the test session, never
    complied with in code."""
    cont = _strata_container()
    pod = S.strata_pod(_projection(GPU_AI))
    sec = {**pod["spec"].get("securityContext", {}), **cont.get("securityContext", {})}
    assert sec.get("privileged") is True, (
        f"C04 KEEP: strata lost privileged (securityContext {sec}) — b1 keeps the device-access ruling's "
        "runtime half; neither the 2026-11-22 claim nor its cf-160 retirement touches it"
    )
    vols = {v.get("name"): v for v in pod["spec"].get("volumes", [])}
    hosts = {v["hostPath"]["path"] for v in vols.values() if "hostPath" in v}
    for dev in ("/dev/kfd", "/dev/dri"):
        assert dev in hosts, (
            f"C04 KEEP: the {dev} hostPath is gone ({sorted(hosts)}) — the claim never provided it: "
            "the patched plugin mounts /dev/kfd + /dev/vdi only, and llama.cpp needs /dev/dri (R-Q5)"
        )
    cfg = S.service_strata_overlay()
    blob = str(cfg)
    assert "rocrVisibleDevices" in blob, (
        "C04 KEEP: the rocrVisibleDevices carrier vanished — inside the pod, ROCr still enumerates host "
        "ordinals, so chip selection stays a container-leg decision no claim (or its retirement) can make"
    )


@helm
def test_c160_gpu_render_names_the_pool_only_in_radiance_releases():
    """cf-160 C04 AC3 corollary, GPU side: the pool name must appear on the gpu
    cluster (the relocated lanes claim it) but NEVER on the gpu llama-swap pod —
    the router is claim-less (C01) and a strata controller does not exist here.
    The gpu-ai render is the negative twin: zero r9700 claim lines anywhere."""
    _docs, raw, _rv = L.render_via_projection(GPU)
    for doc in _docs:
        if doc.get("kind") != "Deployment":
            continue
        name = (doc.get("metadata") or {}).get("name", "")
        blob = yaml.safe_dump(doc)
        has_claim = bool(re.search(r"amd\.com/gpu-r9700[\"']?:\s*[\"']?\d", blob))
        if name == "llama-swap":
            assert not has_claim, (
                f"cf-160 C01/C04: the gpu llama-swap Deployment claims the r9700 pool — the router is "
                "claim-less and would starve the fn TP2 lane (DECISIONS 2026-11-28)"
            )
        elif name.startswith("radiance"):
            assert has_claim, (
                f"cf-160 C02: the gpu {name} Deployment carries no r9700 claim — the relocated lane "
                "lost its pool booking (TP shape unenforced)"
            )
    ai_docs = _projection(GPU_AI)
    for doc in ai_docs:
        if doc.get("kind") != "Deployment":
            continue
        blob = yaml.safe_dump(doc)
        assert not re.search(r"amd\.com/gpu-r9700[\"']?:\s*[\"']?\d", blob), (
            f"cf-160 C04 AC1: the gpu-ai {doc.get('metadata', {}).get('name')} Deployment still books "
            "the r9700 pool — the retirement (C02 radiance + C04 strata) is incomplete at the render layer"
        )


# --- AC3: the prose, in both legs ----------------------------------------------


def test_c04_determinism_prose_states_both_legs():
    """C04 AC3: the corrected determinism prose has TWO legs and conflates neither —
    the SCHEDULER leg (allocations exclusive, a free single-card claim goes to the
    lowest-KFD-NodeId card, competing claim-1 pods stack by admission order) and the
    CONTAINER leg (hostPath sits outside plugin accounting; rocrVisibleDevices still
    governs chip hiding). The error class this catches is prose that says the claim
    pins which card the PROCESS uses."""
    region = _overlay_strata_region()
    flat = " ".join(region.split())
    assert re.search(r"(?i)scheduler|schedul", flat) and re.search(r"(?i)exclusiv|accounted", flat), (
        "C04 AC3: the strata overlay comment never states the SCHEDULER leg (the claim made strata an "
        "accounted claimant with exclusive allocations) — the superseded ruling stays READABLE under "
        "annotate-never-rewrite; deleting the prose is not the retirement"
    )
    assert re.search(r"(?i)rocrVisibleDevices|host ordinal", flat), (
        "C04 AC3: the CONTAINER leg is missing — hostPath enumeration sits outside plugin accounting and "
        "rocrVisibleDevices still decides which chip the process sees"
    )
    assert re.search(r"(?i)(claim[^.]{0,120}(does not|never)[^.]{0,80}(pin|choose|select)[^.]{0,60}card"
                     r"|does not pin which card)", flat), (
        "C04 AC3: the prose never says the claim pins WHO ELSE may schedule, not WHICH CARD the process "
        "uses — conflating the two legs is the contradiction this chunk exists to fix (RESEARCH C-contradictions)"
    )


def test_c04_supersession_annotation_on_the_2026_10_27_ruling():
    """C04 AC3 (annotate-never-rewrite): the dated 2026-10-27 device-access ruling is
    SUPERSEDED at its sites by dated annotations — the overlay's strata region carries
    the claim-added line AND (cf-160 C04) the claim-retired pointer.

    RE-ARMED in the test session after the C01 dev comment false-greened the first cut:
    a bare date token anywhere in a file is not a supersession (dev's naming comment at
    the chart carried 2026-11-22 for the pool rename and the HEAD text already said
    "either way"), so every arm below demands windowed CO-OCCURRENCE — the supersession
    vocabulary bound to both ruling dates / to the claim words — and the overlay arm is
    scoped to the strata region, not the file. cf-160 ADDS one bar: the strata region
    must carry the dated cf-160 pointer (DESIGNED RED until C04 lands the annotation —
    neither the supersession vocabulary nor the pointer is at the site today)."""
    region = " ".join(_overlay_strata_region().split())
    assert re.search(r"(?i)supersed", region), (
        "C04 AC3: the gpu-ai overlay's strata region carries no supersession annotation — D17 overturned the "
        "NO-CLAIM half of the 2026-10-27 device-access ruling and cf-160 C04 supersedes the CLAIM half back; "
        "the reversals must read at the site a future editor trusts (a date token alone does not count)"
    )
    for cite in ("2026-10-27", "2026-11-22"):
        assert cite in region, (
            f"C04 AC3: the strata region lost its {cite} citation — supersession is done by citation, never "
            "by deletion (annotate-never-rewrite: the annotation names both rulings)"
        )
    assert "cf-160" in region, (
        "cf-160 C04 AC3: the strata region carries no dated cf-160 pointer — the claim pair + 110Gi mirror "
        "retirement must read AT the site (APU-only posture; cards moved to gpu; rungs stay defined per Q10)"
    )
    assert re.search(r"(?i)(apu.only|str[ei]x)[^.]{0,200}(boot|only|rung)|(boot|rung)[^.]{0,200}(apu.only|str[ei]x)", region), (
        "cf-160 C04 AC3: the strata region never states the APU-only booting posture (strix rung) — the one "
        "fact a reader needs after the cards left the guest"
    )
    assert re.search(r"(?i)supersed[^.]{0,220}claim|claim[^.]{0,220}supersed", region), (
        "C04 AC3: no supersession sentence BINDS the claim change — D17 supersedes the no-claim half "
        "(claim for scheduling, privileged hostPath for runtime); an annotation that never names what moved "
        "is decoration"
    )
    chart = " ".join((L.REPO_ROOT / "charts" / "llama-swap" / "values.yaml").read_text().split())
    i = chart.lower().find("either way")
    assert i >= 0, (
        "C04: the privileged-hostPath 'either way' sentence left charts/llama-swap/values.yaml — D17 KEEPS the "
        "mounts; that sentence is the runtime-posture anchor and is annotated, never deleted"
    )
    window = chart[max(0, i - 300): i + 300].lower()
    assert ("d17" in window or "supersed" in window) and "claim" in window, (
        "C04 AC3: the 'either way' comment never cites the ruling that made mount-survival-under-claim law — it must "
        "carry D17 (or the supersession) AND the claim words within one window; the 2026-11-22 token naming wave "
        "dropped near this text is a NAMING date, not this ruling — that incidental satisfaction is exactly what "
        "this re-arm rejects"
    )


def test_c04_steady_state_table_has_one_home_and_the_runbook_sentence():
    """C04 AC3: the steady-state claim table lives in exactly ONE prose home (the plan's
    table rendered into the strata block comment) with the C06 roster note pointing at
    it — two copies drift. The MoE bring-up order (fn→0, pod gone, strata→1) must be
    stated where an operator reads it — cf-160 C04: on gpu-ai the order is MOOT (fn is
    gone) and survives only as annotated history, which the same needle reads."""
    region = _overlay_strata_region()
    flat = " ".join(region.split())
    assert re.search(r"(?i)steady.state|combination table", flat), (
        "C04 AC3: the strata block carries no steady-state/combination table (or pointer) — the arithmetic "
        "that made strata+fn dead is the reader's only defence against a manual scale-up that PENDINGs"
    )
    assert re.search(r"(?i)fn[^.]{0,40}0[^.]{0,60}strata[^.]{0,40}1|scale fn to 0", flat), (
        "C04 AC3: the MoE bring-up order (fn→0, wait for the pod to be gone, strata→1) is missing — cf-160 "
        "annotates it as moot-on-gpu-ai, it never deletes it"
    )


# --- AC4/AC5: receipts gate the UUID arm ---------------------------------------


def test_c04_no_blind_uuid_pin_without_the_r1_receipt():
    """C04 AC4/AC5 (D22, one-way provenance): the ROCR UUID arm is LIVE only if the
    owner's R1 paste (nonzero unique_ids) is recorded. A render that injects the two
    strata UUID prefixes while DECISIONS records no receipt is the silent-truncation
    failure mode R-Q2 describes: a zero unique_id renders `Invalid-UUID`, matches
    nothing, and the engine quietly sees no device."""
    chart = (L.REPO_ROOT / "charts" / "llama-swap" / "values.yaml").read_text()
    overlay = OVERLAY.read_text()
    uuids = ("f14f913b0a98ad15", "d34663795f09a76f")
    shipped = [u for u in uuids if u in chart or u in overlay]
    if not shipped:
        return  # ordinal posture — the recorded default when no paste lands
    decisions = next(
        (p for p in (L.REPO_ROOT / ".agents" / "plans" / "2026" / "2026-11-feat-radiance-multi-instance").glob("DECISIONS.md")),
        None,
    )
    text = decisions.read_text() if decisions else ""
    assert re.search(r"(?i)OQ-?R1|kfd/topology/nodes|unique_id", text), (
        f"C04 AC5: the UUID pins {shipped} shipped with no R1 receipt recorded in DECISIONS — a blind pin "
        "on a host whose unique_ids were never read is the Invalid-UUID silent-truncation class (D22)"
    )
