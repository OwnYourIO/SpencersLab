#!/usr/bin/env bash
# Offline contract suite for .forgejo/workflows/main-sync.yaml: the static
# invariants that keep the main-sync design safe — the prod-stage guard on
# every job (the repo is hosted on two instances; only the prod one may fan
# main out, and the dev stage firing no job is what stops a push ping-pong),
# plain non-force pushes, destinations and credentials drawn from instance
# vars/secrets rather than file literals, fail-fast run semantics, lab runner
# labels, push-dev being a bare main push with no merge — and from cf-139
# reopen2 (C06, rulings R5/R6) the ArgoCD fan-out. C07 (cf-159 D18/D25/D31)
# re-aims the model: the inline sync-fanout job and the two C06 per-destination
# push jobs became CALL jobs — push-argocd onto .forgejo/workflows/
# push-argocd.yaml and push-mirrors onto .forgejo/workflows/push-mirrors.yaml.
# The D59 gate, the if/needs bytes and the five uniform no-with/
# no-runs-on call shapes are pinned HERE (t3/t9/t14/t17/t20); the moved
# steps/vault/invocation/posture/cross-artifact pins (old t9 steps, t11, t12,
# the t13 fanout legs) live in forgejo-push-argocd.sh, the mirror push law in
# forgejo-push-mirrors.sh. The runs-on ban on uses: jobs (D31, workflow
# EXPANSION — server >=15.0.0 renders callee jobs as real rows only when the
# wrapper omits the label; a wrapper WITH runs-on stays in the legacy inline
# 2-synthetic-step shape) is RED now by design on the three existing call
# jobs and greens when C07 dev flips them.
#
# Purely static — no network, no runner: bash reads the file, python3 parses
# it per leg. Convention of tests/services/infra-forgejo.sh.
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

# --- t3: jobs + the two guard classes (C07 re-aim: seven jobs, two new call jobs)
# The guard model keeps the two classes (D13/D14, unchanged by D18): the
# fan's WORK jobs — the three called builders, advance-marker, and the
# called push-argocd (the name's push- prefix changes NO class, D25's
# byte-equal-if law) — fire when the instance carries prod OR dev; the PUSH
# jobs — push-gh direct, push-mirrors the call job onto the mirror fan-out —
# stay prod-only (D14: only prod pushes out). C06's push-dev-upstream +
# push-proxy-backup inline jobs are GONE (replaced by the single
# push-mirrors fan-out, D18/D20) and the inline sync-fanout job became the
# push-argocd call job (D25); sync-fanout survives only as the INNER job
# name inside push-argocd.yaml and as a header pointer. The byte-exact
# class shapes are pinned so a work job regaining prod-only, a push job
# gaining the dev term, or any other idiom form reddens this leg.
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
JOBS_PUSH = {'push-gh', 'push-mirrors'}
JOBS = JOBS_WORK | JOBS_PUSH
need(set(jobs) == JOBS,
     f'jobs keys are {sorted(jobs)}, expected exactly {sorted(JOBS)} (C07 AC1: the seven-job shape — push-argocd replaces the inline sync-fanout (D25) and push-mirrors replaces the two C06 backup jobs (D18/D20); an eighth job or a missing one means an unpinned orchestration surface)')
for gone in ('sync-fanout', 'push-dev-upstream', 'push-proxy-backup'):
    need(gone not in jobs,
         f'the inline {gone} job survives — C07 deletes/moves it (the fan-out steps live in push-argocd.yaml / the mirror push in push-mirrors.yaml + scripts/mirror-push.sh)')
need('hook-relay' not in raw,
     'the retired hook-relay name survives in the file — no relay-era identifier may linger')
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
GUARD_PUSH = "contains(vars.ROLE, 'prod')"
for name in sorted(JOBS):
    want = GUARD_WORK if name in JOBS_WORK else GUARD_PUSH
    need((jobs[name] or {}).get('if') == want,
         f"{name}.if is {(jobs[name] or {}).get('if')!r}, expected {want!r} (byte-exact class shape — a work job regaining the prod-only form, a push job gaining the dev term, or a ${{ }}-wrapped / equality form reddens this leg; D59: push-argocd carries NO result-function decoration)")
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
ok "t3: exactly seven jobs — the five WORK jobs byte-guarded contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev') (push-argocd included: D25's byte-equal-if law, the push- prefix changes nothing) and the two PUSH jobs byte-guarded contains(vars.ROLE, 'prod') (D14); the inline sync-fanout/push-dev-upstream/push-proxy-backup jobs are GONE; no hook-relay residue, no equality-form guard, no ROLE == null widening, no server_url"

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

# --- t5: destinations + credentials (C07 re-aim: placements moved out) --------
# The credential matrix shrinks to the GitHub pair. C07 moved the four
# DEV/PROXY_BACKUP placements into .forgejo/workflows/push-mirrors.yaml;
# C08/D34 retired them THERE too, and C10/D39 splits the mirror config into
# TWO instance-config surfaces — vars.MIRROR_PUSH_TARGETS (name|branch|url
# records) plus secrets.MIRROR_PUSH_TOKENS (name:token) — both wired in
# push-mirrors.yaml and both OWNED by that callee: this file may name them
# in BARE pointer form (and the notes runbook path) but wires neither, and
# may not even PROSE the retired per-destination names. The ArgoCD vault is
# per-cluster key PAIRS (cf-139 R7) delivered by .forgejo/workflows/
# push-argocd.yaml (whose a5 leg carries the org-scope/precedence/doc-pin
# pins that used to live here); the header keeps only the placement POINTER.
# What stays pinned here is the ABSENCE (zero occurrences of the moved and
# dead keys in every form, qualified and bare), the header pointer sentences
# the re-truth owes the runbook reader, the stale-roster-narration ban (AC8:
# "checked-in roster"/"destination table"/the C08 minor-1 sentence die with
# D39), and the file-wide hygiene sweeps that never belonged to any one job.
# The org-level placement stays the ruled shape (2026-11-23): a context
# reference cannot prove scope, so the doc-pin is the surface — it moved home
# with a pointer surviving here.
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


# The GitHub pair stays exactly-once, under push-gh only (direct push, the
# one credential the fan still wires itself).
for key in ('vars.PUSH_URL_GH', 'secrets.PUSH_TOKEN_GH'):
    n = count(key)
    need(n == 1, f'{key} occurs {n} times file-wide, expected exactly once')
    need(key in yaml.dump(jobs.get('push-gh') or {}), f'{key} is not referenced under push-gh')
    for other, ojob in jobs.items():
        if other != 'push-gh':
            need(key not in yaml.dump(ojob or {}), f'{key} is referenced under {other}')

# C07 moved five keys OUT: their qualified (wired) forms must be zero here.
# A re-appearing wiring would re-inline what the extraction deleted.
for key in ('vars.PUSH_URL_DEV', 'secrets.PUSH_TOKEN_DEV',
            'vars.PUSH_URL_PROXY_BACKUP', 'secrets.PUSH_TOKEN_PROXY_BACKUP',
            'secrets.ARGOCD_SYNC_TOKENS'):
    n = count(key)
    need(n == 0, f'{key} occurs {n} time(s) — the placement moved to its consuming workflow (push-mirrors.yaml / push-argocd.yaml, D18/D25); main-sync wires only the GitHub pair now')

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
# kind (the callee's filter reads the dumps; main-sync wires only the GH pair).
pk = re.findall(r'(?:vars|secrets)\.MIRROR_PUSH_[A-Za-z0-9_]+', raw)
need(not pk, f'per-key mirror references {sorted(set(pk))} appear — D41: the key TRIPLES are discovered by the filter step in push-mirrors.yaml; no individual MIRROR_PUSH_* key may be wired or referenced here')
# AC8 stale-narration ban, FILE-WIDE (the call-job comment lives below the
# on: block): D39 kills the checked-in-roster story wherever it is told.
for stale in ('checked-in roster', 'destination table', 'as does the refspec law'):
    need(stale not in raw, f'the file still narrates the dead carrier ({stale!r}) — Task 3: destinations are the instance var, the roster sentence and the deferred C08 minor-1 sentence die with D39')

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
need('push-mirrors' in hb, 'the header never names push-mirrors — the credentials paragraph must point the PUSH_* placements at their consuming workflow (Task 1 re-truth)')
need('push-argocd' in hb, 'the header never names push-argocd — the sync-fanout paragraph re-truths to the call job + the called workflow (Task 2; the D59 ruling text survives the move)')
for claim in (r'(?i)repo[- /]?(level|scoped)[^\n]{0,40}(actions )?secret',
              r'(?i)this repo[^.\n]{0,60}(defines|carries|holds)[^.\n]{0,30}ARGOCD_SYNC_TOKENS'):
    need(not re.search(claim, hb), f'the header comment makes a repo-scope claim about the tokens secret ({claim!r}) — the key lives at org scope; a repo key would shadow it')
PY
then
  fail "t5: see the t5 detail above"
fi
ok "t5: the GH pair exactly once under push-gh only; ZERO occurrences (qualified AND bare, prose included) of the four retired placement names, the C10 dead joined-blob spellings (MIRROR_PUSH_TARGETS/TOKENS), the dead ARGOCD_SYNC_TOKENS blob key, and any per-key vars./secrets.MIRROR_PUSH_* reference; the mirror config is pointed at in PLACEHOLDER family form (<NAME>_TARGET/_TOKEN/_BRANCH) + the notes path and wired NOTHING here (D41 fleet-blind, AC8); the stale checked-in-roster/destination-table/refspec-law sentences are gone; the header keeps the <CAT> pair-family pointer (URL+TOKEN, R7) aimed at push-argocd.yaml; no vars twin, no ARGOCD_HOOK_* residue; no URL literal, no reserved-prefix key, no automatic-token push"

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

# --- t7: runner labels (D31 re-aim: inline jobs only) ----------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}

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
ok "t7: every INLINE (steps-bearing) job runs on an advertised lab runner label; the called wrappers are exempt here because D31 bans their runs-on — the label law lives in the callee files (t14 cross-checks the shapes)"

# --- t8: the push composition moved out + the R1/R2 refspec ban (C07 re-scope) ---
# The per-destination backup jobs are gone (D18/D20): their checkout/push-
# statement hygiene moved into forgejo-push-mirrors.sh (p4/p8) with the
# composition itself (rest= strip + x-access-token + HEAD:refs/heads/<branch
# from config>), and the sync-fanout step hygiene into forgejo-push-argocd.sh
# (a4..a7). What stays here is main-sync's own surface: the fan must not push
# to the upstream branch ANYWHERE (re-planting an inline mirror push would
# re-fork the destination table away from mirror-push.sh, D20(3)); the R1/R2
# ban (main:main shape dead, HEAD:refs/heads/main under push-gh ONLY); and
# the not-a-gate property now naming push-mirrors (D15 survives D18: a red
# mirror leg holds nothing).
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
    print('FAIL: t8: an upstream-branch push lives in main-sync — the mirror composition moved into scripts/mirror-push.sh (D20: the destination table is the script\'s; a re-inlined push splits the branch-config authority in two)', file=sys.stderr)
    sys.exit(1)
if 'main:main' in raw:
    print('FAIL: t8: main:main appears in the workflow — the old prod-to-dev mirror shape D14 replaced (a :main refspec to a backup target is the exact re-plant this leg fences)', file=sys.stderr)
    sys.exit(1)
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
for name, j in jobs.items():
    if name != 'push-gh' and 'HEAD:refs/heads/main' in yaml.dump(j or {}):
        print(f'FAIL: t8: HEAD:refs/heads/main is pushed under {name} — the refs/heads/main target is allowed under push-gh ONLY (the GitHub mirror; R1/R2)', file=sys.stderr)
        sys.exit(1)
# Not-a-gate, now naming the fan-out job: mirrors hold nothing (D15 property
# moved with the jobs, D20(4)).
for jn, j in jobs.items():
    if 'push-mirrors' in ((j or {}).get('needs') or []):
        print(f'FAIL: t8: {jn}.needs references push-mirrors — the mirror fan-out is not a gate (D15/D20: a red mirror leg stays isolated from the aggregate)', file=sys.stderr)
        sys.exit(1)
mir = jobs.get('push-mirrors') or {}
if mir.get('needs'):
    print(f'FAIL: t8: push-mirrors carries needs ({mir.get("needs")!r}) — the mirror fan-out is unconditional at prod stage (D20(4): the D15 no-needs property travels with it)', file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t8: see the t8 detail above"
fi
ok "t8: zero upstream-branch pushes in main-sync (composition moved to mirror-push.sh); R1/R2 bans stand (main:main gone, HEAD:refs/heads/main under push-gh only); push-mirrors is not a gate and carries no needs; merge-as-write stays dead — the backup-job step hygiene lives in forgejo-push-mirrors.sh, the fan-out step hygiene in forgejo-push-argocd.sh"

# --- t9: the push-argocd CALLER job, byte-pinned (C07 retarget) -------------------
# The steps this leg used to pin moved whole into push-argocd.yaml (the
# a4..a7 legs there are their new home). What lives here is the CALLER
# contract — and its load-bearing pair: needs BYTE-EQUAL the D59 gate list
# and if BYTE-EQUAL the D13 work-class guard. The gate stays on the caller
# (D25) because a failed call reddens the wrapper: the aggregate semantics
# the t17 truth table executes are unchanged by the extraction. push-gh
# stays first (the cf-139 race gate subsumed); the mirror fan-out is not in
# the list (not a gate, D15/D20).
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

GUARD = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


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
need(job.get('needs') == ['push-gh', 'build-containers', 'build-charts'],
     f'needs is {job.get("needs")!r}, expected exactly ["push-gh", "build-containers", "build-charts"] — BYTE-EQUAL the D59 gate, now ON THE CALLER (owner verbatim: sync waits until it BUILDS successfully; the cf-139 ordering leg rides first position; push-mirrors stays out — mirrors are not gates; push-coder-templates stays out — the fleet does not hold over an external-service publish)')
ifv = str(job.get('if') or '')
need(ifv == GUARD, f'if is {job.get("if")!r}, expected {GUARD!r} exact bytes — the D13 work-class guard travels (D25: the push- prefix does NOT move the caller to prod-only; the dev-stage fan-out is D13 design intent)')
for badtok in ('always(', 'failure(', 'cancelled(', 'success('):
    need(badtok not in ifv,
         f'the caller if carries the result-function token {badtok!r} — a tolerance shape makes builder-red sync anyway; the needs-graph alone is the gate (t17 executes the truth table)')
need(not job.get('with'), 'the caller passes with: inputs — D27 (ratified): no forwarding; the wrapper select reaches nothing, a fan fire is today\'s behavior')
need('runs-on' not in job,
     'the wrapper carries runs-on — the LEGACY-INLINE TRAP (RESEARCH: the server declines expansion while the caller names a label, rendering the called jobs as the two synthetic steps again; D31 adopted expansion, so callee rows need the wrapper bare)')
PY
then
  fail "t9: see the t9 detail above"
fi
ok "t9: push-argocd is a call job — exact same-repo uses onto push-argocd.yaml, secrets: inherit, needs BYTE-EQUAL [push-gh, build-containers, build-charts] (the D59 gate on the CALLER, cf-139 ordering subsumed, mirrors and coder out — not gates), if BYTE-EQUAL the work-class guard with no result functions, no with:, no runs-on (D31); the step pins live in forgejo-push-argocd.sh"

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
        ('curl', 'a curl invocation survives — the script is a stdlib urllib client; the job runs python3, not curl'),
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
ok "t10: zero HMAC/header/crypto/payload/curl/relay-key/hook-relay literals, the dead ARGOCD_SYNC_TOKENS / cat:token shapes, and zero concrete pair names anywhere — the transport layer AND the superseded blob grammar AND any fleet enumeration stay gone from the file (C06 AC2 + C13 AC2 belt)"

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

if not runs:
    print('FAIL: t13: no run blocks found', file=sys.stderr)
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
ok "t13: all main-sync run blocks are syntactically valid bash (the fanout/roster cross-artifact legs moved to forgejo-push-argocd.sh a8)"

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

# --- t15: the AGGREGATE advance-marker job, byte-pinned (C15 §B/§D + C04) -----
# Single writer gated on the THREE builders (needs = implicit success gate =
# the aggregate rule, D54 — the OQ10 ruling adds push-coder-templates: a red
# coder leg holds the shared marker, the next fan re-covers all three
# domains), target = build-charts's bump_sha else the event sha (bump-commit
# endpoint law, D53), plain push + C14's ancestor tolerance, fetch-depth 0,
# no PAT/force.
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
need(set(needs) == {'build-containers', 'build-charts', 'push-coder-templates'},
     f'advance-marker.needs is {needs!r}, expected exactly the three called builders — one red builder skips the advance, the marker stays put, the next fire re-covers (D54 aggregate rule; the OQ10 fan member joins the gate: a red coder leg holds the shared marker)')
need(not any(t in str(adv.get('if') or '') for t in ('always(', 'failure(', 'cancelled(', 'success(')),
     f'advance-marker.if is {adv.get("if")!r} wearing a result function — the plain needs-gate IS the green-fire rule; decoration reintroduces the per-builder poison (D54/D59)')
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
ok "t15: advance-marker needs all three builders, no result function, full-depth checkout, the RAW-captured bump_sha endpoint decision (C05 re-aim; full sanitizer contract at t19), plain push of the \$TARGET endpoint onto ci/last-built with the ancestor tolerance body, no force, no secret (C15 §B + C04 OQ10, AC4/AC5; executed next)"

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

# --- t17: the D59 fan-out truth table over the SEVEN-job graph (C07 re-aim) ------
# Structural simulation of the Actions needs semantics (no live Actions):
# every listed need must SUCCEED for the dependent job to run, UNLESS the
# job's own if: carries a result function (the banned shape). The sync-fanout
# column is RENAMED push-argocd — rows stay byte-stable because the moved
# gate carries the same needs/if bytes (the aggregate semantics are unchanged
# by the extraction: a failed call reddens the wrapper, C07 goal 2). Per-row
# expectations stay EXPLICIT: all-green RUNS both; containers-red/charts-red/
# both-red skip BOTH; coder-red skips the aggregate but NOT the fan-out (the
# fleet release does not hold over an external-service publish); pushgh-
# failed skips the fan-out (cf-139 gate) but NOT the aggregate (push-gh is
# not a builder). NEW: argocd-call-red — a red push-argocd leaves the
# aggregate UNTOUCHED (advance-marker's needs never named it); mirrors-red —
# nothing skips (push-mirrors gates nothing, D15/D20). The unconditional
# siblings are now {push-gh, push-mirrors}.
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
GUARD = "contains(vars.ROLE, 'prod')"


def need(cond, msg):
    if not cond:
        print(f'FAIL: t17: {msg}', file=sys.stderr)
        sys.exit(1)


for name in ('push-argocd', 'advance-marker', 'push-gh', 'push-mirrors', 'push-coder-templates'):
    need(name in jobs, f't17 needs the {name} job parsed (t3/t9/t15 own their shapes; the simulation needs them present)')

FUNCS = ('always(', 'failure(', 'cancelled(', 'success(')


def simulates(job_name, states, role='prod'):
    """Effective RUNS/SKIPPED per the standard needs semantics, read purely
    from the parsed file (needs list + if text)."""
    job = jobs.get(job_name) or {}
    needs = job.get('needs')
    needs = [needs] if isinstance(needs, str) else (needs or [])
    if_expr = str(job.get('if') or '')
    if role != 'prod' or (if_expr and GUARD not in if_expr):
        return 'skipped'
    tolerant = any(t in if_expr for t in FUNCS)
    if needs and not tolerant and any(states.get(n) != 'success' for n in needs):
        return 'skipped'
    return 'runs'


ALL = {'push-gh': 'success', 'build-containers': 'success', 'build-charts': 'success', 'push-coder-templates': 'success'}
# (label, states, push-argocd expect, aggregate expect) — rows whose "red"
# is the job ITSELF failing carry None where the row asserts nothing.
CASES = [
    ('all-green', ALL, 'runs', 'runs'),
    ('containers-red', dict(ALL, **{'build-containers': 'failure'}), 'skipped', 'skipped'),
    ('charts-red', dict(ALL, **{'build-charts': 'failure'}), 'skipped', 'skipped'),
    ('coder-red', dict(ALL, **{'push-coder-templates': 'failure'}), 'runs', 'skipped'),
    ('both-red', dict(ALL, **{'build-containers': 'failure', 'build-charts': 'failure'}), 'skipped', 'skipped'),
    ('pushgh-failed', dict(ALL, **{'push-gh': 'failure'}), 'skipped', 'runs'),
    ('argocd-call-red', dict(ALL, **{'push-argocd': 'failure'}), None, 'runs'),
    ('mirrors-red', dict(ALL, **{'push-mirrors': 'failure'}), 'runs', 'runs'),
]
for label, states, fan_expect, adv_expect in CASES:
    if fan_expect is not None:
        fan_got = simulates('push-argocd', states)
        need(fan_got == fan_expect,
             f'the truth table says push-argocd {fan_got} for {label}, expected {fan_expect} (D59: builder-red BLOCKS the fan-out; C04: coder-red does NOT — the fleet release does not hold over an external-service publish; the call extraction kept the needs/if bytes, so this row is the old sync-fanout column renamed)')
    adv_got = simulates('advance-marker', states)
    need(adv_got == adv_expect,
         f'the aggregate advance reads {adv_got} for {label}, expected {adv_expect} (needs the three builders green; a red coder leg holds the shared marker, the next fan re-covers; pushgh-failed does NOT hold the marker; argocd-call-red does NOT hold it either — advance-marker never needs push-argocd, the aggregate is UNCHANGED by the extraction)')
    # Unconditional siblings run through every builder outcome.
    for sibling in ('push-gh', 'push-mirrors'):
        need(simulates(sibling, states) == 'runs',
             f'{sibling} is not an unconditional sibling under {label} — the gate is ONLY the fan-out step (owner ruling D59; mirrors are not gates, D15/D20)')
PY
then
  fail "t17: see the t17 detail above"
fi
ok "t17: executed needs-graph truth table over the parsed seven-job file — all-green RUNS both, containers/charts/both-red skip both, coder-red skips the aggregate but NOT push-argocd, pushgh-failed skips push-argocd but NOT the aggregate, NEW argocd-call-red (wrapper red leaves the aggregate runs) and mirrors-red (skips nothing), the two push jobs unconditional in every row (D59 + OQ10 + C07 extraction, structural simulation)"

# --- t18: comment line-anchor liveness (scout §C anti-pattern killer) ------------
# Stale build-charts.yaml:NN cites in comments go silently red-free — the
# pre-rename :54→:57 anchor shift is the cautionary tale; C14 inserts a step
# the anchor and C15 moves lines again. C07 moves the cite scope: the
# sync-fanout comment (the build-charts.yaml:96 dispatch-ref precedent)
# travels INTO push-argocd.yaml, and Task 3 inserts lines into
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
ok "t18: every build-charts.yaml:<line> cite (workflow comment + this suite + the two C07 files as they land) resolves to the live EVENT_SHA env pair — stale line anchors can no longer land red-free (scout §C; C07 moved-cite duty enforced: re-verify :96 after the select-arm insertions)"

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

# --- t20: the guard-class partition — the D13 flip's teeth (C06 AC1) ---------
# Structural teeth for the flip: read the if: of EVERY job and assert the
# two-class partition EXACTLY — the five work jobs on the prod-or-dev
# contains() shape (push-argocd among them, D25), the two push jobs on the
# prod-only shape (push-gh + the push-mirrors fan-out, D18/D20), one
# consistent idiom (a third form — equality, a dev-only contains(), a
# comma-list, a wrapped form — reddens), no dev-only job, and the polarity
# law: unset ROLE renders empty and fires nothing, so no vars.ROLE == null
# widening may enter (the contains shape IS the fail-safe; build-containers'
# widen stays the documented exception, in its own file).
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t20: {msg}', file=sys.stderr)
        sys.exit(1)


WORK = ('build-containers', 'build-charts', 'push-coder-templates', 'advance-marker', 'push-argocd')
PUSH = ('push-gh', 'push-mirrors')
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
GUARD_PUSH = "contains(vars.ROLE, 'prod')"
need(set(jobs) == set(WORK) | set(PUSH),
     f'jobs keys are {sorted(jobs)}, expected exactly {sorted(set(WORK) | set(PUSH))} — the partition is meaningless over a changed job set (t3 owns the set red)')
# One consistent idiom: the file carries EXACTLY the two house guard forms.
forms = {name: str((jobs.get(name) or {}).get('if') or '') for name in set(WORK) | set(PUSH)}
need(set(forms.values()) <= {GUARD_WORK, GUARD_PUSH},
     f'the guard forms are {sorted(set(forms.values()))} — a form beyond the two house shapes entered the file (one consistent idiom, D15; the ${{ }}-wrapped / equality / comma-list forms all redden)')
for name in WORK:
    need(forms.get(name) == GUARD_WORK,
         f'{name}.if is {forms.get(name)!r}, expected the work-class shape {GUARD_WORK!r} (D13: the fan runs on the prod AND dev stages)')
for name in PUSH:
    need(forms.get(name) == GUARD_PUSH,
         f'{name}.if is {forms.get(name)!r}, expected the push-class shape {GUARD_PUSH!r} (D14: these pushes remain prod only)')
# No dev-only job: a work job carrying a dev-only guard would fire the
# fan's machinery on a dev instance without the prod work (the forms check
# already excludes it — the explicit pin names the mutation).
for name in WORK:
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
ok "t20: the guard-class partition exact over all seven jobs — the five work jobs (push-argocd included: the push- prefix changes no class, D25's byte-equal law) on the prod-or-dev contains() shape, the two push jobs (push-gh + the push-mirrors fan-out) on the prod-only shape, one consistent idiom, no dev-only job, no ROLE == null widening (D13/D14/D15: the unset fail-safe is the contains shape)"

printf 'PASS: forgejo-main-sync checks (%d ok)\n' "$checks"
