#!/usr/bin/env bash
# Repository-mirror push fan-out for
# .forgejo/workflows/push-mirrors.yaml (cf-159 C07 D20; C08 D34 rework): the
# destination roster, the vault matching, the per-leg classify and the
# aggregate exit live HERE, not inline in the workflow — the cf-139 R6
# fan-out-home precedent (scripts/argocd-fanout.py is the sync fan-out's home
# for the same reason C04 extracted the duplicated repo-add loop). An inline
# per-destination step block would re-mint the duplication D18's fan-out
# pattern exists to kill.
#
#   roster  the name|branch|url rows below. The row name keys the vault
#           record; the urls are public repo addresses — checked-in
#           non-secret route truth per the argocd-fanout.json precedent,
#           both forms live-verified (D35(2)). Adding a destination is one
#           row here + one record in the vault: zero YAML (D34).
#   vault   MIRROR_PUSH_TOKENS — ONE env, comma-then-whitespace-separated
#           name:token records on the record grammar (this vault's own
#           since cf-139 R8 moved the ArgoCD fan-out to delivered key
#           pairs): default-IFS word-split after the comma normalize
#           (terminating, newline-safe
#           per D32(5b) — the documented one-record-per-line mint form keeps
#           the per-line masking doctrine working), first-colon partition
#           into key and token. Values are env-only, never argv, never
#           echoed. Posture (D35(4)): orphan, no-colon and duplicate records
#           announce SOFT and change nothing — deliberately NOT argocd's
#           set-equality RED, because this mint is incremental and the
#           row-side warn below already closes the silent-loss class.
#   select  same family grammar as the builders (D21): blank = every
#           destination (its today), 'all' = every destination, a
#           comma-separated list = exactly those items with per-item
#           [[:space:]] trim; empty items dropped, unknown items dropped
#           LOUD. Case-strict: 'ALL' reads as an item and drops with the
#           announce. Items are literal strings matched against the row
#           name (the D33 metachar minor folds here, C08): a glob-shaped
#           item drops as an unknown destination, it never selects or
#           expands.
#   posture attempt-ALL then aggregate-red (D23): a dev-upstream refusal
#           must not strand the backup attempt; red iff any leg refused;
#           up-to-date is the calm green; a row with no record — or an
#           entirely absent vault, which lands the extra one-annotation
#           warn-all (D35(3), the pending-mint migration window D35(6)) — is
#           the designed not-configured warn-skip. Every push is plain: a
#           refused non-fast-forward is the loud classify, never an
#           overwrite (the mirror must not silently stop being a mirror,
#           D15).

set -eu

die() {
  printf 'mirror-push: %s\n' "$1" >&2
  exit 2
}

# Globbing off for the whole script: the word-splits (select items, vault
# records) are delimiter walks, never pathname requests — a '.*' item stays
# the literal item the drop-announce names. Nothing past parsing needs
# globbing back on: every path the push takes is a quoted expansion.
set -f

declare -A TOK=()

# name|branch|url roster — the branch is the config field D18 added, the url
# the route truth D34 checked in (both verified https forms, D35(2)).
TABLE='
dev|upstream|https://git.scifi.farm/CuratedForest/SpencersLab.git
proxy-backup|upstream|https://git.scifi.farm/CuratedForest/Proxy-Backup.git
'

roster_has() { # fixed-string compare on the row name field (folded D33 minor)
  local row
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    if [ "${row%%|*}" = "$1" ]; then
      return 0
    fi
  done <<< "$TABLE"
  return 1
}

selected() {
  local sel item row
  sel=$(printf '%s' "${SELECT:-}" | tr ',' ' ')
  if [ -z "$sel" ] || [ "$sel" = all ]; then
    printf '%s\n' "$TABLE"
    return 0
  fi
  for item in $sel; do
    # Default-IFS word-split of the comma-normalized list: it terminates the
    # stream (the D32(5b) last-item-drop class) and the split is the
    # per-item [[:space:]] trim the family sentence promises.
    if roster_has "$item"; then
      while IFS= read -r row; do
        [ -n "$row" ] || continue
        [ "${row%%|*}" = "$item" ] && printf '%s\n' "$row"
      done <<< "$TABLE"
    else
      printf 'mirror-push: dropping unknown destination %s (not in the roster)\n' "$item" >&2
    fi
  done
  return 0
}

vault_empty=0
[ -n "${MIRROR_PUSH_TOKENS:-}" ] || vault_empty=1

recs=$(printf '%s' "${MIRROR_PUSH_TOKENS:-}" | tr ',' ' ')
for rec in $recs; do
  case "$rec" in
    *:*)
      rname="${rec%%:*}"
      rtok="${rec#*:}"
      case "$rname" in
        ''|*[!a-z0-9-]*)
          # Bounded echo (D35(4)): announcing a name that fails the
          # destination identifier grammar could echo a pasted token —
          # announce the class, never the text.
          printf 'mirror-push: vault record rejected (name is not a destination identifier — text withheld)\n' >&2
          continue
          ;;
      esac
      if [ -z "$rtok" ]; then
        printf 'mirror-push: vault record %s rejected (empty token)\n' "$rname" >&2
        continue
      fi
      if [ -n "${TOK[$rname]:-}" ]; then
        printf 'mirror-push: duplicate vault record %s ignored (first wins, D35(4))\n' "$rname" >&2
        continue
      fi
      TOK[$rname]="$rtok"
      roster_has "$rname" ||
        printf 'mirror-push: vault record %s names no roster destination (ignored soft, D35(4))\n' "$rname" >&2
      ;;
    *)
      case "$rec" in
        *[!a-z0-9-]*)
          printf 'mirror-push: vault record rejected (malformed: no colon, not an identifier — text withheld)\n' >&2
          ;;
        *)
          printf 'mirror-push: vault record %s rejected (malformed: no colon)\n' "$rec" >&2
          ;;
      esac
      ;;
  esac
done

attempted=0
refused=0
while IFS='|' read -r name branch url; do
  [ -n "$name" ] || continue
  # Read-time validation (D35(2)): a malformed roster row is config, so it
  # config-DIEs before any record lookup or push attempt.
  [ -n "$branch" ] || die "roster row ${name}: empty branch field (rows are name|branch|url)"
  case "$url" in
    https://*) ;;
    *) die "roster row ${name}: url is not https://-prefixed (the checked-in route truth is the verified https form, D35(2))" ;;
  esac
  attempted=$((attempted + 1))
  tok="${TOK[$name]:-}"
  if [ -z "$tok" ]; then
    printf 'dest=%s result=not-configured detail=no vault record (warn-skip green, D23/D35(6))\n' "$name" >&2
    continue
  fi
  # The C06 composition, moved into the loop: scheme strip over the ROW url,
  # x-access-token identity slot, credential from the RECORD, refspec from
  # the table branch, no force form anywhere.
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
    # Belt on the never-echo law: the classify detail scrubs the composed
    # credential whatever the client renders of its own URL.
    safe=$(printf '%s' "$push_out" | sed 's|x-access-token:[^@[:space:]]*@|x-access-token:redacted@|g')
    printf 'dest=%s result=refused detail=%s\n' "$name" \
      "$(printf '%s' "$safe" | tr '\n' ' ' | cut -c1-160)" >&2
    refused=1
  fi
done < <(selected)

if [ "$vault_empty" = 1 ] && [ "$attempted" -gt 0 ]; then
  echo '::warning::mirror-push: the MIRROR_PUSH_TOKENS vault is unset or empty — every selected destination warn-skipped (owner mint runbook: push-mirrors.yaml header, D35(3))' >&2
fi
printf 'mirror-push summary: attempted=%d refused=%d\n' "$attempted" "$refused"
exit "$refused"
