#!/usr/bin/env bash
# Repository-mirror push fan-out for
# .forgejo/workflows/push-mirrors.yaml (cf-159 C07, D20): the destination
# table, the per-leg classify and the aggregate exit live HERE, not inline in
# the workflow — the cf-139 R6 fan-out-home precedent (scripts/argocd-fanout.py
# is the sync fan-out's home for the same reason C04 extracted the duplicated
# repo-add loop). An inline per-destination step block would re-mint the
# duplication D18's fan-out pattern exists to kill.
#
#   select    the fan-out's own `select` input, same family grammar as the
#             builders (D21): blank = every destination (its today), 'all' =
#             every destination, a comma-separated list = exactly those items
#             with per-item [[:space:]] trim; empty items dropped, unknown
#             items dropped LOUD. Case-strict: 'ALL' reads as an item and
#             drops with the announce.
#   vault     PUSH_URL_<NAME_UPPER> / PUSH_TOKEN_<NAME_UPPER> arrive from the
#             workflow env map, derived here from the row name (D20: the table
#             name IS the placement — one naming authority; a rename here
#             renames what the runbook mints). '-' becomes '_' BEFORE the
#             uppercase so the derived key is the valid identifier
#             PUSH_URL_PROXY_BACKUP.
#   posture   attempt-ALL then aggregate-red (D23): a dev-upstream refusal
#             must not strand the backup attempt, red iff any leg refused;
#             up-to-date is the calm green; an absent placement is the
#             designed not-configured warn-skip (the mint is pending, D16).
#             Every push is plain — a refused non-fast-forward is the loud
#             classify, never an overwrite (the mirror must not silently stop
#             being a mirror, D15).

set -eu

die() {
  printf 'mirror-push: %s\n' "$1" >&2
  exit 2
}

# name|branch rows; the branch is the config field D18 added.
TABLE='
dev|upstream
proxy-backup|upstream
'

selected() {
  local sel="${SELECT:-}" item row key
  if [ -z "$sel" ] || [ "$sel" = all ]; then
    printf '%s\n' "$TABLE"
    return 0
  fi
  # for-in-split over a comma IFS cannot silently drop the last item (the
  # while-read-without-terminating-newline class, D32).
  local IFS=','
  for item in $sel; do
    item="${item#"${item%%[![:space:]]*}"}"
    item="${item%"${item##*[![:space:]]}"}"
    [ -n "$item" ] || continue
    row=$(printf '%s\n' "$TABLE" | grep -E "^${item}\|" || true)
    if [ -n "$row" ]; then
      printf '%s\n' "$row"
    else
      printf 'mirror-push: dropping unknown destination %s (not in the table)\n' "$item" >&2
    fi
  done
  return 0
}

attempted=0
refused=0
while IFS='|' read -r name branch; do
  [ -n "$name" ] || continue
  [ -n "$branch" ] || die "table row for ${name} carries no branch"
  attempted=$((attempted + 1))
  key="${name//-/_}"
  urlvar="PUSH_URL_${key^^}"
  tokvar="PUSH_TOKEN_${key^^}"
  url="${!urlvar:-}"
  tok="${!tokvar:-}"
  if [ -z "$url" ] || [ -z "$tok" ]; then
    printf 'dest=%s result=not-configured detail=vault placement absent (warn-skip green, D23)\n' "$name" >&2
    continue
  fi
  # The C06 composition, moved into the loop: scheme strip, x-access-token
  # identity slot, refspec from the table row, no force form anywhere.
  rest="${url#https://}"
  if push_out=$(git push "https://x-access-token:${tok}@${rest}" "HEAD:refs/heads/${branch}" 2>&1); then
    case "$push_out" in
      *'Everything up-to-date'*)
        printf 'dest=%s result=up-to-date detail=target already current\n' "$name"
        ;;
      *)
        printf 'dest=%s result=ok detail=pushed refs/heads/%s\n' "$name" "$branch"
        ;;
    esac
  else
    printf 'dest=%s result=refused detail=%s\n' "$name" \
      "$(printf '%s' "$push_out" | tr '\n' ' ' | cut -c1-160)" >&2
    refused=1
  fi
done < <(selected)

printf 'mirror-push summary: attempted=%d refused=%d\n' "$attempted" "$refused"
exit "$refused"
