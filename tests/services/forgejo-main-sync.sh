#!/usr/bin/env bash
# Offline contract suite for .forgejo/workflows/main-sync.yaml: the static
# invariants that keep the main-sync design safe — the two-class guards on
# every job (the repo is hosted on two instances; only the prod one may
# push out, the stop that prevents a push ping-pong), plain non-force
# semantics, fail-fast runs, lab runner labels on inline jobs — and from
# cf-139 reopen2 (C06, rulings R5/R6) the ArgoCD fan-out. C07
# (cf-159 D18/D25/D31) re-aimed the model: the inline sync-fanout job and
# the C06 per-destination push jobs became CALL jobs. C12 (D43) then
# DELETED push-gh outright: the push class has ONE member — the
# push-mirrors call job onto .forgejo/workflows/push-mirrors.yaml — whose
# destinations now include the GitHub twin (MIRROR_PUSH_GITHUB_* key
# triple, BRANCH=main); push-argocd's needs drop the retired ordering gate
# to [build-containers, build-charts] ("Drop the gate entirely" — the
# builder-wait half of D59 stands). The if/needs bytes and the five uniform
# no-with/no-runs-on call shapes are pinned HERE (t3/t9/t14/t15/t17/t20/
# t21/t22/t23/t28); the moved steps/vault/invocation/posture/cross-artifact
# pins (old t9 steps, t11, t12, the t13 fanout legs) live in
# forgejo-push-argocd.sh, and the push composition — main-sync's only
# remaining push path, living now solely in scripts/mirror-push.sh — is
# pinned by forgejo-push-mirrors.sh.
# The runs-on ban on
# uses: jobs (D31, workflow EXPANSION — server >=15.0.0 renders callee jobs
# as real rows only when the wrapper omits the label) stands.
# t21 (new at the C12 fold, D44(7)) sweeps every `main-sync.yaml:<line>`
# cite in tracked non-plan files against the live file — the honest-
# deletion discipline generalized from t18 so a line-shifting edit can
# never leave a stale anchor red-free.
# C17 (dind prevention package) added t24 (the then-14-site dind debug toggle
# roster across the four fan workflows), t25 (the job-timeout grid over all
# 20 jobs + step-level 3 on exactly the ten output-free diag/leg-guard
# steps) and t26 (the five uses: call jobs carry no steps). C18 (owner ruling
# 2026-12-02: "create a separate workflow that accepts input") REMOVED those
# 14 in-lane toggles: t24 pinned the replacement dispatch-only
# set-dind-debug.yaml lane and swept the fleet for zero toggle strings, t27
# covered that file's timeout shape, t13 is back to one run block, and the t10
# curl ban is whole again (no socket-call exception). C17-A3 stands: the grid
# t25 pins is unchanged, as is the chart-side dind pin (outside this suite).
# C22 (2026-12-04, owner ruling on the RESEARCH.md R8 verdict) RETIRED the
# lane: POST /loglevel never existed on any Engine release (every dispatch
# could only ever print a 404), and the lever moved to the chart's
# runner.dind.debug daemon.json switch + the owner-run SIGHUP runbook
# (DECISIONS D65). t24 and t27 retired with the file — leg numbers stay
# burned, suite 28 -> 26 — and the string-level toggle sweep died with t24;
# its regrowth fence is now STRUCTURAL: forgejo-ci-surface t1 (workflow
# set-equality) rejects a re-added lane file, and t45's per-file run-block
# counts reject bolted-in toggle blocks.
# C19 (D60, evidence run #438) re-aimed the two gated caller gates: on Forgejo
# 15.0.10 a job-level run-wide failure read lets ANY unrelated red job freeze
# the release tail, so both gates are NEEDS-SCOPED — one success-or-skipped
# clause per entry of the job's own needs list. t3/t9/t15/t17/t20/t23 pin that
# shape DERIVED per caller (C19-D1: one gate law by shape, not by bytes, the
# two needs lists differing) and t28 fences the gate scope from a second,
# independent code path (AC2).
# C28 (2026-12-04, cf-159 D81, the marker retirement): the advance-marker job
# is DELETED — main-sync is FIVE jobs, ALL of them call jobs, with ZERO run
# blocks and ZERO git push verbs anywhere. The header keeps a dated retirement
# record naming refs/heads/ci/last-built EXACTLY ONCE and never naming the
# retired job (the push-gh AC1 discipline). t15/t16/t19 retire with the job —
# numbers stay burned, suite 26 -> 23; t3/t7/t8/t13/t20/t26/t28 re-aim to the
# pure-call zero-inline truth; t9/t17/t23 re-key the gated roster to the
# SINGLE gated caller push-argocd (its needs-scoped C19 arm byte-unchanged,
# !cancelled() now exactly once in the file); t6 tolerates the zero-run file;
# t5 re-counts the header to all-five-call-jobs and fences the retirement
# record's single ref mention.
# Owner ruling 2026-12-05 (the run-454 build-rot fix) arms a SECOND caller:
# push-coder-templates gains needs: build-containers plus the same needs-scoped
# arm, because the pushed coder templates reference the images that lane
# publishes — a template revision may never point at images the fan has not
# finished publishing. A RED containers lane holds the templates publish (the
# per-object templates ledger re-covers the lag on the next fan); a lane that
# legitimately did no work — a SKIPPED containers wrapper — releases it.
# t3/t20 re-key the class partition (two plain WORK jobs, two armed callers),
# t17 scores the coder consumer's own rows, t23 derives the callee roster from
# both consumers, t28 counts two cancel heads, and t29 is the new caller
# byte-pin (suite 23 -> 24). The push-argocd gate bytes are untouched: the
# coder lane stays OUT of the fleet gate, which still waits on the two release
# builders alone.
# Owner ruling 2026-12-06 (env-var ship, no new lane): the push trigger widens
# to [main, upstream] so an upstream push fires the fan and the delivered
# BRANCH-only mirror keys do the fast-forward — t2 re-pins the branch pair and
# t21 re-cites the coder fan-entry range the header growth shifted (the
# designed duty). The five-job, five-call shape and every gate byte are
# untouched.
# Owner ruling 2026-12-08 (schema law, the sidebar warning on this file): the five
# call jobs lose their timeout-minutes. The schema's `job` one-of resolves a
# `uses:` wrapper to `workflow-job`, whose property set declares no
# timeout-minutes — only `job-factory` does — so a wrapper wearing the key
# matches neither branch and the web editor rejects the file (and offers no
# Run-workflow button). t25's main-sync row re-pins to None, which now MEANS
# "must carry none"; the leg count is unchanged and the 16-job map is intact,
# because the grid still names all five rows. The fan's bound is the called
# workflows' own per-job caps.
# Owner ruling 2026-12-11 (the ArgoCD sync lane's dependencies, verbatim:
# "argocd for dev really doesn't need to wait until the containers build. So
# lets do this, if the build is a PR have it wait for the chart build stage
# (that'll take care of any locks that are needed) and if it's on the main
# branch have it wait for the release"): push-argocd's needs drops
# build-containers and pins to the chart release alone (bare build-charts —
# the lane's publisher lives inside the wrapper, so the need IS the release).
# This is the DATED OWNER OVERRIDE on the C19 frozen-bytes doctrine for the
# needs list: the needs-scoped ARM shape stands (t3/t20/t23/t28 derive from
# the own list and re-pass untouched); t9 re-pins the list and the derived
# one-clause arm; t17 re-derives the sync rows — containers FAILURE/
# CANCELLED now RUN the sync (decoupled by ruling: images ride :main +
# pullPolicy Always, the containers ledger re-covers its own lane), charts
# SKIPPED keeps running it (FINDING-1's tooth rides the surviving clause)
# and charts FAILURE/CANCELLED keep freezing it (the release red-half). The
# PR half of the ruling names no live lane: the fan carries no PR trigger
# and the roster gate is main-only, so no sync retarget happened there — a
# future PR sync lane's gate names the chart build stage. Suite 24 -> 24.
# Owner correction 2026-12-11 (same ruling, verbatim: "That's incorrect. #229
# should call push-argocd twice. It should fix the flags like you outlined and
# add a call"): the fleet sync is a TWO-CALL class — the EARLY push-argocd
# keeps the charts-only list above, and the LATE push-argocd-release joins as
# a THIRD armed caller needing BOTH release builders (the original D43 list
# byte-for-byte, the C19 two-clause arm, mirroring the coder caller's shape).
# The late fire is the converging second sweep (idempotent SHA-agnostic
# fan-out, 3 passes per fire). Fan census five -> SIX jobs (all six CALL);
# gated census two -> THREE (t3/t20/t23/t28 re-keyed, !cancelled() count 3);
# t14/t25/t26 rosters grow the sixth row; t17 gains the late consumer's own
# truth table; t30 is the new caller byte-pin. Suite 24 -> 25.
#
# Purely static — no network, no runner; bash reads the file, python3 parses
# it per leg. (The C21 t24 exec sub-leg retired WITH the lane at C22; the
# exec-vs-stub pattern itself lives on in DECISIONS D62/D65 for any future
# lane http call.)
# Convention of tests/services/infra-forgejo.sh.
#
# pyyaml binds the trigger-leg shape: YAML 1.1 resolves the bare `on:` key to
# boolean True, so the trigger block is doc.get(True) or doc.get('on');
# asserting on the string key 'on' alone would redden a correct file.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-main-sync.sh
# Env: MAIN_SYNC_WF=<path> points the suite at a workflow copy (mutation
#      tests, or reviewing the file before it lands at its tracked path).
#      The fan-out cross-artifact retargets (FANOUT_SCRIPT/FANOUT_ROSTER)
#      moved home with the legs — see forgejo-push-argocd.sh.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${MAIN_SYNC_WF:-.forgejo/workflows/main-sync.yaml}"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

# --- t1: shape --------------------------------------------------------------
[ -f "$WF" ] || fail "t1: $WF does not exist"
python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' "$WF" \
  || fail "t1: $WF does not parse as YAML"
ok "t1: $WF exists and parses as YAML"

# --- t2: trigger -------------------------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

doc = yaml.safe_load(open(sys.argv[1]))
trig = doc.get(True) or doc.get('on')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t2: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(trig, dict), 'no top-level on: mapping')
need(set(trig) == {'push', 'workflow_dispatch'},
     f'on: keys are {sorted(map(str, trig))}, expected exactly push + workflow_dispatch')
push = trig['push']
need(isinstance(push, dict), 'push: is not a mapping')
need(push.get('branches') == ['main', 'upstream'],
     f'push.branches is {push.get("branches")!r}, expected exactly [main, upstream] (owner ruling 2026-12-06: the upstream arm is the dev ship trigger — an upstream push fires the fan at the upstream tip and the BRANCH-only ship leg FFs main onto it; repos without an upstream branch, prod, never see the second arm)')
# D30 (OQ-C07-b NARROW, closing the D26-vs-D27 tension): the fan entry stays
# INPUT-FREE. The dispatch lane already runs the whole fan; each workflow's
# own dispatch is the build-time accept D26 enumerated. A select input here
# (or any input) is the VOID D22 forwarding design re-entering.
wd = trig.get('workflow_dispatch')
need(wd in (None, {}) or not (wd or {}).get('inputs'),
     f'workflow_dispatch declares inputs ({wd!r}) — main-sync takes no select input (D27 verbatim: its on: gains none; D30 ratified NARROW)')
need('select' not in yaml.dump(trig),
     'a select token entered the on: block — the D27 ban is absolute in this chunk (the t14 no-with pin is the forwarding-side half)')
PY
then
  fail "t2: see the t2 detail above"
fi
ok "t2: on: carries exactly push.branches == [main, upstream] plus an input-free workflow_dispatch — no select, no forwarding surface (D27/D30: main-sync is the input-free fan entry; the upstream arm is owner ruling 2026-12-06's env-var ship trigger)"

# --- t3: jobs + the guard classes (C28: five jobs, three guard forms) ---------------
# The class model after D43/C28 (work/push) and the owner ruling 2026-12-05
# (the gated class grows a second member): the two plain WORK jobs — the
# release builders — fire when the instance carries prod OR dev; the TWO gated
# callers carry the C19 needs-scoped arm — !cancelled(), then one
# success-or-skipped clause per entry of the job's OWN needs list, then the
# role guard byte-identical inside its own parens. The fleet sync is the
# TWO-CALL class of the owner ruling 2026-12-11 as corrected the same day:
# the EARLY push-argocd gates on the chart release alone, the LATE
# push-argocd-release gates on both release builders (the original D43
# list, restored as the late edge);
# push-coder-templates joins as the second armed caller by the owner ruling
# 2026-12-05, gated on build-containers alone — the coder templates reference
# the images that lane publishes, so a red containers lane must not have a
# template revision pointing into it. The
# needs list IS the gate because the run-wide failure verdict on this Forgejo
# reads every job: run #438 froze the release tail behind a red mirror leg with
# every need green (D60). C19-D1 re-truths D47's one law from byte-equality to
# shape-equality — under C28 exactly ONE job carried the arm; the 2026-12-05
# edge makes it two, and each arm is still derived from its own needs list. The
# PUSH class is the ONE member push-mirrors, UNGUARDED since the owner
# ruling 2026-12-04 superseded D14's prod-only class (every role fires;
# the unconfigured fleet is the callee script's own warn-green skip, so
# the fail-safe moved from guard to posture). C06's inline jobs, the
# sync-fanout caller name, push-gh (D43)
# and advance-marker (C28/D81) are all GONE names. The byte-exact shapes are
# pinned so a gated caller reverting to the plain guard (the cascade that froze
# the belt — FINDING-1) or to the run-wide read (D60), a clause naming a job
# the caller does not need, a resurrected push-gh or a resurrected marker
# writer reddens.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t3: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(jobs, dict), 'no jobs: mapping')
JOBS_WORK = {'build-containers'}
# Owner ruling 2026-12-14: the chart caller dropped its dev arm (dev
# publishes nothing; the empty dev ledger announced the whole fleet per
# mirror push), so build-charts joins a PROD-guard class of its own.
JOBS_PROD = {'build-charts'}
JOBS_GATED = {'push-argocd', 'push-argocd-release', 'push-coder-templates'}
JOBS_PUSH = {'push-mirrors'}
JOBS = JOBS_WORK | JOBS_PROD | JOBS_GATED | JOBS_PUSH
need(set(jobs) == JOBS,
     f'jobs keys are {sorted(jobs)}, expected exactly {sorted(JOBS)} (C28 AC1 + the owner correction 2026-12-11: the six-job shape — D43 deleted push-gh wholesale, C28/D81 deleted the marker writer, and the correction added the LATE sync caller push-argocd-release; a seventh job, a missing one, or a resurrected push-gh/advance-marker means an unpinned orchestration surface)')
for gone in ('sync-fanout', 'push-dev-upstream', 'push-proxy-backup', 'push-gh', 'advance-marker'):
    need(gone not in jobs,
         f'the retired {gone} job survives — C07 moved the first three, D43 deleted push-gh and C28/D81 deleted advance-marker (the marker ref is dead state; its writer must never re-enter as a job)')
# AC1: the name dies FILE-WIDE, prose included — the honest re-truth tells
# the story around D43/C28 without resurrecting a job name.
need('push-gh' not in raw,
     'the string push-gh survives anywhere in the file (prose included) — D43 deleted the job; a narrating comment may cite the RULING, never the job name (AC1/AC2)')
need('advance-marker' not in raw,
     'the string advance-marker survives anywhere in the file (prose included) — C28/D81 deleted the writer; the header retirement record cites the ruling and the REF, never the job name (the push-gh AC1 discipline)')
need('hook-relay' not in raw,
     'the retired hook-relay name survives in the file — no relay-era identifier may linger')
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
GUARD_PROD = "contains(vars.ROLE, 'prod')"


def needs_of(name):
    value = (jobs.get(name) or {}).get('needs')
    return [value] if isinstance(value, str) else (value or [])


# C19-D2/D4: the ONLY legal gated shape — the cancel-freeze head, one
# accepted-result clause per own-need in needs order (positives, so an unknown
# result fails the clause), the role guard as the parenthesized tail.
def needs_scoped_arm(needs):
    clauses = [f"(needs.{n}.result == 'success' || needs.{n}.result == 'skipped')" for n in needs]
    return '(!cancelled() && ' + ' && '.join(clauses) + f') && ({GUARD_WORK})'


for name in sorted(JOBS):
    got = (jobs[name] or {}).get('if')
    if name in JOBS_GATED:
        want = needs_scoped_arm(needs_of(name))
    elif name in JOBS_WORK:
        want = GUARD_WORK
    elif name in JOBS_PROD:
        want = GUARD_PROD
    else:
        want = None  # the push class carries NO guard (owner ruling 2026-12-04)
    need(got == want,
         f"{name}.if is {got!r}, expected {want!r} (byte-exact class shape — every gated caller carries the C19 needs-scoped arm DERIVED from this job's own needs list, so a clause for a job the caller does not need, a dropped clause, a result value outside the accepted pair, or a reverted run-wide read all redden here (D60/#438; the needs lists themselves are byte-pinned by t9 for push-argocd and t29 for push-coder-templates, and the derived bytes re-pinned by t20/t23). The tail IS GUARD_WORK byte-identical (D46/D47: the plain guard's cascade froze the belt on legitimate no-work skips — FINDING-1); a work job regaining the bare guard, an equality form, or ANY guard re-entering the push job reddens this leg too — owner ruling 2026-12-04 retired the push class's guard: the fan fires on every role and the unconfigured fleet warn-greens inside the callee script)")
# Three armed callers since the owner correction 2026-12-11 (the EARLY and
# LATE sync callers plus push-coder-templates behind build-containers); a
# FOURTH job gaining the needs-scoped arm is a
# resurrected aggregate writer wearing a gate (the class C28 deleted, whose
# names the sweeps above already ban file-wide).
gated_carrying = [n for n in sorted(JOBS)
                  if str((jobs.get(n) or {}).get('if') or '').startswith('(!cancelled() && ')]
need(gated_carrying == sorted(JOBS_GATED),
     f'the jobs carrying the !cancelled() arm are {gated_carrying}, expected exactly {sorted(JOBS_GATED)} — the EARLY push-argocd (the chart release, owner ruling 2026-12-11), the LATE push-argocd-release (both release builders, the owner correction of the same day) and push-coder-templates (build-containers alone, owner ruling 2026-12-05: the pushed templates reference the images that lane publishes); an armed job beyond those three (under any name) is the deleted writer class re-entering (t28 counts the cancel heads too)')
# The dev-stage breaker: the equality form must not re-enter — contains() is
# the only guard idiom in the file (list values like dev,prod work through
# it; the exact bytes are pinned).
need("vars.ROLE == 'dev'" not in raw, 'a job guards on vars.ROLE == dev in the equality form (the dev-stage breaker; the contains() idiom is the only shape)')
# The polarity law: unset ROLE renders empty and fires nothing — the
# fail-safe is the contains shape itself, so no null-widening may enter.
need('vars.ROLE == null' not in raw, 'a vars.ROLE == null widening entered the file (the polarity law — unset ROLE must fire nothing)')
# URL-based instance detection is retired.
need('forgejo.server_url' not in raw, 'forgejo.server_url is referenced (URL detection is retired)')
PY
then
  fail "t3: see the t3 detail above"
fi
ok "t3: exactly six jobs — the ONE plain WORK job (build-containers) byte-guarded contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev'), the PROD-guarded build-charts caller (owner ruling 2026-12-14: dev publishes nothing), the THREE gated callers byte-guarded the C19 needs-scoped arm DERIVED from their own needs lists (a success-or-skipped clause per need in needs order, headed by !cancelled(), tailed by GUARD_WORK byte-identical — the needs list IS the gate because the run-wide failure verdict on this Forgejo reads every job, D60/run #438; C28/D81 left push-argocd sole, the owner ruling 2026-12-05 arms push-coder-templates on build-containers because the coder templates reference the images that lane publishes, and the owner correction 2026-12-11 splits the fleet sync into the EARLY push-argocd (chart release) and the LATE push-argocd-release (both builders, the converging second sweep)), the ONE push job push-mirrors carries NO if: guard (owner ruling 2026-12-04 supersedes D14's prod-only class — role-agnostic fire, the unconfigured fleet warn-greens inside the callee script); the sync-fanout/push-dev-upstream/push-proxy-backup/push-gh/advance-marker names are GONE file-wide; no hook-relay residue, no equality-form guard, no ROLE == null widening, no server_url"

# --- t4: no force --------------------------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys

raw = open(sys.argv[1]).read()
for pat in ('--force', '+refs', 'git push -f'):
    n = raw.count(pat)
    if n:
        print(f'FAIL: t4: {pat!r} occurs {n} time(s), expected zero', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t4: see the t4 detail above"
fi
ok "t4: no force-push spelling (--force, +refs, push -f) anywhere in $WF"

# --- t5: destinations + credentials (C12 re-aim: main-sync wires NO push creds) --
# The credential matrix is now EMPTY for pushes. C07 moved the four
# DEV/PROXY_BACKUP placements to push-mirrors.yaml; C08/D34 retired them
# there; C10/D39 moved destinations fully to instance config; C11/D41
# re-keyed the config to the fleet-blind MIRROR_PUSH_<NAME>_* triples —
# and C12/D43 deleted the LAST push wiring this file had: the GitHub pair
# under push-gh. The twin rides the mirror fan as the GITHUB key triple,
# so vars.PUSH_URL_GH / secrets.PUSH_TOKEN_GH join the dead-in-THIS-file
# matrix (bare and qualified forms, prose included). D44(6) held the KEYS
# alive repo-wide while build-charts and build-containers consumed them;
# that era ended at the owner ruling of 2026-12-10 — the two fleet lanes
# read PUSH_CHART_<NAME>_* / PUSH_CONTAINER_<NAME>_* secrets now and the
# standing pair is retired repo-wide (deleted instance-side). This ban
# stays main-sync-file-scoped either way (the notes' §7 keeps the dated
# DO-NOT-DELETE record, pinned in forgejo-push-mirrors.sh p7). The
# ArgoCD vault stays the per-cluster key PAIRS pointer (cf-139 R7); the
# mirror FAMILY pointer + notes path stand.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t5: {msg}', file=sys.stderr)
        sys.exit(1)


def count(key):
    # Boundary-anchored: a renamed key that merely extends the original
    # (PUSH_TOKEN_GH -> PUSH_TOKEN_GHX) must not count as an occurrence.
    return len(re.findall(re.escape(key) + r'(?![0-9A-Za-z_])', raw))


# C12 (D43): the GitHub pair pin INVERTS — the twin push became a mirror
# destination, so no GH placement reference may remain in this file. The
# keys are retired repo-wide as of the owner ruling 2026-12-10 (the chart
# and container fleet lanes read PUSH_CHART_*/PUSH_CONTAINER_* secrets now,
# the standing pair is deleted instance-side); this ban is file-scoped to
# main-sync either way.
for key in ('vars.PUSH_URL_GH', 'secrets.PUSH_TOKEN_GH', 'PUSH_URL_GH', 'PUSH_TOKEN_GH'):
    n = count(key)
    need(n == 0, f'the GitHub placement {key} occurs {n} time(s) in main-sync.yaml — D43 deleted the push-gh job that wired it; the GitHub twin now rides the mirror fan\'s MIRROR_PUSH_GITHUB_* triple (the keys were fully retired by the owner ruling of 2026-12-10 — the fleet lanes read the PUSH_CHART_*/PUSH_CONTAINER_* families — but THIS file names nothing push-shaped)')

# C07 moved five keys OUT: their qualified (wired) forms must be zero here.
# A re-appearing wiring would re-inline what the extraction deleted.
for key in ('vars.PUSH_URL_DEV', 'secrets.PUSH_TOKEN_DEV',
            'vars.PUSH_URL_PROXY_BACKUP', 'secrets.PUSH_TOKEN_PROXY_BACKUP',
            'secrets.ARGOCD_SYNC_TOKENS'):
    n = count(key)
    need(n == 0, f'{key} occurs {n} time(s) — the placement moved to its consuming workflow (push-mirrors.yaml / push-argocd.yaml, D18/D25); main-sync wires no push credentials at all since D43')

# C08 (D34) extends the sweep to the BARE forms — the header's credentials
# paragraph must not even PROSE the retired per-name placements. C11 (D41/
# D42(9)) adds the FRESH dead vocabulary: C10's joined-records names were
# alive one chunk ago, so the bare sweep must catch the regression where a
# header sentence survived the rewrite. Boundary-anchored like every name pin.
for key in ('PUSH_URL_DEV', 'PUSH_TOKEN_DEV', 'PUSH_URL_PROXY_BACKUP', 'PUSH_TOKEN_PROXY_BACKUP',
            'MIRROR_PUSH_TARGETS', 'MIRROR_PUSH_TOKENS'):
    n = count(key)
    need(n == 0, f'the retired placement name {key} occurs {n} time(s) anywhere in the file, prose included — per-name placements died with D34 and the joined-records blobs died with D41 (dead vocabulary is a grep law, D42(9))')
# C11 fleet-blind law, caller side: NO per-key MIRROR_PUSH_* reference of any
# kind (the callee's filter reads the dumps; main-sync wires no push
# credentials at all since D43).
pk = re.findall(r'(?:vars|secrets)\.MIRROR_PUSH_[A-Za-z0-9_]+', raw)
need(not pk, f'per-key mirror references {sorted(set(pk))} appear — D41: the key TRIPLES are discovered by the filter step in push-mirrors.yaml; no individual MIRROR_PUSH_* key may be wired or referenced here')
# AC8 stale-narration ban, FILE-WIDE (the call-job comment lives below the
# on: block): D39 kills the checked-in-roster story wherever it is told, and
# D43 kills the two-push-jobs / GitHub-pair-wired / file-mirrors-main story.
for stale in ('checked-in roster', 'destination table', 'as does the refspec law',
              'the two push jobs', 'wires only the GitHub pair', 'mirrors refs/heads/main alone',
              'pushed by direct jobs'):
    need(stale not in raw, f'the file still narrates a dead surface ({stale!r}) — D43 deleted push-gh; AC2 requires every retired sentence re-truthed, none silently deleted or left stale')

need(count('vars.ARGOCD_SYNC_TOKENS') == 0, 'vars.ARGOCD_SYNC_TOKENS appears — the tokens are a SECRET only and a vars twin would fake presence / shadow the org key (single-instance discipline)')
for key in ('vars.ARGOCD_HOOK_URL', 'secrets.ARGOCD_HOOK_SECRET'):
    need(count(key) == 0, f'{key} still appears — the relay-era vault pair stays disposed (C07 removes the keys instance-side; the file may not even mention them)')

# No repo destination URL literal; the bare https:// scheme is the only
# allowed fragment of a URL in the file. (The roster JSON deliberately lives
# OUTSIDE this sweep: its hosts are non-secret route truth, reviewed in PRs.)
for host in ('github.com/', 'git.scifi.farm/'):
    need(host not in raw, f'repo URL literal {host} is in the file (destinations are instance-side vars)')
need('forgejo.server_url' not in raw, 'forgejo.server_url is in the file')
# No reserved-prefix key: a secret or var starting with GITHUB_ / FORGEJO_.
reserved = re.findall(r'(?:secrets|vars)\.((?:GITHUB|FORGEJO)[A-Za-z0-9_]*)', raw)
need(not reserved, f'reserved-prefix key reference(s): {", ".join(reserved)}')
# The automatic per-run token is same-repo-only, so it can never credential
# one of these external pushes; checked file-wide so it cannot hide in a
# with: block or a comment.
for tok in ('FORGEJO_TOKEN', 'GITHUB_TOKEN'):
    need(tok not in raw, f'the automatic token {tok} is referenced in the file')

header = []
for ln in raw.splitlines():
    if ln.strip().startswith('on:'):
        break
    if ln.lstrip().startswith('#'):
        header.append(ln)
hb = "\n".join(header)
# The re-truthed pointers (C07 header task): the credentials paragraph points
# the PUSH_* placements AND the single vault input at their consuming
# workflows; the ping-pong sentence names push-gh + the called push-mirrors
# fan-out; the fan-out paragraph names the push-argocd call job.
# The ArgoCD pointer, re-aimed at the R8 shape: the header names the key
# FAMILY in the <CAT> placeholder form (a real category name is fleet-blind
# banned), on BOTH sides, and points the wiring at push-argocd.yaml. The
# dead reopen2 blob key may not appear even as a pointer — the vault is
# pairs now, and the name is dead in code, comments and guards alike.
need(re.search(r'ARGOCD_SYNC_<[A-Za-z]+>_URL', hb), 'the header lost the URL side of the key-family pointer — the instance-keys paragraph must name ARGOCD_SYNC_<CATEGORY>_URL (placeholder form, R7) and where it is wired')
need(re.search(r'ARGOCD_SYNC_<[A-Za-z]+>_TOKEN', hb), 'the header lost the TOKEN side of the key-family pointer — the pair grammar (URL var + TOKEN secret) is the placement story (R7)')
need(count('ARGOCD_SYNC_TOKENS') == 0, 'the dead reopen2 blob key name appears (prose included) — the single-blob input is dead since R7; the header pointer names the key PAIRS instead')
need(re.search(r'MIRROR_PUSH_<[A-Za-z]+>_TARGET', hb) and re.search(r'MIRROR_PUSH_<[A-Za-z]+>_TOKEN', hb) and re.search(r'MIRROR_PUSH_<[A-Za-z]+>_BRANCH', hb),
     'the header lost the mirror key-FAMILY pointer in placeholder form — D41: the per-destination triples MIRROR_PUSH_<NAME>_TARGET/_TOKEN/_BRANCH (BRANCH optional, default upstream) discovered by push-mirrors.yaml\'s filter step; the argocd <CAT> pair pointer above is the shape precedent, and the dead joined-blob spellings fail the zero-occurrence sweeps (D42(9))')
need('2026-11-30-mirror-push-config' in hb, 'the header lost the notes-runbook pointer (D41(7): the key-set worked example and mint inventory live at .agents/notes/2026-11-30-mirror-push-config.md — the file wires NOTHING and points there)')
# C28 (D81) header truths: the job-count sentence re-counts to ALL SIX CALL
# jobs (the owner correction 2026-12-11 added the LATE sync caller to the
# original all-five), the push-class sentence names ONE pusher carrying the
# github twin, and
# the marker retirement is a DATED record naming the ref EXACTLY ONCE — the
# file's only ci/last-built occurrence (the dead-vocabulary census in
# forgejo-build-charts.sh t38 pins the fleet side of this law).
need(not re.search(r'(?i)five of the six|five of the seven', hb),
     'the header still counts jobs past C28 — "five of the six CALL jobs" re-truths to ALL FIVE jobs being call jobs (C28/D81 deleted the sixth)')
need(re.search(r'(?i)all six .{0,40}call jobs', hb),
     'the header never counts ALL SIX jobs as CALL jobs — the truth since the owner correction 2026-12-11 (the LATE sync caller joined the five): the file is pure call orchestration (C28 AC1)')
need(count('ci/last-built') == 1,
     f'the retired ref ci/last-built occurs {count("ci/last-built")} time(s) in the file — C28/D81 allows EXACTLY ONE occurrence: the dated header retirement record names it once and the file is done with it (0 would erase the retirement story, 2 would resurrect the ref as live vocabulary)')
need(re.search(r'(?i)retir\w+', hb) and re.search(r'2026-\d{2}-\d{2}', hb),
     'the header carries no DATED retirement record — C28 requires the retirement narrated with its ruling (D81) and its date, the honest-deletion law')
need(re.search(r'(?i)github twin', hb), 'the header does not name the github twin destination — D43: the GitHub push rides the mirror fan as MIRROR_PUSH_GITHUB_*; the credentials paragraph must say so (AC2)')
need('push-mirrors' in hb, 'the header never names push-mirrors — the credentials paragraph must point the PUSH_* placements at their consuming workflow (Task 1 re-truth)')
need('push-argocd' in hb, 'the header never names push-argocd — the sync-fanout paragraph re-truths to the call job + the called workflow (Task 2; the D59 ruling text survives the move)')
for claim in (r'(?i)repo[- /]?(level|scoped)[^\n]{0,40}(actions )?secret',
              r'(?i)this repo[^.\n]{0,60}(defines|carries|holds)[^.\n]{0,30}ARGOCD_SYNC_TOKENS'):
    need(not re.search(claim, hb), f'the header comment makes a repo-scope claim about the tokens secret ({claim!r}) — the key lives at org scope; a repo key would shadow it')
PY
then
  fail "t5: see the t5 detail above"
fi
ok "t5: main-sync wires NO push credentials — the GitHub pair pin INVERTED (vars./secrets. and bare PUSH_URL_GH/PUSH_TOKEN_GH zero in THIS file, keys now retired repo-wide by the owner ruling 2026-12-10); ZERO occurrences (qualified AND bare, prose included) of the retired placements, the C10 dead joined-blob spellings, the push-gh name, the dead ARGOCD_SYNC_TOKENS blob, and any per-key vars./secrets.MIRROR_PUSH_* reference; the stale two-push-jobs/GitHub-pair-wired/mirrors-main sentences are re-truthed, the header counts all six jobs as CALL jobs and carries the DATED retirement record (the file's only ci/last-built mention, C28/D81), names the github twin, keeps the MIRROR_PUSH_<NAME>_* family pointer + notes path and the <CAT> pair-family pointer (R7); no vars twin, no ARGOCD_HOOK_* residue; no URL literal, no reserved-prefix key, no automatic-token push"

# --- t6: failure semantics (every run block, vacuously true on the pure-call file) ---
# C28/D81: the file may carry ZERO run blocks (the design now) — the law is
# the SHAPE of any block that exists: a future step-bearing job must open with
# the errexit head. The zero-run census itself is fenced by t13.
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
runs = [(jn, s['run']) for jn, job in jobs.items()
        for s in (job or {}).get('steps', [])
        if isinstance(s, dict) and 'run' in s]

for jn, r in runs:
    if not (isinstance(r, str) and r.lstrip().startswith('set -euo pipefail')):
        print(f'FAIL: t6: {jn} run block does not begin with set -euo pipefail', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t6: see the t6 detail above"
fi
ok "t6: every run block in every job begins with set -euo pipefail"

# --- t7: runner labels (C28 recount: ZERO inline jobs) -----------------------------
# C28/D81 deletes advance-marker, the last steps-bearing job: the inline
# carrier set is EMPTY — main-sync is pure call orchestration (C28 AC1). The
# pin names the set so a resurrected inline job of ANY name reddens here, not
# silently green.
if ! python3 - "$WF" <<'PY'
import sys, yaml

LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}

inline = {name for name, job in jobs.items() if job and 'uses' not in job}
if inline != set():
    print(f'FAIL: t7: inline (steps-bearing) jobs are {sorted(inline)}, expected NONE — C28/D81 deleted the last one (advance-marker); every job is a call wrapper and any new inline job must be pinned where its law lives, not slip past the label sweep', file=sys.stderr)
    sys.exit(1)

for name, job in jobs.items():
    job = job or {}
    if 'uses' in job:
        # Called wrappers carry NO runs-on under D31 (t14 owns the ban) —
        # their label law travels into the called workflow's own jobs.
        continue
    label = job.get('runs-on')
    if label not in LABELS:
        print(f'FAIL: t7: {name}.runs-on is {label!r}, not one of {sorted(LABELS)}', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t7: see the t7 detail above"
fi
ok "t7: ZERO inline jobs post-C28 (the marker writer was the last one — main-sync is pure call orchestration, C28 AC1); the six called wrappers are exempt from the label law because D31 bans their runs-on — it lives in the callee files (t14 cross-checks the shapes)"

# --- t8: zero push surface in main-sync (C28: the marker-write exemption DIES) -----
# The per-destination backup jobs moved out at D18/D20 (their hygiene lives
# in forgejo-push-mirrors.sh p4/p8 + forgejo-push-argocd.sh a4..a7); D43
# deleted the LAST push job here and C28/D81 deleted the last push VERB (the
# marker write), so the exemptions all retire: NO git push ANYWHERE in the
# file, NO x-access-token composition, NO HEAD:refs/heads/main, no job
# references refs/heads/main. (The composition's sole home is
# scripts/mirror-push.sh; its own refs/heads/main LITERAL ban is the
# sibling leg in forgejo-push-mirrors.sh p4, unchanged.)
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
if 'backup-proxy' in raw:
    print('FAIL: t8: backup-proxy appears in the workflow (retired from the active design)', file=sys.stderr)
    sys.exit(1)
if re.search(r'git\s+merge(?!-base)', raw):
    # merge-base --is-ancestor was the C14/C15 marker-tolerance CLASSIFY —
    # dead with the writer (C28/D81); merge as a WRITE verb stays banned
    # (plain-push monotonicity) either way.
    print('FAIL: t8: git merge (non-base) appears in the workflow (pushes must be plain)', file=sys.stderr)
    sys.exit(1)
if 'HEAD:refs/heads/upstream' in raw:
    print('FAIL: t8: an upstream-branch push lives in main-sync — the mirror composition moved into scripts/mirror-push.sh (D20 survives D43: re-planting an inline push splits the destination-config authority in two)', file=sys.stderr)
    sys.exit(1)
if 'main:main' in raw:
    print('FAIL: t8: main:main appears in the workflow — the old prod-to-dev mirror shape D14 replaced (D43 moved the GitHub twin to the fan; a direct :main refspec may not survive or re-enter here)', file=sys.stderr)
    sys.exit(1)
if 'x-access-token' in raw:
    print('FAIL: t8: an x-access-token composition survives in main-sync — D43 deleted the job that built it; the credential-URL form lives ONLY in scripts/mirror-push.sh now', file=sys.stderr)
    sys.exit(1)
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
for name, j in jobs.items():
    dump = yaml.dump(j or {})
    if 'HEAD:refs/heads/main' in dump:
        print(f'FAIL: t8: HEAD:refs/heads/main is pushed under {name} — D43 deleted the ONLY job that held that refspec; main may now arrive ONLY as the mirror fan\'s GITHUB BRANCH config value, never as a main-sync literal', file=sys.stderr)
        sys.exit(1)
    if 'git push' in dump:
        print(f'FAIL: t8: {name} carries a git push — C28/D81 deleted the file\'s last push verb (the marker write); main-sync pushes NOTHING, the push class left this file entirely (D43) and no writer re-enters', file=sys.stderr)
        sys.exit(1)
    if 'refs/heads/main' in dump:
        print(f'FAIL: t8: {name} references refs/heads/main — after C28/D81 the file has no main-ref surface at all (the marker fetch died with the writer); main reaches the fan only as the trigger payload and the mirror fan\'s config', file=sys.stderr)
        sys.exit(1)
# Not-a-gate, now naming the fan-out job: mirrors hold nothing (D15 property
# moved with the jobs, D20(4)).
for jn, j in jobs.items():
    if 'push-mirrors' in ((j or {}).get('needs') or []):
        print(f'FAIL: t8: {jn}.needs references push-mirrors — the mirror fan-out is not a gate (D15/D20: a red mirror leg stays isolated from the aggregate; D43 dropped the ordering gate WITHOUT making the fan one)', file=sys.stderr)
        sys.exit(1)
mir = jobs.get('push-mirrors') or {}
if mir.get('needs'):
    print(f'FAIL: t8: push-mirrors carries needs ({mir.get("needs")!r}) — the mirror fan-out is unconditional at prod stage (D20(4): the D15 no-needs property travels with it)', file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t8: see the t8 detail above"
fi
ok "t8: main-sync pushes NOTHING — zero git push verbs file-wide (the marker-write exemption died with the writer at C28/D81), zero x-access-token compositions, zero HEAD:refs/heads/main and zero refs/heads/main references outside the trigger; the push-gh exemption and the cmp-fenced marker region are both dead history (D43/C28); main:main and upstream-push bans stand; push-mirrors is not a gate and carries no needs; merge-as-write stays dead — the composition and its own :main literal ban live in forgejo-push-mirrors.sh"

# --- t9: the EARLY sync caller push-argocd, byte-pinned (C19 needs-scoped arm) -----
# The steps this leg used to pin moved whole into push-argocd.yaml (the
# a4..a7 legs there are their new home). What lives here is the CALLER
# contract: needs BYTE-EQUAL the owner ruling 2026-12-11 gate list
# (bare build-charts — the chart release alone; containers dropped by that
# dated override, mirrors and coder out, the dropped gates must not be
# re-grown) and if BYTE-EQUAL the C19 needs-scoped arm derived from that list.
# The lane's publisher lives INSIDE the called chart workflow (publish needs
# [build, changes]), so this one need IS "wait for the release" as the ruling
# words it. Why needs-scoped (D60, run #438): the run-wide failure read the
# previous arm asked is answered with the whole run on this Forgejo, so one
# unrelated red job — the mirror fan on an expired PAT — left this job Blocked
# with the builds green. The success-or-skipped clause per need keeps C14b's
# semantics in EFFECT (the legitimate SKIP releases the sync, FINDING-1;
# FAILURE/CANCELLED still freeze it, the release red-half of D59), and the
# isolation D15/D44(4) always claimed becomes true by construction. The
# narration must still name the evidence (FINDING-1/#426/P-1/D47) and shed
# the dead phrases.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

GUARD = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t9: {msg}', file=sys.stderr)
        sys.exit(1)


job = jobs.get('push-argocd')
need(isinstance(job, dict), 'no push-argocd job (D25: the owner named the extraction; the inline sync-fanout became this call job)')
uses = str(job.get('uses') or '')
need(re.fullmatch(r'\./(?:\./)?\.forgejo/workflows/push-argocd\.yaml', uses),
     f'uses is {uses!r}, expected the same-repo path onto .forgejo/workflows/push-argocd.yaml (the class is pinned strictly, the ./-spelling is dev\'s — t14 discipline)')
need(job.get('secrets') == 'inherit', f'secrets is {job.get("secrets")!r}, expected inherit (the org-scoped pair TOKEN secrets resolve through the call hop — repo > owner, the documented order; the first-fan watch is on the script warn-green, never silent)')
need(job.get('needs') == 'build-charts',
     f'needs is {job.get("needs")!r}, expected exactly "build-charts" (the bare single-need form, the t29 house shape) — owner ruling 2026-12-11 dated-override on the D43 list, kept as the EARLY half of the owner correction of the same day: this sync waits for the chart RELEASE (the chart lane\'s publisher is a child job inside the wrapper, so the need IS the release), not for the containers build. The full two-builder gate lives on the LATE caller t30 pins. build-containers is NOT in THIS list — a red or slow containers lane no longer holds the EARLY sync (images ride the :main tag with Always re-reads; the containers ledger re-covers its own lane). The GitHub-ordering leg of D59 stays RETIRED (D43 verbatim: "Drop the gate entirely"); push-mirrors is NOT in the list (a dropped gate must not be re-grown through the fan; mirrors were never gates, D15/D20); push-coder-templates stays out of THIS gate — the fleet does not hold over an external-service publish (its own containers edge is t29\'s)')
ifv = str(job.get('if') or '')
GATE_NEEDS = ['build-charts']  # The owner ruling 2026-12-11 list, byte-pinned above


def clause(name):
    return f"(needs.{name}.result == 'success' || needs.{name}.result == 'skipped')"


# Derived from THIS caller's own needs list (C19-D1: the clause set is a
# function of the needs:, and the list above is byte-pinned, so the derivation
# is the caller law, not a restatement of the file).
ARM_C19 = '(!cancelled() && ' + ' && '.join(clause(n) for n in GATE_NEEDS) + f') && ({GUARD})'
need(ifv == ARM_C19,
     f'push-argocd.if is {ifv!r}, expected the C19 needs-scoped arm byte-for-byte — D60/run #438: this job landed Blocked on a red mirror leg with the builds green, because the arm asked the run-wide failure question. The needs-scoped read keeps the C14b semantics exactly (fold evidence #426: a SKIPPED release lane must still RUN the sync — FINDING-1 fleet-side, riding the surviving charts clause since the owner ruling 2026-12-11; a FAILURE or CANCELLED chart release still freezes it, D59\'s release red-half surviving in effect, the storm not re-grown), and P-1 stays the answered platform proof')
for req in ('!cancelled()', clause('build-charts'), GUARD):
    need(req in ifv,
         f'the caller arm lost the {req!r} component — the gate is ONE law: cancel-freeze head, one accepted-result clause per own-need, role-guard parenthesized tail (D46(4)/C19-D1); any partial arm is a drift the dual byte-pin (t3/t20) reddens on')
# This leg pins the EARLY of the three armed callers: push-argocd's gate is
# the chart release alone (owner ruling 2026-12-11; the advance cross-check
# this leg used to run died with the writer; the coder-on-containers edge the
# owner ruling 2026-12-05 added is t29's, the LATE two-builder sync gate the
# owner correction 2026-12-11 added is t30's).
# Mirror and coder stay out of this gate by the needs list itself, and t3 counts
# the armed jobs file-wide.
need(not job.get('with'), 'the caller passes with: inputs — D27 (ratified): no forwarding; the wrapper select reaches nothing, a fan fire is today\'s behavior')
need('runs-on' not in job,
     'the wrapper carries runs-on — the LEGACY-INLINE TRAP (RESEARCH: the server declines expansion while the caller names a label, rendering the called jobs as the two synthetic steps again; D31 adopted expansion, so callee rows need the wrapper bare)')
# Honest-deletion pins (D43 re-truth law, AC2): the narration names the
# retired gate + the self-heal + no silent claim survives.
need(re.search(r'D43', raw) and re.search(r'(?i)retir', raw),
     'the file does not narrate the gate as RETIRED AT D43 — the honest-deletion law forbids silently dropping the WHY the ordering leg died (owner ruling: "Drop the gate entirely")')
need(re.search(r'(?i)self-heal|re-?sync', raw),
     'the retired-gate paragraph lost the self-heal reasoning (every next push re-syncs; both dispatch hatches replay — the accepted window is bounded and visible)')
need('already landed in the completed push jobs' not in raw,
     'the stale "push already landed" claim survives — post-D43 the twin push RUNS CONCURRENT with the sync fan-out (Task 1: that sentence must re-truth, not persist)')
# C14b (D46/D47/D48): the caller law changed — the narration must follow. The
# three plain-needs/doctrine phrases die with the old gate (AC3); the re-
# truth sites name the evidence (FINDING-1 + the frozen marker + the runs,
# P-1 as the platform proof, D47 for the symmetry).
for dead in ('no result-function decoration', 'plain success gate IS the aggregate',
             'needs IS the aggregate rule'):
    need(dead not in raw,
         f'the file still asserts {dead!r} — C14b replaced that doctrine (the plain needs-gate cascades a SKIPPED wrapper into a frozen marker/sync: FINDING-1, runs #426/#427); AC3 bans the surviving claim, the honest re-truth replaces it')
for ev in ('FINDING-1', 'P-1', 'D47'):
    need(ev in raw, f'the re-truth sites never name {ev} — the gate changed BY ruling on observed evidence (#426 skip-cascade, P-1 platform proof, D47 symmetry); the honest-deletion law requires the WHY to be citable in the file')
PY
then
  fail "t9: see the t9 detail above"
fi
ok "t9: the EARLY sync caller push-argocd is a call job — exact same-repo uses onto push-argocd.yaml, secrets: inherit, needs BYTE-EQUAL the bare build-charts (owner ruling 2026-12-11: the early fleet sync waits for the chart release, which the lane-internal publisher makes the wrapper close equal the release landing; the dated override on the D43 two-builder list, containers decoupled from the EARLY gate only — the LATE twin t30 pins keeps it), if BYTE-EQUAL the C19 needs-scoped arm (!cancelled() && the success-or-skipped clause) && (GUARD_WORK) derived from that list with all three components — one of the file's three armed callers (C28/D81 left it sole until the owner ruling 2026-12-05 armed push-coder-templates on build-containers, t29, and the owner correction 2026-12-11 added the LATE push-argocd-release, t30; push-mirrors and push-coder-templates stay out of THIS gate; D60/run #438 is why the run-wide read died), no with:, no runs-on (D31); the dead plain-needs/doctrine phrases are swept and FINDING-1/P-1/D47 name the re-truth; the step pins live in forgejo-push-argocd.sh"

# --- t10: forbidden patterns, file-wide (C06 AC2) ---------------------------------
# The reopen1 transport is dead weight in the reopen2 shape: with no inbound
# surface and no HTTP client step there is nothing to sign, no header family
# to send, no payload to build. The set widens per the plan: the shipped
# hub/forge dialect literals plus the entire relay-era tooling (openssl
# signing, curl, the payload builder) and the retired key/job names. The C09
# merge fold: the dead reopen2 blob name and its record grammar join the
# sweep (they died with the blob; main's R8 shape keeps them dead), plus the
# enumeration-resurrection belt against concrete pair names.
if ! python3 - "$WF" <<'PY'
import re, sys

raw = open(sys.argv[1]).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t10: {msg}', file=sys.stderr)
        sys.exit(1)


for pat, why in (
        ('sha256=', 'an HMAC recipe fragment survives — the fan-out authenticates with per-cluster bearer tokens, there is no signature anywhere (R5)'),
        ('X-Hub-Signature', 'the hub header family survives — headers die with the HTTP transport'),
        ('X-Forgejo-Signature', 'the forgejo header family survives — same'),
        ('X-Forgejo-Event', 'the event-header gate survives — the job knows its own ref, no gate header is needed'),
        ('X-GitHub-', 'a GitHub-shaped header survives — the dual-dialect delivery dies with the relay'),
        ('openssl dgst', 'an openssl signing line survives — the crypto layer is gone (plan: no HMAC, R5)'),
        ('curl', 'a curl invocation survives in the fan file — the transport-era ban is whole again at C18: the C17 dind toggle was the only sanctioned socket call and it is gone (the loglevel lever moved to the chart runner.dind.debug daemon.json switch when the lane retired at C22 per RESEARCH R8), and this file runs no HTTP client'),
        ('json.dumps', 'a payload builder survives — no webhook payload exists any more'),
        ('ARGOCD_HOOK', 'a relay-era vault key name survives — the pair is disposed (C07/C08 delete it instance-side)'),
        ('hook-relay', 'the retired job name survives anywhere in the file'),
        ('RELAY_', 'a relay-era env name survives (RELAY_URL/RELAY_SECRET were the trigger wiring)'),
        ('ARGOCD_SYNC_TOKENS', 'the reopen2 single-blob key name survives — the dead blob input must not resurrect in code, comments or guards (C10 AC2 stands through R7/R8; the C09 merge keeps it dead here too)'),
        ('cat:token', 'the dead newline blob grammar lingers in the comments — the record form died with the blob (DECISIONS 2026-11-25 consequence 4)'),
):
    n = raw.count(pat)
    need(n == 0, f'{pat!r} occurs {n} time(s) file-wide, expected zero ({why})')

# The enumeration-resurrection belt (mirrors the push-argocd a5 sweep): a
# concrete pair name anywhere in main-sync would mean the fleet crept back
# into the fan file — the header pointer may only use the <CAT> form.
pair_names = re.findall(r'ARGOCD_SYNC_[A-Z0-9_]+_(?:URL|TOKEN)(?![0-9A-Za-z_])', raw)
need(not pair_names, f'static pair name(s) {sorted(set(pair_names))} in main-sync — the job is fleet-blind (R8); only the <CAT> placeholder form may name the family')
PY
then
  fail "t10: see the t10 detail above"
fi
ok "t10: zero HMAC/header/crypto/payload/relay-key/hook-relay literals, ZERO curl anywhere in the file (the C17 dind-toggle exception retired with the toggle at C18; the C18 lane retired at C22 too — the dind loglevel lever is the chart's runner.dind.debug daemon.json switch, no lane and no socket call anywhere), the dead ARGOCD_SYNC_TOKENS / cat:token shapes, and zero concrete pair names anywhere — the transport layer AND the superseded blob grammar AND any fleet enumeration stay gone from the file (C06 AC2 + C13 AC2 belt; C18 re-strengthens the curl ban)"

# --- t11: the moved invocation surface, swept (C07: home is push-argocd) ----
# The pinned invocation, the EVT_REF/GH_REF chain and the env-mapping contract
# moved with the steps into push-argocd.yaml — forgejo-push-argocd.sh a6 is
# their byte-home now. This leg keeps main-sync's side of the contract: the
# fan-out machinery must NOT linger in the fan file (a re-appearing
# invocation or EVT_REF wiring would run the sync twice or fork the ref
# chain), and the secret stays out of every run body here.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t11: {msg}', file=sys.stderr)
        sys.exit(1)


n = len(re.findall(r'forgejo\.event\.ref(?![0-9A-Za-z_])', raw))
need(n == 0, f'forgejo.event.ref occurs {n} time(s) — the EVT_REF binding moved into push-argocd.yaml with the step (D25); a second read site would fork the REF chain')
n = len(re.findall(r'\bEVT_REF\b', raw))
need(n == 0, f'EVT_REF occurs {n} time(s) file-wide — the chain is the fan-out workflow\'s now (moved-out sweep)')
bodies = '\n'.join(str(s.get('run', '')) for j in jobs.values() for s in ((j or {}).get('steps') or []) if isinstance(s, dict))
need('argocd-fanout.py' not in bodies, 'a run body still invokes scripts/argocd-fanout.py — the fan-out must run in exactly one place (the called workflow); the main-sync header may name the mechanism, its bodies may not')
for jn, job in jobs.items():
    for s in (job or {}).get('steps') or []:
        if not isinstance(s, dict) or 'run' not in s:
            continue
        for ln in str(s['run']).splitlines():
            if ln.lstrip().startswith('#'):
                continue
            need('${{ secrets' not in ln and 'secrets.' not in ln,
                 f'{jn} run body interpolates a secret ({ln.strip()[:100]!r}) — values reach steps through env maps only ([27][29] doctrine)')
PY
then
  fail "t11: see the t11 detail above"
fi
ok "t11: the fan-out invocation/EVT_REF/GH_REF machinery left main-sync's bodies (moved to forgejo-push-argocd.sh a6); zero secret interpolation in any run body here (moved-out sweep)"

# --- t12: the moved skip posture, swept (C07: home is push-argocd) --------------
# The unset-vault warn-and-exit-0 block moved with the steps (a7 pins its
# bytes there). A surviving copy here would mean the fan-out fires twice —
# once skipped-green off main-sync, once real off push-argocd.yaml.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t12: {msg}', file=sys.stderr)
        sys.exit(1)


need('sync-fanout not configured' not in raw,
     'the unset-vault skip warning text survives in main-sync — the block moved into push-argocd.yaml (a7 keeps it byte-true); a leftover copy would double-fire or shadow the real skip')
need('-z "${ARGOCD_SYNC_TOKENS' not in raw and '-z "$ARGOCD_SYNC_TOKENS' not in raw,
     'an unset-vault guard block lingered in a main-sync run body (the two-halves posture lives only in the fan-out workflow now)')
PY
then
  fail "t12: see the t12 detail above"
fi
ok "t12: zero leftover unset-skip text/guard in main-sync — the ruled two-halves posture moved whole to forgejo-push-argocd.sh a7"

# --- t13: run-block syntax (cross-artifact legs moved to a8) ----------------------
# bash -n every extracted run block in this file. The fan-out cross-artifact
# legs (py_compile / roster json.load) moved home with the mechanism —
# forgejo-push-argocd.sh a8 owns them now.
if ! python3 - "$WF" <<'PY'
import os
import subprocess
import sys
import tempfile
import yaml

wf = sys.argv[1]

jobs = (yaml.safe_load(open(wf)) or {}).get('jobs') or {}
runs = [(jn, s.get('name') or i, str(s['run']))
        for jn, job in jobs.items()
        for i, s in enumerate((job or {}).get('steps') or [])
        if isinstance(s, dict) and s.get('run')]

# The C28 (D81) census: with the marker writer deleted the file carries ZERO
# run blocks — main-sync is pure call orchestration, its work is entirely in
# the callees. A resurrected inline job (or a bolted-in step) raises the count
# and reddens here (t7 names the set, t26 fences the wrappers).
if len(runs) != 0:
    print(f'FAIL: t13: {len(runs)} run blocks in main-sync, expected ZERO post-C28 (the marker write was the file\'s last run block — D81 deleted the writer; main-sync is pure call orchestration, C28 AC1)', file=sys.stderr)
    sys.exit(1)
for jn, name, r in runs:
    fd, path = tempfile.mkstemp(prefix='mainsync-', suffix='.sh',
                                dir=os.environ.get('TMPDIR', '/tmp/opencode'))
    with os.fdopen(fd, 'w') as f:
        f.write(r)
    rc = subprocess.run(['bash', '-n', path], capture_output=True, text=True)
    os.unlink(path)
    if rc.returncode != 0:
        print(f'FAIL: t13: bash -n rejected the {jn}/{name} run block: {rc.stderr.strip()[:200]}', file=sys.stderr)
        sys.exit(1)
print('  (%d run blocks pass bash -n)' % len(runs))
PY
then
  fail "t13: see the t13 detail above"
fi
ok "t13: main-sync carries ZERO run blocks post-C28 (the marker write was the file's last one — D81 deleted the writer; pure call orchestration, C28 AC1 — and the bash -n battery stands vacuously for any block a future chunk adds; the fanout/roster cross-artifact legs live in forgejo-push-argocd.sh a8)"

# --- t14: the SIX CALLED jobs, byte-pinned + the D31 runs-on ban ------------------
# Exact same-repo uses: paths, secrets: inherit, NO with: — PERMANENT (D27
# voided the D22 forwarding design; the earlier "flip t14 to with:select"
# expectation is withdrawn, a mutation adding any with: reddens). D31 adds
# the shape law the expansion depends on: a job that has uses: carries NO
# runs-on key — the server declines expansion while the wrapper names a
# label, and the fan is back to the legacy inline 2-synthetic-step display
# (RESEARCH: `expandForJob = len(job.RunsOn()) == 0`; lab 15.0.10 on all
# five call jobs, the three existing ones flipping in this chunk too for one
# coherent fan shape). The callee files own their jobs' labels and names —
# pinned in their own suites (C07.md: uses-research answer, D31).
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t14: {msg}', file=sys.stderr)
        sys.exit(1)


for jn, target in (('build-containers', 'build-containers.yaml'), ('build-charts', 'build-charts.yaml'),
                   ('push-coder-templates', 'push-coder-template.yaml'),
                   ('push-mirrors', 'push-mirrors.yaml'), ('push-argocd', 'push-argocd.yaml'),
                   ('push-argocd-release', 'push-argocd.yaml')):
    job = jobs.get(jn)
    need(isinstance(job, dict), f'no {jn} job — main-sync does not yet call it (C07 + the owner correction 2026-12-11: the fan is six called jobs onto five workflows; authored-red until the orchestration lands)')
    uses = str(job.get('uses') or '')
    need(re.fullmatch(r'\./(?:\./)?\.forgejo/workflows/' + re.escape(target), uses),
         f'{jn}.uses is {uses!r}, expected the same-repo relative path onto .forgejo/workflows/{target} (exact, no owner/repo@ref form, no URL)')
    need(job.get('secrets') == 'inherit', f'{jn}.secrets is {job.get("secrets")!r}, expected inherit (the called workflows read their own vault keys through the caller)')
    need(not job.get('with'), f'{jn} carries with: inputs — D27/D29(d): the no-with call shape is PERMANENT and uniform over all six; a called workflow\'s select reaches it ONLY via its own dispatch; every fan fire runs today\'s behavior')
    need('runs-on' not in job,
         f'{jn} carries runs-on ({job.get("runs-on")!r}) on a uses: job — the LEGACY-INLINE TRAP: server expansion (Forgejo >=15.0.0) gives the callee jobs real rows with their own steps/logs ONLY when the wrapper omits the label; keeping it reproduces the [Set up job, Complete job] 2-step display D31 was adopted to end')
# File-wide shape law (the ban as a sweep, not just per known job): no job
# may combine uses: with a runs-on key.
for name, job in jobs.items():
    job = job or {}
    if 'uses' in job and 'runs-on' in job:
        print(f'FAIL: t14: {name} combines uses: with runs-on — the ban is absolute for wrapper jobs (D31)', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t14: see the t14 detail above"
fi
ok "t14: six uniform called jobs (build-containers, build-charts, push-coder-templates, push-mirrors, push-argocd, push-argocd-release — the last two share the one fleet-blind callee, two gates onto the sync-fanout) — exact same-repo uses: paths, secrets: inherit, NO with: (D27 permanent), and NO runs-on on any uses: job (D31 expansion; the three existing wrappers flip in this chunk; RED now on those three by design — the legacy-inline trap)"

# --- t15 + t16 RETIRED at C28 (2026-12-04, D81): the aggregate marker writer ---
# --- is DELETED; the byte-pin and its executed scratch-remote advance battery  ---
# --- die with the job (numbers stay burned — the C22 t24/t27 precedent). The   ---
# --- ref's remaining life is the owner-side delete (D81 owner leg).            ---

# --- t17: the needs-graph truth table, needs-scoped model (C28 + 2026-12-05 + 2026-12-11) ---
# The simulator PARSES the shipped gates instead of comparing them to one
# stored byte-string: a gated if: must carry no run-wide or JSON helper token
# (C19-D3), must be the cancel-freeze head + one accepted-result clause per
# entry of its own needs list + the byte-identical role guard, and the leg
# refuses to score a file whose gates drifted — a table row evaluated against
# a different expression is fiction. The accepted sets come from the PARSED
# clauses, so what the file promises is what the table scores (D60's live
# finding is that the gate's question, not the needs graph, decides whether an
# unrelated red job freezes the tail). C28/D81 re-keyed the table to the
# consumer push-argocd alone (the marker-writer column died with the job); the
# owner ruling 2026-12-05 adds the second armed consumer, push-coder-templates,
# and the owner correction 2026-12-11 the third, push-argocd-release — each with
# its own row set below.
# Rows the fold demands: skipped-wrapper -> the sync RUNS (the #426
# silent-sync-skip tooth D47 folded on, riding the charts clause since the
# owner ruling 2026-12-11); the gate's own need FAILURE/CANCELLED -> the
# consumer SKIPS (the release red-half of D59 intact); role-guard false
# (unset/dev-only) -> SKIPS (fail-safe polarity survives inside the
# parenthesized tail); coder-red -> sync RUNS (the fleet does not hold over an
# external-service publish); CONTAINERS FAILURE/CANCELLED/SKIPPED -> the sync
# RUNS (owner ruling 2026-12-11 dropped the lane from this gate — chart locks
# and image tags are decoupled, images ride :main + pullPolicy Always);
# mirror FAILURE/SKIPPED with green builders -> the sync RUNS (run #438's
# exact shape, the regression tooth D60 folded in); push-gh absence [V]. On
# the coder consumer: containers SKIPPED -> the publish
# RUNS (a collapsed lane published nothing this push could outrun), containers
# FAILURE or CANCELLED -> it SKIPS (a red lane may not have published the
# images the revision references), charts and mirror outcomes -> it RUNS (not
# its edge).
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
HEAD = '(!cancelled() && '
TAIL = ') && (' + GUARD_WORK + ')'
# C19-D3 (the C16-3 if-context whitelist): nothing enters a gate that the fleet
# has not watched the engine evaluate — and the run-wide read is the token D60
# removed, so a gate carrying it is the frozen-tail bug, not a variant.
BANNED = ('fail' + 'ure(', 'alw' + 'ays(', 'success(', 'fromJSON(', 'toJson')
CLAUSE = re.compile(r"^\(needs\.([A-Za-z0-9_-]+)\.result == '([a-z]+)' \|\| needs\.\1\.result == '([a-z]+)'\)$")


def need(cond, msg):
    if not cond:
        print(f'FAIL: t17: {msg}', file=sys.stderr)
        sys.exit(1)


def aslist(value):
    return [value] if isinstance(value, str) else (value or [])


def parse_gate(expr, needs):
    # The C19 shape read off the bytes: need -> accepted result set, or the
    # reason the expression is not the needs-scoped gate.
    hits = [tok for tok in BANNED if tok in expr]
    if hits:
        return None, f'{hits} entered the gate (C19-D3 whitelist; the run-wide read is the D60 bug itself)'
    if not (expr.startswith(HEAD) and expr.endswith(TAIL)):
        return None, f'the cancel-freeze head {HEAD!r} or the byte-identical role-guard tail {TAIL!r} is missing'
    parts = expr[len(HEAD):len(expr) - len(TAIL)].split(' && ')
    accepted = []
    for part in parts:
        m = CLAUSE.fullmatch(part)
        if not m:
            return None, f'{part!r} is not a (needs.X.result == accepted || needs.X.result == accepted) clause'
        accepted.append((m.group(1), frozenset((m.group(2), m.group(3)))))
    if [name for name, _r in accepted] != list(needs):
        return None, f'the clause set {[name for name, _r in accepted]} is not this job\'s own needs list {list(needs)} in needs order'
    for name, results in accepted:
        if results != frozenset(('success', 'skipped')):
            return None, f'the {name} clause accepts {sorted(results)}, expected exactly success-or-skipped (C19-D2: an unknown result must FAIL the clause)'
    return dict(accepted), None


for name in ('push-argocd', 'push-argocd-release', 'push-mirrors', 'push-coder-templates'):
    need(name in jobs, f't17 needs the {name} job parsed (t3/t9/t30 own their shapes; the simulation needs them present)')
if 'push-gh' in jobs:
    print('FAIL: t17: push-gh still parses — D43 deleted the job; its truth-table row died with it', file=sys.stderr)
    sys.exit(1)
if 'advance-marker' in jobs:
    print('FAIL: t17: advance-marker still parses — C28/D81 deleted the writer; its truth-table column died with it', file=sys.stderr)
    sys.exit(1)

GATES = {}
for gated in ('push-argocd', 'push-argocd-release', 'push-coder-templates'):  # the three armed consumers (owner correction 2026-12-11)
    job = jobs.get(gated) or {}
    accepted, why = parse_gate(str(job.get('if') or '').strip(), aslist(job.get('needs')))
    need(accepted is not None,
         f'{gated}.if is not the C19 needs-scoped gate ({why}) — the truth table refuses to score a drifted file: rows read against a different expression are fiction, and the run-wide read was exactly the drift that blocked run #438\'s tail with every need green (D60; ship C19 Task 1)')
    GATES[gated] = accepted


def simulates(job_name, states, role_guard=True):
    # Effective RUNS/SKIPPED read purely from the parsed file: the parsed
    # accepted-result map decides the needs semantics of a gated job, the
    # default cascade decides a plain one, the role guard decides the stage.
    job = jobs.get(job_name) or {}
    needs = aslist(job.get('needs'))
    if_expr = str(job.get('if') or '')
    if not role_guard or ('vars.ROLE' in if_expr and "contains(vars.ROLE, 'prod')" not in if_expr):
        # The observer is a PROD-role fire: every house guard (work-class,
        # or the gated arm's tail) passes; only a dev-only or foreign guard
        # would skip here, and the push member — unguarded since the owner
        # ruling 2026-12-04 — runs whatever the observer. role_guard=False
        # models the unset-ROLE fail-safe (every contains() renders empty).
        return 'skipped'
    accepted = GATES.get(job_name)
    for name in needs:
        state = states.get(name, 'success')
        if accepted is None:
            if state != 'success':
                return 'skipped'
        elif state not in accepted[name]:
            return 'skipped'
    return 'runs'

GREEN = {'build-containers': 'success', 'build-charts': 'success', 'push-coder-templates': 'success'}
# (label, states, sync expect, note) — the marker column retired with the
# writer at C28/D81; every CASES row scores the sync consumer, and the
# CODER_CASES table below scores the templates publish.
CASES = [
    ('all-green', GREEN, 'runs', 'steady state'),
    ('charts-SKIPPED', dict(GREEN, **{'build-charts': 'skipped'}), 'runs',
     'the #426/#427 shape on the surviving clause: a chart lane that legitimately did no work still releases the sync — this row IS the storm regression tooth since the owner ruling 2026-12-11 narrowed the gate to the chart release alone (under the plain guard it froze)'),
    ('containers-SKIPPED', dict(GREEN, **{'build-containers': 'skipped'}), 'runs',
     'containers is no longer in this gate (owner ruling 2026-12-11) — its outcomes cannot reach the sync by construction; the row documents the decoupling'),
    ('coder-SKIPPED', dict(GREEN, **{'push-coder-templates': 'skipped'}), 'runs',
     'the coder lane idles on its own no-change rule — it is not even in the gate'),
    ('charts-FAILURE', dict(GREEN, **{'build-charts': 'failure'}), 'skipped',
     'the freeze half: red release = frozen fleet, the D59 red-half surviving on the chart release alone (the per-object ledgers re-cover next fan)'),
    ('charts-CANCELLED', dict(GREEN, **{'build-charts': 'cancelled'}), 'skipped',
     'cancelled freezes like failure (the !cancelled() head plus a cancelled need sitting outside the accepted set)'),
    ('containers-FAILURE', dict(GREEN, **{'build-containers': 'failure'}), 'runs',
     "the ruling's accepted blast radius: a red containers lane no longer holds the fleet sync (images ride :main + pullPolicy Always, the containers ledger re-covers its own lane next fan) — a resurrected containers clause here would re-couple what owner ruling 2026-12-11 decoupled"),
    ('containers-CANCELLED', dict(GREEN, **{'build-containers': 'cancelled'}), 'runs',
     'containers cancelled reaches the sync neither — outside the gate since the owner ruling 2026-12-11'),
    ('coder-FAILURE', dict(GREEN, **{'push-coder-templates': 'failure'}), 'runs',
     'the fleet release RUNS over a red coder leg — it never was in this gate (the fleet does not hold over an external-service publish); a resurrected coder clause here would freeze it'),
    ('mirror-FAILURE (the #438 shape)', dict(GREEN, **{'push-mirrors': 'failure'}), 'runs',
     'run #438 verbatim: an expired mirror PAT, every need green — the needs-scoped gate isolates the red leg (D60), where the run-wide read froze the sync'),
    ('mirror-SKIPPED', dict(GREEN, **{'push-mirrors': 'skipped'}), 'runs',
     'the mirror lane is in no needs list, so neither of its outcomes can reach the release tail (D15/D44(4), true by construction since C19)'),
]
for label, states, fan_expect, note in CASES:
    fan_got = simulates('push-argocd', states)
    need(fan_got == fan_expect,
         f'the parsed-gate model says push-argocd {fan_got} for {label}, expected {fan_expect} ({note}) — skip-tolerance/freeze semantics drift is exactly what re-grows the storm or breaks the D59 red-half')
# The LATE sync consumer (owner correction 2026-12-11): the converging
# second sweep rides BOTH release-builder lanes — a legitimate SKIP of either
# releases it (each lane that did no work produced nothing the second fire
# could miss), a FAILURE or CANCELLED of either holds it (that lane may not
# have released what the roster's second pass should converge on).
RELEASE_CASES = [
    ('all-green', GREEN, 'runs', 'steady state: both releases out, the converging sweep follows'),
    ('containers-SKIPPED', dict(GREEN, **{'build-containers': 'skipped'}), 'runs',
     'the #426 no-work shape on the late gate: a containers lane that collapsed or found nothing published no image this fire could outrun — the SKIP releases the converging sweep'),
    ('containers-FAILURE', dict(GREEN, **{'build-containers': 'failure'}), 'skipped',
     'the late hold half: a red containers lane may not have released the images the second pass exists to converge onto; the EARLY call already synced the manifests (that row scores above) and the containers ledger re-covers next fan'),
    ('containers-CANCELLED', dict(GREEN, **{'build-containers': 'cancelled'}), 'skipped',
     'cancelled holds like failure on the late gate (the !cancelled() head plus a cancelled need outside the accepted set)'),
    ('charts-SKIPPED', dict(GREEN, **{'build-charts': 'skipped'}), 'runs',
     'no chart work still leaves the late fire to converge any image moves (FINDING-1 skip-tolerance on the charts clause)'),
    ('charts-FAILURE', dict(GREEN, **{'build-charts': 'failure'}), 'skipped',
     'red release freezes BOTH sync consumers (the D59 red-half on the charts clause)'),
    ('coder-FAILURE', dict(GREEN, **{'push-coder-templates': 'failure'}), 'runs',
     'the coder leg is in no sync gate (early or late) — external-service publish never holds the fleet'),
    ('mirror-FAILURE', dict(GREEN, **{'push-mirrors': 'failure'}), 'runs',
     'a red mirror leg holds nothing anywhere in the fan (D15/D20/D60) — least of all the late converging sweep'),
]
for label, states, late_expect, note in RELEASE_CASES:
    late_got = simulates('push-argocd-release', states)
    need(late_got == late_expect,
         f'the parsed-gate model says push-argocd-release {late_got} for {label}, expected {late_expect} ({note}) — the two-call fleet design (owner correction 2026-12-11) is exactly this table: EARLY syncs charts, LATE converges both')
# The second armed consumer (owner ruling 2026-12-05): the templates publish
# rides the containers lane alone — green-or-skipped releases it, red holds it.
CODER_CASES = [
    ('all-green', GREEN, 'runs',
     'steady state: the images are out, the templates follow'),
    ('containers-SKIPPED', dict(GREEN, **{'build-containers': 'skipped'}), 'runs',
     'the skip-tolerance half of the ruling: a containers lane that legitimately did no work published no image this push could outrun, so the SKIP releases the templates publish (the same C19 success-or-skipped reading the sync arm rides — FINDING-1\'s shape)'),
    ('containers-FAILURE', dict(GREEN, **{'build-containers': 'failure'}), 'skipped',
     'the hold half of the ruling: a red containers lane may not have published the images a new template revision would reference — the per-object templates ledger re-covers the lag on the next fan'),
    ('containers-CANCELLED', dict(GREEN, **{'build-containers': 'cancelled'}), 'skipped',
     'cancelled holds like failure (the !cancelled() head plus a cancelled need outside the accepted set)'),
    ('charts-FAILURE', dict(GREEN, **{'build-charts': 'failure'}), 'runs',
     "charts is not the templates edge — the coder lane rides the containers ledger alone, so a red chart release must not stall a template publish"),
    ('mirror-FAILURE', dict(GREEN, **{'push-mirrors': 'failure'}), 'runs',
     'a red mirror leg holds nothing anywhere in the fan (D15/D20/D60) — least of all the templates publish'),
]
for label, states, coder_expect, note in CODER_CASES:
    coder_got = simulates('push-coder-templates', states)
    need(coder_got == coder_expect,
         f'the parsed-gate model says push-coder-templates {coder_got} for {label}, expected {coder_expect} ({note}) — the coder-on-containers edge the owner ruled 2026-12-05 is exactly this table')
# role-guard polarity: an unset ROLE renders the parenthesized tail empty —
# every armed consumer and the push member must stay skipped (the fail-safe
# survives the gate wrapper).
off_states = GREEN
for consumer in ('push-argocd', 'push-argocd-release', 'push-coder-templates'):
    need(simulates(consumer, off_states, role_guard=False) == 'skipped',
         f'{consumer} fired off-guard — the unset-ROLE fail-safe must survive the needs-scoped arm (D46(4))')
# D43 survives the symmetry: mirror outcomes hold NOTHING.
for consumer in ('push-argocd', 'push-argocd-release', 'push-coder-templates'):
    for mstate in ('failure', 'skipped'):
        ms = dict(GREEN, **{'push-mirrors': mstate})
        need(simulates(consumer, ms) == 'runs',
             f'a mirror {mstate} held {consumer} — push-mirrors is in NO needs list AND in no gate clause (D43: the dropped gate must not be re-grown through the C19 needs-scoped arm; D60: nor reached by a run-wide read)')
# The unconditional sibling: push-mirrors runs through every builder outcome.
for label, states, _f, _n in CASES:
    need(simulates('push-mirrors', states) == 'runs',
         f'push-mirrors is not unconditional under {label} — the fan gates nothing and waits on nothing (D15/D20/D43)')
PY
then
  fail "t17: see the t17 detail above"
fi
ok "t17: the needs-graph truth table over ALL THREE armed consumers as the parsed file promises (C28/D81 retired the marker column; the owner ruling 2026-12-05 armed push-coder-templates; the owner ruling + correction 2026-12-11 split the fleet sync into EARLY push-argocd and LATE push-argocd-release) — the leg rejects any gated if: carrying a run-wide or JSON helper token and derives each need's accepted set from the clauses, so the table scores what the file promises; on the EARLY sync: all-green runs, SKIPPED lanes (containers/charts/coder) RUN it, charts FAILURE/CANCELLED freeze it (the D59 release red-half) while containers outcomes never hold it (decoupled, the ruling's accepted blast radius); on the LATE sync: containers and charts SKIPPED RUN it (#426's shape on both clauses) while either lane's FAILURE/CANCELLED holds it (the converging sweep waits the full release); on the templates publish: containers-SKIPPED RUNS it (a collapsed lane published nothing to outrun) while containers FAILURE/CANCELLED hold it (the 2026-12-05 edge) and charts/mirror outcomes never do; role-false skips all three (fail-safe inside the tail); a mirror FAILURE or SKIPPED with green builders RUNS all three — run #438's shape, the D60 regression tooth — and the sibling stays unconditional (D43)"

# --- t18: comment line-anchor liveness (scout §C anti-pattern killer) ------------
# Stale build-charts.yaml:NN cites in comments go silently red-free — the
# pre-rename :54→:57 anchor shift is the cautionary tale; C14 inserts a step
# the anchor and C15 moves lines again. C07 moves the cite scope: the
# sync-fanout comment (the build-charts.yaml EVENT_SHA dispatch-ref
# precedent) travels INTO push-argocd.yaml, and Task 3 inserts lines into
# build-charts.yaml — cites shift, re-cite in the same commit (the designed
# duty). This leg PARSES every NN cite in the workflow comment, in THIS
# suite, and in the two C07 workflow files once they exist, then reads the
# live build-charts.yaml line: it must carry the EVENT_SHA env pair the cite
# names. Red-free staleness becomes red here.
if ! python3 - "$WF" "$0" <<'PY'
import os
import re
import sys

wf, suite = sys.argv[1:3]
targets = []
for src in (wf, suite, '.forgejo/workflows/push-argocd.yaml', '.forgejo/workflows/push-mirrors.yaml'):
    try:
        text = open(src).read()
    except OSError:
        continue  # the C07 files are authored by dev — their cites join the sweep as they land
    targets += [(src, int(n)) for n in re.findall(r'build-charts\.yaml:(\d+)', text)]
if not targets:
    print('FAIL: t18: no build-charts.yaml:<line> cite found anywhere — the anchor this leg fences has vanished, which is itself a re-pin event (the cite was the pairing token of the fallback law)', file=sys.stderr)
    sys.exit(1)
bc = open('.forgejo/workflows/build-charts.yaml').read().splitlines()
for src, n in targets:
    if n > len(bc):
        print(f'FAIL: t18: {src} cites build-charts.yaml:{n} but the file is {len(bc)} lines — the anchor is dead', file=sys.stderr)
        sys.exit(1)
    line = bc[n - 1]
    if 'EVENT_SHA' not in line or 'forgejo.sha' not in line:
        print(f'FAIL: t18: {src} cites build-charts.yaml:{n} but that line is {line.strip()[:80]!r} — the C07 select-arm insertion moved the EVENT_SHA pair; RE-CITE in the same commit (scout §C: stale anchors go silently red-free without this leg)', file=sys.stderr)
        sys.exit(1)
print(f'  ({len(targets)} anchor cite(s) verified live)')
PY
then
  fail "t18: see the t18 detail above"
fi
ok "t18: every build-charts.yaml:<line> cite (workflow comments + this suite + the two C07 files as they land) resolves to the live EVENT_SHA env pair — stale line anchors can no longer land red-free (scout §C; the moved-cite duty stays enforced through every line-inserting chunk, C17 included)"

# --- t19 RETIRED at C28 (2026-12-04, D81): the F3 sanitizer rode the marker ---
# --- endpoint decision (RAW= capture of needs.build-charts.outputs.bump_sha ---
# --- in the advance body) — dead with the writer. The sanitizer SHAPE law    ---
# --- (single-quoted capture, case dispatch, loud malformed arm) lives on for ---
# --- any future called-workflow output read, proven in build-charts t53.     ---

# --- t20: the guard-class partition — C28 two forms + the guardless push ------
# Structural teeth for the partition: read the if: of EVERY job and assert
# the class split EXACTLY — the two plain WORK jobs (the release builders) on
# the prod-or-dev contains() shape (D13), the THREE armed callers (push-argocd
# on the chart release since the owner ruling 2026-12-11 dropped containers
# from its gate — C28/D81 had left it sole with both builders — the LATE twin
# push-argocd-release on both builders since the owner correction of the same
# day, and
# push-coder-templates on build-containers since the owner ruling 2026-12-05)
# on the C19 needs-scoped arm DERIVED from their own needs lists
# (skipped-needs tolerate, any other result freezes, role-guard
# byte-identical inside its own parens), the ONE push job push-mirrors
# UNGUARDED (owner ruling 2026-12-04 supersedes D14's prod-only shape —
# the fan fires on every role, the unconfigured fleet warn-greens inside
# the callee), one consistent idiom per class (a fourth form —
# equality, a dev-only contains(), a comma-list, an unparenthesized
# conjunction, a run-wide read — reddens), no dev-only job, and the polarity
# law: unset ROLE renders empty and fires nothing, so no vars.ROLE == null
# widening may enter (the contains shape IS the fail-safe inside the tail too;
# build-containers' widen stays the documented exception, in its own file).
# The derived-coverage legs are the partition's own share of AC2: a clause per
# own-need, none for a non-need, two .result tokens per need, byte-equal tail.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t20: {msg}', file=sys.stderr)
        sys.exit(1)


WORK = ('build-containers',)
PROD_JOB = ('build-charts',)  # owner ruling 2026-12-14: the chart lane is prod-only
GUARD_PROD = "contains(vars.ROLE, 'prod')"
GATED = ('push-argocd', 'push-argocd-release', 'push-coder-templates')
PUSH = ('push-mirrors',)
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"


def needs_of(name):
    value = (jobs.get(name) or {}).get('needs')
    return [value] if isinstance(value, str) else (value or [])


def clauses_of(needs):
    return [f"(needs.{n}.result == 'success' || needs.{n}.result == 'skipped')" for n in needs]


def gated_arm(needs):
    return '(!cancelled() && ' + ' && '.join(clauses_of(needs)) + f') && ({GUARD_WORK})'


# C19-D1/C28 + the owner ruling 2026-12-05 + the correction 2026-12-11: one
# gate law, THREE armed callers —
# the house set carries one form per armed caller because the clause set is a
# function of that caller's needs.
NEEDS = {name: needs_of(name) for name in GATED}
FORMS_GATED = {name: gated_arm(NEEDS[name]) for name in GATED}
need(set(jobs) == set(WORK) | set(PROD_JOB) | set(GATED) | set(PUSH),
     f'jobs keys are {sorted(jobs)}, expected exactly {sorted(set(WORK) | set(PROD_JOB) | set(GATED) | set(PUSH))} — the partition is meaningless over a changed job set (t3 owns the set red)')
# One consistent idiom: the file carries EXACTLY the house guard forms — the
# plain work guard shared by the two WORK jobs, no guard at all on the push
# member, and one needs-scoped arm per armed caller (D46(4): the role guard
# rides byte-identical inside its own parens, full parenthesization because the
# engine's precedence is exactly what D9's lesson says never to assume;
# obsE/P-1 is the data, not a formality).
forms = {name: str((jobs.get(name) or {}).get('if') or '') for name in set(WORK) | set(PROD_JOB) | set(GATED) | set(PUSH)}
need(set(forms.values()) <= {GUARD_WORK, GUARD_PROD, ''} | set(FORMS_GATED.values()),
     f'the guard forms are {sorted(set(forms.values()))} — a form beyond the house shapes entered the file (one consistent idiom per class; the push class house form is NO guard at all — owner ruling 2026-12-04; the ${{ }}-wrapped / equality / comma-list / run-wide-read forms all redden)')
for name in WORK:
    need(forms.get(name) == GUARD_WORK,
         f'{name}.if is {forms.get(name)!r}, expected the work-class shape {GUARD_WORK!r} (D13: the fan runs on the prod AND dev stages; the needs-scoped arm belongs to the armed callers only — the roster is t3\'s and an armed job beyond it is drift)')
for name in PROD_JOB:
    need(forms.get(name) == GUARD_PROD,
         f'{name}.if is {forms.get(name)!r}, expected the prod-only byte {GUARD_PROD!r} (owner ruling 2026-12-14: the chart lane is prod-only end to end — the dev forge holds no charts ledger tags, so a dev-armed lane announced the whole fleet per mirror push and skipped every write cell)')
for name in GATED:
    need(forms.get(name) == FORMS_GATED[name],
         f'{name}.if is {forms.get(name)!r}, expected the C19 needs-scoped arm {FORMS_GATED[name]!r} byte-for-byte, derived from its own needs list {NEEDS[name]!r} (C19/D60: a success-or-skipped clause per need because the run-wide failure read let an unrelated red leg freeze the tail — run #438; FINDING-1 froze the belt for 20+ runs behind the PLAIN guard, and both readings are banned now)')
# Derived coverage (AC2): the clause set IS the needs list — exactly one
# clause per own-need, none for any other job, two .result reads per need,
# and the same role-guard tail byte-for-byte on both callers.
for name in GATED:
    ifv = forms.get(name) or ''
    needs = NEEDS[name]
    for clause in clauses_of(needs):
        need(ifv.count(clause) == 1,
             f'{name}.if does not carry exactly one copy of {clause} (own-need coverage: a missing clause widens the gate, a duplicate is a hand-edited arm)')
    for other in sorted(jobs):
        if other not in needs:
            need(f'needs.{other}.result' not in ifv,
                 f'{name}.if gates on {other}, which is not in its needs list ({needs!r}) — a non-need clause is the run-wide poison re-grown under a needs-scoped spelling (C19-D1: referencing a job you do not need is not a dependency)')
    need(ifv.count('.result') == 2 * len(needs),
         f'{name}.if carries {ifv.count(".result")} .result tokens, expected {2 * len(needs)} (two per own-need, none elsewhere)')
    need(ifv.startswith('(!cancelled() && ') and ifv.endswith(f') && ({GUARD_WORK})'),
         f'{name}.if lost the shared head/tail of the one law — the cancel-freeze head and the role guard byte-equal to {GUARD_WORK!r} inside its own parens (C19-D1/C19-D4; a tail that drifts changes which stage fires the release tail)')
for name in PUSH:
    need(forms.get(name) == '',
         f'{name}.if is {forms.get(name)!r}, expected the guardless push class (owner ruling 2026-12-04 supersedes D14/D44(2): the fan fires on every role — ANY guard on the push job reddens here)')
# No dev-only job: a work job carrying a dev-only guard would fire the
# fan's machinery on a dev instance without the prod work (the forms check
# already excludes it — the explicit pin names the mutation).
for name in WORK + PROD_JOB + GATED:
    ifv = forms.get(name) or ''
    if "'dev'" in ifv and "'prod'" not in ifv:
        print(f'FAIL: t20: {name}.if is {ifv!r} — a dev-only guard (D13: no job is dev-ONLY; work runs on prod or dev, pushes on prod only)', file=sys.stderr)
        sys.exit(1)
# The polarity law: the unset-ROLE fail-safe is the contains shape itself —
# a vars.ROLE == null widening would fire on the unset stage.
need('vars.ROLE == null' not in raw, 'a vars.ROLE == null widening entered the file (the polarity law — unset ROLE renders empty and must fire nothing)')
PY
then
  fail "t20: see the t20 detail above"
fi
ok "t20: the guard-class partition exact over all six jobs — the ONE plain WORK job on the prod-or-dev contains() shape and the PROD-guarded build-charts caller (owner ruling 2026-12-14), the THREE armed callers on the C19 needs-scoped arm DERIVED from their own needs lists (house forms = the plain work guard, the prod guard, the guardless push, and one arm per armed caller; coverage legs prove a clause per own-need, no clause for a non-need, two .result tokens per need, the !cancelled() head and the GUARD_WORK tail byte-identical — C19-D1 one law by shape, D60 why, C28/D81 + the owner ruling 2026-12-05 + the owner correction 2026-12-11 who is armed), the ONE push job push-mirrors GUARDLESS (owner ruling 2026-12-04 supersedes D14 — role-agnostic fire, warn-green when unconfigured), one consistent idiom per class, no dev-only job, no ROLE == null widening (D13/D15/C19/C28; D14 superseded)"

# --- t21: every main-sync line cite resolves (C12 fold, D44(7) anchor law) --------
# The t18 discipline generalized: push-coder-template.yaml cites
# the push-coder-templates fan-entry range (151-168 at C12, 174-202 after the
# owner ruling 2026-12-05 grew the caller's comment block) — a ~22-line
# deletion shifts it, and a stale-but-in-bounds cite is EXACTLY the class
# t18 was minted to kill. Sweep every main-sync.yaml:<line> or :<a>-<b>
# cite in tracked non-plan files and resolve it against $WF: the range must
# be in bounds, and when the citing file is a workflow, the range must
# OVERLAP the job block in main-sync whose uses: names that workflow (the
# cite points AT a fan entry — an off-by-22 drift lands it in advance-marker
# and reddens here, not silently). Cite sources: git ls-files minus
# .agents/plans (append-only records keep history); C12_CITE_FILES= overrides
# the source list for mutation tests (defaults to the real repo inventory).
if ! python3 - "$WF" <<'PY'
import os
import re
import subprocess
import sys

wf = sys.argv[1]
lines = open(wf).read().splitlines()
job_starts = [(i, m.group(1)) for i, ln in enumerate(lines, 1)
              if (m := re.match(r'^  ([A-Za-z0-9-]+):\s*$', ln))]
blocks = []
for idx, (start, name) in enumerate(job_starts):
    end = job_starts[idx + 1][0] - 1 if idx + 1 < len(job_starts) else len(lines)
    uses = ''
    for ln in lines[start - 1:end]:
        m = re.search(r'uses:\s*\./?(?:\./)?\.forgejo/workflows/([A-Za-z0-9_.-]+\.yaml)', ln)
        if m:
            uses = m.group(1)
            break
    blocks.append((name, start, end, uses))


def owners_of(citing_file):
    base = os.path.basename(citing_file)
    if not base.endswith('.yaml') or base == 'main-sync.yaml':
        return None
    return {name for name, _s, _e, uses in blocks if uses == base}


src = os.environ.get('C12_CITE_FILES')
if src:
    files = src.split()
else:
    files = [f for f in subprocess.run(['git', 'ls-files'], capture_output=True, text=True).stdout.split()
             if not f.startswith('.agents/plans/')]

cites = 0
for f in files:
    try:
        text = open(f, errors='ignore').read()
    except OSError:
        continue
    for m in re.finditer(r'main-sync\.yaml:(\d+)(?:-(\d+))?', text):
        cites += 1
        a = int(m.group(1))
        b = int(m.group(2) or m.group(1))
        if not (1 <= a <= len(lines) and a <= b <= len(lines)):
            print(f'FAIL: t21: {f} cites main-sync.yaml:{a}-{b} but the file has {len(lines)} lines — dead anchor (D44(7))', file=sys.stderr)
            sys.exit(1)
        want = owners_of(f)
        if want:
            hit = [name for name, s, e, _u in blocks
                   if name in want and a >= s - 2 and b <= e + 2]
            if not hit:
                print(f'FAIL: t21: {f} cites main-sync.yaml:{a}-{b} — the range is NOT contained (±2-line comment margin) in any job block that calls {os.path.basename(f)} (live fan-entry blocks: '
                      + ', '.join(f'{n} {s}-{e}' for n, s, e, u in blocks if u) + ') — re-cite in the same commit (D44(7): a shifted cite is the staleness class t18 kills; partial overlap is exactly the ~22-line deletion drift)', file=sys.stderr)
                sys.exit(1)
if cites == 0:
    print('FAIL: t21: no main-sync.yaml:<line> cites found in tracked non-plan files — either the anchor vanished (a re-pin event) or the sweep is blind; this leg fences push-coder-template.yaml\'s cite, which exists', file=sys.stderr)
    sys.exit(1)
print(f'  ({cites} main-sync cite(s) verified against the live file)')
PY
then
  fail "t21: see the t21 detail above"
fi
ok "t21: every main-sync.yaml:<line-or-range> cite in tracked non-plan files (records exempt) resolves against the live $WF — workflow-to-workflow cites must overlap the job block whose uses: names the citing file, so the D43 line-shift cannot leave a stale fan-entry anchor red-free (D44(7), the push-coder-template.yaml:136 class fenced for good)"

# --- t22: push-argocd.yaml narration sweep (C14b: the callee's ONE sentence) ------
# D47 folded the sync symmetry: push-argocd.yaml's caller-gate narration
# ("No result-function decoration anywhere...") is now FALSE and must
# re-truth — but the file's a7 leg bans result-function TOKENS file-wide
# (the callee's own posture law, untouched), so the replacement sentence
# must describe the compound arm WITHOUT spelling any function token. This
# leg pins both halves of that constraint: dead phrase gone, re-truth
# present, token count still zero (AC3; if a7 reddens, the PHRASING is
# wrong, not the ban).
if ! python3 <<'PY'
import os
import re
import sys

PA = os.environ.get('PUSH_ARGOCD_WF', '.forgejo/workflows/push-argocd.yaml')
try:
    pa = open(PA).read()
except OSError:
    print(f'FAIL: t22: {PA} unreadable (the narration site lives there)', file=sys.stderr)
    sys.exit(1)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t22: {msg}', file=sys.stderr)
        sys.exit(1)


need('no result-function decoration' not in pa.lower(),
     'push-argocd.yaml still asserts "No result-function decoration anywhere" — D47 made the decorated caller the RULE (main-sync\'s gated if: carries the compound); the sentence must re-truth, not persist (AC3)')
toks = re.findall(r'always\(|failure\(|cancelled\(|success\(', pa)
need(not toks,
     f'push-argocd.yaml now carries {len(toks)} result-function TOKEN(s) — a7\'s file-wide ban is the callee\'s posture law and stays GREEN: the caller-law sentence must be TOKEN-FREE (describe the arm, do not spell it — D47 site note)')
need(re.search(r'(?i)(success[- ]or[- ]skipped|skip[- ]toleran\w+).{0,220}(D47|D48|P-1)|(D47|D48|P-1).{0,220}(success[- ]or[- ]skipped|skip[- ]toleran\w+)', pa, re.S),
     'push-argocd.yaml lacks the token-free re-truth sentence (the caller law now tolerates a legitimate SKIP and freezes on failure/cancelled — the narration must name it with its ruling/evidence: D47/P-1/D48, AC3)')
PY
then
  fail "t22: see the t22 detail above"
fi
ok "t22: push-argocd.yaml re-truthed TOKEN-FREE — the dead no-decoration phrase is gone, a skip-tolerant caller-law sentence naming D47/P-1/D48 is present, and the file-wide result-function TOKEN count stays zero (a7's ban survives its own narration edit; steps untouched, AC3)"

# --- t23: every gated callee ENDS in a terminal (C15/D49, the close law) --------
# D49's refinement: FINDING-1's mechanism is not skip-cascade — a called
# workflow job NEVER CLOSES when a declared child was if:-skipped and never
# materialized (run #430: charts fully green, the containers+coder wrappers
# Blocked FOREVER, advance-marker and push-argocd waiting on needs that
# never completed — no caller-side if: can rescue it, because a dependent's
# if: evaluates only after its needs complete). The fix lives CALLEE-side:
# every gated callee ends in an always-materializing terminal. This leg is
# the FENCE, not the three names: it DERIVES the callee set from the gated
# consumers' needs: lists — C28/D81 re-keyed that to the single gated consumer
# push-argocd, the owner ruling 2026-12-05 adds push-coder-templates, and the
# owner correction 2026-12-11 adds the LATE sync caller — so build-containers
# is reached through two armed needs (the coder edge and the late sync edge)
# while the EARLY sync alone leaves it out (any callee a future needs-list
# addition pulls in must ship the
# close too or redden here),
# resolves each needs-name onto its wrapper job's uses: file, and asserts
# per callee file: last-declared job carries NO if: and its needs: names
# the file's FIRST-declared job (the always-runs root — which may itself be
# role-guarded: the guard belongs to the root, the guard-FREE terminal is
# the close). C16 (D52) extends the same derived roster with the
# MATERIALIZATION law: every job guard is the file's role byte (event/set
# terms are #433 poison) and the closure simulation proves every declared
# child materializes on every firing role. Tense law re-aimed: past-tense
# close claims pass ONLY inside #433/#434 evidence clauses; the close-
# HYPOTHESIS phrases ('lane-complete closes it', 'first fan = observation')
# are dead vocabulary (#433 disproved them).
if ! python3 - "$WF" "${PUSH_ARGOCD_WF:-.forgejo/workflows/push-argocd.yaml}" <<'PY'
import os
import re
import sys
import yaml

wf = sys.argv[1]
pa_path = sys.argv[2] if len(sys.argv) > 2 else '.forgejo/workflows/push-argocd.yaml'
doc = yaml.safe_load(open(wf)) or {}
jobs = doc.get('jobs') or {}
raw = open(wf).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t23: {msg}', file=sys.stderr)
        sys.exit(1)


def aslist(v):
    return [v] if isinstance(v, str) else (v or [])


gated = {}
for consumer in ('push-argocd', 'push-argocd-release', 'push-coder-templates'):  # the three armed consumers (C28/D81 + owner ruling 2026-12-05 + owner correction 2026-12-11)
    j = jobs.get(consumer)
    need(isinstance(j, dict), f'no {consumer} job (t3 owns the set; t23 derives the callee roster from its needs)')
    gated[consumer] = aslist(j.get('needs'))
for _c, _needs in gated.items():
    need('push-mirrors' not in _needs,
         f'the {_c} gated needs list names push-mirrors — the D43 dropped gate must not be re-grown through the C15 symmetry (t9/t29/t30 own the lists; this is the drift tripwire)')

callee_files = set()
for _consumer, names in gated.items():
    for n in names:
        j = jobs.get(n)
        need(isinstance(j, dict), f'needs-name {n!r} has no job in main-sync (a phantom need would make the close-fence vacuous)')
        uses = str(j.get('uses') or '')
        m = re.search(r'\.\.?/?\.forgejo/workflows/([A-Za-z0-9_-]+\.yaml)', uses)
        need(m, f'{n} is needed by a gated consumer but carries no same-repo uses: — the callee set derives from the CALL edges, not a hard-coded list')
        callee_files.add(m.group(1))

# C16 (D52): the materialization law over the SAME derived roster. The
# wrapper closes iff EVERY declared child MATERIALIZES (#433/#434 — an
# if:-skipped child never does), so every callee job guard is ROLE-ONLY:
# no event term (a job gated on the event never materializes on the other
# event), no set-emptiness term (the run-5 != '[]' class), no per-vertex
# steps./matrix. context (C16-3). The guard must also come from the shipped
# byte-roster — the widened root form, the narrow (no-null) form, the prod
# form, or the caller's prod-or-dev work form — so a hand-widened or
# hand-narrowed spelling cannot slip in. The 2026-12-08 rider (the work byte
# on build-charts' changes root) STAYS: the owner ruling 2026-12-14 narrowed
# the main-sync CALLER prod-only, but the workflow's own dispatch arm
# (C25/D66) still expands the matrix on dev, so the root keeps the byte.
WIDE = "vars.ROLE == null || contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')"
NARROW = "contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')"
PROD = "contains(vars.ROLE, 'prod')"
WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
ROLE_GUARDS = {WIDE, NARROW, PROD, WORK}


def _role_true(expr, role):
    """Evaluate a roster byte for ROLE value `role` (None = unset). Forgejo
    reads an unset/empty repo var as null (the C02 r1 finding), so the wide
    form is true for None and '' alike."""
    if expr == WIDE:
        return role is None or role == '' or 'dev' in role or 'prod' in role
    if expr in (NARROW, WORK):
        return bool(role) and ('dev' in role or 'prod' in role)
    if expr == PROD:
        return bool(role) and 'prod' in role
    return None


for fname in sorted(callee_files):
    path = os.path.join(os.path.dirname(wf) or '.', fname)
    if not os.path.exists(path):
        path = os.path.join('.forgejo/workflows', fname)
    try:
        cdoc = yaml.safe_load(open(path)) or {}
        cj = cdoc.get('jobs') or {}
    except OSError:
        need(False, f'callee {fname} unreadable from {path}')
        continue
    need(bool(cj), f'{fname} has no jobs block')
    order = list(cj)
    term = order[-1]
    tj = cj[term] or {}
    need('if' not in tj,
         f'{fname}: its LAST-declared job {term!r} carries if: {tj.get("if")!r} — an if:-guarded tail cannot guarantee the wrapper close (D49: an unmaterialized skipped child leaves the caller Blocked forever; the terminal must ALWAYS materialize)')
    tneeds = [x for x in ([tj.get('needs')] if isinstance(tj.get('needs'), str) else (tj.get('needs') or []))]
    need(tneeds and tneeds[0] == order[0] and len(tneeds) == 1,
         f'{fname}: terminal {term!r} needs {tneeds!r}, expected exactly the file\'s FIRST-declared always-runs root {order[0]!r} (a terminal needing a work leg re-opens the freeze; needing nothing could close over red — D49 worst-of)')
    # --- C16 AC2/AC3: role-only byte-roster + executable closure simulation.
    for jid, jd in sorted(cj.items()):
        expr = (jd or {}).get('if')
        if expr is None:
            continue
        per_file = {'build-containers.yaml': WIDE, 'push-coder-template.yaml': NARROW, 'build-charts.yaml': PROD}
        # The 2026-12-08 graph-feed rider STAYS on the changes root even
        # after the owner ruling 2026-12-14 narrowed the main-sync CALLER
        # to prod: the workflow's own dispatch arm (C25/D66) expands the
        # matrix eagerly on any role, so a skipped root would die at graph
        # build with no outputs registered.
        per_job = {('build-charts.yaml', 'changes'): WORK}
        if fname in per_file:
            want = per_job.get((fname, jid), per_file[fname])
            need(str(expr) == want,
                 f'{fname}: job {jid} job-level if: {expr!r}, expected the roster byte {want!r} (C16 AC2 byte-roster: '
                  'containers carries the widened root form, coder the narrow no-null form, charts every job on the prod form)')
        else:
            need(str(expr) in ROLE_GUARDS,
                 f'{fname}: job {jid} job-level if: {expr!r} is outside the role-guard byte-roster {sorted(ROLE_GUARDS)} — '
                 'C16 D52: the ONLY legal job-level decision is the role test')
        need('steps.' not in str(expr) and 'matrix.' not in str(expr) and 'forgejo.event_name' not in str(expr),
             f'{fname}: job {jid} guard {expr!r} references an event or per-vertex context — that job would not materialize on some fire, freezing the wrapper (C16-1/C16-3)')
    # Closure simulation (AC3): the main-sync caller arms fire exactly when
    # ROLE contains dev or prod — unset/'' fire no caller at all, so they are
    # unconstrained. For every FIRING role (dev, prod, 'dev,prod') EVERY
    # declared job of the called file must materialize. PASS is expected of
    # build-containers.yaml and push-coder-template.yaml for every role;
     # build-charts.yaml passes for prod-containing roles; on the pure-dev
     # role its PROD-guarded write jobs read FALSE — the ALLOW-LISTED
     # recorded residual (C15 review note 7 / OQ-C16-a). The owner ruling
     # 2026-12-14 narrowed the main-sync CALLER prod-only (no called fire
     # on dev leaves a child unmaterialized); the changes root keeps the
     # rider's WORK byte for the workflow's own dispatch arm (C25/D66).
     # The citation lives here, in the allow-list, per AC3.
    for role in ('dev', 'prod', 'dev,prod'):
        for jid, jd in sorted(cj.items()):
            expr = (jd or {}).get('if')
            if expr is None:
                continue
            ev = _role_true(str(expr), role)
            need(ev is not None, f'{fname}: job {jid} guard {expr!r} left the byte-roster mid-simulation (harness fault)')
            if ev:
                continue
            need(fname == 'build-charts.yaml' and str(expr) == PROD and role == 'dev',
                 f'{fname}: job {jid} would NOT materialize while the caller fired (ROLE={role!r}, guard {expr!r}) — the #433 poison: one '
                 'unmaterialized declared child and the wrapper waits forever. The ONLY allow-listed false is the charts PROD guard on the '
                 'pure-dev role (OQ-C16-a recorded residual, cited above)')

# main-sync side (C28 re-aim): the advance-marker comment region where the
# D49/D52 re-truth lived is GONE with the job — the close law now lives on
# the CALLEE side (the terminal + materialization fences above) and in the
# DECISIONS record, so no main-sync narration pin survives for it (the D49/
# #430/D52/#433/#434 tokens live on in the callee files and their suites).
# The push-argocd caller region keeps the dead-phrase sweep: the probe-answer
# and close-hypothesis vocabulary is dead wherever it stands, and the
# past-tense tense law rides this region now.
pa_c = re.search(r'(?m)^  push-argocd:\n((?:[ ]{4}#.*\n)*)', raw)
need(pa_c is not None, 'no raw push-argocd job-key + comment block — the pinned armed-caller region is the shape')
pa_region = pa_c.group(1)
need('queued P-1 probe' not in pa_region,
     'the dead "queued P-1 probe" sentence survives (D48 shipped the gate AHEAD of the probe; #433/#434 then waited the arms on unclosed wrappers live — the probe is ANSWERED, the P-1 token stays only in its answered-narration form, t9 owns the token)')
need(not re.search(r'(?i)first\s+(live\s+)?fan\s*(=|is)\s*the\s+observation', pa_region),
     'the push-argocd region still frames the first fan as the pending observation — dead vocabulary under D52 (C16 Task 5)')
for sent in re.split(r'(?<=[.!?])\s+', pa_region):
    need(not (re.search(r'(?i)(verified|observed|confirmed)[^.\n]{0,120}clos|clos[^.\n]{0,120}(verified|observed|confirmed)', sent)
              and '#433' not in sent and '#434' not in sent),
         f'push-argocd region makes a past-tense close claim without a #433/#434 citation: {sent!r} — forward close claims stay future-framed; past tense is reserved for the live-fire evidence (re-aimed MAJOR-1 tense law)')

# t9-adjacent sanity (no edit to the gates — the C19 freeze): every armed
# caller's needs-scoped arm must stay byte-frozen at its derived value, and
# push-argocd's re-truth sentence stays token-free (a7's domain, re-checked
# cheaply here as the cross-file tripwire).
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
for consumer in ('push-argocd', 'push-argocd-release', 'push-coder-templates'):
    job = jobs[consumer] or {}
    own = aslist(job.get('needs'))
    frozen = ('(!cancelled() && '
              + ' && '.join(f"(needs.{n}.result == 'success' || needs.{n}.result == 'skipped')" for n in own)
              + f') && ({GUARD_WORK})')
    need(str(job.get('if') or '') == frozen,
         f'{consumer}.if drifted off the C19 needs-scoped arm derived from its own needs list {own!r} — byte-frozen by AC5 (C19 moves the gate question, the C15/C16 close law and this chunk\'s comment-only edits touch nothing else)')
try:
    pa_raw = open(pa_path).read()
    need(not re.search(r'always\(|failure\(|cancelled\(|success\(', pa_raw),
         'push-argocd.yaml now carries a result-function token (t22/a7 domain — cross-file tripwire)')
except OSError:
    pass
PY
then
  fail "t23: see the t23 detail above"
fi
ok "t23: the close-fence law + the C16 materialization law — every callee reached through any of the three armed consumers' needs: (derived from the CALL edges; C28/D81 re-keyed the roster with the writer, the owner ruling 2026-12-05 adds the coder→containers edge, the owner correction 2026-12-11 adds the late-sync→both-builders edge) ends in an if-FREE terminal on the first-declared root; every callee job guard is the file's role byte, or the charts changes root on the 2026-12-08 graph-feed work byte (AC2 roster) with no event/set/per-vertex term, and the closure simulation (AC3) proves every declared child materializes on every firing role (the charts WRITE jobs' on-dev false is the cited OQ-C16-a allow-list); the advance-marker re-truth site retired WITH the job (the close law lives callee-side now), the push-argocd region keeps the dead-phrase sweep and the cited-evidence tense law; all three C19 arms stay byte-frozen at their derived values and push-argocd stays token-free (D49/D52/D54, AC2/AC3/AC5)"

# --- t25: the timeout blast-radius grid (C17 A3, AC4) --------------------------------
# Job-level timeout-minutes on every job of the three BUILDER files per the
# Task-3 table (p95×1.5 with a 10-min floor). main-sync's six rows are None:
# owner ruling 2026-12-08 — the schema's job one-of admits a uses: wrapper only
# as workflow-job, which declares no timeout-minutes (only job-factory does), so
# a wrapper wearing the key matches neither branch and the web editor rejects the
# whole file. The fan is bounded by the called workflows' own job caps.
# Step-level 3 lands on EXACTLY the ten output-free
# diag/leg-guard steps (C25 charts publish-tag leg guard joins). The seven output-producing steps NEVER carry a step
# timeout: forgejo/runner #1715 drops a timeout-killed step's GITHUB_OUTPUT
# writes — the C05 unresolved-literal class re-opened. Any step-level timeout
# outside the ten reddens (the lane-completes stay byte-inert, job-bounded
# only).
if ! python3 - "$WF" <<'PY'
import os, sys, yaml

fleet = os.path.dirname(os.path.abspath(sys.argv[1]))
TIME = {'main-sync.yaml': {'push-mirrors': None, 'build-containers': None, 'build-charts': None,
                           'push-coder-templates': None, 'push-argocd': None,
                           'push-argocd-release': None},  # None = MUST carry NONE (owner ruling 2026-12-08, workflow-job declares no timeout-minutes); C28: advance-marker retired with the job; the owner correction 2026-12-11 added the late sync caller's row
        'build-containers.yaml': {'detect-changes': 10, 'build-release': 60, 'build-pr': 60,
                                  'lane-complete': 10},  # AD-485 C01: both build lanes raised to 60
        'build-charts.yaml': {'changes': 10, 'build': 15, 'publish': 10,
                              'lane-complete': 10},
        'push-coder-template.yaml': {'detect-changes': 10, 'push': 30, 'lane-complete': 10}}
# The step-3s as (file, lowercased step name) -> count: five diag + four
# leg guards. The OWNER RULING 2026-12-05 credit fold deletes the charts
# publish-tag leg guard (the job died with the batch graph) — charts leg
# guards 2→1. The dict name NINE is kept as the historical label; its
# values are the nine (MEASURE-WINS re-pin rides the fold record).
NINE = {('build-containers.yaml', 'diag'): 3, ('build-containers.yaml', 'leg guard'): 2,
        ('build-charts.yaml', 'leg guard'): 1,
        ('push-coder-template.yaml', 'diag'): 2, ('push-coder-template.yaml', 'leg guard'): 1}
# The seven output-producing steps (never step-timeout-bearing, AC4). The
# C26 containers ledger step (the nmap= writer) joins this class but is NOT
# listed here by name — step names are dev's, the `nmap=` body token is the
# contract; its step-bound ban lives in the loop as a pattern check.
OUT = {('build-containers.yaml', 'resolve last-built marker'),
       ('build-containers.yaml', 'detect changed containers'),
       ('build-charts.yaml', 'resolve last-built marker'),
       ('build-charts.yaml', 'detect changed charts'),
       ('build-charts.yaml', 'bump changed charts and fast-forward main'),
       ('push-coder-template.yaml', 'resolve last-pushed marker'),
       ('push-coder-template.yaml', 'detect changed templates')}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t25: {msg}', file=sys.stderr)
        sys.exit(1)


step3 = {}
for fname, want_jobs in TIME.items():
    jobs = (yaml.safe_load(open(os.path.join(fleet, fname))) or {}).get('jobs') or {}
    need(set(jobs) == set(want_jobs),
         f'{fname}: job set {sorted(jobs)} != the timeout-grid set {sorted(want_jobs)} — the grid pins the 17-job map (C28 dropped advance-marker, the 2026-12-06 merged publisher collapsed the charts row 5→4, the owner correction 2026-12-11 grew the main-sync row 5→6); a job added or renamed must join the table first (C17 Task 3; C25 publish-tag)')
    for jn, want_to in want_jobs.items():
        got = jobs[jn].get('timeout-minutes')
        if want_to is None:
            need(got is None,
                 f'{fname}:{jn}: carries timeout-minutes {got!r} — a uses: wrapper validates as the schema\'s workflow-job branch, whose property set declares no timeout-minutes (only job-factory declares it), so the key makes the whole file schema-invalid and the web editor refuses it (owner ruling 2026-12-08). Bound the work on the called workflow\'s own jobs instead')
        else:
            need(got == want_to,
                 f'{fname}:{jn}: timeout-minutes is {got!r}, expected {want_to} (blast-radius sizing: build-pr and build-release 60 under AD-485 C01, which superseded the PR-lane freeze and the 2026-12-04 fail-early raise-as-needed legs that ran on runs 607/608/609, 10-min floor on non-build lanes)')
        for s in (jobs[jn].get('steps') or []):
            if 'timeout-minutes' not in s:
                continue
            nm = (s.get('name') or '').strip().lower()
            if 'nmap=' in str(s.get('run') or '') or 'forgejo-tag-state' in str(s.get('run') or ''):
                need(False,
                     f'{fname}:{jn}: the C26 ledger/mint step {s.get("name")!r} wears step-level timeout-minutes {s.get("timeout-minutes")!r} — the nmap writer is output-producing (#1715 drops a killed step\'s GITHUB_OUTPUT writes) and the mint is plain work; both are job-bounded only')
            need(s.get('timeout-minutes') == 3 and nm in ('diag', 'leg guard'),
                 f'{fname}:{jn}: step {s.get("name")!r} carries timeout-minutes {s.get("timeout-minutes")!r} — step-level bounds belong ONLY on the ten output-free diag/leg-guard steps (3 minutes)')
            need((fname, nm) not in OUT,
                 f'{fname}:{jn}: output-producing step {s.get("name")!r} wears a step timeout — #1715 drops a timeout-killed step\'s GITHUB_OUTPUT writes (the C05 unresolved-literal class); job-level bounds only here')
            step3[(fname, nm)] = step3.get((fname, nm), 0) + 1
need(step3 == NINE,
     f'step-level timeout map {step3} != the nine named diag/leg-guard steps {NINE} — exactly nine 3-minute steps fleet-wide (five diag: containers detect/release/pr + coder detect/push; four leg guards: containers release/pr, charts build [the publish-tag guard died with the job, owner ruling 2026-12-05], coder push)')
print('  (11 job timeouts on the three builder files + 9 step timeouts; main-sync\'s 6 call jobs carry none by schema law)')
PY
then
  fail "t25: see the t25 detail above"
fi
ok "t25: the timeout grid (C17 AC4; C25 charts row; C28 drops the marker writer's row; the credit fold's charts row {10,15,15,15,10}; the 2026-12-06 merged publisher takes the charts row to {10,15,15,10}, the same day's check-on-demand ruling to {10,15,10,10} — the 385 s blanket-heal wall the 15 covered is gone; owner ruling 2026-12-08 strips main-sync's five 90s) — every job of the three BUILDER workflows carries timeout-minutes EXACTLY per the Task-3 table (containers {10,60,60,10} with both build lanes at 60 under AD-485 C01 (2026-12-23 ruling, batched round 2026-12-24), superseding the fail-early ruling's raise-as-needed legs (2026-12-08: runs 607/608 died mid-upload at 600 s, run 609 spent the full 30 and died at 1800 s — the cold coder-workspace rebuild is a ~30 min WAN upload) and the PR-lane byte-frozen 30, charts {10,15,10,10} after bump/publish-tag died into the matrix cell, the two publishers merged into one, and the heal retired to check-on-demand, coder {10,30,10}), and main-sync's six call jobs carry NONE: the schema's job one-of admits a uses: wrapper only as workflow-job, which declares no timeout-minutes, so wearing the key invalidates the whole file in the web editor — the grid still names all six rows, precisely so a re-added timeout reddens; step-level 3 lands on exactly the nine output-free diag/leg-guard steps; zero step timeouts on the named output-producing steps, on the C26 nmap=/tag-state steps (pattern-banned, C26-D1/D4 — the credit step rides that pattern ban) or anywhere else (a timeout-kill is terminal, D52-safe — the wrapper still closes)"

# --- t26: the five uses: call jobs carry NO steps (C17-3, engine truth) --------------
# A called-workflow job has no step list of its own: adding one to a wrapper
# would silently never run, so this fences a dev "fix" that bolts steps onto
# a call job. C28/D81 deleted the last step-bearing job: NO job in the file
# carries steps (the pure-call shape, C28 AC1 — t13 counts the run blocks).
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
CALL = ('push-mirrors', 'build-containers', 'build-charts', 'push-coder-templates', 'push-argocd',
        'push-argocd-release')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t26: {msg}', file=sys.stderr)
        sys.exit(1)


for jn in CALL:
    job = jobs.get(jn) or {}
    need('uses' in job, f'{jn} is not a uses: call job — the roster moved (t14 owns the call shapes)')
    need(job.get('steps') is None,
         f'{jn} carries steps: — a called-workflow job has NO step list (engine truth, C17-3); the work lives in the callee, and steps added here never execute')
for name, job in jobs.items():
    need((job or {}).get('steps') is None,
         f'{name} carries steps: — post-C28/D81 main-sync has NO step-bearing job at all (the marker write was the last one; C28 AC1 pure-call orchestration). A called-workflow job has no step list either (engine truth, C17-3): steps added to a wrapper never execute')
PY
then
  fail "t26: see the t26 detail above"
fi
ok "t26: the six uses: call jobs of main-sync carry NO steps AND no job carries any (C28/D81 deleted the last step-bearing job — the file is pure call orchestration, C28 AC1; the sixth wrapper joined with the owner correction 2026-12-11) — steps bolted onto a wrapper would never run, and steps bolted anywhere else fight the C28 shape"

# --- t28: the gate-scope fence (C19 AC2/AC3 — the run #438 blast-radius law) -------
# The question C19 changed is the question this leg fences from a SECOND,
# independent code path: instead of rebuilding the expected arm from a clause
# builder (t3/t9/t15/t20/t23 all do that), it READS the accepted-result clauses
# out of the two gate strings with a regex and compares them against the needs
# lists parsed on their own, so a fold that fixes one code path and not the
# other reddens here rather than passing twice. It carries the rest of AC2/AC3
# too: zero run-wide or JSON helper tokens anywhere in the file (the sweep is
# prose-inclusive — the house dead-vocabulary law), !cancelled() exactly once
# per gated gate, the ROLE tails byte-equal, the parsed value equal to the raw
# line (a quoting change is a shape change), and the isolation property
# machine-checked file-wide: push-mirrors in no needs list and in no gate
# clause, which is what makes a red mirror leg visible-but-isolated by
# construction instead of by assertion (D15/D44(4)/D60). The roster is the
# armed callers themselves: push-argocd since C19, plus push-coder-templates
# since the owner ruling 2026-12-05, plus the LATE sync push-argocd-release
# since the owner correction 2026-12-11 — every check below derives from the
# job's own needs list, so each extra gate rides the same code path rather
# than needing a copy of it.
if ! python3 - "$WF" <<'PY'
import re
import sys
import yaml

path = sys.argv[1]
raw = open(path).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t28: {msg}', file=sys.stderr)
        sys.exit(1)


try:
    jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
except yaml.YAMLError as exc:
    need(False, f'{path} does not parse as YAML: {exc}')
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
GATED = ('push-argocd', 'push-argocd-release', 'push-coder-templates')  # the armed callers: the EARLY sync (C19, charts-only since the ruling 2026-12-11) + the LATE sync (owner correction of the same day) + the coder edge (2026-12-05)
# Fragment-joined (the retired t24 lane's precedent, pattern per D62/D65) so
# this suite never holds the banned call form either: AC3's sweep covers prose
# too, and dead vocabulary is a grep law, not a per-file courtesy.
for frag in ('fail' + 'ure(', 'alw' + 'ays('):
    need(raw.count(frag) == 0,
         f'the run-wide/helper token {frag!r} occurs {raw.count(frag)} time(s) in {path}, comments included — AC3: the law text names the mechanism in words, and a gate that reads the whole run is exactly the run #438 freeze (D60)')
need(raw.count('!cancelled()') == len(GATED),
     f'the file carries {raw.count("!cancelled()")} cancel-freeze reads, expected exactly {len(GATED)} — one per armed caller: push-argocd (C19/D60, charts-only since the owner ruling 2026-12-11), push-argocd-release (the owner correction of the same day, the two-builder LATE gate) and push-coder-templates (the owner ruling 2026-12-05 containers edge). The run-level cancel leg stays closed, the per-need clauses cover each need\'s own cancel; a cancel head on any other job is a resurrected gate of that name)')

CLAUSE = re.compile(r"\(needs\.([A-Za-z0-9_-]+)\.result == '([a-z]+)' \|\| needs\.\1\.result == '([a-z]+)'\)")
for name in GATED:
    job = jobs.get(name) or {}
    own = job.get('needs')
    own = [own] if isinstance(own, str) else (own or [])
    value = str(job.get('if') or '')
    need(f'needs.{name}.result' not in raw,
         f'{name} gates on itself — a self-clause can never be satisfied by a completed need')
    parts = re.fullmatch(r"\(!cancelled\(\) && (.*)\) && \((.*)\)", value)
    need(parts is not None,
         f'{name}.if is not the head + clauses + parenthesized-tail shape: {value!r}')
    need(parts.group(2) == GUARD_WORK,
         f'{name}.if ROLE tail is {parts.group(2)!r}, expected {GUARD_WORK!r} byte-equal (C19-D1: the shared half of the one law — which stage fires the release tail must not depend on the gate rewrite)')
    found = CLAUSE.findall(parts.group(1))
    need([hit[0] for hit in found] == own,
         f'{name}.if clauses read {[hit[0] for hit in found]} in that order, expected its own needs list {own!r} in needs order (a clause for a non-need is not a dependency and re-grows the coupling C19 deleted)')
    for need_name, first, second in found:
        need({first, second} == {'success', 'skipped'},
             f'the {need_name} clause of {name}.if accepts {{{first}, {second}}}, expected exactly success-or-skipped (C19-D2: positives only, so an empty or unknown result fails the clause and freezes the job)')
    need(value.count('.result') == 2 * len(own),
         f'{name}.if reads .result {value.count(".result")} time(s), expected {2 * len(own)} (exactly two per own-need — any other read is a context the fleet has not vetted)')
    for other in sorted(jobs):
        if other not in own:
            need(f'needs.{other}.result' not in value,
                 f'{name}.if names needs.{other}.result while {other} is not in its needs list {own!r} — run-wide poison re-grown under a needs-scoped spelling')
    for tok in ('fromJSON', 'toJson', 'always(', 'success(', 'fail' + 'ure('):
        need(tok not in value,
             f'{tok} entered {name}.if — the gate stays plain ORs over result values (C19-D3, the C16-3 if-context whitelist: bet only what the fleet has watched the engine evaluate)')
    need(f'if: {value}' in raw,
         f'the parsed {name}.if value is not the raw line in {path} — a quoting or folding change alters the bytes the engine evaluates (t9/t15/t23 pin them exactly)')
# The isolation property, file-wide: the mirror lane is in no needs list and in
# no gate clause, so no mirror outcome can reach the release tail again.
for name, job in jobs.items():
    needs = (job or {}).get('needs')
    needs = [needs] if isinstance(needs, str) else (needs or [])
    need('push-mirrors' not in needs,
         f'{name}.needs lists push-mirrors — the mirror fan became a gate (D15/D20/D43 say it never was one; C19 makes that true by construction)')
    need('push-mirrors' not in str((job or {}).get('if') or ''),
         f'{name}.if names push-mirrors — a gate clause on the mirror lane re-couples the red leg D60 isolated')
need('needs.push-mirrors' not in raw,
     'a needs.push-mirrors clause exists anywhere in the file — the release tail must never read the mirror lane\'s result')
print(f'  ({len(GATED)} gates needs-scoped and byte-exact, mirror lane in no needs list and no clause)')
PY
then
  fail "t28: see the t28 detail above"
fi
ok "t28: the gate-scope fence (C19 AC2/AC3, C28 single-gate re-key, the 2026-12-05 second armed caller, the 2026-12-11 third) — zero run-wide or always() helper tokens in main-sync.yaml (raw bytes, prose included), !cancelled() exactly once per armed caller (three: the EARLY push-argocd, the LATE push-argocd-release, push-coder-templates), and per gated gate a regex-read clause set equal to its own needs list in needs order with every clause accepting exactly success-or-skipped, exactly two .result reads per need, no clause naming a non-need or the gate itself, no fromJSON/toJson/always/success wrapper, the ROLE tail byte-equal to the work guard and the parsed value equal to the raw line; machine-checked file-wide, push-mirrors sits in no needs list and no gate clause — the red mirror leg of run #438 is visible-but-isolated by construction"

# --- t29: the push-coder-templates CALLER job, byte-pinned (owner ruling 2026-12-05) --
# The templates publish is the file's SECOND armed caller. The owner ruling is
# "coder template push is happening before containers have finished building.
# It should depend on those": the pushed coder templates reference the images
# build-containers publishes, so a template revision may never point at images
# the fan has not finished publishing. This leg is the t9 discipline for that
# edge — needs BYTE-PINNED (bare build-containers, the single-need form), if
# BYTE-EQUAL the C19 needs-scoped arm derived from it, no clause for a job the
# caller does not need, and the caller shape (uses/secrets/no-with/no-runs-on)
# it shares with the rest of the fan. The success-or-skipped half is the
# ruling's no-work case: a SKIPPED containers lane — the #426 shape the sync
# arm already tolerates — published nothing
# this push could outrun, so it releases the publish; a RED one may not have
# published the images a new revision would reference, so it holds it and the
# per-object templates ledger re-covers the lag next fan (the same self-heal
# D59's red-half rides on the release side). The narration pins keep the WHY
# citable in the file and fence the dead "no ordering" framing from returning.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

GUARD = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t29: {msg}', file=sys.stderr)
        sys.exit(1)


job = jobs.get('push-coder-templates')
need(isinstance(job, dict), 'no push-coder-templates job (the fan member cf-56 C04 added; the owner ruling 2026-12-05 armed it)')
uses = str(job.get('uses') or '')
need(re.fullmatch(r'\./(?:\./)?\.forgejo/workflows/push-coder-template\.yaml', uses),
     f'uses is {uses!r}, expected the same-repo path onto .forgejo/workflows/push-coder-template.yaml (t14 discipline: exact relative path, no owner/repo@ref, no URL)')
need(job.get('secrets') == 'inherit', f'secrets is {job.get("secrets")!r}, expected inherit (the CODER_URL var + CODER_SESSION_TOKEN secret resolve through the call hop, the repo > owner order)')
need(not job.get('with'), 'the caller passes with: inputs — D27 (ratified): no forwarding; the fan fire is today\'s detection')
need('runs-on' not in job, 'the wrapper carries runs-on — the LEGACY-INLINE TRAP (D31: the server declines expansion while the caller names a label)')
# The needs list, byte-pinned: exactly the containers builder, in the bare
# single-need form (push-argocd's two-need list is t9's).
need(job.get('needs') == 'build-containers',
     f'needs is {job.get("needs")!r}, expected exactly "build-containers" — owner ruling 2026-12-05: the templates push lands after the containers builder because the pushed templates reference the images that lane publishes. build-charts is NOT in the list (the chart release publishes no image a template references); push-mirrors never is (D15/D20); the coder lane must not grow a needs entry the ruling did not rule')
ifv = str(job.get('if') or '')
CLAUSE = "(needs.build-containers.result == 'success' || needs.build-containers.result == 'skipped')"
ARM = f'(!cancelled() && {CLAUSE}) && ({GUARD})'
need(ifv == ARM,
     f'push-coder-templates.if is {ifv!r}, expected the C19 needs-scoped arm byte-for-byte — the same law as push-argocd\'s, one clause per own-need (C19-D1/D2): a SKIPPED containers lane releases the publish (#426\'s no-work shape, the skip-tolerance half of the ruling), a FAILURE or CANCELLED one holds it (the images a new revision would reference may not be published), and the role guard rides byte-identical in its own parens (D46(4))')
need(f'if: {ARM}' in raw, 'the parsed push-coder-templates.if is not the raw line — a quoting or folding change alters the bytes the engine evaluates (t28 pin, same law)')
for other in sorted(jobs):
    if other != 'build-containers':
        need(f'needs.{other}.result' not in ifv,
             f'push-coder-templates.if gates on {other}, which is not its need — a non-need clause is the run-wide poison re-grown (C19-D1: referencing a job you do not need is not a dependency)')
need(ifv.count('.result') == 2, f'push-coder-templates.if reads .result {ifv.count(".result")} time(s), expected 2 (two per own-need, none elsewhere)')
# The narration: the WHY stays citable in the file, the dead framing stays dead.
region_m = re.search(r'(?m)^  push-coder-templates:\n((?:[ ]{4}#.*\n)*)', raw)
need(region_m is not None, 'no raw push-coder-templates job-key + comment block — the armed-caller region is the pinned shape')
region = region_m.group(1)
# Comment-stripped and whitespace-normalized for the phrase pins: these
# comments wrap by hand, and a sentence pin must survive a re-wrap (the token
# checks a re-flow cannot dodge are the ruling date and the reason's words).
flat = ' '.join(ln.lstrip().lstrip('#').strip() for ln in region.splitlines())
need('2026-12-05' in region,
     'the coder region does not cite its ruling date — the ordering edge is an owner ruling (2026-12-05), and the honest-deletion law requires the WHY to be citable in the file (t9\'s FINDING-1/P-1/D47 discipline)')
need('build-containers' in region and 'images' in region,
     'the coder region never names the edge and its reason (the templates reference the images build-containers publishes) — the edge without its reason is the phrase class the next reader re-litigates')
need('does not hold over an external-service publish' in flat,
     'the coder region lost the still-true half of its sentence: the templates publish stays OUT of push-argocd\'s needs — the fleet release does not hold over an external-service publish (D59). The ruling ordered the containers edge, not a fleet-wide one')
for dead in ('no ordering', 'ungated', 'runs alongside anything'):
    need(dead not in flat.lower(),
         f'the coder region still frames the fan call as {dead!r} — dead framing under the 2026-12-05 edge; the call forwards nothing but it does wait')
PY
then
  fail "t29: see the t29 detail above"
fi
ok "t29: the push-coder-templates CALLER byte-pinned (owner ruling 2026-12-05) — same-repo uses onto push-coder-template.yaml, secrets: inherit, no with:, no runs-on, needs BYTE-PINNED to the bare build-containers (the templates reference the images that lane publishes: build-charts and the mirror fan are not in the list), if BYTE-EQUAL the C19 needs-scoped arm derived from that one need (SKIPPED releases, FAILURE/CANCELLED holds, the GUARD_WORK tail byte-identical, two .result reads, no clause naming a non-need, parsed value equal to the raw line), and its region cites the ruling date and reason while keeping the still-true sentence that the fleet release does not hold over an external-service publish"

# --- t30: the LATE sync caller push-argocd-release, byte-pinned (owner correction 2026-12-11) --
# The fleet sync's SECOND armed caller. The owner correction is verbatim:
# "That's incorrect. #229 should call push-argocd twice. It should fix the
# flags like you outlined and add a call" — so the fan carries an EARLY sync
# (t9: chart release only) AND this LATE sync, gated on BOTH release builders
# with the ORIGINAL D43 two-need list byte-for-byte. The late fire is the
# converging second sweep: it re-fans the roster once the images are out, so
# image-tag moves the early fire could not see converge on the same fan. The
# double-fire is safe by construction (idempotent SHA-agnostic fan-out, 3
# passes per fire, per-target roster gating). This leg is the t9/t29 discipline
# for that caller: needs BYTE-PINNED (the two-need list, needs order), if
# BYTE-EQUAL the C19 needs-scoped arm derived from it (SKIPPED releases per
# FINDING-1, FAILURE/CANCELLED holds, run-wide read dead per D60), no clause
# for a non-need, and the shared caller shape (same-repo uses onto the ONE
# fleet-blind callee as the early sibling, secrets: inherit, no with:, no
# runs-on). The narration pins keep the WHY citable in the file: the ruling
# date, the image-coupling reason, and the double-fire safety sentence.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

GUARD = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t30: {msg}', file=sys.stderr)
        sys.exit(1)


job = jobs.get('push-argocd-release')
need(isinstance(job, dict), 'no push-argocd-release job (the owner correction 2026-12-11: "#229 should call push-argocd twice" — the second call is the file\'s LATE sync)')
uses = str(job.get('uses') or '')
need(re.fullmatch(r'\./(?:\./)?\.forgejo/workflows/push-argocd\.yaml', uses),
     f'uses is {uses!r}, expected the same-repo path onto .forgejo/workflows/push-argocd.yaml (the LATE call shares the ONE fleet-blind callee with the early sibling — a second sync workflow would fork the sync law; t14 discipline)')
need(job.get('secrets') == 'inherit', f'secrets is {job.get("secrets")!r}, expected inherit (the org-scoped pair TOKEN secrets resolve through the call hop, repo > owner — same law as the early caller)')
need(not job.get('with'), 'the caller passes with: inputs — D27 (ratified): no forwarding; the fan fire is today\'s detection')
need('runs-on' not in job, 'the wrapper carries runs-on — the LEGACY-INLINE TRAP (D31: the server declines expansion while the caller names a label)')
# The needs list: the ORIGINAL D43 two-builder list, byte-for-byte, needs
# order — the correction restored the full gate as the late edge.
need(job.get('needs') == ['build-containers', 'build-charts'],
     f'needs is {job.get("needs")!r}, expected exactly ["build-containers", "build-charts"] — the owner correction 2026-12-11 keeps the full two-builder gate on the LATE call (the converging sweep exists precisely to wait for the images); push-mirrors and push-coder-templates are NOT in the list (mirrors were never gates, D15/D20; the fleet does not hold over an external-service publish, D59)')
ifv = str(job.get('if') or '')


def clause(name):
    return f"(needs.{name}.result == 'success' || needs.{name}.result == 'skipped')"


ARM = ('(!cancelled() && ' + clause('build-containers') + ' && ' + clause('build-charts')
       + f') && ({GUARD})')
need(ifv == ARM,
     f'push-argocd-release.if is {ifv!r}, expected the C19 needs-scoped arm byte-for-byte derived from the two-need list in needs order — the shape the D43/C19 gate carried before the ruling, restored as the late edge: a legitimate no-work SKIP of either builder releases the converging sweep (FINDING-1/#426), FAILURE or CANCELLED of either holds it (that lane may not have released what the second pass converges onto), the role guard rides byte-identical in its own parens (D46(4)), and the run-wide read stays dead (D60/#438)')
need(f'if: {ARM}' in raw, 'the parsed push-argocd-release.if is not the raw line — a quoting or folding change alters the bytes the engine evaluates (t28 pin, same law)')
for other in sorted(jobs):
    if other not in ('build-containers', 'build-charts'):
        need(f'needs.{other}.result' not in ifv,
             f'push-argocd-release.if gates on {other}, which is not in its needs list — a non-need clause is the run-wide poison re-grown (C19-D1: referencing a job you do not need is not a dependency)')
need(ifv.count('.result') == 4, f'push-argocd-release.if reads .result {ifv.count(".result")} time(s), expected 4 (two per own-need, none elsewhere)')
# The two sync calls must differ ONLY in the gate (same callee, same class):
# the early arm is the charts clause alone (t9 pins it) — the pair is the
# two-call design, not a duplicated single gate.
early = str((jobs.get('push-argocd') or {}).get('if') or '')
need(early != ifv and early.count('.result') == 2,
     'the EARLY and LATE sync gates are not the ruled pair (t9 pins the early charts-only arm; identical arms would make the second call a duplicate, not a converging later sweep)')
# The narration: the WHY stays citable in the file, dated to the correction.
region_m = re.search(r'(?m)^  push-argocd-release:\n((?:[ ]{4}#.*\n)*)', raw)
need(region_m is not None, 'no raw push-argocd-release job-key + comment block — the armed-caller region is the pinned shape')
region = region_m.group(1)
flat = ' '.join(ln.lstrip().lstrip('#').strip() for ln in region.splitlines())
need('2026-12-11' in region,
     'the late-sync region does not cite its ruling date — the second call is an owner correction (2026-12-11), and the honest-deletion law requires the WHY to be citable in the file')
need('image' in flat and ('converg' in flat or 'second' in flat),
     'the late-sync region never names the edge and its reason (the late fire waits for the images to converge the roster on a second sweep) — the edge without its reason is the phrase class the next reader re-litigates')
need('idempotent' in flat or 'SHA-agnostic' in flat,
     'the late-sync region lost the double-fire safety sentence (the fan-out is SHA-agnostic and idempotent with 3 passes per fire, so the second call is a converging sweep, not a collision)')
PY
then
  fail "t30: see the t30 detail above"
fi
ok "t30: the LATE sync caller push-argocd-release byte-pinned (owner correction 2026-12-11, verbatim: '#229 should call push-argocd twice') — same-repo uses onto the ONE push-argocd.yaml callee shared with the early caller, secrets: inherit, no with:, no runs-on, needs BYTE-PINNED to the original D43 list [build-containers, build-charts] in needs order, if BYTE-EQUAL the C19 needs-scoped arm derived from it (SKIPPED releases per FINDING-1, FAILURE/CANCELLED holds, four .result reads, no clause naming a non-need, parsed value equal to the raw line), the early and late arms provably DIFFERENT (a duplicate gate would make the second call a dupe, not the converging sweep), and its region cites the ruling date, the image-coupling reason and the idempotent double-fire safety sentence"

printf 'PASS: forgejo-main-sync checks (%d ok)\n' "$checks"
