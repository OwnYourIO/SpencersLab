# AD-519 C05: BF16-safetensors + Radiance-recipe import as the build FORM.
#
# Grades the safetensors+recipe branch of the chart-owned `build.sh` FORM
# (presence of `build.safetensors` is the discriminator; the C04 GGUF
# branch renders byte-identically), the chart-owned
# `museglimmer-ct-spellbreak.recipe` carrier key, and the spellbreak
# release block's safetensors `build:` sub-map. Render-only: the
# conversion itself is a live receipt on the owner's `replicas: 1` flip,
# never claimed here.

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import pytest
import yaml

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

SPELLBREAK = "radiance-glimmer-spellbreak-tp2"
OUTPUT = "/models/radiance/muse-glimmer-30b-spellbreak-museglimmer-ct.rad"
RECIPE_KEY = "museglimmer-ct-spellbreak.recipe"
BASE_URL = (
    "https://huggingface.co/spellbreak/Muse-Glimmer-1.5-30B-uncensored"
    "/resolve/main/"
)

# HF tree API LFS facts (re-verified at authoring): the 12 shard sizes
# sum to 59,553,432,752 bytes.
SHARDS = [
    {"rfilename": "model-00001-of-00012.safetensors",
     "url": BASE_URL + "model-00001-of-00012.safetensors",
     "sha256": "92cbecd24438599fc8600ded73eb185ed89abc1dc4fb92d8613cbc9ae98bdcb9",
     "size": "2689663104"},
    {"rfilename": "model-00002-of-00012.safetensors",
     "url": BASE_URL + "model-00002-of-00012.safetensors",
     "sha256": "68159240f43a6a1216f862732ad7f1514df381db4821e7d5fd39eaf4663ff130",
     "size": "5157085800"},
    {"rfilename": "model-00003-of-00012.safetensors",
     "url": BASE_URL + "model-00003-of-00012.safetensors",
     "sha256": "48d8f04d84ed7f87086b738ad9f630f21b97b9cbc69c2f16bf73418f747aac24",
     "size": "5275714584"},
    {"rfilename": "model-00004-of-00012.safetensors",
     "url": BASE_URL + "model-00004-of-00012.safetensors",
     "sha256": "750a88168afa9af210f47c7f6e0926ba7417ab6feaabfcd0e255840a1478cdb5",
     "size": "5105266576"},
    {"rfilename": "model-00005-of-00012.safetensors",
     "url": BASE_URL + "model-00005-of-00012.safetensors",
     "sha256": "52ff15f204a4c6b8f60d3c9e02d680078d88ec38193f60198b188131e8e08098",
     "size": "5105266600"},
    {"rfilename": "model-00006-of-00012.safetensors",
     "url": BASE_URL + "model-00006-of-00012.safetensors",
     "sha256": "8be5d1796b0c287badf33b2861cff18102ddb12f174f0021ee981420eb859e0d",
     "size": "5275714656"},
    {"rfilename": "model-00007-of-00012.safetensors",
     "url": BASE_URL + "model-00007-of-00012.safetensors",
     "sha256": "2a6ad8a6161a187cf4ef59a8ca305248c2e9fe31698a26292fb0586cf14e7630",
     "size": "5105266600"},
    {"rfilename": "model-00008-of-00012.safetensors",
     "url": BASE_URL + "model-00008-of-00012.safetensors",
     "sha256": "a24d3095d2802b344daaf4fa60883275c831c1f010fe69d36a7b4b3e6418d189",
     "size": "5105266600"},
    {"rfilename": "model-00009-of-00012.safetensors",
     "url": BASE_URL + "model-00009-of-00012.safetensors",
     "sha256": "6276ef57e4d390dec955d4f2d2a32ab4cc047c13732acb12f67f1b926ea72b3e",
     "size": "5275714656"},
    {"rfilename": "model-00010-of-00012.safetensors",
     "url": BASE_URL + "model-00010-of-00012.safetensors",
     "sha256": "63f878b9591a856734a2b15b640a847ce6a6f019a21cdda5f95e331e2e350bf2",
     "size": "5105266600"},
    {"rfilename": "model-00011-of-00012.safetensors",
     "url": BASE_URL + "model-00011-of-00012.safetensors",
     "sha256": "c071a722342e537b899ef3ba21fb320df54864a70d793345b9716dec8a867285",
     "size": "5105266600"},
    {"rfilename": "model-00012-of-00012.safetensors",
     "url": BASE_URL + "model-00012-of-00012.safetensors",
     "sha256": "68cc6443d86514da71439eb6e6cc2a320f34600d2c903b2e6ef226c67801e9f3",
     "size": "5247940376"},
]

# Fetch-and-hash companions (HTTP 200, computed sha256 at authoring);
# tokenizer.json's hash equals its LFS oid in the tree API.
COMPANIONS = [
    {"rfilename": "model.safetensors.index.json",
     "url": BASE_URL + "model.safetensors.index.json",
     "sha256": "4f2dfe74a36e18dc6ce8f2a45e9c44eb4bd513d689a37c0c17c0385add651780",
     "size": "132636"},
    {"rfilename": "config.json", "url": BASE_URL + "config.json",
     "sha256": "31b40c168a3f00c9ad4c4c480733b3329a11223fdd50b95d286350b3098cb30e",
     "size": "5179"},
    {"rfilename": "generation_config.json",
     "url": BASE_URL + "generation_config.json",
     "sha256": "2d4f50d0d337945659503d0f6398e624cb38b7d43f9efb61272dac9851c6cff9",
     "size": "178"},
    {"rfilename": "processor_config.json",
     "url": BASE_URL + "processor_config.json",
     "sha256": "784f0c92dc2a04ba1656d5b7f76be180d3d53a28eb20be83d1b11f8bee6849f8",
     "size": "1119"},
    {"rfilename": "tokenizer.json", "url": BASE_URL + "tokenizer.json",
     "sha256": "c9dbee66967b58f31a7c27f723c3760da3526ccd0427578e8905b0abb0031c4d",
     "size": "28129897"},
    {"rfilename": "tokenizer_config.json",
     "url": BASE_URL + "tokenizer_config.json",
     "sha256": "69a5398d64dd4b539c8dda2cd66a36397950241d6846acd3e24c75ef3586137f",
     "size": "79967"},
    {"rfilename": "chat_template.jinja",
     "url": BASE_URL + "chat_template.jinja",
     "sha256": "ea996e9c9830d740c1527fbd51a3dd88ef2633bbfce9a6e969b2d617af5f5be3",
     "size": "17034"},
]

GGUF_SHA256 = "5bc019a92110ad1773fd7864ead3852ff8275052b085cd35d4131d8e30482cde"
GGUF_URL = (
    "https://huggingface.co/spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF"
    "/resolve/main/Muse-Glimmer-1.5-30B-uncensored-Q4_K_M.gguf"
)
GGUF_OUTPUT = "/models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad"


def _safetensors_entry(**over):
    base = {
        "RADIANCE_MODEL_PATH": OUTPUT,
        "RADIANCE_SERVED_ID": "muse-glimmer-30b-spellbreak",
        "RADIANCE_TP": "2",
        "RADIANCE_MAX_MODEL_LEN": "1048576",
        "RADIANCE_KV_CACHE_DTYPE": "i8",
        "build": {
            "safetensors": [dict(f) for f in SHARDS],
            "companions": [dict(f) for f in COMPANIONS],
            "arch": "museglimmer",
            "recipe": "museglimmer-ct-spellbreak",
            "kvCacheDtype": "i8",
            "maxCtx": "1048576",
            "output": OUTPUT,
        },
    }
    base.update(over)
    return base


def _gguf_entry(**over):
    base = {
        "RADIANCE_MODEL_PATH": GGUF_OUTPUT,
        "RADIANCE_SERVED_ID": "muse-glimmer-30b-spellbreak",
        "RADIANCE_TP": "2",
        "RADIANCE_MAX_MODEL_LEN": "1048576",
        "RADIANCE_KV_CACHE_DTYPE": "i8",
        "build": {
            "ggufUrl": GGUF_URL,
            "ggufSha256": GGUF_SHA256,
            "arch": "museglimmer",
            "quant": "Q4_K_M",
            "output": GGUF_OUTPUT,
        },
    }
    base.update(over)
    return base


def _fetch_entry(**over):
    base = {
        "RADIANCE_MODEL_PATH": "/models/radiance/fixture-a.rad",
        "RADIANCE_SERVED_ID": "fixture-a",
        "RADIANCE_TP": "1",
        "RADIANCE_MAX_MODEL_LEN": "4096",
        "RADIANCE_KV_CACHE_DTYPE": "bf16",
        "fetch": {
            "lfsSha": "a" * 64,
            "url": "https://example.invalid/fixture-a.rad",
            "marker": "/models/radiance/.staged-$LFS_SHA",
        },
    }
    base.update(over)
    return base


def _docs(entries):
    rc, stdout, stderr = R.render_models_overlay(entries)
    assert rc == 0, f"fixture render failed (rc={rc}):\n{stderr}"
    return [d for d in yaml.safe_load_all(stdout) if d]


def _configmap_data(docs):
    for d in docs:
        if d.get("kind") == "ConfigMap":
            return d.get("data") or {}
    raise AssertionError("no ConfigMap in render")


def _render_block(name):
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
    docs = [d for d in yaml.safe_load_all(out.stdout) if d]
    return docs, out.stdout


def _inits(docs):
    return R.pod_spec(R.deployment(docs)).get("initContainers") or []


def _build_init(docs):
    return [i for i in _inits(docs) if i.get("name") == "radiance-build"]


def _sh_n(script):
    rc = subprocess.run(["sh", "-n"], input=script, capture_output=True, text=True)
    return rc.returncode, rc.stderr


@helm_skip
def test_safetensors_form_renders_stage_with_pinned_facts():
    """The safetensors entry renders the pinned download loop (12 shards
    + companions, double sha256 gate), the recipe materialise, and the
    exact rad-convert invocation; the marker is written only after
    rad-info passes. The double sha256 gate proves byte-exactness, so
    no wc -c size gate remains: busybox wc wraps its counter at 2^32,
    which every shard past the first exceeds."""
    docs = _docs([_safetensors_entry()])
    data = _configmap_data(docs)
    script = data.get("build.sh")
    assert script, "no build.sh in the ConfigMap carrier"
    for needle in (
        f'OUTPUT="{OUTPUT}"', 'ARCH="museglimmer"',
        'RECIPE_SRC="/scripts/museglimmer-ct-spellbreak.recipe"',
        'KV_DTYPE="i8"', 'MAX_CTX="1048576"', 'MARKER="$OUTPUT.built"',
        'STAGE="$(dirname "$OUTPUT")/.$(basename "${OUTPUT%.rad}").checkpoint"',
        'if [ ! -f "$RECIPE_SRC" ]; then',
        'cp "$RECIPE_SRC" "$STAGE.recipe"',
        'rad-convert --arch "$ARCH" --recipe "$STAGE.recipe"'
        ' --kv-cache-dtype "$KV_DTYPE" --max-ctx "$MAX_CTX"'
        ' --gpus 0,1 -o "$OUTPUT" "$STAGE"',
        'rad-info "$OUTPUT"', 'touch "$MARKER"',
        'rm -rf "$STAGE" "$STAGE.recipe" "$LOG"',
        'if [ ! -f "$STAGE/model.safetensors.index.json" ]; then',
    ):
        assert needle in script, f"build.sh missing {needle!r}"
    for f in SHARDS + COMPANIONS:
        for needle in (
            f'FILE_NAME="{f["rfilename"]}"', f'FILE_URL="{f["url"]}"',
            f'FILE_SHA256="{f["sha256"]}"', f'FILE_SIZE="{f["size"]}"',
            f'PART="$STAGE/.{f["rfilename"]}.part"',
        ):
            assert needle in script, f"build.sh missing {needle!r}"
    assert script.count("sha256 MISMATCH") == 2 * (len(SHARDS) + len(COMPANIONS)), (
        "each file must be sha256-gated before and after the rename")
    assert script.count('mv "$PART" "$STAGE/$FILE_NAME"') == len(SHARDS) + len(COMPANIONS)
    assert script.count("size MISMATCH") == 0, (
        "the sha256 gates already prove byte-exactness; a wc -c size "
        "gate wraps at 2^32 and rejects every shard past the first")
    assert "wc -c" not in script and "actual_size" not in script, (
        "no wc -c size measurement may remain in the safetensors branch")
    segments = script.split('mv "$PART" "$STAGE/$FILE_NAME"')
    assert len(segments) == len(SHARDS) + len(COMPANIONS) + 1
    for segment in segments[1:]:
        head = segment.split('FILE_NAME="', 1)[0]
        assert "sha256 MISMATCH" in head, (
            "each file must be sha256-gated again after the rename")
    assert script.index("sha256 MISMATCH") < script.index(
        'mv "$PART" "$STAGE/$FILE_NAME"'), (
        "the pre-rename sha256 gate must precede the rename")
    assert script.index('if [ -f "$MARKER" ] && [ -f "$OUTPUT" ]') < script.index("curl "), (
        "the marker-skip must precede the download")
    assert script.index('cp "$RECIPE_SRC" "$STAGE.recipe"') < script.index("curl "), (
        "the recipe must materialise before the download loop")
    assert script.index('rad-info "$OUTPUT"') < script.index('touch "$MARKER"'), (
        "the marker is written only after rad-info passes")
    assert script.index('touch "$MARKER"') < script.index(
        'rm -rf "$STAGE" "$STAGE.recipe" "$LOG"'), (
        "the staging directory is removed only after the marker write")
    for banned in ("GGUF_URL", "ggufUrl", "--draft-model", "--lora",
                   "--tokenizer", "--chat-template", "--set "):
        assert banned not in script, f"safetensors branch grew {banned!r}"
    assert _sh_n(script)[0] == 0, f"rendered build.sh fails sh -n: {_sh_n(script)[1]}"


@helm_skip
def test_recipe_carrier_key_pinned_rules():
    """The chart-owned recipe renders in the carrier with the pinned
    wildcard rules and no calibration/drafter/Helm bytes; the key is
    unconditional chart content (present with no build entry)."""
    docs = _docs([_safetensors_entry()])
    recipe = _configmap_data(docs).get(RECIPE_KEY)
    assert recipe, f"no {RECIPE_KEY} in the ConfigMap carrier"
    for needle in (
        "blk.*.attn_q.weight       gptq codes=u4",
        "blk.*.attn_gate.weight    gptq codes=u4",
        "blk.*.attn_k.weight       cast dtype=bf16",
        "blk.*.attn_v.weight       cast dtype=bf16",
        "blk.*.attn_output.weight  gptq codes=u5",
        "group=128",
        "blk.*.ffn_gate_up.weight  gptq codes=u4",
        "blk.*.ffn_down.weight     gptq codes=u4",
        "output.weight             rtn codes=i8 group=128 scale=bf16 clamp=sym rule=search",
    ):
        assert needle in recipe, f"recipe missing {needle!r}"
    assert "tcq_rows=1024" in recipe and "tcq_rows=512" in recipe
    assert "tcq_rows=256" in recipe
    for banned in ("calib=", "dflash.", "{{", "}}", "$CALIB", "tcq_order"):
        assert banned not in recipe, f"recipe carries banned {banned!r}"
    docs, _raw = R.render()
    assert _configmap_data(docs).get(RECIPE_KEY), (
        "recipe key must render on the chart default (no build entry)")


@helm_skip
def test_branch_isolation():
    """A GGUF fixture renders only the C04 stage (no safetensors bytes);
    a safetensors fixture renders no GGUF bytes; a mixed fleet renders
    exactly one fetch stage and both build branches."""
    docs = _docs([_gguf_entry()])
    script = _configmap_data(docs).get("build.sh")
    assert GGUF_URL in script and GGUF_SHA256 in script
    assert "model-00001-of-00012.safetensors" not in script
    assert "--recipe" not in script

    docs = _docs([_safetensors_entry()])
    script = _configmap_data(docs).get("build.sh")
    assert "GGUF_URL" not in script and "ggufUrl" not in script
    assert "--recipe" in script

    docs = _docs([_safetensors_entry(), _fetch_entry(), _gguf_entry()])
    data = _configmap_data(docs)
    fetch_script = data.get("fetch.sh")
    assert fetch_script.count('PACK="/models/radiance/fixture-a.rad"') == 1, (
        "mixed fleet must render exactly one fetch stage")
    assert OUTPUT not in fetch_script and GGUF_OUTPUT not in fetch_script
    build_script = data.get("build.sh")
    assert "--recipe" in build_script and GGUF_URL in build_script


@helm_skip
def test_missing_safetensors_scalar_fails_loud():
    """Dropping any required safetensors-branch scalar refuses the
    render, naming the missing key."""
    for drop in ("companions", "arch", "recipe",
                 "kvCacheDtype", "maxCtx", "output"):
        entry = _safetensors_entry()
        del entry["build"][drop]
        rc, _out, stderr = R.render_models_overlay([entry])
        assert rc != 0, f"render succeeded with build.{drop} missing"
        assert f"build.{drop} required" in stderr, (
            f"refusal does not name build.{drop}: {stderr[:400]!r}")
    # Presence of the `safetensors` key is the branch discriminator: an
    # empty list still takes the safetensors branch and fails on its own
    # required, while a missing key falls through to the GGUF branch,
    # which refuses on its own required scalars.
    entry = _safetensors_entry()
    entry["build"]["safetensors"] = []
    rc, _out, stderr = R.render_models_overlay([entry])
    assert rc != 0 and "build.safetensors required" in stderr, stderr[:400]
    entry = _safetensors_entry()
    del entry["build"]["safetensors"]
    rc, _out, stderr = R.render_models_overlay([entry])
    assert rc != 0 and "build.ggufUrl required" in stderr, stderr[:400]
    for key in ("sha256", "size"):
        entry = _safetensors_entry()
        del entry["build"]["safetensors"][0][key]
        rc, _out, stderr = R.render_models_overlay([entry])
        assert rc != 0, f"render succeeded with per-shard {key} missing"
        assert f"build file {key} required" in stderr, stderr[:400]
        entry = _safetensors_entry()
        del entry["build"]["companions"][0][key]
        rc, _out, stderr = R.render_models_overlay([entry])
        assert rc != 0, f"render succeeded with companion {key} missing"
        assert f"build file {key} required" in stderr, stderr[:400]


@helm_skip
def test_spellbreak_render_build_init_and_safetensors():
    """The spellbreak render carries exactly one radiance-build init on
    the radiance image, writable /models + readOnly /scripts, the
    safetensors stage (all 12 shard facts), and no PLACEHOLDER or GGUF
    bytes anywhere."""
    docs, raw = _render_block(SPELLBREAK)
    hits = _build_init(docs)
    assert len(hits) == 1, f"want one radiance-build init, got {[i['name'] for i in _inits(docs)]}"
    init = hits[0]
    assert init["image"] == "docker.io/stilldeadcode/radiance:2.13.0", init["image"]
    assert init["command"] == ["sh", "/scripts/build.sh"], init["command"]
    assert init["resources"]["requests"] == init["resources"]["limits"] == {
        "cpu": "2000m", "memory": "8Gi",
        "amd.com/gpu-r9700": "2"}, init["resources"]
    assert init["securityContext"]["allowPrivilegeEscalation"] is False
    assert init["securityContext"]["capabilities"]["drop"] == ["ALL"]
    mounts = {m["mountPath"]: m for m in init["volumeMounts"]}
    assert mounts["/models"].get("readOnly", False) is False, mounts
    assert mounts["/scripts"]["readOnly"] is True, mounts
    assert "PLACEHOLDER" not in raw, "spellbreak render still carries a PLACEHOLDER"
    data = _configmap_data(docs)
    assert "PLACEHOLDER" not in (data.get("fetch.sh") or "") + (data.get("build.sh") or "")
    script = data["build.sh"]
    for f in SHARDS + COMPANIONS:
        assert f["url"] in script and f["sha256"] in script and f["size"] in script, f
    assert "GGUF_URL" not in script and GGUF_URL not in script
    assert RECIPE_KEY in data
    assert _sh_n(script)[0] == 0, f"rendered build.sh fails sh -n: {_sh_n(script)[1]}"


def _walk_keys(node, found):
    if isinstance(node, dict):
        for k, v in node.items():
            found.add(k)
            _walk_keys(v, found)
    elif isinstance(node, list):
        for item in node:
            _walk_keys(item, found)


def test_spellbreak_block_shape_in_service_values():
    """Source-side pin: no `fetch:` key, RADIANCE_MODEL_PATH == build.output,
    the 12-shard table + companion set byte-exact, recipe/i8/1M scalars,
    replicas 0, build init enabled, and no GGUF/quant/lora/draft key
    anywhere in the entry."""
    block = R.lane_block(SPELLBREAK)
    entry = block["app-template"]["models"][0]
    assert "fetch" not in entry, f"spellbreak entry still carries fetch: {entry}"
    assert entry["RADIANCE_MODEL_PATH"] == entry["build"]["output"] == OUTPUT
    assert entry["build"] == {
        "safetensors": SHARDS, "companions": COMPANIONS,
        "arch": "museglimmer", "recipe": "museglimmer-ct-spellbreak",
        "kvCacheDtype": "i8", "maxCtx": "1048576", "output": OUTPUT}
    assert sum(int(f["size"]) for f in entry["build"]["safetensors"]) == 59553432752
    keys = set()
    _walk_keys(entry, keys)
    for banned in ("ggufUrl", "ggufSha256", "quant", "lora", "draft"):
        assert banned not in keys, f"spellbreak entry still carries {banned}"
    ctrl = block["app-template"]["controllers"]["radiance"]
    assert ctrl["replicas"] == 0
    assert ctrl["initContainers"]["radiance-build"]["enabled"] is True
    assert entry["RADIANCE_KV_CACHE_DTYPE"] == "i8"
    assert entry["RADIANCE_TP"] == "2"
    assert entry["RADIANCE_MAX_MODEL_LEN"] == "1048576"
    assert entry["RADIANCE_NUM_SPECULATIVE_TOKENS"] == "15"
