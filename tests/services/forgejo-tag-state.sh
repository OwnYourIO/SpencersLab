#!/usr/bin/env bash
# Executed contract suite for scripts/forgejo-tag-state.sh (cf-159 C23; the
# D66 tag law as executable pins — DECISIONS D67 naming grammar + derive-
# latest, D68 helper home, D69 counters, D70 peel law, D71 seeding posture,
# D74 coder templates join). Every leg runs REAL git against scratch repos
# under /tmp/opencode (plus a scratch bare remote): zero network, zero
# touches to this repo's refs. The D67 mechanics were MEASURED at plan time
# and the suite re-measures the trap inside the derive-latest leg: plain lex
# sort picks 2026.9.2 over 2026.12.1, which is exactly why the mechanism is
# `git tag -l '<ns>/*' --sort=-version:refname | head -1` and why a grammar
# filter must run BEFORE head -1 (a measured foreign-shaped tag sorts first).
#
# Contract under test (the chunk's Tasks section + D68; the invocation shape
# follows the scripts/forgejo-container-detect.sh precedent — subcommand,
# positional args, env only where the chunk names one):
#   latest <NS>            NS also accepted via env NS (the chunk's
#                          "env/arg"). stdout EXACTLY two lines:
#                          `tag=<newest grammar-valid tag>` and `sha=<that
#                          tag peeled via ^{commit}>`; empty lineage answers
#                          the same two lines with empty values and rc 0
#                          (first-fire doctrine, not an error). Foreign-shaped
#                          tags under the prefix are ignored (grammar match
#                          only); the prefix ref itself is never matched.
#   next-version <NS>      env STAMP=Y.M required (unpadded month — the
#                          build-charts stamp law; env precedent: detect's
#                          next-n reads env YYMM). Ledger (Y,M,n) with
#                          (Y,M)==STAMP -> Y.M.(n+1); older ledger ->
#                          STAMP.1; ledger AHEAD of the stamp -> die LOUD
#                          (never-walk-backwards, D69); empty ledger -> exit
#                          3 + announce "no ledger, caller decides" — NOT
#                          STAMP.1 (D68: the chart bump falls back to the
#                          tree walk; bootstrap is the seeding path, D71).
#   changed <root> <HEAD>  root in {charts,containers,templates}; enumerate
#                          the root's DNS-safe item dirs carrying the lane's
#                          gate file (Chart.yaml / Dockerfile / main.tf);
#                          per object derive-latest + path-scoped `git diff
#                          --name-only <peel> HEAD -- <root>/<obj>`; non-empty
#                          -> in set; tag-less object IN the set with the
#                          "no tag" first-fire announce; an unresolvable peel
#                          dies LOUD naming the tag (the C14 marker-resolver
#                          orphan posture — never a silent drop). stdout is
#                          EXACTLY one sorted JSON array line; the empty set
#                          is the ["none"] sentinel (C16 AC5), never bare [].
#   mint <NS> <version> <sha>
#                          compose NS/version, grammar-check the FULL name
#                          BEFORE git (the forbidden object-path names are
#                          un-mintable because the third component must be a
#                          numeric triple — D67). Tag exists locally: peel
#                          must equal the expected sha (green announce) else
#                          die naming both. Else create LIGHTWEIGHT (D70
#                          note: pure pointers; both peel under ^{commit}),
#                          push refs/tags/<name>; on push failure fetch the
#                          ref from origin: remote peel equal -> skip-green
#                          with the "already-published credit" announce,
#                          divergent -> die naming local and remote (the C14
#                          divergence posture). No force verb anywhere (AC3).
#
# AC trace: AC1 = every executed leg + TAG_STATE_SCRIPT retarget; AC2 = d1 +
# tooth x1; AC3 = s2 + m1..m5; AC4 = g2 + g3 + g4; AC5 = c1/c3/c6; AC6 is the
# forgejo-build-charts.sh fence (its t45 roster gain rides the dev landing —
# not this file); AC7 = the aislop gate on both new files. Teeth, one per
# subcommand: x1 lex-sort flip -> reddens d1, x2 grammar-less mint -> g2,
# x3 backwards-walking next-version -> n4, x4 silent-drop changed -> c3,
# x5 unpeeled latest -> p1 (each proven ON the mutation, per the t45 law that
# a probe which cannot bite proves nothing).
#
# RED-FIRST history (C23 r1 Nit-1 re-truth, landed by the C24 test wave): the
# suite was authored before scripts/forgejo-tag-state.sh existed and halted at
# s1 naming it; the helper landed at ea9891f44 and the suite runs green since.
# The C24 wave adds the two r1-minor legs (s2's plus-prefixed-refspec ban and
# n6's padded-ledger decimal coercion), 32 ok -> 33. Every executed leg's
# FAIL message states what the helper must do, so a missing or half-built
# helper reads as a contract statement, not a stack trace.
# The C28 wave adds c8 (33 -> 34): the cmd_changed mask — `[ -n "$(git diff
# …)" ]` hands git's 128 to the TEST, so a base whose tree the store cannot
# read silently DROPS the object green. The ruled fix is the standalone
# assignment (the containers lane's forgejo-container-detect.sh:93 shape, the
# coder lane's l13 twin); c8 is DESIGNED-RED until the dev fold lands it, and
# TAG_STATE_SCRIPT=<fixed copy> proves the leg's green fitness.
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-tag-state.sh
# Env: TAG_STATE_SCRIPT=<path> retargets the helper (mutation review).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SCRIPT="${TAG_STATE_SCRIPT:-scripts/forgejo-tag-state.sh}"
case "$SCRIPT" in
  /*) ;;
  *) SCRIPT="$PWD/$SCRIPT" ;;  # legs run the helper from scratch cwds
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

# --- harness ----------------------------------------------------------------
# A scratch repo is always identity-configured and signature/hermetic off the
# operator's config: the suite's verdicts must not depend on the machine's
# gpg or default-branch settings.
newtmp() {
  mktemp -d "/tmp/opencode/forgejo-tag-state-$1.XXXXXX" \
    || { printf 'FAIL: harness could not stage the scratch dir (%s)\n' "$1" >&2; exit 1; }
}

init_repo() { # init_repo <dir> [bare]
  local d="$1"
  if [ "${2:-}" = bare ]; then
    git init -q --bare "$d"
    return
  fi
  git init -q "$d"
  git -C "$d" config user.email suite@example.invalid
  git -C "$d" config user.name suite
  git -C "$d" config commit.gpgsign false
  git -C "$d" config tag.gpgsign false
}

commit_file() { # commit_file <dir> <path> <msg> — append one line, commit
  local d="$1"
  printf 'x\n' >> "$d/$2"
  git -C "$d" add -A
  git -C "$d" commit -qm "$3"
}

# hs <script> <workdir> <out-prefix> [ENV=VAL ...] -- [args...]
# Runs the helper (or a stub) with cwd in the workdir, capturing stdout,
# stderr, and the exit code — the machine-channel split this suite asserts
# leg by leg. Empty env arrays keep `env` argv-clean under set -u.
hs() {
  local script="$1" wd="$2" out="$3"; shift 3
  local envs=()
  while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do envs+=("$1"); shift; done
  [ "${1:-}" = "--" ] && shift
  local rc=0
  ( cd "$wd" && env ${envs[@]+"${envs[@]}"} bash "$script" "$@" ) \
    >"$out.out" 2>"$out.err" || rc=$?
  printf '%s' "$rc" > "$out.rc"
  cat "$out.out" "$out.err" > "$out.log"
}

rc_of()  { cat "$1.rc"; }
out_of() { cat "$1.out"; }
err_of() { cat "$1.err"; }

# tag_field <out-prefix> <key> — parse one `key=value` stdout line.
tag_field() {
  grep "^$2=" "$1.out" | head -1 | cut -d= -f2-
}

# --- s1: the helper exists and is script-class bash ---------------------------
# The t45 script-family law (C02 AC6, D2): exactly one `set -eu` line and NO
# pipefail line — the workflows wrap the call in their own `set -euo
# pipefail` run blocks, the script class stays `set -eu`. RED-FIRST halt
# point #1: before the C23 dev wave this leg names the missing helper.
[ -f "$SCRIPT" ] || fail "s1: $SCRIPT does not exist (C23: the ONE tag-state helper — latest/next-version/changed/mint per D67/D68 — must land before this suite can run)"
bash -n "$SCRIPT" || fail "s1: bash -n rejected $SCRIPT"
head -n 1 "$SCRIPT" | grep -qx '#!/usr/bin/env bash' \
  || fail "s1: $SCRIPT is not shebanged '#!/usr/bin/env bash' (the scripts/ family head, mirror-push.sh)"
[ "$(grep -c '^set -eu$' "$SCRIPT")" = 1 ] \
  || fail "s1: $SCRIPT must carry exactly one column-0 'set -eu' line (the script-class law the t45 battery pins for every scripts/ member)"
[ "$(grep -c 'set -euo pipefail' "$SCRIPT")" = 0 ] \
  || fail "s1: $SCRIPT carries a 'set -euo pipefail' line — the script class stays set -eu (pipefail is the workflow run-block's, C02 AC6)"
ok "s1: $SCRIPT exists, parses, shebang + script-class set lines (exactly one 'set -eu', zero pipefail)"

# --- s2: toolset law + zero-force law (AC3 belt) ------------------------------
# The runner has git + coreutils + grep -E and NO jq/python (the container-
# detect header law), so the helper must stay usable from every lane. The
# zero-force scan is the file-wide grammar of D54/D66: no force-with-lease,
# no --force, no -f flag on any push line, and no plus-prefixed refspec (the
# '+HEAD:…'/' +refs/…' spellings force an update without the word). Comment
# lines are stripped before the toolset scan (a header citing the no-python
# law is prose, not a python call; the mint header's lightweight/force
# rationale rides comments too).
[ "$(grep -cE -- '--force|force-with-lease' "$SCRIPT")" = 0 ] \
  || fail "s2: $SCRIPT names a force push — tags are immutable (D66 ruling 1: zero new force spellings, AC3)"
if grep -E 'git push' "$SCRIPT" | grep -qE '(^|[[:space:]])-f([[:space:]]|$)'; then
  fail "s2: a 'git push' line in $SCRIPT carries a -f flag — never force (AC3)"
fi
# C23 r1 Minor-1: the force law bans the BEHAVIOR, and a plus-prefixed refspec
# ('+HEAD:refs/…', '+refs/…') forces an update without ever spelling the word
# — the battery must see that spelling too.
if grep -E 'git push' "$SCRIPT" | grep -qE '\+[A-Za-z0-9_./-]'; then
  fail "s2: a 'git push' line in $SCRIPT carries a plus-prefixed refspec — force by spelling (D66 ruling 1, AC3)"
fi
if grep -vE '^[[:space:]]*#' "$SCRIPT" | grep -qE '\b(jq|python3?)\b'; then
  fail "s2: $SCRIPT invokes jq or python outside comments — the runner ships neither (the container-detect toolset law: git + coreutils + grep -E)"
fi
grep -qi 'lightweight' "$SCRIPT" \
  || fail "s2: $SCRIPT never records the LIGHTWEIGHT-tag choice — the C23 dev note requires the header to carry it with the why (pure pointers; ^{commit} peels both kinds, cr's release tags are a different family)"
ok "s2: zero force spellings file-wide (--force/-f flags AND plus-prefixed refspecs), zero jq/python invocations, the lightweight-tag rationale recorded (D66/D70, container-detect toolset law; C23 r1 Minor-1)"

# --- g1: the grammar accept matrix, minted for real ---------------------------
# All three lane roots, minted end-to-end against a scratch bare remote:
# create (LIGHTWEIGHT) + push. containers/<x>/<26.12.7> proves the grammar
# is [0-9]+ per component (the bootstrap normalizes yy.mm.N to 4-digit,
# D71, but the grammar itself is width-free).
leg_g1() {
  local s; s=$(newtmp g1)
  init_repo "$s/work"; init_repo "$s/remote.git" bare
  mkdir -p "$s/work"
  commit_file "$s/work" a.txt one
  git -C "$s/work" remote add origin "$s/remote.git"
  local sha; sha=$(git -C "$s/work" rev-parse HEAD)
  local ns ver full
  for pair in 'charts/x|2026.12.1' 'containers/y|26.12.7' 'templates/z|2027.1.1'; do
    ns="${pair%%|*}"; ver="${pair#*|}"; full="$ns/$ver"
    hs "$SCRIPT" "$s/work" "$s/mint" -- mint "$ns" "$ver" "$sha"
    [ "$(rc_of "$s/mint")" = 0 ] \
      || { printf 'FAIL: g1: mint %s exited %s — grammar-valid names must mint green (announces ride stderr, stdout stays the machine channel) — see %s\n' "$full" "$(rc_of "$s/mint")" "$s/mint.log" >&2; return 1; }
    [ "$(git -C "$s/work" rev-parse "refs/tags/$full")" = "$sha" ] \
      || { printf 'FAIL: g1: local refs/tags/%s is not %s — mint must create the tag at the EXACT peel sha (lightweight pointer)\n' "$full" "$sha" >&2; return 1; }
    [ "$(git -C "$s/work" cat-file -t "refs/tags/$full")" = commit ] \
      || { printf 'FAIL: g1: refs/tags/%s is not a lightweight tag (cat-file -t %s, expected commit) — the C23 note ships LIGHTWEIGHT tags\n' "$full" "$(git -C "$s/work" cat-file -t "refs/tags/$full")" >&2; return 1; }
    [ "$(git --git-dir "$s/remote.git" rev-parse "refs/tags/$full^{commit}")" = "$sha" ] \
      || { printf 'FAIL: g1: the scratch remote never received refs/tags/%s — mint must push refs/tags/<name> to origin\n' "$full" >&2; return 1; }
  done
  rm -rf "$s"
  ok "g1: accept matrix minted for real — charts/x/2026.12.1, containers/y/26.12.7 (width-free digits), templates/z/2027.1.1 (D74 coder states): lightweight local tag at the exact sha + landed on the bare remote"
}
leg_g1 || fail "g1: see the g1 detail above"

# --- g2: the grammar reject matrix — the guard fires BEFORE git (AC4) ---------
# Every row the chunk names: the forbidden object paths (NS=charts + ver=x
# composes the D/F-forbidden object-path name charts/x — it is un-mintable
# because the third component is not a numeric triple), the singulars
# (NS=charts + empty version), trailing slash, word version, 2- and
# 4-component versions, uppercase, underscore dns, dotted traversal, and a
# signed component. Per row: rc != 0, stderr names the offending candidate
# (the chunk: "grammar reject names the name"), ZERO tags created locally,
# ZERO refs pushed.
leg_g2() {
  local s; s=$(newtmp g2)
  init_repo "$s/work"; init_repo "$s/remote.git" bare
  commit_file "$s/work" a.txt one
  git -C "$s/work" remote add origin "$s/remote.git"
  local sha; sha=$(git -C "$s/work" rev-parse HEAD)
  local rows=(
    'charts|x|charts/x'
    'charts||charts/'
    'containers|x|containers/x'
    'templates|x|templates/x'
    'charts/x||charts/x/'
    'charts/x|latest|charts/x/latest'
    'charts/x|2026.12|charts/x/2026.12'
    'charts/x|2026.12.1.4|charts/x/2026.12.1.4'
    'Charts/x|2026.12.1|Charts/x/2026.12.1'
    'charts/a_b|2026.12.1|charts/a_b/2026.12.1'
    'charts/../../x|1.0.0|charts/../../x/1.0.0'
    'containers/x|2026.12.-1|containers/x/2026.12.-1'
  )
  local row ns ver expect needle
  for row in "${rows[@]}"; do
    ns="${row%%|*}"; row="${row#*|}"; ver="${row%%|*}"; expect="${row#*|}"
    hs "$SCRIPT" "$s/work" "$s/rej" -- mint "$ns" "$ver" "$sha"
    [ "$(rc_of "$s/rej")" != 0 ] \
      || { printf 'FAIL: g2: mint of the forbidden name %s exited 0 — the D67 grammar guard must reject it BEFORE git (an accepted object-path name is the D/F bug class, AC4) — see %s\n' "$expect" "$s/rej.log" >&2; return 1; }
    needle="$expect"; [ -n "$ver" ] || needle="$ns"  # an empty version composes a trailing-slash name; naming the NS half is the honest floor
    grep -qF "$needle" "$s/rej.err" \
      || { printf 'FAIL: g2: the reject of %s did not name the offending candidate (the chunk: grammar reject names the name) — stderr: %s\n' "$expect" "$(err_of "$s/rej")" >&2; return 1; }
    if [ "$(git -C "$s/work" tag -l | wc -l | tr -d ' ')" != 0 ]; then
      printf 'FAIL: g2: a tag appeared after rejecting %s — the guard must gate the create AND the push (nothing may reach either side)\n' "$expect" >&2; return 1
    fi
    if [ -n "$(git --git-dir "$s/remote.git" for-each-ref)" ]; then
      printf 'FAIL: g2: the bare remote received a ref from the rejected mint of %s\n' "$expect" >&2; return 1
    fi
  done
  rm -rf "$s"
  ok "g2: reject matrix holds — object paths, singular residue, trailing slash, non-numeric/2-/4-component versions, uppercase, underscore dns, dotted traversal, signed component: all die at the guard naming the candidate, zero tags on either side (D67, AC4)"
}
leg_g2 || fail "g2: see the g2 detail above"

# --- g3: the git D/F fatality behind the guard, MEASURED (AC4) ----------------
# D67 measured this in a scratch repo (git enforces the D/F law itself); the
# leg re-measures it so the suite documents WHY the object paths are
# forbidden-tag names: minting charts/<name> with children existing is a git
# fatal, not a policy preference. Runs raw git — no helper involved.
leg_g3() {
  local s; s=$(newtmp g3)
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  git -C "$s/work" tag charts/home-assistant/2026.10.15
  local rc=0
  git -C "$s/work" tag charts/home-assistant HEAD 2>"$s/obj.err" || rc=$?
  [ "$rc" != 0 ] \
    || { printf 'FAIL: g3: git ACCEPTED the object-path tag charts/home-assistant with children present — the fixture premise died (git version %s): the D67 D/F law must hold or the forbidden-name rule needs re-ruling\n' "$(git --version)" >&2; return 1; }
  grep -qE 'cannot lock ref|exists' "$s/obj.err" \
    || { printf 'FAIL: g3: the D/F rejection was not the ref-lock fatal (%s) — see %s\n' "$(head -1 "$s/obj.err")" "$s/obj.err" >&2; return 1; }
  rc=0
  git -C "$s/work" tag charts HEAD 2>"$s/sing.err" || rc=$?
  [ "$rc" != 0 ] \
    || { printf 'FAIL: g3: git ACCEPTED the singular tag charts — same D/F class (measured 2026-12-04 for the singulars too)\n' >&2; return 1; }
  rm -rf "$s"
  ok "g3: measured the git-enforced D/F law — charts/<name> and the singular charts both die 'cannot lock ref' with children present (the fatality the grammar guard front-runs, D67/AC4)"
}
leg_g3 || fail "g3: see the g3 detail above"

# --- g4: mint classifies a D/F collision LOUDLY -------------------------------
# The pathological state: an object-path tag already exists (legal while the
# object has no children — a pre-tag-era lane could have minted one). The
# composed name charts/a/2026.12.1 is grammar-VALID, so the guard passes and
# git's ref-lock fatal arrives at create time; mint must still die LOUD
# naming the tag — never green, never a silent skip.
leg_g4() {
  local s; s=$(newtmp g4)
  init_repo "$s/work"; init_repo "$s/remote.git" bare
  commit_file "$s/work" a.txt one
  git -C "$s/work" remote add origin "$s/remote.git"
  git -C "$s/work" tag charts/a HEAD
  local sha; sha=$(git -C "$s/work" rev-parse HEAD)
  hs "$SCRIPT" "$s/work" "$s/df" -- mint charts/a 2026.12.1 "$sha"
  [ "$(rc_of "$s/df")" != 0 ] \
    || { printf 'FAIL: g4: mint went GREEN while git could not even lock refs/tags/charts/a/2026.12.1 under the existing charts/a object-path ref — the ref-lock class must die loud (see %s)\n' "$s/df.log" >&2; return 1; }
  grep -qF 'charts/a/2026.12.1' "$s/df.log" \
    || { printf 'FAIL: g4: the D/F-collision death never named charts/a/2026.12.1 — the lane must be able to see which tag died — %s\n' "$(err_of "$s/df")" >&2; return 1; }
  rm -rf "$s"
  ok "g4: mint classifies the git ref-lock collision — non-zero exit naming charts/a/2026.12.1 (grammar-valid name, pathological tree: the guard cannot pre-see it, so mint's own verdict is loud)"
}
leg_g4 || fail "g4: see the g4 detail above"

# --- d1: derive-latest, the month-rollover trap MEASURED (AC2) ----------------
# The D67 fixture: 2026.9.2 / 2026.10.15 / 2026.12.1. The leg first measures
# the trap itself with raw git (version-sort head = 2026.12.1, plain lex
# tail = 2026.9.2) so the suite documents WHY version sort is mandatory,
# then pins the helper's answer to the version-sort truth.
leg_d1() {
  local s; s=$(newtmp d1)
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  git -C "$s/work" tag charts/a/2026.9.2
  commit_file "$s/work" a.txt two
  git -C "$s/work" tag charts/a/2026.10.15
  commit_file "$s/work" a.txt three
  git -C "$s/work" tag charts/a/2026.12.1
  local vsort lex
  vsort=$(git -C "$s/work" tag -l 'charts/a/*' --sort=-version:refname | head -1)
  lex=$(git -C "$s/work" tag -l 'charts/a/*' | LC_ALL=C sort | tail -1)
  [ "$vsort" = charts/a/2026.12.1 ] \
    || { printf 'FAIL: d1: --sort=-version:refname head -1 answered %s, expected charts/a/2026.12.1 — the D67 measured fact died on git %s\n' "$vsort" "$(git --version)" >&2; return 1; }
  [ "$lex" = charts/a/2026.9.2 ] \
    || { printf 'FAIL: d1: the lex trap is not live in the fixture (lex tail = %s, expected charts/a/2026.9.2) — the rollover leg must keep its teeth\n' "$lex" >&2; return 1; }
  hs "$SCRIPT" "$s/work" "$s/d1" -- latest charts/a
  [ "$(rc_of "$s/d1")" = 0 ] \
    || { printf 'FAIL: d1: latest exited %s on a populated lineage — see %s\n' "$(rc_of "$s/d1")" "$s/d1.log" >&2; return 1; }
  [ "$(tag_field "$s/d1" tag)" = charts/a/2026.12.1 ] \
    || { printf 'FAIL: d1: latest answered tag=%s, expected charts/a/2026.12.1 — answering the lex value (charts/a/2026.9.2) is the exact month-rollover class D67 rules against (AC2)\n' "$(tag_field "$s/d1" tag)" >&2; return 1; }
  [ "$(tag_field "$s/d1" sha)" = "$(git -C "$s/work" rev-parse HEAD)" ] \
    || { printf 'FAIL: d1: sha=%s is not HEAD (%s) — the tag= line must carry the peel of the chosen tag\n' "$(tag_field "$s/d1" sha)" "$(git -C "$s/work" rev-parse HEAD)" >&2; return 1; }
  [ "$(out_of "$s/d1" | wc -l | tr -d ' ')" = 2 ] \
    || { printf 'FAIL: d1: stdout is %s lines, expected exactly 2 (tag=, sha=) — stdout is the machine channel, nothing else may ride it\n' "$(out_of "$s/d1" | wc -l | tr -d ' ')" >&2; return 1; }
  rm -rf "$s"
  ok "d1: derive-latest over the rollover fixture — version-sort picks 2026.12.1 (lex picks 2026.9.2, re-measured in-leg), two-line stdout, sha == the peeled commit (D67, AC2)"
}
leg_d1 || fail "d1: see the d1 detail above"

# --- d2: foreign shapes ignored, prefix never matched --------------------------
# charts/b carries latest + 2026.12 + 2026.12.1: a MEASURED fact is that raw
# version-sort puts charts/b/latest FIRST, so this leg only passes if the
# helper grammar-filters before head -1. charts/p holds only the object-path
# tag — the prefix ref itself never matches '<ns>/*'.
leg_d2() {
  local s; s=$(newtmp d2)
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  git -C "$s/work" tag charts/b/2026.12
  git -C "$s/work" tag charts/b/2026.12.1
  git -C "$s/work" tag -a -m foreign charts/b/latest
  git -C "$s/work" tag charts/p
  [ "$(git -C "$s/work" tag -l 'charts/b/*' --sort=-version:refname | head -1)" = charts/b/latest ] \
    || { printf 'FAIL: d2: the fixture premise died (raw sort head is not charts/b/latest on git %s) — this leg exists because it IS\n' "$(git --version)" >&2; return 1; }
  hs "$SCRIPT" "$s/work" "$s/d2b" -- latest charts/b
  [ "$(tag_field "$s/d2b" tag)" = charts/b/2026.12.1 ] \
    || { printf 'FAIL: d2: latest charts/b answered %s — foreign shapes (charts/b/latest, charts/b/2026.12) must be grammar-filtered OUT before the newest pick (D67: grammar match only)\n' "$(tag_field "$s/d2b" tag)" >&2; return 1; }
  hs "$SCRIPT" "$s/work" "$s/d2p" -- latest charts/p
  [ "$(rc_of "$s/d2p")" = 0 ] && [ -z "$(tag_field "$s/d2p" tag)" ] && [ -z "$(tag_field "$s/d2p" sha)" ] \
    || { printf 'FAIL: d2: latest on a prefix-only lineage answered rc=%s tag=%s sha=%s — the prefix ref itself is never matched, empty lineage is tag=/sha= with rc 0\n' "$(rc_of "$s/d2p")" "$(tag_field "$s/d2p" tag)" "$(tag_field "$s/d2p" sha)" >&2; return 1; }
  rm -rf "$s"
  ok "d2: grammar-filtered derive — charts/b/latest and charts/b/2026.12 ignored (raw sort would pick 'latest', measured in-leg), object-path prefix never matches"
}
leg_d2 || fail "d2: see the d2 detail above"

# --- d3: empty lineage, positional AND env NS ---------------------------------
leg_d3() {
  local s; s=$(newtmp d3)
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  hs "$SCRIPT" "$s/work" "$s/d3a" -- latest charts/ghost
  [ "$(rc_of "$s/d3a")" = 0 ] \
    || { printf 'FAIL: d3: latest on a tag-less namespace exited %s — empty lineage is the first-fire signal, not an error (D68)\n' "$(rc_of "$s/d3a")" >&2; return 1; }
  [ "$(out_of "$s/d3a")" = "$(printf 'tag=\nsha=')" ] \
    || { printf 'FAIL: d3: empty lineage stdout is %s — expected exactly two lines tag= / sha= (machine channel: the caller parses keys, never presence)\n' "$(out_of "$s/d3a" | tr '\n' '|')" >&2; return 1; }
  hs "$SCRIPT" "$s/work" "$s/d3b" NS=charts/ghost -- latest
  [ "$(rc_of "$s/d3b")" = 0 ] && [ -z "$(tag_field "$s/d3b" tag)" ] \
    || { printf 'FAIL: d3: the env-NS form (NS= env, no positional) exited %s — the chunk names latest as env/arg NS\n' "$(rc_of "$s/d3b")" >&2; return 1; }
  rm -rf "$s"
  ok "d3: empty lineage answers tag=/sha= with rc 0 (first-fire doctrine), NS read positionally AND from env"
}
leg_d3 || fail "d3: see the d3 detail above"

# --- d4: multi-digit N (the second lex trap) -----------------------------------
# 2026.12.10 vs 2026.12.9: lex sort tail picks 2026.12.9 — the same class as
# the month rollover one component deeper.
leg_d4() {
  local s; s=$(newtmp d4)
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  git -C "$s/work" tag charts/m/2026.12.9
  commit_file "$s/work" a.txt two
  git -C "$s/work" tag charts/m/2026.12.10
  [ "$(git -C "$s/work" tag -l 'charts/m/*' | LC_ALL=C sort | tail -1)" = charts/m/2026.12.9 ] \
    || { printf 'FAIL: d4: the multi-digit lex trap is not live (git %s)\n' "$(git --version)" >&2; return 1; }
  hs "$SCRIPT" "$s/work" "$s/d4" -- latest charts/m
  [ "$(tag_field "$s/d4" tag)" = charts/m/2026.12.10 ] \
    || { printf 'FAIL: d4: latest answered %s, expected charts/m/2026.12.10 — 9 > 10 lexicographically is the trap D67 names\n' "$(tag_field "$s/d4" tag)" >&2; return 1; }
  rm -rf "$s"
  ok "d4: multi-digit N — 2026.12.10 beats 2026.12.9 (lex re-measured wrong in-leg)"
}
leg_d4 || fail "d4: see the d4 detail above"

# --- p1: the peel law, annotated vs lightweight (D70) ---------------------------
# The helper ships LIGHTWEIGHT tags, but the lane will meet annotated ones
# (bootstrap/manual mints happen); ^{commit} must carry both to the commit.
leg_p1() {
  local s; s=$(newtmp p1)
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  commit_file "$s/work" a.txt two
  local c2; c2=$(git -C "$s/work" rev-parse HEAD)
  git -C "$s/work" tag charts/lw/2026.12.1
  git -C "$s/work" tag -a -m annotated charts/an/2026.12.2
  [ "$(git -C "$s/work" rev-parse charts/an/2026.12.2)" != "$(git -C "$s/work" rev-parse 'charts/an/2026.12.2^{commit}')" ] \
    || { printf 'FAIL: p1: the annotated tag does not peel differently from its object — fixture premise died\n' >&2; return 1; }
  hs "$SCRIPT" "$s/work" "$s/p1lw" -- latest charts/lw
  [ "$(tag_field "$s/p1lw" sha)" = "$c2" ] \
    || { printf 'FAIL: p1: lightweight lineage sha=%s, expected the commit %s\n' "$(tag_field "$s/p1lw" sha)" "$c2" >&2; return 1; }
  hs "$SCRIPT" "$s/work" "$s/p1an" -- latest charts/an
  [ "$(tag_field "$s/p1an" sha)" = "$c2" ] \
    || { printf 'FAIL: p1: annotated lineage sha=%s — must be the PEELLED commit %s, not the tag-object id (the D70 peel law: everything downstream diffs this sha)\n' "$(tag_field "$s/p1an" sha)" "$c2" >&2; return 1; }
  rm -rf "$s"
  ok "p1: peel law — lightweight and annotated lineage both answer the peeled commit sha (D70)"
}
leg_p1 || fail "p1: see the p1 detail above"

# --- n1..n6: the next-version walk (D69) ---------------------------------------
# One repo per case (the ledger state IS the case). STAMP rides env —
# detect's next-n reads env YYMM for the same job, the family precedent.
mk_ledger() { # mk_ledger <sdir> <tag-or-none>
  init_repo "$1/work"
  commit_file "$1/work" a.txt one
  [ "$2" = none ] || git -C "$1/work" tag "charts/a/$2"
}

leg_n1() {
  local s; s=$(newtmp n1)
  mk_ledger "$s" 2026.12.1; commit_file "$s/work" a.txt two; git -C "$s/work" tag charts/a/2026.12.9
  hs "$SCRIPT" "$s/work" "$s/n1" STAMP=2026.12 -- next-version charts/a
  [ "$(rc_of "$s/n1")" = 0 ] && [ "$(out_of "$s/n1")" = "2026.12.10" ] \
    || { printf 'FAIL: n1: ledger 2026.12.9 + STAMP 2026.12 answered rc=%s out=%s — same-month must walk N+1 (2026.12.10, the multi-digit carry)\n' "$(rc_of "$s/n1")" "$(out_of "$s/n1")" >&2; return 1; }
  rm -rf "$s"
  ok "n1: same-month walk — 2026.12.9 + stamp 2026.12 -> 2026.12.10 (per-object counter, D69 ruling 3)"
}
leg_n1 || fail "n1: see the n1 detail above"

leg_n2() {
  local s; s=$(newtmp n2)
  mk_ledger "$s" 2026.12.10
  hs "$SCRIPT" "$s/work" "$s/n2" STAMP=2027.1 -- next-version charts/a
  [ "$(rc_of "$s/n2")" = 0 ] && [ "$(out_of "$s/n2")" = "2027.1.1" ] \
    || { printf 'FAIL: n2: ledger 2026.12.10 + STAMP 2027.1 answered rc=%s out=%s — new month restarts at N=1 with the UNPADDED month (2027.1.1, the build-charts stamp law)\n' "$(rc_of "$s/n2")" "$(out_of "$s/n2")" >&2; return 1; }
  rm -rf "$s"
  ok "n2: new-month restart — older ledger + stamp 2027.1 -> 2027.1.1 (N=1, unpadded month)"
}
leg_n2 || fail "n2: see the n2 detail above"

leg_n3() {
  local s; s=$(newtmp n3)
  mk_ledger "$s" 2026.9.2
  hs "$SCRIPT" "$s/work" "$s/n3" STAMP=2026.12 -- next-version charts/a
  [ "$(rc_of "$s/n3")" = 0 ] && [ "$(out_of "$s/n3")" = "2026.12.1" ] \
    || { printf 'FAIL: n3: ledger 2026.9.2 + STAMP 2026.12 answered rc=%s out=%s, expected 2026.12.1 (older ledger -> STAMP.1)\n' "$(rc_of "$s/n3")" "$(out_of "$s/n3")" >&2; return 1; }
  rm -rf "$s"
  ok "n3: older ledger jumps to the stamp month -> 2026.12.1"
}
leg_n3 || fail "n3: see the n3 detail above"

leg_n4() {
  local s; s=$(newtmp n4)
  mk_ledger "$s" 2027.1.1
  hs "$SCRIPT" "$s/work" "$s/n4" STAMP=2026.12 -- next-version charts/a
  [ "$(rc_of "$s/n4")" != 0 ] \
    || { printf 'FAIL: n4: ledger 2027.1.1 AHEAD of STAMP 2026.12 went GREEN (out=%s) — the never-walk-backwards law (D69) dies loud, a clock-straddle must never mint a lower version\n' "$(out_of "$s/n4")" >&2; return 1; }
  if out_of "$s/n4" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    printf 'FAIL: n4: the ahead-of-stamp death printed a version on stdout (%s) — a red walk answers nothing machine-readable\n' "$(out_of "$s/n4")" >&2; return 1
  fi
  [ -n "$(err_of "$s/n4")" ] \
    || { printf 'FAIL: n4: the ahead-of-stamp death was silent — stderr is the announce channel (D68)\n' >&2; return 1; }
  rm -rf "$s"
  ok "n4: ledger ahead of the clock stamp dies LOUD — no version on stdout, announced (D69 never-walk-backwards)"
}
leg_n4 || fail "n4: see the n4 detail above"

leg_n5() {
  local s; s=$(newtmp n5)
  mk_ledger "$s" none
  hs "$SCRIPT" "$s/work" "$s/n5" STAMP=2026.12 -- next-version charts/a
  [ "$(rc_of "$s/n5")" = 3 ] \
    || { printf 'FAIL: n5: empty ledger exited %s, expected the CONTRACTED exit 3 — the caller must distinguish 'no ledger, caller decides' from a walked value or a red ahead-case (D68: chart bump falls back to the tree walk, bootstrap seeds)\n' "$(rc_of "$s/n5")" >&2; return 1; }
  if out_of "$s/n5" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    printf 'FAIL: n5: empty ledger answered a version (%s) — STAMP.1 must NOT be assumed (D68)\n' "$(out_of "$s/n5")" >&2; return 1
  fi
  [ -n "$(err_of "$s/n5")" ] \
    || { printf 'FAIL: n5: the no-ledger signal was silent — the exit code needs its stderr announce (D68)\n' >&2; return 1; }
  rm -rf "$s"
  ok "n5: empty ledger -> exit 3 + announce, no version assumed (the C25 fallback / D71 seeding hand-off)"
}
leg_n5 || fail "n5: see the n5 detail above"

# n6 (C23 r1 Minor-2): the decimal-coercion comment (:128-130) had no executed
# leg — a hand-made padded ledger tag (2026.07.08) is legal grammar ([0-9]+ per
# component) and bare $((…)) arithmetic would read the 08 as invalid octal and
# die. Reviewer proved the answer manually (2026.7.9); this leg pins it.
leg_n6() {
  local s; s=$(newtmp n6)
  mk_ledger "$s" 2026.07.08
  hs "$SCRIPT" "$s/work" "$s/n6" STAMP=2026.7 -- next-version charts/a
  [ "$(rc_of "$s/n6")" = 0 ] && [ "$(out_of "$s/n6")" = "2026.7.9" ] \
    || { printf 'FAIL: n6: padded ledger 2026.07.08 + STAMP 2026.7 answered rc=%s out=%s — the 10# coercion must read the padded components as DECIMAL (08 is invalid octal to bare arithmetic) and the answer is the UNPADDED same-month walk 2026.7.9\n' "$(rc_of "$s/n6")" "$(out_of "$s/n6")" >&2; return 1; }
  rm -rf "$s"
  ok "n6: padded ledger 2026.07.08 + STAMP 2026.7 -> 2026.7.9 — decimal (10#) coercion executed, no octal misread (C23 r1 Minor-2)"
}
leg_n6 || fail "n6: see the n6 detail above"

# --- c1..c7: the per-object changed set (diff-from-derived-latest) ------------
# Shared fixture: charts/a + charts/b tagged at the seed commit, a README-
# only dir and an uppercase dir that must never enter the enumeration.
c_fixture() { # c_fixture <sdir> — seed commit + a/b tagged 2026.12.1
  init_repo "$1/work"
  mkdir -p "$1/work/charts/a" "$1/work/charts/b" "$1/work/charts/nomain" "$1/work/charts/Bad_Name"
  commit_file "$1/work" charts/a/Chart.yaml seed-a
  commit_file "$1/work" charts/b/Chart.yaml seed-b
  commit_file "$1/work" charts/nomain/README.md seed-nomain
  commit_file "$1/work" charts/Bad_Name/Chart.yaml seed-badname
  git -C "$1/work" tag charts/a/2026.12.1
  git -C "$1/work" tag charts/b/2026.12.1
}

leg_c1() {
  local s; s=$(newtmp c1)
  c_fixture "$s"
  commit_file "$s/work" charts/b/Chart.yaml touch-b
  hs "$SCRIPT" "$s/work" "$s/c1" -- changed charts HEAD
  [ "$(rc_of "$s/c1")" = 0 ] \
    || { printf 'FAIL: c1: changed exited %s on a one-object diff — see %s\n' "$(rc_of "$s/c1")" "$s/c1.log" >&2; return 1; }
  [ "$(out_of "$s/c1")" = '["b"]' ] \
    || { printf 'FAIL: c1: changed answered %s, expected ["b"] — path-scoped git diff <peel>..HEAD must move ONLY charts/b (charts/a sits at its derived-latest peel)\n' "$(out_of "$s/c1")" >&2; return 1; }
  [ "$(out_of "$s/c1" | wc -l | tr -d ' ')" = 1 ] \
    || { printf 'FAIL: c1: stdout is %s lines — EXACTLY one JSON line (it feeds a step output; announces go to stderr, the detect-script law)\n' "$(out_of "$s/c1" | wc -l | tr -d ' ')" >&2; return 1; }
  rm -rf "$s"
  ok "c1: path-scoped diff-from-latest — touched object in, untouched out, one JSON line"
}
leg_c1 || fail "c1: see the c1 detail above"

leg_c2() {
  local s; s=$(newtmp c2)
  c_fixture "$s"
  hs "$SCRIPT" "$s/work" "$s/c2" -- changed charts HEAD
  [ "$(rc_of "$s/c2")" = 0 ] && [ "$(out_of "$s/c2")" = '["none"]' ] \
    || { printf 'FAIL: c2: all-clean tree answered rc=%s out=%s, expected the ["none"] sentinel (C16 AC5: never bare [] — the matrix needs a real cell)\n' "$(rc_of "$s/c2")" "$(out_of "$s/c2")" >&2; return 1; }
  rm -rf "$s"
  ok "c2: all-clean set -> [\"none\"] sentinel (AC5)"
}
leg_c2 || fail "c2: see the c2 detail above"

leg_c3() {
  local s; s=$(newtmp c3)
  c_fixture "$s"
  mkdir -p "$s/work/charts/c"
  commit_file "$s/work" charts/c/Chart.yaml add-c
  hs "$SCRIPT" "$s/work" "$s/c3" -- changed charts HEAD
  [ "$(rc_of "$s/c3")" = 0 ] \
    || { printf 'FAIL: c3: changed exited %s with a tag-less object present — empty lineage is first-fire INCLUSION, not a death — see %s\n' "$(rc_of "$s/c3")" "$s/c3.log" >&2; return 1; }
  [ "$(out_of "$s/c3")" = '["c"]' ] \
    || { printf 'FAIL: c3: changed answered %s, expected ["c"] — the tag-less object must be IN the set (no tag = never built = re-covered now, the D66 red-freeze class)\n' "$(out_of "$s/c3")" >&2; return 1; }
  grep -q 'no tag' "$s/c3.err" && grep -qF 'c' "$s/c3.err" \
    || { printf 'FAIL: c3: the first-fire include was unannounced (stderr must carry the "no tag" first-fire announce naming the object)\n' >&2; return 1; }
  rm -rf "$s"
  ok "c3: tag-less object included WITH the first-fire announce (AC5)"
}
leg_c3 || fail "c3: see the c3 detail above"

leg_c4() {
  local s; s=$(newtmp c4)
  c_fixture "$s"
  mkdir -p "$s/work/charts/x"
  commit_file "$s/work" containers_none.txt marker   # root-level noise, never an item
  hs "$SCRIPT" "$s/work" "$s/c4" -- changed charts HEAD
  [ "$(out_of "$s/c4")" = '["none"]' ] \
    || { printf 'FAIL: c4: enumeration pulled in a gate-file-less (charts/nomain) or dns-unsafe (charts/Bad_Name) dir — answered %s, expected ["none"] (the same DNS-safe + gate-file filter the detect gates carry, D67)\n' "$(out_of "$s/c4")" >&2; return 1; }
  rm -rf "$s"
  ok "c4: enumeration gate — no-gate-file dir and dns-unsafe dir stay out of the lane"
}
leg_c4 || fail "c4: see the c4 detail above"

leg_c5() {
  local s; s=$(newtmp c5)
  init_repo "$s/work"
  mkdir -p "$s/work/containers/x" "$s/work/containers/y"
  commit_file "$s/work" containers/x/Dockerfile cx
  commit_file "$s/work" containers/y/Dockerfile cy
  git -C "$s/work" tag containers/x/2026.12.1
  commit_file "$s/work" containers/x/Dockerfile cx2
  hs "$SCRIPT" "$s/work" "$s/c5c" -- changed containers HEAD
  [ "$(out_of "$s/c5c")" = '["x","y"]' ] \
    || { printf 'FAIL: c5: containers lane answered %s, expected ["x","y"] sorted (x by diff, y first-fire) — the lane gate file is Dockerfile\n' "$(out_of "$s/c5c")" >&2; return 1; }
  init_repo "$s/tf"
  mkdir -p "$s/tf/templates/tf"
  commit_file "$s/tf" templates/tf/main.tf tf
  hs "$SCRIPT" "$s/tf" "$s/c5t" -- changed templates HEAD
  [ "$(rc_of "$s/c5t")" = 0 ] && [ "$(out_of "$s/c5t")" = '["tf"]' ] \
    && grep -q 'no tag' "$s/c5t.err" \
    || { printf 'FAIL: c5: templates lane answered rc=%s out=%s, expected ["tf"] with the first-fire announce — main.tf is the coder lane gate file (D74 state-only tags)\n' "$(rc_of "$s/c5t")" "$(out_of "$s/c5t")" >&2; return 1; }
  rm -rf "$s"
  ok "c5: lane gate files — containers/Dockerfile and templates/main.tf enumerate and diff exactly like charts/Chart.yaml (D74)"
}
leg_c5 || fail "c5: see the c5 detail above"

leg_c6() {
  local s; s=$(newtmp c6)
  c_fixture "$s"
  commit_file "$s/work" charts/a/Chart.yaml touch-a
  mkdir -p "$s/work/charts/c"
  commit_file "$s/work" charts/c/Chart.yaml add-c
  hs "$SCRIPT" "$s/work" "$s/c6" -- changed charts HEAD
  [ "$(out_of "$s/c6")" = '["a","c"]' ] \
    || { printf 'FAIL: c6: answered %s, expected the sorted multi-item set ["a","c"]\n' "$(out_of "$s/c6")" >&2; return 1; }
  rm -rf "$s"
  ok "c6: mixed diff+first-fire set sorted into one JSON line"
}
leg_c6 || fail "c6: see the c6 detail above"

leg_c7() {
  local s; s=$(newtmp c7)
  c_fixture "$s"
  mkdir -p "$s/work/charts/orphan"
  commit_file "$s/work" charts/orphan/Chart.yaml orphan-dir
  local blob; blob=$(printf 'junk\n' | git -C "$s/work" hash-object -w --stdin)
  git -C "$s/work" tag charts/orphan/1.0.0 "$blob"
  hs "$SCRIPT" "$s/work" "$s/c7" -- changed charts HEAD
  [ "$(rc_of "$s/c7")" != 0 ] \
    || { printf 'FAIL: c7: changed went GREEN over an unresolvable peel (charts/orphan/1.0.0 targets a blob) — the C14 marker-resolver orphan posture is LOUD, never a silent drop of that object — out=%s\n' "$(out_of "$s/c7")" >&2; return 1; }
  grep -qF 'charts/orphan/1.0.0' "$s/c7.log" \
    || { printf 'FAIL: c7: the orphan death never named the tag — the owner verbs must be attributable (%s)\n' "$(err_of "$s/c7")" >&2; return 1; }
  rm -rf "$s"
  ok "c7: orphan peel (blob-targeted tag) dies LOUD naming charts/orphan/1.0.0 — no JSON, no silent skip (C14 posture, dev-note orphan class)"
}
leg_c7 || fail "c7: see the c7 detail above"

# --- c8: a base whose TREE the store cannot read dies LOUD (C28 r1; coder l13 twin) --
# c7 is the entry that will not PEEL. This is the other half of the same law:
# latest/derive answers the sha (the commit object is intact) but the
# path-scoped DIFF cannot read the base commit's tree — the damaged-store
# twin of the shallow-clone class. The HEAD-shape cmd_changed tests
# `[ -n "$(git diff …)" ]`: a command substitution INSIDE the test hands its
# status to the TEST, so git's 128 vanishes and the object silently DROPS
# from the set green. The ruled fix (C28 r1, mirroring
# forgejo-container-detect.sh:93 and the coder lane's l13 ruling) is the
# STANDALONE assignment: the assignment takes git's status, set -e ends the
# run, no JSON ships. Designed-RED until the dev fold lands the assignment.
leg_c8() {
  local s; s=$(newtmp c8)
  init_repo "$s/work"
  # The leg removes a loose object; an auto-gc window would let the fixture
  # be packed and the break impossible (the leg names that fault itself).
  git -C "$s/work" config gc.auto 0
  mkdir -p "$s/work/charts/a"
  commit_file "$s/work" charts/a/Chart.yaml base
  local abase; abase=$(git -C "$s/work" rev-parse HEAD)
  git -C "$s/work" tag charts/a/2026.12.1
  commit_file "$s/work" charts/a/Chart.yaml touch-a
  # Sanity FIRST: on the intact store the same fixture reads cleanly —
  # otherwise the break below proves nothing (the leg would die anyway).
  hs "$SCRIPT" "$s/work" "$s/c8clean" -- changed charts HEAD
  [ "$(rc_of "$s/c8clean")" = 0 ] && [ "$(out_of "$s/c8clean")" = '["a"]' ] \
    || { printf 'FAIL: c8: harness fault — the INTACT fixture answered rc=%s out=%s, expected rc 0 and ["a"] (the leg cannot prove the break without a clean baseline)\n' "$(rc_of "$s/c8clean")" "$(out_of "$s/c8clean")" >&2; return 1; }
  local atree; atree=$(git -C "$s/work" rev-parse "$abase^{tree}")
  local aloose="$s/work/.git/objects/${atree:0:2}/${atree:2}"
  [ -f "$aloose" ] \
    || { printf 'FAIL: c8: harness fault — the base commit'"'"'s tree %s is not a loose object, so this fixture cannot be made unreadable (packed objects need a different break)\n' "$atree" >&2; return 1; }
  rm -f "$aloose"
  hs "$SCRIPT" "$s/work" "$s/c8broken" -- changed charts HEAD
  [ "$(rc_of "$s/c8broken")" != 0 ] \
    || { printf 'FAIL: c8: a base whose tree cannot be read answered rc=0 with %s — git'"'"'s 128 was swallowed by a command substitution inside the test and charts/a was DROPPED green: the fan goes on with one chart missing and nothing re-credits it (the standalone-assignment law, C28 r1)\n' "$(out_of "$s/c8broken")" >&2; return 1; }
  [ -z "$(out_of "$s/c8broken")" ] \
    || { printf 'FAIL: c8: the unreadable-base run printed JSON on stdout (%s) — a red detection prints nothing: a partial set tells the matrix to push a partial fan past a broken store\n' "$(out_of "$s/c8broken")" >&2; return 1; }
  err_of "$s/c8broken" | grep -Eqi 'unable to read|cannot read|bad object|fatal' \
    || { printf 'FAIL: c8: the unreadable-base death is silent — stderr must carry the git failure so the owner sees WHICH store read broke (%s)\n' "$(err_of "$s/c8broken")" >&2; return 1; }
  rm -rf "$s"
  ok "c8: a per-object base whose tree the store cannot read dies LOUD — non-zero exit, NO JSON, loud stderr — the standalone-assignment shape (forgejo-container-detect.sh:93 posture, coder l13 twin); a command substitution inside [ -n … ] would swallow git's 128 and drop the object green (C28 r1)"
}
leg_c8 || fail "c8: see the c8 detail above"

# --- m1..m4: the mint posture (AC3) ---------------------------------------------
leg_m1() {
  local s; s=$(newtmp m1)
  init_repo "$s/work"; init_repo "$s/remote.git" bare
  commit_file "$s/work" a.txt one
  git -C "$s/work" remote add origin "$s/remote.git"
  local sha; sha=$(git -C "$s/work" rev-parse HEAD)
  hs "$SCRIPT" "$s/work" "$s/m1a" -- mint charts/a 2026.12.1 "$sha"
  [ "$(rc_of "$s/m1a")" = 0 ] || { printf 'FAIL: m1: the fresh mint exited %s (g1 shape regressed) — see %s\n' "$(rc_of "$s/m1a")" "$s/m1a.log" >&2; return 1; }
  hs "$SCRIPT" "$s/work" "$s/m1b" -- mint charts/a 2026.12.1 "$sha"
  [ "$(rc_of "$s/m1b")" = 0 ] \
    || { printf 'FAIL: m1: the REPEAT mint exited %s — mint must be idempotent: existing local tag with matching peel is the green announce, not a death (the tag was already published: the measured re-push answers Everything up-to-date)\n' "$(rc_of "$s/m1b")" >&2; return 1; }
  grep -qF 'charts/a/2026.12.1' "$s/m1b.err" \
    || { printf 'FAIL: m1: the idempotent re-mint was silent — the green path announces on stderr (D68 announce discipline)\n' >&2; return 1; }
  [ "$(git --git-dir "$s/remote.git" rev-parse 'refs/tags/charts/a/2026.12.1^{commit}')" = "$sha" ] \
    || { printf 'FAIL: m1: the remote tag moved or vanished across the re-mint — idempotence is create-nothing, push-nothing\n' >&2; return 1; }
  rm -rf "$s"
  ok "m1: idempotence — re-mint of the identical tag is the announced green, remote unmoved (AC3)"
}
leg_m1 || fail "m1: see the m1 detail above"

leg_m2() {
  local s; s=$(newtmp m2)
  init_repo "$s/work"; init_repo "$s/remote.git" bare
  commit_file "$s/work" a.txt one
  local c1; c1=$(git -C "$s/work" rev-parse HEAD)
  git -C "$s/work" tag charts/a/2026.12.1
  commit_file "$s/work" a.txt two
  local c2; c2=$(git -C "$s/work" rev-parse HEAD)
  hs "$SCRIPT" "$s/work" "$s/m2" -- mint charts/a 2026.12.1 "$c2"
  [ "$(rc_of "$s/m2")" != 0 ] \
    || { printf 'FAIL: m2: mint over an existing tag with a DIFFERENT peel went green — tags are immutable; the peel verify must refuse to bless a second content under one version (AC3)\n' >&2; return 1; }
  grep -qF "$c1" "$s/m2.err" && grep -qF "$c2" "$s/m2.err" \
    || { printf 'FAIL: m2: the peel-divergence death does not name BOTH shas (local %s expected %s) — the chunk: die naming both\n' "$c1" "$c2" >&2; return 1; }
  rm -rf "$s"
  ok "m2: local peel-divergence dies red naming local and expected shas (immutable-tag law, AC3)"
}
leg_m2 || fail "m2: see the m2 detail above"

leg_m3() {
  local s; s=$(newtmp m3)
  init_repo "$s/work"; init_repo "$s/remote.git" bare
  commit_file "$s/work" a.txt one
  local c1; c1=$(git -C "$s/work" rev-parse HEAD)
  git -C "$s/work" remote add origin "$s/remote.git"
  git -C "$s/work" tag charts/a/2026.12.1
  git -C "$s/work" push -q origin refs/tags/charts/a/2026.12.1
  git -C "$s/work" tag -d charts/a/2026.12.1 >/dev/null
  commit_file "$s/work" a.txt two
  local c2; c2=$(git -C "$s/work" rev-parse HEAD)
  hs "$SCRIPT" "$s/work" "$s/m3" -- mint charts/a 2026.12.1 "$c2"
  [ "$(rc_of "$s/m3")" != 0 ] \
    || { printf 'FAIL: m3: mint whose push collided with a DIFFERENT remote tag went green — remote divergence is red naming both sides (the C14 posture), never a silent overwrite\n' >&2; return 1; }
  grep -qF "$c1" "$s/m3.err" && grep -qF "$c2" "$s/m3.err" \
    || { printf 'FAIL: m3: the divergence death never named both shas (remote %s, local %s)\n' "$c1" "$c2" >&2; return 1; }
  [ "$(git --git-dir "$s/remote.git" rev-parse 'refs/tags/charts/a/2026.12.1^{commit}')" = "$c1" ] \
    || { printf 'FAIL: m3: the REMOTE tag moved — mint crossed the immutability line (that is a force whatever it is spelled, AC3)\n' >&2; return 1; }
  rm -rf "$s"
  ok "m3: remote divergence -> red naming local+remote, remote ref provably unmoved (C14 posture, AC3)"
}
leg_m3 || fail "m3: see the m3 detail above"

# m4: the push-blocked half-step. A PATH shim fails every `git push` (the
# D70 ruling-7 tag-protection block and the publish-green-tag-red shape in
# one); the tag ALREADY equals the remote copy, so the fetch-classify must
# land skip-green with the already-published credit.
leg_m4() {
  local s; s=$(newtmp m4)
  init_repo "$s/work"; init_repo "$s/remote.git" bare
  mkdir -p "$s/bin"
  commit_file "$s/work" a.txt one
  local sha; sha=$(git -C "$s/work" rev-parse HEAD)
  git -C "$s/work" remote add origin "$s/remote.git"
  git -C "$s/work" tag charts/a/2026.12.1
  git -C "$s/work" push -q origin refs/tags/charts/a/2026.12.1
  git -C "$s/work" tag -d charts/a/2026.12.1 >/dev/null
  local GITREAL; GITREAL=$(command -v git)   # the shim must exec the REAL binary
  {
    printf '#!/usr/bin/env bash\n'
    printf 'if [ "$1" = push ]; then printf "simulated tag protection block\\n" >&2; exit 1; fi\n'
    printf 'exec "%s" "$@"\n' "$GITREAL"
  } > "$s/bin/git"
  chmod +x "$s/bin/git"
  hs "$SCRIPT" "$s/work" "$s/m4" "PATH=$s/bin:$PATH" -- mint charts/a 2026.12.1 "$sha"
  [ "$(rc_of "$s/m4")" = 0 ] \
    || { printf 'FAIL: m4: the push-blocked mint died (rc=%s) although the remote copy peels EQUAL to the expected sha — fetch-classify must answer skip-green, the credit exists (D70/D68 remote classify) — see %s\n' "$(rc_of "$s/m4")" "$s/m4.log" >&2; return 1; }
  grep -q 'already-published' "$s/m4.err" \
    || { printf 'FAIL: m4: the skip-green was unannounced (the chunk names the "already-published credit" announce)\n' >&2; return 1; }
  [ "$(git -C "$s/work" rev-parse 'refs/tags/charts/a/2026.12.1^{commit}')" = "$sha" ] \
    || { printf 'FAIL: m4: the local tag is missing after skip-green — the credit path still records the ledger locally\n' >&2; return 1; }
  rm -rf "$s"
  ok "m4: push failure + equal remote peel -> skip-green with the already-published credit (shim-executed, D70 ruling-7 shape)"
}
leg_m4 || fail "m4: see the m4 detail above"

# --- x1..x5: permanent mutation teeth, proven ON the mutations ------------------
# The t45 law: a probe that cannot bite proves nothing. Each x leg runs a
# deliberately-broken implementation over the shipped legs' fixtures and
# asserts the MUTATION produces the wrong answer — i.e. that the named suite
# leg would redden on exactly this class of regression.

leg_x1() {
  grep -q -- '--sort=-version:refname' "$SCRIPT" \
    || fail "x1: $SCRIPT never contains the D67-named mechanism '--sort=-version:refname' — the teeth (and D67 itself) pin that spelling; a behaviorally equivalent rewrite must move D67 first"
  local s; s=$(newtmp x1)
  sed 's|--sort=-version:refname|--sort=-refname|g' "$SCRIPT" > "$s/mut-lex.sh"
  if grep -q -- '--sort=-version:refname' "$s/mut-lex.sh" || ! grep -q -- '--sort=-refname' "$s/mut-lex.sh"; then
    fail "x1: the lex-flip sed did not bite on the copy — a mutation that cannot bite proves nothing (t45 law)"
  fi
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  git -C "$s/work" tag charts/a/2026.9.2
  commit_file "$s/work" a.txt two
  git -C "$s/work" tag charts/a/2026.10.15
  commit_file "$s/work" a.txt three
  git -C "$s/work" tag charts/a/2026.12.1
  hs "$s/mut-lex.sh" "$s/work" "$s/x1" -- latest charts/a
  local got; got=$(tag_field "$s/x1" tag)
  [ "$got" = charts/a/2026.9.2 ] \
    || fail "x1: the lex-sorted mutant answered tag=$got, expected the TRAP value charts/a/2026.9.2 — d1 only has teeth if this flip is observable"
  rm -rf "$s"
  ok "x1: tooth proven — flipping the helper to lex sort makes the rollover fixture answer 2026.9.2, exactly what leg d1 reddens on (AC2 teeth)"
}
leg_x1 || fail "x1: see the x1 detail above"

leg_x2() {
  local s; s=$(newtmp x2)
  init_repo "$s/work"; init_repo "$s/remote.git" bare
  commit_file "$s/work" a.txt one
  git -C "$s/work" remote add origin "$s/remote.git"
  local sha; sha=$(git -C "$s/work" rev-parse HEAD)
  {
    printf '#!/usr/bin/env bash\nset -eu\nshift\nns="$1"; ver="$2"; sha="$3"\n'
    printf 'git tag "$ns/$ver" "$sha"\ngit push -q origin "refs/tags/$ns/$ver"\n'
  } > "$s/mint-noguard.sh"
  hs "$s/mint-noguard.sh" "$s/work" "$s/x2" -- mint charts x "$sha"
  if [ "$(rc_of "$s/x2")" != 0 ] || ! git -C "$s/work" rev-parse -q --verify refs/tags/charts/x >/dev/null; then
    fail "x2: the grammar-less stub FAILED to mint the forbidden object-path name — the fixture premise died (git should accept it with no children), and leg g2 loses its demonstrated teeth"
  fi
  rm -rf "$s"
  ok "x2: tooth proven — a grammar-less mint ACCEPTS charts/x (object path), so g2's reject matrix is what stands between a lane and the D/F class"
}
leg_x2 || fail "x2: see the x2 detail above"

leg_x3() {
  local s; s=$(newtmp x3)
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  git -C "$s/work" tag charts/a/2027.1.1
  printf '#!/usr/bin/env bash\nset -eu\necho "${STAMP}.1"\n' > "$s/nv-backwards.sh"
  hs "$s/nv-backwards.sh" "$s/work" "$s/x3" STAMP=2026.12 -- next-version charts/a
  if [ "$(rc_of "$s/x3")" != 0 ] || [ "$(out_of "$s/x3")" != "2026.12.1" ]; then
    fail "x3: the clock-only stub did not exhibit the backwards walk (rc=$(rc_of "$s/x3") out=$(out_of "$s/x3")) — n4's teeth premise died"
  fi
  rm -rf "$s"
  ok "x3: tooth proven — a stamp-only next-version walks 2027.1.1 BACK to 2026.12.1 silently; leg n4 is what catches it (D69)"
}
leg_x3 || fail "x3: see the x3 detail above"

leg_x4() {
  local s; s=$(newtmp x4)
  c_fixture "$s"
  mkdir -p "$s/work/charts/c"
  commit_file "$s/work" charts/c/Chart.yaml add-c
  cat > "$s/changed-silent.sh" <<'X4EOF'
#!/usr/bin/env bash
set -eu
shift
root="$1"
items=""
for d in "$root"/*/; do
  obj=$(basename "$d")
  { [ -f "$d/Chart.yaml" ] || [ -f "$d/Dockerfile" ] || [ -f "$d/main.tf" ]; } || continue
  t=$(git tag -l "$root/$obj/*" --sort=-version:refname | head -1)
  [ -n "$t" ] || continue
  if [ -n "$(git diff --name-only "${t}^{commit}" HEAD -- "$root/$obj")" ]; then
    items="$items\"$obj\","
  fi
done
printf '[%s]\n' "${items%,}"
X4EOF
  hs "$s/changed-silent.sh" "$s/work" "$s/x4" -- changed charts HEAD
  if [ "$(rc_of "$s/x4")" != 0 ] || out_of "$s/x4" | grep -q '"c"' || grep -q 'no tag' "$s/x4.err"; then
    fail "x4: the silent-drop stub did not exhibit the bug class (rc=$(rc_of "$s/x4") out=$(out_of "$s/x4")) — c3's teeth premise died"
  fi
  rm -rf "$s"
  ok "x4: tooth proven — a tag-less-skipping changed stub answers the first-fire object NOWHERE (no cell, no announce); leg c3 is the fence (D66 ruling 1)"
}
leg_x4 || fail "x4: see the x4 detail above"

leg_x5() {
  local s; s=$(newtmp x5)
  init_repo "$s/work"
  commit_file "$s/work" a.txt one
  local c1; c1=$(git -C "$s/work" rev-parse HEAD)
  git -C "$s/work" tag -a -m ann charts/an/2026.12.1
  {
    printf '#!/usr/bin/env bash\nset -eu\nshift\nns="${1:-${NS:-}}"\n'
    printf 't=$(git tag -l "$ns/*" --sort=-version:refname | head -1)\n'
    printf 'printf "tag=%%s\\n" "$t"\nprintf "sha=%%s\\n" "$(git rev-parse "$t")"\n'
  } > "$s/latest-nopeel.sh"
  hs "$s/latest-nopeel.sh" "$s/work" "$s/x5" -- latest charts/an
  local got; got=$(tag_field "$s/x5" sha)
  [ "$got" = "$(git -C "$s/work" rev-parse charts/an/2026.12.1)" ] && [ "$got" != "$c1" ] \
    || fail "x5: the unpeeled stub did not exhibit the tag-object-vs-commit split (got=$got commit=$c1) — p1's teeth premise died"
  rm -rf "$s"
  ok "x5: tooth proven — an unpeeled latest answers the ANNOTATED tag-object id; leg p1 is what forces ^{commit} (D70)"
}
leg_x5 || fail "x5: see the x5 detail above"

printf 'PASS: forgejo-tag-state checks (%d ok)\n' "$checks"
