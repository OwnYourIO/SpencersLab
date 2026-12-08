# cf-86 C05 — the gpu-ai provider catalog contract (plan
# 2026/2026-10-cf-86-feat-more-strata-models, chunks/C05.md AC1-AC5).
#
# Two arms, deliberately asymmetric:
#   PRESENCE  — the sanctioned id list (cf-86 new + hygiene + the card's
#               already-served asks) must exist with the right shape. RED
#               pre-C05: the new ids and the ornith hygiene ladder are not in
#               the catalog yet.
#   NO-PHANTOM — every catalog key must be routable: a gpu-ai render model, a
#               render alias, or one of the four explicit allow-list families
#               (workload `:tags`/`:caption` aliases; peers-routed Strata
#               arenas, whose serving authority is the peers evidence file;
#               vllm-peer-routed ids and their class aliases, whose serving
#               authority is the rendered peers.vllm models list — cf-105 C03
#               (self-emptying since cf-143 C01 disabled the peer: the wire
#               set reads empty, the commented rows are out of the map);
#               radiance-peer-routed ids + their -urgent/-low class aliases
#               read from the rendered peers.radiance models list — cf-143
#               C05, same wire-carrier pattern, cf-143 §12.4).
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

import json

import pytest

import llama_swap_testlib as L
import strata_testlib as S

OPENCODE_JSONC = S.REPO_ROOT / ".opencode" / "opencode.jsonc"
PIPELINE_MODELS_SKILL = S.REPO_ROOT / ".rulesync" / "skills" / "pipeline-models" / "SKILL.md"

CTX = 262144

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
    raw = OPENCODE_JSONC.read_text()
    try:
        doc = json.loads(_strip_jsonc_comments(raw))
    except json.JSONDecodeError as exc:
        pytest.fail(f".opencode/opencode.jsonc does not parse (plan Commands parse check): {exc}")
    models = ((doc.get("providers") or {}).get("gpu-ai") or {}).get("models")
    assert isinstance(models, dict) and models, "providers.gpu-ai.models missing or empty"
    return models


def _render_surface() -> tuple[set, set]:
    cfg = L.rendered_config("gpu-ai")
    models = set(L.all_models_of(cfg))
    aliases = {a for m in L.all_models_of(cfg).values() for a in (m.get("aliases") or [])}
    return models, aliases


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


def test_c05_no_phantom_catalog_entries(catalog):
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
    # cf-143 C05: peers.radiance is the third serving authority, the same
    # leg read from the RENDER: its models list names the served wire id
    # qwen3.8-flash-next-radiance, and the trio rows ride it as key or
    # modelID carrier (the D7 class-alias pattern mirrors cf-105's D6/D10 —
    # the wire id serves once, -urgent/-low are body.priority variants of
    # the same model). Empties with the peer the same way; rows that
    # outlive a removed peer fall back to phantom-red.
    # cf-143 C15 RE-PIN (designed-RED until the q27 peer lands): the
    # allowlist is the UNION of the two radiance peers' wire lists, read
    # from THEIR evidence files (D13 per-key single source — the q27 trio
    # rows must route via peers.radiance-q27, and without this union they
    # would phantom-RED at dev's commit; the render-vs-evidence conformance
    # is pinned by the parity wave-leg and the q27 per-peer legs, so
    # routing through the evidence cannot outlive a removed peer silently).
    # cf-160 C02: the radiance serving authorities live in the GPU render now.
    rad_wire = set(((L.rendered_config("gpu").get("peers") or {}).get("radiance") or {}).get("models") or [])
    rad_routed = {k for k, e in catalog.items()
                  if k in rad_wire or (e or {}).get("modelID") in rad_wire}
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
    # cf-radiance C05 landing round (D19): the two RESTING lanes' peers join as
    # the fourth and fifth serving authorities, the q27 idiom verbatim — wire
    # ids from each lane's OWN evidence file (D13 per-key single source) with
    # the rendered peer list asserted equal to it, so the allowlist cannot
    # outlive a removed peer silently: delete a lane's peers block and its trio
    # falls back to phantom-red here. Resting posture is deliberate — a peers
    # entry is an authority, not an endpoint; while the lane rests at replicas 0
    # the hop answers 502-loud (D20's accepted consequence), and the rows are
    # routed only through the owner's explicit opt-in.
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
        # cf-161 C03: all three resting lanes (the rebased radiance-q27-i4r
        # included) are gpu-homed now — U-6's un-homed special case is retired
        # with the rebase, so every resting hop reads from the gpu render.
        lane_rendered = ((L.rendered_config("gpu").get("peers") or {}).get(lane) or {}).get("models") or []
        assert lane_rendered == lane_ev["models_allowed"], (
            f"C05/D19: peers.{lane}.models {lane_rendered!r} != its evidence {lane_ev['models_allowed']} "
            "— the resting lane's serving authority has not landed (designed-red naming C03-dev's peer block)"
        )
        resting_routed |= {k for k, e in catalog.items()
                           if k in lane_wire or (e or {}).get("modelID") in lane_wire}
    phantoms = []
    for key in sorted(catalog):
        if (key in served or key in aliases or key in peers_routed or key in vllm_routed
                or key in rad_routed or key in q27_routed or key in resting_routed):
            continue
        if key.endswith(WORKLOAD_ALIAS_SUFFIXES):
            continue
        if key in L.REMOVED_IDS:
            phantoms.append(f"{key} (ruled out in the 2026-10-24 replan — C05 deletes it)")
        else:
            phantoms.append(f"{key} (not served by the gpu-ai render)")
    assert not phantoms, (
        "catalog names ids nothing serves — C05 AC2 (no entry for a model that "
        "does not serve): " + "; ".join(phantoms)
    )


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
    Strata pin, and the default agent, are byte-stable."""
    doc = json.loads(_strip_jsonc_comments(OPENCODE_JSONC.read_text()))
    prov = doc["providers"]["gpu-ai"]
    settings = prov["settings"]
    assert settings["baseURL"] == "https://llama.spencerslab.com/v1"
    assert settings["headerTimeout"] == 7200000 and settings["chunkTimeout"] == 7200000, (
        f"timeout surface changed: {settings}"
    )
    assert doc.get("default_agent") == "plan", (
        f"default_agent = {doc.get('default_agent')!r} — C05 edits the gpu-ai models map only"
    )


# --- conditional Q4-default arm: absence guard (not executed) ----------------


def test_c05_default_route_flip_not_applied_without_a_repin():
    """C05-era conditional guard; the Q4-default flip LANDED by the owner's
    in-session ruling 2026-11-09, with the re-pin of tests/pipeline-models/
    surface.sh carried in the same commit as the skill re-route — exactly the
    discipline this arm predates. The needle stays (backtick-delimited, now
    -q4-precise): deleting or re-keying the default route without a test-
    session re-pin still reds here."""
    text = PIPELINE_MODELS_SKILL.read_text()
    assert "gpu-ai/qwen3.8-flash-next-strata-q4" in text, (
        "pipeline-models default route changed without the approved flip + "
        "surface.sh re-pin (test-session property) — route this to coord"
    )
    rows = [ln for ln in text.splitlines() if ln.startswith("| `gpu-ai`")]
    assert rows and any("qwen3.8-flash-next-strata-q4" in r for r in rows), (
        f"no gpu-ai favorites row routes to the Strata q4 default: {rows}"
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
