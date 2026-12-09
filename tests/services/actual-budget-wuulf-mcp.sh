#!/usr/bin/env bash
# C01–C08 acceptance checks (2026-11-cf-156 feat-actual-budget-mcp-server):
# the wuulf-budget third Actual Budget instance (C01 — the service-trio mirror
# of the live bri-budget precedent, plus the R2 criterion: wuulf comes up
# WITHOUT the broken 01-enable-openid initContainer, while both existing
# instances stay untouched), the s-stefanov/actual-mcp ToolHive server on home
# (C02 — read-only tier BY THE ABSENCE of --enable-write), the 2026-11-26 owner
# rework (C03 — wuulf off proxy-remote; the credential ExternalSecrets + data
# PVC in charts/actualbudget/templates/ behind the per-instance mcp.enabled
# gate with release-prefixed names + deletionPolicy Delete), and the
# 2026-11-26/27 post-merge owner rulings (C04 — the MCP credential UUIDs live
# in the wuulf-budget PER-APP custom block, the ONLY path the per-app
# Application's valuesObject actually carries, with the dead top-level copies
# deleted; the hivetools mcp key RENAME actual-budget -> wuulf-budget; a
# wuulf-ONLY per-release SSO ExternalSecret {{ .Release.Name }}-sso-secret
# behind sso.perReleaseSecret re-pulling the SHARED actualbudget-sso-secret
# item with a GENERATED ACTUAL_OPENID_SERVER_HOSTNAME, the shared service-chart
# template NOT deleted; s5/s6 re-pinned accordingly).
#
# The C04 lesson this suite encodes: the 48/0 green of the C03 round passed on
# a deploy that could not deliver — UUIDs at the custom-values TOP level never
# reach a per-app chart instance (charts/base/templates/appset-charts.yaml
# carries only the merged per-app block into the Application's valuesObject;
# the top-level bitwardenIds map is not in that pipeline). So s6 pairs each
# chart sentinel with the CONSUMING per-app custom block key and flags a
# re-appeared top-level MCP copy as dead config: a passing suite must mean
# the placement renders, not merely that some UUID exists somewhere.
#
# Wave 5 (2026-12-06/07 rulings, chunks/C05.md + chunks/C06.md): s5 factors its
# per-entry hivetools legs over BOTH tier keys — the --enable-write polarity is
# PER-ENTRY now (absent on wuulf-budget = the read-only boundary; present on
# wuulf-budget-admin = the admin tier; the owner ruling makes the FLAG the
# boundary and the bearer is shared, hence the identical secrets triples), the
# two images pair-check by EQUALITY + format only, the admin tier asserts the
# emptyDir /data cache and the string "0" ACTUAL_SYNC_TTL_MS (read-after-write)
# while readonly keeps its PVC claim and the 60000 default. s6 stays frozen
# (exactly three chart sentinels — the admin tier consumes the EXISTING Secret
# objects, no fourth). s8 is the C06 project-config section: both tiers
# registered in .opencode/opencode.jsonc + the records legs. Designed shape
# (C02 precedent, DECISIONS 2026-12-07): on the pre-wave-5 tree ONLY [C05]/[C06]
# legs are red; at C05 review every remaining fail names [C06]; the 0-fail
# state arrives after C06 lands — never a weakened check. A scratch simulation
# repo must create refs/remotes/origin/main (or a main branch) at the baseline
# commit before running: the s8 dev-cluster-regression leg reads the committed
# project config via git show (a local git object — still no cluster, no helm).
#
# Wave 6 (owner ruling 2026-12-07 "Credentials go in the MCP server" + DROP
# CLIENT AUTH NOW, chunks/C07.md): the per-client bearer chain is RETIRED, so
# the bearer-era legs INVERT rather than new surface being invented. s5: args
# lose --enable-bearer (readonly EXACTLY ["--sse"], admin EXACTLY
# ["--sse","--enable-write"]), secrets drop to the ONE shared-KEY triple, the
# bearer ExternalSecret template leg flips to must-not-exist. s6: chart
# bitwardenIds 3->2, per-app block exactly two keys, the dead-config check
# extends to the bearer sentinel anywhere in custom-values, and a new sweep
# pins --enable-bearer/mcp-bearer/BEARER_TOKEN/bearer-UUID at zero hits across
# services/ charts/ custom-values/. s8: the budget client entries reduce to the
# sibling key-set {type,url,disabled,timeout} (oauth/headers present FAILS),
# zero Bearer/bearer occurrences in the three touched files, and the records
# description legs fail on a still-bearer'd claim. C07 is the LAST chunk: on
# the pre-C07 tree exactly the inverted [C07] legs are red (bearer wiring still
# on the tree); after C07 dev the suite must be FULLY GREEN, 0 fail — no
# designed-reds remain. The aislop directive pin (exactly 1, on the SSO
# release template — the planner's grounded correction) is a regression pin,
# green now and after: C07 deletes no directive.
#
# Wave 7 (chunks/C08.md, owner-approved 2026-12-09 WORDING AMENDMENT to C07;
# supersedes the wave-6 "last chunk" claim above): C07 retired the oauth KEY
# along with the credential, but OpenCode v2.4.5 arms OAuth for remote servers
# UNLESS oauth is false — omitting the key was the defect's client half (a 401
# window + armed OAuth = discovery 404, DCR "404 page not found", a STICKY
# Sign-in badge). The credential-free shape is oauth:false PRESENT and headers
# ABSENT. The two over-tight s8 legs (per-entry key-set equality; raw stray-
# key scan that reddened ANY "oauth":) are re-pinned into TWO independent
# assertions — (a) oauth === false REQUIRED on both budget entries, (b)
# headers ABSENT on both — plus the combined key-set leg and a raw count scan
# ("oauth"==2, "headers"==0). Do NOT collapse the halves back into one
# key-set equality: that equality is what green-lit this bug (DECISIONS
# 2026-12-09 standing lesson). The six dev-cluster siblings stay byte-untouched
# and the suite demands NOTHING of them either way — but their byte-pin vs the
# committed baseline legitimately reddens the fleet-wide oauth:false sweep the
# owner REJECTED. C08 is the LAST chunk: pre-C08 tree, the oauth-halves are
# the ONLY reds (tagged [C08]); after C08 dev the suite ends 0 fail with no
# designed-reds.
#
# Wave 8 (owner instruction 2026-12-09, outside the C01–C08 chunk sequence —
# tag [SYNC-ID]): both tiers now DELIVER ACTUAL_BUDGET_SYNC_ID. The C02-era
# premise (budget selection rides the key's per-budget file grant, so the sync id
# stays absent) is falsified by the live probe — an authenticating key still
# failed every tool call on the example budget id baked into the image. So the
# s7 leg INVERTS (absent-required -> Secret-sourced-present-required on both
# tiers, plain-env literal forbidden), the s5 [C07] per-entry secrets count goes
# 1 -> 2 (both from the one release-prefixed Secret, hence its map is keyed by
# Secret+key now), and the s5 [C03] template shape leg additionally requires the
# mcp-key ExternalSecret to pull the item's username field into
# ACTUAL_BUDGET_SYNC_ID. The sync id is NOT a credential, but it stays out of git
# by owner ruling: one Bitwarden item (password = key, username = sync id) is the
# single source, so the UUID-literal sweeps stay at zero hits. Wave 7's "C08 is
# the last chunk" claim is superseded by this paragraph; the suite still ends 0
# fail with no designed-reds.
#
# Hermetic (per the chunks' Tests sections): greps + python3/PyYAML structure
# asserts only; no cluster access, no helm in this suite. The render checks
# (the C04 live-path proof, the bri/umbrella byte-parity, the collision and
# generated-not-literal renders) are plan Commands run by dev/review and quoted
# in commands_run — the home-dead-image-refs.sh division of labor.
#
# Unpinned by design (the 0.4.2 stale-pin lesson, DECISIONS 2026-11-24):
# the s-stefanov image tag is asserted by FORMAT only (never a tag value —
# the value is the dev-time live registry query); the Bitwarden UUIDs are
# asserted by FORM (8-4-4-4-4 hex) and count-based 1:1 pairing, never as
# literals here — the exact values are proven by the C04 live-path render
# (the real UUID resolved through the per-app valuesObject path).
#
# The proxy-local values define the YAML anchor `port` twice (qbittorrent 8080
# + the backup entry's 80): legal YAML, which PyYAML refuses; this suite
# tolerates redefinitions (last definition wins, as lenient parsers do).
#
# Each check prints one pass/fail line; any fail makes the script exit
# non-zero. Run from anywhere in the worktree:
#   bash tests/services/actual-budget-wuulf-mcp.sh
# Gate greps (machine-readable, per the wave-7 brief):
#   C08 pre-dev shape: every red line names [C08] —
#     bash tests/services/actual-budget-wuulf-mcp.sh | grep '^fail: ' | grep -vF '[C08]'   => empty
#   C08 review / final gate (last chunk, no designed-reds):
#     bash tests/services/actual-budget-wuulf-mcp.sh | grep -c '^fail: '  => 0

set -u

cd "$(git rev-parse --show-toplevel)" || { echo "fail: cannot resolve repo root via git"; exit 2; }

HOMEV="services/home/prod/values.yaml"
CV="custom-values/home/prod-values.yaml"
PL="services/proxy-local/prod/values.yaml"
PR="services/proxy-remote/prod/values.yaml"
CHART="charts/actualbudget/values.yaml"
SSO_SHARED="services/home/prod/templates/secret-actualbudget-sso.yaml"
SSO_RELEASE="charts/actualbudget/templates/secret-actualbudget-sso-release.yaml"
OCJC=".opencode/opencode.jsonc"
OVERV=".rulesync/rules/overview.md"
AGMD="AGENTS.md"

for f in "$HOMEV" "$CV" "$PL" "$PR" "$CHART" "$OCJC" "$OVERV" "$AGMD"; do
  [ -f "$f" ] || { echo "fail: precondition: $f is missing"; exit 1; }
done
python3 -c 'import yaml' 2>/dev/null || { echo "fail: precondition: python3 with PyYAML is unavailable"; exit 1; }

WORK=$(mktemp -d /tmp/opencode/actual-budget-wuulf-mcp.XXXXXX) || { echo "fail: mktemp failed"; exit 2; }
trap 'rm -rf "$WORK"' EXIT
LOG="$WORK/lines.log"
: > "$LOG"

pass() { printf 'pass: %s\n' "$1" | tee -a "$LOG"; }
fail() { printf 'fail: %s\n' "$1" | tee -a "$LOG"; }

# want_count <needle> <file> <n> <label> — literal fixed-string count.
want_count() {
  local n
  n=$(grep -cF -- "$1" "$2" 2>/dev/null || true)
  if [ "${n:-0}" -eq "$3" ]; then
    pass "$4 (count $n == $3)"
  else
    fail "$4 (count ${n:-0}, want $3; needle: $1 in $2)"
  fi
}

# want_min <needle> <file> <n> <label> — literal fixed-string count >= n.
want_min() {
  local n
  n=$(grep -cF -- "$1" "$2" 2>/dev/null || true)
  if [ "${n:-0}" -ge "$3" ]; then
    pass "$4 (count $n >= $3)"
  else
    fail "$4 (count ${n:-0}, want >= $3; needle: $1 in $2)"
  fi
}

# want_dir_regex <regex> <dir> <n> <label> — extended-regex match-line count
# across a directory tree. A missing directory is a fail, not a silent 0 (a
# sweep must not pass on a tree that cannot be read).
want_dir_regex() {
  [ -d "$2" ] || { fail "$4 (directory $2 is missing — the sweep is unassessable)"; return; }
  local n
  n=$(grep -rnE -- "$1" "$2" 2>/dev/null | wc -l)
  if [ "${n:-0}" -eq "$3" ]; then
    pass "$4 (count $n == $3)"
  else
    fail "$4 (count ${n:-0}, want $3; regex: $1 in $2)"
  fi
}

# --- s2 shell leg [C03 AC5 — kept by C04] ------------------------------------
# wuulf is not exposed on proxy-remote (the 2026-11-26 owner instruction): the
# string must be absent from the file at ANY position, so a re-added entry
# fails even outside proxy.subdomains. The unreadable-file guard is the s2
# python leg below (a parse failure is a fail, not a pass).
want_count 'wuulf-budget' "$PR" 0 's2 [C03]: the string wuulf-budget is absent from the proxy-remote values file (a re-added entry fails)'

# --- s6 shell legs [C03 AC5 stale-name sweep + C04 hygiene] ------------------
# The owner rename (actual-budget-mcp / actual-budget-mcp-key ->
# actualbudget-mcp-bearer / actualbudget-mcp-key): a stale reference must not
# survive anywhere in the tracked service / chart / custom-values surface. The
# C03-kept pod-local volume name actual-budget-mcp-data is NOT a stale
# reference (the chunk: it is not a cluster object), so the sweep matches the
# old item names at a non-dash boundary only. The C04 hivetools KEY rename
# actual-budget -> wuulf-budget is pinned separately in s5 (a map key the
# stale regex below intentionally does not match).
STALE_RX='actual-budget-mcp([^a-z-]|$)|actual-budget-mcp-key|claimName:[[:space:]]*actual-budget-mcp-data'
want_dir_regex "$STALE_RX" services/ 0 's6 [AC5]: the old names (actual-budget-mcp / actual-budget-mcp-key / the old claimName reference) are absent from every services/ file (stale-reference sweep)'
want_dir_regex "$STALE_RX" charts/ 0 's6 [AC5]: the old names are absent from every charts/ file (stale-reference sweep)'
want_dir_regex "$STALE_RX" custom-values/ 0 's6 [AC5]: the old names are absent from every custom-values/ file (stale-reference sweep)'
# [C07 bearer sweep]: the retired chain must leave ZERO references in the
# deployed surface (ticket records under .agents/ are excepted by scope —
# history lives there). The suite itself is in tests/, outside these dirs.
BEARER_RX='--enable-bearer|mcp-bearer|BEARER_TOKEN|075f18ca-a137-415a-9296-b50e0033589c'
want_dir_regex "$BEARER_RX" services/ 0 's6 [C07]: no bearer-chain reference (--enable-bearer / mcp-bearer / BEARER_TOKEN / the bearer item UUID) anywhere in services/ (C07 AC2 — the chain is DELETED, not parked)'
want_dir_regex "$BEARER_RX" charts/ 0 's6 [C07]: no bearer-chain reference anywhere in charts/ (the bearer ExternalSecret template and its sentinel must be gone)'
want_dir_regex "$BEARER_RX" custom-values/ 0 's6 [C07]: no bearer-chain reference anywhere in custom-values/ (the bearer UUID mirror line must be gone)'
want_count 'OVERRIDE_VIA_CUSTOM_VALUES' "$CV" 0 's6 [AC4]: the custom-values file carries no sentinel VALUES (every mirror is a real UUID)'

# Real Bitwarden UUIDs live only in custom-values/ — the chart and the service
# values files carry sentinels (a UUID literal in a tracked file is the leak
# this leg catches; the C03 round ran the same check as a dev command, C04
# pins it in-suite). Scoped to the files this ticket touches: unrelated files
# elsewhere in the tree (services/monitoring, charts/llama-swap tests) carry
# legitimate UUID-shaped strings, so a repo-wide sweep would be false-red.
UUID_RX='[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
want_dir_regex "$UUID_RX" charts/actualbudget 0 's6 [C04]: no UUID literal anywhere in charts/actualbudget (the chart carries only OVERRIDE_VIA_CUSTOM_VALUES sentinels)'
NUUID=$(grep -cE -- "$UUID_RX" services/home/prod/values.yaml 2>/dev/null || true)
if [ "${NUUID:-0}" -eq 0 ]; then
  pass "s6 [C04]: no UUID literal in the home service values (the hivetools entry and per-app blocks stay sentinel-clean)"
else
  fail "s6 [C04]: $NUUID UUID-shaped line(s) in services/home/prod/values.yaml — real UUIDs belong only in custom-values/"
fi

# --- s4 shell legs [C01 AC2/R2 — the plan Commands R2 validation line] -------
# The broken 01-enable-openid step must not migrate into the shared chart
# (a future chart change adding initContainers is the recorded R2 fallback);
# the SSO envFrom wiring the chart-field copy inherits must stay (C04: the
# CHART default still names the shared object — only the wuulf per-app block
# overrides it, pinned in s5).
want_count 'enable-openid' "$CHART" 0 's4 [R2]: charts/actualbudget values carry no enable-openid reference (the broken step lives only in the umbrella block)'
want_min 'name: "actualbudget-sso-secret"' "$CHART" 1 's4 [R2]: the SSO envFrom wiring the chart default keeps (secretRef -> actualbudget-sso-secret) is present in the chart values (bri-budget relies on it)'

# --- s8 [C06] shell leg: committed baseline of the project config ------------
# Byte-parity of the six pre-C06 dev-cluster entries is asserted in python
# against this extract; an empty extract fails that leg rather than passing it
# vacuously (the unreadable-baseline rule this suite already applies to sweeps).
git show origin/main:.opencode/opencode.jsonc > "$WORK/ocj-origin.jsonc" 2>/dev/null \
  || git show main:.opencode/opencode.jsonc > "$WORK/ocj-origin.jsonc" 2>/dev/null \
  || : > "$WORK/ocj-origin.jsonc"
# [C07] wave-5-merged baseline (HEAD) for the insertion-discipline leg: at
# C07 dev/review time the change is uncommitted, so HEAD is the pre-C07 state;
# after the coordinator commit the leg compares the file with itself and stays
# green (insertion-discipline pins survive their own landing, like the
# origin/main sibling pin).
git show HEAD:.opencode/opencode.jsonc > "$WORK/ocj-head.jsonc" 2>/dev/null || : > "$WORK/ocj-head.jsonc"

# --- s1-s8: python structure asserts -----------------------------------------
python3 - "$HOMEV" "$CV" "$PL" "$PR" "$CHART" "$SSO_SHARED" "$SSO_RELEASE" "$OCJC" "$WORK/ocj-origin.jsonc" "$OVERV" "$AGMD" "$WORK/ocj-head.jsonc" 2>>"$LOG" <<'PY' | tee -a "$LOG"
import json, os, re, sys, yaml
from yaml.events import AliasEvent, ScalarEvent, SequenceStartEvent, MappingStartEvent

homev, cvp, plp, prp, chartv, sso_shared_p, sso_release_p, ocj_p, ocj0_p, ov_p, ag_p, ocjh_p = sys.argv[1:13]

def ok(msg):
    print(f'pass: {msg}')

def bad(msg):
    print(f'fail: {msg}')

SENTINEL = 'OVERRIDE_VIA_CUSTOM_VALUES'
UUID_RE = re.compile(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}')

def is_uuid(v):
    return isinstance(v, str) and bool(UUID_RE.fullmatch(v)) and v != SENTINEL

# Tolerant of duplicate anchor definitions (see header). Everything else is
# the SafeLoader behaviour, so it is safe for all five files.
class TolerantLoader(yaml.SafeLoader):
    def compose_node(self, parent=None, index=None):
        if self.check_event(AliasEvent):
            event = self.get_event()
            anchor = event.anchor
            if anchor not in self.anchors:
                raise yaml.composer.ComposerError(None, None, "found undefined alias %r" % anchor, event.start_mark)
            return self.anchors[anchor]
        event = self.peek_event()
        anchor = event.anchor
        self.descend_resolver(parent, index)
        if self.check_event(ScalarEvent):
            node = self.compose_scalar_node(anchor)
        elif self.check_event(SequenceStartEvent):
            node = self.compose_sequence_node(anchor)
        elif self.check_event(MappingStartEvent):
            node = self.compose_mapping_node(anchor)
        self.ascend_resolver()
        return node

def load(path):
    try:
        d = yaml.load(open(path), Loader=TolerantLoader)
    except Exception as ex:
        bad(f'precondition: {path} does not parse ({ex}) — its checks are unassessable')
        return None
    if not isinstance(d, dict):
        bad(f'precondition: {path} did not parse to a mapping')
        return None
    return d

def find_keys(obj, key):
    out = []
    if isinstance(obj, dict):
        if key in obj:
            out.append(obj)
        for v in obj.values():
            out.extend(find_keys(v, key))
    elif isinstance(obj, list):
        for v in obj:
            out.extend(find_keys(v, key))
    return out

home = load(homev)
cv = load(cvp)
pl = load(plp)
pr = load(prp)
chart = load(chartv)

# --- s1 [C01 AC1/AC3]: the three home service values entries -----------------
if home is not None:
    w = (home.get('charts') or {}).get('wuulf-budget')
    if not isinstance(w, dict):
        bad('s1 [AC1/AC3]: charts.wuulf-budget entry missing from the home service values')
    else:
        diffs = [f'{k}: got {w.get(k)!r}, want {v!r}' for k, v in
                (('chart', 'actualbudget'), ('ServerSideApply', 'true'), ('namespace', 'default'))
                if w.get(k) != v]
        if diffs:
            bad('s1 [AC1/AC3]: charts.wuulf-budget entry shape wrong — ' + '; '.join(diffs))
        else:
            ok('s1 [AC1/AC3]: charts.wuulf-budget is the actualbudget chart: entry (namespace default, ServerSideApply "true")')

    s = ((home.get('ingress') or {}).get('subdomains') or {}).get('wuulf-budget')
    if not isinstance(s, dict):
        bad('s1 [AC3]: ingress.subdomains.wuulf-budget entry missing from the home service values')
    else:
        diffs = [f'{k}: got {s.get(k)!r}, want {v!r}' for k, v in
                (('service', 'home-wuulf-budget'), ('port', 5006)) if s.get(k) != v]
        if diffs:
            bad('s1 [AC3]: ingress.subdomains.wuulf-budget shape wrong — ' + '; '.join(diffs))
        else:
            ok('s1 [AC3]: ingress.subdomains.wuulf-budget points at service home-wuulf-budget port 5006')

    b = home.get('wuulf-budget')
    at = ((b or {}).get('app-template') or {}).get('global') or {} if isinstance(b, dict) else {}
    if at.get('nameOverride') == 'wuulf-budget':
        ok('s1 [AC1]: the top-level wuulf-budget app-template block sets global.nameOverride wuulf-budget')
    else:
        bad(f's1 [AC1]: top-level wuulf-budget app-template block missing or wrong (nameOverride got {at.get("nameOverride")!r}, want "wuulf-budget")')
else:
    bad('s1: unassessable — the home service values did not parse (see precondition fail above)')

# --- s2 [C01 AC3 + C03 absence]: the proxy pair -------------------------------
if pl is not None:
    e = ((pl.get('proxy') or {}).get('subdomains') or {}).get('wuulf-budget')
    if not isinstance(e, dict):
        bad('s2 [AC3]: proxy-local proxy.subdomains.wuulf-budget entry missing')
    else:
        diffs = []
        if e.get('target') != 'wuulf-budget':
            diffs.append(f'target: got {e.get("target")!r}, want "wuulf-budget"')
        path_ = e.get('ssoRedirectPath') or ''
        if 'client_id=actualbudget' not in path_:
            diffs.append('ssoRedirectPath lacks client_id=actualbudget')
        if 'wuulf-budget' not in path_:
            diffs.append('ssoRedirectPath carries no wuulf-budget redirect URI')
        if e.get('loginSubDomain') != 'login':
            diffs.append(f'loginSubDomain: got {e.get("loginSubDomain")!r}, want "login"')
        if diffs:
            bad('s2 [AC3]: proxy-local wuulf-budget entry shape wrong — ' + '; '.join(diffs))
        else:
            ok('s2 [AC3]: proxy-local wuulf-budget carries the actualbudget SSO redirect (client_id=actualbudget, the wuulf redirect URI) with target + loginSubDomain login')

# [C03 absence leg, kept unchanged by C04]: wuulf stays local-only. The assert
# fails on a re-added entry at ANY position (the shell grep covers the raw
# file; this tree scan covers non-proxy placement) and must NOT pass on an
# unreadable file (a parse failure below is a fail, not a pass).
if pr is not None:
    stray = find_keys(pr, 'wuulf-budget')
    if stray:
        e = ((pr.get('proxy') or {}).get('subdomains') or {}).get('wuulf-budget')
        bad(f's2 [C03]: wuulf-budget is PRESENT in the proxy-remote values ({len(stray)} tree occurrence(s); the proxy.subdomains entry: {e!r}) — C03 removes it; wuulf stays on proxy-local only')
    else:
        ok('s2 [C03]: the proxy-remote values carry NO wuulf-budget entry anywhere in the tree (the C01 enabled: true entry is removed; the proxy-local entry stands)')

if pl is None:
    bad('s2: unassessable — the proxy-local values did not parse (see precondition fail above)')
if pr is None:
    bad('s2 [C03]: unassessable — the proxy-remote values did not parse; an absence assert must not pass on an unreadable file')

# --- s3 [C01 AC4, now LOAD-BEARING under C04]: the wuulf per-app SSO UUID ----
# Under C04 this per-app value is what the per-release SSO template resolves
# through the Application's valuesObject — the placement the live Application
# spec actually carries (EXPLORE 2026-11-27 mechanism correction).
if cv is not None and home is not None:
    v = ((cv.get('wuulf-budget') or {}).get('bitwardenIds') or {}).get('actualbudget-sso-secret')
    if is_uuid(v):
        ok('s3 [AC4/C04]: custom-values wuulf-budget.bitwardenIds.actualbudget-sso-secret is a UUID-form value (not a sentinel) — the per-app delivery path the per-release template reads')
    else:
        bad(f's3 [AC4/C04]: custom-values wuulf-budget.bitwardenIds.actualbudget-sso-secret got {v!r}, want a UUID-form non-sentinel value')

    t = (home.get('bitwardenIds') or {}).get('actualbudget-sso-secret')
    if t == SENTINEL:
        ok('s3 [AC4]: the pre-existing top-level bitwardenIds.actualbudget-sso-secret sentinel exists in the home service values (the shared umbrella template still resolves through top-level)')
    else:
        bad(f's3 [AC4]: the top-level bitwardenIds.actualbudget-sso-secret sentinel is missing or not a sentinel (got {t!r})')
elif cv is None or home is None:
    bad('s3: unassessable — one of custom-values / the home service values did not parse (see precondition fail above)')

# --- s4 [C01 AC2/R2]: the initContainer criterion, per-instance by ----------
# construction: the shared chart clean, the wuulf blocks clean, the umbrella
# block's broken step still present (untouched), bri-budget untouched.
if chart is not None:
    n = len(find_keys(chart, 'initContainers'))
    if n == 0:
        ok('s4 [R2]: the charts/actualbudget value tree carries no initContainers key anywhere (the chart-field copy inherits none)')
    else:
        bad(f's4 [R2]: the charts/actualbudget value tree carries {n} initContainers key(s) — a future chart change must not add one to wuulf (the recorded R2 fallback fires)')
if home is not None:
    wch = (home.get('charts') or {}).get('wuulf-budget')
    if isinstance(wch, dict):
        n = len(find_keys(wch, 'initContainers'))
        if n == 0:
            ok('s4 [R2]: the charts.wuulf-budget entry carries no initContainers key')
        else:
            bad(f's4 [R2]: the charts.wuulf-budget entry carries {n} initContainers key(s)')
    else:
        bad('s4 [R2]: unassessable — charts.wuulf-budget entry missing (see s1)')

    wb = home.get('wuulf-budget')
    if isinstance(wb, dict):
        n = len(find_keys(wb, 'initContainers'))
        if n == 0:
            ok('s4 [R2]: the wuulf-budget app-template block carries no initContainers key (the broken 01-enable-openid step stays out of wuulf)')
        else:
            bad(f's4 [R2]: the wuulf-budget app-template block carries {n} initContainers key(s) — the R2 criterion fails')
    else:
        bad('s4 [R2]: unassessable — the wuulf-budget block is missing (see s1)')

    ic = (((home.get('actualbudget') or {}).get('controllers') or {}).get('actual') or {}).get('initContainers') or {}
    args = ic.get('01-enable-openid', {}).get('args') if isinstance(ic.get('01-enable-openid'), dict) else None
    if isinstance(args, list) and any('enable-openid' in a for a in args):
        ok('s4 [R2]: the umbrella actualbudget block STILL carries the 01-enable-openid initContainer (the per-instance fix must not have touched instance 1)')
    else:
        bad('s4 [R2]: the umbrella actualbudget block lost its 01-enable-openid initContainer — the fix must stay per-instance (instance 1 untouched)')

    bb = home.get('bri-budget')
    if isinstance(bb, dict):
        no_ic = len(find_keys(bb, 'initContainers')) == 0
        no_override = ((bb.get('app-template') or {}).get('global') or {}).get('nameOverride') == 'bri-budget'
        if no_ic and no_override:
            ok('s4 [R2]: the bri-budget block is untouched (nameOverride intact, no initContainers — instance 2 unchanged)')
        else:
            bad(f's4 [R2]: the bri-budget block drifted (no-initContainers {no_ic}, nameOverride intact {no_override})')
    else:
        bad('s4 [R2]: the bri-budget block is missing — regression')
if chart is None:
    bad('s4: unassessable — the chart values did not parse (see precondition fail above)')

# --- s5 [C02 AC1/AC4/AC5 + C03 + C04]: gates, the renamed mcp entry, --------
# template shapes, and the per-release SSO wiring. The C02 entry invariants
# stand (enabled, image format, transport, args incl. the --enable-write
# absence, env, the mcp container, the security floor, the exact 2-entry
# release-prefixed secrets wiring, the claimName); C04 re-pins the hivetools
# entry KEY and adds the sso gate / per-release template / envFrom legs.

if chart is not None:
    mg = chart.get('mcp')
    if isinstance(mg, dict) and mg.get('enabled') is False:
        ok('s5 [C03]: the chart default is mcp.enabled false (the per-instance opt-in gate, OFF by default — bri-budget and home-actualbudget render NONE of the MCP objects)')
    else:
        bad(f's5 [C03]: the chart default mcp.enabled got {mg.get("enabled") if isinstance(mg, dict) else "no mcp key"} — want false')

    # [C04] nil-safe gate vocabulary (same law as mcp.enabled): absent or false
    # both keep the template closed; a truthy chart default would open the SSO
    # gate on every release of the shared chart.
    sg = chart.get('sso')
    if sg is None or (isinstance(sg, dict) and sg.get('perReleaseSecret') is False):
        ok('s5 [C04]: the chart default keeps sso.perReleaseSecret closed (absent or false — a truthy chart default would render the per-release SSO secret on every release)')
    else:
        bad(f's5 [C04]: the chart default sso.perReleaseSecret got {sg!r} — want absent or perReleaseSecret false')

if home is not None:
    wb = home.get('wuulf-budget')
    wbm = (wb or {}).get('mcp') if isinstance(wb, dict) else None
    if isinstance(wbm, dict) and wbm.get('enabled') is True:
        ok('s5 [C03]: the wuulf-budget per-instance block sets mcp.enabled true (the ONLY instance that enables the gate)')
    else:
        bad(f's5 [C03]: the wuulf-budget block lacks mcp.enabled true (got {wbm.get("enabled") if isinstance(wbm, dict) else "no mcp key"})')

    wbs = (wb or {}).get('sso') if isinstance(wb, dict) else None
    if isinstance(wbs, dict) and wbs.get('perReleaseSecret') is True:
        ok('s5 [C04]: the wuulf-budget per-instance block sets sso.perReleaseSecret true (the ONLY instance that opens the per-release SSO gate — the wuulf-only ruling)')
    else:
        bad(f's5 [C04]: the wuulf-budget block lacks sso.perReleaseSecret true (got {wbs.get("perReleaseSecret") if isinstance(wbs, dict) else "no sso key"})')

    for inst in ('bri-budget', 'actualbudget'):
        b = home.get(inst)
        bm = (b or {}).get('mcp') if isinstance(b, dict) else None
        if isinstance(bm, dict) and bm.get('enabled') is True:
            bad(f's5 [C03]: the {inst} block sets mcp.enabled true — the gate must be true ONLY in the wuulf block')
        else:
            ok(f's5 [C03]: the {inst} block does not enable the mcp gate (only wuulf does)')
        bs = (b or {}).get('sso') if isinstance(b, dict) else None
        if isinstance(bs, dict) and bs.get('perReleaseSecret') is True:
            bad(f's5 [C04]: the {inst} block sets sso.perReleaseSecret true — the per-release SSO gate must be true ONLY in the wuulf block (a flip without re-pointing envFrom is the documented CreateContainerConfigError trap)')
        else:
            ok(f's5 [C04]: the {inst} block does not open the sso perReleaseSecret gate (only wuulf does)')

# [C04 rename]: the hivetools entry KEY. Derived names (MCPServer
# mcp-wuulf-budget, proxy Service mcp-mcp-wuulf-budget-proxy, ingress path
# /wuulf-budget) come from this key per charts/hivetools/templates/
# generic-mcpserver.yaml + generic-mcp-ingress.yaml — assert BOTH halves: the
# new key present AND the old key absent (a rename, not an add).
mcpmap = ((home or {}).get('hivetools') or {}).get('mcp') if home is not None else None
if not isinstance(mcpmap, dict):
    bad('s5 [C04]: unassessable — the home service values carry no hivetools.mcp map')
else:
    if 'wuulf-budget' in mcpmap:
        ok('s5 [C04]: the hivetools.mcp map carries the key wuulf-budget (derives MCPServer mcp-wuulf-budget, path /wuulf-budget, proxy mcp-mcp-wuulf-budget-proxy)')
    else:
        bad(f's5 [C04]: the hivetools.mcp map lacks the key wuulf-budget (keys: {sorted(mcpmap)}) — the C04 rename has not landed')
    if 'actual-budget' in mcpmap:
        bad('s5 [C04]: the hivetools.mcp map STILL carries the old key actual-budget — the owner ruling is a RENAME (the old object set mcp-actual-budget / path /actual-budget must not keep rendering)')
    else:
        ok('s5 [C04]: the old hivetools.mcp key actual-budget is absent (a rename, not an add — no second server keeps the old public path)')
    # [C05 key-set]: BOTH tier keys present, the old name still absent. The
    # map's TOTAL key count stays unpinned on purpose (chunks/C05.md Tests:
    # other tickets may add home entries — only this pair is this ticket's).
    if 'wuulf-budget-admin' in mcpmap:
        ok('s5 [C05]: the hivetools.mcp map carries the key wuulf-budget-admin (derives MCPServer mcp-wuulf-budget-admin, path /wuulf-budget-admin, proxy mcp-mcp-wuulf-budget-admin-proxy)')
    else:
        bad(f's5 [C05]: the hivetools.mcp map lacks the key wuulf-budget-admin (keys: {sorted(mcpmap)}) — the C05 admin tier has not landed')

if home is not None:
    # [C05 factor]: the shared-polarity per-entry legs run once per tier key
    # (chunks/C05.md Tests). The readonly tier keeps its pre-C05 criterion
    # tags; every admin-tier and cross-entry leg carries [C05] so the C05-
    # review gate can assert "every fail names [C06]" while the admin entry
    # is still unimplemented (the C03/C04 designed-red pattern).
    def entry_envmap(e):
        env = e.get('env')
        if isinstance(env, list):
            return {it['name']: it.get('value') for it in env if isinstance(it, dict) and 'name' in it}
        return dict(env) if isinstance(env, dict) else {}

    def entry_block(key, e, admin):
        """Per-entry legs for one hivetools.mcp tier key; returns its env map."""
        def t(base):
            return 's5 [C05]' if admin else base
        who = f'mcp.{key}'
        if not isinstance(e, dict):
            if admin:
                bad(f's5 [C05]: unassessable — hivetools.{who} entry missing (the C05 admin tier has not landed)')
            else:
                bad('s5 [AC1/AC4]: unassessable — hivetools.mcp.wuulf-budget entry missing (see the rename leg above)')
            return None

        if e.get('enabled') is True:
            ok(f'{t("s5 [AC1]")}: {who} is enabled: true')
        else:
            bad(f'{t("s5 [AC1]")}: {who} enabled got {e.get("enabled")!r}, want true')

        # FORMAT only — the tag VALUE is the dev-time live Docker Hub query
        # (the 0.4.2 lexicographic lesson); pinning a value here would
        # re-create the stale-pin bug. The pair's byte-equality is its own
        # cross-entry leg below; C05 AC2 keeps both entries tag-literal-free.
        img = e.get('image')
        m = re.fullmatch(r'sstefanov/actual-mcp:([A-Za-z0-9][A-Za-z0-9._-]*)', img) if isinstance(img, str) else None
        if not m:
            bad(f'{t("s5 [AC4]")}: {who} image got {img!r}, want sstefanov/actual-mcp:<pinned-tag>')
        elif m.group(1) in ('latest', 'main'):
            bad(f'{t("s5 [AC4]")}: {who} image tag {m.group(1)!r} is a rolling alias — the pin must be a concrete version tag')
        else:
            ok(f'{t("s5 [AC4]")}: {who} image is sstefanov/actual-mcp:{m.group(1)} — a pinned non-rolling tag (format asserted; the value is the live registry query)')

        if e.get('transport') == 'streamable-http':
            ok(f'{t("s5 [AC1]")}: {who} transport is streamable-http')
        else:
            bad(f'{t("s5 [AC1]")}: {who} transport got {e.get("transport")!r}, want streamable-http')

        if e.get('mcpPort') == 3000:
            ok(f's5 [C05]: {who} mcpPort is 3000 (the ToolHive container port; the ingress fronts the proxy Service on 8080, never this)')
        else:
            bad(f's5 [C05]: {who} mcpPort got {e.get("mcpPort")!r}, want 3000')

        args = e.get('args') or []
        if not isinstance(args, list):
            args = [args]
        if '--sse' not in args:
            bad(f'{t("s5 [AC1]")}: {who} args lack --sse (got {args})')
        else:
            ok(f'{t("s5 [AC1]")}: {who} args carry --sse')
        # [C07 INVERSION]: --enable-bearer was retired by the 2026-12-07 owner
        # ruling (credential-free clients — the only credential is the
        # server-side Actual key). Presence now FAILS.
        if '--enable-bearer' in args:
            bad(f's5 [C07]: {who} args still carry --enable-bearer — client bearer auth is RETIRED (owner ruling 2026-12-07: credentials go in the MCP server, endpoint is credential-free like the platform fleet)')
        else:
            ok(f's5 [C07]: {who} args carry no --enable-bearer (credential-free client posture, C07 AC1)')
        want_args = ['--sse', '--enable-write'] if admin else ['--sse']
        if args == want_args:
            ok(f's5 [C07]: {who} args are EXACTLY {want_args} (C07 AC1 exact list)')
        else:
            bad(f's5 [C07]: {who} args got {args}, want exactly {want_args}')
        # Per-entry polarity (C05): the flag's ABSENCE is the read-only tier
        # boundary, its PRESENCE the deliberate second tier — the owner ruling
        # makes the flag, not the token, the boundary.
        if admin:
            if '--enable-write' not in args:
                bad(f's5 [C05]: {who} args lack --enable-write — the admin tier IS this flag (C07 keeps it: the sole tier marker in the two-arg list ["--sse", "--enable-write"])')
            else:
                ok(f's5 [C05]: {who} args carry --enable-write — the admin tier marker')
        else:
            if '--enable-write' in args:
                bad(f's5 [AC5]: {who} args carry --enable-write — the read-only tier is defined by the ABSENCE of this flag (it belongs to mcp.wuulf-budget-admin only)')
            else:
                ok(f's5 [AC5]: {who} args lack --enable-write — the per-entry read-only tier boundary holds')

        envmap = entry_envmap(e)
        su = envmap.get('ACTUAL_SERVER_URL')
        if isinstance(su, str) and 'home-wuulf-budget.default.svc:5006' in su:
            ok(f'{t("s5 [AC4]")}: {who} ACTUAL_SERVER_URL resolves to the C01 in-cluster service (home-wuulf-budget.default.svc:5006)')
        else:
            bad(f'{t("s5 [AC4]")}: {who} ACTUAL_SERVER_URL got {su!r}, want a value resolving to home-wuulf-budget.default.svc:5006')

        dd = envmap.get('ACTUAL_DATA_DIR')
        pts = (e.get('podTemplateSpec') or {}).get('spec') or {}
        containers = [c for c in (pts.get('containers') or []) if isinstance(c, dict)]
        mcp_c = [c for c in containers if c.get('name') == 'mcp']
        if not mcp_c:
            bad(f'{t("s5 [AC4]")}: {who} has no container named mcp in podTemplateSpec — the ToolHive contract names the override container mcp')
        elif isinstance(dd, str):
            mounts = [vm for c in mcp_c for vm in (c.get('volumeMounts') or []) if isinstance(vm, dict)]
            match = [vm for vm in mounts if vm.get('mountPath') == dd]
            vols = {v.get('name'): v for v in (pts.get('volumes') or []) if isinstance(v, dict)}
            if not match:
                bad(f'{t("s5 [AC4]")}: {who} ACTUAL_DATA_DIR {dd!r} matches no volumeMount mountPath (mounts: {[vm.get("mountPath") for vm in mounts]})')
            else:
                vn = match[0].get('name')
                v0 = vols.get(vn)
                if admin:
                    # C05 AC4: an emptyDir volume named mcp-data mounted at
                    # /data — disposable client cache, durable state is the
                    # server-side CRDT log (DECISIONS 2026-12-06).
                    if vn != 'mcp-data':
                        bad(f's5 [C05]: {who} data volume is named {vn!r}, want mcp-data (the C05 AC4 emptyDir volume name)')
                    elif not isinstance(v0, dict) or not isinstance(v0.get('emptyDir'), dict):
                        bad(f's5 [C05]: {who} data volume {vn!r} is not an emptyDir (got {v0!r})')
                    else:
                        ok(f's5 [C05]: {who} mounts emptyDir mcp-data at {dd!r} (the disposable-cache shape; the readonly tier keeps its PVC claim)')
                else:
                    pvc0 = (v0 or {}).get('persistentVolumeClaim') if isinstance(v0, dict) else None
                    is_pvc = isinstance(pvc0, dict)
                    cn = pvc0.get('claimName') if is_pvc else None
                    if not is_pvc:
                        bad(f's5 [AC4]: {who} the volume {vn!r} mounted at {dd!r} is not a persistentVolumeClaim entry')
                    elif cn != 'home-wuulf-budget-mcp-data':
                        bad(f's5 [C03]: {who} the data volume claimName got {cn!r}, want home-wuulf-budget-mcp-data (the release-prefixed name the moved PVC template renders)')
                    else:
                        ok(f's5 [AC4/C03]: {who} ACTUAL_DATA_DIR {dd!r} equals the data volume mount path, a persistentVolumeClaim with claimName home-wuulf-budget-mcp-data (the release-prefixed 5Gi cache PVC; the pod-local volume name actual-budget-mcp-data is kept per the C03 ruling — not a cluster object)')
        else:
            bad(f'{t("s5 [AC4]")}: {who} ACTUAL_DATA_DIR env missing or not a string (got {dd!r})')

        if mcp_c:
            sc = mcp_c[0].get('securityContext') or {}
            # The repo-standard security floor (helm-chart-creation: every
            # container drops ALL capabilities) plus the full non-root block
            # C05 AC3 pins equal across the tier pair. fsGroup stays on the
            # admin tier for clone fidelity — harmless on an emptyDir.
            caps = ((sc.get('capabilities') or {}).get('drop') or [])
            pod_sc = pts.get('securityContext') or {}
            diffs = []
            if sc.get('runAsUser') != 65532:
                diffs.append(f'runAsUser got {sc.get("runAsUser")!r}, want 65532')
            if sc.get('runAsGroup') != 65532:
                diffs.append(f'runAsGroup got {sc.get("runAsGroup")!r}, want 65532')
            if sc.get('runAsNonRoot') is not True:
                diffs.append(f'runAsNonRoot got {sc.get("runAsNonRoot")!r}, want true')
            if sc.get('allowPrivilegeEscalation') is not False:
                diffs.append(f'allowPrivilegeEscalation got {sc.get("allowPrivilegeEscalation")!r}, want false')
            if 'ALL' not in caps:
                diffs.append(f'capabilities drop got {caps!r}, want ALL')
            if pod_sc.get('fsGroup') != 65532:
                diffs.append(f'pod fsGroup got {pod_sc.get("fsGroup")!r}, want 65532')
            if diffs:
                bad(f'{t("s5 [repo-standard]")}: {who} security floor incomplete — ' + '; '.join(diffs))
            else:
                ok(f'{t("s5 [repo-standard]")}: {who} carries the security floor (runAsUser/runAsGroup 65532, runAsNonRoot, allowPrivilegeEscalation false, capabilities drop ALL, pod fsGroup 65532)')

        # [C07] + wave 8: exactly TWO entries, both from the same release-
        # prefixed Secret — the server-side Actual key, plus the budget sync id
        # that same Bitwarden item's username field carries. A re-added bearer
        # triple lands in `extra` and fails. Keyed by (Secret name, key) because
        # both entries share one Secret.
        sec = e.get('secrets')
        if not isinstance(sec, list) or len(sec) != 2:
            bad(f's5 [C07]: {who} secrets must be exactly the TWO home-wuulf-budget-mcp-key entries — the key and the sync id (2); got {sec!r}')
        else:
            smap = {(it.get('name'), it.get('key')): it for it in sec if isinstance(it, dict)}
            want = {
                ('home-wuulf-budget-mcp-key', 'ACTUAL_SESSION_TOKEN'): 'ACTUAL_SESSION_TOKEN',
                ('home-wuulf-budget-mcp-key', 'ACTUAL_BUDGET_SYNC_ID'): 'ACTUAL_BUDGET_SYNC_ID',
            }
            diffs = []
            for (sname, skey), tenv in want.items():
                it = smap.get((sname, skey))
                if not isinstance(it, dict):
                    diffs.append(f'{sname} -> {skey} entry missing')
                elif it.get('targetEnvName') != tenv:
                    diffs.append(f'{sname}/{skey}.targetEnvName got {it.get("targetEnvName")!r}, want {tenv!r}')
            extra = sorted(set(smap) - set(want))
            if extra:
                diffs.append(f'unexpected extra secret entries (a re-added bearer triple fails here): {extra}')
            if diffs:
                bad(f's5 [C07]: {who} secrets wiring is wrong — ' + '; '.join(diffs))
            else:
                ok(f's5 [C07]: {who} secrets carry exactly the two home-wuulf-budget-mcp-key entries -> ACTUAL_SESSION_TOKEN + ACTUAL_BUDGET_SYNC_ID (server-side key per the 2026-12-07 ruling; the sync id per the 2026-12-09 budget-not-found probe; release-prefixed target Secret untouched by the C04 key rename, OQ3 mapping)')
        return envmap

    e_ro = mcpmap.get('wuulf-budget') if isinstance(mcpmap, dict) else None
    e_ad = mcpmap.get('wuulf-budget-admin') if isinstance(mcpmap, dict) else None
    ctx_ro = entry_block('wuulf-budget', e_ro, False)
    ctx_ad = entry_block('wuulf-budget-admin', e_ad, True)

    # --- [C05 cross-entry] legs: the pair must agree where the shared design
    # says so, and must differ exactly on --enable-write / TTL / data volume.
    im_ro = e_ro.get('image') if isinstance(e_ro, dict) else None
    im_ad = e_ad.get('image') if isinstance(e_ad, dict) else None
    if im_ro is None:
        bad('s5 [C05]: same-tag leg unassessable — the readonly entry carries no image (see the entry legs)')
    elif im_ad is None:
        bad('s5 [C05]: same-tag leg unassessable — mcp.wuulf-budget-admin is not landed, so the C05 AC2 image equality cannot hold')
    elif im_ad != im_ro:
        bad(f's5 [C05]: admin image {im_ad!r} differs from the readonly pin {im_ro!r} — C05 clones by equality; the pin freeze (DECISIONS 2026-12-06) means NO bump rides the clone')
    else:
        ok(f's5 [C05]: both tier entries carry byte-equal images ({im_ad}) — equality-checked, never a tag literal (the 0.4.2 lesson, generalized across the pair)')

    su_ro = (ctx_ro or {}).get('ACTUAL_SERVER_URL')
    dd_ro = (ctx_ro or {}).get('ACTUAL_DATA_DIR')
    su_ad = (ctx_ad or {}).get('ACTUAL_SERVER_URL')
    dd_ad = (ctx_ad or {}).get('ACTUAL_DATA_DIR')
    if isinstance(su_ad, str) and isinstance(dd_ad, str) and (su_ad, dd_ad) == (su_ro, dd_ro):
        ok(f's5 [C05]: the pair\'s ACTUAL_SERVER_URL + ACTUAL_DATA_DIR are byte-equal ({su_ad}, {dd_ad}) — the admin tier talks to the same in-cluster service and cache path (C05 AC3)')
    else:
        bad(f's5 [C05]: the pair\'s env disagree (admin ACTUAL_SERVER_URL/ACTUAL_DATA_DIR {su_ad!r}/{dd_ad!r} vs readonly {su_ro!r}/{dd_ro!r}) — C05 AC3 clones both by equality')

    sec_ro = e_ro.get('secrets') if isinstance(e_ro, dict) else None
    sec_ad = e_ad.get('secrets') if isinstance(e_ad, dict) else None
    if not isinstance(sec_ro, list):
        bad('s5 [C05]: secrets-identity leg unassessable — the readonly entry has no secrets list (see the entry legs)')
    elif json.dumps(sec_ad) != json.dumps(sec_ro):
        bad(f's5 [C05]: the admin secrets list differs from the readonly entry\'s — the IDENTICAL key + sync-id pairs ARE the shared-credential design (post-C07: one server-side Actual key across the tiers, --enable-write the only boundary); admin got {sec_ad!r}')
    else:
        ok('s5 [C05]: the two entries\' secrets lists are byte-equal — the same home-wuulf-budget-mcp-key -> ACTUAL_SESSION_TOKEN + ACTUAL_BUDGET_SYNC_ID pairs on both (the shared-KEY design in config shape; C07 keeps this leg, wave 8 adds the second pair)')

    # TTL polarity (DECISIONS 2026-12-06): read-after-write where the writes
    # happen; the 60 s default stands where the designed drift lives.
    if ctx_ro is None:
        bad('s5 [C05]: readonly TTL-absence leg unassessable — the readonly entry env is unassessable (see the entry legs)')
    elif 'ACTUAL_SYNC_TTL_MS' in ctx_ro:
        bad(f's5 [C05]: the readonly entry carries ACTUAL_SYNC_TTL_MS ({ctx_ro.get("ACTUAL_SYNC_TTL_MS")!r}) — the 60000 default must stand there; the readonly tier trailing admin writes by up to one TTL is the designed drift, not an oversight')
    else:
        ok('s5 [C05]: the readonly entry has no ACTUAL_SYNC_TTL_MS (default 60000 stands — DECISIONS 2026-12-06)')
    if ctx_ad is None:
        bad('s5 [C05]: admin TTL leg unassessable — the admin entry is not landed (C05 AC3 requires the string "0" there)')
    else:
        ttl = ctx_ad.get('ACTUAL_SYNC_TTL_MS')
        if isinstance(ttl, str) and ttl == '0':
            ok('s5 [C05]: mcp.wuulf-budget-admin carries ACTUAL_SYNC_TTL_MS "0" (string) — read-after-write across the two separate caches')
        else:
            bad(f's5 [C05]: admin ACTUAL_SYNC_TTL_MS got {ttl!r}, want the STRING "0" (C05 AC3 — an int 0 is not the shape the string-typed env entries carry)')

    if not isinstance(e_ad, dict):
        bad('s5 [C05]: admin no-PVC leg unassessable — the admin entry is not landed')
    elif 'persistentVolumeClaim' in json.dumps(e_ad) or 'claimName' in json.dumps(e_ad):
        bad(f's5 [C05]: the admin entry references persistentVolumeClaim/claimName — two pods sharing one RWO cache is the torn-state class the scout rules UNSAFE; the admin tier takes emptyDir only (home-wuulf-budget-mcp-data belongs to the readonly tier alone)')
    else:
        ok('s5 [C05]: the admin entry contains no persistentVolumeClaim/claimName anywhere (the readonly PVC keeps its single claimant)')

    # [C05 markers]: the commented '# oidc:' re-enable marker on BOTH entries
    # (platform shape; retires the 2026-11-25 final-review nit F2 readonly-
    # side). Values comments do not render — grep the raw TEXT, a YAML parse
    # drops them. Render parity for the readonly entry is C05 AC6 (a Commands
    # proof, not a suite leg).
    vlines = open(homev).read().splitlines()
    hv_i = next((i for i, l in enumerate(vlines) if l == 'hivetools:'), None)
    mc_i = next((i for i in range(hv_i + 1, len(vlines)) if vlines[i] == '  mcp:'), None) if hv_i is not None else None
    if mc_i is None:
        bad('s5 [C05]: the oidc-marker legs are unassessable — the hivetools mcp block was not found in the values text')
    else:
        for mk in ('wuulf-budget', 'wuulf-budget-admin'):
            s_i = None
            for i in range(mc_i + 1, len(vlines)):
                l = vlines[i]
                if l.startswith(f'    {mk}:'):
                    s_i = i
                    break
                if l.strip() and not l.startswith('    ') and not l.lstrip().startswith('#'):
                    break
            if s_i is None:
                bad(f's5 [C05]: the oidc-marker leg for {mk} is unassessable — the entry block was not found in the values text')
                continue
            e_i = len(vlines)
            for j in range(s_i + 1, len(vlines)):
                l = vlines[j]
                if l.strip() and (len(l) - len(l.lstrip())) <= 4 and not l.lstrip().startswith('#'):
                    e_i = j
                    break
            if any('# oidc:' in b for b in vlines[s_i:e_i]):
                ok(f's5 [C05]: the {mk} entry carries the commented # oidc: re-enable marker (platform shape; a values comment renders nothing)')
            else:
                bad(f's5 [C05]: the {mk} entry lacks the commented # oidc: re-enable marker (the platform shape its siblings carry; retires final-review nit F2 on the readonly side)')

    # [C04 envFrom]: the wuulf block REPLACES the chart's one-entry envFrom
    # list (deep-merge list semantics — the list-replacement trap, now the
    # delivery path). The replacement is complete: the app's entire SSO env
    # comes from the one release-prefixed secret, so assert the exact
    # single-entry list at the exact path.
    wb = home.get('wuulf-budget')
    wenv = ((((wb or {}).get('app-template') or {}).get('controllers') or {}).get('actual') or {}).get('containers') or {}
    wenv = (wenv.get('main') or {}).get('envFrom') if isinstance(wenv.get('main'), dict) else None
    if isinstance(wenv, list) and len(wenv) == 1 and isinstance(wenv[0], dict) \
            and ((wenv[0].get('secretRef') or {}).get('name')) == 'home-wuulf-budget-sso-secret':
        ok('s5 [C04]: the wuulf block overrides envFrom with exactly [secretRef: home-wuulf-budget-sso-secret] (the list-replacement delivery path; the per-release secret is the app\u2019s complete SSO env)')
    else:
        bad(f's5 [C04]: the wuulf block envFrom override at app-template.controllers.actual.containers.main.envFrom is wrong (got {wenv!r}, want exactly [{{secretRef: {{name: home-wuulf-budget-sso-secret}}}}])')

    # The other two consumers must NOT override: the chart default
    # actualbudget-sso-secret (produced by the shared service-chart template)
    # stays their env source — the wuulf-only ruling.
    bb = home.get('bri-budget')
    if isinstance(bb, dict):
        if len(find_keys(bb, 'envFrom')) == 0:
            ok('s5 [C04]: the bri-budget block carries no envFrom anywhere (the chart default actualbudget-sso-secret stands — no prune, no drift for instance 2)')
        else:
            bad('s5 [C04]: the bri-budget block gained an envFrom override — only wuulf re-points; the chart default must stand for bri')

    ab = home.get('actualbudget')
    if isinstance(ab, dict):
        holders = find_keys(ab, 'envFrom')
        names = []
        for h in holders:
            ef = h.get('envFrom')
            if isinstance(ef, list):
                names += [((it.get('secretRef') or {}) if isinstance(it, dict) else {}).get('name') for it in ef]
        strays = [n_ for n_ in names if isinstance(n_, str) and n_ != 'actualbudget-sso-secret']
        if not strays:
            ok('s5 [C04]: the umbrella actualbudget block still consumes only actualbudget-sso-secret (no release-prefixed SSO name leaked into instance 1 — the shared object stays its env source)')
        else:
            bad(f's5 [C04]: the umbrella actualbudget block envFrom references {strays} — instance 1 must keep the shared actualbudget-sso-secret (the wuulf-only ruling)')

    # [C03 kept]: the three MCP templates in the chart behind the per-instance
    # gate — release-prefixed object names, the owner-named bitwardenIds
    # remoteRef items, deletionPolicy Delete (the repo-wide convention), the
    # verbatim wekan-mcp boilerplate; the old umbrella files stay GONE.
    def moved_shape(path, label, rx_name, min_name, item, extras):
        if not os.path.isfile(path):
            bad(f'{label}: {path} is missing (the C02 template must be MOVED here, behind the mcp.enabled gate)')
            return
        text = open(path).read()
        problems = []
        if not re.search(r'\{\{-?\s*if\s+index\s+\.Values\s+["\']mcp["\']\s+["\']enabled["\']\s*\}\}', text):
            problems.append('the mcp.enabled gate ({{- if index .Values "mcp" "enabled" }}) is missing')
        n = len(re.findall(rx_name, text))
        if n < min_name:
            problems.append(f'the release-prefixed name count is {n}, want >= {min_name} (metadata.name + target.name)')
        if item is not None and not re.search(r'index\s+\.Values\s+"bitwardenIds"\s+"%s"' % item, text):
            problems.append(f'the remoteRef bitwardenIds item {item} reference is missing')
        for needle in extras:
            if needle not in text:
                problems.append(f'lacks {needle}')
        if problems:
            bad(f'{label}: {path} shape wrong — ' + '; '.join(problems))
        else:
            if item is None:
                ok(f'{label}: {path} carries the mcp.enabled gate, the release-prefixed name and the PVC shape (kind, namespace default, ReadWriteOnce, 5Gi)')
            else:
                ok(f'{label}: {path} carries the mcp.enabled gate, the release-prefixed name, the {item} remoteRef and the credential boilerplate (bitwarden-login store ref, the conversion/decoding/metadataPolicy lines that keep ArgoCD quiet, deletionPolicy Delete)')

    moved_shape('charts/actualbudget/templates/secret-actualbudget-mcp-key.yaml', 's5 [C03]',
               r'\{\{\s*\.Release\.Name\s*\}\}-mcp-key', 2, 'actualbudget-mcp-key',
               ['name: bitwarden-login', 'conversionStrategy: Default', 'decodingStrategy: None', 'metadataPolicy: None',
                'creationPolicy: Owner', 'refreshInterval: 1h', 'engineVersion: v2', 'property: password',
                'deletionPolicy: Delete',
                'Boiler plate needed for ArgoCD to not complain about a mismatch.',
                'ACTUAL_SESSION_TOKEN: "{{ `{{ .token }}` }}"',
                # wave 8: the same item's username field publishes the budget sync id.
                'secretKey: sync_id', 'property: username',
                'ACTUAL_BUDGET_SYNC_ID: "{{ `{{ .sync_id }}` }}"'])
    # [C07 INVERSION]: the bearer ExternalSecret template moves from
    # must-have-shape to MUST-NOT-EXIST (the C03 gone-old-files pattern) —
    # deleting the values consumers without the template (or vice versa) is
    # the split-landing the chunk forbids; the sweep leg catches remnants.
    if os.path.isfile('charts/actualbudget/templates/secret-actualbudget-mcp-bearer.yaml'):
        bad('s5 [C07]: charts/actualbudget/templates/secret-actualbudget-mcp-bearer.yaml is STILL present — C07 DELETES the bearer ExternalSecret (nothing consumes BEARER_TOKEN after the client-auth retirement; parked plumbing is the C04 dead-config class)')
    else:
        ok('s5 [C07]: charts/actualbudget/templates/secret-actualbudget-mcp-bearer.yaml is gone (the bearer chain is deleted, not parked; deletionPolicy Delete retires the derived Secret at sync)')
    moved_shape('charts/actualbudget/templates/pvc-actualbudget-mcp-data.yaml', 's5 [C03]',
               r'\{\{\s*\.Release\.Name\s*\}\}-mcp-data', 1, None,
               ['kind: PersistentVolumeClaim', 'namespace: default', 'ReadWriteOnce', '5Gi'])
    for old in ('services/home/prod/templates/secret-actual-budget-mcp.yaml',
               'services/home/prod/templates/secret-actual-budget-mcp-key.yaml',
               'services/home/prod/templates/pvc-actual-budget-mcp-default.yaml'):
        if os.path.isfile(old):
            bad(f's5 [C03]: {old} is still present in the home umbrella — the templates MOVED into charts/actualbudget/templates/ (a rename, not a copy-and-leave-behind)')
        else:
            ok(f's5 [C03]: {old} is gone from the home umbrella (the move left no old file behind)')

    # [C04 NEW]: the per-release SSO ExternalSecret — gated, release-prefixed,
    # re-pulling the SHARED item three times (one item, two object names), the
    # verbatim boilerplate + deletionPolicy Delete (the credential convention).
    def sso_release_shape(path):
        if not os.path.isfile(path):
            bad('s5 [C04]: charts/actualbudget/templates/secret-actualbudget-sso-release.yaml is missing (the per-release SSO template the owner ruling adds, behind the sso.perReleaseSecret gate)')
            return
        text = open(path).read()
        problems = []
        if not re.search(r'\{\{-?\s*if\s+index\s+\.Values\s+["\']sso["\']\s+["\']perReleaseSecret["\']\s*\}\}', text):
            problems.append('the sso.perReleaseSecret gate ({{- if index .Values "sso" "perReleaseSecret" }}) is missing')
        n = len(re.findall(r'\{\{\s*\.Release\.Name\s*\}\}-sso-secret', text))
        if n < 2:
            problems.append(f'the release-prefixed name count is {n}, want >= 2 (metadata.name + target.name — the owner: the release name is part of the secret name)')
        refs = len(re.findall(r'index\s+\.Values\s+"bitwardenIds"\s+"actualbudget-sso-secret"', text))
        if refs < 3:
            problems.append(f'the shared-item remoteRef count is {refs}, want >= 3 (all three pulls re-pull the SHARED actualbudget-sso-secret — no new Bitwarden item)')
        for needle in ['name: bitwarden-login', 'property: username', 'property: password', 'name: bitwarden-uri',
                       'conversionStrategy: Default', 'decodingStrategy: None', 'metadataPolicy: None',
                       'creationPolicy: Owner', 'deletionPolicy: Delete', 'refreshInterval: 1h', 'engineVersion: v2',
                       'Boiler plate needed for ArgoCD to not complain about a mismatch.',
                       'ACTUAL_OPENID_ENFORCE: "true"', 'ACTUAL_USER_CREATION_MODE: "login"']:
            if needle not in text:
                problems.append(f'lacks {needle}')
        if problems:
            bad('s5 [C04]: charts/actualbudget/templates/secret-actualbudget-sso-release.yaml shape wrong — ' + '; '.join(problems))
        else:
            ok('s5 [C04]: the per-release SSO template carries the sso.perReleaseSecret gate, the {{ .Release.Name }}-sso-secret naming, three pulls of the SHARED actualbudget-sso-secret item (bitwarden-login username/password + bitwarden-uri), the verbatim ArgoCD boilerplate and deletionPolicy Delete')
    sso_release_shape(sso_release_p)

    # [C04 generated-not-literal]: ACTUAL_OPENID_SERVER_HOSTNAME is COMPUTED
    # per release (nameOverride + domain), never a hardcoded login. host (the
    # 9e347b84c regression this fixes) nor an instance-name literal.
    if os.path.isfile(sso_release_p):
        text = open(sso_release_p).read()
        host_line = next((l for l in text.splitlines() if 'ACTUAL_OPENID_SERVER_HOSTNAME' in l), None)
        problems = []
        if host_line is None:
            problems.append('no ACTUAL_OPENID_SERVER_HOSTNAME data entry at all')
        else:
            if not re.search(r'index\s+\.Values\s+"app-template"\s+"global"\s+"nameOverride"', host_line):
                problems.append(f'the hostname line does not reference the nameOverride path (got: {host_line.strip()})')
            if '.Values.domain' not in (host_line or ''):
                problems.append(f'the hostname line does not reference .Values.domain (got: {host_line.strip()})')
        if re.search(r'\blogin\.', text):
            problems.append('the template carries a login. literal (the shared template\u2019s value — the regression this template exists to avoid; it must never be copied here)')
        if 'wuulf-budget' in text:
            problems.append('the template carries the instance-name literal wuulf-budget (per-release naming must come from the release, not a baked instance name)')
        if problems:
            bad('s5 [C04]: the per-release SSO template hostname is wrong — ' + '; '.join(problems))
    else:
        bad('s5 [C04]: unassessable — charts/actualbudget/templates/secret-actualbudget-sso-release.yaml is missing (see the shape leg)')

    # [C04 shared-template-untouched]: the SHARED service-chart SSO template is
    # PRESENT and keeps its current shape (the home Application must keep
    # producing actualbudget-sso-secret — deleting it prunes the Secret both
    # live instances envFrom and hard-fails them with CreateContainerConfigError).
    def shared_sso_present(path):
        if not os.path.isfile(path):
            bad(f's5 [C04]: {path} is MISSING — the shared SSO template must NOT be deleted (the home Application stops producing actualbudget-sso-secret, ArgoCD prunes the Secret, and the umbrella + bri envFrom hard-fail both live pods)')
            return
        text = open(path).read()
        problems = []
        if text.count('name: "actualbudget-sso-secret"') < 2:
            problems.append('the fixed metadata.name + target.name actualbudget-sso-secret pair is not intact')
        for needle in ['kind: ExternalSecret', 'creationPolicy: Owner',
                       'ACTUAL_OPENID_SERVER_HOSTNAME: "https://login.{{ .Values.domain }}"',
                       'key: \'{{ index .Values "bitwardenIds" "actualbudget-sso-secret" }}\'']:
            if needle not in text:
                problems.append(f'lacks {needle}')
        if text.count('key: \'{{ index .Values "bitwardenIds" "actualbudget-sso-secret" }}\'') < 3:
            problems.append('the three shared-item remoteRef pulls are not intact')
        if problems:
            bad(f's5 [C04]: the shared template {path} drifted from its pre-C04 shape (it must stay byte-unchanged — the wuulf-only ruling) — ' + '; '.join(problems))
        else:
            ok('s5 [C04]: the shared service-chart template secret-actualbudget-sso.yaml is present with its fixed name, the login. hostname and the three shared-item pulls intact (not deleted, not modified — no prune for the live pair)')
    shared_sso_present(sso_shared_p)
else:
    bad('s5: unassessable — the home service values did not parse (see precondition fail above)')

# --- s6 [C04 re-pin]: the 1:1 sentinel <-> CONSUMING per-app custom block ---
# The chart sentinel's value is delivered through the per-app valuesObject
# (charts/base/templates/appset-charts.yaml carries the MERGED per-app block;
# the custom-values TOP level is NOT part of that pipeline) — so the pairing
# that predicts a working deploy is chart sentinel <-> wuulf-budget.bitwardenIds.
# A top-level MCP UUID is DEAD CONFIG (reached by nothing) and the very thing
# that misled the C03 round, so its presence must fail the suite. The 8
# pre-existing home top-level sentinels keep their top-level mirrors (the
# umbrella templates read top-level — that pairing is unchanged).
if chart is not None and home is not None and cv is not None:
    cb = chart.get('bitwardenIds')
    if not isinstance(cb, dict) or not cb:
        bad('s6 [C04]: the chart bitwardenIds map is missing or empty — the MCP + SSO sentinels must live in the chart (the fail-loud guard for a gate-open release without UUIDs)')
    else:
        leaked = sorted(k for k, v in cb.items() if not (isinstance(v, str) and v == SENTINEL))
        # [C07 INVERSION]: the map drops to TWO sentinels — the bearer line
        # is deleted with its template (count-based: a re-added third fails).
        want_keys = {'actualbudget-mcp-key', 'actualbudget-sso-secret'}
        if set(cb) != want_keys or leaked:
            bad(f's6 [C07]: the chart bitwardenIds map is wrong (keys {sorted(cb)}, want exactly the two {sorted(want_keys)} post-C07; real values leaked into the tracked chart file: {leaked})')
        else:
            ok('s6 [C07]: the chart carries exactly two sentinels (actualbudget-mcp-key / actualbudget-sso-secret — the C07 bearer-sentinel deletion, count-based: a re-added bearer third fails here), every value OVERRIDE_VIA_CUSTOM_VALUES (no real UUID leaked into the tracked chart file)')

        wpb = ((cv.get('wuulf-budget') or {}).get('bitwardenIds')) or {}
        unmirrored = [k for k in cb if not is_uuid(wpb.get(k))]
        if unmirrored:
            bad(f's6 [C04]: chart sentinels without a UUID-form mirror in the CONSUMING per-app custom block wuulf-budget.bitwardenIds (the valuesObject path — a sentinel-only or missing placement means the live ES renders the literal sentinel): {unmirrored}')
        else:
            ok(f's6 [C04]: every one of the {len(cb)} chart sentinels has a UUID-form mirror in the consuming per-app block wuulf-budget.bitwardenIds (count-based 1:1 on the delivery path)')

        per_key = [k for k in ('actualbudget-mcp-key', 'actualbudget-sso-secret') if not is_uuid(wpb.get(k))]
        if per_key:
            bad('s6 [C04]: per-app block values are not UUID-form: ' + ', '.join(per_key))
        else:
            ok('s6 [C04]: the two per-app mirrors (the owner-minted MCP key UUID + the shared SSO UUID) are UUID-form, not sentinels — the exact values are proven by the C04 live-path render (AC1), never baked here')
        # [C07 NEW]: the consuming per-app block's key-set is exactly the two
        # — a leftover bearer UUID mirror here is dead config AND a sweep hit.
        if set(wpb) != {'actualbudget-mcp-key', 'actualbudget-sso-secret'}:
            bad(f's6 [C07]: the consuming per-app block wuulf-budget.bitwardenIds keys are {sorted(wpb)}, want exactly [actualbudget-mcp-key, actualbudget-sso-secret] (C07 drops the bearer mirror line)')
        else:
            ok('s6 [C07]: the per-app block wuulf-budget.bitwardenIds is exactly the two keys (bearer mirror gone)')

    bri_pb = ((cv.get('bri-budget') or {}).get('bitwardenIds')) or {}
    if is_uuid(bri_pb.get('actualbudget-sso-secret')):
        ok('s6 [C04]: the bri-budget per-app block still carries its actualbudget-sso-secret UUID-form mirror (regression — C04 touches only the wuulf block)')
    else:
        bad(f's6 [C04]: the bri-budget per-app block lost its actualbudget-sso-secret mirror (got {bri_pb.get("actualbudget-sso-secret")!r})')

    # Dead-config flag: the two MCP UUIDs moved OUT of the top level. A copy
    # left (or re-added) there reaches neither the per-app chart nor any
    # template — dead config is what made the C03 validation green on a
    # broken deploy, so it fails here. [C07 extends]: the retired bearer key
    # may not survive ANYWHERE in custom-values (top level or per-app) — its
    # consumers (template, sentinel, values entry) are all gone.
    top = cv.get('bitwardenIds') or {}
    dead = [k for k in ('actualbudget-mcp-key', 'actualbudget-mcp-bearer') if k in top]
    bearer_survivors = len(find_keys(cv, 'actualbudget-mcp-bearer'))
    if dead or bearer_survivors:
        parts = []
        if dead:
            parts.append(f'DEAD top-level custom-values keys {dead}')
        if bearer_survivors:
            parts.append(f'actualbudget-mcp-bearer survives at {bearer_survivors} custom-values level(s) (C07 retired every consumer)')
        bad('s6 [C07]: ' + '; '.join(parts) + ' — the MCP UUIDs belong ONLY in the wuulf-budget.bitwardenIds per-app block (the top level is not part of the per-app valuesObject pipeline; dead config misled the C03 round)')
    else:
        ok('s6 [C07]: no dead MCP keys at the custom-values top level AND actualbudget-mcp-bearer is absent at EVERY level (the per-app block keeps only the two live mirrors)')
    if is_uuid(top.get('actualbudget-sso-secret')):
        ok('s6 [C04]: the top-level actualbudget-sso-secret mirror STAYS (the shared umbrella template consumes top-level — moving it would break the live pair)')
    else:
        bad(f's6 [C04]: the top-level actualbudget-sso-secret mirror is missing or not UUID-form (got {top.get("actualbudget-sso-secret")!r}) — the shared service-chart template needs it')

    tb = home.get('bitwardenIds') or {}
    stale = [k for k in ('actual-budget-mcp', 'actual-budget-mcp-key') if k in tb]
    if stale:
        bad(f's6 [AC4]: the OLD sentinel names {stale} are still present in the home service values — they moved into the chart with the owner rename; a stale reference must not survive')
    else:
        ok('s6 [AC4]: the old sentinel names (actual-budget-mcp, actual-budget-mcp-key) are ABSENT from the home service values (the rename is complete)')

    non_sent = sorted(k for k, v in tb.items() if not (isinstance(v, str) and v == SENTINEL))
    if non_sent:
        bad(f's6 [AC4]: non-sentinel values in the home top-level bitwardenIds (a real UUID leaked into the service values): {non_sent}')
    else:
        ok(f's6 [AC4]: every one of the {len(tb)} home top-level bitwardenIds values is the OVERRIDE_VIA_CUSTOM_VALUES sentinel (no UUID leaked into the service values)')

    unmirrored = [k for k, v in tb.items() if v == SENTINEL and not is_uuid(top.get(k))]
    if unmirrored:
        bad(f's6 [AC4]: home top-level sentinels without a UUID-form top-level custom-values mirror (the umbrella templates read top-level — every pre-existing sentinel must stay mirrored): {unmirrored}')
    else:
        ok(f's6 [AC4]: every one of the {len(tb)} home top-level sentinels has a UUID-form top-level custom-values mirror (count-based 1:1, the unchanged top-level pairing)')

    existing8 = ['admin-account', 'wekan-sso-secret', 'paperless-sso-secret', 'paperless-samba-secret',
                'karakeep-secret', 'karakeep-sso', 'actualbudget-sso-secret', 'mcp-pg-paperless']
    missing8 = [k for k in existing8 if k not in tb]
    if missing8:
        bad(f's6 [AC4]: pre-existing home top-level sentinels missing (regression — this ticket removes exactly the two old MCP names, nothing else): {missing8}')
    else:
        ok('s6 [AC4]: all 8 pre-existing home top-level sentinels are present (regression pin — the 8 stand)')

    bad_sent = sorted(k for k, v in top.items() if v == SENTINEL)
    if bad_sent:
        bad(f's6 [AC4]: sentinel VALUES in the custom-values top-level bitwardenIds (a mirror must be a real UUID, not the sentinel string): {bad_sent}')
    else:
        ok('s6 [AC4]: the custom-values top-level bitwardenIds carries no sentinel VALUES (every mirror is a real UUID)')

    # Sentinel VALUES at ANY level of custom-values (per-app blocks included)
    # would deliver the literal sentinel through a valuesObject — scan the tree.
    sent_nodes = find_keys(cv, 'bitwardenIds')
    deep_sent = []
    for node in sent_nodes:
        bid = node.get('bitwardenIds')
        if isinstance(bid, dict):
            deep_sent += [k for k, v in bid.items() if v == SENTINEL]
    if deep_sent:
        bad(f's6 [C04]: sentinel VALUES inside custom-values bitwardenIds maps at ANY level: {deep_sent}')
    else:
        ok('s6 [C04]: no sentinel VALUES at any level of custom-values (top-level and per-app blocks are all real UUIDs)')
elif chart is None or home is None or cv is None:
    bad('s6: unassessable — one of the chart / home service values / custom-values did not parse (see precondition fail above)')

# --- s7 [SYNC-ID wave 8 INVERSION]: ACTUAL_BUDGET_SYNC_ID is delivered -------
# The C02-era premise was that the key's per-budget-file grant selects the
# budget, so the sync id stays absent. The live probe falsified it: with an
# authenticating key, every tool call failed on the budget id baked into the
# image, which names an example budget. So the pin requires the opposite shape
# on BOTH tier keys: the sync id arrives as a Secret entry of the same release-
# prefixed Secret the key uses, and never as a plain env value — the values file
# carries no identifier literals (the s6 UUID-form legs police that too).
if home is not None:
    for s7_key, s7_admin in (('wuulf-budget', False), ('wuulf-budget-admin', True)):
        t7 = 's7 [C05]' if s7_admin else 's7'
        e = mcpmap.get(s7_key) if isinstance(mcpmap, dict) else None
        if not isinstance(e, dict):
            bad(f'{t7}: unassessable — hivetools.mcp.{s7_key} entry missing (see s5)')
            continue
        env = e.get('env')
        names = []
        if isinstance(env, list):
            names = [it.get('name') for it in env if isinstance(it, dict)]
        elif isinstance(env, dict):
            names = list(env)
        sec = e.get('secrets')
        hits = [it for it in sec if isinstance(it, dict) and it.get('key') == 'ACTUAL_BUDGET_SYNC_ID'] if isinstance(sec, list) else []
        if 'ACTUAL_BUDGET_SYNC_ID' in names:
            bad(f's7 [SYNC-ID]: mcp.{s7_key} sets ACTUAL_BUDGET_SYNC_ID as a plain env entry — it must come from the Secret, like the key does')
        elif len(hits) != 1:
            bad(f's7 [SYNC-ID]: mcp.{s7_key} secrets must carry exactly ONE ACTUAL_BUDGET_SYNC_ID entry, got {hits!r}')
        elif hits[0].get('name') != 'home-wuulf-budget-mcp-key' or hits[0].get('targetEnvName') != 'ACTUAL_BUDGET_SYNC_ID':
            bad(f's7 [SYNC-ID]: mcp.{s7_key} sync-id entry is {hits[0]!r}, want name home-wuulf-budget-mcp-key + targetEnvName ACTUAL_BUDGET_SYNC_ID (the same Secret the key comes from)')
        else:
            ok(f's7 [SYNC-ID]: mcp.{s7_key} pins its budget with ACTUAL_BUDGET_SYNC_ID sourced from Secret home-wuulf-budget-mcp-key (no literal in the values file — the image default names an example budget)')
else:
    bad('s7: unassessable — the home service values did not parse (see precondition fail above)')

# --- s8 [C06+C07+C08]: the OpenCode PROJECT config + records ----------------
# .opencode/opencode.jsonc is hand-managed JSONC (a bare json.load raises —
# FRICTION 2026-12-06). C06 registered the two budget clients WITH a bearer
# header; C07 (2026-12-07 ruling) retired client auth; C08 (2026-12-09
# wording amendment) restored oauth:false as part of the credential-free
# shape (v2.4.5 arms OAuth unless oauth is false) while headers stay absent.
# The designed-red machinery is HISTORY (C08 is the last chunk): the sfx on
# an absent entry reads REGRESSION. Wave-6 legs carry [C07], the re-pinned
# client-shape legs [C08]; the parse, entropy and dev-cluster-regression legs
# are guards that must stay green throughout.
def jsonc_strip(text):
    # String-aware comment strip: the // inside https:// URLs and the
    # {file:...} braces live inside JSON strings and must survive (the
    # brace-eating hazard; a naive regex strip corrupts both).
    out = []
    i, n = 0, len(text)
    instr = False
    esc = False
    while i < n:
        c = text[i]
        if instr:
            out.append(c)
            if esc:
                esc = False
            elif c == '\\':
                esc = True
            elif c == '\"':
                instr = False
            i += 1
        elif c == '\"':
            instr = True
            out.append(c)
            i += 1
        elif c == '/' and i + 1 < n and text[i + 1] == '/':
            while i < n and text[i] != '\n':
                i += 1
        elif c == '/' and i + 1 < n and text[i + 1] == '*':
            i += 2
            while i + 1 < n and not (text[i] == '*' and text[i + 1] == '/'):
                i += 1
            i += 2
        else:
            out.append(c)
            i += 1
    return ''.join(out)

PRE_KEYS = ['readonly-dev-kubernetes', 'admin-dev-kubernetes', 'dev-playwright',
            'dev-renovate', 'dev-searxng', 'dev-boards']
NEW_URLS = {'readonly-home-wuulf-budget': 'https://mcp.home-lab.spencerslab.com/wuulf-budget/mcp',
            'admin-home-wuulf-budget': 'https://mcp.home-lab.spencerslab.com/wuulf-budget-admin/mcp'}
DR = ' — entry absent; both landed with C06, so a missing one is a REGRESSION (C08 is the last chunk: nothing is pending)'
C06_FILES = (ocj_p, ov_p, ag_p)

ocj = None
if not os.path.isfile(ocj_p):
    bad('s8 [C06]: .opencode/opencode.jsonc is missing — every s8 leg is unassessable')
else:
    try:
        ocj = json.loads(jsonc_strip(open(ocj_p).read()))
        ok('s8 [C06]: the project config parses after a string-aware comment strip (https:// and the {file:...} braces survive it)')
    except Exception as ex:
        bad(f's8 [C06]: the project config does not parse after the strip ({ex}) — every s8 leg is unassessable')

servers = ((ocj.get('mcp') or {}).get('servers')) if isinstance(ocj, dict) else None
if ocj is not None and not isinstance(servers, dict):
    bad('s8 [C06]: mcp.servers is missing or not a mapping in the project config')

if isinstance(servers, dict):
    got = set(servers)
    missing = sorted((set(PRE_KEYS) | set(NEW_URLS)) - got)
    extra = sorted(got - (set(PRE_KEYS) | set(NEW_URLS)))
    if missing or extra:
        note = DR if set(missing) & set(NEW_URLS) else ' — unexpected keys: C06 adds exactly two entries, nothing more'
        bad(f's8 [C06]: mcp.servers keys must be the pre-C06 six plus EXACTLY the two budget entries (missing {missing}, unexpected {extra}){note}')
    else:
        ok('s8 [C06]: mcp.servers = the pre-C06 six + exactly readonly-home-wuulf-budget and admin-home-wuulf-budget')

    ref_to = None
    for k in PRE_KEYS:
        t0 = servers.get(k)
        if isinstance(t0, dict) and isinstance(t0.get('timeout'), dict):
            ref_to = sorted(t0['timeout'])
            break

    # [C08 RE-PIN] (2026-12-09 wording amendment, chunks/C08.md): the C07
    # key-set equality encoded "no OAuth configuration" as "no oauth key" and
    # thereby GREEN-LIT the defect. OpenCode v2.4.5 arms OAuth for remote
    # servers unless oauth is false — the credential-free shape is
    # oauth:false PRESENT and headers ABSENT. Split into two independent
    # assertions so either half of a future regression reddens on its own
    # (standing lesson, DECISIONS 2026-12-09: never collapse these back into
    # one equality), plus the combined-shape leg over the amended key-set.
    BUDGET_KEYS = ['disabled', 'oauth', 'timeout', 'type', 'url']
    for key, want_url in NEW_URLS.items():
        ent = servers.get(key)
        absent = not isinstance(ent, dict)
        e2 = {} if absent else ent
        sfx = DR if absent else ''
        # (a) oauth === false REQUIRED (absent OR true fails — absent ARMS OAuth)
        if 'oauth' in e2 and e2['oauth'] is False:
            ok(f's8 [C08]: {key} carries the explicit oauth: false — the credential-free form per the 2026-12-09 amendment (v2.4.5 arms OAuth for remote servers unless oauth is false; a transient 401 otherwise sticks the client needs-auth)')
        else:
            bad(f's8 [C08]: {key} oauth got {e2.get("oauth", "<absent>")!r}, want the explicit boolean false — omitting the key ARMS OAuth (OpenCode v2.4.5 default), and one 401 window then sticks the entry in needs-auth{DR if absent else ""}')
        # (b) headers ABSENT (the credential-free substance of 2026-12-07)
        if 'headers' not in e2:
            ok(f's8 [C08]: {key} carries NO headers key (no client Authorization — the 2026-12-07 ruling stands; oauth:false without headers IS credential-free)')
        else:
            hkeys = sorted(e2['headers']) if isinstance(e2.get('headers'), dict) else repr(e2.get('headers'))
            bad(f's8 [C08]: {key} has a headers key ({hkeys}) — client credentials are retired; the amended shape is oauth:false AND no headers')
        # (c) combined-shape leg over the amended key-set
        if sorted(e2) == BUDGET_KEYS:
            ok(f's8 [C08]: {key} key-set is exactly {BUDGET_KEYS} (the amended credential-free shape: oauth present-false + headers absent together)')
        else:
            bad(f's8 [C08]: {key} key-set is {sorted(e2)}, want exactly {BUDGET_KEYS} (2026-12-09 amendment: oauth PRESENT at false, headers absent){sfx}')
        if e2.get('type') == 'remote':
            ok(f's8 [C06]: {key} type is remote')
        else:
            bad(f's8 [C06]: {key} type got {e2.get("type")!r}, want remote{sfx}')
        if e2.get('url') == want_url:
            ok(f's8 [C06]: {key} url is exactly {want_url} (the ToolHive streamable-http endpoint behind the home ingress)')
        else:
            bad(f's8 [C06]: {key} url got {e2.get("url")!r}, want {want_url!r}{sfx}')
        if 'disabled' in e2 and e2['disabled'] is False:
            ok(f's8 [C06]: {key} is disabled: false')
        else:
            bad(f's8 [C06]: {key} disabled must be the explicit false (got {e2.get("disabled", "<absent>")!r}){sfx}')
        tmo = e2.get('timeout')
        if isinstance(tmo, dict) and ref_to and sorted(tmo) == ref_to and all(isinstance(v, int) and not isinstance(v, bool) for v in tmo.values()):
            ok(f's8 [C06]: {key} carries a timeout block in the existing entries\' shape ({", ".join(ref_to)})')
        else:
            bad(f's8 [C06]: {key} timeout block wrong (got {tmo!r}, want the {ref_to!r} key-set with int values like the existing entries){sfx}')

# [C06 regression]: the six pre-C06 dev-cluster entries must be identical to
# the committed baseline — C06's diff is insertion-only (AC4). An unreadable
# baseline FAILS the leg (no vacuous pass on a file that cannot be read).
ocj0 = None
if not (os.path.isfile(ocj0_p) and open(ocj0_p).read().strip()):
    bad('s8 [C06]: the origin/main baseline of the project config is unreadable (git show origin/main:.opencode/opencode.jsonc — in a scratch simulation repo create refs/remotes/origin/main or a main branch at the baseline commit first) — the regression leg must not pass on an unreadable baseline')
else:
    try:
        ocj0 = json.loads(jsonc_strip(open(ocj0_p).read()))
    except Exception as ex:
        bad(f's8 [C06]: the origin/main project-config baseline does not parse ({ex}) — regression leg unassessable')
if isinstance(ocj, dict) and isinstance(ocj0, dict):
    srv0 = ((ocj0.get('mcp') or {}).get('servers')) or {}
    lost = [k for k in PRE_KEYS if k not in srv0]
    drift = [k for k in PRE_KEYS if k in srv0
             and json.dumps(servers.get(k) if isinstance(servers, dict) else None, sort_keys=True) != json.dumps(srv0.get(k), sort_keys=True)]
    if lost:
        bad(f's8 [C06]: the origin/main baseline lacks {lost} — the pre-C06 six-key pin must be re-derived against the real baseline (leg fails rather than passing vacuously)')
    elif drift:
        bad(f's8 [C06]: dev-cluster entries drifted from origin/main: {drift} (C06 AC4 — the project-config diff is limited to the two inserted budget objects)')
    else:
        ok('s8 [C06]: all six pre-C06 dev-cluster entries are identical to the origin/main baseline (normalized compare — C06 must keep it insertion-only)')

# [C07 NEW]: insertion discipline — C07 may touch ONLY the two budget entries
# (+ their comment block, whose content the word-scan legs pin). Compared
# against the wave-5-merged HEAD baseline: the whole document minus the two
# budget entries must be parse-identical. After the coordinator commit HEAD
# carries the change and the leg compares the file with itself — green.
ocjh = None
if not (os.path.isfile(ocjh_p) and open(ocjh_p).read().strip()):
    bad('s8 [C07]: the wave-5 baseline of the project config (git show HEAD:.opencode/opencode.jsonc) is unreadable — the insertion-discipline leg must not pass on an unreadable baseline')
else:
    try:
        ocjh = json.loads(jsonc_strip(open(ocjh_p).read()))
    except Exception as ex:
        bad(f's8 [C07]: the wave-5 project-config baseline does not parse ({ex}) — insertion-discipline leg unassessable')
if isinstance(ocj, dict) and isinstance(ocjh, dict):
    def without_budget(d):
        d2 = json.loads(json.dumps(d))
        srv = ((d2.get('mcp') or {}).get('servers'))
        if isinstance(srv, dict):
            for k in NEW_URLS:
                srv.pop(k, None)
        return json.dumps(d2, sort_keys=True)
    if without_budget(ocj) != without_budget(ocjh):
        bad('s8 [C07]: the project config changed OUTSIDE the two budget entries — everything else must be parse-identical to the wave-5 baseline (C07 AC4: surgical edit, sibling entries and all other keys untouched)')
    else:
        ok('s8 [C07]: everything except the two budget entries is parse-identical to the wave-5 (HEAD) baseline — the C07 project-config diff is surgical')
elif ocj is None and isinstance(ocjh, dict):
    bad('s8 [C07]: insertion-discipline leg unassessable — the current project config did not parse (see the parse leg)')

# [C07 hygiene pin]: exactly ONE aislop-ignore directive across charts/ +
# services/, located on the SSO release template. The planner's grounded
# correction to the resume shorthand: the bearer template never carried a
# directive, so C07 must leave the count at 1 (NOT 0) — a drop to 0 means the
# C04-era SSO pragma got erased (that render breaks), a 2 means someone
# suppressed new code instead of fixing it.
dir_hits = []
for root in ('charts/', 'services/'):
    for dirpath, _dirs, files in os.walk(root):
        for fn in files:
            fp = os.path.join(dirpath, fn)
            try:
                if 'aislop-ignore' in open(fp, errors='ignore').read():
                    dir_hits.append(fp)
            except OSError:
                pass
if len(dir_hits) == 1 and dir_hits[0].endswith('secret-actualbudget-sso-release.yaml'):
    ok('s8 [C07]: exactly one aislop-ignore directive in charts/ + services/, on secret-actualbudget-sso-release.yaml — the C04-era SSO pragma survives C07 untouched (count stays 1, the bearer template never carried one)')
else:
    bad(f's8 [C07]: aislop-directive drift — {len(dir_hits)} hit(s) {dir_hits}; want exactly 1 at charts/actualbudget/templates/secret-actualbudget-sso-release.yaml')

# [C06 hygiene]: zero raw token bytes (AC3). Entropy + Bearer-shape scans over
# the three files C06 touches; match CONTENT is never echoed (it could be the
# token itself). The out-of-repo location of the bearer file is pinned by the
# template-exact leg above (the template names the whole ~/.config path).
hits = []
for pth in C06_FILES:
    if os.path.isfile(pth):
        n_hits = len(re.findall(r'[A-Za-z0-9+/]{40,}', open(pth).read()))
        if n_hits:
            hits.append(f'{pth}: {n_hits} bearer-literal-shaped string(s)')
    else:
        hits.append(f'{pth}: missing')
if hits:
    bad('s8 [C06]: raw-token candidates where C06 writes (content not echoed; the {file:} template must be the only bearer text) — ' + '; '.join(hits))
else:
    ok('s8 [C06]: no bearer-literal-shaped (40+ chars of [A-Za-z0-9+/]) string in the project config or the C06 records files')

# [C07 INVERSION]: zero "Bearer" occurrences (case-sensitive) — the client
# header is gone — then zero "bearer" case-INsensitive across all three files
# (AC4: the retired concept may not survive in the records prose either).
bsens = {pth: sum(1 for l in open(pth).read().splitlines() if re.search(r'Bearer', l)) for pth in C06_FILES}
tot = sum(bsens.values())
if tot:
    bad(f's8 [C07]: {tot} case-sensitive "Bearer" occurrence(s) in { {k: v for k, v in bsens.items() if v} } — the client bearer chain is retired (C07 AC3/AC4: no bearer plumbing, no bearer prose)')
else:
    ok('s8 [C07]: zero "Bearer" occurrences in the project config and both records files (the header is gone from the fleet)')
bany = {pth: sum(1 for l in open(pth).read().splitlines() if re.search(r'(?i)bearer', l)) for pth in C06_FILES}
tot2 = sum(bany.values())
if tot2:
    bad(f's8 [C07]: {tot2} case-insensitive "bearer" line(s) in { {k: v for k, v in bany.items() if v} } — the records must describe the CREDENTIAL-FREE posture (C07 AC4: "bearer" appears in none of the three files)')
else:
    ok('s8 [C07]: "bearer" appears in NEITHER the project config NOR the records — the description states the credential-free posture')
# [C08 RE-PIN]: the C07 stray-key scan fails on ANY "oauth": — it would red
# the fix. Split to match leg 1's two halves: "oauth" appears EXACTLY twice
# (the two budget entries — a third is the explicitly REJECTED fleet-wide
# spread or an unplanned entry, a fewer is a lost disarm), "headers" stays
# zero-hit. Quoted-key scan: prose in comments stays legal.
ojtext = open(ocj_p).read() if os.path.isfile(ocj_p) else ''
oauth_n = len(re.findall(r'"oauth"\s*:', ojtext))
headers_n = len(re.findall(r'"headers"\s*:', ojtext))
if oauth_n == 2:
    ok('s8 [C08]: exactly two "oauth" keys in the project config (the two budget entries carry the false-disarm; a missing one or the rejected sibling spread fails here)')
else:
    bad(f's8 [C08]: "oauth" key count is {oauth_n}, want exactly 2 (the two budget entries per the 2026-12-09 amendment — a third occurrence means the REJECTED fleet-wide config or a new entry; fewer means an entry lost its OAuth disarm)')
if headers_n == 0:
    ok('s8 [C08]: zero "headers" keys in the project config (no client Authorization header anywhere — the credential-free substance stands)')
else:
    bad(f's8 [C08]: "headers" key count is {headers_n}, want 0 — a restored headers block reverses the 2026-12-07 ruling (caught also by the per-entry leg)')

# [C06 records]: the rules source AND the generated AGENTS.md must tell the
# truth about the project config: both names in the fleet table, and the
# opencode.jsonc description widened (no longer dev-cluster-only). AGENTS.md
# is rulesync output — a leg failing there means generate was not run.
for label, path in (('.rulesync/rules/overview.md', ov_p), ('generated AGENTS.md', ag_p)):
    text_r = open(path).read() if os.path.isfile(path) else ''
    if all(k in text_r for k in NEW_URLS):
        ok(f's8 [C06]: {label} carries the fleet-table row naming readonly-home-wuulf-budget and admin-home-wuulf-budget')
    else:
        bad(f's8 [C06]: {label} does not yet name both budget servers (the fleet table must list them beside the other tiered rows){DR}')
    lines_r = text_r.splitlines()
    s_i = next((i for i, l in enumerate(lines_r) if l.startswith('- `.opencode/opencode.jsonc`')), None)
    if s_i is None:
        bad(f's8 [C06]: {label} has no .opencode/opencode.jsonc bullet — the widened-description leg is unassessable')
        continue
    blk = [lines_r[s_i]]
    for l in lines_r[s_i + 1:]:
        if not l.startswith(' ') and (l == '' or l[0] in '-#*' or l[0].isalpha() or l.startswith('**')):
            break
        blk.append(l)
    blk_t = '\n'.join(blk)
    # [C07 INVERSION]: the bullet must name the servers AND describe the
    # CREDENTIAL-FREE posture — a still-"bearer'd"/{file:} claim fails now
    # that the chain is retired (C07 AC4).
    if 'wuulf' in blk_t.lower() and not re.search(r'(?i)bearer', blk_t) and '{file:' not in blk_t:
        ok(f's8 [C07]: the {label} .opencode/opencode.jsonc description names the budget servers and states the credential-free posture (no bearer/{{file:}} claim)')
    elif 'wuulf' not in blk_t.lower():
        bad(f's8 [C07]: the {label} .opencode/opencode.jsonc description does not name the budget servers — it must replace the dev-cluster-only claim{DR}')
    else:
        bad(f's8 [C07]: the {label} .opencode/opencode.jsonc description still claims bearer/{{file:}} client auth — C07 retires the chain, the bullet must describe credential-free servers (sign-in path = platform OIDC)')
PY
py_rc=${PIPESTATUS[0]}
if [ "$py_rc" -ne 0 ]; then
  fail "s1-s8: the python assert block exited $py_rc (see stderr above) — counted as a failure, not a skip"
fi

# --- final tally ------------------------------------------------------------
PASS=$(grep -c '^pass: ' "$LOG" || true)
FAIL=$(grep -c '^fail: ' "$LOG" || true)
printf '=== actual-budget-wuulf-mcp: %s passed, %s failed ===\n' "${PASS:-0}" "${FAIL:-0}"
[ "${FAIL:-1}" -eq 0 ] || exit 1
exit 0
