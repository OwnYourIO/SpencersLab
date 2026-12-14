"""2026-11-feat-radiance-multi-instance C03 — charts/radiance becomes mechanism.

C03 relocates; it decides nothing about lane DATA (serve profiles, GPU claim
pair, memory, pack ledgers are transcribed, tp counts held, replicas held).
Its proof changed shape twice by owner ruling:

D35 (round 2) ruled the FETCH side: the chart owns the generic init-script
FORM (a configMap carrier — app-template renders command/args via plain toYaml,
no tpl) and the lane blocks supply PACK/LFS_SHA/URL/MARKER as DATA.

D43 (round 3, 2026-11-22) extends the same carrier class to the SERVE side:
the chart owns the serve-argv COMPOSE wrapper (a second ConfigMap script,
proposed key serve.sh) and the lanes supply specifics as container ENV — env
rides tpl, args never did. AC1 therefore retired the four-path render-diff
BUDGET for a RUNTIME proof: execute the shipped wrapper bytes against each
lane's RENDERED env in a sandbox POSIX shell (busybox ash / dash — the image
rootfs has neither bash nor dash, only busybox ash, receipt at the pinned
digest) and require the vector the engine would receive to EQUAL the lane's
ruled profile. The wrapper startup echo of the composed argv is the D43(2)
boot receipt and is asserted once here.

RETIRED BY D43 (dated 2026-11-22, replaced — never silently deleted): the
four-path DELTA_BUDGET engine of rounds 1-2 (the whole-render path-diff of
test_c03_render_moves_only_on_the_four_ruled_paths, its planted-drift teeth,
and the _diff_paths/_leaf_paths/_first_diff machinery), plus the two-path
modelPath==args fence. The budget compared rendered args that no longer
exist; its invariance duty now runs as the per-property proof below (the
immutable pre-move fixtures stay the baseline), and its argv duty runs as the
composed-vector legs. The budget's teeth philosophy carries: the cheap-fake
ban, the both-direction teeth, and the loud guards below.

cf-161 C02 (2026-11-30) moved the SERVE TRANSPORT a third time — rad-yaml —
and the same law-with-teeth carried onto it: the composition legs below now
read the RENDERED radiance.yaml (the sandbox stub cats the --config file),
the mutation arms plant env and follow leaf values, the rename arms rename
YAML KEY lines instead of flag tokens, and the dtype channel's shipped-
fallback legs were superseded by the required-input law (owner "pass the kv
value in like the model"). The seqs fallback legs stay, unchanged in duty —
the owner change names kv only.

Run per-directory: python3 -m pytest charts/radiance/tests -v
"""

from __future__ import annotations

import collections
import copy
import json
import re
from pathlib import Path

import pytest
import yaml

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

EVIDENCE = Path(__file__).resolve().parent / "evidence"

# The two lanes that exist today (the budget governed them; the invariance
# legs below inherit that duty) and the four the D43 composition proof spans.
MOVING_LANES = {"radiance": R.FN_RELEASE, R.Q27_APP_NAME: R.Q27_RELEASE}  # gpu releases since cf-160 C02


def _fixture(key: str) -> dict:
    path = EVIDENCE / f"pre-move-render-{key}.yaml"
    assert path.is_file(), (
        f"C03: {path.name} missing — the pre-move fixture is the baseline side of the "
        "invariance proof; re-derive it with charts/radiance/tests/capture_c03_fixtures.py"
    )
    return yaml.safe_load(path.read_text())


def _fold(text: str) -> str:
    """Fold the pool name to the fixture token (see the fixture header): the rename
    is the one difference C03 may inherit, and a retired-pool spelling folds to
    `<POOL>-1`, which matches nothing. cf-161 C04: TWO live pools now — the
    invariance proof is pool-agnostic by design (the per-lane key exactness
    lives in the claim teeth and the tp-vs-claim leg, which read
    LANE_POOL_CLAIM[lane]), so both ruled pool names fold to the same token."""
    return text.replace(R.GPU_CLAIM, "<POOL>").replace(R.W7900_CLAIM, "<POOL>")


def _rendered_deployment(key: str) -> dict:
    """The release's render at the shape production feeds it, routed through the
    sanctioned per-lane renderer: fn/q27 via the service overlay, the resting
    lanes via their block renders — the same resolver COMPOSITION_LANES uses.
    The hand-mapped MOVING_LANES body reddened KeyError on the resting lanes as
    soon as the tp/claim leg went four-wide (2026-11-22 repair: the law spans
    four releases, a two-entry map cannot be its reader)."""
    deps = [d for d in R.lane_docs(key) if d.get("kind") == "Deployment"]
    assert len(deps) == 1, f"{key}: expected one Deployment, got {len(deps)}"
    return deps[0]


# _serve_ctr() retired 2026-11-22 (test-repair pass, replaced — never silently
# deleted): no leg called it after the D43 re-pin — the composition legs read
# the container through R.lane_composition/R.serve_container and the tp/claim
# leg through _rendered_deployment. A second container reader with no caller is
# the day someone uses it instead of the sanctioned one.


# --- AC1 (D43 / cf-161): the rendered config IS the ruled profile, per lane -------
#
# The proof runs the SHIPPED carrier bytes — a static read of the script or a
# profile constant copied twice proves nothing (that is the cheap fake the ban
# leg below forbids). Each leg takes the render's ConfigMap FORM, the lane's
# rendered env, and the sandbox shell; the radiance.yaml the engine stub
# receives via --config is the only witness accepted (cf-161: the argv witness
# retired with the transport — 2.x refuses the pre-2.0 CLI, RESEARCH §2).


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_composed_argv_equals_the_ruled_profile(name):
    """C03 AC1 (D43, re-forged by cf-161 R2): executing the shipped serve FORM
    against the lane's rendered env yields EXACTLY the ruled profile — every
    key once, every value pinned, no extra (an extra key is as red as a missing
    one, the era's set-equality law carried across the transport change), the
    served id as the single models: entry key. Designed-red until C02 lands the
    rad-yaml FORM and the authored envs; the i4r lane is red twice over (its
    block has not landed — the message names C03)."""
    rendered = R.lane_rendered_config(name)
    res = R.profile_config_check(name, rendered)
    assert not res["missing"], (
        f"C03 AC1 [{name}]: the rendered config diverges from the ruled profile\n"
        f"  missing/incorrect: {res['missing']}"
        "\n  [cf-205 C12 era, dated: for radiance-flash-tp1/radiance-q435-tp2 the ruled authority "
        "moved by owner rulings D-P39/D-P41 (524288 via yarn:2 / native 1M) — on those two lanes "
        "this is a DESIGNED-RED naming C12 until the reconfig env bytes land; a divergence on "
        "any other lane is a regression.]"
    )
    assert not res["extra"], (
        f"C03 AC1/D43 [{name}]: the rendered config carries keys the ruled profile does not: "
        f"{sorted(res['extra'])} — an extra key is as fatal as a missing one (the profile law)"
    )
    assert not res["dupes"], f"C03 AC1/D43 [{name}]: rendered config repeats keys {res['dupes']}"
    assert res["models_keys"] == [res["served"]], (
        f"C03 AC1/R6 [{name}]: models entry keys {res['models_keys']}, want EXACTLY "
        f"['{res['served']}'] — the served name is the entry key on 2.x"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_composition_reads_env_not_the_carrier(name):
    """D43 teeth direction ONE (env → config, cf-161 YAML shape): mutate one
    required env value — RADIANCE_TP to an out-of-contract 9 and the model
    path to a probe path — and EXACTLY the mapped keys may move in the
    rendered config; every other leaf stays equal. A FORM that restates values
    instead of rendering them cannot pass this leg no matter what its text
    looks like: the mutation is in the env, not the bytes."""
    base_render = R.lane_rendered_config(name)
    base_leaves, _ = R.config_walk(base_render["cfg"])
    comp = base_render["comp"]
    for env_name, probe_value, leaf in (
        (R.ENV_TP, "9", "tp"),
        (R.ENV_MODEL_PATH, "/probe/other-model.rad", "model"),
    ):
        assert env_name in comp["env"], f"C03/D43 [{name}]: rendered env lacks {env_name} to mutate"
        moved = R.lane_rendered_config(name, env_over={env_name: probe_value})
        leaves_after, _ = R.config_walk(moved["cfg"])
        hits = leaves_after.get(leaf, [])
        assert len(hits) == 1 and hits[0][1] == probe_value, (
            f"C03/D43 [{name}]: env {env_name}={probe_value!r} did not reach {leaf} "
            f"(rendered {hits!r}) — env is the ruled channel for it"
        )
        drift = {
            k for k in set(base_leaves) | set(leaves_after)
            if k != leaf
            and [(p.rsplit(".", 1)[-1], v) for p, v in base_leaves.get(k, [])]
            != [(p.rsplit(".", 1)[-1], v) for p, v in leaves_after.get(k, [])]
        }
        assert not drift, (
            f"C03/D43 [{name}]: {env_name}={probe_value!r} also moved {sorted(drift)} — one env, "
            "one key; a key reacting to the wrong env is the crossed-wires class"
        )


@pytest.mark.parametrize("flag", sorted(R.FORM_FIXED_FLAGS))
@helm_skip
def test_c03_form_flags_reach_every_lane_from_the_carrier(flag):
    """D43 teeth direction TWO (FORM → config, cf-161 YAML shape): rename the
    fixed KEY LINE (`port:` / `host:`) INSIDE the carrier bytes and EVERY lane's
    rendered config must lose that leaf and grow the renamed one at the FORM's
    value. The rename must find the key line (a FORM-fixed key with no carrier
    byte is not carrier-sourced) — proving the fixed keys are the chart's while
    the DATA keys above are the lanes'. Runs across all five lanes per key: the
    FORM is one script and a per-lane drift here is the fork class."""
    leaf = R.YAML_KEY_BY_FLAG[flag]
    docs = R.lane_docs("radiance")
    hit = R.serve_script_from_render(docs)
    assert hit is not None, (
        "C02/D43: no chart-owned serve FORM in the render — the FORM teeth have nothing "
        "to bite; designed-red naming C02 (rad-yaml move)"
    )
    renamed = hit[2].replace(f"{leaf}:", f"{leaf}-x:")
    assert renamed != hit[2], (
        f"C02/D43: the carrier bytes never render a `{leaf}:` key line — every lane's profile "
        "requires the fixed spine, so it must come from the chart-owned FORM"
    )
    for name in sorted(R.COMPOSITION_LANES):
        comp = R.lane_composition(name)
        after = R.compose_serve_argv(renamed, comp["env"])
        assert after["config"] is not None, (
            f"C02/D43 [{name}]: renaming `{leaf}:` broke the FORM outright (rc {after['rc']}, "
            f"stderr {after['stderr'][:160]!r}) — the probe renames a key line, not the script's spine"
        )
        leaves, _ = R.config_walk(yaml.safe_load(after["config"]))
        assert leaf not in leaves, (
            f"C02/D43 [{name}]: `{leaf}` still rendered after the key-line rename — the value "
            "reaches the config from OUTSIDE the renamed carrier byte (a second config source)"
        )
        hits = leaves.get(f"{leaf}-x", [])
        assert hits and all(v == R.FORM_FIXED_FLAGS[flag] for _, v in hits), (
            f"C02/D43 [{name}]: the renamed key carried a value other than the FORM's "
            f"{R.FORM_FIXED_FLAGS[flag]!r}: {hits!r}"
        )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_seqs_channel_env_moves_only_max_num_seqs(name):
    """D-16 channel teeth (seqs, mutation arm — class UNTOUCHED by the owner
    2026-11-30 change, which names kv only; re-forged onto the YAML witness):
    plant RADIANCE_MAX_NUM_SEQS=9 and EXACTLY max-num-seqs may move to 9 in the
    rendered config; every other key stays equal. The channel that lets a lane
    size its own seqs must survive the rad-yaml move with the same ${...:-8}
    spine — the receipt-gate M bar reads that fallback digit."""
    base_render = R.lane_rendered_config(name)
    base_leaves, _ = R.config_walk(base_render["cfg"])
    moved = R.lane_rendered_config(name, env_over={R.ENV_MAX_NUM_SEQS: "9"})
    leaves_after, _ = R.config_walk(moved["cfg"])
    hits = leaves_after.get("max-num-seqs", [])
    assert len(hits) == 1 and hits[0][1] == "9", (
        f"C03/D-16 [{name}]: env seqs=9 did not reach max-num-seqs "
        f"(rendered {hits!r}) — the seqs channel lost its env arm in the rad-yaml move"
    )
    drift = {k for k in set(base_leaves) | set(leaves_after)
             if k != "max-num-seqs" and base_leaves.get(k) != leaves_after.get(k)}
    assert not drift, (
        f"C03/D-16 [{name}]: the seqs env also moved {sorted(drift)} — one env, one key"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_seqs_channel_fallback_is_the_shipped_byte_never_256(name):
    """D-16 fallback teeth (the hazard, RESEARCH §4.1 era + §3 cf-161
    re-stamp): with the seqs env absent the FORM renders the shipped byte 8 —
    NEVER an engine default the chart does not ship (1.x's was 256, sized at
    256x-context for a parked lane; 2.4.1 moved the default to 32, RESEARCH §3
    [11] — and 32 still re-prices every resting lane's worst case against a
    budget no print funded). The digit is UNTOUCHED by the owner's kv-only
    change; only the rationale re-stamps. Byte-identity guarantee: an env-less
    lane renders exactly what it renders today."""
    comp = R.lane_composition(name)
    env = {k: v for k, v in comp["env"].items() if k != R.ENV_MAX_NUM_SEQS}
    facts = R.compose_serve_argv(comp["script"][2], env)
    assert facts["config"] is not None, f"C03/D-16 [{name}]: FORM died with seqs env removed"
    leaves, _ = R.config_walk(yaml.safe_load(facts["config"]))
    hits = leaves.get("max-num-seqs", [])
    assert len(hits) == 1 and hits[0][1] == R.MAX_NUM_SEQS_DEFAULT, (
        f"C03/D-16 [{name}]: absent seqs env rendered {hits!r}, want exactly one at the shipped "
        f"fallback {R.MAX_NUM_SEQS_DEFAULT!r} — never absent (the engine default, 256 in 1.x / "
        "32 in 2.x, would re-size every parked lane without a print)"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_seqs_channel_composes_from_the_carrier_alone(name):
    """D-16 rename-token teeth (single FORM source, seqs; YAML key-line
    shape): rename the `max-num-seqs:` key INSIDE the carrier bytes and every
    lane must lose the key from its rendered config — the value reaches the
    config only from the one carrier byte, never a second source. The seqs
    channel kept its fallback class through cf-161; the DATA is per-lane, the
    key byte is one place."""
    docs = R.lane_docs("radiance")
    hit = R.serve_script_from_render(docs)
    assert hit is not None, "C02/D-16: no serve FORM to rename — designed-red naming C02"
    renamed = hit[2].replace("max-num-seqs:", "max-num-seqs-x:")
    assert renamed != hit[2], (
        "C02/D-16: the carrier bytes never render a max-num-seqs: key — the seqs channel has no FORM byte"
    )
    comp = R.lane_composition(name)
    after = R.compose_serve_argv(renamed, comp["env"])
    assert after["config"] is not None, (
        f"C02/D-16 [{name}]: renaming max-num-seqs: broke the FORM outright (rc {after['rc']})"
    )
    leaves, _ = R.config_walk(yaml.safe_load(after["config"]))
    assert "max-num-seqs" not in leaves, (
        f"C02/D-16 [{name}]: max-num-seqs still rendered after the key rename — a second "
        "config source outside the carrier byte"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_dtype_channel_env_moves_only_kv_cache_dtype(name):
    """D-16 channel teeth (dtype, mutation arm — class now ENV_REQUIRED per the
    owner 2026-11-30 change, re-forged onto the YAML witness): the dtype env
    moves ONLY kv-cache-dtype; the seqs byte and every other key stay equal.
    The two channels are independent — a dtype env that also shifted seqs is
    the crossed-wires class. The plant value is the ruled-by-no-lane sentinel
    (never a refused dtype — the FORM refusing its own input would mask the
    channel proof)."""
    base_render = R.lane_rendered_config(name)
    base_leaves, _ = R.config_walk(base_render["cfg"])
    moved = R.lane_rendered_config(name, env_over={R.ENV_KV_CACHE_DTYPE: R.KV_SENTINEL})
    leaves_after, _ = R.config_walk(moved["cfg"])
    hits = leaves_after.get("kv-cache-dtype", [])
    assert len(hits) == 1 and hits[0][1] == R.KV_SENTINEL, (
        f"C03/D-16 [{name}]: dtype env {R.KV_SENTINEL!r} did not reach kv-cache-dtype "
        f"(rendered {hits!r}) — the dtype channel lost its env arm (or hardcodes the key)"
    )
    drift = {k for k in set(base_leaves) | set(leaves_after)
             if k != "kv-cache-dtype" and base_leaves.get(k) != leaves_after.get(k)}
    assert not drift, (
        f"C03/D-16 [{name}]: the dtype env also moved {sorted(drift)} — the two channels are independent"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_dtype_channel_refuses_when_unset_never_falls_back(name):
    """cf-161 owner change (replaces the D-3/D-16 "fallback is the shipped byte
    fp8" legs — SUPERSEDED-WITH-RENAME, dated): the dtype channel left the
    ENV_DEFAULTED class for the model's required-input law. With the kv env
    absent the FORM must DIE at the guard naming RADIANCE_KV_CACHE_DTYPE and
    compose NOTHING — the fp8 fallback byte is deleted (fp8 is boot-refused
    for our families anyway, RESEARCH §4: keeping a fallback byte would ship a
    value that cannot boot AND re-create the silent-ride asymmetry the owner
    rejected). The primary trio lives in test_serve_args; this is the channel-
    mechanics twin across every composition lane."""
    comp = R.lane_composition(name, env_over={R.ENV_KV_CACHE_DTYPE: None})
    facts = comp["facts"]
    assert facts["rc"] != 0, (
        f"cf-161 [{name}]: FORM exited {facts['rc']} with the kv input unset — required input must "
        "fail loud (the shipped-byte ride is retired)"
    )
    assert facts["config"] is None and facts["argv"] is None, (
        f"cf-161 [{name}]: something reached the engine despite the unset kv input — the guard "
        "must refuse before composing"
    )
    assert R.ENV_KV_CACHE_DTYPE in facts["stderr"] + facts["stdout"], (
        f"cf-161 [{name}]: the refusal names no variable — pod-log diagnosability is the point "
        "of the :? law"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_dtype_channel_composes_from_the_carrier_alone(name):
    """D-16 rename-token teeth (single FORM source, dtype; YAML key-line
    shape): renaming the `kv-cache-dtype:` key inside the carrier removes the
    key from every lane's rendered config — one byte, no second source."""
    docs = R.lane_docs("radiance")
    hit = R.serve_script_from_render(docs)
    assert hit is not None, "C02/D-16: no serve FORM to rename — designed-red naming C02"
    renamed = hit[2].replace("kv-cache-dtype:", "kv-cache-dtype-x:")
    assert renamed != hit[2], (
        "C02/D-16: the carrier bytes never render a kv-cache-dtype: key — the dtype channel has no FORM byte"
    )
    comp = R.lane_composition(name)
    after = R.compose_serve_argv(renamed, comp["env"])
    assert after["config"] is not None, (
        f"C02/D-16 [{name}]: renaming kv-cache-dtype: broke the FORM outright (rc {after['rc']})"
    )
    leaves, _ = R.config_walk(yaml.safe_load(after["config"]))
    assert "kv-cache-dtype" not in leaves, (
        f"C02/D-16 [{name}]: kv-cache-dtype still rendered after the key rename — a second "
        "config source outside the carrier byte"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_kv_dtype_is_not_a_request_body_channel(name):
    """D-8/D43 (the real law the launch brief called the "--extra_body law"):
    the KV dtype is a BOOT-time fact (the pool is built at startup), so it
    reaches the engine ONLY through the FORM's env channel — never a per-
    request body param, never a second config write. cf-161 re-anchor: the
    equality is now strict (the kv value is REQUIRED — the old leg's
    fallback-default tolerance died with the shipped byte)."""
    rendered = R.lane_rendered_config(name)
    hit = rendered["comp"]["script"]
    assert "--extra_body" not in hit[2], (
        "C03/D43/D-8: the serve FORM carries --extra_body — a request-body dtype is a second "
        "argv source and a boot-time pool decision made per-request (the dtype channel is env, D-8)"
    )
    leaves, _ = R.config_walk(rendered["cfg"])
    kv = leaves.get("kv-cache-dtype", [])
    assert len(kv) == 1 and kv[0][1] == str(rendered["comp"]["env"][R.ENV_KV_CACHE_DTYPE]), (
        f"C03/D43 [{name}]: kv-cache-dtype {kv!r} did not arrive through the "
        f"{R.ENV_KV_CACHE_DTYPE} env ({rendered['comp']['env'].get(R.ENV_KV_CACHE_DTYPE)!r}) — "
        "dtype is the env channel or nothing"
    )


def test_c03_required_and_defaulted_classes_are_exact():
    """The channel-class law, exact after cf-161 (replaces D-16's
    "seqs-and-dtype-are-not-required" boundary leg — SUPERSEDED-WITH-RENAME,
    dated): SEQS stays ENV_DEFAULTED (fallback byte 8 — an env-less lane must
    compose the byte, never die at a guard); KV moved to ENV_REQUIRED (every
    lane authors, an unset input must fail loud — the DEFAULTED ride is the
    R4 shape the owner rejected). The loud-guard parameterization then covers
    exactly the required set: a silent class migration in the contract dies
    here before any pod boots."""
    assert R.ENV_MAX_NUM_SEQS not in R.ENV_REQUIRED, (
        "cf-161: seqs joined ENV_REQUIRED — the owner change names kv ONLY; the seqs shipped "
        "fallback is the byte the receipt gate reads, not a failure"
    )
    assert R.ENV_MAX_NUM_SEQS in R.ENV_DEFAULTED, "cf-161: seqs left the ENV_DEFAULTED class"
    assert R.ENV_KV_CACHE_DTYPE in R.ENV_REQUIRED, (
        "cf-161: kv is not in ENV_REQUIRED — it must carry the model's required-input law "
        "(:? guard beside the model guards, C02 AC5)"
    )
    assert R.ENV_KV_CACHE_DTYPE not in R.ENV_DEFAULTED, (
        "cf-161: kv is still ENV_DEFAULTED — the shipped-fallback class is exactly what the "
        "owner's 2026-11-30 change retired"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_startup_echo_is_the_composed_vector_once(name):
    """D43(2) boot receipt, cf-161 YAML shape: the FORM tells the operator at
    startup what the engine actually got. The ONE-line argv echo law was an
    argv-era law (the vector WAS one line); with a rendered config the receipt
    may legitimately name the config file, the model, or both — so the arm is
    now AT LEAST one startup line naming the lane's model path OR the config
    target, and the vacuity guard is unchanged: zero receipt lines means the
    pod boots blind (the class D43(2) exists to kill). The served VALUES are
    proven by the config legs, not the prose of an echo."""
    comp = R.lane_composition(name)
    facts = comp["facts"]
    assert facts["rc"] == 0 and facts["argv"], f"C03/D43 [{name}]: no successful boot to echo (see AC1 leg)"
    model = str(R.lane_profile(name)["--model"])
    receipt = [ln for ln in facts["stdout"].splitlines()
               if model in ln or "--config" in ln or "radiance.yaml" in ln]
    assert receipt, (
        f"C03/D43(2)/cf-161 [{name}]: no startup receipt line naming the lane's model path or the "
        f"config target — the operator sees a silent boot. stdout was: {facts['stdout'][:220]!r}"
    )


@pytest.mark.parametrize("drop", sorted(R.ENV_REQUIRED))
@helm_skip
def test_c03_wrapper_fails_loud_on_missing_required_env(drop):
    """The loud-guard law (D43): a required env absent must kill the wrapper
    BEFORE exec with a message naming the variable — never serve a partial
    vector (a boot without --model is not a boot), never fall back to a baked
    default (that would re-smuggle lane data into the FORM). Run against the
    FULL env minus one key, and against the empty env."""
    docs = R.lane_docs("radiance")
    hit = R.serve_script_from_render(docs)
    assert hit is not None, "C03/D43: no serve wrapper to probe — designed-red naming dev round 3"
    full = R.expected_env(R.FULL_PROFILE)
    partial = {k: v for k, v in full.items() if k != drop}
    for env, what in ((partial, f"full env minus {drop}"), ({}, "empty env")):
        facts = R.compose_serve_argv(hit[2], env)
        assert facts["rc"] != 0, (
            f"C03/D43: wrapper exited 0 against the {what} — required env {drop} missing must "
            "fail loudly (a silent partial vector boots the engine on a stale default)"
        )
        assert facts["argv"] is None, (
            f"C03/D43: engine received argv even against the {what} — the guard must refuse "
            "BEFORE exec"
        )
    facts = R.compose_serve_argv(hit[2], partial)
    assert drop in facts["stderr"] + facts["stdout"], (
        f"C03/D43: the refusal against {drop} missing does not name the variable — an unnamed "
        "exit is undiagnosable from the pod log"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_rendered_env_is_the_single_sizing_authority(name):
    """D43 single-source: the rendered RADIANCE_* env equals the lane profile's
    projection EXACTLY — no missing channel, no extra env (an extra is a second
    channel for some value, or an unmapped name the wrapper cannot obey), no
    name authored twice (charged in container_env), and the block-authored
    modelPath ledger equals the env value equals the composed --model (the
    re-anchored three-place fence that replaces the two-path budget fence).
    [2026-12-08 cf-161 D46, dated: the projection now takes the lane's engine
    process env beside the flag vector, and the unmapped arm admits exactly the
    ENV_PASSTHROUGH names — a class the lane declares by ruling, not a free pass
    for unknown tokens (see test_c03_engine_process_env_is_env_only).]"""
    comp = R.lane_composition(name)
    want = R.expected_env(R.lane_profile(name), R.lane_env_passthrough(name))
    got = comp["env"]
    missing = {k: v for k, v in want.items() if got.get(k) != v}
    extra = {k: v for k, v in got.items() if k not in want}
    assert not missing and not extra, (
        f"C03/D43 [{name}]: rendered RADIANCE_* env diverges from the ruled contract\n"
        f"  missing/incorrect: {missing}\n  extra (second-channel or unmapped): {extra}"
        "\n  [cf-205 C12 era, dated: radiance-flash-tp1 gains RADIANCE_ROPE_SCALING and the 524288 "
        "digit, radiance-q435-tp2 the 1048576 digit (D-P39/D-P41) — designed-red naming C12 on "
        "those two lanes until the env lands; elsewhere a divergence is a regression.]"
    )
    unmapped = [k for k in got
                if k.startswith(R.ENV_PREFIX) and k not in R.ENV_TO_FLAG
                and k not in R.ENV_PASSTHROUGH]
    assert not unmapped, (
        f"C03/D43 [{name}]: env names outside the ruled contract: {unmapped} — the FORM has no "
        "arm for them (a FORM-fixed flag attempted through env lands here too)"
    )
    facts = comp["facts"]
    if facts["config"]:
        leaves, _ = R.config_walk(yaml.safe_load(facts["config"]))
        hits = leaves.get("model", [])
        composed_model = hits[0][1] if len(hits) == 1 else None
        assert composed_model == got.get(R.ENV_MODEL_PATH), (
            f"C03/D43 [{name}]: rendered model {composed_model!r} != env {R.ENV_MODEL_PATH} "
            f"{got.get(R.ENV_MODEL_PATH)!r} — the three-place fence (modelPath/env/rendered model) breaks here"
        )
    block = R.lane_block(name) if name != "radiance" else R.service_block()
    declared = ((block or {}).get("app-template") or {}).get("modelPath")
    assert declared in (None, got.get(R.ENV_MODEL_PATH)), (
        f"C03/D43 [{name}]: block modelPath {declared!r} != env value {got.get(R.ENV_MODEL_PATH)!r} "
        "— ledger and served pack are one fact written twice (the era's dual-edit law, env-anchored)"
    )


@helm_skip
def test_c03_engine_process_env_is_env_only():
    """D58 retirement receipt (owner ruling 2026-12-10, dated; the D46 entry this
    leg proved is retired): NO lane authors RADIANCE_HC_WRITE_READ any more, and
    the name still never reaches the composed radiance.yaml. At 2.7.0 the q435
    lane authored "0" because the fused hyper-connection pair resolved host-only
    and parked the lane at LOAD (RESEARCH ROUND 13); the 2.9.0 boot receipt is the
    band resolving ON DEVICE with no mapped-tier line, so the engine default runs
    and q435's rendered env is FOURTEEN. The channel law stays load-bearing and
    this leg keeps both teeth: the name must not appear in the render (a restored
    "0" without its LANE_ENV_PASSTHROUGH ruling is the unmapped-env red the
    env-authority leg charges beside this one), and the shipped FORM — which has
    no --hc-* arm — must compose no hc leaf, so a leaf here can only mean the
    chart invented a channel the engine does not read."""
    hc = R.ENV_HC_WRITE_READ
    rendered = R.lane_rendered_config(R.Q435_APP_NAME)
    assert rendered["comp"]["env"].get(hc) is None, (
        f"D58: the q435 render still carries {hc} {rendered['comp']['env'].get(hc)!r} — the "
        "2.9.0 boot receipt retires the D46 workaround (the hc band resolves ON DEVICE); a "
        "restored byte is a fresh ruling that must join LANE_ENV_PASSTHROUGH first"
    )
    leaves, _ = R.config_walk(rendered["cfg"])
    hc_keys = sorted(k for k in leaves if "hc" in k.lower())
    assert not hc_keys and hc.lower() not in rendered["raw"].lower(), (
        f"D46/D58: the composed config carries hyper-connection keys {hc_keys} — this name is "
        "process env only (the FORM ships no --hc-* arm), so a leaf here is a channel the "
        "engine never reads"
    )
    for name in sorted(R.COMPOSITION_LANES):
        assert hc not in R.lane_composition(name)["env"], (
            f"D58: {name} renders {hc} — no lane authors an engine process env since the q435 "
            "retirement; an unmapped RADIANCE_* name is the second-channel red the "
            "env-authority leg charges"
        )
    assert set(R.LANE_ENV_PASSTHROUGH) <= set(R.COMPOSITION_LANES), (
        "D46: LANE_ENV_PASSTHROUGH names a lane the composition roster does not carry"
    )


@pytest.mark.parametrize("name", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_tp_env_matches_the_gpu_claim(name):
    """D43 cross-channel law: the lane's RADIANCE_TP must equal its GPU claim
    count — the recipe's tp degree and the cards the pod pins are ONE fact
    about the same hardware; split edits (tp 2 beside claim 1) Pend forever or
    overcommit a card."""
    comp = R.lane_composition(name)
    env = comp["env"]
    assert R.ENV_TP in env, f"C03/D43 [{name}]: no RADIANCE_TP to compare (see the env-authority leg)"
    spec = _rendered_deployment(name)["spec"]["template"]["spec"]
    ctr = next(c for c in spec["containers"] if c.get("name") == R.SERVE_NAME)
    # cf-161 C04: the claim key is per-lane (TP1 lanes ride the W7900 pool) —
    # the tp-pins-one-card law bites the lane's OWN pool key exactly as before.
    claim = (ctr.get("resources") or {}).get("requests", {}).get(R.LANE_POOL_CLAIM[name])
    assert str(env[R.ENV_TP]) == str(claim), (
        f"C03/D43 [{name}]: RADIANCE_TP={env[R.ENV_TP]!r} but the pod claims {claim!r} cards — "
        "tp pins one card per rank; a split here is a Pending forever or two ranks on one card"
    )


# --- the cheap-fake ban and the no-literal-argv render law ------------------------


@helm_skip
def test_c03_carrier_restates_no_lane_data():
    """The ban that makes the runtime proof load-bearing: the serve FORM's
    bytes must not contain ANY ruled DATA pair as a literal (`--flag value` or
    `--flag=value`), over the UNION of the four profiles (a carrier could fake
    one lane by restating another's), nor any lane identity string (model
    paths, served ids). Flag NAMES may live in the FORM; per-lane VALUES may
    not — a restated vector does not move when env moves, which is the exact
    staleness class D43 exists to kill."""
    docs = R.lane_docs("radiance")
    hit = R.serve_script_from_render(docs)
    assert hit is not None, "C03/D43: no serve wrapper to scan — designed-red naming dev round 3"
    script = hit[2]
    banned = [b for b in R.data_pair_bans(R.all_ruled_profiles()) if b in script]
    assert not banned, (
        f"C03/D43: the serve carrier ({hit[0]}/{hit[1]}) restates ruled DATA pairs as literals: "
        f"{banned} — that is a per-lane array re-copied into the chart, composing nothing"
    )
    ids = [lit for lit in R.LANE_IDENTITY_LITERALS if lit in script]
    assert not ids, (
        f"C03/D43: the serve carrier hard-codes lane identities {ids} — paths and served ids "
        "arrive only through env"
    )


@pytest.mark.parametrize("key", sorted(R.COMPOSITION_LANES))
@helm_skip
def test_c03_render_carries_no_literal_argv(key):
    """D43's render-side half: the serve container carries NO args key (the
    profile left the pod spec), its command is an INVOCATION of the mounted
    wrapper (mirroring the init precedent — ConfigMap files mount 0644, so the
    command is `sh` + the mounted path, never a script body and never a bare
    argv list), and the mounted data key is the one the locator found. The
    entrypoint law (§D1.5) survives INSIDE the wrapper: the probe in the AC1
    legs proves the engine is exec'd by bare name through PATH.

    Four-wide since the 2026-11-22 repair pass: D46 accepted the resting blocks
    as C03 output, so this chart law governs every render it produces — and the
    leg's old two-way dispatch was the same narrow-reader class as the tp/claim
    KeyError (a law spanning four releases read by code addressing two)."""
    docs = R.lane_docs(key)
    ctr = R.serve_container(R.deployment(docs))
    assert "args" not in ctr, (
        f"C03/D43 [{key}]: the serve container still renders an args key ({str(ctr.get('args'))[:160]}…) "
        "— D43 rules the argv out of the render into the wrapper + env"
    )
    command = ctr.get("command") or []
    assert command and all(isinstance(t, str) for t in command), (
        f"C03/D43 [{key}]: serve command renders {command!r} — the wrapper invocation must be "
        "a non-empty string list (loud fail at start, never a silent ENTRYPOINT boot)"
    )
    assert not any("\n" in t for t in command), (
        f"C03/D43 [{key}]: the serve command embeds a script body — the command invokes the "
        "mounted wrapper and carries no bytes of the FORM (the D35 init law, serve side)"
    )
    hit = R.serve_script_from_render(docs)
    assert hit is not None, (
        f"C03/D43 [{key}]: no serve-compose wrapper ConfigMap in the render — designed-red "
        "naming dev round 3"
    )
    _cm, key_name, _script = hit
    assert any(key_name in t for t in command), (
        f"C03/D43 [{key}]: serve command {[str(t) for t in command]} never references the wrapper "
        f"key {key_name!r} — the mounted ConfigMap would be decoration"
    )
    mount_paths = [str(m.get("mountPath", "")) for m in ctr.get("volumeMounts") or []]
    assert any(any(seg and seg in str(t) for seg in mount_paths) for t in command), (
        f"C03/D43 [{key}]: the serve command names no path under a volumeMount "
        f"({mount_paths}) — the wrapper must run from its mount, not a baked copy"
    )


# --- AC1 inheritance: the invariance proof against the immutable fixtures ---------


@pytest.mark.parametrize("key,release", sorted(MOVING_LANES.items()))
@helm_skip
def test_c03_render_holds_the_pinned_invariants(key, release):
    """D43 replaces the four-path diff BUDGET with the same duty in a narrower,
    argv-free shape: every property the budget kept byte-equal OUTSIDE its four
    paths — image@digest, probes, securityContext, the claim pair, memory, cpu,
    replicas, restartPolicy, grace — must equal the fixture EXACTLY (pool name
    folded). The D43 wave may move only env, command, args, volumes/mounts and
    the checksum annotation; anything else moving here is drift, and the
    planted-drift leg below proves this leg bites."""
    fix = _fixture(key)
    got = json.loads(_fold(json.dumps(_rendered_deployment(key), sort_keys=True)))
    want = fix["deployment"]
    wspec = want["spec"]["template"]["spec"]
    gspec = got["spec"]["template"]["spec"]
    wctr = next(c for c in wspec["containers"] if c.get("name") == R.SERVE_NAME)
    gctr = next(c for c in gspec["containers"] if c.get("name") == R.SERVE_NAME)
    # [cf-161 re-anchor, dated]: `image` left this list on purpose — the D43-era
    # "wave owns env/command/args/mounts and NOTHING else" law predates a pin-
    # trio ticket: C02 MOVES the image (2.4.1 + digests, R7) and that move is
    # owned by the pin-ledger legs (test_renovate_ledger, test_contract) which
    # pin the EXACT new digests, not by these pre-move fixtures. Everything
    # else the budget governed still holds byte-equal.
    for field in ("imagePullPolicy", "securityContext",
                  "livenessProbe", "readinessProbe", "startupProbe"):
        assert wctr.get(field) == gctr.get(field), (
            f"C03 invariance [{release}]: serve container {field} moved off the fixture — "
            f"want {wctr.get(field)!r}, got {gctr.get(field)!r}; the wave owns env/command/"
            "args/mounts and the pin trio, NOTHING else"
        )
    # [2026-12-03 D27, dated — RULED-MOVE conversion, coverage preserved]: the
    # owner band ruling (DECISIONS D27) makes the Guaranteed memory a RULED lane
    # input — the fixture keeps its 24Gi-era byte (the pre-move fixture is never
    # edited or re-pointed, capture law), so fixture-equality retires for the
    # memory KEY alone. What replaces it is NOT absence: the render's memory must
    # equal the lane's RULED band from the single-source Q9_PAIR_TABLE, and every
    # OTHER resources-map byte (the claim pair, cpu) stays byte-equal to the
    # fixture exactly as before. fn's ruled band equals its fixture byte, so for
    # fn this is the identical law; for q27 it is the dated move, pinned here and
    # at its authored-scalar home (test_d10) — never silently free.]
    # [2026-12-07 cf-161 D39-B, dated: the q27 row is now a SPLIT pair — each
    # rendered side is checked against its OWN table column, the uniform rows
    # (fn here) pass through unchanged.]
    ruled_pair = R.Q9_PAIR_TABLE[key]
    for m in ("requests", "limits"):
        want_mem = ruled_pair[0] if m == "requests" else ruled_pair[1]
        wres = dict((wctr.get("resources", {}) or {}).get(m) or {})
        gres = dict((gctr.get("resources", {}) or {}).get(m) or {})
        assert gres.get("memory") == want_mem, (
            f"C03 invariance [{release}]: render memory {gres.get('memory')!r}, want the ruled "
            f"band {want_mem!r} (Q9_PAIR_TABLE; [2026-12-03 D27] moved q27 24Gi -> 40Gi by owner "
            "ruling; [2026-12-07 D39-B] split the pair to 20Gi requests / 40Gi limits — the "
            "fixture byte is era, the table is law)"
        )
        wres.pop("memory", None)
        gres.pop("memory", None)
        assert wres == gres, (
            f"C03 invariance [{release}]: resources.{m} moved off the fixture — the claim pair and "
            f"cpu are transcribed facts (fixture {wres!r}, render {gres!r})"
        )
    # [2026-12-03 D29, dated — RULED-MOVE conversion, coverage preserved]:
    # the owner replicas ruling (DECISIONS D29: fn default 1 -> 0, i4r 0 -> 1,
    # the D28 route flip's default-shape half) makes the authored default a
    # RULED lane input — the fixture keeps its pre-move byte (capture law; the
    # fn fixture is the 1-era), so fixture-equality retires for the replicas
    # KEY alone, exactly as the D27 memory conversion above. What replaces it
    # is NOT absence: the render's spec.replicas must equal the lane's ruled
    # default from the single-source D29_DEFAULT_REPLICAS. q27's ruled value
    # equals its fixture byte, so for q27 this is the identical law; for fn it
    # is the dated move, pinned here and at its authored-scalar homes
    # (test_resting_lanes' boot/rest legs ride the same table) — a planted
    # replicas value that matches neither era still reddens, and the drift-
    # plant leg below proves the other arms bite.]
    ruled_replicas = R.D29_DEFAULT_REPLICAS[key]
    assert got["spec"].get("replicas") == ruled_replicas, (
        f"C03 invariance [{release}]: spec.replicas is {got['spec'].get('replicas')!r}, want the "
        f"ruled default {ruled_replicas!r} (D29_DEFAULT_REPLICAS — [2026-12-03 D29]: fn rests, "
        "i4r boots; rest states stay owned facts (D54(1)), the ruling just moved WHICH one"
    )
    assert wspec.get("terminationGracePeriodSeconds") == gspec.get("terminationGracePeriodSeconds"), (
        f"C03 invariance [{release}]: terminationGracePeriodSeconds moved — the 180 s drain "
        "envelope is not a wave variable"
    )
    assert wspec.get("restartPolicy") == gspec.get("restartPolicy"), (
        f"C03 invariance [{release}]: restartPolicy moved off {gspec.get('restartPolicy')!r} — "
        "Recreate is the pod-swap law"
    )
    for winit, ginit in zip(wspec.get("initContainers") or [], gspec.get("initContainers") or []):
        for field in ("image", "securityContext"):
            assert winit.get(field) == ginit.get(field), (
                f"C03 invariance [{release}]: init container {field} moved — the fetch FORM's "
                "carrier may change its command/volumeMounts, its identity may not"
            )


@pytest.mark.parametrize("key,release", sorted(MOVING_LANES.items()))
@helm_skip
def test_c03_invariance_catches_planted_drift(key, release):
    """Teeth of the invariance leg (the vacuity class this ticket has caught
    three times — the philosophy D43 inherits intact): plant an image swap,
    both halves of the claim pair, and a probe deletion into a deepcopy of the
    live render; each must redden its own arm of the comparison. Green always;
    this is the proof the gate is live, not itself the gate."""
    fix = _fixture(key)["deployment"]
    planted = copy.deepcopy(_rendered_deployment(key))  # deepcopy: lru_cached renders are SHARED
    spec = planted["spec"]["template"]["spec"]
    ctr = next(c for c in spec["containers"] if c.get("name") == R.SERVE_NAME)
    # [cf-161]: the planted-image arm retired with the image's removal from the
    # invariance list (C02 legitimately moves the pin — see the re-anchor note
    # there); the claim and probe arms still prove the comparison bites.
    for m in ("requests", "limits"):
        claims = ctr.setdefault("resources", {}).setdefault(m, {})
        # cf-161 C04: plant on the lane's OWN pool key (per-lane authority) —
        # the teeth bite the planted drift exactly as they bit the r9700-only key.
        assert R.LANE_POOL_CLAIM[key] in claims, f"{release}: no live claim in {m} to plant on"
        claims[R.LANE_POOL_CLAIM[key]] = "7"
    if "livenessProbe" in ctr:
        del ctr["livenessProbe"]
    gspec = planted["spec"]["template"]["spec"]
    wspec = fix["spec"]["template"]["spec"]
    gctr = next(c for c in gspec["containers"] if c.get("name") == R.SERVE_NAME)
    wctr = next(c for c in wspec["containers"] if c.get("name") == R.SERVE_NAME)
    for m in ("requests", "limits"):
        assert wctr["resources"][m] != gctr["resources"][m], f"teeth: planted claim in {m} NOT flagged"
    if "livenessProbe" in wctr:
        assert wctr.get("livenessProbe") != gctr.get("livenessProbe"), "teeth: deleted probe NOT flagged"


# --- AC1/AC2 mechanism: the chart owns the script FORMs ----------------------------


def test_c03_chart_ships_the_fetch_form():
    """C03 (D35(3)): the generic fetch-script FORM is chart-owned bytes — it
    lives in the chart's values stanza or templates (the configMap carrier),
    carrying the C11/D27 portable-equality shape and NO lane literals (the
    literals bar is the sibling leg). Green since round 2; it guards the FETCH
    half of the carrier class while the D43 legs guard the serve half."""
    text = R.chart_carrier_text()
    for toks, what in (
        (R.EQ_GATE_TOKENS, "the portable compute line (actual=$(sha256sum … | cut -f1))"),
        (R.MISMATCH_ECHO_TOKENS, "the MISMATCH echo naming expected= and actual="),
    ):
        missing = [t for t in toks if t not in text]
        assert not missing, (
            f"C03/D35: the chart-owned files never carry {what} — missing {missing}. The shell must ship "
            "the ONE generic script FORM (designed-red naming C03 round 2: today the FORM lives in the "
            "lane blocks' command literals, which D35 rules out)"
        )
    assert 'touch "$MARKER"' in text, (
        "C03/D35: the chart-owned script FORM lacks the success-marker touch — the marker law "
        "(vllm/fn idiom, C06 receipts) rides the FORM, not the scalars"
    )


def test_c03_chart_ships_the_serve_form():
    """C03/D43 serve-side twin of the fetch-FORM leg, re-stamped by cf-161 R2:
    the serve FORM is chart-owned bytes that RENDER the config — carrying the
    KEY names (port/host fixed; max-num-seqs env-defaulted with the shipped 8;
    kv-cache-dtype REQUIRED-input consumed unconditionally after the owner
    2026-11-30 change — the names stay FORM bytes, only their values move per
    lane), the loud :? guards on every required env (kv among them, beside the
    model guards), and the exec of the engine by BARE name with --config
    (§D1.5 ENTRYPOINT law survives the transport move: the FORM adds a config,
    it does not re-path the engine). `exec radiance "$@"` is the retired
    shape: present means the rad-yaml move has not landed. Designed-red naming
    C02 until then."""
    text = R.chart_carrier_text()
    hit = [ln for ln in text.splitlines() if "radiance --config" in ln]
    assert hit, (
        "C02/cf-161: no chart-owned byte execs `radiance --config` — the rad-yaml serve FORM has "
        "not landed (the lanes still ride the argv shape); designed-red naming C02"
    )
    for toks, what in (
        (("port:", "host:", "max-num-seqs:", "kv-cache-dtype:"),
         "the FORM-owned config key names (two fixed, one env-defaulted, one required-input)"),
        (("radiance",), "the bare-name engine exec"),
    ):
        missing = [t for t in toks if t not in text]
        assert not missing, f"C02/D43: the chart-owned serve FORM never carries {what} — missing {missing}"
    guards = [ln for ln in text.splitlines() if "RADIANCE_MODEL_PATH" in ln]
    assert guards and any(re.search(r":\?|:?\"?[Mm]issing|is required|-e |set -eu", ln) for ln in guards), (
        "C03/D43: the serve FORM carries no loud guard on the required env — a missing "
        "RADIANCE_MODEL_PATH must kill the boot before exec, never fall back"
    )
    kv_guard = [ln for ln in text.splitlines() if "RADIANCE_KV_CACHE_DTYPE:?" in ln]
    assert kv_guard, (
        "cf-161 C02(c)/AC5: no `RADIANCE_KV_CACHE_DTYPE:?` guard line in the chart bytes — the kv "
        "input is not required yet (the shipped `:-fp8` byte must be DELETED and replaced by the "
        "guard beside the model guards)"
    )
    assert 'exec radiance "$@"' not in text, (
        "C02 AC4: `exec radiance \"$@\"` survives in chart bytes — the 2.x engine refuses the "
        "pre-2.0 CLI (RESEARCH §2); the boot this FORM composes is a refusal"
    )


def test_c03_chart_ships_no_lane_data():
    """C03 AC2 (OQ-D + D35 + D43): the chart keeps image/pin/probes/security/
    PVC/service MECHANISM and the generic script FORMs, and carries no lane
    DATA anywhere in chart-owned bytes — no serve array, no GPU claim, no
    per-pack sha/URL/byte literals, no modelPath default, and (D43) no ruled
    DATA pair or lane identity inside the serve FORM. The D43 re-anchor: the
    old `--model` token ban retired with the argv — flag NAMES are FORM
    bytes; the DATA pair ban above (same needle the carrier leg uses) is what
    bars the profile now."""
    text = R.chart_carrier_text()
    data = R.chart_values()
    at = data.get("app-template") or {}
    assert "serveArgs" not in at, (
        "C03 AC2: chart-owned bytes still carry a lane serve array (serveArgs) — the lane args "
        "belong in the release block's env (OQ-D mechanism-only shell, D43 channel); designed-red naming C03"
    )
    banned = [b for b in R.data_pair_bans(R.all_ruled_profiles()) if b in text]
    assert not banned, (
        f"C03 AC2/D43: chart-owned bytes restate ruled DATA pairs as literals: {banned} — a baked "
        "pair is lane data smuggled into the mechanism and the first thing the sandbox probe contradicts"
    )
    ids = [lit for lit in R.LANE_IDENTITY_LITERALS if lit in text]
    assert not ids, (
        f"C03 AC2/D43: chart-owned bytes hard-code lane identities {ids} — five releases of one "
        "shell inherit them, which is the exact failure the roster cannot work around"
    )
    refused_packs = [lit for lit in R.REFUSED_PACK_LITERALS if lit in text]
    assert not refused_packs, (
        f"cf-161 C02 (RESEARCH §5): chart-owned bytes still name a startup-REFUSED 1.x pack "
        f"{refused_packs} — the rad-yaml wave retires those names from every surface (a refused "
        "pack in the MECHANISM would survive a roster swap and boot-kill the next release)"
    )
    live_claims = [
        ln for ln in text.splitlines()
        if re.match(r"^\s*" + "(" + re.escape(R.GPU_CLAIM) + "|" + re.escape(R.W7900_CLAIM) + ")"
        + r":\s*[\"']?[0-9]", ln) and not ln.lstrip().startswith("#")
    ]
    assert not live_claims, (
        f"C03 AC2: the chart still ships a live GPU claim line {live_claims} — every release of a generic shell "
        "would claim the fn lane's card count (the per-block claim pair is the carrier). cf-161 C04: "
        "the scan covers BOTH live pools — a shell claim on either pool is the same coupling."
    )
    for literal, what in (
        (R.PACK_LFS_SHA, "the fn pack LFS sha"),
        (R.Q27_PACK_LFS_SHA, "the q27 pack LFS sha"),
        (str(R.PACK_BYTES), "the fn pack byte count"),
        (str(R.Q27_PACK_BYTES), "the q27 pack byte count"),
        (R.PACK_URL, "the fn pack URL"),
        (R.Q27_PACK_URL, "the q27 pack URL"),
    ):
        assert literal not in text, (
            f"C03 AC2/D35: chart-owned bytes hard-code {what} ({literal}) — a per-pack literal in a generic "
            "shell (values OR a script-FORM template) is a law the second release cannot obey; the FORM "
            "takes it as a per-release scalar"
        )


def test_c03_source_dir_trap_stays_dead():
    """C03 (gotcha 11): the inert `radianceFetch.sourceDir` lever — a key a reader retargets and the
    script never reads — must not exist in the shell, its templates, or a lane block. BAR, not a red: the
    key is ALREADY absent at this ticket's base (the plan's gotcha names a site the cf-144 wave removed),
    and the leg exists so C03's parameterization cannot reintroduce it alongside the real scalars."""
    for path in (R.CHART_DIR / "values.yaml", R.SERVICE_VALUES, *sorted((R.CHART_DIR / "templates").glob("*"))):
        assert not re.search(r"(?m)^\s*sourceDir\s*:", path.read_text()), (
            f"C03: {path} declares sourceDir — an inert lever is worse after C03 than before it, because "
            "the lane blocks now carry the REAL pack scalars and a reader cannot tell which one the init "
            "script obeys"
        )


# --- the block side: scalars as DATA, never a script fork -------------------------


def _assert_block_shape(key: str, lane_literals: tuple, sib_literals: tuple):
    """Shared shape of the two scalar-block legs: no whole-command replacement,
    this lane's scalars authored as data inside the block, the sibling's pack
    identity nowhere in the block, and (D43) no serve-args array on the serve
    container either — the serve specifics ride env. Each lane runs against ITS
    OWN constants — the sets are never cross-validated (D35's drift law)."""
    block = R.lane_block(key) if key != "radiance" else R.service_block()
    assert isinstance(block, dict), f"C03: no {key}: block to inspect — designed-red naming C03"
    controllers = (block.get("app-template") or {}).get("controllers") or {}
    fetch = ((controllers.get("radiance") or {}).get("initContainers") or {}).get(R.INIT_NAME) or {}
    assert "command" not in fetch, (
        f"C03: the {key} block still replaces the whole fetch script (initContainers.{R.INIT_NAME}.command) "
        "— designed-red naming C03 round 2: D35 rules the CHART owns the script FORM (configMap carrier); "
        "the lane passes its pack scalars as data only"
    )
    serve = ((controllers.get("radiance") or {}).get("containers") or {}).get(R.SERVE_NAME) or {}
    assert "args" not in serve, (
        f"C03/D43: the {key} block still authors a serve args array — the argv moved into the "
        "chart-owned compose wrapper; the block's channel for profile values is env "
        "(designed-red naming dev round 3)"
    )
    blob = str(block)
    sha, pack_path, url = lane_literals
    assert sha in blob, f"C03: the {key} block no longer authors its LFS sha ({sha[:12]}…) — the scalars replace the script, not the facts"
    assert pack_path in blob, f"C03: the {key} block no longer authors its pack path ({pack_path})"
    assert url in blob, f"C03: the {key} block no longer authors its pack URL ({url})"
    assert re.search(r"\.staged-(\$LFS_SHA|" + re.escape(sha) + ")", blob), (
        f"C03: the {key} block authors no .staged-<lfs-sha> marker (interpolated or expanded) — "
        "the vllm/fn marker law carries onto the scalar shape"
    )
    for lit in sib_literals:
        assert lit not in blob, (
            f"C03 drift guard: the {key} block carries the SIBLING lane's pack identity ({lit}) — "
            "scalar sets are per-lane facts; a copy-paste here is how a lane re-points at the other's pack"
        )


@pytest.mark.skipif(not _ok, reason="render env")
def test_c03_q27_drops_the_whole_script_for_scalars():
    """C03 (task 3, made SATISFIABLE by D35): the q27 block stops replacing the
    init container's whole `command` and carries its four pack scalars as DATA,
    so the chart's generic FORM composes the script. The maintenance law this
    leg always named — a per-lane fork of the fetch script is the one thing the
    D27 BusyBox-grammar legs cannot protect (gotcha 11) — is now enforced by
    shape: the FORM ships once, chart-side (see the two chart-FORM legs). The
    composed-script arms live in the q27 lane suite (grammar + substituted
    scalars read the rendered configMap)."""
    _assert_block_shape(R.Q27_APP_NAME, R.lane_pack_literals(R.Q27_APP_NAME),
                        R.lane_pack_literals("radiance"))


@pytest.mark.skipif(not _ok, reason="render env")
def test_c03_fn_block_drops_the_whole_script_for_scalars():
    """C03/D35 twin leg: the fn block follows the same law — D35's carrier rules
    BOTH live lanes, and asserting only q27 would let the fn lane keep the
    interim script fork (the class the whole chunk closes)."""
    _assert_block_shape("radiance", R.lane_pack_literals("radiance"),
                        R.lane_pack_literals(R.Q27_APP_NAME))


@pytest.mark.parametrize("key", sorted(MOVING_LANES))
@helm_skip
def test_c03_pack_identity_is_lane_local(key):
    """C03/D35 cross-lane drift guard, asserted INDEPENDENTLY per live lane:
    the release render carries THIS lane's pack identity (sha, pack path, URL)
    and NONE of the sibling's — wherever dev places the scalars (substituted
    into the configMap FORM, or the interim block script). A chart-side script
    edit that re-points one lane at the other's pack reddens this leg, because
    the render, not the authoring file, is what the pod runs."""
    own = R.lane_pack_literals(key)
    sib = R.lane_pack_literals(R.Q27_APP_NAME if key != R.Q27_APP_NAME else "radiance")
    _docs, raw = (R.render_q27() if key == R.Q27_APP_NAME
                  else R.render(release=MOVING_LANES[key], service=True))
    for lit, what in zip(own, ("lfs sha", "pack path", "pack URL")):
        assert lit in raw, (
            f"C03 drift guard [{key}]: the {key} render no longer carries its own {what} ({lit}) — "
            "the composed init would verify nothing (or the wrong pack)"
        )
    for lit in sib:
        assert lit not in raw, (
            f"C03 drift guard [{key}]: the {key} render carries the SIBLING lane's pack identity ({lit}) — "
            "one lane is pointing at the other's pack (exactly the re-pointing D35's independent "
            "scalar sets guard)"
        )


# --- AC2: the chart is mechanism only ------------------------------------------


@helm_skip
def test_c03_chart_bare_render_is_mechanism_only():
    """C03 AC2 (the render-side pair of the values-level bar) + the D35/D43
    extensions: `helm template` on the bare chart must still be valid and must
    schedule nothing and serve nothing — zero GPU claim lines, zero lane DATA
    pairs, no OVERRIDE sentinel — and the configMaps (mechanism form, if the
    bare render carries them) must hold ZERO lane pack identity AND zero ruled
    DATA pairs: the FORMs are generic data with per-release scalars/env, never
    a baked lane pack or a baked vector. The D43 re-anchor retired the old
    `--model` token needle — flag names are FORM bytes now; the DATA-pair scan
    is what bars the profile here."""
    docs, raw = R.render(service=False)
    assert docs, "C03: the bare chart renders nothing"
    assert R.GPU_CLAIM not in raw, (
        f"C03 AC2: the bare chart render still claims {R.GPU_CLAIM} — the claim is lane data and belongs in "
        "the release block; designed-red naming C03"
    )
    for literal, what in ((R.PACK_LFS_SHA, "fn LFS sha"), (R.Q27_PACK_LFS_SHA, "q27 LFS sha"),
                          (R.PACK_URL, "fn pack URL"), (R.Q27_PACK_URL, "q27 pack URL"),
                          (str(R.PACK_BYTES), "fn pack bytes"), (str(R.Q27_PACK_BYTES), "q27 pack bytes"),
                          (R.MODEL_PATH, "fn model path"), (R.Q27_MODEL_PATH, "q27 model path")):
        assert literal not in raw, f"C03 AC2: the bare render embeds {literal} ({what}) — a per-lane fact"
    for cm in R.configmap_docs(docs):
        blob = json.dumps(cm.get("data") or {})
        for lit in (*R.lane_pack_literals("radiance"), *R.lane_pack_literals(R.Q27_APP_NAME)):
            assert lit not in blob, (
                f"C03 AC2/D35: the BARE-render configMap {cm['metadata']['name']} embeds a lane pack "
                f"literal ({lit}) — chart-bare means mechanism form only, no per-release data"
            )
        baked = [b for b in R.data_pair_bans(R.all_ruled_profiles()) if b in blob]
        assert not baked, (
            f"C03 AC2/D43: the bare-render configMap {cm['metadata']['name']} bakes DATA pairs {baked} "
            "— the compose FORM takes values through env; a bare render cannot know any lane's numbers"
        )
    assert "OVERRIDE_VIA_CUSTOM_VALUES" not in raw, "C03 AC3: an OVERRIDE sentinel entered the render (D8 keyless law)"


# --- AC1/AC2 carrier: NOTES.txt says shell law ---------------------------------


def test_c03_notes_state_the_five_lane_shell():
    """C03 (task 2), widened to five lanes by 2026-11-feat-radiance-fp8v4-lane
    C02 and RE-FROZEN by cf-161 C03 to the rebased id: NOTES.txt becomes shell
    law — it enumerates the lanes, states the
    claim math per lane (any TP2 holds both cards; at most one TP2 up; at the
    transcribed memory the two TP1 lanes cannot co-boot), and repeats the
    502-idle law. The fn-only text is what a q27 or resting-lane operator reads
    today, and it is wrong for them. The fp8_v4 lane is a third TP2 — the at-
    most-one-TP2-UP and RAM co-boot laws are unchanged by it, so the only
    widening this leg needs is the name (C02 lands the NOTES.txt byte)."""
    notes = (R.CHART_DIR / "templates" / "NOTES.txt").read_text()
    flat = " ".join(notes.split())
    for lane_name in ("radiance", R.Q27_APP_NAME, R.FLASH_TP1_APP_NAME, R.Q27_TP2_APP_NAME,
                      R.Q27_I4R_APP_NAME):
        assert lane_name in flat, (
            f"C03: NOTES.txt never names the {lane_name} lane — the chart is one shell with five releases and "
            "the notes still read as the fn lane's private page; designed-red naming C02/C03 (the NOTES byte)"
        )
    # cf-161 C03 AC3 half: the notes byte must also DROP the retired id (the
    # assembled-token law keeps this leg's own needle honest — a NOTES.txt that
    # still names the retired lane is U-6 residue the re-freeze exists to kill).
    retired = "fp8" + "v4"
    assert retired not in notes, (
        "cf-161 C03 AC3: NOTES.txt still names the retired fifth lane (fp8" + "v4-era byte) — "
        "the U-6 id must not survive on any live surface; designed-red naming C03"
    )
    assert re.search(r"(?i)tp ?2[^.]{0,80}(both cards|both devices|claim ?2)", flat), (
        "C03: NOTES.txt never states that any TP2 lane holds BOTH cards — the claim math is the operator's only "
        "warning before a scale-up PENDINGs"
    )
    assert re.search(r"(?i)(at most one|only one)[^.]{0,60}tp ?2", flat), (
        "C03: the at-most-one-TP2-UP law is missing (2+2 > 2 cards)"
    )
    assert "125.08" in flat and re.search(r"(?i)110[^.]{0,40}24", flat), (
        "C03: the two-TP1 co-boot arithmetic (110 + 24 + ~5.3 > 125.08) is not stated — the pool fits them, "
        "the node's RAM does not, and only the second fact stops an operator. [ERA NOTE cf-160 C02: on the "
        "gpu node this verdict FLIPS (134 <= 137.5 — YES) per the batched Q9 table; this chart-side byte is "
        "the fp8v4 ticket's own territory (its NOTES edit re-derives it), so the LIVE co-boot law is "
        "pinned by the lane-subtree + roster-note + radiance-relocation legs, not here.]"
    )
    assert "502" in flat, "C03: the 502-while-idle law is absent from the shell notes"
