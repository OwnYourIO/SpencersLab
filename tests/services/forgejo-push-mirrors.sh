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
# not-configured warn-green (D23); C08/D34 replaced the per-name placement
# model with ONE vault — the workflow maps only MIRROR_PUSH_TOKENS (name:token
# records — the record grammar, the mirror vault's own since cf-139 R8 moved
# the ArgoCD fan-out to delivered key pairs) and the script's roster rows carry
# the full name|branch|url truth, so destinations are DISCOVERED, never
# hardcoded; select grammar per D21 with BLANK == both (its today).
# D31 (expansion adopted): the workflow is a CALLEE — its jobs display under
# server expansion, so every job carries a unique name: (the display rows)
# and the file's own jobs keep their lab labels; the runs-on ban fences the
# main-sync wrappers and lives in forgejo-main-sync.sh's t14.
#
# RED-FIRST by design (test wave before the C08 dev wave): the p-series pins
# the D34 one-vault contract and reddens against the shipped C07 shape — the
# env block still maps the four per-name placements and the rows carry no url.
# p8 executes a SCRATCH COPY of mirror-push.sh whose two roster URLs are
# sed-swapped onto local bare-repo paths (D35(5): the table is checked-in data,
# so no per-name env seam may re-enter the battery), fed fake records through
# MIRROR_PUSH_TOKENS, behind a PATH git shim that maps the composed
# credential URL onto the local path — the https composition stays
# byte-under-test while the transport stays offline.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-push-mirrors.sh
# Env: PUSH_MIRRORS_WF=<path> and MIRROR_PUSH_SCRIPT=<path> retarget the two
#      artifacts (designed-shape proxy green-checks, mutation tests).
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
# C08 (D35(2)): the ssh remotes stay the LOCAL git identity — every roster row
# is https:// or the script config-DIES, and neither file may spell ssh://.
for path, raw in (('workflow', wf), ('script', sc)):
    need('ssh://' not in raw, f'{path} carries an ssh:// URL (D35(2): the runner no-ssh law — the roster URLs are the verified https forms, the ssh remotes stay local)')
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
# The strip composes over the ROW url, not a per-name env: the source
# variable of the ${VAR#https://} fragment must be a read-target of the
# pipe-split row read (AC4: the composition runs over row url + record token).
code = '\n'.join(ln for ln in sc.splitlines() if not ln.lstrip().startswith('#'))
m = re.search(r'\$\{(\w+)#https://\}', code)
need(m, 'no ${VAR#https://} scheme strip in the script code — the C06 rest= strip is the composition law (D34 keeps the consumer, Task 2: ${url#https://})')
src = m.group(1)
need(re.search(r'(?:^|[;&|(\s])read\b[^\n]*\b' + re.escape(src) + r'\b', code),
     f'the strip source {src!r} is not a row-read variable — the composition must consume the roster row url (AC4); a per-name env feeding it would re-mint the D34-retired lookup class')
for pat in ('PUSH_URL_', 'PUSH_TOKEN_'):
    need(pat not in code, f'the script code references {pat} — per-name destination envs are retired (D34: one MIRROR_PUSH_TOKENS record set feeds the loop)')
need(re.search(r'HEAD:refs/heads/\$\{?[A-Za-z_][A-Za-z0-9_]*', stmt),
     f'the push refspec {stmt.strip()[:120]!r} does not interpolate the branch from config (D18 part 1: "account[ing] for the addition of the branch" — the BRANCH is the table field, never a hardcoded ref)')
need('refs/heads/main' not in re.sub(r'(?m)^\s*#.*$', '', sc),
     'a refs/heads/main push refspec entered the script (R2: the mirrors push the upstream branch from the table, never main)')
PY
then
  fail "p4: see the p4 detail above"
fi
ok "p4: zero force spellings and zero ssh:// in workflow+script; one actions/checkout@v7 with the integer fetch-depth: 0; ONE git push statement with the C06 composition over the ROW-read url and a config-interpolated HEAD:refs/heads/<branch> refspec — no :main form, no per-name env prefix in the script code (D34)"

# --- p5: credentials — the ONE vault input, env-map only, no literals, runbook ----
# D34 rewrote this leg from the four exactly-once placements to their death:
# the workflow maps ONLY secrets.MIRROR_PUSH_TOKENS and the four per-name
# names must appear NOWHERE in the file, prose included (a re-appearing
# placement sentence re-hardcodes the destination set into YAML — the exact
# shape the owner correction kills). Route truth moved the other way: the
# full destination URLs are checked-in roster data in the script now,
# following the argocd-fanout.json precedent.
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


# The headline pin: ONE vault reference, env-mapped, under the job only.
n = count('secrets.MIRROR_PUSH_TOKENS', raw)
need(n == 1, f'secrets.MIRROR_PUSH_TOKENS occurs {n} time(s) in the workflow, expected exactly once (D34: the dynamic-discovery contract — one vault input; the record blob is this vault\'s own grammar since R8 moved the ArgoCD fan-out to delivered key pairs; adding a destination must not touch YAML)')
need('secrets.MIRROR_PUSH_TOKENS' in yaml.dump(jobs.get('push-mirrors') or {}),
     'the single vault reference is not under the push-mirrors job')
# The four retired names are GONE file-wide — env block and header prose
# alike (Task 1: "the four names DISAPPEAR").
for key in ('PUSH_URL_DEV', 'PUSH_TOKEN_DEV', 'PUSH_URL_PROXY_BACKUP', 'PUSH_TOKEN_PROXY_BACKUP'):
    n = count(key, raw)
    need(n == 0, f'the retired per-name placement {key} occurs {n} time(s) in the workflow file-wide, prose included (D34 supersedes the D15(4)/D16 per-destination pairs — the roster row names the destination, the vault record credentials it; the YAML must carry neither)')
need(count('vars.MIRROR_PUSH_TOKENS', raw) == 0, 'vars.MIRROR_PUSH_TOKENS appears — the tokens are SECRET records; a vars twin would fake presence / shadow the key (single-instance discipline, ported from push-argocd a5)')

inner = jobs.get('push-mirrors') or {}
env_keys = set()
for src in [inner.get('env') or {}] + [s.get('env') or {} for s in (inner.get('steps') or []) if isinstance(s, dict)]:
    env_keys |= set(src)
need('MIRROR_PUSH_TOKENS' in env_keys, 'MIRROR_PUSH_TOKENS is not an env: key — the vault value must reach the script through an env map only (never interpolated into a run body, so it cannot land in the step script file the runner writes)')
for s in (inner.get('steps') or []):
    if not isinstance(s, dict) or 'run' not in s:
        continue
    for ln in str(s['run']).splitlines():
        if ln.lstrip().startswith('#'):
            continue
        # Credentials never ride a run body; the input RAW-capture idiom is
        # the sanctioned interpolation (the C05 F3 belt shape, p6 pins it).
        need('secrets.' not in ln, f'run body line interpolates a secret expression: {ln.strip()[:100]!r} — vault values come through env maps only')
        need(not re.search(r'vars\.(PUSH|MIRROR)', ln), f'run body interpolates a destination placement ({ln.strip()[:100]!r}) — destinations arrive via the roster and the vault record, not the run body')
for host in ('github.com/', 'git.scifi.farm', 'spencerslab.com', 'scifi.farm'):
    need(host not in raw, f'instance host literal {host!r} in the workflow (destinations are checked-in script data; AGENTS.md: no workflow names an instance URL)')
need('http://' not in raw and 'https://' not in raw, 'a URL scheme literal is in the workflow — the file carries no repo URL, the law that keeps it safe to host on both instances')
# Script-side inversion: the roster URLs ARE the checked-in route truth now
# (D35(2), the argocd-fanout.json precedent); the per-name machinery is dead.
for url in ('https://git.scifi.farm/CuratedForest/SpencersLab.git',
            'https://git.scifi.farm/CuratedForest/Proxy-Backup.git'):
    need(url in sc, f'the script roster does not carry {url} verbatim — route truth moved from instance vars into the checked-in table (D35(2): both https forms verified live)')
sc_code = '\n'.join(ln for ln in sc.splitlines() if not ln.lstrip().startswith('#'))
for pat in ('PUSH_URL_', 'PUSH_TOKEN_'):
    need(pat not in sc_code, f'the script code references {pat} — the per-name env seam must be gone (D34)')
# The flipped bans (C08.md): the derivation shapes that USED to be required
# are now zero-occurrence bans — the indirect lookup class dies with D34.
need(not re.search(r'PUSH_(URL|TOKEN)_\$\{', sc), 'the PUSH_(URL|TOKEN)_${..} derivation regex survives — the table-name-IS-the-placement model is retired, records are keyed by the row name instead')
# The indirect-lookup class is banned in its DERIVATION form (${!name} /
# ${!name:-...}); array-key expansion (${!RN[@]}) is ordinary bash, not the
# per-name lookup D34 kills.
need(not re.search(r'\$\{![A-Za-z_][A-Za-z0-9_]*(?::[-=?+]?[^}]*|)\}', sc),
     'an ${!name} indirect lookup survives in the script — D34: the vault is one record set read from MIRROR_PUSH_TOKENS, no dynamic-name lookup')
# The owner-mint runbook sentence re-aims to ONE secret + per-record mint.
header = '\n'.join(ln for ln in raw.splitlines() if ln.lstrip().startswith('#'))
need('MIRROR_PUSH_TOKENS' in header and re.search(r'(?i)runbook', header) and re.search(r'(?i)owner', header),
     'the header lost the owner-mint runbook sentence for the single MIRROR_PUSH_TOKENS secret (Task 1: mint ONE secret on the prod instance, the only writer, and add one name:PAT record per destination; the proxy-backup record is the pending mint)')
for tok in ('FORGEJO_TOKEN', 'GITHUB_TOKEN'):
    need(tok not in raw, f'the automatic per-run token {tok} is referenced (same-repo only; it can never credential an external mirror push)')
reserved = re.findall(r'(?:secrets|vars)\.((?:GITHUB|FORGEJO)[A-Za-z0-9_]*)', raw)
need(not reserved, f'reserved-prefix key reference(s): {", ".join(reserved)}')
PY
then
  fail "p5: see the p5 detail above"
fi
ok "p5: secrets.MIRROR_PUSH_TOKENS exactly once (env-map only, under the job); the four per-name placements GONE file-wide prose-included; no vars twin; zero URL/host literals in the workflow while the script carries both full roster URLs verbatim (checked-in route truth); the derivation shapes flipped to bans; owner-mint runbook sentence names the one secret; no reserved-prefix or automatic-token reference"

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

# --- p7: the roster full-row schema + the read-time validation ----------------------
# D34 turned the name|branch table into the full destination roster
# (name|branch|url): the rows carry the route truth the retired instance vars
# used to hold, so the schema is byte-pinned (URLs live-verified, D35(2)) and
# a malformed row must config-DIE at read time, before any push attempt.
if ! python3 - "$WF" "$SCRIPT" <<'PY'
import re, sys

sc = open(sys.argv[2]).read()
wf = open(sys.argv[1]).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: p7: {msg}', file=sys.stderr)
        sys.exit(1)


DEV_URL = 'https://git.scifi.farm/CuratedForest/SpencersLab.git'
BACKUP_URL = 'https://git.scifi.farm/CuratedForest/Proxy-Backup.git'
rows = re.findall(r'(?m)^[ \t]*([a-z][a-z0-9-]*)\|([a-zA-Z0-9._-]*)\|(\S+)\s*(?:#.*)?$', sc)
need(len(rows) == 2, f'{len(rows)} name|branch|url rows found, expected exactly 2 (C08 AC2: the roster is the destination set, no third destination rides unpinned)')
names = {r[0]: r[1:] for r in rows}
need(set(names) == {'dev', 'proxy-backup'}, f'roster names are {sorted(names)}, expected exactly dev + proxy-backup (D35(6): the mint inventory — the dev record re-keyed, proxy-backup the pending mint)')
for nm, (branch, url) in names.items():
    need(re.fullmatch(r'[a-z0-9-]+', nm), f'row name {nm!r} breaks the destination identifier grammar [a-z0-9-]+ (the record-matching key and the bounded-echo gate both ride it)')
    need(branch == 'upstream', f'{nm} row branch is {branch!r}, expected upstream (D14: prod-main content rides the upstream branch)')
    need(url.startswith('https://'), f'{nm} row url {url!r} is not https://-prefixed — the ${{url#https://}} strip composition is the consumer, and Task 2 makes the prefix a read-time die')
need(names.get('dev') and names['dev'][1] == DEV_URL, f'the dev row url is {names.get("dev", ["", ""])[1]!r}, expected the live-verified {DEV_URL!r} verbatim (D35(2))')
need(names.get('proxy-backup') and names['proxy-backup'][1] == BACKUP_URL, f'the proxy-backup row url is {names.get("proxy-backup", ["", ""])[1]!r}, expected the live-verified {BACKUP_URL!r} verbatim (D35(2))')
for path, text in (('workflow', wf), ('script', sc)):
    need('ssh://' not in text, f'{path} spells ssh:// — banned in both files (D35(2))')
PY
then
  fail "p7: see the p7 detail above"
fi
# Executed negatives: a row missing the branch, and an ssh:// url row — each
# must die exit 2 naming the row, before any push (the p7 static pins above
# have already reddened on the C07 shape, so this only runs once the rows are
# full: a broken copy of the real script, run with the row under test
# selected and no scratch remote in sight — dying is the only correct exit).
p7_mut() { # p7_mut <src> <dst> <old-row> <new-row> — single-occurrence row swap
  python3 - "$1" "$2" "$3" "$4" <<'PY'
import sys

src, dst, old, new = sys.argv[1:5]
raw = open(src).read()
if raw.count(old) != 1:
    sys.exit(f'mutation target {old!r} does not match exactly once in {src}')
open(dst, 'w').write(raw.replace(old, new))
PY
}

p7_neg() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-p7.XXXXXX) \
    || { printf 'FAIL: p7: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/run"
  local DEV_URL='https://git.scifi.farm/CuratedForest/SpencersLab.git'
  local BACKUP_URL='https://git.scifi.farm/CuratedForest/Proxy-Backup.git'
  for case in nobranch sshurl; do
    case "$case" in
      nobranch) p7_mut "$SCRIPT" "$sdir/mp-nobr.sh" "dev|upstream|$DEV_URL" "dev||$DEV_URL" ;;
      sshurl) p7_mut "$SCRIPT" "$sdir/mp-ssh.sh" "proxy-backup|upstream|$BACKUP_URL" "proxy-backup|upstream|ssh://git@mirror.invalid/Proxy-Backup.git" ;;
    esac || { printf 'FAIL: p7: harness could not stage the %s mutation (the pinned row did not match the script)\n' "$case" >&2; rm -rf "$sdir"; return 1; }
    local name
    [ "$case" = nobranch ] && name=dev || name=proxy-backup
    local sel="$name"
    rc=0
    # EMPTY vault: a script that skips read-time validation could still die
    # warn-skip (rc 0) — which is itself the AC2 violation this pin catches.
    # With no record in sight, neither mutant row can reach a real push.
    ( cd "$sdir/run" && SELECT="$sel" MIRROR_PUSH_TOKENS= bash "$sdir/mp-$([ "$case" = nobranch ] && echo nobr || echo ssh).sh" ) >"$sdir/$case.out" 2>&1 || rc=$?
    [ "$rc" = 2 ] || { printf 'FAIL: p7: the %s row was accepted (rc=%s) — a malformed roster row must config-DIE exit 2, not push or warn (C08 AC2)\n' "$case" "$rc" >&2; cat "$sdir/$case.out" >&2; rm -rf "$sdir"; return 1; }
    grep -q "$name" "$sdir/$case.out" \
      || { printf 'FAIL: p7: the %s die did not name the row — operators must see WHICH row broke (Task 2: "die exit 2 naming the row")\n' "$case" >&2; rm -rf "$sdir"; return 1; }
  done
  rm -rf "$sdir"
}
p7_neg || fail "p7: see the p7 detail above"
ok "p7: exactly the two full rows dev|upstream|<SpencersLab.git> + proxy-backup|upstream|<Proxy-Backup.git> byte-pinned (D35(2) verified URLs), name grammar + https:// prefix per row, ssh:// absent from both files; executed negatives: a branchless row and an ssh:// row each die exit 2 naming the row"

# --- p8: executed battery on scratch bare remotes --------------------------------
# mirror-push.sh consumes: SELECT + MIRROR_PUSH_TOKENS (name:token records —
# the D34 vault); it classifies each leg as dest=<name> result=ok|up-to-date|
# refused|not-configured. Method (D35(5)): the battery runs a SCRATCH COPY of
# the script whose two roster URLs are sed-swapped onto local bare-repo paths
# — the checked-in table stays the single data truth (p7 pins the real URLs;
# a per-name URL env seam re-mints what D34 killed). Fake records ride
# MIRROR_PUSH_TOKENS. The git PATH shim maps the composed https://…@<path>
# URL onto the local bare repo so the script runs its real composition
# offline; it also logs the RAW push target so the first-wins duplicate leg
# can observe WHICH record token was consumed.
run_mirror() { # run_mirror <sdir> <label> <VAR=val>... -> $sdir/<label>.out/.rc
  local sdir="$1" label="$2"; shift 2
  local GITREAL
  GITREAL=$(command -v git)  # the shim must exec the REAL binary — a bare
  {                          # `git` under the shimmed PATH would re-enter it
    printf '#!/usr/bin/env bash\n'
    printf 'if [ "$1" = push ]; then\n  printf "%%s\\n" "$2" >> "$RAWARGVLOG"\n  url="$2"; shift 2\n  case "$url" in https://*) url="${url#https://}"; url="${url#*@}";; esac\n  printf "%%s " "$url" "$@" >> "$ARGVLOG"\n  printf "\\n" >> "$ARGVLOG"\n  exec "%s" push "$url" "$@"\nfi\n' "$GITREAL"
    printf 'exec "%s" "$@"\n' "$GITREAL"
  } > "$sdir/bin/git"
  chmod +x "$sdir/bin/git"
  local rc=0
  ( cd "${RUN_CWD:-$sdir/work}" && env PATH="$sdir/bin:$PATH" ARGVLOG="$sdir/$label.argv" \
      RAWARGVLOG="$sdir/$label.rawargv" \
      MIRROR_PUSH_TOKENS="dev:tokdev proxy-backup:tokbackup" \
      "$@" bash "$sdir/mirror-push.sh" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
  printf '%s' "$rc" > "$sdir/$label.rc"
  cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
}

new_scratch() { # one fresh world per case group: remotes + 2-commit work repo
  # + the retargeted script copy. A copy whose rows do not carry the pinned
  # URLs cannot exist — that IS the retarget seam's absence (D34 Task 2).
  local sdir="$1"
  rm -rf "$sdir"; mkdir -p "$sdir/bin"
  git init -q --bare "$sdir/dev.git" >/dev/null 2>&1
  git init -q --bare "$sdir/backup.git" >/dev/null 2>&1
  git init -q "$sdir/work" >/dev/null 2>&1
  git -C "$sdir/work" config user.email test@example.invalid
  git -C "$sdir/work" config user.name test
  echo a > "$sdir/work/a.txt" && git -C "$sdir/work" add -A && git -C "$sdir/work" commit -qm a
  echo b > "$sdir/work/b.txt" && git -C "$sdir/work" add -A && git -C "$sdir/work" commit -qm b
  python3 - "$SCRIPT" "$sdir/mirror-push.sh" "$sdir" <<'PY'
import sys

src, dst, sdir = sys.argv[1:4]
raw = open(src).read()
for old, new in (
    ('https://git.scifi.farm/CuratedForest/SpencersLab.git', f'https://{sdir}/dev.git'),
    ('https://git.scifi.farm/CuratedForest/Proxy-Backup.git', f'https://{sdir}/backup.git'),
):
    if raw.count(old) != 1:
        sys.exit(f'p8 harness: {old} does not appear exactly once in the script — the roster rows are not checked-in url data yet (D34 Task 2), so no retarget seam exists')
    raw = raw.replace(old, new)
open(dst, 'w').write(raw)
PY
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
  new_scratch "$sdir" \
    || { printf 'FAIL: p8: scratch retarget failed — the harness line above names why\n' >&2; return 1; }
  run_mirror "$sdir" x1 SELECT=dev
  [ "$(cat "$sdir/x1.rc")" = 0 ] || { printf 'FAIL: p8: the create leg exited %s — pushing a fresh mirror branch is green — see %s\n' "$(cat "$sdir/x1.rc")" "$sdir/x1.log" >&2; return 1; }
  grep -q 'dest=dev result=ok' "$sdir/x1.log" \
    || { printf 'FAIL: p8: the create leg did not classify dest=dev result=ok — the record for dev must reach the loop through MIRROR_PUSH_TOKENS (D34) — see %s\n' "$sdir/x1.log" >&2; return 1; }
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

  # x5 row-without-record: warn-green (D34 keeps the D23 posture PER RECORD —
  # the proxy-backup mint is pending, so its record is simply absent).
  new_scratch "$sdir" \
    || { printf 'FAIL: p8: scratch retarget failed (x5)\n' >&2; return 1; }
  run_mirror "$sdir" x5 SELECT= "MIRROR_PUSH_TOKENS=dev:tokdev"
  rc=$(cat "$sdir/x5.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: a missing record exited %s — not-yet-minted credentials are the DESIGNED state (D16/D35(6)), warn-skip green, never red (D23)\n' "$rc" >&2; return 1; }
  grep -q 'dest=proxy-backup result=not-configured' "$sdir/x5.log" \
    || { printf 'FAIL: p8: the row without a record did not classify dest=proxy-backup result=not-configured — see %s\n' "$sdir/x5.log" >&2; return 1; }
  grep -qE 'dest=dev result=(ok|up-to-date)' "$sdir/x5.log" \
    || { printf 'FAIL: p8: the recorded leg did not run alongside the warn-skip\n' >&2; return 1; }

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
  new_scratch "$sdir" \
    || { printf 'FAIL: p8: scratch retarget failed (x7)\n' >&2; return 1; }
  run_mirror "$sdir" x7 SELECT=ghost
  rc=$(cat "$sdir/x7.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the all-unknown list exited %s — a typo selects nothing, it does not red the fan (D29c doctrine: announced no-op, the next push self-heals)\n' "$rc" >&2; return 1; }
  grep -q 'ghost' "$sdir/x7.log" \
    || { printf 'FAIL: p8: the unknown item was dropped SILENTLY — drop-announce is the never-silent law (D21)\n' >&2; return 1; }
  [ -z "$(dest_lines "$sdir/x7.log")" ] \
    || { printf 'FAIL: p8: the unknown-only list still ran a destination leg — see %s\n' "$sdir/x7.log" >&2; return 1; }

  # x8 unset vault: warn-ALL IN-SCRIPT (D35(3) — argocd's early exit-0 skip is
  # deliberately NOT copied): every selected row lands not-configured, ONE
  # ::warning:: names the key, the fan stays green.
  run_mirror "$sdir" x8 SELECT= "MIRROR_PUSH_TOKENS="
  rc=$(cat "$sdir/x8.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the unset-vault run exited %s — missing credentials are warn-skip GREEN, never red (D35(3))\n' "$rc" >&2; return 1; }
  for want in dev proxy-backup; do
    grep -q "dest=$want result=not-configured" "$sdir/x8.log" \
      || { printf 'FAIL: p8: the unset-vault run did not warn row %s — warn-ALL keeps the destination-set visibility argocd early-return forgoes (D35(3)) — see %s\n' "$want" "$sdir/x8.log" >&2; return 1; }
  done
  warns=$(grep -c '::warning::' "$sdir/x8.log" || true)
  [ "$warns" = 1 ] \
    || { printf 'FAIL: p8: the unset-vault run emitted %s ::warning:: line(s), expected exactly ONE (D35(3): the UI-visibility import)\n' "$warns" >&2; return 1; }
  grep '::warning::' "$sdir/x8.log" | grep -q 'MIRROR_PUSH_TOKENS' \
    || { printf 'FAIL: p8: the annotation does not name the key MIRROR_PUSH_TOKENS\n' >&2; return 1; }
  if [ -s "$sdir/x8.rawargv" ]; then
    printf 'FAIL: p8: the unset-vault run pushed anyway — not-configured must SKIP the attempt\n' >&2; return 1
  fi

  # x9 orphan record: announce-SOFT (D35(4)) — a record no row names must NOT
  # red the fan (the argocd set-equality RED is the deliberate parity split;
  # the mirror mint is incremental).
  run_mirror "$sdir" x9 SELECT= "MIRROR_PUSH_TOKENS=dev:tokdev ghost:tokghost"
  rc=$(cat "$sdir/x9.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: an orphan record reddened the fan — the soft posture is the ruled D35(4) call, equality-red must NOT be copied from argocd\n' >&2; return 1; }
  grep -q 'ghost' "$sdir/x9.log" \
    || { printf 'FAIL: p8: the orphan record was skipped silently — announce (the row-side warn already covers the reverse direction)\n' >&2; return 1; }
  grep -qE 'dest=dev result=(ok|up-to-date)' "$sdir/x9.log" \
    || { printf 'FAIL: p8: the ghost record broke the dev leg (legs must be unaffected) — see %s\n' "$sdir/x9.log" >&2; return 1; }

  # x10 record hygiene: malformed and duplicate records announce SOFT, the
  # FIRST duplicate wins (observed on the raw push target), and no record
  # VALUE reaches the output in any case (the never-echo law + the bounded-
  # echo reversed-paste guard).
  run_mirror "$sdir" x10a SELECT=all "MIRROR_PUSH_TOKENS=dev:tokdev proxy-backup:tokbackup brokennocolon"
  rc=$(cat "$sdir/x10a.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: a no-colon record reddened the fan — malformed records are announce-SOFT (D35(4)) — see %s\n' "$sdir/x10a.log" >&2; return 1; }
  for want in dev proxy-backup; do
    grep -qE "dest=$want result=(ok|up-to-date)" "$sdir/x10a.log" \
      || { printf 'FAIL: p8: the malformed record broke the %s leg (announce must not affect the legs) — see %s\n' "$want" "$sdir/x10a.log" >&2; return 1; }
  done
  [ -s "$sdir/x10a.err" ] \
    || { printf 'FAIL: p8: the malformed record was skipped SILENTLY — announce-soft still ANNOUNCES (the never-silent law)\n' >&2; return 1; }
  grep -qiE 'record|vault' "$sdir/x10a.err" \
    || { printf 'FAIL: p8: the announce does not name the vault-record class — operators must see WHAT was skipped — see %s\n' "$sdir/x10a.err" >&2; return 1; }

  run_mirror "$sdir" x10b SELECT=dev "MIRROR_PUSH_TOKENS=dev:tokdev dev:SEKRITDUP"
  rc=$(cat "$sdir/x10b.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: a duplicate record reddened the fan or blocked the push (rc=%s) — first-wins + announce, soft (D35(4))\n' "$rc" >&2; return 1; }
  grep -q 'x-access-token:tokdev@' "$sdir/x10b.rawargv" \
    || { printf 'FAIL: p8: the duplicate dev record did not resolve FIRST-WINS on the raw push target — see %s\n' "$sdir/x10b.rawargv" >&2; return 1; }
  if grep -q 'SEKRITDUP' "$sdir/x10b.rawargv"; then
    printf 'FAIL: p8: the LAST duplicate record won the push (first must)\n' >&2; return 1
  fi
  if ! grep -qiE 'record|duplicate|vault' "$sdir/x10b.err"; then
    printf 'FAIL: p8: the duplicate record went unannounced\n' >&2; return 1
  fi

  run_mirror "$sdir" x10c SELECT= "MIRROR_PUSH_TOKENS=SEKRIT.JWT.VAL:dev"
  rc=$(cat "$sdir/x10c.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the reversed-paste-shaped record exited %s — still soft (D35(4))\n' "$rc" >&2; return 1; }
  if grep -q 'SEKRIT' "$sdir/x10c.log"; then
    printf 'FAIL: p8: a non-grammar record name was ECHOED — the bounded-echo gate announces name-rejected WITHOUT the token-prefix text (the reversed-paste leak class)\n' >&2; return 1
  fi

  for v in tokdev tokbackup tokghost SEKRITDUP SEKRIT; do
    if grep -q "$v" "$sdir"/*.log; then
      printf 'FAIL: p8: the record value %s reached script output — values NEVER echo (D34 hygiene, the [26] masking doctrine)\n' "$v" >&2; return 1
    fi
  done

  # x11 the folded D33 minor: '.*' is a metachar ITEM, not a pattern — the
  # fixed-string row gate must drop-announce it with ZERO attempts (the old
  # grep -E shape selected every row silently). Run from an EMPTY cwd: the
  # script's item loop word-splits (and pathname-expands) SELECT, and a
  # work-dir would glob '.*' onto '.git' — the clean dir keeps the literal
  # metachar intact so the teeth actually bite.
  mkdir -p "$sdir/clean"
  RUN_CWD="$sdir/clean" run_mirror "$sdir" x11 "SELECT=.*"
  if [ -n "$(dest_lines "$sdir/x11.log")" ]; then
    printf 'FAIL: p8: SELECT=.* ATTEMPTED rows — the regex metachar widened through a grep -E matcher (the D33 minor must stay dead: fixed-string compare)\n' >&2; return 1
  fi
  rc=$(cat "$sdir/x11.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the metachar select item exited %s — an unknown item is announced, not fatal (D29c)\n' "$rc" >&2; return 1; }
  grep -qiE 'dropp|unknown' "$sdir/x11.log" \
    || { printf 'FAIL: p8: the .* item was dropped SILENTLY — drop-announce is the never-silent law (D21)\n' >&2; return 1; }
  rm -rf "$sdir"
  ok "p8: executed on scratch bare remotes through the retargeted script COPY + fake records — create ok / up-to-date calm / divergence refused RED with the target unmoved / aggregate one-refused still ATTEMPTS the other, exit 1 (D23) / row-without-record warn-green / trimmed list selects one / unknown dropped announced / unset vault warn-ALL with exactly ONE ::warning:: naming the key (D35(3)) / orphan record announce-SOFT legs unaffected (D35(4)) / malformed announced + duplicate first-wins on the raw target + NO value echoed anywhere incl the reversed-paste name-reject (bounded echo) / SELECT='.*' drop-announced with zero attempts (fixed-string gate, D33 folded)"
}
leg_p8 || fail "p8: see the p8 detail above"

# --- p9: grammar parity — blank == all == both ------------------------------------
leg_p9() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-p9.XXXXXX) \
    || { printf 'FAIL: p9: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: p9: scratch retarget failed (the p8 harness line names why)\n' >&2; return 1; }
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
  # The parity must be over RECORDED runs: if every row warn-skipped
  # not-configured, the set would trivially agree and the leg would be
  # vacuous (D34: the records ride MIRROR_PUSH_TOKENS and must be consumed).
  if grep -q 'result=not-configured' "$sdir/blank.log" || grep -q 'result=not-configured' "$sdir/allt.log"; then
    printf 'FAIL: p9: a default-record run landed not-configured — the vault records never reached the rows, so the blank==all parity is vacuous\n' >&2; return 1
  fi
  rm -rf "$sdir"
  ok "p9: blank == all == both destinations attempted ON RECORDS (no not-configured in a default-vault run), identical audit sets, green (D21 grammar parity + D34 record consumption)"
}
leg_p9 || fail "p9: see the p9 detail above"

printf 'PASS: forgejo-push-mirrors checks (%d ok)\n' "$checks"
