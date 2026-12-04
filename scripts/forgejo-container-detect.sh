#!/usr/bin/env bash
# Changed-container detection for .forgejo/workflows/build-containers.yaml.
# Pure shell + coreutils: the runner image ships no jq or python, so the JSON
# this script writes (and the workflow steps read) is assembled and parsed
# textually. Calendar N and the tag ledger are NOT this script's business —
# scripts/forgejo-tag-state.sh owns that math for every lane.
#
#   detect    stdout a sorted JSON array of the containers/<name> dirs to
#             rebuild, run at the checked-out repo root. An empty set is
#             answered by the ["none"] sentinel cell, never a bare []: the
#             caller's fromJSON matrix needs at least one cell (C16 AC5/D52).
#             The announce rides stderr because stdout IS the captured JSON.
#             Inputs are environment variables: EVENT_NAME (push|
#             pull_request|workflow_call|workflow_dispatch) and EVENT_BEFORE
#             (the payload before, required on the push arm; the all-zero
#             first-fire range shape is retired at C27: the base is
#             per-object derive-latest over the
#             containers/<name>/<20yy.M.N> tags ledger, so there is no range
#             to narrow and no base token to echo). BASE_SHA
#             and HEAD_SHA (pull-request range). SELECT (D21/D26, the unified
#             family item input): blank = today's per-event behavior (a
#             dispatch names nothing, so it builds nothing — the documented
#             no-op); the exact lowercase all = every container with a
#             Dockerfile, the per-object diff bypassed; a comma-separated
#             list = exactly those names with per-item [[:space:]] trim,
#             empty items dropped, and unknown/ungated items dropped WITH the
#             announce (the historical bare-space form arrives as one invalid
#             item and drops loudly).
#             The pull_request arm stays select-blind: a merge-base range is
#             the payload's, not a caller's.
#   sanitize  argv branch name; stdout a Docker-tag-safe rolling/PR component.

set -eu

die() {
  printf 'forgejo-container-detect: %s\n' "$1" >&2
  exit 2
}

detect() {
  local event="${EVENT_NAME:-push}" names n sel
  sel="${SELECT:-}"

  if [ "$event" != pull_request ] && [ "$sel" = all ]; then
    # all (D21/D28): the full domain set, the per-object diff bypassed
    # through the existing empty-tree mechanics minus its bootstrap
    # warning — a deliberate whole set is not a silent-narrowing fallback.
    # The input is a detection bypass, never a safety one: no state write
    # lives here. Event-gated: a SELECT=all on a pull_request fire falls
    # through to the merge-base chain, keeping the arm select-blind as the
    # header promises — a PR build's range belongs to the payload, never
    # to a caller.
    local empty_tree
    empty_tree=$(git mktree < /dev/null)
    printf 'detect: range %s..HEAD (event %s, base=all-input)\n' "$empty_tree" "$event" >&2
    local all_files
    all_files=$(git diff --name-only "$empty_tree" HEAD -- containers/)
    names=$(printf '%s\n' "$all_files" | cut -d/ -f2)
  elif [ "$event" != pull_request ] && { [ "$event" = workflow_dispatch ] || [ -n "$sel" ]; }; then
    # A dispatch names its rebuild list outright (it fires on demand with no
    # commit range behind it, so an empty list builds nothing), and a
    # non-blank SELECT names the set on any other non-PR event. Comma-split
    # with per-item [[:space:]] trim; empty items drop; every item still
    # faces both gates and a drop announces itself by name (D21's
    # never-silent law; the bare-space form retires into one invalid item).
    names=$(
      ( IFS=','; set -f; for item in $sel; do printf '%s\n' "$item"; done ) |
      while IFS= read -r item; do
        n="${item#"${item%%[![:space:]]*}"}"
        n="${n%"${n##*[![:space:]]}"}"
        [ -n "$n" ] || continue
        if printf '%s\n' "$n" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' && [ -f "containers/$n/Dockerfile" ]; then
          printf '%s\n' "$n"
        else
          printf 'detect: dropping select item %s (not a DNS-safe container with a Dockerfile)\n' "$n" >&2
        fi
      done
    )
  elif [ "$event" = pull_request ]; then
    local a b
    a="${BASE_SHA:-}"
    b="${HEAD_SHA:-}"
    # Detection anchors on the merge base of the two payload shas, not
    # the base tip: a base that moved after the head branched must not
    # contribute base-side changes to a PR build, and the trigger filter
    # that dispatched this run already diffs merge-base..head. The raw
    # endpoints go to stderr BEFORE the call: git merge-base exits 1 on
    # an unrelated pair writing nothing, so a red run would otherwise
    # name no endpoint at all.
    printf 'detect: merge-base of %s and %s (event %s)\n' "$a" "$b" "$event" >&2
    a=$(git merge-base "$a" "$b")
    # No `|| true` and no masking pipe on the git call itself: a range that
    # fails to resolve must fail the job, not be reported as "nothing
    # changed" and silently skip the builds it covers.
    local changed
    changed=$(git diff --name-only "$a" "$b" -- containers/)
    names=$(printf '%s\n' "$changed" | cut -d/ -f2)
  else
    # C27 (cf-159, D66/D67/D69): the changed-set walk is the shared tag-state
    # helper's `changed` verb — derive-latest bases PER OBJECT against the
    # containers/<name>/<20yy.M.N> tags ledger (the D69 empty lineage answers
    # with the first-fire include, so the first real fan self-initializes
    # without the bootstrap, D78). No base= token announces: bases are
    # per-object, there is nothing single to name, and no resurrect-shape
    # self-heal exists — an object lagging its derived base simply IS
    # changed (D69 ruling 5). The empty-before die
    # stays scoped to real pushes: no push payload sends an empty before,
    # and its arrival means a wrong accessor or event.
    if [ "$event" = push ] && [ -z "${EVENT_BEFORE:-}" ]; then
      die 'push arm: EVENT_BEFORE is empty, which no push payload sends'
    fi
    local changed_json
    changed_json=$(bash "$(dirname "$0")/forgejo-tag-state.sh" changed containers HEAD) \
      || { echo 'detect: tag-state helper changed walk failed' >&2; exit 1; }
    if [ "$changed_json" = '["none"]' ]; then
      # Nothing moved past its last build: every object sits at its derived
      # base — typically the no-op ref update (before == tip).
      printf 'detect: no container moved past its last build — sentinel cell "none" emitted\n' >&2
      printf '["none"]\n'
      return 0
    fi
    names=$(printf '%s' "$changed_json" | tr -d '[]"' | tr ',' '\n')
  fi

  # Both gates apply to every source, dispatch lists included: a name in a
  # free-text or deleted-since input is not a promise that a buildable
  # directory exists for it.
  local result
  result=$(
    printf '%s\n' "$names" |
      grep -E '^[a-z0-9]+(-[a-z0-9]+)*$' |
      while IFS= read -r n; do
        [ -f "containers/$n/Dockerfile" ] && printf '%s\n' "$n"
      done |
      sort -u |
      json_array
  )
  if [ "$result" = '[]' ]; then
    printf 'detect: changed set empty — sentinel cell "none" emitted\n' >&2
    printf '["none"]\n'
    return 0
  fi
  printf '%s\n' "$result"
}

sanitize() {
  [ "$#" -ge 1 ] || die 'sanitize takes a branch name'
  printf '%s' "$1" |
    tr 'A-Z' 'a-z' |
    tr '/' '-' |
    sed -e 's/[^a-z0-9._-]/-/g' -e 's/--*/-/g' |
    cut -c1-128
}

json_array() {
  local out='' name
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    out="${out:+$out,}\"$name\""
  done
  printf '[%s]\n' "$out"
}

case "${1:-}" in
  detect) detect ;;
  sanitize)
    shift
    sanitize "$@"
    ;;
  *) die 'usage: forgejo-container-detect.sh detect | sanitize <branch>' ;;
esac
