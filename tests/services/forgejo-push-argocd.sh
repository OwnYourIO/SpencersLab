#!/usr/bin/env bash
# Offline + executed-offline contract suite for
# .forgejo/workflows/push-argocd.yaml (cf-159 C07 Task 2, D25/D29 — the
# sync-fanout extraction). Suite home per the D29b pairing law; the legs
# moved out of forgejo-main-sync.sh (t5-half vault, t9 steps, t11 invocation,
# t12 posture, t13 cross-artifact) take the a1..a9 homes here.
#
# The workflow WRAPS the ruled mechanism untouched (D25): scripts/argocd-fanout.py
# + scripts/argocd-fanout.json + the org-level ARGOCD_SYNC_TOKENS secret are
# NOT rewritten; the FANOUT_SCRIPT/FANOUT_ROSTER retargets exist so the
# executed legs can point at copies, never at the tracked files' bytes.
#
# The pair that fences D29c: the script's parse_vault enforces roster/vault
# SET EQUALITY BOTH directions (roster-without-token red, token-without-roster
# red — argocd-fanout.py names RESEARCH Implications 4), so the list arm's
# roster projection and its vault-record projection are ONE operation. a8
# proves the trap is real on the shipped script; a9 fences the workflow's
# projection against it. A filtered roster with an unfiltered vault (or the
# reverse) reddens the real --check — the executed pairing teeth.
#
# Pins, by leg (AC trace: a1[AC3 shape] a2[AC3 triggers+D31 names]
# a3[AC3/D13 guard] a4[AC3 moved-t9 steps] a5[AC3 moved-t5 vault]
# a6[AC3 moved-t11 invocation + D29c scratch-only] a7[AC3 moved-t12 posture]
# a8[moved-t13 cross-artifact + pairing trap] a9[D29c grammar executed]):
# the inner job keeps the sync-fanout identity (D29a — the comments narrate
# it); the caller-side needs/if bytes live in forgejo-main-sync.sh t9.
# D31 (expansion): jobs carry unique name: fields; the runs-on ban fences the
# main-sync wrappers, not this callee's lab-labelled inner job.
#
# RED-FIRST by design: push-argocd.yaml is authored by C07 dev (the tree's
# sync-fanout is still inline), so a1 reddens on existence; the a8 executed
# pairing/trap legs run against the TODAY scripts and are green now — they
# must stay green.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-push-argocd.sh
# Env: PUSH_ARGOCD_WF=<path> retargets the workflow (pre-C07 proxy checks);
#      FANOUT_SCRIPT / FANOUT_ROSTER retarget the cross-artifact copies.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${PUSH_ARGOCD_WF:-.forgejo/workflows/push-argocd.yaml}"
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

# --- a1: shape ------------------------------------------------------------
[ -f "$WF" ] || fail "a1: $WF does not exist (C07 Task 2 extracts the inline sync-fanout; red-first by design)"
python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' "$WF" \
  || fail "a1: $WF does not parse as YAML"
if ! python3 - "$WF" <<'PY'
import os, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
runs = [str(s['run']) for j in jobs.values() for s in ((j or {}).get('steps') or [])
        if isinstance(s, dict) and s.get('run')]
if not runs:
    print('FAIL: a1: the file carries no run blocks', file=sys.stderr)
    sys.exit(1)
for r in runs:
    fd, path = tempfile.mkstemp(prefix='pushargocd-', suffix='.sh',
                                dir=os.environ.get('TMPDIR', '/tmp/opencode'))
    with os.fdopen(fd, 'w') as f:
        f.write(r)
    rc = subprocess.run(['bash', '-n', path], capture_output=True, text=True)
    os.unlink(path)
    if rc.returncode != 0:
        print(f'FAIL: a1: bash -n rejected a run block: {rc.stderr.strip()[:200]}', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "a1: see the a1 detail above"
fi
ok "a1: $WF exists, parses as YAML, and every run block passes bash -n"

# --- a2: triggers + name pins ----------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

doc = yaml.safe_load(open(sys.argv[1]))
trig = doc.get(True) or doc.get('on')
jobs = (doc or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: a2: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(trig, dict), 'no top-level on: mapping')
need(set(trig) == {'workflow_call', 'workflow_dispatch'},
     f'on: keys are {sorted(map(str, trig))}, expected exactly workflow_call + workflow_dispatch (D25: extraction symmetric with push-mirrors — family symmetry holds)')
for arm in ('workflow_call', 'workflow_dispatch'):
    blk = trig[arm] if isinstance(trig[arm], dict) else {}
    sel = (blk.get('inputs') or {}).get('select')
    need(isinstance(sel, dict) and sel.get('type') == 'string' and sel.get('default') == '',
         f'{arm}.inputs.select is {sel!r}, expected a string defaulting to "" (D29c: items are the roster cluster names; D21 grammar; D27: the input is the workflow\'s OWN)')
    desc = str((sel or {}).get('description') or '').lower()
    need(('cluster' in desc or 'target' in desc or 'roster' in desc) and 'all' in desc and 'comma' in desc,
         f'{arm}.inputs.select description {desc!r} must name the cluster-target domain and carry the comma grammar (D29c/D21)')
need(str(doc.get('name') or '') == 'Push ArgoCD syncs',
     f'workflow display name is {doc.get("name")!r}, expected "Push ArgoCD syncs" (C07 Task 2)')
names = [str((j or {}).get('name') or '') for j in jobs.values()]
need(names and all(names), f'jobs without a name: field: {sorted(jobs)} (D31: unique job name fields are the expansion display rows)')
need(len(set(names)) == len(names), f'job name fields not unique: {names}')
PY
then
  fail "a2: see the a2 detail above"
fi
ok "a2: on: = {workflow_call, workflow_dispatch} both carrying select (cluster-target grammar in the description), display name 'Push ArgoCD syncs', unique job name: fields (D25/D29c/D31)"

# --- a3: the inner job keeps the sync-fanout identity + work-class guard -------
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
GUARD = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: a3: {msg}', file=sys.stderr)
        sys.exit(1)


need(len(jobs) == 1, f'{len(jobs)} jobs, expected exactly ONE inner job (C07 Task 2: the sync-fanout job block moves whole)')
job = jobs.get('sync-fanout')
need(isinstance(job, dict), f'job keys are {sorted(jobs)}, expected the inner job named sync-fanout (D29a: the identity travels with the steps and comments — the operator grep for the mechanism stays)')
ifv = str(job.get('if') or '')
need(ifv == GUARD,
     f'sync-fanout.if is {job.get("if")!r}, expected {GUARD!r} exact bytes — the D13 work-class guard survives the move (the push- prefix on the CALLER name does NOT move it to prod-only; the dev-stage fan-out is D13 design intent — a prod-only flip here reddens exactly as the t3/t9 two-class pins do)')
need(ifv != "contains(vars.ROLE, 'prod')",
     'the moved guard narrowed to prod-only (mutation tooth: D25 keeps the if BYTE-EQUAL)')
for badtok in ('always(', 'failure(', 'cancelled(', 'success('):
    need(badtok not in ifv, f'the if carries the result-function token {badtok!r} (no always()-class decoration anywhere — a failed call reddens the wrapper, the aggregate semantics unchanged)')
need(job.get('runs-on') in LABELS, f'runs-on is {job.get("runs-on")!r}, not a lab label (the callee job schedules on its own label under expansion)')
PY
then
  fail "a3: see the a3 detail above"
fi
ok "a3: exactly one inner job sync-fanout, if byte-equal the D13 work-class guard (prod-only flip reddens), no result functions, lab label (D29a/D25/D13)"

# --- a4: steps shape (the moved t9) -------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
job = (jobs.get('sync-fanout') or {})
steps = job.get('steps') or []


def need(cond, msg):
    if not cond:
        print(f'FAIL: a4: {msg}', file=sys.stderr)
        sys.exit(1)


uses = [s for s in steps if isinstance(s, dict) and 'uses' in s]
need(len(uses) == 1, f'{len(uses)} uses: steps — the job carries EXACTLY one checkout (the moved t9: any second action deviates from the C06 job task)')
need(str(uses[0].get('uses')) == 'actions/checkout@v7', f'the checkout is {uses[0].get("uses")!r}, expected exactly actions/checkout@v7')
need(not uses[0].get('with'),
     'the checkout carries a with: block — the fan-out needs no history (the no-fetch-depth t9 law travels with the steps; push jobs need history, this one does not)')
need(any(isinstance(s, dict) and s.get('name') == 'diag' for s in steps), 'no diag step')
diag = next(s for s in steps if isinstance(s, dict) and s.get('name') == 'diag')
need('vars.ROLE' in str(diag.get('run', '')) and 'ROLE=' in str(diag.get('run', '')),
     f'diag does not echo ROLE like its neighbors: {diag.get("run")!r:.120}')
runs = [s.get('run') for s in steps if isinstance(s, dict) and s.get('run')]
need(runs, 'the job has no run block')
need(all(str(r).lstrip().startswith('set -euo pipefail') for r in runs),
     'a run block does not open with set -euo pipefail (t6-class, file-scoped now)')
PY
then
  fail "a4: see the a4 detail above"
fi
ok "a4: exactly one BARE actions/checkout@v7 (no with:), ROLE-echoing diag, every run block opens set -euo pipefail — the moved t9 steps-shape legs byte-true in their new home"

# --- a5: vault pins (the moved t5-half) ------------------------------------------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw)
jobs = (doc or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: a5: {msg}', file=sys.stderr)
        sys.exit(1)


def count(key):
    return len(re.findall(re.escape(key) + r'(?![0-9A-Za-z_])', raw))


def expr_count(key):
    return sum(ln.count(key) for ln in raw.splitlines() if '${{' in ln)


n = expr_count('secrets.ARGOCD_SYNC_TOKENS')
need(n == 1, 'secrets.ARGOCD_SYNC_TOKENS wiring lines = %d, expected exactly once — a second wiring means a duplicated or moved env reference (the org ruling: one vault input)' % n)
job = jobs.get('sync-fanout') or {}
need('secrets.ARGOCD_SYNC_TOKENS' in yaml.dump(job), 'the tokens secret is not wired under the sync-fanout job')
for other, ojob in jobs.items():
    if other != 'sync-fanout':
        need('secrets.ARGOCD_SYNC_TOKENS' not in yaml.dump(ojob or {}), f'the tokens secret is referenced under {other}')
need(count('vars.ARGOCD_SYNC_TOKENS') == 0,
     'vars.ARGOCD_SYNC_TOKENS appears — the tokens are a SECRET only and the repo carries no twin of the org-level key (the no-vars-twin rule migrated with the mechanism: a secrets reference cannot distinguish scopes; a repo key would shadow it)')
for key in ('vars.ARGOCD_HOOK_URL', 'secrets.ARGOCD_HOOK_SECRET'):
    need(count(key) == 0, f'{key} still appears — the relay-era vault pair stays disposed')
for ln in '\n'.join(str(s.get('run', '')) for s in (job.get('steps') or []) if isinstance(s, dict)).splitlines():
    if ln.lstrip().startswith('#'):
        continue
    need('${{ secrets' not in ln and 'secrets.' not in ln,
         f'run body interpolates a secret ({ln.strip()[:100]!r}) — the vault value reaches the step through the env map only ([27][29] doctrine; it would land in the step script file the runner writes)')
header = []
for ln in raw.splitlines():
    if ln.strip().startswith('on:'):
        break
    if ln.lstrip().startswith('#'):
        header.append(ln)
hb = '\n'.join(header)
need('ARGOCD_SYNC_TOKENS' in hb, 'the header never names ARGOCD_SYNC_TOKENS — the migrated placement sentence must describe the single vault input')
need(re.search(r"(?i)\borg[- /]?(level|scoped)\b", hb) or re.search(r"(?i)\borg\b[^.\n]{0,60}secret", hb),
     'the header lost the ORG-scope sentence (owner ruling 2026-11-23: org-level Actions secret on the prod instance, inherited by the repo — the doc-pin travels with the mechanism, D25)')
for claim in (r'(?i)repo[- /]?(level|scoped)[^\n]{0,40}(actions )?secret',
              r'(?i)this repo[^.\n]{0,60}(defines|carries|holds)[^.\n]{0,30}ARGOCD_SYNC_TOKENS'):
    need(not re.search(claim, hb), f'the header makes a repo-scope claim about the tokens secret ({claim!r}) — the bans migrated with the doc-pin')
need('webhook' in hb.lower(), 'the header lost the "the job IS the webhook" law text (Task 2: the webhook/vault/posture law paragraphs migrate into this file)')
PY
then
  fail "a5: see the a5 detail above"
fi
ok "a5: ARGOCD_SYNC_TOKENS wired exactly once, env-map only, under sync-fanout only; no vars twin, no ARGOCD_HOOK_* residue, no body interpolation; header carries the migrated ORG-scope placement sentence with the repo-claim bans (moved t5 doc-pins)"

# --- a6: invocation contract + projection ban (the moved t11 + D29c) -------------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}
blob = '\n'.join(str(s.get('run', '')) for s in (job.get('steps') or []) if isinstance(s, dict) and s.get('run'))


def need(cond, msg):
    if not cond:
        print(f'FAIL: a6: {msg}', file=sys.stderr)
        sys.exit(1)


env_kv = {}
for src in [job.get('env') or {}] + [s.get('env') or {} for s in (job.get('steps') or []) if isinstance(s, dict)]:
    for k, v in src.items():
        env_kv[k] = str(v)
need('ARGOCD_SYNC_TOKENS' in env_kv and 'secrets.ARGOCD_SYNC_TOKENS' in env_kv.get('ARGOCD_SYNC_TOKENS', ''),
     'env ARGOCD_SYNC_TOKENS does not map the secret — the vault arrives through the env map (moved t11)')
need('forgejo.event.ref' in env_kv.get('EVT_REF', ''),
     'EVT_REF is not wired to forgejo.event.ref (the fleet-proven event.* accessor travels byte-shape)')
n = len(re.findall(r'forgejo\.event\.ref(?![0-9A-Za-z_])', raw))
need(n == 1, f'forgejo.event.ref occurs {n} times, expected exactly one (the single EVT_REF binding site)')
n = len(re.findall(r'github\.event\.ref(?![0-9A-Za-z_])', raw))
need(n == 0, f'github.event.ref occurs {n} times (the C04 ban: the event.* family lives under forgejo.*)')
need('github.ref' in env_kv.get('GH_REF', ''),
     'GH_REF is not wired to github.ref — the D4 compat fallback with its comment travels')
need(re.search(r'REF="\$\{EVT_REF:-\$\{GH_REF:-refs/heads/main\}\}"', blob),
     'the REF="${EVT_REF:-${GH_REF:-refs/heads/main}}" fallback chain is not byte-present (dispatch/called runs may carry no event ref; the chain resolves main, never an empty ref)')
m = re.search(r'python3 scripts/argocd-fanout\.py --config scripts/argocd-fanout\.json --ref "\$REF"', blob)
need(bool(m),
     'no blank/all-path invocation matching the pinned contract python3 scripts/argocd-fanout.py --config scripts/argocd-fanout.json --ref "$REF" (the moved t11: the flags/path ARE the interface; D25: the script is not rewritten, so the invocation cannot move)')
inv_lines = [ln for ln in blob.splitlines() if 'argocd-fanout.py' in ln and not ln.strip().startswith('#')]
for ln in inv_lines:
    need('--token' not in ln, f'the invocation passes --token ({ln.strip()[:100]!r}) — tokens come ONLY from the environment (the CLI contract)')
    need('ARGOCD_SYNC_TOKENS' not in ln, f'the invocation line names the vault key ({ln.strip()[:100]!r}) — env-mapped to the step, never per-call')
# D29c projection: the list arm must scratch, never mutate the checkout.
need('inputs.select' in raw and 'forgejo.event.inputs.select' in raw,
     'the select dual read is incomplete — inputs.select (called form) + forgejo.event.inputs.select (dispatch form) both stand (D29(d): the wiring half of D22 survives D27)')
scratch = re.search(r'mktemp|RUNNER_TEMP', raw)
need(bool(scratch), 'no mktemp/RUNNER_TEMP scratch home — the projected roster + paired vault records live in scratch, NEVER under the checkout (D29c)')
for ln in blob.splitlines():
    if ln.lstrip().startswith('#'):
        continue
    need(not re.search(r'>\s*"?scripts/argocd-fanout\.json', ln) and not re.search(r'\btee\b[^|;]*scripts/argocd-fanout\.json', ln),
         f'line writes the checked-in roster ({ln.strip()[:100]!r}) — the data files are read-only under D25; projection writes scratch copies')
for m2 in re.finditer(r'--config\s+("?)([^"\s]+)\1', blob):
    val = m2.group(2)
    need(val == 'scripts/argocd-fanout.json' or '$' in val,
         f'--config points at literal {val!r} — the only permitted literals are the checked-in roster path (blank/all) or a scratch-variable expansion (list arm)')
PY
then
  fail "a6: see the a6 detail above"
fi
ok "a6: env/vault + EVT_REF/GH_REF context wiring with the exact REF chain, the byte-pinned blank/all invocation (no --token, no per-call key), the select dual read, a scratch home, and the bans — nothing writes the checked-in roster, no --config points at a rogue literal (moved t11 + D29c)"

# --- a7: posture (the moved t12) --------------------------------------------------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}
blob = '\n'.join(str(s.get('run', '')) for s in (job.get('steps') or []) if isinstance(s, dict) and s.get('run'))
raw_all = open(sys.argv[1]).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: a7: {msg}', file=sys.stderr)
        sys.exit(1)


need(re.search(r'-z\s*"?\$\{?ARGOCD_SYNC_TOKENS', blob), 'no unset-guard on the vault (moved t12: the unset-vault skip block travels)')
WARN = ('::warning::sync-fanout not configured (org-level Actions secret '
        'ARGOCD_SYNC_TOKENS absent) — fan-out skipped, manual sync or the '
        'next push covers it')
need(WARN in blob, f'the unset-skip warning is not the pinned byte-true line (runbook §4/§7 + the operator grep depend on it):\nexpected: {WARN!r}')
need(re.search(r'exit 0\b', blob), 'no exit 0 on the skip path — unset must leave the job green')
need('exit 1' not in blob, 'a written exit 1 appears — the script owns the config-red exit code; the run body must not hand-write failures')
for ln in blob.splitlines():
    stripped = ln.strip()
    if stripped.startswith('#'):
        continue
    if '||' in stripped:
        need('argocd-fanout.py' not in ln,
             f'the python call line carries a || swallow ({ln.strip()[:100]!r}) — config errors must reach the job exit code (DECISIONS 2026-11-23 exit-posture refinement)')
    if 'argocd-fanout.py' in ln:
        need(not re.search(r'=\$\(.*argocd-fanout\.py', ln), f'the python call sits in a command substitution ({ln.strip()[:100]!r}) — its exit code must reach the step')
for tok in ('always(', 'failure(', 'cancelled(', 'success('):
    need(tok not in raw_all, f'{tok} appears in the file — no result-function posture enters the webhook workflow (a failed call reddens the wrapper; C07 goal 2)')
PY
then
  fail "a7: see the a7 detail above"
fi
ok "a7: unset-vault warn (byte-pinned org line) + exit 0; no exit 1, no || true, unguarded invocation, zero result-function tokens file-wide — the ruled two-halves posture moved intact"

# --- a8: cross-artifact + the PAIRED-projection trap (the moved t13 + D29c) --------
if ! python3 - "$FANOUT" "$ROSTER" <<'PY'
import json, os, subprocess, sys, tempfile

fanout, roster = sys.argv[1:3]
rc = subprocess.run([sys.executable, '-m', 'py_compile', fanout], capture_output=True, text=True)
if rc.returncode != 0:
    print(f'FAIL: a8: py_compile rejected {fanout}: {rc.stderr.strip()[:300]}', file=sys.stderr)
    sys.exit(1)
try:
    data = json.load(open(roster))
except Exception as e:
    print(f'FAIL: a8: the roster {roster} does not parse: {e}', file=sys.stderr)
    sys.exit(1)
names = [t['name'] for t in data['targets']]
if len(names) < 2:
    print('FAIL: a8: roster has fewer than two targets — the pairing legs need a real set', file=sys.stderr)
    sys.exit(1)

# The trap is real on the SHIPPED script: parse_vault enforces set equality
# BOTH directions, so filtering one projection without the other goes red.
jwt = 'aaa.bbb.ccc'
full = ' '.join(f'{n}:{jwt}' for n in names)
pair = [names[0], names[1]]
proj_roster = json.dumps(dict(data, targets=[t for t in data['targets'] if t['name'] in pair]))
proj_vault = ' '.join(f'{n}:{jwt}' for n in pair)


def check(cfg_text, vault):
    fd, p = tempfile.mkstemp(suffix='.json', dir=os.environ.get('TMPDIR', '/tmp/opencode'))
    with os.fdopen(fd, 'w') as f:
        f.write(cfg_text)
    env = dict(os.environ, ARGOCD_SYNC_TOKENS=vault)
    r = subprocess.run([sys.executable, fanout, '--config', p, '--ref', 'refs/heads/main', '--check'],
                       capture_output=True, text=True, env=env)
    os.unlink(p)
    return r.returncode, (r.stdout or '') + (r.stderr or '')


rc, out = check(proj_roster, proj_vault)
if rc != 0:
    print(f'FAIL: a8: the PAIRED projection (roster+vault = {pair}) failed the script\'s own --check — the executed list arm could never be green: {out[-200:]!r}', file=sys.stderr)
    sys.exit(1)
rc, out = check(proj_roster, full)
if rc == 0 or 'unknown category' not in out:
    print(f'FAIL: a8: roster-with-unfiltered-vault did not go red naming the unknown category (the pairing trap must bite; rc={rc}) — {out[-200:]!r}', file=sys.stderr)
    sys.exit(1)
rc, out = check(json.dumps(data), proj_vault)
if rc == 0 or 'no token' not in out:
    print(f'FAIL: a8: full-roster-with-projected-vault did not go red naming the tokenless target (the trap must bite BOTH directions; rc={rc}) — {out[-200:]!r}', file=sys.stderr)
    sys.exit(1)
print('  (paired projection green under --check; both unpaired shapes red — the D29c trap bites)')
PY
then
  fail "a8: see the a8 detail above"
fi
checks=$((checks + 1))
ok "a8: py_compile + roster json.load (moved t13) + the executed PAIRED-projection fence — filtered roster+filtered vault green --check, either-side-alone LOUD red (the set-equality trap a9's executed arm must not step on)"

# --- a9: select grammar executed over the moved invocation step --------------------
# Fixture = a checkout-shaped dir with the REAL roster + script; a python3
# PATH stub records every argocd-fanout.py invocation (config path + the
# vault env at call time) without dialing the fleet; the recorded projection
# is then judged with the real script's own offline --check.
leg_a9() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-argocd-a9.XXXXXX) \
    || { printf 'FAIL: a9: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/repo/scripts" "$sdir/bin" "$sdir/tmp"
  cp "$FANOUT" "$sdir/repo/scripts/argocd-fanout.py" || { printf 'FAIL: a9: harness could not copy the fanout script\n' >&2; return 1; }
  cp "$ROSTER" "$sdir/repo/scripts/argocd-fanout.json" || { printf 'FAIL: a9: harness could not copy the roster\n' >&2; return 1; }
  if ! python3 - "$WF" "$sdir/block.sh" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}
cands = [str(s.get('run', '')) for s in (job.get('steps') or [])
         if isinstance(s, dict) and 'argocd-fanout.py' in str(s.get('run', ''))]
if len(cands) != 1:
    print(f'FAIL: a9: {len(cands)} run bodies invoke argocd-fanout.py — the executed battery needs exactly the one fan-out step (block-extraction harness, the t16 method)', file=sys.stderr)
    sys.exit(1)
body = cands[0]
body = re.sub(r'\$\{\{[^}]*(?:inputs\.select|inputs\.SELECT)[^}]*\}\}', '@SEL@', body)
body = re.sub(r'\$\{\{[^}]*\}\}', '', body)
if '${{' in body:
    print('FAIL: a9: staging left an unresolved expression interpolation in the run body', file=sys.stderr)
    sys.exit(1)
open(sys.argv[2], 'w').write(body)
PY
  then
    return 1
  fi
  local REAL_PYTHON; REAL_PYTHON=$(command -v python3)
  {
    printf '#!/usr/bin/env bash\n'
    printf 'for a in "$@"; do case "$a" in *argocd-fanout.py*) HIT=1;; esac; done\n'
    printf 'if [ -n "${HIT:-}" ]; then prev=""; cfg=""; for a in "$@"; do [ "$prev" = "--config" ] && cfg="$a"; prev="$a"; done; printf "cfg=%%s\\nvault=%%s\\nargv=%%s\\n" "$cfg" "${ARGOCD_SYNC_TOKENS:-}" "$*" >> "$PYTHONRECORD"; exit 0; fi\n'
    printf 'exec "$REAL_PYTHON" "$@"\n'
  } > "$sdir/bin/python3"
  chmod +x "$sdir/bin/python3"
  local jwt='aaa.bbb.ccc'
  local FULL
  FULL=$(python3 -c "import json;print(' '.join(t['name']+':aaa.bbb.ccc' for t in json.load(open('$ROSTER'))['targets']))")
  local roster_names
  roster_names=$(python3 -c "import json;print(' '.join(sorted(t['name'] for t in json.load(open('$ROSTER'))['targets'])))")

  run_a9() { # run_a9 <label> <SELVAL> <extra env args>
    local label="$1" sel="$2"; shift 2
    : > "$sdir/$label.rec"
    sed "s/@SEL@/$sel/g" "$sdir/block.sh" > "$sdir/$label.sh"
    local rc=0
    ( cd "$sdir/repo" && env PATH="$sdir/bin:$PATH" REAL_PYTHON="$REAL_PYTHON" \
        PYTHONRECORD="$sdir/$label.rec" ARGOCD_SYNC_TOKENS="$FULL" \
        EVT_REF=refs/heads/main GH_REF= RUNNER_TEMP="$sdir/tmp" TMPDIR="$sdir/tmp" \
        "$@" bash "$sdir/$label.sh" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
    printf '%s' "$rc" > "$sdir/$label.rc"
    cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
  }

  names_of() { # the roster the recorded invocation was pointed at
    local cfg
    cfg=$(sed -n 's/^cfg=//p' "$1" | head -1)
    [ -n "$cfg" ] || { printf 'none\n'; return 0; }
    case "$cfg" in
      scripts/argocd-fanout.json) printf '%s\n' "$roster_names" ;;
      *) python3 -c "import json,sys;print(' '.join(sorted(t['name'] for t in json.load(open(sys.argv[1]))['targets'])))" "$cfg" 2>/dev/null || printf 'unreadable\n' ;;
    esac
  }
  vault_of() { sed -n 's/^vault=//p' "$1" | head -1 | tr ' ' '\n' | sed 's/:.*//' | grep -v '^$' | sort | tr '\n' ' ' | sed 's/ $//'; }

  # blank = today's single unfiltered invocation (D21: blank-means-today holds trivially).
  run_a9 blank ''
  [ "$(cat "$sdir/blank.rc")" = 0 ] || { printf 'FAIL: a9: the blank run exited %s — the unset-vault skip must not fire (the vault IS set here) and the invocation must stay green — see %s\n' "$(cat "$sdir/blank.rc")" "$sdir/blank.log" >&2; return 1; }
  local n; n=$(grep -c '^cfg=' "$sdir/blank.rec" || true)
  [ "$n" = 1 ] || { printf 'FAIL: a9: the blank run made %d fan-out invocations, expected the single full-roster one (D29c)\n' "$n" >&2; return 1; }
  [ "$(names_of "$sdir/blank.rec")" = "$roster_names" ] \
    || { printf 'FAIL: a9: the blank invocation did not resolve to the FULL roster (%s vs %s)\n' "$(names_of "$sdir/blank.rec")" "$roster_names" >&2; return 1; }
  [ "$(vault_of "$sdir/blank.rec")" = "$roster_names" ] \
    || { printf 'FAIL: a9: the blank invocation vault is not the full record set\n' >&2; return 1; }

  # all == the same full-roster single invocation.
  run_a9 all 'all'
  n=$(grep -c '^cfg=' "$sdir/all.rec" || true)
  [ "$(cat "$sdir/all.rc")" = 0 ] && [ "$n" = 1 ] \
    || { printf 'FAIL: a9: SELECT=all ran %d invocations rc=%s — all means the full roster, the single unfiltered call of the current behavior (no marker/roster bypass, just the whole set)\n' "$n" "$(cat "$sdir/all.rc")" >&2; return 1; }
  [ "$(vault_of "$sdir/all.rec")" = "$roster_names" ] \
    || { printf 'FAIL: a9: the all invocation vault projection is not the full set — all never splits the pair\n' >&2; return 1; }

  # list: the PAIRED scratch projection (the trap a8 proved).
  run_a9 list 'home , media'
  n=$(grep -c '^cfg=' "$sdir/list.rec" || true)
  [ "$(cat "$sdir/list.rc")" = 0 ] && [ "$n" = 1 ] \
    || { printf 'FAIL: a9: "home , media" ran %d invocations rc=%s — exactly one, with per-item trim (see %s)\n' "$n" "$(cat "$sdir/list.rc")" "$sdir/list.log" >&2; return 1; }
  local want_pair; want_pair=$(printf 'home\nmedia\n' | sort | tr '\n' ' ' | sed 's/ $//')
  [ "$(names_of "$sdir/list.rec")" = "$want_pair" ] \
    || { printf 'FAIL: a9: the list projection roster targets are %s, expected exactly home + media\n' "$(names_of "$sdir/list.rec")" >&2; return 1; }
  [ "$(vault_of "$sdir/list.rec")" = "$want_pair" ] \
    || { printf 'FAIL: a9: the list projection vault categories are %s, expected the PAIRED home + media — filtering one side without the other walks straight into the set-equality red a8 proves (D29c: the two filters are ONE operation)\n' "$(vault_of "$sdir/list.rec")" >&2; return 1; }
  local cfg; cfg=$(sed -n 's/^cfg=//p' "$sdir/list.rec" | head -1)
  [ "$cfg" != 'scripts/argocd-fanout.json' ] \
    || { printf 'FAIL: a9: the list arm pointed --config at the CHECKED-IN roster while selecting a subset — the projection must be a scratch copy (D29c: never the checkout, never rewritten back)\n' >&2; return 1; }
  cmp -s "$sdir/repo/scripts/argocd-fanout.json" "$ROSTER" \
    || { printf 'FAIL: a9: the checked-in roster file in the fixture MOVED under the list arm — the data files are read-only (D25)\n' >&2; return 1; }
  ARGOCD_SYNC_TOKENS="$(sed -n 's/^vault=//p' "$sdir/list.rec" | head -1)" \
    python3 "$sdir/repo/scripts/argocd-fanout.py" --config "$cfg" --ref refs/heads/main --check >/dev/null 2>&1 \
    || { printf 'FAIL: a9: the projected pair (roster+vault) fails the real script --check — the arm produced an unpaired projection\n' >&2; return 1; }
  if grep -q "$jwt" <(sed -n 's/^argv=//p' "$sdir/list.rec"); then
    printf 'FAIL: a9: a vault VALUE reached the python argv (tokens travel env-only)\n' >&2; return 1
  fi

  # unknown-only: announced no-op, exit 0 (the next-push-self-heals doctrine).
  run_a9 ghost 'ghost'
  n=$(grep -c '^cfg=' "$sdir/ghost.rec" || true)
  [ "$(cat "$sdir/ghost.rc")" = 0 ] && [ "$n" = 0 ] \
    || { printf 'FAIL: a9: the all-unknown list ran %d invocations rc=%s — it must run NOTHING and stay green with the announce (D29c)\n' "$n" "$(cat "$sdir/ghost.rc")" >&2; return 1; }
  grep -q 'ghost' "$sdir/ghost.log" \
    || { printf 'FAIL: a9: the dropped unknown name was never announced — drops are loud, never silent (D21)\n' >&2; return 1; }

  # mixed: the valid half runs, the invalid half announces.
  run_a9 mixed 'home,ghost'
  n=$(grep -c '^cfg=' "$sdir/mixed.rec" || true)
  [ "$n" = 1 ] || { printf 'FAIL: a9: "home,ghost" ran %d invocations, expected the one home projection\n' "$n" >&2; return 1; }
  grep -q 'ghost' "$sdir/mixed.log" \
    || { printf 'FAIL: a9: the mixed list dropped ghost silently\n' >&2; return 1; }
  [ "$(names_of "$sdir/mixed.rec")" = "home" ] \
    || { printf 'FAIL: a9: the mixed projection targets are %s, expected exactly home\n' "$(names_of "$sdir/mixed.rec")" >&2; return 1; }

  rm -rf "$sdir"
  ok "a9: executed grammar over the moved invocation block (python3 recorder stub, real roster fixture) — blank/all == the single full-roster invocation; 'home , media' == the PAIRED scratch projection (roster AND vault filtered, real --check green, checked-in roster byte-unchanged, no token in argv); 'ghost' == announced no-op exit 0; mixed drops with the announce"
}
leg_a9 || fail "a9: see the a9 detail above"

printf 'PASS: forgejo-push-argocd checks (%d ok)\n' "$checks"
