#!/usr/bin/env bash
# Offline contract suite for .forgejo/workflows/push-mirrors.yaml +
# scripts/mirror-push.sh (cf-159 C07 D20; C08 D34; C10 D39; C11 D41/D42 — the
# argocd-R8 config structure, name-family swapped).
#
# D41 rules the mirror fan to copy push-argocd's R8 shape EXACTLY: per-
# destination instance key TRIPLES — MIRROR_PUSH_<NAME>_TARGET (vars, the
# https url), MIRROR_PUSH_<NAME>_TOKEN (secrets) and MIRROR_PUSH_<NAME>_BRANCH
# (vars, optional — unset defaults upstream) — discovered by the "resolve
# mirror pairs" filter step through the ${{ toJSON(vars) }}/${{ toJSON(secrets)
# }} context dumps into a 0600 full-key pairs file, consumed ONLY through env
# MIRROR_PUSH_PAIRS_FILE. Owner ruling 2026-12-06 adds the optional fourth
# aspect MIRROR_PUSH_<NAME>_SOURCE: a same-repo leg pushes the named
# branch's tip (origin/<SOURCE> after a targeted fetch) instead of HEAD —
# the env-var ship of upstream into main, replayable by a dispatch fired on
# main; placement (same-repo legs only, never equal to the destination
# branch) and a DNS-shaped
# value are config-RED classes. TARGET itself is TWO-FORM (owner ruling
# 2026-12-07, "just use _TARGET"): a value carrying :// is the external
# https URL as always; a scheme-less refs/heads/<branch> ref or DNS-safe
# branch name is the SAME-REPO destination (the ship spelled on _TARGET);
# anything ambiguous reddens — the parser never guesses host-vs-ref. The
# BRANCH-only triple of 2026-12-04 lives on as the ALIAS (instances were
# configured with it under that ruling). The job is fleet-blind: zero names, URLs or
# branches live in the repo; C10's joined-records grammar (MIRROR_PUSH_
# TARGETS / MIRROR_PUSH_TOKENS) is dead vocabulary, swept everywhere.
# Postures (D41(2)/(3)): half-pair RED BOTH directions (the argocd validator
# stance — the C10 warn-green rows die with the join), fully-unconfigured
# warn-GREEN (the unset lane; the missing-file case is RULED warn-green, not
# argocd-red, because the filter runs earlier in the same job — D42(3)),
# corrupt JSON / malformed keys / bad values config-RED naming paths, raw
# KEYS and categories — values and url text NEVER echoed. Owner ruling
# 2026-12-04 added the same-repo destination (then spelled BRANCH-only);
# owner ruling 2026-12-06 made the TOKEN optional on it (no TOKEN = plain
# push via the origin remote on the checkout's automatic same-repo credential
# — the chart-credit/ledger-mint mechanism; every result line announces
# credential=checkout|token); owner ruling 2026-12-07 made TARGET itself
# two-form so the same-repo leg is spelled TARGET=refs/heads/<branch> (or a
# DNS-safe branch name) as PRIMARY, with the BRANCH-only triple kept as the
# alias for instances configured under 2026-12-04. Ambiguous TARGET values
# (host/repo, FQDN without scheme, uppercase/underscore names) are config-
# RED — the parser never guesses host-vs-ref.
#
# Pins, by leg (AC trace: p1[shape] p2[AC-descriptions] p3[guard] p4[AC7 push
# law] p5[AC1 fleet-blind credentials + github-twin header] p6[AC2/AC3
# fan-step wiring] f1[AC2 filter EXECUTED] p7[AC1/AC3/AC9 schema+notes,
# THREE once-each URLs + BRANCH=main REQUIRED + DO-NOT-DELETE + dropped-
# gate] p8[AC7 executed battery on pairs fixtures] p9[AC7 grammar parity,
# widened set] n12[AC4 unconfigured family] n13[AC5 half-pair RED matrix +
# collect-all] n14[AC6 branch law executed] n15[AC6 segment mapping
# executed] n16[AC4/AC5 config-red negatives] n17[AC3 paired projection
# EXECUTED over the shipped block] g1[AC4 github twin EXECUTED — full
# triple lands main, half pair reds, branchless stays VALID-upstream]
# g2[TOKEN-bearing same-repo leg, TARGET short-form PRIMARY spelling,
# EXECUTED — faked runner context, composed
# same-repo URL + refspec, calm up-to-date re-fire]
# p10[SOURCE four-aspect grammar parity across filter/sed/capture/walk +
# script-side placement+grammar surface] n18[SOURCE placement + grammar
# matrix EXECUTED, collect-all] n19[TARGET two-form grammar EXECUTED —
# ref-class REDs, ambiguity REDs, three same-repo spellings parse]
# g3[the SOURCE ship EXECUTED — dispatch-from-
# main FF onto origin/upstream tip with the resolved sha in the refspec,
# calm re-fire, no-SOURCE upstream-tip HEAD leg on the ALIAS spelling,
# diverged main refused loud
# target unmoved, origin-less SOURCE refusal beside a running sibling leg]):
# role-agnostic fire (owner ruling 2026-12-04 retires the prod-only guard,
# p3 pins the guard-free shape) + never-force + attempt-all-aggregate-red +
# up-to-date calm
# + set -f select grammar survive D41 verbatim (D23/D21/D15); the THREE live
# URLs are pinned ONLY in the notes runbook (per-file once-each, D44(8)),
# battery urls are synthetic mirror.invalid fixtures; D43's claim that the
# twin needs ZERO schema change is proven by g1 executing green on the
# C11-committed script.
#
# RED-FIRST by design (test wave before the C12 dev wave): against the
# committed C11 shape the C12 deltas are narrow — p5 (the workflow header
# must name the github twin) and p7 (the notes gain the third URL, the
# BRANCH=main REQUIRED callout, the DO-NOT-DELETE-GH-PAIR truth and the
# dropped-gate paragraph) redden; p1–p4/p6/f1/p8/p9 and n12–n17 + g1 stay
# GREEN ([V]/zero-schema-change) and any drift there means unintended
# change. The scratch-bare-repos + git-PATH-shim method survives; g1 uses it
# to execute the twin end-to-end.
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
[ -f "$WF" ] || fail "p1: $WF does not exist"
python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' "$WF" \
  || fail "p1: $WF does not parse as YAML"
[ -f "$SCRIPT" ] || fail "p1: $SCRIPT does not exist (D20: the fan-out logic home is the script, not inline steps)"
bash -n "$SCRIPT" || fail "p1: bash -n rejected $SCRIPT"
ok "p1: $WF exists and parses; $SCRIPT exists and is syntactically valid bash"

# --- p2: triggers + name + description wording ------------------------------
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
     f'on: keys are {sorted(map(str, trig))}, expected exactly workflow_call + workflow_dispatch (D18 part 2 survives D41: dispatch stays the post-mint re-push hatch)')
for arm in ('workflow_call', 'workflow_dispatch'):
    blk = trig[arm] if isinstance(trig[arm], dict) else {}
    sel = (blk.get('inputs') or {}).get('select')
    need(isinstance(sel, dict) and sel.get('type') == 'string' and sel.get('default') == '',
         f'{arm}.inputs.select is {sel!r}, expected a string input defaulting to ""')
    desc = str((sel or {}).get('description') or '').lower()
    need('all' in desc and 'comma' in desc,
         f'{arm}.inputs.select description {desc!r} must carry the grammar (D21 family sentence, re-aimed at the delivered fleet by D41)')
    need('delivered' in desc,
         f'{arm}.inputs.select description says {desc!r} — D41/D42: the fan is fleet-blind, the blank arm means every DELIVERED destination (Task 2 wording)')
    for stale in ('table', 'configured', 'records'):
        need(stale not in desc, f'{arm}.inputs.select description still says {stale!r} — dead-surface vocabulary (C10 wording retired by D41)')
need(str(doc.get('name') or '') == 'Push repository mirrors',
     f'workflow display name is {doc.get("name")!r}, expected "Push repository mirrors"')
names = [str((j or {}).get('name') or '') for j in jobs.values()]
need(names and all(n for n in names), f'jobs without a name: field: {[k for k, v in zip(jobs, names) if not v]} (D31 unique display labels)')
need(len(set(names)) == len(names), f'job name fields are not unique: {names}')
PY
then
  fail "p2: see the p2 detail above"
fi
ok "p2: on: is exactly {workflow_call, workflow_dispatch} both carrying the select string input, grammar words with 'delivered' wording and no stale table/configured/records phrasing, display name + unique job name: (D31)"

# --- p3: the unguarded role-agnostic class (owner ruling 2026-12-04) ------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: p3: {msg}', file=sys.stderr)
        sys.exit(1)


inner = jobs.get('push-mirrors')
need(isinstance(inner, dict), 'no inner push-mirrors job (the grep-stable triple with the file pair)')
need('if' not in inner,
     f'inner job carries if: {inner.get("if")!r} — owner ruling 2026-12-04 retired the D14 prod-only guard: every role fires and the unconfigured fleet is the script\'s warn-green skip, so a guard re-entering here re-mints the dead dev-role no-op class')
need("contains(vars.ROLE, 'dev')" not in raw,
     'the file gained a dev term — no ROLE guard may re-enter this fan in any spelling (owner ruling 2026-12-04 removed the class)')
need(inner.get('runs-on') in LABELS, f'inner runs-on is {inner.get("runs-on")!r}, not a lab label (the callee job runs on its own label under expansion)')
need('vars.ROLE == null' not in raw, 'a vars.ROLE == null widening entered (no guard shape may re-enter the fan)')
PY
then
  fail "p3: see the p3 detail above"
fi
ok "p3: inner job push-mirrors carries NO if: guard (owner ruling 2026-12-04 supersedes D14/D20 — role-agnostic fire, warn-green when unconfigured); no dev term, no null widen, lab label"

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
        need(n == 0, f'{path} carries {pat!r} {n} time(s), expected zero (D15/D20 survive D41: a refused non-fast-forward is the loud classify, never an overwrite)')
    need('ssh://' not in raw, f'{path} carries an ssh:// URL (D35(2) survives: the runner no-ssh law; ssh:// TARGETS values additionally die at validation — n16)')
    # D41(1): per-key context references are the non-fleet-blind shape — the
    # file reads its context ONLY through toJSON dumps (the argocd law).
    need(not re.search(r'(vars|secrets)\.MIRROR_PUSH_[A-Za-z0-9_]+', raw),
         f'{path} references a per-key vars./secrets.MIRROR_PUSH_* — the fan is fleet-blind: the filter selects from the toJSON dumps, no individual key is ever named in a reference (AC1)')
jobs = (yaml.safe_load(wf) or {}).get('jobs') or {}
inner = jobs.get('push-mirrors') or {}
steps = inner.get('steps') or []
uses = [s for s in steps if isinstance(s, dict) and str(s.get('uses', '')).startswith('actions/checkout@')]
need(len(uses) == 1, f'{len(uses)} checkout steps — the job carries exactly one')
need(str(uses[0].get('uses')) == 'actions/checkout@v7', f'checkout is {uses[0].get("uses")!r}, expected actions/checkout@v7')
fd = (uses[0].get('with') or {}).get('fetch-depth')
need(type(fd) is int and fd == 0, f'checkout fetch-depth is {fd!r}, expected the integer 0 (the push-negotiation law)')
exec_lines = [ln for ln in sc.splitlines()
              if re.search(r'(^|[;&|(]|\s)(git\s+push)\b', ln) and not ln.lstrip().startswith('#')]
need(len(exec_lines) == 1, f'{len(exec_lines)} executable git push statements in the script, expected exactly one (D23 survives: one composition, the segment loop drives it)')
stmt = exec_lines[0]
need('x-access-token:' in sc,
     'no x-access-token composition in the script — the C06 credential-URL form must travel')
# The SOURCE leg (owner ruling 2026-12-06) moved the refspec source from a
# literal HEAD to the srcref variable: HEAD stays the DEFAULT (no-SOURCE
# lane), a SOURCE leg pushes the resolved origin/<SOURCE> tip. The two-form
# TARGET (owner ruling 2026-12-07) moved the destination from an inline
# refs/heads/${branch} build to the validator-resolved dstref (external:
# refs/heads/$BRANCH default upstream; same-repo: the TARGET ref or the
# alias branch). The refspec must still interpolate source+destination.
need(re.search(r'\$\{srcref\}:\$\{dstref\}', stmt),
     f'the push refspec {stmt.strip()[:120]!r} does not interpolate the validator-resolved \${{srcref}}:\${{dstref}} (owner ruling 2026-12-07: the destination ref is resolved at validation — two-form TARGET — not rebuilt at push time)')
# The strip composes over the PAIRS-READ url (D42(2)): the source variable
# of the ${VAR#https://} fragment must be assigned from a jq read of the
# pairs file, not from an env blob or a per-name lookup.
code = '\n'.join(ln for ln in sc.splitlines() if not ln.lstrip().startswith('#'))
m = re.search(r'\$\{(\w+)#https://\}', code)
need(m, 'no ${VAR#https://} scheme strip in the script code — the C06 rest= strip is the composition law')
src = m.group(1)
need(re.search(r'\b' + re.escape(src) + r'=\$\(jq[^\n]*', code)
     or re.search(r'(?:^|[;&|(\s])read\b[^\n]*\b' + re.escape(src) + r'\b', code),
     f'the strip source {src!r} is not bound to a pairs-file read (a jq assignment or a record read) — D42(2): values are consumed per-key from MIRROR_PUSH_PAIRS_FILE via jq')
for pat in ('PUSH_URL_', 'PUSH_TOKEN_'):
    need(pat not in code, f'the script code references {pat} — per-name destination envs are retired (D34, survives D41)')
need(re.search(r'\bsrcref=HEAD\b', code),
     'the no-SOURCE lane no longer defaults the push source to HEAD (the event-sha push law, D41 verbatim, must stay the default)')
need(len(re.findall(r'\bgit fetch\b', code)) == 1,
     'the script does not carry exactly one git fetch statement (the SOURCE leg resolves origin/<SOURCE> through ONE targeted fetch — owner ruling 2026-12-06)')
# Credential-path law (owner ruling 2026-12-06): the TOKEN-less same-repo
# lane rides the checkout's own origin credential; a TOKEN composes the
# x-access-token URL; every result line announces which path ran.
need(re.search(r'push_target=origin\b', code),
     'the checkout-credential lane is gone — a same-repo leg without a TOKEN must push plain via the origin remote (the chart-credit/tag-mint mechanism, no secret)')
need('"https://x-access-token:${tok}@${rest}"' in code,
     'the TOKEN-bearing lane lost its composed credential URL')
need(sc.count('credential=%s') == 5,
     f"the audit grammar names the credential path on {sc.count('credential=%s')} result lines, expected 5 (ok, up-to-date, push-refused, and both SOURCE fetch/resolve refusals) — every leg traceable to the credential it used")
need('refs/heads/main' not in re.sub(r'(?m)^\s*#.*$', '', sc),
     'a refs/heads/main push refspec entered the script (R2: the mirrors push the configured branch, never main)')
PY
then
  fail "p4: see the p4 detail above"
fi
ok "p4: zero force spellings, zero ssh:// and zero per-key MIRROR_PUSH_* context refs in workflow+script; one actions/checkout@v7 with the integer fetch-depth: 0; ONE git push statement over a dual credential path — TOKEN composes the x-access-token URL, a same-repo leg without TOKEN pushes plain via origin (owner ruling 2026-12-06) — with the PAIRS-READ url strip and the \${srcref}:\${dstref} refspec (srcref defaults to HEAD, carries the resolved _SOURCE tip; dstref is the validator-resolved destination — two-form TARGET, owner ruling 2026-12-07); every result line announces credential=checkout|token; no :main form, no per-name env prefix (D41/D42)"

# --- p5: fleet-blind credentials — dead vocabulary swept, dumps only, zero URLs ---
# D41's AC1 sweep: C10's joined-records names become the flipped bans (zero
# occurrences wf+script, prose included — the C08 method re-applied), the
# file gains NO per-destination reference of any kind (the only context reads
# are the two toJSON dumps on the filter step), and the host/URL-literal ban
# covers the new filter step too (the selector regex is name-shaped).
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
    # Boundary-anchored: a longer key merely extending this one must not count.
    return len(re.findall(re.escape(key) + r'(?![0-9A-Za-z_])', text))


# Dead vocabulary (D41, D42(9)): the joined-records names are GONE file-wide.
for key in ('MIRROR_PUSH_TARGETS', 'MIRROR_PUSH_TOKENS'):
    for path, text in (('workflow', raw), ('script', sc)):
        n = count(key, text)
        need(n == 0, f'{key} occurs {n} time(s) in the {path}, prose included — C11 declares the joined-records grammar dead vocabulary; the config is the per-destination key TRIPLE family (D41)')
# The secrets. reference disappears ENTIRELY (tokens flow via the dumps):
# push-argocd maps no per-cluster secret anywhere — that is what makes it
# fleet-blind, and D41 says copy exactly.
need(count('secrets.', raw) == 0, 'the workflow carries a secrets. reference — D41/D42: the fan must have ZERO per-key secret wirings; the filter reads secrets through the toJSON dump')
perkey = set(re.findall(r'(?:\bvars\.|\bsecrets\.)([A-Za-z0-9_]+)', raw))
need(perkey <= {'ROLE'}, f'the workflow references per-key context names {sorted(perkey)} — under D41 the ONLY per-name context read may be vars.ROLE (guard/diag); mirror config reaches the fan via the dumps + runner.temp, never a named var (AC1: zero per-key vars.MIRROR_PUSH_* refs — the diag ROLE read is the survivor)')
# The two dumps, exactly once each, normalized.
for expr in ('toJSON(vars)', 'toJSON(secrets)'):
    n = raw.count(expr)
    need(n == 1, f'{expr} occurs {n} time(s), expected exactly once (the filter step env — the argocd a5 discipline ported by D41)')
doc = yaml.safe_load(raw)
inner = (doc.get('jobs') or {}).get('push-mirrors') or {}
steps = inner.get('steps') or []
filt = [s for s in steps if isinstance(s, dict) and str(s.get('name') or '') == 'resolve mirror pairs']
need(len(filt) == 1, f'{len(filt)} steps named "resolve mirror pairs" — D42(7): the filter step is suite-pinned by that exact display name')
fe = (filt[0].get('env') or {}) if filt else {}
need(set(fe) == {'VARS_JSON', 'SECRETS_JSON'}, f'the filter step env keys are {sorted(fe)}, expected exactly the two context dumps (AC2)')
fan = [s for s in steps if isinstance(s, dict) and any(
    'mirror-push.sh' in ln and not ln.lstrip().startswith('#')
    for ln in str(s.get('run', '')).splitlines())]
need(len(fan) == 1, f'{len(fan)} steps invoke mirror-push.sh — exactly the fan step')
ve = (fan[0].get('env') or {}) if fan else {}
need(set(ve) == {'MIRROR_PUSH_PAIRS_FILE'}, f'the fan step env keys are {sorted(ve)}, expected EXACTLY MIRROR_PUSH_PAIRS_FILE (AC3: no blob env names reach the fan step — the a5 naive-shape ban ports verbatim; the blobs stop at the filter)')
need(not ({'SECRETS_JSON', 'VARS_JSON'} & set(ve)), 'a context-blob env name reaches the fan step env — the naive shape hands the push process the whole vault')
for s in steps:
    if not isinstance(s, dict) or 'run' not in s:
        continue
    for ln in str(s['run']).splitlines():
        if ln.lstrip().startswith('#'):
            continue
        need('secrets.' not in ln, f'run body line interpolates a secret expression: {ln.strip()[:100]!r}')
        need(not re.search(r'vars\.(PUSH|MIRROR)', ln), f'run body interpolates a per-key placement ({ln.strip()[:100]!r})')
for host in ('github.com/', 'git.scifi.farm', 'spencerslab.com', 'scifi.farm'):
    need(host not in raw, f'instance host literal {host!r} in the workflow — the fleet-blind file names no repo (AGENTS.md; the filter regex is name-shaped and passes)')
need('http://' not in raw and 'https://' not in raw, 'a URL scheme literal is in the workflow — D41: zero URLs in YAML, the notes runbook is the sole home')
for host in ('github.com', 'git.scifi.farm', 'spencerslab.com', 'scifi.farm', 'mirror.invalid', 'upstream.example'):
    need(host not in sc, f'host literal {host!r} in scripts/mirror-push.sh — the fleet-blind script carries zero route truth (D41; default branch WORD "upstream" is config-shaped and allowed, hosts are not)')
need(not re.search(r'https://[A-Za-z0-9.-]+\.[A-Za-z]{2,}', sc),
     'a host-shaped https:// URL literal is in the script (the composition https://x-access-token:${tok}@${rest} is the only scheme use that may stand)')
need('TABLE=' not in sc, 'the script still assigns a TABLE — D39/D41: no built-in destinations, ever')
sc_code = '\n'.join(ln for ln in sc.splitlines() if not ln.lstrip().startswith('#'))
for pat in ('PUSH_URL_', 'PUSH_TOKEN_'):
    need(pat not in sc_code, f'the script code references {pat} — the per-name env seam must be gone (D34)')
need(not re.search(r'PUSH_(URL|TOKEN)_\$\{', sc), 'the PUSH_(URL|TOKEN)_${..} derivation shape survives — dead since D34')
# The indirect-lookup class stays banned in its DERIVATION form (array-key
# expansion ${!K[@]} is ordinary bash, not the dead per-name lookup).
need(not re.search(r'\$\{![A-Za-z_][A-Za-z0-9_]*(?::[-=?+]?[^}]*|)\}', sc),
     'an ${!name} indirect lookup survives in the script — no dynamic-name reads may return (D32(5a) stays dead)')
# Header doc-pins: three-key family + fleet-blind + the two-halves posture + notes.
header = '\n'.join(ln for ln in raw.splitlines() if ln.lstrip().startswith('#'))
need('_TARGET' in header and '_TOKEN' in header and '_BRANCH' in header,
     'the header does not name the three key aspects (D41(7)/Task 2: the Configuration paragraph is the key-triple schema)')
need(re.search(r'(?i)fleet[- ]blind', header), 'the header lost the fleet-blind claim (D41: adding/retiring a destination is instance-key work, never YAML)')
need(re.search(r'(?i)warn[- ]green', header) and re.search(r'(?i)half[- ]pair', header) and re.search(r'(?i)red', header),
     'the header lacks the two-halves failure-posture sentence (unconfigured warn-green vs half-pair red — Task 2, argocd header law)')
need('2026-11-30-mirror-push-config' in header, 'the header lost the owner-mint notes pointer (the runbook is the owner-facing config truth, D41(7))')
# C12 (D43): the fan carries the GitHub twin — the header must say so.
need(re.search(r'(?i)github twin', header), 'the header never names the github twin destination — D43 moved the direct push from main-sync into the fan; the Configuration paragraph must narrate the class (AC2)')
for stale in ('checked-in', 'one roster row', "the script's roster", 'two config surfaces', 'joined'):
    need(stale not in header, f'the header still narrates a dead surface ({stale!r}) — D41 retired the joined records and C08-era roster wording alike')
for tok in ('FORGEJO_TOKEN', 'GITHUB_TOKEN'):
    need(tok not in raw, f'the automatic per-run token {tok} is referenced (same-repo only; it can never credential an external mirror push)')
reserved = re.findall(r'(?:secrets|vars)\.((?:GITHUB|FORGEJO)[A-Za-z0-9_]*)', raw)
need(not reserved, f'reserved-prefix key reference(s): {", ".join(reserved)}')
PY
then
  fail "p5: see the p5 detail above"
fi
ok "p5: MIRROR_PUSH_TARGETS/TOKENS ZERO in workflow+script (dead vocabulary); no secrets. reference at all; exactly the ROLE vars-read; toJSON(vars)/toJSON(secrets) once each with EXACT env inventories (filter = the two dumps, fan = MIRROR_PUSH_PAIRS_FILE only, no blob names downstream); zero hosts/schemes in workflow AND script — the sweep is MIRROR-lane-scoped, build-charts/build-containers name GitHub hosts legitimately (D44(8)); TABLE= dead, derivation bans stand; header names the three aspects + fleet-blind + the warn-green/half-pair-red halves + the github twin (D43) + the notes path; no reserved-prefix or automatic-token reference"

# --- p6: fan-step wiring + the select case-gating shape --------------------------
# D42(5)/(6): the SEL_RAW dual-read and both leak-guard blocks stay
# BYTE-EQUAL; below them the gating is argocd's case shape — ''|all invokes
# the delivered file UN-guarded, the list arm runs the PAIRED scratch
# projection (all sides of a kept segment move together — load-bearing,
# because the script validator calls a half pair red), all-invalid falls off
# GREEN with no invocation. The C10-era inline SELECT= call form RETIRES: the
# script never sees SELECT from the workflow.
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
order = [('uses:' + str(s.get('uses'))) if isinstance(s, dict) and s.get('uses') else str((s or {}).get('name') or (s or {}).get('run', '')[:30]) for s in steps]
names = [str((s or {}).get('name') or '') for s in steps if isinstance(s, dict) and s.get('name')]
need(names == ['diag', 'resolve mirror pairs', 'push the selected mirrors'],
     f'named steps are {names}, expected exactly [diag, resolve mirror pairs, push the selected mirrors] in that order (checkout is the unnamed uses: step — the argocd step-sequence law ported)')
run_bodies = [str(s.get('run', '')) for s in steps if isinstance(s, dict) and 'run' in s]
need(len(run_bodies) == 3 and all(b.lstrip().startswith('set -euo pipefail') for b in run_bodies),
     'the job does not carry EXACTLY three run blocks all opening with set -euo pipefail (t45 counts 3 — this is the in-suite mirror of that pin)')
diag = next(s for s in steps if isinstance(s, dict) and s.get('name') == 'diag')
need('vars.ROLE' in str(diag.get('run', '')) and 'ROLE=' in str(diag.get('run', '')),
     f'diag does not echo ROLE like its neighbors: {diag.get("run")!r:.120}')
filt = next(s for s in steps if isinstance(s, dict) and s.get('name') == 'resolve mirror pairs')
fbody = str(filt.get('run', ''))
need('mkdir' in fbody and 'RUNNER_TEMP' in fbody and 'mirror-pairs.json' in fbody,
     'the filter block does not mkdir+write $RUNNER_TEMP/mirror-pairs.json — D42(7): the named file under the per-job temp is the fan step env target')
need(re.search(r"python3\s+-c\s+'", fbody), 'the filter step runs no inline python3 -c body (the argocd dumb-serializer shape: inline, no helper script — D42(7))')
fan = next(s for s in steps if isinstance(s, dict) and any(
    'mirror-push.sh' in ln and not ln.lstrip().startswith('#')
    for ln in str(s.get('run', '')).splitlines()))
call_body = str(fan.get('run', ''))
# The byte-equal dual-read + leak-guard blocks (Task 2: UNCHANGED bytes).
need('inputs.select' in call_body and 'forgejo.event.inputs.select' in call_body,
     'the SEL_RAW dual read lost an accessor (D22 wiring survives D41)')
need(len(re.findall(r"\*'?\{\{'*", call_body)) == 2,
     'the two \'{{\' leaked-literal guards are not both present (the C05 F3 class generalized to inputs — each accessor gets its own guard, byte-equal vs d1972d766)')
need(re.findall(r'(?i)echo.*(unresolved|literal|leak)', call_body).__len__() == 2,
     'a leaked-literal resolution went silent — D22: each leak is announced')
# Case gating (D42(5)): the dual-read feeds a case, not an env-assign call.
need(re.search(r'case\s+"\$SEL_RAW"\s+in', call_body), 'no case over "$SEL_RAW" — D42(5): the gating moved to argocd\'s case shape')
need(re.search(r"''\|all\)", call_body), "no ''|all) arm — the delivered-file direct drive (argocd:157-164 port)")
bare_calls = [ln.strip() for ln in call_body.splitlines()
              if re.search(r'bash scripts/mirror-push\.sh', ln) and not ln.lstrip().startswith('#')]
need(len(bare_calls) == 2, f'{len(bare_calls)} mirror-push.sh invocations, expected exactly two (the delivered-file arm + the projected-scratch arm)')
for ln in bare_calls:
    need('||' not in ln, f'the script call is guarded ({ln[:100]!r}) — the call stays UN-guarded so script errors reach the job exit (D23)')
    need(not re.match(r'SELECT=', ln), f'the invocation assigns SELECT ({ln[:100]!r}) — D42(6): the script never sees SELECT from the workflow; the case gates BEFORE the call, the script-side SELECT walk is the direct-run seam only')
need(any(ln.strip() == 'bash scripts/mirror-push.sh' for ln in bare_calls),
     f'the \'\'|all arm is not the bare unguarded call — delivered-file drive per argocd (lines: {bare_calls})')
# The paired projection (D29c pairing law over three sides).
for tok in ('mktemp -d', 'RUNNER_TEMP', 'chmod 600', 'with_entries',
            'capture("^MIRROR_PUSH_(?<seg>.+)_(TARGET|TOKEN|BRANCH|SOURCE)$")',
            'MIRROR_PUSH_PAIRS_FILE="$scratch/mirror-pairs.json"'):
    need(tok in call_body, f'the list-arm projection lacks {tok!r} — D42(5)/(7): paired scratch projection at 0600 under RUNNER_TEMP, capture over the three aspects, the fan call pointed at the scratch file')
need(not re.search(r'>\s*"\$\{?RUNNER_TEMP\}?/mirror-pairs\.json', call_body),
     'a write lands on the FILTER\'S pairs file — the projection lives in scratch only (the a9 scratch-home ban ported)')
need(re.search(r"nothing selected after gating.*skipped", call_body) or re.search(r"(?i)fall|skip", call_body) and 'dropping' in call_body,
     'the all-invalid fall-off is missing — announced, NO invocation, green (D29c: the script owns exit codes; falling off the block is the designed no-op)')
need('dropping' in call_body, 'the unknown-item drop-announce is missing from the list arm (the never-silent law)')
PY
then
  fail "p6: see the p6 detail above"
fi
ok "p6: named steps [diag, resolve mirror pairs, push the selected mirrors] with three set -euo pipefail heads; filter writes mirror-pairs.json under RUNNER_TEMP with inline python3 -c; the SEL_RAW dual-read + both leak-guards byte-equal; the ''|all bare unguarded call; the list arm the paired scratch projection (mktemp/RUNNER_TEMP/chmod 600/with_entries/TARGET|TOKEN|BRANCH capture, scratch PAIRS_FILE override) NEVER onto the filter file; all-invalid announced fall-off; no SELECT= env-assignment survives on any call (D42(5)/(6))"

# --- f1: the SHIPPED filter body, executed (AC2) ---------------------------------
# The a-series method: extract the filter step's single-quoted python via
# pyyaml, dedent, run it against fixture VARS_JSON/SECRETS_JSON blobs under a
# fake RUNNER_TEMP. Batteries: full-name output keys (D42(1)), secrets-last
# collision win, foreign keys ignored (incl the DEAD C10 names, which must
# not match the aspect-anchored regex), lowercase segments selected (the
# argocd selector law is case-lenient), count-line-only stdout, 0600,
# sort_keys, zero-match, invalid-JSON-loud.
leg_f1() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-f1.XXXXXX) \
    || { printf 'FAIL: f1: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/tmp"
  if ! python3 - "$WF" "$sdir/filter.py" <<'PY'
import re, sys, textwrap, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = ((jobs.get('push-mirrors') or {}).get('steps')) or []
filt = [str(s.get('run', '')) for s in steps
        if isinstance(s, dict) and str(s.get('name') or '') == 'resolve mirror pairs']
if len(filt) != 1:
    print('FAIL: f1: no single "resolve mirror pairs" run block to execute (the p6 pin owns the static shape)', file=sys.stderr)
    sys.exit(1)
m = re.search(r"python3 -c '(?P<code>.*)'\s*\Z", filt[0], re.DOTALL)
if not m:
    print('FAIL: f1: the filter block has no trailing single-quoted python3 -c body (the argocd inline-python shape)', file=sys.stderr)
    sys.exit(1)
code = textwrap.dedent(m.group('code').lstrip('\n'))
open(sys.argv[2], 'w').write(code)
PY
  then
    return 1
  fi
  python3 -m py_compile "$sdir/filter.py" \
    || { printf 'FAIL: f1: the extracted filter body does not compile\n' >&2; return 1; }
  run_filter() { # run_filter <label> <VARS_JSON> <SECRETS_JSON>
    local label="$1"; shift
    local rc=0
    mkdir -p "$sdir/tmp-$label"  # the step's own mkdir -p "$RUNNER_TEMP"
    ( cd "$sdir" && env VARS_JSON="$1" SECRETS_JSON="$2" RUNNER_TEMP="$sdir/tmp-$label" \
        python3 "$sdir/filter.py" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
    printf '%s' "$rc" > "$sdir/$label.rc"
    cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
  }
  # Collision + boundary fixture.
  run_filter sel '{
    "ROLE": "prod,dev",
    "MIRROR_PUSH_DEV_TARGET": "https://mirror.invalid/dev.git",
    "MIRROR_PUSH_DEV_BRANCH": "mainline",
    "MIRROR_PUSH_DEV_SOURCE": "upstream",
    "MIRROR_PUSH_X_OTHER": "not-an-aspect",
    "MIRROR_PUSH_TARGETS": "dead-joined-blob",
    "MIRROR_PUSH_low_TARGET": "https://mirror.invalid/low.git"
  }' '{
    "MIRROR_PUSH_DEV_TARGET": "https://mirror.invalid/secretx.git",
    "MIRROR_PUSH_DEV_TOKEN": "toksekret",
    "MIRROR_PUSH_proxy_BACKUP_TOKEN": "tokpb",
    "MIRROR_PUSH_TOKENS": "dead-joined-blob"
  }'
  rc=$(cat "$sdir/sel.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: f1: the filter exited %s on valid blobs — see %s\n' "$rc" "$sdir/sel.log" >&2; return 1; }
  [ "$(cat "$sdir/sel.out" | tr -d '[:space:]')" = "filter:6keysselected" ] \
    || { printf 'FAIL: f1: filter stdout is %r, expected ONLY the count line "filter: 6 keys selected" (D42(7): the count print is the sole output — values never ride stdout)\n' "$(head -c 200 "$sdir/sel.out")" >&2; return 1; }
  if grep -q 'toksekret\|tokpb\|mirror.invalid' "$sdir/sel.out"; then
    printf 'FAIL: f1: the filter leaked a value into stdout\n' >&2; return 1
  fi
  local pf="$sdir/tmp-sel/mirror-pairs.json"
  [ -f "$pf" ] || { printf 'FAIL: f1: $RUNNER_TEMP/mirror-pairs.json was not written (the fan step env points at exactly this path)\n' >&2; return 1; }
  local mode; mode=$(stat -c '%a' "$pf")
  [ "$mode" = 600 ] || { printf 'FAIL: f1: pairs file mode is %s, expected 600 (D41: the vault dump lands at 0600)\n' "$mode" >&2; return 1; }
  local keys; keys=$(jq -r 'keys | join(",")' "$pf")
  [ "$keys" = "MIRROR_PUSH_DEV_BRANCH,MIRROR_PUSH_DEV_SOURCE,MIRROR_PUSH_DEV_TARGET,MIRROR_PUSH_DEV_TOKEN,MIRROR_PUSH_low_TARGET,MIRROR_PUSH_proxy_BACKUP_TOKEN" ] \
    || { printf 'FAIL: f1: selected keys are %s — expected EXACTLY the six family keys, FULL names (D42(1): the file maps the matched FULL key, the script derives segments), sorted (sort_keys), with the foreign ROLE/MIRROR_PUSH_X_OTHER and the DEAD MIRROR_PUSH_TARGETS/TOKENS blobs excluded (the aspect-anchored regex must not match them), the SOURCE aspect KEPT (owner ruling 2026-12-06) and lowercase/mixed segments KEPT per the argocd selector law — note jq re-quotes, order as listed by keys\n' "$keys" >&2; return 1; }
  local win; win=$(jq -r '.MIRROR_PUSH_DEV_TARGET' "$pf")
  [ "$win" = "https://mirror.invalid/secretx.git" ] \
    || { printf 'FAIL: f1: the same-name collision resolved to %s — the SECRETS loop runs last and WINS (the inherited argocd precedence law, D41)\n' "$win" >&2; return 1; }
  # Zero-match lane.
  run_filter zero '{"ROLE":"prod"}' '{"GITHUB_WHATEVER":"x"}'
  [ "$(cat "$sdir/zero.rc")" = 0 ] || { printf 'FAIL: f1: the zero-match case exited %s\n' "$(cat "$sdir/zero.rc")" >&2; return 1; }
  [ "$(cat "$sdir/zero.out" | tr -d '[:space:]')" = "filter:0keysselected" ] \
    || { printf 'FAIL: f1: zero-match stdout is %r, expected the count line with 0\n' "$(cat "$sdir/zero.out")" >&2; return 1; }
  [ "$(cat "$sdir/tmp-zero/mirror-pairs.json")" = "{}" ] \
    || { printf 'FAIL: f1: the zero-match file is not an empty JSON map\n' >&2; return 1; }
  # Invalid JSON raises loud (engine surprise — the step must fail, not
  # half-write: the C10-sanitizer era class, argocd parity).
  run_filter bad '{not json' '{}'
  rc=$(cat "$sdir/bad.rc")
  [ "$rc" != 0 ] || { printf 'FAIL: f1: invalid JSON passed the filter silently — it must raise loud and fail the step (no half-written pairs file)\n' >&2; return 1; }
  rm -rf "$sdir"
}
leg_f1 || fail "f1: see the f1 detail above"
ok "f1: the SHIPPED filter body executed against fixture dumps: full-key 6-key selection with sort, the count line as SOLE stdout, 0600, secrets-last collision win, foreign + DEAD-blob keys excluded, the SOURCE aspect KEPT (owner ruling 2026-12-06), lowercase segments kept (the argocd selector law), zero-match -> filter: 0 keys selected + {}, invalid JSON raises loud (AC2 executed)"

# --- p7: the pairs-file schema + the notes runbook --------------------------------
# Schema pins: the script consumes ONLY env MIRROR_PUSH_PAIRS_FILE through jq
# (D42(2)), names no destination itself, and keeps ONE die path; the dead
# C10 env names may not even be read. NOTES: the three-key table, the key-SET
# worked example (the live URLs once each — the sole home), the key-triple
# law, the flipped postures (half-pair RED, the warn-green row dead), the
# segment law line, the retire-both-sides warning, create-keys-first.
if ! python3 - "$WF" "$SCRIPT" "$NOTE" <<'PY'
import re, sys

sc = open(sys.argv[2]).read()
wf = open(sys.argv[1]).read()
NOTE_PATH = '.agents/notes/2026-11-30-mirror-push-config.md'


def need(cond, msg):
    if not cond:
        print(f'FAIL: p7: {msg}', file=sys.stderr)
        sys.exit(1)


need('MIRROR_PUSH_PAIRS_FILE' in sc, 'the script never references MIRROR_PUSH_PAIRS_FILE — the pairs file is its ONLY config input (D41)')
need('jq' in sc, 'the script contains no jq consumption — D42(2): per-key values are read from the pairs file through jq (the runner ships jq; the family precedent is push-argocd/build-charts)')
need(not re.search(r'^\s*TABLE=', sc, re.M), 'the script still defines a built-in TABLE (D39/D41)')
for dead in ('MIRROR_PUSH_TARGETS', 'MIRROR_PUSH_TOKENS'):
    need(dead not in sc, f'the script still reads {dead} — dead vocabulary (D42(9))')
need(re.search(r'\bdie\b', sc), 'the die() class vanished — config errors must exit 2 loudly (the script-class survivor list, Task 1)')
# The header must document the pairs channel + both posture halves.
head = '\n'.join(ln for ln in sc.splitlines() if ln.lstrip().startswith('#'))
need('_TARGET' in head and '_TOKEN' in head and '_BRANCH' in head, 'the script header does not name the three key aspects')
need(re.search(r'(?i)warn[- ]?green', head) and re.search(r'(?i)half[- ]?pair|red', head), 'the script header lacks the two-halves posture paragraphs (unconfigured warn-green vs setup-errors red, argocd-parity, Task 1)')
need(NOTE_PATH.split('/')[-1] in head or 'mirror-push-config' in head, 'the script header lost the runbook pointer')
try:
    note = open(sys.argv[3]).read()
except OSError:
    need(False, f'{NOTE_PATH} absent — Task 4 rewrites the notes to the three-key schema; red-first until it lands')
    raise SystemExit
DEV_URL = 'https://git.scifi.farm/CuratedForest/SpencersLab.git'
BACKUP_URL = 'https://git.scifi.farm/CuratedForest/Proxy-Backup.git'
GITHUB_URL = 'https://github.com/OwnYourIO/SpencersLab.git'
# D44(8): the once-each law is PER-FILE — these three URLs each appear once
# in THIS note; the ArgoCD note's GitHub occurrence is another home, out of
# scope. D43 adds the GitHub twin (its ssh-remote's https form).
for url in (DEV_URL, BACKUP_URL, GITHUB_URL):
    c = note.count(url)
    need(c == 1, f'the notes file carries {url} {c} time(s), expected exactly ONCE (the runbook remains the SOLE URL home — D41(7)/D40(7), the github twin joining at D43)')
need('MIRROR_PUSH_GITHUB_BRANCH' in note and re.search(r'(?i)(main.{0,80}required|required.{0,80}main|BRANCH=main)', note),
     'the notes lack the github BRANCH=main REQUIRED callout (D43: the one destination overriding the upstream default — a branchless github triple VALIDLY pushes upstream, the silent-new-branch edge; AC3 pins the warning)')
need('PUSH_URL_GH' in note and 'PUSH_TOKEN_GH' in note and re.search(r'(?i)(do not delete|keep the|still (use|consum)e|alive)', note),
     'the notes lack the DO-NOT-DELETE-GH-PAIR truth (D44(6): build-charts and build-containers still consume the standing pair; only main-sync\'s USE died — §7 must say so)')
need('build-charts' in note and 'build-containers' in note, 'the do-not-delete line must name the CONSUMER workflows (D44(6): the scope truth an operator needs to trust it)')
need(re.search(r'(?i)(gate|ordering).{0,120}(retired|dropped)|(retired|dropped).{0,120}(gate|ordering)', note) and re.search(r'(?i)self-heal|re-?sync|dispatch hatch', note),
     'the notes lack the dropped-gate paragraph (D43/D44(4): what self-heals and why — the window is bounded, visible, owner-accepted)')
for key in ('_TARGET', '_TOKEN', '_BRANCH'):
    need(key in note, f'the notes lack the {key} aspect of the three-key table (Task 4 section 2)')
need('MIRROR_PUSH_' in note, 'the notes never name the MIRROR_PUSH_ key family')
need('PROXY_BACKUP' in note and 'proxy-backup' in note, 'the notes lack the segment law line (the upper-snake key segment maps to the lowercased hyphenated display name, D41(1))')
need(re.search(r'(?i)half[- ]?pair', note) and re.search(r'(?i)\bred', note), 'the posture table lacks the half-pair RED row (D41(2): the C10 warn-green rows are DEAD in the notes too)')
need('result=not-configured' not in note, 'the notes still document the dead per-row not-configured warn-green posture (Task 4 section 5 flips it to red)')
need(re.search(r'(?i)(both|together)', note), 'the add/remove section lacks the retire-both-sides warning (Task 4 section 6: removing one side reddens the fan)')
need(re.search(r'(?i)create.{0,60}before|before.{0,80}(key|re-merge|land)', note, re.S), 'the notes lack the create-keys-before-re-merge sequencing (D41/OQ-C11-a, Task 4 section 7)')
need(re.search(r'(?i)\bupstream\b', note) and re.search(r'(?i)default', note), 'the notes lack the branch-default sentence (_BRANCH unset defaults upstream, D41 verbatim)')
need('ROLE' in note and 'DEBUG' in note, 'the notes dropped the ROLE/DEBUG rows (they survive per Task 4)')
need(not re.search(r'(?i)\b(repo|org)[ -](level|scoped)\b', note), 'the notes make a repo/org scope claim — D36/D40(11)/D42(11): scope-agnostic wording, the argocd org precedent may be CITED as comparison only')
PY
then
  fail "p7: see the p7 detail above"
fi
ok "p7: the script consumes ONLY MIRROR_PUSH_PAIRS_FILE via jq (no TABLE=, no dead C10 names, die class intact), the header names the aspects + both posture halves + the runbook; the notes carry the three-key table, each live URL EXACTLY once, the segment law, the flipped half-pair-red postures (the not-configured row gone), the retire-both-sides warning, create-keys-first sequencing, the upstream default, ROLE/DEBUG rows and NO scope claim (D41/D42)"

# --- p8: executed battery on scratch bare remotes, PAIRS fixtures ---------------
# mirror-push.sh now consumes: SELECT (direct-drive seam) + MIRROR_PUSH_
# PAIRS_FILE (the delivered map, FULL keys). Fixtures are jq-written pairs
# files with synthetic mirror.invalid urls; the C10 git PATH shim (strip
# scheme+credential, map mirror.invalid/<name>.git onto $sdir/<name>.git)
# survives byte-for-method. The C10 warn-green half-pair legs INVERT to red
# (owner ruling D41(2)); the dup-name first-wins leg RETIRES (JSON keys are
# unique; cross-blob collision is the FILTER's law, pinned by f1).
write_pairs() { # write_pairs <file> KEY VALUE [KEY VALUE ...] — full keys
  local f="$1"; shift
  python3 - "$f" "$@" <<'PY'
import json, os, sys

out = sys.argv[1]
items = sys.argv[2:]
pairs = {items[i]: items[i + 1] for i in range(0, len(items), 2)}
with open(out, 'w') as f:
    json.dump(pairs, f, sort_keys=True)
os.chmod(out, 0o600)
PY
}

run_mirror() { # run_mirror <sdir> <label> <VAR=val>... — PAIRS defaults below
  local sdir="$1" label="$2"; shift 2
  local GITREAL
  GITREAL=$(command -v git)  # the shim must exec the REAL binary — a bare
  {                          # `git` under the shimmed PATH would re-enter it
    printf '#!/usr/bin/env bash\n'
    printf 'if [ "$1" = push ]; then\n  printf "%%s %%s\\n" "$2" "${3:-}" >> "$RAWARGVLOG"\n  url="$2"; shift 2\n  case "$url" in https://*) url="${url#https://}"; url="${url#*@}";; esac\n  case "$url" in mirror.invalid/*) url="$SCRATCH/${url#mirror.invalid/}";; esac\n  printf "%%s " "$url" "$@" >> "$ARGVLOG"\n  printf "\\n" >> "$ARGVLOG"\n  exec "%s" push "$url" "$@"\nfi\n' "$GITREAL"
    printf 'exec "%s" "$@"\n' "$GITREAL"
  } > "$sdir/bin/git"
  chmod +x "$sdir/bin/git"
  local rc=0
  ( cd "${RUN_CWD:-$sdir/work}" && env PATH="$sdir/bin:$PATH" SCRATCH="$sdir" \
      ARGVLOG="$sdir/$label.argv" RAWARGVLOG="$sdir/$label.rawargv" \
      MIRROR_PUSH_PAIRS_FILE="$sdir/pairs.default.json" \
      "$@" bash "$SCRIPT" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
  printf '%s' "$rc" > "$sdir/$label.rc"
  cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
}

new_scratch() { # fresh remotes + 2-commit work repo + the DEFAULT delivered
  # file: DEV + PROXY_BACKUP full pairs (NO _BRANCH keys — the upstream
  # default law rides every leg) + the C12 GitHub twin (BRANCH=main, the
  # one default-override destination, D43), mirror.invalid synthetic urls.
  local sdir="$1"
  rm -rf "$sdir"; mkdir -p "$sdir/bin"
  git init -q --bare "$sdir/dev.git" >/dev/null 2>&1
  git init -q --bare "$sdir/backup.git" >/dev/null 2>&1
  git init -q --bare "$sdir/github.git" >/dev/null 2>&1
  git init -q "$sdir/work" >/dev/null 2>&1
  git -C "$sdir/work" config user.email test@example.invalid
  git -C "$sdir/work" config user.name test
  echo a > "$sdir/work/a.txt" && git -C "$sdir/work" add -A && git -C "$sdir/work" commit -qm a
  echo b > "$sdir/work/b.txt" && git -C "$sdir/work" add -A && git -C "$sdir/work" commit -qm b
  write_pairs "$sdir/pairs.default.json" \
    MIRROR_PUSH_DEV_TARGET 'https://mirror.invalid/dev.git' \
    MIRROR_PUSH_DEV_TOKEN 'tokdev' \
    MIRROR_PUSH_PROXY_BACKUP_TARGET 'https://mirror.invalid/backup.git' \
    MIRROR_PUSH_PROXY_BACKUP_TOKEN 'tokbackup' \
    MIRROR_PUSH_GITHUB_TARGET 'https://mirror.invalid/github.git' \
    MIRROR_PUSH_GITHUB_TOKEN 'tokgh' \
    MIRROR_PUSH_GITHUB_BRANCH 'main'
}

diverge() { # move <remote>'s upstream AHEAD of the work repo, non-force, so
  # the script's next plain push faces a refused non-fast-forward (D15).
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
    || { printf 'FAIL: p8: the create leg did not classify dest=dev result=ok — the pairs-file TARGET+TOKEN pair must drive the loop (D41) — see %s\n' "$sdir/x1.log" >&2; return 1; }
  [ "$(git --git-dir "$sdir/dev.git" rev-parse refs/heads/upstream)" = "$(git -C "$sdir/work" rev-parse HEAD)" ] \
    || { printf 'FAIL: p8: the create leg did not land HEAD on refs/heads/upstream (the no-_BRANCH default, D41 verbatim)\n' >&2; return 1; }
  if dest_lines "$sdir/x1.log" | grep -q 'proxy-backup'; then
    printf 'FAIL: p8: SELECT=dev still attempted proxy-backup (the subset arm is not a list)\n' >&2; return 1
  fi
  grep -qiE 'summary' "$sdir/x1.log" \
    || { printf 'FAIL: p8: no summary line — the audit grammar is per-leg lines + one summary (D23 survivor)\n' >&2; return 1; }

  # x2 up-to-date: the calm re-fire.
  run_mirror "$sdir" x2 SELECT=dev
  [ "$(cat "$sdir/x2.rc")" = 0 ] || { printf 'FAIL: p8: the up-to-date re-fire exited %s — the mirror already carrying the content is data, not failure (D18 calm green survives D41)\n' "$(cat "$sdir/x2.rc")" "$sdir/x2.log" >&2; return 1; }
  grep -q 'dest=dev result=up-to-date' "$sdir/x2.log" \
    || { printf 'FAIL: p8: the re-fire did not classify dest=dev result=up-to-date — see %s\n' "$sdir/x2.log" >&2; return 1; }

  # x3 divergence: the LOUD class, never force.
  diverge "$sdir" "$sdir/dev.git"
  local MARK_BEFORE; MARK_BEFORE=$(git --git-dir "$sdir/dev.git" rev-parse refs/heads/upstream)
  run_mirror "$sdir" x3 SELECT=dev
  local rc; rc=$(cat "$sdir/x3.rc")
  [ "$rc" != 0 ] || { printf 'FAIL: p8: a DIVERGED mirror push went green — the mirror silently stopped being a mirror (D15 posture survives D41)\n' >&2; return 1; }
  grep -q 'dest=dev result=refused' "$sdir/x3.log" \
    || { printf 'FAIL: p8: the divergence did not classify dest=dev result=refused — see %s\n' "$sdir/x3.log" >&2; return 1; }
  [ "$(git --git-dir "$sdir/dev.git" rev-parse refs/heads/upstream)" = "$MARK_BEFORE" ] \
    || { printf 'FAIL: p8: the refused leg MOVED the target — that is a force, whatever it is spelled\n' >&2; return 1; }
  if grep -qE -- '--force|(^| )-f( |$)' "$sdir/x3.argv"; then
    printf 'FAIL: p8: a force spelling reached the git argv\n' >&2; return 1
  fi

  # x4 aggregate: dev diverged, backup up-to-date — BOTH attempted, exit 1.
  ( cd "$sdir/work" && git push -q "$sdir/backup.git" HEAD:refs/heads/upstream ) || { printf 'FAIL: p8: harness could not seed the backup remote\n' >&2; return 1; }
  run_mirror "$sdir" x4 SELECT=all
  rc=$(cat "$sdir/x4.rc")
  [ "$rc" != 0 ] || { printf 'FAIL: p8: one refused leg stayed green — aggregate red is the D23 posture\n' >&2; return 1; }
  grep -q 'dest=dev result=refused' "$sdir/x4.log" || { printf 'FAIL: p8: x4 lost the refused leg line — see %s\n' "$sdir/x4.log" >&2; return 1; }
  grep -q 'dest=proxy-backup result=up-to-date' "$sdir/x4.log" \
    || { printf 'FAIL: p8: x4 never attempted proxy-backup after dev refused — the no-fail-fast teeth survive D41 (attempt-ALL, the backup IS the point of the leg)\n' >&2; return 1; }

  # x6 trim: ' proxy-backup ' selects the same single destination as bare.
  new_scratch "$sdir" \
    || { printf 'FAIL: p8: harness could not stage the scratch world (x6)\n' >&2; return 1; }
  run_mirror "$sdir" x6 "SELECT= proxy-backup "
  rc=$(cat "$sdir/x6.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the trimmed single-item list exited %s — see %s\n' "$rc" "$sdir/x6.log" >&2; return 1; }
  grep -q 'dest=proxy-backup result=ok' "$sdir/x6.log" \
    || { printf 'FAIL: p8: " proxy-backup " did not trim onto its destination (per-item trim is the owner sentence, D21 survivor) — see %s\n' "$sdir/x6.log" >&2; return 1; }
  if dest_lines "$sdir/x6.log" | grep -q 'dest=dev'; then
    printf 'FAIL: p8: the trimmed list also fired dev (trim must not widen)\n' >&2; return 1
  fi

  # x7 unknown: dropped WITH the announce, nothing pushed.
  run_mirror "$sdir" x7 SELECT=ghost
  rc=$(cat "$sdir/x7.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the all-unknown list exited %s — a typo selects nothing, it does not red the fan (D29c doctrine survives)\n' "$rc" >&2; return 1; }
  grep -q 'ghost' "$sdir/x7.log" \
    || { printf 'FAIL: p8: the unknown item was dropped SILENTLY — drop-announce is the never-silent law (D21)\n' >&2; return 1; }
  [ -z "$(dest_lines "$sdir/x7.log")" ] \
    || { printf 'FAIL: p8: the unknown-only list still ran a destination leg — see %s\n' "$sdir/x7.log" >&2; return 1; }

  # x11 metachar: SELECT='.*' is a literal item, never a pattern (set -f +
  # fixed-string compare). Run from an EMPTY cwd so no pathname expansion
  # can mask the item (belt on the script's own set -f, C10 review M-class).
  mkdir -p "$sdir/clean"
  RUN_CWD="$sdir/clean" run_mirror "$sdir" x11 "SELECT=.*"
  if [ -n "$(dest_lines "$sdir/x11.log")" ]; then
    printf 'FAIL: p8: SELECT=.* ATTEMPTED rows — the metachar widened past the fixed-string gate (AC7)\n' >&2; return 1
  fi
  rc=$(cat "$sdir/x11.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the metachar select item exited %s — announced, not fatal (D29c)\n' "$rc" >&2; return 1; }
  grep -qiE 'dropp|unknown' "$sdir/x11.log" \
    || { printf 'FAIL: p8: the .* item was dropped SILENTLY (D21)\n' >&2; return 1; }

  # x12 CR item (the C10-review M3 tooth REQUIRES itself on the replacement
  # fixture, D42(11)): a CR-terminated padded SELECT item trims onto its
  # destination and NOTHING is drop-announced.
  run_mirror "$sdir" x12 "SELECT=$(printf ' proxy-backup \r\n')"
  rc=$(cat "$sdir/x12.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: p8: the CR/padded SELECT item exited %s — see %s\n' "$rc" "$sdir/x12.log" >&2; return 1; }
  grep -qE 'dest=proxy-backup result=(ok|up-to-date)' "$sdir/x12.log" \
    || { printf 'FAIL: p8: " proxy-backup \\r\\n" did not trim onto its destination (AC7 CR tooth) — see %s\n' "$sdir/x12.log" >&2; return 1; }
  if grep -q 'dropping unknown destination' "$sdir/x12.log"; then
    printf 'FAIL: p8: the CR-terminated item was drop-announced — the CR must be consumed by the trim, not arrive as part of the name (D42(11))\n' >&2; return 1
  fi
  if dest_lines "$sdir/x12.log" | grep -q 'dest=dev'; then
    printf 'FAIL: p8: the CR item also fired dev (trim must not widen)\n' >&2; return 1
  fi

  # Never-echo sweep over every fixture's stdout/stderr: TOKEN values AND the
  # synthetic url text (the D40(5) withhold law survives D41 re-keyed; the
  # raw-argv files are harness observation, not script output).
  for v in tokdev tokbackup tokgh mirror.invalid; do
    if grep -q "$v" "$sdir"/*.log; then
      printf 'FAIL: p8: the value %s reached script output — token values and url text NEVER echo (D41 Task-1 law, the [26] masking doctrine)\n' "$v" >&2; return 1
    fi
  done
  rm -rf "$sdir"
  ok "p8: executed on scratch bare remotes through the git shim with jq-built PAIRS fixtures (full-key names, mirror.invalid synthetic urls) — create ok (HEAD lands upstream: the no-_BRANCH default law end-to-end) / up-to-date calm / divergence refused RED target-unmoved / aggregate one-refused still ATTEMPTS the other, exit 1 (D23 survivors) / trimmed list selects one / unknown announced zero legs / SELECT='.*' literal zero-attempt / CR item trims with NO drop-announce (M3 tooth) / never-echo sweep clean over all logs (tokens AND urls)"
}
leg_p8 || fail "p8: see the p8 detail above"

# --- n12: the unconfigured family — four GREEN fixtures + corrupt RED ----------
# D41(3)/D42(3)/(4) re-aimed by owner ruling 2026-12-04: env unset, env
# empty, file MISSING, `{}`, and a TOKEN-plus-empty-BRANCH residue file
# (TOKEN-only residue stays unconfigured; a NON-empty BRANCH would
# configure the fleet) each land the ONE column-0 warning naming BOTH key
# families + the notes path, exit 0, zero dest= lines, zero push attempts.
# Corrupt JSON is the RED sibling (path + class, never values).
leg_n12() {
  local sdir rc form
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n12.XXXXXX) \
    || { printf 'FAIL: n12: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: n12: harness could not stage the scratch world\n' >&2; return 1; }
  write_pairs "$sdir/pairs-empty.json"
  write_pairs "$sdir/pairs-notarget.json" MIRROR_PUSH_GHOST_TOKEN tokgh MIRROR_PUSH_GHOST_BRANCH ''
  write_pairs "$sdir/pairs-srconly.json" MIRROR_PUSH_GHOST_SOURCE upstream
  for form in unset empty missing emptymap notarget srconly; do
    rc=0
    case "$form" in
      unset)
        ( cd "$sdir/work" && env -u MIRROR_PUSH_PAIRS_FILE PATH="$sdir/bin:$PATH" SCRATCH="$sdir" \
            ARGVLOG="$sdir/n12-$form.argv" RAWARGVLOG="$sdir/n12-$form.rawargv" \
            bash "$SCRIPT" ) >"$sdir/n12-$form.log" 2>&1 || rc=$? ;;
      empty)
        run_mirror "$sdir" "n12-$form" MIRROR_PUSH_PAIRS_FILE= ;;
      missing)
        run_mirror "$sdir" "n12-$form" "MIRROR_PUSH_PAIRS_FILE=$sdir/does-not-exist.json" ;;
      emptymap)
        run_mirror "$sdir" "n12-$form" "MIRROR_PUSH_PAIRS_FILE=$sdir/pairs-empty.json" ;;
      notarget)
        run_mirror "$sdir" "n12-$form" "MIRROR_PUSH_PAIRS_FILE=$sdir/pairs-notarget.json" ;;
      srconly)
        run_mirror "$sdir" "n12-$form" "MIRROR_PUSH_PAIRS_FILE=$sdir/pairs-srconly.json" ;;
    esac
    [ "$rc" = 0 ] || { printf 'FAIL: n12: the %s fixture exited %s — fully-unconfigured is warn-GREEN, the designed state (D41(3): argocd unset-lane parity; the missing-file half is RULED here per D42(3), not argocd-red)\n' "$form" "$rc" >&2; cat "$sdir/n12-$form.log" >&2; return 1; }
    warns=$(grep -c '^::warning::' "$sdir/n12-$form.log" || true)
    [ "$warns" = 1 ] \
      || { printf 'FAIL: n12: the %s fixture emitted %s column-0 ::warning:: line(s), expected exactly ONE (D42(3): the byte-exact single kill line)\n' "$form" "$warns" >&2; return 1; }
    grep '^::warning::' "$sdir/n12-$form.log" | grep -q 'MIRROR_PUSH_' \
      || { printf 'FAIL: n12: the %s warning does not name the MIRROR_PUSH_*_TARGET family\n' "$form" >&2; return 1; }
    grep '^::warning::' "$sdir/n12-$form.log" | grep -q 'TARGET' \
      || { printf 'FAIL: n12: the %s warning omits the _TARGET family token\n' "$form" >&2; return 1; }
    grep '^::warning::' "$sdir/n12-$form.log" | grep -q 'BRANCH' \
      || { printf 'FAIL: n12: the %s warning omits the _BRANCH family token (owner ruling 2026-12-04: the kill line names both key families)\n' "$form" >&2; return 1; }
    grep '^::warning::' "$sdir/n12-$form.log" | grep -q 'mirror-push-config' \
      || { printf 'FAIL: n12: the %s warning lost the notes-runbook pointer (the operator must be pointed at the config home)\n' "$form" >&2; return 1; }
    if grep '^::warning::' "$sdir/n12-$form.log" | grep -qE 'MIRROR_PUSH_(TARGETS|TOKENS)([^A-Za-z0-9_]|$)'; then
      printf 'FAIL: n12: the %s warning still names the DEAD C10 joined-blob key (MIRROR_PUSH_TARGETS/TOKENS) — the fleet-blind kill line names the _TARGET key FAMILY, not the retired blobs (D42(9))\n' "$form" >&2; return 1
    fi
    if grep -q 'dest=' "$sdir/n12-$form.log"; then
      printf 'FAIL: n12: the %s fixture emitted dest= lines — with no delivered fleet there is nothing to audit (D42(3))\n' "$form" >&2; return 1
    fi
    if [ -s "$sdir/n12-$form.rawargv" ]; then
      printf 'FAIL: n12: the %s fixture pushed anyway\n' "$form" >&2; return 1
    fi
  done
  printf 'not json at all {' > "$sdir/pairs-corrupt.json"
  run_mirror "$sdir" "n12-corrupt" "MIRROR_PUSH_PAIRS_FILE=$sdir/pairs-corrupt.json"
  rc=$(cat "$sdir/n12-corrupt.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: n12: corrupt JSON exited %s, expected 2 — an engine surprise is config RED, never the warn lane (D42(3)(ii))\n' "$rc" >&2; cat "$sdir/n12-corrupt.log" >&2; return 1; }
  grep -q 'pairs-corrupt.json' "$sdir/n12-corrupt.log" \
    || { printf 'FAIL: n12: the corrupt-JSON red does not name the PATH (the operator must see WHICH file is unreadable) — see %s\n' "$sdir/n12-corrupt.log" >&2; return 1; }
  if grep -q 'dest=' "$sdir/n12-corrupt.log" || [ -s "$sdir/n12-corrupt.rawargv" ]; then
    printf 'FAIL: n12: the corrupt-JSON case still ran legs\n' >&2; return 1
  fi
  rm -rf "$sdir"
  ok "n12: unset/empty env, missing file, {}, a TOKEN-only/empty-BRANCH residue and a SOURCE-only residue (no BRANCH, no TARGET — no leg can exist, owner ruling 2026-12-06) each warn-GREEN with exactly ONE column-0 ::warning:: naming the MIRROR_PUSH_*_TARGET and MIRROR_PUSH_*_BRANCH families + the notes path, zero dest= lines, zero pushes; corrupt JSON is exit-2 RED naming the PATH (D41(3), D42(3): the unconfigured lane + the engine-surprise sibling; owner ruling 2026-12-04: TOKEN-only stays unconfigured, the kill line names both families)"
}
leg_n12 || fail "n12: see the n12 detail above"

# --- n13: half-pair RED, both directions, collected ONE message ----------------
# D41(2) re-aimed by owner ruling 2026-12-04 and widened again 2026-12-06: a
# configured fleet (any non-empty TARGET or BRANCH) with a broken segment is
# RED naming the SEGMENT — TARGET-without-TOKEN (owner: "Fail red") and
# TOKEN-without-a-TARGET-or-BRANCH (the half pair both ways), plus the
# empty-string==absent port (D42(4)). A BRANCH-only leg WITHOUT a TOKEN is
# NOT a violation any more (owner ruling 2026-12-06): it is the
# checkout-credential ship leg, valid config — the g3 no-token legs execute
# it green. A TOKEN-bearing BRANCH-only leg whose runner delivers no
# repository context stays RED (the ship-noenv fixture: the context is forced
# empty so the machine's own env cannot decide the leg). Multiple offenders
# land ONE category-sorted aggregate (argocd's collect-all: first-error-
# raise hides half a broken fleet).
leg_n13() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n13.XXXXXX) \
    || { printf 'FAIL: n13: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: n13: harness could not stage the scratch world\n' >&2; return 1; }
  # The anchor segment (DEV full pair) keeps every fixture CONFIGURED.
  write_pairs "$sdir/lonet.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_LONE_TARGET https://mirror.invalid/lone.git
  write_pairs "$sdir/tonly.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_GHOST_TOKEN tokgh
  write_pairs "$sdir/emptytok.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_BROKEN_TARGET https://mirror.invalid/broken.git MIRROR_PUSH_BROKEN_TOKEN ''
  write_pairs "$sdir/multi.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_LONE_TARGET https://mirror.invalid/lone.git \
    MIRROR_PUSH_GHOST_TOKEN tokgh \
    MIRROR_PUSH_SRCX2_TOKEN tokx2 MIRROR_PUSH_SRCX2_SOURCE upstream
  for case in lonet tonly emptytok; do
    run_mirror "$sdir" "n13-$case" "MIRROR_PUSH_PAIRS_FILE=$sdir/$case.json"
    rc=$(cat "$sdir/n13-$case.rc")
    [ "$rc" = 2 ] || { printf 'FAIL: n13: the %s half-pair fixture exited %s — a configured fleet with a broken segment is config RED exit 2 (D41(2): the C10 warn-green half is DEAD)\n' "$case" "$rc" >&2; cat "$sdir/n13-$case.log" >&2; return 1; }
    local seg
    case "$case" in
      lonet) seg=lone ;; tonly) seg=ghost ;; emptytok) seg=broken ;;
    esac
    grep -q "$seg" "$sdir/n13-$case.log" \
      || { printf 'FAIL: n13: the %s red does not name the offending SEGMENT %s (the operator must see WHICH destination is misconfigured)\n' "$case" "$seg" >&2; return 1; }
    if grep -q 'dest=' "$sdir/n13-$case.log" || [ -s "$sdir/n13-$case.rawargv" ]; then
      printf 'FAIL: n13: the %s fixture still ran push legs — validation gates the whole fleet (the healthy dev segment does NOT push while a sibling is half-configured: config errors are loud, D42(3)(iv))\n' "$case" >&2; return 1
    fi
  done
  run_mirror "$sdir" n13-multi "MIRROR_PUSH_PAIRS_FILE=$sdir/multi.json"
  rc=$(cat "$sdir/n13-multi.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: n13: the multi-offender fixture exited %s\n' "$rc" >&2; return 1; }
  for seg in lone ghost srcx2; do
    grep -q "$seg" "$sdir/n13-multi.log" \
      || { printf 'FAIL: n13: the aggregate red omits offender %s — collect-ALL, first-error-raise hides half a broken fleet (argocd stance, D42(3)(iv))\n' "$seg" >&2; return 1; }
  done
  offenders=$(grep -Ec 'lone|ghost|srcx2' "$sdir/n13-multi.log" || true)
  [ "$offenders" -le 2 ] \
    || { printf 'FAIL: n13: offenders scatter over %s lines — the violations land in ONE category-sorted message (D42(3)(iv): ONE aggregate RED, not per-segment spam)\n' "$offenders" >&2; return 1; }
  # A BRANCH-only leg WITH a TOKEN IS valid config, but only where the
  # runner can deliver the repository context the composed URL needs — the
  # context is forced empty here so the test host's own env never decides
  # this leg, and the RED must name the leg with zero pushes run. (The
  # TOKEN-less same-shape needs no context at all: the g3 no-token legs.)
  write_pairs "$sdir/ship-noenv.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_SHIP_TOKEN tokship MIRROR_PUSH_SHIP_BRANCH ship-main
  run_mirror "$sdir" n13-shipnoenv "MIRROR_PUSH_PAIRS_FILE=$sdir/ship-noenv.json" \
    GITHUB_SERVER_URL= GITHUB_REPOSITORY= FORGEJO_SERVER_URL= FORGEJO_REPOSITORY=
  rc=$(cat "$sdir/n13-shipnoenv.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: n13: the BRANCH-only leg without repository context exited %s — a leg that can never compose is config RED before any push (owner ruling 2026-12-04)\n' "$rc" >&2; cat "$sdir/n13-shipnoenv.log" >&2; return 1; }
  grep -q 'ship' "$sdir/n13-shipnoenv.log" \
    || { printf 'FAIL: n13: the no-context red does not name the ship segment\n' >&2; return 1; }
  if grep -q 'dest=' "$sdir/n13-shipnoenv.log" || [ -s "$sdir/n13-shipnoenv.rawargv" ]; then
    printf 'FAIL: n13: the no-context fixture still ran push legs — validation gates the whole fleet\n' >&2; return 1
  fi
  rm -rf "$sdir"
  ok "n13: TARGET-without-TOKEN, TOKEN-without-a-TARGET-or-BRANCH and empty-TOKEN-under-TARGET each config-RED exit 2 naming the segment with ZERO legs run (D41(2) both directions + D42(4) empty==absent); the TOKEN-bearing BRANCH-only leg of a context-less runner names itself RED the same way (the composed URL needs the context — a TOKEN-less BRANCH-only leg needs none and is valid, owner ruling 2026-12-06, g3 executes it); a three-offender fleet lands ONE aggregate naming ALL offenders (argocd collect-all stance)"
}
leg_n13 || fail "n13: see the n13 detail above"

# --- n18: SOURCE placement + grammar matrix EXECUTED (owner rulings 2026-12-06/07) --
# SOURCE is the ship source of a SAME-REPO leg (ref-form TARGET or the
# alias BRANCH): never on an external leg, never without a destination,
# never equal to the destination branch, and DNS-shaped
# (lowercase alnum runs joined by single hyphens). Every violation lands
# the config RED exit 2 through the ONE aggregate naming the SEGMENT
# (collect-all, n13's stance), validation gates the fleet (zero legs run),
# and no message echoes the SOURCE value. The runner context is faked
# present so the BRANCH-only fixtures name ONLY their SOURCE violation.
leg_n18() {
  local sdir
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n18.XXXXXX) \
    || { printf 'FAIL: n18: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: n18: harness could not stage the scratch world\n' >&2; return 1; }
  bad_case() { # bad_case <label> <segment-word> <needle> KEY VALUE [KEY VALUE ...]
    local label="$1" seg="$2" needle="$3"; shift 3
    write_pairs "$sdir/$label.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev "$@"
    run_mirror "$sdir" "$label" "MIRROR_PUSH_PAIRS_FILE=$sdir/$label.json" \
      GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=fake/repo.git
    local rc; rc=$(cat "$sdir/$label.rc")
    [ "$rc" = 2 ] || { printf 'FAIL: n18: the %s SOURCE fixture exited %s, expected 2 — SOURCE violations are config RED (owner ruling 2026-12-06)\n' "$label" "$rc" >&2; cat "$sdir/$label.log" >&2; return 1; }
    grep -q "$seg" "$sdir/$label.log" \
      || { printf 'FAIL: n18: the %s red does not name the offender segment %s — see %s\n' "$label" "$seg" "$sdir/$label.log" >&2; return 1; }
    grep -q "$needle" "$sdir/$label.log" \
      || { printf 'FAIL: n18: the %s red does not name the class %s — see %s\n' "$label" "$needle" "$sdir/$label.log" >&2; return 1; }
    if grep -q 'dest=' "$sdir/$label.log" || [ -s "$sdir/$label.rawargv" ]; then
      printf 'FAIL: n18: the %s fixture still ran push legs — validation gates the whole fleet\n' "$label" >&2; return 1
    fi
  }
  bad_case tgtboth srcx 'SOURCE with an external TARGET' MIRROR_PUSH_SRCX_TARGET https://mirror.invalid/x.git MIRROR_PUSH_SRCX_TOKEN tokx MIRROR_PUSH_SRCX_SOURCE upstream || { rm -rf "$sdir"; return 1; }
  bad_case tgtbr srcy 'SOURCE with an external TARGET' MIRROR_PUSH_SRCY_TARGET https://mirror.invalid/y.git MIRROR_PUSH_SRCY_TOKEN toky MIRROR_PUSH_SRCY_BRANCH main MIRROR_PUSH_SRCY_SOURCE upstream || { rm -rf "$sdir"; return 1; }
  bad_case nobr srcz 'SOURCE without a destination' MIRROR_PUSH_SRCZ_TOKEN tokz MIRROR_PUSH_SRCZ_SOURCE upstream || { rm -rf "$sdir"; return 1; }
  bad_case sameq srcm 'SOURCE equals the destination branch' MIRROR_PUSH_SRCM_TOKEN tokm MIRROR_PUSH_SRCM_BRANCH main MIRROR_PUSH_SRCM_SOURCE main || { rm -rf "$sdir"; return 1; }
  bad_case eqtgt 'srcy2' 'SOURCE equals the destination branch' MIRROR_PUSH_SRCY2_TARGET ship MIRROR_PUSH_SRCY2_TOKEN toky2 MIRROR_PUSH_SRCY2_SOURCE ship || { rm -rf "$sdir"; return 1; }
  bad_case bconf srcz2 'BRANCH with a same-repo TARGET' MIRROR_PUSH_SRCZ2_TARGET refs/heads/main MIRROR_PUSH_SRCZ2_TOKEN tokz2 MIRROR_PUSH_SRCZ2_BRANCH other || { rm -rf "$sdir"; return 1; }
  bad_case gram1 srcu 'DNS-shaped' MIRROR_PUSH_SRCU_TOKEN toku MIRROR_PUSH_SRCU_BRANCH ship MIRROR_PUSH_SRCU_SOURCE Bad_Name || { rm -rf "$sdir"; return 1; }
  bad_case gram2 srcv 'DNS-shaped' MIRROR_PUSH_SRCV_TOKEN tokv MIRROR_PUSH_SRCV_BRANCH ship MIRROR_PUSH_SRCV_SOURCE "up stream" || { rm -rf "$sdir"; return 1; }
  # collect-all: two offenders, ONE aggregate naming both.
  write_pairs "$sdir/multi.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_SRCW_TOKEN tokw MIRROR_PUSH_SRCW_BRANCH main MIRROR_PUSH_SRCW_SOURCE main \
    MIRROR_PUSH_SRCX2_TOKEN tokx2 MIRROR_PUSH_SRCX2_SOURCE upstream
  run_mirror "$sdir" n18-multi "MIRROR_PUSH_PAIRS_FILE=$sdir/multi.json" \
    GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=fake/repo.git
  rc=$(cat "$sdir/n18-multi.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: n18: the two-offender SOURCE fleet exited %s\n' "$rc" >&2; return 1; }
  grep -q 'srcw' "$sdir/n18-multi.log" || { printf 'FAIL: n18: the aggregate omits the SOURCE-equals-BRANCH offender\n' >&2; return 1; }
  grep -q 'srcx2' "$sdir/n18-multi.log" || { printf 'FAIL: n18: the aggregate omits the SOURCE-without-BRANCH offender (collect-all, D42(3)(iv))\n' >&2; return 1; }
  offenders=$(grep -Ec 'srcw|srcx2' "$sdir/n18-multi.log" || true)
  [ "$offenders" -le 2 ] \
    || { printf 'FAIL: n18: offenders scatter over %s lines — ONE category-sorted aggregate (D42(3)(iv))\n' "$offenders" >&2; return 1; }
  # The grammar is DNS-LABEL shaped on purpose: a hyphenated source is
  # VALID config (the executed ship proof rides it in g3, not here).
  rm -rf "$sdir"
  ok "n18: SOURCE-with-external-TARGET (with and without BRANCH), SOURCE-without-a-destination, SOURCE-equals-the-destination-branch on BOTH same-repo spellings (alias BRANCH and ref-form TARGET short form), BRANCH-beside-a-same-repo-TARGET, and two grammar breaks (uppercase/underscore run, whitespace) each config-RED exit 2 naming the segment AND the class, zero legs run, in the faked-context configured fleet; a two-offender fleet lands ONE aggregate naming both (collect-all parity with n13)"
}
leg_n18 || fail "n18: see the n18 detail above"

# --- n19: the TARGET two-form grammar EXECUTED (owner ruling 2026-12-07) -----------
# "just use _TARGET": a value with :// is the external URL (D41 law
# unchanged, n16 owns its value classes); a scheme-less refs/heads/<branch>
# ref or DNS-safe branch name is the same-repo destination; anything else
# is ambiguous and RED — the parser never guesses host-vs-ref. RED cases run
# against the anchor pair (configured fleet, faked context) expecting exit 2
# naming the segment + class with ZERO legs. GREEN cases prove config
# ACCEPTANCE: no TOKEN means the checkout lane, and the scratch work repo has
# no origin remote — the leg is attempted and refuses at runtime (rc 1,
# dest= line), which is exactly "parsed and fleet-added", never rc 2.
leg_n19() {
  local sdir
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n19.XXXXXX) \
    || { printf 'FAIL: n19: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: n19: harness could not stage the scratch world\n' >&2; return 1; }
  red_case() { # red_case <label> <segment> <needle> KEY VALUE [KEY VALUE...]
    local label="$1" seg="$2" needle="$3"; shift 3
    write_pairs "$sdir/$label.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev "$@"
    run_mirror "$sdir" "$label" "MIRROR_PUSH_PAIRS_FILE=$sdir/$label.json" \
      GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=fake/repo.git
    local rc; rc=$(cat "$sdir/$label.rc")
    [ "$rc" = 2 ] || { printf 'FAIL: n19: the %s TARGET fixture exited %s, expected 2 — config RED (owner ruling 2026-12-07)\n' "$label" "$rc" >&2; cat "$sdir/$label.log" >&2; return 1; }
    grep -q "$seg" "$sdir/$label.log" \
      || { printf 'FAIL: n19: the %s red does not name the segment %s — see %s\n' "$label" "$seg" "$sdir/$label.log" >&2; return 1; }
    grep -q "$needle" "$sdir/$label.log" \
      || { printf 'FAIL: n19: the %s red does not name the class %s — see %s\n' "$label" "$needle" "$sdir/$label.log" >&2; return 1; }
    if grep -q 'dest=' "$sdir/$label.log" || [ -s "$sdir/$label.rawargv" ]; then
      printf 'FAIL: n19: the %s fixture still ran legs — validation gates the fleet\n' "$label" >&2; return 1
    fi
  }
  red_case reftag t1 'not a refs/heads/<branch> ref' MIRROR_PUSH_T1_TARGET refs/tags/v1 MIRROR_PUSH_T1_TOKEN tokt1 || { rm -rf "$sdir"; return 1; }
  red_case refempty t2 'not a refs/heads/<branch> ref' MIRROR_PUSH_T2_TARGET 'refs/heads/' MIRROR_PUSH_T2_TOKEN tok2 || { rm -rf "$sdir"; return 1; }
  red_case refslash t3 'not a refs/heads/<branch> ref' MIRROR_PUSH_T3_TARGET 'refs/heads/a//b' MIRROR_PUSH_T3_TOKEN tok3 || { rm -rf "$sdir"; return 1; }
  red_case refdotdot t4 'not a refs/heads/<branch> ref' MIRROR_PUSH_T4_TARGET 'refs/heads/x..y' MIRROR_PUSH_T4_TOKEN tok4 || { rm -rf "$sdir"; return 1; }
  red_case reflock t5 'not a refs/heads/<branch> ref' MIRROR_PUSH_T5_TARGET 'refs/heads/a.lock' MIRROR_PUSH_T5_TOKEN tok5 || { rm -rf "$sdir"; return 1; }
  red_case hostrepo t6 'TARGET is ambiguous' MIRROR_PUSH_T6_TARGET 'host/repo' MIRROR_PUSH_T6_TOKEN tok6 || { rm -rf "$sdir"; return 1; }
  red_case fqdnrepo t7 'TARGET is ambiguous' MIRROR_PUSH_T7_TARGET 'example.com/x' MIRROR_PUSH_T7_TOKEN tok7 || { rm -rf "$sdir"; return 1; }
  red_case fqdn t8 'TARGET is ambiguous' MIRROR_PUSH_T8_TARGET 'example.com' MIRROR_PUSH_T8_TOKEN tok8 || { rm -rf "$sdir"; return 1; }
  red_case upper t9 'TARGET is ambiguous' MIRROR_PUSH_T9_TARGET 'Main' MIRROR_PUSH_T9_TOKEN tok9 || { rm -rf "$sdir"; return 1; }
  red_case under t10 'TARGET is ambiguous' MIRROR_PUSH_T10_TARGET 'under_score' MIRROR_PUSH_T10_TOKEN tok10 || { rm -rf "$sdir"; return 1; }
  red_case spaced t11 'TARGET is ambiguous' MIRROR_PUSH_T11_TARGET 'a b' MIRROR_PUSH_T11_TOKEN tok11 || { rm -rf "$sdir"; return 1; }
  # GREEN parses: the three same-repo spellings reach the fleet and attempt
  # a leg (rc != 2). No TOKEN, no origin remote in this scratch world: the
  # checkout lane runs and refuses at the push, which is config-accepted.
  green_case() { # green_case <label> <segment> TARGETVALUE
    local label="$1" seg="$2" tv="$3"
    write_pairs "$sdir/$label.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
      "MIRROR_PUSH_${seg^^}_TARGET" "$tv"
    run_mirror "$sdir" "$label" "MIRROR_PUSH_PAIRS_FILE=$sdir/$label.json" \
      GITHUB_SERVER_URL= GITHUB_REPOSITORY= FORGEJO_SERVER_URL= FORGEJO_REPOSITORY=
    local rc; rc=$(cat "$sdir/$label.rc")
    [ "$rc" != 2 ] || { printf 'FAIL: n19: the %s same-repo TARGET %s was config-REJECTED — see %s\n' "$label" "$tv" "$sdir/$label.log" >&2; return 1; }
    grep -q "dest=$2 result=refused credential=checkout" "$sdir/$label.log" \
      || { printf 'FAIL: n19: the %s leg did not reach the fleet as a credential=checkout attempt (rc=%s) — see %s\n' "$label" "$rc" "$sdir/$label.log" >&2; return 1; }
  }
  green_case gshort short main || { rm -rf "$sdir"; return 1; }
  green_case gfull full refs/heads/main || { rm -rf "$sdir"; return 1; }
  green_case gfeat feat refs/heads/feature/x || { rm -rf "$sdir"; return 1; }
  rm -rf "$sdir"
  ok "n19: the TARGET two-form grammar EXECUTED at the config seam — refs/tags, empty tail, //, .., .lock each RED naming the ref class; bare host/repo, FQDN-with-path, bare FQDN, uppercase and underscore names each RED with the ambiguity class (no host-vs-ref guess, zero legs run); the three same-repo spellings (DNS short label, refs/heads/<branch>, slashed feature ref) parse, join the fleet and attempt as credential=checkout legs (rc!=2 with a refused push where the scratch has no origin)"
}
leg_n19 || fail "n19: see the n19 detail above"

# --- n14: the branch law EXECUTED (default upstream + override + whitespace) ----
leg_n14() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n14.XXXXXX) \
    || { printf 'FAIL: n14: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: n14: harness could not stage the scratch world\n' >&2; return 1; }
  # A: no _BRANCH key at all -> the refspec lands upstream (D41 verbatim).
  run_mirror "$sdir" n14a SELECT=dev
  rc=$(cat "$sdir/n14a.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: n14: the branch-default run exited %s — see %s\n' "$rc" "$sdir/n14a.log" >&2; return 1; }
  grep -q 'HEAD:refs/heads/upstream' "$sdir/n14a.rawargv" \
    || { printf 'FAIL: n14: the raw push argv does not carry HEAD:refs/heads/upstream — an absent _BRANCH MUST default upstream, silently (D41: "upstream being the default if not set") — see %s\n' "$(cat "$sdir/n14a.rawargv" 2>/dev/null | head -1)" >&2; return 1; }
  # B: _BRANCH present -> that branch.
  write_pairs "$sdir/branchy.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_DEV_BRANCH sideb
  run_mirror "$sdir" n14b SELECT=dev "MIRROR_PUSH_PAIRS_FILE=$sdir/branchy.json"
  rc=$(cat "$sdir/n14b.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: n14: the branch-override run exited %s — see %s\n' "$rc" "$sdir/n14b.log" >&2; return 1; }
  grep -q 'HEAD:refs/heads/sideb' "$sdir/n14b.rawargv" \
    || { printf 'FAIL: n14: the _BRANCH value did not reach the refspec (argv shows %s) — AC6\n' "$(cat "$sdir/n14b.rawargv" 2>/dev/null | head -1)" >&2; return 1; }
  git --git-dir "$sdir/dev.git" rev-parse refs/heads/sideb >/dev/null 2>&1 \
    || { printf 'FAIL: n14: sideb never landed on the remote\n' >&2; return 1; }
  # C: whitespace BRANCH (in an otherwise configured fleet) -> red.
  write_pairs "$sdir/ws.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_WS_TARGET https://mirror.invalid/ws.git MIRROR_PUSH_WS_TOKEN tokws MIRROR_PUSH_WS_BRANCH 'two words'
  run_mirror "$sdir" n14c SELECT=all "MIRROR_PUSH_PAIRS_FILE=$sdir/ws.json"
  rc=$(cat "$sdir/n14c.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: n14: the whitespace-BRANCH fleet exited %s — branch values with whitespace break argv integrity: config RED (D42(5))\n' "$rc" >&2; return 1; }
  if grep -q 'dest=' "$sdir/n14c.log"; then
    printf 'FAIL: n14: the whitespace branch still ran legs — validation gates the fleet\n' >&2; return 1
  fi
  rm -rf "$sdir"
  ok "n14: no _BRANCH pushes HEAD:refs/heads/upstream (the D41 default law EXECUTED on the argv), _BRANCH=sideb lands sideb, a whitespace BRANCH config-REDs the fleet (D42(5) argv integrity)"
}
leg_n14 || fail "n14: see the n14 detail above"

# --- n15: the segment law EXECUTED end-to-end (PROXY_BACKUP -> proxy-backup) ---
leg_n15() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n15.XXXXXX) \
    || { printf 'FAIL: n15: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: n15: harness could not stage the scratch world\n' >&2; return 1; }
  run_mirror "$sdir" n15 SELECT=proxy-backup
  rc=$(cat "$sdir/n15.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: n15: the PROXY_BACKUP segment run exited %s — see %s\n' "$rc" "$sdir/n15.log" >&2; return 1; }
  grep -q 'dest=proxy-backup result=ok' "$sdir/n15.log" \
    || { printf 'FAIL: n15: the audit line is not dest=proxy-backup — the upper-snake key segment must map through tr A-Z_ to the lowercased hyphenated display name (D41(1), the argocd law), audit-side — see %s\n' "$sdir/n15.log" >&2; return 1; }
  grep -q 'x-access-token:tokbackup@mirror.invalid/backup.git' "$sdir/n15.rawargv" \
    || { printf 'FAIL: n15: the push argv does not carry the _TARGET value under the mapped segment — D41(1) end-to-end (selector keys -> segment law -> composition)\n' >&2; return 1; }
  rm -rf "$sdir"
  ok "n15: MIRROR_PUSH_PROXY_BACKUP_* keys surface as dest=proxy-backup AND push the _TARGET url through the composition — the segment mapping executed end-to-end (D41(1))"
}
leg_n15 || fail "n15: see the n15 detail above"

# --- n16: malformed VALUES red with the url text un-echoed (canaries) ----------
# D41(4)/D42(5)/C13: TARGET must start https:// and reject @, ? and whitespace
# (the argocd URL law — the composition injects credentials after the scheme;
# a pasted stray space otherwise dies in curl with an illegible scrubbed
# audit line); malformed SEGMENT KEYS red naming the RAW KEYS (keys are
# name-shaped, echo-safe).
leg_n16() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n16.XXXXXX) \
    || { printf 'FAIL: n16: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: n16: harness could not stage the scratch world\n' >&2; return 1; }
  bad_case() { # bad_case <label> <segment-word> KEY VALUE [KEY VALUE ...]
    local label="$1" seg="$2"; shift 2
    write_pairs "$sdir/$label.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev "$@"
    run_mirror "$sdir" "$label" "MIRROR_PUSH_PAIRS_FILE=$sdir/$label.json"
    local rc; rc=$(cat "$sdir/$label.rc")
    [ "$rc" = 2 ] || { printf 'FAIL: n16: the %s fixture exited %s, expected 2 — malformed VALUES are config RED in a configured fleet (D41(4))\n' "$label" "$rc" >&2; cat "$sdir/$label.log" >&2; return 1; }
    grep -q "$seg" "$sdir/$label.log" \
      || { printf 'FAIL: n16: the %s red does not name the offender (%s)\n' "$label" "$seg" >&2; return 1; }
    if grep -q 'CANARY\|dest=' "$sdir/$label.log" || [ -s "$sdir/$label.rawargv" ]; then
      printf 'FAIL: n16: the %s fixture echoed url text or ran legs — the canary must stay withheld and validation gates the fleet (D42(5))\n' "$label" >&2; return 1
    fi
  }
  bad_case http dev MIRROR_PUSH_DEV2_TARGET 'http://CANARYH.invalid/x.git' MIRROR_PUSH_DEV2_TOKEN tokc || { rm -rf "$sdir"; return 1; }
  bad_case ssh dev MIRROR_PUSH_DEV2_TARGET 'ssh://git@CANARYS.invalid/x.git' MIRROR_PUSH_DEV2_TOKEN tokc || { rm -rf "$sdir"; return 1; }
  bad_case at dev MIRROR_PUSH_DEV2_TARGET 'https://CANARYA.invalid/@x.git' MIRROR_PUSH_DEV2_TOKEN tokc || { rm -rf "$sdir"; return 1; }
  bad_case qm dev MIRROR_PUSH_DEV2_TARGET 'https://CANARYQ.invalid/x.git?t=1' MIRROR_PUSH_DEV2_TOKEN tokc || { rm -rf "$sdir"; return 1; }
  bad_case rawkey 'BAD\.KEY' MIRROR_PUSH_BAD.KEY_TARGET 'https://CANARYK.invalid/x.git' MIRROR_PUSH_BAD.KEY_TOKEN tokc || { rm -rf "$sdir"; return 1; }
  bad_case wspace dev2 MIRROR_PUSH_DEV2_TARGET 'https://CANARYW.invalid/x.git ' MIRROR_PUSH_DEV2_TOKEN tokc || { rm -rf "$sdir"; return 1; }
  grep -q 'contains whitespace' "$sdir/wspace.log" \
    || { printf 'FAIL: n16: the wspace red does not name the whitespace class — the C13 TARGET value law\n' >&2; rm -rf "$sdir"; return 1; }
  if grep -qF 'destination "dev"' "$sdir/wspace.log"; then
    printf 'FAIL: n16: the wspace aggregate flagged the healthy dev pair too — collect-all names only the offender (C13)\n' >&2; rm -rf "$sdir"; return 1
  fi
  rm -rf "$sdir"
  ok "n16: http://, ssh://, embedded @, ? and trailing-whitespace TARGET values each config-RED naming the segment with the CANARY url text withheld and zero legs run, and a malformed segment KEY reds naming the RAW key (keys are echo-safe, values never are — D42(3)(iii)/(5); C13: the whitespace TARGET reds naming the whitespace class with the aggregate naming only the offender)"
}
leg_n16 || fail "n16: see the n16 detail above"

# --- n17: the list-arm paired projection EXECUTED over the shipped block --------
# The a9 method: extract the push-step run body, stage it under a fake
# RUNNER_TEMP with a delivered mirror-pairs.json, run the SHIPPED gating
# against a recorder stub in place of mirror-push.sh. Teeth: a kept segment
# moves ALL its sides together (the projection is what keeps the script
# validator from self-destructing the fan, D42(5): a half-projected file IS
# the half-pair red), the delivered file is never rewritten, scratch lands at
# 0600, unknown items drop announced, all-invalid invokes NOTHING.
leg_n17() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-n17.XXXXXX) \
    || { printf 'FAIL: n17: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/repo/scripts" "$sdir/tmp"
  write_pairs "$sdir/tmp/mirror-pairs.json" \
    MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git \
    MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_DEV_BRANCH mainline \
    MIRROR_PUSH_PROXY_BACKUP_TARGET https://mirror.invalid/backup.git \
    MIRROR_PUSH_PROXY_BACKUP_TOKEN tokbackup
  cp "$sdir/tmp/mirror-pairs.json" "$sdir/delivered.pristine"
  if ! python3 - "$WF" "$sdir/block.sh" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = ((jobs.get('push-mirrors') or {}).get('steps')) or []
cands = [str(s.get('run', '')) for s in steps
         if isinstance(s, dict) and any('mirror-push.sh' in ln and not ln.lstrip().startswith('#')
                                        for ln in str(s.get('run', '')).splitlines())]
if len(cands) != 1:
    print(f'FAIL: n17: {len(cands)} run bodies invoke mirror-push.sh — the executed battery needs exactly the fan step (the a9 block-extraction method)', file=sys.stderr)
    sys.exit(1)
body = cands[0]
body = re.sub(r'\$\{\{[^}]*inputs\.select[^}]*\}\}', '@SEL@', body)
body = re.sub(r'\$\{\{[^}]*\}\}', '', body)
if '${{' in body:
    print('FAIL: n17: staging left an unresolved interpolation in the run body', file=sys.stderr)
    sys.exit(1)
open(sys.argv[2], 'w').write(body)
PY
  then
    rm -rf "$sdir"; return 1
  fi
  cat > "$sdir/repo/scripts/mirror-push.sh" <<'STUB'
#!/usr/bin/env bash
printf 'pf=%s\nargs=%s\n' "${MIRROR_PUSH_PAIRS_FILE:-UNSET}" "$*" >> "$RECORDER"
exit 0
STUB
  chmod 755 "$sdir/repo/scripts/mirror-push.sh"
  run_n17() { # run_n17 <label> <SEL value>
    local label="$1" sel="$2"
    : > "$sdir/$label.rec"
    sed "s|@SEL@|$sel|g" "$sdir/block.sh" > "$sdir/$label.sh"
    local rc=0
    ( cd "$sdir/repo" && env RECORDER="$sdir/$label.rec" \
        MIRROR_PUSH_PAIRS_FILE="$sdir/tmp/mirror-pairs.json" \
        RUNNER_TEMP="$sdir/tmp" TMPDIR="$sdir/tmp" \
        bash "$sdir/$label.sh" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
    printf '%s' "$rc" > "$sdir/$label.rc"
    cat "$sdir/$label.out" "$sdir/$label.err" > "$sdir/$label.log"
  }
  # blank: the delivered file, one bare invocation.
  run_n17 blank ''
  [ "$(cat "$sdir/blank.rc")" = 0 ] || { printf 'FAIL: n17: the blank arm exited %s — see %s\n' "$(cat "$sdir/blank.rc")" "$sdir/blank.log" >&2; return 1; }
  [ "$(grep -c '^pf=' "$sdir/blank.rec")" = 1 ] \
    || { printf 'FAIL: n17: the blank arm did not invoke mirror-push.sh exactly once (recorder: %s)\n' "$(cat "$sdir/blank.rec" 2>/dev/null | head -3)" >&2; return 1; }
  [ "$(sed -n 's/^pf=//p' "$sdir/blank.rec" | head -1)" = "$sdir/tmp/mirror-pairs.json" ] \
    || { printf 'FAIL: n17: the blank arm did not drive the DELIVERED file (AC3: the case arm invokes the filter output directly)\n' >&2; return 1; }
  # list: the paired projection — every DEV key moves together.
  run_n17 dev 'dev'
  [ "$(cat "$sdir/dev.rc")" = 0 ] || { printf 'FAIL: n17: the dev list arm exited %s — see %s\n' "$(cat "$sdir/dev.rc")" "$sdir/dev.log" >&2; return 1; }
  [ "$(grep -c '^pf=' "$sdir/dev.rec")" = 1 ] \
    || { printf 'FAIL: n17: the list arm invoked the script %s time(s), expected once\n' "$(grep -c '^pf=' "$sdir/dev.rec")" >&2; return 1; }
  local pf; pf=$(sed -n 's/^pf=//p' "$sdir/dev.rec" | head -1)
  [ -f "$pf" ] || { printf 'FAIL: n17: the projected pairs file %s does not exist\n' "$pf" >&2; return 1; }
  if [ "$pf" = "$sdir/tmp/mirror-pairs.json" ]; then
    printf 'FAIL: n17: the list arm drove the DELIVERED file — the projection must write scratch and override MIRROR_PUSH_PAIRS_FILE (never the filter file)\n' >&2; return 1
  fi
  case "$pf" in
    "$sdir"/*) ;;
    *) printf 'FAIL: n17: the scratch projection escaped the RUNNER_TEMP tree (%s)\n' "$pf" >&2; return 1 ;;
  esac
  local dkeys pkeys
  dkeys=$(jq -r 'keys[]' "$sdir/tmp/mirror-pairs.json" | grep -c '^MIRROR_PUSH_DEV_')
  pkeys=$(jq -r 'keys[]' "$pf" | grep -c '^MIRROR_PUSH_DEV_')
  [ "$dkeys" = "$pkeys" ] && [ "$pkeys" = 3 ] \
    || { printf 'FAIL: n17: the projection kept %s of %s DEV keys — PAIRED means every side of a kept segment moves together (D42(5)/D41(5): a half projection IS the half-pair red the validator would fire on — the projection is load-bearing)\n' "$pkeys" "$dkeys" >&2; return 1; }
  local others; others=$(jq -r 'keys[]' "$pf" | grep -vc '^MIRROR_PUSH_DEV_' || true)
  [ "$others" = 0 ] || { printf 'FAIL: n17: the projection leaked %s foreign keys\n' "$others" >&2; return 1; }
  local pmode; pmode=$(stat -c '%a' "$pf")
  [ "$pmode" = 600 ] || { printf 'FAIL: n17: the projected file mode is %s, expected 600 (the same floor the filter pins, D41(5))\n' "$pmode" >&2; return 1; }
  cmp -s "$sdir/tmp/mirror-pairs.json" "$sdir/delivered.pristine" \
    || { printf 'FAIL: n17: the delivered pairs file was MUTATED by the list arm — the projection lives in scratch only (the a9 scratch-home law)\n' >&2; return 1; }
  # two names + one unknown: both kept, ghost announced, delivered intact.
  run_n17 mixed ' dev ,ghost'
  [ "$(cat "$sdir/mixed.rc")" = 0 ] || { printf 'FAIL: n17: the mixed list exited %s — see %s\n' "$(cat "$sdir/mixed.rc")" "$sdir/mixed.log" >&2; return 1; }
  grep -q 'ghost' "$sdir/mixed.log" \
    || { printf 'FAIL: n17: the unknown item went unannounced (the never-silent law)\n' >&2; return 1; }
  pf=$(sed -n 's/^pf=//p' "$sdir/mixed.rec" | head -1)
  [ "$(jq -r 'keys | length' "$pf" 2>/dev/null)" = 3 ] \
    || { printf 'FAIL: n17: the mixed projection is not exactly the three DEV keys (ghost dropped, PROXY_BACKUP not selected)\n' >&2; return 1; }
  [ "$(jq -r 'keys[]' "$pf" | grep -vc '^MIRROR_PUSH_DEV_' || true)" = 0 ] \
    || { printf 'FAIL: n17: the mixed projection carries foreign keys\n' >&2; return 1; }
  cmp -s "$sdir/tmp/mirror-pairs.json" "$sdir/delivered.pristine" \
    || { printf 'FAIL: n17: the delivered file mutated during the mixed run\n' >&2; return 1; }
  # all-invalid: announced fall-off, NOTHING invoked, green.
  run_n17 none 'ghost1,ghost2'
  [ "$(cat "$sdir/none.rc")" = 0 ] || { printf 'FAIL: n17: the all-invalid gating exited %s — fall-off must be GREEN (D29c: the script owns exit codes; nothing was invoked)\n' "$(cat "$sdir/none.rc")" >&2; return 1; }
  [ "$(grep -c '^pf=' "$sdir/none.rec")" = 0 ] \
    || { printf 'FAIL: n17: the all-invalid arm INVOKED the script — AC3: announced fall-off, no invocation\n' >&2; return 1; }
  grep -qiE 'dropping|nothing selected|skipped' "$sdir/none.log" \
    || { printf 'FAIL: n17: the fall-off was silent (the never-silent law)\n' >&2; return 1; }
  rm -rf "$sdir"
  ok "n17: the SHIPPED list-arm gating executed under a fake RUNNER_TEMP: blank drives the delivered file once, a list projects EVERY side of each kept segment (3/3 DEV keys, 600, scratch under the temp tree), the delivered file stays byte-identical, unknown items announce, all-invalid falls off GREEN with NO invocation (D42(5): the projection is load-bearing against the script half-pair RED)"
}
leg_n17 || fail "n17: see the n17 detail above"

# --- g1: the GitHub twin EXECUTED on the fan (C12/D43/D44(1)) ---------------------
# Zero schema change is the CLAIM — so the twin is proven through the
# existing channel: a complete MIRROR_PUSH_GITHUB_* triple with BRANCH=main
# pushes refs/heads/main through the same composition; the half pair lands
# the D41(2) pair-integrity RED; and the branchless-github fixture stays
# VALID (upstream default, D41(6)) — the silent-new-branch edge is an OWNER
# MINT-CHECKLIST line (the note's §3 pin lives in p7), NOT a validator
# extension, and this leg records that truth honestly rather than pinning
# a rule D41 did not rule.
leg_g1() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-g1.XXXXXX) \
    || { printf 'FAIL: g1: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: g1: harness could not stage the scratch world\n' >&2; return 1; }
  # Full triple (default fixture): BRANCH=main lands refs/heads/main.
  run_mirror "$sdir" g1a SELECT=github
  rc=$(cat "$sdir/g1a.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: g1: the github full-triple run exited %s — the twin must ride the C11 channel unchanged (D44(1)) — see %s\n' "$rc" "$sdir/g1a.log" >&2; return 1; }
  grep -q 'dest=github result=ok' "$sdir/g1a.log" \
    || { printf 'FAIL: g1: no dest=github result=ok audit line — see %s\n' "$sdir/g1a.log" >&2; return 1; }
  [ "$(git --git-dir "$sdir/github.git" rev-parse refs/heads/main)" = "$(git -C "$sdir/work" rev-parse HEAD)" ] \
    || { printf 'FAIL: g1: refs/heads/main did not land on the twin remote — the _BRANCH key must drive the refspec (AC4)\n' >&2; return 1; }
  grep -q 'HEAD:refs/heads/main' "$sdir/g1a.rawargv" \
    || { printf 'FAIL: g1: the raw push argv lacks HEAD:refs/heads/main (argv side of the AC4 proof)\n' >&2; return 1; }
  grep -q 'x-access-token:tokgh@mirror.invalid/github.git' "$sdir/g1a.rawargv" \
    || { printf 'FAIL: g1: the composition did not ride the github pair values\n' >&2; return 1; }
  run_mirror "$sdir" g1b SELECT=github
  grep -q 'dest=github result=up-to-date' "$sdir/g1b.log" \
    || { printf 'FAIL: g1: the twin re-fire did not classify up-to-date (D23 calm green survives D43) — see %s\n' "$sdir/g1b.log" >&2; return 1; }
  # Half pair (github TARGET, no TOKEN) in a configured fleet: RED naming github.
  write_pairs "$sdir/ghhalf.json" MIRROR_PUSH_DEV_TARGET https://mirror.invalid/dev.git MIRROR_PUSH_DEV_TOKEN tokdev \
    MIRROR_PUSH_GITHUB_TARGET https://mirror.invalid/github.git
  run_mirror "$sdir" g1c SELECT= "MIRROR_PUSH_PAIRS_FILE=$sdir/ghhalf.json"
  rc=$(cat "$sdir/g1c.rc")
  [ "$rc" = 2 ] || { printf 'FAIL: g1: the github half-pair exited %s — D41(2) pair-integrity RED must cover the twin like any destination (AC4)\n' "$rc" >&2; return 1; }
  grep -q 'github' "$sdir/g1c.log" \
    || { printf 'FAIL: g1: the half-pair red does not name github\n' >&2; return 1; }
  # Branchless-github fixture: VALID config — lands upstream, no main ref.
  # (The owner checklist, not the validator, owns the main-requirement edge.)
  # FRESH scratch: g1a already landed main on its github remote, and the
  # no-main proof needs a virgin twin.
  new_scratch "$sdir" \
    || { printf 'FAIL: g1: harness could not re-stage the scratch world (g1d)\n' >&2; return 1; }
  write_pairs "$sdir/ghnobr.json" MIRROR_PUSH_GITHUB_TARGET https://mirror.invalid/github.git MIRROR_PUSH_GITHUB_TOKEN tokgh
  run_mirror "$sdir" g1d SELECT=github "MIRROR_PUSH_PAIRS_FILE=$sdir/ghnobr.json"
  rc=$(cat "$sdir/g1d.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: g1: the branchless github triple exited %s — D41(6): a missing _BRANCH is the upstream DEFAULT, valid config; the fold pins the truth, the note (section 3) owns the warning\n' "$rc" >&2; return 1; }
  grep -q 'dest=github result=ok' "$sdir/g1d.log" \
    || { printf 'FAIL: g1: the branchless twin did not push (audit)\n' >&2; return 1; }
  git --git-dir "$sdir/github.git" rev-parse refs/heads/upstream >/dev/null 2>&1 \
    || { printf 'FAIL: g1: the branchless twin did not land upstream (the silent-new-branch edge is REAL and BY DESIGN — pin it so nobody "fixes" the validator toward red here)\n' >&2; return 1; }
  if git --git-dir "$sdir/github.git" rev-parse refs/heads/main >/dev/null 2>&1; then
    printf 'FAIL: g1: the branchless twin pushed main — upstream IS the default (D41 verbatim)\n' >&2; return 1
  fi
  for v in tokgh; do
    if grep -q "$v" "$sdir"/*.log; then
      printf 'FAIL: g1: the token value %s reached script output (never-echo law)\n' "$v" >&2; return 1
    fi
  done
  rm -rf "$sdir"
}
leg_g1 || fail "g1: see the g1 detail above"
ok "g1: the GitHub twin executed through the unchanged C11 channel — BRANCH=main lands refs/heads/main (rev-parse + argv proof, up-to-date on re-fire), a github half pair REDs naming the segment (D41(2) covers the twin), and the branchless fixture stays VALID-upstream (D41(6): the main-requirement is mint-time checklist, note-pinned in p7, not a validator rule) (AC4, D44(1))"

# --- g2: the TOKEN-bearing same-repo leg, TARGET short form, EXECUTED ------------
# (owner rulings 2026-12-04 shape / 2026-12-07 spelling). The g1 shim seam
# again, with the runner's repository CONTEXT faked onto a scratch bare
# remote: GITHUB_SERVER_URL + GITHUB_REPOSITORY make the
# composed same-repo URL verifiable in the raw argv with zero external
# contact. Teeth: TOKEN + TARGET=ship-main (DNS-safe short same-repo form,
# NO BRANCH key) is VALID config and
# configures the fleet; the composed refspec is HEAD:refs/heads/<destination>;
# the ref lands on the remote; the re-fire is the calm up-to-date (the
# same-branch same-repo no-op shape); the token value never surfaces.
leg_g2() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-g2.XXXXXX) \
    || { printf 'FAIL: g2: harness could not stage the scratch dir\n' >&2; return 1; }
  new_scratch "$sdir" \
    || { printf 'FAIL: g2: harness could not stage the scratch world\n' >&2; return 1; }
  mkdir -p "$sdir/fake"
  git init -q --bare "$sdir/fake/repo.git" >/dev/null 2>&1
  # TOKEN-bearing same-repo leg, PRIMARY TARGET spelling (short DNS form):
  # no MIRROR_PUSH_SAME_BRANCH key is delivered at all.
  write_pairs "$sdir/bronly-valid.json" \
    MIRROR_PUSH_SAME_TOKEN toksame MIRROR_PUSH_SAME_TARGET ship-main
  run_mirror "$sdir" g2a "MIRROR_PUSH_PAIRS_FILE=$sdir/bronly-valid.json" \
    GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=fake/repo.git
  rc=$(cat "$sdir/g2a.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: g2: the TARGET-short-form run exited %s — TOKEN + TARGET=ship-main with NO BRANCH is valid config (owner ruling 2026-12-07) — see %s\n' "$rc" "$sdir/g2a.log" >&2; return 1; }
  grep -q 'dest=same result=ok' "$sdir/g2a.log" \
    || { printf 'FAIL: g2: no dest=same result=ok audit line — see %s\n' "$sdir/g2a.log" >&2; return 1; }
  grep -q 'dest=same result=ok credential=token' "$sdir/g2a.log" \
    || { printf 'FAIL: g2: the TOKEN-bearing same-repo leg did not announce credential=token (owner ruling 2026-12-06 audit grammar) — see %s\n' "$sdir/g2a.log" >&2; return 1; }
  grep -q 'HEAD:refs/heads/ship-main' "$sdir/g2a.rawargv" \
    || { printf 'FAIL: g2: the raw push argv lacks HEAD:refs/heads/ship-main — the BRANCH value drives the refspec (argv: %s)\n' "$(cat "$sdir/g2a.rawargv" 2>/dev/null | head -1)" >&2; return 1; }
  grep -q 'mirror.invalid/fake/repo.git' "$sdir/g2a.rawargv" \
    || { printf 'FAIL: g2: the composed URL did not derive from the delivered runner context (argv: %s)\n' "$(cat "$sdir/g2a.rawargv" 2>/dev/null | head -1)" >&2; return 1; }
  [ "$(git --git-dir "$sdir/fake/repo.git" rev-parse refs/heads/ship-main)" = "$(git -C "$sdir/work" rev-parse HEAD)" ] \
    || { printf 'FAIL: g2: refs/heads/ship-main did not land on the same-repo remote\n' >&2; return 1; }
  # Re-fire: the calm up-to-date green (the same-repo no-op the owner named).
  run_mirror "$sdir" g2b "MIRROR_PUSH_PAIRS_FILE=$sdir/bronly-valid.json" \
    GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=fake/repo.git
  rc=$(cat "$sdir/g2b.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: g2: the same-repo re-fire exited %s — see %s\n' "$rc" "$sdir/g2b.log" >&2; return 1; }
  grep -q 'dest=same result=up-to-date' "$sdir/g2b.log" \
    || { printf 'FAIL: g2: the re-fire did not classify the calm up-to-date — see %s\n' "$sdir/g2b.log" >&2; return 1; }
  if grep -q 'toksame' "$sdir"/g2a.log "$sdir"/g2b.log; then
    printf 'FAIL: g2: the token value toksame reached script output (never-echo law)\n' >&2; return 1
  fi
  rm -rf "$sdir"
}
leg_g2 || fail "g2: see the g2 detail above"
ok "g2: the TOKEN-bearing same-repo leg on the PRIMARY TARGET short-form spelling EXECUTED through the git shim with a faked runner context — TOKEN + TARGET=ship-main and NO BRANCH key configures the fleet, the composed argv carries the derived same-repo URL and HEAD:refs/heads/ship-main, the ref lands on the scratch remote, the re-fire classifies the calm up-to-date (the same-branch same-repo no-op shape), and the token stays withheld (owner rulings 2026-12-04/07)"

# --- g3: the SOURCE ship leg EXECUTED (owner ruling 2026-12-06) --------------------
# The ship design in one fixture: a bare origin carries upstream (2 commits)
# and main (1 commit); the work repo sits at MAIN's tip — the dispatch-fired-
# on-main shape, HEAD one behind the ship source. BRANCH=main + SOURCE=upstream
# resolves origin/upstream through the targeted fetch and FFs main onto its
# tip. Teeth: the refspec carries the RESOLVED SHA, not HEAD; the re-fire is
# the calm up-to-date; the no-SOURCE BRANCH-only leg from an UPSTREAM-TIP
# HEAD (the event-is-upstream shape — the ship's automatic trigger) still
# ships HEAD:refs/heads/main, proving no event==target assumption exists;
# a diverged main (dev-only commits ahead) refuses LOUD with main unmoved;
# and a SOURCE leg whose repository carries no origin remote refuses ALONE
# while a healthy sibling leg still runs and the aggregate reddens.
leg_g3() {
  local sdir rc
  sdir=$(mktemp -d /tmp/opencode/forgejo-push-mirrors-g3.XXXXXX) \
    || { printf 'FAIL: g3: harness could not stage the scratch dir\n' >&2; return 1; }
  rm -rf "$sdir"; mkdir -p "$sdir/bin"
  git init -q --bare "$sdir/origin.git" >/dev/null 2>&1
  git init -q "$sdir/work" >/dev/null 2>&1
  git -C "$sdir/work" config user.email test@example.invalid
  git -C "$sdir/work" config user.name test
  echo a > "$sdir/work/a.txt" && git -C "$sdir/work" add -A && git -C "$sdir/work" commit -qm a
  local C1 C2
  C1=$(git -C "$sdir/work" rev-parse HEAD)
  git --git-dir "$sdir/origin.git" fetch -q "$sdir/work" "HEAD:refs/heads/main"
  echo b > "$sdir/work/b.txt" && git -C "$sdir/work" add -A && git -C "$sdir/work" commit -qm b
  C2=$(git -C "$sdir/work" rev-parse HEAD)
  git --git-dir "$sdir/origin.git" fetch -q "$sdir/work" "HEAD:refs/heads/upstream"
  git -C "$sdir/work" update-ref refs/heads/main "$C1"
  git -C "$sdir/work" checkout -q main
  git -C "$sdir/work" remote add origin "$sdir/origin.git"
  [ "$(git -C "$sdir/work" rev-parse HEAD)" = "$C1" ] \
    || { printf 'FAIL: g3: harness world mis-staged (HEAD must sit at main tip C1, one behind upstream C2)\n' >&2; rm -rf "$sdir"; return 1; }
  write_pairs "$sdir/ship.json" MIRROR_PUSH_SAME_TOKEN toksame MIRROR_PUSH_SAME_TARGET refs/heads/main MIRROR_PUSH_SAME_SOURCE upstream
  # a1: dispatch-from-main — HEAD (C1) sits BEHIND the ship source; SOURCE
  # fixes the source and main FFs onto the upstream tip.
  run_mirror "$sdir" g3a "MIRROR_PUSH_PAIRS_FILE=$sdir/ship.json" \
    GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=origin.git
  rc=$(cat "$sdir/g3a.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: g3: the dispatch-from-main ship exited %s — see %s\n' "$rc" "$sdir/g3a.log" >&2; rm -rf "$sdir"; return 1; }
  grep -q 'dest=same result=ok' "$sdir/g3a.log" \
    || { printf 'FAIL: g3: no dest=same result=ok audit line — see %s\n' "$sdir/g3a.log" >&2; rm -rf "$sdir"; return 1; }
  grep -q "${C2}:refs/heads/main" "$sdir/g3a.rawargv" \
    || { printf 'FAIL: g3: the raw argv does not carry the RESOLVED upstream sha as the refspec source (argv: %s) — SOURCE must push the tip of origin/upstream, not HEAD\n' "$(cat "$sdir/g3a.rawargv" | head -1)" >&2; rm -rf "$sdir"; return 1; }
  if grep -q 'HEAD:refs/heads/main' "$sdir/g3a.rawargv"; then
    printf 'FAIL: g3: the SOURCE leg pushed HEAD:refs/heads/main — the _SOURCE tip must REPLACE HEAD as the push source\n' >&2; rm -rf "$sdir"; return 1
  fi
  [ "$(git --git-dir "$sdir/origin.git" rev-parse refs/heads/main)" = "$C2" ] \
    || { printf 'FAIL: g3: main did not fast-forward onto the upstream tip\n' >&2; rm -rf "$sdir"; return 1; }
  # a2: the calm re-fire.
  run_mirror "$sdir" g3b "MIRROR_PUSH_PAIRS_FILE=$sdir/ship.json" \
    GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=origin.git
  rc=$(cat "$sdir/g3b.rc")
  [ "$rc" = 0 ] && grep -q 'dest=same result=up-to-date' "$sdir/g3b.log" \
    || { printf 'FAIL: g3: the ship re-fire did not classify the calm up-to-date (rc=%s) — see %s\n' "$rc" "$sdir/g3b.log" >&2; rm -rf "$sdir"; return 1; }
  # a3: the event-is-upstream shape — a plain same-repo leg on the ALIAS
  # spelling (NO SOURCE)
  # from an upstream-tip HEAD ships HEAD:refs/heads/main (the automatic
  # trigger's fire: the checkout IS the upstream tip then). Rewind main,
  # move HEAD to C2, run.
  git --git-dir "$sdir/origin.git" update-ref refs/heads/main "$C1"
  git -C "$sdir/work" checkout -q --detach "$C2"
  write_pairs "$sdir/plain.json" MIRROR_PUSH_SAME_TOKEN toksame MIRROR_PUSH_SAME_BRANCH main   # alias spelling — regression
  run_mirror "$sdir" g3c "MIRROR_PUSH_PAIRS_FILE=$sdir/plain.json" \
    GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=origin.git
  rc=$(cat "$sdir/g3c.rc")
  [ "$rc" = 0 ] \
    || { printf 'FAIL: g3: the no-SOURCE upstream-tip ship exited %s — the event-sha HEAD must still ride the plain leg (no event==target assumption) — see %s\n' "$rc" "$sdir/g3c.log" >&2; rm -rf "$sdir"; return 1; }
  grep -q 'HEAD:refs/heads/main' "$sdir/g3c.rawargv" \
    || { printf 'FAIL: g3: the no-SOURCE lane lost the HEAD refspec (argv: %s) — srcref defaults to HEAD\n' "$(cat "$sdir/g3c.rawargv" | head -1)" >&2; rm -rf "$sdir"; return 1; }
  [ "$(git --git-dir "$sdir/origin.git" rev-parse refs/heads/main)" = "$C2" ] \
    || { printf 'FAIL: g3: the plain upstream-tip ship did not land main at C2\n' >&2; rm -rf "$sdir"; return 1; }
  # a4: divergence — main carries a dev-only commit ahead of upstream; the
  # FF is REFUSED loud, main unmoved, token withheld (the expected state
  # while dev-main carries its own work: loud, never forced).
  git clone -q -b main "$sdir/origin.git" "$sdir/diverge" >/dev/null 2>&1
  git -C "$sdir/diverge" config user.email other@example.invalid
  git -C "$sdir/diverge" config user.name other
  echo x > "$sdir/diverge/x.txt" && git -C "$sdir/diverge" add -A && git -C "$sdir/diverge" commit -qm x
  git --git-dir "$sdir/origin.git" fetch -q "$sdir/diverge" "HEAD:refs/heads/main" \
    || { printf 'FAIL: g3: harness could not advance main for the divergence setup\n' >&2; rm -rf "$sdir"; return 1; }
  local C3; C3=$(git --git-dir "$sdir/origin.git" rev-parse refs/heads/main)
  run_mirror "$sdir" g3d "MIRROR_PUSH_PAIRS_FILE=$sdir/ship.json" \
    GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=origin.git
  rc=$(cat "$sdir/g3d.rc")
  [ "$rc" != 0 ] || { printf 'FAIL: g3: a ship onto a diverged main went GREEN — the refusal must redden the aggregate (D15 posture)\n' >&2; rm -rf "$sdir"; return 1; }
  grep -q 'dest=same result=refused' "$sdir/g3d.log" \
    || { printf 'FAIL: g3: the divergence did not classify dest=same result=refused — see %s\n' "$sdir/g3d.log" >&2; rm -rf "$sdir"; return 1; }
  [ "$(git --git-dir "$sdir/origin.git" rev-parse refs/heads/main)" = "$C3" ] \
    || { printf 'FAIL: g3: the refused ship MOVED main — that is a force, whatever it is spelled\n' >&2; rm -rf "$sdir"; return 1; }
  if grep -q 'toksame' "$sdir"/g3*.log; then
    printf 'FAIL: g3: the token value toksame reached script output (never-echo law)\n' >&2; rm -rf "$sdir"; return 1
  fi
  if grep -qE -- '--force|(^| )-f( |$)' "$sdir"/g3*.rawargv; then
    printf 'FAIL: g3: a force spelling reached the git argv\n' >&2; rm -rf "$sdir"; return 1
  fi
  grep -q 'dest=same result=ok credential=token' "$sdir/g3a.log" \
    || { printf 'FAIL: g3: the TOKEN-bearing ship did not announce credential=token — see %s\n' "$sdir/g3a.log" >&2; rm -rf "$sdir"; return 1; }
  # a6: the TOKEN-less same-repo leg (owner ruling 2026-12-06) — the
  # ship WITHOUT a secret: NO TOKEN key delivered, every repository-context
  # env forced empty (the composed path cannot be what runs), push plain on
  # the origin remote with the checkout's own credential. Event-shape HEAD
  # sits at the upstream tip; main is rewound to C1 → FF lands.
  git --git-dir "$sdir/origin.git" update-ref refs/heads/main "$C1"
  write_pairs "$sdir/notoken.json" MIRROR_PUSH_SAME_TARGET main
  run_mirror "$sdir" g3f "MIRROR_PUSH_PAIRS_FILE=$sdir/notoken.json" \
    GITHUB_SERVER_URL= GITHUB_REPOSITORY= FORGEJO_SERVER_URL= FORGEJO_REPOSITORY=
  rc=$(cat "$sdir/g3f.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: g3: the TOKEN-less ship exited %s — a same-repo TARGET leg without TOKEN is VALID config riding the checkout credential (owner rulings 2026-12-06/07) — see %s\n' "$rc" "$sdir/g3f.log" >&2; rm -rf "$sdir"; return 1; }
  grep -q 'dest=same result=ok credential=checkout' "$sdir/g3f.log" \
    || { printf 'FAIL: g3: the TOKEN-less ship did not announce credential=checkout — see %s\n' "$sdir/g3f.log" >&2; rm -rf "$sdir"; return 1; }
  grep -q 'origin HEAD:refs/heads/main' "$sdir/g3f.rawargv" \
    || { printf 'FAIL: g3: the checkout-credential leg did not push plain via the origin remote (argv: %s)\n' "$(cat "$sdir/g3f.rawargv" | head -1)" >&2; rm -rf "$sdir"; return 1; }
  [ "$(git --git-dir "$sdir/origin.git" rev-parse refs/heads/main)" = "$C2" ] \
    || { printf 'FAIL: g3: the TOKEN-less ship did not fast-forward main onto the upstream tip\n' >&2; rm -rf "$sdir"; return 1; }
  # a7: TOKEN-less + SOURCE — the resolved-shape push rides origin too
  # (the dispatch-from-main replay without any secret). Rewind main, HEAD
  # stays at C2's detached tip… the SOURCE resolution must land C2 anyway.
  git --git-dir "$sdir/origin.git" update-ref refs/heads/main "$C1"
  git -C "$sdir/work" checkout -q main   # HEAD back to main's C1: source must come from _SOURCE, not HEAD
  write_pairs "$sdir/notoken-src.json" MIRROR_PUSH_SAME_TARGET refs/heads/main MIRROR_PUSH_SAME_SOURCE upstream
  run_mirror "$sdir" g3g "MIRROR_PUSH_PAIRS_FILE=$sdir/notoken-src.json" \
    GITHUB_SERVER_URL= GITHUB_REPOSITORY= FORGEJO_SERVER_URL= FORGEJO_REPOSITORY=
  rc=$(cat "$sdir/g3g.rc")
  [ "$rc" = 0 ] || { printf 'FAIL: g3: the TOKEN-less SOURCE ship exited %s — see %s\n' "$rc" "$sdir/g3g.log" >&2; rm -rf "$sdir"; return 1; }
  grep -q "${C2}:refs/heads/main" "$sdir/g3g.rawargv" \
    || { printf 'FAIL: g3: the TOKEN-less SOURCE ship lost the resolved sha refspec (argv: %s)\n' "$(cat "$sdir/g3g.rawargv" | head -1)" >&2; rm -rf "$sdir"; return 1; }
  grep -q 'credential=checkout' "$sdir/g3g.log" \
    || { printf 'FAIL: g3: the TOKEN-less SOURCE ship did not announce credential=checkout — see %s\n' "$sdir/g3g.log" >&2; rm -rf "$sdir"; return 1; }
  [ "$(git --git-dir "$sdir/origin.git" rev-parse refs/heads/main)" = "$C2" ] \
    || { printf 'FAIL: g3: the TOKEN-less SOURCE ship did not land main at the upstream tip\n' >&2; rm -rf "$sdir"; return 1; }
  # a5: a SOURCE leg whose repo has no origin remote refuses ALONE while a
  # healthy sibling leg still runs — the attempt-ALL posture over the new
  # runtime failure class.
  git -C "$sdir/work" remote remove origin
  git init -q --bare "$sdir/twin.git" >/dev/null 2>&1
  write_pairs "$sdir/noremote.json" MIRROR_PUSH_SAME_TOKEN toksame MIRROR_PUSH_SAME_TARGET refs/heads/main MIRROR_PUSH_SAME_SOURCE upstream \
    MIRROR_PUSH_TWIN_TARGET https://mirror.invalid/twin.git MIRROR_PUSH_TWIN_TOKEN toktwin MIRROR_PUSH_TWIN_BRANCH main
  run_mirror "$sdir" g3e "MIRROR_PUSH_PAIRS_FILE=$sdir/noremote.json" \
    GITHUB_SERVER_URL=https://mirror.invalid GITHUB_REPOSITORY=origin.git
  rc=$(cat "$sdir/g3e.rc")
  [ "$rc" != 0 ] || { printf 'FAIL: g3: the origin-less SOURCE leg stayed green — a failed source fetch is the loud refused class\n' >&2; rm -rf "$sdir"; return 1; }
  grep -q 'dest=same result=refused credential=token detail=source fetch failed' "$sdir/g3e.log" \
    || { printf 'FAIL: g3: the origin-less SOURCE leg did not classify source-fetch refused — see %s\n' "$sdir/g3e.log" >&2; rm -rf "$sdir"; return 1; }
  grep -q 'dest=twin result=ok' "$sdir/g3e.log" \
    || { printf 'FAIL: g3: the sibling twin leg did not ATTEMPT after the SOURCE refusal — attempt-ALL is the posture (D23)\n' >&2; rm -rf "$sdir"; return 1; }
  grep -qiE 'attempted=2 refused=1' "$sdir/g3e.log" \
    || { printf 'FAIL: g3: the summary does not tally attempted=2 refused=1 — see %s\n' "$sdir/g3e.log" >&2; rm -rf "$sdir"; return 1; }
  rm -rf "$sdir"
  ok "g3: the SOURCE ship EXECUTED on a scratch origin — dispatch-from-main FFs main onto origin/upstream's tip with the RESOLVED SHA (not HEAD) in the refspec, the re-fire is the calm up-to-date, the no-SOURCE leg from an upstream-tip HEAD still ships HEAD:refs/heads/main (the automatic trigger's event shape — no event==target assumption), a diverged main refuses LOUD with the target unmoved and zero force spellings, the TOKEN-less ship lands FF via the origin remote with credential=checkout announced and every context env empty (owner ruling 2026-12-06 — the dev recipe needs no secret), the TOKEN-less SOURCE replay resolves origin/upstream and lands it too, and an origin-less SOURCE refusal still runs the sibling twin leg with the aggregate reddening"
}
leg_g3 || fail "g3: see the g3 detail above"

# --- p9: grammar parity — blank == all == every delivered ------------------------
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
    || { printf 'FAIL: p9: blank exited %s / all exited %s — both are the calm delivered-fleet run\n' "$(cat "$sdir/blank.rc")" "$(cat "$sdir/allt.rc")" >&2; return 1; }
  [ "$b" = "$a" ] || { printf 'FAIL: p9: blank attempted (%s) and all attempted (%s) disagree on the destination SET (result values may differ — the second run legitimately reports up-to-date)\n' "$b" "$a" >&2; return 1; }
  if ! printf '%s\n' "$b" | grep -qx 'dev' || ! printf '%s\n' "$b" | grep -qx 'proxy-backup' || ! printf '%s\n' "$b" | grep -qx 'github'; then
    printf 'FAIL: p9: blank/all did not attempt ALL THREE delivered destinations (%s) — the widened default fixture carries the github twin (D43); mirrors are the point of the file\n' "$b" >&2; return 1
  fi
  # The parity must be over RECORDED legs: not-configured is DEAD vocabulary
  # post-D41 (half pairs red), so its presence means the validator never ran.
  if grep -q 'result=not-configured' "$sdir/blank.log" || grep -q 'result=not-configured' "$sdir/allt.log"; then
    printf 'FAIL: p9: a full-pair run landed not-configured legs — the C10 warn-green branch is DEAD (D41(2)): half pairs RED and full pairs push; the parity would be vacuous\n' >&2; return 1
  fi
  rm -rf "$sdir"
  ok "p9: blank == all == every delivered destination — THREE on the widened fixture (dev, proxy-backup, the github twin), ON RECORDED full-pair legs (no dead not-configured in a default run), identical audit sets, green (D21 parity survives D41/D43)"
}
leg_p9 || fail "p9: see the p9 detail above"

# --- p10: the SOURCE aspect is ONE grammar across filter, script, projection --------
# Owner ruling 2026-12-06 widened the family to FOUR aspects. The workflow
# enumerates the set in three places (filter regex, list-arm delivered-sed,
# jq capture) and the script in its key walk and its malformed-key message —
# one enumeration drifted from the others would silently drop SOURCE keys at
# one seam while others carry them (the filter drop is invisible: the leg
# just reads HEAD). The SOURCE value grammar and the three placement
# refusals live in the script alone (n18 executes them; g3 ships with them).
if ! python3 - "$WF" "$SCRIPT" <<'PY'
import re, sys

wf = open(sys.argv[1]).read()
sc = open(sys.argv[2]).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: p10: {msg}', file=sys.stderr)
        sys.exit(1)


# The four-aspect enumerations, each exactly once, no three-aspect residue.
need(wf.count('MIRROR_PUSH_(.+)_(TARGET|TOKEN|BRANCH|SOURCE)$') == 1,
     'the filter regex does not enumerate the four aspects exactly once — SOURCE keys would die at the filter and the leg would silently read HEAD (owner ruling 2026-12-06)')
need(wf.count(r'\(TARGET\|TOKEN\|BRANCH\|SOURCE\)') == 1,
     'the list-arm delivered-sed does not enumerate the four aspects exactly once — a SOURCE key would make its segment undelivered and drop announced from select')
need(wf.count('_(TARGET|TOKEN|BRANCH|SOURCE)$') == 2,
     f'expected the four-aspect tail exactly twice (filter + jq capture), found {wf.count("_(TARGET|TOKEN|BRANCH|SOURCE)$")}')
need('(TARGET|TOKEN|BRANCH)$' not in wf and r'\(TARGET\|TOKEN\|BRANCH\)' not in wf,
     'a three-aspect enumeration survives in the workflow — the family is FOUR aspects now, a stale seam drops SOURCE at that seam only (the silent-HEAD-ship class)')
# The script: key walk, aspect map, malformed-key message, grammar, placement,
# fleet tuple, read loop, default source.
need('MIRROR_PUSH_*_SOURCE)' in sc, 'the script key walk has no SOURCE case — the aspect is dead vocabulary there')
need(re.search(r'SOURCE\) SRC\[', sc), 'the script never maps the SOURCE aspect onto a per-name value')
need('_<TARGET|TOKEN|BRANCH|SOURCE>' in sc,
     'the malformed-key die message still enumerates three aspects — the operator-facing grammar went stale')
need(sc.count('^[a-z0-9]+(-[a-z0-9]+)*$') == 2,
     f'the DNS-label grammar appears {sc.count("^[a-z0-9]+(-[a-z0-9]+)*$")} times, expected twice (SOURCE value grammar + same-repo TARGET short form — owner ruling 2026-12-07)')
need(sc.count('^refs/heads/[A-Za-z0-9][A-Za-z0-9._-]*(/[A-Za-z0-9._-]+)*$') == 1,
     'the refs/heads/<branch> same-repo grammar is not present exactly once (the full-ref TARGET form, owner ruling 2026-12-07)')
need("'://'*)" in sc and "refs/*)" in sc,
     'the two-form TARGET discriminator lost a case arm — :// marks external, refs/ marks the same-repo full-ref form (owner ruling 2026-12-07)')
for cls in ('SOURCE with an external TARGET', 'SOURCE without a destination',
            'SOURCE equals the destination branch',
            'TARGET is ambiguous', 'not a refs/heads/<branch> ref',
            'BRANCH with a same-repo TARGET'):
    need(cls in sc, f'the collect-all validator lost the {cls!r} violation class')
need('${src}"' in sc or '|${src}"' in sc,
     'the FLEET tuple no longer carries the src field (the fourth pipe-delimited side) — the push walk reads src and would be starved')
need('read -r name url dstref src' in sc,
     'the push walk no longer reads the fourth src field off the (name|url|dstref|src) tuple')
need('srcref=HEAD' in sc, 'the no-SOURCE lane lost its HEAD default (the event-sha push law)')
# Headers name the fourth aspect the way they name the other three.
wf_head = '\n'.join(ln for ln in wf.splitlines() if ln.lstrip().startswith('#'))
sc_head = '\n'.join(ln for ln in sc.splitlines() if ln.lstrip().startswith('#'))
need('_SOURCE' in wf_head, 'the workflow header never names the _SOURCE aspect (D41(7)/Task 2: the Configuration paragraph is the key schema)')
need('_SOURCE' in sc_head, 'the script header never names the _SOURCE aspect (the config paragraph is the schema of record)')
PY
then
  fail "p10: see the p10 detail above"
fi
ok "p10: the four-aspect enumeration is ONE family across all five seams (filter regex, delivered-sed, jq capture, script key walk, malformed-key message) with the three-aspect residue swept; the TARGET two-form discriminator (:// external, refs/ full ref, DNS label short form, else ambiguous-RED) and the six violation classes (three SOURCE placements + ambiguity + ref grammar + BRANCH-with-same-repo-TARGET) sit in the script once each per their grammars; the FLEET tuple and push walk carry dstref+src; srcref defaults to HEAD; both headers name _SOURCE (owner rulings 2026-12-06/07)"

printf 'PASS: forgejo-push-mirrors checks (%d ok)\n' "$checks"
