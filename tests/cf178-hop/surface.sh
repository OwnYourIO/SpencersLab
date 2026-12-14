#!/usr/bin/env bash
# cf-178 C03 — GitOps: make the radiance hop honest (peers.<lane>.models <->
# .proxy atomic, evidence-first, Helm-validated) (2026/2026-12-cf-178-feat-agent-
# context-checklists-reconcile-tuning, C03).
#
# Pins chunks/C03.md "## Tests" H1-H6 plus the DECISIONS D26 loader arm H7, and
# AC1-AC7. The defect (R2, live-verified):
# services/gpu/prod/values.yaml pointed a radiance hop's .proxy at the
# gpu-radiance-long-context Service while its .models still advertised
# qwen3.8-flash-next-radiance — the pod's engine validates the requested name
# (RADIANCE_SERVED_ID), so the advertised id can never resolve. The fix restores
# the repo's own honest-id law: a peer's models lists the id its engine actually
# serves. Evidence-file-first: each hop's evidence file is the single source for
# its shape and models_states is APPEND-ONLY history.
#
# [2026-12-07 cf-178 owner ruling D35, dated — WHICH HOP THIS SUITE PINS NOW]
# The C03 review (DECISIONS D32) found the pinned router (llama-swap
# unified-vulkan-266, internal/router/peer.go:177-185) gives a bare model id
# advertised by TWO peers no unqualified route at all, and ValidatePeerNamespace
# cannot see the pair (the FQNs differ) — so a duplicated provider validates,
# syncs clean and fails at request time. The owner retired `peers.radiance`; the
# honest id's sole provider is the lane-named hop `peers.radiance-long-context`.
# So H1/H2/H3 run on that survivor (same laws, same checkers, different key +
# its own evidence file), the append-only/history legs run on the retirement
# record `radiance-peers-expected.yaml`, and the retired key's ABSENCE plus the
# sole-provider fact are pinned by H3. Cross-peer uniqueness fleet-wide is the
# chart render layer's job (charts/llama-swap/tests/test_peer_uniqueness.py,
# DECISIONS D36) — deliberately not duplicated as a bash arm here.
#
# No network, no cluster, no provider call anywhere: every arm parses the YAML /
# evidence / golden files statically (R2's own proof method, run offline). The
# live /v1/models re-probe and the ArgoCD sync are OWNER legs (this run is
# -local); nothing here claims the route works — only that the tree is honest.
#
# Red posture: all eight arms are HOLD arms now that C03 landed (values, evidence
# and golden carry the served id together): each is green today and red the moment
# its invariant breaks — the false-red trap H0 guards, the honest-id equality H1,
# the evidence conformance and append-only history H2, the loader's split law
# (allowed == union, present tense == one served id) H7, the golden/values lockstep
# H3 mid-edit, the retired-claim sweep H4 against re-legitimising, the catalog
# presence H5 (C03 must never touch the hand-managed file), the disjoint-surface
# freeze H6 for the whole ticket.
#
# AC trace: H0[C03 Notes/plan Commands prerequisite encoded] H1[AC1 honest-id
# equality resolved mechanically] H2[AC2 evidence conformance + append-only
# models_states] H3[AC3/AC4 golden <-> values locality for the pinned hop + the
# cf-178 D35 retired-key absence and sole provider]
# H4[AC5 no bare echo-only claim outside a dated superseded/record bracket]
# H5[C03->C04 contract: both ids stay declared in the catalog] H6[AC7 disjoint
# surfaces byte-unchanged vs the branch base] H7[DECISIONS D26 loader amendment +
# D35 retirement: models_allowed is the union of models_states, the hop's current
# models must equal the one served id, the retirement record must carry its
# marker, and a re-added or provider-less honest id is refused].
#
# Usage:
#   bash tests/cf178-hop/surface.sh            # H0..H7
#   bash tests/cf178-hop/surface.sh H1 H2      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

VALUES="services/gpu/prod/values.yaml"
EVIDENCE="charts/llama-swap/tests/evidence/radiance-peers-expected.yaml"
GOLDEN="charts/llama-swap/tests/golden/gpu.config.yaml"
CATALOG=".opencode/opencode.jsonc"
SERVED="qwen3.8-flash-next-radiance-long-context"
PUBLIC="qwen3.8-flash-next-radiance"
# The hop this suite pins since cf-178 D35, and the key that must stay absent.
HOP="radiance-long-context"
RETIRED="radiance"
HOP_EVIDENCE="charts/llama-swap/tests/evidence/radiance-long-context-peers-expected.yaml"
# [2026-12-13 cf-205 C13 era note, agent-test — WHICH FORK POINT THE FREEZE GRADES FROM]
# H6's question is "did THIS TICKET move a protected byte?", so the base is the newest
# main commit the branch already carries. `git merge-base main HEAD` answers that only
# while the local main ref is current; between the owner's sync legs it drifts (this
# worktree held main at 8a8a846b7 while the branch carried origin/main fa69a2db9), and a
# stale base reads main's own release-lane work — charts/radiance/Chart.yaml 2026.12.40
# → 2026.12.41, minted on main by build-charts.yaml's per-object credit lane — as a
# ticket move. That false red is what the C12 wave handed forward as "Chart.yaml drift"
# (chunks/C12.md review notes, chunks/C13.md Tests-7 disposition (b)); the drift healed
# itself at the fork point and no era admit is owed for it. origin/main's merge-base IS
# the fork point by definition, so it is the preferred read; local main answers when the
# remote-tracking ref is absent or sits behind. CHUNK_BASE overrides both, unchanged.
if [ -n "${CHUNK_BASE:-}" ]; then
  BASE="$CHUNK_BASE"
else
  _base_local=$(git merge-base main HEAD 2>/dev/null || true)
  _base_origin=$(git merge-base origin/main HEAD 2>/dev/null || true)
  if [ -n "$_base_origin" ] \
     && { [ -z "$_base_local" ] || git merge-base --is-ancestor "$_base_local" "$_base_origin"; }; then
    BASE="$_base_origin"
  else
    BASE="${_base_local:-$_base_origin}"
  fi
fi
[ -n "$BASE" ] || { echo "harness: no fork point (neither main nor origin/main resolves against HEAD) — pass CHUNK_BASE" >&2; exit 2; }

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf178-hop-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 0 1 2 3 4 5 6 7; do WANT["h$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^h[0-7]$ ]] || fail "unknown check id '$a' (expected H0..H7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# H1 checker: resolve proxy host -> serviceName prefix -> charts: release ->
# RADIANCE_SERVED_ID (all parsed; the values file's own app-name law), then
# assert models == [served]. Runs identically against a mutant values copy and
# against any hop key it is handed, so the cf-178 D35 re-aim from the retired
# `radiance` hop onto its survivor changed the arguments, not the law.
cat >"$TMP/h1.py" <<'PY'
import re, sys, yaml

def service_name():
    for line in open("services/gpu/prod/templates/appset.yaml", encoding="utf8"):
        m = re.match(r"^\s*-\s+serviceName:\s*(\S+)\s*$", line)
        if m:
            return m.group(1)
    raise AssertionError("no serviceName row parsed from the gpu appset template")

def find_env(node, name):
    if isinstance(node, dict):
        if node.get("name") == name:
            return node.get("value")
        for v in node.values():
            r = find_env(v, name)
            if r is not None:
                return r
    elif isinstance(node, list):
        for v in node:
            r = find_env(v, name)
            if r is not None:
                return r
    return None

d = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
peers = d["llama-swap"]["config"]["peers"]
key = sys.argv[2]
assert key in peers, f"peers.{key} is not rendered — the hop this arm pins is gone (peers: {sorted(peers)})"
hop = peers[key]
# cluster DNS: the FIRST label of the proxy host is the Service name
host = re.match(r"https?://([A-Za-z0-9-]+)(?:\.[^\s/:]+)?(?::\d+)?", hop["proxy"]).group(1)
svc = service_name()
assert host.startswith(svc + "-"), f"proxy host {host} lacks the {svc}- serviceName prefix"
release = host[len(svc) + 1:]
assert release in d["charts"], f"release {release!r} addressed by the proxy is not in the charts: section"
served = find_env(d[release], "RADIANCE_SERVED_ID")
assert served, f"no RADIANCE_SERVED_ID env under the {release} release subtree"
assert hop["models"] == [served], f'peers.{key}.models {hop["models"]} != [{served}] served by {release}'
print(f"h1-ok peer={key} release={release} served={served}")
PY

# H2 checker: evidence conformance against a given values path. LEG tags are
# asserted by the plant controls below (each plant must trip its own leg), so the
# check ORDER is load-bearing: append-only and history-first guard the retirement
# record's shape, then the union laws, then the two laws over what the LIVE hop
# advertises today.
cat >"$TMP/h2.py" <<'PY'
import sys, yaml

vals, hop_ev_path, rec_ev_path, key = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
d = yaml.safe_load(open(vals, encoding="utf8"))
peers = d["llama-swap"]["config"]["peers"]
assert key in peers, f"LEG hop-present: peers.{key} is not rendered (peers: {sorted(peers)})"
hop = peers[key]
models = list(hop["models"])

# The retirement record: peers.radiance's append-only chain. History legs live
# here because this hop's id CHANGED once and was then retired — the lane files
# have single-state chains and cannot show an append.
rec = yaml.safe_load(open(rec_ev_path, encoding="utf8"))["radiance"]
rstates = [list(s) for s in rec["models_states"]]
assert len(rstates) >= 2, (
    f"LEG append-only: the retirement record's models_states has {len(rstates)} entries — C03 APPENDS "
    "a state; replacing instead of appending is the contract violation the parity suite cannot see and "
    "this arm can")
assert rstates[0] == ["qwen3.8-flash-next-radiance"], (
    f"LEG history-first: the record's FIRST historical state was rewritten: {rstates[0]}")
runion = []
for ids in rstates:
    runion += [mid for mid in ids if mid not in runion]
assert sorted(rec["models_allowed"]) == sorted(runion), (
    f"LEG union: record models_allowed {rec['models_allowed']} is not the union of models_states "
    f"{runion} — the field lists the ids ever legitimately served (cf-178 D26), so an entry with no "
    "state is a phantom allowance and a dropped state id re-pegs history as unserved")

# The live hop's own file (D13 per-key single source).
ev = yaml.safe_load(open(hop_ev_path, encoding="utf8"))[key]
states = [list(s) for s in ev["models_states"]]
assert states, f"LEG lane-states: peers.{key} evidence carries no models_states chain"
lunion = []
for ids in states:
    lunion += [mid for mid in ids if mid not in lunion]
assert sorted(ev["models_allowed"]) == sorted(lunion), (
    f"LEG union: peers.{key} evidence models_allowed {ev['models_allowed']} is not the union of its "
    f"models_states {lunion} (cf-178 D26)")
assert len(ev["models_must_include"]) == 1, (
    f"LEG present-tense: the evidence's models_must_include {ev['models_must_include']} names more "
    "than one id — one hop serves one id")
assert models == list(ev["models_must_include"]), (
    f"LEG present-tense: values models {models} != the evidenced present-tense list "
    f"{ev['models_must_include']} — exactly the one served id: a subset is a stale hop, a union is "
    "the two-id row cf-178 ruling 4 closed, and a historical state never licenses the hop")
assert sorted(models) in states, (
    f"LEG wave: sorted(values models) {sorted(models)} equals no sanctioned models_states entry {states}")
assert set(models) <= set(ev["models_allowed"]), (
    f"LEG allowed-subset: values models {models} outside models_allowed {ev['models_allowed']}")
print("h2-ok")
PY

# H3 checker: golden <-> values lockstep for the pinned hop, plus the cf-178 D35
# topology (the retired key absent on BOTH sides, the honest id advertised by
# exactly one peer on both sides). Full render parity belongs to
# test_config_parity.py; this catches a one-field golden edit and a one-sided
# re-add of the retired hop.
cat >"$TMP/h3.py" <<'PY'
import sys, yaml

vals, gold, key, retired, served = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
vp = yaml.safe_load(open(vals, encoding="utf8"))["llama-swap"]["config"]["peers"]
gp = yaml.safe_load(open(gold, encoding="utf8"))["peers"]
for side, peers in (("values", vp), ("golden", gp)):
    assert retired not in peers, (
        f"LEG retired-absent: peers.{retired} is back in {side} — retired by cf-178 owner ruling D35; "
        f"a second peer advertising {served} leaves that id with NO unqualified route "
        "(internal/router/peer.go:177-185 at the pinned build)")
    providers = [n for n, h in peers.items() if served in (h.get("models") or [])]
    assert providers == [key], (
        f"LEG sole-provider: {served} is advertised by {providers} in {side}, want exactly [{key}] — "
        "zero providers routes nothing and two providers route nothing (cf-178 D32/D35)")
hop, gh = vp[key], gp[key]
assert gh["models"] == hop["models"], f"golden models {gh['models']} != values {hop['models']} — the paired golden byte re-captures in the same round (TEST_SPEC §1)"
assert gh["proxy"] == hop["proxy"], f"golden proxy {gh['proxy']} != values {hop['proxy']}"
assert gh.get("timeouts") == hop.get("timeouts"), f"golden timeouts {gh.get('timeouts')} != values {hop.get('timeouts')}"
assert gh.get("filters") == hop.get("filters"), f"golden filters {gh.get('filters')} != values {hop.get('filters')}"
print("h3-ok")
PY

# --- H0: the Helm-validation prerequisite (plan Commands / C03 Notes) -----------------
# Without the vendored dependency the charts/llama-swap pytest suite reports
# ~134 FALSE failures (521 passed / 9 skipped is the real baseline). Encoding
# the prerequisite here turns "the chart lane looks broken" into a named
# one-command fix instead of a drift investigation — a later run must never
# read that mass-fail as chart drift. File-existence only, no helm invocation.
if want h0; then
  if ! ls charts/llama-swap/charts/*.tgz >/dev/null 2>&1; then
    fail "H0[prerequisite]: charts/llama-swap/charts/ carries no vendored dependency tgz — run \`helm dependency update charts/llama-swap\` in THIS checkout before any pytest there (the vendored charts/ is gitignored; without it the suite mass-fails ~134 arms that are NOT chart drift). Helm itself lives at ~/.local/bin (export PATH=\$HOME/.local/bin:\$PATH for the helm-guarded legs)."
  fi
  grep -q 'helm dependency update charts/llama-swap' charts/llama-swap/tests/TEST_SPEC.md \
    || fail "H0[prerequisite]: TEST_SPEC.md no longer carries the helm-dependency-update reproduction line — the trap note must stay beside the suite it protects"
  ok "H0[prerequisite]: the vendored dependency is present and TEST_SPEC names the prerequisite (a mass-fail chart run is checkout state, never chart drift)"
fi

# --- H1: honest-id equality, resolved mechanically (AC1) -----------------------------
if want h1; then
  python3 "$TMP/h1.py" "$VALUES" "$HOP" \
    || fail "H1[AC1]: peers.$HOP.models does not equal the RADIANCE_SERVED_ID of the release its proxy targets (the honest-id law: a peer advertises exactly what its engine serves; resolution: proxy host -> serviceName+release -> RADIANCE_SERVED_ID env, parsed not grepped. cf-178 D35 moved this arm from the retired \`radiance\` hop onto its surviving provider — the law is unchanged)"
  # Mutant control 1: the public-id shape (the original R2 defect) through the
  # SAME checker must be rejected.
  python3 - "$VALUES" "$TMP/h1-public.yaml" "$HOP" "$PUBLIC" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
d["llama-swap"]["config"]["peers"][sys.argv[3]]["models"] = [sys.argv[4]]
yaml.safe_dump(d, open(sys.argv[2], "w"))
PY
  python3 "$TMP/h1.py" "$TMP/h1-public.yaml" "$HOP" >/dev/null 2>&1 \
    && fail "H1 control: reverting models to the public id still passes the checker — the equality is vacuous"
  # Mutant control 2: the D28/D35-era shape — the hop keeps its honest id but its
  # proxy is re-pointed at another lane, so mechanical resolution now names a
  # DIFFERENT served id. Proves the arm follows the proxy rather than matching a
  # literal id list.
  python3 - "$VALUES" "$TMP/h1-repoint.yaml" "$HOP" <<'PY'
import sys, yaml
d = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
hop = d["llama-swap"]["config"]["peers"][sys.argv[3]]
hop["proxy"] = "http://gpu-radiance-i4r.default.svc.cluster.local:8000"
yaml.safe_dump(d, open(sys.argv[2], "w"))
back = yaml.safe_load(open(sys.argv[2], encoding="utf8"))
assert back["llama-swap"]["config"]["peers"][sys.argv[3]]["proxy"].endswith("gpu-radiance-i4r.default.svc.cluster.local:8000") \
    or "gpu-radiance-i4r" in back["llama-swap"]["config"]["peers"][sys.argv[3]]["proxy"], "plant did not land"
PY
  python3 "$TMP/h1.py" "$TMP/h1-repoint.yaml" "$HOP" >/dev/null 2>&1 \
    && fail "H1 control: a hop advertising the long-context id behind the i4r lane's proxy still passes — the arm does not follow the proxy"
  ok "H1[AC1]: peers.$HOP.models == [the served id of the release its proxy addresses] (public-id revert and proxy-repoint both caught by the same checker)"
fi

# --- H2: evidence conformance + append-only history (AC2) + the D26 laws ---------------
if want h2; then
  rc=0; python3 "$TMP/h2.py" "$VALUES" "$HOP_EVIDENCE" "$EVIDENCE" "$HOP" || rc=$?
  if [ "$rc" -ne 0 ]; then
    fail "H2[AC2]: the values hop and its evidence file do not conform (models_must_include is the present-tense served id [$SERVED], models_allowed is the UNION of models_states, and the retirement record $EVIDENCE keeps the appended [$SERVED] state beside the historical [$PUBLIC] one — the file's own law is 'conform values to evidence, never the reverse', and models_states is append-only history)"
  fi
  # h2_control NAME VALUES HOP_EV REC_EV LEG — a mutant pair must be REJECTED, and
  # by the leg its plant targets: a control that trips some other leg proves nothing
  # about the law it was written for (the cf178-checklist-law M1 lesson).
  h2_control() {
    local name="$1" v="$2" e="$3" r="$4" leg="$5" out rc=0
    out=$(python3 "$TMP/h2.py" "$v" "$e" "$r" "$HOP" 2>&1) || rc=$?
    [ "$rc" -ne 0 ] || fail "H2 control: $name still passes the conformance checker — that leg is vacuous"
    printf '%s' "$out" | grep -q "LEG $leg" \
      || { printf '%s\n' "$out" >&2; fail "H2 control: $name was rejected for the wrong reason (want LEG $leg) — the plant no longer isolates its leg"; }
    ok "H2 control: $name rejected, naming LEG $leg"
  }
  # Plants: YAML-mutated COPIES, mutated and land-asserted SEMANTICALLY (a moved
  # comment or re-indent must never be able to un-arm a control the way a textual
  # anchor can), then handed to the same checker the live arm ran.
  python3 - "$EVIDENCE" "$HOP_EVIDENCE" "$TMP" <<'PY' || fail "H2 plants: a models_states/models_allowed shape moved — the controls cannot be built honestly (details above)"
import sys
from pathlib import Path

import yaml

rec, lane, tmp = sys.argv[1], sys.argv[2], Path(sys.argv[3])
PUB = "qwen3.8-flash-next-radiance"
SRV = PUB + "-long-context"


def plant_rec(name, states, allowed):
    doc = yaml.safe_load(open(rec, encoding="utf8"))
    doc["radiance"]["models_states"] = states
    doc["radiance"]["models_allowed"] = allowed
    # Land-assert: the mutant must hold the shape the control targets, or the
    # rejection below would prove nothing about that leg.
    assert doc["radiance"]["models_states"] == states and doc["radiance"]["models_allowed"] == allowed, name
    yaml.safe_dump(doc, open(tmp / name, "w", encoding="utf8"), sort_keys=True)


# Collapse: the appended state substituted for history instead of joining it.
plant_rec("h2-collapse.yaml", [[PUB]], [PUB, SRV])
# Union breach: the retired id dropped from models_allowed, history left in place.
plant_rec("h2-nounion.yaml", [[PUB], [SRV]], [SRV])
# History rewritten in place: both states name the served id.
plant_rec("h2-history.yaml", [[SRV], [SRV]], [PUB, SRV])


def plant_lane(name, mutate):
    doc = yaml.safe_load(open(lane, encoding="utf8"))
    before = yaml.safe_dump(doc, sort_keys=True)
    mutate(doc)
    assert yaml.safe_dump(doc, sort_keys=True) != before, f"{name}: the plant changed nothing — the anchor moved"
    yaml.safe_dump(doc, open(tmp / name, "w", encoding="utf8"), sort_keys=True)


def lane_two_id_present(doc):
    doc["radiance-long-context"]["models_must_include"] = [PUB, SRV]
    doc["radiance-long-context"]["models_states"] = [[PUB], [PUB, SRV]]
    doc["radiance-long-context"]["models_allowed"] = [PUB, SRV]


plant_lane("h2-lane-two-id.yaml", lane_two_id_present)
PY
  h2_control "record models_states collapsed to one entry" "$VALUES" "$HOP_EVIDENCE" "$TMP/h2-collapse.yaml" append-only
  h2_control "record models_allowed narrowed to the present id" "$VALUES" "$HOP_EVIDENCE" "$TMP/h2-nounion.yaml" union
  h2_control "record first models_states entry rewritten" "$VALUES" "$HOP_EVIDENCE" "$TMP/h2-history.yaml" history-first
  # Plant 4: the lane file rewritten so its present tense is a two-id row — the
  # exact shape cf-178 ruling 4 / D26 closed. The values hop is untouched, so a
  # checker that only compared hop-vs-union would still pass it.
  h2_control "lane evidence present tense widened to two ids" "$VALUES" "$TMP/h2-lane-two-id.yaml" "$EVIDENCE" present-tense
  # Plant 5: the hop advertising the retired+served union (the D26 negative).
  python3 - "$VALUES" "$TMP/h2-union-hop.yaml" "$HOP" "$PUBLIC" "$SERVED" <<'PY' || fail "H2 plant 5: the values hop moved shape — the two-id control cannot be built"
import sys, yaml
d = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
d["llama-swap"]["config"]["peers"][sys.argv[3]]["models"] = [sys.argv[4], sys.argv[5]]
yaml.safe_dump(d, open(sys.argv[2], "w", encoding="utf8"))
back = yaml.safe_load(open(sys.argv[2], encoding="utf8"))
assert back["llama-swap"]["config"]["peers"][sys.argv[3]]["models"] == [sys.argv[4], sys.argv[5]], "plant did not land"
PY
  h2_control "hop advertising the retired+served union" "$TMP/h2-union-hop.yaml" "$HOP_EVIDENCE" "$EVIDENCE" present-tense
  # Plant 6: the hop advertising the retired id alone — history read as present.
  python3 - "$VALUES" "$TMP/h2-retired-hop.yaml" "$HOP" "$PUBLIC" <<'PY' || fail "H2 plant 6: the values hop moved shape — the retired-id control cannot be built"
import sys, yaml
d = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
d["llama-swap"]["config"]["peers"][sys.argv[3]]["models"] = [sys.argv[4]]
yaml.safe_dump(d, open(sys.argv[2], "w", encoding="utf8"))
back = yaml.safe_load(open(sys.argv[2], encoding="utf8"))
assert back["llama-swap"]["config"]["peers"][sys.argv[3]]["models"] == [sys.argv[4]], "plant did not land"
PY
  h2_control "hop advertising the retired id alone" "$TMP/h2-retired-hop.yaml" "$HOP_EVIDENCE" "$EVIDENCE" present-tense
  ok "H2[AC2]: present tense == models_must_include (one id); allowed == union of states on the live hop AND the retirement record; values equals a sanctioned state; record keeps >= 2 states with the historical first entry intact (six plant controls each rejected by their own leg)"
fi

# --- H3: golden <-> values locality for the hop (AC3/AC4 gate) + D35 topology ---------
if want h3; then
  python3 "$TMP/h3.py" "$VALUES" "$GOLDEN" "$HOP" "$RETIRED" "$SERVED" \
    || fail "H3[AC3/AC4]: the golden gpu.config.yaml is out of lockstep with the values hop, or the cf-178 D35 topology moved (green HOLD today; catches a mid-edit state where only ONE side moved — a hand-edited golden or a forgotten re-capture — and a one-sided re-add of the retired peers.$RETIRED hop)"
  # Control 1: a golden copy with models advanced but proxy left stale — the
  # exact partial edit — must be caught by the same checker.
  python3 - "$VALUES" "$GOLDEN" "$TMP/h3-partial.yaml" "$HOP" <<'PY'
import sys, yaml, copy
d = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
hop = d["llama-swap"]["config"]["peers"][sys.argv[4]]
g2 = copy.deepcopy(yaml.safe_load(open(sys.argv[2], encoding="utf8")))
g2["peers"][sys.argv[4]]["models"] = ["qwen3.8-flash-next-radiance-tp1"]
g2["peers"][sys.argv[4]]["proxy"] = "http://gpu-radiance-i4r.default.svc.cluster.local:8000"
assert hop["models"] != g2["peers"][sys.argv[4]]["models"], "plant is a no-op — the hop already holds it"
yaml.safe_dump(g2, open(sys.argv[3], "w"))
PY
  python3 "$TMP/h3.py" "$VALUES" "$TMP/h3-partial.yaml" "$HOP" "$RETIRED" "$SERVED" >/dev/null 2>&1 \
    && fail "H3 control: a golden with models changed but proxy stale passes — the locality arm is vacuous"
  # Control 2: the retired hop re-added to the VALUES side only (the one-sided
  # shape a dev commit would make) — must be refused, naming the retirement leg.
  python3 - "$VALUES" "$TMP/h3-values-readd.yaml" "$HOP" "$RETIRED" <<'PY' || fail "H3 plant 2: the values peers moved shape — the re-add control cannot be built"
import sys, yaml, copy
d = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
peers = d["llama-swap"]["config"]["peers"]
assert sys.argv[4] not in peers, "the retired hop is already present — this control is obsolete"
peers[sys.argv[4]] = copy.deepcopy(peers[sys.argv[3]])
back = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
yaml.safe_dump(d, open(sys.argv[2], "w", encoding="utf8"))
assert sys.argv[4] in yaml.safe_load(open(sys.argv[2], encoding="utf8"))["llama-swap"]["config"]["peers"], "plant did not land"
PY
  out=$(python3 "$TMP/h3.py" "$TMP/h3-values-readd.yaml" "$GOLDEN" "$HOP" "$RETIRED" "$SERVED" 2>&1) \
    && fail "H3 control: re-adding peers.$RETIRED to the values side still passes — the D35 absence leg is vacuous"
  printf '%s' "$out" | grep -q "LEG retired-absent" \
    || { printf '%s\n' "$out" >&2; fail "H3 control: the values re-add was rejected for the wrong reason (want LEG retired-absent)"; }
  ok "H3 control: a one-sided re-add of the retired peers.$RETIRED hop is refused, naming LEG retired-absent"
  # Control 3: the honest id's provider REMOVED (zero providers) — the mirror of
  # the duplicate the ruling retired.
  python3 - "$VALUES" "$TMP/h3-orphan.yaml" "$HOP" <<'PY' || fail "H3 plant 3: the values peers moved shape — the orphan control cannot be built"
import sys, yaml
d = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
del d["llama-swap"]["config"]["peers"][sys.argv[3]]
yaml.safe_dump(d, open(sys.argv[2], "w", encoding="utf8"))
assert sys.argv[3] not in yaml.safe_load(open(sys.argv[2], encoding="utf8"))["llama-swap"]["config"]["peers"], "plant did not land"
PY
  out=$(python3 "$TMP/h3.py" "$TMP/h3-orphan.yaml" "$GOLDEN" "$HOP" "$RETIRED" "$SERVED" 2>&1) \
    && fail "H3 control: dropping the honest id's only provider still passes — the sole-provider leg is vacuous"
  printf '%s' "$out" | grep -q "LEG sole-provider" \
    || { printf '%s\n' "$out" >&2; fail "H3 control: the orphan was rejected for the wrong reason (want LEG sole-provider)"; }
  ok "H3 control: removing the honest id's sole provider is refused, naming LEG sole-provider"
  ok "H3[AC3/AC4]: golden peers.$HOP models+proxy+timeouts+filters equal the values hop, peers.$RETIRED is absent on both sides and $SERVED has exactly one provider (partial-edit, re-add and orphan controls each caught)"
fi

# --- H4: retired echo-only claim sweep (AC5) --------------------------------------------
cat >"$TMP/h4.py" <<'PY'
import re, sys
# The falsified premise (R2: the engine CHECKS the requested name) may survive
# only inside a dated history bracket marked superseded/record — the D28
# bracket precedent C03 follows. A bare present-tense claim anywhere else
# re-asserts the lie that killed the route across two repoints.
for path in sys.argv[1:]:
    text = open(path, encoding="utf8").read()
    for m in re.finditer(r"echo[\s#>*`\-]{0,4}only", text, re.I):
        start = text.rfind("[20", 0, m.start())
        end = text.find("]", m.end())
        bracket = text[start:end] if 0 <= start < end else ""
        if not (bracket and re.search(r"20\d\d-\d\d-\d\d", bracket)
                and re.search(r"(?i)superseded|record", bracket)):
            line = text.count("\n", 0, m.start()) + 1
            print(f"{path}:{line}: echo-only claim outside a dated superseded/record bracket (context {bracket[:90]!r})")
            sys.exit(1)
print("h4-ok")
PY
if want h4; then
  python3 "$TMP/h4.py" "$VALUES" "$EVIDENCE" \
    || fail "H4[AC5]: an ECHO-ONLY assertion survives outside a dated superseded-history bracket (green HOLD today inside the dated D35 brackets; C03's rewrite must keep every survivor bracketed-dated-marked and put the honest-id rule in the live text)"
  # Control: plant a bare (unbracketed) claim — the sweep must bite.
  cp "$EVIDENCE" "$TMP/h4-plant.yaml"
  printf '# the engine treats the request model field as echo-only\n' >>"$TMP/h4-plant.yaml"
  python3 "$TMP/h4.py" "$TMP/h4-plant.yaml" >/dev/null 2>&1 \
    && fail "H4 control: a planted bare echo-only line escapes the sweep — vacuous"
  ok "H4[AC5]: no bare echo-only claim outside a dated superseded/record bracket (planted-sentence control caught)"
fi

# --- H5: C03 -> C04 contract: both ids stay declared in the catalog ---------------------
# .opencode/opencode.jsonc is hand-managed and C03 never edits it. The alias
# table C04 builds and the loud-refusal design both need the two rows: the
# served id (alias winner resolves) and the retired public id (so the retired
# route fails loudly at the router, not mysteriously at the client).
if want h5; then
  rc=0
  node -e '
    const fs = require("fs");
    const o = eval("(" + fs.readFileSync(process.argv[1], "utf8") + ")");
    const provs = o.providerMetas || o.providers;
    const m = provs["gpu-ai"].models;
    const missing = process.argv.slice(2).filter(k => !m[k]);
    if (missing.length) { console.log("missing gpu-ai catalog rows: " + missing.join(", ")); process.exit(1); }
    console.log("h5-ok");
  ' "$CATALOG" "$SERVED" "$PUBLIC" >"$TMP/h5.log" 2>&1 || rc=$?
  if [ "$rc" -ne 0 ]; then
    cat "$TMP/h5.log" >&2 || true
    fail "H5[C03->C04]: the gpu-ai catalog no longer declares both $SERVED and $PUBLIC (JSONC evaluated as an object literal, the M3 method) — both stay declared; a chunk that touched this hand-managed file broke the contract"
  fi
  ok "H5[C03->C04]: .opencode/opencode.jsonc declares both the served long-context id and the retired public id under providers.gpu-ai"
fi

# --- H6: disjoint-surface freeze for the whole ticket (AC7) ------------------------------
# Per-chunk diff attribution is the scope gates' job (gate t14 / agents-md c7 /
# rulesync c8, run with CHUNK_BASE by the coord). What belongs in C03's own
# suite is the invariant that stays true ticket-long: the files C03 must not
# touch — and that no other cf-178 chunk owns either — are byte-unchanged vs
# the branch base. .agents/loops/** and .rulesync/** are deliberately absent
# here: C07 and C02/C04/C05 own legitimate edits there.
if want h6; then
  protected=(
    "charts/radiance"
    "services/gpu-ai"
    ".opencode/opencode.jsonc"
    "charts/llama-swap/values.yaml"
    "charts/llama-swap/templates"
    "charts/llama-swap/tests/golden/gpu-ai.config.yaml"
    "charts/llama-swap/tests/evidence/radiance-long-context-peers-expected.yaml"
    "charts/llama-swap/tests/evidence/radiance-i4r-peers-expected.yaml"
  )
  # ONE admitted path inside the charts/radiance freeze, named file for file:
  # that chart's own suite READS the retired hop's evidence file — its anchor is
  # charts/radiance/tests/radiance_testlib.py:66 RAD_PEERS_EVIDENCE, which points
  # at charts/llama-swap/tests/evidence/radiance-peers-expected.yaml (do not
  # confuse it with the llama-swap chart's own RADIANCE_PEERS_EVIDENCE in
  # charts/llama-swap/tests/llama_swap_testlib.py, the loader that validates the
  # same file) — so ruling 4's RE-PIN forces a re-pin of its served-id arm.
  # The leg below still freezes every other byte under charts/radiance, so the
  # admit is one file wide, not a directory exemption.
  admitted="charts/radiance/tests/test_peers_stability.py"
  # cf-205 C12 era admit (2026-12-13, agent-test; chunks/C12.md Tests-5, owner rulings
  # D-P39/D-P41 + D-P43): the SERVE-side reconfigs (flash-TP1 524288 via yarn:2,
  # q435-TP2 native 1M) move the radiance suite's per-lane ctx/rope authorities —
  # NINE named test-era files, admitted file-by-file per the named-file precedent
  # above, never a directory exemption. The C12 wave admitted six of its own nine
  # era files (9f34e63f1); the C13 wave adds the three its notes missed — the moves
  # leg named them and the review's minor routed them here (chunks/C12.md review
  # notes, chunks/C13.md Tests-7). A tenth file or any other protected byte still
  # reddens both legs below; the era list's paths are existence-checked too.
  admitted_c12="charts/radiance/tests/radiance_testlib.py charts/radiance/tests/receipt_gate.py charts/radiance/tests/test_receipt_gate.py charts/radiance/tests/test_rope_channel.py charts/radiance/tests/test_resting_lanes.py charts/radiance/tests/test_catalog_family.py charts/radiance/tests/test_c03_generic_shell.py charts/radiance/tests/test_lane_prose_authority.py charts/radiance/tests/test_tp2_variants.py"
  admitted_re="^(charts/radiance/tests/test_peers_stability\\.py|charts/radiance/tests/radiance_testlib\\.py|charts/radiance/tests/receipt_gate\\.py|charts/radiance/tests/test_receipt_gate\\.py|charts/radiance/tests/test_rope_channel\\.py|charts/radiance/tests/test_resting_lanes\\.py|charts/radiance/tests/test_catalog_family\\.py|charts/radiance/tests/test_c03_generic_shell\\.py|charts/radiance/tests/test_lane_prose_authority\\.py|charts/radiance/tests/test_tp2_variants\\.py)$"
  # cf-179 C04 era admit (2026-12-10, agent-test, routed from C05's
  # validation_at_fault; precedent: the cf-159 C28 comment-only pin in
  # tests/agent-board-coord/agents-md.sh). The catalog is the alias front's
  # second surface: C04 (21e852ad4, reviewed+APPROVED, 76 insertions / 0
  # deletions) added the ten route:* alias rows and the {env:GPU_AI_API_KEY}
  # interpolation under D16's additive law. AM-15 (2026-12-10) adds the
  # SECOND era class: the owner-ruled gpu-ai-mcp remote-provider block
  # (68e21fe44, LiteLLM built-in MCP gateway wired client-side per the
  # owner's 2026-12-10 Deployment ruling) and records the BASE MOVE — the
  # owner-ruled rebase onto origin/main c31bcd99b makes that the branch base
  # (main #213's q435-tp2 files legitimately ride the base now; the
  # pre-rebase override 8555ec278 is stale for this suite). AM-22 (dated,
  # same class): the branch reset moved the era base again — 5b968ceb7 and
  # c31bcd99b are both pre-current-rebase history; the CURRENT law is
  # CHUNK_BASE=git merge-base origin/main HEAD (= 34d0a2e56 at the D38/D39
  # wave), verified green there with this add-only pin intact. The file STAYS
  # PROTECTED — the admit is a grammar pin, not an exemption: the delta vs
  # $BASE must remove NOTHING outside two dated, bounded era classes (trio
  # deletion stays transition-card T1 scope) and every added line must ride
  # a sanctioned class (route-row opens and their modelID/name/limit.context
  # fields, the apiKey env-interp, the gpu-ai-mcp remote block's fields,
  # comments, structural braces). Removal era classes:
  #   E1 comment-provenance — any '//' comment line may reword (cf-197 fold
  #     (e), a0bc0f706: the q27 context notes moved 200000 -> 262144 to match
  #     the served rows; the same documentation class t33/m6 strip).
  #   E2 the Q-F tool-output cap era (owner ruling, commit 36c6988e8): the
  #     value pair "max_bytes": 100000 -> 200000, both halves pinned as
  #     shipped era shapes (cf197 t19 owns the >= law; the next cap move is
  #     its own dated era edit — the cf179-c4 scope-seal precedent adopted at
  #     C10 review, not a whole-file byte re-capture).
  #   E3 the cf-205 C10 RENAME era (2026-12-13, owner directive 5 of the 3rd
  #     reopen, D-P34): the FIRST era admitting REMOVALS, keyed to the named
  #     16 retirements via the d34_era module below (16 out, the 70-pick
  #     grammar in, every raw pick byte-equal at its census, cf-205 route-block line
  #     shapes only). Chunks/C10.md AC3; foreign removals keep reddening.
  # Any OTHER removal (a config row, a trio line, a route field) or
  # off-grammar addition is a scope escape and reddens H6. Catalog
  # CORRECTNESS remains owned by tests/litellm-catalog — this leg grades
  # scope, not content.
  catalog=".opencode/opencode.jsonc"
  dirty=$(git diff --name-only "$BASE" -- "${protected[@]}" | grep -vE "$admitted_re" | grep -v "^$catalog\$" || true)
  [ -z "$dirty" ] || { printf '%s\n' "$dirty" >&2; fail "H6[AC7]: a protected read-only surface moved since $BASE — the radiance lanes' RADIANCE_SERVED_IDs and the sibling chart/golden/evidence files are correct as they stand (the hop was the defect); nothing in this ticket edits them"; }
  # cf-205 C10 era module (2026-12-13, agent-test; owner directive 5 of the 3rd
  # reopen, D-P34, chunks/C10.md AC3): the FIRST catalog era that ADMITS
  # REMOVALS, and the admit is KEYED, not a grammar blanket. The removed route
  # keys must be exactly the 16 named retirements, the head route set exactly
  # the 70-pick grammar, and every raw pick byte-equal to the base (D-P35 Q3:
  # all of them stay — the trios, the vision rows, whisper, the GGUF alternates and
  # the runner served literal are every live launch path until T1). One home
  # for the law (cf-178 R1 locality — a tooth that re-implements its arm can
  # go blind): the gated era pin and the always-run teeth below both import
  # this module. The tuples mirror airouter_testlib's ROUTE_*_CF205_V3 (the
  # self-contained-mirror house style, as tests/litellm-catalog's
  # window_suffix; the lib side is graded by test_c09_keep_remove_add_ledger).
  cat >"$TMP/d34_era.py" <<'PY'
import json
import re

V3_ROLES = ("coord", "explore", "research", "plan", "test", "code",
            "dev", "review", "deploy", "debug")
V3_VARIANTS = ("", "-low", "-high", "-urgent", "-interactive", "-hard", "-easy")
V3_GRAMMAR = {f"{r}{v}" for r in V3_ROLES for v in V3_VARIANTS}
V3_RETIRED = {"planning", "flash-local", "dense-local", "runner", "urgent", "low", "large-context",
              "interactive", "high", "normal", "interactive-q435", "urgent-q435", "high-q435",
              "normal-q435", "low-q435", "coord-normal"}
# Raw-pick census. D-P35 Q3 froze the raw surface at the 110 picks of its base
# (2de6280fe); cf-255 then merged its Swift PAIR's two trios (six raw rows, main
# 8a8a846b7), so every ref from that merge on answers 116 — re-derived here rather
# than recalled, and the era module's own reader reports 116 at the branch base AND
# at HEAD (chunks/C13.md Tests-7). The keep law is unchanged: this era moves nothing
# on the raw surface, and it still moves only at its own T1 era.
RAW_PICK_CENSUS = 116
ROUTE_RE = re.compile(r"^route[:-]([a-z0-9-]+)$")
# Route-block line shapes a D-P34 block rewrite can churn: opens, route
# modelIDs, names, limits, the variants grammar, braces. Deliberately EXCLUDES
# the apiKey / gpu-ai-mcp / cap lines — those are not cf-205 block bytes.
D34_REMOVED_OK = [
    re.compile(r"^\s*$"),
    re.compile(r"^\s*//"),
    re.compile(r'^\s*"route:[a-z0-9][a-z0-9-]*":\s*\{\s*$'),
    re.compile(r'^\s*"modelID":\s*"route:[a-z0-9][a-z0-9-]*",?\s*$'),
    re.compile(r'^\s*"name":\s*"[^"]*",?\s*$'),
    re.compile(r'^\s*"limit":\s*\{\s*"context":\s*[0-9]+\s*\},?\s*$'),
    re.compile(r'^\s*"variants":\s*\[\s*$'),
    re.compile(r'^\s*\{\s*"id":\s*"[a-z]+",\s*"body":\s*\{\s*"reasoning_effort":\s*"[a-z]+"\s*\}\s*\},?\s*$'),
    re.compile(r'^\s*"variants":\s*\[\s*(?:\{\s*"id":\s*"[a-z]+"\s*,\s*"body":\s*\{\s*"reasoning_effort":\s*"[a-z]+"\s*\}\s*\}\s*,?\s*)+\],?\s*$'),
    re.compile(r'^\s*"id":\s*"[a-z]+",?\s*$'),
    re.compile(r'^\s*"body":\s*\{\s*"reasoning_effort":\s*"[a-z]+"\s*\},?\s*$'),
    re.compile(r'^\s*\],?\s*$'),
    re.compile(r"^\s*[{}],?\s*$"),
]


def strip_jsonc(text):
    """// and /* */ comments outside string literals (the catalog parses strict
    JSON once comments go) — same stripper as tests/litellm-catalog's lib."""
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


def gpu_models(text):
    doc = json.loads(strip_jsonc(text))
    provs = doc.get("providers") or doc.get("providerMetas") or {}
    return (provs.get("gpu-ai") or {}).get("models") or {}


def route_twin(suffix):
    """Minimal grammar twin — the ledger grades the KEY SET and the raw side,
    row DEPTH is c1/c2/c4 and the pytest SNAPSHOT arms' law."""
    return {"modelID": f"route:{suffix}", "name": suffix, "limit": {"context": 524288}}


def end_state(models):
    """The C10 end state built from a base catalog: named 16 out, grammar in."""
    kept = {}
    for k, v in models.items():
        m = ROUTE_RE.match(str(k))
        if m and str(v.get("modelID", "")).startswith("route") and m.group(1) in V3_RETIRED:
            continue
        kept[k] = v
    present = {ROUTE_RE.match(k).group(1) for k in kept if ROUTE_RE.match(str(k))}
    for suffix in sorted(V3_GRAMMAR - present):
        kept[f"route:{suffix}"] = route_twin(suffix)
    return kept


def d34_ledger(base_models, head_models):
    """(ok, why): the keyed removal-era ledger — 16 named retirements out, the
    70-pick grammar complete, raw picks byte-equal at the D-P35 census."""
    def split(models):
        suf, raw = {}, {}
        for k, v in models.items():
            m = ROUTE_RE.match(str(k))
            if m and str(v.get("modelID", "")).startswith("route"):
                suf[m.group(1)] = k
            else:
                raw[str(k)] = json.dumps(v, sort_keys=True)
        return suf, raw
    b_suf, b_raw = split(base_models)
    h_suf, h_raw = split(head_models)
    if (set(b_suf) - set(h_suf)) != V3_RETIRED:
        return False, (f"removed route picks {sorted(set(b_suf) - set(h_suf))} are not the named 16 "
                       "retirements (D-P34 directive 4)")
    if set(h_suf) - set(b_suf) != (V3_GRAMMAR - set(b_suf)):
        return False, f"added route picks {sorted(set(h_suf) - set(b_suf))} are not the grammar completion " \
                      f"{sorted(V3_GRAMMAR - set(b_suf))} of the kept set"
    if set(h_suf) != V3_GRAMMAR:
        return False, (f"head route set is not the 70-pick grammar (foreign {sorted(set(h_suf) - V3_GRAMMAR)}, "
                       f"owed {sorted(V3_GRAMMAR - set(h_suf))})")
    if len(b_raw) != RAW_PICK_CENSUS or len(h_raw) != RAW_PICK_CENSUS:
        return False, f"raw pick count base/head {len(b_raw)}/{len(h_raw)}, want {RAW_PICK_CENSUS} (D-P35 Q3 keep)"
    if b_raw != h_raw:
        moved = sorted(set(b_raw) ^ set(h_raw)) or sorted(k for k in b_raw if b_raw[k] != h_raw[k])
        return False, (f"raw pick(s) {moved[:4]} moved — the D-P34 era touches the cf-205 block ONLY; "
                       f"the {RAW_PICK_CENSUS} raw llama-swap picks stay byte-identical (removal is T1/Q3 territory)")
    return True, ""


def teeth_proofs(base_models):
    """Self-proof of the era law on fabricated pairs (the pytest F16 shape):
    the end state must PASS, every foreign touch must be REFUSED. [] == ok."""
    pos = end_state(base_models)
    ok, why = d34_ledger(base_models, pos)
    if not ok:
        return [f"the fabricated C10 end state was REFUSED ({why}) — the ledger is unsatisfiable"]
    fails = []
    for name, mutate in (
            ("raw trio row deleted",
             lambda m: m.pop("qwen4-35b-radiance-urgent") if "qwen4-35b-radiance-urgent" in m
             else m.pop(sorted(k for k in m if not ROUTE_RE.match(str(k)))[0])),
            ("raw trio rung moved",
             lambda m: m["qwen4-35b-radiance-urgent"]["body"].update(
                 {"priority": m["qwen4-35b-radiance-urgent"]["body"]["priority"] + 1})),
            ("raw row name reworded",
             lambda m: m["qwen4-35b-radiance"].update({"name": str(m["qwen4-35b-radiance"]["name"]) + " x"})),
            ("retired pick re-added",
             lambda m: m.update({"route:planning": route_twin("planning")})),
            ("a retirement half-applied (route:runner kept)",
             lambda m: m.update({"route:runner": route_twin("runner")})),
            ("foreign route row added",
             lambda m: m.update({"route:coord-max": route_twin("coord-max")})),
    ):
        mutant = json.loads(json.dumps(pos))
        mutate(mutant)
        ok2, _ = d34_ledger(base_models, mutant)
        if ok2:
            fails.append(f"the ledger ACCEPTED the {name} plant — vacuous tooth")
    return fails
PY
  # The D-P34 ledger's teeth run ALWAYS (chunks/C10.md AC3 "plant a raw-pick
  # deletion → red"), not only once the delta exists: the era law is self-proven
  # from the moment it is authored (the C09 wave ran its ledger teeth the same
  # pre-dev way).
  python3 - "$BASE" "$catalog" "$TMP" <<'PY' \
    || fail "H6[AC7]: the cf-205 C10 D-P34 rename-era ledger cannot prove its teeth — the admit is vacuous or unsatisfiable (details above)"
import subprocess, sys
sys.path.insert(0, sys.argv[3])
import d34_era as E
_bt = subprocess.run(["git", "show", f"{sys.argv[1]}:{sys.argv[2]}"], capture_output=True, text=True)
if _bt.returncode != 0:
    print(f"skip: base blob {sys.argv[1]}:{sys.argv[2]} unreadable (rc={_bt.returncode}) — teeth NOT run, LOUD")
    raise SystemExit(0)
fails = E.teeth_proofs(E.gpu_models(_bt.stdout))
if fails:
    print("; ".join(fails))
    raise SystemExit(1)
print("d34-teeth-ok")
PY
  ok "H6[AC7] D-P34 era teeth: the ledger accepts the fabricated C10 end state (16 named retirements out, the 70-pick grammar in, the raw pick surface unchanged) and refuses a deleted raw trio row, a moved trio rung, a reworded raw name, a re-added retirement, a half-applied retirement and a foreign route row"
  if git diff --name-only "$BASE" -- "$catalog" | grep -qxF "$catalog"; then
    python3 - "$BASE" "$catalog" "$TMP" <<'PY' || fail "H6[AC7]: the $catalog delta escaped the era pins — C04 add-only route grammar + the admitted removal eras (Q-F cap pair, comment provenance, cf-205 D-P29 picker-name rewrite, cf-205 C10 D-P34 rename-era block rewrite keyed to the named 16 retirements); a catalog edit of another class needs its own era ruling"
import re, subprocess, sys
base, path = sys.argv[1:3]
sys.path.insert(0, sys.argv[3])
import d34_era as E
diff = subprocess.run(["git", "diff", "-U0", base, "--", path],
                      capture_output=True, text=True).stdout
OK = [
    re.compile(r"^\s*$"),
    re.compile(r"^\s*//"),
    re.compile(r'^\s*"route:[a-z0-9][a-z0-9-]*":\s*\{\s*$'),
    re.compile(r'^\s*"modelID":\s*"route:[a-z0-9][a-z0-9-]*",?\s*$'),
    re.compile(r'^\s*"name":\s*"[^"]*",?\s*$'),
    re.compile(r'^\s*"limit":\s*\{\s*"context":\s*[0-9]+\s*\},?\s*$'),
    re.compile(r'^\s*"apiKey":\s*"\{env:[A-Z0-9_]+\}",?\s*$'),
    re.compile(r"^\s*[{}],?\s*$"),
    # AM-15 second era class: the owner-ruled gpu-ai-mcp remote-provider
    # block (68e21fe44, LiteLLM MCP gateway, owner ruling 2026-12-10). The
    # url literal is deliberate — an era pin freezes the shipped shape; a
    # host move is its own dated era edit.
    re.compile(r'^\s*"gpu-ai-mcp":\s*\{\s*$'),
    re.compile(r'^\s*"type":\s*"remote",?\s*$'),
    re.compile(r'^\s*"url":\s*"https://ai-router\.spencerslab\.com/mcp",?\s*$'),
    re.compile(r'^\s*"oauth":\s*false,?\s*$'),
    re.compile(r'^\s*"disabled":\s*false,?\s*$'),
    re.compile(r'^\s*"headers":\s*\{\s*$'),
    re.compile(r'^\s*"x-litellm-api-key":\s*"Bearer \{env:[A-Z0-9_]+\}",?\s*$'),
    re.compile(r'^\s*"timeout":\s*\{\s*$'),
    re.compile(r'^\s*"(catalog|execution)":\s*[0-9]+,?\s*$'),
    # cf-205 C04 era admit (2026-12-11, agent-test; same class as the AM-15
    # block above): the client-side effort `variants` ride the 26 NEW route rows
    # only (owner ruling Q13/D-P22 — never a trio, never a pre-C02 row). Which
    # words are lane-legal is the pytest checker's law
    # (charts/litellm/tests/test_alias_surface.py); this pin grades SCOPE — the
    # delta stays add-only and inside the variants grammar. Dev note that keeps
    # the freeze honest: `limit` is the LAST key of every route row, so a
    # variants block must be inserted ABOVE it — after it, the limit line gains a
    # comma, an edited line reads as a REMOVAL, and this freeze is add-only.
    re.compile(r'^\s*"variants":\s*\[\s*$'),
    re.compile(r'^\s*\{\s*"id":\s*"[a-z]+",\s*"body":\s*\{\s*"reasoning_effort":\s*"[a-z]+"\s*\}\s*\},?\s*$'),
    re.compile(r'^\s*"variants":\s*\[\s*(?:\{\s*"id":\s*"[a-z]+"\s*,\s*"body":\s*\{\s*"reasoning_effort":\s*"[a-z]+"\s*\}\s*\}\s*,?\s*)+\],?\s*$'),
    re.compile(r'^\s*"id":\s*"[a-z]+",?\s*$'),
    re.compile(r'^\s*"body":\s*\{\s*"reasoning_effort":\s*"[a-z]+"\s*\},?\s*$'),
    re.compile(r'^\s*\],?\s*$'),
    # E2 (Q-F era): the shipped 200000 cap line, value pinned — an era shape.
    re.compile(r'^\s*"max_bytes":\s*200000\s*$'),
]
# E1/E2 removal grammar: comments reword freely; the admitted removable config
# lines are the superseded cap (the old half of the Q-F pair) and, since the
# cf-205 wave-7 addendum below, the D-P29 picker-name rewrite's old strings.
# The cap value is DERIVED from the base revision's own max_bytes — no second
# cap literal exists in this lane (cf197 t19 pins the effective cap repo-wide
# and rightly reds on a stale one; the base file is the authority for the old
# side, the shipped 200000 above for the new side).
OK_REMOVED = [re.compile(r"^\s*//")]
# cf-205 C06-era name removals (re-pinned by agent-test 2026-12-12; precedent:
# the cf-205 C04 variants admit in OK above). D-P29 standardized the 26 cf-205
# picker names — an owner-ruled, C06-APPROVED rewrite whose old string is now a
# REMOVED line — and since the D-P30 tail the freeze base (main's squash
# 7dabf7a61) CARRIES those old strings, so the rename reads against the base as
# a removal class. Bounded to the legacy cf-205 picker grammar: a removed line
# must be a route-row "name" whose value contains " route - " and ends in
# "(LiteLLM alias)". Trio rows, modelIDs, limits and bodies stay barred.
OK_REMOVED.append(re.compile(r'^\s*"name":\s*"[^"]*\broute - [^"]*\(LiteLLM alias\)",?\s*$'))
_bt = subprocess.run(["git", "show", f"{base}:{path}"], capture_output=True, text=True)
if _bt.returncode == 0:
    _m = re.search(r'"max_bytes"\s*:\s*([0-9]+)', _bt.stdout)
    if _m:
        OK_REMOVED.append(re.compile(r'^\s*"max_bytes":\s*%s\s*$' % _m.group(1)))
added = [ln[1:] for ln in diff.splitlines() if ln.startswith("+") and not ln.startswith("+++")]
bad = [ln for ln in added if not any(p.match(ln) for p in OK)]
removed = [ln[1:] for ln in diff.splitlines() if ln.startswith("-") and not ln.startswith("---")]
notes = []
esc_rem = [ln for ln in removed if not any(q.match(ln) for q in OK_REMOVED)]
d34_admitted = 0
if esc_rem:
    # The older eras cannot explain these removals. The cf-205 C10 D-P34
    # rename-era ledger (imported module — the always-run teeth above drive the
    # SAME law) must hold on the PARSED files (named-16 removals, 70-pick
    # grammar, raw picks byte-equal) AND every escaped line must be a cf-205
    # route-block line shape.
    if _bt.returncode != 0:
        notes.append(f"REMOVED {len(esc_rem)} line(s) with an unreadable base blob "
                     f"(git show {base}:{path} rc={_bt.returncode}) — no era can be graded")
    else:
        try:
            ok, why = E.d34_ledger(E.gpu_models(_bt.stdout), E.gpu_models(open(path).read()))
        except Exception as e:  # a delta whose either side cannot parse is never an admitted era
            ok, why = False, f"catalog parse failed ({type(e).__name__}: {e})"
        still = [ln for ln in esc_rem if not any(p.match(ln) for p in E.D34_REMOVED_OK)] if ok else esc_rem
        if not ok:
            notes.append(f"REMOVED {len(esc_rem)} line(s), e.g. {esc_rem[:2]!r} — outside every admitted removal "
                         f"era (comments a0bc0f706 / Q-F cap 36c6988e8 / D-P29 picker names) and the cf-205 C10 "
                         f"D-P34 rename-era ledger refuses: {why}")
        elif still:
            notes.append(f"REMOVED {len(still)} line(s) outside the cf-205 route-block grammar despite a valid "
                         f"D-P34 ledger, e.g. {still[:2]!r} — the era admits ROUTE churn only")
        else:
            d34_admitted = len(esc_rem)
if bad:
    notes.append(f"OFF-GRAMMAR {len(bad)} added line(s), e.g. {bad[:2]!r}")
if notes:
    print("; ".join(notes))
    sys.exit(1)
print(f"c04-pin-ok ({len(added)} added lines, {len(removed)} removed"
      + (f" — {d34_admitted} under the dated cf-205 C10 D-P34 rename-era ledger, raw picks "
         f"{E.RAW_PICK_CENSUS} proven byte-unchanged" if d34_admitted else "")
      + ", all in-grammar)")
PY
  fi
  rad_extra=$(git diff --name-only "$BASE" -- charts/radiance/tests | grep -vE "$admitted_re" || true)
  [ -z "$rad_extra" ] || { printf '%s\n' "$rad_extra" >&2; fail "H6[AC7]: charts/radiance/tests moved beyond the dated named-file admits (the evidence-consumption arm + the cf-205 C12 re-pin era) — the radiance chart suite has no other reason to change in this ticket"; }
  [ -f "$admitted" ] || fail "H6[AC7]: the admitted arm $admitted no longer exists — the admit names a dead path and the freeze above would not catch its loss"
  for _c12f in $admitted_c12; do
    [ -f "$_c12f" ] || fail "H6[AC7]: the cf-205 C12 era admit $_c12f no longer exists — a dead-path admit silently exempts nothing and hides its own file's loss"
  done
  touched=$(git diff --name-only "$BASE" -- "$VALUES" "$EVIDENCE" "$GOLDEN" | tr '\n' ' ')
  printf 'info: C03-owned paths already changed vs base: %s\n' "${touched:-none (chunk not run yet)}"
  ok "H6[AC7]: charts/radiance (bar the dated named-file admits: the evidence-consumption arm $admitted + the cf-205 C12 ctx/rope re-pin era), services/gpu-ai, the chart values/templates, the gpu-ai golden and the sibling evidence files are byte-unchanged vs $BASE, and the hand-managed catalog delta (when present) rides the era pins — C04 add-only route grammar, the Q-F cap pair (36c6988e8), comment provenance (a0bc0f706), the cf-205 D-P29 picker-name rewrite, and the cf-205 C10 D-P34 rename-era block rewrite keyed to the named 16 retirements with the raw pick surface proven byte-equal; every other removal or off-grammar addition reddens"
fi

# --- H7: the D26/D35 loader law — union, one present-tense id, and a marked retirement --
 # DECISIONS D26 adjudicated that the BLOCKER was the loader's law, not the data:
# `states[-1] == models_allowed` beside append-only history is satisfiable only by
# a hop advertising retired id AND served id, which the honest-id law forbids. The
# amendment moves models_allowed to the union of every state and enforces the
# present tense separately. DECISIONS D35 then retired the hop whose loader first
# carried that law, and made the marker on its evidence file the thing that keeps
# the file from being read as a live spec again. The static arms above cannot see
# either law — only the loaders enforce them — so this arm drives the REAL ones
# (charts/llama-swap/tests/llama_swap_testlib.py) over fabricated copies in $TMP,
# two-sided: the shipped fixtures must load, every breach must be refused, and each
# plant is land-asserted so a moved anchor breaks the run instead of greening it.
if want h7; then
  python3 - "$TMP" "$HOP" <<'PY' || fail "H7[D26/D35]: the radiance evidence loaders do not enforce the amended law and the retirement marker (details above)"
import copy
import sys
from pathlib import Path

tmp = Path(sys.argv[1])
hop_key = sys.argv[2]
sys.path.insert(0, "charts/llama-swap/tests")
import llama_swap_testlib as L   # import-only: these loaders parse YAML — no helm, no network

PUB = "qwen3.8-flash-next-radiance"
SRV = "qwen3.8-flash-next-radiance-long-context"

live = L.radiance_peers_evidence()   # the retirement record must load under the amended law
assert live["peer_retired"] is True, f"the record is not marked retired: {live.get('peer_retired')!r}"
assert live["retired_provided_by"] == hop_key, f"the record names {live['retired_provided_by']!r}, want {hop_key}"
assert live["models_must_include"] == [SRV], f"present tense is {live['models_must_include']!r}"
assert set(live["models_allowed"]) == {PUB, SRV}, f"union is {live['models_allowed']!r}"
assert live["models_states"][0] == [PUB] and live["models_states"][-1] == [SRV], live["models_states"]

lane_ev = L.radiance_lane_peers_evidence(hop_key)
assert lane_ev["models_must_include"] == [SRV], lane_ev["models_must_include"]
assert L.expected_radiance_lane_peer(lane_ev, [SRV])["models"] == [SRV], "the present-tense value must build"

# The door D26 closed, tested from both sides on the LIVE lane loader. The first
# three rows hand the builder a bad models list against the shipped evidence; the
# fourth hands it a two-id present-tense FIELD of its own — a fixture the loader
# refuses, so it is unreachable except through a bypass — and demands the refusal
# anyway, because "one hop, one served id" must not depend on what the evidence
# happens to say.
permissive = dict(lane_ev, models_must_include=[PUB, SRV], models_states=[[PUB], [PUB, SRV]],
                  models_allowed=[PUB, SRV])
for ev_case, bad, why in (
        (lane_ev, [PUB, SRV], "a retired+served union against the shipped lane evidence"),
        (lane_ev, [PUB], "the retired id standing in as the present tense"),
        (lane_ev, [SRV, SRV], "a duplicated served id"),
        (permissive, [PUB, SRV], "a two-id hop against permissive evidence")):
    try:
        L.expected_radiance_lane_peer(ev_case, bad)
    except AssertionError:
        pass
    else:
        raise AssertionError(f"expected_radiance_lane_peer accepted {bad} — {why}")

import yaml
record_raw = Path(L.RADIANCE_PEERS_EVIDENCE).read_text()
lane_raw = (Path(L.TESTS_DIR) / "evidence" / f"{hop_key}-peers-expected.yaml").read_text()


def breached(name, raw, top_key, mutate, load):
    """Plant a breach in a COPY, land-assert the copy holds it, and require the
    loader to refuse it. `load` re-points the loader at the planted file."""
    doc = yaml.safe_load(raw)
    before = copy.deepcopy(doc[top_key])
    mutate(doc[top_key])
    assert doc[top_key] != before, f"{name}: the plant changed nothing — the anchor moved"
    path = tmp / name
    path.write_text(yaml.safe_dump(doc, sort_keys=True))
    assert yaml.safe_load(path.read_text())[top_key] == doc[top_key], \
        f"{name}: the plant did not survive the YAML round-trip"
    try:
        load(path, doc)
    except AssertionError:
        return
    raise AssertionError(f"{name}: the loader accepted a breached fixture — its leg is vacuous")


def load_record(path, doc):
    saved = L.RADIANCE_PEERS_EVIDENCE
    L.RADIANCE_PEERS_EVIDENCE = path
    try:
        L.radiance_peers_evidence()
    finally:
        L.RADIANCE_PEERS_EVIDENCE = saved


def load_lane(path, doc):
    # radiance_lane_peers_evidence() derives its path from TESTS_DIR, so the
    # planted file is served from a shadow dir holding nothing but it.
    shadow = path.parent / ("shadow-" + path.stem)
    (shadow / "evidence").mkdir(parents=True, exist_ok=True)
    (shadow / "evidence" / f"{hop_key}-peers-expected.yaml").write_text(path.read_text())
    saved = L.TESTS_DIR
    L.TESTS_DIR = shadow
    try:
        L.radiance_lane_peers_evidence(hop_key)
    finally:
        L.TESTS_DIR = saved


def drop_marker(ev):
    ev.pop("peer_retired", None)


def marker_without_authority(ev):
    ev["retired_by"] = ""


def allowed_not_union(ev):
    ev["models_allowed"] = [SRV]


def present_two_ids(ev):
    ev["models_must_include"] = [PUB, SRV]


def present_is_history(ev):
    ev["models_must_include"] = [PUB]


def present_moves_ahead(ev):
    ev["models_must_include"] = ["qwen3.9-no-such-radiance"]


for name, mut in (("h7-unmarked-record.yaml", drop_marker),
                  ("h7-marker-no-authority.yaml", marker_without_authority),
                  ("h7-record-allowed-not-union.yaml", allowed_not_union),
                  ("h7-record-present-two-ids.yaml", present_two_ids),
                  ("h7-record-present-is-history.yaml", present_is_history),
                  ("h7-record-present-moves-ahead.yaml", present_moves_ahead)):
    breached(name, record_raw, "radiance", mut, load_record)


def lane_present_two_ids(ev):
    ev["models_must_include"] = [PUB, SRV]
    ev["models_states"] = [[PUB], [PUB, SRV]]
    ev["models_allowed"] = [PUB, SRV]


def lane_allowed_not_union(ev):
    ev["models_allowed"] = list(ev["models_allowed"]) + ["qwen3.9-no-such-radiance"]


def lane_newest_moves_ahead(ev):
    ev["models_states"] = list(ev["models_states"]) + [["qwen3.9-no-such-radiance"]]


def lane_marked_retired(ev):
    # A retired hop cannot be read as a live spec: the lane loader refuses the
    # marker, which is what keeps the record/live split from degrading.
    ev["peer_retired"] = True


for name, mut in (("h7-lane-present-two-ids.yaml", lane_present_two_ids),
                  ("h7-lane-allowed-not-union.yaml", lane_allowed_not_union),
                  ("h7-lane-newest-moves-ahead.yaml", lane_newest_moves_ahead),
                  ("h7-lane-marked-retired.yaml", lane_marked_retired)):
    breached(name, lane_raw, hop_key, mut, load_lane)

# D35's own two refusals, on a REAL peers subtree — the gpu golden, read as plain
# YAML so this arm keeps its no-helm contract (H3 pins the values side statically,
# test_peer_uniqueness.py and the parity legs pin the render).
golden_peers = (L.golden_config("gpu").get("peers") or {})
assert golden_peers, "the gpu golden carries no peers subtree — this arm would pass vacuously"
L.retired_peer_absent(golden_peers, live)
for why, mutate in (("the retired key re-added",
                     lambda p: p.__setitem__("radiance", copy.deepcopy(p[hop_key]))),
                    ("the sole provider removed", lambda p: p.pop(hop_key))):
    fake = copy.deepcopy(golden_peers)
    mutate(fake)
    try:
        L.retired_peer_absent(fake, live)
    except AssertionError:
        continue
    raise AssertionError(f"retired_peer_absent accepted {why} — the D35 leg is vacuous")

# And the invariant that made the retirement necessary, on the same subtree:
# a duplicated provider is what the pinned router cannot resolve.
dupe = copy.deepcopy(golden_peers)
dupe["radiance"] = copy.deepcopy(dupe[hop_key])
assert L.duplicate_peer_models(dupe), "the duplicate the re-add creates is not flagged — the D36 checker is vacuous"
assert not L.duplicate_peer_models(golden_peers), "the shipped golden already carries a duplicate provider"
print("h7-ok")
PY
  ok "H7[D26/D35]: the record loader requires peer_retired + its authority and still enforces allowed == union(models_states) with a one-id present tense equal to the newest state; the lane loader enforces the same laws and refuses a retired marker; expected_radiance_lane_peer rejects a retired-id, a retired+served-union and a repeated-id current value (one of them against permissive evidence); retired_peer_absent refuses the re-added hop and a provider-less honest id, and duplicate_peer_models flags the duplicate the re-add creates (six record plants, four lane plants, two topology plants and one uniqueness plant, each refused)"
fi

printf 'PASS: cf-178 C03 radiance-hop honesty checks (%d ok)\n' "$checks"
