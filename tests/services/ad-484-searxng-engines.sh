#!/usr/bin/env bash
# AD-484 C02 contract (SearXNG junk-engine curation), from the chunk's
# "## Tests" section. The attribution evidence (which engine surfaced each
# 2026-12-23 junk URL) is an owner/dev live-curl leg recorded in the chunk's
# Review notes — this file pins the repo-side roster state the template must
# render to, never the attribution itself. AC trace:
#   t1[C02 AC1+AC2]  the rendered settings.yml engine roster has no
#                    duplicate engine names, and every name in the junk set
#                    is disabled: true — initial set is the 8 piracy/
#                    file-index engines (category ruling, plan Q2); dev
#                    EXTENDS this list in the same commit as each
#                    attribution-condemned general-web flip (parity pin: a
#                    flip without a roster entry and a roster entry without
#                    a flip both fail).
#                    [AD-503 C02, dated 2026-12-25: the junk set gains the 4
#                    residual upstream-enabled piracy engines
#                    (piratebay/kickass/bt4g/solidtorrents) and the 3
#                    dictionary-utility engines (wordnik/etymonline/
#                    wiktionary) the owner disabled in the batched round —
#                    15 names, all disabled: true.]
#   t2[C02 AC1+AC2]  every keep-enabled general engine still renders
#                    disabled: false; the dict engines and the IP-blocked
#                    family render disabled: true; the render carries no
#                    OVERRIDE_* sentinel after --set bitwardenIds.searxng.
#                    [AD-503 C02: hackernews joins keep-enabled
#                    (disabled: false); the 3 dictionary-utility engines
#                    join the disabled arm.]
#   t3[AD-503 C18 AC1]  the rendered settings.yml carries the
#                    resilience shape (RESEARCH.md § SearXNG
#                    resilience, ranked order): outgoing.
#                    max_request_timeout 8.0, per-engine timeout 4–5
#                    for openlibrary/wttr.in/wolframalpha only,
#                    search.ban_time_on_fail 30 / max_ban_time_on_fail
#                    300, and no suspended_times/request_timeout
#                    churn; charts/searxng/values.yaml sets
#                    GRANIAN_BLOCKING_THREADS (16–32) on main, with
#                    no GRANIAN_WORKERS and the 100m CPU request
#                    unchanged.
#
# Charts render from a /tmp/opencode COPY after `helm dependency update`
# (charts/**/charts is gitignored; the worktree is never written) —
# registry-unreachable is skip-with-warning, per dev-mcp-fleet.sh t2/t3.
#
# Usage: bash tests/services/ad-484-searxng-engines.sh [t1] [t2] [t3]
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

SEARXNG_CHART="charts/searxng"
TEST_UUID="test-uuid"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'SKIP: %s\n' "$1"; }

REQUESTED=("$@")
want() {
  local id r
  [ ${#REQUESTED[@]} -eq 0 ] && return 0
  for id in "$@"; do
    for r in "${REQUESTED[@]}"; do
      [ "$id" = "$r" ] && return 0
    done
  done
  return 1
}

helm_bin="${HELM_BIN:-}"
if [ -z "$helm_bin" ]; then
  if command -v helm >/dev/null 2>&1; then
    helm_bin=$(command -v helm)
  elif [ -x "$HOME/.local/bin/helm" ]; then
    helm_bin="$HOME/.local/bin/helm"
  fi
fi

WORK=$(mktemp -d /tmp/opencode/ad-484-searxng.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- shared: copy + dependency update + lint + render -------------------------
sx_render=""
if want t1 || want t2 || want t3; then
  [ -d "$SEARXNG_CHART" ] ||
    fail "t1: $SEARXNG_CHART does not exist (nothing to dependency-update, lint, or render)"
  if [ -z "$helm_bin" ]; then
    skip "t1-t3: no helm binary; the searxng render was not run"
  else
    sx_copy="$WORK/searxng"
    cp -R "$SEARXNG_CHART"/. "$sx_copy"/
    sx_dep_log="$WORK/dep.log"
    if ! (cd "$sx_copy" && "$helm_bin" dependency update .) >"$sx_dep_log" 2>&1; then
      if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$sx_dep_log"; then
        skip "t1-t3: helm dependency update could not reach the registry for $SEARXNG_CHART here; not run (log at $sx_dep_log)"
      else
        tail -n 30 "$sx_dep_log" >&2
        fail "helm dependency update failed for $SEARXNG_CHART (log at $sx_dep_log)"
      fi
    else
      sx_lint_log="$WORK/lint.log"
      if (cd "$sx_copy" && "$helm_bin" lint .) >"$sx_lint_log" 2>&1; then
        ok "helm lint passes for $SEARXNG_CHART (C02 render-check)"
      else
        tail -n 30 "$sx_lint_log" >&2
        fail "helm lint failed for $SEARXNG_CHART (log at $sx_lint_log)"
      fi
      sx_render="$WORK/render.yaml"
      sx_err="$WORK/render.err"
      if ! "$helm_bin" template searxng "$sx_copy" \
          --set "domain=test.example.com" \
          --set "bitwardenIds.searxng=$TEST_UUID" \
          >"$sx_render" 2>"$sx_err"; then
        tail -n 30 "$sx_err" >&2
        fail "helm template of the $SEARXNG_CHART copy failed (log at $sx_err)"
      fi
      [ -s "$sx_render" ] || fail "the searxng render produced no output"
      if grep -q 'OVERRIDE_' "$sx_render"; then
        grep -n 'OVERRIDE_' "$sx_render" | head >&2
        fail "the rendered searxng output carries an OVERRIDE_* sentinel after --set bitwardenIds.searxng (C02 render-check)"
      fi
      ok "rendered searxng output is sentinel-clean (C02 render-check)"
      # AD-503 C02 AC1: pruning stays per-engine disabled: flips —
      # keep_only would drop every unlisted upstream default from the
      # registry, and remove: deletes engines outright.
      if grep -q 'keep_only' "$SEARXNG_CHART/templates/secret-searxng.yaml"; then
        fail "the searxng template carries keep_only (AD-503 C02 AC1: per-engine disabled: flips only)"
      fi
      if grep -Eq '^[[:space:]]*-[[:space:]]*remove:|^[[:space:]]*remove:' "$SEARXNG_CHART/templates/secret-searxng.yaml"; then
        fail "the searxng template carries a remove: entry (AD-503 C02 AC1: per-engine disabled: flips only)"
      fi
      ok "no keep_only / remove: in the searxng template (AD-503 C02 AC1)"
    fi
  fi
fi

# Shared parse of the rendered ExternalSecret's settings.yml engines roster;
# both tests read it through this env var so the render runs once.
engines_json() {
  python3 - "$sx_render" <<'PY'
import json, sys, yaml

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
es = [d for d in docs if d.get("kind") == "ExternalSecret"
      and (d.get("metadata") or {}).get("name") == "searxng"]
if len(es) != 1:
    sys.exit(f"FAIL: expected exactly one ExternalSecret named searxng, got {len(es)}")
tmpl = (((es[0].get("spec") or {}).get("target") or {}).get("template") or {}).get("data") or {}
settings = tmpl.get("settings.yml")
if settings is None:
    sys.exit(f"FAIL: the target Secret template has no settings.yml key (keys: {sorted(tmpl)})")
s = yaml.safe_load(settings)
engines = (s or {}).get("engines")
if not isinstance(engines, list):
    sys.exit(f"FAIL: settings.yml engines is {engines!r}, expected a list")
print(json.dumps([{"name": e.get("name"), "disabled": e.get("disabled")} for e in engines]))
PY
}

# Full settings.yml parse for t3 (the C18 resilience shape); the render
# runs once and is shared with t1/t2.
settings_json() {
  python3 - "$sx_render" <<'PY'
import json, sys, yaml

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
es = [d for d in docs if d.get("kind") == "ExternalSecret"
      and (d.get("metadata") or {}).get("name") == "searxng"]
if len(es) != 1:
    sys.exit(f"FAIL: expected exactly one ExternalSecret named searxng, got {len(es)}")
tmpl = (((es[0].get("spec") or {}).get("target") or {}).get("template") or {}).get("data") or {}
settings = tmpl.get("settings.yml")
if settings is None:
    sys.exit(f"FAIL: the target Secret template has no settings.yml key (keys: {sorted(tmpl)})")
s = yaml.safe_load(settings)
if not isinstance(s, dict):
    sys.exit(f"FAIL: settings.yml parsed to {s!r}, expected a mapping")
print(json.dumps(s))
PY
}

# --- t1: junk set disabled, roster names unique (C02 AC1+AC2) ----------------
if want t1; then
  if [ -z "$sx_render" ]; then
    skip "t1: no render (see skip above)"
  else
    ENGINES_JSON="$(engines_json)" python3 - <<'PY'
import json, os, sys

engines = json.loads(os.environ["ENGINES_JSON"])
# The junk set: the 8 piracy/file-index engines (category ruling, plan Q2)
# plus every attribution-condemned general-web engine. Dev EXTENDS this list
# in the same commit as each template flip — the parity pin runs both ways:
# a flip without a roster entry and a roster entry without a flip both fail.
JUNK = [
    "1337x",
    "nyaa",
    "annas archive",
    "library genesis",
    "btdigg",
    "tokyotoshokan",
    "openrepos",
    "findfiles",
    # AD-503 C02: the 4 residual upstream-enabled piracy engines.
    "piratebay",
    "kickass",
    "bt4g",
    "solidtorrents",
    # AD-503 C02 (owner batched-round answer): dictionary-utility engines,
    # dictionaries/define-category only, disabled for the hard
    # general-only surface.
    "wordnik",
    "etymonline",
    "wiktionary",
]
by_name = {}
dupes = set()
for e in engines:
    n = e.get("name")
    if n in by_name:
        dupes.add(n)
    by_name[n] = e.get("disabled")
bad = []
if dupes:
    bad.append(f"duplicate engine names in the rendered roster: {sorted(dupes)}")
missing = [n for n in JUNK if n not in by_name]
if missing:
    bad.append(f"junk-set engine(s) missing from the roster (removed or renamed?): {missing}")
enabled = [n for n in JUNK if by_name.get(n) is not True]
if enabled:
    bad.append(f"junk-set engine(s) not disabled: true: {enabled}")
if bad:
    sys.exit("FAIL: t1: " + "; ".join(bad))
print(f"ok: t1: roster names unique and all {len(JUNK)} junk-set engines render disabled: true (C02 AC1+AC2)")
PY
    checks=$((checks + 1))
  fi
fi

# --- t2: keep-enabled and disabled-keep sets hold (C02 AC1+AC2) --------------
if want t2; then
  if [ -z "$sx_render" ]; then
    skip "t2: no render (see skip above)"
  else
    ENGINES_JSON="$(engines_json)" python3 - <<'PY'
import json, os, sys

engines = json.loads(os.environ["ENGINES_JSON"])
by_name = {}
for e in engines:
    by_name[e.get("name")] = e.get("disabled")
# Keep-enabled: the general/it engines the curation must NOT touch —
# image engines are deliberately absent (enabled unless attributed; the
# chunk pins neither state). Dict engines + IP-blocked family absent here:
# they ride the disabled list below.
KEEP_ENABLED = [
    "bing", "yahoo", "yandex", "privacywall", "wolframalpha", "openlibrary",
    "huggingface", "codeberg", "sourcehut", "ollama", "microsoft learn",
    "national vulnerability database", "discuss.python", "fdroid",
    "apk mirror", "google play apps", "tineye",
    # AD-503 C02: keyless Algolia API, it-category, 5/5 live explicit probe.
    "hackernews",
]
KEEP_DISABLED = [
    "dictzone", "lingva", "mymemory translated",
    # AD-503 C02 (owner batched-round answer): dictionary-utility engines.
    "wordnik", "etymonline", "wiktionary",
    "google", "brave", "qwant", "reuters", "pinterest",
]
bad = []
for n in KEEP_ENABLED:
    if n not in by_name:
        bad.append(f"keep-enabled engine {n!r} missing from the roster (removed or renamed?)")
    elif by_name[n] is not False:
        bad.append(f"keep-enabled engine {n!r} renders disabled={by_name[n]!r}, want false")
for n in KEEP_DISABLED:
    if n not in by_name:
        bad.append(f"disabled-keep engine {n!r} missing from the roster (removed or renamed?)")
    elif by_name[n] is not True:
        bad.append(f"disabled-keep engine {n!r} renders disabled={by_name[n]!r}, want true")
if bad:
    sys.exit("FAIL: t2: " + "; ".join(bad))
print(f"ok: t2: {len(KEEP_ENABLED)} keep-enabled engines stay enabled; {len(KEEP_DISABLED)} dict/IP-blocked engines stay disabled (C02 AC1+AC2)")
PY
    checks=$((checks + 1))
  fi
fi

# --- t3: resilience shape — response-budget caps + thread lift (C18 AC1) ----
# Ranked order from RESEARCH.md § SearXNG resilience: the response
# budget is capped first (max_request_timeout + the three slow
# general engines), then generic-failure bans stop the 5 s re-query
# churn, and the blocking-thread ceiling lifts on the chart side.
# The settings.yml shape is a parity pin: it must move with the
# template edit, in the same commit. Values are parsed from
# charts/searxng/values.yaml directly (the main container env), not
# from a render, so a GRANIAN_* change reddens here even if the
# template render still passes.
if want t3; then
  if [ -z "$sx_render" ]; then
    skip "t3: no render (see skip above)"
  else
    SETTINGS_JSON="$(settings_json)" SEARXNG_VALUES="$SEARXNG_CHART/values.yaml" python3 - <<'PY'
import json, os, sys, yaml

s = json.loads(os.environ["SETTINGS_JSON"])
bad = []

def num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)

# Response budget: the slowest-engine max() is capped at 8.0 s, so a
# /search degrades to unresponsive_engines instead of hanging past
# gpt-researcher's 20 s client timeout.
outgoing = s.get("outgoing") or {}
if not num(outgoing.get("max_request_timeout")) or outgoing.get("max_request_timeout") != 8.0:
    bad.append(f"outgoing.max_request_timeout={outgoing.get('max_request_timeout')!r}, want 8.0 (C18 AC1)")
# request_timeout is left alone (3.0 default): raising it alone would
# lengthen every search's budget.
if "request_timeout" in outgoing and outgoing.get("request_timeout") != 3.0:
    bad.append(f"outgoing.request_timeout={outgoing.get('request_timeout')!r}, want it left at the 3.0 default (C18 AC1)")
# Generic-failure bans: flat 30 s instead of re-querying every 5 s.
search = s.get("search") or {}
if search.get("ban_time_on_fail") != 30:
    bad.append(f"search.ban_time_on_fail={search.get('ban_time_on_fail')!r}, want 30 (C18 AC1)")
if search.get("max_ban_time_on_fail") != 300:
    bad.append(f"search.max_ban_time_on_fail={search.get('max_ban_time_on_fail')!r}, want 300 (C18 AC1)")
# Typed suspended_times stay at the pin's 180/3600/180 — untouched.
if "suspended_times" in search:
    bad.append("search.suspended_times is present — the C18 fix leaves the pin's "
               "suspended_times alone (RESEARCH.md pin-vs-docs contradiction)")
if search.get("formats") != ["html", "json"]:
    bad.append(f"search.formats={search.get('formats')!r}, want ['html', 'json'] (the JSON API the MCP servers consume)")

engines = {e.get("name"): e for e in (s.get("engines") or [])}
# Only the three slow general engines get a per-engine timeout (4–5 s);
# every other engine keeps the outgoing.request_timeout default, so the
# max() that sets the response budget drops from 9–10 s to ≤ 5 s.
for name in ("openlibrary", "wttr.in", "wolframalpha"):
    e = engines.get(name)
    if e is None:
        bad.append(f"engine {name!r} missing from the roster (C18 AC1)")
    elif not num(e.get("timeout")) or not (4 <= e.get("timeout") <= 5):
        bad.append(f"engine {name!r} timeout={e.get('timeout')!r}, want 4–5 (C18 AC1)")
    elif name != "wttr.in" and e.get("disabled") is not False:
        bad.append(f"engine {name!r} renders disabled={e.get('disabled')!r}, want false (keep-enabled)")
    elif name == "wttr.in" and e.get("disabled") is True:
        bad.append("engine 'wttr.in' renders disabled: true — the timeout cap must not disable it")
timed = sorted(n for n, e in engines.items() if "timeout" in e)
if timed != ["openlibrary", "wolframalpha", "wttr.in"]:
    bad.append(f"engines carrying a timeout key: {timed}, want exactly "
               "['openlibrary', 'wolframalpha', 'wttr.in'] (C18 AC1)")

# Thread ceiling: GRANIAN_BLOCKING_THREADS on the main container only
# (16–32 per RESEARCH.md §2; the C18 probe shows the knee). No
# GRANIAN_WORKERS (suspension state is in-memory per process) and no
# CPU request raise (no CPU limit is set, so throttling is not the
# mechanism).
values = yaml.safe_load(open(os.environ["SEARXNG_VALUES"]))
main = (((values.get("app-template") or {}).get("controllers") or {}).get("searxng") or {}) \
    .get("containers", {}).get("main") or {}
env = main.get("env") or {}
if "GRANIAN_BLOCKING_THREADS" not in env:
    bad.append("main container env has no GRANIAN_BLOCKING_THREADS (C18 AC1)")
else:
    try:
        threads = int(env["GRANIAN_BLOCKING_THREADS"])
    except (TypeError, ValueError):
        threads = None
    if threads is None or not (16 <= threads <= 32):
        bad.append(f"GRANIAN_BLOCKING_THREADS={env.get('GRANIAN_BLOCKING_THREADS')!r}, want an int in 16–32 (C18 AC1)")
if "GRANIAN_WORKERS" in env:
    bad.append("GRANIAN_WORKERS is set — worker counts multiply upstream load and split suspension state (C18 AC1)")
if ((main.get("resources") or {}).get("requests") or {}).get("cpu") != "100m":
    bad.append(f"main resources.requests.cpu={((main.get('resources') or {}).get('requests') or {}).get('cpu')!r}, "
               "want '100m' unchanged (C18 AC1)")
if bad:
    sys.exit("FAIL: t3: " + "; ".join(bad))
print("ok: t3: settings.yml carries max_request_timeout 8.0, ban 30/300, the three "
      "4–5 s engine timeouts, and main carries GRANIAN_BLOCKING_THREADS 16–32 (AD-503 C18 AC1)")
PY
    checks=$((checks + 1))
  fi
fi

[ "$checks" -gt 0 ] || { echo "fail: no checks ran"; exit 2; }
echo "PASS: ad-484-searxng-engines ($checks checks)"