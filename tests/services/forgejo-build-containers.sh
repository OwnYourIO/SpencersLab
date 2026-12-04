#!/usr/bin/env bash
# Offline contract suite for the cf-6 Forgejo container-build pipeline: the
# static invariants of .forgejo/workflows/build-containers.yaml +
# scripts/forgejo-container-detect.sh, the GitHub fallback
# .github/workflows/docker-build.yaml, the repo-wide guard sweep over
# .forgejo/workflows/, and the detection-contract doc pins. Run -2 hardening
# (2026/2026-11-cf-6-feat-forgejo-container-builds-2); run -5 marker teeth
# (2026/2026-11-cf-6-debug-detect-rerun). Shape follows
# tests/services/forgejo-main-sync.sh; the per-leg selection follows
# tests/pipeline-models/surface.sh.
#
# AC trace — run 0 base (superseded where run -1 re-authored): t1[AC1] t2[AC2]
# t4[AC3] t6[AC8] t10/t11[review r1 majors 1-2; run -1 generalizes t11 per
# registry side] d1-d8[AC6]; x2[AC2 offline half] x3[AC3] x4[AC1 scope fence].
# Run -1: t3/t5/t7/t8/t9 + r1-r5 [C02 AC2-AC5 — ROLE membership guards, the
# dual-registry mirror, union-max N]; x1 [C03 AC1-AC4 — commented-out trigger
# restore]; g1 [C04 — repo-wide no-URL/membership sweep].
# Run -2: t12-t15 + d9-d15 [C01 — pinned checkout depth, payload-accessor bytes,
# the loud empty/fallback postures, the wide-range and merge-base fixtures, the
# echo that makes a nothing-built run legible]; x5 [C03 — the detection contract
# pinned in the gated docs].
# Run -5 (cf-6-debug-detect-rerun C01, plan 2026-11-25-feat-containers-built-marker):
# t13/t14 re-pin + t16/t17 (new) + d16-d19 (new) [AC1-AC9 — the O2 last-built
# marker: push base chain marker→tip-only→before with the A5 die first, the
# the shared-marker fence and its executed law (round-5 C15 moved the
# advance-marker job and its tolerance battery to forgejo-main-sync.sh —
# this file pins zero-writer fences, the resolver leg stays), the resolver's
# absent/present/orphan/garbage shapes, the verified-empty info posture, and the
# marker-missing fallback regression pin]; x5 re-pin (the marker..sha trio
# vocabulary, same-commit parity law). AC11 (`docker build
# => no-daemon, CI-deferred`, cf-77) is a RESULT-line contract, never a build
# test: this workspace has no docker daemon and the live Forgejo run on infra
# is the authoritative build test — no leg here fakes one.
# cf-159 C07 (D21/D26): the dispatch input RENAMES containers→select (the
# lane stays the escape hatch), the detect env unifies MANUAL_CONTAINERS→
# SELECT, workflow_call gains inputs.select, and the executed grammar moves
# into d6 + new d23/d24 (comma-split + per-item trim, case-strict all-token,
# base=all-input with the marker DIFF bypassed but the D54 write law
# untouched, blank byte-for-behavior, the PR arm select-blind). t2/t13/
# t14-staging re-aim with it; d21's admitted red is unrelated (the recorded
# class).
# cf-159 C26 (D66 rulings 2/3, D67-D70, D76): the CONTAINERS JOIN the git-tag
# ledger. The per-cell calendar N derives from the object's OWN
# containers/<name>/* ledger (the detect job resolves it ONCE into the nmap
# job output — the t12 shallow-build wall decides the home); the ghcr+forge
# registry UNION-MAX N-walk DIES (registries become checked, not read — D69)
# and the bounded per-side manifest belt SURVIVES (the publish-green/mint-red
# guard); the registry trio :yy.mm.N/:latest/:main pushes stay byte-frozen; a
# NEW FINAL build-release step mints containers/<name>/<20yy.M.N> at the
# EVENT sha on green (D70 — containers mint no commits, so bump_sha is dead
# vocabulary on this lane) and the PR lane mints NOTHING (C26-D4). next-n
# dies with its caller (C26-D5): d7 DIES (its id stays retired, never
# renumbered), t15's || true exemption dies with it. Detection stays
# marker-fed THIS chunk (C27 flips it; d16-d22 VERIFY, d21 stays the ONLY
# admitted red). Order law the legs pin: changed-set resolve → build matrix →
# push order (ghcr-first, walks before the first push) → mint AFTER the green
# publish. Designed-red at authoring (dev lands): t8 t11 t12 t15 r2 t20 t21
# t22 t23 t24 x5; VERIFY legs (green before AND after dev): t5b t13 t14 t19
# t16-t18 r3 r4 r5 d-series-minus-d7 x1-x4 g1. The x3/x5 doc legs re-aim
# with the SKILL Calendar-N law + rulesync/AGENTS re-truth (pairing law D77;
# docs are dev's scope — the ledger markers are the designed-red target).
#
# Subset discipline (plan Commands):
#   - Run -2 gates: C01 `t d` — 30 ok; C02 `g1` (paired with cf-135's suites,
#     which live in other files); C03 `x` — 5 ok; the set was 41 ok.
#   - Run -5 gates: C01 `t d` — 36 ok; C03 `x` — 5 ok; final: the full set —
#     47 ok. Handoff (pre-DEV) posture in the red note below.
#     Group selectors are SEPARATE argv words (`... t d`); a quoted `'t d'`
#     dies as one unknown id — the parser takes argv per id. The legacy `c02`
#     alias is run -1's `t d r` subset and is not a run -2 gate.
#   - cf-159 C26 wave: full set is 59 legs (d7 retired at C26 — its id is
#     guarded LOUD in the parser, never renumbered). The C26 gate:
#     `t d r` covers the ledger fold; the five new executed/static ledger legs
#     are t20 (nmap output contract), t21 (nmap over a seeded scratch ledger),
#     t22 (belt + order on stub shims), t23 (mint posture on real tags),
#     t24 (PR-lane and sentinel-fire zero-mint). At authoring 47 ok / 11 red /
#     d21's standing admitted red; at the landing tree 58 ok + d21 alone.
#   - t/d legs read only build-containers.yaml + the detector (scratch git
#     fixtures under /tmp/opencode for d-legs, and for t14's behavioral half,
#     which EXECUTES the shipped detect-step run body against the shipped
#     detector; t17 also stages the resolver and advance step bodies and runs
#     them against a scratch BARE "origin" — a file-transport local repo, so
#     the executed legs stay offline); r legs read only
#     build-containers.yaml; x legs read only docker-build.yaml, renovate.json
#     and the gated docs; g1 sweeps .forgejo/workflows/. No leg reads a file
#     outside its chunk's set.
#
# Red posture (run -5 authored-red set against the pre-change tree — the marker
# implementation does not exist yet): RED = t13 (env is six keys today, the pin
# is seven), t14 (the echo names no MARKER_SHA), t16/t17 (the advance job and
# the resolver step are absent), x5 (the gated docs still say before..sha only),
# d16/d17 (today the script ignores MARKER_SHA and answers before..sha), d19
# (a garbage marker answers green today) — 8 red / 39 ok at handoff; the `t d`
# subset 29 ok / 7 red, the `x` subset 4 ok / 1 red. d18 (marker-missing
# fallback == today) and every pre-existing leg are green-at-authoring and must
# stay green to the landing tree (47 ok / 0 red post-DEV+docs). Run -2's lesson
# stands: a pin no mutation reddens is a vacuous leg — report it, do not ship
# it; the run -5 mutation battery lives in /tmp/opencode/cf6-detect-marker-sweep.
# Run -1's posture stands: t1/t2/t4/t6/t10, d1-d8, x2-x4 are byte-stable green
# across the run, and the FULL suite is green only after the last chunk. A FAIL
# line that names no artifact is a harness fault: report it, do not work around
# it.
#
# Pins and their why:
#   - t14 has a behavioral half because a text pin cannot see a silently
#     reverted exemption: C01 round 1 shipped the empty-set warning WITHOUT
#     the owner's before == sha exemption and every static clause stayed
#     green (review caught it by running the step). The leg runs the shipped
#     run body under eight faithful env shapes and asserts which arms warn —
#     scope pinned, spelling free (the compound line may read any way bash
#     allows; run -1's r5 over-fitting lesson). Run -5 keeps the shipped five
#     as the marker-MISSING bootstrap proofs (they must stay byte-equivalent
#     to the shipped posture, AC2) and adds three marker scenarios:
#     marker==sha and a chart-only marker range exit with the verified-empty
#     info line and no annotation, and a marker-set non-empty run names the
#     marker value in the echo.
#   - run -5 pin disciplines:
#       - d18 is the plan's "fallback == today" proof: green at authoring and
#         green on the landing tree, it byte-compares the marker-unset and
#         marker-empty calls so a marker-missing run cannot drift from the
#         shipped answers. Its base=before clause is CONDITIONAL (pin the
#         token's content when present, never its presence): the shipped echo
#         carries no base= token yet, so an unconditional clause would add a
#         ninth authoring red — the chunk's authored-red table is law at 8,
#         and d16's unconditional base=marker carries the token's existence.
#       - the verified-empty info line is pinned by the stable token "verified
#         empty" (OQ-3's proposed wording "changed set verified empty:
#         marker..sha"), never by the whole line: a fresh owner ruling on the
#         wording re-pins this token; the POSTURE (plain echo, no ::warning::,
#         no ::notice::) is what AC3 demands and what the scenarios prove.
#       - t16's force-form scan (no -f, --force, --force-with-lease, no '+'
#         refspec prefix) runs on the push STATEMENTS, and the no-secrets scan
#         on the whole job: the ban is on the command the runner executes —
#         a comment may explain why the guard is git's own refusal without
#         quoting a flag into a red leg. t17 proves the refusal EXECUTED
#         against a scratch remote (plan design 4): the text pin is the shape,
#         the executed leg is the law.
#       - t17 stages the resolver/advance step bodies like t14 stages the
#         detect body, and normalizes ONLY the `${{ forgejo.event_name }}`
#         interpolation into the scenario's event while also exporting
#         EVENT_NAME: the offline run cannot be a Forgejo engine, and both
#         spellings the chunk allows (inline interpolation, env: mapping)
#         execute the same arm. Unknown `${{ ... }}` tokens stay unexpanded —
#         a body that needs the real engine to run is a body t17 cannot audit,
#         and it reddens loudly rather than quietly.
#       - t5/r1 keep their green-at-authoring status with a subtraction form:
#         the job-id set minus an OPTIONAL advance-marker must equal the C02
#         trio — the pre-change tree passes, the landing tree passes, and a
#         foreign, renamed or misnamed fourth job (advance_marker included)
#         reddens both. r1's three if: byte-pins stay exactly as run -2 shipped
#         them; every advance-job posture (condition clauses, needs pair,
#         checkout depth, push bytes, no-force, no-secrets, ref exclusivity) is
#         t16's authored-red contract instead, so the chunk's 8-leg red table
#         holds and the "unchanged-expectation legs stay green" bar holds on
#         both trees.
#   - run -2's d11/d12/d13/d15 read stdout AND stderr AND the exit code (the
#     detect_capture helper): the fallback annotation, the A5 die, the 128
#     propagation and RP19's endpoint-line-before-merge-base all live on
#     channels detect_in cannot see. stdout must stay exactly the one JSON
#     line (the channel law, RP5) — that is why these legs byte-check stdout
#     separately instead of only its content.
#   - d14/d15 pin the OWNER-RULED B5 shape (merge-base, hand-rolled — the
#     `git diff --merge-base` flag would need git >= 2.43 and the runner
#     image's git is unverified, OQ-b/OQ-g), measured on fix4: BASE=M HEAD=H
#     => ["beta"], not the two-dot ["alpha","beta"]; an unrelated base/head
#     pair exits non-zero (measured 1, git merge-base writing nothing) where
#     two-dot quietly answered a set. Red-by-design, not a regression claim
#     against run 0's shipped arm.
#   - d12 pins non-zero, not a number: the A5 exit code is dev's choice (OQ-m
#     answered that way deliberately); the prototype's die-2 is not a pin.
#   - x5 keys on stable markers, never line numbers (x3's discipline): the
#     CONTRACT vocabulary (before..sha range / merge base / first push /
#     tip-only / announced / fetch-depth: 0) is agreed with C03 in the chunk
#     file, and the negative clause exists because on v15.0.10 + runner
#     v13.2.0 the new lines are job-log text — no gated doc may promise an
#     annotation render (RESEARCH §7.2/§7.3).
#   - pyyaml: YAML 1.1 resolves the bare `on:` key to boolean True, so trigger
#     legs read doc.get(True) or doc.get('on'); asserting the string key alone
#     would redden a correct file (main-sync precedent).
#   - x1's raw trigger grep is scoped to the `on:` block: the plan-Commands
#     verbatim `^[[:space:]]*(push|pull_request):` false-reds on the
#     docker/build-push-action `push:` INPUT key deep in the (kept) job body
#     (~L139) — that line is not a trigger, and it stays the blessed false
#     positive. The parsed `on:` key-set is the authoritative inertness
#     assertion; the commented-text checks pin a WHOLE block (parent plus
#     commented branches/paths children) so a matching phrase in an unrelated
#     comment cannot satisfy them; and the parse is what reddens the
#     half-commented shape — a commented parent with live children raises
#     ParserError (EXPLORE §7.2 replayed both shapes).
#   - r1 pins the fromJSON ban where the OQ-2 owner ruling puts it: fromJSON
#     may not guard (no fromJSON in any if:) and never evaluates a vars.*
#     value. The matrix keeps its fromJSON over the DETECTOR output (C02 Tasks
#     carry it over byte-stable): it parses a JSON array the workflow itself
#     emits, so it cannot error the way an instance-set ROLE value would.
#   - r3 attributes every docker push to a registry arm by the ghcr/forge
#     token in the push line or its enclosing for: list — the only static
#     shape that pins RD8's arm order; unattributable pushes fail the leg.
#   - Reads, walks and push chains carry the same ghcr/forge naming token
#     (t11's per-side tolerance branches, r2's both-lists-before-push, r3's
#     push attribution, r5's scheme-strip derivation): the per-side variables
#     are named ghcr_*/forge_* so the static legs tell the two registry arms
#     apart without a live run — the vars.PUSH_URL_{GH,DEV} naming precedent
#     from main-sync. t8 follows each side's PUSH CHAIN (its docker push
#     statements, their enclosing for: lists, and the variables those reach):
#     naming forge_latest is not proof forge pushes :latest — only a chain
#     that reaches the image prefix and all three tags is (a per-step
#     co-presence check let a calendar-only forge arm through).
#   - r5 blesses a scheme'd URL in exactly three places: inside a
#     `${VAR#https://}` strip fragment, on the public ghcr.io endpoint, and
#     directly in front of the per-side forge_* host variable
#     (`https://$forge_registry/v2/...`). The middle ground the first version
#     banned is the only correct one: the strip alone yields `host/` because
#     setting.AppURL is code-guaranteed to end in `/`, while a scheme-less
#     `"$host/v2/..."` makes curl default to http — shipping the write:package
#     PAT in cleartext on every release run. A hard-coded instance host (with
#     or without a scheme), any `https://` in an `if:`, a strip fragment used
#     as a guard predicate, and a scheme-less `<forge host var>/v2/...` read
#     stay red. Only the API path is scheme-pinned: docker logins and image
#     refs take a bare hostname/repository, so a scheme there would be an
#     invalid reference the leg must not force.
#   - x2 is the pure parse/regex half of the Renovate contract. The behavioral
#     half — dev-renovate validate_config + test_package_rules on renovate.json
#     (rule decides on ghcr.io/ownyourio/wekan-mcp, not on llama-swap) — stays
#     an MCP duty of the dev/review sessions per the plan's Commands section;
#     this suite never needs the network or the renovate binary.
#   - d8's expectations follow the D5/C01 sanitizer spec (lowercase, `/`->`-`,
#     remaining chars outside [a-z0-9._-] ->`-`, collapse repeated dashes,
#     cap <=128), so `My_Branch` keeps its underscore: `_` IS in the class.
#   - t8 reads the tag arms per JOB (build-release / build-pr): run -1's
#     event split makes the arms disjoint by construction (C02 AC5), so no
#     bash case/if archaeology is left to interpret. Runtime tag behavior is
#     live-fire (infra, post-merge H7), per the chunk.
#   - t10/t11 pin composition facts, not live behavior: echo $(...) discarding
#     an exit status is a bash reporting rule, and a registry answering 403
#     (ghcr) or 404 NAME_UNKNOWN (forge) for a never-pushed image is registry
#     behavior — no live probe belongs to them and the no-network rule bars
#     probing registries anyway.
#
# Round 5 (2026-11-26, chunks/C14.md; D53/D54): the marker ref becomes the
# SHARED ci/last-built branch (name FINAL per owner F1), so t16/t17 ride the
# rename and the advance body grows the shared-branch tolerance: the plain
# push stays the first verb, a refusal CLASSIFIES (fetch + merge-base
# --is-ancestor: marker past this run's endpoint = skip-green info, diverged
# = RED naming both sides — non-FF is no longer itself the signal, D54).
# t16's exclusivity walk INVERTS to a builder allow-set — the ref may live
# in the C14-era two-workflow set (C15 re-aims
# the three-file set; card #56 joins by extending it). Red posture after
# this wave: t16/t17 red for the ref rename + tolerance body the C14 dev
# wave lands; the d-legs and t13's env map stay byte-true (the detect
# script is ref-agnostic and push-gated until C15).
#
# Constraints: no network; no actionlint/hadolint/yamllint (not installed —
# never invoked here); no pytest and no helm (no chart test rides this ticket);
# needs python3+pyyaml and git on PATH.
#
# Run from anywhere in the worktree (groups as separate argv words, never
# quoted together):
#   bash tests/services/forgejo-build-containers.sh              # full set — 47 ok at run end
#   bash tests/services/forgejo-build-containers.sh t d          # C01 gate — 36 ok
#   bash tests/services/forgejo-build-containers.sh g1           # C02 gate leg (cf-135 suites are separate files)
#   bash tests/services/forgejo-build-containers.sh x            # C03 gate — 5 ok
#   bash tests/services/forgejo-build-containers.sh c02          # run -1's t d r alias, not a run -2 gate
#   bash tests/services/forgejo-build-containers.sh t16 t17 d16  # per-leg (run -5)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${BUILD_CONTAINERS_WF:-.forgejo/workflows/build-containers.yaml}"
HELP="scripts/forgejo-container-detect.sh"
GHB=".github/workflows/docker-build.yaml"
HELP_ABS="$PWD/$HELP"

checks=0
FAILED=0

TMP=$(mktemp -d /tmp/opencode/forgejo-build-containers-test.XXXXXX) || { echo 'harness: mktemp failed' >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
group_t() { for i in 1 2 3 4 5 5b 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do WANT["t$i"]=1; done; }
group_d() { for i in 1 2 3 4 5 6 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do WANT["d$i"]=1; done; }
group_x() { for i in 1 2 3 4 5; do WANT["x$i"]=1; done; }
group_r() { for i in 1 2 3 4 5; do WANT["r$i"]=1; done; }
group_g() { WANT[g1]=1; }
if [ "$#" -eq 0 ]; then
  group_t; group_d; group_x; group_r; group_g
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    case "$lc" in
      t)   group_t ;;
      d)   group_d ;;
      x)   group_x ;;
      r)   group_r ;;
      g)   group_g ;;
      c02) group_t; group_d; group_r ;;
      d7) printf 'FAIL: d7 is RETIRED at cf-159 C26 — the next-n verb died with the registry N-derivation (D66 ruling 3, C26-D5); the id stays retired, never renumbered. Ledger-era replacements: t20-t23.\n' >&2; exit 2 ;;
      t5b|t2[0-4]|t1[0-9]|t[1-9]|d2[0-4]|d1[0-9]|d[1-9]|x[1-5]|r[1-5]|g1) WANT["$lc"]=1 ;;
      *) printf 'FAIL: unknown check id %s (expected t1..t24 + t5b, d1..d24 minus retired d7, x1..x5, r1..r5, g1, or groups t d x r g c02)\n' "$a" >&2; exit 2 ;;
    esac
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
run_leg() {
  local id="$1" fn="$2"
  want "$id" || return 0
  if ! "$fn"; then FAILED=$((FAILED + 1)); fi
}

# --- C01 workflow legs (t1-t17): .forgejo/workflows/build-containers.yaml ----

leg_t1() {
  [ -f "$WF" ] || { printf 'FAIL: t1: %s does not exist (C01 creates it)\n' "$WF" >&2; return 1; }
  python3 -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' "$WF" \
    || { printf 'FAIL: t1: %s does not parse as YAML\n' "$WF" >&2; return 1; }
  [ -f "$HELP" ] || { printf 'FAIL: t1: %s does not exist (C01 creates it)\n' "$HELP" >&2; return 1; }
  bash -n "$HELP" || { printf 'FAIL: t1: bash -n %s is not clean\n' "$HELP" >&2; return 1; }
  ok "t1: $WF exists and parses; $HELP exists and is bash -n clean [C01 AC1]"
}

leg_t2() {
  [ -f "$WF" ] || { printf 'FAIL: t2: %s does not exist (C01 creates it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

path = sys.argv[1]
doc = yaml.safe_load(open(path))
trig = doc.get(True) or doc.get('on')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t2: {msg}', file=sys.stderr)
        sys.exit(1)


need(isinstance(trig, dict), 'no top-level on: mapping')
# C15 §A: the push arm dies with owner directive 4 (main-sync calls this
# workflow); the PR arm (dev-role pr-<branch>-<sha> lane) and the dispatch
# rebuild hatch stay byte-frozen, and workflow_call is the new sibling.
need(set(trig) == {'pull_request', 'workflow_dispatch', 'workflow_call'},
     f'on: keys are {sorted(map(str, trig))}, expected exactly pull_request + workflow_dispatch + workflow_call (C15/D56: the boundary of directive 4 is the push arm ALONE — a dropped PR or dispatch arm is out of scope, a surviving push arm keeps the pre-call era)')
for name in ('pull_request',):
    blk = trig[name] if isinstance(trig[name], dict) else {}
    need(bool(blk), f'{name}: trigger is not a mapping')
    need(blk.get('branches') == ['main'],
         f'{name}.branches is {blk.get("branches")!r}, expected exactly [main]')
    need('containers/**' in (blk.get('paths') or []),
         f'{name}.paths is {blk.get("paths")!r}, expected to contain containers/**')
wd_inputs = (trig['workflow_dispatch'] or {}).get('inputs', {})
inp = wd_inputs.get('select')
need(isinstance(inp, dict) and inp.get('type') == 'string' and inp.get('default') == '',
     f'workflow_dispatch input select is {inp!r}, expected a string input with default "" (C07 Task 3: the old containers input is RENAMED select — the lane stays the escape hatch, the NAME unifies)')
need('containers' not in wd_inputs,
     'the dispatch lane still carries a containers input — the rename leaves no alias (D21)')
need('comma' in str((inp or {}).get('description') or '').lower() and 'all' in str((inp or {}).get('description') or '').lower(),
     f'select description {str((inp or {}).get("description"))!r} must carry the blank/all/comma grammar (D21 sentence)')
wc = trig.get('workflow_call')
need(isinstance(wc, dict) and ((wc.get('inputs') or {}).get('select') or {}).get('type') == 'string'
     and ((wc.get('inputs') or {}).get('select') or {}).get('default') == '',
     f'workflow_call inputs.select is {((wc or {}).get("inputs") or {}).get("select")!r}, expected the same string-empty-default declaration as the dispatch arm (D21: the identical grammar on every consumer)')
for i, line in enumerate(open(path).read().splitlines(), 1):
    if 'branches' in line and re.search(r'\bdev\b', line):
        need(False, f'line {i} carries a branches trigger naming dev: {line.strip()!r} (D7 drops the dev leg)')
PY
  then
    return 1
  fi
  ok "t2: on: is exactly PR-on-main with containers/** paths + the string dispatch input + workflow_call — no push arm (C15 re-aim; the merge-base PR posture and rebuild hatch byte-frozen) [C01 AC2; round-5 C15]"
}

leg_t3() {
  [ -f "$WF" ] || { printf 'FAIL: t3: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import sys, yaml

path = sys.argv[1]
raw = open(path).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t3: {msg}', file=sys.stderr)
        sys.exit(1)


# NOTE 3 (owner ruling): instance selection is by ROLE membership, never by
# URL — the file carries zero instance/repo hosts and derives no decision from
# forgejo.server_url. Counted file-wide so a stray host paste anywhere,
# including a comment, reddens this leg (main-sync t3 mutation teeth).
for host in ('git.spencerslab.com', 'git.scifi.farm'):
    need(raw.count(host) == 0,
         f'the instance host {host!r} occurs {raw.count(host)} time(s), expected zero (NOTE 3: NO direct URL references anywhere in the workflows)')
need(raw.count('github.com/') == 0,
     f'github.com/ occurs {raw.count("github.com/")} time(s), expected zero (no repo-host literal either)')
need(raw.count('startsWith(forgejo.server_url') == 0,
     f'startsWith(forgejo.server_url occurs {raw.count("startsWith(forgejo.server_url")} time(s), expected zero (the URL guard is retired — C02 replaces it with the vars.ROLE membership guard)')
ifs = [str(j.get('if')) for j in jobs.values() if isinstance(j, dict) and j.get('if') is not None]
ifs += [str(s.get('if')) for j in jobs.values() if isinstance(j, dict)
        for s in (j.get('steps') or []) if isinstance(s, dict) and s.get('if') is not None]
need(all('forgejo.server_url' not in v for v in ifs),
     f'a job/step if: still guards on forgejo.server_url: {[v for v in ifs if "forgejo.server_url" in v]!r}')
PY
  then
    return 1
  fi
  ok "t3: zero instance/repo host literals; zero startsWith(forgejo.server_url); no server_url inside any if: [C02 AC3, NOTE 3]"
}

leg_t4() {
  [ -f "$WF" ] || { printf 'FAIL: t4: %s does not exist (C01 creates it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import sys, yaml

doc = yaml.safe_load(open(sys.argv[1]))
conc = doc.get('concurrency')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t4: {msg}', file=sys.stderr)
        sys.exit(1)


# RESEARCH TL;DR-2: Forgejo's default silently cancels in-flight runs of the
# same workflow, killing matrix builds mid-publish.
need(isinstance(conc, dict), 'no top-level concurrency: mapping (cancel-in-progress:false is mandatory, RESEARCH TL;DR-2)')
need(conc.get('cancel-in-progress') is False,
     f'concurrency.cancel-in-progress is {conc.get("cancel-in-progress")!r}, expected boolean false')
PY
  then
    return 1
  fi
  ok "t4: top-level concurrency.cancel-in-progress is boolean false [C01 AC3]"
}

leg_t5() {
  [ -f "$WF" ] || { printf 'FAIL: t5: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
detect = jobs.get('detect-changes') or {}

# C16 D52: the only legal job-level guard is the role test — identical to the
# root detect guard's widened form, byte-for-byte (DECISIONS C16 rule 2).
ROLE_ONLY = "vars.ROLE == null || contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')"


def need(cond, msg):
    if not cond:
        print(f'FAIL: t5: {msg}', file=sys.stderr)
        sys.exit(1)


# C16-1 sweep: EVERY declared job's guard is absent or exactly the role test —
# no event term, no set-emptiness term, no steps./matrix. reference anywhere in
# a job-level if: (an event-gated job never materializes on the other event and
# its wrapper hangs; C16-3 keeps context fan-out at one level).
for jid, jd in sorted(jobs.items()):
    expr = (jd or {}).get('if')
    if expr is None:
        continue
    need(expr == ROLE_ONLY,
         f'job {jid} carries job-level if: {expr!r}; C16 allows ONLY {ROLE_ONLY!r} (role guards may stay — they '
         'never fire in production — every other decision must live at step level, D52)')
    need('steps.' not in str(expr) and 'matrix.' not in str(expr),
         f'job {jid} job-level if: {expr!r} references steps./matrix. — those resolve per-vertex and freeze the '
         'job graph (C16-3, gitea#33704 class)')


# NOTE 2: the PR/release split moves from a case inside one build job to two
# jobs gated by event AND role; the job-id set is the contract. C15/D49
# RE-TIGHTENS it: the run-5 "plus at most advance-marker" allowance was dead
# vocabulary the moment D54 made the marker main-sync's single writer (a
# per-builder advance is the poison, t16's contract died with the job) —
# the set is now EXACTLY the trio plus the always-materializing terminal
# lane-complete (D49's wrapper close). Any foreign, missing, misnamed or
# DUPLICATED job reddens; the terminal's own shape is leg t18.
need(set(jobs) == {'detect-changes', 'build-release', 'build-pr', 'lane-complete'},
     f'jobs keys are {sorted(jobs)}, expected EXACTLY {sorted(("detect-changes", "build-release", "build-pr", "lane-complete"))} (the C02 split trio + the C15/D49 terminal — no advance allowance survives: a gated sixth name or a missing lane-complete re-opens the unclosable-wrapper class)')
out = (detect.get('outputs') or {}).get('changed-containers')
need(isinstance(out, str) and 'steps.' in out,
     f'detect-changes.outputs.changed-containers is {out!r}, expected a steps.<id> reference (the detector emits it via GITHUB_OUTPUT)')
for name in ('build-release', 'build-pr'):
    build = jobs[name] or {}
    needs = build.get('needs')
    need(needs == 'detect-changes' or (isinstance(needs, list) and 'detect-changes' in needs),
         f'{name}.needs is {needs!r}, expected detect-changes')
    strat = build.get('strategy') or {}
    mat = (strat.get('matrix') or {}).get('container')
    need(isinstance(mat, str) and re.search(r'fromjson\s*\(', mat, re.I) and 'needs.detect-changes.outputs.changed-containers' in mat,
         f'{name}.matrix.container is {mat!r}, expected ${{{{ fromJSON(needs.detect-changes.outputs.changed-containers) }}}}')
    need(strat.get('fail-fast') is False,
         f'{name}.strategy.fail-fast is {strat.get("fail-fast")!r}, expected boolean false (one container failing must not cancel siblings)')
    jname = build.get('name')
    need(isinstance(jname, str) and 'matrix.container' in jname,
         f'{name}.name is {jname!r}, expected to interpolate matrix.container (per-cell unique job name, RESEARCH C matrix caveat)')
    if_expr = build.get('if') or ''
    # C16 INVERTS the run-5 '[]'-short-circuit pin: a job that self-skips on an
    # empty set never MATERIALIZES and its wrapper waits forever (runs #433 and
    # #434 — gitea#32439 / forgejo#13375 class, runner 13.2.0). An empty set is
    # decided STEP-level over the '["none"]' sentinel cell (D52); '[]' may not
    # appear in ANY job guard.
    need(if_expr == ROLE_ONLY,
         f"{name}.if is {if_expr!r}, expected exactly the widened root guard {ROLE_ONLY!r} — C16 leaves ONLY the role "
         "test at job level (D52: an if-skipped child never materializes and never terminates its wrapper)")
    need("'[]'" not in if_expr and '["none"]' not in if_expr,
         f"{name}.if is {if_expr!r}: C16 forbids the run-5 empty-set short-circuit at job level — an empty-set skip "
         "there leaves the wrapper hanging (D52); the set decision is step-level")
PY
  then
    return 1
  fi
  ok "t5: job set is the EXACT C02 trio + lane-complete; every job guard is the role-only byte (the run-5 '[]' short-circuit is FATAL per D52); both build jobs need the detect, matrix fromJSON with fail-fast false and a per-cell name [C02 AC2; C16 AC1/AC2; run -5 both-trees form]"
}

# C16 AC4: the event/set decisions the job guards lost live at STEP level —
# each gated leg opens with an unconditional `leg guard` step (the leg
# materializes and reports on EVERY fire) and every working step carries the
# old guard's full predicate with the sentinel set-test. 6 expressions for
# build-release, 4 for build-pr, byte-exact, and the if:-context whitelist
# (forgejo.event_name / vars.ROLE / needs.*.outputs) holds fleet-wide.
# C26 MEASURE note: build-release's count is STABLE at 6 across the fold —
# the ghcr-side N-derive step dies and the tag-mint step joins as the new
# last gated step; the roster under the count changes, the count does not.
leg_t5b() {
  [ -f "$WF" ] || { printf 'FAIL: t5b: %s does not exist\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t5b: {msg}', file=sys.stderr)
        sys.exit(1)


RELEASE_STEP_IF = ("forgejo.event_name != 'pull_request' && (vars.ROLE == null || contains(vars.ROLE, 'prod'))"
                   " && needs.detect-changes.outputs.changed-containers != '[\"none\"]'")
PR_STEP_IF = ("forgejo.event_name == 'pull_request' && (vars.ROLE == null || contains(vars.ROLE, 'dev'))"
              " && needs.detect-changes.outputs.changed-containers != '[\"none\"]'")

for job_id, want_if, want_count, capture, leg_word in (
        ('build-release', RELEASE_STEP_IF, 6, 'changed-containers', 'build-release leg'),
        ('build-pr', PR_STEP_IF, 4, 'changed-containers', 'build-pr leg')):
    steps = (jobs.get(job_id) or {}).get('steps') or []
    # The leg guard is the job's FIRST step: C18 removed C17's leading toggle
    # block, so the preimage order is back. Its shape is the C16 AC4 law — no
    # if:, a bash -euo pipefail shell, the outputs captured into QUOTED
    # variables, an echo naming the decision.
    guard = steps[0] if steps else {}
    need((guard.get('name') or '').strip().lower() == 'leg guard',
         f'{job_id}: first step is {guard.get("name")!r}, expected the leg guard — the unconditional opener is '
         'what makes the leg materialize and REPORT on a skipped fire (C16 AC4)')
    need('if' not in guard, f'{job_id}: the leg guard carries if: {guard.get("if")!r} — it must run unconditionally')
    need('set -euo pipefail' in str(guard.get('run') or ''),
         f'{job_id}: the leg guard lost its bash -euo pipefail shell line')
    cap_pat = ("CHANGED='\\$\\{\\{\\s*needs\\.detect-changes\\.outputs\\." + re.escape(capture) + '\\s*\\}\\}\'')
    need(re.search(cap_pat, str(guard.get('run') or '')),
         f'{job_id}: the leg guard must capture needs.detect-changes.outputs.{capture} into a quoted variable '
         "(CHANGED='${{ needs.detect-changes.outputs." + capture + " }}' — an unquoted empty interpolation dies "
         'under set -u after the leg already declared itself reporting)')
    need(leg_word in str(guard.get('run') or '')
         and 'nothing to build IS a success' in str(guard.get('run') or '')
         and 'D52' in str(guard.get('run') or ''),
         f'{job_id}: the leg guard echo must name the leg ({leg_word!r}), cite D52 and carry the owner law '
         '"nothing to build IS a success" (the leg reports on every fire, D49/D52)')
    # Every step after the leg guard is a working step carrying the full old
    # predicate.
    working = steps[1:]
    gated = [s for s in working if s.get('if') == want_if]
    need(len(gated) == want_count,
         f'{job_id}: {len(gated)} steps carry the step-level guard, expected {want_count} — each must carry the FULL '
         f'old predicate {want_if!r} (event AND role AND non-empty sentinel test; dropping any term changes when work runs)')
    ungated = [s.get('name') or s.get('id') or '?' for s in working if s.get('if') != want_if]
    need(not ungated,
         f'{job_id}: working steps WITHOUT the full step guard: {ungated} — a step that does real work outside the '
         'guard builds or pushes when it must not (e.g. the build-pr leg on a push event)')

# Step-level guards fleet-wide may only read the whitelisted contexts (C16-3:
# steps.* and matrix.* inside an if: resolve per-vertex and freeze the graph).
offenders = []
for jid, jd in sorted(jobs.items()):
    for s in (jd or {}).get('steps') or []:
        expr = str(s.get('if') or '')
        if not expr:
            continue
        for token in ('steps.', 'matrix.'):
            if token in expr:
                offenders.append(f'{jid}.{s.get("id") or s.get("name")}: {expr}')
need(not offenders,
     f'step-level if: expressions reference per-vertex contexts {offenders} — allowed contexts are '
     'forgejo.event_name / vars.ROLE / needs.<job>.outputs only (C16-3)')
PY
    then
      return 1
    fi
    ok "t5b: build-release/build-pr open with an unconditional leg guard (steps[0]: no if:, quoted needs capture) and carry 6+4 step-level guards byte-equal to the old job predicates with the none-sentinel set test; if: contexts stay inside the C16-3 whitelist [C16 AC3, AC4; C18 preimage re-aim]"
}

leg_t6() {
  [ -f "$WF" ] || { printf 'FAIL: t6: %s does not exist (C01 creates it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import sys, yaml

path = sys.argv[1]
raw = open(path).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t6: {msg}', file=sys.stderr)
        sys.exit(1)


uses = {s['uses'] for job in jobs.values() for s in (job or {}).get('steps', [])
        if isinstance(s, dict) and 'uses' in s}
# Mirror-independence (D8/RESEARCH C): data.forgejo.org's action set beyond
# checkout is unproven, so checkout@v7 is the only action this workflow may
# ask the mirror to resolve.
need(uses == {'actions/checkout@v7'}, f'uses set is {sorted(uses)}, expected exactly actions/checkout@v7')
for s in ('type=gha', 'build-push-action', 'setup-buildx-action', 'metadata-action', 'login-action'):
    need(raw.count(s) == 0, f'{s!r} occurs {raw.count(s)} time(s), expected zero (plain docker build/push only, D8)')
runs = '\n'.join(str(st.get('run', '')) for job in jobs.values()
                 for st in (job or {}).get('steps', []) if isinstance(st, dict) and 'run' in st)
need('docker build' in runs, 'no plain `docker build` in any run step')
need('docker push' in runs, 'no plain `docker push` in any run step')
PY
  then
    return 1
  fi
  ok "t6: uses is checkout@v7 only; no docker/* actions or gha-cache strings; plain docker build+push present [C01 AC8]"
}

leg_t7() {
  [ -f "$WF" ] || { printf 'FAIL: t7: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

path = sys.argv[1]
raw = open(path).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t7: {msg}', file=sys.stderr)
        sys.exit(1)


# Boundary-anchored (main-sync t5 pattern): a key that merely extends the
# original (PAT -> PATX) must not count as an occurrence of it.
def hits(text, key):
    return len(re.findall(re.escape('secrets.' + key) + r'(?![0-9A-Za-z_])', text))


def runs_of(job):
    return '\n'.join(str(s.get('run', '')) for s in ((jobs.get(job) or {}).get('steps') or [])
                     if isinstance(s, dict) and 'run' in s)


ghcr, forge = hits(raw, 'PUSH_TOKEN_GH'), hits(raw, 'FORGE_PUSH_TOKEN')
need(ghcr == 1,
     f'secrets.PUSH_TOKEN_GH occurs {ghcr} times file-wide, expected exactly once (AC4: the release job alone logs in to ghcr)')
# R-A (2026-11-22) retired this name fleet-wide: the instance carries no
# GHCR_PUSH_PAT, so a mention anywhere — the credential prose included —
# would have the file teaching a secret that does not exist.
need(raw.count('GHCR_PUSH_PAT') == 0,
     f'GHCR_PUSH_PAT occurs {raw.count("GHCR_PUSH_PAT")} time(s) file-wide, comments included, expected zero (the aligned ghcr login is secrets.PUSH_TOKEN_GH — the established GitHub-side PAT main-sync and release already push with)')
need(forge == 2,
     f'secrets.FORGE_PUSH_TOKEN occurs {forge} times file-wide, expected twice — exactly one login per login-bearing job (build-release, build-pr), the dual-registry push credential (AC4)')
rel_text, pr_text = runs_of('build-release'), runs_of('build-pr')
need(hits(rel_text, 'PUSH_TOKEN_GH') == 1,
     'the single PUSH_TOKEN_GH reference is not inside build-release run steps')
need(hits(rel_text, 'FORGE_PUSH_TOKEN') == 1,
     f'build-release carries {hits(rel_text, "FORGE_PUSH_TOKEN")} forge-PAT references, expected exactly one login')
need(hits(pr_text, 'FORGE_PUSH_TOKEN') == 1,
     f'build-pr carries {hits(pr_text, "FORGE_PUSH_TOKEN")} forge-PAT references, expected exactly one login')
outside = sum(hits(runs_of(j), 'FORGE_PUSH_TOKEN') for j in jobs if j not in ('build-release', 'build-pr'))
need(outside == 0, f'{outside} FORGE_PUSH_TOKEN reference(s) under jobs other than build-release/build-pr')
# Each PAT sits in a docker login statement; YAML block scalars keep run lines
# verbatim, so a line-level scan of the raw file is exact here.
for key in ('PUSH_TOKEN_GH', 'FORGE_PUSH_TOKEN'):
    for m in re.finditer(re.escape('secrets.' + key) + r'(?![0-9A-Za-z_])', raw):
        line_end = raw.find('\n', m.start())
        stmt = raw[raw.rfind('\n', 0, m.start()) + 1:len(raw) if line_end == -1 else line_end]
        need('docker login' in stmt,
             f'a push-PAT reference ({key}) sits outside a docker login statement: {stmt.strip()!r} (PATs are referenced in login steps only)')
for tok in ('GITHUB_TOKEN', 'FORGEJO_TOKEN'):
    need(tok not in raw,
         f'the automatic per-run token {tok} is referenced; registry pushes are source-closed for it (the job-token permission check is a TODO upstream) — the human-minted FORGE_PUSH_TOKEN is the only forge credential')
PY
  then
    return 1
  fi
  ok "t7: PUSH_TOKEN_GH once in the build-release login, retired GHCR_PUSH_PAT nowhere in the file; FORGE_PUSH_TOKEN once per login job and only in docker login steps; automatic tokens absent [C02 AC4]"
}

leg_t8() {
  [ -f "$WF" ] || { printf 'FAIL: t8: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t8: {msg}', file=sys.stderr)
        sys.exit(1)


def runs_of(job):
    return '\n'.join(str(s.get('run', '')) for s in ((jobs.get(job) or {}).get('steps') or [])
                     if isinstance(s, dict) and 'run' in s)


# C02 AC5: the tag arms are STATIC SHAPE per job — build-release owns the
# three-tag mirror on BOTH registries (OQ-6), build-pr owns the disposable
# pr- tag on the forge registry only. The job split IS the disjointness.
rel = runs_of('build-release')
need(rel, 'no build-release job with run steps — the release tag arms are unpinnable (C02 splits build-and-push into build-release + build-pr)')
need('latest' in rel, 'build-release never tags latest (D4: main builds repoint :latest on both registries)')
need(re.search(r'\bmain\b', rel), 'build-release never tags main (D4/OQ-6: :main mirrors to the forge registry too)')
need('%y.%m' not in rel, 'build-release still computes a calendar month (a `%y.%m` byte survives) — the registry month derives from the nmap ledger entry (lossless 20yy reformat, C26-D3); a clock read here re-opens the midnight-straddle split-month class the one-date law closed')
need('next-n' not in rel,
      'build-release still runs `next-n` — the registry-derived calendar N died at C26 (D66 ruling 3, C26-D5): N derives from the containers/<name>/* ledger and arrives via needs.detect-changes.outputs.nmap')
need('nmap' in rel.lower(),
      'no build-release statement reads the nmap output — the per-cell calendar N is ledger-derived and shallow-checkout build jobs cannot read the ledger (C26-D1: the t12 wall is exactly why the detect job resolves it once)')
need('forgejo-tag-state' in rel,
      'build-release never calls the tag-state helper — the containers lane mints its own immutable containers/<name>/<20yy.M.N> tag through the ONE helper (D68 extraction law, D70 mint posture)')
need('ghcr.io/ownyourio/' in rel, 'build-release assembles no ghcr.io/ownyourio/ image reference')
need('curatedforest' in rel,
     'build-release assembles no curatedforest/<image> forge reference (OQ-6 mirror: the same three tags land on the instance registry, lowercase owner segment per RD6)')
# C02 AC5 / OQ-6 mirror, static form, per registry SIDE: (a) each side's own
# statements must name its calendar/latest/main tag variables, and (b) the
# PUSH CHAIN of each side — the `docker push` statements attributed to it,
# their enclosing for: lists, and the variables those reach transitively —
# must carry the registry's image prefix AND all three tags. Attribution
# follows r3's rule (registry token in the push line or its enclosing for:
# list). Assembled-but-never-pushed tags and tag strings never qualified with
# an image reference are the two shapes that silently lose a mirror arm (the
# superseded RD9 forge arm pushed a subset; a per-step co-presence check let
# it through), and neither is visible without following the chain to the push
# (header pin: per-side naming plus push-chain iteration).
steps_rel = [str(s.get('run', '')) for s in ((jobs.get('build-release') or {}).get('steps') or [])
             if isinstance(s, dict) and 'run' in s]
rel_statements = []
for r in steps_rel:
    buf = ''
    for ln in r.splitlines():
        st = ln.strip()
        if st.endswith('\\'):
            buf = (buf + ' ' + st[:-1].strip()).strip()
            continue
        if st or buf:
            rel_statements.append((buf + ' ' + st).strip())
        buf = ''


def has_cal(text, token):
    return ('%y.%m' in text or '$month' in text
            or bool(re.search(token + r'\w*(cal|calendar|release|ver)', text, re.IGNORECASE)))


PREFIX = {'ghcr': 'ghcr.io/ownyourio/', 'forge': 'curatedforest'}
push_lines = {'ghcr': [], 'forge': []}
push_lists = {'ghcr': [], 'forge': []}
stack = []
for s in rel_statements:
    if s.startswith('#'):
        continue
    m = re.match(r'^for\b.*\bin\b(.*)$', s)
    if m:
        stack.append(re.sub(r';\s*do\s*$', '', m.group(1)).strip())
    elif re.match(r'^done\b', s) and stack:
        stack.pop()
    if 'docker push' in s:
        low = (s + ' ' + (stack[-1] if stack else '')).lower()
        for tok in ('ghcr', 'forge'):
            if tok in low:
                push_lines[tok].append(s)
                if stack:
                    push_lists[tok].append(stack[-1])

assignments = {}
for s in rel_statements:
    if '=' in s and not s.startswith('#'):
        assignments.setdefault(s.split('=', 1)[0].strip(), s)

for token in ('ghcr', 'forge'):
    stmts = [s for s in rel_statements if token in s.lower() and not s.startswith('#')]
    need(stmts, f'no {token}-named statement in build-release — per-side variables carry the registry token (header pin)')
    need(any('latest' in s for s in stmts),
         f'no {token}-side statement tags latest — the three-tag trio must be assembled for EACH registry (OQ-6 mirror, AC5)')
    need(any(re.search(r'\bmain\b', s) for s in stmts),
         f'no {token}-side statement tags main — the three-tag trio must be assembled for EACH registry (OQ-6 mirror, AC5)')
    need(any(has_cal(s, token) for s in stmts),
         f'no {token}-side statement carries the calendar tag — the three-tag trio must be assembled for EACH registry (OQ-6 mirror, AC5)')
    need(push_lines[token],
         f'no {token}-attributed docker push in build-release — the release must publish the trio to {token}; name the registry token in the push line or its enclosing for: list (header pin, r3)')
    chain = push_lines[token] + push_lists[token]
    seen = set()
    for _ in range(3):
        names = {v for text in chain for v in re.findall(r'\{?(\w+)\}?', text)} - seen
        seen |= names
        chain += [assignments[v] for v in names if v in assignments]
    blob = '\n'.join(chain)
    need(PREFIX[token] in blob,
         f'the {token} push chain builds no image-qualified reference ({PREFIX[token]}<image>:<tag>) — a bare tag string is not a push target (OQ-6, RD6: the forge owner segment is lowercase curatedforest)')
    need('latest' in blob,
         f'the {token} push chain never reaches a latest tag — iterate the per-side tag variables on the for: line (or a {token} tag-list variable assembled with all three); a tag no push chain reaches is never pushed (OQ-6, AC5)')
    need(re.search(r'\bmain\b', blob),
         f'the {token} push chain never reaches the main tag — iterate the per-side tag variables on the for: line (or a {token} tag-list variable assembled with all three); a tag no push chain reaches is never pushed (OQ-6, AC5)')
    need(has_cal(blob, token),
         f'the {token} push chain never reaches the calendar tag — the registry-derived N is one of the three tags (D3/OQ-6); a tag no push chain reaches is never pushed')
pr = runs_of('build-pr')
need(pr, 'no build-pr job with run steps — the PR tag arm is unpinnable (NOTE 2: pull_request publishes pr-<branch>-<sha> to the local registry only)')
need('pr-' in pr, 'the build-pr job assembles no pr- prefixed tag (D5)')
need(not re.search(r'\blatest\b', pr),
     'build-pr names a latest token — a PR must never touch a rolling or calendar tag (D5/OQ-6: PRs are forge-pr-only)')
need(not re.search(r'\bmain\b', pr),
     'build-pr names a main token — a PR must never touch a rolling or calendar tag (D5/OQ-6)')
need('ghcr.io' not in pr,
     'build-pr references ghcr.io — the PR job is forge-registry-only and must work with zero ghcr secret (NOTE 2)')
need('curatedforest' in pr, 'build-pr assembles no curatedforest/<image> forge reference (the PR tag lands in the instance registry only)')
need('sanitize' in pr, 'build-pr never invokes `sanitize` (D5 tag component)')
need('rev-parse --short' in pr, 'build-pr never runs `git rev-parse --short` (D5 build-hash component)')
# C26-D4: the PR lane mints NOTHING — a PR event never earns ledger credit.
for tok in ('forgejo-tag-state', 'git tag ', 'refs/tags', 'mint'):
    need(tok not in pr,
         f'the build-pr leg carries {tok!r} — the PR lane mints NO git tag (C26-D4: its event publishes a disposable pr- tag to the local registry only, it never moves the containers/<name>/* ledger)')
PY
  then
    return 1
  fi
  ok "t8: build-release mirrors calendar+latest+main on ghcr AND the forge ref, reads the ledger N from the nmap output and mints its per-object tag via the shared helper; build-pr is a forge-only pr- tag with sanitize+short-sha, no ghcr/rolling token and NO mint verb [C02 AC5; C26-D1/D4 re-aim]"
}

leg_t9() {
  [ -f "$WF" ] || { printf 'FAIL: t9: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import sys, yaml

LABELS = {'ubuntu-latest', 'ubuntu-24.04', 'ubuntu-22.04', 'docker', 'node22'}
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t9: {msg}', file=sys.stderr)
        sys.exit(1)


for name, job in jobs.items():
    label = (job or {}).get('runs-on')
    need(label in LABELS, f'{name}.runs-on is {label!r}, not one of the advertised lab runner labels {sorted(LABELS)} (EXPLORE §3)')
    runs = [s['run'] for s in (job or {}).get('steps', []) if isinstance(s, dict) and 'run' in s]
    need(runs, f'{name} has no run: steps')
    for i, r in enumerate(runs):
        need(r.lstrip().startswith('set -euo pipefail'),
             f'{name} run step {i + 1} does not begin with set -euo pipefail (house style, AC10)')
# The ROLE-era house diag echoes the raw ROLE (main-sync precedent) instead of
# the retired server_url, and still records docker reachability first-fire.
diag = [r for job in jobs.values() for r in
        (str(s.get('run', '')) for s in (job or {}).get('steps', []) if isinstance(s, dict) and 'run' in s)
        if 'ROLE' in r and 'docker' in r]
need(diag, 'no diag step names both ROLE and docker (the ROLE-era house shape per main-sync; the server_url echo retires with C02)')
# C02 task d re-aim: the heavy diag dump lines (env | grep ACTIONS_, docker
# buildx version, docker info) live ONLY inside the vars.DEBUG guard (an
# unset variable renders empty -> the guard evaluates false); the one-line
# ROLE echo stays ungated before it (OQ8).
def guard_span(body):
    lines = body.splitlines()
    for i, l in enumerate(lines):
        if l.strip().startswith('if [') and 'vars.DEBUG' in l:
            depth = 0
            for j in range(i, len(lines)):
                t2 = lines[j].strip()
                if t2.startswith('if '):
                    depth += 1
                if t2.startswith('fi'):
                    depth -= 1
                    if depth == 0:
                        return (i, j)
    return None
for r in diag:
    if 'docker info' not in r:
        continue
    sp = guard_span(r)
    need(sp is not None, 'the heavy diag lines are not inside a vars.DEBUG guard — the dumps must be gated (unset variable evaluates false; C02 task d; red until it lands)')
    lines = r.splitlines()
    for tok in ('env | grep ACTIONS_', 'docker buildx version', 'docker info'):
        idx = [i for i, l in enumerate(lines) if tok in l and not l.lstrip().startswith('#')]
        need(idx, f'heavy diag line {tok!r} missing from the diag step (harness fault — the base shape carries it)')
        need(all(sp[0] <= i <= sp[1] for i in idx), f'heavy diag line {tok!r} sits outside the vars.DEBUG guard (C02 task d)')
    need(sp[0] > 0 and any('echo "ROLE=' in lines[i] for i in range(sp[0])), 'the one-line ROLE echo is not ungated before the guard (OQ8 — it stays ungated)')
PY
  then
    return 1
  fi
  ok "t9: every run block opens set -euo pipefail; runs-on advertised; diag step names ROLE + docker [C02 AC6]"
}

leg_t10() {
  [ -f "$WF" ] || { printf 'FAIL: t10: %s does not exist (C01 creates it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('detect-changes') or {}).get('steps') or []
emit = [str(s.get('run', '')) for s in steps
        if isinstance(s, dict) and 'run' in s and 'changed-containers=' in str(s.get('run', ''))]


def need(cond, msg):
    if not cond:
        print(f'FAIL: t10: {msg}', file=sys.stderr)
        sys.exit(1)


# Review round 1 major-1: `echo "k=$(cmd)"` reports echo's exit code, so under
# set -euo pipefail a detector that fails loudly on an unresolvable range is
# swallowed at the emit site — the detect job goes green and emits an empty
# value, and the build matrix receives fromJSON(''). A standalone assignment
# propagates the exit instead; the emit then only interpolates the variable.
need(len(emit) == 1, f'{len(emit)} detect-changes run steps mention changed-containers=, expected exactly the one emit step')
text = emit[0]
m = re.search(r'(?m)^[ \t]*([A-Za-z_][A-Za-z0-9_]*)=[ \t]*\$\(bash scripts/forgejo-container-detect\.sh[ \t]+detect[^\n]*\)[ \t]*$', text)
need(m, 'no standalone assignment of the detector output (pattern: var=$(bash scripts/forgejo-container-detect.sh detect)) — assign first, emit after (major-1)')
var = m.group(1)
emits = [ln for ln in text.splitlines() if 'changed-containers=' in ln]
need(emits, 'changed-containers= is never emitted')
for ln in emits:
    need(re.match(r'^\s*(echo|printf)\b', ln), f'the changed-containers= statement {ln.strip()!r} is not an echo/printf emit statement')
    need(re.search(r'\$\{?' + re.escape(var) + r'\b', ln), f'the changed-containers= statement {ln.strip()!r} does not interpolate the assigned ${var}')
    need('$(' not in ln, f'the changed-containers= statement {ln.strip()!r} re-inlines a command substitution — echo $(...) discards the detector exit (major-1)')
    need(re.search(r'GITHUB_OUTPUT|FORGEJO_OUTPUT', ln), f'the emit statement {ln.strip()!r} does not append to the step-output file (GITHUB_OUTPUT/FORGEJO_OUTPUT)')
PY
  then
    return 1
  fi
  ok "t10: detect-emit assigns the detector output before emitting changed-containers=\$var — echo \$(...) at the emit site would mask a failed detector [C01 review r1 major-1]"
}

leg_t11() {
  [ -f "$WF" ] || { printf 'FAIL: t11: %s does not exist (C01 creates it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, shlex, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps_txt = [str(s.get('run', '')) for s in ((jobs.get('build-release') or {}).get('steps') or [])
             if isinstance(s, dict) and 'run' in s]


def need(cond, msg):
    if not cond:
        print(f'FAIL: t11: {msg}', file=sys.stderr)
        sys.exit(1)


# C26 re-aim (C26-D2, D66 ruling 3, D69): the registries STOP BEING THE SOURCE
# of N. The per-side tags/list reads, the next-n max-derivation and the
# union-max vocabulary all DIE; what SURVIVES is the per-side manifest
# existence WALK as the collision belt against a ledger lagging a registry
# (the publish-green/mint-red race): bounded 50, 404-expectation, an
# unexpected code stays fatal. The ghcr pull-token read survives too — the
# belt's ghcr walk wears a bearer because the manifest endpoint answers 401
# to every anonymous request — keeping its 401/403/404 tolerance and its
# empty-token fail-loud guard. Statements carry the ghcr/forge naming token
# (header pin) so the two registry arms stay distinguishable statically.
need(steps_txt,
     'no build-release job with run steps — t11 pins its belt reads (C26 keeps the belt, kills the source)')

statements = []
for text in steps_txt:
    buf = ''
    for ln in text.splitlines():
        st = ln.strip()
        if st.endswith('\\'):
            buf = (buf + ' ' + st[:-1].strip()).strip()
            continue
        if st or buf:
            statements.append((buf + ' ' + st).strip())
        buf = ''

# Dead-path bans (mutation tooth M1): any of these re-opens the union-max
# counter the per-object ledger just retired.
joined_all = '\n'.join(steps_txt)
for tok, why in (
        ('tags/list',
         'a tags/list read is still in build-release — the registry tag list WAS the union-max source; D66 ruling 3 makes the registries checked, not read (C26-D2)'),
        ('next-n',
         'next-n is still invoked — the verb and every call site died at C26 (C26-D5, dead-vocabulary law)')):
    need(tok not in joined_all, why)
need(not re.search(r'(?m)^\s*n_(ghcr|forge)\s*=', joined_all),
     'an n_ghcr/n_forge per-side counter is still assigned — the union-max vocabulary died with the shared counter (D69): the single N is the nmap entry, which the belt may only advance')

reads = [s for s in statements if 'curl' in s and ('manifests/' in s or 'ghcr.io/token' in s)]
need(reads, 'no curl belt read of a registry endpoint (token / manifests) in build-release run steps')


def fail_flag(call):
    try:
        toks = shlex.split(call)
    except ValueError:
        toks = call.split()
    for t in toks:
        if t in ('--fail', '--fail-with-body'):
            return t
        if t.startswith('-') and not t.startswith('--') and 'f' in t[1:]:
            return t
    return None


for c in reads:
    bad = fail_flag(c)
    need(bad is None, f'the belt read {c.strip()!r} carries {bad} — absence must arrive as an HTTP status, never a transport abort (major-2 law survives the fold)')
    need('%{http_code}' in c, f'the belt read {c.strip()!r} does not capture the HTTP code — the 404 that ends the walk must be observable')

need(any('ghcr.io/token' in s for s in reads),
     'the ghcr pull-token fetch is gone — the belt ghcr walk needs it: the manifest endpoint answers 401 anonymous, so its 200/404 semantics hold only for a read-authenticated check (run-0 shape, kept)')

lines = joined_all.splitlines()


def if_block(pred):
    """(start, end) line indices of the first if-block whose header matches pred,
    end excluded; end is the elif/else/fi line closing the block at header indent."""
    for i, ln in enumerate(lines):
        if re.match(r'^[ \t]*if\b', ln) and pred(ln):
            ind = len(ln) - len(ln.lstrip())
            j = i + 1
            while j < len(lines):
                s = lines[j]
                if len(s) - len(s.lstrip()) <= ind and s.strip().startswith(('elif', 'else', 'fi')):
                    break
                j += 1
            return i, j
    return None


token_blk = if_block(lambda ln: 'token' in ln.lower() and '200' in ln and 'forge' not in ln.lower())
need(token_blk, 'no ghcr `if [ "$<token>_code" = 200 ]` branch — the ghcr reads and belt walk may run only under a pull token')
token_body = '\n'.join(lines[token_blk[0] + 1:token_blk[1]])
need(re.search(r'\[\s*-z\b', token_body) and 'exit 1' in token_body,
     'the ghcr pull-token branch lost its empty-token fail-loud guard — a 200 with no token makes every belt read answer 401, the tolerated code, publishing at the ledger N with no working belt (run-0 shape, generalization keeps it)')

# The surviving belt, per side: a while-loop walking manifests/ with the
# 404-expectation, the bounded (50) advance and the fatal unexpected code.
for want in ('ghcr', 'forge'):
    walk_steps = [t for t in steps_txt
                  if want in t.lower() and re.search(r'(?m)^[ \t]*while\b', t) and 'manifests' in t]
    need(walk_steps,
         f'no {want}-side manifest existence walk (a while-loop over manifests/) — the belt against a ledger lagging a registry SURVIVES C26 (C26-D2): bounded 50, 404-expectation, both walks finish before the first push')
    wt = '\n'.join(walk_steps)
    need('404' in wt and re.search(r'\b50\b', wt) and 'exit 1' in wt,
         f'the {want} belt lost a law: the 404-expectation, the bounded (50) advance and the fatal unexpected code must all stay in the walk (C26-D2 tolerance-codes law)')

# A per-step shell cannot pass its token to the next step: every step that
# runs the ghcr belt walk must fetch the pull token in the SAME body (or the
# manifests read runs anonymous — 401, the tolerated code — and the belt
# silently never walks).
for t in [t for t in steps_txt if 'ghcr' in t.lower() and re.search(r'(?m)^[ \t]*while\b', t) and 'manifests' in t]:
    need('ghcr.io/token' in t,
         'the ghcr belt walk shares no step body with the pull-token fetch — the token is a per-step local; the walk would read manifests anonymously and answer the tolerated 401 forever')

# Surviving tolerance law: the ghcr token endpoint answers 401/403/404 for a
# never-pushed image; those must fall through (that side simply cannot walk)
# while any other code stays fatal.
tol = [ln for ln in lines
       if 'token' in ln.lower() and all(code in ln for code in ('401', '403', '404'))]
need(tol, 'no ghcr token-side 401/403/404 tolerance branch — a never-pushed image answers DENIED on the token endpoint and that side must fall through un-walked, while any other code stays fatal (major-2, re-aimed at the surviving reads)')
PY
  then
    return 1
  fi
  ok "t11: ledger-era belt law — tags/list/next-n/union-max vocabulary is BANNED in build-release; the surviving reads (ghcr token, per-side manifests walks) capture the HTTP code and carry no fail-flag; each belt keeps the 404-expectation, the bounded 50 and the fatal unexpected code; the ghcr pull-token nesting and empty-token guard stand [C02 AC5 re-aim; C26-D2]"
}

# --- Run -2 C01 pins (t12-t15): depth, accessors, echo, loud-failure ---------

leg_t12() {
  [ -f "$WF" ] || { printf 'FAIL: t12: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t12: {msg}', file=sys.stderr)
        sys.exit(1)


def checkouts(job):
    return [s for s in ((jobs.get(job) or {}).get('steps') or [])
            if isinstance(s, dict) and s.get('uses') == 'actions/checkout@v7']


# t6 pins uses: but never reads with:, and deleting the depth block survived
# 29/29 (EXPLORE R2 section 6): this is the leg the owner's review comment
# asked for. Full history is what makes the pushed range resolve locally — at
# the depth-1 default the endpoints are absent and detection dies 'bad object'
# exit 128 — so the input is load-bearing, not decorative, and the two build
# jobs (which never diff a range) paying the cost again would be a regression.
det = checkouts('detect-changes')
need(len(det) == 1, f'{len(det)} checkout steps in detect-changes, expected exactly one')
w = det[0].get('with')
need(isinstance(w, dict) and 'fetch-depth' in w,
     "the detect-changes checkout has no with: fetch-depth — deleting the block puts "
     'checkout at its depth-1 default, where the before..sha endpoints do not exist; the '
     'owner fear shape must not be survivable (mutation column: deleting L85-88 reddens here)')
depth = w.get('fetch-depth')
# bool is a subclass of int in python: fetch-depth: false must not pass as 0.
need(type(depth) is int and depth == 0,
     f'fetch-depth is {depth!r}, expected the integer 0 exactly (1, "2", "0" and false all '
     'red — any non-zero depth re-creates the blind checkout)')
for name in ('build-release', 'build-pr'):
    for s in checkouts(name):
        need(s.get('with') is None,
             f"{name}'s checkout gained with: {s.get('with')!r} — the depth-0 cost is paid "
             'exactly once, in detect-changes')
# C26-D1 witness: the build jobs stay BARE for exactly the reason the nmap
# output exists — they never read history, so they cannot read the tag ledger
# either. The ledger must resolve ONCE in the full-depth detect job and reach
# the cells as a job output; without the wall nmap would be redundant,
# without nmap the bare cells cannot know the calendar N.
outs = (jobs.get('detect-changes') or {}).get('outputs') or {}
need('nmap' in outs and isinstance(outs.get('nmap'), str) and 'steps.' in outs['nmap'],
     f'detect-changes.outputs is {sorted(outs)}, expected an nmap steps.<id> reference beside changed-containers (C26-D1: the shallow-build wall decides the ledger home)')
rel_txt = '\n'.join(str(s.get('run', '')) for s in ((jobs.get('build-release') or {}).get('steps') or [])
                    if isinstance(s, dict) and 'run' in s)
rel_env = '\n'.join(str(v) for s in ((jobs.get('build-release') or {}).get('steps') or [])
                    if isinstance(s, dict) for v in (s.get('env') or {}).values())
need('outputs.nmap' in rel_txt + rel_env,
     'no build-release step consumes needs.detect-changes.outputs.nmap — the ledger-derived calendar N reaches the cell ONLY through the job output (C26-D1); the mint version must derive from the same entry')
PY
  then
    return 1
  fi
  ok "t12: detect-changes checks out with the integer fetch-depth 0 (the only shape where a non-tip commit of a push stays visible), the two build jobs stay bare, the nmap job output exists as a step ref and is consumed by build-release (C26-D1 — the bareness this leg pins is exactly why the ledger resolves once in detect) [run -2 C01, invariant 1; C26-D1 witness]"
}

leg_t13() {
  [ -f "$WF" ] || { printf 'FAIL: t13: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('detect-changes') or {}).get('steps') or []
detect_steps = [s for s in steps if isinstance(s, dict)
                and 'changed-containers=' in str(s.get('run', ''))]


def need(cond, msg):
    if not cond:
        print(f'FAIL: t13: {msg}', file=sys.stderr)
        sys.exit(1)


need(len(detect_steps) == 1,
     f'{len(detect_steps)} steps carry changed-containers=, expected the one detect step')
# The six payload/marker keys stay the byte-exact contract (EXPLORE section
# 2's six + run -5's MARKER_SHA; no head_ref, no commits[]). C07 (D21)
# unifies the dispatch-list carrier: the MANUAL_* env name is retired, the
# select reaches the detector as SELECT, and the dual-read pair (inputs.select
# called form + forgejo.event.inputs.select dispatch accessor) must appear
# at the detect site (env value or body-local RAW capture — the D22 half
# D29(d) keeps). A typo'd accessor resolves empty at runtime; pre-A5 that
# fell into the tip-only fallback as a green run — the textual pin is the
# only offline tooth. MARKER_SHA is not a payload field — it is the marker
# resolver step's output, and its accessor string is the contract that
# keeps detect() fed.
EXPECTED = {
    'EVENT_NAME': '${{ forgejo.event_name }}',
    'EVENT_BEFORE': '${{ forgejo.event.before }}',
    'SHA': '${{ forgejo.sha }}',
    'BASE_SHA': '${{ forgejo.event.pull_request.base.sha }}',
    'HEAD_SHA': '${{ forgejo.event.pull_request.head.sha }}',
    'MARKER_SHA': '${{ steps.marker.outputs.sha }}',
}
env = detect_steps[0].get('env')
need(isinstance(env, dict), 'the detect step has no env: mapping')
need(set(EXPECTED) <= set(env),
     f'env keys are {sorted(env)}, missing one of the fixed six {sorted(EXPECTED)} (a dropped payload key would reach the script unset rather than empty)')
need('MANUAL_CONTAINERS' not in env,
     'MANUAL_CONTAINERS is still an env key — the detect env unifies to SELECT (D21)')
need('MANUAL_CONTAINERS' not in str(detect_steps[0].get('run', '')),
     'the detect run body still names MANUAL_CONTAINERS (D21)')
for key, value in EXPECTED.items():
    need(env.get(key) == value,
         f'env.{key} is {env.get(key)!r}, expected exactly {value!r} (r1 byte-constant '
         'discipline: the accessor string, not just the variable name, is the contract)')
step_blob = '\n'.join([str(v) for v in env.values()] + [str(detect_steps[0].get('run', ''))])
need('inputs.select' in step_blob,
     'no inputs.select read at the detect site (the documented called-workflow form — half of the dual read; D27 keeps this wiring, voids only the forwarding)')
need('forgejo.event.inputs.select' in step_blob,
     'no forgejo.event.inputs.select fallback (the fleet-proven dispatch accessor; D4: never bet the run on one accessor)')
PY
  then
    return 1
  fi
  ok "t13: the seven detect-step env: accessors are byte-exact — textual pin only; proving the payload carries the field is R1's source chain and the optional H-P1 probe, never this leg [run -2 C01, invariant 7; run -5 C01 marker accessor]"
}

# t14_step_warn <sdir> <label> <expect yes|no> <VAR=val>... — executes the
# SHIPPED detect-step run body (staged as <sdir>/step.sh) against the shipped
# detector copied into a scratch git repo, with faithful per-event env, and
# asserts whether the step's stdout carried the ::warning:: verdict. This is
# the shape-level pin: compound guard lines cannot be grammar-checked
# statically without over-fitting one spelling (run -1's r5 lesson), while
# the warning's SCOPE is a runnable fact.
t14_step_warn() {
  local sdir="$1" label="$2" expect="$3"
  shift 3
  local out rc
  # MARKER_SHA= joins the base env for run -5: the shipped five scenarios then
  # execute as the marker-MISSING bootstrap shapes (the guard must treat them
  # byte-exactly as before, AC2), and every scenario overrides the full pair it
  # cares about via "$@" so no shape can depend on an ambient value.
  if out=$( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME= EVENT_BEFORE= SHA= \
      BASE_SHA= HEAD_SHA= MARKER_SHA= ${SWEEP:-} "$@" bash step.sh 2>/dev/null ); then
    rc=0
  else
    rc=$?
  fi
  [ "$rc" -eq 0 ] || { printf 'FAIL: t14: the detect step exited %d when executed for the %s scenario — the run body must stay offline-executable for its warning scope to be pinnable\n' "$rc" "$label" >&2; return 1; }
  case "$out" in
    *'changed containers:'*) ;;
    *) printf 'FAIL: t14: the step run for the %s scenario printed no "changed containers:" verdict line\n' "$label" >&2; return 1 ;;
  esac
  local warned=no
  case "$out" in *'::warning::'*) warned=yes ;; esac
  if [ "$expect" = yes ] && [ "$warned" = no ]; then
    printf 'FAIL: t14: the %s scenario resolved an empty set with NO ::warning:: — the empty-push/PR warning was silenced for an arm that must warn (only dispatch and before==sha are exempt)\n' "$label" >&2
    return 1
  fi
  if [ "$expect" = no ] && [ "$warned" = yes ]; then
    printf 'FAIL: t14: the %s scenario WARNED although it is one of the two exempt shapes — a silently dropped exemption (the before==sha no-op and the dispatch empty list are correct semantics, not anomalies)\n' "$label" >&2
    return 1
  fi
  return 0
}

# t14_step_marker <sdir> <label> <info|visible> <marker-value-for-visible> <VAR=val>...
# — run -5's marker-set scenarios, same staging as t14_step_warn. Every shape
# must exit 0, print the verdict line, and carry NEITHER ::warning:: NOR
# ::notice:: (runner v13.2.0 does not interpret the notice workflow-command —
# the info line is a plain echo, plan OQ-3/Notes-for-dev). mode=info (the
# verified-empty shapes) additionally requires the stable token of the plain
# info line; mode=visible (marker set, non-empty set) additionally requires the
# echo to name the marker endpoint, pinning marker-visibility as SCOPE: any
# spelling of the echo that carries the value satisfies it.
t14_step_marker() {
  local sdir="$1" label="$2" mode="$3" markval="$4"
  shift 4
  local out rc
  if out=$( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME= EVENT_BEFORE= SHA= \
      BASE_SHA= HEAD_SHA= MARKER_SHA= ${SWEEP:-} "$@" bash step.sh 2>/dev/null ); then
    rc=0
  else
    rc=$?
  fi
  [ "$rc" -eq 0 ] || { printf 'FAIL: t14: the detect step exited %d in the %s marker scenario — the marker-set arms must stay executable offline\n' "$rc" "$label" >&2; return 1; }
  case "$out" in
    *'changed containers:'*) ;;
    *) printf 'FAIL: t14: the %s marker scenario printed no "changed containers:" verdict line\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *'::warning::'*) printf 'FAIL: t14: the %s scenario WARNED — a marker-verified empty push set is the GOOD case: an info line, never an anomaly annotation (plan design 3, AC3)\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *'::notice::'*) printf 'FAIL: t14: the %s scenario emitted a ::notice:: — the info line stays a plain echo on this runner (v13.2.0 does not interpret it)\n' "$label" >&2; return 1 ;;
  esac
  if [ "$mode" = info ]; then
    case "$out" in
      *'verified empty'*) ;;
      *) printf 'FAIL: t14: the %s scenario carries no verified-empty info line on stdout — the marker-empty exit must announce itself as informational, not fall silent (OQ-3 token "verified empty"; a fresh owner wording ruling re-pins the token, never the posture)\n' "$label" >&2; return 1 ;;
    esac
  else
    case "$out" in
      *"marker=$markval"*) ;;
      *) printf 'FAIL: t14: the %s scenario echo does not name marker=%s — the marker endpoint must be visible in the verdict line (C01 Tasks: the echo gains the marker value)\n' "$label" "$markval" >&2; return 1 ;;
    esac
  fi
  return 0
}

# t14_step_sentinel <sdir> <empty|real> <warn|silent> <VAR=val>... — C16 AC5
# executed proof over the same staging: an EMPTY resolution reaches the step as
# the '["none"]' sentinel cell (never a bare '[]' — the zero-cell matrix is the
# hang class), a real set carries no sentinel; warn/silent restates the posture
# for that shape so the sentinel fold cannot smuggle a warning-scope change.
t14_step_sentinel() {
  local sdir="$1" kind="$2" posture="$3"
  shift 3
  local out rc
  if out=$( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME= EVENT_BEFORE= SHA= \
      BASE_SHA= HEAD_SHA= MARKER_SHA= ${SWEEP:-} "$@" bash step.sh 2>/dev/null ); then
    rc=0
  else
    rc=$?
  fi
  [ "$rc" -eq 0 ] || { printf 'FAIL: t14: the detect step exited %d in the %s sentinel scenario (offline executability is part of the sentinel contract)\n' "$rc" "$kind" >&2; return 1; }
  case "$out" in
    *'["none"]'*) [ "$kind" = empty-cell ] || { printf 'FAIL: t14: a NON-empty set carried the sentinel — the sentinel means zero cells, a real set carrying it suppresses every build cell\n' >&2; return 1; } ;;
    *) [ "$kind" = real-cell ] || { printf 'FAIL: t14: the empty resolution (%s posture) reached the step WITHOUT the sentinel — a bare empty array feeds fromJSON a zero-cell matrix, the very shape that never materialized the wrapper (D52)\n' "$posture" >&2; return 1; } ;;
  esac
  case "$out" in *'::warning::'*) ;; *) [ "$posture" = silent ] || { printf 'FAIL: t14: the %s-posture sentinel scenario stayed silent although it must warn\n' "$kind" >&2; return 1; } ;; esac
  case "$out" in
    *'::warning::'*) [ "$posture" = warn ] || { printf 'FAIL: t14: the %s-posture sentinel scenario WARNED although its posture is silent (the sentinel fold changed the warning scope)\n' "$kind" >&2; return 1; } ;;
  esac
  return 0
}

leg_t14() {
  [ -f "$WF" ] || { printf 'FAIL: t14: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('detect-changes') or {}).get('steps') or []
text = next((str(s.get('run', '')) for s in steps
             if isinstance(s, dict) and 'changed-containers=' in str(s.get('run', ''))), '')


def need(cond, msg):
    if not cond:
        print(f'FAIL: t14: {msg}', file=sys.stderr)
        sys.exit(1)


need(text, 'no detect step found')
m = re.search(r'(?m)^[ \t]*([A-Za-z_][A-Za-z0-9_]*)=[ \t]*\$\(bash scripts/forgejo-container-detect\.sh[ \t]+detect[^\n]*\)[ \t]*$', text)
need(m, 'no standalone assignment of the detector output — the echo must read the assigned variable (t10 shape)')
var = m.group(1)
marker = [ln for ln in text.splitlines() if 'changed containers:' in ln]
# Predecessor parity: main's .github/workflows/docker-build.yaml echoes
# "Changed containers: $RESULT"; the forge port silently dropped it (EXPLORE
# section 5), leaving a green run that built nothing indistinguishable from
# one that found nothing. This leg exists so the echo cannot be dropped a
# second time. Claims stay log-line-only: v15.0.10 renders no annotation and
# runner v13.2.0 does not interpret ::notice:: (RESEARCH section 7).
need(marker, 'the detect step never echoes the marker "changed containers:" — the nothing-built verdict is silent again (a port already dropped this line once)')
joined = '\n'.join(marker)
need(re.search(r'\$\{?' + re.escape(var) + r'\b', joined),
     f'the "changed containers:" echo never interpolates the assigned var {var}')
for ln in marker:
    need('$(' not in ln, f'the echo line {ln.strip()!r} re-inlines a command substitution (t10 discipline)')
for tok in ('EVENT_NAME', 'EVENT_BEFORE', 'SHA', 'BASE_SHA', 'HEAD_SHA', 'MARKER_SHA'):
    need(re.search(r'\b' + tok + r'\b', joined),
         f'the echo never names {tok} — legibility is set + event + the endpoint values the step '
         'holds (OQ-e/OQ-k ruling; run -5 adds MARKER_SHA so the marker-fed verdict names its base source too)')
need(text.count('$(bash scripts/forgejo-container-detect.sh') == 1,
     'a second detect command substitution appeared — exactly the assignment may invoke the detector')
need(sum(1 for ln in text.splitlines() if 'changed-containers=' in ln) == 1,
     'more than one line writes changed-containers= — the emit line stays the sole output carrier')
warn = [ln for ln in text.splitlines() if '::warning::' in ln]
need(warn, 'no ::warning:: for an empty push/PR set — the empty outcome must be loud in the job log (a marked log line, nothing more on this build)')
# C16 AC5: the detector never emits bare '[]' — the empty resolution is the
# '["none"]' sentinel cell. The step still TESTS BOTH literals: the sentinel is
# the shipped empty answer and '[]' stays as the belt against a rolled-back
# script (an un-caught bare '[]' would hand the matrix a zero-cell with the
# warning silenced). A comparison line carries both.
need(any(re.search(r'\$\{?' + re.escape(var), ln) and '["none"]' in ln and '[]' in ln for ln in text.splitlines()),
     'no line compares the assigned set against BOTH the \'["none"]\' sentinel and the belt \'[]\' — C16: the '
     'sentinel is the empty answer the warning must fire on, the bare-\'[]\' belt stays against a rolled-back script')
need('workflow_dispatch' in text,
     'the step never names workflow_dispatch — dispatch-empty is correct semantics and stays '
     'un-annotated (OQ-e exemption), so the warning branch must carry the event it skips')
# C16-7 re-truth: the empty-set warning used to announce that "both build arms
# will skip" — under D52 the arms MATERIALIZE on every fire and only their
# steps skip, so the stale sentence is dead vocabulary and the message must
# say the legs REPORT nothing-to-build.
need(not any(re.search(r'(?i)(arms?|legs?|jobs?)\s+will\s+skip', ln) for ln in warn),
     'the empty-set warning still promises the build arms WILL SKIP — job-level skips are exactly the class D52 '
     'removed (arms materialize and report); re-truth the sentence (C16-7)')
need(any('nothing-to-build' in ln for ln in warn),
     'the empty-set warning never says the build legs will report nothing-to-build — the re-truthed C16-7 wording '
     'is what tells the operator the leg runs and the empty set is a success answer')
PY
  then
    return 1
  fi
  # The behavioral half of t14: the before == sha exemption shipped MISSING in
  # C01 round 1 and survived every static clause of this leg — a text pin of a
  # compound guard line is the wrong tool, the exemption SCOPE is a fact of
  # execution. Five faithful payload scenarios (marker unset), executed against
  # the shipped run body + shipped detector in a scratch git repo: only the
  # dispatch no-op, the before==sha no-op and a non-empty set stay silent; a
  # real empty push range and a real empty PR merge-base range both warn. Run
  # -5 keeps those five byte-equivalent as the marker-MISSING bootstrap proofs
  # (AC2's posture survives the re-scope — verified against the round-5
  # marker-presence gate: dispatch and before==sha stay silent, both real
  # empty ranges still warn, none of the five hinged on the dead push-event
  # calm-gate) and adds four marker-set shapes (run -5's three push-era ones
  # plus the C15 call-era verified-empty case). The
  # all-zero first-push shape is deliberately not pinned here (the detector
  # owns that announcement, d11; the step warning there is the shipped
  # behavior, and neither posture may be demanded by this leg).
  local sdir="$TMP/t14-step"
  rm -rf "$sdir"; mkdir -p "$sdir/containers/alpha" "$sdir/scripts" \
    || { printf 'FAIL: t14: harness could not stage the step-run scratch dir\n' >&2; return 1; }
  cp "$HELP" "$sdir/scripts/forgejo-container-detect.sh" \
    || { printf 'FAIL: t14: harness could not copy the shipped detector into the scratch repo\n' >&2; return 1; }
  printf 'FROM scratch\n' > "$sdir/containers/alpha/Dockerfile"
  echo readme > "$sdir/README.md"
  git -C "$sdir" init -q . && git -C "$sdir" config user.email test@example.invalid && git -C "$sdir" config user.name test \
    && git -C "$sdir" add -A && git -C "$sdir" commit -qm a \
    || { printf 'FAIL: t14: harness could not init the scratch git repo (scratch trees must be their own repo)\n' >&2; return 1; }
  local S_A S_B S_C S_D
  S_A=$(git -C "$sdir" rev-parse HEAD) || return 1
  echo readme2 > "$sdir/README.md"
  git -C "$sdir" add -A && git -C "$sdir" commit -qm b || return 1
  S_B=$(git -C "$sdir" rev-parse HEAD) || return 1
  # Commit d (README-only, so the containers tree still equals A's) gives the
  # run -5 marker scenarios their distinct triple: marker=A, before=B, sha=D is
  # a chart-only marker range whose before range differs from the marker's
  # ancestor position — without it every marker-empty shape would collapse onto
  # marker==before and could not show the guard reads MARKER_SHA.
  echo readme3 > "$sdir/README.md"
  git -C "$sdir" add -A && git -C "$sdir" commit -qm d || return 1
  S_D=$(git -C "$sdir" rev-parse HEAD) || return 1
  echo change > "$sdir/containers/alpha/Dockerfile"
  git -C "$sdir" add -A && git -C "$sdir" commit -qm c || return 1
  S_C=$(git -C "$sdir" rev-parse HEAD) || return 1
  if ! python3 - "$WF" "$sdir/step.sh" <<'PY'
import re, sys, yaml
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('detect-changes') or {}).get('steps') or []
texts = [str(s.get('run', '')) for s in steps
         if isinstance(s, dict) and 'run' in s and 'changed-containers=' in str(s.get('run', ''))]
if len(texts) != 1:
    print(f'FAIL: t14: {len(texts)} run bodies carry changed-containers=, expected the one emit step (body not staged for execution)', file=sys.stderr)
    sys.exit(1)
# C07: the select interpolations resolve EMPTY in staging (both accessors —
# these scenarios prove the BLANK= marker/payload arms stay byte-for-behavior;
# the value-carrying grammar arms are executed against the script in d23).
body = re.sub(r'\$\{\{[^}]*inputs\.select[^}]*\}\}', '', texts[0])
open(sys.argv[2], 'w').write(body)
PY
  then
    return 1
  fi
  # The sweep list: every env key the detect step declares is forced EMPTY
  # below the fixed pairs (C07: the select carrier's key NAME is dev's wiring
  # choice; the scenarios override via "$@" afterwards, so a value-carrying
  # shape can never depend on an ambient leftover).
  SWEEP=$(python3 - "$WF" <<'PY'
import sys, yaml
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('detect-changes') or {}).get('steps') or []
keys = set()
for s in steps:
    if isinstance(s, dict) and 'changed-containers=' in str(s.get('run', '')):
        keys |= set((s.get('env') or {}))
print(' '.join('%s=' % k for k in sorted(keys)))
PY
)
  # A real dispatch/PR payload still carries forgejo.sha (the dispatch
  # ref's commit; the PR head), and EVENT_BEFORE resolves empty — the
  # scenarios pass those faithful shapes so no mutation can hide a dropped
  # dispatch exemption behind the empty==empty before==sha exemption.
  t14_step_warn "$sdir" 'empty dispatch list'        no  EVENT_NAME=workflow_dispatch SELECT= "SHA=$S_C" || return 1
  t14_step_warn "$sdir" 'before-equals-sha push'     no  EVENT_NAME=push "EVENT_BEFORE=$S_B" "SHA=$S_B" || return 1
  t14_step_warn "$sdir" 'real empty push range'      yes EVENT_NAME=push "EVENT_BEFORE=$S_A" "SHA=$S_B" || return 1
  t14_step_warn "$sdir" 'real empty PR range'        yes EVENT_NAME=pull_request "BASE_SHA=$S_A" "HEAD_SHA=$S_B" "SHA=$S_B" || return 1
  t14_step_warn "$sdir" 'non-empty push set'         no  EVENT_NAME=push "EVENT_BEFORE=$S_A" "SHA=$S_C" || return 1
  # Run -5's marker-set scenarios (chunk Tests): (a) marker==sha — a re-run of
  # a succeeded push, the quiet-verify shape of the replaced re-run law — must
  # exit info, not warn; (b) marker=A, sha=D, before=B: a chart-only marker
  # range, the bucket-A over-fire wake whose emptiness the marker PROVES, also
  # exits info while the same endpoints without a marker still warn (the
  # shipped shape one line above); (c) marker set with a non-empty answer keeps
  # the no-warning posture and names the marker in the echo. All three stay
  # silent as ::notice::-free plain echoes (runner v13.2.0). The C15 M1
  # review-fold adds the call-era twin of (b): under the final trigger set
  # EVERY fan arrives as workflow_call, and the calm branch is gated on MARKER
  # PRESENCE, not on the dead push event (the M1 blocker: the same endpoints
  # warned under the push-only gate the fix replaced).
  t14_step_marker "$sdir" 'marker-equals-sha push'        info    -  EVENT_NAME=push "EVENT_BEFORE=$S_B" "SHA=$S_C" "MARKER_SHA=$S_C" || return 1
  t14_step_marker "$sdir" 'marker-verified-empty push'    info    -  EVENT_NAME=push "EVENT_BEFORE=$S_B" "SHA=$S_D" "MARKER_SHA=$S_A" || return 1
  t14_step_marker "$sdir" 'marker set, non-empty push'    visible "$S_A" EVENT_NAME=push "EVENT_BEFORE=$S_B" "SHA=$S_C" "MARKER_SHA=$S_A" || return 1
  t14_step_marker "$sdir" 'marker-verified-empty call run' info   -  EVENT_NAME=workflow_call EVENT_BEFORE= "SHA=$S_D" "MARKER_SHA=$S_A" || return 1
  # C16 AC5 executed shapes: the EMPTY resolution must reach the step as the
  # '["none"]' sentinel cell (a bare '[]' is the zero-cell matrix that never
  # materialized the wrapper — runs #433/#434), and a non-empty set must not
  # carry the sentinel. Posture (warn/silent) is re-proved by these too.
  t14_step_sentinel "$sdir" empty-cell  silent EVENT_NAME=workflow_dispatch "SHA=$S_C" || return 1
  t14_step_sentinel "$sdir" empty-cell  warn   EVENT_NAME=push "EVENT_BEFORE=$S_A" "SHA=$S_B" || return 1
  t14_step_sentinel "$sdir" real-cell   silent EVENT_NAME=push "EVENT_BEFORE=$S_A" "SHA=$S_C" || return 1
  ok "t14: the detect step echoes changed containers: with the event, endpoint and MARKER_SHA tokens, and the warning scope executes right on twelve shapes — empty push/PR ranges without a marker warn, the dispatch no-op, the before==sha no-op and non-empty sets stay silent, the marker-verified-empty shapes (push and workflow_call alike, plus marker==sha) exit with the plain verified-empty info line and no annotation, and the empty resolutions arrive as the '[\"none\"]' sentinel cell (warned or dispatch-silent) while a real set carries no sentinel (executed, not just texted; job-log legibility only, no UI-chip claim) [run -2 C01, invariant 6; run -5 C01 AC3; round-5 C15 M1; C16 AC5]"
}

leg_t15() {
  if ! python3 - <<'PY'
import re, sys

path = 'scripts/forgejo-container-detect.sh'
lines = open(path).read().splitlines()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t15: {msg}', file=sys.stderr)
        sys.exit(1)


# r3's || true ban stops at the workflow file; the detector's own loud-failure
# posture (its no-masking comment) had zero teeth — re-adding a silencer
# survived 29/29 (EXPLORE section 6). The channel law pairs with it: stdout is
# the JSON carrier, so errexit is what propagates a bad range to the step.
first_set = next((ln for ln in lines if re.match(r'^set\b', ln)), None)
need(first_set is not None and first_set.strip() == 'set -eu',
     f'the first top-level set command is {first_set!r}, expected exactly "set -eu" — without '
     'errexit, the 128 propagation d13 pins is a lie')
need(not any(re.match(r'^set \+e', ln) for ln in lines), 'set +e appears — errexit is re-disabled somewhere')

try:
    start = next(i for i, ln in enumerate(lines) if re.match(r'^detect\(\)', ln))
except StopIteration:
    need(False, 'no detect() function to scope the scan to (harness fault, not a code red)')
end = next((i for i in range(start + 1, len(lines)) if lines[i] == '}'), None)
need(end is not None, 'detect() body does not close at column 0 (harness fault, not a code red)')

for ln in lines[start + 1:end]:
    st = ln.strip()
    if not st or st.startswith('#') or not re.search(r'\bgit\b', st):
        continue
    need('|| true' not in st and '|| :' not in st and '2>/dev/null' not in st
         and '>/dev/null' not in st and '&>' not in st and not st.startswith('if git'),
         f'a git call in detect() gained a silencer: {st!r} — a range that cannot resolve must '
         "fail the job, never report 'nothing changed'")

# C26-D5: the next-n verb died with its caller (aislop dead-vocabulary law) —
# the verb token, the function name and the usage-line spelling must all be
# gone, header prose included. The registry N now derives from the git-tag
# ledger via scripts/forgejo-tag-state.sh; this script stays pure detection.
bad = [i + 1 for i, ln in enumerate(lines) if re.search(r'next[-_]n', ln)]
need(not bad, f'the dead next-n vocabulary survives at line(s) {bad} — the verb, its function and its usage line died at C26 (C26-D5, D66 ruling 3)')

# The || true exemption dies with its only occupant (next-n's month grep): no
# silencer anywhere outside comments. A tolerated absence filter that is no
# longer needed is just a swallowed failure waiting to happen.
for ln in lines:
    st = ln.strip()
    if st and not st.startswith('#'):
        need('|| true' not in st and '|| :' not in st,
             f'a "|| true" silencer at {st!r} — the one tolerated occurrence died with next-n '
             '(C26-D5); anywhere else it turns a real failure green')

# C16-6: the sentinel law belongs in the header doc, where a reader learns
# the output contract: an empty set is answered by the ["none"] sentinel cell
# and its stderr announce, never a bare [].
need(any('sentinel' in ln.lower() for ln in lines[:25]),
     'the script header doc never states the sentinel law (C16-6) — the empty-set answer contract (["none"] + the stderr announce, never bare []) must be readable where the stdout contract is documented')
PY
  then
    return 1
  fi
  ok "t15: set -eu stands and no git call in detect() carries || true, 2>/dev/null, a masking redirect or an if-git soft-pedal; the dead next-n vocabulary is banned script-wide and the || true exemption died with its only occupant (C26-D5) [run -2 C01, invariant 5; C26 re-aim]"
}

# --- Run -5 marker pins (t16-t17): the shared marker — fence + resolver law ----
# C15 re-aim: the advance job DELETED here (its executed shape now rides
# forgejo-main-sync.sh t15/t16 — the aggregate writer); what stays is the
# single-writer FENCE over this file plus the resolver battery on the
# shared ci/last-built ref.

leg_t16() {
  [ -f "$WF" ] || { printf 'FAIL: t16: %s does not exist\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import os, re, sys, yaml

path = sys.argv[1]
doc = yaml.safe_load(open(path))
jobs = (doc or {}).get('jobs') or {}
REF = 'refs/heads/ci/last-built'


def need(cond, msg):
    if not cond:
        print(f'FAIL: t16: {msg}', file=sys.stderr)
        sys.exit(1)


adv = [n for n in jobs if 'advance' in str(n)]
need(not adv,
     f'this builder still carries advance job(s) {adv} — C15 deletes them (the aggregate writer lives in main-sync.yaml; a per-builder advance on the SHARED branch is the poison D54 ruled out: one green fire would swallow the sibling failed range)')
raw = open(path).read()
pushes = [ln.strip() for ln in raw.splitlines()
          if re.search(r'git\s+push', ln) and REF in ln and not ln.strip().startswith('#')]
need(not pushes,
     f'the file carries marker-push statements outside any job pin ({pushes[:2]!r}) — a hidden writer dodges the single-writer fence (C15 AC5)')
need(REF in raw,
     f'the resolver no longer names {REF} — a builder that stopped READING the shared marker hands every run the payload fallback and re-opens the delivery-loss class (C14 adoption stands through C15)')
# Named readers/writers set — the #56 join-point (D55): the ref may live ONLY
# in the allow-set, and among those files exactly main-sync.yaml pushes it.
# cf-56 C04 (card #56): coder-template-push.yaml JOINS the allow-set in its
# own commit as a READER (the OQ11 shared marker, the OQ10 fan member) —
# it does not route around this leg, and it never writes the ref.
ALLOW = {'build-containers.yaml', 'build-charts.yaml', 'main-sync.yaml', 'coder-template-push.yaml'}
writers = set()
for dirpath, _dn, filenames in os.walk(os.path.dirname(path)):
    for name in sorted(filenames):
        if not name.endswith(('.yaml', '.yml')):
            continue
        p2 = os.path.join(dirpath, name)
        txt = open(p2).read()
        if name not in ALLOW:
            need(REF not in txt,
                 f'{p2} names the shared marker ref outside the set {sorted(ALLOW)} — a new builder joins the set in its own commit (card #56), it does not route around this leg')
            continue
        if any(REF in ln and re.search(r'git\s+push', ln) and not ln.strip().startswith('#')
               for ln in txt.splitlines()):
            writers.add(name)
need(writers == {'main-sync.yaml'},
     f'marker-push carriers are {sorted(writers)}, expected exactly [main-sync.yaml] — the readers (the two builders + the coder-template workflow) carry zero marker pushes and the aggregate is the single writer (C15 AC5, D54; C04 OQ11)')
PY
  then
    return 1
  fi
  ok "t16: no advance job and zero marker pushes in this file; the resolver still names refs/heads/ci/last-built; the ref lives in no .forgejo workflow outside {build-charts.yaml, build-containers.yaml, coder-template-push.yaml, main-sync.yaml}; of that four-file set only main-sync.yaml carries a marker push — the single-writer fence (C04: the coder-template workflow joins as a reader); executed writes live in forgejo-main-sync.sh (C15 §D t16 re-aim, AC5/D54/D55)"
}

leg_t17() {
  local sdir="$TMP/t17"
  rm -rf "$sdir"; mkdir -p "$sdir" \
    || { printf 'FAIL: t17: harness could not stage the t17 scratch dir\n' >&2; return 1; }
  if ! python3 - "$WF" "$sdir/resolver-call.sh" "$sdir/resolver-pr.sh" <<'PY'
import sys, yaml

wf, call_out, pr_out = sys.argv[1:4]
jobs = (yaml.safe_load(open(wf)) or {}).get('jobs') or {}


def fail(msg):
    print(f'FAIL: t17: {msg}', file=sys.stderr)
    sys.exit(1)


det = (jobs.get('detect-changes') or {}).get('steps') or []


def locate(pred):
    for i, s in enumerate(det):
        if isinstance(s, dict) and pred(s):
            return i, s
    return None, None


mi, mstep = locate(lambda s: s.get('id') == 'marker')
if mi is None or not str((mstep or {}).get('run', '')):
    fail('detect-changes carries no run step with id: marker to stage — the resolver is absent')
di, _d = locate(lambda s: 'diag' in str(s.get('name', '')))
ti, _t = locate(lambda s: 'changed-containers=' in str(s.get('run', '')))
if di is None or ti is None:
    fail('harness cannot locate the diag/detect steps to pin the resolver position (harness fault, not a code red)')
if not di < mi < ti:
    fail(f'the id: marker step sits at index {mi}, not between diag ({di}) and the detect step ({ti}) — the resolver position is law')
# C15: the advance-exec half of this battery moved to forgejo-main-sync.sh
# (the aggregate writer); the resolver stays and its marker-side event is now
# workflow_call (the push arm is gone with the trigger — D56).
mtext = str(mstep.get('run', ''))
open(call_out, 'w').write(mtext.replace('${{ forgejo.event_name }}', 'workflow_call') + '\n')
open(pr_out, 'w').write(mtext.replace('${{ forgejo.event_name }}', 'pull_request') + '\n')
PY
  then
    printf 'FAIL: t17: could not stage the resolver step bodies from %s\n' "$WF" >&2
    return 1
  fi
  local R="$sdir/remote.git" W="$sdir/work" W2="$sdir/work2" W3="$sdir/work3"
  git init -q --bare "$R" >/dev/null 2>&1 \
    || { printf 'FAIL: t17: harness could not init the scratch bare remote\n' >&2; return 1; }
  git clone -q "$R" "$W" 2>/dev/null \
    || { printf 'FAIL: t17: harness could not clone the empty scratch remote\n' >&2; return 1; }
  git -C "$W" config user.email test@example.invalid && git -C "$W" config user.name test \
    || { printf 'FAIL: t17: harness could not configure the scratch clone\n' >&2; return 1; }
  echo built > "$W/keep.txt"
  git -C "$W" add -A && git -C "$W" commit -qm a && git -C "$W" push -q origin HEAD:refs/heads/main \
    || { printf 'FAIL: t17: harness could not seed the scratch remote\n' >&2; return 1; }
  local HEAD1; HEAD1=$(git -C "$W" rev-parse HEAD) || return 1
  local rc MARK1 MARK2 HEAD2 GOT
  local garbage; garbage=$(printf 'z%.0s' {1..40})

  # (c1) resolver, marker ABSENT on a call run: bootstrap shape — exit 0,
  # sha= emitted empty (the tip-only detect arm reads it next)
  rm -f "$sdir/out"; rc=0
  ( cd "$W" && env GITHUB_OUTPUT="$sdir/out" EVENT_NAME=workflow_call MARKER_SHA= bash "$sdir/resolver-call.sh" ) >"$sdir/resolver-absent.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] \
    || { printf 'FAIL: t17: the resolver exited %d with the marker absent on a call run — a missing marker is the bootstrap shape: emit sha= empty, exit 0 — see %s\n' "$rc" "$sdir/resolver-absent.log" >&2; return 1; }
  grep -q '^sha=$' "$sdir/out" \
    || { printf 'FAIL: t17: absent-marker output is [%s], expected an empty sha= emission — steps.marker.outputs.sha must be DEFINED on every event (a missing output key unsets the detect env)\n' "$(tr '\n' ';' < "$sdir/out" 2>/dev/null)" >&2; return 1; }

  # create the marker directly (the WRITER is main-sync now — this battery
  # only consumes), then (c2) resolver with the marker present+reachable.
  git -C "$W" push -q origin "HEAD:refs/heads/ci/last-built" \
    || { printf 'FAIL: t17: harness could not seed the scratch marker (setup fault)\n' >&2; return 1; }
  rm -f "$sdir/out"; rc=0
  ( cd "$W" && env GITHUB_OUTPUT="$sdir/out" EVENT_NAME=workflow_call MARKER_SHA= bash "$sdir/resolver-call.sh" ) >"$sdir/resolver-present.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] \
    || { printf 'FAIL: t17: the resolver exited %d with a present, reachable marker — see %s\n' "$rc" "$sdir/resolver-present.log" >&2; return 1; }
  GOT=$(sed -n 's/^sha=//p' "$sdir/out" | tail -n1)
  [ "$GOT" = "$HEAD1" ] \
    || { printf 'FAIL: t17: the resolver answered sha=%s, expected the marker oid %s (present+reachable must hand detect the marker, not an empty fallback)\n' "$GOT" "$HEAD1" >&2; return 1; }

  # (c3) resolver, marker unreachable from THIS checkout (advanced from a
  # sibling clone the checkout never fetched): LOUD fail naming the value and
  # the owner verbs — never a silent downgrade to the fallback.
  cp -a "$W" "$W2" || { printf 'FAIL: t17: harness could not copy the scratch clone\n' >&2; return 1; }
  echo ahead > "$W2/ahead.txt"
  git -C "$W2" add -A && git -C "$W2" commit -qm ff-ahead || return 1
  HEAD2=$(git -C "$W2" rev-parse HEAD) || return 1
  git -C "$W2" push -q origin "HEAD:refs/heads/ci/last-built" \
    || { printf 'FAIL: t17: harness could not pre-move the scratch marker fast-forward (setup fault)\n' >&2; return 1; }
  rm -f "$sdir/out"; rc=0
  ( cd "$W" && env GITHUB_OUTPUT="$sdir/out" EVENT_NAME=workflow_call MARKER_SHA= bash "$sdir/resolver-call.sh" ) >"$sdir/resolver-orphan.log" 2>&1 || rc=$?
  [ "$rc" -ne 0 ] \
    || { printf 'FAIL: t17: the resolver exited 0 although the marker (%s) is unreachable from the checkout — an orphaned marker must fail loud, not downgrade this run to the payload fallback in silence\n' "$HEAD2" >&2; return 1; }
  grep -qF -- "$HEAD2" "$sdir/resolver-orphan.log" \
    || { printf 'FAIL: t17: the orphaned-marker fail does not name the marker sha — a die that hides which value broke it is not diagnosable from the job log\n' >&2; return 1; }
  grep -qiE 'reset|delete' "$sdir/resolver-orphan.log" \
    || { printf 'FAIL: t17: the orphaned-marker fail carries no owner note (reset or delete the ref) — the message must say what unblocks the run\n' >&2; return 1; }

  # (c4) resolver, non-hex garbage from ls-remote (PATH shim answers the read):
  # fatal, naming the value.
  local shim="$sdir/shim" realgit
  mkdir -p "$shim" || return 1
  realgit=$(command -v git) || return 1
  printf '#!/bin/sh\nif [ "$1" = ls-remote ]; then printf "%%s\\trefs/heads/ci/last-built\\n" "%s"; exit 0; fi\nexec %s "$@"\n' \
    "$garbage" "$realgit" > "$shim/git" || return 1
  chmod +x "$shim/git" || return 1
  rm -f "$sdir/out"; rc=0
  ( cd "$W" && env PATH="$shim:$PATH" GITHUB_OUTPUT="$sdir/out" EVENT_NAME=workflow_call MARKER_SHA= bash "$sdir/resolver-call.sh" ) >"$sdir/resolver-garbage.log" 2>&1 || rc=$?
  [ "$rc" -ne 0 ] \
    || { printf 'FAIL: t17: the resolver accepted a non-hex ls-remote value (%s) with exit %d — garbage in the marker ref is fatal, not a bootstrap reinterpretation\n' "$garbage" "$rc" >&2; return 1; }
  grep -qF -- "$garbage" "$sdir/resolver-garbage.log" \
    || { printf 'FAIL: t17: the non-hex resolver fail does not name the garbage value — the die must be self-describing\n' >&2; return 1; }

  # (c5) non-marker-side events: sha= emitted, exit 0, NO network — the dead
  # origin makes any read die loudly; PR/dispatch arms stay empty-emitting.
  mkdir -p "$W3" \
    && ( cd "$W3" && git init -q . && git config user.email test@example.invalid && git config user.name test \
         && echo x > x.txt && git add -A && git commit -qm x && git remote add origin "$sdir/no-such-remote.git" ) \
    || { printf 'FAIL: t17: harness could not build the dead-origin clone\n' >&2; return 1; }
  rm -f "$sdir/out"; rc=0
  ( cd "$W3" && env GITHUB_OUTPUT="$sdir/out" EVENT_NAME=pull_request MARKER_SHA= bash "$sdir/resolver-pr.sh" ) >"$sdir/resolver-pr.log" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] \
    || { printf 'FAIL: t17: the resolver exited %d on pull_request against a DEAD origin — non-marker-side events must emit sha= empty and exit 0 with no network read\n' "$rc" >&2; return 1; }
  grep -q '^sha=$' "$sdir/out" \
    || { printf 'FAIL: t17: the pull_request resolver run wrote no empty sha= output — the detect env must never go missing-and-unset off the marker side\n' >&2; return 1; }
  ok "t17: executed offline against a scratch bare remote on the CALL side — the resolver emits empty for an absent marker, emits the marker sha when present+reachable, fails LOUD naming the value for an orphaned marker (with the reset-or-delete owner note) and for non-hex garbage, and stays network-free emitting sha= on pull_request; the advance-exec half of this battery now lives in forgejo-main-sync.sh t16 (the aggregate writer, C15 §D) [run -5 C01 AC5; round-5 C15]"
}

# --- C02 run -1 ROLE/dual-registry legs (r1-r5): build-containers.yaml --------

# r1-r5 pin the run -1 contract on .forgejo/workflows/build-containers.yaml
# alone (no-mixing: they read no other file). The guard bytes are the
# owner-confirmed cannot-error spellings — an expression ERROR fails a job on
# the deployed runner while a false guard merely skips it, and no live probe
# will have exercised this engine before the first real run (OQ-3 ruling), so
# the pin is byte-exact.

leg_r1() {
  [ -f "$WF" ] || { printf 'FAIL: r1: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import sys, yaml

path = sys.argv[1]
doc = yaml.safe_load(open(path))
jobs = (doc or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: r1: {msg}', file=sys.stderr)
        sys.exit(1)


# C02 AC2 pinned bytes, C16-D52 re-aim. Unset ROLE widens (== null also covers
# set-but-empty), contains is case-insensitive substring and never errors;
# swapping contains for == or dropping the null clause reddens the byte
# comparison (mutation teeth). fromJSON stays banned exactly where the OQ-2
# ruling puts it: it may not guard and never evaluates an instance-set value,
# because a hand-typed ROLE that is unset/empty/non-JSON ERRORS and fails the
# job. C16 rewrote the build-release/build-pr spellings: the event term and the
# run-5 != '[]' short-circuit LEFT the job guard (D52: an if-skipped child
# never materializes and never terminates its wrapper — runs #433 and #434) and
# all three guards are now the SAME role-only string, the root guard verbatim.
ROLE_ONLY = "vars.ROLE == null || contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')"

# Run -5: the trio stays the byte-pinned contract; advance-marker is permitted
# by the same exact-set form as t5 (the run-5 advance allowance died with
# D54's single-writer law — a per-builder advance is the poison; C15/D49's
# terminal lane-complete REPLACES it as the sanctioned fourth name). The three
# guard bytes re-aimed with C16 to the role-only form; the step-level event/
# set legs those terms moved into are leg_t5b's job.
need(set(jobs) == {'detect-changes', 'build-release', 'build-pr', 'lane-complete'},
     f'jobs keys are {sorted(jobs)}, expected EXACTLY the C02 trio + C15/D49 lane-complete (r1 job-split; no advance allowance — the retired per-builder writer class)')
for name in ('detect-changes', 'build-release', 'build-pr'):
    got = (jobs.get(name) or {}).get('if')
    need(got == ROLE_ONLY,
         f'{name}.if is {got!r}, expected exactly the role-only byte {ROLE_ONLY!r} (C16 D52: the role test is the '
         'ONLY job-level decision — the event and empty-set terms moved to step level; byte-exact, the C02 cannot-error spelling)')

ifs = [str(j.get('if') or '') for j in jobs.values() if isinstance(j, dict)]
ifs += [str(s.get('if') or '') for j in jobs.values() if isinstance(j, dict)
        for s in (j.get('steps') or []) if isinstance(s, dict)]
bad_ifs = [v for v in ifs if 'fromjson' in v.lower()]
need(not bad_ifs,
     f'fromJSON sits in a job/step if: ({bad_ifs!r}) — a guard may not use a function that errors on unset or malformed input (OQ-2: an error fails the job; a false guard only skips)')

carriers = []


def collect(node, where):
    if isinstance(node, str):
        if 'fromjson' in node.lower():
            carriers.append((where, node))
    elif isinstance(node, dict):
        for k, v in node.items():
            collect(v, f'{where}.{k}')
    elif isinstance(node, list):
        for i, v in enumerate(node):
            collect(v, f'{where}[{i}]')


collect(doc, 'doc')
for where, s in carriers:
    need('needs.detect-changes.outputs.changed-containers' in s and 'vars.' not in s,
         f'fromJSON outside the sanctioned matrix carrier: {where} is {s!r} — the only sanctioned fromJSON parses the DETECTOR\'s own JSON output (C02 Tasks carry it over; t5 pins it); it never evaluates a vars.* instance-set value (OQ-2)')
PY
  then
    return 1
  fi
  ok "r1: the three pinned if: byte-strings are exact over the C02 trio (advance-marker, where present, is t16's contract); fromJSON guards nothing and never evaluates a vars.* value (matrix-over-detector-output is the one carrier) [C02 AC2; run -5 both-trees set form]"
}

leg_r2() {
  [ -f "$WF" ] || { printf 'FAIL: r2: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps_txt = [str(s.get('run', '')) for s in ((jobs.get('build-release') or {}).get('steps') or [])
             if isinstance(s, dict) and 'run' in s]


def need(cond, msg):
    if not cond:
        print(f'FAIL: r2: {msg}', file=sys.stderr)
        sys.exit(1)


# C26-RE-AIMED ORDER LAW (C26-D2, chunk order rule: changed-set resolve ->
# build matrix -> push order -> mint AFTER the green publish): the ledger read
# happened ONCE in detect (the nmap output is this job's INPUT — the t12 wall),
# so at build-release level the law reads: both belt walks COMPLETE before the
# first docker push (no arm publishes at an N the registries have not been
# checked against), and the tag mint runs only AFTER every push (a half-
# published cell earns no tag). The dead union-max vocabulary stays banned
# here as an independent tooth (t11 carries the same ban from the read side).
need(steps_txt, 'no build-release job with run steps (C02 owns the dual-arm release job; C26 keeps the belt, kills the source)')

statements = []
for text in steps_txt:
    buf = ''
    for ln in text.splitlines():
        st = ln.strip()
        if st.endswith('\\'):
            buf = (buf + ' ' + st[:-1].strip()).strip()
            continue
        if st or buf:
            statements.append((buf + ' ' + st).strip())
        buf = ''

push_i = [i for i, s in enumerate(statements) if 'docker push' in s]
read_i = [i for i, s in enumerate(statements)
          if 'curl' in s and ('manifests/' in s or 'ghcr.io/token' in s)]
mint_i = [i for i, s in enumerate(statements) if 'forgejo-tag-state' in s]
need(push_i, 'no docker push in build-release — the release arms must publish the three-tag mirror')
need(read_i, 'no belt reads (token / manifests walk) in build-release run steps — the collision belt survives C26 (C26-D2): both sides are walked before anything publishes')
need(max(read_i) < min(push_i),
     'a belt read or walk sits at or after the first docker push — the ledger-derived N must be advanced past EVERY manifest either registry already holds before the first push (r2\'s law, re-aimed from \"both lists read\" to \"ledger read + both walks\": the registries are checked, not read)')
need(mint_i, 'no forgejo-tag-state call in build-release — the per-cell mint closes the release leg (C26-D4, D70: tag mint joins the lane after both registry pushes)')
need(min(mint_i) > max(push_i),
     'the tag mint statement precedes (or interleaves) a docker push — mint-after-green-publish is the order law: a cell that did not finish publishing earns no ledger credit, and a tag under a half-push would bank a version the registries do not both carry')

joined = '\n'.join(steps_txt)
for tok, why in (
        ('tags/list', 'the registry tag-list read is back — it was the union-max source and died with it (D66 ruling 3)'),
        ('next-n', 'next-n is back — dead verb since C26 (C26-D5)')):
    need(tok not in joined, why)
need(not re.search(r'(?m)^\s*n_(ghcr|forge)\s*=', joined),
     'the n_ghcr/n_forge union-max counters are back — D69 retired them; the single N is the nmap entry, which the belt only advances')
PY
  then
    return 1
  fi
  ok "r2: the C26 order law — both belt walks finish before the first docker push and the forgejo-tag-state mint follows every push; the ledger N arrives via nmap and the tags/list/next-n/union-max vocabulary stays banned [C02 AC5 re-aim; RD8; C26-D2/D4]"
}

leg_r3() {
  [ -f "$WF" ] || { printf 'FAIL: r3: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: r3: {msg}', file=sys.stderr)
        sys.exit(1)


def statements_of(job):
    text = '\n'.join(str(s.get('run', '')) for s in ((jobs.get(job) or {}).get('steps') or [])
                     if isinstance(s, dict) and 'run' in s)
    out, buf = [], ''
    for ln in text.splitlines():
        st = ln.strip()
        if st.endswith('\\'):
            buf = (buf + ' ' + st[:-1].strip()).strip()
            continue
        if st or buf:
            out.append((buf + ' ' + st).strip())
        buf = ''
    return out


def side(stmt):
    low = stmt.lower()
    if 'ghcr' in low:
        return 'ghcr'
    if 'forge' in low:
        return 'forge'
    return None


# RD8 arm order: ghcr pushes strictly before forge pushes, so any half-failed
# run leaves the GAP on the forge side — the newer line the fleet's pins have
# not adopted (ghcr stays authoritative for Renovate). Attribution rides the
# registry token in the push line or its enclosing for: list (header pin);
# an unattributable push cannot be ordered and fails the leg.
steps_rel = statements_of('build-release')
need(steps_rel, 'no build-release job with run steps (C02 owns the dual-arm release job)')

arms = []
unattributed = []
stack = []
for i, s in enumerate(steps_rel):
    if s.startswith('#'):
        continue
    m = re.match(r'^for\b[^;]*\bin\b(.*)$', s)
    if m:
        stack.append(re.sub(r';\s*do\s*$', '', m.group(1)).strip())
    elif re.match(r'^done\b', s):
        if stack:
            stack.pop()
    if 'docker push' in s:
        a = side(s) if side(s) else (side(stack[-1]) if stack else None)
        if a is None:
            unattributed.append(s)
        else:
            arms.append((i, a))

if unattributed:
    need(False,
         f'{len(unattributed)} unattributable docker push statement(s) (e.g. {unattributed[0]!r}) — name the registry token (ghcr/forge) in the push line or its enclosing for: list so the arm order is pinnable')
ghcr_i = [i for i, a in arms if a == 'ghcr']
forge_i = [i for i, a in arms if a == 'forge']
need(ghcr_i, 'no ghcr-attributed push in build-release — the release pushes the three-tag mirror to ghcr')
need(forge_i, 'no forge-attributed push in build-release — the release mirrors the same three tags to the instance registry (OQ-6)')
need(max(ghcr_i) < min(forge_i),
     'a forge push precedes a ghcr push — RD8 orders the arms ghcr-then-forge so a half-failed run gaps the registry with no pinned consumers, never ghcr')

# R2 invariant 4 (C26 re-aim): a registry-arm failure must arrive loud — || true
# on a login/push/derivation/mint line would turn a rejected push or a refused
# tag create into a green lie. The mint line joins the roster (a swallowed
# tag-push red is a permanently zero-credit fan, the D76 class); next-n leaves
# it dead with the verb. Diag-only || true holds (env | grep ACTIONS_, docker
# buildx version) stay accepted; they are not login/push/derivation/mint lines.
loud = re.compile(r'docker login|docker push|\bcurl\b|forgejo-tag-state')
for jname, job in jobs.items():
    for s in statements_of(jname):
        if not s.startswith('#') and loud.search(s) and '|| true' in s:
            need(False, f'{jname}: a login/push/derivation/mint line swallows its failure with || true: {s!r} (R2 invariant 4 — a rejected push or refused mint must fail the step; D76: mint posture is die-LOUD)')
PY
  then
    return 1
  fi
  ok "r3: every ghcr push precedes every forge push in build-release; no || true on any login/push/derivation/mint line file-wide (the C26 mint line joins the loud roster — D76 die-LOUD posture) [C02 AC5, RD8, R2 invariant 4; C26 re-aim]"
}

leg_r4() {
  [ -f "$WF" ] || { printf 'FAIL: r4: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps_txt = [str(s.get('run', '')) for s in ((jobs.get('build-pr') or {}).get('steps') or [])
             if isinstance(s, dict) and 'run' in s]


def need(cond, msg):
    if not cond:
        print(f'FAIL: r4: {msg}', file=sys.stderr)
        sys.exit(1)


# D5/RD9: the PR tag is pr-<sanitized-branch>-<short-sha> on the forge
# registry, whose grammar accepts [A-Za-z0-9_][A-Za-z0-9._-]{0,127} — 128
# chars total. The sanitized component must therefore carry a length bound
# that leaves room for the pr- prefix and the -<sha>; the bound is applied
# BEFORE the push, so an over-long branch cannot push a rejected or truncated
# surprise. Static pin: a length/slice mechanism with an integer budget
# <=128 in a run statement preceding the first docker push (the budget value
# is the implementor's; the bound's existence and position are the contract).
need(steps_txt, 'no build-pr job with run steps (C02 adds build-pr for the forge-only pr- tag, NOTE 2)')
joined = '\n'.join(steps_txt)
need('pr-' in joined, 'build-pr assembles no pr- prefixed tag (D5)')
need('curatedforest' in joined, 'build-pr assembles no curatedforest/<image> forge ref (the PR tag lands in the instance registry only)')
for m in re.finditer(r'(?i)curatedforest', joined):
    need(m.group(0) == 'curatedforest',
         f'forge owner segment {m.group(0)!r} is not lowercase — OCI repository names are lowercase-only (RD6: curatedforest/<image>)')

statements = []
for text in steps_txt:
    buf = ''
    for ln in text.splitlines():
        st = ln.strip()
        if st.endswith('\\'):
            buf = (buf + ' ' + st[:-1].strip()).strip()
            continue
        if st or buf:
            statements.append((buf + ' ' + st).strip())
        buf = ''

push_i = [i for i, s in enumerate(statements) if 'docker push' in s]
need(push_i, 'no docker push in build-pr')
bound = None
for i, s in enumerate(statements):
    if i >= min(push_i) or s.startswith('#'):
        continue
    if re.search(r'\$\{#|:0:|\bhead -c\b|\bcut\b[^\n]*-c\b', s) and any(1 <= int(v) <= 128 for v in re.findall(r'\b(\d{1,3})\b', s)):
        bound = s
        break
need(bound,
     'no length bound guards the assembled pr- tag before the first push (forge tag grammar caps tags at 128 chars; C02 Tasks: total tag length <=127 via a bounded sanitized component — a ${#var}/slice/head -c check against a <=128 budget before docker push)')
PY
  then
    return 1
  fi
  ok "r4: build-pr's pr- tag carries a lowercase curatedforest owner segment and a length bound (<=128-shaped) applied before the first push [C02 AC5, RD9]"
}

leg_r5() {
  [ -f "$WF" ] || { printf 'FAIL: r5: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

path = sys.argv[1]
raw = open(path).read()
doc = yaml.safe_load(raw)


def need(cond, msg):
    if not cond:
        print(f'FAIL: r5: {msg}', file=sys.stderr)
        sys.exit(1)


# OQ-8 ruling: the registry host is blessed as a DERIVATION INPUT handed to
# steps via env:, banned as a guard predicate and banned as a literal URL.
# The parsed walk makes the posture structural: every forgejo.server_url
# string in the document must sit under an env: mapping — never an if: (that
# would decide by URL again) and never interpolated into a run: body (C02
# derives it once into FORGE_SERVER_URL and the shell works off the variable).
offenders = []


def walk(node, in_env, where):
    if isinstance(node, str):
        if 'forgejo.server_url' in node and not in_env:
            offenders.append(where)
    elif isinstance(node, dict):
        for k, v in node.items():
            walk(v, in_env or str(k) == 'env', f'{where}.{k}')
    elif isinstance(node, list):
        for i, v in enumerate(node):
            walk(v, in_env, f'{where}[{i}]')


walk(doc, False, 'doc')
need(not offenders,
     f'forgejo.server_url sits outside an env: mapping at {offenders} — the derived host enters the file ONLY as an env: value (OQ-8); never a guard predicate, never run:/if: interpolation (C02 Tasks: FORGE_SERVER_URL via step env:)')

# The derivation itself: the forge host is the scheme-stripped server_url,
# mirroring main-sync's rest="${PUSH_URL#https://}" (RD5). A scheme'd URL is
# then legal in exactly three places (header pin): inside such a strip
# fragment, on ghcr's public API endpoint, or directly in front of the derived
# per-side host variable (`https://$forge_registry/v2/...`, the name the
# per-side naming contract gives it). Both alternatives the first version
# forced are broken in practice: the strip alone yields `host/` because
# setting.AppURL is code-guaranteed to end in '/', which makes
# `"$host//curatedforest/img"` an invalid reference, and a scheme-less
# `"$host/v2/..."` makes curl default to http — a cleartext write:package PAT
# on every release run. The instance's own URL still never appears as a
# literal, with or without a scheme (NOTE 3).
frags = [m.span() for m in re.finditer(r'\$\{[A-Za-z_][A-Za-z0-9_]*#[^}]*\}', raw)]
need(frags,
     'no scheme-strip derivation (${VAR#https://}) — the forge registry host is derived from FORGE_SERVER_URL by stripping the scheme, mirroring main-sync\'s rest="${PUSH_URL#https://}" (RD5)')

preds = []


def collect(node, key, where):
    if isinstance(node, str):
        if key in ('if', 'run'):
            preds.append((where, key, node))
    elif isinstance(node, dict):
        for k, v in node.items():
            collect(v, str(k), f'{where}.{k}')
    elif isinstance(node, list):
        for i, v in enumerate(node):
            collect(v, key, f'{where}[{i}]')


collect(doc, '', 'doc')

# Shape 2: no URL decides anything, so a scheme'd URL may not sit in an if:.
bad_if = [w for w, k, v in preds if k == 'if' and 'https://' in v]
need(not bad_if,
     f'an https:// inside an if: predicate at {bad_if} — instance detection by URL is retired; guards read vars.ROLE and the event only (OQ-8, NOTE 3)')


def is_guard(ln):
    return bool(re.match(r'\s*(if|elif|while|case)\b', ln)) or '[[' in ln or bool(re.search(r'\[\s+\S', ln))


# Shape 3: branching on the strip fragment re-opens decide-by-host through the
# shell (`if [ -z "${FORGE_SERVER_URL#https://}" ]`), which the if: ban exists
# to prevent.
bad_strip = []
for w, k, v in preds:
    if '#https://' not in v:
        continue
    if k == 'if':
        bad_strip.append((w, v.strip()))
        continue
    bad_strip += [(w, ln.strip()) for ln in v.splitlines() if '#https://' in ln and is_guard(ln)]
need(not bad_strip,
     f'a scheme-strip fragment is used as a guard predicate: {bad_strip[:2]} — the derived host feeds the registry reads only; branching on it is URL-based instance detection by another route (OQ-8, NOTE 3)')

# Shape 1: hard-coded hosts. g1 sweeps the same literals repo-wide; r5 names
# them here because this leg is the one a C02 author runs first.
hard = [h for h in ('git.spencerslab.com', 'git.scifi.farm', 'github.com') if h in raw]
need(not hard,
     f'a hard-coded instance/repo host {hard} — the forge host is derived from env FORGE_SERVER_URL and never written out, with or without a scheme (NOTE 3)')

derived = re.compile(r'https://\$\{?[A-Za-z0-9_]*forge[A-Za-z0-9_]*', re.IGNORECASE)


def merge(text):
    out, buf = [], ''
    for ln in text.splitlines():
        st = ln.strip()
        if st.endswith('\\'):
            buf = (buf + ' ' + st[:-1].strip()).strip()
            continue
        if st or buf:
            out.append((buf + ' ' + st).strip())
        buf = ''
    return out


# Shape 4: a registry-API URL built on the derived host without a scheme is
# fetched over http (curl's default), and these reads carry the push token —
# so `<forge host var>/v2/...` must be scheme'd wherever a curl/wget reads it.
# Docker's own uses of the same bare host stay scheme-less on purpose (a login
# takes a registry HOSTNAME and an image ref takes a repository path; a scheme
# in either is an invalid reference), which is why only the `/v2/` API path is
# pinned here.
apire = re.compile(r'\$\{?([A-Za-z_][A-Za-z0-9_]*)((?:%[/A-Za-z])?)\}?/v2/')
cleartext = []
for w, k, v in preds:
    if k != 'run' or not re.search(r'\b(curl|wget)\b', v):
        continue
    for st in merge(v):
        for hm in apire.finditer(st):
            if 'forge' not in hm.group(1).lower():
                continue
            if st[:hm.start()].rstrip().lower().endswith('https://'):
                continue
            cleartext.append((w, st[:110]))
need(not cleartext,
     f'a scheme-less forge registry-API URL {cleartext[:2]} — curl defaults to http, so these reads ship FORGE_PUSH_TOKEN in cleartext; write https://$forge_registry/v2/... (host trailing-slash trimmed). Only the API URL is pinned: docker login "$forge_registry" and the image ref "$forge_registry/curatedforest/<img>" must stay scheme-less (a scheme there is an invalid reference)')

for m in re.finditer(r'https://', raw):
    if any(a <= m.start() < b for a, b in frags):
        continue
    if raw[m.end():m.end() + 7] == 'ghcr.io' or derived.match(raw, m.start()):
        continue
    need(False,
         f'an https:// URL literal ({raw[max(0, m.start() - 40):m.end() + 40]!r}...) — legal schemes are the strip fragment, the public ghcr.io endpoint, and https://$forge_registry (the derived host, trailing slash trimmed, read over TLS); a scheme-less "$host/v2/..." is not the answer: curl defaults to http (NOTE 3: NO direct URL references anywhere)')
PY
  then
    return 1
  fi
  ok "r5: forgejo.server_url only ever in an env: mapping; no if: scheme, no strip-as-guard, no instance host literal (scheme'd or bare); the derived host is slash-trimmed and its /v2/ reads are scheme'd (docker login and image refs stay bare) [C02 AC3, OQ-8, RD5]"
}


# --- C01 detector unit legs (d1-d19) on scratch git fixtures -----------------

helper_ready() {
  [ -f "$HELP" ] || { printf 'FAIL: %s: %s does not exist (C01 creates it)\n' "$1" "$HELP" >&2; return 1; }
}

# Fixture repo 1: commit A creates three container dirs + README, commit B
# changes README only (the d4 negative range A..B), commit C changes two
# container dirs and is the fixture tip — so the all-zero-before fallback
# (HEAD^..HEAD on the checked-out history, the pushed SHA being HEAD) sees
# exactly the d1 range B..C.
build_fix1() {
  [ -n "${FIX1:-}" ] && return 0
  FIX1="$TMP/fix1"
  local c="$FIX1/containers"
  mkdir -p "$c/alpha" "$c/beta" "$c/traefik-mqtt-allowlist" || return 1
  printf 'FROM scratch\n' | tee "$c/alpha/Dockerfile" "$c/beta/Dockerfile" "$c/traefik-mqtt-allowlist/Dockerfile" >/dev/null || return 1
  echo readme > "$FIX1/README.md"
  git -C "$FIX1" init -q . && git -C "$FIX1" config user.email test@example.invalid && git -C "$FIX1" config user.name test || return 1
  git -C "$FIX1" add -A && git -C "$FIX1" commit -qm a || return 1
  SHA_A=$(git -C "$FIX1" rev-parse HEAD)
  echo more >> "$FIX1/README.md" || return 1
  git -C "$FIX1" add -A && git -C "$FIX1" commit -qm b || return 1
  SHA_B=$(git -C "$FIX1" rev-parse HEAD)
  echo change > "$c/alpha/Dockerfile" && echo change > "$c/traefik-mqtt-allowlist/Dockerfile" || return 1
  git -C "$FIX1" add -A && git -C "$FIX1" commit -qm c || return 1
  SHA_C=$(git -C "$FIX1" rev-parse HEAD)
}

# Fixture repo 2 (d5): one DNS-unsafe name, one safe name without a
# Dockerfile, and one hyphen-compound valid dir — all three changed at
# commit B. Flipping either gate (or dropping the Dockerfile check) lets a
# rejected name into the output and reddens this leg.
build_fix2() {
  [ -n "${FIX2:-}" ] && return 0
  FIX2="$TMP/fix2"
  local c="$FIX2/containers"
  mkdir -p "$c/Not_a_Name" "$c/no-dockerfile" "$c/traefik-mqtt-allowlist" || return 1
  printf 'FROM scratch\n' | tee "$c/Not_a_Name/Dockerfile" "$c/traefik-mqtt-allowlist/Dockerfile" >/dev/null || return 1
  echo readme > "$c/no-dockerfile/README.md"
  git -C "$FIX2" init -q . && git -C "$FIX2" config user.email test@example.invalid && git -C "$FIX2" config user.name test || return 1
  git -C "$FIX2" add -A && git -C "$FIX2" commit -qm a || return 1
  SHA2_A=$(git -C "$FIX2" rev-parse HEAD)
  echo change > "$c/Not_a_Name/Dockerfile" && echo change > "$c/no-dockerfile/README.md" && echo change > "$c/traefik-mqtt-allowlist/Dockerfile" || return 1
  git -C "$FIX2" add -A && git -C "$FIX2" commit -qm b || return 1
  SHA2_B=$(git -C "$FIX2" rev-parse HEAD)
}

# detect_in <dir> <expect-json> <VAR=val...> — runs `detect` at the fixture
# root (the C01 contract: cwd is the checked-out repo) and byte-compares the
# whitespace-stripped JSON array, so sortedness and quoting are pinned while
# cosmetic spacing is not. C16: an expected '["none"]' additionally requires the
# stderr sentinel announce — the empty answer must be LOUD on the diagnostic
# channel and the sentinel is the only empty answer the detector may emit.
detect_in() {
  local dir="$1" expect="$2"
  shift 2
  local out err="$TMP/detect_in.err"
  if ! out=$( cd "$dir" && env "$@" bash "$HELP_ABS" detect 2>"$err" ); then
    printf 'FAIL: detector `detect` exited non-zero in %s for env: %s\n' "$dir" "$*" >&2
    return 1
  fi
  out="${out//[[:space:]]/}"
  [ "$out" = "$expect" ] || { printf 'FAIL: detector emitted %s, expected %s (env: %s)\n' "$out" "$expect" "$*" >&2; return 1; }
  if [ "$expect" = '["none"]' ]; then
    grep -qi 'sentinel' "$err" \
      || { printf 'FAIL: the empty resolution emitted the sentinel cell but announced nothing on stderr — the sentinel must be self-explaining in the job log (C16 AC5: stderr names the sentinel)\n' >&2; return 1; }
  else
    grep -qi 'sentinel' "$err" \
      && { printf 'FAIL: a NON-empty resolution (%s) carried a sentinel announce — the token belongs to the empty arm only\n' "$expect" >&2 && return 1; }
  fi
  return 0
}

leg_d1() {
  helper_ready d1 || return 1
  build_fix1 || { printf 'FAIL: d1: harness could not build the fixture repo\n' >&2; return 1; }
  detect_in "$FIX1" '["alpha","traefik-mqtt-allowlist"]' \
    EVENT_NAME=push "EVENT_BEFORE=$SHA_B" "SHA=$SHA_C" || return 1
  ok "d1: push range EVENT_BEFORE..SHA detects exactly the changed container dirs [C01 AC6]"
}

leg_d2() {
  helper_ready d2 || return 1
  build_fix1 || { printf 'FAIL: d2: harness could not build the fixture repo\n' >&2; return 1; }
  # First push to a branch carries an all-zero `before`; the fallback is HEAD^..HEAD
  # and the fixture tip is the pushed commit (SHA_C), mirroring a real checkout.
  detect_in "$FIX1" '["alpha","traefik-mqtt-allowlist"]' \
    EVENT_NAME=push "EVENT_BEFORE=$(printf '0%.0s' {1..40})" "SHA=$SHA_C" || return 1
  ok "d2: all-zero EVENT_BEFORE falls back to HEAD^..HEAD [C01 AC6]"
}

leg_d3() {
  helper_ready d3 || return 1
  build_fix1 || { printf 'FAIL: d3: harness could not build the fixture repo\n' >&2; return 1; }
  detect_in "$FIX1" '["alpha","traefik-mqtt-allowlist"]' \
    EVENT_NAME=pull_request "BASE_SHA=$SHA_B" "HEAD_SHA=$SHA_C" || return 1
  ok "d3: pull_request detects over BASE_SHA..HEAD_SHA [C01 AC6]"
}

leg_d4() {
  helper_ready d4 || return 1
  build_fix1 || { printf 'FAIL: d4: harness could not build the fixture repo\n' >&2; return 1; }
  detect_in "$FIX1" '["none"]' \
    EVENT_NAME=push "EVENT_BEFORE=$SHA_A" "SHA=$SHA_B" || return 1
  ok "d4: a changed non-container path yields the '[\"none\"]' sentinel cell, never a bare [] (C16 AC5: the empty answer must be a real matrix cell) [C01 AC6; C16]"
}

leg_d5() {
  helper_ready d5 || return 1
  build_fix2 || { printf 'FAIL: d5: harness could not build the gate fixture repo\n' >&2; return 1; }
  detect_in "$FIX2" '["traefik-mqtt-allowlist"]' \
    EVENT_NAME=push "EVENT_BEFORE=$SHA2_A" "SHA=$SHA2_B" || return 1
  ok "d5: DNS-safe-name and Dockerfile gates exclude Not_a_Name/ and no-dockerfile/; hyphen-compound accepted [C01 AC6]"
}

leg_d6() {
  helper_ready d6 || return 1
  build_fix1 || { printf 'FAIL: d6: harness could not build the fixture repo\n' >&2; return 1; }
  # C07/D21 grammar: comma-split with per-item trim replaces the old
  # comma/space split; the bare-space-separated form RETIRES — announced,
  # never silent.
  detect_in "$FIX1" '["alpha","beta","traefik-mqtt-allowlist"]' \
    EVENT_NAME=workflow_dispatch 'SELECT=beta, alpha ,traefik-mqtt-allowlist' || return 1
  detect_capture "$FIX1" EVENT_NAME=workflow_dispatch 'SELECT=alpha ghost'
  [ "${CAP_OUT//[[:space:]]/}" = '["none"]' ] \
    || { printf 'FAIL: d6: the retired bare-space form answered %s, expected the sentinel ["none"] (one invalid item — comma-split is the grammar; the space form retires WITH the drop-announce; C16: an all-dropped list is the EMPTY answer and takes the sentinel, never bare [])\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -q 'ghost' \
    || { printf 'FAIL: d6: the retired space-form item was dropped SILENTLY — drop-announce is the never-silent law (D21)\n' >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qi 'sentinel' \
    || { printf 'FAIL: d6: the all-dropped space form emitted its empty answer without the stderr sentinel announce (C16 AC5)\n' >&2; return 1; }
  detect_in "$FIX1" '["none"]' \
    EVENT_NAME=workflow_dispatch 'SELECT=' || return 1
  ok "d6: SELECT list normalizes (comma-split + per-item trim), sorts, keeps the Dockerfile gate; the retired space form drops announced; empty dispatch input => documented no-op carrying the '[\"none\"]' sentinel with the stderr announce (C16 AC5) [C01 AC6; C07/D21 grammar re-aim; C16]"
}

# leg_d7 RETIRED at cf-159 C26 (C26-D5, D66 ruling 3): the next-n verb it
# exercised died with the registry union-max N-derivation — the registry tag
# lists stopped being a counter source. The id d7 stays retired (the argv
# parser names this note); the ledger-era replacements are legs t20-t23.

leg_d8() {
  helper_ready d8 || return 1
  local out
  san() { bash "$HELP_ABS" sanitize "$1"; }
  # `_` is inside the D5 charclass [a-z0-9._-], so it survives sanitizing.
  out=$(san 'CF-6/My_Branch') || { printf 'FAIL: d8: sanitize exited non-zero\n' >&2; return 1; }
  [ "$out" = 'cf-6-my_branch' ] || { printf 'FAIL: d8: sanitize(CF-6/My_Branch) = %s, expected cf-6-my_branch\n' "$out" >&2; return 1; }
  out=$(san 'feature/two//slashes') || { printf 'FAIL: d8: sanitize exited non-zero\n' >&2; return 1; }
  [ "$out" = 'feature-two-slashes' ] || { printf 'FAIL: d8: sanitize(feature/two//slashes) = %s, expected feature-two-slashes (slash->dash then collapse repeats)\n' "$out" >&2; return 1; }
  out=$(san 'bad!char@here') || { printf 'FAIL: d8: sanitize exited non-zero\n' >&2; return 1; }
  [ "$out" = 'bad-char-here' ] || { printf 'FAIL: d8: sanitize(bad!char@here) = %s, expected bad-char-here\n' "$out" >&2; return 1; }
  local long
  long="feature/$(printf 'x%.0s' {1..200})"
  out=$(san "$long") || { printf 'FAIL: d8: sanitize exited non-zero\n' >&2; return 1; }
  [ "${#out}" -le 128 ] && [ -n "$out" ] \
    || { printf 'FAIL: d8: sanitize of a 200-char branch returned %d chars, expected non-empty and <=128\n' "${#out}" >&2; return 1; }
  ok "d8: sanitize lowercases, /->dash, class-strip, dash-collapse, <=128 cap [C01 AC6]"
}

# Fixture 3 (d9-d13): the range-WIDTH fixture run -1's suite lacked — every
# older d-leg fixture is one commit wide, so narrowing the push range to the
# tip survived the whole suite (EXPLORE section 6, mutation column). Three
# commits: A creates alpha+beta, B changes beta (the MIDDLE commit), C changes
# alpha (the tip). A tip-narrowed range answers ["alpha"] where the event
# range answers ["alpha","beta"] — the owner's fear shape, red offline.
build_fix3() {
  [ -n "${FIX3:-}" ] && return 0
  FIX3="$TMP/fix3"
  local c="$FIX3/containers"
  mkdir -p "$c/alpha" "$c/beta" || return 1
  printf 'FROM scratch\n' | tee "$c/alpha/Dockerfile" "$c/beta/Dockerfile" >/dev/null || return 1
  echo readme > "$FIX3/README.md"
  git -C "$FIX3" init -q . && git -C "$FIX3" config user.email test@example.invalid && git -C "$FIX3" config user.name test || return 1
  git -C "$FIX3" add -A && git -C "$FIX3" commit -qm a || return 1
  SHA3_A=$(git -C "$FIX3" rev-parse HEAD) || return 1
  echo change > "$c/beta/Dockerfile" || return 1
  git -C "$FIX3" add -A && git -C "$FIX3" commit -qm b || return 1
  SHA3_B=$(git -C "$FIX3" rev-parse HEAD) || return 1
  echo change2 > "$c/alpha/Dockerfile" || return 1
  git -C "$FIX3" add -A && git -C "$FIX3" commit -qm c || return 1
  SHA3_C=$(git -C "$FIX3" rev-parse HEAD) || return 1
}

# d10's racing push: fix3 copied (identical object hashes) and a README-only
# commit E appended, so the checkout's HEAD has moved past the event SHA —
# the diff must still ride the event's endpoints, never the worktree's.
build_fix3e() {
  build_fix3 || return 1
  [ -n "${FIX3E:-}" ] && return 0
  FIX3E="$TMP/fix3e"
  cp -a "$FIX3" "$FIX3E" || return 1
  echo tip > "$FIX3E/README.md" || return 1
  git -C "$FIX3E" add -A && git -C "$FIX3E" commit -qm e || return 1
  SHA3E_E=$(git -C "$FIX3E" rev-parse HEAD) || return 1
}

# Fixture 4 (d14/d15): the PR shape. A creates alpha+beta; head H branches at
# A and modifies beta; the base then MOVES — M modifies alpha on the original
# branch. The worktree ends detached at H: a PR checkout lands on the head,
# and the Dockerfile gate reads the worktree, so both dirs stay buildable at
# head (a container existing only on base would be dropped by that gate and
# could never appear in any output — such an expectation pins nothing). O is
# an unrelated root commit for the rewritten-history shape.
build_fix4() {
  [ -n "${FIX4:-}" ] && return 0
  FIX4="$TMP/fix4"
  local c="$FIX4/containers" bb
  mkdir -p "$c/alpha" "$c/beta" || return 1
  printf 'FROM scratch\n' | tee "$c/alpha/Dockerfile" "$c/beta/Dockerfile" >/dev/null || return 1
  echo readme > "$FIX4/README.md"
  git -C "$FIX4" init -q . && git -C "$FIX4" config user.email test@example.invalid && git -C "$FIX4" config user.name test || return 1
  git -C "$FIX4" add -A && git -C "$FIX4" commit -qm a || return 1
  SHA4_A=$(git -C "$FIX4" rev-parse HEAD) || return 1
  bb=$(git -C "$FIX4" symbolic-ref --short HEAD) || return 1
  git -C "$FIX4" switch -qc head "$SHA4_A" || return 1
  echo head-change > "$c/beta/Dockerfile" || return 1
  git -C "$FIX4" add -A && git -C "$FIX4" commit -qm h || return 1
  SHA4_H=$(git -C "$FIX4" rev-parse HEAD) || return 1
  git -C "$FIX4" switch -q "$bb" || return 1
  echo base-move > "$c/alpha/Dockerfile" || return 1
  git -C "$FIX4" add -A && git -C "$FIX4" commit -qm m || return 1
  SHA4_M=$(git -C "$FIX4" rev-parse HEAD) || return 1
  git -C "$FIX4" checkout -q --orphan unrelated || return 1
  echo unrelated > "$FIX4/UNRELATED.md" || return 1
  git -C "$FIX4" add -A && git -C "$FIX4" commit -qm o || return 1
  SHA4_O=$(git -C "$FIX4" rev-parse HEAD) || return 1
  git -C "$FIX4" switch -q --detach "$SHA4_H" || return 1
}

# detect_capture <dir> <VAR=val...> — runs `detect` like detect_in but keeps
# stdout, stderr AND the exit code, because the loud postures (fallback
# annotation, A5 die, 128 propagation, RP19 endpoint-before-call) all live on
# channels stdout-only legs cannot see. Never fails the caller: the leg
# reads CAP_RC and friends and states its own FAIL.
detect_capture() {
  local dir="$1"
  shift
  if CAP_OUT=$( cd "$dir" && env "$@" bash "$HELP_ABS" detect 2>"$TMP/cap.err" ); then
    CAP_RC=0
  else
    CAP_RC=$?
  fi
  CAP_ERR=$(cat "$TMP/cap.err")
}

leg_d9() {
  helper_ready d9 || return 1
  build_fix3 || { printf 'FAIL: d9: harness could not build the wide-range fixture\n' >&2; return 1; }
  detect_in "$FIX3" '["alpha","beta"]' \
    EVENT_NAME=push "EVENT_BEFORE=$SHA3_A" "SHA=$SHA3_C" || return 1
  ok "d9: a three-commit push detects the container changed in the MIDDLE commit, not only the tip one [run -2 C01, invariant 2 — the owner's fear shape]"
}

leg_d10() {
  helper_ready d10 || return 1
  build_fix3e || { printf 'FAIL: d10: harness could not build the racing-push fixture\n' >&2; return 1; }
  # HEAD is commit E (README-only) while the event SHA is C: the range is the
  # event's endpoints. A worktree-anchored narrowing answers [] here.
  detect_in "$FIX3E" '["alpha","beta"]' \
    EVENT_NAME=push "EVENT_BEFORE=$SHA3_A" "SHA=$SHA3_C" || return 1
  ok "d10: with the checkout past the event SHA, detection still answers before..sha — endpoint identity, never worktree anchoring [run -2 C01, invariant 3]"
}

leg_d11() {
  helper_ready d11 || return 1
  build_fix3 || { printf 'FAIL: d11: harness could not build the wide-range fixture\n' >&2; return 1; }
  detect_capture "$FIX3" EVENT_NAME=push "EVENT_BEFORE=$(printf '0%.0s' {1..40})" "SHA=$SHA3_C"
  [ "$CAP_RC" -eq 0 ] || { printf 'FAIL: d11: the first-push fallback exited %d, expected 0 (the all-zero before is the designed fallback, not a failure)\n' "$CAP_RC" >&2; return 1; }
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ "$stripped" = '["alpha"]' ] \
    || { printf 'FAIL: d11: all-zero before answered %s, expected the tip-only posture ["alpha"] (HEAD^..HEAD on the fixture) — A1 posture byte-exact, any silent shape change is a re-pin away\n' "$stripped" >&2; return 1; }
  local nlines; nlines=$(printf '%s\n' "$CAP_OUT" | grep -c . || true)
  [ "$nlines" -eq 1 ] \
    || { printf 'FAIL: d11: stdout carried %d non-empty line(s), expected exactly the one JSON array — stdout is the captured carrier (channel law)\n' "$nlines" >&2; return 1; }
  case "$CAP_ERR" in
    *'::warning::'*) ;;
    *) printf 'FAIL: d11: stderr carries no ::warning:: annotation — the fallback must announce itself, never narrow silently (A4)\n' >&2; return 1 ;;
  esac
  case "$CAP_ERR" in
    *'tip-only'*) ;;
    *) printf 'FAIL: d11: the fallback annotation does not name the narrowing with the stable marker "tip-only" (A4)\n' >&2; return 1 ;;
  esac
  ok "d11: all-zero before keeps the tip-only fallback, announces the narrowing on stderr, and leaves stdout exactly one JSON line [run -2 C01, invariants 4+6]"
}

leg_d12() {
  helper_ready d12 || return 1
  build_fix3 || { printf 'FAIL: d12: harness could not build the wide-range fixture\n' >&2; return 1; }
  detect_capture "$FIX3" EVENT_NAME=push "EVENT_BEFORE=" "SHA=$SHA3_C"
  [ "$CAP_RC" -ne 0 ] \
    || { printf 'FAIL: d12: an EMPTY before fell through to the tip-only fallback (exit 0, stdout %s) — empty is not first-push: at v15.0.10 no git-push or mirror producer sends one, so its arrival means a wrong accessor or an unexpected event and must exit non-zero (A5; the exact code is dev choice, OQ-m)\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ -z "$stripped" ] \
    || { printf 'FAIL: d12: the empty-before red path emitted %s on stdout — a dead detection must produce no set\n' "$stripped" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qi 'before' \
    || { printf 'FAIL: d12: the empty-before failure names nothing — the message must name "before" so the anomaly is self-describing\n' >&2; return 1; }
  ok "d12: an empty before exits non-zero with a message naming it and no JSON on stdout — the masking fallthrough is structurally red now [run -2 C01, invariant 4 (A5)]"
}

leg_d13() {
  helper_ready d13 || return 1
  build_fix3 || { printf 'FAIL: d13: harness could not build the wide-range fixture\n' >&2; return 1; }
  local garbage; garbage=$(printf 'f%.0s' {1..40})
  detect_capture "$FIX3" EVENT_NAME=push "EVENT_BEFORE=$garbage" "SHA=$SHA3_C"
  [ "$CAP_RC" -eq 128 ] \
    || { printf 'FAIL: d13: an unreachable before exited %d, expected git 128 to propagate — a soft-pedal here (exit 0 with an empty set, or any masking wrapper) is the silent green the owner fears\n' "$CAP_RC" >&2; return 1; }
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ -z "$stripped" ] \
    || { printf 'FAIL: d13: an unreachable before emitted %s — a failed range must emit nothing, not a set\n' "$stripped" >&2; return 1; }
  ok "d13: an unreachable/garbage before propagates git's exit 128 with no JSON on stdout — the loud range failure stays loud [run -2 C01, invariant 5]"
}

leg_d14() {
  helper_ready d14 || return 1
  build_fix4 || { printf 'FAIL: d14: harness could not build the PR fixture\n' >&2; return 1; }
  # B5 by ruling (OQ-b): the left endpoint is the MERGE BASE, not the raw
  # base tip — a base that moved after the head branched must not answer its
  # own alpha change. Adjacency parity: a base that IS an ancestor resolves
  # to itself, so the d3-style adjacent cases do not move.
  detect_in "$FIX4" '["beta"]' \
    EVENT_NAME=pull_request "BASE_SHA=$SHA4_M" "HEAD_SHA=$SHA4_H" || return 1
  detect_in "$FIX4" '["beta"]' \
    EVENT_NAME=pull_request "BASE_SHA=$SHA4_A" "HEAD_SHA=$SHA4_H" || return 1
  # AC8 byte-identity of the untouched arm: the push base-source token must
  # not leak into pull_request stderr — the PR echo stays the shipped form.
  detect_capture "$FIX4" EVENT_NAME=pull_request "BASE_SHA=$SHA4_M" "HEAD_SHA=$SHA4_H"
  case "$CAP_ERR" in
    *'base='*) printf 'FAIL: d14: the PR arm echoes a base= token — the push base-source marker leaked into the pull_request arm, whose shipped output must stay byte-identical (AC8)\n' >&2; return 1 ;;
  esac
  ok "d14: the PR arm diffs merge-base..head — a moved base contributes no base-side changes, an adjacent base keeps the two-dot answer, and the PR stderr stays token-free of the push base-source (AC8) [run -2 C01, invariant 8 (B5); run -5 AC8 re-check]"
}

leg_d15() {
  helper_ready d15 || return 1
  build_fix4 || { printf 'FAIL: d15: harness could not build the PR fixture\n' >&2; return 1; }
  detect_capture "$FIX4" EVENT_NAME=pull_request "BASE_SHA=" "HEAD_SHA=$SHA4_H"
  [ "$CAP_RC" -eq 128 ] \
    || { printf 'FAIL: d15: an empty BASE_SHA exited %d, expected 128 — the PR arm has no silent fallback (EXPLORE section 3)\n' "$CAP_RC" >&2; return 1; }
  [ -z "${CAP_OUT//[[:space:]]/}" ] || { printf 'FAIL: d15: the empty-BASE_SHA red path emitted JSON\n' >&2; return 1; }
  detect_capture "$FIX4" EVENT_NAME=pull_request "BASE_SHA=$SHA4_M" "HEAD_SHA="
  [ "$CAP_RC" -eq 128 ] \
    || { printf 'FAIL: d15: an empty HEAD_SHA exited %d, expected 128\n' "$CAP_RC" >&2; return 1; }
  [ -z "${CAP_OUT//[[:space:]]/}" ] || { printf 'FAIL: d15: the empty-HEAD_SHA red path emitted JSON\n' >&2; return 1; }
  detect_capture "$FIX4" EVENT_NAME=pull_request "BASE_SHA=$SHA4_O" "HEAD_SHA=$SHA4_H"
  [ "$CAP_RC" -ne 0 ] \
    || { printf 'FAIL: d15: an unrelated base/head pair answered %s with exit 0 — the two-dot quietude is exactly what the merge-base ruling replaced: git merge-base answers 1 (RP19; red-by-design against the shipped arm)\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  [ -z "${CAP_OUT//[[:space:]]/}" ] \
    || { printf 'FAIL: d15: the unrelated pair emitted %s despite the failed merge-base — no JSON on a red arm\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  # RP19: git merge-base exits 1 writing NOTHING to stderr, so the endpoint
  # line must precede the call — otherwise the red run names nothing and is
  # undiagnosable without a payload dump.
  printf '%s' "$CAP_ERR" | grep -qF -- "$SHA4_O" \
    || { printf 'FAIL: d15: the unrelated-history red run does not name the base endpoint (%s) on stderr before failing — the endpoint line must precede the merge-base call\n' "$SHA4_O" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF -- "$SHA4_H" \
    || { printf 'FAIL: d15: the unrelated-history red run does not name the head endpoint (%s) on stderr (RP19)\n' "$SHA4_H" >&2; return 1; }
  ok "d15: PR degenerate shapes fail loud — empty endpoints exit 128 with no JSON, an unrelated pair exits non-zero (measured 1) with stderr naming both endpoints before the call [run -2 C01, invariant 8, RP19]"
}

# Run -5 marker legs (d16-d19) reuse fix3: A creates alpha+beta, B changes
# beta, C changes alpha — so marker=A answers ["alpha","beta"] where
# before=B answers ["alpha"], the exact differing-answers shape AC4 names.

leg_d16() {
  helper_ready d16 || return 1
  build_fix3 || { printf 'FAIL: d16: harness could not build the wide-range fixture\n' >&2; return 1; }
  # AC4 (design 2): marker beats before whenever the two ranges answer
  # differently. Today MARKER_SHA is not read at all — before..sha answers
  # ["alpha"] and the leg is RED at authoring by construction.
  detect_capture "$FIX3" EVENT_NAME=push "MARKER_SHA=$SHA3_A" "EVENT_BEFORE=$SHA3_B" "SHA=$SHA3_C"
  [ "$CAP_RC" -eq 0 ] \
    || { printf 'FAIL: d16: a push with the marker set exited %d, expected 0 (stderr: %s)\n' "$CAP_RC" "$CAP_ERR" >&2; return 1; }
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ "$stripped" = '["alpha","beta"]' ] \
    || { printf 'FAIL: d16: marker=%s before=%s sha=%s answered %s, expected the marker range A..C ["alpha","beta"] — an ["alpha"] answer means before..sha still wins, the delivery loss the marker exists to heal\n' "$SHA3_A" "$SHA3_B" "$SHA3_C" "$stripped" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF 'base=marker' \
    || { printf 'FAIL: d16: the range echo carries no base=marker token — the stable base-source word is how a job log says why this run is not diffing the payload before (AC4)\n' >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF -- "$SHA3_A" \
    || { printf 'FAIL: d16: the range echo does not name the marker endpoint %s — endpoints before the call stay the channel law for the new base too\n' "$SHA3_A" >&2; return 1; }
  ok "d16: with MARKER_SHA set and a differing before, the push arm diffs marker..sha and the echo names base=marker [run -5 C01, AC4]"
}

leg_d17() {
  helper_ready d17 || return 1
  build_fix3 || { printf 'FAIL: d17: harness could not build the wide-range fixture\n' >&2; return 1; }
  # AC3: marker==sha is the re-run of a succeeded push — the quiet verify the
  # replaced re-run law promises: the moved range answers empty, exits 0, and
  # stdout stays exactly the one JSON line.
  detect_capture "$FIX3" EVENT_NAME=push "MARKER_SHA=$SHA3_C" "EVENT_BEFORE=$SHA3_B" "SHA=$SHA3_C"
  [ "$CAP_RC" -eq 0 ] \
    || { printf 'FAIL: d17: the marker==sha run exited %d, expected 0 — a quiet re-run is data, not a malfunction (stderr: %s)\n' "$CAP_RC" "$CAP_ERR" >&2; return 1; }
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ "$stripped" = '["none"]' ] \
    || { printf 'FAIL: d17: marker==sha answered %s, expected the sentinel ["none"] — the range endpoints are the same tree, and the empty quiet-rerun answer is the sentinel cell (C16 AC5: no bare [] on any arm)\n' "$stripped" >&2; return 1; }
  local nlines; nlines=$(printf '%s\n' "$CAP_OUT" | grep -c . || true)
  [ "$nlines" -eq 1 ] \
    || { printf 'FAIL: d17: stdout carried %d non-empty line(s), expected exactly the one JSON array (channel law)\n' "$nlines" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qi 'sentinel' \
    || { printf 'FAIL: d17: the quiet-rerun empty answer carried no stderr sentinel announce (C16 AC5)\n' >&2; return 1; }
  ok "d17: marker==sha answers the '[\"none\"]' sentinel with exit 0, stdout exactly one JSON line and the stderr announce — the quiet re-run semantics of the moved range [run -5 C01, AC3; C16 AC5]"
}

leg_d18() {
  helper_ready d18 || return 1
  build_fix3 || { printf 'FAIL: d18: harness could not build the wide-range fixture\n' >&2; return 1; }
  # AC2 regression pin ("fallback == today"), GREEN at authoring: with the
  # marker empty (the bootstrap state the resolver emits), the push arm must
  # reproduce the shipped d9 answers byte-for-byte — pinning the fallback
  # BEFORE the marker lands so the landing cannot quietly alter it. The
  # base=before clause is conditional by the header pin: today's echo carries
  # no base= token, and the authored-red set is law at 8.
  detect_capture "$FIX3" EVENT_NAME=push "MARKER_SHA=" "EVENT_BEFORE=$SHA3_A" "SHA=$SHA3_C"
  [ "$CAP_RC" -eq 0 ] \
    || { printf 'FAIL: d18: the marker-empty fallback exited %d, expected the shipped 0 (stderr: %s)\n' "$CAP_RC" "$CAP_ERR" >&2; return 1; }
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ "$stripped" = '["alpha","beta"]' ] \
    || { printf 'FAIL: d18: marker-empty before=A sha=C answered %s, expected the byte-identical d9 answer ["alpha","beta"] — the fallback must equal the shipped range law\n' "$stripped" >&2; return 1; }
  case "$CAP_ERR" in
    *'::warning::'*|*'::notice::'*)
      printf 'FAIL: d18: the marker-empty run annotates the fallback — the shipped before..sha path stays silent here (d9 shape); an absent marker is bootstrap, not an anomaly\n' >&2; return 1 ;;
  esac
  printf '%s' "$CAP_ERR" | grep -qF -- "detect: range $SHA3_A..$SHA3_C (event push" \
    || { printf 'FAIL: d18: the fallback echo does not carry the shipped endpoint form (detect: range A..C (event push...) — the range line stays diagnosable across the change\n' >&2; return 1; }
  case "$CAP_ERR" in
    *'base='*)
      printf '%s' "$CAP_ERR" | grep -qF 'base=before' \
        || { printf 'FAIL: d18: the fallback names a base token that is not base=before — marker-empty is the before arm, not the marker and not the tip-only narrowing (post-DEV landing token)\n' >&2; return 1; } ;;
  esac
  # Full-channel identity: the empty MARKER_SHA the resolver emits on a
  # bootstrap push must not perturb a single byte versus the marker-unset call
  # (answers, echoes and exit code — the "byte-equivalent to today" claim).
  local rc1="$CAP_RC" out1="$CAP_OUT" err1="$CAP_ERR"
  detect_capture "$FIX3" EVENT_NAME=push "EVENT_BEFORE=$SHA3_A" "SHA=$SHA3_C"
  { [ "$CAP_RC" -eq "$rc1" ] && [ "$CAP_OUT" = "$out1" ] && [ "$CAP_ERR" = "$err1" ]; } \
    || { printf 'FAIL: d18: the marker-empty call differs from the marker-unset call (exit %s vs %s, stdout or stderr drift) — an empty MARKER_SHA changed the shipped behavior somewhere\n' "$CAP_RC" "$rc1" >&2; return 1; }
  ok "d18: an empty MARKER_SHA reproduces the shipped d9 fallback byte-for-byte — answer, endpoint echo, silence and exit, identical to the marker-unset call on every channel (the fallback == today pin, green at authoring) [run -5 C01, AC2]"
}

leg_d19() {
  helper_ready d19 || return 1
  build_fix3 || { printf 'FAIL: d19: harness could not build the wide-range fixture\n' >&2; return 1; }
  # AC5: a garbage marker that reaches the script past the YAML resolver must
  # die inside it too — the unmasked git diff answers 128, the d13 posture for
  # the new base. Today MARKER_SHA is not read, so the valid before resolves
  # GREEN: RED at authoring, and this is the leg that keeps any silencer out of
  # the new arm (t15's no-masking scan covers it unchanged).
  local garbage; garbage=$(printf 'f%.0s' {1..40})
  detect_capture "$FIX3" EVENT_NAME=push "MARKER_SHA=$garbage" "EVENT_BEFORE=$SHA3_B" "SHA=$SHA3_C"
  [ "$CAP_RC" -eq 128 ] \
    || { printf 'FAIL: d19: a garbage MARKER_SHA (40xf) with a valid before exited %d, expected git 128 propagation — exit 0 with %s means the marker was ignored or the diff masked; a silent [] is the green lie this family forbids (d13 kin)\n' "$CAP_RC" "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  [ -z "${CAP_OUT//[[:space:]]/}" ] \
    || { printf 'FAIL: d19: the garbage-marker path emitted %s — a failed range must emit nothing, not a set\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  ok "d19: an unreachable MARKER_SHA propagates git 128 with no JSON on stdout through the unmasked diff — the script stays independently loud about the new base [run -5 C01, AC5]"
}

# --- round-5 C15 call-arm legs (d20-d22): workflow_call through the detector ----
# C15 §A task 4 re-orders the push arm so the MARKER check precedes the
# empty-before die (under a call an empty before is EXPECTED — there is no
# push payload — while the die stays scoped to real pushes), and gives the
# no-marker call its own tip-only bootstrap announce.

leg_d20() {
  helper_ready d20 || return 1
  build_fix3 || { printf 'FAIL: d20: harness could not build the wide-range fixture\n' >&2; return 1; }
  # call + marker + EMPTY before: the marker wins — no A5 die (the die belongs
  # to push payloads only). before='' would have died under the shipped order.
  detect_capture "$FIX3" EVENT_NAME=workflow_call "MARKER_SHA=$SHA3_A" "EVENT_BEFORE=" "SHA=$SHA3_C"
  [ "$CAP_RC" -eq 0 ] \
    || { printf 'FAIL: d20: a workflow_call run with the marker set and an empty before exited %d — the marker check must precede the empty-before die (C15 call-aware reorder); stderr: %s\n' "$CAP_RC" "$CAP_ERR" >&2; return 1; }
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ "$stripped" = '["alpha","beta"]' ] \
    || { printf 'FAIL: d20: call run marker=A before="" sha=C answered %s, expected the marker range A..C ["alpha","beta"]\n' "$stripped" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF 'base=marker' \
    || { printf 'FAIL: d20: the call run echoes no base=marker token — call runs must read distinctly from push-era ones (C15 header: base token echoes per base_src)\n' >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF 'workflow_call' \
    || { printf 'FAIL: d20: the range echo does not name the workflow_call event — the event token is part of the channel law\n' >&2; return 1; }
  ok "d20: workflow_call with a marker and an empty before diffs marker..sha (base=marker) — the marker check precedes the payload die (C15 §A task 4)"
}

leg_d21() {
  helper_ready d21 || return 1
  build_fix3 || { printf 'FAIL: d21: harness could not build the wide-range fixture\n' >&2; return 1; }
  # call + NO marker: tip-only bootstrap — HEAD^..HEAD, announced, exit 0.
  # An empty before on a call run must NOT hit the push-payload die either.
  detect_capture "$FIX3" EVENT_NAME=workflow_call "MARKER_SHA=" "EVENT_BEFORE=" "SHA=$SHA3_C"
  [ "$CAP_RC" -eq 0 ] \
    || { printf 'FAIL: d21: a workflow_call run with no marker exited %d — the bootstrap call shape is tip-only, not a death (C15 new arm); stderr: %s\n' "$CAP_RC" "$CAP_ERR" >&2; return 1; }
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ "$stripped" = '["alpha"]' ] \
    || { printf 'FAIL: d21: no-marker call answered %s, expected the tip-only posture ["alpha"] (HEAD^..HEAD on the fixture)\n' "$stripped" >&2; return 1; }
  case "$CAP_ERR" in
    *'::warning::'*) ;;
    *) printf 'FAIL: d21: the no-marker call carries no ::warning:: — the bootstrap announce is the difference between a narrowing and a silent lie (C15: tip-only + warning)\n' >&2; return 1 ;;
  esac
  printf '%s' "$CAP_ERR" | grep -qF 'tip-only' \
    || { printf 'FAIL: d21: the call bootstrap annotation does not name tip-only — the stable marker token is the grep handle\n' >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF 'base=tip-only' \
    || { printf 'FAIL: d21: the range echo carries no base=tip-only token — call runs must read distinctly from push-era ones\n' >&2; return 1; }
  ok "d21: workflow_call with no marker falls back to an announced tip-only HEAD^..HEAD range (base=tip-only), never the push-payload die (C15 §A task 4 new arm)"
}

leg_d22() {
  helper_ready d22 || return 1
  build_fix3 || { printf 'FAIL: d22: harness could not build the wide-range fixture\n' >&2; return 1; }
  # The die's SCOPE survives the reorder: a REAL push (event push) with an
  # empty before and no marker still dies — the reordered marker check must
  # not have swallowed the push law (d12 is the no-marker twin; this leg
  # proves the reorder moved the marker arm, not the die past everything).
  detect_capture "$FIX3" EVENT_NAME=push "MARKER_SHA=" "EVENT_BEFORE=" "SHA=$SHA3_C"
  [ "$CAP_RC" -ne 0 ] \
    || { printf 'FAIL: d22: a push with empty before and no marker exited 0 (%s) — under the call-aware reorder the die stays scoped to real pushes (no push payload sends an empty before)\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qi 'before' \
    || { printf 'FAIL: d22: the push-arm die names nothing — it must keep naming the before it refused (A5 law, now scoped)\n' >&2; return 1; }
  ok "d22: the empty-before push run (marker absent) still dies loud after the call-aware reorder — the die stayed scoped to real pushes, the marker arm moved ahead of it (C15 §A task 4)"
}

# --- C07 select-grammar legs (d23-d24): the unified select on this carrier -------
# D21 grammar executed against the detect script (the workflow-level wiring
# is pinned by t2/t13; the step body runs the same script the battery calls).
# BLANK must stay byte-for-behavior in every event arm — d1..d22 already
# prove the blank arms by running WITHOUT SELECT at all; these two legs
# prove the non-blank arms and the blank-equality.

leg_d23() {
  helper_ready d23 || return 1
  build_fix1 || { printf 'FAIL: d23: harness could not build the fixture repo\n' >&2; return 1; }
  # Trim: leading/trailing [[:space:]] per item; empty items dropped.
  detect_in "$FIX1" '["alpha","beta"]' \
    EVENT_NAME=workflow_dispatch 'SELECT= alpha ,beta' || return 1
  detect_in "$FIX1" '["alpha"]' \
    EVENT_NAME=workflow_dispatch 'SELECT=alpha,' || return 1
  # Case-strict 'all': ALL is an ITEM, not the token — invalid-name gate
  # drops it with the announce.
  detect_capture "$FIX1" EVENT_NAME=workflow_dispatch SELECT=ALL
  [ "${CAP_OUT//[[:space:]]/}" = '["none"]' ] \
    || { printf 'FAIL: d23: ALL answered %s — the all-token is exact lowercase (D21: one normalization rule); ALL must read as an invalid item and drop; the all-dropped answer is the C16 sentinel ["none"], never bare []\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -q 'ALL' \
    || { printf 'FAIL: d23: ALL was dropped silently — drops announce by name (D21)\n' >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qi 'sentinel' \
    || { printf 'FAIL: d23: the all-dropped empty answer carried no stderr sentinel announce (C16 AC5)\n' >&2; return 1; }
  # Unknown item on a valid one: subset kept, unknown announced.
  detect_in "$FIX1" '["alpha"]' \
    EVENT_NAME=workflow_dispatch 'SELECT=alpha, ghost' || return 1
  ok "d23: executed trim (per-item [[:space:]]), case-strict all-token (ALL drop-announces as an invalid item), comma-empty-item drop, subset with the unknown announced (C07 AC5, D21 grammar on this carrier)"
}

leg_d24() {
  helper_ready d24 || return 1
  build_fix1 || { printf 'FAIL: d24: harness could not build the fixture repo\n' >&2; return 1; }
  # all = the full Dockerfile-bearing set, marker DIFF BYPASSED: the marker
  # range A..B touches only README, yet all answers all three (D28 ratified:
  # the input bypasses DETECTION, never a safety law — the marker write path
  # is untouched here and advance-marker's D54 law is main-sync's).
  detect_capture "$FIX1" EVENT_NAME=workflow_call "MARKER_SHA=$SHA_A" "SHA=$SHA_B" SELECT=all
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ "$stripped" = '["alpha","beta","traefik-mqtt-allowlist"]' ] \
    || { printf 'FAIL: d24: SELECT=all on a marker range that changed only README answered %s, expected the full set (the all arm bypasses the diff and reuses the full-set mechanics minus the bootstrap warning)\n' "$stripped" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF 'base=all-input' \
    || { printf 'FAIL: d24: the all arm carries no base=all-input announce (D21: the winning arm names itself)\n' >&2; return 1; }
  case "$CAP_ERR" in
    *'::warning::'*) printf 'FAIL: d24: the all arm kept the bootstrap warning — all is a deliberate full-set, not a silent-narrowing fallback (D21: the full-set arm minus its warning)\n' >&2; return 1 ;;
  esac
  # blank keeps byte-for-behavior on the same endpoints: marker..sha wins.
  detect_capture "$FIX1" EVENT_NAME=workflow_call "MARKER_SHA=$SHA_A" "SHA=$SHA_B" SELECT=
  [ "${CAP_OUT//[[:space:]]/}" = '["none"]' ] \
    || { printf 'FAIL: d24: SELECT= on the same endpoints answered %s, expected the marker-empty sentinel ["none"] — blank must be byte-for-behavior with the current chain (the F1/t46/t47 region class; C16: the empty answer is the sentinel)\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qi 'sentinel' \
    || { printf 'FAIL: d24: the marker-empty answer carried no stderr sentinel announce (C16 AC5)\n' >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF 'base=marker' \
    || { printf 'FAIL: d24: the blank run lost the base=marker token — the marker arm moved, not just the answer\n' >&2; return 1; }
  # PR arm select-blind: the merge-base chain answers the RANGE, never the
  # list (C15 freeze; the select input belongs to dispatch/call arms).
  detect_in "$FIX1" '["alpha","traefik-mqtt-allowlist"]' \
    EVENT_NAME=pull_request "BASE_SHA=$SHA_B" "HEAD_SHA=$SHA_C" SELECT=beta || return 1
  ok "d24: executed all-arm (full set, marker diff bypassed, base=all-input, bootstrap warning suppressed) + blank marker-chain byte-for-behavior + the PR arm stays select-blind (C07 AC5; D28 obeyed; the marker WRITE law untouched — advance-marker is main-sync's)"
}

# --- C02 cutover legs (x1-x5) --------------------------------------------------

leg_x1() {
  [ -f "$GHB" ] || { printf 'FAIL: x1: %s does not exist — C02 must KEEP it, narrowed to workflow_dispatch-only (owner round supersedes the D1 delete)\n' "$GHB" >&2; return 1; }
  if ! python3 - "$GHB" <<'PY'
import re, sys, yaml

path = sys.argv[1]
raw = open(path).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: x1: {msg}', file=sys.stderr)
        sys.exit(1)


# (a) The parse itself is a mutation check: the half-commented restore —
# a commented parent with LIVE children — raises ParserError (EXPLORE §7.2
# replayed both shapes), so pinning the parse pins the fully-commented shape.
try:
    doc = yaml.safe_load(raw)
except yaml.YAMLError as exc:
    need(False,
         f'{path} does not parse: {exc} — the half-commented trigger block is exactly this break: comment EVERY line of the restored block, parent and children')
trig = doc.get(True) or doc.get('on')
need(isinstance(trig, dict), 'no top-level on: mapping')

# (b) The parsed key-set is the authoritative inertness assertion: NOTE 1 (C03)
# restores the original push:/pull_request: blocks INSIDE on: as comments —
# present for the re-enable-by-uncomment, absent for the engine. A live
# trigger would race the forge calendar line (RESEARCH A hazard).
need(set(trig) == {'workflow_dispatch'},
     f'on: keys are {sorted(map(str, trig))}, expected exactly [workflow_dispatch] — a live (uncommented) push/pull_request trigger mints tags automatically and outranks the calendar line (C02 posture + NOTE 1 keeps them commented)')

# (c) HOLD across the run: the manual rebuild escape hatch stays exactly.
wd = trig.get('workflow_dispatch')
need(isinstance(wd, dict) and 'containers' in ((wd or {}).get('inputs') or {}),
     'the containers dispatch input is gone — C02 preserves the manual rebuild escape hatch exactly')

in_on = False
region = []
for i, line in enumerate(raw.splitlines(), 1):
    if not in_on:
        if re.match(r'^(on|True|["\x27]on["\x27])\s*:', line):
            in_on = True
        continue
    if re.match(r'^[^#\s]', line):
        break
    region.append((i, line))

# (d) No live trigger key inside the on: region. Scoped to the region so the
# docker/build-push-action push: INPUT key deep in the job body stays the
# blessed false positive (header pin).
for i, line in region:
    m = re.match(r'^\s*(push|pull_request)\s*:', line)
    if m:
        need(False,
             f'line {i} keeps a live {m.group(1)}: key inside the on: block (mutation teeth: re-adding a trigger reddens here and in the parsed check; scoped so the build-push-action push: input key in the job body does not false-red)')


def commented_block(key):
    """Commented child lines under the first commented `<key>:` parent in the
    on: region, up to the next (commented or live) sibling key; None when no
    such parent exists. Pins the WHOLE block, parent plus commented
    branches:/paths: children — a `# push:` phrase in an unrelated comment
    cannot satisfy it, and neither can a lone commented parent (the
    half-commented shape breaks the parse in (a))."""
    for idx, (_i, ln) in enumerate(region):
        if re.match(r'^[ \t]*#[ \t]*' + key + r'[ \t]*:', ln):
            kids = []
            for _j, kid in region[idx + 1:]:
                if re.match(r'^[ \t]*#[ \t]*(push|pull_request|workflow_dispatch)[ \t]*:', kid):
                    break
                if re.match(r'^[ \t]*[^# \t]', kid):
                    break
                kids.append(kid)
            return kids
    return None


# (e) NOTE 1's re-enable affordance, positively pinned.
for key in ('push', 'pull_request'):
    kids = commented_block(key)
    need(kids is not None,
         f'no commented-out `{key}:` parent inside the on: block — NOTE 1 keeps the original triggers in the file, commented, so re-enabling is an uncomment and not a re-author (C03 restores them verbatim from main)')
    need(any(re.match(r'^[ \t]*#[ \t]*branches[ \t]*:', k) for k in kids)
         and any(re.match(r'^[ \t]*#[ \t]*paths[ \t]*:', k) for k in kids),
         f'the commented `{key}:` block carries no commented branches:/paths: children beneath the parent — the restore must comment every line of the original block (a commented parent with live children also breaks the parse in (a))')

# (f) RD1 annotation: uncommenting is an explicit owner decision, and the
# comment must say why (v<run> + <branch> tags would race the calendar line).
need(any(re.search(r'\bcalendar\b', ln, re.I) for _i, ln in region if ln.lstrip().startswith('#')),
     'no annotation comment naming the calendar race above the commented triggers (RD1: re-enabling makes GitHub mint v<run> + <branch> tags again, outranking the calendar line and the Renovate pins — the annotation must name it)')
PY
  then
    return 1
  fi
  ok "x1: on: parses to workflow_dispatch-only (inert) with the containers input preserved, and the on: block carries commented-out push:/pull_request: blocks WITH commented children plus the calendar-race annotation — L139 stays a blessed false positive [C03 AC1-AC4, NOTE 1]"
}

leg_x2() {
  python3 - <<'PY' || return 1
import json, sys
from fnmatch import fnmatchcase

try:
    cfg = json.load(open('renovate.json'))
except json.JSONDecodeError as exc:
    print(f'FAIL: x2: renovate.json does not parse as JSON: {exc}', file=sys.stderr)
    sys.exit(1)

rules = cfg.get('packageRules') or []


def need(cond, msg):
    if not cond:
        print(f'FAIL: x2: {msg}', file=sys.stderr)
        sys.exit(1)


def owns_ownyourio(pattern):
    # fnmatchcase(name, pattern): the rule entry is the glob, the image is the name.
    return (fnmatchcase('ghcr.io/ownyourio/wekan-mcp', pattern)
            and not fnmatchcase('ghcr.io/mostlygeek/llama-swap', pattern))


# Exactly one calendar rule (RESEARCH A: rule lands before-or-with any pin
# bump or the pin loop stalls / offers downgrades). The llama-swap
# regex-versioning precedent stays unique to its own image.
cands = [r for r in rules
         if isinstance(r.get('versioning'), str) and r['versioning'].startswith('regex:')
         and any(owns_ownyourio(str(p)) for p in (r.get('matchPackageNames') or []))]
need(len(cands) == 1,
     f'{len(cands)} packageRules carry a regex: versioning with a matchPackageNames glob covering ghcr.io/ownyourio/* — expected exactly 1; C02 adds it (DECISIONS D3)')
rule = cands[0]
need(rule.get('matchDatasources') == ['docker'],
     f'the calendar rule matchDatasources is {rule.get("matchDatasources")!r}, expected ["docker"]')
# D3 verbatim; mutation teeth: \d -> \w reddens here.
need(rule['versioning'] == 'regex:^(?<major>\\d+)\\.(?<minor>\\d+)\\.(?<patch>\\d+)$',
     f"the calendar rule versioning is {rule['versioning']!r}, expected the D3 form verbatim")
pats = [str(p) for p in rule['matchPackageNames']]
need(any(fnmatchcase('ghcr.io/ownyourio/wekan-mcp', p) for p in pats),
     'the calendar rule glob does not match ghcr.io/ownyourio/wekan-mcp')
need(not any(fnmatchcase('ghcr.io/mostlygeek/llama-swap', p) for p in pats),
     'the calendar rule glob also matches ghcr.io/mostlygeek/llama-swap — foreign images stay on their existing rules')
need(not any(fnmatchcase('ghcr.io/containers/kubernetes-mcp-server', p) for p in pats),
     'the calendar rule glob also matches ghcr.io/containers/kubernetes-mcp-server — foreign images stay on their existing rules')
# Shape-only leg: the behavioral pair (dev-renovate validate_config +
# test_package_rules, which names the deciding matcher for * vs **) is the
# dev/review MCP duty pinned in the plan Commands, not this offline suite.
PY
  ok "x2: exactly one ownyourio calendar rule, docker datasource, D3 versioning verbatim, globs foreign-image-clean [C02 AC2]"
}

leg_x3() {
  python3 - <<'PY' || return 1
import sys

files = ('skills/container-creation/SKILL.md', '.rulesync/rules/overview.md', 'AGENTS.md')
errs = []
for f in files:
    try:
        lines = open(f).read().splitlines()
    except OSError as exc:
        errs.append(f'cannot read {f}: {exc}')
        continue
    if not any('build-containers' in ln for ln in lines):
        errs.append(f'{f} names build-containers nowhere — the round-5 rename re-pins the container-CI docs to the builder\'s new name (C15 pin 4; the C02 rule survives: the docs must name the workflow that actually runs)')
    for i, ln in enumerate(lines, 1):
        if 'docker-build.yaml' in ln and 'workflow_dispatch' not in ln:
            errs.append(f'{f}:{i} names docker-build.yaml without workflow_dispatch — the only allowed co-mention is the workflow_dispatch-only manual fallback (C02 x3 gate)')
if errs:
    for e in errs:
        print(f'FAIL: x3: {e}', file=sys.stderr)
    sys.exit(1)
PY
  ok "x3: SKILL.md, overview.md and regenerated AGENTS.md name build-containers; every docker-build.yaml line co-names workflow_dispatch [C02 AC3; round-5 C15 pin 4 re-needle]"
}

leg_x4() {
  # The GitHub release twin left this fence on 2026-11-21 (cf-6 absorption of cf-55's
  # 1ada03a50, which deleted it when the chart
  # releases moved to .forgejo/workflows/release.yaml, since renamed build-charts.yaml). The fence guards the
  # .github sibling fleet at cutover, not release continuity across fleets —
  # the moved file and its deleted twin are pinned by forgejo-ci-surface.sh
  # t1/t2 and the agent-board-coord twin-path bans.
  local missing=() f
  for f in aislop.yaml gpt-researcher-render-tests.yaml llama-swap-tools-tests.yaml rulesync.yaml vllm-render-tests.yaml; do
    [ -f ".github/workflows/$f" ] || missing+=("$f")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    printf 'FAIL: x4: .github/workflows/%s is gone — C02 narrows docker-build.yaml only; every other cutover sibling stays (C02 AC1 scope fence)\n' "${missing[0]}" >&2
    return 1
  fi
  ok "x4: the five cutover sibling .github/workflows files are untouched (scope fence) [C02 AC1]"
}

leg_x5() {
  if ! python3 - <<'PY'
import re, sys

# x5 pins the detection contract in the gated docs so the prose cannot drift
# the way the echo did. Markers are the vocabulary agreed with C03 (chunk
# file), keyed and line-number-free (x3 discipline). AGENTS.md is checked
# because it is the regenerated carrier of overview.md — C03 lands source and
# generated surface together, so a marker present only in one of them means
# the pair drifted apart. Run -5 grows the tuple by the marker-range law
# (plan §6: one tuple, `marker..sha`): the trio re-word must name the moved
# base on every carrier in the SAME commit as the code (x5 parity law) — the
# before..sha tuple below now doubles as the fallback-clause pin, since the
# re-worded law keeps that literal for the marker-missing case.
DOCS = ('skills/container-creation/SKILL.md', '.rulesync/rules/overview.md', 'AGENTS.md')
MARKERS = (
    ('pushed-range', ('before..sha', 'whole pushed range')),
    ('PR merge base', ('merge-base', 'merge base')),
    ('tip-only fallback', ('tip-only',)),
    ('announced empty set', ('announce',)),
    ('fetch-depth reason', ('fetch-depth: 0',)),
    ('marker-anchored push', ('marker..sha',)),
    # C26 (D66/D70, pairing law D77): the containers lane joins the git-tag
    # ledger, so every carrier must name the minted tag namespace literally.
    # Designed-red at C26 test-authoring time — the marker lands with the
    # dev docs pass (SKILL Calendar-N re-truth + overview/AGENTS regeneration
    # in the same commit), the same re-truth cycle C15 used.
    ('container ledger mint namespace', ('containers/<name>/<20yy',)),
)
# On v15.0.10 + runner v13.2.0 the new lines are job-log text: no gated-doc
# sentence may promise an annotation render (RESEARCH 7.2/7.3). The phrase
# list, not the bare word: "renovate annotations" (the pin-keeping rule) and
# C03's sanctioned "announced/annotated first push" wording stay legal.
BANNED = ('ui chip', 'ui annotation', 'run page', 'run-page', 'step summary',
          'step-summary', 'annotation store', 'annotation rendering',
          'renders as an annotation', 'rendered as an annotation')

errs = []
texts = {}
for f in DOCS:
    try:
        text = open(f).read()
    except OSError as exc:
        errs.append(f'cannot read {f}: {exc}')
        continue
    texts[f] = text
    low = text.lower()
    for label, alts in MARKERS:
        if not any(a in low for a in alts):
            errs.append(f'{f}: no {label} marker (any of {alts}) — the detection-contract '
                        'prose drifted out; C03 owns re-landing it')
    # The first-push sentence must PAIR the event with its narrowing inside
    # one paragraph: SKILL.md's tag-walk prose already says "before the first
    # push" about an unrelated fact, so a bare substring check would pass
    # vacuously.
    blocks = [b.lower() for b in re.split(r'\n\s*\n', text)]
    if not any(('first push' in b or 'first-push' in b) and 'tip-only' in b
               for b in blocks):
        errs.append(f'{f}: no sentence block pairs the first push with the '
                    'tip-only narrowing — the fallback must be documented AS a '
                    'narrowing, not merely mentioned (C03)')
    if not any('containers/<name>/<20yy' in b and 'ledger' in b for b in blocks):
        errs.append(f'{f}: no sentence block pairs the containers/<name>/<20yy.M.N mint with '
                    'the tag ledger it derives from — the C26 namespace must be documented '
                    'AS ledger state (the lane mints immutable tags at the event sha), '
                    'not merely listed as a tag shape (D66 ruling 2, D70)')
    for i, ln in enumerate(text.splitlines(), 1):
        l = ln.lower()
        for b in BANNED:
            if b in l:
                errs.append(f'{f}:{i} claims {b!r} — the changed-set lines are job-log text on '
                            'this build (v15.0.10 has no annotation store); docs may not '
                            'promise a UI render')
        if 'docker-build.yaml' in ln and 'workflow_dispatch' not in ln:
            errs.append(f'{f}:{i} names docker-build.yaml without workflow_dispatch — x3\'s '
                        'per-line rule re-asserted over the regenerated text')
if errs:
    for e in errs:
        print(f'FAIL: x5: {e}', file=sys.stderr)
    sys.exit(1)
PY
  then
    return 1
  fi
  ok "x5: SKILL.md, overview.md and regenerated AGENTS.md carry the detection contract by marker (before..sha fallback range / merge base / first push / tip-only / announced / fetch-depth: 0 / marker..sha range law) AND the C26 ledger marker (containers/<name>/<20yy paired with ledger prose in one block), no line over-claims an annotation render, and every docker-build.yaml line co-names workflow_dispatch [run -2 C03 AC3-AC4; run -5 C01 AC9; C26 docs pairing D77]"
}

# --- C04 repo-wide sweep (g1): every .forgejo/workflows/*.yaml ----------------

leg_g1() {
  if ! python3 - <<'PY'
import os, re, sys, yaml

# NOTE 5 (owner ruling): ONE guard convention repo-wide at merge time — every
# ROLE-referencing job guard is vars.ROLE membership (contains), never exact
# equality (which silently rejects the dev,prod list the owner will set), and
# no .forgejo workflow decides anything by URL. Files are DISCOVERED by the
# directory walk, never hardcoded, so a workflow added later cannot dodge the
# sweep. Per-file FAIL lines name the file and the offending pattern.
ROOT = '.forgejo/workflows'
files = []
for dirpath, _dirnames, filenames in os.walk(ROOT):
    for name in filenames:
        if name.endswith(('.yaml', '.yml')):
            files.append(os.path.join(dirpath, name))
files.sort()

errs = []
if not files:
    errs.append(f'no workflow files discovered under {ROOT} — a directory that lost every workflow is a harness fault or a clobbered tree, never a pass')

for path in files:
    raw = open(path).read()
    for pat in ('git.spencerslab.com', 'git.scifi.farm', 'github.com/', '@github.com'):
        n = raw.count(pat)
        if n:
            errs.append(f'{path}: instance/repo host literal {pat!r} occurs {n} time(s) — NOTE 3: NO direct URL references anywhere in the workflows')
    n = raw.count('startsWith(forgejo.server_url')
    if n:
        errs.append(f'{path}: startsWith(forgejo.server_url occurs {n} time(s) — the URL guard is retired repo-wide (C02/C04)')
    try:
        doc = yaml.safe_load(raw)
    except yaml.YAMLError as exc:
        errs.append(f'{path}: does not parse as YAML ({exc})')
        continue
    jobs = (doc or {}).get('jobs') or {}
    ifs = [str(j.get('if')) for j in jobs.values() if isinstance(j, dict) and j.get('if') is not None]
    ifs += [str(s.get('if')) for j in jobs.values() if isinstance(j, dict)
            for s in (j.get('steps') or []) if isinstance(s, dict) and s.get('if') is not None]
    bad = [v for v in ifs if 'forgejo.server_url' in v]
    if bad:
        errs.append(f'{path}: forgejo.server_url inside a job/step if: {bad!r} — host derivation is never a guard predicate (OQ-8)')
    for jname, job in jobs.items():
        guard = str((job or {}).get('if') or '')
        if 'ROLE' in guard and 'ROLE' in guard.replace('vars.ROLE', ''):
            errs.append(f'{path}: {jname}.if references ROLE without the vars carrier ({guard!r}) — every ROLE guard reads the instance variable (no secrets.ROLE, no env-role shadow)')
    m = re.search(r'vars\.ROLE\s*==\s*[\'"]', raw)
    if m:
        errs.append(f"{path}: string-equality ROLE guard {raw[m.start():m.start() + 24]!r} — the repo convention is membership (contains); equality rejects list values and re-breaks on the post-C04 dev,prod flip; the null-comparison vars.ROLE == null stays allowed (byte-boundary: quote after ==)")

if errs:
    for e in errs:
        print(f'FAIL: g1: {e}', file=sys.stderr)
    sys.exit(1)
PY
  then
    return 1
  fi
  ok "g1: every discovered .forgejo/workflows/*.yaml is URL-literal-free, URL-guard-free, server_url-guard-free, guards ROLE only via vars.ROLE membership (no equality form, no shadow carrier) [C04, NOTE 3+5]"
}

run_leg t1 leg_t1
run_leg t2 leg_t2
run_leg t3 leg_t3
run_leg t4 leg_t4
run_leg t5 leg_t5
run_leg t5b leg_t5b
run_leg t6 leg_t6
run_leg t7 leg_t7
run_leg t8 leg_t8
run_leg t9 leg_t9
run_leg t10 leg_t10
run_leg t11 leg_t11
run_leg t12 leg_t12
run_leg t13 leg_t13
run_leg t14 leg_t14
run_leg t15 leg_t15
run_leg t16 leg_t16
run_leg t17 leg_t17
run_leg r1 leg_r1
run_leg r2 leg_r2
run_leg r3 leg_r3
run_leg r4 leg_r4
run_leg r5 leg_r5
run_leg d1 leg_d1
run_leg d2 leg_d2
run_leg d3 leg_d3
run_leg d4 leg_d4
run_leg d5 leg_d5
run_leg d6 leg_d6
run_leg d8 leg_d8
run_leg d9 leg_d9
run_leg d10 leg_d10
run_leg d11 leg_d11
run_leg d12 leg_d12
run_leg d13 leg_d13
run_leg d14 leg_d14
run_leg d15 leg_d15
run_leg d16 leg_d16
run_leg d17 leg_d17
run_leg d18 leg_d18
run_leg d19 leg_d19
run_leg d20 leg_d20
run_leg d21 leg_d21
run_leg d22 leg_d22
run_leg d23 leg_d23
run_leg d24 leg_d24
run_leg x1 leg_x1
run_leg x2 leg_x2
run_leg x3 leg_x3
# --- cf-159 C26 ledger legs (t20-t24): the containers JOIN the git-tag state ----
# The chunk's order law these legs pin end to end: changed-set resolve ->
# build matrix -> push order (ghcr-first, both belt walks before the first
# push) -> mint AFTER the green publish. t20/t23-static are the static shape;
# t21/t22/t23-exec/t24 EXECUTE the shipped step bodies (staged from the YAML
# exactly like t14/t17 stage theirs) against real scratch repos with REAL
# tags and PATH stubs for the two network tools (docker, curl). All five are
# designed-red at authoring: the nmap output, the ledger step and the mint
# step are the C26 dev deliverables.
#
# Staging rules shared by t22/t24: every ${{ ... }} interpolation resolves by
# the FIRST matching rule substring (order-sensitive args), unknown ones
# resolve EMPTY; the step's declared env: map is replayed through the same
# rules, and scenario env pairs follow it so a scenario can never inherit an
# ambient value. The matrix cell is 'alpha' everywhere; the forge server_url
# is https://forge.invalid/ (the trailing slash the real value carries is
# part of the strip-path under test).

leg_t20() {
  [ -f "$WF" ] || { printf 'FAIL: t20: %s does not exist\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
raw = open(sys.argv[1]).read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t20: {msg}', file=sys.stderr)
        sys.exit(1)


# C26-D1: the detect job resolves the per-object containers/<name>/* ledger
# ONCE and emits it as the one-line nmap job output; C26-D3 keeps ONE calendar
# stamp for the run; D70 mints at the event sha — this lane mints no commits,
# so bump_sha is dead vocabulary file-wide.
outs = (jobs.get('detect-changes') or {}).get('outputs') or {}
need('nmap' in outs and isinstance(outs.get('nmap'), str) and 'steps.' in outs['nmap'],
     f'detect-changes.outputs carries {sorted(outs)} — the nmap step-ref is the ledger-to-cell contract (C26-D1)')
steps = [s for s in (jobs.get('detect-changes') or {}).get('steps') or [] if isinstance(s, dict)]
writers = [s for s in steps if 'nmap=' in str(s.get('run') or '')]
need(len(writers) == 1,
     f'{len(writers)} detect-job steps write nmap=, expected exactly the one ledger step')
body = str(writers[0].get('run')) if writers else ''
# capture-before-emit (t10 law, re-aimed at the new emitter): the emit line
# interpolates a captured variable, never an inline command substitution.
emits = [ln for ln in body.splitlines() if 'nmap=' in ln]
need(emits, 'the ledger step carries no nmap= emit line')
for ln in emits:
    need(re.match(r'^\s*(echo|printf)\b', ln),
         f'the nmap= statement {ln.strip()!r} is not an echo/printf emit (the one-line JSON job-output contract, C26 Notes-for-dev)')
    need('$(' not in ln,
         f'the nmap= emit {ln.strip()!r} inlines a command substitution — echo $(...) discards the emitter exit at the emit site (t10 law)')
    need(re.search(r'GITHUB_OUTPUT|FORGEJO_OUTPUT', ln),
         f'the nmap= emit {ln.strip()!r} never appends to the step-output file')
# The ledger loop consumes the RESOLVED changed set (not a directory re-list):
# either the step reads the detect output, or the loop folds into the detect
# step itself (the block-neutral shape the t45 recount allows).
whole = body + '\n' + '\n'.join(str(v) for v in (writers[0].get('env') or {}).values()) if writers else ''
need(('changed-containers' in whole) or ('changed-containers=' in body and 'nmap=' in body),
     'the ledger step derives its object set from neither steps.detect.outputs.changed-containers nor its own resolved set — the loop walks the CHANGED set, never a containers/* re-list (the nmap drop-set law; dev note: a touched object with an unreachable ledger gets no entry and dies LOUD at the cell)')
need('forgejo-tag-state' in whole,
     'the ledger step calls neither the tag-state helper nor a documented equivalent — latest+next-version math has ONE home (D68); an inline derivation is the drift class the C04 precedent forbids')
need('["none"]' in whole,
     'the ledger step does not guard the ["none"] sentinel — the detect job runs on EVERY fire and the loop must cost nothing on a sentinel fire (chunk Notes-for-dev)')
# C26-D3 one-date law: the run's calendar stamp is computed exactly once (in
# the ledger step), and build-release carries no second clock read — the
# registry tag yy.mm.N and the git tag 20yy.M.N both derive from the nmap
# entry, a lossless reformat, never a re-stamp.
for s in steps:
    if s is writers[0]:
        continue
    need('date +' not in str(s.get('run') or ''),
         f'detect-job step {s.get("name")!r} reads the clock — the ledger stamp is computed exactly once, in the ledger step (C26-D3 one-date law)')
need(body.count('date +') == 1,
     f'the ledger step reads the clock {body.count("date +")} time(s), expected exactly 1 (STAMP for next-version; C26-D3)')
rel = '\n'.join(str(s.get('run') or '') for s in (jobs.get('build-release') or {}).get('steps') or [] if isinstance(s, dict))
need('date +' not in rel,
     'build-release reads the clock — the cell composes the registry tag and the mint version from the nmap entry (lossless 26.12.7 <-> 2026.12.7, C26-D3); a second date call re-opens the midnight-straddle split-month class')
need('bump_sha' not in raw,
     'bump_sha appears on the containers lane — this lane mints NO commits and the tag peels at the EVENT sha (D70); the charts-lane bump pointer is not this lane\'s contract')
need('nmap' in outs and (jobs.get('detect-changes') or {}).get('outputs', {}).get('changed-containers') != outs.get('nmap'),
     'nmap and changed-containers share one step-output — the changed set and the version map are separate contracts (a matrix must never receive the map)')
PY
    then
      return 1
    fi
  ok "t20: nmap is a job-output step-ref written once by a capture-before-emit ledger step that walks the RESOLVED changed set (sentinel-guarded), reads the calendar clock exactly once in the whole detect job, reads it NOWHERE in build-release (lossless C26-D3 mapping), calls the shared tag-state helper, and bump_sha is dead vocabulary on this commit-minting-free lane [C26-D1/D3; AC1, AC2]"
}

# t21_exec_case <fixture-dir> <label> <expect-nmap-json> <changed-json> <SELECT> <expect-err-regex> [tag-dirs...]
# — runs the shipped ledger-step body over a seeded scratch ledger.
t21_exec_case() {
  local repo="$1" label="$2" want_json="$3" changed="$4" sel="$5" want_err="$6"
  local sdir="$TMP/t21-stage" body="$TMP/t21-body.sh" envf="$TMP/t21-env" outf="$TMP/t21-out"
  rm -rf "$sdir"; mkdir -p "$sdir"
  cp -a "$repo" "$sdir/repo" || { printf 'FAIL: t21: harness could not stage the scratch repo\n' >&2; return 1; }
  if ! python3 - "$WF" "$body" "$envf" "$changed" <<'PY'
import re, sys, yaml
wf, body_out, env_out, changed = sys.argv[1:5]
jobs = (yaml.safe_load(open(wf)) or {}).get('jobs') or {}
steps = [s for s in (jobs.get('detect-changes') or {}).get('steps') or [] if isinstance(s, dict)]
hits = [s for s in steps if 'nmap=' in str(s.get('run') or '')]
if len(hits) != 1:
    print(f't21: {len(hits)} detect-job steps write nmap=, expected exactly one — the ledger step is a C26 deliverable (designed-red until dev lands it)', file=sys.stderr)
    sys.exit(3)
step = hits[0]


def render(text):
    def sub(m):
        expr = m.group(1)
        if 'nmap' in expr:
            return ''
        if 'changed-containers' in expr:
            return changed
        if 'marker' in expr:
            return ''
        return ''
    return re.sub(r'\$\{\{([^}]*)\}\}', sub, text)


open(body_out, 'w').write(render(str(step.get('run') or '')))
with open(env_out, 'w') as f:
    for k, v in (step.get('env') or {}).items():
        f.write('%s=%s\n' % (k, render(str(v))))
PY
  then
    printf 'FAIL: t21: the ledger step body is not stageable for the %s scenario\n' "$label" >&2
    return 1
  fi
  local -a ENVS=()
  while IFS= read -r l; do [ -n "$l" ] && ENVS+=("$l"); done < "$envf"
  : > "$outf"
  local rc=0 out rc_note
  out=$( cd "$sdir/repo" && env GITHUB_OUTPUT="$outf" EVENT_NAME=workflow_dispatch EVENT_BEFORE= SHA=HEAD BASE_SHA= HEAD_SHA= MARKER_SHA= SELECT="$sel" "${ENVS[@]}" bash "$body" 2>"$TMP/t21-err" ) || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t21/%s: the ledger step exited %d — the detect job must stay green over the ledger walk (a per-object ledger failure is named and skipped, the cell dies LOUD; stderr: %s)\n' "$label" "$rc" "$(head -3 "$TMP/t21-err")" >&2; return 1; }
  local nmap_lines; nmap_lines=$(grep -c '^nmap=' "$outf" || true)
  [ "$nmap_lines" -eq 1 ] || { printf 'FAIL: t21/%s: %s nmap= lines in the output file, expected exactly one (the one-line JSON contract)\n' "$label" "$nmap_lines" >&2; return 1; }
  local got; got=$(grep '^nmap=' "$outf" | head -1 | cut -d= -f2-)
  if [ -n "$want_json" ]; then
    if ! python3 -c '
import json, sys
got, want = json.loads(sys.argv[1]), json.loads(sys.argv[2])
sys.exit(0 if got == want else 1)' "$got" "$want_json" 2>/dev/null; then
      printf 'FAIL: t21/%s: nmap answered %s, expected %s — the per-object walk is the ONLY N source for the cell (C26-D1)\n' "$label" "$got" "$want_json" >&2
      return 1
    fi
  fi
  if [ -n "$want_err" ]; then
    grep -Eq "$want_err" "$TMP/t21-err" \
      || { printf 'FAIL: t21/%s: the announce is missing or unnamed — the ledger walk names every seed/absent object (never-silent law; want /%s/, stderr: %s)\n' "$label" "$want_err" "$(head -3 "$TMP/t21-err")" >&2; return 1; }
  fi
  return 0
}

# t21_fixture <dir> — containers/{alpha,beta,gamma}, alpha tagged at commit1
# with a same-month ledger entry, gamma carrying an UNPEELABLE ledger tag
# (update-ref to a blob — the D67 grammar-valid, peel-dead ledger entry).
t21_fixture() {
  local repo="$1" blob
  mkdir -p "$repo/containers/alpha" "$repo/containers/beta" "$repo/containers/gamma" || return 1
  printf 'FROM scratch\n' | tee "$repo/containers/alpha/Dockerfile" "$repo/containers/beta/Dockerfile" "$repo/containers/gamma/Dockerfile" >/dev/null || return 1
  echo readme > "$repo/README.md"
  git -C "$repo" init -q . && git -C "$repo" config user.email test@example.invalid && git -C "$repo" config user.name test || return 1
  git -C "$repo" add -A && git -C "$repo" commit -qm a || return 1
  local c1; c1=$(git -C "$repo" rev-parse HEAD)
  mkdir -p "$repo/scripts" && cp "$PWD/scripts/forgejo-tag-state.sh" "$repo/scripts/" || return 1
  git -C "$repo" tag "containers/alpha/${T21_STAMP}.2" "$c1" || return 1
  blob=$(printf 'not-a-commit' | git -C "$repo" hash-object -w --stdin) || return 1
  git -C "$repo" update-ref "refs/tags/containers/gamma/${T21_STAMP}.1" "$blob" || return 1
  echo change > "$repo/containers/beta/Dockerfile" || return 1
  git -C "$repo" add -A && git -C "$repo" commit -qm b || return 1
}

leg_t21() {
  [ -f "$WF" ] || { printf 'FAIL: t21: %s does not exist\n' "$WF" >&2; return 1; }
  T21_STAMP=$(date +%Y.%m) || return 1
  local prev next
  prev=$(date -d '1 month ago' +%Y.%m) || return 1
  next=$(date -d 'next month' +%Y.%m) || return 1
  local F="$TMP/t21-fx" G="$TMP/t21-fx2"
  t21_fixture "$F" || { printf 'FAIL: t21: harness could not build the seeded-ledger fixture\n' >&2; return 1; }
  # A: same-month N+1 + empty-ledger seed (beta has no tag: the D69-parallel
  # bootstrap-gap arm seeds STAMP.1 LOUDLY and the cell-side belt advances it
  # past whatever the registries hold — the charts-lane no-ledger posture with
  # the belt replacing the tree fallback).
  t21_exec_case "$F" 'same-month+seed' "{\"alpha\":\"${T21_STAMP}.3\",\"beta\":\"${T21_STAMP}.1\"}" \
    '["alpha","beta"]' 'alpha, beta' '(beta.*(ledger|seed|bootstrap)|(ledger|seed|bootstrap).*beta)' || return 1
  # E: drop-set exactness — the map covers the CHANGED set ONLY (beta is a
  # legal container here but not in the set; a containers/* re-list drifts).
  t21_exec_case "$F" 'drop-set-exact' "{\"alpha\":\"${T21_STAMP}.3\"}" '["alpha"]' 'alpha' '' || return 1
  # C: sentinel fire costs nothing — the loop guards ["none"] and emits {}.
  t21_exec_case "$F" 'none-guard' '{}' '["none"]' '' '' || return 1
  # D: an unpeelable ledger entry must NOT die the fan: named, announced, no
  # entry (the cell for that object dies LOUD instead — chunk Notes-for-dev).
  t21_exec_case "$F" 'unreachable-fan-safe' '{}' '["gamma"]' 'gamma' '(gamma.*(peel|ledger|unreachable)|ledger.*gamma)' || return 1
  # B: rollover on its own fixture — an older ledger restarts at STAMP.1.
  mkdir -p "$G/containers/alpha" && printf 'FROM scratch\n' > "$G/containers/alpha/Dockerfile" \
    && echo r > "$G/README.md" || return 1
  git -C "$G" init -q . && git -C "$G" config user.email test@example.invalid && git -C "$G" config user.name test || return 1
  git -C "$G" add -A && git -C "$G" commit -qm a || return 1
  mkdir -p "$G/scripts" && cp "$PWD/scripts/forgejo-tag-state.sh" "$G/scripts/" || return 1
  git -C "$G" tag "containers/alpha/${prev}.7" || return 1
  t21_exec_case "$G" 'rollover' "{\"alpha\":\"${T21_STAMP}.1\"}" '["alpha"]' 'alpha' '' || return 1
  # F: a ledger AHEAD of the clock (the never-walk-backwards trap): the object
  # gets no entry, the fan stays green, the cell dies LOUD — same posture as
  # D, and the announce names the object (D69 law re-anchored on the ledger).
  git -C "$G" tag "containers/alpha/${next}.9" || return 1
  t21_exec_case "$G" 'ahead-of-clock' '{}' '["alpha"]' 'alpha' '(alpha.*(ahead|ledger|clock)|ahead.*alpha)' || return 1
  ok "t21: executed nmap over a seeded scratch ledger — same-month N+1, empty-ledger seed announced by name, the ['\"none\"'] guard emits {} free, an unpeelable ledger entry and an ahead-of-clock ledger name the object and stay absent from the map (fan green, cell dies LOUD), month-rollover restarts at STAMP.1, and the map covers the changed set EXACTLY [C26-D1; AC1; chunk Tests]"
}

leg_t22() {
  [ -f "$WF" ] || { printf 'FAIL: t22: %s does not exist\n' "$WF" >&2; return 1; }
  local stubs="$TMP/t22-stubs" fx="$TMP/t22-fx"
  mkdir -p "$stubs" || return 1
  cat > "$stubs/docker" <<'STUB'
#!/usr/bin/env bash
printf 'DOCKER %s\n' "$*" >> "$ORDER_LOG"
case "$*" in
  *build*) [ "${DOCKER_BUILD_RC:-0}" -eq 0 ] || exit "$DOCKER_BUILD_RC" ;;
esac
exit 0
STUB
  cat > "$stubs/curl" <<'STUB'
#!/usr/bin/env bash
# curl stand-in: answers /token (200 + token JSON), manifests/<tag> (200 for
# tags listed in CURL_TAKEN, 404 otherwise — the walk's expected answer) and
# tags/list (200 + poison marker: the registry tag list is NOT a data source
# anymore, so any caller here is the mutation under test). Honors -o (body to
# file), -w (format to stdout) and -f (>=400 exits 22 with no body), the same
# shapes the shipped belt reads rely on.
url=''
wfmt=''
ofile=''
FAIL_FLAG=0
while [ $# -gt 0 ]; do
  case "$1" in
    -w) wfmt="$2"; shift 2 ;;
    -o) ofile="$2"; shift 2 ;;
    -u) shift 2 ;;
    -H) shift 2 ;;
    --fail|--fail-with-body) FAIL_FLAG=1; shift ;;
    -[a-zA-Z]*) case "$1" in *f*) FAIL_FLAG=1 ;; esac; shift ;;
    *) url="$1"; shift ;;
  esac
done
printf 'CURL %s\n' "$url" >> "$ORDER_LOG"
code=404
body=''
case "$url" in
  *'/token'*) code=200; body='{"token":"stubtoken"}' ;;
  */manifests/*)
    t="${url##*/}"
    case ",${CURL_TAKEN:-}," in *",$t,"*) code=200; body='{}' ;; esac ;;
  */tags/list*)
    printf 'POISON_TAGS_LIST_READ\n' >> "$ORDER_LOG"
    code=200; body='{"name":"stub","tags":["0.0.1"]}' ;;
esac
if [ "$FAIL_FLAG" = 1 ] && [ "$code" -ge 400 ]; then
  printf 'curl: (22) The requested URL returned error: %s\n' "$code" >&2
  exit 22
fi
if [ -n "$ofile" ]; then
  printf '%s' "$body" > "$ofile"
  body=''
fi
out="$body"
[ -n "$wfmt" ] && out="${out}$(printf '%b' "$wfmt" | sed "s/%{http_code}/$code/g")"
printf '%s' "$out"
exit 0
STUB
  chmod +x "$stubs/docker" "$stubs/curl"
  mkdir -p "$fx/containers/alpha" && printf 'FROM scratch\n' > "$fx/containers/alpha/Dockerfile" \
    && echo r > "$fx/README.md" || return 1
  mkdir -p "$fx/scripts" && cp "$PWD/scripts/"*.sh "$fx/scripts/" || return 1
  git -C "$fx" init -q . && git -C "$fx" config user.email test@example.invalid && git -C "$fx" config user.name test || return 1
  git -C "$fx" add -A && git -C "$fx" commit -qm a || return 1
  local sha; sha=$(git -C "$fx" rev-parse HEAD)
  local prevy
  prevy=$(date -d '1 month ago' +%y.%m) || return 1
  # Stage the build step (docker build+push body) with faithful interpolations.
  local body="$TMP/t22-body.sh" envf="$TMP/t22-env"
  stage_c26_chain build-release "$body" "$envf" \
    "{\"alpha\":\"20${prevy}.5\"}" '["alpha"]' alpha https://forge.invalid/ "$sha" \
    || { printf 'FAIL: t22: the build-release working chain is not stageable for the green scenario (see the stager line above)\n' >&2; return 1; }
  local -a ENVS=()
  while IFS= read -r l; do [ -n "$l" ] && ENVS+=("$l"); done < "$envf"
  local log="$TMP/t22-order" rc=0
  # GREEN walk scenario: the ledger says 20<prev>.5 and BOTH registries hold
  # <prev-yy.mm>.5 — the belt must advance to .6, and the pushed calendar tag
  # must carry the PREVIOUS month (the nmap entry is the one stamp; a re-dated
  # cell would push this month's line over the ledger's pair).
  rm -f "$log"; : > "$log"
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t22-out" ORDER_LOG="$log" DOCKER_BUILD_RC=0 \
      CURL_TAKEN="${prevy}.5" PATH="$stubs:$PATH" GITHUB_SHA="$sha" "${ENVS[@]}" bash "$body" ) \
    || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t22: the build step exited %d on green stubs with a walked belt — the ledger N + belt + trio must run offline-executable (order log: %s)\n' "$rc" "$(tail -5 "$log")" >&2; return 1; }
  grep -q 'POISON_TAGS_LIST_READ' "$log" \
    && { printf 'FAIL: t22: the cell read a registry tags/list — the registry tag list died as an N source at C26 (checked, not read, C26-D2)\n' >&2; return 1; }
  # Trio byte-freeze + pairing + ghcr-first arm order.
  local pushes; pushes=$(grep '^DOCKER push ' "$log" | sed 's/^DOCKER push //' || true)
  local npush; npush=$(printf '%s\n' "$pushes" | grep -c . || true)
  [ "$npush" -eq 6 ] || { printf 'FAIL: t22: %d docker push lines, expected the six-tag mirror (three per registry)\n' "$npush" >&2; return 1; }
  local cal="${prevy}.6"
  grep -Fqx "ghcr.io/ownyourio/alpha:${cal}" <<<"$pushes" \
    && grep -Fqx "ghcr.io/ownyourio/alpha:latest" <<<"$pushes" \
    && grep -Fqx "ghcr.io/ownyourio/alpha:main" <<<"$pushes" \
    || { printf 'FAIL: t22: the ghcr trio is not the byte-frozen mirror at the walked N — expected ghcr.io/ownyourio/alpha:{%s,latest,main}, pushes: %s\n' "$cal" "$pushes" >&2; return 1; }
  grep -Fqx "forge.invalid/curatedforest/alpha:${cal}" <<<"$pushes" \
    && grep -Fqx "forge.invalid/curatedforest/alpha:latest" <<<"$pushes" \
    && grep -Fqx "forge.invalid/curatedforest/alpha:main" <<<"$pushes" \
    || { printf 'FAIL: t22: the forge trio is not the byte-frozen mirror at the walked N — expected forge.invalid/curatedforest/alpha:{%s,latest,main}, pushes: %s\n' "$cal" "$pushes" >&2; return 1; }
  local first_forge last_ghcr
  first_forge=$(grep -n '^DOCKER push forge' "$log" | head -1 | cut -d: -f1)
  last_ghcr=$(grep -n '^DOCKER push ghcr' "$log" | tail -1 | cut -d: -f1)
  [ -n "$first_forge" ] && [ -n "$last_ghcr" ] && [ "$last_ghcr" -lt "$first_forge" ] \
    || { printf 'FAIL: t22: a forge push precedes a ghcr push — RD8 arm order (the gap lands on the registry with no pinned consumers)\n' >&2; return 1; }
  local last_curl first_push
  last_curl=$(grep -n '^CURL .*/manifests/' "$log" | tail -1 | cut -d: -f1 || true)
  first_push=$(grep -n '^DOCKER push ' "$log" | head -1 | cut -d: -f1)
  [ -n "$last_curl" ] && [ -n "$first_push" ] && [ "$last_curl" -lt "$first_push" ] \
    || { printf 'FAIL: t22: a belt manifest walk did not finish before the first push (r2 law executed, not just texted)\n' >&2; return 1; }
  local today_reg; today_reg=$(date +%y.%m)
  [ "$today_reg" != "$prevy" ] || { printf 'FAIL: t21 harness: prev-month equals today-month (clock seam), cannot prove the pairing law\n' >&2; return 1; }
  grep -F "${today_reg}." <<<"$pushes" \
    && { printf 'FAIL: t22: the cell pushed a calendar tag dated TODAY while the nmap entry carries the previous month — the registry tag derives from the nmap entry (lossless 20yy reformat, C26-D3 one-date law), never a second date read\n' >&2; return 1; }
  # RED-BUILD: a failed docker build must fail the STEP (no silencer between
  # the build and the mint — the mint step never runs because this step dies).
  rm -f "$log"; : > "$log"
  local rc2=0
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t22-out2" ORDER_LOG="$log" DOCKER_BUILD_RC=1 \
      CURL_TAKEN='' PATH="$stubs:$PATH" GITHUB_SHA="$sha" "${ENVS[@]}" bash "$body" ) \
    || rc2=$?
  [ "$rc2" -ne 0 ] \
    || { printf 'FAIL: t22: a FAILED docker build still exited 0 — a silencer between build and push turns an unpublished calendar tag into a green lie (and the mint step would then bank credit for nothing)\n' >&2; return 1; }
  ! grep -q '^DOCKER push ' "$log" \
    || { printf 'FAIL: t22: pushes ran although docker build failed — set -euo pipefail must stop the leg at the build\n' >&2; return 1; }
  # MISSING-ENTRY: a touched object with no nmap entry (unreachable/ahead
  # ledger at detect) dies LOUD at the cell, not silently at N=1.
  local nmap_body="$TMP/t22-body2.sh" rc3=0
  stage_c26_chain build-release "$nmap_body" "$envf" '{"beta":"2026.12.1"}' '["alpha"]' alpha https://forge.invalid/ "$sha" \
    || { printf 'FAIL: t22: the build-release working chain is not stageable for the missing-entry scenario\n' >&2; return 1; }
  ENVS=()
  while IFS= read -r l; do [ -n "$l" ] && ENVS+=("$l"); done < "$envf"
  rm -f "$log"; : > "$log"
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t22-out3" ORDER_LOG="$log" DOCKER_BUILD_RC=0 \
      CURL_TAKEN='' PATH="$stubs:$PATH" GITHUB_SHA="$sha" "${ENVS[@]}" bash "$nmap_body" ) \
    || rc3=$?
  [ "$rc3" -ne 0 ] \
    || { printf 'FAIL: t22: the cell published although alpha had NO nmap entry — a touched object without a resolved ledger N dies LOUD at the cell (chunk Notes-for-dev: the nmap entry for a touched object with an unreachable ledger dies at the cell, never silently at N=1)\n' >&2; return 1; }
  ! grep -q '^DOCKER push ' "$log" \
    || { printf 'FAIL: t22: pushes ran although alpha had NO nmap entry — the die-LOUD must precede any publish\n' >&2; return 1; }
  ok "t22: executed belt+order on stub shims — belt walks finish before the first push, both sides walked (the ledger N advanced 20prev.5 -> pushed prev.6), the six pushes are the byte-frozen :yy.mm.N/:latest/:main trio per registry with ghcr first, the calendar tag pairs the nmap entry (no second clock read), a failed build fails the step with zero pushes, and a cell without its nmap entry dies LOUD [C26-D2/D3; AC2; order law]"
}

# stage_c26_chain <job> <body-out> <env-out> <nmap> <changed> <cell> <server> <sha>
# — the shared stager for the executed C26 legs: concatenates the job's
# WORKING steps (every run step whose body calls docker or curl, in declared
# order — leg guards and pure-announce steps are inert under stubs and stay
# out). Chain order IS step order, so the r2 order law measures on the
# executed log; the lane's cross-step state rides sourced .env files in the
# shared cwd, which concatenation preserves. Unknown interpolations resolve
# EMPTY; per-step env: maps merge with LATER steps winning (a chain-wide env
# name collision would be a workflow bug — the C26 lanes carry none).
stage_c26_chain() {
  python3 - "$WF" "$@" <<'PY'
import re, sys, yaml
wf, job, body_out, env_out, nmap, changed, cell, server, sha = sys.argv[1:10]
jobs = (yaml.safe_load(open(wf)) or {}).get('jobs') or {}
chain = [s for s in (jobs.get(job) or {}).get('steps') or []
         if isinstance(s, dict)
         and ('docker' in str(s.get('run') or '') or 'curl' in str(s.get('run') or ''))]
if not any('docker push' in str(s.get('run') or '') for s in chain):
    print(f'stager: {job} has no docker-push step in its working chain — nothing to execute', file=sys.stderr)
    sys.exit(3)


def render(text):
    def sub(m):
        expr = m.group(1)
        if 'nmap' in expr:
            return nmap
        if 'changed-containers' in expr:
            return changed
        if 'server_url' in expr:
            return server
        if 'matrix.container' in expr:
            return cell
        if 'secrets.' in expr:
            return 'stubpat'
        if 'forgejo.sha' in expr:
            return sha
        if 'head_ref' in expr:
            return 'feature/x'
        return ''
    return re.sub(r'\$\{\{([^}]*)\}\}', sub, text)


bodies = [render(str(s.get('run') or '')) for s in chain]
open(body_out, 'w').write('set -euo pipefail\n' + '\n\n'.join(bodies) + '\n')
env = {}
for s in chain:
    for k, v in (s.get('env') or {}).items():
        env[k] = render(str(v))
with open(env_out, 'w') as f:
    for k, v in env.items():
        f.write('%s=%s\n' % (k, v))
PY
}

# stage_c26_mint <job> <body-out> <env-out> <nmap> <changed> <cell> <server> <sha>
# — the mint-step variant: exactly the steps whose body calls the tag-state
# helper (the C26-D4 closing step). Not exactly one match is the designed-red
# signal the caller surfaces as rc 3.
stage_c26_mint() {
  python3 - "$WF" "$@" <<'PY'
import re, sys, yaml
wf, job, body_out, env_out, nmap, changed, cell, server, sha = sys.argv[1:10]
jobs = (yaml.safe_load(open(wf)) or {}).get('jobs') or {}
hits = [s for s in (jobs.get(job) or {}).get('steps') or []
        if isinstance(s, dict) and 'forgejo-tag-state' in str(s.get('run') or '')]
if len(hits) != 1:
    print(f'stager: {len(hits)} {job} steps call the tag-state helper, expected exactly the one mint step (C26-D4 not landed?)', file=sys.stderr)
    sys.exit(3)


def render(text):
    def sub(m):
        expr = m.group(1)
        if 'nmap' in expr:
            return nmap
        if 'changed-containers' in expr:
            return changed
        if 'server_url' in expr:
            return server
        if 'matrix.container' in expr:
            return cell
        if 'secrets.' in expr:
            return 'stubpat'
        if 'forgejo.sha' in expr:
            return sha
        if 'head_ref' in expr:
            return 'feature/x'
        return ''
    return re.sub(r'\$\{\{([^}]*)\}\}', sub, text)


step = hits[0]
open(body_out, 'w').write('set -euo pipefail\n' + render(str(step.get('run') or '')) + '\n')
with open(env_out, 'w') as f:
    for k, v in (step.get('env') or {}).items():
        f.write('%s=%s\n' % (k, render(str(v))))
PY
}

leg_t23() {
  [ -f "$WF" ] || { printf 'FAIL: t23: %s does not exist\n' "$WF" >&2; return 1; }
  # Static half: the mint closes build-release as the LAST step, peels at the
  # EVENT sha through the shared helper, and the whole file is bump_sha-free.
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t23: {msg}', file=sys.stderr)
        sys.exit(1)


steps = [s for s in (jobs.get('build-release') or {}).get('steps') or [] if isinstance(s, dict)]
need(steps, 'no build-release job')
runs = [i for i, s in enumerate(steps) if 'run' in s]
build_i = [i for i, s in enumerate(steps) if 'docker build' in str(s.get('run') or '')]
mint_i = [i for i, s in enumerate(steps) if 'forgejo-tag-state' in str(s.get('run') or '')]
need(build_i, 'no build+push step in build-release (harness fault)')
need(mint_i, 'no forgejo-tag-state step in build-release — the per-cell tag mint is the C26-D4 closing step (steps order: build+push -> mint)')
need(max(mint_i) > max(build_i) and mint_i[-1] == runs[-1],
     f'mint step indices {mint_i} vs build {max(build_i)} and last run step {runs[-1]} — the mint must be the LAST run step of the leg (mint AFTER the green publish; a mint before the pushes banks credit for tags nobody published)')
mint_body = '\n'.join(str(steps[i].get('run') or '') for i in mint_i)
mint_env = '\n'.join(str(v) for i in mint_i for v in ((steps[i].get('env') or {}).values()))
need(re.search(r'GITHUB_SHA|forgejo\.sha', mint_body + mint_env),
     'the mint step names no event-sha source — containers mint NO commits, so the peel is the event sha (D70: peel at the event sha, the tree is the publish source; bump_sha is charts-lane vocabulary)')
need('bump_sha' not in mint_body + mint_env and 'needs.bump' not in mint_body + mint_env,
     'the mint step reads a bump output — this lane has no bump job; peel-at-bump-sha is the charts spelling and a wrong-pointer mint here')
need('date +' not in mint_body,
     'the mint step reads the clock — the mint version is the nmap entry verbatim (20yy.M.N); a re-stamp splits the pair across a midnight straddle (C26-D3)')
need('containers/${{ matrix.container }}' in open(sys.argv[1]).read() or re.search(r'containers/"?\$\{?[A-Za-z_]', mint_body),
     'the mint does not compose the containers/<matrix.container> namespace — the per-object ledger is keyed by the object (D67 grammar), not a flat lane namespace')
need('["none"]' in mint_body,
     'the mint step body carries no sentinel guard — the step materializes on sentinel fires (D52) and must report nothing-to-tag, exit 0')
PY
  then
    return 1
  fi
  # Executed half: the mint POSTURE on a real scratch ledger with a file://
  # origin — event-sha peel, existing-name idempotence via the helper, and the
  # rc-red immutability passthrough (D76: die LOUD, move nothing).
  local fx="$TMP/t23-fx" origin="$TMP/t23-origin.git"
  mkdir -p "$fx/containers/alpha" && printf 'FROM scratch\n' > "$fx/containers/alpha/Dockerfile" || return 1
  git init -q --bare "$origin" || return 1
  git -C "$fx" init -q . && git -C "$fx" config user.email test@example.invalid && git -C "$fx" config user.name test || return 1
  git -C "$fx" add -A && git -C "$fx" commit -qm a || return 1
  git -C "$fx" remote add origin "$origin" || return 1
  git -C "$fx" push -q origin HEAD 2>/dev/null || git -C "$fx" push origin HEAD >/dev/null 2>&1 || return 1
  echo change > "$fx/containers/alpha/Dockerfile" && git -C "$fx" add -A && git -C "$fx" commit -qm b || return 1
  local c1 c2 stamp helper
  c1=$(git -C "$fx" rev-parse HEAD^) || return 1
  c2=$(git -C "$fx" rev-parse HEAD) || return 1
  stamp=$(date +%Y.%m).4
  local ver="containers/alpha/$stamp"
  helper="$PWD/scripts/forgejo-tag-state.sh"
  if ! ( cd "$fx" && bash "$helper" mint "containers/alpha" "$stamp" "$c2" ) >"$TMP/t23-m1.out" 2>"$TMP/t23-m1.err"; then
    printf 'FAIL: t23: the helper mint (containers/alpha %s at the event sha) exited non-zero: %s\n' "$stamp" "$(head -3 "$TMP/t23-m1.err")" >&2
    return 1
  fi
  [ "$(git -C "$fx" rev-parse --verify -q "refs/tags/$ver^{commit}")" = "$c2" ] \
    || { printf 'FAIL: t23: %s does not peel at the event sha — the containers lane tags the tree it published (D70 peel law)\n' "$ver" >&2; return 1; }
  git -C "$fx" ls-remote origin "refs/tags/$ver" | grep -q . \
    || { printf 'FAIL: t23: origin never received %s — the helper owns the push and the ledger credit is not local-only\n' "$ver" >&2; return 1; }
  if ! ( cd "$fx" && bash "$helper" mint "containers/alpha" "$stamp" "$c2" ) >/dev/null 2>"$TMP/t23-m2.err"; then
    printf 'FAIL: t23: the re-fire of an existing equal-peel tag was NOT the green credit (a re-run of the same fan must churn nothing — C25-D3/D70 credit path): %s\n' "$(head -3 "$TMP/t23-m2.err")" >&2
    return 1
  fi
  local other rc=0
  git -C "$fx" commit -q --allow-empty -m tip || return 1
  other=$(git -C "$fx" rev-parse HEAD) || return 1
  ( cd "$fx" && bash "$helper" mint "containers/alpha" "$stamp" "$other" ) >/dev/null 2>"$TMP/t23-m3.err" || rc=$?
  [ "$rc" -ne 0 ] \
    || { printf 'FAIL: t23: minting %s at a DIFFERENT sha answered green — tags are immutable (D66 ruling 1); the second-content mint must die and move nothing\n' "$ver" >&2; return 1; }
  grep -qF "$c2" "$TMP/t23-m3.err" && grep -qF "$other" "$TMP/t23-m3.err" \
    || { printf 'FAIL: t23: the immutability red names neither of the two disagreeing shas — divergence is LOUD and names both sides (C14 posture, D76)\n' >&2; return 1; }
  [ "$(git -C "$fx" rev-parse --verify -q "refs/tags/$ver^{commit}")" = "$c2" ] \
    || { printf 'FAIL: t23: the refused immutability mint MOVED the tag — no force, no move, ever (D54 doctrine)\n' >&2; return 1; }
  ok "t23: the mint posture — last-step event-sha peel via the shared helper (bump_sha/needs.bump/date reads banned, namespace containers/<cell>, sentinel-guarded), and executed on real tags: mint peels at the event sha, the equal-peel re-fire is credit-green, the different-peel mint dies naming both shas and never moves the ref [C26-D4; D67/D70/D76; AC1]"
}

leg_t24() {
  [ -f "$WF" ] || { printf 'FAIL: t24: %s does not exist\n' "$WF" >&2; return 1; }
  # The PR lane mints NOTHING — executed proof on stubs (t8 carries the static
  # token ban; this proves the RUNTIME: zero git-tag invocations, one pr- push).
  local stubs="$TMP/t24-stubs" fx="$TMP/t24-fx"
  mkdir -p "$stubs" || return 1
  local real_git; real_git=$(command -v git)
  cat > "$stubs/docker" <<'STUB'
#!/usr/bin/env bash
printf 'DOCKER %s\n' "$*" >> "$ORDER_LOG"
exit 0
STUB
  printf '#!/usr/bin/env bash\nif [ "$1" = tag ]; then printf "GIT_TAG_CALL %%s\\n" "$*" >> "$ORDER_LOG"; exit 0; fi\nexec %s "$@"\n' "$real_git" > "$stubs/git"
  chmod +x "$stubs/docker" "$stubs/git"
  mkdir -p "$fx/containers/alpha" && printf 'FROM scratch\n' > "$fx/containers/alpha/Dockerfile" \
    && echo r > "$fx/README.md" || return 1
  mkdir -p "$fx/scripts" && cp "$PWD/scripts/"*.sh "$fx/scripts/" || return 1
  git -C "$fx" init -q . && git -C "$fx" config user.email test@example.invalid && git -C "$fx" config user.name test || return 1
  git -C "$fx" add -A && git -C "$fx" commit -qm a || return 1
  local sha short body="$TMP/t24-body.sh" envf="$TMP/t24-env" log="$TMP/t24-order" rc=0
  sha=$(git -C "$fx" rev-parse HEAD) || return 1
  short=$(git -C "$fx" rev-parse --short HEAD)
  stage_c26_chain build-pr "$body" "$envf" '{}' '["alpha"]' alpha https://forge.invalid/ "$sha" \
    || { printf 'FAIL: t24: the build-pr working chain is not stageable (see the stager line above)\n' >&2; return 1; }
  local -a ENVS=()
  while IFS= read -r l; do [ -n "$l" ] && ENVS+=("$l"); done < "$envf"
  rm -f "$log"; : > "$log"
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t24-out" ORDER_LOG="$log" PATH="$stubs:$PATH" \
      HEAD_REF=feature/x "${ENVS[@]}" bash "$body" ) || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t24: the build-pr body exited %d under stubs — the PR leg must stay offline-executable (its zero-mint law is proven by the log below, stderr tail: %s)\n' "$rc" "$(tail -3 "$log" 2>/dev/null)" >&2; return 1; }
  grep -q 'GIT_TAG_CALL' "$log" \
    && { printf 'FAIL: t24: the PR lane invoked git tag — the PR event publishes a disposable pr- tag and earns NO ledger credit (C26-D4: the PR lane mints NOTHING)\n' >&2; return 1; }
  local pushes; pushes=$(grep '^DOCKER push ' "$log" | sed 's/^DOCKER push //' || true)
  [ "$(printf '%s\n' "$pushes" | grep -c . || true)" -eq 1 ] \
    || { printf 'FAIL: t24: the PR leg pushed %d tags, expected exactly the one pr- tag\n' "$(printf '%s\n' "$pushes" | grep -c . || true)" >&2; return 1; }
  grep -q "curatedforest/alpha:pr-" <<<"$pushes" \
    || { printf 'FAIL: t24: the PR push is not the forge pr- tag on the instance registry: %s\n' "$pushes" >&2; return 1; }
  # Sentinel fire: the mint step reports nothing-to-tag and exits 0 (D52 —
  # the step materializes on every fire; the body guard is the belt).
  local mbody="$TMP/t24-mint.sh" envf2="$TMP/t24-menv" rc2=0
  stage_c26_mint build-release "$mbody" "$envf2" '{}' '["none"]' alpha https://forge.invalid/ "$sha" \
    || { printf 'FAIL: t24: the build-release mint step is not stageable for the sentinel scenario (see the stager line above — the C26-D4 closing step is a dev deliverable)\n' >&2; return 1; }
  local -a MENVS=()
  while IFS= read -r l; do [ -n "$l" ] && MENVS+=("$l"); done < "$envf2"
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t24-out2" ORDER_LOG="$log" PATH="$stubs:$PATH" "${MENVS[@]}" bash "$mbody" ) \
    >/dev/null 2>&1 || rc2=$?
  [ "$rc2" -eq 0 ] \
    || { printf 'FAIL: t24: the mint step exited %d on the ["none"] sentinel fire — nothing-to-tag IS a success and the leg reports it (D52)\n' "$rc2" >&2; return 1; }
  [ -z "$(git -C "$fx" tag -l)" ] \
    || { printf 'FAIL: t24: the sentinel fire created a git tag anyway: %s\n' "$(git -C "$fx" tag -l | tr '\n' ' ')" >&2; return 1; }
  ok "t24: executed zero-mint law — the PR lane's run body pushes exactly the one pr- tag and invokes git tag NEVER; the mint step body reports the [\"none\"] sentinel fire green and creates no tag (D52 nothing-to-tag IS a success) [C26-D4; AC1]"
}

# --- t18: the lane-complete terminal, shape-pinned (C15/D49; C16 re-truth) ----
# D49 live-fire (#430: both wrappers sat Blocked FOREVER with green detect
# children — unclosable call wrappers on this engine) fixed CALLEE-side: an
# always-materializing terminal, declared LAST, needs ONLY the always-runs
# root, NO if:, one set -euo pipefail-headed step echoing the changed set,
# implicit exit 0 — "nothing to build IS a success". #433/#434 then answered
# the rest (D52): the terminals alone do NOT close a wrapper — EVERY declared
# child must materialize, which is what the C16 role-only guards + step-level
# legs + sentinel deliver. The comment sweep therefore pins D49/#430 AND
# D52/#433 tokens, forbids the stale first-live-fan hypothesis phrasing, and
# allows past-tense close claims ONLY inside #433/#434 evidence clauses
# (forward claims stay future-framed — re-aimed MAJOR-1 tense law).
leg_t18() {
  if ! python3 - "$WF" <<'PYEOF'
import re, sys, yaml

raw = open(sys.argv[1]).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
ROOT = 'detect-changes'
OUT = 'changed-containers'


def need(cond, msg):
    if not cond:
        print(f'FAIL: t18: {msg}', file=sys.stderr)
        sys.exit(1)


need('lane-complete' in jobs, 'no lane-complete job — D49: without an always-materializing terminal the wrapper never closes (run #430 sat Blocked forever)')
order = list(jobs)
need(order[-1] == 'lane-complete', f'lane-complete is declared at position {order.index("lane-complete") + 1} of {len(order)} — the terminal must be the LAST-declared job (D49 shape law)')
job = jobs['lane-complete'] or {}
need('if' not in job, f'lane-complete carries if: {job.get("if")!r} — a guarded terminal is EXACTLY the unmaterialized-child bug D49 names; the whole point is it always runs')
needs = job.get('needs')
needs_l = [needs] if isinstance(needs, str) else (needs or [])
need(needs_l == [ROOT], f'lane-complete.needs is {needs!r}, expected exactly the always-runs root {ROOT!r} — a work-leg need re-opens the freeze when THAT leg skips; an unneeded terminal could close over a red lane (worst-of law, D49)')
need(job.get('runs-on') == 'ubuntu-24.04', f'lane-complete.runs-on is {job.get("runs-on")!r}, expected ubuntu-24.04 (the lane label law; callees carry labels, wrappers never do, D31)')
steps = job.get('steps') or []
# The terminal is the one-step verdict echo: C18 removed the C17 toggle that
# had been bolted in front of it, and the body pinned below stays byte-frozen.
need(len(steps) == 1 and isinstance(steps[0], dict) and 'run' in steps[0],
     f'lane-complete steps are {len(steps)} ({[s.get("name") for s in steps]}), expected the single verdict echo (C18 restores the preimage one-step terminal; the verdict body is the byte-frozen terminal step)')
body = str(steps[0]['run']) if steps else ''
need(body.lstrip().splitlines() and body.lstrip().splitlines()[0] == 'set -euo pipefail', 'the step body is not headed set -euo pipefail (the house run-head; the t45 block count rides it)')
m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)='\$\{\{\s*needs\." + ROOT + r"\.outputs\." + re.escape(OUT) + r"\s*\}\}", body)
need(m, f'no quoted-assignment capture of needs.{ROOT}.outputs.{OUT} (the RAW= idiom main-sync pioneered: bare interpolation would let output content reach shell argument position)')
var = m.group(1)
need(re.search(r'echo[^\n]*\$\{?' + var, body), f'no echo references the captured var {var} — the job must NAME the lane verdict with the changed set (D49: report success on nothing to build, VISIBLY)')
need('exit 1' not in body, 'the terminal carries exit 1 — implicit exit 0 IS the close (an empty changed set is the SUCCESS this job reports)')
need(not re.search(r'\[\s+["\']?\$\{?' + var, body), 'the terminal TESTS the changed set before echoing — any gate re-creates the conditional-materialization bug')
lines = raw.split('\n')
i0 = next((i for i, l in enumerate(lines) if re.match(r'^  lane-complete:\s*$', l)), None)
need(i0 is not None, 'the raw lane-complete: key line is not at the two-space job depth — the comment scan needs the pinned declaration shape')
comments = []
for l in lines[i0 + 1:i0 + 14]:
    if l.strip().startswith('#'):
        comments.append(l)
    else:
        break
region = '\n'.join(comments)
need('D49' in region and '#430' in region, 'the WHY comment omits D49 or the #430 live-fire evidence (the unclosable-wrapper finding must be citable at the job, C15 Task 1)')
need('D52' in region and '#433' in region, 'the WHY comment omits D52 or the #433 live-fire evidence — C16 Task 5 re-truths the terminal narration to the materialization law (every declared child MATERIALIZES; the terminals ran green on #433 while the if:-skipped legs left the wrappers blocked)')
need(re.search(r'(?i)nothing to build IS a success', region), 'the comment omits the owner law verbatim ("nothing to build IS a success", D49)')
need(not re.search(r'(?i)first (live )?fan', region),
     'the stale first-live-fan close-HYPOTHESIS phrasing survives — #433/#434 answered that question (D52): the comment must narrate the OBSERVED materialization law, not the pre-live-fire hypothesis (C16 Task 5 dead vocabulary)')
for sent in re.split(r'(?<=[.!?])\s+', region):
    need(not (re.search(r'(?i)(verified|observed|confirmed)[^.\n]{0,120}clos|clos[^.\n]{0,120}(verified|observed|confirmed)', sent)
              and '#433' not in sent and '#434' not in sent),
         f'the comment makes a past-tense close claim without a #433/#434 citation: {sent!r} — past tense is reserved for the observed evidence clauses; forward close claims stay future-framed (re-aimed MAJOR-1 tense law, coord deviation 5)')
PYEOF
  then
    printf 'FAIL: t18: see the t18 detail above\n' >&2
    return 1
  fi
  ok "t18: lane-complete is the LAST-declared job, if-free, needs ONLY detect-changes, ubuntu-24.04, and exactly ONE set -euo pipefail step with the quoted changed-containers capture echoed unconditionally and implicit exit 0; the WHY comment names D49 + #430 + D52 + #433 + the owner law, carries NO first-live-fan hypothesis phrasing, and keeps every close claim future-framed unless it cites the #433/#434 observations — the D49 close shape pinned byte-tight under the D52 re-truth (C18: the C17 leading toggle is gone, the verdict body is steps[0] again)"
}

# --- t19: the timeout grid on this lane (C17 A3, AC4) --------------------------------
# The file-local twin of forgejo-main-sync.sh's t25 cross-file sweep: it exists
# so a containers-only regression names this file, and so the
# BUILD_CONTAINERS_WF mutation override can bite the timeout shape. The
# {10,30,30,10} job map, and step-level 3 on exactly 3 diag + 2 leg guards —
# never on the two output-writing steps (#1715 drops a timeout-killed step's
# GITHUB_OUTPUT writes). C18 removed the toggle steps this leg used to sweep
# first; the grid itself stands (C17-A3).
leg_t19() {
  [ -f "$WF" ] || { printf 'FAIL: t19: %s does not exist\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
TIME = {'detect-changes': 10, 'build-release': 30, 'build-pr': 30, 'lane-complete': 10}
NINE_LOCAL = {('detect-changes', 'diag'), ('build-release', 'diag'), ('build-release', 'leg guard'),
              ('build-pr', 'diag'), ('build-pr', 'leg guard')}
OUT = {'resolve last-built marker', 'detect changed containers'}


def need(cond, msg):
    if not cond:
        print(f'FAIL: t19: {msg}', file=sys.stderr)
        sys.exit(1)


need(set(jobs) == set(TIME), f'jobs are {sorted(jobs)}, expected the timeout-grid set {sorted(TIME)}')
got3 = set()
for jn, jd in sorted(jobs.items()):
    need(jd.get('timeout-minutes') == TIME[jn],
         f'{jn}: timeout-minutes is {jd.get("timeout-minutes")!r}, expected {TIME[jn]} (the C17 blast-radius table)')
    steps = jd.get('steps') or []
    for s in steps:
        if 'timeout-minutes' in s:
            need(s.get('timeout-minutes') == 3 and (s.get('name') or '').strip().lower() in ('diag', 'leg guard'),
                 f'{jn}: step {s.get("name")!r} carries timeout-minutes {s.get("timeout-minutes")!r} — only the diag/leg-guard steps carry 3')
            got3.add((jn, (s.get('name') or '').strip().lower()))
    for s in steps:
        need(not ((s.get('name') or '').strip().lower() in OUT and 'timeout-minutes' in s),
             f'{jn}: output-writing step {s.get("name")!r} wears a step timeout — the #1715 output-drop class')
# C26-D1/C17-A3 re-aim: the fold moves steps (the ghcr-N derive dies, the
# nmap ledger step joins detect, the tag mint closes build-release) but adds
# NO step-level timeouts — the new steps are output-producing or plain work,
# never diag/leg-guard. Pattern-detected so a rename cannot dodge the law.
for s in (jobs.get('detect-changes') or {}).get('steps') or []:
    if isinstance(s, dict) and re.search(r'\bnmap=', str(s.get('run') or '')):
        need('timeout-minutes' not in s,
             f'the nmap ledger step {s.get("name")!r} wears a step timeout — a timeout-killed step loses its GITHUB_OUTPUT writes (#1715 class); the ledger step is output-producing, job-bounded only')
for jn in ('build-release', 'build-pr'):
    for s in (jobs.get(jn) or {}).get('steps') or []:
        if isinstance(s, dict) and re.search(r'forgejo-tag-state|git tag ', str(s.get('run') or '')):
            need('timeout-minutes' not in s,
                 f'the tag-mint step in {jn} {s.get("name")!r} wears a step timeout — plain work carries no step bound (C17-A3: step-3 lives only on the output-free diag/leg-guard roster)')
need(got3 == NINE_LOCAL, f'step-3 set {sorted(got3)} != the five local diag/leg-guard steps {sorted(NINE_LOCAL)}')
PY
  then
    return 1
  fi
  ok "t19: the timeout grid on this lane — job timeouts exactly {detect-changes 10, build-release 30, build-pr 30, lane-complete 10} (the C26 fold changes no job count), step-level 3 lands on exactly the 3 diag + 2 leg-guard steps, and the C26 nmap-ledger and tag-mint steps wear no step bound (pattern-detected, C17-A3) [C17 AC4; C18 grid-only; C26 re-aim]"
}

run_leg x4 leg_x4
run_leg x5 leg_x5
run_leg g1 leg_g1
run_leg t18 leg_t18
run_leg t19 leg_t19
run_leg t20 leg_t20
run_leg t21 leg_t21
run_leg t22 leg_t22
run_leg t23 leg_t23
run_leg t24 leg_t24

if [ "$FAILED" -eq 0 ]; then
  printf 'PASS: forgejo-build-containers checks (%d ok)\n' "$checks"
else
  printf 'FAIL: forgejo-build-containers checks (%d ok, %d failed)\n' "$checks" "$FAILED"
  exit 1
fi
