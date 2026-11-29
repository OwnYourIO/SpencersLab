# cf-143 C04 — the coexistence wiring contract (chunks/C04.md Tests, bullet 3;
# Q5 "Strata shouldn't be disabled yet" made executable end to end).
#
# Two halves, one file:
#  * STRATA AS TODAY — the strata render legs (controller Deployment,
#    Service, config/profile ConfigMaps) against a THREE-LAYER truth: the
#    pre-ticket baseline evidence/cf143-pre-ticket-strata/ (captured at the
#    cf-143 clean tip) stays FROZEN history and the divergence from it was
#    bounded by the C04 (D17+D26) four-leaf budget — claims, park, memory
#    mirror, nothing else [SUPERSEDED 2026-11-28 by cf-160 C04: the claim pair
#    and the 110Gi requests mirror retired back to baseline, leaving the park
#    leaf ALONE — CF160_DEPLOY_BUDGET; the post-C04 fixture became the era
#    capture and a three-leaf retirement delta]; the post-C04 evidence
#    evidence/c04-post-ticket-strata/ byte-pins today's sanctioned shape so
#    any FUTURE strata move reddens at full sensitivity instead of riding
#    the budget; and the cf-144 P15/P16 strix-ROCR carve (see the helper)
#    normalizes its one receipted line on both sides of every comparison.
#    Plus the service-level parse pins:
#    the seven-flag strata enable-set still enabled:true, the matrix/preload
#    blocks un-disturbed.
#  * RADIANCE LANDS BESIDE IT — the charts.radiance appset entry renders
#    from the internal charts/ shape (name gpu-ai-radiance derived from the
#    base appset template — the template read is the evidence, same shape as
#    C07's amd-gpu n1 leg), the top-level radiance: service block carries
#    scalars ONLY, and neither engine disables the other (no radiance rung
#    joins the outer matrix; no strata flag flips).
#
# cf-160 C02 (2026-11-28) re-aimed half 2: the RADIANCE side of this file now
# reads services/gpu/prod/values.yaml and the GPU render (the fleet relocated
# there — release names gpu-radiance-*), while half 1's STRATA surface stays
# gpu-ai byte-for-byte (C04 retires only its claim pair). The coexistence
# sentence itself survives: on gpu, radiance hops and the cross-cluster strata
# hop share one router; on gpu-ai, strata stands alone.
#
# Red state at handoff (designed): the strata baseline + enable-set legs are
# GREEN NOW (they must STAY green — a red there names a chunk that touched
# strata, which review rejects); the radiance-entry legs went green with
# C04's landed values edit.
#
# Run with the suite (per-directory): python3 -m pytest charts/llama-swap/tests -v

from __future__ import annotations

import copy
import re
import sys

import pytest
import yaml

import llama_swap_testlib as L
import strata_testlib as S

# cross-chart import idiom test_c04_strata_claim.py / test_cf143_naming_flip.py use
_amd_tests = L.REPO_ROOT / "charts" / "amd-gpu" / "tests"
if str(_amd_tests) not in sys.path:
    sys.path.insert(0, str(_amd_tests))
import amd_gpu_testlib as A  # noqa: E402

_ok, _ok_reason = L.helm_ready()
helm_mark = pytest.mark.skipif(not _ok, reason=_ok_reason)

BASELINE = L.TESTS_DIR / "evidence" / "cf143-pre-ticket-strata" / "gpu-ai.strata-docs.yaml"
GPU_CUSTOM_VALUES = L.REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"
GPU_SERVICE = L.REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
BASE_APPSET = L.REPO_ROOT / "charts" / "base" / "templates" / "appset-charts.yaml"
CUSTOM_VALUES = L.REPO_ROOT / "custom-values" / "gpu-ai" / "prod-values.yaml"


def _svc() -> dict:
    """The gpu-ai service values — authority for the STRATA side (strata stays
    APU-side on gpu-ai through cf-160).""" 
    return yaml.safe_load(S.SERVICE_VALUES.read_text())


def _gpu_svc() -> dict:
    """The gpu service values — authority for the RADIANCE side since cf-160 C02
    relocated the fleet (charts entries, lane blocks, hop hosts).""" 
    return yaml.safe_load(GPU_SERVICE.read_text())


def _strata_docs(docs) -> list:
    wanted = {("Deployment", S.STRATA_OBJECT_NAME), ("Service", S.STRATA_OBJECT_NAME),
              ("ConfigMap", S.CM_CONFIG), ("ConfigMap", S.CM_PROFILE)}
    picked = [d for d in docs if (d.get("kind"), (d.get("metadata") or {}).get("name")) in wanted]
    found = {(d["kind"], (d.get("metadata") or {}).get("name")) for d in picked}
    assert found == wanted, f"strata render legs missing from the live render: {sorted(wanted - found)}"
    return sorted(picked, key=lambda d: (d["kind"], d["metadata"]["name"]))


# --- half 1: strata renders AS TODAY ------------------------------------------


_C144_ROCR_SENTINEL = "ROCR_VISIBLE_DEVICES=__CF144_C03_CARVED__"


def _c144_carve_strix_rocr(doc: dict, side: str) -> dict:
    """cf-144 C03 sanctioned-divergence normalizer (DECISIONS P15/P16).

    Replaces, inside the strata-config ConfigMap's config.yaml string, the
    SINGLE ``- ROCR_VISIBLE_DEVICES=<idx>`` env item of the STRIX model block
    (``qwen3.8-flash-next-strata-strix:``) with a sentinel, and returns the
    doc copy. Identification is model-key + ROCR-token scoped — a blanket
    env-line or whole-strix-model exclusion would let other drift through,
    which is why the helper FAILS LOUD instead of no-op'ing when the block or
    the line shape is not found exactly once on EITHER side: zero hits means
    the oracle/render layout moved under the carve's feet (re-pin the helper,
    don't widen it), >1 hits means a second ROCr line appeared inside strix —
    exactly the unauthorized class the carve must not swallow."""
    data = doc.get("data") or {}
    cfg = data.get("config.yaml")
    assert isinstance(cfg, str), f"cf-144 carve/{side}: strata-config carries no config.yaml string"
    lines = cfg.split("\n")
    starts = [i for i, ln in enumerate(lines)
              if re.match(r'^  "?' + re.escape(S.STRIX_ID) + r'"?:\s*$', ln)]
    assert len(starts) == 1, (
        f"cf-144 carve/{side}: strix model key found {len(starts)}× at 2-indent in the "
        "config.yaml string, want exactly 1 — the model-block layout moved; re-pin THIS "
        "helper against the render shape, never widen the carve"
    )
    start = starts[0]
    end = next((i for i in range(start + 1, len(lines)) if re.match(r"^(?:\S|  [^ \t-])", lines[i])),
               len(lines))
    hits = [i for i in range(start, end)
            if re.match(r"^\s+- ROCR_VISIBLE_DEVICES=\S+$", lines[i])]
    assert len(hits) == 1, (
        f"cf-144 carve/{side}: strix model block carries {len(hits)} ROCR_VISIBLE_DEVICES "
        "env lines, want exactly 1 — the sanctioned divergence is that single line; a "
        "missing/duplicated shape here is layout drift, not a license to blanket-exclude"
    )
    lines[hits[0]] = f"    - {_C144_ROCR_SENTINEL}"
    return {**doc, "data": {**data, "config.yaml": "\n".join(lines)}}


def test_baseline_fixture_present():
    assert BASELINE.is_file(), (
        f"cf-143 C04: pre-ticket strata baseline {BASELINE} missing — fixture breakage, "
        "not a code red (test-session property; cf-143 test session, TEST_SPEC §12)"
    )


# --- C04 bounded delta (D17 + D26): the one-time divergence from the frozen
# pre-ticket baseline, encoded the way C03's delta budget is (DECISIONS D35
# doctrine): enumerated ruled leaves + planted-drift teeth, never a blanket
# "ignore strata resources" carve. ----------------------------------------------------------------


C04_POST_EVIDENCE = L.TESTS_DIR / "evidence" / "c04-post-ticket-strata" / "gpu-ai.strata-docs.yaml"

# The four leaves C04 (D17 claim + D26 park) moves against the pre-ticket
# baseline, in this file's leaf grammar. ERA RECORD (constants deleted by the
# cf-160 C04 review round, 2026-11-28, as dead after the legs re-aimed): the
# cf-143 C04/D17+D26 budget admitted FOUR leaves against the pre-ticket
# baseline — $.spec.replicas plus the r9700 requests/limits pair plus
# requests.memory (the cgroup ceiling riding INTO requests; the 110 number is
# pre-ticket chart truth, limits.memory 110Gi) — and its ruled map demanded
# replicas 0, claim 1 in both maps, requests.memory 110Gi. Both texts survive
# in the drift-leg and main-leg docstrings; keeping unreferenced maps would
# read as live law. The active shapes are the CF160_* below.

# cf-160 C02/C04 (2026-11-28) RE-PIN of the baseline budget: the radiance fleet
# left gpu-ai and the strata lane went APU-only — the D17 claim pair and its
# 110Gi requests MIRROR retired by deletion, returning those leaves to the
# PRE-TICKET baseline values (absent claim keys, chart-default requests.memory).
# Against the frozen baseline the ONLY sanctioned divergence is now the D26 park
# ($.spec.replicas 1->0): the claim and memory leaves must equal BASELINE again,
# so a strata that re-grows a claim here is the retired posture resurrected.
CF160_DEPLOY_BUDGET = frozenset({"$.spec.replicas"})

# Each ruled leaf must carry its RULED value, not merely "have moved" (the
# both-arms law from C03: an absent claim is as wrong as a second claim) —
# era: C04_RULED_VALUES demanded replicas 0, claim "1" both maps, requests
# 110Gi; deleted as dead above, the cf-160 map is the law.

# cf-160 C04 AC2/AC4 ruled values at the same leaf grammar: the claim keys go
# ABSENT ("None" once str()d), requests.memory returns to the chart claim-less
# default (64Gi — derived from the chart, never retyped), limits.memory keeps
# the 110Gi ceiling it always had chart-side, replicas stays 0.
CF160_RULED_VALUES = {
    "$.spec.replicas": "0",
    f'$.spec.template.spec.containers[0].resources.requests["{A.R9700_CLAIM}"]': "None",
    f'$.spec.template.spec.containers[0].resources.limits["{A.R9700_CLAIM}"]': "None",
    "$.spec.template.spec.containers[0].resources.requests.memory":
        str(((S.chart_values_dict().get("app-template") or {}).get("controllers", {})
             .get("strata", {}).get("containers", {}).get("strata", {})
             .get("resources", {}).get("requests", {}) or {}).get("memory")),
}
assert CF160_RULED_VALUES["$.spec.template.spec.containers[0].resources.requests.memory"] == "64Gi", (
    "cf-160 C04: the chart claim-less requests.memory is no longer 64Gi — re-read "
    "charts/llama-swap/values.yaml before touching this constant (the ceiling law moved with the default)"
)

# The cf-160 delta against the POST-C04 evidence fixture (the claim-era byte
# pin): the retirement removes exactly three leaves from that capture.
CF160_POST_EVIDENCE_BUDGET = frozenset({
    f'$.spec.template.spec.containers[0].resources.requests["{A.R9700_CLAIM}"]',
    f'$.spec.template.spec.containers[0].resources.limits["{A.R9700_CLAIM}"]',
    "$.spec.template.spec.containers[0].resources.requests.memory",
})


def _join(path: str, key) -> str:
    return f"{path}.{key}" if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", str(key)) \
        else f'{path}["{key}"]'


def _leaf_paths(node, path: str) -> set:
    if isinstance(node, dict) and node:
        return {p for k, v in node.items() for p in _leaf_paths(v, _join(path, k))}
    return {path}


def _leaf_diff(a, b, path: str = "$") -> set:
    """Leaf paths where two docs differ. Same list law as the C03 delta engine
    (charts/radiance/tests/test_c03_generic_shell.py): length change or scalar
    elements are OPAQUE at the list path; equal-length dict lists descend by
    index, so a swap inside a listed container stays nameable drift."""
    if isinstance(a, dict) and isinstance(b, dict):
        out = set()
        for k in sorted(set(a) | set(b)):
            p = _join(path, k)
            if k not in a:
                out |= _leaf_paths(b[k], p)
            elif k not in b:
                out |= _leaf_paths(a[k], p)
            else:
                out |= _leaf_diff(a[k], b[k], p)
        return out
    if isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            return {path}
        if a and all(isinstance(x, dict) for x in a) and all(isinstance(y, dict) for y in b):
            return {p for i, (x, y) in enumerate(zip(a, b)) for p in _leaf_diff(x, y, f"{path}[{i}]")}
        return {path} if a != b else set()
    return {path} if a != b else set()


def _docs_by_id(docs) -> dict:
    return {(d["kind"], (d.get("metadata") or {}).get("name")): d for d in docs}


def _ruled_value_checks(dep: dict) -> dict:
    """path -> live str-value for each budget leaf (the missing/value arm: the
    ruled moves must have LANDED with the ruled values)."""
    ci = dep["spec"]["template"]["spec"]["containers"][0]
    res = ci.get("resources") or {}
    req, lim = res.get("requests") or {}, res.get("limits") or {}
    return {
        "$.spec.replicas": str(dep["spec"].get("replicas")),
        f'$.spec.template.spec.containers[0].resources.requests["{A.R9700_CLAIM}"]': str(req.get(A.R9700_CLAIM)),
        f'$.spec.template.spec.containers[0].resources.limits["{A.R9700_CLAIM}"]': str(lim.get(A.R9700_CLAIM)),
        "$.spec.template.spec.containers[0].resources.requests.memory": str(req.get("memory")),
    }


@helm_mark
def test_strata_render_moves_from_pre_ticket_baseline_only_on_the_ruled_leaves():
    """C04 AC1/AC4 vs the FROZEN pre-ticket baseline (re-pinned from cf-143's
    whole-render byte-equality by D17 + D26 — the strata surface legitimately
    diverges now, and the divergence is the enumerated FOUR-LEAF budget: the
    claim pair positive-ADDED at count 1 (D17), replicas 1→0 (D26 K1 park),
    and requests.memory 64Gi→110Gi (the cgroup ceiling, whose number is
    PRE-TICKET chart truth: the baseline's own limits.memory is 110Gi — C04
    mirrors requests TO the existing ceiling, it invents nothing; the
    consequence, strata+fn being RAM-unschedulable together (110+110 >
    125.08 node RAM), is the never-co-exist law enforced a second time below
    the GPU claim's 1+2 > 2, and the only lawful bring-up (fn→0 first, C06
    runbook) fits with room: strata 110Gi + the always-on main pod's 4.125Gi
    requests on the same node). BOTH arms bind (C03 doctrine): NOTHING
    outside the budget may differ on ANY of the four docs (the two ConfigMaps
    and the Service carry ZERO budget — the cf-144 strix-ROCR carve stays
    applied to both sides for the config ConfigMap), and each ruled leaf must
    carry its ruled VALUE, not merely have moved. Dev's proof
    /tmp/opencode/c04/byte-equal-delta-proof.txt measured exactly these four
    leaves at the same paths."""
    assert BASELINE.is_file(), f"cf-143 C04: baseline fixture {BASELINE} missing"
    baseline = yaml.safe_load(BASELINE.read_text())
    assert isinstance(baseline, list), f"cf-143 C04: baseline fixture is {type(baseline).__name__}, want a list of docs"
    docs, _raw = S.render_service_overlay("gpu-ai")
    live = _docs_by_id(_strata_docs(docs))
    base = _docs_by_id(baseline)
    assert set(live) == set(base), f"strata doc set changed: {sorted(set(live) ^ set(base))}"
    unauthorized = []
    for doc_id in sorted(base):
        b, c = base[doc_id], live[doc_id]
        if doc_id == ("ConfigMap", S.CM_CONFIG):
            b = _c144_carve_strix_rocr(b, "baseline-oracle")
            c = _c144_carve_strix_rocr(c, "live-render")
        # cf-160 C04 re-pin: post-move, ONLY the park leaf may diverge
        # from the frozen baseline (CF160_DEPLOY_BUDGET); the pre-cf-160
        # four-leaf law above stays as the era record it evolved from.
        budget = CF160_DEPLOY_BUDGET if doc_id[0] == "Deployment" else frozenset()
        unauthorized += [f"{doc_id[1]}:{p}" for p in sorted(_leaf_diff(b, c) - budget)]
    assert not unauthorized, (
        f"cf-160 C04 / C04-D17+D26: strata render moved OUTSIDE the re-pinned budget (only the "
        f"park leaf may differ from the pre-ticket baseline now): {unauthorized}. "
        "The cf-143 waves are ADDITIVE and C04 rules exactly claims+park+memory-mirror; a "
        "fifth leaf here names an unauthorized strata change (review rejects outright). The "
        "cf-144 P15/P16 carve normalizes ONLY the strix ROCR_VISIBLE_DEVICES line inside "
        "strata-config (both sides sentinelled before this compare)"
    )
    dep = live[("Deployment", S.STRATA_OBJECT_NAME)]
    mismatches = {p: (CF160_RULED_VALUES[p], got) for p, got in _ruled_value_checks(dep).items()
                  if got != CF160_RULED_VALUES[p]}
    assert not mismatches, (
        f"cf-160 C04 AC2: strata leaves not landed at the claim-less ruled values (want/got): {mismatches} — "
        "the budget binds BOTH ways: NO amd.com claim in either map, the park at 0, requests.memory back "
        "to the chart claim-less default (the APU-only posture; designed-red naming C04 until it lands)"
    )


@helm_mark
def test_strata_render_byte_equal_to_post_c04_evidence():
    """The FORWARD byte-pin: the live strata docs equal the checked-in
    post-C04 evidence exactly (strix-ROCR carve applied to both sides). The
    budget absorbs ONE sanctioned divergence — the one C04 ruled — and this
    leg makes that absorption one-time: from C04 forward the strata surface
    is byte-pinned again (cf-143's Q5 doctrine continued against post-C04
    truth), so a future move reddens at full sensitivity instead of hiding
    inside the budget's arms. Re-pinning the evidence is a ruling-and-retest
    act, never a silent refresh."""
    assert C04_POST_EVIDENCE.is_file(), (
        f"C04: post-ticket strata evidence {C04_POST_EVIDENCE} missing — test-session "
        "artifact (chunks/C04.md Tests flip-list); re-capture per the provenance header in "
        "the evidence file itself, never hand-edit"
    )
    pinned = _docs_by_id(yaml.safe_load(C04_POST_EVIDENCE.read_text()))
    docs, _raw = S.render_service_overlay("gpu-ai")
    live = _docs_by_id(_strata_docs(docs))
    assert set(pinned) == set(live), f"strata doc set moved since C04: {sorted(set(pinned) ^ set(live))}"
    for doc_id in sorted(pinned):
        b, c = pinned[doc_id], live[doc_id]
        if doc_id == ("ConfigMap", S.CM_CONFIG):
            b = _c144_carve_strix_rocr(b, "evidence-side")
            c = _c144_carve_strix_rocr(c, "live-render")
        if doc_id[0] == "Deployment":
            # cf-160 C04 re-pin: the claim-era capture is the BASELINE of a
            # ruled three-leaf delta — the claim pair (both maps) and the
            # requests-mirror retirement. Anything else reddens, so the
            # forward byte-pin keeps FULL sensitivity outside the ruling.
            delta = _leaf_diff(b, c)
            stray = sorted(delta - CF160_POST_EVIDENCE_BUDGET)
            assert not stray, (
                f"cf-160 C04: strata {doc_id[0]}/{doc_id[1]} moved outside the claim-retirement delta "
                f"vs the post-C04 evidence: {stray}"
            )
            mismatches = {p: (got, CF160_RULED_VALUES[p]) for p, got in _ruled_value_checks(c).items()
                          if p in CF160_POST_EVIDENCE_BUDGET and got != CF160_RULED_VALUES[p]}
            assert not mismatches, f"cf-160 C04: retirement leaves not at claim-less values (got/want): {mismatches}"
            continue
        assert b == c, (
            f"strata {doc_id[0]}/{doc_id[1]} diverged from the post-C04 evidence — every strata "
            "surface move after C04 needs a ruling, a budget/legs update AND an evidence re-pin "
            "in the SAME test wave; a red here with no fresh ruling is unauthorized drift"
        )


@helm_mark
def test_c04_strata_budget_catches_planted_drift():
    """Teeth of the budget leg (the D31 half-tripwire class). Round-1 plants
    ran against the CLAIM-era LIVE render (cf-143 C04 had added the pair):
    image/profile/limits plants plus a PULLED requests claim — and the pull
    regressed that render to the FROZEN baseline's own claim-less shape, so
    the leaf diff vanished by construction and only the ruled-value arm (then
    expecting presence) could see it. cf-160 C04 flipped the shipped posture
    (APU-only: no claims, 64Gi request, park at 0), so the same pull-plant
    became unrunnable (KeyError — the live render carries no claim to pull)
    AND self-contradictory (the ruled map now demands ABSENCE while the plant
    assumed presence): no tree state could satisfy it. A bare pop() guard
    would "fix" the crash by making the catch read the BASE state, not the
    plant — vacuous. Re-aimed instead, to the modern law, with NO git reads:
      plant-4a RESURRECTS the claim pair synthetically — both arms must name
        it (leaf diff vs the claim-less baseline, and the ruled map's
        "None" expectation);
      plant-4b UN-PARKS replicas to the BASELINE's own value — the leaf diff
        vanishes by construction (budget-absorbed), so ONLY the ruled-value
        arm can catch: the erasure hole, re-pointed. If CF160_RULED_VALUES
        ever loosens, this assert fails loud — the tripwire guards itself.
    delta_of now runs the LIVE CF160_DEPLOY_BUDGET (the round-1 text still
    carried the pre-cf-160 four-leaf budget — era-drift found by the sweep),
    and the clean render must show a ZERO unauthorized delta first, proving
    the engine is not self-contradictory against the shipped posture."""
    docs, _raw = S.render_service_overlay("gpu-ai")
    base = _docs_by_id(yaml.safe_load(BASELINE.read_text()))
    clean = _docs_by_id(_strata_docs(docs))

    def delta_of(live: dict):
        bad = []
        for doc_id in base:
            b, c = base[doc_id], live[doc_id]
            if doc_id == ("ConfigMap", S.CM_CONFIG):
                b = _c144_carve_strix_rocr(b, "teeth-baseline")
                c = _c144_carve_strix_rocr(c, "teeth-live")
            budget = CF160_DEPLOY_BUDGET if doc_id[0] == "Deployment" else frozenset()
            bad += _leaf_diff(b, c) - budget
        return bad

    dep_id = ("Deployment", S.STRATA_OBJECT_NAME)

    # Engine sanity against the shipped posture: the clean live render differs
    # from the claim-era baseline ONLY inside the cf-160 budget.
    assert not delta_of(clean), (
        f"cf-160 C04 teeth harness: the UNPLANTED render shows unauthorized leaves {delta_of(clean)} — "
        "the engine contradicts the shipped posture (dev's C04 values or the baseline moved out of law)"
    )

    p = {k: copy.deepcopy(v) for k, v in clean.items()}
    dci = p[dep_id]["spec"]["template"]["spec"]["containers"][0]
    dci["image"] = str(dci.get("image", "")).rsplit(":", 1)[0] + ":planted"
    assert "$.spec.template.spec.containers[0].image" in delta_of(p), \
        "C04 teeth: planted image swap inside the ruled containers list passed as authorized"

    p = {k: copy.deepcopy(v) for k, v in clean.items()}
    cm_id = ("ConfigMap", S.CM_PROFILE)
    key = sorted(p[cm_id]["data"])[0]
    p[cm_id]["data"][key] += "\n# planted"
    assert _join("$.data", key) in delta_of(p), \
        "C04 teeth: planted profile-ConfigMap drift passed on the ZERO-budget side"

    p = {k: copy.deepcopy(v) for k, v in clean.items()}
    dci = p[dep_id]["spec"]["template"]["spec"]["containers"][0]
    assert (dci.get("resources") or {}).get("limits", {}).get("memory"), (
        "cf-160 C04 teeth harness: the live render carries no limits.memory — plant-3's premise died "
        "(the ceiling is chart truth; if the posture moved, re-aim THIS leg, don't guard the del)"
    )
    del dci["resources"]["limits"]["memory"]
    assert "$.spec.template.spec.containers[0].resources.limits.memory" in delta_of(p), \
        "C04 teeth: dropping the cgroup ceiling key erased its own diff — the one-sided leaf law is dead"

    # plant-4a: resurrect the retired claim pair (the APU-only law's inverse).
    p = {k: copy.deepcopy(v) for k, v in clean.items()}
    dci = p[dep_id]["spec"]["template"]["spec"]["containers"][0]
    res = dci.setdefault("resources", {})
    res.setdefault("requests", {})[A.R9700_CLAIM] = 1
    res.setdefault("limits", {})[A.R9700_CLAIM] = 1
    claim_paths = [f'$.spec.template.spec.containers[0].resources.{side}["{A.R9700_CLAIM}"]'
                   for side in ("requests", "limits")]
    caught_by_diff = [cp for cp in claim_paths if cp in delta_of(p)]
    assert caught_by_diff, (
        "cf-160 C04 teeth: a resurrected claim pair vanished from the budget diff — the leaf arm "
        "does not police the APU-only absence"
    )
    bad = {p2: (CF160_RULED_VALUES[p2], got) for p2, got in _ruled_value_checks(p[dep_id]).items()
           if p2 in claim_paths and got != CF160_RULED_VALUES[p2]}
    assert set(claim_paths) <= set(bad), (
        f"cf-160 C04 AC2 teeth: the ruled-value arm missed the planted claim pair, only {sorted(bad)} — "
        "the CF160_RULED_VALUES map no longer encodes claim-ABSENCE (the APU-only posture is unguarded)"
    )

    # plant-4b: the modern erasure case — UN-PARK replicas to the baseline's own
    # value. The leaf diff disappears (budget-absorbed AND equal to baseline), so
    # only the ruled-value arm can catch; if that arm decays, this assert reddens.
    base_replicas = base[dep_id]["spec"].get("replicas")
    p = {k: copy.deepcopy(v) for k, v in clean.items()}
    p[dep_id]["spec"]["replicas"] = base_replicas
    assert "$.spec.replicas" not in delta_of(p), (
        "cf-160 C04 teeth harness: the un-park plant left a BUDGET-SIDE diff — the erasure premise "
        "is false (budget or baseline moved); re-aim this leg, the ruled-arm catch below proves nothing"
    )
    bad = {p2: (CF160_RULED_VALUES[p2], got) for p2, got in _ruled_value_checks(p[dep_id]).items()
           if got != CF160_RULED_VALUES[p2]}
    assert "$.spec.replicas" in bad, (
        "cf-160 C04 AC4 teeth: an un-parked replicas plant invisible to the ruled-value arm — the "
        f"park-at-0 law is dead (CF160_RULED_VALUES says {CF160_RULED_VALUES['$.spec.replicas']!r}, "
        "the plant matched it, or the arm stopped reading the field)"
    )


def test_strata_enable_set_unchanged_seven_flags():
    """The seven default-OFF flags stay enabled:true in the service values —
    parse-compare against the checked expectation (the FLAG_PATHS table from
    strata's own consolidation law), no render needed."""
    block = _svc()["llama-swap"]

    def dig(doc, path: str):
        cur = doc
        for part in path.split("."):
            if not isinstance(cur, dict) or part not in cur:
                return None
            cur = cur[part]
        return cur

    flipped = []
    for fp in S.FLAG_PATHS:
        # FLAG_PATHS spell the chart-root key path (app-template.-prefixed) —
        # the service block nests the same tree under llama-swap:, so the
        # dig starts at llama-swap and keeps the full path.
        if dig(block, fp) is not True:
            flipped.append(fp)
    assert not flipped, (
        f"cf-143 C04/Q5: strata enable flags no longer true in the service values: {flipped} — "
        "the enable-set (121-197) is byte-stable through the radiance join"
    )


# --- half 2: radiance lands beside it ------------------------------------------


def test_radiance_charts_entry_internal_shape():
    """C04 AC4 trio leg 1: charts.radiance = {namespace: default,
    ServerSideApply: "false"} (gotcha 6: SSA "false" for the llama-swap
    family), no version/repository keys (internal chart)."""
    entry = (_gpu_svc().get("charts") or {}).get("radiance")
    assert entry is not None, (
        "cf-160 C02: charts.radiance entry missing from services/gpu/prod/values.yaml — the "
        "relocated trio leg is not wired (era: it sat in services/gpu-ai; C02 strips it there in "
        "the same commit — the parity grep pins the gpu-ai side)"
    )
    assert entry == {"namespace": "default", "ServerSideApply": "false"}, (
        f"cf-143 C04: charts.radiance is {entry}, want exactly "
        '{namespace: default, ServerSideApply: "false"} (internal-chart shape, gotcha 6)'
    )


def test_application_name_derivation_is_gpu_ai_radiance():
    """C04 AC4 (name evidence): the base appset template derives the
    Application name as {{serviceName}}-{{appName}} — gpu-radiance on the gpu
    cluster since cf-160 C02 (gpu-ai-radiance in the cf-143 era), always the
    peer URL's host — and renders internal entries (no version/repository) as
    a git path source; the same read C07's n1 needle pins for amd-gpu."""
    text = BASE_APPSET.read_text()
    assert 'name: "{{ `{{ .serviceName }}` }}-{{ `{{ .appName }}` }}"' in text, (
        "cf-143 C04: the base appset Application-name derivation changed — re-read "
        "charts/base/templates/appset-charts.yaml and re-pin the peer-URL reasoning"
    )
    assert re.search(r"- repoURL: '.*hasKey \. \"repository\".*services\.repo.*'", text), (
        "cf-143 C04: the appset repoURL branch (repository ? external : git repo) changed "
        "shape — internal entries (charts.radiance) resolve to services.repo + path"
    )


def test_service_radiance_block_scalars_only_and_dual_edit():
    """C04 task 2 + AC5, C03 carrier re-aim: top-level radiance: block —
    the deep-merge REPLACE law (gotcha 3) in its POST-C03 form. The block is
    no longer scalars-only (the lane's mechanism now lives here: args + the
    staging command), so the law moved from "no lists" to "no list path the
    chart shell also defines" — a block list colliding with a chart mechanism
    list would silently REPLACE it. The modelPath anchor moved into the block
    with the lane, so the dual-edit equality is block-internal: the anchor and
    the serve --model are equal bytes. NO rocrVisibleDevices key (no env on
    the named-pool path) — unchanged."""
    block = _gpu_svc().get("radiance")
    assert isinstance(block, dict), (
        "cf-160 C02: no top-level radiance: values block in services/gpu/prod/values.yaml — "
        "the relocated lane subtree has not landed (service half of the chart-into-appset wiring)"
    )

    def walk(node, path=""):
        if isinstance(node, dict):
            for k, v in node.items():
                yield from walk(v, f"{path}.{k}")
        elif isinstance(node, list):
            yield path, "list"

    sub = block.get("app-template") or {}
    list_paths = sorted(p for p, kind in walk(sub) if kind == "list")
    chart_values = L.REPO_ROOT / "charts" / "radiance" / "values.yaml"
    assert chart_values.is_file(), (
        "cf-143 C04: charts/radiance/values.yaml missing — C02 must land first (wave 2 dep); "
        "the merge-collision check has no chart side to compare against"
    )
    chart_at = yaml.safe_load(chart_values.read_text()).get("app-template") or {}
    chart_list_paths = {p for p, kind in walk(chart_at) if kind == "list"}
    collisions = sorted(set(list_paths) & chart_list_paths)
    assert not collisions, (
        f"cf-143 C04/C03: block list paths {collisions} also exist chart-side — helm deep-merge "
        "REPLACES lists wholesale, so a collision silently drops the chart's mechanism list "
        "(the block may carry lists only at paths the mechanism-only shell does not define)"
    )
    assert "rocrVisibleDevices" not in sub, (
        "cf-143 C04: radiance service block re-pins rocrVisibleDevices — the named-pool "
        "path sets no ROCr/HIP env (C02 absence law)"
    )
    ctrl = (sub.get("controllers") or {}).get("radiance") or {}
    serve_ctr = (ctrl.get("containers") or {}).get("radiance") or {}
    # D43 (2026-11-22) re-aim of the AC5 dual-edit arm, era law intact: the
    # block's --model literal retired with the rendered argv — the serve path
    # now reaches the engine as the RADIANCE_MODEL_PATH env, and the
    # composed-vector side of the anchor lives in the radiance suite
    # (sandbox harness). Here the block-internal equality is anchor == env,
    # plus the D43 bar that the block authors NO serve args array at all.
    assert "args" not in serve_ctr, (
        "C04 AC5/D43: the radiance block still authors a serve args array — the argv moved "
        "into the chart-owned compose wrapper; the block's channel for the served pack is env "
        "(designed-red naming dev round 3)"
    )
    benv = {e.get("name"): e.get("value") for e in serve_ctr.get("env") or []}
    model = benv.get("RADIANCE_MODEL_PATH")
    assert model is not None and sub.get("modelPath") == model, (
        f"cf-143 C04 AC5 / D43: block modelPath {sub.get('modelPath')!r} != block env "
        f"RADIANCE_MODEL_PATH {model!r} — the anchor and the serve path are a DUAL edit; env "
        "is the serve path's block-side home since D43 (designed-red naming dev round 3 while "
        "the lane env has not landed)"
    )


def test_no_radiance_ingress_host_and_two_skip_comments():
    """C04 AC4 trio leg 3 (the documented skip): NO radiance key under
    ingress.subdomains, and the subdomains block now carries TWO internal-
    only skip comments (strata's Q4 stays as-is + radiance's mirror)."""
    svc = _svc()
    subs = (svc.get("ingress") or {}).get("subdomains") or {}
    offenders = [k for k in subs if "radiance" in k]
    assert not offenders, f"cf-143 C04: ingress.subdomains carries {offenders} — radiance is internal-only (Q4 mirror)"
    text = S.SERVICE_VALUES.read_text()
    m = re.search(r"^\s*subdomains:\s*$", text, re.M)
    assert m, "cf-143 C04: no ingress.subdomains block to search for the skip comments"
    rest = text[m.end():]
    stop = re.search(r"^[a-z]", rest, re.M)
    region = rest[: stop.start() if stop else len(rest)]
    comment_lines = [ln for ln in region.splitlines() if ln.lstrip().startswith("#")]
    radiance_skips = [ln for ln in comment_lines if "radiance" in ln.lower()]
    strata_skips = [ln for ln in comment_lines if "strata" in ln.lower()]
    assert radiance_skips, (
        "cf-143 C04: no radiance internal-only skip comment in the subdomains block "
        "(the D7/Q4 precedent text mirrored — trio law's documented skip)"
    )
    assert strata_skips, "cf-143 C04: the strata Q4 skip comment vanished — that block is byte-stable (Q5)"


def test_custom_values_gains_no_radiance_key():
    """D8: keyless + ungated packs = no secret surface = no custom-values leg
    (the trio law's secrets-condition documented in the chunk). C15 NOTE: the
    "radiance" SUBSTRING check already covers any radiance-q27 key — the
    fourth D8 leg stays UNMOVED and is deliberately NOT widened to name
    q27 specifically (we ship no secret, so no q27 key may appear at all)."""
    text = CUSTOM_VALUES.read_text()
    assert "radiance" not in text.lower(), (
        "cf-143 C04/D8: custom-values/gpu-ai/prod-values.yaml gained a radiance key — "
        "the lane ships no secrets; a bitwardenId here contradicts D8"
    )
    # cf-160 C02: the relocation does not change the secrets posture — the
    # packs ride ungated to gpu, so the GPU twin must be just as radiance-free
    # (and adding an OVERRIDE_VIA_CUSTOM_VALUES placeholder without a twin here
    # would break the 1:1 law — radiance-relocation.sh greps the pair).
    gpu_text = GPU_CUSTOM_VALUES.read_text()
    assert "radiance" not in gpu_text.lower(), (
        "cf-160 C02/D8: custom-values/gpu/prod-values.yaml gained a radiance key — relocated packs "
        "stay ungated (D8); the trio skip is documented, not secret-carrying"
    )


def test_gpu_ingress_gains_no_radiance_host():
    """cf-160 C02 (internal-only travels with the fleet): the gpu
    ingress.subdomains must carry NO radiance key either — lane pods reach
    the world only through the gpu router's peers hops. The gpu-side skip
    PROSE mirror is C03's ingress-annotation task; this leg is the shape bar
    that holds from the moment the lanes land."""
    subs = (_gpu_svc().get("ingress") or {}).get("subdomains") or {}
    offenders = [k for k in subs if "radiance" in k]
    assert not offenders, (
        f"cf-160 C02: gpu ingress.subdomains carries {offenders} — radiance stays internal-only on "
        "the new home too (the D7/Q4 law moved with the lanes)"
    )


# --- cf-143 C15: the q27 siblings of the coexistence laws -------------------------


def test_c15_no_radiance_q27_ingress_host_and_q27_skip_comment():
    """C15 D4/T2 (the third-peer wave's coexistence half): NO radiance-q27
    key under ingress.subdomains (the proxy leg STAYS skipped — D56(8),
    internal-only like fn), AND the subdomains region carries the q27 skip
    sentence beside the radiance/vllm/strata mirrors. The skip-comment arm
    is DESIGNED-RED until dev D4 lands the comment; the no-host arm is green
    now and must STAY green (a proxy entry invented for q27 is the drift).
    The scalars-only leg above stays SCOPED to the fn radiance subtree: the
    q27 overlay REPLACES LISTS (args + init command) BY DESIGN — the
    anchor-trap law makes scalars useless there (D56(1); TEST_SPEC §12.15)."""
    svc = _svc()
    subs = (svc.get("ingress") or {}).get("subdomains") or {}
    offenders = [k for k in subs if "radiance-q27" in k]
    assert not offenders, f"cf-143 C15: ingress.subdomains carries {offenders} — q27 is internal-only too (D56(8))"
    text = S.SERVICE_VALUES.read_text()
    m = re.search(r"^\s*subdomains:\s*$", text, re.M)
    assert m, "cf-143 C15: no ingress.subdomains block to search for the q27 skip comment"
    rest = text[m.end():]
    stop = re.search(r"^[a-z]", rest, re.M)
    region = rest[: stop.start() if stop else len(rest)]
    comment_lines = [ln for ln in region.splitlines() if ln.lstrip().startswith("#")]
    q27_skips = [ln for ln in comment_lines if "radiance-q27" in ln.lower() or ("q27" in ln.lower() and "radiance" in ln.lower())]
    assert q27_skips, (
        "cf-143 C15: no radiance-q27 internal-only skip comment in the subdomains block — "
        "dev D4 lands the mirror sentence ('deliberately NO radiance-q27 host either'); "
        "designed-red naming C15 until it does"
    )


@helm_mark
def test_radiance_id_stays_out_of_the_outer_matrix_and_models():
    """Peer law (RESEARCH 'Catalog/matrix anchors'): peer models stay OUT of
    the outer matrix; the outer config gains no radiance rung. cf-160 C02
    re-aims the render at gpu — the shadow law lives where the radiance hops
    now live."""
    cfg = L.rendered_config("gpu")
    models = set(L.all_models_of(cfg))
    served_id = "qwen3.8-flash-next-radiance"
    assert served_id not in models, (
        f"cf-143 C04 / cf-160: {served_id} rendered as an OUTER llama-swap model — the peer join "
        "must not register it in the outer models map (local ids would shadow the peer)"
    )
    matrix = cfg.get("matrix") or {}
    vars_blob = yaml.safe_dump(matrix.get("vars") or {}) + yaml.safe_dump(matrix.get("sets") or {})
    assert served_id not in vars_blob, (
        "cf-143 C04: the radiance id joined a matrix var/set — peers are not matrix members"
    )
    # Neither disables the other: the strata peer is live in the SAME render
    # the radiance hops serve beside. cf-160 C02 moved the coexistence to gpu
    # (radiance hops + the one cross-cluster strata hop); on gpu-ai, strata
    # stands alone (C04) and the strip legs own that side.
    peers = cfg.get("peers") or {}
    assert "strata" in peers, (
        "cf-160 C02: peers.strata gone from the gpu render — the cross-cluster hop is part of the "
        "relocation wave; nothing in this ticket disables strata"
    )
    assert peers.get("strata", {}).get("proxy") == "https://ai-llama-swap.spencerslab.com", (
        "cf-160 C02 AC6: the gpu strata hop is not the cross-cluster target — coexistence law needs "
        "the hop present AND pointed at gpu-ai's surviving router host"
    )


@helm_mark
def test_c15_q27_id_stays_out_of_the_outer_matrix_and_models():
    """C15 T2 (q27 sibling of the :223-240 idiom): the peers join is not a
    matrix join — the q27 wire id must never register in the outer models
    map or a matrix var/set (local ids would shadow the peer, the R3 Q5.2
    precedence law the fn leg mirrors). Green today (the id serves nowhere
    outer yet); it exists to catch dev D3 registering q27 wrong. cf-160 C02
    re-aims the render at gpu — the shadow law follows the hops."""
    cfg = L.rendered_config("gpu")
    models = set(L.all_models_of(cfg))
    served_id = "qwen3.8-27b-radiance"
    assert served_id not in models, (
        f"cf-143 C15: {served_id} rendered as an OUTER llama-swap model — the q27 peer join "
        "must not register it in the outer models map (shadow class, fn precedent)"
    )
    matrix = cfg.get("matrix") or {}
    vars_blob = yaml.safe_dump(matrix.get("vars") or {}) + yaml.safe_dump(matrix.get("sets") or {})
    assert served_id not in vars_blob, (
        "cf-143 C15: the q27 id joined a matrix var/set — peers are not matrix members (D56(8))"
    )
