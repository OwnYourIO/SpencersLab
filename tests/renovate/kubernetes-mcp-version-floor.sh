#!/usr/bin/env bash
# Renovate config-surface floor contract for kubernetes-mcp-server
# (2026/2026-10-bug-kubernetes-mcp-toml, C02):
#   Renovate's v0.0.65→v0.0.69 bump (PR #704) crossed the upstream v0.0.68
#   flag→TOML boundary and crash-looped the fleet. The durable fix is a
#   packageRule flooring that package at the TOML side; this script pins the
#   rule's EXISTENCE, SHAPE, and — critically — its MATCHING EXCLUSIVITY: a
#   floor that leaked onto sibling ghcr images would silently freeze unrelated
#   updates, and a floor written as a regex or wildcard would stop binding
#   future tags.
#
# Contract source: chunks/C02.md "Interface contract" + "## Tests". AC trace:
# k1[AC1] k2[AC2] k3[AC3] k4[AC4-typo-guard].
#
# AC4's real schema validation is the agent-run dev-renovate MCP step —
# validate_config (strict) + lint_config + test_package_rules (target,
# `ghcr.io/ownyourio/wekan-mcp`, and the `-old` prefix variant) recorded in
# chunks/C02.md "Review step 2" and pre-proven in DECISIONS D3. The bash
# script cannot substitute for it; k4 is the deterministic offline guard
# against typos dev could introduce, per the chunk.
#
# Usage (default all; unknown ids fail):
#   bash tests/renovate/kubernetes-mcp-version-floor.sh
#   bash tests/renovate/kubernetes-mcp-version-floor.sh k1 k3
#   RENOVATE_CONFIG=<abs path> bash tests/renovate/kubernetes-mcp-version-floor.sh
# RENOVATE_CONFIG defaults to the repo's renovate.json; the override (same
# convention as dockerfile-pins.sh) lets the contract run against a simulated
# final config before dev edits the file. dockerfile-pins.sh's node-from-nvm
# fallback is deliberately not reproduced: this script parses JSON with
# python3 (the chunk's mechanism) and needs no regex-manager execution, so
# node would be an unused dependency.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="${RENOVATE_CONFIG:-renovate.json}"
[ -f "$RENOVATE" ] || { printf 'FAIL: precondition: %s is missing\n' "$RENOVATE" >&2; exit 1; }

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

skip() {
  printf 'skip: %s\n' "$1" >&2
}

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4; do WANT["k$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^k[1-4]$ ]] ||
      fail "unknown test id '$a' (expected k1..k4)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

WORK=$(mktemp -d /tmp/opencode/kubernetes-mcp-version-floor.XXXXXX)

# k1 [AC1] — rule present, exact contract fields, sanctioned position + keyset
if want k1; then
  if python3 - "$RENOVATE" "$WORK/k1-count" <<'PY'
import json, re, sys

cfg_path, count_file = sys.argv[1:3]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

def load_cfg(path):
    # AC1: "parses as JSON5/JSON". The repo's comment style is whole-line //;
    # strip those, then strict json.loads (a trailing inline comment is a
    # style break and must fail here, not be tolerated).
    raw = open(path).read()
    stripped = '\n'.join(l for l in raw.splitlines() if not re.match(r'^\s*//', l))
    return json.loads(stripped)

TARGET = 'ghcr.io/containers/kubernetes-mcp-server'
EXPECT_NAMES = [TARGET]
EXPECT_ALLOWED = '>= v0.0.68'   # byte equality — D3: semver comparator, not a regex

try:
    cfg = load_cfg(cfg_path)
    rules = cfg.get('packageRules')
    if not isinstance(rules, list):
        bad(f'k1: {cfg_path} has no packageRules list (JSON5/JSON parse succeeded; the envelope is missing)')
    # The floor IS the rule that bounds the version, so the floor predicate
    # reads allowedVersions: AD-166 C01 appends a sourceUrl-only rule naming the
    # same image, which cannot move a version and is not a second floor.
    hits = [(i, r) for i, r in enumerate(rules)
            if isinstance(r.get('matchPackageNames'), list) and r['matchPackageNames'] == EXPECT_NAMES
            and 'allowedVersions' in r]
    if len(hits) != 1:
        bad(f'k1: {len(hits)} packageRules carry matchPackageNames == {EXPECT_NAMES!r} together with an allowedVersions key, expected exactly 1 — AC1 uniqueness of the floor')
    i, rule = hits[0]
    hold_idx = [j for j, r in enumerate(rules)
                if isinstance(r.get('description'), str)
                and r['description'].startswith('Hold kubectl')]
    if len(hold_idx) != 1:
        bad(f'k1: {len(hold_idx)} rules whose description starts with "Hold kubectl", expected exactly 1 — it is the neighbour pin anchor of the interface contract')
    if i != hold_idx[0] + 1:
        bad(f'k1: the floor rule is at index {i}, expected immediately after the kubectl-hold rule at index {hold_idx[0]} (interface contract: appended after the kubectl-hold rule — a neighbour pin, not a last-entry check: unrelated rules may legitimately be appended after the floor, as the llama-swap scope rule was)')
    if set(rule) != {'description', 'matchPackageNames', 'allowedVersions'}:
        bad(f'k1: the floor rule keys are {sorted(rule)}, expected exactly [allowedVersions, description, matchPackageNames] — an extra matcher (e.g. matchUpdateTypes) would narrow the floor past the patch-type bumps that actually carried this incident')
    if rule.get('allowedVersions') != EXPECT_ALLOWED:
        bad(f'k1: allowedVersions is {rule.get("allowedVersions")!r}, expected exactly {EXPECT_ALLOWED!r}')
    desc = rule.get('description')
    if not (isinstance(desc, str) and desc.strip() and 'v0.0.68' in desc):
        bad(f'k1: description must be non-empty and mention v0.0.68 (the boundary the floor encodes), got {desc!r}')
    ok('k1: exactly one floor rule, pinned as the kubectl-hold rule\'s immediate neighbour, exact keyset, byte-exact matchPackageNames + allowedVersions, v0.0.68 in description (C02 AC1)')
    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as ex:
    bad(f'k1: the renovate config could not be parsed/evaluated ({type(ex).__name__}: {ex})')
PY
  then
    checks=$((checks + $(cat "$WORK/k1-count")))
  else
    exit 1
  fi
fi

# k2 [AC2] — rule count == 49 and the eight baseline bodies byte-intact at
# their positions around the floor (the six C02-era originals, the cf-6 run -4
# docker.io/alpine/helm hold at index 5, and the llama-swap scope rule that the
# llama-swap echo-proxy ticket's pin chunk appended at a14c4c8c8 — the hold's
# body carries the cf-214 sourceUrl enrichment, the scope rule's the AD-207
# sourceUrl+changelogUrl one). The count is a snapshot literal: cf-96's drift
# re-pin moved it 7→8, AD-166 moves it to 33 (C01's 23 release-notes rules,
# then C03 deletes the no-op golang rule, D33-2A), main's run-454
# gpt-researcher python-base hold moves the merged tree to 34, and AD-218's
# dotnet + AD-217's mariadb + AD-216's MinusPod + AD-224's node rules move it
# to 38, AD-221's link-only catthehacker/ubuntu changelogUrl rule
# (cf-221 C02) to 39, and AD-227 C02's per-dep sourceUrl rule for gnetId 1860
# to 40 (inserted mid-tail at index 32 behind every pinned slot); AD-226's
# github-runners hold rule inserts at index 39 (before catthehacker, which
# stays last — tail-position law) to 41; AD-250 C02's link-only golang
# changelogUrl rule inserts at index 39's ahead slot — before the AD-226
# github-runners hold (catthehacker stays last) — to 42, and AD-234 C02's srsolutions/ilias sourceUrl rule inserts at index 40 immediately after the golang rule (mid-tail behind every pinned slot) to 43; the AD-248 erpnext and AD-228 apache/tika rules land behind them
# (tika after catthehacker — main layout, owner-owned), the AD-240 docker
# changelog-source rule is the 46th at index 42 (docker==hold-1), and AD-280
# C02's busybox link-only changelogUrl rule inserts at index 43 immediately
# before the github-runners hold (busybox==hold-1) to 47, and AD-279 C03's gpt-researcher
# link-only rule inserts at index 45 between the github-runners hold and
# catthehacker (tail-position law) to 48, and AD-278's debian digest-only changelogUrl rule inserts at index 46 immediately before catthehacker (the AD-228 tika tail stays last — owner-owned) to 49. Those rules land behind
# everything pinned here (AD-217's mariadb inserted mid-tail at index 30,
# behind every pinned slot), so the bodies and their positions hold; the
# count alone re-pins to the merged value — the same posture
# forgejo-move-config.sh m5 and services-values-pins.sh v3 take.
# The rule bodies are embedded as literals: today's renovate.json IS the
# baseline, and "no other rule lost or changed" is provable only against it
# (same convention as dev-mcp-fleet.sh's pinned literals; if an unrelated
# renovate.json change lands via main first, the red line names the drifted
# rule so the coordinator routes the literal update — the test is immutable
# to dev).
if want k2; then
  if python3 - "$RENOVATE" "$WORK/k2-count" <<'PY'
import json, re, sys

cfg_path, count_file = sys.argv[1:3]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

def load_cfg(path):
    raw = open(path).read()
    stripped = '\n'.join(l for l in raw.splitlines() if not re.match(r'^\s*//', l))
    return json.loads(stripped)

TARGET = 'ghcr.io/containers/kubernetes-mcp-server'

ORIG_RULES = [
    {
        "description": "Update base Chart nightly",
        "matchFileNames": ["chart/base"],
        "matchUpdateTypes": ["minor", "patch"],
        "automerge": True,
        "automergeSchedule": ["* 1-6 * * *"]
    },
    {
        "description": "Auto Update Proxies",
        "matchFileNames": ["service/proxy"],
        "matchPackageNames": ["base", "monitoring-agent", "external-secrets-bitwarden"],
        "matchUpdateTypes": ["minor", "patch"],
        "automerge": True,
        "automergeSchedule": ["* 1-6 * * *"]
    },
    {
        "description": "Internet facing services.",
        "matchUpdateTypes": ["minor", "patch"],
        "automergeSchedule": ["* 1-6 * * *"],
        "matchPackageNames": [
            "traefik", "keycloakopenid", "keycloakx",
            "ghcr.io/linuxserver/openssh-server", "crowdsec"
        ],
        "lockFileMaintenance": {"enabled": True},
        "automerge": True
    },
    {
        "description": "Non-critical services",
        "matchUpdateTypes": ["minor", "patch"],
        "automergeSchedule": ["* 1-6 * * 2"],
        "matchPackageNames": [
            "argo-cd", "org.keycloak:keycloak-parent", "wekan", "jellyseerr",
            "lidarr", "radarr", "readarr", "sonarr",
            "ghcr.io/home-operations/prowlarr", "ghcr.io/advplyr/audiobookshelf",
            "ghcr.io/kieraneglin/pinchflat", "ghcr.io/onedr0p/qbittorrent",
            "ghcr.io/music-assistant/server", "toertel/logitech-media-server", "alpine"
        ],
        "lockFileMaintenance": {"enabled": True},
        "automerge": True
    },
    {
        "description": "Hold the helm v3 line: ArgoCD renders this repo's charts with helm v3, so v4 updates are held back until that changes. The pattern is slash-wrapped: a bare ^v3. is not a valid semver range, so renovate would error this dep at lookup with no updates.",
        "matchPackageNames": ["helm/helm"],
        "allowedVersions": "/^v3\\./"
    },
    {
        "description": "Hold docker.io/alpine/helm — the forgejo-runner bake's helm tool stage (containers/forgejo-runner/Dockerfile) — on the v3 line: the docker-datasource twin of the helm/helm hold above, whose law it mirrors because ArgoCD renders this repo's charts with helm v3 (D38). Slash-wrapped: docker tags carry no v prefix, so a bare ^3. is not a valid range. sourceUrl points at helm/helm because the image's OCI label names alpine-docker/helm, an auto-build repo with no releases and no changelog; helm/helm GitHub Releases are the only viable source, and the tag families match (v3.22.2 ↔ 3.22.2), so release notes embed.",
        "matchPackageNames": ["docker.io/alpine/helm"],
        "matchDatasources": ["docker"],
        "allowedVersions": "/^3\\./",
        "sourceUrl": "https://github.com/helm/helm"
    },
    {
        "description": "Hold kubectl to the lab cluster minor (k3s v1.36.x per charts/base/templates/k3s-version.yaml); a cluster minor upgrade must bump this pattern together with the Dockerfile pin. The pattern is slash-wrapped: a bare ^v1.36. is not a valid semver range, so renovate would error this dep at lookup with no updates.",
        "matchPackageNames": ["kubernetes/kubernetes"],
        "allowedVersions": "/^v1\\.36\\./"
    },
    {
        "description": "Scope the llama-swap image pin (extracted by the built-in helm-values manager from the repository:/tag: pair in charts/llama-swap/values.yaml) to llama-swap's release-versioned unified-vulkan-<N> tag family. Under the manager's default docker versioning the tag never parses as semver, so no update was ever proposed (the unified-vulkan-262 in-place rebuild of 2026-10-25, which crash-looped the gpu box, passed through unnoticed). A non-slash-wrapped regex would be an invalid semver range, hence versioning (not allowedVersions).",
        "matchPackageNames": ["ghcr.io/mostlygeek/llama-swap"],
        "matchDatasources": ["docker"],
        "versioning": "regex:^unified-vulkan-(?<major>\\d+)$",
        "sourceUrl": "https://github.com/mostlygeek/llama-swap",
        "changelogUrl": "https://github.com/mostlygeek/llama-swap/releases"
    },
]

try:
    rules = load_cfg(cfg_path).get('packageRules') or []
    if len(rules) != 49:
        bad(f'k2: packageRules count is {len(rules)}, expected 49 (the eight baseline rules pinned below + the floor rule + the 38 rules later tickets appended behind them — cf-6\'s calendar rule, main\'s run-454 gpt-researcher python-base hold, the .agents/** kill-switch, AD-166\'s 22 release-notes rules (C03 having dropped the no-op golang rule per D33-2A), AD-218\'s dotnet, AD-217\'s mariadb, AD-216\'s MinusPod, AD-224\'s node, AD-221\'s catthehacker/ubuntu rules (cf-221 C02), AD-227 C02\'s per-dep sourceUrl rule for gnetId 1860, AD-226\'s github-runners hold rule inserted at index 39 immediately before catthehacker, which stays last, and AD-250 C02\'s link-only golang changelogUrl rule inserted at index 39 immediately before the AD-226 github-runners hold (catthehacker stays last), and AD-234 C02\'s srsolutions/ilias sourceUrl rule inserted at index 40 immediately after the AD-250 golang rule (mid-tail behind every pinned slot); the AD-248 erpnext rules and the AD-228 apache/tika rule land behind them (tika after catthehacker — main layout, owner-owned), and the the AD-240 docker changelog-source rule is the 46th, inserted at index 42 immediately before the github-runners hold rule (docker==hold-1), and AD-280 C02\'s busybox link-only changelogUrl rule is the 47th, inserted at index 43 immediately before the github-runners hold rule (busybox==hold-1; tika stays last — owner-owned tail), and AD-279 C03\'s gpt-researcher link-only rule is the 48th, inserted at index 45 between the github-runners hold and catthehacker (tail-position law; tika stays last — owner-owned tail)); and AD-278\'s debian digest-only changelogUrl rule inserted at index 46 immediately before catthehacker (the AD-228 tika tail stays last — owner-owned)')
    floor_idx = [i for i, r in enumerate(rules)
                 if isinstance(r.get('matchPackageNames'), list) and r['matchPackageNames'] == [TARGET]
                 and 'allowedVersions' in r]
    if len(floor_idx) != 1:
        bad(f'k2: {len(floor_idx)} rules carry matchPackageNames == [{TARGET!r}] together with an allowedVersions key, expected exactly 1 — the floor is this leg\'s position-shift anchor')
    fi = floor_idx[0]
    for j, want_rule in enumerate(ORIG_RULES):
        i = j if j < fi else j + 1
        if rules[i] != want_rule:
            bad(f'k2: packageRules[{i}] drifted from the baseline body (description {want_rule["description"][:40]!r}...): C02 forbids touching any other rule — got {rules[i]!r}')
    ok('k2: exactly 49 packageRules; the eight baseline rule bodies are byte-intact at their positions around the floor (C02 AC2)')

    descs = [r.get('description') for r in rules]
    for want_rule in ORIG_RULES:
        n = descs.count(want_rule['description'])
        if n != 1:
            bad(f'k2: baseline description {want_rule["description"][:60]!r}... occurs {n} times, expected exactly once')
    ok('k2: each of the eight baseline descriptions is present exactly once (C02 AC2)')
    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as ex:
    bad(f'k2: the renovate config could not be parsed/evaluated ({type(ex).__name__}: {ex})')
PY
  then
    checks=$((checks + $(cat "$WORK/k2-count")))
  else
    exit 1
  fi
fi

# k3 [AC3] — matching exclusivity: the floor binds ONE package and nothing
# else claims it FOR VERSION CONTROL. Static exact-name semantics here; the live
# MCP test_package_rules triple (header). The prefix variant and other ghcr
# images must NOT match — matchPackageNames is exact-membership, so a
# wildcard or slash-wrapped (regex-flavored) entry would silently widen the
# hold to every kubernetes-mcp-server-anything tag.
# The second-claimant law is scoped to the hazard this leg exists for: the
# 2026-10-25 crashloop, where a bump crossed the v0.0.68 boundary that dropped
# the CLI flags charts/hivetools' --config args depend on (the floor landed at
# PR #704) — i.e. a rule letting a version in that ArgoCD cannot run. A
# rule naming the image therefore fails ONLY when it carries a version-affecting
# field (VERSION_FIELDS below). Changelog metadata cannot move a version, so
# AD-166 C01 rule 17 — a sourceUrl-only rule for exactly this image — is allowed
# and earns its own pass line (ruled for AD-166; disclosed at Final Review).
if want k3; then
  if python3 - "$RENOVATE" "$WORK/k3-count" <<'PY'
import json, re, sys

cfg_path, count_file = sys.argv[1:3]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

def load_cfg(path):
    raw = open(path).read()
    stripped = '\n'.join(l for l in raw.splitlines() if not re.match(r'^\s*//', l))
    return json.loads(stripped)

TARGET = 'ghcr.io/containers/kubernetes-mcp-server'
NEGATIVES = [TARGET + '-old', 'ghcr.io/ownyourio/wekan-mcp']
# Fields that can bound, force or disable an update: the ways a rule can defeat
# the floor. sourceUrl/changelogUrl/description are lookup and display metadata.
VERSION_FIELDS = ('allowedVersions', 'versioning', 'enabled', 'automerge', 'matchUpdateTypes')

def pattern_matches(p, dep):
    # Renovate matchPackagePatterns are JS regexes, optionally /.../ wrapped.
    m = re.match(r'^/(.+)/([a-z]*)$', p)
    src, flags = (m.group(1), m.group(2)) if m else (p, '')
    try:
        return re.search(src, dep) is not None
    except re.error:
        return p == dep

try:
    rules = load_cfg(cfg_path).get('packageRules') or []
    floor_idx = [i for i, r in enumerate(rules)
                 if isinstance(r.get('matchPackageNames'), list) and TARGET in r['matchPackageNames']
                 and 'allowedVersions' in r]
    if len(floor_idx) != 1:
        bad(f'k3: expected exactly one rule naming {TARGET} with an allowedVersions key, found indices {floor_idx} (the floor rule is absent — nothing bounds the package)')
    fi = floor_idx[0]

    names = rules[fi]['matchPackageNames']
    if len(names) != 1 or names[0] != TARGET:
        bad(f'k3: floor rule matchPackageNames is {names!r}, expected exactly [{TARGET!r}] — a single exact entry')
    if '*' in names[0] or names[0].startswith('/'):
        bad(f'k3: floor matchPackageNames entry {names[0]!r} looks wildcarded or slash-wrapped (pattern semantics) — matchPackageNames is exact membership; a pattern there would hold sibling images (e.g. the -old prefix)')
    for neg in NEGATIVES:
        if neg in names:
            bad(f'k3: floor rule also names {neg!r} — must match ONLY {TARGET!r}')
    ok(f'k3: floor rule is a single exact-name entry; the -old prefix variant and wekan-mcp are outside it (C02 AC3)')

    others = [r for i, r in enumerate(rules) if i != fi]
    for r in others:
        mpn = r.get('matchPackageNames') or []
        mpp = r.get('matchPackagePatterns') or []
        moved = [f for f in VERSION_FIELDS if f in r]
        if TARGET in mpn and moved:
            bad(f'k3: a SECOND rule names {TARGET} and carries version-affecting {", ".join(moved)} ({r.get("description", "<no description>")[:60]!r}...) — a second claimant could override or intersect the floor')
        elif TARGET in mpn:
            ok(f'k3: a second rule names {TARGET} for changelog metadata only ({r.get("description", "<no description>")[:60]!r}...; none of {", ".join(VERSION_FIELDS)}) — allowed, it cannot move the floor')
        for p in mpp:
            if pattern_matches(p, TARGET):
                bad(f'k3: non-floor rule ({r.get("description", "<no description>")[:60]!r}...) has matchPackagePatterns entry {p!r} that also matches {TARGET!r} — an unaccounted second matcher could override or intersect the floor (k3 proves exclusivity statically; MCP test_package_rules is the live triple)')
    ok(f'k3: no other rule takes {TARGET} for version control via literal names or patterns ({len(others)} other rules checked) (C02 AC3)')
    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as ex:
    bad(f'k3: the renovate config could not be parsed/evaluated ({type(ex).__name__}: {ex})')
PY
  then
    checks=$((checks + $(cat "$WORK/k3-count")))
  else
    exit 1
  fi
fi

# k4 [AC4] — structural sanity only (typo guard). Real Renovate-schema
# validation is the agent-run MCP step named in the header; a bash script
# cannot load Renovate's own schema offline.
if want k4; then
  if python3 - "$RENOVATE" "$WORK/k4-count" <<'PY'
import json, re, sys

cfg_path, count_file = sys.argv[1:3]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

def load_cfg(path):
    raw = open(path).read()
    stripped = '\n'.join(l for l in raw.splitlines() if not re.match(r'^\s*//', l))
    return json.loads(stripped)

TARGET = 'ghcr.io/containers/kubernetes-mcp-server'

try:
    rules = load_cfg(cfg_path).get('packageRules') or []
    hits = [r for r in rules
            if isinstance(r.get('matchPackageNames'), list) and TARGET in r['matchPackageNames']
            and 'allowedVersions' in r]
    if len(hits) != 1:
        bad(f'k4: the floor rule (the {TARGET} rule carrying allowedVersions) is not uniquely present (found {len(hits)}) — structural sanity is unassessable (missing-fix state)')
    rule = hits[0]
    av = rule.get('allowedVersions')
    if not isinstance(av, str):
        bad(f'k4: allowedVersions is {av!r}, expected a string')
    if not av.startswith('>='):
        bad(f'k4: allowedVersions {av!r} does not start with ">=" — a floor, not an exclusion list or regex (D3 rejected the regex floor as fragile across future tag formats)')
    if 'v0.0.68' not in av:
        bad(f'k4: allowedVersions {av!r} does not carry the floor tag v0.0.68 (the flag→TOML boundary)')
    desc = rule.get('description')
    if not (isinstance(desc, str) and desc.strip()):
        bad(f'k4: description is empty — the rationale for the hold is the only place a future reader learns WHY the floor exists')
    ok('k4: allowedVersions is a ">= v0.0.68" semver floor with a non-empty rationale (C02 AC4 structural guard; MCP validate_config is the real schema gate)')
    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as ex:
    bad(f'k4: the renovate config could not be parsed/evaluated ({type(ex).__name__}: {ex})')
PY
  then
    checks=$((checks + $(cat "$WORK/k4-count")))
  else
    exit 1
  fi
fi

rm -rf "$WORK"

printf 'PASS: kubernetes-mcp-version-floor checks (%d ok)\n' "$checks"
