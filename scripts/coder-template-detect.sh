#!/usr/bin/env bash
# Changed-template detection for
# .forgejo/workflows/coder-template-push.yaml. Pure shell + coreutils: the
# workflow parses the stdout JSON textually.
#
#   detect    stdout a sorted JSON array of the
#             charts/coder/coder-templates/<name> dirs to push, run at the
#             checked-out repo root. An empty set is answered by the
#             ["none"] sentinel cell, never a bare []: the caller's fromJSON
#             matrix needs at least one cell (C16 AC5/D52). The announce
#             rides stderr because stdout IS the captured JSON. A dir is a
#             pushable template only when it is DNS-safe and carries a
#             main.tf. Inputs are environment variables: EVENT_NAME
#             (push|workflow_call|workflow_dispatch — no PR arm, the
#             workflow has no PR trigger) and EVENT_BEFORE (the payload
#             before; the all-zero first-fire range form retired at C27 —
#             the base is per-object derive-latest over the
#             templates/<name>/<20yy.M.N> state tags — D66 ruling 2
#             / D74, STATE ONLY, template versions stay sha-named. An
#             EMPTY before on a real push still dies: no push payload
#             sends one, so its arrival names a broken accessor. The
#             aggregate state ref this lane once read is retired — there
#             is no aggregate input (C27/D66).
#             SELECT (D21/D26, the unified family item input): blank =
#             today's per-event behavior (a dispatch names nothing, so it
#             pushes nothing — the documented no-op); the exact lowercase all
#             = every template with a main.tf, the per-object diff bypassed;
#             a comma-separated list = exactly those names with per-item
#             [[:space:]] trim, empty items dropped, unknown or ungated items
#             dropped WITH the announce (the historical bare-space form
#             arrives as one invalid name and drops loudly).

set -eu

die() {
  printf 'coder-template-detect: %s\n' "$1" >&2
  exit 2
}

detect() {
  local event="${EVENT_NAME:-push}" names n sel
  sel="${SELECT:-}"

  if [ "$sel" = all ]; then
    # all (D21/D28): the full domain set, the per-object diff bypassed
    # through the existing empty-tree mechanics minus its bootstrap
    # warning — a deliberate whole set is not a silent-narrowing fallback.
    # The input is a detection bypass, never a safety one: no state write
    # lives here.
    local empty_tree
    empty_tree=$(git mktree < /dev/null)
    printf 'detect: range %s..HEAD (event %s, base=all-input)\n' "$empty_tree" "$event" >&2
    local all_files
    all_files=$(git diff --name-only "$empty_tree" HEAD -- charts/coder/coder-templates/)
    names=$(printf '%s\n' "$all_files" | cut -d/ -f4)
  elif [ "$event" = workflow_dispatch ] || [ -n "$sel" ]; then
    # A dispatch names its push list outright (it fires on demand with no
    # commit range behind it, so an empty list pushes nothing), and a
    # non-blank SELECT names the set on any other event. Comma-split with
    # per-item [[:space:]] trim; empty items drop; every item still faces
    # both gates and a drop announces itself by name (D21's never-silent
    # law; the bare-space form retires into one invalid item).
    names=$(
      ( IFS=','; set -f; for item in $sel; do printf '%s\n' "$item"; done ) |
      while IFS= read -r item; do
        n="${item#"${item%%[![:space:]]*}"}"
        n="${n%"${n##*[![:space:]]}"}"
        [ -n "$n" ] || continue
        if printf '%s\n' "$n" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' \
          && [ -f "charts/coder/coder-templates/$n/main.tf" ]; then
          printf '%s\n' "$n"
        else
          printf 'detect: dropping select item %s (not a DNS-safe template with a main.tf)\n' "$n" >&2
        fi
      done
    )
  else
    # C27 (cf-159, D66/D67/D74): the changed-set walk orchestrates the
    # shared tag-state helper per object — the universe is
    # charts/coder/coder-templates/* carrying a main.tf, the base is
    # derive-latest over the templates/<name>/<20yy.M.N> state tags (the
    # tag NAMESPACE is repo-root-level per the C27 note, so the grammar
    # keeps three clean roots). The helper's whole-tree `changed` verb
    # enumerates <root>/<obj> dirs — charts/coder/coder-templates is not
    # that shape — so this lane loops the helper's `latest` per object and
    # carries its own path-scoped diff; the grammar, the version sort, the
    # peel law and the die-LOUD unreadable-entry posture stay the helper's,
    # never this script's (no fork of the law). A lagging template simply
    # IS changed, so a lost or cancelled fan is re-covered structurally
    # (D69 ruling 5).
    if [ "$event" = push ] && [ -z "${EVENT_BEFORE:-}" ]; then
      die 'push arm: EVENT_BEFORE is empty, which no push payload sends'
    fi
    local tmpl base dir changed_list='' fallback_listing=''
    for dir in charts/coder/coder-templates/*/; do
      [ -d "$dir" ] || continue
      tmpl=${dir%/}
      tmpl=${tmpl##*/}
      printf '%s\n' "$tmpl" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || continue
      [ -f "charts/coder/coder-templates/$tmpl/main.tf" ] || continue
      base=$(bash "$(dirname "$0")/forgejo-tag-state.sh" latest "templates/$tmpl") \
        || { printf 'detect: templates/%s ledger is unreadable (the newest entry does not peel)\n' "$tmpl" >&2; exit 1; }
      base=$(printf '%s' "$base" | sed -n 's/^sha=//p')
      if [ -z "$base" ]; then
        # No lineage: derive-latest's own fallback shape (D69) — the
        # full-tree diff. It is the union of every object's path-scoped
        # diff, so one listing serves the whole loop; the first real fan
        # self-initializes the ledger this way (D78).
        if [ -z "$fallback_listing" ]; then
          fallback_listing=$(git diff --name-only "$(git mktree < /dev/null)" HEAD -- charts/coder/coder-templates/)
          printf 'detect: no state tags yet — tree fallback over the full diff (first fire)\n' >&2
        fi
        printf '%s\n' "$fallback_listing" \
          | grep -q "^charts/coder/coder-templates/$tmpl/" \
          && changed_list="$changed_list$tmpl"$'\n'
      else
        # No `|| true` and no masking pipe on this diff: a command
        # substitution inside a test hands its status to the TEST, so the
        # standalone assignment is what makes an unresolvable base fail the
        # job at git's exit instead of reading as "unchanged".
        local obj_changed
        obj_changed=$(git diff --name-only "$base" HEAD -- "charts/coder/coder-templates/$tmpl/")
        if [ -n "$obj_changed" ]; then
          changed_list="$changed_list$tmpl"$'\n'
        fi
      fi
    done
    names=$(printf '%s' "$changed_list")
  fi

  # Both gates apply to every source, dispatch lists included: a name in a
  # free-text or deleted-since input is not a promise that a pushable
  # directory exists for it.
  local result
  result=$(
    printf '%s\n' "$names" |
      grep -E '^[a-z0-9]+(-[a-z0-9]+)*$' |
      while IFS= read -r n; do
        [ -f "charts/coder/coder-templates/$n/main.tf" ] && printf '%s\n' "$n"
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
  *) die 'usage: coder-template-detect.sh detect' ;;
esac
