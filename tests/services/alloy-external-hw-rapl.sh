#!/usr/bin/env bash
# feat-gpu-hw-exporters C02 — external-Alloy repo-reference keep-regex mirror
# (chunks/C02.md "Tests", AC2-AC5, DECISIONS D9).
#
# The contract: services/monitoring/prod/templates/configmap-alloy-external-config.yaml
# extends the prometheus.relabel "node_filter" keep regex with
# node_hwmon_.* (closing the drift — the live pve hosts already ship it) and
# node_rapl_.* (the EPYC-Rome package-energy family) while keeping all eleven
# pre-existing tokens IN PLACE inside exactly ONE keep rule. The collector
# law stays untouched (rapl/hwmon are default-on in prometheus.exporter.unix;
# enable_collectors=["systemd"] is additive) and root-ness of the unit is an
# invariant (energy_uj is 0400 since CVE-2020-8694).
#
# Drift discipline: the eleven LEGACY tokens below are the RECORDED
# PRE-CHANGE BASELINE (plan C02 AC3, measured at e318cc599) checked
# token-by-token — never a hand-copied whole-regex equality (the addition
# appends; exact-string pins die on rewording).
#
# Designed-RED at test-write: the two tokens do not exist yet. The T2/T4
# legs are regression guards (green today, must STAY green).
#
# Prerequisites (FRICTION): helm lives in ~/.local/bin (exported below); the
# umbrella chart root is services/monitoring/prod, NOT services/monitoring.
#
# Run from the repo root:
#   bash tests/services/alloy-external-hw-rapl.sh          # T1..T4
#   bash tests/services/alloy-external-hw-rapl.sh T1 T3    # subset
# Env: ALLOY_HW_BASE=<ref>  diff base for the scope bars (default merge-base main HEAD)
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"
cd "$(git rev-parse --show-toplevel)"

TPL="services/monitoring/prod/templates/configmap-alloy-external-config.yaml"
SETUP="services/monitoring/prod/templates/configmap-alloy-external-setup.yaml"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/ahw-XXXXXX")
trap 'rm -rf "$TMPD"' EXIT

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected T1..T4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

command -v helm >/dev/null 2>&1 \
  || fail "helm not on PATH (it lives in ~/.local/bin — FRICTION)"

if ! helm lint services/monitoring/prod > "$TMPD/lint.out" 2>&1; then
  fail "T-precondition: helm lint services/monitoring/prod exited non-zero (C02 AC2 — the traefik-OVERRIDE_VIA_APPSET naming WARNING is baseline, an ERROR is not): $(tail -3 "$TMPD/lint.out" | tr '\n' ' ')"
fi
grep -q "0 chart(s) failed" "$TMPD/lint.out" \
  || fail "T-precondition: helm lint services/monitoring/prod reports a failed chart (baseline is 0 failed / 1 naming WARNING): $(tail -3 "$TMPD/lint.out" | tr '\n' ' ')"

if ! helm template monitoring services/monitoring/prod \
      --set domain=spencerslab.com --set clusterName=monitoring --set serviceName=monitoring \
      > "$TMPD/render.yaml" 2>"$TMPD/render.err"; then
  fail "T-precondition: helm template monitoring services/monitoring/prod exited non-zero: $(tail -2 "$TMPD/render.err" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# T1: additive regex — the rendered node_filter keep rule holds every
#     recorded legacy token PLUS the two new ones, as exactly one keep rule
#     (C02 AC3; teeth: a dropped legacy token reddens the same code path).
# ---------------------------------------------------------------------------
if want t1; then
  rc=0
  python3 - "$TMPD/render.yaml" <<'PY' || rc=$?
import re, sys, yaml
yaml.SafeLoader.add_constructor("tag:yaml.org,2002:value", lambda l, n: "=")

# The recorded pre-change baseline (plan C02 AC3, measured at branch base):
# every token must survive, in the same single keep rule.
LEGACY = ["node_cpu_seconds_total", "node_memory_.*", "node_filesystem_.*", "node_disk_.*",
          "node_network_.*", "node_load.*", "node_time_seconds", "node_boot_time_seconds",
          "node_uname_info", "node_context_switches_total", "up"]
NEW = ["node_hwmon_.*", "node_rapl_.*"]

def alloy_block(cfg, header):
    i = cfg.find(header)
    if i < 0:
        return None
    depth = 0
    for j in range(i, len(cfg)):
        if cfg[j] == "{": depth += 1
        elif cfg[j] == "}":
            depth -= 1
            if depth == 0: return cfg[i:j+1]
    return None

def check_node_filter(cfg, label):
    errs = []
    block = alloy_block(cfg, 'prometheus.relabel "node_filter" {')
    if block is None:
        return [f"{label}: no prometheus.relabel \"node_filter\" block — the external-host allowlist gate is gone"]
    rules = re.findall(r"rule \{(.*?)\}", block, re.S)
    keeps = [r for r in rules if re.search(r'action\s*=\s*"keep"', r)]
    if len(keeps) != 1:
        return [f"{label}: {len(keeps)} keep rules in node_filter, want exactly 1 (multiple keeps AND together — splitting the list into two rules changes the semantics)"]
    m = re.search(r'regex\s*=\s*"([^"]*)"', keeps[0])
    if not m:
        return [f"{label}: the keep rule carries no regex"]
    tokens = m.group(1).split("|")
    for tok in LEGACY + NEW:
        if tok not in tokens:
            kind = "legacy token" if tok in LEGACY else "NEW admission"
            errs.append(f"{label}: keep regex missing {kind} {tok!r}")
    if not re.search(r'action\s*=\s*"keep"', keeps[0]):
        errs.append(f"{label}: the keep rule lost action = \"keep\"")
    return errs

# Three-state self-probe on the checker (teeth): conforming green, dropped
# legacy token red, dropped new token red, split keep rules red.
def synth(tokens, n_keep=1):
    rules = "".join('    rule {\n      source_labels = ["__name__"]\n      regex = "%s"\n      action = "keep"\n    }\n' % "|".join(tokens)
                    for _ in range(n_keep))
    return 'prometheus.relabel "node_filter" {\n      forward_to = [x.receiver]\n' + rules + '}\n'
conf = LEGACY + NEW
if check_node_filter(synth(conf), "f-conform"):
    sys.exit("T1 machinery broken: the CONFORMING fixture failed the checker (always-red)")
for drop in ("node_uname_info", "node_rapl_.*"):
    mutated = [t for t in conf if t != drop]
    if not check_node_filter(synth(mutated), f"f-drop-{drop}"):
        sys.exit(f"T1 machinery broken: a regex missing {drop} passed the checker (teeth dead — the same code path must redden a mutated copy)")
if not check_node_filter(synth(conf, n_keep=2), "f-split"):
    sys.exit("T1 machinery broken: two keep rules passed the exactly-one bar (teeth dead)")

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
cm = next((d for d in docs if d.get("kind") == "ConfigMap" and (d.get("metadata") or {}).get("name") == "alloy-external-config"), None)
if cm is None or "config.alloy" not in cm.get("data", {}):
    sys.exit("T1: the rendered alloy-external-config ConfigMap is absent — nothing to read the keep rule from")
errs = check_node_filter(cm["data"]["config.alloy"], "rendered config.alloy")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T1: the node_filter keep-regex contract is violated (C02 AC3 — diagnostics above)"
  ok "T1: the rendered keep rule carries all eleven recorded legacy tokens plus node_hwmon_.* and node_rapl_.* inside exactly one keep rule (checker proven live: conforming-green, dropped-legacy-red, dropped-new-red, split-rule-red)"
fi

# ---------------------------------------------------------------------------
# T2: collector law (C02 AC4) — enable_collectors stays the additive
#     ["systemd"], no bare collectors override, no User= anywhere: the
#     default-on rapl/hwmon and the root-ness that makes energy_uj (0400)
#     readable are the two invariants a later editor is likeliest to break.
# ---------------------------------------------------------------------------
if want t2; then
  rc=0
  python3 - "$TMPD/render.yaml" "$SETUP" <<'PY' || rc=$?
import re, sys, yaml
yaml.SafeLoader.add_constructor("tag:yaml.org,2002:value", lambda l, n: "=")

COLLECTOR_OVERRIDE = re.compile(r'^\s*(set_collectors|disable_collectors|collectors)\s*=')

def check_collector_law(cfg, label):
    errs = []
    if 'enable_collectors = ["systemd"]' not in cfg:
        errs.append('prometheus.exporter.unix "node" no longer reads enable_collectors = ["systemd"] — the systemd additive is a live setting (drop-in persistence), not decoration')
    for i, ln in enumerate(cfg.splitlines(), 1):
        m = COLLECTOR_OVERRIDE.match(ln)
        if m:
            errs.append(f"{label}:L{i}: a `{m.group(1)}` override appeared — set_collectors REPLACES the enabled set and disable_collectors removes from it; either silently kills the default-on rapl/hwmon the C02 mirror rests on (D9, C02 AC4; the review-M1 class). A bare collectors= is not even a valid prometheus.exporter.unix attribute")
    return errs

# Three-state self-probe (review M1): the REAL replacement/removal verbs must
# redden the same path that greens the shipped default-on shape. The planted
# line is ADDED (enable_collectors kept), so the red attributes to the verb
# guard, not to the additive-string assertion.
CONFORM = 'prometheus.exporter.unix "node" {\n  enable_collectors = ["systemd"]\n}\n'
if check_collector_law(CONFORM, "f-conform"):
    sys.exit("T2 machinery broken: the CONFORMING fixture (default-on + enable_collectors additive) failed the checker (always-red)")
for verb, planted in (("set", 'set_collectors = ["systemd"]'), ("disable", 'disable_collectors = ["rapl"]')):
    v_errs = check_collector_law(CONFORM + f"  {planted}\n", f"f-{verb}")
    if not any("override appeared" in e for e in v_errs):
        sys.exit(f"T2 machinery broken: a planted {planted!r} escaped the verb guard — the M1 class still sails through (teeth dead)")

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
cfgs = {d["metadata"]["name"]: d["data"].get("config.alloy", "") for d in docs if d.get("kind") == "ConfigMap"}
errs = check_collector_law(cfgs.get("alloy-external-config", ""), "rendered")
for name, text in cfgs.items():
    if re.search(r'^\s*User=', text, re.M):
        errs.append(f"ConfigMap {name} gained a User= line — energy_uj is 0400 since CVE-2020-8694; the unit must keep running as root (the setup drop-in adds only EnvironmentFile)")
open_setup = open(sys.argv[2]).read()
if re.search(r'^\s*User=', open_setup, re.M):
    errs.append("the setup runbook file itself carries a User= line (root-ness invariant)")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T2: the collector/root-ness law is violated (C02 AC4 — diagnostics above)"
  ok "T2: enable_collectors intact at [\"systemd\"], no collectors= replacement, no User= drop-in anywhere — rapl/hwmon stay default-on and the root-ness invariant for 0400 energy_uj holds (regression guard)"
fi

# ---------------------------------------------------------------------------
# T3: mirror law (C02 Tasks) — the comment block carries the four why-tokens
#     and never claims the metric is live: landing this file changes NO host.
# ---------------------------------------------------------------------------
if want t3; then
  rc=0
  python3 - "$TMPD/render.yaml" <<'PY' || rc=$?
import re, sys, yaml
yaml.SafeLoader.add_constructor("tag:yaml.org,2002:value", lambda l, n: "=")
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
cm = next((d for d in docs if d.get("kind") == "ConfigMap" and (d.get("metadata") or {}).get("name") == "alloy-external-config"), None)
cfg = cm["data"]["config.alloy"] if cm else ""

def check_comments(text, label):
    errs = []
    def near(a, b):
        # Proximity: either token within 300 chars of the other, case-
        # insensitive, dotall. One leading (?is) — Python >=3.11 rejects a
        # global flag mid-pattern — and group-wrapped fragments so `a`/`b`
        # alternations don't leak precedence into the window.
        return re.search(rf"(?is)({a})[\s\S]{{0,300}}({b})|({b})[\s\S]{{0,300}}({a})", text)
    if not near(r"node_hwmon_.*", r"already|drift|behind"):
        errs.append(f"{label}: no drift-closure why for node_hwmon_.* (the live pve hosts already ship it; the reference was behind its own hosts — that is the point of admitting it)")
    if not near(r"rapl", r"default"):
        errs.append(f"{label}: no note that the rapl collector is default-on in prometheus.exporter.unix (the WHY no enable_collectors change is wanted)")
    if not near(r"0400|energy_uj", r"root|CVE-2020-8694"):
        errs.append(f"{label}: no root/0400 why for energy_uj (CVE-2020-8694 — the reader must be root)")
    if "authoritative" not in text.lower():
        errs.append(f"{label}: the mirror law is missing — the LIVE host file is authoritative, the repo file is a reference")
    if "2026-12-05-gpu-hw-metrics-receipts.md" not in text:
        errs.append(f"{label}: no pointer to the owner receipts note (.agents/notes/2026-12-05-gpu-hw-metrics-receipts.md, C03)")
    # The no-live-claim bar: a // comment naming node_rapl may not assert
    # deployment; it must carry a receipt/not-yet/owner frame.
    for ln in text.splitlines():
        s = ln.strip()
        if s.startswith("//") and "node_rapl" in s:
            if re.search(r"(?i)\b(live|now ships|now exports|is shipping|working|exporting)\b", s) \
               and not re.search(r"(?i)not|until|owner|receipt|before|no host|reference", s):
                errs.append(f"{label}: comment asserts node_rapl deployment without an owner-receipt frame: {s[:90]!r}")
    return errs

# Teeth: conforming green, live-claim red, pointer-missing red.
good = ("// node_hwmon_.*: the live hosts already ship it (closing drift); rapl is default-on.\n"
        "// energy_uj is 0400 root-only (CVE-2020-8694). The live host file is authoritative;\n"
        "// receipts: .agents/notes/2026-12-05-gpu-hw-metrics-receipts.md\n")
if check_comments(good, "f-good"):
    sys.exit("T3 machinery broken: the CONFORMING comment fixture failed the checker (always-red)")
if not check_comments(good + "// node_rapl_.* is live on every host now\n", "f-claim"):
    sys.exit("T3 machinery broken: a live-claim node_rapl comment passed the honesty bar (teeth dead)")
if not check_comments(good.replace(".agents/notes/2026-12-05-gpu-hw-metrics-receipts.md", "some other doc"), "f-noptr"):
    sys.exit("T3 machinery broken: a comment without the receipts-note pointer passed (teeth dead)")

errs = check_comments(cfg, "rendered config comments")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T3: the mirror-law comment contract is violated (C02 Tasks/AC5 — diagnostics above)"
  ok "T3: the comment block carries all four why-tokens (hwmon drift-closure, rapl default-on, root/0400, live-file-authoritative mirror) plus the receipts-note pointer, and no node_rapl comment claims a live metric (fixture-proven)"
fi

# ---------------------------------------------------------------------------
# T4: scope + no-new-secrets (C02 AC5) — the ConfigMap is the only
#     services/monitoring movement, the setup runbook stays byte-untouched,
#     the diff touches no remote_write/credential line.
# ---------------------------------------------------------------------------
if want t4; then
  [ -f "$TPL" ] || fail "T4: $TPL missing"
  secrets=$(grep -c "bitwardenIds\|OVERRIDE_VIA_CUSTOM_VALUES" "$TPL" || true)
  [ "${secrets:-0}" -eq 0 ] \
    || fail "T4: $TPL carries $secrets bitwardenIds/OVERRIDE_ hit(s) — this ConfigMap stays secret-free"
  BASE="${ALLOY_HW_BASE:-$(git merge-base main HEAD 2>/dev/null || true)}"
  [ -n "$BASE" ] || fail "T4: cannot resolve the diff base (git merge-base main HEAD) — set ALLOY_HW_BASE=<ref>"
  changed=$(git diff --name-only "$BASE" -- services/monitoring/ | sed '/^$/d')
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    [ "$f" = "$TPL" ] || fail "T4: $f changed under services/monitoring since $BASE — C02's scope is the alloy-external-config keep rule alone (setup runbook byte-untouched)"
  done <<< "$changed"
  git diff --quiet "$BASE" -- "$SETUP" \
    || fail "T4: $SETUP changed since $BASE — the STEP-1 runbook is the owner's host-application path and stays byte-untouched (C02 Notes-for-dev)"
  dirty=$(git diff "$BASE" -- "$TPL" | grep -E '^\+[^+]' | grep -iE 'remote_write|url =|password|token|secret' || true)
  [ -z "$dirty" ] \
    || fail "T4: the diff added a remote_write/credential line — C02 AC4 bars touching transport or credentials: $dirty"
  ok "T4: scope clean — no secrets in the ConfigMap, services/monitoring movement limited to its keep-rule file vs $BASE, setup runbook byte-clean, no transport/credential line added"
fi

printf 'PASS: external-Alloy hwmon/RAPL mirror contract checks (%d ok)\n' "$checks"
