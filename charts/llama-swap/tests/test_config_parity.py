# C02 declared-half parity contract: the NEW schema-rendered config.yaml must
# be semantically identical per cluster to the captured golden (pre-change
# render). One test per acceptance criterion of chunks/C02.md (1-5).
#
# Why several of these are green at test-write time: the goldens were captured
# from the CURRENT chart before any dev edit (the plan's timing constraint), so
# render-vs-golden is trivially equal today. They are preservation contracts —
# they turn red only when C02/C03/C04 change a consumer-visible byte of the
# config surface. The C02 work that is NOT yet done (the schema itself) is
# pinned red by test_config_schema.py; per-test expected states are recorded
# in TEST_SPEC.md.
#
# Skipped when the helm binary or the chart's app-template dependency is
# missing (same gate as test_render.py; CI installs both).

from __future__ import annotations

import re
import subprocess

import pytest

import llama_swap_testlib as L

_ok, _reason = L.helm_ready()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

CLUSTERS = ["gpu", "gpu-ai"]

# Consumer-critical alias surface (C02 acceptance 3): clients configured before
# quant-suffixed IDs (OpenWebUI/Pictaria/Immich/HA routing) keep resolving.
# value = the cluster whose render must carry the alias.
BACKCOMPAT_ALIASES = {
    "qwen3-vl-4b": "gpu",           # chart models -> every cluster
    "qwen3-vl-8b": "gpu",
    "qwen3-vl-30b-a3b": "gpu",
    "qwen3.8": "gpu-ai",            # gpu-ai-only (qwen38-orca)
    "local/qwen3.8-27b": "gpu-ai",
}

# Fail-fast disabled shape as rendered today (C02 acceptance 4, byte-exact):
# a single /bin/sh -c invocation whose script is one echo-to-stderr + exit 1.
_FAILFAST = re.compile(r'^/bin/sh -c "echo \'.*\' >&2; exit 1"\n?$')

# cf-105 C03 era chain (2026-11-05 gpu-ai golden re-capture, TEST_SPEC §10):
# the re-captured gpu-ai golden is the FULL 60-ID catalog, not the pre-change
# 55. Additive-only law: the 55 (40 chart + 15 gpu-ai-local) loses exactly
# the 13 ruled REMOVED ids it still carried and gains exactly the 18 rungs
# that had landed in service values before the capture — the cf-86 pair plus
# the C04-era gpu-ai set. Derived from the frozen tables, never a re-typed
# list, so a table drift or a golden id-swap at constant 60 stays red.
C03_GOLDEN_ERA_ADDITIONS = set(L.CF86_NEW_IDS) | set(L.C04_NEW_IDS["gpu-ai"])


def _first_diff_key(a, b, prefix=""):
    if a == b:
        return None
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b), key=str):
            if k not in a:
                return f"{prefix}{k} (added)"
            if k not in b:
                return f"{prefix}{k} (removed)"
            d = _first_diff_key(a[k], b[k], f"{prefix}{k}.")
            if d:
                return d
        return None
    return prefix or "<value>"


# --- criterion 1: lint + the four renders pass ------------------------------


def test_c02_1_helm_lint_passes():
    out = subprocess.run(["helm", "lint", str(L.CHART_DIR)], capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, out.stdout + out.stderr


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_1_cluster_render_produces_configmap(cluster):
    # render_docs() raises AssertionError on helm rc != 0; the CM lookup proves
    # the documented per-cluster extract-and-render lands a llama-swap config.
    cfg = L.rendered_config(cluster)
    assert cfg, f"{cluster}: rendered config.yaml is empty"


# --- criterion 2: normalized parity ------------------------------------------


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_2_model_id_sets_equal(cluster):
    """P1 (REPLAN CR2, amendment G/H 2026-10-24): every cluster render carries
    EXACTLY the frozen 58-ID catalog — the superset pattern means gpu also
    renders the gpu-ai-local rungs as echoes and both drop the ruled 13.
    Red at CA1 handoff: CA2 (catalog conversion) + CA3 (removals) not landed."""
    fresh = set(L.all_models_of(L.rendered_config(cluster)))
    assert fresh == set(L.CATALOG_IDS), (
        f"{cluster}: rendered ID set diverges from the frozen CATALOG "
        f"(missing {sorted(set(L.CATALOG_IDS) - fresh)}, "
        f"unexpected {sorted(fresh - set(L.CATALOG_IDS))}) — awaiting CA2/CA3"
    )


def test_repl_tables_match_frozen_decisions():
    """Acceptance-5 support: the frozen tables must equal the arithmetic the
    user ruled (58 = golden-union - removed + C04-approved-new; gpu partition
    34+24). Pure table audit against the byte-untouched goldens — GREEN at
    handoff by design; it fails only if a table drifts from the rulings.
    cf-86 amendment (2026-10-29): the two new heretic rungs postdate the
    goldens, so the identity is golden-union − removed + CF86_NEW_IDS and the
    partition is 34+26 (DECISIONS 'cf-86 model/source decisions').
    cf-105 C03 era chain (2026-11-05 re-capture): the gpu-ai golden IS the
    full catalog now, so the cf-86 rungs sit inside it — the "new relative to
    the goldens" sanity flips to containment, and the CATALOG identity below
    keeps biting both ways."""
    g = set(L.all_models_of(L.golden_config("gpu")))
    a = set(L.all_models_of(L.golden_config("gpu-ai")))
    c04_new = set(L.C04_NEW_IDS["gpu-ai"]) - set(L.C04_LADDER_35B_IDS) | set(L.C04_LADDER_35B_IDS)
    derived = (g | a | c04_new) - set(L.REMOVED_IDS)
    assert set(L.CF86_NEW_IDS) <= a, "cf-86 rungs missing from the re-captured gpu-ai golden — era chain broken"
    assert derived | set(L.CF86_NEW_IDS) == set(L.CATALOG_IDS), f"CATALOG drift: {derived | set(L.CF86_NEW_IDS) ^ set(L.CATALOG_IDS)}"
    assert len(L.REMOVED_IDS) == 13
    # era chain: the re-captured gpu-ai golden is post-deletion, so the 4
    # REMOVED ids that lived only in the pre-capture gpu-ai golden are now
    # witnessed by the gpu-ai-local plan inventory; the 9 chart-side ones
    # still sit in the unchanged gpu golden.
    # AD-388 C04 golden re-capture (dated, owner ruling 2026-12-19): the gpu
    # golden now renders the full 60-ID catalog (P1 law — echoes included,
    # removed ids absent in any form), so the chart-side REMOVED ids are
    # witnessed by the CHART_MODEL_IDS inventory table instead of the golden;
    # the gpu-ai-side four stay witnessed by GPUAI_LOCAL_IDS.
    assert set(L.REMOVED_IDS) <= g | set(L.GPUAI_LOCAL_IDS) | set(L.CHART_MODEL_IDS), (
        "a REMOVED id is witnessed by neither golden nor the frozen inventory "
        "tables — table wrong"
    )
    # AD-388 C04 (owner ruling 2026-12-19, dated): the gpu partition moves
    # 34+26 -> 35+25 — the embedding rung leaves the echo side and joins the
    # enabled side (family flip + chart-default main-set term).
    # AD-401 (2026-12-21): the three breakout rungs join the echo side
    # (disabled families on both boxes) — the enabled side stays 35.
    assert len(L.GPU_ENABLED_IDS) == 35 and len(L.GPU_ECHO_IDS) == 28
    assert set(L.ENABLEMENT["gpu-ai"]["enabled"]) == set(L.CATALOG_IDS)
    assert not L.ENABLEMENT["gpu-ai"]["echo"]
    assert set(L.GPUAI_LOCAL_CATALOG_IDS) <= set(L.GPU_ECHO_IDS), "gpu-ai-local rungs are gpu echoes (P5)"
    assert set(L.GPU_DISABLED_IDS) <= set(L.GPU_ECHO_IDS), "legacy golden echoes stay echoed on gpu"
    # legacy byte-pinned echoes: the 3 survivors are golden echoes today...
    for mid in L.GPU_DISABLED_IDS:
        assert L.is_echo_cmd(L.all_models_of(L.golden_config("gpu"))[mid]["cmd"])
    # ...and exactly the 3 pre-replan golden echoes that survive the ruling.
    assert set(L.GPU_DISABLED_IDS_PRE_REPLAN) - set(L.REMOVED_IDS) == set(L.GPU_DISABLED_IDS)


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_P4_removed_ids_absent_in_any_form(cluster):
    """P4 (CR3 frozen 13): absent from models, from matrix.vars values, from
    preload — 'removed' means not routable under any reference (dangling
    matrix vars are a v262 hard load error, closure test re-pins consistency).
    Red at CA1 handoff: names CA3 scope."""
    cfg = L.rendered_config(cluster)
    ids = set(L.all_models_of(cfg))
    hit = ids & set(L.REMOVED_IDS)
    varhit = {k: v for k, v in ((cfg.get("matrix") or {}).get("vars") or {}).items() if v in L.REMOVED_IDS}
    prehit = set((((cfg.get("hooks") or {}).get("on_startup") or {}).get("preload") or [])) & set(L.REMOVED_IDS)
    assert not hit and not varhit and not prehit, (
        f"{cluster}: REMOVED ids still referenced — models {sorted(hit)}, "
        f"matrix vars {varhit}, preload {sorted(prehit)} — awaiting CA3"
    )


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_P5_offcluster_catalog_ids_echo_shaped(cluster):
    """P5 (CR2): catalog IDs that postdate the golden render as fail-fast
    ECHOES on clusters that don't enable them (shape + id-prefixed message;
    the default message text is NOT golden-pinned), and as live cmds where
    enabled. The CA1 isolation flip: absent -> present-as-echo.
    Red at CA1 handoff: names CA2 scope (gpu side)."""
    golden = set(L.all_models_of(L.golden_config(cluster)))
    fresh = L.all_models_of(L.rendered_config(cluster))
    enabled = set(L.ENABLEMENT[cluster]["enabled"])
    for mid in sorted(set(L.CATALOG_IDS) - golden):
        assert mid in fresh, f"{cluster}: catalog id {mid} not rendered at all (P5: echoes must be present; awaiting CA2)"
        echo = L.is_echo_cmd(fresh[mid]["cmd"])
        if mid in enabled:
            assert not echo, f"{cluster}/{mid}: ENABLED rung rendered as echo — enablement wrong"
        else:
            assert echo and mid in fresh[mid]["cmd"], (
                f"{cluster}/{mid}: off-cluster catalog rung must be id-prefixed fail-fast echo"
            )


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_2_cmd_flag_multisets_parity(cluster):
    """cmd equality = shlex token MULTISET per model (plan risks: normalized-
    token equality, not byte equality — the schema re-wraps lines and may
    reorder segments; llama.cpp is rightmost-wins so order is not contractual)."""
    golden = L.model_tokens(L.all_models_of(L.golden_config(cluster)))
    fresh = L.model_tokens(L.all_models_of(L.rendered_config(cluster)))
    diffs = []
    # P2: surviving (not REMOVED) golden models keep EXACT token-multiset
    # equality (amendment H: the bar itself is unchanged — REMOVED ids leave
    # the loop because P1/P4 remove them from the render, not because the
    # equality was loosened).
    for mid in sorted(set(golden) & set(fresh) - set(L.REMOVED_IDS)):
        g, f = golden[mid]["cmd"], fresh[mid]["cmd"]
        if g != f:
            missing = list((g - f).elements())
            extra = list((f - g).elements())
            diffs.append(
                f"model {mid!r}: golden-only tokens {missing[:12]}, render-only tokens {extra[:12]}"
            )
    assert not diffs, f"{cluster}: cmd token multisets diverge:\n" + "\n".join(diffs)


DISPLAY_FIELDS = ("name", "description")


def _strip_display(rest: dict) -> dict:
    return {k: v for k, v in rest.items() if k not in DISPLAY_FIELDS}


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_2_per_model_fields_deep_equal(cluster):
    """ttl/proxy/aliases/capabilities/checkEndpoint/filters/env — every non-cmd
    model key EXCEPT display text — deep-equal vs golden.

    CR5 display excision (amendment P, user-ratified 2026-10-24: "RELAX P2 for
    display fields"): name/description leave this comparison so the template
    grammar may recompose picker text. This is the amendment's ONLY assertion-
    scope removal and it is COMPENSATED, not bare: presence on all 58 rungs
    (test_cr5_display_presence), grammar shape (test_cr5_display_name_grammar /
    test_cr5_ladder_descriptions_mention_tag), and a user-reviewed per-id
    before/after display table gating the PR (plan CR5 bar 2). IDs, aliases,
    cmd tokens (P2 above — untouched), echo byte-strings (P3), P4/P5/P6 stay
    UNBENTED golden pins.

    C01 proxy supersession (amendment §7sexies, 2026-10-25): the golden pinned
    `proxy: http://localhost:${PORT}` on its echo entries — the pre-check
    binary's tolerance, not a load-safety truth (DECISIONS falsified
    assumption 2). The validator-bearing binary rejects a ${PORT} proxy on a
    portless cmd, so `proxy` leaves THIS comparison for exactly the entries
    whose fresh render is echo-shaped (at handoff: the 3 GPU_DISABLED_IDS
    survivors on gpu); live entries and every other field stay UNBENTED.
    COMPENSATED, not bare: test_boot_safety.py owns the fresh-side proxy bar
    (effective proxy ${PORT}-free on every echo entry; red on gpu at
    handoff, names C02)."""
    golden_raw = L.all_models_of(L.golden_config(cluster))
    fresh_raw = L.all_models_of(L.rendered_config(cluster))
    golden = L.model_tokens(golden_raw)
    fresh = L.model_tokens(fresh_raw)
    problems = []
    for mid in sorted(set(golden) & set(fresh) - set(L.REMOVED_IDS)):  # P2 fields half
        g_rest, f_rest = _strip_display(golden[mid]["rest"]), _strip_display(fresh[mid]["rest"])
        if L.is_echo_cmd(fresh_raw[mid].get("cmd") or ""):
            # §7sexies carve — see docstring supersession paragraph.
            g_rest = {k: v for k, v in g_rest.items() if k != "proxy"}
            f_rest = {k: v for k, v in f_rest.items() if k != "proxy"}
        if g_rest != f_rest:
            problems.append(f"{mid}: {_first_diff_key(g_rest, f_rest)}")
    assert not problems, f"{cluster}: per-model field divergence:\n" + "\n".join(problems)


def _ws_norm(macros: dict) -> dict:
    """Macro equality up to intra-line whitespace: toYaml of a rewritten values
    file may re-indent continuation lines without changing the flag stream the
    macro expands to (llama-swap splits on whitespace)."""
    return {k: re.sub(r"[ \t]+", " ", (v or "").strip()) for k, v in (macros or {}).items()}


def _assert_matrix_preserved(cluster: str, g: dict, f: dict) -> None:
    """Golden-matrix SURVIVAL expressed as additive preservation
    (coord-routed defect E amendment, 2026-10-23): every golden var must map
    to the same model ID and every golden set must keep its full membership.
    Whole-matrix equality was unsatisfiable from C04 onward BY DESIGN —
    chunks/C04.md tasks require new vars and main/solo alternation additions;
    exactness of the NEW memberships is pinned by test_new_roster's placement
    tests (division of labor preserved)."""
    gvars = (g.get("matrix") or {}).get("vars") or {}
    fvars = (f.get("matrix") or {}).get("vars") or {}
    # P6 (amendment H): additive preservation MODULO REMOVED — CA3 legitimately
    # drops coder/kat/qwen3-text vars and set tokens (dangling vars would be a
    # v262 load error); every OTHER golden var must map unchanged.
    changed = {k: (v, fvars.get(k)) for k, v in gvars.items()
               if v not in L.REMOVED_IDS and fvars.get(k) != v}
    assert not changed, f"{cluster}: surviving golden matrix vars changed/removed: {changed}"
    gsets = (g.get("matrix") or {}).get("sets") or {}
    fsets = (f.get("matrix") or {}).get("sets") or {}
    assert set(gsets) <= set(fsets), (
        f"{cluster}: golden matrix sets vanished: {sorted(set(gsets) - set(fsets))}"
    )
    for name in gsets:
        lost = L.matrix_member_ids(g, name) - L.matrix_member_ids(f, name) - set(L.REMOVED_IDS)
        assert not lost, f"{cluster}: matrix set {name} dropped surviving golden members: {sorted(lost)}"


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_2_config_layer_macros_matrix_hooks_scalars(cluster):
    g = L.golden_config(cluster)
    f = L.rendered_config(cluster)
    assert _ws_norm(g.get("macros")) == _ws_norm(f.get("macros")), (
        f"{cluster}: macros diverge (whitespace-normalized)"
    )
    _assert_matrix_preserved(cluster, g, f)
    assert g.get("hooks") == f.get("hooks"), f"{cluster}: hooks diverged"
    skip = {"models", "macros", "matrix", "hooks"}
    g_scalars = {k: v for k, v in g.items() if k not in skip}
    f_scalars = {k: v for k, v in f.items() if k not in skip}
    # cf-77 peers allowance (test-session-authored; see the evidence file):
    # `peers` is the one additive top-level delta the golden tolerates, and
    # only on gpu-ai — popping it here keeps the pre-existing strict equality
    # for everything else while _assert_strata_peers pins the delta exactly.
    # Run-2 (Q-C consolidation) re-authored the evidence's proxy URL; r2-C03
    # has since flipped the service values to match it.
    # cf-105 C03: the re-captured golden CARRIES peers too, so both sides are
    # popped — the golden block is the era pin, deep-equal in the helper.
    g_peers = g_scalars.pop("peers", None)
    f_peers = f_scalars.pop("peers", None)
    _assert_strata_peers(cluster, f_peers, g_peers)
    assert g_scalars == f_scalars, (
        f"{cluster}: top-level config keys diverged: {_first_diff_key(g_scalars, f_scalars)}"
    )


_STRATA_PEERS_EVIDENCE = L.TESTS_DIR / "evidence" / "strata-peers-expected.yaml"


def _assert_strata_peers(cluster: str, peers, golden_peers) -> None:
    import yaml
    expected = yaml.safe_load(_STRATA_PEERS_EVIDENCE.read_text())["strata"]
    if cluster == "gpu":
        # cf-160 C02: gpu is the radiance home — the peers subtree is the FOUR
        # relocated in-cluster hops plus the ONE cross-cluster strata hop
        # (batched Q3: in-cluster radiance hops + one strata hop; the
        # cross-cluster target ai-llama-swap.spencerslab.com is gpu-ai's sole
        # surviving public router host — the no-precedent hop, DECISIONS
        # 2026-11-28). cf-161 C03 adds the rebased fifth radiance hop
        # (radiance-q27-i4r, gpu-homed by the rebase — U-6's unmerged
        # gpu-ai-era sixth key was deleted, its dtype id barred): gpu's wave
        # is SIX keys now by ruling.
        # [2026-12-07 cf-178 owner ruling D35, dated — SEVEN KEYS]: the eighth,
        # `radiance`, is retired. It was the cf-178 ruling-4 hop — a second peer
        # advertising the honest id its lane-named sibling already advertised —
        # and the pinned router gives a doubly-provided bare id NO unqualified
        # route (see _assert_radiance_hops). Every surviving lane hop stays.
        assert peers is not None, "cf-160 C02: gpu config.peers missing — the relocation hops have not landed"
        wave = set(peers)
        # [2026-12-08 cf-161 D40, dated: the wave takes its EIGHTH radiance hop,
        # radiance-q435, beside cf-178 D35's retirement of `radiance` — so the
        # SEVEN-KEY note above is the D35-day record and the wave here is EIGHT:
        # seven radiance hops + strata. The set is DERIVED from the testlib's
        # evidenced-lane tuple (plus the q27 era hop and strata) so a further
        # lane cannot drift this literal out of sync with the hop loop below.]
        # [2026-12-10 cf-161 D55, dated: the wave takes its NINTH key — the q435
        # TP2 sibling's hop — so the EIGHT-key note above is the D40-day record
        # and the wave here is NINE: eight radiance hops + strata.]
        assert wave == {"radiance-q27", "strata"} | set(L.EVIDENCED_RADIANCE_LANES), (
            f"gpu peer entries {sorted(wave)} are not the cf-160 relocation wave plus cf-161's "
            "eighth and ninth hops, minus the peer retired by cf-178 D35 — eight radiance hops + one strata "
            "hop (peers.radiance must be ABSENT: two providers of one bare id leave it unroutable)"
        )
        assert golden_peers == peers, (
            "cf-160 C02: the gpu golden's peers subtree diverges from the fresh render — "
            "re-capture rides the landing round (TEST_SPEC golden law)"
        )
        _assert_radiance_hops(peers)
        s = peers["strata"]
        assert s.get("proxy") == "https://ai-llama-swap.spencerslab.com", (
            f"cf-160 C02 AC6: the gpu strata hop proxy is {s.get('proxy')!r} — the cross-cluster hop "
            "targets gpu-ai's surviving ai-llama-swap host (NOT the retiring llama-family hosts, NOT "
            "in-cluster DNS — the repo's one deliberate no-precedent hop; reachability is AC6's "
            "commands_run leg, a silent drop or a re-point is a refusal)"
        )
        assert "/v1" not in s.get("proxy", ""), "cf-160: the strata hop proxy carries /v1 — paths append verbatim"
        assert "apiKey" not in s, "cf-160: an apiKey on the cross-cluster hop contradicts the keyless-both-sides ruling"
        assert s.get("timeouts") == {"responseHeader": 1800, "connect": 30}, (
            f"cf-160 C02: strata hop timeouts {s.get('timeouts')!r}, want 1800/30 (cross-cluster cold path)"
        )
        assert s.get("models") in expected["models_states"], (
            f"cf-160 C02 AC6: the gpu strata hop models {s.get('models')!r} left the sanctioned strata wave "
            f"{expected['models_states']} — the five ids ride VERBATIM (the runner literals "
            "gpu-ai/qwen3.8-flash-next-strata-q4 and -strix reach them through this hop)"
        )
        return
    if cluster != "gpu-ai":
        assert peers is None, f"{cluster}: peers rendered where the plan keeps the box peer-less"
        assert golden_peers is None, f"{cluster}: golden gained peers where the plan keeps the box peer-less"
        return
    # cf-160 C02 (2026-11-28): the fleet left gpu-ai — its peers subtree is the
    # IN-CLUSTER strata hop ALONE. The earlier wave laws (cf-radiance C05's
    # five, fp8v4 C01's six) are closed era pins: the sixth key lived on the
    # unmerged branch's values and re-targets to gpu with its own ticket (U-6);
    # the four radiance hops leave with the fleet in this wave. A radiance hop
    # surviving HERE routes relocated ids to a dead host (AC4 parity), and
    # strata going missing violates AC8 — gpu's cross-cluster hop depends on it.
    assert peers is not None, "gpu-ai: config.peers missing — the router must still serve its own strata hop (C02 keeps it)"
    wave = set(peers)
    assert wave == {"strata"}, (
        f"gpu-ai peer entries {sorted(wave)} — cf-160 C02 strips the four radiance hops with the fleet; "
        "the sanctioned post-move shape is the strata hop alone"
    )
    assert golden_peers == peers, (
        "cf-160 C02: the gpu-ai golden's peers subtree diverges from the fresh render — re-capture "
        "rides the landing round (TEST_SPEC golden law; AC8: only the removed hops may differ)"
    )
    p = peers["strata"]
    assert "apiKey" not in p, "inner apiKeys: [] is the quarantine posture — a key here contradicts Q4/Q5"
    assert p.get("proxy") == expected["proxy"], (
        f"proxy {p.get('proxy')!r} != evidence {expected['proxy']!r} — the gpu-ai strata hop stays "
        "in-cluster and byte-unchanged through the relocation (AC8)"
    )
    assert p.get("timeouts") == expected["timeouts"], f"timeouts {p.get('timeouts')!r}"
    models = p.get("models") or []
    assert models and models[0] == expected["models_must_include"][0], f"models {models}"
    assert list(dict.fromkeys(models)) == models, f"duplicate peer models: {models}"
    assert models in expected["models_states"], (
        f"models {models} is not one of the sanctioned peer waves "
        f"{expected['models_states']} — wave changes route through the test session, never a dev edit"
    )


def _assert_radiance_hops(peers: dict) -> None:
    """The gpu-side radiance hop family against the D13 per-key evidence (the
    single source dev conforms values to — never the reverse). Hosts, floors,
    timeouts and the keyless posture all read FROM the evidence files, re-pinned
    to gpu-radiance-* in the cf-160 test round; the floors are each lane's OWN
    default class (5/4/3/2, D19 ladder — ranks not stolen).
    [2026-12-07 cf-178 owner ruling D35, dated]: the `radiance` row is gone from
    the cases and from the render — its hop was a SECOND provider of the honest
    id, which the pinned router leaves with no unqualified route at all. What the
    row used to enforce did not disappear: the D28/D35 boot-lane host exception
    below retired with it because the general gpu-<key> law already pins
    peers.radiance-long-context to gpu-radiance-long-context (the host D35
    named), and the honest id's sole-provider fact is asserted here explicitly."""
    L.retired_peer_absent(peers, L.radiance_peers_evidence())
    cases = [("radiance-q27", L.radiance_q27_peers_evidence(), L.expected_radiance_q27_peer)]
    # [2026-12-08 cf-161 D40, dated: the loop reads the evidenced-lane union —
    # every lane that owns a per-lane evidence file has a hop that must equal it,
    # resting or boot-now; cf-178 D35's retired hop is NOT in that union, it is
    # enforced by the absence leg above.]
    for lane in L.EVIDENCED_RADIANCE_LANES:   # flash-tp1, q27-tp2, cf-161's rebased i4r fifth
        cases.append((lane, L.radiance_lane_peers_evidence(lane), L.expected_radiance_lane_peer))
    for key, ev, build in cases:
        hop = peers[key]
        assert hop == build(ev, hop.get("models")), (
            f"cf-160 C02: peers.{key} is {hop} — must equal the evidence-derived sanctioned block "
            f"(proxy {ev['proxy']} — no /v1, one-id models wave, timeouts 1800/30, its own floor, "
            "no apiKey: keyless D8)"
        )
        assert "/v1" not in hop.get("proxy", ""), f"cf-160: peers.{key} proxy carries /v1"
        assert "apiKey" not in hop, f"cf-160: an apiKey on peers.{key} contradicts D8"
        host = (hop.get("proxy") or "").split("//")[-1].split(":")[0].split(".")[0]
        # The general law is host == gpu-<key>, derived from the gpu roster key
        # (the appset law: key drift silently breaks the route).
        # [2026-12-07 cf-178 D35, dated — THIS EXCEPTION CLAUSE RETIRED]: the
        # D28/D35 pair had carved out peers.radiance, the fleet-id hop whose host
        # did NOT derive from its own key (it proxied another lane's svc, so
        # "two peers, one proxy" was the ruling's shape). With that peer retired
        # there is no non-deriving hop left, and the survivor the rulings aimed at
        # — radiance-long-context — satisfies this general form on its own, which
        # is the stronger place for the fact to live.
        assert host == "gpu-" + key.replace("_", "-"), (
            f"cf-160 AC4: peers.{key} host {host!r} does not derive from the gpu roster key "
            "(gpu-<appName> — the appset law: key drift silently breaks the route)"
        )


# --- criterion 3: consumer-critical surface ----------------------------------


def test_c02_3_golden_baselines_match_plan_inventory():
    """The captured goldens themselves must match the plan's inventory:
    gpu = chart 40 IDs; gpu-ai = the 40 + its gpu-ai-local block keys.
    (Chunk text says '16 local'; the merged service block holds 20 keys of
    which 5 override chart IDs -> 15 net-local. TEST_SPEC records the count;
    the golden is ground truth for what existed pre-change.)
    cf-105 C03 era chain (2026-11-05 re-capture): the gpu-ai golden is the
    full 60-ID catalog now — the pre-cf-86 55 rebased additively: minus the
    13 ruled REMOVED ids (deletions the ruling sanctioned, frozen in the
    table), plus exactly the C03_GOLDEN_ERA_ADDITIONS rungs that had landed
    before the capture. Any other removal or addition still fails."""
    gpu_ids = set(L.all_models_of(L.golden_config("gpu")))
    ai_ids = set(L.all_models_of(L.golden_config("gpu-ai")))
    # AD-388 C04 golden re-capture (dated, owner ruling 2026-12-19): the gpu
    # golden now renders the full 60-ID catalog (P1/CR2 law — echoes included,
    # removed ids absent), so its inventory arm is the CATALOG, not the chart's
    # pre-catalog 40; the gpu-ai arm's arithmetic below is unchanged and still
    # resolves against it.
    assert gpu_ids == set(L.CATALOG_IDS), (
        f"golden gpu set != catalog inventory: +{sorted(gpu_ids - set(L.CATALOG_IDS))} "
        f"-{sorted(set(L.CATALOG_IDS) - gpu_ids)}"
    )
    # AD-401 (2026-12-21): the post-C04 re-capture carries the full 63-ID
    # catalog on both goldens (the three breakout echoes included).
    assert len(gpu_ids) == 63
    assert ai_ids == ((gpu_ids | set(L.GPUAI_LOCAL_IDS)) - set(L.REMOVED_IDS)
                      | set(C03_GOLDEN_ERA_ADDITIONS))
    assert len(ai_ids) == 63


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_3_ids_survive_in_fresh_render(cluster):
    """Survival half of the P1/P4 pair (amendment H): every golden ID except
    the ruled REMOVED set must still be rendered on both clusters."""
    fresh = set(L.all_models_of(L.rendered_config(cluster)))
    golden = set(L.all_models_of(L.golden_config(cluster))) - set(L.REMOVED_IDS)
    assert golden <= fresh, f"{cluster}: surviving golden IDs dropped vs golden: {sorted(golden - fresh)}"


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_3_consumer_aliases_survive(cluster):
    fresh = L.model_tokens(L.all_models_of(L.rendered_config(cluster)))
    alias_index = {}
    for mid, m in fresh.items():
        for a in m["rest"].get("aliases") or []:
            alias_index[a] = mid
    for alias, owner in BACKCOMPAT_ALIASES.items():
        # chart-owned aliases exist on every cluster; gpu-ai-owned only there.
        clusters_to_check = CLUSTERS if owner == "gpu" else [owner]
        if cluster not in clusters_to_check:
            continue
        assert alias in alias_index, f"{cluster}: consumer alias {alias!r} no longer registered"


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_3_vl_workload_setparams_by_id_keys(cluster):
    """:tags/:caption setParamsByID keys (auto-aliased by llama-swap, verified
    upstream in load.go) intact on all 12 vl-workload models. After C02 they
    must resolve from the named `filterPresets` entry to the SAME final YAML
    (today they come from the &vlWorkloadFilters anchor)."""
    fresh = L.model_tokens(L.all_models_of(L.rendered_config(cluster)))
    expected_keys = {"${MODEL_ID}:tags", "${MODEL_ID}:caption"}
    for mid in L.VL_WORKLOAD_IDS:
        keys = set((fresh[mid]["rest"].get("filters") or {}).get("setParamsByID") or {})
        assert keys == expected_keys, f"{cluster}/{mid}: setParamsByID keys are {sorted(keys)}"


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_3_matrix_referential_closure(cluster):
    """v262 matrix.go:71 — matrix.vars referencing a missing model is a LOAD
    error; DECISIONS adopts closure as a standing invariant (C02 acceptance 3
    and C04 acceptance 3)."""
    L.assert_matrix_closure(L.rendered_config(cluster), cluster)


# --- criterion 4: gpu fail-fast disabled entries ------------------------------


def test_c02_4_gpu_disabled_entries_byte_identical_echo():
    """P3: the surviving DISABLED cmd strings (3 under ruling B — the kat
    trio left with REMOVED_IDS) render byte-identical to the golden echoes:
    the echo body is the operator-facing reason contract (C02 acceptance 4)."""
    golden = L.all_models_of(L.golden_config("gpu"))
    fresh = L.all_models_of(L.rendered_config("gpu"))
    for mid in L.GPU_DISABLED_IDS:
        g, f = golden[mid]["cmd"], fresh[mid]["cmd"]
        assert _FAILFAST.match(g.strip()), f"golden {mid} is not fail-fast shaped — fixture broken"
        assert f == g, (
            f"gpu/{mid}: disabled cmd drifted from golden (echo strings must be byte-identical):\n"
            f"golden: {g!r}\nrender: {f!r}"
        )


# --- criterion 5: sentinel hygiene --------------------------------------------


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_c02_5_no_override_sentinel_in_rendered_config(cluster):
    """bitwardenIds/hf-token wiring lives OUTSIDE the config ConfigMap; no
    OVERRIDE_* sentinel may ever reach the rendered llama-swap YAML."""
    cfg = L.configmap_data(cluster, "llama-swap-config", "config.yaml")
    import json
    assert "OVERRIDE_VIA" not in json.dumps(cfg), f"{cluster}: sentinel leaked into llama-swap-config"


# ---------------------------------------------------------------------------
# CR5 compensating display contract (CB1; replaces the golden display pin —
# see test_c02_2_per_model_fields_deep_equal provenance). GREEN at CB1 handoff
# against HEAD's explicit text AND required green post-CB2 under derivation:
# they are the replacement bars, never CB2-named reds.
# ---------------------------------------------------------------------------


def _models_layer_display_overrides(cluster: str) -> set[str]:
    om = L.service_overlay(cluster).get("config", {}).get("models", {}) or {}
    return {mid for mid, m in om.items() if isinstance(m, dict)
            and ("name" in m or "description" in m)}


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_cr5_display_presence(cluster):
    """Every catalog id on every cluster render carries a NON-EMPTY name AND
    description — red if CB2 deletes display text without composing it."""
    fresh = L.all_models_of(L.rendered_config(cluster))
    absent = sorted(mid for mid in L.CATALOG_IDS if mid not in fresh)
    assert not absent, f"{cluster}: catalog id(s) {absent} not rendered at all — awaiting CA2/CA3"
    gaps = [f"{mid} ({k})" for mid in L.CATALOG_IDS for k in DISPLAY_FIELDS
            if not str(fresh[mid].get(k) or "").strip()]
    assert not gaps, f"{cluster}: display text missing on {gaps}"


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_cr5_display_name_grammar(cluster):
    """NAME shape bar (outcome-level grammar; exact text is the user's table):
    every non-exempt id with an effective -hf ref carries "(...TAG...)" in its
    name. Exempt: raw-cmd escape ids and models-layer display overrides (their
    explicit text is data, never grammar). Echo renders with no -hf ref are
    skipped here (P5 owns their shape; presence above covers their text)."""
    fresh = L.all_models_of(L.rendered_config(cluster))
    absent = sorted(mid for mid in L.CATALOG_IDS if mid not in fresh)
    assert not absent, f"{cluster}: catalog id(s) {absent} not rendered at all — awaiting CA2/CA3"
    exempt = L.CHART_RAW_CMD_IDS | L.GPUAI_RAW_CMD_IDS | _models_layer_display_overrides(cluster)
    problems = []
    for mid in L.CATALOG_IDS:
        if mid in exempt:
            continue
        tag = L.cmd_effective_tag(fresh[mid]["cmd"])
        if not tag:
            continue
        name = fresh[mid].get("name") or ""
        parens = re.findall(r"\(([^)]*)\)", name)
        if not any(tag in p for p in parens):
            problems.append(f"{mid}: name {name!r} lacks ({tag}...) in parens")
    assert not problems, f"{cluster}: name grammar violations:\n" + "\n".join(problems)


@pytest.mark.parametrize("cluster", CLUSTERS)
def test_cr5_ladder_descriptions_mention_tag(cluster):
    """DESC obligation limited to LADDER rungs (quant key in LADDER_QUANT_KEYS,
    effective TAG in the culture-tag space) on families whose description the
    grammar honestly carries; prose-exempt families (DESC_PROSE_EXEMPT_FAMILIES
    — gated-repo caveats etc.) and models-layer display overrides skip the
    TAG-mention check (their desc is data reviewed via the display table).
    Both-states green: HEAD's C04-era ladders already mention their TAG; the
    CB2 grammar `{descBase}, {TAG} quant` guarantees it by construction."""
    fresh = L.all_models_of(L.rendered_config(cluster))
    fam_idx = L.id_family_index(L.chart_values()["config"])
    exempt_ids = _models_layer_display_overrides(cluster)
    problems = []
    for mid, (fam, quant) in sorted(fam_idx.items()):
        if mid not in set(L.CATALOG_IDS) or mid not in fresh:
            continue
        if (quant not in L.LADDER_QUANT_KEYS or fam in L.DESC_PROSE_EXEMPT_FAMILIES
                or mid in exempt_ids or mid in L.CHART_RAW_CMD_IDS | L.GPUAI_RAW_CMD_IDS):
            continue
        tag = L.cmd_effective_tag(fresh[mid]["cmd"])
        if not tag:
            continue
        if L.is_echo_cmd(fresh[mid]["cmd"]):
            continue
        if tag not in (fresh[mid].get("description") or ""):
            problems.append(f"{mid} ({fam}/{quant}): desc lacks TAG {tag!r}: "
                            f"{(fresh[mid].get('description') or '')[:80]!r}")
    assert not problems, f"{cluster}: ladder desc-TAG violations:\n" + "\n".join(problems)
