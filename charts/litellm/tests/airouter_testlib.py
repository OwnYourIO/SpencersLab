# Shared helpers for the charts/litellm test suites (cf-179, agent-test
# session). Pattern home: charts/llama-swap/tests/llama_swap_testlib.py —
# extract-and-render over `helm template`, parsed-YAML comparisons, never
# bytes (Helm toYaml drops comments, so only the semantic tree is stable).
# AM-17 owner-review rename: the chart ai-router became litellm (the
# release identity is litellm, the seat renders the Service gpu-litellm; the
# PUBLIC ingress host ai-router.spencerslab.com and the ingress subdomain key
# ai-router stay — the suites' ai-router-* filenames stay too for the same
# reason: zero churn in the cited test inventory).
#
# The canonical render is the plan-Commands one, with the AM-22 post-DB+SSO
# legs (the ES reads all FOUR bitwardenIds keys post-D38/D39 — unset ones
# would render the chart placeholder sentinel, the placeholder-handling
# class; the DATABASE_URL/pg_password legs ride the database.enabled gate,
# default FALSE in the chart, so the canonical render stays gate-off):
#   helm template litellm charts/litellm \
#     --set domain=spencerslab.com --set clusterName=gpu \
#     --set bitwardenIds.litellm=test-uuid \
#     --set bitwardenIds.litellm_salt_key=test-uuid \
#     --set bitwardenIds.litellm_pg=test-uuid \
#     --set bitwardenIds.litellm_sso=test-uuid
# Falsifiers never touch disk: they deep-copy the PARSED config (or render an
# -f overlay derived from the chart's own values) and re-run the pure checker,
# mirroring charts/llama-swap/tests/test_peer_uniqueness.py.
#
# Live re-probes of the four EXPLORE `[live-unprobed]` facts, recorded here for
# the C02/C07 suites that lean on them (agent-test, 2026-12-09, read-only MCPs;
# every value is a point-in-time observation, re-probed at the C07 live leg —
# none of it is asserted by an offline test):
#   1. Prometheus baseline: `count({__name__=~"llama_swap.*"})` and
#      `count({__name__=~"litellm_.*"})` over datasource `prometheus` both
#      returned NO series on 2026-12-09 — the zero-llama_swap-series prior
#      read CONFIRMED, and the zero-litellm-series pre-sync baseline for C07
#      checklist item 1 is now offline-recorded too.
#   2. Live replicas (readonly-gpu-kubernetes, ns default, apps/v1):
#      gpu-radiance-long-context 1/1, gpu-radiance-q435 1/1, six other
#      gpu-radiance* lanes 0/0, gpu-llama-swap 1/1 — exactly the resting
#      shape the D15 chain hides (C07 item 2).
#   3. Loki selector `{app_kubernetes_io_name="llama-swap"}` (uid
#      P8E80F9AEF21F6940) returns lines; the pod name rides structured
#      METADATA (pod=...), not an index label — EXPLORE §5 shape CONFIRMED.
#   4. Live Grafana dashboard search for "radiance" returns uid `radiance` and
#      `radiance Copy` in folder Inference; NO `radiance-fleet` and no
#      litellm dashboard — the inline entries are git-only until owner leg 4.

from __future__ import annotations

import copy
import functools
import json
import re
import shutil
import subprocess
from pathlib import Path

import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
TESTS_DIR = CHART_DIR / "tests"
GOLDEN_DIR = TESTS_DIR / "golden"
CATALOG = REPO_ROOT / ".opencode" / "opencode.jsonc"

RELEASE = "litellm"
# The plan-Commands canonical --set trio (bitwardenIds.litellm gets a
# sentinel-shaped test value so the render carries no real UUID and no
# OVERRIDE_VIA_* string) plus the AM-19 salt leg and the AM-22 pg+sso legs:
# the ES renders the LITELLM_SALT_KEY/GENERIC_CLIENT_*/(gate-on) pg_password
# entries reading their bitwardenIds keys, so the test render sets ALL FOUR
# (unset ones would carry the chart placeholder sentinel into the manifest —
# AC2's law is a sentinel-free render). The DSN leg rides the root
# database.enabled gate (chart default FALSE, seat TRUE, D38): the canonical
# render is gate-off; gate-on truths are graded with an explicit overlay.
CANONICAL_SETS = [
    "--set", "domain=spencerslab.com",
    "--set", "clusterName=gpu",
    "--set", "bitwardenIds.litellm=test-uuid",
    "--set", "bitwardenIds.litellm_salt_key=test-uuid",
    "--set", "bitwardenIds.litellm_pg=test-uuid",
    "--set", "bitwardenIds.litellm_sso=test-uuid",
]

IMAGE = "ghcr.io/berriai/litellm:1.113.2"  # D9 pin — never latest/main; 1.113.2 since AM-25
# (main's renovate fleet bump d8fa4161c rode the D42a rebase; the shipped tag
# spelling is the BARE renovate form 1.113.2 — upstream publishes bare and
# v-prefixed tags alike, the pin mirrors the shipped string. The source digs
# cited across this suite and the shipped comments are tagged at the prior
# 1.113.0 pin — patch drift within the series, upstream release notes confirm
# no prometheus/validator/health-loop/MCP changes in 1.113.1-2, and the live
# authority for metric/label truth remains the C07 item-15 census).
PORT = 4000
# The cf-178 addressing law moved down a layer: every exposed name resolves.
# The bare `gpu-radiance` release (chart key `radiance`, no lane suffix) is
# matched too — the sim of 2026-12-09 caught the suffix-less host escaping a
# narrower regex.
LANE_HOST_RE = re.compile(r"^http://(gpu-radiance|gpu-radiance-[a-z0-9-]+)\.default\.svc\.cluster\.local:8000/v1$")
PASSTHROUGH_BASE = "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"

# C02 alias contract — suffixes, not full literals: the colon spelling is
# probe-gated (OQ-8) and the hyphen fallback must not need test edits, so the
# separator is always DERIVED from the rendered config (route_sep), never
# hardcoded by a test.
#
# cf-205 groups the authorized set by the chunk that lands it (chunks/C02.md,
# chunks/C03.md, chunks/C07.md). The grouping is not decoration: a census that
# is short by one group must name WHICH chunk owes it, so the wave-window reds
# read as "C07 role×tier rows pending" and never as alias drift.
ROUTE_SUFFIXES_PRE_CF205 = (
    "planning", "research", "explore", "code", "runner", "flash-local",
    "urgent", "low", "large-context", "dense-local",
)
# The grammar's role x difficulty surface (`<role>[-<hard|easy>]`, roles per
# the card's role list) — the matrix of chunks/C02.md.
ROUTE_SUFFIXES_CF205_ROLES = tuple(
    f"{role}{suffix}"
    for role in ("coord", "dev", "test", "review", "deploy", "debug")
    for suffix in ("-easy", "", "-hard")
)
# The five urgency tiers per serving lane (chunks/C03.md, owner ruling D-P13):
# the long-context set reuses the two landed tier names byte-untouched, so only
# the three minted names and the whole -q435 set are new rows here.
ROUTE_SUFFIXES_CF205_TIERS = (
    "interactive", "high", "normal",
    "interactive-q435", "urgent-q435", "high-q435", "normal-q435", "low-q435",
)
# The role×tier composed rows (chunks/C07.md, owner ruling D-P32): the urgency
# leg at each role's BASE difficulty, riding the base row's lane. The minus-rows
# ARE the ruling — coord's base sits on its lane's top rung (the High tier), the
# other five bases sit at Normal/unstamped — so coord omits `-high` and the
# other five omit `-normal`.
ROUTE_SUFFIXES_CF205_ROLE_TIERS = tuple(
    f"{role}-{tier}"
    for role in ("coord", "dev", "test", "review", "deploy", "debug")
    for tier in (("interactive", "urgent", "normal", "low") if role == "coord"
                 else ("interactive", "urgent", "high", "low"))
)
ROUTE_SUFFIXES = (ROUTE_SUFFIXES_PRE_CF205 + ROUTE_SUFFIXES_CF205_ROLES
                  + ROUTE_SUFFIXES_CF205_TIERS + ROUTE_SUFFIXES_CF205_ROLE_TIERS)

# --- cf-205 C01: per-lane reasoning-effort vocabularies (RESEARCH R1 §1) -------
# The words are the radiance template's own accepted set (vendor card + the
# v2.9.0 boot-probe comment, doubly sourced); the vocabularies are DISJOINT, so
# no single word is legal on both live lanes. The C07-12 `/server_info` boot
# receipt is an OWNER probe still owed (D-P19) — which is why only these two
# lanes are graded at all: every other lane's set is unprobed and a guess there
# would red a row that the engine actually accepts. `off` is engine-side
# thinking-off handling (`none`/`minimal`/`off` all read the same), the word a
# client variant carries for "no thinking", never an alias default.
RADIANCE_LANE_BY_HOST = {
    "gpu-radiance-long-context": "long-context",
    "gpu-radiance-q435": "q435",
}
EFFORT_VOCABULARY = {
    "long-context": ("low", "medium", "xhigh"),
    "q435": ("low", "high", "xhigh"),
}
# What the lane answers when the client sends nothing (R1 §1) — the reason the
# matrix's "default" cells OMIT the key instead of spelling it (D-P11).
EFFORT_LANE_DEFAULT = {"long-context": "xhigh", "q435": "high"}
EFFORT_OFF_WORD = "off"
# C02 passthrough rows named in the chunk itself (everything else in the
# passthrough group is derived from the catalog — vision `:caption`/`:tags`
# rows are read, never recalled).
PASSTHROUGH_NAMED = (
    "whisper-large-v3",
    "qwen3.8-flash-next-strata-q4",
    "qwen3.8-27b-q4", "qwen3.8-27b-q6", "qwen3.8-27b-q8", "qwen3.8-27b-q8-1m",
    "qwen3.6-35b-a3b-q8",
)
# whisper is audio_transcription, not a chat deployment (RESEARCH Q7/S52) —
# excluded from the 7200 chat-timeout arm only.
NON_CHAT_NAMES = {"whisper-large-v3"}


# ---------------------------------------------------------------------------
# Environment gating — skip ONLY on a missing environment (helm binary); a
# missing chart is implementation-missing and must FAIL LOUD naming C01
# (AGENTS.md: helm off PATH silently mass-skips — the suites guard the PATH
# recipe instead of trusting it).
# ---------------------------------------------------------------------------


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


def chart_landed() -> bool:
    return (CHART_DIR / "Chart.yaml").is_file()


def require_chart(chunk: str) -> None:
    assert chart_landed(), (
        f"charts/litellm/Chart.yaml is absent — the {chunk} implementation has not landed yet "
        "(designed-red: agent-test authored these contracts before dev; run the chunk first)"
    )


def deps_ready() -> tuple[bool, str]:
    if not list(CHART_DIR.glob("charts/app-template-*.tgz")):
        return False, "app-template dependency missing (run: helm dependency update charts/litellm)"
    return True, ""


# ---------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------


def _render_raw(extra_sets: tuple[str, ...] = (), release: str = RELEASE,
                overlay: dict | None = None, overlay_json: str = "") -> str:
    """One helm render. `overlay` is an extra -f values file (planted
    falsifiers); `overlay_json` carries extra trailing argv (JSON list) for
    callers that need raw --set passthrough."""
    import tempfile

    cmd = ["helm", "template", release, str(CHART_DIR), *CANONICAL_SETS]
    cmd += [s for pair in zip(["--set"] * len(extra_sets), extra_sets) for s in pair]
    with tempfile.TemporaryDirectory(prefix="airouter-test-") as tmp:
        if overlay is not None:
            ov = Path(tmp) / "overlay.yaml"
            ov.write_text(yaml.safe_dump(overlay))
            cmd += ["-f", str(ov)]
        if overlay_json:
            cmd += json.loads(overlay_json)
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        if out.returncode != 0:
            raise AssertionError(f"helm template failed (rc={out.returncode}):\n{out.stderr[-3000:]}")
        return out.stdout


@functools.lru_cache(maxsize=None)
def _render_cached(extra_sets: tuple[str, ...], release: str, overlay_json: str) -> tuple:
    raw = _render_raw(extra_sets=extra_sets, release=release, overlay_json=overlay_json)
    docs = [d for d in yaml.safe_load_all(raw) if d]
    return tuple(_freeze(d) for d in docs), raw


def _freeze(obj):
    if isinstance(obj, dict):
        return {k: _freeze(v) for k, v in obj.items()}
    if isinstance(obj, list):
        return tuple(_freeze(v) for v in obj)
    return obj


def _thaw(obj):
    if isinstance(obj, dict):
        return {k: _thaw(v) for k, v in obj.items()}
    if isinstance(obj, (list, tuple)):
        return [_thaw(v) for v in obj]
    return obj


def render_raw(extra_sets: tuple[str, ...] = (), release: str = RELEASE) -> str:
    return _render_raw(extra_sets=extra_sets, release=release)


def render_docs(extra_sets: tuple[str, ...] = (), release: str = RELEASE) -> list[dict]:
    docs, _ = _render_cached(tuple(extra_sets), release, "")
    return _thaw(list(docs))


def render_docs_overlay(overlay: dict) -> list[dict]:
    """Canonical render with an extra -f values overlay (planted falsifiers on
    the VALUES side, e.g. `{"config": <mutated model_list>}`)."""
    raw = _render_raw(overlay=overlay)
    return [d for d in yaml.safe_load_all(raw) if d]


def find_kind(docs: list[dict], kind: str) -> list[dict]:
    return [d for d in docs if d.get("kind") == kind]


def one_kind(docs: list[dict], kind: str, chunk: str = "C01") -> dict:
    got = find_kind(docs, kind)
    assert len(got) == 1, f"expected exactly one {kind}, got {len(got)} ({chunk})"
    return got[0]


def deployment(docs: list[dict]) -> dict:
    return one_kind(docs, "Deployment")


def main_container(dep: dict) -> dict:
    ctrs = dep["spec"]["template"]["spec"]["containers"]
    assert len(ctrs) == 1, f"litellm ships exactly one container, got {len(ctrs)}"
    return ctrs[0]


def pod_annotations(dep: dict) -> dict:
    return (dep["spec"]["template"].get("metadata") or {}).get("annotations") or {}


def rendered_config(extra_sets: tuple[str, ...] = ()) -> dict:
    """Parse the ConfigMap data config.yaml (the LiteLLM front's whole config
    surface). Lookup is by the data KEY, not a name literal: the ConfigMap's
    metadata name is the dev's template choice; the contract is that exactly
    one ConfigMap carries config.yaml."""
    docs = render_docs(extra_sets=extra_sets)
    cms = [d for d in find_kind(docs, "ConfigMap") if "config.yaml" in (d.get("data") or {})]
    assert len(cms) == 1, (
        f"expected exactly one ConfigMap with a config.yaml key, got {len(cms)} "
        "(C01 templates/configmap-litellm.yaml renders .Values.config to data.config.yaml)"
    )
    cfg = yaml.safe_load(cms[0]["data"]["config.yaml"])
    assert isinstance(cfg, dict), "rendered config.yaml does not parse as a YAML mapping"
    return cfg


def chart_values() -> dict:
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


# ---------------------------------------------------------------------------
# Config-shape readers (pure functions over the parsed config, so every
# checker can be proven to fire against an in-memory fabrication)
# ---------------------------------------------------------------------------


def model_list(cfg: dict) -> list[dict]:
    ml = cfg.get("model_list")
    assert isinstance(ml, list) and ml, "config has no non-empty model_list (C02 not landed?)"
    return ml


def route_sep(cfg: dict) -> str | None:
    """Separator used by the route alias surface (":" or "-"), DERIVED from
    the rendered config — the OQ-8 probe gate may flip the spelling and these
    suites must follow the config, not the prose. None = no route surface."""
    seps = {m.group(1) for e in model_list(cfg)
            if (m := re.match(r"^route([:-])[a-z0-9-]+$", str(e.get("model_name", ""))))}
    assert len(seps) <= 1, f"mixed route alias separators {seps} — half a sweep landed"
    return seps.pop() if seps else None


def route_alias_entries(cfg: dict) -> dict[str, dict]:
    """suffix -> model_list entry for every route alias."""
    sep = route_sep(cfg)
    if not sep:
        return {}
    out = {}
    for e in model_list(cfg):
        m = re.match(rf"^route{re.escape(sep)}([a-z0-9-]+)$", str(e.get("model_name", "")))
        if m:
            out[m.group(1)] = e
    return out


def lane_entries(cfg: dict) -> dict[str, dict]:
    """model_name -> entry for the lane-* radiance deployments."""
    out = {}
    for e in model_list(cfg):
        p = (e.get("litellm_params") or {})
        if LANE_HOST_RE.match(str(p.get("api_base", ""))):
            out[str(e.get("model_name"))] = e
    return out


def is_passthrough(entry: dict) -> bool:
    return str((entry.get("litellm_params") or {}).get("api_base", "")) == PASSTHROUGH_BASE


def lane_host(api_base) -> str | None:
    """The service host of a radiance lane URL, or None (passthrough/other).
    Exact-segment match on purpose: a substring test on `gpu-radiance-q435`
    would also claim the resting `-tp2` sibling, whose vocabulary is unprobed."""
    m = re.match(r"^http://([a-z0-9-]+)\.default\.svc\.cluster\.local:8000/v1$", str(api_base or ""))
    return m.group(1) if m else None


def effort_lane(api_base) -> str | None:
    """The effort-vocabulary lane of an api_base (cf-205 C01). None means the
    lane is UNPROBED — the caller reports it, never grades it."""
    host = lane_host(api_base)
    return RADIANCE_LANE_BY_HOST.get(host) if host else None


def variant_words(lane: str) -> tuple[str, ...]:
    """The client-side variant word set of a lane: its settable efforts plus the
    engine-side off word (cf-205 C04, RESEARCH R1 §1)."""
    return EFFORT_VOCABULARY[lane] + (EFFORT_OFF_WORD,)


def num(x, default=0):
    """Numeric coercion for config thresholds — a null or stray string must
    read as the default (and fail its threshold loudly), never TypeError the
    suite past the point where a red names the chunk."""
    return x if isinstance(x, (int, float)) and not isinstance(x, bool) else default


def passthrough_entries(cfg: dict) -> dict[str, dict]:
    return {str(e["model_name"]): e for e in model_list(cfg) if is_passthrough(e)}


def engine_id(entry: dict) -> str:
    return str((entry.get("litellm_params") or {}).get("model", "")).split("/")[-1]


def group_names(cfg: dict) -> list[str]:
    return [str(e.get("model_name")) for e in model_list(cfg)]


def alias_map(cfg: dict) -> dict:
    return ((cfg.get("router_settings") or {}).get("model_group_alias") or {})


def exposed_surface(cfg: dict) -> dict[str, list[str]]:
    """Every name LiteLLM lists on /v1/models -> list of providers/sources.
    cf-178 law: a bare name carried twice has NO clean route (the router
    resolves the FIRST match kind, D13/EXPLORE §9), so this is the uniqueness
    surface: model_name groups ∪ model_group_alias keys."""
    out: dict[str, list[str]] = {}
    for e in model_list(cfg):
        out.setdefault(str(e.get("model_name")), []).append("model_name")
    for key in alias_map(cfg):
        out.setdefault(str(key), []).append("model_group_alias")
    return out


def duplicate_exposed(cfg: dict) -> dict[str, list[str]]:
    return {k: v for k, v in exposed_surface(cfg).items() if len(v) > 1}


def walk_keys(obj, path="$"):
    """Yield (path, key, value) for every mapping key in a parsed tree."""
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield f"{path}.{k}", str(k), v
            yield from walk_keys(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from walk_keys(v, f"{path}[{i}]")


def normalize_fallbacks(rs: dict) -> dict[str, list[str]]:
    """router_settings.context_window_fallbacks accepted shapes (RESEARCH
    Q5/S14): a list of single-key maps [{group: [targets]}] or a map of lists.
    Anything else is a shape error (returned under a __shape__ key)."""
    raw = rs.get("context_window_fallbacks")
    if raw is None:
        return {}
    out: dict[str, list[str]] = {}
    if isinstance(raw, dict):
        pairs = [(k, v) for k, v in raw.items()]
    elif isinstance(raw, list):
        pairs = []
        seen = set()
        for item in raw:
            if not isinstance(item, dict) or len(item) != 1:
                return {"__shape__": [f"entry {item!r} is not a single-key mapping"]}
            (k, v), = item.items()
            if str(k) in seen:
                # two entries for one source is ambiguous (precedence unclear),
                # and dict-merging here would silently drop the earlier hop
                return {"__shape__": [f"duplicate chain source {k!r} — one entry per source"]}
            seen.add(str(k))
            pairs.append((k, v))
    else:
        return {"__shape__": [f"context_window_fallbacks is {type(raw).__name__}"]}
    for k, v in pairs:
        if not isinstance(v, list):
            return {"__shape__": [f"targets for {k} are not a list"]}
        out[str(k)] = [str(t) for t in v]
    return out


def rung_of_group(cfg: dict, group: str) -> int | None:
    """Declared context rung of a chat group = its deployments' max_input_tokens
    (must be internally consistent; inconsistency surfaces in the rung
    checker, here the first value stands)."""
    rungs = set()
    for e in model_list(cfg):
        if str(e.get("model_name")) == group:
            mi = e.get("model_info") or {}
            rungs.add(mi.get("max_input_tokens"))
    if not rungs or rungs == {None}:
        return None
    assert len(rungs) == 1, f"group {group} declares conflicting rungs {rungs}"
    return int(next(iter(rungs)))


# ---------------------------------------------------------------------------
# Catalog reader (D16 source of truth — rungs and lane ids are READ from the
# live catalog, never from chunk prose)
# ---------------------------------------------------------------------------


def strip_jsonc(text: str) -> str:
    """Drop // and /* */ comments outside string literals — the catalog is
    strict JSON once comments go (its own vllm note documents that shape)."""
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            out.append(c)
            i += 1
            while i < n:
                out.append(text[i])
                if text[i] == "\\":
                    out.append(text[i + 1])
                    i += 2
                    continue
                if text[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            while i < n and text[i] != "\n":
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            i += 2
            while i + 1 < n and not (text[i] == "*" and text[i + 1] == "/"):
                i += 1
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


@functools.lru_cache(maxsize=1)
def catalog_gpu_models() -> dict:
    doc = json.loads(strip_jsonc(CATALOG.read_text()))
    provs = doc.get("providers") or doc.get("providerMetas")
    assert provs and "gpu-ai" in provs, "catalog has no gpu-ai provider — reader broken, not a red"
    return provs["gpu-ai"].get("models") or {}


def catalog_trio_table() -> dict[str, dict[str, int]]:
    """modelID -> {row_key: priority} for every live body.priority row (D16:
    the 8 trios stay through the transition; the count itself is a C04
    preservation fact)."""
    trios: dict[str, dict[str, int]] = {}
    for key, row in catalog_gpu_models().items():
        body = row.get("body") or {}
        if isinstance(body, dict) and isinstance(body.get("priority"), int):
            trios.setdefault(str(row["modelID"]), {})[key] = body["priority"]
    return trios


def lane_context_rungs() -> dict[str, int]:
    """engine wire id -> declared limit.context (the rung EXPLORE §4 table
    records and C02's model_info.max_input_tokens must mirror)."""
    out = {}
    for mid, rows in catalog_trio_table().items():
        contexts = {(((catalog_gpu_models().get(k) or {}).get("limit") or {}).get("context"))
                    for k in rows}
        assert len(contexts) == 1 and None not in contexts, f"trio {mid} rows disagree on limit.context"
        out[mid] = int(next(iter(contexts)))
    return out


def vision_catalog_ids() -> list[str]:
    return sorted(k for k, v in catalog_gpu_models().items()
                  if re.search(r":(caption|tags)$", str(v.get("modelID", ""))))


def catalog_route_rows() -> dict[str, dict]:
    """key -> row for every `route:*` catalog row (cf-205: the surface the
    parity and variant arms grade; modelID==key is c1's law, not re-checked)."""
    return {k: v for k, v in catalog_gpu_models().items()
            if str(v.get("modelID", "")).startswith("route")}


def lane_top_rungs() -> dict[str, int]:
    """lane -> the lane's top engine rung, READ live as its catalog trio's
    `-urgent` rung (cf-205 D-P3: the urgency tiers collapse onto exactly this
    rung, so a tier value is never recalled — a ladder re-ruling moves the
    catalog first and the tier arms follow or red on the disagreement)."""
    trios = catalog_trio_table()
    out: dict[str, int] = {}
    for lane, model_id in (("long-context", "qwen3.8-flash-next-radiance-long-context"),
                           ("q435", "qwen4-35b-radiance")):
        rows = trios.get(model_id) or {}
        urgent = f"{model_id}-urgent"
        assert urgent in rows, (
            f"catalog trio {model_id} carries no {urgent} row — the lane top rung cannot be "
            "read live (tests/litellm-catalog c3 pins the nine trios; a trio move is a ladder "
            "re-ruling, an owner act, and this suite's tier snapshots re-pin in the same breath)"
        )
        out[lane] = int(rows[urgent])
    return out

