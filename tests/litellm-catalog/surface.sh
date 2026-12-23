#!/usr/bin/env bash
# cf-179 C04 — client-catalog surface: the route:* alias rows are provisioned
# ADDITIVE over the llama-swap-era catalog (chunks/C04.md Tests + AC1-AC5).
# The arbiter is parity with the RENDERED litellm config (AM-17: charts/litellm;
# the public host name ai-router is unchanged), and the alias
# NAMES ride the config surface (OQ-8 colon probe gate: a hyphen fallback must
# not need test edits, so no arm hardcodes the separator — it compares the
# derived sets).
#
# Designed-red until C02+C04 land (c1/c2: no config surface / no alias rows).
# c3/c4/c5 are the PRESERVATION arms — green now, must stay green (D16 + the
# AM-15 era re-freeze 2026-12-10: the 9 body.priority trios — main #213's
# ninth seat radiance-q435-tp2 entered the base via the owner-ruled cf-179
# rebase onto origin/main c31bcd99b, and cf-179 mirrored the lane in
# charts/ai-router at 6ea268ccb; the pre-rebase era pinned 8 trios / 24 rows,
# the ADD-only law is unchanged), the vision/whisper rows, the commented vllm
# trio and the llama.spencerslab.com baseURL all survive this run; trio
# DELETION is transition-card T1 scope).
#
# Run from the repo root:
#   bash tests/litellm-catalog/surface.sh              # c1..c5, fail-fast (default)
#   bash tests/litellm-catalog/surface.sh c1 c3        # subset
#   bash tests/litellm-catalog/surface.sh --keep-going # all wanted arms, then a
#                                                      # c1..c5 matrix + one exit
# --keep-going (C02 review carry): runs every wanted arm even after one fails,
# then prints MATRIX: c1=.. c2=.. .. and exits 1 if any arm failed. Default
# mode is byte-identical for existing callers: first FAIL prints and the suite
# exits 1 without touching later arms (each arm runs in a subshell, so the
# fail() exit semantics are unchanged).
set -euo pipefail
export PATH=$HOME/.local/bin:$PATH

cd "$(git rev-parse --show-toplevel)"

CAT=".opencode/opencode.jsonc"

checks=0
KEEP_GOING=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
for a in "$@"; do
  lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
  case "$lc" in
    --keep-going|keep-going|kg) KEEP_GOING=1 ;;
    c[1-5]) WANT["$lc"]=1 ;;
    *) fail "unknown check id '$a' (expected C1..C5 or --keep-going)" ;;
  esac
done
# No explicit ids (bare run or --keep-going alone) means all five arms.
if [ "${#WANT[@]}" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["c$i"]=1; done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$CAT" ] || fail "precondition: $CAT missing"
command -v helm >/dev/null 2>&1 || fail "this suite needs helm (export PATH=$HOME/.local/bin:$PATH; the parity arbiter is a render)"

WORK=$(mktemp -d /tmp/opencode/litellm-catalog.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- shared module: jsonc reader + canonical config renderer ----------------------
cat >"$WORK/lib.py" <<'PY'
import json, re, subprocess, sys
from pathlib import Path

ROOT = Path(subprocess.run(["git", "rev-parse", "--show-toplevel"],
                           capture_output=True, text=True).stdout.strip())

def strip_jsonc(text):
    """// and /* */ comments outside string literals — the catalog is strict
    JSON once comments go (its own vllm dangling-comma note documents that)."""
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            out.append(c); i += 1
            while i < n:
                out.append(text[i])
                if text[i] == "\\":
                    out.append(text[i + 1]); i += 2; continue
                if text[i] == '"':
                    i += 1; break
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
        out.append(c); i += 1
    return "".join(out)

def load_catalog(path=None):
    return json.loads(strip_jsonc(Path(path or ROOT / ".opencode/opencode.jsonc").read_text()))

def gpu(path=None):
    doc = load_catalog(path)
    provs = doc.get("providers") or doc.get("providerMetas") or {}
    g = provs.get("gpu-ai") or {}
    return g

def all_models(path=None):
    """UNION of every provider's models map. Authored by the cf-205 C15 test
    wave (2026-12-14, owner rulings D-P46/D-P47, chunks/C15.md Tests-2): the T1
    flip PROVIDER-MOVES the 83 llama-swap-only picks into the keyless `gpu-llama`
    provider, so a gpu-ai-scoped survival check would phantom-red rows that are
    byte-present. Reads here are SURVIVAL arms (vision :caption/:tags, whisper,
    the commented-vllm absence), which are whole-catalog laws — the union is
    what they always meant to grade. Global id uniqueness is asserted, the
    D-P47 'move, not a copy' law; era-wise the union reads IDENTICALLY pre-flip
    (one provider), so this is an era-tolerant re-scope, not a designed-red."""
    doc = load_catalog(path)
    provs = doc.get("providers") or doc.get("providerMetas") or {}
    # [AD-437 REWORK ruled exception, dated 2026-12-21 (DECISIONS REWORK replan):
    # qwen3-embedding-0.6b registers in BOTH providers — the owner-floor gpu-ai
    # row (C11 verbatim ingest, modelID==the live model GROUP name) beside the
    # Q9 keep-list row. Named per ruling; every other id keeps D-P47's teeth.]
    dual_registered = {"qwen3-embedding-0.6b"}
    merged = {}
    for pname, p in provs.items():
        for k, v in ((p or {}).get("models") or {}).items():
            if k in merged and k not in dual_registered:
                raise SystemExit(f"id {k} registered in two providers — D-P47 makes catalog ids globally unique "
                                 "(the C15 move never copies a row)")
            merged.setdefault(k, v)
    return merged

def render_config():
    """Canonical litellm render -> parsed LiteLLM config (plan Commands;
    AM-17 rename era: chart charts/litellm, release litellm — the parity
    arbiter identity follows the chart, the PUBLIC host name stays ai-router).
    None = chart not landed (caller decides red vs tooth-skip)."""
    chart = ROOT / "charts/litellm"
    if not (chart / "Chart.yaml").is_file():
        return None
    cmd = ["helm", "template", "litellm", str(chart),
           "--set", "domain=spencerslab.com", "--set", "clusterName=gpu",
           "--set", "bitwardenIds.litellm=test-uuid"]
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    if out.returncode != 0:
        raise SystemExit(f"the litellm render failed — helm dependency update {chart}? {out.stderr.splitlines()[:3]}")
    import yaml
    for d in yaml.safe_load_all(out.stdout):
        if d and d.get("kind") == "ConfigMap" and "config.yaml" in (d.get("data") or {}):
            return yaml.safe_load(d["data"]["config.yaml"])
    raise SystemExit("no ConfigMap carries config.yaml (C01 templates/configmap-litellm.yaml missing)")

SEP_RE = re.compile(r"^route([:-])[a-z0-9-]+$")

# cf-205 C09→C10 window classifier (owner ruling D-P34, chunks/C09.md AC5):
# C09 restructures the CHART to the 70-row grammar and C10 lands the catalog
# side — between the chunks, the c1/c2 set/rung deltas are designed-red and
# must self-name C10, while foreign keys in a diff keep the bare drift reading
# (the window never covers drift). The ledger mirrors the V3 tuples of
# charts/litellm/tests/airouter_testlib.py — this suite is self-contained by
# house style, and test_c09_keep_remove_add_ledger grades the tuples
# themselves against this same ledger shape.
# AD-296 C01 (2026-12-17, Q11): the review base renamed to review-full IN PLACE —
# the ledger mirrors airouter_testlib's ROUTE_ROLES + ROUTE_RETIRED_AD296_V3.
V3_ROLES = ("coord", "explore", "research", "plan", "test", "code",
            "dev", "review-full", "deploy", "debug")
V3_VARIANTS = ("", "-low", "-high", "-urgent", "-interactive", "-hard", "-easy")
V3_GRAMMAR = {f"{r}{v}" for r in V3_ROLES for v in V3_VARIANTS}
V3_RETIRED = {"planning", "flash-local", "dense-local", "runner", "urgent", "low", "large-context",
              "interactive", "high", "normal", "interactive-q435", "urgent-q435", "high-q435",
              "normal-q435", "low-q435", "coord-normal",
              # AD-296 C01 (Q11, 2026-12-17): the seven renamed review keys retire.
              "review", "review-low", "review-high", "review-urgent",
              "review-interactive", "review-hard", "review-easy"}


def window_suffix(keys):
    """'' when the diff holds no window keys; else the C10 label + the windowed
    keys, plus a named off-ledger remainder if any (drift never borrows the
    window's cover)."""
    win, drift = [], []
    for k in sorted(str(x) for x in keys):
        suffix = re.sub(r"^route[:-]", "", k)
        (win if suffix in V3_RETIRED or suffix in V3_GRAMMAR else drift).append(k)
    note = ""
    if win:
        note = (" — DESIGNED window red naming C10 (D-P34 order: C09 lands the grammar rows, C10 "
                f"lands the catalog twins and deletes the retired picks): {win}")
    if drift:
        note += f"; off-ledger rows stay a plain red: {drift}"
    return note


def surface(cfg):
    names = {str(e.get("model_name")) for e in (cfg.get("model_list") or [])}
    alias = {str(a) for a in ((cfg.get("router_settings") or {}).get("model_group_alias") or {})}
    return names | alias

def route_names(cfg):
    names = {n for n in surface(cfg) if SEP_RE.match(n)}
    seps = {SEP_RE.match(n).group(1) for n in names}
    if len(seps) > 1:
        raise SystemExit(f"mixed route separators {seps} — half an OQ-8 sweep landed")
    return names

def parity(models, cfg):
    """(cat_routes, cfg_routes) set compare — returns (missing, extra, both)."""
    cat_routes = {k for k, v in models.items() if str(v.get("modelID", "")).startswith("route")}
    cfg_routes = route_names(cfg)
    return sorted(cat_routes - cfg_routes), sorted(cfg_routes - cat_routes), (cat_routes, cfg_routes)


def alias_targets(cfg):
    """model_group_alias key -> target group name (string or {model:...} form)."""
    out = {}
    for a, v in ((cfg.get("router_settings") or {}).get("model_group_alias") or {}).items():
        out[str(a)] = str(v.get("model") if isinstance(v, dict) else v)
    return out


def rung_mismatches(models, cfg):
    """The c2 rule: every route row's limit.context equals the rendered
    max_input_tokens of its alias. Shared by the arm AND its falsifiers so a
    tooth can never drift from the rule it grades (the cf-178 R1 locality
    precedent — a control that re-implements its arm can go blind).
    [AD-437 ROUND-3 C16 + RQ8, dated 2026-12-22: the rung is read OFF THE
    GROUP directly — RQ8 (DECISIONS :59) dropped the F4 alias layer, so the
    alias walk retired; what STAYS is the C16 law that an unresolvable route
    pick is a GRADED red, never a silent skip (the F1 hole). The alias target
    remains the second reading branch so the predicate is era-tolerant, the
    door order just flipped.]"""
    runks = {}
    for e in cfg.get("model_list") or []:
        name = str(e.get("model_name"))
        rung = (e.get("model_info") or {}).get("max_input_tokens")
        if name in runks and runks[name] != rung:
            return [f"CONFIG-RUNG: group {name} declares conflicting rungs {runks[name]} != {rung}"]
        runks[name] = rung
    targets = alias_targets(cfg)
    bad = []
    for k, row in models.items():
        if not str(row.get("modelID", "")).startswith("route"):
            continue
        got = (row.get("limit") or {}).get("context")
        want = runks.get(k) or runks.get(targets.get(k, ""))
        if want is None:
            bad.append(f"{k}: no rendered group carries the rung "
                       f"(name nor alias target {targets.get(k, k)!r} resolves to a model_list row)"
                       f"{window_suffix([k])}")
        elif got != want:
            bad.append(f"{k}: limit.context {got} != rendered max_input_tokens {want}")
    return bad
PY

# --- arm bodies (run in subshells; fail() ends the ARM, the dispatcher decides
#     whether the SUITE ends too — that is all --keep-going changes) -------------

arm_c1() {
  python3 - "$WORK/lib.py" <<'PY' || fail "c1 (AC1): the catalog route rows do not equal the rendered route alias surface (reason above)"
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
g = lib.gpu()
models = g.get("models") or {}
cat_routes = {k for k, v in models.items() if str(v.get("modelID", "")).startswith("route")}
if not cat_routes:
    raise SystemExit("CAT-ABSENT: no route:* rows in .opencode/opencode.jsonc (C04 not landed)")
cfg = lib.render_config()
if cfg is None:
    raise SystemExit("CHART-ABSENT: charts/litellm not rendered — parity has no arbiter (C01/C02 not landed, AM-17 rename era)")
missing, extra, _ = lib.parity(models, cfg)
if missing:
    raise SystemExit(f"CAT-BOGUS: catalog route rows absent from the rendered surface (model_name ∪ model_group_alias): {missing}"
                     + lib.window_suffix(missing))
if extra:
    raise SystemExit(f"CAT-INCOMPLETE: rendered route aliases with no catalog row (rows are built FROM the config): {extra}"
                     + lib.window_suffix(extra))
bad = [k for k in cat_routes if models[k].get("modelID") != k or not models[k].get("name")]
if bad:
    raise SystemExit(f"CAT-SHAPE: route rows missing modelID==key or name: {bad}")
print(f"c1-ok {len(cat_routes)} rows")
PY
  if python3 - "$CAT" "$WORK/cat-bogus.json" "$WORK/lib.py" <<'PY'
import sys, json
sys.path.insert(0, sys.argv[3].rsplit("/", 1)[0])
import lib
doc = lib.load_catalog(sys.argv[1])
models = (doc.get("providers") or doc.get("providerMetas") or {})["gpu-ai"]["models"]
models["route:bogus"] = {"modelID": "route:bogus", "name": "planted falsifier", "limit": {"context": 262144}}
open(sys.argv[2], "w").write(json.dumps(doc))
PY
  then
    verdict=$(python3 - "$WORK/lib.py" "$WORK/cat-bogus.json" <<'PY'
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
doc = lib.load_catalog(sys.argv[2])
models = (doc.get("providers") or doc.get("providerMetas") or {})["gpu-ai"]["models"]
cfg = lib.render_config()
if cfg is None:
    print("NOARB"); raise SystemExit(0)
missing, _, _ = lib.parity(models, cfg)
print("CAUGHT" if "route:bogus" in missing else "ESCAPED")
PY
)
    case "$verdict" in
      ESCAPED) fail "c1 teeth: the planted route:bogus escaped the parity arm — vacuous" ;;
      CAUGHT)  ok "c1 teeth: the planted route:bogus reddens the parity arm" ;;
      *)       skip "c1 teeth: parity arbiter not landed (C01/C02 pending) — the main arm above is already red" ;;
    esac
  else
    fail "c1 teeth harness: could not build the bogus-catalog copy"
  fi
  ok "c1: catalog route rows == rendered route alias surface, set-compared with the separator DERIVED from the config (OQ-8 sweep-safe); planted route:bogus control proven able to fire (AC1)"
}

arm_c2() {
  python3 - "$WORK/lib.py" <<'PY' || fail "c2 (AC2): route-row limit.context disagrees with the rendered max_input_tokens (reason above)"
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
models = (lib.gpu()).get("models") or {}
cat_routes = {k: v for k, v in models.items() if str(v.get("modelID", "")).startswith("route")}
if not cat_routes:
    raise SystemExit("CAT-ABSENT: no route rows yet (C04 not landed)")
cfg = lib.render_config()
if cfg is None:
    raise SystemExit("CHART-ABSENT: no arbiter (C01 not landed)")
bad = lib.rung_mismatches(cat_routes, cfg)
if bad:
    raise SystemExit("RUNG-MISMATCH: " + "; ".join(bad))
print("c2-ok")
PY
  if python3 - "$CAT" "$WORK/cat-wrongctx.json" "$WORK/lib.py" <<'PY'
import sys, json
sys.path.insert(0, sys.argv[3].rsplit("/", 1)[0])
import lib
doc = lib.load_catalog(sys.argv[1])
models = (doc.get("providers") or doc.get("providerMetas") or {})["gpu-ai"]["models"]
# [AD-437 C16: the victim rides a name class present in every era (planning
# retired with the C10 grammar; coord is a base row since D-P13).]
target = next((k for k in models if str(models[k].get("modelID", "")).startswith("route") and k.endswith(":coord")), None)
if target is None:
    raise SystemExit(1)  # nothing to plant until C04 lands
models[target].setdefault("limit", {})["context"] = 262144
open(sys.argv[2], "w").write(json.dumps(doc))
PY
  then
    verdict=$(python3 - "$WORK/lib.py" "$WORK/cat-wrongctx.json" <<'PY'
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
doc = lib.load_catalog(sys.argv[2])
models = (doc.get("providers") or doc.get("providerMetas") or {})["gpu-ai"]["models"]
cfg = lib.render_config()
if cfg is None:
    print("NOARB"); raise SystemExit(0)
print("CAUGHT" if lib.rung_mismatches(models, cfg) else "ESCAPED")
PY
)
    case "$verdict" in
      ESCAPED) fail "c2 teeth: a planted 262144 on the coord row escaped the rung cross-check — vacuous" ;;
      CAUGHT)  ok "c2 teeth: the planted wrong limit.context reddens the cross-check" ;;
      *)       skip "c2 teeth: arbiter not landed (C01/C02 pending) — the main arm above is already red" ;;
    esac
  else
    skip "c2 teeth: no coord route twin to plant yet — the main c1/c2 arms are already red (C04 pending)"
  fi
  # cf-205 falsifier (chunks/C02.md Tests "Catalog shape ... add the falsifier
  # if the harness lacks one for q435-rung rows"): the tooth above sits on a
  # 524288 row, so a reader that only understood the long-context rung would
  # still have printed CAUGHT. Plant a wrong context on a route row whose
  # RENDERED rung is the q435 1048576 and re-run the shipped predicate.
  if python3 - "$CAT" "$WORK/cat-q435ctx.json" "$WORK/q435target" "$WORK/lib.py" <<'PY' >/dev/null
import sys, json
sys.path.insert(0, sys.argv[4].rsplit("/", 1)[0])
import lib
doc = lib.load_catalog(sys.argv[1])
models = (doc.get("providers") or doc.get("providerMetas") or {})["gpu-ai"]["models"]
cfg = lib.render_config()
if cfg is None:
    raise SystemExit(1)
rungs = {str(e.get("model_name")): (e.get("model_info") or {}).get("max_input_tokens")
         for e in cfg.get("model_list") or []}
# [AD-437 C16, dated: the rung read resolves through the alias front post-F4.]
targets = lib.alias_targets(cfg)
def eff_rung(k):
    return rungs.get(targets.get(k, k))
target = next((k for k, v in models.items()
               if str(v.get("modelID", "")).startswith("route") and eff_rung(k) == 1048576), None)
if target is None:
    raise SystemExit(1)  # no q435-rung route alias in the render yet
models[target].setdefault("limit", {})["context"] = 524288
open(sys.argv[2], "w").write(json.dumps(doc))
open(sys.argv[3], "w").write(target)
PY
  then
    verdict=$(python3 - "$WORK/lib.py" "$WORK/cat-q435ctx.json" "$WORK/q435target" <<'PY'
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
doc = lib.load_catalog(sys.argv[2])
models = (doc.get("providers") or doc.get("providerMetas") or {})["gpu-ai"]["models"]
cfg = lib.render_config()
if cfg is None:
    print("NOARB"); raise SystemExit(0)
target = open(sys.argv[3]).read().strip()
hits = [b for b in lib.rung_mismatches(models, cfg) if b.startswith(target + ":")]
print("CAUGHT" if hits else "ESCAPED")
PY
)
    case "$verdict" in
      ESCAPED) fail "c2 teeth: a planted 524288 on the q435-rung route row escaped the rung cross-check — vacuous" ;;
      CAUGHT)  ok "c2 teeth: the planted wrong limit.context on a q435-rung (1048576) route row reddens the cross-check" ;;
      *)       skip "c2 teeth: q435-rung arbiter not landed — the main arm above is already red" ;;
    esac
  else
    skip "c2 teeth: no q435-rung route row to plant yet (the cf-205 matrix rows have not landed)"
  fi
  ok "c2: every route row's limit.context equals the rendered max_input_tokens of its alias (524288/262144/1048576 as applicable) (AC2)"
}

arm_c3() {
  python3 - "$WORK/lib.py" <<'PY' || fail "c3 (AC3/D16 re-pinned AD-437): a preserved catalog surface moved — the four surviving trios are the card's KEEP set (reason above)"
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
# cf-205 C15 era re-scope (2026-12-14, D-P46/D-P47, chunks/C15.md Tests-2): the
# survival arms read the PROVIDER UNION. [AD-437 c3 re-freeze, dated: the
# census is RE-MOVED by the card's drops — the four surviving trios' 12 rows
# are the union's body.priority set, and no moved row carries body.priority,
# so the census reads identically either scope — the union read just makes the
# note true by construction (the gpu-llama keep-list carries none). The vision
# :caption/:tags rows left the union with the C04 prune; whisper-large-v3 and
# the vllm-absence bar are whole-catalog survival laws.]
models = lib.all_models()
body_rows = {k: v["body"]["priority"] for k, v in models.items()
             if isinstance(v.get("body"), dict) and isinstance(v.get("body").get("priority"), int)}
trios = {}
for k, p in body_rows.items():
    trios.setdefault(models[k]["modelID"], {})[k] = p
# Ruled ladder snapshot. [AD-437 c3 re-freeze, dated: the card's drops retired
# seven trios with their families — the snapshot reads the FOUR shipped trios
# (flash-TP1 7/3/2, the ex-long-context TP2 3/0/0, the Swift PAIR 1/0/0 both,
# the mirror precedent). The census moves 33 rows / 11 trios -> 12 / 4.]
SNAPSHOT = {
    "qwen3.8-flash-next-tp1":            {"base": 3, "urgent": 7, "low": 2},
    "qwen3.8-flash-next-tp2":            {"base": 0, "urgent": 3, "low": 0},
    "swift-qwen4-35b-tp1":               {"base": 0, "urgent": 1, "low": 0},
    "swift-qwen4-35b-tp2":               {"base": 0, "urgent": 1, "low": 0},
}
errs = []
if len(body_rows) != 12 or len(trios) != 4:
    errs.append(f"body.priority census moved: {len(body_rows)} rows / {len(trios)} modelIDs, want 12/4 (AD-437 re-anchor: the four surviving trios)")
for mid, snap in SNAPSHOT.items():
    rows = trios.get(mid)
    if rows is None:
        errs.append(f"trio {mid} vanished"); continue
    base = [k for k in rows if k == mid]
    urg = [k for k in rows if k == f"{mid}-urgent"]
    low = [k for k in rows if k == f"{mid}-low"]
    if len(rows) != 3 or not (base and urg and low):
        errs.append(f"trio {mid} reshaped: {sorted(rows)}"); continue
    if (rows[base[0]], rows[urg[0]], rows[low[0]]) != (snap["base"], snap["urgent"], snap["low"]):
        errs.append(f"trio {mid} rungs moved: {(rows[base[0]], rows[urg[0]], rows[low[0]])} != snapshot")
# [AD-437 c3 re-freeze: the vision :caption/:tags rows left the union with the
# C04-pruned llama-swap families (the keep-list carries none) — the leg
# inverts to the absence bar.]
vision = [k for k, v in models.items() if str(v.get("modelID", "")).endswith((":caption", ":tags"))]
if vision:
    errs.append(f"vision :caption/:tags rows survived the C04 prune: {sorted(vision)}")
if "whisper-large-v3" not in {str(v.get("modelID")) for v in models.values()}:
    errs.append("whisper-large-v3 row vanished")
for k in ("qwen3.8-27b-vllm", "qwen3.8-27b-vllm-urgent", "qwen3.8-27b-vllm-low"):
    if k in models:
        errs.append(f"{k} is a LIVE row again — the cf-143 C01 commented posture must survive")
if errs:
    raise SystemExit("; ".join(errs))
print("c3-ok")
PY
  if python3 - "$CAT" "$WORK/cat-notrio.json" "$WORK/lib.py" <<'PY'
import sys, json
sys.path.insert(0, sys.argv[3].rsplit("/", 1)[0])
import lib
doc = lib.load_catalog(sys.argv[1])
models = (doc.get("providers") or doc.get("providerMetas") or {})["gpu-ai"]["models"]
victim = next((k for k, v in models.items() if isinstance(v.get("body"), dict) and "priority" in v["body"]), None)
assert victim, "no body.priority row exists — census cannot be self-proven"
del models[victim]
open(sys.argv[2], "w").write(json.dumps(doc))
PY
  then
    if python3 - "$WORK/lib.py" "$WORK/cat-notrio.json" <<'PY'
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
# Union scope, mirroring the main arm (C15 era, D-P47): the victim plant deletes a
# trio row — a KEPT gpu-ai row in both eras — and the union census must drop to 32.
models = lib.all_models(sys.argv[2])
body_rows = [v for v in models.values() if isinstance(v.get("body"), dict) and isinstance(v.get("body").get("priority"), int)]
sys.exit(0 if len(body_rows) == 12 else 1)
PY
    then
      fail "c3 teeth: a deleted trio row still counted 12 — the census is vacuous"
    fi
    ok "c3 teeth: a deleted trio row reddens the 12-row census (union scope, mirroring the main arm)"
  else
    fail "c3 teeth harness: could not build the deleted-trio copy"
  fi
  ok "c3: the 4 body.priority trios (12 rows at the ruled rungs, AD-437 re-anchor — flash-TP1 7/3/2, flash-TP2 3/0/0, the Swift PAIR 1/0/0 both) survive byte-true, the vision :caption/:tags rows are serving-absent with the C04 prune, whisper-large-v3 and the commented-vllm absence are graded on the PROVIDER UNION (C15 era, D-P47: the keep-list rides gpu-llama) (D16 additive law, AD-437 re-freeze)"
}

arm_c4() {
  python3 - "$WORK/lib.py" <<'PY' || fail "c4 (AC4): .opencode/opencode.jsonc does not parse comment-stripped, or a route row lacks name/limit.context"
import sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
models = (lib.gpu()).get("models") or {}  # parse itself is the arm: a broken comment-strip raises
bad = []
for k, v in models.items():
    if not str(v.get("modelID", "")).startswith("route"):
        continue
    if not v.get("name"):
        bad.append(f"{k}: no name")
    if not isinstance((v.get("limit") or {}).get("context"), int):
        bad.append(f"{k}: no integer limit.context")
if bad:
    raise SystemExit("; ".join(bad))
print("c4-ok")
PY
  ok "c4: the file parses comment-stripped and every route row carries name + integer limit.context (route rows are absent until C04 — the loop is then non-vacuous; c1 is the presence arbiter)"
}

arm_c5() {
  python3 - "$WORK/lib.py" <<'PY' || fail "c5 (AC5): the key/env or baseURL posture broke, or the C04 key source has not landed (reason above)"
import re, sys
sys.path.insert(0, sys.argv[1].rsplit("/", 1)[0])
import lib
text = (lib.ROOT / ".opencode/opencode.jsonc").read_text()
gpu = lib.gpu()
settings = gpu.get("settings") or {}
errs = []
# cf-205 C15 era move (2026-12-14, owner ruling D-P46, chunks/C15.md Tests-2):
# T1 EXECUTED — the gpu-ai front is the ai-router. This pin is DESIGNED-RED until
# the C15 dev commit lands the flip. D-P47 law: the llama string does NOT vanish
# repo-wide — the keyless gpu-llama provider keeps llama.spencerslab.com as its
# baseURL (verified provider-scoped by charts/llama-swap/tests/
# test_catalog_contract.py::test_c15_second_provider_shape and the H6 move
# ledger); no arm here may assert that host's whole-file absence.
if settings.get("baseURL") != "https://ai-router.spencerslab.com/v1":
    errs.append(f"gpu-ai baseURL is {settings.get('baseURL')!r}, want https://ai-router.spencerslab.com/v1 — "
                "T1 EXECUTED under D-P46 (this was the D14 'inert until T1' pin): DESIGNED-RED naming C15 until the dev flip lands")
# SECRET-LITERAL rule: RAW whole-file scan — provider-agnostic BY DESIGN,
# C15-verified to stay so across the second provider block.
if re.search(r"sk-[A-Za-z0-9]", text):
    errs.append("SECRET-LITERAL: an sk- shaped value sits in the catalog — only env interpolation may reference the master key (D8)")
PRESERVED = ("baseURL", "headerTimeout", "chunkTimeout")
def leaves(obj, path=""):
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from leaves(v, f"{path}.{k}" if path else k)
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from leaves(v, f"{path}[{i}]")
    else:
        yield path, obj
lits, envrefs = [], 0
for path, val in leaves(settings):
    if path.split(".")[0] in PRESERVED:
        continue
    if isinstance(val, str) and "{env:" in val:
        envrefs += 1
    else:
        lits.append(f"{path}={str(val)[:40]!r}")
if lits:
    errs.append(f"settings values beyond the preserved trio must be {{env:NAME}} interpolations (C04 adds the key source ONLY): {lits}")
if envrefs == 0:
    errs.append("C04-NOT-LANDED: no {env:...} key source in gpu-ai settings (the bearer env-interp is part of the alias provisioning)")
if errs:
    print(";".join(errs))
    sys.exit(1)
print("c5-ok")
PY
  # Teeth: plant a literal sk- apiKey into a copy -> the arms must redden.
  # AM-6 teeth repair (C04 dev, adjudicated): the plant lands BEFORE the real
  # `"apiKey": "{env:GPU_AI_API_KEY}"` row, so a PARSED-settings reader sees
  # last-wins and the plant is shadowed — the mini-detector must mirror the
  # main arm's SECRET-LITERAL rule (raw whole-text regex), which is the rule
  # whose teeth these are. Both directions proven: plant fires the rule, the
  # shipped file does not (no false positive).
  # cf-205 C15 re-anchor (2026-12-14, D-P46, chunks/C15.md Tests-2): the OLD
  # anchor (the llama baseURL line) was a VACUITY TRAP post-flip — the literal
  # survives under gpu-llama, so the plant would have landed in the WRONG
  # provider while the whole-file rule still caught it. Re-anchored onto the
  # gpu-ai ai-router line (the C15 end-state shape): pre-flip the anchor is
  # absent and this harness fails as part of the arm's designed-red window;
  # post-flip both directions are re-proven (CAUGHT + no-FALSE, verdicts below).
  python3 - "$CAT" "$WORK/cat-secret.json" <<'PY' || fail "c5 teeth harness: could not write the planted copy (pre-C15-dev this is the designed-red: the ai-router baseURL line is the post-flip anchor)"
import sys
src, dst = sys.argv[1:3]
t = open(src).read()
t2 = t.replace('"baseURL": "https://ai-router.spencerslab.com/v1",',
               '"baseURL": "https://ai-router.spencerslab.com/v1",\n        "apiKey": "sk-planted-not-real",', 1)
assert t2 != t, "no ai-router baseURL anchor to plant beside (C15 dev has not landed the flip yet — designed-red window)"
open(dst, "w").write(t2)
PY
  verdict=$(python3 - "$CAT" "$WORK/cat-secret.json" <<'PY'
import re, sys
planted = open(sys.argv[2]).read()
if not re.search(r"sk-[A-Za-z0-9]", planted):
    print("EMPTY"); raise SystemExit(0)   # the plant itself vanished — vacuous teeth
if re.search(r"sk-[A-Za-z0-9]", open(sys.argv[1]).read()):
    print("FALSE"); raise SystemExit(0)   # shipped file trips the rule — false positive
print("CAUGHT")
PY
) || fail "c5 teeth harness: the planted-copy probe crashed"
  case "$verdict" in
    CAUGHT) ok "c5 teeth: the planted sk- literal fires the main arm's raw-text rule; the shipped file passes the same rule (both directions)" ;;
    EMPTY)  fail "c5 teeth: the planted sk- literal did not appear in the planted copy — the plant is vacuous" ;;
    FALSE)  fail "c5 teeth: the shipped catalog already trips the sk- rule — the no-secret detector false-positives" ;;
    *)      fail "c5 teeth harness: unexpected verdict '$verdict'" ;;
  esac
  ok "c5: no secret value anywhere in the catalog (raw whole-file rule, provider-agnostic); any key source sits in the {env:NAME} shape beside ONLY the three preserved gpu-ai settings keys; gpu-ai baseURL is the ai-router front — T1 EXECUTED under D-P46 (the llama host keeps its live referent under gpu-llama, D-P47; teeth plant anchored on the gpu-ai line, both directions)"
}

# --- dispatcher: default = fail-fast (identical to the pre-carry behavior);
#     --keep-going = run every wanted arm, then one matrix line + one exit. ----
declare -A STATUS=()
run_arm() {
  local id="$1" rc=0 n=0
  ( checks=0
    trap 'printf "%s" "$checks" >"$WORK/armcount.$id" 2>/dev/null || true' EXIT
    "arm_$id"
  ) || rc=$?
  [ -s "$WORK/armcount.$id" ] && n=$(cat "$WORK/armcount.$id")
  checks=$((checks + n))
  if [ "$rc" -eq 0 ]; then
    STATUS["$id"]="PASS"
  else
    STATUS["$id"]="FAIL(rc=$rc)"
    [ "$KEEP_GOING" = 1 ] || exit 1
  fi
}

for i in 1 2 3 4 5; do
  if want "c$i"; then run_arm "c$i"; fi
done

if [ "$KEEP_GOING" = 1 ]; then
  line="MATRIX:"; any_fail=0
  for i in 1 2 3 4 5; do
    if want "c$i"; then
      line="$line c$i=${STATUS[c$i]}"
      case "${STATUS[c$i]}" in PASS*) ;; *) any_fail=1 ;; esac
    fi
  done
  printf '%s\n' "$line" >&2
  [ "$any_fail" -eq 0 ] || exit 1
fi

printf 'PASS: cf-179 litellm catalog surface checks (%d ok)\n' "$checks"
