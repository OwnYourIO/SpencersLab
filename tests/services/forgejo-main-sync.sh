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
# 19 jobs + step-level 3 on exactly the nine output-free diag/leg-guard
# steps) and t26 (the five uses: call jobs carry no steps). C18 (owner ruling
# 2026-12-02: "create a separate workflow that accepts input") REMOVED those
# 14 in-lane toggles: t24 now pins the replacement dispatch-only
# set-dind-debug.yaml lane and sweeps the fleet for zero toggle strings, t27
# covers that file's timeout shape, t13 is back to one run block, and the t10
# curl ban is whole again (no socket-call exception). C17-A3 stands: the grid
# t25 pins is unchanged, as is the chart-side dind pin (outside this suite).
# C19 (D60, evidence run #438) re-aimed the two gated caller gates: on Forgejo
# 15.0.10 a job-level run-wide failure read lets ANY unrelated red job freeze
# the release tail, so both gates are NEEDS-SCOPED — one success-or-skipped
# clause per entry of the job's own needs list. t3/t9/t15/t17/t20/t23 pin that
# shape DERIVED per caller (C19-D1: one gate law by shape, not by bytes, the
# two needs lists differing) and t28 fences the gate scope from a second,
# independent code path (AC2).
#
# Static except the t24 exec sub-leg (C21): that leg runs the lane's EXTRACTED
# curl bytes against a local AF_UNIX stub daemon with the workspace curl —
# socket-local, no network egress. Everything else is purely static: no
# network, no runner; bash reads the file, python3 parses it per leg.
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
need(push.get('branches') == ['main'],
     f'push.branches is {push.get("branches")!r}, expected exactly [main]')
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
ok "t2: on: carries exactly push.branches == [main] plus an input-free workflow_dispatch — no select, no forwarding surface (D27/D30: main-sync is the input-free fan entry)"

# --- t3: jobs + the guard classes (C19: six jobs, four guard forms) ---------------
# The class model after D43/D47/C19: the three plain WORK jobs — the called
# builders — fire when the instance carries prod OR dev; the TWO gated callers
# (advance-marker, push-argocd) carry the C19 needs-scoped arm — !cancelled(),
# then one success-or-skipped clause per entry of the job's OWN needs list,
# then the role guard byte-identical inside its own parens. The needs list IS
# the gate because the run-wide failure verdict on this Forgejo reads every
# job: run #438 froze the release tail behind a red mirror leg with every need
# green (D60). C19-D1 re-truths D47's one law from byte-equality to
# shape-equality — the clause set is a function of each caller's own needs
# list, so the two expressions differ exactly as the two lists differ. The
# PUSH class is the ONE member push-mirrors, prod-only (D14: only prod pushes
# out — D44(2): push-gh's guard was the identical shape, so dev-role behavior
# is unchanged). C06's inline jobs, the sync-fanout caller name and push-gh
# itself (D43) are all GONE names. The byte-exact shapes are pinned so a gated
# caller reverting to the plain guard (the cascade that froze the belt —
# FINDING-1) or to the run-wide read (D60), a clause naming a job the caller
# does not need, a resurrected push-gh, or any foreign idiom reddens.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t3: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(jobs, dict), 'no jobs: mapping')
JOBS_WORK = {'build-containers', 'build-charts', 'push-coder-templates', 'advance-marker', 'push-argocd'}
JOBS_PUSH = {'push-mirrors'}
JOBS = JOBS_WORK | JOBS_PUSH
need(set(jobs) == JOBS,
     f'jobs keys are {sorted(jobs)}, expected exactly {sorted(JOBS)} (C12 AC1: the six-job shape — D43 deleted push-gh wholesale, its twin push joins the mirror fan\'s destinations; an eighth job, a missing one, or a resurrected push-gh means an unpinned orchestration surface)')
for gone in ('sync-fanout', 'push-dev-upstream', 'push-proxy-backup', 'push-gh'):
    need(gone not in jobs,
         f'the retired {gone} job survives — C07 moved the first three and D43 deletes push-gh (the GitHub twin is a MIRROR_PUSH_GITHUB_* destination now, never a job)')
# AC1: the name dies FILE-WIDE, prose included — the honest re-truth tells
# the story around D43 without resurrecting the job name.
need('push-gh' not in raw,
     'the string push-gh survives anywhere in the file (prose included) — D43 deleted the job; a narrating comment may cite the RULING, never the job name (AC1/AC2)')
need('hook-relay' not in raw,
     'the retired hook-relay name survives in the file — no relay-era identifier may linger')
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
GUARD_PUSH = "contains(vars.ROLE, 'prod')"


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
    if name in ('advance-marker', 'push-argocd'):
        want = needs_scoped_arm(needs_of(name))
    elif name in JOBS_WORK:
        want = GUARD_WORK
    else:
        want = GUARD_PUSH
    need(got == want,
         f"{name}.if is {got!r}, expected {want!r} (byte-exact class shape — the two gated callers carry the C19 needs-scoped arm DERIVED from this job's own needs list, so a clause for a job the caller does not need, a dropped clause, a result value outside the accepted pair, or a reverted run-wide read all redden here (D60/#438; the needs lists themselves are byte-pinned by t9/t15 and the derived bytes re-pinned by t20/t23). The tail IS GUARD_WORK byte-identical (D46/D47: the plain guard's cascade froze the belt on legitimate no-work skips — FINDING-1); a work job regaining the bare guard, a push job gaining the dev term, or an equality form reddens this leg too; D44(2): the surviving push member keeps push-gh's exact class)")
# C19-D1: the one gate law is SHAPE-equality, never byte-equality — the two
# needs lists differ (3 vs 2), so identical bytes can only mean a clause that
# names a job its caller does not need.
need(str((jobs.get('advance-marker') or {}).get('if') or '') != str((jobs.get('push-argocd') or {}).get('if') or ''),
     "the two gated callers' if: expressions are byte-equal — C19-D1: a needs-scoped gate is a function of the job's own needs list and the lists differ, so equality means one caller gates on a job it does not need (push-coder-templates re-entering the fleet gate, or the marker gate missing a clause)")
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
ok "t3: exactly six jobs — the three plain WORK jobs byte-guarded contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev'), the TWO gated callers byte-guarded the C19 needs-scoped arm DERIVED from each caller's own needs list (a success-or-skipped clause per need in needs order, headed by !cancelled(), tailed by GUARD_WORK byte-identical — the needs list IS the gate because the run-wide failure verdict on this Forgejo reads every job, D60/run #438; C19-D1: one law by shape, so the two expressions differ exactly as their needs lists do), the ONE push job push-mirrors byte-guarded contains(vars.ROLE, 'prod') (D14); the sync-fanout/push-dev-upstream/push-proxy-backup/push-gh names are GONE file-wide; no hook-relay residue, no equality-form guard, no ROLE == null widening, no server_url"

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
# matrix (bare and qualified forms, prose included). D44(6) scope law:
# the KEYS themselves stay alive repo-wide — build-charts (GitHub Releases)
# and build-containers still consume them; only main-sync's USE died, and
# this ban is main-sync-file-scoped (the notes' §7 carries the
# DO-NOT-DELETE truth as its own pin, in forgejo-push-mirrors.sh p7). The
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
# keys are NOT deleted instance-side (D44(6): build-charts +
# build-containers consume them); this ban is file-scoped to main-sync.
for key in ('vars.PUSH_URL_GH', 'secrets.PUSH_TOKEN_GH', 'PUSH_URL_GH', 'PUSH_TOKEN_GH'):
    n = count(key)
    need(n == 0, f'the GitHub placement {key} occurs {n} time(s) in main-sync.yaml — D43 deleted the push-gh job that wired it; the GitHub twin now rides the mirror fan\'s MIRROR_PUSH_GITHUB_* triple (the instance keys stay alive for the chart/container lanes — D44(6) — but THIS file names nothing push-shaped)')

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
# C12 (D43/D44(9)) header truths: the job-count sentence re-counts to SIX
# and the push-class sentence names ONE pusher carrying the github twin.
need(re.search(r'(?i)five of the six', hb), 'the header still counts the jobs past D43 — Task 1: "five of the seven CALL jobs" re-truths to five of the SIX (D44(9) job-count law)')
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
ok "t5: main-sync wires NO push credentials — the GitHub pair pin INVERTED (vars./secrets. and bare PUSH_URL_GH/PUSH_TOKEN_GH zero in THIS file, keys staying alive for the chart/container lanes per D44(6)); ZERO occurrences (qualified AND bare, prose included) of the retired placements, the C10 dead joined-blob spellings, the push-gh name, the dead ARGOCD_SYNC_TOKENS blob, and any per-key vars./secrets.MIRROR_PUSH_* reference; the stale two-push-jobs/GitHub-pair-wired/mirrors-main sentences are re-truthed, the header counts five-of-six jobs, names the github twin, keeps the MIRROR_PUSH_<NAME>_* family pointer + notes path and the <CAT> pair-family pointer (R7); no vars twin, no ARGOCD_HOOK_* residue; no URL literal, no reserved-prefix key, no automatic-token push"

# --- t6: failure semantics (every run block in both jobs) -----------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
runs = [(jn, s['run']) for jn, job in jobs.items()
        for s in (job or {}).get('steps', [])
        if isinstance(s, dict) and 'run' in s]

if not runs:
    print('FAIL: t6: no run: blocks found', file=sys.stderr)
    sys.exit(1)
for jn, r in runs:
    if not (isinstance(r, str) and r.lstrip().startswith('set -euo pipefail')):
        print(f'FAIL: t6: {jn} run block does not begin with set -euo pipefail', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t6: see the t6 detail above"
fi
ok "t6: every run block in every job begins with set -euo pipefail"

# --- t7: runner labels (C12 recount: ONE inline job) -----------------------------
# D43 deletes push-gh, the last steps-bearing job outside advance-marker:
# the inline carrier set shrinks to {advance-marker}. The pin names the set
# so a resurrected inline push job reddens here, not silently green.
if ! python3 - "$WF" <<'PY'
import sys, yaml

LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}

inline = {name for name, job in jobs.items() if job and 'uses' not in job}
if inline != {'advance-marker'}:
    print(f'FAIL: t7: inline (steps-bearing) jobs are {sorted(inline)}, expected exactly [advance-marker] — D43 deleted push-gh; any new inline job must be pinned where its law lives, not slip past the label sweep', file=sys.stderr)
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
ok "t7: exactly ONE inline job post-D43 (advance-marker) and it runs on an advertised lab runner label; the five called wrappers are exempt here because D31 bans their runs-on — the label law lives in the callee files (t14 cross-checks the shapes)"

# --- t8: zero push surface in main-sync (C12: the push-gh exemption DIES) --------
# The per-destination backup jobs moved out at D18/D20 (their hygiene lives
# in forgejo-push-mirrors.sh p4/p8 + forgejo-push-argocd.sh a4..a7); D43
# deleted the LAST push job here, so the exemptions retire: NO git push
# outside the advance-marker's same-repo marker write, NO x-access-token
# composition anywhere in the file, NO HEAD:refs/heads/main. (The marker
# push + its refs/heads/main FETCH live inside the advance-marker body —
# an OFF-LIMITS cmp-fenced region, and t15/t16 pin it byte-true — so the
# bans are scoped per job, not naive file-wide greps: a literal sweep
# would fight the fenced region. The composition's sole home is
# scripts/mirror-push.sh; its own refs/heads/main LITERAL ban is the
# sibling leg in forgejo-push-mirrors.sh p4, unchanged.)
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
if 'backup-proxy' in raw:
    print('FAIL: t8: backup-proxy appears in the workflow (retired from the active design)', file=sys.stderr)
    sys.exit(1)
if re.search(r'git\s+merge(?!-base)', raw):
    # merge-base --is-ancestor is the C14/C15 marker-tolerance CLASSIFY (a
    # read); merge as a WRITE verb stays banned (plain-push monotonicity).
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
    if 'git push' in dump and name != 'advance-marker':
        print(f'FAIL: t8: {name} carries a git push — the push class left this file entirely (D43); the advance-marker same-repo marker write is the one fenced exception and it wears no PAT', file=sys.stderr)
        sys.exit(1)
    if name != 'advance-marker' and 'refs/heads/main' in dump:
        print(f'FAIL: t8: {name} references refs/heads/main — after D43 the main-ref surface belongs solely to the advance-marker region (fetch + marker law, cmp-fenced)', file=sys.stderr)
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
ok "t8: main-sync pushes NOTHING external — zero x-access-token compositions, zero HEAD:refs/heads/main and zero git push outside the cmp-fenced advance-marker write (the push-gh exemption died with the job, D43); main:main and upstream-push bans stand; push-mirrors is not a gate and carries no needs; merge-as-write stays dead — the composition and its own :main literal ban live in forgejo-push-mirrors.sh"

# --- t9: the push-argocd CALLER job, byte-pinned (C19 needs-scoped arm) -----------
# The steps this leg used to pin moved whole into push-argocd.yaml (the
# a4..a7 legs there are their new home). What lives here is the CALLER
# contract: needs BYTE-EQUAL the D43 gate list ([build-containers,
# build-charts] — mirrors and coder out, the dropped gate must not be
# re-grown) and if BYTE-EQUAL the C19 needs-scoped arm derived from that list.
# Why needs-scoped (D60, run #438): the run-wide failure read the previous arm
# asked is answered with the whole run on this Forgejo, so one unrelated red
# job — the mirror fan on an expired PAT — left this job Blocked with both
# builds green. The success-or-skipped clause per need keeps C14b's semantics
# byte-for-byte in EFFECT (the legitimate SKIP releases the sync, FINDING-1;
# FAILURE/CANCELLED still freeze it, D59's builder-wait), and the isolation
# D15/D44(4) always claimed becomes true by construction. The narration must
# still name the evidence (FINDING-1/#426/P-1/D47) and shed the dead phrases.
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
need(job.get('needs') == ['build-containers', 'build-charts'],
     f'needs is {job.get("needs")!r}, expected exactly ["build-containers", "build-charts"] — D43 verbatim: "Drop the gate entirely"; the GitHub-ordering leg of D59 is RETIRED with push-gh, the BUILDER-WAIT half stands (owner verbatim: sync waits until it BUILDS successfully); push-mirrors is NOT in the list (a dropped gate must not be re-grown through the fan; mirrors were never gates, D15/D20); push-coder-templates stays out — the fleet does not hold over an external-service publish')
ifv = str(job.get('if') or '')
GATE_NEEDS = ['build-containers', 'build-charts']  # the D43 list, byte-pinned above


def clause(name):
    return f"(needs.{name}.result == 'success' || needs.{name}.result == 'skipped')"


# Derived from THIS caller's own needs list (C19-D1: the clause set is a
# function of the needs:, and the list above is byte-pinned, so the derivation
# is the caller law, not a restatement of the file).
ARM_C19 = '(!cancelled() && ' + ' && '.join(clause(n) for n in GATE_NEEDS) + f') && ({GUARD})'
need(ifv == ARM_C19,
     f'push-argocd.if is {ifv!r}, expected the C19 needs-scoped arm byte-for-byte — D60/run #438: this job landed Blocked on a red mirror leg with both builds green, because the arm asked the run-wide failure question. The needs-scoped read keeps the C14b semantics exactly (fold evidence #426: green chart release + SKIPPED containers wrapper must still RUN the sync — FINDING-1 fleet-side; a FAILURE or CANCELLED builder still freezes it, D59\'s builder-wait surviving in effect, the storm not re-grown), and P-1 stays the answered platform proof')
for req in ('!cancelled()', clause('build-containers'), clause('build-charts'), GUARD):
    need(req in ifv,
         f'the caller arm lost the {req!r} component — the gate is ONE law: cancel-freeze head, one accepted-result clause per own-need, role-guard parenthesized tail (D46(4)/C19-D1); any partial arm is a drift the dual byte-pin (t3/t20) reddens on')
need(ifv != str((jobs.get('advance-marker') or {}).get('if') or ''),
     'push-argocd.if is byte-equal to advance-marker.if — C19-D1 re-truths D47 one law to SHAPE-equality: push-mirrors stays out of this gate (mirrors were never gates, D15/D20) and push-coder-templates stays out (the fleet does not hold over an external-service publish), so the two clause sets, and therefore the two byte strings, differ by exactly that clause')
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
ok "t9: push-argocd is a call job — exact same-repo uses onto push-argocd.yaml, secrets: inherit, needs BYTE-EQUAL [build-containers, build-charts] (D43 list stands — symmetry must not re-grow the dropped gate), if BYTE-EQUAL the C19 needs-scoped arm (!cancelled() && per-need success-or-skipped clauses) && (GUARD_WORK) derived from that list with all four components, NOT byte-equal to advance-marker's (C19-D1: one law by shape — push-mirrors and push-coder-templates both stay out of this gate; D60/run #438 is why the run-wide read died), no with:, no runs-on (D31); the dead plain-needs/doctrine phrases are swept and FINDING-1/P-1/D47 name the re-truth; the step pins live in forgejo-push-argocd.sh"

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
        ('curl', 'a curl invocation survives in the fan file — the transport-era ban is whole again at C18: the C17 dind toggle was the only sanctioned socket call and it is gone (the loglevel lever now lives in set-dind-debug.yaml, t24), and this file runs no HTTP client'),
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
ok "t10: zero HMAC/header/crypto/payload/relay-key/hook-relay literals, ZERO curl anywhere in the file (the C17 dind-toggle exception retired with the toggle at C18 — the dind loglevel lever is set-dind-debug.yaml's alone, t24), the dead ARGOCD_SYNC_TOKENS / cat:token shapes, and zero concrete pair names anywhere — the transport layer AND the superseded blob grammar AND any fleet enumeration stay gone from the file (C06 AC2 + C13 AC2 belt; C18 re-strengthens the curl ban)"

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

# C12 (D43): push-gh carried TWO of the three run steps; the deletion left
# advance-marker as the file's ONLY steps-bearing job. C17 (A2) had added the
# dind debug toggle as its steps[0]; C18 removed that block again, so the
# file's run-block count is ONE (the marker write). A resurrected inline job
# would raise it (t7 names the set); a lost marker write lowers it to zero.
if len(runs) != 1:
    print(f'FAIL: t13: {len(runs)} run blocks in main-sync, expected exactly 1 post-C18 (advance-marker\'s marker write — push-gh\'s diag+push pair died with the job at D43 and the C17 toggle block was removed at C18)', file=sys.stderr)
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
ok "t13: main-sync carries EXACTLY one run block post-C18 (advance-marker's marker write — push-gh's diag+push pair died with the job at D43, the C17 dind toggle block was removed at C18) and it is syntactically valid bash (the fanout/roster cross-artifact legs live in forgejo-push-argocd.sh a8)"

# --- t14: the FIVE CALLED jobs, byte-pinned + the D31 runs-on ban -----------------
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
                   ('push-coder-templates', 'coder-template-push.yaml'),
                   ('push-mirrors', 'push-mirrors.yaml'), ('push-argocd', 'push-argocd.yaml')):
    job = jobs.get(jn)
    need(isinstance(job, dict), f'no {jn} job — main-sync does not yet call it (C07: the fan is five called workflows; authored-red until the orchestration lands)')
    uses = str(job.get('uses') or '')
    need(re.fullmatch(r'\./(?:\./)?\.forgejo/workflows/' + re.escape(target), uses),
         f'{jn}.uses is {uses!r}, expected the same-repo relative path onto .forgejo/workflows/{target} (exact, no owner/repo@ref form, no URL)')
    need(job.get('secrets') == 'inherit', f'{jn}.secrets is {job.get("secrets")!r}, expected inherit (the called workflows read their own vault keys through the caller)')
    need(not job.get('with'), f'{jn} carries with: inputs — D27/D29(d): the no-with call shape is PERMANENT and uniform over all five; a called workflow\'s select reaches it ONLY via its own dispatch; every fan fire runs today\'s behavior')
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
ok "t14: five uniform called jobs (build-containers, build-charts, push-coder-templates, push-mirrors, push-argocd) — exact same-repo uses: paths, secrets: inherit, NO with: (D27 permanent), and NO runs-on on any uses: job (D31 expansion; the three existing wrappers flip in this chunk; RED now on those three by design — the legacy-inline trap)"

# --- t15: the AGGREGATE advance-marker job, byte-pinned (C15 §B/§D + C04; C19 arm) --
# Single writer gated on the THREE builders (the needs LIST is unchanged —
# D54 single writer, D45's rejected list honored) and the if: is the C19
# needs-scoped arm derived from that list in needs order: the freeze is
# PER-NEED now — a need that is neither success nor skipped blocks the job —
# which keeps D46(5)'s inverted doctrine (FINDING-1 as the evidence) without
# the run-wide read that froze run #438's tail behind an unrelated red leg.
# Target = build-charts's bump_sha else the event sha (bump-commit endpoint
# law, D53), plain push + C14's ancestor tolerance, fetch-depth 0, no
# PAT/force.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
adv = jobs.get('advance-marker')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t15: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(adv, dict), 'no advance-marker job — the aggregate writer is C15 §B (authored-red until it lands)')
needs = adv.get('needs')
needs = [needs] if isinstance(needs, str) else (needs or [])
need(needs == ['build-containers', 'build-charts', 'push-coder-templates'],
     f'advance-marker.needs is {needs!r}, expected exactly the three called builders IN THIS ORDER — one red builder skips the advance, the marker stays put, the next fire re-covers (D54 aggregate rule; the OQ10 fan member joins the gate: a red coder leg holds the shared marker). The ORDER is law as well: the C19 gate writes its clauses in needs order, so a reordered list with reordered clauses would otherwise slide through the derived byte-pin')
# The C19 arm DERIVED from the list pinned above (C19-D1/D2/D4): the freeze is
# per-need — a need outside its accepted set blocks the job — never a run-wide
# read (D60: run #438 froze this writer behind a red mirror leg, every need green).
ARM_C19 = ('(!cancelled() && '
           + ' && '.join(f"(needs.{n}.result == 'success' || needs.{n}.result == 'skipped')" for n in needs)
           + ") && (contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev'))")
need(adv.get('if') == ARM_C19,
     f'advance-marker.if is {adv.get("if")!r}, expected the C19 needs-scoped arm byte-for-byte — the freeze is PER-NEED now: a need that is neither success nor skipped blocks the job (so a failed or cancelled builder still holds the marker and the next fan re-covers, D54\'s red-half intact), while a legitimate no-work SKIP releases it (D46(5)\'s inverted doctrine, FINDING-1: ci/last-built stuck at 7a3aa3e30 behind SKIPPED wrapper lanes, runs #426/#427, the calendar-walk bump storm). The run-wide read this replaces answered for the WHOLE run, which is why run #438 blocked this writer with all three needs green (D60). ANY drift — a dropped !cancelled(), a clause for a job outside the needs list, the guard unparenthesized, a reverted plain if — reddens this byte-pin')
checkouts = [s for s in adv.get('steps') or [] if isinstance(s, dict) and str(s.get('uses', '')).startswith('actions/checkout@')]
need(checkouts, 'advance-marker has no checkout — the push needs the repository')
w = checkouts[0].get('with') or {}
need(type(w.get('fetch-depth')) is int and w.get('fetch-depth') == 0,
     f'advance checkout fetch-depth is {w.get("fetch-depth")!r}, expected the integer 0 (the tolerance classify needs the common history)')
body = '\n'.join(str(s.get('run', '')) for s in adv.get('steps') or [] if isinstance(s, dict) and 'run' in s)
need(re.search(r"RAW='[^']*\$\{\{\s*needs\.build-charts\.outputs\.bump_sha\s*\}\}'", body),
     f'no single-quoted RAW= capture of needs.build-charts.outputs.bump_sha in the advance body — the D54 endpoint decision (bump commit if this range minted one, else the event sha; the C05 F3 sanitizer, full contract at t19) is absent (C15 §B; D53: an event-sha-only endpoint would re-enter B1 forever, a bump-sha-only chain strands no-chart fires)')
push_stmts = [ln.split('#', 1)[0].strip() for ln in body.splitlines()
              if re.search(r'git\s+push', ln) and not ln.strip().startswith('#')]
need(push_stmts, 'no executable git push in advance-marker')
for stmt in push_stmts:
    need(re.search(r'\$\{?TARGET\}?:"?refs/heads/ci/last-built', stmt),
         f'the advance push {stmt!r} does not push $TARGET onto refs/heads/ci/last-built (byte-shape per C15 §B)')
    need(not re.search(r'--force|-f(\s|$)|force-with-lease|\+', stmt),
         f'the advance push {stmt!r} wears a force form — the plain push stays, the refusal is a classify (C14 tolerance law travels with the job)')
need('merge-base --is-ancestor' in body and 'already advanced' in body and re.search(r'diverge', body, re.I),
     'the C14 ancestor tolerance (fetch + merge-base classify: skip-green info vs divergence-red) did not move into this job — the shared branch needs it against the sibling builders')
blob = yaml.dump(adv)
need(not re.search(r'secrets\.|PUSH_TOKEN|FORGE_PUSH', blob),
     'the advance references a PAT/secret — the marker push rides the checkout same-repo credential (the header law moved homes with the job)')
PY
then
  fail "t15: see the t15 detail above"
fi
ok "t15: advance-marker needs all three builders IN needs order (list UNCHANGED — D54/D45 honored, and the order is what the C19 clause sequence is derived from) and carries the C19 needs-scoped arm byte-pinned (per-need success-or-skipped clauses — the freeze is per-need, so a failed or cancelled builder still holds the marker and a no-work SKIP releases it; D60/run #438 is why the run-wide read died), full-depth checkout, the RAW-captured bump_sha endpoint decision (C05 re-aim; full sanitizer contract at t19), plain push of the \$TARGET endpoint onto ci/last-built with the ancestor tolerance body, no force, no secret (C15 §B + C04 OQ10 + D46/D48/C19, AC4/AC5; executed next)"

# --- t16: EXECUTED aggregate-advance battery on a scratch bare remote ------------
# The advance-exec half of the old containers t17 migrates here (C15 §D):
# create / up-to-date / ancestor-ahead skip-green / non-ancestor divergence
# RED, both target-fallback forms proven (explicit bump_sha value AND the
# empty-value + GITHUB_SHA chain).
ADVANCE_CASES() {
  local sdir="$1"
  if ! python3 - "$WF" "$sdir/advance-explicit.sh" "$sdir/advance-fallback.sh" <<'PY'
import re, sys, yaml

wf, exp_out, fb_out = sys.argv[1:4]
jobs = (yaml.safe_load(open(wf)) or {}).get('jobs') or {}
adv = (jobs.get('advance-marker') or {}).get('steps') or []
runs = [str(s.get('run', '')) for s in adv if isinstance(s, dict) and 'run' in s]
if not runs:
    print('FAIL: t16: the advance-marker job carries no run step to stage (authored-red until C15 lands it)', file=sys.stderr)
    sys.exit(1)
body = '\n'.join(runs)


def stage(bump_value):
    # The injection values are BARE (no extra quoting): pre-port they land
    # in a bare TARGET= assignment, post-port (the C05 F3 sanitizer) inside
    # the single-quoted RAW='...' capture — a quoted value would land its
    # quote characters inside the capture and the 40-hex arm would
    # loud-red the explicit arms (the 2-line-chain-era staging artifact).
    b = re.sub(r'\$\{\{[^}]*outputs\.bump_sha[^}]*\}\}', bump_value, body)
    # Everything else interpolates informational values (the diag ROLE
    # echo): emptying it keeps the script runnable and cannot hide a
    # functional input (t15 owns the target-chain shapes).
    return re.sub(r'\$\{\{[^}]*\}\}', '""', b)


body_e = stage('@BUMP@')
body_f = stage('')
if '@BUMP@' not in body_e:
    print('FAIL: t16: the advance body never reads needs.build-charts.outputs.bump_sha (t15 owns the shape; staging found nothing to inject)', file=sys.stderr)
    sys.exit(1)
if '${{' in body_e or '${{' in body_f:
    print('FAIL: t16: staging left an unnormalized interpolation', file=sys.stderr)
    sys.exit(1)
open(exp_out, 'w').write(body_e + '\n')
open(fb_out, 'w').write(body_f + '\n')
PY
  then
    return 1
  fi
}

leg_t16() {
  local sdir
  sdir=$(mktemp -d /tmp/opencode/forgejo-main-sync-t16.XXXXXX) \
    || { printf 'FAIL: t16: harness could not stage the scratch dir\n' >&2; return 1; }
  ADVANCE_CASES "$sdir" || { printf 'FAIL: t16: could not stage the advance body from %s\n' "$WF" >&2; return 1; }
  local R="$sdir/remote.git" W="$sdir/work" W2="$sdir/work2"
  git init -q --bare "$R" >/dev/null 2>&1 || { printf 'FAIL: t16: harness could not init the bare remote\n' >&2; return 1; }
  git clone -q "$R" "$W" 2>/dev/null || { printf 'FAIL: t16: harness could not clone the empty remote\n' >&2; return 1; }
  git -C "$W" config user.email test@example.invalid && git -C "$W" config user.name test || return 1
  echo a > "$W/a.txt" && git -C "$W" add -A && git -C "$W" commit -qm a \
    && git -C "$W" push -q origin HEAD:refs/heads/main || { printf 'FAIL: t16: harness could not seed main\n' >&2; return 1; }
  local H1 H2 rc; H1=$(git -C "$W" rev-parse HEAD) || return 1
  local MARK
  mark() { git -C "$R" rev-parse --verify -q refs/heads/ci/last-built; }

  # x1 create (explicit bump_sha value, no marker yet)
  sed "s/@BUMP@/$H1/" "$sdir/advance-explicit.sh" > "$sdir/x1.sh"
  rc=0; ( cd "$W" && env GITHUB_OUTPUT="$sdir/out" GITHUB_SHA="$H1" bash "$sdir/x1.sh" ) >"$sdir/x1.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t16: the first advance (explicit target, marker absent) exited %d — creation must succeed — see %s\n' "$rc" "$sdir/x1.log" >&2; return 1; }
  MARK=$(mark)
  [ "$MARK" = "$H1" ] || { printf 'FAIL: t16: create landed the marker at %s, expected %s\n' "$MARK" "$H1" >&2; return 1; }

  # x2 up-to-date: target == marker (the re-fire idempotence)
  sed "s/@BUMP@/$H1/" "$sdir/advance-explicit.sh" > "$sdir/x2.sh"
  rc=0; ( cd "$W" && env GITHUB_OUTPUT="$sdir/out" GITHUB_SHA="$H1" bash "$sdir/x2.sh" ) >"$sdir/x2.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t16: target==marker exited %d — an already-current marker is green data, not a failure — see %s\n' "$rc" "$sdir/x2.log" >&2; return 1; }
  [ "$(mark)" = "$H1" ] || { printf 'FAIL: t16: the up-to-date run moved the marker (%s)\n' "$(mark)" >&2; return 1; }

  # x3 ancestor-ahead: marker FF-moved past this endpoint -> skip-green info
  cp -a "$W" "$W2" || return 1
  echo b > "$W2/b.txt" && git -C "$W2" add -A && git -C "$W2" commit -qm b \
    && git -C "$W2" push -q origin "HEAD:refs/heads/ci/last-built" || { printf 'FAIL: t16: harness could not FF-advance the marker\n' >&2; return 1; }
  H2=$(git -C "$W2" rev-parse HEAD) || return 1
  sed "s/@BUMP@/$H1/" "$sdir/advance-explicit.sh" > "$sdir/x3.sh"
  rc=0; ( cd "$W" && env GITHUB_OUTPUT="$sdir/out" GITHUB_SHA="$H1" bash "$sdir/x3.sh" ) >"$sdir/x3.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t16: the behind-endpoint advance exited %d against an ancestor-ahead marker — the classify must skip-GREEN with the info line (C14 law, migrated) — see %s\n' "$rc" "$sdir/x3.log" >&2; return 1; }
  grep -qi 'already advanced' "$sdir/x3.log" \
    || { printf 'FAIL: t16: the skip-green arm carries no info line\n' >&2; return 1; }
  [ "$(mark)" = "$H2" ] || { printf 'FAIL: t16: the skip-green write-moved the marker to %s\n' "$(mark)" >&2; return 1; }

  # x4 non-ancestor divergence: endpoint on a side branch -> RED, unmoved
  git -C "$W" checkout -q --detach "$H1" 2>/dev/null || return 1
  echo c > "$W/c.txt" && git -C "$W" add -A && git -C "$W" commit -qm c || return 1
  local HC; HC=$(git -C "$W" rev-parse HEAD) || return 1
  sed "s/@BUMP@/$HC/" "$sdir/advance-explicit.sh" > "$sdir/x4.sh"
  rc=0; ( cd "$W" && env GITHUB_OUTPUT="$sdir/out" GITHUB_SHA="$HC" bash "$sdir/x4.sh" ) >"$sdir/x4.log" 2>&1 || rc=$?
  [ "$rc" -ne 0 ] \
    || { printf 'FAIL: t16: a DIVERGED marker (%s vs endpoint %s) advanced green — divergence is the red signal, never forced or reinterpreted — see %s\n' "$H2" "$HC" "$sdir/x4.log" >&2; return 1; }
  grep -qiE 'diverge|not an ancestor' "$sdir/x4.log" \
    || { printf 'FAIL: t16: the divergence red names nothing diagnosable\n' >&2; return 1; }
  [ "$(mark)" = "$H2" ] || { printf 'FAIL: t16: the diverged advance moved the marker to %s\n' "$(mark)" >&2; return 1; }

  # x5 fallback arm: empty bump_sha output -> the event sha rides
  git -C "$R" update-ref -d refs/heads/ci/last-built || { printf 'FAIL: t16: harness could not delete the scratch marker (setup fault)\n' >&2; return 1; }
  rc=0; ( cd "$W" && env GITHUB_OUTPUT="$sdir/out" GITHUB_SHA="$HC" bash "$sdir/advance-fallback.sh" ) >"$sdir/x5.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t16: the empty-bump_sha fallback exited %d, expected a create at $GITHUB_SHA — the no-charts fire still advances the marker to the event sha — see %s\n' "$rc" "$sdir/x5.log" >&2; return 1; }
  [ "$(mark)" = "$HC" ] || { printf 'FAIL: t16: the fallback landed the marker at %s, expected the event sha %s\n' "$(mark)" "$HC" >&2; return 1; }

  rm -rf "$sdir"
  ok "t16: executed on a scratch bare remote — create, target==marker up-to-date green, ancestor-ahead skip-green with the info line and the ref unmoved, non-ancestor divergence RED and naming it, and the empty-bump_sha fallback advancing at \$GITHUB_SHA (C15 §D t16, the advance law fully executed at its new home)"
}

# The battery is a function so a red case can bail while this suite keeps
# its sequential inline style; the call is the leg.
leg_t16 || fail "t16: see the t16 detail above"

# --- t17: the needs-graph truth table, needs-scoped model (C19 re-key) ------------
# The simulator PARSES the shipped gates instead of comparing them to one
# stored byte-string: a gated if: must carry no run-wide or JSON helper token
# (C19-D3), must be the cancel-freeze head + one accepted-result clause per
# entry of its own needs list + the byte-identical role guard, and the leg
# refuses to score a file whose gates drifted — a table row evaluated against
# a different expression is fiction. The accepted sets come from the PARSED
# clauses, so what the file promises is what the table scores (D60's live
# finding is that the gate's question, not the needs graph, decides whether an
# unrelated red job freezes the tail). Rows the fold demands: skipped-wrapper
# -> BOTH gated consumers RUN (the storm tooth for advance-marker, the #426
# silent-sync-skip tooth D47 folded on); any-need FAILURE -> that consumer
# SKIPS (the D54/D59 red-half intact); CANCELLED -> SKIPS; role-guard false
# (unset/dev-only) -> SKIPS (fail-safe polarity survives inside the
# parenthesized tail); coder-red -> marker SKIPS, sync RUNS (OQ10 — the row
# the run-wide read was silently violating); mirror FAILURE/SKIPPED with green
# builders -> BOTH RUN (run #438's exact shape, the regression tooth D60
# folded in); push-gh absence [V].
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


for name in ('push-argocd', 'advance-marker', 'push-mirrors', 'push-coder-templates'):
    need(name in jobs, f't17 needs the {name} job parsed (t3/t9/t15 own their shapes; the simulation needs them present)')
if 'push-gh' in jobs:
    print('FAIL: t17: push-gh still parses — D43 deleted the job; its truth-table row died with it', file=sys.stderr)
    sys.exit(1)

GATES = {}
for gated in ('advance-marker', 'push-argocd'):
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
        # The observer is a PROD-role fire: every house guard (prod-only,
        # work-class, or the gated arm's tail) passes; only a dev-only or
        # foreign guard would skip here. role_guard=False models the
        # unset-ROLE fail-safe (every contains() renders empty).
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
# (label, states, marker expect, sync expect, note)
CASES = [
    ('all-green', GREEN, 'runs', 'runs', 'steady state'),
    ('containers-SKIPPED', dict(GREEN, **{'build-containers': 'skipped'}), 'runs', 'runs',
     'the #426/#427 shape: green charts + a legitimately skipped containers lane — the arm must RUN both (this row IS the storm regression tooth; under the plain guard both froze)'),
    ('charts-SKIPPED', dict(GREEN, **{'build-charts': 'skipped'}), 'runs', 'runs',
     'no-chart work: marker rides coder+containers and the event-sha fallback'),
    ('coder-SKIPPED', dict(GREEN, **{'push-coder-templates': 'skipped'}), 'runs', 'runs',
     'the coder lane idles on its own no-change rule'),
    ('containers-FAILURE', dict(GREEN, **{'build-containers': 'failure'}), 'skipped', 'skipped',
     'the freeze half: builder-red holds marker AND fleet (D54 re-cover intact)'),
    ('charts-FAILURE', dict(GREEN, **{'build-charts': 'failure'}), 'skipped', 'skipped',
     'red release = frozen belt, unchanged in effect from the old gate'),
    ('coder-FAILURE', dict(GREEN, **{'push-coder-templates': 'failure'}), 'skipped', 'runs',
     'OQ10 RESTORED: a red coder leg holds the shared marker while the fleet release RUNS — the row the run-wide read silently violated (it froze both, and only ever looked intentional because a red coder leg is rare)'),
    ('containers-CANCELLED', dict(GREEN, **{'build-containers': 'cancelled'}), 'skipped', 'skipped',
     'cancelled freezes like failure (the !cancelled() head plus a cancelled need sitting outside the accepted set)'),
    ('mirror-FAILURE (the #438 shape)', dict(GREEN, **{'push-mirrors': 'failure'}), 'runs', 'runs',
     'run #438 verbatim: an expired mirror PAT, every need green — the needs-scoped gate isolates the red leg (D60), where the run-wide read froze BOTH consumers here'),
    ('mirror-SKIPPED', dict(GREEN, **{'push-mirrors': 'skipped'}), 'runs', 'runs',
     'the mirror lane is in no needs list, so neither of its outcomes can reach the release tail (D15/D44(4), true by construction since C19)'),
]
for label, states, adv_expect, fan_expect, note in CASES:
    adv_got = simulates('advance-marker', states)
    need(adv_got == adv_expect,
         f'the parsed-gate model says advance-marker {adv_got} for {label}, expected {adv_expect} ({note}) — skip-tolerance/freeze semantics drift is exactly what re-grows the storm or breaks the D54 red-half')
    fan_got = simulates('push-argocd', states)
    need(fan_got == fan_expect,
         f'the parsed-gate model says push-argocd {fan_got} for {label}, expected {fan_expect} ({note}) — C19-D1: both consumers ride the same gate SHAPE, each derived from its own needs list')
# role-guard polarity: an unset ROLE renders the parenthesized tail empty —
# BOTH gated consumers and the push member must stay skipped (the fail-safe
# survives the gate wrapper).
off_states = GREEN
need(simulates('advance-marker', off_states, role_guard=False) == 'skipped', 'the gate fired with the role guard FALSE — the unset-ROLE fail-safe must survive the needs-scoped arm (D46(4))')
need(simulates('push-argocd', off_states, role_guard=False) == 'skipped', 'sync fired off-guard — same polarity law')
# D43 survives the symmetry: mirror outcomes hold NOTHING.
for mstate in ('failure', 'skipped'):
    ms = dict(GREEN, **{'push-mirrors': mstate})
    need(simulates('advance-marker', ms) == 'runs' and simulates('push-argocd', ms) == 'runs',
         f'a mirror {mstate} held a gated consumer — push-mirrors is in NO needs list AND in no gate clause (D43: the dropped gate must not be re-grown through the C19 needs-scoped symmetry; D60: nor reached by a run-wide read)')
# The unconditional sibling: push-mirrors runs through every builder outcome.
for label, states, _a, _f, _n in CASES:
    need(simulates('push-mirrors', states) == 'runs',
         f'push-mirrors is not unconditional under {label} — the fan gates nothing and waits on nothing (D15/D20/D43)')
PY
then
  fail "t17: see the t17 detail above"
fi
ok "t17: the needs-graph truth table re-keyed to the PARSED needs-scoped gates — the leg rejects any gated if: carrying a run-wide or JSON helper token and derives each need's accepted set from the clauses, so the table scores what the file promises; all-green runs both; SKIPPED lanes (containers/charts/coder) RUN both gated consumers (the storm + #426 regression teeth); FAILURE/CANCELLED freeze both (D54 red-half intact) with coder-red holding only the marker while the sync RUNS (OQ10 restored); role-false skips both (fail-safe inside the tail); a mirror FAILURE or SKIPPED with green builders RUNS both — run #438's shape, the D60 regression tooth — and the sibling stays unconditional (D43)"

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

# --- t19: the F3 sanitizer contract — the leaked-literal belt (C05 AC4, D9) ----
# The no-op fan's failure (DIAGNOSE-MERGE P2): act 13.2.0 hands an
# unresolved called-workflow output through as LITERAL expression text; the
# pre-sanitizer 2-line chain explodes on the literal (bad substitution)
# before the D54 fallback can run, and a resolved-but-malformed value rode
# to the push uncaught. The D9 ruling: keep skip + the F3 belt only — the
# canonical shape is the owner-landed sanitizer (the silent calm fallback
# satisfies the calm posture; the loud class is its strict superset — a
# resolved-but-malformed value goes red, never falls back quietly).
# EXECUTED FIRST — the pre-port red must be the incident itself (the
# literal arm exploding bad-substitution), not a static absence: the
# four-scenario simulation (main's t14 shape, renumbered to this suite's
# id space — t17/t18 taken), then the static contract pins: the single-
# quoted RAW= capture (the quotes keep the literal inert), the case
# dispatch, the guard pattern, the 40-hex win arm, the loud branch, the
# two bans.
if ! python3 - "$WF" <<'PY'
import os, re, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}
adv = jobs.get('advance-marker')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t19: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(adv, dict), 'no advance-marker job (harness fault — t15 owns that red)')
body = '\n'.join(str(s.get('run', '')) for s in adv.get('steps') or [] if isinstance(s, dict) and 'run' in s)

# EXECUTED — the four-scenario decision-block simulation (main's t14 shape,
# renumbered; the stub GITHUB_SHA is the event sha; the block is extracted
# from the first RAW=/TARGET= line carrying outputs.bump_sha to the esac
# line (post-port) or the TARGET=${TARGET:-...} default line (pre-port)).
# Arm 1 runs the block AS-IS: act hands the unresolved output through as
# literal expression text (DIAGNOSE-MERGE P2) — no substitution is the
# fidelity. The resolved arms substitute the expression with the resolved
# value, bare (pre-port it lands in a bare TARGET= assignment, post-port
# inside the single-quoted RAW='...' capture).
lines = body.splitlines()
starts = [i for i, l in enumerate(lines) if 'outputs.bump_sha' in l and re.search(r'\b(RAW|TARGET)=', l)]
need(starts, 'no endpoint-decision line (a RAW=/TARGET= carrying outputs.bump_sha) in the advance body — nothing to simulate (the pre-port chain is gone and the post-port RAW= line never landed)')
start = starts[0]
end = start
for j in range(start + 1, min(start + 40, len(lines))):
    if lines[j].strip() == 'esac':
        end = j
        break
    if re.match(r'\s*TARGET=\$\{TARGET:-', lines[j]):
        end = j

block = '\n'.join(lines[start:end + 1])


def stage(value):
    if value == 'LITERAL':
        return block
    return re.sub(r'\$\{\{[^}]*outputs\.bump_sha[^}]*\}\}', value, block)


STUB = 'a' * 40  # the stub event sha


def arm(name, value, want_rc, want_target, want_err=None, banned_target_tokens=()):
    fd, path = tempfile.mkstemp(prefix='forgejo-t19-', suffix='.sh')
    with os.fdopen(fd, 'w') as f:
        f.write('set -euo pipefail\n')
        f.write(f'GITHUB_SHA="{STUB}"\n')
        f.write('TARGET=\n')
        f.write(stage(value))
        f.write('\n')
        f.write('printf "TARGET=%s\\n" "$TARGET"\n')
    r = subprocess.run(['bash', path], capture_output=True, text=True, timeout=60)
    os.unlink(path)
    tline = [l for l in r.stdout.splitlines() if l.startswith('TARGET=')]
    target = tline[0][len('TARGET='):] if tline else None
    tail = (r.stderr.strip() or r.stdout.strip() or '-')[-160:]
    need(r.returncode == want_rc,
         f'{name}: the decision block exited {r.returncode}, expected {want_rc} — {tail}')
    if want_target is not None:
        need(target == want_target,
             f'{name}: TARGET is {target!r}, expected {want_target!r} — {tail}')
    if want_err is not None:
        need(want_err in (r.stderr or ''),
             f'{name}: stderr {(r.stderr.strip()[:160] or "-")!r} does not name {want_err!r} — the loud branch must be diagnosable')
    for tok in banned_target_tokens:
        need(target is not None and tok not in target,
             f'{name}: TARGET {target!r} carries {tok!r} — the expression text leaked into the endpoint')


# 1 the literal pass-through (the incident itself): the unresolved literal
# rides the block; the belt must fall back to the event sha, expression
# text never reaching TARGET.
arm('the literal pass-through (the incident)', 'LITERAL', 0, STUB,
    banned_target_tokens=('{{', 'bump_sha'))
# 2 the resolved empty: the F1 empty write's consumer arm — the fallback.
arm('the resolved empty', '', 0, STUB)
# 3 the valid 40-hex: the bump commit wins the endpoint (D53).
arm('the resolved 40-hex bump commit', 'b' * 40, 0, 'b' * 40)
# 4 the resolved garbage: the loud branch — red naming bump_sha.
arm('the resolved garbage', 'resolved-not-a-sha', 1, None, want_err='bump_sha')

# STATIC — the F3 belt contract
need(re.search(r"^\s*RAW='[^']*\$\{\{\s*needs\.build-charts\.outputs\.bump_sha\s*\}\}'\s*$", body, re.M),
     'no single-quoted RAW= capture of the needs.build-charts.outputs.bump_sha expression on its own line — the quotes keep the act literal leak inert; the C05 F3 belt is absent (D9)')
need(re.search(r'case\s+"\$RAW"\s+in', body),
     'no case "$RAW" dispatch — a capture without the dispatch is dead text')
need('""|*\'{{\'*' in body,
     'no ""|*\'{{\'* guard pattern — the unresolved-literal arm (the incident\'s shape) is not routed to the event-sha fallback')
need("grep -Eq '^[0-9a-f]{40}$'" in body,
     'no 40-hex acceptance arm — a resolved bump commit cannot win the endpoint (D53)')
need(re.search(r'echo\s+"[^"]*bump_sha[^"]*"\s+>&2', body) and 'exit 1' in body,
     'no loud resolved-malformed branch naming bump_sha + exit 1 — a resolved-but-malformed value must go red, never fall back quietly (D9)')
need(not re.search(r'TARGET\s*=\s*["\']?\$\{\{', body),
     'a bare TARGET=${{ ... }} assignment has revived (direct or quoted — both explode or leak the unresolved literal; the RAW capture is the only safe shape)')
need(not re.search(r'TARGET\s*=\s*\$\{TARGET:-', body),
     'the ${TARGET:-...} default trick has revived — the bare expression assignment explodes before any default on TARGET could apply (the D54 pre-sanitizer chain)')
PY
then
  fail "t19: see the t19 detail above"
fi
ok "t19: the F3 sanitizer contract — single-quoted RAW= capture, case dispatch, the \"\"|*'{{'* guard, the 40-hex win arm, the loud malformed branch naming bump_sha + exit 1, the bare-assignment and default-trick bans; executed four-scenario sim: the literal pass-through falls back green with no expression text, the empty falls back, a 40-hex wins, resolved garbage goes red naming bump_sha (C05 AC4, D9; main's t14 shape renumbered)"

# --- t20: the guard-class partition — C19 four forms -----------------------------
# Structural teeth for the partition: read the if: of EVERY job and assert
# the class split EXACTLY — the three plain work jobs on the prod-or-dev
# contains() shape (D13), the TWO gated callers (advance-marker,
# push-argocd) on the C19 needs-scoped arm DERIVED from each one's own needs
# list (skipped-needs tolerate, any other result freezes, role-guard
# byte-identical inside its own parens), the ONE push job push-mirrors on the
# prod-only shape (D43), one consistent idiom per class (a fifth form —
# equality, a dev-only contains(), a comma-list, an unparenthesized
# conjunction, a run-wide read — reddens), no dev-only job, and the polarity
# law: unset ROLE renders empty and fires nothing, so no vars.ROLE == null
# widening may enter (the contains shape IS the fail-safe inside the tail too;
# build-containers' widen stays the documented exception, in its own file).
# The derived-coverage legs are the partition's own share of AC2: a clause per
# own-need, none for a non-need, two .result tokens per need, byte-equal tails.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t20: {msg}', file=sys.stderr)
        sys.exit(1)


WORK = ('build-containers', 'build-charts', 'push-coder-templates')
GATED = ('advance-marker', 'push-argocd')
PUSH = ('push-mirrors',)
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
GUARD_PUSH = "contains(vars.ROLE, 'prod')"


def needs_of(name):
    value = (jobs.get(name) or {}).get('needs')
    return [value] if isinstance(value, str) else (value or [])


def clauses_of(needs):
    return [f"(needs.{n}.result == 'success' || needs.{n}.result == 'skipped')" for n in needs]


def gated_arm(needs):
    return '(!cancelled() && ' + ' && '.join(clauses_of(needs)) + f') && ({GUARD_WORK})'


# C19-D1: one gate law, TWO byte strings — the house set carries one form per
# gated caller because the clause set is a function of that caller's needs.
NEEDS = {name: needs_of(name) for name in GATED}
FORMS_GATED = {name: gated_arm(NEEDS[name]) for name in GATED}
need(set(jobs) == set(WORK) | set(GATED) | set(PUSH),
     f'jobs keys are {sorted(jobs)}, expected exactly {sorted(set(WORK) | set(GATED) | set(PUSH))} — the partition is meaningless over a changed job set (t3 owns the set red)')
# One consistent idiom: the file carries EXACTLY the four house guard forms
# (two plain + one per gated caller — D46(4): the role guard rides
# byte-identical inside its own parens, full parenthesization because the
# engine's precedence is exactly what D9's lesson says never to assume;
# obsE/P-1 is the data, not a formality).
forms = {name: str((jobs.get(name) or {}).get('if') or '') for name in set(WORK) | set(GATED) | set(PUSH)}
need(set(forms.values()) <= {GUARD_WORK, GUARD_PUSH} | set(FORMS_GATED.values()),
     f'the guard forms are {sorted(set(forms.values()))} — a form beyond the house shapes entered the file (one consistent idiom per class; the ${{ }}-wrapped / equality / comma-list / run-wide-read forms all redden)')
for name in WORK:
    need(forms.get(name) == GUARD_WORK,
         f'{name}.if is {forms.get(name)!r}, expected the work-class shape {GUARD_WORK!r} (D13: the fan runs on the prod AND dev stages; only the TWO gated callers carry the needs-scoped arm — a third gated job is drift)')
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
    need(forms.get(name) == GUARD_PUSH,
         f'{name}.if is {forms.get(name)!r}, expected the push-class shape {GUARD_PUSH!r} (D14/D44(2): the surviving push member keeps the exact byte-shape push-gh had — deleting the job widened nothing)')
# No dev-only job: a work job carrying a dev-only guard would fire the
# fan's machinery on a dev instance without the prod work (the forms check
# already excludes it — the explicit pin names the mutation).
for name in WORK + GATED:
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
ok "t20: the guard-class partition exact over all six jobs — the three plain work jobs on the prod-or-dev contains() shape, the TWO gated callers (advance-marker, push-argocd) on the C19 needs-scoped arm DERIVED from each one's own needs list (house forms = two plain + one per caller; coverage legs prove a clause per own-need, no clause for a non-need, two .result tokens per need, the !cancelled() head and the GUARD_WORK tail byte-equal on both — C19-D1 one law by shape, D60 why), the ONE push job push-mirrors on the prod-only shape, one consistent idiom per class, no dev-only job, no ROLE == null widening (D13/D14/D15/C19)"

# --- t21: every main-sync line cite resolves (C12 fold, D44(7) anchor law) --------
# The t18 discipline generalized: coder-template-push.yaml cites
# "main-sync.yaml:151-168" (the push-coder-templates fan entry) — a ~22-line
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
    print('FAIL: t21: no main-sync.yaml:<line> cites found in tracked non-plan files — either the anchor vanished (a re-pin event) or the sweep is blind; this leg fences coder-template-push.yaml\'s cite, which exists', file=sys.stderr)
    sys.exit(1)
print(f'  ({cites} main-sync cite(s) verified against the live file)')
PY
then
  fail "t21: see the t21 detail above"
fi
ok "t21: every main-sync.yaml:<line-or-range> cite in tracked non-plan files (records exempt) resolves against the live $WF — workflow-to-workflow cites must overlap the job block whose uses: names the citing file, so the D43 line-shift cannot leave a stale fan-entry anchor red-free (D44(7), the coder-template-push.yaml:136 class fenced for good)"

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
# the FENCE, not the three names: it DERIVES the callee set from
# advance-marker's and push-argocd's needs: lists (any callee a future
# needs-list addition pulls in must ship the close too or redden here),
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
for consumer in ('advance-marker', 'push-argocd'):
    j = jobs.get(consumer)
    need(isinstance(j, dict), f'no {consumer} job (t3 owns the set; t23 derives the callee roster from its needs)')
    gated[consumer] = aslist(j.get('needs'))
need('push-mirrors' not in gated['push-argocd'] + gated['advance-marker'],
     'a gated needs list names push-mirrors — the D43 dropped gate must not be re-grown through the C15 symmetry (t9/t15 own the lists; this is the drift tripwire)')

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
# byte-roster — the widened root form, the narrow (no-null) form, or the
# prod form — so a hand-widened or hand-narrowed spelling cannot slip in.
WIDE = "vars.ROLE == null || contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')"
NARROW = "contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')"
PROD = "contains(vars.ROLE, 'prod')"
ROLE_GUARDS = {WIDE, NARROW, PROD}


def _role_true(expr, role):
    """Evaluate a roster byte for ROLE value `role` (None = unset). Forgejo
    reads an unset/empty repo var as null (the C02 r1 finding), so the wide
    form is true for None and '' alike."""
    if expr == WIDE:
        return role is None or role == '' or 'dev' in role or 'prod' in role
    if expr == NARROW:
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
        per_file = {'build-containers.yaml': WIDE, 'coder-template-push.yaml': NARROW, 'build-charts.yaml': PROD}
        if fname in per_file:
            need(str(expr) == per_file[fname],
                 f'{fname}: job {jid} job-level if: {expr!r}, expected the file byte {per_file[fname]!r} (C16 AC2 byte-roster: '
                 'containers carries the widened root form, coder the narrow no-null form, charts the prod form)')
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
    # build-containers.yaml and coder-template-push.yaml for every role;
    # build-charts.yaml passes for prod-containing roles and its prod guards
    # read FALSE for the pure-dev role — that is the ALLOW-LISTED recorded
    # residual (C15 review note 7 / OQ-C16-a coord-accepted: main-sync gates
    # the build-charts CALL on prod, so a firing prod fan never leaves a
    # charts child unmaterialized; the two sanctioned levers — narrow the
    # caller to prod or widen the lane — are owner rulings, DECISIONS
    # OQ-C16-a). The citation lives here, in the allow-list, per AC3.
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

# main-sync side: the re-truthed advance-marker comment region names the
# REFINED root cause (existing evidence tokens FINDING-1/P-1/D47 stay —
# t9 enforces; this adds the D49 half) and no past-tense close claim. C16
# adds the D52 half (#433/#434: EVERY declared child must materialize) and
# retires the close-HYPOTHESIS vocabulary: 'C15's lane-complete closes it'
# and the 'first fan = observation' framing are DEAD PHRASES now — #433
# showed the terminals alone do NOT close a wrapper, and #433/#434 answered
# the real question (materialization + needs-skip semantics).
am = re.search(r'(?m)^  advance-marker:\n((?:[ ]{4}#.*\n)*)', raw)
need(am is not None, 'no raw advance-marker job-key + comment block — the re-truth site is the pinned shape')
region = am.group(1)
need('D49' in region and re.search(r'(?i)wrapper', region),
     'the advance-marker comment does not name D49 and the WRAPPER root cause — Task 2: the narration must read the REFINED finding (unclosable call wrappers, run #430), not the superseded skip-cascade story')
need('#430' in region, 'the re-truthed region omits the #430 live-fire evidence')
need('D52' in region and '#433' in region and '#434' in region,
     'the re-truthed region omits the C16 tokens (D52 + #433/#434) — the settled rule: a wrapper closes iff EVERY declared child MATERIALIZES (the #434 closure matrix: needs-skips materialize, if:-skips do not)')
need('lane-complete closes it' not in region,
     "the superseded C15 close-hypothesis phrasing survives — #433 disproved it (terminals ran green, wrappers stayed Blocked); it is dead vocabulary (C16 Task 5)")
need(not re.search(r'(?i)first\s+(live\s+)?fan\s*(=|is)\s*the\s+observation', region),
     'the stale "first fan = observation" close-HYPOTHESIS framing survives — the question was ANSWERED over #433/#434; the region narrates the settled law and treats the next fan as routine observation (C16-7)')
pa_c = re.search(r'(?m)^  push-argocd:\n((?:[ ]{4}#.*\n)*)', raw)
if pa_c:
    pa_region = pa_c.group(1)
    need('queued P-1 probe' not in pa_region,
         'the dead "queued P-1 probe" sentence survives (D48 shipped the gate AHEAD of the probe; #433/#434 then waited the arms on unclosed wrappers live — the probe is ANSWERED, the P-1 token stays only in its answered-narration form, t9 owns the token)')
    need(not re.search(r'(?i)first\s+(live\s+)?fan\s*(=|is)\s*the\s+observation', pa_region),
         'the push-argocd region still frames the first fan as the pending observation — dead vocabulary under D52 (C16 Task 5)')
for sent in re.split(r'(?<=[.!?])\s+', region):
    need(not (re.search(r'(?i)(verified|observed|confirmed)[^.\n]{0,120}clos|clos[^.\n]{0,120}(verified|observed|confirmed)', sent)
              and '#433' not in sent and '#434' not in sent),
         f'advance-marker region makes a past-tense close claim without a #433/#434 citation: {sent!r} — forward close claims stay future-framed; past tense is reserved for the live-fire evidence (re-aimed MAJOR-1 tense law)')

# t9-adjacent sanity (no edit to the gates — the C19 freeze): the two
# needs-scoped arms must still be byte-frozen at their derived values, and
# push-argocd's re-truth sentence stays token-free (a7's domain, re-checked
# cheaply here as the cross-file tripwire).
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
for consumer in ('advance-marker', 'push-argocd'):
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
ok "t23: the close-fence law + the C16 materialization law — every callee reached through advance-marker's/push-argocd's needs: (derived from the CALL edges) ends in an if-FREE terminal on the first-declared root; every callee job guard is the file's role byte (AC2 roster) with no event/set/per-vertex term, and the closure simulation (AC3) proves every declared child materializes on every firing role (the charts-on-dev false is the cited OQ-C16-a allow-list); the re-truthed advance-marker comment names D49+#430 AND D52+#433/#434, the close-hypothesis dead phrases are GONE, and past-tense close claims ride only on cited evidence; the C19 arms stay byte-frozen at their derived values and push-argocd stays token-free (D49/D52/D54, AC2/AC3/AC5)"

# --- t24: the dind loglevel dispatch lane + the toggle-supersession sweep (C18 Task 2, AC3) --
# C17's 14 in-lane `dind debug toggle` steps died at the owner ruling of
# 2026-12-02; the lever is now ONE human-dispatched workflow. This leg is the
# AC3 battery in leg form: dispatch-only on:, the `debug` string input, one
# job, ten STATIC matrix cells with fail-fast false, ubuntu-latest, and the
# curl call byte-pinned to what POST /loglevel takes (C20/D61: a JSON media
# type header, a JSON-string body, -m 5 on the pod-local unix socket, POST to
# http://d/loglevel) plus the flags that make a red cell INFORMED —
# --fail-with-body keeps the daemon's error answer where -f discarded it, and
# -w writes http=<code> outside that suppression, so http=000 separates
# never-answered from answered-an-error. The curl FAILS LOUD: C17's unfailable
# `|| echo` announce is inverted here on purpose (C18-D5) — a lane a human
# dispatched must answer green=applied / red=did-not-apply, and an
# announce-continue would erase the distinction the dispatch asked for. The
# three negative pins below keep the reverted call shapes out of the run block
# so a revert reddens instead of returning silently. The sweep half fences the
# supersession:
# zero `dind debug toggle` / `DIND_DEBUG` strings anywhere under the fleet dir,
# so a re-added in-lane toggle reddens instead of silently resuming the
# fan-path loglevel logic. Sweep method: the fleet dir of $WF (w12's
# convention) — for mutation tests, stage a copy of the FULL fleet directory so
# the sweep and the lane file resolve together.
# C21 (curl#9221): the post-land dispatch answered the shape question the C20
# fold left open — the 29.9.3 fleet never saw a request: the runner's curl
# 8.5.0 treats -f and --fail-with-body as mutually exclusive and usage-exits 2
# on the C20 cluster -sSf --fail-with-body. The flag cluster lost the f (-sS +
# --fail-with-body, the f pinned out below), and the leg no longer trusts
# pinned bytes alone: the exec sub-leg at the end of the block EXECUTES the
# extracted curl statement against a local AF_UNIX stub daemon. Honest bound
# (C21-D3): a relaxed host curl passes the exec scenarios on BOTH byte sets,
# so the teeth against an f re-add are the static pins; the leg's teeth are the
# usage-error class on strict curls and any future flag defect the pins cannot
# see.
if ! python3 - "$WF" <<'PY'
import http.server, os, re, shutil, socket, subprocess, sys, tempfile, threading, yaml

fleet = os.path.dirname(os.path.abspath(sys.argv[1]))
LANE = os.path.join(fleet, 'set-dind-debug.yaml')
TOKENS = ("set -euo pipefail",
          "DEBUG_IN='${{ forgejo.event.inputs.debug }}'",
          "= 'true'",
          "curl -sS --fail-with-body -m 5 -H 'Content-Type: application/json'",
          "--unix-socket /var/run/docker.sock -X POST http://d/loglevel",
          "-d \"\\\"$LEVEL\\\"\"",
          "-w '\\nhttp=%{http_code}\\n'",
          "LogLevel",
          "requesting dind LogLevel")
# w12's dead vocabulary, fragment-joined so this file never holds a joined
# literal a repo-wide sweep would scan for.
DEAD = ["skips the whole " + "matrix", "reading as a " + "skip",
        "skipped as if-" + "cells", "as an if-" + "cell"]


def need(cond, msg):
    if not cond:
        print(f'FAIL: t24: {msg}', file=sys.stderr)
        sys.exit(1)


need(os.path.isfile(LANE),
     f'{LANE} absent — C18 Task 2 lands the dispatch-only lane that replaced the 14 removed in-lane toggle steps (designed red until the file exists)')
raw = open(LANE).read()
try:
    doc = yaml.safe_load(raw) or {}
except yaml.YAMLError as exc:
    need(False, f'{LANE} does not parse as YAML: {exc}')

# YAML 1.1 resolves the bare `on:` key to True, so the key set is normalised
# before it is compared.
keys = {('on' if k is True else k) for k in doc}
need(keys == {'name', 'on', 'jobs'},
     f'top-level keys are {sorted(keys)}, expected exactly name/on/jobs (AC3 — a bare dispatch workflow; concurrency/env/permissions blocks are not this lane\'s to own)')
on = doc.get(True) if True in doc else doc.get('on')
need(isinstance(on, dict) and list(on) == ['workflow_dispatch'],
     f'on: carries {list(on) if isinstance(on, dict) else on!r}, expected workflow_dispatch ONLY — a push/schedule arm would put a fleet-wide loglevel flip on an automatic path; the dispatch button is the gate (C18-D3)')
inp = ((on.get('workflow_dispatch') or {}) if isinstance(on, dict) else {}).get('inputs', {}).get('debug')
need(isinstance(inp, dict) and inp.get('type') == 'string' and inp.get('required') is False and inp.get('default') == '',
     f"the dispatch input is {inp!r}, expected debug typed string, required false, default '' (exactly 'true' -> debug and anything else -> info is the input contract; the normalize is the fail-safe, C18-D4)")
jobs = doc.get('jobs') or {}
need(list(jobs) == ['set-dind-debug'],
     f'jobs are {sorted(jobs)}, expected the single set-dind-debug job — the matrix fans it; a second job would POST twice per slot and double the fleet-wide writes per dispatch')
job = jobs['set-dind-debug']
need(job.get('runs-on') == 'ubuntu-latest',
     f"runs-on is {job.get('runs-on')!r}, expected ubuntu-latest (the label the runner fleet advertises in charts/forgejo-runner/values.yaml — a cell must land on a runner pod, where the pod-local docker.sock is)")
st = job.get('strategy') or {}
need(st.get('fail-fast') is False,
     f'strategy.fail-fast is {st.get("fail-fast")!r}, expected False — the engine default cancels sibling cells at the first red, and one unreachable daemon must stay exactly ONE red cell (the per-cell verdict is the whole diagnostic, C18-D2)')
cells = (st.get('matrix') or {}).get('slot')
need(cells == [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
     f'matrix.slot is {cells!r}, expected the static list [0..9] — ten capacity-1 poller slots, so every runner pod\'s pod-local daemon gets one job; a fromJSON/dynamic list could empty the matrix and materialize zero jobs (the C16/D52 class this lane is built to avoid)')
steps = job.get('steps') or []
need(len(steps) == 1,
     f'the job carries {len(steps)} steps, expected exactly 1 (input normalize, POST, echoes) — no checkout: the job needs no repo, and a step that touches the working tree would need one')
run = str(steps[0].get('run') or '')
for tok in TOKENS:
    need(tok in run,
         f'the run block lost {tok!r} — the pinned call contract: the shell head, the quoted forgejo.event.inputs.debug read, the exactly-true normalize, and the POST to http://d/loglevel over the -m 5 unix socket in the shape the Engine API takes (a JSON media type header plus a JSON-string body) with the informed-failure flag cluster (-sS with --fail-with-body, the fail flag that also prints the daemon error body — the f must not rejoin it, curl#9221 — and -w prints http=<code> on every attempt), then the requested-level echo (the echo names the level BEFORE the POST, so a wedged daemon still logs what was asked)')
need('\\"LogLevel' not in run,
     'the run block carries the superseded object body again — POST /loglevel takes a JSON STRING body and the media type moves with it (C20-D1: send the contract, or the cell measures curl defaults instead of the daemon)')
need('curl -sf' not in run,
     'the run block reverted to plain -sf — -S is what keeps the transport reason on a red cell (C20-D3), and -sS with --fail-with-body is the informed-failure pair (C20-D2, C21)')
need('curl -sSf' not in run,
     'the f is back on the curl cluster — curl#9221 makes -f and --fail-with-body mutually exclusive: the runner curl 8.5.0 usage-exits 2 before connecting, so every cell dies with the request never sent (the C21 post-land reds; --fail-with-body alone IS the fail flag)')
need('||' not in run,
     'the run block carries a || arm — this lane FAILS LOUD by design (C18-D5): an announce-continue turns an unreachable daemon into a green cell, which is the one lie the dispatch cannot survive')
vault = sorted({m.group(0) for m in re.finditer(r'\b(?:vars|secrets)\.[A-Za-z_][A-Za-z0-9_]*', raw)})
need(not vault,
     f'the lane reads {vault} — the input rides forgejo.event.inputs.debug and nothing else; no repo var or credential is this lane\'s business (C18-D7)')


def if_path(node, path='doc'):
    """Path to the first node carrying an if: key, or None."""
    if isinstance(node, dict):
        if 'if' in node:
            return f'{path} carries if:'
        for k, v in node.items():
            hit = if_path(v, f'{path}.{k}')
            if hit:
                return hit
    elif isinstance(node, list):
        for i, v in enumerate(node):
            hit = if_path(v, f'{path}[{i}]')
            if hit:
                return hit
    return None


hit = if_path(doc)
need(hit is None,
     f'{hit} — the lane carries zero conditionals (D52-safe by construction: every declared cell materializes); an if: here is a slot that silently never reports')
dead_hits = [d for d in DEAD if d in raw]
need(not dead_hits,
     f'w12 dead phrasing in {os.path.basename(LANE)}: {dead_hits} — the falsified matrix-skip claim and the if-cell coinages are dead vocabulary fleet-wide (D52); w12 sweeps this file too')

superseded, fleet_files = [], 0
for fname in sorted(os.listdir(fleet)):
    if not fname.endswith(('.yaml', '.yml')):
        continue
    fleet_files += 1
    text = open(os.path.join(fleet, fname)).read()
    superseded += [f'{fname}:{needle}' for needle in ('dind debug toggle', 'DIND_DEBUG') if needle in text]
need(not superseded,
     f'superseded dind-toggle strings survive in the fleet: {superseded} — C18 removed all 14 in-lane toggle steps and the vars.DIND_DEBUG switch with them (AC2); the lever is set-dind-debug.yaml alone, and the fan path carries zero loglevel logic')
print(f'  (set-dind-debug.yaml pinned; zero toggle/DIND_DEBUG strings across {fleet_files} workflow files)')

# --- exec sub-leg (C21): EXECUTE the exact pinned bytes, don't just pin them. ---
# Pinned bytes != executed bytes — the post-land dispatch proved it: curl#9221
# makes -f and --fail-with-body mutually exclusive, and the runner's curl 8.5.0
# (act-24.04, digest-pinned) usage-exits 2 on the C20 cluster BEFORE sending the
# request. No static byte-pin could see that. This sub-leg extracts the curl
# statement from the parsed run block, retargets the ONE socket-path literal
# (the flag cluster, header, body and write-out stay byte-identical), and runs
# it under bash -euo pipefail against a local AF_UNIX stub daemon: 200 empty
# body -> exit 0 + http=200 (stub-side wire: application/json + '"debug"'),
# 400 + JSON error -> exit 22 + body printed + http=400, no socket -> exit 7 +
# http=000. The workspace curl is version-checked (>= 7.76.0 for
# --fail-with-body) and its version printed — an old curl FAILS this leg
# loudly, the leg never fakes the exec.
need(shutil.which('curl') is not None,
     'no curl binary on PATH — the exec leg cannot verify the lane\'s http call; a leg that does not run is a leg that lies')
curl_ver = subprocess.run(['curl', '--version'], capture_output=True, text=True).stdout.splitlines()[0]
mver = re.match(r'curl (\d+)\.(\d+)', curl_ver)
need(mver is not None and (int(mver.group(1)), int(mver.group(2))) >= (7, 76),
     f'workspace curl predates --fail-with-body (7.76.0): {curl_ver!r} — say so out loud and fix the host; do NOT fake this leg')
rlines = run.splitlines()
starts = [i for i, ln in enumerate(rlines) if ln.lstrip().startswith('curl ')]
need(len(starts) == 1,
     f'the run block carries {len(starts)} curl statements, expected exactly 1 — the exec leg pins the ONE call')
stmt_lines = [rlines[starts[0]]]
i = starts[0]
while stmt_lines[-1].rstrip().endswith('\\'):
    i += 1
    need(i < len(rlines), 'a curl continuation runs past the end of the run block')
    stmt_lines.append(rlines[i])
stmt = '\n'.join(ln.rstrip() for ln in stmt_lines)
need(stmt.count('/var/run/docker.sock') == 1,
     'the socket-path literal must appear exactly once — the leg retargets exactly that one region; every other byte executes verbatim')


class Stub(http.server.BaseHTTPRequestHandler):
    mode = 'ok'
    captured = None

    def log_message(self, *a):
        pass

    def do_POST(self):
        n = int(self.headers.get('Content-Length') or 0)
        Stub.captured = {'path': self.path,
                         'ctype': self.headers.get('Content-Type'),
                         'body': self.rfile.read(n)}
        if Stub.mode == 'ok':
            self.send_response(200)
            self.send_header('Content-Length', '0')
            self.end_headers()
        else:
            body = b'{"message":"unsupported media type"}'
            self.send_response(400)
            self.send_header('Content-Type', 'application/json')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)


class UnixServer(http.server.ThreadingHTTPServer):
    address_family = socket.AF_UNIX
    daemon_threads = True


def run_curl(sock):
    script = 'set -euo pipefail\nLEVEL=debug\n' + stmt.replace('/var/run/docker.sock', sock)
    return subprocess.run(['bash', '-c', script], capture_output=True, text=True, timeout=30)


tmp = tempfile.mkdtemp(prefix='t24stub')
sock = os.path.join(tmp, 'd.sock')
try:
    srv = UnixServer(sock, Stub)
    threading.Thread(target=srv.serve_forever, daemon=True).start()

    Stub.mode = 'ok'
    p = run_curl(sock)
    need(p.returncode == 0,
         f'(200 stub) the pinned bytes exited {p.returncode}, expected 0 — stderr: {p.stderr.strip()!r} (a usage error here = a flag the runner curl would also reject)')
    need('http=200' in p.stdout, f'(200 stub) http=200 missing: {p.stdout!r}')
    need(Stub.captured and Stub.captured['path'] == '/loglevel',
         f'(200 stub) the stub saw {Stub.captured!r}, expected POST path /loglevel')
    need(Stub.captured['ctype'] == 'application/json',
         f'(200 stub) wire Content-Type is {Stub.captured["ctype"]!r}, expected application/json (the C20 contract)')
    need(Stub.captured['body'] == b'"debug"',
         f'(200 stub) wire body is {Stub.captured["body"]!r}, expected the JSON string b\'"debug"\' (the C20 contract)')

    Stub.mode = 'err'
    p = run_curl(sock)
    need(p.returncode == 22,
         f'(400 stub) curl exited {p.returncode}, expected 22 — --fail-with-body IS the fail flag (C18-D5/ruling A: red still means did-not-apply)')
    need('"message"' in p.stdout, f'(400 stub) the daemon error body was not printed: {p.stdout!r} (the informed-failure law, C20-D2)')
    need('http=400' in p.stdout, f'(400 stub) http=400 missing: {p.stdout!r}')

    srv.shutdown()
    os.unlink(sock)
    p = run_curl(sock)
    need(p.returncode == 7, f'(no socket) curl exited {p.returncode}, expected 7 (could not connect)')
    need('http=000' in p.stdout, f'(no socket) http=000 missing: {p.stdout!r} (the never-answered discriminator)')
finally:
    shutil.rmtree(tmp, ignore_errors=True)
print(f'  (exec leg: {curl_ver.split()[0]} {curl_ver.split()[1]} — 200->exit0+http=200 (wire application/json + \'"debug"\') / 400->exit22+body+http=400 / no-socket->exit7+http=000)')
PY
then
  fail "t24: see the t24 detail above"
fi
ok "t24: the dind loglevel lane (C18 Task 2/AC3; C20 re-aimed the call pins; C21 fixed the flag cluster and added the exec sub-leg) — set-dind-debug.yaml is workflow_dispatch-ONLY with the string input 'debug' (required false, default empty), one job on ubuntu-latest, matrix.slot the static [0..9] with fail-fast false, one step whose run block carries the shell head, the forgejo.event.inputs.debug read, the exactly-true normalize, the POST to http://d/loglevel on the -m 5 unix socket in the shape the Engine API takes (a JSON media type header plus the JSON-string -d body), the informed-failure flag cluster -sS + --fail-with-body (the f is banned: curl#9221 makes the runner curl 8.5.0 usage-exit 2 with the request never sent) and the http=<code> write-out that prints on every attempt (http=000 is a socket that never answered), and the requested-level echo, with NO || arm anywhere in it (fail-loud, C18-D5) and neither the superseded object body, nor plain -sf, nor the f-cluster back; the exec sub-leg runs the extracted curl bytes against a local AF_UNIX stub daemon (200 -> exit 0 + http=200 with the wire proven application/json with the JSON-string level body on it, 400 -> exit 22 + daemon body printed, no socket -> exit 7 + http=000); zero if: keys, zero vars./secrets. reads; and the supersession sweep holds: zero 'dind debug toggle' and zero 'DIND_DEBUG' strings across every workflow file, zero w12 dead phrases in the lane"

# --- t25: the timeout blast-radius grid (C17 A3, AC4) --------------------------------
# Job-level timeout-minutes on EVERY job of the four files per the Task-3 table
# (call jobs 90 = the owner call over the worst serial chain ≈85; p95×1.5 with
# a 10-min floor elsewhere), and step-level 3 on EXACTLY the nine output-free
# diag/leg-guard steps. The seven output-producing steps NEVER carry a step
# timeout: forgejo/runner #1715 drops a timeout-killed step's GITHUB_OUTPUT
# writes — the C05 unresolved-literal class re-opened. Any step-level timeout
# outside the nine reddens (the lane-completes stay byte-inert, job-bounded
# only).
if ! python3 - "$WF" <<'PY'
import os, sys, yaml

fleet = os.path.dirname(os.path.abspath(sys.argv[1]))
TIME = {'main-sync.yaml': {'push-mirrors': 90, 'build-containers': 90, 'build-charts': 90,
                           'push-coder-templates': 90, 'advance-marker': 10, 'push-argocd': 90},
        'build-containers.yaml': {'detect-changes': 10, 'build-release': 30, 'build-pr': 30,
                                  'lane-complete': 10},
        'build-charts.yaml': {'changes': 10, 'test-build': 15, 'bump': 20, 'release': 15,
                              'forgejo-publish': 15, 'lane-complete': 10},
        'coder-template-push.yaml': {'detect-changes': 10, 'push': 30, 'lane-complete': 10}}
# The nine step-3s as (file, lowercased step name) -> count: five diag + four
# leg guards (C17-4 corrected the brief's three-diag figure to the measured five).
NINE = {('build-containers.yaml', 'diag'): 3, ('build-containers.yaml', 'leg guard'): 2,
        ('build-charts.yaml', 'leg guard'): 1,
        ('coder-template-push.yaml', 'diag'): 2, ('coder-template-push.yaml', 'leg guard'): 1}
# The seven output-producing steps (never step-timeout-bearing, AC4).
OUT = {('build-containers.yaml', 'resolve last-built marker'),
       ('build-containers.yaml', 'detect changed containers'),
       ('build-charts.yaml', 'resolve last-built marker'),
       ('build-charts.yaml', 'detect changed charts'),
       ('build-charts.yaml', 'bump changed charts and fast-forward main'),
       ('coder-template-push.yaml', 'resolve last-pushed marker'),
       ('coder-template-push.yaml', 'detect changed templates')}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t25: {msg}', file=sys.stderr)
        sys.exit(1)


step3 = {}
for fname, want_jobs in TIME.items():
    jobs = (yaml.safe_load(open(os.path.join(fleet, fname))) or {}).get('jobs') or {}
    need(set(jobs) == set(want_jobs),
         f'{fname}: job set {sorted(jobs)} != the timeout-grid set {sorted(want_jobs)} — the grid pins the 19-job map; a job added or renamed must join the table first (C17 Task 3)')
    for jn, want_to in want_jobs.items():
        got = jobs[jn].get('timeout-minutes')
        need(got == want_to,
             f'{fname}:{jn}: timeout-minutes is {got!r}, expected {want_to} (blast-radius sizing: call jobs 90 over the worst serial chain, build lanes 30, 10-min floor on non-build lanes)')
        for s in (jobs[jn].get('steps') or []):
            if 'timeout-minutes' not in s:
                continue
            nm = (s.get('name') or '').strip().lower()
            need(s.get('timeout-minutes') == 3 and nm in ('diag', 'leg guard'),
                 f'{fname}:{jn}: step {s.get("name")!r} carries timeout-minutes {s.get("timeout-minutes")!r} — step-level bounds belong ONLY on the nine output-free diag/leg-guard steps (3 minutes)')
            need((fname, nm) not in OUT,
                 f'{fname}:{jn}: output-producing step {s.get("name")!r} wears a step timeout — #1715 drops a timeout-killed step\'s GITHUB_OUTPUT writes (the C05 unresolved-literal class); job-level bounds only here')
            step3[(fname, nm)] = step3.get((fname, nm), 0) + 1
need(step3 == NINE,
     f'step-level timeout map {step3} != the nine named diag/leg-guard steps {NINE} — exactly nine 3-minute steps fleet-wide (five diag: containers detect/release/pr + coder detect/push; four leg guards: containers release/pr, charts test-build, coder push)')
print('  (19 job timeouts + 9 step timeouts verified across the four files)')
PY
then
  fail "t25: see the t25 detail above"
fi
ok "t25: the timeout grid (C17 AC4) — every job of the four workflows carries timeout-minutes EXACTLY per the Task-3 table (main-sync call jobs 90, advance-marker 10, containers {10,30,30,10}, charts {10,15,20,15,15,10}, coder {10,30,10}); step-level 3 lands on exactly the nine output-free diag/leg-guard steps; zero step timeouts on the seven output-producing steps or anywhere else (a timeout-kill is terminal, D52-safe — the wrapper still closes)"

# --- t26: the five uses: call jobs carry NO steps (C17-3, engine truth) --------------
# A called-workflow job has no step list of its own: adding one to a wrapper
# would silently never run, so this fences a dev "fix" that bolts steps onto
# a call job. advance-marker stays the file's only step-bearing job.
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
CALL = ('push-mirrors', 'build-containers', 'build-charts', 'push-coder-templates', 'push-argocd')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t26: {msg}', file=sys.stderr)
        sys.exit(1)


for jn in CALL:
    job = jobs.get(jn) or {}
    need('uses' in job, f'{jn} is not a uses: call job — the roster moved (t14 owns the call shapes)')
    need(job.get('steps') is None,
         f'{jn} carries steps: — a called-workflow job has NO step list (engine truth, C17-3); the work lives in the callee, and steps added here never execute')
adv_steps = (jobs.get('advance-marker') or {}).get('steps') or []
need(bool(adv_steps), 'advance-marker has no steps — the marker write is gone and main-sync would carry zero run blocks (t13)')
PY
then
  fail "t26: see the t26 detail above"
fi
ok "t26: the five uses: call jobs of main-sync carry NO steps (engine truth pinned — C17-3: advance-marker is the file's sole step-bearing job, and the C18 removal leaves it exactly one run block) — steps bolted onto a wrapper would never run"

# --- t27: the dind loglevel lane's timeout shape (C18 Task 2, AC4) -------------------
# The four lane files keep their grid in t25; this leg covers the fifth file
# the C18 fold adds. Job bound 5 minutes and NO step-level timeouts: the only
# network act is the -m 5-bounded curl, and the job writes no outputs, so a
# timeout-kill would drop nothing (the #1715 class t25 fences cannot occur
# here) and a step bound would only pre-empt the job bound for no gain.
if ! python3 - "$WF" <<'PY'
import os, sys, yaml

fleet = os.path.dirname(os.path.abspath(sys.argv[1]))
LANE = os.path.join(fleet, 'set-dind-debug.yaml')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t27: {msg}', file=sys.stderr)
        sys.exit(1)


need(os.path.isfile(LANE),
     f'{LANE} absent — the lane file t24 pins is also the subject of this timeout leg (designed red until C18 Task 2 lands it)')
jobs = (yaml.safe_load(open(LANE)) or {}).get('jobs') or {}
need(len(jobs) == 1, f'{LANE} has {len(jobs)} jobs, expected the single matrix-fanned job (t24 pins its identity)')
jn, job = next(iter(jobs.items()))
need(job.get('timeout-minutes') == 5,
     f'{jn}: timeout-minutes is {job.get("timeout-minutes")!r}, expected 5 — the whole job is one -m 5 POST plus two echoes, so 5 minutes is runner-boot slack; the lane must not sit on a runner slot for the 10-minute floor the build lanes carry')
step_tos = [s.get('name') or s.get('id') or '?' for s in (job.get('steps') or [])
            if isinstance(s, dict) and 'timeout-minutes' in s]
need(not step_tos,
     f'{jn}: steps {step_tos} carry step-level timeouts — this lane has no output writers to protect and no step slower than the -m 5 curl; the job bound is the bound (C18 Task 2)')
print('  (set-dind-debug: job timeout 5, zero step-level timeouts)')
PY
then
  fail "t27: see the t27 detail above"
fi
ok "t27: the dind loglevel lane's timeout shape (C18 AC4) — its single job carries timeout-minutes 5 and the file carries ZERO step-level timeouts (the -m 5 curl is bounded inside; no output writer exists for #1715 to bite); the four lane files' grid stays in t25"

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
# construction instead of by assertion (D15/D44(4)/D60).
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
GATED = ('advance-marker', 'push-argocd')
# Fragment-joined (t24's precedent) so this suite never holds the banned call
# form either: AC3's sweep is prose-inclusive, and dead vocabulary is a grep
# law, not a per-file courtesy.
for frag in ('fail' + 'ure(', 'alw' + 'ays('):
    need(raw.count(frag) == 0,
         f'the run-wide/helper token {frag!r} occurs {raw.count(frag)} time(s) in {path}, comments included — AC3: the law text names the mechanism in words, and a gate that reads the whole run is exactly the run #438 freeze (D60)')
need(raw.count('!cancelled()') == 2,
     f'the file carries {raw.count("!cancelled()")} cancel-freeze reads, expected exactly 2 (one per gated gate, C19-D4: the run-level cancel leg stays closed, the per-need clauses cover each need\'s own cancel)')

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
ok "t28: the gate-scope fence (C19 AC2/AC3) — zero run-wide or always() helper tokens in main-sync.yaml (raw bytes, prose included), !cancelled() exactly twice, and per gated gate a regex-read clause set equal to its own needs list in needs order with every clause accepting exactly success-or-skipped, exactly two .result reads per need, no clause naming a non-need or the gate itself, no fromJSON/toJson/always/success wrapper, the ROLE tail byte-equal to the work guard and the parsed value equal to the raw line; machine-checked file-wide, push-mirrors sits in no needs list and no gate clause — the red mirror leg of run #438 is visible-but-isolated by construction"

printf 'PASS: forgejo-main-sync checks (%d ok)\n' "$checks"
