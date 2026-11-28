#!/usr/bin/env bash
# Offline contract suite for .forgejo/workflows/push-mirrors.yaml +
# scripts/mirror-push.sh (cf-159 C07, D18/D20/D23 — the push fan-out redesign).
#
# The two C06 per-destination push jobs became ONE main-sync call job onto
# this called workflow; the per-destination loop lives in the script (D20: the
# fan-out-logic-home precedent — cf-139 R6 made scripts/argocd-fanout.py the
# sync fan-out's home, and an inline per-destination step block would re-mint
# the duplication D18 exists to kill). Paired per the D29b suite law: this
# file is push-mirrors.yaml's suite home, the way forgejo-main-sync.sh is
# main-sync's.
#
# Pins, by leg (AC trace: p1[AC2 shape] p2[AC2 triggers] p3[AC1/AC2 guard]
# p4[AC2/AC4 push law] p5[AC2 credentials] p6[AC2/AC5 invocation+select read]
# p7[AC4 destination table] p8[AC4 executed battery] p9[AC5 grammar parity]):
# prod-only guard class survives D18 verbatim (D14: only prod pushes out);
# never-force anywhere (D15 posture); attempt-all-then-aggregate-red with the
# not-configured warn-green (D23); the D15 placements ARE the table names
# (PUSH_URL_<NAME_UPPER>/PUSH_TOKEN_<NAME_UPPER> derived from the rows, one
# naming authority); select grammar per D21 with BLANK == both (its today).
# D31 (expansion adopted): the workflow is a CALLEE — its jobs display under
# server expansion, so every job carries a unique name: (the display rows)
# and the file's own jobs keep their lab labels; the runs-on ban fences the
# main-sync wrappers and lives in forgejo-main-sync.sh's t14.
#
# RED-FIRST by design (test wave before dev wave): both target files are
# authored by C07 dev, so p1 reddens on existence and every later leg names
# the contract the dev round must satisfy. p8 executes mirror-push.sh against
# scratch bare remotes through a PATH git shim that maps the composed
# credential URL onto the local path — the C06 https composition stays
# byte-under-test while the transport stays offline.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-push-mirrors.sh
# Env: PUSH_MIRRORS_WF=<path> and MIRROR_PUSH_SCRIPT=<path> retarget the two
#      artifacts (pre-C07 proxy green-checks, mutation tests).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${PUSH_MIRRORS_WF:-.forgejo/workflows/push-mirrors.yaml}"
SCRIPT="${MIRROR_PUSH_SCRIPT:-scripts/mirror-push.sh}"
case "$SCRIPT" in
  /*) ;;
  *) SCRIPT="$PWD/$SCRIPT" ;;  # the battery runs the script from scratch cwds
esac

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

# --- p1: shape ------------------------------------------------------------
[ -f "$WF" ] || fail "p1: $WF does not exist (C07 Task 1 authors it; red-first by design)"
python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' "$WF" \
  || fail "p1: $WF does not parse as YAML"
[ -f "$SCRIPT" ] || fail "p1: $SCRIPT does not exist (D20: the fan-out logic home is the script, not inline steps)"
bash -n "$SCRIPT" || fail "p1: bash -n rejected $SCRIPT"
ok "p1: $WF exists and parses; $SCRIPT exists and is syntactically valid bash"

# --- p2: triggers + name pins ----------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw)
trig = doc.get(True) or doc.get('on')
jobs = (doc or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: p2: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(trig, dict), 'no top-level on: mapping')
need(set(trig) == {'workflow_call', 'workflow_dispatch'},
     f'on: keys are {sorted(map(str, trig))}, expected exactly workflow_call + workflow_dispatch (D18 part 2: its OWN workflow, dispatchable as the post-mint re-push hatch)')
for arm in ('workflow_call', 'workflow_dispatch'):
    blk = trig[arm] if isinstance(trig[arm], dict) else {}
    sel = (blk.get('inputs') or {}).get('select')
    need(isinstance(sel, dict) and sel.get('type') == 'string' and sel.get('default') == '',
         f'{arm}.inputs.select is {sel!r}, expected a string input defaulting to "" (D26/D29e: the family name stands; D27: the input is the workflow\'s OWN — every fan fire runs today\'s behavior)')
    desc = str((sel or {}).get('description') or '').lower()
    need('all' in desc and 'comma' in desc,
         f'{arm}.inputs.select description {desc!r} must carry the grammar (D21: the input description carries the comma-list grammar; the retired space form makes the loss visible there)')
need(str(doc.get('name') or '') == 'Push repository mirrors',
     f'workflow display name is {doc.get("name")!r}, expected "Push repository mirrors" (D20: the verb-first display name of the file family)')
# D31: expansion rows display the job name: — every job carries one, unique in the file.
names = [str((j or {}).get('name') or '') for j in jobs.values()]
need(names and all(n for n in names), f'jobs without a name: field: {[k for k, v in zip(jobs, names) if not v]} (D31: unique job name fields are the expansion display labels)')
need(len(set(names)) == len(names), f'job name fields are not unique: {names}')
PY
then
  fail "p2: see the p2 detail above"
fi
ok "p2: on: is exactly {workflow_call, workflow_dispatch} both carrying the select string input (grammar in the description), display name 'Push repository mirrors', every job has a unique name: (D31 expansion labels)"

# --- p3: the prod-only guard class ------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
GUARD = "contains(vars.ROLE, 'prod')"
LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: p3: {msg}', file=sys.stderr)
        sys.exit(1)


inner = jobs.get('push-mirrors')
need(isinstance(inner, dict), f'no inner push-mirrors job (D20: call job and inner job share the name — the grep-stable triple with push-mirrors.yaml and forgejo-push-mirrors.sh)')
need(str(inner.get('if') or '') == GUARD,
     f'inner job if is {inner.get("if")!r}, expected {GUARD!r} byte-exact (D14 survives D18 verbatim: these pushes stay prod only; the dev-role instance firing the dispatch is a prod-guarded no-op)')
need("contains(vars.ROLE, 'dev')" not in raw,
     'the file gained a dev term — the push-class widen re-opens the ping-pong D14 closes (no-widen tooth)')
need(inner.get('runs-on') in LABELS, f'inner runs-on is {inner.get("runs-on")!r}, not a lab label (the callee job runs on its own label under expansion — RESEARCH [4])')
need('vars.ROLE == null' not in raw, 'a ROLE == null widening entered (the polarity law: unset fires nothing)')
PY
then
  fail "p3: see the p3 detail above"
fi
ok "p3: inner job push-mirrors guards byte-equal contains(vars.ROLE, 'prod') (D14/D20), no dev widen, no null widen, lab label"

# --- p4: the push law across workflow + script --------------------------------
if ! python3 - "$WF" "$SCRIPT" <<'PY'
import re, sys, yaml

wf_path, script_path = sys.argv[1], sys.argv[2]
wf = open(wf_path).read()
sc = open(script_path).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: p4: {msg}', file=sys.stderr)
        sys.exit(1)


for path, raw in (('workflow', wf), ('script', sc)):
    for pat in ('--force', '+refs', 'git push -f', 'force-with-lease'):
        n = raw.count(pat)
        need(n == 0, f'{path} carries {pat!r} {n} time(s), expected zero (D15/D20: a refused non-fast-forward is the loud classify, never an overwrite)')
jobs = (yaml.safe_load(wf) or {}).get('jobs') or {}
inner = jobs.get('push-mirrors') or {}
steps = inner.get('steps') or []
uses = [s for s in steps if isinstance(s, dict) and str(s.get('uses', '')).startswith('actions/checkout@')]
need(len(uses) == 1, f'{len(uses)} checkout steps — the job carries exactly one')
need(str(uses[0].get('uses')) == 'actions/checkout@v7', f'checkout is {uses[0].get("uses")!r}, expected actions/checkout@v7 (the file pins action majors like its neighbors)')
fd = (uses[0].get('with') or {}).get('fetch-depth')
need(type(fd) is int and fd == 0, f'checkout fetch-depth is {fd!r}, expected the integer 0 (the push-negotiation law: a one-commit shallow clone cannot negotiate a non-force push)')
exec_lines = [ln for ln in sc.splitlines()
              if re.search(r'(^|[;&|(]|\s)(git\s+push)\b', ln) and not ln.lstrip().startswith('#')]
need(len(exec_lines) == 1, f'{len(exec_lines)} executable git push statements in the script, expected exactly one (D23: one composition, per-leg loop drives it — the C06 one-push-per-job property moves into the loop, not into more pushes)')
stmt = exec_lines[0]
need('x-access-token:' in sc,
     'no x-access-token composition in the script — the C06 credential-URL form must travel')
need(re.search(r'\$\{[A-Za-z_][A-Za-z0-9_]*#https://\}', sc),
     'no ${VAR#https://} scheme strip — the C06 rest= strip is the composition law (per-leg variable is the loop\'s own)')
need(re.search(r'HEAD:refs/heads/\$\{?[A-Za-z_][A-Za-z0-9_]*', stmt),
     f'the push refspec {stmt.strip()[:120]!r} does not interpolate the branch from config (D18 part 1: "account[ing] for the addition of the branch" — the BRANCH is the table field, never a hardcoded ref)')
need('refs/heads/main' not in re.sub(r'(?m)^\s*#.*$', '', sc),
     'a refs/heads/main push refspec entered the script (R2: the mirrors push the upstream branch from the table, never main)')
PY
then
  fail "p4: see the p4 detail above"
fi
ok "p4: zero force spellings in workflow+script; one actions/checkout@v7 with the integer fetch-depth: 0; ONE git push statement with the C06 composition and a config-interpolated HEAD:refs/heads/<branch> refspec, no :main form"

# --- p5: credentials — exactly-once, env-map only, no literals, runbook --------
if ! python3 - "$WF" "$SCRIPT" <<'PY'
import re, sys, yaml

wf_path, script_path = sys.argv[1], sys.argv[2]
raw = open(wf_path).read()
sc = open(script_path).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: p5: {msg}', file=sys.stderr)
        sys.exit(1)


def count(key, text):
    # Boundary-anchored: PUSH_TOKEN_DEVG would not count as PUSH_TOKEN_DEV.
    return len(re.findall(re.escape(key) + r'(?![0-9A-Za-z_])', text))


for key, qual in (('vars.PUSH_URL_DEV', 'PUSH_URL_DEV'), ('secrets.PUSH_TOKEN_DEV', 'PUSH_TOKEN_DEV'),
                  ('vars.PUSH_URL_PROXY_BACKUP', 'PUSH_URL_PROXY_BACKUP'), ('secrets.PUSH_TOKEN_PROXY_BACKUP', 'PUSH_TOKEN_PROXY_BACKUP')):
    n = count(key, raw)
    need(n == 1, f'{key} occurs {n} time(s) in the workflow, expected exactly once (the qualified wiring; the header pointer sentence may name the placement, a second WIRING may not)')
    need(qual in str(jobs), f'{qual} is not referenced under any job')

inner = jobs.get('push-mirrors') or {}
env_keys = set()
for src in [inner.get('env') or {}] + [s.get('env') or {} for s in (inner.get('steps') or []) if isinstance(s, dict)]:
    env_keys |= set(src)
for key in ('PUSH_URL_DEV', 'PUSH_TOKEN_DEV', 'PUSH_URL_PROXY_BACKUP', 'PUSH_TOKEN_PROXY_BACKUP'):
    # env-map only: each key arrives as a step/job env entry, and no run body
    # interpolates it (values interpolated into run bodies land in the step
    # script file the runner writes — the [27][29] doctrine the family keeps).
    need(key in env_keys, f'{key} is not an env: key — the vault values must reach the script through env maps only')
for s in (inner.get('steps') or []):
    if not isinstance(s, dict) or 'run' not in s:
        continue
    for ln in str(s['run']).splitlines():
        if ln.lstrip().startswith('#'):
            continue
        # Credentials never ride a run body (they would land in the step
        # script file the runner writes); the input RAW-capture idiom is the
        # sanctioned interpolation (the C05 F3 belt shape, D22's guard).
        need('secrets.' not in ln, f'run body line interpolates a secret expression: {ln.strip()[:100]!r} — vault values come through env maps only')
        need(not re.search(r'vars\.PUSH_', ln), f'run body interpolates a destination var ({ln.strip()[:100]!r}) — destinations arrive via env maps too (the C06 composition law)')
for host in ('github.com/', 'git.scifi.farm', 'spencerslab.com', 'scifi.farm'):
    need(host not in raw, f'instance host literal {host!r} in the workflow (destinations are instance-side vars; AGENTS.md: no workflow names an instance URL)')
need('http://' not in raw and 'https://' not in raw, 'a URL scheme literal is in the workflow — the file carries no repo URL, the law that keeps it safe to host on both instances')
# D20(3): the script DERIVES the key names from the table rows (indirect
# expansion) — spelling a placement out loud there would split the naming
# authority across two files, exactly the drift class C04 retired.
sc_code = '\n'.join(ln for ln in sc.splitlines() if not ln.lstrip().startswith('#'))
for key in ('PUSH_URL_DEV', 'PUSH_TOKEN_DEV', 'PUSH_URL_PROXY_BACKUP', 'PUSH_TOKEN_PROXY_BACKUP'):
    need(key not in sc_code, f'the script hardcodes {key} — vault keys derive from the row name via indirect expansion (D20: the table name IS the placement, one naming authority)')
need(re.search(r'PUSH_(URL|TOKEN)_\$\{', sc) and '${!' in sc,
     'no PUSH_URL_${..}/PUSH_TOKEN_${..} + ${! indirect-derivation shape in the script (D20(3))')
# The owner-mint runbook comment moved into this file's header (Task 1).
header = '\n'.join(ln for ln in raw.splitlines() if ln.lstrip().startswith('#'))
need('PUSH_TOKEN_PROXY_BACKUP' in header and re.search(r'(?i)runbook', header) and re.search(r'(?i)owner', header),
     'the header lost the owner-mint runbook sentence for the proxy-backup PAT (D15/D16: the file documents the placement the runbook creates; the mint is still pending, hence D23 not-configured warn-green)')
for tok in ('FORGEJO_TOKEN', 'GITHUB_TOKEN'):
    need(tok not in raw, f'the automatic per-run token {tok} is referenced (same-repo only; it can never credential an external mirror push)')
reserved = re.findall(r'(?:secrets|vars)\.((?:GITHUB|FORGEJO)[A-Za-z0-9_]*)', raw)
need(not reserved, f'reserved-prefix key reference(s): {", ".join(reserved)}')
PY
then
  fail "p5: see the p5 detail above"
fi
ok "p5: the four PUSH_* placements exactly once each (vars./secrets. qualified, env-map only, no run-body interpolation); zero URL/host literals; the script derives key names from the table (no hardcoded placements); owner-mint runbook comment present; no reserved-prefix or automatic-token reference"

# --- p6: invocation + the select dual-read with the leaked-literal guard -------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
inner = jobs.get('push-mirrors') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: p6: {msg}', file=sys.stderr)
        sys.exit(1)


steps = inner.get('steps') or []
need(any(isinstance(s, dict) and s.get('name') == 'diag' for s in steps),
     'no diag step (neighbors carry one; it echoes ROLE for instance-side debugging)')
diag = next(s for s in steps if isinstance(s, dict) and s.get('name') == 'diag')
need('vars.ROLE' in str(diag.get('run', '')) and 'ROLE=' in str(diag.get('run', '')),
     f'diag does not echo ROLE like its neighbors: {diag.get("run")!r:.120}')
script_steps = [s for s in steps if isinstance(s, dict) and 'mirror-push.sh' in str(s.get('run', ''))]
need(len(script_steps) == 1, f'{len(script_steps)} steps invoke mirror-push.sh, expected ONE script-invocation step (AC2: the fan-out home is the script)')
call_body = str(script_steps[0].get('run', ''))
call_lines = [ln for ln in call_body.splitlines() if 'mirror-push.sh' in ln and not ln.strip().startswith('#')]
for ln in call_lines:
    need('||' not in ln, f'the script call is guarded ({ln.strip()[:100]!r}) — the sync-fanout posture precedent: the call stays UN-guarded so script errors reach the job exit code (D23)')
    need(re.search(r'bash scripts/mirror-push\.sh', ln), f'the invocation {ln.strip()[:100]!r} is not the pinned form: bash scripts/mirror-push.sh')
# The select read: dual accessor + leaked-literal guard in ONE run block
# (D22 wiring half surviving D27; D4: never bet the fleet on one accessor).
need('inputs.select' in raw, 'no inputs.select read — the documented called-workflow form must be one of the accessors')
need('forgejo.event.inputs.select' in raw, 'no forgejo.event.inputs.select fallback — the fleet-proven dispatch accessor is the other half of the dual read')
need(re.search(r"\*'?\{\{'*", call_body) or re.search(r'case "\$\{?SELECT', call_body) or "'{{'" in call_body,
     'the run block carries no \'{{\' leaked-literal guard — an unresolved expression reaching bash as literal text is the C05 F3 incident class generalized to inputs (D22/D4); a still-{{-bearing value must resolve to empty (today\'s behavior), never to a wrong set')
need(re.search(r'(?i)echo.*(unresolved|literal|leak|guard)', call_body),
     'the leaked-literal resolution is silent — D22: the leak is announced')
envk = set()
for src in [inner.get('env') or {}] + [s.get('env') or {} for s in steps if isinstance(s, dict)]:
    envk |= set(src)
need('SELECT' in envk or re.search(r'SELECT=', call_body),
     'SELECT never reaches the script (env key or inline assignment) — the script\'s env contract is SELECT (D21 unification)')
PY
then
  fail "p6: see the p6 detail above"
fi
ok "p6: diag echoes ROLE; exactly one UN-guarded bash scripts/mirror-push.sh step; the select dual read (inputs.select + forgejo.event.inputs.select) with the '{{' leaked-literal guard and its announce, feeding the script's SELECT contract"

# --- p7: the destination table schema ------------------------------------------
if ! python3 - "$SCRIPT" <<'PY'
import re, sys

sc = open(sys.argv[1]).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: p7: {msg}', file=sys.stderr)
        sys.exit(1)


rows = re.findall(r'(?m)^[ \t]*"?([a-z][a-z0-9-]*)\|([a-z][a-z0-9._-]*)"?\s*(?:#.*)?$', sc)
names = dict(rows)
need(set(names) == {'dev', 'proxy-backup'},
     f'table rows are {sorted(names)}, expected exactly dev|... + proxy-backup|... (D20(3): the rows are the D15 placements — a rename away from them splits the credential-name authority across two files)')
need(names.get('dev') == 'upstream' and names.get('proxy-backup') == 'upstream',
     f'branches are {names}, expected upstream for both rows (D14: prod-main content rides the upstream BRANCH — the branch is the config field D18 added)')
PY
then
  fail "p7: see the p7 detail above"
fi
ok "p7: the name|branch table carries exactly dev|upstream + proxy-backup|upstream (D20: table name IS the vault placement, branch is config)"

# --- p8: executed battery on scratch bare remotes --------------------------------
# mirror-push.sh consumes: SELECT, PUSH_URL_<NAME_UPPER>, PUSH_TOKEN_<NAME_UPPER>
# per row; it classifies each leg as dest=<name> result=ok|up-to-date|refused|
# not-configured. The git PATH shim maps the composed https://…@<path> URL onto
# the local bare repo, so the script runs its real composition offline.
run_mirror() { # run_mirror <sdir> <label> <VAR=val>... -> $sdir/<label>.out/.rc
  local sdir="$1" label="$2"; shift 2
  local GITREAL
  GITREAL=$(command -v git)  # the shim must exec the REAL binary — a bare
  {                          # `git` under the shimmed PATH would re-enter it
    printf '#!/usr/bin/env bash\n'
    printf 'if [ "$1" = push ]; then\n  url="$2"; shift 2\n  case "$url" in https://*) url="${url#https://}"; url="${url#*@}";; esac\n  printf "%%s " "$url" "$@" >> "$ARGVLOG"\n  printf "\\n" >> "$ARGVLOG"\n  exec "%s" push "$url" "$@"\nfi\n' "$GITREAL"
    printf 'exec "%s" "$@"\n' "$GITREAL"
  } > "$sdir/bin/git"
  chmod +x "$sdir/bin/git"
  local rc=0
  ( cd "$sdir/work" && env PATH="$sdir/bin:$PATH" ARGVLOG="$sdir/$label.argv" \
      PUSH_URL_DEV="https://$sdir/dev.git" PUSH_TOKEN_DEV=tokdev \
      PUSH_URL_PROXY_BACKUP="https://$sdir/backup.git" PUSH_TOKEN_PROXY_BACKUP=tokbackup \
      "$@" bash "$SCRIPT" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
  printf '%s' "$rc" > "$sdir/$label.rc"
  cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
}

new_scratch() { # one fresh world per case group: remotes + 2-commit work repo
  local sdir="$1"
  rm -rf "$sdir"; mkdir -p "$sdir/bin"
  git init -q --bare "$sdir/dev.git" >/dev/null 2>&1
  git init -q --bare "$sdir/backup.git" >/dev/null 2>&1
  git init -q "$sdir/work" >/dev/null 2>&1
  git -C "$sdir/work" config user.email test@example.invalid
  git -C "$sdir/work" config user.name test
  echo a > "$sdir/work/a.txt" && git -C "$sdir/work" add -A && git -C "$sdir/work" commit -qm a
  echo b > "$sdir/work/b.txt" && git -C "$sdir/work" add -A && git -C "$sdir/work" commit -qm b
}

diverge() { # move <remote>'s upstream AHEAD of the work repo, non-force, so
  # the script's next plain push faces a refused non-fast-forward (the D15
  # "the mirror must not silently stop being a mirror" class).
  local sdir="$1" remote="$2" side="$sdir/side.$$"
  git clone -q -b upstream --single-branch "$remote" "$side" >/dev/null 2>&1 \
    || { printf 'harness: could not clone the remote for the diverged setup\n' >&2; return 1; }
  git -C "$side" config user.email other@example.invalid
  git -C "$side" config user.name other
  echo side > "$side/x.txt" && git -C "$side" add -A && git -C "$side" commit -qm side
  git -C "$side" push -q origin HEAD:refs/heads/upstream \
    || { printf 'harness: the side advance failed\n' >&2; return 1; }
  rm -rf "$side"
}

dest_lines() { grep -oE 'dest=[a-z-]+ result=[a-z-]+' "$1" | sort -u || true; }

leg_p8() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-p8.XXXXXX) \
    || { printf 'FAIL: p8: harness could not stage the scratch dir\n' >&2; return 1; }

  # x1 create-via-push: empty dev remote, subset SELECT=dev.
  new_scratch "$sdir"
  run_mirror "$sdir" x1 SELECT=dev
  [ "$(cat "$sdir/x1.rc")" = 0 ] || { printf 'FAIL: p8: the create leg exited %s — pushing a fresh mirror branch is green — see %s\n' "$(cat "$sdir/x1.rc")" "$sdir/x1.log" >&2; return 1; }
  grep -q 'dest=dev result=ok' "$sdir/x1.log" \
    || { printf 'FAIL: p8: the create leg did not classify dest=dev result=ok — see %s\n' "$sdir/x1.log" >&2; return 1; }
  [ "$(git --git-dir "$sdir/dev.git" rev-parse refs/heads/upstream)" = "$(git -C "$sdir/work" rev-parse HEAD)" ] \
    || { printf 'FAIL: p8: the create leg did not land HEAD on refs/heads/upstream\n' >&2; return 1; }
  if dest_lines "$sdir/x1.log" | grep -q 'proxy-backup'; then
    printf 'FAIL: p8: SELECT=dev still attempted proxy-backup (the subset arm is not a list)\n' >&2; return 1
  fi
  grep -qiE 'summary' "$sdir/x1.log" \
    || { printf 'FAIL: p8: no summary line — the audit grammar is per-leg lines + one summary (D23: the job goes red NAMING the failing legs)\n' >&2; return 1; }

  # x2 up-to-date: the calm re-fire.
  run_mirror "$sdir" x2 SELECT=dev
  [ "$(cat "$sdir/x2.rc")" = 0 ] || { printf 'FAIL: p8: the up-to-date re-fire exited %s — the mirror already carrying the content is data, not failure (D18: up-to-date is the calm green)\n' "$(cat "$sdir/x2.rc")" "$sdir/x2.log" >&2; return 1; }
  grep -q 'dest=dev result=up-to-date' "$sdir/x2.log" \
    || { printf 'FAIL: p8: the re-fire did not classify dest=dev result=up-to-date — see %s\n' "$sdir/x2.log" >&2; return 1; }

  # x3 divergence: the LOUD class, never force.
  diverge "$sdir" "$sdir/dev.git"
  local MARK_BEFORE; MARK_BEFORE=$(git --git-dir "$sdir/dev.git" rev-parse refs/heads/upstream)
  run_mirror "$sdir" x3 SELECT=dev
  local rc; rc=$(cat "$sdir/x3.rc")
  [ "$rc" != 0 ] || { printf 'FAIL: p8: a DIVERGED mirror push went green — the mirror silently stopped being a mirror (D15 posture: refusal is loud)\n' >&2; return 1; }
  grep -q 'dest=dev result=refused' "$sdir/x3.log" \
    || { printf 'FAIL: p8: the divergence did not classify dest=dev result=refused — see %s\n' "$sdir/x3.log" >&2; return 1; }
  [ "$(git --git-dir "$sdir/dev.git" rev-parse refs/heads/upstream)" = "$MARK_BEFORE" ] \
    || { printf 'FAIL: p8: the refused leg MOVED the target — that is a force, whatever it is spelled\n' >&2; return 1; }
  if grep -qE -- '--force|(^| )-f( |$)' "$sdir/x3.argv"; then
    printf 'FAIL: p8: a force spelling reached the git argv\n' >&2; return 1
  fi

  # x4 aggregate: dev diverges, backup up-to-date — BOTH attempted, exit 1.
  ( cd "$sdir/work" && git push -q "$sdir/backup.git" HEAD:refs/heads/upstream ) || { printf 'FAIL: p8: harness could not seed the backup remote\n' >&2; return 1; }
  run_mirror "$sdir" x4 SELECT=all
  rc=$(cat "$sdir/x4.rc")
  [ "$rc" != 0 ] || { printf 'FAIL: p8: one refused leg stayed green — aggregate red is the D23 posture\n' >&2; return 1; }
  grep -q 'dest=dev result=refused' "$sdir/x4.log" || { printf 'FAIL: p8: x4 lost the refused leg line — see %s\n' "$sdir/x4.log" >&2; return 1; }
  grep -q 'dest=proxy-backup result=up-to-date' "$sdir/x4.log" \
    || { printf 'FAIL: p8: x4 never attempted proxy-backup after dev refused — the no-fail-fast teeth: a dev refusal must not strand the backup attempt (D23: attempt-ALL, the backup IS the point of the leg)\n' >&2; return 1; }

  # x5 missing placement: warn-green (D23 — the proxy-backup PAT mint is pending).
  new_scratch "$sdir"
  run_mirror "$sdir" x5 SELECT= PUSH_URL_PROXY_BACKUP= PUSH_TOKEN_PROXY_BACKUP=
  rc=$(cat "$sdir/x5.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: a missing placement exited %s — not-yet-minted credentials are the DESIGNED state (D16), warn-skip green, never red (D23)\n' "$rc" >&2; return 1; }
  grep -q 'dest=proxy-backup result=not-configured' "$sdir/x5.log" \
    || { printf 'FAIL: p8: the missing placement did not classify dest=proxy-backup result=not-configured — see %s\n' "$sdir/x5.log" >&2; return 1; }
  grep -qE 'dest=dev result=(ok|up-to-date)' "$sdir/x5.log" \
    || { printf 'FAIL: p8: the configured leg did not run alongside the warn-skip\n' >&2; return 1; }

  # x6 trim: ' proxy-backup ' selects the same single destination as bare.
  run_mirror "$sdir" x6 "SELECT= proxy-backup "
  rc=$(cat "$sdir/x6.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the trimmed single-item list exited %s — see %s\n' "$rc" "$sdir/x6.log" >&2; return 1; }
  grep -q 'dest=proxy-backup result=ok' "$sdir/x6.log" \
    || { printf 'FAIL: p8: " proxy-backup " did not trim onto its destination — per-item [[:space:]] trim is the owner sentence (D18 part 3 / D21) — see %s\n' "$sdir/x6.log" >&2; return 1; }
  if dest_lines "$sdir/x6.log" | grep -q 'dest=dev'; then
    printf 'FAIL: p8: the trimmed list also fired dev (trim must not widen)\n' >&2; return 1
  fi

  # x7 unknown: dropped WITH the announce, nothing pushed.
  new_scratch "$sdir"
  run_mirror "$sdir" x7 SELECT=ghost
  rc=$(cat "$sdir/x7.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the all-unknown list exited %s — a typo selects nothing, it does not red the fan (D29c doctrine: announced no-op, the next push self-heals)\n' "$rc" >&2; return 1; }
  grep -q 'ghost' "$sdir/x7.log" \
    || { printf 'FAIL: p8: the unknown item was dropped SILENTLY — drop-announce is the never-silent law (D21)\n' >&2; return 1; }
  [ -z "$(dest_lines "$sdir/x7.log")" ] \
    || { printf 'FAIL: p8: the unknown-only list still ran a destination leg — see %s\n' "$sdir/x7.log" >&2; return 1; }
  rm -rf "$sdir"
  ok "p8: executed on scratch bare remotes through the URL-mapping git shim — create ok / up-to-date calm / divergence refused RED with the target unmoved / aggregate: one refused still ATTEMPTS the other and exits 1 (the D23 no-fail-fast teeth) / missing placement warn-green / trimmed list selects one / unknown dropped announced with zero pushes"
}
leg_p8 || fail "p8: see the p8 detail above"

# --- p9: grammar parity — blank == all == both ------------------------------------
leg_p9() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-p9.XXXXXX) \
    || { printf 'FAIL: p9: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir"
  run_mirror "$sdir" blank SELECT=
  run_mirror "$sdir" allt SELECT=all
  local b a
  b=$(sed -n 's/.*dest=\([a-z-]*\) result=.*/\1/p' "$sdir/blank.log" | sort -u)
  a=$(sed -n 's/.*dest=\([a-z-]*\) result=.*/\1/p' "$sdir/allt.log" | sort -u)
  [ "$(cat "$sdir/blank.rc")" = 0 ] && [ "$(cat "$sdir/allt.rc")" = 0 ] \
    || { printf 'FAIL: p9: blank exited %s / all exited %s — both are the calm both-destinations run\n' "$(cat "$sdir/blank.rc")" "$(cat "$sdir/allt.rc")" >&2; return 1; }
  [ "$b" = "$a" ] || { printf 'FAIL: p9: blank attempted (%s) and all attempted (%s) disagree on the destination SET (result values may differ — the second run on the same remotes legitimately reports up-to-date)\n' "$b" "$a" >&2; return 1; }
  if ! printf '%s\n' "$b" | grep -qx 'dev' || ! printf '%s\n' "$b" | grep -qx 'proxy-backup'; then
    printf 'FAIL: p9: blank/all did not attempt BOTH destinations (%s) — mirrors are the point of the file\n' "$b" >&2; return 1
  fi
  rm -rf "$sdir"
  ok "p9: blank == all == both destinations attempted, identical audit sets, green (D21 grammar parity for the destination domain)"
}
leg_p9 || fail "p9: see the p9 detail above"

printf 'PASS: forgejo-push-mirrors checks (%d ok)\n' "$checks"
