#!/usr/bin/env bash
# Offline contract suite for .forgejo/workflows/main-sync.yaml: the static
# invariants that keep the main-sync design safe — the prod-stage guard on
# every job (the repo is hosted on two instances; only the prod one may fan
# main out, and the dev stage firing no job is what stops a push ping-pong),
# plain non-force pushes, destinations and credentials drawn from instance
# vars/secrets rather than file literals, fail-fast run semantics, lab runner
# labels, push-dev being a bare main push with no merge — and from cf-139
# reopen2 (C06, rulings R5/R6) the `sync-fanout` job: the mirror workflow IS
# the webhook and now speaks to the clusters DIRECTLY. t9..t13 pin its shape:
# needs carrying the mirror plus the two builders it gates on (build-
# containers + build-charts — round-5 D59 re-aim: the fan-out fires only
# after GitHub advanced AND both are green; the cf-56 OQ10 fan member,
# push-coder-templates, is NOT in its needs: the fleet release does not
# hold over the external-service publish — the cf-139 race resolution rides
# first position, subsumed unchanged), a
# bare actions/checkout@v7 step (the
# fan-out logic home is scripts/argocd-fanout.py riding the checkout, no
# history needed), one ORG-level Actions secret `secrets.ARGOCD_SYNC_TOKENS`
# referenced exactly once through scope inheritance (the file cannot prove
# scope — the header sentence carries the org placement, the no-var-twin leg
# keeps the repo free of its own key), the unset-skip warn-and-exit-0
# posture, and the RULED exit refinement: config/setup errors go RED through
# the unguarded python call (no `|| true` swallow), runtime failures stay
# soft in the script's own contract. The reopen1 transport dies here: HMAC
# signing, the header family, curl, the payload builder — t10 bans them
# file-wide.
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
#      tests, or reviewing the file before it lands at its tracked path);
#      FANOUT_SCRIPT / FANOUT_ROSTER retarget t13's cross-artifact legs.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${MAIN_SYNC_WF:-.forgejo/workflows/main-sync.yaml}"
FANOUT="${FANOUT_SCRIPT:-scripts/argocd-fanout.py}"
ROSTER="${FANOUT_ROSTER:-scripts/argocd-fanout.json}"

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
PY
then
  fail "t2: see the t2 detail above"
fi
ok "t2: on: carries exactly push.branches == [main] plus workflow_dispatch"

# --- t3: jobs + the two guard classes (D13/D14 re-aim) -----------------------
# The guard model splits into two classes (D13 ruling, D15 house shape):
# the fan's work jobs (build-containers, build-charts, push-coder-templates,
# advance-marker, sync-fanout) run when the executing instance carries the
# prod OR dev role — one consistent contains() shape, unset ROLE still fires
# nothing (the polarity law) — while the three push jobs (push-gh + the two
# backup mirrors, D14) stay prod-only, so only prod pushes out and the
# pushes cannot ping-pong. push-dev is replaced by push-dev-upstream +
# push-proxy-backup (one job per push destination, D15). The byte-exact
# class shapes are pinned so a work job regaining the prod-only form, a push
# job gaining the dev term, or any other idiom form reddens this leg.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t3: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(jobs, dict), 'no jobs: mapping')
JOBS_WORK = {'build-containers', 'build-charts', 'push-coder-templates', 'advance-marker', 'sync-fanout'}
JOBS_PUSH = {'push-gh', 'push-dev-upstream', 'push-proxy-backup'}
JOBS = JOBS_WORK | JOBS_PUSH
need(set(jobs) == JOBS,
     f'jobs keys are {sorted(jobs)}, expected exactly {sorted(JOBS)} (D13/D14: push-dev is replaced by push-dev-upstream + the new push-proxy-backup, one job per push destination, D15; an eighth job or a missing one means an unpinned orchestration surface)')
need('hook-relay' not in raw,
     'the retired hook-relay name survives in the file — the job is renamed to sync-fanout, no relay-era identifier may linger')
GUARD_WORK = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
GUARD_PUSH = "contains(vars.ROLE, 'prod')"
for name in sorted(JOBS):
    want = GUARD_WORK if name in JOBS_WORK else GUARD_PUSH
    need((jobs[name] or {}).get('if') == want,
         f"{name}.if is {(jobs[name] or {}).get('if')!r}, expected {want!r} (byte-exact class shape — a work job regaining the prod-only form, a push job gaining the dev term, or a ${{ }}-wrapped / equality form reddens this leg; D59: sync-fanout carries NO result-function decoration)")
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
ok "t3: exactly eight jobs — the five work jobs byte-guarded contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev') (D13 flip) and the three push jobs byte-guarded contains(vars.ROLE, 'prod') (D14: only prod pushes out), push-dev replaced by push-dev-upstream + push-proxy-backup; no hook-relay residue, no equality-form guard, no ROLE == null widening, no server_url"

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

# --- t5: destinations + credentials -------------------------------------------
# (cf-55 C06) re-pin: the vault-key matrix flips from the relay pair to the
# single tokens secret. Org-scope ruling (2026-11-23): the key is an ORG
# Actions secret inherited by the repo; ${{ secrets.* }} cannot tell the
# scopes apart, so the file-level pins are: exactly-once wiring under
# sync-fanout, NO repo-level twin (vars.ARGOCD_SYNC_TOKENS must stay at
# zero occurrences — the owner's org hygiene keeps the single instance and a
# repo key would silently shadow it), the retired ARGOCD_HOOK_* pair gone
# entirely, and a header sentence that declares the org placement while
# never claiming the repo carries the key. C06 (this ticket) re-aim: the
# PUSH_* matrix follows the D14 push-model — the dev placement REUSED under
# push-dev-upstream, the proxy-backup pair NEW under push-proxy-backup, and
# the header names the proxy-backup placement (owner-mint runbook pattern).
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


def expr_count(key):
    return sum(ln.count(key) for ln in raw.splitlines() if '${{' in ln)


for key, job in (('vars.PUSH_URL_GH', 'push-gh'), ('secrets.PUSH_TOKEN_GH', 'push-gh'),
                 # D14: the dev-repo upstream mirror REUSES the old push-dev
                 # placement (same repo — only the refspec changed, main to
                 # upstream; moved, not duplicated).
                 ('vars.PUSH_URL_DEV', 'push-dev-upstream'), ('secrets.PUSH_TOKEN_DEV', 'push-dev-upstream'),
                 # D15: the distinct Proxy-Backup repo gets its own
                 # owner-minted write-PAT placement pair (minted on the prod
                 # instance, the only writer; the runbook creates it, the
                 # file carries no URL and no token — the law).
                 ('vars.PUSH_URL_PROXY_BACKUP', 'push-proxy-backup'), ('secrets.PUSH_TOKEN_PROXY_BACKUP', 'push-proxy-backup')):
    n = count(key)
    need(n == 1, f'{key} occurs {n} times file-wide, expected exactly once')
    need(key in yaml.dump(jobs.get(job) or {}), f'{key} is not referenced under {job}')
    for other, ojob in jobs.items():
        if other != job:
            need(key not in yaml.dump(ojob or {}), f'{key} is referenced under {other}')

# C06's single vault reference: exactly one ${{ }} wiring, under sync-fanout
# only. The exactly-once count is of WIRING occurrences (lines carrying
# ${{ }}) — the pinned skip-warning TEXT also names the key per the chunk,
# and a second wiring anywhere is still caught.
n = expr_count('secrets.ARGOCD_SYNC_TOKENS')
need(n == 1, f'secrets.ARGOCD_SYNC_TOKENS is wired (${{{{ ... }}}} line) {n} times, expected exactly once — a second wiring means a duplicated or moved env reference')
need('secrets.ARGOCD_SYNC_TOKENS' in yaml.dump(jobs.get('sync-fanout') or {}), 'the tokens secret is not referenced under sync-fanout')
for other, ojob in jobs.items():
    if other != 'sync-fanout':
        need('secrets.ARGOCD_SYNC_TOKENS' not in yaml.dump(ojob or {}), f'the tokens secret is referenced under {other}')

# No var twin, no repo-scope shadow (ORG ruling: the repo must NOT define a
# key of this name; a vars row would also fake the secret's presence).
need(count('vars.ARGOCD_SYNC_TOKENS') == 0, 'vars.ARGOCD_SYNC_TOKENS appears — the tokens are a SECRET only, and the repo must carry no twin of the org-level key (single-instance discipline)')
for key in ('vars.ARGOCD_HOOK_URL', 'secrets.ARGOCD_HOOK_SECRET'):
    need(count(key) == 0, f'{key} still appears — the relay-era vault pair is disposed (C07 removes the keys instance-side; the file may not even mention them)')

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

# Header-comment scope sentence: the tokens secret is declared ORG-level
# (inherited), and no sentence may claim the repo carries it. The reference
# form is scope-blind, so this leg pins the DOC truth, not the resolution.
header = []
for ln in raw.splitlines():
    if ln.strip().startswith('on:'):
        break
    if ln.lstrip().startswith('#'):
        header.append(ln)
hb = "\n".join(header)
need('ARGOCD_SYNC_TOKENS' in hb, 'the header comment never names ARGOCD_SYNC_TOKENS — the instance-keys sentence must describe the single vault secret (C06 header task)')
need(re.search(r"(?i)\borg[- /]?(level|scoped)\b", hb) or re.search(r"(?i)\borg\b[^.\n]{0,60}secret", hb),
     'the header comment carries no org-scope wording for the tokens secret (owner ruling 2026-11-23: ORG-level Actions secret on the prod instance, inherited by the repo — the sentence is the only place the scope can live)')
for claim in (r'(?i)repo[- /]?(level|scoped)[^\n]{0,40}(actions )?secret',
              r'(?i)this repo[^.\n]{0,60}(defines|carries|holds)[^.\n]{0,30}ARGOCD_SYNC_TOKENS'):
    need(not re.search(claim, hb), f'the header comment makes a repo-scope claim about the tokens secret ({claim!r}) — the key lives at org scope; a repo key would shadow it')
# C06 header task: the credentials paragraph names the proxy-backup
# placement pair (owner-mint write PAT on the prod instance — the
# runbook-comment pattern; the file carries no URL and no token, the law).
need('PUSH_URL_PROXY_BACKUP' in hb and 'PUSH_TOKEN_PROXY_BACKUP' in hb,
     'the header comment never names the PUSH_URL_PROXY_BACKUP / PUSH_TOKEN_PROXY_BACKUP placement pair — the credentials paragraph must document the placement the runbook creates on the prod instance (D15: a distinct repo gets its own owner-minted write PAT)')
PY
then
  fail "t5: see the t5 detail above"
fi
ok "t5: each PUSH_URL_*/PUSH_TOKEN_* key exactly once under its own job (GH under push-gh; DEV REUSED under push-dev-upstream; the PROXY_BACKUP pair under push-proxy-backup); secrets.ARGOCD_SYNC_TOKENS wired exactly once under sync-fanout only with no vars twin and no ARGOCD_HOOK_* residue; header declares the ORG-level scope without a repo claim and names the proxy-backup placement; no URL literal, no reserved-prefix key, no automatic-token push"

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

# --- t7: runner labels ------------------------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}

for name, job in jobs.items():
    label = (job or {}).get('runs-on')
    if label not in LABELS:
        print(f'FAIL: t7: {name}.runs-on is {label!r}, not one of {sorted(LABELS)}', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t7: see the t7 detail above"
fi
ok "t7: every job runs on an advertised lab runner label"

# --- t8: the two backup pushes' hygiene + the R1/R2 refspec ban (C06 re-aim) ---
# D14 replaced the old push-dev main-to-main mirror with two prod-only
# upstream-branch backup pushes (D15: one job per push destination). Per
# backup job: a fetch-depth 0 checkout, ONE plain non-force push statement
# with the refspec EXACTLY HEAD:refs/heads/upstream (R2), no merge /
# branch / checkout -B logic, no force spelling. The R1/R2 ban: the
# main:main shape D14 replaced must not survive — the refs/heads/main push
# target is allowed under push-gh ONLY (the GitHub mirror); a mutation
# re-planting a :main refspec in either backup job reddens. The mirrors
# are not gates: no needs: list may reference them (D15: a red mirror push
# stays isolated — it holds nothing).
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
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
BACKUPS = ('push-dev-upstream', 'push-proxy-backup')
for name in BACKUPS:
    job = jobs.get(name)
    if not isinstance(job, dict):
        print(f'FAIL: t8: no {name} job (D14: the old push-dev main-to-main mirror is replaced by the two upstream-branch backup pushes, D15 one job per destination)', file=sys.stderr)
        sys.exit(1)
    steps = job.get('steps') or []
    if not any(isinstance(s, dict) and str(s.get('uses', '')).startswith('actions/checkout@') for s in steps):
        print(f'FAIL: t8: {name} has no actions/checkout step', file=sys.stderr)
        sys.exit(1)
    co = next(s for s in steps if isinstance(s, dict) and str(s.get('uses', '')).startswith('actions/checkout@'))
    fd = (co.get('with') or {}).get('fetch-depth')
    if not (type(fd) is int and fd == 0 or fd == '0'):
        print(f'FAIL: t8: {name} checkout fetch-depth is {fd!r}, expected 0 (the law — a one-commit clone cannot negotiate a non-force push)', file=sys.stderr)
        sys.exit(1)
    runs = '\n'.join(str(s.get('run', '')) for s in steps if isinstance(s, dict) and 'run' in s)
    push_stmts = [ln.split('#', 1)[0].strip() for ln in runs.splitlines()
                  if re.search(r'git\s+push', ln) and not ln.strip().startswith('#')]
    if len(push_stmts) != 1:
        print(f'FAIL: t8: {name} carries {len(push_stmts)} push statements, expected exactly one plain push (D15: one push statement per backup job — a red mirror stays isolated)', file=sys.stderr)
        sys.exit(1)
    stmt = push_stmts[0]
    if 'HEAD:refs/heads/upstream' not in stmt:
        print(f'FAIL: t8: {name} does not push the HEAD:refs/heads/upstream refspec (D14: prod-main content to the upstream branch — never a :main refspec to a backup target, R1/R2)', file=sys.stderr)
        sys.exit(1)
    for bad in ('git merge', 'git branch', 'checkout -B'):
        if bad in runs:
            print(f'FAIL: t8: {name} run blocks carry branch/merge logic: {bad!r}', file=sys.stderr)
            sys.exit(1)
    for bad in ('--force', '+refs', 'git push -f'):
        if bad in runs:
            print(f'FAIL: t8: {name} carries a force spelling: {bad!r} (plain push, never force, refusal-classify)', file=sys.stderr)
            sys.exit(1)
# The R1/R2 ban: the main:main shape D14 replaced must not survive anywhere.
if 'main:main' in raw:
    print('FAIL: t8: main:main appears in the workflow — the old prod-to-dev mirror shape D14 replaced (a :main refspec to a backup target is the exact re-plant this leg fences)', file=sys.stderr)
    sys.exit(1)
for name, j in jobs.items():
    if name != 'push-gh' and 'HEAD:refs/heads/main' in yaml.dump(j or {}):
        print(f'FAIL: t8: HEAD:refs/heads/main is pushed under {name} — the refs/heads/main target is allowed under push-gh ONLY (the GitHub mirror; R1/R2)', file=sys.stderr)
        sys.exit(1)
# The backup pushes are mirrors, not gates: no needs: list may reference
# them (D15: a red mirror stays isolated — it holds nothing).
for name in BACKUPS:
    for jn, j in jobs.items():
        if name in ((j or {}).get('needs') or []):
            print(f'FAIL: t8: {jn}.needs references {name} — the backup mirrors are not gates (D15: a red mirror push stays isolated from the gate)', file=sys.stderr)
            sys.exit(1)
PY
then
  fail "t8: see the t8 detail above"
fi
ok "t8: push-dev-upstream + push-proxy-backup — each a fetch-depth 0 checkout and ONE plain non-force push with refspec exactly HEAD:refs/heads/upstream (R2), no merge/branch logic, no force spelling; the R1/R2 ban (main:main gone, HEAD:refs/heads/main under push-gh ONLY); the mirrors are not gates (no needs: list references them)"

# --- t9: sync-fanout job shape ------------------------------------------------------
# (cf-55 C06) checkout-leg flip: the relay job had zero uses: steps; the
# fan-out runs repo-side scripts, so the job carries EXACTLY one bare
# actions/checkout@v7 — bare because the fan-out needs no history (the push
# jobs' fetch-depth: 0 exists for push negotiation only). The needs list
# keeps the race resolution byte-true (cf-139 R1 option (c), the D59 hard
# gate). C06 (this ticket) re-aim: the if pin moves to the D13 work-class
# guard; the needs pin stays byte-identical (the backup mirrors are not
# gates — they are not in it).
if ! python3 - "$WF" <<'PY'
import sys, yaml

GUARD = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t9: {msg}', file=sys.stderr)
        sys.exit(1)


job = jobs.get('sync-fanout')
need(isinstance(job, dict), 'no sync-fanout job (C06: the fan-out job replaces the relay trigger)')
# D59 owner ruling (supersedes the D54 tolerance recommendation): the
# fan-out HARD-GATES on the two called builders — plain needs, the D13
# work-class guard if. push-gh stays in the list (the cf-139 race gate SUBSUMED,
# unchanged in effect).
need(job.get('needs') == ['push-gh', 'build-containers', 'build-charts'],
     f'needs is {job.get("needs")!r}, expected exactly ["push-gh", "build-containers", "build-charts"] — the owner verbatim: sync-fanout waits until it BUILDS successfully (D59); the ordering leg of R1 option (c) rides first position; byte-identical through the C06 flip (the backup mirrors are not gates — they are not in it)')
ifv = str(job.get('if') or '')
need(ifv == GUARD, f'if is {job.get("if")!r}, expected {GUARD!r} exact bytes — the D13 work-class guard (the fan-out runs on the prod AND dev stages; D59: the always()-era exemption is VOID — the hard gate is the needs list alone)')
for badtok in ('always(', 'failure(', 'cancelled(', 'success('):
    need(badtok not in ifv,
         f'the fanout if carries the result-function token {badtok!r} — a reintroduced tolerance shape makes builder-red sync anyway, exactly what the D59 hard gate forbids (the needs-graph alone is the gate; t17 executes the truth table)')
need(job.get('runs-on') in LABELS, f'runs-on is {job.get("runs-on")!r}, not a lab label')
steps = job.get('steps') or []
need(steps, 'sync-fanout has no steps')
uses = [s for s in steps if isinstance(s, dict) and 'uses' in s]
need(len(uses) == 1, f'{len(uses)} uses: steps — the job carries EXACTLY one checkout (any second action, or none, deviates from the C06 job task)')
step = uses[0]
need(str(step.get('uses')) == 'actions/checkout@v7', f'the checkout is {step.get("uses")!r}, expected exactly actions/checkout@v7 (the file pins action majors like its neighbors)')
need(not step.get('with'), 'the checkout step carries a with: block — the fan-out needs no fetch-depth: 0 history; a shallow default clone is the pinned shape (push jobs need history, this one does not)')
need(any(isinstance(s, dict) and s.get('name') == 'diag' for s in steps),
     'no diag step (neighbors carry one; it echoes ROLE for instance-side debugging)')
diag = next(s for s in steps if isinstance(s, dict) and s.get('name') == 'diag')
need('vars.ROLE' in str(diag.get('run', '')) and 'ROLE=' in str(diag.get('run', '')),
     f'diag step does not echo ROLE like its neighbors: {diag.get("run")!r:.120}')
runs = [s.get('run') for s in steps if isinstance(s, dict) and s.get('run')]
need(runs, 'sync-fanout has no run block')
need(all(str(r).lstrip().startswith('set -euo pipefail') for r in runs),
     'a sync-fanout run block does not start with set -euo pipefail (t6 shape, job-local)')
PY
then
  fail "t9: see the t9 detail above"
fi
ok "t9: sync-fanout needs == [push-gh, build-containers, build-charts] (D59 hard gate, cf-139 ordering subsumed — byte-identical, the mirrors are not gates), its if byte-equals the D13 work-class guard with NO result-function token, lab label, exactly one bare actions/checkout@v7 as its sole uses: step, a ROLE-echoing diag step and set -euo pipefail run heads (C06 re-aim; cf-55 C06 checkout flip)"

# --- t10: forbidden patterns, file-wide (C06 AC2) ---------------------------------
# The reopen1 transport is dead weight in the reopen2 shape: with no inbound
# surface and no HTTP client step there is nothing to sign, no header family
# to send, no payload to build. The set widens per the plan: the shipped
# hub/forge dialect literals plus the entire relay-era tooling (openssl
# signing, curl, the payload builder) and the retired key/job names.
if ! python3 - "$WF" <<'PY'
import sys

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
):
    n = raw.count(pat)
    need(n == 0, f'{pat!r} occurs {n} time(s) file-wide, expected zero ({why})')
PY
then
  fail "t10: see the t10 detail above"
fi
ok "t10: zero HMAC/header/crypto/payload/curl/relay-key/hook-relay literals anywhere — the transport layer is fully gone from the file (C06 AC2)"

# --- t11: contract tokens in the job (C06 AC4/AC5) --------------------------------
# The pinned invocation IS the offline contract between C06 and C05's script
# (path, flags, env names). Tokens travel env-only: a --token flag or an
# interpolation of the secret into a run body would land the value in the
# step script file the runner writes ([27][29] doctrine) — t5 counts the one
# ${{ }} wiring; this leg bars the secret from the bodies and argv entirely.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw)).get('jobs') or {}
job = jobs.get('sync-fanout') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t11: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(job, dict) and job, 'no sync-fanout job (t9 already reddened if C06 is missing; t11 needs it too)')
runs = [str(s.get('run')) for s in (job.get('steps') or []) if isinstance(s, dict) and s.get('run')]
blob = "\n".join(runs)

env_kv = {}
for src in [job.get('env') or {}] + [s.get('env') or {} for s in (job.get('steps') or []) if isinstance(s, dict)]:
    for k, v in src.items():
        env_kv[k] = str(v)
# env map: the secret reaches the job ONLY as an env mapping (never a run
# interpolation), and the context refs are the pinned pair.
need('ARGOCD_SYNC_TOKENS' in env_kv, 'env key ARGOCD_SYNC_TOKENS is not set — the vault secret must arrive via an env: mapping (secrets interpolated into run bodies land in the step script file, [27][29])')
need('secrets.ARGOCD_SYNC_TOKENS' in env_kv.get('ARGOCD_SYNC_TOKENS', ''), f'env ARGOCD_SYNC_TOKENS is {env_kv.get("ARGOCD_SYNC_TOKENS")!r}, expected to reference secrets.ARGOCD_SYNC_TOKENS')
# C04 re-aim: EVT_REF moved to the forgejo.event.ref sub-context (fleet-proven);
# GH_REF stays the documented github.ref compat fallback (no proven forgejo.ref
# sibling — DECISIONS D4) with the REF chain byte-unchanged.
need('forgejo.event.ref' in env_kv.get('EVT_REF', ''), 'EVT_REF is not wired to forgejo.event.ref (C04 task 2: the event.* sub-context family is fleet-proven)')
n = len(re.findall(r'github\.event\.ref(?![0-9A-Za-z_])', raw))
need(n == 0, f'github.event.ref occurs {n} time(s) file-wide, expected zero (C04: the event.* sub-context moved to forgejo.*)')
n = len(re.findall(r'forgejo\.event\.ref(?![0-9A-Za-z_])', raw))
need(n == 1, f'forgejo.event.ref occurs {n} time(s) file-wide, expected exactly once (the single EVT_REF binding site)')
need('github.ref' in env_kv.get('GH_REF', ''), 'GH_REF is not wired to github.ref (the documented compat fallback — no proven forgejo.ref sibling, DECISIONS D4; C04 keeps it)')
# Secrets are env-only: an interpolated ${{ secrets.* }} inside a run body
# lands the literal value in the step script file the runner writes
# ([27][29] doctrine). vars.* interpolation stays legal (the diag neighbors
# echo ROLE that way).
for ln in blob.splitlines():
    if ln.lstrip().startswith('#'):
        continue
    need('${{ secrets' not in ln and 'secrets.' not in ln,
         f'run body line interpolates a secret expression: {ln.strip()[:100]!r} — the vault value comes in through env maps only')

# the invocation: script path + roster + ref flag, byte-pattern per the plan.
m = re.search(r'python3 scripts/argocd-fanout\.py --config scripts/argocd-fanout\.json --ref "\$REF"', blob)
need(bool(m), 'no invocation line matching the pinned contract: python3 scripts/argocd-fanout.py --config scripts/argocd-fanout.json --ref "$REF" (the flags/path ARE the C05↔C06 interface)')
invocation_lines = [ln for ln in blob.splitlines() if 'argocd-fanout.py' in ln and not ln.strip().startswith('#')]
need(invocation_lines, 'no argocd-fanout.py invocation line found')
for ln in invocation_lines:
    need('ARGOCD_SYNC_TOKENS' not in ln, f'the invocation line references the vault key ({ln.strip()[:100]!r}) — tokens are env-mapped to the STEP, never passed per-call')
    need('--token' not in ln, f'the invocation passes a --token flag — banned by the CLI contract (plan: tokens ONLY from the environment)')

# REF fallback chain: dispatch pushes may carry no event ref (build-charts.yaml:96
# context-quirk precedent) — the chain is pinned exactly.
need(re.search(r'REF="\$\{EVT_REF:-\$\{GH_REF:-refs/heads/main\}\}"', blob),
     'no REF="${EVT_REF:-${GH_REF:-refs/heads/main}}" fallback chain — dispatch/first-push runs must resolve main, not fan out on an empty ref')
PY
then
  fail "t11: see the t11 detail above"
fi
ok 't11: env mapping of the tokens secret + EVT_REF (forgejo.event.ref) / GH_REF (github.ref compat fallback) context wiring, no action-expression interpolation inside run bodies, the byte-pinned invocation (path/config/ref, no --token, no per-call key), and the exact REF fallback chain (C06 AC4/AC5; C04 re-aim)'

# --- t12: posture (C06 AC6, ruled exit refinement) ---------------------------------
# Unset vault => warn (with the org-worded line pinned byte-true so operators
# and the runbook grep it) and exit 0 — the not-yet-filled vault is a designed
# state. The shipped "no exit 1 anywhere" leg DIES with the reopen1 doctrine:
# setup errors are the ruled RED lane, so the guard must not swallow them —
# no written exit 1, no `|| true` / `|| echo` on the python call, and the call
# must not hide in a command substitution.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t12: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(job, dict) and job, 'no sync-fanout job')
runs = [str(s.get('run')) for s in (job.get('steps') or []) if isinstance(s, dict) and s.get('run')]
blob = "\n".join(runs)

need(re.search(r'-z\s*"?\$\{?ARGOCD_SYNC_TOKENS', blob), 'no `-z $ARGOCD_SYNC_TOKENS` unset guard — an unfilled vault must warn and skip, never fail the mirror (R1 warn-not-break)')
WARN = ('::warning::sync-fanout not configured (org-level Actions secret '
        'ARGOCD_SYNC_TOKENS absent) — fan-out skipped, manual sync or the '
        'next push covers it')
need(WARN in blob, f'the unset-skip warning is not the pinned byte-true line (runbook §4/§7 and the operator grep depend on it):\nexpected: {WARN!r}')
need(re.search(r'exit 0\b', blob), 'no exit 0 on the skip path — unset must leave the job green')
need('exit 1' not in blob, 'a written exit 1 appears — the script owns the config-red exit code; the run body must not hand-write failures')
need('|| true' not in blob, 'a `|| true` swallow appears — it would push the ruled config-error class back into the silent lane (DECISIONS 2026-11-23 exit-posture refinement)')
for ln in blob.splitlines():
    if 'argocd-fanout.py' in ln and not ln.strip().startswith('#'):
        need('||' not in ln, f'the python call is guarded on this line ({ln.strip()[:100]!r}) — it must run UN-guarded under set -euo pipefail so config errors reach the job exit code')
        need(not re.search(r'=\$\(.*argocd-fanout\.py', ln), f'the python call sits in a command substitution ({ln.strip()[:100]!r}) — its exit code must reach the step, not be captured and dropped')
PY
then
  fail "t12: see the t12 detail above"
fi
ok "t12: unset-token guard warns with the exact org-worded line and exits 0; no exit 1, no || true, the python call is unguarded and not captured — config errors go red, unset stays green (C06 AC6, ruled posture)"

# --- t13: syntax + cross-artifact compile (C06 AC1) --------------------------------
# bash -n every extracted run block (the shipped leg, kept) plus the two
# artifacts the job calls: the fan-out script compiles and the roster parses.
# The py_compile/json legs are GREEN from C05 onward (they are the wave gate);
# a regression here means C06 wired a path that does not build.
if ! python3 - "$WF" "$FANOUT" "$ROSTER" <<'PY'
import json
import os
import subprocess
import sys
import tempfile
import yaml

wf, fanout, roster = sys.argv[1:4]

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

if not os.path.isfile(fanout):
    print(f'FAIL: t13: {fanout} absent — the job invokes a script that does not exist (C05 must land first; this leg turns green at C05 and may not regress)', file=sys.stderr)
    sys.exit(1)
rc = subprocess.run([sys.executable, '-m', 'py_compile', fanout], capture_output=True, text=True)
if rc.returncode != 0:
    print(f'FAIL: t13: py_compile rejected {fanout}: {rc.stderr.strip()[:300]}', file=sys.stderr)
    sys.exit(1)
try:
    json.load(open(roster))
except Exception as e:
    print(f'FAIL: t13: the roster {roster} does not parse as JSON: {e}', file=sys.stderr)
    sys.exit(1)
print('ok: t13 — %d run blocks pass bash -n; the fan-out script compiles; the roster parses' % len(runs))
PY
then
  fail "t13: see the t13 detail above"
fi
ok "t13: all run blocks are syntactically valid bash, scripts/argocd-fanout.py py_compiles, and the roster JSON parses (C06 AC1 + cross-artifact gate)"

# --- t14: the three CALLED builder jobs, byte-pinned (C15 §B/§D + C04) -------
# Exact same-repo uses: paths, secrets: inherit, the ROLE guard (t3 loop),
# runs-on label, and NO with: inputs (the builders resolve everything from
# the caller context — inputs stay the documented #56 option). The OQ10
# ruling adds the third called builder: push-coder-templates calls
# coder-template-push.yaml (the workflow is a fan member, not a standalone
# push trigger — its push arm is retired, the fan is the trigger).
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t14: {msg}', file=sys.stderr)
        sys.exit(1)


for jn, target in (('build-containers', 'build-containers.yaml'), ('build-charts', 'build-charts.yaml'),
                  ('push-coder-templates', 'coder-template-push.yaml')):
    job = jobs.get(jn)
    need(isinstance(job, dict), f'no {jn} job — main-sync does not yet call the builder (C15 §B / C04 OQ10; authored-red until the orchestration lands)')
    uses = str(job.get('uses') or '')
    # The docs same-repo form is ./.forgejo/workflows/x.yaml; the chunk
    # prose spells ././.forgejo/... — both are the identical relative path,
    # so the CLASS is pinned strictly and the spelling is dev's.
    need(re.fullmatch(r'\./(?:\./)?\.forgejo/workflows/' + re.escape(target), uses),
         f'{jn}.uses is {uses!r}, expected the same-repo relative path onto .forgejo/workflows/{target} (exact, no owner/repo@ref form, no URL)')
    need(job.get('secrets') == 'inherit', f'{jn}.secrets is {job.get("secrets")!r}, expected inherit (the builders read their own vault keys through the caller)')
    need(not job.get('with'), f'{jn} carries with: inputs — C15/C04 declare no inputs; everything resolves from the caller context (the called workflow needs none — its detection reads the event payload + the shared marker)')
    need(job.get('runs-on') in LABELS, f'{jn}.runs-on is {job.get("runs-on")!r}, not a lab label')
PY
then
  fail "t14: see the t14 detail above"
fi
ok "t14: build-containers/build-charts/push-coder-templates are called jobs with exact same-repo uses: paths onto the three .forgejo/workflows files, secrets: inherit, no with: inputs, lab labels (C15 §B + C04 OQ10 fan member, AC4)"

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

# --- t17: the D59 fan-out truth table, executed over the parsed graph -----------
# Structural simulation of the Actions needs semantics (no live Actions):
# every listed need must SUCCEED for the dependent job to run, UNLESS the
# job's own if: carries a result function (the banned shape). Per-row
# expectations are EXPLICIT (the C04 re-pin — the asymmetries are the point):
# all-green RUNS both; containers-red / charts-red / both-red skip BOTH;
# coder-red skips the aggregate but NOT sync-fanout (our job is NOT in its
# needs — the fleet release does not hold over the external-service
# publish); pushgh-failed skips sync-fanout (the cf-139 gate subsumed) but
# NOT the aggregate (push-gh is not a builder — the marker advance does not
# hold over a GitHub push failure). The three push jobs (push-gh + the two
# backup mirrors, D14) carry NO needs: unconditional siblings in every row
# — the gate is ONLY the fan-out step (D14: prod pushes out; the mirrors
# are not gates).
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
GUARD = "contains(vars.ROLE, 'prod')"


def need(cond, msg):
    if not cond:
        print(f'FAIL: t17: {msg}', file=sys.stderr)
        sys.exit(1)


for name in ('sync-fanout', 'advance-marker', 'push-gh', 'push-dev-upstream', 'push-proxy-backup', 'push-coder-templates'):
    need(name in jobs, f't17 needs the {name} job parsed (t3/t15 own their shapes; the simulation needs them present)')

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
# (label, states, sync-fanout expect, aggregate expect) — the explicit
# per-row table (C04 re-pin): the coder row and the pushgh row carry
# DIFFERENT fan/aggregate expectations, which is the whole point of the
# OQ10 gate split.
CASES = [
    ('all-green', ALL, 'runs', 'runs'),
    ('containers-red', dict(ALL, **{'build-containers': 'failure'}), 'skipped', 'skipped'),
    ('charts-red', dict(ALL, **{'build-charts': 'failure'}), 'skipped', 'skipped'),
    ('coder-red', dict(ALL, **{'push-coder-templates': 'failure'}), 'runs', 'skipped'),
    ('both-red', dict(ALL, **{'build-containers': 'failure', 'build-charts': 'failure'}), 'skipped', 'skipped'),
    ('pushgh-failed', dict(ALL, **{'push-gh': 'failure'}), 'skipped', 'runs'),
]
for label, states, fan_expect, adv_expect in CASES:
    fan_got = simulates('sync-fanout', states)
    need(fan_got == fan_expect,
         f'the truth table says sync-fanout {fan_got} for {label}, expected {fan_expect} (D59: builder-red BLOCKS the fan-out; C04: coder-red does NOT — the fleet release does not hold over the external-service publish; an if: that re-grew a result function or a needs entry flips these rows red)')
    adv_got = simulates('advance-marker', states)
    need(adv_got == adv_expect,
         f'the aggregate advance reads {adv_got} for {label}, expected {adv_expect} (needs the three builders green; a red coder leg holds the shared marker, the next fan re-covers; pushgh-failed does NOT hold the marker — the GitHub push is not a builder; marker-red-unmoved is the re-cover law)')
    # Unconditional siblings run through every builder outcome.
    for mirror in ('push-gh', 'push-dev-upstream', 'push-proxy-backup'):
        need(simulates(mirror, states) == 'runs',
             f'{mirror} is not an unconditional sibling under {label} — the gate is ONLY the fan-out step (owner ruling D59)')
PY
then
  fail "t17: see the t17 detail above"
fi
ok "t17: executed needs-graph truth table over the parsed file — all-green RUNS both, containers-red/charts-red/both-red skip both, coder-red skips the aggregate but NOT sync-fanout (our job is not in its needs), pushgh-failed skips sync-fanout but NOT the aggregate, the three push jobs unconditional siblings in every row (D59 hard gate + C04 OQ10 gate split + D14 backup replacement, structural simulation)"

# --- t18: comment line-anchor liveness (scout §C anti-pattern killer) ------------
# Stale build-charts.yaml:NN cites in comments go silently red-free — the
# pre-rename :54→:57 anchor shift is the cautionary tale; C14 inserts a step
# the anchor and C15 moves lines again. This leg PARSES every NN cite in the
# workflow comment AND in this suite's own messages, then reads the live
# build-charts.yaml line: it must carry the EVENT_SHA env pair the cite
# names. Red-free staleness becomes red here.
if ! python3 - "$WF" "$0" <<'PY'
import re, sys

wf, suite = sys.argv[1:3]
targets = []
for src in (wf, suite):
    try:
        text = open(src).read()
    except OSError:
        continue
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
        print(f'FAIL: t18: {src} cites build-charts.yaml:{n} but that line is {line.strip()[:80]!r} — after the marker-step insertions the EVENT_SHA pair moved; RE-CITE in the same commit (scout §C: stale anchors go silently red-free without this leg)', file=sys.stderr)
        sys.exit(1)
print(f'  ({len(targets)} anchor cite(s) verified live)')
PY
then
  fail "t18: see the t18 detail above"
fi
ok "t18: every build-charts.yaml:<line> cite (workflow comment + this suite's messages) resolves to the live EVENT_SHA env pair — stale line anchors can no longer land red-free (scout §C; C14/C15 anchor re-derivation enforced)"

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
# contains() shape, the three push jobs on the prod-only shape, one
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


WORK = ('build-containers', 'build-charts', 'push-coder-templates', 'advance-marker', 'sync-fanout')
PUSH = ('push-gh', 'push-dev-upstream', 'push-proxy-backup')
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
ok "t20: the guard-class partition exact over all eight jobs — the five work jobs on the prod-or-dev contains() shape, the three push jobs on the prod-only shape, one consistent idiom, no dev-only job, no ROLE == null widening (D13/D14/D15: the unset fail-safe is the contains shape)"

printf 'PASS: forgejo-main-sync checks (%d ok)\n' "$checks"
