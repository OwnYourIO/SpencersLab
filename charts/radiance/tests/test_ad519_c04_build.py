# AD-519 C04: boot-time GGUF import as a `radiance-build` init container.
#
# Grades the chart-owned `build.sh` FORM (same `radiance-fetch` ConfigMap
# carrier as fetch/serve), the fetch FORM's skip of `build:` entries, the
# `radiance-build` init container's enablement, and the spellbreak release
# block's `build:` sub-map. Render-only: the boot receipt is an owner act
# (`replicas: 1` flip), never claimed here.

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
Q4 = "radiance-glimmer-q4-tp2"
GGUF_SHA256 = "5bc019a92110ad1773fd7864ead3852ff8275052b085cd35d4131d8e30482cde"
GGUF_URL = (
    "https://huggingface.co/spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF"
    "/resolve/main/Muse-Glimmer-1.5-30B-uncensored-Q4_K_M.gguf"
)
OUTPUT = "/models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad"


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


def _build_entry(**over):
    base = {
        "RADIANCE_MODEL_PATH": OUTPUT,
        "RADIANCE_SERVED_ID": "muse-glimmer-30b-spellbreak",
        "RADIANCE_TP": "2",
        "RADIANCE_MAX_MODEL_LEN": "1048576",
        "RADIANCE_KV_CACHE_DTYPE": "i8",
        "build": {
            "ggufUrl": GGUF_URL,
            "ggufSha256": GGUF_SHA256,
            "arch": "museglimmer",
            "quant": "Q4_K_M",
            "output": OUTPUT,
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
def test_fetch_form_skips_build_entries_entirely():
    """A `build:` entry renders no fetch stage and fires no `required`
    fetch scalar; a mixed fleet renders exactly one fetch stage."""
    docs = _docs([_build_entry(), _fetch_entry()])
    hit = R.init_script_from_render(docs)
    assert hit is not None, "no fetch FORM in render"
    script = hit[2]
    assert script.count('PACK="/models/radiance/fixture-a.rad"') == 1, (
        "fetch FORM must render the fetch entry's stage exactly once")
    assert OUTPUT not in script, "build entry leaked into the fetch FORM"
    assert "rad-convert" not in script, "fetch FORM grew build bytes"
    assert _sh_n(script)[0] == 0, "rendered fetch.sh fails sh -n"


@helm_skip
def test_build_form_renders_stage_with_pinned_facts():
    """The spellbreak `build:` entry renders a stage carrying the pinned
    URL/sha256/arch/quant/output, the sha256 gate before rad-convert, and
    the marker write only after rad-info passes."""
    docs = _docs([_build_entry()])
    data = _configmap_data(docs)
    script = data.get("build.sh")
    assert script, "no build.sh in the ConfigMap carrier"
    for needle in (
        f'OUTPUT="{OUTPUT}"', f'GGUF_URL="{GGUF_URL}"',
        f'GGUF_SHA256="{GGUF_SHA256}"', 'ARCH="museglimmer"', 'QUANT="Q4_K_M"',
        'MARKER="$OUTPUT.built"',
        'GGUF_FILE="$(dirname "$OUTPUT")/.$(basename "${OUTPUT%.rad}").gguf"',
        'mv "$GGUF" "$GGUF_FILE"',
        'rad-convert --arch "$ARCH" -o "$OUTPUT" "$GGUF_FILE"',
        'rad-info "$OUTPUT"', 'touch "$MARKER"',
        'rm -f "$GGUF_FILE" "$LOG"',
    ):
        assert needle in script, f"build.sh missing {needle!r}"
    assert 'rad-convert --arch "$ARCH" -o "$OUTPUT" "$GGUF"' not in script, (
        "rad-convert must be invoked on the renamed .gguf path, not the .part temp")
    assert script.count("sha256 MISMATCH") == 2, (
        "sha256 must be re-checked on the renamed .gguf file before convert")
    assert script.index("sha256 MISMATCH") < script.index('mv "$GGUF" "$GGUF_FILE"') < script.index('rad-convert --arch'), (
        "the verified .part temp must be renamed to .gguf before rad-convert")
    assert script.index('rad-info "$OUTPUT"') < script.index('touch "$MARKER"'), (
        "the marker is written only after rad-info passes")
    assert script.index('if [ -f "$MARKER" ] && [ -f "$OUTPUT" ]') < script.index("curl "), (
        "the marker-skip must precede the download")
    assert _sh_n(script)[0] == 0, f"rendered build.sh fails sh -n: {_sh_n(script)[1]}"


@helm_skip
def test_build_form_noop_stub_without_build_entries():
    """A fetch-only fleet renders only the runnable stub."""
    docs = _docs([_fetch_entry()])
    script = _configmap_data(docs).get("build.sh")
    assert script is not None and "rad-convert --arch" not in script, (
        "fetch-only render grew a build stage")
    assert 'OUTPUT="' not in script, "fetch-only render grew a build stage"
    assert _sh_n(script)[0] == 0
    # The no-models chart default renders the explicit exit-0 stub.
    docs, _raw = R.render()
    stub = _configmap_data(docs).get("build.sh")
    assert stub is not None and stub.strip().splitlines()[-1] == "exit 0", stub


@helm_skip
def test_missing_build_scalar_fails_loud():
    """Dropping any required `build.*` key refuses the render, naming it."""
    for drop in ("ggufUrl", "ggufSha256", "arch", "quant", "output"):
        entry = _build_entry()
        del entry["build"][drop]
        rc, _out, stderr = R.render_models_overlay([entry])
        assert rc != 0, f"render succeeded with build.{drop} missing"
        assert f"build.{drop} required" in stderr, (
            f"refusal does not name build.{drop}: {stderr[:400]!r}")


@helm_skip
def test_chart_default_and_q4_render_no_build_init():
    """Chart default and the fetch-only q4 render carry no radiance-build
    init container (enabled: false default + stub FORM belt)."""
    docs, _raw = R.render()
    assert _build_init(docs) == []
    docs, _raw = _render_block(Q4)
    assert _build_init(docs) == []


@helm_skip
def test_spellbreak_render_build_init_and_no_placeholder():
    """The spellbreak render carries exactly one radiance-build init on the
    radiance image, writable /models + readOnly /scripts, and no
    PLACEHOLDER anywhere in its render or scripts. AD-519 C05: the
    build.sh stage is the safetensors+recipe branch (GGUF path closed),
    so the render carries the shard facts and the recipe invocation —
    the full pin lives in test_ad519_c05_build.py."""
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
    assert 'OUTPUT="/models/radiance/muse-glimmer-30b-spellbreak-museglimmer-ct.rad"' in script
    assert "model-00001-of-00012.safetensors" in script
    assert "92cbecd24438599fc8600ded73eb185ed89abc1dc4fb92d8613cbc9ae98bdcb9" in script
    assert 'rad-convert --arch "$ARCH" --recipe "$STAGE.recipe"' in script
    assert "GGUF_URL" not in script and GGUF_URL not in script
    assert "museglimmer-ct-spellbreak.recipe" in data


def test_spellbreak_block_shape_in_service_values():
    """Source-side pin: no `fetch:` key, RADIANCE_MODEL_PATH == build.output,
    replicas 0, build init enabled. AD-519 C05: the build sub-map is the
    safetensors+recipe shape — the 12-shard table byte-for-byte is pinned
    in test_ad519_c05_build.py; this leg pins the shape and scalars."""
    block = R.lane_block(SPELLBREAK)
    entry = block["app-template"]["models"][0]
    assert "fetch" not in entry, f"spellbreak entry still carries fetch: {entry}"
    new_output = "/models/radiance/muse-glimmer-30b-spellbreak-museglimmer-ct.rad"
    assert entry["RADIANCE_MODEL_PATH"] == entry["build"]["output"] == new_output
    build = entry["build"]
    assert set(build) == {"safetensors", "companions", "arch", "recipe",
                          "kvCacheDtype", "maxCtx", "output"}
    assert len(build["safetensors"]) == 12
    assert build["safetensors"][0]["rfilename"] == "model-00001-of-00012.safetensors"
    assert build["safetensors"][-1]["rfilename"] == "model-00012-of-00012.safetensors"
    assert [c["rfilename"] for c in build["companions"]] == [
        "model.safetensors.index.json", "config.json", "generation_config.json",
        "processor_config.json", "tokenizer.json", "tokenizer_config.json",
        "chat_template.jinja"]
    assert build["arch"] == "museglimmer"
    assert build["recipe"] == "museglimmer-ct-spellbreak"
    assert build["kvCacheDtype"] == "i8"
    assert build["maxCtx"] == "1048576"
    for banned in ("ggufUrl", "ggufSha256", "quant", "lora", "draft"):
        assert banned not in build, f"spellbreak build still carries {banned}"
    ctrl = block["app-template"]["controllers"]["radiance"]
    assert ctrl["replicas"] == 0
    assert ctrl["initContainers"]["radiance-build"]["enabled"] is True
    assert entry["RADIANCE_KV_CACHE_DTYPE"] == "i8"
    assert entry["RADIANCE_TP"] == "2"
    assert entry["RADIANCE_MAX_MODEL_LEN"] == "1048576"
    assert entry["RADIANCE_NUM_SPECULATIVE_TOKENS"] == "15"
