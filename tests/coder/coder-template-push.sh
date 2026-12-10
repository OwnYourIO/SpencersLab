#!/usr/bin/env bash
# C03 workflow static contract + the C04 called-run extension
# (2026/2026-11-cf-56-feat-forgejo-coder-template-pipeline) for
# .forgejo/workflows/push-coder-template.yaml — the sixth
# .forgejo/workflows/ file, re-pinned to the C15 called-run shape under
# the batched round 2 rulings (OQ10 fan member, OQ11 shared marker, OQ12
# step-owned warning). AC trace (chunks/C03.md AC2-AC6 + chunks/C04.md):
# w1[AC1 the workflow parses as YAML]
# w2[C04 on: shape: exactly {workflow_dispatch, workflow_call} — NO push arm
#    (the C15 re-aim: main-sync's prod-main fan calls the workflow; path
#    filtering lives in the marker..sha detection) and NO pull_request key
#    anywhere in the file (fork heads carry empty secrets and a PR would
#    mint an active version); the dispatch input RENAMED templates→select
#    with inputs.select declared under workflow_call (C07 Task 3 — the lane
#    stays the escape hatch, the NAME unifies; required/default/type stay
#    pinned)] w3[AC3 guard shape: every job if: is
#    contains(vars.ROLE,'dev') || contains(vars.ROLE,'prod'), no == null
#    clause — the narrow-on-unset polarity, grep-pinned]
# w4[AC4 shape + C04 job set: concurrency.cancel-in-progress false; the job
#    set is the detect/push pair ONLY (no advance-named job — retired:
#    main-sync's aggregate is the single marker writer, the D54 poison
#    ruling); the push job has needs + fail-fast false + a matrix over
#    fromJSON(...changed-templates) + the generic lane-worded display name
#    'push coder-templates' (the runner appends the matrix value per cell); NO
#    container: field on any job; NO image/tag line of any kind in the
#    file; every job runs-on ubuntu-24.04] w5[AC5 env-only doctrine: every secrets.* reference
#    sits inside an env: block (never argv); the value-var set is exactly
#    vars.CODER_URL (plus the documented guard vars.ROLE, AC3 — the
#    OQ5-minimal vault is one var + one secret; any further value var
#    reddens); the secrets.* set is exactly {CODER_SESSION_TOKEN}; zero
#    instance URL literals; no token-shaped literal]
# w6[C27 wiring: the detect job invokes scripts/coder-template-detect.sh
#    detect with its checkout pinned fetch-depth: 0 (the derive-latest walk
#    needs the peel commits); the resolver step is GONE (no id: marker, no
#    steps.marker read, no MARKER_SHA — the marker is dead on this lane,
#    AC1 census); the detect step's env: accessors are EXACTLY the THREE
#    byte-exact (EVENT_NAME, EVENT_BEFORE, SHA; the PR keys and the former
#    MARKER_SHA stay absent) plus the C07 select carrier (MANUAL_TEMPLATES
#    retired, the dual-read pair present); the verdict echo names the
#    endpoints and NOT a marker; the push job's diag calls coder version
#    (the D43 toolchain check); the push step invokes
#    scripts/coder-template-push.sh with the matrix template; the header
#    carries the fan story (names the main-sync caller) with zero bare
#    old-name tokens (the D24 sweep, the tokens named in w6)]
# w7 is RETIRED at cf-159 C27 — the resolver step died with the marker
#    (the id stays retired, never renumbered); its per-object successor is
#    the detect script's derive-latest walk (the coder-template-detect.sh
#    suite's l11) plus this file's w14 (the ledger step) and w15 (the mint
#    step).
# w8[C27 fence shape: NO advance-named job in the file; ZERO git push
#    statements naming refs/heads/ci/last-built anywhere; and the read
#    clause INVERTS — the file names ci/last-built ZERO times (the C27
#    cutover removed this lane's last marker read; a surviving name is a
#    resurrected reader — AC1 exact-survivor census); the on: block
#    carries workflow_call (the called-run trigger present)]
# w9[C27 step-owned warning law — the staged detect-step body + the shipped
#    detector + the shipped tag-state helper executed in a scratch git repo,
#    seven ledger-era shapes: the dispatch pair (empty list + all-ungated —
#    the retired C02 divergence) silent; an untagged-ledger call fire
#    answers the first-fire include SILENTLY (never empty — D69); after a
#    mint simulation (tags seeded at tip) the ledger-clean fire WARNS on a
#    real push range (before non-empty, != sha), answers the plain
#    verified-empty info line on the before==sha echo and on the
#    workflow_call fan (no ::warning::, no ::notice:: — the runner does not
#    interpret it, the cf-6 OQ-3 class, "verified empty" required), and a
#    fresh move over the seeded ledger answers non-empty silent again (the
#    lag law). Job-log legibility only, no UI-chip claim.]
# w14[the ledger step (C27, the build-containers vocabulary twin): id:
#    ledger inside the detect job, the nmap job output wired, executed on a
#    scratch repo — the sentinel fire answers nmap={} exit 0 without reading
#    a clock; a seeded ledger answers name→STAMP.N over next-version (N
#    resolves ONCE in the full-depth job — the bare-checkout cells cannot
#    read tags); an empty lineage seeds STAMP.1 LOUD; an unreadable ledger
#    gets NO entry (the cell dies LOUD at the mint, the fan stays green)]
# w15[the mint step (C27/D70/D74/D76): shape — the last step of the push
#    job, AFTER the exit-propagating push step, no if: (the sentinel
#    early-exit is the body's), NMAP rides needs.detect-changes.outputs.nmap
#    (no second clock read, no second walk), mints templates/<name>/20<ver>
#    through the helper; executed on a scratch repo + bare origin — green
#    pushes mint and PUSH the state tags; a missing nmap entry dies LOUD
#    minting nothing (rc 1); the sentinel input exits 0 minting nothing;
#    template VERSION naming is untouched (D74 = A — this step records
#    state, it publishes nothing)]
# w16[C27 r1 B1 — the mint never credits a warn-and-skip push: the push
#    script's unconfigured-vault path is a DESIGNED green (exit 0 + the
#    ::warning:: lines), so ordering cannot protect the ledger and the MINT
#    BODY carries the vault-presence test. Static: both vault keys in the
#    step env, an emptiness guard naming CODER_URL and CODER_SESSION_TOKEN
#    BEFORE any helper mint call, a green exit and a skip announce inside
#    that guard block, the step still carrying NO if: (the w11 exemption
#    stays — a step-level if: would be a second skip law). Executed: shipped
#    detect + ledger + push + mint bodies on a scratch repo over a scratch
#    bare origin, EMPTY ledger and NO vault → every push exits 0 with its
#    ::warning:: (the D74 byte-freeze pinned by running it) and the ledger
#    ends with ZERO templates/<name> refs on both sides]
# w17[C27 r1 B2 — one cell mints ONLY its own template: static — the mint
#    body reads matrix.template, never splits/loops the changed set (the
#    containers comparator mints containers/${{ matrix.container }} for the
#    same reason), and keeps the TEMPLATE_NAMES sentinel early-exit.
#    Executed on a scratch bare origin with two templates: alpha pushes
#    green, beta's push exits red (the 401 class through a coder shim) so
#    beta's mint step never runs → the ledger ends with ONLY
#    templates/alpha/<ver>, beta absent on both sides, and the next fan
#    answers ["beta"] (the re-cover law the sibling-wide mint destroyed,
#    D69 ruling 5 / D76)]
#
# Designed-RED at authoring, MEASURED per leg against the marker-era tree
# (the suite fail-fasts, so the map is a per-leg run): w6 (the
# resolver/MARKER_SHA wiring the leg now bans), w8 (the inverted
# ci/last-built clause), w9 (the ledger-era warning bytes), w11 (the mint
# step the guard-exemption names), w12 (the C27 dead-vocabulary sweep over
# this file), w14, w15 (the ledger + mint steps are not landed). GREEN on
# both shapes: w1-w5, w10, w13 — triggers, guards, the job set, the vault
# doctrine, the D52 terminal and the timeout grid are era-stable (no
# job-graph change rides C27). Against the ledger-era reference shape all
# 14 legs passed (measured: 14 ok at the C27 fold).
# C27 r1 REPAIR fold (coord fix rulings B1/B2, both EXECUTED blockers): w16
# and w17 are the legs the chunk's Tests line demanded ("zero-mint on
# warn-skip/401-red") and the r1 fold never wrote. DESIGNED-RED on the
# dev-landed tree (HEAD c03728790): w16 executes the mint on a no-vault
# first fire and finds the ledger credited, w17 executes two cells and finds
# beta tagged by alpha's cell. GREEN on the ruled shape — proven by mutating
# the fixed shape back (vault guard dropped → w16 red; full-set mint
# restored → w17 red), so neither leg is vacuous. w15's executed half now
# carries the vault env and the cell's matrix.template, the two inputs the
# repaired body reads; both are inert on the pre-repair body.
# Under the C16 fold w10 (the lane-complete comment re-truth: D52/#433 tokens,
# no first-live-fan phrasing) and w11 (step-level materialization: role-only
# push guard, leg guard, 3× sentinel step-guards, sentinel+belt detect compare,
# re-truthed warning) are green at the Tasks-3+5 landing. w12 joins as the
# dead-phrase fence over that C16 comment (review MAJOR-1 and MINOR/NIT-1): it
# pins the falsified C15 matrix-skip sentence and the if-cell coinages to zero
# occurrences so the class cannot regrow — red against the pre-fix tree, green
# now that the round-2 re-truth landed. w3's narrow-on-unset sweep is unchanged.
# C18 (owner ruling 2026-12-02) removed the in-lane dind debug toggle steps, so
# w10/w11 are back at the steps[0] shape (the guard and verdict bodies stayed
# byte-frozen throughout) and w13 is this lane's timeout-grid pin only
# (C17 AC4 — the grid is unchanged).
#
# The legs are python3 walks (the plan Commands' YAML-parse shape) under the
# house ok/fail harness; the grep-pinned bans run as file-wide text sweeps
# so a comment cannot hide a banned key; the w9/w14/w15/w16/w17 behavioral
# legs stage the workflow's step bodies + the shipped detector into a scratch
# git repo (the forgejo-build-containers.sh t17/t14 house shape) — network-
# free. A leg that runs the MINT body attaches a scratch BARE repo as that
# scratch repo's origin FIRST: the helper pushes its tags to origin, so a
# scratch run whose origin is still the worktree lands real tags in the
# worktree's object store (the r1 review's accident — the law, not a hint).
#
# Run from the repo root:
#   bash tests/coder/coder-template-push.sh        # w1..w17 (w7 retired)
#   bash tests/coder/coder-template-push.sh w3     # subset
# Env: CODER_WF / CODER_DETECT / CODER_STATE / CODER_PUSH (point the parity
#      sources at a synthetic tree for green-shape proofs — the
#      runbook-suite convention).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${CODER_WF:-.forgejo/workflows/push-coder-template.yaml}"
DETECT="${CODER_DETECT:-scripts/coder-template-detect.sh}"
STATE="${CODER_STATE:-scripts/forgejo-tag-state.sh}"
PUSH="${CODER_PUSH:-scripts/coder-template-push.sh}"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 8 9 10 11 12 13 14 15 16 17; do WANT["w$i"]=1; done
else
  for a in "$@"; do
    case "$a" in
      w7)
        printf 'FAIL: w7 is RETIRED at cf-159 C27 — the resolver step died with the marker (the id stays retired, never renumbered). Ledger-era successors: the detect suite l11, and w14/w15 here.\n' >&2
        exit 2 ;;
      w1[0-7]|w[1-9]) WANT["$a"]=1 ;;
      *) fail "unknown leg id '$a' (expected w1..w17 minus retired w7)" ;;
    esac
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

command -v python3 >/dev/null 2>&1 || fail "python3 is required for the YAML walk"

# Joined-literal URL needles (the fanout-runbook technique): the suite file
# stays free of the joined forms, so a repo-wide needle sweep never
# self-matches this test.
U1="coder.dev."; U2="scifi.farm"
U3="coder.spencerslab"; U4=".com"

# --- w1: the workflow exists and parses (AC1) ------------------------------
if want w1; then
  [ -f "$WF" ] ||
    fail "w1: $WF does not exist (designed-red: C03's workflow is not implemented)"
  if python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' "$WF"; then
    ok "w1: $WF parses as YAML"
  else
    fail "w1: $WF is not parseable YAML"
  fi
fi

# --- w2: trigger shape — the C04 fan re-aim (C04 AC6) --------------------
# The push arm died with the C15 re-aim: main-sync's prod-main fan CALLS
# the workflow; path filtering lives in the marker..sha detection instead.
# The dispatch hatch is byte-frozen (the dev-side leg + the per-template
# escape hatch — a dispatch never advances the shared marker, the fan law).
if want w2; then
  [ -f "$WF" ] || fail "w2: $WF does not exist (designed-red)"
  if ! python3 - "$WF" <<'PY'
import sys, yaml

wf = sys.argv[1]


def bad(msg):
    print("FAIL: w2: %s" % msg, file=sys.stderr)
    sys.exit(1)


d = yaml.safe_load(open(wf))
# PyYAML reads the YAML 1.1 boolean on: as the key True.
on = d.get("on", d.get(True))
if not isinstance(on, dict):
    bad("no on: trigger block")
if "push" in on:
    bad("a push: arm survives the on: block — the push arm RETIRED with the C15 re-aim: main-sync's prod-main fan calls the workflow, path filtering lives in the marker..sha detection instead (a push arm would re-open the trigger the fan replaced)")
if set(on) != {"workflow_dispatch", "workflow_call"}:
    bad("the on: keys are %s — C04 is EXACTLY workflow_dispatch + workflow_call: the call trigger is the C15 called-run contract, a PR leg is banned (fork heads carry empty secrets and a PR would mint an active version), and no other trigger may join" % sorted(str(k) for k in on))
wc = on.get("workflow_call")
if not (isinstance(wc, dict) and ((wc.get("inputs") or {}).get("select") or {}).get("type") == "string"
        and ((wc.get("inputs") or {}).get("select") or {}).get("default") == ""):
    bad("workflow_call.inputs.select is %r — C07 (Task 3): the called arm carries the select input too (the old bare {} meant 'no inputs needed'; the fan call now passes through the workflow's OWN default-empty = today's behavior, D27) — string, default empty" % (((wc or {}).get("inputs") or {}).get("select"),))
wd = on["workflow_dispatch"]
wdi = wd.get("inputs", {})
if "templates" in wdi:
    bad("the dispatch lane still carries a templates input — C07 RENAMES it select (the lane stays the escape hatch, the NAME unifies)")
t = wdi.get("select")
if not isinstance(t, dict):
    bad("workflow_dispatch.inputs.select is missing — the dispatch escape hatch (an empty list pushes nothing) keeps its shape under the family name (D21/D26)")
desc = str(t.get("description") or "").lower()
if "comma" not in desc or "all" not in desc:
    bad("select.description is %r — the input description carries the blank/all/comma grammar (D21: the retired space form is made visible there)" % t.get("description"))
if t.get("required") is not False:
    bad("select.required is %s — the input is optional (an empty list is the designed no-op)" % t.get("required"))
if t.get("default") != "":
    bad("select.default is %r — the default is the empty list (pushes nothing)" % t.get("default"))
if t.get("type") != "string":
    bad("select.type is %s — the family shape is type: string" % t.get("type"))
print("ok: w2")
PY
  then
    fail "w2: the trigger shape is violated (reason printed above)"
  fi
  if grep -qE '^[[:space:]]*pull_request:' "$WF"; then
    fail "w2: a pull_request: key line enters the file — the PR leg is banned: fork heads carry empty secrets, and a PR push would mint an active template version"
  fi
  ok "w2: trigger is exactly workflow_dispatch(the select input — renamed from templates, grammar in the description, required/default/type pinned) + workflow_call(declaring inputs.select) — NO push arm (the C15 re-aim + C07 Task 3 rename), no pull_request key anywhere"
fi

# --- w3: guard shape — narrow on unset (AC3) ------------------------------
if want w3; then
  [ -f "$WF" ] || fail "w3: $WF does not exist (designed-red)"
  if ! python3 - "$WF" <<'PY'
import sys, yaml

wf = sys.argv[1]


def bad(msg):
    print("FAIL: w3: %s" % msg, file=sys.stderr)
    sys.exit(1)


d = yaml.safe_load(open(wf))
jobs = d.get("jobs", {})
if not jobs:
    bad("no jobs block")
for name, job in jobs.items():
    guard = job.get("if")
    if name == "lane-complete":
        # C15/D49: the terminal must carry NO if: — a guarded tail is the
        # unmaterialized-child bug itself. w10 owns its full shape pin; the
        # guard sweep below applies to the GUARDED jobs only.
        if guard is not None:
            bad("lane-complete carries if: %r — a guarded terminal re-opens the unclosable-wrapper class (D49; w10 owns the shape)" % guard)
        continue
    if not isinstance(guard, str):
        bad("job %s has no if: guard — every guarded job must carry the ROLE membership guard (lane-complete is the one D49 terminal exempt — it must have NO if:)" % name)
    if "contains(vars.ROLE, 'dev')" not in guard or "contains(vars.ROLE, 'prod')" not in guard:
        bad("job %s guard is %r — it must test membership with contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod') (a case-insensitive substring that never errors on a hand-typed value)" % (name, guard))
    if "== null" in guard:
        bad("job %s guard carries a == null clause (the widens-on-unset polarity) — this pipeline publishes to an external service, so it must NEVER fire unconfigured: the build-charts.yaml fail-safe class, narrow on unset" % name)
print("ok: w3")
PY
  then
    fail "w3: a job guard is not the narrow-on-unset membership shape (reason printed above)"
  fi
  if grep -qF 'vars.ROLE == null' "$WF"; then
    fail "w3: 'vars.ROLE == null' appears in the file — the narrow-on-unset polarity bans the null clause: an unset ROLE must skip, not fire (the build-charts.yaml fail-safe class for external-service publishes)"
  fi
  ok "w3: every job if: is contains(vars.ROLE,'dev') || contains(vars.ROLE,'prod'); no == null clause (narrow on unset)"
fi

# --- w4: job-image-as-today shape (AC4) -----------------------------------
if want w4; then
  [ -f "$WF" ] || fail "w4: $WF does not exist (designed-red)"
  if ! python3 - "$WF" <<'PY'
import sys, yaml

wf = sys.argv[1]


def bad(msg):
    print("FAIL: w4: %s" % msg, file=sys.stderr)
    sys.exit(1)


d = yaml.safe_load(open(wf))
conc = d.get("concurrency", {})
if conc.get("cancel-in-progress") is not False:
    bad("concurrency.cancel-in-progress is %s — it must be false: the 10-poller-pod × capacity-1 runner queues instead, because a cancelled matrix would push half a template set (the build-containers.yaml rationale, the D57 topology)" % conc.get("cancel-in-progress"))
jobs = d.get("jobs", {})
if not jobs:
    bad("no jobs block")
if len(jobs) != 3:
    bad("the job set is %s — C15/D49 is EXACTLY the detect/push/lane-complete trio: the advance-marker job stays RETIRED (main-sync's aggregate is the single marker writer — a per-builder advance on the shared ref is the D54 poison), and the new third name is the wrapper CLOSE, not a writer: lane-complete echoes the verdict, it writes nothing (the #430 proven lane — detect green at 10s, wrapper stuck forever)" % sorted(jobs))
adv = [n for n in jobs if "advance" in str(n)]
if adv:
    bad("advance-named job(s) %s enter the file — the t16 fence shape bans them (the single-writer fence: we are a reader of the shared ci/last-built marker, never a writer)" % adv)
for name, job in jobs.items():
    if "container" in job:
        bad("job %s carries a container: field — the job runs on the lab's job image exactly as today (runs-on: ubuntu-24.04 is the whole routing; the Coder CLI is behind the label the label already routes to). The renovate.yaml container: job is the suite's SOLE deviation — one tool with no upstream-lab fit — not the shape" % name)
    if job.get("runs-on") != "ubuntu-24.04":
        bad("job %s runs-on is %s — the five non-renovate workflows all schedule ubuntu-24.04, and this one keeps the same shape" % (name, job.get("runs-on")))
pushjobs = [n for n, j in jobs.items() if "matrix" in j.get("strategy", {})]
if len(pushjobs) != 1:
    bad("expected exactly one matrix job (the push leg), got %s" % pushjobs)
pj = jobs[pushjobs[0]]
if not pj.get("needs"):
    bad("the push job has no needs: — it must queue behind the detect job")
mt = pj.get("strategy", {}).get("matrix", {}).get("template")
mt = str(mt)
if "fromJSON" not in mt or "changed-templates" not in mt:
    bad("the matrix template is %r — it must be the changed-templates output through fromJSON(...) so the matrix is built from the detect job's JSON array" % mt)
if pj.get("strategy", {}).get("fail-fast") is not False:
    bad("strategy.fail-fast is %s — it must be false: per-template isolation (one template's 401 must not kill the siblings' pushes)" % pj.get("strategy", {}).get("fail-fast"))
if pj.get("name") != "push coder-templates":
    bad("the push job name is %r — expected the generic lane-worded display name 'push coder-templates' (unambiguous among the main-sync fan rows): the runner appends the matrix value to the name per cell, so real cells read 'push coder-templates (<template>)' and the D52 sentinel reads 'push coder-templates (none)'; interpolating matrix.template was the old shape that rendered 'push none (none)'" % pj.get("name"))
print("ok: w4")
PY
  then
    fail "w4: the job shape is violated (reason printed above)"
  fi
  if grep -qE '^[[:space:]]*container:' "$WF"; then
    fail "w4: a container: line enters the file — the job-image-as-today shape bans it (the runs-on label routes to the baked runner image)"
  fi
  if grep -qE '^[[:space:]]*image:' "$WF"; then
    fail "w4: an image: line enters the file — no image/tag line of any kind may appear (no container job, no job-level image)"
  fi
  ok "w4: concurrency.cancel-in-progress false (10-poller-pod × capacity-1, D57); the job set is the detect/push/lane-complete trio ONLY (no advance-named job — the fence shape holds: the terminal is an echo, not a writer; w10 pins its shape); one matrix job with needs + fail-fast false + fromJSON(...changed-templates) and the generic lane-worded display name 'push coder-templates' (runner appends the matrix value — the sentinel reads 'push coder-templates (none)', the row is unambiguous in the fan); no container: / image: line anywhere; every job on ubuntu-24.04 (the terminal included — this half now covers lane-complete for free)"
fi

# --- w5: env-only doctrine + the exact vault set (AC5) --------------------
if want w5; then
  [ -f "$WF" ] || fail "w5: $WF does not exist (designed-red)"
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

wf = sys.argv[1]


def bad(msg):
    print("FAIL: w5: %s" % msg, file=sys.stderr)
    sys.exit(1)


text = open(wf).read()
d = yaml.safe_load(open(wf))

# Tag every string that references vars./secrets. with the mapping key it
# sits under, so the env-only check can see guard (if:) strings separately
# from env-wired ones.
refs = []


def walk(node, key, in_env):
    if isinstance(node, dict):
        for k, v in node.items():
            walk(v, k, in_env or k == "env")
    elif isinstance(node, list):
        for v in node:
            walk(v, key, in_env)
    elif isinstance(node, str):
        if re.search(r"\b(vars|secrets)\.", node):
            refs.append((key, node, in_env))


walk(d, None, False)

# Tokens are env-only, never argv (the argocd-fanout.py doctrine).
for key, s, in_env in refs:
    if "secrets." in s and not in_env:
        bad("a secrets.* reference sits outside an env: block (key %r): %s — the token must never reach argv, only the env block" % (key, s))
# The value var is env-wired the same way.
for key, s, in_env in refs:
    if "vars.CODER_URL" in s and not in_env:
        bad("vars.CODER_URL sits outside an env: block: %s" % s)

# The exact vault set. vars.ROLE is the documented guard (AC3), not a value
# var; the OQ5-minimal ruling is one var (CODER_URL) + one secret
# (CODER_SESSION_TOKEN) — any further value var reddens. A dind loglevel switch
# var stays exactly such an addition: since C22 the level lever is the chart's
# runner.dind.debug daemon.json switch (the dispatch lane retired; RESEARCH R8,
# DECISIONS D65), never repo state this workflow reads.
varkeys = set(re.findall(r"\bvars\.([A-Za-z_][A-Za-z0-9_]*)", text))
secretkeys = set(re.findall(r"\bsecrets\.([A-Za-z_][A-Za-z0-9_]*)", text))
if "CODER_URL" not in varkeys:
    bad("vars.CODER_URL is never referenced — the endpoint must come from the instance-side repo var")
if not varkeys <= {"ROLE", "CODER_URL"}:
    bad("vars.* keys beyond {ROLE, CODER_URL}: %s — the OQ5-minimal ruling allows exactly one value var (CODER_URL) plus the guard (ROLE); template input values ride the in-repo tfvars, not value vars" % sorted(varkeys))
if secretkeys != {"CODER_SESSION_TOKEN"}:
    bad("secrets.* keys are %s — exactly {CODER_SESSION_TOKEN} (one secret per instance; a second secret is a vault the ruling did not rule)" % sorted(secretkeys))

# Zero instance URL literals (the main-sync doctrine: the file is identical-
# safe to host on both instances; the instance-side placement is what the
# runbook documents).
for lit in ("coder.dev." + "scifi.farm", "coder.spencerslab" + ".com"):
    if lit in text:
        bad("the instance URL literal %s enters the file — no URL literal may appear (identical-safe to host; the endpoint comes from vars.CODER_URL)" % lit)

# No token-shaped literal: a pasted credential prefix, or a long opaque
# alphanumeric run (pure-hex runs are the digest-comment class, allowed).
if re.search(r"ghp_|gho_|ghs_|ghr_|github_pat_|glpat-|\bgj_", text):
    bad("a token prefix (ghp_/gho_/ghs_/ghr_/github_pat_/glpat-/gj_) enters the file — no credential literal may be pasted in")
for i, ln in enumerate(text.splitlines(), 1):
    for m in re.finditer(r"[A-Za-z0-9]{24,}", ln):
        s = m.group(0)
        if re.fullmatch(r"[0-9a-f]+", s, re.I) is None:
            bad("line %d carries a token-shaped literal (%s...) — a long opaque run is the pasted-credential shape" % (i, s[:30]))
print("ok: w5")
PY
  then
    fail "w5: the env-only doctrine or the vault shape is violated (reason printed above)"
  fi
  if grep -qF "${U1}${U2}" "$WF" || grep -qF "${U3}${U4}" "$WF"; then
    fail "w5: an instance URL literal appears in the file (the grep-pinned twin of the python walk)"
  fi
  ok "w5: every secrets.* reference is env-only; the vault is exactly vars.CODER_URL + secrets.CODER_SESSION_TOKEN (the guard's vars.ROLE aside); the vars set is exactly {ROLE, CODER_URL} — the C17 dind-toggle switch left with the steps at C18; zero URL literals, no token-shaped literal"
fi

# --- w6: script wiring + the C04 marker wiring + the toolchain diag (AC6 re-pin)
if want w6; then
  [ -f "$WF" ] || fail "w6: $WF does not exist (designed-red)"
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

wf = sys.argv[1]


def bad(msg):
    print("FAIL: w6: %s" % msg, file=sys.stderr)
    sys.exit(1)


text = open(wf).read()
d = yaml.safe_load(open(wf))
jobs = d.get("jobs", {})


def runs(job):
    return [s.get("run", "") or "" for s in job.get("steps", [])]


det = [j for j in jobs.values() if any("coder-template-detect.sh" in r for r in runs(j))]
if len(det) != 1:
    bad("expected exactly one job invoking scripts/coder-template-detect.sh, got %d" % len(det))
dj = det[0]
steps = dj.get("steps", [])
co = [s for s in steps if str(s.get("uses", "")).startswith("actions/checkout")]
if not co:
    bad("the detect job has no actions/checkout step")
if co[0].get("with", {}).get("fetch-depth") != 0:
    bad("the detect job's checkout fetch-depth is %s — it must pin 0: detection diffs the whole range (marker..sha when the marker exists, before..sha when it does not) and the marker's own reachability check (git cat-file -e) needs the same history; at the depth-1 default the endpoints do not exist locally (the build-containers.yaml rationale, the V-6-1 shallow-clone law)" % co[0].get("with", {}).get("fetch-depth"))
# The C04 resolver step is DEAD at C27: ban it — no id: marker step, no
# steps.marker accessor, no MARKER_SHA string anywhere in the file (the
# detect env no longer reads it; AC1 exact-survivor census).
det_idx = [i for i, s in enumerate(steps)
           if "coder-template-detect.sh detect" in str(s.get("run", ""))]
if not det_idx:
    bad("no step runs coder-template-detect.sh detect (harness cannot locate the detect step)")
if any(isinstance(x, dict) and x.get("id") == "marker" for x in steps):
    bad("a run step with id: marker survived the C27 cutover — the resolver step is deleted (its output had no consumer past the detect env, and the detect env no longer reads it)")
if "steps.marker" in text or "MARKER_SHA" in text:
    bad("the dead resolver vocabulary survives in the file (steps.marker/MARKER_SHA) — the marker read is dead on this lane (AC1: this file is NOT a survivor)")
# The detect step's env accessors: EXACTLY the three payload keys
# byte-exact. C27 deleted the fourth (MARKER_SHA came from
# steps.marker.outputs.sha; the resolver that produced it is gone); the PR
# keys stay absent (the OQ2 ruling), and the C07 select carrier rides the
# values/body dual read (D21/D27 unchanged).
dstep = steps[det_idx[0]]
env = dstep.get("env", {})
EXPECTED_KEYS = ["EVENT_NAME", "EVENT_BEFORE", "SHA"]
if sorted(env) != sorted(EXPECTED_KEYS):
    bad("the detect step's env: keys are %s — expected EXACTLY %s: C27 retired the fourth (MARKER_SHA) and nothing joins the payload set without a re-pin of this leg (a key that goes missing reaches the script unset, not empty)" % (sorted(env), EXPECTED_KEYS))
for k, v in (("EVENT_NAME", "${{ forgejo.event_name }}"),
             ("EVENT_BEFORE", "${{ forgejo.event.before }}"),
             ("SHA", "${{ forgejo.sha }}")):
    if str(env.get(k)) != v:
        bad("the detect step's %s accessor is %r — expected byte-exact %r" % (k, env.get(k), v))
for k, why in (("BASE_SHA", "the PR keys stay absent (OQ2)"),
               ("HEAD_SHA", "the PR keys stay absent (OQ2)"),
               ("MANUAL_TEMPLATES", "the env unifies to SELECT (D21)")):
    if k in env:
        bad("the detect step carries %s — %s" % (k, why))
step_blob = "\n".join([str(v) for v in env.values()] + [str(dstep.get("run", ""))])
if "inputs.select" not in step_blob:
    bad("no inputs.select read at the detect site (the documented called-workflow form — half of the D22 dual read surviving D27)")
if "forgejo.event.inputs.select" not in step_blob:
    bad("no forgejo.event.inputs.select fallback (the fleet-proven dispatch accessor; D4 never bets on one accessor)")
if "marker=" in str(dstep.get("run", "")):
    bad("the detect step's verdict echo still names a marker — the echo lost its sixth token at C27 (event + endpoints only)")
push = [j for j in jobs.values() if any("coder-template-push.sh" in r for r in runs(j))]
if len(push) != 1:
    bad("expected exactly one job invoking scripts/coder-template-push.sh, got %d" % len(push))
pj = push[0]
pstep = [r for r in runs(pj) if "coder-template-push.sh" in r]
if not any("matrix.template" in r for r in pstep):
    bad("the push step does not pass the matrix template to scripts/coder-template-push.sh — the per-template matrix cell is the isolation unit")
if not any("coder version" in r for r in runs(pj)):
    bad("the push job's diag does not call 'coder version' — the plain call IS the toolchain check (D43): a pre-bake runner image dies here loudly (the runbook's UA3/UA4 sequencing state, not a pipeline bug)")
# Header reword pins (the 20-line sweep's w-side teeth, in-file): zero bare
# old-name tokens anywhere, and the Trigger./Detection. header names the
# main-sync fan caller. Composed needles (the ci-surface t8 self-safety
# technique): this suite must never carry the plain tokens it bans.
for name, rx in (("release" + ".yaml", re.compile("release" + r"[.]" + "yaml")),
                 ("containers-build" + ".yaml", re.compile("containers-build" + r"[.]" + "yaml"))):
    for i, ln in enumerate(text.splitlines(), 1):
        if "os.path.join" in ln:
            continue
        for m in rx.finditer(ln):
            before = ln[:m.start()]
            if before.endswith("/") and re.search(r"(?i)github|renamed|moved to", ln):
                continue
            bad("line %d carries the bare %s token (%s...) — the 20-line sweep re-fences the file to the build-charts.yaml/build-containers.yaml citations (D24)" % (i, name, ln.strip()[:80]))
header = []
for ln in text.splitlines():
    if re.match(r"^name:", ln):
        break
    if ln.lstrip().startswith("#"):
        header.append(ln)
hb = "\n".join(header)
if "main-sync" not in hb:
    bad("the header never names main-sync — the Trigger./Detection. paragraphs must carry the fan story (the push arm died; main-sync's prod-main fan calls this workflow; a dispatch never advances the shared marker)")
print("ok: w6")
PY
  then
    fail "w6: the script wiring is violated (reason printed above)"
  fi
  ok "w6: the detect job runs 'bash scripts/coder-template-detect.sh detect' with fetch-depth: 0 and NO resolver (no id: marker, no steps.marker, no MARKER_SHA anywhere); the detect step carries EXACTLY the three byte-exact payload accessors and the select dual-read, the verdict echo names no marker; the header carries the fan story with zero bare old-name tokens; the push job's diag calls coder version; the push step invokes scripts/coder-template-push.sh with the matrix template"
fi

# --- w8: fence shape — off the shared ref entirely (C27 inversion) -------------------
if want w8; then
  [ -f "$WF" ] || fail "w8: $WF does not exist (designed-red)"
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

wf = sys.argv[1]
raw = open(wf).read()
d = yaml.safe_load(open(wf))
jobs = (d or {}).get("jobs") or {}
on = d.get("on", d.get(True))
REF = "refs/heads/ci/last-built"


def bad(msg):
    print("FAIL: w8: %s" % msg, file=sys.stderr)
    sys.exit(1)


adv = [n for n in jobs if "advance" in str(n).lower()]
if adv:
    bad("advance-named job(s) %s — the t16 fence shape bans them: a per-builder advance on the shared ci/last-built ref is the D54 poison (one green fire would swallow a sibling failed range); main-sync's aggregate is the single writer (w4 pins the job set; this pin is the fence half)" % adv)
pushes = [ln.strip() for ln in raw.splitlines()
          if re.search(r"git\s+push", ln) and REF in ln and not ln.strip().startswith("#")]
if pushes:
    bad("the file carries marker-push statement(s) %s — we are a READER of the shared marker, never a writer (the t16 single-writer fence: of the four-file allow-set, exactly main-sync.yaml pushes the ref)" % pushes[:2])
# C27 INVERTS the read clause: this lane left the marker entirely (the
# per-object templates/<name>/* ledger replaced it), so a surviving name
# here is a RESURRECTED reader — the AC1 exact-survivor census lists this
# file as a NON-survivor.
if REF in raw:
    bad("the file still names %s — C27 cut this lane to the per-object state-tag ledger and the marker READ died; a surviving reference is a resurrected reader (the writer ban above and this reader ban together fence this lane off the ref for good)" % REF)
if not isinstance(on, dict) or "workflow_call" not in on:
    bad("the on: block does not carry workflow_call — the called-run trigger is the C15 called-run contract (w2 pins the exact key set; this is the fence's trigger half)")
print("ok: w8")
PY
  then
    fail "w8: the fence shape is violated (reason printed above)"
  fi
  ok "w8: fence shape — NO advance-named job; ZERO git push statements naming refs/heads/ci/last-built AND ZERO occurrences of the ref itself (the C27 inversion: this lane neither writes nor reads the shared ref); the on: block carries workflow_call (the called-run trigger present)"
fi

# --- w9: step-owned warning law, executed (C27 ledger re-aim) --------------
# The upstream forgejo-build-containers.sh t14 shape, minus the PR arm
# (the OQ2 ruling) and re-keyed to the LEDGER law: the staged detect-step
# body + the shipped detector + the shipped tag-state helper run in a
# scratch git repo. The script's stderr (its fallback/sentinel announces)
# is the script's channel and is discarded here; the STEP's stdout is the
# pin surface — the step-owned warning law (OQ12: one law governs).
# Scratch layout: commit a (all files), b (templates + chart), c (chart
# only), d (ungated-only). Under the ledger law the seeds drive the
# answers: untagged every fire is the first-fire include (never empty);
# with every template tagged at the tip the fire is ledger-clean and the
# payload endpoints only pick the calm branch (dispatch, before==sha echo)
# from the anomaly branch (a real range warns).
w9_step() { # $1 sdir, $2 label, $3 expect(yes|no), $4.. env pairs
  local sdir="$1" label="$2" expect="$3"
  shift 3
  local out rc
  if out=$( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME= EVENT_BEFORE= SHA= \
      ${SWEEP:-} "$@" bash step.sh 2>/dev/null ); then
    rc=0
  else
    rc=$?
  fi
  [ "$rc" -eq 0 ] || { printf 'FAIL: w9: the detect step exited %d when executed for the %s scenario — the run body must stay offline-executable for its warning scope to be pinnable\n' "$rc" "$label" >&2; return 1; }
  case "$out" in
    *"templates:"*) ;;
    *) printf 'FAIL: w9: the step run for the %s scenario printed no verdict line (a "…templates:" echo) — the verdict cannot be dropped: a green run that pushed nothing must read differently from a range that resolved to nothing\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *"event "*) ;;
    *) printf 'FAIL: w9: the %s scenario verdict line does not name the event — the echo must carry event + endpoints (legibility is the ruling; the marker endpoint died at C27)\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *'marker='*) printf 'FAIL: w9: the %s scenario echo still names a marker endpoint — the sixth token died with the marker (C27)\n' "$label" >&2; return 1 ;;
  esac
  local warned=no
  case "$out" in *'::warning::'*) warned=yes ;; esac
  if [ "$expect" = yes ] && [ "$warned" = no ]; then
    printf 'FAIL: w9: the %s scenario resolved an empty set with NO ::warning:: — the step-owned warning (OQ12) was silenced for an arm that must warn (only the dispatch no-op, the before==sha echo and the empty-payload call fan are exempt)\n' "$label" >&2
    return 1
  fi
  if [ "$expect" = no ] && [ "$warned" = yes ]; then
    printf 'FAIL: w9: the %s scenario WARNED although it is an exempt shape — a silently dropped exemption (the dispatch no-op and the before==sha echo are correct semantics; the call fan reads the ledger, not an anomaly)\n' "$label" >&2
    return 1
  fi
  return 0
}

w9_info() { # $1 sdir, $2 label, $3.. env pairs — the calm verified-empty posture
  local sdir="$1" label="$2"
  shift 2
  local out rc
  if out=$( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME= EVENT_BEFORE= SHA= \
      ${SWEEP:-} "$@" bash step.sh 2>/dev/null ); then
    rc=0
  else
    rc=$?
  fi
  [ "$rc" -eq 0 ] || { printf 'FAIL: w9: the detect step exited %d in the %s ledger-clean scenario\n' "$rc" "$label" >&2; return 1; }
  case "$out" in
    *'::warning::'*) printf 'FAIL: w9: the %s scenario WARNED — a ledger-verified empty set is the GOOD case: an info line, never an anomaly annotation (every template at its derived base proves nothing was missed; a green run must never block the fan aggregate advance)\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *'::notice::'*) printf 'FAIL: w9: the %s scenario emitted a ::notice:: — the info line stays a plain echo on this runner (v13.2.0 does not interpret it, the cf-6 OQ-3 class)\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *'verified empty'*) ;;
    *) printf 'FAIL: w9: the %s scenario carries no verified-empty info line on stdout — the ledger-empty exit must announce itself as informational, not fall silent (the "verified empty" token is the stable grep; a fresh owner wording re-pins the token, never the posture)\n' "$label" >&2; return 1 ;;
  esac
  return 0
}

leg_w9() {
  [ -f "$WF" ] || { printf 'FAIL: w9: %s does not exist (designed-red)\n' "$WF" >&2; return 1; }
  [ -f "$DETECT" ] || { printf 'FAIL: w9: %s does not exist — the behavioral leg stages the SHIPPED detector\n' "$DETECT" >&2; return 1; }
  [ -f "$STATE" ] || { printf 'FAIL: w9: %s does not exist — the C27 detector delegates its changed walk to the SHIPPED tag-state helper\n' "$STATE" >&2; return 1; }
  local sdir
  sdir=$(mktemp -d /tmp/opencode/coder-template-push-w9.XXXXXX) \
    || { printf 'FAIL: w9: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/charts/coder/coder-templates/kubernetes" \
           "$sdir/charts/coder/coder-templates/kubernetes-hardened" \
           "$sdir/charts/coder/coder-templates/ungated" "$sdir/scripts" \
    || { printf 'FAIL: w9: harness could not stage the scratch tree\n' >&2; return 1; }
  cp "$DETECT" "$sdir/scripts/coder-template-detect.sh" \
    || { printf 'FAIL: w9: harness could not copy the shipped detector into the scratch repo\n' >&2; return 1; }
  cp "$STATE" "$sdir/scripts/forgejo-tag-state.sh" \
    || { printf 'FAIL: w9: harness could not stage the shared tag-state helper (the C27 detector delegates its walk to it)\n' >&2; return 1; }
  echo 'terraform' > "$sdir/charts/coder/coder-templates/kubernetes/main.tf"
  echo 'terraform' > "$sdir/charts/coder/coder-templates/kubernetes-hardened/main.tf"
  echo 'not a template' > "$sdir/charts/coder/coder-templates/ungated/README.md"
  echo 'chart' > "$sdir/charts/coder/Chart.yaml"
  git -C "$sdir" init -q . && git -C "$sdir" config user.email test@example.invalid && git -C "$sdir" config user.name test \
    && git -C "$sdir" add -A && git -C "$sdir" commit -qm a \
    || { printf 'FAIL: w9: harness could not init the scratch git repo (scratch trees must be their own repo)\n' >&2; return 1; }
  local S_A; S_A=$(git -C "$sdir" rev-parse HEAD) || return 1
  echo 'terraform c1' >> "$sdir/charts/coder/coder-templates/kubernetes/main.tf"
  echo 'terraform c1' >> "$sdir/charts/coder/coder-templates/kubernetes-hardened/main.tf"
  echo 'untouched' >> "$sdir/charts/coder/coder-templates/ungated/README.md"
  echo 'chart c1' >> "$sdir/charts/coder/Chart.yaml"
  git -C "$sdir" add -A && git -C "$sdir" commit -qm b || return 1
  local S_B; S_B=$(git -C "$sdir" rev-parse HEAD) || return 1
  echo 'chart c2' >> "$sdir/charts/coder/Chart.yaml"
  git -C "$sdir" add -A && git -C "$sdir" commit -qm c || return 1
  local S_C; S_C=$(git -C "$sdir" rev-parse HEAD) || return 1
  echo 'd' >> "$sdir/charts/coder/coder-templates/ungated/README.md"
  git -C "$sdir" add -A && git -C "$sdir" commit -qm d || return 1
  local S_D; S_D=$(git -C "$sdir" rev-parse HEAD) || return 1
  # Stage the detect step's run body (the emit step — the one carrying
  # changed-templates=). C27: the select interpolations resolve EMPTY in
  # staging (the leak guard reaches the same empty; the value-carrying
  # grammar arms are pinned by the detect suite's dispatch legs).
  if ! python3 - "$WF" "$sdir/step.sh" <<'PY'
import re, sys, yaml

wf, out = sys.argv[1:3]
jobs = (yaml.safe_load(open(wf)) or {}).get("jobs") or {}
texts = []
for job in jobs.values():
    for s in (job or {}).get("steps", []):
        if isinstance(s, dict) and s.get("run") and "changed-templates=" in str(s.get("run", "")):
            texts.append(str(s.get("run", "")))
if len(texts) != 1:
    print("FAIL: w9: %d run bodies carry changed-templates=, expected the one emit step (the body is not staged for execution)" % len(texts), file=sys.stderr)
    sys.exit(1)
body = re.sub(r'\$\{\{[^}]*inputs\.select[^}]*\}\}', '', texts[0])
open(out, "w").write(body)
PY
  then
    printf 'FAIL: w9: could not stage the detect-step body from %s\n' "$WF" >&2
    rm -rf "$sdir"
    return 1
  fi
  # C07: sweep every env key the detect step declares (scenarios override
  # via "$@" after this). C27: the sweep no longer carries MARKER_SHA; the
  # staged body must execute with EXACTLY the declared set — a body that
  # still read a sixth var would run off a stale harness default here.
  SWEEP=$(python3 - "$WF" <<'PY'
import sys, yaml
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
keys = set()
for job in jobs.values():
    for s in (job or {}).get('steps', []):
        if isinstance(s, dict) and 'coder-template-detect.sh detect' in str(s.get('run', '')):
            keys |= set((s.get('env') or {}))
print(' '.join('%s=' % k for k in sorted(keys)))
PY
)
  # The seven ledger-era shapes: the dispatch pair (empty list +
  # all-ungated — the retired C02 divergence) silent; the untagged-ledger
  # call fire answers the first-fire include (never empty, silent); with
  # every template mint-seeded at the tip the ledger-clean fire WARNS on a
  # real push range (a real range with nothing to build is the anomaly the
  # C16 scope kept) and reads the calm info line on the before==sha echo
  # and on the call fan; a fresh move over the seeded ledger answers
  # non-empty silent again (the lag law).
  w9_step "$sdir" 'empty dispatch list'         no  EVENT_NAME=workflow_dispatch SELECT= "SHA=$S_D" || return 1
  w9_step "$sdir" 'all-ungated dispatch list'   no  EVENT_NAME=workflow_dispatch SELECT=ungated "SHA=$S_D" || return 1
  w9_step "$sdir" 'untagged-ledger call fire'   no  EVENT_NAME=workflow_call "EVENT_BEFORE=" "SHA=$S_D" || return 1
  git -C "$sdir" tag templates/kubernetes/2026.11.1 "$S_D" \
    && git -C "$sdir" tag templates/kubernetes-hardened/2026.11.1 "$S_D" \
    || { printf 'FAIL: w9: harness could not mint-seed the scratch ledger\n' >&2; return 1; }
  w9_step "$sdir" 'ledger-clean real range warns' yes EVENT_NAME=push "EVENT_BEFORE=$S_C" "SHA=$S_D" || return 1
  w9_info "$sdir" 'ledger-clean before-equals-sha echo' EVENT_NAME=push "EVENT_BEFORE=$S_D" "SHA=$S_D" || return 1
  w9_info "$sdir" 'ledger-clean call fan'        EVENT_NAME=workflow_call "EVENT_BEFORE=" "SHA=$S_D" || return 1
  echo 'terraform e1' >> "$sdir/charts/coder/coder-templates/kubernetes/main.tf"
  git -C "$sdir" add -A && git -C "$sdir" commit -qm e || return 1
  w9_step "$sdir" 'lagging fire over seeded ledger' no EVENT_NAME=workflow_call "EVENT_BEFORE=" SHA="$(git -C "$sdir" rev-parse HEAD)" || return 1
  rm -rf "$sdir"
  ok "w9: the step-owned warning law executes right on seven ledger-era shapes — the dispatch pair (empty + all-ungated, the retired C02 divergence) stays silent, the untagged-ledger call answers the first-fire include silently, the mint-seeded ledger answers the sentinel (real range WARNS, before==sha echo and call fan read the calm verified-empty info line with no annotation and no ::notice::), and a fresh move answers non-empty silent (the lag law); the echo names no marker (the sixth token died at C27; job-log legibility only, no UI-chip claim)"
}
if want w9; then
  leg_w9 || fail "w9: see the w9 detail above"
fi

# --- w10: the lane-complete terminal, shape-pinned (C15/D49) -----------------
# The #430 PROVEN lane (detect completed at 10s; the wrapper stayed stuck
# forever) gets the same close shape as the other two callees: LAST job,
# no if:, needs ONLY detect-changes, ubuntu-24.04, one set -euo pipefail
# step capturing needs.detect-changes.outputs.changed-templates quoted and
# echoing it, implicit exit 0. The close is a HYPOTHESIS pending the first
# live fan (D49 falsification table; MAJOR-1 tense law — no past-tense
# close claim in the comment region).
leg_w10() {
  if ! python3 - "$WF" <<'PYEOF'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
ROOT = 'detect-changes'
OUT = 'changed-templates'


def bad(msg):
    print(f'FAIL: w10: {msg}', file=sys.stderr)
    sys.exit(1)


if 'lane-complete' not in jobs:
    bad('no lane-complete job — D49 proved THIS lane unclosable (run #430: detect green at 10s, wrapper stuck forever while its push leg correctly never materialized)')
order = list(jobs)
if order[-1] != 'lane-complete':
    bad(f'lane-complete declared at position {order.index("lane-complete") + 1} of {len(order)} — the terminal must be LAST (shape law)')
job = jobs['lane-complete'] or {}
if 'if' in job:
    bad(f'lane-complete carries if: {job.get("if")!r} — a guarded terminal IS the unmaterialized-child bug')
needs = job.get('needs')
needs_l = [needs] if isinstance(needs, str) else (needs or [])
if needs_l != [ROOT]:
    bad(f'lane-complete.needs is {needs!r}, expected exactly the always-runs root {ROOT!r} (a work-leg need re-opens the freeze; noneed could close over red — worst-of law)')
if job.get('runs-on') != 'ubuntu-24.04':
    bad(f'lane-complete.runs-on is {job.get("runs-on")!r}, expected ubuntu-24.04')
steps = job.get('steps') or []
# The terminal is the one-step verdict echo; the body pinned below is
# byte-frozen.
if not (len(steps) == 1 and isinstance(steps[0], dict) and 'run' in steps[0]):
    bad(f'lane-complete steps are {len(steps)} ({[s.get("name") for s in steps]}), expected the single verdict echo (C18 restores the preimage one-step terminal; the verdict body is the byte-frozen terminal step)')
body = str(steps[0]['run']) if steps else ''
if not (body.lstrip().splitlines() and body.lstrip().splitlines()[0] == 'set -euo pipefail'):
    bad('the step is not headed set -euo pipefail (the house run-head; the t45 block count rides it)')
m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)='\$\{\{\s*needs\." + ROOT + r"\.outputs\." + re.escape(OUT) + r"\s*\}\}'", body)
if not m:
    bad(f'no quoted-assignment capture of needs.{ROOT}.outputs.{OUT}')
var = m.group(1)
if not re.search(r'echo[^\n]*\$\{?' + var, body):
    bad(f'no echo references the captured {var}')
if 'exit 1' in body:
    bad('the terminal carries exit 1 — implicit exit 0 IS the close')
if re.search(r'\[\s+["\']?\$\{?' + var, body):
    bad('the terminal TESTS the changed set — any gate re-creates the conditional bug')
lines = raw.split('\n')
i0 = next((i for i, l in enumerate(lines) if re.match(r'^  lane-complete:\s*$', l)), None)
if i0 is None:
    bad('no two-space lane-complete: key line')
comments = []
for l in lines[i0 + 1:i0 + 14]:
    if l.strip().startswith('#'):
        comments.append(l)
    else:
        break
region = '\n'.join(comments)
if not ('D49' in region and '#430' in region):
    bad('the WHY comment omits D49 or #430')
if not ('D52' in region and '#433' in region):
    bad('the WHY comment omits D52 or #433 — C16 Task 5 re-truths this terminal to the materialization law (the terminals ran green on #433 while the if:-skipped push leg left the wrapper blocked; every declared child must materialize)')
if not re.search(r'(?i)nothing to build IS a success', region):
    bad('the comment omits the owner law verbatim')
if re.search(r'(?i)first (live )?fan', region):
    bad('the stale first-live-fan close-HYPOTHESIS phrasing survives — #433/#434 answered it (D52); the comment narrates the OBSERVED materialization law now (C16 Task 5 dead vocabulary)')
for sent in re.split(r'(?<=[.!?])\s+', region):
    if (re.search(r'(?i)(verified|observed|confirmed)[^.\n]{0,120}clos|clos[^.\n]{0,120}(verified|observed|confirmed)', sent)
            and '#433' not in sent and '#434' not in sent):
        bad(f'past-tense close claim without a #433/#434 citation: {sent!r} — past tense is reserved for the observed evidence; forward claims stay future-framed (re-aimed MAJOR-1 tense law)')
PYEOF
  then
    return 1
  fi
  ok "w10: lane-complete LAST-declared, if-free, needs ONLY detect-changes, ubuntu-24.04, and exactly ONE set -euo pipefail step with the quoted changed-templates capture echoed unconditionally, implicit exit 0; the WHY comment names D49/#430/D52/#433/the owner law, carries no first-live-fan hypothesis phrasing, and keeps close claims future-framed unless citing #433/#434 — the #430-proven lane's close shape pinned under the D52 re-truth (C18: the C17 leading toggle is gone, the verdict body is steps[0] again)"
}
if want w10; then
  leg_w10 || fail "w10: see the w10 detail above"
fi

# --- w11: materialization at step level (C16 D52: role-only job guards, the
# push leg reports on every fire, the sentinel decides at step level) --------
# The push job's if: becomes the root guard verbatim (the event/emptiness
# terms LEFT job level — an if-skipped push leg never materializes and the
# wrapper hangs, the #433 shape this lane demonstrated). The leg opens with
# an unconditional `leg guard` step and its 3 working steps carry the sentinel
# step-guard byte. The detect step's empty-set block tests sentinel+belt and
# the warning re-truths to the report posture (C16-7).
leg_w11() {
  [ -f "$WF" ] || fail "w11: $WF does not exist (designed-red)"
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
ROOT_GUARD = "contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')"
PUSH_STEP_IF = "needs.detect-changes.outputs.changed-templates != '[\"none\"]'"


def bad(msg):
    print(f'FAIL: w11: {msg}', file=sys.stderr)
    sys.exit(1)


# (a) every job guard is absent (terminal) or EXACTLY the root guard byte —
# the old push guard's appended != '[]' term is the D52 hang class.
for jid, jd in sorted(jobs.items()):
    expr = (jd or {}).get('if')
    if expr is None:
        continue
    if expr != ROOT_GUARD:
        bad(f'job {jid} if: is {expr!r}, expected exactly {ROOT_GUARD!r} (C16: role-only at job level, byte-equal to the root guard; no null clause — the narrow-on-unset law stands)')
# (b) the push leg opens with the unconditional leg guard at steps[0]: no if:,
# set -euo pipefail, quoted changed-templates capture, echo naming the leg +
# D52 + law.
pj = jobs.get('push') or {}
steps = pj.get('steps') or []
guard = steps[0] if steps else {}
if (guard.get('name') or '').strip().lower() != 'leg guard':
    bad(f'push: first step is {guard.get("name")!r}, expected the leg guard — the unconditional opener is what makes the leg REPORT on every fire (C16 AC4)')
if 'if' in guard:
    bad(f'push: the leg guard carries if: {guard.get("if")!r} — a guarded guard re-creates the skip it replaces')
body = str(guard.get('run') or '')
if 'set -euo pipefail' not in body:
    bad('push: the leg guard lost its bash -euo pipefail shell line')
if not re.search(r"CHANGED='\$\{\{\s*needs\.detect-changes\.outputs\.changed-templates\s*\}\}'", body):
    bad("push: the leg guard must capture needs.detect-changes.outputs.changed-templates into a quoted CHANGED variable")
if 'push leg' not in body or 'nothing to build IS a success' not in body or 'D52' not in body:
    bad('push: the leg guard echo must name the leg, cite D52 and carry the owner law "nothing to build IS a success"')
# (c) the 3 working steps (after the leg guard) carry the sentinel
# step-guard byte. C27 adds a FOURTH working step — 'mint state tags' —
# deliberately OUTSIDE that guard: its sentinel posture is the body's own
# early-exit (w15 pins the no-if: shape and executes the three postures),
# and a step-level if: there would be a second skip law beside the body's.
working = steps[1:]
gated = [s for s in working if s.get('if') == PUSH_STEP_IF]
if len(gated) != 3:
    bad(f'push: {len(gated)} steps carry the step-level guard, expected 3 — each must carry exactly {PUSH_STEP_IF!r}')
MINT_STEP = 'mint state tags'
ungated = [s.get('name') or s.get('id') or '?' for s in working
           if s.get('if') != PUSH_STEP_IF
           and (s.get('name') or '').strip().lower() != MINT_STEP]
if ungated:
    bad(f'push: working steps WITHOUT the sentinel guard: {ungated} — a push step outside the guard would push on an empty changed set (the sole exempt step is the C27 mint step, named below)')
if not any((s.get('name') or '').strip().lower() == MINT_STEP for s in working):
    bad("push: no 'mint state tags' step — C27 landed the state mint on this lane (w15 pins its shape and execution; the guard exemption above exists for exactly it, and a fourth GUARDED step would double the skip law)")
# (d) if: contexts whitelist fleet-wide: steps.* / matrix.* inside any if: is
# the per-vertex resolution class that freezes the job graph (C16-3).
offs = []
for jid, jd in sorted(jobs.items()):
    jexpr = str((jd or {}).get('if') or '')
    if 'steps.' in jexpr or 'matrix.' in jexpr:
        offs.append(f'{jid}.if')
    for s in (jd or {}).get('steps') or []:
        sexpr = str(s.get('if') or '')
        if 'steps.' in sexpr or 'matrix.' in sexpr:
            offs.append(f"{jid}.{s.get('id') or s.get('name')}")
if offs:
    bad(f'if: expressions referencing per-vertex contexts: {offs} — allowed contexts are forgejo.event_name / vars.ROLE / needs.<job>.outputs (C16-3)')
# (e) the detect step: empty-set block tests sentinel + belt; the warning
# re-truths (the push job never skips — it reports).
det = jobs.get('detect-changes') or {}
dtext = '\n'.join(str(s.get('run') or '') for s in (det.get('steps') or []))
if not any('["none"]' in ln and '[]' in ln for ln in dtext.splitlines()):
    bad('no line compares the changed set against BOTH the sentinel and the belt [] — C16 AC5: sentinel first, bare-[] belt against a rolled-back script')
warn = [ln for ln in dtext.splitlines() if '::warning::' in ln]
if not warn:
    bad('the detect step lost its ::warning:: for empty non-exempt sets')
if any(re.search(r'(?i)(arms?|legs?|jobs?)\s+will\s+skip', ln) for ln in warn):
    bad('the warning still promises the push job WILL SKIP — job-level skips are the D52 class; the leg materializes and reports (C16-7 re-truth)')
if not any('nothing-to-build' in ln for ln in warn):
    bad('the warning never says the push leg will report nothing-to-build (the C16-7 re-truthed wording)')
PY
  then
    return 1
  fi
  ok "w11: push if: is the root guard byte verbatim (the run-5 != '[]' term is FATAL per D52); the push leg opens with an unconditional leg guard (steps[0]: quoted changed-templates capture, D52 echo) and its 3 working steps carry the sentinel step-guard byte; no if: touches steps./matrix. contexts; the detect empty block tests sentinel+belt and the warning re-truths to the report posture [C16 AC2-AC5; C18 preimage re-aim]"
}
if want w11; then
  leg_w11 || fail "w11: see the w11 detail above"
fi

# --- w12: dead-phrase zero-occurrence fence (C16 review MAJOR-1 + MINOR/NIT-1) --
# C16 re-truths the callees' comments to the D52 materialization law; this leg is
# the fence the r1 review found missing, so the same phrases cannot grow back:
#   * the push-job guard comment still narrated the falsified C15 sentence — that
#     an empty changed set skips-the-whole-matrix and the no-op reads-as-a-skip.
#     C16 made the guard role-only and the matrix never skips: an empty set is the
#     one-cell ["none"] sentinel RUN, so that sentence contradicts the D52 comment
#     beside it (a stale comment is worse than none).
#   * the skipped-as-if-cells / as-an-if-cell coinages (both callees' lane-complete
#     narration) name a matrix word for what were job-level if:-skips; cells belong
#     to matrices, these were jobs — the truthful wording names the if: instead.
# The needles themselves live in DEAD_PUSH/DEAD_CELL below, fragment-joined for
# self-safety so this file never holds the literal a repo-wide sweep would scan.
# The pin bans the falsified CLAIM strings, not one full sentence, so it is
# wording-independent: any re-truth that keeps the claim in other words still
# trips it, and a truthful re-truth that drops the claim passes.
leg_w12() {
  [ -f "$WF" ] || fail "w12: $WF does not exist"
  if ! python3 - "$WF" <<'PY'
import glob, os, re, sys

wf = sys.argv[1]
raw = open(wf).read()


def bad(msg):
    print(f'FAIL: w12: {msg}', file=sys.stderr)
    sys.exit(1)


# Self-safety (this suite's U1/U2 + w6 joined-needle rule): build each dead
# phrase from two fragments so this test file never holds the joined literal a
# future repo-wide dead-phrase sweep would scan for. Only the runtime join is the
# dead coinage; every fragment is ordinary on its own.
DEAD_PUSH = ["skips the whole " + "matrix",
             "reading as a " + "skip"]
DEAD_CELL = ["skipped as if-" + "cells",
             "as an if-" + "cell"]
DEAD_ALL = DEAD_PUSH + DEAD_CELL

# (a) region pin — the push-job guard comment (the 4-space comment block right
# after the 2-space push: key, the same slice main-sync t23 cuts at its regions).
m = re.search(r'(?m)^  push:\n((?:[ ]{4}#.*\n)*)', raw)
if m is not None:
    hits = [lit for lit in DEAD_PUSH if lit in m.group(1)]
    if hits:
        bad('the push-job guard comment still carries the falsified C15 sentence '
            f'{hits!r} — the guard is role-only and the matrix never skips: an '
            'empty changed set is the one-cell sentinel RUN, not a skip. Re-truth '
            'it to the role-guard-only law [C16 review MAJOR-1]')

# (b) fleet sweep — the same strings, plus the if-cell coinages, at zero count in
# EVERY .forgejo/workflows file (prose included), so the class cannot regrow in a
# sibling callee. The fleet dir is the pin file's own directory, so a scratch copy
# redirects the whole sweep.
fleet_dir = os.path.dirname(os.path.abspath(wf))
files = sorted(glob.glob(os.path.join(fleet_dir, '*.yaml')))
if not files:
    bad(f'fleet sweep found no .yaml under {fleet_dir} — an empty sweep proves '
        'nothing (harness fault)')
offenders = []
for f in files:
    base = os.path.basename(f)
    for i, ln in enumerate(open(f).read().splitlines(), 1):
        offenders += [f'{base}:{i}:{lit}' for lit in DEAD_ALL if lit in ln]
if offenders:
    bad('dead phrasing in the fleet ' + repr(offenders) + ' — the falsified C15 '
        'matrix-skip claim and the if-cell coinages are all dead vocabulary under '
        'D52 (a job-level if:-skipped job is not a matrix cell); re-truth them to '
        'the role-guard-only law [C16 review MAJOR-1 + MINOR/NIT-1]')

# (c) C27 marker-vocabulary sweep, scoped to THIS file (the AC1 exact-
# survivor census names push-coder-template.yaml a NON-survivor; the
# survivors — build-charts.yaml, main-sync.yaml — legitimately keep the
# words, so the sweep must not widen to the fleet). Fragment-joined for
# self-safety like the dead phrases above.
C27_DEAD = ['MARK' + 'ER_SHA', 'ci/' + 'last-built', 'steps.' + 'marker',
            'base=' + 'marker', 'base=' + 'tip-only', 'tip' + '-only',
            'mark' + 'er']
low = raw.lower()
hits = sorted({tok for tok in C27_DEAD if tok.lower() in low})
if hits:
    bad('the dead marker vocabulary ' + repr(hits) + ' survives in this '
        'workflow — C27 cut the coder lane to the per-object '
        'templates/<name>/<20yy.M.N> state tags and the marker words died '
        'with it (headers re-truth: the file must teach the LEDGER story, '
        'not a eulogy for the ref it no longer reads) [C27; AC1]')

print('ok: w12')
PY
  then
    return 1
  fi
  ok "w12: dead-phrase zero-occurrence fence — the push-job guard comment carries none of the falsified C15 matrix-skip strings, those strings plus the if-cell coinages occur zero times across every .forgejo/workflows yaml (prose included), AND the C27 sweep holds the marker vocabulary (MARKER_SHA, ci/last-built, steps.marker, base= tokens, tip-only, marker) to zero occurrences in THIS file (the AC1 non-survivor census; wording-independent fences on both classes) [MAJOR-1 + MINOR/NIT-1; C27]"
}
if want w12; then
  leg_w12 || fail "w12: see the w12 detail above"
fi

# --- w13: the timeout grid on this lane (C17 A3 AC4; C27 OUT-set re-key) ----------
# The file-local twin of forgejo-main-sync.sh's t25 cross-file sweep (it exists
# so a coder-lane regression names this file, and so the CODER_WF mutation
# override can bite): the {10,30,10} job map (push 30 = band top for Coder
# agent-build variance over the observed 13m24s pr cell), and step-level 3 on
# exactly the 2 diag + 1 leg-guard steps — never on the two output writers
# (#1715 drops a killed step's GITHUB_OUTPUT writes). C27 re-keys the OUT
# set: the resolver died with the marker, the ledger step joins as the
# second output writer; the mint step writes no outputs (no timeout).
leg_w13() {
  [ -f "$WF" ] || fail "w13: $WF does not exist"
  if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
TIME = {'detect-changes': 10, 'push': 30, 'lane-complete': 10}
NINE_LOCAL = {('detect-changes', 'diag'), ('push', 'diag'), ('push', 'leg guard')}
# C27: the marker resolver step died; the ledger step joins the output
# writers (it emits the nmap map) — neither wears a step timeout (#1715).
OUT = {'detect changed templates', 'resolve the template state-tag ledger'}


def bad(msg):
    print(f'FAIL: w13: {msg}', file=sys.stderr)
    sys.exit(1)


if set(jobs) != set(TIME):
    bad(f'jobs are {sorted(jobs)}, expected the timeout-grid set {sorted(TIME)}')
got3 = set()
for jn, jd in sorted(jobs.items()):
    if jd.get('timeout-minutes') != TIME[jn]:
        bad(f'{jn}: timeout-minutes is {jd.get("timeout-minutes")!r}, expected {TIME[jn]} (the C17 blast-radius table: detect floor 10, push band-top 30 over the observed 13m24s pr cell, terminal floor 10)')
    steps = jd.get('steps') or []
    for s in steps:
        nm = (s.get('name') or '').strip().lower()
        if 'timeout-minutes' in s:
            if not (s.get('timeout-minutes') == 3 and nm in ('diag', 'leg guard')):
                bad(f'{jn}: step {s.get("name")!r} carries timeout-minutes {s.get("timeout-minutes")!r} — only the diag/leg-guard steps carry 3')
            got3.add((jn, nm))
        if nm in OUT and 'timeout-minutes' in s:
            bad(f'{jn}: output-writing step {s.get("name")!r} wears a step timeout — the #1715 output-drop class re-opened')
if got3 != NINE_LOCAL:
    bad(f'step-3 set {sorted(got3)} != the three local diag/leg-guard steps {sorted(NINE_LOCAL)}')
PY
  then
    return 1
  fi
  ok "w13: the timeout grid on this lane — job timeouts exactly {detect-changes 10, push 30, lane-complete 10}, and step-level 3 lands on exactly the 2 diag + 1 leg-guard steps (zero on the output writers and everywhere else) [C17 AC4; C18 grid-only]"
}
if want w13; then
  leg_w13 || fail "w13: see the w13 detail above"
fi

# --- w14: the ledger step, shape + executed (C27) --------------------------
# The build-containers lane's C26 ledger step, ported to the coder lane's
# vocabulary: id: ledger in the detect job, the nmap job output wired, N
# resolved ONCE in the full-depth job (the bare-checkout push cells cannot
# read tags). Executed against the staged body + the shipped helper.
leg_w14() {
  [ -f "$WF" ] || fail "w14: $WF does not exist (designed-red: the ledger step is not landed)"
  [ -f "$STATE" ] || fail "w14: $STATE does not exist (harness fault)"
  local ldir
  ldir=$(mktemp -d /tmp/opencode/coder-template-push-w14.XXXXXX) || fail "w14: harness could not stage"
  mkdir -p "$ldir/scripts" || fail "w14: harness could not stage scripts/"
  cp "$STATE" "$ldir/scripts/forgejo-tag-state.sh" || fail "w14: harness could not stage the helper"
  if ! python3 - "$WF" "$ldir/ledger.sh" <<'PY'
import sys, yaml
wf, out = sys.argv[1:3]
jobs = (yaml.safe_load(open(wf)) or {}).get("jobs") or {}
cands = []
for jd in jobs.values():
    for st in (jd or {}).get("steps", []):
        if isinstance(st, dict) and st.get("id") == "ledger":
            cands.append(str(st.get("run", "")))
if len(cands) != 1:
    print("FAIL: w14: %d steps with id: ledger, expected exactly the one in the detect job (designed-red: the ledger step is not landed)" % len(cands), file=sys.stderr)
    sys.exit(1)
open(out, "w").write(cands[0])
PY
  then
    rm -rf "$ldir"
    fail "w14: the ledger step is missing or unpinnable (reason above)"
  fi
  # Shape first (in the same walk cheaply): the nmap job output is wired.
  if ! python3 - "$WF" <<'PY'
import sys, yaml
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get("jobs") or {}
det = jobs.get("detect-changes") or {}
outs = (det.get("outputs") or {})
def bad(msg):
    print(f'FAIL: w14: {msg}', file=sys.stderr)
    sys.exit(1)
if outs.get("nmap") != "${{ steps.ledger.outputs.nmap }}":
    bad(f"the detect job's nmap output is {outs.get('nmap')!r} — expected ${{{{ steps.ledger.outputs.nmap }}}} (the mint cells read it through needs; an unwired map makes every cell die LOUD)")
PY
  then
    rm -rf "$ldir"
    fail "w14: the nmap output wiring is violated (reason above)"
  fi
  local STAMP rc
  STAMP=$(date +%Y.%m)
  # (a) the sentinel fire: empty map, exit 0, no clock read needed.
  rc=0
  ( cd "$ldir" && env GITHUB_OUTPUT="$ldir/output" CHANGED='["none"]' bash ledger.sh ) >"$ldir/a.out" 2>"$ldir/a.err" || rc=$?
  [ "$rc" -eq 0 ] || { rm -rf "$ldir"; fail "w14a: the sentinel fire exited $rc — a sentinel fire costs nothing and must never red the detect job"; }
  grep -q '^nmap={}$' "$ldir/output" || { rm -rf "$ldir"; fail "w14a: the sentinel fire did not emit nmap={} (got: $(tr '\n' '|' < "$ldir/output"))"; }
  # (b) a seeded ledger answers name→STAMP.1 over next-version; an empty
  # lineage seeds STAMP.1 LOUD; an unreadable ledger gets NO entry (the
  # cell dies at the mint; the fan stays green).
  git -C "$ldir" init -q . && git -C "$ldir" config user.email t@e.invalid && git -C "$ldir" config user.name t \
    && echo x > "$ldir/f" && git -C "$ldir" add -A && git -C "$ldir" commit -qm a \
    || { rm -rf "$ldir"; fail "w14: harness could not init the scratch repo (next-version needs a repo)"; }
  local S0; S0=$(git -C "$ldir" rev-parse HEAD)
  git -C "$ldir" tag templates/kubernetes/2025.1.1 "$S0" \
    || { rm -rf "$ldir"; fail "w14: harness could not seed the kubernetes ledger"; }
  git -C "$ldir" tag templates/gamma/2025.1.1 "$(git -C "$ldir" hash-object -w --stdin <<< 'not a commit')" \
    || { rm -rf "$ldir"; fail "w14: harness could not seed the unreadable gamma ledger"; }
  rc=0
  ( cd "$ldir" && env GITHUB_OUTPUT="$ldir/output2" CHANGED='["gamma","kubernetes","kubernetes-hardened"]' bash ledger.sh ) >"$ldir/b.out" 2>"$ldir/b.err" || rc=$?
  [ "$rc" -eq 0 ] || { rm -rf "$ldir"; fail "w14b: the mixed fire exited $rc — an unreadable ledger entry must cost only ITS entry (stderr names it; the cell dies LOUD at the mint), the detect job stays green for every other template"; }
  grep -qF "\"kubernetes\":\"$STAMP.1\"" "$ldir/output2" \
    || { rm -rf "$ldir"; fail "w14b: the seeded kubernetes ledger did not answer $STAMP.1 (got: $(tr '\n' '|' < "$ldir/output2")) — N resolves ONCE here over next-version (the bare-checkout cells cannot read tags)"; }
  grep -qF "\"kubernetes-hardened\":\"$STAMP.1\"" "$ldir/output2" \
    || { rm -rf "$ldir"; fail "w14b: the empty-lineage kubernetes-hardened did not seed $STAMP.1 (got: $(tr '\n' '|' < "$ldir/output2")) — an empty ledger seeds LOUD at STAMP.1 (the coder lane holds no registry belt, D74)"; }
  grep -q 'gamma' "$ldir/b.err" \
    || { rm -rf "$ldir"; fail "w14b: the unreadable gamma entry was not announced on stderr — the die-LOUD posture names the object (its cell then dies LOUD at the mint, minting nothing)"; }
  grep -qF '"gamma"' "$ldir/output2" \
    && { rm -rf "$ldir"; fail "w14b: gamma got an nmap entry despite its unreadable ledger — an unreadable object gets NO entry, never a guessed N"; }
  rm -rf "$ldir"
  ok "w14: the ledger step — id: ledger in the detect job with the nmap job output wired; executed: the sentinel fire answers nmap={} exit 0, a seeded ledger answers name→STAMP.1 via next-version (N resolved once, in the full-depth job), the empty lineage seeds STAMP.1 LOUD, and an unreadable ledger gets no entry (announced on stderr; the cell dies LOUD at the mint, the fan stays green) [C27; D66/D67/D69/D74]"
}
if want w14; then
  leg_w14 || fail "w14: see the w14 detail above"
fi

# --- w15: the mint step — order, shape, executed on a scratch remote (C27) --
# The order law this leg fences: changed-set resolve → push → MINT AFTER
# THE GREEN PUSH (D70/D76). Shape: last step of the push job, no if: (the
# sentinel early-exit is the body's), NMAP rides needs (no second clock
# read, no second walk), versions are minted ONLY through the helper.
# Executed on a scratch repo + bare origin: a green push mints and PUSHES
# templates/<name>/20<ver>; a missing nmap entry dies LOUD minting nothing;
# the sentinel input exits 0 minting nothing.
leg_w15() {
  [ -f "$WF" ] || fail "w15: $WF does not exist (designed-red: the mint step is not landed)"
  [ -f "$STATE" ] || fail "w15: $STATE does not exist (harness fault)"
  if ! python3 - "$WF" <<'PY'
import sys, yaml
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get("jobs") or {}
pj = jobs.get("push") or {}
steps = pj.get("steps") or []


def bad(msg):
    print(f'FAIL: w15: {msg}', file=sys.stderr)
    sys.exit(1)


mints = [i for i, st in enumerate(steps) if isinstance(st, dict) and 'forgejo-tag-state.sh mint' in str(st.get("run", ""))]
if len(mints) != 1:
    bad("%d mint steps in the push job, expected exactly one (designed-red: the mint step is not landed)" % len(mints))
mi = mints[0]
ms = steps[mi]
pushi = [i for i, st in enumerate(steps) if isinstance(st, dict) and 'coder-template-push.sh' in str(st.get("run", ""))]
if not pushi:
    bad("no push step to order against (harness fault)")
if mi <= pushi[0]:
    bad("the mint step sits at %d, at or before the push step (%d) — the order law is changed-set resolve → push → MINT AFTER THE GREEN PUSH (D70): minting before the push credits a sha that never shipped" % (mi, pushi[0]))
if mi != len(steps) - 1:
    bad("the mint step is not the LAST step of the push job — the red-propagating push must be the step whose failure kills the job, and the mint must be the thing that never runs after a red (Forgejo skips following steps on failure, D76)")
if 'if' in ms:
    bad("the mint step carries if: %r — the sentinel early-exit lives in the BODY (a step-level if: is a second skip law; D52 role-only posture)" % ms.get('if'))
env = ms.get("env") or {}
for k in ('GITHUB_TOKEN', 'GITHUB_SHA', 'TEMPLATE_NAMES'):
    if k not in env:
        bad("the mint env lacks %s — the helper's push needs the token, the sha names the credit, TEMPLATE_NAMES names the set" % k)
body = str(ms.get("run", ""))
if 'needs.detect-changes.outputs.nmap' not in body:
    bad("the mint step does not read needs.detect-changes.outputs.nmap — the version rides the detect job's ledger answer verbatim (a second clock read or a second walk forks the N law)")
if 'date +%' in body or 'next-version' in body:
    bad("the mint body re-derives N (date/next-version) — the ledger step owns N; the mint consumes the map and dies LOUD on a missing entry, never guesses")
if '"$ver"' not in body:
    bad('the mint body does not mint the map value verbatim — the ledger step resolved the full 20yy.M.N (D67 grammar) and the cell must consume it AS GIVEN (the containers lane arithmetic strips/re-adds the century because the registry tag is yy.MM.N; the coder lane has no registry-side name, so a re-prefixed mint here would mint 2020yy.M.N and die the grammar guard)')
if 'mint ' not in body or 'templates/' not in body:
    bad("the mint body does not call the helper's mint verb on the templates/ namespace — the tag-state helper is the ONE home of the tag law (D68)")
PY
  then
    fail "w15: the mint-step shape is violated (reason above)"
  fi
  # Executed: shape stages the mint body on a scratch repo + bare origin.
  # The vault env and MATRIX_TEMPLATE ride every scenario: the body reads
  # both (the r1 B1/B2 repairs), and on a pre-repair body they are simply
  # unused inputs — the assertions below are the same on either shape.
  local mdir VAULT_URL=http://coder.invalid VAULT_TOKEN=harness-vault-not-a-secret
  mdir=$(mktemp -d /tmp/opencode/coder-template-push-w15.XXXXXX) || fail "w15: harness could not stage"
  if ! python3 - "$WF" "$mdir/mint.sh" <<'PY'
import sys, yaml
wf, out = sys.argv[1:3]
jobs = (yaml.safe_load(open(wf)) or {}).get("jobs") or {}
steps = (jobs.get("push") or {}).get("steps") or []
body = next(str(st.get("run", "")) for st in steps
            if isinstance(st, dict) and 'forgejo-tag-state.sh mint' in str(st.get("run", "")))
# The harness injects the map and the cell's own template through the env (the
# workflow reads them as interpolated literals; the semantics — map verbatim
# from needs, name verbatim from the matrix — are the shape leg's pin above).
body = body.replace("'${{ needs.detect-changes.outputs.nmap }}'", '"$NMAP"')
body = body.replace("'${{ matrix.template }}'", '"$MATRIX_TEMPLATE"')
open(out, "w").write(body)
PY
  then
    rm -rf "$mdir"
    fail "w15: could not stage the mint body (harness fault)"
  fi
  mkdir -p "$mdir/repo/scripts"
  cp "$STATE" "$mdir/repo/scripts/forgejo-tag-state.sh" || { rm -rf "$mdir"; fail "w15: harness could not stage the helper"; }
  git init -q --bare "$mdir/origin.git"
  ( cd "$mdir/repo" && git init -q . && git config user.email t@e.invalid && git config user.name t \
      && echo x > f && git add -A && git commit -qm a && git remote add origin "$mdir/origin.git" ) \
    || { rm -rf "$mdir"; fail "w15: harness could not build the scratch repo + bare origin"; }
  local S; S=$(git -C "$mdir/repo" rev-parse HEAD)
  local rc
  # (a) the green push mints AND pushes the state tag at the event sha.
  rc=0
  ( cd "$mdir/repo" && env GITHUB_SHA="$S" TEMPLATE_NAMES='["kubernetes"]' NMAP='{"kubernetes":"2099.12.1"}' \
      MATRIX_TEMPLATE=kubernetes CODER_URL="$VAULT_URL" CODER_SESSION_TOKEN="$VAULT_TOKEN" \
      bash "$mdir/mint.sh" ) >"$mdir/a.out" 2>"$mdir/a.err" || rc=$?
  [ "$rc" -eq 0 ] || { rm -rf "$mdir"; fail "w15a: the green mint exited $rc — $(tr '\n' '|' < "$mdir/a.err")"; }
  [ "$(git -C "$mdir/repo" rev-parse --verify -q 'refs/tags/templates/kubernetes/2099.12.1^{commit}')" = "$S" ] \
    || { rm -rf "$mdir"; fail "w15a: templates/kubernetes/2099.12.1 does not peel at the event sha locally — the mint records that THIS sha shipped for this template (D74 state-only)"; }
  [ "$(git -C "$mdir" ls-remote origin refs/tags/templates/kubernetes/2099.12.1 | cut -f1)" = "$S" ] \
    || { rm -rf "$mdir"; fail "w15a: the minted state tag never reached origin — an unpushed ledger is invisible to the next fan (derive-latest reads origin's tags after checkout)"; }
  # (b) the sentinel fire exits 0 minting nothing (D52).
  rc=0
  ( cd "$mdir/repo" && env GITHUB_SHA="$S" TEMPLATE_NAMES='["none"]' NMAP='{}' MATRIX_TEMPLATE=kubernetes \
      CODER_URL="$VAULT_URL" CODER_SESSION_TOKEN="$VAULT_TOKEN" bash "$mdir/mint.sh" ) >"$mdir/b.out" 2>"$mdir/b.err" || rc=$?
  [ "$rc" -eq 0 ] || { rm -rf "$mdir"; fail "w15b: the sentinel mint exited $rc — nothing-to-mint IS a success"; }
  [ "$(git -C "$mdir/repo" tag --list 'templates/*' | wc -l)" -eq 1 ] \
    || { rm -rf "$mdir"; fail "w15b: the sentinel mint created a tag — the sentinel early-exit must mint nothing"; }
  # (c) a missing nmap entry dies LOUD, minting nothing (the D76 red-leg
  # posture: a die-LOUD leg leaves the ledger honest — the object stays
  # lagging and the next fan re-credits).
  rc=0
  ( cd "$mdir/repo" && env GITHUB_SHA="$S" TEMPLATE_NAMES='["beta"]' NMAP='{"kubernetes":"2099.12.1"}' \
      MATRIX_TEMPLATE=beta CODER_URL="$VAULT_URL" CODER_SESSION_TOKEN="$VAULT_TOKEN" \
      bash "$mdir/mint.sh" ) >"$mdir/c.out" 2>"$mdir/c.err" || rc=$?
  [ "$rc" -ne 0 ] || { rm -rf "$mdir"; fail "w15c: a template with no nmap entry exited 0 — the cell must die LOUD (guessing N=1 would fork a parallel ledger); the 2099.12.1 entry proves the map WAS readable (a die-LOUD leg mints NOTHING)"; }
  grep -q 'beta' "$mdir/c.err" || { rm -rf "$mdir"; fail "w15c: the loud die does not name the template (the owner must see WHICH ledger broke)"; }
  [ -z "$(git -C "$mdir/repo" tag --list 'templates/beta/*')" ] \
    || { rm -rf "$mdir"; fail "w15c: the loud die still minted a beta tag — the red-leg posture mints NOTHING"; }
  rm -rf "$mdir"
  ok "w15: the mint step — last step of the push job AFTER the exit-propagating push, no if: (the sentinel early-exit is the body's), NMAP rides the detect job's ledger answer (no second clock read), mints templates/<name>/20<ver> through the helper; executed on a scratch remote with the cell's vault and matrix.template in hand: the green push mints AND pushes the state tag at the event sha, the sentinel exits 0 minting nothing, a missing nmap entry dies LOUD naming the template and minting nothing [C27; D68/D70/D74/D76]"
}
if want w15; then
  leg_w15 || fail "w15: see the w15 detail above"
fi

# --- w16: the mint step never credits a warn-and-skip push (C27 r1 B1) -----
# scripts/coder-template-push.sh's unconfigured-vault path is a DESIGNED green
# (exit 0 plus the ::warning:: lines naming the missing key), so the step ORDER
# cannot protect the ledger — a warn-and-skip cell reaches the mint step green
# and would credit a sha that never shipped. The ruled fix shape (r1 B1): the
# mint BODY runs the same vault-presence test, announces the skip, exits green
# and mints nothing. The step keeps NO if: (the w11 exemption stays — a step
# level skip would be a second skip law beside the body's own), and the push
# script stays byte-untouched (D74): the freeze is pinned here by EXECUTING its
# warn-and-skip, not by a hash, so a fix that reddens the push script reddens
# this leg too.
#
# --- w17: one matrix cell mints ONLY its own template (C27 r1 B2) ----------
# The containers comparator mints containers/${{ matrix.container }}; a coder
# cell that mints the whole changed set credits a sibling whose own push went
# red (fail-fast: false keeps the siblings running), and that sibling's ledger
# then sits at a sha it never shipped — so it never re-covers, which is the
# D76/D69 re-cover law inverted.
#
# Shared staging for the two repair legs: the interpolations become harness env
# reads (the map verbatim from needs, the name verbatim from the matrix — the
# semantics each literal carries stay the static halves' job). On a body that
# reads neither, the substitution and the extra env are simply inert.
coder_stage_bodies() { # $1 dir — writes $1/ledger.sh + $1/mint.sh
  python3 - "$WF" "$1/ledger.sh" "$1/mint.sh" <<'PY'
import sys, yaml

wf, led_out, mint_out = sys.argv[1:4]
jobs = (yaml.safe_load(open(wf)) or {}).get("jobs") or {}
steps = [st for jd in jobs.values() for st in (jd.get("steps") or []) if isinstance(st, dict)]
led = [str(st.get("run", "")) for st in steps if st.get("id") == "ledger"]
mint = [str(st.get("run", "")) for st in ((jobs.get("push") or {}).get("steps") or [])
        if isinstance(st, dict) and 'forgejo-tag-state.sh mint' in str(st.get("run", ""))]
if len(led) != 1 or len(mint) != 1:
    print("FAIL: harness: %d ledger bodies and %d mint bodies in %s — the repair legs need the landed pair"
          % (len(led), len(mint), wf), file=sys.stderr)
    sys.exit(1)
body = mint[0].replace("'${{ needs.detect-changes.outputs.nmap }}'", '"$NMAP"')
body = body.replace("'${{ matrix.template }}'", '"$MATRIX_TEMPLATE"')
open(led_out, "w").write(led[0])
open(mint_out, "w").write(body)
PY
}

# The scratch lane every mint-executing leg runs in: two pushable templates,
# the three shipped scripts and a SCRATCH BARE ORIGIN attached before anything
# can mint (the helper pushes its tags to origin, so a sim whose origin is still
# the worktree would write into the worktree's object store).
coder_scratch_lane() { # $1 dir — builds $1/repo + $1/origin.git
  local d="$1"
  mkdir -p "$d/repo/charts/coder/coder-templates/alpha" \
           "$d/repo/charts/coder/coder-templates/beta" "$d/repo/scripts" || return 1
  echo 'terraform' > "$d/repo/charts/coder/coder-templates/alpha/main.tf"
  echo 'terraform' > "$d/repo/charts/coder/coder-templates/beta/main.tf"
  cp "$DETECT" "$d/repo/scripts/coder-template-detect.sh" || return 1
  cp "$STATE" "$d/repo/scripts/forgejo-tag-state.sh" || return 1
  cp "$PUSH" "$d/repo/scripts/coder-template-push.sh" || return 1
  git init -q --bare "$d/origin.git" || return 1
  ( cd "$d/repo" && git init -q . && git config user.email t@e.invalid && git config user.name t \
      && git add -A && git commit -qm a && git remote add origin "$d/origin.git" ) || return 1
}

# The fire both repair legs start from: an empty ledger answers the first-fire
# include, so the changed set and the map the cells consume cover both names.
coder_first_fire() { # $1 dir — sets the CHANGED and NMAP globals
  local d="$1" rc=0
  ( cd "$d/repo" && env EVENT_NAME=workflow_call EVENT_BEFORE= bash scripts/coder-template-detect.sh detect ) \
    >"$d/detect.out" 2>"$d/detect.err" || rc=$?
  [ "$rc" -eq 0 ] \
    || { printf 'FAIL: harness: the SHIPPED detector exited %d on the first-fire call (stderr: %s)\n' "$rc" "$(tr '\n' '|' < "$d/detect.err")" >&2; return 1; }
  CHANGED=$(cat "$d/detect.out")
  [ "$CHANGED" = '["alpha","beta"]' ] \
    || { printf 'FAIL: harness: the first-fire fan answered %s, expected both templates (an empty lineage never answers empty, and the sims need the two-name set)\n' "$CHANGED" >&2; return 1; }
  rc=0
  ( cd "$d/repo" && env GITHUB_OUTPUT="$d/out" CHANGED="$CHANGED" bash "$d/ledger.sh" ) >"$d/led.out" 2>"$d/led.err" || rc=$?
  [ "$rc" -eq 0 ] \
    || { printf 'FAIL: harness: the ledger step exited %d on the two-template fire (stderr: %s)\n' "$rc" "$(tr '\n' '|' < "$d/led.err")" >&2; return 1; }
  NMAP=$(sed -n 's/^nmap=//p' "$d/out")
  [ -n "$NMAP" ] || { printf 'FAIL: harness: the ledger step wrote no nmap= line (the cells would have no map to mint)\n' >&2; return 1; }
  return 0
}

leg_w16() {
  [ -f "$WF" ] || fail "w16: $WF does not exist (designed-red)"
  [ -f "$STATE" ] || fail "w16: $STATE does not exist (harness fault)"
  [ -f "$PUSH" ] || fail "w16: $PUSH does not exist — the warn-and-skip freeze is pinned by running it"
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get("jobs") or {}
steps = (jobs.get("push") or {}).get("steps") or []
mints = [st for st in steps if isinstance(st, dict) and 'forgejo-tag-state.sh mint' in str(st.get("run", ""))]


def bad(msg):
    print(f'FAIL: w16: {msg}', file=sys.stderr)
    sys.exit(1)


if len(mints) != 1:
    bad(f"{len(mints)} mint steps in the push job, expected exactly one (harness fault)")
ms = mints[0]
if "if" in ms:
    bad(f"the mint step carries if: {ms.get('if')!r} — the vault check belongs in the BODY: w11's exemption exists because a step-level if: is a second skip law beside the body's own, and an if-skipped mint stops reporting the credit-free exit in the leg log")
env = ms.get("env") or {}
for k in ("CODER_URL", "CODER_SESSION_TOKEN"):
    if k not in env:
        bad(f"the mint step env lacks {k} — the body cannot test a vault key it cannot see, so the push job's vault mapping has to be repeated here (env-only doctrine: a vault reference never reaches argv)")
body = str(ms.get("run", ""))
mint_at = body.index("forgejo-tag-state.sh mint")
lines = [(body[:m.start()].rfind("\n") + 1, m) for m in re.finditer(r'\$\{?(CODER_URL|CODER_SESSION_TOKEN)\b', body)]


def emptiness_test(m):
    """The reference sits on a line that tests the key for emptiness."""
    start = body.rfind("\n", 0, m.start()) + 1
    end = body.find("\n", m.start())
    line = body[start:len(body) if end < 0 else end]
    return bool(re.search(r'-z\s', line)
                or re.search(r'\$\{?CODER_(URL|SESSION_TOKEN)\S*\}?"?\s*(?:=|==)\s*(?:""|\'\')', line)
                or re.search(r"in\s+''", line))


guards = [m for (_s, m) in lines if emptiness_test(m)]
if not guards:
    bad('the mint body carries no emptiness test on the vault keys — the ruled shape is the push script\'s own condition, `[ -z "${CODER_URL:-}" ] || [ -z "${CODER_SESSION_TOKEN:-}" ]` (an unset var is what the runner maps an absent vault into; a ${VAR:?} trap would die red, and this exit is green)')
names = {m.group(1) for m in guards}
if names != {"CODER_URL", "CODER_SESSION_TOKEN"}:
    bad(f"the vault guard tests only {sorted(names)} — the push script skips when EITHER key is absent, so a one-key guard still credits the ledger when the other is missing")
if guards[0].start() > mint_at:
    bad("the vault guard sits after the helper mint call — a guard after the first mint credits the very run it refuses")
seg = body[guards[0].start():mint_at]
if "exit 0" not in seg:
    bad("the vault guard does not exit green before the mint call — the warn-and-skip cell is GREEN by design, so the mint's answer to it is a green skip, never a red job blocking main-sync's aggregate advance")
if not re.search(r"skip", seg, re.I):
    bad("the vault guard names no skip — the wording is free but the announce is what makes a credit-free lane legible in the job log (the 'skip' token is the pin, per the r1 ruling)")
PY
  then
    fail "w16: the mint step's vault guard is violated (reason above)"
  fi
  # Executed: the whole shipped sequence — detector, ledger step, push script,
  # mint body — with an EMPTY ledger and NO vault: the live posture the r1
  # review measured (zero templates tags, both vaults still pending per the
  # coder runbook's placement section).
  local wdir
  wdir=$(mktemp -d /tmp/opencode/coder-template-push-w16.XXXXXX) || fail "w16: harness could not stage"
  coder_stage_bodies "$wdir" || { rm -rf "$wdir"; fail "w16: could not stage the ledger/mint bodies (reason above)"; }
  coder_scratch_lane "$wdir" || { rm -rf "$wdir"; fail "w16: harness could not build the scratch repo + bare origin"; }
  local CHANGED='' NMAP='' rc=0 t S
  S=$(git -C "$wdir/repo" rev-parse HEAD)
  coder_first_fire "$wdir" || { rm -rf "$wdir"; fail "w16: the harness fire never reached the two-template mint (reason above)"; }
  : > "$wdir/mint.all"
  for t in alpha beta; do
    rc=0
    ( cd "$wdir/repo" && env -u CODER_URL -u CODER_SESSION_TOKEN EVENT_NAME=workflow_call SHA="$S" \
        bash scripts/coder-template-push.sh "$t" ) >"$wdir/push.$t" 2>&1 || rc=$?
    [ "$rc" -eq 0 ] \
      || { rm -rf "$wdir"; fail "w16: the SHIPPED push script exited $rc for $t with the vault absent — the warn-and-skip green is its designed outcome and the D74 byte-freeze depends on it (out: $(tr '\n' '|' < "$wdir/push.$t"))"; }
    grep -q '::warning::' "$wdir/push.$t" \
      || { rm -rf "$wdir"; fail "w16: the unconfigured push for $t carried no ::warning:: naming the missing key — the shape the mint guard exists for is gone (scripts/coder-template-push.sh is byte-frozen: a fix belongs in the mint body, not in reddening the push)"; }
    rc=0
    ( cd "$wdir/repo" && env -u CODER_URL -u CODER_SESSION_TOKEN GITHUB_SHA="$S" \
        TEMPLATE_NAMES="$CHANGED" NMAP="$NMAP" MATRIX_TEMPLATE="$t" bash "$wdir/mint.sh" ) \
      >"$wdir/mint.$t" 2>&1 || rc=$?
    [ "$rc" -eq 0 ] \
      || { rm -rf "$wdir"; fail "w16: the mint body exited $rc for $t on an unconfigured instance — the credit-free exit is a GREEN skip (a red here blocks the fan's aggregate advance for nothing)"; }
    cat "$wdir/mint.$t" >> "$wdir/mint.all"
  done
  grep -qi 'skip' "$wdir/mint.all" \
    || { rm -rf "$wdir"; fail "w16: the no-vault mint announced no skip on either channel — the credit-free exit has to be legible in the job log (case-insensitive 'skip' is the pin, the sentence is free)"; }
  local refs
  refs=$(git -C "$wdir/repo" tag --list 'templates/*' | tr '\n' ' ')
  [ -z "$refs" ] \
    || { rm -rf "$wdir"; fail "w16: the warn-and-skip fire credited the ledger with [$refs] — every push exited 0 WITHOUT pushing anything (the designed unconfigured-instance skip), so each minted templates/<name> tag tells the next fan that this sha shipped when nothing did, and the object stops re-covering while the coder side holds nothing of it (D76: a leg that shipped nothing mints NOTHING)"; }
  [ -z "$(git -C "$wdir/repo" ls-remote origin 'refs/tags/templates/*')" ] \
    || { rm -rf "$wdir"; fail "w16: the no-vault fire pushed templates/* state tags to origin — the next fan reads the ledger from origin, so a phantom credit there outlives the run"; }
  rm -rf "$wdir"
  ok "w16: the mint step never credits a warn-and-skip push — a vault-presence guard on BOTH keys sits in the mint body ahead of any mint call, exiting green and announcing the skip, the step still carrying no if:; executed on a scratch repo over a scratch bare origin: the shipped push warn-and-skips green with its ::warning:: (the D74 freeze, run not hashed) and the sequence leaves ZERO templates/<name> refs on the repo AND on origin [C27 r1 B1; D74/D76]"
}
if want w16; then
  leg_w16 || fail "w16: see the w16 detail above"
fi

leg_w17() {
  [ -f "$WF" ] || fail "w17: $WF does not exist (designed-red)"
  [ -f "$STATE" ] || fail "w17: $STATE does not exist (harness fault)"
  [ -f "$PUSH" ] || fail "w17: $PUSH does not exist — the 401 cell is simulated by running it"
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get("jobs") or {}
steps = (jobs.get("push") or {}).get("steps") or []
mints = [st for st in steps if isinstance(st, dict) and 'forgejo-tag-state.sh mint' in str(st.get("run", ""))]


def bad(msg):
    print(f'FAIL: w17: {msg}', file=sys.stderr)
    sys.exit(1)


if len(mints) != 1:
    bad(f"{len(mints)} mint steps in the push job, expected exactly one (harness fault)")
body = str(mints[0].get("run", ""))
if "matrix.template" not in body:
    bad("the mint body never reads matrix.template — a cell has ONE name and it is the matrix's; minting from the changed set instead credits every sibling in it")
if re.search(r'\bfor\s+\w+\s+in\b[^\n]*TEMPLATE_NAMES', body):
    bad("the mint body loops the changed set (for … in … TEMPLATE_NAMES) — the whole-set mint is the B2 blocker: the 401'd sibling is credited at a sha it never pushed and never re-covers (D76)")
if "tr -d" in body:
    bad("the mint body splits a name list (tr -d) — a split-and-loop is the whole-set mint under another spelling; the containers comparator mints one object per cell and splits nothing")
if "TEMPLATE_NAMES" not in body:
    bad("the mint body dropped its TEMPLATE_NAMES sentinel guard — the D52 nothing-to-build early exit stays now that the cell mints a single name (the leg materializes on every fire and reports)")
PY
  then
    fail "w17: the mint step's per-cell scope is violated (reason above)"
  fi
  # Executed: alpha's cell green, beta's cell red (the 401 class through a
  # coder shim — the CLI is not in this workspace and the script's exit is the
  # job's either way), so beta's mint step never runs.
  local wdir VAULT_URL=http://coder.invalid VAULT_TOKEN=harness-vault-not-a-secret
  wdir=$(mktemp -d /tmp/opencode/coder-template-push-w17.XXXXXX) || fail "w17: harness could not stage"
  coder_stage_bodies "$wdir" || { rm -rf "$wdir"; fail "w17: could not stage the ledger/mint bodies (reason above)"; }
  coder_scratch_lane "$wdir" || { rm -rf "$wdir"; fail "w17: harness could not build the scratch repo + bare origin"; }
  mkdir -p "$wdir/bin" || { rm -rf "$wdir"; fail "w17: harness could not stage the coder shim"; }
  cat > "$wdir/bin/coder" <<'SHIM'
#!/usr/bin/env bash
# `coder templates push <name> …` — argv 3 is the template name.
if [ "${3:-}" = beta ]; then printf 'Error: 401 unauthorized\n' >&2; exit 1; fi
exit 0
SHIM
  chmod +x "$wdir/bin/coder" || { rm -rf "$wdir"; fail "w17: harness could not make the coder shim executable"; }
  local CHANGED='' NMAP='' rc=0 S
  S=$(git -C "$wdir/repo" rev-parse HEAD)
  coder_first_fire "$wdir" || { rm -rf "$wdir"; fail "w17: the harness fire never reached the two-template mint (reason above)"; }
  rc=0
  ( cd "$wdir/repo" && env PATH="$wdir/bin:$PATH" EVENT_NAME=workflow_call SHA="$S" \
      CODER_URL="$VAULT_URL" CODER_SESSION_TOKEN="$VAULT_TOKEN" bash scripts/coder-template-push.sh alpha ) \
    >"$wdir/push.alpha" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] \
    || { rm -rf "$wdir"; fail "w17: harness fault — alpha's configured push went red under the shim (out: $(tr '\n' '|' < "$wdir/push.alpha")); the sim needs one green cell"; }
  rc=0
  ( cd "$wdir/repo" && env GITHUB_SHA="$S" TEMPLATE_NAMES="$CHANGED" NMAP="$NMAP" MATRIX_TEMPLATE=alpha \
      CODER_URL="$VAULT_URL" CODER_SESSION_TOKEN="$VAULT_TOKEN" bash "$wdir/mint.sh" ) \
    >"$wdir/mint.alpha" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] \
    || { rm -rf "$wdir"; fail "w17: alpha's mint cell exited $rc on a green push (out: $(tr '\n' '|' < "$wdir/mint.alpha"))"; }
  rc=0
  ( cd "$wdir/repo" && env PATH="$wdir/bin:$PATH" EVENT_NAME=workflow_call SHA="$S" \
      CODER_URL="$VAULT_URL" CODER_SESSION_TOKEN="$VAULT_TOKEN" bash scripts/coder-template-push.sh beta ) \
    >"$wdir/push.beta" 2>&1 || rc=$?
  [ "$rc" -ne 0 ] \
    || { rm -rf "$wdir"; fail "w17: harness fault — beta's push exited 0 under the 401 shim, so the cell that must go red stayed green and the leg would prove nothing"; }
  # A red step kills the job (Forgejo skips the following steps), so beta's
  # credit could only ever come from ANOTHER cell.
  local have
  have=$(git -C "$wdir/repo" tag --list 'templates/*' | tr '\n' ' ')
  case " $have " in
    *'templates/beta/'*)
      rm -rf "$wdir"
      fail "w17: alpha's cell minted beta's state tag too (ledger: [$have]) — beta's push went 401-red, so crediting beta tells the next fan its template shipped at this sha when the CLI refused it: the sibling stops re-covering and is silently lost (D76/D69 ruling 5 — the containers comparator mints one object per cell for exactly this reason)" ;;
  esac
  case " $have " in
    *'templates/alpha/'*) ;;
    *) rm -rf "$wdir"; fail "w17: alpha's green cell credited nothing (ledger: [$have]) — a green cell must record its own template" ;;
  esac
  [ -z "$(git -C "$wdir/repo" ls-remote origin 'refs/tags/templates/*' | sed -n '/templates\/beta\//p')" ] \
    || { rm -rf "$wdir"; fail "w17: a phantom templates/beta/* credit reached origin — origin is the ledger every later fan reads"; }
  local aver
  aver=$(git -C "$wdir/repo" tag --list 'templates/alpha/*' | head -1)
  [ "$(git -C "$wdir/repo" rev-parse --verify -q "refs/tags/$aver^{commit}")" = "$S" ] \
    || { rm -rf "$wdir"; fail "w17: $aver does not peel at the event sha — the state tag records that THIS sha shipped for this template (D74 state-only)"; }
  # The re-cover law the whole-set mint destroyed: an un-credited template
  # stays lagging and the next fire names it, alone.
  rc=0
  ( cd "$wdir/repo" && env EVENT_NAME=workflow_call EVENT_BEFORE= bash scripts/coder-template-detect.sh detect ) \
    >"$wdir/next.out" 2>"$wdir/next.err" || rc=$?
  [ "$rc" -eq 0 ] || { rm -rf "$wdir"; fail "w17: the next fan's detect exited $rc (stderr: $(tr '\n' '|' < "$wdir/next.err"))"; }
  [ "$(cat "$wdir/next.out")" = '["beta"]' ] \
    || { rm -rf "$wdir"; fail "w17: the next fan answered $(cat "$wdir/next.out"), expected [\"beta\"] — alpha sits at its new base and stays out, beta lagged and re-enters; any other answer means beta was credited without shipping (the re-cover law is what makes a red or lost fan recoverable, D69 ruling 5)"; }
  rm -rf "$wdir"
  ok "w17: one cell mints ONLY its own template — the mint body reads matrix.template and never splits or loops the changed set (the TEMPLATE_NAMES sentinel exit stays); executed with a green alpha cell and a 401-red beta cell over a scratch bare origin: the ledger ends with templates/alpha/<ver> peeling at the event sha and no templates/beta ref on either side, and the next fan answers [\"beta\"] (the re-cover law survives, D69 ruling 5/D76) [C27 r1 B2]"
}
if want w17; then
  leg_w17 || fail "w17: see the w17 detail above"
fi

printf 'PASS: coder template push workflow checks (%d ok)\n' "$checks"
