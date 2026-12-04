#!/usr/bin/env bash
# Offline contract suite for .forgejo/workflows/build-charts.yaml (cf-55 on the
# REBUILT branch — DECISIONS D31/D32 reconcile): the chart bump+publish
# pipeline running on Forgejo Actions with DUAL publish, reconciled to the
# cf-6 conventions that landed on main. The invariants pinned here are the
# ones that keep the design safe — the ROLE-MEMBERSHIP guard on every job
# (contains(vars.ROLE, 'prod'), the repo-wide shape of the AGENTS.md Forge
# Actions law: guards test membership, never equality, and never an instance
# URL; this workflow stays NARROW on unset — a bump/publish pipeline must
# not fire unconfigured, the opposite polarity of build-containers.yaml's
# deliberate widen), the bump leg being a single-writer idempotent
# fast-forward-only loop (concurrency is best-effort; the loop is the safety
# property), the per-direction credential topology (PUSH_TOKEN_GH serves the
# GitHub release leg only; the instance package push rides the shipped
# FORGE_PUSH_TOKEN human-PAT with the cosmetic "forge:" username and the
# literal lowercase curatedforest namespace — the Actions job token cannot
# write packages, and the retired PUSH_TOKEN_FJ/FJ_PACKAGE_USER pair must
# never re-enter as a binding), the output-write compat idiom
# (${GITHUB_OUTPUT:-$FORGEJO_OUTPUT}, the same one build-containers.yaml
# ships), the release/forgejo-publish independence, the retired wrapper
# actions really retired, and the full-depth checkouts the inline git-diff
# and cr replacements live on (a shallow clone silently empties the detect
# range and collapses cr's latest-tag lookup).
#
# Purely static — no network, no runner: bash reads the file, python3 parses
# it per leg. Convention of tests/services/forgejo-main-sync.sh (the GitHub
# twin's ABSENCE is checked through a COMPOSED path so this file never carries
# the old full path as literal text — tests/services/forgejo-ci-surface.sh
# sweeps live surfaces for exactly that).
#
# pyyaml binds the trigger-leg shape: YAML 1.1 resolves the bare `on:` key to
# boolean True, so the trigger block is doc.get(True) or doc.get('on');
# asserting on the string key 'on' alone would redden a correct file.
#
# Historic legs kept from the old-branch rounds (t13 outputs-wiring and
# t14 POST-vs-GET upload method came from the fix rounds and survive the
# rebuild unchanged, as do the index VALUE-semantics carrier legs t15).
#
# Fix round (2026-11-21, chunks/C07.md; D41/D42/D43): 20 legs. t5 flipped to
# the checkout-only allow-list with azure/setup-helm on the file-wide bans;
# t19 re-turned from the runtime-cr contract to the BAKED-toolchain contract
# (absence-of-installs + presence-of-work, and per D43 deliberately NO
# presence-step legs — the vacated slots must stay empty); t20 newly pins
# the bump leg's --retry-hardened published-index fetch. Every other leg is
# byte-unchanged from the rebuild.
#
# Fix round 2 (2026-11-23, chunks/C08.md; D45): 21 legs. t21 added — the
# repo-add loop COMPLETENESS replay: each carrier, extracted per job, must
# emit EVERY URL-shaped dependency row through the shipped `tail +2 | head
# -n -1` arithmetic over live-measured fixture shapes, and the derived repo
# set must cover every http(s) Chart.lock URL of the four victim charts (the
# shipped program-`exit` registered only each chart's first row and the
# owner's release re-run died in cr package naming the unregistered repos).
# t6's comment is re-truthed to the per-row contract; t1-t20 are
# byte-unchanged.
#
# Round 4 (2026-11-25, chunks/C09.md + C10.md; D47/D49): 26 legs, written
# RED-FIRST against the pre-heal/pre-calendar workflow (the drift trio
# {base, traefik, traefik-zerotrust} is live at HEAD). C09: t22 pins the
# bump-job full-tree lock heal (glob loop placed after the main-tip reset
# and before the version derivation, locks staged beside the bumps, the
# commit guarded on staged content, the message naming the heal set); t23
# pins the test-build build->update flip and the file-wide code-line
# absence of the aborting verb; t24 is the hermetic full-tree
# lock-consistency projection (cf-135 dev-forgejo-runner t10's contract
# made offline — t10 STAYS as the live-helm witness, untouched). C10: t25
# pins the calendar bump — static (one unpadded `date -u +%Y.%-m` stamp
# per run, a stamp binding into python, the fail-loud tree-ahead arm,
# ver()/pairing-parser retention) plus the executed walk battery replayed
# against MUTANT fixtures with a stubbed stamp (the Masterminds
# leading-zero trap gets its own case); t26 pins the post-rewrite
# AGENTS.md + .rulesync law pair: calendar language, the unpadded-month
# statement, and the brand-new-chart seed as Y.M.1 per the D49 owner
# override. t15 is re-aimed in place (C10.md): the pairing behavior it
# replays is byte-preserved, its ROLE is re-truthed from derivation term
# to the skip-when-already-published collision guard.
#
# Round 5 (2026-11-26, chunks/C13.md + C14.md + C15.md; D52-D59): 34 legs,
# written RED-FIRST against the pre-fix workflow — the Nov-25 fire died on
# exactly the parse shape t27/t28 replay executed. C13: t27 batteries the
# test-build Patch-bump heredoc (clean line, tolerated comment surviving the
# rewrite, garbage refusing, the column-0 anchor keeping dependency pins
# out, `#nospace` still refusing); t28 extends the t25 CASES-walk machinery
# to the bump-derivation heredoc with the commenttolerant/garbagetail pair;
# t29 pins the class ban — no live charts/*/Chart.yaml version line carries
# a trailing comment. C14: t30/t31 execute the shared ci/last-built
# resolver and the marker..sha chain against scratch bare remotes (the
# silent empty-before fallback of the old t18 is RE-AIMED to the loud-die
# law, the marker==sha verified-empty info line replaces the anomaly
# warning), t32 pins the single advance WRITER as a two-state law (C14's
# interim build-charts job ↔ C15's main-sync aggregate — exactly one
# writer, D54) and t33 the bump_sha output plumbing. C15: t2 re-aims to
# the called-only trigger (push-era paths pins die with the push arm,
# D56) and t34 pins the on.workflow_call.outputs declaration. Re-aimed
# t2/t18 are red until their own chunk lands.
#
# cf-159 (2026-11-27, chunks C02-C04; the C01 runner-chart legs live in the
# dev/gpu-forgejo-runner suites): the build/sync unification wave.
# C03: t35-t37 — the publish-leg changed-set packaging (executed package
# steps over a stub cr + scratch remotes, the CHARTS_JSON wiring pins, the
# glob ban, the unchanged has_changes/--skip-existing/skip-if-in-index
# gates, the comment re-truth). C04: t6/t19/t21 re-aimed to the extracted
# scripts/forgejo-helm-repo-add.sh (the D45 teeth re-pointed, the script
# contract executed over a stub helm, the next->exit mutation), t30's
# resolver battery gains the push-arm gate-skip, t38/t39 the cross-file
# gate-shape and the forgejo.* context-family pins. C02: t40-t45 — the
# show-progress/fetch-depth statics, the executed fetch-gate over a fixture
# remote, the repo-add/dep-update and cr output-capture legs (stub
# helm/cr, log-file discovery, one-line summaries, the = "true"->= "false"
# unguard mutation), the self-heal capture pin, and the cross-file
# set -euo pipefail count (42 workflow run blocks at base — 14/11/7/5/3/2
# per file; the plan text's 43 rides the scout inventory's off-by-one on
# build-charts — plus the three script lines) with a flip-to-set -u probe.
# All new legs are red-first against the pre-change tree by design.
# cf-159 C07 (this fold): t48/t49 — the select family on this carrier
# (workflow_call-only declaration + dual-read guard statics, then the
# executed grammar on the staged changes-job block); t45 recount over the
# EIGHT-file set (main-sync 9→3, push-mirrors +2, push-argocd +2, total 42
# — re-derived by measurement per D29h; the C09 merge recount lands
# push-argocd 2→3 / total 43 when the R8 filter step moved into the file)
# plus the mirror-push.sh script pin;
# t2 and t34 were VERIFIED to survive the inputs: insertion (the on-key set
# and the outputs sibling are untouched by an inputs: block landing under
# workflow_call).
#
# cf-159 C25 (this fold): the chart lane's per-object-tag cutover (D66
# rulings 1/3/4/6, D67-D70). t2 INVERTS to {workflow_call, workflow_dispatch}
# (D66 ruling 6); t3 grows the inventory to SEVEN (publish-tag joins, role-
# guarded); t9/t47 pin publish-tag needs changes+bump+BOTH publishers (the
# half-published fan earns no tag); t18 re-aims the chain arms to the helper
# `changed charts HEAD` call with the shadow-compare emit after it and the
# payload reads BANNED (EVENT_BEFORE/all-zero/HEAD^ as code lines); t31 is
# re-keyed whole to the per-object ledger battery (touched-only / covered-
# calm / first-fire / shadow divergence, plus the LEDGER_JSON-authoritative
# derivation with per-object independence and the tree+stamp fallback);
# t36 NINE has_changes literals + publish-tag CHARTS_JSON wiring; t39 bans
# the payload event.before read; t40 V-6 family FIVE→SIX; t45 recount
# build-charts 16→18 / TOTAL 49→51 (MEASURED on the staged cutover file);
# t48 INVERTS the dispatch ban and pins the family select block under both
# arms; t49 re-keys the blank scenarios to the ledger (shadow emits and
# diverges on the no-marker fire) plus the a8 first-fire case; t51 fences
# publish-tag SECOND-LAST; t54 gains publish-tag 10 and the step-3 roster
# second site; NEW t55 executes the mint step's peel law on a scratch repo
# (peel at the bump commit, re-fire credit, planted-mismatch refusal, the
# leak/non-hex/empty/unparseable dies, sentinel calm). t30 (resolver) and
# t34 (bump_sha export) stay as the shadow-era VERIFY pins — the resolver is
# the shadow input only, the export dies at C28. Every fold leg is designed
# RED against the pre-cutover tracked workflow and green on the landed
# cutover; t55/t31/t49 also run EXECUTED against the staged shape.
#
# cf-159 C27 (this fold): the charts lane moves ONLY t45's recount — the
# marker cutover on the two container lanes moves the per-file split to
# 18/14/1/8/3/2/3/3 (build-containers 15→14: its marker-resolver block
# dies; coder-template-push 7→8: the resolver block dies and the ledger +
# mint blocks join) while TOTAL stays 52 (MEASURED on the staged
# ledger-era workflows; MEASURE-WINS, the C26 record law). The resolver
# step is the deleted block on both lanes — this suite is t45's record
# of that census. t38 re-aims to the same census: the workflow_call-only
# gate line dies with the resolvers on the two container lanes (banned
# there — a reappearance is a resurrected resolver) while build-charts
# keeps its exactly-one gate (shadow-compare belt until C28).
# Designed-RED: t38 + t45 (the pre-fold tree carries the gate lines and
# measures 15/7); every other leg is byte-unmoved and stays green on
# both shapes.
#
# Carried by C09's flip commit, NOT by this wave (chunk Files-in-scope):
# t19's test-build cmds list swaps 'helm dependency build' -> 'helm
# dependency update' exactly when the workflow flips (AC2's
# green-at-merge law); the guard-trio admit joins for the three healed
# Chart.lock paths join at the same commit. t1-t21 are otherwise
# byte-stable except this header, the t15 block, and that one future
# t19 line.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-build-charts.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${BUILD_CHARTS_WF:-.forgejo/workflows/build-charts.yaml}"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

# --- t1: shape — twin moved, GitHub original gone (AC1) ----------------------
[ -f "$WF" ] || fail "t1: $WF does not exist (the chart builder must be written on the rebuilt branch)"
python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' "$WF" \
  || fail "t1: $WF does not parse as YAML"
if ! python3 - <<'PY'
import os, sys

# Composed, never written as one literal: the ci-surface sweep bans the old
# full path on live surfaces, and this suite is a live surface. Unlike the
# container half (cf-6 keeps the GitHub builder as the manual fallback),
# the release twin is DELETED.
twin = os.path.join(".github", "workflows", "release.yaml")
if os.path.exists(twin):
    print(f'FAIL: t1: {twin} still exists — the cutover deletes the GitHub release twin in the same commit as the Forgejo twin', file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t1: see the t1 detail above"
fi
ok "t1: $WF exists and parses; the GitHub release twin is deleted (cutover in one commit)"

# --- t2: trigger — call + dispatch (C25 re-aim, D66 ruling 6) ---------------
# The push arm stays dead (owner directive 4; D56): main-sync's fan calls
# this workflow and change detection rides the per-object tags ledger.
# C25 INVERTS the historic no-dispatch clause: build-charts gains the
# workflow_dispatch arm with the family select input — the manual-run
# escape hatch closes the blind spot, and a dispatch green moves the chart
# ledger BY TAG CREATION on the same code path as the fan (the select
# grammar itself is pinned by t48/t49; the ci-surface t9 family parity
# fold lands in the same chunk).
if ! python3 - "$WF" <<'PY'
import sys, yaml

doc = yaml.safe_load(open(sys.argv[1]))
trig = doc.get(True) or doc.get('on')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t2: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(trig, dict), 'no top-level on: mapping')
need(set(trig) == {'workflow_call', 'workflow_dispatch'},
     f'on: keys are {sorted(map(str, trig))}, expected exactly {{workflow_call, workflow_dispatch}} (C25/D66 ruling 6: the dispatch arm joins with the family select input; a surviving PUSH arm or a PR arm still contradicts D56 — the dispatch arm is the ONLY new trigger and it carries select per t48)')
PY
then
  fail "t2: see the t2 detail above"
fi
ok "t2: on: is exactly {workflow_call, workflow_dispatch} — the push arm stays retired (C15/D56), the dispatch arm joins per C25/D66 ruling 6 with the family select input; detection rides the per-object tags ledger (t18/t31) and the grammar lives in t48/t49"

# --- t3: jobs + ROLE-membership guards (D31 reconcile) -------------------------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

GUARD = "contains(vars.ROLE, 'prod')"
raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw) or {}
jobs = doc.get('jobs')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t3: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(jobs, dict), 'no jobs: mapping')
# The job inventory the chunk prescribes; a renamed or extra job reddens
# here. C25/D70 grows the set to SEVEN: the six work jobs (the fifth being
# publish-tag, the ONE tag-minting job declared LAST before the terminal)
# plus the always-materializing terminal lane-complete (the wrapper close).
# C14's interim advance-marker allowance stays dead vocabulary — that job
# left the file at D56's aggregate move (t32 is now the no-hidden-writer
# fence), and anything else extra, renamed or missing is a rogue surface.
INVENTORY = {'changes', 'test-build', 'bump', 'release', 'forgejo-publish', 'publish-tag', 'lane-complete'}
need(set(jobs) == INVENTORY,
     f'jobs keys are {sorted(jobs)}, expected EXACTLY the seven-job inventory {sorted(INVENTORY)} (six work jobs — C25/D70 adds publish-tag — plus the C15/D49 lane-complete; the old advance-marker allowance is dead, a missing terminal re-opens the unclosable-wrapper class)')
for name, job in jobs.items():
    if_expr = str((job or {}).get('if') or '')
    if name == 'lane-complete':
        # D49's terminal carries NO if: — that is the close rule, not a
        # guard drift; leg t51 owns its full shape pin.
        need(if_expr == '', f'lane-complete.if is {if_expr!r} — a guarded terminal IS the bug D49 names (an if:-skipped child never lets the wrapper close)')
        continue
    need((job or {}).get('if') == GUARD,
         f"{name}.if is {(job or {}).get('if')!r}, expected {GUARD!r} — every GUARDED job carries exactly the membership guard (AGENTS Forge Actions law: contains(), never equality; has-changes gating belongs to step-level ifs; lane-complete is the one guard-free job by D49, checked above)")
# Equality-as-live-guard is banned (D31): scan every live if, job and step.
# Not a raw-text ban — comments may discuss the retired equality polarity (the
# AGENTS sequencing note does), only executable positions must not use it.
live_ifs = [str((job or {}).get('if', '')) for job in jobs.values()]
live_ifs += [str(s.get('if', '')) for job in jobs.values() for s in (job or {}).get('steps', [])
             if isinstance(s, dict) and 'if' in s]
for expr in live_ifs:
    if 'vars.ROLE' in expr:
        need('contains(vars.ROLE' in expr,
             f'a live if tests vars.ROLE without contains() membership ({expr!r}) — equality guards retired repo-wide (D31)')
        # Narrow-on-unset polarity: this pipeline must never fire with ROLE
        # unset; the `vars.ROLE == null` widen clause (build-containers's
        # deliberate opposite) has no place here.
        need('== null' not in expr and '!= null' not in expr,
             f'a live if carries an unset-widen clause ({expr!r}) — build-charts.yaml is narrow-on-unset by the bump-is-a-state-change reading (D31/D32)')
# The dev instance receives the synced copy and must fire no job here.
need("vars.ROLE == 'dev'" not in raw, 'a job guards on vars.ROLE == dev (the dev stage must fire nothing)')
# The header must carry the substring caveat: contains() is a substring test,
# so a future role word CONTAINING prod would silently widen these guards —
# the caveat is the AGENTS law this file is held to.
need('Substring caveat' in raw and 'as a substring' in raw,
     'the ROLE substring caveat comment is missing — contains() is a substring test and the caveat is what stops a future "production" role word from silently widening these guards')
PY
then
  fail "t3: see the t3 detail above"
fi
ok "t3: the seven prescribed jobs (six work — C25/D70 publish-tag included, so its role guard is pinned too — + C15/D49 lane-complete) EXACTLY, every guarded job byte-equal contains(vars.ROLE, 'prod'), lane-complete guard-FREE by the close rule (equality/null-widen live guards absent); dev guard absent; substring caveat present"

# --- t4: runner labels ---------------------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}

for name, job in jobs.items():
    label = (job or {}).get('runs-on')
    if label not in LABELS:
        print(f'FAIL: t4: {name}.runs-on is {label!r}, not one of the advertised act labels {sorted(LABELS)} (ubuntu-26.04 routes nowhere on lab runners)', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t4: see the t4 detail above"
fi
ok "t4: every job runs on an advertised lab runner label"

# --- t5: action allow-list ------------------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
ALLOWED = ('actions/checkout@',)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t5: {msg}', file=sys.stderr)
        sys.exit(1)


steps = [(jn, s) for jn, job in jobs.items() for s in (job or {}).get('steps', [])
         if isinstance(s, dict)]
for jn, s in steps:
    u = str(s.get('uses', ''))
    if not u:
        continue
    need(u.startswith(ALLOWED),
         f'{jn}: uses {u!r} — only the mirror-confirmed actions/checkout may be used; the baked job image (C05/C06) means no workflow step installs anything (D33)')
    need('github.com' not in u and 'http' not in u,
         f'{jn}: absolute-URL uses {u!r} (unproven runner egress for clones)')
# The four wrapper actions the move replaced inline stay retired, and the fix
# round joins them with azure/setup-helm: that action downloads helm from
# get.helm.sh INSIDE the job — the read ECONNRESET that killed the release
# pipeline's first fire — and the tool it installed is now baked into the
# image, so the name may not survive anywhere, uses, runs or comments.
for banned in ('dorny/paths-filter', 'EMAsphere', 'EndBug', 'chart-releaser-action', 'azure/setup-helm'):
    need(banned not in raw, f'{banned} appears in the file (retired-action / retired-installer law: the inline replacements and the baked toolchain are mandatory)')
PY
then
  fail "t5: see the t5 detail above"
fi
ok "t5: every uses is actions/checkout and nothing else; azure/setup-helm and the four retired actions appear nowhere in the file"

# --- t6: repo-add loop extracted — one script invocation per leg, inline loop retired (C04 AC3) ---
# cf-77/D45's per-row contract (URL-shaped field guard + oci:// skip +
# next-not-exit law) now lives in scripts/forgejo-helm-repo-add.sh, which
# the D45 fix had to apply at three sites — the extraction kills the drift
# class. This leg pins the invocation shape per job; t21 owns the script's
# contract (executed over a stub helm + the all-rows completeness replay).
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
SCRIPT = 'bash scripts/forgejo-helm-repo-add.sh'


def need(cond, msg):
    if not cond:
        print(f'FAIL: t6: {msg}', file=sys.stderr)
        sys.exit(1)


for jn in ('test-build', 'release', 'forgejo-publish'):
    runs = [str(s.get('run', '')) for s in (jobs.get(jn) or {}).get('steps', [])
            if isinstance(s, dict) and 'run' in s]
    n = sum(r.count(SCRIPT) for r in runs)
    need(n >= 1,
         f'{jn} carries {n} {SCRIPT!r} invocation(s), expected at least one (one per repo-add-bearing job; the C02 capture duplicates the line across the guard arms — t42 pins the guard context; C04 task 3, AC3)')

blob = '\n'.join(str(s.get('run', '')) for j in jobs.values() if isinstance(j, dict)
                 for s in (j.get('steps') or []) if isinstance(s, dict) and 'run' in s)
code = '\n'.join(l for l in blob.splitlines() if not l.lstrip().startswith('#'))
need('helm dependency list' not in code,
     'a run block still runs the inline `helm dependency list` loop — the loop moved VERBATIM to scripts/forgejo-helm-repo-add.sh (C04 task 3); an inline survivor is the triple-duplication returning (the D45 drift class)')
need('helm repo add' not in code,
     'a run block still runs an inline `helm repo add` — the per-row registration (cf-77/D45 recipe) lives in the extracted script, byte-faithful')
PY
then
  fail "t6: see the t6 detail above"
fi
ok "t6: exactly one scripts/forgejo-helm-repo-add.sh invocation in test-build, release and forgejo-publish; the inline repo-add loop is absent from every run block (C04 AC3 — the D45 recipe moves verbatim to the script)"

# --- t7: bump single-writer + idempotent FF-only loop (AC6) ---------------------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
job = jobs.get('bump') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t7: {msg}', file=sys.stderr)
        sys.exit(1)


need('strategy' not in job,
     'bump has a strategy: — the matrix bump was the known-broken shape (the pre-rename builder TODO); the fix is ONE job looping the changed charts (D4)')
runs = [str(s.get('run', '')) for s in job.get('steps', []) if isinstance(s, dict) and 'run' in s]
blob = '\n'.join(runs)

# V-6-3: the checkout is a detached HEAD — a bare `git pull` cannot be the
# remote-tip re-read; the explicit fetch refspec is. Comments may discuss the
# wrong shape (the why-note is load-bearing documentation), so the ban reads
# executable lines only; the refspec fetch pin above carries the positive duty.
need('refs/remotes/origin/main' in blob,
     'bump never fetches the remote main tip (refs/remotes/origin/main) — a bare git pull is wrong on the detached-HEAD checkout')
code = '\n'.join(l for l in blob.splitlines() if not l.lstrip().startswith('#'))
need(not re.search(r'\bgit\s+pull\b', code),
     'bump run blocks invoke bare git pull — wrong on the detached-HEAD checkout (V-6-3); fetch the refspec and reset onto it')

# The re-read must happen INSIDE the retry loop, not once outside it: a fetch
# line following a for/while/until header in the same run block is the static
# shape of "re-pull every attempt".
inside = False
for r in runs:
    lines = r.splitlines()
    loop_at = next((i for i, l in enumerate(lines) if re.match(r'\s*(for|while|until)\b', l)), None)
    fetch_at = next((i for i, l in enumerate(lines) if 'refs/remotes/origin/main' in l), None)
    if loop_at is not None and fetch_at is not None and fetch_at > loop_at:
        inside = True
need(inside, 'the remote-tip fetch does not occur inside a retry loop (each attempt must re-fetch, re-check, then push)')

# Bounded retry: a numeric cap on the loop (seq N, {1..N}, or -lt/-ge N).
need(re.search(r'seq\s+\d+|\{\s*\d+\s*\.\.\s*\d+\}|-(?:lt|le|gt|ge)\s+\d+', blob),
     'no numeric retry cap in the bump loop — an unbounded loop spins forever on a refused push')

# V-6-4: on detached HEAD the only correct push spelling is the explicit
# refspec (main-sync's proven form). FF-only is implicit: a plain push
# refuses non-FF; force spellings die in the ban below.
need('HEAD:refs/heads/main' in blob,
     'bump does not push HEAD:refs/heads/main (the detached-HEAD refspec shape)')

# File-wide: never force, never merge, never rewrite. The merge ban carries
# the round-5 carve-out: `git merge-base --is-ancestor` is the marker
# tolerance's ancestry CLASSIFY (C14 task 2, D54) — a read, not a write —
# while `git merge` as a verb is what V-4's FF-only loop forbids.
for pat in ('--force', '+refs', 'git push -f'):
    n = raw.count(pat)
    need(n == 0, f'{pat!r} occurs {n} time(s) file-wide, expected zero (a refused non-FF re-loops; it never overwrites)')
n = len(re.findall(r'git\s+merge(?!-base)', raw))
need(n == 0, f'git merge (non-base) occurs {n} time(s) file-wide, expected zero (a refused non-FF re-loops; it never overwrites; merge-base --is-ancestor is the tolerated classify)')

# The bump rides the checkout's default same-repo credentials — the automatic
# automatic-token carve-out is the loop-guard history (R3/D5 — C15 moved
# the guard to marker idempotence) — so no secret may be named in it.
# (This is the ONE carved-out automatic-token use in the repo's CI law: a
# same-repo git push, never a package write.)
need('secrets.' not in yaml.dump(job),
     'the bump job references a named secret — it must push with the automatic same-repo credential only (ruling R3; the credential law carves exactly this git push out)')
PY
then
  fail "t7: see the t7 detail above"
fi
ok "t7: bump is one matrix-less job: in-loop remote-tip fetch + reset shape, bounded retry cap, HEAD:refs/heads/main push, zero secrets, no force/merge file-wide"

# --- t8: credential topology (the D31 reconciled shape) -----------------------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
rel = yaml.dump(jobs.get('release') or {})
fp = yaml.dump(jobs.get('forgejo-publish') or {})


def need(cond, msg):
    if not cond:
        print(f'FAIL: t8: {msg}', file=sys.stderr)
        sys.exit(1)


def count(key):
    # Boundary-anchored: a renamed key that merely extends the original
    # (PUSH_TOKEN_GH -> PUSH_TOKEN_GHX) must not count as an occurrence.
    return len(re.findall(re.escape(key) + r'(?![0-9A-Za-z_])', raw))


# One credential per direction, each bound once. The bump and instance legs
# reference PUSH_TOKEN_GH nowhere; cross-forge identities must never mix.
# The instance half is the SHIPPED cf-6 secret FORGE_PUSH_TOKEN (D31:
# PUSH_TOKEN_FJ/FJ_PACKAGE_USER retired — cf-6 already ships the PAT).
for key, own, other in (('secrets.PUSH_TOKEN_GH', rel, fp),
                        ('secrets.FORGE_PUSH_TOKEN', fp, rel),
                        ('vars.PUSH_URL_GH', rel, fp)):
    n = count(key)
    need(n == 1, f'{key} occurs {n} times file-wide, expected exactly once (single env binding in its own leg — main-sync t5 style)')
    need(key in own, f'{key} is not referenced under its own job')
    need(key not in other, f'{key} leaks into the other leg (identities must not cross)')

# Retired bindings may not re-enter: a comment MAY name them to explain the
# retirement, but no secrets./vars. reference to the dead pair is allowed.
for dead in (r'(?:secrets|vars)\.PUSH_TOKEN_FJ\b', r'(?:secrets|vars)\.FJ_PACKAGE_USER\b'):
    need(not re.search(dead, raw),
         f'a binding matching {dead} exists — the FJ_PACKAGE_USER/PUSH_TOKEN_FJ pair was retired by the cf-6 reconcile (D31): FORGE_PUSH_TOKEN is THE instance package credential, shipped and proven by the container pushes')

# The instance curl auth pairs the COSMETIC username literal with the bound
# token (identity comes from the password half — the same fact cf-6's docker
# login states; the username carries no secret). Both the index read and the
# upload must use the one form; a bare-token or context-identity user fails.
fp_runs = '\n'.join(str(s.get('run', '')) for s in (jobs.get('forgejo-publish') or {}).get('steps', [])
                    if isinstance(s, dict) and 'run' in s)
users = re.findall(r'--user\s+"([^"]*)"', fp_runs)
need(users, 'forgejo-publish curls carry no --user basic-auth pair — the push needs FORGE_PUSH_TOKEN bound as "forge:$TOKEN"')
for u in users:
    need(u == 'forge:${FORGE_PKG_TOKEN}',
         f'forgejo-publish --user value {u!r}, expected the literal cosmetic "forge:" paired with the bound FORGE_PKG_TOKEN step env (D31 carrier)')
# The automatic job token stays OFF the package legs: its permission check is
# an unimplemented upstream TODO, so a package push with it 401s (V-2).
for tok in ('github.actor', 'github.token', 'GITHUB_ACTOR', 'GITHUB_TOKEN'):
    need(tok not in fp_runs,
         f'forgejo-publish reads {tok} — the automatic workflow token is the REFUTED package credential (V-2; AGENTS credential law); FORGE_PUSH_TOKEN is load-bearing, never "fix" it back')

# Reserved-prefix keys and the automatic-token secrets may not appear anywhere
# (main-sync t5 law); nor may any forge URL literal (portability law — hosts
# ride runner-injected env / the server_url context inside steps).
# NOTE: FORGE_PUSH_TOKEN does not match the FORGEJO_ prefix pattern — it is a
# plain user-minted PAT name, not the reserved automatic-token name.
need(not re.findall(r'(?:secrets|vars)\.(?:GITHUB|FORGEJO)[A-Za-z0-9_]*', raw),
     'a reserved-prefix secret/var key reference exists (GITHUB_/FORGEJO_ prefixes are reserved)')
for lit in ('https://github.com', 'git.spencerslab.com', 'git.scifi.farm'):
    need(lit not in raw, f'URL literal {lit} in the file (no forge URL may be baked into the synced workflow)')
PY
then
  fail "t8: see the t8 detail above"
fi
ok "t8: each credential bound exactly once in its own leg (PUSH_TOKEN_GH | FORGE_PUSH_TOKEN); --user pairs forge: with the bound token; retired FJ bindings banned; no auto-token on the package legs; no reserved-prefix key, no URL literal"

# --- t9: needs-graph independence + explicit GitHub identity (AC8/AC9) -----------
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
rel = jobs.get('release') or {}
fp = jobs.get('forgejo-publish') or {}
pt = jobs.get('publish-tag') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t9: {msg}', file=sys.stderr)
        sys.exit(1)


def needs_of(job):
    n = job.get('needs')
    if n is None:
        return []
    return [n] if isinstance(n, str) else list(n)


rn, fn = needs_of(rel), needs_of(fp)
# D13: two independent parallel legs. A registry outage reddens ONLY
# forgejo-publish; the GitHub publish never waits on it and vice versa.
need('forgejo-publish' not in rn and 'release' not in fn,
     f'release needs {rn} / forgejo-publish needs {fn} — the two publish legs must not need each other (independent failure domains)')
# Both ride the bump output; publishing an un-bumped tree is the other broken shape.
need('bump' in rn and 'bump' in fn,
     f'a publish leg runs without needing bump (release {rn}, forgejo-publish {fn})')

rel_dump = yaml.dump(rel)
# The GITHUB_REPOSITORY owner trap: on the prod instance the forge context is
# CuratedForest/... — cr must be pointed at the explicit GitHub literals.
need('github.repository_owner' not in rel_dump and 'github.repository' not in rel_dump,
     'the release leg reads forge-context repository identity — owner/repo must be the explicit OwnYourIO/SpencersLab literals')
need('OwnYourIO' in rel_dump and 'SpencersLab' in rel_dump,
     'the release leg lacks the explicit OwnYourIO/SpencersLab literals')
# C25-D4/D70: the tag job rides EVERY upstream — changes (the matrix answer
# it loops), bump (the peel sha it mints at) and BOTH publishers: a
# half-published fan does NOT earn a tag (the re-cover next fan stays
# churn-free via the index guard). This is the mint gate the C25 fold names.
pts = needs_of(pt)
need(sorted(pts) == ['bump', 'changes', 'forgejo-publish', 'release'],
     f'publish-tag.needs is {pts!r}, expected exactly changes+bump+release+forgejo-publish (C25-D4: minting after only ONE publisher credits a half-published fan — the class D70 refuses; a tag-red fan is re-covered next fire)')

rel_runs = '\n'.join(str(s.get('run', '')) for s in rel.get('steps', []) if isinstance(s, dict) and 'run' in s)
# The gh-pages push goes to the credential-slot GitHub remote (main-sync's
# proven shape), never to the Forgejo checkout's origin.
need('x-access-token:' in rel_runs,
     'the release leg has no x-access-token: credential-slot push (the gh-pages remote must ride PUSH_URL_GH + PUSH_TOKEN, not origin)')
PY
then
  fail "t9: see the t9 detail above"
fi
ok "t9: release and forgejo-publish are independent (both need bump); release names the GitHub literals and pushes Pages through the credential slot; publish-tag needs changes+bump+BOTH publishers (C25-D4/D70 — the half-published fan earns no tag)"

# --- t10: instance push target — derived host, LITERAL curatedforest (D31) ----
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
fp = jobs.get('forgejo-publish') or {}
fp_runs = '\n'.join(str(s.get('run', '')) for s in fp.get('steps', [])
                    if isinstance(s, dict) and 'run' in s)
fp_dump = yaml.dump(fp)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t10: {msg}', file=sys.stderr)
        sys.exit(1)


# Host is runtime-derived (GITHUB_SERVER_URL compat env or the forgejo
# server_url context inside a step — both sanctioned, both never an URL
# literal); the NAMESPACE is the literal lowercase curatedforest: repository
# names are lowercase-only (cf-6's container pushes carry this same literal),
# and the capitalized repository-context owner is not a valid package
# namespace, so no derivation may be attempted here (D31).
need(re.search(r'\$\{?GITHUB_SERVER_URL\b', fp_runs) or 'FORGE_SERVER_URL' in fp_dump or 'forgejo.server_url' in fp_dump,
     'forgejo-publish derives the endpoint host from neither $GITHUB_SERVER_URL nor the server_url step env — the location must be runtime-derived, never literal')
need('/api/packages/curatedforest/helm/api/charts' in fp_runs,
     'the instance upload URL is not the packages API charts route under the literal lowercase curatedforest namespace (D31: registry names are lowercase-only — cf-6 law, same literal)')
need('/api/packages/curatedforest/helm/index.yaml' in fp_runs,
     'the instance index read is not the /api/packages/curatedforest/helm/index.yaml route')
for derived in (r'\$\{?GITHUB_REPOSITORY\b', 'forgejo.repository', 'github.repository'):
    need(not re.search(derived, fp_dump),
         f'forgejo-publish reads repository context for the owner segment ({derived}) — the namespace is the curatedforest LITERAL; derivation would produce the capitalized CuratedForest form, which is not a valid package name (D31)')
PY
then
  fail "t10: see the t10 detail above"
fi
ok "t10: instance push URL = runtime-derived host + literal lowercase curatedforest on the helm api/index routes; no owner derivation attempted"

# --- t11: failure semantics ---------------------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
runs = [(jn, s['run']) for jn, job in jobs.items()
        for s in (job or {}).get('steps', [])
        if isinstance(s, dict) and 'run' in s]


def need(cond, msg):
    if not cond:
        print(f'FAIL: t11: {msg}', file=sys.stderr)
        sys.exit(1)


need(runs, 'no run: blocks found')
for jn, r in runs:
    need(isinstance(r, str) and r.lstrip().startswith('set -euo pipefail'),
         f'{jn} has a run block not starting with set -euo pipefail (every inline replacement fails loudly)')
# Forgejo ignores job permissions: — a block that looks like authorization is
# dead config that a later reader will trust.
for jn, job in jobs.items():
    need('permissions' not in (job or {}), f'{jn} carries a permissions: block (dead config on Forgejo — drop it)')
PY
then
  fail "t11: see the t11 detail above"
fi
ok "t11: every run block starts set -euo pipefail; no job-level permissions: blocks"

# --- t12: shallow-clone guards (V-6) --------------------------------------------------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t12: {msg}', file=sys.stderr)
        sys.exit(1)


# The inline replacements fail LOUDEST on a shallow checkout: the detect range
# comes back empty, cr's lookup_latest_tag collapses to the root commit, and
# the bump loop cannot negotiate the push. main-sync.yaml is the same lesson
# already paid — every leg of this workflow needs full depth.
for jn in ('changes', 'test-build', 'bump', 'release', 'forgejo-publish'):
    steps = [s for s in (jobs.get(jn) or {}).get('steps', []) if isinstance(s, dict)]
    checkouts = [s for s in steps if str(s.get('uses', '')).startswith('actions/checkout@')]
    need(checkouts, f'{jn} has no checkout step')
    for s in checkouts:
        fd = (s.get('with') or {}).get('fetch-depth')
        need(fd in (0, '0'), f'{jn} checkout pins fetch-depth {fd!r}, expected 0')

# cr resolves "latest released" from TAGS: without them it re-publishes old
# versions or fails. Either the checkout fetches tags, or a run step fetches
# them before cr is invoked.
for jn, cr_pat in (('release', r'\bcr\s+(upload|index)'), ('forgejo-publish', r'\bcr\s+package')):
    steps = [s for s in (jobs.get(jn) or {}).get('steps', []) if isinstance(s, dict)]
    fetch_tags = any(str(s.get('uses', '')).startswith('actions/checkout@')
                     and (s.get('with') or {}).get('fetch-tags') in (True, 'true')
                     for s in steps)
    cr_at = next((i for i, s in enumerate(steps)
                  if 'run' in s and re.search(cr_pat, str(s.get('run', '')))), None)
    need(cr_at is not None, f'{jn} never invokes cr ({cr_pat}) — the leg cannot be ordered against the tag fetch')
    if fetch_tags:
        continue
    tag_fetch_at = next((i for i, s in enumerate(steps)
                         if 'run' in s and 'git fetch' in str(s.get('run', '')) and '--tags' in str(s.get('run', ''))), None)
    need(tag_fetch_at is not None and tag_fetch_at < cr_at,
         f'{jn}: no tag fetch precedes the cr invocation (checkout fetch-tags: true, or git fetch --tags before cr runs)')
PY
then
  fail "t12: see the t12 detail above"
fi
ok "t12: every consuming leg checks out at fetch-depth 0; the cr legs fetch tags before invoking cr"

# --- t13: outputs wiring — every steps.<id> has its id: in the same job ----------
# (fix-round BLOCKER: outputs referencing steps.detect with no `id: detect`
# step resolve empty, silently starving the matrix and every needs-consumer.)
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t13: {msg}', file=sys.stderr)
        sys.exit(1)


for jn, job in jobs.items():
    outs = (job or {}).get('outputs')
    if not outs:
        continue
    need(isinstance(outs, dict), f'{jn}.outputs is not a mapping')
    declared = {str(s['id']) for s in (job or {}).get('steps', [])
                if isinstance(s, dict) and s.get('id')}
    referenced = set()
    for expr in outs.values():
        referenced.update(re.findall(r'steps\.([A-Za-z0-9_-]+)\.outputs\.', str(expr)))
    missing = sorted(referenced - declared)
    need(not missing,
         f'{jn}.outputs references step id(s) {missing} that NO step in {jn} declares (declared ids: {sorted(declared) or "none"}) — the reference resolves empty')
PY
then
  fail "t13: see the t13 detail above"
fi
ok "t13: every steps.<id>.outputs.* cited by a job-level outputs: names an id: declared by a step in the same job"

# --- t14: instance upload POST-only, index read stays GET (fix-round, B2) ---------
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
runs = '\n'.join(str(s.get('run', '')) for s in (jobs.get('forgejo-publish') or {}).get('steps', [])
                 if isinstance(s, dict) and 'run' in s)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t14: {msg}', file=sys.stderr)
        sys.exit(1)


# Rejoin backslash-continued curl commands, then split the curls by ROUTE:
# the charts route (directly, via a resolved shell variable, or by carrying
# a --upload-file payload) is the publish push; the index route is the
# read-before-upload churn guard.
cmds, pending = [], ''
for line in runs.splitlines():
    if line.rstrip().endswith('\\'):
        pending += line.rstrip()[:-1] + ' '
        continue
    cmds.append(pending + line)
    pending = ''
curls = [c for c in cmds if re.search(r'(?<![\w-])curl\b', c)]

upload_vars = [m.group(1) for m in re.finditer(r'^\s*([A-Za-z_]\w*)="[^"]*?/helm/api/charts[^"]*"\s*$', runs, re.M)]
read_vars = [m.group(1) for m in re.finditer(r'^\s*([A-Za-z_]\w*)="[^"]*?/helm/index\.yaml[^"]*"\s*$', runs, re.M)]


def refs(cmd, names):
    return any(re.search(r'\$\{?' + re.escape(n) + r'\b', cmd) for n in names)


uploads = [c for c in curls if '--upload-file' in c or '/helm/api/charts' in c or refs(c, upload_vars)]
reads = [c for c in curls if '/helm/index.yaml' in c or refs(c, read_vars)]

POST = r'(?:-X\s+POST|--request\s+POST)'
# Both sides of the method split are pinned: dropping either half of the
# reviewed shape reddens here.
need(uploads, 'no curl pushes to the instance charts route at all — the publish leg is gone')
for c in uploads:
    need(re.search(POST, c),
         f'charts-route upload is not -X POST ({c.strip()[:100]!r}) — Forgejo v15.0 serves /helm/api/charts POST-only (RESEARCH B2); --upload-file alone PUTs and fails')
need(reads,
     'the authenticated index read (GET on the /helm/index.yaml route) is gone — it is the reviewed retry-churn guard; both sides of the POST/GET split stay pinned')
for c in reads:
    need(not re.search(POST, c) and '--upload-file' not in c,
         f'the index read is no longer a plain GET ({c.strip()[:100]!r}) — a POST/payload turns the duplicate-check read into a write')
PY
then
  fail "t14: see the t14 detail above"
fi
ok "t14: charts-route uploads carry -X POST (v15 route is POST-only); the instance index read remains a plain GET"

# --- t15: index-parser VALUE semantics — dependency pins must not win -------------
# Both published-index readers are pure functions of index text, and both were
# proven WRONG on that text in review (old-branch BLOCKER 3: a naive line scan
# returns traefik's upstream dependency pin 42.1.3 for a real entry whose own
# version is 1.0.103). C10 (D47.4) demotes the index from a derivation term
# to the skip-when-already-published COLLISION GUARD of the calendar walk:
# the guard reads exactly this map, so a pin-contaminated entry would either
# re-mint a published version or skip a bump that must happen — the phantom
# class is unchanged, its consumer is. t25 pins the walk arithmetic; nothing
# but this leg pins the VALUE the guard is fed. It runs the extracted carriers
# offline against fixtures mirroring the live index shape — no network, no
# live fetch.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t15: {msg}', file=sys.stderr)
        sys.exit(1)


def run_blocks(job_name):
    return [str(s.get('run', '')) for s in (jobs.get(job_name) or {}).get('steps', [])
            if isinstance(s, dict) and 'run' in s]


def ver(s):
    parts = str(s).split('.')
    if len(parts) == 3 and all(p.isdigit() for p in parts):
        return tuple(int(p) for p in parts)
    return None


def heredoc(body, tag):
    """Pull one embedded <<'TAG' ... TAG heredoc out of a run block, dedented.
    The closing TAG sits at column 0 of the parsed run text (the YAML block
    scalar's base indent is stripped with everything else)."""
    m = re.search("<<'" + tag + r"'[ ]*\n(.*?)\n" + tag + r"[ ]*(?=\n|\Z)", body, re.S)
    if not m:
        return None
    lines = m.group(1).split('\n')
    indents = [len(l) - len(l.lstrip(' ')) for l in lines if l.strip()]
    base = min(indents) if indents else 0
    return '\n'.join(l[base:] if len(l) >= base and l[base:].strip() else l
                     for l in lines)


# Fixture built from the LIVE consumer-contract index (measured
# ownyourio.github.io/SpencersLab/index.yaml, fetched 2026-11-11 for shape
# only — the suite itself never goes online). cr sorts entry keys and keeps
# dependency keys alphabetically, so `version:` lands AFTER the dependencies
# block: the parser must not let the dep pin 42.1.3 beat the entry's own
# 1.0.103 no matter which line it meets first. The `alpha` twin proves
# entry-scoping, and the `forgejo` entry is this repo's real shape
# (dependency `forgejo` 17.3.1, chart version 1.0.7, dots inside the oci://
# repository URL): a published `forgejo` chart must never resolve to the
# dependency pin the index merely mentions.
FIXTURE = """apiVersion: v1
entries:
  traefik:
  - apiVersion: v2
    appVersion: 2.11.10
    created: "2026-10-25T22:43:39.18923588Z"
    dependencies:
    - name: traefik
      repository: https://traefik.github.io/charts
      version: 42.1.3
    - name: crowdsec
      repository: https://crowdsecurity.github.io/helm-charts
      version: 0.24.2
    digest: 5cfda61b2d72dd3a0a005debedb863b1827a0c0bce8db9886dabb0f46e908f46
    name: traefik
    urls:
    - https://github.com/OwnYourIO/SpencersLab/releases/download/traefik-1.0.103/traefik-1.0.103.tgz
    version: 1.0.103
  alpha:
  - apiVersion: v2
    appVersion: 1.0.0
    created: "2026-10-25T22:43:39.18923588Z"
    dependencies:
    - name: app-template
      repository: https://bjw-s-labs.github.io/helm-charts/
      version: 9.9.9
    digest: 0000000000000000000000000000000000000000000000000000000000000000
    name: alpha
    urls:
    - https://github.com/OwnYourIO/SpencersLab/releases/download/alpha-1.0.2/alpha-1.0.2.tgz
    version: 1.0.2
  forgejo:
  - apiVersion: v2
    appVersion: "15.0.9"
    created: "2026-10-25T22:43:39.18923588Z"
    dependencies:
    - name: forgejo
      repository: oci://code.forgejo.org/forgejo-helm/forgejo
      version: 17.3.1
    digest: 0000000000000000000000000000000000000000000000000000000000000000
    name: forgejo
    urls:
    - https://github.com/OwnYourIO/SpencersLab/releases/download/forgejo-1.0.7/forgejo-1.0.7.tgz
    version: 1.0.7
"""
# The same three entries with every entry-level `version:` line removed: only
# dependency pins are left. A carrier that keys off the dep name (cr writes
# the dependency's own name inside the dep block) would report published
# versions that were never published at all.
DEP_ONLY = re.sub(r'(?m)^    version: \S+\n', '', FIXTURE)

work = tempfile.mkdtemp(prefix='forgejo-release-t15.')
try:
    fx = {}
    for tag, text in (('fixture', FIXTURE), ('dep_only', DEP_ONLY)):
        path = os.path.join(work, tag + '.yaml')
        with open(path, 'w') as f:
            f.write(text)
        fx[tag] = path

    # --- carrier A: the bump leg's stdlib-python published-index parser ---
    python_src = None
    for body in run_blocks('bump'):
        if 'python3 - ' not in body:
            continue
        src = heredoc(body, 'PY')
        if src and re.search(r'^\s*published\s*=\s*\{', src, re.M):
            python_src = src
            break
    need(python_src is not None,
         'the bump leg embeds no published-index parser (a `published = {}` scan inside a <<PY heredoc) — this leg exists to pin its VALUE semantics')

    # Read the map back through an exec-wrapper: the parser source runs
    # byte-identical (full code path, side effects included), and the probe
    # lives in the wrapper's own file — not concatenated onto the parser's
    # final statement, which would inherit its indent. The wrapper reads
    # `published` out of the executed namespace; if a future parser renames
    # the map, this leg's message says so explicitly rather than silently
    # resolving None.
    # C10 re-aim: once the carrier binds a clock stamp (argv/env), the
    # exec-wrapper must feed it a stub too — under the pre-C10 parser both
    # stubs are inert.
    stamp_names = sorted(set(re.findall(
        r'''environ(?:\.get)?[\(\[]\s*["']([A-Za-z_][A-Za-z0-9_]*)["']''', python_src))) if 'environ' in python_src else []
    stamp_env = {n: ('2026' if n.endswith('_Y') else '11' if n.endswith('_M') else '2026.11')
                 for n in stamp_names}
    for g in ('CALVER_STAMP', 'CALVER_Y', 'CALVER_M', 'CAL_STAMP', 'CAL_Y', 'CAL_M'):
        stamp_env[g] = '2026' if g.endswith('_Y') else '11' if g.endswith('_M') else '2026.11'
    parser_path = os.path.join(work, 'parser.py')
    with open(parser_path, 'w') as f:
        f.write(python_src)
    runner_path = os.path.join(work, 'runner.py')
    with open(runner_path, 'w') as f:
        f.write('import json, os, sys\n'
                'def _enc(v):\n'
                '    return ".".join(str(x) for x in v) if isinstance(v, (tuple, list)) else str(v)\n'
                'for _k, _v in ' + repr(stamp_env) + '.items():\n'
                '    os.environ.setdefault(_k, _v)\n'
                'src_path, charts_json, index_path = sys.argv[1:4]\n'
                '_s = open(src_path).read()\n'
                'sys.argv = [src_path, charts_json, index_path] + (["2026", "11"] if "sys.argv[4]" in _s else ["2026.11", "2026", "11"] if "sys.argv[3]" in _s else [])\n'
                'ns = {"__name__": "__main__"}\n'
                'exec(compile(open(src_path).read(), src_path, "exec"), ns)\n'
                'assert "published" in ns, "no top-level published map in the parser namespace"\n'
                'sys.stderr.write("@@T15@@" + json.dumps({k: _enc(v) for k, v in ns["published"].items()}) + "\\n")\n')

    def run_python(index_file):
        r = subprocess.run([sys.executable, runner_path, parser_path, '[]', index_file],
                           capture_output=True, text=True)
        need(r.returncode == 0,
             f'bump parser could not run against {os.path.basename(index_file)} ({r.stderr.strip()[-300:]!r}) — the leg runs the landed carrier as-is; fix the carrier or route the change, do not bypass it')
        m = re.search(r'@@T15@@(\{.*\})', r.stderr)
        need(m is not None,
             f'bump parser exposed no published map (@@T15@@ probe missing — parser namespace lacks the top-level `published` assignment the bump decision reads)')
        try:
            out = __import__('json').loads(m.group(1))
        except Exception:
            need(False, f'bump parser probe emitted unparsable JSON ({m.group(1)[:200]!r})')
        return {k: ver(v) for k, v in out.items()}

    got = run_python(fx['fixture'])
    need(got.get('traefik') == (1, 0, 103),
         f"bump parser: traefik resolved to {got.get('traefik')!r}, expected the ENTRY version (1,0,103) — 42.1.3 is the upstream dependency pin inside the same entry's dependencies: block (measured on the live index); the calendar walk's collision guard (C10) reads this map, and a dep-pin entry here walks N past versions that were never published")
    need(got.get('alpha') == (1, 0, 2),
         f"bump parser: alpha resolved to {got.get('alpha')!r}, expected the entry version (1,0,2) — the app-template dep pin 9.9.9 must not leak either way")
    need(got.get('forgejo') == (1, 0, 7),
         f"bump parser: forgejo resolved to {got.get('forgejo')!r}, expected (1,0,7) — its Chart.yaml is exactly this repo's real shape (dependency forgejo 17.3.1, chart 1.0.7, oci:// repository with dots in the URL); a dep-pin read as published would have the collision guard skip bumps that never happened")
    got_dep = run_python(fx['dep_only'])
    phantoms = {k: v for k, v in got_dep.items() if k in ('traefik', 'alpha', 'forgejo')}
    need(not phantoms,
         f'bump parser resolved entry names from the deps-only index ({phantoms}) — versions that were NEVER published read as published; only entry-level name+version pairs may key the lookup')

    # --- carrier B: the forgejo-publish index pre-check's awk program ---
    Q = chr(39)  # the workflow wraps the awk program in single quotes
    awk_src = None
    for body in run_blocks('forgejo-publish'):
        for m in re.finditer('awk -v c="\\$chart" -v v="\\$version" ' + Q + '(.*?)' + Q, body, re.S):
            prog = m.group(1)
            if 'name:' in prog and 'version:' in prog and ('nind' in prog or 'RLENGTH' in prog):
                awk_src = prog
    need(awk_src is not None,
         'the forgejo-publish upload step embeds no awk index pre-check pairing entry name/version by indentation (RLENGTH/nind) — the overwrite-on-repush anti-churn guard (RESEARCH B4 confirmed: Forgejo CreatePackageOrAddFileToExisting sets OverwriteExisting=true) lives or dies on this lookup')

    def awk_hit(chart, version, index_file):
        # exit 0 == the pair IS present in the index (that is how the upload
        # step reads it: already-published, so skip the re-push).
        r = subprocess.run(['awk', '-v', f'c={chart}', '-v', f'v={version}', awk_src, index_file],
                           capture_output=True, text=True)
        return r.returncode == 0, r

    for name, v in (('traefik', '1.0.103'), ('alpha', '1.0.2'), ('forgejo', '1.0.7')):
        hit, r = awk_hit(name, v, fx['fixture'])
        need(hit, f'awk pre-check does not find the real entry {name} {v} (exit {r.returncode}) — a retry would re-push and OVERWRITE the published package')
    for name, v in (('traefik', '42.1.3'), ('forgejo', '17.3.1'), ('app-template', '9.9.9'),
                    ('traefik', '9.9.9')):
        hit, _ = awk_hit(name, v, fx['fixture'])
        need(not hit,
             f'awk pre-check pairs {name} with {v} on the live-shaped fixture — that is a dependency pin (or a stale entry match bleeding across entries), not a published {name}; the guard would skip pushes that must happen and the class is exactly the bump parser contamination')
    for name, v in (('traefik', '42.1.3'), ('alpha', '9.9.9'), ('forgejo', '17.3.1')):
        hit, _ = awk_hit(name, v, fx['dep_only'])
        need(not hit,
             f'awk pre-check finds {name} {v} in the deps-only index — the lookup keys off lines that carry no entry version')
finally:
    shutil.rmtree(work, ignore_errors=True)
PY
then
  fail "t15: see the t15 detail above"
fi
ok "t15: both index carriers resolve ENTRY versions on dep-block fixtures (python bump parser + awk pre-check), never dependency pins"

# --- t16: output writes carry the GITHUB_OUTPUT/FORGEJO_OUTPUT compat idiom -----
# Forgejo exports the GITHUB_* compatibility family but the reference names
# the FORGEJO_* fallback (the same idiom build-containers.yaml writes its
# outputs with); a bare "$GITHUB_OUTPUT" write dies on any engine build that
# drops the compat export, and the detect output is exactly what must not
# vanish silently.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
IDIOM = '${GITHUB_OUTPUT:-$FORGEJO_OUTPUT}'

writes, bare = 0, []
for jn, job in jobs.items():
    for s in (job or {}).get('steps', []):
        if not isinstance(s, dict) or 'run' not in s:
            continue
        for line in str(s['run']).splitlines():
            if '>>' not in line or ('GITHUB_OUTPUT' not in line and 'FORGEJO_OUTPUT' not in line):
                continue
            writes += 1
            if IDIOM not in line:
                bare.append(f'{jn}: {line.strip()[:90]!r}')

if writes == 0:
    print('FAIL: t16: no $GITHUB_OUTPUT write found anywhere — the detect leg must publish CHARTS/HAS_CHANGES through the output file', file=sys.stderr)
    sys.exit(1)
if bare:
    print(f'FAIL: t16: output write(s) missing the "${{GITHUB_OUTPUT:-$FORGEJO_OUTPUT}}" compat idiom: {bare} — a bare $GITHUB_OUTPUT is the engine-compat bet the cf-6 workflows already refused to make', file=sys.stderr)
    sys.exit(1)
print(f'  ({writes} output write(s), all compat-guarded)')
PY
then
  fail "t16: see the t16 detail above"
fi
ok "t16: every output write uses \${GITHUB_OUTPUT:-\$FORGEJO_OUTPUT} (the cf-6 build-containers idiom); none relies on the bare GITHUB_* export"

# --- t17: the gh-pages publish rides the fetched tracking ref --------------------
# cr's pages worktree reads the LOCAL remote-tracking ref and never fetches,
# so the runtime-added publish remote must be fetched (explicit refspec)
# BEFORE cr index — and cr index must be told which remote. Without the
# fetch, cr index --push writes the index onto the FORGEJO checkout (the
# silent-wrong-publish trap the wrapper also had); pinning the ORDER keeps a
# later reorder from reintroducing it.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
rel_runs = '\n'.join(str(s.get('run', '')) for s in (jobs.get('release') or {}).get('steps', [])
                     if isinstance(s, dict) and 'run' in s)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t17: {msg}', file=sys.stderr)
        sys.exit(1)


# Command-line anchored (continuation-joining): the why-comments also NAME
# these commands, and a substring search would order against the prose.
lines = [l.strip() for l in rel_runs.splitlines()]


def cmd_line(prefix, must_contain=None):
    i = next((k for k, l in enumerate(lines) if l.startswith(prefix)
              and (must_contain is None or must_contain in l)), None)
    if i is None:
        return None
    return i


i_remote = cmd_line('git remote add publish')
i_fetch = cmd_line('git fetch publish', 'refs/heads/gh-pages:refs/remotes/publish/gh-pages')
i_index = cmd_line('cr index')
need(i_remote is not None, 'no git remote add publish — the Pages push must ride the credential-slot remote, not origin')
need(i_fetch is not None,
     'no explicit tracking-ref fetch of gh-pages through the publish remote (git fetch publish refs/heads/gh-pages:refs/remotes/publish/gh-pages) — cr builds its pages worktree from the LOCAL remote-tracking ref and never fetches it, so without this line cr index pushes to the wrong forge')
need(i_index is not None, 'no cr index invocation in the release leg')
need(i_remote < i_fetch < i_index,
     f'publish-remote fetch mis-ordered (remote add line {i_remote}, fetch line {i_fetch}, cr index line {i_index}) — the fetch must sit between adding the remote and invoking cr index')
cmd = lines[i_index]
k = i_index
while cmd.endswith('\\'):
    k += 1
    cmd += ' ' + lines[k]
need('--remote publish' in cmd,
     f'cr index does not name --remote publish ({cmd[:120]!r}) — its default remote is origin, the Forgejo checkout (the same default-origin trap the wrapper action carried)')
PY
then
  fail "t17: see the t17 detail above"
fi
ok "t17: gh-pages publishes through the credential-slot remote with its tracking ref fetched before cr index, which names --remote publish"

# --- t18: the per-object ledger chain arms (C25 re-aim of the payload era) ---
# The marker..sha / tip-only / before..sha chain arms DIE with the payload
# inputs (D66 ruling 3, D73): the per-object tags ledger answers detection,
# the helper call is the chain, and the marker survives ONLY as the
# shadow-compare input (C25-D1) until C28 removes it. Arm ORDER is still
# law: the select dual-read precedes the select arms (t48/t49), the ledger
# call follows them, the shadow emit follows the ledger answer (it compares
# against the RESULT). The payload reads (EVENT_BEFORE, the all-zero
# literal, the HEAD^ tip range) are BANNED code lines now — the delivery-
# loss class they answered is closed by the per-object pointers themselves.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
det = '\n'.join(str(s.get('run', '')) for s in (jobs.get('changes') or {}).get('steps', [])
                if isinstance(s, dict) and 'run' in s)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t18: {msg}', file=sys.stderr)
        sys.exit(1)


i_sel = det.find('forgejo.event.inputs.select')
i_ledger = det.find('forgejo-tag-state.sh changed charts HEAD')
i_shadow = det.find('shadow: marker=')
need(i_sel >= 0 and i_ledger >= 0 and i_shadow >= 0,
     'the changes-job detect body lacks the ledger chain (helper `changed charts HEAD`) or the shadow-compare emit — C25-D66-3 replaces the payload chain with the helper call, C25-D1 adds the shadow window')
need(i_sel < i_ledger < i_shadow,
     f'arm ORDER drifted (select read @ {i_sel}, ledger call @ {i_ledger}, shadow emit @ {i_shadow}) — select arms precede the per-object chain (D21/D28 order held through the cutover) and the shadow compares against the ledger RESULT, so it follows it')
need('LEGACY' in det and 'EVENT_MARKER' in det,
     'the shadow comparison never derives the legacy marker set from the resolver output — C25-D1 keeps the resolver alive as the shadow input ONLY (D73); a shadow that cannot speak is a blind C28 decision')
# The payload-era arms are dead law: banned as CODE, comments may narrate.
code = '\n'.join(l for l in det.splitlines() if not l.lstrip().startswith('#'))
for dead in ('HEAD^', '0000000000000000000000000000000000000000', 'EVENT_BEFORE'):
    need(dead not in code,
         f'the detect body still carries the payload-era token {dead!r} as a code line — the marker/before/tip-only arms retired with the payload inputs (D66/D73); the marker ref lives only in the shadow LEGACY computation via EVENT_MARKER')
need('-- charts/' in code and "cut -d'/' -f2" in code,
      'the charts/ filter moved — cut -d/ -f2 + DNS-safe + Chart.yaml gate stay EXACTLY (the belt re-gates the helper answer; C03 AC5 stands through the cutover)')
need("grep -E '^[a-z0-9]+(-[a-z0-9]+)*$'" in code,
     'the DNS-safe name gate left the detect body — the belt re-gates EVERY ledger item before the matrix sees it (C03 AC5)')
PY
then
  fail "t18: see the t18 detail above"
fi
ok "t18: chain arms route marker→tip-only(announce)→loud-die-on-empty→before..sha, in order, with the charts/ filter and DNS-safe/Chart.yaml gates byte-stable (C14 re-aim; t31/t30 replay it executed)"

# --- t19: the toolchain rides the baked job image — nothing installs, and the vacated slots stay empty ---
# Fix-round flip of the runtime-cr contract (C07, D37/D38/D43): the pin pair
# migrated to the C05 Dockerfile ARGs and the workflow env block died with it.
# D43 retired the replacement presence-check steps too, so what is pinned
# here is absence-of-installs plus presence-of-WORK: the real cr/helm
# invocations ARE the toolchain check (a mis-baked image dies on them with
# command-not-found — loud, early), and the literal bans are what keep a
# download from creeping back into any lane.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw) or {}
jobs = doc.get('jobs') or {}
env = doc.get('env') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t19: {msg}', file=sys.stderr)
        sys.exit(1)


for key in ('CR_VERSION', 'CR_SHA256', 'RELEASES_HOST'):
    need(key not in env,
         f'the top-level env still carries {key} — the cr pin pair lives in the containers/forgejo-runner Dockerfile ARGs now (D37/D38)')
# File-wide, comments included: every literal that described a run-time
# download. chart-releaser_ is the underscore asset-naming form precisely so
# prose may still name the helm/chart-releaser depName.
for lit in ('CR_VERSION', 'CR_SHA256', 'RELEASES_HOST', '1.10.1',
            'ce46baf9975d10193b7070b2b7406750c3f664181e36df3f3bbb4a00be40dc1b',
            'get.helm.sh', 'chart-releaser_', 'cr.tar.gz', '.cr-bin'):
    need(lit not in raw,
         f'{lit!r} appears in the file — the bake retired every run-time install fact; a survivor re-arms the egress class that killed the first fire (D33)')
for jn, job in jobs.items():
    steps = [s for s in ((job or {}).get('steps') or []) if isinstance(s, dict)]
    for s in steps:
        name = str(s.get('name', ''))
        need(not re.search(r'set up helm|install cr|verify toolchain|toolchain (check|presence)', name, re.I),
             f'{jn}: step {name!r} is an installer or presence-check step — D43 rules the vacated slots EMPTY')
    blob = '\n'.join(str(s.get('run', '')) for s in steps)
    need('helm version' not in blob and 'cr --version' not in blob,
         f'{jn}: a run block gates on helm version / cr --version — presence assertions retired with the Verify steps (D43)')


def runs(jn):
    return '\n'.join(str(s.get('run', '')) for s in ((jobs.get(jn) or {}).get('steps') or [])
                     if isinstance(s, dict))


tb, rel, fj = runs('test-build'), runs('release'), runs('forgejo-publish')
# C04: the inline helm repo-add work (dependency list + repo add) moved
# verbatim into scripts/forgejo-helm-repo-add.sh; its presence is the
# script invocation (t6 pins the one-per-job shape, t21 the contract).
SCRIPT = 'bash scripts/forgejo-helm-repo-add.sh'
for cmd in ('helm dependency update', 'helm lint', 'helm package'):
    need(cmd in tb,
         f'test-build no longer runs {cmd!r} — the flip cannot be satisfied by deleting the work the baked helm serves')
for cmd in (SCRIPT, 'cr package', 'cr upload', 'cr index'):
    need(cmd in rel,
         f'release no longer runs {cmd!r} — the invocation sites are the de-facto toolchain check (D43); the repo-add work rides the extracted script (C04)')
for cmd in (SCRIPT, 'cr package'):
    need(cmd in fj,
         f'forgejo-publish no longer runs {cmd!r} — same law on the instance leg (C04)')
PY
then
  fail "t19: see the t19 detail above"
fi
ok "t19: no cr env pair, no install/pin literals, no installer or presence-check steps anywhere; every baked helm/cr invocation site of the shipped contract still runs (the repo-add work rides the C04-extracted script)"

# --- t20: the bump leg's published-index fetch is retry-hardened (D37) -------
# The one egress the bake cannot retire: the bump loop reads the PUBLISHED
# INDEX — data, not a tool — so it rides bounded hardening instead of the
# bare fetch that would let a transient Pages failure empty the bump.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}
blob = '\n'.join(str(s.get('run', '')) for s in ((jobs.get('bump') or {}).get('steps') or [])
                 if isinstance(s, dict))


def need(cond, msg):
    if not cond:
        print(f'FAIL: t20: {msg}', file=sys.stderr)
        sys.exit(1)


flat = re.sub(r'\\\n[ \t]*', ' ', blob)
fetch = [l for l in flat.splitlines() if 'curl' in l and 'PUBLISHED_INDEX' in l]
need(fetch,
     'the bump leg no longer curls $PUBLISHED_INDEX — the published-index data read is part of the shipped bump contract (the t7 loop and the t15 parser depend on it)')
for l in fetch:
    need('--retry' in l,
         f'the published-index fetch lacks --retry: {l.strip()[:120]!r}')
PY
then
  fail "t20: see the t20 detail above"
fi
ok "t20: the bump leg's published-index curl carries --retry (the un-bakeable data egress gets bounded hardening, D37)"



# --- t21: script CONTRACT — completeness re-pointed at scripts/forgejo-helm-repo-add.sh (C04, D45 teeth + executed battery) ---
# The D45 completeness law (cf-77 r2: a print block ending in a program
# terminator registers only each chart's FIRST URL-shaped row, and cr
# package's lock-driven Build dies on the rest) now pins the extracted
# script: the awk program is read from scripts/forgejo-helm-repo-add.sh,
# the script is EXECUTED end-to-end against a stub helm recording argv
# (the carrier-replay pattern, shim-on-PATH) over the D45 fixture set +
# the four victim charts' Chart.lock rows, and the next->exit mutation
# proves the completeness teeth bite.
if ! python3 - <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

SCRIPT = 'scripts/forgejo-helm-repo-add.sh'
if not os.path.exists(SCRIPT):
    print(f'FAIL: t21: {SCRIPT} does not exist (C04 task 3 extracts the triple-duplicated repo-add loop there) — the script contract is unpinnable until it lands', file=sys.stderr)
    sys.exit(1)

text = open(SCRIPT).read()
lines = text.splitlines()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t21: {msg}', file=sys.stderr)
        sys.exit(1)


# Convention pins (C04 AC3: the header follows the forgejo-container-detect.sh
# convention — pure shell + coreutils, set -eu, the die() shape).
need(lines and lines[0] == '#!/usr/bin/env bash',
     'the script does not open with the env bash shebang (the detect-script convention, C04 AC3)')
need(any(l.strip() == 'set -eu' for l in lines),
     'the script carries no bare `set -eu` line (C04 task 3; the detect-script fail-fast shape — a failed helm repo add must die loud, not spin)')
need(re.search(r'\bdie\(\)\s*\{', text) is not None,
     'the script carries no die() shape (the forgejo-container-detect.sh convention, C04 Notes)')

m = re.search(r"awk '([^']*)'", text)
need(m is not None and 'helm dependency list' in text,
     'no awk scan carrier on a `helm dependency list` line — the URL-shaped-field scan is missing')
prog = m.group(1) if m else ''
need('^(https?|oci|file' in prog,
     'the script lost the awk URL-shaped-field scan (cf-77/D45 per-row contract: first URL-shaped field of each row; an empty-REPOSITORY row must shift the STATUS word out, not into a registered name)')
# The oci:// skip may live at the awk level (^oci:// in the scan) or the
# shell level (a [[ ! "$url" =~ ^oci:// ]] guard, the cf-77/D45 shipped
# shape); the executed OCI_BOTH battery below is the real tooth either way.
need('oci://' in text and 'helm repo add' in text,
     'the script carries no oci:// skip (awk scan or shell guard) or the `helm repo add` call — registry deps must be scanned then kept out of helm repo add')

HDR = 'NAME\tVERSION\tREPOSITORY\tSTATUS'


def fixture(rows):
    return HDR + '\n' + ''.join(r + '\n' for r in rows) + '\n'


# Fixtures: live-measured `helm dependency list` column shapes (the D45
# fixture set, byte-stable from fix round 2; helm 3.22.1 keeps the rows +
# trailing blank the shipped `tail +2 | head -n -1` arithmetic eats).
BASE = fixture(['argo-cd\t10.18.2\thttps://argoproj.github.io/argo-helm\tmissing',
               'cert-manager\tv1.21.3\thttps://charts.jetstack.io\tmissing',
               'gateway-api-crds\t1.2.5\thttps://charts.christianhuth.de\tmissing'])
BASE_PAIRS = [('argo-cd', 'https://argoproj.github.io/argo-helm'),
              ('cert-manager', 'https://charts.jetstack.io'),
              ('gateway-api-crds', 'https://charts.christianhuth.de')]
SINGLE = fixture(['loki\t7.5.0\thttps://grafana.github.io/helm-charts\tmissing'])
SINGLE_PAIRS = [('loki', 'https://grafana.github.io/helm-charts')]
EMPTY_REPO = fixture(['bjw-common\t9.9.9\thttps://bjw-s-labs.github.io/helm-charts/\tmissing',
                     'local-sub\t1.0.0\t\tmissing'])
EMPTY_REPO_PAIRS = [('bjw-common', 'https://bjw-s-labs.github.io/helm-charts/')]
OCI_BOTH = fixture(['toolhive-operator-crds\t0.56.0\toci://ghcr.io/stacklok/toolhive\tmissing',
                   'toolhive-operator\t0.56.0\toci://ghcr.io/stacklok/toolhive\tmissing'])
OCI_BOTH_PAIRS = []  # the ^oci:// skip keeps both rows out of helm repo add
ZERO_DEP = 'WARNING: no dependencies at charts/zerochart/charts\n'
ZERO_DEP_PAIRS = []

VICTIMS = ('base', 'k8s-monitoring', 'postiz', 'traefik')
problems = []


def run_case(script_text, text_in):
    # One chart dir per case; the (possibly mutated) script runs in a sandbox
    # with a stub helm on PATH recording every argv; the `helm repo add`
    # pairs are the assertion surface.
    sb = tempfile.mkdtemp(prefix='forgejo-t21-')
    try:
        shim = os.path.join(sb, 'shim')
        os.makedirs(shim)
        fix = os.path.join(sb, 'fix', 'c.rows')
        os.makedirs(os.path.dirname(fix))
        with open(fix, 'w') as f:
            f.write(text_in)
        os.makedirs(os.path.join(sb, 'charts', 'c'))
        log = os.path.join(sb, 'helm.log')
        stub = os.path.join(shim, 'helm')
        with open(stub, 'w') as f:
            f.write('#!/bin/sh\n'
                    f'printf \'helm %s\\n\' "$*" >> "{log}"\n'
                    f'if [ "$1" = "dependency" ]; then cat "{fix}" 2>/dev/null; fi\n'
                    'exit 0\n')
        os.chmod(stub, 0o755)
        sp = os.path.join(sb, 'repo-add.sh')
        with open(sp, 'w') as f:
            f.write(script_text)
        os.chmod(sp, 0o755)
        e = os.environ.copy()
        e['PATH'] = shim + os.pathsep + e['PATH']
        r = subprocess.run(['bash', sp], cwd=sb, capture_output=True, text=True, env=e, timeout=60)
        got = []
        if os.path.exists(log):
            for l in open(log).read().splitlines():
                if l.startswith('helm repo add '):
                    rest = l[len('helm repo add '):].split(' ', 1)
                    if len(rest) == 2:
                        got.append((rest[0], rest[1]))
        return r, got
    finally:
        shutil.rmtree(sb, ignore_errors=True)


# Green-reachability premise (round-6 law): the compliant shape must PASS and
# the exit-mutant must RED before the real script drives the verdict.
need(prog.count('next') >= 1,
     f'premise: the awk program carries no `next` terminator ({prog!r}) — the next-not-exit law (cf-77/D45) is absent; the mutation anchor has nothing to bite')
mutant = text.replace(' next }', ' exit }', 1)
need(mutant != text,
     'premise: the next->exit mutation did not bite (the ` next }` anchor shape moved) — a probe that cannot bite proves nothing')

r0, g0 = run_case(text, BASE)
if r0.returncode != 0:
    need(False, f'premise: the COMPLIANT script reds its own 3-URL-row battery (exit {r0.returncode}, {(r0.stderr.strip() or r0.stdout.strip())[-120:]!r}) — the leg is unsatisfiable as written; re-aim before blaming dev')
if g0 != BASE_PAIRS:
    need(False, f'premise: the compliant script emitted {g0!r} on the 3-URL-row fixture, expected {BASE_PAIRS!r} — the battery cannot be green on the compliant shape; re-aim before blaming dev')
r1, g1 = run_case(mutant, BASE)
if r1.returncode == 0 and (g1 == BASE_PAIRS or len(g1) >= len(BASE_PAIRS)):
    need(False, f'premise: the next->exit mutant still emits {g1!r} (expected a truncated set) — the completeness tooth is vacuous, fix the leg before blaming dev')

# The executed contract battery (C04 Tests): one chart dir per case, the real
# script, the stub helm recording argv.
for label, txt, want in (
    ('base 3-URL-row fixture', BASE, BASE_PAIRS),
    ('single-row fixture', SINGLE, SINGLE_PAIRS),
    ('oci-only fixture (skipped)', OCI_BOTH, OCI_BOTH_PAIRS),
    ('empty-REPOSITORY row fixture', EMPTY_REPO, EMPTY_REPO_PAIRS),
    ('zero-dependency chart (no-op)', ZERO_DEP, ZERO_DEP_PAIRS),
):
    r, got = run_case(text, txt)
    if r.returncode != 0:
        problems.append(f'{label}: the script exited {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the contract run must be clean under set -eu')
        continue
    missing = [p for p in want if p not in got]
    extra = [p for p in got if p not in want]
    if missing or extra:
        problems.append(f'{label}: emitted {got!r} — '
                       + (f'missing {missing!r} — ' if missing else '')
                       + (f'unexpected {extra!r} — ' if extra else '')
                       + 'the D45 per-row contract is violated')

# AC2 derivation: the repo set the script derives must cover every http(s)
# URL of each victim chart's Chart.lock (D45; the lockfiles are the fixture
# source, so a future multi-row chart is covered by derivation, not
# enumeration).
for chart in VICTIMS:
    deps = yaml.safe_load(open('charts/' + chart + '/Chart.lock'))['dependencies']
    rows = [d['name'] + '\t' + str(d['version']) + '\t' + d['repository'] + '\tmissing'
           for d in deps]
    r, got = run_case(text, fixture(rows))
    if r.returncode != 0:
        problems.append(f'{chart}: the script exited {r.returncode} on the Chart.lock-derived fixture ({(r.stderr.strip() or r.stdout.strip())[-120:]!r})')
        continue
    emitted = {u for _, u in got}
    lock_http = {d['repository'] for d in deps
                 if d['repository'].startswith(('http://', 'https://'))}
    gap = sorted(lock_http - emitted)
    if gap:
        problems.append(f'{chart}: Chart.lock URLs never registered: {", ".join(gap)}')

if problems:
    print('FAIL: t21: the extracted repo-add script is INCOMPLETE or out of contract — offenders:', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t21: see the t21 detail above"
fi
ok "t21: scripts/forgejo-helm-repo-add.sh carries the detect-script convention (shebang/set -eu/die) and the cf-77/D45 recipe; executed over a stub helm it emits every URL-shaped row (base 3-of-3, single 1, oci-only skipped, empty-REPOSITORY row silent, zero-dep no-op), covers every http(s) Chart.lock URL of the four victim charts, and the next->exit mutation reddens the 3-URL-row battery (C04 AC3, D45 teeth re-pointed)"

# --- t22: the bump job's lock self-heal pin (C09, D47.1) -------------------------
# One drifted Chart.lock poisons EVERY fire: cr package Build()s every chart
# every run, so the heal must be full-tree, must run on the REMOTE tip (after
# the reset — heal decisions may never ride the event checkout's stale tree),
# must precede the version derivation, and must land the locks in the SAME
# bump commit (the top-level version: is outside helm's digest inputs, so
# bump+heal in one commit is digest-safe by construction). Static carrier pin
# (t21/t15 idiom); red at HEAD: the loop does not exist yet.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('bump') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'refs/remotes/origin/main' in b and 'python3' in b), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t22: {msg}', file=sys.stderr)
        sys.exit(1)


need(body is not None, 'the bump job has no run block combining the main-tip reset with the python derivation — nothing to pin the heal into')
code = [(i, l) for i, l in enumerate(body.splitlines()) if not l.lstrip().startswith('#')]

reset_i = next((i for i, l in code if 'git reset --hard refs/remotes/origin/main' in l), None)
py_i = next((i for i, l in code if 'python3' in l), None)
need(reset_i is not None and py_i is not None, 'reset/python3 anchors missing from the bump step')

# (a) full-tree regen: a charts/*/Chart.lock-glob loop running the regen verb
loop_i = next((i for i, l in code if re.search(r'\bfor\s+[A-Za-z_]\w*\s+in\s+charts/\*/Chart\.lock\b', l)), None)
need(loop_i is not None, 'no `for <v> in charts/*/Chart.lock` heal loop in the bump step — the full-tree self-heal (D47.1) is not in place; glob-gated by design (charts without a lock are skipped, zero-dep charts no-op)')
end = next((i for i, l in code if i > loop_i and re.search(r'\bdone\b', l)), code[-1][0])
window = '\n'.join(l for i, l in code if loop_i <= i <= end)
need('helm dependency update' in window, 'the Chart.lock glob loop does not invoke `helm dependency update` — that is the only regen verb (no --force-update exists on the dep subcommands)')

# (b) placement: on the remote tip, before the version rewrite
need(loop_i > reset_i, f'the heal loop sits at line {loop_i}, reset at {reset_i} — healing BEFORE the main-tip reset lets a stale event checkout decide what is drifted')
need(loop_i < py_i, f'the heal loop sits at line {loop_i}, python3 derivation at {py_i} — locks must be healed before versions are derived from the tree')

# (c) locks staged next to the bumped Chart.yamls
need(any('git add' in l and 'Chart.lock' in l for _, l in code),
     'no git add line covers Chart.lock — a healed lock that is never staged cannot ride the bump commit')

# (d) commit guarded on staged content (a fresh-tree fire must not mint an
# empty commit under set -euo pipefail; helm itself skips byte-equal writes)
commit_i = next((i for i, l in code if 'git commit' in l), None)
need(commit_i is not None, 'no git commit in the bump step')
cl = next(l for i, l in code if i == commit_i)
guard_inline = re.search(r'git\s+diff\s+--cached\s+--quiet\s*\|\|\s*git commit', cl)
prev = [l for i, l in code if commit_i - 3 <= i < commit_i]
guard_block = any(re.search(r'if\s+!?\s*git\s+diff\s+--cached\s+--quiet', p) for p in prev)
need(guard_inline or guard_block,
     f'the bump commit is unguarded ({cl.strip()[:80]!r}) — `git diff --cached --quiet || git commit` (or the if-block twin) is required so a no-op heal stages nothing and fires nothing')

# (e) message names BOTH sets when the heal set is non-empty
need(any('chore(release): bump' in l for _, l in code),
     'the commit message no longer heads with `chore(release): bump <bumped>` (D17-era head, kept per C09.md)')
need(any('+ heal' in l for _, l in code),
     'the message construction never appends ` + heal <healed-locks>` — the heal set must be named when non-empty (the message shape is pinned from C09 onward)')
need(any(re.search(r'\[\s*-n\s+[^\]]*heal', l, re.I) for _, l in code),
     'the heal-set append is unconditional or unguarded — the + heal segment must ride a non-empty test of the heal set')

# (f) C14b FINDING-2 belt on the NON-DEBUG arm: the piped loop death must
# become a CHART-NAMED, log-tailed, same-red exit. Posture unchanged (red,
# no retries, re-fire recovers — D47.1); only VISIBILITY moves. The DEBUG
# arm stays byte-free of redirects (its output is already visible — the bug
# class does not exist there, Task 2).
dbg_m = re.search(r'(?m)^(\s*)if \[ "\$\{\{ ?vars\.DEBUG ?\}\}" = "true" \]; then\s*$', body)
need(dbg_m is not None, 'no line-anchored DEBUG guard on the heal block — the (f) pins slice the two arms by it')
lines_ = body.split('\n')
i0 = next(i for i, l in enumerate(lines_) if l == dbg_m.group(0).rstrip())
depth, else_i, end_i = 0, None, None
for i in range(i0, len(lines_)):
    s = lines_[i].strip()
    if re.match(r'^if\b.*\bthen$', s):
        depth += 1
    elif s == 'else' and depth == 1:
        else_i = i
    elif s == 'fi':
        depth -= 1
        if depth == 0:
            end_i = i
            break
need(else_i is not None and end_i is not None and end_i > else_i,
     'the DEBUG/else two-arm split is not parseable (if/else/fi shape drifted) — the belt legs cannot pin an unpinnable block')
else_arm = '\n'.join(lines_[else_i + 1:end_i])
debug_arm = '\n'.join(lines_[i0 + 1:else_i])
need(': > self-heal.log' in else_arm or ': >self-heal.log' in else_arm,
     'the non-DEBUG arm never truncates self-heal.log at its start — D46(7): the retry re-runs this block; appending across attempts mixes two failures into one tail and the attribution lies')
need(re.search(r'if !\s*helm dependency update\s.*>> ?self-heal\.log 2>&1; then', else_arm),
     'the per-lock call is not wrapped in `if ! helm dependency update ... >> self-heal.log 2>&1; then` — FINDING-2: under set -e the bare piped death prints NOTHING (run #427 showed only attempt+reset lines); the wrapper is the visibility fix')
need('FAILED' in else_arm and re.search(r'printf .*>&2', else_arm) and 'helm dependency update' in else_arm,
     'the failure path lacks the chart-named FAILED line on stderr — the red must say WHICH chart (D45 FINDING-2)')
need(re.search(r'tail -n 20 self-heal\.log >&2', else_arm),
     'the failure path lacks the BOUNDED tail (tail -n 20 to stderr) — readable logs, bounded echo (D46(7), the D35(4)/[26] family applied to logs)')
need(re.search(r'\bexit 1\b', else_arm),
     'the failure path lacks an explicit exit 1 — same-red-as-set-e is deliberate posture (D47.1: no retries; do not soften)')
need('n_heal' in else_arm and 'self-heal: $n_heal lock(s) updated' in else_arm,
     'the n_heal counter or the calm echo vanished from the non-DEBUG arm — the SUCCESS path stays itself; only the failure path changed')
need('>' not in debug_arm.replace('->', ''), 'the DEBUG arm gained a redirect — the belt must NOT be ported there (Task 2: no redirect means no bug class; byte-untouched is the requirement)')
PY
then
  fail "t22: see the t22 detail above"
fi
ok "t22: bump heals full-tree after the main-tip reset and before the derivation, stages the locks in the guarded single bump commit, names the heal set in the message, and (C14b (f)) the non-DEBUG arm carries the FINDING-2 belt — log truncation, the if ! helm wrapper, chart-named FAILED on stderr, tail -n 20, explicit exit 1, the unchanged success path, and a redirect-free DEBUG arm"

# --- t23: the test-build build->update flip (C09, D47.2) ------------------------
# Job order is test-build -> bump: a smoke that ABORTS on drift (dependency
# build digest-checks before any download) makes the self-heal unreachable on
# exactly the drift-carrying push. The smoke flips to the ephemeral heal; the
# repo-side drift signal moves to t24, which runs pre-merge. Red at HEAD.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
step = next((s for s in (jobs.get('test-build') or {}).get('steps', [])
             if isinstance(s, dict) and 'helm lint' in str(s.get('run', ''))), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t23: {msg}', file=sys.stderr)
        sys.exit(1)


need(step is not None, 'test-build has no smoke step running helm lint — the step the flip re-truths is gone')
run = str(step.get('run', ''))
need('helm dependency update "charts/${{ matrix.chart }}"' in run,
     'the Lint-and-package-smoke does not run `helm dependency update "charts/${{ matrix.chart }}"` — the flip (D47.2) heals ephemerally on the matrix copy instead of aborting on drift')
need('helm lint' in run and 'helm package' in run,
     'the flip may not delete the work: lint + package stay in the smoke')
for l in raw.splitlines():
    if l.lstrip().startswith('#'):
        continue
    need('helm dependency build' not in l,
         f'a code line still invokes the aborting verb ({l.strip()[:90]!r}) — dependency build must end up absent from every code line file-wide (the aborting leg is the self-heal-unreachable defect)')
PY
then
  fail "t23: see the t23 detail above"
fi
ok "t23: test-build re-negotiates (dependency update) with lint+package intact; the aborting verb appears on zero code lines file-wide"

# --- t24: hermetic full-tree lock consistency (C09 AC1/D47.3) -------------------
# cf-135's dev-forgejo-runner t10 contract (the lock must resolve to the
# Chart.yaml) made OFFLINE and FULL-TREE: no helm, no network — pure
# committed-state projection. Red at HEAD naming exactly {charts/base,
# charts/traefik, charts/traefik-zerotrust} (the drift trio RESEARCH item 83
# measured); green once C09's regeneration merges; t10 stays the live-helm
# witness untouched (one branch one concern).
if ! python3 - <<'PY'
import glob, os, re, sys, yaml

EXACT = re.compile(r'^v?\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?$')


def project(entry, keys):
    # Go omitempty mirror: absent/empty-string/empty-list drop out, an
    # explicit false stays — a value is a value.
    return {k: entry[k] for k in keys if entry.get(k) is not None and entry.get(k) != '' and entry.get(k) != []}


offenders = []
for cy in sorted(glob.glob('charts/*/Chart.yaml')):
    d = os.path.dirname(cy)
    deps = (yaml.safe_load(open(cy)) or {}).get('dependencies') or []
    if not deps:
        continue
    lock_p = os.path.join(d, 'Chart.lock')
    if not os.path.exists(lock_p):
        offenders.append(f'{d}: Chart.yaml declares dependencies but carries no Chart.lock (build would silently mirror update)')
        continue
    lock = yaml.safe_load(open(lock_p)) or {}
    entries = lock.get('dependencies') or []
    if not str(lock.get('digest', '')).startswith('sha256:'):
        offenders.append(f'{d}: Chart.lock carries no sha256 digest: field (not a helm-written lock)')
    # Helm v3 serializes name/repository/version into lock entries; the other
    # chart.Dependency fields (alias/tags/condition/enabled/import-values)
    # enter the digest from the Chart.yaml side only. Project both sides onto
    # the union the lock actually carries so the check stays true against
    # today's format and self-adapts if helm ever serializes more.
    keys = sorted({'name', 'version', 'repository'} | {k for e in entries for k in e if project(e, [k])})
    want = [project(e, keys) for e in deps]
    got = [project(e, keys) for e in entries]
    for e in deps:
        v = str(e.get('version', ''))
        if not EXACT.match(v):
            offenders.append(f'{d}: dependency {e.get("name")} pins {v!r} — not an exact resolved version; a range pin makes resolved-lock != constraint by design and must be RE-DESIGNED, not silently drifted (RESEARCH 1207-1211)')
    if got != want:
        offenders.append(f'{d}: Chart.lock projects to {got}, Chart.yaml to {want} — helm hashes exactly this serialized-field pair, so dependency build would abort on this delta')

if offenders:
    print('FAIL: t24: committed Chart.lock files disagree with their Chart.yaml '
          'dependency declarations (position, name, version, repository field-wise; '
          'the trio heals in C09, every future drift-source is caught pre-merge):', file=sys.stderr)
    for o in offenders:
        print('  ' + o, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t24: see the t24 detail above"
fi
ok "t24: every Chart.yaml dependency declaration projects field-wise onto its committed Chart.lock, full-tree, hermetic (digest+generated headers present, all pins exact)"

# --- t25: the calendar walk — static pins + executed battery (C10, D47.4/D49) ----
# The owner's scheme: `2026.11.1++` with N derived LOCALLY from the tree + one
# clock stamp per run; the published index demotes to a collision guard. The
# Masterminds trap is the load-bearing part: NewVersion rejects leading zeros,
# so `2026.07.1` is INVALID semver and dies at helm package (the D15 lesson
# reborn, RESEARCH 1178-1184 [88]) — `date -u +%Y.%-m` plus a numeric
# round-trip must make the padded form unproducible. Red at HEAD: no stamp,
# no walk arms, the derivation is still max(tree, published)+1.
if ! python3 - "$WF" <<'PY'
import json, os, re, shutil, subprocess, sys, tempfile, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('bump') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'refs/remotes/origin/main' in b and 'python3' in b), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t25: {msg}', file=sys.stderr)
        sys.exit(1)


need(body is not None, 'no bump derivation step to calendarize')
code = '\n'.join(l for l in body.splitlines() if not l.lstrip().startswith('#'))

# --- static calendar pins (C10.md t25) ---
stamps = [l for l in code.splitlines() if 'date' in l and re.search(r'\+?%Y', l)]
need(len(stamps) == 1 and '+%Y.%-m' in stamps[0],
     f'the bump step carries {len(stamps)} clock-stamp line(s), expected exactly one `date -u +%Y.%-m` (one stamp per run like build-containers\'s month= law; UNPADDED month is the Masterminds law, D47.4)')
for bad in ('+%Y.%m', '02d', '%.2d', 'strftime'):
    need(bad not in code,
         f'a zero-pad spelling ({bad!r}) survives on code lines — a padded stamp renders invalid semver (2026.07.1) and dies at helm package; the trap must be unproducible')

heredoc = re.search(r"<<'PY'[ ]*\n(.*?)\nPY[ ]*(?=\n|\Z)", body, re.S)
need(heredoc is not None, 'the bump step no longer embeds its derivation heredoc')
src = heredoc.group(1)
need(('sys.argv[3]' in src) or ('environ' in src),
     'the python block reads no stamp binding (sys.argv[3] or os.environ) — the one-shot stamp must be PASSED to the derivation, never recomputed inside it')
need(re.search(r'\(\s*Y\s*,\s*M\s*,\s*0\s*\)', src) and re.search(r'(?:raise|SystemExit)[^\n]*ahead', src, re.S),
     'no fail-loud arm for tree > (Y, M, 0) — the walk must REFUSE to walk backwards (never re-mint below the clock), not clamp')
need('def ver(' in src and 'len(parts) == 3' in src and 'isdigit' in src,
     'ver() is no longer the 3-part tuple parser — 4-digit calendar majors ride the same comparison (RESEARCH 1192-1194)')
need('name, name_indent = m.group(1), indent' in src and 'indent == name_indent' in src,
     'the same-indent pairing parser block moved — t15 pins its VALUE semantics and C10 keeps it verbatim as the collision-guard feed')

# --- executed walk battery (C10.md t26 cases (i)-(viii)) ---
mode = 'argv' if 'sys.argv[3]' in src else 'env'
env_names = sorted(set(re.findall(r'''environ(?:\.get)?[\(\[]\s*["']([A-Za-z_][A-Za-z0-9_]*)["']''', src))) if mode == 'env' else []
if mode == 'env':
    need(bool(env_names), 'environ is mentioned but no os.environ[...] variable name is discoverable — the leg cannot stub the stamp')

def write_case(root, name, tree, published):
    os.makedirs(os.path.join(root, 'charts', name), exist_ok=True)
    with open(os.path.join(root, 'charts', name, 'Chart.yaml'), 'w') as f:
        f.write(f'apiVersion: v2\nname: {name}\nversion: {tree}\n')
    idx = os.path.join(root, 'published-index.yaml')
    lines = ['apiVersion: v1', 'entries:']
    for k, v in published.items():
        lines += [f'  {k}:', '  - apiVersion: v2', f'    name: {k}', f'    version: {v}']
    with open(idx, 'w') as f:
        f.write('\n'.join(lines) + '\n')
    return idx


parser = os.path.join(tempfile.gettempdir(), 'r4t25-carrier.py')
work = []
problems = []
CASES = [
    # name,            tree,        published,           stamp,  expect
    ('samemonth',      '2026.11.3', {},                  ('2026', '11'), '2026.11.4'),   # (i)
    ('rollover',       '2026.10.5', {},                  ('2026', '11'), '2026.11.1'),   # (ii)
    ('legacyjump',     '1.0.203',   {},                  ('2026', '11'), '2026.11.1'),   # (iii)
    ('aheadtree',      '2027.1.2',  {},                  ('2026', '11'), None),          # (iv) FAIL LOUD
    ('collision',      '2026.11.1', {'collision': '2026.11.3'}, ('2026', '11'), '2026.11.4'),   # (v)
    ('indexnotderiv',  '1.0.203',   {'indexnotderiv': '2026.10.9'}, ('2026', '11'), '2026.11.1'),  # (vi)
    ('padtrap',        '1.0.5',     {},                  ('2026', '07'), '2026.7.1'),    # (vii)
    ('yearroll',       '2026.12.4', {},                  ('2027', '1'), '2027.1.1'),     # (viii)
]
try:
    with open(parser, 'w') as f:
        f.write(src)
    for name, tree, published, (ys, ms), expect in CASES:
        root = tempfile.mkdtemp(prefix='forgejo-release-t25.')
        work.append(root)
        idx = write_case(root, name, tree, published)
        cmd = [sys.executable, parser, json.dumps([name]), idx]
        if mode == 'argv':
            # C10.md prices "argv or env"; argv shapes may be one stamp string
            # (argv[3]="Y.M") or split vars (argv[3]=Y, argv[4]=M) — the form
            # is read off the carrier itself so both legal dev shapes run.
            if re.search(r'sys\.argv\[4\]', src):
                cmd += [ys, ms]
            else:
                cmd += [f'{ys}.{ms}', ys, ms]
        env = os.environ.copy()
        for var in list(env_names) + ['CALVER_STAMP', 'CALVER_Y', 'CALVER_M', 'CAL_STAMP', 'CAL_Y', 'CAL_M']:
            if var.endswith('_Y'):
                env[var] = ys
            elif var.endswith('_M'):
                env[var] = ms
            else:
                env[var] = f'{ys}.{ms}'
        r = subprocess.run(cmd, cwd=root, capture_output=True, text=True, env=env)
        if expect is None:
            # (iv): must die LOUD, naming the chart — a silent skip would let
            # a clock-skew push walk released versions backwards.
            if r.returncode == 0:
                cur = re.search(r'(?m)^version: (\S+)$', open(os.path.join(root, 'charts', name, 'Chart.yaml')).read())
                problems.append(f'{name} (tree-ahead): exit 0 with version {cur.group(1) if cur else "?"!r} — the walk refused to fail loud on tree > clock stamp')
            elif name not in (r.stderr + r.stdout):
                problems.append(f'{name} (tree-ahead): nonzero exit but never names the chart ({(r.stderr.strip()[-160:] or r.stdout.strip()[-160:])!r})')
            continue
        if r.returncode != 0:
            problems.append(f"{name} ({tree} @ {ys}.{ms}): exit {r.returncode} ({(r.stderr.strip()[-160:] or r.stdout.strip()[-160:])!r}), expected {expect}")
            continue
        cur = re.search(r'(?m)^version: (\S+)$', open(os.path.join(root, 'charts', name, 'Chart.yaml')).read())
        got = cur.group(1) if cur else '<none>'
        if got != expect:
            problems.append(f'{name} ({tree} @ {ys}.{ms}, published={published or "-"}): wrote {got!r}, expected {expect!r} — strict string equality is the padding defense too (2026.07.1 != 2026.7.1 is the Masterminds trap)')
finally:
    for root in work:
        shutil.rmtree(root, ignore_errors=True)
    if os.path.exists(parser):
        os.unlink(parser)

if problems:
    print('FAIL: t25: the bump derivation does not implement the calendar walk (D47.4 '
          'local-N rule: same-month N+1, tree<(Y,M,0) -> N=1, tree-ahead fails loud, '
          'the published index only guards collisions, stamps round-trip numerically):', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t25: see the t25 detail above"
fi
ok "t25: one unpadded clock stamp per run is passed to the derivation (argv/env), ver()/pairing-parser survive, and the executed walk battery passes all eight calendar cases incl. the padded-stamp round-trip and the tree-ahead loud refusal"

# --- t26: the AGENTS + rulesync law pair, calendar form (C10, D49) ---------------
# The hard-rule bullet is the law every session loads; the D49 owner override
# picks the Y.M.1 seed for brand-new charts, so BOTH the generated AGENTS.md
# and its .rulesync source must carry the calendar wording after C10's pair
# commit — red at HEAD on the old patch language by design (rulesync generate
# keeps the pair in step; C10 owns the rewrite, never hand-edit AGENTS.md).
if ! python3 - <<'PY'
import sys


def norm(p):
    return ' '.join(open(p).read().split())


pairs = [('AGENTS.md', norm('AGENTS.md')),
         ('.rulesync/rules/overview.md', norm('.rulesync/rules/overview.md'))]

problems = []
for path, text in pairs:
    for tok in ('calendar release', 'Y.M.N', 'unpadded month', 'same-month N+1', 'new-month N=1'):
        if tok not in text:
            problems.append(f'{path}: missing the calendar-law token {tok!r} (D47.4/R-Q1 rewrite: bumps `version` to the calendar release `Y.M.N` (unpadded month) — same-month N+1, new-month N=1)')
    i = text.find('brand-new chart')
    if i < 0 or 'Y.M.1' not in text[max(0, i - 320):i + 40]:
        problems.append(f'{path}: the brand-new-chart clause does not carry the D49 seed form (set version <current Y.M.1> only on a brand-new chart)')
    for dead in ('bumps `Chart.yaml` `version` (patch)', 'Set `version: 1.0.0` only on a brand-new chart'):
        if dead in text:
            problems.append(f'{path}: still states the retired patch-scheme clause {dead!r}')

if problems:
    print('FAIL: t26: the version-law PAIR (source + generated mirror) is not in its '
          'post-C10 calendar form:', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t26: see the t26 detail above"
fi
ok "t26: AGENTS.md and overview.md pair-states the calendar law (Y.M.N, unpadded month, same-month N+1, new-month N=1) with the D49 Y.M.1 seed clause and no patch-scheme residue"

# --- t27: executed Patch-bump battery — comment tolerance at :111-class (C13) ----
# The Nov-25 fire died HERE: a trailing `#` comment on the version line made
# the `$`-anchored regex refuse and the test-build matrix leg raised. These
# cases run the SHIPPED heredoc (extracted like t25 does the bump heredoc)
# against fixture Chart.yamls, so the fix shape is executed, not texted —
# and the garbage-refuses law is replayed in the same breath (a tolerance
# that swallows ` junk` or `#nospace` is a new bug class, not a fix).
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
tb = (jobs.get('test-build') or {}).get('steps') or []
body = next((str(s.get('run', '')) for s in tb
             if isinstance(s, dict) and 'MAJOR.MINOR.PATCH' in str(s.get('run', ''))), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t27: {msg}', file=sys.stderr)
        sys.exit(1)


need(body is not None, 'the test-build job carries no Patch-bump version step — the smoke bump died (t1/t5 shape law: this leg reads the shipped heredoc, it does not substitute its own)')
heredoc = re.search(r"<<'PY'[ ]*\n(.*?)\nPY[ ]*(?=\n|\Z)", body, re.S)
need(heredoc is not None, 'the Patch-bump step no longer embeds its heredoc — t27 executes it verbatim')
src = heredoc.group(1)
need('(?m)^version:' in src,
     'the column-0 anchor is gone from the parse — dependency pins (indented version: lines) would start winning, the traefik 42.x collision law (C13 keeps (?m)^)')
need('m.start(1)' in src and 'm.end(3)' in src,
     'the group-1..3 rewrite slices moved — a tolerated comment survives the bump precisely because it sits after m.end(3) (C13 task 1)')

parser = os.path.join(tempfile.gettempdir(), 'r5t27-patchbump.py')
work = []
problems = []
CASES = [
    # name,      version-line,              expect_exit, expect_line_or_None, msg_needle_or_None
    ('clean',    'version: 1.0.40',          0, r'^version: 1\.0\.41$', None),
    ('comment',  'version: 1.0.1  # note',   0, r'^version: 1\.0\.2[ \t]+# note$', None),
    ('junk',     'version: 1.0.1 junk',      1, None, 'is not MAJOR.MINOR.PATCH'),
    ('indented', '  version: 5.0.1',         1, None, None),
    ('nospace',  'version: 1.0.1#nospace',   1, None, None),
]
try:
    with open(parser, 'w') as f:
        f.write(src)
    for name, line, want_rc, want_line, needle in CASES:
        root = tempfile.mkdtemp(prefix='forgejo-t27.')
        work.append(root)
        cdir = os.path.join(root, 'charts', name)
        os.makedirs(cdir)
        text = f'apiVersion: v2\nname: {name}\n{line}\nappVersion: "9.9.9"\n'
        with open(os.path.join(cdir, 'Chart.yaml'), 'w') as f:
            f.write(text)
        r = subprocess.run([sys.executable, parser, f'charts/{name}/Chart.yaml'],
                           cwd=root, capture_output=True, text=True)
        after = open(os.path.join(cdir, 'Chart.yaml')).read()
        if want_rc == 0:
            if r.returncode != 0:
                problems.append(f"{name}: exit {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}), expected the bump to succeed")
                continue
            if not re.search(want_line, after, re.M):
                got = [l for l in after.splitlines() if 'version:' in l]
                problems.append(f'{name}: after the bump the file carries {got!r}, expected a line matching {want_line!r}'
                                + (' — the seed-era comment must SURVIVE the rewrite (C13: slices end at group 3)' if name == 'comment' else ''))
        else:
            if r.returncode == 0:
                problems.append(f'{name}: exit 0 — {line!r} must REFUSE (garbage-refuses law; the fix tolerates only a #-prefixed tail)')
            if needle and needle not in (r.stderr + r.stdout):
                problems.append(f"{name}: refused but the message does not name {needle!r} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r})")
            if after != text:
                problems.append(f'{name}: a refusing case still rewrote the file — the die must precede any write')
finally:
    for root in work:
        shutil.rmtree(root, ignore_errors=True)
    if os.path.exists(parser):
        os.unlink(parser)

if problems:
    print('FAIL: t27: the Patch-bump heredoc does not implement the C13 comment-tolerant shape:', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t27: see the t27 detail above"
fi
ok "t27: executed on the shipped test-build heredoc — clean bump regression, comment-tolerant bump with the comment surviving the rewrite, junk/indented/#nospace all refusing loudly (the :111-class battery, C13 t27)"

# --- t28: executed derivation battery — :258-class comment tolerance (C13) -------
# The sibling parse (the bump derivation's `^version: (\S+)$`) carries the
# same terminal-anchor bug with the OTHER refuse message. Two cases extend
# the t25 CASES-walk machinery (stamp stubbing, argv-or-env modes): the
# comment-tolerant derivation must rewrite the token and keep the comment
# in the written file; a junk tail must still refuse loud (the :260 die).
if ! python3 - "$WF" <<'PY'
import json, os, re, shutil, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('bump') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'refs/remotes/origin/main' in b and 'python3' in b), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t28: {msg}', file=sys.stderr)
        sys.exit(1)


need(body is not None, 'no bump derivation step (t25 already reddens on the same absence; t28 cannot stage without it)')
heredoc = re.search(r"<<'PY'[ ]*\n(.*?)\nPY[ ]*(?=\n|\Z)", body, re.S)
need(heredoc is not None, 'the bump step no longer embeds its derivation heredoc')
src = heredoc.group(1)
need('(?m)^version: (\\S+)' in src,
     'the :258-class parse is not the (\\S+) shape t28 replays (a total rewrite of the parse belongs to a fresh t-spec, not to C13)')
need('m.start(1)' in src and 'm.end(1)' in src,
     'the rewrite slices at group 1 moved — text[m.end(1):] is what keeps a tolerated tail byte-identical (C13 task 2)')

mode = 'argv' if 'sys.argv[3]' in src else 'env'
env_names = sorted(set(re.findall(r'''environ(?:\.get)?[\(\[]\s*["']([A-Za-z_][A-Za-z0-9_]*)["']''', src))) if mode == 'env' else []
if mode == 'env':
    need(bool(env_names), 'environ is mentioned but no stub-able variable name is discoverable — the leg cannot inject the stamp')

CASES2 = [
    # name, tree, published, stamp, expect (None = must refuse)
    ('commenttolerant', '2026.11.3  # seed-era note', {}, ('2026', '11'), '2026.11.4'),
    ('garbagetail',     '2026.11.3 junk',             {}, ('2026', '11'), None),
]

parser = os.path.join(tempfile.gettempdir(), 'r5t28-derive.py')
work = []
problems = []
try:
    with open(parser, 'w') as f:
        f.write(src)
    for name, tree, published, (ys, ms), expect in CASES2:
        root = tempfile.mkdtemp(prefix='forgejo-t28.')
        work.append(root)
        cdir = os.path.join(root, 'charts', name)
        os.makedirs(cdir)
        with open(os.path.join(cdir, 'Chart.yaml'), 'w') as f:
            f.write(f'apiVersion: v2\nname: {name}\nversion: {tree}\n')
        idx = os.path.join(root, 'published-index.yaml')
        lines = ['apiVersion: v1', 'entries:']
        for k, v in published.items():
            lines += [f'  {k}:', '  - apiVersion: v2', f'    name: {k}', f'    version: {v}']
        with open(idx, 'w') as f:
            f.write('\n'.join(lines) + '\n')
        cmd = [sys.executable, parser, json.dumps([name]), idx]
        if mode == 'argv':
            if re.search(r'sys\.argv\[4\]', src):
                cmd += [ys, ms]
            else:
                cmd += [f'{ys}.{ms}', ys, ms]
        env = os.environ.copy()
        for var in list(env_names) + ['CALVER_STAMP', 'CALVER_Y', 'CALVER_M', 'CAL_STAMP', 'CAL_Y', 'CAL_M']:
            if var.endswith('_Y'):
                env[var] = ys
            elif var.endswith('_M'):
                env[var] = ms
            else:
                env[var] = f'{ys}.{ms}'
        r = subprocess.run(cmd, cwd=root, capture_output=True, text=True, env=env)
        after = open(os.path.join(cdir, 'Chart.yaml')).read()
        if expect is None:
            if r.returncode == 0:
                problems.append(f'{name} (junk tail): exit 0 with {after.splitlines()[2]!r} — `2026.11.3 junk` has no #, the anchored tail cannot match it, the run must REFUSE (C13: garbage-refuses law preserved)')
            continue
        if r.returncode != 0:
            problems.append(f"{name}: exit {r.returncode} ({(r.stderr.strip()[-140:] or r.stdout.strip()[-140:])!r}), expected the derivation to bump {tree!r} to {expect!r} — the :258 parse still refuses a #-comment tail (the Nov-25 'no top-level version: line' class)")
            continue
        m2 = re.search(r'(?m)^version: (\S+)(?:[ \t]+#[^\n]*)?[ \t]*$', after)
        got = m2.group(1) if m2 else '<none>'
        if got != expect:
            problems.append(f"{name}: derivation wrote {got!r}, expected {expect!r}")
        if '# seed-era note' not in after:
            problems.append(f'{name}: the tolerated comment did NOT survive the rewrite — the rewrite is group-1-scoped precisely so the tail rides untouched')
finally:
    for root in work:
        shutil.rmtree(root, ignore_errors=True)
    if os.path.exists(parser):
        os.unlink(parser)

if problems:
    print('FAIL: t28: the bump derivation heredoc does not implement the C13 :258-class comment tolerance:', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t28: see the t28 detail above"
fi
ok "t28: executed on the shipped derivation heredoc — commenttolerant rewrites the token with the comment surviving the written file, garbagetail still refuses loud (the :258-class battery, C13 t28)"

# --- t29: class ban — no live chart carries the bug shape (C13) ------------------
# The prowlarr line MOVE is what makes the fire survivable TODAY; this leg
# keeps the CLASS from regrowing (the seed-law prose belongs ABOVE the line —
# charts/*/Chart.yaml top-level version lines stay comment-free, verified
# 2026-11-26 only prowlarr carries the shape).
if ! python3 - <<'PY'
import glob, sys

viol = []
for p in sorted(glob.glob('charts/*/Chart.yaml')):
    for i, ln in enumerate(open(p).read().splitlines(), 1):
        if ln.startswith('version:') and '#' in ln:
            viol.append(f'{p}:{i}: {ln.strip()[:90]}')
if viol:
    print('FAIL: t29: live charts carry a trailing comment ON the top-level version: line (the C13 fire class; move the comment to its own line above):', file=sys.stderr)
    for v in viol:
        print('  ' + v, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t29: see the t29 detail above"
fi
ok "t29: every live charts/*/Chart.yaml top-level version: line is comment-free (class ban; the prowlarr move is what turns this green)"

# --- t30: executed shared-marker resolver (C14) ----------------------------------
# The resolver step mirrors the containers shipped shape (ls-remote read,
# absent -> empty output bootstrap, non-40-hex LOUD, present-unreachable LOUD
# with reset/delete owner verbs) on the shared ci/last-built ref. Events
# outside the marker-side set must emit an empty sha= WITHOUT touching the
# network (dead-origin witness, the containers c5 idiom). Staged and executed
# against a scratch bare remote; the battery runs the marker-side event as
# workflow_call so it reads identically in the C14 (push+call) and C15
# (call-only) gate states. C04 re-aim: the retired `push` arm (r6) must now
# gate-skip like any non-workflow_call event — red until C04 unifies the
# gate on the workflow_call-only shape.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

wf = sys.argv[1]
jobs = (yaml.safe_load(open(wf)) or {}).get('jobs') or {}
steps = (jobs.get('changes') or {}).get('steps') or []

RES = 'refs/heads/ci/last-built'
rs = [i for i, s in enumerate(steps)
      if isinstance(s, dict) and 'ls-remote' in str(s.get('run', '')) and RES in str(s.get('run', ''))]
ds = [i for i, s in enumerate(steps) if isinstance(s, dict) and 'CHARTS=' in str(s.get('run', ''))]
if not rs:
    print(f'FAIL: t30: the changes job carries no resolve step reading {RES} (the resolver is C14 task 1; absent means the marker never feeds detection)', file=sys.stderr)
    sys.exit(1)
if not ds:
    print('FAIL: t30: no detect step to position the resolver against (harness fault — t1 owns that red)', file=sys.stderr)
    sys.exit(1)
if rs[0] >= ds[0]:
    print(f'FAIL: t30: the resolver step sits at {rs[0]}, not BEFORE the detect step ({ds[0]}) — C14: resolve last-built marker goes before detection', file=sys.stderr)
    sys.exit(1)
rtext = str(steps[rs[0]].get('run', ''))
rtext = re.sub(r'\$\{\{[^}]*event_name[^}]*\}\}', '"$EVENT_NAME"', rtext)

git = shutil.which('git')
root = tempfile.mkdtemp(prefix='forgejo-t30.')
problems = []


def run(script, cwd, env_extra, out):
    e = os.environ.copy()
    e['GITHUB_OUTPUT'] = out
    e.update(env_extra)
    return subprocess.run(['bash', script], cwd=cwd, capture_output=True, text=True, env=e)


def answer(out):
    txt = open(out).read() if os.path.exists(out) else ''
    lines = [l for l in txt.splitlines() if l.startswith('sha=')]
    return lines[-1][4:] if lines else None


try:
    remote = os.path.join(root, 'remote.git')
    subprocess.run([git, 'init', '-q', '--bare', remote], check=True)
    work = os.path.join(root, 'work')
    subprocess.run([git, 'clone', '-q', remote, work], check=True, capture_output=True)
    subprocess.run([git, '-C', work, 'config', 'user.email', 'test@example.invalid'], check=True)
    subprocess.run([git, '-C', work, 'config', 'user.name', 'test'], check=True)
    open(os.path.join(work, 'seed.txt'), 'w').write('seed\n')
    subprocess.run([git, '-C', work, 'add', '-A'], check=True)
    subprocess.run([git, '-C', work, 'commit', '-qm', 'a'], check=True)
    subprocess.run([git, '-C', work, 'push', '-q', 'origin', 'HEAD:refs/heads/main'], check=True)
    head1 = subprocess.run([git, '-C', work, 'rev-parse', 'HEAD'], capture_output=True, text=True, check=True).stdout.strip()

    script = os.path.join(root, 'resolver.sh')
    open(script, 'w').write(rtext + '\n')

    # r1: marker ABSENT -> exit 0 with an EMPTY sha= (bootstrap)
    out = os.path.join(root, 'out1')
    r = run(script, work, {'EVENT_NAME': 'workflow_call', 'MARKER_SHA': ''}, out)
    if r.returncode != 0:
        problems.append(f'r1 absent-marker: exit {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}), expected 0 — no marker yet is the bootstrap shape (emit sha= empty)')
    elif not os.path.exists(out) or answer(out) != '':
        problems.append(f'r1 absent-marker: output is {answer(out)!r}, expected an empty sha= emission (the detect env must never go missing)')

    # r2: marker present and reachable -> emits the marker sha
    subprocess.run([git, '-C', work, 'push', '-q', 'origin', f'{head1}:{RES}'], check=True)
    out = os.path.join(root, 'out2')
    r = run(script, work, {'EVENT_NAME': 'workflow_call', 'MARKER_SHA': ''}, out)
    got = answer(out) if os.path.exists(out) else None
    if r.returncode != 0 or got != head1:
        problems.append(f'r2 present+reachable: exit {r.returncode} sha={got!r}, expected 0/sha={head1} — the resolver must hand detect the marker')

    # r3: marker present but UNREACHABLE (advanced from a sibling clone the
    # checkout has never fetched) -> LOUD die naming the value + owner verbs
    work2 = os.path.join(root, 'work2')
    shutil.copytree(work, work2)  # same objects: the marker pre-move FFs and stays unreachable from `work`
    open(os.path.join(work2, 'ahead.txt'), 'w').write('ahead\n')
    subprocess.run([git, '-C', work2, 'add', '-A'], check=True)
    subprocess.run([git, '-C', work2, 'commit', '-qm', 'ahead'], check=True)
    subprocess.run([git, '-C', work2, 'push', '-q', 'origin', f'HEAD:{RES}'], check=True)
    head2 = subprocess.run([git, '-C', work2, 'rev-parse', 'HEAD'], capture_output=True, text=True, check=True).stdout.strip()
    out = os.path.join(root, 'out3')
    r = run(script, work, {'EVENT_NAME': 'workflow_call', 'MARKER_SHA': ''}, out)
    if r.returncode == 0:
        problems.append(f'r3 orphaned-marker: exit 0 (sha={answer(out)!r}) — a marker unreachable from the checkout must fail LOUD, never downgrade this run to the payload fallback in silence (C14 mirrors the containers shipped shape)')
    else:
        log = r.stderr + r.stdout
        if head2 not in log:
            problems.append('r3 orphaned-marker: the die does not name the marker sha — undiagnosable from the job log')
        if not re.search(r'reset|delete', log, re.I):
            problems.append('r3 orphaned-marker: the die carries no owner verbs (reset the marker to a reachable commit or delete it)')

    # r4: non-40-hex garbage from ls-remote (PATH shim) -> LOUD, naming it
    shim = os.path.join(root, 'shim')
    os.makedirs(shim)
    garbage = 'z' * 40
    stub = os.path.join(shim, 'git')
    with open(stub, 'w') as f:
        f.write(f'#!/bin/sh\nif [ "$1" = ls-remote ]; then printf "%s\\t{RES}\\n" "{garbage}"; exit 0; fi\nexec {git} "$@"\n')
    os.chmod(stub, 0o755)
    out = os.path.join(root, 'out4')
    r = run(script, work, {'EVENT_NAME': 'workflow_call', 'MARKER_SHA': '', 'PATH': shim + os.pathsep + os.environ['PATH']}, out)
    if r.returncode == 0:
        problems.append('r4 garbage-marker: exit 0 — a non-sha value is fatal, not a bootstrap reinterpretation')
    elif garbage not in (r.stderr + r.stdout):
        problems.append('r4 garbage-marker: the die does not name the garbage value')

    # r5: event OUTSIDE the marker-side set -> empty sha= with NO network
    # (dead origin: any ls-remote attempt would die loudly instead)
    dead = os.path.join(root, 'dead')
    os.makedirs(dead)
    subprocess.run([git, '-C', dead, 'init', '-q', '.'], check=True)
    subprocess.run([git, '-C', dead, 'remote', 'add', 'origin', os.path.join(root, 'no-such-remote.git')], check=True)
    out = os.path.join(root, 'out5')
    r = run(script, dead, {'EVENT_NAME': 'pull_request', 'MARKER_SHA': ''}, out)
    if r.returncode != 0:
        problems.append(f'r5 non-marker-side event: exit {r.returncode} against a DEAD origin — outside the marker-side set the resolver must emit sha= empty and touch no network (the shipped PR/dispatch law)')
    elif answer(out) != '':
        problems.append(f'r5 non-marker-side event: sha={answer(out)!r}, expected the empty emission')

    # r6 (C04 re-aim): the RETIRED push arm must now gate-skip like any
    # non-workflow_call event — the `push` belt died with C15/D56 and C04
    # unifies the three builders on the workflow_call-only shape. A surviving
    # push arm would ls-remote the dead origin and die: the unification is
    # the pin.
    out = os.path.join(root, 'out6')
    r = run(script, dead, {'EVENT_NAME': 'push', 'MARKER_SHA': ''}, out)
    if r.returncode != 0:
        problems.append(f'r6 push arm (C04): exit {r.returncode} against a DEAD origin — the `push` arm must be retired from the gate (the unified workflow_call-only shape); a survivor touches the network')
    elif answer(out) != '':
        problems.append(f'r6 push arm (C04): sha={answer(out)!r}, expected the empty gate-skip emission')
finally:
    shutil.rmtree(root, ignore_errors=True)

if problems:
    print('FAIL: t30: the ci/last-built resolver does not implement the shipped-shape law (C14 task 1):', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t30: see the t30 detail above"
fi
ok "t30: executed against scratch bare remotes — absent→empty, present+reachable→sha, orphaned→loud naming value+owner verbs, non-hex→loud, non-marker-side events answer empty network-free, and the retired push arm gate-skips (C14 resolver; C04 re-aim)"

# --- t31: executed per-object ledger battery (C25 re-key of the C14 chain) ----
# The detect chain staged against a scratch repo carrying
# charts/{alpha,beta,gamma} and REAL per-object tags (the C24-suite-shaped
# seeding: lightweight charts/<dir>/<N.N.N> at the commit that covered the
# object): touched-only answers the set; the verified-empty re-fire reads
# calm with the C16 sentinel pair (CHARTS='["none"]' AND HAS_CHANGES=false
# on one fire — the swap-order tooth); an untagged object enters announced
# (first-fire, D66 ruling 1); the shadow-compare emits its line and the
# ::warning:: exactly when the retired marker chain and the ledger disagree
# (C25-D1). The bump derivation battery closes the AC3 loop: with the
# caller-supplied LEDGER_JSON the walk is ledger-authoritative and
# PER-OBJECT INDEPENDENT; without it the tree+stamp fallback walks exactly
# the t25 battery's world. Red until the C25 cutover lands.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('changes') or {}).get('steps') or []
di = [i for i, s in enumerate(steps) if isinstance(s, dict) and 'CHARTS=' in str(s.get('run', ''))]
if not di:
    print('FAIL: t31: no detect step (the CHARTS= writer) in the changes job — nothing to stage', file=sys.stderr)
    sys.exit(1)
dtext = str(steps[di[0]].get('run', ''))
env_map = steps[di[0]].get('env') or {}
# The select accessors resolve empty for this battery (the ledger arms under
# test — t49 owns the select arms); every other interpolation must be gone.
dtext = re.sub(r'\$\{\{[^}]*inputs\.select[^}]*\}\}', '', dtext)
if '${{' in dtext:
    print(f'FAIL: t31: the staged detect body still carries an unnormalized interpolation: {[l.strip()[:90] for l in dtext.splitlines() if "${{" in l]}', file=sys.stderr)
    sys.exit(1)

# The bump derivation heredoc, extracted the t25 way (argv: CHARTS_JSON,
# index, STAMP; LEDGER_JSON read from the environment when exported).
bodies = [str(s.get('run', '')) for s in (jobs.get('bump') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
bump_body = next((b for b in bodies if 'refs/remotes/origin/main' in b and 'python3' in b), None)
hd = re.search(r"<<'PY'[ ]*\n(.*?)\nPY[ ]*(?=\n|\Z)", bump_body or '', re.S)
if bump_body is None or hd is None:
    print('FAIL: t31: the bump derivation heredoc is not extractable — the ledger derivation battery has no carrier', file=sys.stderr)
    sys.exit(1)

git = shutil.which('git')
helper = os.path.abspath('scripts/forgejo-tag-state.sh')
root = tempfile.mkdtemp(prefix='forgejo-t31.')
problems = []


def chart(repo, name, version):
    d = os.path.join(repo, 'charts', name)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, 'Chart.yaml'), 'w') as f:
        f.write(f'apiVersion: v2\nname: {name}\nversion: {version}\n')


def commit(repo, msg):
    subprocess.run([git, '-C', repo, 'add', '-A'], check=True)
    subprocess.run([git, '-C', repo, 'commit', '-qm', msg], check=True)
    return subprocess.run([git, '-C', repo, 'rev-parse', 'HEAD'], capture_output=True, text=True, check=True).stdout.strip()


def run_case(label, repo, head, marker, want_rc=0, want_charts=None,
             want_info=None, want_info2=None, want_warn=None, want_has=None,
             want_absent=None):
    out = os.path.join(root, f'out-{label}')
    script = os.path.join(root, f'chain-{label}.sh')
    open(script, 'w').write(dtext + '\n')
    subprocess.run([git, '-C', repo, 'checkout', '-q', '--detach', head], check=True)
    e = os.environ.copy()
    e.update({'GITHUB_OUTPUT': out, 'EVENT_NAME': 'workflow_call',
              'EVENT_MARKER': marker, 'EVENT_SHA': head})
    # env-mapped keys bind to THEIR names (the step contract is the wiring,
    # not one spelling — the C14 harness law kept through the re-key).
    for k, v in env_map.items():
        v = str(v)
        if 'outputs.sha' in v:
            e[k] = marker
        elif 'event_name' in v:
            e[k] = 'workflow_call'
        elif '.sha' in v:
            e[k] = head
        elif 'event.before' in v:
            e[k] = ''
    r = subprocess.run(['bash', script], cwd=repo, capture_output=True, text=True, env=e)
    log = r.stdout + r.stderr
    if want_rc != 0:
        if r.returncode == 0:
            problems.append(f'{label}: exit 0 — expected the LOUD die')
        return
    if r.returncode != 0:
        problems.append(f'{label}: exit {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}), expected 0')
        return
    outp = open(out).read() if os.path.exists(out) else ''
    charts = re.findall(r'(?m)^CHARTS=(.*)$', outp)
    got = re.sub(r'\s', '', charts[-1]) if charts else '<none>'
    if want_charts is not None and got != want_charts:
        problems.append(f'{label}: CHARTS emitted {got!r}, expected {want_charts!r}')
    if want_has is not None:
        has = re.findall(r'(?m)^HAS_CHANGES=(.*)$', outp)
        has = has[-1].strip() if has else '<none>'
        if has != want_has:
            problems.append(f'{label}: HAS_CHANGES={has!r}, expected {want_has!r} on the SAME fire as CHARTS={got!r} — C16 AC5 ordering: has_changes is the TRUE-empty test computed BEFORE the sentinel swap (the pair ships together)')
    if want_info and want_info not in log:
        problems.append(f'{label}: the log carries no {want_info!r} — the designed announce is how this fire reads differently from an anomaly')
    if want_info2 and want_info2 not in log:
        problems.append(f'{label}: the log carries no {want_info2!r}')
    if want_absent and want_absent in log:
        problems.append(f'{label}: the log carries {want_absent!r} where the shipped law says calm')
    if want_warn is True and '::warning::' not in log:
        problems.append(f'{label}: expected a ::warning:: announcement and found none')
    if want_warn is False and '::warning::' in log:
        problems.append(f'{label}: the run wears a ::warning:: where the law says calm — the ledger-covered empty set is data, and the shadow line must be CLEAN here')


def derive_run(label, ledgers, charts, tree_versions, stamp, expect, led=True):
    d = os.path.join(root, f'der-{label}')
    os.makedirs(os.path.join(d, 'charts'), exist_ok=True)
    for n, v in tree_versions.items():
        chart(d, n, v)
    idx = os.path.join(d, 'index.yaml')
    open(idx, 'w').write('apiVersion: v1\nentries:\n')
    carrier = os.path.join(d, 'carrier.py')
    open(carrier, 'w').write(hd.group(1))
    e = os.environ.copy()
    e.pop('LEDGER_JSON', None)
    if led:
        e['LEDGER_JSON'] = ledgers
    r = subprocess.run([sys.executable, carrier, charts, idx, stamp], cwd=d,
                       capture_output=True, text=True, env=e)
    if r.returncode != 0:
        problems.append(f'{label}: derivation exited {r.returncode} ({r.stderr.strip()[-140:]!r})')
        return
    for n, want in expect.items():
        text = open(os.path.join(d, 'charts', n, 'Chart.yaml')).read()
        got = re.search(r'(?m)^version: (\S+)$', text).group(1)
        if got != want:
            problems.append(f"{label}: charts/{n} version {got!r}, expected {want!r} (tree {tree_versions[n]} stamp {stamp} ledger {ledgers if led else '<absent — fallback>'})")


try:
    repo = os.path.join(root, 'work')
    os.makedirs(os.path.join(repo, 'scripts'))
    shutil.copy(helper, os.path.join(repo, 'scripts', 'forgejo-tag-state.sh'))
    subprocess.run([git, '-C', repo, 'init', '-q', '.'], check=True)
    subprocess.run([git, '-C', repo, 'config', 'user.email', 'test@example.invalid'], check=True)
    subprocess.run([git, '-C', repo, 'config', 'user.name', 'test'], check=True)
    chart(repo, 'alpha', '2026.11.1')
    chart(repo, 'beta', '2026.11.1')
    sha_a = commit(repo, 'one: two charts + helper')
    subprocess.run([git, '-C', repo, 'tag', 'charts/alpha/2026.11.1', sha_a], check=True)
    subprocess.run([git, '-C', repo, 'tag', 'charts/beta/2026.11.1', sha_a], check=True)
    chart(repo, 'beta', '2026.11.2')  # the touched object since its tag
    sha_b = commit(repo, 'two: beta touched')
    chart(repo, 'gamma', '2026.11.1')  # introduced below the lineage — never tagged
    sha_c = commit(repo, 'three: gamma introduced')

    # d1: touched-only — the ledger answers beta alone, shadow CLEAN (the
    # marker chain would say the same today).
    run_case('touched', repo, sha_b, sha_a, want_charts='["beta"]', want_has='true',
             want_info='shadow: marker=[', want_warn=False)
    # d2: the GREEN-FAN re-fire — publish-tag minted beta's next tag, so
    # the same tree now reads covered: sentinel pair, calm info, no
    # anomaly (this is the idempotence the ledger owns after C25).
    subprocess.run([git, '-C', repo, 'tag', 'charts/beta/2026.11.2', sha_b], check=True)
    run_case('cover', repo, sha_b, sha_b, want_charts='["none"]', want_has='false',
             want_info='changed set verified empty: per-object tags cover the tree',
             want_warn=False, want_absent='shadow divergence')
    # d3: the untagged object ENTERS announced (D66 ruling 1: no tag =
    # never built = re-covered now), and the shadow DIVERGES LOUD while
    # the ledger answer stands — the marker range still names beta (already
    # tagged = already credited), the ledger knows better. This is the
    # exact C25-D1 observation C28 reads.
    run_case('firstfire', repo, sha_c, sha_a, want_charts='["gamma"]', want_has='true',
             want_info='first-fire', want_info2='shadow divergence', want_warn=True)
    # d5: derivation battery — LEDGER_JSON-authoritative, per-object
    # independent (two charts, DIFFERENT ledger positions, one fire).
    derive_run('ledger', '{"alpha":"2027.1.4","beta":"2027.1.2"}', '["alpha","beta"]',
               {'alpha': '2026.11.1', 'beta': '2026.11.1'}, '2027.1',
               {'alpha': '2027.1.4', 'beta': '2027.1.2'})
    # d6: the empty-ledger fallback — with no LEDGER_JSON the walk is the
    # tree+stamp derivation the t25 battery pins (D69 bootstrap path).
    derive_run('fallback', '{}', '["alpha"]', {'alpha': '2026.11.1'}, '2026.11',
               {'alpha': '2026.11.2'}, led=False)
finally:
    shutil.rmtree(root, ignore_errors=True)

if problems:
    print('FAIL: t31: the per-object ledger battery fails (touched-only / verified-empty / first-fire / shadow divergence / ledger-authoritative derivation / tree+stamp fallback):', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t31: see the t31 detail above"
fi
ok "t31: executed on a scratch repo with per-object tags — touched-only answers ["beta"] with a CLEAN shadow line, the covered re-fire emits the calm info with the C16 sentinel pair, the untagged object enters announced first-fire, a chart-side external tag makes the shadow-compare diverge LOUD (C25-D1) while the ledger answer stands, and the derivation battery proves the ledger-authoritative per-object walk plus the tree+stamp fallback (C25/D66-3/D69 AC3)"


# --- t32: ONE advance writer — interim job here OR main-sync aggregate (C14/C15) --
# Two-state pin by ruling (F4/D59: C14+C15 land in the same merge session,
# but the waves gate independently): after C14 the marker moves ONLY through
# this file's interim job (needs triple = the green-fire gate, ROLE guard AND
# has_changes true, plain push of the BUMP COMMIT sha — never the event sha,
# the D53 eternal-tail law — with the ancestor tolerance and no force form
# anywhere); after C15 this file carries ZERO marker-push statements and the
# writer lives in main-sync.yaml (pinned by that suite). Red at HEAD: neither
# writer exists yet.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

REF = 'refs/heads/ci/last-built'
GUARD = "contains(vars.ROLE, 'prod')"
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
adv = jobs.get('advance-marker')

if adv is None:
    # C15 state: the builders carry no advance job; the writer must live in
    # main-sync (that suite's t15 owns its shape — this leg owns the fence
    # that NO marker push hides here).
    raw = open(sys.argv[1]).read()
    pushes = [ln.strip() for ln in raw.splitlines()
              if re.search(r'git\s+push', ln) and REF in ln and not ln.strip().startswith('#')]
    if pushes:
        print(f'FAIL: t32: no advance-marker job, yet the file carries marker pushes in other steps: {pushes!r} — a hidden writer dodges the aggregate single-writer law (D54)', file=sys.stderr)
        sys.exit(1)
    ms = yaml.safe_load(open('.forgejo/workflows/main-sync.yaml')) or {}
    if 'advance-marker' not in ((ms.get('jobs')) or {}):
        print('FAIL: t32: no advance writer exists at all — the marker can never move, so every fire re-diffs its payload and the delivery-loss class stays open (C14 lands the interim job HERE; C15 moves it to main-sync)', file=sys.stderr)
        sys.exit(1)
    sys.exit(0)

needs = adv.get('needs')
needs = [needs] if isinstance(needs, str) else (needs or [])
if set(needs) != {'bump', 'release', 'forgejo-publish'}:
    print(f'FAIL: t32: advance-marker.needs is {needs!r}, expected exactly [bump, release, forgejo-publish] — the all-green-fire gate (a skipped bump skips the advance, the matrix-green-law analogue, C14 task 5)', file=sys.stderr)
    sys.exit(1)
if_expr = str(adv.get('if') or '')
if GUARD not in if_expr or "needs.changes.outputs.has_changes == 'true'" not in if_expr:
    print(f"FAIL: t32: advance-marker.if is {if_expr!r}, expected the ROLE byte-guard AND the has_changes == 'true' term — an empty CHARTS fire must not move the marker (C14 task 5)", file=sys.stderr)
    sys.exit(1)
checkouts = [s for s in adv.get('steps') or [] if isinstance(s, dict) and str(s.get('uses', '')).startswith('actions/checkout@')]
if not checkouts:
    print('FAIL: t32: advance-marker has no checkout step (t5 owns the action allow-list; the push needs the repository)', file=sys.stderr)
    sys.exit(1)
w = (checkouts[0].get('with') or {})
if not (type(w.get('fetch-depth')) is int and w.get('fetch-depth') == 0):
    print(f'FAIL: t32: advance-marker checkout fetch-depth is {w.get("fetch-depth")!r}, expected the integer 0 — push negotiation needs the history', file=sys.stderr)
    sys.exit(1)
body = '\n'.join(str(s.get('run', '')) for s in adv.get('steps') or [] if isinstance(s, dict) and 'run' in s)
pushes = [ln.split('#', 1)[0].strip() for ln in body.splitlines()
          if re.search(r'git\s+push', ln) and REF in ln]
if not pushes:
    print(f'FAIL: t32: the advance body never pushes to {REF} (C14 task 5: push the BUMP_SHA endpoint)', file=sys.stderr)
    sys.exit(1)
for stmt in pushes:
    if re.search(r'--force|-f(\s|$)|force-with-lease|\+', stmt):
        print(f'FAIL: t32: the advance push statement {stmt!r} wears a force form — plain push stays the first verb, tolerance classifies refusals, never forces past them (AC6)', file=sys.stderr)
        sys.exit(1)
    if 'refs/heads/main' in stmt:
        print(f'FAIL: t32: the marker push rides a main refspec ({stmt!r}) — only the bump-commit endpoint (or the C15 target chain) advances ci/last-built (D53: an event-sha endpoint re-feeds B1 and mints an eternal one-release-per-fire tail)', file=sys.stderr)
        sys.exit(1)
if 'merge-base --is-ancestor' not in body:
    print('FAIL: t32: the advance body carries no merge-base --is-ancestor classification — on refusal the body must fetch the marker and distinguish already-advanced (skip-green) from divergence (loud), the shared-branch tolerance of C14 task 2', file=sys.stderr)
    sys.exit(1)
if not re.search(r'git\s+fetch', body):
    print('FAIL: t32: no fetch of the marker for the tolerance classification — merge-base needs FETCH_HEAD to reason about (C14 task 2)', file=sys.stderr)
    sys.exit(1)
if 'already advanced' not in body:
    print("FAIL: t32: the skip-green info line ('marker already advanced past this run's endpoint — consistent') is missing — the descendant case must read as calm, not as a forced-through red (C14 task 2)", file=sys.stderr)
    sys.exit(1)
blob = yaml.dump(adv)
for tok in ('vars.ROLE ==', 'secrets.'):
    if tok in blob:
        print(f'FAIL: t32: the advance job references {tok!r} — the marker push rides the checkout same-repo credential, no PAT, no equality guard (the containers t16 laws travel with the job)', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t32: see the t32 detail above"
fi
ok "t32: exactly one marker writer, in either era — interim job shape (needs triple, ROLE-guard+has_changes, plain push of the bump-commit endpoint, fetch/merge-base tolerance, no force, no secrets) or the deleted-job fence with the main-sync aggregate present (C14 task 5 / C15 §A, D53/D54)"

# --- t33: bump_sha output plumbing (C14 task 4) ----------------------------------
# The advance pushes the OUTPUT sha (the bump commit B1 or the re-looped
# landed commit), never the event sha — an event-sha endpoint would re-enter
# B1's own charts/** edits into the next detection and mint an eternal
# one-release-per-fire tail (D53). This leg pins the step-id + job-output
# chain t13 validates generically.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
bump = jobs.get('bump') or {}
outs = bump.get('outputs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t33: {msg}', file=sys.stderr)
        sys.exit(1)


need('bump_sha' in outs, f'bump.outputs is {outs!r} — no bump_sha key (C14 task 4: the job-level output the advance rides)')
m = re.search(r'steps\.([A-Za-z0-9_-]+)\.outputs\.sha\b', str(outs.get('bump_sha')))
need(m, f'bump.outputs.bump_sha maps {outs.get("bump_sha")!r}, expected the steps.<id>.outputs.sha idiom')
sid = m.group(1)
step = next((s for s in (bump.get('steps') or []) if isinstance(s, dict) and s.get('id') == sid), None)
need(step is not None, f'no step declares id: {sid} in the bump job — t13 would redden on the dangling reference too (the output resolves empty)')
body = str(step.get('run', ''))
need('rev-parse HEAD' in body, f'step {sid} never rev-parse-es its own HEAD — the emitted sha is the bump commit (or the re-looped landed commit), read AFTER the successful push (C14 task 4)')
need(re.search(r'sha=\$\(git rev-parse HEAD\)', body), f'step {sid} carries no sha= output emission')
need('refs/heads/main' in body, f'step {sid} writes no main push — the emission belongs to the push-SUCCESS branch, before exit 0 (the bump job has exactly this one main push site)')
PY
then
  fail "t33: see the t33 detail above"
fi
ok "t33: bump.outputs.bump_sha maps a declared step id whose body emits sha=$(git rev-parse HEAD) on the push-success path (C14 task 4; t13 covers the id-integrity generically)"

# --- t34: on.workflow_call.outputs declaration (C15 §A) --------------------------
# main-sync's advance consumes this file's bump output — declared in the
# trigger block, mapping jobs.bump.outputs.bump_sha (the C14 JOB output key;
# distinct from the steps-level `sha` — B1 review-fold: the conflation made
# the called output resolve empty, dropping the aggregate advance to the
# event sha and re-arming the D53 bump-commit tail this pin exists to fence).
if ! python3 - "$WF" <<'PY'
import sys, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
trig = doc.get(True) or doc.get('on') or {}
wc = (trig or {}).get('workflow_call')
if not isinstance(wc, dict):
    print(f'FAIL: t34: on.workflow_call is {wc!r} — no mapping to declare outputs on (t2 owns the trigger set; C15 §A task 3)', file=sys.stderr)
    sys.exit(1)
outs = (wc.get('outputs') or {})
if 'bump_sha' not in outs:
    print(f'FAIL: t34: on.workflow_call.outputs is {outs!r} — bump_sha is not exported (main-sync consumes needs.build-charts.outputs.bump_sha)', file=sys.stderr)
    sys.exit(1)
val = outs['bump_sha'].get('value') if isinstance(outs['bump_sha'], dict) else outs['bump_sha']
if str(val) != '${{ jobs.bump.outputs.bump_sha }}':
    print(f"FAIL: t34: on.workflow_call.outputs.bump_sha is {outs['bump_sha']!r}, expected the value jobs.bump.outputs.bump_sha interpolation (the JOB key — steps-level `sha` resolves empty cross-job, B1)", file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t34: see the t34 detail above"
fi
ok "t34: on.workflow_call.outputs declares bump_sha = jobs.bump.outputs.bump_sha (job key, B1) — the called-run output the main-sync aggregate advance rides (C15 §A task 3)"


# --- t35: executed changed-set package steps (C03 AC1/AC2) ---------------------
# The publish legs must package the changed set, not the tree: the package
# step is driven by the changes job output, one `cr package "charts/<c>"`
# per changed chart. Executed whole-step over a stub cr recording argv +
# scratch remotes (the carrier-replay pattern): CHARTS_JSON=["a","b"] ->
# exactly the two named package invocations, in order, nothing else;
# CHARTS_JSON=[] -> zero. Red at base: the glob form packages the tree.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t35: {msg}', file=sys.stderr)
        sys.exit(1)


def package_step_body(jn):
    for s in (jobs.get(jn) or {}).get('steps', []):
        if isinstance(s, dict) and 'cr package' in str(s.get('run', '')):
            return str(s.get('run', ''))
    return None


def normalize(body):
    b = re.sub(r'\$\{\{\s*needs\.changes\.outputs\.charts\s*\}\}', '"$CHARTS_JSON"', body)
    b = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', b)
    left = [l for l in b.splitlines() if '${{' in l and 'GITHUB_OUTPUT' not in l]
    if left:
        print(f'FAIL: t35: the staged step still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def run_step(body, charts_json, root):
    sb = os.path.join(root, f'sb{len(os.listdir(root))}')
    os.makedirs(os.path.join(sb, 'charts', 'a'))
    os.makedirs(os.path.join(sb, 'charts', 'b'))
    open(os.path.join(sb, 'charts', 'a', 'Chart.yaml'), 'w').write('apiVersion: v2\nname: a\nversion: 0.1.0\n')
    open(os.path.join(sb, 'charts', 'b', 'Chart.yaml'), 'w').write('apiVersion: v2\nname: b\nversion: 0.1.0\n')
    shim = os.path.join(sb, 'shim')
    os.makedirs(shim)
    rec = os.path.join(sb, 'cr.rec')
    with open(os.path.join(shim, 'cr'), 'w') as f:
        f.write('#!/bin/sh\n')
        f.write('printf "cr %%s\\n" "$*" >> "%s"\n' % rec)
        f.write('exit 0\n')
    with open(os.path.join(shim, 'git'), 'w') as f:
        f.write('#!/bin/sh\nif [ "$1" = "remote" ] || [ "$1" = "fetch" ]; then exit 0; fi\nexec /usr/bin/git "$@"\n')
    with open(os.path.join(shim, 'curl'), 'w') as f:
        f.write('#!/bin/sh\nexit 0\n')
    for n in ('cr', 'git', 'curl'):
        os.chmod(os.path.join(shim, n), 0o755)
    e = os.environ.copy()
    e['PATH'] = shim + os.pathsep + e['PATH']
    e['CHARTS_JSON'] = charts_json
    e['CR_TOKEN'] = 'dummy-token'
    e['PUSH_URL'] = 'https://example.invalid'
    e['DEBUG'] = ''  # the platform renders an unset repo variable as empty; a missing env would die under set -u
    r = subprocess.run(['bash', '-c', body], cwd=sb, capture_output=True, text=True, env=e, timeout=120)
    pk = []
    if os.path.exists(rec):
        for l in open(rec).read().splitlines():
            if l.startswith('cr package '):
                pk.append(l[len('cr package '):].split())
    return r, pk


root = tempfile.mkdtemp(prefix='forgejo-t35-')
try:
    for jn in ('release', 'forgejo-publish'):
        body = package_step_body(jn)
        need(body is not None, f'{jn} has no cr package step to execute (harness fault — t1 owns that red)')
        r, pk = run_step(normalize(body), '["a", "b"]', root)
        if r.returncode != 0:
            print(f'FAIL: t35: {jn} package step exited {r.returncode} on the changed-set run ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the step must be clean over a stub cr', file=sys.stderr)
            sys.exit(1)
        need(pk == [['charts/a'], ['charts/b']],
             f'{jn}: cr package invocations are {pk!r}, expected exactly [charts/a] then [charts/b] (one named invocation per changed chart, in order, nothing else — C03 AC1; the base glob form packs the tree)')
        r2, pk2 = run_step(normalize(body), '[]', root)
        if r2.returncode != 0:
            print(f'FAIL: t35: {jn} package step exited {r2.returncode} on the empty-set run ({(r2.stderr.strip() or r2.stdout.strip())[-140:]!r}) — an empty changed set must be a no-op, not a die (the has_changes gate shape, C03 AC2)', file=sys.stderr)
            sys.exit(1)
        need(pk2 == [],
             f'{jn}: cr package invocations are {pk2!r} on the empty changed set, expected zero (a false set never reaches a package invocation)')
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t35: see the t35 detail above"
fi
ok "t35: executed over a stub cr — CHARTS_JSON [\"a\",\"b\"] packages exactly charts/a then charts/b and nothing else in release + forgejo-publish; the empty set packages nothing (C03 AC1/AC2)"

# --- t36: static pins — CHARTS_JSON wiring, glob ban, unchanged gates (C03 AC1-AC2/AC5) ---
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t36: {msg}', file=sys.stderr)
        sys.exit(1)


# AC1: the CHARTS_JSON env wiring on both publish jobs — job-level or step
# env, pinned by shape: a CHARTS_JSON key bound to needs.changes.outputs.charts.
for jn in ('release', 'forgejo-publish', 'publish-tag'):
    job = jobs.get(jn) or {}
    envs = [job.get('env') or {}] + [s.get('env') or {} for s in (job.get('steps') or []) if isinstance(s, dict)]
    wired = any('CHARTS_JSON' in e and 'needs.changes.outputs.charts' in str(e['CHARTS_JSON']) for e in envs)
    need(wired, f'{jn} has no CHARTS_JSON env bound to needs.changes.outputs.charts (job-level or step env — dev\'s choice, pinned by shape; C03 task 1/2; C25-D4 adds publish-tag — its mint loop iterates the same wiring)')

# AC1: the charts/*/ glob is banned on cr package lines; the heal glob is
# exempted by the line's verb context (git add / the heal for-loop).
for ln in raw.splitlines():
    s = ln.strip()
    if 'charts/*/' in s and not s.startswith('#'):
        need('cr package' not in s,
             f'a cr package line still carries the charts/*/ glob: {s[:100]!r} — the publish legs are changed-set scoped (C03 task 1/2); only the heal loop\'s Chart.lock glob and the git add may keep it')

# AC2: the has_changes step-gate LITERAL stays byte-identical; C16 grows the
# fleet that carries it — the three publish steps (byte-untouched) plus the
# four test-build working steps that now skip over an empty set at step level
# instead of the job level (D52: the test-build job materializes on every
# fire, its work steps decide). C25-D4 adds the publish-tag checkout and its
# mint step on the SAME byte — NINE occurrences, no more, no less (the leg
# guard stays unconditional: the materializing opener, never step-gated).
n = len(re.findall(r"(?m)^\s*if:\s*needs\.changes\.outputs\.has_changes\s*==\s*'true'\s*$", raw))
need(n == 9, f'{n} has_changes step gates, expected exactly 9 — 3 publish steps (byte-untouched, C03 task 4) + 4 test-build working steps (C16 AC4) + the 2 C25-D4 publish-tag steps (checkout + mint; its leg guard stays unconditional by the materialization law); a working step without the byte loses the skip, a gated leg guard loses the REPORT, a new occurrence elsewhere hides a new silent arm')

# AC2: --skip-existing (GitHub) byte-untouched on every cr upload line
# (the C02 capture may carry the line in both guard arms — hence the
# per-line pin rather than a site count).
up = [l for l in raw.splitlines() if 'cr upload' in l and not l.strip().startswith('#')]
need(up, 'no cr upload line — the GitHub upload leg is missing (C03 task 4)')
bad = [l for l in up if '--skip-existing' not in l]
need(not bad, f'a cr upload line lost --skip-existing: {[l.strip()[:80] for l in bad]} — byte-untouched (C03 task 4)')

# AC2: the instance skip-if-in-index guard stays.
push = next((str(s.get('run', '')) for s in ((jobs.get('forgejo-publish') or {}).get('steps') or [])
            if isinstance(s, dict) and 'Push packages' in str(s.get('name', ''))), '')
need('for pkg in .cr-release-packages/*.tgz' in push, 'the forgejo push leg lost its .cr-release-packages/*.tgz iteration — the skip-if-in-index guard narrows naturally (C03 task 2)')
need('already in the instance registry' in push, 'the forgejo push leg lost its skip-if-in-index echo — a retry must never churn (C03 task 2)')

# AC2: the gh-pages cr index --push sequence stays.
rel = next((str(s.get('run', '')) for s in ((jobs.get('release') or {}).get('steps') or [])
           if isinstance(s, dict) and 'Publish GitHub Releases' in str(s.get('name', ''))), '')
m = [l for l in rel.splitlines() if 'cr index' in l and not l.strip().startswith('#')]
need(any('--push' in l and '--remote publish' in l for l in m),
     'the release leg lost its cr index --push --remote publish shape (C03 task 4)')

# AC5: the changes job owns the DNS-safe + Chart.yaml-present filter (static
# wiring pin — no new behavior minted in the package legs).
det = next((str(s.get('run', '')) for s in ((jobs.get('changes') or {}).get('steps') or [])
           if isinstance(s, dict) and 'CHARTS=' in str(s.get('run', ''))), '')
need("grep -E '^[a-z0-9]+(-[a-z0-9]+)*$'" in det,
     'the changes job lost its DNS-safe name filter (C03 AC5 — the detected-name gate)')
need('-f "charts/$c/Chart.yaml"' in det,
     'the changes job lost its Chart.yaml-present filter (C03 AC5 — a name without a Chart.yaml cannot enter the package set)')
PY
then
  fail "t36: see the t36 detail above"
fi
ok "t36: CHARTS_JSON env wiring on the two publish jobs AND publish-tag (C25-D4), the charts/*/ glob banned off cr package (heal glob exempted by verb context), the has_changes step-gate literal carried NINE times (3 publish steps byte-untouched + 4 C16 test-build working steps + 2 C25 publish-tag steps), --skip-existing / skip-if-in-index / cr index --push byte-untouched, the changes job's DNS-safe + Chart.yaml filter intact (C03 AC1/AC2/AC5; C16 AC4; C25-D4)"

# --- t37: comment re-truth — publish legs name the scope, the D47.1 heal comment stays (C03 task 3) ---
if ! python3 - "$WF" <<'PY'
import sys, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t37: {msg}', file=sys.stderr)
        sys.exit(1)


# The publish legs' comments must name the changed-set scope (task 3: the
# stale "cr package Build()s every chart every fire" premise is re-truthed
# where it stated the PUBLISH legs; loose word pin — the comment's wording
# is dev's, its claim is not).
for jn in ('release', 'forgejo-publish'):
    body = next((str(s.get('run', '')) for s in ((jobs.get(jn) or {}).get('steps') or [])
                if isinstance(s, dict) and 'cr package' in str(s.get('run', ''))), '')
    comments = [l for l in body.splitlines() if l.lstrip().startswith('#')]
    need(any('changed' in l.lower() for l in comments),
         f'{jn} cr package step carries no comment naming the changed-set scope (C03 task 3 — the premise must be re-truthed in-file)')

# The bump job's D47.1 heal comment survives verbatim (t22 pins the loop
# structure; this pin owns the rationale text the suite's premise quotes).
bump = next((str(s.get('run', '')) for s in ((jobs.get('bump') or {}).get('steps') or [])
            if isinstance(s, dict) and 'Chart.lock' in str(s.get('run', ''))), '')
for frag in ('Lock self-heal, full tree (D47.1)', 'Build()s EVERY'):
    need(frag in bump, f'the bump job\'s D47.1 heal comment lost {frag!r} — the self-heal rationale comment survives verbatim (C03 task 3; t22 pins the loop, this pin the text)')
PY
then
  fail "t37: see the t37 detail above"
fi
ok "t37: the publish-leg comments name the changed-set scope and the bump job's D47.1 heal comment survives verbatim (C03 task 3)"


# --- t38: cross-file gate shape — survivor census (C04 AC1; C27 re-aim) ---
# C04 unified the marker-gate condition on the identical
# `if [ "$EVENT_NAME" != workflow_call ]; then` shape across the three
# builders. C27 moves the census: the containers and coder lanes read no
# aggregate at all now (per-object ledgers, D66/D69), so the call-side gate
# died WITH their resolvers — a gate line reappearing there is a resurrected
# resolver (the AC1 exact-survivor census names both lanes NON-survivors).
# build-charts keeps its exactly-one gate: its shadow-compare resolver stays
# (belt until C28 retires it), so the workflow_call-only line is still its
# call-side shape. The `!= push` ban stays fleet-wide (the push belt is
# dead, D56); its tooth on the charts lane is unchanged.
if ! python3 - <<'PY'
import sys

GATE = 'if [ "$EVENT_NAME" != workflow_call ]; then'
for f in ('build-charts.yaml', 'build-containers.yaml', 'coder-template-push.yaml'):
    raw = open('.forgejo/workflows/' + f).read()
    if '!= push' in raw:
        print(f'FAIL: t38: {f} still carries a `!= push` gate arm — the push belt is retired (D56; C04 unified on the workflow_call-only shape before both deaths)', file=sys.stderr)
        sys.exit(1)

raw = open('.forgejo/workflows/build-charts.yaml').read()
n = sum(1 for l in raw.splitlines() if l.strip() == GATE)
if n != 1:
    print(f'FAIL: t38: build-charts.yaml carries {n} {GATE!r} line(s), expected exactly 1 (the shadow-compare resolver is call-side-gated and alive until C28 — the belt this leg keeps pinning)', file=sys.stderr)
    sys.exit(1)
for f in ('build-containers.yaml', 'coder-template-push.yaml'):
    raw = open('.forgejo/workflows/' + f).read()
    n = sum(1 for l in raw.splitlines() if l.strip() == GATE)
    if n != 0:
        print(f'FAIL: t38: {f} carries {n} {GATE!r} line(s), expected ZERO — C27 cut these lanes to per-object ledgers and the call-side resolver died with the aggregate read; a surviving gate line is a resurrected resolver (AC1 exact-survivor census: neither lane is a survivor)', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t38: see the t38 detail above"
fi
ok "t38: cross-file gate census — build-charts keeps its exactly-one workflow_call-only gate (shadow-compare resolver alive to C28), build-containers and coder-template-push carry ZERO gate lines (their resolvers died at C27; a reappearance is a resurrection — AC1 census), and no builder carries a push arm (C04 AC1; C27 re-aim)"

# --- t39: forgejo.* context family — github.* reads AND the retired payload
#     base are banned (C04 AC1; C25 re-aim) ---------------------------------
# The two event fields the ledger era still reads (event_name, sha) have
# live fleet precedent in build-containers.yaml on the same Forgejo 15.0.10.
# event.before was the payload-era detection base: with the per-object tags
# ledger (D66 ruling 3) the lane reads no payload base at all, so the token
# is BANNED file-wide (comments included — the ban is the re-truth law; a
# comment citing it means the payload era crept back). The compat siblings
# that stay (main-sync GH_REF github.ref, renovate server_url/repository)
# live in the other files and are pinned there.
if ! python3 - "$WF" <<'PY'
import re, sys

# C25 re-aim: reads $WF (this carrier's own context law, mutation-reachable)
# instead of the hard-coded path — the payload-read ban below is exactly as
# strict, and the sibling files' compat reads stay pinned in their suites.
raw = open(sys.argv[1]).read()
for tok in ('github.event_name', 'github.event.before', 'github.sha'):
    n = len(re.findall(re.escape(tok) + r'(?![0-9A-Za-z_])', raw))
    if n != 0:
        print(f'FAIL: t39: {tok!r} occurs {n} time(s) in build-charts.yaml, expected zero — the event-context family is forgejo.* only (C04 AC1; the documented-and-kept github.* compat reads live in main-sync/renovate, not here)', file=sys.stderr)
        sys.exit(1)
for tok in ('forgejo.event_name', 'forgejo.sha'):
    n = len(re.findall(re.escape(tok) + r'(?![0-9A-Za-z_])', raw))
    if n < 1:
        print(f'FAIL: t39: {tok!r} is absent from build-charts.yaml — the {tok.split(".")[1]} event read is not on the forgejo context family (C04 task 2)', file=sys.stderr)
        sys.exit(1)
for tok in ('forgejo.event.before',):
    n = len(re.findall(re.escape(tok) + r'(?![0-9A-Za-z_])', raw))
    if n != 0:
        print(f'FAIL: t39: {tok!r} occurs {n} time(s) in build-charts.yaml, expected zero — the payload detection base retired with the per-object ledger (C25/D66 ruling 3, D73); nothing on this lane reads the event before-field anymore, in code or in prose', file=sys.stderr)
        sys.exit(1)
PY
then
  fail "t39: see the t39 detail above"
fi
ok "t39: build-charts.yaml carries no github.event_name / github.event.before / github.sha reference, reads event_name / sha from the forgejo.* family, and carries ZERO forgejo.event.before — the payload detection base retired with the per-object ledger (C04 task 2/AC1; C25/D66-3)"


# --- t40: quiet-by-default statics — show-progress x6 + fetch-depth byte-invariance (C02 AC1) ---
# The full-depth checkouts carry show-progress: false (the action's fetch
# args carry --progress only when it is true — source-verified); the
# fetch-depth: 0 lines stay BYTE-UNCHANGED (law). Both removals redden.
# C25 grows the family FIVE→SIX: publish-tag's checkout joins the full-depth
# law — peeling the bump commit needs the fetched main tip and the tags.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t40: {msg}', file=sys.stderr)
        sys.exit(1)


full = [s for j in jobs.values() if isinstance(j, dict)
        for s in (j.get('steps') or [])
        if isinstance(s, dict) and str(s.get('uses', '')).startswith('actions/checkout@')
        and (s.get('with') or {}).get('fetch-depth') in (0, '0')]
need(len(full) == 6, f'{len(full)} full-depth (fetch-depth: 0) checkout steps, expected 6 (the V-6 family grew at C25 — the publish-tag peel-checkout joins; the C02 gate targets are all six)')
for s in full:
    sp = (s.get('with') or {}).get('show-progress')
    need(sp in (False, 'false'),
         f'a full-depth checkout pins show-progress {sp!r}, expected false — the action\'s fetch args emit --progress (the ~976 ln/fan-push block) only when it is true (C02 task a)')

# fetch-depth lines byte-invariant: every fetch-depth line in the file is
# exactly `fetch-depth: 0` and there are six of them (the V-6 family, C25
# publish-tag included).
fd0 = sum(1 for l in raw.splitlines() if l.strip() == 'fetch-depth: 0')
fd_any = sum(1 for l in raw.splitlines() if l.strip().startswith('fetch-depth:'))
need(fd0 == 6, f'{fd0} `fetch-depth: 0` lines, expected 6 — the V-6 full-depth law is byte-invariant (C02 task a: the redirect must not touch it; C25 adds exactly one, the publish-tag checkout)')
need(fd_any == fd0, f'{fd_any} fetch-depth lines but only {fd0} are 0 — a shallow fetch-depth has crept in (the V-6 family is full-depth only)')
PY
then
  fail "t40: see the t40 detail above"
fi
ok "t40: show-progress: false on all six full-depth checkout steps and the fetch-depth: 0 lines byte-invariant (6 of 6, the C25 publish-tag checkout included, no shallow creep) (C02 AC1 statics)"

# --- t41: executed fetch gate — the two explicit tag fetches run -q by default (C02 AC1) ---
# The release + forgejo-publish "Pick up" steps each carry an explicit
# `git fetch --tags` (the ~976 ln per-ref enumeration, OQ1's biggest
# "ours" source). Executed against a fixture remote with NEW refs created
# after the clone: default (DEBUG unset) must be the -q form — silent, no
# per-ref lines; DEBUG=true the unquieted form — the per-ref summary must
# appear (empirically verified mechanism: only -q is fully silent).
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}
raw = open(sys.argv[1]).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t41: {msg}', file=sys.stderr)
        sys.exit(1)


nq = sum(1 for l in raw.splitlines() if l.strip() == 'git fetch --tags -q')
need(nq == 2, f'{nq} `git fetch --tags -q` lines, expected 2 (one per explicit-fetch leg — the DEBUG-gated pair\'s default arm; C02 task a)')

picks = [str(s.get('run', '')) for j in jobs.values() if isinstance(j, dict)
         for s in (j.get('steps') or [])
         if isinstance(s, dict) and 'git fetch origin refs/heads/main:refs/remotes/origin/main' in str(s.get('run', ''))
         and 'git fetch --tags' in str(s.get('run', ''))]
need(len(picks) == 2, f'{len(picks)} explicit-fetch "Pick up" steps, expected 2 (release + forgejo-publish)')


def normalize(body):
    b = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', body)
    left = [l for l in b.splitlines() if '${{' in l]
    if left:
        print(f'FAIL: t41: the staged step still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def make_fixture(root, label):
    git = shutil.which('git')
    remote = os.path.join(root, label + '-remote.git')
    subprocess.run([git, 'init', '-q', '--bare', remote], check=True)
    work = os.path.join(root, label + '-work')
    subprocess.run([git, 'clone', '-q', remote, work], check=True, capture_output=True)
    subprocess.run([git, '-C', work, 'config', 'user.email', 'test@example.invalid'], check=True)
    subprocess.run([git, '-C', work, 'config', 'user.name', 'test'], check=True)
    open(os.path.join(work, 'seed.txt'), 'w').write('seed\n')
    subprocess.run([git, '-C', work, 'add', '-A'], check=True)
    subprocess.run([git, '-C', work, 'commit', '-qm', 'a'], check=True)
    subprocess.run([git, '-C', work, 'push', '-q', 'origin', 'HEAD:refs/heads/main'], check=True)
    # NEW refs after the clone: the unquieted fetch must enumerate them.
    work2 = os.path.join(root, label + '-work2')
    subprocess.run([git, 'clone', '-q', remote, work2], check=True, capture_output=True)
    subprocess.run([git, '-C', work2, 'config', 'user.email', 'test@example.invalid'], check=True)
    subprocess.run([git, '-C', work2, 'config', 'user.name', 'test'], check=True)
    open(os.path.join(work2, 'feat.txt'), 'w').write('feat\n')
    subprocess.run([git, '-C', work2, 'checkout', '-qb', 'feature'], check=True)
    subprocess.run([git, '-C', work2, 'add', '-A'], check=True)
    subprocess.run([git, '-C', work2, 'commit', '-qm', 'feat'], check=True)
    subprocess.run([git, '-C', work2, 'push', '-q', 'origin', 'feature'], check=True)
    # v2 is minted in the SECOND clone so it is a NEW ref for work's fetch
    # (a tag created in work itself would not be enumerated as new).
    subprocess.run([git, '-C', work2, 'tag', 'v2'], check=True)
    subprocess.run([git, '-C', work2, 'push', '-q', 'origin', 'v2'], check=True)
    return work


root = tempfile.mkdtemp(prefix='forgejo-t41-')
try:
    for i, body in enumerate(picks):
        # a fresh fixture per case: the default run's -q fetch would consume
        # the new refs the DEBUG arm must enumerate.
        for label, debug in (('default', False), ('debug', True)):
            work = make_fixture(root, f'p{i}{label}')
            e = os.environ.copy()
            e['DEBUG'] = 'true' if debug else ''  # unset repo variable renders empty on the platform
            r = subprocess.run(['bash', '-c', normalize(body)], cwd=work, capture_output=True, text=True, env=e, timeout=120)
            out = r.stdout + r.stderr
            tag = 'default' if not debug else 'DEBUG=true'
            if r.returncode != 0:
                print(f'FAIL: t41: pick-up step {i} exited {r.returncode} on the {tag} run ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the step must be clean over a fixture remote', file=sys.stderr)
                sys.exit(1)
            perref = [l for l in out.splitlines() if re.search(r'\*\s+\[new (tag|branch|head)\]', l)]
            if not debug and perref:
                print(f'FAIL: t41: pick-up step {i} DEFAULT run emitted per-ref lines from the explicit tag fetch: {perref[:3]} — the default arm must be the -q form (fully silent; C02 task a)', file=sys.stderr)
                sys.exit(1)
            if debug and (len(perref) < 2 or 'v2' not in out or 'feature' not in out):
                print(f'FAIL: t41: pick-up step {i} DEBUG=true run emitted no per-ref summary ({len(perref)} new-ref lines; expected the v2 tag + feature branch enumeration) — the DEBUG arm must run the UNQUIETED form (C02 task a)', file=sys.stderr)
                sys.exit(1)
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t41: see the t41 detail above"
fi
ok "t41: executed against fixture remotes with new refs — the default run is the silent -q form (no per-ref lines) and DEBUG=true runs the unquieted form (per-ref summary for the new tag + branch, both legs) (C02 AC1)"


# --- t42: output capture — repo-add + dep-update legs, DEBUG-gated (C02 AC2) ---
# The three "Add repositories" legs (one `bash scripts/forgejo-helm-repo-add.sh`
# each after C04) and the `helm dependency update` calls (test-build matrix leg
# + the bump-job full-tree self-heal loop, whose BEHAVIOR is unchanged — D47.1)
# become DEBUG-gated: default = output to a per-leg log file + one summary line
# per leg with a count; DEBUG=true = the uncaptured direct form. Executed over
# a stub helm recording argv + emitting TALK chatter (the shim-on-PATH pattern);
# an unguarded invocation added outside the capture reddens.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t42: {msg}', file=sys.stderr)
        sys.exit(1)


def step_body(jn, name_part):
    for s in (jobs.get(jn) or {}).get('steps', []):
        if isinstance(s, dict) and name_part in str(s.get('name', '')):
            return str(s.get('run', ''))
    return None


def guard_span(body):
    # (start, end) line indices of the vars.DEBUG guard block, or None.
    lines = body.splitlines()
    for i, l in enumerate(lines):
        if l.strip().startswith('if [') and 'vars.DEBUG' in l:
            depth = 0
            for j in range(i, len(lines)):
                t = lines[j].strip()
                if re.match(r'^if\b', t):
                    depth += 1
                if re.match(r'^fi\b', t):
                    depth -= 1
                    if depth == 0:
                        return (i, j)
    return None


def normalize(body):
    b = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', body)
    b = re.sub(r'\$\{\{\s*matrix\.chart\s*\}\}', 'mchart', b)
    left = [l for l in b.splitlines() if '${{' in l]
    if left:
        print(f'FAIL: t42: the staged block still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def make_sandbox(root, with_script, with_locks):
    sb = tempfile.mkdtemp(prefix='forgejo-t42-', dir=root)
    shim = os.path.join(sb, 'shim')
    os.makedirs(shim)
    rec = os.path.join(sb, 'helm.rec')
    with open(os.path.join(shim, 'helm'), 'w') as f:
        f.write('#!/bin/sh\n')
        f.write('printf \'helm %%s\\n\' "$*" >> "%s"\n' % rec)
        f.write('if [ "$1" = "dependency" ]; then\n  if [ "$2" = "update" ]; then\n    echo "TALK: dep update $3"\n  else\n    printf \'NAME\\tVERSION\\tREPOSITORY\\tSTATUS\\nargo-cd\\t10.18.2\\thttps://argoproj.github.io/argo-helm\\tmissing\\ncert-manager\\tv1.21.3\\thttps://charts.jetstack.io\\tmissing\\ngateway-api-crds\\t1.2.5\\thttps://charts.christianhuth.de\\tmissing\\n\\n\'\n  fi\nelif [ "$1" = "repo" ]; then\n  echo "TALK: repo add $3 $4"\nfi\nexit 0\n')
    os.chmod(os.path.join(shim, 'helm'), 0o755)
    if with_script:
        os.makedirs(os.path.join(sb, 'scripts'))
        with open(os.path.join(sb, 'scripts', 'forgejo-helm-repo-add.sh'), 'w') as f:
            f.write('#!/bin/sh\n'
                    'helm repo add argo-cd https://argoproj.github.io/argo-helm\n'
                    'helm repo add cert-manager https://charts.jetstack.io\n'
                    'helm repo add gateway-api-crds https://charts.christianhuth.de\n'
                    'exit 0\n')
        os.chmod(os.path.join(sb, 'scripts', 'forgejo-helm-repo-add.sh'), 0o755)
    if with_locks:
        for c in ('a', 'b'):
            os.makedirs(os.path.join(sb, 'charts', c))
            open(os.path.join(sb, 'charts', c, 'Chart.lock'), 'w').write('dependencies: []\n')
    return sb


def pre_files(sb):
    out = set()
    for dirpath, _, filenames in os.walk(sb):
        for fn in filenames:
            out.add(os.path.join(dirpath, fn))
    return out


def find_marker(sb, marker, pre):
    for dirpath, _, filenames in os.walk(sb):
        for fn in filenames:
            p = os.path.join(dirpath, fn)
            if p in pre:
                continue
            try:
                if marker in open(p, errors='ignore').read():
                    return p
            except OSError:
                pass
    return None


def has_count(text, n):
    return any(re.search(r'\b%d\b' % n, l) for l in text.splitlines())


def run(text, sb, debug):
    e = os.environ.copy()
    e['PATH'] = os.path.join(sb, 'shim') + os.pathsep + e['PATH']
    e['GITHUB_WORKSPACE'] = sb
    e['FORGEJO_WORKSPACE'] = sb
    if debug:
        e['DEBUG'] = 'true'
    else:
        e['DEBUG'] = ''  # unset repo variable renders empty on the platform; a missing env would die under set -u
    return subprocess.run(['bash', '-c', text], cwd=sb, capture_output=True, text=True, env=e, timeout=120)


root = tempfile.mkdtemp(prefix='forgejo-t42-')
try:
    # (i) repo-add leg — the test-build "Add repositories" step, executed whole
    # (post-C04 it is set -eu + the DEBUG-gated script invocation).
    body = step_body('test-build', 'Add repositories')
    need(body is not None, 'no test-build Add repositories step (harness fault — t6 owns that red)')
    sb = make_sandbox(root, with_script=True, with_locks=True)
    pre = pre_files(sb)
    r = run(normalize(body), sb, debug=False)
    out = r.stdout
    if r.returncode != 0:
        print(f'FAIL: t42: repo-add leg default run exited {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the captured form must run clean over the stub helm', file=sys.stderr)
        sys.exit(1)
    if 'TALK:' in out:
        print('FAIL: t42: repo-add leg DEFAULT run emitted per-repo chatter on stdout — the captured form must redirect to a log file + one summary line (C02 task b)', file=sys.stderr)
        sys.exit(1)
    log = find_marker(sb, 'TALK:', pre)
    if log is None:
        print('FAIL: t42: repo-add leg default run wrote no log file carrying the chatter — the capture must land the per-repo output in a per-leg log file (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if not has_count(out, 3):
        print(f'FAIL: t42: repo-add leg default run summary carries no count matching the fixture (3 repos): {out.splitlines()!r} — the one-line summary must state the added-repo count (C02 AC2)', file=sys.stderr)
        sys.exit(1)
    r2 = run(normalize(body), sb, debug=True)
    if r2.returncode != 0:
        print(f'FAIL: t42: repo-add leg DEBUG=true run exited {r2.returncode} ({(r2.stderr.strip() or r2.stdout.strip())[-140:]!r})', file=sys.stderr)
        sys.exit(1)
    if r2.stdout.count('TALK:') < 3:
        print('FAIL: t42: repo-add leg DEBUG=true run shows no per-repo chatter — the DEBUG arm must run the uncaptured direct form (C02 task b)', file=sys.stderr)
        sys.exit(1)
    rm = run(normalize(body) + '\nhelm repo add rogue https://rogue.example/rogue\n', sb, debug=False)
    if 'TALK: repo add rogue' not in rm.stdout:
        print('FAIL: t42: an UNGUARDED helm repo add outside the capture did not reach stdout — the capture teeth cannot bite (the mutant must red)', file=sys.stderr)
        sys.exit(1)

    # (ii) dep-update capture — the test-build matrix leg.
    smoke = step_body('test-build', 'Lint and package smoke')
    need(smoke is not None, 'no test-build Lint and package smoke step (harness fault — t19 owns that red)')
    sp = guard_span(smoke)
    if sp is None:
        print('FAIL: t42: the test-build dep-update leg carries no vars.DEBUG guard — the helm dependency update chatter must be captured by default (C02 task b; red until it lands)', file=sys.stderr)
        sys.exit(1)
    block = '\n'.join(smoke.splitlines()[sp[0]:sp[1] + 1])
    sb2 = make_sandbox(root, with_script=False, with_locks=False)
    pre2 = pre_files(sb2)
    r = run(normalize(block), sb2, debug=False)
    if r.returncode != 0:
        print(f'FAIL: t42: dep-update leg default run exited {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the captured form must run clean', file=sys.stderr)
        sys.exit(1)
    if 'TALK: dep update' in r.stdout:
        print('FAIL: t42: dep-update leg DEFAULT run emitted per-chart chatter on stdout — it must be captured to the log file + summary (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if find_marker(sb2, 'TALK:', pre2) is None:
        print('FAIL: t42: dep-update leg default run wrote no log file carrying the chatter (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if not has_count(r.stdout, 1):
        print(f'FAIL: t42: dep-update leg default summary carries no count matching the fixture (1 chart): {r.stdout.splitlines()!r} — the one-line summary must state the updated-chart count (C02 AC2)', file=sys.stderr)
        sys.exit(1)
    r2 = run(normalize(block), sb2, debug=True)
    if r2.returncode != 0 or 'TALK: dep update' not in r2.stdout:
        print('FAIL: t42: dep-update leg DEBUG=true run shows no per-chart chatter — the DEBUG arm must run the uncaptured direct form (C02 task b)', file=sys.stderr)
        sys.exit(1)
    rm = run(normalize(block) + '\nhelm dependency update charts/rogue\n', sb2, debug=False)
    if 'TALK: dep update charts/rogue' not in rm.stdout:
        print('FAIL: t42: an UNGUARDED helm dependency update outside the capture did not reach stdout — the capture teeth cannot bite (the mutant must red)', file=sys.stderr)
        sys.exit(1)

    # (iii) dep-update capture — the bump-job full-tree self-heal loop.
    bump = step_body('bump', 'Bump changed charts')
    need(bump is not None, 'no bump step (harness fault — t22 owns that red)')
    sp = guard_span(bump)
    if sp is None:
        print('FAIL: t42: the bump self-heal leg carries no vars.DEBUG guard — the heal loop output must be captured by default (C02 task b; behavior unchanged, D47.1; red until it lands)', file=sys.stderr)
        sys.exit(1)
    need('charts/*/Chart.lock' in '\n'.join(bump.splitlines()[sp[0]:sp[1] + 1]),
         'the bump DEBUG guard does not wrap the Chart.lock self-heal loop — only the heal loop output is captured; its BEHAVIOR is unchanged (D47.1)')
    block = '\n'.join(bump.splitlines()[sp[0]:sp[1] + 1])
    sb3 = make_sandbox(root, with_script=False, with_locks=True)
    pre3 = pre_files(sb3)
    r = run(normalize(block), sb3, debug=False)
    if r.returncode != 0:
        print(f'FAIL: t42: self-heal leg default run exited {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the captured form must run clean over the fixture locks', file=sys.stderr)
        sys.exit(1)
    if 'TALK: dep update' in r.stdout:
        print('FAIL: t42: self-heal leg DEFAULT run emitted per-chart chatter on stdout — it must be captured (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if find_marker(sb3, 'TALK:', pre3) is None:
        print('FAIL: t42: self-heal leg default run wrote no log file carrying the chatter (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if not has_count(r.stdout, 2):
        print(f'FAIL: t42: self-heal leg default summary carries no count matching the fixture (2 locks): {r.stdout.splitlines()!r} — the one-line summary must state the healed-lock count (C02 AC2)', file=sys.stderr)
        sys.exit(1)
    r2 = run(normalize(block), sb3, debug=True)
    if r2.returncode != 0 or r2.stdout.count('TALK: dep update') < 2:
        print('FAIL: t42: self-heal leg DEBUG=true run shows no per-chart chatter — the DEBUG arm must run the uncaptured direct form (C02 task b)', file=sys.stderr)
        sys.exit(1)

    # statics: all five (b) sites sit inside a vars.DEBUG guard.
    for jn in ('test-build', 'release', 'forgejo-publish'):
        b = step_body(jn, 'Add repositories')
        lines = (b or '').splitlines()
        idx = [i for i, l in enumerate(lines) if 'bash scripts/forgejo-helm-repo-add.sh' in l and not l.strip().startswith('#')]
        if not idx:
            print(f'FAIL: t42: {jn} Add repositories leg has no scripts/forgejo-helm-repo-add.sh invocation — the capture wraps C04\'s extracted script (wave 4, D6); red until C04 lands', file=sys.stderr)
            sys.exit(1)
        sp = guard_span(b)
        if sp is None or not any(sp[0] <= i <= sp[1] for i in idx):
            print(f'FAIL: t42: {jn} Add repositories script invocation is not inside a vars.DEBUG guard (C02 task b)', file=sys.stderr)
            sys.exit(1)
    idx = [i for i, l in enumerate(smoke.splitlines()) if 'helm dependency update' in l and not l.strip().startswith('#')]
    need(idx and guard_span(smoke) and all(guard_span(smoke)[0] <= i <= guard_span(smoke)[1] for i in idx),
         'the test-build helm dependency update call is not inside a vars.DEBUG guard (C02 task b)')
    idx = [i for i, l in enumerate(bump.splitlines()) if 'helm dependency update' in l and not l.strip().startswith('#')]
    need(idx and guard_span(bump) and all(guard_span(bump)[0] <= i <= guard_span(bump)[1] for i in idx),
         'the bump self-heal helm dependency update call is not inside a vars.DEBUG guard (C02 task b)')
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t42: see the t42 detail above"
fi
ok "t42: repo-add + dep-update capture executed over a stub helm — default run: no chatter on stdout, log file written, one-line summary count matches the fixture; DEBUG=true: chatter uncaptured; unguarded-invocation mutants red; all five (b) sites inside vars.DEBUG guards (C02 AC2)"


# --- t43: output capture — the cr package/upload/index echo, DEBUG-gated (C02 AC3) ---
# The release leg's cr sequence + the forgejo-publish Package charts leg
# (C03's changed-set scoped shape, step untouched — only its output is
# captured) become DEBUG-gated: default = per-leg log file + one summary line
# (package count, upload result, index verdict); DEBUG=true = the uncaptured
# form. Executed over a stub cr recording argv + emitting CRECHO echo, with a
# tolerant git shim (the gh-pages prep lines) and a no-op curl; an unguarded
# cr package mutant reddens.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t43: {msg}', file=sys.stderr)
        sys.exit(1)


def step_body(jn, name_part):
    for s in (jobs.get(jn) or {}).get('steps', []):
        if isinstance(s, dict) and name_part in str(s.get('name', '')):
            return str(s.get('run', ''))
    return None


def guard_blocks(body):
    lines = body.splitlines()
    blocks = []
    for i, l in enumerate(lines):
        if l.strip().startswith('if [') and 'vars.DEBUG' in l:
            depth = 0
            for j in range(i, len(lines)):
                t = lines[j].strip()
                if re.match(r'^if\b', t):
                    depth += 1
                if re.match(r'^fi\b', t):
                    depth -= 1
                    if depth == 0:
                        blocks.append((i, j))
                        break
    return blocks


def normalize(body):
    b = re.sub(r'\$\{\{\s*needs\.changes\.outputs\.charts\s*\}\}', '"$CHARTS_JSON"', body)
    b = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', body)
    left = [l for l in b.splitlines() if '${{' in l]
    if left:
        print(f'FAIL: t43: the staged block still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def make_sandbox(root, label):
    sb = tempfile.mkdtemp(prefix='forgejo-t43-' + label, dir=root)
    shim = os.path.join(sb, 'shim')
    os.makedirs(shim)
    rec = os.path.join(sb, 'cr.rec')
    with open(os.path.join(shim, 'cr'), 'w') as f:
        f.write('#!/bin/sh\n')
        f.write('printf \'cr %%s\\n\' "$*" >> "%s"\n' % rec)
        f.write('echo "CRECHO: $*"\nexit 0\n')
    with open(os.path.join(shim, 'git'), 'w') as f:
        f.write('#!/bin/sh\nif [ "$1" = "remote" ] || [ "$1" = "fetch" ]; then exit 0; fi\nexec /usr/bin/git "$@"\n')
    with open(os.path.join(shim, 'curl'), 'w') as f:
        f.write('#!/bin/sh\nexit 0\n')
    for n in ('cr', 'git', 'curl'):
        os.chmod(os.path.join(shim, n), 0o755)
    return sb


def pre_files(sb):
    out = set()
    for dirpath, _, filenames in os.walk(sb):
        for fn in filenames:
            out.add(os.path.join(dirpath, fn))
    return out


def find_marker(sb, marker, pre):
    for dirpath, _, filenames in os.walk(sb):
        for fn in filenames:
            p = os.path.join(dirpath, fn)
            if p in pre:
                continue
            try:
                if marker in open(p, errors='ignore').read():
                    return p
            except OSError:
                pass
    return None


def has_count(text, n):
    return any(re.search(r'\b%d\b' % n, l) for l in text.splitlines())


def run(text, sb, debug):
    e = os.environ.copy()
    e['PATH'] = os.path.join(sb, 'shim') + os.pathsep + e['PATH']
    e['GITHUB_WORKSPACE'] = sb
    e['FORGEJO_WORKSPACE'] = sb
    e['CR_TOKEN'] = 'dummy-token'
    e['PUSH_URL'] = 'https://example.invalid'
    e['CHARTS_JSON'] = '["a", "b"]'
    if debug:
        e['DEBUG'] = 'true'
    else:
        e['DEBUG'] = ''  # unset repo variable renders empty on the platform; a missing env would die under set -u
    return subprocess.run(['bash', '-c', text], cwd=sb, capture_output=True, text=True, env=e, timeout=120)


root = tempfile.mkdtemp(prefix='forgejo-t43-')
try:
    for jn in ('release', 'forgejo-publish'):
        name = 'Publish GitHub Releases' if jn == 'release' else 'Package charts'
        body = step_body(jn, name)
        need(body is not None, f'{jn} has no cr package step (harness fault — t35 owns that red)')
        blocks = [b for b in guard_blocks(body) if 'cr ' in '\n'.join(body.splitlines()[b[0]:b[1] + 1])]
        if not blocks:
            print(f'FAIL: t43: {jn} cr sequence carries no vars.DEBUG guard — the cr package/upload/index echo must be captured by default (C02 task c; red until it lands)', file=sys.stderr)
            sys.exit(1)
        for bi, (i, j) in enumerate(blocks):
            block = '\n'.join(body.splitlines()[i:j + 1])
            sb = make_sandbox(root, f'{jn}{bi}')
            pre = pre_files(sb)
            r = run(normalize(block), sb, debug=False)
            if r.returncode != 0:
                print(f'FAIL: t43: {jn} cr block {bi} default run exited {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the captured form must run clean over a stub cr', file=sys.stderr)
                sys.exit(1)
            if 'CRECHO:' in r.stdout:
                print(f'FAIL: t43: {jn} cr block {bi} DEFAULT run emitted cr echo on stdout — it must be captured to the log file + summary (C02 task c)', file=sys.stderr)
                sys.exit(1)
            if find_marker(sb, 'CRECHO:', pre) is None:
                print(f'FAIL: t43: {jn} cr block {bi} default run wrote no log file carrying the cr echo (C02 task c)', file=sys.stderr)
                sys.exit(1)
            rec = []
            recfile = os.path.join(sb, 'cr.rec')
            if os.path.exists(recfile):
                rec = [l for l in open(recfile).read().splitlines() if l.startswith('cr package ')]
            pk = [l[len('cr package '):].split() for l in rec]
            need(pk == [['charts/a'], ['charts/b']],
                 f'{jn} cr block {bi}: cr package invocations are {pk!r}, expected exactly [charts/a] then [charts/b] (the C03 changed-set shape inside the C02 capture; D6 final shape)')
            if not has_count(r.stdout, 2):
                print(f'FAIL: t43: {jn} cr block {bi} default summary carries no package count matching the fixture (2): {r.stdout.splitlines()!r} — the one-line summary must state the package count (C02 AC3)', file=sys.stderr)
                sys.exit(1)
            r2 = run(normalize(block), sb, debug=True)
            if r2.returncode != 0 or 'CRECHO:' not in r2.stdout:
                print(f'FAIL: t43: {jn} cr block {bi} DEBUG=true run shows no cr echo — the DEBUG arm must run the uncaptured form (C02 task c)', file=sys.stderr)
                sys.exit(1)
            rm = run(normalize(block) + '\ncr package charts/rogue\n', sb, debug=False)
            if 'CRECHO: package charts/rogue' not in rm.stdout:
                print(f'FAIL: t43: an UNGUARDED cr package outside the capture did not reach stdout — the capture teeth cannot bite (the mutant must red)', file=sys.stderr)
                sys.exit(1)
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t43: see the t43 detail above"
fi
ok "t43: cr capture executed over a stub cr — default run: no cr echo on stdout, log file written, package count 2 summary, the C03 changed-set package shape intact; DEBUG=true: echo uncaptured; unguarded cr package mutant red (C02 AC3)"

# --- t44: executed diag gates — the heavy dump lines, DEBUG-gated in both files (C02 AC4) ---
# build-containers + builder-bootstrap diag steps: the three heavy dump lines
# (env | grep ACTIONS_, docker buildx version, docker info) live only inside
# a DEBUG guard that evaluates false when the variable is unset; the
# one-line ROLE/event/run echoes stay ungated (OQ8). Executed over a stub
# docker recording argv + a real env carrying an ACTIONS_ variable; an
# unguarded docker info added outside the guard reddens.
if ! python3 - <<'PY'
import os, re, shutil, subprocess, sys, tempfile

def need(cond, msg):
    if not cond:
        print(f'FAIL: t44: {msg}', file=sys.stderr)
        sys.exit(1)


def normalize(body):
    b = body.replace('${{ vars.DEBUG }}', '"$DEBUG"')
    if '${{' in b:
        left = [l for l in b.splitlines() if '${{' in l]
        print(f'FAIL: t44: the staged block still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def guard_span(body):
    lines = body.splitlines()
    for i, l in enumerate(lines):
        if l.strip().startswith('if [') and 'vars.DEBUG' in l:
            depth = 0
            for j in range(i, len(lines)):
                t = lines[j].strip()
                if re.match(r'^if\b', t):
                    depth += 1
                if re.match(r'^fi\b', t):
                    depth -= 1
                    if depth == 0:
                        return (i, j)
    return None


def make_sandbox(root, label):
    sb = tempfile.mkdtemp(prefix='forgejo-t44-' + label, dir=root)
    shim = os.path.join(sb, 'shim')
    os.makedirs(shim)
    rec = os.path.join(sb, 'docker.rec')
    with open(os.path.join(shim, 'docker'), 'w') as f:
        f.write('#!/bin/sh\n')
        f.write('printf \'docker %%s\\n\' "$*" >> "%s"\n' % rec)
        f.write('if [ "$1" = "info" ]; then echo "DOCKER-TALK: info"; fi\n')
        f.write('if [ "$1" = "buildx" ]; then echo "DOCKER-TALK: buildx version"; fi\n')
        f.write('exit 0\n')
    os.chmod(os.path.join(shim, 'docker'), 0o755)
    return sb


def run(block, sb, debug):
    e = os.environ.copy()
    e['PATH'] = os.path.join(sb, 'shim') + os.pathsep + e['PATH']
    e['ACTIONS_FOO'] = 'bar'
    if debug:
        e['DEBUG'] = 'true'
    else:
        e['DEBUG'] = ''  # unset repo variable renders empty on the platform; a missing env would die under set -u
    return subprocess.run(['bash', '-c', block], cwd=sb, capture_output=True, text=True, env=e, timeout=120)


root = tempfile.mkdtemp(prefix='forgejo-t44-')
try:
    for f in ('build-containers.yaml', 'builder-bootstrap.yaml'):
        import yaml
        doc = yaml.safe_load(open('.forgejo/workflows/' + f).read()) or {}
        heavies = []
        for job in (doc.get('jobs') or {}).values():
            if not isinstance(job, dict):
                continue
            for s in (job.get('steps') or []):
                if isinstance(s, dict) and str(s.get('name', '')) == 'diag' and 'docker info' in str(s.get('run', '')):
                    heavies.append(str(s.get('run', '')))
        need(heavies, f'{f} has no heavy diag step (the env-grep / buildx / docker-info dumps) — harness fault')
        for body in heavies:
            sp = guard_span(body)
            if sp is None:
                print(f'FAIL: t44: {f} diag step carries no vars.DEBUG guard — the three heavy dump lines must be gated (unset variable evaluates false; C02 task d; red until it lands)', file=sys.stderr)
                sys.exit(1)
            block = '\n'.join(body.splitlines()[sp[0]:sp[1] + 1])
            # static || true pins: still guarded WHERE THEY WERE (env-grep +
            # buildx guarded, the bare docker info unguarded — unchanged).
            blines = block.splitlines()
            eg = [l for l in blines if 'env | grep ACTIONS_' in l and not l.lstrip().startswith('#')]
            bx = [l for l in blines if 'docker buildx version' in l and not l.lstrip().startswith('#')]
            di = [l for l in blines if 'docker info' in l and not l.lstrip().startswith('#')]
            need(eg and eg[0].rstrip().endswith('|| true'), f'{f}: `env | grep ACTIONS_` lost its || true guard (C02 task d — guarded where it was)')
            need(bx and bx[0].rstrip().endswith('|| true'), f'{f}: `docker buildx version` lost its || true guard (C02 task d — guarded where it was)')
            need(di and not di[0].rstrip().endswith('|| true'), f'{f}: `docker info` gained a || true guard it never had — the shape is unchanged (C02 task d)')
            sb = make_sandbox(root, f)
            r = run(normalize(block), sb, debug=False)
            if r.returncode != 0:
                print(f'FAIL: t44: {f} diag default run exited {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the gated shape must run clean', file=sys.stderr)
                sys.exit(1)
            log = open(os.path.join(sb, 'docker.rec')).read() if os.path.exists(os.path.join(sb, 'docker.rec')) else ''
            if 'ACTIONS_FOO=bar' in (r.stdout + r.stderr):
                print(f'FAIL: t44: {f} DEFAULT run emitted the env dump — the heavy lines must be gated off when the variable is unset (C02 AC4)', file=sys.stderr)
                sys.exit(1)
            if 'info' in log.split() or 'buildx' in log.split():
                print(f'FAIL: t44: {f} DEFAULT run invoked the heavy docker commands (rec={log!r}) — the guard must evaluate false when unset (C02 AC4)', file=sys.stderr)
                sys.exit(1)
            r2 = run(normalize(block), sb, debug=True)
            if r2.returncode != 0:
                print(f'FAIL: t44: {f} DEBUG=true run exited {r2.returncode} ({(r2.stderr.strip() or r2.stdout.strip())[-140:]!r})', file=sys.stderr)
                sys.exit(1)
            log2 = open(os.path.join(sb, 'docker.rec')).read() if os.path.exists(os.path.join(sb, 'docker.rec')) else ''
            if 'ACTIONS_FOO=bar' not in (r2.stdout + r2.stderr):
                print(f'FAIL: t44: {f} DEBUG=true run did not emit the env dump (C02 task d)', file=sys.stderr)
                sys.exit(1)
            if 'info' not in log2.split() or 'buildx' not in log2.split():
                print(f'FAIL: t44: {f} DEBUG=true run did not fire the heavy docker commands (rec={log2!r}) (C02 task d)', file=sys.stderr)
                sys.exit(1)
            rm = run(normalize(block) + '\ndocker info\n', sb, debug=False)
            logm = open(os.path.join(sb, 'docker.rec')).read() if os.path.exists(os.path.join(sb, 'docker.rec')) else ''
            if 'info' not in logm.split():
                print(f'FAIL: t44: an UNGUARDED docker info added outside the guard did not execute — the gate teeth cannot bite (the mutant must red)', file=sys.stderr)
                sys.exit(1)
            # one-line echoes stay ungated (OQ8): they precede the guard.
            need(sp[0] > 0, f'{f}: the guard opens at line 0 — the one-line echoes cannot be ungated (OQ8)')
            pre = body.splitlines()[:sp[0]]
            need(any('echo "ROLE=' in l for l in pre), f'{f}: the one-line ROLE echo is missing before the guard (OQ8 — it stays ungated)')
            need(any('echo "event=' in l for l in pre), f'{f}: the one-line event/run echo is missing before the guard (OQ8 — it stays ungated)')
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t44: see the t44 detail above"
fi
ok "t44: executed diag gates in build-containers + builder-bootstrap — unset variable: no env dump / docker info / buildx version; DEBUG=true: all three fire with their || true posture intact; unguarded docker info mutant red; the one-line ROLE/event echoes stay ungated (C02 AC4, OQ8)"

# --- t45: the set -euo pipefail invariant — 52 workflow run blocks + 6 script lines (C27 recount) ---
# D2's law: the quieting redirect does not endorse gating set -e. The
# occurrence count (C26 recount — MEASURE-wins law stands): 52 workflow run
# blocks across EIGHT files (build-charts 16→18 at the per-object-tag
# cutover: publish-tag's leg guard + mint block). The C18 fold removed the 14 in-lane dind debug
# toggle blocks C17 had added (build-charts 22→16, build-containers 18→14,
# main-sync 2→1, coder-template-push 10→7) and had added the dispatch-only
# set-dind-debug.yaml with ONE run block; C22 retired that lane file whole
# (RESEARCH R8: POST /loglevel never existed) — 50→49, NINE→EIGHT files,
# every surviving file's per-file count unmoved. The C16 composition
# underneath was 16/14/1/7 per lane file (C25 lifts charts to 18): one leg-guard block per gated work
# leg, the bump sentinel arm INLINE (C16-5, +0); main-sync's single block is
# the marker write; push-gh's pair died at D43 (D44(5)'s MEASURE-wins law)
# plus forgejo-container-detect.sh set -eu,
# coder-template-detect.sh set -eu, mirror-push.sh set -eu (script class,
# NOT pipefail — D20's header law, surviving D41), forgejo-tag-state.sh set -eu
# (the C23 tag-state helper, same script class), cf159-tag-bootstrap.sh set -eu
# (the C24 seed bootstrap, same script class), coder-template-push.sh set -euo pipefail.
# C26 (containers ledger fold): the C26 Tasks predicted NET-neutral 51→51 on
# a two-N-derive-blocks-die decomposition, but the C26 reference shape
# (login+walk merges, dedicated detect-job ledger step, dedicated final mint
# step — the decomposition the containers suite's t20/t21/t23 pins make
# mandatory) MEASURED 15 blocks on the containers lane: only the ghcr-side
# derive block dies, the forge derive already rode the login block, mint
# lands, the ledger lands. The C26 landing commit measured the same split —
# per-file 18/15/1/7/3/2/3/3, TOTAL 52 — and the constants moved there with
# that record (MEASURE-WINS, C26 AC4).
# C27 (marker-era death on the two container lanes): the measure on the
# ledger-era reference shape is per-file 18/14/1/8/3/2/3/3 — TOTAL 52
# UNMOVED. build-containers 15→14: the marker-resolver step (its own
# run-headed block) dies with the aggregate read. coder-template-push
# 7→8: the resolver block dies and the ledger + final-mint blocks join
# (the containers lane's C26 pair, ported). The charts lane byte-unmoved
# (main-sync.yaml is byte-frozen this chunk; only the resolver census
# moves). The constants below carry the C27 record (MEASURE-WINS).
# Mutation-proven: flipping one block to `set -u` drops the count by exactly one.
if ! python3 - <<'PY'
import os, re, sys, tempfile, yaml

def need(cond, msg):
    if not cond:
        print(f'FAIL: t45: {msg}', file=sys.stderr)
        sys.exit(1)


FILES = ['build-charts', 'build-containers', 'main-sync', 'coder-template-push', 'builder-bootstrap', 'renovate',
         'push-mirrors', 'push-argocd']
# C22 recount (MEASURE-wins law stands): the four lane files carry one block
# per step-bearing job (C18 shape) — build-charts 18 (C25: +2 from the
# publish-tag leg guard and its mint block), build-containers 14 (C26 had
# landed 15; C27 −1: the marker-resolver block dies with the aggregate
# read),
# main-sync 1 (advance-marker's marker write — byte-frozen, t45's only
# charts-lane movement is the census comment), coder-template-push 8 (C27:
# −1 the resolver block, +2 the ledger + final-mint blocks — the C26
# containers pair ported); the
# C18 set-dind-debug lane file and its single run block were RETIRED at C22
# (RESEARCH R8), so it is no longer in the inventory. The bump sentinel arm
# stays INLINE (C16-5), the fan-outs and renovate/bootstrap ride unchanged.
EXPECTED = {'build-charts': 18, 'build-containers': 14, 'main-sync': 1, 'coder-template-push': 8,
            'builder-bootstrap': 3, 'renovate': 2, 'push-mirrors': 3, 'push-argocd': 3}


def count_blocks(path):
    doc = yaml.safe_load(open(path).read()) or {}
    n = 0
    for j in (doc.get('jobs') or {}).values():
        if not isinstance(j, dict):
            continue
        for s in (j.get('steps') or []):
            if isinstance(s, dict) and 'run' in s and str(s['run']).strip():
                first = str(s['run']).lstrip().splitlines()[0]
                if first == 'set -euo pipefail':
                    n += 1
    return n


def flipped_count(path, old, new):
    raw = open(path).read()
    lines = raw.splitlines(True)
    done = False
    out = []
    for l in lines:
        if not done and re.match(r'^\s*' + re.escape(old) + r'\s*$', l):
            out.append(l.replace(old, new))
            done = True
        else:
            out.append(l)
    need(done, f'the mutation did not bite on {path} (no {old!r} line) — a probe that cannot bite proves nothing')
    fd, tmp = tempfile.mkstemp(suffix='.yaml')
    with os.fdopen(fd, 'w') as f:
        f.writelines(out)
    try:
        return count_blocks(tmp)
    finally:
        os.unlink(tmp)


tot = 0
for f in FILES:
    p = '.forgejo/workflows/' + f + '.yaml'
    need(os.path.isfile(p), f'{p} absent — the C07 fan-out pair is part of the eight-file inventory (C22 retired the set-dind-debug lane; t1 of forgejo-ci-surface fences the same set)')
    c = count_blocks(p)
    need(c == EXPECTED[f], f'{f}: {c} run blocks open with `set -euo pipefail`, expected {EXPECTED[f]} (the D2 law — the C02 redirect must not touch errexit; C02 AC6)')
    tot += c
    fc = flipped_count(p, 'set -euo pipefail', 'set -u')
    need(fc == EXPECTED[f] - 1, f'{f}: the set -u flip produced {fc}, expected {EXPECTED[f] - 1} — the count leg must see the flip (mutation tooth)')
need(tot == 52, f'total workflow run blocks is {tot}, expected 52 (C27 recount: the marker-era death on the two container lanes moves ONLY the split — build-containers 15→14 as the marker-resolver block dies, coder-template-push 7→8 as the resolver dies and the ledger + final-mint blocks join (the C26 containers pair ported) — so TOTAL stays 52, MEASURED on the staged ledger-era workflows, D66/D68/D70; the rest unmoved: build-charts 18, main-sync 1 (byte-frozen this chunk), bootstrap/renovate/fan-outs 3/2/3/3; MEASURE-wins: if the landed tree measures differently, MEASURE wins and this constant moves with the record)')


def script_line_count(path, pat):
    return len(re.findall(r'(?m)^\s*' + re.escape(pat) + r'\s*$', open(path).read()))


for f, pat in (('scripts/forgejo-container-detect.sh', 'set -eu'),
               ('scripts/coder-template-detect.sh', 'set -eu'),
               ('scripts/mirror-push.sh', 'set -eu'),
               ('scripts/forgejo-tag-state.sh', 'set -eu'),
               ('scripts/cf159-tag-bootstrap.sh', 'set -eu')):
    need(os.path.isfile(f), f'{f} absent (a scripts/ member of the t45 script-line inventory — C23 r1 Nit-2: the old per-file provenance wording mis-attributed past this entry)')
    c = script_line_count(f, pat)
    need(c == 1, f'{f}: {c} `set -eu` line(s), expected exactly 1 (C02 AC6)')
    need(script_line_count(f, 'set -euo pipefail') == 0, f'{f}: a `set -euo pipefail` line crept in (C02 AC6)')
    raw = open(f).read()
    fd, tmp = tempfile.mkstemp(suffix='.sh')
    with os.fdopen(fd, 'w') as fh:
        fh.write(re.sub(r'(?m)^(\s*)set -eu\s*$', r'\1set -u', raw, count=1))
    need(script_line_count(tmp, pat) == 0, f'{f}: the set -u flip is invisible to the line counter (mutation tooth)')
    os.unlink(tmp)

p = 'scripts/coder-template-push.sh'
c = script_line_count(p, 'set -euo pipefail')
need(c == 1, f'{p}: {c} `set -euo pipefail` line(s), expected exactly 1 (C02 AC6)')
raw = open(p).read()
fd, tmp = tempfile.mkstemp(suffix='.sh')
with os.fdopen(fd, 'w') as fh:
    fh.write(re.sub(r'(?m)^(\s*)set -euo pipefail\s*$', r'\1set -u', raw, count=1))
need(script_line_count(tmp, 'set -euo pipefail') == 0, f'{p}: the set -u flip is invisible to the line counter (mutation tooth)')
os.unlink(tmp)
PY
then
  fail "t45: see the t45 detail above"
fi
ok "t45: the set -euo pipefail occurrence count is invariant — 52 workflow run blocks across the eight workflow files (18/14/1/8 for the lane files — C25's publish-tag guard+mint joined the charts lane (16→18), C26's ledger+mint joined the containers lane while its ghcr-side N-derive block died (14→15), and C27's marker-era death moves the SPLIT only: build-containers 15→14 (resolver block dies) and coder-template-push 7→8 (resolver dies, ledger+mint join — the C26 pair ported), 3/2/3/3 for bootstrap/renovate/fan-outs; the C18 set-dind-debug lane and its single block retired at C22 per RESEARCH R8; C27 recount: TOTAL stays 52 recorded per MEASURE-WINS) + the six script set lines (the two detect scripts, mirror-push.sh, forgejo-tag-state.sh and cf159-tag-bootstrap.sh script-class set -eu, coder-template-push.sh pipefail), with the set -u flip mutation proven on every file (C02 AC6, D2; C22 recount: the lane file is gone, every surviving per-file count unmoved; C24 roster gain: TOTAL 49 UNMOVED, zero workflow bytes)"

# --- t46: executed empty-sha= write — the nothing-to-bump branch (C05 F1) ----
# The no-op fan's failure (DIAGNOSE-MERGE P2): the bump job needs-skips and
# the never-written step-output key leaves act's needs-chain expression
# UNRESOLVED — a literal the consumer then explodes on before the D54
# fallback can run. The F1 write makes the missing-key-vs-empty distinction
# load-bearing: an explicit empty sha= resolves to empty (the consumer's
# fallback consumes it). Executed whole-step over the stub shims (the
# t35/t42/t43 pattern): C16 re-aims the fixture CHARTS_JSON to the SENTINEL
# '["none"]' (the producer's only empty answer now, C16-6) — the F1 contract
# survives unchanged on that path: rc 0 + the nothing-to-bump verdict + the
# output file carries sha=. Red at base: the 1ada03a50 no-write lineage
# exits 0 without the write.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t46: {msg}', file=sys.stderr)
        sys.exit(1)


def bump_step_body():
    for s in (jobs.get('bump') or {}).get('steps', []):
        if isinstance(s, dict) and 'nothing to bump' in str(s.get('run', '')):
            return str(s.get('run', ''))
    return None


def normalize(body):
    b = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', body)
    left = [l for l in b.splitlines() if '${{' in l]
    if left:
        print(f'FAIL: t46: the staged step still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def run_bump(body):
    sb = tempfile.mkdtemp(prefix='forgejo-t46-')
    shim = os.path.join(sb, 'shim')
    os.makedirs(shim)
    # git: fetch/reset/config no-op (no remote to talk to); the rest pass
    # through to the real git (the success arm's rev-parse is t33's pin).
    with open(os.path.join(shim, 'git'), 'w') as f:
        f.write('#!/bin/sh\nif [ "$1" = "fetch" ] || [ "$1" = "reset" ] || [ "$1" = "config" ]; then exit 0; fi\nexec /usr/bin/git "$@"\n')
    # curl: the -o target must exist (the version walk opens it); the stub
    # creates it empty — an empty published index guards nothing, the walk is
    # the derivation term and the index only guards re-mints.
    with open(os.path.join(shim, 'curl'), 'w') as f:
        f.write('#!/bin/sh\nwhile [ $# -gt 0 ]; do case "$1" in -o) shift; if [ -n "$1" ]; then : > "$1"; fi;; esac; shift; done\nexit 0\n')
    with open(os.path.join(shim, 'helm'), 'w') as f:
        f.write('#!/bin/sh\nexit 0\n')
    with open(os.path.join(shim, 'cr'), 'w') as f:
        f.write('#!/bin/sh\nexit 0\n')
    for n in ('git', 'curl', 'helm', 'cr'):
        os.chmod(os.path.join(shim, n), 0o755)
    out = os.path.join(sb, 'out.txt')
    e = os.environ.copy()
    e['PATH'] = shim + os.pathsep + e['PATH']
    e['CHARTS_JSON'] = '["none"]'  # C16-6: the sentinel is the producer's only empty answer
    e['PUBLISHED_INDEX'] = 'https://example.invalid'
    e['GITHUB_ACTOR'] = 'test'
    e['GITHUB_OUTPUT'] = out
    e['DEBUG'] = ''  # the platform renders an unset repo variable as empty; a missing env would die under set -u
    r = subprocess.run(['bash', '-c', body], cwd=sb, capture_output=True, text=True, env=e, timeout=120)
    return r, out, sb


body = bump_step_body()
need(body is not None, 'no bump step with a nothing-to-bump branch to execute (harness fault — t33 owns the step red)')
r, out, sb = run_bump(normalize(body))
try:
    need(r.returncode == 0,
         f'the bump step exited {r.returncode} on the empty changed set, expected 0 — the nothing-to-bump branch must exit clean ({(r.stderr.strip() or r.stdout.strip())[-160:]!r})')
    need('nothing to bump' in r.stdout,
         f'the run did not take the nothing-to-bump branch — stdout tail {(r.stdout.strip()[-160:] or "-")!r} (harness fault: the walk minted work over an empty set)')
    written = os.path.exists(out) and any(l.startswith('sha=') for l in open(out).read().splitlines())
    need(written,
         'the output file carries no sha= line — the nothing-to-bump branch exits 0 WITHOUT the explicit empty write (the 1ada03a50 no-write lineage); C05 F1: act leaves a never-written step output unresolved — the literal the main-sync chain then explodes on (DIAGNOSE-MERGE P2)')
finally:
    shutil.rmtree(sb, ignore_errors=True)
PY
then
  fail "t46: see the t46 detail above"
fi
ok "t46: the bump step executed over the stub shims with an empty CHARTS_JSON — the nothing-to-bump branch exits 0 and writes the explicit empty sha= (C05 F1: the missing-key-vs-empty distinction is load-bearing — act leaves a never-written key unresolved, the literal the main-sync F3 belt guards); the success arm's sha=$(git rev-parse HEAD) emission stays pinned (t33)"

# --- t47: static needs-shape ruling pin — the KEPT skip chain (C05 AC3, D9) ---
# The F2 always-run re-aim is REJECTED (D9): a red-smoke fire would let the
# version walk land before the blocked publish. The no-op fan's needs-skip is
# the designed path the F3 belt protects — pin the three needs lists exactly;
# a re-aim to the F2 shape (bump [changes]; release + forgejo-publish [bump,
# test-build, changes]) without a fresh ruling reddens.
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t47: {msg}', file=sys.stderr)
        sys.exit(1)


for jn in ('bump', 'release', 'forgejo-publish', 'publish-tag'):
    need(jn in jobs, f'no {jn} job in the workflow (harness fault — t1 owns that red)')

need(list(jobs['bump'].get('needs') or []) == ['test-build', 'changes'],
     f"bump.needs is {jobs['bump'].get('needs')!r}, expected exactly [test-build, changes] — the KEPT skip chain (D9: keep skip + F3 belt only; on a no-op fan the bump job stays needs-skipped, the D47.1 self-heal skipped with it — the accepted consequence)")
need(list(jobs['release'].get('needs') or []) == ['bump', 'changes'],
     f"release.needs is {jobs['release'].get('needs')!r}, expected exactly [bump, changes] — the publish rides the skip chain (a re-aim to the F2 always-run shape [bump, test-build, changes] without a fresh ruling reddens)")
need(list(jobs['forgejo-publish'].get('needs') or []) == ['bump', 'changes'],
     f"forgejo-publish.needs is {jobs['forgejo-publish'].get('needs')!r}, expected exactly [bump, changes] — the publish rides the skip chain (a re-aim to the F2 always-run shape [bump, test-build, changes] without a fresh ruling reddens)")
# C25-D4: the tag mint needs the full upstream fan — listed sorted here (the
# YAML order is dev's); exact-membership, an extra or a missing need both
# redden (t9 owns the same list, this leg owns the exact-list law).
need(sorted(jobs['publish-tag'].get('needs') or []) == ['bump', 'changes', 'forgejo-publish', 'release'],
     f"publish-tag.needs is {jobs['publish-tag'].get('needs')!r}, expected exactly changes+bump+release+forgejo-publish (C25-D4: needs[changes] alone would mint on a red publisher — the half-credited fan; dropping any publisher is the same class)")
PY
then
  fail "t47: see the t47 detail above"
fi
ok "t47: the needs-shape ruling pin — bump [test-build, changes], release + forgejo-publish [bump, changes], publish-tag [changes, bump, release, forgejo-publish] (C25-D4): the KEPT skip chain (D9: the F2 always-run re-aim is rejected — a red-smoke fire would let the version walk land before the blocked publish; the no-op fan's needs-skip is the designed path the F3 belt protects)"

# --- t48: the select static contract (C07 Task 3 + C25-D5 dispatch arm) ----------
# inputs.select lives under BOTH trigger arms now: workflow_call keeps the
# byte-stable flow-styled declaration (the :96 cite family), and C25-D5
# lands the workflow_dispatch arm carrying the build-containers select
# input shape with the charts-domain sentence (D66 ruling 6 — the manual
# escape hatch). The detect site reads it with the dual-read +
# leaked-literal guard, the all-arm announces base=all-input, and NOTHING
# of the select wiring touches the marker region (D28: detection bypass,
# not safety bypass — the resolver stays byte-shape, write-free). t34's
# outputs declaration survives the sibling insertion too.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw)
trig = doc.get(True) or doc.get('on')
jobs = (doc or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t48: {msg}', file=sys.stderr)
        sys.exit(1)


wc = trig.get('workflow_call')
need(isinstance(wc, dict), 'workflow_call is not a mapping')
sel = (wc.get('inputs') or {}).get('select')
need(isinstance(sel, dict) and sel.get('type') == 'string' and sel.get('default') == '',
     f'workflow_call.inputs.select is {sel!r}, expected the string/empty-default family shape (D21; D27: default-empty means every fan fire is today)')
desc = str((sel or {}).get('description') or '').lower()
need('chart' in desc and 'all' in desc and 'comma' in desc,
     f'select description {desc!r} must name the charts domain + the blank/all/comma grammar (D21/D29f: the domain supplies the meaning)')
wd = trig.get('workflow_dispatch')
need(isinstance(wd, dict),
     f'workflow_dispatch is {wd!r} — C25-D5 (D66 ruling 6) grants build-charts the dispatch arm: the manual re-build escape hatch, closing the blind spot where a manual run could not move the ledger; the no-standalone-bump law lives in the ROLE guard + the skip chain now, not in a missing arm')
dsel = ((wd or {}).get('inputs') or {}).get('select')
need(isinstance(dsel, dict) and dsel.get('type') == 'string' and dsel.get('default') == '',
     f'workflow_dispatch.inputs.select is {dsel!r}, expected the family shape (string, empty default) — the exact block build-containers carries, C25-D5/D21: one name, one grammar across the family')
ddesc = str((dsel or {}).get('description') or '').lower()
need('chart' in ddesc and 'all' in ddesc and 'comma' in ddesc,
     f'dispatch select description {ddesc!r} must name the charts domain + the blank/all/comma grammar (the family sentence, per-domain like the call arm)')
need(set(trig) == {'workflow_call', 'workflow_dispatch'},
     f'on: keys are {sorted(map(str, trig))} — exactly the call+dispatch pair (C25/D66-6); a push arm or a pull_request arm re-opens the D56 law')
changes = jobs.get('changes') or {}
steps = changes.get('steps') or []
det = next((s for s in steps if isinstance(s, dict) and (s.get('id') == 'detect' or 'changed charts' in str(s.get('name', '')).lower())), None)
need(isinstance(det, dict), 'no detect step (id: detect / "Detect changed charts") to re-walk (harness fault — t1 owns the job set)')
blob = '\n'.join([str(v) for v in (det.get('env') or {}).values()] + [str(det.get('run', ''))])
need('inputs.select' in blob, 'the detect site never reads inputs.select (the called-workflow form — half of the dual read)')
need('forgejo.event.inputs.select' in blob, 'the detect site never reads forgejo.event.inputs.select (the dispatch accessor half; D4)')
need("'{{'" in blob,
     "no '{{' leaked-literal guard at the detect site — unresolved input expressions reach bash as literal text (the C05 F3 class generalized to inputs, D22); a quirk must degrade to today, never to a wrong set")
need(re.search(r'(?i)echo.*(unresolved|literal|leak|guard)', blob), 'the leaked-literal resolution is silent — D22: the leak is announced')
need('base=all-input' in blob, 'the all-arm carries no base=all-input announce (D21: the winning arm names itself)')
need(re.search(r'\ball\b', blob), 'the detect arm never compares against the all token (D21 grammar case-strict)')
need('SELECT' in blob, 'SELECT never appears at the detect site (env value or body variable)')
# D28: the marker region is select-irrelevant — resolver byte-shape + zero writes.
res = next((s for s in steps if isinstance(s, dict) and s.get('id') == 'marker'), None)
need(isinstance(res, dict), 'the resolve-last-built-marker step vanished (the C07 edits are confined to the changes-job SELECT arm; t30 owns the resolver battery)')
rbody = str(res.get('run', ''))
need('workflow_call' in rbody and 'ci/last-built' in rbody and 'sha=' in rbody,
     'the resolver step body changed shape — the marker ref is still RESOLVED but unused by the all-arm (D21/D28: the pinned marker steps stay byte-untouched)')
need('git push' not in blob, "the changes-job select arm pushes — the marker WRITE law is advance-marker's alone (D54 single writer; D28 confirms zero changes to any marker write)")
PY
then
  fail "t48: see the t48 detail above"
fi
ok "t48: inputs.select declared under workflow_call AND the C25-D5 workflow_dispatch arm (both carry the charts-domain grammar), the detect site carries the dual read + the leaked-literal guard with its announce + base=all-input + the SELECT contract, the marker resolver stays byte-untouched and write-free (C07 Task 3; D21/D27/D28; D66 ruling 6)"

# --- t49: the select grammar executed on the detect block (C07 AC5, C25 re-key) --
# The changes-job detect body staged with the C05 t19-class block-extraction
# harness: select interpolations become @SEL@ (sed-filled per scenario), all
# other expressions empty. C25 re-keys the BLANK scenarios to the per-object
# ledger: the fixture seeds the C24-suite shape — helper in scripts/, tags
# charts/a/2026.1.1 + charts/b/2026.1.1 at the first commit, b touched in
# the second — so the blank arm answers exactly ["b"] from the LEDGER (the
# byte-for-behavior anchor moves from the marker chain to the ledger, same
# answer on this fixture), an empty marker changes the SHADOW line only, and
# an untagged chart added by the a8 scenario enters announced (first-fire).
# The value arms (all/list/ALL) are range-independent and stay as folded.
leg_t49() {
  local sdir
  sdir=$(mktemp -d /tmp/opencode/forgejo-build-charts-t49.XXXXXX) \
    || { printf 'FAIL: t49: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/repo/charts/a" "$sdir/repo/charts/b" "$sdir/repo/charts/nomain" "$sdir/repo/scripts"
  cp scripts/forgejo-tag-state.sh "$sdir/repo/scripts/" \
    || { printf 'FAIL: t49: harness could not stage the tag-state helper\n' >&2; return 1; }
  (
    cd "$sdir/repo" && git init -q . && git config user.email test@example.invalid && git config user.name test
    git add -A && git commit -qm zero-helper
    printf 'apiVersion: v2\nname: a\nversion: 0.1.0\n' > charts/a/Chart.yaml
    printf 'apiVersion: v2\nname: b\nversion: 0.1.0\n' > charts/b/Chart.yaml
    echo readme > charts/nomain/README.md
    git add -A && git commit -qm one
    git tag charts/a/2026.1.1 HEAD && git tag charts/b/2026.1.1 HEAD
    printf 'apiVersion: v2\nname: b\nversion: 0.2.0\n' > charts/b/Chart.yaml
    git add -A && git commit -qm two
  ) >"$sdir/git.log" 2>&1 || { printf 'FAIL: t49: harness could not build the charts fixture (see %s)\n' "$sdir/git.log" >&2; return 1; }
  local C1 C2
  C1=$(git -C "$sdir/repo" rev-parse HEAD^) || return 1
  C2=$(git -C "$sdir/repo" rev-parse HEAD) || return 1
  if ! python3 - "$WF" "$sdir/detect.sh" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('changes') or {}).get('steps') or []
det = next((str(s.get('run', '')) for s in steps
            if isinstance(s, dict) and (s.get('id') == 'detect' or 'CHARTS=' in str(s.get('run', '')))), '')
if not det:
    print('FAIL: t49: no detect body to stage (harness fault)', file=sys.stderr)
    sys.exit(1)
body = re.sub(r'\$\{\{[^}]*inputs\.select[^}]*\}\}', '@SEL@', det)
body = re.sub(r'\$\{\{[^}]*\}\}', '', body)
if '${{' in body:
    print('FAIL: t49: staging left an unresolved interpolation', file=sys.stderr)
    sys.exit(1)
open(sys.argv[2], 'w').write('SELECT="@SEL@"\n' + body)
PY
  then
    return 1
  fi
  run_t49() { # run_t49 <label> <SELVAL> <VAR=val>...
    local label="$1" sel="$2"; shift 2
    sed "s|@SEL@|$sel|g" "$sdir/detect.sh" > "$sdir/$label.sh"
    local rc=0
    ( cd "$sdir/repo" && env GITHUB_OUTPUT="$sdir/$label.out" "$@" bash "$sdir/$label.sh" ) \
      >"$sdir/$label.log" 2>&1 || rc=$?
    printf '%s' "$rc" > "$sdir/$label.rc"
  }
  charts_of() { grep '^CHARTS=' "$1" | head -1 | cut -d= -f2- | tr -d ' \n'; }

  # a1 blank == the ledger answer: charts/b moved past its tag, charts/a did
  # not — the per-object chain answers ["b"] (C25 moved the anchor from the
  # marker range to the ledger; same observed answer on this fixture).
  run_t49 a1 '' EVENT_NAME=workflow_call "EVENT_MARKER=$C1" "EVENT_SHA=$C2"
  [ "$(cat "$sdir/a1.rc")" = 0 ] || { printf 'FAIL: t49: the blank ledger run exited %s — see %s\n' "$(cat "$sdir/a1.rc")" "$sdir/a1.log" >&2; return 1; }
  [ "$(charts_of "$sdir/a1.out")" = '["b"]' ] \
    || { printf 'FAIL: t49: blank answered %s, expected ["b"] from the per-object ledger — b moved past charts/b/2026.1.1, a did not (C25/D66-3; C07 AC5 anchor re-keyed)\n' "$(charts_of "$sdir/a1.out")" >&2; return 1; }

  # a2 an empty marker moves ONLY the shadow line: the ledger still answers
  # ["b"], the shadow says marker=[] diverges and warns (C25-D1 — the
  # retired chain is observation, never the answer).
  run_t49 a2 '' EVENT_NAME=workflow_call EVENT_MARKER= "EVENT_SHA=$C2"
  [ "$(cat "$sdir/a2.rc")" = 0 ] || { printf 'FAIL: t49: the blank no-marker run exited %s — see %s\n' "$(cat "$sdir/a2.rc")" "$sdir/a2.log" >&2; return 1; }
  [ "$(charts_of "$sdir/a2.out")" = '["b"]' ] \
    || { printf 'FAIL: t49: the no-marker call answered %s — the ledger does not read the marker; only the shadow line may change (C25-D1)\n' "$(charts_of "$sdir/a2.out")" >&2; return 1; }
  grep -q 'shadow: marker=\[\]' "$sdir/a2.log" \
    || { printf 'FAIL: t49: the no-marker run lost the shadow-compare emit (or emitted a non-empty marker set) — C25-D1 speaks on every call-side fire\n' >&2; return 1; }
  grep -q '::warning::shadow divergence' "$sdir/a2.log" \
    || { printf 'FAIL: t49: marker=[] vs tags=["b"] did not announce the divergence — the C28 retirement decision reads exactly this line\n' >&2; return 1; }

  # a3 all with marker: the DIFF is bypassed, no warning, base names itself.
  run_t49 a3 'all' EVENT_NAME=workflow_call EVENT_BEFORE= "EVENT_MARKER=$C1" "EVENT_SHA=$C2"
  [ "$(cat "$sdir/a3.rc")" = 0 ] || { printf 'FAIL: t49: SELECT=all exited %s — see %s\n' "$(cat "$sdir/a3.rc")" "$sdir/a3.log" >&2; return 1; }
  [ "$(charts_of "$sdir/a3.out")" = '["a","b"]' ] \
    || { printf 'FAIL: t49: all answered %s, expected the full gated set with the marker DIFF bypassed (charts/nomain stays gated out — no Chart.yaml)\n' "$(charts_of "$sdir/a3.out")" >&2; return 1; }
  grep -qF 'base=all-input' "$sdir/a3.log" \
    || { printf 'FAIL: t49: the all arm never announces base=all-input (D21)\n' >&2; return 1; }
  if grep -q '::warning::' "$sdir/a3.log"; then
    printf 'FAIL: t49: the all arm kept a bootstrap warning — a deliberate full set is not a silent-narrowing fallback (D21: the full-set mechanics minus the warning)\n' >&2; return 1
  fi

  # a4 trimmed list: exactly the named, existence-gated charts.
  run_t49 a4 ' a ,b ' EVENT_NAME=workflow_call EVENT_BEFORE= "EVENT_MARKER=$C1" "EVENT_SHA=$C2"
  [ "$(charts_of "$sdir/a4.out")" = '["a","b"]' ] \
    || { printf 'FAIL: t49: the padded list answered %s, expected ["a","b"] — per-item trim, and the list is range-independent (a is NOT in marker..sha; it is selected)\n' "$(charts_of "$sdir/a4.out")" >&2; return 1; }

  # a5 unknown + gate failures drop WITH the announce.
  run_t49 a5 'a,ghost' EVENT_NAME=workflow_call EVENT_BEFORE= "EVENT_MARKER=$C1" "EVENT_SHA=$C2"
  [ "$(charts_of "$sdir/a5.out")" = '["a"]' ] \
    || { printf 'FAIL: t49: a5 answered %s, expected ["a"]\n' "$(charts_of "$sdir/a5.out")" >&2; return 1; }
  grep -q 'ghost' "$sdir/a5.log" \
    || { printf 'FAIL: t49: ghost dropped silently (D21: the arm-wins announce doctrine)\n' >&2; return 1; }
  run_t49 a6 'a, nomain' EVENT_NAME=workflow_call EVENT_BEFORE= "EVENT_MARKER=$C1" "EVENT_SHA=$C2"
  [ "$(charts_of "$sdir/a6.out")" = '["a"]' ] \
    || { printf 'FAIL: t49: the no-Chart.yaml item answered %s — the Chart.yaml gate applies to selected items too\n' "$(charts_of "$sdir/a6.out")" >&2; return 1; }
  grep -q 'nomain' "$sdir/a6.log" \
    || { printf 'FAIL: t49: the gated-out item was dropped silently\n' >&2; return 1; }

  # a7 case-strict all: ALL is an ITEM, not the token.
  run_t49 a7 'ALL' EVENT_NAME=workflow_call "EVENT_MARKER=$C1" "EVENT_SHA=$C2"
  [ "$(charts_of "$sdir/a7.out")" = '["none"]' ] \
    || { printf 'FAIL: t49: ALL answered %s, expected the C16 sentinel ["none"] + the invalid-item announce (D21 case-strict; C16 AC5: the all-dropped detect answer is a real matrix cell, never bare [])\n' "$(charts_of "$sdir/a7.out")" >&2; return 1; }
  grep -q 'ALL' "$sdir/a7.log" \
    || { printf 'FAIL: t49: ALL dropped silently\n' >&2; return 1; }

  # a8 first-fire on the ledger: a chart introduced below the tagged
  # lineage enters the set ANNOUNCED next to the still-touched b (D66
  # ruling 1: no tag = never built = re-covered now).
  (
    cd "$sdir/repo" && mkdir charts/c && printf 'apiVersion: v2\nname: c\nversion: 0.1.0\n' > charts/c/Chart.yaml \
    && git add -A && git commit -qm three-chart-c
  ) >>"$sdir/git.log" 2>&1 || { printf 'FAIL: t49: harness could not add charts/c (see %s)\n' "$sdir/git.log" >&2; return 1; }
  local C3
  C3=$(git -C "$sdir/repo" rev-parse HEAD) || return 1
  run_t49 a8 '' EVENT_NAME=workflow_call "EVENT_MARKER=$C1" "EVENT_SHA=$C3"
  [ "$(cat "$sdir/a8.rc")" = 0 ] || { printf 'FAIL: t49: the first-fire scenario exited %s — see %s\n' "$(cat "$sdir/a8.rc")" "$sdir/a8.log" >&2; return 1; }
  [ "$(charts_of "$sdir/a8.out")" = '["b","c"]' ] \
    || { printf 'FAIL: t49: first-fire answered %s, expected ["b","c"] — the untagged chart enters, the touched chart stays (C25/D66-3)\n' "$(charts_of "$sdir/a8.out")" >&2; return 1; }
  grep -q 'first-fire' "$sdir/a8.log" \
    || { printf 'FAIL: t49: the untagged chart entered silently — the helper announces first-fire, the detect step passes stderr through (C25-D1/D66)\n' >&2; return 1; }
  rm -rf "$sdir"
  ok "t49: executed select grammar on the staged changes-job block — blank==per-object-ledger answer on the tagged fixture AND the no-marker fire whose ledger answer STANDS while only the shadow line diverges (C25-D1), all==full gated set with the DIFF bypassed + base=all-input + no warning, trimmed list selects exactly (range-independent), unknown/gated-out/ALL all drop announced, the untagged chart enters first-fire announced (C07 AC5; C25 re-key)"
}
leg_t49 || fail "t49: see the t49 detail above"

# --- t50: the bump belt EXECUTED — failing/success helm stubs (C14b AC4) ----------
# House method (the mirror suites' PATH-shim family): slice the non-DEBUG
# arm out of the bump step, run it in a fake chart tree with a PATH stub for
# helm. FAILING stub (25 junk lines, exit 1): the belt must die LOUD —
# rc 1, the chart-named FAILED line on stderr, the tail bounded to 20 junk
# lines — exactly what run #427 did NOT print. SUCCESS stub: the calm
# n_heal echo, rc 0, stderr silent. Red-first: the pre-belt arm dies mid-
# loop printing nothing (rc 1 but no FAILED/tail evidence) — the assertions
# on the FAILURE case are the designed-red half.
leg_t50() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/bc-t50.XXXXXX) \
    || { printf 'FAIL: t50: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/repo/charts/alpha" "$sdir/repo/charts/beta" "$sdir/bin"
  printf 'a\n' > "$sdir/repo/charts/alpha/Chart.lock"
  printf 'b\n' > "$sdir/repo/charts/beta/Chart.lock"
  if ! python3 - "$WF" "$sdir/arm.sh" <<'PY'
import re, sys, textwrap, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('bump') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'self-heal.log' in b), None)
if body is None:
    print('FAIL: t50: no bump run block mentions self-heal.log — nothing to execute', file=sys.stderr)
    sys.exit(1)
lines_ = body.split('\n')
try:
    i0 = next(i for i, l in enumerate(lines_) if re.match(r'^\s*if \[ "\$\{\{ ?vars\.DEBUG ?\}\}" = "true" \]; then\s*$', l))
except StopIteration:
    print('FAIL: t50: the DEBUG guard line moved out of the pinned shape — cannot slice the arm', file=sys.stderr)
    sys.exit(1)
depth, else_i, end_i = 0, None, None
for i in range(i0, len(lines_)):
    s = lines_[i].strip()
    if re.match(r'^if\b.*\bthen$', s):
        depth += 1
    elif s == 'else' and depth == 1:
        else_i = i
    elif s == 'fi':
        depth -= 1
        if depth == 0:
            end_i = i
            break
if else_i is None or end_i is None:
    print('FAIL: t50: no parseable else arm under the DEBUG guard', file=sys.stderr)
    sys.exit(1)
arm = textwrap.dedent('\n'.join(lines_[else_i + 1:end_i]))
open(sys.argv[2], 'w').write('set -euo pipefail\n' + arm + '\n')
PY
  then
    rm -rf "$sdir"; return 1
  fi
  run_arm() { # run_arm <label> <stub-mode: fail|ok>
    local label="$1" mode="$2"
    {
      printf '#!/usr/bin/env bash\n'
      if [ "$mode" = fail ]; then
        printf 'for i in $(seq 1 25); do printf "stub-helm junk line %%s\\n" "$i"; done >&2\nprintf "stub-helm: cannot fetch dependency\\n" >&2\nexit 1\n'
      else
        printf 'exit 0\n'
      fi
    } > "$sdir/bin/helm"
    chmod +x "$sdir/bin/helm"
    local rc=0
    ( cd "$sdir/repo" && env PATH="$sdir/bin:$PATH" bash "$sdir/arm.sh" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
    printf '%s' "$rc" > "$sdir/$label.rc"
  }
  # FAILURE case: the belt must speak.
  run_arm fail fail
  [ "$(cat "$sdir/fail.rc")" = 1 ] \
    || { printf 'FAIL: t50: the failing-heal arm exited %s, expected 1 (same-red posture, D47.1)\n' "$(cat "$sdir/fail.rc")" >&2; return 1; }
  grep -q 'FAILED for charts/alpha' "$sdir/fail.err" \
    || { printf 'FAIL: t50: the failing path printed no chart-named FAILED line on stderr — FINDING-2 exactly: #427 died here silently\n' >&2; sed -n '1,5p' "$sdir/fail.err" >&2; return 1; }
  local junkroot; junkroot=$(grep -cE 'stub-helm junk line|cannot fetch dependency' "$sdir/fail.err" || true)
  [ "$junkroot" = 20 ] \
    || { printf 'FAIL: t50: the stderr tail carried %s log lines, expected exactly 20 (the bounded tail -n 20 is the D46(7) echo law)\n' "$junkroot" >&2; return 1; }
  grep -q 'cannot fetch dependency' "$sdir/fail.err" \
    || { printf 'FAIL: t50: the stub root-cause line (last in the log) is missing from the tail — a truncated HEAD would hide it\n' >&2; return 1; }
  if grep -q 'stub-helm junk line 1$' "$sdir/fail.err"; then
    printf 'FAIL: t50: the tail shows the FIRST log line — unbounded spill, the belt must cap at 20 (D46(7))\n' >&2; return 1
  fi
  [ ! -s "$sdir/fail.out" ] \
    || { printf 'FAIL: t50: the failing path echoed to STDOUT (%s) — failure output belongs on stderr\n' "$(head -c 80 "$sdir/fail.out")" >&2; return 1; }
  # SUCCESS case: the calm path is untouched.
  run_arm ok ok
  [ "$(cat "$sdir/ok.rc")" = 0 ] \
    || { printf 'FAIL: t50: the success arm exited %s — see %s\n' "$(cat "$sdir/ok.rc")" "$sdir/ok.err" >&2; return 1; }
  grep -q 'self-heal: 2 lock(s) updated' "$sdir/ok.out" \
    || { printf 'FAIL: t50: the calm n_heal echo is gone from the success path (belt must not change success behavior) — see %s\n' "$sdir/ok.out" >&2; return 1; }
  [ ! -s "$sdir/ok.err" ] \
    || { printf 'FAIL: t50: the success path printed to stderr — see %s\n' "$(head -c 120 "$sdir/ok.err")" >&2; return 1; }
  # Truncation proof: the fail run left self-heal.log — a SECOND failing
  # fire must not accumulate the first run'"'"'s junk.
  run_arm fail2 fail
  local j2; j2=$(grep -cE 'stub-helm junk line|cannot fetch dependency' "$sdir/fail2.err" || true)
  [ "$j2" = 20 ] \
    || { printf 'FAIL: t50: the second failing fire tail-ed %s lines — without the per-arm truncation the two attempts mix and the tail counts/dates belong to the wrong fire (D46(7))\n' "$j2" >&2; return 1; }
  rm -rf "$sdir"
}
leg_t50 || fail "t50: see the t50 detail above"
ok "t50: the bump belt executed with PATH-stubbed helm — failing run: rc 1, the chart-named FAILED line on stderr, the tail BOUNDED to exactly 20 junk lines with the root-cause line present, nothing on stdout, a second fire keeping a clean tail (truncation works); success run: the calm n_heal echo, rc 0, stderr silent (C14b AC4, FINDING-2 — the silent death of run #427 is the regression this leg would have caught)"

# --- t51: the lane-complete terminal, shape-pinned (C15/D49) --------------------
# The charts lane joins the close set BEYOND the first live-fire draft
# (D49: test-build is a fromJSON matrix whose zero-cell behaviour is
# UNPROVEN; after the owner's marker push an idle-charts fan is GUARANTEED
# — the same unproven shape must not bite the belt twice). Same battery as
# the containers/coder legs; the charts root is `changes` (itself
# role-guarded — lane-complete is the job that must carry NO if:) and the
# step must capture BOTH outputs (charts + has_changes) quoted and echo
# them. Tense law (C16 re-aim): past-tense close claims are legal ONLY inside
# #433/#434 evidence clauses; forward close claims stay future-framed; the
# stale first-live-fan close-HYPOTHESIS phrasing is dead vocabulary — #433/
# #434 answered it (D52, re-aimed MAJOR-1).
if ! python3 - "$WF" <<'PYEOF'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
ROOT = 'changes'


def need(cond, msg):
    if not cond:
        print(f'FAIL: t51: {msg}', file=sys.stderr)
        sys.exit(1)


need('lane-complete' in jobs, 'no lane-complete job — D49: the idle-charts fan would leave the wrapper unclosable, exactly the #430 class (the charts lane is included beyond the two-lane draft because its matrix zero-cell behaviour is UNPROVEN)')
order = list(jobs)
need(order[-1] == 'lane-complete', f'lane-complete is declared at position {order.index("lane-complete") + 1} of {len(order)} — LAST-declared is the shape law')
# C25-D4: publish-tag is the LAST work job, declared immediately before the
# terminal — the declaration order mirrors the fan's terminal sequence and
# keeps the D49 close law visible in the file shape.
need(len(order) >= 2 and order[-2] == 'publish-tag',
     f'publish-tag is declared at position {order.index("publish-tag") + 1} of {len(order)}, expected SECOND-LAST (C25-D4: the tag job lands LAST among the work jobs, immediately before the always-runs terminal — lane-complete stays the final job, needs changes-only)')
job = jobs['lane-complete'] or {}
need('if' not in job, f'lane-complete carries if: {job.get("if")!r} — a guarded terminal is the unmaterialized-child bug; note the ROOT (changes) IS role-guarded — the guard belongs to the root, never to the close')
needs = job.get('needs')
needs_l = [needs] if isinstance(needs, str) else (needs or [])
need(needs_l == [ROOT], f'lane-complete.needs is {needs!r}, expected exactly the always-runs root {ROOT!r} (a work-leg need re-opens the freeze; noneed would close over red — worst-of law)')
need(job.get('runs-on') == 'ubuntu-24.04', f'lane-complete.runs-on is {job.get("runs-on")!r}, expected ubuntu-24.04')
steps = job.get('steps') or []
# The terminal is the one-step verdict echo; the body pinned below is
# byte-frozen.
need(len(steps) == 1 and isinstance(steps[0], dict) and 'run' in steps[0],
     f'lane-complete steps are {len(steps)} ({[s.get("name") for s in steps]}), expected the single verdict echo (C18 restores the preimage one-step terminal; the verdict body is the byte-frozen terminal step)')
body = str(steps[0]['run']) if steps else ''
need(body.lstrip().splitlines() and body.lstrip().splitlines()[0] == 'set -euo pipefail', 'the step is not headed set -euo pipefail (the house run-head; the t45 block count rides it)')
caps = re.findall(r"([A-Za-z_][A-Za-z0-9_]*)='\$\{\{\s*needs\." + ROOT + r"\.outputs\.(charts|has_changes)\s*\}\}'", body)
named = {g[1] for g in caps}
need(named == {'charts', 'has_changes'}, f'quoted captures cover {sorted(named)} — BOTH outputs must arrive via the quoted-assignment idiom (charts lists the set, has_changes is the lane verdict; D49: report success on nothing to build, with the verdict visible)')
for var, _o in caps:
    need(re.search(r'echo[^\n]*\$\{?' + var, body), f'no echo references the captured {var}')
need('exit 1' not in body, 'the terminal carries exit 1 — implicit exit 0 IS the close')
need(not re.search(r'if\s+\[|\[\s+-n\s+["\']?\$', body), 'the terminal gates on a captured value — any conditional materialization re-opens the bug class')
lines = raw.split('\n')
i0 = next((i for i, l in enumerate(lines) if re.match(r'^  lane-complete:\s*$', l)), None)
need(i0 is not None, 'no raw two-space lane-complete: key line — comment scan needs the pinned shape')
comments = []
for l in lines[i0 + 1:i0 + 14]:
    if l.strip().startswith('#'):
        comments.append(l)
    else:
        break
region = '\n'.join(comments)
need('D49' in region and '#430' in region, 'the WHY comment omits D49 or the #430 live-fire evidence')
need('D52' in region and '#433' in region, 'the WHY comment omits D52 or the #433 live-fire evidence — C16 Task 5 re-truths this terminal to the materialization law: the charts wrapper CLOSED on #434 precisely because every declared child materialized (needs-skips count), while the containers/coder wrappers stayed blocked behind their if:-skipped legs')
need(re.search(r'(?i)nothing to build IS a success', region), 'the comment omits the owner law verbatim')
need(not re.search(r'(?i)first (live )?fan', region), 'the stale first-live-fan close-HYPOTHESIS phrasing survives — #433/#434 answered it (D52): the comment narrates the OBSERVED materialization law (C16 Task 5 dead vocabulary)')
for sent in re.split(r'(?<=[.!?])\s+', region):
    need(not (re.search(r'(?i)(verified|observed|confirmed)[^.\n]{0,120}clos|clos[^.\n]{0,120}(verified|observed|confirmed)', sent)
              and '#433' not in sent and '#434' not in sent),
         f'past-tense close claim without a #433/#434 citation: {sent!r} — past tense is reserved for the observed evidence; forward claims stay future-framed (re-aimed MAJOR-1 tense law)')
PYEOF
then
  fail "t51: see the t51 detail above"
fi
ok "t51: lane-complete LAST-declared with publish-tag immediately before it (C25-D4), if-free (while its root changes IS role-guarded — the asymmetry IS the rule), needs changes only, ubuntu-24.04, and exactly ONE set -euo pipefail block with BOTH charts+has_changes quoted captures echoed, implicit exit 0; comment names D49/#430/D52/#433/owner-law, no first-live-fan hypothesis phrasing, close claims future-framed unless citing #433/#434 (the charts lane's inclusion rationale recorded under the D52 re-truth; C18: the C17 leading toggle is gone, the verdict body is steps[0] again)"

# --- t52: test-build materializes (C16 AC4: leg guard + 4 step-level has_changes guards) --
# The charts half of the containers t5b battery: the test-build job keeps its
# role-only guard (t3 pins it) and its EMPTY-set decision lives at STEP level
# — the unconditional `leg guard` step (steps[0], the job's opener) capturing
# charts + has_changes, and every working step
# carrying the shipped has_changes byte (the #433-proven engine-evaluated
# precedent). The literal's file-wide count moves 3→7 (t36 re-aimed); here it
# is pinned per-job.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
STEP_IF = "needs.changes.outputs.has_changes == 'true'"


def need(cond, msg):
    if not cond:
        print(f'FAIL: t52: {msg}', file=sys.stderr)
        sys.exit(1)


tb = jobs.get('test-build') or {}
steps = tb.get('steps') or []
need(steps, 'no test-build steps — harness fault')
# The leg guard is the job's FIRST step: unconditional, and the first
# DECISION-reporting step in the job (C16 AC4).
guard = steps[0]
need((guard.get('name') or '').strip().lower() == 'leg guard',
     f'test-build: first step is {guard.get("name")!r}, expected the leg guard — the unconditional opener is what makes the leg REPORT on an empty-set fire (C16 AC4; a job-level skip is the #433 class)')
need('if' not in guard, f'test-build: the leg guard carries if: {guard.get("if")!r} — it must run unconditionally')
body = str(guard.get('run') or '')
need('set -euo pipefail' in body, 'test-build: the leg guard lost its set -euo pipefail shell line')
for out in ('charts', 'has_changes'):
    need(re.search(r"[A-Za-z_][A-Za-z0-9_]*='\$\{\{\s*needs\.changes\.outputs\." + out + r'\s*\}\}', body),
         f'test-build: the leg guard must capture needs.changes.outputs.{out} into a quoted variable (the RAW= idiom: an unquoted empty interpolation dies under set -u)')
need('test-build leg' in body and 'nothing to build IS a success' in body and 'D52' in body,
     'test-build: the leg guard echo must name the leg, cite D52 and carry the owner law (the leg reports on every fire, D49/D52)')
working = steps[1:]
gated = [s for s in working if s.get('if') == STEP_IF]
need(len(gated) == 4,
     f'test-build: {len(gated)} working steps carry the step-level guard, expected 4 — each must carry exactly {STEP_IF!r} (byte-equal to the three shipped publish gates, proven engine-evaluated on #434)')
ungated = [s.get('name') or s.get('id') or '?' for s in working if s.get('if') != STEP_IF]
need(not ungated, f'test-build: working steps WITHOUT the has_changes guard: {ungated} — an ungated smoke step would run (and can fail the lane) on an empty changed set')
# The step-level if: context whitelist (C16-3) fleet-wide in this file.
offs = []
for jid, jd in sorted(jobs.items()):
    for s in (jd or {}).get('steps') or []:
        expr = str(s.get('if') or '')
        if expr and ('steps.' in expr or 'matrix.' in expr):
            offs.append(f"{jid}.{s.get('id') or s.get('name')}")
need(not offs, f'step-level if: expressions reference per-vertex contexts {offs} — allowed contexts are forgejo.event_name / vars.ROLE / needs.<job>.outputs (C16-3)')
PY
then
  fail "t52: see the t52 detail above"
fi
ok "t52: test-build opens with an unconditional leg guard (steps[0]: quoted charts + has_changes captures, D52 echo) and its 4 working steps carry the has_changes byte at step level; no step-level if: touches steps./matrix. contexts [C16 AC3/AC4; C18 preimage re-aim]"

# --- t53: executed bump sentinel arm (C16 AC5/AC6: the leg runs, reports, writes sha=) --
# The bump job's sentinel arm is INLINE (C16-5: one run step, so exit 0 ends
# the job; the F1 empty-sha contract rides the same write). Executed over the
# t46 stub shims with CHARTS_JSON='["none"]': rc 0, the nothing-to-bump echo
# carries the leg-runs-and-reports clause, sha= is written, and NOTHING from
# the version walk (git fetch/reset, python) is reached — the arm exits
# before the walk, which is what keeps a sentinel fire seconds long (#434
# closure class).
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t53: {msg}', file=sys.stderr)
        sys.exit(1)


body = None
for s in (jobs.get('bump') or {}).get('steps', []):
    if isinstance(s, dict) and 'nothing to bump' in str(s.get('run', '')):
        body = str(s.get('run', ''))
        break
need(body is not None, 'no bump step body to execute (harness fault)')
b = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', body)
left = [l for l in b.splitlines() if '${{' in l]
need(not left, 'the staged step still carries an unnormalized interpolation: '
     + (left[0].strip()[:90] if left else ''))

sb = tempfile.mkdtemp(prefix='forgejo-t53-')
shim = os.path.join(sb, 'shim')
os.makedirs(shim)
# The shims TATTLE: git/curl/helm/cr write a marker file when called. On the
# sentinel path none of them may be touched — the inline arm exits before the
# walk, and a walk that runs over the sentinel is the python-sees-"none"
# shape C16 Task 4 explicitly rules out.
for name in ('git', 'curl', 'helm', 'cr'):
    with open(os.path.join(shim, name), 'w') as f:
        f.write('#!/bin/sh\necho CALLED >> "$TATTLE"\nexit 0\n')
    os.chmod(os.path.join(shim, name), 0o755)
tattle = os.path.join(sb, 'tattle')
open(tattle, 'w').close()
out = os.path.join(sb, 'out.txt')
e = os.environ.copy()
e['PATH'] = shim + os.pathsep + e['PATH']
e['CHARTS_JSON'] = '["none"]'
e['PUBLISHED_INDEX'] = 'https://example.invalid'
e['GITHUB_ACTOR'] = 'test'
e['GITHUB_OUTPUT'] = out
e['TATTLE'] = tattle
e['DEBUG'] = ''
r = subprocess.run(['bash', '-c', b], cwd=sb, capture_output=True, text=True, env=e, timeout=120)
try:
    need(r.returncode == 0,
         f'the bump step exited {r.returncode} on the sentinel cell, expected 0 — the inline arm must report the empty set as the success it is (D49/D52): {(r.stderr.strip() or r.stdout.strip())[-160:]!r}')
    need('nothing to bump' in r.stdout,
         f'the sentinel fire printed no nothing-to-bump verdict — stdout tail {(r.stdout.strip()[-160:] or "-")!r} (the leg must REPORT its decision, not fall silent)')
    need('D52' in r.stdout,
         'the sentinel verdict echo omits the D52 clause (the inline arm echoes "the leg runs and reports, D52" — that wording is what distinguishes the sentinel path from the range-covered nothing-to-bump branch)')
    written = os.path.exists(out) and any(l.startswith('sha=') for l in open(out).read().splitlines())
    need(written,
         'the output file carries no sha= line on the sentinel path — the inline arm must keep the C05 F1 explicit-empty write (main-sync\'s sanitizer consumes the empty bump_sha as the event-sha endpoint)')
    calls = [l for l in open(tattle).read().splitlines() if l.strip()]
    need(not calls,
         f'the version walk was reached on a sentinel fire ({len(calls)} shim calls) — the inline arm sits between set -euo pipefail and git config precisely so a sentinel bump costs zero git/python work; a walk over "none" would hunt a charts/none/Chart.yaml that cannot exist')
finally:
    shutil.rmtree(sb, ignore_errors=True)
PY
then
  fail "t53: see the t53 detail above"
fi
ok "t53: the bump sentinel arm executed — CHARTS_JSON='[\"none\"]' exits 0 with the D52 nothing-to-bump echo and the explicit empty sha= (F1), and the tattle shims prove the version walk was never reached (inline arm, C16-5: zero git/python work on a sentinel fire)"

# --- t54: the timeout grid on this lane (C17 A3, AC4) --------------------------------
# The file-local twin of forgejo-main-sync.sh's t25 cross-file sweep (it
# exists so a charts-only regression names this file, and so the
# BUILD_CHARTS_WF mutation override can bite): the
# {10,15,20,15,15,10,10} job map (C25 adds publish-tag 10), and the file's
# TWO step-level 3s — the test-build and publish-tag leg guards only — never
# on the three output writers (#1715 drops a killed step's GITHUB_OUTPUT
# writes; the publish-tag mint step writes NO outputs, so it may wear the
# bound like the test-build guard).
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
TIME = {'changes': 10, 'test-build': 15, 'bump': 20, 'release': 15,
        'forgejo-publish': 15, 'publish-tag': 10, 'lane-complete': 10}
OUT = {'resolve last-built marker', 'detect changed charts', 'bump changed charts and fast-forward main'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t54: {msg}', file=sys.stderr)
        sys.exit(1)


need(set(jobs) == set(TIME), f'jobs are {sorted(jobs)}, expected the timeout-grid set {sorted(TIME)}')
got3 = []
for jn, jd in sorted(jobs.items()):
    need(jd.get('timeout-minutes') == TIME[jn],
         f'{jn}: timeout-minutes is {jd.get("timeout-minutes")!r}, expected {TIME[jn]} (the C17 blast-radius table: changes 10, test-build 15, bump 20 — the 5x self-heal worst case — release/forgejo-publish 15, lane-complete floor 10)')
    steps = jd.get('steps') or []
    for s in steps:
        nm = (s.get('name') or '').strip().lower()
        if 'timeout-minutes' in s:
            need(s.get('timeout-minutes') == 3 and nm == 'leg guard' and jn in ('test-build', 'publish-tag'),
                 f'{jn}: step {s.get("name")!r} carries timeout-minutes {s.get("timeout-minutes")!r} — this file carries exactly TWO step timeouts: the test-build and the C25 publish-tag leg guards (3 minutes, output-free)')
            got3.append((jn, nm))
        need(nm not in OUT or 'timeout-minutes' not in s,
             f'{jn}: output-writing step {s.get("name")!r} wears a step timeout — the #1715 output-drop class re-opened')
need(got3 == [('publish-tag', 'leg guard'), ('test-build', 'leg guard')],
     f'step-level timeout map {got3}, expected exactly the test-build and publish-tag leg guards (the two 3-minute output-free openers; the publish-tag joiner is the C25-D4 leg-guard step)')
PY
then
  fail "t54: see the t54 detail above"
fi
ok "t54: the timeout grid on this lane — job timeouts exactly {changes 10, test-build 15, bump 20, release 15, forgejo-publish 15, publish-tag 10, lane-complete 10}, and the file's two step-level 3s land on the test-build and publish-tag leg guards only (zero on the three output writers and everywhere else) [C17 AC4; C18 grid-only; C25-D4]"

# --- t55: executed publish-tag peel battery (C25-D3/D70, AC3) -------------------
# The mint step of the C25 publish-tag job, staged with the house
# block-extraction harness (the bump_sha interpolation becomes @PEEL@,
# sed-filled per scenario) and run against a scratch repo with a bare
# origin: charts/{alpha,beta} tagged 2026.12.1 at C1, BUMP COMMIT C2
# carries both versions at 2026.12.2. Proven executed: the happy mint
# peels the tag at the BUMP COMMIT (local ref AND origin ls-remote), the
# idempotent re-fire credits without churn, a moved ledger (planted peer
# tag) makes the peel-verify REFUSE — the planted-mismatch tooth — and the
# leak / non-hex / empty / unparseable gates each mint NOTHING and die
# LOUD naming the class (a half-credited fan is worse than a red one).
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('publish-tag') or {}).get('steps') or []
mint = next((s for s in steps if isinstance(s, dict) and 'Mint' in str(s.get('name', ''))), None)
if mint is None:
    print('FAIL: t55: no Mint step in publish-tag — nothing to stage (the C25 fold authored-red until the job lands)', file=sys.stderr)
    sys.exit(1)
body = str(mint.get('run', ''))
tok = '${{ needs.bump.outputs.bump_sha }}'
if body.count(tok) != 1:
    print(f'FAIL: t55: the mint step reads needs.bump.outputs.bump_sha {body.count(tok)}x, expected exactly one RAW capture (C25-D3)', file=sys.stderr)
    sys.exit(1)
body = body.replace(tok, '@PEEL@')
if '${{' in body:
    print('FAIL: t55: staging left an unresolved interpolation in the mint body', file=sys.stderr)
    sys.exit(1)

git = shutil.which('git')
helper = os.path.abspath('scripts/forgejo-tag-state.sh')
root = tempfile.mkdtemp(prefix='forgejo-t55.')
problems = []


def g(repo, *args, check=True):
    return subprocess.run([git, '-C', repo, *args], capture_output=True, text=True, check=check)


def chart(repo, name, version):
    d = os.path.join(repo, 'charts', name)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, 'Chart.yaml'), 'w') as f:
        f.write(f'apiVersion: v2\nname: {name}\nversion: {version}\n')


def run_mint(label, repo, peel, charts_json, want_rc, want_in=None, want_absent=None):
    script = os.path.join(root, f'mint-{label}.sh')
    open(script, 'w').write(body.replace('@PEEL@', peel))
    out = os.path.join(root, f'mint-{label}.log')
    e = os.environ.copy()
    e['CHARTS_JSON'] = charts_json
    with open(out, 'w') as log:
        r = subprocess.run(['bash', script], cwd=repo, stdout=log, stderr=subprocess.STDOUT, env=e)
    logtext = open(out).read()
    if r.returncode != want_rc:
        problems.append(f'{label}: exit {r.returncode}, expected {want_rc} — log tail: {logtext.strip()[-160:]!r}')
        return
    if want_in and want_in not in logtext:
        problems.append(f'{label}: the log carries no {want_in!r}')
    if want_absent and want_absent in logtext:
        problems.append(f'{label}: the log carries {want_absent!r} where the law forbids it')


try:
    origin = os.path.join(root, 'origin.git')
    subprocess.run([git, 'init', '-q', '--bare', origin], check=True)
    repo = os.path.join(root, 'work')
    os.makedirs(os.path.join(repo, 'scripts'))
    shutil.copy(helper, os.path.join(repo, 'scripts', 'forgejo-tag-state.sh'))
    subprocess.run([git, '-C', repo, 'init', '-q', '.'], check=True)
    subprocess.run([git, '-C', repo, 'config', 'user.email', 'test@example.invalid'], check=True)
    subprocess.run([git, '-C', repo, 'config', 'user.name', 'test'], check=True)
    subprocess.run([git, '-C', repo, 'remote', 'add', 'origin', origin], check=True)
    chart(repo, 'alpha', '2026.12.1')
    chart(repo, 'beta', '2026.12.1')
    g(repo, 'add', '-A'); g(repo, 'commit', '-qm', 'one')
    c1 = g(repo, 'rev-parse', 'HEAD').stdout.strip()
    g(repo, 'tag', 'charts/alpha/2026.12.1', c1)
    g(repo, 'tag', 'charts/beta/2026.12.1', c1)
    chart(repo, 'alpha', '2026.12.2')  # THE BUMP COMMIT: ledger-derived versions land
    chart(repo, 'beta', '2026.12.2')
    g(repo, 'add', '-A'); g(repo, 'commit', '-qm', 'chore(release): bump alpha beta')
    c2 = g(repo, 'rev-parse', 'HEAD').stdout.strip()
    g(repo, 'push', '-q', 'origin', 'HEAD:refs/heads/main')

    # e2a FIRST (a peer fan advanced alpha's ledger past this fan's bump):
    # the peel says 2026.12.2, the tag at that name does not exist, but the
    # ledger now derives 2026.12.4 — the peel-verify REFUSES the mint
    # (planted double-bump tooth, AC3/D70: a half-credited fan dies here).
    g(repo, 'tag', 'charts/alpha/2026.12.3', c2)
    run_mint('refuse', repo, c2, '["alpha"]', 1, want_in='refusing to mint')
    # e2b (the immutability red): the exact name exists but peels at the
    # WRONG commit (a planted second content under one version) — mint
    # refuses naming both shas, nothing moves.
    g(repo, 'tag', '-d', 'charts/alpha/2026.12.3')
    g(repo, 'tag', 'charts/alpha/2026.12.2', c1)
    run_mint('immut', repo, c2, '["alpha"]', 2, want_in='already exists peeling')  # the helper die class exits 2 — the step lets it through (D66 immutability outranks tidiness)

    # e1 happy: beta mints AT THE BUMP COMMIT, locally and on origin.
    run_mint('happy', repo, c2, '["beta"]', 0, want_in='publish-tag: per-object tags minted')
    if g(repo, 'rev-parse', '--verify', '-q', 'refs/tags/charts/beta/2026.12.2^{commit}', check=False).stdout.strip() != c2:
        problems.append('happy: refs/tags/charts/beta/2026.12.2 does not peel at the bump commit (D70: NEVER the event sha)')
    if c2 not in subprocess.run(['git', 'ls-remote', origin, 'refs/tags/charts/beta/2026.12.2'],
                                capture_output=True, text=True).stdout:
        problems.append('happy: the tag never reached origin — mint pushed nothing (the ledger would stall)')

    # e3 idempotent re-fire: the credit is recorded, nothing churns (this
    # is also the manual `all` re-dispatch shape — the credit path skips
    # the ledger re-derivation precisely so a completed fan stays green).
    run_mint('refire', repo, c2, '["beta"]', 0, want_in='credit is recorded')

    # e4 leak: the RAW capture keeps an unresolved expression readable.
    run_mint('leak', repo, tok, '["beta"]', 1, want_in='unresolved literal')
    # e5 non-hex and e6 empty: both mint NOTHING and name the sha class.
    run_mint('nonhex', repo, 'deadbeef', '["beta"]', 1, want_in='not a 40-hex')
    run_mint('empty', repo, '', '["beta"]', 1, want_in='minting NOTHING')

    # e7 unparseable peel: a bump commit whose Chart.yaml carries no
    # numeric version — nothing is minted under a guessed name.
    open(os.path.join(repo, 'charts', 'beta', 'Chart.yaml'), 'w').write(
        'apiVersion: v2\nname: beta\nversion: garbage\n')
    g(repo, 'add', '-A'); g(repo, 'commit', '-qm', 'three: unparseable')
    c3 = g(repo, 'rev-parse', 'HEAD').stdout.strip()
    run_mint('grammar', repo, c3, '["beta"]', 1, want_in='no parsable version')

    # e8 sentinel: the leg runs, reports, exits 0 (D52; the ["none"] arm).
    run_mint('sentinel', repo, c2, '["none"]', 0, want_in='nothing to tag')
finally:
    shutil.rmtree(root, ignore_errors=True)

if problems:
    print('FAIL: t55: the publish-tag mint step does not implement the C25-D3/D70 peel law:', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t55: see the t55 detail above"
fi
ok "t55: executed peel battery on a scratch repo with a bare origin — the happy mint peels at the BUMP COMMIT locally and on origin, the re-fire credits without churn, the planted moved ledger makes the peel-verify REFUSE (double-bump tooth), the leak/non-hex/empty captures mint NOTHING and die LOUD naming the class, an unparseable peel version is refused, the [\"none\"] sentinel leg runs and reports (C25-D3/D70, AC3 — the half-credited-fan class dies here)"

printf 'PASS: forgejo-build-charts checks (%d ok)\n' "$checks"
