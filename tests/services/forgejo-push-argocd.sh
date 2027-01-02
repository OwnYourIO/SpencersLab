#!/usr/bin/env bash
# Offline + executed-offline contract suite for
# .forgejo/workflows/push-argocd.yaml (cf-159 C07 Task 2, D25/D29 — the
# sync-fanout extraction; cf-159 C09 merge — the cf-139 R8 fleet-blind
# pipeline now LIVES here: the blobs+filter mechanism that main reworked
# inline in main-sync moved into this called workflow, per the D37
# resolution principle: mechanism from main, topology from ours).
#
# Suite home per the D29b pairing law. The file WRAPS the ruled mechanism
# untouched (D25): scripts/argocd-fanout.py + scripts/argocd-fanout.json are
# NOT rewritten; the FANOUT_SCRIPT/FANOUT_ROSTER retargets exist so the
# executed legs can point at copies, never at the tracked files' bytes.
#
# The pairing fence, recut for R8: discovery demands a non-empty URL AND a
# JWT-shaped TOKEN per cluster (scripts/argocd-fanout.py discover_targets) —
# a half pair is config-RED naming the category. So the list arm's scratch
# projection of the delivered pairs file is ONE atomic operation (both sides
# of a kept cluster move together). a8 proves the trap is real on the shipped
# script through the ARGOCD_PAIRS_FILE channel; a9 fences the workflow's
# projection against it.
#
# Pins, by leg (AC trace: a1[shape+lint, main t13-class] a2[triggers+D31
# names] a3[guard/identity, main t9 job-shape half] a4[steps sequence, main
# t9 steps half] a5[blobs/pairs wiring + fleet-blind + header doc-pins, main
# t5 retargeted] a6[filter contract + invocation bytes + select dual read,
# main t11 + moved t11] a7[posture lives in the script, main t12 + moved
# t12] a8[cross-artifact + the paired-projection trap, main t13 + moved
# t13] a9[D29c grammar executed over the fan-out block]):
# the inner job keeps the sync-fanout identity (D29a); the caller-side
# needs/if bytes live in forgejo-main-sync.sh t9. D31 (expansion): the
# runs-on ban fences the main-sync wrappers, not this callee's lab-labelled
# inner job.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-push-argocd.sh
# Env: PUSH_ARGOCD_WF=<path> retargets the workflow; FANOUT_SCRIPT /
#      FANOUT_ROSTER retarget the cross-artifact copies.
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

# --- a1: shape + lint (the moved t13-class leg) ------------------------------
[ -f "$WF" ] || fail "a1: $WF does not exist (C07 Task 2 extracts the inline sync-fanout)"
python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' "$WF" \
  || fail "a1: $WF does not parse as YAML"
if ! python3 - "$WF" <<'PY'
import os, re, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
runs = [(s.get('name') or i, str(s['run'])) for j in jobs.values()
        for i, s in enumerate((j or {}).get('steps') or [])
        if isinstance(s, dict) and s.get('run')]
if not runs:
    print('FAIL: a1: the file carries no run blocks', file=sys.stderr)
    sys.exit(1)
for name, r in runs:
    fd, path = tempfile.mkstemp(prefix='pushargocd-', suffix='.sh',
                                dir=os.environ.get('TMPDIR', '/tmp/opencode'))
    with os.fdopen(fd, 'w') as f:
        f.write(r)
    rc = subprocess.run(['bash', '-n', path], capture_output=True, text=True)
    os.unlink(path)
    if rc.returncode != 0:
        print(f'FAIL: a1: bash -n rejected the {name!r} run block: {rc.stderr.strip()[:200]}', file=sys.stderr)
        sys.exit(1)

# The filter's inline python must COMPILE too — the single-quoted body lives
# at the shell indent inside a YAML block scalar, and a one-space drift is a
# silent IndentationError at dispatch (bash -n cannot see it).
filter_blocks = [r for name, r in runs if name == 'resolve fan-out pairs']
if not filter_blocks:
    print('FAIL: a1: no resolve fan-out pairs run block (the fleet-blind filter is the mechanism\'s home step)', file=sys.stderr)
    sys.exit(1)
m = re.search(r"python3 -c '(?P<code>.*)'\s*$", filter_blocks[0], re.DOTALL)
if not m:
    print('FAIL: a1: the filter run block has no single-quoted python3 -c body (C13 quoting rule)', file=sys.stderr)
    sys.exit(1)
try:
    compile(m.group('code'), '<filter>', 'exec')
except SyntaxError as e:
    print(f'FAIL: a1: the filter inline python does not compile: {e}', file=sys.stderr)
    sys.exit(1)
PY
then
  fail "a1: see the a1 detail above"
fi
ok "a1: $WF exists, parses as YAML, every run block passes bash -n, and the filter's inline python compiles (the moved t13 lint half)"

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
         f'{arm}.inputs.select is {sel!r}, expected a string defaulting to "" (D29c recut: items are the delivered cluster names; D21 grammar; D27: the input is the workflow\'s OWN)')
    desc = str((sel or {}).get('description') or '').lower()
    need(('cluster' in desc or 'target' in desc) and 'all' in desc and 'comma' in desc,
         f'{arm}.inputs.select description {desc!r} must name the cluster-target domain and carry the comma grammar (D29c/D21)')
need(str(doc.get('name') or '') == 'Push ArgoCD syncs',
     f'workflow display name is {doc.get("name")!r}, expected "Push ArgoCD syncs" (C07 Task 2)')

# --- AD-530 D14/H2 passes input (dispatch-only, default 3, per-fire flag) -----
call_inputs = ((trig.get('workflow_call') or {}).get('inputs') or {})
disp_inputs = ((trig.get('workflow_dispatch') or {}).get('inputs') or {})
need('passes' in disp_inputs,
     'workflow_dispatch carries no passes input — the per-fire flag (AD-530 D14) must reach the manual leg')
need('passes' not in call_inputs,
     'workflow_call declares passes — main-sync passes no inputs (D27); a call-declared input invites the called path to move the fleet default, which is the owner sign-off leg (H2/C06), never a workflow-side flip')
ps = disp_inputs.get('passes') or {}
need(isinstance(ps, dict) and str(ps.get('type')) == 'string' and str(ps.get('default')) == '3',
     f'dispatch passes input is {ps!r}, expected a string defaulting to 3 (H2: the fleet default STAYS 3 — --passes 1 must be exercisable per fire, never by default)')
pdesc = str(ps.get('description') or '')
need('1-5' in pdesc and 'default' in pdesc.lower(),
     f'dispatch passes description {pdesc!r} must state the 1-5 validated range and the keeps-default posture')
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
# ubuntu-26.04 joined the fleet's runner labels with the cf-221-era image
# moves; the roster tracks the labels that actually exist on the forge — a
# label rename is a suite-side re-home, never a workflow-side downgrade.
LABELS = {'ubuntu-latest', 'ubuntu-22.04', 'ubuntu-24.04', 'ubuntu-26.04', 'docker', 'node22'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: a3: {msg}', file=sys.stderr)
        sys.exit(1)


need(len(jobs) == 1, f'{len(jobs)} jobs, expected exactly ONE inner job (C07 Task 2: the sync-fanout job block moves whole)')
job = jobs.get('sync-fanout')
need(isinstance(job, dict), f'job keys are {sorted(jobs)}, expected the inner job named sync-fanout (D29a: the identity travels with the steps and comments — the operator grep for the mechanism stays)')
ifv = str(job.get('if') or '')
need(ifv == GUARD,
     f'sync-fanout.if is {job.get("if")!r}, expected {GUARD!r} exact bytes — the D13 work-class guard survives the move (the push- prefix on the CALLER name does NOT move it to prod-only; the dev-stage fan-out is D13 design intent — a prod-only flip here reddens exactly as the t3/t9/t20 pins do)')
need(ifv != "contains(vars.ROLE, 'prod')",
     'the moved guard narrowed to prod-only (mutation tooth: D25 keeps the if BYTE-EQUAL)')
for badtok in ('always(', 'failure(', 'cancelled(', 'success('):
    need(badtok not in ifv, f'the if carries the result-function token {badtok!r} (no always()-class decoration anywhere — a failed call reddens the wrapper, the aggregate semantics unchanged)')
need(job.get('runs-on') in LABELS, f'runs-on is {job.get("runs-on")!r}, not a lab label (the callee job schedules on its own label under expansion)')
need(not job.get('env'), 'the job carries a job-level env block — every blob and path is step-scoped (C13 placement: the fan-out step env is exactly the file + refs)')
PY
then
  fail "a3: see the a3 detail above"
fi
ok "a3: exactly one inner job sync-fanout, if byte-equal the D13 work-class guard (prod-only flip reddens), no result functions, lab label, NO job-level env (D29a/D25/D13 + the C13 step-scoping)"

# --- a4: steps shape (the moved t9 steps half) -----------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
job = (jobs.get('sync-fanout') or {})
steps = job.get('steps') or []


def need(cond, msg):
    if not cond:
        print(f'FAIL: a4: {msg}', file=sys.stderr)
        sys.exit(1)


names = [str(s.get('name')) if isinstance(s, dict) and s.get('name') else ('uses:' + str(s.get('uses'))) for s in steps]
want = ['diag', 'uses:actions/checkout@v7', 'resolve fan-out pairs', 'fan out ArgoCD syncs']
need(names == want,
     f'steps are {names}, expected exactly {want} (C13 AC6 as it landed in the extraction: diag → bare checkout → filter → fan-out; no renamed, extra, or reordered step)')
uses = [s for s in steps if isinstance(s, dict) and 'uses' in s]
need(len(uses) == 1, f'{len(uses)} uses: steps — the job carries EXACTLY one checkout (the filter and fan-out are run steps)')
need(str(uses[0].get('uses')) == 'actions/checkout@v7', f'the checkout is {uses[0].get("uses")!r}, expected exactly actions/checkout@v7')
need(not uses[0].get('with'),
     'the checkout carries a with: block — the fan-out needs no history (the no-fetch-depth t9 law travels with the steps; push jobs need history, this one does not)')
need(any(isinstance(s, dict) and s.get('name') == 'diag' for s in steps), 'no diag step')
diag = next(s for s in steps if isinstance(s, dict) and s.get('name') == 'diag')
need('vars.ROLE' in str(diag.get('run', '')) and 'ROLE=' in str(diag.get('run', '')),
     f'diag does not echo ROLE like its neighbors: {diag.get("run")!r:.120}')
runs = [s.get('run') for s in steps if isinstance(s, dict) and s.get('run')]
need(len(runs) == 3, f'{len(runs)} run steps, expected 3 (diag, filter, fan-out — C13 AC6)')
need(all(str(r).lstrip().startswith('set -euo pipefail') for r in runs),
     'a run block does not open with set -euo pipefail (t6-class, file-scoped now)')
PY
then
  fail "a4: see the a4 detail above"
fi
ok "a4: the four pinned steps in order (diag → BARE checkout@v7 → resolve fan-out pairs → fan out ArgoCD syncs), three set -euo pipefail run heads, ROLE-echoing diag — the C13 steps sequence landed in the extraction"

# --- a5: blobs, pairs wiring, fleet-blindness, header doc-pins (main t5 retargeted) --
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


job = jobs.get('sync-fanout') or {}
steps = [s for s in (job.get('steps') or []) if isinstance(s, dict)]
filt = [s for s in steps if s.get('name') == 'resolve fan-out pairs']
fan = [s for s in steps if s.get('name') == 'fan out ArgoCD syncs']
need(len(filt) == 1, f'{len(filt)} steps named "resolve fan-out pairs" — the filter step is the blobs\' sole home (C13 AC3)')
need(len(fan) == 1, f'{len(fan)} steps named "fan out ArgoCD syncs" — the fan-out step must exist under its pinned name (C13 AC6)')


def env_of(step):
    return {k: str(v) for k, v in ((step.get('env') or {}) if isinstance(step.get('env'), dict) else {}).items()}


def norm(s):
    return re.sub(r'\s+', '', s)


# --- the R8 blob pair (plan "Fan-out INPUT contract") -------------------------
for token, env_name in (('toJSON(secrets)', 'SECRETS_JSON'), ('toJSON(vars)', 'VARS_JSON')):
    n = raw.count(token)
    need(n == 1, f'{token} appears {n} time(s), expected EXACTLY once (the second blob context reference is a second serialization surface)')
fe = env_of(filt[0])
need('SECRETS_JSON' in fe and norm(fe['SECRETS_JSON']) == '${{toJSON(secrets)}}',
     f'the filter step env must map SECRETS_JSON to ${{{{ toJSON(secrets) }}}} exactly, got {fe.get("SECRETS_JSON")!r} (C13 AC3)')
need('VARS_JSON' in fe and norm(fe['VARS_JSON']) == '${{toJSON(vars)}}',
     f'the filter step env must map VARS_JSON to ${{{{ toJSON(vars) }}}} exactly, got {fe.get("VARS_JSON")!r} (C13 AC3)')
ve = env_of(fan[0])
need(not ({'SECRETS_JSON', 'VARS_JSON'} & set(ve)),
     f'blob env names reach the fan-out step ({sorted(set(ve) & {"SECRETS_JSON", "VARS_JSON"})}) — the naive shape hands the checkout-running process the whole vault; the filter step is what keeps its env at the pair floor (RESEARCH Agenda 4)')
need(not ({'SECRETS_JSON', 'VARS_JSON'} & set(env_of(job))),
     'blob env names sit at job level — step-scoped only, or every step inherits the blobs')

# --- pairs wiring (AC4) ---------------------------------------------------------
n = expr_count('runner.temp')
need(n == 1, f'runner.temp is wired {n} times, expected exactly once (the fan-out step env — C13 AC4)')
need('ARGOCD_PAIRS_FILE' in ve and norm(ve.get('ARGOCD_PAIRS_FILE', '')) == '${{runner.temp}}/pairs.json',
     f'the fan-out step env must map ARGOCD_PAIRS_FILE to ${{{{ runner.temp }}}}/pairs.json, got {ve.get("ARGOCD_PAIRS_FILE")!r} — same file the filter writes, via the context name (runner.temp ↔ RUNNER_TEMP [40][51])')
fb = str(filt[0].get('run', ''))
need('RUNNER_TEMP' in fb and 'pairs.json' in fb,
     'the filter block does not write $RUNNER_TEMP/pairs.json — the fan-out env would point at a file nothing creates')
# The D29c recut: the list arm may RE-POINT the same variable inline, at a
# scratch path, for its single invocation. Step-env mapping exactly once +
# inline path-prefix exactly once; anything else (a value, a second mapping)
# reddens.
n_env = len([ln for ln in raw.splitlines() if 'ARGOCD_PAIRS_FILE:' in ln])
need(n_env == 1, f'ARGOCD_PAIRS_FILE step-env mappings = {n_env}, expected exactly one (the fan-out step env)')
inline = re.findall(r'ARGOCD_PAIRS_FILE=(?!"?\$?\{?scratch)(\S+)', str(fan[0].get('run', '')))
need(not inline,
     f'the fan-out body sets ARGOCD_PAIRS_FILE to a non-scratch target ({inline}) — the list-arm projection may only re-point at the scratch dir (the filter\'s file stays byte-true for the blank/all arm)')
if re.search(r'ARGOCD_PAIRS_FILE=\S*(\{|eyJ|://)', str(fan[0].get('run', ''))):
    fail_pre = 'the fan-out body gives ARGOCD_PAIRS_FILE anything but a path (a map or a value would defeat the file channel — C15 command law)'
    print(f'FAIL: a5: {fail_pre}', file=sys.stderr)
    sys.exit(1)

# --- FLEET-BLIND (AC2): the enumeration cannot resurrect --------------------------
revived = re.findall(r'ARGOCD_SYNC_[A-Z0-9_]+_(?:URL|TOKEN)(?![0-9A-Za-z_])', raw)
need(not revived,
     f'enumeration-era pair name(s) resurrected: {sorted(set(revived))} — the job must know ZERO fleet members (R8; the filter regex literal with ( ) is not a name)')
idx = re.findall(r'(?:secrets|vars)\.ARGOCD(?![0-9A-Za-z_])', raw)
need(not idx, f'indexed ARGOCD context reference(s) {sorted(set(idx))} — the design serializes the whole map instead (toJSON blobs); a pair reference would re-enumerate it')
brack = re.findall(r'\b(?:secrets|vars)\[', raw)
need(not brack, f'dynamic-index expression(s) {sorted(set(brack))} survive — retired premise [21][25] resurrection')
counts = re.findall(r'(?<![-0-9.])(?:11|22)(?![-0-9.])', raw)
need(not counts,
     f'fleet-count claim(s) {sorted(set(counts))} in the file — a fleet-blind job states no member counts (dates like 2026-11-23 are exempt)')
for key in ('ARGOCD_SYNC_TOKENS', 'vars.ARGOCD_SYNC_TOKENS', 'secrets.ARGOCD_SYNC_TOKENS'):
    need(count(key) == 0, f'{key} appears — the reopen2 single-blob key name is dead in code, comments and guards alike (C10 AC2 stands through R8; the C09 merge ported the R8 mechanism here and the dead name with it stays dead)')
for key in ('vars.ARGOCD_HOOK_URL', 'secrets.ARGOCD_HOOK_SECRET'):
    need(count(key) == 0, f'{key} still appears — the relay-era vault pair stays disposed')

# No repo destination URL literal; hosts are instance-side org values. The
# forgejo.server_url CONTEXT is the sanctioned composition input for the
# canonical clone identity (FANOUT_SERVER_URL, cf-251/R7 tracked-repos: "no
# workflow names an INSTANCE URL" — a derived context ref is the opposite of a
# literal). The pin moved from a flat ban to exactly-one context binding +
# zero literals; AD-530 surfaced this drift behind the a3 label red.
for host in ('github.com/', 'git.scifi.farm/'):
    need(host not in raw, f'repo URL literal {host} is in the file (destinations are instance-side vars)')
n_ctx = len(re.findall(r'forgejo\.server_url', raw))
env_lines = [ln for ln in raw.splitlines() if re.search(r'FANOUT_SERVER_URL:\s*\$\{\{\s*forgejo\.server_url\s*\}\}', ln)]
need(n_ctx == len(env_lines) and len(env_lines) == 1,
     f'forgejo.server_url appears {n_ctx} time(s), expected exactly the one FANOUT_SERVER_URL env binding (the canonical-identity composition point; a second use would start naming hosts again)')
need(not re.search(r'https?://[A-Za-z0-9.-]+\.(?:scifi\.farm|spencerslab\.com|local|lan)\b', raw),
     'a literal instance URL appears in the file — hosts stay derived (the ban the flat forgejo.server_ref check predates and approximated)')
reserved = re.findall(r'(?:secrets|vars)\.((?:GITHUB|FORGEJO)[A-Za-z0-9_]*)', raw)
need(not reserved, f'reserved-prefix key reference(s): {", ".join(reserved)}')
for tok in ('FORGEJO_TOKEN', 'GITHUB_TOKEN'):
    need(tok not in raw, f'the automatic token {tok} is referenced in the file')

# --- header doc-pins (main's C13 AC7 set + the moved D25 doc-pins) --------------
header = []
for ln in raw.splitlines():
    if ln.strip().startswith('on:'):
        break
    if ln.lstrip().startswith('#'):
        header.append(ln)
hbflow = ' '.join(ln.lstrip('#').strip() for ln in header)
need(re.search(r'ARGOCD_SYNC_<[A-Za-z]+>_(?:URL|TOKEN)', hbflow),
     'the header never names the ARGOCD_SYNC_<CATEGORY>_* key FAMILY (the <CAT> placeholder form; a real category name is banned by fleet-blindness) — the org placement sentence is its only home')
need(re.search(r"(?i)\borg\b", hbflow) and re.search(r"(?i)vars", hbflow) and re.search(r"(?i)secrets", hbflow),
     'the header does not name ORG placement for BOTH vars and secrets (repo twins of either kind win silently — single-instance hygiene is the whole placement story)')
need(re.search(r"(?i)fleet[- ]blind", hbflow),
     'the header lacks the fleet-blind sentence (C13 AC7: the values surface is the org key pairs, the job carries none — DECISIONS 2026-11-26 R8)')
need(re.search(r"(?i)vars\D{0,80}repo\s*>\s*org\s*/\s*user\s*>\s*global", hbflow),
     'the header lacks the source-corrected VARS precedence (repo > org/user > global [45])')
need(re.search(r"(?i)secrets\D{0,80}repo\s*>\s*owner", hbflow),
     'the header lacks the source-corrected SECRETS precedence (repo > owner [44])')
need(re.search(r"(?i)moot", hbflow),
     'the header does not say the precedence split is moot under the no-repo-twin rule (the ordering claim must not invite repo twins)')
need(re.search(r"(?i)values\s+never\s+reach[^.]{0,80}argv", hbflow) and re.search(r"(?i)run bod", hbflow),
     'the run-body/argv values doctrine is gone — it survives R8 and covers the blob: the filter step\'s blob lives in its env, never in its body')
need(re.search(r"(?i)\borg[- /]?(level|scoped)\b", hbflow) or re.search(r"(?i)\borg\b[^.\n]{0,60}secret", hbflow),
     'the header lost the ORG-scope sentence (owner ruling 2026-11-23: org-scoped key hygiene, inherited by the repo — the doc-pin travels with the mechanism, D25)')
need('webhook' in hbflow.lower(), 'the header lost the "the job IS the webhook" law text (Task 2: the webhook/vault/posture law paragraphs migrate into this file)')
for claim, why in (
        (r'(?i)static\s+enumerat', 'the static-enumeration claim survives — R8 deletes it with the rows'),
        (r'(?i)cannot\s+index', 'the refuted [21][25] indexing-premise claim survives'),
        (r'(?i)\blockstep\b', 'the decommission-lockstep claim survives — fleet ops are vault-only now'),
        (r'(?i)two\s+rows', 'the pair-of-rows edit cost is still claimed — a fleet change is org-key work'),
        (r'(?i)static\s+rows', 'static-rows wording survives'),
        (r'(?i)endpoint\s+list', 'an endpoint-list claim survives (the file lists none)'),
        (r'repo\s*(?:→|->)\s*org', 'the stale repo→org arrow-chain precedence claim survives — the > chain is the corrected form'),
        (r'(?i)repo[- /]?(level|scoped)[^.]{0,40}(actions )?(vars?|secrets?)', 'a repo-scope placement claim for the keys'),
        (r'(?i)single[^.]{0,40}(secret|vault|credential)', 'a single-secret/blob claim survives — the vault holds per-cluster PAIRS'),
        (r'(?i)newline|cat:token', 'the dead blob record grammar lingers (the record form died with the blob)'),
):
    need(not re.search(claim, hbflow), f'the header carries a retired claim ({why}): {claim!r}')
PY
then
  fail "a5: see the a5 detail above"
fi
ok 'a5: the two toJSON blobs once each and ONLY in the filter step env; pairs wiring (RUNNER_TEMP write, the ${{ runner.temp }} fan-out mapping, the D29c scratch-only re-point); fleet-blind sweeps (no pair names, no indexed refs, no dynamic index, no fleet counts, the dead ARGOCD_SYNC_TOKENS/HOOK_* names zero); header: <CAT> family + org vars/secrets placement + fleet-blind + source-corrected precedence (moot note) + values-never-reach doctrine, all retired claims banned (main t5 retargeted + the moved D25 doc-pins)'

# --- a6: filter contract + invocation bytes + select wiring (main t11 + moved t11) ---
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}
steps = [s for s in (job.get('steps') or []) if isinstance(s, dict)]


def need(cond, msg):
    if not cond:
        print(f'FAIL: a6: {msg}', file=sys.stderr)
        sys.exit(1)


need(job, 'no sync-fanout job (a3 reddens too; a6 needs it)')
filt = next((s for s in steps if s.get('name') == 'resolve fan-out pairs'), None)
need(filt is not None, 'no resolve fan-out pairs step (a4 reddens too)')
fbody = str(filt.get('run', ''))
fcode = '\n'.join(ln for ln in fbody.splitlines() if not ln.lstrip().startswith('#'))
blob = '\n'.join(str(s.get('run', '')) for s in steps if s.get('run'))

# env inventory across the job: the pinned names. The FANOUT_* pair joined
# with the R7 tracked-repos cutover (cf-251) — this inventory sat masked
# behind the a3/a5 drift reds until AD-530 re-homed them; the set is still
# EXACT (an eighth name would fork a values surface).
env_kv = {}
for src in [job.get('env') or {}] + [s.get('env') or {} for s in steps]:
    for k, v in src.items():
        env_kv[k] = str(v)
need(set(env_kv) == {'SECRETS_JSON', 'VARS_JSON', 'ARGOCD_PAIRS_FILE', 'EVT_REF', 'GH_REF',
                     'FANOUT_SERVER_URL', 'FANOUT_REPOSITORY'},
     f'job+step env keys are {sorted(env_kv)}, expected SECRETS_JSON + VARS_JSON (filter step) + ARGOCD_PAIRS_FILE + EVT_REF + GH_REF + FANOUT_SERVER_URL + FANOUT_REPOSITORY (fan-out step) (C13 AC2/AC3 + the cf-251 canonical-identity pair)')

# Context wiring, cf-56 D4 form: EVT_REF at the native forgejo.event.ref
# context; GH_REF keeps github.ref with the compat note.
fan_env = {k: str(v) for k, v in (next(s for s in steps if s.get('name') == 'fan out ArgoCD syncs').get('env') or {}).items()}
ev = fan_env.get('EVT_REF', '')
need('forgejo.event.ref' in ev, f'EVT_REF is wired to {ev!r}, expected ${{{{ forgejo.event.ref }}}}')
n = len(re.findall(r'forgejo\.event\.ref(?![0-9A-Za-z_])', raw))
need(n == 1, f'forgejo.event.ref occurs {n} times, expected exactly one (the single EVT_REF binding site)')
n = len(re.findall(r'github\.event\.ref(?![0-9A-Za-z_])', raw))
need(n == 0, f'github.event.ref occurs {n} times (the C04 ban: the event.* family lives under forgejo.*)')
need('github.ref' in fan_env.get('GH_REF', ''), 'GH_REF is not wired to github.ref — the D4 compat fallback with its comment travels')
need(bool(re.search(r'(?i)github[- /]compat|compat|D4', '\n'.join(ln for ln in raw.splitlines() if re.search(r'github\.ref|GH_REF', ln) and ln.lstrip().startswith('#')))),
     'no comment line names the github.ref compatibility role (cf-56 pins a D4/compat note beside the surviving github.ref use)')
need(re.search(r'REF="\$\{EVT_REF:-\$\{GH_REF:-refs/heads/main\}\}"', blob),
     'the REF="${EVT_REF:-${GH_REF:-refs/heads/main}}" fallback chain is not byte-present (dispatch/called runs may carry no event ref; the chain resolves main, never an empty ref)')

# Run-body interpolation ban: no secrets at all, no vars beyond the diag ROLE echo.
for ln in blob.splitlines():
    if ln.lstrip().startswith('#'):
        continue
    need('secrets.' not in ln, f'run body line references a secret: {ln.strip()[:100]!r} — values come in through env maps only ([27][29])')
    badvar = re.search(r'vars\.(?!ROLE(?![0-9A-Za-z_]))([A-Za-z0-9_]+)', ln)
    need(not badvar, f'run body line interpolates vars.{badvar.group(1) if badvar else ""}: {ln.strip()[:100]!r} — only the diag ROLE echo may read vars in-body')

# --- the filter block (main t11) -------------------------------------------------
need(re.search(r'python3\s+-c', fbody), 'the filter step runs no inline python3 -c (a scripts/ helper would defeat the dumb-serializer ruling and the checkout-ordering)')
need('"^ARGOCD_SYNC_(.+)_(URL|TOKEN|DISABLED)$"' in fbody,
     'the selection regex literal is not the pinned pair shape (verbatim, double-quoted in python): ^ARGOCD_SYNC_(.+)_(URL|TOKEN|DISABLED)$ — a divergent regex forks the law the script\'s PAIR_KEY_RE enforces (the 2026-12-10 DISABLED side is part of that one law)')
for tok, why in (('json.loads', 'blobs must be parsed with stdlib json'),
                 ('os.environ.get("VARS_JSON")', 'blob read via env NAME (VARS_JSON)'),
                 ('os.environ.get("SECRETS_JSON")', 'blob read via env NAME (SECRETS_JSON)'),
                 ('mkdir', 'RUNNER_TEMP must be mkdir-ed before the write (C13 pins mkdir -p "$RUNNER_TEMP")'),
                 ('chmod', 'the filter owns the 0600 mode (DECISIONS (f): the script never stats)'),
                 ('0o600', 'the pinned mode literal'),
                 ('sort_keys', 'pairs.json must serialize sorted (json.dumps sort_keys=True — the deterministic file)'),
                 ('RUNNER_TEMP', 'the file lands under $RUNNER_TEMP (per-job ephemeral [40][51])'),
                 ('pairs.json', 'the pinned file name the fan-out step env points at')):
    need(tok in fcode, f'filter block lacks the contract token {tok!r} ({why})')
need('json.loads(os.environ.get("VARS_JSON") or "{}")' in fcode
     and 'json.loads(os.environ.get("SECRETS_JSON") or "{}")' in fcode,
     'a blob side must load as `json.loads(os.environ.get("<NAME>") or "{}")` — missing/empty side is the designed all-absent state (a non-JSON blob must raise loud, never fall back)')
need('print("filter: %d keys selected" % len(pairs))' in fcode,
     'the pinned count line is not byte-exact: print("filter: %d keys selected" % len(pairs)) (plan INPUT contract — the runbook greps it)')
printers = [ln.strip() for ln in fcode.splitlines() if 'print(' in ln]
need(printers and all('filter: %d keys selected' in ln for ln in printers),
     f'the filter block prints something beyond the count line: {[p[:80] for p in printers]} — the print law: NO values, names-with-values, or blobs ever leave the step (C13 AC5)')
need('echo' not in fcode or not re.search(r'echo[^\n]*(SECRETS_JSON|VARS_JSON|pairs)', fcode),
     'the filter echoes a blob or pair content — count only (C13 AC5)')
for ref in ('"$SECRETS_JSON"', '"$VARS_JSON"', '$SECRETS_JSON', '$VARS_JSON'):
    need(ref not in fcode, f'the filter body $-interpolates {ref} — env names are read via os.environ inside python, never shell-expanded into the source (C13 quoting rule)')
need('.unlink' not in fcode and 'remove(' not in fcode,
     'the filter deletes the pairs file — RUNNER_TEMP is per-job ephemeral by ruling (DECISIONS (f)); cleanup is the runner\'s')

# The invocation: byte-pattern per the plan (UNCHANGED by R8 — C13 AC4).
m = re.search(r'python3 scripts/argocd-fanout\.py --config scripts/argocd-fanout\.json --ref "\$REF"', blob)
need(bool(m), 'no invocation line matching the pinned contract: python3 scripts/argocd-fanout.py --config scripts/argocd-fanout.json --ref "$REF" (the flags/path ARE the C13↔C14 interface; both select arms ride the same bytes)')
for m2 in re.finditer(r'--config\s+("?)([^"\s]+)\1', blob):
    val = m2.group(2)
    need(val == 'scripts/argocd-fanout.json',
         f'--config points at {val!r} — after the R8 recut the ONLY --config target is the checked-in roster (the projection moves to the PAIRS file, never the roster path)')
invocation_lines = [ln for ln in blob.splitlines() if 'argocd-fanout.py' in ln and not ln.strip().startswith('#')]
need(invocation_lines, 'no argocd-fanout.py invocation line found')
for ln in invocation_lines:
    need('ARGOCD_SYNC' not in ln, f'the invocation line references a vault key ({ln.strip()[:100]!r}) — pairs travel via the file, never per-call')
    need('--token' not in ln, 'the invocation passes a --token flag — banned by the CLI contract (tokens ONLY through the pairs file)')

# --- select wiring (D29d/D29c, our family half) -----------------------------------
need('inputs.select' in raw and 'forgejo.event.inputs.select' in raw,
     'the select dual read is incomplete — inputs.select (called form) + forgejo.event.inputs.select (dispatch form) both stand (D29(d): the wiring half of D22 survives D27)')
scratch = re.search(r'mktemp|RUNNER_TEMP', raw)
need(bool(scratch), 'no mktemp/RUNNER_TEMP scratch home — the projected pairs live in scratch, NEVER under the checkout (D29c)')
for ln in blob.splitlines():
    if ln.lstrip().startswith('#'):
        continue
    need(not re.search(r'>\s*"?scripts/argocd-fanout\.json', ln) and not re.search(r'\btee\b[^|;]*scripts/argocd-fanout\.json', ln),
         f'line writes the checked-in roster ({ln.strip()[:100]!r}) — the data files are read-only under D25; projection writes scratch copies')
    need(not re.search(r'>\s*"\$\{?RUNNER_TEMP\}?/pairs\.json', ln),
         f'the fan-out body writes the filter\'s pairs.json ({ln.strip()[:100]!r}) — the projection is a scratch copy; the filter\'s file stays byte-true (the blank/all arm still reads it)')
PY
then
  fail "a6: see the a6 detail above"
fi
ok "a6: env inventory EXACTLY the five names; EVT_REF→forgejo.event.ref (exactly once) + GH_REF→github.ref with the D4 compat note + the exact REF chain; no body interpolation; the filter contract (inline python3 -c, verbatim pair regex, env-name blob reads with {}-fallback, mkdir/chmod 0o600/sort_keys, byte-exact count line as sole print, no $-interpolation, no self-cleanup); the byte-pinned --config-frozen invocation (no --token, no vault key per call); the select dual read and the scratch-home bans (main t11 + moved t11 + D29c recut)"

# --- a7: posture — the script owns both lanes (main t12 + moved t12) -----------------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}
steps = [s for s in (job.get('steps') or []) if isinstance(s, dict)]
blob = '\n'.join(str(s.get('run', '')) for s in steps if s.get('run'))


def need(cond, msg):
    if not cond:
        print(f'FAIL: a7: {msg}', file=sys.stderr)
        sys.exit(1)


# The guard is DEAD: no -z/-n test on any ARGOCD_SYNC name anywhere, and no
# resurrection of the skip-warning wording (it lives ONLY in the script,
# pinned by behavior.sh).
need(not re.search(r'-[zn]\s+"?\$\{?ARGOCD_SYNC', raw),
     'a shell emptiness test on an ARGOCD_SYNC_* name survives — the script owns both lanes (a YAML guard would diverge from the token-side predicate)')
need('sync-fanout not configured' not in raw,
     'the skip-warning string still lives in the workflow — the warning must come from the script\'s stdout (behavior.sh pins its exact bytes), not from a shell echo that cannot see the fleet')

# Blob echo ban: the serialized maps stay inside the filter step; no body
# may echo or print them.
for pat in (r'echo[^\n]*\$?\{?(SECRETS_JSON|VARS_JSON)', r'printf[^\n]*\$?\{?(SECRETS_JSON|VARS_JSON)'):
    hits = [ln.strip()[:100] for ln in blob.splitlines() if re.search(pat, ln) and not ln.lstrip().startswith('#')]
    need(not hits, f'a run body echoes/prints a blob env: {hits} — print law (C13 AC5): the count line is the only data output')

# Written exits die with the enumeration's inertness defense: no exit
# statement in filter or fan-out blocks (the all-invalid select arm falls
# off its if/fi green — falling off IS the designed no-op); the filter fails
# loud via python exceptions ONLY.
need('exit 1' not in blob, 'a written exit 1 appears — the script owns the config-red exit code; the run body must not hand-write failures')
for s in steps:
    if isinstance(s, dict) and s.get('name') in ('resolve fan-out pairs', 'fan out ArgoCD syncs'):
        body = '\n'.join(ln for ln in str(s.get('run', '')).splitlines() if not ln.lstrip().startswith('#'))
        need(not re.search(r'\bexit\b', body),
             f'the {s.get("name")!r} block hand-writes an exit — the filter exits nonzero ONLY via python exceptions (fail-loud [53]); the fan-out propagates the script\'s own code (C13 AC5/AC6)')
need('|| true' not in blob, 'a `|| true` swallow appears — it would push the pair-integrity RED class back into the silent lane (DECISIONS exit-posture refinement, unchanged by R8)')
for ln in blob.splitlines():
    if 'argocd-fanout.py' in ln and not ln.strip().startswith('#'):
        need('||' not in ln, f'the python call is guarded on this line ({ln.strip()[:100]!r}) — it must run UN-guarded under set -euo pipefail so the script-owned RED lanes reach the job exit code')
        need(not re.search(r'=\$\(.*argocd-fanout\.py', ln), f'the python call sits in a command substitution ({ln.strip()[:100]!r}) — its exit code must reach the step, not be captured and dropped')
for tok in ('always(', 'failure(', 'cancelled(', 'success('):
    need(tok not in raw, f'{tok} appears in the file — no result-function posture enters the webhook workflow (a failed call reddens the wrapper; C07 goal 2)')
PY
then
  fail "a7: see the a7 detail above"
fi
ok "a7: no -z guard / no skip-warning echo on ARGOCD_SYNC names anywhere; no blob echo (print law); no written exit in filter or fan-out blocks (the filter fails loud via python exceptions only; the all-invalid arm falls off green); no || true; the python call unguarded and uncaptured; zero result-function tokens file-wide — config RED propagates, warn-green comes from the script's stdout (main t12 + moved t12, the two-halves posture with both lanes script-owned)"

# --- a8: cross-artifact + the PAIRED-projection trap (main t13 + moved t13 + D29c) ---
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
# PARSE-ONLY here (the permanent split, DECISIONS 2026-11-26): the roster's
# KEY SET is behavior.sh t2's schema pin — a workflow suite must not fork a
# second home for it.

CATS = ['home', 'media', 'dev']
JWT = 'aaa.bbb.ccc'


def full_pairs():
    pairs = {}
    for c in CATS:
        pairs['ARGOCD_SYNC_%s_URL' % c.upper()] = 'https://%s.example' % c
        pairs['ARGOCD_SYNC_%s_TOKEN' % c.upper()] = JWT
    return pairs


def check(pairs, env_channel='file'):
    """Run the shipped script's offline --check against a scratch pairs file
    (the CI channel) or the same pairs as env vars (the local/manual
    channel). Returns (rc, out)."""
    fd, p = tempfile.mkstemp(suffix='.json', dir=os.environ.get('TMPDIR', '/tmp/opencode'))
    with os.fdopen(fd, 'w') as f:
        json.dump(pairs, f)
    if env_channel == 'file':
        env = dict(os.environ, ARGOCD_PAIRS_FILE=p)
    else:
        env = dict(os.environ)
        env.pop('ARGOCD_PAIRS_FILE', None)
        for k, v in pairs.items():
            env[k] = v
    r = subprocess.run([sys.executable, fanout, '--config', roster, '--ref', 'refs/heads/main', '--check'],
                       capture_output=True, text=True, env=env)
    os.unlink(p)
    return r.returncode, (r.stdout or '') + (r.stderr or '')


# The trap is real on the SHIPPED script, over the FILE channel: a half pair
# is config-RED naming the category, in BOTH sides; the paired set is green;
# the all-absent file is the warn-green kill lane.
rc, out = check(full_pairs())
if rc != 0:
    print(f'FAIL: a8: the PAIRED full set failed the script\'s own --check — the executed list arm could never be green: {out[-200:]!r}', file=sys.stderr)
    sys.exit(1)
half = full_pairs()
del half['ARGOCD_SYNC_MEDIA_TOKEN']
rc, out = check(half)
if rc == 0 or 'media' not in out or 'missing TOKEN' not in out:
    print(f'FAIL: a8: dropping the TOKEN side did not go red naming media + the missing TOKEN violation (the pairing trap must bite; rc={rc}) — {out[-200:]!r}', file=sys.stderr)
    sys.exit(1)
half = full_pairs()
del half['ARGOCD_SYNC_DEV_URL']
rc, out = check(half)
if rc == 0 or 'dev' not in out or 'missing URL' not in out:
    print(f'FAIL: a8: dropping the URL side did not go red naming dev + the missing URL violation (the trap must bite BOTH sides; rc={rc}) — {out[-200:]!r}', file=sys.stderr)
    sys.exit(1)
rc, out = check({})
if rc != 0 or 'sync-fanout not configured' not in out:
    print(f'FAIL: a8: the empty pairs file did not land in the warn-green kill lane (rc={rc}) — {out[-200:]!r}', file=sys.stderr)
    sys.exit(1)
# The local/manual posture too: the env-scan channel serves the same set
# (one validator, zero divergence — DECISIONS 2026-11-26 b).
rc, out = check(full_pairs(), env_channel='env')
if rc != 0:
    print(f'FAIL: a8: the env-scan channel rejected the paired set (rc={rc}) — {out[-200:]!r}', file=sys.stderr)
    sys.exit(1)
print('  (paired set green on both channels; both half-pair shapes red naming the category; the empty file warn-greens — the D29c trap bites over the R8 channel)')
PY
then
  fail "a8: see the a8 detail above"
fi
ok "a8: py_compile + roster json.load (parse-only; the schema pin lives permanently in behavior.sh t2) + the executed PAIRED-projection fence on the shipped script — paired full set green --check over the FILE and ENV channels, either-side-alone LOUD red naming the category, the empty pairs file warn-greens (the kill lane; the trap a9's executed arm must not step on)"

# --- a9: select grammar executed over the fan-out block (the D29c recut) -------------
# Fixture = a checkout-shaped dir with the REAL roster + script + a delivered
# pairs file under a fake RUNNER_TEMP; a python3 PATH stub records every
# argocd-fanout.py invocation (the config path, the pairs-file env AT CALL
# TIME, and argv) without dialing the fleet; the recorded projection is then
# judged with the real script's own offline --check.
leg_a9() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-argocd-a9.XXXXXX) \
    || { printf 'FAIL: a9: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/repo/scripts" "$sdir/bin" "$sdir/tmp"
  cp "$FANOUT" "$sdir/repo/scripts/argocd-fanout.py" || { printf 'FAIL: a9: harness could not copy the fanout script\n' >&2; return 1; }
  cp "$ROSTER" "$sdir/repo/scripts/argocd-fanout.json" || { printf 'FAIL: a9: harness could not copy the roster\n' >&2; return 1; }
  local jwt='aaa.bbb.ccc'
  local cats='dev home media'
  python3 - "$sdir/tmp/pairs.json" "$jwt" <<'PY'
import json, os, sys
p, jwt = sys.argv[1:3]
pairs = {}
for c in ('dev', 'home', 'media'):
    pairs['ARGOCD_SYNC_%s_URL' % c.upper()] = 'https://%s.cluster.example' % c
    pairs['ARGOCD_SYNC_%s_TOKEN' % c.upper()] = jwt
with open(p, 'w') as f:
    json.dump(pairs, f, sort_keys=True)
os.chmod(p, 0o600)
PY
  cp "$sdir/tmp/pairs.json" "$sdir/pairs.pristine"
  if ! python3 - "$WF" "$sdir/block.sh" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}
cands = [str(s.get('run', '')) for s in (job.get('steps') or [])
         if isinstance(s, dict) and any(
             'argocd-fanout.py' in ln and not ln.lstrip().startswith('#')
             for ln in str(s.get('run', '')).splitlines())]
if len(cands) != 1:
    print(f'FAIL: a9: {len(cands)} run bodies invoke argocd-fanout.py — the executed battery needs exactly the one fan-out step (block-extraction harness, the t16 method)', file=sys.stderr)
    sys.exit(1)
body = cands[0]
body = re.sub(r'\$\{\{[^}]*inputs\.select[^}]*\}\}', '@SEL@', body)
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
    printf 'HIT=\nfor a in "$@"; do case "$a" in *argocd-fanout.py*) HIT=1;; esac; done\n'
    printf 'if [ -n "$HIT" ]; then cfg=""; prev=""; for a in "$@"; do [ "$prev" = "--config" ] && cfg="$a"; prev="$a"; done; printf "cfg=%%s\\npf=%%s\\nargv=%%s\\n" "$cfg" "${ARGOCD_PAIRS_FILE:-}" "$*" >> "$PYTHONRECORD"; exit 0; fi\n'
    printf 'exec "$REAL_PYTHON" "$@"\n'
  } > "$sdir/bin/python3"
  chmod +x "$sdir/bin/python3"

  run_a9() { # run_a9 <label> <SELVAL>
    local label="$1" sel="$2"; shift 2
    : > "$sdir/$label.rec"
    sed "s|@SEL@|$sel|g" "$sdir/block.sh" > "$sdir/$label.sh"
    local rc=0
    ( cd "$sdir/repo" && env PATH="$sdir/bin:$PATH" REAL_PYTHON="$REAL_PYTHON" \
        PYTHONRECORD="$sdir/$label.rec" \
        EVT_REF=refs/heads/main GH_REF= \
        ARGOCD_PAIRS_FILE="$sdir/tmp/pairs.json" \
        RUNNER_TEMP="$sdir/tmp" TMPDIR="$sdir/tmp" \
        "$@" bash "$sdir/$label.sh" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
    printf '%s' "$rc" > "$sdir/$label.rc"
    cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
  }

  cats_of() { # the cluster set the recorded pairs file carries (both sides needed)
    local pf; pf=$(sed -n 's/^pf=//p' "$1" | head -1)
    [ -n "$pf" ] && [ -f "$pf" ] || { printf 'missing\n'; return 0; }
    jq -r 'keys[]' "$pf" | sed 's/^ARGOCD_SYNC_//; s/_\(URL\|TOKEN\)$//' | tr 'A-Z_' 'a-z-' | sort -u | tr '\n' ' ' | sed 's/ $//'
  }
  sides_of() { # per-side key counts of the recorded pairs file, normalized
    local pf; pf=$(sed -n 's/^pf=//p' "$1" | head -1)
    [ -n "$pf" ] && [ -f "$pf" ] || { printf 'missing\n'; return 0; }
    jq -r 'keys[] | select(endswith("_URL")) | "URL"' "$pf" | wc -l | tr -d ' \n'
    printf '/'
    jq -r 'keys[] | select(endswith("_TOKEN")) | "TOKEN"' "$pf" | wc -l | tr -d ' \n'
  }
  full_set='dev home media'

  # blank = today's single un-filtered invocation on the filter's file.
  run_a9 blank ''
  [ "$(cat "$sdir/blank.rc")" = 0 ] || { printf 'FAIL: a9: the blank run exited %s (see %s)\n' "$(cat "$sdir/blank.rc")" "$sdir/blank.log" >&2; return 1; }
  local n; n=$(grep -c '^cfg=' "$sdir/blank.rec" || true)
  [ "$n" = 1 ] || { printf 'FAIL: a9: the blank run made %d fan-out invocations, expected the single delivered-fleet one (D29c)\n' "$n" >&2; return 1; }
  [ "$(sed -n 's/^pf=//p' "$sdir/blank.rec" | head -1)" = "$sdir/tmp/pairs.json" ] \
    || { printf 'FAIL: a9: the blank invocation did not ride the pairs file of the filter (pf=%s) — blank means the delivered fleet, un-projected\n' "$(sed -n 's/^pf=//p' "$sdir/blank.rec" | head -1)" >&2; return 1; }
  [ "$(sed -n 's/^cfg=//p' "$sdir/blank.rec" | head -1)" = 'scripts/argocd-fanout.json' ] \
    || { printf 'FAIL: a9: the blank invocation moved --config off the checked-in roster\n' >&2; return 1; }

  # all == the same delivered-fleet single invocation.
  run_a9 all 'all'
  n=$(grep -c '^cfg=' "$sdir/all.rec" || true)
  [ "$(cat "$sdir/all.rc")" = 0 ] && [ "$n" = 1 ] \
    || { printf 'FAIL: a9: SELECT=all ran %d invocations rc=%s — all means the delivered fleet, the single unfiltered call\n' "$n" "$(cat "$sdir/all.rc")" >&2; return 1; }
  [ "$(sed -n 's/^pf=//p' "$sdir/all.rec" | head -1)" = "$sdir/tmp/pairs.json" ] \
    || { printf 'FAIL: a9: the all invocation did not ride the full delivered pairs file — all never splits the pair\n' >&2; return 1; }

  # list: the PAIRED scratch projection (the trap a8 proved).
  run_a9 list 'home , media'
  n=$(grep -c '^cfg=' "$sdir/list.rec" || true)
  [ "$(cat "$sdir/list.rc")" = 0 ] && [ "$n" = 1 ] \
    || { printf 'FAIL: a9: "home , media" ran %d invocations rc=%s — exactly one, with per-item trim (see %s)\n' "$n" "$(cat "$sdir/list.rc")" "$sdir/list.log" >&2; return 1; }
  local want_pair; want_pair=$(printf 'home\nmedia\n' | sort | tr '\n' ' ' | sed 's/ $//')
  [ "$(cats_of "$sdir/list.rec")" = "$want_pair" ] \
    || { printf 'FAIL: a9: the list projection clusters are %s, expected exactly home + media\n' "$(cats_of "$sdir/list.rec")" >&2; return 1; }
  [ "$(sides_of "$sdir/list.rec")" = '2/2' ] \
    || { printf 'FAIL: a9: the list projection sides are [%s], expected the PAIRED 2 URL + 2 TOKEN — filtering one side without the other walks straight into the half-pair red a8 proves (D29c: the two sides are ONE operation)\n' "$(sides_of "$sdir/list.rec")" >&2; return 1; }
  local pf; pf=$(sed -n 's/^pf=//p' "$sdir/list.rec" | head -1)
  case "$pf" in
    "$sdir/tmp/push-argocd."*/pairs.json) : ;;
    *) printf 'FAIL: a9: the list arm ran with pf=%s — the projection must live in a mktemp push-argocd scratch dir, never the pairs file of the filter or the checkout\n' "$pf" >&2; return 1 ;;
  esac
  cmp -s "$sdir/tmp/pairs.json" "$sdir/pairs.pristine" \
    || { printf 'FAIL: a9: the pairs.json of the filter MOVED under the list arm — the projection is a scratch copy (D29c)\n' >&2; return 1; }
  cmp -s "$sdir/repo/scripts/argocd-fanout.json" "$ROSTER" \
    || { printf 'FAIL: a9: the checked-in roster file in the fixture MOVED under the list arm — the data files are read-only (D25)\n' >&2; return 1; }
  ( cd "$sdir/repo" && ARGOCD_PAIRS_FILE="$pf" python3 scripts/argocd-fanout.py --config scripts/argocd-fanout.json --ref refs/heads/main --check >/dev/null 2>&1 ) \
    || { printf 'FAIL: a9: the projected pairs file fails the real script --check — the arm produced an unpaired projection\n' >&2; return 1; }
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
  [ "$(cats_of "$sdir/mixed.rec")" = "home" ] \
    || { printf 'FAIL: a9: the mixed projection clusters are %s, expected exactly home\n' "$(cats_of "$sdir/mixed.rec")" >&2; return 1; }

  rm -rf "$sdir"
  ok "a9: executed grammar over the fan-out block (python3 recorder stub; real roster + a 3-cluster delivered pairs file) — blank/all == the single invocation on the filter's full file; 'home , media' == the PAIRED scratch projection (both sides together in a mktemp dir, real --check green, filter file and roster byte-unchanged, no token in argv); 'ghost' == announced no-op exit 0; mixed drops with the announce (D29c recut for the R8 channel)"
}
leg_a9 || fail "a9: see the a9 detail above"

# --- a10: the AD-530 passes threading (static byte-pins + executed per-fire) --------
# Static: both invocation sites ride "$PASSES"; the default assignment reads 3;
# no numeric --passes literal survives at any call site (a hardcoded flip IS
# the fleet change H2 defers to the owner); the dispatch range gate is the
# 1|2|3|4|5 case. Executed: the a9 recorder, now with the passes placeholder
# substituted per fire — call-path (empty) fans --passes 3, a dispatched 1
# reaches the script, an out-of-range value announces and keeps 3, and a
# literal expression leak keeps 3 (the F3 class generalized).
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}
steps = [s for s in (job.get('steps') or []) if isinstance(s, dict)]
blob = '\n'.join(str(s.get('run', '')) for s in steps if s.get('run'))


def need(cond, msg):
    if not cond:
        print(f'FAIL: a10: {msg}', file=sys.stderr)
        sys.exit(1)


invoc = [ln.strip() for ln in blob.splitlines()
         if 'argocd-fanout.py' in ln and not ln.strip().startswith('#')]
need(len(invoc) == 2, f'{len(invoc)} invocation lines, expected the two select arms')
for ln in invoc:
    need(ln.endswith('--passes "$PASSES"'),
         f'invocation does not thread the passes variable: {ln[:120]!r} (both arms ride the ONE resolution above the case)')
defaults = re.findall(r'^\s*PASSES=3\s*$', blob, re.MULTILINE)
need(len(defaults) == 1, f'{len(defaults)} literal PASSES=3 default lines, expected exactly one (the fleet default reads 3 — AC3)')
need(not re.search(r'--passes\s+[0-9]', '\n'.join(invoc)),
     'a numeric --passes literal sits at an invocation — the fleet flip to 1 is the owner sign-off leg (D14/H2), never a workflow-side flip; the per-fire value reaches the script only through "$PASSES" (prose comments may name the default)')
need(re.search(r'1\|2\|3\|4\|5\)', blob),
     'the dispatch passes gate must validate the 1-5 range exactly (chunk C02: optional input, default 3, validated 1-5)')
need(blob.count('keeping default 3') == 3,
     'the leak/default announces: two expression-leak guards + one out-of-range announce, each naming the keeps-3 posture (never a silent partial value)')
need('inputs.passes' in raw and 'forgejo.event.inputs.passes' in raw,
     'the passes dual read is incomplete — inputs.passes (called form) + forgejo.event.inputs.passes (dispatch form) both stand (the select dual-read pattern, D29d)')
PY
then
  fail "a10: see the a10 detail above"
fi
ok "a10 static: both invocations thread \"\$PASSES\", the literal default reads 3 exactly once, zero numeric --passes literals (H2 flip ban), the 1-5 gate and the dual read stand"

leg_a10() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-argocd-a10.XXXXXX) \
    || { printf 'FAIL: a10: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/repo/scripts" "$sdir/bin" "$sdir/tmp"
  cp "$FANOUT" "$sdir/repo/scripts/argocd-fanout.py" || { printf 'FAIL: a10: harness could not copy the fanout script\n' >&2; return 1; }
  cp "$ROSTER" "$sdir/repo/scripts/argocd-fanout.json" || { printf 'FAIL: a10: harness could not copy the roster\n' >&2; return 1; }
  local jwt='aaa.bbb.ccc'
  python3 - "$sdir/tmp/pairs.json" "$jwt" <<'PY'
import json, os, sys
p, jwt = sys.argv[1:3]
pairs = {}
for c in ('dev',):
    pairs['ARGOCD_SYNC_%s_URL' % c.upper()] = 'https://%s.cluster.example' % c
    pairs['ARGOCD_SYNC_%s_TOKEN' % c.upper()] = jwt
with open(p, 'w') as f:
    json.dump(pairs, f, sort_keys=True)
os.chmod(p, 0o600)
PY
  if ! python3 - "$WF" "$sdir/block.sh" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
job = jobs.get('sync-fanout') or {}
cands = [str(s.get('run', '')) for s in (job.get('steps') or [])
         if isinstance(s, dict) and any(
             'argocd-fanout.py' in ln and not ln.lstrip().startswith('#')
             for ln in str(s.get('run', '')).splitlines())]
if len(cands) != 1:
    print(f'FAIL: a10: {len(cands)} run bodies invoke argocd-fanout.py — the executed battery needs exactly the one fan-out step', file=sys.stderr)
    sys.exit(1)
body = cands[0]
# select and passes placeholders FIRST (both carry an inputs.* name), then the
# generic sweep; the generic sweep must find nothing left of the dual reads.
body = re.sub(r'\$\{\{[^}]*inputs\.select[^}]*\}\}', '@SEL@', body)
body = re.sub(r'\$\{\{[^}]*inputs\.passes[^}]*\}\}', '@P@', body)
body = re.sub(r'\$\{\{[^}]*\}\}', '', body)
if '${{' in body:
    print('FAIL: a10: staging left an unresolved expression interpolation in the run body', file=sys.stderr)
    sys.exit(1)
open(sys.argv[2], 'w').write(body)
PY
  then
    return 1
  fi
  local REAL_PYTHON; REAL_PYTHON=$(command -v python3)
  {
    printf '#!/usr/bin/env bash\n'
    printf 'HIT=\nfor a in "$@"; do case "$a" in *argocd-fanout.py*) HIT=1;; esac; done\n'
    printf 'if [ -n "$HIT" ]; then prev=""; pv=""; for a in "$@"; do [ "$prev" = "--passes" ] && pv="$a"; prev="$a"; done; printf "argv=%%s\\npasses=%%s\\n" "$*" "$pv" >> "$PYTHONRECORD"; exit 0; fi\n'
    printf 'exec "$REAL_PYTHON" "$@"\n'
  } > "$sdir/bin/python3"
  chmod +x "$sdir/bin/python3"

  run_a10() { # run_a10 <label> <PVALUE> — blank select (delivered fleet) throughout
    local label="$1" pv="$2"
    : > "$sdir/$label.rec"
    sed -e "s|@SEL@||g" -e "s|@P@|$pv|g" "$sdir/block.sh" > "$sdir/$label.sh"
    local rc=0
    ( cd "$sdir/repo" && env PATH="$sdir/bin:$PATH" REAL_PYTHON="$REAL_PYTHON" \
        PYTHONRECORD="$sdir/$label.rec" \
        EVT_REF=refs/heads/main GH_REF= \
        ARGOCD_PAIRS_FILE="$sdir/tmp/pairs.json" \
        RUNNER_TEMP="$sdir/tmp" TMPDIR="$sdir/tmp" \
        bash "$sdir/$label.sh" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
    printf '%s' "$rc" > "$sdir/$label.rc"
    cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
  }
  passes_of() { sed -n 's/^passes=//p' "$1" | head -1; }

  # Called path / unset dispatch input: the fleet default 3 rides the fan.
  run_a10 keep3 ''
  [ "$(cat "$sdir/keep3.rc")" = 0 ] || { printf 'FAIL: a10: the default run exited %s (see %s)\n' "$(cat "$sdir/keep3.rc")" "$sdir/keep3.log" >&2; return 1; }
  [ "$(passes_of "$sdir/keep3.rec")" = "3" ] \
    || { printf 'FAIL: a10: the blank-passes run fanned --passes %s, expected the fleet default 3 (H2: no automated flip)\n' "$(passes_of "$sdir/keep3.rec")" >&2; return 1; }

  # Dispatch --passes 1: the per-fire flag reaches the script (D14 proven mode).
  run_a10 fire1 '1'
  [ "$(passes_of "$sdir/fire1.rec")" = "1" ] \
    || { printf 'FAIL: a10: a dispatched passes=1 fanned --passes %s, expected 1 — the per-fire flag must be exercisable\n' "$(passes_of "$sdir/fire1.rec")" >&2; return 1; }

  # Out of range: announced, default kept (the step never hand-writes an exit).
  run_a10 oob '7'
  [ "$(cat "$sdir/oob.rc")" = 0 ] || { printf 'FAIL: a10: an out-of-range value exited %s — it must announce and keep 3, green (the script owns exits)\n' "$(cat "$sdir/oob.rc")" >&2; return 1; }
  [ "$(passes_of "$sdir/oob.rec")" = "3" ] \
    || { printf 'FAIL: a10: out-of-range fanned --passes %s, expected the kept default 3\n' "$(passes_of "$sdir/oob.rec")" >&2; return 1; }
  grep -q 'outside 1-5' "$sdir/oob.log" \
    || { printf 'FAIL: a10: the out-of-range announce is silent — drops are loud (D21 doctrine)\n' >&2; return 1; }

  # Literal-expression leak (the F3 class): resolves to the default, never a
  # templated string into the fan.
  run_a10 leak '{{ inputs.passes }}'
  [ "$(passes_of "$sdir/leak.rec")" = "3" ] \
    || { printf 'FAIL: a10: a leaked literal fanned --passes %s, expected 3 (unresolved expressions resolve to the default)\n' "$(passes_of "$sdir/leak.rec")" >&2; return 1; }
  grep -q 'unresolved' "$sdir/leak.log" \
    || { printf 'FAIL: a10: the literal leak was not announced\n' >&2; return 1; }

  rm -rf "$sdir"
  ok "a10 executed (python3 recorder stub, real roster + one delivered pair): blank/called keeps --passes 3, a dispatched 1 reaches the script per fire (D14), 7 announces outside-1-5 and keeps 3, an unresolved literal keeps 3 (H2 flip ban proven, not asserted)"
}
leg_a10 || fail "a10: see the a10 detail above"

printf 'PASS: forgejo-push-argocd checks (%d ok)\n' "$checks"
