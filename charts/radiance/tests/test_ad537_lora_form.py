# AD-537 C01: runtime PEFT adapter serve arms + adapter directory staging.
#
# Grades the fleet FORM's new conditional arms on the fixture idiom of
# test_ad437_c27_form.py: a `lora:` NAME=PATH map (plus RADIANCE_MAX_LORAS /
# RADIANCE_MAX_LORA_RANK) renders the engine's runtime-adapter keys exactly
# once per armed entry and NOTHING for un-armed entries; the boot gate refuses
# an armed entry that omits the slot rank (a text slot defaults to 16 and the
# engine REFUSES — never truncates — an over-rank adapter, RESEARCH Ask A
# correction); the fetch FORM's `adapter:` sub-map stages a named-file PEFT
# directory with the C05 build FORM's sha256 discipline and no convert step.
# Key spellings are the [first-party-doc]+[mirror] reads (RESEARCH A2/A3);
# live `radiance --config … --check` proof is the C05 cluster leg — this
# suite authors, it does not claim the boot.

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import pytest
import yaml

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

ADAPTER_DIR = "/models/radiance/adapters/fixture-spellbreak"
ADAPTER_MARKER = "/models/radiance/.staged-adapter-fixture"
CONFIG_SHA = "e" * 64
WEIGHTS_SHA = "c7c992c663a549979f5536e07e2dd0dadf098685a2f88ee8d6831143eabbd5eb"


def _entry(**over):
    base = {
        "RADIANCE_MODEL_PATH": "/models/radiance/fixture-a.rad",
        "RADIANCE_SERVED_ID": "fixture-a",
        "RADIANCE_TP": "1",
        "RADIANCE_MAX_MODEL_LEN": "4096",
        "RADIANCE_KV_CACHE_DTYPE": "bf16",
        "RADIANCE_MAX_NUM_SEQS": "8",
        "fetch": {
            "lfsSha": "a" * 64,
            "url": "https://example.invalid/fixture-a.rad",
            "marker": "/models/radiance/.staged-$LFS_SHA",
        },
    }
    base.update(over)
    return base


def _adapter(**over):
    base = {
        "dir": ADAPTER_DIR,
        "marker": ADAPTER_MARKER,
        "files": [
            {"rfilename": "adapter_config.json",
             "url": "https://example.invalid/adapter_config.json",
             "sha256": CONFIG_SHA, "size": "1114"},
            {"rfilename": "adapter_model.safetensors",
             "url": "https://example.invalid/adapter_model.safetensors",
             "sha256": WEIGHTS_SHA, "size": "90470232"},
        ],
    }
    base.update(over)
    return base


def _lora_entry(**over):
    return _entry(lora={"spellbreak": ADAPTER_DIR},
                  RADIANCE_MAX_LORAS="1", RADIANCE_MAX_LORA_RANK="32", **over)


def _docs(entries):
    rc, stdout, stderr = R.render_models_overlay(entries)
    assert rc == 0, f"fleet fixture render failed (rc={rc}):\n{stderr}"
    return [d for d in yaml.safe_load_all(stdout) if d]


def _composed_config(docs):
    hit = R.serve_script_from_render(docs)
    assert hit is not None, "no serve FORM in the fleet fixture render"
    facts = R.compose_serve_argv(hit[2], {})
    assert facts["rc"] == 0 and facts["config"], (
        f"fleet serve FORM did not compose (rc={facts['rc']}, stderr={facts['stderr'][:200]!r})")
    return yaml.safe_load(facts["config"]), hit[2]


def _fetch_script(docs):
    hit = R.init_script_from_render(docs)
    assert hit is not None, "no fetch FORM in the fleet fixture render"
    return hit[2]


def _carrier_scripts(docs):
    """(serve.sh, fetch.sh) read straight from the carrier ConfigMap data —
    the c04 idiom, needed because init_script_from_render identifies the
    fetch FORM by its $PACK byte and a build-only fleet renders none."""
    for d in docs:
        if d.get("kind") == "ConfigMap":
            data = d.get("data") or {}
            if "serve.sh" in data and "fetch.sh" in data:
                return data["serve.sh"], data["fetch.sh"]
    raise AssertionError("no radiance-fetch script carrier in the render")


def _sh_n(script):
    rc = subprocess.run(["sh", "-n"], input=script, capture_output=True, text=True)
    return rc.returncode, rc.stderr


def _render_block(name):
    """Render one service-values lane block by name (the AD-519 C04 idiom —
    the glimmer lanes are not in COMPOSITION_LANES)."""
    block = R.lane_block(name)
    assert isinstance(block, dict), f"no {name}: subtree in service values"
    with tempfile.TemporaryDirectory(prefix=f"radiance-{name}-") as tmp:
        vals = Path(tmp) / "vals.yaml"
        vals.write_text(yaml.safe_dump(block))
        out = subprocess.run(
            ["helm", "template", f"gpu-{name}", str(R.CHART_DIR), "-f", str(vals),
             "--set", "domain=spencerslab.com", "--set", "clusterName=gpu"],
            capture_output=True, text=True, timeout=300,
        )
    assert out.returncode == 0, f"{name} render failed:\n{out.stderr}"
    return [d for d in yaml.safe_load_all(out.stdout) if d]


@helm_skip
def test_lora_entry_renders_the_engine_arms_exactly_once():
    """AC2: an armed entry renders lora:/max-loras/max-lora-rank once each
    with the authored values; an un-armed sibling renders none of them and
    its entry stays EXACTLY the C27-pinned base shape (the regression guard —
    nothing the adapter arms emit leaks onto entries without one)."""
    entries = [
        _lora_entry(RADIANCE_TP="2", RADIANCE_MAX_MODEL_LEN="1048576",
                    RADIANCE_KV_CACHE_DTYPE="i4r", RADIANCE_MAX_NUM_SEQS="16"),
        _entry(RADIANCE_SERVED_ID="fixture-b",
               RADIANCE_MODEL_PATH="/models/radiance/fixture-b.rad"),
    ]
    cfg, script = _composed_config(_docs(entries))
    assert cfg["models"]["fixture-a"] == {
        "model": "/models/radiance/fixture-a.rad", "tp": 2, "max-model-len": 1048576,
        "max-num-seqs": 16, "kv-cache-dtype": "i4r",
        "lora": {"spellbreak": ADAPTER_DIR}, "max-loras": 1, "max-lora-rank": 32}, (
        f"armed entry drifted: {cfg['models']['fixture-a']}")
    assert cfg["models"]["fixture-b"] == {
        "model": "/models/radiance/fixture-b.rad", "tp": 1, "max-model-len": 4096,
        "max-num-seqs": 8, "kv-cache-dtype": "bf16"}, (
        f"un-armed entry gained keys: {cfg['models']['fixture-b']}")
    for fmt, what in (
        ("printf '    lora:\\n'", "the lora: key line"),
        ("printf '    max-loras: %s\\n'", "the max-loras key line"),
        ("printf '    max-lora-rank: %s\\n'", "the max-lora-rank key line"),
    ):
        assert script.count(fmt) == 1, (
            f"{what} expanded {script.count(fmt)} times, want exactly once")
    assert script.count(
        f'printf \'      %s: "%s"\\n\' "spellbreak" "{ADAPTER_DIR}"') == 1, (
        "the NAME=PATH pair must appear exactly once for the armed entry")
    # The WHY comment may name the generator-only knob; the key never rides.
    assert "lora-dir:" not in script, "generator-only lora-dir key leaked into the serve FORM"


@helm_skip
def test_lora_armed_without_slot_rank_fails_the_render():
    """Task gate: a non-empty lora: without RADIANCE_MAX_LORA_RANK must fail
    the render, not ship a pod the engine refuses at boot (RESEARCH: text
    over-rank refuses with RAD_E_FULL; the default text slot is 16)."""
    rc, _out, stderr = R.render_models_overlay(
        [_entry(lora={"spellbreak": ADAPTER_DIR})])
    assert rc != 0, "render succeeded with lora: armed and no slot rank — the boot gate is dead"
    assert "RADIANCE_MAX_LORA_RANK" in stderr, (
        f"refusal does not name the missing knob: {stderr[:400]!r}")


@pytest.mark.parametrize("name,path,needle", [
    ("sp:ellbreak", ADAPTER_DIR, "name rules"),
    ("sp ellbreak", ADAPTER_DIR, "name rules"),
    ("spellbreak", "relative/dir", "absolute"),
])
@helm_skip
def test_lora_name_and_path_violations_fail_the_render(name, path, needle):
    """Task gate: NAME carries letters/digits/_.()+,- and NO colon (colon is
    the base:adapter routing separator, RESEARCH A3); PATH is absolute (the
    serve container reads /models read-only by path)."""
    rc, _out, stderr = R.render_models_overlay(
        [_entry(lora={name: path}, RADIANCE_MAX_LORA_RANK="32")])
    assert rc != 0, f"render accepted lora {name!r} -> {path!r}"
    assert needle in stderr, f"refusal does not name the violation: {stderr[:400]!r}"


@helm_skip
def test_adapter_submap_stages_named_files_marker_gated():
    """AC3: the adapter: sub-map renders one marker-gated stage whose files
    ride the build FORM's discipline — .part resume, curl rc-33 tolerance,
    the sha256 gate BEFORE and AFTER the rename, no convert/rad-info/recipe
    legs — and the marker lands only after every file passed both gates."""
    docs = _docs([_entry(adapter=_adapter())])
    script = _fetch_script(docs)
    assert f'ADAPTER_DIR="{ADAPTER_DIR}"' in script
    assert f'ADAPTER_MARKER="{ADAPTER_MARKER}"' in script
    assert script.count('--output "$PART" "$FILE_URL"') == 2, "one resume download per named file"
    assert script.count('echo "radiance adapter: curl failed rc=$rc for $FILE_NAME"') == 2, (
        "each curl leg must carry the rc-33 tolerance shape")
    assert script.count('mv "$PART" "$ADAPTER_DIR/$FILE_NAME"') == 2, (
        "each verified .part renames into the adapter directory")
    assert script.count("elif command -v busybox >/dev/null 2>&1") == 4, (
        "each hash run keeps the busybox-or-GNU fallback (the fetch init image is Alpine)")
    assert script.count("radiance adapter: sha256 MISMATCH") == 4, (
        "two gates per file — before and after the rename")
    assert script.index('if [ -f "$ADAPTER_MARKER" ] && [ -d "$ADAPTER_DIR" ]') < script.index(
        'curl --fail --location --retry 5 --retry-delay 10 --continue-at - --output "$PART"'), (
        "the marker-skip must precede the download")
    segments = script.split('mv "$PART" "$ADAPTER_DIR/$FILE_NAME"')
    assert len(segments) == 3
    for head in segments[:2]:
        assert "radiance adapter: sha256 MISMATCH" in head, (
            "the pre-rename sha256 gate must precede the rename")
    assert "radiance adapter: sha256 MISMATCH" in segments[2], (
        "the moved file must be re-gated after the rename")
    assert script.index("radiance adapter: sha256 MISMATCH") < script.index(
        'touch "$ADAPTER_MARKER"'), "the marker rides the gates, never precedes them"
    assert script.count('touch "$ADAPTER_MARKER"') == 1
    assert "adapter_config.json" in script and "adapter_model.safetensors" in script
    for banned in ("rad-convert", "rad-info", "$STAGE", "RECIPE", "--lora"):
        assert banned not in script, f"adapter staging grew {banned!r} — files are served as-is"
    rc, err = _sh_n(script)
    assert rc == 0, f"rendered fetch.sh with an adapter stage fails sh -n: {err}"


@pytest.mark.parametrize("drop", ["dir", "marker", "files", "rfilename", "url", "sha256", "size"])
@helm_skip
def test_adapter_missing_scalar_fails_loud(drop):
    """AC3 fail-loud + the named-filename law: a missing required adapter
    scalar (or a file entry missing sha256) refuses the render naming it —
    never a discovered file list, never a guessed digest."""
    adapter = _adapter()
    if drop == "files":
        adapter["files"] = []
    elif drop == "sha256":
        del adapter["files"][0]["sha256"]
    elif drop in adapter:
        del adapter[drop]
    else:
        del adapter["files"][0][drop]
    rc, _out, stderr = R.render_models_overlay([_entry(adapter=adapter)])
    assert rc != 0, f"render succeeded with adapter.{drop} missing"
    needle = (f"adapter.{drop} required" if drop in ("dir", "marker", "files")
              else f"adapter file {drop} required")
    assert needle in stderr, f"refusal does not name adapter.{drop}: {stderr[:400]!r}"


@helm_skip
def test_existing_lanes_and_default_render_carry_no_adapter_bytes():
    """AC1/AC2 absence needles: every existing fleet lane (swift-tp1 fleet,
    glimmer-q4, glimmer-spellbreak) and the chart default render ship NONE of
    the new arm bytes — the conditional arms are inert for every lane that
    authors nothing. [AD-537 C02, dated: the swift-tp2 lane LEFT this census —
    it converted to the fleet FORM and ARMS the adapter on its real entry;
    those bytes are graded by the two lane legs below, never by absence.]
    (Full byte-identity of these renders is the plan's baseline-diff command,
    graded outside the suite; this leg is the in-suite tripwire.)"""
    docs_default, _raw = R.render()
    renders = {"<chart-default>": docs_default,
               R.SWIFT_APP_NAME: R.lane_docs(R.SWIFT_APP_NAME),
               "radiance-glimmer-q4-tp2": _render_block("radiance-glimmer-q4-tp2"),
               "radiance-glimmer-spellbreak-tp2": _render_block(
                   "radiance-glimmer-spellbreak-tp2")}
    needles = ("max-loras", "max-lora-rank", "lora-dir", "ADAPTER_DIR", "ADAPTER_MARKER",
               "radiance adapter", "printf '    lora:")
    for name, docs in renders.items():
        serve, fetch = _carrier_scripts(docs)
        for needle in needles:
            assert needle not in serve, f"{name}: serve FORM carries {needle!r}"
            assert needle not in fetch, f"{name}: fetch FORM carries {needle!r}"


# --- AD-537 C02: the REAL converted lane (radiance-swift-tp2) -----------------
# The fixture legs above grade what the FORM can emit; the two legs below grade
# what the converted lane emits: the entry config-identity gate and the adapter
# staging discipline, both on the shipped services bytes.

LANE_ADAPTER_DIR = "/models/radiance/adapters/spellbreak-s23"
LANE_ADAPTER_MARKER = "/models/radiance/adapters/.staged-spellbreak-c7c992c6"
LANE_CONFIG_SHA = "649c248ccc401b9c97ec633baddc0cf579c5132a560fdb92bef8f838f273ec59"
LANE_REVISION = "18fdff75f84ff1a1a6d236a5d42ba0e83b601dec"
# The V1 weights sha (DECISIONS loud-flag rule: size-identical to v2, only the
# sha distinguishes them). Assembled — a guard that spelled the banned byte
# contiguously would trip the ban it grades (the cf-161 C03 ban-honesty idiom).
V1_WEIGHTS_SHA = "77df" + "590d" + "6711ab41a74e9873f93503670fb6d72d" + "8f00ce017b87b0f842e9ba3b"


@helm_skip
def test_swift_tp2_converted_lane_composes_the_armed_entry():
    """C02 AC1, the config-level identity gate: the real lane renders the fleet
    FORM — exactly one models: entry keyed swift-qwen4-35b-tp2 (the colon child
    is ENGINE behaviour, not a second entry), carrying the env-era fifteen base
    bytes UNCHANGED plus the adapter trio and the fleet-class pin/priority. The
    witness is the EXECUTED shipped serve FORM (the c27 idiom); dict equality
    IS the identity proof at chart level — the live base-answer byte-identity
    stays the C05 cluster leg."""
    cfg = R.lane_rendered_config(R.SWIFT_TP2_APP_NAME)["cfg"]
    assert list(cfg["models"]) == [R.SWIFT_TP2_SERVED_ID], (
        f"converted lane models keys {list(cfg['models'])}, want exactly the base id")
    entry = cfg["models"][R.SWIFT_TP2_SERVED_ID]
    assert entry == {
        "model": R.SWIFT_MODEL_PATH, "tp": 2, "max-model-len": 1048576,
        "max-num-seqs": 16, "kv-cache-dtype": "i4r",
        "pin": True, "priority": 100, "tp-wire": "wht6",
        "prefix-cache-mib": 32768, "prefix-cache-ttl": 0,
        "ngram-placement": "disk", "num-speculative-tokens": 3,
        "temp": 1.0, "top-p": 0.95, "top-k": 20, "min-p": 0.0,
        "lora": {"spellbreak": LANE_ADAPTER_DIR},
        "max-loras": 1, "max-lora-rank": 32}, (
        f"converted entry diverged from the env-era fifteen + the ruled arms: {entry}")
    serve = _carrier_scripts(R.lane_docs(R.SWIFT_TP2_APP_NAME))[0]
    assert serve.count("printf '    lora:\\n'") == 1, "the lora: key line must expand once"
    assert serve.count(
        'printf \'      %s: "%s"\\n\' "spellbreak" "' + LANE_ADAPTER_DIR + '"') == 1, (
        "the NAME=PATH pair must appear exactly once for the armed lane")
    assert "lora-dir:" not in serve, "generator-only lora-dir key reached the lane's serve FORM"


@helm_skip
def test_swift_tp2_adapter_staging_lands_gated_on_the_lane():
    """C02 AC2 on the REAL lane: fetch.sh stages both adapter files at the
    pinned revision, marker-gated with the v2 double-sha gate, flat
    rfilenames, the pack leg unchanged, and no convert/rad-info/recipe bytes.
    The V1 sha appears nowhere in the rendered lane bytes (loud-flag rule)."""
    docs = R.lane_docs(R.SWIFT_TP2_APP_NAME)
    _serve, fetch = _carrier_scripts(docs)
    assert f'ADAPTER_DIR="{LANE_ADAPTER_DIR}"' in fetch
    assert f'ADAPTER_MARKER="{LANE_ADAPTER_MARKER}"' in fetch
    assert fetch.count('mv "$PART" "$ADAPTER_DIR/$FILE_NAME"') == 2, (
        "one gated rename per adapter file")
    assert fetch.count("radiance adapter: sha256 MISMATCH") == 4, (
        "two gates per file — before and after the rename")
    assert LANE_CONFIG_SHA in fetch, "the plan-Q6 dev-fetched config sha256 is missing from the lane"
    assert R.SWIFT_TP2_PACK[3] in fetch, "the pack fetch leg changed bytes — it must not"
    assert fetch.count(f"resolve/{LANE_REVISION}/lora/adapter") == 2, (
        "both adapter URLs must ride the pinned revision")
    assert V1_WEIGHTS_SHA not in fetch, "the V1 adapter sha reached the rendered lane"
    for banned in ("rad-convert", "rad-info", "$STAGE", "RECIPE", "--lora"):
        assert banned not in fetch, f"adapter staging grew {banned!r} — files are served as-is"
    rc, err = _sh_n(fetch)
    assert rc == 0, f"converted lane fetch.sh fails sh -n: {err}"
