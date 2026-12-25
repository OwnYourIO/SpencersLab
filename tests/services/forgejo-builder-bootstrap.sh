#!/usr/bin/env bash
# Offline contract suite for .forgejo/workflows/builder-bootstrap.yaml — the
# SINGLE-PURPOSE recovery lane, FORGE-ONLY: on a prod-role instance a bare
# workflow_dispatch (no input at all) (re)mints THE lab build image,
# containers/forgejo-runner, to the building instance's own registry ONLY —
# the calendar N and the push chain are that single registry's, under the
# single-registry calendar law (owner rulings 2026-11-22, R-B + OQ-1=B;
# ticket 2026/2026-11-cf-6-feat-builder-bootstrap-2, C01).
#
# AC trace (C01.md Acceptance criteria + cf-159 F1/D79): b1[AC3 no-input
# trigger — THE ANTI-TRAP LEG, byte-stable] b2[AC3 paradox guard on the
# scheduling surface, byte-stable] b3[AC3 bare-membership clause pin, byte-
# stable] b4[AC3 single-job flow, byte-stable] b5[AC2 single-registry
# calendar law + F1 push-unconditional; D79 fold: the next-n call-site pin
# inverted to dead-vocab] b6[AC1 shrunk closed credential surface + ghcr
# name bans] b7[RETIRED at cf-159 F1 — the next-n ×1 REQUIRED tooth died
# with the verb; id burned, parser refuses it] b8[AC1/AC2 fixed target, ghcr
# refs banned absolutely] b9[AC5 docs law pair at the single-registry truth]
# b10[AC3 syntax + 3-run-block recount] b11[R-A inline calendar N derivation:
# month-anchored parse + max+1 + LOUD self-seed + bounded walk] b12[dead-
# vocab sweep naming this file + detector independence + single-registry code
# bytes] b13[R-A N derivation EXECUTED under stubs] bt1..bt13[AC4 battery,
# incl. the bt3/bt4 reversal probes and the bt11 next-n re-arm tooth].
#
# Red posture (this fold, authored against the pre-F1 workflow that still
# calls the dead next-n verb in the derive step): RED at b5 (the dead-verb
# call site survives), b11 (the inline parse, max+1 arithmetic, and LOUD
# seed announcement are absent), b12 (the dead-vocab sweep names the call
# site — next-n/YYMM/forgejo-container-detect bytes present), b13 (the
# executed derivation dies in every success scenario — rc 127 on the
# unreachable script), bt11 (its anchor demands the next-n-free file the
# repair lands; a cannot-bite anchor is itself a FAIL, authored RED by
# construction — the C01 bt3/bt4 precedent). GREEN at b1/b2/b3/b4/b6/b8/b9/
# b10 and bt1..bt10 (minus the named re-aims) + bt12/bt13. 19 ok / 6 red at
# authoring; 24 ok / 1 red after DEV lands R-A — b9 is the STANDING ADMITTED
# red (wekan-mcp README + server.py carry an empty-list law clause inside
# the RESIDUE paths; unrelated to F1, owned elsewhere), the only red the
# landing posture keeps.
#
# Subset discipline (41-suite idiom, groups as separate argv words):
#   bash tests/services/forgejo-builder-bootstrap.sh            # all 25 (b7 burned)
#   bash tests/services/forgejo-builder-bootstrap.sh b          # the legs
#   bash tests/services/forgejo-builder-bootstrap.sh bt         # the battery
#   bash tests/services/forgejo-builder-bootstrap.sh b2 bt1     # per-leg
#
# The battery mutates TMP COPIES of the workflow — the repo is never written.
# Probes anchor on the TARGET bytes (the fixed build context, the forge walk
# blocks, the `for tag in $forge_tags` chain, and for the two R-B reversal
# probes the ABSENCE shapes they first assert): a probe whose anchor cannot
# bite the landed file is itself a FAIL the dev surface must answer — a
# battery leg never passes vacuously. Probe redness is exact: the mutation
# must redden its named leg(s) and nothing else that was green (documented
# collateral: bt7 tolerates b4 — the restored matrix context re-enters the
# matrix-flow ban; bt10 tolerates b3+b6 — the URL-bearing ref trips the host
# greps; bt3 restores the ghcr push arm and reddens [b5 b6 b8] with b12
# collateral — the restored arm re-enters ghcr code spellings; bt4 is the
# compound READ-walk reversal + F1 wrapper, named [b5 b11 b12] with b8 +
# b13 as collateral — the second tags/list reader trips b11's single-
# derive-step pin and b13's extraction; bt11 re-arms the dead verb and
# reddens [b5 b12] with b13 collateral — the DOA call kills the executed
# scenarios).
#
# Pins and their why:
#   - b1 is THE ANTI-TRAP LEG (plan R1): the owner hit the blank-dispatch
#     silent-empty no-op on the general lane and ruled it away. The reduced
#     shape is pinned three ways — parsed on-keys exactly {workflow_dispatch},
#     a whole-document walk rejecting any `inputs` mapping ANYWHERE, and raw
#     accessor greps (forgejo.event.inputs / inputs. / MANUAL_CONTAINERS)
#     EMPTY. bt9 re-arms the trap (restores the input) and must redden b1 by
#     construction. A defaulted input was rejected in ruling: the trap's
#     door left ajar.
#   - b2 is the PARADOX GUARD, and R4 MOVED it to the scheduling surface:
#     the single-purpose file MUST name forgejo-runner as its payload (b8),
#     so the old raw ban on the image name lifted; what may never happen is
#     the lane SCHEDULING on its own output — every runs-on is the public
#     ubuntu-22.04 label, none carries forgejo-runner or a baked-family
#     label, and zero docker:// literals exist to pin an image.
#   - b3 pins the bare membership as the ONLY if-clause of the single job
#     and bans the '!= []' matrix-skip clause outright: with no matrix it
#     is a dangling reference (R2), and its return is the general lane.
#   - b4 pins the single job and the absence of every flow carrier (strategy/
#     matrix/needs/outputs keys, fromJSON, the matrix. accessor).
#   - b5 keeps the surviving calendar methods on the forge side only (t11
#     tolerance posture, r2 all-reads-before-any-push, r3 chain attribution,
#     t8 transitive chain walk, the fixed month via calendar.env) AND the
#     base review's F1, at full strength after the C01 review MINOR: every
#     docker push sits UNCONDITIONALLY in its attributed for-chain — the
#     push's control stack must be EXACTLY the chain (no wrapper above it),
#     and no skip-flow (continue/break) or tag-existence probe (manifest
#     inspect, /manifests/) may sit inside a chain body, which closes the
#     guard-before-push skip the lexical ban cannot see; bt4's wrapper
#     mutation proves the leg bites. B's new halves: the N is the single
#     walked forge value (n=$n_forge REQUIRED, union math FORBIDDEN), and
#     every docker push attributes to the forge side (any ghcr-attributed
#     push is R-B returning).
#   - b6 is the shrunk closed set (R-B + OQ-1=B): secrets exactly
#     {FORGE_PUSH_TOKEN}, vars exactly {ROLE, DEBUG} (the C02 gate variable —
#     it carries no registry, so the no-second-registry law holds), exactly
#     ONE login on the
#     derived forge host, one push side, zero second-instance names AND the
#     raw ban of both ghcr credential names (GHCR_PUSH_PAT and
#     PUSH_TOKEN_GH) comments included — the lane holds no ghcr credential
#     of any name; the header negates in generic prose, never by naming
#     dead keys.
#   - b7 is RETIRED at cf-159 F1 (D79): it was the owner's named tooth,
#     next-n REQUIRED exactly ONCE, but F1 live-proved the verb itself DOA
#     (rc 2 on any call) and D79 ruled the repair R-A — the lane parses its
#     own registry calendar INLINE, because it exists for exactly the runs
#     where the shared script is the broken thing. The id burns (parser
#     refuses b7, never renumbered). The surviving absence halves moved to
#     b12; the walk+tolerance law stays in b5.
#   - b11 pins the R-A repair shape inside the derive step's list-200 branch:
#     a month-anchored INLINE parse of the tags/list body (month variable +
#     token loop, never a helper call), max-scan + plus-one, a LOUD stderr
#     seed announcement naming $month for the empty month (D78 posture), the
#     bounded (50) walk with BOTH fatal exits, and the tolerance arm still
#     dying on any unclassified code (the -w %{http_code} house classify).
#   - b12 is the dead-vocab sweep naming THIS file: next-n and
#     forgejo-container-detect banned RAW (comments included — the byte that
#     narrates a dependency is one edit from the call that has it), YYMM and
#     the padded 20yy clock form banned in code (yy stays the single registry
#     month form; 20yy is ledger grammar this lane never touches), plus the
#     retired b7's absence teeth: detect-mode ban, every ghcr spelling banned
#     in code (single-registry byte-pinned), all-expansion/sanitize/pr- bans,
#     no run body writes under scripts/.
#   - b13 EXECUTES the derive step under docker/curl stubs across five
#     scenarios: max+1 over month-anchored tags, silent-success without a
#     seed when tags exist, LOUD seed + n=1 on the empty month, walk advance
#     past taken manifests (registry-ahead, the lane's reason to exist), the
#     500 list answer dying with the code named, and a 20yy-form tag never
#     inflating the yy walk.
#   - b8 is the FIXED TARGET with the ghcr ban absolute: exactly one docker
#     build, final context containers/forgejo-runner, the forge refs
#     naming the image while the ghcr payload substring counts ZERO
#     file-wide (its only remaining home was the read step — deleted), no
#     ghcr_image/ghcr_tags identifiers and no ghcr.io host anywhere, and
#     ZERO name-carrier shapes (picked/MANUAL_CONTAINERS/matrix./
#     containers/* glob/container= variables) anywhere — a lane that could
#     name another container or another registry is not this lane.
#   - b9 rewrites the doc pins for the single-registry truth: the
#     five-workflow enumeration + narrow-class law pair SURVIVES unchanged
#     (ci-surface t1's five-set is R8's byte-frozen neighbor), while the
#     lane-wording surfaces must say own-registry-ONLY with a
#     single-registry N and NO parity claim. SIM-CAUGHT AUTHORING PIN: the
#     pair-block ghcr-target ban anchors on the LANE-SENTENCE TAIL (from
#     'builder-bootstrap' onward), not the whole block — the AGENTS/
#     overview bullet legitimately carries containers-build's own
#     ghcr.io/ownyourio/<image> dual-publish sentence in the SAME block
#     BEFORE the lane sentence, so a block-wide ban false-positives on the
#     correct landing tree (plan fact 10; proved red-then-green by the
#     /tmp SIM). The SKILL ban stays block-level: its lane paragraph is
#     standalone. The residue ban remains scoped to the five live lane
#     surfaces of the b9 RESIDUE tuple exactly — the workflow file,
#     .rulesync/rules, skills/cicd-container-creation, AGENTS.md, containers/ —
#     NOT repo-wide, by the two grounded R9 exemptions: containers-build's
#     own dispatch description says what is true OF IT (that file is
#     FORBIDDEN anyway), and this suite carries the banned phrases inside
#     b9's prohibition tuples as teeth, not residue (tests/ is outside the
#     sweep paths by design).
#   - b10 floors at 2 extracted run blocks (unchanged) and PRINTS the
#     count: the B-cut lane is 3 blocks (was 5); the count is a bar-reading
#     fact for review, not a hard pin, because step-splitting (e.g. keeping
#     login and walk in separate steps) is DEV's honest latitude while b6's
#     one-login pin holds.
#   - pyyaml resolves the bare `on:` key to boolean True (YAML 1.1): the
#     trigger read takes doc.get(True) or doc.get('on'); a scalar
#     `on: workflow_dispatch` and a null-value mapping are the same legal
#     trigger surface, so both parse shapes are accepted.
#   - x1 rigor stays inverted: a commented push/PR/schedule arm is banned
#     inside on: — dispatch-only is the ruling (P1), and a commented arm is
#     the uncomment one bad review away from re-arming the double-publish.
#
# Constraints: no network, no docker daemon (the lane's live proof is owner
# OL2; `docker build => no-daemon, CI-deferred` is the designed passing
# line). Needs python3+pyyaml and bash. Battery and scratch legs use
# /tmp/opencode only; the repo is never mutated by a probe.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-builder-bootstrap.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

BB=".forgejo/workflows/builder-bootstrap.yaml"

checks=0
FAILED=0

TMP=$(mktemp -d /tmp/opencode/forgejo-builder-bootstrap-test.XXXXXX) || { echo 'harness: mktemp failed' >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
# b7 is RETIRED (cf-159 F1, D79): its next-n-REQUIRED half died with the
# next-n verb itself (the verb exits 2 on any call — the live F1 proof), and
# the id burns rather than renumbering. The surviving absence halves moved
# to b12; the R-A replacements are b11/b12/b13.
group_b()  { for i in 1 2 3 4 5 6 8 9 10 11 12 13; do WANT["b$i"]=1; done; }
group_bt() { for i in 1 2 3 4 5 6 7 8 9 10 11 12 13; do WANT["bt$i"]=1; done; }
if [ "$#" -eq 0 ]; then
  group_b; group_bt
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    case "$lc" in
      b)        group_b ;;
      bt|battery) group_bt ;;
      bt1[0-3]|bt[1-9]) WANT["$lc"]=1 ;;
      b7) printf 'FAIL: b7 is RETIRED at cf-159 F1 (D79) — the next-n REQUIRED-exactly-ONCE pin died with the next-n verb (rc 2 on any call, the verb is gone from the shared script); the id stays retired, never renumbered. Ledger-era replacements: b11-b13; the dead-vocab sweep lives in b12.\n' >&2; exit 2 ;;
      b1[0-3]|b[1-9])   WANT["$lc"]=1 ;;
      *) printf 'FAIL: unknown check id %s (expected b1..b13 minus the retired b7, bt1..bt13, or groups b bt)\n' "$a" >&2; exit 2 ;;
    esac
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
run_leg() {
  local id="$1" fn="$2"
  want "$id" || return 0
  if ! "$fn"; then FAILED=$((FAILED + 1)); fi
}

# --- b1: THE ANTI-TRAP LEG — existence, parse, no-input trigger -------------
# Takes the workflow path as $1 so the battery can probe mutated copies.
leg_b1() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b1: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import re, sys, yaml

path = sys.argv[1]
raw = open(path).read()
try:
    doc = yaml.safe_load(raw)
except yaml.YAMLError as exc:
    print(f'FAIL: b1: {path} does not parse: {exc}', file=sys.stderr)
    sys.exit(1)

def need(cond, msg):
    if not cond:
        print(f'FAIL: b1: {msg}', file=sys.stderr)
        sys.exit(1)

trig = doc.get(True) or doc.get('on')
# The reduced trigger surface: workflow_dispatch and nothing else. Both the
# scalar (`on: workflow_dispatch`) and the mapping with a null/{}/value are
# the same legal shape — a scalar physically cannot carry inputs.
if isinstance(trig, dict):
    need(set(trig) == {'workflow_dispatch'},
         f'on: keys are {sorted(map(str, trig))}, expected exactly [workflow_dispatch] — a live push/PR/schedule arm double-publishes against containers-build (P1/AC1)')
else:
    need(trig == 'workflow_dispatch',
         f'trigger surface is {trig!r}, expected workflow_dispatch only (P1/AC1)')

# R1 walk: NO `inputs` mapping anywhere in the document. The owner's
# silent-empty trap was the INPUT, not the dispatch; pinning the keyset
# alone would let `workflow_dispatch: {inputs: {...}}` pass, so the whole
# tree is walked. A defaulted input was rejected by ruling — the trap's
# door left ajar.
def walk(node, where):
    if isinstance(node, dict):
        for k, v in node.items():
            need(str(k) != 'inputs',
                 f'an `inputs:` mapping exists at {where} — the reduced lane takes NO dispatch input (R1: a dispatch is the button, there is nothing to name)')
            walk(v, f'{where}.{k}')
    elif isinstance(node, list):
        for i, v in enumerate(node):
            walk(v, f'{where}[{i}]')
walk(doc, 'doc')

# x1 rigor, inverted: no commented-out trigger text in the on: block either
# — dispatch-only with no re-enable affordance (AC1).
in_on = False
region = []
for i, line in enumerate(raw.splitlines(), 1):
    if not in_on:
        if re.match(r'^(on|true|True|["\x27]on["\x27])\s*:', line, re.I):
            in_on = True
        continue
    if re.match(r'^[^#\s]', line):
        break
    region.append((i, line))
for i, line in region:
    m = re.match(r'^\s*#?\s*(push|pull_request|schedule|workflow_call|workflow_run|repository_dispatch|create|delete)\s*:', line)
    need(not m, f'on: block line {i} carries a {m.group(1) if m else "?"} arm'
                f'{" (commented)" if line.lstrip().startswith("#") else ""}: {line.strip()!r} — dispatch-only means no commented arm either (AC1/x1 rigor)')

# raw accessor greps (empty): the dispatch input's whole consumption chain.
for pat, why in ((r'forgejo\.event\.inputs', 'reads the dispatch event payload'),
                 (r'inputs\.', 'interpolates an inputs value'),
                 ('MANUAL_CONTAINERS', 'carries the old dispatch-list env var')):
    hits = re.findall(pat, raw) if pat != 'MANUAL_CONTAINERS' else raw.count(pat)
    n = len(hits) if isinstance(hits, list) else hits
    need(n == 0,
         f'{pat!r} occurs {n} time(s) in raw text — {why}; with no input there is nothing to read, and the token returning is the general lane re-entering (R1)')

# no all-expansion shape: the `all` keyword existed only for the input list.
need(re.search(r'["\x27]all["\x27]', raw) is None,
     'a quoted-all expansion shape appears — the all keyword died with the dispatch input (R1/R3); restoring it is the general lane')

conc = doc.get('concurrency')
need(isinstance(conc, dict) and conc.get('cancel-in-progress') is False,
     f'concurrency is {conc!r}, expected a mapping with cancel-in-progress: false (queue stays: capacity-1 serializes, P1 rationale)')
PY
  then
    return 1
  fi
  ok "b1: ANTI-TRAP — parses; on-keys exactly {workflow_dispatch} (scalar or null-mapping shape); NO inputs mapping anywhere in the document; no live/commented push/PR/schedule arm; accessor greps (forgejo.event.inputs / inputs. / MANUAL_CONTAINERS) and the quoted-all expansion EMPTY; concurrency queues (cancel-in-progress false) [C01 AC1, R1]"
}

# --- b2: the PARADOX GUARD, scheduling-surface form (R4) ---------------------
leg_b2() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b2: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import sys, yaml

path = sys.argv[1]
raw = open(path).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}

def need(cond, msg):
    if not cond:
        print(f'FAIL: b2: {msg}', file=sys.stderr)
        sys.exit(1)

BAKED = {'ubuntu-latest', 'ubuntu-24.04', 'docker', 'node22'}
for name, job in jobs.items():
    label = (job or {}).get('runs-on')
    need(label == 'ubuntu-22.04',
         f'{name}.runs-on is {label!r}, expected the public ubuntu-22.04 label exactly — this lane exists to mint the image the baked labels point at; any other label can schedule onto the image that is not yet published (the paradox re-entry the suite is named for)')
    s = str(label)
    need('forgejo-runner' not in s,
         f'{name}.runs-on {label!r} schedules ON the image this lane produces — the payload naming is legitimate (b8 pins it), the SCHEDULER naming it is the paradox (R4: the ban moved to the scheduling surface)')
    need(s not in BAKED, f'{name}.runs-on {label!r} is a baked-family label (the paradox, stated for the red line)')
need(raw.count('docker://') == 0,
     f'docker:// occurs {raw.count("docker://")} time(s), expected zero — a docker:// literal pins an IMAGE for the scheduler, and this file may pin only the public LABEL (P8)')
PY
  then
    return 1
  fi
  ok "b2: PARADOX GUARD on the scheduling surface (R4) — every runs-on is the public ubuntu-22.04 label exactly; no runs-on names forgejo-runner or a baked-family label; zero docker:// literals. The lifted raw ban is b8's job: the image may be the PAYLOAD, never the scheduler (mutation-probed by bt1/bt10) [C01 AC2]"
}

# --- b3: the bare membership as the ONLY guard clause -------------------------
leg_b3() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b3: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import re, sys, yaml

path = sys.argv[1]
raw = open(path).read()
doc = yaml.safe_load(raw)
jobs = (doc or {}).get('jobs') or {}

def need(cond, msg):
    if not cond:
        print(f'FAIL: b3: {msg}', file=sys.stderr)
        sys.exit(1)

MEMBER = "contains(vars.ROLE, 'prod')"

def clauses(expr):
    return [c.strip() for c in str(expr).split('&&')]

# The clause-list pin (chunk b3): for EVERY job, the guard is exactly the
# bare membership — nothing before it (null-widen), nothing after it. A
# second job or a compound guard is the general lane's detect/publish pair.
for name, job in jobs.items():
    expr = (job or {}).get('if')
    need(expr is not None, f'{name} carries no if: guard — the narrow prod membership must decide the single job')
    need(clauses(expr) == [MEMBER],
         f'{name}.if is {expr!r}, expected exactly [{MEMBER!r}] — narrow on unset (P3 fail-safe class), and with one job there is no matrix and nothing to skip (R2)')

all_exprs = [str(j.get('if') or '') for j in jobs.values() if isinstance(j, dict)]
all_exprs += [str(s.get('if') or '') for j in jobs.values() if isinstance(j, dict)
              for s in (j.get('steps') or []) if isinstance(s, dict) and 'if' in s]
for e in all_exprs:
    need(not re.search(r'vars\.ROLE\s*[=!]=\s*null', e),
         f'a guard carries the null-widen clause ({e!r}) — widen-on-unset would let an unset-ROLE dev instance mint calendar tags (P3 rejected)')
    need(not re.search(r"vars\.ROLE\s*[=!]=\s*['\"]", e),
         f'a guard compares ROLE to a string ({e!r}) — equality polarity is retired (AGENTS hard rule)')
    need('forgejo.server_url' not in e, f'a guard reads forgejo.server_url ({e!r}) — instance decisions are ROLE-only (g1 law, re-pinned here)')
    need('fromjson' not in e.lower(), f'a guard uses fromJSON ({e!r}) — a guard error fails the job; nothing is parsed here anymore (R2)')
    need('startsWith' not in e, f'a guard uses startsWith ({e!r}) — the URL guard is retired repo-wide')

# The matrix-skip clause is BANNED outright (R2): a dangling needs/matrix
# reference with no matrix behind it.
need(re.search(r"!=\s*['\"]\[\]['\"]", raw) is None,
     "a '!= []' skip clause appears — it referenced the detect output; with no detect job and no matrix it is a dangling reference, and its return is the general lane (R2)")

for pat in ('git.spencerslab.com', 'git.scifi.farm', 'github.com/', '@github.com', 'startsWith(forgejo.server_url'):
    need(raw.count(pat) == 0, f'{pat!r} occurs {raw.count(pat)} time(s) in raw text (comments included), expected zero — g1\'s no-URL law re-pinned with this file\'s own suite, not by g1\'s grace alone')
PY
  then
    return 1
  fi
  ok "b3: guard law — every job's if is exactly the bare contains(vars.ROLE, 'prod') membership; no widen/equality/server_url/fromJSON/startsWith in any if; the '!= []' matrix-skip clause is banned (dangling with no matrix); g1's URL substrings absent from raw text [C01 AC3, P3, R2]"
}

# --- b4: the single job and the absence of every flow carrier ------------------
leg_b4() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b4: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import re, sys, yaml

doc = yaml.safe_load(open(sys.argv[1]))
jobs = (doc or {}).get('jobs') or {}

def need(cond, msg):
    if not cond:
        print(f'FAIL: b4: {msg}', file=sys.stderr)
        sys.exit(1)

need(set(jobs) == {'publish'},
     f'jobs keys are {sorted(jobs)}, expected exactly [publish] — the detect job died with the dispatch input; ONE job remains (R2; the name stays because b5/b6/b10 anchor on it)')

BAN_KEYS = ('strategy', 'matrix', 'needs', 'outputs', 'timeout-minutes', 'container', 'services')
def sweep(node, where):
    if isinstance(node, dict):
        for k, v in node.items():
            need(str(k) not in BAN_KEYS,
                 f'{where} carries a {k}: key — no fan-out, no inter-job wiring, no outputs carrier, no job container/services, no per-file timeout in the single-purpose lane (R2, P8, fact 10)')
            sweep(v, f'{where}.{k}')
    elif isinstance(node, list):
        for i, v in enumerate(node):
            sweep(v, f'{where}[{i}]')
sweep(doc, 'doc')

carriers = []
def collect(node, where):
    if isinstance(node, str):
        if 'fromjson' in node.lower():
            carriers.append((where, node))
    elif isinstance(node, dict):
        for k, v in node.items():
            collect(v, f'{where}.{k}')
    elif isinstance(node, list):
        for i, v in enumerate(node):
            collect(v, f'{where}[{i}]')
collect(doc, 'doc')
need(not carriers,
     f'{len(carriers)} fromJSON carrier(s) {carriers[:2]!r} — nothing parses a runtime list here anymore (R2); the count is zero, not restricted')

raw = open(sys.argv[1]).read()
n = raw.count('matrix.')
need(n == 0,
     f'the matrix. accessor occurs {n} time(s), expected zero — a templated matrix value is the general lane re-entering (AC1 accessor law; bt7 trips here as documented collateral)')

uses = {s['uses'] for job in jobs.values() for s in (job or {}).get('steps', [])
        if isinstance(s, dict) and 'uses' in s}
need(uses == {'actions/checkout@v7'}, f'uses set is {sorted(uses)}, expected exactly actions/checkout@v7 (mirror-inventory law, D8)')
for job in jobs.values():
    for s in (job or {}).get('steps', []):
        if isinstance(s, dict) and 'uses' in s:
            w = s.get('with') or {}
            need('fetch-depth' not in w,
                 f'a checkout carries with: fetch-depth — no diff range exists here (dispatch names nothing), so the depth-0 cost containers-build pays must not be copied (C01 Tasks: shallow only)')
PY
  then
    return 1
  fi
  ok 'b4: single job `publish` — jobs exactly {publish}; zero strategy/matrix/needs/outputs/timeout-minutes/container:/services: keys anywhere; zero fromJSON carriers; the matrix. accessor absent; uses is checkout@v7 only and shallow [C01 AC1/AC3, R2]'
}

# --- b5: single-registry calendar law + the F1 semantic push pin -----------------
leg_b5() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b5: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import re, shlex, sys, yaml

doc = yaml.safe_load(open(sys.argv[1]))
jobs = (doc or {}).get('jobs') or {}
steps_txt = [str(s.get('run', '')) for s in ((jobs.get('publish') or {}).get('steps') or [])
             if isinstance(s, dict) and 'run' in s]
raw = open(sys.argv[1]).read()

def need(cond, msg):
    if not cond:
        print(f'FAIL: b5: {msg}', file=sys.stderr)
        sys.exit(1)

need(steps_txt, 'publish has no run steps — the calendar law is unpinnable (C01 Tasks name the forge walk step + the build/push step)')

statements = []
for text in steps_txt:
    buf = ''
    for ln in text.splitlines():
        st = ln.strip()
        if st.endswith('\\'):
            buf = (buf + ' ' + st[:-1].strip()).strip()
            continue
        if st or buf:
            statements.append((buf + ' ' + st).strip())
        buf = ''

def side(stmt):
    low = stmt.lower()
    if 'ghcr' in low:
        return 'ghcr'
    if 'forge' in low:
        return 'forge'
    return None

# t11 methodology on the surviving side only: every registry read answers
# absence as an HTTP code, never a fail-flag, and the walk lives inside the
# forge list-200 branch. The ghcr parity walk is the banned shape (OQ-1=B):
# no pull-token nesting, no 200-without-token guard to keep — their absence
# is pinned here and by b12's read ban.
reads = [s for s in statements if 'curl' in s and ('tags/list' in s or 'manifests/' in s or 'ghcr.io/token' in s)]
need(reads, 'no curl read of a registry endpoint in publish — N is registry-derived (P5)')
def fail_flag(call):
    try:
        toks = shlex.split(call)
    except ValueError:
        toks = call.split()
    for t in toks:
        if t in ('--fail', '--fail-with-body'):
            return t
        if t.startswith('-') and not t.startswith('--') and 'f' in t[1:]:
            return t
    return None
for c in reads:
    need(fail_flag(c) is None, f'the registry read {c.strip()!r} carries a fail-flag — absence arrives as an HTTP code (401/403/404 are the tolerated forge-side codes) and a fail-flagged read dies before the calendar parse can classify it (41-suite major-2 posture, surviving on the one side)')
    need('%{http_code}' in c, f'the registry read {c.strip()!r} does not capture the HTTP code — mirrored tolerance posture')

joined = '\n'.join(steps_txt)
defaults = re.findall(r'(?m)^[ \t]*n_forge=1[ \t]*(#.*)?$', joined)
need(len(defaults) >= 1, f'{len(defaults)} forge n=1 default line(s), expected one (single-registry walk, OQ-1=B)')
need('n_ghcr=1' not in joined, 'an n_ghcr default line survives — OQ-1=B ruled the ghcr walk away, its per-side default is the parity walk returning')
# The F1 repair (D79, ruling R-A) killed the next-n verb — a calendar parse
# that rides the shared script is exactly what a recovery lane whose whole
# purpose is a broken shared state may not depend on. The walk's N base now
# derives INLINE in this lane (b11 pins the shape, b13 runs it), so the
# verb's bytes are dead vocabulary here (b12 sweeps the file); the month
# still fixes exactly once (date +%y.%m count pin below) and feeds both the
# parse and the trio via calendar.env.
nncalls = [s for s in statements if 'next-n' in s]
need(not nncalls,
     f'{len(nncalls)} next-n call(s), expected ZERO — the verb is dead (the shared script exits 2 on it; the F1 live proof) and the lane parses its own registry calendar inline (D79 R-A; a surviving call is a DOA detect step that dies inside the list-200 branch)')
need(not any('YYMM=' in s for s in statements),
     'a YYMM= env prefix survives — that prefix only ever fed the dead next-n verb; the inline parse reads $month directly')

lines = joined.splitlines()
def if_block(pred):
    for i, ln in enumerate(lines):
        if re.match(r'^[ \t]*if\b', ln) and pred(ln):
            ind = len(ln) - len(ln.lstrip())
            j = i + 1
            while j < len(lines):
                s = lines[j]
                if len(s) - len(s.lstrip()) <= ind and s.strip().startswith(('elif', 'else', 'fi')):
                    break
                j += 1
            return i, j
    return None
blk = if_block(lambda ln: 'forge' in ln.lower() and 'list' in ln and '200' in ln)
need(blk, 'no forge-side list-200 branch — the existence walk may run only where the tags/list read answered 200')
walk = '\n'.join(lines[blk[0] + 1:blk[1]])
need(re.search(r'(?m)^[ \t]*while\b', walk) and 'manifests/' in walk,
     'the forge advance-walk (while + manifests) must sit inside its list-200 branch')
tol = [ln for ln in lines if 'forge' in ln.lower() and '_code' in ln and all(code in ln for code in ('401', '403', '404'))]
need(tol, 'no forge-side 401/403/404 tolerance branch — anything else than those codes stays fatal')
need(if_block(lambda ln: 'ghcr' in ln.lower() and 'list' in ln and '200' in ln) is None,
     'a ghcr list-200 branch survives — OQ-1=B ruled the parity walk away, its branch is the banned shape (b12 sweeps the code lines too)')

# r2 methodology: the walk finishes before the first push.
push_i = [i for i, s in enumerate(statements) if 'docker push' in s]
read_i = [i for i, s in enumerate(statements) if s in reads]
need(push_i, 'no docker push in publish — the lane must publish')
need(max(read_i) < min(push_i), 'a registry read or walk sits after the first docker push — the calendar walk must complete before any publish (AC2)')

# single-registry N + fixed month + three-tag trio + the one forge chain
need(re.search(r'n=\$n_forge\b', joined), 'no n=$n_forge derivation — the calendar N is the single-registry walk (OQ-1=B)')
need('n=$n_ghcr' not in joined and re.search(r'n_forge["\x27]?\s*-gt', joined) is None,
     'union-max math survives — B retired the ghcr side')
need(raw.count('date +%y.%m') == 1, f'date +%y.%m occurs {raw.count("date +%y.%m")} time(s), expected exactly 1 (the month is fixed once per job and shared via calendar.env, mirrored)')
need(re.search(r'echo "month=\$month" > calendar\.env', joined), 'the fixed month is never written to calendar.env (the family mechanism the walk and the build both read)')

def has_cal(text):
    return '$month' in text or '%y.%m' in text

push_lines = {'ghcr': [], 'forge': []}
push_lists = {'ghcr': [], 'forge': []}
stack = []
for i, s in enumerate(statements):
    if s.startswith('#'):
        continue
    m = re.match(r'^for\b[^;]*\bin\b(.*)$', s)
    if m:
        stack.append(re.sub(r';\s*do\s*$', '', m.group(1)).strip())
    elif re.match(r'^done\b', s) and stack:
        stack.pop()
    if 'docker push' in s:
        a = side(s) or (side(stack[-1]) if stack else None)
        need(a is not None, f'unattributable docker push: {s!r} — every push must carry its side token in the line or its enclosing for: list (r3 method; the side token is how a restored ghcr-attributed chain gets named — the B lane ships exactly one attributed chain)')
        push_lines[a].append((i, s))
        if stack:
            push_lists[a].append(stack[-1])
need(push_lines['forge'] and not push_lines['ghcr'], 'the push chains must be the forge chain ALONE — any ghcr-attributed push is the R-B shape returning (OQ-1=B)')

assignments = {}
for s in statements:
    if '=' in s and not s.startswith('#'):
        assignments.setdefault(s.split('=', 1)[0].strip(), s)
PREFIX = {'forge': 'curatedforest'}
for token, lines_t in (('forge', push_lines['forge']),):
    chain = [s for _, s in lines_t] + push_lists[token]
    seen = set()
    for _ in range(3):
        names = {v for text in chain for v in re.findall(r'\{?(\w+)\}?', text)} - seen
        seen |= names
        chain += [assignments[v] for v in names if v in assignments]
    blob = '\n'.join(chain)
    need(PREFIX[token] in blob, f'the {token} push chain builds no image-qualified reference ({PREFIX[token]}<image>) (t8 chain discipline)')
    need('latest' in blob and re.search(r'\bmain\b', blob) and has_cal(blob),
         f'the {token} push chain does not reach all three tags (calendar + latest + main, the trio the single target carries, AC2)')

# no skip-if-exists logic in any runnable line (the lane's own comments may
# state the law by name — the ban reads code, not prose); the N+1 law travels
# with the file's own text.
code_only = '\n'.join(ln for ln in raw.splitlines() if not ln.strip().startswith('#'))
need(not re.search(r'(?i)skip[- _]?if[- _]?exists|already (pushed|published)|tag exists', code_only),
     'a skip-if-exists shape appears in code — every successful publish mints a fresh N; skipping would freeze the line (P5)')

# F1 (base review, closed HERE per R7): the LEXICAL ban above only sees the
# skip vocabulary. The semantic forms it cannot see are closed structurally —
# the C01 review MINOR's B1 probe (`if docker manifest inspect ...; then
# continue; fi` inside the chain body) is exactly this gap. Three teeth: (1)
# a docker push is legal only when its control stack is EXACTLY its for-chain
# — an if/while/case wrapper anywhere above it (around the whole chain) is a
# conditional publish; (2) inside a chain body no statement may skip: a
# continue/break is the guard-before-push flow freeze; (3) inside a chain
# body no statement may probe tag existence (docker manifest inspect, a
# /manifests/ read) — the walked N is the only arbiter. bt3/bt4 mutate the
# wrapper and restored-arm shapes to prove the leg bites; the landed lane
# carries none of these shapes.
for text in steps_txt:
    ctrl = []
    for ln in text.splitlines():
        st = ln.strip()
        if not st or st.startswith('#'):
            continue
        if re.match(r'^for\b', st):
            ctrl.append('for')
        elif re.match(r'^(while|until)\b', st):
            ctrl.append('loop')
        elif re.match(r'^(if|case)\b', st):
            ctrl.append('branch')
        elif re.match(r'^(done|fi|esac)\b', st):
            if ctrl:
                ctrl.pop()
        if 'for' in ctrl:
            need(re.match(r'^(continue|break)\b', st) is None,
                 f'chain-body skip-flow {st[:90]!r} (control stack {ctrl}) — nothing inside a push chain may skip iterations; a conditional continue/break is the guard-before-push semantic skip the lexical ban cannot see (F1/R7)')
            need('docker manifest inspect' not in st and '/manifests/' not in st,
                 f'chain-body tag-probe {st[:90]!r} (control stack {ctrl}) — nothing inside a push chain may ask whether a tag is taken; the walked N is the only arbiter, a probe-guarded chain is a semantic skip-if-exists (F1/R7)')
        if 'docker push' in st:
            need(ctrl == ['for'],
                 f'docker push {st[:90]!r} is not DIRECTLY inside its for-chain with nothing wrapped around it (control stack {ctrl}) — every push must be UNCONDITIONAL; any if/while/case wrapper above the push is a semantic skip-if-exists (F1/R7)')

need(re.search(r'(?i)(n\s*\+\s*1|advance until|gaps?[ ,;]?[^.\n]*never[^.\n]*clobber)', raw),
     'the file never states the registry-max-walk / gaps-never-clobbers law (launch pin: re-dispatch mints N+1 — the law text travels with the lane)')

# the forge-side API reads are TLS (the PAT must not ride http; r5 shape-4
# distilled to the hazard it guards): any curl whose statement literally
# builds a /v2/ URL on a forge-named variable must wear the scheme.
for s in statements:
    if 'curl' in s and '/v2/' in s and 'forge' in s.lower() and '$' in s:
        need('https://' in s, f'curl reads a forge /v2/ endpoint over a scheme-less URL ({s[:110]!r}) — curl defaults to http and would ship FORGE_PUSH_TOKEN in cleartext (the scheme law, surviving on the one side)')
PY
  then
    return 1
  fi
  ok "b5: calendar law, single-registry + F1 closed — the forge walk with tolerance posture inside its list-200 branch (no ghcr branch may exist), every read before the first push, one fixed month via calendar.env, the N derived from the forge walk alone with union math banned, the three-tag trio reached by the one attributed forge chain, NO skip-if-exists lexically AND every docker push unconditionally in its for-chain, N+1 law text present [C01 AC2, P5, R7; OQ-1=B]"
}

# --- b6: the shrunk NO-PEER closed set (R-B + OQ-1=B) ----------------------------
leg_b6() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b6: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import re, sys, yaml

path = sys.argv[1]
raw = open(path).read()
doc = yaml.safe_load(raw)
jobs = (doc or {}).get('jobs') or {}

def need(cond, msg):
    if not cond:
        print(f'FAIL: b6: {msg}', file=sys.stderr)
        sys.exit(1)

# Boundary-anchored extraction (t7 discipline): PAT -> PATX is a DIFFERENT
# identifier, and FORGE_PUSH_TOKEN_DEV must not pass as FORGE_PUSH_TOKEN.
secrets = set(re.findall(r'\bsecrets\.([A-Za-z_][A-Za-z0-9_]*)', raw))
vars_ = set(re.findall(r'\bvars\.([A-Za-z_][A-Za-z0-9_]*)', raw))
need(secrets == {'FORGE_PUSH_TOKEN'},
     f'secrets.* set is {sorted(secrets)}, expected FORGE_PUSH_TOKEN ALONE — the credential surface is CLOSED and shrunk by the owner rulings 2026-11-22 (R-B + OQ-1=B; P4\x27 lineage): the lane holds no ghcr credential of any name; a new secret needs a new ruling, and it reddens here first')
need(vars_ == {'ROLE', 'DEBUG'},
     f'vars.* set is {sorted(vars_)}, expected exactly ROLE + DEBUG (the C02 gate variable is the lane\'s only second variable — it carries no registry, so the P4\x27 no-second-registry law holds; C02 task d)')
for tok in ('GHCR_PUSH_PAT', 'PUSH_TOKEN_GH', 'FORGE_DEV_REGISTRY', 'FORGE_PUSH_TOKEN_DEV',
             'PUSH_URL_DEV', 'PUSH_TOKEN_DEV', 'scifi.farm', 'spencerslab'):
    need(raw.count(tok) == 0,
         f'{tok!r} occurs {raw.count(tok)} time(s) in raw text, comments included, expected zero — the two ghcr credential names are retired on this lane (R-B deletes the arm, so R-A never renames it; naming a dead key would relitigate the surface b6 closes), and any second-instance name, minted or literal, is the peer arm the ruling rejected')

logins = [ln.strip() for ln in raw.splitlines() if 'docker login' in ln and not ln.strip().startswith('#')]
need(len(logins) == 1, f'{len(logins)} docker login lines, expected exactly 1 (the derived forge host only — OQ-1=B)')
need(not any('ghcr' in l for l in logins), 'a login reaches ghcr — the R-B shape returned')
need(any(re.search(r'\$\{?forge_registry', l) for l in logins), 'no login reaches the derived $forge_registry host')

def side(stmt):
    low = stmt.lower()
    if 'ghcr' in low:
        return 'ghcr'
    if 'forge' in low:
        return 'forge'
    return None
statements = []
for text in (str(s.get('run', '')) for job in jobs.values() for s in (job or {}).get('steps', [])
             if isinstance(s, dict) and 'run' in s):
    buf = ''
    for ln in text.splitlines():
        st = ln.strip()
        if st.endswith('\\'):
            buf = (buf + ' ' + st[:-1].strip()).strip()
            continue
        if st or buf:
            statements.append((buf + ' ' + st).strip())
        buf = ''
sides = []
stack = []
for s in statements:
    if s.startswith('#'):
        continue
    m = re.match(r'^for\b[^;]*\bin\b(.*)$', s)
    if m:
        stack.append(re.sub(r';\s*do\s*$', '', m.group(1)).strip())
    elif re.match(r'^done\b', s) and stack:
        stack.pop()
    if 'docker push' in s:
        a = side(s) or (side(stack[-1]) if stack else None)
        need(a is not None, f'unattributable docker push: {s!r} — the forge-only pin needs every push side-named (b5 shares the method)')
        sides.append(a)
need(set(sides) == {'forge'},
     f'push sides are {sorted(set(sides))}, expected exactly forge — one registry is the ruling (OQ-1=B); a second side name is the R-B arm returning (P4\x27 lineage); the chain SHAPE is b5\x27s law, not this leg\x27s')
PY
  then
    return 1
  fi
  ok "b6: closed surface, SHRUNK — secrets.* exactly FORGE_PUSH_TOKEN alone, vars.* exactly ROLE, both ghcr credential names raw-banned comments-included, zero second-instance names anywhere, exactly ONE login on the derived forge host and one push side (forge) — the lane holds no ghcr credential of any name; a future cross-host arm reddens HERE (owner rulings 2026-11-22, R-B + OQ-1=B; P4' lineage) [C01 AC1]"
}

# --- b7: RETIRED at cf-159 F1 (D79) ------------------------------------------
# b7 pinned next-n REQUIRED exactly ONCE as the owner's named tooth. F1
# proved the verb itself DOA (builder-bootstrap.yaml called it; it exits 2),
# and D79 ruled the repair R-A: the lane parses its own registry calendar
# INLINE, detector-independent, because this lane exists for exactly the
# runs where shared state is the broken thing. The REQUIRED half died with
# the verb; the surviving absence halves (detect-mode ban, ghcr code-read
# ban, all-expansion/sanitize/pr- bans, no scripts/ writes) moved to b12,
# the walk+tolerance pins live in b5, the R-A shape pins are b11/b13, and
# the dead-vocab sweep naming this file is b12. The id burns — never
# renumbered; the argv parser refuses b7 with rc 2.

# --- b8: the fixed target (repurposed — no input to exercise behaviorally) --------
leg_b8() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b8: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import re, shlex, sys, yaml

path = sys.argv[1]
raw = open(path).read()
doc = yaml.safe_load(raw)
jobs = (doc or {}).get('jobs') or {}

def need(cond, msg):
    if not cond:
        print(f'FAIL: b8: {msg}', file=sys.stderr)
        sys.exit(1)

statements = []
for job in jobs.values():
    for s in (job or {}).get('steps', []):
        if isinstance(s, dict) and 'run' in s:
            buf = ''
            for ln in str(s.get('run', '')).splitlines():
                st = ln.strip()
                if st.endswith('\\'):
                    buf = (buf + ' ' + st[:-1].strip()).strip()
                    continue
                if st or buf:
                    statements.append((buf + ' ' + st).strip())
                buf = ''

builds = [s for s in statements if re.match(r'^docker build ', s)]
need(len(builds) == 1,
     f'{len(builds)} docker build command lines, expected exactly 1 — the single-purpose lane mints ONE image (R4; buildx lines are excluded by the command anchor)')
if builds:
    try:
        toks = shlex.split(builds[0])
    except ValueError:
        toks = builds[0].split()
    need(toks[-1] == 'containers/forgejo-runner',
         f'the build context is {toks[-1]!r}, expected exactly containers/forgejo-runner — the fixed target IS the ruling (a templated or variable context is the general lane)')

n_ghcr = raw.count('ownyourio/forgejo-runner')
n_own = raw.count('curatedforest/forgejo-runner')
need(n_ghcr == 0 and n_own >= 1,
     f'image refs: ownyourio/forgejo-runner x{n_ghcr} (expected 0 — no ghcr arm, OQ-1=B), curatedforest/forgejo-runner x{n_own} (expected >= 1 — the single push target names the build image)')

for tok in ('picked', 'MANUAL_CONTAINERS', 'matrix.', 'containers/*', 'ghcr_image', 'ghcr_tags', 'ghcr.io'):
    need(raw.count(tok) == 0,
         f'{tok!r} occurs {raw.count(tok)} time(s), expected zero — every name-carrier shape (variable, matrix, glob loop) died with the input and every ghcr ref shape with R-B: any of them returning means a lane that could name ANOTHER container or ANOTHER registry (R4; OQ-1=B)')
code_lines = [ln for ln in raw.splitlines() if ln.strip() and not ln.strip().startswith('#')]
carrier = [ln.strip() for ln in code_lines if re.search(r'(?i)[a-z0-9_]*container[a-z0-9_]*\s*=\s*["\x27$]', ln)]
need(not carrier,
     f'a container-name variable assignment appears in code: {carrier[:2]!r} — the target is fixed by the ruling, not carried by a variable')
PY
  then
    return 1
  fi
  ok "b8: FIXED TARGET, ghcr ban absolute — exactly one docker build with final context containers/forgejo-runner; the forge ref names curatedforest/forgejo-runner while the ghcr payload substring counts ZERO file-wide and no ghcr_image/ghcr_tags/ghcr.io shape appears (OQ-1=B: the only home the payload string had was the deleted read step); zero name-carrier shapes (picked/MANUAL_CONTAINERS/matrix./containers-glob/container= variable) anywhere [C01 AC1/AC2, R4]"
}

# --- b9: the doc law pair, rewritten to the single-registry truth ----------------
leg_b9() {
  if ! python3 - <<'PY'
import os, re, sys

BB = '.forgejo/workflows/builder-bootstrap.yaml'
DOCS = ('AGENTS.md', '.rulesync/rules/overview.md',
        'skills/cicd-container-creation/SKILL.md', 'containers/forgejo-runner/README.md')
PAIR = ('AGENTS.md', '.rulesync/rules/overview.md')
LANE = 'skills/cicd-container-creation/SKILL.md'
README = 'containers/forgejo-runner/README.md'
# The five live lane-wording surfaces (plan fact 6 / R9): the residue pin
# greps EXACTLY these — build-containers.yaml's own dispatch description is
# exempt (true about itself, file FORBIDDEN) and tests/ is exempt (this
# suite carries the phrases inside b9's prohibition tuples: teeth, not
# residue). History folders are dated record, not lies.
RESIDUE = (BB, '.rulesync/rules', 'skills/cicd-container-creation', 'AGENTS.md', 'containers')
BANNED = ('any named container', "any container's", 'name the containers')
EMPTY_LIST = re.compile(r'(?i)\bempty list\b')
NOINPUT = re.compile(r'(?i)(no input|takes nothing|without any input|inputless|no dispatch input)')

def blocks(text):
    return [' '.join(b.lower().split()) for b in re.split(r'\n\s*\n', text)]

errs = []
texts = {}
for f in DOCS + (BB,):
    try:
        texts[f] = open(f).read()
    except OSError as exc:
        errs.append(f'cannot read {f}: {exc}')

# 1. The residue sweep (the Commands-bar grep, encoded): the three
#    general-lane phrases and the empty-list clause are gone from EVERY
#    live lane surface.
if not errs:
    for path in RESIDUE:
        files = []
        if os.path.isfile(path):
            files.append(path)
        else:
            for dirpath, _dn, filenames in os.walk(path):
                for name in filenames:
                    files.append(os.path.join(dirpath, name))
        for fp in sorted(files):
            try:
                body = open(fp).read()
            except (UnicodeDecodeError, OSError):
                continue  # binary or unreadable: not prose, cannot lie
            for phrase in BANNED:
                if phrase in body:
                    errs.append(f'{fp}: still claims the general lane ({phrase!r}) — no live surface may describe any-container service after the reduction (fact 6)')
            if EMPTY_LIST.search(body):
                errs.append(f'{fp}: still carries an empty-list law clause — the empty-list law died with the dispatch input (R9)')

if not errs:
    # 2. The five-workflow law pair: source + generated twin carry it
    #    together (rulesync discipline), each naming builder-bootstrap in
    #    the narrow class. R8: the enumeration is UNCHANGED — the file
    #    persists, the family stays five.
    for f in PAIR:
        if not any(('five' in b and '.forgejo' in b and 'builder-bootstrap' in b and 'narrow' in b)
                   for b in blocks(texts[f])):
            errs.append(f'{f}: no single block states the FIVE-workflow enumeration with builder-bootstrap in the narrow class (P7′ — unchanged by the reduction; ci-surface t1 is the byte-frozen five-set neighbor)')
    # 3. The PAIR lane block must name the build image (single purpose):
    #    the block carrying the lane with its recovery/dispatch wording
    #    pairs it with forgejo-runner.
    for f in PAIR:
        lane_blocks = [b for b in blocks(texts[f])
                       if 'builder-bootstrap' in b and ('recovery lane' in b or 'dispatch-driven' in b or '(re)mints' in b)]
        if not lane_blocks:
            errs.append(f'{f}: no lane block identifies builder-bootstrap as the recovery lane — the law sentence moved somewhere the pair pin cannot read')
        for b in lane_blocks:
            if 'forgejo-runner' not in b and 'build image' not in b:
                errs.append(f'{f}: the builder-bootstrap lane block does not name the build image (containers/forgejo-runner) it (re)mints — single purpose is the ruling (R9)')
            tail = b[b.index('builder-bootstrap'):]
            if 'ghcr.io/ownyourio' in tail or ('ghcr' in tail and 'only' not in tail and 'alone' not in tail):
                errs.append(f'{f}: the builder-bootstrap lane block still claims a ghcr target/parity — the lane is single-registry (OQ-1=B)')
    # 4. SKILL names the lane with its REAL surface: no-input dispatch,
    #    the building instance's own registry ONLY (no ghcr arm), the
    #    build image (fact 7g discipline: the doc moves must not drift
    #    the target list). The SKILL ban reads block-level: its lane
    #    paragraph is standalone (chunks/C01.md).
    skill_lane = [b for b in blocks(texts[LANE]) if 'builder-bootstrap' in b]
    if not skill_lane:
        errs.append(f'{LANE}: no block names the builder-bootstrap lane anymore')
    for b in skill_lane:
        ok_pos = ('dispatch' in b and ('own registry' in b or 'building instance' in b)
                  and ('only' in b or 'alone' in b)
                  and NOINPUT.search(b) and ('forgejo-runner' in b or 'build image' in b))
        if 'ghcr.io/ownyourio' in b or 'to ghcr' in b:
            ok_pos = False
        if not ok_pos:
            errs.append(f'{LANE}: the lane block does not pair builder-bootstrap with the no-input dispatch, the own-registry-ONLY single-registry target, and the build image it mints (R9 single-purpose truth + OQ-1=B single-registry truth)')
    # 5. README byte-kept: the base deviation-2 fix ALREADY wrote it
    #    single-purpose-true, so its claims pin here while the file stays
    #    untouched (the bar's git-diff proof is the byte half).
    for f in DOCS:
        m = re.search(r'(?i)\bfour\b[^.\n]{0,60}`?\.forgejo', texts[f])
        if m:
            errs.append(f'{f}: still claims a four-workflow .forgejo family ({m.group(0)!r}) — the sentence goes false the moment the lane file exists (fact 8)')
    if not any('builder-bootstrap' in b and '22.04' in b for b in blocks(texts[README])):
        errs.append(f'{README}: the correction does not pair the builder-bootstrap lane with the public act-22.04 image it rides (C01 Tasks: the dated pointer)')
    if not any('builder-bootstrap' in b and 'mints this image' in b for b in blocks(texts[README])):
        errs.append(f'{README}: the single-purpose truth (the lane is what mints THIS image when the baked reference is missing) moved — the byte-keep proof means this claim stays exactly as the base run landed it')
    # 6. x3 per-line rule, local mirror on the three gated prose carriers.
    for f in PAIR + (LANE,):
        for i, ln in enumerate(texts[f].splitlines(), 1):
            if 'docker-build.yaml' in ln and 'workflow_dispatch' not in ln:
                errs.append(f'{f}:{i} names docker-build.yaml without workflow_dispatch — x3 line rule re-asserted here')
    # 7. The NO-PEER ruling travels with the docs (survives unchanged): the
    #    coined peer names never enter any doc surface, and no block
    #    naming the lane may claim a second-instance target.
    for f in DOCS:
        for tok in ('FORGE_DEV_REGISTRY', 'FORGE_PUSH_TOKEN_DEV', 'PUSH_URL_DEV', 'PUSH_TOKEN_DEV'):
            if tok in texts[f]:
                errs.append(f'{f}: carries {tok} — a peer-arm identifier has no home in any doc surface (P4\x27)')
        for b in blocks(texts[f]):
            if 'builder-bootstrap' in b and re.search(r'(?i)scifi\.farm|spencerslab|(dev|peer|second|cross)[ -]registry', b):
                errs.append(f'{f}: a builder-bootstrap block claims a peer/dev/second-registry target — the lane publishes the building instance\x27s own registry ONLY (owner ruling 2026-11-22)')

if errs:
    for e in errs:
        print(f'FAIL: b9: {e}', file=sys.stderr)
    sys.exit(1)
PY
  then
    return 1
  fi
  ok "b9: doc law pair at the SINGLE-REGISTRY truth — residue grep (any named container / any container's / name the containers / empty-list clause) EMPTY over exactly the five live lane surfaces (R9's two grounded exemptions encoded by the scoped path list); overview+AGENTS keep the five-workflow narrow-class enumeration, name the build image, and their lane-sentence TAILS say own-registry-ONLY with no ghcr target/parity claim (TAIL-scoped pin: containers-build's legitimate dual sentence shares the block — SIM fact 10); SKILL pairs the lane with the no-input dispatch + own-only alone + no-ghcr-arm; README byte-keeps its single-purpose claims; four-workflow ban, x3 rule and peer-claim bans unchanged [C01 AC5, R8/R9; OQ-1=B]"
}

# --- b10: embedded run syntax ----------------------------------------------------
leg_b10() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b10: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  local dir="$TMP/b10"
  rm -rf "$dir"; mkdir -p "$dir"
  local n
  n=$(python3 - "$f" "$dir" <<'PY' || echo 0
import os, sys, yaml
doc = yaml.safe_load(open(sys.argv[1]))
n = 0
for jname, job in ((doc or {}).get('jobs') or {}).items():
    for i, s in enumerate((job or {}).get('steps', [])):
        if isinstance(s, dict) and 'run' in s:
            n += 1
            with open(os.path.join(sys.argv[2], f'{jname}-{i}.sh'), 'w') as fh:
                fh.write(str(s['run']))
print(n)
PY
)
  [ "$n" -ge 2 ] || { printf 'FAIL: b10: extracted %s run block(s), expected at least the walk+push pair (floor unchanged; the B-cut lane reads 3, was 5 — the count below is the bar fact)\n' "$n" >&2; return 1; }
  local b
  for b in "$dir"/*.sh; do
    bash -n "$b" || { printf 'FAIL: b10: the embedded run block %s is not bash -n clean\n' "$(basename "$b")" >&2; return 1; }
  done
  ok "b10: all $n embedded run blocks parse under bash -n (every run step is plain shell, the family steps law; B-cut expectation is 3 blocks — was 5, floor is >= 2)"
}

# --- b11: R-A inline calendar N derivation (the D79 repair shape) -----------------
# The F1 repair lives entirely inside the login/derive step's list-200 branch:
# a month-anchored parse of the tags/list body, a max scan, plus-one, and the
# existing bounded walk. Pinned pattern-wise (dev keeps honest latitude on the
# scan spelling); the arithmetic and month anchoring are EXECUTED in b13.
leg_b11() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b11: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import re, sys, yaml

doc = yaml.safe_load(open(sys.argv[1]))
jobs = (doc or {}).get('jobs') or {}

def need(cond, msg):
    if not cond:
        print(f'FAIL: b11: {msg}', file=sys.stderr)
        sys.exit(1)

steps = [str(s.get('run', '')) for job in jobs.values() for s in (job or {}).get('steps', [])
         if isinstance(s, dict) and 'run' in s]
det = [t for t in steps if 'tags/list' in t]
need(len(det) == 1, f'{len(det)} steps carry the tags/list read, expected exactly the one login/derive step — the R-A repair is a fold inside that step, not a new step (the lane stays a three-block flow)')
lines = det[0].splitlines()

def if_block(pred):
    for i, ln in enumerate(lines):
        if re.match(r'^[ \t]*if\b', ln) and pred(ln):
            ind = len(ln) - len(ln.lstrip())
            j = i + 1
            while j < len(lines):
                s = lines[j]
                if s.strip() and len(s) - len(s.lstrip()) <= ind and s.strip().startswith(('elif', 'else', 'fi')):
                    break
                j += 1
            return i, j
    return None

blk = if_block(lambda ln: 'forge' in ln.lower() and 'list' in ln and '200' in ln)
need(blk, 'no forge list-200 branch — the inline calendar parse and the advance-walk must live inside it')
branch = lines[blk[0] + 1:blk[1]]
btxt = '\n'.join(branch)

need(re.search(r'\$month', btxt) and re.search(r'(?m)^[ \t]*for\b[^\n]*\bin\b', btxt),
     'no month-anchored token loop over the list body inside the 200 branch — D79 R-A parses the registry calendar INLINE off the list body anchored on the fixed $month; delegating month math to a helper script is the F1 failure mode this repair exists to kill')
need(re.search(r'-gt\b', btxt) and re.search(r'\+\s*1\s*\)?', btxt),
     'no max-scan / plus-one arithmetic in the branch — the calendar N is one past the highest month-anchored tag (max + 1, the OQ-1=B law the inline parse carries)')

seed = [ln for ln in branch if re.search(r'(?i)seed', ln) and '>&2' in ln and '$month' in ln]
need(seed, 'no LOUD seed announcement on stderr naming $month — an empty registry month must announce the self-initialisation at $month.1 (D78 posture: the lane seeds itself, loudly, and the run log shows why N starts at 1)')

need(re.search(r'(?m)^[ \t]*while\b', btxt) and re.search(r'-gt[ \t]+50\b', btxt),
     'the advance-walk lost its hard bound — the walk dies LOUD past 50 advances (the belt law; an unbounded walk hangs the 30-minute job on a registry that answers 200 forever)')
need(btxt.count('exit 1') >= 2,
     f'the 200 branch carries {btxt.count("exit 1")} fatal exits, expected >= 2 — the unexpected-walk-HTTP die AND the bound-guard die must both stay fatal')

elif_i = [i for i, ln in enumerate(lines)
          if re.match(r'^[ \t]*elif\b', ln) and 'forge' in ln.lower() and 'list' in ln and '401' in ln]
need(elif_i, 'no forge-list 401/403/404 tolerance arm — the classify family (tolerated codes earn no walk; anything else is fatal)')
arm = '\n'.join(lines[elif_i[0] + 1:elif_i[0] + 6])
need('unexpected HTTP' in arm and 'exit 1' in arm,
     'the list-read unexpected-code fatal arm lost its die — the -w %{http_code} house classify must EXIT naming the endpoint on any unclassified status; a swallowed classify mints on top of unreadable registry state')
PY
  then
    return 1
  fi
  ok "b11: R-A inline N derivation — one derive step carries the tags/list read; its list-200 branch parses the month-anchored calendar INLINE (month-var + token loop), takes max + 1, seeds an empty month LOUD on stderr naming \$month (D78), keeps the bounded (50) walk with BOTH fatal exits, and the tolerance arm still dies on any unclassified code [cf-159 F1, D79; OQ-1=B; D78]"
}

# --- b12: dead-vocab sweep + detector independence + single-registry bytes --------
# The F1 sweep naming THIS file: the next-n verb is dead (rc 2 on any call)
# and the shared detector is foreign to a lane that exists for broken-shared-
# state runs (D79). Raw bans (comments included) — the byte that narrates a
# dependency is one careless edit from the call that has it. The retired b7's
# surviving absence teeth moved here.
leg_b12() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b12: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  if ! python3 - "$f" <<'PY'
import re, sys, yaml

path = sys.argv[1]
raw = open(path).read()
doc = yaml.safe_load(raw)
jobs = (doc or {}).get('jobs') or {}

def need(cond, msg):
    if not cond:
        print(f'FAIL: b12: {msg}', file=sys.stderr)
        sys.exit(1)

code = '\n'.join(ln for ln in raw.splitlines() if ln.strip() and not ln.strip().startswith('#'))

for tok in ('next-n', 'forgejo-container-detect'):
    n = raw.count(tok)
    need(n == 0, f'{tok!r} occurs {n} time(s) in raw text, comments included, expected ZERO — the verb is dead and the lane is detector-independent BY RULING: it exists for exactly the runs where the shared script or ledger state is the broken thing, so it reads its own registry inline (D79 R-A; this is the dead-vocab sweep naming the file F1 found)')
for tok in ('next-n', 'forgejo-container-detect', 'YYMM', '%Y'):
    hits = [ln.strip() for ln in code.splitlines() if tok in ln]
    need(not hits, f'a CODE line carries {tok!r}: {hits[:1]!r} — the dead verb, the shared detector, its month-env prefix, and the padded 20yy clock form are foreign here (the registry grammar on this lane is the yy form; 20yy belongs to the git tag ledger this lane never touches — month forms stay consistent)')

need(re.search(r'forgejo-container-detect\.sh[ \t]+detect', code) is None,
     'a detect-mode call appears — the detection step died with the dispatch input (R3)')
for tok in ('ghcr.io/token', 'ghcr_api', 'ghcr_list', 'ghcr_manifest', 'ghcr_token'):
    need(tok not in code, f'{tok!r} survives in code — OQ-1=B bans every ghcr read shape (the instance-registry walk stands alone)')
need(re.search(r'ghcr', code, re.I) is None,
     'a ghcr spelling survives in a CODE line — the single-registry law byte-pinned: the executable text may not even name the peer (the header negates it in prose; b6/b8 keep the credential- and ref-name raw bans)')
need('containers/*/' not in code and not re.search(r'=\s*["\x27]all["\x27]', code),
     'an all-expansion shape appears in code — the keyword expansion died with the input (R3)')
need(raw.count('sanitize') == 0, 'sanitize appears — this lane never mints PR tags (the PR arm is containers-build alone)')
need(re.search(r'(?<![A-Za-z0-9._-])pr-', raw) is None, 'a pr- tag shape appears — the bootstrap lane must never produce one (P4 lineage)')

for text in (str(s.get('run', '')) for job in jobs.values() for s in (job or {}).get('steps', [])
             if isinstance(s, dict) and 'run' in s):
    for ln in text.splitlines():
        st = ln.strip()
        if not st or st.startswith('#'):
            continue
        need(not re.search(r'^\s*(sudo\s+)?(rm|cp|mv|tee|touch|chmod|chown|mkdir|rmdir|ln|dd|patch|install)\b[^\n]*\bscripts/', st)
             and not re.search(r'>{1,2}\s*["\x27]?[^\s"\x27]*scripts/', st)
             and not re.search(r'\bsed\b[^\n]*-i[^\n]*\bscripts/', st),
             f'a run body writes under scripts/: {st!r} — the lane never reshapes shared state; it reads its own registry and builds')
PY
  then
    return 1
  fi
  ok "b12: dead-vocab sweep (F1) — next-n and forgejo-container-detect banned RAW (comments included), YYMM and %Y banned in code (yy/20yy month forms stay consistent), the retired b7 absence teeth moved here (detect-mode ban, every ghcr code spelling banned incl. any ghcr word in code — single-registry byte-pinned, all-expansion/sanitize/pr- bans, no run body writes under scripts/) [cf-159 F1, D79; OQ-1=B; R3]"
}

# --- b13: the R-A N derivation EXECUTED offline (stubbed registry reads) ----------
# The arithmetic and month anchoring run for real here: a docker stub and a
# curl stub carrying the house read semantics (body + newline + code on the
# list call, bare code on the manifest HEAD). Scenario data anchors on the
# live month; a mid-leg month rollover retries once.
leg_b13() {
  local f="${1:-$BB}"
  [ -f "$f" ] || { printf 'FAIL: b13: %s does not exist (C01 lands it)\n' "$f" >&2; return 1; }
  local dir="$TMP/b13" bin="$TMP/b13/bin"
  rm -rf "$dir"; mkdir -p "$bin"
  if ! python3 - "$f" "$dir/step.sh" <<'PY'
import sys, yaml
doc = yaml.safe_load(open(sys.argv[1]))
jobs = (doc or {}).get('jobs') or {}
steps = [s for job in jobs.values() for s in (job or {}).get('steps', [])
         if isinstance(s, dict) and 'run' in s and 'tags/list' in str(s.get('run', ''))]
assert len(steps) == 1, f'expected exactly one run step carrying tags/list, got {len(steps)}'
open(sys.argv[2], 'w').write(str(steps[0]['run']))
PY
  then
    printf 'FAIL: b13: the derive step is not extractable for execution (exactly one run step must carry the tags/list read)\n' >&2
    return 1
  fi
  cat > "$bin/docker" <<'EOS'
#!/usr/bin/env bash
exit 0
EOS
  cat > "$bin/curl" <<'EOS'
#!/usr/bin/env bash
# House read semantics: the tags/list call answers body + "\n" + code (the
# -w shape); the manifest HEAD answers the bare code. The taken-tag set
# arrives as STUB_TAKEN (fixed-line match — a tag name is not a regex).
# Unknown endpoints are a stub bug, answered 599 + exit.
url=''
for a in "$@"; do case "$a" in http*) url="$a";; esac; done
[ -n "$url" ] || { echo 'stub-curl: no URL in argv' >&2; exit 6; }
case "$url" in
  *tags/list*) printf '%s\n%s\n' "$STUB_LIST_BODY" "$STUB_LIST_CODE" ;;
  */manifests/*) tag="${url##*/manifests/}"
    if [ -n "${STUB_TAKEN:-}" ] && printf '%s\n' "$STUB_TAKEN" | grep -Fxq -- "$tag"; then
      printf '200\n'
    else
      printf '404\n'
    fi ;;
  *) printf '599\n'; exit 6 ;;
esac
EOS
  chmod +x "$bin/docker" "$bin/curl"

  local M rc=0 out='' err=''
  M=$(date +%y.%m)
  run_case() { # <name> <list-code> <list-body> <taken-newlines>
    local name="$1" code="$2" body="$3" taken="$4"
    rm -rf "$dir/run"; mkdir -p "$dir/run"
    rc=0
    out=$(cd "$dir/run" && env STUB_LIST_CODE="$code" STUB_LIST_BODY="$body" STUB_TAKEN="$taken" \
          FORGE_SERVER_URL="https://forge.invalid/" PATH="$bin:$PATH" \
          bash "$dir/step.sh" 2>"$dir/$name.err") || rc=$?
    err=$(cat "$dir/$name.err")
  }
  envval() { # <env-file> <KEY>
    local file="$dir/run/$1"
    [ -f "$file" ] || { printf '\n'; return 0; }
    sed -n "s/^$2=//p" "$file" | head -1
  }
  die() { printf 'FAIL: b13/%s: %s\n' "$1" "$2" >&2; return 1; }

  scenarios() {
    local OMM
    OMM=$(printf '%s' "$M" | awk -F. '{printf "%s.%02d", $1, ($2 == 12 ? 1 : $2 + 1)}')
    # S1 base arithmetic: month-anchored tags 1 and 7 -> max + 1 = 8; the
    # other-month tag and the trio names contribute nothing.
    run_case s1 200 "{\"tags\":[\"$M.1\",\"$M.7\",\"latest\",\"main\",\"$OMM.9\"]}" ""
    [ "$rc" -eq 0 ] || { die s1 "the derive step exited $rc on a healthy stubbed registry (stderr: $(printf '%s' "$err" | head -1)) — the F1 dead verb died exactly here (rc 2/127 names it); the R-A walk must be offline-executable under stubs"; return 1; }
    [ "$(envval calendar.env month)" = "$M" ] || return 90
    [ "$(envval forge-n.env n_forge)" = "8" ] \
      || { die s1 "n_forge=$(envval forge-n.env n_forge), expected 8 — the highest $M.* tag is 7 and the calendar law is max + 1 (a wrong parse or a padded-form leak lands here)"; return 1; }
    if printf '%s' "$err" | grep -qi seed; then
      die s1 'a seed announcement fired although month tags exist — the announcement belongs to the empty-month class only'; return 1
    fi
    # S2 empty month self-seeds LOUD (D78 posture).
    run_case s2 200 '{"tags":["latest","main"]}' ""
    [ "$rc" -eq 0 ] || { die s2 "the derive step exited $rc on a registry with no month tags — an empty month must seed at $M.1 and continue, not die"; return 1; }
    [ "$(envval forge-n.env n_forge)" = "1" ] \
      || { die s2 "n_forge=$(envval forge-n.env n_forge), expected 1 — an empty registry month seeds the calendar at the first calendar tag .1"; return 1; }
    if ! printf '%s' "$err" | grep -qi seed; then
      die s2 'the empty-month seed was silent — self-initialisation must be announced LOUD on stderr naming the month (D78 posture: gaps, never silence)'; return 1
    fi
    # S3 registry ahead of the tag list: walked past taken manifests.
    run_case s3 200 "{\"tags\":[\"$M.3\"]}" "$M.4
$M.5"
    [ "$rc" -eq 0 ] || { die s3 "the derive step exited $rc with two taken manifests (stderr: $(printf '%s' "$err" | head -1))"; return 1; }
    [ "$(envval forge-n.env n_forge)" = "6" ] \
      || { die s3 "n_forge=$(envval forge-n.env n_forge), expected 6 — base max+1 is 4 and the walk advances past the taken 4 and 5 to the free 6 (registry-ahead coverage is the lane's reason to exist, D79)"; return 1; }
    # S4 unclassified list status is fatal, naming the endpoint.
    run_case s4 500 'not-json' ""
    [ "$rc" -ne 0 ] || { die s4 'the step EXITED 0 on a 500 tags/list answer — an unclassified HTTP code must be a death, not a silent n=1 (the house classify, build-containers.yaml:339-379 posture)'; return 1; }
    printf '%s' "$err" | grep -q 'unexpected HTTP' \
      || { die s4 'the 500 path died without naming the unexpected HTTP code — fatal arms must name the endpoint and code'; return 1; }
    # S5 month-form consistency: the padded 20yy form is ledger grammar and
    # must NOT inflate the yy registry walk.
    run_case s5 200 "[\"20$M.9\",\"$M.2\",\"$OMM.9\"]" ""
    [ "$rc" -eq 0 ] || { die s5 "the derive step exited $rc on a list carrying a 20$M.9 tag (stderr: $(printf '%s' "$err" | head -1))"; return 1; }
    [ "$(envval forge-n.env n_forge)" = "3" ] \
      || { die s5 "n_forge=$(envval forge-n.env n_forge), expected 3 — the 20$M.9 tag is ledger grammar and must not anchor the yy walk (the parse must be boundary-tight, e.g. quote-anchored, so the padded form cannot leak into registry math)"; return 1; }
    return 0
  }

  if ! scenarios; then
    local rc2=$? m2
    m2=$(envval calendar.env month)
    if [ "$rc2" -eq 90 ] && printf '%s' "$m2" | grep -Eq '^[0-9]{2}\.[0-9]{2}$'; then
      M="$m2"
      scenarios || { printf 'FAIL: b13: the scenario battery failed on the post-rollover retry (see the b13 detail above)\n' >&2; return 1; }
    else
      return 1
    fi
  fi
  ok "b13: R-A N derivation EXECUTED under stubs — max+1 over month-anchored tags (1/7 -> 8, other-month + trio names inert), empty month self-seeds at \$M.1 LOUD on stderr (D78), the walk advances past taken manifests (4,5 taken -> 6, registry-ahead by design), a 500 list answer dies naming the endpoint, and a 20\$M.9 ledger-form tag never inflates the yy walk (month forms consistent end-to-end) [cf-159 F1, D79; D78 posture; house classify]"
}

# --- battery: mutation probes on TMP copies (the repo is never written) ----------
PROBE_LEGS="b1 b2 b3 b4 b5 b6 b8 b10 b11 b12 b13"
_bat_base=""
battery_baseline() {
  [ -n "$_bat_base" ] && return 0
  _bat_base='clean'
  local l
  for l in $PROBE_LEGS; do
    if ! ( "leg_$l" "$BB" >/dev/null 2>&1 ); then
      _bat_base="$_bat_base $l"
    fi
  done
}
in_list() { local needle="$1"; shift; local x; for x in "$@"; do [ "$x" = "$needle" ] && return 0; done; return 1; }

probe() { # id  mutation-fn  named-legs  allowed-collateral  description
  local id="$1" mut="$2" named="$3" allow="$4" desc="$5"
  want "$id" || return 0
  [ -f "$BB" ] || { printf 'FAIL: %s: cannot probe — %s does not exist yet (the battery certifies the landed file)\n' "$id" "$BB" >&2; return 1; }
  battery_baseline
  local copy="$TMP/$id.yaml"
  cp "$BB" "$copy"
  if ! "$mut" "$copy"; then
    printf 'FAIL: %s: the mutation anchor did not match the landed file (%s) — a probe that cannot bite proves nothing; the target bytes the battery anchors on are C01 Tasks contract\n' "$id" "$desc" >&2
    return 1
  fi
  local reds="" l
  for l in $PROBE_LEGS; do
    if ! ( "leg_$l" "$copy" >/dev/null 2>&1 ); then reds="$reds $l"; fi
  done
  local n
  for n in $named; do
    in_list "$n" $reds || { printf 'FAIL: %s: mutation (%s) did NOT redden %s — a vacuous pin: the ruling it guards would merge unenforced\n' "$id" "$desc" "$n" >&2; return 1; }
  done
  local r
  for r in $reds; do
    in_list "$r" $named $allow $_bat_base || { printf 'FAIL: %s: mutation (%s) also reddened %s outside the named/allowed/baseline set — the probe is not surgical\n' "$id" "$desc" "$r" >&2; return 1; }
  done
  ok "$id: mutation '$desc' reddens exactly [$named] on the TMP copy (repo untouched)"
}

mut_bt1() { python3 - "$1" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
n = t.count('runs-on: ubuntu-22.04')
assert n >= 1, 'no public-label line to flip'
open(p, 'w').write(t.replace('runs-on: ubuntu-22.04', 'runs-on: ubuntu-24.04'))
PY
}
mut_bt2() { python3 - "$1" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
s = "if: contains(vars.ROLE, 'prod')"
assert s in t, 'no bare membership guard to widen'
open(p, 'w').write(t.replace(s, "if: vars.ROLE == null || " + s[len('if: '):]))
PY
}
mut_bt3() { python3 - "$1" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
code = '\n'.join(ln for ln in t.splitlines() if not ln.strip().startswith('#'))
assert 'docker login ghcr' not in code and 'ghcr_image' not in code, 'R-B push-arm reversal anchor already violated'
anchor = '      - name: build and push'
assert anchor in t, 'no build-and-push step to precede the restored arm with'
login = ("      - name: log in to ghcr\n        run: |\n          set -euo pipefail\n"
         "          printf '%s' '${{ secrets.PUSH_TOKEN_GH }}' | docker login ghcr.io -u OwnYourIO --password-stdin\n")
t = t.replace(anchor, login + anchor, 1)
mark = '          forge_tags='
assert mark in t, 'no forge trio definition to restore the ghcr trio beside'
ghcrdef = ('          ghcr_image="ghcr.io/ownyourio/forgejo-runner"\n'
           '          ghcr_tags="$ghcr_image:$month.$n $ghcr_image:latest $ghcr_image:main"\n')
t = t.replace(mark, ghcrdef + mark, 1)
chain = ('          for tag in $ghcr_tags; do\n            docker push "$tag"\n          done\n')
fmark = '          for tag in $forge_tags; do'
idx = t.index(fmark)
open(p, 'w').write(t[:idx] + chain + t[idx:])
PY
}
mut_bt4() { python3 - "$1" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p).read()
code = '\n'.join(ln for ln in t.splitlines() if not ln.strip().startswith('#'))
assert 'ghcr.io/token' not in code, 'read-walk restoration anchor already violated'
anchor = '      - name: build and push'
assert anchor in t, 'no build-and-push step to restore the read-walk before'
walk = ('      - name: derive the ghcr-side calendar N\n'
        '        run: |\n'
        '          set -euo pipefail\n'
        '          . ./calendar.env\n'
        '          ghcr_api="https://ghcr.io/v2/ownyourio/forgejo-runner"\n'
        '          ghcr_token_resp=$(curl -sS -w \'\\n%{http_code}\' "https://ghcr.io/token?scope=repository:ownyourio/forgejo-runner:pull")\n'
        '          ghcr_list=$(curl -sS -w \'\\n%{http_code}\' "$ghcr_api/tags/list")\n'
        '          n_ghcr=$(printf 1 | YYMM="$month" bash scripts/forgejo-container-detect.sh next-n)\n'
        '          echo "n_ghcr=$n_ghcr" > ghcr-n.env\n')
t = t.replace(anchor, walk + anchor, 1)
m = re.search(r'(?m)^([ \t]*)for tag in \$forge_tags; do\n([ \t]*)docker push "\$tag"\n\1done\n', t)
assert m, 'no unconditional forge push loop to wrap'
g1, g2 = m.group(1), m.group(2)
wrapped = (g1 + 'for tag in $forge_tags; do\n' + g2 + 'if true; then\n' + g2 + '  docker push "$tag"\n' + g2 + 'fi\n' + g1 + 'done\n')
open(p, 'w').write(t[:m.start()] + wrapped + t[m.end():])
PY
}
mut_bt5() { python3 - "$1" <<'PY'
import sys
p = sys.argv[1]
lines = open(p).read().splitlines(keepends=True)
lines.insert(1, '# peer copies would ride git.scifi.farm/curatedforest\n')
open(p, 'w').write(''.join(lines))
PY
}
mut_bt6() { python3 - "$1" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
anchor = '      - name: build and push'
assert anchor in t, 'no build-and-push step to precede the peer block with'
peer = """      - name: log in to the peer registry
        env:
          FORGE_DEV_HOST: ${{ vars.FORGE_DEV_REGISTRY }}
        run: |
          set -euo pipefail
          printf '%s' '${{ secrets.FORGE_PUSH_TOKEN_DEV }}' | docker login "$FORGE_DEV_HOST" -u forge-push --password-stdin
"""
push = """          for tag in $forge_dev_tags; do
            docker push "$tag"
          done
"""
t = t.replace(anchor, peer + anchor, 1)
mark = 'for tag in $forge_tags; do'
assert mark in t, 'no forge push chain to append the peer chain to'
end = t.index('done', t.index(mark)) + len('done\n')
t = t[:end] + push + t[end:]
open(p, 'w').write(t)
PY
}
mut_bt7() { # the general-lane sneak-in: restore the detect call and the
# matrix-templated build context ⇒ b8 (fixed target) + b12 (the shared-
# detector byte returns); b4 tolerated (the matrix. accessor re-enters
# through the same string).
python3 - "$1" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p).read()
assert '"containers/forgejo-runner"' in t, 'no fixed build context to loosen (the general lane is already loose — probe targets the reduced file)'
t = t.replace('"containers/forgejo-runner"', '"containers/${{ matrix.container }}"', 1)
m = re.search(r'(- name: build and push\n(?:.*\n)*?[ \t]*)set -euo pipefail\n', t)
assert m, 'no build-and-push step body to restore the detect call into'
t = t[:m.end()] + '          picked=$(bash scripts/forgejo-container-detect.sh detect)\n' + t[m.end():]
open(p, 'w').write(t)
PY
}
mut_bt8() { python3 - "$1" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p).read()
m = re.search(r'(?m)^on:\s*$', t) or re.search(r'(?m)^true:\s*$', t)
if m:
    ins = m.end() + 1
    open(p, 'w').write(t[:ins] + '  push:\n    branches: [main]\n' + t[ins:])
else:
    m2 = re.search(r'(?m)^on:[ \t]+workflow_dispatch[ \t]*$', t)
    assert m2, 'no on: surface (mapping or scalar) to arm a live push trigger on'
    open(p, 'w').write(t[:m2.start()] + 'on:\n  push:\n    branches: [main]\n  workflow_dispatch:\n' + t[m2.end():])
PY
}
mut_bt9() { # THE TRAP PROBE: restore the dispatch input the owner ruled
# away ⇒ b1 red by construction — the silent-empty failure mode re-armed.
python3 - "$1" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p).read()
m = re.search(r'(?m)^([ \t]*)workflow_dispatch\s*:?\s*(\{[ \t]*\})?\s*$', t)
if m:
    ind = m.group(1)
    block = (ind + 'workflow_dispatch:\n'
             + ind + '  inputs:\n'
             + ind + '    containers:\n'
             + ind + "      description: 'names to mint'\n"
             + ind + '      required: false\n'
             + ind + "      default: ''\n"
             + ind + '      type: string\n')
    t = t[:m.start()] + block + t[m.end():]
else:
    m2 = re.search(r'(?m)^on:[ \t]+workflow_dispatch[ \t]*$', t)
    assert m2, 'no workflow_dispatch surface (mapping or scalar) to restore the input on'
    block = ('on:\n  workflow_dispatch:\n    inputs:\n      containers:\n'
             "        description: 'names to mint'\n        required: false\n        default: ''\n        type: string\n")
    t = t[:m2.start()] + block + t[m2.end():]
open(p, 'w').write(t)
PY
}
mut_bt10() { python3 - "$1" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
assert 'runs-on: ubuntu-22.04' in t, 'no public-label line to re-point'
open(p, 'w').write(t.replace('runs-on: ubuntu-22.04',
                             'runs-on: docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.1', 1))
PY
}

leg_bt1()  { probe bt1  mut_bt1  b2   ''        'runs-on flipped to the baked ubuntu-24.04 (the paradox via a schedulable-but-unpublished label; g1 also reddens in the real tree — cross-suite tooth)'; }
leg_bt2()  { probe bt2  mut_bt2  b3   ''        'the null-widen clause added to the guard (the dev-mints-calendar hazard P3 rejected)'; }
leg_bt3()  { probe bt3  mut_bt3  'b5 b6 b8' 'b12' 'the ghcr push-arm restored (login + trio + chain — the full R-B push reversal; b12 as documented collateral — the restored arm re-enters ghcr code spellings)'; }
leg_bt4()  { probe bt4  mut_bt4  'b5 b11 b12' 'b8 b13' 'the ghcr READ-walk restored (b5: n_ghcr + the wrapped push; b11: a second tags/list carrier joins the flow; b12: dead verb + YYMM + ghcr spellings re-entered) AND the forge push wrapped in a condition (b5: the F1 semantic skip-if-exists); b13 collateral — its single-derive-step extraction refuses the two-reader file'; }
leg_bt5()  { probe bt5  mut_bt5  'b3 b6' ''     'the instance host literal inserted in a comment (g1 counts comments; the b3/b6 re-pin must too)'; }
leg_bt6()  { probe bt6  mut_bt6  b6   ''        'a peer push arm with vars.FORGE_DEV_REGISTRY + secrets.FORGE_PUSH_TOKEN_DEV added (the NO-PEER ruling own teeth)'; }
leg_bt7()  { probe bt7  mut_bt7  'b8 b12' 'b4'   'the general lane sneak-in: detect call restored + the fixed build context loosened to the matrix (b8: fixed target; b12: the shared-detector byte returns; b4 tolerated — the matrix. accessor re-enters through the same string)'; }
leg_bt8()  { probe bt8  mut_bt8  b1   ''        'a live push: trigger armed inside on: (the double-publish P1 rejected)'; }
leg_bt9()  { probe bt9  mut_bt9  b1   ''        'THE TRAP PROBE — the dispatch input re-armed (the owner-hit silent-empty shape returns; b1 reddens by construction, R1)'; }
leg_bt10() { probe bt10 mut_bt10 b2   'b3 b6'   'runs-on pointed at the instance calendar ref (the exact paradox re-entry: an image this lane has not yet minted; the URL-bearing ref trips b3+b6 as documented collateral)'; }

mut_bt11() { # the F1 regression itself: re-arm the dead next-n verb at the top
# of the list-200 branch ⇒ b5 + b12 (a dead-verb call is DOA; rc 2 live-proved).
python3 - "$1" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p).read()
code = '\n'.join(ln for ln in t.splitlines() if not ln.strip().startswith('#'))
assert 'next-n' not in code, 'dead-verb restoration anchor already violated: a next-n call survives in code'
m = re.search(r'(?m)^([ \t]*)if \[ "\$forge_list_code" = 200 \]; then\n', t)
assert m, 'no forge list-200 branch line to restore the dead verb into'
call = m.group(1) + '  n_forge=$(printf \'%s\' "${forge_list%$\'\\n\'*}" | YYMM="$month" bash scripts/forgejo-container-detect.sh next-n)\n'
open(p, 'w').write(t[:m.end()] + call + t[m.end():])
PY
}
mut_bt12() { # the walk unbounded: raise the bound past any reachable count so
# the guard can never fire ⇒ b11 (a registry answering 200 forever hangs the job).
python3 - "$1" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
assert t.count('-gt 50 ]') == 1, 'no single 50-advance bound guard to neutralize'
open(p, 'w').write(t.replace('-gt 50 ]', '-gt 500000 ]', 1))
PY
}
mut_bt13() { # the classify swallowed: strip the exit from the list-read
# unexpected-code fatal arm ⇒ b11 (arm lost its die) + b13 (a 500 answer now
# falls through to a silent n=1 publish).
python3 - "$1" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p).read()
m = re.search(r'(elif[^\n]*!= 404 \]; then\n[ \t]*echo "unexpected HTTP[^\n]*\n)[ \t]*exit 1\n', t)
assert m, 'no unexpected-list-code fatal arm with an exit to swallow'
open(p, 'w').write(t[:m.start()] + m.group(1) + t[m.end():])
PY
}

leg_bt11() { probe bt11 mut_bt11 'b5 b12' 'b13' 'the dead verb re-armed inside the list-200 branch (the exact F1 regression: rc 2 DOA — b5 + b12 name it; b13 collateral — the call kills the executed scenarios)'; }
leg_bt12() { probe bt12 mut_bt12 b11  ''        'the walk bound raised past reach (the guard can never fire — an unbounded walk hangs the 30-minute job)'; }
leg_bt13() { probe bt13 mut_bt13 'b11 b13' ''   'the list-read classify swallowed (fatal arm lost its exit — an unclassified HTTP code becomes a silent n=1 mint)'; }

run_leg b1  leg_b1
run_leg b2  leg_b2
run_leg b3  leg_b3
run_leg b4  leg_b4
run_leg b5  leg_b5
run_leg b6  leg_b6
run_leg b8  leg_b8
run_leg b9  leg_b9
run_leg b10 leg_b10
run_leg b11 leg_b11
run_leg b12 leg_b12
run_leg b13 leg_b13
run_leg bt1  leg_bt1
run_leg bt2  leg_bt2
run_leg bt3  leg_bt3
run_leg bt4  leg_bt4
run_leg bt5  leg_bt5
run_leg bt6  leg_bt6
run_leg bt7  leg_bt7
run_leg bt8  leg_bt8
run_leg bt9  leg_bt9
run_leg bt10 leg_bt10
run_leg bt11 leg_bt11
run_leg bt12 leg_bt12
run_leg bt13 leg_bt13

if [ "$FAILED" -eq 0 ]; then
  printf 'PASS: forgejo-builder-bootstrap checks (%d ok)\n' "$checks"
else
  printf 'FAIL: forgejo-builder-bootstrap checks (%d ok, %d failed)\n' "$checks" "$FAILED"
  exit 1
fi
