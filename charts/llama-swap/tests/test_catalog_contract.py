# cf-86 C05 — the gpu-ai provider catalog contract (plan
# 2026/2026-10-cf-86-feat-more-strata-models, chunks/C05.md AC1-AC5).
#
# Two arms, deliberately asymmetric:
#   PRESENCE  — the sanctioned id list (cf-86 new + hygiene + the card's
#               already-served asks) must exist with the right shape. RED
#               pre-C05: the new ids and the ornith hygiene ladder are not in
#               the catalog yet.
#   NO-PHANTOM — every catalog key must be routable: a gpu-ai render model, a
#               render alias, or one of the five explicit allow-list families
#               (workload `:tags`/`:caption` aliases; peers-routed Strata
#               arenas, whose serving authority is the peers evidence file;
#               vllm-peer-routed ids and their class aliases, whose serving
#               authority is the rendered peers.vllm models list — cf-105 C03
#               (self-emptying since cf-143 C01 disabled the peer: the wire
#               set reads empty, the commented rows are out of the map);
#               radiance-peer-routed ids + their -urgent/-low class aliases
#               read from the rendered peers.radiance models list — cf-143
#               C05, same wire-carrier pattern, cf-143 §12.4;
#               route:* alias rows read from the litellm render's alias
#               surface — cf-179 C04 AM-6, same self-emptying doctrine).
#               RED pre-C05 because the 13 ruled-out REMOVED_IDS are still
#               registered; stays RED if C05 pre-registers something that does
#               not serve.
#
# The conditional Q4-default flip is NOT asserted: no user approval is recorded
# in DECISIONS, so per TEST_SPEC §5.5 the flip is a non-asserted conditional and
# the executable part is the ABSENCE guard — the pipeline-models default-route
# strings must still be the pre-cf-86 ones. If the user rules the flip in, the
# red here names the missing surface.sh re-pin (test-session property), it is
# not a license for dev to edit either file.

from __future__ import annotations

import functools
import json
import re

import pytest

import llama_swap_testlib as L
import strata_testlib as S

OPENCODE_JSONC = S.REPO_ROOT / ".opencode" / "opencode.jsonc"
PIPELINE_MODELS_SKILL = S.REPO_ROOT / ".rulesync" / "skills" / "pipeline-models" / "SKILL.md"
AI_ROUTER_CHART = S.REPO_ROOT / "charts" / "litellm"  # AM-17 rename (was charts/ai-router)

CTX = 262144

# cf-179 D15/AM-6: the litellm render's route-alias names (OQ-8
# separator-neutral: colon today, hyphen fallback must not need a test edit).
_ROUTE_SHAPE_RE = re.compile(r"^route[:-][a-z0-9-]+$")

# Ids cf-86 puts in the catalog: C01/C02/C06 Strata arenas (frozen ids), the
# C03/C04 llama.cpp rungs, and C06's own appended entry. C05 must not register
# anything else that does not serve (the no-phantom arm is the guard).
CF86_NEW_CATALOG_IDS = [
    S.ORCA_INNER_ID, S.Q4_ID, S.ORNITH_ID,
    "qwen3.8-flash-next-heretic-q4", "qwen38-heretic",
]

# Trio law covers the Strata ids only (chunk C05 AC5, plan Commands trio grep).
# The two llama.cpp family ids have no service surface BY DESIGN: they ride the
# chart-side family — the overlay carries letters (q38her), never the id —
# C05's plan forbids it touching services/**, and C04's AC1 arm bans a
# models-layer entry for qwen38-heretic there. Registration for all five ids is
# AC1's job (CF86_NEW_CATALOG_IDS); their live-serve side is pinned by the
# C03/C04 files' gpu-ai render arms. The trio shrank 3->2 at C08's U9.3 sweep
# and grew back 2->3 at C09 (chunks/C09.md b: "trio grep 3/3 for the new id" —
# the ornith arena carries chart + service + catalog surfaces like orca/q4).
CF86_TRIO_IDS = [S.ORCA_INNER_ID, S.Q4_ID, S.ORNITH_ID]

# The card's already-served asks (C05 AC3): verification greps, no edits.
CARD_ASK_IDS = ["qwen3.8-27b-q4", "qwen3.8-27b-q6", "qwen3.8-flash-next-q4"]

# Workload aliases Pictaria/Immich route by; they are catalog entries that are
# deliberately NOT model ids. Explicit so review counts them (chunk: "keep the
# allow-list explicit").
WORKLOAD_ALIAS_SUFFIXES = (":tags", ":caption")


def _strip_jsonc_comments(text: str) -> str:
    """Comment stripper that respects string literals (URLs carry //)."""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            out.append(c)
            i += 1
            while i < n and text[i] != '"':
                if text[i] == "\\":
                    out.append(text[i:i + 2])
                    i += 2
                    continue
                out.append(text[i])
                i += 1
            out.append('"')
            i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            while i < n and text[i] != "\n":
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            end = text.find("*/", i + 2)
            i = n if end == -1 else end + 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


@pytest.fixture(scope="module")
def catalog() -> dict:
    """The whole-catalog row map — the PROVIDER UNION.

    cf-205 C15 era re-scope (2026-12-14, owner rulings D-P46/D-P47): the T1 client
    flip PROVIDER-MOVES the 83 llama-swap-only picks into the new keyless
    `gpu-llama` provider while gpu-ai keeps the 70 route picks + the 33 trio rows.
    Every law this suite grades is whole-catalog: the PRESENCE arms ask served
    ids (the ornith/strata arenas, the card-ask quants — all in the moved set),
    so a gpu-ai-scoped reader would demand a catalog row per served id from the
    WRONG side of the move; the NO-PHANTOM arm runs catalog→authority (a moved
    row is still routed — the same llama-swap render serves it), and its parity
    leg reads route rows, which stay gpu-ai's alone. Global id uniqueness is
    D-P47's move-not-copy law, asserted here so a copy cannot silently
    double-register. Era-tolerant: pre-flip the union reads exactly the old
    gpu-ai map (one provider)."""
    raw = OPENCODE_JSONC.read_text()
    try:
        doc = json.loads(_strip_jsonc_comments(raw))
    except json.JSONDecodeError as exc:
        pytest.fail(f".opencode/opencode.jsonc does not parse (plan Commands parse check): {exc}")
    provs = doc.get("providers") or {}
    gpu_ai = (provs.get("gpu-ai") or {}).get("models")
    assert isinstance(gpu_ai, dict) and gpu_ai, "providers.gpu-ai.models missing or empty"
    models, owner = {}, {}
    for pname, prov in provs.items():
        for key, row in ((prov or {}).get("models") or {}).items():
            assert key not in models, (f"{key}: registered in two providers ({owner.get(key)} and {pname}) — "
                                       "D-P47's provider move never copies a row (ids stay globally unique)")
            models[key] = row
            owner[key] = pname
    return models


def _render_surface() -> tuple[set, set]:
    cfg = L.rendered_config("gpu-ai")
    models = set(L.all_models_of(cfg))
    aliases = {a for m in L.all_models_of(cfg).values() for a in (m.get("aliases") or [])}
    return models, aliases


@functools.lru_cache(maxsize=None)
def _airouter_alias_surface() -> frozenset:
    """cf-179 C04 (AM-6, test-session re-freeze of the phantom law): the
    route:* rows' serving authority is the litellm render (charts/litellm since
    the AM-17 rename) — LiteLLM answers
    those names from model_name ∪ router_settings.model_group_alias. Read
    LIVE from helm template at test time, never a static list (the suite's
    own doctrine: an allowlist cannot outlive a removed peer silently).
    Self-emptying: with charts/litellm absent, or the airouter testlib not
    loaded in this process, the set is empty and route rows fall back to
    phantom-red; a present chart whose render breaks fails LOUD through
    airouter_testlib's own assertions — a half-landed router surface is drift,
    not an absence."""
    if not (AI_ROUTER_CHART / "Chart.yaml").is_file():
        return frozenset()
    try:
        # Per-directory pytest runs put only this suite's dir on sys.path;
        # reach the litellm testlib by its own directory explicitly (its
        # render helpers own the canonical helm invocation — the doctrine
        # forbids this suite re-deriving the alias names any other way).
        import sys
        td = str(AI_ROUTER_CHART / "tests")
        if td not in sys.path:
            sys.path.insert(0, td)
        import airouter_testlib as A
    except ImportError:
        return frozenset()
    cfg = A.rendered_config()
    names = {str(e.get("model_name")) for e in (cfg.get("model_list") or [])}
    names |= {str(a) for a in ((cfg.get("router_settings") or {}).get("model_group_alias") or {})}
    return frozenset(n for n in names if _ROUTE_SHAPE_RE.match(n))


def _hygiene_ids() -> list:
    """The served-but-unroutable ids, read from the render (chunk: 'read the
    exact expansion ids from the rendered catalog') — the ornith 122B ladder as
    gpu-ai enables it today, plus the gated orca flash-next rung."""
    cfg = L.rendered_config("gpu-ai")
    models = L.all_models_of(cfg)
    ornith = sorted(m for m in models if m.startswith("ornith-1.5-122b-")
                    and not L.is_echo_cmd(models[m]["cmd"]))
    assert ornith, "no enabled ornith-1.5-122b rung in the gpu-ai render — render drift, re-pin this file"
    return ornith + ["qwen3.8-flash-next-orca-q6", "qwen3.6-35b-a3b-q6"]


# --- AC1: presence + shape ---------------------------------------------------


@pytest.mark.parametrize("model_id", CF86_NEW_CATALOG_IDS)
def test_c05_new_ids_registered(catalog, model_id):
    entry = catalog.get(model_id)
    assert entry is not None, (
        f"catalog has no {model_id} — C05 not landed (or the rung it names never served)"
    )
    assert entry.get("modelID") == model_id, f"{model_id}: modelID {entry.get('modelID')!r} != key"
    assert entry.get("name"), f"{model_id}: display name missing (model-picker surface)"
    assert (entry.get("limit") or {}).get("context") == CTX, (
        f"{model_id}: limit.context {(entry.get('limit') or {}).get('context')!r} != {CTX} (trained ceiling, no rope scaling)"
    )
    assert (entry.get("capabilities") or {}).get("tools") is True, f"{model_id}: tools not true"
    assert "output" not in (entry.get("limit") or {}), (
        f"{model_id}: limit.output invented — the key exists nowhere in the gpu-ai map (chunk Notes)"
    )


def test_c05_hygiene_ids_registered(catalog):
    """C05 registers the served-but-unroutable rungs (the routing half of U5).
    Read from the render, not a literal list, so the arm cannot go stale when
    the ladder changes shape."""
    missing, wrong = [], []
    for model_id in _hygiene_ids():
        entry = catalog.get(model_id)
        if entry is None:
            missing.append(model_id)
            continue
        if entry.get("modelID") != model_id or (entry.get("limit") or {}).get("context") != CTX:
            wrong.append(f"{model_id}: {entry.get('limit')!r}")
    assert not missing, f"hygiene ids served but unroutable — C05 registers them: {missing}"
    assert not wrong, f"hygiene entry shape wrong: {wrong}"


@pytest.mark.parametrize("model_id", CARD_ASK_IDS)
def test_c05_card_asks_already_served_and_routable(catalog, model_id):
    """AC3 verification greps: the card's 27B Q4/Q6 and the Q4 default subject
    are already registered at 262144 — no edit, just proof in commands_run."""
    entry = catalog.get(model_id)
    assert entry is not None, f"card ask {model_id} missing from the catalog"
    assert (entry.get("limit") or {}).get("context") == CTX, f"{model_id}: context != {CTX}"


# --- AC2: no-phantom drift arm -----------------------------------------------

# [2026-12-07 cf-178 owner ruling D35, dated] Model ids the retirement record
# covers that NO live peer advertises. Their catalog rows stay on purpose: a
# runner literal that still asks for the retired public id must answer a loud
# unknown-model refusal at the router rather than land silently on a lane with a
# different context window. They are registered BY DECISION, so the no-phantom
# arm must not report them — and the set is derived (record ids minus everything
# a live hop advertises) and compared against this literal, so a row that loses
# its provider without a ruling of its own reddens here instead of joining the
# allowlist quietly.
CF178_D35_UNROUTABLE_IDS = frozenset({"qwen3.8-flash-next-radiance"})


def _d35_unroutable_ids() -> frozenset:
    """Ids from the retired hop's record that no peer in the live gpu render
    advertises any more. Derived from both sides, so it empties itself if the
    owner ever gives the id a provider again (and the comparison against the
    dated literal then forces this file to be re-aimed deliberately)."""
    record = L.radiance_peers_evidence()
    live = {mid for hop in (L.rendered_config("gpu").get("peers") or {}).values()
            for mid in (hop.get("models") or [])}
    return frozenset(record["models_allowed"]) - live


def _phantom_rows(catalog: dict, parity_baseline: "dict | None" = None) -> list:
    """Catalog rows no serving authority can route (the strings name the reason).

    Serving authorities, all read live: the gpu-ai render's own models + aliases,
    the strata hop, the vllm hop (empty since the cf-143 C01 disable), the q27
    hop and every resting-lane hop, each hop's wire ids from ITS evidence file
    (D13 per-key single source) with the rendered list asserted equal to it — so
    an allowlist cannot outlive a removed peer silently: delete a hop and its
    rows fall back to phantom-red here. Extracted from the arm so the control arm
    can inject a violation and prove the checker is not vacuous (F16).
    [2026-12-09 cf-179 C04, dated — AM-6, re-homed AM-17 (charts/ai-router
    became charts/litellm)]: the FIFTH authority is the litellm
    render's route-alias surface (self-emptying, read live, same doctrine); the
    ten route:* rows LiteLLM serves are routed only while that render names
    them.]

    parity_baseline: the catalog whose route rows must equal the live alias
    surface. Control arms inject into a COPY and must still reach the phantom
    verdict, so they pass the shipped catalog here — the parity law grades the
    real surface, the injection is caught by the scan itself."""
    served, aliases = _render_surface()
    peers_routed = set(S.strata_peers_evidence()["models_allowed"])
    # cf-105 C03: the vllm peer is a second serving authority. Its models
    # list (read from the RENDER — never from the catalog) names the served
    # wire id; a catalog row that IS that wire id, or carries it as its
    # modelID (the D6/D10 class aliases — same wire model, row key differs by
    # priority class), is routed through the same hop. The set empties
    # automatically if the vllm peer leaves the render, so the rows fall
    # back to phantom-red with it.
    vllm_wire = set(((L.rendered_config("gpu-ai").get("peers") or {}).get("vllm") or {}).get("models") or [])
    vllm_routed = {k for k, e in catalog.items()
                   if k in vllm_wire or (e or {}).get("modelID") in vllm_wire}
    # cf-143 C05 opened peers.radiance as a third serving authority and cf-160
    # C02 moved it to the gpu render; cf-178 ruling D26 split its evidence's
    # models_allowed (union, history) from models_must_include (present tense).
    # [2026-12-07 cf-178 owner ruling D35, dated — THE HOP IS RETIRED]: the key
    # must be ABSENT (two providers of one bare id leave it with no unqualified
    # route at all — internal/router/peer.go:177-185 at the pinned build), so
    # this leg no longer reads a radiance authority. What the leg used to
    # guarantee — that the retired trio keeps a catalog row and so fails loud
    # rather than phantom — moves to the dated CF178_D35_UNROUTABLE_IDS allowlist
    # below, derived from the same record; the honest id itself is routed by the
    # surviving lane hop and is covered by the resting-lane loop.
    d35_unroutable = _d35_unroutable_ids()
    assert d35_unroutable == CF178_D35_UNROUTABLE_IDS, (
        f"the provider-less radiance ids {sorted(d35_unroutable)} left the dated allowlist "
        f"{sorted(CF178_D35_UNROUTABLE_IDS)} — an id that lost its provider needs a ruling and a "
        "re-pin of this constant (cf-178 D35), and an id that got one back needs this leg retired"
    )
    L.retired_peer_absent(L.rendered_config("gpu").get("peers") or {}, L.radiance_peers_evidence())
    d35_rows = {k for k, e in catalog.items()
                if k in d35_unroutable or (e or {}).get("modelID") in d35_unroutable}
    q27_ev = L.radiance_q27_peers_evidence()
    q27_wire = set(q27_ev["models_allowed"])
    q27_rendered = ((L.rendered_config("gpu").get("peers") or {}).get("radiance-q27") or {}).get("models") or []
    assert q27_rendered == q27_ev["models_allowed"], (
        f"cf-143 C15: peers.radiance-q27.models {q27_rendered!r} != the evidence "
        f"{q27_ev['models_allowed']} — the q27 serving authority is not landed "
        "(designed-red naming C15-dev: the peer block D3)"
    )
    q27_routed = {k for k, e in catalog.items()
                  if k in q27_wire or (e or {}).get("modelID") in q27_wire}
    # cf-radiance C05 landing round (D19): the RESTING lanes' peers join as
    # serving authorities, the q27 idiom verbatim — wire ids from each lane's
    # OWN evidence file (D13 per-key single source) with the rendered peer list
    # asserted equal to it, so the allowlist cannot outlive a removed peer
    # silently: delete a lane's peers block and its trio falls back to
    # phantom-red here. Resting posture is deliberate — a peers entry is an
    # authority, not an endpoint; while the lane rests at replicas 0 the hop
    # answers 502-loud (D20's accepted consequence), and the rows are routed
    # only through the owner's explicit opt-in.
    resting_routed = set()
    # [2026-12-08 cf-161 D40, dated: the loop reads EVIDENCED_RADIANCE_LANES —
    # resting five plus the boot-now eighth, which owns an evidence file but is
    # NOT resting (it ships at replicas 1). The routing law it enforces is
    # posture-neutral: a catalog row is served only while a peers hop names its
    # wire id, and the rendered-hop equality assert below is what keeps this from
    # becoming a blanket allowance.]
    # [2026-12-08 cf-161 D42, dated: the eighth lane is now resting too — the park
    # moved it inside RESTING_RADIANCE_LANES, so the union this loop reads carries
    # the same six names as before. The routing law is still posture-neutral: the
    # parked lane's rows stay in the catalog and its hop stays pinned, so a request
    # for the id reaches the hop and answers 502 until an owner scales the lane up.]
    for lane in L.EVIDENCED_RADIANCE_LANES:
        lane_ev = L.radiance_lane_peers_evidence(lane)
        lane_wire = set(lane_ev["models_allowed"])
        # cf-161 C03: all resting lanes are gpu-homed now — U-6's un-homed
        # special case is retired with the rebase, so every resting hop reads
        # from the gpu render.
        lane_rendered = ((L.rendered_config("gpu").get("peers") or {}).get(lane) or {}).get("models") or []
        assert lane_rendered == lane_ev["models_allowed"], (
            f"C05/D19: peers.{lane}.models {lane_rendered!r} != its evidence {lane_ev['models_allowed']} "
            "— the resting lane's serving authority has not landed (designed-red naming C03-dev's peer block)"
        )
        resting_routed |= {k for k, e in catalog.items()
                           if k in lane_wire or (e or {}).get("modelID") in lane_wire}
    # cf-179 C04 (AM-6): route rows ride the litellm render's alias surface —
    # the same model_name ∪ model_group_alias arbiter C04.md AC1 names, read
    # live through _airouter_alias_surface (self-emptying: the rows fall back
    # to phantom-red the moment the router surface loses them). Parity between
    # the catalog's route rows and the authority is asserted in the same pass
    # (mirrors the hop legs' rendered-list equality asserts: a mis-derived
    # authority fails loud here instead of silently phantoming the rows).
    airouter_aliases = _airouter_alias_surface()
    airouter_routed = {k for k, e in catalog.items()
                       if k in airouter_aliases or (e or {}).get("modelID") in airouter_aliases}
    parity_base = parity_baseline if parity_baseline is not None else catalog
    catalog_route_rows = {k for k, e in parity_base.items()
                          if str((e or {}).get("modelID", "")).startswith("route")}
    assert catalog_route_rows == airouter_aliases, (
        f"cf-179 AM-6 parity: catalog route rows {sorted(catalog_route_rows)} != the litellm "
        f"render's alias surface {sorted(airouter_aliases)} — route rows are built FROM the config "
        "(chunks/C04.md AC1); a drift here means the fifth authority mis-reads the render"
    )
    phantoms = []
    for key in sorted(catalog):
        if (key in served or key in aliases or key in peers_routed or key in vllm_routed
                or key in d35_rows or key in q27_routed or key in resting_routed
                or key in airouter_routed):
            continue
        if key.endswith(WORKLOAD_ALIAS_SUFFIXES):
            continue
        if key in L.REMOVED_IDS:
            phantoms.append(f"{key} (ruled out in the 2026-10-24 replan — C05 deletes it)")
        else:
            phantoms.append(f"{key} (not served by the gpu-ai render)")
    return phantoms


def test_c05_no_phantom_catalog_entries(catalog):
    """C05 AC2: the provider catalog registers nothing no authority can route,
    apart from the ruled-out set and the dated cf-178 D35 provider-less trio."""
    phantoms = _phantom_rows(catalog)
    assert not phantoms, (
        "catalog names ids nothing serves — C05 AC2 (no entry for a model that "
        "does not serve): " + "; ".join(phantoms)
    )


def test_c05_control_injected_violations_are_flagged(catalog):
    """F16 land-assert for the arm above, on its live halves.

    (1) an invented catalog row no authority routes must come back flagged — the
    checker cannot be vacuous; (2) the dated D35 allowlist must refuse an id that
    silently loses its provider, proven by patching the retirement record in this
    process only (the shipped file is never touched); (3) cf-179 AM-6: the fifth
    authority is directly probed — non-empty, routes a real alias, refuses a
    route-shaped invention, and the route-row census is pinned live (the
    parity assert inside _phantom_rows runs on every pass, self-proving the
    wiring)."""
    injected = "cf178-injected-phantom-id"
    fake = dict(catalog)
    fake[injected] = {"name": "cf178 injected", "modelID": injected, "limit": {"context": CTX}}
    flagged = _phantom_rows(fake, parity_baseline=catalog)
    assert any(injected in row for row in flagged), (
        f"the invented unroutable row {injected!r} was not flagged ({flagged}) — the no-phantom "
        "checker is vacuous and AC2 protects nothing"
    )
    assert not any("cf-178" in row or "radiance" in row for row in flagged), (
        f"injecting one row also flagged the ruled radiance trio: {flagged}"
    )

    # cf-179 AM-6 teeth for the fifth authority (F16, both directions):
    airouter_aliases = _airouter_alias_surface()
    fake_route = "route:cf179-injected"
    fake2 = dict(catalog)
    fake2[fake_route] = {"name": "AM-6 injected", "modelID": fake_route, "limit": {"context": CTX}}
    flagged2 = _phantom_rows(fake2, parity_baseline=catalog)
    assert any(fake_route in row for row in flagged2), (
        f"the invented route row {fake_route!r} was routed by an authority that never "
        f"named it ({flagged2}) — the fifth authority is a blanket allow"
    )
    if (AI_ROUTER_CHART / "Chart.yaml").is_file():
        assert airouter_aliases, (
            "charts/litellm is present but its alias surface reads EMPTY — the fifth "
            "authority mis-derives (a silent empty authority would phantom-red the ten "
            "route rows and read as C04-unlanded)"
        )
        route_rows = {k for k, e in catalog.items()
                      if str((e or {}).get("modelID", "")).startswith("route")}
        assert route_rows and route_rows == set(airouter_aliases), (
            f"route-row census drifted from the live alias surface: {sorted(route_rows)} vs "
            f"{sorted(airouter_aliases)}"
        )

    import llama_swap_testlib as real_l

    real_loader = real_l.radiance_peers_evidence
    try:
        real_l.radiance_peers_evidence = lambda: {
            **real_loader(),
            "models_allowed": list(real_loader()["models_allowed"]) + ["cf178-lost-provider-id"],
        }
        try:
            _phantom_rows(catalog)
        except AssertionError as exc:
            assert "cf178-lost-provider-id" in str(exc), (
                f"the D35 allowlist leg failed for the wrong reason: {exc}"
            )
        else:
            pytest.fail("a provider-less id outside the dated allowlist was accepted — the D35 "
                        "leg cannot fire")
    finally:
        real_l.radiance_peers_evidence = real_loader
    # and the shipped tree is back to passing through the same helper
    assert not _phantom_rows(catalog)


def test_c05_removed_ids_never_return(catalog):
    """Standing contract beyond C05: the ruled 13 stay out of the provider
    catalog even after the render drop (a catalog entry with no served model is
    exactly the phantom class AC2 forbids)."""
    back = sorted(set(catalog) & set(L.REMOVED_IDS))
    assert not back, f"ruled-out ids still registered: {back}"


# --- AC5: trio surfaces for the new ids -------------------------------------


@pytest.mark.parametrize("model_id", CF86_TRIO_IDS)
def test_c05_trio_grep_three_surfaces(model_id):
    """chart values + service peers entry + provider catalog = three surfaces
    (plan Commands trio grep)."""
    chart = (S.CHART_DIR / "values.yaml").read_text()
    svc = S.SERVICE_VALUES.read_text()
    assert model_id in chart, f"{model_id} absent from charts/llama-swap/values.yaml"
    assert model_id in svc, f"{model_id} absent from services/gpu-ai/prod/values.yaml"
    assert model_id in OPENCODE_JSONC.read_text(), f"{model_id} absent from .opencode/opencode.jsonc"


def test_c05_trio_scope_is_strata_ids_only():
    """Guard for the trio-scope fault class: an id whose service surface does
    not exist by design (llama.cpp family ids ride the chart-side family; the
    overlay carries letters, and C05's plan forbids services/**) must never be
    dragged into the trio law — doing so makes it unsatisfiable and forces a
    cross-chunk AC violation. Moving an id between these lists is a law
    amendment, not a test edit."""
    assert CF86_TRIO_IDS == [S.ORCA_INNER_ID, S.Q4_ID, S.ORNITH_ID], (
        f"trio scope moved: {CF86_TRIO_IDS} — Strata ids only, per chunk C05 AC5 "
        "(shrunk 3->2 by C08's U9.3 sweep, grown 2->3 by C09's ornith arena)"
    )
    for mid in ("qwen3.8-flash-next-heretic-q4", "qwen38-heretic"):
        assert mid in CF86_NEW_CATALOG_IDS and mid not in CF86_TRIO_IDS, (
            f"{mid} is a llama.cpp family id: registered (AC1) and served via the family, "
            "never trio-grepped on the service surface"
        )


# --- provider surface preservation ------------------------------------------


def test_c05_provider_settings_and_default_agent_untouched(catalog):
    """C05 touches the models map ONLY: the cold-start timeouts that absorb a
    Strata pin, and the default agent, are byte-stable.

    cf-205 C15 era move (2026-12-14, owner ruling D-P46, chunks/C15.md Tests-5):
    the baseURL pin follows the T1 flip — the gpu-ai front IS the ai-router now
    (DESIGNED-RED naming C15 until the dev lands it). The timeouts pair and the
    default_agent are untouched law."""
    doc = json.loads(_strip_jsonc_comments(OPENCODE_JSONC.read_text()))
    prov = doc["providers"]["gpu-ai"]
    settings = prov["settings"]
    assert settings["baseURL"] == "https://ai-router.spencerslab.com/v1", (
        f"gpu-ai baseURL is {settings['baseURL']!r}, want https://ai-router.spencerslab.com/v1 — "
        "T1 EXECUTED under D-P46 (this was the 'inert until T1' llama pin): DESIGNED-RED naming C15"
    )
    assert settings["headerTimeout"] == 7200000 and settings["chunkTimeout"] == 7200000, (
        f"timeout surface changed: {settings}"
    )
    assert doc.get("default_agent") == "plan", (
        f"default_agent = {doc.get('default_agent')!r} — C05 edits the gpu-ai models map only"
    )


def test_c15_second_provider_shape(catalog):
    """cf-205 C15 AC1 (chunks/C15.md, owner rulings D-P46/D-P47): the two-provider
    end state. providers == {gpu-ai, gpu-llama}; gpu-ai = 70 route picks + the 33
    trio rows (its apiKey + timeouts byte-kept), gpu-llama = 83 raw picks under a
    KEYLESS settings block — exactly {baseURL llama, headerTimeout, chunkTimeout},
    NO apiKey (llama-swap is keyless: the C04 'INERT against today's keyless
    llama-swap front' comment + the keyless open-webui ride per contract c2).
    Whole-file 186 with globally unique ids (the fixture asserts uniqueness).
    The named-83 BYTE equality (the landed-intact law: moved rows identical to
    their pre-move dumps) is graded by one home — tests/cf178-hop H6's c15_ledger
    against the base blob — not restated here (cf-178 R1 locality).

    If a client stack ever rejects the apiKey-less block, the ruled fallback
    (chunks/C15.md Notes-for-dev, Q-F contingency) duplicates the inert
    "{env:GPU_AI_API_KEY}" interpolation — that is a DATED era move with this
    pin following, never a silent edit; the strict settings equality below is the
    tripwire that keeps it out of the silent class."""
    doc = json.loads(_strip_jsonc_comments(OPENCODE_JSONC.read_text()))
    provs = doc.get("providers") or {}
    assert set(provs) == {"gpu-ai", "gpu-llama"}, (
        f"providers keys {sorted(provs)}, want exactly gpu-ai + gpu-llama (D-P47): DESIGNED-RED naming C15"
    )
    gpu_ai, llama = provs["gpu-ai"], provs["gpu-llama"]
    gpu_models = (gpu_ai.get("models") or {})
    llama_models = (llama.get("models") or {})
    assert len(gpu_ai["models"]) == 103, f"gpu-ai rows {len(gpu_models)}, want 103 (70 route + 33 trio)"
    assert len(llama_models) == 83, f"gpu-llama rows {len(llama_models)}, want 83 (the named move set)"
    assert len(catalog) == 186, f"whole-file rows {len(catalog)}, want 186 — the move deletes nothing"
    route_rows = sorted(k for k, v in gpu_models.items() if str(v.get("modelID", "")).startswith("route"))
    assert len(route_rows) == 70, f"gpu-ai route picks {len(route_rows)}, want 70 (the alias front stays gpu-ai's)"
    assert not any(str(v.get("modelID", "")).startswith("route") for v in llama_models.values()), (
        "a route pick landed under gpu-llama — routes resolve at the litellm alias front, they never move")
    # The 11 trios (incl. the runner literal's) are the KEPT set, intact under gpu-ai.
    trios = {str(v["modelID"]) for v in gpu_models.values()
             if isinstance(v.get("body"), dict) and isinstance(v["body"].get("priority"), int)}
    assert len(trios) == 11 and sum(
        1 for v in gpu_models.values() if isinstance(v.get("body"), dict)) == 33, (
        f"kept trio census moved: {len(trios)} modelIDs, want 11 trios / 33 rows (D16 through T1, D-P47)")
    # Provider surface: package mirrors gpu-ai; settings keyless and exact.
    assert llama.get("package") == gpu_ai.get("package"), (
        f"gpu-llama package {llama.get('package')!r} != gpu-ai's {gpu_ai.get('package')!r} (c15.md table)")
    assert llama.get("name"), "gpu-llama carries no picker label"
    assert llama.get("settings") == {
        "baseURL": "https://llama.spencerslab.com/v1",
        "headerTimeout": 7200000,
        "chunkTimeout": 7200000,
    }, f"gpu-llama settings must be exactly the keyless llama front (D-P47): {llama.get('settings')!r}"
    assert "apiKey" not in (llama.get("settings") or {}), (
        "gpu-llama carries an apiKey outside the ruled Q-F fallback — llama-swap is keyless; the fallback "
        "is a dated era move with this pin following (chunks/C15.md Notes-for-dev)")
    assert gpu_ai["settings"].get("apiKey") == "{env:GPU_AI_API_KEY}", (
        f"gpu-ai apiKey moved: {gpu_ai['settings'].get('apiKey')!r} — kept live-required post-T1 (owner leg)")
    # Every moved-set row keeps its raw shape: modelID == key (the trios'
    # modelID==base stamps are the only shared-modelID rows and they stay kept).
    stray = sorted(k for k, v in llama_models.items() if v.get("modelID") != k)
    assert not stray, f"gpu-llama rows whose modelID != key: {stray} — the move is byte-preserving"


# --- conditional Q4-default arm: absence guard (not executed) ----------------


def test_c05_default_route_flip_not_applied_without_a_repin():
    """C05-era conditional guard; the Q4-default flip LANDED by the owner's
    in-session ruling 2026-11-09, with the re-pin of tests/pipeline-models/
    surface.sh carried in the same commit as the skill re-route — exactly the
    discipline this arm predates. The needle stays (backtick-delimited, now
    -q4-precise): deleting or re-keying the default route without a test-
    session re-pin still reds here."""
    text = PIPELINE_MODELS_SKILL.read_text()
    # cf-205 C15 era re-anchor (2026-12-14, owner ruling D-P47, chunks/C15.md
    # Tests-3; routed repair from the C15 dev wave): the alternate's pick id is
    # gpu-llama/qwen3.8-flash-next-strata-q4 now that T1 executed — the doctrine
    # re-prefixed its provider cell/prefix under the dated T1-flip pass. The law
    # this arm guards (the documented alternate SURVIVES, keyed and routed only
    # through the alias-front prose) is provider-prefix-independent, so the
    # needles read the gpu-(ai|llama) pair — the same shape re-anchor
    # tests/pipeline-models/surface.sh M1/M8-F carry.
    import re as _re
    assert _re.search(r"gpu-(?:ai|llama)/qwen3\.8-flash-next-strata-q4", text), (
        "pipeline-models default route changed without the approved flip + "
        "surface.sh re-pin (test-session property) — route this to coord"
    )
    rows = [ln for ln in text.splitlines() if ln.startswith("| `gpu-ai`") or ln.startswith("| `gpu-llama`")]
    assert rows and any("qwen3.8-flash-next-strata-q4" in r for r in rows), (
        f"no gpu-ai/gpu-llama favorites row carries the Strata q4 alternate: {rows}"
    )


def test_c05_ornith_strata_id_present_only_where_it_should_be():
    """§9.17 flip of the C06 Shape-B absence arm (U10.2 supersession: the
    owner expects Ornith ON Strata; the absence law became a presence law at
    C09 authoring). The flip keeps teeth in both directions: the id must be
    PRESENT on exactly its declared homes (chart values + the chart README's
    five-id inner-models table — the §9.15 presence-era roster row, FINAL3
    §2 — and the gpu-ai overlay peers route; live_code_grep spans charts/ +
    services/ + containers/), every other live hit is a phantom home, and the
    llama.cpp ornith ladder must SURVIVE (its retirement is a separate owner
    election — C09 forbidden list)."""
    hits = S.live_code_grep("ornith-1.5-122b-strata")
    allowed_homes = {
        "charts/llama-swap/values.yaml",
        "charts/llama-swap/README.md",
        "services/gpu-ai/prod/values.yaml",
        # cf-160 C02 AC6: the gpu cross-cluster strata hop carries the five
        # ids VERBATIM (the runner literals reach them through the gpu
        # router), so the gpu service file is a declared home too — the
        # hop-shape itself is pinned by test_config_parity + relocation p7.
        "services/gpu/prod/values.yaml",
    }
    assert hits, (
        "no ornith-1.5-122b-strata hit in any live surface — C09 not landed "
        "(the Shape-B absence era ended with U10.2; this arm is its presence twin)"
    )
    strays = [h for h in hits if h not in allowed_homes]
    assert not strays, f"ornith Strata id found outside its declared surfaces: {strays}"
    served, _aliases = _render_surface()
    assert any(m.startswith("ornith-1.5-122b-") and m != S.ORNITH_ID for m in served), (
        "the llama.cpp ornith ladder disappeared from the gpu-ai render — C09 keeps it "
        "as the A/B baseline; its retirement is an owner election, not a dev edit"
    )
    # Strata arenas route through the peer (their ids never enter the outer
    # models map — same posture as orca/q4), so render-side presence reads the
    # strata peer's models list, not the outer map.
    peers = ((L.rendered_config("gpu-ai").get("peers") or {}).get(S.PEER_NAME) or {}).get("models") or []
    assert S.ORNITH_ID in peers, (
        f"the Strata ornith arena {S.ORNITH_ID} is not on the {S.PEER_NAME} peer route: {peers}"
    )
