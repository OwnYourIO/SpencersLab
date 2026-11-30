# cf-143 C02 — the FULL serving profile contract (chunks/C02.md Tests bullet 2;
# AC3). Q10 ruled the shadow profile VOID: the engine ships the complete
# RESEARCH "Serving envelope" as SINGLE-SOURCE scalars; set equality is ORDER-
# INSENSITIVE but EXACT — an extra key is as red as a missing one, because every
# stale-guide survivor shipped is a boot-time refusal or a silently different
# memory story (RESEARCH "Guide corrections").
#
# Era re-anchors (dated, replaced — never silently deleted): cf-144 C01 TP2
# re-pin (P04); C03 carrier move (DATA into the radiance: block); D43 2026-11-22
# (the profile proven against the wrapper-composed VECTOR, sandbox-proven).
#
# cf-161 C02 RE-FORGE (2026-11-30, R2 — the third transport move): the 2.x
# engine REFUSES pre-2.0 CLI flags outright (RESEARCH §2), so the argv replay
# retires and the same set-equality law runs over the rendered radiance.yaml
# (radiance_testlib's YAML harness: the sandbox stub cats the --config file the
# engine exec receives). Owner change 2026-11-30 ("pass the kv value in like
# the model") lands here as the KV trio: (a) SOURCING — a planted sentinel must
# move the rendered kv key, (b) REFUSAL — an unset kv input must kill the boot
# naming RADIANCE_KV_CACHE_DTYPE, (c) MODEL-PARITY — the :? guard sits beside
# the model guards and no `:-` kv byte survives. The R4 "re-stamp the fallback
# to :-i8" plan is SUPERSEDED by that ruling: there is no shipped kv byte.
# RADIANCE_MAX_NUM_SEQS keeps its shipped fallback UNTOUCHED — this suite pins
# that too, so a seqs "helpful" move reddens here.
#
# Red state at handoff (designed, per cf-161 test wave): the FORM/config legs
# are RED until C02 lands the rad-yaml move + pin trio + authored kv env + the
# total-preserving host-pool; the refusal and sourcing legs are red for the same
# reason (no 2.x FORM to boot). The arithmetic-comment leg is GREEN today and
# must stay green (C02 touches the pack ledger, not the memory arithmetic).
#
# Run per-directory: python3 -m pytest charts/radiance/tests -v

from __future__ import annotations

import re

import pytest

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)
c04_wiring = pytest.mark.skipif(
    not R.SERVICE_VALUES.is_file() or not R.service_block_present(),
    reason="cf-143 C04: the service radiance: subtree is not on this commit yet",
)

# The full 2.x refusal guard list (RESEARCH §2/§3): a serve FORM byte carrying
# ANY pre-2.0 flag token boots-dead — the engine "refuses and prints the
# equivalent file". --config itself is the sanctioned exception.
LEGACY_FLAG_TOKENS = tuple(sorted(R.YAML_KEY_BY_FLAG)) + ("--served-model-name", "--extra_body")


def _fn_composition(env_over=None):
    """The fn lane's triple: shipped serve FORM + rendered env + sandbox facts.
    Designed-red naming C02 while the 2.x FORM or the lane env is absent
    (radiance_testlib.lane_composition raises with the ruling named)."""
    return R.lane_composition("radiance", env_over=env_over)


@c04_wiring
@helm_skip
def test_ac3_composed_vector_is_the_full_profile_set():
    """Set equality, order-insensitive, exact — every key once, every value as
    pinned — at the 2.x RUNTIME shape (cf-161 re-forge): the radiance.yaml the
    engine parses when the shipped FORM boots on this lane's rendered env. The
    YAML analogue of the argv law keeps its teeth: missing/incorrect keys,
    EXTRA keys (a key the profile does not rule is as fatal as one the engine
    would refuse), duplicated keys, the served id as the single `models.<id>:`
    entry key (R6)."""
    rendered = R.lane_rendered_config("radiance")
    res = R.profile_config_check("radiance", rendered)
    assert not res["missing"], (
        f"C02 AC3 [{R.FN_RELEASE}]: rendered config diverges from the FULL pinned profile\n"
        f"  missing/incorrect: {res['missing']}"
    )
    assert not res["dupes"], f"C02 AC3: duplicated keys {res['dupes']} — the profile ships each exactly once"
    assert not res["extra"], (
        f"C02 AC3/D43: rendered config carries keys the ruled profile does not: {sorted(res['extra'])} — "
        "an extra key is as fatal as a missing one (the profile law, values.yaml); a NEW 2.x key is a "
        "ruling, re-frozen by the test session, never quietly introduced"
    )
    assert res["models_keys"] == [res["served"]], (
        f"C02 AC3/R6 [{R.FN_RELEASE}]: the models entry keys are {res['models_keys']}, want EXACTLY "
        f"['{res['served']}'] — on 2.x the served name IS the entry key, not a flag"
    )


@c04_wiring
@helm_skip
def test_ac3_env_is_the_single_sizing_source():
    """The sizing single-source law: the pod resources still splice from the fn
    BLOCK scalars (guaranteedMemoryGi 110 is the P11 HELD value; cpu is
    authored), and every non-FORM profile value reaches the render through
    exactly ONE env channel — the rendered RADIANCE_* env equals the profile's
    projection exactly. cf-161 sharpens the projection: the kv line is REQUIRED
    here (every lane authors it — no fallback to ride) while the seqs line
    stays UNprojected (fallback-equal authors nothing)."""
    block = R.service_block()
    assert isinstance(block, dict), "C03: no radiance: block — the scalar home does not exist yet"
    app = block.get("app-template") or {}
    for key in ("guaranteedMemoryGi", "cpuCores"):
        assert app.get(key) == R.SCALARS[key], (
            f"C03/D43: radiance-block app-template.{key} is {app.get(key)!r}, want {R.SCALARS[key]} — "
            "resources splice from the block scalars (guaranteedMemoryGi 110 is the P11 HELD value, "
            "the DOWN re-pin is post-boot)"
        )
    docs, _ = R.render(release=R.FN_RELEASE, service=True)
    res = R.resources(R.serve_container(R.deployment(docs)))
    assert res["limits"]["memory"] == f"{app['guaranteedMemoryGi']}Gi"
    assert res["limits"]["cpu"] == str(app["cpuCores"])
    comp = _fn_composition()
    want_env = R.expected_env(R.FULL_PROFILE)
    assert R.ENV_KV_CACHE_DTYPE in want_env, (
        "cf-161 harness fault: the projection dropped the required kv input — the guard would have "
        "nothing to check; the testlib keeps kv in ENV_REQUIRED"
    )
    got_env = comp["env"]
    missing = {k: v for k, v in want_env.items() if got_env.get(k) != v}
    extra = {k: v for k, v in got_env.items() if k not in want_env}
    assert not missing and not extra, (
        f"C03/D43: the fn lane's rendered RADIANCE_* env diverges from the profile projection\n"
        f"  missing/incorrect: {missing}\n  extra (second channel or unmapped): {extra}"
    )


@c04_wiring
@helm_skip
def test_ac3_model_path_is_the_anchor():
    """model equals the block's modelPath (the pack ledger: HF
    StillDeadcode/qwen3.8-next-flash-iqr-v4, 121,678,372,864 B, lfs
    25aff8c9… — registry-grounded 2026-11-30, C02 precondition). The anchor is
    THREE places (cf-161 re-anchor: ledger == env == rendered `model` key): any
    two agreeing while the third drifts is how a lane serves the sibling's
    pack — or a startup-REFUSED pack."""
    block = R.service_block()
    vals = (block.get("app-template") or {}) if isinstance(block, dict) else {}
    assert vals.get("modelPath") == R.MODEL_PATH, (
        f"C03: block modelPath {vals.get('modelPath')!r}, want {R.MODEL_PATH}"
    )
    comp = _fn_composition()
    env_model = comp["env"].get(R.ENV_MODEL_PATH)
    assert env_model == R.MODEL_PATH, (
        f"C03/D43: rendered env {R.ENV_MODEL_PATH}={env_model!r}, want {R.MODEL_PATH!r} — env is "
        "the lane's pack channel"
    )
    rendered = R.lane_rendered_config("radiance")
    leaves, _ = R.config_walk(rendered["cfg"])
    hits = leaves.get("model", [])
    assert len(hits) == 1 and hits[0][1] == R.MODEL_PATH, (
        f"C02 [{R.FN_RELEASE}]: rendered model key is {hits!r}, want exactly one at {R.MODEL_PATH!r} "
        "— the three-place modelPath anchor broke (ledger / env / rendered config)"
    )


@c04_wiring
@helm_skip
def test_ac3_absence_needles():
    """Absence at both layers, 2.x shape: the rendered config must not carry
    the banned KEYS anywhere (the walk covers every scope — a banned key under
    models: is as banned at top level), and the lane env must not feed the env
    names that would produce them (env-absent is the absence mechanism for the
    absent-means-absent arms; the two REQUIRED-with-fallback-era channels are
    now kv (always authored) and seqs (fallback byte) — neither is absent-
    producible, so a banned flag here is a genuine second write)."""
    rendered = R.lane_rendered_config("radiance")
    res = R.profile_config_check("radiance", rendered)
    assert not res["absent"], (
        f"C02 AC3 (cf-144 C01 polarity) [{R.FN_RELEASE}]: banned keys present in the rendered config: "
        f"{res['absent']} — "
        "'kv-resident would take the prefix tier away (P04, doc §7)' if 'kv-resident' in res['absent'] else "
        "'api-key contradicts the keyless ruling (D8)' if any('api-key' in k for k in res['absent']) else "
        "'stale-guide key (RESEARCH Guide corrections)'"
    )
    comp = rendered["comp"]
    for env_name, flag in R.ENV_TO_FLAG.items():
        if flag in R.ABSENT_FLAGS:
            assert env_name not in comp["env"], (
                f"C03/D43: env {env_name} is authored although {flag} is a banned flag — "
                "env-absent is the absence mechanism; authoring it re-arms the refusal"
            )


@c04_wiring
@helm_skip
def test_dual_edit_guard_model_path_matches_service_repin():
    """C02 Tests bullet 2 (dual-edit guard) + C04 AC5, re-anchored three times
    (C03 block carrier; D43 env+vector; cf-161 rendered config): the ledger
    modelPath, the rendered env and the rendered config's model key are ONE
    fact in THREE places. A retarget that moves one side and not the others is
    how a lane serves the sibling's pack; the guard reddens whatever the
    direction."""
    svc = R.service_block()
    sub = svc.get("app-template") or {}
    comp = _fn_composition()
    rendered = R.lane_rendered_config("radiance")
    leaves, _ = R.config_walk(rendered["cfg"])
    hits = leaves.get("model", [])
    composed = hits[0][1] if len(hits) == 1 else None
    assert sub.get("modelPath") == comp["env"].get(R.ENV_MODEL_PATH) == composed == R.MODEL_PATH, (
        f"C03/D43: modelPath {sub.get('modelPath')!r} / env {comp['env'].get(R.ENV_MODEL_PATH)!r} "
        f"/ rendered {composed!r}, want all equal to the testlib ledger {R.MODEL_PATH!r} — "
        "three writes of one fact must move together"
    )


# --- cf-161 C02: the 2.x FORM law -------------------------------------------------


@c04_wiring
@helm_skip
def test_form_execs_config_not_argv():
    """C02 AC4 (R1): the serve FORM renders a radiance.yaml and execs
    `radiance --config <file>`; `exec radiance "$@"` is GONE (plan AC4's grep
    bar, proven live here: the sandbox probe + the compose facts). The refusal
    teeth: a FORM byte carrying ANY pre-2.0 flag token is the shape 2.x boots
    dead on (RESEARCH §2: "Started with such a command line, it refuses") — so
    flag NAMES left in the FORM are not merely stale, they are the boot-killer.
    The engine is STILL exec'd by BARE name (§D1.5, carried onto 2.x): the
    probe run against a PATH without the stub must die 127 naming `radiance`."""
    comp = _fn_composition()
    script = comp["script"][2]
    assert 'exec radiance "$@"' not in script, (
        "C02 AC4: the serve FORM still ends with `exec radiance \"$@\"` — the argv transport "
        "is boot-refused on 2.x (RESEARCH §2); designed-red naming C02"
    )
    assert "radiance --config" in script, (
        "C02 AC4: the serve FORM never execs `radiance --config` — the rad-yaml move has not landed"
    )
    strays = [tok for tok in LEGACY_FLAG_TOKENS if tok in script]
    assert not strays, (
        f"C02 AC4/R1: the FORM bytes still carry legacy flag tokens {strays} — 2.x REFUSES the pre-2.0 "
        "CLI surface (RESEARCH §2 [13]); the key names live in the RENDERED YAML, not in argv"
    )
    facts = comp["facts"]
    assert facts["probe_rc"] == 127 and facts["probe_token"] == "radiance", (
        f"§D1.5/cf-161: bare-name probe answers rc={facts['probe_rc']} token={facts['probe_token']!r} — "
        "the FORM must reach the engine by bare name through PATH (ENTRYPOINT [\"radiance\"] identity "
        "law; re-pathing it forks the engine identity away from the image pin)"
    )


@c04_wiring
@helm_skip
def test_kv_passed_in_is_sourced_not_hardcoded():
    """C02 Tests — KV passed-in, arm (a) SOURCING (owner 2026-11-30, falsifiable
    both ways): each lane's AUTHORED kv value renders into the config kv key
    EXACTLY ONCE; planting the sentinel (bf16 — engine-accepted, ruled by no
    lane) must MOVE the rendered value. A FORM that hardcodes the kv key passes
    the plain render and fails the plant — that is the whole point of the pair;
    a FORM that drops the key fails the plain render."""
    for name in R.ALL_LANE_NAMES:
        want = R.LANE_KV_AUTHORED[name]
        rendered = R.lane_rendered_config(name)
        leaves, _ = R.config_walk(rendered["cfg"])
        hits = leaves.get("kv-cache-dtype", [])
        assert len(hits) == 1 and hits[0][1] == want, (
            f"cf-161 C02(a) [{name}]: rendered kv-cache-dtype is {hits!r}, want EXACTLY one at the "
            f"authored value {want!r} — the lane passes its kv like its model path"
        )
        planted = R.lane_rendered_config(name, env_over={R.ENV_KV_CACHE_DTYPE: R.KV_SENTINEL})
        pleaves, _ = R.config_walk(planted["cfg"])
        phits = pleaves.get("kv-cache-dtype", [])
        assert len(phits) == 1 and phits[0][1] == R.KV_SENTINEL, (
            f"cf-161 C02(a) [{name}]: planted sentinel {R.KV_SENTINEL!r} did not reach the config "
            f"(rendered {phits!r}) — the kv value is HARDCODED in the FORM, the exact global-hardcode "
            "asymmetry vs the model the owner's change rejects"
        )


@c04_wiring
@helm_skip
def test_kv_unset_refuses_and_names_the_input():
    """C02 Tests — KV passed-in, arm (b) REFUSAL: run the FORM with the kv input
    UNSET → hard boot refusal whose message NAMES RADIANCE_KV_CACHE_DTYPE, the
    same shape as the model-id `:?` refusal. No config may be composed, no
    argv/config may reach the engine — a lane may NOT silently inherit any
    default (the shipped `:-fp8` byte's silent-ride class, retired by the
    owner's change)."""
    for name in R.ALL_LANE_NAMES:
        comp = R.lane_composition(name, env_over={R.ENV_KV_CACHE_DTYPE: None})
        assert R.ENV_KV_CACHE_DTYPE not in comp["env"], (
            f"cf-161 C02(b) [{name}]: harness fault — the kv env survived the unset plant"
        )
        facts = comp["facts"]
        assert facts["rc"] != 0, (
            f"cf-161 C02(b) [{name}]: the FORM exited {facts['rc']} with the kv input UNSET — "
            "a lane without its kv must die at the guard (any fallback ride, rendered or engine-"
            "default, is the R4 shape the owner rejected)"
        )
        assert facts["config"] is None and facts["argv"] is None, (
            f"cf-161 C02(b) [{name}]: the FORM still booted a config/argv with the kv input unset — "
            "the guard must refuse BEFORE composing anything"
        )
        assert R.ENV_KV_CACHE_DTYPE in facts["stderr"] + facts["stdout"], (
            f"cf-161 C02(b) [{name}]: the refusal does not name {R.ENV_KV_CACHE_DTYPE} — "
            f"an unnamed exit is undiagnosable from the pod log (stderr {facts['stderr'][:160]!r})"
        )


@c04_wiring
@helm_skip
def test_kv_guard_is_model_parallel_and_no_fallback_byte_survives():
    """C02 Tests — KV passed-in, arm (c) MODEL-PARITY + the AC5 byte bars: the
    kv `:?` guard sits INSIDE the contiguous required-guard block that holds
    the model guards (between the first and last `:?` line every required
    channel must appear — 'beside' without pinning dev's line numbers); NO
    `RADIANCE_KV_CACHE_DTYPE:-` shipped-fallback byte survives anywhere in
    chart-owned bytes; and the SEQS half stays untouched — the
    `${RADIANCE_MAX_NUM_SEQS:-8}` byte is still there (the owner change names
    kv only; a seqs 'improvement' reddens here)."""
    comp = _fn_composition()
    lines = comp["script"][2].splitlines()
    guard_idx = [i for i, ln in enumerate(lines) if ":?" in ln]
    assert guard_idx, (
        "cf-161 C02(c): the FORM carries no `:?`-required guard block — model guards missing (era "
        "law) and the kv input has nothing to sit beside"
    )
    block = "\n".join(lines[guard_idx[0]:guard_idx[-1] + 1])
    for env_name in sorted(R.ENV_REQUIRED):
        assert f"{env_name}:?" in block, (
            f"cf-161 C02(c): {env_name}:? is not part of the contiguous guard block "
            "(the kv guard must sit BESIDE the model guards — one law, one place)"
        )
    assert "RADIANCE_KV_CACHE_DTYPE:?" in block, (
        "cf-161 C02(c)/AC5: no `RADIANCE_KV_CACHE_DTYPE:?` guard — the kv channel is not "
        "required-input yet; designed-red naming C02"
    )
    chart_text = R.chart_carrier_text()
    assert "RADIANCE_KV_CACHE_DTYPE:-" not in chart_text, (
        "cf-161 C02(c)/AC5: a RADIANCE_KV_CACHE_DTYPE:- shipped-fallback byte survives in chart "
        "bytes — the silent-ride byte the owner's change deletes (today's `:-fp8` is the red)"
    )
    m = re.search(r"\$\{\s*RADIANCE_MAX_NUM_SEQS:-(\d+)\s*\}", chart_text)
    assert m and m.group(1) == R.MAX_NUM_SEQS_DEFAULT, (
        f"cf-161 C02(c): the seqs fallback byte ${'{R.ENV_MAX_NUM_SEQS}:-8'} is missing or moved — "
        "the owner change names kv only; the seqs shipped fallback stays untouched (its rationale "
        "comment re-stamps 256->32, the BYTE does not move)"
    )


@c04_wiring
@helm_skip
def test_refused_values_never_render():
    """C02 Tests 'Refusal guards', rendered-half: every lane's kv key carries an
    ACCEPTED dtype for OUR families (bf16/i8/i6r/i4r — plain fp8 is E4M3-plugin
    territory none of ours occupy, RESEARCH §4), no refused dtype token appears
    anywhere in the rendered config, and the pack the lane serves is one of the
    allowed replacements — a startup-refused pack name (block FP8 trunk, MXFP4
    trunk) must not survive on any live lane surface."""
    for name in R.ALL_LANE_NAMES:
        rendered = R.lane_rendered_config(name)
        leaves, _ = R.config_walk(rendered["cfg"])
        kv = [v for _, v in leaves.get("kv-cache-dtype", [])]
        assert len(kv) == 1 and kv[0] in R.KV_DTYPES_ACCEPTED, (
            f"C02 refusal guard [{name}]: rendered kv-cache-dtype {kv!r} is not in the accepted set "
            f"{R.KV_DTYPES_ACCEPTED} for our model families (fp8 is refused for these plugins, "
            "RESEARCH §4 — the boot refusal must never be a silent ride here)"
        )
        blob = rendered["raw"]
        refused = [tok for tok in (R.FP8_V4_TOKEN, R.K6_V4_TOKEN) if tok in blob]
        assert not refused, (
            f"C02 refusal guard [{name}]: the rendered config carries refused dtype tokens {refused}"
        )
        bad_pack = [p for p in R.REFUSED_PACK_LITERALS if p in blob]
        assert not bad_pack, (
            f"C02 refusal guard [{name}]: the rendered config names a startup-REFUSED pack {bad_pack} "
            "— 2.x refuses block-FP8/MXFP4 containers at boot by the name of the first such weight "
            "(RESEARCH §5); designed-red naming C02's pack swap"
        )


@c04_wiring
@helm_skip
def test_host_pool_ships_the_model_total():
    """C02 AC7 (R5): the fn lane's rendered host-pool-mib is the model TOTAL
    (24576 = 2 x 12288/rank, RESEARCH §3 [16] "16 GiB in all, 8 GiB a rank"),
    and the derivation is STATED where it is authored — a bare 24576 with no
    rank-vs-total note is exactly the semantic trap 2.0 sets for a chart that
    used to ship the per-rank figure."""
    rendered = R.lane_rendered_config("radiance")
    leaves, _ = R.config_walk(rendered["cfg"])
    hits = leaves.get("host-pool-mib", [])
    assert len(hits) == 1 and hits[0][1] == R.FULL_PROFILE["--host-pool-mib"], (
        f"C02 AC7 [{R.FN_RELEASE}]: rendered host-pool-mib is {hits!r}, want exactly one at "
        f"{R.FULL_PROFILE['--host-pool-mib']!r} (the total-preserving value, not the old per-rank 12288)"
    )
    region = R.lane_region_text("radiance")
    flat = " ".join(region.split())
    assert str(R.FULL_PROFILE["--host-pool-mib"]) in flat, (
        "C02 AC7: the fn block does not state the new host-pool value beside the env line"
    )
    assert re.search(r"(?i)(total|per[ -]rank|across ranks|ranks?)", flat), (
        "C02 AC7/R5: the fn block never explains the 2.0 total-semantics (the value moved "
        "12288/rank -> 24576 TOTAL — without the sentence the next reader 'fixes' it back and "
        "halves the pool)"
    )


@c04_wiring
def test_scalars_commented_with_the_arithmetic():
    """AC6, era-pinned twice (C03 moved the carrier: the arithmetic comment now
    sits in the fn roster block beside the scalars it prices — same needles,
    same mandates, region text of the block is the source): C08 T-D demanded the D17 per-token derivation
    (19.3/8.9) and a class-median marking; C12 AC4 (ORIGINAL) replaced that
    basis with the printed-receipt arithmetic at the plan's 96; the C12
    AMENDMENT (owner batched answer "110 GiB (your figure)", D29) re-points
    the value AND the sums — the comment must now answer 'where did 110 come
    from': the 71.04-GiB printed budget (report 2), the owner ruling over
    D28's 96 ceiling, §D6.2's exact terms (UP 110+64+6.3 = 180.3 > 125.08 —
    the designed Pending survives; DOWN 110 + router 4.125 + system 1.158 =
    115.28 <= 125.08, 9.80 GiB free), the engine-rule walk 110 - 71.04 =
    38.96 >= 4, and the prints-its-own-budget law line. RED today (C12): the
    shipped comment still carries the 64-era derivation; the value itself
    stays pinned by the scalar-splice leg, so a comment rewrite that drops a
    mandated fact reddens HERE, not silently."""
    text = R.lane_region_text("radiance")
    flat = " ".join(text.split())
    assert "71.04" in flat, (
        "C12 AC1: the receipt anchor 71.04 (the engine's printed 'pinned by this process "
        "71.04 GiB', report 2) is absent — the scalar must be receipt-anchored (D28 class law)"
    )
    assert re.search(r"(?i)owner ruling|your figure|D29", flat), (
        "C12 AC1 amendment: the comment does not mark the 110 as the OWNER'S RULING "
        "('110 GiB (your figure)', D29 over D28's 96) — provenance of a ruling differs from a "
        "plan figure; §D6.1 says 110 is nowhere a radiance plan number (it is strata's limit "
        "envelope), so the comment must say who chose it and why it is legal"
    )
    if re.search(r"110\s*\+\s*64\s*\+\s*6\.3|180\.3[^.]{0,30}125\.08", flat):
        # The gpu-ai-era §D6.2 sum survived the clone — annotate-don't-rewrite
        # says that is legal ONLY as marked history (cf-160 C02); an
        # un-annotated survival is the stale-arithmetic leak the Q9 re-pin
        # exists to close.
        assert "cf-160" in flat, (
            "cf-160 C02 AC5: the fn subtree comment carries the gpu-ai-node strata-UP sum "
            "(180.3 > 125.08) with no cf-160 pointer — pre-move arithmetic may survive only as "
            "annotated history; strata no longer shares this node"
        )
    else:
        assert re.search(r"137\.5|112\.5|139\.7", flat) and "Pending" in flat, (
            "cf-160 C02 AC5: the fn subtree comment carries neither the annotated §D6.2 sum nor the "
            "Q9 premise terms (139.7/137.5/112.5) — the re-derived node math must be present: on the "
            "150 GB premise fn(110)+resident(25) = 135 <= 137.5 with ~2.5 GiB margin; a second "
            "claimant is CLAIM-blocked (pool of 2), never RAM-blocked beside fn"
        )
    if "115.28" in flat or re.search(r"110\s*\+\s*4\.125", flat):
        assert "cf-160" in flat, (
            "cf-160 C02 AC5: the strata-DOWN schedulability (§D6.2 115.28 <= 125.08) survives without "
            "a cf-160 pointer — that pairing died when the cards moved; annotated history only"
        )
    else:
        assert re.search(r"(110\s*\+\s*25|135\s*(?:<=|≤)\s*137\.5)", flat) or R.FN_COBOOT_MARGIN_GIB in flat, (
            "cf-160 C02 AC5: the fn lane comment lacks the re-derived schedulability (110 + 25 ~ 135 "
            "<= 137.5, ~2.5 GiB scheduler margin — the Q9 premise arithmetic standing in for the "
            "gpu-ai-node 9.80 GiB free)"
        )
    assert "38.96" in flat and re.search(r"(?i)(≥ ?4|>= ?4)", flat), (
        "C12 AC1: the engine-rule walk (110 - 71.04 = 38.96 >= 4 free-under-cgroup) is missing — "
        "the >=4 rule stated WITHOUT its computed slack at the shipped value is the vocabulary-"
        "not-arithmetic class §12.11 names"
    )
    assert re.search(r"(?i)prints? (its|the) own budget", flat), (
        "C12 AC1/D28: the budget-line law line ('the engine prints its own budget — read it') "
        "is missing — the sentence that makes the NEXT profile change walk the receipt"
    )
