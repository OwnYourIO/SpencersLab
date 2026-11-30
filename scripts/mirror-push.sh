#!/usr/bin/env bash
# Repository-mirror push fan-out for
# .forgejo/workflows/push-mirrors.yaml (cf-159 C07 D20; C08 D34; C10 D39
# rework): the record parse, the vault matching, the per-leg classify and the
# aggregate exit live HERE, not inline in the workflow — the cf-139 R6
# fan-out-home precedent (scripts/argocd-fanout.py is the sync fan-out's home
# for the same reason C04 extracted the duplicated repo-add loop). An inline
# per-destination step block would re-mint the duplication D18's fan-out
# pattern exists to kill.
#
#   targets MIRROR_PUSH_TARGETS — instance VAR, comma- or newline-separated
#           name|branch|url records (D39: the destinations are 100% config,
#           this script holds no route truth). Per-record [[:space:]] trim
#           incl. CR, empty records ignored. The name grammar [a-z0-9-]+ IS
#           the join key to the vault records; the url is https-only (the
#           ssh scheme stays off the fan, D35(2)); the branch is the target
#           ref (the lab value is 'upstream', D14). Posture (D39(c),
#           D40(1)/(2)/(3)/(5)): the FULL record set is validated before the
#           vault is touched or any push runs — a malformed record
#           config-DIES naming the 1-based record index (a silently-skipped
#           row IS mirror loss), url text is never echoed and a bad name is
#           announced as a class only; a duplicate name announces SOFT and
#           keeps the first record (D40(4)). Unset/empty/blank-only is the
#           DESIGNED not-configured state: one ::warning:: naming the
#           surface, exit 0 green, checked before the vault parse. Owner
#           format+posture runbook:
#           .agents/notes/2026-11-30-mirror-push-config.md.
#   vault   MIRROR_PUSH_TOKENS — ONE env, the vault SECRET, comma-then-
#           whitespace-separated name:token records on the record grammar
#           (this vault's own since cf-139 R8 moved the ArgoCD fan-out to
#           delivered key pairs): default-IFS word-split after the comma
#           normalize (terminating, newline-safe per D32(5b) — the
#           documented one-record-per-line mint form keeps the per-line
#           masking doctrine working), first-colon partition into key and
#           token. Values are env-only, never argv, never echoed. Posture
#           (D35(4)): orphan, no-colon and duplicate records announce SOFT
#           and change nothing — deliberately NOT argocd's set-equality RED,
#           because this mint is incremental and the row-side warn below
#           already closes the silent-loss class.
#   select  same family grammar as the builders (D21): blank = every
#           configured destination, 'all' = every configured destination, a
#           comma-separated list = exactly those items with per-item
#           [[:space:]] trim incl. CR; empty items dropped, unknown items
#           dropped LOUD. Case-strict: 'ALL' reads as an item and drops
#           with the announce. Items are literal strings matched against
#           the destination name (the D33 metachar minor folds here, C08): a
#           glob-shaped item drops as an unknown destination, it never
#           selects or expands.
#   posture attempt-ALL then aggregate-red (D23): a dev-upstream refusal
#           must not strand the backup attempt; red iff any leg refused;
#           up-to-date is the calm green; a destination with no token
#           record — or an entirely absent vault, which lands the extra
#           one-annotation warn-all (D35(3), the pending-mint migration
#           window D35(6)) — is the designed not-configured warn-skip.
#           Every push is plain: a refused non-fast-forward is the loud
#           classify, never an overwrite (the mirror must not silently stop
#           being a mirror, D15).

set -eu

die() {
  printf 'mirror-push: %s\n' "$1" >&2
  exit 2
}

# Globbing off for the whole script: the word-splits (target records, select
# items, vault records) are delimiter walks, never pathname requests — a
# '.*' item stays the literal item the drop-announce names. Nothing past
# parsing needs globbing back on: every path the push takes is a quoted
# expansion.
set -f

declare -A TOK=()
declare -A TGT=() # name -> branch|url, first record wins (D40(4))
names=()          # configured names in record order — the emit order

# Pass one (D40(1)): parse and validate EVERY target record before the vault
# parse and before any push work, so a healthy subset can never run while
# the operator believes the full roster is live. Field count is the pipe
# count, not an IFS='|' read triple — a read would silently absorb a fourth
# field into the url (D40(2)). Trim is per-record only (the word-split plus
# the CR normalize); padding inside a field breaks the name grammar and
# dies (D40(3)).
tgt=$(printf '%s' "${MIRROR_PUSH_TARGETS:-}" | tr ',\r' '  ')
idx=0
for rec in $tgt; do
  idx=$((idx + 1))
  pipes="${rec//[!|]/}"
  if [ "${#pipes}" != 2 ]; then
    die "target record ${idx}: field count is not exactly three (expected name|branch|url — record text withheld)"
  fi
  IFS='|' read -r rname rbranch rurl <<< "$rec"
  case "$rname" in
    ''|*[!a-z0-9-]*)
      # Bounded echo (D40(5), the doctrine moved with the roster): a name
      # that fails the identifier grammar could be pasted token text —
      # announce the class, never the text.
      die "target record ${idx}: name is not a destination identifier (record text withheld)"
      ;;
  esac
  if [ -z "$rbranch" ]; then
    die "target record ${idx}: empty branch field (records are name|branch|url)"
  fi
  case "$rurl" in
    https://*) ;;
    *) die "target record ${idx}: url is not https://-prefixed (record text withheld)" ;;
  esac
  if [ -n "${TGT[$rname]:-}" ]; then
    printf 'mirror-push: duplicate target record %s ignored (first wins, D40(4))\n' "$rname" >&2
    continue
  fi
  TGT[$rname]="$rbranch|$rurl"
  names+=("$rname")
done

if [ "${#names[@]}" = 0 ]; then
  # D40(1): this exit precedes the vault parse — with no destinations there
  # is nothing to join, so even the orphan-record soft announce must not
  # fire (n12's ghost stays silent precisely because it cannot).
  echo '::warning::mirror-push: no mirror destinations configured — the MIRROR_PUSH_TARGETS var is unset or empty (owner format runbook: .agents/notes/2026-11-30-mirror-push-config.md)' >&2
  exit 0
fi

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
      [ -n "${TGT[$rname]:-}" ] ||
        printf 'mirror-push: vault record %s names no configured destination (ignored soft, D35(4))\n' "$rname" >&2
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

selected() {
  local sel item
  sel=$(printf '%s' "${SELECT:-}" | tr ',\r' '  ')
  if [ -z "$sel" ] || [ "$sel" = all ]; then
    for item in "${names[@]}"; do
      printf '%s|%s\n' "$item" "${TGT[$item]}"
    done
    return 0
  fi
  for item in $sel; do
    # Default-IFS word-split of the comma-and-CR-normalized list: it
    # terminates the stream (the D32(5b) last-item-drop class) and the split
    # is the per-item [[:space:]] trim the family sentence promises.
    if [ -n "${TGT[$item]:-}" ]; then
      printf '%s|%s\n' "$item" "${TGT[$item]}"
    else
      printf 'mirror-push: dropping unknown destination %s (not a configured name)\n' "$item" >&2
    fi
  done
  return 0
}

attempted=0
refused=0
while IFS='|' read -r name branch url; do
  [ -n "$name" ] || continue
  # The record-side config validation already ran over the FULL set in pass
  # one (D40(1)), so no die class can fire here — only the join lookup.
  attempted=$((attempted + 1))
  tok="${TOK[$name]:-}"
  if [ -z "$tok" ]; then
    printf 'dest=%s result=not-configured detail=no vault record (warn-skip green, D23/D35(6))\n' "$name" >&2
    continue
  fi
  # The C06 composition, moved into the loop: scheme strip over the RECORD
  # url, x-access-token identity slot, credential from the RECORD token,
  # refspec from the record branch, no force form anywhere.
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
  echo '::warning::mirror-push: the MIRROR_PUSH_TOKENS vault is unset or empty — every selected destination warn-skipped (owner mint runbook: .agents/notes/2026-11-30-mirror-push-config.md, D35(3))' >&2
fi
printf 'mirror-push summary: attempted=%d refused=%d\n' "$attempted" "$refused"
exit "$refused"
