"""2026-11-feat-radiance-multi-instance C05 — the two RESTING lanes.

The gpu-ai roster grew `radiance-flash-tp1` (the cf-143 TP1 array, second
release, one card) and `radiance-q27-tp2` (the q27 array plus the TP2 pair,
both cards). Both rest at `replicas: 0`: git resting state, flipped only by an
owner scale act. cf-160 C02 re-homed the pair (with the whole fleet) to the gpu
roster — release names, values host and render steps re-aim; the fp8v4 sibling
lane in this file's parameterization stays gpu-ai-named until U-6.

Red state at handoff (designed): every roster/block/render/args leg is RED
against today's tree (neither block exists) and greens with C05-dev's wave.
The legs that stay GREEN now are the drift bars — the transcription sources
still resolve, the evidence files (test-session single sources) self-validate,
and the CI extraction idiom works before AND after the blocks land.

State update (D46, 2026-11-22): the two lane BLOCKS landed as C03 round-3
output and the args channel was retired by D43, so the block/render/composition
legs above are green; the standing designed reds are C05's own remaining scope
— the two charts: roster entries, the two peers entries, the two CI extraction
steps.

State update (2026-11-feat-radiance-fp8v4-lane D-16, 2026-11-24): a THIRD
resting lane joins this file's roster map — radiance-q27-fp8v4 (C03 lands its
block, so every NEW_LANE_NAMES-parameterized leg — roster/rest/peers/CI/render
— gains a designed-red param naming C03/C05 while the existing four lanes keep
their state; the seqs 5 move and the fp8_v4 dtype move live in the profile and
transcription legs below, not in the block shape). "the two RESTING lanes" in
the header is this file's parent-C05 provenance, kept as written.

cf-161 C03 re-freeze (2026-11-30, dated — the D-16 paragraph above stays as
history, its lane RETIRED not silently deleted): U-6's fp8v4 lane returns as
the rebased, gpu-homed radiance-q27-i4r — same TP2 geometry, the smaller-KV
input authored as RADIANCE_KV_CACHE_DTYPE=i4r (owner 2026-11-30: kv is passed
in like the model), seqs riding the shipped fallback 8 with NO authored line
(the D-20 re-override trap retired: fallback-equal authors nothing). The
every-lane-parameterized legs gain the i4r designed-red; the fp8v4 evidence and
profile legs are re-frozen to i4r in place.

Run per-directory: python3 -m pytest charts/radiance/tests -v
"""

from __future__ import annotations

import re
import shutil
import subprocess

import pytest
import yaml

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

LANE_NAMES = R.NEW_LANE_NAMES


def _lane_peers_hop_text(name: str) -> str:
    """The peers.<name> hop block (the hop key line plus its header comment) of the
    router section — the home of the card-alternation / loud-502-by-design sentence for
    the lanes whose lane block does not carry it. The lane subtree states the pod truth;
    the hop states the routing truth, and radiance-q435 carries its 502 law and its
    w7900 card-alternation sentence there (it landed as the D40 boot-now lane, which is
    why the sentence went to the hop; the park left it there). Reads by content, never a
    site list."""
    lines = R.SERVICE_VALUES.read_text().splitlines()
    # The hop key lives under llama-swap config peers, indented; find the line whose
    # stripped text is exactly "<name>:" AND whose following line is a proxy URL (so we
    # land on the peers hop, not the top-level lane block).
    start = None
    for i, ln in enumerate(lines):
        if ln.strip() == f"{name}:" and i + 1 < len(lines) and "proxy:" in lines[i + 1]:
            start = i
            break
    if start is None:
        return ""
    top = start
    while top > 0 and (lines[top - 1].strip() == "" or lines[top - 1].lstrip().startswith("#")):
        top -= 1
    end = start + 1
    indent = len(lines[start]) - len(lines[start].lstrip())
    while end < len(lines):
        cur = lines[end]
        if cur.strip() and (len(cur) - len(cur.lstrip())) <= indent:
            break
        end += 1
    return "\n".join(lines[top:end])

# [2026-12-03 D29, dated]: the resting/boot split DERIVES from the ruled-defaults
# single source (R.D29_DEFAULT_REPLICAS) — D29 promotes radiance-i4r, the D28
# route home, to the fleet's default-boot lane, so it leaves the resting
# parametrisation and the boots-at-1 leg below owns it. What every resting leg
# asserts is byte-identical to the C05 era; only set membership moves, and the
# shape leg keeps the ruling's "exactly ONE lane boots by default" honest.
RESTING_LANE_NAMES = tuple(n for n in LANE_NAMES if R.D29_DEFAULT_REPLICAS[n] == 0)
BOOTED_LANE_NAMES = tuple(n for n in LANE_NAMES if R.D29_DEFAULT_REPLICAS[n] == 1)


def _block(name):
    block = R.lane_block(name)
    assert isinstance(block, dict), (
        f"C05: services/gpu/prod/values.yaml carries no top-level {name}: block (cf-160 C02 home) — "
        "dev's roster entry has not landed; designed-red naming C03"
    )
    return block


def _container(name):
    return (
        _block(name).get("app-template", {}).get("controllers", {})
        .get("radiance", {}).get("containers", {}).get("radiance", {})
    )


def _controller(name):
    """The block's radiance controller map — the sanctioned home of controller-
    level keys (replicas rides here; app-template consumes the same key from no
    other place in the tree)."""
    return (
        _block(name).get("app-template", {}).get("controllers", {})
        .get("radiance", {}) or {}
    )


def _replicas_paths(node, path=""):
    """Every path where the block tree authors a `replicas` key. The resting
    law is that exactly ONE exists — the sanctioned lever: an inert second key
    (top-level or container-side) is the gotcha-11 decoy that satisfies a naive
    reader while the controller keeps scaling whatever it actually reads."""
    hits = []
    if isinstance(node, dict):
        for k, v in node.items():
            here = f"{path}.{k}" if path else str(k)
            if k == "replicas":
                hits.append(here)
            hits += _replicas_paths(v, here)
    elif isinstance(node, list):
        for i, v in enumerate(node):
            hits += _replicas_paths(v, f"{path}[{i}]")
    return hits


# _args() RETIRED by owner ruling D43 (2026-11-22, replaced — never silently
# deleted): it read the lane block's serve args array, the carrier D43 rules
# out of existence (the argv moved into the chart-owned compose wrapper; the
# block's channel is env). The block-side reader below is its env twin; the
# RUNTIME proof of the vector lives in the harness (radiance_testlib) and the
# C03 composition legs.
def _block_env(name):
    """The lane block's authored env as {name: value} — the D43 block-side
    channel for profile values. The rendered-env twin (what the pod actually
    gets) is proven in the C03 suite; this reader is for authoring-shape
    needles that must bind before the render exists."""
    env = _container(name).get("env")
    assert isinstance(env, list) and env, (
        f"C05/D43: the {name} block carries no env list — env is the lane's whole serving-"
        "specifics channel since D43 (args are ruled out of the render); designed-red naming C03"
    )
    out = {}
    for e in env:
        assert e.get("name") not in out, (
            f"C05/D43: {name} authors env {e.get('name')!r} twice — one authority per value"
        )
        out[e["name"]] = e.get("value")
    return out


# _flag_map() retired 2026-11-22 (test-repair pass, replaced — never silently
# deleted): its consumers went with the D43 retirement of _args(); the live
# vector comparisons use R.flag_pairs in the harness, and a second args parser
# with no caller is exactly the drift the harness's single parser prevents.


def _pairs(docs, kind):
    return [d for d in docs if isinstance(d, dict) and d.get("kind") == kind]


# --- AC1: roster shape, resting replicas, the Guaranteed pair ------------------


@pytest.mark.parametrize("name", LANE_NAMES)
def test_c05_roster_entry_is_the_chart_override(name):
    """C05 AC1: the charts: map carries the lane entry EXACTLY — one chart dir,
    one release per roster key, the internal shape (no version/repository), and
    ServerSideApply "false" cloned from the existing radiance entries."""
    doc = yaml.safe_load(R.SERVICE_VALUES.read_text())
    entry = (doc.get("charts") or {}).get(name)
    assert isinstance(entry, dict), (
        f"C05: charts.{name} missing from the gpu roster (cf-160 C02) — the Application "
        f"{R.lane(name)['release']} that peers.{name} proxies to does not exist; designed-red naming C03"
    )
    assert entry == R.lane(name)["roster"], (
        f"C05: charts.{name} is {entry}, want EXACTLY {R.lane(name)['roster']} "
        "(chart-dir override is what lets one chart serve five releases)"
    )


@pytest.mark.parametrize("name", RESTING_LANE_NAMES)
def test_c05_lane_rests_at_zero_replicas(name):
    """C05 AC1/AC5: nothing routes here by default, so nothing may run by default.
    Three arms, one per truth: the SANCTIONED lever `controllers.radiance.replicas`
    is authored 0 (the fn/q27 precedent — the only place app-template consumes
    replicas from); NO other `replicas` key exists anywhere in the block (a second
    key is a decoy lever that buys this leg's green without moving the Deployment,
    the gotcha-11 class dev round 3 refused to feed); and the RENDERED
    spec.replicas is 0, what the cluster actually reconciles.

    Repaired 2026-11-22: the original read inspected the container and the block
    top level — two places app-template consumes NO replicas from, satisfiable
    only by an inert key."""
    block = _block(name)
    spec = R.lane(name)
    lever = "app-template.controllers.radiance.replicas"
    paths = _replicas_paths(block)
    assert paths == [lever], (
        f"C05: {name} authors replicas at {paths}, want EXACTLY [{lever!r}] — the controller "
        "scales from that one path; any other replicas key is inert decoration whose reader "
        "boots a resting lane while the real lever still says 0"
    )
    authored = _controller(name).get("replicas")
    assert authored == 0, (
        f"C05: {name} ships {lever} {authored!r}, want 0 — a resting lane that boots steals "
        f"the cards from the live lane and answers 200 where the tables say the lane is opt-in"
    )
    if _ok:
        docs, _raw = R.render_lane(name)
        deploys = _pairs(docs, "Deployment")
        assert deploys, f"C05: the {spec['release']} render has no Deployment"
        for dep in deploys:
            got = dep.get("spec", {}).get("replicas")
            assert got == 0, f"C05: rendered replicas {got!r}, want 0 for {spec['release']}"


# [2026-12-03 D29, dated]: the ruling's OTHER half, as the mirror leg. D29
# moves radiance-i4r from the resting set above to default-boot (0 -> 1) —
# the fleet-default public id serves from this lane since the D28 route flip,
# so the git default must boot it (the fn lane's 1 -> 0 rests under c03's
# ruled replicas arm and the roster legs; fn is not a NEW_LANE). The lever
# exactness law is the SAME one the resting leg holds: one lever path, no
# decoy replicas key anywhere in the block.


@pytest.mark.parametrize("name", BOOTED_LANE_NAMES)
def test_d29_booted_lane_defaults_to_one_replica(name):
    """D29 (2026-12-03): a default-boot lane ships replicas 1 on the SANCTIONED
    lever and renders 1 — the mirror of the resting leg, same one-lever law.
    The 1 here is the ruling (the D28 route home boots), not a tuning choice:
    any other authored value reddens, exactly as a resting lane booting would."""
    block = _block(name)
    spec = R.lane(name)
    lever = "app-template.controllers.radiance.replicas"
    paths = _replicas_paths(block)
    assert paths == [lever], (
        f"D29: {name} authors replicas at {paths}, want EXACTLY [{lever!r}] — the controller "
        "scales from that one path; any other replicas key is inert decoration whose reader "
        "leaves the default-boot lane down while the real lever still says 1"
    )
    authored = _controller(name).get("replicas")
    assert authored == 1, (
        f"D29: {name} ships {lever} {authored!r}, want 1 — the D28 route home is the fleet-"
        "default id's lane; a default that leaves it down 502s the fleet default on boot "
        "(the ruling's own 502-receipt class)"
    )
    if _ok:
        docs, _raw = R.render_lane(name)
        deploys = _pairs(docs, "Deployment")
        assert deploys, f"D29: the {spec['release']} render has no Deployment"
        for dep in deploys:
            got = dep.get("spec", {}).get("replicas")
            assert got == 1, f"D29: rendered replicas {got!r}, want 1 for {spec['release']}"


def test_d29_default_shape_boots_exactly_one_lane():
    """The ruling's scheduling note made mechanical: across the FULL seven-lane
    roster the ruled defaults boot exactly ONE 110+-class lane (i4r) — the D27
    schedule-block law's companion (110 + 40 never co-schedule, so a second
    default-boot lane is arithmetic the owner ruled away). A second booted row,
    a zero-boot shape, or a table that lost a lane all redden here.
    [2026-12-05 D33, dated: i4r is the 120Gi class now (its PIN-law band) and
    the epoch-B guest re-prices the pair ledger — 150 and 160 co-schedules are
    possible again on ~171 while 120 + 120 stays blocked (testlib rider above
    the Q9 table). The leg's DATA — exactly one default-boot lane, i4r — is
    UNCHANGED by the re-compute; only the prose era of its WHY moved.
    [2026-12-05 owner ruling D35, dated: the boot-lane IDENTITY moved to
    radiance-long-context — the law this leg mechanics never did. It now derives
    the expected booted identity from the spec dict's resting flags (the same
    data every resting leg reads) and pins: exactly one booted row, it agrees
    with its spec flag, every other lane rests, and the booted lane carries the
    110+-class band — a second boot, a zero-boot shape or a spec/table split all
    still redden.]
    [2026-12-05 owner ruling D36, dated: the boot lane itself rides a 120Gi pair
    now (its own RAM-ngram ruling, CHOICE D36-A) — the leg's >= 110 bar DERIVES
    the band and stays green either way; and the "150 and 160 possible again on
    ~171" line above takes its co-tenant correction: the node books 22.60 GiB
    of standing co-tenant requests (46 non-radiance pods), so 120 + 40 + 22.60
    = 182.60 > 172.65 allocatable — the pair fits only a DRAINED node (160 <=
    172.65); the exactly-one-boot law is unchanged, the radiance_testlib Q9
    rider is the ledger home.]
    [2026-12-13 cf-205 D-P44 owner ruling, dated: the boot-state SWITCH moves both
    identities this leg mechanics never named — the 110+-class boot is now
    radiance-flash-tp1 and the small-class boot radiance-swift-tp2, with
    radiance-q435 and radiance-long-context evicted to rest by pool exclusivity in
    the same commit. Nothing here is re-spelled. This leg grades the RULED DATA, so
    its teeth are data-side: a second 110+-class row in D29_DEFAULT_REPLICAS, or a
    dict/spec resting-flag split, reddens it here. Drift in the SHIPPED bytes is the
    boot/rest parametrisations' and the guards' (radiance-relocation p4, roster T2),
    which read the tree — together the three classes refuse a stale name, a half-
    applied switch and an unruled boot.]"""
    assert set(R.D29_DEFAULT_REPLICAS) == {"radiance", R.Q27_APP_NAME} | set(LANE_NAMES), (
        f"D29 table lane set {sorted(R.D29_DEFAULT_REPLICAS)} != the seven-lane roster — "
        "a lane missing from the ruled defaults hides its boot state from every leg"
    )
    assert set(R.D29_DEFAULT_REPLICAS.values()) <= {0, 1}, (
        f"D29 table carries a non-default replicas value {sorted(set(R.D29_DEFAULT_REPLICAS.values()))}"
    )
    booted = sorted(n for n, v in R.D29_DEFAULT_REPLICAS.items() if v == 1)
    spec_booted = sorted(n for n, s in R.LANES.items() if not s["resting"])
    assert booted == spec_booted, (
        f"D29: default-boot lanes {booted}, want EXACTLY the spec's non-resting lane(s) "
        f"{spec_booted} — the ruling boots the default-shape lanes and no other (identity is "
        "DATA: D28 route home was i4r, D35 moved it to radiance-long-context)"
    )
    # [2026-12-08 cf-161 D40, dated — the one-boot law is the ONE-110+-CLASS law,
    # and that law still holds with exactly one booted lane at or above the 110
    # band. The eighth lane (radiance-q435) is a second booted row ONLY as the
    # owner's dated boot-now exception (DECISIONS D40), and it is a 24Gi-class
    # lane on the w7900 pool — NOT an 110+-class lane — so it does not co-boot
    # beside the depth lane and the D27 schedule-block law is untouched. The leg
    # therefore pins: EXACTLY ONE booted lane carries the 110+-class band, the
    # boot-now exception(s) all carry a small band, every booted row agrees with
    # its spec resting flag, and no lane outside the ruled-defaults boots. A
    # second 110+-class boot (the class this leg exists to refuse) still reddens.]
    # [2026-12-08 cf-161 D42, dated: the boot-now exception above is CLOSED by
    # owner ruling — radiance-q435 parks at replicas 0 after its boot receipt — so
    # the small-class boot set is empty and the leg reads exactly one booted row,
    # the 110+-class one. The ruling chain above stays as written; every pin here
    # derives from D29_DEFAULT_REPLICAS and the spec resting flags.]
    big_booted = [n for n in booted if int(R.LANES[n]["memory"].rstrip("Gi")) >= 110]
    assert len(big_booted) == 1, (
        f"D29: booted lanes {booted} carry {len(big_booted)} 110+-class rows, want EXACTLY "
        "one — the one-boot law is the one-110+-class-boot law; a second large boot (110 + 40 "
        "never co-schedule) is arithmetic the owner ruled away (D27/D36)"
    )
    boot_mem = R.LANES[big_booted[0]]["memory"]
    assert int(boot_mem.rstrip("Gi")) >= 110, (
        f"the 110+-class default-boot lane {big_booted[0]} holds {boot_mem} — the one-boot "
        "law is the 110+-class law; a small lane is not the ruled 110-class boot"
    )
    small_booted = [n for n in booted if int(R.LANES[n]["memory"].rstrip("Gi")) < 110]
    # [2026-12-08 cf-161 D42, dated: the D40 boot-now exception this arm pinned to
    # radiance-q435 is CLOSED by owner ruling — the lane parks at replicas 0 after
    # its boot receipt, so the small-class boot set is EMPTY. The arm keeps its
    # refusal power: it derives from D29_DEFAULT_REPLICAS and still reddens on any
    # small-class lane that boots by default, which is a ruling, never drift.]
    # [2026-12-08 cf-161 D46 owner ruling, dated: the set below is radiance-q435
    # again — "set the scale for q435 to 1". The pin is the ruled SET, not a count,
    # so a second small-class lane booting by default still reddens here, and
    # booted above still derives from D29_DEFAULT_REPLICAS: a small-class lane at
    # replicas 1 with no row in that table is drift and stays refused.]
    # [2026-12-13 cf-205 D-P44 owner ruling, dated: the set is radiance-swift-tp2 —
    # the boot-state switch ("Swift TP2 (feeds the 30 agents)" ruled over the stock
    # q435-tp2 lane) moves the fleet's one small-class default boot off radiance-q435,
    # which the same commit evicts for the W7900 card. The pin stays a ruled SET, so a
    # second small-class boot still reddens here, and the 110+-class arm above now
    # resolves to radiance-flash-tp1 by the same data.]
    assert small_booted == [R.SWIFT_TP2_APP_NAME], (
        f"D29: booted small-class rows {small_booted}, want EXACTLY {[R.SWIFT_TP2_APP_NAME]} per the "
        "[2026-12-13 cf-205 D-P44] owner boot-state switch (the [2026-12-08 cf-161 D46] ruling that "
        "pinned this set to radiance-q435, and the [2026-12-08 cf-161 D42] park that emptied it before "
        "that, are the record between them) — a small-class default-boot lane is a "
        "ruling, never drift (every lane's boot state is DATA in D29_DEFAULT_REPLICAS)"
    )


@pytest.mark.parametrize("name", LANE_NAMES)
def test_c05_lane_pair_is_guaranteed_on_the_renamed_pool(name):
    """C05 AC1: memory request==limit (Guaranteed) at the specced figure, and the GPU
    claim pair on the RENAMED pool at the lane's card count, in the shipped QUOTED
    form — an unquoted pair is a different Helm type and a straggler on the retired
    pool is a pod that PENDINGs forever (C01 R-Q5).
    [2026-12-07 cf-161 D39-B + scope amendment, dated — DERIVED conversion:
    "request==limit" was the Guaranteed-era spelling; owner ruling B made all
    three 27B lanes a ruled SPLIT (20Gi requests / 40Gi limits) while fn-class,
    flash-TP1 and the 120-class pair (radiance-i4r, radiance-long-context) stay
    uniform. The arm now DERIVES each lane's expected pair from Q9_PAIR_TABLE
    (rows outside the table complete uniformly from the LANES ceiling scalar —
    the same single-source idiom test_d10 uses) and keeps map-equality ONLY
    where the ruled pair agrees: uniform where the values agree, split where
    the table says split. A silent split on a uniform row still reddens the
    equality arm; a split smuggled onto the claim or cpu face reddens the
    residual-equality arm (kubelet rejects requests != limits for extended
    resources, and the D27 OOM sentence prices the LIMIT face — the 40Gi
    ceiling survives the ruling). The law survives the next band move because
    the move edits the table, not this leg — identity is DATA.]"""
    spec = R.lane(name)
    res = _container(name).get("resources", {})
    req, lim = res.get("requests"), res.get("limits")
    assert req and lim, (
        f"C05: {name} ships no requests/limits maps — the band cannot be checked"
    )
    req_want, lim_want = R.Q9_PAIR_TABLE.get(name, (spec["memory"], spec["memory"]))
    assert req.get("memory") == req_want, (
        f"C05: {name} requests memory {req.get('memory')!r}, want the ruled pair's request "
        f"face {req_want!r} (Q9_PAIR_TABLE — the trio rides the owner-ruled 20Gi/40Gi split "
        "since [2026-12-07 D39-B]; uniform rows keep their own figure on both faces)"
    )
    assert lim.get("memory") == lim_want, (
        f"C05: {name} limits memory {lim.get('memory')!r}, want the ruled pair's limit face "
        f"{lim_want!r} (the cgroup ceiling is what the D27 OOM sentence prices; a ceiling "
        "moved without its ruling reddens here)"
    )
    if req_want == lim_want:
        assert req == lim, (
            f"C05: {name} is a UNIFORM ruled pair ({req_want!r} both faces) but the maps "
            f"diverge — requests={req} limits={lim}: a Guaranteed row must be EQUAL; an "
            "unruled split is exactly the drift this arm polices. A new ruled split enters "
            "the law through the table with its ruling, never by unpinning this arm."
        )
    else:
        req_rest = {k: v for k, v in req.items() if k != "memory"}
        lim_rest = {k: v for k, v in lim.items() if k != "memory"}
        assert req_rest == lim_rest, (
            f"C05: {name} is a ruled-SPLIT row ({req_want!r}/{lim_want!r}) but its non-memory "
            f"bytes diverge — requests={req_rest} limits={lim_rest}: the split is the MEMORY "
            "face only (the claim pair must stay EQUAL — kubelet rejects requests != limits "
            'for extended resources — and cpu rides the same pair)'
        )
    # cf-161 C04 repair (targeted per coord, ban lifted for this leg only):
    # the claim KEY is per-lane — the TP1 lanes ride the W7900 pool, the TP2
    # lanes r9700 (authority: radiance_testlib.LANE_POOL_CLAIM). Every needle
    # below bites the lane's OWN pool key exactly as the single-pool form bit:
    # a TP2 drifting to w7900 or a TP1 dropping its claim reddens by name.
    pool = R.LANE_POOL_CLAIM[name]
    claim = req.get(pool)
    assert claim == spec["claim"], (
        f"C05: {name} requests[{pool}] is {claim!r}, want {spec['claim']!r} — "
        "the claim count IS the card arithmetic (TP1 one card, TP2 both)"
    )
    assert lim.get(pool) == spec["claim"], f"C05: {name} limits claim must mirror requests"
    text = R.lane_region_text(name)
    quoted = re.search(re.escape(pool) + r":\s*[\"']" + re.escape(spec["claim"]) + r"[\"']", text)
    assert quoted, (
        f"C05: {name}'s claim is not authored in the shipped quoted form "
        f"({pool}: \"{spec['claim']}\") — the needle is sharp on purpose: the bare-value "
        "shape is what made the old carrier sweep vacuous (C01 AC3)"
    )


# --- AC1 transcription proofs: the args come from a named source, not invention --


# --- AC1 transcription proofs: the profile comes from a named source -------------
#
# D43 (2026-11-22) split each era proof leg in two, keeping both halves of its
# duty: the TRANSCRIPTION proof is a pure git-constant law (provable today,
# render-independent — what the lane's RULED profile is), the CARRIAGE proof is
# the sandbox/env equality (designed-red until dev round 3 lands the wrapper
# and the lane envs — what the lane actually serves).

def test_c05_flash_tp1_profile_is_the_cf143_tp1_array_with_exactly_four_values_swapped():
    """C05 AC1 (OQ-F) transcription half, re-pinned BY RULING (2026-11-23
    bug-radiance-27b-context-window D5/D9; cf-161 Q2+Q3 re-count, 2026-11-30):
    the flash-TP1 ruled profile IS the cf-143 TP1-era chart array at the pinned
    commit, with EXACTLY FOUR values swapped — its own served id, the context
    (262144, per D5/D9), --kv-cache-dtype (fp8 -> i8: plain fp8 is startup-
    refused for this model family on 2.x, RESEARCH §4), and --model (the
    fp8-iq4r-moe trunk -> the IQR-V4 pack: the 1.x trunk is startup-REFUSED on
    every 2.x, so the Q3 pack swap moved all four lanes and supersedes the old
    "no FOURTH value" cap, dated). The D-16 seqs swap is
    RETIRED with the cf-161 re-freeze (dated, not silently deleted): the source
    ships seqs 8, the ruled value IS the fallback 8, so the lane inherits the
    byte unchanged — the leg asserts the source digit instead of swapping it.
    The fidelity claim is bounded by ruling x4 — the source commit is immutable,
    so this leg is never again described as verbatim or as a different swap set.
    Anything else means the profile was re-derived by hand, and the TP1 recipe
    (pool 43000, --kv-resident 32768, expert_tiered, speculative 3) is exactly
    what a hand-copy gets wrong. The equality below is the 'NO FIFTH value
    may differ' arm — a drift of host-pool or batched-tokens away from the
    pinned array reddens it; the planted teeth prove the arm bites. [2026-12-03,
    D26: the equality carries the one sanctioned KEY ADDITION (prefix-cache-ttl
    0) — no fifth MOVED value and no second added key survives it either way.]"""
    commit, path = R.FLASH_TP1_TRANSCRIPTION
    assert shutil.which("git"), "C05: git binary absent — the transcription source cannot resolve"
    shown = subprocess.run(["git", "show", f"{commit}:{path}"], capture_output=True, text=True,
                            timeout=120, cwd=str(R.REPO_ROOT))
    assert shown.returncode == 0, (
        f"C05: the transcription source {commit}:{path} does not resolve — the proof has no "
        "authority, so the leg fails rather than passing vacuously"
    )
    source = (yaml.safe_load(shown.stdout).get("app-template") or {}).get("serveArgs")
    assert isinstance(source, list) and source, f"C05: no serveArgs at {commit}:{path}"
    want = {str(source[i]): str(source[i + 1]) for i in range(0, len(source) - 1, 2)}
    assert want.get("--served-model-name") == R.SERVED_ID, (
        f"C05: the {commit} array does not serve the fn-era id — the transcription pin "
        "names the wrong revision or the array moved"
    )
    # the cf-161 re-freeze reads the source BEFORE swapping: the seqs byte is
    # INHERITED (no swap), and this lane rides the shipped fallback — if the
    # immutable source's digit ever reads different, the re-freeze must be
    # re-derived in the test session, not silently copied.
    assert want.get("--max-num-seqs") == R.MAX_NUM_SEQS_DEFAULT, (
        f"C05/cf-161: the {commit} array ships seqs {want.get('--max-num-seqs')!r}, want the "
        f"fallback {R.MAX_NUM_SEQS_DEFAULT!r} this lane now rides unchanged"
    )
    # the four sanctioned swaps: the lane's own id, the context ruling, the
    # cf-161 dtype ruling, the cf-161 Q3 pack swap.
    want["--served-model-name"] = R.lane(R.FLASH_TP1_APP_NAME)["served_id"]
    # [2026-12-13 owner ruling D-P41, dated — the ctx swap carries the D-P41 digit
    # (524288, yarn:2-extended; the fleet's SECOND rope byte) and ONE more ruled KEY
    # ADDITION joins the D26 TTL below: --rope-scaling. Still four MOVED values — the
    # digit move is not a fifth. Designed-red naming C12 until the env lands.]
    want["--max-model-len"] = "524288"
    want["--kv-cache-dtype"] = "i8"
    want["--model"] = R.MODEL_PATH
    # [2026-12-03, D26]: the retention channel lands as ONE sanctioned KEY
    # ADDITION (0 = owner "keep until memory wanted") — NOT a fifth swapped
    # value: the four ruled swaps stay inviolate, --prefix-cache-mib stays
    # this lane's absence law, and the total equality below keeps biting on
    # any further added or moved key.
    want["--prefix-cache-ttl"] = "0"
    want["--rope-scaling"] = R.LONGCTX_ROPE
    got = {f: str(v) for f, v in R.lane_profile(R.FLASH_TP1_APP_NAME).items()}
    assert got == want, (
        "C05: the flash-TP1 ruled profile is NOT the TP1 array with exactly the id, the "
        "context, the kv dtype, and the pack swapped (D5/D9 + cf-161 Q2/Q3) — a fifth "
        "unplanned diff (host-pool, batched-tokens, ...) or a re-derived value: "
        f"{sorted(f for f in set(got) | set(want) if got.get(f) != want.get(f))}"
    )
    # Teeth: a FIFTH unplanned swap must be refused by the same equality — a
    # delta check that cannot refuse a re-derived flag is an inventory print,
    # not a proof. Plant one (host-pool away from the pinned 43000) and show
    # the comparison bites.
    planted = dict(want)
    planted["--host-pool-mib"] = "1"
    assert planted != got, (
        "C05 teeth: a planted fifth diff (host-pool 1 vs the pinned 43000) passed the "
        "four-swap equality — the transcription leg cannot refuse a re-derived profile"
    )
    # Teeth, second direction (cf-161): the two load-bearing swappings must
    # refuse their stale values — an UNswapped fp8 boots dead on 2.x for this
    # family, and an UNswapped trunk is the startup-REFUSED 1.x pack.
    stale = dict(want)
    stale["--kv-cache-dtype"] = "fp8"
    assert stale != got, (
        "cf-161 teeth: a profile still carrying the refused fp8 passed the four-swap "
        "equality — the dtype swap arm cannot bite"
    )
    stale = dict(want)
    stale["--model"] = f"/models/radiance/{R.REFUSED_PACKS[0]}.rad"
    assert stale != got, (
        "cf-161 Q3 teeth: a profile still pointing at the startup-REFUSED 1.x trunk passed "
        "the four-swap equality — the pack swap arm cannot bite"
    )
    # [2026-12-13 owner ruling D-P41, dated — third stale-direction tooth:] a profile
    # still carrying the pre-D-P41 context digit must refuse the equality.
    stale = dict(want)
    stale["--max-model-len"] = "262144"
    assert stale != got, (
        "D-P41 teeth: a profile still at the pre-reconfig 262144 passed the equality — "
        "the ctx swap arm cannot bite"
    )


def test_c05_q27_tp2_profile_is_the_q27_array_plus_the_tp_pair():
    """C05 AC1 (OQ-G) transcription half: 27b-TP2's ruled profile is the
    EXISTING q27 profile plus the TP pair (`--tp` moved to 2, `--tp-wire
    wht6` added) with its own served id — derived from the sibling constant,
    so the proof is arithmetic on the map, never a copy.
    [cf-161 C03 re-freeze — dated]: the seqs value reaches this lane by the
    same derivation (this leg reads R.Q27_PROFILE, which now carries the
    fallback 8), so the equality re-derives with no literal here — the whole
    point of the derived profile. q27_i4r_profile() diverges ONLY by the kv
    input and identity (no seqs re-override), and the next leg pins that.
    [2026-12-08 cf-161 D40, dated — the pack split adds the model leaf here: the
    D40 ruling retargets the q27 LANE to iq8r-v4 but leaves this TP2 sibling on
    iq8r-dflash, so the TP2 profile no longer inherits q27's --model (that
    constant is now v4); it authors the retained dflash model. The leg's want
    therefore carries Q27_DFLASH_MODEL_PATH beside the TP pair — a real, ruled
    per-lane fact, derived from the constant, not a literal.]"""
    want = dict(R.Q27_PROFILE)
    want["--model"] = R.Q27_DFLASH_MODEL_PATH
    want["--tp"] = "2"
    want["--tp-wire"] = "wht6"
    want["--served-model-name"] = R.lane(R.Q27_TP2_APP_NAME)["served_id"]
    got = {f: str(v) for f, v in R.lane_profile(R.Q27_TP2_APP_NAME).items()}
    assert got == want, (
        "C05: the 27b-TP2 ruled profile drifted from (q27 array + tp pair + own id): "
        f"differing flags {sorted(f for f in set(got) | set(want) if got.get(f) != want.get(f))}"
    )
    assert list(R.Q27_TP2_EXTRA_FLAGS) == ["--tp", "2", "--tp-wire", "wht6"], (
        "C05: the EXTRA_FLAGS constant no longer matches the ruling — the OQ-G add is fixed text"
    )


def test_c03_i4r_profile_is_the_q27_tp2_profile_plus_kv_only():
    """The cf-161 fifth release is derived the same OQ-G way (clone shape +
    explicit override, never a fresh literal), and the owner's 2026-11-30 anti-
    duplication criterion is what the shape must show: the 27b-TP2 profile with
    the AUTHORED smaller-KV input i4r and this lane's served id, and NOTHING
    else. The fp8v4 seqs re-override trap this leg's parent pinned (dated,
    RETIRED not silently deleted): under the cf-161 re-freeze every lane's seqs
    IS the fallback 8, so a seqs override would be a duplicated profile block —
    the leg now asserts the ABSENCE of one (child seqs == parent seqs == 8)
    beside the kv split (child i4r != parent i8). [2026-12-02, D24:
    radiance-i4r alone authors seqs 12, 20 since [2026-12-03, D26: the
    session-cap ruling] — a DIFFERENT lane from this leg's
    q27-i4r; this lane and the other lanes ride the fallback 8, so the
    absence law asserted here stands.]"""
    parent = R.q27_tp2_profile()
    want = dict(parent)
    want["--kv-cache-dtype"] = R.Q27_I4R_KV_DTYPE
    want["--served-model-name"] = R.lane(R.Q27_I4R_APP_NAME)["served_id"]
    got = {f: str(v) for f, v in R.lane_profile(R.Q27_I4R_APP_NAME).items()}
    assert got == want, (
        "cf-161 C03: the i4r ruled profile is NOT (27b-TP2 profile + kv input + own id): "
        f"differing flags {sorted(f for f in set(got) | set(want) if got.get(f) != want.get(f))}"
    )
    # the anti-duplication arms, pinned both directions: kv differs, seqs must NOT.
    assert got["--kv-cache-dtype"] == "i4r", "the authored smaller-KV input reaches the profile"
    assert got["--kv-cache-dtype"] != parent["--kv-cache-dtype"], (
        "the kv split is gone — the i4r lane serves the same cache class as its parent, "
        "which is the duplication the fifth lane exists to refuse"
    )
    assert got["--max-num-seqs"] == parent["--max-num-seqs"] == R.MAX_NUM_SEQS_DEFAULT, (
        "the seqs channel moved between the two TP2 variants — under the cf-161 re-freeze both "
        "ride the fallback 8 with no authored line; a child-side re-override is a duplicated "
        "profile block smuggled as a derivation (U-6's trap shape)"
    )
    assert R.Q27_I4R_KV_FALLBACK == "i6r", (
        "the ruled fallback VALUE for the kv input (acceptance-bar miss -> one-line data edit, "
        "owner 2026-11-30) moved — it is i6r or the ruling changed"
    )
    # Teeth: an fp8_v4 (or any refused dtype) in the child profile must not pass.
    stale = dict(want)
    stale["--kv-cache-dtype"] = R.FP8_V4_TOKEN
    assert stale != got, (
        "cf-161 teeth: a child profile still carrying the refused U-6 dtype passed the "
        "derived equality — the kv swap arm cannot bite"
    )


@pytest.mark.parametrize("name", R.NEW_LANE_NAMES)
@helm_skip
def test_c05_lane_composes_its_transcribed_profile(name):
    """The CARRIAGE half of the transcription proofs (D43, witness re-forged by
    cf-161 R2 onto the rendered radiance.yaml): the lane's rendered env must
    equal its ruled profile's contract projection, and executing the shipped
    serve FORM on that env must render the profile EXACTLY (keys once, values
    pinned, served id as the single models: entry key — the profile_config_check
    law). Designed-red twice over today: the rebased lane's block has not landed
    (C03; the four earlier blocks landed with cf-160 C02) and the 2.x FORM has
    not landed (C02)."""
    comp = R.lane_composition(name)
    want_env = R.expected_env(R.lane_profile(name), R.lane_env_passthrough(name))
    got_env = comp["env"]
    missing = {k: v for k, v in want_env.items() if got_env.get(k) != v}
    extra = {k: v for k, v in got_env.items() if k not in want_env}
    assert not missing and not extra, (
        f"C05/D43 [{name}]: rendered RADIANCE_* env diverges from the ruled profile\n"
        f"  missing/incorrect: {missing}\n  extra: {extra}"
        "\n  [cf-205 C12 era, dated: the flash-TP1/q435-TP2 profiles now carry the D-P39/D-P41 "
        "reconfig authority (524288 + yarn:2 / native 1M) — designed-red naming C12 on those "
        "two lanes until the env bytes land; elsewhere a divergence is a regression.]"
    )
    rendered = R.lane_rendered_config(name)
    res = R.profile_config_check(name, rendered)
    assert not res["missing"], (
        f"C05/C03 [{name}]: rendered config diverges from the transcribed profile\n"
        f"  missing/incorrect: {res['missing']}"
    )
    assert not res["extra"] and not res["dupes"], (
        f"C05/C03 [{name}]: rendered config carries extra or duplicated keys "
        f"(extra {sorted(res['extra'])}, dupes {res['dupes']}) — the set-equality law spans the transport move"
    )
    assert res["models_keys"] == [res["served"]], (
        f"C05/C03/R6 [{name}]: models entry keys {res['models_keys']}, want EXACTLY ['{res['served']}']"
    )


@pytest.mark.parametrize("name", LANE_NAMES)
def test_c05_lane_serves_its_own_id_exactly_once(name):
    """Honest-id law (D43-anchored 2026-11-22): each lane ADVERTISES exactly
    one id, its own — the id's block-side channel is now the authored
    RADIANCE_SERVED_ID env (args are ruled out of the render), and no two
    lanes collide: a duplicate served id makes the peer models list ambiguous
    and the solver's model routing non-deterministic. The composed-vector half
    of this law (the id appearing exactly once in the engine's argv) runs in
    the C03 profile-equality legs."""
    spec = R.lane(name)
    env = _block_env(name)
    assert env.get(R.ENV_SERVED_ID) == spec["served_id"], (
        f"C05/D43: {name} authors {R.ENV_SERVED_ID}={env.get(R.ENV_SERVED_ID)!r}, "
        f"want exactly {spec['served_id']!r}"
    )
    others = {n: R.lane(n)["served_id"] for n in R.LANES if n != name}
    others["radiance"] = R.SERVED_ID
    others[R.Q27_APP_NAME] = R.Q27_SERVED_ID
    assert spec["served_id"] not in others.values(), (
        f"C05: {name}'s id {spec['served_id']!r} collides with another lane: {others}"
    )


# --- AC3: internal-only shape, no secret, no sentinel --------------------------


@pytest.mark.parametrize("name", LANE_NAMES)
@helm_skip
def test_c05_lane_renders_no_ingress_no_secret_no_sentinel(name):
    """C05 AC3: the lanes are cluster-internal (peers talk Service DNS), so an ingress
    or a Secret in the render is a surface nobody asked for; the keyless lane must also
    carry no OVERRIDE_VIA_CUSTOM_VALUES placeholder (cf-143 D8 — no custom-values entry
    exists for these keys)."""
    docs, raw = R.render_lane(name)
    for kind in ("Ingress", "Secret"):
        assert not _pairs(docs, kind), f"C05: the {name} render emits a {kind} — the lane is internal-only and keyless"
    assert "OVERRIDE_VIA_CUSTOM_VALUES" not in raw, (
        f"C05: the {name} render carries a custom-values placeholder — the lanes are keyless (D8); "
        "a sentinel here has no custom-values/ entry and ships as a literal string"
    )
    assert R.keyless_env_token() not in raw, (
        f"C05: the {name} render names the keyless env var — keyless law (D8), assembled here so the ban stays real"
    )


@pytest.mark.parametrize("name", LANE_NAMES)
def test_c05_lane_pack_is_the_named_pack_with_the_skip_law(name):
    """C05: the pack scalars are the lane's model's pack — the flash lane re-uses the fn
    pack (one 500Gi PVC holds it once; the init marker-skip makes a co-boot cheap), the
    27b lane re-uses the q27 pack. The skip paragraph must exist in the block's comments:
    it is the reader's only warning that a scale-up does not re-download."""
    path, repo, size, sha = R.lane(name)["pack"]
    assert _block_env(name).get(R.ENV_MODEL_PATH) == path, (
        f"C05/D43: {name} authors {R.ENV_MODEL_PATH}={_block_env(name).get(R.ENV_MODEL_PATH)!r}, "
        f"want [{path!r}] — the pack path reaches the engine through env now"
    )
    region = R.lane_region_text(name)
    # [2026-12-08 cf-161 D40, dated: the byte-count needle is comma-tolerant —
    # the q435 block states the pack size the human-readable way (43,512,446,976)
    # while the earlier lanes state it plain (30876340224). One number, two
    # spellings; the q27 ledger-verbatim leg already uses this exact idiom, so
    # this is form tolerance, not a value loosening — a wrong digit still misses.]
    for needle, what in (
        (re.escape(repo), "the pack repo"),
        (f"{size:,}".replace(",", "[,_]?"), "the pack byte count"),
        (re.escape(sha), "the pack LFS sha"),
    ):
        assert re.search(needle, region), f"C05: the {name} block never states {what} ({needle}) — the init script's own verification authority is this ledger"
    # [2026-12-10 cf-161 D55 teeth round, dated: the ledger byte is now BOUND, not
    # just recited. The grep above proves the COMMENT names the sha; it cannot see
    # the machine byte drift — a one-char edit of the parsed radianceFetch.lfsSha
    # left every leg green while the init's gate would hash against a sha no
    # ledger carries (the planted-sha tooth proved the gap). modelPath/env/rendered-
    # model is the three-place fence the D43 leg owns; this is its fetch-side twin:
    # the parsed radianceFetch quad vs the lane's tuple, byte for byte.]
    fetch = ((R.lane_block(name) or {}).get("app-template") or {}).get("radianceFetch") or {}
    assert fetch.get("lfsSha") == sha, (
        f"C05/D55: {name} authors radianceFetch.lfsSha {fetch.get('lfsSha')!r}, want the ledger "
        f"sha {sha!r} — the init gate verifies the pack against THIS byte, so a drifted one "
        "either re-fetches forever or blesses the wrong file")
    assert fetch.get("url") == f"https://huggingface.co/{repo}/resolve/main/{path.rsplit('/', 1)[1]}", (
        f"C05/D55: {name} authors radianceFetch.url {fetch.get('url')!r}, want the tuple's "
        f"repo+file route — modelPath, served env, ledger prose and fetch URL are ONE fact "
        "read four times (the D43 served-path law, fetch side)")
    assert re.search(r"(?i)marker|skip|already|same pack|one PVC|shared volume", region), (
        f"C05: the {name} block lacks the pack-skip paragraph (the marker file makes a co-boot with "
        "its sibling a no-download — without the sentence a reader assumes a second 120 GiB fetch)"
    )


@pytest.mark.parametrize("name", LANE_NAMES)
def test_c05_lane_region_carries_the_idle_and_scale_laws(name):
    """C05 AC5/AC7: two sentences must be readable where the owner edits — the 502-while-idle
    law (the hop is loud, never silent) and the scale-act discipline (0 is git resting state).
    [2026-12-08 cf-161 D40, dated: the boot-now eighth lane (radiance-q435) states its
    loud-502-by-design and switch discipline on its OWN peers hop (where the q27↔q435
    card-alternation law lives), not in the lane subtree — because the alternation IS the
    idle story for a lane that boots at 1 (its hop serves while q27 rests, and 502s when the
    card is handed back). So the 502 arm reads the lane's block OR its hop comment; the
    scale arm is unchanged. This is not a weakening: a lane missing the loud-by-design law
    in BOTH surfaces still reddens.]
    [2026-12-08 cf-161 D42, dated: the lane now rests at 0, so its 502 sentence is its
    own parked-lane truth rather than an alternation story, and the hop still carries
    it — the arm reads both surfaces, unchanged.]"""
    region = R.lane_region_text(name)
    surfaces = region + "\n" + _lane_peers_hop_text(name)
    assert re.search(r"(?i)502", surfaces) and re.search(r"(?i)idle|no endpoints|replicas 0|at 0\b", surfaces), (
        f"C05: the {name} block/hop never states the 502-while-idle law — a peer whose lane is at 0 answers "
        "the peer-proxy error and llama-swap neither health-checks nor hides it (the loud-by-design law)"
    )
    assert re.search(r"(?i)owner|scale|never a git default|human", region), (
        f"C05: the {name} block never says the 0 is a resting state an OWNER flips — without it the next "
        "editor treats replicas as a tunable and boots a lane the node cannot fit (AC7 arithmetic)"
    )


# --- AC2: the peers surface, evidence-first ------------------------------------


@pytest.mark.parametrize("name", LANE_NAMES)
def test_c05_lane_peers_entry_matches_its_evidence(name):
    """C05 AC2 (law order): the evidence YAML is the single source (test-authored);
    config.peers.<lane> must equal it — proxy host derived from the roster key, NO /v1,
    the lane's own models list, the lane's own priority floor, and no apiKey."""
    ev = R.lane_peers_evidence(name)
    doc = yaml.safe_load(R.SERVICE_VALUES.read_text())
    peers = ((doc.get("llama-swap") or {}).get("config") or {}).get("peers") or {}
    peer = peers.get(name)
    assert isinstance(peer, dict), (
        f"C05: config.peers.{name} missing — the solver has no hop for the lane; designed-red naming C03 "
        "(evidence exists, values must conform to it, never the reverse)"
    )
    assert peer.get("proxy") == ev["proxy"], (
        f"C05: peers.{name}.proxy is {peer.get('proxy')!r}, want {ev['proxy']!r} — the host must equal the "
        f"derived Application name {R.lane(name)['release']} and carry no /v1 (paths append verbatim)"
    )
    assert "/v1" not in str(peer.get("proxy")), f"C05: peers.{name}.proxy carries a /v1 suffix"
    assert peer.get("models") == ev["models_allowed"], (
        f"C05: peers.{name}.models is {peer.get('models')}, want {ev['models_allowed']} "
        f"(must be one of the sanctioned waves {ev['models_states']})"
    )
    assert "apiKey" not in peer and "apiKeyEnv" not in peer, f"C05: peers.{name} carries a key — keyless lanes (D8)"
    floor = ((peer.get("filters") or {}).get("setParams") or {}).get("priority?")
    want_floor = ((ev.get("filters") or {}).get("setParams") or {}).get("priority?")
    assert floor == want_floor, (
        f"C05: peers.{name} priority floor is {floor!r}, want {want_floor!r} — the floor is THIS lane's own "
        "default class (the cf-143 per-lane coherence law), never fn's 5"
    )


@pytest.mark.parametrize("name", LANE_NAMES)
def test_c05_new_ids_stay_out_of_the_outer_models_and_matrix(name):
    """C05 AC2: peers are invisible to the solver's own model list — the lane id appears
    ONLY in its peers entry and its catalog rows. A copy in the outer models list or the
    matrix makes a resting lane look routable, which is exactly the default-route bar C02 sets."""
    served = R.lane(name)["served_id"]
    doc = yaml.safe_load(R.SERVICE_VALUES.read_text())
    cfg = ((doc.get("llama-swap") or {}).get("app-template") or {}).get("config") or {}
    for key in ("models", "matrix"):
        blob = yaml.safe_dump(cfg.get(key) or "")
        assert served not in blob, (
            f"C05: {served!r} appears in llama-swap config.{key} — resting ids live in the catalog and their "
            "own peers entry only; the outer list is the solver's routable set"
        )


# --- AC7: the card arithmetic, and CI ------------------------------------------


def test_c05_card_arithmetic_is_claim_math():
    """C05 AC7: the steady-state table is arithmetic, not policy — with two cards in the
    pool, fn TP2 (2) plus anything else cannot co-boot, and the C04 lane counts too:
    strata(1) + flash-TP2(2) = 3 > 2. Encoded from the lane claims themselves so the
    statement cannot drift from the shipped numbers."""
    cards = 2
    tp2_claims = int(R.lane(R.Q27_TP2_APP_NAME)["claim"])
    tp1_claims = int(R.lane(R.FLASH_TP1_APP_NAME)["claim"])
    assert tp2_claims == cards, "the TP2 lanes claim the whole pool — that is what makes co-boot dead"
    assert int(R.lane(R.Q27_I4R_APP_NAME)["claim"]) == cards, (
        "cf-161 C03: the i4r fifth lane is a TP2 — it claims BOTH cards (pool of 2); a 1 here "
        "would be a geometry edit smuggled in with the rebase"
    )
    assert tp1_claims + tp2_claims > cards, (
        "flash-TP1 + 27b-TP2 must NEVER co-boot (1+2 > 2 cards); if this flips, the pool grew and "
        "the plan's steady-state table needs re-deriving, not this leg"
    )
    assert 1 + tp2_claims > cards, "strata(1) + a TP2 lane = 3 > 2 — the parked-MoE law is claim math (D17)"


@pytest.mark.parametrize("name", LANE_NAMES)
def test_c05_ci_extracts_and_renders_each_new_lane(name):
    """C05 AC4: the workflow gains one extraction+render step per lane using the d.get
    idiom, which works BEFORE the block lands (yields {}) and after. PATHS stay
    byte-untouched (test_contract owns that pin)."""
    text = R.WORKFLOW.read_text()
    assert f"d.get('{name}') or {{}}" in text, (
        f"C05: .github/workflows/radiance-render-tests.yaml has no extraction step for {name} — "
        "the lane's render is untested in CI until the step exists"
    )
    assert f"helm template {R.lane(name)['release']} charts/radiance" in text, (
        f"C05/cf-160: no render step for {R.lane(name)['release']} (gpu home for every lane "
        "since the relocation — the cf-161 rebase put the fifth lane (radiance-q27-i4r) on the "
        "same gpu naming; U-6's gpu-ai naming retired with the rebase)"
    )
