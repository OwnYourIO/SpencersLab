#!/usr/bin/env bash
# Destination-fleet resolver and publisher for the CHART_PUSH_<NAME>_*
# namespace, the fan-out home for .forgejo/workflows/build-charts.yaml's
# merged publisher (owner ruling 2026-12-09, mirror-push parity per
# D18/cf-139 R6: the fan-out logic lives HERE, not inline in the workflow —
# scripts/mirror-push.sh is the mechanism copied, key family swapped;
# scripts/container-push-fleet.sh is the lane twin).
#
#   config CHART_PUSH_PAIRS_FILE — the ONLY config input, the 0600 file the
#           publisher's "resolve chart pairs" filter step writes from the
#           delivered vars+secrets context dumps (the toJSON bridge,
#           push-mirrors.yaml's byte-shape). Flat JSON map, full keys:
#           CHART_PUSH_<NAME>_TYPE — mandatory, which PROTOCOL the
#           destination speaks. The chart lane's destinations are
#           heterogeneous (GitHub Releases + the gh-pages index via cr is
#           not the instance Helm registry's package-API POST), so the
#           kind is config, not code: 'github' or 'helm'. Unknown RED.
#           github legs: _OWNER + _REPO (mandatory), _TOKEN (secret,
#           mandatory), _HOST (optional, default github.com — the pages
#           remote composes https://<host>/<owner>/<repo>.git; the BUILT-IN
#           github leg instead rides the lane's proven PUSH_URL slot, the
#           instance-side var that already carries the proxy-shaped URL).
#           helm legs: _REGISTRY (mandatory, TWO FORMS per mirror's law:
#           an absolute https:// URL of a Forgejo-family package API host,
#           or the keyword 'forge' = this instance's registry, resolved at
#           runtime from the runner-injected GITHUB_SERVER_URL — the
#           same-repo derivation, never a repo literal), _NAMESPACE
#           (optional, default curatedforest — the lowercase namespace
#           law), _REPO (optional, default charts — the API repo segment),
#           _TOKEN (secret, mandatory). The helm leg speaks the
#           Forgejo-family /api/packages/<ns>/helm/ interface (index.yaml
#           read + tarball POST); a registry of any other shape needs a
#           new TYPE added here (a code change, by design — the parser
#           never guesses a protocol).
#           CHART_PUSH_<NAME>_DISABLED — optional; the bare word true
#           skips the destination (anything else, including TRUE/1/typos,
#           reads ENABLED — the family bare-`true` law), the skip is
#           announced per leg.
#           <NAME> is an upper-snake segment, display = lowercased
#           hyphenated (mirror's injective mapping).
#   order legs run in the delivered NAME order (alphabetical — mirror's
#           emit law). The BUILT-IN fleet keeps the lane's established
#           GitHub-first-then-registry order; the merged publisher has
#           always run the cr block before the registry block from ONE
#           package cycle, and that cycle is unaffected by order (both
#           legs read the same .cr-release-packages).
#   bootstrap ZERO CHART_PUSH_* keys delivered => the BUILT-IN pair
#           (github OwnYourIO/SpencersLab on the proven PUSH_URL +
#           CR_TOKEN channel; helm forge/curatedforest/charts on the
#           FORGE_PKG_TOKEN channel) — the pre-ruling publisher
#           byte-equivalent, nothing to configure. Once ANY name IS
#           configured the enumeration IS the destination set: no
#           built-in is implied (resolve announces mode=enumerated and
#           every delivered name).
#   posture mirror's halves: malformed segment / unknown TYPE / half
#           config (missing OWNER/REPO/TOKEN on github, missing
#           REGISTRY/TOKEN on helm, scheme-less registry, unknown
#           AUTH-class value) is collect-ALL RED naming every offender
#           BEFORE any publish (exit 2, values withheld). The
#           zero-enabled decision lives with the WORKFLOW (the Derive
#           step reddens a credited set over a zero-enabled fleet — the
#           publisher alone cannot know whether anything was credited,
#           so resolve never reddens for emptiness by itself; it
#           announces enabled=0 and the Derive verdict fires). Publish
#           legs are attempt-ALL then aggregate-red (one dead
#           destination never strands the other's ship), per-leg audit
#           lines dest=/result=, one summary line each verb. cr's
#           --skip-existing and the registry's skip-if-in-index guard
#           keep an in-place re-run churn-free (unchanged law).
#   audit builtin credentials read the step-env channels (CR_TOKEN,
#           PUSH_URL, FORGE_PKG_TOKEN — the existing bindings, the
#           D22-containment shape the t8 fences pin); dynamic entries
#           read their _TOKEN value from the pairs file at call time.
#           Values are piped or quoted-env only, never argv, never
#           echoed; scrub() redacts from any failure tail.
set -eu
set -f

pairs="${CHART_PUSH_PAIRS_FILE:-}"
fleet_file="${CHART_PUSH_FLEET_FILE:-${RUNNER_TEMP:-/tmp}/chart-fleet.json}"

die() {
  printf 'chart-push-fleet: %s\n' "$1" >&2
  exit 2
}

# Belt on the never-echo law (mirror's scrub copied): a failure tail may
# carry the composed credential; redact before echoing. Streams stdin so it
# composes in a pipeline (call sites pipe the captured output through it).
scrub() {
  sed -e 's|x-access-token:[^@[:space:]]*@|x-access-token:redacted@|g' \
      -e "s|://[^@[:space:]\"]*@|://redacted@|g"
}

# token_for <cred> <seg> <envname>: pairs-file secret or step-env channel.
token_for() {
  local cred="$1" seg="$2" envname="$3"
  if [ "$cred" = builtin ]; then
    printf '%s' "${!envname:-}"
  else
    jq -r --arg k "CHART_PUSH_${seg}_TOKEN" '.[$k] // ""' "$pairs"
  fi
}

resolve() {
  declare -A TYPE=() REG=() OWNER=() REPO=() NS=() HOSTV=() TOKSEEN=() DIS=() SEGOF=()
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
        CHART_PUSH_*_TYPE)      seg="${key#CHART_PUSH_}"; seg="${seg%_TYPE}";      aspect=TYPE ;;
        CHART_PUSH_*_REGISTRY)  seg="${key#CHART_PUSH_}"; seg="${seg%_REGISTRY}";  aspect=REGISTRY ;;
        CHART_PUSH_*_OWNER)     seg="${key#CHART_PUSH_}"; seg="${seg%_OWNER}";     aspect=OWNER ;;
        CHART_PUSH_*_REPO)      seg="${key#CHART_PUSH_}"; seg="${seg%_REPO}";      aspect=REPO ;;
        CHART_PUSH_*_NAMESPACE) seg="${key#CHART_PUSH_}"; seg="${seg%_NAMESPACE}"; aspect=NAMESPACE ;;
        CHART_PUSH_*_HOST)      seg="${key#CHART_PUSH_}"; seg="${seg%_HOST}";      aspect=HOST ;;
        CHART_PUSH_*_TOKEN)     seg="${key#CHART_PUSH_}"; seg="${seg%_TOKEN}";     aspect=TOKEN ;;
        CHART_PUSH_*_DISABLED)  seg="${key#CHART_PUSH_}"; seg="${seg%_DISABLED}";  aspect=DISABLED ;;
        *) continue ;;
      esac
      val=$(jq -r --arg k "$key" '.[$k] // ""' "$pairs")
      if [[ ! "$seg" =~ ^[A-Z0-9](_?[A-Z0-9])*$ ]]; then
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
        TYPE) TYPE[$name]="$val" ;;
        REGISTRY) REG[$name]="$val" ;;
        OWNER) OWNER[$name]="$val" ;;
        REPO) REPO[$name]="$val" ;;
        NAMESPACE) NS[$name]="$val" ;;
        HOST) HOSTV[$name]="$val" ;;
        TOKEN) TOKSEEN[$name]="$val" ;;
        DISABLED) DIS[$name]="$val" ;;
      esac
    done < <(jq -r 'keys[]' "$pairs")
  fi
  if [ "${#malformed[@]}" -gt 0 ]; then
    die "malformed CHART_PUSH_* keys carrying values: $(printf '%s\n' "${malformed[@]}" | sort | paste -sd ',' -) — expected CHART_PUSH_<NAME>_<TYPE|REGISTRY|OWNER|REPO|NAMESPACE|HOST|TOKEN|DISABLED> with an upper-snake NAME segment (values withheld)"
  fi

  entries=''
  total=0
  enabled=0
  n_github=0
  mode=enumerated
  if [ "${#names[@]}" -eq 0 ]; then
    mode=builtin
    names=(github registry)
    SEGOF[github]=GITHUB; SEGOF[registry]=REGISTRY_LEGACY
    TYPE[github]=github; OWNER[github]=OwnYourIO; REPO[github]=SpencersLab
    HOSTV[github]=''; DIS[github]=''
    TYPE[registry]=helm; REG[registry]=forge; NS[registry]=curatedforest; REPO[registry]=charts
    DIS[registry]=''
  fi
  violations=()
  for name in "${names[@]}"; do
    total=$((total + 1))
    t="${TYPE[$name]:-}"
    dis="${DIS[$name]:-}"
    url=''; remote=''; ns=''; apirepo=''; cred=builtin
    case "$t" in
      github)
        if [ -z "${OWNER[$name]:-}" ] || [ -z "${REPO[$name]:-}" ]; then
          violations+=("destination \"$name\" is TYPE github without OWNER+REPO")
        fi
        cred=builtin
        if [ "$mode" = enumerated ]; then
          cred=pairs
          h="${HOSTV[$name]:-github.com}"
          [[ "$h" =~ ^[A-Za-z0-9.-]+$ ]] \
            || violations+=("destination \"$name\" HOST is not a bare hostname (value withheld)")
          url="https://${h}/${OWNER[$name]:-}/${REPO[$name]:-}.git"
          remote="publish-$name"
        else
          remote='publish'
        fi
        ;;
      helm)
        reg="${REG[$name]:-}"
        if [ -z "$reg" ]; then
          violations+=("destination \"$name\" is TYPE helm without REGISTRY")
        elif [ "$reg" = forge ]; then
          u="${GITHUB_SERVER_URL:-${FORGEJO_SERVER_URL:-}}"
          [ -n "$u" ] || violations+=("destination \"$name\" REGISTRY=forge but the runner delivers no server URL")
          url="${u%/}"
        elif [[ "$reg" == https://* ]]; then
          url="${reg%/}"
        else
          violations+=("destination \"$name\" REGISTRY is neither forge nor an https:// URL (value withheld)")
        fi
        ns="${NS[$name]:-curatedforest}"
        apirepo="${REPO[$name]:-charts}"
        cred=builtin
        [ "$mode" = enumerated ] && cred=pairs
        ;;
      '')
        violations+=("destination \"$name\" has no TYPE (github|helm)")
        ;;
      *)
        violations+=("destination \"$name\" TYPE {$t} is neither github nor helm")
        ;;
    esac
    if [ "$mode" = enumerated ] && [ -z "${TOKSEEN[$name]:-}" ]; then
      violations+=("destination \"$name\" has no TOKEN (secret)")
    fi
    printf 'chart-fleet: dest=%s state=%s type=%s\n' "$name" "$([ "$dis" = true ] && printf disabled || printf enabled)" "$t"
    if [ "$dis" = "true" ]; then
      printf 'chart-fleet: dest=%s SKIPPED (CHART_PUSH_%s_DISABLED=true — bare true disables, anything else would enable)\n' "$name" "${SEGOF[$name]}"
      continue
    fi
    enabled=$((enabled + 1))
    [ "$t" = github ] && n_github=$((n_github + 1))
    e=$(jq -cn --arg n "$name" --arg seg "${SEGOF[$name]}" --arg t "$t" --arg url "$url" \
        --arg remote "$remote" --arg owner "${OWNER[$name]:-}" --arg repo "${REPO[$name]:-}" \
        --arg ns "$ns" --arg apirepo "$apirepo" --arg cred "$cred" \
        '{name:$n, seg:$seg, type:$t, url:$url, remote:$remote, owner:$owner, repo:$repo, ns:$ns, apirepo:$apirepo, cred:$cred}')
    entries="${entries:+$entries,}$e"
  done
  if [ "${#violations[@]}" -gt 0 ]; then
    agg=$(printf '%s\n' "${violations[@]}" | sort | sed -e '1!s|^|; |' | tr -d '\n')
    die "fleet integrity: $agg"
  fi
  printf '[%s]' "$entries" | jq . > "$fleet_file"
  printf 'chart-fleet summary: mode=%s total=%d enabled=%d enabled_github=%d\n' "$mode" "$total" "$enabled" "$n_github"
}

require_fleet() {
  [ -s "$fleet_file" ] || die "$fleet_file has no fleet — the resolve step runs before this verb"
}

# prep: compose the git remotes for every enabled github destination and
# fetch its gh-pages branch (cr's pages worktree reads the LOCAL ref; cr
# never fetches). A broken credential or URL dies HERE, before the
# package tail (the run-556 lesson, unchanged posture).
prep() {
  require_fleet
  local row name url remote tok cred rest
  while IFS= read -r row; do
    name=$(printf '%s' "$row" | jq -r '.name'); url=$(printf '%s' "$row" | jq -r '.url')
    remote=$(printf '%s' "$row" | jq -r '.remote'); cred=$(printf '%s' "$row" | jq -r '.cred')
    if [ "$cred" = builtin ]; then
      # The built-in leg rides the lane's proven PUSH_URL slot (the
      # instance-side proxy-shaped URL), exactly as the retired fetch step.
      url="${PUSH_URL:-}"
      [ -n "$url" ] || die "the built-in github leg needs the PUSH_URL slot (vars.PUSH_URL_GH) and it is empty"
      tok=$(token_for builtin '' CR_TOKEN)
    else
      tok=$(token_for "$cred" "$(printf '%s' "$row" | jq -r '.seg')" '')
    fi
    [ -n "$tok" ] || die "destination \"$name\" resolved an empty credential"
    rest="${url#https://}"
    git remote add "$remote" "https://x-access-token:${tok}@${rest}"
    git fetch "$remote" "refs/heads/gh-pages:refs/remotes/$remote/gh-pages" --no-tags
    printf 'chart-fleet: dest=%s prep=ok\n' "$name"
  done < <(jq -c '.[] | select(.type=="github")' "$fleet_file")
}

github() {
  require_fleet
  local attempted=0 refused=0 row name owner repo remote tok cred detail
  while IFS= read -r row; do
    name=$(printf '%s' "$row" | jq -r '.name'); owner=$(printf '%s' "$row" | jq -r '.owner')
    repo=$(printf '%s' "$row" | jq -r '.repo'); remote=$(printf '%s' "$row" | jq -r '.remote')
    cred=$(printf '%s' "$row" | jq -r '.cred')
    attempted=$((attempted + 1))
    if [ "$cred" = builtin ]; then
      tok=$(token_for builtin '' CR_TOKEN)
    else
      tok=$(token_for "$cred" "$(printf '%s' "$row" | jq -r '.seg')" '')
    fi
    [ -n "$tok" ] || { printf 'chart-fleet: dest=%s result=refused detail=empty credential\n' "$name" >&2; refused=1; continue; }
    if ! up=$(cr upload --owner "$owner" --git-repo "$repo" --package-path .cr-release-packages --skip-existing --token "$tok" 2>&1); then
      detail=$(printf '%s' "$up" | scrub | tr '\n' ' ' | cut -c1-160)
      printf 'chart-fleet: dest=%s result=refused detail=upload: %s\n' "$name" "$detail" >&2
      refused=1
      continue
    fi
    if ! ix=$(cr index --owner "$owner" --git-repo "$repo" --package-path .cr-release-packages --push --remote "$remote" --token "$tok" 2>&1); then
      detail=$(printf '%s' "$ix" | scrub | tr '\n' ' ' | cut -c1-160)
      printf 'chart-fleet: dest=%s result=refused detail=index: %s\n' "$name" "$detail" >&2
      refused=1
      continue
    fi
    printf 'chart-fleet: dest=%s result=ok detail=upload+index pushed via %s\n' "$name" "$remote"
  done < <(jq -c '.[] | select(.type=="github")' "$fleet_file")
  printf 'chart-fleet github summary: destinations=%d refused=%d\n' "$attempted" "$refused"
  exit "$refused"
}

registry() {
  require_fleet
  local attempted=0 refused=0 row name url ns apirepo pkg_api index_url published tok chart base_name version detail pkgs
  while IFS= read -r row; do
    name=$(printf '%s' "$row" | jq -r '.name'); url=$(printf '%s' "$row" | jq -r '.url')
    ns=$(printf '%s' "$row" | jq -r '.ns'); apirepo=$(printf '%s' "$row" | jq -r '.apirepo')
    attempted=$((attempted + 1))
    if [ "$(printf '%s' "$row" | jq -r '.cred')" = builtin ]; then
      tok=$(token_for builtin '' FORGE_PKG_TOKEN)
    else
      tok=$(token_for pairs "$(printf '%s' "$row" | jq -r '.seg')" '')
    fi
    [ -n "$tok" ] || { printf 'chart-fleet: dest=%s result=refused detail=empty credential\n' "$name" >&2; refused=1; continue; }
    pkg_api="$url/api/packages/$ns/helm/api/$apirepo"
    index_url="$url/api/packages/$ns/helm/index.yaml"
    if curl -fsSL --user "forge:$tok" "$index_url" -o "/tmp/chart-index-$name.yaml"; then
      published=1
    else
      published=0
    fi
    # The lane's set -f (argv-safety) would strand the tarball glob as a
    # literal; collect the globbed file list with globbing briefly on, the
    # way mirror-push keeps values out of globbing without disabling the
    # one loop that legitimately expands it.
    set +f
    pkgs=(.cr-release-packages/*.tgz)
    set -f
    for pkg in "${pkgs[@]}"; do
      [ -e "$pkg" ] || continue
      base_name="$(basename "$pkg" .tgz)"
      chart="${base_name%-*}"
      version="${base_name##*-}"
      if [ "$published" = 1 ] && awk -v c="$chart" -v v="$version" '
        $1 == "name:" { found = ($2 == c); match($0, /^ */); nind = RLENGTH }
        $1 == "version:" && found { match($0, /^ */); if (RLENGTH == nind && $2 == v) ok = 1 }
        END { exit ok ? 0 : 1 }
      ' "/tmp/chart-index-$name.yaml"; then
        printf '%s %s already in the instance registry — skipping\n' "$chart" "$version"
        continue
      fi
      if ! post=$(curl -f -X POST --user "forge:$tok" --upload-file "$pkg" "$pkg_api" 2>&1); then
        detail=$(printf '%s' "$post" | scrub | tr '\n' ' ' | cut -c1-160)
        printf 'chart-fleet: dest=%s result=refused detail=post %s: %s\n' "$name" "$(basename "$pkg")" "$detail" >&2
        refused=1
        break
      fi
    done
    printf 'chart-fleet: dest=%s result=ok detail=registry pass complete\n' "$name"
  done < <(jq -c '.[] | select(.type=="helm")' "$fleet_file")
  printf 'chart-fleet registry summary: destinations=%d refused=%d\n' "$attempted" "$refused"
  exit "$refused"
}

case "${1:-}" in
  resolve)  resolve ;;
  prep)     prep ;;
  github)   github ;;
  registry) registry ;;
  *) die "unknown verb '${1:-}' (expected resolve|prep|github|registry)" ;;
esac
