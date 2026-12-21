#!/usr/bin/env bash
# kickoff-mint-branch.sh — attach the run's branch to the run's worktree,
# idempotently. kickoff's mint step, called by both coordinator variants
# through the narrow grant `bash scripts/kickoff-mint-branch.sh *`.
#
# The validation envelope is the safety property: a shell grant matches a
# command string, not a target, so the raw alternative (`git -C * checkout -b *`)
# could aim at the main checkout and flip the hourly scheduled runs off `main`.
# Hence the hard rules below — the mint target must be the root of a LINKED
# worktree of its own repo (the main checkout is never a mint target), and the
# branch must equal the worktree basename (the de-facto run naming invariant,
# MINT path only — the checkout arm attaches an existing remote branch whose
# name carries a slash and cannot equal the slug basename) and pass a
# shell-metacharacter-free refname regex. Arguments are only ever used quoted
# and never eval'd.
#
# Network surface: the mint path makes none. No credentials
# (agent-board-coord-gate.sh's posture). The `--checkout` arm fetches the
# named ref from `origin` (best-effort, inside the script — the coord family's
# git allow covers fetch; the fetch is never a prose-leg coord call).
# Callers run `bash scripts/kickoff-mint-branch.sh <worktree-dir> <branch>`
# (mint) or `… <worktree-dir> <branch> --checkout <ref>` (dep-lane attach to
# the run's OWN PR head) from any cwd; nothing here resolves against $0 except
# the usage line.
#
# Verdict — exactly one stdout line, the coordinators' state machine keys on it:
#   MINTED <branch> <sha>       exit 0  branch created at the worktree's
#                                       current HEAD, so commits made on
#                                       detached HEAD are carried
#   EXISTS <branch> <sha>       exit 0  branch already exists: nothing is
#                                       checked out, a resume run is a no-op
#                                       (sha = branch tip)
#   CHECKED_OUT <branch> <sha>  exit 0  --checkout arm: the existing origin
#                                       ref checked out tracking origin/<ref>
#                                       (sha = the ref's tip). A local branch
#                                       already at the origin tip is the
#                                       idempotent resume (nothing moved); a
#                                       diverged local branch is a REJECT.
#   REJECT <reason>             exit 1  any validation refusal or checkout
#                                       failure, target untouched
#   usage line                  exit 2  wrong arity

set -euo pipefail

# No leading `-` (never an option string), no shell or git-special characters
# (`;`, space, `~`, `*`, `!` all fall out). Git's stricter check-ref-format
# still applies at checkout time; its refusal surfaces as the REJECT arm.
BRANCH_RE='^[A-Za-z0-9._][A-Za-z0-9._/-]*$'

usage() {
  printf 'usage: bash scripts/kickoff-mint-branch.sh <worktree-dir> <branch> [--checkout <ref>]\n' >&2
}

# REJECT reasons may carry git's raw multi-line message; the verdict contract
# keeps every stdout line single, so fold control characters before printing.
oneline() {
  printf '%s' "$1" | tr '\n\r\t' ' ' | tr -s ' ' | sed 's/[[:space:]]*$//'
}

reject() {
  printf 'REJECT %s\n' "$(oneline "$1")"
  exit 1
}

# Arity: 2 args = mint; 4 args with `--checkout` = the dep lane's attach arm.
# Anything else is a usage error — 3 args stay exit 2 (the old suite pins it).
if [ "$#" -eq 2 ]; then
  mode=mint
elif [ "$#" -eq 4 ] && [ "$3" = "--checkout" ]; then
  mode=checkout
  ref=$4
else
  usage; exit 2
fi
dir=$1
branch=$2

[ -d "$dir" ] || reject "worktree dir '$dir' does not exist"
top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) \
  || reject "'$dir' is not inside a git repository"

# Physicalize both sides before comparing: git reports worktree paths with
# symlinks resolved, the caller may have passed either form.
dir_abs=$(realpath -- "$dir" 2>/dev/null) || reject "cannot resolve '$dir'"
top_abs=$(realpath -- "$top" 2>/dev/null) || reject "cannot resolve '$top'"
[ "$dir_abs" = "$top_abs" ] \
  || reject "'$dir' is not the root of a git checkout"

# Linked-vs-main test: in the main checkout git-dir == git-common-dir; in a
# linked worktree git-dir lives under .git/worktrees/, so equality here is
# exactly the "never touch the main checkout" rule.
gitdir=$(git -C "$dir" rev-parse --path-format=absolute --git-dir 2>/dev/null) \
  || reject "cannot resolve git-dir for '$dir'"
commondir=$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) \
  || reject "cannot resolve git-common-dir for '$dir'"
[ "$gitdir" != "$commondir" ] || reject "the main checkout is never a mint target"

if [ "$mode" = mint ]; then
  [[ "$branch" =~ $BRANCH_RE ]] || reject "invalid branch name '$branch'"
  base=$(basename -- "$dir")
  [ "$branch" = "$base" ] || reject "branch '$branch' must equal the worktree basename '$base'"

  # The EXISTS pre-check is the idempotent verdict kickoff's resume path needs;
  # it is not papering over a race — checkout -b below would refuse regardless.
  if sha=$(git -C "$dir" rev-parse --verify "refs/heads/$branch" 2>/dev/null); then
    printf 'EXISTS %s %s\n' "$branch" "$sha"
    exit 0
  fi

  # checkout -b at the worktree's current HEAD is the only mutation this script
  # makes; a detached HEAD with the run's commits on it is carried onto the
  # branch (the cf-50/cf-52 recovery ordering becomes unnecessary).
  if ! out=$(git -C "$dir" checkout -q -b "$branch" 2>&1); then
    reject "checkout -b failed: $out"
  fi
  sha=$(git -C "$dir" rev-parse HEAD 2>/dev/null) \
    || reject "created '$branch' but cannot resolve its sha"
  printf 'MINTED %s %s\n' "$branch" "$sha"
else
  # The ref passes the same metacharacter-safe regex (it admits slashes —
  # renovate/… heads are the target); the branch==basename rule is mint-only.
  [[ "$ref" =~ $BRANCH_RE ]] || reject "invalid ref '$ref'"
  # Best-effort fetch, then the origin/<ref> existence check: a caller whose
  # ref is already fetched still checks out offline; a ref origin does not
  # carry is a REJECT, never a fresh mint standing in for it.
  git -C "$dir" fetch -q origin "+refs/heads/$ref:refs/remotes/origin/$ref" 2>/dev/null || true
  git -C "$dir" rev-parse --verify --quiet "refs/remotes/origin/$ref" >/dev/null \
    || reject "ref '$ref' not found on origin"
  # The EXISTS-guard equivalent for this arm: a local branch already at the
  # origin tip is the idempotent resume (nothing checked out, nothing reset);
  # a diverged local branch is a REJECT — -B would orphan unpushed commits.
  if local_sha=$(git -C "$dir" rev-parse --verify --quiet "refs/heads/$ref"); then
    remote_sha=$(git -C "$dir" rev-parse "refs/remotes/origin/$ref")
    [ "$local_sha" = "$remote_sha" ] \
      || reject "local branch '$ref' has diverged from origin/$ref (local $local_sha, origin $remote_sha) — resolve it by hand; the checkout arm never force-resets"
    printf 'CHECKED_OUT %s %s\n' "$ref" "$local_sha"
    exit 0
  fi
  if ! out=$(git -C "$dir" checkout -q -B "$ref" "origin/$ref" 2>&1); then
    reject "checkout failed: $out"
  fi
  sha=$(git -C "$dir" rev-parse HEAD 2>/dev/null) \
    || reject "checked out '$ref' but cannot resolve its sha"
  printf 'CHECKED_OUT %s %s\n' "$ref" "$sha"
fi
