#!/usr/bin/env bash
# The tag-state helper for the cf-159 build lanes: the ONE implementation of
# the D67 tag law (immutable per-object state tags
# refs/tags/<charts|containers|templates>/<name>/<Y.M.N>), consumed by every
# lane — the C04 forgejo-helm-repo-add.sh extraction precedent, two copies of
# the derivation drift (D68). Pure shell + coreutils + grep -E: this family
# ships no jq and no python on the runner (the container-detect toolset law).
# Measured 2026-12-04: the whole per-object walk (75 objects, list + scoped
# diff) costs well under a second on the full clone, so no lane needs a
# faster home.
#
# stdout is the machine channel and carries ONLY the answer; every announce
# rides stderr, because `changed` stdout is captured straight into a step
# output (the detect-script law).
#
# Tags here are LIGHTWEIGHT pointers (ruled 2026-12-04, C23): no lane reads a
# tag message and ^{commit} peels both kinds to the commit, so an annotated
# object would add a wrapped object id and nothing else. cr's GitHub release
# tags are a different family and nothing here touches them.
#
# Immutability is the law (D66 ruling 1): a tag is created once and never
# moved, so no push here carries a force spelling of any kind. A refused tag
# update is classified against origin instead — the C14 divergence posture,
# never an overwrite.
#
#   latest        <NS> (arg or env NS) — stdout exactly two lines,
#                 tag=<newest grammar-valid tag> and sha=<that tag peeled>.
#                 An empty lineage answers both keys empty and exits 0: that
#                 is the first-fire signal, not an error (D68). Newest is a
#                 VERSION sort, never a lex sort — lex answers the month
#                 rollover wrong, 2026.9.2 over 2026.12.1 (D67's measured
#                 trap) — and the grammar filter runs before the newest pick,
#                 because a foreign-shaped ref such as a word under the prefix
#                 sorts above every number.
#   next-version  <NS> + env STAMP=Y.M (the build-charts calendar stamp,
#                 unpadded month) — the per-object walk (D69): a same-month
#                 ledger walks N+1, an older ledger restarts at STAMP.1, a
#                 ledger AHEAD of the stamp dies loud (never walk a version
#                 backwards). An empty ledger is NOT answered with STAMP.1:
#                 exit 3 with the announce hands the decision back to the
#                 caller — the chart bump falls back to its tree walk and
#                 bootstrap is the seeding path (D71).
#   changed       <root> <HEAD-ref>, root one of charts|containers|templates.
#                 An item of the lane is a DNS-safe dir under the root carrying
#                 the lane's gate file (Chart.yaml | Dockerfile | main.tf).
#                 It enters the set when git diff --name-only over its own path
#                 from its derived-latest peel to <HEAD-ref> is non-empty, or
#                 when it has no tag at all: no tag = never built = re-covered
#                 now (D66 ruling 1), announced as the first fire. An item
#                 whose newest tag does not peel dies naming the tag — an
#                 unreadable ledger entry is never a silent drop (the C14
#                 marker-resolver orphan posture). stdout is one sorted JSON
#                 array; the empty set is the ["none"] sentinel, never a bare
#                 [] (C16 AC5).
#   mint          <NS> <version> <sha> — composes the full name and
#                 grammar-checks it BEFORE git, so a lane naming a forbidden
#                 object path dies with this message instead of git's ref-lock
#                 fatal (the object paths are un-mintable because the version
#                 must be a numeric triple, D67). A tag that already exists
#                 locally must peel at the expected sha — equal is the green
#                 announce, different is red naming both shas, because
#                 blessing a second content under one version is the class the
#                 immutable law exists to stop. A refused push is classified
#                 against origin: the remote copy peeling at the expected sha
#                 is the already-published credit and stays green (the D70
#                 ruling-7 half-step), a different peel is red naming local
#                 and remote.

set -eu

die() {
  printf 'forgejo-tag-state: %s\n' "$1" >&2
  exit 2
}

announce() {
  printf 'forgejo-tag-state: %s\n' "$1" >&2
}

# The D67 grammar. The item filter is the one the detect gates already carry;
# the numeric triple is what makes the object paths (charts, charts/<name>)
# un-mintable — their third component is never a number.
RE_TAG='^(charts|containers|templates)/[a-z0-9]+(-[a-z0-9]+)*/[0-9]+\.[0-9]+\.[0-9]+$'
RE_DNS='^[a-z0-9]+(-[a-z0-9]+)*$'

derive_latest() { # derive_latest <ns> — newest grammar-valid version tag, empty for an empty lineage
  local ns="$1"
  git tag -l "$ns/*" --sort=-version:refname | grep -E "$RE_TAG" | head -1
}

peel_commit() { # peel_commit <tag> — the commit a tag peels at
  local tag="$1" sha
  sha=$(git rev-parse --verify -q "refs/tags/$tag^{commit}") || sha=''
  [ -n "$sha" ] \
    || die "refs/tags/$tag does not peel to a commit — an unreadable ledger entry; the owner retires or re-points it, nothing is derived or diffed against it"
  printf '%s\n' "$sha"
}

cmd_latest() {
  local ns="${1:-${NS:-}}" tag sha
  [ -n "$ns" ] || die 'latest takes the namespace prefix (arg or env NS), e.g. charts/home-assistant'
  tag=$(derive_latest "$ns")
  if [ -z "$tag" ]; then
    printf 'tag=\nsha=\n'
    return 0
  fi
  sha=$(peel_commit "$tag")
  printf 'tag=%s\nsha=%s\n' "$tag" "$sha"
}

cmd_next_version() {
  local ns="${1:-${NS:-}}" stamp tag ver rest ly lm ln sy sm
  stamp="${STAMP:-}"
  [ -n "$ns" ] || die 'next-version takes the namespace prefix (arg or env NS)'
  [ -n "$stamp" ] || die 'next-version needs env STAMP=Y.M (the run calendar stamp, unpadded month)'
  printf '%s\n' "$stamp" | grep -Eq '^[0-9]+\.[0-9]+$' \
    || die "next-version: STAMP '$stamp' is not Y.M"
  tag=$(derive_latest "$ns")
  if [ -z "$tag" ]; then
    announce "next-version: $ns has no ledger, caller decides (an empty lineage is seeded by bootstrap, never assumed to be $stamp.1)"
    exit 3
  fi
  ver="${tag##*/}"
  ly="${ver%%.*}"
  rest="${ver#*.}"
  lm="${rest%%.*}"
  ln="${rest##*.}"
  # Decimal coercion: a hand-made ledger tag may carry a padded component, and
  # the arithmetic below would read a leading zero as octal.
  ly=$((10#$ly)); lm=$((10#$lm)); ln=$((10#$ln))
  sy=$((10#${stamp%%.*})); sm=$((10#${stamp#*.}))
  if [ "$ly" -gt "$sy" ] || { [ "$ly" -eq "$sy" ] && [ "$lm" -gt "$sm" ]; }; then
    die "next-version: $ns ledger is at $tag, ahead of the clock stamp $sy.$sm — a version never walks backwards (D69); the stamp or the ledger is wrong, the run must not mint below what is published"
  fi
  if [ "$ly" -eq "$sy" ] && [ "$lm" -eq "$sm" ]; then
    printf '%d.%d.%d\n' "$sy" "$sm" "$((ln + 1))"
  else
    printf '%d.%d.1\n' "$sy" "$sm"
  fi
}

cmd_changed() {
  local root="${1:-}" head_ref="${2:-}" gate head_sha objs obj tag sha items='' changed
  case "$root" in
    charts) gate=Chart.yaml ;;
    containers) gate=Dockerfile ;;
    templates) gate=main.tf ;;
    *) die 'changed takes a lane root (charts|containers|templates) and the HEAD ref to diff against' ;;
  esac
  [ -n "$head_ref" ] || die "changed takes the HEAD ref to diff against (changed $root HEAD)"
  [ -d "$root" ] || die "changed: $root/ is missing — run at the checked-out repo root"
  head_sha=$(git rev-parse --verify -q "$head_ref^{commit}") \
    || die "changed: HEAD ref '$head_ref' does not resolve to a commit"
  # The enumeration is the same two gates the detect legs carry (a DNS-safe
  # name, and the lane's own gate file), sorted so the JSON line is sorted
  # whatever the shell's collation order is.
  objs=$(
    for d in "$root"/*/; do
      obj=${d%/}
      obj=${obj##*/}
      printf '%s\n' "$obj" | grep -Eq "$RE_DNS" || continue
      [ -f "$d$gate" ] || continue
      printf '%s\n' "$obj"
    done | LC_ALL=C sort
  )
  while IFS= read -r obj; do
    [ -n "$obj" ] || continue
    tag=$(derive_latest "$root/$obj")
    if [ -z "$tag" ]; then
      announce "changed: $root/$obj no tag - first-fire, the object enters the set (no tag = never built)"
      items="$items\"$obj\","
      continue
    fi
    # No `|| true` anywhere near this diff: an object whose ledger cannot be
    # read is a red run, not an object that looks unchanged. STANDALONE
    # assignment, never a command substitution inside the [ -n … ] test: the
    # test swallows git's 128 and a base whose tree the store cannot read
    # would DROP the object green (C28 r1; the coder lane's l13 class).
    sha=$(peel_commit "$tag")
    changed=$(git diff --name-only "$sha" "$head_sha" -- "$root/$obj")
    if [ -n "$changed" ]; then
      items="$items\"$obj\","
    fi
  done <<< "$objs"
  if [ -z "$items" ]; then
    announce 'changed: changed set empty — sentinel cell "none" emitted'
    printf '["none"]\n'
  else
    printf '[%s]\n' "${items%,}"
  fi
}

cmd_mint() {
  local ns ver want full have remote
  # Arity, not non-emptiness: an empty version is a CANDIDATE NAME (the
  # trailing-slash residue of a half-built name), and the grammar guard has to
  # be the thing that says so — the usage line names no candidate.
  [ "$#" -ge 3 ] \
    || die 'mint takes a namespace, a version and the sha to peel at (mint <NS> <version> <sha>)'
  ns="$1"
  ver="$2"
  want="$3"
  full="$ns/$ver"
  printf '%s\n' "$full" | grep -Eq "$RE_TAG" \
    || die "mint: $full is not a grammar-valid tag name — expected <charts|containers|templates>/<dns-item>/<N.N.N> (D67: the object paths themselves are forbidden tag names)"
  [ -n "$want" ] || die "mint: no sha given to mint $full at"
  have=$(git rev-parse --verify -q "refs/tags/$full^{commit}") || have=''
  if [ -n "$have" ]; then
    if [ "$have" = "$want" ]; then
      announce "mint: $full already exists at $have — the credit is recorded, nothing is created or pushed"
      return 0
    fi
    die "mint: $full already exists peeling at $have, expected $want — tags are immutable (D66 ruling 1), the ledger and this run disagree and the owner reconciles"
  fi
  # The create carries the git ref-lock class the grammar guard cannot see
  # (an object-path ref sitting where a child must go): loud, naming the tag.
  git tag "$full" "$want" \
    || die "mint: git refused to create refs/tags/$full at $want — a ref under an existing object-path ref is the D67 D/F class"
  announce "mint: $full created at $want"
  if git push -q origin "refs/tags/$full"; then
    announce "mint: $full pushed to origin"
    return 0
  fi
  # A refused push is the one place the remote knows more than this run (the
  # D70 ruling-7 half-step, or a lane that published before this tag landed),
  # so origin is asked rather than overwritten.
  git fetch -q origin "refs/tags/$full" \
    || die "mint: $full: the push was refused and refs/tags/$full could not be read from origin — no credit is claimed"
  remote=$(git rev-parse --verify -q 'FETCH_HEAD^{commit}') || remote=''
  [ -n "$remote" ] \
    || die "mint: $full: the push was refused and origin answered no peelable refs/tags/$full — no credit is claimed"
  if [ "$remote" = "$want" ]; then
    announce "mint: $full already-published credit — origin peels at $want, the refused push cost nothing"
    return 0
  fi
  die "mint: $full diverged — origin peels at $remote, this run expected $want — nothing is moved and the owner reconciles (C14 posture)"
}

case "${1:-}" in
  latest)
    shift
    cmd_latest "$@"
    ;;
  next-version)
    shift
    cmd_next_version "$@"
    ;;
  changed)
    shift
    cmd_changed "$@"
    ;;
  mint)
    shift
    cmd_mint "$@"
    ;;
  *) die 'usage: forgejo-tag-state.sh latest <NS> | next-version <NS> (env STAMP=Y.M) | changed <root> <HEAD-ref> | mint <NS> <version> <sha>' ;;
esac
