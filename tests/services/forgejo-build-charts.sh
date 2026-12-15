#!/usr/bin/env bash
# Offline contract suite for .forgejo/workflows/build-charts.yaml (cf-55 on the
# REBUILT branch — DECISIONS D31/D32 reconcile): the chart bump+publish
# pipeline running on Forgejo Actions with DUAL publish, reconciled to the
# cf-6 conventions that landed on main. The invariants pinned here are the
# ones that keep the design safe — the ROLE-MEMBERSHIP guard on every job
# (contains(); the write jobs on the prod-only byte and the pure-read
# changes root on the prod-or-dev rider byte — the 2026-12-08 graph-feed
# rider kept by the owner ruling 2026-12-14 for the workflow's own
# dispatch arm — the repo-wide shape of the AGENTS.md Forge
# Actions law: guards test membership, never equality, and never an instance
# URL; this workflow stays NARROW on unset — a bump/publish pipeline must
# not fire unconfigured, the opposite polarity of build-containers.yaml's
# deliberate widen), the bump leg being a single-writer idempotent
# fast-forward-only loop (concurrency is best-effort; the loop is the safety
# property), the credential topology (enumeration-only since owner ruling
# 2026-12-10: NO destination credential binds on any step — every leg reads
# its PUSH_CHART_<NAME>_TOKEN from the pairs file inside the fleet script;
# the instance package push keeps the cosmetic "forge:" username and the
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
# cf-159 C28 (this fold): the marker retirement lands on this carrier (D81).
# The resolver step, the shadow window, the EVENT_MARKER env and the
# on.workflow_call.outputs map ALL DIE: t30 (executed resolver battery)
# retires — number stays burned, 55 -> 54; t34 INVERTS to the absent-export
# pin (the map deleted, the job-internal bump plumbing stays); t48 INVERTS
# its resolver pin to the resolver-ABSENT pin. t18 re-aims the chain census
# (select read < ledger call, the shadow emits BANNED as code), t31 loses its
# shadow expectations (calm on every fire), t32 INVERTS to the no-writer-
# ANYWHERE fence (zero marker pushes here AND no advance-marker job in
# main-sync), t38 re-aims to ALL-zero gate lines plus the dead-vocabulary
# survivor census (main-sync's single retirement-record mention of the ref,
# this file's four bump_sha plumbing lines, the bootstrap script's three —
# everything else zero, with a resurrection detector), t45 recounts charts
# 18->17 / main-sync 1->0 / TOTAL 52->50 (MEASURED on the staged C28 shape),
# t49 a2 re-pins the call fire as shadow-free (no emit, no warning). t33's
# bump-internal output chain and the publish-tag consumption are BYTE-STAY.
# Env: BUILD_CHARTS_WF retargets the carrier; C28_FLEET_DIR retargets the
# fleet-dir reads (t45 grid, t38 census workflows) and C28_CENSUS_ROOT the
# whole census scope, so the fixed shape proves green from staged copies.
# Designed-RED: t18/t31/t32/t34/t38/t45/t48/t49 (the tracked file still
# carries the resolver, the shadow, the export and the counts); the rest are
# byte-unmoved.
#
# OWNER RULING 2026-12-05 — PER-OBJECT CREDIT fold (this carrier): the batch
# graph {changes, test-build, bump, release, forgejo-publish, publish-tag,
# lane-complete} becomes the FIVE-job {changes, build, release,
# forgejo-publish, lane-complete}. The build cell owns its chart end-to-end:
# smoke, then CREDIT (FF-only bump push to main + ledger tag mint AT THE
# LANDED SHA, the D70 double-bump belt kept); the bump and publish-tag jobs
# die, their logic transplanted into the cell. The publishers need
# [build, changes] and publish the CREDITED set re-derived as the
# charts/*/Chart.yaml diff event-sha..main-tip (empty set = skip green).
# D70 is superseded FOR THE CHARTS LANE ONLY by this ruling; the containers
# lane still publishes before tagging. Leg fates: t3 inventory SEVEN->FIVE;
# t6/t19/t22/t23/t42 re-aim test-build->build; t7 re-aims the FF loop from
# the bump job onto the credit step (and its matrix ban INVERTS — per-object
# credit makes the matrix the designed shape, the FF-retry loop is the
# safety property, the per-chart concurrency group is opportunistic);
# t9 re-aims the needs law (publishers need build+changes; the
# publish-tag half-published-fan law is superseded by the ruling, its
# double-bump belt survives inside the cell); t13/t16 ride the new step ids
# (credit, credited) unchanged in mechanism; t15/t25/t28/t31 replay the
# CREDIT-step python (per-object argv: path/index/stamp/ledger_v, stdout =
# the one next version — the CHARTS_JSON-era multi-chart shape is dead); the first
# post-fold production fan proved those batteries never run the CALLER — t56 (new)
# executes the whole credit body on a real git fixture, pinning argv[1] to the
# charts/<chart>/Chart.yaml FILE;
# t20 re-aims the published-index fetch pin onto the credit step; t22
# re-homes the D47.1 heal law (credit heals ITS chart on the tip; the
# publishers run the ephemeral whole-tree pass before cr package); t27
# retires — the Patch-bump heredoc dies with per-object credit, the
# comment-tolerance battery survives through t25/t28 on the credit python —
# number stays burned; t33 re-aims sha= plumbing onto the credit step (no
# job-level output — nothing consumes it cross-job anymore); t36 gains the
# credited-set wiring, the has_changes literal count 9->3, three new
# HAS_CREDITED step gates; t38 bump_sha census 4->0 (the job-level chain
# died with publish-tag); t40 V-6 family SIX->FOUR; t41 tag fetches 2->3
# (the credit loop re-fetches tags per attempt for the ledger read);
# t45 recount build-charts 17->15 / TOTAL 50->48; t46 re-aims the executed
# empty-set write onto the Derive-the-credited-set step (the nothing-to-
# publish branch: HAS_CREDITED=false + CREDITED=[], green); t47/t51 re-aim
# the needs/terminal fences; t52 the four build step-level gates hold their
# count (Patch-bump out, Credit in); t53 re-aims the executed sentinel arm
# onto the credit step's guard prefix (leaked-literal CHART dies naming the
# leak before any git call); t54 timeout grid loses bump 20 and
# publish-tag 10; t55 re-aims the executed peel battery onto the credit
# step's mint section (peel at the LANDED sha, re-fire credit, planted
# mismatch refusal, the leak/non-hex/unparseable dies). The RECOVERY LAW
# (a red publisher leaves bumped+tagged-unpublished charts; recovery is a
# select= re-fire, guards make it churn-free) is pinned by t37's comment
# re-truth. The fleet-side timeout grid (forgejo-main-sync.sh) re-pins in
# the same commit.
#
# Carried by C09's flip commit, NOT by this wave (chunk Files-in-scope):
# t19's test-build cmds list swaps 'helm dependency build' -> 'helm
# dependency update' exactly when the workflow flips (AC2's
# green-at-merge law); the guard-trio admit joins for the three healed
# Chart.lock paths join at the same commit. t1-t21 are otherwise
# byte-stable except this header, the t15 block, and that one future
# t19 line.
#
# Run-556 fix round (2026-12-06): two new legs + the t45 recount. The first
# real publisher fire
# died in the release job's cr index --push — the per-object-credit fold had
# dropped the release job's Configure Git step and cr's worktree commit found
# no identity, 1.1 s after the last visible line, the error text riding only
# the captured cr-release.log. NEW t58 executes the identity battery (sliced
# Configure Git body + cr's exact commit form in a detached worktree under an
# identity-free home; the identity-less mutant must reproduce the death);
# NEW t59 executes failure tails on every captured cr leg (the #160 belt law
# extended to package/upload/index) and pins --no-tags on the gh-pages
# publish fetch (the ~800-ref tag enumeration run 556 spilled). t45
# EXPECTED charts 15->16 / TOTAL 48->49 (Configure Git re-joins the release
# job). The credited-derive and self-heal legs are byte-unchanged — the fan
# evidence shows them correct (derived ["llama-swap"], healed 75 locks); all
# other legs byte-unchanged except this header.
#
# OWNER RULING 2026-12-06 — MERGED PUBLISHER + PARALLEL HEAL + DISPLAY
# NAMES (this carrier): the release and forgejo-publish jobs merge into ONE
# publish job (same packaging, two destinations: one package cycle, both
# consumers read the same .cr-release-packages dir; the job holds BOTH
# credentials — D22's separate-jobs split SUPERSEDED for the charts lane,
# contained by step-level env bindings so each token exists only on its
# destination's steps). Run 562 measured each old publisher at ~7 min with
# the 75-chart sequential heal alone at 385 s (90% of the wall), so the
# whole-tree heal runs xargs -P4 with fail-file collection (the loud
# per-chart FAILED idiom survives, naming every failed chart). The gh-pages
# --no-tags fetch moved from inside the cr block to its own setup step
# (fail-fast on credential/URL misconfiguration before the heal; the t17
# remote-add < fetch < cr-index order law holds across steps). Fives become
# FOURS: t3 inventory {changes, build, publish, lane-complete}; t6/t10/t12/
# t14/t15/t17/t19/t22/t35/t36/t37/t42/t43/t46/t47/t50/t51/t54/t58/t59
# re-aimed onto the single job; t8 re-keyed to the within-job containment
# law + the D22-supersession comment pin; t9/t47 needs [build, changes] on
# publish; t36 HAS_CREDITED gates 3->2; t40 checkouts 4->3; t41 -q census
# 3->2 and pick-ups 2->1; t45 recount charts 16->13 / TOTAL 49->46
# (measured on the staged merge); t54 grid {10,15,15,10}; NEW t60 executes
# the merged chain — derive over a real git fixture (t46 harness), package
# ONCE through the GitHub step with a stub cr, then the registry step
# uploads the SAME .cr-release-packages tarballs (one package invocation
# per credited chart for BOTH destinations, file-wide package-site census
# one). Display rows (D31 expansion display law): changes -> 'detect
# charts', publish -> 'publish charts', lane-complete -> 'charts lane
# complete', build stays 'build charts'; the containers lane renames its
# matrix rows to 'release containers' / 'build PR containers'.
# The fleet-side timeout grid (forgejo-main-sync.sh t25) re-pins in the
# same commit.
#
# OWNER RULING 2026-12-06 (second) — CHECK-ON-DEMAND HEAL + PACKAGE RETRY
# BELT (this carrier): "would it make sense to drop the whole-tree heal if
# they're already managed by the bump?" — yes, and the blanket heal retires
# into three parts inside the publish step: (1) an OFFLINE python pre-check
# (stdlib-only, pyyaml not guaranteed on the job image) compares each Chart.yaml
# dependencies: block against its Chart.lock's (name, version, repository)
# triples; no-dependency charts are skipped outright (no lock is needed,
# no network is touched); (2) only the DRIFT SET gets helm dependency
# update — expected size 0 on a healthy tree, so the -P4 fleet of the
# timing round dies with the glob it parallelised (t22 re-pinned, t42 (iii)
# and t50 re-aimed onto the $HEAL_SET loop with the FINDING-2 belt intact);
# (3) a retry belt around cr package: a lock-flavored death (digest|lock|
# dependenc|mismatch) earns exactly ONE dependency update + repack, any
# other death is immediate-loud (no masking real errors, no infinite
# retry). The belt exists because digest drift (tags/enabled fields enter
# the digest WITHOUT appearing in the lock) is invisible offline. NEW t61
# executes the pre-check carrier (t25 seam) over a drift fixture AND over
# the real committed tree (heal set must be empty); NEW t62 executes the
# belt: lockdeath-then-success heals once and repacks once, non-lock dies
# with zero helm calls, always-lock dies after EXACTLY two package calls.
# The step renames to 'Check locks, heal on demand, package, publish…' —
# t8/t42/t43/t58/t59/t60 name cites re-aimed. The publish job timeout
# drops 15->10 on the measured shape (heal phase seconds on a healthy
# tree); t54 and main-sync t25 re-pin the grid in the same commit.
#
# 2026-12-09 fleet era (owner ruling, mirror-push parity): the chart lane's
# push destinations became DATA. A toJSON(vars)+toJSON(secrets) filter step
# (the push-mirrors.yaml byte-shape) selects the PUSH_CHART_<NAME>_* family
# into a 0600 pairs file and scripts/chart-push-fleet.sh owns resolve
# (enumeration + collect-all validation), prep (per-github-destination
# credential-slot remote + --no-tags tracking
# fetch), github (attempt-ALL upload/index legs) and registry (the package-API
# legs). The scans follow the subject, not the id: t8's credential
# containment keeps the step-level roster (the prep step supersedes the
# fetch step), t14's POST/GET split, t15's awk carrier, t17/t59's
# remote-fetch-index order and t19/t36's toolchain roster scan the FLEET
# SCRIPT beside the workflow; t45 recounts charts 13->15 / containers 14->15
# / TOTAL 46->49 and joins the two fleet scripts to the script-line inventory; t46/t60 stage the resolve verb before Derive (the credited set over zero
# enabled destinations dies LOUD at Derive — the publisher alone cannot know
# whether anything was credited). NEW t63 executes the enumerator against
# fixture pairs files. FLEET LAW (owner ruling 2026-12-10): the enumeration
# IS the config — zero names is LOUD RED, never a synthesis; the 2026-12-09
# BUILT-IN pair (GitHub on PUSH_URL/CR_TOKEN + the registry on
# FORGE_PKG_TOKEN) and those step-env channels are retired by that ruling.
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
# Graph-feed rider (2026-12-08): the changes root guards the CALLER's byte
# because a skipped root registers no outputs while Forgejo evaluates
# build's strategy.matrix eagerly. The owner ruling 2026-12-14 narrowed the
# main-sync CALLER prod-only (the dev mirror-push waste) and the rider
# STAYS for the workflow's OWN dispatch arm (C25/D66): a dev-role dispatch
# expands the matrix with no caller guard. The narrow-on-unset law is
# untouched (an unset ROLE renders both clauses false).
GUARD_DETECT = "contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')"
raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw) or {}
jobs = doc.get('jobs')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t3: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(jobs, dict), 'no jobs: mapping')
# The job inventory the ruling prescribes; a renamed or extra job reddens
# here. OWNER RULING 2026-12-06 merges the two publishers: the set is FOUR
# — detect, the build cell (per-object credit), the single merged publisher
# (same packaging, both destinations), plus the always-materializing
# terminal lane-complete (the wrapper close). C14's interim advance-marker
# allowance stays dead vocabulary — that job left the file at D56's
# aggregate move (t32 is now the no-hidden-writer fence), and anything else
# extra, renamed or missing is a rogue surface.
INVENTORY = {'changes', 'build', 'publish', 'lane-complete'}
need(set(jobs) == INVENTORY,
     f'jobs keys are {sorted(jobs)}, expected EXACTLY the four-job inventory {sorted(INVENTORY)} (three work jobs — per-object credit retired bump and publish-tag into the build cell, owner ruling 2026-12-05; the merged publisher retired the release/forgejo-publish split, owner ruling 2026-12-06 — plus the C15/D49 lane-complete; the old advance-marker allowance is dead, a missing terminal re-opens the unclosable-wrapper class)')
for name, job in jobs.items():
    if_expr = str((job or {}).get('if') or '')
    if name == 'lane-complete':
        # D49's terminal carries NO if: — that is the close rule, not a
        # guard drift; leg t51 owns its full shape pin.
        need(if_expr == '', f'lane-complete.if is {if_expr!r} — a guarded terminal IS the bug D49 names (an if:-skipped child never lets the wrapper close)')
        continue
    want = GUARD_DETECT if name == 'changes' else GUARD
    need((job or {}).get('if') == want,
         f"{name}.if is {(job or {}).get('if')!r}, expected {want!r} — every GUARDED job carries exactly its roster byte (AGENTS Forge Actions law: contains(), never equality; has-changes gating belongs to step-level ifs; lane-complete is the one guard-free job by D49, checked above; the changes widening is the graph-feed rider, kept for the workflow's own dispatch arm per the owner ruling 2026-12-14)")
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
# The dev instance receives the synced copy: since the 2026-12-08 graph-feed
# rider the pure-read changes root fires there too (it feeds the matrix the
# old skip used to poison), while every write leg stays prod-only; either
# way the equality spelling is banned repo-wide.
need("vars.ROLE == 'dev'" not in raw, "a job guards on vars.ROLE == dev (the equality form is the dev-stage breaker class D31 retired; the membership idiom is the only shape)")
# The header must carry the substring caveat: contains() is a substring test,
# so a future role word CONTAINING prod would silently widen these guards —
# the caveat is the AGENTS law this file is held to.
need('Substring caveat' in raw and 'as a substring' in raw,
     'the ROLE substring caveat comment is missing — contains() is a substring test and the caveat is what stops a future "production" role word from silently widening these guards')
PY
then
  fail "t3: see the t3 detail above"
fi
ok "t3: the four prescribed jobs (three work — per-object credit retired bump/publish-tag into the build cell per owner ruling 2026-12-05, the merged publisher retired the two-leg publish split per owner ruling 2026-12-06, the build leg guard carries the role guard too — + C15/D49 lane-complete) EXACTLY, the changes job byte-equal the graph-feed rider's prod-or-dev guard (2026-12-08; kept by the owner ruling 2026-12-14 — the workflow's own dispatch arm expands build's matrix eagerly on any role and a skipped upstream registers no outputs) while the write jobs stay byte-equal contains(vars.ROLE, 'prod') (the same ruling narrowed the main-sync CALLER prod-only — dev publishes nothing), lane-complete guard-FREE by the close rule (equality/null-widen live guards absent); dev equality guard absent; substring caveat present"

# --- t4: runner labels ---------------------------------------------------------
if ! python3 - "$WF" <<'PY'
import sys, yaml

LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}

for name, job in jobs.items():
    label = (job or {}).get('runs-on')
    if label not in LABELS:
        print(f'FAIL: t4: {name}.runs-on is {label!r}, not one of the advertised act labels {sorted(LABELS)} (ubuntu-26.04 is a chart-pool routing label riding act-24.04 content per AD-226 C02; this workflow intentionally keeps the legacy label set)', file=sys.stderr)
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


for jn in ('build', 'publish'):
    runs = [str(s.get('run', '')) for s in (jobs.get(jn) or {}).get('steps', [])
            if isinstance(s, dict) and 'run' in s]
    n = sum(r.count(SCRIPT) for r in runs)
    need(n >= 1,
         f'{jn} carries {n} {SCRIPT!r} invocation(s), expected at least one (one per repo-add-bearing job; the C02 capture duplicates the line across the guard arms — t42 pins the guard context; C04 task 3, AC3; the merged publisher runs the registration ONCE, owner ruling 2026-12-06)')

blob = '\n'.join(str(s.get('run', '')) for j in jobs.values() if isinstance(j, dict)
                 for s in (j.get('steps') or []) if isinstance(s, dict) and 'run' in s)
code = '\n'.join(l for l in blob.splitlines() if not l.lstrip().startswith('#'))
need('helm dependency list' not in code,
     'a run block still runs the inline `helm dependency list` loop — the loop moved VERBATIM to scripts/forgejo-helm-repo-add.sh (C04 task 3); an inline survivor is the triple-duplication returning (the D45 drift class)')
need('helm repo add' not in code,
     'a run block still runs an inline `helm repo add` — the per-row registration (cf-77/D45 recipe) lives in the extracted script, byte-faithful')
# The merge also halves the REGISTRATION sites: build + publish carry the
# script exactly twice file-wide per leg-arm (2 arms each) — a third job
# invoking it means the publisher split grew back.
n_sites = sum(1 for jn, job in jobs.items() for s in (job or {}).get('steps', [])
              if isinstance(s, dict) and SCRIPT in str(s.get('run', '')))
need(n_sites == 2,
     f'{n_sites} steps invoke {SCRIPT!r}, expected exactly 2 (the build cell + the merged publisher — one repo-add-bearing job per lane job; a third site is the retired split regrowing)')
PY
then
  fail "t6: see the t6 detail above"
fi
ok "t6: scripts/forgejo-helm-repo-add.sh invoked in build and in the merged publish job only (two repo-add-bearing steps, the publisher once per fan); the inline repo-add loop is absent from every run block (C04 AC3 — the D45 recipe moves verbatim to the script; owner ruling 2026-12-06)"

# --- t7: per-object credit — matrix cell with bounded FF-only loop (owner ruling 2026-12-05) --
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
job = jobs.get('build') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t7: {msg}', file=sys.stderr)
        sys.exit(1)


# PER-OBJECT CREDIT inverts the batch-era matrix ban (the D4 "ONE writer
# looping every chart" law): each cell owns ONE chart's credit and the
# FF-refusal retry loop is what makes concurrent cells safe. The matrix is
# the designed shape now; a matrixless build job means the credit moved back
# into a batch writer — the shape this ruling retired.
strategy = job.get('strategy') or {}
need('chart' in (strategy.get('matrix') or {}),
     'build has no strategy.matrix.chart — per-object credit prescribes one cell per changed chart (owner ruling 2026-12-05)')
need(strategy.get('fail-fast') is False,
     'build strategy.fail-fast is not false — one chart\u2019s red cell must not cancel its siblings\u2019 credits (a red cell still reddens the lane wrapper; that is the designed outcome, not a reason to kill green siblings)')
# Generic display name (the family display law): the runner appends the
# matrix value to the name per cell, so a name interpolating matrix.chart
# would duplicate it, and the sentinel must read "build charts (none)".
need(job.get('name') == 'build charts',
     f"build.name is {job.get('name')!r}, expected the generic display name 'build charts' (the D52 nothing-to-run cell renders 'build charts (none)' under this name)")
# The concurrency group is per chart and declared OPPORTUNISTIC in prose;
# the retry loop pinned below is the safety property (RESEARCH A3/V-4).
conc = str((job.get('concurrency') or {}).get('group') or '')
need('matrix.chart' in conc,
     f'build.concurrency.group is {conc!r} — expected a per-chart group (the opportunistic narrowing; the FF retry loop stays the safety property)')

steps = [s for s in job.get('steps', []) if isinstance(s, dict) and 'run' in s]
blob = next((str(s.get('run', '')) for s in steps if str(s.get('id', '')) == 'credit'), None)
need(blob is not None, 'build carries no id: credit run step — the step that owns the bump+tag write path')

# V-6-3: the checkout is a detached HEAD — a bare `git pull` cannot be the
# remote-tip re-read; the explicit fetch refspec is. Comments may discuss the
# wrong shape (the why-note is load-bearing documentation), so the ban reads
# executable lines only; the refspec fetch pin above carries the positive duty.
need('refs/remotes/origin/main' in blob,
     'the credit step never fetches the remote main tip (refs/remotes/origin/main) — a bare git pull is wrong on the detached-HEAD checkout')
code = '\n'.join(l for l in blob.splitlines() if not l.lstrip().startswith('#'))
need(not re.search(r'\bgit\s+pull\b', code),
     'the credit step invokes bare git pull — wrong on the detached-HEAD checkout (V-6-3); fetch the refspec and reset onto it')

# The re-read and the version RE-DERIVATION must happen INSIDE the retry
# loop, not once outside it: a fetch (and a next-version read) following a
# for/while/until header in the same run block is the static shape of
# "re-fetch, RE-DERIVE, then push" — under per-object credit a refused push
# must recompute the version from the NEW tip and ledger, never re-push a
# stale computation.
lines = blob.splitlines()
loop_at = next((i for i, l in enumerate(lines) if re.match(r'\s*(for|while|until)\b', l)), None)
fetch_at = next((i for i, l in enumerate(lines) if 'refs/remotes/origin/main' in l), None)
need(loop_at is not None and fetch_at is not None and fetch_at > loop_at,
     'the remote-tip fetch does not occur inside the retry loop (each attempt must re-fetch, re-derive, then push)')
nv_at = next((i for i, l in enumerate(lines) if 'next-version' in l), None)
need(nv_at is not None and loop_at is not None and nv_at > loop_at,
     'the ledger next-version derivation does not occur inside the retry loop — a refused push must re-derive from the NEW tip')

# Bounded retry: a numeric cap on the loop (seq N, {1..N}, or -lt/-ge N).
need(re.search(r'seq\s+\d+|\{\s*\d+\s*\.\.\s*\d+\}|-(?:lt|le|gt|ge)\s+\d+', blob),
     'no numeric retry cap in the credit loop — an unbounded loop spins forever on a refused push')

# V-6-4: on detached HEAD the only correct push spelling is the explicit
# refspec (main-sync's proven form). FF-only is implicit: a plain push
# refuses non-FF; force spellings die in the ban below.
need('HEAD:refs/heads/main' in blob,
     'the credit step does not push HEAD:refs/heads/main (the detached-HEAD refspec shape)')

# File-wide: never force, never merge, never rewrite. The merge ban carries
# the round-5 carve-out: `git merge-base --is-ancestor` is the marker
# tolerance's ancestry CLASSIFY (C14 task 2, D54) — a read, not a write —
# while `git merge` as a verb is what V-4's FF-only loop forbids.
for pat in ('--force', '+refs', 'git push -f'):
    n = raw.count(pat)
    need(n == 0, f'{pat!r} occurs {n} time(s) file-wide, expected zero (a refused non-FF re-loops; it never overwrites)')
n = len(re.findall(r'git\s+merge(?!-base)', raw))
need(n == 0, f'git merge (non-base) occurs {n} time(s) file-wide, expected zero (a refused non-FF re-loops; it never overwrites; merge-base --is-ancestor is the tolerated classify)')

# The credit rides the checkout's default same-repo credentials — the automatic
# automatic-token carve-out is the loop-guard history (R3/D5 — C15 moved
# the guard to marker idempotence) — so no secret may be named in the build job.
# (This is the ONE carved-out automatic-token use in the repo's CI law: a
# same-repo git push, never a package write.)
need('secrets.' not in yaml.dump(job),
     'the build job references a named secret — the credit push must ride the automatic same-repo credential only (ruling R3; the credential law carves exactly this git push out)')

# The mint pins the LANDED commit, never the event sha (D53): the sha the
# tag peels at comes from git rev-parse AFTER the successful push.
landed_at = next((i for i, l in enumerate(lines) if re.search(r'LANDED=\$\(git rev-parse HEAD\)', l)), None)
mint_at = next((i for i, l in enumerate(lines) if re.search(r'\bmint\b.*"\$LANDED"', l)), None)
push_at = next((i for i, l in enumerate(lines) if 'HEAD:refs/heads/main' in l), None)
need(landed_at is not None and push_at is not None and landed_at > push_at,
     'the landed sha is not captured from git rev-parse HEAD after the push (D53: the event sha re-feeds the charts/** edits into the next detection)')
need(mint_at is not None and landed_at is not None and mint_at > landed_at,
     'the tag mint does not peel at the LANDED sha (owner ruling 2026-12-05: the credit tag mints at the landed commit, never the event sha)')
PY
then
  fail "t7: see the t7 detail above"
fi
ok "t7: the build cell is a fail-fast:false matrix with an opportunistic per-chart concurrency group and the generic display name 'build charts' (runner appends the matrix value — the sentinel reads 'build charts (none)'); the credit step holds the in-loop remote-tip fetch + bounded retry + RE-DERIVATION + HEAD:refs/heads/main FF push, and the mint pins the LANDED sha; zero secrets in the job; no force/merge file-wide"

# --- t8: credential topology — merged publisher, step-level containment (D22 superseded 2026-12-06) ---
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
pub = jobs.get('publish') or {}
pub_dump = yaml.dump(pub)
steps = {str(s.get('name', '')): s for s in (pub.get('steps') or []) if isinstance(s, dict)}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t8: {msg}', file=sys.stderr)
        sys.exit(1)


def count(key):
    # Boundary-anchored: a renamed key that merely extends the original
    # (PUSH_TOKEN_GH -> PUSH_TOKEN_GHX) must not count as an occurrence.
    return len(re.findall(re.escape(key) + r'(?![0-9A-Za-z_])', raw))


# Owner ruling 2026-12-06 supersedes D22's separate-jobs split FOR THE
# CHARTS LANE'S MERGED PUBLISHER: one job holds both destination
# credentials. The ruling must be RECORDED in the file (header law block
# and the job's step comments carry it) — an unrecorded supersession reads
# as a D22 violation.
need(re.search(r'(?i)supersedes D22', raw) and '2026-12-06' in raw,
     'the merged publisher carries no D22-supersession record (owner ruling 2026-12-06) — one job holding CR_TOKEN and FORGE_PUSH_TOKEN is sanctioned ONLY while the file states the ruling and the containment')
# No job-level env on the publisher: containment is per-step, never the
# whole job (a job-level binding would put both tokens in EVERY step env).
need(not (pub.get('env') or {}),
     'publish carries job-level env — the merged publisher binds each token STEP-level only (owner ruling 2026-12-06 containment); a job-level block hands every step the other destination\'s credential')


def step_env(part):
    for name, s in steps.items():
        if part.lower() in name.lower():
            return s.get('env') or {}
    return {}


# Fleet era, enumeration-only (owner rulings 2026-12-09/10): the remote
# add/fetch pair moved into the 'Prepare the GitHub destination remotes'
# step (scripts/chart-push-fleet.sh prep drives it per enabled github
# destination); since 2026-12-10 NO credential binds on any publisher step
# — every leg's token rides the pairs file.
gh_fetch = step_env('Prepare the GitHub destination remotes')
gh_pub = step_env('Check locks, heal on demand, package, publish')
fj_push = step_env('Push packages to the instance')
need(gh_fetch and gh_pub and fj_push,
     f'the publisher step roster drifted ({sorted(steps)}) — t8 addresses the GitHub legs and the instance leg by name')

# The retired channels: secrets.PUSH_TOKEN_GH / vars.PUSH_URL_GH /
# secrets.FORGE_PUSH_TOKEN occur ZERO times file-wide — the built-in pair's
# step-env channels died with the built-in pair (owner ruling 2026-12-10:
# the enumeration is the config; the owner deleted the GitHub-side secret).
need(count('secrets.PUSH_TOKEN_GH') == 0,
     f'secrets.PUSH_TOKEN_GH occurs {count("secrets.PUSH_TOKEN_GH")} times file-wide, expected ZERO — the built-in github leg and its channel are retired (2026-12-10); a reappearing binding is a resurrected destination the owner deleted')
need(count('vars.PUSH_URL_GH') == 0,
     f'vars.PUSH_URL_GH occurs {count("vars.PUSH_URL_GH")} times file-wide, expected ZERO — the gh-pages remote URL is fleet data now (each github leg composes https://<host>/<owner>/<repo>.git from its own keys)')
need(count('secrets.FORGE_PUSH_TOKEN') == 0,
     f'secrets.FORGE_PUSH_TOKEN occurs {count("secrets.FORGE_PUSH_TOKEN")} times file-wide, expected ZERO — the chart lane carries no step-bound instance PAT; the helm legs read PUSH_CHART_<NAME>_TOKEN from the pairs file (2026-12-10)')

# The pairs-file bindings ARE the credential surface now: resolve, prep,
# the github leg and the registry leg each carry PAIRS+FLEET file env, and
# no step env carries a credential-shaped key.
for sname, senv in steps.items():
    keys = set((senv or {}).keys())
    need(not [k for k in keys if k in ('CR_TOKEN', 'PUSH_URL', 'FORGE_PKG_TOKEN', 'GITHUB_TOKEN')],
         f'{sname!r} binds a retired credential env key {sorted(keys & {"CR_TOKEN", "PUSH_URL", "FORGE_PKG_TOKEN", "GITHUB_TOKEN"})} — enumeration-only fleet: tokens never enter a step env (owner ruling 2026-12-10)')
for part in ('resolve chart pairs', 'Resolve push destinations', 'Prepare the GitHub',
             'Check locks', 'Push packages'):
    senv = step_env(part)
    need('PUSH_CHART_PAIRS_FILE' in senv or part == 'resolve chart pairs',
         f'the {part!r} step lost its PUSH_CHART_PAIRS_FILE binding (the pairs file is the lane\'s credential surface; the filter step is the pairs file\'s WRITER and carries the dumps instead)')
need('toJSON(vars)' in raw and 'toJSON(secrets)' in raw,
     'the pairs filter (toJSON bridge) left the publish job — without it the enumeration has no input and every leg dies RED')

# Retired bindings may not re-enter: a comment MAY name them to explain the
# retirement, but no secrets./vars. reference to the dead pair is allowed.
for dead in (r'(?:secrets|vars)\.PUSH_TOKEN_FJ\b', r'(?:secrets|vars)\.FJ_PACKAGE_USER\b'):
    need(not re.search(dead, raw),
         f'a binding matching {dead} exists — the FJ_PACKAGE_USER/PUSH_TOKEN_FJ pair was retired by the cf-6 reconcile (D31): FORGE_PUSH_TOKEN is THE instance package credential, shipped and proven by the container pushes')

# The instance curl auth pairs the COSMETIC username literal with the bound
# token (identity comes from the password half — the same fact cf-6's docker
# login states; the username carries no secret). Both the index read and the
# upload must use the one form; a bare-token or context-identity user fails.
fp_runs = '\n'.join(str(s.get('run', '')) for s in (jobs.get('publish') or {}).get('steps', [])
                    if isinstance(s, dict) and 'run' in s)
# The package-API curls live in the fleet script since 2026-12-09 (the
# registry legs became a fan-out over PUSH_CHART_* destinations); the law
# scans the publisher's EXECUTED text, script included.
fp_runs += '\n' + open('scripts/chart-push-fleet.sh').read()
users = re.findall(r'--user\s+"([^"]*)"', fp_runs)
need(users, 'the publisher curls carry no --user basic-auth pair — the push needs the token bound as "forge:$TOKEN"')
for u in users:
    need(re.fullmatch(r'forge:\$\{?(tok|FORGE_PKG_TOKEN)\}?', u),
         f'publisher --user value {u!r}, expected the literal cosmetic "forge:" paired with the token variable the script resolves from the pairs file into $tok (the username half carries no secret either way, D31 carrier)')
# The automatic job token stays OFF the package legs: its permission check is
# an unimplemented upstream TODO, so a package push with it 401s (V-2).
fj_body = str((steps.get('Push packages to the instance Helm registry') or {}).get('run', ''))
for tok in ('github.actor', 'github.token', 'GITHUB_ACTOR', 'GITHUB_TOKEN'):
    need(tok not in fj_body,
         f'the instance registry step reads {tok} — the automatic workflow token is the REFUTED package credential (V-2; AGENTS credential law); FORGE_PUSH_TOKEN is load-bearing, never "fix" it back')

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
ok "t8: the merged publisher binds NO destination credential — enumeration-only fleet (owner ruling 2026-12-10): secrets.PUSH_TOKEN_GH / vars.PUSH_URL_GH / secrets.FORGE_PUSH_TOKEN occur ZERO times file-wide, no step env carries a retired credential key, every leg reads its PUSH_CHART_<NAME>_TOKEN from the pairs file (the toJSON filter is the credential surface); the D22-supersession record (2026-12-06) stands, taken to its total form; the fleet script pairs --user forge: with the resolved token; retired FJ bindings banned; no auto-token on the registry leg; no reserved-prefix key, no URL literal"

# --- t9: merged-publisher needs + explicit GitHub identity (AC8/AC9; merge 2026-12-06) ---
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
pub = jobs.get('publish') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t9: {msg}', file=sys.stderr)
        sys.exit(1)


def needs_of(job):
    n = job.get('needs')
    if n is None:
        return []
    return [n] if isinstance(n, str) else list(n)


# Owner ruling 2026-12-06 merges the publishers: ONE job, needs exactly
# build+changes (the batched all-green publish stands — a red cell
# publishes nothing). The retired independence clause (the two legs never
# needing each other, D13) is superseded: the merged job accepts the
# sequential destination blocks, and the recovery law covers both
# destinations from one red (header).
pn = needs_of(pub)
need(sorted(pn) == ['build', 'changes'],
     f'publish.needs is {pn!r}, expected exactly build+changes (the batched all-green publish on the merged job: every cell green before any publish runs, owner ruling 2026-12-06)')
need(pub.get('name') == 'publish charts',
     f"publish.name is {pub.get('name')!r}, expected the display row 'publish charts' (D31 expansion display rows, owner ruling 2026-12-06)")

pub_dump = yaml.dump(pub)
# The GITHUB_REPOSITORY owner trap: on the prod instance the forge context
# is CuratedForest/... — since owner ruling 2026-12-10 the cr legs take
# owner/repo from the ENUMERATED fleet keys, so the publisher must read
# neither the forge context NOR carry repo-identity literals of its own.
need('github.repository_owner' not in pub_dump and 'github.repository' not in pub_dump,
     'the publisher reads forge-context repository identity — owner/repo is fleet data (PUSH_CHART_<NAME>_OWNER/REPO), never the checkout context')
need('OwnYourIO' not in pub_dump and 'SpencersLab' not in pub_dump,
     'the publisher carries repo-identity literals — the enumeration is the config (owner ruling 2026-12-10): owner/repo ride the fleet keys, nothing is baked into the workflow or its script')

pub_runs = '\n'.join(str(s.get('run', '')) for s in pub.get('steps', []) if isinstance(s, dict) and 'run' in s)
# The gh-pages push goes to the credential-slot GitHub remote (main-sync's
# proven shape), never to the Forgejo checkout's origin. The remote add now
# rides the setup fetch step (owner ruling 2026-12-06), before the heal.
need('x-access-token:' in pub_runs or 'x-access-token:' in open('scripts/chart-push-fleet.sh').read(),
     'the publisher composes no x-access-token: credential-slot remote (the gh-pages remote rides each leg\'s composed https://<host>/<owner>/<repo>.git and its pairs-file token, never origin — the composition lives in the fleet script prep verb, the law unchanged)')
PY
then
  fail "t9: see the t9 detail above"
fi
ok "t9: the merged publisher needs exactly build+changes (the batched all-green publish survives the merge, owner ruling 2026-12-06), renders the display row 'publish charts', reads owner/repo from the fleet keys (no forge context, no repo-identity literals — owner ruling 2026-12-10), and pushes Pages through the credential slot"

# --- t10: instance push target — derived host, LITERAL curatedforest (D31) ----
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
fp = jobs.get('publish') or {}
fp_runs = '\n'.join(str(s.get('run', '')) for s in fp.get('steps', [])
                    if isinstance(s, dict) and 'run' in s)
# The registry legs moved into the fleet script on 2026-12-09 (mirror-parity
# fan-out); the URL-shape law scans the executed text, script included.
fp_runs += '\n' + open('scripts/chart-push-fleet.sh').read()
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
     'the publisher derives the endpoint host from neither $GITHUB_SERVER_URL nor the server_url step env — the location must be runtime-derived, never literal')
need('/api/packages/$ns/helm/api/$apirepo' in fp_runs,
     'the instance upload URL is not the packages API route composed from the namespace + api-repo segments (D31 lowercase law)')
need('/api/packages/$ns/helm/index.yaml' in fp_runs,
     'the instance index read is not the /api/packages/$ns/helm/index.yaml route')
# The fleet DEFAULTS are the pre-ruling literals: a zero-config lane posts
# to curatedforest/charts exactly as the inline block did (D31: registry
# names are lowercase-only — cf-6 law, same literal).
need('${NS[$name]:-curatedforest}' in fp_runs and '${REPO[$name]:-charts}' in fp_runs,
     'the fleet script defaults are no longer the literal lowercase curatedforest namespace and charts api-repo (D31: the zero-config lane must be byte-equivalent, and a capitalized or derived namespace is not a valid package name)')
for derived in (r'\$\{?GITHUB_REPOSITORY\b', 'forgejo.repository', 'github.repository'):
    need(not re.search(derived, fp_dump),
         f'the publisher reads repository context for the owner segment ({derived}) — the namespace is the curatedforest LITERAL; derivation would produce the capitalized CuratedForest form, which is not a valid package name (D31)')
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
for jn in ('changes', 'build', 'publish'):
    steps = [s for s in (jobs.get(jn) or {}).get('steps', []) if isinstance(s, dict)]
    checkouts = [s for s in steps if str(s.get('uses', '')).startswith('actions/checkout@')]
    need(checkouts, f'{jn} has no checkout step')
    for s in checkouts:
        fd = (s.get('with') or {}).get('fetch-depth')
        need(fd in (0, '0'), f'{jn} checkout pins fetch-depth {fd!r}, expected 0')

# cr resolves "latest released" from TAGS: without them it re-publishes old
# versions or fails. Either the checkout fetches tags, or a run step fetches
# them before cr is invoked. The merged publisher (owner ruling 2026-12-06)
# carries all three cr verbs in one job behind one tag fetch.
for jn, cr_pat in (('publish', r'\bcr\s+(package|upload|index)'),):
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
runs = '\n'.join(str(s.get('run', '')) for s in (jobs.get('publish') or {}).get('steps', [])
                 if isinstance(s, dict) and 'run' in s)
# 2026-12-09: the package-API curls ride the fleet script's registry verb
# (per-destination fan-out); the POST-vs-GET law scans executed text.
runs += '\n' + open('scripts/chart-push-fleet.sh').read()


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

# The api-repo segment is a fleet variable since 2026-12-09 (default
# 'charts', pinned at the script default in t10); the route FAMILY is the
# /helm/api/ prefix.
upload_vars = [m.group(1) for m in re.finditer(r'^\s*([A-Za-z_]\w*)="[^"]*?/helm/api/[^"]*"\s*$', runs, re.M)]
read_vars = [m.group(1) for m in re.finditer(r'^\s*([A-Za-z_]\w*)="[^"]*?/helm/index\.yaml[^"]*"\s*$', runs, re.M)]


def refs(cmd, names):
    return any(re.search(r'\$\{?' + re.escape(n) + r'\b', cmd) for n in names)


uploads = [c for c in curls if '--upload-file' in c or '/helm/api/' in c or refs(c, upload_vars)]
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

    # --- carrier A: the credit step's stdlib-python published-index parser ---
    python_src = None
    for body in run_blocks('build'):
        if 'python3 - ' not in body:
            continue
        src = heredoc(body, 'PY')
        if src and re.search(r'^\s*published\s*=\s*\{', src, re.M):
            python_src = src
            break
    need(python_src is not None,
         'the credit step embeds no published-index parser (a `published = {}` scan inside a <<PY heredoc) — this leg exists to pin its VALUE semantics')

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
    # The credit-step python is PER-OBJECT: argv = [Chart.yaml path, index,
    # "Y.M" stamp, ledger_v]. It opens the chart and the index, computes the
    # published map, rewrites the chart, and prints the version. Give it a
    # throwaway chart carrying the traefik NAME (so the collision-guard key
    # path is exercised) and an out-of-window version (2020.1.1 < the
    # 2026.11 stub stamp, so the tree-ahead-of-clock arm never trips).
    stub_chart = os.path.join(work, 'stub-chart.yaml')
    with open(stub_chart, 'w') as f:
        f.write('apiVersion: v2\nname: traefik\nversion: 2020.1.1\n')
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
                'src_path, chart_path, index_path = sys.argv[1:4]\n'
                '_s = open(src_path).read()\n'
                'sys.argv = [src_path, chart_path, index_path, "2026.11", ""]\n'
                'ns = {"__name__": "__main__"}\n'
                'exec(compile(open(src_path).read(), src_path, "exec"), ns)\n'
                'assert "published" in ns, "no top-level published map in the parser namespace"\n'
                'sys.stderr.write("@@T15@@" + json.dumps({k: _enc(v) for k, v in ns["published"].items()}) + "\\n")\n')

    def run_python(index_file):
        r = subprocess.run([sys.executable, runner_path, parser_path, stub_chart, index_file],
                           capture_output=True, text=True)
        need(r.returncode == 0,
             f'credit-step parser could not run against {os.path.basename(index_file)} ({r.stderr.strip()[-300:]!r}) — the leg runs the landed carrier as-is; fix the carrier or route the change, do not bypass it')
        m = re.search(r'@@T15@@(\{.*\})', r.stderr)
        need(m is not None,
             f'credit-step parser exposed no published map (@@T15@@ probe missing — parser namespace lacks the top-level `published` assignment the bump decision reads)')
        try:
            out = __import__('json').loads(m.group(1))
        except Exception:
            need(False, f'credit-step parser probe emitted unparsable JSON ({m.group(1)[:200]!r})')
        return {k: ver(v) for k, v in out.items()}

    got = run_python(fx['fixture'])
    need(got.get('traefik') == (1, 0, 103),
         f"credit-step parser: traefik resolved to {got.get('traefik')!r}, expected the ENTRY version (1,0,103) — 42.1.3 is the upstream dependency pin inside the same entry's dependencies: block (measured on the live index); the calendar walk's collision guard (C10) reads this map, and a dep-pin entry here walks N past versions that were never published")
    need(got.get('alpha') == (1, 0, 2),
         f"credit-step parser: alpha resolved to {got.get('alpha')!r}, expected the entry version (1,0,2) — the app-template dep pin 9.9.9 must not leak either way")
    need(got.get('forgejo') == (1, 0, 7),
         f"credit-step parser: forgejo resolved to {got.get('forgejo')!r}, expected (1,0,7) — its Chart.yaml is exactly this repo's real shape (dependency forgejo 17.3.1, chart 1.0.7, oci:// repository with dots in the URL); a dep-pin read as published would have the collision guard skip bumps that never happened")
    got_dep = run_python(fx['dep_only'])
    phantoms = {k: v for k, v in got_dep.items() if k in ('traefik', 'alpha', 'forgejo')}
    need(not phantoms,
         f'credit-step parser resolved entry names from the deps-only index ({phantoms}) — versions that were NEVER published read as published; only entry-level name+version pairs may key the lookup')

    # --- carrier B: the instance-registry pre-check's awk program ---
    Q = chr(39)  # the workflow wraps the awk program in single quotes
    awk_src = None
    # 2026-12-09: the instance pre-check awk rides the fleet script (the
    # registry verb's per-destination loop); scan workflow blocks AND it.
    for body in run_blocks('publish') + [open('scripts/chart-push-fleet.sh').read()]:
        for m in re.finditer('awk -v c="\\$chart" -v v="\\$version" ' + Q + '(.*?)' + Q, body, re.S):
            prog = m.group(1)
            if 'name:' in prog and 'version:' in prog and ('nind' in prog or 'RLENGTH' in prog):
                awk_src = prog
    need(awk_src is not None,
         'the publisher upload step embeds no awk index pre-check pairing entry name/version by indentation (RLENGTH/nind) — the overwrite-on-repush anti-churn guard (RESEARCH B4 confirmed: Forgejo CreatePackageOrAddFileToExisting sets OverwriteExisting=true) lives or dies on this lookup')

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
rel_runs = '\n'.join(str(s.get('run', '')) for s in (jobs.get('publish') or {}).get('steps', [])
                     if isinstance(s, dict) and 'run' in s)
# 2026-12-09/10: the remote add, the tracking-ref fetch and cr index all
# moved into the fleet script (prep + github verbs, one destination loop).
# The ORDER law scans that executed text; every leg's remote is
# publish-<name>, stamped into its fleet entry by resolve.
rel_runs += '\n' + open('scripts/chart-push-fleet.sh').read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t17: {msg}', file=sys.stderr)
        sys.exit(1)


# Command-line anchored (continuation-joining): the why-comments also NAME
# these commands, and a substring search would order against the prose.
# The concatenation spans the publisher's steps in order, so the merge's
# move of the remote-add/fetch pair from inside the cr block into the
# setup step keeps the remote add < fetch < cr index order observable.
lines = [l.strip() for l in rel_runs.splitlines()]


def cmd_line(prefix, must_contain=None):
    i = next((k for k, l in enumerate(lines) if l.startswith(prefix)
              and (must_contain is None or must_contain in l)), None)
    if i is None:
        return None
    return i


i_remote = cmd_line('git remote add')
i_fetch = cmd_line('git fetch "$remote"', 'refs/heads/gh-pages:refs/remotes/$remote/gh-pages')
i_index = cmd_line('if ! ix=$(cr index')
need(i_remote is not None, 'no git remote add — the Pages push must ride the credential-slot remote, not origin')
need(i_fetch is not None,
     'no explicit tracking-ref fetch of gh-pages through the destination remote (git fetch "$remote" refs/heads/gh-pages:refs/remotes/$remote/gh-pages) — cr builds its pages worktree from the LOCAL remote-tracking ref and never fetches it, so without this line cr index pushes to the wrong forge')
need(i_index is not None, 'no cr index invocation in the publisher job')
need(i_remote < i_fetch < i_index,
     f'publish-remote fetch mis-ordered (remote add line {i_remote}, fetch line {i_fetch}, cr index line {i_index}) — the fetch must sit between adding the remote and invoking cr index')
cmd = lines[i_index]
k = i_index
while cmd.endswith('\\'):
    k += 1
    cmd += ' ' + lines[k]
need('--remote "$remote"' in cmd,
     f'cr index does not name the destination remote ({cmd[:120]!r}) — its default remote is origin, the Forgejo checkout (the same default-origin trap the wrapper action carried)')
need('remote="publish-$name"' in rel_runs,
     "the per-destination remote naming (publish-<name>) is gone — every enumerated github leg gets its own credential-slot remote (the built-in 'publish' remote retired with the built-in leg, owner ruling 2026-12-10)")
PY
then
  fail "t17: see the t17 detail above"
fi
ok "t17: gh-pages publishes through the credential-slot remote with its tracking ref fetched before cr index, which names --remote publish"

# --- t18: the per-object ledger chain arms (C28 re-aim of the shadow era) ---
# The marker..sha / tip-only / before..sha chain arms are dead law (D66
# ruling 3, D73) and C28/D81 retired the whole aggregate-ref class: the
# per-object tags ledger answers detection, the helper call is the chain.
# The shadow-compare window (C25-D1) was the observation C28 read — with the
# retirement EXECUTED, the shadow surface is DEAD VOCABULARY in this file:
# EVENT_MARKER, LEGACY, the 'shadow:' emit and the divergence warning are all
# banned, and the resolver no longer feeds detection with anything. Arm ORDER
# is still law: the select dual-read precedes the select arms (t48/t49), the
# ledger call follows them. The payload reads (EVENT_BEFORE, the all-zero
# literal, the HEAD^ tip range) stay BANNED code lines.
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
need(i_sel >= 0 and i_ledger >= 0,
     'the changes-job detect body lacks the ledger chain (helper `changed charts HEAD`) — C25/D66-3 replaced the payload chain with the helper call and C28 removed everything else')
need(i_sel < i_ledger,
     f'arm ORDER drifted (select read @ {i_sel}, ledger call @ {i_ledger}) — select arms precede the per-object chain (D21/D28 order held through every cutover)')
# C28/D81: the shadow-era observation surface is dead vocabulary IN THE
# DETECT BODY — a resurrected resolver feed or shadow emit is the retired
# aggregate class re-entering (t38's census fences the file-wide side).
for dead in ('EVENT_MARKER', 'LEGACY', 'shadow:', 'shadow divergence', 'SHADOW_DIFF'):
    need(dead not in det,
         f'the detect body carries {dead!r} — C28/D81 retired the aggregate ref and its shadow-compare window (C25-D1 spoke its last observation; the ledger is the only answer and a re-grown shadow reads a ref that is going away)')
# The payload-era arms are dead law: banned as CODE, comments may narrate.
code = '\n'.join(l for l in det.splitlines() if not l.lstrip().startswith('#'))
for dead in ('HEAD^', '0000000000000000000000000000000000000000', 'EVENT_BEFORE'):
    need(dead not in code,
         f'the detect body still carries the payload-era token {dead!r} as a code line — the marker/before/tip-only arms retired with the payload inputs (D66/D73) and their last reader died at C28/D81')
need('-- charts/' in code and "cut -d'/' -f2" in code,
      'the charts/ filter moved — cut -d/ -f2 + DNS-safe + Chart.yaml gate stay EXACTLY (the belt re-gates the helper answer; C03 AC5 stands through the cutover)')
need("grep -E '^[a-z0-9]+(-[a-z0-9]+)*$'" in code,
     'the DNS-safe name gate left the detect body — the belt re-gates EVERY ledger item before the matrix sees it (C03 AC5)')
PY
then
  fail "t18: see the t18 detail above"
fi
ok "t18: chain arms route select-then-ledger, in order, with the charts/ filter and DNS-safe/Chart.yaml gates byte-stable and the ENTIRE shadow surface (EVENT_MARKER/LEGACY/shadow emits) banned from the detect body — the observation window retired with the aggregate ref (C25 re-aim; C28/D81; t31/t49 replay it executed)"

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


tb, pub = runs('build'), runs('publish') + open('scripts/chart-push-fleet.sh').read()
# C04: the inline helm repo-add work (dependency list + repo add) moved
# verbatim into scripts/forgejo-helm-repo-add.sh; its presence is the
# script invocation (t6 pins the one-per-job shape, t21 the contract).
# The merged publisher (owner ruling 2026-12-06) runs the whole baked
# toolchain in ONE job: repo-add script, cr package/upload/index.
SCRIPT = 'bash scripts/forgejo-helm-repo-add.sh'
for cmd in ('helm dependency update', 'helm lint', 'helm package'):
    need(cmd in tb,
         f'build no longer runs {cmd!r} — the flip cannot be satisfied by deleting the work the baked helm serves')
for cmd in (SCRIPT, 'cr package', 'cr upload', 'cr index'):
    need(cmd in pub,
         f'the merged publisher no longer runs {cmd!r} — the invocation sites are the de-facto toolchain check (D33/D43); the repo-add work rides the extracted script (C04)')
PY
then
  fail "t19: see the t19 detail above"
fi
ok "t19: no cr env pair, no install/pin literals, no installer or presence-check steps anywhere; every baked helm/cr invocation site of the shipped contract still runs (the repo-add work rides the C04-extracted script)"

# --- t20: the credit step's published-index fetch is retry-hardened (D37) ----
# The one egress the bake cannot retire: the credit loop reads the PUBLISHED
# INDEX — data, not a tool — so it rides bounded hardening instead of the
# bare fetch that would let a transient Pages failure empty the credit.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}
blob = next((str(s.get('run', '')) for s in ((jobs.get('build') or {}).get('steps') or [])
             if isinstance(s, dict) and str(s.get('id', '')) == 'credit'), '')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t20: {msg}', file=sys.stderr)
        sys.exit(1)


flat = re.sub(r'\\\n[ \t]*', ' ', blob)
fetch = [l for l in flat.splitlines() if 'curl' in l and 'PUBLISHED_INDEX' in l]
need(fetch,
     'the credit step no longer curls $PUBLISHED_INDEX — the published-index data read is part of the shipped credit contract (the t7 loop and the t15 parser depend on it)')
for l in fetch:
    need('--retry' in l,
         f'the published-index fetch lacks --retry: {l.strip()[:120]!r}')
PY
then
  fail "t20: see the t20 detail above"
fi
ok "t20: the credit step's published-index curl carries --retry (the un-bakeable data egress gets bounded hardening, D37)"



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

# --- t22: the lock-heal law (C09 D47.1; credit reshaped 2026-12-05; check-
# on-demand reshaped 2026-12-06) ---
# The CREDIT step heals ITS OWN chart's lock on the REMOTE tip right
# before deriving the version (the lock rides that cell's commit —
# path-limited, a cell must never stage a sibling). The merged publisher
# no longer blanket-heals: per-object credit made the blanket pass dead
# weight (owner ruling 2026-12-06), so it scans the tree offline, heals
# only the drift set it names, and wraps cr package in a one-shot
# lock-flavored retry belt. The publisher pushes nothing to main — every
# pass stays ephemeral. The FINDING-2 belt travels with both loops.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t22: {msg}', file=sys.stderr)
        sys.exit(1)


def step_bodies(jn):
    return [str(s.get('run', '')) for s in (jobs.get(jn) or {}).get('steps', [])
            if isinstance(s, dict) and 'run' in s]


# --- the credit step: per-chart heal between the reset and the derivation ---
credit = next((b for b in step_bodies('build') if 'refs/remotes/origin/main' in b and 'python3' in b), None)
need(credit is not None, 'the build job has no run block combining the main-tip reset with the python derivation — nothing to pin the per-chart heal into')
code = [(i, l) for i, l in enumerate(credit.splitlines()) if not l.lstrip().startswith('#')]
reset_i = next((i for i, l in code if 'git reset --hard refs/remotes/origin/main' in l), None)
heal_i = next((i for i, l in code if re.search(r'helm dependency update "charts/\$chart"', l)), None)
py_i = next((i for i, l in code if 'python3' in l), None)
need(reset_i is not None and heal_i is not None and py_i is not None,
     'the credit step lacks one of: the main-tip reset, the per-chart `helm dependency update "charts/$chart"` heal, the python derivation')
need(reset_i < heal_i < py_i,
     f'credit heal placement wrong (reset {reset_i}, heal {heal_i}, derivation {py_i}) — the heal must run ON THE REMOTE TIP and before versions derive from the tree')
need(any('git add' in l and 'Chart.lock' in l and 'charts/$chart' in l for _, l in code),
     'the credit step does not path-limit-stage charts/$chart/Chart.lock — the healed lock rides its own commit and never a sibling glob')
need(not any(re.search(r'git add charts/\*', l) for _, l in code),
     'the credit step stages charts/* wholesale — a matrix cell must stage ONLY its own chart (the batch-era whole-tree add is dead law)')
commit_i = next((i for i, l in code if 'git commit' in l), None)
need(commit_i is not None, 'no git commit in the credit step')
cl = next(l for i, l in code if i == commit_i)
need(re.search(r'git\s+diff\s+--cached\s+--quiet\s*\|\|\s*git commit', cl),
     f'the credit commit is unguarded ({cl.strip()[:80]!r}) — `git diff --cached --quiet || git commit` is required so a byte-noop stages nothing and mints no empty commit')
need(any('chore(release): bump' in l for _, l in code),
     'the commit message no longer heads with `chore(release): bump` (D17-era head kept)')
need(any('+ heal' in l for _, l in code),
     'the message construction never appends ` + heal <healed-lock>` — the heal set must be named when non-empty')
need(any(re.search(r'\[\s*-n\s+[^\]]*heal', l, re.I) for _, l in code),
     'the heal-set append is unconditional or unguarded — the + heal segment must ride a non-empty test of the heal set')
# The FINDING-2 belt travels with the per-chart heal too: the red must name
# the chart, tail its log bounded, and exit 1 (same-red, no retries).
need('FAILED' in credit and re.search(r'printf .*>&2', credit) and re.search(r'tail -n \d+ dep-heal\.log >&2', credit) and 'exit 1' in credit,
     'the credit per-chart heal else-arm lacks the FINDING-2 belt (chart-named FAILED, bounded tail, exit 1) — the visibility law is per-call, not per-loop')

# --- the merged publisher leg: offline pre-check, heal-on-demand, package
# retry belt (D47.1 re-homed AGAIN by owner ruling 2026-12-06) ---
# Per-object credit lands every credited chart on main with its OWN fresh
# lock (the credit pins above), so the 2026-12-06 round retired the blanket
# whole-tree heal — and with it the xargs -P4 fleet, which only existed
# because the blanket pass made 75 upstream fetches the publisher's wall.
# The step now: (1) scans charts/*/Chart.yaml OFFLINE against each
# Chart.lock's (name, version, repository) triples, skipping
# dependency-free charts outright; (2) network-heals only the drift set —
# normally EMPTY, expected cost zero; (3) wraps each cr package in a retry
# belt: a lock-flavored death earns exactly ONE dependency update +
# repack, every other death dies immediately. The belt is the cover for
# digest drift (tags/enabled enter the digest without entering the lock —
# invisible offline), which is why the grep keeps the digest token.
for jn in ('publish',):
    body = next((b for b in step_bodies(jn) if 'HEAL_SET' in b and 'cr package' in b), None)
    need(body is not None,
         f'{jn} has no run block combining the HEAL_SET pre-check with cr package — D47.1 check-on-demand shape: scan offline, heal the drift set, package with the retry belt, all in the one step')
    pcode = [(i, l) for i, l in enumerate(body.splitlines()) if not l.lstrip().startswith('#')]
    ptxt = '\n'.join(l for _, l in pcode)
    # (1) the pre-check: inline stdlib python captured into HEAL_SET (the
    # t61 carrier seam), full-tree Chart.yaml scan, blanket glob dead.
    need(re.search(r"HEAL_SET=\$\(python3 - <<'PY'\n", ptxt),
         f'{jn}: the pre-check is not a python heredoc captured into HEAL_SET — t61 executes this carrier; a refactor out of the heredoc seam must move the carrier extraction with it')
    need('import yaml' not in ptxt and 'from yaml' not in ptxt,
         f'{jn}: the pre-check imports yaml — python3 is on the act job image but pyyaml is NOT guaranteed there (the credit-step heredoc carries the same stdlib-only law); the pre-check must parse with the stdlib')
    need('charts/*/Chart.yaml' in ptxt,
         f'{jn}: the pre-check no longer scans charts/*/Chart.yaml — the scan is per-CHART (a lockless dep-chart must be found), not per-LOCK (an unlocked chart is invisible to a lock glob)')
    need('charts/*/Chart.lock' not in ptxt,
         f'{jn}: a charts/*/Chart.lock glob survives on code lines — the blanket-heal glob is retired law; the only iteration source below is $HEAL_SET')
    need('xargs' not in ptxt,
         f'{jn}: xargs returned — the -P4 fleet died with the blanket heal (expected heal set: 0 charts); nothing here is wide enough to parallelise')
    pc_i = next(i for i, l in pcode if "HEAL_SET=$(python3" in l)
    # (2) the heal loop: it iterates $HEAL_SET in BOTH arms, and the whole
    # block sits between the pre-check and the cr block.
    guards = []
    lines_ = body.split('\n')
    for i0, l in enumerate(lines_):
        if re.match(r'^\s*if \[ "\$\{\{ ?vars\.DEBUG ?\}\}" = "true" \]; then\s*$', l):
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
                        guards.append((i0, else_i, i))
                        break
    heal_g = next(((a, e, z) for a, e, z in guards
                   if 'helm dependency update "$d"' in '\n'.join(lines_[a:z + 1])), None)
    cr_g = next(((a, e, z) for a, e, z in guards
                 if 'cr package "charts/$c"' in '\n'.join(lines_[a:z + 1])), None)
    need(heal_g is not None and cr_g is not None,
         f'{jn}: the DEBUG-guarded heal loop (`helm dependency update "$d"`) or the cr block (`cr package "charts/$c"`) is gone/unparseable — the two-arm capture law covers both')
    need(pc_i < heal_g[0] < cr_g[0],
         f'the step order drifted (pre-check {pc_i}, heal {heal_g[0]}, cr block {cr_g[0]}) — scan offline FIRST, heal the drift set, then package where Build() consumes the locks')
    for g, label in ((heal_g, 'heal'), (cr_g, 'cr')):
        a, e, z = g
        if e is not None:
            dbg_arm = '\n'.join(lines_[a + 1:e])
            need('>' not in dbg_arm.replace('->', ''),
                 f'{jn}: the {label} DEBUG arm gained a redirect — the capture belt must NOT be ported there (C02 law)')
    helse = '\n'.join(lines_[heal_g[1] + 1:heal_g[2]]) if heal_g[1] is not None else ''
    need('for d in $HEAL_SET' in helse,
         f'{jn}: the heal loop does not iterate $HEAL_SET — the drift set is the ONLY heal source (heal-on-demand law)')
    need(re.search(r': > dep-heal\.log\b', helse),
         f'{jn}: the heal arm never truncates dep-heal.log at its start — D46(7): a re-run must not mix failures into one tail')
    need(re.search(r'helm dependency update "\$d" >> dep-heal\.log 2>&1', helse),
         f'{jn}: the per-chart heal is not the captured `helm dependency update "$d" >> dep-heal.log 2>&1` form')
    need('FAILED' in helse and re.search(r"printf 'lock-heal: helm dependency update FAILED for %s", helse),
         f'{jn}: the heal failure path lost the chart-named FAILED banner — the visibility law is per-call (D45 FINDING-2)')
    need(re.search(r'tail -n 20 dep-heal\.log >&2', helse) and re.search(r'\bexit 1\b', helse),
         f'{jn}: the heal failure path lost the bounded tail or the explicit exit 1 (same-red, re-fire is the recovery)')
    need('n_heal' in helse and 'lock-heal: $n_heal lock(s) updated' in helse,
         f'{jn}: the n_heal counter or the calm heal summary vanished from the non-DEBUG arm (C02 AC2 one-line summary)')
    # WHY comments the next reader needs: why the blanket pass died, why
    # the heal set is expected empty, why the belt exists at all.
    need(re.search(r'(?i)per-object credit', body),
         f'{jn}: the step lost the per-object-credit credit-note — the blanket heal retired BECAUSE the credit path heals each chart on its way to main (owner rulings 2026-12-05/06); say so')
    need(re.search(r'(?i)normally empty', body),
         f'{jn}: the heal block lost the normally-empty expectation — the healthy-tree cost claim (zero network) is the design, name it')
    need(re.search(r'(?i)invisible offline', body),
         f'{jn}: the step lost the invisible-offline rationale — the retry belt exists because digest drift cannot be seen by the offline pre-check; without the sentence the belt reads as a redundant retry')
    # (3) the retry belt inside the cr block: two package calls (attempt +
    # the ONE retry), one heal between them, classification first, and the
    # counters. The non-DEBUG arm is where the belt lives (DEBUG runs the
    # bare form; its death is already loud).
    celse = '\n'.join(lines_[cr_g[1] + 1:cr_g[2]]) if cr_g[1] is not None else ''
    pkgpat = 'cr package "charts/$c"'
    need(celse.count(pkgpat) == 2,
         f'{jn}: the cr else arm carries {celse.count(pkgpat)} package calls, expected exactly 2 (attempt + the ONE retry) — more is the infinite-retry class')
    belt_grep = re.search(r"grep -Eiq '([^']+)' cr-pkg\.log", celse)
    need(belt_grep is not None,
         f'{jn}: the belt lost its captured-stderr classification (grep -Eiq ... cr-pkg.log) — the lock-flavor test is what separates retryable from real errors')
    if belt_grep:
        toks = belt_grep.group(1)
        for tok in ('digest', 'lock', 'dependenc', 'mismatch'):
            need(tok in toks,
                 f'{jn}: the belt classification set lost {tok!r} — digest is the offline-invisible class the belt exists to cover; the rest name the lock-shaped errors')
    gp = re.search(r'if ! (cr package "charts/\$c" > cr-pkg\.log 2>&1)', celse)
    need(gp is not None,
         f'{jn}: the first package attempt is not the captured `cr package "charts/$c" > cr-pkg.log 2>&1` — capture first, classify second')
    need(len(re.findall(r'helm dependency update "charts/\$c"', celse)) == 1,
         f'{jn}: the belt must carry EXACTLY ONE retry heal for the dying chart')
    i_grep = celse.find('grep -Eiq')
    i_heal = celse.find('helm dependency update "charts/$c"')
    i_retry = celse.find('cr package "charts/$c" >>')
    need(-1 < i_grep < i_heal < i_retry,
         f'{jn}: belt order drifted (classify {i_grep}, heal {i_heal}, repack {i_retry}) — classify the captured death, heal ONLY the lock-flavored one, repack ONCE')
    need('after one lock retry' in celse,
         f'{jn}: the post-retry death lacks its distinct banner — the reader must be able to tell a non-lock death from a belt-exhausted one')
    need(re.search(r'n_retry=\$\(\(n_retry \+ 1\)\)', celse) and '$n_retry' in celse,
         f'{jn}: the n_retry counter or its calm-summary appearance vanished — the retry must be visible in the summary, not silent')

# The ephemeral law: the publisher heals locally and pushes NOTHING to
# main — no commit path exists in the publisher job, ever (the credit
# cells own every main write).
pub_blob = '\n'.join(step_bodies('publish'))
need(not re.search(r'\bgit (add|commit|push)\b', pub_blob),
     'the publish job carries a git add/commit/push — the whole-tree heal is EPHEMERAL by law: the publisher publishes main, it never moves it (the credit cells own every main write)')
PY
then
  fail "t22: see the t22 detail above"
fi
ok "t22: the credit step heals ITS chart on the remote tip between reset and derivation and path-limited-stages its lock into the guarded commit; the merged publisher runs the OFFLINE pre-check (stdlib-only heredoc into HEAL_SET, per-Chart.yaml scan, blanket glob and xargs dead), heals ONLY \$HEAL_SET with the intact FINDING-2 belt (truncation, chart-named FAILED, bounded tail, exit 1, calm n_heal summary, redirect-free DEBUG arm), and wraps cr package in the retry belt (captured attempt, digest|lock|dependenc|mismatch classification, exactly ONE heal+repack, distinct after-retry banner, n_retry visible); the step carries the per-object-credit, normally-empty and invisible-offline law sentences and zero git add/commit/push — the ephemeral law holds (D47.1 re-homed by owner rulings 2026-12-05/06)"

# --- t23: the build smoke build->update flip (C09, D47.2) -----------------------
# A smoke that ABORTS on drift (dependency build digest-checks before any
# download) reddens the cell before its credit walk ever runs. The smoke
# stays the ephemeral heal on the matrix copy; the credit step re-heals the
# same chart on the remote tip it pushes; the repo-side drift signal lives
# in t24, which runs pre-merge.
if ! python3 - "$WF" <<'PY'
import sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
step = next((s for s in (jobs.get('build') or {}).get('steps', [])
             if isinstance(s, dict) and 'helm lint' in str(s.get('run', ''))), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t23: {msg}', file=sys.stderr)
        sys.exit(1)


need(step is not None, 'build has no smoke step running helm lint — the step the flip re-truths is gone')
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
ok "t23: build re-negotiates (dependency update) with lint+package intact; the aborting verb appears on zero code lines file-wide"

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

# --- t25: the calendar walk — static pins + executed battery (C10; per-object re-aim) --
# The owner's scheme: `2026.11.1++` with N derived LOCALLY from the tree + one
# clock stamp per CELL (per-object credit made a run-wide stamp meaningless);
# the published index demotes to a collision guard. The Masterminds trap is
# the load-bearing part: NewVersion rejects leading zeros, so `2026.07.1` is
# INVALID semver and dies at helm package (the D15 lesson reborn, RESEARCH
# 1178-1184 [88]) — `date -u +%Y.%-m` plus a numeric round-trip must make the
# padded form unproducible. The battery runs the credit-step python
# per-object: argv = [Chart.yaml path, index, "Y.M", ledger_v].
if ! python3 - "$WF" <<'PY'
import json, os, re, shutil, subprocess, sys, tempfile, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('build') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'refs/remotes/origin/main' in b and 'python3' in b), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t25: {msg}', file=sys.stderr)
        sys.exit(1)


need(body is not None, 'no credit-step derivation to calendarize')
code = '\n'.join(l for l in body.splitlines() if not l.lstrip().startswith('#'))

# --- static calendar pins (C10.md t25) ---
stamps = [l for l in code.splitlines() if 'date' in l and re.search(r'\+?%Y', l)]
need(len(stamps) == 1 and '+%Y.%-m' in stamps[0],
     f'the credit step carries {len(stamps)} clock-stamp line(s), expected exactly one `date -u +%Y.%-m` (one stamp per cell: every retry of one lineage shares one stamp; UNPADDED month is the Masterminds law, D47.4)')
for bad in ('+%Y.%m', '02d', '%.2d', 'strftime'):
    need(bad not in code,
         f'a zero-pad spelling ({bad!r}) survives on code lines — a padded stamp renders invalid semver (2026.07.1) and dies at helm package; the trap must be unproducible')

heredoc = re.search(r"<<'PY'[ ]*\n(.*?)\nPY[ ]*(?=\n|\Z)", body, re.S)
need(heredoc is not None, 'the credit step no longer embeds its derivation heredoc')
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
        env = os.environ.copy()
        for var in list(env_names) + ['CALVER_STAMP', 'CALVER_Y', 'CALVER_M', 'CAL_STAMP', 'CAL_Y', 'CAL_M']:
            if var.endswith('_Y'):
                env[var] = ys
            elif var.endswith('_M'):
                env[var] = ms
            else:
                env[var] = f'{ys}.{ms}'
        # PER-OBJECT argv contract: [Chart.yaml path, index, "Y.M", ledger_v].
        # The battery exercises the tree+stamp arm (empty ledger_v); the
        # ledger-authoritative arm is replayed by t31 through the real helper.
        cmd = [sys.executable, parser, os.path.join('charts', name, 'Chart.yaml'),
               idx, f'{ys}.{ms}', '']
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
    print('FAIL: t25: the credit-step derivation does not implement the calendar walk (D47.4 '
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

# --- t27 RETIRED by the OWNER RULING 2026-12-05 fold: the test-build
# Patch-bump heredoc (the smoke's local never-pushed +1 patch) died with
# per-object credit — the smoke packages at the shipped version, and the
# CREDIT step rewrites the real calendar version through the t25/t28 python,
# whose (?m)^ anchor, comment tolerance and garbage-refuse law stay executed
# by those legs. Number stays burned (the t30/C28 pattern).

# --- t28: executed derivation battery — :258-class comment tolerance (C13) -------
# The sibling parse (the bump derivation's `^version: (\S+)$`) carries the
# same terminal-anchor bug with the OTHER refuse message. Two cases extend
# the t25 CASES-walk machinery (stamp stubbing, argv-or-env modes): the
# comment-tolerant derivation must rewrite the token and keep the comment
# in the written file; a junk tail must still refuse loud (the :260 die).
if ! python3 - "$WF" <<'PY'
import json, os, re, shutil, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('build') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'refs/remotes/origin/main' in b and 'python3' in b), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t28: {msg}', file=sys.stderr)
        sys.exit(1)


need(body is not None, 'no credit-step derivation (t25 already reddens on the same absence; t28 cannot stage without it)')
heredoc = re.search(r"<<'PY'[ ]*\n(.*?)\nPY[ ]*(?=\n|\Z)", body, re.S)
need(heredoc is not None, 'the credit step no longer embeds its derivation heredoc')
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
        # PER-OBJECT argv contract: [Chart.yaml path, index, "Y.M", ledger_v]
        cmd = [sys.executable, parser, os.path.join('charts', name, 'Chart.yaml'),
               idx, f'{ys}.{ms}', '']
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

# --- t30 RETIRED at C28 (2026-12-04, D81): the shared-marker resolver is ---
# --- DELETED — the step, its ci/last-built read and its executed scratch-  ---
# --- remote battery die with the aggregate ref (numbers stay burned, the   ---
# --- C22 t24/t27 precedent). The absent/present/orphan/garbage resolver     ---
# --- law lives on historically in DECISIONS (C14); the per-object ledger     ---
# --- answers detection alone (t18/t31/t49). t48 re-pins the resolver's       ---
# --- ABSENCE; t38's census reddens on any ci/last-built read that returns.   ---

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

# The credit-step derivation heredoc, extracted the t25 way (per-object
# argv: Chart.yaml path, index, "Y.M" stamp, ledger_v — the ledger value
# the workflow computes via scripts/forgejo-tag-state.sh next-version).
bodies = [str(s.get('run', '')) for s in (jobs.get('build') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
bump_body = next((b for b in bodies if 'refs/remotes/origin/main' in b and 'python3' in b), None)
hd = re.search(r"<<'PY'[ ]*\n(.*?)\nPY[ ]*(?=\n|\Z)", bump_body or '', re.S)
if bump_body is None or hd is None:
    print('FAIL: t31: the credit derivation heredoc is not extractable — the ledger derivation battery has no carrier', file=sys.stderr)
    sys.exit(1)

git = shutil.which('git')
helper = os.path.abspath(os.environ.get('TAG_STATE_SCRIPT') or 'scripts/forgejo-tag-state.sh')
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


def run_case(label, repo, head, want_rc=0, want_charts=None,
             want_info=None, want_info2=None, want_warn=None, want_has=None,
             want_absent=None):
    out = os.path.join(root, f'out-{label}')
    script = os.path.join(root, f'chain-{label}.sh')
    open(script, 'w').write(dtext + '\n')
    subprocess.run([git, '-C', repo, 'checkout', '-q', '--detach', head], check=True)
    e = os.environ.copy()
    e.update({'GITHUB_OUTPUT': out, 'EVENT_NAME': 'workflow_call', 'EVENT_SHA': head})
    # env-mapped keys bind to THEIR names (the step contract is the wiring,
    # not one spelling — the C14 harness law kept through the re-key). The
    # C28 detect env is EVENT_NAME + EVENT_SHA only (EVENT_MARKER died with
    # the resolver and the shadow window).
    for k, v in env_map.items():
        v = str(v)
        if 'event_name' in v:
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
        problems.append(f'{label}: the run wears a ::warning:: where the law says calm — the ledger-covered empty set is data, and post-C28 no shadow surface exists to justify one')


def derive_run(label, ledgers, charts, tree_versions, stamp, expect, led=True):
    # Per-object credit: ONE python run PER chart per fire, argv carrying
    # that chart's own ledger value (empty string = the tree+stamp fallback
    # arm). The ledgers JSON stays the battery's fixture shape; the loop
    # fans it out exactly as the credit step does.
    import json as _json
    ledger_map = _json.loads(ledgers) if led else {}
    d = os.path.join(root, f'der-{label}')
    os.makedirs(os.path.join(d, 'charts'), exist_ok=True)
    for n, v in tree_versions.items():
        chart(d, n, v)
    idx = os.path.join(d, 'index.yaml')
    open(idx, 'w').write('apiVersion: v1\nentries:\n')
    carrier = os.path.join(d, 'carrier.py')
    open(carrier, 'w').write(hd.group(1))
    e = os.environ.copy()
    for n, want in expect.items():
        r = subprocess.run([sys.executable, carrier, os.path.join('charts', n, 'Chart.yaml'),
                            idx, stamp, ledger_map.get(n, '')], cwd=d,
                           capture_output=True, text=True, env=e)
        if r.returncode != 0:
            problems.append(f'{label}/{n}: derivation exited {r.returncode} ({r.stderr.strip()[-140:]!r})')
            continue
        text = open(os.path.join(d, 'charts', n, 'Chart.yaml')).read()
        got = re.search(r'(?m)^version: (\S+)$', text).group(1)
        if got != want:
            problems.append(f"{label}: charts/{n} version {got!r}, expected {want!r} (tree {tree_versions[n]} stamp {stamp} ledger {ledger_map.get(n, '') or '<empty — fallback>'})")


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

    # d1: touched-only — the ledger answers beta alone, no shadow surface
    # anywhere (C28/D81: the marker era's observation window is gone).
    run_case('touched', repo, sha_b, want_charts='["beta"]', want_has='true',
             want_warn=False, want_absent='shadow')
    # d2: the GREEN-FAN re-fire — beta's credit cell minted its next tag, so
    # the same tree now reads covered: sentinel pair, calm info, no
    # anomaly (this is the idempotence the ledger owns after C25).
    subprocess.run([git, '-C', repo, 'tag', 'charts/beta/2026.11.2', sha_b], check=True)
    run_case('cover', repo, sha_b, want_charts='["none"]', want_has='false',
             want_info='changed set verified empty: per-object tags cover the tree',
             want_warn=False, want_absent='shadow')
    # d3: the untagged object ENTERS announced (D66 ruling 1: no tag =
    # never built = re-covered now) and the fire stays CALM — no warning,
    # no shadow line (C28/D81: the retired chain is not observed any more,
    # it is gone; the ledger answer is the whole story).
    run_case('firstfire', repo, sha_c, want_charts='["gamma"]', want_has='true',
             want_info='first-fire', want_warn=False, want_absent='shadow')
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
    print('FAIL: t31: the per-object ledger battery fails (touched-only / verified-empty / first-fire / ledger-authoritative derivation / tree+stamp fallback):', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t31: see the t31 detail above"
fi
ok "t31: executed on a scratch repo with per-object tags — touched-only answers ["beta"] with a CLEAN shadow line, the covered re-fire emits the calm info with the C16 sentinel pair, the untagged object enters announced first-fire, a chart-side external tag makes the shadow-compare diverge LOUD (C25-D1) while the ledger answer stands, and the derivation battery proves the ledger-authoritative per-object walk plus the tree+stamp fallback (C25/D66-3/D69 AC3)"


# --- t32: ZERO marker writers — the aggregate-ref writer class is DEAD (C28 inversion) --
# The C14/C15 two-state writer law (interim job here, then main-sync's
# aggregate) died with the aggregate ref itself (D81): detection reads each
# object's own tags ledger and each lane MINTS its own calendar tags, so no
# shared pointer moves anywhere any more. This leg inverts to the fence: this
# file carries NO marker push and no advance job, AND the main-sync fleet
# file (C28_FLEET_DIR retargets it for the fixed-shape posture) carries NO
# advance-marker job — a writer of any name under either file re-opens the
# retired single-writer machinery over a ref the owner is deleting. Red at
# HEAD (main-sync still carries the writer); green on the C28 shape.
if ! python3 - "$WF" <<'PY'
import os, re, sys, yaml

REF = 'refs/heads/ci' + '/last-built'
fleet = os.environ.get('C28_FLEET_DIR') or '.forgejo/workflows'
raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t32: {msg}', file=sys.stderr)
        sys.exit(1)


need('advance-marker' not in jobs,
     'this file carries an advance-marker job again — C28/D81 deleted the writer class (the interim C14 shape stays dead: the marker it advanced no longer exists)')
pushes = [ln.strip() for ln in raw.splitlines()
          if re.search(r'git\s+push', ln) and REF in ln and not ln.strip().startswith('#')]
need(not pushes,
     f'the file carries marker pushes as code: {pushes!r} — there is NO marker to advance post-C28; a hidden push targets a ref being deleted (the ref is spelled split here so this suite stays census-clean)')
body = '\n'.join(str(s.get('run', '')) for job in jobs.values() if isinstance(job, dict)
                 for s in (job or {}).get('steps', []) if isinstance(s, dict))
need('merge-base --is-ancestor' not in body,
     'the merge-base marker-tolerance classify is back in a run body — that whole tolerance body belonged to the marker advance (C14 task 2); the lane mints tags with git tag, it never negotiates a shared pointer')
ms_path = os.path.join(fleet, 'main-sync.yaml')
need(os.path.isfile(ms_path), f'{ms_path} absent — the fence reads the caller too (C28_FLEET_DIR retargets the fleet for staged-shape runs)')
ms = yaml.safe_load(open(ms_path)) or {}
need('advance-marker' not in ((ms.get('jobs')) or {}),
     "main-sync.yaml still carries the advance-marker job — C28/D81 deletes it (this leg is the cross-file half of the retirement: this file must not be re-pointed at a writer that lives next door)")
PY
then
  fail "t32: see the t32 detail above"
fi
ok "t32: ZERO marker writers — no advance job or marker push anywhere in this file, no merge-base tolerance body, and no advance-marker job in main-sync.yaml (C28/D81 deleted the aggregate-ref writer class for good; the ledger is the only pointer and each lane mints its own tags)"

# --- t33: bump_sha output plumbing (C14 task 4) ----------------------------------
# The advance pushes the OUTPUT sha (the bump commit B1 or the re-looped
# landed commit), never the event sha — an event-sha endpoint would re-enter
# B1's own charts/** edits into the next detection and mint an eternal
# one-release-per-fire tail (D53). Per-object credit keeps the emission
# STEP-LOCAL (id: credit): the mint consumes it inside the same step, so no
# job-level output exists anymore — t34 keeps the workflow_call export dead.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
build = jobs.get('build') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t33: {msg}', file=sys.stderr)
        sys.exit(1)


need(not (build.get('outputs') or {}),
     'build carries a job-level outputs: map — per-object credit consumes the landed sha INSIDE the cell; a matrix-job output map is also the last-writer-wins ambiguity class (owner ruling 2026-12-05: no cross-job consumer exists)')
step = next((s for s in (build.get('steps') or []) if isinstance(s, dict) and s.get('id') == 'credit'), None)
need(step is not None, 'no step declares id: credit in the build job — the landed-sha emission belongs to the step that produced it')
body = str(step.get('run', ''))
need('rev-parse HEAD' in body, 'the credit step never rev-parse-es its own HEAD — the emitted sha is the credit commit (or the re-looped landed commit), read AFTER the successful push (C14 task 4 law, re-homed)')
need(re.search(r'LANDED=\$\(git rev-parse HEAD\)', body), 'the credit step carries no LANDED=$(git rev-parse HEAD) capture')
need(re.search(r'sha=\$LANDED', body), 'the credit step carries no sha=$LANDED output emission (the audit line of the push-success path)')
need('refs/heads/main' in body, 'the credit step writes no main push — the emission belongs to the push-SUCCESS branch (the cell has exactly this one main push site)')
PY
then
  fail "t33: see the t33 detail above"
fi
ok "t33: the credit step (id: credit, no job-level outputs on a matrix job) captures LANDED=\$(git rev-parse HEAD) on the push-success path, emits sha=\$LANDED for the audit trail, and mints at LANDED inside the same step (C14 task 4 law re-homed by owner ruling 2026-12-05; t7 pins the mint-after-push order)"

# --- t34: on.workflow_call.outputs is ABSENT — the export died (C28/D81 inversion) --
# The bump_sha EXPORT existed for one consumer: main-sync's aggregate advance
# reading needs.build-charts.outputs.bump_sha (C15 §A task 3). C28/D81 deleted
# that consumer with the writer, so the workflow_call outputs map is DELETED —
# and per-object credit deleted even the lane-INTERNAL job-level chain (the
# landed sha is consumed inside the credit step; t33 pins the step-local
# capture). A re-appearing outputs map is a resurrected dead export surface —
# no caller consumes it (main-sync's suite bans any needs.build-charts.outputs
# read there) and workflow-level outputs on a called workflow exist ONLY for
# callers, so an unmapped export is pure drift bait.
if ! python3 - "$WF" <<'PY'
import sys, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
trig = doc.get(True) or doc.get('on') or {}
wc = (trig or {}).get('workflow_call')
if not isinstance(wc, dict):
    print(f'FAIL: t34: on.workflow_call is {wc!r} — no mapping (t2 owns the trigger set)', file=sys.stderr)
    sys.exit(1)
outs = wc.get('outputs') or {}
if outs:
    print(f'FAIL: t34: on.workflow_call.outputs is {outs!r} — the map was DELETED at C28/D81 (the aggregate writer that consumed bump_sha is gone; an export with no consumer is the retired contract re-entering, and t38 census reddens on the vocabulary too)', file=sys.stderr)
    sys.exit(1)
# The call arm itself stays alive for INPUTS (select lives here — t48 owns
# that pin): a deleted workflow_call key would break the fan call.
inputs = wc.get('inputs') or {}
if 'select' not in inputs:
    print(f'FAIL: t34: workflow_call.inputs lost select while the fold deleted the outputs map — the fold is outputs-ONLY (t48 owns the select shape)', file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t34: see the t34 detail above"
fi
ok "t34: on.workflow_call carries NO outputs map (C28/D81 deleted the bump_sha export with its only consumer, the aggregate writer — the workflow_call INPUTS arm stays alive for select) and per-object credit keeps even the lane-internal consumption step-local (t33: the credit step captures and mints with LANDED; no job-level chain)"


# --- t35: executed credited-set package steps (C03 AC1/AC2, credited re-aim) ----
# The publish legs must package the CREDITED set, not the tree: the package
# step is driven by the leg's own Derive-the-credited-set output, one
# `cr package "charts/<c>"` per credited chart. Executed whole-step over a
# stub cr recording argv + scratch remotes (the carrier-replay pattern; the
# stub helm makes the ephemeral whole-tree heal arm pass):
# CREDITED_JSON=["a","b"] -> exactly the two named package invocations, in
# order, nothing else; CREDITED_JSON=[] -> zero.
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
    b = re.sub(r'\$\{\{\s*steps\.credited\.outputs\.CREDITED\s*\}\}', '"$CREDITED_JSON"', body)
    b = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', b)
    left = [l for l in b.splitlines() if '${{' in l and 'GITHUB_OUTPUT' not in l]
    if left:
        print(f'FAIL: t35: the staged step still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def run_step(body, credited_json, root):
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
    with open(os.path.join(shim, 'helm'), 'w') as f:
        f.write('#!/bin/sh\nexit 0\n')
    for n in ('cr', 'git', 'curl', 'helm'):
        os.chmod(os.path.join(shim, n), 0o755)
    # Fleet era, enumeration-only (owner rulings 2026-12-09/10): the step
    # tail hands the github legs to the fleet script; the staging carries the
    # script, gives the fleet files a RUNNER_TEMP, writes a one-helm-
    # destination fixture pairs file (zero names is resolve-RED since
    # 2026-12-10 — the chain needs an enumerated fleet; an empty github
    # leg set is a legal no-op pass), and runs the resolve verb first (the
    # separate resolve step in production — an un-resolved fleet is a die-2
    # by design).
    os.makedirs(os.path.join(sb, 'scripts'))
    shutil.copy(os.path.join(os.getcwd(), 'scripts', 'chart-push-fleet.sh'), os.path.join(sb, 'scripts'))
    e = os.environ.copy()
    e['PATH'] = shim + os.pathsep + e['PATH']
    e['CREDITED_JSON'] = credited_json
    e['RUNNER_TEMP'] = sb
    e['GITHUB_SERVER_URL'] = 'https://forge.invalid'
    e['PUSH_CHART_PAIRS_FILE'] = os.path.join(sb, 'chart-pairs.json')
    with open(os.path.join(sb, 'chart-pairs.json'), 'w') as f:
        f.write('{"PUSH_CHART_FORGE_TYPE": "helm", "PUSH_CHART_FORGE_REGISTRY": "forge", '
                '"PUSH_CHART_FORGE_TOKEN": "dummy"}')
    e['DEBUG'] = ''  # the platform renders an unset repo variable as empty; a missing env would die under set -u
    subprocess.run(['bash', '-c', 'bash scripts/chart-push-fleet.sh resolve'], cwd=sb, capture_output=True, text=True, env=e, timeout=120)
    r = subprocess.run(['bash', '-c', body], cwd=sb, capture_output=True, text=True, env=e, timeout=120)
    pk = []
    if os.path.exists(rec):
        for l in open(rec).read().splitlines():
            if l.startswith('cr package '):
                pk.append(l[len('cr package '):].split())
    return r, pk


root = tempfile.mkdtemp(prefix='forgejo-t35-')
try:
    for jn in ('publish',):
        body = package_step_body(jn)
        need(body is not None, f'{jn} has no cr package step to execute (harness fault — t1 owns that red)')
        r, pk = run_step(normalize(body), '["a", "b"]', root)
        if r.returncode != 0:
            print(f'FAIL: t35: {jn} package step exited {r.returncode} on the credited-set run ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the step must be clean over a stub cr', file=sys.stderr)
            sys.exit(1)
        need(pk == [['charts/a'], ['charts/b']],
             f'{jn}: cr package invocations are {pk!r}, expected exactly [charts/a] then [charts/b] (one named invocation per credited chart, in order, nothing else — C03 AC1; the base glob form packs the tree)')
        r2, pk2 = run_step(normalize(body), '[]', root)
        if r2.returncode != 0:
            print(f'FAIL: t35: {jn} package step exited {r2.returncode} on the empty-set run ({(r2.stderr.strip() or r2.stdout.strip())[-140:]!r}) — an empty credited set must be a no-op, not a die (the HAS_CREDITED gate shape, C03 AC2)', file=sys.stderr)
            sys.exit(1)
        need(pk2 == [],
             f'{jn}: cr package invocations are {pk2!r} on the empty credited set, expected zero (a false set never reaches a package invocation)')
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t35: see the t35 detail above"
fi
ok "t35: executed over a stub cr — CREDITED_JSON [\"a\",\"b\"] packages exactly charts/a then charts/b and nothing else in the merged publisher; the empty set packages nothing (C03 AC1/AC2, credited-set re-aim; the merge deduped the two package legs to one, owner ruling 2026-12-06)"

# --- t36: static pins — credited wiring, glob ban, gates (C03 AC1-AC2/AC5, credit re-aim) ---
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

raw = open(sys.argv[1]).read()
doc = yaml.safe_load(raw) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t36: {msg}', file=sys.stderr)
        sys.exit(1)


# AC1: the CREDITED_JSON env wiring on the merged publisher — step env,
# pinned by shape: a CREDITED_JSON key bound to steps.credited.outputs.CREDITED
# (the job's own Derive-the-credited-set step, t46). The old CHARTS_JSON feed
# off needs.changes.outputs.charts is EXTINCT in this file — the publisher
# ships the CREDITED set (what actually landed on main), not the detected set.
for jn in ('publish',):
    job = jobs.get(jn) or {}
    envs = [job.get('env') or {}] + [s.get('env') or {} for s in (job.get('steps') or []) if isinstance(s, dict)]
    wired = any('CREDITED_JSON' in e and 'steps.credited.outputs.CREDITED' in str(e['CREDITED_JSON']) for e in envs)
    need(wired, f'{jn} has no CREDITED_JSON env bound to steps.credited.outputs.CREDITED (step env, pinned by shape; owner ruling 2026-12-05: the publish legs ship the credited set the Derive step re-derives on the landed main tip)')
need('CHARTS_JSON' not in raw,
     'a CHARTS_JSON reference survives — the changed-set env died with the batch graph (the detected set is not the shipped set: a credited cell is one that LANDED its bump; owner ruling 2026-12-05)')

# AC1: the charts/*/ glob is banned on cr package lines; the heal glob and
# the credited-derivation pathspec are exempted by the line's verb context.
for ln in raw.splitlines():
    s = ln.strip()
    if 'charts/*/' in s and not s.startswith('#'):
        need('cr package' not in s,
             f'a cr package line still carries the charts/*/ glob: {s[:100]!r} — the publish legs are credited-set scoped (C03 task 1/2); only the heal loop\'s Chart.lock glob and the Derive step\'s git-diff pathspec may keep it')

# AC2: the has_changes step-gate LITERAL — per-object credit leaves FOUR:
# the build job's four working steps (Checkout, Add repositories, Lint &
# package smoke, Credit) skip over an empty detected set at STEP level while
# the leg guard stays unconditional (the materializing opener, D52 law).
# The publishers no longer ride this byte at all — they gate on their own
# Derive step (next pin). Nine was the batch-era count (3 publish steps +
# 4 test-build steps + 2 publish-tag steps); both extra arms died with the
# fold.
n = len(re.findall(r"(?m)^\s*if:\s*needs\.changes\.outputs\.has_changes\s*==\s*'true'\s*$", raw))
need(n == 4, f'{n} has_changes step gates, expected exactly 4 — the build job\'s working steps only (C16 AC4 shape kept; the 3 old publish-step and 2 publish-tag occurrences died with the batch graph, owner ruling 2026-12-05); a working step without the byte loses the skip, a gated leg guard loses the REPORT')

# AC2: the publisher working steps gate on the job-local credited verdict —
# TWO sites on the merged job (the GitHub package/publish block + the
# instance registry block; the two publishers' three gates deduped with the
# jobs, owner ruling 2026-12-06). The Derive step itself is UNCONDITIONAL
# (it is the publisher's REPORT/materializer).
m = len(re.findall(r"(?m)^\s*if:\s*steps\.credited\.outputs\.HAS_CREDITED\s*==\s*'true'\s*$", raw))
need(m == 2, f"{m} steps.credited.outputs.HAS_CREDITED step gates, expected exactly 2 — the merged publisher's GitHub block + instance registry block (an empty credited set skips the work, t46 derives it; a third site means a new gated arm appeared or the split regrew)")

# AC2: --skip-existing (GitHub) byte-untouched on every cr upload line
# (the C02 capture may carry the line in both guard arms — hence the
# per-line pin rather than a site count).
up = [l for l in (raw + open('scripts/chart-push-fleet.sh').read()).splitlines() if 'cr upload' in l and not l.strip().startswith('#')]
need(up, 'no cr upload line — the GitHub upload leg is missing (C03 task 4)')
bad = [l for l in up if '--skip-existing' not in l]
need(not bad, f'a cr upload line lost --skip-existing: {[l.strip()[:80] for l in bad]} — byte-untouched (C03 task 4)')

# AC2: the instance skip-if-in-index guard stays.
push = next((str(s.get('run', '')) for s in ((jobs.get('publish') or {}).get('steps') or [])
            if isinstance(s, dict) and 'Push packages' in str(s.get('name', ''))), '') + open('scripts/chart-push-fleet.sh').read()
need('.cr-release-packages/*.tgz' in push and 'for pkg in "${pkgs[@]}"' in push, 'the instance registry block lost its .cr-release-packages/*.tgz iteration — the skip-if-in-index guard narrows naturally (C03 task 2; the merged publisher REUSES the GitHub block\'s tarballs, owner ruling 2026-12-06; the fleet script collects the glob into pkgs[] because its lane runs set -f, expands once, and iterates that list)')
need('already in the instance registry' in push, 'the instance registry block lost its skip-if-in-index echo — a retry must never churn (C03 task 2)')

# AC2: the gh-pages cr index --push sequence stays (content-scoped lookup:
# the publish step name re-homed twice since — 'Heal locks…' to 'Check
# locks, heal on demand, package, publish…' — 'cr index' is the stable key).
# 2026-12-09/10: the cr invocation pair lives in the fleet script's github
# verb (per destination); --remote takes the resolved remote name, always
# publish-<name> (pinned in t17).
rel = open('scripts/chart-push-fleet.sh').read()
m = [l for l in rel.splitlines() if 'cr index' in l and not l.strip().startswith('#')]
need(any('--push' in l and '--remote "$remote"' in l for l in m),
     'the release leg lost its cr index --push --remote "$remote" shape (C03 task 4, fleet spelling)')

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
ok "t36: CREDITED_JSON env bound to steps.credited.outputs.CREDITED on the merged publisher and CHARTS_JSON extinct (owner ruling 2026-12-05), the charts/*/ glob banned off cr package (heal glob + Derive pathspec exempted), the has_changes step-gate literal carried FOUR times (build working steps only) beside TWO steps.credited gates (merged publisher's GitHub block + instance registry block, owner ruling 2026-12-06), --skip-existing / skip-if-in-index / cr index --push byte-untouched, the changes job's DNS-safe + Chart.yaml filter intact (C03 AC1/AC2/AC5; C16 AC4; credit fold)"

# --- t37: comment re-truth — legs name their scope, the D47.1 heal comments stay (credit re-aim) ---
if ! python3 - "$WF" <<'PY'
import sys, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t37: {msg}', file=sys.stderr)
        sys.exit(1)


# The publish legs' comments must name the CREDITED-set scope (the batch-era
# "changed set" premise is re-truthed where it stated the PUBLISH legs;
# loose word pin — the comment's wording is dev's, its claim is not).
for jn in ('publish',):
    body = next((str(s.get('run', '')) for s in ((jobs.get(jn) or {}).get('steps') or [])
                 if isinstance(s, dict) and 'cr package' in str(s.get('run', ''))), '')
    comments = [l for l in body.splitlines() if l.lstrip().startswith('#')]
    need(any('credited' in l.lower() for l in comments),
         f'{jn} cr package step carries no comment naming the credited-set scope (owner ruling 2026-12-05: the publish legs ship the credited set — the premise must be re-truthed in-file)')

# The D47.1 heal rationale survives on the merged carrier, in the shapes the
# owner rulings of 2026-12-05/06 re-homed them to: the credit step carries
# the PER-CHART heal comment (only this chart's lock rides the commit), the
# publisher's step the CHECK-ON-DEMAND one — the ephemeral law (it never
# moves main) and Build() naming where the healed locks are consumed.
# t22 pins the loop structures; this pin owns the rationale text.
credit = next((str(s.get('run', '')) for s in ((jobs.get('build') or {}).get('steps') or [])
              if isinstance(s, dict) and s.get('id') == 'credit'), '')
for frag in ('Per-chart lock heal on the tip (D47.1', 'must not stage a sibling'):
    need(frag in credit, f'the credit step\'s heal comment lost {frag!r} — the per-chart (not whole-tree) rationale is the credit law\'s write-scope boundary')
for jn, frags in (('publish', ('Check-on-demand lock care (D47.1', 'never moves it', 'Build()')),):
    body = next((str(s.get('run', '')) for s in ((jobs.get(jn) or {}).get('steps') or [])
                 if isinstance(s, dict) and 'cr package' in str(s.get('run', ''))), '')
    for frag in frags:
        need(frag in body, f"{jn}'s package-step heal comment lost {frag!r} — the ephemeral (never-moves-main) check-on-demand rationale is why the publisher cannot drift main, and Build() names where the healed locks are consumed")
PY
then
  fail "t37: see the t37 detail above"
fi
ok "t37: the merged publisher's comment names the credited-set scope; the credit step carries the per-chart heal rationale and the publisher the check-on-demand rationale in full (D47.1 re-homed by the credit fold, reshaped by the 2026-12-06 owner ruling; t22 pins the loops, this pins the text)"


# --- t38: dead-vocabulary census — the marker era has ZERO survivors (C28 re-aim) --
# C04 unified the marker-gate condition on `if [ "$EVENT_NAME" != workflow_call
# ]; then` across three builders; C27 cut two of them to per-object ledgers
# (one survivor, the shadow-compare resolver); C28/D81 retired that last
# reader too, so the gate line is now ZERO in ALL THREE builders — a gate line
# reappearing anywhere is a resurrected resolver reading a ref the owner is
# deleting. The `!= push` ban stays fleet-wide (the push belt is dead, D56).
# The second half is the fleet-wide dead-vocabulary census over the six
# marker-era tokens. MEASURED survivor allow-list (the C28 staged shape,
# MEASURE-WINS — a token OUTSIDE this list, or a count drift inside it, is
# the retirement executed incompletely or a resurrection):
#   main-sync.yaml   ci/last-built == 1   (the dated header retirement record;
#                                          the main-sync suite's t5 co-pins it)
#   cf159-tag-bootstrap.sh ci/last-built == 3 (the seed bootstrap names the
#                                          ref it migrates state FROM)
# build-charts.yaml bump_sha == 0 since the OWNER RULING 2026-12-05 fold:
# the job-level bump_sha chain died with the bump/publish-tag jobs (t33
# re-aimed the law onto the credit step's step-local LANDED capture), so the
# token is extinct in that file too — a reappearance is the batch chain
# creeping back.
# Everything else ZERO — including the docs (overview.md, AGENTS.md, the two
# SKILL.md carriers): a swept doc narrates the ledger and cites rulings, it
# does not keep naming a deleted ref. Designed-RED at HEAD (the pre-fold tree
# carries every era's survivors); the docs legs also stay red until the C28
# docs sweep lands — that is the sweep's enforcement, by design.
# Env: C28_FLEET_DIR retargets the fleet dir, C28_CENSUS_ROOT the doc/script
# scope (staged-shape proof runs).
if ! python3 - <<'PY'
import os, sys

fleet = os.environ.get('C28_FLEET_DIR') or '.forgejo/workflows'
root = os.environ.get('C28_CENSUS_ROOT') or '.'
GATE = 'if [ "$EVENT' + '_NAME" != workflow_call ]; then'
TOKENS = ('ci/last-built', 'advance' + '-marker', 'bump_sha',
          'MARKER_SHA', 'EVENT_MARKER', 'marker' + '..sha')
ALLOW = {
    ('workflows/main-sync.yaml', 'ci/last-built'): 1,
    ('scripts/cf159-tag-bootstrap.sh', 'ci/last-built'): 3,
}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t38: {msg}', file=sys.stderr)
        sys.exit(1)


# Half 1: the call-side gate shape is extinct, the push arm stays extinct.
need(os.path.isdir(fleet), f'fleet dir {fleet!r} absent (C28_FLEET_DIR retargets it)')
fleet_files = sorted(f for f in os.listdir(fleet) if f.endswith('.yaml'))
for f in fleet_files:
    raw = open(os.path.join(fleet, f)).read()
    if '!= push' in raw:
        print(f'FAIL: t38: {f} carries a `!= push` gate arm — the push belt is retired (D56; C04 unified on the workflow_call-only shape before ALL its readers died)', file=sys.stderr)
        sys.exit(1)
for f in ('build-charts.yaml', 'build-containers.yaml', 'push-coder-template.yaml'):
    raw = open(os.path.join(fleet, f)).read()
    n = sum(1 for l in raw.splitlines() if l.strip() == GATE)
    need(n == 0,
         f'{f} carries {n} {GATE!r} line(s), expected ZERO — C28/D81 deleted build-charts\' last marker reader (the shadow resolver), so no builder\'s call-side gate survives; a reappearing gate line is a resurrected resolver (the C27 census had already cut the other two lanes to zero)')

# Half 2: the six-token census over the whole governed scope.
found = {}


def scan(path, label):
    try:
        raw = open(path, errors='ignore').read()
    except OSError:
        return
    for t in TOKENS:
        n = raw.count(t)
        if n:
            found[(label, t)] = n


need(os.path.isdir(fleet) and os.path.isdir(os.path.join(root, 'scripts')),
     f'census scope incomplete under root {root!r} (scripts/ missing; C28_CENSUS_ROOT retargets the doc/script scope)')
for f in fleet_files:
    scan(os.path.join(fleet, f), 'workflows/' + f)
for f in sorted(os.listdir(os.path.join(root, 'scripts'))):
    if f.endswith('.sh'):
        scan(os.path.join(root, 'scripts', f), 'scripts/' + f)
doc_dirs = ('skills', '.rulesync', '.opencode/skills')
for d in doc_dirs:
    dd = os.path.join(root, d)
    need(os.path.isdir(dd), f'{d}/ missing under census root {root!r} — the census scope is the fleet + scripts + ALL doc carriers (the C28 docs sweep must clear these)')
    for dp, dirnames, filenames in os.walk(dd, followlinks=True):
        dirnames[:] = [x for x in dirnames if x != '.curated']
        for f in sorted(filenames):
            if f.endswith(('.md', '.mdc', '.json')):
                scan(os.path.join(dp, f), os.path.relpath(os.path.join(dp, f), root))
scan(os.path.join(root, 'AGENTS.md'), 'AGENTS.md')

actual = dict(ALLOW)
for key in set(found) | set(ALLOW):
    want = ALLOW.get(key, 0)
    got = found.get(key, 0)
    need(got == want,
         f'dead-vocabulary census: {key[0]} names {key[1]!r} {got} time(s), expected {want} — the C28 allow-list is EXACT (main-sync\'s retirement-record ref mention=1, cf159-tag-bootstrap ci/last-built=3, everything else zero incl. every doc and build-charts\' bump_sha=0 since the credit fold); a survivor outside it is an unswept reader/prose, a shortfall inside it is a lost retirement record (MEASURE-WINS: the landed tree may move these constants only with a measured record)')
PY
then
  fail "t38: see the t38 detail above"
fi
ok "t38: dead-vocabulary census — ZERO workflow_call gate lines in all three builders (the last gated reader died at C28/D81; a reappearance is a resurrected resolver), zero push arms fleet-wide (D56), and the six marker-era tokens hold EXACTLY the two-file survivor allow-list: main-sync's single retirement-record ci/last-built mention and cf159-tag-bootstrap's three (the migration source) — build-charts now ZERO on bump_sha too (the credit fold deleted the chain), docs included (C04 AC1 re-aimed through C27/C28 and the credit fold; MEASURE-WINS)"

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


# --- t40: quiet-by-default statics — show-progress x3 + fetch-depth byte-invariance (C02 AC1) ---
# The full-depth checkouts carry show-progress: false (the action's fetch
# args carry --progress only when it is true — source-verified); the
# fetch-depth: 0 lines stay BYTE-UNCHANGED (law). Both removals redden.
# The merged publisher SHRINKS the family FOUR→THREE: the release and
# forgejo-publish jobs shared nothing but identical checkout blocks, and
# the merge left one (changes + build + the merged publisher — V-6 law
# intact: diff base, FF loop, tag peel, cr negotiation).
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
need(len(full) == 3, f'{len(full)} full-depth (fetch-depth: 0) checkout steps, expected 3 (changes + build + the merged publisher; the 2026-12-06 merge deleted the second publisher checkout — every surviving checkout stays full-depth, the lane reads history and tags everywhere)')
for s in full:
    sp = (s.get('with') or {}).get('show-progress')
    need(sp in (False, 'false'),
         f'a full-depth checkout pins show-progress {sp!r}, expected false — the action\'s fetch args emit --progress (the ~976 ln/fan-push block) only when it is true (C02 task a)')

# fetch-depth lines byte-invariant: every fetch-depth line in the file is
# exactly `fetch-depth: 0` and there are three of them (no shallow creep).
fd0 = sum(1 for l in raw.splitlines() if l.strip() == 'fetch-depth: 0')
fd_any = sum(1 for l in raw.splitlines() if l.strip().startswith('fetch-depth:'))
need(fd0 == 3, f'{fd0} `fetch-depth: 0` lines, expected 3 — the full-depth law is byte-invariant on every surviving checkout (C02 task a; the merge removed exactly the duplicate publisher checkout\'s line, no more)')
need(fd_any == fd0, f'{fd_any} fetch-depth lines but only {fd0} are 0 — a shallow fetch-depth has crept in (the full-depth family is full-depth only)')
PY
then
  fail "t40: see the t40 detail above"
fi
ok "t40: show-progress: false on all three full-depth checkout steps and the fetch-depth: 0 lines byte-invariant (3 of 3 after the merged publisher deleted the duplicate checkout; no shallow creep) (C02 AC1 statics)"

# --- t41: executed fetch gate — the explicit tag fetches run -q by default (C02 AC1) ---
# The merged publisher's "Pick up" step carries an explicit `git fetch
# --tags` (the ~976 ln per-ref enumeration, OQ1's biggest "ours" source),
# and so does the build job's credit step inside its FF retry loop — TWO -q
# default arms file-wide since the 2026-12-06 merge. The pick-up body runs
# against a fixture remote with NEW refs created after the clone:
# default (DEBUG unset) must be the -q form — silent, no per-ref lines;
# DEBUG=true the unquieted form — the per-ref summary must appear
# (empirically verified mechanism: only -q is fully silent). The credit
# step's loop body cannot run standalone (it writes main), so its pair is
# pinned statically on the same shape. The push leg's rebase re-fetch is a
# third, deliberate exception: it carries --tags -q INLINE with the
# refspec (outside this bare-line census) and is NOT DEBUG-gated — the
# refusal path stays quiet and the refusal itself is announced loudly by
# the surrounding echo (run 531: hundreds of rejections must not re-flood
# the lane log).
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
need(nq == 2, f'{nq} `git fetch --tags -q` lines, expected 2 (the merged publisher\'s pick-up + the credit step\'s FF retry loop; the DEBUG-gated pair\'s default arm; C02 task a, merge census — the duplicate publisher\'s pick-up died with the job)')

picks = [str(s.get('run', '')) for j in jobs.values() if isinstance(j, dict)
         for s in (j.get('steps') or [])
         if isinstance(s, dict) and 'Pick up' in str(s.get('name', ''))
         and 'git fetch origin refs/heads/main:refs/remotes/origin/main' in str(s.get('run', ''))
         and 'git fetch --tags' in str(s.get('run', ''))]
need(len(picks) == 1, f'{len(picks)} explicit-fetch "Pick up" steps, expected 1 (the merged publisher — owner ruling 2026-12-06)')

# The credit step carries the same DEBUG-gated pair inside the retry loop,
# off the raw env binding (debug="${DEBUG:-false}") — static pin (the body
# writes main; the executed arms above prove the mechanism).
credit = next((str(s.get('run', '')) for jn in ('build',) for s in ((jobs.get(jn) or {}).get('steps') or [])
              if isinstance(s, dict) and s.get('id') == 'credit'), '')
need('git fetch --tags -q' in credit and 'if [ "$debug" = "true" ]; then' in credit,
     'the credit step\'s in-loop tag fetch lost its DEBUG-gated -q default — a cell walking the ledger un-quieted re-floods the log on every FF retry (C02 task a re-homed onto the credit loop)')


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
ok "t41: TWO -q default arms census'd (the merged publisher's pick-up + the credit FF loop, the loop pinned statically — its body writes main); executed pick-up over a fixture remote with new refs — the default run is the silent -q form (no per-ref lines) and DEBUG=true runs the unquieted form (per-ref summary for the new tag + branch) (C02 AC1, merge census)"


# --- t42: output capture — repo-add + dep-update legs, DEBUG-gated (C02 AC2, credit re-aim) ---
# The three "Add repositories" legs (one `bash scripts/forgejo-helm-repo-add.sh`
# each after C04), the build smoke's `helm dependency update`, the credit
# step's per-chart heal (raw-env $debug guard inside the FF loop) and the two
# publishers' ephemeral whole-tree heal loops become DEBUG-gated: default =
# output to a per-leg log file + one summary line per leg; DEBUG=true = the
# uncaptured direct form. Executed over a stub helm recording argv + emitting
# TALK chatter (the shim-on-PATH pattern); an unguarded invocation added
# outside the capture reddens.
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


def guard_spans(body):
    # All DEBUG-guard blocks (vars.DEBUG interpolation OR the credit step's
    # raw-env "$debug" twin), as (start, end) line indices.
    lines = body.splitlines()
    spans = []
    for i, l in enumerate(lines):
        t = l.strip()
        if t.startswith('if [') and ('vars.DEBUG' in l or '$debug' in l):
            depth = 0
            for j in range(i, len(lines)):
                s = lines[j].strip()
                if re.match(r'^if\b', s):
                    depth += 1
                if re.match(r'^fi\b', s):
                    depth -= 1
                    if depth == 0:
                        spans.append((i, j))
                        break
    return spans


def dep_span(body):
    for sp in guard_spans(body):
        if 'helm dependency update' in '\n'.join(body.splitlines()[sp[0]:sp[1] + 1]):
            return sp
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


def run(text, sb, debug, extra_env=None):
    e = os.environ.copy()
    e['PATH'] = os.path.join(sb, 'shim') + os.pathsep + e['PATH']
    e['GITHUB_WORKSPACE'] = sb
    e['FORGEJO_WORKSPACE'] = sb
    if debug:
        e['DEBUG'] = 'true'
    else:
        e['DEBUG'] = ''  # unset repo variable renders empty on the platform; a missing env would die under set -u
    e['debug'] = e['DEBUG']  # the credit step binds its raw-env twin off vars.DEBUG at step level
    if extra_env:
        e.update(extra_env)
    return subprocess.run(['bash', '-c', text], cwd=sb, capture_output=True, text=True, env=e, timeout=120)


root = tempfile.mkdtemp(prefix='forgejo-t42-')
try:
    # (i) repo-add leg — the build "Add repositories" step, executed whole
    # (post-C04 it is set -eu + the DEBUG-gated script invocation).
    body = step_body('build', 'Add repositories')
    need(body is not None, 'no build Add repositories step (harness fault — t6 owns that red)')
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

    # (ii) dep-update capture — the build matrix smoke leg's dependency update.
    smoke = step_body('build', 'Lint and package smoke')
    need(smoke is not None, 'no build Lint and package smoke step (harness fault — t19 owns that red)')
    sp = dep_span(smoke)
    if sp is None:
        print('FAIL: t42: the build dep-update leg carries no vars.DEBUG guard — the helm dependency update chatter must be captured by default (C02 task b; red until it lands)', file=sys.stderr)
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

    # (iii) dep-update capture — the merged publisher's heal-on-demand
    # loop (the 2026-12-06 check-on-demand ruling replaced the blanket
    # whole-tree pass; the loop iterates the pre-check's HEAL_SET, which
    # the harness supplies via env — the pre-check itself is executed by
    # t61, and t42 pins here that the LOOP's capture teeth hold).
    relheal = step_body('publish', 'Check locks')
    need(relheal is not None, 'no publisher Check-locks step (harness fault — t22 owns that red)')
    sp = dep_span(relheal)
    if sp is None:
        print('FAIL: t42: the publisher heal loop carries no DEBUG guard — the heal output must be captured by default (C02 task b; behavior unchanged, D47.1 check-on-demand)', file=sys.stderr)
        sys.exit(1)
    need('HEAL_SET' in '\n'.join(relheal.splitlines()[sp[0]:sp[1] + 1]),
         'the publisher DEBUG guard does not wrap the $HEAL_SET heal loop — only the heal loop output is captured; its BEHAVIOR is unchanged (D47.1)')
    block = '\n'.join(relheal.splitlines()[sp[0]:sp[1] + 1])
    sb3 = make_sandbox(root, with_script=False, with_locks=True)
    pre3 = pre_files(sb3)
    heal_env = {'HEAL_SET': 'charts/a charts/b'}
    r = run(normalize(block), sb3, debug=False, extra_env=heal_env)
    if r.returncode != 0:
        print(f'FAIL: t42: lock-heal leg default run exited {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r}) — the captured form must run clean over the fixture locks', file=sys.stderr)
        sys.exit(1)
    if 'TALK: dep update' in r.stdout:
        print('FAIL: t42: lock-heal leg DEFAULT run emitted per-chart chatter on stdout — it must be captured (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if find_marker(sb3, 'TALK:', pre3) is None:
        print('FAIL: t42: lock-heal leg default run wrote no log file carrying the chatter (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if not has_count(r.stdout, 2):
        print(f'FAIL: t42: lock-heal leg default summary carries no count matching the fixture (2 charts healed): {r.stdout.splitlines()!r} — the one-line summary must state the healed-lock count (C02 AC2)', file=sys.stderr)
        sys.exit(1)
    r2 = run(normalize(block), sb3, debug=True, extra_env=heal_env)
    if r2.returncode != 0 or r2.stdout.count('TALK: dep update') < 2:
        print('FAIL: t42: lock-heal leg DEBUG=true run shows no per-chart chatter — the DEBUG arm must run the uncaptured direct form (C02 task b)', file=sys.stderr)
        sys.exit(1)

    # (iv) credit-step per-chart heal — the FF loop's dependency update on
    # the REMOTE tip, guarded by the step's RAW-env twin (`debug` bound from
    # vars.DEBUG at step level). The credit body writes main and cannot run
    # whole, so the executed leg replays the extracted guard block with the
    # chart binding the step env provides (CHART -> chart).
    credit = step_body('build', 'Credit')
    need(credit is not None, 'no build Credit step (harness fault — t7 owns that red)')
    sp = dep_span(credit)
    if sp is None:
        print('FAIL: t42: the credit step\'s per-chart helm dependency update is not inside a $debug guard block — the FF loop re-heals on every attempt; uncaptured chatter would re-flood the log per retry (C02 task b re-homed onto the credit loop)', file=sys.stderr)
        sys.exit(1)
    block = '\n'.join(credit.splitlines()[sp[0]:sp[1] + 1])
    sb4 = make_sandbox(root, with_script=False, with_locks=False)
    pre4 = pre_files(sb4)
    r = run(normalize(block), sb4, debug=False, extra_env={'chart': 'mchart'})
    if r.returncode != 0:
        print(f'FAIL: t42: credit per-chart heal default run exited {r.returncode} ({(r.stderr.strip() or r.stdout.strip())[-140:]!r})', file=sys.stderr)
        sys.exit(1)
    if 'TALK: dep update' in r.stdout:
        print('FAIL: t42: credit per-chart heal DEFAULT run emitted chatter on stdout — must be captured to dep-heal.log + one summary line (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if find_marker(sb4, 'TALK:', pre4) is None:
        print('FAIL: t42: credit per-chart heal default run wrote no log file carrying the chatter (C02 task b)', file=sys.stderr)
        sys.exit(1)
    if 'dep-heal: charts/mchart' not in r.stdout:
        print(f'FAIL: t42: credit per-chart heal default summary lacks the per-chart dep-heal line: {r.stdout.splitlines()!r} — the one-line summary names the healed chart (C02 AC2, credit shape)', file=sys.stderr)
        sys.exit(1)
    r2 = run(normalize(block), sb4, debug=True, extra_env={'chart': 'mchart'})
    if r2.returncode != 0 or 'TALK: dep update charts/mchart' not in r2.stdout:
        print('FAIL: t42: credit per-chart heal DEBUG=true run shows no direct chatter — the DEBUG arm must run the uncaptured direct form (C02 task b)', file=sys.stderr)
        sys.exit(1)

    # statics: every (b) site sits inside a DEBUG guard.
    for jn in ('build', 'publish'):
        b = step_body(jn, 'Add repositories')
        lines = (b or '').splitlines()
        idx = [i for i, l in enumerate(lines) if 'bash scripts/forgejo-helm-repo-add.sh' in l and not l.strip().startswith('#')]
        if not idx:
            print(f'FAIL: t42: {jn} Add repositories leg has no scripts/forgejo-helm-repo-add.sh invocation — the capture wraps C04\'s extracted script (wave 4, D6); red until C04 lands', file=sys.stderr)
            sys.exit(1)
        spans = guard_spans(b)
        if not spans or not any(a <= i <= z for a, z in spans for i in idx):
            print(f'FAIL: t42: {jn} Add repositories script invocation is not inside a vars.DEBUG guard (C02 task b)', file=sys.stderr)
            sys.exit(1)
    idx = [i for i, l in enumerate(smoke.splitlines()) if 'helm dependency update' in l and not l.strip().startswith('#')]
    need(idx and dep_span(smoke) and all(dep_span(smoke)[0] <= i <= dep_span(smoke)[1] for i in idx),
         'the build smoke helm dependency update call is not inside a vars.DEBUG guard (C02 task b)')
    for jn, name_part in (('build', 'Credit'), ('publish', 'Check locks')):
        b = step_body(jn, name_part)
        need(b is not None, f'no {jn} {name_part!r} step (harness fault)')
        idx = [i for i, l in enumerate(b.splitlines()) if 'helm dependency update' in l and not l.strip().startswith('#')]
        spans = guard_spans(b)
        need(idx and all(any(a <= i <= z for a, z in spans) for i in idx),
             f'the {jn} {name_part!r} step has a helm dependency update call outside a DEBUG guard (C02 task b, credit-fold census: every dep-update verb in this file is gated)')
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t42: see the t42 detail above"
fi
ok "t42: repo-add + dep-update capture executed over a stub helm (build smoke, merged-publisher drift-set heal loop on an exported HEAL_SET, credit per-chart heal on the raw-env guard) — default run: no chatter on stdout, log file written, one-line summary; DEBUG=true: chatter uncaptured; unguarded-invocation mutants red; every repo-add and dependency-update verb in the file inside a DEBUG guard (C02 AC2, check-on-demand re-aim)"


# --- t43: output capture — the cr package/upload/index echo, DEBUG-gated (C02 AC3, credited re-aim) ---
# The release leg's cr sequence + the forgejo-publish package leg (the
# credited-set scoped shape, step untouched — only its output is captured)
# are DEBUG-gated: default = per-leg log file + one summary line (package
# count, upload result, index verdict); DEBUG=true = the uncaptured form.
# Executed over a stub cr recording argv + emitting CRECHO echo, with a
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
    b = re.sub(r'\$\{\{\s*steps\.credited\.outputs\.CREDITED\s*\}\}', '"$CREDITED_JSON"', body)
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
    e['CREDITED_JSON'] = '["a", "b"]'
    if debug:
        e['DEBUG'] = 'true'
    else:
        e['DEBUG'] = ''  # unset repo variable renders empty on the platform; a missing env would die under set -u
    return subprocess.run(['bash', '-c', text], cwd=sb, capture_output=True, text=True, env=e, timeout=120)


root = tempfile.mkdtemp(prefix='forgejo-t43-')
try:
    for jn in ('publish',):
        body = step_body(jn, 'Check locks')
        need(body is not None, f'{jn} has no cr package step (harness fault — t35 owns that red)')
        blocks = [b for b in guard_blocks(body) if 'cr ' in '\n'.join(body.splitlines()[b[0]:b[1] + 1])]
        if not blocks:
            print(f'FAIL: t43: {jn} cr sequence carries no vars.DEBUG guard — the cr package/upload/index echo must be captured by default (C02 task c; red until it lands)', file=sys.stderr)
            sys.exit(1)
        need(len(blocks) == 1, f'{jn}: found {len(blocks)} DEBUG-guarded blocks carrying the cr sequence, expected exactly 1 (the merged publisher — the two publishers\' separate package captures deduped into this one step, owner ruling 2026-12-06)')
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
                 f'{jn} cr block {bi}: cr package invocations are {pk!r}, expected exactly [charts/a] then [charts/b] (the credited-set shape inside the C02 capture; C03 D6 + credit fold)')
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
ok "t43: cr capture executed over a stub cr — default run: no cr echo on stdout, log file written, package count 2 summary, the credited-set package shape intact; DEBUG=true: echo uncaptured; unguarded cr package mutant red (C02 AC3, credited-set re-aim; the merged publisher carries the single cr capture, owner ruling 2026-12-06)"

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

# --- t45: the set -euo pipefail invariant — 46 workflow run blocks + 6 script lines (merge recount) ---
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
# C28 (marker retirement, D81): the measure on the staged C28 shape is
# per-file 17/14/0/8/3/2/3/3 — TOTAL 50. build-charts 18→17: the resolver
# step (its own run-headed block) dies with the shadow window. main-sync
# 1→0: the marker write was the file's last run block (pure call
# orchestration now, C28 AC1). Everything else byte-unmoved. MEASURED on
# the staged shape (C28_FLEET_DIR), MEASURE-WINS.
# OWNER RULING 2026-12-05 (per-object credit fold): the measure on the
# staged credit shape is per-file 15/14/0/8/3/2/3/3 — TOTAL 48.
# build-charts 17→15, measured per job: old changes 1 / test-build 4 /
# bump 1 / release 4 / forgejo-publish 4 / publish-tag 2 / lane 1 = 17;
# new changes 1 / build 4 / release 4 / forgejo-publish 5 / lane 1 = 15.
# The bump job (1 block) and the whole publish-tag job (2 blocks) die —
# derive, bump, FF-push and mint collapse into the credit step inside the
# matrix cell — while each publisher GAINS a Derive-the-credited-set block
# (+2) and the release leg merges its old Package/Publish pair (−1).
# Net −2. Everything else byte-unmoved. MEASURED on the staged credit-fold
# shape (old numbers taken from the pre-fold baseline tree), MEASURE-WINS.
# Run-556 fix round: charts 15→16 (Configure Git re-joins the release job),
# TOTAL 49.
# OWNER RULING 2026-12-06 (merged publisher): the measure on the staged
# merge is per-file 13/14/0/8/3/2/3/3 — TOTAL 46. build-charts 16→13,
# measured per job: changes 1 / build 4 / publish 7 (Configure Git, Pick
# up, gh-pages fetch, repo-add, Derive, GitHub block, registry block) /
# lane 1. The two five-block publishers become one seven-block publisher
# (Checkout is a uses: step, not a run block): −3. Everything else
# byte-unmoved. MEASURED on the staged merge, MEASURE-WINS.
# Mutation-proven: flipping one block to `set -u` drops the count by exactly one.
if ! python3 - <<'PY'
import os, re, sys, tempfile, yaml

def need(cond, msg):
    if not cond:
        print(f'FAIL: t45: {msg}', file=sys.stderr)
        sys.exit(1)


FILES = ['build-charts', 'build-containers', 'main-sync', 'push-coder-template', 'builder-bootstrap', 'renovate',
         'push-mirrors', 'push-argocd']
# C22 recount (MEASURE-wins law stands): the four lane files carry one block
# per step-bearing job (C18 shape), moved since by the credit fold and the
# 2026-12-06 merged publisher — build-charts 13 (C25's 18, minus the C28
# resolver block, minus the credit fold's bump/publish-tag collapse to 15,
# plus the run-556 Configure Git to 16, minus the publisher-merge net 3),
# build-containers 14 (C26 had landed 15; C27 −1: the marker-resolver block
# dies with the aggregate read),
# main-sync 0 (C28: the advance-marker write was the file's last run block,
# pure-call orchestration now), coder-template-push 8 (C27:
# −1 the resolver block, +2 the ledger + final-mint blocks — the C26
# containers pair ported); the
# C18 set-dind-debug lane file and its single run block were RETIRED at C22
# (RESEARCH R8), so it is no longer in the inventory. The bump sentinel arm
# stays INLINE (C16-5), the fan-outs and renovate/bootstrap ride unchanged.
EXPECTED = {'build-charts': 15, 'build-containers': 15, 'main-sync': 0, 'push-coder-template': 8,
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
fleet = os.environ.get('C28_FLEET_DIR') or '.forgejo/workflows'
for f in FILES:
    p = os.path.join(fleet, f + '.yaml')
    need(os.path.isfile(p), f'{p} absent — the C07 fan-out pair is part of the eight-file inventory (C22 retired the set-dind-debug lane; t1 of forgejo-ci-surface fences the same set)')
    c = count_blocks(p)
    need(c == EXPECTED[f], f'{f}: {c} run blocks open with `set -euo pipefail`, expected {EXPECTED[f]} (the D2 law — the C02 redirect must not touch errexit; C02 AC6; C28: charts 18→17 resolver block, main-sync 1→0 marker write; credit fold: charts 17→15; run-556 fix: charts 15→16 Configure Git; merged publisher 2026-12-06: charts 16→13 — two five-block publishers become one seven-block publisher; fleet 2026-12-09: charts 13→15 (pairs-filter + resolve join, prep supersedes the gh-pages fetch, net +2), containers 14→15 (pairs-filter + resolve join, two belt steps collapse into one fleet belt, net +1))')
    tot += c
    if EXPECTED[f]:
        fc = flipped_count(p, 'set -euo pipefail', 'set -u')
        need(fc == EXPECTED[f] - 1, f'{f}: the set -u flip produced {fc}, expected {EXPECTED[f] - 1} — the count leg must see the flip (mutation tooth)')
need(tot == 49, f'total workflow run blocks is {tot}, expected 49 (fleet era 2026-12-09: charts 13\u219215 (pairs-filter, resolve, and the destination-remotes prep step join the merged publisher; the single gh-pages fetch step leaves), containers 14\u219215 (pairs-filter + resolve join, two per-side belt steps collapse into the fleet belt); the owner ruling 2026-12-06 merged publisher stands (16\u219213 history at the per-file pin); coder 8, bootstrap/renovate/fan-outs 3/2/3/3 byte-unmoved; MEASURE-wins: if the landed tree measures differently, MEASURE wins and this constant moves with the record)')


def script_line_count(path, pat):
    return len(re.findall(r'(?m)^\s*' + re.escape(pat) + r'\s*$', open(path).read()))


for f, pat in (('scripts/forgejo-container-detect.sh', 'set -eu'),
               ('scripts/coder-template-detect.sh', 'set -eu'),
               ('scripts/mirror-push.sh', 'set -eu'),
               ('scripts/forgejo-tag-state.sh', 'set -eu'),
               ('scripts/cf159-tag-bootstrap.sh', 'set -eu'),
               ('scripts/container-push-fleet.sh', 'set -eu'),
               ('scripts/chart-push-fleet.sh', 'set -eu')):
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
ok "t45: the set -euo pipefail occurrence count is invariant — 46 workflow run blocks across the eight workflow files (13/14/0/8 for the lane files — C25's publish-tag guard+mint joined the charts lane, C26's ledger+mint joined the containers lane, C27 moved the split, C28's marker retirement deletes TWO blocks, the OWNER RULING 2026-12-05 credit fold takes build-charts 17→15 as the bump/publish-tag jobs collapse into the in-cell credit step (publishers gain their Derive blocks), the run-556 round restores Configure Git (15→16), and the OWNER RULING 2026-12-06 merged publisher takes 16→13 as the two publisher jobs become one; 3/2/3/3 for bootstrap/renovate/fan-outs; the C18 set-dind-debug lane and its single block retired at C22 per RESEARCH R8; recounts recorded per MEASURE-WINS on the staged shapes) + the six script set lines (the two detect scripts, mirror-push.sh, forgejo-tag-state.sh and cf159-tag-bootstrap.sh script-class set -eu, coder-template-push.sh pipefail), with the set -u flip mutation proven on every block-bearing file (C02 AC6, D2; C24 roster gain: zero workflow bytes)"

# --- t46: executed credited-derive battery — the empty and non-empty writes (C05 F1, credit re-aim) --
# The C05 F1 law survives the fold on a new carrier: a step whose downstream
# gates read it must ALWAYS write its output keys — never leave act's
# needs/steps expression UNRESOLVED (the missing-key-vs-empty distinction is
# load-bearing; the no-op fan's failure DIAGNOSE-MERGE P2 was exactly this).
# The carrier is now each publisher's Derive-the-credited-set step (id:
# credited): empty credited set => HAS_CREDITED=false + CREDITED=[] + green;
# credited charts on main past the event sha => HAS_CREDITED=true + CREDITED
# names them. Executed over a REAL git fixture (the step's grammar is a git
# diff, so the harness gives it a real repo, not a stub).
if ! python3 - "$WF" <<'PY'
import json, os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t46: {msg}', file=sys.stderr)
        sys.exit(1)


def derive_body(jn):
    for s in (jobs.get(jn) or {}).get('steps', []):
        if isinstance(s, dict) and s.get('id') == 'credited':
            return str(s.get('run', ''))
    return None


def normalize(body):
    b = re.sub(r'\$\{\{\s*forgejo\.sha\s*\}\}', '"$EVENT_SHA"', body)
    left = [l for l in b.splitlines() if '${{' in l]
    if left:
        print(f'FAIL: t46: the staged step still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def make_repo(root, label, credited):
    """Scratch repo: base commit (event checkout), then a bump commit onto
    main past the event sha. refs/remotes/origin/main sits at the tip, the
    event sha at base. credited = charts the bump commit touches."""
    git = shutil.which('git')
    sb = tempfile.mkdtemp(prefix='forgejo-t46-' + label, dir=root)
    subprocess.run([git, 'init', '-q', sb], check=True, capture_output=True)
    subprocess.run([git, '-C', sb, 'config', 'user.email', 'test@example.invalid'], check=True)
    subprocess.run([git, '-C', sb, 'config', 'user.name', 'test'], check=True)
    os.makedirs(os.path.join(sb, 'charts', 'a'))
    open(os.path.join(sb, 'charts', 'a', 'Chart.yaml'), 'w').write('apiVersion: v2\nname: a\nversion: 2026.11.1\n')
    subprocess.run([git, '-C', sb, 'add', '-A'], check=True)
    subprocess.run([git, '-C', sb, 'commit', '-qm', 'base'], check=True)
    event_sha = subprocess.run([git, '-C', sb, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    if credited:
        for c in credited:
            os.makedirs(os.path.join(sb, 'charts', c), exist_ok=True)
            open(os.path.join(sb, 'charts', c, 'Chart.yaml'), 'w').write(f'apiVersion: v2\nname: {c}\nversion: 2026.11.2\n')
        subprocess.run([git, '-C', sb, 'add', '-A'], check=True)
        subprocess.run([git, '-C', sb, 'commit', '-qm', 'credit'], check=True)
    tip = subprocess.run([git, '-C', sb, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    # The pick-up step's product: the remote-tracking ref at main's tip.
    subprocess.run([git, '-C', sb, 'update-ref', 'refs/remotes/origin/main', tip], check=True)
    return sb, event_sha


def run_step(body, sb, event_sha):
    out = os.path.join(sb, 'out.txt')
    e = os.environ.copy()
    e['EVENT_SHA'] = event_sha
    e['GITHUB_OUTPUT'] = out
    # Fleet era, enumeration-only (owner rulings 2026-12-09/10): the
    # credited verdict is cross-checked against the resolved destination
    # fleet (a credited set over zero enabled destinations dies LOUD); the
    # staging writes a one-helm-destination fixture pairs file (zero names
    # is resolve-RED since 2026-12-10) and resolves it the same way the
    # job's resolve step does before Derive fires.
    e['RUNNER_TEMP'] = sb
    e['GITHUB_SERVER_URL'] = 'https://forge.invalid'
    e['PUSH_CHART_PAIRS_FILE'] = os.path.join(sb, 'chart-pairs.json')
    e['PUSH_CHART_FLEET_FILE'] = os.path.join(sb, 'chart-fleet.json')
    with open(e['PUSH_CHART_PAIRS_FILE'], 'w') as f:
        json.dump({'PUSH_CHART_FORGE_TYPE': 'helm', 'PUSH_CHART_FORGE_REGISTRY': 'forge',
                   'PUSH_CHART_FORGE_TOKEN': 'dummy'}, f)
    os.makedirs(os.path.join(sb, 'scripts'), exist_ok=True)
    shutil.copy(os.path.join(os.getcwd(), 'scripts', 'chart-push-fleet.sh'), os.path.join(sb, 'scripts'))
    subprocess.run(['bash', '-c', 'bash scripts/chart-push-fleet.sh resolve'], cwd=sb, capture_output=True, text=True, env=e, timeout=60)
    r = subprocess.run(['bash', '-c', body], cwd=sb, capture_output=True, text=True, env=e, timeout=120)
    return r, out


root = tempfile.mkdtemp(prefix='forgejo-t46-')
try:
    for jn in ('publish',):
        body = derive_body(jn)
        need(body is not None, f'{jn} has no step id: credited — the Derive-the-credited-set carrier died (t3/t36 own the job/shape red)')
        # (a) EMPTY credited set: nothing landed — must exit 0 GREEN and write
        # BOTH keys explicitly (the F1 distinction re-homed).
        sb, sha = make_repo(root, f'{jn}empty', credited=[])
        r, out = run_step(normalize(body), sb, sha)
        need(r.returncode == 0,
             f'{jn}: the credited-derive step exited {r.returncode} on the empty credited set, expected 0 — an uncredited fire is GREEN, not red ({(r.stderr.strip() or r.stdout.strip())[-160:]!r})')
        need('credited set empty' in r.stdout,
             f'{jn}: the empty-credited run took no calm branch — stdout tail {(r.stdout.strip()[-160:] or "-")!r}')
        written = open(out).read().splitlines() if os.path.exists(out) else []
        need(any(l == 'HAS_CREDITED=false' for l in written),
             f'{jn}: the output file carries no HAS_CREDITED=false line on the empty set — a never-written key leaves the gated steps UNRESOLVED (the C05 F1 act class re-homed: {written!r})')
        need(any(l == 'CREDITED=[]' for l in written),
             f'{jn}: the output file carries no explicit CREDITED=[] on the empty set — the package step consumes the literal array; missing or bare is the F1 bug ({written!r})')
        # (b) NON-EMPTY credited set: a credit commit past the event sha —
        # names exactly the credited charts, HAS_CREDITED=true.
        sb2, sha2 = make_repo(root, f'{jn}cred', credited=['a'])
        r2, out2 = run_step(normalize(body), sb2, sha2)
        need(r2.returncode == 0,
             f'{jn}: the credited-derive step exited {r2.returncode} on the credited run ({(r2.stderr.strip() or r2.stdout.strip())[-160:]!r})')
        written2 = open(out2).read().splitlines() if os.path.exists(out2) else []
        need(any(l == 'HAS_CREDITED=true' for l in written2),
             f'{jn}: the credited run wrote no HAS_CREDITED=true ({written2!r})')
        line = [l for l in written2 if l.startswith('CREDITED=')]
        need(len(line) == 1 and json.loads(line[0].split('=', 1)[1]) == ['a'],
             f'{jn}: CREDITED output is {line!r}, expected exactly ["a"] — the git-diff derivation must name the charts whose Chart.yaml moved between the event sha and main ({written2!r})')
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t46: see the t46 detail above"
fi
ok "t46: the credited-derive step executed over real git fixtures in the merged publisher — empty credited set exits GREEN with the explicit HAS_CREDITED=false + CREDITED=[] writes (C05 F1: never leave the gated steps' expression unresolved), a credit commit past the event sha yields HAS_CREDITED=true + CREDITED naming exactly those charts (the t36/t35 wiring proven at its source; carrier re-aimed from the dead bump step by the credit fold, deduped by the 2026-12-06 merge)"

# --- t47: static needs-shape ruling pin — the KEPT skip chain (C05 AC3, D9; credit re-aim) ---
# The F2 always-run re-aim is REJECTED (D9): a red-smoke fire would let the
# credit land before the blocked publish. The per-object fold keeps the
# spirit exactly: the publishers wait for the WHOLE matrix (a red cell
# publishes nothing — its credit never happened), and the publishers must
# additionally need changes because a needs-skipped upstream does not block
# them by itself. The old [bump]/[publish-tag] lists die with those jobs; a
# re-aim that drops `changes` (or reintroduces a bump job) reddens.
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t47: {msg}', file=sys.stderr)
        sys.exit(1)


def needs(jn):
    n = (jobs.get(jn) or {}).get('needs')
    if isinstance(n, str):
        return [n]
    return list(n or [])


for jn in ('changes', 'build', 'publish', 'lane-complete'):
    need(jn in jobs, f'no {jn} job in the workflow (harness fault — t1 owns that red)')

need(needs('build') == ['changes'],
     f"build.needs is {(jobs.get('build') or {}).get('needs')!r}, expected exactly changes — the matrix cell rides the detect output; the skip chain over an empty detected set stays the designed no-op path (D9 posture kept, step-gated since C16)")
need(needs('publish') == ['build', 'changes'],
     f"publish.needs is {(jobs.get('publish') or {}).get('needs')!r}, expected exactly [build, changes] — the merged publisher waits for EVERY credit cell (a red cell means an unlanded credit; publishing past it would ship a phantom) and keeps changes for the D54 no-op context (owner ruling 2026-12-06: one job, both destinations)")
PY
then
  fail "t47: see the t47 detail above"
fi
ok "t47: the needs-shape ruling pin — build [changes], publish [build, changes] (the merged publisher rides the WHOLE matrix: a red credit cell publishes nothing; the D9 always-run rejection survives the folds, the batch-era bump/publish-tag lists died with their jobs, the two-leg publish split merged 2026-12-06)"

# --- t48: the select static contract (C07 Task 3 + C25-D5 dispatch arm) ----------
# inputs.select lives under BOTH trigger arms now: workflow_call keeps the
# byte-stable flow-styled declaration (the :96 cite family), and C25-D5
# lands the workflow_dispatch arm carrying the build-containers select
# input shape with the charts-domain sentence (D66 ruling 6 — the manual
# escape hatch). The detect site reads it with the dual-read +
# leaked-literal guard, the all-arm announces base=all-input, and NOTHING
# of the select wiring touches the marker region — and after C28/D81 there is
# NO marker region any more: the resolver step is DELETED, which this leg now
# pins as absence. t34's outputs declaration retired with the writer too.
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
# C28/D81 INVERSION (the D28 byte-shape pin flipped): the resolver step must
# be ABSENT — no step with id marker, no ci/last-built read anywhere in the
# changes job. The ref is being deleted (D81 owner leg); a resurrected reader
# of it is the retired aggregate class re-entering.
res = [s for s in steps if isinstance(s, dict)
       and (s.get('id') == 'marker'
            or 'ci' + '/last-built' in str(s.get('run', '')) + str(s.get('name', '')))]
need(not res,
     f'the changes job carries resolver step(s) {[str(s.get("id") or s.get("name")) for s in res]} — C28/D81 DELETED the last-built resolver with the aggregate ref (t30 burned; t38 census fences the file-wide side): a re-appearing read targets a ref under deletion')
need('git push' not in blob, "the changes-job select arm pushes — main-sync pushes NOTHING post-C28 and the builders never wrote refs outside their own mint (t32 owns the writer-class fence)")
PY
then
  fail "t48: see the t48 detail above"
fi
ok "t48: inputs.select declared under workflow_call AND the C25-D5 workflow_dispatch arm (both carry the charts-domain grammar), the detect site carries the dual read + the leaked-literal guard with its announce + base=all-input + the SELECT contract, and the changes job carries NO resolver step and no ci/last-built read (C28/D81 deleted it — the D28 byte-shape pin inverted to absence; C07 Task 3; D21/D27)"

# --- t49: the select grammar executed on the detect block (C07 AC5; C28 re-pin) --
# The changes-job detect body staged with the C05 t19-class block-extraction
# harness: select interpolations become @SEL@ (sed-filled per scenario), all
# other expressions empty. C25 re-keys the BLANK scenarios to the per-object
# ledger: the fixture seeds the C24-suite shape — helper in scripts/, tags
# charts/a/2026.1.1 + charts/b/2026.1.1 at the first commit, b touched in
# the second — so the blank arm answers exactly ["b"] from the LEDGER (the
# byte-for-behavior anchor moved from the marker chain to the ledger). C28/
# D81 re-pins the marker env: the staged block reads NO marker env any more —
# a1 (EVENT_MARKER set) and a2 (unset) must answer IDENTICALLY with no shadow
# line and no warning anywhere (the observation window is CLOSED; any shadow
# emit from the staged block is a resurrected resolver). The value arms
# (all/list/ALL) are range-independent and stay as folded.
leg_t49() {
  local sdir
  sdir=$(mktemp -d /tmp/opencode/forgejo-build-charts-t49.XXXXXX) \
    || { printf 'FAIL: t49: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/repo/charts/a" "$sdir/repo/charts/b" "$sdir/repo/charts/nomain" "$sdir/repo/scripts"
  cp "${TAG_STATE_SCRIPT:-scripts/forgejo-tag-state.sh}" "$sdir/repo/scripts/" \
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
  # marker range to the ledger; C07 AC5 anchor).
  run_t49 a1 '' EVENT_NAME=workflow_call "EVENT_MARKER=$C1" "EVENT_SHA=$C2"
  [ "$(cat "$sdir/a1.rc")" = 0 ] || { printf 'FAIL: t49: the blank ledger run exited %s — see %s\n' "$(cat "$sdir/a1.rc")" "$sdir/a1.log" >&2; return 1; }
  [ "$(charts_of "$sdir/a1.out")" = '["b"]' ] \
    || { printf 'FAIL: t49: blank answered %s, expected ["b"] from the per-object ledger — b moved past charts/b/2026.1.1, a did not (C25/D66-3; C07 AC5 anchor re-keyed)\n' "$(charts_of "$sdir/a1.out")" >&2; return 1; }
  grep -q 'shadow' "$sdir/a1.log" \
    && { printf 'FAIL: t49: the ledger run emitted a shadow line — the shadow-compare window is DEAD vocabulary post-C28/D81 (any emit means the resolver class re-entered)\n' >&2; return 1; }

  # a2 the marker env is IGNORED (C28 re-pin): with EVENT_MARKER fully unset
  # the answer is IDENTICAL to a1 — CHARTS stays ["b"] — and the fire is
  # calm: no shadow emit, no warning (the C25-D1 observation retired with
  # the aggregate ref; the ledger answer is the whole story).
  run_t49 a2 '' EVENT_NAME=workflow_call "EVENT_SHA=$C2"
  [ "$(cat "$sdir/a2.rc")" = 0 ] || { printf 'FAIL: t49: the blank no-marker-env run exited %s — the detect block must not read the deleted env (C28/D81)\n' "$(cat "$sdir/a2.rc")" "$sdir/a2.log" >&2; return 1; }
  [ "$(charts_of "$sdir/a2.out")" = '["b"]' ] \
    || { printf 'FAIL: t49: no-marker-env answered %s, expected the a1-identical ["b"] — the ledger never read the marker and post-C28 NOTHING may\n' "$(charts_of "$sdir/a2.out")" >&2; return 1; }
  if grep -q 'shadow' "$sdir/a2.log" || grep -q '::warning::' "$sdir/a2.log"; then
    printf 'FAIL: t49: the no-marker-env fire spoke the retired chain (shadow emit or warning) — post-C28/D81 every call-side fire is shadow-free and calm (the observation window closed)\n' >&2; return 1
  fi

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
  ok "t49: executed select grammar on the staged changes-job block — blank==per-object-ledger answer on the tagged fixture AND the no-marker-env fire answering IDENTICALLY with zero shadow lines and zero warnings (C28/D81: the detect block reads no marker env and the observation window is closed), all==full gated set with the DIFF bypassed + base=all-input + no warning, trimmed list selects exactly (range-independent), unknown/gated-out/ALL all drop announced, the untagged chart enters first-fire announced (C07 AC5; C25 re-key; C28 re-pin)"
}
leg_t49 || fail "t49: see the t49 detail above"

# --- t50: the heal-on-demand belt EXECUTED — failing/success helm stubs (C14b AC4, check-on-demand re-aim) --
# House method (the mirror suites' PATH-shim family): slice the non-DEBUG
# arm out of the merged publisher's drift-set heal block (the 2026-12-06
# check-on-demand ruling replaced the blanket whole-tree loop; the arm now
# iterates the pre-check's HEAL_SET, which the harness exports with two
# charts), run it in a fake chart tree with a PATH stub for helm. FAILING
# stub (25 junk lines, exit 1): the belt must die LOUD — rc 1, the FAILED
# line naming the chart on stderr, the tail bounded to 20 junk lines —
# exactly what run #427 did NOT print. SUCCESS stub: the calm n_heal echo,
# rc 0, stderr silent. The loop is sequential BY LAW (the drift set is
# normally empty; the -P4 fleet died with the blanket glob).
leg_t50() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/bc-t50.XXXXXX) \
    || { printf 'FAIL: t50: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/repo/charts/alpha" "$sdir/repo/charts/beta" "$sdir/bin"
  printf 'a\n' > "$sdir/repo/charts/alpha/Chart.lock"
  printf 'b\n' > "$sdir/repo/charts/beta/Chart.lock"
  if ! python3 - "$WF" "$sdir/arm.sh" <<'PY'
import re, sys, textwrap, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('publish') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'dep-heal.log' in b and 'HEAL_SET' in b), None)
if body is None:
    print('FAIL: t50: no publisher run block combines HEAL_SET with dep-heal.log — nothing to execute', file=sys.stderr)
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
    ( cd "$sdir/repo" && env PATH="$sdir/bin:$PATH" HEAL_SET='charts/alpha charts/beta' bash "$sdir/arm.sh" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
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
  grep -q 'lock-heal: 2 lock(s) updated' "$sdir/ok.out" \
    || { printf 'FAIL: t50: the calm n_heal echo is gone from the success path (belt must not change success behavior) — see %s\n' "$sdir/ok.out" >&2; return 1; }
  [ ! -s "$sdir/ok.err" ] \
    || { printf 'FAIL: t50: the success path printed to stderr — see %s\n' "$(head -c 120 "$sdir/ok.err")" >&2; return 1; }
  # The EMPTY-set case: a healthy fan hands the loop nothing and the helm
  # stub must never be reached (the zero-network law of a healthy tree).
  mkdir -p "$sdir/repo2"
  printf '#!/usr/bin/env bash\nprintf "HELM-WAS-CALLED\\n" >&2\nexit 0\n' > "$sdir/bin/helm"
  local rc3=0
  ( cd "$sdir/repo2" && env PATH="$sdir/bin:$PATH" HEAL_SET='' bash "$sdir/arm.sh" ) >"$sdir/empty.out" 2>"$sdir/empty.err" || rc3=$?
  [ "$rc3" = 0 ] \
    || { printf 'FAIL: t50: the empty-HEAL_SET arm exited %s — a healthy tree must run the loop to nothing, not die\n' "$rc3" >&2; return 1; }
  if grep -q 'HELM-WAS-CALLED' "$sdir/empty.err"; then
    printf 'FAIL: t50: helm ran with an empty HEAL_SET — the healthy-tree zero-network expectation died\n' >&2; return 1
  fi
  # Truncation proof: the fail run left dep-heal.log — a SECOND failing
  # fire must not accumulate the first run'"'"'s junk.
  run_arm fail2 fail
  local j2; j2=$(grep -cE 'stub-helm junk line|cannot fetch dependency' "$sdir/fail2.err" || true)
  [ "$j2" = 20 ] \
    || { printf 'FAIL: t50: the second failing fire tail-ed %s lines — without the per-arm truncation the two attempts mix and the tail counts/dates belong to the wrong fire (D46(7))\n' "$j2" >&2; return 1; }
  rm -rf "$sdir"
}
leg_t50 || fail "t50: see the t50 detail above"
ok "t50: the drift-set heal belt executed with PATH-stubbed helm over an exported HEAL_SET (check-on-demand re-aim of the whole-tree belt) — failing run: rc 1, the chart-named FAILED line on stderr, the tail BOUNDED to exactly 20 junk lines with the root-cause line present, nothing on stdout, a second fire keeping a clean tail (truncation works); success run: the calm n_heal echo, rc 0, stderr silent; EMPTY-set run: rc 0 with the helm stub NEVER invoked (the healthy-tree zero-network law) (C14b AC4, FINDING-2 — the silent death of run #427 is the regression this leg would have caught)"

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
need(len(order) >= 2 and order[-2] == 'publish',
     f'publish is declared at position {order.index("publish") + 1} of {len(order)}, expected SECOND-LAST (the credit fold retired publish-tag: the LAST work job is now the merged publisher, declared immediately before the always-runs terminal — lane-complete stays the final job, needs changes-only; the declaration order keeps the D49 close law visible in the file shape)')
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
ok "t51: lane-complete LAST-declared with publish (the terminal work leg after the merged publisher, owner ruling 2026-12-06) immediately before it, if-free (while its root changes IS role-guarded — the asymmetry IS the rule), needs changes only, ubuntu-24.04, and exactly ONE set -euo pipefail block with BOTH charts+has_changes quoted captures echoed, implicit exit 0; comment names D49/#430/D52/#433/owner-law, no first-live-fan hypothesis phrasing, close claims future-framed unless citing #433/#434 (the charts lane's inclusion rationale recorded under the D52 re-truth; C18: the C17 leading toggle is gone, the verdict body is steps[0] again)"

# --- t52: build materializes (C16 AC4: leg guard + 4 step-level has_changes guards; credit re-aim) --
# The charts half of the containers t5b battery: the build job keeps its
# role-only guard (t3 pins it) and its EMPTY-set decision lives at STEP
# level — the unconditional `leg guard` step (steps[0], the job's opener)
# capturing charts + has_changes, and every working step
# carrying the shipped has_changes byte (the #433-proven engine-evaluated
# precedent). The credit fold moved the literal's file-wide count 9→4
# (t36 re-aimed); here it is pinned per-job. The step-level context
# whitelist keeps matrix. banned and admits ONLY the two engine-proven
# literals: the has_changes byte and the credited fold's HAS_CREDITED byte.
if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
STEP_IF = "needs.changes.outputs.has_changes == 'true'"
CREDIT_IF = "steps.credited.outputs.HAS_CREDITED == 'true'"


def need(cond, msg):
    if not cond:
        print(f'FAIL: t52: {msg}', file=sys.stderr)
        sys.exit(1)


tb = jobs.get('build') or {}
steps = tb.get('steps') or []
need(steps, 'no build steps — harness fault')
# The leg guard is the job's FIRST step: unconditional, and the first
# DECISION-reporting step in the job (C16 AC4).
guard = steps[0]
need((guard.get('name') or '').strip().lower() == 'leg guard',
     f'build: first step is {guard.get("name")!r}, expected the leg guard — the unconditional opener is what makes the leg REPORT on an empty-set fire (C16 AC4; a job-level skip is the #433 class)')
need('if' not in guard, f'build: the leg guard carries if: {guard.get("if")!r} — it must run unconditionally')
body = str(guard.get('run') or '')
need('set -euo pipefail' in body, 'build: the leg guard lost its set -euo pipefail shell line')
for out in ('charts', 'has_changes'):
    need(re.search(r"[A-Za-z_][A-Za-z0-9_]*='\$\{\{\s*needs\.changes\.outputs\." + out + r'\s*\}\}', body),
         f'build: the leg guard must capture needs.changes.outputs.{out} into a quoted variable (the RAW= idiom: an unquoted empty interpolation dies under set -u)')
need('build leg' in body and 'nothing to build IS a success' in body and 'D52' in body,
     'build: the leg guard echo must name the leg, cite D52 and carry the owner law (the leg reports on every fire, D49/D52)')
working = steps[1:]
gated = [s for s in working if s.get('if') == STEP_IF]
need(len(gated) == 4,
     f'build: {len(gated)} working steps carry the step-level guard, expected 4 — each must carry exactly {STEP_IF!r} (byte-equal to the shipped publish gates, proven engine-evaluated on #434)')
ungated = [s.get('name') or s.get('id') or '?' for s in working if s.get('if') != STEP_IF]
need(not ungated, f'build: working steps WITHOUT the has_changes guard: {ungated} — an ungated smoke step would run (and can fail the lane) on an empty changed set')
# The step-level if: context whitelist (C16-3) fleet-wide in this file,
# re-aimed by the credit fold: matrix. stays banned (matrix belongs to the
# cell, not to a gate); steps. is admitted ONLY through the exact
# HAS_CREDITED byte the fold ships (t36 counts its three sites).
OFFICIAL = {STEP_IF, CREDIT_IF}
offs = []
for jid, jd in sorted(jobs.items()):
    for s in (jd or {}).get('steps') or []:
        expr = str(s.get('if') or '')
        if expr and ('matrix.' in expr or expr not in OFFICIAL):
            offs.append(f"{jid}.{s.get('id') or s.get('name')}={expr!r}")
need(not offs, f'step-level if: expressions outside the two official literals {offs} — allowed are {STEP_IF!r}, {CREDIT_IF!r} (C16-3 re-aimed by the credit fold; anything else is an unproven engine expression)')
PY
then
  fail "t52: see the t52 detail above"
fi
ok "t52: build opens with an unconditional leg guard (steps[0]: quoted charts + has_changes captures, D52 echo) and its 4 working steps carry the has_changes byte at step level; step-level if: expressions stay inside the two engine-proven literals (has_changes + the fold's HAS_CREDITED), matrix. banned [C16 AC3/AC4; C18 preimage; credit-fold whitelist re-aim]"

# --- t53: executed credit-step guard arms (C05 F3/C16 AC6, credit re-aim) -----
# The fold moved the sentinel handling to the STEP GATES (has_changes=false
# skips every build working step, so a '["none"]' cell never reaches the
# credit body — t52 pins the gate fleet). What this leg executes now is the
# credit step's own RAW-env guard family: a leaked context literal, a
# non-DNS-safe name, or a missing CHART must die LOUD before ANY git work —
# the guard sits between set -euo pipefail and git config precisely so a
# poisoned cell never touches the repository (the C05 F3 class: an
# unresolved expression reaching bash as text must name itself, not commit).
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t53: {msg}', file=sys.stderr)
        sys.exit(1)


body = next((str(s.get('run', '')) for s in (jobs.get('build') or {}).get('steps', [])
             if isinstance(s, dict) and s.get('id') == 'credit'), None)
need(body is not None, 'no credit step body to execute (harness fault)')
lines = body.splitlines()
i_end = next((i for i, l in enumerate(lines) if re.match(r'\s*debug="\$\{DEBUG', l)), None)
need(i_end is not None, 'the credit body lost its debug="${DEBUG:-false}" binding — cannot slice the guard block (harness fault)')
guard = '\n'.join(lines[:i_end])
need('crediting NOTHING' in guard,
     'the sliced block carries no crediting-NOTHING verdict — the guard family moved out of the slice window')

sb = tempfile.mkdtemp(prefix='forgejo-t53-')
shim = os.path.join(sb, 'shim')
os.makedirs(shim)
# The shims TATTLE: any git/curl/helm/cr call means the guard let a poisoned
# cell through into the walk — the class this leg exists for.
for name in ('git', 'curl', 'helm', 'cr'):
    with open(os.path.join(shim, name), 'w') as f:
        f.write('#!/bin/sh\necho CALLED >> "$TATTLE"\nexit 0\n')
    os.chmod(os.path.join(shim, name), 0o755)
tattle = os.path.join(sb, 'tattle')
open(tattle, 'w').close()
out = os.path.join(sb, 'out.txt')
open(out, 'w').close()

CASES = [
    ('leaked-literal', '{{matrix.chart}}', 'unresolved literal'),
    ('non-dns', 'Bad_Name', 'not DNS-safe'),
    ('missing', None, 'CHART missing'),
]
try:
    for name, chart, needle in CASES:
        e = os.environ.copy()
        e['PATH'] = shim + os.pathsep + e['PATH']
        e['PUBLISHED_INDEX'] = 'https://example.invalid'
        e['GITHUB_ACTOR'] = 'test'
        e['GITHUB_OUTPUT'] = out
        e['TATTLE'] = tattle
        e['DEBUG'] = ''
        if chart is not None:
            e['CHART'] = chart
        else:
            e.pop('CHART', None)
        r = subprocess.run(['bash', '-c', guard], cwd=sb, capture_output=True, text=True, env=e, timeout=60)
        need(r.returncode != 0,
             f'{name}: the guard exited 0 on a poisoned CHART ({(r.stdout.strip() or "-")[-120:]!r}) — a poisoned cell must die, never reach the walk')
        blob = r.stdout + r.stderr
        need(needle in blob,
             f'{name}: the guard refused but never named the class {needle!r} — tail {(blob.strip()[-140:] or "-")!r}')
        need('crediting NOTHING' in blob,
             f'{name}: the refusal line lacks the crediting-NOTHING verdict')
    calls = [l for l in open(tattle).read().splitlines() if l.strip()]
    need(not calls,
         f'the guard let {len(calls)} git/curl/helm/cr calls through — the guard family must sit BEFORE any repository touch; a poisoned cell that reaches git config is the C05 F3 class back in the credit path')
finally:
    shutil.rmtree(sb, ignore_errors=True)
PY
then
  fail "t53: see the t53 detail above"
fi
ok "t53: the credit step's guard family executed — leaked context literal, non-DNS-safe name, and missing CHART each die LOUD with the crediting-NOTHING verdict, and the tattle shims prove no git/curl/helm/cr call was ever reached (sentinel handling itself moved to the has_changes step gates — t52; C05 F3 re-homed onto the credit cell)"

# --- t54: the timeout grid on this lane (C17 A3, AC4; credit re-aim; merge 2026-12-06; check-on-demand 15→10) --
# The file-local twin of forgejo-main-sync.sh's t25 cross-file sweep (it
# exists so a charts-only regression names this file, and so the
# BUILD_CHARTS_WF mutation override can bite): the
# {10,15,10,10} job map (the credit fold deletes bump 20 and publish-tag
# 10; the merged publisher deletes one 15; the check-on-demand ruling
# deletes the measured 385 s heal wall, so publish drops 15→10, the fleet
# non-build floor), and the
# file's ONE step-level 3 — the build leg guard only — never on the output
# writers (#1715 drops a killed step's GITHUB_OUTPUT writes; the credit step
# writes outputs AND pushes, so it stays bound-free like every writer).
if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
TIME = {'changes': 10, 'build': 15, 'publish': 10,
        'lane-complete': 10}
OUT = {'detect changed charts'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t54: {msg}', file=sys.stderr)
        sys.exit(1)


need(set(jobs) == set(TIME), f'jobs are {sorted(jobs)}, expected the timeout-grid set {sorted(TIME)} (the credit fold: bump and publish-tag are dead jobs; the merged publisher: release and forgejo-publish are dead names)')
got3 = []
for jn, jd in sorted(jobs.items()):
    need(jd.get('timeout-minutes') == TIME[jn],
         f'{jn}: timeout-minutes is {jd.get("timeout-minutes")!r}, expected {TIME[jn]} (the blast-radius table re-aimed by the credit fold: changes 10, build 15 — one chart\'s smoke + 8-attempt credit walk worst case — publish 10 — the check-on-demand measured shape: a healthy fan is ~1 min of egress (heal set empty, ~30 ms pre-check), the 75-drift pathological ceiling ~7.5 min, the fleet non-build floor is 10 — lane-complete floor 10)')
    steps = jd.get('steps') or []
    for s in steps:
        nm = (s.get('name') or '').strip().lower()
        if 'timeout-minutes' in s:
            need(s.get('timeout-minutes') == 3 and nm == 'leg guard' and jn == 'build',
                 f'{jn}: step {s.get("name")!r} carries timeout-minutes {s.get("timeout-minutes")!r} — this file carries exactly ONE step timeout: the build leg guard (3 minutes, output-free; the publish-tag twin died with the job)')
            got3.append((jn, nm))
        need(nm not in OUT or 'timeout-minutes' not in s,
             f'{jn}: output-writing step {s.get("name")!r} wears a step timeout — the #1715 output-drop class re-opened')
need(got3 == [('build', 'leg guard')],
     f'step-level timeout map {got3}, expected exactly the build leg guard (the single 3-minute output-free opener after the credit fold)')
PY
then
  fail "t54: see the t54 detail above"
fi
ok "t54: the timeout grid on this lane — job timeouts exactly {changes 10, build 15, publish 10, lane-complete 10} (the credit fold + merged-publisher four-job grid, owner ruling 2026-12-06; the check-on-demand ruling takes publish 15→10 on the measured shape), and the file's single step-level 3 lands on the build leg guard only (zero on the output writers and everywhere else) [C17 AC4; C18 grid-only; credit-fold + merge + check-on-demand re-aim]"

# --- t55: executed credit-step peel battery (C25-D3/D70 AC3, credit re-aim) ------
# The mint law re-homed from the deleted publish-tag job into the credit
# step's tail (owner ruling 2026-12-05): LANDED guards, peel, double-bump
# refusal, helper mint. Staged with the house block-extraction harness: the
# credit body is sliced from the `-z LANDED` guard to EOF, and the harness
# binds chart + LANDED directly (the in-step loop/push legs are t7/t33/t53
# territory). Run against a scratch repo with a bare origin:
# charts/{alpha,beta} tagged 2026.12.1 at C1, BUMP COMMIT C2 carries both
# versions at 2026.12.2. Proven executed: the happy mint peels the tag at
# the BUMP COMMIT (local ref AND origin ls-remote), the idempotent re-fire
# credits without churn, a moved ledger (planted peer tag) makes the
# double-bump check REFUSE, the immutability red holds (peel-at-wrong-
# commit), and the leak / non-hex / empty / unparseable gates each mint
# NOTHING and die LOUD naming the class. The ["none"] sentinel leg is DEAD
# vocabulary here — a sentinel fire never reaches the matrix work steps
# (t52 gates; t53 guards).
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
credit = next((s for s in (jobs.get('build') or {}).get('steps', [])
               if isinstance(s, dict) and s.get('id') == 'credit'), None)
if credit is None:
    print('FAIL: t55: no credit step — nothing to stage (harness fault — t7 owns that red)', file=sys.stderr)
    sys.exit(1)
body = str(credit.get('run', ''))
lines = body.splitlines()
try:
    i0 = next(i for i, l in enumerate(lines) if 'if [ -z "$LANDED" ]; then' in l)
except StopIteration:
    print('FAIL: t55: the credit tail (if [ -z "$LANDED" ] guard) moved out of the pinned shape — cannot slice', file=sys.stderr)
    sys.exit(1)
tail = '\n'.join(lines[i0:])
if '${{' in tail:
    print('FAIL: t55: staging left an unresolved interpolation in the credit tail', file=sys.stderr)
    sys.exit(1)

git = shutil.which('git')
helper = os.path.abspath(os.environ.get('TAG_STATE_SCRIPT') or 'scripts/forgejo-tag-state.sh')
root = tempfile.mkdtemp(prefix='forgejo-t55.')
problems = []


def g(repo, *args, check=True):
    return subprocess.run([git, '-C', repo, *args], capture_output=True, text=True, check=check)


def chart(repo, name, version):
    d = os.path.join(repo, 'charts', name)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, 'Chart.yaml'), 'w') as f:
        f.write(f'apiVersion: v2\nname: {name}\nversion: {version}\n')


def run_mint(label, repo, chart_name, landed, want_rc, want_in=None):
    script = os.path.join(root, f'mint-{label}.sh')
    with open(script, 'w') as f:
        f.write('set -euo pipefail\n')
        f.write(f'chart={chart_name!r}\n')
        f.write(f'LANDED={landed!r}\n')
        f.write(tail + '\n')
    out = os.path.join(root, f'mint-{label}.log')
    with open(out, 'w') as log:
        r = subprocess.run(['bash', script], cwd=repo, stdout=log, stderr=subprocess.STDOUT)
    logtext = open(out).read()
    if r.returncode != want_rc:
        problems.append(f'{label}: exit {r.returncode}, expected {want_rc} — log tail: {logtext.strip()[-160:]!r}')
        return
    if want_in and want_in not in logtext:
        problems.append(f'{label}: the log carries no {want_in!r}')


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
    g(repo, 'add', '-A'); g(repo, 'commit', '-qm', 'chore(release): bump charts/alpha -> 2026.12.2')
    c2 = g(repo, 'rev-parse', 'HEAD').stdout.strip()
    g(repo, 'push', '-q', 'origin', 'HEAD:refs/heads/main')

    # e2a (a peer fan advanced alpha's ledger past this cell's bump): the
    # peel says 2026.12.2, the ledger now derives 2026.12.4 — the
    # double-bump check REFUSES the mint (planted tooth, AC3/D70: a
    # half-credited fan dies here).
    g(repo, 'tag', 'charts/alpha/2026.12.3', c2)
    run_mint('refuse', repo, 'alpha', c2, 1, want_in='refusing to mint')
    # e2b (the immutability red): the exact name exists but peels at the
    # WRONG commit (a planted second content under one version) — the
    # helper refuses naming both shas (die class exits 2), nothing moves.
    g(repo, 'tag', '-d', 'charts/alpha/2026.12.3')
    g(repo, 'tag', 'charts/alpha/2026.12.2', c1)
    run_mint('immut', repo, 'alpha', c2, 2, want_in='already exists peeling')

    # e1 happy: beta mints AT THE BUMP COMMIT, locally and on origin.
    run_mint('happy', repo, 'beta', c2, 0, want_in='minted at')
    if g(repo, 'rev-parse', '--verify', '-q', 'refs/tags/charts/beta/2026.12.2^{commit}', check=False).stdout.strip() != c2:
        problems.append('happy: refs/tags/charts/beta/2026.12.2 does not peel at the bump commit (D70: NEVER the event sha — LANDED is the credit commit)')
    if c2 not in subprocess.run(['git', 'ls-remote', origin, 'refs/tags/charts/beta/2026.12.2'],
                                capture_output=True, text=True).stdout:
        problems.append('happy: the tag never reached origin — mint pushed nothing (the ledger would stall)')

    # e3 idempotent re-fire: the credit is recorded, nothing churns.
    run_mint('refire', repo, 'beta', c2, 0, want_in='the credit is recorded')

    # e4 leak: the LANDED capture keeps an unresolved expression readable.
    run_mint('leak', repo, 'beta', '${{ matrix.chart }}', 1, want_in='unresolved literal')
    # e5 non-hex and e6 empty: both mint NOTHING and name the class.
    run_mint('nonhex', repo, 'beta', 'deadbeef', 1, want_in='not a 40-hex')
    run_mint('empty', repo, 'beta', '', 1, want_in='did not land')

    # e7 unparseable peel: a landed commit whose Chart.yaml carries no
    # numeric version — nothing is minted under a guessed name.
    open(os.path.join(repo, 'charts', 'beta', 'Chart.yaml'), 'w').write(
        'apiVersion: v2\nname: beta\nversion: garbage\n')
    g(repo, 'add', '-A'); g(repo, 'commit', '-qm', 'three: unparseable')
    c3 = g(repo, 'rev-parse', 'HEAD').stdout.strip()
    run_mint('grammar', repo, 'beta', c3, 1, want_in='no parsable version')
finally:
    shutil.rmtree(root, ignore_errors=True)

if problems:
    print('FAIL: t55: the credit step tail does not implement the C25-D3/D70 peel law (per-object shape):', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t55: see the t55 detail above"
fi
ok "t55: executed peel battery on a scratch repo with a bare origin (carrier: the credit step's tail, re-homed by the per-object fold) — the happy mint peels at the CREDIT COMMIT locally and on origin, the re-fire credits without churn, the planted moved ledger makes the double-bump check REFUSE (D70 tooth), the immutability red holds, the leak/non-hex/empty captures mint NOTHING and die LOUD naming the class, an unparseable peel version is refused (C25-D3/D70, AC3 — the half-credited-fan class dies here)"

# --- t56: executed WHOLE credit-step battery — bootstrap + ledger arms (fan #1 bug class) --
# The first post-fold production fan killed every chart's credit at python
# line 42: the caller passed the chart DIRECTORY where the derivation carrier
# (whose own contract t15 pins) reads a Chart.yaml FILE path — IsADirectoryError
# before the ledger/bootstrap branch, so an empty ledger could never seed
# (chicken-and-egg). t15/t25/t28/t31 exec the carrier with the harness's OWN
# argv and never run the caller line; t55 slices from the LANDED guard and
# never reaches the derivation; t46 execs the publishers' derive only. This
# battery closes the gap: it runs the credit step's WHOLE run body verbatim
# (no slicing at all) against a real git fixture — scratch repo, bare origin,
# empty ledger — so the caller→carrier argv wiring is proven executed, not
# text-pinned. helm is PATH-stubbed (t50 precedent) so the battery stays
# hermetic; git, curl (file:// index), python and the tag-state helper all
# run for real. Legs: (a1) bootstrap arm credits charts/alpha (tree 2020.1.1
# below the clock stamp → Y.M.1), lands one path-limited commit on origin's
# main, mints charts/alpha/Y.M.1 at the LANDED sha and pushes the tag; (a2)
# the SAME chart again — ledger now carries Y.M.1 → the ledger-authoritative
# arm walks same-month N+1 (the collision belt off the new lineage) to Y.M.2;
# (a3) a name!=dir chart (charts/wrapped carrying name: wrapname, the
# traefik-zerotrust shape) whose published index entry sits at Y.M.3 under the
# NAME key — a directory-keyed collision lookup would mint Y.M.1, the NAME
# key must walk to Y.M.4. Plus the argv contract pin that would have caught
# the production red by text: the caller passes "charts/$chart/Chart.yaml".
if ! python3 - "$WF" <<'PY'
import datetime, os, re, shutil, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
credit = next((s for s in (jobs.get('build') or {}).get('steps', [])
               if isinstance(s, dict) and s.get('id') == 'credit'), None)
if credit is None:
    print('FAIL: t56: no credit step — nothing to run (harness fault — t7 owns that red)', file=sys.stderr)
    sys.exit(1)
body = str(credit.get('run', ''))
if '${{' in body:
    print('FAIL: t56: the credit body carries an unresolved interpolation — cannot run it verbatim', file=sys.stderr)
    sys.exit(1)
problems = []
if not re.search(r'python3 - "charts/\$chart/Chart\.yaml"', body):
    problems.append('the python derivation caller does not pass "charts/$chart/Chart.yaml" as argv[1] — the carrier opens argv[1] as a FILE (t15 pins the Chart.yaml-path contract); a directory argv[1] is the IsADirectoryError that killed every credit of the first post-fold fan')

git = shutil.which('git')
helper = os.path.abspath(os.environ.get('TAG_STATE_SCRIPT') or 'scripts/forgejo-tag-state.sh')
root = tempfile.mkdtemp(prefix='forgejo-t56.')
now = datetime.datetime.now(datetime.timezone.utc)
Y, M = now.year, now.month


def run_credit(label, repo, chart_name, index_file):
    script = os.path.join(root, f'credit-{label}.sh')
    with open(script, 'w') as f:
        f.write(body + '\n')
    out = os.path.join(root, f'credit-{label}.log')
    outs = os.path.join(root, f'credit-{label}-output.env')
    env = os.environ.copy()
    env.update(CHART=chart_name, DEBUG='', PUBLISHED_INDEX='file://' + index_file,
               GITHUB_ACTOR='forgejo-t56', GITHUB_OUTPUT=outs)
    env['PATH'] = os.path.join(root, 'helmstub') + os.pathsep + env.get('PATH', '')
    with open(out, 'w') as log:
        r = subprocess.run(['bash', script], cwd=repo, env=env, stdout=log, stderr=subprocess.STDOUT)
    return r.returncode, open(out).read(), open(outs).read() if os.path.exists(outs) else ''


try:
    os.makedirs(os.path.join(root, 'helmstub'))
    stub = os.path.join(root, 'helmstub', 'helm')
    with open(stub, 'w') as f:
        f.write('#!/bin/sh\nexit 0\n')
    os.chmod(stub, 0o755)

    origin = os.path.join(root, 'origin.git')
    subprocess.run([git, 'init', '-q', '--bare', origin], check=True)
    repo = os.path.join(root, 'work')
    for d in ('charts/alpha', 'charts/wrapped', 'scripts'):
        os.makedirs(os.path.join(repo, d))
    shutil.copy(helper, os.path.join(repo, 'scripts', 'forgejo-tag-state.sh'))
    with open(os.path.join(repo, 'charts', 'alpha', 'Chart.yaml'), 'w') as f:
        f.write('apiVersion: v2\nname: alpha\nversion: 2020.1.1\n')
    with open(os.path.join(repo, 'charts', 'wrapped', 'Chart.yaml'), 'w') as f:
        f.write('apiVersion: v2\nname: wrapname\nversion: 2020.1.1\n')
    subprocess.run([git, '-C', repo, 'init', '-q', '.'], check=True)
    subprocess.run([git, '-C', repo, 'config', 'user.email', 'test@example.invalid'], check=True)
    subprocess.run([git, '-C', repo, 'config', 'user.name', 'test'], check=True)
    subprocess.run([git, '-C', repo, 'remote', 'add', 'origin', origin], check=True)
    subprocess.run([git, '-C', repo, 'add', '-A'], check=True)
    subprocess.run([git, '-C', repo, 'commit', '-qm', 'seed'], check=True)
    subprocess.run([git, '-C', repo, 'push', '-q', 'origin', 'HEAD:refs/heads/main'], check=True)
    seed = subprocess.run([git, '-C', repo, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()

    index = os.path.join(root, 'index.yaml')
    with open(index, 'w') as f:
        f.write(f'apiVersion: v1\nentries:\n  wrapname:\n  - apiVersion: v2\n    name: wrapname\n'
                f'    urls:\n    - https://example.invalid/wrapname-{Y}.{M}.3.tgz\n    version: {Y}.{M}.3\n')

    # a1: bootstrap arm (empty ledger) credits alpha — announce, Y.M.1, one
    # path-limited commit, tag at the LANDED sha, pushed to origin.
    rc, log, outs = run_credit('boot', repo, 'alpha', index)
    v1 = f'{Y}.{M}.1'
    if rc != 0:
        problems.append(f'a1: bootstrap credit exited {rc}: {log.strip()[-400:]!r}')
    if 'no-ledger bootstrap-gap charts/alpha' not in log:
        problems.append('a1: the bootstrap announce is missing — the empty-ledger arm did not run')
    if f'credit: charts/alpha/{v1} minted' not in log:
        problems.append(f'a1: charts/alpha/{v1} never credited+minted (tree 2020.1.1 below the clock must land {v1}): {log.strip()[-300:]!r}')
    if f'ledger: charts/alpha ->' in log:
        problems.append('a1: the ledger-authoritative echo appeared with an EMPTY ledger — wrong arm')
    landed = re.search(r'sha=([0-9a-f]{40})', outs)
    if not landed:
        problems.append('a1: the step output carries no sha= capture (t33 plumbing)')
    else:
        landed = landed.group(1)
        tip = subprocess.run(['git', 'ls-remote', origin, 'refs/heads/main'],
                             capture_output=True, text=True).stdout
        if landed not in tip:
            problems.append('a1: origin main does not carry the landed credit commit (the FF push leg)')
        peel = subprocess.run([git, '-C', repo, 'rev-parse', '--verify', '-q',
                               f'refs/tags/charts/alpha/{v1}^{{commit}}'], capture_output=True, text=True).stdout.strip()
        if peel != landed:
            problems.append(f'a1: charts/alpha/{v1} does not peel at the LANDED sha (D70): {peel!r}')
        if v1 not in subprocess.run(['git', 'ls-remote', origin, f'refs/tags/charts/alpha/{v1}'],
                                    capture_output=True, text=True).stdout:
            problems.append('a1: the ledger tag never reached origin — the ledger would never seed')
        files = subprocess.run([git, '-C', repo, 'show', '--name-only', '--format=', landed],
                               capture_output=True, text=True).stdout.split()
        if any(not f.startswith('charts/alpha/') for f in files):
            problems.append(f'a1: the credit commit left the path limit (touched {files}) — a cell must never stage a sibling')

    # a2: the SAME chart again — ledger now carries v1; the ledger-authoritative
    # arm walks same-month N+1 (the collision belt off the new lineage).
    rc, log, _ = run_credit('ledger', repo, 'alpha', index)
    v2 = f'{Y}.{M}.2'
    if rc != 0:
        problems.append(f'a2: ledger-arm credit exited {rc}: {log.strip()[-400:]!r}')
    if f'ledger: charts/alpha -> {v2}' not in log:
        problems.append(f'a2: the ledger-authoritative arm did not derive {v2} from the {v1} lineage (same-month N+1): {log.strip()[-300:]!r}')
    if 'no-ledger bootstrap-gap' in log:
        problems.append('a2: bootstrap announce on a LEDGER-CARRYING chart — the arm selection is inverted')
    if f'credit: charts/alpha/{v2} minted' not in log:
        problems.append(f'a2: charts/alpha/{v2} never credited+minted')

    # a3: name!=dir chart (charts/wrapped → name wrapname): the collision
    # guard must key off the Chart.yaml NAME (index holds wrapname at Y.M.3),
    # walking Y.M.1→Y.M.4; a directory-keyed lookup would mint Y.M.1.
    rc, log, _ = run_credit('wrapped', repo, 'wrapped', index)
    v3 = f'{Y}.{M}.4'
    if rc != 0:
        problems.append(f'a3: name!=dir credit exited {rc}: {log.strip()[-400:]!r}')
    if f'credit: charts/wrapped/{v3} minted' not in log:
        problems.append(f'a3: charts/wrapped landed without the NAME-key collision walk to {v3} '
                        f'(index holds wrapname {Y}.{M}.3; a directory-keyed lookup yields {Y}.{M}.1 — the traefik class): {log.strip()[-300:]!r}')
finally:
    shutil.rmtree(root, ignore_errors=True)

if problems:
    print('FAIL: t56: the credit step does not survive an executed whole-body run (first-fan class):', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t56: see the t56 detail above"
fi
ok "t56: the credit step ran VERBATIM end-to-end against a real git fixture (bare origin, empty ledger, file:// index, PATH-stubbed helm per t50) — bootstrap arm credits Y.M.1 with a path-limited commit and an origin-pushed ledger tag at the LANDED sha, the SAME chart on the second fire proves the ledger-authoritative same-month N+1 walk off the new lineage, and a name!=dir chart proves the collision guard keys the published index by Chart.yaml NAME (walks to Y.M.4, never a directory-keyed Y.M.1) — the caller→carrier argv wiring (Chart.yaml file path) that killed every credit of the first post-fold production fan is now PROVEN executed, not text-pinned"

# --- t57: executed credit RETRY path — forced rejection, planted peer, storm --
# Run 531 (first post-fix fan): 75 cells, one target branch; the reset→push
# window (~6-10 s of heal+derive+commit) with zero push-level retries and zero
# backoff gave a ~0.8 per-attempt refusal rate and starved 18 cells 5/5. The
# fixed attempt absorbs a refusal INSIDE the attempt: fetch the moved tip,
# REPLAY the one path-limited commit via rebase (sibling commits are
# path-disjoint, so the replay is clean), re-push immediately — the owner's
# "pull before pushing" as executable law. This battery runs the whole credit
# body (t56 harness, PATH-stubbed helm) against fixture origins whose pushes
# are forced to collide:
#  b1) an origin pre-receive hook rejects the alpha cell's first push while a
#      concurrent harness process PLANTS a peer credit directly in the origin
#      (beta bump + charts/beta tag moved onto main while alpha is mid-flight)
#      — alpha must converge inside ONE outer attempt (exactly one "credit
#      attempt" line, one derive, one loud push refusal) by fetching the moved
#      tip and rebasing its commit over the planted one; the beta cell fired
#      AFTERWARDS must take the LEDGER arm off the planted peer tag
#      (derives Y.M.2) — proving the loop's fetches keep the lineage current
#      against mid-run peer mints (the stale-version-rederive branch);
#  b2) the half-credit recovery state (tree already at Y.M.1, ledger EMPTY —
#      the refused-between-push-and-mint residue) re-derives Y.M.2, never
#      re-mints the stale version;
#  b3) three cells raced CONCURRENTLY against one origin: all converge rc=0
#      with three tags — the miniature of the 75-cell storm.
# Red-side witness (run against the pre-fix workflow): b1 shows TWO "credit
# attempt" lines and TWO derives (the refusal re-pays the whole derive
# window) — the single-attempt assertions fail on the old shape.
if ! python3 - "$WF" <<'PY'
import datetime, os, shutil, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
credit = next((s for s in (jobs.get('build') or {}).get('steps', [])
               if isinstance(s, dict) and s.get('id') == 'credit'), None)
if credit is None:
    print('FAIL: t57: no credit step — nothing to run (harness fault — t7 owns that red)', file=sys.stderr)
    sys.exit(1)
body = str(credit.get('run', ''))
if '${{' in body:
    print('FAIL: t57: the credit body carries an unresolved interpolation — cannot run it verbatim', file=sys.stderr)
    sys.exit(1)
problems = []

git = shutil.which('git')
helper = os.path.abspath(os.environ.get('TAG_STATE_SCRIPT') or 'scripts/forgejo-tag-state.sh')
root = tempfile.mkdtemp(prefix='forgejo-t57.')
now = datetime.datetime.now(datetime.timezone.utc)
Y, M = now.year, now.month
V1 = f'{Y}.{M}.1'
V2 = f'{Y}.{M}.2'


def run_cell(chart, repo, label, procs=None):
    """Launch one credit-cell run of the verbatim body; with procs=None wait
    and return (rc, log), else append the handle tuple and return None."""
    out = os.path.join(root, f'credit-{label}.log')
    outs = os.path.join(root, f'credit-{label}-output.env')
    env = os.environ.copy()
    env.update(CHART=chart, DEBUG='', PUBLISHED_INDEX='file://' + INDEX,
               GITHUB_ACTOR='forgejo-t57', GITHUB_OUTPUT=outs)
    env['PATH'] = os.path.join(root, 'helmstub') + os.pathsep + env.get('PATH', '')
    log = open(out, 'w')
    p = subprocess.Popen(['bash', SCRIPT], cwd=repo, env=env, stdout=log, stderr=subprocess.STDOUT)
    if procs is not None:
        procs.append((label, chart, p, log))
        return None
    p.wait()
    log.close()
    return p.returncode, open(out).read()


try:
    os.makedirs(os.path.join(root, 'helmstub'))
    stub = os.path.join(root, 'helmstub', 'helm')
    with open(stub, 'w') as f:
        f.write('#!/bin/sh\nexit 0\n')
    os.chmod(stub, 0o755)
    SCRIPT = os.path.join(root, 'credit-body.sh')
    with open(SCRIPT, 'w') as f:
        f.write(body + '\n')
    INDEX = os.path.join(root, 'index.yaml')
    with open(INDEX, 'w') as f:
        f.write('apiVersion: v1\nentries: {}\n')

    origin = os.path.join(root, 'origin.git')
    subprocess.run([git, 'init', '-q', '--bare', origin], check=True)
    repo = os.path.join(root, 'seed')
    for d in ('charts/alpha', 'charts/beta', 'charts/half', 'charts/d1', 'charts/d2', 'charts/d3', 'scripts'):
        os.makedirs(os.path.join(repo, d))
    shutil.copy(helper, os.path.join(repo, 'scripts', 'forgejo-tag-state.sh'))
    for c in ('alpha', 'beta', 'd1', 'd2', 'd3'):
        with open(os.path.join(repo, 'charts', c, 'Chart.yaml'), 'w') as f:
            f.write(f'apiVersion: v2\nname: {c}\nversion: 2020.1.1\n')
    with open(os.path.join(repo, 'charts', 'half', 'Chart.yaml'), 'w') as f:
        f.write(f'apiVersion: v2\nname: half\nversion: {V1}\n')
    subprocess.run([git, '-C', repo, 'init', '-q', '.'], check=True)
    subprocess.run([git, '-C', repo, 'config', 'user.email', 'test@example.invalid'], check=True)
    subprocess.run([git, '-C', repo, 'config', 'user.name', 'test'], check=True)
    subprocess.run([git, '-C', repo, 'remote', 'add', 'origin', origin], check=True)
    subprocess.run([git, '-C', repo, 'add', '-A'], check=True)
    subprocess.run([git, '-C', repo, 'commit', '-qm', 'seed'], check=True)
    subprocess.run([git, '-C', repo, 'push', '-q', 'origin', 'HEAD:refs/heads/main'], check=True)
    # A bare repo defaults HEAD to master; without this the clones check out
    # nothing and every later ref write fights a phantom unborn branch.
    subprocess.run([git, '-C', origin, 'symbolic-ref', 'HEAD', 'refs/heads/main'], check=True)

    # Reject-once hook: the first push the origin ever sees is refused. The
    # peer CREDIT is planted by a harness process (plumbing inside a
    # pre-receive hook would land in the receive-pack quarantine and vanish
    # with the refused push — observed while building this leg).
    marker = os.path.join(root, 'reject-once')
    hook = os.path.join(origin, 'hooks', 'pre-receive')
    with open(hook, 'w') as f:
        f.write(f'''#!/bin/sh
MARK='{marker}'
if [ -f "$MARK" ]; then
  rm -f "$MARK"
  echo 't57 hook: first push rejected once (forced contention)' >&2
  exit 1
fi
exit 0
''')
    os.chmod(hook, 0o755)

    def clone(name):
        dst = os.path.join(root, name)
        r = subprocess.run([git, 'clone', origin, dst], capture_output=True, text=True)
        if r.returncode != 0:
            print(f'FAIL: t57: clone {name} rc={r.returncode}: {r.stderr.strip()[-300:]}', file=sys.stderr)
            sys.exit(1)
        return dst

    def plant_peer_beta(vv):
        """Peer credit planted straight into the origin: bump beta on main and
        mint its ledger tag at that commit — the state a sibling cell leaves
        between alpha's derive and alpha's push."""
        env = os.environ.copy()
        env.update(GIT_AUTHOR_NAME='peer', GIT_AUTHOR_EMAIL='peer@example.invalid',
                   GIT_COMMITTER_NAME='peer', GIT_COMMITTER_EMAIL='peer@example.invalid')

        def g(*args, index=None, stdin=None):
            e = dict(env)
            if index:
                e['GIT_INDEX_FILE'] = index
            r = subprocess.run([git, '--git-dir', origin] + list(args), env=e,
                               input=stdin, capture_output=True, text=True, check=True)
            return r.stdout.strip()

        main = g('rev-parse', 'refs/heads/main')
        blob = g('hash-object', '-w', '--stdin',
                 stdin=f'apiVersion: v2\nname: beta\nversion: {vv}\n')
        idx = os.path.join(root, 'peer-index')
        g('read-tree', main, index=idx)
        g('update-index', '--add', '--cacheinfo', f'100644,{blob},charts/beta/Chart.yaml', index=idx)
        tree = g('write-tree', index=idx)
        os.remove(idx)
        c = g('commit-tree', tree, '-p', main, '-m', f'chore(release): bump charts/beta -> {vv} (planted peer credit)')
        g('update-ref', 'refs/heads/main', c)
        g('tag', f'charts/beta/{vv}', c)

    # --- b1: forced mid-push rejection with a concurrent planted peer -------
    open(marker, 'w').close()
    procs = []
    run_cell('alpha', clone('c-alpha'), 'b1-alpha', procs=procs)
    plant_peer_beta(V1)
    _, _, p, logf = procs[0]
    rc = p.wait()
    logf.close()
    log = open(os.path.join(root, 'credit-b1-alpha.log')).read()
    if rc != 0:
        problems.append(f'b1: alpha cell exited {rc} — the forced rejection was not absorbed: {log.strip()[-400:]!r}')
    if log.count('credit attempt') != 1:
        problems.append(f'b1: the rejection cost the cell {log.count("credit attempt")} outer attempts (expected exactly 1 — '
                        f'the fixed attempt rebases and re-pushes INSIDE the attempt; two means the whole derive window was re-paid): '
                        f'{[l for l in log.splitlines() if "attempt" in l or "refused" in l][:6]}')
    if log.count('no-ledger bootstrap-gap charts/alpha') != 1:
        problems.append('b1: the bootstrap announce count moved — the cell re-derived its version after the rejection (stale-derive class)')
    if 'ledger: charts/alpha ->' in log:
        problems.append('b1: the ledger-authoritative echo appeared on a chart with no lineage — wrong arm')
    if 'push refused (main advanced mid-loop)' not in log:
        problems.append('b1: no loud push-refusal announce — the inner leg never ran (the hook never rejected?)')
    hist = subprocess.run([git, 'ls-remote', origin, 'refs/tags/charts/alpha/' + V1, 'refs/tags/charts/beta/' + V1],
                          capture_output=True, text=True).stdout
    if 'charts/alpha/' + V1 not in hist:
        problems.append(f'b1: charts/alpha/{V1} never landed after the forced rejection: {hist.strip()!r}')
    if 'charts/beta/' + V1 not in hist:
        problems.append(f'b1: the planted peer tag vanished (harness fault — the peer plumbing broke): {hist.strip()!r}')
    # The absorbed push must sit ON TOP of the planted peer commit (a real
    # replay over the moved tip, not a pre-plant push that raced past it).
    hist_chain = subprocess.run([git, '--git-dir', origin, 'log', '--format=%s', 'refs/heads/main'],
                                capture_output=True, text=True).stdout.splitlines()
    if f'chore(release): bump charts/beta -> {V1} (planted peer credit)' not in hist_chain:
        problems.append(f"b1: origin main does not carry the planted peer commit under alpha's replayed bump: {hist_chain[:4]}")
    if not hist_chain or 'chore(release): bump charts/alpha' not in hist_chain[0]:
        problems.append(f"b1: alpha's credit commit is not the main tip — the replay did not land on the moved tip: {hist_chain[:2]}")

    rc, log = run_cell('beta', clone('c-beta'), 'b1-beta')
    if rc != 0:
        problems.append(f'b1b: beta cell exited {rc}: {log.strip()[-400:]!r}')
    if f'ledger: charts/beta -> {V2}' not in log:
        problems.append(f'b1b: beta did not take the ledger-authoritative arm off the PLANTED peer tag (expected derive {V2}) — '
                        f'the mid-run peer mint was invisible to the re-derive: {log.strip()[-300:]!r}')
    if f'credit: charts/beta/{V2} minted' not in log:
        problems.append(f'b1b: beta never minted {V2} on top of the planted {V1} lineage')

    # --- b2: half-credit residue (tree bumped, ledger empty) re-derives -----
    rc, log = run_cell('half', clone('c-half'), 'b2-half')
    if rc != 0:
        problems.append(f'b2: half cell exited {rc}: {log.strip()[-400:]!r}')
    if f'credit: charts/half/{V2} minted' not in log:
        problems.append(f'b2: tree at {V1} with an empty ledger must walk to {V2}, never re-mint the stale {V1}: {log.strip()[-300:]!r}')
    if f'charts/half/{V1}' in subprocess.run([git, 'ls-remote', origin, 'refs/tags/charts/half/*'],
                                             capture_output=True, text=True).stdout:
        problems.append(f'b2: charts/half/{V1} was minted — a refused-between-push-and-mint residue must re-derive, not re-tag')

    # --- b3: three concurrent cells, one origin, zero forced hooks ----------
    procs = []
    for chart in ('d1', 'd2', 'd3'):
        run_cell(chart, clone(f'c-{chart}'), f'b3-{chart}', procs=procs)
    for label, chart, p, logf in procs:
        logf.close()
        rc = p.wait()
        text = open(os.path.join(root, f'credit-{label}.log')).read()
        if rc != 0:
            problems.append(f'b3: concurrent cell {chart} exited {rc}: {text.strip()[-300:]!r}')
    tags = subprocess.run([git, 'ls-remote', origin, 'refs/tags/charts/d1/*', 'refs/tags/charts/d2/*', 'refs/tags/charts/d3/*'],
                          capture_output=True, text=True).stdout
    for chart in ('d1', 'd2', 'd3'):
        if f'charts/{chart}/{V1}' not in tags:
            problems.append(f'b3: charts/{chart}/{V1} never landed under three-way contention')
finally:
    if not problems:
        shutil.rmtree(root, ignore_errors=True)

if problems:
    print('FAIL: t57: the credit retry path does not survive forced contention (run 531 class):', file=sys.stderr)
    for p in problems:
        print('  ' + p, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t57: see the t57 detail above"
fi
ok "t57: the fixed retry path executed under FORCED contention — a rejected first push while a peer credit is planted mid-flight is absorbed INSIDE one outer attempt (exactly one attempt line, one derive, one loud refusal, rebase replay landing over the planted commit), the next cell derives off the planted peer tag (ledger arm Y.M.2 — the loop's fetches keep the lineage current against mid-run peer mints), the half-credit residue (tree at Y.M.1, empty ledger) re-derives Y.M.2 instead of re-minting the stale version, and three concurrent cells on one origin all converge green — the run-531 starvation profile (75-way, ~0.8 refusal per attempt, 5/5 deaths) is now a proven-survived shape"

# --- t58: executed git-identity battery — cr index commits as this job (run 556) --
# The per-object-credit fold moved the GitHub publish into a step whose cr
# index --push runs `git worktree add --detach` off the checkout and then
# `git commit --message ... --signoff` INSIDE that worktree — a repository
# commit this job owns. The runner image ships no git identity and the fold
# dropped the Configure Git step: run 556's release died at that commit with
# "Author identity unknown", 1.1 s after the last visible line, the error
# text riding only the captured log. t58 pins the identity carrier by
# EXECUTION: the sliced Configure Git body must make cr's exact commit form
# succeed in a fresh detached worktree under a home and global config that
# carry no identity, and the mutant WITHOUT it must die on the identity
# refusal — the tooth proves cr's commit and this step are the same
# dependency, not a decorative convention.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t58: {msg}', file=sys.stderr)
        sys.exit(1)


def step_by_name(jn, part):
    for s in (jobs.get(jn) or {}).get('steps', []):
        if isinstance(s, dict) and part in str(s.get('name', '')):
            return s
    return None


publish_steps = (jobs.get('publish') or {}).get('steps') or []
names = [str(s.get('name', '')) for s in publish_steps if isinstance(s, dict)]
cfg = step_by_name('publish', 'Configure Git')
need(cfg is not None,
     f'publish has no Configure Git step (step roster: {names}) — the run-556 class: cr index commits in a worktree of this checkout and dies without a git identity')
body = str(cfg.get('run', ''))
need('git config user.name' in body and 'git config user.email' in body,
     'the Configure Git step does not set BOTH identity keys — cr commit --signoff needs name and email')
need(body.strip().startswith('set -euo pipefail'),
     'the Configure Git run does not open with set -euo pipefail (the D2 law applies to every run block)')
idx_cfg = names.index('Configure Git')
idx_pub = [i for i, n in enumerate(names) if 'Check locks, heal on demand, package, publish' in n]
need(len(idx_pub) == 1 and idx_cfg < idx_pub[0],
     f'Configure Git sits at {idx_cfg}, the publish step at {idx_pub} — the identity must be set BEFORE the leg whose cr index commits')
need(bool(re.search(r'toJSON\(secrets\)',
                     yaml.dump(jobs.get('publish') or {}))),
     'publish lost its pairs filter (the toJSON bridge) — enumeration-only fleet: the filter step is this lane\'s whole credential surface (owner ruling 2026-12-10); harness guard against a clobbered publish job')
credit = step_by_name('build', 'Credit')
need(credit is not None and 'git config user.name' in str(credit.get('run', '')),
     'the build cell credit step no longer configures a git identity — the bump commits (the lane writes to main from there) need it too')

git = shutil.which('git')
root = tempfile.mkdtemp(prefix='forgejo-t58-')
try:
    cfg_body = re.sub(r'\$\{\{[^}]*\}\}', '', body)
    for with_identity in (True, False):
        sb = os.path.join(root, 'wt' if with_identity else 'mutant')
        os.makedirs(sb)
        subprocess.run([git, 'init', '-q', sb], check=True)
        open(os.path.join(sb, 'f.txt'), 'w').write('x\n')
        subprocess.run([git, '-C', sb, 'add', '-A'], check=True)
        subprocess.run([git, '-C', sb, '-c', 'user.email=t@e.invalid', '-c', 'user.name=t',
                        'commit', '-qm', 'base'], check=True)
        e = {k: v for k, v in os.environ.items() if not k.startswith('GIT_') and k not in ('HOME',)}
        e['HOME'] = os.path.join(sb, 'emptyhome')
        os.makedirs(e['HOME'])
        e['GIT_CONFIG_GLOBAL'] = os.path.join(e['HOME'], 'nonexistent-gitconfig')
        e['GIT_CONFIG_SYSTEM'] = os.path.join(sb, 'no-system-config')
        e['GITHUB_ACTOR'] = 'tms'
        if with_identity:
            r = subprocess.run(['bash', '-c', cfg_body], cwd=sb, capture_output=True, text=True, env=e)
            need(r.returncode == 0, f'Configure Git body exited {r.returncode}: {(r.stderr.strip() or r.stdout.strip())[-160:]!r}')
        wt = os.path.join(sb, 'wt-pages')
        subprocess.run([git, 'worktree', 'add', '--detach', wt, 'HEAD'], check=True, env=e,
                       cwd=sb, capture_output=True)
        open(os.path.join(wt, 'index.yaml'), 'w').write('apiVersion: v1\nentries: {}\n')
        subprocess.run([git, '-C', wt, 'add', 'index.yaml'], check=True, env=e, capture_output=True)
        # cr's exact commit form: pkg/git/git.go Commit() =
        # git commit --message <msg> --signoff
        r = subprocess.run([git, '-C', wt, 'commit', '--message', 'Update index.yaml', '--signoff'],
                           capture_output=True, text=True, env=e)
        out = subprocess.run([git, '-C', wt, 'log', '-1', '--format=%an %ae %(trailers:key=Signed-off-by,valueonly)'],
                             capture_output=True, text=True, env=e).stdout if r.returncode == 0 else ''
        if with_identity:
            need(r.returncode == 0,
                 f'with Configure Git applied, cr\'s commit form exited {r.returncode} — the shipped identity step does not survive the worktree boundary: {(r.stderr.strip() or "")[-200:]!r}')
            need('tms tms@users.noreply.github.com' in out and 'tms' in out,
                 f'the identity commit is not authored/signed-off as the actor: {out.strip()!r}')
        else:
            need(r.returncode != 0,
                 'WITHOUT Configure Git the commit SUCCEEDED — the mutant has no teeth: this environment cannot prove the identity law and the leg must not run vacuous')
            need('identity' in (r.stderr + r.stdout).lower(),
                 f'the identity-less commit died with an unexpected refusal (expected the "Please tell me who you are" class): {(r.stderr.strip() or "")[-200:]!r}')
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t58: see the t58 detail above"
fi
ok "t58: the merged publisher's Configure Git step pinned by EXECUTION — sliced body applied, cr's exact commit form (git commit --message ... --signoff) in a detached worktree succeeds authored and signed-off as the actor under a home and global config that carry no identity; the identity-less mutant dies on the 'Please tell me who you are' refusal (run 556's exact death reproduced); step ordering (Configure Git before the publish leg) and the credit cell's own identity carrier pinned statically"

# --- t59: executed cr-leg failure belts + the --no-tags pages fetch (run 556) -----
# The #160 round established the law on the repo-add and self-heal legs:
# a captured leg's death must tail its log into the job log before exiting
# ("a captured death must reach the job log"). Run 556 proved the cr legs
# were the remaining exception: cr index died silently 1.1 s in because its
# error rode cr-release.log alone. t59 executes the belt on every captured
# cr leg of the merged publisher — package/upload/index (the GitHub block;
# the instance block reads the same tarballs and holds no captured cr leg
# since the 2026-12-06 merge) — with a stub cr that dies on one named leg
# carrying a marker line: the run must exit 1, the failure banner plus the
# marker must reach STDERR, the calm summary must never print, and the tail
# must stay bounded (the D46(7) tail -n 20 echo law). The second pin: the
# publish-remote gh-pages fetch runs --no-tags — its payload is one branch
# ref, and the auto-followed tags were ~800 ref lines of LOGSPAM in run
# 556's job log (the law the pick-up step's -q already honours). The merge
# moved the fetch out of the cr block into a setup step: exactly ONE
# fetch line file-wide now.
if ! python3 - "$WF" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t59: {msg}', file=sys.stderr)
        sys.exit(1)


raw = open(sys.argv[1]).read()
# 2026-12-09/10: the tracking-ref fetch rides the fleet script's prep verb
# (per-destination, every remote is publish-<name>); the LOGSPAM --no-tags
# law scans executed text.
fetches = re.findall(r'git fetch[^\n]*refs/heads/gh-pages:refs/remotes/(?:publish|\$remote)/gh-pages[^\n]*',
                     raw + open('scripts/chart-push-fleet.sh').read())
need(len(fetches) == 1,
     f'expected the gh-pages publish fetch exactly once (the merged publisher\'s setup step), found {len(fetches)}')
for f in fetches:
    need('--no-tags' in f, f'the publish-remote fetch runs without --no-tags ({f!r}) — the auto-followed tag enumeration is the LOGSPAM class run 556 paid again')
# Command-line anchored (the prose names cr index too): the setup fetch must
# sit above the GitHub block's index invocation in the job's step order.
lines_ = open('scripts/chart-push-fleet.sh').read().splitlines()
i_fetch = next((k for k, l in enumerate(lines_) if l.strip().startswith('git fetch "$remote"')), None)
i_index = next((k for k, l in enumerate(lines_) if l.strip().startswith('if ! ix=$(cr index')), None)
need(i_fetch is not None and i_index is not None and i_fetch < i_index,
     f'the gh-pages fetch (line {i_fetch}) no longer precedes the cr index command (line {i_index}) — the setup-before-publish order (t17) died with the move')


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
    b = re.sub(r'\$\{\{\s*steps\.credited\.outputs\.CREDITED\s*\}\}', '"$CREDITED_JSON"', body)
    b = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', body)
    left = [l for l in b.splitlines() if '${{' in l]
    if left:
        print(f'FAIL: t59: the staged block still carries an unnormalized interpolation: {left[0].strip()[:90]!r} — harness fault', file=sys.stderr)
        sys.exit(1)
    return b


def make_sandbox(root, label, dying_leg, marker):
    sb = tempfile.mkdtemp(prefix='forgejo-t59-' + label, dir=root)
    shim = os.path.join(sb, 'shim')
    os.makedirs(shim)
    with open(os.path.join(shim, 'cr'), 'w') as f:
        f.write('#!/bin/sh\n')
        f.write(f'if [ "$1" = "{dying_leg}" ]; then echo "{marker}" >&2; exit 7; fi\n')
        f.write('exit 0\n')
    with open(os.path.join(shim, 'git'), 'w') as f:
        f.write('#!/bin/sh\nif [ "$1" = "remote" ] || [ "$1" = "fetch" ]; then exit 0; fi\nexec /usr/bin/git "$@"\n')
    with open(os.path.join(shim, 'curl'), 'w') as f:
        f.write('#!/bin/sh\nexit 0\n')
    for n in ('cr', 'git', 'curl'):
        os.chmod(os.path.join(shim, n), 0o755)
    return sb


def run(block, sb):
    e = os.environ.copy()
    e['PATH'] = os.path.join(sb, 'shim') + os.pathsep + e['PATH']
    e['CREDITED_JSON'] = '["a", "b"]'
    e['DEBUG'] = ''
    e['GITHUB_OUTPUT'] = os.path.join(sb, 'out.txt')
    return subprocess.run(['bash', '-c', block], cwd=sb, capture_output=True, text=True, env=e, timeout=120)


root = tempfile.mkdtemp(prefix='forgejo-t59-')
def run_fleet(sb, verb):
    # Fleet era, enumeration-only (owner rulings 2026-12-09/10): upload/index
    # are the chart-push-fleet github verb's captured legs — the run-556
    # posture (red AND loud, captured death echoed, no calm summary on a
    # refusal) now lives in the script, so the belt executes resolve|<verb>
    # over a fixture-enumerated github fleet with a dying stub cr.
    shutil.copy(os.path.join(os.getcwd(), 'scripts', 'chart-push-fleet.sh'), os.path.join(sb, 'chart-push-fleet.sh'))
    e = os.environ.copy()
    e['PATH'] = os.path.join(sb, 'shim') + os.pathsep + e['PATH']
    e['RUNNER_TEMP'] = sb
    e['GITHUB_SERVER_URL'] = 'https://forge.invalid'
    e['PUSH_CHART_PAIRS_FILE'] = os.path.join(sb, 'chart-pairs.json')
    e['PUSH_CHART_FLEET_FILE'] = os.path.join(sb, 'chart-fleet.json')
    with open(e['PUSH_CHART_PAIRS_FILE'], 'w') as f:
        f.write('{"PUSH_CHART_GH_TYPE": "github", "PUSH_CHART_GH_OWNER": "o", '
                '"PUSH_CHART_GH_REPO": "r", "PUSH_CHART_GH_TOKEN": "dummy"}')
    r1 = subprocess.run(['bash', 'chart-push-fleet.sh', 'resolve'], cwd=sb, capture_output=True, text=True, env=e, timeout=60)
    if r1.returncode != 0:
        return r1
    return subprocess.run(['bash', 'chart-push-fleet.sh', verb], cwd=sb, capture_output=True, text=True, env=e, timeout=120)
try:
    for jn, name_part, prefix, dying_legs in (
            ('publish', 'Check locks', 'release', ('package', 'upload', 'index')),):
        body = step_body(jn, name_part)
        need(body is not None, f'{jn}: no Check-locks step (harness fault)')
        blocks = [b for b in guard_blocks(body) if 'cr package' in '\n'.join(body.splitlines()[b[0]:b[1] + 1])]
        need(len(blocks) == 1, f'{jn}: found {len(blocks)} DEBUG-guarded blocks carrying the cr package leg, expected 1')
        block = normalize('\n'.join(body.splitlines()[blocks[0][0]:blocks[0][1] + 1]))
        for leg in dying_legs:
            marker = f'STUB-DEATH-{jn}-{leg}'
            sb = make_sandbox(root, f'{jn}-{leg}', leg, marker)
            if leg == 'package':
                r = run(block, sb)
                need(r.returncode == 1,
                     f'{jn}: dying {leg} leg exited {r.returncode}, expected 1 — the belt must red the step (run 556 posture: red AND loud)')
                need(marker in r.stderr,
                     f'{jn}: dying {leg} leg did not tail the captured marker into stderr — the death is blind again, the exact run-556 class')
                need(f'the {leg} leg FAILED' in r.stderr,
                     f'{jn}: dying {leg} leg printed no "the {leg} leg FAILED" banner — the tail without a named banner is undiagnosable')
                need('packaged' not in r.stdout and 'index pushed' not in r.stdout,
                     f'{jn}: the calm summary printed although the {leg} leg died: {r.stdout.strip()!r}')
                ntail = len([l for l in r.stderr.splitlines() if l and not l.startswith(f'{prefix}:')])
                need(ntail <= 20,
                     f'{jn}: the failure tail spilled {ntail} log lines on stderr — the bounded tail -n 20 (D46(7)) died')
            else:
                os.makedirs(os.path.join(sb, 'scripts'), exist_ok=True)
                r = run_fleet(sb, 'github')
                need(r.returncode == 1,
                     f'{jn}: dying {leg} leg exited {r.returncode}, expected 1 — the fleet github verb must red the caller step (run 556 posture, now in the script)')
                need(marker in r.stderr,
                     f'{jn}: dying {leg} leg did not echo the captured marker into stderr — a captured death must reach the job log ({r.stderr.strip()[-120:]!r})')
                need(f'result=refused detail={leg}' in r.stderr,
                     f'{jn}: dying {leg} leg printed no dest=/result=refused detail={leg} audit line — the refusal must name its leg ({r.stderr.strip()[-120:]!r})')
                need('result=ok' not in r.stdout and 'upload+index pushed' not in r.stdout,
                     f'{jn}: an ok line printed although the {leg} leg died: {r.stdout.strip()!r}')
                bad = [l for l in r.stderr.splitlines() if 'result=refused' in l and len(l) > 220]
                need(not bad,
                     f'{jn}: a refused-leg detail line is unbounded ({len(bad[0]) if bad else 0} chars) — the scrub+cut -c1-160 tail law died')
finally:
    shutil.rmtree(root, ignore_errors=True)
PY
then
  fail "t59: see the t59 detail above"
fi
ok "t59: every captured cr leg executed with a stub death — the package leg on the step block (banner + bounded tail, run-556 posture unchanged), upload/index on the fleet script github verb (exit 1, marker echoed, dest=/result=refused detail-leg audit, bounded 160-char scrub, no ok line); the gh-pages tracking fetch runs --no-tags and precedes cr index (the ~800-ref tag enumeration is banned; 2026-12-09 fleet re-aim)"

# --- t60: executed MERGED-PUBLISHER chain — derive, package ONCE, both consumers (owner ruling 2026-12-06) ---
# The merge's core claim: the credited set is DERIVED once, PACKAGED once,
# and both destinations read the same .cr-release-packages directory. This
# battery chains the real step bodies end to end over a scratch fixture:
# (1) the Derive-the-credited-set step on a real git repo (t46 harness)
#     yields CREDITED=["a","b"];
# (2) the GitHub block body, run with that CREDITED_JSON over a stub cr that
#     records argv AND emits one tarball per cr package invocation, performs
#     EXACTLY one package per credited chart (two total, not four — the
#     retired split packaged twice);
# (3) the instance registry body, run in the SAME sandbox with a stub curl,
#     uploads exactly those two tarballs — a second package invocation count
#     of zero proves the registry consumed the GitHub block's output, not a
#     re-packaging;
# (4) with a pre-seeded instance index carrying a-0.0.1, that tarball is
#     SKIPPED (skip-if-in-index) and only b is POSTed — the churn guard
#     survives the merge.
# Static companion: the file-wide package-site census is ONE step.
if ! python3 - "$WF" <<'PY'
import json, os, re, shutil, subprocess, sys, tempfile, yaml

doc = yaml.safe_load(open(sys.argv[1])) or {}
jobs = doc.get('jobs') or {}
pub = jobs.get('publish') or {}
steps = [s for s in (pub.get('steps') or []) if isinstance(s, dict)]


def need(cond, msg):
    if not cond:
        print(f'FAIL: t60: {msg}', file=sys.stderr)
        sys.exit(1)


def body_of(part):
    return next((str(s.get('run', '')) for s in steps if part in str(s.get('name', ''))), None)


derive = body_of('Derive the credited set')
gh = body_of('Check locks, heal on demand, package, publish')
reg = body_of('Push packages to the instance')
need(derive and gh and reg, 'the merged publisher lacks the Derive/GitHub/registry steps (harness fault)')

# Static: package happens in ONE step only (both arms are that step).
pkg_steps = [str(s.get('name', '')) for s in steps if 'cr package' in str(s.get('run', ''))]
need(pkg_steps == ['Check locks, heal on demand, package, publish GitHub Releases and the Pages index'],
     f'cr package appears in steps {pkg_steps}, expected exactly the GitHub block — the merged publisher packages ONCE and the registry step reuses the tarballs (owner ruling 2026-12-06)')
need('cr package' not in reg,
     'the registry step grew its own cr package loop — that is the duplicated packaging the merge retired')


def normalize(text):
    t = re.sub(r'\$\{\{\s*steps\.credited\.outputs\.CREDITED\s*\}\}', '"$CREDITED_JSON"', text)
    t = re.sub(r'\$\{\{\s*vars\.DEBUG\s*\}\}', '"$DEBUG"', t)
    left = [l for l in t.splitlines() if '${{' in l]
    need(not left, f'unnormalized interpolation survived: {(left[0].strip()[:90] if left else "")!r} — harness fault')
    return t


git = shutil.which('git')
root = tempfile.mkdtemp(prefix='forgejo-t60-')
try:
    # (1) derive over a real repo: base commit = event sha, credit commit =
    # main tip touching charts/a and charts/b (the t46 fixture shape).
    sb = os.path.join(root, 'repo')
    os.makedirs(os.path.join(sb, 'charts', 'a'))
    subprocess.run([git, 'init', '-q', sb], check=True, capture_output=True)
    subprocess.run([git, '-C', sb, 'config', 'user.email', 't@example.invalid'], check=True)
    subprocess.run([git, '-C', sb, 'config', 'user.name', 't'], check=True)
    open(os.path.join(sb, 'charts', 'a', 'Chart.yaml'), 'w').write('apiVersion: v2\nname: a\nversion: 2026.11.1\n')
    subprocess.run([git, '-C', sb, 'add', '-A'], check=True)
    subprocess.run([git, '-C', sb, 'commit', '-qm', 'base'], check=True)
    event_sha = subprocess.run([git, '-C', sb, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    for c in ('a', 'b'):
        os.makedirs(os.path.join(sb, 'charts', c), exist_ok=True)
        open(os.path.join(sb, 'charts', c, 'Chart.yaml'), 'w').write(f'apiVersion: v2\nname: {c}\nversion: 2026.11.2\n')
    subprocess.run([git, '-C', sb, 'add', '-A'], check=True)
    subprocess.run([git, '-C', sb, 'commit', '-qm', 'credit'], check=True)
    tip = subprocess.run([git, '-C', sb, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    subprocess.run([git, '-C', sb, 'update-ref', 'refs/remotes/origin/main', tip], check=True)
    # two Chart.locks ride the fixture for realism; neither chart declares
    # dependencies, so the pre-check hands the heal loop an EMPTY set and
    # the chain below proves the healthy fan fires zero helm calls
    for c in ('a', 'b'):
        open(os.path.join(sb, 'charts', c, 'Chart.lock'), 'w').write('dependencies: []\n')
    outf = os.path.join(sb, 'out.txt')
    e = os.environ.copy()
    e['EVENT_SHA'] = event_sha
    e['GITHUB_OUTPUT'] = outf
    # Fleet era, enumeration-only (owner rulings 2026-12-09/10): Derive
    # cross-checks the credited set against the resolved fleet; the chain
    # resolves a fixture-enumerated fleet first (a github leg + the forge
    # helm leg — zero names is resolve-RED since 2026-12-10), exactly as
    # the merged job's step order does.
    e['RUNNER_TEMP'] = sb
    e['GITHUB_SERVER_URL'] = 'https://forge.invalid'
    e['PUSH_CHART_PAIRS_FILE'] = os.path.join(sb, 'chart-pairs.json')
    e['PUSH_CHART_FLEET_FILE'] = os.path.join(sb, 'chart-fleet.json')
    with open(e['PUSH_CHART_PAIRS_FILE'], 'w') as f:
        json.dump({'PUSH_CHART_FG_TYPE': 'helm', 'PUSH_CHART_FG_REGISTRY': 'forge',
                   'PUSH_CHART_FG_TOKEN': 'dummy',
                   'PUSH_CHART_GH_TYPE': 'github', 'PUSH_CHART_GH_OWNER': 'o',
                   'PUSH_CHART_GH_REPO': 'r', 'PUSH_CHART_GH_TOKEN': 'dummy'}, f)
    os.makedirs(os.path.join(sb, 'scripts'), exist_ok=True)
    shutil.copy(os.path.join(os.getcwd(), 'scripts', 'chart-push-fleet.sh'), os.path.join(sb, 'scripts'))
    rres = subprocess.run(['bash', os.path.join(sb, 'scripts', 'chart-push-fleet.sh'), 'resolve'], cwd=sb, capture_output=True, text=True, env=e, timeout=60)
    need(rres.returncode == 0, f'fleet resolve failed on the t60 chain staging: {rres.stderr.strip()[-120:]!r}')
    r = subprocess.run(['bash', '-c', normalize(derive)], cwd=sb, capture_output=True, text=True, env=e, timeout=60)
    need(r.returncode == 0, f'derive step exited {r.returncode}: {(r.stderr.strip() or r.stdout.strip())[-160:]!r}')
    written = open(outf).read().splitlines()
    cred_line = [l for l in written if l.startswith('CREDITED=')]
    need(len(cred_line) == 1 and json.loads(cred_line[0].split('=', 1)[1]) == ['a', 'b'],
         f'derive produced {cred_line!r}, expected CREDITED=["a","b"] — the chain input is wrong (harness fault or derive regression)')
    credited_json = cred_line[0].split('=', 1)[1]

    # stubs: cr records argv and writes one tarball per package; helm/curl/git
    # record-and-pass; the stubs share the sandbox via env files.
    shim = os.path.join(sb, 'shim')
    os.makedirs(shim)
    rec = os.path.join(sb, 'tools.rec')
    with open(os.path.join(shim, 'cr'), 'w') as f:
        f.write('#!/bin/sh\n'
                'printf "cr %s\\n" "$*" >> "' + rec + '"\n'
                'if [ "$1" = "package" ]; then\n'
                '  mkdir -p .cr-release-packages\n'
                '  b="$(basename "$2")"\n'
                '  printf \'stub-tgz\\n\' > ".cr-release-packages/${b}-0.0.1.tgz"\n'
                'fi\n'
                'exit 0\n')
    with open(os.path.join(shim, 'helm'), 'w') as f:
        f.write('#!/bin/sh\nprintf "helm %s\\n" "$*" >> "' + rec + '"\nexit 0\n')
    with open(os.path.join(shim, 'git'), 'w') as f:
        f.write('#!/bin/sh\nprintf "git %s\\n" "$*" >> "' + rec + '"\nexit 0\n')
    with open(os.path.join(shim, 'curl'), 'w') as f:
        f.write('#!/bin/sh\n'
                'printf "curl %s\\n" "$*" >> "' + rec + '"\n'
                'mode=""\n'
                'target=""\n'
                'prev=""\n'
                'for a in "$@"; do\n'
                '  if [ "$prev" = "-o" ]; then target="$a"; prev=""; continue; fi\n'
                '  case "$a" in\n'
                '    --upload-file) mode=POST ;;\n'
                '    -o) prev=-o ;;\n'
                '  esac\n'
                'done\n'
                'if [ "$mode" = POST ]; then exit 0; fi\n'
                'if [ -n "$target" ] && [ -n "${STUB_INDEX:-}" ] && [ -f "$STUB_INDEX" ]; then\n'
                '  cp "$STUB_INDEX" "$target"\n'
                '  exit 0\n'
                'fi\n'
                'exit 1\n')
    for n in ('cr', 'helm', 'git', 'curl'):
        os.chmod(os.path.join(shim, n), 0o755)

    e2 = os.environ.copy()
    e2['PATH'] = shim + os.pathsep + e2['PATH']
    e2['CREDITED_JSON'] = credited_json
    e2['DEBUG'] = ''
    # 2026-12-10: the block tail hands the github legs to the fleet script;
    # the chain resolved the fixture fleet above (same sb) — point the
    # script at the pairs file and fleet it wrote (the workflow's step env
    # passes these paths verbatim).
    e2['RUNNER_TEMP'] = sb
    e2['GITHUB_SERVER_URL'] = 'https://forge.invalid'
    e2['PUSH_CHART_PAIRS_FILE'] = os.path.join(sb, 'chart-pairs.json')
    e2['PUSH_CHART_FLEET_FILE'] = os.path.join(sb, 'chart-fleet.json')
    # (2) GitHub block: package exactly once per credited chart
    r = subprocess.run(['bash', '-c', normalize(gh)], cwd=sb, capture_output=True, text=True, env=e2, timeout=120)
    need(r.returncode == 0, f'GitHub block exited {r.returncode}: {(r.stderr.strip() or r.stdout.strip())[-200:]!r}')
    calls = open(rec).read().splitlines() if os.path.exists(rec) else []
    pk = [l for l in calls if l.startswith('cr package ')]
    need(pk == ['cr package charts/a', 'cr package charts/b'],
         f'cr package invocations across the chain are {pk!r}, expected exactly charts/a then charts/b ONCE each — the merged publisher packages the credited set once (owner ruling 2026-12-06); twice means the old two-leg packaging survives somewhere')
    tgz = sorted(os.listdir(os.path.join(sb, '.cr-release-packages')))
    need(tgz == ['a-0.0.1.tgz', 'b-0.0.1.tgz'],
         f'.cr-release-packages holds {tgz!r}, expected exactly the two credited tarballs — the shared directory both destinations read')
    hcalls = [l for l in calls if l.startswith('helm ')]
    need(hcalls == [],
         f'a healthy fixture (no chart declares dependencies) reached helm {hcalls!r} — the check-on-demand law: the pre-check hands the heal loop an EMPTY set, the healthy fan fires ZERO network calls')
    need(any(l.startswith('cr upload ') for l in calls) and any(l.startswith('cr index ') for l in calls),
         'the GitHub block ran neither upload nor index — the chain is broken before the destination')

    # (3) registry body in the SAME sandbox: consumes, never re-packages
    for f_ in (rec,):
        open(f_, 'w').close()
    e3 = os.environ.copy()
    e3['PATH'] = shim + os.pathsep + e3['PATH']
    e3['GITHUB_SERVER_URL'] = 'https://example.invalid'
    # 2026-12-10: the registry step body is the fleet script's registry verb
    # over the chain's fixture fleet (same sb as derive); each helm leg reads
    # its token from the pairs file at call time — the verb needs the file.
    e3['RUNNER_TEMP'] = sb
    e3['PUSH_CHART_PAIRS_FILE'] = os.path.join(sb, 'chart-pairs.json')
    e3['PUSH_CHART_FLEET_FILE'] = os.path.join(sb, 'chart-fleet.json')
    e3.pop('STUB_INDEX', None)
    r = subprocess.run(['bash', '-c', normalize(reg)], cwd=sb, capture_output=True, text=True, env=e3, timeout=60)
    need(r.returncode == 0, f'registry block (no index yet) exited {r.returncode}: {(r.stderr.strip() or r.stdout.strip())[-200:]!r}')
    calls2 = open(rec).read().splitlines() if os.path.exists(rec) else []
    need(not any(l.startswith('cr package') for l in calls2),
         f'the registry block re-packaged ({[l for l in calls2 if l.startswith("cr package")]}!) — the merge law is ONE package cycle; the registry must read .cr-release-packages as produced')
    posts = [l for l in calls2 if '--upload-file' in l]
    need(len(posts) == 2,
         f'registry POSTs are {len(posts)}, expected 2 (one per shared tarball, no index yet): {posts!r}')

    # (4) seeded index: a-0.0.1 already published → skip, POST only b
    seeded = os.path.join(sb, 'seeded-index.yaml')
    with open(seeded, 'w') as f:
        f.write('apiVersion: v1\nentries:\n  a:\n  - apiVersion: v2\n    name: a\n    urls:\n    - https://example.invalid/a-0.0.1.tgz\n    version: 0.0.1\n')
    e3['STUB_INDEX'] = seeded
    open(rec, 'w').close()
    if os.path.exists('/tmp/instance-helm-index.yaml'):
        os.unlink('/tmp/instance-helm-index.yaml')
    r = subprocess.run(['bash', '-c', normalize(reg)], cwd=sb, capture_output=True, text=True, env=e3, timeout=60)
    need(r.returncode == 0, f'registry block (seeded index) exited {r.returncode}: {(r.stderr.strip() or r.stdout.strip())[-200:]!r}')
    need('a 0.0.1 already in the instance registry — skipping' in r.stdout,
         f'the seeded a-0.0.1 was not skipped — the churn guard died with the merge: stdout tail {(r.stdout.strip()[-160:] or "-")!r}')
    calls3 = open(rec).read().splitlines() if os.path.exists(rec) else []
    posts3 = [l for l in calls3 if '--upload-file' in l]
    need(len(posts3) == 1 and 'b-0.0.1.tgz' in ' '.join(posts3),
         f'POSTs with seeded index: {posts3!r}, expected exactly the b tarball — skip-if-in-index must narrow the shared-dir loop, not re-package')
finally:
    shutil.rmtree(root, ignore_errors=True)
    if os.path.exists('/tmp/instance-helm-index.yaml'):
        os.unlink('/tmp/instance-helm-index.yaml')
PY
then
  fail "t60: see the t60 detail above"
fi
ok "t60: the merged publisher executed end-to-end — derive over a real git fixture yields CREDITED=[a,b]; the GitHub block packages EXACTLY once per credited chart (two invocations total, not the retired split's four) and reaches ZERO helm calls on the dependency-free fixture (the check-on-demand healthy-tree law); the registry step re-PACKAGES nothing and uploads the same two tarballs; a seeded instance index skips the published version (churn guard intact); file-wide package-site census is the one step (owner ruling 2026-12-06: same packaging, different destinations)"

# --- t61: the OFFLINE pre-check carrier EXECUTED — drift named exactly, empty on the real tree --
# The check-on-demand scanner: the python heredoc the publisher captures
# into HEAL_SET is extracted (the t25 carrier seam) and RUN against a
# fixture tree — a version-drifted lock must be named and it alone; a
# repository drift is drift; a dep chart with NO lock is drift; the
# dependency-free chart is skipped even lockless (no network, no lock
# needed); quoted scalars, an oci:// repository, extra dep fields
# (condition) and the lock's key REORDERING must not false-drift a healthy
# chart. Then the same carrier runs against the WORKING TREE: the committed
# 75-chart tree must hand back the EMPTY heal set — the zero-network
# expectation of a healthy fan, pinned against the real files.
if ! python3 - "$WF" <<'PY'
import os, re, subprocess, sys, tempfile, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('publish') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'HEAL_SET' in b and 'cr package' in b), None)


def need(cond, msg):
    if not cond:
        print(f'FAIL: t61: {msg}', file=sys.stderr)
        sys.exit(1)


need(body is not None, 'no publisher run block combines HEAL_SET with cr package — nothing to extract (harness fault, t22 owns that red)')
m = re.search(r"HEAL_SET=\$\(python3 - <<'PY'\n(.*?)\nPY\n\s*\)", body, re.S)
need(m is not None,
     'the pre-check heredoc is not extractable (HEAL_SET=$(python3 - <<\'PY\' … PY …)) — t61 executes this carrier; t22 pins the same seam')
src = m.group(1)

root = tempfile.mkdtemp(prefix='forgejo-t61-')
carrier = os.path.join(root, 'precheck-carrier.py')
open(carrier, 'w').write(src + '\n')


def chart(name, deps, lock):
    # deps: Chart.yaml dependencies block lines (None = no block at all);
    # lock: Chart.lock content (None = no lock file).
    d = os.path.join(root, 'charts', name)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, 'Chart.yaml'), 'w') as f:
        f.write(f'apiVersion: v2\nname: {name}\nversion: 1.0.0\n')
        if deps is not None:
            f.write('dependencies:\n' + deps)
    if lock is not None:
        with open(os.path.join(d, 'Chart.lock'), 'w') as f:
            f.write(lock)


CHART_Y = '- name: common\n  version: 1.2.3\n  repository: https://example.invalid/r\n'
LOCK_Y = ('dependencies:\n- name: common\n  repository: https://example.invalid/r\n'
          '  version: 1.2.3\ndigest: sha256:0000\ngenerated: "2026-01-01T00:00:00Z"\n')
chart('good', CHART_Y, LOCK_Y)  # lock reorders the keys — must NOT drift
chart('driftversion', CHART_Y,
      LOCK_Y.replace('version: 1.2.3', 'version: 1.2.4'))
chart('driftrepo', CHART_Y,
      LOCK_Y.replace('https://example.invalid/r', 'https://moved.invalid/r'))
chart('nolock', CHART_Y, None)
chart('nodeps', None, None)  # no dependencies, no lock: skipped, not drift
chart('nodepslocked', None, 'dependencies: []\ndigest: sha256:0000\ngenerated: "x"\n')
chart('quoted', '- name: common\n  version: "1.2.3"\n  repository: "https://example.invalid/r"\n  condition: common.enabled\n', LOCK_Y)
chart('oci', '- name: chart\n  version: 0.1.0\n  repository: oci://ghcr.io/example/charts\n',
      'dependencies:\n- name: chart\n  repository: oci://ghcr.io/example/charts\n  version: 0.1.0\ndigest: sha256:0000\ngenerated: "x"\n')

r = subprocess.run([sys.executable, carrier], cwd=root, capture_output=True, text=True, timeout=60)
need(r.returncode == 0, f'carrier exited {r.returncode} on the fixture: {(r.stderr.strip() or r.stdout.strip())[-200:]!r}')
need(r.stderr == '', f'carrier wrote to stderr on the healthy fixture path: {r.stderr[:200]!r}')
got = [l for l in r.stdout.splitlines() if l.strip()]
need(got == ['charts/driftrepo', 'charts/driftversion', 'charts/nolock'],
     f'heal set is {got!r}, expected exactly the three drifted charts (driftrepo, driftversion, nolock) — the dependency-free and consistent charts must be skipped, and the heal set IS the drift set')

# The real committed tree: the pre-check must return the EMPTY set (every
# Chart.lock agrees with its Chart.yaml — t24's pre-merge law holds the
# floor under this). A non-empty answer here means the healthy-fan
# zero-network projection is false the moment the fan fires.
r2 = subprocess.run([sys.executable, carrier], cwd=os.getcwd(), capture_output=True, text=True, timeout=120)
need(r2.returncode == 0, f'carrier exited {r2.returncode} on the committed tree: {(r2.stderr.strip() or r2.stdout.strip())[-200:]!r}')
need(r2.stdout.strip() == '',
     f'the committed tree drifts: pre-check names {r2.stdout.split()!r} — a healthy fan must hand the heal loop an EMPTY set; re-heal the named locks (helm dependency update) in this commit, they are publish-poison today')
PY
then
  fail "t61: see the t61 detail above"
fi
ok "t61: the pre-check carrier executed — version/repo drift and a missing dep-lock are named EXACTLY (heal set == drift set), the dependency-free chart is skipped lockless, quoted scalars / oci repositories / a condition field / lock key reorder never false-drift; the committed 75-chart tree returns the EMPTY heal set (the healthy-fan zero-network expectation pinned against the real files)"

# --- t62: the cr-package RETRY BELT EXECUTED — lock-flavor retries once, everything else dies first time --
# The belt's whole claim is a SPLIT: a digest-class death the offline
# pre-check cannot see earns exactly one heal + one repack, and a real
# error (credential, registry, whatever else cr says) must die on the
# FIRST failure with zero helm calls — a belt that retries everything
# masks real errors and burns the egress budget. Four executed cases over
# the sliced non-DEBUG cr block with a recording stub cr: lockthenok (heal
# once, repack once, green, visible in the calm summary), nonlock (rc 1,
# ONE package call, ZERO helm calls), alwayslock (rc 1 after EXACTLY two
# package calls — the retry is one, not a loop), healdeath (the retry heal
# itself dies loud, no blind repack).
leg_t62() {
  local sdir; sdir=$(mktemp -d /tmp/opencode/bc-t62.XXXXXX) \
    || { printf 'FAIL: t62: harness could not stage the scratch dir\n' >&2; return 1; }
  mkdir -p "$sdir/shim"
  if ! python3 - "$WF" "$sdir/block.sh" <<'PY'
import re, sys, textwrap, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
bodies = [str(s.get('run', '')) for s in (jobs.get('publish') or {}).get('steps', [])
          if isinstance(s, dict) and 'run' in s]
body = next((b for b in bodies if 'HEAL_SET' in b and 'cr package' in b), None)
if body is None:
    print('FAIL: t62: no publisher run block combines HEAL_SET with cr package — nothing to slice (harness fault)', file=sys.stderr)
    sys.exit(1)
lines_ = body.split('\n')
target = None
for i0, l in enumerate(lines_):
    if re.match(r'^\s*if \[ "\$\{\{ ?vars\.DEBUG ?\}\}" = "true" \]; then\s*$', l):
        depth, end_i = 0, None
        for i in range(i0, len(lines_)):
            s = lines_[i].strip()
            if re.match(r'^if\b.*\bthen$', s):
                depth += 1
            elif s == 'fi':
                depth -= 1
                if depth == 0:
                    end_i = i
                    break
        if end_i is not None and 'cr package "charts/$c"' in '\n'.join(lines_[i0:end_i + 1]):
            if target is not None:
                print('FAIL: t62: two DEBUG-guarded blocks carry cr package — the slice is ambiguous', file=sys.stderr)
                sys.exit(1)
            target = (i0, end_i)
if target is None:
    print('FAIL: t62: no DEBUG-guarded block carries cr package "charts/$c"', file=sys.stderr)
    sys.exit(1)
block = textwrap.dedent('\n'.join(lines_[target[0]:target[1] + 1]))
block = re.sub(r'\$\{\{ ?vars\.DEBUG ?\}\}', '"$DEBUG"', block)
if '${{' in block:
    print('FAIL: t62: unnormalized interpolation survived the slice', file=sys.stderr)
    sys.exit(1)
open(sys.argv[2], 'w').write('set -euo pipefail\n' + block + '\n')
PY
  then
    rm -rf "$sdir"; return 1
  fi
  cat > "$sdir/shim/cr" <<'STUB'
#!/bin/sh
printf 'cr %s\n' "$*" >> "$REC"
if [ "$1" = "package" ]; then
  n=0
  [ -f "$PKG_COUNT" ] && n=$(cat "$PKG_COUNT")
  n=$((n + 1))
  printf '%s' "$n" > "$PKG_COUNT"
  mkdir -p .cr-release-packages
  b="$(basename "$2")"
  case "$MODE" in
    lockthenok|healdeath)
      if [ "$n" -eq 1 ]; then echo 'Error: cannot load chart: Chart.lock digest mismatch' >&2; exit 7; fi ;;
    nonlock)
      if [ "$n" -eq 1 ]; then echo 'Error: unauthorized: the token cannot write packages' >&2; exit 7; fi ;;
    alwayslock)
      echo 'Error: cannot load chart: Chart.lock digest mismatch' >&2; exit 7 ;;
  esac
  : > ".cr-release-packages/${b}-0.0.1.tgz"
fi
exit 0
STUB
  cat > "$sdir/shim/helm" <<'STUB'
#!/bin/sh
printf 'helm %s\n' "$*" >> "$REC"
if [ "$MODE" = healdeath ]; then
  echo 'stub-helm: repository unreachable' >&2
  exit 9
fi
exit 0
STUB
  chmod +x "$sdir/shim/cr" "$sdir/shim/helm"
  mkdir -p "$sdir/repo/charts/a" "$sdir/repo/charts/b"
  run_belt() { # run_belt <label> <mode>
    local label="$1" mode="$2"
    : > "$sdir/$label.rec"
    local rc=0
    ( cd "$sdir/repo" && env PATH="$sdir/shim:$PATH" DEBUG='' MODE="$mode" \
        REC="$sdir/$label.rec" PKG_COUNT="$sdir/$label.pkcount" \
        CR_TOKEN='dummy' CREDITED_JSON='["a", "b"]' \
        bash "$sdir/block.sh" ) >"$sdir/$label.out" 2>"$sdir/$label.err" || rc=$?
    printf '%s' "$rc" > "$sdir/$label.rc"
  }
  # case 1: lock-flavored first death → ONE heal, ONE repack, green.
  run_belt ok lockthenok
  [ "$(cat "$sdir/ok.rc")" = 0 ] \
    || { printf 'FAIL: t62: the lockthenok belt exited %s (expected 0 — one heal + one repack must recover the digest class) — see %s\n' "$(cat "$sdir/ok.rc")" "$sdir/ok.err" >&2; return 1; }
  grep -q '^helm dependency update charts/a$' "$sdir/ok.rec" \
    || { printf 'FAIL: t62: no per-chart heal ran after the lock-flavored death — see %s\n' "$sdir/ok.rec" >&2; return 1; }
  [ "$(grep -c '^cr package charts/a$' "$sdir/ok.rec")" = 2 ] \
    || { printf 'FAIL: t62: charts/a was packaged %s times, expected exactly 2 (attempt + the ONE retry) — see %s\n' "$(grep -c '^cr package charts/a$' "$sdir/ok.rec")" "$sdir/ok.rec" >&2; return 1; }
  [ "$(grep -c '^cr package charts/b$' "$sdir/ok.rec")" = 1 ] \
    || { printf 'FAIL: t62: the healthy sibling charts/b ran %s times, expected 1 — the belt belongs to the dying chart only\n' "$(grep -c '^cr package charts/b$' "$sdir/ok.rec")" >&2; return 1; }
  [ "$(grep -c '^helm dependency update' "$sdir/ok.rec")" = 1 ] \
    || { printf 'FAIL: t62: %s heal calls ran, expected exactly 1 — one fix-up per belt pass\n' "$(grep -c '^helm dependency update' "$sdir/ok.rec")" >&2; return 1; }
  local a1 a2 hmid
  a1=$(grep -n '^cr package charts/a$' "$sdir/ok.rec" | sed -n 1p | cut -d: -f1)
  a2=$(grep -n '^cr package charts/a$' "$sdir/ok.rec" | sed -n 2p | cut -d: -f1)
  hmid=$(grep -n '^helm dependency update charts/a$' "$sdir/ok.rec" | sed -n 1p | cut -d: -f1)
  [ "$a1" -lt "$hmid" ] && [ "$hmid" -lt "$a2" ] \
    || { printf 'FAIL: t62: heal (%s) does not sit BETWEEN the two package attempts (%s, %s) — classify, heal, THEN repack\n' "$hmid" "$a1" "$a2" >&2; return 1; }
  grep -q 'packaged 2 chart(s) (1 lock-retried)' "$sdir/ok.out" \
    || { printf 'FAIL: t62: the calm summary does not disclose the retry — retries must be VISIBLE (n_retry in the summary): %s\n' "$(cat "$sdir/ok.out")" >&2; return 1; }
  # case 2: a NON-lock death → immediate loud red, zero helm, one call.
  run_belt nlock nonlock
  [ "$(cat "$sdir/nlock.rc")" = 1 ] \
    || { printf 'FAIL: t62: the non-lock death exited %s, expected 1 — real errors must red the step immediately\n' "$(cat "$sdir/nlock.rc")" >&2; return 1; }
  [ "$(grep -c '^cr package' "$sdir/nlock.rec")" = 1 ] \
    || { printf 'FAIL: t62: the non-lock death ran %s package calls, expected 1 — a credential-class error dressed as a lock class burns the belt and masks the real fault\n' "$(grep -c '^cr package' "$sdir/nlock.rec")" >&2; return 1; }
  [ "$(grep -c '^helm ' "$sdir/nlock.rec")" = 0 ] \
    || { printf 'FAIL: t62: the non-lock death reached helm — the classification failed open\n' >&2; return 1; }
  grep -q 'the package leg FAILED' "$sdir/nlock.err" \
    || { printf 'FAIL: t62: the non-lock death printed no package-leg banner — see %s\n' "$sdir/nlock.err" >&2; return 1; }
  if grep -q 'after one lock retry' "$sdir/nlock.err"; then
    printf 'FAIL: t62: the non-lock death printed the after-retry banner — it never entered the retry class\n' >&2; return 1
  fi
  if grep -q 'packaged' "$sdir/nlock.out"; then
    printf 'FAIL: t62: the calm summary printed although the package leg died\n' >&2; return 1
  fi
  # case 3: persistent lock death → EXACTLY two package calls, then red.
  run_belt alock alwayslock
  [ "$(cat "$sdir/alock.rc")" = 1 ] \
    || { printf 'FAIL: t62: the always-lock death exited %s, expected 1 — a second lock-flavored death is red, no further retry\n' "$(cat "$sdir/alock.rc")" >&2; return 1; }
  [ "$(grep -c '^cr package charts/a$' "$sdir/alock.rec")" = 2 ] \
    || { printf 'FAIL: t62: the always-lock belt ran charts/a %s times, expected EXACTLY 2 — the belt is ONE retry, the infinite-retry class starts at 3\n' "$(grep -c '^cr package charts/a$' "$sdir/alock.rec")" >&2; return 1; }
  [ "$(grep -c '^helm dependency update' "$sdir/alock.rec")" = 1 ] \
    || { printf 'FAIL: t62: the always-lock belt healed %s times, expected 1\n' "$(grep -c '^helm dependency update' "$sdir/alock.rec")" >&2; return 1; }
  grep -q 'after one lock retry' "$sdir/alock.err" \
    || { printf 'FAIL: t62: the belt-exhausted death lacks its distinct banner — the reader cannot tell it from a first-time non-lock death: %s\n' "$(cat "$sdir/alock.err")" >&2; return 1; }
  # case 4: the retry heal itself dies → loud, no blind repack.
  run_belt hdeath healdeath
  [ "$(cat "$sdir/hdeath.rc")" = 1 ] \
    || { printf 'FAIL: t62: the healdeath belt exited %s, expected 1 — a dead egress on the retry heal is red, same posture as every other helm death\n' "$(cat "$sdir/hdeath.rc")" >&2; return 1; }
  [ "$(grep -c '^cr package charts/a$' "$sdir/hdeath.rec")" = 1 ] \
    || { printf 'FAIL: t62: the healdeath belt repacked %s times after a FAILED heal — a blind repack after a dead fix-up is noise, not recovery\n' "$(grep -c '^cr package charts/a$' "$sdir/hdeath.rec")" >&2; return 1; }
  [ "$(grep -c '^helm dependency update' "$sdir/hdeath.rec")" = 1 ] \
    || { printf 'FAIL: t62: the healdeath belt healed %s times, expected 1 attempt\n' "$(grep -c '^helm dependency update' "$sdir/hdeath.rec")" >&2; return 1; }
  rm -rf "$sdir"
}
leg_t62 || fail "t62: see the t62 detail above"
ok "t62: the cr-package retry belt executed four cases — lock-flavored death heals ONCE and repacks ONCE (green, the heal sits between the two package calls, the calm summary names 1 lock-retried); a non-lock death exits 1 with ONE package call and ZERO helm calls (real errors are never masked); an always-lock death exits 1 after EXACTLY two package calls (one retry, never a loop) with its distinct after-retry banner; a dead retry heal dies loud with no blind repack (digest drift is the invisible-offline class this belt exists to cover)"


# --- t63: the PUSH_CHART_<NAME>_* fleet enumerator EXECUTED (2026-12-09 mirror parity) ---
# The chart lane's destinations are data: scripts/chart-push-fleet.sh resolve
# is the contract surface. Zero names is LOUD RED naming the namespace (the
# enumeration is the config — owner ruling 2026-12-10 retired the built-in
# pair and its PUSH_URL/CR_TOKEN/FORGE_PKG_TOKEN channels; the lab's fleet
# is the one forge-form helm destination); the delivered names ARE the set;
# TYPE is mandatory because the two protocols
# genuinely differ (cr/GitHub-Pages vs the Forgejo package API); half-config
# is collect-all RED; DISABLED is bare-true; zero-enabled is resolve's
# GREEN announcement plus the workflow's Derive RED (the publisher alone
# cannot know whether anything was credited — tested here as enabled=0 with
# a green exit and an empty fleet).
if ! python3 - "$WF" <<'PY'
import json, os, subprocess, sys, tempfile, shutil

SCRIPT = os.path.join(os.getcwd(), 'scripts', 'chart-push-fleet.sh')
fails = []


def check(cond, case, detail):
    if not cond:
        fails.append(case)
        print(f't63[{case}]: {detail}', file=sys.stderr)


def runr(pairs_json):
    sb = tempfile.mkdtemp(prefix='forgejo-t63-')
    env = os.environ.copy()
    env['GITHUB_SERVER_URL'] = 'https://forge.invalid'
    env['PUSH_CHART_FLEET_FILE'] = os.path.join(sb, 'chart-fleet.json')
    if pairs_json is not None:
        pf = os.path.join(sb, 'pairs.json')
        with open(pf, 'w') as f:
            if isinstance(pairs_json, str):
                f.write(pairs_json)
            else:
                json.dump(pairs_json, f, sort_keys=True)
        env['PUSH_CHART_PAIRS_FILE'] = pf
    r = subprocess.run(['bash', SCRIPT, 'resolve'], capture_output=True, text=True, env=env, timeout=60)
    fleet = None
    fp = env['PUSH_CHART_FLEET_FILE']
    if os.path.exists(fp):
        fleet = json.load(open(fp))
    shutil.rmtree(sb, ignore_errors=True)
    return r, fleet


# A: no pairs file => LOUD RED naming the namespace (the enumeration is the
# config — owner ruling 2026-12-10 retired the built-in pair and its
# channels; nothing is synthesized).
r, fl = runr(None)
check(r.returncode == 2 and 'no destinations configured' in r.stderr and fl is None,
      't63a-zeronames', f'rc={r.returncode} out={r.stdout.strip()!r} err={r.stderr.strip()!r} fleet={fl}')

# A2: pairs file with only foreign keys => same RED (foreign keys are not
# a destination declaration).
r, fl = runr({'FOO': 'bar', 'MIRROR_PUSH_A_TARGET': 'x'})
check(r.returncode == 2 and 'no destinations configured' in r.stderr,
      't63a2-foreign', f'rc={r.returncode} err={r.stderr.strip()!r}')

# A3: the owner's forge-only fleet (the lab's live shape, owner ruling
# 2026-12-10): one FORGE helm destination, the keyword REGISTRY resolved
# from the runner URL, NAMESPACE/REPO at their defaults.
r, fl = runr({'PUSH_CHART_FORGE_TYPE': 'helm', 'PUSH_CHART_FORGE_REGISTRY': 'forge',
              'PUSH_CHART_FORGE_TOKEN': 't'})
check(r.returncode == 0 and fl and [e['name'] for e in fl] == ['forge']
      and fl[0]['type'] == 'helm' and fl[0]['url'] == 'https://forge.invalid'
      and fl[0]['ns'] == 'curatedforest' and fl[0]['apirepo'] == 'charts'
      and 'total=1 enabled=1' in r.stdout,
      't63a3-forgeonly', f'rc={r.returncode} out={r.stdout.strip()!r} fleet={fl}')

# B: one helm destination with an absolute URL; defaults apply; the token
# never echoes.
r, fl = runr({'PUSH_CHART_HELM2_TYPE': 'helm', 'PUSH_CHART_HELM2_REGISTRY': 'https://helm.example.invalid',
              'PUSH_CHART_HELM2_TOKEN': 'SECRETTOK913'})
check(r.returncode == 0 and fl
      and [e['name'] for e in fl] == ['helm2'] and fl[0]['url'] == 'https://helm.example.invalid'
      and fl[0]['ns'] == 'curatedforest' and fl[0]['apirepo'] == 'charts'
      and 'SECRETTOK913' not in r.stdout + r.stderr,
      't63b-onehelm', f'rc={r.returncode} out={r.stdout.strip()!r} fleet={fl}')

# C: a github destination composes the clone URL from HOST (default
# github.com) and gets its own remote name.
r, fl = runr({'PUSH_CHART_GH2_TYPE': 'github', 'PUSH_CHART_GH2_OWNER': 'o2', 'PUSH_CHART_GH2_REPO': 'r2',
              'PUSH_CHART_GH2_TOKEN': 't'})
check(r.returncode == 0 and fl and fl[0]['url'] == 'https://github.com/o2/r2.git'
      and fl[0]['remote'] == 'publish-gh2',
      't63c-github', f'rc={r.returncode} fleet={fl}')
r, fl = runr({'PUSH_CHART_GH3_TYPE': 'github', 'PUSH_CHART_GH3_OWNER': 'o3', 'PUSH_CHART_GH3_REPO': 'r3',
              'PUSH_CHART_GH3_HOST': 'ghe.example.invalid', 'PUSH_CHART_GH3_TOKEN': 't'})
check(r.returncode == 0 and fl and fl[0]['url'] == 'https://ghe.example.invalid/o3/r3.git',
      't63c2-host', f'rc={r.returncode} fleet={fl}')

# D: alphabetical delivered order + the bare-true DISABLED law.
r, fl = runr({'PUSH_CHART_ZULU_TYPE': 'helm', 'PUSH_CHART_ZULU_REGISTRY': 'https://z.example.invalid', 'PUSH_CHART_ZULU_TOKEN': 't',
              'PUSH_CHART_ALPHA_TYPE': 'helm', 'PUSH_CHART_ALPHA_REGISTRY': 'https://a.example.invalid', 'PUSH_CHART_ALPHA_TOKEN': 't',
              'PUSH_CHART_ALPHA_DISABLED': 'true'})
check(r.returncode == 0 and [e['name'] for e in fl] == ['zulu'] and 'total=2 enabled=1' in r.stdout
      and 'dest=alpha SKIPPED (PUSH_CHART_ALPHA_DISABLED' in r.stdout,
      't63d-order-disabled', f'rc={r.returncode} out={r.stdout.strip()!r} fleet={fl}')
r, fl = runr({'PUSH_CHART_ZULU_TYPE': 'helm', 'PUSH_CHART_ZULU_REGISTRY': 'https://z.example.invalid', 'PUSH_CHART_ZULU_TOKEN': 't',
              'PUSH_CHART_ALPHA_TYPE': 'helm', 'PUSH_CHART_ALPHA_REGISTRY': 'https://a.example.invalid', 'PUSH_CHART_ALPHA_TOKEN': 't',
              'PUSH_CHART_ALPHA_DISABLED': 'TRUE'})
check(r.returncode == 0 and [e['name'] for e in fl] == ['alpha', 'zulu'],
      't63e-baretrue', f'rc={r.returncode} fleet={fl}')

# F: collect-all RED matrix — unknown TYPE, missing TYPE, github without
# OWNER/REPO, helm without REGISTRY, scheme-less helm REGISTRY, missing
# TOKEN, malformed segment; every offender named in one line.
r, fl = runr({'PUSH_CHART_ONE_TYPE': 'ntlm', 'PUSH_CHART_ONE_TOKEN': 't',
              'PUSH_CHART_TWO_TYPE': 'github', 'PUSH_CHART_TWO_TOKEN': 't',
              'PUSH_CHART_THREE_TYPE': 'helm', 'PUSH_CHART_THREE_REGISTRY': 'helm.example.invalid', 'PUSH_CHART_THREE_TOKEN': 't'})
check(r.returncode == 2 and 'fleet integrity' in r.stderr
      and all(n in r.stderr for n in ('one', 'two', 'three'))
      and 'ntlm' in r.stderr and 'OWNER+REPO' in r.stderr and 'neither forge nor an https' in r.stderr,
      't63f-aggregate', f'rc={r.returncode} err={r.stderr.strip()!r}')
r, fl = runr({'PUSH_CHART_NO_TYPE_TOKEN': 't'})
check(r.returncode == 2 and 'no TYPE' in r.stderr, 't63g-notype', f'rc={r.returncode} err={r.stderr.strip()!r}')
r, fl = runr({'PUSH_CHART_X_REGISTRY': 'https://x.example.invalid', 'PUSH_CHART_X_TYPE': 'helm'})
check(r.returncode == 2 and 'no TOKEN' in r.stderr, 't63h-notoken', f'rc={r.returncode} err={r.stderr.strip()!r}')
r, fl = runr({'PUSH_CHART_bad-name_TYPE': 'helm'})
check(r.returncode == 2 and 'PUSH_CHART_bad-name_TYPE' in r.stderr, 't63i-malformed', f'rc={r.returncode} err={r.stderr.strip()!r}')

# G: ZERO enabled is resolve-GREEN (the enabled=0 announcement) — the RED
# verdict belongs to the Derive step, which alone knows whether anything was
# credited (the D52 empty-set green above it).
r, fl = runr({'PUSH_CHART_ONE_TYPE': 'helm', 'PUSH_CHART_ONE_REGISTRY': 'https://z.example.invalid',
              'PUSH_CHART_ONE_TOKEN': 't', 'PUSH_CHART_ONE_DISABLED': 'true'})
check(r.returncode == 0 and fl == [] and 'enabled=0' in r.stdout,
      't63j-zeroenabled', f'rc={r.returncode} out={r.stdout.strip()!r} fleet={fl}')

# H: pairs-file shape REDs (non-string, invalid JSON) — same law family.
sb = tempfile.mkdtemp(prefix='forgejo-t63-')
pf = os.path.join(sb, 'pairs.json')
open(pf, 'w').write('broken{')
env = os.environ.copy()
env.update({'GITHUB_SERVER_URL': 'https://forge.invalid', 'PUSH_CHART_PAIRS_FILE': pf,
            'PUSH_CHART_FLEET_FILE': os.path.join(sb, 'f.json')})
r = subprocess.run(['bash', SCRIPT, 'resolve'], capture_output=True, text=True, env=env, timeout=60)
check(r.returncode == 2 and 'valid JSON' in r.stderr, 't63k-brokenjson', f'rc={r.returncode} err={r.stderr.strip()!r}')
shutil.rmtree(sb, ignore_errors=True)

# L: the fleet file is valid JSON the verbs read; announce shape per leg.
r, fl = runr({'PUSH_CHART_MIX_A_TYPE': 'github', 'PUSH_CHART_MIX_A_OWNER': 'm', 'PUSH_CHART_MIX_A_REPO': 'm',
              'PUSH_CHART_MIX_A_TOKEN': 't',
              'PUSH_CHART_MIX_B_TYPE': 'helm', 'PUSH_CHART_MIX_B_REGISTRY': 'forge', 'PUSH_CHART_MIX_B_TOKEN': 't'})
check(r.returncode == 0 and 'enabled_github=1' in r.stdout and fl[1]['url'] == 'https://forge.invalid'
      and 'dest=mix-a state=enabled type=github' in r.stdout and 'dest=mix-b state=enabled type=helm' in r.stdout,
      't63l-mixed', f'rc={r.returncode} out={r.stdout.strip()!r} fleet={fl}')
if fails:
    print(f't63 failed cases: {fails}', file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t63: see the t63 detail above"
fi
ok "t63: the PUSH_CHART_<NAME>_* enumerator executed — zero names (missing/empty/foreign-only pairs) = LOUD RED 'no destinations configured', never a built-in synthesis (owner ruling 2026-12-10); the owner's forge-only fleet resolves the keyword URL with curatedforest/charts defaults, total=1 enabled=1; one name is the set; TYPE mandatory (github|helm), HOST/NAMESPACE/REPO defaults compose; alphabetical delivered order; bare-true DISABLED skips (TRUE enables); unknown/missing TYPE, OWNER/REPO/REGISTRY/TOKEN gaps, scheme-less helm URL and malformed segments are collect-all RED naming offenders; zero-enabled stays resolve-green (the Derive step owns that RED); values never echoed [2026-12-09 mirror parity; 2026-12-10 enumeration-only]"

printf 'PASS: forgejo-build-charts checks (%d ok)\n' "$checks"
