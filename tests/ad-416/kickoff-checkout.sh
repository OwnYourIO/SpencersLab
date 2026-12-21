#!/usr/bin/env bash
# AD-416 kickoff-mint-branch checkout-arm smoke suite (agent-test, 2026-12-20).
#
# Pins C01 "## Tests": a scratch-repo smoke of scripts/kickoff-mint-branch.sh —
# the mint path's verdicts and guards are a REGRESSION (green at base, redden
# only on breach), the new checkout arm (`--checkout <ref>`) checks an existing
# remote ref out of a linked worktree with the CHECKED_OUT verdict (the plan's
# named verdict literal), an unknown ref rejects, the main-checkout guard holds
# on the checkout arm too, and the script's header contract names the new
# verdict (the header IS the script's contract — C01 Notes for dev).
#
# AC trace: k1[C01 AC2 — mint path unchanged: MINTED then EXISTS on re-run,
# branch!=basename REJECT, main-checkout REJECT] k2[C01 AC1 — checkout arm on a
# worktree whose origin carries the ref: exit 0, CHECKED_OUT verdict with the
# ref's sha, HEAD on it] k3[C01 AC1 — ref absent from origin: REJECT, exit 1,
# never an improvise] k4[C01 AC1 — main-checkout target rejects on the checkout
# arm too] k5[C01 Notes — the header contract names CHECKED_OUT] k6[C01 AC1 —
# review finding 1 (round 1, CHANGES_REQUESTED): a diverged local <ref> REJECTS
# with both shas named and the local tip untouched — never a silent -B
# force-reset that orphans unpushed commits] k7[C01 AC1 — the same finding's
# idempotent half: local branch equal to the origin tip re-runs CHECKED_OUT at
# the local sha, exit 0, HEAD unmoved].
#
# Red posture: k1 green at base (HOLD). k2..k5 DESIGNED RED when written — the
# checkout arm did not exist yet; k6/k7 green at base (the guard landed in
# e628d981 after review round 1). The scratch repo is fully offline; nothing
# here touches the real origin.
#
# Usage:
#   bash tests/ad-416/kickoff-checkout.sh          # k1..k7
#   bash tests/ad-416/kickoff-checkout.sh k1 k3    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SCRIPT="scripts/kickoff-mint-branch.sh"
[ -f "$SCRIPT" ] || { echo "harness: $SCRIPT missing" >&2; exit 2; }

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 7); do WANT["k$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^k([1-7])$ ]] || fail "unknown check id '$a' (expected k1..k7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- scratch repo: bare origin with trunk + renovate/foo, a working clone,
# --- and two linked worktrees (mint target + checkout target)
TMP=$(mktemp -d /tmp/opencode/ad416-checkout.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

git init -q --bare --initial-branch=trunk "$TMP/origin.git"
git clone -q "$TMP/origin.git" "$TMP/seed"
git -C "$TMP/seed" config user.email ad416@test.local
git -C "$TMP/seed" config user.name ad416-test
echo seed >"$TMP/seed/file.txt"
git -C "$TMP/seed" add file.txt
git -C "$TMP/seed" commit -qm seed
git -C "$TMP/seed" push -q origin trunk
git -C "$TMP/seed" checkout -qb renovate/foo
echo renovate >>"$TMP/seed/file.txt"
git -C "$TMP/seed" commit -qam renovate
git -C "$TMP/seed" push -q origin renovate/foo
RENO_SHA=$(git -C "$TMP/seed" rev-parse renovate/foo)
# k6/k7 legs carry their own refs so they stay independent when run together
# (git refuses one branch in two worktrees — the k2 leg holds renovate/foo).
git -C "$TMP/seed" checkout -qb renovate/bar trunk
git -C "$TMP/seed" push -q origin renovate/bar
BAR_SHA=$(git -C "$TMP/seed" rev-parse renovate/bar)
git -C "$TMP/seed" checkout -qb renovate/baz trunk
git -C "$TMP/seed" push -q origin renovate/baz
BAZ_SHA=$(git -C "$TMP/seed" rev-parse renovate/baz)

git clone -q "$TMP/origin.git" "$TMP/work"
git -C "$TMP/work" config user.email ad416@test.local
git -C "$TMP/work" config user.name ad416-test
git -C "$TMP/work" worktree add -q --detach "$TMP/wt-ad-test-mint" HEAD
git -C "$TMP/work" worktree add -q --detach "$TMP/wt-ad-test-co" HEAD

# --- k1: the mint path is a regression (C01 AC2) — HOLD -------------------------
# Every verdict and guard the mint path ships today must survive the new arm:
# MINTED on first run, EXISTS on the idempotent re-run (resume semantics — the
# EXISTS arm never checks anything out), branch!=basename REJECT, and the
# main-checkout guard REJECT.
if want k1; then
  out=$(bash "$SCRIPT" "$TMP/wt-ad-test-mint" wt-ad-test-mint) \
    || fail "k1[C01 AC2]: mint on a scratch linked worktree failed — the mint path regressed"
  [ "$out" = "MINTED wt-ad-test-mint $(git -C "$TMP/wt-ad-test-mint" rev-parse HEAD)" ] \
    || fail "k1[C01 AC2]: mint verdict wrong: '$out' — expected 'MINTED wt-ad-test-mint <sha>'"
  out=$(bash "$SCRIPT" "$TMP/wt-ad-test-mint" wt-ad-test-mint) \
    || fail "k1[C01 AC2]: idempotent re-mint failed"
  [ "$out" = "EXISTS wt-ad-test-mint $(git -C "$TMP/wt-ad-test-mint" rev-parse HEAD)" ] \
    || fail "k1[C01 AC2]: re-run verdict wrong: '$out' — expected 'EXISTS wt-ad-test-mint <sha>'"
  set +e
  out=$(bash "$SCRIPT" "$TMP/wt-ad-test-mint" wrong-name); rc=$?
  set -e
  [ "$rc" -eq 1 ] && [ "${out#REJECT }" != "$out" ] \
    || fail "k1[C01 AC2]: branch!=basename accepted (rc=$rc, out='$out') — the basename enforcement regressed"
  set +e
  out=$(bash "$SCRIPT" "$TMP/work" trunk); rc=$?
  set -e
  [ "$rc" -eq 1 ] && [ "${out#REJECT }" != "$out" ] \
    || fail "k1[C01 AC2]: main checkout accepted as mint target (rc=$rc, out='$out') — the guard regressed"
  ok "k1[C01 AC2]: mint path regression holds — MINTED/EXISTS verdicts, basename enforcement, main-checkout guard"
fi

# --- k2: the checkout arm checks out an existing renovate/… ref (C01 AC1) --------
# The dep lane's attach leg: the worktree's origin carries renovate/foo, so the
# arm checks it out (tracking origin/<ref> per C01 Tasks) and prints the plan's
# verdict literal with the ref's sha. The slash in renovate/… must pass the
# ref-safety regex on this path (the mint regex's no-slash rule is scoped to
# minted branches — DECISIONS D3). The name argument deliberately does NOT
# equal the worktree basename: the basename check is scoped to MINT, so the
# checkout arm must accept the mismatch. DESIGNED RED at base (no such arm).
if want k2; then
  set +e
  out=$(bash "$SCRIPT" "$TMP/wt-ad-test-co" ad-test-co --checkout renovate/foo 2>&1); rc=$?
  set -e
  [ "$rc" -eq 0 ] || fail "k2[C01 AC1]: checkout arm failed on a ref origin carries (rc=$rc, out='$out') — designed red until dev lands the arm"
  head_sha=$(git -C "$TMP/wt-ad-test-co" rev-parse HEAD)
  [ "$head_sha" = "$RENO_SHA" ] \
    || fail "k2[C01 AC1]: worktree HEAD is $head_sha, not renovate/foo's tip $RENO_SHA — the arm checked out the wrong ref"
  [ "${out#CHECKED_OUT }" != "$out" ] \
    || fail "k2[C01 AC1]: verdict line '$out' does not carry the CHECKED_OUT literal the plan names"
  printf '%s\n' "$out" | grep -q "$RENO_SHA" \
    || fail "k2[C01 AC1]: verdict '$out' carries no sha — the verdict contract is '<branch> <sha>'"
  ok "k2[C01 AC1]: checkout arm checks out the existing renovate/… ref, CHECKED_OUT verdict with its sha, exit 0"
fi

# --- k3: a ref absent from origin rejects (C01 AC1) — never an improvise ---------
# The validation envelope is the safety property: an unknown ref is a REJECT
# (exit 1), not a fresh mint standing in for it. DESIGNED RED at base.
if want k3; then
  set +e
  out=$(bash "$SCRIPT" "$TMP/wt-ad-test-co" ad-test-co --checkout renovate/nope 2>&1); rc=$?
  set -e
  [ "$rc" -eq 1 ] && [ "${out#REJECT }" != "$out" ] \
    || fail "k3[C01 AC1]: unknown ref not rejected (rc=$rc, out='$out') — designed red until dev lands the arm"
  ok "k3[C01 AC1]: unknown ref rejects with REJECT, exit 1"
fi

# --- k4: the main-checkout guard holds on the checkout arm too (C01 AC1) ---------
# The linked-worktree-root guard predates the arm and covers it: a checkout
# aimed at the main checkout is a REJECT like every other refusal. At base the
# 4-arg call dies on arity (exit 2), so this is designed red until the arm
# lands behind the guard.
if want k4; then
  set +e
  out=$(bash "$SCRIPT" "$TMP/work" trunk --checkout renovate/foo 2>&1); rc=$?
  set -e
  [ "$rc" -eq 1 ] && [ "${out#REJECT }" != "$out" ] \
    || fail "k4[C01 AC1]: main checkout not rejected on the checkout arm (rc=$rc, out='$out') — designed red until dev lands the arm"
  ok "k4[C01 AC1]: main-checkout target rejects on the checkout arm"
fi

# --- k5: the header contract names the new verdict (C01 Notes) — DESIGNED RED ----
# The script's header (L2–26) is its contract and the coordinators' state
# machine reads the verdict vocabulary from it; an arm that exists without its
# verdict line in the header is an undocumented contract.
if want k5; then
  grep -q 'CHECKED_OUT' "$SCRIPT" \
    || fail "k5[C01 Notes]: the script header names no CHECKED_OUT verdict — designed red until dev lands the arm"
  ok "k5[C01 Notes]: header contract carries the CHECKED_OUT verdict"
fi

# --- k6: a diverged local <ref> rejects — never a silent force-reset (C01 AC1) ------
# Review finding 1 (round 1, CHANGES_REQUESTED): `-B` would reset a diverged
# local branch to origin/<ref> and orphan unpushed commits on a kickoff-resume
# re-run. The guard REJECTs with BOTH shas named (coord decides) and leaves the
# local tip untouched. GREEN at base — the guard landed in e628d981.
if want k6; then
  git -C "$TMP/work" worktree add -q --detach "$TMP/wt-k6" HEAD
  bash "$SCRIPT" "$TMP/wt-k6" wt-k6 --checkout renovate/bar >/dev/null \
    || fail "k6[C01 AC1]: first attach of renovate/bar failed — the k6 fixture is broken"
  echo diverge >>"$TMP/wt-k6/file.txt"
  git -C "$TMP/wt-k6" commit -qam diverge
  LOCAL_SHA=$(git -C "$TMP/wt-k6" rev-parse renovate/bar)
  set +e
  out=$(bash "$SCRIPT" "$TMP/wt-k6" wt-k6 --checkout renovate/bar 2>&1); rc=$?
  set -e
  [ "$rc" -eq 1 ] && [ "${out#REJECT }" != "$out" ] \
    || fail "k6[C01 AC1]: diverged local renovate/bar not rejected (rc=$rc, out='$out') — the -B force-reset guard regressed"
  printf '%s\n' "$out" | grep -q "$LOCAL_SHA" && printf '%s\n' "$out" | grep -q "$BAR_SHA" \
    || fail "k6[C01 AC1]: the REJECT reason names neither sha (local $LOCAL_SHA, origin $BAR_SHA) — coord needs both to decide"
  [ "$(git -C "$TMP/wt-k6" rev-parse renovate/bar)" = "$LOCAL_SHA" ] \
    || fail "k6[C01 AC1]: the REJECT moved the local branch tip — the guard must leave the target untouched"
  ok "k6[C01 AC1]: diverged local ref rejects with both shas named, local tip untouched"
fi

# --- k7: the idempotent resume — local at the origin tip (C01 AC1) -------------------
# The same finding's other half: a local branch equal to origin/<ref> re-runs
# CHECKED_OUT at the local sha, exit 0, HEAD unmoved — the resume shape the
# pipeline-kickoff bullet promises ("runs the checked leg above unchanged").
# GREEN at base — the guard landed in e628d981.
if want k7; then
  git -C "$TMP/work" worktree add -q --detach "$TMP/wt-k7" HEAD
  out=$(bash "$SCRIPT" "$TMP/wt-k7" wt-k7 --checkout renovate/baz) \
    || fail "k7[C01 AC1]: first attach of renovate/baz failed — the k7 fixture is broken"
  HEAD_SHA=$(git -C "$TMP/wt-k7" rev-parse HEAD)
  out=$(bash "$SCRIPT" "$TMP/wt-k7" wt-k7 --checkout renovate/baz) \
    || fail "k7[C01 AC1]: idempotent re-run failed (out='$out') — the resume shape regressed"
  [ "${out#CHECKED_OUT }" != "$out" ] && printf '%s\n' "$out" | grep -q "$BAZ_SHA" \
    || fail "k7[C01 AC1]: re-run verdict '$out' is not CHECKED_OUT at the origin tip $BAZ_SHA"
  [ "$(git -C "$TMP/wt-k7" rev-parse HEAD)" = "$HEAD_SHA" ] \
    || fail "k7[C01 AC1]: the idempotent re-run moved HEAD ($HEAD_SHA -> $(git -C "$TMP/wt-k7" rev-parse HEAD))"
  ok "k7[C01 AC1]: local-at-origin-tip re-runs CHECKED_OUT at the local sha, HEAD unmoved"
fi

printf 'PASS: ad-416 kickoff checkout smoke (%d ok)\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1