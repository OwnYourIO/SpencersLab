# cf-143 C02 — the cross-chart GPU name identity (chunks/C02.md Tests bullet
# 5; AC4; re-pointed by the C08 T-B amendment to the D24 renamed pool). The
# ruling in two needles: radiance claims the R9700 pool — since D24 the
# PATCHED-TABLE name in the canonical constants block — and llama-swap's
# gpu-ai render claims the APU pool; the two pools are DISJOINT and each
# name equals what the amd-gpu ledger advertises for its device (7551/C0 ->
# the renamed pool via the patched amdgpu.ids ConfigMap; 1586 -> the
# unchanged APU name, §R6-Q1/§R7-Q2). The ledger in
# charts/amd-gpu/values.yaml is the single authority BOTH charts' suites
# read — no second copy of the names; every string resolves through the
# marked constants block (the one C08 edit site).
#
# Red posture (cf-144 C01 re-pin): the fn claim-COUNT legs go RED against
# today's TP1/claim-1 tree and green when the chart pair moves to "2"
# (shape A, OQ-A owner ruling); the NAME legs (ledger equality, disjointness)
# are TP2-inert and stay green — the pool string resolves through the
# canonical amd_gpu_testlib constants block, never needles here. Historical
# note kept for provenance: at the cf-143 C08 round these legs went red again
# on the D24 renamed-string flip until the T-B sweep landed them.
#
# Run per-directory: python3 -m pytest charts/radiance/tests -v

from __future__ import annotations

import re

import pytest

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)


@helm_skip
def test_radiance_claim_equals_the_ledger_r9700_pool():
    """AC4: the rendered claim string == the pool the vendored plugin
    advertises for the R9700 (7551/C0) per its ledgered expected-names
    comment. cf-144 C01: the TP2 flip moves the COUNT — the pair is exactly
    the ledger pool at 2 in both maps (shape A, one pod two cards;
    P02/OQ-A owner ruling); the NAME leg (ledger equality) is TP2-inert.
    C03 carrier re-aim: the chart ships no claim, so the pair is read at the
    fn-BLOCK render — the same name set and arithmetic, new carrier."""
    ledger = R.amd_gpu_ledger_names()
    assert "7551" in ledger, (
        "C02 AC4: charts/amd-gpu/values.yaml ledger has no 7551 (R9700) row — the expected-"
        "names block is the cross-chart authority (C07 n4), the identity leg has nothing to read"
    )
    docs, _ = R.render(release=R.FN_RELEASE, service=True)   # gpu home (cf-160 C02)
    res = R.resources(R.serve_container(R.deployment(docs)))
    claims = {k for k in (res.get("requests") or {}) | (res.get("limits") or {}) if k.startswith("amd.com/")}
    assert claims == {R.GPU_CLAIM}, (
        f"C02 AC4: radiance GPU claims {claims}, want exactly {{{R.GPU_CLAIM!r}}} as the only "
        "amd.com/ key (Q9 named pool; TP2 moves the count, never the name set)"
    )
    want = {R.GPU_CLAIM: R.FN_GPU_CLAIM_COUNT}
    assert res.get("requests") == (res.get("requests") or {}) | want, (
        f"cf-144 C01 AC1: serve requests GPU pair {res.get('requests')} — want {want} "
        "(the TP2 claim of 2 must equal in requests)"
    )
    assert res.get("limits") == (res.get("limits") or {}) | want, (
        f"cf-144 C01 AC1: serve limits GPU pair {res.get('limits')} — want {want} "
        "(extended resource: requests == limits integer pair, Guaranteed law)"
    )
    assert R.GPU_CLAIM == f"amd.com/{ledger['7551']}", (
        f"C02 AC4: the claimed name {R.GPU_CLAIM!r} != the plugin ledger's 7551 pool "
        f"'amd.com/{ledger['7551']}' — the name that must exist on the node post-C07 is one string"
    )


@helm_skip
def test_pools_are_disjoint_and_llama_swap_owns_the_apu_name():
    """The owner ask verified repo-side, per-cluster under B1/D21: the APU
    pool name != radiance's (ledger disjointness), and the gpu-AI
    overlay-MERGED llama-swap render's main container claims EXACTLY the
    ledger's 1586 pool — while the gpu-cluster render claims NOTHING
    (cf-160 C01: the bare ADD retired by deletion; the gpu plugin flipped to
    product naming, the router rides the claim-less chart default).

    C02 landing-round re-pin (the arm the C07 landing round missed): the
    round-1 form grepped charts/llama-swap/values.yaml for a live
    `amd.com/gpu-8060s: 1` line — a shape owner B1 explicitly forbids
    (the flip is overlay-only, D21) and which stood MUTUALLY exclusive
    against the C07 naming-flip suite's chart-stays-bare bar; passing this
    arm would have re-reddened those two. Re-read at the res= level through
    the llama-swap testlib's own render (same pattern as the C07 rewrite),
    so both suites now assert the SAME per-cluster truth."""
    ledger = R.amd_gpu_ledger_names()
    assert "1586" in ledger, "C02 AC4: ledger has no 1586 (APU) row (see C07 n4)"
    assert ledger.get("1586") != ledger.get("7551"), (
        "C02/Q9: the two devices share a pool name — per-device NAMING is the ruling "
        f"({R.GPU_CLAIM} vs {R.APU_CLAIM})"
    )
    apu_name = f"amd.com/{ledger['1586']}"
    assert apu_name != R.GPU_CLAIM and apu_name == R.APU_CLAIM, (
        f"C02 AC4: the ledger's 1586 pool {apu_name!r} must equal this suite's APU constant "
        f"{R.APU_CLAIM!r} and differ from radiance's {R.GPU_CLAIM!r} (disjoint pools, one string each)"
    )
    # Render-level cross-chart read: the llama-swap testlib resolves its own
    # per-directory imports only when its dir is on sys.path (suites run
    # per-directory — the repo layout law; this arm is the sanctioned
    # cross-surface exception: the C02 cross-chart identity test is the
    # single needle joining the two charts' claims).
    import sys

    swap_tests = R.REPO_ROOT / "charts" / "llama-swap" / "tests"
    assert swap_tests.is_dir(), "C02 AC4: charts/llama-swap/tests missing — nothing to render against"
    if str(swap_tests) not in sys.path:
        sys.path.insert(0, str(swap_tests))
    import llama_swap_testlib as LS

    ls_ok, ls_reason = LS.helm_ready()
    if not ls_ok:
        pytest.skip(f"llama-swap render leg needs helm: {ls_reason}")

    def _main_limits(cluster: str) -> dict:
        docs = LS.render_docs(cluster)
        dep = next(d for d in docs
                   if d.get("kind") == "Deployment" and d.get("metadata", {}).get("name") == "llama-swap")
        main = next(c for c in dep["spec"]["template"]["spec"]["containers"] if c.get("name") == "main")
        return (main.get("resources") or {}).get("limits") or {}

    ai_limits = _main_limits("gpu-ai")
    assert ai_limits == {apu_name: 1}, (
        f"C02 AC4/D21: gpu-ai overlay-merged llama-swap limits are {ai_limits}, want exactly "
        f"{{{apu_name!r}: 1}} — the named-APU guarantee lives in the overlay, not the chart line"
    )
    gpu_limits = _main_limits("gpu")
    gpu_amd = sorted(k for k in gpu_limits if str(k).startswith("amd.com/"))
    assert not gpu_amd, (
        f"cf-160 C01 (re-pins the C02/D21 shield): gpu-cluster llama-swap main limits carry "
        f"{gpu_amd}, want NO amd.com/ claim — the bare ADD retired by block deletion and the gpu "
        "router schedules claim-less beside its relocated radiance lanes (a surviving bare claim "
        "is a Pending-forever pod on a node whose plugin no longer counts that name)"
    )


def _q27_docs_for_identity():
    docs, _raw = R.render_q27()
    return docs


@helm_skip
def test_c144_q27_claim_stays_one_under_the_tp2_flip():
    """cf-144 C01 AC2 (identity view): the chart pair moves to 2, the q27
    release must still render the GPU claim (the ledger pool, count 1) in BOTH
    maps — the truth now arrives OVERLAY-PINNED (P05: the subtree explicitly
    pins claim 1, because chart inheritance post-flip would strand q27 at 2
    and pod-swap law dies). The pair-exactness (cpu/memory) lives in
    test_q27_lane; this leg owns the claim name+count identity."""
    res = R.resources(R.serve_container(R.deployment(_q27_docs_for_identity())))
    # cf-161 C04 co-move (dated): the POOL this leg pins follows the per-lane
    # authority map — q27 repoints onto the W7900 pool (Q5/Q6 compute-and-go);
    # the count law this leg owns (overlay-pinned 1, both maps) is unchanged.
    # Designed-RED until the claim pair moves: the tree still authors r9700.
    want = {R.LANE_POOL_CLAIM[R.Q27_APP_NAME]: "1"}
    got_req = {k: v for k, v in (res.get("requests") or {}).items() if k.startswith("amd.com/")}
    got_lim = {k: v for k, v in (res.get("limits") or {}).items() if k.startswith("amd.com/")}
    assert got_req == want and got_lim == want, (
        f"cf-144 C01 AC2: q27 GPU claims requests={got_req} limits={got_lim}, want exactly "
        f"{want} in both maps — an overlay pin missing while the chart pair is 2 renders 2 "
        "(q27 Pending forever beside fn); the chart-vs-overlay proof is test_q27_lane's "
        "independence leg"
    )


@helm_skip
def test_c04_tp1_lanes_claim_the_w7900_pool():
    """cf-161 C04 AC2 (claim-name identity, Q5/Q6 compute-and-go): both
    repointed TP1 lanes — radiance-q27 and radiance-flash-tp1 — render EXACTLY
    {amd.com/gpu-w7900: "1"} in BOTH maps, and carry NO R9700 key. Designed-RED
    at authoring: the tree still authors both pairs on r9700 (the two claim
    pairs in services/gpu/prod/values.yaml are C04-dev's bytes). The count law
    is unchanged (one card, one claim); the other direction — a TP2 lane
    drifted onto W7900 — is refused by the sibling leg below."""
    for lane, docs in ((R.Q27_APP_NAME, _q27_docs_for_identity()),
                       (R.FLASH_TP1_APP_NAME, R.render_lane(R.FLASH_TP1_APP_NAME)[0])):
        res = R.resources(R.serve_container(R.deployment(docs)))
        want = {R.LANE_POOL_CLAIM[lane]: "1"}
        got_req = {k: v for k, v in (res.get("requests") or {}).items() if k.startswith("amd.com/")}
        got_lim = {k: v for k, v in (res.get("limits") or {}).items() if k.startswith("amd.com/")}
        assert got_req == want and got_lim == want, (
            f"cf-161 C04 AC2: {lane} renders GPU claims requests={got_req} limits={got_lim}, want "
            f"exactly {want} in both maps — the repoint of the TP1 lanes onto the W7900 pool has "
            "not landed (or moved only one map: the extended-resource pair must stay equal, "
            "Guaranteed law). The freed-R9700 arithmetic depends on BOTH pairs moving."
        )


@helm_skip
def test_c04_tp2_lanes_stay_on_the_r9700_pool():
    """cf-161 C04 AC2, the other direction: all three TP2 lanes — fn,
    radiance-q27-tp2, radiance-q27-i4r — still render exactly
    {amd.com/gpu-r9700: "2"}. GREEN today and it must stay green through C04:
    a TP2 lane moved to W7900 (or off the claim-2 card arithmetic) is exactly
    as forbidden as a TP1 left behind on r9700 — the single-card W7900 pool
    cannot host a TP2 lane at all, and the freed-two-cards story requires the
    TP2 tier to keep claiming the pair."""
    for lane in R.TP2_LANE_NAMES:
        if lane == "radiance":
            docs, _ = R.render(release=R.FN_RELEASE, service=True)
            count = R.FN_GPU_CLAIM_COUNT
        else:
            docs, _ = R.render_lane(lane)
            count = R.lane(lane)["claim"]
        res = R.resources(R.serve_container(R.deployment(docs)))
        want = {R.LANE_POOL_CLAIM[lane]: count}
        got_req = {k: v for k, v in (res.get("requests") or {}).items() if k.startswith("amd.com/")}
        got_lim = {k: v for k, v in (res.get("limits") or {}).items() if k.startswith("amd.com/")}
        assert got_req == want and got_lim == want, (
            f"cf-161 C04 AC2: TP2 lane {lane} renders requests={got_req} limits={got_lim}, want "
            f"exactly {want} — C04 repoints the TP1 lanes ONLY; a TP2 lane off the two-card "
            "r9700 claim is a Pending pod on a one-card pool or a broken card arithmetic."
        )


def test_c04_w7900_claim_equals_the_ledger_row():
    """cf-161 C04 AC2 (cross-chart parity, mirroring the 7551 leg above): the
    claimed W7900 name == the pool the vendored plugin's ledger advertises for
    device 7448 — ONE string, read from the same single authority, no second
    copy. Designed-RED at authoring: the ledger COMMENT row (7448 ...
    gpu-w7900, same-line form) is part of C04-dev's values edit; until it
    lands this suite has no pairing authority for the new pool. The three
    pools must also be pairwise disjoint — three devices, three pool names."""
    ledger = R.amd_gpu_ledger_names()
    assert "7448" in ledger, (
        "cf-161 C04 AC2: charts/amd-gpu/values.yaml ledger has no 7448 (W7900) row — the "
        "expected-names block is the cross-chart authority (n4 grammar); the W7900 claim has "
        "nothing to pair against until the row lands with the patched-table byte"
    )
    assert R.W7900_CLAIM == f"amd.com/{ledger['7448']}", (
        f"cf-161 C04 AC2: the claimed name {R.W7900_CLAIM!r} != the plugin ledger's 7448 pool "
        f"'amd.com/{ledger['7448']}' — the name that must exist on the node post-deploy is one string"
    )
    pools = {ledger["7448"], ledger["7551"], ledger["1586"]}
    assert len(pools) == 3, (
        f"cf-161 C04: the ledger pools {sorted(pools)} are not three disjoint names — per-device "
        "NAMING is the ruling (Q9/Q5); a collision merges two cards into one pool"
    )


@helm_skip
def test_bare_claim_absent_from_everything_this_chart_ships():
    """§R6-Q4-3: after the flip a stray bare amd.com/gpu claim anywhere
    becomes Pending-forever. Radiance ships none — and the string appears in
    this chart only inside comments explaining exactly that."""
    docs, raw = R.render(service=False)
    import yaml

    res_blob = yaml.safe_dump([R.resources(c) for c in
                               R.pod_spec(R.deployment(docs)).get("containers", [])
                               + R.pod_spec(R.deployment(docs)).get("initContainers", [])])
    assert f'"{R.GPU_CLAIM_BARE}":' not in res_blob and f"{R.GPU_CLAIM_BARE}:" not in res_blob, (
        "C02: a bare amd.com/gpu resource key rendered"
    )
    values_text = R.CHART_DIR.joinpath("values.yaml").read_text()
    bare_live = [ln for ln in values_text.splitlines()
                 if not ln.lstrip().startswith("#") and f"{R.GPU_CLAIM_BARE}:" in ln]
    assert not bare_live, (
        f"C02: live bare amd.com/gpu claim in charts/radiance/values.yaml: {bare_live}"
    )
    assert raw.count(R.GPU_CLAIM_BARE + ":") == 0, (
        "C02: rendered manifests carry a bare amd.com/gpu:"
    )


@helm_skip
def test_claim_line_carries_the_name_and_the_sanitizer_evidence_comment():
    """C08 T-B (amendment): the radiance claim pair must carry the CONSTANT
    name and sit under the comment the owner's '-1' intent needs — the name
    is the PATCHED amdgpu.ids table's sanitizer output for (7551, C0)
    (§R7-Q2's traced derivation + the code-constant prefix/domain), the pool
    holds exactly ONE device so the '-1' carries no scheduling meaning, and
    a further rename needs an upstream feature ask. C03 carrier re-aim: the
    pair lives in the fn roster block now, and dev moved the evidence comment
    (feature-ask sentence included) with it — the leg reads the BLOCK REGION,
    every requirement intact, nothing dropped. NOTES.txt (the rendered
    surface) carries the same name string."""
    text = R.lane_region_text("radiance")
    lines = text.splitlines()
    claim_lines = [i for i, ln in enumerate(lines)
                   if not ln.lstrip().startswith("#") and f"{R.GPU_CLAIM}:" in ln]
    assert len(claim_lines) >= 2, (
        f"C08 T-B: the radiance block claims the pool constant at {len(claim_lines)} live line(s), "
        "want the requests+limits pair (Guaranteed extended pair, equal)"
    )
    # Window reaches past the requests map: in the block layout the two claim
    # lines sit ~5 lines apart under one comment paragraph (the chart-era 14
    # measured a tighter pair; the evidence-in-place law the amendment rules
    # needs the WHOLE paragraph above each claim).
    for i in claim_lines:
        window = " ".join(ln.strip().lstrip("#").strip()
                          for ln in lines[max(0, i - 24):i])
        assert ("amdgpu.ids" in window or "table" in window.lower()) and \
            re.search(r"(?i)sanitiz|patched", window) and \
            re.search(r"(?i)one device|exactly one|-1[^\n]{0,60}(no scheduling|carries no)", window), (
            f"C08 T-B: the claim at region line {i+1} lacks the evidence comment (patched-table sanitizer "
            "provenance + the one-device '-1' explanation) the owner ruling requires in place"
        )
    assert re.search(r"(?i)upstream", text) and re.search(r"(?i)feature ask", text), (
        "C08 T-B: the 'renaming requires an upstream feature ask' sentence is absent from the "
        "radiance block (D24 records the recommended-optional filing; the comment stays true either way — "
        "C03 moved it here with the claim, it may not be dropped)"
    )
    notes = (R.CHART_DIR / "templates" / "NOTES.txt")
    assert notes.is_file(), "C02 scaffold: charts/radiance/templates/NOTES.txt missing"
    assert R.GPU_CLAIM in notes.read_text(), (
        f"C08 T-B: NOTES.txt (a rendered surface) still lacks the pool name constant — the T-B "
        "string move carries it (the T-E colon fix rides the same paragraph)"
    )
