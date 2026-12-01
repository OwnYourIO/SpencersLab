#!/usr/bin/env bash
# Repository mirror-push fan-out for .forgejo/workflows/push-mirrors.yaml
# (cf-159 C07 D20; C08 D34; C10 D39; C11 D41/D42 re-key): the pairs-file
# read, the validator, the per-leg classify and the aggregate exit live
# HERE, not inline in the workflow — the cf-139 R6 fan-out-home precedent
# (scripts/argocd-fanout.py is the sync fan-out's home for the same
# reason). An inline per-destination step block would re-mint the
# duplication D18's fan-out pattern exists to kill.
#
#   config MIRROR_PUSH_PAIRS_FILE — the ONLY config input: the 0600 file
#           the push-mirrors.yaml "resolve mirror pairs" filter step
#           writes from the delivered vars+secrets context dumps. A flat
#           JSON map of the FULL key names to string values — per
#           destination, per aspect: MIRROR_PUSH_<NAME>_TARGET (the
#           https repo URL), MIRROR_PUSH_<NAME>_TOKEN (the write PAT)
#           and the optional MIRROR_PUSH_<NAME>_BRANCH (unset pushes
#           'upstream', D41 verbatim). <NAME> is an upper-snake segment;
#           the destination display name is its lowercased hyphenated
#           form (PROXY_BACKUP becomes proxy-backup — the argocd segment
#           law, D41(1)). The fan is FLEET-BLIND: zero names, URLs or
#           branches live in this file; adding or retiring a destination
#           is instance-key work, never an edit here. Values arrive
#           through the file only — never argv, never echoed. Owner
#           schema and posture runbook:
#           .agents/notes/2026-11-30-mirror-push-config.md.
#   posture the ruled two halves (D41(2)/(3), argocd's stance): a
#           fully-unconfigured fleet — no file delivered, or no segment
#           with a non-empty TARGET — is the designed warn-green: ONE
#           column-0 ::warning:: naming the MIRROR_PUSH_*_TARGET family
#           and the runbook, exit 0, the next push covers it. Setup
#           errors go RED (exit 2) BEFORE any push, gating the whole
#           fleet: a corrupt pairs file (path and class only — engine
#           surprise); a malformed key segment carrying a value (the raw
#           KEYS are echoed — key text is name-shaped, values never are,
#           argocd's law); or, in a configured fleet, a half pair in
#           either direction (TARGET without TOKEN, TOKEN or BRANCH
#           without a pair) and the all-empty residue of a one-sided
#           key delete — collected into ONE category-sorted message,
#           because first-error-raise hides half a broken fleet
#           (D42(3)). Malformed VALUES are red too (D41(4); C13): TARGET
#           must start https:// and carry no @, no query and no
#           whitespace (the composition injects credentials after the
#           scheme; a pasted stray space otherwise dies in curl with an
#           illegible scrubbed audit line); BRANCH must not contain
#           whitespace. Empty string reads as absent — the engine
#           delivers unset keys empty (argocd's ported law).
#   select  same family grammar as the builders (D21): blank = every
#           delivered destination, 'all' = every delivered destination, a
#           comma-separated list = exactly those items with per-item
#           [[:space:]] trim incl. CR; empty items dropped, unknown items
#           dropped LOUD. Case-strict: 'ALL' reads as an item and drops
#           with the announce. Items are literal strings matched against
#           the destination name (the D33 metachar minor): a glob-shaped
#           item drops as an unknown destination, it never selects or
#           expands. The workflow gates its own list arm BEFORE invoking
#           (D42(6)); this walk is the direct-run seam plus belt.
#   push    attempt-ALL then aggregate-red (D23): one refused leg must
#           not strand the others; red iff any leg refused; up-to-date
#           is the calm green. Every push is plain: a refused
#           non-fast-forward is the loud classify, never an overwrite
#           (the mirror must not silently stop being a mirror, D15).

set -eu

die() {
  printf 'mirror-push: %s\n' "$1" >&2
  exit 2
}

# Globbing off for the whole script: the SELECT walk is a delimiter walk,
# never a pathname request — a '.*' item stays the literal item the
# drop-announce names. Nothing past parsing needs globbing back on: every
# path the push takes is a quoted expansion.
set -f

# Column-0 kill line, minted once and suite-pinned byte-exact (the argocd
# micro-call a precedent, D42(3)): the unconfigured fleet is the designed
# warn-green state, and the operator is pointed at the key-set runbook.
WARN_UNCONFIGURED='::warning::mirror-push: no mirror destinations configured (no MIRROR_PUSH_*_TARGET keys with values) — fan-out skipped, the next push covers it (owner schema runbook: .agents/notes/2026-11-30-mirror-push-config.md)'

pairs="${MIRROR_PUSH_PAIRS_FILE:-}"
if [ -z "$pairs" ] || [ ! -f "$pairs" ] || [ ! -s "$pairs" ]; then
  # The unset lane (D41(3), D42(3)(i)): no path named, no file delivered,
  # or a zero-byte file — read as the empty-delivery shapes of the
  # unconfigured fleet. A missing file is RULED warn-green here, not
  # argocd's ConfigError: the filter runs earlier in the SAME job, so a
  # broken filter reddens the job long before this step could run — the
  # fan only ever sees these shapes when nothing was delivered.
  # Non-empty content that cannot be parsed is the engine-surprise RED
  # lane below, never this one.
  echo "$WARN_UNCONFIGURED" >&2
  exit 0
fi

# Engine-surprise lane (D42(3)(ii)): a pairs file the filter cannot have
# written is RED even before the unset check — path and class only, never
# contents. The filter and this script share the job, so an unreadable or
# oddly-shaped file is a broken delivery, not a missing config.
if ! jq -e . "$pairs" >/dev/null 2>&1; then
  die "$pairs: pairs file is not valid JSON (contents withheld — the filter step and this script share the job, an unreadable file is an engine surprise)"
fi
if ! jq -e 'type == "object"' "$pairs" >/dev/null 2>&1; then
  die "$pairs: pairs file top level is not a JSON object"
fi
nonstr=$(jq -r '[to_entries[] | select(.value | type != "string") | .key] | join(", ")' "$pairs")
if [ -n "$nonstr" ]; then
  die "$pairs: pairs file values must be strings (offending keys: $nonstr — values withheld)"
fi

declare -A TGT=() TOK=() BR=()
names=()      # display names in delivered (sorted-key) order — the emit order
present=" "   # membership marker, space-padded for the literal substring test
malformed=()  # family keys whose raw segment breaks the upper-snake law

# One pass over the keys (D42(2)): a key belongs to the family iff it is
# MIRROR_PUSH_<SEG>_<TARGET|TOKEN|BRANCH> (the dead C10-era blob names and
# everything else match no aspect suffix — silent by construction,
# argocd's law). SEG must be upper-snake with single underscores (argocd's
# SEG/CAT pair: the lowercased hyphen-mapped display name stays injective).
# A malformed segment carrying a VALUE reddens naming the raw KEY;
# malformed empty residue is ignored unechoed.
while IFS= read -r key; do
  case "$key" in
    MIRROR_PUSH_*_TARGET) seg="${key#MIRROR_PUSH_}"; seg="${seg%_TARGET}"; aspect=TARGET ;;
    MIRROR_PUSH_*_TOKEN)  seg="${key#MIRROR_PUSH_}"; seg="${seg%_TOKEN}";  aspect=TOKEN ;;
    MIRROR_PUSH_*_BRANCH) seg="${key#MIRROR_PUSH_}"; seg="${seg%_BRANCH}"; aspect=BRANCH ;;
    *) continue ;;
  esac
  val=$(jq -r --arg k "$key" '.[$k] // ""' "$pairs")
  if [[ ! "$seg" =~ ^[A-Z0-9](_?[A-Z0-9])*$ ]]; then
    if [ -n "$val" ]; then
      malformed+=("$key")
    fi
    continue
  fi
  name=$(printf '%s' "$seg" | tr 'A-Z_' 'a-z-')
  if [[ "$present" != *" $name "* ]]; then
    present+="$name "
    names+=("$name")
  fi
  case "$aspect" in
    TARGET) TGT[$name]="$val" ;;
    TOKEN) TOK[$name]="$val" ;;
    BRANCH) BR[$name]="$val" ;;
  esac
done < <(jq -r 'keys[]' "$pairs")

# Malformed-with-value outranks the unset lane (argocd's discover stance,
# D42(3)(iii)): a typo'd enumeration row must never warn-green a
# destination away. Key text is name-shaped — echo-safe.
if [ "${#malformed[@]}" -gt 0 ]; then
  die "malformed MIRROR_PUSH_* keys carrying values: $(printf '%s\n' "${malformed[@]}" | sort | paste -sd ',' -) — expected MIRROR_PUSH_<NAME>_<TARGET|TOKEN|BRANCH> with an upper-snake NAME segment (values withheld)"
fi

# TARGET presence decides configured-vs-kill (D42(3)(i); D41(3) ports
# argocd's unset lane, and the n12 family pins it: a TOKEN-only or
# BRANCH-only delivery is still an unconfigured fleet).
configured=0
for name in "${names[@]}"; do
  if [ -n "${TGT[$name]:-}" ]; then
    configured=1
  fi
done
if [ "$configured" = 0 ]; then
  echo "$WARN_UNCONFIGURED" >&2
  exit 0
fi

# Configured fleet: COLLECT-ALL per-segment violations into ONE
# category-sorted message (D42(3)(iv) — the argocd stance, first-error-
# raise hides half a broken fleet). A destination exists when its TARGET
# carries a value; TOKEN must ride with it (D41(2) half-pair red both
# directions); a BRANCH row without a pair is the same red, and
# empty-string reads as absent throughout (D42(4)). Values are checked
# here, at the file read (D41(4) relocation).
violations=()
declare -A FLEET=()
fnames=()
for name in "${names[@]}"; do
  url="${TGT[$name]:-}"
  tok="${TOK[$name]:-}"
  branch="${BR[$name]:-}"
  if [ -z "$url" ] && [ -z "$tok" ]; then
    if [ -n "$branch" ]; then
      violations+=("destination \"$name\" has BRANCH without a TARGET/TOKEN pair")
    elif [ -n "${TGT[$name]+x}" ] && [ -n "${TOK[$name]+x}" ]; then
      violations+=("destination \"$name\" keys are present but every value is empty (retire a destination by removing the whole key set together)")
    fi
    continue
  fi
  if [ -z "$tok" ]; then
    violations+=("destination \"$name\" has TARGET without a TOKEN")
  elif [ -z "$url" ]; then
    violations+=("destination \"$name\" has TOKEN without a TARGET")
  fi
  badval=0
  if [ -n "$url" ]; then
    case "$url" in
      https://*) : ;;
      *)
        violations+=("destination \"$name\" TARGET is not an https URL (url text withheld)")
        badval=1
        ;;
    esac
    case "$url" in
      *@*|*'?'*)
        violations+=("destination \"$name\" TARGET must not carry @ userinfo or a query (url text withheld)")
        badval=1
        ;;
    esac
    case "$url" in
      *[[:space:]]*)
        violations+=("destination \"$name\" TARGET contains whitespace (url text withheld)")
        badval=1
        ;;
    esac
  fi
  if [ -n "$branch" ]; then
    case "$branch" in
      *[[:space:]]*)
        violations+=("destination \"$name\" BRANCH contains whitespace")
        badval=1
        ;;
    esac
  fi
  if [ -n "$url" ] && [ -n "$tok" ] && [ "$badval" = 0 ]; then
    FLEET[$name]="$name|${url%/}|${branch:-upstream}"
    fnames+=("$name")
  fi
done
if [ "${#violations[@]}" -gt 0 ]; then
  # Messages quote the segment, never a value; sorting reads by
  # destination name (category order, argocd's join-with-"; " shape).
  agg=$(printf '%s\n' "${violations[@]}" | sort | sed -e '1!s|^|; |' | tr -d '\n')
  die "pair integrity: $agg"
fi

selected() {
  local sel item
  sel=$(printf '%s' "${SELECT:-}" | tr ',\r' '  ')
  if [ -z "$sel" ] || [ "$sel" = all ]; then
    for item in "${fnames[@]}"; do
      printf '%s\n' "${FLEET[$item]}"
    done
    return 0
  fi
  for item in $sel; do
    # Default-IFS word-split of the comma-and-CR-normalized list: it
    # terminates the stream (the D32(5b) last-item-drop class) and the
    # split is the per-item [[:space:]] trim the family sentence promises.
    if [ -n "${FLEET[$item]:-}" ]; then
      printf '%s\n' "${FLEET[$item]}"
    else
      printf 'mirror-push: dropping unknown destination %s (not a delivered name)\n' "$item" >&2
    fi
  done
  return 0
}

attempted=0
refused=0
while IFS='|' read -r name url branch; do
  [ -n "$name" ] || continue
  # The pairs validation above ran over the FULL delivered set before any
  # push (D42(3)), so no die class can fire here — only the per-leg walk.
  attempted=$((attempted + 1))
  tok="${TOK[$name]:-}"
  # The C06 composition over the PAIRS-READ values (D42(2)): scheme strip,
  # x-access-token identity slot, credential from the TOKEN key, refspec
  # from the BRANCH key (default upstream), no force form anywhere.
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
    # credential AND the composed URL whatever the client renders of
    # either, then the bounded cut applies.
    safe=$(printf '%s' "$push_out" \
      | sed -e 's|x-access-token:[^@[:space:]]*@|x-access-token:redacted@|g' \
            -e 's|https://[^[:space:]"'"'"']*|https://REDACTED|g')
    printf 'dest=%s result=refused detail=%s\n' "$name" \
      "$(printf '%s' "$safe" | tr '\n' ' ' | cut -c1-160)" >&2
    refused=1
  fi
done < <(selected)

printf 'mirror-push summary: attempted=%d refused=%d\n' "$attempted" "$refused"
exit "$refused"
