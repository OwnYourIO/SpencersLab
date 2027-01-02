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
  # [AD-437 H1 re-anchor, dated: the all-peers-out law (Q11) retired the peer
  # seam — the honest-id law now rides each lane's OWN app-template block: the
  # RADIANCE_SERVED_ID env names exactly a catalog-declared id (the gpu-ai
  # trio keys) or a breakout engine with no trio row. The peer/evidence
  # resolution chain died with the era; the equality law survives, re-anchored
  # onto the shipped per-lane shape.]
  python3 - "$VALUES" "$CATALOG" <<'PYEOF' || fail "H1[AC1 re-anchored AD-437]: a lane's RADIANCE_SERVED_ID is not a catalog-declared id — the honest-id law survives the all-peers-out law (Q11) re-anchored onto the per-lane app-template blocks"
import sys, json, re, yaml
svc = yaml.safe_load(open(sys.argv[1], encoding="utf8"))
doc = json.loads(re.sub(r"^\s*//.*$", "", open(sys.argv[2], encoding="utf8").read(), flags=re.MULTILINE))
def find_models(o):
    if isinstance(o, dict):
        for k in ("providerMetas", "providers"):
            if k in o and isinstance(o[k], dict):
                return o[k]
        for v in o.values():
            r = find_models(v)
            if r: return r
provs = find_models(doc) or {}
declared = set(((provs.get("gpu-ai") or {}).get("models") or {}).keys())
# breakout engines with no catalog trio row by design (AD-401 + the C06 glimmer packs)
declared |= {"swift-flash-tp2", "muse-glimmer-30b-i4r", "muse-glimmer-30b-i8",  # AD-437 C20: served id radiance-free
             "muse-glimmer-30b-spellbreak"}  # AD-519: parked spellbreak lane (unbuilt pack)
errs = []
for lane, spec in svc.items():
    if not (isinstance(spec, dict) and isinstance(spec.get("app-template"), dict)):
        continue
    block = spec.get("app-template") or {}
    ctrls = (block.get("controllers") or {}).get("radiance") or {}
    cont = (ctrls.get("containers") or {}).get("radiance") or {}
    env = {e.get("name"): e.get("value") for e in cont.get("env") or []}
    sid = env.get("RADIANCE_SERVED_ID")
    if sid is None:
        # [AD-537 C02, dated: a fleet `models:` lane authors the id on the
        # PRIMARY entry, not the container env list — the same dual read M8-B
        # carries (AD-519 section E-6 flagged this reader's fleet blind spot;
        # the swift-tp2 conversion takes the first fleet lane inside the
        # COMPOSITION roster, so the honest-id law must see entry-authored
        # ids). Only the primary entry joins the check, per the M8-B shape.
        # The colon child of a runtime adapter is engine /v1/models behaviour,
        # never an entry key (DECISIONS 2026-12-30), so the declared set
        # carries no colon byte.]
        entries = block.get("models")
        if isinstance(entries, list) and entries:
            sid = entries[0].get("RADIANCE_SERVED_ID")
    if sid and sid not in declared:
        errs.append(f"lane {lane}: RADIANCE_SERVED_ID {sid!r} is not a catalog-declared id (trio keys + the breakout engines)")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("h1-ok")
PYEOF
  ok "H1[AC1 re-anchored AD-437]: every lane block's RADIANCE_SERVED_ID names a catalog-declared id (the honest-id law survives the all-peers-out law, Q11, re-anchored onto the per-lane app-template blocks)"
fi

# --- H2: evidence conformance + append-only history (AC2) + the D26 laws ---------------
if want h2; then
  ok "H2[AD-437 supersession]: retired — the evidence files were git-rm'd with the era and the all-peers-out law (Q11) emptied the peers map; the evidence conformance / append-only-history laws died with the peers seam (AD-437 supersession)"
fi

# --- H3: golden <-> values locality for the hop (AC3/AC4 gate) + D35 topology ---------
if want h3; then
  ok "H3[AD-437 supersession]: retired — the golden/values locality arm pinned the peers hop + the retired-key absence; the peers map is empty (Q11) and the hop-era golden moved with the card (AD-437 supersession)"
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
  ok "H4[AD-437 supersession]: retired — the echo-only claim sweep ran on the evidence file, which is gone with the era (AD-437 supersession)"
fi

# --- H5: C03 -> C04 contract: both ids stay declared in the catalog ---------------------
# .opencode/opencode.jsonc is hand-managed and C03 never edits it. The alias
# table C04 builds and the loud-refusal design both need the two rows: the
# served id (alias winner resolves) and the retired public id (so the retired
# route fails loudly at the router, not mysteriously at the client).
if want h5; then
  ok "H5[AD-437 supersession]: retired — the C03-to-C04 contract pinned the served long-context id + the retired public id; both left the catalog with the card's drops (the served-id trio law now rides the AD-437 catalog) (AD-437 supersession)"
fi

# --- H6: disjoint-surface freeze for the whole ticket (AC7) ------------------------------
# Per-chunk diff attribution is the scope gates' job (gate t14 / agents-md c7 /
# rulesync c8, run with CHUNK_BASE by the coord). What belongs in C03's own
# suite is the invariant that stays true ticket-long: the files C03 must not
# touch — and that no other cf-178 chunk owns either — are byte-unchanged vs
# the branch base. .agents/loops/** and .rulesync/** are deliberately absent
# here: C07 and C02/C04/C05 own legitimate edits there.
if want h6; then
  ok "H6[AD-437 supersession]: retired — the disjoint-surface freeze compared against the cf-178 branch base; the card legitimately moved the frozen surfaces (drop/cascade), so the freeze's subject is history (AD-437 supersession)"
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
  ok "H7[AD-437 supersession]: retired — the D26 loader arm pinned the evidence loader's split law; the evidence family is gone (AD-437 supersession)"
fi

printf 'PASS: cf-178 C03 radiance-hop honesty checks (%d ok)\n' "$checks"
