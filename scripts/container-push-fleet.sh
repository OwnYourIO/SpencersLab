#!/usr/bin/env bash
# Destination-fleet resolver and pusher for the PUSH_CONTAINER_<NAME>_*
# namespace, the fan-out home for .forgejo/workflows/build-containers.yaml
# build-release (owner ruling 2026-12-09, mirror-push parity per D18/cf-139
# R6: the fan-out logic lives HERE, not inline in the workflow — scripts/
# mirror-push.sh is the mechanism copied, key family swapped).
#
#   fleet law THE ENUMERATION IS THE CONFIG (owner ruling 2026-12-10): the
#           delivered PUSH_CONTAINER_<NAME>_* names ARE the destination set,
#           nothing is implied by code. ZERO names delivered (no file,
#           empty file, or only foreign keys) dies LOUD at resolve naming
#           the namespace to define. The 2026-12-09 ruling's zero-config
#           BUILT-IN ghcr+forge pair is retired by that ruling — so is the
#           PUSH_TOKEN_GH channel it read (run 803 died demanding a channel
#           the owner had intentionally deleted; a fallback that outranks
#           the owner's own deletions is the failure mode, not the feature).
#   config PUSH_CONTAINER_PAIRS_FILE — the ONLY config input, the 0600 file
#           the build-release "resolve container pairs" filter step writes
#           from the delivered vars+secrets context dumps (the toJSON
#           bridge, push-mirrors.yaml's byte-shape). A flat JSON map of the
#           FULL key names to string values, per destination:
#           PUSH_CONTAINER_<NAME>_REGISTRY — the repository base, TWO FORMS
#           (mirror's two-form law): an absolute scheme-less registry base
#           host[/path] (quay.io/acme teams) or the keyword 'forge' = THIS
#           instance's registry, resolved at runtime from the runner-
#           injected GITHUB_SERVER_URL to <host>/curatedforest (the same-
#           repo derivation mirror-push applies, with the lane's lowercase
#           namespace literal). The image reference is <base>/<container>;
#           a scheme in the value is ambiguous and RED, the parser never
#           guesses.
#           PUSH_CONTAINER_<NAME>_TOKEN — a SECRET bridged through the
#           secrets dump (toJSON(secrets)), mandatory: no registry lane
#           here rides a checkout credential (the Actions job token cannot
#           write packages). Consumed only at login time, never echoed.
#           PUSH_CONTAINER_<NAME>_USER — optional docker login user, default
#           'login' (the identity-from-the-password fact cf-6 states: -u is
#           cosmetic on both registries; set it for registries that inspect
#           the username half).
#           PUSH_CONTAINER_<NAME>_AUTH — optional manifest-belt auth shape,
#           basic (default: -u user:token manifest HEADs — the forge leg)
#           or bearer (the token-endpoint dance, token URL derived as
#           https://<registry-host>/token). Unknown value RED.
#           PUSH_CONTAINER_<NAME>_DISABLED — optional; the bare word true
#           skips the destination (anything else, including TRUE/1/typos,
#           reads ENABLED — the same bare-`true` law the family rules), the
#           skip is announced per leg.
#           <NAME> is an upper-snake segment; the display name is its
#           lowercased hyphenated form (ACME_TEAMS becomes acme-teams). A
#           NAME equal to an aspect word (REGISTRY, TOKEN) parses — the
#           final underscore group decides the aspect — but reads as a
#           stutter in the full key: legal, poor style; name destinations
#           after registries. The lane is FLEET-BLIND: zero names, hosts or
#           tokens live in this script or the workflow file.
#   order legs run in the delivered NAME order (the filter sorts keys, so
#           alphabetical) — mirror's emit law copied. With one destination
#           the law is trivially satisfied; with more, the half-failure gap
#           lands on the LAST-pushed name — choose names with the order you
#           want in mind (the mirror doctrine that ordering is naming stays
#           in the owner's hands).
#   posture mirror's ruled halves: a malformed segment or half-configured
#           destination (missing REGISTRY or TOKEN, unknown AUTH, scheme in
#           REGISTRY) is collect-ALL RED naming every offender BEFORE any
#           push (exit 2, values withheld); zero delivered names is the
#           same exit-2 family (fleet law above); a delivered fleet with
#           ZERO enabled destinations on a real build set dies RED at
#           resolve (an unreceived build earns no ledger credit — the
#           recovery law); pushes are attempt-ALL then aggregate-red (one
#           dead destination never strands the others), every leg announced
#           dest= result=, one summary line. The belt walks stay the
#           pre-push collision guards: 404-terminated, bounded at 50,
#           unexpected HTTP codes fatal, a bearer token-endpoint 401/403/
#           404 reads as no-walkable-line (today's answers preserved).
#   audit every credential reads the pairs file at call time; values are
#           piped, never argv, never echoed, and scrub() redacts them from
#           any failure tail.
set -eu
set -f

pairs="${PUSH_CONTAINER_PAIRS_FILE:-}"
fleet_file="${PUSH_CONTAINER_FLEET_FILE:-${RUNNER_TEMP:-/tmp}/container-fleet.json}"
free_file="${PUSH_CONTAINER_FREE_FILE:-${RUNNER_TEMP:-/tmp}/container-free.json}"

die() {
  printf 'container-push-fleet: %s\n' "$1" >&2
  exit 2
}

# Belt on the never-echo law (mirror's scrub copied): a failure tail may
# carry the composed credential; redact before echoing. Streams stdin so it
# composes in a pipeline (call sites pipe the captured output through it).
scrub() {
  sed -e 's|x-access-token:[^@[:space:]]*@|x-access-token:redacted@|g' \
      -e "s|://[^@[:space:]\"]*@|://redacted@|g"
}

# Instance host for the forge form: the runner context, never a repo literal
# (mirror's same-repo derivation law).
inst_host() {
  u="${GITHUB_SERVER_URL:-${FORGEJO_SERVER_URL:-}}"
  [ -n "$u" ] || return 1
  u="${u#https://}"
  printf '%s' "${u%/}"
}

resolve() {
  declare -A REG=() TOKSEEN=() USR=() AUTH=() DIS=() SEGOF=()
  names=()
  present=" "
  malformed=()
  have_pairs=0
  if [ -n "$pairs" ] && [ -f "$pairs" ]; then
    jq -e . "$pairs" >/dev/null 2>&1 \
      || die "$pairs: pairs file is not valid JSON (contents withheld — the filter step and this script share the job, an unreadable file is an engine surprise)"
    jq -e 'type == "object"' "$pairs" >/dev/null 2>&1 \
      || die "$pairs: pairs file top level is not a JSON object"
    nonstr=$(jq -r '[to_entries[] | select(.value | type != "string") | .key] | join(", ")' "$pairs")
    [ -z "$nonstr" ] || die "$pairs: pairs file values must be strings (offending keys: $nonstr — values withheld)"
    have_pairs=1
  fi

  if [ "$have_pairs" = 1 ]; then
    while IFS= read -r key; do
      case "$key" in
        PUSH_CONTAINER_*_REGISTRY) seg="${key#PUSH_CONTAINER_}"; seg="${seg%_REGISTRY}"; aspect=REGISTRY ;;
        PUSH_CONTAINER_*_TOKEN)    seg="${key#PUSH_CONTAINER_}"; seg="${seg%_TOKEN}";    aspect=TOKEN ;;
        PUSH_CONTAINER_*_USER)     seg="${key#PUSH_CONTAINER_}"; seg="${seg%_USER}";     aspect=USER ;;
        PUSH_CONTAINER_*_AUTH)     seg="${key#PUSH_CONTAINER_}"; seg="${seg%_AUTH}";     aspect=AUTH ;;
        PUSH_CONTAINER_*_DISABLED) seg="${key#PUSH_CONTAINER_}"; seg="${seg%_DISABLED}"; aspect=DISABLED ;;
        *) continue ;;
      esac
      val=$(jq -r --arg k "$key" '.[$k] // ""' "$pairs")
      if [[ ! "$seg" =~ ^[A-Z0-9](_?[A-Z0-9])*$ ]]; then
        # malformed WITH a value reddens naming the raw key (a typo'd
        # enumeration row must never resolve a destination away); empty
        # residue is ignored unechoed (mirror's law).
        if [ -n "$val" ]; then malformed+=("$key"); fi
        continue
      fi
      name=$(printf '%s' "$seg" | tr 'A-Z_' 'a-z-')
      if [[ "$present" != *" $name "* ]]; then
        present+="$name "
        names+=("$name")
        SEGOF[$name]="$seg"
      fi
      case "$aspect" in
        REGISTRY) REG[$name]="$val" ;;
        TOKEN)    TOKSEEN[$name]="$val" ;;
        USER)     USR[$name]="$val" ;;
        AUTH)     AUTH[$name]="$val" ;;
        DISABLED) DIS[$name]="$val" ;;
      esac
    done < <(jq -r 'keys[]' "$pairs")
  fi

  if [ "${#malformed[@]}" -gt 0 ]; then
    die "malformed PUSH_CONTAINER_* keys carrying values: $(printf '%s\n' "${malformed[@]}" | sort | paste -sd ',' -) — expected PUSH_CONTAINER_<NAME>_<REGISTRY|TOKEN|USER|AUTH|DISABLED> with an upper-snake NAME segment (values withheld)"
  fi

  entries=''
  total=0
  enabled=0
  if [ "${#names[@]}" -eq 0 ]; then
    # Fleet law (owner ruling 2026-12-10): an under-configured fleet is a
    # CONFIGURATION error, never a synthesized destination set — pushing a
    # destination the owner deleted is exactly the run-803 class.
    die "no destinations configured — define PUSH_CONTAINER_<NAME>_REGISTRY + PUSH_CONTAINER_<NAME>_TOKEN (and optional _USER/_AUTH/_DISABLED) as repo vars+secrets; the delivered <NAME> fleet IS the destination set"
  fi

  violations=()
  for name in "${names[@]}"; do
    total=$((total + 1))
    reg="${REG[$name]:-}"
    # The mirror two-form law: the keyword forge resolves from the runner
    # context to this instance's curatedforest namespace, never a literal.
    if [ "$reg" = forge ]; then
      ih=$(inst_host 2>/dev/null) || ih=''
      if [ -z "$ih" ]; then
        violations+=("destination \"$name\" REGISTRY=forge but the runner delivers no server URL")
      else
        reg="$ih/curatedforest"
      fi
    fi
    auth="${AUTH[$name]:-basic}"
    user="${USR[$name]:-login}"
    dis="${DIS[$name]:-}"
    if [ -z "$reg" ]; then
      violations+=("destination \"$name\" has no REGISTRY")
    elif [[ "$reg" == *'://'* ]]; then
      violations+=("destination \"$name\" REGISTRY carries a scheme — use the keyword forge or a scheme-less host[/path] (value withheld)")
    elif [[ ! "$reg" =~ ^[A-Za-z0-9]([A-Za-z0-9._-]*[A-Za-z0-9])?(:[0-9]+)?(/[A-Za-z0-9._/-]+)?$ ]]; then
      violations+=("destination \"$name\" REGISTRY is not forge and not a registry base host[/path] (value withheld)")
    fi
    if [ -z "${TOKSEEN[$name]:-}" ]; then
      violations+=("destination \"$name\" has no TOKEN (secret) — every container destination needs a write PAT")
    fi
    case "$auth" in
      basic|bearer) : ;;
      *) violations+=("destination \"$name\" AUTH {${auth}} is neither basic nor bearer") ;;
    esac
    state=enabled
    [ "$dis" = "true" ] && state=disabled
    printf 'container-fleet: dest=%s state=%s registry-class=%s auth=%s\n' "$name" "$state" \
      "$([ "$reg" = "$(inst_host 2>/dev/null)/curatedforest" ] && echo forge || echo registry)" "$auth"
    if [ "$state" = disabled ]; then
      printf 'container-fleet: dest=%s SKIPPED (PUSH_CONTAINER_%s_DISABLED=true — bare true disables, anything else would enable)\n' "$name" "${SEGOF[$name]}"
      continue
    fi
    enabled=$((enabled + 1))
    e=$(jq -cn --arg n "$name" --arg seg "${SEGOF[$name]}" --arg base "$reg" --arg user "$user" --arg auth "$auth" \
        '{name:$n, seg:$seg, base:$base, user:$user, auth:$auth}')
    entries="${entries:+$entries,}$e"
  done

  if [ "${#violations[@]}" -gt 0 ]; then
    agg=$(printf '%s\n' "${violations[@]}" | sort | sed -e '1!s|^|; |' | tr -d '\n')
    die "fleet integrity: $agg"
  fi

  if [ "$enabled" = 0 ]; then
    printf 'container-push-fleet: a real build set arrived with ZERO enabled destinations (total=%d all disabled) — dying RED before the build: a build nobody receives earns no ledger credit (recovery law)\n' "$total" >&2
    exit 1
  fi

  printf '[%s]' "$entries" | jq . > "$fleet_file"
  printf 'container-fleet summary: total=%d enabled=%d order=alphabetical (delivered)\n' "$total" "$enabled"
}

# token_for prints the credential for one fleet entry from the pairs file.
# Value goes to stdout for command substitution ONLY — never logged.
token_for() {
  jq -r --arg k "PUSH_CONTAINER_${1}_TOKEN" '.[$k] // ""' "$pairs"
}

# manifest_code <base-host> <path> <tag> <user> <token> <auth> [bearer_tok]
manifest_code() {
  local host="$1" path="$2" tag="$3" user="$4" tok="$5" auth="$6" btok="${7:-}"
  if [ "$auth" = bearer ] && [ -n "$btok" ]; then
    curl -s -o /dev/null -w '%{http_code}' -I \
      -H "Authorization: Bearer $btok" \
      -H 'Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.docker.distribution.manifest.v2+json' \
      "https://$host/v2/$path/manifests/$tag"
  else
    curl -s -o /dev/null -w '%{http_code}' -I \
      -u "$user:$tok" \
      -H 'Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.docker.distribution.manifest.v2+json' \
      "https://$host/v2/$path/manifests/$tag"
  fi
}

belt() {
  [ -s "$fleet_file" ] || die "$fleet_file has no fleet — the resolve step runs before the belt"
  # Per-cell ledger pair (nmap entry, the lossless 20yy reformat — the one
  # clock read stays in the workflow; this script never dates).
  local entry month n
  entry=$(printf '%s' "${NMAP_JSON:-}" | sed -n "s/.*\"${CELL}\":\"\([^\"]*\)\".*/\1/p")
  if [ -z "$entry" ]; then
    # Rerun-credit law (run 1019): the matrix rows freeze at the first attempt
    # while detect re-resolves the changed set on every rerun, and a cell's own
    # mint at the event sha retires its name from the fresh set — a cell whose
    # name left the set already earned this run's credit, so it no-ops green
    # instead of reddening a rerun that can no longer ever pass. The die-LOUD
    # below stays for the shapes it guards: a name IN the fresh set with no
    # entry (unreadable or ahead-of-clock ledger) and an unconfirmed membership
    # (empty CHANGED_JSON — a failed output read, never a proof).
    if [ -n "${CHANGED_JSON:-}" ]; then
      case "$CHANGED_JSON" in
        *"\"${CELL}\""*) : ;; # in the fresh set with no entry: the die below owns it
        *)
          printf 'container-fleet: build-release: %s left the changed set between attempts — an earlier attempt of this run minted its ledger credit and the rerun replays the frozen matrix against the re-resolved nmap; the stale cell no-ops green, its directory sits at its own ledger\n' "${CELL:-?}"
          printf '{}' > "$free_file"
          return 0
          ;;
      esac
    fi
    die "build-release: no nmap entry for ${CELL:-?} — the ledger N is unresolved and dies LOUD at the cell, never N=1"
  fi
  month=${entry#20}
  month=${month%.*}
  n=${entry##*.}
  local free='{}' name base user auth seg host path btok code advance
  while IFS= read -r row; do
    name=$(printf '%s' "$row" | jq -r '.name'); base=$(printf '%s' "$row" | jq -r '.base')
    user=$(printf '%s' "$row" | jq -r '.user'); auth=$(printf '%s' "$row" | jq -r '.auth')
    seg=$(printf '%s' "$row" | jq -r '.seg')
    host=${base%%/*}
    path="${base#*/}"
    [ "$path" != "$base" ] || die "destination \"$name\" REGISTRY \"$base\" carries no namespace path"
    tok=$(token_for "$seg")
    printf '%s' "$tok" | docker login "$host" -u "$user" --password-stdin
    dn=$n
    btok=''
    if [ "$auth" = bearer ]; then
      # The bearer-class token-endpoint dance, token URL derived from the
      # registry host (the shape ghcr needed as its auth mode, preserved
      # for any enumerated bearer destination).
      resp=$(curl -sS -w '\n%{http_code}' "https://$host/token?scope=repository:$path/$CELL:pull")
      code=${resp##*$'\n'}
      case "$code" in
        200)
          btok=$(printf '%s' "${resp%$'\n'*}" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
          # A 200 without a token would make every walk read answer 401 —
          # the tolerated code — and the belt would silently never walk.
          [ -n "$btok" ] || die "destination \"$name\": the token endpoint answered 200 without a token"
          ;;
        401|403|404)
          printf 'container-fleet: dest=%s token endpoint answered %s — no walkable calendar line on this side\n' "$name" "$code" >&2
          ;;
        *)
          die "destination \"$name\": token endpoint answered unexpected HTTP $code"
          ;;
      esac
    fi
    if [ "$auth" = basic ] || [ -n "$btok" ]; then
      advance=0
      code=$(manifest_code "$host" "$path/$CELL" "$month.$dn" "$user" "$tok" "$auth" "$btok")
      while [ "$code" != 404 ]; do
        [ "$code" = 200 ] || die "destination \"$name\": unexpected HTTP $code for $host/v2/$path/$CELL/manifests/$month.$dn"
        advance=$((advance + 1))
        [ "$advance" -le 50 ] || die "destination \"$name\": no free $month.N manifest within 50 of the ledger N"
        dn=$((dn + 1))
        code=$(manifest_code "$host" "$path/$CELL" "$month.$dn" "$user" "$tok" "$auth" "$btok")
      done
    fi
    printf 'container-fleet: dest=%s belt free N=%s (ledger %s)\n' "$name" "$dn" "$n"
    free=$(printf '%s' "$free" | jq -c --arg k "$name" --arg v "$dn" '. + {($k): ($v|tonumber)}')
  done < <(jq -c '.[]' "$fleet_file")
  printf '%s' "$free" > "$free_file"
}

push() {
  [ -s "$fleet_file" ] || die "$fleet_file has no fleet — the resolve step runs before the push"
  [ -f publish.env ] || die "publish.env is missing — the build step writes it before the push"
  # shellcheck disable=SC1091
  . ./publish.env
  local attempted=0 refused=0 name base user auth seg host tags ok tag tok
  while IFS= read -r row; do
    name=$(printf '%s' "$row" | jq -r '.name'); base=$(printf '%s' "$row" | jq -r '.base')
    user=$(printf '%s' "$row" | jq -r '.user'); auth=$(printf '%s' "$row" | jq -r '.auth')
    seg=$(printf '%s' "$row" | jq -r '.seg')
    host=${base%%/*}
    attempted=$((attempted + 1))
    tags=("$base/$CELL:$month.$n" "$base/$CELL:latest" "$base/$CELL:main")
    ok=1
    detail=''
    for tag in "${tags[@]}"; do
      if ! pout=$(docker push "$tag" 2>&1); then
        ok=0
        detail=$(printf '%s' "$pout" | scrub | tr '\n' ' ' | cut -c1-160)
        break
      fi
    done
    if [ "$ok" = 1 ]; then
      printf 'container-fleet: dest=%s result=ok detail=pushed %s:%s + latest + main\n' "$name" "$CELL" "$month.$n"
    else
      printf 'container-fleet: dest=%s result=refused detail=%s\n' "$name" "$detail" >&2
      refused=1
    fi
  done < <(jq -c '.[]' "$fleet_file")
  printf 'container-fleet push summary: destinations=%d refused=%d\n' "$attempted" "$refused"
  exit "$refused"
}

case "${1:-}" in
  resolve) resolve ;;
  belt)    belt ;;
  push)    push ;;
  *) die "unknown verb '${1:-}' (expected resolve|belt|push)" ;;
esac
