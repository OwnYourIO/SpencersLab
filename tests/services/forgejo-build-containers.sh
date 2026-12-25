#!/usr/bin/env bash
# Offline contract suite for the cf-6 Forgejo container-build pipeline: the
# static invariants of .forgejo/workflows/build-containers.yaml +
# scripts/forgejo-container-detect.sh, the archived GitHub fallback
# .github_old/workflows/docker-build.yaml (preserved by the 2026-12-09 GitHub
# Actions retirement, no longer schedulable), the repo-wide guard sweep over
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
# cf-159 C27 (D66 rulings 1/5, D69, D73 flip): DETECT CUTS TO THE LEDGER. The
# non-PR payload arms of scripts/forgejo-container-detect.sh become the shared
# helper's `changed` verb — per-object derive-latest over the
# containers/<name>/<20yy.M.N> ledger, empty lineage = first-fire include, the
# empty set answered by the helper's own sentinel announce; the
# marker/tip-only/full-set/before arms and every base= token DIE, the step
# loses the MARKER_SHA env and the resolver step dies with it. The
# all/dispatch/SELECT/PR arms byte-stay. Fold map (dying legs DELETED — their
# ids burn, the t-series never renumbers): DELETE d11 d13 d16 d17 d18 d19 d20
# d21 (subjects: the tip-only announce, the payload-range 128, base=marker,
# marker==sha, the marker-empty parity, the garbage-marker 128, the call
# marker arm, the no-marker tip-only — C27's ruling on the standing d21
# admitted red is that its subject dies with the marker, so it leaves by
# deletion and its id burns); DELETE t17 (the resolver exec battery dies with
# its subject). RE-AIM d1 d2 d4 d5 d9 d10 d12 d22 d24 to ledger semantics
# (fixtures mint real ledger tags), RE-KEY t13 (five accessors byte-exact —
# the MARKER_SHA accessor dies), t14 (the ledger-verified info line replaces
# the marker-verified one; no MARKER_SHA in the echo), t15 (dead vocabulary:
# MARKER_SHA, base= tokens and marker words may not survive in the DETECT
# SCRIPT — script-wide sweep + the helper-delegation pin),
# t16 (the shared-marker fence INVERTS: build-containers.yaml must now carry
# ZERO ci/last-built reads AND zero marker-era vocabulary file-wide — the
# coder lane's w12 twin joined this leg — the exact survivor list lives in
# plan AC1 and forgejo-main-sync.sh). NEW legs: t25 (the detect env's five accessors
# byte-exact plus the dead-vocabulary sweep on the shipped step), t26
# (ledger scenarios through the SHIPPED detector on a seeded scratch
# ledger: per-object base, lag re-cover, first-fire include, rollover base,
# the unreadable entry dying LOUD), t27 (this lane's AC4 sim half:
# touched/untouched/first-fire answer one set and the clean tree answers the
# sentinel, executed end to end on a staged repo). The x3/x5 doc legs re-aim
# to the ledger sentences and are DESIGNED-RED until dev's docs land (pairing
# law D77: dev owns SKILL.md + overview.md + AGENTS regeneration) — but
# both measure GREEN on the pre-fold tree too (their wording disjuncts admit
# the old doc sentences; they stay VERIFY legs). MEASURED designed-red at
# hand-off (per-leg runs on the pre-fold tree; the full suite fail-fasts at
# t13): t13 t14 t15 t16 d24 t25 t26 t27 — 45 ok + these 8 red on the 53-leg
# roster; every leg passes on the C27 reference tree (MEASURED: 53 ok; the
# landing proof rides the dev hand-back re-run).
# cf-159 C27 r1 REPAIR fold (minor 2): NEW leg d25 executes SELECT=all on a
# pull_request fire. The all arm is tested ahead of the event arms, so on the
# dev-landed tree a PR fire with that input answers the FULL container set and
# the header's "the pull_request arm stays select-blind" sentence is false —
# one PR would build every container. DESIGNED-RED on c03728790, GREEN on
# either sanctioned repair (the all arm gated on the event, answering the
# merge-base range byte-identically to a blank SELECT, or the combination
# refused with a loud die and no JSON) — both shapes measured on mutated
# copies. MEASURED roster: 54 legs (53 + d25); the `d` subset is 16 legs
# (15 ok + d25 at this tree), the full set 53 ok + d25.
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
#   bash tests/services/forgejo-build-containers.sh t16 t26 d24  # per-leg
# 2026-12-09 fleet era (owner ruling, mirror-push parity): the push
# destinations became DATA. A toJSON(vars)+toJSON(secrets) filter step (the
# push-mirrors.yaml byte-shape) selects the PUSH_CONTAINER_<NAME>_* family
# into a 0600 pairs file and scripts/container-push-fleet.sh owns resolve
# (enumeration + collect-all validation), belt (the per-destination
# collision walk) and push (attempt-ALL aggregate). The static-era legs
# follow the subject, not the id: t7 pins the ABSENCE of any credential
# step-env on the release job (every destination token rides the pairs
# file, zero run-body interpolation); t8 pins the trio ASSEMBLED PER FLEET
# BASE (workflow build args + script push) under the strengthened
# fleet-blind law (no base literal survives in the script at all); t11
# reads the belt laws from the script (same 50/404/fatal/token-dance
# tolerance set, defaults basic/login); r2 orders the verbs
# resolve<belt<push<mint and bars belt reads in the push verb; r3 carries
# the ordering law on the delivered order (the filter sorts keys, resolve
# iterates jq keys, so legs run alphabetical by NAME) and extends the
# || true ban to the fleet lines. Leg t28 executes the enumerator against
# fixture pairs files (zero-names RED / forge-only green / one / many /
# disabled / bare-true / half-config matrix / all-disabled / malformed /
# leak checks). FLEET LAW (owner ruling 2026-12-10): the enumeration IS
# the config — zero names is LOUD RED, never a synthesized built-in pair;
# the 2026-12-09 BUILT-IN ghcr+forge fallback and its PUSH_TOKEN_GH
# channel are retired by that ruling.
# 2026-12-11 rerun-credit law (run 1019, post-#241 fan): the matrix rows
# freeze at a run's first attempt while detect re-resolves the changed set on
# every rerun, and a cell that succeeded earlier has minted its ledger tag at
# the event sha — its name is legitimately gone from the fresh set and nmap.
# The stale cell no-ops green with an announce at belt/build/mint; the
# die-LOUD entry guard stays for its shapes (a name still IN the fresh set
# with an unreadable or ahead-of-clock ledger, and an unconfirmed membership).
# Leg t29 executes all five shapes over the shipped chain, first-fire N=1
# cell-side included (the D69 seed already runs at t21-A/t26; this pairs it
# through the belt and the trio).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

WF="${BUILD_CONTAINERS_WF:-.forgejo/workflows/build-containers.yaml}"
STATE="$PWD/scripts/forgejo-tag-state.sh"
HELP="scripts/forgejo-container-detect.sh"
GHB=".github_old/workflows/docker-build.yaml"
HELP_ABS="$PWD/$HELP"

checks=0
FAILED=0

TMP=$(mktemp -d /tmp/opencode/forgejo-build-containers-test.XXXXXX) || { echo 'harness: mktemp failed' >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
group_t() { for i in 1 2 3 4 5 5b 6 7 8 9 10 11 12 13 14 15 16 18 19 20 21 22 23 24 25 26 27 28 29 30 31; do WANT["t$i"]=1; done; }
group_d() { for i in 1 2 3 4 5 6 8 9 10 12 14 15 22 23 24 25; do WANT["d$i"]=1; done; }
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
      d11|d13|d16|d17|d18|d19|d20|d21) printf 'FAIL: %s is RETIRED at cf-159 C27 — its subject died with the marker (the tip-only announce, the payload-range 128, base=marker, marker==sha, the marker-empty parity, the garbage-marker 128, the call marker arm, the no-marker tip-only); the id stays retired, never renumbered. Ledger-era replacements: t25-t27 and the re-aimed d-series.\n' "$lc" >&2; exit 2 ;;
      t17) printf 'FAIL: t17 is RETIRED at cf-159 C27 — the resolver exec battery died with its subject (the resolver step is deleted at the detect cutover); the id stays retired, never renumbered.\n' "$lc" >&2; exit 2 ;;
      t5b|t3[0-9]|t2[0-9]|t1[0-9]|t[1-9]|d2[0-5]|d1[0-9]|d[1-9]|x[1-5]|r[1-5]|g1) WANT["$lc"]=1 ;;
      *) printf 'FAIL: unknown check id %s (expected t1..t31 + t5b minus retired t17, d1..d25 minus retired d7/d11/d13/d16-d21, x1..x5, r1..r5, g1, or groups t d x r g c02)\n' "$a" >&2; exit 2 ;;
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
# The dev-branch scan is scoped to the on: block, not the whole file: this pin
# is about the TRIGGER shape (D7 dropped a dev leg from branches:), while the
# file's prose names the dev role and that word legitimately — the ROLE
# vocabulary header and the dev-role collapse announce both do, and a whole-file
# scan reddens them for no reason. A branches list naming dev inside on: still
# lands in range.
wf_lines = open(path).read().splitlines()
start_on = next((i for i, l in enumerate(wf_lines) if re.match(r'^on:\s*$', l)), None)
need(start_on is not None, 'no top-level on: block to scope the dev-branch scan to')
end_on = next((i for i in range(start_on + 1, len(wf_lines)) if re.match(r'^[A-Za-z_]', wf_lines[i])), len(wf_lines))
for i, line in enumerate(wf_lines[start_on:end_on], start_on + 1):
    if 'branches' in line and re.search(r'\bdev\b', line):
        need(False, f'line {i} carries a branches trigger naming dev: {line.strip()!r} (D7 drops the dev leg)')
PY
  then
    return 1
  fi
  ok "t2: on: is exactly PR-on-main with containers/** paths + the string dispatch input + workflow_call — no push arm, and no dev leg in any branches list (the scan covers the on: block only: the pin is the trigger shape, not the prose) (C15 re-aim; the merge-base PR posture and rebuild hatch byte-frozen) [C01 AC2; round-5 C15]"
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
# All four jobs carry GENERIC container-worded display rows (the family
# display law, owner ruling 2026-12-06): the matrix cells render "<name>
# (<container>)" with the runner appending the matrix value per cell, so the
# D52 sentinel reads "release containers (none)"/"build PR containers
# (none)"; the two non-matrix jobs render their name exactly.
DISPLAY = {'detect-changes': 'detect containers', 'build-release': 'release containers',
           'build-pr': 'build PR containers', 'lane-complete': 'containers lane complete'}
for jn_dsp, want_name in DISPLAY.items():
    got_name = (jobs.get(jn_dsp) or {}).get('name')
    need(got_name == want_name,
         f"{jn_dsp}.name is {got_name!r}, expected the container-worded display row {want_name!r} (owner ruling 2026-12-06: every lane carries lane-worded expansion display rows — the containers lane says CONTAINERS, not images)")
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
    need(jname == DISPLAY[name],
         f"{name}.name is {jname!r}, expected the generic display name {DISPLAY[name]!r} (the runner appends the matrix value to the name per cell — the observed Forgejo rendering, the 'push none (none)' report: interpolating matrix.container here duplicates the value on real cells and renders 'release none (none)' on the D52 sentinel; the generic name reads '<name> (none)' as the nothing-to-run pass)")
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
  ok "t5: job set is the EXACT C02 trio + lane-complete; every job guard is the role-only byte (the run-5 '[]' short-circuit is FATAL per D52); both build jobs need the detect, matrix fromJSON with fail-fast false, and all FOUR jobs carry the container-worded display rows (owner ruling 2026-12-06 — the runner appends the matrix value per cell, so 'release containers (none)'/'build PR containers (none)' ARE the nothing-to-run reads, and detect/lane render 'detect containers'/'containers lane complete') [C02 AC2; C16 AC1/AC2; run -5 both-trees form]"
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
        ('build-release', RELEASE_STEP_IF, 7, 'changed-containers', 'build-release leg'),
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
    need(raw.count(s) == 0, f'{s!r} occurs {raw.count(s)} time(s), expected zero (no docker/* actions or gha-cache strings, D8)')
runs = '\n'.join(str(st.get('run', '')) for job in jobs.values()
                 for st in (job or {}).get('steps', []) if isinstance(st, dict) and 'run' in st)
# AD-485 C04: the release lane builds with `docker buildx build` (registry
# --cache-to); the PR lane stays plain `docker build -t`. Both spellings are
# the same BuildKit builder — the pin is which lane wears which spelling.
need('docker buildx build' in runs, 'no `docker buildx build` in any run step (AD-485 C04: the release lane)')
need('docker build -t' in runs, 'no plain `docker build -t` in any run step (AD-485 C04: the PR lane stays plain)')
need('docker push' in runs, 'no plain `docker push` in any run step')
PY
  then
    return 1
  fi
  ok "t6: uses is checkout@v7 only; no docker/* actions or gha-cache strings; release `docker buildx build` + PR plain `docker build -t` present [C01 AC8; AD-485 C04]"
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
need(ghcr == 0,
     f'secrets.PUSH_TOKEN_GH occurs {ghcr} times file-wide, expected ZERO — the built-in fleet channel died with the built-in fleet (owner ruling 2026-12-10: the enumeration is the config; the secret itself is deleted)')
# R-A (2026-11-22) retired this name fleet-wide: the instance carries no
# GHCR_PUSH_PAT, so a mention anywhere — the credential prose included —
# would have the file teaching a secret that does not exist.
need(raw.count('GHCR_PUSH_PAT') == 0,
     f'GHCR_PUSH_PAT occurs {raw.count("GHCR_PUSH_PAT")} time(s) file-wide, comments included, expected zero (a retired credential name — the file must not teach a secret that does not exist)')
need(forge == 1,
     f'secrets.FORGE_PUSH_TOKEN occurs {forge} times file-wide, expected exactly once — the build-pr fallback login only, behind the fleet pair identity (the release job drives the enumerated fleet, whose tokens ride the pairs file, never a step binding; owner ruling 2026-12-10)')


def step_env_refs(job):
    """(count_of_push_pat_env_refs, set_of_env_keys_binding_them) for a job."""
    n, keys = 0, set()
    for s in (jobs.get(job) or {}).get('steps') or []:
        if not isinstance(s, dict):
            continue
        for k, v in (s.get('env') or {}).items():
            cnt = hits(str(v), 'PUSH_TOKEN_GH') + hits(str(v), 'FORGE_PUSH_TOKEN')
            if cnt:
                n += cnt
                keys.add(k)
    return n, keys


# Fleet era, enumeration-only (owner rulings 2026-12-09/10): the release
# job's logins live in the fleet script and EVERY credential reaches it
# through the pairs file — no step env of the job binds any PAT. The
# containment is stricter than the retired BUILTIN_* channel the 2026-12-09
# era carried: zero secret interpolation reaches any run body (values never
# enter argv) and no step env names a credential at all.
rel_n, rel_keys = step_env_refs('build-release')
need(rel_n == 0 and not rel_keys,
     f'build-release binds push PATs on {rel_n} env key(s) {sorted(rel_keys)}, expected ZERO (enumeration-only fleet: every destination reads its PUSH_CONTAINER_<NAME>_TOKEN from the pairs file, never a step env)')
belt_steps = [s for s in (jobs.get('build-release') or {}).get('steps') or []
              if isinstance(s, dict) and 'container-push-fleet.sh belt' in str(s.get('run') or '')]
need(len(belt_steps) == 1,
     f'{len(belt_steps)} steps call container-push-fleet.sh belt, expected exactly one (the login carrier reads the pairs file only)')
for s in belt_steps:
    need(not [k for k in (s.get('env') or {}) if 'TOKEN' in k.upper() or 'BUILTIN' in k.upper()],
         'the belt step binds a credential-shaped env key — the built-in channel class is retired (owner ruling 2026-12-10); the belt reads tokens from the pairs file inside the script')
need(hits(runs_of('build-release'), 'secrets.') == 0,
     'a secrets.* interpolation sits in a build-release run body — the fleet script reads credentials from the pairs file only; interpolation into a body (argv/stdin literal) is retired')
pr_text = runs_of('build-pr')
need(hits(pr_text, 'FORGE_PUSH_TOKEN') == 1,
     f'build-pr carries {hits(pr_text, "FORGE_PUSH_TOKEN")} forge-PAT references, expected exactly one — the fallback behind the pair identity (the PR leg stays inline: one destination, no fleet)')
need(hits(pr_text, 'PUSH_CONTAINER_FORGE_TOKEN') == 1,
     f'build-pr carries {hits(pr_text, "PUSH_CONTAINER_FORGE_TOKEN")} pair-token references, expected exactly one — the fleet forge identity the PR login leads with (owner ruling 2026-12-10: the enumeration IS the config)')
outside = sum(step_env_refs(j)[0] for j in jobs if j not in ('build-release', 'build-pr'))
need(outside == 0, f'{outside} push-PAT reference(s) bound in env of jobs other than build-release/build-pr (AC4 containment)')
# build-pr is the inline era's survivor: pair-first plumbing — the fallback
# feeds the variable the single stdin docker login reads, never a second login.
need('printf \'%s\' "$forge_token" | docker login' in pr_text,
     'the build-pr login is not the single pair-first stdin login (the printf %s "$forge_token" | docker login shape)')
need(pr_text.count('docker login') == 1,
     f'build-pr carries {pr_text.count("docker login")} docker login statements, expected exactly one (pair-first with fallback, never a second login)')
# The script side of the never-echo law: the login pipes the credential on
# stdin (no -p argv leak).
fleet_script = open('scripts/container-push-fleet.sh').read()
need('--password-stdin' in fleet_script and not re.search(r'docker login [^\n]*[ ]-p\b', fleet_script),
     'the fleet script does not pipe its docker login credential on stdin (mirror-push scrub law: values are piped, never argv)')
for tok in ('GITHUB_TOKEN', 'FORGEJO_TOKEN'):
    need(tok not in raw,
         f'the automatic per-run token {tok} is referenced; registry pushes are source-closed for it (the job-token permission check is a TODO upstream) — the human-minted FORGE_PUSH_TOKEN is the only forge credential')
PY
  then
    return 1
  fi
  ok "t7: PUSH_TOKEN_GH zero file-wide (the built-in channel retired, owner ruling 2026-12-10), GHCR_PUSH_PAT nowhere; FORGE_PUSH_TOKEN exactly once file-wide — the build-pr fallback behind the fleet pair identity — and secrets.PUSH_CONTAINER_FORGE_TOKEN exactly once in build-pr (the PR leg leads with the fleet forge identity, owner ruling 2026-12-10); the release job binds ZERO credential env keys (every fleet token rides the pairs file); zero run-body secret interpolation in build-release; script pipes credentials on stdin; automatic tokens absent [C02 AC4, 2026-12-10 enumeration-only re-aim]"
}

leg_t8() {
  [ -f "$WF" ] || { printf 'FAIL: t8: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
fleet = open('scripts/container-push-fleet.sh').read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t8: {msg}', file=sys.stderr)
        sys.exit(1)


def runs_of(job):
    return '\n'.join(str(s.get('run', '')) for s in ((jobs.get(job) or {}).get('steps') or [])
                     if isinstance(s, dict) and 'run' in s)


# C02 AC5, fleet re-aim (owner rulings 2026-12-09/10): the release tag arms
# are the trio ASSEMBLED PER DESTINATION — the workflow composes image refs
# from the fleet file's `.base` values, and the script's push verb replays
# the same trio for every enabled destination. The per-side static-prefix
# and push-chain-attribution machinery (ghcr.io/ownyourio + curatedforest
# literals in the workflow body) died with the fleet, and the enumeration-
# only ruling retired the last base literals: the script is base-blind. What
# survives at workflow level is the trio vocabulary, the ledger-N law and
# the verbs.
rel = runs_of('build-release')
need(rel, 'no build-release job with run steps — the release tag arms are unpinnable (C02 splits build-and-push into build-release + build-pr)')
need('latest' in rel, 'build-release never tags latest (D4: main builds repoint :latest on every destination)')
need(re.search(r'\bmain\b', rel), 'build-release never tags main (D4/OQ-6: :main mirrors to every destination)')
need('%y.%m' not in rel, 'build-release still computes a calendar month (a `%y.%m` byte survives) — the registry month derives from the nmap ledger entry (lossless 20yy reformat, C26-D3); a clock read here re-opens the midnight-straddle split-month class the one-date law closed')
need('next-n' not in rel,
      'build-release still runs `next-n` — the registry-derived calendar N died at C26 (D66 ruling 3, C26-D5): N derives from the containers/<name>/* ledger and arrives via needs.detect-changes.outputs.nmap')
need('nmap' in rel.lower(),
      'no build-release statement reads the nmap output — the per-cell calendar N is ledger-derived and shallow-checkout build jobs cannot read the ledger (C26-D1: the t12 wall is exactly why the detect job resolves it once)')
need('forgejo-tag-state' in rel,
      'build-release never calls the tag-state helper — the containers lane mints its own immutable containers/<name>/<20yy.M.N> tag through the ONE helper (D68 extraction law, D70 mint posture)')
need('curatedforest' in rel,
      'no curatedforest reference in build-release — the inline-cache probe names the instance-registry destination (lowercase owner segment, RD6)')
# The fleet trio, static shape: calendar/latest/main composed from the
# destination base, the bases walked from the fleet file (a destination
# added by instance config is tagged by construction — the six-tag mirror
# is the two-destination case of this loop).
need('$base/$CELL:$month.$n' in rel,
     'the release build args do not assemble the calendar trio member from the destination base — the fleet trio law (a bare tag with no image reference is not a push target, OQ-6)')
need('-t "$base/$CELL:latest"' in rel and '-t "$base/$CELL:main"' in rel,
     'the release build args do not assemble the rolling pair from the destination base — a destination the trio never reaches is a destination that never receives :latest/:main (the superseded RD9 forge arm pushed a subset; per-destination assembly is what makes the omission unexpressible)')
need("jq -r '.[].base'" in rel,
     'the release build args do not walk the fleet file bases — the trio must be assembled per destination by construction (a statically listed destination is the pre-fleet shape the 2026-12-09 ruling retired)')
for verb in ('resolve', 'belt', 'push'):
    need(f'container-push-fleet.sh {verb}' in rel,
         f'the release leg never drives the fleet {verb} verb — the fan-out lives in the script (mirror-push D18/cf-139 R6), the workflow carries only the verb calls')
need('PUSH_CONTAINER_FREE_FILE' in rel and 'jq' in rel,
     'the release leg does not union the per-destination free-N map the belt step wrote — D69 belt-then-union-max must see every destination before the first push')
# Script side: the FLEET-BLIND law, enumeration-only (owner ruling
# 2026-12-10): the script synthesizes NOTHING — no destination base literal
# survives in it; the forge base derives from the runner URL via the
# keyword, and a push iterates the fleet file the owner's vars define.
need('ghcr.io/ownyourio' not in fleet and 'OwnYourIO' not in fleet,
     "a built-in destination base survives in the fleet script — the zero-config pair is retired (owner ruling 2026-12-10: the enumeration IS the config); the script may not carry any registry base of its own")
need('/curatedforest' in fleet,
     'the fleet script derives no forge base from the runner server URL with the lowercase curatedforest namespace (OQ-6/RD6; mirror two-form law — the keyword resolves, the literal never ships)')
need(re.search(r'\$base/\$CELL:\$month\.\$n', fleet),
     'the script push verb composes no calendar trio member — the belt, build and push must all read the same pair (t22 executes this trio; this is its static twin)')
need(re.search(r'\$base/\$CELL:latest', fleet) and re.search(r'\$base/\$CELL:main', fleet),
     'the script push verb composes no rolling pair per destination — a destination receiving only the calendar tag silently loses the rolling mirror (AC5)')
need('docker push' in fleet, 'the fleet script never pushes — the release leg dead-ends at the build')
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
  ok "t8: build-release assembles the calendar+latest+main trio per destination from the fleet bases (build args + script push), reads the ledger N from nmap and mints via the shared helper; the fleet script is BASE-BLIND (no destination literal survives — owner ruling 2026-12-10) with the forge keyword deriving <host>/curatedforest from the runner URL; build-pr is a forge-only pr- tag with sanitize+short-sha, no ghcr/rolling token and NO mint verb [C02 AC5; C26-D1/D4; 2026-12-10 enumeration-only]"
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
fleet = open('scripts/container-push-fleet.sh').read()
# The fleet era (owner ruling 2026-12-09) moved the belt from two per-side
# inline step bodies into the ONE fleet script (the belt verb walks every
# enabled destination). The laws are unchanged; their subject moved, so the
# walk/tolerance/token statements are read from the script and the
# dead-vocabulary bans sweep workflow run bodies AND the script together.
steps_txt = [str(s.get('run', '')) for s in ((jobs.get('build-release') or {}).get('steps') or [])
             if isinstance(s, dict) and 'run' in s]


def need(cond, msg):
    if not cond:
        print(f'FAIL: t11: {msg}', file=sys.stderr)
        sys.exit(1)


joined_all = '\n'.join(steps_txt) + '\n' + fleet
for tok, why in (
        ('tags/list',
         'a tags/list read survives in the lane — the registry tag list WAS the union-max source; D66 ruling 3 makes the registries checked, not read (C26-D2)'),
        ('next-n',
         'next-n survives in the lane — the verb and every call site died at C26 (C26-D5, dead-vocabulary law)')):
    need(tok not in joined_all, why)
need(not re.search(r'(?m)^\s*n_(ghcr|forge)\s*=', joined_all),
     'an n_ghcr/n_forge per-side counter survives the fold — the union-max vocabulary died with the shared counter (D69): the single N is the nmap entry, which the belt may only advance')


def statements(text):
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


# The surviving belt reads: the manifest HEAD and the bearer token fetch,
# both in the script. Both capture the HTTP code; neither may carry a
# fail-flag — the terminal 404 must arrive as an answer, not a transport
# abort (major-2 law, unchanged).
reads = [s for s in statements(fleet)
         if 'curl' in s and ('manifests/' in s or '/token' in s)]
need(len(reads) >= 2, f'only {len(reads)} belt reads found in the fleet script (token + manifests walk expected)')
for c in reads:
    bad = fail_flag(c)
    need(bad is None, f'the belt read {c.strip()!r} carries {bad} — absence must arrive as an HTTP status, never a transport abort')
    need('%{http_code}' in c, f'the belt read {c.strip()!r} does not capture the HTTP code — the 404 that ends the walk must be observable')

# The bearer-class token dance survives host-derived (an enumerated leg
# with AUTH=bearer gets its token URL composed from the registry host —
# per-host by construction for any bearer registry; the parser never
# hardcodes a token URL).
need('https://$host/token' in fleet,
     'the bearer token URL is not derived from the destination host — the token endpoint must compose from the REGISTRY (the pre-fleet https://ghcr.io/token literal was the same answer for its bearer registry; per-host is the general law)')
need('401|403|404' in fleet,
     'the token-side 401/403/404 tolerance is gone — a never-pushed image answers DENIED on the token endpoint and that side must fall through un-walked, while any other code stays fatal')
need('unexpected HTTP' in fleet,
     'an unexpected token-endpoint code no longer dies — a credential or visibility problem must fail loud, never fall through as no-walkable-line')
token_fetch_i = fleet.index('/token')
empty_guard = re.search(r'\[ -n "\$btok" \] \|\| die', fleet)
need(empty_guard and empty_guard.start() > token_fetch_i,
     'the bearer empty-token fail-loud guard died — a 200 with no token makes every belt read answer 401, the tolerated code, publishing at the ledger N with a belt that silently never walks (run-0 shape)')

# The walk: 404-expectation, bounded 50, unexpected code fatal — and the
# walk shares the belt body with the token fetch (a per-step shell passes no
# locals: within the script, belt() must hold token fetch AND walk).
belt_body = fleet[fleet.index('belt() {'):fleet.index('push() {')]
need('404' in belt_body and re.search(r'\b50\b', belt_body) and 'die' in belt_body,
     'the belt walk lost a law: the 404-expectation, the bounded (50) advance and the fatal unexpected code must all stay in the walk (C26-D2)')
need('/token' in belt_body and 'while' in belt_body,
     'the manifest walk and the token fetch no longer share one body — the bearer would be lost between them and the walk would read anonymously, answering the tolerated 401 forever')
# Enumeration-only defaults (owner ruling 2026-12-10 retired the built-in
# pair): the AUTH/USER defaults machinery stays for enumerated legs —
# default auth basic (the instance registry answers -u user:token HEADs
# directly, the cf-6 login fact) and default user login; a bearer leg is
# config, chosen per destination via AUTH=bearer.
need(re.search(r'auth="\$\{AUTH\[\$name\]:-basic\}"', fleet),
     'the enumerated default auth=basic is gone — every destination without an explicit _AUTH must walk the calendar line with the PAT pair (the cf-6 login fact)')
need(re.search(r'user="\$\{USR\[\$name\]:-login\}"', fleet),
     'the enumerated default user=login is gone — the identity-from-the-password fact says -u is cosmetic, but the default must stay so a leg never docker-logins with an empty user')
PY
  then
    return 1
  fi
  ok "t11: the belt laws live in the fleet script — no tags/list/next-n/union-max vocabulary anywhere in the lane; token + manifest reads capture the HTTP code, carry no fail-flag; the walk keeps 404-expectation, bound 50 and fatal unexpected codes; the host-derived token URL, its 401/403/404 tolerance and empty-token guard stand; enumerated defaults auth=basic user=login (the built-in pair's auth shapes retired, owner ruling 2026-12-10) [C02 AC5; C26-D2; 2026-12-10 enumeration-only]"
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
# The key set stays pinned AS a set: a key that goes missing reaches the script
# unset rather than empty. It is EXPLORE section 2's six minus run -5's
# MARKER_SHA (whose accessor DIED at C27 with the marker — a surviving key would
# mean a resurrected marker read; t25 sweeps the dead vocabulary), plus the ROLE
# the dev-role collapse reads (owner ruling 2026-12-05): five payload accessors
# and one instance variable, no head_ref, no commits[]. C07 (D21)
# unifies the dispatch-list carrier: the MANUAL_* env name is retired, the
# select reaches the detector as SELECT, and the dual-read pair (inputs.select
# called form + forgejo.event.inputs.select dispatch accessor) must appear
# at the detect site (env value or body-local RAW capture — the D22 half
# D29(d) keeps). A typo'd accessor resolves empty at runtime; pre-A5 that
# fell into the tip-only fallback as a green run — the textual pin is the
# only offline tooth.
EXPECTED = {
    'EVENT_NAME': '${{ forgejo.event_name }}',
    'EVENT_BEFORE': '${{ forgejo.event.before }}',
    'SHA': '${{ forgejo.sha }}',
    'BASE_SHA': '${{ forgejo.event.pull_request.base.sha }}',
    'HEAD_SHA': '${{ forgejo.event.pull_request.head.sha }}',
    'ROLE': '${{ vars.ROLE }}',
}
env = detect_steps[0].get('env')
need(isinstance(env, dict), 'the detect step has no env: mapping')
need(set(EXPECTED) <= set(env),
     f'env keys are {sorted(env)}, missing one of the fixed six {sorted(EXPECTED)} (a dropped key would reach the script unset rather than empty)')
need(set(env) == set(EXPECTED),
     f'the detect env carries the extra keys {sorted(set(env) - set(EXPECTED))} — C27 retired MARKER_SHA and the only key that joined since is ROLE (owner ruling 2026-12-05); nothing else joins the set without a re-pin of this leg')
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
  ok "t13: the six detect-step env: keys are byte-exact and EXACTLY six — five payload accessors plus the ROLE the dev-role collapse reads (the sixth MARKER_SHA accessor died with the marker at C27), and a key that goes missing reaches the script unset rather than empty, so the key set is pinned as a set [run -2 C01, invariant 7; C27; owner ruling 2026-12-05]"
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
  # C27: MARKER_SHA is gone from the base env — the accessor left the step
  # body with the resolver, and a stale pass-in would mask a resurrected read.
  # The shipped scenarios then
  # execute as the marker-MISSING bootstrap shapes (the guard must treat them
  # byte-exactly as before, AC2), and every scenario overrides the full pair it
  # cares about via "$@" so no shape can depend on an ambient value.
  if out=$( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME= EVENT_BEFORE= SHA= \
      BASE_SHA= HEAD_SHA= ${SWEEP:-} "$@" bash step.sh 2>/dev/null ); then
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

# t14_step_ledger <sdir> <label> <info> <VAR=val>... — C27's re-key of
# t14_step_marker: the verified-empty info line now comes from the LEDGER
# (every object at its derived base), not from a marker endpoint. Same
# staging, same laws: exit 0, the verdict line, no ::warning::, no
# ::notice::, and the stable info token present.
t14_step_ledger() {
  local sdir="$1" label="$2" mode="$3"
  shift 3
  local out rc
  [ "$mode" = info ] || { printf 'FAIL: t14: t14_step_ledger only knows the info mode (harness fault)\n' >&2; return 1; }
  if out=$( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME= EVENT_BEFORE= SHA= \
      BASE_SHA= HEAD_SHA= ${SWEEP:-} "$@" bash step.sh 2>/dev/null ); then
    rc=0
  else
    rc=$?
  fi
  [ "$rc" -eq 0 ] || { printf 'FAIL: t14: the detect step exited %d in the %s ledger scenario — the ledger-set arms must stay executable offline\n' "$rc" "$label" >&2; return 1; }
  case "$out" in
    *'changed containers:'*) ;;
    *) printf 'FAIL: t14: the %s ledger scenario printed no "changed containers:" verdict line\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *'::warning::'*) printf 'FAIL: t14: the %s scenario WARNED — a ledger-verified empty set is the GOOD case: an info line, never an anomaly annotation (the C27 re-key of the verified-empty law)\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *'::notice::'*) printf 'FAIL: t14: the %s scenario emitted a ::notice:: — the info line stays a plain echo on this runner (v13.2.0 does not interpret it)\n' "$label" >&2; return 1 ;;
  esac
  case "$out" in
    *'verified empty'*) ;;
    *) printf 'FAIL: t14: the %s scenario carries no verified-empty info line on stdout — the ledger-empty exit must announce itself as informational, not fall silent (OQ-3 token "verified empty", re-keyed to the ledger by C27; dev re-pins the exact sentence, the posture is law)\n' "$label" >&2; return 1 ;;
  esac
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
      BASE_SHA= HEAD_SHA= ${SWEEP:-} "$@" bash step.sh 2>/dev/null ); then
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
# Predecessor parity: the docker-build.yaml fallback (archived under
# .github_old/workflows/ by the 2026-12-09 GitHub Actions retirement) echoes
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
for tok in ('EVENT_NAME', 'EVENT_BEFORE', 'SHA', 'BASE_SHA', 'HEAD_SHA'):
    need(re.search(r'\b' + tok + r'\b', joined),
         f'the echo never names {tok} — legibility is set + event + the endpoint values the step '
         'holds (OQ-e/OQ-k ruling; C27 cuts the token list back to five — the marker endpoint is gone)')
need('MARKER_SHA' not in joined and 'marker' not in joined.lower(),
     'the verdict echo still names a marker — C27 retired the marker read and the echo lost its sixth '
     'token with it; a marker here is a resurrected read (AC1 exact-survivor law)')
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
  cp "$STATE" "$sdir/scripts/forgejo-tag-state.sh" \
    || { printf 'FAIL: t14: harness could not stage the shared tag-state helper (the C27 detector delegates its changed walk to it)\n' >&2; return 1; }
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
  # Commit d (README-only) keeps the C27 ledger scenarios their distinct
  # payload shapes (the calm-branch selector reads before/sha): the tip stays
  # the alpha-moving commit c, so a seed at tip makes the ledger-empty shapes
  # honest while the endpoints keep their warn/calm variety.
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
  # C27 re-keys the whole scenario set to the LEDGER law: the step runs at
  # the scratch repo's checked-out HEAD and the shipped detector answers the
  # per-object bases, so the payload endpoints no longer decide the answer —
  # they only pick the calm branch (dispatch, before==sha echo) from the
  # anomaly branch (a real range). Three phases: (1) the UNTAGGED ledger —
  # the D69 first-fire include makes every fire non-empty, so only the PR
  # arm (still the payload merge-base range, never minted from) can answer
  # empty and warn; (2) after a simulated green mint (alpha tagged at tip)
  # the ledger answers its sentinel — the real-range shape still WARNS
  # (C16 scope law survives, now ledger-fed) while the before==sha echo and
  # the workflow_call fan read the calm verified-empty info line; (3) a new
  # move over the seeded ledger answers non-empty again (the lag law).
  # The sentinel shapes ride the same runs (C16 AC5: an empty resolution
  # must reach the matrix as the '["none"]' cell, never a bare []).
  t14_step_warn "$sdir" 'first-fire include is never empty'   no  EVENT_NAME=push "EVENT_BEFORE=$S_A" "SHA=$S_C" || return 1
  t14_step_warn "$sdir" 'before-equals-sha push'              no  EVENT_NAME=push "EVENT_BEFORE=$S_B" "SHA=$S_B" || return 1
  t14_step_warn "$sdir" 'real empty PR range'                 yes EVENT_NAME=pull_request "BASE_SHA=$S_A" "HEAD_SHA=$S_B" "SHA=$S_B" || return 1
  t14_step_warn "$sdir" 'dispatch blank over the untagged ledger' no EVENT_NAME=workflow_dispatch SELECT= "SHA=$S_C" || return 1
  # The seed sits at the checked-out TIP (S_C — the commit that moved
  # alpha): the ledger answers against HEAD, so "green fan just minted
  # everything" means base == tip here, whatever the payload endpoints say.
  git -C "$sdir" tag "containers/alpha/2026.11.1" "$S_C" \
    || { printf 'FAIL: t14: harness could not seed the scratch ledger (the ledger-era scenarios need a base)\n' >&2; return 1; }
  t14_step_sentinel "$sdir" empty-cell silent EVENT_NAME=workflow_dispatch "SHA=$S_C" || return 1
  t14_step_sentinel "$sdir" empty-cell warn   EVENT_NAME=push "EVENT_BEFORE=$S_A" "SHA=$S_B" || return 1
  t14_step_ledger "$sdir" 'before-equals-sha echo' info EVENT_NAME=push "EVENT_BEFORE=$S_D" "SHA=$S_D" || return 1
  t14_step_ledger "$sdir" 'call fan verified empty' info EVENT_NAME=workflow_call EVENT_BEFORE= "SHA=$S_D" || return 1
  echo change >> "$sdir/containers/alpha/Dockerfile" \
    && git -C "$sdir" add -A && git -C "$sdir" commit -qm e \
    || { printf 'FAIL: t14: harness could not move alpha over the seeded ledger\n' >&2; return 1; }
  t14_step_sentinel "$sdir" real-cell silent EVENT_NAME=push "EVENT_BEFORE=$S_A" "SHA=$S_D" || return 1
  ok "t14: the detect step echoes changed containers: with the event and endpoint tokens, and the warning scope executes right on nine ledger-era shapes — the untagged ledger first-fire include never answers empty (push stays silent), the PR arm stays a real range and warns on its empty, the seeded ledger answers the sentinel cell (real range WARNS, the before==sha echo and the workflow_call fan read the calm verified-empty info line with no annotation), and a lagging object answers a real cell silent (executed through the shipped step body and detector over real git tags; job-log legibility only, no UI-chip claim) [run -2 C01, invariant 6; C16 AC5; C27 re-aim]"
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
# C27 dead vocabulary: the marker era is over on this script — no MARKER_SHA
# accessor, no marker-chain prose, no base= base-source tokens except the
# all-input announce that survives with its arm (the d24 blank clause and
# t25 re-check it executed). A resurrected marker read is the AC1 red.
blob = '\n'.join(lines)
for tok in ('MARKER_SHA', 'ci/last-built', 'base=marker', 'base=tip-only',
            'base=before', 'base=full-set', 'tip-only', 'marker'):
    need(tok not in blob,
         f'the dead marker vocabulary token {tok!r} survives in the detector — C27 cut detection to the per-object ledger and the marker words died with it (AC1 exact-survivor law: this script is NOT a survivor)')
need('forgejo-tag-state.sh' in blob and 'changed containers' in blob,
     'the detector no longer delegates the changed walk to the shared tag-state helper — the per-object derive-latest law has ONE home (D68); an inline re-derivation is the fork-the-law smell C27 forbids')
need(any('sentinel' in ln.lower() for ln in lines[:25]),
     'the script header doc never states the sentinel law (C16-6) — the empty-set answer contract (["none"] + the stderr announce, never bare []) must be readable where the stdout contract is documented')
PY
  then
    return 1
  fi
  ok "t15: set -eu stands and no git call in detect() carries || true, 2>/dev/null, a masking redirect or an if-git soft-pedal; the dead next-n vocabulary AND the whole marker vocabulary (MARKER_SHA, base= tokens, tip-only, ci/last-built) are banned script-wide; the changed walk delegates to the shared tag-state helper [run -2 C01, invariant 5; C26-D5; C27]"
}

# --- Run -5 marker pins (t16): the fence is ABSOLUTE after C28 ----------------
# t17 (the resolver exec battery) died with the resolver step; t16's reader
# clause flipped to a ban at C27. C28/D81 then deleted the LAST writer
# (main-sync's advance-marker job), so the post-retirement shape is zero: no
# workflow file reads or pushes the ref on an active line, and the marker-push
# carrier set — the set this leg used to pin at [main-sync.yaml] — is EMPTY.
# The dated retirement record in main-sync's header is comment-only and rides
# forgejo-build-charts.sh t38's census (the one sanctioned ci/last-built
# mention in the fleet).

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
need('id: marker' not in raw and 'resolve last-built marker' not in raw,
     'the marker resolver step survived the C27 cutover — the step is deleted, its output had no consumer past the detect env')
pushes = [ln.strip() for ln in raw.splitlines()
          if re.search(r'git\s+push', ln) and REF in ln and not ln.strip().startswith('#')]
need(not pushes,
     f'the file carries marker-push statements outside any job pin ({pushes[:2]!r}) — a hidden writer dodges the single-writer fence (C15 AC5)')
# C27 INVERTS this file's side of the fence: the detect cutover removed the
# last marker READ here, so the C14-era "resolver must name the ref" clause
# flips — a ci/last-built read surviving in build-containers.yaml would mean
# the cutover was rolled back half-way (the marker is dead vocabulary for
# this lane; the exact survivor list is plan AC1 and forgejo-main-sync.sh).
need(REF not in raw,
     f'the file still names {REF} — C27 cut this lane to the per-object tags ledger and the marker READ died; a surviving reference is a resurrected reader (AC1 exact-survivor list: containers is not a survivor)')

# C27 dead-vocabulary sweep over THIS workflow file (the coder lane's w12
# twin): the marker era must die in the file's PROSE too — a comment that
# still names MARKER_SHA or the marker chain teaches an operator to hunt a
# surface this lane no longer has. The code-level bans above catch a
# resurrected reader; this catches the eulogy that should have been a
# re-truth (the ledger story belongs in the header, not a marker gloss).
C27_DEAD = ('MARKER_SHA', 'steps.marker', 'ci/last-built', 'tip-only',
            'base=marker', 'base=before', 'base=full-set', 'marker')
low = raw.lower()
hits = sorted({tok for tok in C27_DEAD if tok.lower() in low})
need(not hits,
     f'the dead marker vocabulary {hits} survives in the workflow file — C27 cut this lane to the per-object containers/<name>/<20yy.M.N> ledger and the marker words died with it; re-truth the prose to the LEDGER story (AC1 census; the w12 twin on the coder lane)')
# C28/D81 post-retirement walk: the allow-set of named readers/writers is now
# EMPTY — the ref is dead state (the owner deletes it instance-side, D81) and
# no workflow file in either fleet dir reads or pushes it on an ACTIVE line.
# Comment lines may carry the dated retirement record (main-sync.yaml's header
# note — t38's census co-pins its count at one). This walk is the resurrection
# detector: re-growing a marker push reddens the carriers assertion, re-growing
# a reader reddens the readers one — the #56/C15 allow-set doctrine died with
# the last writer, so there is nothing left to allow.
writers = set()
readers = set()
fleet_dir = os.path.dirname(path)
roots = [fleet_dir, os.path.join(os.path.dirname(fleet_dir), '.github_old', 'workflows')]
for root in roots:
    for dirpath, _dn, filenames in os.walk(root):
        for name in sorted(filenames):
            if not name.endswith(('.yaml', '.yml')):
                continue
            for ln in open(os.path.join(dirpath, name)):
                if REF not in ln or ln.strip().startswith('#'):
                    continue
                (writers if re.search(r'git\s+push', ln) else readers).add(os.path.join(dirpath, name))
need(not writers,
     f'marker-push carriers are {sorted(writers)}, expected EMPTY — C28/D81 deleted the last writer (main-sync advance-marker); a re-grown marker push is the retired aggregate writer re-entering the fleet (this is the resurrection detector)')
need(not readers,
     f'marker reads on active lines are {sorted(readers)}, expected EMPTY — the per-object tags ledger is the only base now (D66/D67); an active-line read names a ref the owner is deleting (AC1 exact-survivor list is ZERO past C28)')
PY
  then
    return 1
  fi
  ok "t16: no advance job, zero marker pushes AND zero marker reads in this file, AND zero marker-era vocabulary in the whole file (the C27 cutover inverts the reader clause and the w12-twin prose sweep buries the words); the C28/D81 re-key makes the fence absolute fleet-wide: no .forgejo or .github_old workflow file reads or pushes refs/heads/ci/last-built on an active line — the marker-push CARRIER SET IS EMPTY (the last writer, main-sync's advance-marker, is deleted; re-growing a writer or reader reddens this leg), and the only sanctioned mention left is main-sync's dated comment record, co-pinned by build-charts t38's census [C15 §D history; C27 re-key; C28/D81 re-aim; AC1]"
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
fleet = open('scripts/container-push-fleet.sh').read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: r2: {msg}', file=sys.stderr)
        sys.exit(1)


# The C26 order law, fleet shape: resolve -> belt (every destination walked)
# -> build+push (fleet verb) -> mint. The walks and pushes now live in the
# script, so the law pins as (a) the VERB CALL order across the job's run
# steps, (b) the script's push verb contains no belt read — a push step that
# walked would walk after other destinations had already published — and
# (c) the mint closes the leg after the push call.
steps = [str(s.get('run', '')) for s in ((jobs.get('build-release') or {}).get('steps') or [])
         if isinstance(s, dict) and 'run' in s]
need(steps, 'no build-release job with run steps (C02 owns the dual-arm release job; C26 keeps the belt, kills the source)')


def first_step(needle):
    for i, t in enumerate(steps):
        if needle in t:
            return i
    return None


resolve_i = first_step('container-push-fleet.sh resolve')
belt_i = first_step('container-push-fleet.sh belt')
push_i = first_step('container-push-fleet.sh push')
mint_i = first_step('forgejo-tag-state')
need(resolve_i is not None and belt_i is not None and push_i is not None and mint_i is not None,
     f'fleet verb order unpinnable (resolve={resolve_i} belt={belt_i} push={push_i} mint={mint_i}) — the leg must drive resolve, belt, push and the mint closes it')
need(resolve_i < belt_i < push_i,
     'the fleet verbs are out of order — resolve writes the fleet file, belt walks every destination before the first push (the union-max reads the free-N map), push ships; a belt after a push is the r2 violation re-cast at verb level')
need(push_i < mint_i,
     'the tag mint precedes (or interleaves) the fleet push — mint-after-green-publish is the order law: a cell that did not finish publishing earns no ledger credit, and a tag under a half-push banks a version the registries do not all carry')
# The script's push verb never walks: belt reads (token, manifests) appear
# only above the push function; the push body reads its trio and ships.
push_body = fleet[fleet.index('push() {'):]
need('manifests/' not in push_body and '/token' not in push_body,
     'the script push verb performs a belt read — every walk must finish in the belt verb before the first push (the ledger N must be advanced past EVERY manifest every destination already holds)')
need('docker push' in push_body and 'while' in fleet[:fleet.index('push() {')],
     'no docker push in the fleet script, or no walk loop above it — the release arms must publish the trio and the belt must walk before that')
joined = '\n'.join(steps) + fleet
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
  ok "r2: the C26 order law at fleet level — resolve < belt < fleet push < tag mint across the run steps; the push verb performs no belt read; the ledger N arrives via nmap and the tags/list/next-n/union-max vocabulary stays banned [C02 AC5; RD8; C26-D2/D4; 2026-12-09 fleet]"
}

leg_r3() {
  [ -f "$WF" ] || { printf 'FAIL: r3: %s does not exist (run 0 shipped it)\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
raw = open(sys.argv[1]).read()
fleet = open('scripts/container-push-fleet.sh').read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: r3: {msg}', file=sys.stderr)
        sys.exit(1)


def statements(text):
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


# Fleet order in the enumeration-only era (owner ruling 2026-12-10 retired
# the built-in pair): the push iterates the FLEET ORDER, so the order law
# is a property of the fleet list, not of the push lines. The filter writes
# the pairs file sort_keys=True and resolve iterates jq keys (sorted), so
# legs run in alphabetical NAME order — the header's naming-is-ordering
# doctrine; the half-failure gap lands on the LAST-pushed name (with the
# lab's single FORGE destination the law is trivially satisfied, its text
# stays for every fleet of two or more). The push verb iterates the fleet
# file verbatim.
need(re.search(r'die "no destinations configured', fleet),
     'the zero-names RED died with the built-in fallback — an empty fleet must be LOUD configuration failure, never a synthesized destination set (owner ruling 2026-12-10)')
need(re.search(r"mode=builtin|names=\(ghcr forge\)", fleet) is None,
     'a built-in synthesis survived in the fleet script — the enumeration IS the config (owner ruling 2026-12-10); no code path may name destinations of its own')
need('json.dump(pairs, f, sort_keys=True)' in raw,
     'the container pairs filter does not sort keys — the delivered NAME order (alphabetical) IS the leg order; a hash-order leak makes the gap side non-deterministic (mirror emit law)')
need("jq -r 'keys[]'" in fleet,
     'resolve does not iterate the pairs keys sorted — enumeration order must equal the delivered (sorted) order, not JSON insertion order')
push_body = fleet[fleet.index('push() {'):]
need("jq -c '.[]' \"$fleet_file\"" in push_body,
     'the push verb does not iterate the fleet file in order — fleet order IS leg order; sorting or reversing here breaks the alphabetical delivered law')
# attempt-ALL then aggregate-red: a refused destination marks the run but
# the loop keeps walking; the aggregate exit carries the red to the mint
# gate (mint is a separate step that then never fires).
need('refused=1' in push_body and 'exit "$refused"' in push_body,
     'the push verb lost the attempt-ALL + aggregate-exit posture — one dead destination must not strand the others ship, and any refusal must still exit red (mirror posture: attempt everything, report, exit once)')

# R2 invariant 4 (C26 re-aim): a registry-arm failure must arrive loud —
# || true on a login/push/derivation/mint line turns a rejected push or a
# refused tag create into a green lie. The fleet verb calls join the loud
# roster (a swallowed fleet exit is the half-push banking-credit class);
# diag-only || true stays accepted.
loud = re.compile(r'docker login|docker push|\bcurl\b|forgejo-tag-state|container-push-fleet\.sh')
for jname, job in jobs.items():
    for s in statements('\n'.join(str(x.get('run', '')) for x in ((job or {}).get('steps') or [])
                                  if isinstance(x, dict))):
        if not s.startswith('#') and loud.search(s) and '|| true' in s:
            need(False, f'{jname}: a login/push/derivation/mint/fleet line swallows its failure with || true: {s!r} (R2 invariant 4 — a rejected push or refused mint must fail the step; D76: mint posture is die-LOUD)')
for s in statements(fleet):
    if not s.startswith('#') and loud.search(s) and '|| true' in s:
        need(False, f'fleet script: a login/push/curl line swallows its failure with || true: {s!r}')
PY
  then
    return 1
  fi
  ok "r3: fleet order carries the delivered-alphabetical law (zero-names RED in place of the retired built-in pair, owner ruling 2026-12-10; alphabetical via sorted keys, push iterates the fleet list), the push keeps attempt-ALL + aggregate exit; no || true on any login/push/derivation/mint/fleet line in the workflow or the script [C02 AC5, RD8, R2 invariant 4; 2026-12-10 enumeration-only]"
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
  # C27 ledger staging: every object starts tagged at B, the base under tip
  # C. The d1/d2 twin answers [alpha, traefik] because C moved THEIR paths
  # and beta sits at its base; d4/d24 fire the B endpoints where nothing has
  # moved and the ledger answers its sentinel; the dispatch arms are
  # tag-neutral (the all arm bypasses bases entirely).
  for o in alpha beta traefik-mqtt-allowlist; do
    git -C "$FIX1" tag "containers/$o/2026.11.1" "$SHA_B" || return 1
  done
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
  # C27 staging: the single valid object is tagged at A (its B change still
  # enters; the gate-excluded shapes never enter whatever the ledger says).
  git -C "$FIX2" tag containers/traefik-mqtt-allowlist/2026.11.1 "$SHA2_A" || return 1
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
  # C27 re-aim: the push arm no longer diffs the payload range — the helper
  # derives each object's OWN base (the B seed tags), so the same two objects
  # answer because C moved THEIR paths and beta sits at its base: the byte
  # answer survives, its meaning is per-object now.
  ok "d1: the seeded ledger answers exactly the objects the fire moved — per-object bases, not a payload range [C01 AC6; C27 re-aim]"
}

leg_d2() {
  helper_ready d2 || return 1
  build_fix1 || { printf 'FAIL: d2: harness could not build the fixture repo\n' >&2; return 1; }
  # First push to a branch carries an all-zero `before`; the fallback is HEAD^..HEAD
  # and the fixture tip is the pushed commit (SHA_C), mirroring a real checkout.
  detect_in "$FIX1" '["alpha","traefik-mqtt-allowlist"]' \
    EVENT_NAME=push "EVENT_BEFORE=$(printf '0%.0s' {1..40})" "SHA=$SHA_C" || return 1
  ok "d2: all-zero EVENT_BEFORE answers the per-object ledger byte-identically to the real-before twin (d1) — the tip-only range is dead and the first-fire payload shape is just another fire [C01 AC6; C27]"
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
  # C27 re-aim: the ledger walk anchors on the CHECKED-OUT HEAD (the
  # detector takes no endpoint args), so this leg checks out the B endpoint
  # (the README-only tip of that pair): every object sits at its B base, and
  # the ledger answers its own sentinel — the old empty-range answer,
  # re-expressed as bases-at-tip. The tip C is restored right after.
  git -C "$FIX1" checkout -q "$SHA_B" || return 1
  detect_in "$FIX1" '["none"]' \
    EVENT_NAME=push "EVENT_BEFORE=$SHA_A" "SHA=$SHA_B" \
    || { git -C "$FIX1" checkout -q "$SHA_C" 2>/dev/null || true; return 1; }
  git -C "$FIX1" checkout -q "$SHA_C" || return 1
  ok "d4: a changed non-container path with every object at its derived base yields the '[\"none\"]' sentinel cell, never a bare [] — the empty answer is the helper's own sentinel announce (C16 AC5; C27 re-aim) [C01 AC6; C16]"
}

leg_d5() {
  helper_ready d5 || return 1
  build_fix2 || { printf 'FAIL: d5: harness could not build the gate fixture repo\n' >&2; return 1; }
  detect_in "$FIX2" '["traefik-mqtt-allowlist"]' \
    EVENT_NAME=push "EVENT_BEFORE=$SHA2_A" "SHA=$SHA2_B" || return 1
  ok "d5: DNS-safe-name and Dockerfile gates exclude Not_a_Name/ and no-dockerfile/ on the LEDGER arm too (the seeded object moved; the excluded shapes never enter); hyphen-compound accepted [C01 AC6; C27 re-aim]"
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
  ok "d12: an empty before on a real push exits non-zero with a message naming it and no JSON on stdout — the die outlives the payload arms because it names an accessor anomaly, not a range (A5 law, C27-surviving) [run -2 C01, invariant 4 (A5)]"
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





# --- round-5 C15 call-arm legs (d22): workflow_call through the detector ------
# d20/d21 retired at C27 (their subjects — the call marker arm and the
# no-marker tip-only announce — died with the marker). d22 survives because
# its subject is the empty-before DIE, which stays scoped to real pushes:
# under the call era an empty before is EXPECTED (no push payload), so the
# die names an accessor anomaly and must never swallow the call arms.



leg_d22() {
  helper_ready d22 || return 1
  build_fix3 || { printf 'FAIL: d22: harness could not build the wide-range fixture\n' >&2; return 1; }
  # The die's SCOPE survives the C27 cutover: a REAL push (event push) with
  # an empty before still dies — the ledger arms must not have swallowed the
  # push law (d12 is the FIX1 twin; this leg proves the cutover moved every
  # range arm, not the die).
  detect_capture "$FIX3" EVENT_NAME=push "EVENT_BEFORE=" "SHA=$SHA3_C"
  [ "$CAP_RC" -ne 0 ] \
    || { printf 'FAIL: d22: a push with empty before and no marker exited 0 (%s) — under the call-aware reorder the die stays scoped to real pushes (no push payload sends an empty before)\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qi 'before' \
    || { printf 'FAIL: d22: the push-arm die names nothing — it must keep naming the before it refused (A5 law, now scoped)\n' >&2; return 1; }
  ok "d22: the empty-before push run still dies loud on the ledger-era script — the die stayed scoped to real pushes while every payload arm around it became per-object (the workflow_call twin answers the ledger instead) [A5 survives C27]"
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
  # all = the full Dockerfile-bearing set, per-object DIFF BYPASSED: every
  # object sits at its B seed base, so the blank walk would answer the
  # sentinel — yet all answers all three (D28 ratified: the input bypasses
  # DETECTION, never a safety law). C27: the ledger arms anchor on the
  # checked-out HEAD (fix1 tip C), not on marker endpoints.
  detect_capture "$FIX1" EVENT_NAME=workflow_call "SHA=$SHA_C" SELECT=all
  local stripped; stripped="${CAP_OUT//[[:space:]]/}"
  [ "$stripped" = '["alpha","beta","traefik-mqtt-allowlist"]' ] \
    || { printf 'FAIL: d24: SELECT=all on a seeded-clean ledger answered %s, expected the full set (the all arm bypasses the per-object walk and reuses the full-set mechanics minus the bootstrap warning)\n' "$stripped" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qF 'base=all-input' \
    || { printf 'FAIL: d24: the all-arm announce lost base=all-input\n' >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qi 'bootstrap' \
    && { printf 'FAIL: d24: the all arm printed the bootstrap warning — it must stay suppressed for an explicit list (C07)\n' >&2; return 1; }
  # blank on the same fire: the per-object walk answers what C moved above
  # the B bases — the LAGGING set, not the full list: the all input bypasses
  # the walk, blank IS the walk (d4 owns the sentinel shape on the clean
  # endpoints; here HEAD is the tip C). No dead base= token on any arm.
  detect_capture "$FIX1" EVENT_NAME=workflow_call "SHA=$SHA_C" SELECT=''
  [ "${CAP_OUT//[[:space:]]/}" = '["alpha","traefik-mqtt-allowlist"]' ] \
    || { printf 'FAIL: d24: SELECT= on tip C with B bases answered %s, expected the lagging set the fire moved (beta sits at its base and stays out — the all/blank split is the bypass law)\n' "${CAP_OUT//[[:space:]]/}" >&2; return 1; }
  printf '%s' "$CAP_ERR" | grep -qE 'base=(marker|tip-only|before|full-set)' \
    && { printf 'FAIL: d24: a dead base= token survived on the blank ledger arm — the marker/payload base vocabulary is dead at C27\n' >&2; return 1; }
  # PR arm select-blind: the merge-base chain answers the RANGE, never the
  # list (C15 freeze; the select input belongs to dispatch/call arms).
  detect_in "$FIX1" '["alpha","traefik-mqtt-allowlist"]' \
    EVENT_NAME=pull_request "BASE_SHA=$SHA_B" "HEAD_SHA=$SHA_C" SELECT=beta || return 1
  ok "d24: executed all-arm (full set, per-object diff bypassed, base=all-input, bootstrap warning suppressed) + blank answers the lagging set with no dead base= token + the PR arm stays select-blind (C07 AC5; D28 obeyed; C27 re-aim)"
}

# --- d25: the all arm never rides a pull_request fire (C27 r1 minor 2) ------
# The detect header promises "The pull_request arm stays select-blind: a
# merge-base range is the payload's, not a caller's", and the PR arm honours
# it for a name list (d24) — but the `all` arm is tested FIRST, so SELECT=all
# on a PR fire bypasses the merge-base chain entirely and answers every
# container in the repo: a PR author (or a caller wiring an input through)
# would build the whole fleet from a pull request, on a lane whose PR leg is
# scoped to the range by design. Either repair shape satisfies the law and
# this leg accepts both: the all arm gated on the event (the fire falls
# through to the merge-base chain, answering byte-identically to a blank
# SELECT) or the combination refused outright (a die naming the select, with
# no JSON on stdout). What is NOT allowed is the full set on a PR fire — the
# shape this leg reddens.
leg_d25() {
  helper_ready d25 || return 1
  build_fix1 || { printf 'FAIL: d25: harness could not build the fixture repo\n' >&2; return 1; }
  # The reference answer: this very fire with no SELECT at all.
  detect_capture "$FIX1" EVENT_NAME=pull_request "BASE_SHA=$SHA_B" "HEAD_SHA=$SHA_C" SELECT=''
  local blank; blank="${CAP_OUT//[[:space:]]/}"
  [ "$CAP_RC" -eq 0 ] \
    || { printf 'FAIL: d25: harness fault — the blank PR fire exited %d (the fixture is unusable for the all-arm comparison)\n' "$CAP_RC" >&2; return 1; }
  [ "$blank" = '["alpha","traefik-mqtt-allowlist"]' ] \
    || { printf 'FAIL: d25: harness fault — the blank PR fire answered %s, expected the range tip C moved (the select-blind twin the all fire has to match)\n' "$blank" >&2; return 1; }
  detect_capture "$FIX1" EVENT_NAME=pull_request "BASE_SHA=$SHA_B" "HEAD_SHA=$SHA_C" SELECT=all
  local fired; fired="${CAP_OUT//[[:space:]]/}"
  [ "$fired" != '["alpha","beta","traefik-mqtt-allowlist"]' ] \
    || { printf 'FAIL: d25: SELECT=all on a pull_request fire answered the FULL container set — the all arm sits ahead of the event arms, so the merge-base range was bypassed and one PR builds every container in the repo (the header select-blind promise is false: gate the all arm on the event or refuse the combination — the PR range belongs to the payload, not to a caller)\n' >&2; return 1; }
  if [ "$CAP_RC" -eq 0 ]; then
    [ "$fired" = "$blank" ] \
      || { printf 'FAIL: d25: SELECT=all on a pull_request fire answered %s while the same fire without SELECT answers %s — select-blind means byte-identical, and any other set is a caller steering a PR build\n' "$fired" "$blank" >&2; return 1; }
    printf '%s' "$CAP_ERR" | grep -q 'merge-base' \
      || { printf 'FAIL: d25: the PR fire with SELECT=all never reached the merge-base chain (no merge-base announce) — the answer matched by luck, not by being select-blind\n' >&2; return 1; }
  else
    [ -z "$fired" ] \
      || { printf 'FAIL: d25: the refusal of SELECT=all on a PR fire still printed JSON on stdout (%s) — a red detection must print nothing, or the matrix builds the partial answer it printed\n' "$fired" >&2; return 1; }
    printf '%s' "$CAP_ERR" | grep -Eqi 'select|all' \
      || { printf 'FAIL: d25: the PR fire died without naming the select — the refusal has to say WHY (the A5-die discipline: name the input that is refused, never exit silently)\n' >&2; return 1; }
  fi
  ok "d25: executed SELECT=all on a pull_request fire — never the full set: either the merge-base chain answers byte-identically to the same fire without SELECT (the all arm is event-gated) or the combination dies naming the select with no JSON on stdout; the PR arm stays select-blind exactly as the header promises (C27 r1 minor 2; C07 AC5/D28 law kept)"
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

files = ('skills/cicd-container-creation/SKILL.md', '.rulesync/rules/overview.md', 'AGENTS.md')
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
  # t1/t2 and the agent-board-coord twin-path bans. Since the 2026-12-09
  # GitHub Actions retirement the sibling fleet lives in the .github_old
  # archive (git mv, contents byte-identical): the same existence check now
  # guards the same five files at their preserved path.
  # [AD-437 C03, dated: vllm-render-tests.yaml left this fence — C03 deleted
  # the archived workflow with the charts/vllm + container pair it path-filtered
  # on; no surviving referent. The four survivors keep the fence.]
  local missing=() f
  for f in aislop.yaml gpt-researcher-render-tests.yaml llama-swap-tools-tests.yaml rulesync.yaml; do
    [ -f ".github_old/workflows/$f" ] || missing+=("$f")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    printf 'FAIL: x4: .github_old/workflows/%s is gone — C02 narrows docker-build.yaml only; every other cutover sibling stays (C02 AC1 scope fence, re-pathed by the 2026-12-09 archive)\n' "${missing[0]}" >&2
    return 1
  fi
  ok "x4: the four cutover sibling .github_old/workflows files are untouched (scope fence on the archive) [C02 AC1]"
}

leg_x5() {
  if ! python3 - <<'PY'
import re, sys

# x5 pins the detection contract in the gated docs so the prose cannot drift
# the way the echo did. Markers are the vocabulary agreed with C03 (chunk
# file), keyed and line-number-free (x3 discipline). AGENTS.md is checked
# because it is the regenerated carrier of overview.md — C03 lands source and
# generated surface together, so a marker present only in one of them means
# the pair drifted apart. C28/D81 DELETES the run -5 marker-range tuple entry
# (the `marker..sha` push anchor): the law died with the last marker writer,
# and forgejo-build-charts.sh t38 censuses that token to ZERO in every doc
# carrier — a token t38 bans and x5 demands is a test-vs-test contradiction,
# and t38 is this era's acceptance instrument. The per-object ledger law the
# swept docs carry is pinned by the ledger tuple entry and its block-pairing
# law below.
DOCS = ('skills/cicd-container-creation/SKILL.md', '.rulesync/rules/overview.md', 'AGENTS.md')
MARKERS = (
    ('pushed-range', ('before..sha', 'whole pushed range')),
    ('PR merge base', ('merge-base', 'merge base')),
    ('tip-only fallback', ('tip-only',)),
    ('announced empty set', ('announce',)),
    ('fetch-depth reason', ('fetch-depth: 0',)),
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
  ok "x5: SKILL.md, overview.md and regenerated AGENTS.md carry the detection contract by marker (before..sha fallback range / merge base / first push / tip-only / announced / fetch-depth: 0) AND the C26 ledger marker (containers/<name>/<20yy paired with ledger prose in one block); the run -5 marker-push-anchor tuple entry is DELETED at C28/D81 — the token is dead vocabulary that t38's census holds at ZERO in the doc carriers, so x5 must not demand it; no line over-claims an annotation render, and every docker-build.yaml line co-names workflow_dispatch [run -2 C03 AC3-AC4; run -5 C01 AC9; C26 docs pairing D77; C28/D81 re-key]"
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

# --- cf-159 C27 detect-cutover legs (t25-t27): detect rides the ledger --------
# The chunk's law these legs pin: no marker read survives on this lane (the
# AC1 exact-survivor census), the detect env carries no MARKER_SHA key, and the
# changed walk rides the shared helper's per-object bases —
# executed against the SHIPPED step body and the SHIPPED detector over seed
# ledgers (the t21 staging house shape: GITHUB_OUTPUT file, env pairs, real
# git tags). Designed-red at authoring: the resolver step, the MARKER_SHA env
# key and the marker arms are dev's C27 deletions.

# t27_stage <dir> — alpha/beta/gamma containers, commits a (all), b (alpha +
# README), c (gamma only). Shared by t26/t27 so both read one ledger shape.
t27_stage() {
  local d="$1"
  rm -rf "$d"; mkdir -p "$d/containers/alpha" "$d/containers/beta" "$d/containers/gamma" "$d/scripts" || return 1
  printf 'FROM scratch\n' | tee "$d/containers/alpha/Dockerfile" "$d/containers/beta/Dockerfile" "$d/containers/gamma/Dockerfile" >/dev/null || return 1
  echo readme > "$d/README.md"
  cp "$HELP" "$d/scripts/forgejo-container-detect.sh" || return 1
  cp "$STATE" "$d/scripts/forgejo-tag-state.sh" || return 1
  git -C "$d" init -q . && git -C "$d" config user.email test@example.invalid && git -C "$d" config user.name test || return 1
  git -C "$d" add -A && git -C "$d" commit -qm a || return 1
  T27_A=$(git -C "$d" rev-parse HEAD) || return 1
  echo change >> "$d/containers/alpha/Dockerfile" && echo more >> "$d/README.md" || return 1
  git -C "$d" add -A && git -C "$d" commit -qm b || return 1
  T27_B=$(git -C "$d" rev-parse HEAD) || return 1
  echo change >> "$d/containers/gamma/Dockerfile" || return 1
  git -C "$d" add -A && git -C "$d" commit -qm c || return 1
  T27_C=$(git -C "$d" rev-parse HEAD) || return 1
}

leg_t25() {
  [ -f "$WF" ] || { printf 'FAIL: t25: %s does not exist\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

path = sys.argv[1]
raw = open(path).read()
jobs = (yaml.safe_load(raw) or {}).get('jobs') or {}
steps = (jobs.get('detect-changes') or {}).get('steps') or []
detect = [s for s in steps if isinstance(s, dict) and 'changed-containers=' in str(s.get('run', ''))]


def need(cond, msg):
    if not cond:
        print(f'FAIL: t25: {msg}', file=sys.stderr)
        sys.exit(1)


need(len(detect) == 1, f'{len(detect)} detect-carrier steps, expected one')
env = detect[0].get('env') or {}
need('MARKER_SHA' not in env,
     "the detect env still carries MARKER_SHA — C27 deletes the sixth accessor; the step must not be wired to any marker output")
# Dead vocabulary on the WHOLE file: the resolver step, its output accessors,
# the marker ref, the base-source tokens and the tip-only prose all die. The
# word 'marker' may not survive ANYWHERE in this file: the C27 header
# re-truth deletes the marker paragraphs (chunk Tasks: headers re-truth).
for tok in ('MARKER_SHA', 'ci/last-built', 'steps.marker', 'id: marker',
            'base=marker', 'base=tip-only', 'base=before', 'base=full-set',
            'tip-only', 'marker..sha', 'marker'):
    need(tok not in raw,
         f'the dead marker vocabulary token {tok!r} survives in build-containers.yaml — C27 cuts this lane to the per-object ledger and removes the resolver step, the MARKER_SHA wiring and every marker paragraph (AC1 exact-survivor census: this file is NOT a survivor)')
# The per-object law is WIRED: the detector is still the step's changed-set
# source (the delegation to the helper lives in the script, pinned by t15 and
# executed by t26); the step keeps the sentinel guard (a bare [] is the
# zero-cell hang class, D52) and the re-keyed empty-set law keeps the calm
# branch ledger-keyed (t14's executed scenarios own the scope).
need(re.search(r'changed\s*=\$\(bash scripts/forgejo-container-detect\.sh detect\)', str(detect[0].get('run', ''))),
     'the detect step no longer assigns the shipped detector output — the cutover keeps the detector as the single changed-set carrier')
PY
  then
    return 1
  fi
  ok "t25: build-containers.yaml is marker-free end to end — no resolver step, no MARKER_SHA wiring, no base= token, no marker prose — with the detector still the sole changed-set carrier (the AC1 census pin for this file; the re-keyed empty-set law is executed by t14) [C27; AC1]"
}

leg_t26() {
  local sdir="$TMP/t26"
  t27_stage "$sdir" || { printf 'FAIL: t26: harness could not stage the seed-ledger fixture\n' >&2; return 1; }
  local out rc err
  # (a) first-fire: empty ledger — every Dockerfile-bearing dir enters (the
  # D69 empty-lineage include; the helper announces it, the fan self-starts).
  out=$( cd "$sdir" && env EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$T27_C" bash scripts/forgejo-container-detect.sh detect 2>/dev/null ) || { printf 'FAIL: t26: the first-fire run exited non-zero\n' >&2; return 1; }
  out="${out//[[:space:]]/}"
  [ "$out" = '["alpha","beta","gamma"]' ] \
    || { printf 'FAIL: t26: the empty-ledger run answered %s, expected the full first-fire set [alpha,beta,gamma] — an empty lineage must never answer empty (D69 ruling 1, the first-fan self-start)\n' "$out" >&2; return 1; }
  # Seed: alpha at A (A..B moved alpha -> changed), beta at C (at tip ->
  # unchanged), gamma at A (A..C moved gamma -> changed). Per-object bases,
  # one fire, two different answers from the SAME payload endpoints.
  git -C "$sdir" tag containers/alpha/2026.11.1 "$T27_A" && git -C "$sdir" tag containers/beta/2026.12.1 "$T27_C" \
    && git -C "$sdir" tag containers/gamma/2026.11.1 "$T27_A" || { printf 'FAIL: t26: harness could not seed the ledger\n' >&2; return 1; }
  # (b) per-object bases: the workflow_call fan answers exactly the lagging set.
  out=$( cd "$sdir" && env EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$T27_C" bash scripts/forgejo-container-detect.sh detect 2>/dev/null ) || { printf 'FAIL: t26: the seeded-ledger call run exited non-zero\n' >&2; return 1; }
  out="${out//[[:space:]]/}"
  [ "$out" = '["alpha","gamma"]' ] \
    || { printf 'FAIL: t26: seeded bases (alpha@A, beta@C, gamma@A) at HEAD=C answered %s, expected [alpha,gamma] — per-object derive-latest, path-scoped diffs (d16 law reborn on the ledger; beta at its base stays out)\n' "$out" >&2; return 1; }
  # (c) the sentinel: a green fan mints alpha and gamma at C — with every
  # object at its derived base the next fire answers the sentinel (the
  # no-op-ref-update shape is the ledger own clean case). The mint advances
  # the version, so derive-latest must follow it.
  git -C "$sdir" tag containers/alpha/2026.11.2 "$T27_C" \
    && git -C "$sdir" tag containers/gamma/2026.11.2 "$T27_C" \
    || { printf 'FAIL: t26: harness could not advance the ledger (mint simulation)\n' >&2; return 1; }
  out=$( cd "$sdir" && env EVENT_NAME=push EVENT_BEFORE="$T27_C" SHA="$T27_C" bash scripts/forgejo-container-detect.sh detect 2>/dev/null ) || { printf 'FAIL: t26: the every-object-at-base run exited non-zero\n' >&2; return 1; }
  out="${out//[[:space:]]/}"
  [ "$out" = '["none"]' ] \
    || { printf 'FAIL: t26: HEAD at every derived base answered %s, expected the sentinel [none] (derive-latest must follow the minted .11.2 entries)\n' "$out" >&2; return 1; }
  # (d) the lost fan re-covers: a new commit moves alpha while its base sits
  # at C — the object re-enters and stays in until a green mint moves it back
  # (the class the marker re-covered, now structural; D69 ruling 5).
  echo again >> "$sdir/containers/alpha/Dockerfile" && git -C "$sdir" add -A && git -C "$sdir" commit -qm d || return 1
  T27_D=$(git -C "$sdir" rev-parse HEAD) || return 1
  out=$( cd "$sdir" && env EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$T27_D" bash scripts/forgejo-container-detect.sh detect 2>/dev/null ) || { printf 'FAIL: t26: the lag re-cover run exited non-zero\n' >&2; return 1; }
  out="${out//[[:space:]]/}"
  [ "$out" = '["alpha"]' ] \
    || { printf 'FAIL: t26: after a fresh alpha move over minted bases the set answered %s, expected [alpha] — only the lagging object re-enters (gamma and beta sit at C and C..D left their paths alone)\n' "$out" >&2; return 1; }
  # (e) the version-sort law against the lex trap: move beta at E and seed a
  # lex-largest-but-version-older entry — 2026.9.1@E vs the true newest
  # 2026.12.1@C. Version order must pick C (beta lags -> in the set); a
  # lexical sort would pick E (beta looks built -> silently lost).
  echo change >> "$sdir/containers/beta/Dockerfile" && git -C "$sdir" add -A && git -C "$sdir" commit -qm e || return 1
  T27_E=$(git -C "$sdir" rev-parse HEAD) || return 1
  git -C "$sdir" tag containers/beta/2026.9.1 "$T27_E" || return 1
  out=$( cd "$sdir" && env EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$T27_E" bash scripts/forgejo-container-detect.sh detect 2>/dev/null ) || { printf 'FAIL: t26: the version-sort run exited non-zero\n' >&2; return 1; }
  out="${out//[[:space:]]/}"
  [ "$out" = '["alpha","beta"]' ] \
    || { printf 'FAIL: t26: beta with 2026.9.1@E and 2026.12.1@C answered %s, expected [alpha, beta] — the base must come from the VERSION-newest entry (12 > 9), never the lex-largest (the D67 measured trap: lexical sorting loses exactly this build)\n' "$out" >&2; return 1; }
  # (f) the unreadable ledger entry dies LOUD naming the object (no silent
  # drop; the fan's aggregate law): a grammar-valid tag peeling to a blob.
  git -C "$sdir" tag containers/beta/2027.1.1 "$(git -C "$sdir" hash-object -w --stdin <<< 'not a commit')" || return 1
  err="$TMP/t26-unreadable.err"
  rc=0
  ( cd "$sdir" && env EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$T27_C" bash scripts/forgejo-container-detect.sh detect ) >"$TMP/t26-unreadable.out" 2>"$err" || rc=$?
  [ "$rc" -ne 0 ] \
    || { printf 'FAIL: t26: an unpeelable newest ledger entry exited 0 (answer %s) — the unreadable entry must red the run, never read as unchanged (the C27 teeth reborn on the ledger)\n' "$(tr -d '[:space:]' < "$TMP/t26-unreadable.out")" >&2; return 1; }
  grep -q 'beta' "$err" \
    || { printf 'FAIL: t26: the unreadable-entry red names no object — the message must name beta so the owner can repair the ledger\n' >&2; return 1; }
  ok "t26: executed ledger detect over the shipped detector — empty-lineage first-fire include, per-object bases answering the lagging set exactly, the no-op sentinel, the lost-fan re-cover, the newest-entry version sort across a month rollover, and the unpeelable entry dying LOUD by name [C27; D66 ruling 1/5; D67; AC2]"
}

leg_t27() {
  local sdir="$TMP/t27"
  t27_stage "$sdir" || { printf 'FAIL: t27: harness could not stage the AC4 sim fixture\n' >&2; return 1; }
  # The AC4 whole-fan sim half for this lane, executed through the SHIPPED
  # detect-step body (staged exactly as t14 stages it): touched / untouched /
  # first-fire per lane, then empty across the board. The coder and chart
  # halves of the one-repo sim run in this ticket's AC4 evidence and the
  # forgejo-build-charts.sh resolver legs; this leg owns the containers lane.
  git -C "$sdir" tag containers/alpha/2026.11.1 "$T27_A" || { printf 'FAIL: t27: harness could not seed alpha\n' >&2; return 1; }
  if ! python3 - "$WF" "$sdir/step.sh" <<'PY'
import re, sys, yaml
jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
steps = (jobs.get('detect-changes') or {}).get('steps') or []
texts = [str(s.get('run', '')) for s in steps
         if isinstance(s, dict) and 'run' in s and 'changed-containers=' in str(s.get('run', ''))]
if len(texts) != 1:
    print(f'FAIL: t27: {len(texts)} run bodies carry changed-containers=, expected the one emit step', file=sys.stderr)
    sys.exit(1)
body = re.sub(r'\$\{\{[^}]*inputs\.select[^}]*\}\}', '', texts[0])
open(sys.argv[2], 'w').write(body)
PY
  then
    return 1
  fi
  local out rc
  # Fire one: touched=alpha, untouched=beta+gamma (their tree state equals
  # their first-fire bases... first-fire includes ALL THREE — until the whole
  # tree is tagged, an untouched object is still an unbuilt object (D66
  # ruling 1). Seed the untouched pair at tip first, then fire.
  git -C "$sdir" tag containers/beta/2026.11.1 "$T27_C" && git -C "$sdir" tag containers/gamma/2026.11.1 "$T27_C" \
    && git -C "$sdir" tag -d containers/alpha/2026.11.1 >/dev/null \
    && git -C "$sdir" tag containers/alpha/2026.11.1 "$T27_A" || { printf 'FAIL: t27: harness could not seed the sim ledger\n' >&2; return 1; }
  rc=0
  # The env pairs stand in for the step's env: block. A key the block declares and
  # the pair list omits reaches the body unset, and set -u turns that into a red
  # fire for the wrong reason (ROLE carries the dev-role collapse guard).
  ( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$T27_C" BASE_SHA= HEAD_SHA= SELECT= ROLE= bash step.sh ) >"$TMP/t27-fire1.out" 2>/dev/null || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t27: the sim fire exited %d — the detect job must stay green over the ledger walk\n' "$rc" >&2; return 1; }
  out=$(sed -n 's/^changed-containers=//p' "$sdir/output" | tail -1)
  out="${out//[[:space:]]/}"
  [ "$out" = '["alpha"]' ] \
    || { printf 'FAIL: t27: the sim fire (touched=alpha, untouched pair at tip) answered %s, expected [alpha] — the step/ledger pair must agree on exactly the touched object through the REAL step body (the t21 capture shape)\n' "$out" >&2; }
  grep -q 'changed set verified empty\|changed containers: \["alpha"\]' "$TMP/t27-fire1.out" \
    || { printf 'FAIL: t27: the sim fire printed no legible verdict line (the echo is the nothing-built legibility law)\n' >&2; return 1; }
  # Fire two: fire one\'s build went green and minted alpha (the .11.2
  # entry), so every object now sits at its base — the next fan answers the
  # sentinel plus the ledger-keyed calm line, with the D52 shape surviving
  # (the answer is a real matrix cell).
  git -C "$sdir" tag containers/alpha/2026.11.2 "$T27_C" \
    || { printf 'FAIL: t27: harness could not mint alpha (the green-fan simulation)\n' >&2; return 1; }
  rm -f "$sdir/output"
  rc=0
  ( cd "$sdir" && env GITHUB_OUTPUT="$sdir/output" EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$T27_C" BASE_SHA= HEAD_SHA= SELECT= ROLE= bash step.sh ) >"$TMP/t27-fire2.out" 2>/dev/null || rc=$?
  [ "$rc" -eq 0 ] || { printf 'FAIL: t27: the empty fire exited %d\n' "$rc" >&2; return 1; }
  out=$(sed -n 's/^changed-containers=//p' "$sdir/output" | tail -1)
  out="${out//[[:space:]]/}"
  [ "$out" = '["none"]' ] \
    || { printf 'FAIL: t27: the empty fire answered %s, expected the sentinel [none] — the D52 sentinel shape must survive the new detect code path (AC4)\n' "$out" >&2; return 1; }
  grep -qi '::warning::' "$TMP/t27-fire2.out" \
    && { printf 'FAIL: t27: the empty fire WARNED — a verified-empty fan (every object at its base) is the calm case; the re-keyed info line owns this shape (t14 pins the scope)\n' >&2; return 1; }
  grep -qi 'verified empty' "$TMP/t27-fire2.out" \
    || { printf 'FAIL: t27: the empty fire carried no verified-empty info line — the re-keyed calm sentence must announce the ledger verdict (the t14 token, end-to-end here)\n' >&2; return 1; }
  ok "t27: executed AC4 sim half through the SHIPPED step body over a seeded ledger — the fire answers exactly the touched set, the clean fan answers the '[\"none\"]' sentinel with the verified-empty info line and no warning (the D52 shape survives the new detect path) [C27; AC4]"
}

leg_t28() {
  # Enumeration battery (owner rulings 2026-12-09/10, mirror parity): the
  # PUSH_CONTAINER_<NAME>_* namespace is the lane's destination truth, so
  # the contract is executed against scripts/container-push-fleet.sh
  # resolve with fixture pairs files — the same flat full-key JSON the
  # toJSON filter writes. ZERO names is LOUD RED (the enumeration is the
  # config; the 2026-12-09 built-in ghcr+forge pair is retired by owner
  # ruling 2026-12-10 — nothing is synthesized, never); the delivered
  # names ARE the set; half-config is collect-all RED naming every
  # offender; DISABLED follows the bare-true law; a fully-disabled fleet
  # dies before the build; values never echo.
  local scr="scripts/container-push-fleet.sh" fx="$TMP/t28-fx"
  [ -f "$WF" ] || { printf 'FAIL: t28: %s does not exist\n' "$WF" >&2; return 1; }
  [ -f "$scr" ] || { printf 'FAIL: t28: %s does not exist (the fleet fan-out home)\n' "$scr" >&2; return 1; }
  mkdir -p "$fx" || return 1
  local fails='' rc='' out='' fleet=''
  mkpairs() { python3 -c 'import json,sys; json.dump(json.loads(sys.argv[1]), open(sys.argv[2],"w"), sort_keys=True)' "$1" "$2"; }
  runr() {
    local -a args=(env GITHUB_SERVER_URL=https://forge.invalid PUSH_CONTAINER_FLEET_FILE="$fx/fleet.json")
    rm -f "$fx/pairs.json" "$fx/fleet.json"
    if [ "$1" != NONE ]; then
      if [ "${1:0:1}" = @ ]; then cp "${1:1}" "$fx/pairs.json"; else mkpairs "$1" "$fx/pairs.json"; fi
      args+=(PUSH_CONTAINER_PAIRS_FILE="$fx/pairs.json")
    fi
    rc=0
    out=$("${args[@]}" bash "$scr" resolve 2>&1) || rc=$?
    fleet=$(jq -c '[.[] | {n: .name, b: .base, u: .user, a: .auth}]' "$fx/fleet.json" 2>/dev/null || echo NULL)
  }
  chk() { [ "$1" = 0 ] || { fails="$fails $2"; printf 't28[%s]: %s\n' "$2" "$3" >&2; }; }

  # A: no pairs file at all => LOUD RED naming the namespace (the run-803
  # class inverted: an empty fleet is a configuration failure, never a
  # synthesized destination set).
  runr NONE
  local c=0
  { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'no destinations configured' \
      && ! printf '%s' "$out" | grep -qi 'builtin\|built-in'; } || c=1
  chk $c t28a-zeronames "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"

  # B: pairs file with only foreign keys => still RED (foreign keys are
  # not a destination declaration).
  runr '{"FOO":"bar","MIRROR_PUSH_A_TARGET":"x"}'
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'no destinations configured'; } || c=1
  chk $c t28b-foreign "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"

  # B2: the owner's forge-only fleet (the lab's live shape, owner ruling
  # 2026-12-10): one FORGE name, the keyword base resolves from the runner
  # URL, USER explicit, auth basic by default.
  runr '{"PUSH_CONTAINER_FORGE_REGISTRY":"forge","PUSH_CONTAINER_FORGE_USER":"forge-push","PUSH_CONTAINER_FORGE_TOKEN":"t"}'
  c=0
  { [ "$rc" = 0 ] && [ "$fleet" = '[{"n":"forge","b":"forge.invalid/curatedforest","u":"forge-push","a":"basic"}]' ] \
      && printf '%s' "$out" | grep -q 'total=1 enabled=1'; } || c=1
  chk $c t28b2-forgeonly "rc=$rc fleet=$fleet out=$(printf '%s' "$out" | tr '\n' '|')"

  # C: one foreign destination => the enumeration IS the set; USER and
  # AUTH stay at their defaults.
  runr '{"PUSH_CONTAINER_QUAY_REGISTRY":"quay.io/acme","PUSH_CONTAINER_QUAY_TOKEN":"SECRETTOK913"}'
  c=0
  { [ "$rc" = 0 ] \
      && [ "$fleet" = '[{"n":"quay","b":"quay.io/acme","u":"login","a":"basic"}]' ] \
      && ! printf '%s' "$out" | grep -q 'SECRETTOK913'; } || c=1
  chk $c t28c-one "rc=$rc fleet=$fleet; token echoed: $(printf '%s' "$out" | grep -c SECRETTOK913)"

  # D: the forge two-form keyword resolves from the runner server URL.
  runr '{"PUSH_CONTAINER_FG2_REGISTRY":"forge","PUSH_CONTAINER_FG2_TOKEN":"t"}'
  c=0; { [ "$rc" = 0 ] && printf '%s' "$fleet" | grep -q '"b":"forge.invalid/curatedforest"'; } || c=1
  chk $c t28d-forgeform "rc=$rc fleet=$fleet"

  # E: multi-word names display hyphenated, legs ordered by the sorted
  # delivered keys (alphabetical = the mirror emit law).
  runr '{"PUSH_CONTAINER_ZULU_REGISTRY":"z.example/r","PUSH_CONTAINER_ZULU_TOKEN":"t","PUSH_CONTAINER_ALPHA_REGISTRY":"a.example/r","PUSH_CONTAINER_ALPHA_TOKEN":"t","PUSH_CONTAINER_ACME_TEAMS_REGISTRY":"t.example/r","PUSH_CONTAINER_ACME_TEAMS_TOKEN":"t"}'
  c=0; { [ "$rc" = 0 ] && [ "$(jq -c '[.[].n]' <<<"$fleet")" = '["acme-teams","alpha","zulu"]' ]; } || c=1
  chk $c t28e-order "rc=$rc fleet=$fleet"

  # F: a bare-true DISABLED skips, announced, with the key name shown.
  runr '{"PUSH_CONTAINER_ALPHA_REGISTRY":"a.example/r","PUSH_CONTAINER_ALPHA_TOKEN":"t","PUSH_CONTAINER_BETA_REGISTRY":"b.example/r","PUSH_CONTAINER_BETA_TOKEN":"t","PUSH_CONTAINER_BETA_DISABLED":"true"}'
  c=0
  { [ "$rc" = 0 ] && [ "$(jq -c '[.[].n]' <<<"$fleet")" = '["alpha"]' ] \
      && printf '%s' "$out" | grep -q 'dest=beta SKIPPED (PUSH_CONTAINER_BETA_DISABLED' \
      && printf '%s' "$out" | grep -q 'total=2 enabled=1'; } || c=1
  chk $c t28f-disabled "rc=$rc fleet=$fleet out=$(printf '%s' "$out" | tr '\n' '|')"

  # G: the bare-true law — TRUE (any other spelling) reads ENABLED.
  runr '{"PUSH_CONTAINER_ALPHA_REGISTRY":"a.example/r","PUSH_CONTAINER_ALPHA_TOKEN":"t","PUSH_CONTAINER_BETA_REGISTRY":"b.example/r","PUSH_CONTAINER_BETA_TOKEN":"t","PUSH_CONTAINER_BETA_DISABLED":"TRUE"}'
  c=0; { [ "$rc" = 0 ] && [ "$(jq -c '[.[].n]' <<<"$fleet")" = '["alpha","beta"]' ]; } || c=1
  chk $c t28g-baretrue "rc=$rc fleet=$fleet"

  # H: half-config REDs, each naming the offender and the missing aspect.
  runr '{"PUSH_CONTAINER_QUAY_REGISTRY":"quay.io/acme"}'
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q '"quay" has no TOKEN'; } || c=1
  chk $c t28h-notoken "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"
  runr '{"PUSH_CONTAINER_QUAY_TOKEN":"t"}'
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q '"quay" has no REGISTRY'; } || c=1
  chk $c t28i-noreg "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"
  runr '{"PUSH_CONTAINER_QUAY_REGISTRY":"https://quay.io/acme","PUSH_CONTAINER_QUAY_TOKEN":"t"}'
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'scheme'; } || c=1
  chk $c t28j-scheme "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"
  runr '{"PUSH_CONTAINER_QUAY_REGISTRY":"quay.io/acme","PUSH_CONTAINER_QUAY_TOKEN":"t","PUSH_CONTAINER_QUAY_AUTH":"oauth"}'
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'AUTH {oauth}'; } || c=1
  chk $c t28k-badauth "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"

  # L: collect-ALL — one RED line naming every offender, values withheld.
  runr '{"PUSH_CONTAINER_ALPHA_REGISTRY":"a.example/r","PUSH_CONTAINER_ZULU_TOKEN":"t","PUSH_CONTAINER_GAMMA_REGISTRY":"g.example/r","PUSH_CONTAINER_GAMMA_TOKEN":"t","PUSH_CONTAINER_GAMMA_AUTH":"ntlm","SECRETTOK913":"leakcheck"}'
  c=0
  { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'fleet integrity' \
      && printf '%s' "$out" | grep -q 'alpha' && printf '%s' "$out" | grep -q 'zulu' \
      && printf '%s' "$out" | grep -q 'gamma' && ! printf '%s' "$out" | grep -q 'a.example'; } || c=1
  chk $c t28l-aggregate "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"

  # M: a delivered fleet with every destination disabled dies BEFORE the
  # build — an unreceived build earns no ledger credit.
  runr '{"PUSH_CONTAINER_ALPHA_REGISTRY":"a.example/r","PUSH_CONTAINER_ALPHA_TOKEN":"t","PUSH_CONTAINER_ALPHA_DISABLED":"true","PUSH_CONTAINER_BETA_REGISTRY":"b.example/r","PUSH_CONTAINER_BETA_TOKEN":"t","PUSH_CONTAINER_BETA_DISABLED":"true"}'
  c=0; { [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'ZERO enabled'; } || c=1
  chk $c t28m-zeroenabled "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"

  # N: a malformed segment WITH a value reddens naming the raw key (a
  # typo'd enumeration row must never resolve a destination away).
  runr '{"PUSH_CONTAINER_bad-name_REGISTRY":"a.example/r"}'
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'PUSH_CONTAINER_bad-name_REGISTRY'; } || c=1
  chk $c t28n-malformed "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"
  # A malformed key WITHOUT a value is ignored unechoed (mirror law) and
  # the residue is zero names — the zero-names RED answers, not a
  # synthesis (the empty-file class of case A).
  printf '%s' '{"PUSH_CONTAINER_bad-name_REGISTRY":""}' > "$fx/emptybad.json"
  runr "@$fx/emptybad.json"
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'no destinations configured'; } || c=1
  chk $c t28o-emptyresidue "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"

  # P/Q: pairs-file shape REDs — non-string values, invalid JSON.
  runr '{"PUSH_CONTAINER_X_REGISTRY":5,"PUSH_CONTAINER_X_TOKEN":"t"}'
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'strings'; } || c=1
  chk $c t28p-nonstring "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"
  printf 'not json at all' > "$fx/broken.json"
  runr "@$fx/broken.json"
  c=0; { [ "$rc" = 2 ] && printf '%s' "$out" | grep -q 'valid JSON'; } || c=1
  chk $c t28q-brokenjson "rc=$rc out=$(printf '%s' "$out" | tr '\n' '|')"

  [ -z "$fails" ] || { printf 'FAIL: t28: failed cases:%s\n' "$fails" >&2; return 1; }
  ok "t28: fleet enumeration executed — zero names (missing/empty/foreign-only pairs) = LOUD RED 'no destinations configured', never a built-in synthesis (owner ruling 2026-12-10); the owner's forge-only fleet resolves the keyword base from the runner URL byte-exactly with total=1 enabled=1; one name is the set with login/basic defaults applied; multi-word names hyphenate into alphabetical leg order; bare-true DISABLED skips (TRUE enables); half-config/scheme/AUTH/malformed/non-string/broken-JSON are collect-all RED naming offenders with values withheld; all-disabled dies before the build; tokens never echoed [2026-12-09 mirror parity; 2026-12-10 enumeration-only]"
}


# leg_t29 — the rerun-credit law (run 1019). The matrix freezes at a run's
# first attempt; detect re-resolves changed-containers/nmap on every rerun.
# A cell whose name left the fresh set (its credit minted earlier in the same
# run) no-ops green at belt/build/mint; the die-LOUD guard stays for a name
# still IN the fresh set whose ledger cannot answer, and for an unconfirmed
# (empty) changed set. Executed over the shipped chain on the t22 stub shims.
leg_t29() {
  [ -f "$WF" ] || { printf 'FAIL: t29: %s does not exist\n' "$WF" >&2; return 1; }
  # Static half: the wiring the executed half needs (belt receives the fresh
  # set, mint can name its cell) and the guard it must not have replaced.
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
fleet = open('scripts/container-push-fleet.sh').read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t29: {msg}', file=sys.stderr)
        sys.exit(1)


steps = [s for s in (jobs.get('build-release') or {}).get('steps') or [] if isinstance(s, dict)]
belt = [s for s in steps if 'container-push-fleet.sh belt' in str(s.get('run') or '')]
need(len(belt) == 1, f'{len(belt)} belt steps, expected one')
need((belt[0].get('env') or {}).get('CHANGED_JSON') == '${{ needs.detect-changes.outputs.changed-containers }}',
     'the belt step does not receive the fresh changed set — the rerun-credit gate cannot confirm membership without it')
mint = [s for s in steps if 'forgejo-tag-state' in str(s.get('run') or '')]
need(len(mint) == 1, f'{len(mint)} mint steps, expected one')
need((mint[0].get('env') or {}).get('CELL') == '${{ matrix.container }}',
     'the mint step cannot name its cell — the stale-rerun gate must run there before the publish.env read')
def _code(s):
    return '\n'.join(ln for ln in str(s.get('run') or '').splitlines()
                     if not ln.strip().startswith('#'))


build = [s for s in steps if re.search(r'docker buildx build|docker build(?!x)', _code(s))]
need(len(build) == 1, f'{len(build)} build steps, expected one')
gates = sum('left the changed set between attempts' in str(s.get('run') or '') for s in build + mint)
need(gates == 2,
     'build or mint lost its stale-rerun membership gate — a belt-only no-op would leave the cell dying at the next step anyway')
need('never N=1' in fleet,
     'the belt lost its die-LOUD entry line — the membership gate sits IN FRONT of it, never replaces it')
PY
  then
    return 1
  fi
  # Executed half on the t22 stub shims (the fleet-stager's fixture fleet:
  # acme bearer + forge keyword, alphabetical order).
  local stubs="$TMP/t29-stubs" fx="$TMP/t29-fx"
  mkdir -p "$stubs" || return 1
  cat > "$stubs/docker" <<'STUB'
#!/usr/bin/env bash
printf 'DOCKER %s\n' "$*" >> "$ORDER_LOG"
case "$*" in
  *'manifest inspect'*)
    case "$*" in
      *':cache'*) [ "${DOCKER_CACHE_MANIFEST_RC:-0}" -eq 0 ] || exit "$DOCKER_CACHE_MANIFEST_RC" ;;
      *) [ "${DOCKER_MANIFEST_RC:-0}" -eq 0 ] || exit "$DOCKER_MANIFEST_RC" ;;
    esac ;;
  *'pull'*) [ "${DOCKER_PULL_RC:-0}" -eq 0 ] || exit "$DOCKER_PULL_RC" ;;
  *'buildx build'*|'build '*) [ "${DOCKER_BUILD_RC:-0}" -eq 0 ] || exit "$DOCKER_BUILD_RC" ;;
esac
exit 0
STUB
  cat > "$stubs/curl" <<'STUB'
#!/usr/bin/env bash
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
  mkdir -p "$fx/containers/alpha" "$fx/containers/beta" \
    && printf 'FROM scratch\n' | tee "$fx/containers/alpha/Dockerfile" "$fx/containers/beta/Dockerfile" >/dev/null \
    && echo r > "$fx/README.md" || return 1
  mkdir -p "$fx/scripts" && cp "$PWD/scripts/"*.sh "$fx/scripts/" || return 1
  git -C "$fx" init -q . && git -C "$fx" config user.email test@example.invalid && git -C "$fx" config user.name test || return 1
  git -C "$fx" add -A && git -C "$fx" commit -qm a || return 1
  local sha; sha=$(git -C "$fx" rev-parse HEAD) || return 1
  local temp="$TMP/runner-temp" free="$TMP/runner-temp/container-free.json"
  local today; today=$(date +%y.%m) || return 1

  # t29_chain <label> <expect-zero|expect-red> <nmap> <changed> <cell> [extra env words...]
  # — stages the shipped build-release chain for one scenario and runs it.
  t29_chain() {
    local label="$1" expect="$2" nmap="$3" changed="$4" cell="$5"; shift 5
    local body="$TMP/t29-body-$label.sh" envf="$TMP/t29-env-$label" log="$TMP/t29-order-$label" out="$TMP/t29-out-$label"
    rm -f "$log" "$out"; : > "$log"
    stage_c26_chain build-release "$body" "$envf" "$nmap" "$changed" "$cell" https://forge.invalid/ "$sha" \
      || { printf 'FAIL: t29: the build-release chain is not stageable for the %s scenario\n' "$label" >&2; return 1; }
    local -a ENVS=()
    while IFS= read -r l; do [ -n "$l" ] && ENVS+=("$l"); done < "$envf"
    local rc=0
    ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t29-out-$label" ORDER_LOG="$log" DOCKER_BUILD_RC=0 \
        CURL_TAKEN='' PATH="$stubs:$PATH" GITHUB_SHA="$sha" "$@" "${ENVS[@]}" bash "$body" ) \
      >"$out" 2>&1 || rc=$?
    case "$expect" in
      expect-zero) [ "$rc" -eq 0 ] || { printf 'FAIL: t29/%s: the chain exited %d (want 0; out tail: %s)\n' "$label" "$rc" "$(tail -3 "$out")" >&2; return 1; } ;;
      expect-red)  [ "$rc" -ne 0 ] || { printf 'FAIL: t29/%s: the chain exited 0 (want non-zero)\n' "$label" >&2; return 1; } ;;
    esac
    printf '%s\n' "$rc" > "$TMP/t29-rc-$label"
    T29_LOG="$log"; T29_OUT="$out"
    return 0
  }

  # S1 STALE CELL (the run-1019 shape): cell alpha's row froze in attempt 1;
  # the fresh set moved on to ["beta"] (alpha minted its credit at the event
  # sha earlier in the run). Belt, build: announced green no-ops, zero
  # registry traffic, an empty free-N map for the sourced state.
  t29_chain stale-green expect-zero '{"beta":"'"$(date +%Y.%m)"'.4"}' '["beta"]' alpha \
    || return 1
  grep -q 'left the changed set between attempts' "$T29_OUT" \
    || { printf 'FAIL: t29/stale-green: the belt no-op announce is missing (out: %s)\n' "$T29_OUT" >&2; return 1; }
  grep -q 'builds and publishes nothing' "$T29_OUT" \
    || { printf 'FAIL: t29/stale-green: the build step did not announce its stale-cell no-op\n' >&2; return 1; }
  grep -Eq '^DOCKER |^CURL ' "$T29_LOG" \
    && { printf 'FAIL: t29/stale-green: the stale cell touched docker/curl — a cell outside the fresh set must log in, walk, build and push NOTHING (order: %s)\n' "$(head -6 "$T29_LOG")" >&2; return 1; }
  [ "$(cat "$free" 2>/dev/null)" = '{}' ] \
    || { printf 'FAIL: t29/stale-green: the no-op belt left free-N as %s — the empty map keeps the sourced state consistent for any later union-max reader\n' "$(cat "$free" 2>/dev/null)" >&2; return 1; }

  # S2 LOUD LAW HOLDS (in-set missing entry): alpha IS in the fresh set and
  # nmap has no alpha — an unreadable/ahead ledger. Dies LOUD naming alpha.
  t29_chain in-set-red expect-red '{"beta":"'"$(date +%Y.%m)"'.4"}' '["alpha","beta"]' alpha \
    || return 1
  grep -q 'no nmap entry for alpha' "$T29_OUT" \
    || { printf 'FAIL: t29/in-set-red: the in-set missing entry did not die LOUD naming the cell — the rerun-credit gate must sit in FRONT of the guard, not replace it\n' >&2; return 1; }
  ! grep -q 'left the changed set' "$T29_OUT" \
    || { printf 'FAIL: t29/in-set-red: the in-set cell announced a stale no-op — membership said IN, the LOUD branch owns this shape\n' >&2; return 1; }
  grep -q '^DOCKER push ' "$T29_LOG" \
    && { printf 'FAIL: t29/in-set-red: pushes ran although alpha had no nmap entry\n' >&2; return 1; }

  # S3 LOUD LAW HOLDS (membership unconfirmed): an empty changed set reaching
  # the belt is a failed output read, never proof the cell may be dropped.
  t29_chain unknown-set-red expect-red '{"beta":"'"$(date +%Y.%m)"'.4"}' '' alpha \
    || return 1
  grep -q 'no nmap entry for alpha' "$T29_OUT" \
    || { printf 'FAIL: t29/unknown-set-red: the belt no-oped on an UNCONFIRMED membership — an empty changed set is a failed read, and only a set that positively excludes the cell may retire it\n' >&2; return 1; }

  # S4 FIRST-FIRE AT THE CELL (D69 seed, cell side): the zero-tag ledger
  # entered the set announced and the ledger step seeded STAMP.1 (executed at
  # t21-A); this walks that seeded entry through the shipped belt and build —
  # free N=1 on an empty registry, the trio published at .1, plain build.
  t29_chain first-fire-green expect-zero '{"alpha":"'"$(date +%Y.%m)"'.1"}' '["alpha"]' alpha DOCKER_MANIFEST_RC=1 DOCKER_CACHE_MANIFEST_RC=1 \
    || return 1
  grep -q 'belt free N=1' "$T29_OUT" \
    || { printf 'FAIL: t29/first-fire-green: the belt did not answer free N=1 for the seeded first-fire entry\n' >&2; return 1; }
  local fpushes; fpushes=$(grep '^DOCKER push ' "$T29_LOG" | sed 's/^DOCKER push //' || true)
  [ "$(printf '%s\n' "$fpushes" | grep -c . || true)" -eq 6 ] \
    || { printf 'FAIL: t29/first-fire-green: the first-fire cell pushed %d tags, expected the six-tag mirror at calendar .1\n' "$(printf '%s\n' "$fpushes" | grep -c . || true)" >&2; return 1; }
  grep -Fqx "acme.example/r/alpha:${today}.1" <<<"$fpushes" \
    && grep -Fqx "forge.invalid/curatedforest/alpha:${today}.1" <<<"$fpushes" \
    || { printf 'FAIL: t29/first-fire-green: the calendar trio is not published at the seeded .1 (pushes: %s)\n' "$fpushes" >&2; return 1; }
  grep -Fq -- '--cache-from' "$T29_LOG" \
    && { printf 'FAIL: t29/first-fire-green: the first-fire cell passed --cache-from although the probe answered no :main\n' >&2; return 1; }

  # S5 STALE MINT: the mint step is a separate job step (staged alone); the
  # stale cell must exit 0 BEFORE sourcing the publish.env the build no-op
  # never wrote, and must create no ledger tag.
  local mbody="$TMP/t29-mint.sh" menvf="$TMP/t29-menv" mout="$TMP/t29-mint-out" mrc=0
  stage_c26_mint build-release "$mbody" "$menvf" '{"beta":"'"$(date +%Y.%m)"'.4"}' '["beta"]' alpha https://forge.invalid/ "$sha" \
    || { printf 'FAIL: t29: the build-release mint step is not stageable for the stale-cell scenario\n' >&2; return 1; }
  local -a MENVS=()
  while IFS= read -r l; do [ -n "$l" ] && MENVS+=("$l"); done < "$menvf"
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t29-mint-outfile" ORDER_LOG="$TMP/t29-mint-log" PATH="$stubs:$PATH" \
      GITHUB_SHA="$sha" "${MENVS[@]}" bash "$mbody" ) >"$mout" 2>&1 || mrc=$?
  [ "$mrc" -eq 0 ] \
    || { printf 'FAIL: t29/stale-mint: the mint step exited %d on the stale cell — the membership gate must exit before the publish.env read (out: %s)\n' "$mrc" "$(tail -3 "$mout")" >&2; return 1; }
  grep -q 'left the changed set between attempts' "$mout" \
    || { printf 'FAIL: t29/stale-mint: the mint step no-oped without announcing the rerun-credit law\n' >&2; return 1; }
  [ -z "$(git -C "$fx" tag -l)" ] \
    || { printf 'FAIL: t29/stale-mint: the stale cell minted a ledger tag anyway: %s\n' "$(git -C "$fx" tag -l | tr '\n' ' ')" >&2; return 1; }

  ok "t29: the rerun-credit law executed over the shipped chain (run 1019) — a stale cell whose name left the fresh changed set no-ops green at belt, build and mint with the announce and zero registry traffic (the frozen-matrix/reresolved-nmap skew can never redden a rerun of a run that already built it), the die-LOUD still names an in-set cell with no nmap entry and an UNCONFIRMED (empty) set never buys the no-op, and the D69 first-fire entry runs cell-side: free N=1 on an empty registry, the six-tag mirror at calendar .1, plain build (the seed itself stays executed at t21-A/t26)"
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
run_leg d12 leg_d12
run_leg d14 leg_d14
run_leg d15 leg_d15
run_leg d22 leg_d22
run_leg d23 leg_d23
run_leg d24 leg_d24
run_leg d25 leg_d25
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
  out=$( cd "$sdir/repo" && env GITHUB_OUTPUT="$outf" EVENT_NAME=workflow_dispatch EVENT_BEFORE= SHA=HEAD BASE_SHA= HEAD_SHA= SELECT="$sel" "${ENVS[@]}" bash "$body" 2>"$TMP/t21-err" ) || rc=$?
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
  *'manifest inspect'*)
    # AD-486 C02: the :cache probe answers separately from :main so the
    # first-fan scenario can fail both independently.
    case "$*" in
      *':cache'*) [ "${DOCKER_CACHE_MANIFEST_RC:-0}" -eq 0 ] || exit "$DOCKER_CACHE_MANIFEST_RC" ;;
      *) [ "${DOCKER_MANIFEST_RC:-0}" -eq 0 ] || exit "$DOCKER_MANIFEST_RC" ;;
    esac ;;
  *'pull'*) [ "${DOCKER_PULL_RC:-0}" -eq 0 ] || exit "$DOCKER_PULL_RC" ;;
  # DOCKER_BUILD_RC gates the BUILD alone — buildx create/use (builder
  # management) fall through to exit 0, so red-build dies at the build line.
  *'buildx build'*|'build '*) [ "${DOCKER_BUILD_RC:-0}" -eq 0 ] || exit "$DOCKER_BUILD_RC" ;;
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
  # Trio byte-freeze + pairing + alphabetical arm order (acme before forge
  # — the delivered-order law; the gap side is the LAST name).
  local pushes; pushes=$(grep '^DOCKER push ' "$log" | sed 's/^DOCKER push //' || true)
  local npush; npush=$(printf '%s\n' "$pushes" | grep -c . || true)
  [ "$npush" -eq 6 ] || { printf 'FAIL: t22: %d docker push lines, expected the six-tag mirror (three per registry)\n' "$npush" >&2; return 1; }
  local cal="${prevy}.6"
  grep -Fqx "acme.example/r/alpha:${cal}" <<<"$pushes" \
    && grep -Fqx "acme.example/r/alpha:latest" <<<"$pushes" \
    && grep -Fqx "acme.example/r/alpha:main" <<<"$pushes" \
    || { printf 'FAIL: t22: the acme trio is not the byte-frozen mirror at the walked N — expected acme.example/r/alpha:{%s,latest,main}, pushes: %s\n' "$cal" "$pushes" >&2; return 1; }
  grep -Fqx "forge.invalid/curatedforest/alpha:${cal}" <<<"$pushes" \
    && grep -Fqx "forge.invalid/curatedforest/alpha:latest" <<<"$pushes" \
    && grep -Fqx "forge.invalid/curatedforest/alpha:main" <<<"$pushes" \
    || { printf 'FAIL: t22: the forge trio is not the byte-frozen mirror at the walked N — expected forge.invalid/curatedforest/alpha:{%s,latest,main}, pushes: %s\n' "$cal" "$pushes" >&2; return 1; }
  local first_forge last_acme
  first_forge=$(grep -n '^DOCKER push forge' "$log" | head -1 | cut -d: -f1)
  last_acme=$(grep -n '^DOCKER push acme' "$log" | tail -1 | cut -d: -f1)
  [ -n "$first_forge" ] && [ -n "$last_acme" ] && [ "$last_acme" -lt "$first_forge" ] \
    || { printf 'FAIL: t22: a forge push precedes an acme push — alphabetical NAME order (acme < forge as delivered); the half-failure gap belongs to the LAST-pushed destination\n' >&2; return 1; }
  local last_curl first_push
  last_curl=$(grep -n '^CURL .*/manifests/' "$log" | tail -1 | cut -d: -f1 || true)
  first_push=$(grep -n '^DOCKER push ' "$log" | head -1 | cut -d: -f1)
  [ -n "$last_curl" ] && [ -n "$first_push" ] && [ "$last_curl" -lt "$first_push" ] \
    || { printf 'FAIL: t22: a belt manifest walk did not finish before the first push (r2 law executed, not just texted)\n' >&2; return 1; }
  local today_reg; today_reg=$(date +%y.%m)
  [ "$today_reg" != "$prevy" ] || { printf 'FAIL: t21 harness: prev-month equals today-month (clock seam), cannot prove the pairing law\n' >&2; return 1; }
  grep -F "${today_reg}." <<<"$pushes" \
    && { printf 'FAIL: t22: the cell pushed a calendar tag dated TODAY while the nmap entry carries the previous month — the registry tag derives from the nmap entry (lossless 20yy reformat, C26-D3 one-date law), never a second date read\n' >&2; return 1; }
  # TWO-TIER CACHE wiring (AD-486 C02 AC1/AC2): the build line is
  # `docker buildx build` carrying the registry :cache export (mode=max,
  # unconditional) plus BOTH import legs when their probes succeed —
  # registry :cache (primary) then inline :main (secondary) — and no
  # --push/--load (the docker driver loads into the dind store, so the fleet
  # push + mint stay byte-unchanged). The :cache/:main probes and the :cache
  # pull all precede the build.
  local buildline build_at cache_probe_at main_probe_at pull_at
  buildline=$(grep -m1 '^DOCKER buildx build ' "$log" | sed 's/^DOCKER buildx build //' || true)
  [ -n "$buildline" ] \
    || { printf 'FAIL: t22: no `docker buildx build` line — the release build must ride buildx to express --cache-to (plain docker build cannot; AD-486 C02 AC1). log: %s\n' "$(tail -5 "$log")" >&2; return 1; }
  grep -Fq -- '--cache-to type=registry,ref=forge.invalid/curatedforest/alpha:cache,mode=max' <<<"$buildline" \
    || { printf 'FAIL: t22: no --cache-to type=registry,...:cache,mode=max — the registry export is unconditional (a first fan creates the cache the next fan reads; mode=max keeps intermediate stages; AD-486 C02 AC1). build: %s\n' "$buildline" >&2; return 1; }
  grep -Fq -- '--cache-from type=registry,ref=forge.invalid/curatedforest/alpha:cache' <<<"$buildline" \
    || { printf 'FAIL: t22: no registry --cache-from on :cache — the primary import leg rides when the :cache probe succeeds (AD-486 C02 AC1). build: %s\n' "$buildline" >&2; return 1; }
  grep -Fq -- '--cache-from forge.invalid/curatedforest/alpha:main' <<<"$buildline" \
    || { printf 'FAIL: t22: no inline --cache-from on :main — the secondary inline source stays (the only cache a first :cache fan can read from the previous publish; AD-486 C02 AC1). build: %s\n' "$buildline" >&2; return 1; }
  grep -Fq -- '--build-arg BUILDKIT_INLINE_CACHE=1' <<<"$buildline" \
    || { printf 'FAIL: t22: the build line exports no inline cache — BUILDKIT_INLINE_CACHE=1 rides the :main import (AD-486 C02 AC1). build: %s\n' "$buildline" >&2; return 1; }
  grep -Eq -- '--push|--load' <<<"$buildline" \
    && { printf 'FAIL: t22: the build line carries --push/--load — the docker driver loads into the dind store so the fleet push + mint stay byte-unchanged (AD-486 C02 AC4). build: %s\n' "$buildline" >&2; return 1; }
  # Flag order: registry --cache-from first, inline --cache-from second,
  # --cache-to last (the C02 Tasks flag-array law), by byte offset.
  local i_reg i_inline i_to
  i_reg=$(printf '%s' "$buildline" | grep -bo -- '--cache-from type=registry' | head -1 | cut -d: -f1 || true)
  i_inline=$(printf '%s' "$buildline" | grep -bo -- '--cache-from forge.invalid/curatedforest/alpha:main' | head -1 | cut -d: -f1 || true)
  i_to=$(printf '%s' "$buildline" | grep -bo -- '--cache-to' | head -1 | cut -d: -f1 || true)
  [ -n "$i_reg" ] && [ -n "$i_inline" ] && [ -n "$i_to" ] && [ "$i_reg" -lt "$i_inline" ] && [ "$i_inline" -lt "$i_to" ] \
    || { printf 'FAIL: t22: cache flag order is not registry-from < inline-from < cache-to (reg=%s inline=%s to=%s; the C02 Tasks flag-array law). build: %s\n' "${i_reg:-none}" "${i_inline:-none}" "${i_to:-none}" "$buildline" >&2; return 1; }
  build_at=$(grep -n '^DOCKER buildx build ' "$log" | head -1 | cut -d: -f1 || true)
  cache_probe_at=$(grep -n '^DOCKER manifest inspect forge.invalid/curatedforest/alpha:cache' "$log" | head -1 | cut -d: -f1 || true)
  main_probe_at=$(grep -n '^DOCKER manifest inspect forge.invalid/curatedforest/alpha:main' "$log" | head -1 | cut -d: -f1 || true)
  pull_at=$(grep -n '^DOCKER pull forge.invalid/curatedforest/alpha:cache' "$log" | head -1 | cut -d: -f1 || true)
  [ -n "$build_at" ] && [ -n "$cache_probe_at" ] && [ -n "$main_probe_at" ] && [ -n "$pull_at" ] \
    && [ "$cache_probe_at" -lt "$build_at" ] && [ "$main_probe_at" -lt "$build_at" ] && [ "$pull_at" -lt "$build_at" ] \
    || { printf 'FAIL: t22: the :cache/:main probes and the :cache pull must all precede the build (cache=%s main=%s pull=%s build=%s; AD-486 C02 AC2)\n' "${cache_probe_at:-none}" "${main_probe_at:-none}" "${pull_at:-none}" "${build_at:-none}" >&2; return 1; }
  # FIRST-FAN (AD-486 C02 AC3): BOTH probes fail (:main and :cache absent) —
  # no --cache-from of either form and no :cache pull, but --cache-to STILL
  # present (the export creates the cache the next fan reads), the six-tag
  # mirror publishes intact, exit 0.
  rm -f "$log"; : > "$log"
  local rc4=0
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t22-out4" ORDER_LOG="$log" DOCKER_BUILD_RC=0 DOCKER_MANIFEST_RC=1 DOCKER_CACHE_MANIFEST_RC=1 \
      CURL_TAKEN='' PATH="$stubs:$PATH" GITHUB_SHA="$sha" "${ENVS[@]}" bash "$body" ) \
    || rc4=$?
  [ "$rc4" -eq 0 ] \
    || { printf 'FAIL: t22: the first-fan scenario exited %d — absent probes must degrade to a cache-to-only build, not die (order log: %s)\n' "$rc4" "$(tail -5 "$log")" >&2; return 1; }
  grep -Fq -- '--cache-from' "$log" \
    && { printf 'FAIL: t22: the first-fan scenario passed --cache-from although both probes answered no — the probe answer decides the import legs (AD-486 C02 AC3)\n' >&2; return 1; }
  grep -q '^DOCKER pull ' "$log" \
    && { printf 'FAIL: t22: the first-fan scenario pulled :cache although the :cache probe failed — the pull rides only behind a successful probe (AD-486 C02 AC2)\n' >&2; return 1; }
  grep -Fq -- '--cache-to type=registry,ref=forge.invalid/curatedforest/alpha:cache,mode=max' "$log" \
    || { printf 'FAIL: t22: the first-fan scenario carries no --cache-to — the export is unconditional so the first fan creates the cache the second fan hits (AD-486 C02 AC3/D7)\n' >&2; return 1; }
  local npush4; npush4=$(grep -c '^DOCKER push ' "$log" || true)
  [ "$npush4" -eq 6 ] \
    || { printf 'FAIL: t22: the first-fan scenario pushed %d tags, expected the six-tag mirror (the cache probes are its only difference from the green path)\n' "$npush4" >&2; return 1; }
  # PULL-TOLERANCE (AD-486 C02 Tasks, moby#39003): the :cache probe succeeds
  # but the :cache pull fails — the sanctioned `|| true` silencer keeps the
  # build alive with the registry --cache-from leg the probe already decided.
  rm -f "$log"; : > "$log"
  local rc5=0
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t22-out5" ORDER_LOG="$log" DOCKER_BUILD_RC=0 DOCKER_PULL_RC=1 \
      CURL_TAKEN='' PATH="$stubs:$PATH" GITHUB_SHA="$sha" "${ENVS[@]}" bash "$body" ) \
    || rc5=$?
  [ "$rc5" -eq 0 ] \
    || { printf 'FAIL: t22: a failed :cache pull killed the step (exit %d) — the pull is tolerated-failure (|| true), the probe already decided the import flag (AD-486 C02 Tasks; moby#39003). log: %s\n' "$rc5" "$(tail -5 "$log")" >&2; return 1; }
  grep -Fq -- '--cache-from type=registry,ref=forge.invalid/curatedforest/alpha:cache' "$log" \
    || { printf 'FAIL: t22: the registry --cache-from leg dropped although its probe succeeded — a failed pull must not remove the flag the probe decided (AD-486 C02 AC2)\n' >&2; return 1; }
  # RED-BUILD (AD-486 C02 AC6): a failed build must fail the STEP (no silencer
  # between the build and the mint — the mint step never runs because this
  # step dies), and the failure lands at the buildx build line, not at builder
  # management (DOCKER_BUILD_RC gates the build alone).
  rm -f "$log"; : > "$log"
  local rc2=0
  ( cd "$fx" && env GITHUB_OUTPUT="$TMP/t22-out2" ORDER_LOG="$log" DOCKER_BUILD_RC=1 \
      CURL_TAKEN='' PATH="$stubs:$PATH" GITHUB_SHA="$sha" "${ENVS[@]}" bash "$body" ) \
    || rc2=$?
  [ "$rc2" -ne 0 ] \
    || { printf 'FAIL: t22: a FAILED docker build still exited 0 — a silencer between build and push turns an unpublished calendar tag into a green lie (and the mint step would then bank credit for nothing)\n' >&2; return 1; }
  grep -q '^DOCKER buildx build ' "$log" \
    || { printf 'FAIL: t22: the red-build scenario died before the buildx build line — DOCKER_BUILD_RC must gate the build, not buildx create/use (AD-486 C02 AC6). log: %s\n' "$(tail -5 "$log")" >&2; return 1; }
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
  ok "t22: executed belt+order on stub shims — belt walks finish before the first push, both sides walked (the ledger N advanced 20prev.5 -> pushed prev.6), the six pushes are the byte-frozen :yy.mm.N/:latest/:main trio per registry in alphabetical NAME order (acme before forge — the last-pushed name carries the gap), the calendar tag pairs the nmap entry (no second clock read), the buildx build carries the two-tier registry cache (AD-486 C02: --cache-to type=registry,...:cache,mode=max unconditional, registry :cache --cache-from primary + inline :main --cache-from secondary with BUILDKIT_INLINE_CACHE=1 when their probes succeed, flag order registry-from<inline-from<cache-to, no --push/--load, the :cache/:main probes and :cache pull all before the build; a failed :cache pull is tolerated; the first fan with both probes failing carries --cache-to alone and still publishes the six-tag mirror), a failed build fails the step at the buildx line with zero pushes, and a cell without its nmap entry dies LOUD [C26-D2/D3; AD-486 C02 AC1-AC6; order law; 2026-12-10 enumeration-only]"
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
import os, re, sys, yaml
wf, job, body_out, env_out, nmap, changed, cell, server, sha = sys.argv[1:10]
jobs = (yaml.safe_load(open(wf)) or {}).get('jobs') or {}
temp = os.path.join(os.path.dirname(os.path.abspath(body_out)), 'runner-temp')
os.makedirs(temp, exist_ok=True)
# Fleet era, enumeration-only (owner rulings 2026-12-09/10): the working
# chain is the steps that drive the fleet — resolve/belt/push are
# `container-push-fleet.sh` verb calls whose docker/curl work lives in the
# script (copied into the staged repo by every caller); the toJSON filter
# step stays OUT of the chain (the harness writes a fixture pairs file —
# zero names would be the resolve-RED shape, which t28 covers separately).
chain = [s for s in (jobs.get(job) or {}).get('steps') or []
         if isinstance(s, dict)
         and ('docker' in str(s.get('run') or '') or 'curl' in str(s.get('run') or '')
              or 'container-push-fleet.sh' in str(s.get('run') or ''))]
if not any('container-push-fleet.sh push' in str(s.get('run') or '')
           or 'docker push' in str(s.get('run') or '') for s in chain):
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
        if 'runner.temp' in expr:
            return temp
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
# The runner delivers these in production; the fleet script reads them from
# the environment (mirror's derivation law), so the staging supplies them.
# The fixture pairs file is an ENUMERATED fleet (owner ruling 2026-12-10:
# zero names is resolve-RED, and t28 covers that shape) — the chain runs a
# two-destination fleet named acme (external registry base, bearer-class to
# keep the token dance executed) and forge (the keyword form, last in the
# alphabetical order whose gap law t22 pins).
env['RUNNER_TEMP'] = temp
env['GITHUB_SERVER_URL'] = server.rstrip('/')
with open(os.path.join(temp, 'container-pairs.json'), 'w') as f:
    f.write('{"PUSH_CONTAINER_ACME_AUTH": "bearer", "PUSH_CONTAINER_ACME_REGISTRY": '
            '"acme.example/r", "PUSH_CONTAINER_ACME_TOKEN": "stubpat", '
            '"PUSH_CONTAINER_FORGE_REGISTRY": "forge", "PUSH_CONTAINER_FORGE_TOKEN": "stubpat"}')
with open(os.path.join(temp, 'chart-pairs.json'), 'w') as f:
    f.write('{"PUSH_CHART_FORGE_REGISTRY": "forge", "PUSH_CHART_FORGE_TOKEN": "stubpat", '
            '"PUSH_CHART_FORGE_TYPE": "helm"}')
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
# {10,60,60,10} job map — the owner fail-early ruling 2026-12-04 set
# build-release at 10 and its raise-as-needed clause moved it to 30, then
# to 45, on 2026-12-08, then to 60 on 2026-12-23 (AD-486 C01: a cold release
# cell that needs the full hour is cut at 45 by neither ceiling — the runner's
# own runner.timeout moves level with it, g7's tenth class): runs 607/608 died
# mid-upload at 600 s and run 609
# spent the full 30 and died at 1800 s (the cold coder-workspace rebuild
# is a ~30 min WAN upload; run 454's six kills at the old workflow-wide 30
# stand as the lane's older evidence, and the per-object ledger re-covers
# every early cancel) — AD-485 (owner ruling 2026-12-23, batched round
# 2026-12-24) raised both build lanes to 60, superseding the PR-lane
# byte-frozen 30 — and step-level 3 on exactly 3 diag + 2 leg guards —
# never on the two output-writing steps (#1715 drops a timeout-killed step's
# GITHUB_OUTPUT writes). C18 removed the toggle steps this leg used to sweep
# first; the grid itself stands (C17-A3).
leg_t19() {
  [ -f "$WF" ] || { printf 'FAIL: t19: %s does not exist\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}
TIME = {'detect-changes': 10, 'build-release': 60, 'build-pr': 60, 'lane-complete': 10}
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
  ok "t19: the timeout grid on this lane — job timeouts exactly {detect-changes 10, build-release 60, build-pr 60, lane-complete 10} (the C26 fold changes no job count; owner fail-early ruling 2026-12-04 set the release lane at 10, its raise-as-needed clause moved it to 30 then 45 on 2026-12-08 and to 60 on 2026-12-23 (AD-486 C01, level with the runner's own runner.timeout) — runs 607/608 died mid-upload at 600 s, run 609 spent the full 30 and died at 1800 s, the cold coder-workspace rebuild being a ~30 min WAN upload — run 454's six mid-transfer kills at the old workflow-wide 30 stand as the lane's older evidence, the per-object ledger re-covers every early cancel — AD-485 raised both build lanes to 60, superseding the PR-lane byte-frozen 30), step-level 3 lands on exactly the 3 diag + 2 leg-guard steps, and the C26 nmap-ledger and tag-mint steps wear no step bound (pattern-detected, C17-A3) [C17 AC4; C18 grid-only; C26 re-aim; 2026-12-08 raise legs; AD-486 C01 AC1; AD-485 C01]"
}

# --- t30: no stale 45/30 ceiling survives AD-485 C01 (AC3 grep shape) -----------
# Current-value statements only: historical run narrative (runs 607/608/609/622
# dying at 600 s / 1800 s) may stay, every present-tense ceiling must read 60.
# builder-bootstrap and renovate get prose only (Q2): no timeout-minutes is
# added to either, and their stale 45m/30-minute wording is gone.
leg_t30() {
  if ! python3 - "$WF" charts/forgejo-runner/templates/secret-runner.yaml .forgejo/workflows/renovate.yaml .forgejo/workflows/builder-bootstrap.yaml <<'PY'
import re, sys

def need(cond, msg):
    if not cond:
        print(f'FAIL: t30: {msg}', file=sys.stderr)
        sys.exit(1)

bc, secret, renovate, bootstrap = (open(p).read() for p in sys.argv[1:5])

for pat in (r'timeout-minutes:\s*(45|30)\b', r'gets 45 minutes', r'\bAt 45\b',
            r'stays at 30', r'byte-frozen'):
    need(not re.search(pat, bc), f'build-containers.yaml still carries the stale ceiling {pat!r} — AD-485 C01 reads 60 everywhere current')
need(re.search(r'gets 60 minutes', bc) and re.search(r'\bAt 60\b', bc),
     'build-containers.yaml header does not state the 60-minute current value')
need(re.search(r'^\s*timeout: 60m\s*$', secret, re.M),
     'secret-runner.yaml has no `timeout: 60m` line')
need('60m' in secret, 'secret-runner.yaml comment does not name 60m as the highest job ceiling')
for pat in (r'^\s*timeout: (45m|30m)\s*$',):
    need(not re.search(pat, secret, re.M), f'secret-runner.yaml still carries the stale ceiling {pat!r}')
need(re.search(r'^\s*shutdown_timeout: 240s\s*$', secret, re.M),
     'secret-runner.yaml shutdown_timeout moved off 240s — the drain bound is independent of the job ceiling')
for name, text in (('renovate.yaml', renovate), ('builder-bootstrap.yaml', bootstrap)):
    need('timeout-minutes' not in text, f'{name} gained a timeout-minutes — the runner ceiling bounds it by design (Q2)')
    need('45m' not in text and '30-minute' not in text,
         f'{name} still carries stale 45m/30-minute ceiling wording')
    need(re.search(r'60(-minute|m)\b', text), f'{name} does not state the 60-minute runner ceiling')
PY
  then
    return 1
  fi
  ok "t30: no stale 45/30 ceiling remains — build-containers header and grid read 60, secret-runner timeout is 60m (shutdown_timeout 240s untouched), renovate/builder-bootstrap prose reads 60 with no timeout-minutes added [AD-485 C01 AC3]"
}

# --- t31: release lane is `docker buildx build` with the two-tier registry
# cache (AD-486 C02) --
# The release build step carries the unconditional --cache-to type=registry,...
# :cache,mode=max export, the probe-gated :cache --cache-from (primary) and the
# inline :main --cache-from (secondary); no --push anywhere in build-release
# (the fleet script publishes). build-pr stays plain `docker build -t` with no
# cache flags at all.
leg_t31() {
  [ -f "$WF" ] || { printf 'FAIL: t31: %s does not exist\n' "$WF" >&2; return 1; }
  if ! python3 - "$WF" <<'PY'
import re, sys, yaml

jobs = (yaml.safe_load(open(sys.argv[1])) or {}).get('jobs') or {}

def need(cond, msg):
    if not cond:
        print(f'FAIL: t31: {msg}', file=sys.stderr)
        sys.exit(1)

def code(step):
    return '\n'.join(ln for ln in str(step.get('run') or '').splitlines()
                     if not ln.strip().startswith('#'))

def steps_of(job):
    return [s for s in (jobs.get(job) or {}).get('steps') or [] if isinstance(s, dict)]

rel = steps_of('build-release')
build_steps = [s for s in rel if 'docker buildx build' in code(s)]
need(len(build_steps) == 1, f'{len(build_steps)} build-release steps run `docker buildx build`, expected exactly one (AD-486 C02)')
rel_code = '\n'.join(code(s) for s in rel)
need(not re.search(r'(?<!\S)docker build(?!x)', rel_code),
     'build-release still runs a plain `docker build` — the release lane is buildx-only for the registry cache (AD-486 C02)')
need(re.search(r'--cache-to ["\']?type=registry,ref=[^\s"\']*:cache,mode=max', rel_code),
     'build-release carries no `--cache-to type=registry,ref=...:cache,mode=max`')
cache_to_lines = [ln for ln in rel_code.splitlines() if '--cache-to' in ln]
need(cache_to_lines and all('$' in ln and 'ghcr' not in ln for ln in cache_to_lines),
     f'--cache-to ref must derive from the instance-registry variable ($probe_base/$inst_host), never a ghcr literal: {cache_to_lines}')
need(re.search(r'--cache-from ["\']?type=registry,ref=[^\s"\']*:cache', rel_code) and ':main' in rel_code,
     'build-release lost the probe-gated :cache --cache-from registry import or the inline :main import')
need('docker manifest inspect' in rel_code,
     'build-release lost the :main existence probe gating the --cache-from import')
need('--push' not in rel_code,
     'build-release carries --push — the image must stay local for container-push-fleet.sh')

pr = steps_of('build-pr')
pr_code = '\n'.join(code(s) for s in pr)
need('docker build -t' in pr_code and 'docker buildx' not in pr_code,
     'build-pr is not the plain `docker build -t` lane (AD-485 C04: PR cache flags stay out)')
need('--cache-from' not in pr_code and '--cache-to' not in pr_code,
     'build-pr gained cache flags — the registry cache is release-lane only')
PY
  then
    return 1
  fi
  ok "t31: release lane is `docker buildx build` with instance-registry --cache-to type=registry,...:cache,mode=max, probe-gated :cache --cache-from (primary) and inline :main --cache-from (secondary) retained, no --push; build-pr stays plain `docker build -t` with no cache flags [AD-486 C02; AD-485 C04 spelling]"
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
run_leg t25 leg_t25
run_leg t26 leg_t26
run_leg t27 leg_t27
run_leg t28 leg_t28
run_leg t29 leg_t29
run_leg t30 leg_t30
run_leg t31 leg_t31

if [ "$FAILED" -eq 0 ]; then
  printf 'PASS: forgejo-build-containers checks (%d ok)\n' "$checks"
else
  printf 'FAIL: forgejo-build-containers checks (%d ok, %d failed)\n' "$checks" "$FAILED"
  exit 1
fi
