#!/usr/bin/env bash
# cf-159 C24: the one-time seed bootstrap (D71) — lifts today's published state
# from refs/heads/ci/last-built into the per-object tag ledger, every seed
# peeling at the LIVE marker sha. Owner-run once per instance between C24 and
# the C28 flip; the runbook is .agents/notes/2026-12-05-tag-bootstrap-runbook.md.
#
# OWNER tooling, not runner code: curl + git + coreutils from a workspace clone
# under the owner's push credential, so the C23 helper's runner-toolset ceiling
# does not bind here — but the shared math stays delegated: grammar,
# immutability, idempotence and remote classification ride
# scripts/forgejo-tag-state.sh `mint` (the D68 one-implementation law; a
# private mint is the drift class the C04 extraction precedent exists to stop).
#
# D71 order law: resolve the peel FIRST — the marker is re-read from origin on
# every run (never pinned: the seed must peel at the sha the fan was complete
# at for THIS run), its reachability proven, and only then every value the
# requested half needs checked, so a missing one dies before anything is
# fetched or minted (no silent partial). The charts half reads the anonymously
# readable helm index [R9-4] and carries no credential; the containers half is
# credential-BOUNDED (§R5: both registries answer 401 anonymously), so the
# forge PAT and the ghcr read PAT are named before their first request.
#
# Seed is a FLOOR, never a ceiling (post-C25 fans legitimately mint above it):
# an existing candidate tag peels-unequal = skipped, peels-foreign = announced
# mixed-lineage, and nothing is ever moved. Channels (D68): stdout is the
# machine summary table — one "status <full-tag> <detail>" row per candidate,
# status in minted|skipped|failed|dry-run — every announce rides stderr.
#
# usage: cf159-tag-bootstrap.sh [--only charts|containers|all] [--dry-run]
#   at the root of a workspace clone whose origin is the instance repo.
#   env: FORGE_SERVER_URL  forge instance scheme+host (index + /v2 tags paths)
#        GHCR_SERVER_URL   ghcr scheme+host (token exchange + /v2 tags paths)
#        FORGE_PUSH_TOKEN  forge registry read credential (containers)
#        GHCR_TOKEN        ghcr read PAT, docker-login class (containers)
#        TAG_STATE_SCRIPT  optional helper retarget (tests); default: the
#                          forgejo-tag-state.sh sitting next to this script

set -eu

die() {
  printf 'cf159-tag-bootstrap: %s\n' "$1" >&2
  exit 2
}

announce() {
  printf 'cf159-tag-bootstrap: %s\n' "$1" >&2
}

ONLY=all
DRY=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --only)
      [ "$#" -ge 2 ] || die '--only takes charts|containers|all'
      ONLY="$2"
      shift 2
      ;;
    --dry-run)
      DRY=1
      shift
      ;;
    *)
      die "unknown argument '$1' (usage: cf159-tag-bootstrap.sh [--only charts|containers|all] [--dry-run])"
      ;;
  esac
done
case "$ONLY" in
  charts|containers|all) ;;
  *) die "--only takes charts|containers|all (got '$ONLY')" ;;
esac

git rev-parse --show-toplevel >/dev/null 2>&1 \
  || die 'not inside a git repository — run at the root of a workspace clone of the instance repo'
git remote get-url origin >/dev/null 2>&1 \
  || die 'no origin remote — this clone is not attached to the instance whose ledger is being seeded (tags are per-instance refs, D73)'

marker=$(git ls-remote origin refs/heads/ci/last-built | awk 'NR == 1 { print $1 }')
[ -n "$marker" ] \
  || die 'refs/heads/ci/last-built does not resolve on origin — seeding is pre-cutover by construction (D71): nothing is minted'
git cat-file -e "${marker}^{commit}" \
  || die "marker sha $marker is not reachable in this clone — fetch from origin first (every seed must peel AT the marker, not at a stale local tree)"

# No silent partial: every value the requested half needs, named before any
# fetch or mint (the b5 naming law). Credentials first, then endpoints.
if [ "$ONLY" != charts ]; then
  [ -n "${FORGE_PUSH_TOKEN:-}" ] \
    || die 'the containers half needs env FORGE_PUSH_TOKEN (the forge registry read PAT — the build-containers header law: the same PAT reads tags/list)'
  [ -n "${GHCR_TOKEN:-}" ] \
    || die 'the containers half needs env GHCR_TOKEN (a ghcr read PAT, docker-login class — the registry answers 401 anonymously, §R5)'
fi
[ -n "${FORGE_SERVER_URL:-}" ] \
  || die 'the fetches need env FORGE_SERVER_URL (the forge instance scheme+host — the GITHUB_SERVER_URL carrier class; the script holds no route truth, AC4)'
if [ "$ONLY" != charts ]; then
  [ -n "${GHCR_SERVER_URL:-}" ] \
    || die 'the containers half needs env GHCR_SERVER_URL (the ghcr scheme+host for the token exchange and tags/list)'
fi

helper="${TAG_STATE_SCRIPT:-$(dirname "$0")/forgejo-tag-state.sh}"
[ -f "$helper" ] \
  || die "tag-state helper $helper absent — the mint/grammar law is inherited through the C23 helper, never re-implemented (D68)"

tmp=$(mktemp -d) || die 'could not stage the scratch dir'
trap 'rm -rf "$tmp"' EXIT

minted=0
skipped=0
failed=0

row() { printf '%s %s %s\n' "$1" "$2" "$3"; }

seed() { # seed <ns> <name> <ver> — classify against the marker BEFORE minting:
         # equal peel = the idempotence green; foreign peel = mixed-lineage, left
         # exactly where it is (tags are immutable, D66 ruling 1; the floor is not
         # a ceiling once fans mint above the seed); absent = mint (or plan it).
  local ns="$1" name="$2" ver="$3" full have
  full="$ns/$name/$ver"
  have=$(git rev-parse --verify -q "refs/tags/$full^{commit}") || have=''
  if [ -n "$have" ]; then
    if [ "$have" = "$marker" ]; then
      announce "$full already peels at the marker $marker — credit recorded, nothing created"
      skipped=$((skipped + 1))
      row skipped "$full" equal-peel
    else
      announce "mixed-lineage: $full peels at $have, the marker is $marker — never moved; seed is a floor, not a ceiling (the marker moved, later fans mint above)"
      skipped=$((skipped + 1))
      row skipped "$full" mixed-lineage
    fi
    return 0
  fi
  if [ "$DRY" = 1 ]; then
    row dry-run "$full" "peel $marker"
    return 0
  fi
  # Grammar-invalid candidates die HERE through the inherited mint guard, loudly
  # and before any ref exists — this script deliberately carries no copy of the
  # D67 grammar (b8 is the fence).
  if bash "$helper" mint "$ns/$name" "$ver" "$marker"; then
    minted=$((minted + 1))
    row minted "$full" "peel $marker"
  else
    failed=$((failed + 1))
    row failed "$full" refused-by-mint
  fi
}

index_latest() { # index_latest <helm-index.yaml> — "<release> <newest-version>"
                 # lines, one per entry. The §R9 [R9-7] pairing law, verbatim to
                 # the bump job's: a version pairs with the last dashless name
                 # ONLY at the same indentation, because an entry's inline
                 # dependencies: pins sit one level deeper and numerically beat
                 # the real version (the traefik 65.2.1 class). Newest is the
                 # NUMERIC triple max — lex answers the month rollover wrong
                 # (2026.9.2 over 2026.12.1, the measured D67 trap).
  awk '
    function vcmp(a, b,   x, y, i) {
      split(a, x, ".")
      split(b, y, ".")
      for (i = 1; i <= 3; i++) {
        if ((x[i] + 0) > (y[i] + 0)) return 1
        if ((x[i] + 0) < (y[i] + 0)) return -1
      }
      return 0
    }
    {
      line = $0
      sub(/\r$/, "", line)
      key = line
      sub(/^ +/, "", key)
      if (key == "" || substr(key, 1, 1) == "#") next
      if (substr(key, 1, 2) == "- ") next
      indent = length(line) - length(key)
      if (key ~ /^name:/) {
        name = substr(key, 6)
        sub(/^ +/, "", name)
        sub(/ +$/, "", name)
        gsub(/"/, "", name)
        last = name
        last_indent = indent
        next
      }
      if (key ~ /^version:/ && last != "" && indent == last_indent) {
        ver = substr(key, 9)
        sub(/^ +/, "", ver)
        sub(/ +$/, "", ver)
        gsub(/"/, "", ver)
        if (!(last in best)) {
          order[++n] = last
          best[last] = ver
        } else if (vcmp(ver, best[last]) > 0) {
          best[last] = ver
        }
      }
    }
    END {
      for (i = 1; i <= n; i++) print order[i], best[order[i]]
    }
  ' "$1"
}

registry_tags() { # registry_tags <tags-list-json> — one value per line. The
                  # payload is a flat string array, so a comma/quote split is
                  # exact here and keeps the zero-jq toolset law.
  printf '%s' "$1" | tr '",' '\n'
}

calendar_max() { # calendar_max <tags-list-json>... — keep only yy.mm.N
                 # (latest/main/pr-* are the drop set: they carry no version),
                 # normalize to 20yy.M.N with the UNPADDED month (26.1.3 ->
                 # 2026.1.3 — the D67 grammar and the git version sort read the
                 # unpadded ledger), answer the cross-registry numeric max, or
                 # empty when neither registry carries a calendar tag.
  local json max='' by=0 bm=0 bn=0 t y m n
  for json in "$@"; do
    while IFS= read -r t; do
      [[ "$t" =~ ^([0-9]{2})\.([0-9]{1,2})\.([0-9]+)$ ]] || continue
      y=$((10#"${BASH_REMATCH[1]}"))
      m=$((10#"${BASH_REMATCH[2]}"))
      n=$((10#"${BASH_REMATCH[3]}"))
      if [ "$y" -gt "$by" ] \
        || { [ "$y" -eq "$by" ] && [ "$m" -gt "$bm" ]; } \
        || { [ "$y" -eq "$by" ] && [ "$m" -eq "$bm" ] && [ "$n" -gt "$bn" ]; }; then
        by=$y
        bm=$m
        bn=$n
        max=$(printf '20%02d.%d.%d' "$y" "$m" "$n")
      fi
    done < <(registry_tags "$json")
  done
  printf '%s\n' "$max"
}

if [ "$ONLY" != containers ]; then
  [ -d charts ] || die 'charts/ is missing — run at the checked-out repo root'
  curl -fsSL --retry 3 "$FORGE_SERVER_URL/api/packages/curatedforest/helm/index.yaml" \
    -o "$tmp/index.yaml" \
    || die 'the forge helm index fetch failed — is FORGE_SERVER_URL reachable and the package registry open? (this half is anonymous, [R9-4]; no credential is ever carried to the index)'
  [ -s "$tmp/index.yaml" ] || die 'the forge helm index came back empty — a seed from an unreadable ledger would silently under-seed, refusing'
  while read -r name ver; do
    [ -n "$name" ] || continue
    if [ ! -d "charts/$name" ]; then
      # Index keys carry the Chart.yaml NAME, which can legitimately miss the
      # directory (dir-named charts like traefik-zerotrust) — first-fire covers
      # the miss, the announce keeps it attributable.
      announce "charts/$name: index entry with no charts/$name on disk — announced and skipped (no ledger entry on disk earns no seed)"
      skipped=$((skipped + 1))
      row skipped "charts/$name/$ver" not-on-disk
      continue
    fi
    seed charts "$name" "$ver"
  done < <(index_latest "$tmp/index.yaml")
fi

if [ "$ONLY" != charts ]; then
  [ -d containers ] || die 'containers/ is missing — run at the checked-out repo root'
  for d in containers/*/; do
    [ -d "$d" ] || continue
    img=${d%/}
    img=${img##*/}
    # Read each registry answer WITH its http status and classify it (the
    # build-containers house pattern): these reads carry the operator's own
    # PATs, so 401/403 is a denied credential, not an absent image — a
    # swallowed denial reads as an empty ledger and can exit the half 0
    # having seeded nothing on a dead PAT. Only 404 is a true
    # never-published-there absence, tolerated PER REGISTRY: the surviving
    # side still feeds the calendar max. Any other code, and every transport
    # error, is a malfunction rather than an absence.
    forge_resp=$(curl -sS --retry 3 -u "forge:$FORGE_PUSH_TOKEN" -w '\n%{http_code}' \
      "$FORGE_SERVER_URL/v2/curatedforest/$img/tags/list") \
      || die "the forge tags/list fetch for containers/$img failed to transport (curl exited non-zero — network/TLS), not a registry answer — nothing is minted"
    forge_code=${forge_resp##*$'\n'}
    case "$forge_code" in
      200) forge_tags=${forge_resp%$'\n'*} ;;
      401|403) die "the forge registry refused the tags/list read for containers/$img (HTTP $forge_code) — env FORGE_PUSH_TOKEN is denied or expired: a rejected credential is not an absent ledger (the b5 naming law, extended to rejected envs), fix the PAT and re-run (idempotent)" ;;
      404)
        announce "containers/$img: forge tags/list answered 404 — never published there, tolerated per registry (the ghcr side still feeds the max)"
        forge_tags=''
        ;;
      *) die "the forge tags/list for containers/$img answered HTTP $forge_code — neither a readable ledger nor the tolerated 404 absence; refusing to under-seed" ;;
    esac
    ghcr_resp=$(curl -sS --retry 3 -u "ghcr:$GHCR_TOKEN" -w '\n%{http_code}' \
      "$GHCR_SERVER_URL/token?scope=repository:ownyourio/$img:pull") \
      || die "the ghcr token exchange for containers/$img failed to transport (curl exited non-zero — network/TLS), not a registry answer — nothing is minted"
    ghcr_code=${ghcr_resp##*$'\n'}
    ghcr_tags=''
    if [ "$ghcr_code" = 200 ]; then
      ghcr_bearer=$(printf '%s' "${ghcr_resp%$'\n'*}" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
      # A 200 whose body carries no token is a malfunction, not an absence:
      # the empty bearer it implies would make the tags/list read answer 401
      # and misattribute a registry failure to the operator's credential.
      [ -n "$ghcr_bearer" ] \
        || die "the ghcr token endpoint answered 200 without a token for containers/$img — a registry malfunction, not an absence (an empty bearer would fake a GHCR_TOKEN refusal at the tags/list read)"
      ghcr_resp=$(curl -sS --retry 3 -H "Authorization: Bearer $ghcr_bearer" -w '\n%{http_code}' \
        "$GHCR_SERVER_URL/v2/ownyourio/$img/tags/list") \
        || die "the ghcr tags/list fetch for containers/$img failed to transport (curl exited non-zero — network/TLS), not a registry answer — nothing is minted"
      ghcr_code=${ghcr_resp##*$'\n'}
      case "$ghcr_code" in
        200) ghcr_tags=${ghcr_resp%$'\n'*} ;;
        401|403) die "ghcr refused the tags/list read for containers/$img (HTTP $ghcr_code) — env GHCR_TOKEN is denied or expired: a rejected credential is not an absent ledger, fix the PAT and re-run (idempotent)" ;;
        404) announce "containers/$img: ghcr tags/list answered 404 — never published there, tolerated per registry (the forge side still feeds the max)" ;;
        *) die "the ghcr tags/list for containers/$img answered HTTP $ghcr_code — neither a readable ledger nor the tolerated 404 absence; refusing to under-seed" ;;
      esac
    else
      # At the token step a DENIED answer carries the absence signal itself:
      # an unpublished ghcr repository answers 403 to the token exchange
      # (the house read's ruling), so only here is 401/403 tolerated — the
      # ghcr side goes empty for this image and the forge side feeds the max.
      case "$ghcr_code" in
        401|403|404) announce "containers/$img: ghcr token exchange answered $ghcr_code — repository reads as never-published, ghcr side treated as empty for this image (the forge side still feeds the max)" ;;
        *) die "the ghcr token endpoint for containers/$img answered HTTP $ghcr_code — neither an absence code nor a token; refusing to under-seed" ;;
      esac
    fi
    ver=$(calendar_max "$forge_tags" "$ghcr_tags")
    if [ -z "$ver" ]; then
      announce "containers/$img: no calendar tag on either registry — no seed (first-fire doctrine covers it)"
      skipped=$((skipped + 1))
      row skipped "containers/$img" no-calendar-tag
      continue
    fi
    seed containers "$img" "$ver"
  done
fi

[ "$DRY" = 1 ] && announce 'dry-run — the plan above was NOT minted, no ref was created'
announce "seeding finished: minted=$minted skipped=$skipped failed=$failed (marker ${marker:0:10})"
[ "$failed" = 0 ] || exit 1
