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
# Pins, by leg (AC trace: p1[AC2 shape] p2[AC2 triggers+no-table wording]
# p3[AC1/AC2 guard] p4[AC5 push law] p5[AC7 credentials] p6[AC2 invocation+
# select read] p7[AC1/AC9 schema+notes+die classes] p8[AC2-AC5 executed
# battery] p9[AC6 grammar parity] n12[AC3 targets-unset] n13/n14[AC2 malformed
# DIES] n15[AC2 CR/trim] n16[AC4 dup first-wins] n17[AC4 name-join matrix]):
# prod-only guard class survives D18 verbatim (D14: only prod pushes out);
# never-force anywhere (D15 posture); attempt-all-then-aggregate-red with the
# not-configured warn-green (D23); C10/D39 moved the destination roster
# ENTIRELY to instance config — MIRROR_PUSH_TARGETS (name|branch|url records)
# joined by name to the unchanged MIRROR_PUSH_TOKENS vault (name:token), so
# adding a destination is TWO config edits and ZERO code, and no URL exists
# outside the owner runbook (.agents/notes/2026-11-30-mirror-push-config.md,
# D40(7): the sole URL home); select grammar per D21 with BLANK == every
# configured destination (its today).
# D31 (expansion adopted): the workflow is a CALLEE — its jobs display under
# server expansion, so every job carries a unique name: (the display rows)
# and the file's own jobs keep their lab labels; the runs-on ban fences the
# main-sync wrappers and lives in forgejo-main-sync.sh's t14.
#
# RED-FIRST by design (test wave before the C10 dev wave): p2/p5/p7 and the
# battery method redden against the shipped C08 shape — the script still
# carries the TABLE with both checked-in URLs, the env maps only the vault
# key, the input descriptions still say "the table's behavior", and the notes
# runbook does not exist. p8 executes the REAL script bytes against scratch
# bare remotes with MIRROR_PUSH_TARGETS injected DIRECTLY (D39 retires the
# D35(5) scratch-copy-sed method — the env seam IS the design now), behind a
# PATH git shim that maps the composed https://mirror.invalid/… credential
# URL onto the local path — the composition stays byte-under-test while the
# transport stays offline.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-push-mirrors.sh
# Env: PUSH_MIRRORS_WF=<path>, MIRROR_PUSH_SCRIPT=<path> and
#      MIRROR_PUSH_NOTE=<path> retarget the three artifacts (designed-shape
#      proxy green-checks, mutation tests).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${PUSH_MIRRORS_WF:-.forgejo/workflows/push-mirrors.yaml}"
SCRIPT="${MIRROR_PUSH_SCRIPT:-scripts/mirror-push.sh}"
NOTE="${MIRROR_PUSH_NOTE:-.agents/notes/2026-11-30-mirror-push-config.md}"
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
    need('table' not in desc,
         f'{arm}.inputs.select description still says "table" ({desc!r}) — C10 retires the built-in table; the blank arm now means every CONFIGURED destination (Task 2: the wording loses "the table\'s behavior")')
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
ok "p2: on: is exactly {workflow_call, workflow_dispatch} both carrying the select string input (grammar in the description, no stale 'table' wording — C10), display name 'Push repository mirrors', every job has a unique name: (D31 expansion labels)"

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
# C08/C10 (D35(2)/D39): the ssh remotes stay the LOCAL git identity — every
# TARGETS record url must be https:// or the parse config-DIES, and neither
# workflow nor script may spell ssh://.
for path, raw in (('workflow', wf), ('script', sc)):
    need('ssh://' not in raw, f'{path} carries an ssh:// URL (D35(2): the runner no-ssh law — the roster moved to instance config with the same https-only grammar, ssh:// records die; the ssh remotes stay local)')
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
# The strip composes over the TARGETS-record url, not a per-name env: the
# source variable of the ${VAR#https://} fragment must be a read-target of
# the pipe-split record walk (AC5: the composition runs over record url +
# record token — D39 moved the roster into env, the consumer shape stays).
code = '\n'.join(ln for ln in sc.splitlines() if not ln.lstrip().startswith('#'))
m = re.search(r'\$\{(\w+)#https://\}', code)
need(m, 'no ${VAR#https://} scheme strip in the script code — the C06 rest= strip is the composition law (D34/D39 keep the consumer, Task 1: ${url#https://})')
src = m.group(1)
need(re.search(r'(?:^|[;&|(\s])read\b[^\n]*\b' + re.escape(src) + r'\b', code),
     f'the strip source {src!r} is not a record-read variable — the composition must consume the parsed MIRROR_PUSH_TARGETS url (AC5); a per-name env feeding it would re-mint the D34-retired lookup class')
for pat in ('PUSH_URL_', 'PUSH_TOKEN_'):
    need(pat not in code, f'the script code references {pat} — per-name destination envs are retired (D34: one MIRROR_PUSH_TOKENS record set feeds the loop)')
need(re.search(r'HEAD:refs/heads/\$\{?[A-Za-z_][A-Za-z0-9_]*', stmt),
     f'the push refspec {stmt.strip()[:120]!r} does not interpolate the branch from config (D18 part 1 survives D39: the BRANCH is a TARGETS-record field, never a hardcoded ref)')
need('refs/heads/main' not in re.sub(r'(?m)^\s*#.*$', '', sc),
     'a refs/heads/main push refspec entered the script (R2: the mirrors push the upstream branch from the TARGETS record, never main)')
PY
then
  fail "p4: see the p4 detail above"
fi
ok "p4: zero force spellings and zero ssh:// in workflow+script; one actions/checkout@v7 with the integer fetch-depth: 0; ONE git push statement with the C06 composition over the RECORD-read url and a config-interpolated HEAD:refs/heads/<branch> refspec — no :main form, no per-name env prefix in the script code (D34/D39)"

# --- p5: credentials — the TWO config surfaces, env-map only, zero URLs, runbook ----
# C10/D39 rewrote this leg again: the workflow now maps BOTH instance-config
# surfaces — vars.MIRROR_PUSH_TARGETS (destination records) and
# secrets.MIRROR_PUSH_TOKENS (name:token vault) — each exactly once, env-map
# only, twin-banned per key. The D40(7) inversion: the checked-in route truth
# is DEAD too — zero host/URL literals in the script as well as the workflow,
# the two live URLs living ONLY in the notes runbook. The header must name
# both surfaces, the owner-mint runbook, and the notes path.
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


# The two-surface matrix: each qualified wiring exactly once, wrong-context
# twins zero, the retired per-name placements still gone file-wide.
for key in ('secrets.MIRROR_PUSH_TOKENS', 'vars.MIRROR_PUSH_TARGETS'):
    n = count(key, raw)
    need(n == 1, f'{key} occurs {n} time(s) in the workflow, expected exactly once (D39: destinations and credentials are BOTH instance config, mapped into env — adding a mirror must not touch YAML)')
    need(key in yaml.dump(jobs.get('push-mirrors') or {}), f'{key} is not referenced under the push-mirrors job')
for key in ('vars.MIRROR_PUSH_TOKENS', 'secrets.MIRROR_PUSH_TARGETS'):
    need(count(key, raw) == 0, f'{key} appears — the twin is banned PER KEY: tokens are SECRET records, targets are plain VARS (a swapped context fakes presence / shadows the key — the single-instance discipline, ported from push-argocd a5)')
for key in ('PUSH_URL_DEV', 'PUSH_TOKEN_DEV', 'PUSH_URL_PROXY_BACKUP', 'PUSH_TOKEN_PROXY_BACKUP'):
    n = count(key, raw)
    need(n == 0, f'the retired per-name placement {key} occurs {n} time(s) in the workflow file-wide, prose included (D34 supersedes the D15(4)/D16 per-destination pairs — D39 keeps them dead)')

inner = jobs.get('push-mirrors') or {}
env_keys = set()
for src in [inner.get('env') or {}] + [s.get('env') or {} for s in (inner.get('steps') or []) if isinstance(s, dict)]:
    env_keys |= set(src)
need(env_keys == {'MIRROR_PUSH_TOKENS', 'MIRROR_PUSH_TARGETS'},
     f'step/job env keys are {sorted(env_keys)}, expected exactly the two config surfaces (AC7: each once, env-map only — SELECT rides the inline capture the p6 pin owns)')
for s in (inner.get('steps') or []):
    if not isinstance(s, dict) or 'run' not in s:
        continue
    for ln in str(s['run']).splitlines():
        if ln.lstrip().startswith('#'):
            continue
        # Credentials never ride a run body; the input RAW-capture idiom is
        # the sanctioned interpolation (the C05 F3 belt shape, p6 pins it).
        need('secrets.' not in ln, f'run body line interpolates a secret expression: {ln.strip()[:100]!r} — vault values come through env maps only')
        need(not re.search(r'vars\.(PUSH|MIRROR)', ln), f'run body interpolates a destination placement ({ln.strip()[:100]!r}) — config reaches the script through env maps, not the run body')
for host in ('github.com/', 'git.scifi.farm', 'spencerslab.com', 'scifi.farm'):
    need(host not in raw, f'instance host literal {host!r} in the workflow (AGENTS.md: no workflow names an instance URL; D39: neither does the script)')
need('http://' not in raw and 'https://' not in raw, 'a URL scheme literal is in the workflow — the file carries no repo URL, the law that keeps it safe to host on both instances')
# D40(7): the script-side INVERSION — where D34 checked route truth IN, D39
# takes it OUT; zero host literals and zero host-shaped https:// fragments
# anywhere in the script (the x-access-token composition is not a host).
for host in ('github.com', 'git.scifi.farm', 'spencerslab.com', 'scifi.farm', 'mirror.invalid'):
    need(host not in sc, f'host literal {host!r} in scripts/mirror-push.sh — destinations are instance config now (D39: the script holds ZERO checked-in repo mappings; the notes runbook is the sole URL home)')
need(not re.search(r'https://[A-Za-z0-9.-]+\.[A-Za-z]{2,}', sc),
     'a host-shaped https:// URL literal is in the script (the composition https://x-access-token:${tok}@${rest} is the only scheme use that may stand — no dot-host follows it)')
need('TABLE=' not in sc, 'the script still assigns a TABLE — D39 retires the built-in roster entirely (destinations come from MIRROR_PUSH_TARGETS)')
sc_code = '\n'.join(ln for ln in sc.splitlines() if not ln.lstrip().startswith('#'))
for pat in ('PUSH_URL_', 'PUSH_TOKEN_'):
    need(pat not in sc_code, f'the script code references {pat} — the per-name env seam must be gone (D34)')
need(not re.search(r'PUSH_(URL|TOKEN)_\$\{', sc), 'the PUSH_(URL|TOKEN)_${..} derivation regex survives — the table-name-IS-the-placement model is retired, records are keyed by the TARGETS name instead')
# The indirect-lookup class is banned in its DERIVATION form (${!name} /
# ${!name:-...}); array-key expansion (${!RN[@]}) is ordinary bash, not the
# per-name lookup D34 kills.
need(not re.search(r'\$\{![A-Za-z_][A-Za-z0-9_]*(?::[-=?+]?[^}]*|)\}', sc),
     'an ${!name} indirect lookup survives in the script — D34: the vault is one record set read from MIRROR_PUSH_TOKENS, no dynamic-name lookup')
# The owner-mint runbook sentence names BOTH surfaces + the notes path.
header = '\n'.join(ln for ln in raw.splitlines() if ln.lstrip().startswith('#'))
need('MIRROR_PUSH_TOKENS' in header and 'MIRROR_PUSH_TARGETS' in header
     and re.search(r'(?i)runbook', header) and re.search(r'(?i)owner', header)
     and '2026-11-30-mirror-push-config' in header,
     'the header does not carry the two-surface owner-mint runbook sentence with the notes pointer (Task 2: config lives on BOTH surfaces and the runbook at .agents/notes/2026-11-30-mirror-push-config.md is the owner-facing truth — D40(12))')
for stale in ('one roster row', "the script's roster", 'checked-in', 'name|branch|url rows'):
    need(stale not in header, f'the header still narrates the dead carrier ({stale!r}) — D39: adding a mirror is one TARGETS record + one TOKENS record, both instance config, zero code (Task 2 re-truth)')
for tok in ('FORGEJO_TOKEN', 'GITHUB_TOKEN'):
    need(tok not in raw, f'the automatic per-run token {tok} is referenced (same-repo only; it can never credential an external mirror push)')
reserved = re.findall(r'(?:secrets|vars)\.((?:GITHUB|FORGEJO)[A-Za-z0-9_]*)', raw)
need(not reserved, f'reserved-prefix key reference(s): {", ".join(reserved)}')
PY
then
  fail "p5: see the p5 detail above"
fi
ok "p5: secrets.MIRROR_PUSH_TOKENS AND vars.MIRROR_PUSH_TARGETS each exactly once (env-map only, under the job, env keys exactly the pair); twin ban per key; the four per-name placements still GONE file-wide; zero URL/host literals in the workflow AND the script (D39: no checked-in mappings — the notes runbook is the sole URL home); TABLE= dead, derivation shapes banned; header names both surfaces + the owner-mint runbook + the notes path; no reserved-prefix or automatic-token reference"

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

# --- p7: the config schema + the notes runbook + the executed die classes -------------
# D39 moved the roster from the script's TABLE into MIRROR_PUSH_TARGETS, so
# the pins invert: the script must REFERENCE the env surface and carry no
# built-in table; the URLs' one home is the notes runbook (D40(7)), pinned
# there byte-exact and once each; the malformed-record classes move from
# scratch-copy mutations (the D35(5) method dies with its premise) to
# DIRECT TARGETS injection — each die case names the 1-based record index,
# never echoes url text or a non-grammar name, and attempts nothing.
if ! python3 - "$WF" "$SCRIPT" "$NOTE" <<'PY'
import re, sys

sc = open(sys.argv[2]).read()
NOTE_PATH = '.agents/notes/2026-11-30-mirror-push-config.md'


def need(cond, msg):
    if not cond:
        print(f'FAIL: p7: {msg}', file=sys.stderr)
        sys.exit(1)


need('MIRROR_PUSH_TARGETS' in sc, 'the script never references MIRROR_PUSH_TARGETS — D39: destinations come ONLY from the env roster (the TABLE is dead)')
need(not re.search(r'^\s*TABLE=', sc, re.M), 'the script still defines a built-in TABLE — zero checked-in repo mappings is the D39 law')
need(re.search(r'die[^\n]*record|record[^\n]*\bdie\b', sc, re.I), 'no die-on-record path in the script — a malformed TARGETS record must config-DIE naming the record (D39(c), D40(5))')
try:
    note = open(sys.argv[3]).read()
except OSError:
    need(False, f'{NOTE_PATH} absent — C10 Task 4 authors the owner runbook (D39 DELIVERABLE: "what vars need to be set and what format is expected"); red-first until it lands')
    raise SystemExit
DEV_URL = 'https://git.scifi.farm/CuratedForest/SpencersLab.git'
BACKUP_URL = 'https://git.scifi.farm/CuratedForest/Proxy-Backup.git'
for url in (DEV_URL, BACKUP_URL):
    c = note.count(url)
    need(c == 1, f'the notes file carries {url} {c} time(s), expected exactly ONCE (D40(7): the runbook worked example is the SOLE home of the live URLs; the D35(2)-verified https forms ride into it byte-exact)')
for key in ('MIRROR_PUSH_TARGETS', 'MIRROR_PUSH_TOKENS'):
    need(key in note, f'the notes file never names {key} — the config table must cover BOTH surfaces (Task 4 section 2)')
need(re.search(r'(?i)join', note), 'the notes lack the join-key law sentence (Task 4 section 4: target name and token record name must match exactly; a NEW destination updates BOTH surfaces)')
need('no spaces' in note.lower(), 'the notes lack the exact-format sentence ("no spaces around the pipes") — the copy-pasteable grammar D40(3)/Task 4 section 2 promises')
for state in ('not-configured', 'refused', 'exit 2', 'unset'):
    need(state in note, f'the posture table is missing the {state!r} state (Task 4 section 5: the ruled postures in writing)')
need(re.search(r'(?i)up-to-date|calm', note), 'the posture table lacks the all-ok/up-to-date green row (Task 4 section 5)')
need(re.search(r'(?i)zero code|zero YAML', note), 'the add/remove section lacks the config-only promise (Task 4 section 6: one TARGETS record + one TOKENS record, zero code)')
need(re.search(r'(?i)create.{0,40}before|before.{0,60}(var|land)', note, re.S), 'the mint inventory lacks the create-the-var-first sequencing (Task 4 section 7, D40(12): the re-land window warn-greens and the mirrors lag until the var exists)')
need(not re.search(r'(?i)\b(repo|org)[ -](level|scoped)\b', note), 'the notes make a repo/org scope claim — D36/D40(11): the scope ruling is pending, the wording stays instance-side-agnostic (the no-repo-twin caution is a shadowing warning, not a scope statement)')
PY
then
  fail "p7: see the p7 detail above"
fi
# Executed die-class negatives — DIRECT injection, real script bytes, an
# empty vault so a script that skipped validation could only warn-skip (rc 0
# = itself the AC2 violation), an empty cwd so no repo-side push is possible.
p7_neg() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-p7.XXXXXX) \
    || { printf 'FAIL: p7: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/run"
  neg_run() { # neg_run <label> <TARGETS value> <canary regex or empty>
    rc=0
    ( cd "$sdir/run" && MIRROR_PUSH_TARGETS="$2" MIRROR_PUSH_TOKENS= bash "$SCRIPT" ) >"$sdir/$1.out" 2>&1 || rc=$?
    [ "$rc" = 2 ] || { printf 'FAIL: p7: the %s record was accepted (rc=%s) — a malformed TARGETS record must config-DIE exit 2, never warn-skip or push (D39(c))\n' "$1" "$rc" >&2; cat "$sdir/$1.out" >&2; return 1; }
    grep -qE 'record[^0-9\n]{0,3}1([^0-9]|$)|#1([^0-9]|$)' "$sdir/$1.out" \
      || { printf 'FAIL: p7: the %s die does not name the 1-based record INDEX (D40(5): "record <n>" + failure class — the operator must locate the bad line in one look)\n' "$1" >&2; return 1; }
    if [ -n "$3" ] && grep -qE "$3" "$sdir/$1.out"; then
      printf 'FAIL: p7: the %s die echoed forbidden text (%s) — url text NEVER, non-grammar names only as a name-rejected line (D40(5) bounded echo)\n' "$1" "$3" >&2; return 1
    fi
    if grep -q 'dest=' "$sdir/$1.out"; then
      printf 'FAIL: p7: the %s case still ran a destination leg — the die must precede every attempt (AC2)\n' "$1" >&2; return 1
    fi
  }
  neg_run twofield 'ghost|upstream' '' || { rm -rf "$sdir"; return 1; }
  neg_run emptybranch 'ghost||https://CANARYB.invalid/x.git' 'CANARYB' || { rm -rf "$sdir"; return 1; }
  neg_run fourfield 'ghost|upstream|https://CANARY4.invalid/x.git|more' 'CANARY4' || { rm -rf "$sdir"; return 1; }
  neg_run badname 'Bad_Name|upstream|https://CANARYN.invalid/x.git' 'CANARYN|Bad_Name' || { rm -rf "$sdir"; return 1; }
  neg_run httpurl 'ghost|upstream|http://CANARYH.invalid/x.git' 'CANARYH' || { rm -rf "$sdir"; return 1; }
  neg_run sshurl 'ghost|upstream|ssh://git@CANARYS.invalid/x.git' 'CANARYS' || { rm -rf "$sdir"; return 1; }
  rm -rf "$sdir"
}
p7_neg || fail "p7: see the p7 detail above"
ok "p7: the script references MIRROR_PUSH_TARGETS, defines no TABLE=, carries a die-on-record path; the notes runbook exists at the pinned path with each live URL EXACTLY once, both surface names, the join-key law, the no-spaces format, the ruled postures, the config-only add procedure and the create-var-first sequence, and NO repo/org scope claim; executed negatives: 2-field, empty-branch, 4-field, bad-name, http:// and ssh:// records each die exit 2 naming record 1, bounded-echo clean, zero attempts (D39/D40)"


# --- p8: executed battery on scratch bare remotes --------------------------------
# mirror-push.sh consumes: SELECT + MIRROR_PUSH_TARGETS (name|branch|url
# records — the D39 config roster) + MIRROR_PUSH_TOKENS (name:token records —
# the D34 vault); it classifies each leg as dest=<name> result=ok|up-to-date|
# refused|not-configured. Method (D39 supersedes D35(5)): the battery injects
# MIRROR_PUSH_TARGETS DIRECTLY against local bare repos — REAL script bytes,
# no scratch copy, no sed (the env seam IS the design now). Scratch records
# use the non-routable https://mirror.invalid/<name>.git form; the git PATH
# shim strips scheme + credential (the composition under test) and maps the
# residual mirror.invalid/<name>.git onto $sdir/<name>.git, so the transport
# stays offline while the composition stays byte-under-test. The shim also
# logs the RAW push target so the first-wins legs observe WHICH url+token
# was consumed.
run_mirror() { # run_mirror <sdir> <label> <VAR=val>... -> $sdir/<label>.out/.rc
  local sdir="$1" label="$2"; shift 2
  local GITREAL
  GITREAL=$(command -v git)  # the shim must exec the REAL binary — a bare
  {                          # `git` under the shimmed PATH would re-enter it
    printf '#!/usr/bin/env bash\n'
    printf 'if [ "$1" = push ]; then\n  printf "%%s\\n" "$2" >> "$RAWARGVLOG"\n  url="$2"; shift 2\n  case "$url" in https://*) url="${url#https://}"; url="${url#*@}";; esac\n  case "$url" in mirror.invalid/*) url="$SCRATCH/${url#mirror.invalid/}";; esac\n  printf "%%s " "$url" "$@" >> "$ARGVLOG"\n  printf "\\n" >> "$ARGVLOG"\n  exec "%s" push "$url" "$@"\nfi\n' "$GITREAL"
    printf 'exec "%s" "$@"\n' "$GITREAL"
  } > "$sdir/bin/git"
  chmod +x "$sdir/bin/git"
  local rc=0
  ( cd "${RUN_CWD:-$sdir/work}" && env PATH="$sdir/bin:$PATH" SCRATCH="$sdir" \
      ARGVLOG="$sdir/$label.argv" RAWARGVLOG="$sdir/$label.rawargv" \
      MIRROR_PUSH_TARGETS="dev|upstream|https://mirror.invalid/dev.git,proxy-backup|upstream|https://mirror.invalid/backup.git" \
      MIRROR_PUSH_TOKENS="dev:tokdev proxy-backup:tokbackup" \
      "$@" bash "$SCRIPT" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
  printf '%s' "$rc" > "$sdir/$label.rc"
  cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
}

new_scratch() { # one fresh world per case group: bare remotes + a 2-commit
  # work repo. Records ride the env seam directly (D39) — nothing to retarget.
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
  new_scratch "$sdir" \
    || { printf 'FAIL: p8: harness could not stage the scratch world\n' >&2; return 1; }
  run_mirror "$sdir" x1 SELECT=dev
  [ "$(cat "$sdir/x1.rc")" = 0 ] || { printf 'FAIL: p8: the create leg exited %s — pushing a fresh mirror branch is green — see %s\n' "$(cat "$sdir/x1.rc")" "$sdir/x1.log" >&2; return 1; }
  grep -q 'dest=dev result=ok' "$sdir/x1.log" \
    || { printf 'FAIL: p8: the create leg did not classify dest=dev result=ok — the TARGETS record must reach the loop and join its TOKENS record (D39) — see %s\n' "$sdir/x1.log" >&2; return 1; }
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

  # x5 target-without-token: warn-green (D34 keeps the D23 posture PER RECORD
  # — the proxy-backup mint is pending, so its vault record is simply absent;
  # the TARGETS record exists, so the row is ATTEMPTED and audited).
  new_scratch "$sdir" \
    || { printf 'FAIL: p8: harness could not stage the scratch world (x5)\n' >&2; return 1; }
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
    || { printf 'FAIL: p8: harness could not stage the scratch world (x7)\n' >&2; return 1; }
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

  # mirror.invalid joins the sweep as the never-echo canary for the TARGETS
  # side (D40(5): url text reaches no output path on any compliant leg).
  for v in tokdev tokbackup tokghost SEKRITDUP SEKRIT mirror.invalid; do
    if grep -q "$v" "$sdir"/*.log; then
      printf 'FAIL: p8: the value %s reached script output — tokens NEVER echo (D34) and url text NEVER echoes (D40(5)) — the [26] masking doctrine\n' "$v" >&2; return 1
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
  ok "p8: executed on scratch bare remotes through the URL-MAPPING git shim with DIRECT env injection (real script bytes, D39) — create ok / up-to-date calm / divergence refused RED with the target unmoved / aggregate one-refused still ATTEMPTS the other, exit 1 (D23) / row-without-record warn-green / trimmed list selects one / unknown dropped announced / unset vault warn-ALL with exactly ONE ::warning:: naming the key (D35(3)) / orphan record announce-SOFT legs unaffected (D35(4)) / malformed announced + duplicate first-wins on the raw target + NO value echoed anywhere incl the reversed-paste name-reject (bounded echo) / SELECT='.*' drop-announced with zero attempts (fixed-string gate, D33 folded)"
}
leg_p8 || fail "p8: see the p8 detail above"

# --- p9: grammar parity — blank == all == both ------------------------------------
leg_p9() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-p9.XXXXXX) \
    || { printf 'FAIL: p9: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: p9: harness could not stage the scratch world\n' >&2; return 1; }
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

# --- n12: the targets-unset posture — warn-green, vault not reached --------------
# D39(c)/D40(1): TARGETS unset, empty or blank-only is the DESIGNED
# not-configured state: rc 0, exactly ONE ::warning:: naming
# MIRROR_PUSH_TARGETS, zero dest= lines, zero push attempts — and the check
# runs BEFORE the vault parse, so an orphan token record must not even
# announce (there is no roster to join against yet).
leg_n12() {
  local sdir rc form
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n12.XXXXXX) \
    || { printf 'FAIL: n12: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: n12: harness could not stage the scratch world\n' >&2; return 1; }
  for form in unset empty blank; do
    rc=0
    case "$form" in
      unset) ( cd "$sdir/work" && env -u MIRROR_PUSH_TARGETS PATH="$sdir/bin:$PATH" SCRATCH="$sdir" \
                 ARGVLOG="$sdir/n12-$form.argv" RAWARGVLOG="$sdir/n12-$form.rawargv" \
                 MIRROR_PUSH_TOKENS="dev:tokdev ghost:tokghost" bash "$SCRIPT" ) >"$sdir/n12-$form.log" 2>&1 || rc=$? ;;
      empty|blank)
        run_mirror "$sdir" "n12-$form" SELECT= \
          "MIRROR_PUSH_TOKENS=dev:tokdev ghost:tokghost" \
          "MIRROR_PUSH_TARGETS=$([ "$form" = empty ] && printf '' || printf ' , ')"
        rc=$(cat "$sdir/n12-$form.rc") ;;
    esac
    local logf
    [ "$form" = unset ] && logf="$sdir/n12-unset.log" || logf="$sdir/n12-$form.log"
    [ "$rc" = 0 ] || { printf 'FAIL: n12: the %s-TARGETS run exited %s — no destinations configured is warn-GREEN, the designed not-configured state (D39(c))\n' "$form" "$rc" >&2; cat "$logf" >&2; return 1; }
    warns=$(grep -c '::warning::' "$logf" || true)
    [ "$warns" = 1 ] \
      || { printf 'FAIL: n12: the %s-TARGETS run emitted %s ::warning:: line(s), expected exactly ONE (D40(1))\n' "$form" "$warns" >&2; return 1; }
    grep '::warning::' "$logf" | grep -q 'MIRROR_PUSH_TARGETS' \
      || { printf 'FAIL: n12: the %s-TARGETS warning does not name MIRROR_PUSH_TARGETS (the key must be findable in the annotation)\n' "$form" >&2; return 1; }
    if grep -q 'dest=' "$logf"; then
      printf 'FAIL: n12: the %s-TARGETS run emitted dest= lines — with no roster there are no destinations to audit (D40(1))\n' "$form" >&2; return 1
    fi
    if grep -q 'ghost' "$logf"; then
      printf 'FAIL: n12: the %s-TARGETS run reached the vault parse (the orphan ghost record announced) — the TARGETS check must come FIRST (D40(1): with no roster the join cannot and must not run)\n' "$form" >&2; return 1
    fi
    if [ -s "$sdir/n12-$form.rawargv" ]; then
      printf 'FAIL: n12: the %s-TARGETS run pushed anyway\n' "$form" >&2; return 1
    fi
  done
  rm -rf "$sdir"
  ok "n12: TARGETS unset/empty/blank-only each exit 0 with exactly ONE ::warning:: naming MIRROR_PUSH_TARGETS, zero dest= lines, zero push attempts, and the vault parse NOT reached (orphan record silent) (D39(c), D40(1))"
}
leg_n12 || fail "n12: see the n12 detail above"

# --- n13: malformed field-count DIES with the index, silently-skipping is --------
# impossible — and the full-parse-before-push ordering means the HEALTHY first
# record never runs while the operator believes the roster is live (D40(1)).
leg_n13() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n13.XXXXXX) \
    || { printf 'FAIL: n13: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" || { printf 'FAIL: n13: harness could not stage the scratch world\n' >&2; return 1; }
  run_mirror "$sdir" n13 SELECT= \
    "MIRROR_PUSH_TARGETS=dev|upstream|https://mirror.invalid/dev.git,ghost|upstream"
  rc=$(cat "$sdir/n13.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: n13: a 2-field second record was tolerated (rc=%s) — field-count is a CONFIG DIE naming the 1-based INDEX, never a silent skip (D39(c): a skipped row IS mirror loss)\n' "$rc" >&2; cat "$sdir/n13.log" >&2; return 1; }
  grep -qE 'record[^0-9\n]{0,3}2([^0-9]|$)|#2([^0-9]|$)' "$sdir/n13.log" \
    || { printf 'FAIL: n13: the die does not name record 2 — the INDEX is the locate-the-line contract (D40(5)) — see %s\n' "$sdir/n13.log" >&2; return 1; }
  if grep -q 'dest=' "$sdir/n13.log"; then
    printf 'FAIL: n13: the healthy first record ran a leg despite the malformed sibling — TARGETS must be FULLY parsed and validated before any push work (D40(1): a healthy-subset push hides the broken roster entry)\n' >&2; return 1
  fi
  if [ -s "$sdir/n13.rawargv" ]; then
    printf 'FAIL: n13: a push reached git despite the malformed-record die\n' >&2; return 1
  fi
  rm -rf "$sdir"
  ok "n13: a 2-field record after a healthy one dies exit 2 naming record 2, with ZERO legs attempted (validate-all-then-run, D40(1); silent-skip-impossible, D39(c))"
}
leg_n13 || fail "n13: see the n13 detail above"

# --- n14: the https-only law EXECUTED on the env surface (http:// and ssh://) ----
leg_n14() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n14.XXXXXX) \
    || { printf 'FAIL: n14: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" || { printf 'FAIL: n14: harness could not stage the scratch world\n' >&2; return 1; }
  run_mirror "$sdir" n14a SELECT= "MIRROR_PUSH_TARGETS=dev|upstream|http://CANARYH.invalid/x.git"
  rc=$(cat "$sdir/n14a.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: n14: an http:// record was accepted (rc=%s) — urls are https://-only or the parse config-DIES (D39/D35(2) moved onto the env surface)\n' "$rc" >&2; return 1; }
  if grep -q 'CANARYH' "$sdir/n14a.log"; then
    printf 'FAIL: n14: the http:// die echoed the url text (bounded echo, D40(5))\n' >&2; return 1
  fi
  run_mirror "$sdir" n14b SELECT= "MIRROR_PUSH_TARGETS=dev|upstream|ssh://git@CANARYS.invalid/x.git"
  rc=$(cat "$sdir/n14b.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: n14: an ssh:// record was accepted (rc=%s) — the ssh ban holds on the TARGETS env, not just in the files\n' "$rc" >&2; return 1; }
  if grep -q 'CANARYS' "$sdir/n14b.log"; then
    printf 'FAIL: n14: the ssh:// die echoed the url text\n' >&2; return 1
  fi
  for label in n14a n14b; do
    if grep -q 'dest=' "$sdir/$label.log" || [ -s "$sdir/$label.rawargv" ]; then
      printf 'FAIL: n14: %s attempted a leg on the malformed url\n' "$label" >&2; return 1
    fi
  done
  rm -rf "$sdir"
  ok "n14: http:// and ssh:// TARGETS records each die exit 2 naming the record index, url text un-echoed, zero attempts (the https-only ban executed across the env surface, D39)"
}
leg_n14 || fail "n14: see the n14 detail above"

# --- n15: CR + per-record trim tolerance (D40(1)/D40(3)) --------------------------
# A CRLF-pasted, space-padded TARGETS value selects the SAME destinations (the
# tr normalizes CR, word-split is the trim); SELECT items keep the per-item
# trim incl a trailing CR.
leg_n15() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n15.XXXXXX) \
    || { printf 'FAIL: n15: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" || { printf 'FAIL: n15: harness could not stage the scratch world\n' >&2; return 1; }
  run_mirror "$sdir" n15a SELECT= "MIRROR_PUSH_TARGETS=$(printf ' dev|upstream|https://mirror.invalid/dev.git ,\r\nproxy-backup|upstream|https://mirror.invalid/backup.git\r\n')"
  rc=$(cat "$sdir/n15a.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: n15: the CRLF/padded TARGETS value exited %s (D40(1): tr normalizes CR, the word-split trims each record)\n' "$rc" >&2; cat "$sdir/n15a.log" >&2; return 1; }
  for want in dev proxy-backup; do
    grep -qE "dest=$want result=(ok|up-to-date)" "$sdir/n15a.log" \
      || { printf 'FAIL: n15: the CRLF/padded roster did not attempt %s — the same destinations must select (AC2)\n' "$want" >&2; return 1; }
  done
  if grep -qiE 'dropping|malformed|die' "$sdir/n15a.log"; then
    printf 'FAIL: n15: the tolerant parse rejected or dropped something it must accept — see %s\n' "$sdir/n15a.log" >&2; return 1
  fi
  run_mirror "$sdir" n15b "SELECT=$(printf ' proxy-backup \r\n')"
  rc=$(cat "$sdir/n15b.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: n15: the CR-terminated trimmed item exited %s — see %s\n' "$rc" "$sdir/n15b.log" >&2; return 1; }
  grep -qE 'dest=proxy-backup result=(ok|up-to-date)' "$sdir/n15b.log" \
    || { printf 'FAIL: n15: " proxy-backup \\r\\n" did not trim onto its destination (per-item trim is the family sentence; result may be ok or up-to-date — n15a already pushed) — see %s\n' "$sdir/n15b.log" >&2; return 1; }
  if dest_lines "$sdir/n15b.log" | grep -q 'dest=dev'; then
    printf 'FAIL: n15: the trimmed item also fired dev (trim must not widen)\n' >&2; return 1
  fi
  rm -rf "$sdir"
  ok "n15: CRLF + space-padded TARGETS records parse onto the SAME destination set (both legs ok, zero drops), and a CR-terminated padded SELECT item selects exactly one (D40(1)/(3), AC2)"
}
leg_n15 || fail "n15: see the n15 detail above"

# --- n16: duplicate TARGETS name — announce-SOFT first-wins (D40(4)) ---------------
# A readable-intent shape (mirror of the vault duplicate posture, NOT the
# malformed die): the FIRST record's url is the push target (raw-argv
# observation), the announce names the key, the fan stays green.
leg_n16() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n16.XXXXXX) \
    || { printf 'FAIL: n16: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" || { printf 'FAIL: n16: harness could not stage the scratch world\n' >&2; return 1; }
  run_mirror "$sdir" n16 SELECT=dev \
    "MIRROR_PUSH_TARGETS=dev|upstream|https://mirror.invalid/dev.git,dev|upstream|https://mirror.invalid/backup.git"
  rc=$(cat "$sdir/n16.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: n16: a duplicate TARGETS name reddened or died the run (rc=%s) — duplicates announce SOFT, they are readable intent (D40(4), NOT the malformed-die class)\n' "$rc" >&2; cat "$sdir/n16.log" >&2; return 1; }
  grep -qE 'dest=dev result=(ok|up-to-date)' "$sdir/n16.log" \
    || { printf 'FAIL: n16: the duplicated dev name never pushed its leg — see %s\n' "$sdir/n16.log" >&2; return 1; }
  grep -q 'x-access-token:tokdev@mirror.invalid/dev.git' "$sdir/n16.rawargv" \
    || { printf 'FAIL: n16: the raw push target is not the FIRST record url (first-wins is the ruled shape) — see %s\n' "$sdir/n16.rawargv" >&2; return 1; }
  if grep -q '@mirror.invalid/backup.git' "$sdir/n16.rawargv"; then
    printf 'FAIL: n16: the LAST duplicate record won the push (first must, D40(4))\n' >&2; return 1
  fi
  if ! grep -qiE 'duplicate|already|twice' "$sdir/n16.err" || ! grep -q 'dev' "$sdir/n16.err"; then
    printf 'FAIL: n16: the duplicate went unannounced or un-named — the announce keys on the destination (D40(4)) — see %s\n' "$sdir/n16.err" >&2; return 1
  fi
  rm -rf "$sdir"
  ok "n16: duplicate TARGETS name announce-SOFT with the FIRST record's url as the raw push target, rc 0 (D40(4): dup-soft vs malformed-die is the ruled split)"
}
leg_n16 || fail "n16: see the n16 detail above"

# --- n17: the name-join matrix, one run (AC4 rows executed) -----------------------
# dev: token+target → pushes; proxy-backup: target-without-token →
# not-configured warn-green; ghost: token-without-target → announced soft;
# vault NON-empty → the D35(3) warn-all annotation must NOT fire.
leg_n17() {
  local sdir rc warns
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n17.XXXXXX) \
    || { printf 'FAIL: n17: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" || { printf 'FAIL: n17: harness could not stage the scratch world\n' >&2; return 1; }
  run_mirror "$sdir" n17 SELECT= "MIRROR_PUSH_TOKENS=dev:tokjoin ghost:tokghost"
  rc=$(cat "$sdir/n17.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: n17: the mixed-join matrix exited %s — target-without-token and token-without-target are BOTH green states (D23/D35(4))\n' "$rc" >&2; cat "$sdir/n17.log" >&2; return 1; }
  grep -qE 'dest=dev result=(ok|up-to-date)' "$sdir/n17.log" \
    || { printf 'FAIL: n17: the joined leg (dev: token+target) did not push — see %s\n' "$sdir/n17.log" >&2; return 1; }
  grep -q 'x-access-token:tokjoin@mirror.invalid/dev.git' "$sdir/n17.rawargv" \
    || { printf 'FAIL: n17: the joined leg did not ride the record token onto the record url (AC4) — see %s\n' "$sdir/n17.rawargv" >&2; return 1; }
  grep -q 'dest=proxy-backup result=not-configured' "$sdir/n17.log" \
    || { printf 'FAIL: n17: the target-without-token row lost its warn-green line (D23/D39: pending-mint shape per row)\n' >&2; return 1; }
  grep -q 'ghost' "$sdir/n17.log" \
    || { printf 'FAIL: n17: the token-without-target record went unannounced (soft posture, bounded echo)\n' >&2; return 1; }
  warns=$(grep -c '::warning::' "$sdir/n17.log" || true)
  [ "$warns" = 0 ] \
    || { printf 'FAIL: n17: the D35(3) warn-all annotation fired with a NON-empty vault (%s lines) — it names the unset/empty-vault state only\n' "$warns" >&2; return 1; }
  rm -rf "$sdir"
  ok "n17: the name-join matrix in one run — joined name pushes (record token onto record url), target-without-token warn-greens, token-without-target announces soft, no spurious warn-all on a non-empty vault (AC4, D40 join-key law executed)"
}
leg_n17 || fail "n17: see the n17 detail above"

printf 'PASS: forgejo-push-mirrors checks (%d ok)\n' "$checks"
