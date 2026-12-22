# Shared helpers for the llama-swap config-generation feature tests
# (.agents/plans/2026/2026-10-feat-llama-swap-config-generation).
#
# Contract surface (plan "Commands" section): per-cluster renders are produced
# with the documented extract-and-render trick
# (skills/helm-chart-creation/references/mcp-servers.md) — the `llama-swap:`
# subtree of the service values is dumped to a file and overlaid on the chart
# with -f. Goldens under tests/golden/ are the byte-exact `config.yaml` ConfigMap
# DATA of the pre-conversion chart (captured 2026-10-22 at commit b2aa2e4b2,
# helm v3.16.4, app-template 5.0.1); they are the immutable parity spec.
#
# Parity semantics follow the plan's risks section: normalized-token equality
# (cmd flag-token multisets), not byte equality — Helm `toYaml` already dropped
# comments, and the schema rewrite re-wraps multi-line strings, so only the
# semantic token stream at llama-swap's macro-expansion input is stable.

from __future__ import annotations

import collections
import functools
import re
import shlex
import shutil
import subprocess
from pathlib import Path

import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
GOLDEN_DIR = CHART_DIR / "tests" / "golden"
TESTS_DIR = CHART_DIR / "tests"
SERVICE_VALUES = {
    "gpu": REPO_ROOT / "services/gpu/prod/values.yaml",
    "gpu-ai": REPO_ROOT / "services/gpu-ai/prod/values.yaml",
}


# ---------------------------------------------------------------------------
# Environment gating
# ---------------------------------------------------------------------------


def helm_ready() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH"
    if not list(CHART_DIR.glob("charts/app-template-*.tgz")):
        return False, "app-template dependency missing (run: helm dependency update charts/llama-swap)"
    return True, ""


def extract_service_values(cluster: str, dest: Path) -> Path:
    subtree = yaml.safe_load(SERVICE_VALUES[cluster].read_text())["llama-swap"]
    dest.write_text(yaml.safe_dump(subtree))
    return dest


@functools.lru_cache(maxsize=None)
def _render_tuple(cluster: str, extra_overlay: str) -> tuple:
    """Full docs of one cluster render, cached (each helm run is ~1s)."""
    import tempfile
    import json as _json

    with tempfile.TemporaryDirectory(prefix="llamaswap-test-") as tmp:
        vals = extract_service_values(cluster, Path(tmp) / "vals.yaml")
        cmd = [
            "helm", "template", "llama-swap", str(CHART_DIR),
            "-f", str(vals),
            "--set", "domain=spencerslab.com",
            "--set", f"clusterName={cluster}",
        ]
        if extra_overlay:
            cmd += _json.loads(extra_overlay)
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        if out.returncode != 0:
            raise AssertionError(f"helm template failed for {cluster}:\n{out.stderr}")
        docs = tuple(d for d in yaml.safe_load_all(out.stdout) if d)
        # Return plain data only (docs reference tempfile paths via nothing, but
        # keep strings for any later re-render needs).
        return tuple(_freeze(d) for d in docs)


def _freeze(obj):
    if isinstance(obj, dict):
        return {k: _freeze(v) for k, v in obj.items()}
    if isinstance(obj, list):
        return tuple(_freeze(v) for v in obj)
    return obj


def _thaw(obj):
    if isinstance(obj, dict):
        return {k: _thaw(v) for k, v in obj.items()}
    if isinstance(obj, tuple):
        return [_thaw(v) for v in obj]
    return obj


def render_docs(cluster: str, extra_overlay: dict | None = None):
    """Pod/ConfigMap docs for a cluster render. `extra_overlay` is a dict of
    chart values merged via an additional -f file (synthetic schema fixtures)."""
    extra_json = ""
    if extra_overlay is not None:
        import json as _json
        import tempfile
        with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as fh:
            yaml.safe_dump(extra_overlay, fh)
            overlay_path = fh.name
        extra_json = _json.dumps(["-f", overlay_path])
        docs = _thaw(_render_tuple(cluster, extra_json))
        Path(overlay_path).unlink(missing_ok=True)
        return docs
    return _thaw(_render_tuple(cluster, ""))


def render_rc(cluster: str, overlay: dict | None = None) -> tuple[int, str]:
    """helm template rc + combined output for a render that is EXPECTED TO
    FAIL (drift guards: CA2 duplicate IDs, CA4 args/scanPaths disagreement or
    reintroduced command:). render_docs raises on rc!=0, so guard-probe tests
    need the non-raising form."""
    import tempfile
    with tempfile.TemporaryDirectory(prefix="llamaswap-rc-") as tmp:
        vals = extract_service_values(cluster, Path(tmp) / "vals.yaml")
        cmd = ["helm", "template", "llama-swap", str(CHART_DIR), "-f", str(vals),
               "--set", "domain=spencerslab.com", "--set", f"clusterName={cluster}"]
        if overlay is not None:
            ov = Path(tmp) / "ov.yaml"
            ov.write_text(yaml.safe_dump(overlay))
            cmd += ["-f", str(ov)]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        return out.returncode, out.stdout + out.stderr


def configmap_data(cluster: str, name: str, key: str, extra_overlay: dict | None = None) -> dict:
    """Parsed YAML body of one ConfigMap data key (llama-swap configs)."""
    for doc in render_docs(cluster, extra_overlay):
        if doc.get("kind") == "ConfigMap" and doc.get("metadata", {}).get("name") == name:
            raw = doc["data"][key]
            return yaml.safe_load(raw)
    raise AssertionError(f"ConfigMap {name} not rendered for {cluster}")


def rendered_config(cluster: str) -> dict:
    return configmap_data(cluster, "llama-swap-config", "config.yaml")


@functools.lru_cache(maxsize=None)
def _render_default_docs() -> tuple:
    """docs of the chart-values-only render (NO service overlay) — the
    'default' leg of the boot-safety invariant (CA2 full-catalog default-
    disabled: every rendered entry is an echo)."""
    cmd = [
        "helm", "template", "llama-swap", str(CHART_DIR),
        "--set", "domain=spencerslab.com",
        "--set", "clusterName=default",
    ]
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    if out.returncode != 0:
        raise AssertionError(f"helm template failed for default:\n{out.stderr}")
    docs = tuple(d for d in yaml.safe_load_all(out.stdout) if d)
    return tuple(_freeze(d) for d in docs)


def rendered_config_default() -> dict:
    for doc in _thaw(_render_default_docs()):
        if doc.get("kind") == "ConfigMap" and doc.get("metadata", {}).get("name") == "llama-swap-config":
            return yaml.safe_load(doc["data"]["config.yaml"])
    raise AssertionError("llama-swap-config not rendered for default")


def golden_config(cluster: str) -> dict:
    path = GOLDEN_DIR / f"{cluster}.config.yaml"
    assert path.exists(), f"golden fixture {path} missing — fixture breakage, not a code red"
    return yaml.safe_load(path.read_text())


# ---------------------------------------------------------------------------
# Normalization (plan C02: "cmd → shlex-ish token multiset per line, # comment
# lines dropped, blank stripped; deep-map compare otherwise")
# ---------------------------------------------------------------------------

_COMMENT_LINE = re.compile(r"^\s*#")


def cmd_tokens(cmd: str) -> collections.Counter:
    """Flag-token multiset of one llama-swap `cmd` string.

    Comment lines are dropped because llama-swap's SanitizeCommand strips them
    before execution, so they are not behavior. The remainder is shlex-split
    across joined lines so multi-line quoted scripts (whisper/rana bootstraps)
    tokenize as single opaque tokens — quoting fidelity is part of the contract
    (their inner commands must stay one physical line)."""
    if not isinstance(cmd, str):
        raise AssertionError(f"cmd must be a string, got {type(cmd)}: {cmd!r}")
    lines = [ln for ln in cmd.splitlines() if ln.strip() and not _COMMENT_LINE.match(ln)]
    joined = " \n".join(lines)
    try:
        toks = shlex.split(joined, posix=True)
    except ValueError:
        # Unbalanced quoting is itself contract-relevant; fall back to a
        # whitespace multiset so the diff stays readable instead of erroring.
        toks = joined.split()
    return collections.Counter(toks)


def model_tokens(cfg_models: dict) -> dict[str, dict]:
    """Per-model {cmd token Counter, everything else as-is} for a rendered
    config's models map."""
    out = {}
    for mid, m in cfg_models.items():
        rest = {k: v for k, v in m.items() if k != "cmd"}
        out[mid] = {"cmd": cmd_tokens(m.get("cmd", "")), "rest": rest}
    return out


# ---------------------------------------------------------------------------
# macros.go port-rule simulation (C01 boot-safety contract, 2026-10-25)
# ---------------------------------------------------------------------------
#
# The deployed llama-swap (unified-vulkan-262 rebuild .. v266) hard-fails
# config load with `proxy uses ${PORT} but cmd does not`; macros.go is
# byte-identical across the v262-v266 source tarballs (verified 2026-10-25),
# and there is no docker in this env, so this offline simulation is the
# pre-merge boot proof (the never-run `-validate` replacement).
#
# Faithful to internal/config/macros.go resolveConfigMacros, step for step:
# StripComments on cmd/cmdStop BEFORE expansion, the default proxy injected
# for models without one BEFORE the rule, mergeModelMacros +
# substituteMacroList, then the ${PORT} test on the EXPANDED strings.

# MODEL_CONFIG_DEFAULT_PROXY (internal/config/model_config.go:11). A model
# without a proxy key is given this BEFORE the port rule runs
# (macros.go:127-129) — so key absence is not an escape from the rule; the
# only escape for a ${PORT}-less cmd is an explicit ${PORT}-free proxy.
LLAMA_SWAP_DEFAULT_PROXY = "http://localhost:${PORT}"


def strip_cmd_comments(cmd: str) -> str:
    """macros.go StripComments (commands.go): comment lines drop before macro
    expansion, so a ${PORT} inside a cmd comment is not a port request."""
    return "\n".join(ln for ln in cmd.split("\n") if not ln.strip().startswith("#"))


def _go_macro_str(value) -> str:
    """fmt.Sprintf("%v", v) for the scalar macro values llama-swap allows
    (string, int, float, bool — validateMacro)."""
    if isinstance(value, str):
        return value
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        return format(value, "g")
    raise AssertionError(f"macro value must be scalar, got {type(value)}: {value!r}")


def merge_model_macros(model_id, global_macros, model_macros):
    """mergeModelMacros (macros.go:236): MODEL_ID first, then global macros in
    declaration order; a model-level entry OVERRIDES a same-named global in
    place (keeping the global's position), otherwise appends."""
    merged = [("MODEL_ID", model_id)] + list(global_macros)
    for name, value in model_macros:
        for i, (existing, _) in enumerate(merged):
            if existing == name:
                merged[i] = (name, value)
                break
        else:
            merged.append((name, value))
    return merged


def _substitute_macro_in_value(value, name, macro_value):
    slug = f"${{{name}}}"
    macro_str = _go_macro_str(macro_value)
    if isinstance(value, str):
        if value == slug:
            return macro_value
        return value.replace(slug, macro_str) if slug in value else value
    if isinstance(value, dict):
        return {k: _substitute_macro_in_value(v, name, macro_value) for k, v in value.items()}
    if isinstance(value, list):
        return [_substitute_macro_in_value(v, name, macro_value) for v in value]
    return value


def substitute_macro_list(value, macros):
    """substituteMacroList (macros.go:257): reversed declaration order, so a
    macro value may reference only macros declared earlier than it."""
    for name, macro_value in reversed(macros):
        value = _substitute_macro_in_value(value, name, macro_value)
    return value


def effective_cmd(cfg: dict, model_id: str) -> str:
    """The cmd as the llama-swap binary executes it: comment-stripped, then
    model+global macros expanded through the same merge/substitute pipeline as
    port_rule_violations. Regime contracts (debug-flash-next-vulkan-oom C03)
    must assert on this stream — chart composition may carry placement inside
    a macro reference whose raw render hides its tokens."""
    model = dict((cfg.get("models") or {}).get(model_id) or {})
    model_macros = list((model.pop("macros", None) or {}).items())
    if isinstance(model.get("cmd"), str):
        model["cmd"] = strip_cmd_comments(model["cmd"])
    macros = merge_model_macros(model_id, list((cfg.get("macros") or {}).items()), model_macros)
    expanded = substitute_macro_list(model, macros)
    cmd = expanded.get("cmd")
    assert isinstance(cmd, str), f"{model_id}: rendered cmd is not a string: {cmd!r}"
    return cmd


def effective_proxy(cfg: dict, model_id: str) -> str:
    """The proxy string as the binary sees it at the port rule: binary default
    when the key is absent/null, user macros expanded (same merge/substitute
    pipeline as the cmd). Non-string results render via _go_macro_str (Go
    fmt %v), as the Go string-conversion would."""
    model = dict((cfg.get("models") or {}).get(model_id) or {})
    model_macros = list((model.pop("macros", None) or {}).items())
    proxy = model.get("proxy")
    if proxy is None:
        proxy = LLAMA_SWAP_DEFAULT_PROXY
    macros = merge_model_macros(model_id, list((cfg.get("macros") or {}).items()), model_macros)
    resolved = substitute_macro_list(proxy, macros)
    return resolved if isinstance(resolved, str) else _go_macro_str(resolved)


def port_rule_violations(cfg: dict) -> list[str]:
    """Every model id the deployed binary rejects with `proxy uses ${PORT} but
    cmd does not` (macros.go:182-184 — checked AFTER comment strip, default
    proxy injection and user-macro expansion). Go stops at the first
    violator; this enumerates all of them so a failure names every broken
    entry instead of one of twenty-four."""
    global_macros = list((cfg.get("macros") or {}).items())
    models = cfg.get("models") or {}
    violations = []
    for model_id in sorted(models):
        model = models.get(model_id)
        if not isinstance(model, dict):
            continue
        model = dict(model)
        model_macros = list((model.pop("macros", None) or {}).items())
        if isinstance(model.get("cmd"), str):
            model["cmd"] = strip_cmd_comments(model["cmd"])
        if isinstance(model.get("cmdStop"), str):
            model["cmdStop"] = strip_cmd_comments(model["cmdStop"])
        model = substitute_macro_list(model, merge_model_macros(model_id, global_macros, model_macros))
        cmd = model.get("cmd")
        proxy = model.get("proxy")
        cmd_str = cmd if isinstance(cmd, str) else ""
        proxy_str = LLAMA_SWAP_DEFAULT_PROXY if proxy is None else proxy
        proxy_str = proxy_str if isinstance(proxy_str, str) else _go_macro_str(proxy_str)
        if "${PORT}" in proxy_str and "${PORT}" not in cmd_str:
            violations.append(model_id)
    return violations


# ---------------------------------------------------------------------------
# Matrix DSL (v262: vars short-name -> model ID; sets are boolean expressions
# over var names; matrix.vars referencing a missing model is a load error —
# v262 matrix.go:71, DECISIONS "standing invariant")
# ---------------------------------------------------------------------------

_MATRIX_TOKEN = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_]*")


def matrix_member_ids(cfg: dict, set_name: str) -> set[str]:
    """Model IDs referenced (via vars) by one matrix set expression."""
    matrix = cfg.get("matrix") or {}
    vars_ = matrix.get("vars") or {}
    sets = matrix.get("sets") or {}
    assert set_name in sets, f"matrix set {set_name!r} absent; sets present: {sorted(sets)}"
    tokens = set(_MATRIX_TOKEN.findall(sets[set_name]))
    unknown = tokens - set(vars_)
    assert not unknown, f"matrix set {set_name} references undefined vars {sorted(unknown)}"
    return {vars_[t] for t in tokens}


def matrix_all_sets(cfg: dict) -> dict[str, set[str]]:
    return {name: matrix_member_ids(cfg, name) for name in ((cfg.get("matrix") or {}).get("sets") or {})}


def assert_matrix_closure(cfg: dict, cluster: str) -> None:
    ids = set((cfg.get("models") or {}).keys())
    vars_ = (cfg.get("matrix") or {}).get("vars") or {}
    dangling = {k: v for k, v in vars_.items() if v not in ids}
    assert not dangling, (
        f"{cluster}: matrix.vars references missing models (v262 load error): {dangling}"
    )


# ---------------------------------------------------------------------------
# -hf flag extraction from a golden cmd
# ---------------------------------------------------------------------------


def cmd_flag_value(cmd: str, flag: str) -> str | None:
    """Value token after the LAST occurrence of `flag` (e.g. '-hf') in the
    token stream: llama.cpp treats duplicated flags as rightmost-wins, so the
    effective value is the last pair (e.g. q38q8 sets --cache-reuse twice)."""
    toks = list(cmd_tokens(cmd).elements())
    found = None
    for i, t in enumerate(toks):
        if t == flag and i + 1 < len(toks):
            found = toks[i + 1]
    return found


def render_macro_or_literal(cmd: str, macro: str, expanded_tokens: tuple[str, ...]) -> None:
    """Assert a `use:` macro is present in the cmd token stream EITHER as the
    `${macro}` reference (what the current chart emits — llama-swap expands at
    load) OR fully expanded. The schema plan says composition emits each `use`
    macro's expansion; parity forbids changing the golden byte stream, so both
    shapes are contract-equal as long as llama-swap resolves to the same flags."""
    toks = set(cmd_tokens(cmd))
    if f"${{{macro}}}" in toks:
        return
    missing = [t for t in expanded_tokens if t not in toks]
    assert not missing, f"neither macro reference ${{{macro}}} nor its expansion {expanded_tokens} in cmd"


# ---------------------------------------------------------------------------
# Values-file loading (schema contract tests read YAML directly)
# ---------------------------------------------------------------------------


def chart_values() -> dict:
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


def service_overlay(cluster: str) -> dict:
    return yaml.safe_load(SERVICE_VALUES[cluster].read_text())["llama-swap"]


# ---------------------------------------------------------------------------
# Roster data tables (approved ID list — DECISIONS 2026-10-22 "Plan approval")
# ---------------------------------------------------------------------------

CHART_MODEL_IDS = [
    "qwen3.8-27b-q4", "qwen3.8-27b-q6", "qwen3.8-27b-q8", "qwen3.8-27b-bf16",
    "qwen3.6-27b-q6", "qwen3.6-27b-q8",
    "qwen3-coder-next-q6", "qwen3-coder-next-q8",
    "qwen3.6-35b-a3b-q6", "qwen3.6-35b-a3b-q8", "qwen3.6-35b-a3b-1m", "qwen3.6-35b-a3b-bf16",
    "qwen3-30b-a3b-q4", "qwen3-30b-a3b-q8",
    "qwen3-8b-q4", "qwen3-8b-q8",
    "home-3b-v3-gpu", "home-3b-v3",
    "kat-coder-q4", "kat-coder-q6", "kat-coder-q8",
    "qwen3-vl-4b-q4", "qwen3-vl-8b-q4", "qwen3-vl-8b-q8", "qwen3-vl-8b-bf16",
    "qwen3-vl-30b-a3b-q4", "qwen3-vl-30b-a3b-q8", "qwen3-vl-30b-a3b-bf16",
    "qwen3-vl-2b-q8", "qwen3-vl-2b-q4", "qwen3-vl-2b-bf16",
    "qwen3-vl-4b-q8", "qwen3-vl-4b-bf16",
    "qwen3-vl-4b-thinking-q8", "qwen3-vl-4b-thinking-q4", "qwen3-vl-4b-thinking-bf16",
    "qwen3-vl-30b-a3b-thinking-q8", "qwen3-vl-30b-a3b-thinking-q4", "qwen3-vl-30b-a3b-thinking-bf16",
    "whisper-large-v3",
]

GPUAI_LOCAL_IDS = [
    "qwen38-orca", "qwen38-ara", "qwen38-rana", "qwen38-humanlike", "qwen38-orca-f16",
    "qwen3.8-27b-q8-visual", "qwen3.6-35b-a3b-q8-visual", "qwen3-embedding-0.6b",
    "qwen3.8-27b-q8-1m",
    "kat-coder-q4-1m", "kat-coder-q6-1m", "kat-coder-q8-1m",
    "qwen36-heretic", "qwen36-huihui", "coder-next-ablit",
]

# P3 survivors (REPLAN amendment G, 2026-10-24): gpu fail-fast DISABLED entries
# whose golden echo stays BYTE-PINNED. The pre-replan list held six; the kat
# trio left with REMOVED_IDS under the user's CR3 ruling.
GPU_DISABLED_IDS = [
    "qwen3.6-35b-a3b-bf16", "qwen3.6-35b-a3b-1m", "qwen3-vl-30b-a3b-bf16",
]
GPU_DISABLED_IDS_PRE_REPLAN = GPU_DISABLED_IDS + [
    "kat-coder-q4", "kat-coder-q6", "kat-coder-q8",
]

# Raw-`cmd` escape hatch (plan C02: whisper keeps its /bin/sh bootstrap; nothing
# else in the chart; qwen38-rana's multi-curl exec has no schema equivalent).
CHART_RAW_CMD_IDS = {"whisper-large-v3"}
GPUAI_RAW_CMD_IDS = {"qwen38-rana"}

# 12 chart models carrying the vl-workload filter (all non-Thinking Qwen3-VL
# Instruct entries — the ones that today use the &vlWorkloadFilters anchor).
VL_WORKLOAD_IDS = [
    "qwen3-vl-4b-q4", "qwen3-vl-8b-q4", "qwen3-vl-8b-q8", "qwen3-vl-8b-bf16",
    "qwen3-vl-30b-a3b-q4", "qwen3-vl-30b-a3b-q8", "qwen3-vl-30b-a3b-bf16",
    "qwen3-vl-2b-q8", "qwen3-vl-2b-q4", "qwen3-vl-2b-bf16",
    "qwen3-vl-4b-q8", "qwen3-vl-4b-bf16",
]

# C04 approved additions (exact ID table from plan "Delivery decisions",
# user-approved 2026-10-22). Bounds the parity test's allowed superset so the
# same parity assertions stay valid from C02 through C04 (tests are immutable).
C04_NEW_IDS = {
    "gpu-ai": [
        "qwen3.8-flash-next-q3", "qwen3.8-flash-next-q4",
        "qwen3.8-flash-next-q5", "qwen3.8-flash-next-q6",
        "qwen3.8-flash-next-orca-q6",
        "ornith-1.5-122b-q3", "ornith-1.5-122b-q4",
        "ornith-1.5-122b-q5", "ornith-1.5-122b-q6",
    ],
    "gpu": [],
}
C04_LADDER_35B_IDS = [
    "ornith-1.5-35b-a3b-iq2xxs", "ornith-1.5-35b-a3b-q3", "ornith-1.5-35b-a3b-q4",
    "ornith-1.5-35b-a3b-q5", "ornith-1.5-35b-a3b-q6", "ornith-1.5-35b-a3b-q8",
    "ornith-1.5-35b-a3b-bf16",
]
C04_NEW_IDS["gpu"] = list(C04_LADDER_35B_IDS)
C04_NEW_IDS["gpu-ai"] = C04_NEW_IDS["gpu-ai"] + list(C04_LADDER_35B_IDS)

# Exact -hf refs of the approved ladder as verified on 2026-10-22 (C04 task 1
# re-verifies against the HF API at implementation time; if churn lands, the
# evidence goes through the test writer session, not silent test edits).
C04_HF_REFS = {
    "qwen3.8-flash-next-q3": "unsloth/Qwen3.8-Flash-Next-GGUF:UD-Q3_K_XL",
    "qwen3.8-flash-next-q4": "unsloth/Qwen3.8-Flash-Next-GGUF:UD-Q4_K_XL",
    "qwen3.8-flash-next-q5": "unsloth/Qwen3.8-Flash-Next-GGUF:UD-Q5_K_XL",
    "qwen3.8-flash-next-q6": "unsloth/Qwen3.8-Flash-Next-GGUF:UD-Q6_K_XL",
    "qwen3.8-flash-next-orca-q6": "orcarouter/Qwen3.8-Flash-Next-Uncensored-GGUF:Q6_K",
    "ornith-1.5-122b-q3": "unsloth/Ornith-1.5-122B-GGUF:UD-Q3_K_XL",
    "ornith-1.5-122b-q4": "unsloth/Ornith-1.5-122B-GGUF:UD-Q4_K_XL",
    "ornith-1.5-122b-q5": "unsloth/Ornith-1.5-122B-GGUF:UD-Q5_K_XL",
    "ornith-1.5-122b-q6": "unsloth/Ornith-1.5-122B-GGUF:UD-Q6_K_XL",
    "ornith-1.5-35b-a3b-q4": "ornith-ai/Ornith-1.5-35B-A3B-GGUF:Q4_K_M",
    "ornith-1.5-35b-a3b-q5": "ornith-ai/Ornith-1.5-35B-A3B-GGUF:Q5_K_M",
    "ornith-1.5-35b-a3b-q6": "ornith-ai/Ornith-1.5-35B-A3B-GGUF:Q6_K",
    "ornith-1.5-35b-a3b-q8": "ornith-ai/Ornith-1.5-35B-A3B-GGUF:Q8_0",
    "ornith-1.5-35b-a3b-bf16": "ornith-ai/Ornith-1.5-35B-A3B-GGUF:BF16",
    "ornith-1.5-35b-a3b-q3": "bartowski/Ornith-1.5-35B-A3B-GGUF:Q3_K_XL",
    "ornith-1.5-35b-a3b-iq2xxs": "bartowski/Ornith-1.5-35B-A3B-GGUF:IQ2_XXS",
}

# MTP draft sidecar ref for the flash-next ladder. The PREVIOUS ticket's
# "unconditional draft" contract was superseded by this ticket's DECISIONS
# 2026-10-26 (MTP is a two-gate path: off for C03's first cut, re-added only
# through C04's gate 2 on C01's hc-layout verdict). The constant stays as the
# gate-2 candidate ref and the layout-check target.
C04_FLASHNEXT_DRAFT = "unsloth/Qwen3.8-Flash-Next-GGUF:mtp-Qwen3.8-Flash-Next-Q8_0"

# The flash-next family's rendered IDs — the ONLY surface C03 may change
# (chunks/C03.md AC2 blast-radius rule; DECISIONS 2026-10-26 "${moe} untouched").
# Both qwen3.8-flash-next and qwen3.8-flash-next-orca families.
FLASHNEXT_FAMILY_IDS = [
    "qwen3.8-flash-next-q3", "qwen3.8-flash-next-q4",
    "qwen3.8-flash-next-q5", "qwen3.8-flash-next-q6",
    "qwen3.8-flash-next-orca-q6",
]

# Pre-chunk render baseline (captured by the test session at commit 561d0559e,
# clean tree, helm v3.16.4 + app-template 5.0.1, round-trip byte-verified).
# This is the "approved pre-chunk table" chunks/C03.md AC2/AC3 diff against:
# everything outside FLASHNEXT_FAMILY_IDS must stay identical through C03/C04.
BASELINE_DIR = TESTS_DIR / "evidence" / "flashnext-pre-chunk-baseline"


def baseline_raw(cluster: str) -> str:
    path = BASELINE_DIR / f"{cluster}.config.yaml"
    assert path.exists(), f"pre-chunk baseline fixture {path} missing — fixture breakage, not a code red"
    return path.read_text()


def baseline_config(cluster: str) -> dict:
    return yaml.safe_load(baseline_raw(cluster))


# gpu-ai preload (2026-10-29 OOM ruling re-pin; C04 "no new model may enter
# it" carries over): the list is embedding-only — q8 went lazy with the
# strata arena sharing the node's RAM — and flash-next q5/q6 must appear in
# NO matrix set at all.
# 2026-11-02 (owner ruling): EMPTY. Nothing may hold RAM on this node before a
# request names it, because every warm llama.cpp model is system RAM that a
# strata cold-pin (46.84-71.73 GiB page-locked arena) cannot evict — llama-swap
# has no cross-instance lifecycle control, so the boot-time claim has to be
# zero. Single source: the preload arms in test_new_roster / test_heretic_rungs_*
# all compare against this constant.
C04_PRELOAD_PINNED = []


def all_models_of(cfg: dict) -> dict:
    models = cfg.get("models")
    assert isinstance(models, dict), "rendered config lacks a models map"
    return models

# ---------------------------------------------------------------------------
# REPLAN 2026-10-24 frozen tables (user rulings; ground truth = DECISIONS.md
# 'Replan decisions + user rulings' + plan CR2/CR3). CA1 freezes them here as
# literals so review can diff verbatim against the rulings; the arithmetic
# identity vs the (byte-untouched) goldens is pinned by
# test_repl_tables_match_frozen_decisions in test_config_parity.py.
# ---------------------------------------------------------------------------


# FROZEN set of 13 (CR3): coder duo + kat trio + kat-1m trio + coder-next-ablit
# (ruled in with the coder family) + ruling B's older text-only Qwen3 line.
# The ENTIRE qwen3.6 line SURVIVES (incl. gpu's golden-pinned tuned 35B-q8).
REMOVED_IDS = [
    "coder-next-ablit",
    "kat-coder-q4",
    "kat-coder-q4-1m",
    "kat-coder-q6",
    "kat-coder-q6-1m",
    "kat-coder-q8",
    "kat-coder-q8-1m",
    "qwen3-30b-a3b-q4",
    "qwen3-30b-a3b-q8",
    "qwen3-8b-q4",
    "qwen3-8b-q8",
    "qwen3-coder-next-q6",
    "qwen3-coder-next-q8",
]

# CR2: the full post-replan rendered catalog — every cluster render must carry
# EXACTLY these IDs (P1). gpu side = chart survivors, gpu-ai-local added.
# cf-86 growth (2026-10-29): +qwen3.8-flash-next-heretic-q4 (C03) and
# +qwen38-heretic (C04) — both gpu-ai-only, so the partition moves to
# 60 = gpu 34+26 / gpu-ai 60+0 (card ask; the gpu side only echoes them, P5).
CATALOG_IDS = [
    "home-3b-v3",
    "home-3b-v3-gpu",
    "nemochonk-nano-mxfp4-moe",
    "ornith-1.5-122b-q3",
    "ornith-1.5-122b-q4",
    "ornith-1.5-122b-q5",
    "ornith-1.5-122b-q6",
    "ornith-1.5-35b-a3b-bf16",
    "ornith-1.5-35b-a3b-iq2xxs",
    "ornith-1.5-35b-a3b-q3",
    "ornith-1.5-35b-a3b-q4",
    "ornith-1.5-35b-a3b-q5",
    "ornith-1.5-35b-a3b-q6",
    "ornith-1.5-35b-a3b-q8",
    "qwen3-embedding-0.6b",
    "qwen3-vl-2b-bf16",
    "qwen3-vl-2b-q4",
    "qwen3-vl-2b-q8",
    "qwen3-vl-30b-a3b-bf16",
    "qwen3-vl-30b-a3b-q4",
    "qwen3-vl-30b-a3b-q8",
    "qwen3-vl-30b-a3b-thinking-bf16",
    "qwen3-vl-30b-a3b-thinking-q4",
    "qwen3-vl-30b-a3b-thinking-q8",
    "qwen3-vl-4b-bf16",
    "qwen3-vl-4b-q4",
    "qwen3-vl-4b-q8",
    "qwen3-vl-4b-thinking-bf16",
    "qwen3-vl-4b-thinking-q4",
    "qwen3-vl-4b-thinking-q8",
    "qwen3-vl-8b-bf16",
    "qwen3-vl-8b-q4",
    "qwen3-vl-8b-q8",
    "qwen3.6-27b-q6",
    "qwen3.6-27b-q8",
    "qwen3.6-35b-a3b-1m",
    "qwen3.6-35b-a3b-bf16",
    "qwen3.6-35b-a3b-q6",
    "qwen3.6-35b-a3b-q8",
    "qwen3.6-35b-a3b-q8-visual",
    "qwen3.8-27b-bf16",
    "qwen3.8-27b-q4",
    "qwen3.8-27b-q6",
    "qwen3.8-27b-q8",
    "qwen3.8-27b-q8-1m",
    "qwen3.8-27b-q8-visual",
    "qwen3.8-flash-next-heretic-q4",
    "qwen3.8-flash-next-orca-q6",
    "qwen3.8-flash-next-q3",
    "qwen3.8-flash-next-q4",
    "qwen3.8-flash-next-q5",
    "qwen3.8-flash-next-q6",
    "qwen36-heretic",
    "qwen36-huihui",
    "qwen38-ara",
    "qwen38-heretic",
    "qwen38-humanlike",
    "qwen38-orca",
    "qwen38-orca-f16",
    "qwen38-rana",
    "swift-flash-iq4m",
    "swift-spellbreaker-q6k",
    "whisper-large-v3",
]

# AD-401 (2026-12-21): the three breakout rungs join the catalog as the dated
# wave C02/C03/C04 deferred to — all three render as fail-fast echoes on BOTH
# boxes (families default-disabled chart-side, no enablement row anywhere), so
# they join the echo side only; GPU_ENABLED_IDS (derived) is unchanged at 35.
# C05 (owner directive, dated 2026-12-21): flash-swift -> swift-flash rename —
# the rung id follows the family id.
AD401_NEW_IDS = [
    "nemochonk-nano-mxfp4-moe",
    "swift-flash-iq4m",
    "swift-spellbreaker-q6k",
]

# gpu-ai-enabled catalog rungs (21 after the cf-86 pair; the embedding rung
# left this list under AD-388 C04 2026-12-19 — enabled on BOTH boxes): these
# render as catalog echoes on gpu (CA1 isolation flip: absent -> present-as-echo).
GPUAI_LOCAL_CATALOG_IDS = [
    "ornith-1.5-122b-q3",
    "ornith-1.5-122b-q4",
    "ornith-1.5-122b-q5",
    "ornith-1.5-122b-q6",
    "qwen3.6-35b-a3b-q8-visual",
    "qwen3.8-27b-q8-1m",
    "qwen3.8-27b-q8-visual",
    "qwen3.8-flash-next-heretic-q4",
    "qwen3.8-flash-next-orca-q6",
    "qwen3.8-flash-next-q3",
    "qwen3.8-flash-next-q4",
    "qwen3.8-flash-next-q5",
    "qwen3.8-flash-next-q6",
    "qwen36-heretic",
    "qwen36-huihui",
    "qwen38-ara",
    "qwen38-heretic",
    "qwen38-humanlike",
    "qwen38-orca",
    "qwen38-orca-f16",
    "qwen38-rana",
]

# gpu renders these as fail-fast echoes: the 3 surviving golden byte-pinned
# echoes + the C04 ornith bf16 echo + the gpu-ai-local catalog IDs (21 after
# the cf-86 pair land, C03/C04; the embedding rung left the echo side under
# AD-388 C04 2026-12-19 — enabled on this box).
GPU_ECHO_IDS = [
    "nemochonk-nano-mxfp4-moe",
    "ornith-1.5-122b-q3",
    "ornith-1.5-122b-q4",
    "ornith-1.5-122b-q5",
    "ornith-1.5-122b-q6",
    "ornith-1.5-35b-a3b-bf16",
    "qwen3-vl-30b-a3b-bf16",
    "qwen3.6-35b-a3b-1m",
    "qwen3.6-35b-a3b-bf16",
    "qwen3.6-35b-a3b-q8-visual",
    "qwen3.8-27b-q8-1m",
    "qwen3.8-27b-q8-visual",
    "qwen3.8-flash-next-heretic-q4",
    "qwen3.8-flash-next-orca-q6",
    "qwen3.8-flash-next-q3",
    "qwen3.8-flash-next-q4",
    "qwen3.8-flash-next-q5",
    "qwen3.8-flash-next-q6",
    "qwen36-heretic",
    "qwen36-huihui",
    "qwen38-ara",
    "qwen38-heretic",
    "qwen38-humanlike",
    "qwen38-orca",
    "qwen38-orca-f16",
    "qwen38-rana",
    "swift-flash-iq4m",
    "swift-spellbreaker-q6k",
]

# Enablement matrix (CA1 freeze; DECISIONS arithmetic "58 = gpu 34+24 /
# gpu-ai 58+0", cf-86 moves the partition to 60 = gpu 34+26 / gpu-ai 60+0 —
# the two new rungs are gpu-ai-only, gpu only echoes them). AD-388 C04
# (owner ruling 2026-12-19) moves the gpu side to 35+25: the embedding rung
# leaves the echo side and joins the enabled side (chart-default main set
# carries emb06). AD-401 (2026-12-21) grows the catalog to 63 = gpu 35+28 /
# gpu-ai 63+0 — the three breakout rungs echo on BOTH boxes (disabled families,
# no enablement row), so the gpu enabled side stays 35.
# GPU_ENABLED_IDS derives from the frozen partition —
# CATALOG minus the echoes — so the two lists cannot drift apart silently.
GPU_ENABLED_IDS = [i for i in CATALOG_IDS if i not in set(GPU_ECHO_IDS)]
ENABLEMENT = {
    "gpu": {"enabled": GPU_ENABLED_IDS, "echo": GPU_ECHO_IDS},
    "gpu-ai": {"enabled": CATALOG_IDS, "echo": []},
}


_ECHO_CMD = re.compile("^/bin/sh -c \"echo '.*' >&2; exit 1\"\\n?$")


def is_echo_cmd(cmd: str) -> bool:
    """Fail-fast echo shape (ratified deviation-1 wording) — the loader-safe
    predicate behind P3/P5 and the generalized B/D ref routing."""
    return bool(_ECHO_CMD.match((cmd or "").strip()))

# ---------------------------------------------------------------------------
# CR5 (REPLAN round 2) machinery: shorthand-aware effective refs + display
# scoping. Grammar is outcome-level per plan "CR5 grammar"; the TEST-side
# mirror reads the SAME config.tagCultures map from chart values (validates
# composition, never map content - plan risk note). No test-side culture copy:
# HEAD's values have no shorthand, so resolution falls through to literals and
# the bar behaves exactly as pre-CB1 in both states.
# ---------------------------------------------------------------------------

NEW_SCHEMA_KEYS = [
    "dispName", "descBase", "descTail", "size", "disp", "suffix",
    "hfRepo", "tagCulture", "tag", "repo",
]
NEW_TOP_KEYS = ["tagCultures"]
LADDER_QUANT_KEYS = {"q3", "q4", "q5", "q6", "q8", "bf16"}

# Desc-TAG obligation (CB1 grammar-consistency): prose rungs the user ruling
# leaves explicit - gated-repo caveats/HF_TOKEN provenance that the uniform
# grammar cannot carry. Their NAME still faces the parenthesized-TAG rule;
# the before/after display table (CR5 bar 2) is the human review of their text.
DESC_PROSE_EXEMPT_FAMILIES = {"qwen3.8-flash-next-orca"}

# ---------------------------------------------------------------------------
# cf-86 frozen tables (plan 2026-10-29 + DECISIONS "Renumap + final-shape
# decisions"). The two llama.cpp rungs C03/C04 land as chart-family data;
# both render LIVE on gpu-ai and as catalog ECHOES on gpu (their families are
# default-disabled chart-side, gpu-ai-only BY ENABLEMENT like the orca family).
# ---------------------------------------------------------------------------

CF86_NEW_IDS = ["qwen3.8-flash-next-heretic-q4", "qwen38-heretic"]
CF86_NEW_FAMILY = {  # rendered ID -> (family, quant key) per the CR1.1 grammar
    "qwen3.8-flash-next-heretic-q4": ("qwen3.8-flash-next-heretic", "q4"),
    "qwen38-heretic": ("qwen38", "heretic"),
}
# -hf refs verified live against the HF API by the cf-86 test session
# (2026-10-29): spiritfather's heretic-2 republish carries Q4_K_M shards +
# Q4_K_M/MTP + mtp/mtp-* draft + mmproj/*; 0bserverx's 27B heretic ladder
# carries the embedded-MTP RVN-Q4_K_M-mtp.gguf at 16,998,720,736 B (~17.0 GB,
# RESEARCH [S22]). A source-gate deviation re-pins THIS table via the test
# session, never a silent dev edit.
CF86_HF_REFS = {
    "qwen3.8-flash-next-heretic-q4": "spiritfather/Qwen3.8-Flash-Next-heretic-2-GGUF:Q4_K_M",
    "qwen38-heretic": "0bserverx/Qwen3.8-27B-Heretic-Abliterated-Uncensored-GGUF:Q4_K_M-mtp",
}
# Matrix vars the chunks add, letter -> rendered id. fnher joins the gpu-ai
# SOLO alternation (service overlay); q38her joins the CHART-level main dense
# alternation, which the gpu box and every default render ride (C04 task 3),
# while gpu-ai narrows main with its own overlay expression.
CF86_MATRIX_VARS = {
    "fnher": "qwen3.8-flash-next-heretic-q4",
    "q38her": "qwen38-heretic",
}
CF86_SET_ADDITIONS = {  # set name -> the ONLY vars its expression may gain
    "solo": {"fnher"},
    "main": {"q38her"},
}
# The mmap-regime literals C03 copies verbatim from the flash-next/orca
# families (the -ot string is byte-exact contract, TEST_SPEC §8 lineage).
CF86_MOE_OFFLOAD_LEG = '-ot "\\.ffn_.*_exps\\.=CPU"'

# ---------------------------------------------------------------------------
# cf-143 radiance peer evidence (C04; DECISIONS D13 — the evidence law is
# PER-PEER-KEY: strata-peers-expected.yaml stays valid and unedited, this
# sibling file joins beside it with the same header law). The radiance peer
# block is read LIVE from evidence/radiance-peers-expected.yaml by every
# consumer (test_radiance_peer, the parity wave-leg, the flashnext
# blast-radius carve, the coexistence arm), so a test-session re-author
# re-aligns the sanctioned state automatically and dev conforms values to
# the file, never the reverse.
#
# The cf-105-era PEER_VLLM constant retired with the cf-143 C01 vllm disable
# (the peers.vllm leg became an ABSENCE needle — chunks/C01.md Tests); the
# block's history lives in git and TEST_SPEC §12, its era-side golden pin
# retired with it.
# ---------------------------------------------------------------------------

RADIANCE_PEERS_EVIDENCE = TESTS_DIR / "evidence" / "radiance-peers-expected.yaml"


def radiance_peers_evidence() -> dict:
    """Load + self-validate the RETIREMENT RECORD of the former peers.radiance
    hop. Raises AssertionError naming the file — fixture breakage is loud, never
    a silent default.

    [2026-12-07 cf-178 owner ruling D35 — NOW A RECORD, NOT A LIVE SPEC] The
    pinned router (llama-swap unified-vulkan-266, internal/router/peer.go
    177-185) gives a bare model id advertised by two peers NO unqualified route,
    so the cf-178 ruling-4 hop became a second provider of the honest id and the
    owner retired the `radiance` peer key instead. `peer_retired` is required
    here for exactly that reason: an unmarked file would read as a live hop spec,
    and the next reader would conform values to a peer that must not exist. The
    honest-id duty this loader used to gate now runs on the SURVIVING hop via
    radiance_lane_peers_evidence() + expected_radiance_lane_peer(), which carry
    the same present-tense law below.
    [2026-12-06 cf-178 C03, DECISIONS D26 — LOADER AMENDMENT] The strata law
    this loader copied (`states[-1] == models_allowed`, every state a subset)
    is unsatisfiable the moment a hop's advertised id legitimately changes:
    models_states is append-only history whose first entry names the retired
    id, models_allowed has to keep covering every historical state, and the
    hop must advertise only what its engine serves. The single shape that
    satisfied all three was a hop advertising history AND present together —
    the two-id row the honest-id law forbids. So the two duties are split:
    models_allowed is the UNION of every state (its documented meaning — the
    ids ever legitimately served), and the present tense is models_must_include,
    exactly one id, which must equal the newest sanctioned state. History stops
    dictating the present and the thing actually being protected gets a tighter
    guard than it had.
    Chronology is NOT what this loader pins — a reversed two-state chain would
    still satisfy every leg here. The order of the chain is held by
    tests/cf178-hop/surface.sh H2's history-first leg and by the catalog
    conformance pin in test_catalog_contract."""
    if not RADIANCE_PEERS_EVIDENCE.is_file():
        raise AssertionError(
            f"{RADIANCE_PEERS_EVIDENCE.name} evidence is missing (cf-143 C04 — test-session property)"
        )
    data = yaml.safe_load(RADIANCE_PEERS_EVIDENCE.read_text())
    if not isinstance(data, dict) or not isinstance(data.get("radiance"), dict):
        raise AssertionError(f"{RADIANCE_PEERS_EVIDENCE.name} must carry a radiance: mapping")
    ev = data["radiance"]
    if ev.get("peer_retired") is not True:
        raise AssertionError(
            f"{RADIANCE_PEERS_EVIDENCE.name}: radiance carries no peer_retired marker — the peer was "
            "RETIRED by cf-178 owner ruling D35 (a second provider of one bare id gets it no route at "
            "all), so an unmarked file reads as a live hop spec and would put the hop back"
        )
    for field in ("retired_by", "retired_provided_by"):
        if not ev.get(field):
            raise AssertionError(
                f"{RADIANCE_PEERS_EVIDENCE.name}: peer_retired without {field} — the retirement names "
                "no authority or no sole surviving provider, so the record cannot be traced"
            )
    states = ev.get("models_states")
    if not isinstance(states, list) or not states:
        raise AssertionError(
            f"{RADIANCE_PEERS_EVIDENCE.name} needs models_states — every wave's exact "
            "ordered peer list is pinned so consumers stay wave-correct"
        )
    history: list = []
    for idx, ids in enumerate(states):
        if not isinstance(ids, list) or not ids or len(set(ids)) != len(ids):
            raise AssertionError(f"models_states[{idx}] must be a non-empty duplicate-free list")
        history += [mid for mid in ids if mid not in history]
    allowed = ev.get("models_allowed")
    if not isinstance(allowed, list) or not allowed or len(set(allowed)) != len(allowed):
        raise AssertionError(
            f"{RADIANCE_PEERS_EVIDENCE.name}: models_allowed must be a non-empty duplicate-free list"
        )
    if sorted(allowed) != sorted(history):
        raise AssertionError(
            f"{RADIANCE_PEERS_EVIDENCE.name}: models_allowed {allowed} must be exactly the union of "
            f"models_states {history} — it lists the ids ever legitimately served, so an entry no "
            "state carries is a phantom allowance and a state id it drops re-pegs history as unserved"
        )
    present = ev.get("models_must_include")
    if not isinstance(present, list) or len(present) != 1 or not present[0]:
        raise AssertionError(
            f"{RADIANCE_PEERS_EVIDENCE.name}: models_must_include must name exactly one served id "
            f"(one hop, one served id — the honest-id law), got {present!r}"
        )
    if states[-1] != present:
        raise AssertionError(
            f"{RADIANCE_PEERS_EVIDENCE.name}: newest models_states {states[-1]} != models_must_include "
            f"{present} — the newest state IS the present tense, so appending a state without moving "
            "models_must_include leaves what the hop serves today unpinned"
        )
    return ev


def retired_peer_absent(peers: dict, ev: dict, key: str = "radiance") -> None:
    """The D35 enforcement half of the retirement record: a retired peer key must
    be GONE from a rendered config, and its last advertised id must survive under
    exactly ONE provider. Raises AssertionError naming the offending peers — the
    duplicate-provider shape that broke routing (D32) is the failure this refuses,
    so re-adding the hop cannot pass by being byte-correct on its own."""
    if key in peers:
        raise AssertionError(
            f"peers.{key} is rendered — retired by cf-178 owner ruling D35 ({ev['retired_by']}); "
            "a second provider of one bare id gets that id NO unqualified route in the pinned router"
        )
    honest = list(ev["models_must_include"])
    providers = [name for name, hop in (peers or {}).items()
                 if set(hop.get("models") or []) & set(honest)]
    if providers != [ev["retired_provided_by"]]:
        raise AssertionError(
            f"the honest id {honest} must be provided by exactly {ev['retired_provided_by']!r}, got "
            f"{providers} — zero providers routes nothing and two providers route nothing (D32)"
        )


# RETIRED 2026-12-07 (cf-178 owner ruling D35): expected_radiance_peer() built the
# sanctioned block for peers.radiance, a key that must now be ABSENT from every
# render (retired_peer_absent enforces that instead). Its present-tense law —
# one id, equal to the evidence's models_must_include — did not shrink: it moved
# onto expected_radiance_lane_peer() below, which now gates every surviving lane
# hop including the one that actually serves the honest id.


# ---------------------------------------------------------------------------
# cf-143 C15 radiance-q27 peer evidence — the D13 per-key law's third
# sibling: fn's radiance file stays byte-untouched (its models_states chain
# anticipates a same-peer arena, not a new peer key — DECISIONS D56(4)), the
# q27 join gets its OWN file and these twin loaders, same header law (dev
# conforms values to the evidence, never the reverse).
# ---------------------------------------------------------------------------

RADIANCE_Q27_PEERS_EVIDENCE = TESTS_DIR / "evidence" / "radiance-q27-peers-expected.yaml"


def radiance_q27_peers_evidence() -> dict:
    """Load + self-validate the q27 peer evidence (the radiance loader's
    model laws: a non-empty duplicate-free models_states chain whose last
    state equals models_allowed). Fixture breakage is loud, never silent."""
    if not RADIANCE_Q27_PEERS_EVIDENCE.is_file():
        raise AssertionError(
            f"{RADIANCE_Q27_PEERS_EVIDENCE.name} evidence is missing (cf-143 C15 — test-session property)"
        )
    data = yaml.safe_load(RADIANCE_Q27_PEERS_EVIDENCE.read_text())
    if not isinstance(data, dict) or not isinstance(data.get("radiance-q27"), dict):
        raise AssertionError(f"{RADIANCE_Q27_PEERS_EVIDENCE.name} must carry a radiance-q27: mapping")
    ev = data["radiance-q27"]
    states = ev.get("models_states")
    if not isinstance(states, list) or not states:
        raise AssertionError(
            f"{RADIANCE_Q27_PEERS_EVIDENCE.name} needs models_states — every wave's exact "
            "ordered peer list is pinned so consumers stay wave-correct"
        )
    final = ev.get("models_allowed")
    if not isinstance(final, list) or not final or states[-1] != final:
        raise AssertionError(
            f"{RADIANCE_Q27_PEERS_EVIDENCE.name}: last models_states must equal models_allowed "
            "(the ruled final peer set)"
        )
    for i, ids in enumerate(states):
        if not isinstance(ids, list) or not ids or len(set(ids)) != len(ids):
            raise AssertionError(f"models_states[{i}] must be a non-empty duplicate-free list")
        if not set(ids) <= set(final):
            raise AssertionError(f"models_states[{i}] names a peer outside the final set")
    return ev


def expected_radiance_q27_peer(ev: dict, models: list) -> dict:
    """The sanctioned rendered peers.radiance-q27 block for one models list —
    the radiance builder's shape (proxy/models/timeouts/filters read from
    the evidence; the q27 file's floor is 4, the q27 default class — fn's 5
    is NOT reused, D54 records "fn's ranks are NOT stolen")."""
    if models not in ev["models_states"]:
        raise AssertionError(
            f"peers.radiance-q27 models {models} is not one of the sanctioned peer waves "
            f"{ev['models_states']} — wave changes route through the test session"
        )
    return {
        "proxy": ev["proxy"],
        "models": models,
        "timeouts": ev["timeouts"],
        "filters": ev["filters"],
    }


# ---------------------------------------------------------------------------
# 2026-11-feat-radiance-multi-instance C05, widened by 2026-11-feat-radiance-
# fp8v4-lane C01 and RE-FROZEN by cf-161 C03: the RESTING lanes' peer evidence
# (radiance-flash-tp1, radiance-q27-tp2, and the rebased radiance-q27-i4r —
# U-6's fifth-lane slot, gpu-homed and dtype-converted, its old evidence file
# deleted by the rebase). Same D13 per-key law as the fn/q27 files — each lane
# one file, siblings byte-untouched, dev conforms values to the evidence. The
# loaders are ONE parameterized pair rather than twin copies: the fn/q27 twins
# stay as era pins, and a further clone of the same parser is the drift
# surface this suite keeps charging itself for.
# ---------------------------------------------------------------------------

RESTING_RADIANCE_LANES = ("radiance-flash-tp1", "radiance-q27-tp2", "radiance-q27-i4r",
                           "radiance-i4r", "radiance-long-context",
                           # [2026-12-10 cf-161 D55 owner ruling, dated: the NINTH
                           # lane joins the resting tuple with its OWN evidence file
                           # — PARKED AT LANDING at replicas 0 by the ruling ("that
                           # scale=0"), so it belongs here from its landing commit,
                           # the first lane that needs no boot-now carve at all.]
                           # [AD-401 C05 (owner directive, dated 2026-12-21): the
                           # nemochonk lane joins the resting tuple with its OWN
                           # evidence file — the peers hop authored LIVE (owner
                           # choice overrides the cf-143 D13 commented posture)
                           # while the lane rests at replicas 0 (enablement-ready,
                           # PR #484 merge gates the flip), so it rests exactly
                           # like the siblings.]
                           "radiance-nemochonk-tp2",
                           "radiance-q435-tp2",
                           # [2026-12-12 cf-255 owner batched-round answers, dated: the
                           # TENTH + ELEVENTH lanes — the STOCK Swift Qwen4-35B-A3B IQ4R
                           # PAIR (radiance-swift TP1 W7900 + radiance-swift-tp2 TP2
                           # R9700) — both PARK at replicas 0 (disk deferred: boot + PVC
                           # expansion are post-review owner legs), so both join the
                           # resting tuple with their OWN evidence files from their
                           # landing commit (the D55 posture, no boot-now carve).]
                           "radiance-swift", "radiance-swift-tp2")

# [2026-12-08 cf-161 D40, dated: the EIGHTH lane carries a per-lane evidence file
# exactly like the resting five, but it was NOT resting then — the owner's
# boot-now ruling shipped radiance-q435 at replicas 1. Keeping it out of
# RESTING_RADIANCE_LANES was the point at that moment: every resting-posture leg
# (replicas 0, 502-while-idle, the scale-act law) had to keep reading the resting
# set, and the legs that only need "which lanes carry one-key evidence" read the
# union below.]
# [2026-12-08 cf-161 D42, dated: the park moves the lane along that design, it does
# not bend it. radiance-q435 rests at replicas 0 on its boot refusal, so it now
# BELONGS in the resting tuple — the posture it was excluded for failing is the
# posture it holds — and no lane carries the boot-now exception, so the tuple below
# is empty. The membership gate, the parity/blast-radius hop loops and the catalog
# phantom allowlist all read the UNION, so moving the name between the two tuples
# changes no wave set: the lane still owns its evidence file and its hop.]
# [2026-12-08 cf-161 D46 owner ruling, dated: the boot-now tuple has its member
# again. "set the scale for q435 to 1" puts radiance-q435 back at replicas 1 in git
# (the lane authors RADIANCE_HC_WRITE_READ "0" to survive LOAD — RESEARCH ROUND 13),
# so it leaves the resting tuple for the same D40 reason and the union is unchanged,
# which is why no wave set moves.]
BOOT_NOW_RADIANCE_LANES = ("radiance-q435",)

# One authority for "every radiance lane that owns a peers evidence file" —
# resting plus the dated boot-now exception. Derived, never re-spelled.
EVIDENCED_RADIANCE_LANES = RESTING_RADIANCE_LANES + BOOT_NOW_RADIANCE_LANES


def radiance_lane_peers_evidence(lane: str) -> dict:
    """Load + self-validate one evidenced lane's peer evidence (the q27 loader's
    laws verbatim: a non-empty duplicate-free models_states chain whose last
    state equals models_allowed). Fixture breakage is loud, never silent.

    [2026-12-08 cf-161 D40, dated: the membership gate widens from the RESTING
    tuple to EVIDENCED_RADIANCE_LANES — the eighth lane owns an evidence file but
    boots now, so the resting tuple could not carry it without making every
    resting-posture leg lie.]
    [2026-12-07 cf-178 owner ruling D35 — THE HONEST-ID DUTY LIVES HERE NOW]
    `peers.radiance` is retired, so the hop that actually serves
    qwen3.8-flash-next-radiance-long-context is this family's
    `radiance-long-context` entry; the cf-178 D26 law (models_allowed is the
    UNION of the append-only chain, models_must_include is the one-id present
    tense and equals the newest state) was promoted from the retired hop's
    loader onto these lanes rather than left behind with it — every lane file
    already satisfies it, so the promotion costs no fixture edit and buys the
    same guard on all five hops instead of one. A lane file that ever carries
    `peer_retired` is refused here: retired peers belong to
    radiance_peers_evidence(), not to a live-hop loader."""
    if lane not in EVIDENCED_RADIANCE_LANES:
        raise AssertionError(
            f"{lane!r} is not an evidenced radiance lane {EVIDENCED_RADIANCE_LANES} — the fn/q27 "
            "files have their own era-pinned loaders, this one serves only the C05 siblings"
        )
    path = TESTS_DIR / "evidence" / f"{lane}-peers-expected.yaml"
    if not path.is_file():
        raise AssertionError(f"{path.name} evidence is missing (cf-radiance C05 — test-session property)")
    data = yaml.safe_load(path.read_text())
    if not isinstance(data, dict) or not isinstance(data.get(lane), dict):
        raise AssertionError(f"{path.name} must carry a {lane}: mapping")
    ev = data[lane]
    if ev.get("peer_retired"):
        raise AssertionError(
            f"{path.name}: a live lane loader cannot read a RETIRED peer (peer_retired is set) — "
            "retired hops are records, enforced through radiance_peers_evidence()"
        )
    states = ev.get("models_states")
    if not isinstance(states, list) or not states:
        raise AssertionError(
            f"{path.name} needs models_states — every wave's exact ordered peer list is pinned "
            "so consumers stay wave-correct"
        )
    history: list = []
    for idx, ids in enumerate(states):
        if not isinstance(ids, list) or not ids or len(set(ids)) != len(ids):
            raise AssertionError(f"{path.name} models_states[{idx}] must be a non-empty duplicate-free list")
        history += [mid for mid in ids if mid not in history]
    final = ev.get("models_allowed")
    if not isinstance(final, list) or not final or len(set(final)) != len(final):
        raise AssertionError(f"{path.name}: models_allowed must be a non-empty duplicate-free list")
    if sorted(final) != sorted(history):
        raise AssertionError(
            f"{path.name}: models_allowed {final} must be exactly the union of models_states "
            f"{history} — ids ever legitimately serve, no phantom allowance, no dropped history (D26)"
        )
    present = ev.get("models_must_include")
    if not isinstance(present, list) or len(present) != 1 or not present[0]:
        raise AssertionError(
            f"{path.name}: models_must_include must name exactly one served id (one hop, one served "
            f"id — the honest-id law), got {present!r}"
        )
    if states[-1] != present:
        raise AssertionError(
            f"{path.name}: newest models_states {states[-1]} != models_must_include {present} — the "
            "newest state IS the present tense (D26)"
        )
    return ev


def expected_radiance_lane_peer(ev: dict, models: list) -> dict:
    """The sanctioned rendered peers.<lane> block for one resting lane — the
    radiance builder's shape (proxy/models/timeouts/filters read from that
    lane's own evidence). The floor inside filters is the lane's OWN default
    class (3 / 2 per D28/D45), never fn's 5 or q27's 4 — the per-lane
    coherence law this family is built on.
    [2026-12-07 cf-178 D35] Carries the honest-id law the retired radiance hop
    used to gate: one id, and EQUAL to the evidence's present-tense list, so a
    retired id or a retired+served union is refused on the hop that really
    serves the id (D26)."""
    if len(models) != 1:
        raise AssertionError(
            f"peers models {models} is not a one-id list — one hop serves one id, so a "
            "retired+served union is refused whatever the evidence's present-tense field says "
            "(the honest-id law, cf-178 D26)"
        )
    if models not in ev["models_states"]:
        raise AssertionError(
            f"models {models} is not one of the sanctioned peer waves {ev['models_states']} "
            "— wave changes route through the test session"
        )
    if models != ev["models_must_include"]:
        raise AssertionError(
            f"peers models {models} is not the present-tense served set {ev['models_must_include']} "
            "— a hop advertises exactly the one id its engine serves; retired ids stay in "
            "models_states as record, never in the hop (cf-178 D26/D35)"
        )
    return {
        "proxy": ev["proxy"],
        "models": models,
        "timeouts": ev["timeouts"],
        "filters": ev["filters"],
    }


def duplicate_peer_models(peers: dict) -> dict:
    """{model id: [peers advertising it]} for every id NOT provided by exactly one
    peer — the cross-peer uniqueness invariant the pinned router enforces at
    resolution time (llama-swap unified-vulkan-266, internal/router/peer.go
    177-185: `if len(routes) != 1 { continue }`). An id with two providers gets NO
    unqualified route, and ValidatePeerNamespace does not reject the pair because
    the two FQNs differ, so the config validates, the sync succeeds and the
    failure appears only at request time — the shape cf-178 D32 was raised for.
    An id repeated inside ONE peer's list lands here too (two routes, one peer),
    which is why the count is of ROUTES and not of distinct peer names. Empty dict
    means unique; this derives nothing it does not read."""
    routes: dict = {}
    for name, hop in (peers or {}).items():
        for mid in ((hop or {}).get("models") or []):
            routes.setdefault(mid, []).append(name)
    return {mid: names for mid, names in routes.items() if len(names) != 1}


# --- HF loader-pick simulation (llama.cpp common/download.cpp@889edf43) -----
# The `-hf repo:QUANT` legs in this chart are resolved by llama-server's own
# downloader, so a catalog ref can name a repo whose best-match pick is a
# partial split family and every chart-side arm stays green. These functions
# mirror find_best_model / get_gguf_split_info / get_split_files faithfully:
# the sidecar filter is a CASE-SENSITIVE substring test on the file NAME, while
# the QUANT search is case-INSENSITIVE over the FULL PATH (a directory name can
# satisfy it), and only shard 1 of a split family is ever picked.

HF_SIDECAR_TOKENS = ("mmproj", "imatrix", "mtp-", "eagle3-", "dflash-", "dspark-")
_HF_SPLIT_RE = re.compile(r"^(.+)-([0-9]{5})-of-([0-9]{5})$", re.IGNORECASE)


def hf_split_info(path: str) -> tuple[str, int, int]:
    """(prefix, index, count) for a GGUF path. An unsplit file has index ==
    count == 1 and prefix == the path minus its .gguf suffix."""
    stem = path[: -len(".gguf")] if path.endswith(".gguf") else path
    m = _HF_SPLIT_RE.match(stem)
    if m:
        return m.group(1), int(m.group(2)), int(m.group(3))
    return stem, 1, 1


def hf_is_model_file(path: str) -> bool:
    """True unless the file name carries a sidecar token (mmproj/imatrix/draft
    heads). Case-sensitive, as in the loader: an uppercase -MTP- in a file name
    does NOT exclude it from being picked as the model."""
    if not path.endswith(".gguf"):
        return False
    name = path.rsplit("/", 1)[-1]
    return not any(tok in name for tok in HF_SIDECAR_TOKENS)


def hf_pick(paths: list[str], tag: str) -> str | None:
    """The file llama.cpp selects for `-hf repo:tag`, in listing order: the
    first model file whose PATH matches `tag[.-]` case-insensitively, skipping
    any non-first shard of a split family. None means no match (the loader then
    errors out unless the tag was empty)."""
    pat = re.compile(re.escape(tag) + r"[.-]", re.IGNORECASE)
    for path in paths:
        if not hf_is_model_file(path) or not pat.search(path):
            continue
        _, index, count = hf_split_info(path)
        if count > 1 and index != 1:
            continue
        return path
    return None


def hf_split_family(paths: list[str], picked: str) -> list[str]:
    """Every listed file the loader would download for `picked`: same split
    prefix and same declared shard count. A single-file pick returns itself.
    The loader never verifies the count is satisfied — a family shipping 2 of
    6 shards downloads 2 files and then fails to load, which is what the
    completeness assertion in the cf-86 arms is for."""
    prefix, _, count = hf_split_info(picked)
    if count <= 1:
        return [picked]
    return [p for p in paths if hf_split_info(p)[:1] == (prefix,) and hf_split_info(p)[2] == count]


def hf_tree(repo: str, path: str = "", recursive: bool = True) -> list[dict]:
    """Live file listing of an HF repo subtree as [{path, size}], in API order —
    the order llama.cpp iterates, so a repo re-organization can change the pick.
    Sends no credential: an arm that sent one could not tell a public repo from a
    gated one, and both cf-86 packs list anonymously (gated: False)."""
    import json
    import urllib.request

    url = f"https://huggingface.co/api/models/{repo}/tree/main" + (f"/{path}" if path else "")
    if recursive:
        url += "?recursive=true"
    with urllib.request.urlopen(url, timeout=60) as resp:  # noqa: S310 - fixed HF host
        entries = json.loads(resp.read())
    return [
        {"path": e["path"], "size": e.get("size") or (e.get("lfs") or {}).get("size")}
        for e in entries
        if e.get("type") == "file"
    ]


def cf86_matrix_growth_violations(base: dict, cur: dict) -> list[str]:
    """The confined shape of sanctioned cf-86 matrix growth in a render where
    the new rungs are NOT enabled: existing vars stay byte-equal, additions are
    only the pinned letters at their pinned ids, and an expression may gain a
    letter only for the (set, var) pairs in CF86_SET_ADDITIONS — C04's `q38her`
    joins the CHART-level main alternation, so the gpu box and every default-OFF
    render legitimately gain combos with it (the rung stays an echo there).
    A gained combo must be a baseline combo with exactly one member swapped for
    that new id: the new rung takes an existing alternation slot and never opens
    a new co-residency class. Baseline combos never disappear. Expansions are
    compared, not expressions, so values or helm re-wrapping cannot hide a
    pairing change."""
    import strata_testlib as S

    out = []
    b_vars = (base.get("matrix") or {}).get("vars") or {}
    c_vars = (cur.get("matrix") or {}).get("vars") or {}
    for name, val in sorted(b_vars.items()):
        if c_vars.get(name) != val:
            out.append(f"matrix.vars.{name}: {val!r} -> {c_vars.get(name)!r}")
    for name in sorted(set(c_vars) - set(b_vars)):
        if CF86_MATRIX_VARS.get(name) != c_vars[name]:
            out.append(f"matrix.vars.{name} = {c_vars[name]!r}: not a cf-86 pinned letter/value")
    new_ids = set(CF86_NEW_IDS)
    b_exp, c_exp = S.matrix_expansions(base), S.matrix_expansions(cur)
    for name in sorted(set(b_exp) | set(c_exp)):
        b_combos = {frozenset(c) for c in b_exp.get(name, [])}
        c_combos = {frozenset(c) for c in c_exp.get(name, [])}
        lost = sorted(sorted(c) for c in b_combos - c_combos)
        if lost:
            out.append(f"matrix.sets.{name}: baseline combos lost: {lost}")
        allowed_ids = {CF86_MATRIX_VARS[v] for v in CF86_SET_ADDITIONS.get(name, ())}
        for combo in sorted(map(sorted, c_combos - b_combos)):
            combo_f = frozenset(combo)
            picked = sorted(combo_f & new_ids)
            if len(picked) != 1:
                out.append(f"matrix.sets.{name}: new combo {combo} pairs {len(picked)} cf-86 rungs")
                continue
            if picked[0] not in allowed_ids:
                allowed = sorted(CF86_SET_ADDITIONS.get(name, ()))
                out.append(f"matrix.sets.{name}: new combo {combo} adds {picked[0]!r}; "
                           f"only {allowed} may join this set")
                continue
            if not any((b - {drop}) | {picked[0]} == combo_f
                       for b in b_combos for drop in b - new_ids):
                out.append(f"matrix.sets.{name}: new combo {combo} opens a co-residency class "
                           "no baseline combo has (the new id must take an existing slot)")
    return out


def rung_effective_ref(chart_cfg: dict, fam: str, spec: dict, quant: str) -> str | None:
    """CR5 HF resolution order: rung hf literal > {repo | fam.hfRepo} :
    {tag | tagCultures[fam.tagCulture][quant]}."""
    rung = (spec.get("quants") or {}).get(quant) or {}
    if rung.get("hf"):
        return rung["hf"]
    repo = rung.get("repo") or spec.get("hfRepo")
    culture = (chart_cfg.get("tagCultures") or {}).get(spec.get("tagCulture") or "") or {}
    tag = rung.get("tag") or culture.get(quant)
    if repo and tag:
        return f"{repo}:{tag}"
    return None


def id_family_index(chart_cfg: dict) -> dict[str, tuple[str, str]]:
    """rendered ID -> (family, quant-key) via the CR1.1 derivation."""
    out = {}
    for fam, spec in (chart_cfg.get("families") or {}).items():
        for quant, rung in (spec.get("quants") or {}).items():
            mid = (rung or {}).get("id") or f"{fam}-{quant}"
            out[mid] = (fam, quant)
    return out


def cmd_effective_tag(cmd: str) -> str | None:
    """TAG of the effective -hf ref of a rendered cmd (rightmost; opaque
    raw-script fallback per ratified G2 machinery)."""
    ref = cmd_flag_value(cmd, "-hf")
    if ref is None:
        hfs = re.findall(r"(?:^|\s)-hf\s+(\S+)", cmd)
        ref = hfs[-1] if hfs else None
    if ref and ":" in ref:
        return ref.split(":", 1)[1]
    return None


# ---------------------------------------------------------------------------
# C10 — the APPSET→valuesObject PROJECTION layer (§D2; DECISIONS D26). ONE
# documented model site (like the constants blocks of §12.6): the §D2 LIVE
# EVIDENCE PAIR (readonly, 2026-11-13) — the gpu-ai ApplicationSet generator's
# element `values` CARRIES "amd.com/gpu": null while the generated
# Application's spec.sources[].helm.valuesObject does NOT; helm alone honors
# the null (§D2.6 points 2-4, reproduced locally) — so the retirement dies
# INSIDE the ApplicationSet controller's merge chain (candidates:
# charts/base/templates/appset-charts.yaml:120-122 valuesObject merge). The
# production model therefore is: recursively DROP null-valued keys from the
# per-app values BEFORE helm renders. ADDs demonstrably survive the chain
# (the gpu-8060s lines arrived); nulls do not; extended resources take
# POSITIVE integers only, so 0 is no alternative either — a per-cluster
# positive ADD is the only carrier across this chain (D26). Legs asserting the
# GPU-CLAIM shape go through THIS layer; helm-only assertions would test a
# shape the cluster never renders (the §12.8 "oracle N layers below
# production" class, closed for the carrier).
# ---------------------------------------------------------------------------

SERVICE_DIR = {"gpu": REPO_ROOT / "services" / "gpu" / "prod",
               "gpu-ai": REPO_ROOT / "services" / "gpu-ai" / "prod"}


def project_valuesobject(node):
    """mergo-nil-skip model: recursively strip keys whose value is null —
    what the ApplicationSet controller's chain does to the valuesObject
    before helm ever sees it (§D2.6)."""
    if isinstance(node, dict):
        return {k: project_valuesobject(v) for k, v in node.items() if v is not None}
    if isinstance(node, list):
        return [project_valuesobject(v) for v in node]
    return node


def _umbrella_values(cluster: str) -> dict:
    """The service ApplicationSet's rendered element values (the map the base
    chart later splits per-app from; `shared-storage` merge omitted — it
    carries no resources keys, noted in §12.9)."""
    import json

    out = subprocess.run(["helm", "template", f"{cluster}-umbrella", str(SERVICE_DIR[cluster]),
                          "--set", "domain=spencerslab.com", "--set", f"clusterName={cluster}"],
                         capture_output=True, text=True, timeout=300)
    assert out.returncode == 0, f"C10: umbrella render of services/{cluster}/prod failed:\n{out.stderr}"
    el = None
    for doc in yaml.safe_load_all(out.stdout):
        if not doc or doc.get("kind") != "ApplicationSet":
            continue
        def find(node):
            if isinstance(node, dict):
                if node.get("serviceName") == cluster and isinstance(node.get("values"), (str, dict)):
                    return node
                for v in node.values():
                    r = find(v)
                    if r:
                        return r
            elif isinstance(node, list):
                for v in node:
                    r = find(v)
                    if r:
                        return r
            return None
        el = find(doc.get("spec", {}).get("generators", []))
        if el:
            break
    assert el, f"C10: no serviceName={cluster} generator element with embedded values found in the umbrella render"
    v = el["values"]
    return json.loads(v) if isinstance(v, str) else _jsonize(v)


def _jsonize(node):
    """yaml-parsed flow mappings keep tuple-safe plain types; json.loads-style
    str keys guaranteed — normalize dicts/lists for the walk (helm YAML never
    yields non-str keys here, but the projection must not care)."""
    if isinstance(node, dict):
        return {str(k): _jsonize(v) for k, v in node.items()}
    if isinstance(node, list):
        return [_jsonize(v) for v in node]
    return node


@functools.lru_cache(maxsize=None)
def _projection_render(cluster: str) -> tuple:
    raw_values = _umbrella_values(cluster)
    llama = (raw_values.get("llama-swap") or {})
    assert llama, f"C10: the {cluster} umbrella values carry no llama-swap: block"
    projected = project_valuesobject(llama)
    import json as _json
    import tempfile
    with tempfile.TemporaryDirectory(prefix="cf143-proj-") as tmp:
        vals = Path(tmp) / "vo.yaml"
        vals.write_text(yaml.safe_dump(projected, sort_keys=True))
        cmd = ["helm", "template", f"{cluster}-llama-swap", str(CHART_DIR),
               "-f", str(vals), "--set", "domain=spencerslab.com", "--set", f"clusterName={cluster}"]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        assert out.returncode == 0, f"C10: projection-level render failed for {cluster}:\n{out.stderr}"
        docs = tuple(_thaw(d) for d in yaml.safe_load_all(out.stdout) if d)
        return docs, out.stdout, _json.dumps(raw_values, sort_keys=True)


def render_via_projection(cluster: str):
    """(docs, raw, raw_values_json) at the production valuesObject shape:
    umbrella → per-app values → nil-skip projection → helm."""
    return _projection_render(cluster)


def projection_main_container(cluster: str) -> dict:
    docs, _raw, _rv = render_via_projection(cluster)
    dep = next((d for d in docs if d.get("kind") == "Deployment"
                and d.get("metadata", {}).get("name") == f"{cluster}-llama-swap"), None)
    assert dep, f"C10: no {cluster}-llama-swap Deployment in the projection render"
    return next(c for c in dep["spec"]["template"]["spec"]["containers"] if c.get("name") == "main")
