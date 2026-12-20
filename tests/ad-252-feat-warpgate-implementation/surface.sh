#!/usr/bin/env bash
# AD-252 Warpgate implementation — repo-wide surface lane (agent-test, 2026-12-16).
#
# Pins the twelve chunks' cross-cutting acceptance criteria that live in
# services/gpu/prod/values.yaml, custom-values/gpu/prod-values.yaml,
# services/gpu/prod/templates/, the repo notes and the docs surfaces — the
# arms a per-chart pytest suite cannot reach (the repo tree as a whole).
#
# AC trace:
#   t1 [C01 AC1,AC6; C21 AC1,AC2] blast radius: default esb render kind-set
#       compare vs the captured base state; the chart byte-identical to
#       origin/main (the BSM block un-landed, C21 task A); gpu's charts:
#       entry keeps the forge-published 2026.12.2 seat pin (A-Q15) and names
#       no ownyourio.github.io
#   t2 [C01 AC7; C21 AC2] sentinel 1:1 sweep for the ticket's keys + the pin
#       table exists with the Phase 0 component set incl. Barman
#       "not installed", the ESO 0.19.1 -> 2.15.0 before/after rows and no
#       bitwarden-sdk-server row
#   t3 [C02 AC1-AC4] network-ground note: ports 2222/2223, the shared
#       address, the traffic policy, the three O-3 checks
#   t4 [C02 AC5]     no-new-component sweep (kube-vip/metallb/externalIPs/
#       loadBalancerIP) against the captured base hits
#   t5 [C03]         build-lane arms for containers/warpgate-approvals
#   t6 [C04]         build-lane arms for containers/warpgate-ssh-mcp
#   t7 [C05 AC1-AC3] bash -n + approve-exec selftest + bypass grep
#   t8 [C05 AC4,AC6] sshd Match shape + sudoers/authorized_keys placeholders
#   t9 [C05 AC5]     bootstrap guards (console flag, root, idempotency)
#   t10[C06 AC6]     warpgate-ns seat trio + appset element + sentinel sweep
#   t11[C07 AC7; C23 AC2/AC3] ntfy seat wiring + the no-secret custom-values
#       posture + the ingress.subdomains.ntfy entry (clusterBase, no
#       serviceName, port 8080) whose service string equals the ExternalName
#       alias the chart emits (helm-gated equality leg)
#   t12[C08 AC3; C26 AC2/AC3] warpgate-approvals seat trio + UUID legs 1:1
#       + the ingress.subdomains.approvals entry (clusterBase, no
#       serviceName, port 8080 = the pod's HTTP port, service = the alias)
#   t13[C09 AC11; C26 AC2/AC3] the two warpgate seats' trio wiring + sentinel
#       1:1 + their ingress.subdomains entries (clusterBase, no serviceName,
#       port 8888, service = gpu-<seat>)
#   t14[C09]         values hygiene: no latest/main tag, one literal IP,
#       placeholder input ids
#   t15[C10]         seed wiring: seed gate + endpoint needles
#   t16[C11 AC1-AC3, re-pinned C17] the two MCPServers + the warpgate-
#       keycloak OIDC config (values layer) + default-inert
#   t17[C11 AC4-AC6, re-pinned C17, re-anchored C25] MCP isolation: netpol
#       legs graded from the merged chart's seat renders (the umbrella home
#       retires with the move), no cross-reference, no openchamber-mcp SA,
#       no RBAC on the agent path
#   t18[C11 AC7; C21 AC6/AC7, re-anchored C25] MCP secret wiring: both key
#       ESes on bitwarden-login/SecretStore with property password (default
#       ns), Delete, template home rule at charts/warpgate/templates (C25:
#       the umbrella home retires with the move), and the one-item-two-readers
#       pair named by the same PM item slug in both custom-values legs
#   t19[C12 AC1-4,6; C21 AC8] docs: rulesync check, runbook tables,
#       placeholder count (re-counted 2026-12-20: the leg O-1 hand filled
#       18 legs 62->44, the approvals-netpol drop 44->39, the host-token
#       removal 39->36, the O-10 hand 36->33)
#   t20[C12 AC5,AC7] secret sweep + the OpenCode snippet's single home
#   t21[C13 AC1-AC5] keycloak script: bash -n, object set, create-or-update
#       guards, secret hygiene, --verify field list (addendum, 2026-12-18)
#   t22[C13 AC6]     keycloak runbook legs: O-10, the two O-1 roster rows,
#       no placeholder planted by C13
#   t23[C14]         pin-note addendum rows (OpenBao 0.30.9/v2.7.4 + GHSA,
#       Keycloak floor, OpenCode) — the openbao project placeholder arm
#       retired with the BSM block (C21 task A removes the leg)
#   t24[C15 AC1-AC8] openbao setup script: bash -n, no in-pod shell, role
#       field set, forbidden-extension sweep, path allow-list, policy text
#       isolation, root-token hygiene, selftest, runbook O-11 + V-ids
#   t25[C16 AC4-AC8] token-proxy build-lane arms + seat trio + sentinel
#       1:1 + the two placeholder UUID legs
#   t26[C17 AC1-AC3] hivetools gpu-seat render: warpgate-keycloak issuer +
#       jwksAllowPrivateIP, per-server audience, two-policy authz, the
#       no-warpgate-sa / no-kubernetesServiceAccount / no-openchamber-mcp sweeps
#   t27[C17 AC4-AC6] Cedar text (tool names vs the C04 server, no wildcard,
#       no forbid), the netpol retarget greps, the MCP_*_TOKEN grep pair
#   t28[C18 AC6-AC8] seed/O-4 endpoint-roster agreement, MCPServer static-key
#       invariance, the approve-exec hash pin (C18+C19 share it)
#   t29[C19]         principals files, README order markers, no CA public
#       key in Git
#   t30[C20 AC2-AC6,AC9; C21 F] runbook addendum part: legs O-1..O-13,
#       V-1..V-14, D-A..D-G in both files, non-goal sentences, referenced
#       paths exist; the O-1 section re-anchored to the 18-item PM roster
#       with no BSM wording, O-2 kept live over the 34-Ready base count
#       without the two-step paragraph, D-10's reason replaced and D-D
#       marked superseded
#   t31[C21 AC1/AC4/AC6] BSM-vocabulary whole-tree sweep: no cluster-scoped
#       store kind or BSM-era name survives in charts/ services/
#       custom-values/ containers/ scripts/ tests/, and no ticket template
#       renders bitwarden-fields
#   t32[C22 AC2/AC4/AC5; C26 AC1/AC3] the class-closer: element render for all eight
#       ticket seats (each rendered with the values the appset actually
#       hands it — zero OVERRIDE_VIA_CUSTOM_VALUES per element) + the
#       deletionPolicy path sweep (no spec-level declaration anywhere,
#       target.deletionPolicy Delete wherever a declaration names it, the
#       three named secrets required) + the AC5 pruned-path grep belt
#   t33[C24 AC1/AC2/AC6, task C] one warpgate chart: the three retired chart
#       directories gone, the three role suites present under
#       charts/warpgate/tests, every ticket seat's charts: entry naming a
#       chart path that exists (the class C24 can create), the dependency
#       mechanism (warpgate OCI dep with condition: warpgateInstance.enabled
#       + app-template), and the AC6 whole-tree grep for retired paths
#   t34[C25 AC1/AC3, task A] the eight templates' new home: the service
#       directory carries no warpgate|mcp-ssh file, the eight template
#       files stand under charts/warpgate/templates, the two MCP-key
#       sentinels live in their proxy seat blocks (not the umbrella top
#       level), and the sentinel sweep re-run (its C25 section grades the
#       leg migration: seat-block pairing, no top-level orphan)
#   t35[C27 AC1-AC3, task D] the ssh alias pair: proxy-local names ssh
#       with target gpu + the A-Q19 chain and no ssoRedirectPath, gpu
#       names ssh with serviceName ssh + service = the C26 alias the
#       merged chart renders, both renders carry the host strings and
#       the target chain, the warpgate-admin LAN host stays put, and
#       the collision leg (ssh in exactly two subdomains rosters
#       repo-wide) holds
#
# t8/t9 are RE-PINNED for the 2026-12-18 addendum (C19's two-state drop-in
# pair replaces C05's single sshd-99-warpgate.conf; D-E). The C05 keyword
# contract carries into the new files, so the re-pin grades strictly more.
#
# Red posture: the C21 re-anchored arms (t1's chart-revert + seat-pin legs,
# t2's sdk-server sweep, t18's store/property/two-readers legs, t19's 33
# count, t30's O-leg rows, t31 whole) are DESIGNED RED against the current
# BSM-shaped tree and go green only when the C21 swap lands; the chart's
# pytest suites carry the same posture per suite. C22's legs (t32 whole, the
# sweep's per-consumer direction 1 with its named pair, the approvals
# re-pins, the warpgate deletionPolicy arms, the ns element-shape leg) are
# DESIGNED RED against the pre-fix tree — t32/leg 3/leg 4 redden by deleting
# the warpgate-ns custom-values leg — and go green with C22's dev commit.
# C23's legs (t11's ingress-subdomains entry + the alias-name equality render)
# are DESIGNED RED against the pre-restructure tree — the entry does not exist
# and the chart renders no ExternalName alias yet — and go green with C23's
# dev commit. C24's legs (t10/t12/t25's chart-value + role-block re-keys,
# t32's element sweep re-anchored onto the merged chart, t33 whole) are
# DESIGNED RED against the pre-consolidation tree — the merged chart does not
# exist yet — and go green with C24's dev commit; the fixture-presence leg of
# the identity harness is green at base. C25's legs (t17/t18's template-home
# re-anchors onto charts/warpgate/templates, t27's proxy-netpol glob, t32's
# C25 object-set leg, t34 whole, and the sweep's C25 leg-migration section)
# are DESIGNED RED against the pre-move tree — the eight templates still
# stand in services/gpu/prod/templates and the two MCP-key legs still sit at
# the custom-values top level — and go green with C25's dev commit; the C25
# fixture-presence belt and the census leg are green at base. C26's legs
# (t12/t13's ingress.subdomains entries, t32's front-door seat legs, the
# charts/warpgate C26 suites — test_c26_front_doors.py, test_c26_identity.py
# and the re-anchored scaffold/approvals counts) are DESIGNED RED against
# the pre-move tree — the three chart Ingress templates still stand, the
# roster still issues four Certificate pairs, no alias exists at the three
# warpgate seats — and go green with C26's dev commit; t32's sentinel
# sweep needs no re-anchor (the solver leg stays where C22 put it; the
# roster shrinks around it), and the AC8 no-rename arm is green at base.
# C27's legs (t35 whole) are DESIGNED RED against the pre-alias tree —
# neither values entry exists yet — and go green with C27's dev commit.
# Earlier chunks' legs stay
# as pinned. Green-at-base and regression-proof: t2's sentinel sweep leg,
# t4, t14's tag/IP legs, t20's sweep legs, t28's approve-exec hash pin.
# Never weaken an arm to make it pass: a red after the chunk's dev is a real
# failure.
#
# Offline-deterministic except the helm render legs (helm needs
# ~/.local/bin on PATH; exported below) and the rulesync leg (skips when
# unresolvable, ad-286 t6 precedent). No docker, no cluster.
#
# Usage:
#   bash tests/ad-252-feat-warpgate-implementation/surface.sh        # t1..t35
#   bash tests/ad-252-feat-warpgate-implementation/surface.sh t3 t7  # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
export PATH="$HOME/.local/bin:$PATH"

GPU_VALS="services/gpu/prod/values.yaml"
GPU_CV="custom-values/gpu/prod-values.yaml"
GPU_TPL="services/gpu/prod/templates"
NOTES=".agents/notes"
TICKET=".agents/plans/2026/2026-12-ad-252-feat-warpgate-implementation"
SUITE_DIR="tests/ad-252-feat-warpgate-implementation"
DOMAIN="spencerslab.com"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

WORK=$(mktemp -d /tmp/opencode/ad252-surface.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$WORK"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 35); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-9]|[12][0-9]|3[0-5])$ ]] || fail "unknown check id '$a' (expected t1..t35)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

require_helm() {
  command -v helm >/dev/null 2>&1 \
    || { printf 'skip: %s needs helm (export PATH=$HOME/.local/bin:$PATH)\n' "$1" >&2; return 1; }
}

# The ticket's seat keys (the sibling values blocks) for the sweep. The
# addendum's seats join: openbao (C14) and the two token-proxy seats (C16,
# keyed by appName — the appset merges the sibling block under the appName).
SEAT_KEYS="external-secrets-bitwarden warpgate-ns ntfy warpgate-approvals warpgate-admin warpgate-dev hivetools openbao warpgate-token-proxy-dev warpgate-token-proxy-admin"

# ---------------------------------------------------------------------------
# Sentinel 1:1 sweep (t2/t10/t12/t13/t25/t32), re-anchored per consumer by
# C22 (D-R): every OVERRIDE_ sentinel under a ticket seat (services values +
# the new charts' values) pairs with the values root its consumer actually
# reads — a per-app consumer's leg lives in the seat block the appset merges
# into the chart, an umbrella consumer's leg stays top level (D-P). Keys
# read by BOTH consumer classes are named pairs (NAMED_PAIRS), so one key
# with two legs is two named consumer pairs, never a licence for an orphan.
# C25 (D-U) migrates two consumers from the umbrella class to the per-app
# class (the warpgate-mcp-*-key legs move into their proxy seat blocks);
# the C25 section grades that migration unconditionally — the keys are not
# in want_keys until the sentinel moves with them, so the generic branch
# cannot see the pre-move state. No ticket-seat leg in custom-values is
# orphaned; a top-level leg outside the captured base key set must still be
# UUID/PLACEHOLDER-shaped. Prints reasons, exits 1 on any.
# ---------------------------------------------------------------------------
cat >"$WORK/sweep.py" <<'PY'
import re, sys, yaml

gpu, cv = sys.argv[1], sys.argv[2]
seats = sys.argv[3].split()
uuid_re = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", re.I)
ph_re = re.compile(r"^<PLACEHOLDER: .+>$")

gv = yaml.safe_load(open(gpu)) or {}
cvv = yaml.safe_load(open(cv)) or {}

def sentinels(node, path, out):
    if isinstance(node, dict):
        for k, v in node.items():
            sentinels(v, path + [str(k)], out)
    elif isinstance(node, list):
        for i, v in enumerate(node):
            sentinels(v, path + [str(i)], out)
    elif isinstance(node, str) and node == "OVERRIDE_VIA_CUSTOM_VALUES":
        # The ticket's sentinel class only: OVERRIDE_VIA_APPSET (domain/
        # clusterName/namespace in the chart values) is not a custom-values
        # leg and is out of this sweep's scope.
        out.append(path)

# Direction 1: collect the ticket's sentinel key names.
want_keys = set()
hits = []
sentinels({s: gv.get(s) for s in seats if s in gv}, ["seat"], hits)
for path in hits:
    want_keys.add(path[-1])
for c in ("charts/external-secrets-bitwarden", "charts/warpgate-ns",
          "charts/ntfy", "charts/warpgate-approvals", "charts/warpgate",
          "charts/openbao", "charts/warpgate-token-proxy"):
    try:
        doc = yaml.safe_load(open(f"{c}/values.yaml")) or {}
    except FileNotFoundError:
        continue
    chits = []
    sentinels(doc, [c], chits)
    for path in chits:
        want_keys.add(path[-1])

errs = []

def valid(v):
    return bool(uuid_re.match(str(v)) or ph_re.match(str(v)))

# Named consumer pairs (C22 / D-R): keys whose sentinel reaches MORE THAN
# ONE consumer class, each class reading a different values root — the
# values-location walk alone cannot attribute them. Each entry lists every
# (label, values-root) a consumer needs a valid leg in; a leg counts for a
# consumer only at its consumer's root, and any OTHER valid leg for the key
# is an unnamed home (an orphan, not a belt). cert-manager-solver-token is
# read by charts/base's `default` solver Secret through the merged umbrella
# root (top level, an origin/main row) AND by charts/warpgate-ns's four
# namespace copies through the app element (the warpgate-ns seat block) —
# one vault item, two consumer pairs, no second mint. C25 (D-U): the two
# MCP-key legs migrate from the umbrella top level to their proxy seat
# blocks — one consumer pair each, the seat root; the unconditional C25
# section below grades the migration itself (pre-move the keys are not in
# want_keys, so the named branch alone would stay blind until dev lands).
NAMED_PAIRS = {
    "cert-manager-solver-token": [
        ("bitwardenIds.cert-manager-solver-token", cvv.get("bitwardenIds") or {}),
        ("warpgate-ns.bitwardenIds.cert-manager-solver-token",
         (cvv.get("warpgate-ns") or {}).get("bitwardenIds") or {}),
    ],
    # Owner ruling 2026-12-20: the mcp-key legs are ONE item read by TWO
    # seats (the bastion + its proxy) under the <path>-warpgate-<suffix>
    # convention — the same UUID on both. Each named pair lists both reader
    # roots; the generic per-app arm below also accepts an equal-UUID pair.
    "dev-warpgate-mcp-key": [
        ("warpgate-dev.bitwardenIds.dev-warpgate-mcp-key",
         (cvv.get("warpgate-dev") or {}).get("bitwardenIds") or {}),
        ("warpgate-token-proxy-dev.bitwardenIds.dev-warpgate-mcp-key",
         (cvv.get("warpgate-token-proxy-dev") or {}).get("bitwardenIds") or {}),
    ],
    "admin-warpgate-mcp-key": [
        ("warpgate-admin.bitwardenIds.admin-warpgate-mcp-key",
         (cvv.get("warpgate-admin") or {}).get("bitwardenIds") or {}),
        ("warpgate-token-proxy-admin.bitwardenIds.admin-warpgate-mcp-key",
         (cvv.get("warpgate-token-proxy-admin") or {}).get("bitwardenIds") or {}),
    ],
}

def _named_roots(labels):
    """The values roots a named pair's labels name, for the extras check:
    a top-level label ('bitwardenIds.<key>') roots at 'bitwardenIds', a
    seat label ('<seat>.bitwardenIds.<key>') at '<seat>.bitwardenIds'."""
    roots = set()
    for label in labels:
        if label.startswith("bitwardenIds."):
            roots.add("bitwardenIds")
        else:
            roots.add(label.split(".bitwardenIds.")[0] + ".bitwardenIds")
    return roots

for k in sorted(want_keys):
    named = NAMED_PAIRS.get(k)
    if named:
        for label, home in named:
            if not valid(home.get(k)):
                errs.append(f"SENTINEL-1-N: key {k!r} consumer pair {label!r} "
                            f"has no valid leg in {cv}")
        named_roots = _named_roots([label for label, _ in named])
        extras = []
        top = (cvv.get("bitwardenIds") or {}).get(k)
        if top is not None and valid(top) and "bitwardenIds" not in named_roots:
            extras.append(("bitwardenIds." + k, top))
        for seat, blk in cvv.items():
            if isinstance(blk, dict) and seat in seats:
                v = (blk.get("bitwardenIds") or {}).get(k)
                if v is not None and valid(v) and f"{seat}.bitwardenIds" not in named_roots:
                    extras.append((f"{seat}.bitwardenIds.{k}", v))
        if extras:
            errs.append(f"SENTINEL-1-EXTRA: named key {k!r} carries unnamed "
                        f"leg home(s) {extras!r} — every leg must belong to a "
                        f"named consumer pair")
        continue
    # Generic per-app key: the leg lives at the seat block the appset
    # merges into the chart. A top-level leg is NOT a pairing site for a
    # per-app sentinel — the app element never receives one (D-P); that
    # acceptance is exactly the defect C22 fixes.
    seat_legs = []
    for seat, blk in cvv.items():
        if isinstance(blk, dict) and seat in seats:
            v = (blk.get("bitwardenIds") or {}).get(k)
            if v is not None:
                seat_legs.append((f"{seat}.bitwardenIds.{k}", v))
    ok_legs = [(w, v) for w, v in seat_legs if valid(v)]
    if not ok_legs:
        errs.append(f"SENTINEL-1-N: key {k!r} has no valid per-app leg "
                    f"(found {seat_legs!r}) in {cv}")
    elif len({str(v) for _, v in ok_legs}) > 1:
        # Owner ruling 2026-12-20: the mcp-key legs are ONE item read by TWO
        # seats (bastion + proxy) — the same UUID on both. Two legs with
        # DIFFERENT values would be two items, breaking the one-item law;
        # the equality itself is graded by t18.
        errs.append(f"SENTINEL-1-N: key {k!r} has {len(ok_legs)} per-app legs "
                    f"with DIFFERENT values ({ok_legs!r}) — one item, two "
                    f"readers requires the SAME UUID on every seat")
    top = (cvv.get("bitwardenIds") or {}).get(k)
    if top is not None and valid(top):
        errs.append(f"SENTINEL-1-TOP: key {k!r} is a per-app sentinel with a "
                    f"top-level leg — the app element never receives it "
                    f"(D-P/D-R); name the consumer pair or move the leg")

# C25 (D-U) leg migration: the two warpgate-mcp-*-key consumers moved from
# the umbrella top level to their proxy seat blocks. Graded UNCONDITIONALLY
# (pre-move the keys are not in want_keys — the sentinel sits at the gpu
# umbrella top level, which this sweep does not collect — so the branches
# above stay blind until the move lands): exactly one valid leg, at the
# named seat, and no top-level leg or top-level sentinel left behind.
for path in ("dev", "admin"):
    key = f"{path}-warpgate-mcp-key"
    seat = f"warpgate-token-proxy-{path}"
    seat_legs = []
    for s in ("warpgate-token-proxy-dev", "warpgate-token-proxy-admin"):
        v = ((cvv.get(s) or {}).get("bitwardenIds") or {}).get(key)
        if v is not None:
            seat_legs.append((f"{s}.bitwardenIds.{key}", v))
    ok_legs = [(w, v) for w, v in seat_legs if valid(v)]
    if len(ok_legs) != 1 or ok_legs[0][0] != f"{seat}.bitwardenIds.{key}":
        errs.append(f"C25-LEG: key {key!r} has valid per-app leg(s) {ok_legs!r} "
                    f"(all seat legs {seat_legs!r}) — want exactly one, at "
                    f"{seat}.bitwardenIds (D-P/D-U)")
    top = (cvv.get("bitwardenIds") or {}).get(key)
    if top is not None:
        errs.append(f"C25-TOP: key {key!r} still carries a top-level leg "
                    f"{top!r} — C25 moves it to {seat}.bitwardenIds")
    if (gv.get("bitwardenIds") or {}).get(key) == "OVERRIDE_VIA_CUSTOM_VALUES":
        errs.append(f"C25-SENTINEL-TOP: key {key!r} sentinel still stands at "
                    f"the gpu umbrella top level — the moved template reads "
                    f"the seat block (D-P)")

# Ticket-consumed keys stand at NO top level any more, except the
# grandfathered base set and the charts/base solver row C22 named
# (cert-manager-solver-token's top-level leg is charts/base's `default`
# solver Secret — an origin/main row, not this ticket's to cut).
for k in sorted(want_keys):
    if k == "cert-manager-solver-token":
        continue
    top = (cvv.get("bitwardenIds") or {}).get(k)
    if top is not None and valid(top):
        errs.append(f"TICKET-TOP-LEG: key {k!r} is ticket-consumed with a "
                    f"valid top-level leg {top!r} — every ticket consumer "
                    f"reads its own values root (D-P)")

# Direction 2: orphan legs under ticket seat blocks.
# The captured base top-level bitwardenIds key set (2026-12-16) is
# grandfathered; a NEW top-level leg is allowed only UUID/PLACEHOLDER-shaped.
BASE_TOP = {"argocd-sso-secret", "cert-manager-solver-token", "coder-external-auth",
            "coder-pg", "coder-sso-secret", "coder-token-encryption", "github-mcp",
            "grafana-mcp-admin-token", "grafana-mcp-token", "homeassistant-mcp",
            "litellm", "litellm_pg", "litellm_salt_key", "litellm_sso",
            "mcp-pg-coder", "mcp-pg-open-webui", "open-webui-pg", "open-webui-secret",
            "open-webui-sso-secret", "wekan-mcp"}
# Base seat-block legs (2026-12-16 capture) — grandfathered like BASE_TOP.
BASE_SEAT_LEGS = {"hivetools": {"mcp-sso", "mcp-pg-coder", "mcp-pg-flowise",
                                "mcp-pg-langflow", "mcp-pg-n8n", "mcp-pg-open-webui",
                                "mcp-pg-supabase"}}
for seat, blk in cvv.items():
    if not (isinstance(blk, dict) and seat in seats):
        continue
    for k in (blk.get("bitwardenIds") or {}):
        if k not in want_keys and k not in BASE_SEAT_LEGS.get(seat, set()):
            errs.append(f"ORPHAN-LEG: {seat}.bitwardenIds.{k!r} has no sentinel in any ticket source")
for k, v in (cvv.get("bitwardenIds") or {}).items():
    if k in want_keys or k in BASE_TOP:
        continue
    if not (uuid_re.match(str(v)) or ph_re.match(str(v))):
        errs.append(f"LEG-SHAPE: bitwardenIds.{k!r} is neither a UUID nor a <PLACEHOLDER: …> leg")

print(";".join(errs) if errs else "sweep-ok")
sys.exit(1 if errs else 0)
PY

# ---------------------------------------------------------------------------
# t1: blast radius + the retired registry (C01 AC1, AC6; C21 AC1, AC2)
# ---------------------------------------------------------------------------
if want t1; then
  # C21 task A: the nine-cluster chart returns byte-identical to origin/main
  # — the BSM block (sdk-server, cert chain, cluster stores, its test) leaves
  # the tree with the revert. Designed red until the revert lands.
  if ! git diff --quiet origin/main -- charts/external-secrets-bitwarden; then
    fail "t1[C21 AC1]: charts/external-secrets-bitwarden still differs from origin/main — the BSM block has not been un-landed (C21 task A)"
  fi
  if ! out=$(python3 - "$GPU_VALS" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1])) or {}
e = (d.get("charts") or {}).get("external-secrets-bitwarden") or {}
errs = []
repo = str(e.get("repository", ""))
if "ownyourio.github.io" in repo:
    errs.append(f"RETIRED-REGISTRY: the gpu ESO seat still pins {repo}")
if str(e.get("version", "")) == "1.0.10":
    errs.append("STALE-PIN: version 1.0.10 is the retired registry's last — the bump has not landed")
# C21 AC2 (A-Q15 keeps the bump): the seat must still pin the forge-published
# wrapper — the chart revert must not drag the seat back with it.
if str(e.get("version", "")) != "2026.12.2":
    errs.append(f"SEAT-PIN: version {e.get('version')!r}, want 2026.12.2 (A-Q15)")
if "git.spencerslab.com/api/packages/curatedforest/helm" not in repo:
    errs.append(f"SEAT-REPO: repository {repo!r} is not the forge package registry")
print(";".join(errs) if errs else "registry-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t1[C01 AC6, C21 AC2]: $out: $out"; fi
  if require_helm t1; then
    if ! ls charts/external-secrets-bitwarden/charts/external-secrets-*.tgz >/dev/null 2>&1; then
      skip "t1 render leg: esb subchart missing (run: helm dependency update charts/external-secrets-bitwarden) — the registry leg above already ran"
    else
      helm template esb charts/external-secrets-bitwarden \
        --set domain="$DOMAIN" --set clusterName=home --set namespace=default \
        >"$WORK/esb-default.yaml" 2>"$WORK/esb-default.err" \
        || fail "t1: helm template esb failed: $(head -1 "$WORK/esb-default.err")"
      if ! out=$(python3 - "$WORK/esb-default.yaml" <<'PY'
import sys, yaml
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
kinds = {d.get("kind") for d in docs}
# Captured base state (2026-12-16, esb 2026.12.2 + external-secrets 2.15.0).
BASE = {"CustomResourceDefinition", "SecretStore", "ClusterRole", "Deployment",
        "ServiceAccount", "ValidatingWebhookConfiguration", "Service", "Secret",
        "ClusterRoleBinding", "RoleBinding", "Role", "NetworkPolicy"}
errs = []
if kinds != BASE:
    errs.append(f"KIND-DRIFT: default render differs from base: +{sorted(kinds - BASE)} -{sorted(BASE - kinds)}")
for d in docs:
    if d.get("kind") in ("ClusterSecretStore", "Certificate", "Issuer"):
        errs.append(f"NEW-KIND: {d['kind']} {d.get('metadata', {}).get('name')} renders at defaults")
    if "bitwarden-sdk-server" in str(d.get("metadata", {}).get("name", "")):
        errs.append(f"SDK-SERVER: object {d['metadata']['name']} renders at defaults")
print(";".join(errs) if errs else "blast-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t1 (C01 AC1): $out: $out"; fi
      ok "t1[C01 AC1,AC6; C21 AC1,AC2]: chart reverted to origin/main, the seat keeps the forge 2026.12.2 pin, and the default render gains no BSM kind"
    fi
  fi
fi

# ---------------------------------------------------------------------------
# t2: sentinel 1:1 + the pin table (C01 AC7)
# ---------------------------------------------------------------------------
if want t2; then
  out=$(python3 "$WORK/sweep.py" "$GPU_VALS" "$GPU_CV" "$SEAT_KEYS") \
    || fail "t2 (C01 AC7): $out"
  PIN="$NOTES/warpgate-version-pins.md"
  [ -f "$PIN" ] || fail "t2[C01 AC7]: $PIN missing — C01 has not landed the Phase 0 pin table (designed red)"
  for needle in "external-secrets" "v0.19.1" "2.15.0" "CloudNativePG" "cert-manager" \
                "ToolHive" "Warpgate" "ntfy" "Coder" "Kubernetes" \
                "Barman" "not installed" "0.32.0" "1.31.0"; do
    grep -qiF "$needle" "$PIN" \
      || fail "t2[C01 AC7]: the pin table lacks '$needle' — AC7 names every Phase 0 component with a version and a verification method"
  done
  # C21 AC2 (A-Q15): the before/after ESO pair stays; the sdk-server row
  # leaves with the BSM block (designed red until task F lands).
  if grep -qiF "bitwarden-sdk-server" "$PIN"; then
    fail "t2[C21 AC2]: the pin table still carries a bitwarden-sdk-server row — C21 task F deletes it"
  fi
  ok "t2[C01 AC7; C21 AC2]: sentinel sweep green, the pin table names the full Phase 0 component set incl. Barman not-installed, the ESO before/after rows live and the sdk-server row gone"
fi

# ---------------------------------------------------------------------------
# t3: the network-ground contract note (C02 AC1-AC4)
# ---------------------------------------------------------------------------
if want t3; then
  NG="$NOTES/warpgate-network-ground.md"
  [ -f "$NG" ] || fail "t3[C02 AC1-AC4]: $NG missing — C02 has not landed the exposure/egress contract (designed red)"
  for needle in "2222" "2223" "10.0.22.205" "externalTrafficPolicy" "Local" \
                "agent-dev" "agent-admin" "source IP" "kube-router" \
                "2026-12-16" "kubectl"; do
    grep -qF "$needle" "$NG" \
      || fail "t3[C02 AC1-AC4]: the network-ground note lacks '$needle' (AC1-AC4: facts, ports, policy, O-3 checks)"
  done
  if ! out=$(python3 - "$NG" <<'PY'
import sys, re
t = open(sys.argv[1]).read()
errs = []
if not re.search(r"no longer tells the dev path", t):
    errs.append("EGRESS-COST: the note does not state what the shared address no longer provides")
for w in ("client key", "account", "database", "NetworkPolic"):
    if w not in t:
        errs.append(f"COMPENSATION: the note lacks the replacement control '{w}'")
print(";".join(errs) if errs else "egress-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t3[C02 AC3]: $out: $out"; fi
  ok "t3[C02 AC1-AC4]: the network-ground note carries the listener/egress contract, the cost and the O-3 checks"
fi

# ---------------------------------------------------------------------------
# t4: no-new-component sweep (C02 AC5)
# ---------------------------------------------------------------------------
if want t4; then
  [ -d charts/kube-vip ] && fail "t4[C02 AC5]: charts/kube-vip exists — the ticket ships no VIP component (AC5)"
  # Base allowlist: the three pre-existing comment URL hits (music-assistant,
  # snapcast x2) are not mechanisms; everything else in the graded trees is a
  # hit this ticket added. /tests/ paths are excluded: this ticket's own
  # suites grade the banned spellings (a mechanism hit in a test file is not
  # a shipped component), and the values/templates the sweep guards carry no
  # test files.
  hits=$(grep -rEn "kube-vip|metallb|externalIPs|loadBalancerIP" \
            charts/ services/ custom-values/ containers/ scripts/ 2>/dev/null \
         | grep -v "/tests/" \
         | grep -vF "https://metallb.universe.tf/usage/#local-traffic-policy" || true)
  [ -z "$hits" ] || fail "t4[C02 AC5]: the ticket added a retired-mechanism spelling:
$hits"
  ok "t4[C02 AC5]: no kube-vip/MetalLB/externalIPs/loadBalancerIP outside the three base comment hits"
fi

# ---------------------------------------------------------------------------
# t5/t6: build-lane arms for the two new containers (C03, C04)
# ---------------------------------------------------------------------------
build_lane() {  # <arm> <dir> <chunk>
  local arm="$1" dir="$2" chunk="$3"
  [ -d "$dir" ] || fail "$arm[$chunk]: $dir missing — the chunk has not landed (designed red)"
  local name
  name=$(basename "$dir")
  [[ "$name" =~ ^[a-z0-9]([-a-z0-9]*[a-z0-9])?$ ]] \
    || fail "$arm[$chunk]: '$name' is not DNS-safe — the build lane's gate"
  local df="$dir/Dockerfile"
  [ -f "$df" ] || fail "$arm[$chunk]: $df missing (the build lane's gate)"
  if ! out=$(python3 - "$df" <<'PY'
import re, sys
t = open(sys.argv[1]).read()
errs = []
froms = [m.group(1) for m in re.finditer(r"(?im)^FROM\s+(\S+)", t)]
if not froms:
    errs.append("NO-FROM")
for f in froms:
    if f == "scratch":
        continue
    if ":" not in f or f.endswith(":latest"):
        errs.append(f"UNPINNED-BASE: {f} — the build lane needs a pinned, non-latest base")
if not re.search(r"(?im)^USER\s+(\d+|[a-z_][a-z0-9_-]*)\s*$", t):
    errs.append("NO-USER: the Dockerfile declares no USER")
else:
    u = re.search(r"(?im)^USER\s+(\d+|[a-z_][a-z0-9_-]*)\s*$", t).group(1)
    if u in ("root", "0"):
        errs.append("ROOT-USER: the image must run non-root")
m = re.search(r"(?im)^ENTRYPOINT\s+(.+)$", t)
if not m:
    errs.append("NO-ENTRYPOINT")
elif not m.group(1).strip().startswith("["):
    errs.append("ENTRYPOINT-NOT-EXEC: the ENTRYPOINT must be exec form (JSON array)")
print(";".join(errs) if errs else "dockerfile-ok")
sys.exit(1 if errs else 0)
PY
); then fail "$arm[$chunk]: $out: $out"; fi
  ok "$arm[$chunk]: $dir is build-lane ready (DNS-safe name, pinned Dockerfile, non-root USER, exec ENTRYPOINT)"
}
if want t5; then build_lane t5 containers/warpgate-approvals C03; fi
if want t6; then
  build_lane t6 containers/warpgate-ssh-mcp C04
  # C04 AC1's EVALUATION.md verdict names the three disqualified candidates.
  EV="containers/warpgate-ssh-mcp/EVALUATION.md"
  [ -f "$EV" ] || fail "t6[C04 AC1]: $EV missing — the evaluate-first verdict is written before the server ships"
  for c in "agent-ssh" "ssh-mcp" "mcp-ssh-manager"; do
    grep -qF "$c" "$EV" || fail "t6[C04 AC1]: EVALUATION.md does not name candidate '$c'"
  done
  ok "t6[C04 AC1]: EVALUATION.md names all three candidates"
fi

# ---------------------------------------------------------------------------
# t7: target scripts syntax + selftest + no-bypass (C05 AC1-AC3)
# ---------------------------------------------------------------------------
if want t7; then
  T="scripts/warpgate-target"
  [ -d "$T" ] || fail "t7[C05 AC1]: $T missing — C05 has not landed (designed red)"
  for f in "$T"/*.sh "$T/approve-exec"; do
    [ -f "$f" ] || fail "t7[C05 AC1]: $f missing"
    bash -n "$f" || fail "t7[C05 AC1]: bash -n failed on $f"
  done
  [ -x "$T/approve-exec" ] || fail "t7[C05]: approve-exec is not executable (mode 0755 when installed)"
  rc=0
  bash "$T/approve-exec" selftest >"$WORK/selftest.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] || fail "t7[C05 AC1]: approve-exec selftest failed (rc=$rc): $(tail -5 "$WORK/selftest.log")"
  grep -qE "approved|denied|expired|77|78|79" "$WORK/selftest.log" \
    || fail "t7[C05 AC1]: the selftest printed no branch table (approved-run/denied-77/timeout-79/path-failure-78)"
  if grep -qEi "auto.?approve|allowlist|cached.?approval|skip.?when.?service.?down|operator.?offline" "$T/approve-exec"; then
    fail "t7[C05 AC3]: approve-exec carries a bypass-vocabulary hit — fail-closed law, no exceptions"
  fi
  grep -q "exit 77" "$T/approve-exec" && grep -q "exit 78" "$T/approve-exec" && grep -q "exit 79" "$T/approve-exec" \
    || fail "t7[C05 AC1]: approve-exec does not carry the 77/78/79 exit paths"
  ok "t7[C05 AC1-AC3]: scripts pass bash -n, the selftest exits 0, no bypass vocabulary, 77/78/79 present"
fi

# ---------------------------------------------------------------------------
# t8: sshd drop-in pair (C19 AC2-AC5, AC8 — re-pinned from C05 AC4/AC6 by
# D-E: the single sshd-99-warpgate.conf is renamed and split into the two
# reviewed states; the C05 keyword contract carries into both)
# ---------------------------------------------------------------------------
if want t8; then
  T="scripts/warpgate-target"
  MIG="$T/sshd-90-agents-migration.conf"
  FIN="$T/sshd-90-agents.conf"
  [ -f "$MIG" ] || fail "t8[C19 AC2]: $MIG missing — C19 has not landed the two-state drop-in pair (designed red)"
  [ -f "$FIN" ] || fail "t8[C19 AC2]: $FIN missing (designed red until C19)"
  [ ! -f "$T/sshd-99-warpgate.conf" ] \
    || fail "t8[C19/D-E]: $T/sshd-99-warpgate.conf still present — the rename deletes the old name"
  if ! out=$(python3 - "$MIG" "$FIN" <<'PY'
import re, sys
mig_p, fin_p = sys.argv[1], sys.argv[2]
errs = []

def effective_lines(p):
    out = []
    for line in open(p):
        s = line.strip()
        if not s or s.startswith("#"):
            continue
        out.append(s)
    return out

def kws(lines):
    out = {}
    for line in lines:
        parts = line.split(None, 1)
        if len(parts) == 2:
            out[parts[0]] = parts[1]
    return out

mig, fin = effective_lines(mig_p), effective_lines(fin_p)

# AC2: the two files differ ONLY in the two AuthorizedKeysFile lines.
diffs = [(i, a, b) for i, (a, b) in enumerate(zip(mig, fin)) if a != b]
if len(mig) != len(fin):
    errs.append(f"DIFF-COUNT: the two files have {len(mig)}/{len(fin)} effective lines — a state drift beyond the pinned pair")
akf = [d for d in diffs if d[1].split()[0] == "AuthorizedKeysFile" or d[2].split()[0] == "AuthorizedKeysFile"]
if len(diffs) != 2 or len(akf) != 2:
    errs.append(f"DIFF-PIN: {len(diffs)} differing lines ({[d[1] for d in diffs]!r}) — want exactly the two AuthorizedKeysFile lines")
else:
    for i, a, b in diffs:
        if "authorized_keys/%u" not in a or b.split(None, 1)[1] != "none":
            errs.append(f"DIFF-VALUE at line {i}: migration {a!r} -> final {b!r}, want the authorized_keys line -> none")

# AC3: ordering is the security property — LogLevel VERBOSE global and
# first, both address-matched blocks before the catch-all.
for p, lines in ((mig_p, mig), (fin_p, fin)):
    matches = [i for i, l in enumerate(lines) if l.startswith("Match")]
    if len(matches) != 3:
        errs.append(f"{p}: {len(matches)} Match blocks, want exactly 3")
        continue
    headers = [lines[i][5:].strip() for i in matches]
    if not re.match(r"^User agent-dev Address 10\.0\.22\.205$", headers[0]):
        errs.append(f"{p}: block 1 {headers[0]!r}, want 'User agent-dev Address 10.0.22.205'")
    if not re.match(r"^User agent-admin Address 10\.0\.22\.205$", headers[1]):
        errs.append(f"{p}: block 2 {headers[1]!r}, want 'User agent-admin Address 10.0.22.205'")
    if headers[2] != "User agent-dev,agent-admin":
        errs.append(f"{p}: the catch-all must come LAST, got {headers[2]!r} at position 3")
    if "LogLevel VERBOSE" not in lines or lines.index("LogLevel VERBOSE") > matches[0]:
        errs.append(f"{p}: LogLevel VERBOSE must be global and outside every Match (before the first Match)")

# AC4: path isolation — each block names only its own CA file; no line
# names both. AC5: the hardening keyword sets.
USER_KW = {"AuthenticationMethods": "publickey",
           "ForceCommand": "/usr/local/sbin/approve-exec",
           "PermitTTY": "no", "DisableForwarding": "yes",
           "PermitOpen": "none", "PermitListen": "none",
           "PermitTunnel": "no", "PermitUserRC": "no", "MaxSessions": "1",
           "AuthorizedPrincipalsFile": "/etc/ssh/principals/%u"}
LOCK_KW = {"AuthorizedKeysFile": "none", "PasswordAuthentication": "no",
           "KbdInteractiveAuthentication": "no", "ForceCommand": "/bin/false"}
CA = {0: "ssh-dev.pub", 1: "ssh-admin.pub"}
for p, lines in ((mig_p, mig), (fin_p, fin)):
    # Split into (header, body) sections by Match line.
    sections, cur, hdr = [], [], None
    for line in lines:
        if line.startswith("Match"):
            if hdr is not None:
                sections.append((hdr, cur))
            hdr, cur = line[5:].strip(), []
        else:
            cur.append(line)
    sections.append((hdr, cur))
    for idx, ca in CA.items():
        if idx >= len(sections):
            continue
        body = kws(sections[idx][1])
        for k, v in USER_KW.items():
            if body.get(k) != v:
                errs.append(f"{p} block {idx + 1}: {k} {body.get(k)!r}, want {v!r}")
        if body.get("TrustedUserCAKeys") != f"/etc/ssh/ca/{ca}":
            errs.append(f"{p} block {idx + 1}: TrustedUserCAKeys {body.get('TrustedUserCAKeys')!r}, want /etc/ssh/ca/{ca}")
        peer = "ssh-admin.pub" if ca == "ssh-dev.pub" else "ssh-dev.pub"
        if peer in "\n".join(sections[idx][1]):
            errs.append(f"{p} block {idx + 1}: names the peer CA ({peer})")
    for line in lines:
        if "ssh-dev.pub" in line and "ssh-admin.pub" in line:
            errs.append(f"{p}: a line names both CAs: {line!r}")
    if len(sections) >= 4:
        lock = kws(sections[3][1])
        for k, v in LOCK_KW.items():
            if lock.get(k) != v:
                errs.append(f"{p} catch-all: {k} {lock.get(k)!r}, want {v!r}")
    # AC8: no GLOBAL TrustedUserCAKeys (V-9's repo-side half). Scoped to
    # the PRE-Match section: the AC4 leg REQUIRES the key inside each
    # Match block, so scanning all effective lines contradicted it — no
    # file could satisfy both (dev's empirically-proven C19 deviation).
    global_ca = [l for l in lines[:matches[0]] if l.startswith("TrustedUserCAKeys")]
    if global_ca:
        errs.append(f"{p}: a global TrustedUserCAKeys line exists: {global_ca!r}")
    ips = set(re.findall(r"\b(?:\d{1,3}\.){3}\d{1,3}\b", "\n".join(lines)))
    ips.discard("10.0.22.205")
    if ips:
        errs.append(f"{p}: EXTRA-ADDRESS {sorted(ips)} — only the C02 contract address is allowed")
print(";".join(errs) if errs else "sshd-pair-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t8[C19 AC2-AC5,AC8]: $out"; fi
  # C05 AC6's sudoers/bootstrap contract survives the rename (C19 keeps
  # every C05 guard): the deny line, the restrict prefix, the placeholders.
  SUDO="$T/agent-admin.sudoers"
  BOOT="$T/bootstrap-target.sh"
  [ -f "$SUDO" ] || fail "t8[C05 AC6]: $SUDO missing"
  grep -q "<PLACEHOLDER: I-6" "$SUDO" \
    || fail "t8[C05 AC6]: agent-admin.sudoers lacks the <PLACEHOLDER: I-6 …> token"
  [ -f "$BOOT" ] || fail "t8[C05 AC6]: $BOOT missing"
  grep -qF 'agent-dev ALL=(ALL) !ALL' "$BOOT" \
    || fail "t8[C05 AC6]: bootstrap-target.sh lacks the exact deny line 'agent-dev ALL=(ALL) !ALL'"
  grep -qF 'restrict,from="10.0.22.205"' "$BOOT" \
    || fail "t8[C05 AC6]: bootstrap-target.sh lacks the restrict,from= authorized_keys prefix"
  grep -q "<PLACEHOLDER:" "$BOOT" \
    || fail "t8[C05 AC6]: bootstrap-target.sh carries no <PLACEHOLDER: …> tokens (the client public key waits on I-5/C10)"
  ok "t8[C19 AC2-AC5,AC8]: the two-state pair differs only in the AuthorizedKeysFile lines; ordering, path isolation, hardening set and the no-global-CA law hold; C05 sudoers/bootstrap contract intact"
fi

# ---------------------------------------------------------------------------
# t9: bootstrap guards (C05 AC5, extended by C19 AC6/AC7: the state flag,
# the CA args, the clock gate, the sshd -t refusal and the check-sshd mode)
# ---------------------------------------------------------------------------
if want t9; then
  BOOT="scripts/warpgate-target/bootstrap-target.sh"
  [ -f "$BOOT" ] || fail "t9[C05 AC5]: $BOOT missing (designed red until C05)"
  bash -n "$BOOT" || fail "t9[C05 AC5]: bash -n failed on $BOOT"
  grep -qF "set -euo pipefail" "$BOOT" || fail "t9[C05 AC5]: $BOOT lacks set -euo pipefail"
  grep -qF -- "--i-have-a-console-open" "$BOOT" \
    || fail "t9[C05 AC5]: $BOOT lacks the --i-have-a-console-open acknowledgement"
  grep -qE "EUID|id -u" "$BOOT" || fail "t9[C05 AC5]: $BOOT has no root check"
  # The refusal must fire before any mutation: run it as non-root without the
  # flag and with the flag — both must exit non-zero having touched nothing.
  rc=0; bash "$BOOT" >/dev/null 2>&1 || rc=$?
  [ "$rc" -ne 0 ] || fail "t9[C05 AC5]: bootstrap-target.sh ran without the console flag (rc=0) — the refusal is not armed"
  rc=0; bash "$BOOT" --i-have-a-console-open >/dev/null 2>&1 || rc=$?
  [ "$rc" -ne 0 ] || fail "t9[C05 AC5]: bootstrap-target.sh ran as non-root with the console flag (rc=0) — the root check is not armed"
  grep -qE "visudo -cf" "$BOOT" || fail "t9[C05 AC5]: $BOOT does not validate with visudo -cf"
  for w in "find" "tar" "env" "systemctl edit"; do
    grep -qF "$w" "$BOOT" || fail "t9[C05 AC5]: the sudoers-equivalence stop rule lacks '$w'"
  done
  grep -qE "marker|state" "$BOOT" || fail "t9[C05 AC5]: $BOOT shows no idempotency marker/state needle"
  # C19 AC6/AC7 legs (the check-sshd mode is the C05 operator-mode precedent:
  # the binary is absent in agent sessions, so the repo-side leg is the shape).
  grep -qE -- "--state" "$BOOT" || fail "t9[C19 AC6]: $BOOT lacks the --state migration|final flag"
  grep -qE -- "--dev-ca" "$BOOT" && grep -qE -- "--admin-ca" "$BOOT" \
    || fail "t9[C19 AC6]: $BOOT lacks the --dev-ca/--admin-ca CA install legs"
  grep -qE "ssh-ed25519" "$BOOT" \
    || fail "t9[C19 AC6]: the CA installer does not validate the ssh-ed25519 single-line shape"
  grep -qE "chronyc|timedatectl" "$BOOT" \
    || fail "t9[C19 AC6]: the clock gate has no chronyc/timedatectl measurement"
  grep -qE "sshd -t" "$BOOT" \
    || fail "t9[C19 AC6]: $BOOT never runs sshd -t (hard rule 6: before every reload)"
  grep -q "check-sshd" "$BOOT" \
    || fail "t9[C19]: $BOOT lacks the check-sshd mode (V-7/V-9 answered from the target)"
  # The check-sshd assertions must name every value V-7 asks for, including
  # the wrong-address fall-through and the V-9 global-CA check.
  for needle in "forcecommand" "/bin/false" "trustedusercakeys"; do
    grep -qiF "$needle" "$BOOT" \
      || fail "t9[C19 AC8]: check-sshd lacks the '$needle' assertion (V-7/V-9 vocabulary)"
  done
  ok "t9[C05 AC5 + C19 AC6-AC8]: bootstrap guards armed incl. state flag, CA legs, clock gate, sshd -t and the check-sshd mode"
fi

# ---------------------------------------------------------------------------
# t10: warpgate-ns seat trio + appset element (C06 AC6)
# ---------------------------------------------------------------------------
if want t10; then
  if ! out=$(python3 - "$GPU_VALS" "$GPU_CV" <<'PY'
import sys, yaml
gv, cv = sys.argv[1], sys.argv[2]
d = yaml.safe_load(open(gv)) or {}
cvv = yaml.safe_load(open(cv)) or {}
errs = []
e = (d.get("charts") or {}).get("warpgate-ns")
if not e:
    errs.append("CHARTS-ENTRY: no charts.warpgate-ns entry")
else:
    if e.get("namespace") != "default":
        errs.append(f"namespace {e.get('namespace')!r}, want default")
    # C24 task B: the seat keeps its release/appName identity but re-keys
    # onto the merged chart — the entry must name charts/warpgate.
    if str(e.get("chart", "warpgate-ns")) != "warpgate":
        errs.append(f"chart {e.get('chart')!r}, want warpgate (C24: one warpgate chart)")
blk = d.get("warpgate-ns")
if not isinstance(blk, dict):
    errs.append("SIBLING-BLOCK: no sibling warpgate-ns: values block")
else:
    # C24 task A: the roster is role-shaped and lives in the scaffold role
    # block once the seat block is re-keyed to the merged schema.
    ns = (blk.get("scaffold") or {}).get("namespaces")
    if not isinstance(ns, list):
        errs.append("namespaces: the scaffold role block carries no namespaces: list")
    else:
        names = sorted(str(n.get("name")) for n in ns if isinstance(n, dict))
        want = sorted(["warpgate-admin", "warpgate-dev", "ntfy", "warpgate-approvals"])
        if names != want:
            errs.append(f"NAMESPACES: {names} != {want}")
leg = (cvv.get("bitwardenIds") or {}).get("cert-manager-solver-token")
if not leg:
    errs.append("SOLVER-LEG: custom-values/gpu carries no cert-manager-solver-token UUID leg (the base item C06 reuses)")
print(";".join(errs) if errs else "trio-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t10[C06 AC6]: $out: $out"; fi
  out=$(python3 "$WORK/sweep.py" "$GPU_VALS" "$GPU_CV" "$SEAT_KEYS") \
    || fail "t10[C06 AC6]: $out"
  if require_helm t10; then
    if ! ls charts/base/charts/argo-cd-*.tgz >/dev/null 2>&1; then
      skip "t10 appset leg: base subcharts missing (run: helm dependency build charts/base) — the values-level trio arm above already ran"
    else
      helm template base charts/base -f "$GPU_VALS" --set serviceName=gpu \
        --set "domain=$DOMAIN" --set clusterName=gpu \
        --show-only templates/appset-charts.yaml >"$WORK/appset.yaml" 2>"$WORK/appset.err" \
        || fail "t10: the base appset render failed: $(head -1 "$WORK/appset.err")"
      if ! out=$(python3 - "$WORK/appset.yaml" <<'PY'
import json, sys, yaml
d = yaml.safe_load(open(sys.argv[1]))
els = d["spec"]["generators"][0]["matrix"]["generators"][1]["list"]["elements"]
by = {e["appName"]: e for e in els}
errs = []
e = by.get("warpgate-ns")
if not e:
    errs.append("APPSET-ABSENT: no appName warpgate-ns element — the gpu-warpgate-ns Application cannot exist")
else:
    if e.get("namespace") != "default":
        errs.append(f"element namespace {e.get('namespace')!r}")
    vals = e.get("values")
    if isinstance(vals, str):
        vals = json.loads(vals)
    # The appset merges the seat block UNWRAPPED (appset-charts.yaml:
    # `values: merge $extraValues (index $.Values $appName)`), so the
    # element's values carry the seat block's keys at the top level.
    # C24 task A: the roster arrives inside the scaffold role block.
    ns = ((vals or {}).get("scaffold") or {}).get("namespaces")
    if not isinstance(ns, list) or len(ns) != 4:
        errs.append(f"VALUES-SLICE: the element's values carry no four-namespace list ({ns!r})")
print(";".join(errs) if errs else "appset-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t10 (C06 AC6): $out: $out"; fi
      ok "t10[C06 AC6]: the warpgate-ns trio is wired and the base appset renders the gpu-warpgate-ns element"
    fi
  fi
  ok "t10[C06 AC6]: warpgate-ns seat trio + sentinel sweep green"
fi

# ---------------------------------------------------------------------------
# t11: ntfy seat wiring (C07 AC7) + the generic-config route (C23 AC2/AC3)
# ---------------------------------------------------------------------------
if want t11; then
  if ! out=$(python3 - "$GPU_VALS" "$GPU_CV" <<'PY'
import sys, yaml
gv, cv = sys.argv[1], sys.argv[2]
d = yaml.safe_load(open(gv)) or {}
cvv = yaml.safe_load(open(cv)) or {}
errs = []
e = (d.get("charts") or {}).get("ntfy")
if not e:
    errs.append("CHARTS-ENTRY: no charts.ntfy entry")
elif e.get("namespace") != "ntfy":
    errs.append(f"namespace {e.get('namespace')!r}, want ntfy")
if not isinstance(d.get("ntfy"), dict):
    errs.append("SIBLING-BLOCK: no sibling ntfy: values block")
# AC7: no custom-values UUID leg for ntfy — the documented no-secret exception.
for home, blk in (("bitwardenIds", cvv.get("bitwardenIds") or {}),
                  ("ntfy", (cvv.get("ntfy") or {}).get("bitwardenIds") or {})):
    for k in blk:
        if "ntfy" in str(k):
            errs.append(f"ORPHAN-LEG: custom-values carries an ntfy secret leg ({home}.{k}) — the seat has none by design")
# C23 task C: the seat's route lives on the service, not in the chart — the
# generic template renders ingress.subdomains entries into namespace default,
# so the entry must exist and name the alias the chart emits (the helm leg
# below grades that equality against the render; the render-name law is
# <serviceName>-<appName> = gpu-ntfy, appName pinned by the charts entry).
sub = (d.get("ingress") or {}).get("subdomains") or {}
se = sub.get("ntfy")
if not isinstance(se, dict):
    errs.append("INGRESS-ENTRY: no ingress.subdomains.ntfy entry — the chart's Ingress was "
                "supposed to move onto the generic route (C23)")
else:
    if se.get("clusterBase") is not True:
        errs.append(f"clusterBase {se.get('clusterBase')!r}, want true (host ntfy.gpu.<domain>)")
    if se.get("serviceName"):
        errs.append(f"PUBLIC-EDGE: entry carries serviceName {se.get('serviceName')!r} — "
                    "owner answer 7 keeps ntfy off the public edge, C27 is the only public alias")
    if se.get("port") != 8080:
        errs.append(f"port {se.get('port')!r}, want 8080")
    if se.get("service") != "gpu-ntfy":
        errs.append(f"service {se.get('service')!r}, want gpu-ntfy (the seat's release name)")
print(";".join(errs) if errs else "ntfy-trio-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t11[C07 AC7; C23 AC2/AC3]: $out: $out"; fi
  ok "t11[C07 AC7; C23 AC2/AC3]: the ntfy seat is wired with namespace ntfy, carries no custom-values secret leg, and ingress.subdomains.ntfy routes through the generic config with no public-edge serviceName"
  if require_helm t11; then
    # The equality leg the values arm cannot carry alone: the entry's `service`
    # string must equal the name the chart's ExternalName alias actually
    # renders at the seat release — a rename on either side splits the route.
    if ! out=$(python3 - <<'PY'
import subprocess, sys, yaml
cmd = ["helm", "template", "gpu-ntfy", "charts/ntfy",
       "--set", "namespace=ntfy", "--set", "domain=spencerslab.com", "--set", "clusterName=gpu"]
p = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
if p.returncode != 0:
    print(f"RENDER-FAIL: {p.stderr.strip().splitlines()[-1] if p.stderr.strip() else 'rc=' + str(p.returncode)}")
    sys.exit(1)
aliases = [d for d in yaml.safe_load_all(p.stdout)
           if d and d.get("kind") == "Service" and (d.get("spec") or {}).get("type") == "ExternalName"]
gv = yaml.safe_load(open("services/gpu/prod/values.yaml")) or {}
want = (((gv.get("ingress") or {}).get("subdomains") or {}).get("ntfy") or {}).get("service")
errs = []
if len(aliases) != 1:
    errs.append(f"ALIAS: charts/ntfy renders {len(aliases)} ExternalName Services at the seat release, want 1")
elif aliases[0]["metadata"].get("name") != want:
    errs.append(f"ALIAS-SPLIT: chart emits {aliases[0]['metadata'].get('name')!r}, "
                f"ingress.subdomains.ntfy names {want!r}")
print(";".join(errs) if errs else "alias-equality-ok")
sys.exit(1 if errs else 0)
PY
    ); then fail "t11[C23 AC3]: $out: $out"; fi
    ok "t11[C23 AC3]: the chart's ExternalName alias name equals the ingress.subdomains.ntfy service string"
  fi
fi

# ---------------------------------------------------------------------------
# t12: warpgate-approvals seat trio (C08 AC3)
# ---------------------------------------------------------------------------
if want t12; then
  if ! out=$(python3 - "$GPU_VALS" "$GPU_CV" <<'PY'
import sys, yaml
gv, cv = sys.argv[1], sys.argv[2]
d = yaml.safe_load(open(gv)) or {}
cvv = yaml.safe_load(open(cv)) or {}
errs = []
e = (d.get("charts") or {}).get("warpgate-approvals")
if not e:
    errs.append("CHARTS-ENTRY: no charts.warpgate-approvals entry")
else:
    if e.get("namespace") != "warpgate-approvals":
        errs.append(f"namespace {e.get('namespace')!r}, want warpgate-approvals")
    # C24 task B: the seat re-keys onto the merged chart, identity kept.
    if str(e.get("chart", "warpgate-approvals")) != "warpgate":
        errs.append(f"chart {e.get('chart')!r}, want warpgate (C24: one warpgate chart)")
blk = d.get("warpgate-approvals")
if not isinstance(blk, dict):
    errs.append("SIBLING-BLOCK: no sibling warpgate-approvals: values block")
else:
    # Owner ruling 2026-12-20: the per-host approval tokens are DROPPED —
    # the hosts: roster is gone from the approvals role. INVERTED arm: the
    # surviving property is its ABSENCE, and the falsifier is re-adding a
    # hosts: list (or a per-host bitwardenIdKey leg) to this seat.
    hosts = (blk.get("approvals") or {}).get("hosts")
    if hosts is not None:
        errs.append(f"HOSTS-REGAINED: the approvals role block carries a hosts: list ({hosts!r}) — the per-host approval tokens were dropped (owner ruling 2026-12-20)")
    cvblk = (cvv.get("warpgate-approvals") or {}).get("bitwardenIds") or {}
    top = cvv.get("bitwardenIds") or {}
    for home_name, home in (("seat", cvblk), ("top", top)):
        for k in home:
            if "host-vm" in str(k):
                errs.append(f"HOST-LEG-REGAINED: {home_name} custom-values carries the dropped host-token leg {k!r}")
# C26 task A: the approvals front door moved onto the generic route — the
# entry must exist under the HOST-label key (clusterBase renders
# <name>.<clusterName>.<domain>, so the key is `approvals`, not the
# namespace), name the alias the chart emits, carry the pod's HTTP port,
# and stay off the public edge. Port 8080 is the pod's HTTP port (AC3's
# equality law); chunks/C26.md task A's "port: 8888" wording is the
# bastion's number and is flagged in the chunk's Test notes.
sub = (d.get("ingress") or {}).get("subdomains") or {}
se = sub.get("approvals")
if not isinstance(se, dict):
    errs.append("INGRESS-ENTRY: no ingress.subdomains.approvals entry — the chart's Ingress was "
                "supposed to move onto the generic route (C26)")
else:
    if se.get("clusterBase") is not True:
        errs.append(f"clusterBase {se.get('clusterBase')!r}, want true (host approvals.gpu.<domain>)")
    if se.get("serviceName"):
        errs.append(f"PUBLIC-EDGE: entry carries serviceName {se.get('serviceName')!r} — "
                    "owner answer 7 keeps approvals off the public edge, C27 is the only public alias")
    if se.get("port") != 8080:
        errs.append(f"port {se.get('port')!r}, want 8080 (the pod Service's HTTP port, AC3)")
    if se.get("service") != "gpu-warpgate-approvals":
        errs.append(f"service {se.get('service')!r}, want gpu-warpgate-approvals (the seat's release name)")
print(";".join(errs) if errs else "approvals-trio-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t12[C08 AC3; C26 AC2/AC3]: $out: $out"; fi
  out=$(python3 "$WORK/sweep.py" "$GPU_VALS" "$GPU_CV" "$SEAT_KEYS") \
    || fail "t12[C08 AC3]: $out"
  ok "t12[C08 AC3; C26 AC2/AC3]: the approvals seat trio is wired, the hosts roster is gone (owner ruling 2026-12-20), ingress.subdomains.approvals routes through the generic config with no public-edge serviceName, sentinel sweep green"
fi

# ---------------------------------------------------------------------------
# t13: the two warpgate seats (C09 AC11)
# ---------------------------------------------------------------------------
if want t13; then
  if ! out=$(python3 - "$GPU_VALS" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1])) or {}
errs = []
for name, ns in (("warpgate-admin", "warpgate-admin"), ("warpgate-dev", "warpgate-dev")):
    e = (d.get("charts") or {}).get(name)
    if not e:
        errs.append(f"CHARTS-ENTRY: no charts.{name} entry")
        continue
    if str(e.get("chart", name)) != "warpgate":
        errs.append(f"{name}: chart {e.get('chart')!r} != warpgate (one wrapper, two seats)")
    if e.get("namespace") != ns:
        errs.append(f"{name}: namespace {e.get('namespace')!r}, want {ns}")
    if str(e.get("ServerSideApply")) != "true":
        errs.append(f"{name}: ServerSideApply {e.get('ServerSideApply')!r}, want \"true\"")
    if not isinstance(d.get(name), dict):
        errs.append(f"SIBLING-BLOCK: no sibling {name}: values block")
    # C26 task B: the bastion front door moved onto the generic route —
    # clusterBase reproduces <namespace>.<clusterName>.<domain> word for
    # word (the host does not move), the service string names the alias the
    # chart emits, the port is the pod HTTP port, and no serviceName (these
    # stay LAN/mesh hosts; C27's ssh is the only public name).
    sub = (d.get("ingress") or {}).get("subdomains") or {}
    se = sub.get(name)
    if not isinstance(se, dict):
        errs.append(f"INGRESS-ENTRY: no ingress.subdomains.{name} entry — the bastion's chart Ingress "
                    "was supposed to move onto the generic route (C26)")
    else:
        if se.get("clusterBase") is not True:
            errs.append(f"{name}: clusterBase {se.get('clusterBase')!r}, want true (host {name}.gpu.<domain>)")
        if se.get("serviceName"):
            errs.append(f"{name}: PUBLIC-EDGE — entry carries serviceName {se.get('serviceName')!r}; "
                        "publication is C27's single act")
        if se.get("port") != 8888:
            errs.append(f"{name}: port {se.get('port')!r}, want 8888 (the pod Service's HTTP port)")
        if se.get("service") != f"gpu-{name}":
            errs.append(f"{name}: service {se.get('service')!r}, want gpu-{name} (the seat's release name)")
print(";".join(errs) if errs else "warpgate-trio-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t13[C09 AC11; C26 AC2/AC3]: $out: $out"; fi
  out=$(python3 "$WORK/sweep.py" "$GPU_VALS" "$GPU_CV" "$SEAT_KEYS") \
    || fail "t13[C09 AC11]: $out"
  ok "t13[C09 AC11; C26 AC2/AC3]: both warpgate seats are wired (chart warpgate, per-instance namespaces, SSA true), both ingress.subdomains entries route through the generic config with no public-edge serviceName, sentinel 1:1"
fi

# ---------------------------------------------------------------------------
# t14: values hygiene over the warpgate seats (C09)
# ---------------------------------------------------------------------------
if want t14; then
  if ! out=$(python3 - "$GPU_VALS" "charts/warpgate/values.yaml" <<'PY'
import os, re, sys, yaml
errs = []
d = yaml.safe_load(open(sys.argv[1])) or {}
blocks = {k: d.get(k) for k in ("warpgate-admin", "warpgate-dev")}
chart_path = sys.argv[2]
if os.path.exists(chart_path):
    blocks["charts/warpgate"] = yaml.safe_load(open(chart_path)) or {}
else:
    errs.append("CHART-MISSING: charts/warpgate/values.yaml absent (designed red until C09)")
ALLOWED_IP = "10.0.22.205"
ALLOWED_INPUTS = {"I-1", "I-5", "I-6", "I-13"}
IP_RE = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")


def per_target_ips(doc):
    """Coord ruling 2026-12-20: the rule's intent is 'no hardcoded IPs except
    the node address'; Warpgate gitops targets LEGITIMATELY carry per-target
    LAN IPs, so the IPs appearing in this block's gitops.targets (host values
    and their descriptions) are an allowed exception class. An IP hardcoded
    anywhere OUTSIDE the targets block still reddens."""
    out = set()
    gitops = (doc or {}).get("gitops") or {}
    for t in gitops.get("targets") or []:
        if isinstance(t, dict):
            for v in t.values():
                if isinstance(v, str):
                    out.update(IP_RE.findall(v))
    return out


for src, doc in blocks.items():
    s = yaml.safe_dump(doc) if isinstance(doc, dict) else str(doc)
    if ":latest" in s or ":main" in s:
        errs.append(f"TAG-{src}: a latest/main image tag appears in the instance values")
    allowed = {ALLOWED_IP} | per_target_ips(doc)
    for ip in set(IP_RE.findall(s)):
        if ip not in allowed:
            errs.append(f"IP-{src}: literal address {ip} — only the C02 contract address and per-target gitops-target IPs are allowed")
    for ph in re.findall(r"<PLACEHOLDER:\s*([^>]+)>", s):
        pid = ph.strip().split()[0]
        if pid not in ALLOWED_INPUTS and not ph.strip().startswith("warpgate client public key"):
            errs.append(f"PLACEHOLDER-{src}: <PLACEHOLDER: {ph}> names no known input id")
print(";".join(errs) if errs else "hygiene-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t14[C09]: $out: $out"; fi
  ok "t14[C09]: no latest/main tag, one literal IP (10.0.22.205), placeholders carry input ids"
fi

# ---------------------------------------------------------------------------
# t15: seed wiring (C10)
# ---------------------------------------------------------------------------
if want t15; then
  CH="charts/warpgate"
  [ -f "$CH/Chart.yaml" ] || fail "t15[C10]: $CH/Chart.yaml missing (designed red until C09/C10)"
  if ! out=$(python3 - "$CH/values.yaml" <<'PY'
import sys, yaml
vals = yaml.safe_load(open(sys.argv[1])) or {}
errs = []
seed = vals.get("seed")
if not isinstance(seed, dict) or "enabled" not in seed:
    errs.append("SEED-GATE: charts/warpgate values carry no seed.enabled key")
tpl = "charts/warpgate/templates/configmap-seed-script.yaml"
try:
    t = open(tpl).read()
except FileNotFoundError:
    errs.append("SEED-SCRIPT: templates/configmap-seed-script.yaml absent")
    t = ""
if t:
    for needle in ("/@warpgate/admin/api/gitops/sync", "/@warpgate/admin/api/ssh/known-hosts",
                   "x-warpgate-token"):
        if needle not in t:
            errs.append(f"ENDPOINT: the seed script lacks '{needle}'")
print(";".join(errs) if errs else "seed-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t15[C10]: $out: $out"; fi
  ok "t15[C10]: the seed gate and the three admin endpoints are in place"
fi

# ---------------------------------------------------------------------------
# t16: the two MCPServers + the Keycloak OIDC config (C11 AC1-AC3, re-pinned
# by C17: the answer-9 warpgate-sa/mcp-ssh-* shape is SUPERSEDED — the
# values layer grades the current warpgate-keycloak contract; t26 grades the
# rendered CRDs, this leg grades the seat values, no duplication)
# ---------------------------------------------------------------------------
if want t16; then
  if ! out=$(python3 - "$GPU_VALS" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1])) or {}
ht = d.get("hivetools") or {}
mcp = ht.get("mcp") or {}
errs = []
WANT = {
    "ssh-dev": {"port": "2223", "aud": "ssh-dev", "user": "mcp-dev", "host": "warpgate-dev"},
    "ssh-admin": {"port": "2222", "aud": "ssh-admin", "user": "mcp-admin", "host": "warpgate-admin"},
}
for name, w in WANT.items():
    e = mcp.get(name)
    if not isinstance(e, dict):
        errs.append(f"MCP-ENTRY: hivetools.mcp.{name} absent")
        continue
    if not e.get("enabled"):
        errs.append(f"{name}: enabled is not true")
    if "curatedforest/warpgate-ssh-mcp" not in str(e.get("image", "")):
        errs.append(f"{name}: image {e.get('image')!r} is not the C04 image")
    if e.get("transport") != "streamable-http":
        errs.append(f"{name}: transport {e.get('transport')!r}")
    if str(e.get("mcpPort")) != "8080":
        errs.append(f"{name}: mcpPort {e.get('mcpPort')!r}")
    if not e.get("noIngress"):
        errs.append(f"{name}: noIngress is not true")
    env = {x.get("name"): str(x.get("value", "")) for x in (e.get("env") or []) if isinstance(x, dict)}
    if env.get("WARPGATE_PORT") != w["port"]:
        errs.append(f"{name}: WARPGATE_PORT {env.get('WARPGATE_PORT')!r}, want {w['port']}")
    if w["host"] not in env.get("WARPGATE_HOST", ""):
        errs.append(f"{name}: WARPGATE_HOST {env.get('WARPGATE_HOST')!r} does not name {w['host']}")
    if env.get("WARPGATE_USER") != w["user"]:
        errs.append(f"{name}: WARPGATE_USER {env.get('WARPGATE_USER')!r}, want {w['user']}")
    oidc = e.get("oidc") or {}
    if oidc.get("configRef") != "warpgate-keycloak":
        errs.append(f"{name}: oidc.configRef {oidc.get('configRef')!r}, want warpgate-keycloak (C17 retired warpgate-sa)")
    if not oidc.get("audience"):
        errs.append(f"{name}: oidc audience is empty (unique-per-server law)")
    elif oidc.get("audience") != w["aud"]:
        errs.append(f"{name}: audience {oidc.get('audience')!r}, want {w['aud']}")
cfg = (ht.get("mcpOidcConfigs") or {}).get("warpgate-keycloak")
if not isinstance(cfg, dict):
    errs.append("OIDC-CONFIG: hivetools.mcpOidcConfigs.warpgate-keycloak absent")
else:
    if cfg.get("type") != "inline":
        errs.append(f"OIDC-TYPE: {cfg.get('type')!r}, want inline (the SA-token config is retired)")
    inline = cfg.get("inline") or {}
    if inline.get("issuer") != "https://login.spencerslab.com/realms/SpencersLab":
        errs.append(f"OIDC-ISSUER: {inline.get('issuer')!r}")
    if inline.get("jwksAllowPrivateIP") is not True:
        errs.append(f"JWKS-PRIVATE-IP: {inline.get('jwksAllowPrivateIP')!r}, want true (issuer is 10.0.77.59)")
# The retired config must not come back alongside.
if "warpgate-sa" in (ht.get("mcpOidcConfigs") or {}):
    errs.append("OIDC-RETIRED: mcpOidcConfigs.warpgate-sa is back — C17 retired it")
auds = [((mcp.get(n) or {}).get("oidc") or {}).get("audience") for n in WANT]
if len(set(auds)) != len(auds):
    errs.append(f"AUDIENCE-DUPLICATE: {auds}")
print(";".join(errs) if errs else "mcp-servers-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t16[C11 AC1-AC3 / C17]: $out: $out"; fi
  if require_helm t16; then
    if ! ls charts/hivetools/charts/toolhive-operator-*.tgz >/dev/null 2>&1; then
      skip "t16 default-inert leg: hivetools subcharts missing (run: helm dependency update charts/hivetools) — the values leg above already ran"
    else
      helm template hivetools charts/hivetools >"$WORK/hivetools-default.yaml" 2>"$WORK/hivetools-default.err" \
        || fail "t16: helm template hivetools (defaults) failed: $(head -1 "$WORK/hivetools-default.err")"
      if grep -q "mcp-ssh-dev\|mcp-ssh-admin\|warpgate-sa\|warpgate-keycloak\|openchamber-mcp" "$WORK/hivetools-default.yaml"; then
        fail "t16[C11 AC1,AC3 / C17]: the defaults render names the warpgate servers/configs — they must be default-inert"
      fi
      ok "t16[C11 AC1-AC3]: the two servers and their OIDC config are default-inert (values legs graded above)"
    fi
  fi
  ok "t16[C11 AC1-AC3 / C17]: ssh-dev/ssh-admin entries + the warpgate-keycloak OIDC config wired (audiences ssh-dev/ssh-admin, issuer + jwksAllowPrivateIP)"
fi

# ---------------------------------------------------------------------------
# t17: MCP isolation (C11 AC4-AC6, re-pinned by C17: the openchamber-mcp SA
# is RETIRED — the leg grades the no-RBAC-on-the-agent-path INTENT without
# the deleted file: no openchamber-mcp SA object exists, no template
# references it, and the MCP servers carry no SA-token audience)
# ---------------------------------------------------------------------------
if want t17; then
  T="$GPU_TPL"
  CT="charts/warpgate/templates"
  # C25 task A: the eight templates' home is the merged chart — the existence
  # loop grades the chart path (designed red until the move lands).
  for f in netpol-mcp-ssh-dev.yaml netpol-mcp-ssh-admin.yaml \
           secret-warpgate-mcp-dev.yaml secret-warpgate-mcp-admin.yaml; do
    [ -f "$CT/$f" ] || fail "t17[C11 AC4-AC6 / C25]: $CT/$f missing (designed red until C25)"
  done
  # C17 retired the dedicated SA: its template must stay deleted, and no
  # template may reference the name again (a regression to the retired
  # shape reddens here). The retired file lived in the SERVICE directory —
  # that is where a regression lands.
  if [ -f "$T/serviceaccount-openchamber-mcp.yaml" ]; then
    fail "t17[C17]: $T/serviceaccount-openchamber-mcp.yaml is back — C17 retired the dedicated SA (addendum supersedes answer 9)"
  fi
  if ! out=$(python3 - "$T" <<'PY'
import sys, yaml
from pathlib import Path
T = Path(sys.argv[1])
errs = []
def load(p):
    return yaml.safe_load(p.read_text())
# The retired SA name must not appear in ANY service template (re-created
# object, a stray reference, or an RBAC binding — all regressions to the
# old shape). The no-RBAC-on-the-agent-path intent, current form: the agent
# path holds NO RBAC at all (the retired shape was an SA + bindings; the
# Keycloak shape needs neither), so any RBAC object in these templates
# reddens. C25: the sweep stays on the service directory — the moved
# templates' home is the chart, and a service-directory RBAC object would
# be a regression to the pre-move shape.
RBAC_KINDS = ("Role", "ClusterRole", "RoleBinding", "ClusterRoleBinding")
for p in T.glob("*.yaml"):
    text = p.read_text()
    if "openchamber-mcp" in text:
        errs.append(f"RETIRED-SA: {p.name} references openchamber-mcp — C17 retired it")
        continue
    try:
        doc = load(p)
    except Exception:
        # Multi-doc Helm templates do not parse raw; the text scan above is
        # the regression arm for them, and an RBAC blob would carry the
        # retired name or a serviceAccount subject — grade those here.
        if any(k in text for k in RBAC_KINDS) and "serviceAccount" in text:
            errs.append(f"RBAC-ON-AGENT-PATH: {p.name} binds a ServiceAccount — the agent path holds no RBAC")
        continue
    if doc.get("kind") in RBAC_KINDS:
        errs.append(f"RBAC-ON-AGENT-PATH: {p.name} is a {doc['kind']} — the agent path holds no RBAC (C11 AC6 intent, C17 form)")
print(";".join(errs) if errs else "isolation-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t17[C11 AC4-AC6 / C17]: $out: $out"; fi
  # The netpol pair legs re-anchor to the RENDERED seat (C25 task D): the
  # moved templates carry the role gate and the templated namespace, so raw
  # template parsing is not a viable home — the rendered object is the
  # contract, graded field for field below.
  if require_helm t17; then
    if ! ls charts/warpgate/charts/*.tgz >/dev/null 2>&1; then
      skip "t17 netpol render leg: warpgate subcharts missing (run: helm dependency update charts/warpgate) — the text arms above already ran"
    elif ! out=$(python3 - "$GPU_VALS" "$GPU_CV" <<'PY'
import subprocess, sys, tempfile, yaml
from pathlib import Path

gpu_path, cv_path = sys.argv[1], sys.argv[2]
gv = yaml.safe_load(open(gpu_path)) or {}
cvv = yaml.safe_load(open(cv_path)) or {}

def deep_merge(base, over):
    out = dict(base)
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k] = deep_merge(out[k], v)
        else:
            out[k] = v
    return out

errs = []
for name, port, peer in (("dev", "2223", "warpgate-admin"),
                         ("admin", "2222", "warpgate-dev")):
    seat = f"warpgate-token-proxy-{name}"
    extra = {"shared-storage": gv.get("shared-storage")}
    if "subDomain" in gv:
        extra["subDomain"] = gv["subDomain"]
    element = deep_merge(extra, deep_merge(gv.get(seat) or {}, cvv.get(seat) or {}))
    with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as tf:
        tf.write(yaml.safe_dump(element))
        element_path = tf.name
    try:
        proc = subprocess.run(["helm", "template", seat, "charts/warpgate",
                               "-f", element_path,
                               "--set", "domain=spencerslab.com",
                               "--set", "clusterName=gpu",
                               "--set", "serviceName=gpu",
                               "--set", f"appName={seat}",
                               "--set", "namespace=default"],
                              capture_output=True, text=True, timeout=600)
    finally:
        Path(element_path).unlink(missing_ok=True)
    if proc.returncode != 0:
        errs.append(f"RENDER-FAIL {seat}: {proc.stderr.strip().splitlines()[-1] if proc.stderr.strip() else 'rc=' + str(proc.returncode)}")
        continue
    docs = [d for d in yaml.safe_load_all(proc.stdout) if d]
    np = next((d for d in docs if d.get("kind") == "NetworkPolicy"
               and (d.get("metadata") or {}).get("name") == f"mcp-ssh-{name}"), None)
    if np is None:
        errs.append(f"netpol-{name}: the seat render carries no NetworkPolicy mcp-ssh-{name} (the move has not landed)")
        continue
    spec = np.get("spec") or {}
    eg_flat = yaml.safe_dump(spec.get("egress") or [])
    if "53" not in eg_flat:
        errs.append(f"netpol-{name}: no DNS 53 egress leg")
    if peer in eg_flat:
        errs.append(f"netpol-{name}: egress names the peer bastion ({peer})")
    if f"port: {port}" not in eg_flat and f'"{port}"' not in eg_flat:
        errs.append(f"netpol-{name}: no egress leg on own port {port}")
    ing_flat = yaml.safe_dump(spec.get("ingress") or [])
    if "kube-system" in ing_flat:
        errs.append(f"netpol-{name}: a kube-system ingress leg exists (no ingress route to serve)")
print(";".join(errs) if errs else "netpol-pair-ok")
sys.exit(1 if errs else 0)
PY
    ); then fail "t17[C25 netpol re-anchor]: $out"; fi
    ok "t17[C25]: the netpol pair legs grade exact from the rendered proxy seats (DNS 53, own port, no peer bastion, no kube-system)"
  fi
  if ! out=$(python3 - "$GPU_VALS" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1])) or {}
ht = d.get("hivetools") or {}
mcp = ht.get("mcp") or {}
errs = []
# No SA-token audience: both entries resolve to the Keycloak config, whose
# type is inline — never a kubernetesServiceAccount config.
cfgs = ht.get("mcpOidcConfigs") or {}
for name in ("ssh-dev", "ssh-admin"):
    e = mcp.get(name)
    if not isinstance(e, dict):
        errs.append(f"MCP-ENTRY: hivetools.mcp.{name} absent"); continue
    ref = (e.get("oidc") or {}).get("configRef")
    cfg = cfgs.get(ref)
    if not isinstance(cfg, dict):
        errs.append(f"{name}: oidc.configRef {ref!r} resolves to no config"); continue
    if cfg.get("type") == "kubernetesServiceAccount":
        errs.append(f"{name}: oidc resolves to a kubernetesServiceAccount config — the SA-token audience is retired")
    if "openchamber-mcp" in yaml.safe_dump(e):
        errs.append(f"{name}: the entry references openchamber-mcp")
s = yaml.safe_dump(mcp.get("ssh-dev") or {})
if "agent-admin" in s:
    errs.append("CROSS: the dev entry carries an agent-admin string")
if "warpgate-admin" in s:
    errs.append("CROSS: the dev entry references the admin bastion/service/store")
print(";".join(errs) if errs else "dev-clean")
sys.exit(1 if errs else 0)
PY
); then fail "t17[C11 AC5 / C17]: $out: $out"; fi
  ok "t17[C11 AC4-AC6 / C17 / C25]: service-dir clean of the retired SA + no RBAC on the agent path, dev entry clean, no SA-token audience (netpol pair graded above at the rendered seats)"
fi

# ---------------------------------------------------------------------------
# t18: MCP secret wiring + template home rule (C11 AC7)
# ---------------------------------------------------------------------------
if want t18; then
  CT="charts/warpgate/templates"
  # C25 task A: the two key ESes' home is the merged chart (the umbrella
  # home retires with the move) — designed red until the move lands.
  for f in secret-warpgate-mcp-dev.yaml secret-warpgate-mcp-admin.yaml; do
    [ -f "$CT/$f" ] || fail "t18[C11 AC7 / C25]: $CT/$f missing (designed red until C25)"
  done
  if ! out=$(python3 - "$GPU_CV" <<'PY'
import sys, yaml
cvp = sys.argv[1]
errs = []
cvv = yaml.safe_load(open(cvp)) or {}
# C21 (2026-12-19 Password-Manager-only ruling): both key ESes live in
# `default` and read the namespace-local bitwarden-login SecretStore with
# property: password (D-O). The 2026-12-17 one-item-two-readers ruling
# survives in substance: owner ruling 2026-12-20 moved every leg key to
# <legPath>-warpgate-<suffix>, so the bastion seat's and the proxy seat's
# mcp-key legs are now the SAME key <path>-warpgate-mcp-key carrying the
# SAME PM item — the equality is the whole guarantee. C25 (D-U/D-P): the
# leg's home is the seat blocks (the template reads the app element, never
# the umbrella top level); the top-level leg must be gone with the move.
# The produced Secret NAME (warpgate-mcp-<path>-key) did NOT move (C21 AC5).
for path in ("dev", "admin"):
    slug = f"{path}-warpgate-mcp-key"
    key = slug  # one item, two readers: the same key on both seat blocks
    bastion_leg = ((cvv.get(f"warpgate-{path}") or {}).get("bitwardenIds") or {}).get(slug)
    proxy_leg = ((cvv.get(f"warpgate-token-proxy-{path}") or {}).get("bitwardenIds") or {}).get(key)
    top_leg = (cvv.get("bitwardenIds") or {}).get(key)
    if bastion_leg is None:
        errs.append(f"UUID-LEGS: custom-values/gpu warpgate-{path} block lacks the {slug} leg")
    if proxy_leg is None:
        errs.append(f"UUID-LEGS: custom-values/gpu warpgate-token-proxy-{path} block lacks the {key} leg (C25 moves it out of the top level)")
    if top_leg is not None:
        errs.append(f"UUID-LEGS: custom-values/gpu top level still carries the {key} leg — C25 moves it to the proxy seat block (D-P/D-U)")
    for label, v in (("bastion seat", bastion_leg), ("proxy seat", proxy_leg)):
        if v is None:
            continue
        s = str(v)
        if not (s.startswith("<PLACEHOLDER:") or (len(s) == 36 and s.count("-") == 4)):
            errs.append(f"UUID-LEGS: the {label} {key} leg {s!r} is neither a UUID nor a <PLACEHOLDER: …>")
        elif s.startswith("<PLACEHOLDER:") and slug not in s:
            # The slug-inclusion check grades UNFILLED legs only: a filled
            # UUID leg never contains the slug (the 2026-12-20 O-1 hand's
            # shape flaw — the same guard test_c25_move carries). Filled
            # legs are graded by the UUID equality below.
            errs.append(f"UUID-LEGS: the {label} {key} leg {s!r} does not name the shared PM item {slug!r} — the two readers must resolve to one item")
    # One item, two readers, filled legs: the UUID equality IS the
    # guarantee once both legs carry handed UUIDs (custom-values' own
    # comment records it as the whole guarantee).
    bs, ps = str(bastion_leg or ""), str(proxy_leg or "")
    if (bs.startswith("<PLACEHOLDER:") is False and ps.startswith("<PLACEHOLDER:") is False
            and len(bs) == 36 and bs.count("-") == 4
            and len(ps) == 36 and ps.count("-") == 4 and bs != ps):
        errs.append(f"UUID-LEGS: the bastion seat leg {bs!r} and the proxy seat leg {ps!r} are different UUIDs — the pair no longer reads one item")
print(";".join(errs) if errs else "legs-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t18[C11 AC7 / C21 AC6-AC7 / C25]: $out: $out"; fi
  # The ES shape legs re-anchor to the RENDERED seat (C25 task D): the moved
  # template carries the role gate and the templated key/namespace, so raw
  # template parsing is not a viable home — the rendered object is the
  # contract.
  if require_helm t18; then
    if ! ls charts/warpgate/charts/*.tgz >/dev/null 2>&1; then
      skip "t18 ES render leg: warpgate subcharts missing (run: helm dependency update charts/warpgate) — the legs arm above already ran"
    elif ! out=$(python3 - "$GPU_VALS" "$GPU_CV" <<'PY'
import subprocess, sys, tempfile, yaml
from pathlib import Path

gpu_path, cv_path = sys.argv[1], sys.argv[2]
gv = yaml.safe_load(open(gpu_path)) or {}
cvv = yaml.safe_load(open(cv_path)) or {}

def deep_merge(base, over):
    out = dict(base)
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k] = deep_merge(out[k], v)
        else:
            out[k] = v
    return out

errs = []
for name in ("dev", "admin"):
    seat = f"warpgate-token-proxy-{name}"
    key = f"warpgate-mcp-{name}-key"
    extra = {"shared-storage": gv.get("shared-storage")}
    if "subDomain" in gv:
        extra["subDomain"] = gv["subDomain"]
    element = deep_merge(extra, deep_merge(gv.get(seat) or {}, cvv.get(seat) or {}))
    with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as tf:
        tf.write(yaml.safe_dump(element))
        element_path = tf.name
    try:
        proc = subprocess.run(["helm", "template", seat, "charts/warpgate",
                               "-f", element_path,
                               "--set", "domain=spencerslab.com",
                               "--set", "clusterName=gpu",
                               "--set", "serviceName=gpu",
                               "--set", f"appName={seat}",
                               "--set", "namespace=default"],
                              capture_output=True, text=True, timeout=600)
    finally:
        Path(element_path).unlink(missing_ok=True)
    if proc.returncode != 0:
        errs.append(f"RENDER-FAIL {seat}: {proc.stderr.strip().splitlines()[-1] if proc.stderr.strip() else 'rc=' + str(proc.returncode)}")
        continue
    docs = [d for d in yaml.safe_load_all(proc.stdout) if d]
    doc = next((d for d in docs if d.get("kind") == "ExternalSecret"
                and (d.get("metadata") or {}).get("name") == key), None)
    if doc is None:
        errs.append(f"{key}: the seat render carries no ExternalSecret {key} (the move has not landed)")
        continue
    spec = doc.get("spec") or {}
    sr = spec.get("secretStoreRef") or {}  # the served CRD field name
    if sr.get("kind") != "SecretStore" or sr.get("name") != "bitwarden-login":
        errs.append(f"{key}: secretStoreRef {sr!r}, want bitwarden-login/SecretStore (C21 AC6)")
    target = spec.get("target") or {}
    if target.get("deletionPolicy") != "Delete":
        errs.append(f"{key}: target.deletionPolicy {target.get('deletionPolicy')!r}, want Delete")
    if spec.get("dataFrom"):
        errs.append(f"{key}: dataFrom present — one read per leg, no bulk find")
    for d in spec.get("data") or []:
        rr = d.get("remoteRef") or {}
        if rr.get("property") != "password":
            errs.append(f"{key}: leg {d.get('secretKey')!r} carries property {rr.get('property')!r}, want password (D-O)")
print(";".join(errs) if errs else "es-shape-ok")
sys.exit(1 if errs else 0)
PY
    ); then fail "t18[C25 ES re-anchor]: $out"; fi
    ok "t18[C25]: both ES shape legs grade exact from the rendered proxy seats (bitwarden-login/SecretStore + property password, target.deletionPolicy Delete, no dataFrom)"
  fi
  if ls charts/hivetools/templates/ 2>/dev/null | grep -qi warpgate; then
    fail "t18[C11]: charts/hivetools/templates carries a warpgate file — the default outcome is zero platform change"
  fi
  ok "t18[C11 AC7; C21 AC6/AC7; C25]: both ES templates at the chart home, the two-reader pair names one PM item in the bastion AND proxy seat legs, the top-level leg is gone, platform chart untouched"
fi

# ---------------------------------------------------------------------------
# t19: docs surfaces (C12 AC1-AC4, AC6)
# ---------------------------------------------------------------------------
if want t19; then
  RB="$NOTES/warpgate-runbook.md"
  [ -f "$RB" ] || fail "t19[C12 AC1-AC4]: $RB missing (designed red until C12)"
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"; fi
  if [ -z "$RS" ]; then
    skip "t19 rulesync leg: rulesync not resolvable here — generate --check skipped with warning"
  else
    timeout 300 $RS generate --check >"$WORK/rscheck.log" 2>&1 \
      || { tail -n 15 "$WORK/rscheck.log" >&2; fail "t19[C12 AC1]: rulesync generate --check not clean"; }
    ok "t19[C12 AC1]: rulesync generate --check clean"
  fi
  grep -q "scripts/warpgate-target/" AGENTS.md \
    || fail "t19[C12 AC1]: AGENTS.md does not name scripts/warpgate-target/ — the scripts/ bullet is not widened"
  for q in $(seq 1 13); do
    grep -qE "Q$q([^0-9]|$)" "$RB" || fail "t19[C12 AC6]: the answer table lacks Q$q"
  done
  for o in 1 2 3 4 5 6 7 8 9; do
    grep -qE "O-$o([^0-9]|$)" "$RB" || fail "t19[C12 AC3]: the runbook lacks the O-$o leg"
  done
  rows=$(grep -cE "^\|.*T-([1-9]|1[0-8])\b" "$RB" || true)
  [ "$rows" -ge 18 ] || fail "t19[C12 AC4]: the evidence table carries $rows T-row markers, want 18"
  { grep -qE "T-16[^|]*\|[^|]*not applicable" "$RB" || grep -qi "T-16.*not applicable" "$RB"; } \
    || fail "t19[C12 AC4]: T-16 is not marked not applicable"
  grep -q "answer 10\|owner answer 10\|no backups" "$RB" \
    || fail "t19[C12 AC4]: T-16's not-applicable row does not name answer 10"
  grep -qE "T-10.*10\.0\.22\.205|T-10.*any source" "$RB" \
    || fail "t19[C12 AC4]: T-10's text does not match the shared-address reality"
  # AC2: the count the runbook documents equals the reviewer's repo grep.
  repo_count=$(grep -rF "<PLACEHOLDER:" charts/ services/ custom-values/ containers/ scripts/ 2>/dev/null | wc -l)
  doc_count=$(grep -oE "[0-9]+ placeholders|placeholders: [0-9]+|[0-9]+ <PLACEHOLDER" "$RB" | grep -oE "[0-9]+" | head -1 || true)
  [ -n "$doc_count" ] || fail "t19[C12 AC2]: the runbook states no placeholder count to compare against"
  [ "$repo_count" = "$doc_count" ] \
    || fail "t19[C12 AC2]: placeholder count mismatch — repo grep $repo_count vs runbook $doc_count"
  # C21 AC8: the re-count after the five BSM identifier legs leave
  # custom-values/gpu (29 -> 24 there). Task F publishes the grep's number,
  # never the arithmetic one. Re-counted four times on 2026-12-20: the leg
  # O-1 hand filled 18 placeholder legs (62 -> 44), the approvals-netpol drop
  # deleted the seat's I-5/I-8 pairs plus three comment references (44 -> 39),
  # the host-token removal dropped the two host-vm legs (39 -> 36), then the
  # O-10 hand filled the two token-proxy client legs plus one services comment
  # mention (36 -> 33); the runbook publishes 33.
  [ "$doc_count" = "33" ] \
    || fail "t19[C21 AC8]: the runbook publishes $doc_count placeholders — the published count is 33 (the 2026-12-20 O-10 re-count)"
  ok "t19[C12 AC1-AC4,AC6; C21 AC8]: runbook tables complete (13 answers, 9 legs, 18 rows), placeholder counts equal at the published 33"
fi

# ---------------------------------------------------------------------------
# t20: secret sweep + snippet home (C12 AC5, AC7)
# ---------------------------------------------------------------------------
if want t20; then
  [ -f "$NOTES/warpgate-runbook.md" ] \
    || fail "t20[C12 AC5,AC7]: $NOTES/warpgate-runbook.md missing (designed red until C12)"
  pk=$(grep -rEl "BEGIN [A-Z ]*PRIVATE KEY" charts/ services/ containers/ scripts/ custom-values/ 2>/dev/null || true)
  [ -z "$pk" ] || fail "t20[C12 AC7]: a private-key block lives in the tree: $pk"
  # Base allowlist: custom-values legitimately carries placeholder sentinels
  # pending owner mints (captured 2026-12-16) — the sweep grades NEW hits.
  ov=$(grep -rn "OVERRIDE_" custom-values/ 2>/dev/null \
       | grep -vF "off, so all three keys land as OVERRIDE_VIA_CUSTOM_VALUES placeholder" \
       | grep -vF "home-assistant-pg: OVERRIDE_VIA_CUSTOM_VALUES" \
       | grep -vF "mcp-pg-grow-assistant: OVERRIDE_VIA_CUSTOM_VALUES" \
       | grep -vF "mcp-pg-grow-assistant-sensors: OVERRIDE_VIA_CUSTOM_VALUES" \
       | grep -vF "#supabase-sso: OVERRIDE_NEEDED" \
       | grep -vF "#archon-sso: OVERRIDE_NEEDED" \
       | grep -vF "# USER ACTION: create the item in Bitwarden, then replace OVERRIDE_NEEDED" \
       | grep -vF "pinchflat-ngx: OVERRIDE_NEEDED" || true)
  [ -z "$ov" ] || fail "t20[C12 AC7]: custom-values carries an OVERRIDE_ sentinel beyond the captured base placeholders: $ov"
  tok=$(grep -rEn "AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|xox[baprs]-|sk-[A-Za-z0-9]{20,}" charts/ services/ containers/ scripts/ custom-values/ 2>/dev/null || true)
  [ -z "$tok" ] || fail "t20[C12 AC7]: a token-shaped literal lives in the tree: $tok"
  # The single-home law grades the CLIENT snippet. The token proxy's own
  # dial target — the gpu seat blocks' and the container README's
  # UPSTREAM_URL lines, which C16 mandates — is the proxy's upstream
  # config, not a client snippet (test-to-test collision: this leg vs
  # C16's chunk). Excluded by UPSTREAM_URL context; any hit without it
  # still reddens.
  snip=$(grep -rnE "mcp-mcp-ssh-(dev|admin)-proxy" . 2>/dev/null \
       | grep -v "^./$SUITE_DIR/" | grep -v "^./.git/" | grep -vF "$TICKET/" \
       | grep -vF "UPSTREAM_URL" || true)
  bad=$(printf '%s\n' "$snip" | grep -vF "$NOTES/warpgate-runbook.md" | grep -v "^$" || true)
  [ -z "$bad" ] || fail "t20[C12 AC5]: the in-cluster proxy URL appears outside the runbook: $bad"
  # The positive leg names the CURRENT client-snippet home: C17's AC6
  # moved the snippet to the token-proxy URLs, so the C12-era direct
  # ToolHive-proxy URL no longer appears in the runbook by design (the
  # proxy's own upstream dial target carries it, in UPSTREAM_URL context —
  # excluded above).
  grep -qF "warpgate-token-proxy-dev.default.svc.cluster.local:8611/mcp" "$NOTES/warpgate-runbook.md" \
    || fail "t20[C12 AC5]: the runbook does not name the in-cluster proxy Service URL"
  ok "t20[C12 AC5,AC7]: no key blocks, no new sentinels in custom-values, no token literals, the snippet lives only in the runbook"
fi

# ---------------------------------------------------------------------------
# t21: the Keycloak object script (C13 AC1-AC5 — addendum Phase 1)
# ---------------------------------------------------------------------------
if want t21; then
  K="scripts/warpgate-keycloak"
  S="$K/create-mcp-clients.sh"
  [ -f "$S" ] || fail "t21[C13 AC1]: $S missing — C13 has not landed (designed red)"
  [ -f "$K/README.md" ] || fail "t21[C13]: $K/README.md missing (how to run, V-1, rollback, Bitwarden handoff)"
  bash -n "$S" || fail "t21[C13 AC1]: bash -n failed on $S"
  # AC4: the object set is exactly the addendum's — every name appears and
  # the OLD base-run audience names appear nowhere in the new directory.
  for n in mcp-dev mcp-admin aud-ssh-dev aud-ssh-admin openchamber-dev openchamber-admin; do
    grep -qF "$n" "$S" || fail "t21[C13 AC4]: the script never names '$n' — the Phase 1 object set is incomplete"
  done
  old=$(grep -rEn "mcp-ssh-(dev|admin)" "$K" 2>/dev/null || true)
  [ -z "$old" ] || fail "t21[C13 AC4]: the old base-run audience spelling survives in $K: $old"
  # AC3: every create is guarded by a get (create-or-update), so the count
  # of get probes is never below the count of create calls.
  creates=$(grep -cE "kcadm[^|]*create" "$S" || true)
  gets=$(grep -cE "kcadm[^|]*get" "$S" || true)
  [ "${creates:-0}" -gt 0 ] || fail "t21[C13 AC3]: the script contains no kcadm create call"
  [ "$gets" -ge "$creates" ] || fail "t21[C13 AC3]: $gets get-probes guard $creates creates — a create without a get duplicates or 409s on re-run"
  # AC2: secret hygiene — credentials reach the script only through
  # stdin/read -rs, never argv, never echoed.
  grep -qE "read -rs" "$S" || fail "t21[C13 AC2]: no 'read -rs' — the admin credential must not arrive via argv or a repo file"
  argv=$(grep -nE -- "--(password|secret|token)[= ]" "$S" | grep -v "read -rs" || true)
  [ -z "$argv" ] || fail "t21[C13 AC2]: a credential flag/argv shape appears: $argv"
  echoed=$(grep -nE "echo[^|]*(SECRET|TOKEN|PASSWORD)" "$S" || true)
  [ -z "$echoed" ] || fail "t21[C13 AC2]: an echo of a secret/token shape appears: $echoed"
  # AC5: --verify prints only the V-1 claim facts (iss, aud, roles,
  # lifetime) and no token.
  grep -q -- "--verify" "$S" || fail "t21[C13 AC5]: the script has no --verify subcommand"
  for f in iss aud roles; do
    grep -qF "$f" "$S" || fail "t21[C13 AC5]: --verify does not report the '$f' claim"
  done
  grep -qE "exp|lifetime|TOKEN_LIFESPAN" "$S" || fail "t21[C13 AC5]: --verify does not report the token lifetime"
  ok "t21[C13 AC1-AC5]: keycloak script passes bash -n, carries the six-object set (no old audience spelling), create-or-update guards, stdin-only secrets and the --verify field list"
fi

# ---------------------------------------------------------------------------
# t22: the Keycloak runbook legs (C13 AC6)
# ---------------------------------------------------------------------------
if want t22; then
  RB="$NOTES/warpgate-runbook.md"
  [ -f "$RB" ] || fail "t22[C13 AC6]: $RB missing (designed red until C12)"
  grep -qE "O-10([^0-9]|$)" "$RB" || fail "t22[C13 AC6]: the runbook lacks leg O-10 (Keycloak MCP clients)"
  grep -qF "openchamber-dev" "$RB" || fail "t22[C13 AC6]: the O-1 roster lacks the openchamber-dev login item row"
  grep -qF "openchamber-admin" "$RB" || fail "t22[C13 AC6]: the O-1 roster lacks the openchamber-admin login item row"
  # C13 plants no placeholder: the count must not move (t19's dynamic
  # equality grades the re-stated number against the repo grep).
  ph=$(grep -rc "<PLACEHOLDER:" scripts/warpgate-keycloak/ 2>/dev/null | grep -v ":0$" || true)
  [ -z "$ph" ] || fail "t22[C13]: scripts/warpgate-keycloak/ plants a <PLACEHOLDER:> — this chunk adds none"
  ok "t22[C13 AC6]: leg O-10 exists, the two Bitwarden login rows are in the roster, and C13 plants no placeholder"
fi

# ---------------------------------------------------------------------------
# t23: the pin note's addendum rows + the openbao project placeholder (C14)
# ---------------------------------------------------------------------------
if want t23; then
  PIN="$NOTES/warpgate-version-pins.md"
  [ -f "$PIN" ] || fail "t23[C14]: $PIN missing (designed red until C01)"
  for needle in "0.30.9" "2.7.4" "GHSA-xjrm-7q3h-qvj3" "26.6" "26.8.3" "OpenCode" "v0.80.0"; do
    grep -qiF "$needle" "$PIN" \
      || fail "t23[C14]: the pin note lacks '$needle' — the addendum's Phase 0 rows are not recorded"
  done
  # C21 task A deletes the openbao project placeholder leg with the BSM
  # block — the C14-era arm that graded it is retired here, and the pin-note
  # rows above stay (C21 task F keeps them).
  ok "t23[C14]: the pin note carries the addendum rows (OpenBao pair + GHSA, Keycloak floor, OpenCode, ToolHive)"
fi

# ---------------------------------------------------------------------------
# t24: the OpenBao SSH CA setup script (C15 AC1-AC8)
# ---------------------------------------------------------------------------
if want t24; then
  O="scripts/openbao"
  S="$O/openbao-ssh-setup.sh"
  [ -f "$S" ] || fail "t24[C15 AC1]: $S missing — C15 has not landed (designed red)"
  [ -f "$O/README.md" ] || fail "t24[C15]: $O/README.md missing (Phase 3 sequence, V-4/5/6/11/12, snapshot restore)"
  bash -n "$S" || fail "t24[C15 AC1]: bash -n failed on $S"
  # AC1: no shell inside the pod (no exec -it, no sh -c, no in-pod pipes).
  podshell=$(grep -nE "exec -it|sh -c" "$S" || true)
  [ -z "$podshell" ] || fail "t24[C15 AC1]: an in-pod shell shape appears: $podshell"
  # AC2: the role field set, and the forbidden-extension sweep (hard rule 4).
  for f in "allow_user_key_ids" "ttl=5m" "max_ttl=5m" "not_before_duration=30s" "key_type=ca"; do
    grep -qF "$f" "$S" || fail "t24[C15 AC2]: the role bodies lack '$f'"
  done
  grep -qF "allowed_users=agent-dev" "$S" || fail "t24[C15 AC2]: no agent-dev role body"
  grep -qF "allowed_users=agent-admin" "$S" || fail "t24[C15 AC2]: no agent-admin role body"
  ext=$(grep -nE "permit-pty|permit-port-forwarding|permit-X11|permit-agent-|force-command" "$S" || true)
  [ -z "$ext" ] || fail "t24[C15 AC2]: a forbidden extension appears in the script: $ext"
  # AC3: path allow-list — graded against the script's ACTUAL write shape:
  # the MOUNTS table and any literal sys/mounts/ssh-* it carries. The
  # presence-only `secrets enable -path=` grep this replaces could not
  # match the host-side HTTP transport, and check_path admits sys/mounts/
  # wholesale, so a planted third mount stayed green (reviewer's
  # falsifier, C15 CHANGES_REQUESTED).
  if ! out=$(python3 - "$S" <<'PY'
import re, sys
t = open(sys.argv[1]).read()
errs = []
m = re.search(r"MOUNTS = \((.*?)\n\)", t, re.S)
if not m:
    errs.append("MOUNTS-TABLE: no MOUNTS table found")
else:
    rows = re.findall(r'\("([^"]+)", "([^"]+)", "([^"]+)", "([^"]+)"\)', m.group(1))
    want = {("ssh-dev", "agent-dev", "dev-warpgate", "SSH_DEV"),
            ("ssh-admin", "agent-admin", "admin-warpgate", "SSH_ADMIN")}
    got = set(rows)
    if got != want:
        errs.append(f"MOUNTS-SET: {sorted(got)} != {sorted(want)} — a third "
                    "mount, a dropped row, or a renamed pairing")
for lit in set(re.findall(r"sys/mounts/(ssh-[a-z0-9-]+)", t)):
    if lit not in ("ssh-dev", "ssh-admin"):
        errs.append(f"MOUNT-LITERAL: sys/mounts/{lit} appears outside the table")
print(";".join(errs) if errs else "mounts-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t24[C15 AC3]: $out"; fi
  kv=$(grep -nE "enable.*\bkv\b|secret-backends enable" "$S" || true)
  [ -z "$kv" ] || fail "t24[C15 AC3]: the script enables a KV/other engine — OpenBao serves these two mounts and nothing else"
  # AC4: policy text isolation — graded against the POLICY LITERAL lines
  # (the dev's host-side shape), not the selftest case rows the old grep
  # pair matched: planting ssh-admin/sign/agent-admin into POLICY_DEV
  # stayed green under it (reviewer's falsifier). Hard rule 2's negative
  # assertion is a test here.
  devline=$(grep -E '^export POLICY_DEV=' "$S" || true)
  admline=$(grep -E '^export POLICY_ADMIN=' "$S" || true)
  [ -n "$devline" ] || fail "t24[C15 AC4]: no POLICY_DEV literal line"
  [ -n "$admline" ] || fail "t24[C15 AC4]: no POLICY_ADMIN literal line"
  printf '%s' "$devline" | grep -qF 'ssh-dev/sign/agent-dev' \
    || fail "t24[C15 AC4]: POLICY_DEV does not grant ssh-dev/sign/agent-dev"
  printf '%s' "$admline" | grep -qF 'ssh-admin/sign/agent-admin' \
    || fail "t24[C15 AC4]: POLICY_ADMIN does not grant ssh-admin/sign/agent-admin"
  printf '%s' "$devline" | grep -qF 'ssh-admin' \
    && fail "t24[C15 AC4]: POLICY_DEV names ssh-admin (addendum hard rule 2)" || true
  printf '%s' "$admline" | grep -qF 'ssh-dev' \
    && fail "t24[C15 AC4]: POLICY_ADMIN names ssh-dev (mirror violation)" || true
  snapline=$(grep -E '^export POLICY_SNAPSHOT=' "$S" || true)
  [ -n "$snapline" ] || fail "t24[C15 AC4]: no POLICY_SNAPSHOT literal line"
  printf '%s' "$snapline" | grep -qF 'sys/storage/raft/snapshot' \
    || fail "t24[C15 AC4]: POLICY_SNAPSHOT does not carry the raft snapshot path"
  printf '%s' "$snapline" | grep -qE 'sign|ssh-' \
    && fail "t24[C15 AC4]: POLICY_SNAPSHOT carries a sign path — the snapshot policy is sudo,read on sys/raft/snapshot and nothing else" || true
  # AC5: auth-role SA/namespace pairing — GRADED WHOLE-LINE, swap-sensitive:
  # the presence-only greps this leg replaces stayed green when the two
  # namespaces' values were swapped (dev's falsifier evidence, C15 RESULT
  # friction 1). Each namespace value must appear on the ONE line that
  # pairs it with its own policy, its own instance's SA name and the ttl;
  # a line carrying the peer's namespace reddens.
  while IFS=: read -r side ns pol; do
    [ -n "$side" ] || continue
    nlines=$(grep -c "bound_service_account_namespaces=$ns" "$S" || true)
    [ "$nlines" = "1" ] || fail "t24[C15 AC5]: $nlines lines carry namespaces=$ns, want exactly 1"
    line=$(grep "bound_service_account_namespaces=$ns" "$S")
    printf '%s' "$line" | grep -qF "policies=$pol" \
      || fail "t24[C15 AC5]: the $ns auth-role line does not pair with policies=$pol"
    printf '%s' "$line" | grep -qF "token_ttl=15m" \
      || fail "t24[C15 AC5]: the $ns auth-role line lacks token_ttl=15m"
    # The SA name: this instance's — the chart-derived gpu-warpgate-<side>
    # today, the C18 contract name (== $pol) once serviceAccount.name lands.
    printf '%s' "$line" | grep -qE "bound_service_account_names=(gpu-warpgate-$side|$pol)( |$)" \
      || fail "t24[C15 AC5]: the $ns auth-role line does not bind this instance's SA (gpu-warpgate-$side or $pol)"
    peer_ns=$([ "$side" = "dev" ] && echo warpgate-admin || echo warpgate-dev)
    peer_pol=$([ "$side" = "dev" ] && echo admin-warpgate || echo dev-warpgate)
    printf '%s' "$line" | grep -qF "$peer_ns" \
      && fail "t24[C15 AC5]: the $side auth-role line names the peer namespace $peer_ns — a swap"
    printf '%s' "$line" | grep -qF "$peer_pol" \
      && fail "t24[C15 AC5]: the $side auth-role line names the peer policy $peer_pol — a swap"
  done <<'PAIRS'
dev:warpgate-dev:dev-warpgate
admin:warpgate-admin:admin-warpgate
PAIRS
  snap=$(grep "bound_service_account_namespaces=openbao" "$S" || true)
  [ -n "$snap" ] || fail "t24[C15 AC5]: no snapshot auth role bound to namespace openbao"
  printf '%s' "$snap" | grep -qF "policies=openbao-snapshot" \
    || fail "t24[C15 AC5]: the openbao auth-role line does not pair with policies=openbao-snapshot"
  # AC6: the root token is read from stdin exactly once and revoked last.
  grep -qE "read -rs" "$S" || fail "t24[C15 AC6]: no 'read -rs' root-token read"
  tokarg=$(grep -nE -- "--token[= ]|token=[A-Za-z0-9]" "$S" | grep -v "read -rs" || true)
  [ -z "$tokarg" ] || fail "t24[C15 AC6]: a root-token argv shape appears: $tokarg"
  grep -q -- "--revoke-root" "$S" || fail "t24[C15 AC6]: no --revoke-root flag"
  grep -qF "revoke -self" "$S" || fail "t24[C15 AC6]: --revoke-root does not run 'token revoke -self'"
  # AC7: the source-address flag exists with its default off (the Phase 4
  # experiment decides); the CIDR validator must exist for the unit leg.
  grep -q -- "--source-address" "$S" || fail "t24[C15 AC7]: no --source-address flag"
  grep -qE "ipaddress|ip_network|valid.*cidr|cidr.*valid" "$S" \
    || fail "t24[C15 AC7]: no CIDR validation for --source-address (malformed CIDR must fail before any call)"
  # The chunk's unit leg: the script's own selftest (C05 precedent) covers
  # the path allow-list parser and the CIDR validator without a cluster.
  rc=0; bash "$S" selftest >"$WORK/openbao-selftest.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] || fail "t24[C15]: openbao-ssh-setup selftest failed (rc=$rc): $(tail -5 "$WORK/openbao-selftest.log")"
  # AC8: runbook leg O-11 + the V-ids it owns.
  RB="$NOTES/warpgate-runbook.md"
  grep -qE "O-11([^0-9]|$)" "$RB" || fail "t24[C15 AC8]: the runbook lacks leg O-11"
  for v in 4 5 6 11 12; do
    grep -qE "V-$v([^0-9]|$)" "$RB" || fail "t24[C15 AC8]: the runbook lacks the V-$v row O-11 must point at"
  done
  ok "t24[C15 AC1-AC8]: setup script shape-graded (no in-pod shell, role field set, extension sweep, path allow-list, policy isolation, SA pairing, root-token hygiene, selftest green) and O-11 + its V-ids are in the runbook"
fi

# ---------------------------------------------------------------------------
# t25: the token proxy's build lane, seat trio and placeholders (C16)
# ---------------------------------------------------------------------------
if want t25; then
  build_lane t25 containers/warpgate-token-proxy C16
  TP="containers/warpgate-token-proxy"
  [ -f "$TP/pyproject.toml" ] || fail "t25[C16]: $TP/pyproject.toml missing — the CI lane and pytest both need it"
  [ -n "$(ls "$TP"/tests/*.py 2>/dev/null)" ] || fail "t25[C16]: $TP/tests carries no test file"
  # AC8: EVALUATION.md names real candidates with the requirement each fails.
  EV="$TP/EVALUATION.md"
  [ -f "$EV" ] || fail "t25[C16 AC8]: $EV missing — the evaluate-first verdict is written before the proxy ships"
  for c in "oauth2-proxy" "traefik" "envoy"; do
    grep -qiF "$c" "$EV" || fail "t25[C16 AC8]: EVALUATION.md does not name candidate '$c'"
  done
  # Seat trio: two charts: entries (one per path), namespace default, the
  # appName-keyed sibling blocks, and the two PLACEHOLDER UUID legs.
  if ! out=$(python3 - "$GPU_VALS" "$GPU_CV" <<'PY'
import sys, yaml
gv, cv = sys.argv[1], sys.argv[2]
d = yaml.safe_load(open(gv)) or {}
cvv = yaml.safe_load(open(cv)) or {}
errs = []
charts = d.get("charts") or {}
# C24 task B: both proxy seats re-key onto the merged chart; the seat keys
# (the appName pair) and the destination namespaces stay.
entries = {k: v for k, v in charts.items()
           if k in ("warpgate-token-proxy-dev", "warpgate-token-proxy-admin")}
if len(entries) != 2:
    errs.append(f"CHARTS-ENTRIES: {sorted(entries)} — want exactly two warpgate-token-proxy seats")
for k, e in entries.items():
    if e.get("namespace") != "default":
        errs.append(f"{k}: namespace {e.get('namespace')!r}, want default (D-J)")
    if str(e.get("chart", k)) != "warpgate":
        errs.append(f"{k}: chart {e.get('chart')!r}, want warpgate (C24: one warpgate chart)")
for seat in ("warpgate-token-proxy-dev", "warpgate-token-proxy-admin"):
    if not isinstance(d.get(seat), dict):
        errs.append(f"SIBLING-BLOCK: no sibling {seat}: values block")
ids = (cvv.get("bitwardenIds") or {})
ph = [k for k, v in ids.items() if "openchamber" in str(k) and str(v).startswith("<PLACEHOLDER:")]
uuids = [k for k, v in ids.items() if "openchamber" in str(k) and not str(v).startswith("<PLACEHOLDER:")]
if len(ph) != 2:
    errs.append(f"PLACEHOLDER-LEGS: {ph!r} — want two <PLACEHOLDER: …> client-login legs (no invented UUID, AC7)")
if uuids:
    errs.append(f"UUID-LEGS: {uuids!r} — the legs are placeholders until O-1/O-10 mint them")
print(";".join(errs) if errs else "trio-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t25[C16 AC4,AC7]: $out"; fi
  out=$(python3 "$WORK/sweep.py" "$GPU_VALS" "$GPU_CV" "$SEAT_KEYS") || fail "t25[C16]: $out"
  ok "t25[C16 AC4,AC7,AC8]: build-lane ready, two default-namespace seats, two placeholder UUID legs, sentinel 1:1, EVALUATION.md names the candidates"
fi

# ---------------------------------------------------------------------------
# t26: the endpoint-auth render (C17 AC1-AC3 — the hivetools gpu seat)
# ---------------------------------------------------------------------------
render_hivetools_seat() {  # writes $WORK/hivetools-seat.yaml; returns 1 on failure
  python3 - "$GPU_VALS" "$WORK/hivetools-seat.yaml" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1])) or {}
blk = d.get("hivetools")
assert isinstance(blk, dict), "services/gpu/prod/values.yaml carries no hivetools: block"
open(sys.argv[2], "w").write(yaml.safe_dump(blk))
PY
  helm template hivetools charts/hivetools \
    --set "domain=$DOMAIN" --set clusterName=gpu --set namespace=default \
    -f "$WORK/hivetools-seat.yaml" >"$WORK/hivetools-seat-render.yaml" 2>"$WORK/hivetools-seat.err"
}
if want t26; then
  if ! require_helm t26; then
    :
  elif ! ls charts/hivetools/charts/toolhive-operator-*.tgz >/dev/null 2>&1; then
    skip "t26: hivetools subcharts missing (run: helm dependency update charts/hivetools)"
  else
    render_hivetools_seat || fail "t26: the hivetools gpu-seat render failed: $(head -1 "$WORK/hivetools-seat.err")"
    if ! out=$(python3 - "$WORK/hivetools-seat-render.yaml" <<'PY'
import sys, yaml
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
errs = []
def by_kind(kind):
    return [d for d in docs if d.get("kind") == kind]
oidcs = by_kind("MCPOIDCConfig")
cfg = next((d for d in oidcs if d["metadata"].get("name") == "warpgate-keycloak"), None)
if cfg is None:
    errs.append(f"OIDC-CONFIG: no MCPOIDCConfig/warpgate-keycloak (found {[d['metadata'].get('name') for d in oidcs]})")
else:
    spec = cfg.get("spec") or {}
    inline = spec.get("inline") or {}
    if spec.get("type") != "inline":
        errs.append(f"OIDC-TYPE: {spec.get('type')!r}, want inline")
    if inline.get("issuer") != "https://login.spencerslab.com/realms/SpencersLab":
        errs.append(f"OIDC-ISSUER: {inline.get('issuer')!r}")
    if inline.get("jwksAllowPrivateIP") is not True:
        errs.append(f"JWKS-PRIVATE-IP: {inline.get('jwksAllowPrivateIP')!r} — login.spencerslab.com is 10.0.77.59 (private); false 401s every request")
    if inline.get("caBundleRef"):
        errs.append("CA-BUNDLE: caBundleRef is set — the issuer serves a public-CA certificate")
servers = {d["metadata"].get("name"): d for d in by_kind("MCPServer")}
for name, aud in (("mcp-ssh-dev", "ssh-dev"), ("mcp-ssh-admin", "ssh-admin")):
    srv = servers.get(name)
    if srv is None:
        errs.append(f"MCP-SERVER: {name} absent from the render")
        continue
    spec = srv.get("spec") or {}
    ref = spec.get("oidcConfigRef") or {}
    if ref.get("name") != "warpgate-keycloak":
        errs.append(f"{name}: oidcConfigRef.name {ref.get('name')!r}, want warpgate-keycloak")
    if ref.get("audience") != aud:
        errs.append(f"{name}: audience {ref.get('audience')!r}, want {aud}")
    authz = spec.get("authzConfig") or {}
    if authz.get("type") != "inline":
        errs.append(f"{name}: authzConfig.type {authz.get('type')!r}, want inline")
    # The served 0.80.0 CRD nests the policies under inline when type is
    # inline (a top-level policies list is pruned by the API server) — the
    # read must match the OIDC arm's nested spelling.
    pols = (authz.get("inline") or {}).get("policies") or []
    if len(pols) != 2:
        errs.append(f"{name}: authzConfig.inline carries {len(pols)} policies, want exactly 2")
# The RETIRED sweep grades SEAT-DERIVED objects only: the bundled
# toolhive-operator-crds MCPOIDCConfig CRD schema carries kubernetesServiceAccount
# as an enum member + CEL rule in ANY render of this chart, regardless of
# seat content (and services/media's pre-existing kubernetesServiceAccount is
# out of this ticket's scope — hence the seat-object scoping, not a tree grep).
import json as _json
seat_blob = _json.dumps(
    [d for d in docs if d.get("kind") in ("MCPOIDCConfig", "MCPServer")],
    default=str)
for bad in ("warpgate-sa", "kubernetesServiceAccount", "openchamber-mcp"):
    if bad in seat_blob:
        errs.append(f"RETIRED: {bad!r} survives in the seat objects (C17 retires it)")
# The OLD audience spelling must be gone as a VALUE (the object names
# mcp-ssh-* legitimately survive — they are the server names).
import re
for m in re.finditer(r"audience:\s*(\S+)", seat_blob):
    if m.group(1).strip("'\"") in ("mcp-ssh-dev", "mcp-ssh-admin"):
        errs.append(f"OLD-AUDIENCE: audience {m.group(1)} — the addendum's names are ssh-dev/ssh-admin")
print(";".join(errs) if errs else "endpoint-auth-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t26[C17 AC1-AC3]: $out"; fi
    # AC2's repo sweep: openchamber-mcp exists nowhere after the retirement.
    oc=$(grep -rn "openchamber-mcp" services/ charts/ "$NOTES" 2>/dev/null || true)
    [ -z "$oc" ] || fail "t26[C17 AC2]: openchamber-mcp survives: $(printf '%s' "$oc" | head -3)"
    ok "t26[C17 AC1-AC3]: warpgate-keycloak issuer + jwksAllowPrivateIP, per-server audiences ssh-dev/ssh-admin, two-policy authz, warpgate-sa/kubernetesServiceAccount/openchamber-mcp all gone"
  fi
fi

# ---------------------------------------------------------------------------
# t27: the Cedar text, the netpol retarget and the docs grep pair (C17)
# ---------------------------------------------------------------------------
if want t27; then
  RB="$NOTES/warpgate-runbook.md"
  # AC4: the tool names cross-check against the C04 server's own list, so a
  # renamed tool reddens instead of silently widening the gate.
  for tool in run_command list_targets; do
    grep -rqF "$tool" containers/warpgate-ssh-mcp/ \
      || fail "t27[C17 AC4]: the C04 server no longer names tool '$tool' — the Cedar policy must follow"
  done
  if ! out=$(python3 - "$GPU_VALS" <<'PY'
import json, re, subprocess, sys, tempfile, yaml
from pathlib import Path
d = yaml.safe_load(open(sys.argv[1])) or {}
blk = d.get("hivetools")
if not isinstance(blk, dict):
    print("SIBLING-BLOCK: no hivetools: block"); sys.exit(1)
with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as f:
    f.write(yaml.safe_dump(blk)); seat = f.name
out = subprocess.run(["helm", "template", "hivetools", "charts/hivetools",
                      "--set", "domain=spencerslab.com", "--set", "clusterName=gpu",
                      "--set", "namespace=default", "-f", seat],
                     capture_output=True, text=True, timeout=600)
if out.returncode != 0:
    print(f"RENDER-FAIL: {out.stderr[-300:]}"); sys.exit(1)
docs = [x for x in yaml.safe_load_all(out.stdout) if x]
errs = []
for name, role in (("mcp-ssh-dev", "mcp-dev"), ("mcp-ssh-admin", "mcp-admin")):
    srv = next((x for x in docs if x.get("kind") == "MCPServer"
                and x["metadata"].get("name") == name), None)
    if srv is None:
        errs.append(f"{name}: absent"); continue
    # The served CRD nests the policies under inline when type is inline
    # (a top-level policies list is pruned by the API server).
    pols = (((srv["spec"].get("authzConfig") or {}).get("inline")) or {}).get("policies") or []
    joined = " ".join(str(p) for p in pols)
    if f'claim_roles.contains("{role}")' not in joined.replace("'", '"'):
        errs.append(f"{name}: the policies lack claim_roles.contains(\"{role}\")")
    peer = "mcp-admin" if role == "mcp-dev" else "mcp-dev"
    if peer in joined:
        errs.append(f"{name}: the policy pair names the peer role {peer}")
    if "forbid" in joined:
        errs.append(f"{name}: a forbid rule could out-vote the intended grant")
    if re.search(r'Action::"\*"|Resource::"\*"|action == Action::"$', joined):
        errs.append(f"{name}: a wildcard action/resource widens the gate")
    for tool in ("run_command", "list_targets"):
        if f'Tool::"{tool}"' not in joined.replace("'", '"'):
            errs.append(f"{name}: no permit for Tool::{tool}")
print(";".join(errs) if errs else "cedar-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t27[C17 AC3,AC4]: $out"; fi
  # AC5: the netpol retarget — each proxy policy names its own token-proxy
  # pods, carries the 443 ceiling, and admits no empty from/to set.
  # C25 task A: the glob re-anchors to the chart home (the service-side
  # files retire with the move); the greps grade the template text, which
  # the move carries byte-stable.
  for f in charts/warpgate/templates/netpol-mcp-ssh-*-proxy.yaml; do
    [ -f "$f" ] || fail "t27[C17 AC5]: $f missing"
    grep -qF "warpgate-token-proxy" "$f" \
      || fail "t27[C17 AC5]: $f does not name the token-proxy caller pods"
    grep -qE "port: 443|\"443\"|-443" "$f" \
      || fail "t27[C17 AC5]: $f lacks the 443 JWKS egress ceiling"
    empty=$(grep -nE "from: \[\]|to: \[\]" "$f" || true)
    [ -z "$empty" ] || fail "t27[C17 AC5]: $f carries an empty from/to set: $empty"
  done
  # AC6: the token-env mechanism leaves the runbook; only superseded-leg
  # sentences may name the retired variables.
  hits=$(grep -rln "MCP_DEV_TOKEN\|MCP_ADMIN_TOKEN" charts/ services/ custom-values/ containers/ scripts/ "$NOTES" 2>/dev/null || true)
  bad=$(printf '%s\n' "$hits" | grep -v "^$NOTES/warpgate-runbook.md$" | grep -v "^$" || true)
  [ -z "$bad" ] || fail "t27[C17 AC6]: MCP_DEV_TOKEN/MCP_ADMIN_TOKEN survive outside the runbook: $bad"
  grep -qF "8611/mcp" "$RB" && grep -qF "8612/mcp" "$RB" \
    || fail "t27[C17 AC6]: the runbook's snippet does not point at the two proxy ports"
  grep -qF "{env:MCP_" "$RB" && fail "t27[C17 AC6]: the runbook still carries a {env:MCP_*_TOKEN} reference" || true
  ok "t27[C17 AC3-AC6]: Cedar policies per path (own role only, no forbid/wildcard, tool names cross-checked), netpols retargeted with the 443 ceiling, the token-env names live only in superseded-leg sentences"
fi

# ---------------------------------------------------------------------------
# t28: seed/O-4 agreement, static-key invariance, approve-exec hash (C18)
# ---------------------------------------------------------------------------
if want t28; then
  SEED="charts/warpgate/templates/configmap-seed-script.yaml"
  RB="$NOTES/warpgate-runbook.md"
  [ -f "$SEED" ] || fail "t28[C18 AC6]: $SEED missing (designed red until C10)"
  # AC6: the seed's endpoint-coverage guard and the runbook's O-4 roster
  # agree — O-4's roster is the capability set the token carries; the seed's
  # call table annotates the same capabilities per endpoint, so the two sets
  # must be equal (a capability added to one without the other reddens).
  CAPS="ConfigEdit UsersCreate UsersEdit AccessRolesAssign AdminRolesManage GitopsManage"
  CAPS_RE=$(printf '%s' "$CAPS" | tr ' ' '|')
  o4_caps=$(sed -n '/### O-4/,/### O-5/p' "$RB" | grep -oE "$CAPS_RE" | sort -u || true)
  seed_caps=$(grep -oE "$CAPS_RE" "$SEED" | sort -u || true)
  [ -n "$seed_caps" ] || fail "t28[C18 AC6]: the seed script annotates no capabilities"
  [ "$seed_caps" = "$o4_caps" ] \
    || fail "t28[C18 AC6]: seed and O-4 capability rosters disagree:
seed: $(echo $seed_caps)
O-4:  $(echo $o4_caps)"
  grep -qF "/secret-backends" "$SEED" \
    || fail "t28[C18 AC6]: the seed script lacks the /secret-backends endpoint (C18 grows both rosters)"
  # AC8: the static-key path is untouched — both MCP entries still mount
  # their key and set SSH_KEY_PATH (the addendum's non-goal).
  if ! out=$(python3 - "$GPU_VALS" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1])) or {}
mcp = ((d.get("hivetools") or {}).get("mcp")) or {}
errs = []
for name, key in (("ssh-dev", "warpgate-mcp-dev-key"), ("ssh-admin", "warpgate-mcp-admin-key")):
    e = mcp.get(name)
    if not isinstance(e, dict):
        errs.append(f"MCP-ENTRY: hivetools.mcp.{name} absent"); continue
    blob = yaml.safe_dump(e)
    if "SSH_KEY_PATH" not in blob:
        errs.append(f"{name}: SSH_KEY_PATH env is gone — the static key must stay (addendum non-goal)")
    if key not in blob:
        errs.append(f"{name}: the {key} key leg is gone")
print(";".join(errs) if errs else "static-key-ok")
sys.exit(1 if errs else 0)
PY
); then fail "t28[C18 AC8]: $out"; fi
  # The shared invariance pin (C18 AC8 + C19: both chunks assert ONE hash,
  # so an edit in either direction reddens). Re-anchored 2026-12-20: the
  # host-token removal (cd3776fec) intentionally changed approve-exec
  # (TOKEN_FILE -> HOST_ID in /etc/approve-exec/config, no Bearer header);
  # the pin tracks the new intended state and still reddens any unintended
  # edit.
  want_hash="b0c1c840bef2c1cebbb62d78d8f0c01439624ac7aad88d7a5dc557a80bcf0a39"
  got_hash=$(sha256sum scripts/warpgate-target/approve-exec | cut -d' ' -f1)
  [ "$got_hash" = "$want_hash" ] \
    || fail "t28[C18 AC8]: approve-exec changed (sha256 $got_hash) — the approval gate must behave exactly as it does today (C18 AC8 / C19 do-not-touch)"
  ok "t28[C18 AC6,AC8]: seed and O-4 rosters agree (incl. /secret-backends), the static-key legs stand, approve-exec is byte-identical to its pinned hash"
fi

# ---------------------------------------------------------------------------
# t29: principals files, README order, no CA key in Git (C19)
# ---------------------------------------------------------------------------
if want t29; then
  T="scripts/warpgate-target"
  for u in agent-dev agent-admin; do
    f="$T/principals/principals-$u"
    [ -f "$f" ] || fail "t29[C19]: $f missing (designed red until C19)"
    lines=$(grep -vE "^\s*(#|$)" "$f" || true)
    [ "$lines" = "$u" ] || fail "t29[C19]: $f carries [$lines], want the single line '$u'"
  done
  README="$T/README.md"
  [ -f "$README" ] || fail "t29[C19 AC9]: $README missing"
  # AC9: the per-target order markers, in the addendum's Phase 5 sequence.
  prev=-1
  for marker in "clock" "CA" "principals" "drop-in" "sshd -t" "reload" "switch"; do
    pos=$(grep -inF "$marker" "$README" | head -1 | cut -d: -f1 || true)
    [ -n "$pos" ] || fail "t29[C19 AC9]: the README lacks the '$marker' step marker"
    [ "$prev" -lt "$pos" ] || fail "t29[C19 AC9]: the README's step order is wrong ('$marker' at line $pos follows the previous marker)"
    prev=$pos
  done
  grep -qi "burn-in" "$README" || fail "t29[C19 AC9]: the README lacks the burn-in watch list"
  grep -qi "rollback" "$README" || fail "t29[C19 AC9]: the README lacks the rollback paragraph"
  # The CA public keys are never in Git (C15 writes them to the working dir).
  pubs=$(grep -rlE "ssh-ed25519 AAAA" "$T" 2>/dev/null || true)
  [ -z "$pubs" ] || fail "t29[C19]: a CA public key lives in the repo: $pubs"
  ok "t29[C19 AC9]: principals files single-line, README order/burn-in/rollback present, no CA public key in Git"
fi

# ---------------------------------------------------------------------------
# t30: the runbook's addendum part (C20 AC2-AC6, AC9)
# ---------------------------------------------------------------------------
if want t30; then
  RB="$NOTES/warpgate-runbook.md"
  DEC="$TICKET/DECISIONS.md"
  [ -f "$RB" ] || fail "t30[C20]: $RB missing (designed red until C12)"
  # AC2: legs O-1..O-13 with no gap.
  for o in $(seq 1 13); do
    grep -qE "O-$o([^0-9]|$)" "$RB" || fail "t30[C20 AC2]: the runbook lacks leg O-$o"
  done
  # Each of O-10..O-13 names the repo files that carry its deliverable.
  declare -A O_FILES=(
    [10]="scripts/warpgate-keycloak"
    [11]="scripts/openbao"
    [12]="warpgate-token-proxy"
    [13]="charts/warpgate"
  )
  for o in 10 11 12 13; do
    sec=$(sed -n "/### O-$o/,/### O-$((o + 1))/p" "$RB")
    [ -n "$sec" ] || sec=$(grep -A40 "O-$o" "$RB" | head -50)
    # Here-string, not `printf | grep`: under pipefail an early-exiting
    # grep -q SIGPIPEs the writer and a MATCH reads back as a failure —
    # the race made t30 alternate failure messages across identical runs.
    grep -qF "${O_FILES[$o]}" <<<"$sec" \
      || fail "t30[C20 AC2]: leg O-$o does not name ${O_FILES[$o]}"
  done
  # AC3: exactly V-1..V-14, each with a command/procedure row.
  for v in $(seq 1 14); do
    grep -qE "V-$v([^0-9]|$)" "$RB" || fail "t30[C20 AC3]: the validation section lacks V-$v"
  done
  # AC4: D-A..D-G in BOTH files; D-5 still VOID.
  for dd in A B C D E F G; do
    grep -qE "D-$dd([^0-9]|$)" "$DEC" || fail "t30[C20 AC4]: DECISIONS.md lacks D-$dd"
    grep -qE "D-$dd([^0-9]|$)" "$RB" || fail "t30[C20 AC4]: the runbook's deviation table lacks D-$dd"
  done
  grep -q "D-5" "$RB" && grep -iE "D-5.*VOID" "$RB" \
    || fail "t30[C20 AC4]: D-5 is no longer marked VOID in the runbook"
  # AC5: the deploy gate + the apply order.
  grep -qiE "T-1.*T-18|T-1 to T-18" "$RB" || fail "t30[C20 AC5]: the deploy gate does not name the base T-1..T-18 dependency"
  # AC6: the [ARTIFACT MISSING] sentence for §10/§12/§13, and no invented rows.
  grep -qF "[ARTIFACT MISSING]" "$RB" || fail "t30[C20 AC6]: the runbook lacks the [ARTIFACT MISSING] marking for the summarised tables"
  # AC9: the non-goals restated where a reader bumps into them.
  for ng in "PAM" "SSSD" "host certificates" "static key" "approve-exec"; do
    grep -qiF "$ng" "$RB" || fail "t30[C20 AC9]: the runbook does not restate the non-goal '$ng'"
  done
  # The addendum part references only files that exist (a renamed
  # deliverable cannot leave a dangling instruction behind).
  missing=$(grep -oE "(charts|services|custom-values|containers|scripts|\.agents|\.rulesync|tests)/[A-Za-z0-9._/-]+" "$RB" \
    | sed 's/[.,;:)]*$//' | sort -u \
    | grep -v '[*<]' \
    | while read -r p; do [ -e "$p" ] || echo "$p"; done)
  [ -z "$missing" ] || fail "t30[C20]: the runbook references paths that do not exist: $missing"
  # C21 task F: the O-legs and deviation rows re-anchor to the
  # Password-Manager ruling — designed red until F lands.
  o1_sec=$(sed -n '/### O-1/,/### O-2/p' "$RB")
  grep -qE "(^|[^0-9])18([^0-9]|$)" <<<"$o1_sec" \
    || fail "t30[C21 F]: the O-1 section does not state the 18-item roster count"
  if grep -qiE "BSM|Secrets Manager" <<<"$o1_sec"; then
    fail "t30[C21 F]: the O-1 section still carries BSM wording — the roster is the 18-item Password-Manager list"
  fi
  o2_sec=$(sed -n '/### O-2/,/### O-3/p' "$RB")
  grep -qE "(^|[^0-9])34([^0-9]|$)" <<<"$o2_sec" \
    || fail "t30[C21 F]: the O-2 section does not carry the re-read 34-Ready base count"
  if grep -qiE "two-step" <<<"$o2_sec"; then
    fail "t30[C21 F]: the O-2 section still carries the two-step pin paragraph — C21 ships no wrapper-chart content, it retires as moot"
  fi
  d10_row=$(grep -E "^\|[[:space:]]*D-10[[:space:]]" "$RB" || true)
  [ -n "$d10_row" ] || fail "t30[C21 F]: the deviation table lacks the D-10 row (kept with its reason replaced)"
  if grep -qi "BSM has no provider" <<<"$d10_row"; then
    fail "t30[C21 F]: the D-10 row still carries the retired BSM-provider reason"
  fi
  dd_row=$(grep -E "^\|[[:space:]]*D-D[[:space:]]" "$RB" || true)
  [ -n "$dd_row" ] || fail "t30[C21 F]: the deviation table lacks the D-D row"
  grep -qi "supersed" <<<"$dd_row" \
    || fail "t30[C21 F]: the D-D row is not marked superseded by the 2026-12-19 ruling"
  ok "t30[C20 AC2-AC6,AC9; C21 F]: legs O-1..O-13 complete with file pointers, V-1..V-14 present, D-A..D-G in both files with D-5 VOID, the gate + artifact marking stated, non-goals restated, every referenced path exists, the O-legs re-anchored to the PM roster"
fi

# ---------------------------------------------------------------------------
# t31: the BSM-vocabulary whole-tree sweep (C21 AC1/AC4/AC6)
# ---------------------------------------------------------------------------
if want t31; then
  # The sweep tooling itself (this file) carries the banned strings as grep
  # patterns — excluded, t20's SUITE_DIR precedent. The chart pytest suites
  # stay IN scope: after the swap their sources name no BSM string (their
  # negative assertions compare parsed kinds, never literals), so any hit
  # there is a stale expectation, not a grader artifact.
  hits=$(grep -rnE "kind: ClusterSecretStore|bitwarden-warpgate-|bitwarden-openbao|bitwarden-token-|bitwardenSecretsManager|bitwarden-sdk-server" \
    charts/ services/ custom-values/ containers/ scripts/ tests/ 2>/dev/null \
    | grep -v "^$SUITE_DIR/" | grep -v "__pycache__" || true)
  [ -z "$hits" ] || fail "t31[C21 AC1]: BSM-vocabulary strings survive in the tree: $(head -20 <<<"$hits")"
  # AC4: no TICKET-OWNED template renders bitwarden-fields — under D-O
  # nothing reads a custom field. Scoped to the ticket's own templates:
  # services/gpu/prod/templates also carries PRE-EXISTING origin/main
  # non-ticket templates (secret-github-mcp, secret-release-notes-mcp)
  # that legitimately read the lab's default fields store, and no dev-side
  # change may break those live secrets.
  fields=$(grep -rn "bitwarden-fields" \
    charts/warpgate-ns/templates charts/openbao/templates charts/warpgate/templates \
    charts/warpgate-approvals/templates charts/warpgate-token-proxy/templates \
    charts/warpgate/templates/secret-warpgate-mcp-dev.yaml \
    charts/warpgate/templates/secret-warpgate-mcp-admin.yaml \
    services/gpu/prod/templates/secret-warpgate-mcp-dev.yaml \
    services/gpu/prod/templates/secret-warpgate-mcp-admin.yaml 2>/dev/null || true)
  [ -z "$fields" ] || fail "t31[C21 AC4]: a ticket template references bitwarden-fields: $fields"
  ok "t31[C21 AC1/AC4/AC6]: no cluster-scoped store kind, no BSM-era name and no bitwarden-fields template survives in the swept trees"
fi

# ---------------------------------------------------------------------------
# t32: the element render sweep + the deletionPolicy path belt (C22)
# ---------------------------------------------------------------------------
if want t32; then
  # The AC5 belt is a text fact, not a render fact: it runs before the helm
  # gate so it grades even when the render legs skip. The pruned path
  # (`deletionPolicy` at spec level, indent 2) is pruned by the served CRD —
  # the served field lives only under `spec.target` (D-Q). __pycache__ hits
  # are compiled copies of the suite's own assertion strings (t31 precedent).
  hits=$(grep -rn '^  deletionPolicy:' charts services 2>/dev/null | grep -v "__pycache__" || true)
  [ -z "$hits" ] || fail "t32[C22 AC5]: the pruned spec-level deletionPolicy path survives: $hits"

  if require_helm t32; then
    # Skip-gate per chart exactly like the other render legs: unbuilt deps
    # are a loud skip, never a silent pass. C24: the six warpgate-family
    # seats all render from charts/warpgate after the merge, so the gate
    # covers the three charts the sweep actually renders from.
    deps_missing=""
    for c in ntfy warpgate openbao; do
      if [ ! -f "charts/$c/Chart.yaml" ]; then
        deps_missing="$deps_missing charts/$c"
      elif ! ls charts/$c/charts/*.tgz >/dev/null 2>&1; then
        deps_missing="$deps_missing charts/$c(no-subchart-tgz)"
      fi
    done
    if [ -n "$deps_missing" ]; then
      skip "t32 element sweep: unbuilt deps:$deps_missing (run: helm dependency update <dir>) — the AC5 belt above already ran"
    else
      if ! out=$(python3 - "$GPU_VALS" "$GPU_CV" <<'PY'
import os, subprocess, sys, tempfile, yaml

gpu_path, cv_path = sys.argv[1], sys.argv[2]
gv = yaml.safe_load(open(gpu_path)) or {}
cvv = yaml.safe_load(open(cv_path)) or {}

# The eight ticket seat elements (hivetools is a pre-existing seat with
# chart sentinels — out of C22's scope; if it were dirty this sweep would
# not see it, by design). seat -> (chart dir, namespace): C24 re-anchors
# the six warpgate-family seats onto the merged chart (C24 AC5 re-asserts
# the C22 contract at the new paths); ntfy and openbao keep their own
# charts. The charts: entries name the chart and the seat's own namespace.
SEATS = {
    "warpgate-ns": ("charts/warpgate", "default"),
    "ntfy": ("charts/ntfy", "ntfy"),
    "warpgate-approvals": ("charts/warpgate", "warpgate-approvals"),
    "warpgate-admin": ("charts/warpgate", "warpgate-admin"),
    "warpgate-dev": ("charts/warpgate", "warpgate-dev"),
    "openbao": ("charts/openbao", "openbao"),
    "warpgate-token-proxy-dev": ("charts/warpgate", "default"),
    "warpgate-token-proxy-admin": ("charts/warpgate", "default"),
}
# The three secrets the deletionPolicy law names by name (C22 AC4): a
# declaration that vanishes from the render is the defect class itself.
REQUIRED_DELETE = {"warpgate-secret", "warpgate-db-app", "warpgate-approvals-tokens"}
# C25 task D: the two proxy seats' object set grows the four moved objects
# each (the ES + host-key ConfigMap + the two netpols). A seat that renders
# none of them has not taken the move in.
C25_WANTED = {
    "warpgate-token-proxy-dev": {
        "warpgate-mcp-dev-key", "warpgate-host-key-pub-dev",
        "mcp-ssh-dev", "mcp-ssh-dev-proxy"},
    "warpgate-token-proxy-admin": {
        "warpgate-mcp-admin-key", "warpgate-host-key-pub-admin",
        "mcp-ssh-admin", "mcp-ssh-admin-proxy"},
}
# C26 (task E / AC1+AC3): the four front-door seats render ZERO chart
# Ingress and their default-namespace ExternalName alias instead. The
# sweep renders at the seat key, so the alias NAME is not graded here (the
# release-name equality law lives in t12/t13 and the chart's suites); the
# leg grades the shape: one ExternalName in default, no Ingress anywhere.
C26_FRONT_DOOR_SEATS = {"warpgate-approvals", "warpgate-admin",
                        "warpgate-dev", "ntfy"}

def deep_merge(base, over):
    out = dict(base)
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k] = deep_merge(out[k], v)
        else:
            out[k] = v
    return out

errs = []
seen_required = set()
for seat, (chart_dir, ns) in SEATS.items():
    # The element exactly as charts/base/templates/appset-charts.yaml:36
    # builds it: `merge $extraValues (index $.Values $appName)` over the
    # merged umbrella root — $extraValues carries shared-storage (+ subDomain
    # where set), the app block is the seat block with the custom-values app
    # block merged over it. A top-level custom-values leg is NOT in the
    # element: that is the defect class this sweep grades.
    extra = {"shared-storage": gv.get("shared-storage")}
    if "subDomain" in gv:
        extra["subDomain"] = gv["subDomain"]
    element = deep_merge(extra, deep_merge(gv.get(seat) or {}, cvv.get(seat) or {}))
    with tempfile.NamedTemporaryFile("w", suffix=".yaml", delete=False) as tf:
        tf.write(yaml.safe_dump(element))
        element_path = tf.name
    try:
        cmd = ["helm", "template", seat, chart_dir, "-f", element_path,
               "--set", "domain=spencerslab.com", "--set", "clusterName=gpu",
               "--set", "serviceName=gpu", "--set", f"appName={seat}",
               "--set", f"namespace={ns}"]
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    finally:
        os.unlink(element_path)
    if proc.returncode != 0:
        errs.append(f"RENDER-FAIL {seat}: {proc.stderr.strip().splitlines()[-1] if proc.stderr.strip() else 'rc=' + str(proc.returncode)}")
        continue
    # OVERRIDE_VIA_APPSET is explicitly NOT a defect here: the five roots
    # (domain/clusterName/serviceName/appName/namespace) resolve through
    # helm.parameters from cluster annotations at deploy (appset-charts.yaml:
    # 73-83), a different resolution class this arm supplies itself. Only
    # the OVERRIDE_VIA_CUSTOM_VALUES class is C22's defect.
    if "OVERRIDE_VIA_CUSTOM_VALUES" in proc.stdout:
        errs.append(f"SENTINEL-ELEMENT {seat}: OVERRIDE_VIA_CUSTOM_VALUES renders "
                    f"with the appset-built element — the sentinel never reaches "
                    f"its consumer (D-P)")
    for d in yaml.safe_load_all(proc.stdout):
        if not d or d.get("kind") != "ExternalSecret":
            continue
        name = (d.get("metadata") or {}).get("name")
        spec = d.get("spec") or {}
        if spec.get("deletionPolicy") is not None:
            errs.append(f"PRUNED-PATH {seat}/{name}: deletionPolicy declared at "
                        f"spec level — pruned by the served CRD (D-Q)")
        target = spec.get("target") or {}
        dp = target.get("deletionPolicy")
        if dp is not None and dp != "Delete":
            errs.append(f"DELETE-POLICY {seat}/{name}: target.deletionPolicy {dp!r}, want Delete")
        if name in REQUIRED_DELETE:
            seen_required.add(name)
            if dp != "Delete":
                errs.append(f"DELETE-MISSING {seat}/{name}: the named retired-credential "
                            f"Secret carries no target.deletionPolicy Delete")
    # C25 task D: the proxy seats' object set grows the four moved objects.
    if seat in C25_WANTED:
        rendered = {(d.get("metadata") or {}).get("name")
                    for d in yaml.safe_load_all(proc.stdout) if d}
        missing = C25_WANTED[seat] - rendered
        if missing:
            errs.append(f"C25-OBJECTS {seat}: the element render lacks {sorted(missing)} "
                        f"— the moved objects have not landed at this seat")
    # C26 (task E / AC1+AC3): zero chart Ingress + the alias at each
    # front-door seat. Re-adding a chart Ingress reddens this leg — the
    # chunk's falsifier.
    if seat in C26_FRONT_DOOR_SEATS:
        seat_docs = [d for d in yaml.safe_load_all(proc.stdout) if d]
        ings = [d for d in seat_docs if d.get("kind") == "Ingress"]
        if ings:
            errs.append(f"C26-INGRESS {seat}: the element render carries "
                        f"{len(ings)} chart Ingress(es) "
                        f"({[ (i.get('metadata') or {}).get('name') for i in ings ]}) — "
                        f"the front doors moved onto the generic route (C26)")
        als = [d for d in seat_docs if d.get("kind") == "Service"
               and (d.get("metadata") or {}).get("namespace") == "default"
               and (d.get("spec") or {}).get("type") == "ExternalName"]
        if len(als) != 1:
            errs.append(f"C26-ALIAS {seat}: the element render carries {len(als)} "
                        f"default-namespace ExternalName Services, want exactly 1 "
                        f"(the generic route's backend)")

missing = REQUIRED_DELETE - seen_required
if missing:
    errs.append(f"DELETE-MISSING: no element rendered {sorted(missing)}")
print(";".join(errs) if errs else "t32-ok")
sys.exit(1 if errs else 0)
PY
      ); then fail "t32[C22 AC2/AC4/AC5; C26]: $out"; fi
      ok "t32[C22 AC2/AC4/AC5; C25; C26]: all eight seat elements render sentinel-free from their own custom-values blocks, every rendered ticket ExternalSecret carries target.deletionPolicy Delete wherever declared (the three named secrets required), no spec-level deletionPolicy survives tree-wide, both proxy seats' object sets carry the four moved objects, and the four front-door seats render zero chart Ingress with their default alias instead"
    fi
  fi
fi

# ---------------------------------------------------------------------------
# t33: one warpgate chart (C24 AC1/AC2/AC6 + task C)
# ---------------------------------------------------------------------------
if want t33; then
  # Task C: the three chart directories are gone with the merge.
  for d in warpgate-ns warpgate-approvals warpgate-token-proxy; do
    [ ! -d "charts/$d" ] \
      || fail "t33[C24 task C]: charts/$d still present — the consolidation deletes the directory"
  done
  # Task C: the three suites moved into the merged chart's tests dir as
  # role files (pytest-per-directory keeps working).
  for f in test_scaffold_surface.py test_approvals_surface.py test_token_proxy_render.py; do
    [ -f "charts/warpgate/tests/$f" ] \
      || fail "t33[C24 task C]: charts/warpgate/tests/$f missing — the retired suite's role file"
  done
  # AC2 + the class this chunk can create: every ticket seat's charts:
  # entry names a chart directory that exists (a seat pointing at a retired
  # path renders nothing and ArgoCD fails at sync). Cluster-wide seats are
  # exempt from the NO-ENTRY check: a chart deployed via charts/base's
  # charts: list (hivetools, reloader) is legitimately entry-less in
  # services/gpu/prod/values.yaml — adding one would mint a SECOND
  # Application fighting the cluster-wide one over the same objects. A gpu
  # entry that DOES exist is still path-graded wherever it sits.
  if ! out=$(python3 - "$GPU_VALS" <<'PY'
import sys, yaml
from pathlib import Path
d = yaml.safe_load(open(sys.argv[1])) or {}
base = yaml.safe_load(open("charts/base/values.yaml")) or {}
cluster_wide = set((base.get("charts") or {}).keys())
charts = d.get("charts") or {}
seats = "external-secrets-bitwarden warpgate-ns ntfy warpgate-approvals warpgate-admin warpgate-dev hivetools openbao warpgate-token-proxy-dev warpgate-token-proxy-admin".split()
errs = []
for s in seats:
    e = charts.get(s)
    if not isinstance(e, dict):
        if s not in cluster_wide:
            errs.append(f"NO-ENTRY: no charts.{s} entry")
        continue
    name = str(e.get("chart", s))
    if not Path(f"charts/{name}").is_dir():
        errs.append(f"DANGLING-SEAT: charts.{s} names charts/{name}, which does not exist")
print(";".join(errs) if errs else "seat-paths-ok")
sys.exit(1 if errs else 0)
PY
  ); then fail "t33[C24 AC2]: $out"; fi
  # The mechanism (D-S): the merged chart carries BOTH dependencies, and the
  # upstream warpgate OCI dep is switched by the condition the chunk names —
  # an approvals or proxy seat must not render a bastion.
  if ! out=$(python3 - <<'PY'
import sys, yaml
cy = yaml.safe_load(open("charts/warpgate/Chart.yaml")) or {}
deps = {d.get("name"): d for d in cy.get("dependencies") or []}
errs = []
if "app-template" not in deps:
    errs.append("DEPS: no app-template dependency on the merged chart")
w = deps.get("warpgate")
if w is None:
    errs.append("DEPS: no warpgate dependency on the merged chart")
elif w.get("condition") != "warpgateInstance.enabled":
    errs.append(f"CONDITION: warpgate dep condition {w.get('condition')!r}, want warpgateInstance.enabled")
print(";".join(errs) if errs else "mechanism-ok")
sys.exit(1 if errs else 0)
PY
  ); then fail "t33[C24 mechanism]: $out"; fi
  # AC6: no retired chart path survives in the graded trees. The suite dir
  # is excluded on the t31 precedent — this file carries the retired strings
  # as grep patterns and the sweep's tolerant chart list (both sides of the
  # merge read the same list); every other swept tree must be clean.
  hits=$(grep -rn 'charts/warpgate-ns\|charts/warpgate-approvals\|charts/warpgate-token-proxy' \
    charts/ services/ custom-values/ containers/ scripts/ tests/ 2>/dev/null \
    | grep -v "^$SUITE_DIR/" | grep -v "__pycache__" || true)
  [ -z "$hits" ] || fail "t33[C24 AC6]: a retired chart path survives outside dated history: $(head -10 <<<"$hits")"
  ok "t33[C24 AC1/AC2/AC6, task C]: retired dirs gone, role suites in place, every seat names a real chart, the two-dep + condition mechanism is in Chart.yaml, no retired path survives the graded trees"
fi

# ---------------------------------------------------------------------------
# t34: the eight templates' new home (C25 AC1/AC3, task A)
# ---------------------------------------------------------------------------
if want t34; then
  CT="charts/warpgate/templates"
  # AC1: the service side is empty — `ls services/gpu/prod/templates |
  # grep -E 'warpgate|mcp-ssh'` has no hits after the move.
  hits=$(ls services/gpu/prod/templates 2>/dev/null | grep -E 'warpgate|mcp-ssh' || true)
  [ -z "$hits" ] || fail "t34[C25 AC1]: services/gpu/prod/templates still carries: $hits"
  # Task A: the eight arrivals stand under the chart.
  for f in secret-warpgate-mcp-dev.yaml secret-warpgate-mcp-admin.yaml \
           configmap-warpgate-host-key-pub-dev.yaml configmap-warpgate-host-key-pub-admin.yaml \
           netpol-mcp-ssh-dev.yaml netpol-mcp-ssh-admin.yaml \
           netpol-mcp-ssh-dev-proxy.yaml netpol-mcp-ssh-admin-proxy.yaml; do
    [ -f "$CT/$f" ] || fail "t34[C25 task A]: $CT/$f missing (designed red until C25)"
  done
  # The sentinel home moved with the templates (D-P): the two MCP-key
  # sentinels live in their proxy seat blocks, not the gpu umbrella top
  # level.
  if ! out=$(python3 - "$GPU_VALS" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1])) or {}
errs = []
top = d.get("bitwardenIds") or {}
for path in ("dev", "admin"):
    key = f"{path}-warpgate-mcp-key"
    if key in top:
        errs.append(f"SENTINEL-HOME: the {key} sentinel still stands at the gpu umbrella top level — the moved template reads the seat block (D-P)")
    seat = f"warpgate-token-proxy-{path}"
    seat_ids = ((d.get(seat) or {}).get("bitwardenIds")) or {}
    if seat_ids.get(key) != "OVERRIDE_VIA_CUSTOM_VALUES":
        errs.append(f"SENTINEL-HOME: {seat}.bitwardenIds lacks the {key} sentinel (got {seat_ids.get(key)!r})")
print(";".join(errs) if errs else "sentinel-home-ok")
sys.exit(1 if errs else 0)
PY
  ); then fail "t34[C25 sentinel home]: $out"; fi
  # The leg migration grades through the shared sweep (its C25 section:
  # seat-block pairing, no top-level orphan, no duplicate).
  out=$(python3 "$WORK/sweep.py" "$GPU_VALS" "$GPU_CV" "$SEAT_KEYS") \
    || fail "t34 (C25 sweep): $out"
  ok "t34[C25 AC1/task A]: the service directory carries no warpgate|mcp-ssh file, the eight templates stand under charts/warpgate/templates, the two MCP-key sentinels live in their proxy seat blocks, and the sweep's C25 leg-migration section is green"
fi

# ---------------------------------------------------------------------------
# t35: the ssh alias pair (C27 AC1-AC3, task D) — the hub entry, the
# owning-cluster entry, the pairing equality against the C26 alias, both
# renders, and the repo-wide collision scan.
# ---------------------------------------------------------------------------
if want t35; then
  # Values arm (no helm): both entries + the collision scan — `ssh` sits
  # in exactly two subdomains rosters repo-wide (proxy-local's
  # proxy.subdomains and gpu's ingress.subdomains); nothing in
  # proxy-remote, gpu-ai or any other roster names it. The rosters are
  # lifted as indented text blocks, not whole-file loads: proxy-local's
  # values carry a duplicate YAML anchor (&port twice) that PyYAML
  # rejects while helm tolerates it.
  if ! out=$(python3 - <<'PY'
import sys
from pathlib import Path
import yaml

def lift_rosters(path):
    lines = Path(path).read_text().splitlines()
    out = []
    for i, l in enumerate(lines):
        s = l.strip()
        if not s or s.startswith("#") or not s.endswith("subdomains:"):
            continue
        indent = len(l) - len(l.lstrip())
        parent = ""
        for j in range(i - 1, -1, -1):
            m = lines[j]
            if not m.strip() or m.strip().startswith("#"):
                continue
            if (len(m) - len(m.lstrip())) < indent and m.rstrip().endswith(":"):
                parent = m.strip()[:-1]
                break
        block = []
        for j in range(i + 1, len(lines)):
            m = lines[j]
            if not m.strip() or m.strip().startswith("#"):
                continue
            if (len(m) - len(m.lstrip())) <= indent:
                break
            block.append(m)
        if not block:
            out.append((f"{parent}.subdomains", {}))
            continue
        base = min(len(m) - len(m.lstrip()) for m in block)
        out.append((f"{parent}.subdomains",
                    yaml.safe_load("\n".join(m[base:] for m in block)) or {}))
    return out

errs = []
pl_rosters = dict(lift_rosters("services/proxy-local/prod/values.yaml"))
gv = yaml.safe_load(open("services/gpu/prod/values.yaml")) or {}

hub = (pl_rosters.get("proxy.subdomains") or {}).get("ssh")
if not isinstance(hub, dict):
    errs.append("HUB-ENTRY: no proxy.subdomains.ssh entry in proxy-local (designed red until C27)")
else:
    if hub.get("target") != "gpu":
        errs.append(f"TARGET: hub target {hub.get('target')!r}, want gpu (the gpu cluster apex)")
    mws = str(hub.get("middlewares") or "")
    for need in ("kube-system-crowdsec@kubernetescrd", "user-allowlist-remote@file"):
        if need not in mws:
            errs.append(f"CHAIN: hub middlewares {mws!r} lack {need!r} (A-Q19)")
    if hub.get("ssoRedirectPath"):
        errs.append("SSO-HOP: hub entry carries ssoRedirectPath — A-Q19 rejects the hub SSO hop")
    if hub.get("loginSubDomain") != "login":
        errs.append(f"LOGIN-SUBDOMAIN: hub entry {hub.get('loginSubDomain')!r}, want 'login' (task A's shape)")
    if hub.get("clusterBase") or hub.get("service"):
        errs.append(f"HUB-SHAPE: hub entry carries clusterBase/service — the host is ssh.<domain> "
                    f"off the template-derived ssh-service backend (AC1)")

own = ((gv.get("ingress") or {}).get("subdomains") or {}).get("ssh")
if not isinstance(own, dict):
    errs.append("OWNER-ENTRY: no ingress.subdomains.ssh entry in gpu (designed red until C27)")
else:
    if own.get("clusterBase") is not True:
        errs.append(f"CLUSTERBASE: gpu entry {own.get('clusterBase')!r}, want true")
    if own.get("serviceName") != "ssh":
        errs.append(f"SERVICENAME: gpu entry {own.get('serviceName')!r}, want ssh (the public host)")
    if own.get("service") != "gpu-warpgate-admin":
        errs.append(f"SERVICE: gpu entry {own.get('service')!r}, want gpu-warpgate-admin (the C26 alias)")
    if own.get("port") != 8888:
        errs.append(f"PORT: gpu entry {own.get('port')!r}, want 8888 (the bastion pod's HTTP port)")

# Collision leg: every `subdomains:` roster under every services values
# file — `ssh` may sit in exactly the two ticket rosters.
found = []
for p in sorted(Path("services").glob("*/prod/values.yaml")):
    for label, doc in lift_rosters(p):
        if isinstance(doc, dict) and "ssh" in doc:
            found.append(f"{p}:{label}")
want_rosters = {"services/proxy-local/prod/values.yaml:proxy.subdomains",
                "services/gpu/prod/values.yaml:ingress.subdomains"}
if set(found) != want_rosters:
    errs.append(f"COLLISION: ssh sits in subdomains roster(s) {sorted(found)}, want exactly "
                f"the two ticket rosters {sorted(want_rosters)}")
print(";".join(errs) if errs else "ssh-pair-values-ok")
sys.exit(1 if errs else 0)
PY
  ); then fail "t35[C27 AC2/AC3, task A/B]: $out"; fi

  if require_helm t35; then
    # gpu umbrella render (no subchart deps): exactly two ssh Ingresses —
    # the mesh hop and the public host — both backends the C26 alias, and
    # the warpgate-admin LAN host unmoved (the alias adds a route).
    helm template gpu services/gpu/prod -f custom-values/gpu/prod-values.yaml \
      --set "domain=$DOMAIN" --set clusterName=gpu \
      >"$WORK/gpu-ssh.yaml" 2>"$WORK/gpu-ssh.err" \
      || fail "t35: helm template gpu failed: $(head -1 "$WORK/gpu-ssh.err")"
    if ! out=$(python3 - "$WORK/gpu-ssh.yaml" <<'PY'
import sys, yaml
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
errs = []
ssh = [d for d in docs if d.get("kind") == "Ingress"
       and any(r.get("host", "").startswith("ssh.") for r in (d.get("spec") or {}).get("rules") or [])]
hosts = sorted({r.get("host") for d in ssh for r in (d.get("spec") or {}).get("rules") or []})
if hosts != ["ssh.gpu.spencerslab.com", "ssh.spencerslab.com"]:
    errs.append(f"HOSTS: ssh Ingress hosts {hosts}, want the mesh hop + the public host")
for d in ssh:
    for r in (d.get("spec") or {}).get("rules") or []:
        for pth in (r.get("http") or {}).get("paths") or []:
            b = pth.get("backend", {}).get("service", {})
            if b.get("name") != "gpu-warpgate-admin" or b.get("port", {}).get("number") != 8888:
                errs.append(f"BACKEND: {r.get('host')} routes to {b!r}, want gpu-warpgate-admin:8888")
lan = [d for d in docs if d.get("kind") == "Ingress"
       and any(r.get("host") == "warpgate-admin.gpu.spencerslab.com"
               for r in (d.get("spec") or {}).get("rules") or [])]
if len(lan) != 1:
    errs.append(f"LAN-HOST: {len(lan)} Ingress(es) for the bastion LAN host, want 1 (unmoved)")
print(";".join(errs) if errs else "gpu-ssh-render-ok")
sys.exit(1 if errs else 0)
PY
    ); then fail "t35[C27 AC2/AC4]: $out"; fi
    # proxy-local render (subchart deps gated): the hub chain — ExternalName
    # hop to the gpu apex, the hub Ingress with the A-Q19 chain + external-dns
    # publication, the LAN route, and NO SSO callback Ingress.
    if ! ls services/proxy-local/prod/charts/*.tgz >/dev/null 2>&1; then
      skip "t35 proxy-local leg: subcharts missing (run: helm dependency update services/proxy-local/prod) — the values + gpu render legs already ran"
    else
      helm template proxy-local services/proxy-local/prod -f custom-values/proxy-local/prod-values.yaml \
        --set "domain=$DOMAIN" --set clusterName=hub \
        >"$WORK/pl-ssh.yaml" 2>"$WORK/pl-ssh.err" \
        || fail "t35: helm template proxy-local failed: $(head -1 "$WORK/pl-ssh.err")"
      if ! out=$(python3 - "$WORK/pl-ssh.yaml" <<'PY'
import sys, yaml
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
errs = []
svc = [d for d in docs if d.get("kind") == "Service"
       and (d.get("metadata") or {}).get("name") == "ssh-service"]
if len(svc) != 1:
    errs.append(f"SERVICE: {len(svc)} ssh-service ExternalName(s), want 1")
else:
    spec = svc[0]["spec"]
    if spec.get("externalName") != "gpu.spencerslab.com":
        errs.append(f"TARGET-CHAIN: externalName {spec.get('externalName')!r}, want gpu.spencerslab.com")
    ports = spec.get("ports") or []
    if len(ports) != 1 or ports[0].get("port") != 443:
        errs.append(f"PORT: ssh-service ports {ports!r}, want one on 443")
ings = [d for d in docs if d.get("kind") == "Ingress"
        and any(r.get("host", "").startswith("ssh.") for r in (d.get("spec") or {}).get("rules") or [])]
if len(ings) != 1:
    errs.append(f"INGRESS: {len(ings)} ssh Ingress(es), want 1 (an SSO callback would be a second)")
else:
    ing = ings[0]
    meta, ispec = ing["metadata"], ing["spec"]
    if [r.get("host") for r in ispec.get("rules") or []] != ["ssh.spencerslab.com"]:
        errs.append(f"HOST: hub Ingress hosts {[r.get('host') for r in ispec.get('rules') or []]}")
    ann = meta.get("annotations") or {}
    if ann.get("traefik.ingress.kubernetes.io/router.middlewares") != \
            "kube-system-crowdsec@kubernetescrd,user-allowlist-remote@file":
        errs.append(f"CHAIN: middleware annotation {ann.get('traefik.ingress.kubernetes.io/router.middlewares')!r}")
    if (meta.get("labels") or {}).get("external-dns") != "enabled":
        errs.append("DNS: the hub Ingress lacks the external-dns label")
    if ann.get("external-dns.alpha.kubernetes.io/target") != "proxy-remote.spencerslab.com":
        errs.append(f"DNS-TARGET: {ann.get('external-dns.alpha.kubernetes.io/target')!r}")
if any(d.get("kind") == "Ingress" and (d.get("metadata") or {}).get("name") == "ssh-sso-ingress"
       for d in docs):
    errs.append("SSO-CALLBACK: an ssh-sso-ingress renders — A-Q19 rejects the hub SSO hop")
routes = [d for d in docs if d.get("kind") == "IngressRoute"
          and (d.get("metadata") or {}).get("name") == "ssh-local-ingress"]
if len(routes) != 1:
    errs.append(f"LAN-ROUTE: {len(routes)} ssh-local-ingress IngressRoute(s), want 1")
print(";".join(errs) if errs else "pl-ssh-render-ok")
sys.exit(1 if errs else 0)
PY
      ); then fail "t35[C27 AC1]: $out"; fi
      ok "t35[C27 AC1-AC3]: the ssh pair is wired — hub chain on ssh.<domain> with external-dns + no SSO hop, gpu pair on the C26 alias, LAN host unmoved, ssh in exactly two rosters repo-wide"
    fi
  fi
fi

printf 'ad-252 warpgate surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1
