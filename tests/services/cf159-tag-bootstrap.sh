#!/usr/bin/env bash
# Executed contract suite for scripts/cf159-tag-bootstrap.sh (cf-159 C24; the
# D71 one-time seed bootstrap — DECISIONS D66/D67 tag law via the C23 helper,
# D71 peel-at-the-marker seeding, D73 pre-cutover posture). The script is
# OWNER tooling run from a workspace clone (chunk Notes-for-dev: python3 +
# curl + git are fair here; the shared mint/grammar law still goes through
# scripts/forgejo-tag-state.sh so the two can never drift), so this suite
# retargets BOTH operands: BOOTSTRAP_SCRIPT for the script under test, and
# TAG_STATE_SCRIPT, passed through to the bootstrap, for the helper.
#
# Zero network by construction: git runs against scratch repos (file:// bare
# origin), and curl is PATH-shimmed to fixture files (the m4 shim family) —
# every fetch leg sees the shim, so a real URL can never be contacted. The
# shim logs every argv line, which is what makes the host-derivation law
# (AC4) an EXECUTED pin: the leg sets FORGE_SERVER_URL to a fixture host and
# requires the request lines to carry it (a hard-coded host in the script
# answers the wrong host).
#
# Contract under test (the chunk's Tasks + Notes-for-dev + D71; every later
# section of this file is one leg of it):
#   usage     cf159-tag-bootstrap.sh [--only charts|containers|all] [--dry-run]
#             run at the root of a workspace clone whose origin carries
#             refs/heads/ci/last-built. Default --only all.
#   env       FORGE_SERVER_URL  scheme://host of the forge instance (the
#             GITHUB_SERVER_URL / forgejo.server_url carrier class, the
#             build-containers FORGE_SERVER_URL precedent) — composes
#             <base>/api/packages/curatedforest/helm/index.yaml (charts,
#             ANONYMOUS) and <base>/v2/curatedforest/<img>/tags/list
#             (containers, basic auth user forge + FORGE_PUSH_TOKEN).
#             GHCR_SERVER_URL   scheme://host of ghcr — token exchange
#             <base>/token then <base>/v2/ownyourio/<img>/tags/list with the
#             Bearer (the build-containers ghcr arm shape).
#             FORGE_PUSH_TOKEN  forge registry read credential (containers).
#             GHCR_TOKEN        ghcr read PAT, docker-login class (containers).
#             TAG_STATE_SCRIPT  optional helper retarget; default: the sibling
#             forgejo-tag-state.sh next to the bootstrap script.
#   order     resolve the peel FIRST: git ls-remote origin
#             refs/heads/ci/last-built; empty -> REFUSE non-zero naming the
#             ref (seeding is pre-cutover by construction, D71); then
#             git cat-file -e reachability in the local clone — an
#             unreachable marker sha dies naming the sha, before the
#             credential checks and before any fetch (b10 EXECUTES this
#             belt, C24 r1 Nit-1); then the requested half's CREDENTIALS;
#             then the endpoint envs. A missing
#             value dies naming the env — no silent partial, nothing fetched,
#             nothing minted.
#   charts    newest per chart = max NUMERIC triple over same-indent-paired
#             name:/version: entries of the index (§R9 [R9-7] pairing law: an
#             entry's inline dependencies pins sit deeper and must never
#             satisfy the lookup — the traefik-shaped fixture leg); seeds mint
#             the ledger value VERBATIM (legacy 1.0.22 stays 1.0.22, the D69
#             older-ledger arm).
#   containers enumerate containers/*/ on disk; merge both registries'
#             tags; keep only ^([0-9]{2})\.([0-9]{1,2})\.([0-9]+)$ (latest,
#             main, pr-* dropped); normalize 20yy.M.N with UNPADDED month
#             (26.12.7 -> 2026.12.7, 26.1.3 -> 2026.1.3); seed the max.
#   http      read each registry answer WITH its status (the build-containers
#             .yaml:384-431 house pattern — -w %{http_code}, classify):
#             401/403 = credential DENIED -> die non-zero naming
#             FORGE_PUSH_TOKEN / GHCR_TOKEN and the http code; 404 = never
#             published there -> announce and tolerate PER REGISTRY (the other
#             side still feeds the max); any other code and every transport
#             error are fatal. A swallowed denied read reads as an empty
#             ledger and can exit the half 0 having minted nothing on a dead
#             PAT (C24 r1 Minor-1; leg b9 pins it).
#   ledger    an index entry with no charts/<name> on disk: announce + skip,
#             never mint; an on-disk object with no entry earns NO seed (the
#             first-fire doctrine). An existing candidate tag peeling at the
#             marker is the skipped green (idempotence, D71); one peeling at
#             ANY other sha is announced mixed-lineage, left EXACTLY where it
#             is, and the run continues (seed is a floor, never a ceiling;
#             mint itself can move nothing, C23). No tag is ever moved or
#             deleted (s2 sweeps the text).
#   mint      every seed goes through the C23 helper `mint <ns>/<name> <ver>
#             <marker-sha>` — grammar guard, immutability and idempotence are
#             INHERITED, so grammar-invalid candidates never reach a ref on
#             either side and the b8 grammar sweep is the fence. A refused
#             mint enters the census as `failed <full> refused-by-mint` and
#             a run with failed rows exits NON-ZERO (the runbook's promise;
#             C24 r1 Minor-2, pinned in b8).
#   --dry-run resolve + fetch, print the plan (the word dry-run and every
#             candidate), create and push NOTHING (AC3).
#   stdout    the machine channel: one summary table, one line per candidate
#             carrying a status token minted|skipped|failed; announces ride
#             stderr (the D68 channel law).
#
# AC trace: AC1 = every executed leg + the BOOTSTRAP_SCRIPT retarget; AC2 =
# b2 runs the charts half credential-free (anonymous-index law); AC3 = b3;
# AC4 = s3 (zero host literals, env carriers referenced) + the executed host
# pins in b2/b4; AC5 = the t45 six-script roster, LANDED with the C24 dev
# commit (forgejo-build-charts.sh: 54 ok, TOTAL 49 unmoved); AC6 = the aislop
# gate on the touched set. C24 r1 routed repairs: b8's rc pin is the
# refused-by-mint non-zero promise (Minor-2), b9 is the http-status
# classification (Minor-1), b10 executes the reachability belt (Nit-1).
# Teeth: x1 bites the charts-half max-pick, x2 the containers-half
# normalization, x3 the grammar zero-ref sweep — at least one per half (AC1).
#
# Every leg's FAIL message states what the script must do, so a missing or
# half-built bootstrap reads as a contract statement, not a stack trace (the
# s1 halt was the test wave's designed-red origin). Current posture: the
# script is landed and the suite is green except b9 — b9 is the designed-red
# of the C24 r1 Minor-1 repair (the landed script swallows a 401/403 registry
# read as empty and can exit 0 on a dead credential; the status-classification
# fix rides the dev lane, per the runbook's loudness promise).
#
# Run from anywhere in the worktree:
#   bash tests/services/cf159-tag-bootstrap.sh
# Env: BOOTSTRAP_SCRIPT=<path> retargets the script under test (mutation
# review / stub proofs); TAG_STATE_SCRIPT=<path> also retargets the helper
# the bootstrap is handed.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

BOOTSTRAP="${BOOTSTRAP_SCRIPT:-scripts/cf159-tag-bootstrap.sh}"
case "$BOOTSTRAP" in
  /*) ;;
  *) BOOTSTRAP="$PWD/$BOOTSTRAP" ;;  # legs run the bootstrap from scratch cwds
esac
TAG_STATE="${TAG_STATE_SCRIPT:-$PWD/scripts/forgejo-tag-state.sh}"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

# --- harness ----------------------------------------------------------------
# Scratch repos are identity-configured and signature-off the operator's
# config: verdicts must not depend on the machine (the forgejo-tag-state.sh
# suite's harness, same law).
newtmp() {
  mktemp -d "/tmp/opencode/cf159-tag-bootstrap-$1.XXXXXX" \
    || { printf 'FAIL: harness could not stage the scratch dir (%s)\n' "$1" >&2; exit 1; }
}

init_repo() { # init_repo <dir> [bare]
  local d="$1"
  if [ "${2:-}" = bare ]; then
    git init -q --bare "$d"
    return
  fi
  git init -q "$d"
  git -C "$d" config user.email suite@example.invalid
  git -C "$d" config user.name suite
  git -C "$d" config commit.gpgsign false
  git -C "$d" config tag.gpgsign false
}

HOST_F=https://forge.invalid.test
HOST_G=https://ghcr.invalid.test

# mk_repo <sdir> [no-marker] — the workspace-clone skeleton: five chart dirs
# (alpha/traefik/legacy/multi + neverpub, the last to prove no entry = no
# seed) and two container dirs, main pushed at C1..C2, and origin carrying
# refs/heads/ci/last-built at C1 unless no-marker. REPO_C1/REPO_C2 export the
# two commit shas to the calling leg.
mk_repo() {
  local d="$1" f
  init_repo "$d/work"; init_repo "$d/remote.git" bare
  mkdir -p "$d/work/charts/alpha" "$d/work/charts/traefik" "$d/work/charts/legacy" \
    "$d/work/charts/multi" "$d/work/charts/neverpub" \
    "$d/work/containers/alpha" "$d/work/containers/beta"
  for f in alpha traefik legacy multi neverpub; do printf 'apiVersion: v2\n' > "$d/work/charts/$f/Chart.yaml"; done
  for f in alpha beta; do printf 'FROM scratch\n' > "$d/work/containers/$f/Dockerfile"; done
  git -C "$d/work" add -A
  git -C "$d/work" commit -qm seed
  REPO_C1=$(git -C "$d/work" rev-parse HEAD)
  git -C "$d/work" remote add origin "file://$d/remote.git"
  git -C "$d/work" push -q origin "HEAD:refs/heads/main"
  [ "${2:-}" = no-marker ] \
    || git -C "$d/work" push -q origin "$REPO_C1:refs/heads/ci/last-built"
  printf 'x\n' >> "$d/work/charts/alpha/Chart.yaml"
  git -C "$d/work" commit -qam second
  REPO_C2=$(git -C "$d/work" rev-parse HEAD)
  git -C "$d/work" push -q origin "HEAD:refs/heads/main"
}

remote_peel() { # remote_peel <sdir> <tag> — the bare remote's peel, empty when absent
  git --git-dir "$1/remote.git" rev-parse --verify -q "refs/tags/$2^{commit}" || true
}

remote_tag_names() {
  git --git-dir "$1/remote.git" for-each-ref --format='%(refname:strip=2)' 'refs/tags/'
}

RE_TAG='^(charts|containers|templates)/[a-z0-9]+(-[a-z0-9]+)*/[0-9]+\.[0-9]+\.[0-9]+$'

# bs <workdir> <out-prefix> [EXTRA-ENV=VAL ...] -- [args...] — run the
# bootstrap at a scratch clone root capturing stdout/stderr/rc. The base env
# STRIPS every credential/endpoint the machine might carry (the AC2
# credential-free legs need this, not just an unset default), prepends the
# curl shim (zero network, argv logged) and hands the helper path through.
bs() {
  local wd="$1" out="$2"; shift 2
  local base=(
    "PATH=$SUITE_SHIM:$PATH"
    "CURL_LOG=$out.curl"
    "FIX=$SUITE_FIX"
    "TAG_STATE_SCRIPT=$TAG_STATE"
  )
  local envs=()
  while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do envs+=("$1"); shift; done
  [ "${1:-}" = "--" ] && shift
  : > "$out.curl"
  local rc=0
  ( cd "$wd" && env -u FORGE_PUSH_TOKEN -u GHCR_TOKEN -u FORGE_SERVER_URL \
      -u GHCR_SERVER_URL -u GITHUB_SERVER_URL -u SHIM_INDEX -u NS -u STAMP \
      ${base[@]+"${base[@]}"} ${envs[@]+"${envs[@]}"} bash "$BOOTSTRAP" "$@" ) \
    >"$out.out" 2>"$out.err" || rc=$?
  printf '%s' "$rc" > "$out.rc"
  cat "$out.out" "$out.err" > "$out.log"
}

rc_of()  { cat "$1.rc"; }
out_of() { cat "$1.out"; }
err_of() { cat "$1.err"; }

# --- s1: the bootstrap exists and is script-class bash -----------------------
# The t45 script-family law (C02 AC6, D2): exactly one column-0 `set -eu` and
# NO pipefail line — the C24 chunk adds this file to the t45 script roster
# (set -eu ×1) when it lands. RED-FIRST halt point #1: before the C24 dev
# wave this leg names the missing script.
[ -f "$BOOTSTRAP" ] || fail "s1: $BOOTSTRAP does not exist (C24: the owner-run seed bootstrap — --only/--dry-run, marker-first, helper-delegated mint per D71 — must land before this suite can run)"
bash -n "$BOOTSTRAP" || fail "s1: bash -n rejected $BOOTSTRAP"
head -n 1 "$BOOTSTRAP" | grep -qx '#!/usr/bin/env bash' \
  || fail "s1: $BOOTSTRAP is not shebanged '#!/usr/bin/env bash' (the scripts/ family head, mirror-push.sh)"
[ "$(grep -c '^set -eu$' "$BOOTSTRAP")" = 1 ] \
  || fail "s1: $BOOTSTRAP must carry exactly one column-0 'set -eu' line (the script-class law the t45 roster counts for every scripts/ member)"
[ "$(grep -c 'set -euo pipefail' "$BOOTSTRAP")" = 0 ] \
  || fail "s1: $BOOTSTRAP carries a 'set -euo pipefail' line — the script class stays set -eu (pipefail is the workflow run-block's, C02 AC6)"
ok "s1: $BOOTSTRAP exists, parses, shebang + script-class set lines (exactly one 'set -eu', zero pipefail)"

# --- s2: zero force, zero move, zero delete, swept from the text -------------
# The same file-wide force grammar the C23 suite carries for the helper (the
# tag law bans the BEHAVIOR: --force, force-with-lease, -f on any push line,
# plus-prefixed refspecs) — and a bootstrap additionally must never move or
# delete an existing tag: no tag-level -d/-f/--delete verbs, no delete
# refspec, no --delete anywhere (chunk Notes-for-dev: the seed is a floor
# that never touches what exists).
[ "$(grep -cE -- '--force|force-with-lease' "$BOOTSTRAP")" = 0 ] \
  || fail "s2: $BOOTSTRAP names a force push — tags are immutable (D66 ruling 1), the bootstrap creates seeds and touches nothing else"
if grep -E 'git push' "$BOOTSTRAP" | grep -qE '(^|[[:space:]])-f([[:space:]]|$)'; then
  fail "s2: a 'git push' line in $BOOTSTRAP carries a -f flag — never force"
fi
if grep -E 'git push' "$BOOTSTRAP" | grep -qE '\+[A-Za-z0-9_./-]'; then
  fail "s2: a 'git push' line in $BOOTSTRAP carries a plus-prefixed refspec — force by spelling (the '+HEAD:refs/…'/'+refs/…' forms)"
fi
if grep -E 'git tag' "$BOOTSTRAP" | grep -qE '(^|[[:space:]])-([fd]|--delete)([[:space:]]|$)'; then
  fail "s2: a 'git tag' line in $BOOTSTRAP carries a move/delete flag — the bootstrap never moves or deletes a tag (Notes-for-dev)"
fi
[ "$(grep -cE -- '--delete|:[[:space:]]*refs/tags' "$BOOTSTRAP")" = 0 ] \
  || fail "s2: $BOOTSTRAP carries a delete verb or a :refs/tags delete refspec — deleting state tags is not a bootstrap operation (D71 seeds, it does not retire)"
ok "s2: no-force-anywhere sweep clean — zero --force/force-with-lease/-f/plus-refspec push spellings, zero tag move or delete spellings"

# --- s3: zero route truth, env-carried hosts, helper + marker machinery ------
# AC4: no host literal may enter the script (the ci-surface t9 / mirror-push
# precedent — the script holds zero route truth, hosts arrive by env). The
# marker mechanics are the chunk's own literal spellings (x1 pins the same
# kind of mechanism spelling on the helper side).
for host in spencerslab.com scifi.farm github.com ghcr.io; do
  grep -qF "$host" "$BOOTSTRAP" \
    && fail "s3: $BOOTSTRAP carries host literal $host — AC4: the host derives from FORGE_SERVER_URL/GHCR_SERVER_URL, the script holds no route truth"
done
grep -q 'FORGE_SERVER_URL' "$BOOTSTRAP" \
  || fail "s3: $BOOTSTRAP never references FORGE_SERVER_URL — the forge base URL (index + /v2 tags paths) must derive from the GITHUB_SERVER_URL-class env (AC4)"
grep -q 'GHCR_SERVER_URL' "$BOOTSTRAP" \
  || fail "s3: $BOOTSTRAP never references GHCR_SERVER_URL — the ghcr base URL must arrive by env, not literal (AC4)"
grep -q 'forgejo-tag-state.sh' "$BOOTSTRAP" \
  || fail "s3: $BOOTSTRAP never names forgejo-tag-state.sh — the mint/grammar law is INHERITED through the C23 helper, a private reimplementation drifts (D68 extraction precedent)"
grep -qE -- '--retry' "$BOOTSTRAP" \
  || fail "s3: $BOOTSTRAP has no --retry — the chunk mandates the bounded curl (curl --retry 3) against the owner-run network fetches"
grep -qF 'refs/heads/ci/last-built' "$BOOTSTRAP" \
  || fail "s3: $BOOTSTRAP never names refs/heads/ci/last-built — the marker ref is the peel source (D71: re-read at run time, never pinned to a sha)"
grep -q 'ls-remote' "$BOOTSTRAP" && grep -q 'cat-file -e' "$BOOTSTRAP" \
  || fail "s3: $BOOTSTRAP must read the marker with ls-remote and prove local reachability with cat-file -e before minting anything (D71 resolve-the-peel-FIRST law)"
ok "s3: zero host literals file-wide, both endpoint envs referenced, the C23 helper invoked, curl bounded (--retry), the marker read ls-remote + cat-file -e (AC4, D71 mechanics)"

# --- fixtures (built once; the curl shim is the only network path) -----------
SUITE=$(newtmp suite)
SUITE_FIX="$SUITE/fixtures"
SUITE_SHIM="$SUITE/bin"
mkdir -p "$SUITE_FIX" "$SUITE_SHIM"

# The helm-index fixture. Field order mirrors the real index (dependencies
# sort before name), and traefik carries the pairing trap: its dependency
# pin 65.2.1 sits DEEPER than the entry pair and numerically BEATS the chart
# version 26.1.3 — a block-max parser seeds the dependency, the [R9-7]
# same-indent pairing seeds 26.1.3. multi carries the D67 lex trap across
# months (2026.9.2 sorts last lexicographically). ghost is an index entry
# with no dir on disk; neverpub is the inverse (dir on disk, no entry).
cat > "$SUITE_FIX/index.yaml" <<'IDX'
apiVersion: v1
entries:
  alpha:
  - apiVersion: v2
    name: alpha
    version: 2026.12.4
  ghost:
  - apiVersion: v2
    name: ghost
    version: 2026.11.1
  legacy:
  - apiVersion: v2
    name: legacy
    version: 1.0.22
  multi:
  - apiVersion: v2
    name: multi
    version: 2026.9.2
  - apiVersion: v2
    name: multi
    version: 2026.10.15
  - apiVersion: v2
    name: multi
    version: 2026.12.1
  traefik:
  - apiVersion: v2
    appVersion: "3.1"
    dependencies:
    - name: traefik-crds
      version: 65.2.1
    name: traefik
    version: 26.1.3
generated: "2026-12-04T00:00:00Z"
IDX

# The marker-moved fixture (b6): alpha one version newer — its seed must peel
# at the NEW marker while the already-seeded tags sit untouched at the old.
sed 's|version: 2026.12.4|version: 2026.12.5|' "$SUITE_FIX/index.yaml" > "$SUITE_FIX/index2.yaml"

# The grammar-reject fixture (b8): a 2-component version, an uppercase dir
# name and a dir-name-with-slash — every candidate the D67 grammar must
# refuse before any ref exists.
cat > "$SUITE_FIX/index3.yaml" <<'IDX'
apiVersion: v1
entries:
  alpha:
  - apiVersion: v2
    name: alpha
    version: 2026.12.4
  edge:
  - apiVersion: v2
    name: edge
    version: 1.0
  Bad_Name:
  - apiVersion: v2
    name: Bad_Name
    version: 2026.1.1
  fo/o:
  - apiVersion: v2
    name: fo/o
    version: 2026.1.1
generated: "2026-12-04T00:00:00Z"
IDX

printf '{"name":"curatedforest/alpha","tags":["latest","main","pr-cf-159-abc","26.1.3","26.12.7"]}\n' > "$SUITE_FIX/forge-tags-alpha.json"
printf '{"name":"ownyourio/alpha","tags":["latest","26.9.2"]}\n' > "$SUITE_FIX/ghcr-tags-alpha.json"
printf '{"name":"curatedforest/beta","tags":["latest","main"]}\n' > "$SUITE_FIX/forge-tags-beta.json"
printf '{"name":"ownyourio/beta","tags":["latest","main","26.1.3"]}\n' > "$SUITE_FIX/ghcr-tags-beta.json"
printf '{"token":"fixture-bearer-token"}\n' > "$SUITE_FIX/ghcr-token.json"
printf '{"name":"empty","tags":[]}\n' > "$SUITE_FIX/empty-tags.json"

# The curl shim: maps the composed URLs to fixture files and logs argv. It
# understands -o and -w %{http_code} so either fetch idiom works against it —
# the shim must not force one style on the implementation. Non-2xx codes are
# injectable per registry tags/list (SHIM_FORGE_LIST_CODE / SHIM_GHCR_LIST_CODE,
# default 200) and answer as real curl does: with a -f-bearing argv the call
# dies 22 emitting nothing, without -f the response is delivered (empty error
# body, plus the -w status when the caller asks for one) — the b9 legs need
# both halves of that truth to classify honestly (C24 r1 Minor-1).
cat > "$SUITE_SHIM/curl" <<'SHIM'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${CURL_LOG:?curl shim needs CURL_LOG}"
out='' url='' fmt='' f=0 nexto=0 nextw=0
for a in "$@"; do
  if [ "$nexto" = 1 ]; then out="$a"; nexto=0; continue; fi
  if [ "$nextw" = 1 ]; then fmt="$a"; nextw=0; continue; fi
  case "$a" in
    -o|--output) nexto=1 ;;
    -w|--write-out) nextw=1 ;;
    -[!-]*) case "$a" in *f*) f=1 ;; esac ;;
    *://*) url="$a" ;;
  esac
done
[ -n "$url" ] || { printf 'curl-shim: no URL in argv\n' >&2; exit 3; }
code=200 body=''
case "$url" in
  */token*) body="$FIX/ghcr-token.json" ;;
  *index.yaml*) body="${SHIM_INDEX:-$FIX/index.yaml}" ;;
  */tags/list*)
    img=${url%/tags/list*}; img=${img%%\?*}; img=${img##*/}
    case "$url" in
      *forge.invalid.test*) body="$FIX/forge-tags-$img.json"; code="${SHIM_FORGE_LIST_CODE:-200}" ;;
      *ghcr.invalid.test*) body="$FIX/ghcr-tags-$img.json"; code="${SHIM_GHCR_LIST_CODE:-200}" ;;
      *) printf 'curl-shim: unmapped host in %s (legs set FORGE_SERVER_URL/GHCR_SERVER_URL to the fixture hosts)\n' "$url" >&2; exit 22 ;;
    esac
    [ -f "$body" ] || body="$FIX/empty-tags.json" ;;
  *) printf 'curl-shim: unmapped URL %s\n' "$url" >&2; exit 22 ;;
esac
if [ "$code" != 200 ]; then
  [ "$f" = 1 ] && exit 22
  if [ -z "$out" ]; then
    case "$fmt" in *'%{http_code}'*) printf '%s\n' "$code" ;; esac
  fi
  exit 0
fi
if [ -n "$out" ]; then cat "$body" > "$out"; else
  cat "$body"
  case "$fmt" in *'%{http_code}'*) printf '%s\n' "$code" ;; esac
fi
SHIM
chmod +x "$SUITE_SHIM/curl"

# --- b1: marker absent -> REFUSE, naming the ref, touching nothing -----------
# The D71 refusal arm: the bootstrap is pre-cutover by construction, so an
# origin without refs/heads/ci/last-built dies. The refusal must also precede
# every credential/env check (the marker resolves FIRST) and every fetch —
# hence the no-env run and the empty curl log.
leg_b1() {
  local s; s=$(newtmp b1)
  mk_repo "$s" no-marker
  bs "$s/work" "$s/run" --
  [ "$(rc_of "$s/run")" != 0 ] \
    || { printf 'FAIL: b1: the bootstrap exited 0 although origin carries no refs/heads/ci/last-built — seeding must REFUSE (D71: absent marker = nothing to peel at) — see %s\n' "$s/run.log" >&2; return 1; }
  grep -qF 'refs/heads/ci/last-built' "$s/run.err" \
    || { printf 'FAIL: b1: the refusal did not name refs/heads/ci/last-built on stderr (the owner must see WHICH ref was unreadable) — stderr: %s\n' "$(err_of "$s/run")" >&2; return 1; }
  [ -z "$(remote_tag_names "$s")" ] \
    || { printf 'FAIL: b1: the refused run created tags on the remote anyway — the refusal gates EVERYTHING:\n%s\n' "$(remote_tag_names "$s")" >&2; return 1; }
  if [ -s "$s/run.curl" ]; then
    printf 'FAIL: b1: the refused run fetched anyway (%s) — the marker resolves before any endpoint is touched\n' "$(cat "$s/run.curl")" >&2; return 1
  fi
  rm -rf "$s"
  ok "b1: marker absent -> non-zero refusal naming refs/heads/ci/last-built, zero fetches, zero tags (the D71 refuse arm)"
}
leg_b1 || fail "b1: see the b1 detail above"

# --- b2: charts seeds from the fixture index, credential-free (AC2) ----------
# One run proves the whole charts-half derivation contract over one fixture:
# calendar latest, legacy triple verbatim, the traefik pairing trap, the
# cross-month numeric max (lex would pick 2026.9.2), ghost announce+skip,
# neverpub earns nothing — and EVERY seed peels at the marker fixture sha.
# bs strips the credential envs, so this run doubles as the anonymous-index
# law (AC2): --only charts completes with ZERO credentials present.
leg_b2() {
  local s; s=$(newtmp b2)
  mk_repo "$s"
  bs "$s/work" "$s/run" "FORGE_SERVER_URL=$HOST_F" -- --only charts
  [ "$(rc_of "$s/run")" = 0 ] \
    || { printf 'FAIL: b2: --only charts exited %s WITHOUT any credential env present — the forge helm index is anonymously readable ([R9-4] MEASURED 200), AC2 says the charts half completes credential-free — see %s\n' "$(rc_of "$s/run")" "$s/run.log" >&2; return 1; }
  local pair
  for pair in 'charts/alpha/2026.12.4' 'charts/traefik/26.1.3' 'charts/legacy/1.0.22' 'charts/multi/2026.12.1'; do
    [ "$(remote_peel "$s" "$pair")" = "$REPO_C1" ] \
      || { printf 'FAIL: b2: refs/tags/%s on the remote peels at %s, expected the marker %s (seed derivation: index latest, VERBATIM for the legacy triple, and D71 peels EVERY seed at the re-read marker sha)\n' "$pair" "$(remote_peel "$s" "$pair")" "$REPO_C1" >&2; return 1; }
  done
  [ "$(remote_tag_names "$s" | wc -l | tr -d ' ')" = 4 ] \
    || { printf 'FAIL: b2: the remote carries %s tags, expected exactly 4 — the extra set is the leak class: traefik/65.2.1 (dependency pin beat the pairing law), a neverpub seed (no ledger entry = NO seed), or a ghost mint (ledger entry not on disk must announce+skip)\n%s\n' "$(remote_tag_names "$s" | wc -l | tr -d ' ')" "$(remote_tag_names "$s")" >&2; return 1; }
  grep -q 'ghost' "$s/run.log" \
    || { printf 'FAIL: b2: the not-on-disk entry ghost was handled silently — announce + skip, the unknown-ledger-entry law (chunk Tasks)\n' >&2; return 1; }
  [ "$(grep -c 'minted' "$s/run.out")" = 4 ] \
    || { printf 'FAIL: b2: stdout carries %s minted rows, expected 4 — the summary table is the stdout machine channel (minted|skipped|failed per candidate)\n%s\n' "$(grep -c 'minted' "$s/run.out")" "$(out_of "$s/run")" >&2; return 1; }
  grep -qF "$HOST_F/api/packages/curatedforest/helm/index.yaml" "$s/run.curl" \
    || { printf 'FAIL: b2: no index fetch composed from FORGE_SERVER_URL=%s — AC4 host derivation + the /api/packages/curatedforest/helm/index.yaml path both ride the fetch line\n%s\n' "$HOST_F" "$(cat "$s/run.curl")" >&2; return 1; }
  if grep 'index.yaml' "$s/run.curl" | grep -qE -- '(^|[[:space:]])-u |--user'; then
    printf 'FAIL: b2: the index fetch carried basic auth — the charts half is the ANONYMOUS index ([R9-4]); FORGE_PUSH_TOKEN belongs on the registry tags/list, never the index\n' >&2; return 1
  fi
  [ -z "$(git -C "$s/work" for-each-ref --format='%(refname)' 'refs/tags/containers')" ] \
    || { printf 'FAIL: b2: --only charts touched the containers half (containers/* tags exist) — the staged run must stay in its half\n' >&2; return 1; }
  rm -rf "$s"
  ok "b2: charts seeds from the fixture index credential-free (AC2) — calendar latest, traefik pairing beats the 65.2.1 dep pin, legacy 1.0.22 verbatim, numeric max 2026.12.1 over the lex trap, ghost announce+skip, neverpub unseeded, all four peeling at the marker, anonymous index fetch on the derived host"
}
leg_b2 || fail "b2: see the b2 detail above"

# --- b3: --dry-run plans loudly and writes NOTHING (AC3) ---------------------
# The runbook's documented first step: same fetches, loud plan, zero refs
# created anywhere.
leg_b3() {
  local s; s=$(newtmp b3)
  mk_repo "$s"
  bs "$s/work" "$s/run" "FORGE_SERVER_URL=$HOST_F" -- --only charts --dry-run
  [ "$(rc_of "$s/run")" = 0 ] \
    || { printf 'FAIL: b3: --dry-run exited %s — a plan run is a success, not an error — see %s\n' "$(rc_of "$s/run")" "$s/run.log" >&2; return 1; }
  [ -z "$(git -C "$s/work" tag -l)" ] && [ -z "$(remote_tag_names "$s")" ] \
    || { printf 'FAIL: b3: --dry-run created refs (local: %s remote: %s) — dry-run announces the plan and writes NOTHING, neither side\n' "$(git -C "$s/work" tag -l | tr '\n' ' ')" "$(remote_tag_names "$s" | tr '\n' ' ')" >&2; return 1; }
  grep -q 'dry-run' "$s/run.log" \
    || { printf 'FAIL: b3: no dry-run announce — the owner must SEE the run was a rehearsal (the word dry-run names it)\n' >&2; return 1; }
  local pair
  for pair in charts/alpha/2026.12.4 charts/traefik/26.1.3 charts/legacy/1.0.22 charts/multi/2026.12.1; do
    grep -qF "$pair" "$s/run.out" \
      || { printf 'FAIL: b3: the plan on stdout never named %s — the mint plan must enumerate every candidate (chunk: --dry-run prints the mint plan)\n%s\n' "$pair" "$(out_of "$s/run")" >&2; return 1; }
  done
  rm -rf "$s"
  ok "b3: --dry-run — exit 0, plan named on stdout for all four candidates, zero refs on either side (AC3, the runbook's first step)"
}
leg_b3 || fail "b3: see the b3 detail above"

# --- b4: containers seeds from both registries, normalized (executed AC4) ----
# alpha exercises max-across-registries AND the drop set (latest/main/pr-*
# never seed): forge carries 26.12.7 + 26.1.3, ghcr carries 26.9.2 -> the max
# is 2026.12.7. beta exists only on ghcr (forge answers the empty list) and
# exercises the unpadded normalization 26.1.3 -> 2026.1.3. The shim log pins
# the composed URLs — hosts from env (AC4), the forge /v2 path with the
# curatedforest namespace, the ghcr token exchange before its tags/list.
leg_b4() {
  local s; s=$(newtmp b4)
  mk_repo "$s"
  bs "$s/work" "$s/run" "FORGE_SERVER_URL=$HOST_F" "GHCR_SERVER_URL=$HOST_G" \
    "FORGE_PUSH_TOKEN=fixture-forge-token" "GHCR_TOKEN=fixture-ghcr-pat" -- --only containers
  [ "$(rc_of "$s/run")" = 0 ] \
    || { printf 'FAIL: b4: --only containers with both credentials present exited %s — see %s\n' "$(rc_of "$s/run")" "$s/run.log" >&2; return 1; }
  [ "$(remote_peel "$s" containers/alpha/2026.12.7)" = "$REPO_C1" ] \
    || { printf 'FAIL: b4: containers/alpha/2026.12.7 missing or not at the marker (peel=%s, marker %s) — max across BOTH registries (26.12.7 beats ghcr 26.9.2), normalized 20yy.M.N\n' "$(remote_peel "$s" containers/alpha/2026.12.7)" "$REPO_C1" >&2; return 1; }
  [ "$(remote_peel "$s" containers/beta/2026.1.3)" = "$REPO_C1" ] \
    || { printf 'FAIL: b4: containers/beta/2026.1.3 missing or not at the marker — ghcr-only image 26.1.3 must normalize to the UNPADDED 2026.1.3\n' >&2; return 1; }
  [ "$(remote_tag_names "$s" | wc -l | tr -d ' ')" = 2 ] \
    || { printf 'FAIL: b4: the remote carries %s tags, expected exactly 2 — latest/main/pr-*/26.9.2 seeds are the drop-set and cross-registry-max leaks:\n%s\n' "$(remote_tag_names "$s" | wc -l | tr -d ' ')" "$(remote_tag_names "$s")" >&2; return 1; }
  grep -qF "$HOST_F/v2/curatedforest/alpha/tags/list" "$s/run.curl" \
    || { printf 'FAIL: b4: no forge tags/list fetch on the derived host — the chunk fixes the path <base>/v2/curatedforest/<img>/tags/list\n%s\n' "$(cat "$s/run.curl")" >&2; return 1; }
  grep -qF "$HOST_G/token" "$s/run.curl" \
    || { printf 'FAIL: b4: no ghcr token exchange on the derived host — the chunk names the ghcr token flow (the build-containers ghcr arm is the precedent)\n%s\n' "$(cat "$s/run.curl")" >&2; return 1; }
  grep -qF "$HOST_G/v2/ownyourio/beta/tags/list" "$s/run.curl" \
    || { printf 'FAIL: b4: no ghcr tags/list fetch for the ownyourio namespace — <base>/v2/ownyourio/<img>/tags/list\n%s\n' "$(cat "$s/run.curl")" >&2; return 1; }
  [ "$(grep -c 'minted' "$s/run.out")" = 2 ] \
    || { printf 'FAIL: b4: stdout carries %s minted rows, expected 2 — %s\n' "$(grep -c 'minted' "$s/run.out")" "$(out_of "$s/run")" >&2; return 1; }
  [ -z "$(git -C "$s/work" for-each-ref --format='%(refname)' 'refs/tags/charts')" ] \
    || { printf 'FAIL: b4: --only containers touched the charts half — the staged run must stay in its half\n' >&2; return 1; }
  rm -rf "$s"
  ok "b4: containers seeds on both registries — alpha 2026.12.7 (cross-registry max, drop-set held), beta 2026.1.3 (26.1.3 unpadded normalize), URLs derived from the env hosts with the fixed registry paths + token flow, both peeling at the marker"
}
leg_b4 || fail "b4: see the b4 detail above"

# --- b5: credential/env missing -> die naming the env, nothing touched -------
# The no-silent-partial law, three rows: default --only all without
# FORGE_PUSH_TOKEN (this row also pins that the DEFAULT includes the
# containers half), then GHCR_TOKEN named when only the forge credential is
# present, then the endpoint env for the credential-free half. Every row:
# non-zero, the MISSING env's name on stderr, zero fetches, zero tags.
leg_b5() {
  local s; s=$(newtmp b5)
  mk_repo "$s"
  bs "$s/work" "$s/a" "FORGE_SERVER_URL=$HOST_F" "GHCR_SERVER_URL=$HOST_G" --
  [ "$(rc_of "$s/a")" != 0 ] && grep -qF 'FORGE_PUSH_TOKEN' "$s/a.err" \
    || { printf 'FAIL: b5a: default (all) without FORGE_PUSH_TOKEN exited %s with stderr [%s] — the containers half must die NAMING the missing env, no silent charts-only partial (chunk: no silent partial)\n' "$(rc_of "$s/a")" "$(err_of "$s/a")" >&2; return 1; }
  bs "$s/work" "$s/b" "FORGE_SERVER_URL=$HOST_F" "GHCR_SERVER_URL=$HOST_G" "FORGE_PUSH_TOKEN=fixture-forge-token" --
  [ "$(rc_of "$s/b")" != 0 ] && grep -qF 'GHCR_TOKEN' "$s/b.err" \
    || { printf 'FAIL: b5b: missing GHCR_TOKEN exited %s with stderr [%s] — ghcr needs a read PAT (docker-login class, the credential-bounded chunk half) and the death names the env\n' "$(rc_of "$s/b")" "$(err_of "$s/b")" >&2; return 1; }
  bs "$s/work" "$s/c" -- --only charts
  [ "$(rc_of "$s/c")" != 0 ] && grep -qF 'FORGE_SERVER_URL' "$s/c.err" \
    || { printf 'FAIL: b5c: --only charts without FORGE_SERVER_URL exited %s with stderr [%s] — the endpoint env is named on the death too (the naming law covers credentials AND endpoints)\n' "$(rc_of "$s/c")" "$(err_of "$s/c")" >&2; return 1; }
  [ -z "$(remote_tag_names "$s")" ] \
    || { printf 'FAIL: b5: a refused run left tags on the remote:\n%s\n' "$(remote_tag_names "$s")" >&2; return 1; }
  if [ -s "$s/a.curl" ] || [ -s "$s/b.curl" ] || [ -s "$s/c.curl" ]; then
    printf 'FAIL: b5: a refused run fetched anyway — the env check precedes every fetch (no silent partial means nothing half-done)\n' >&2; return 1
  fi
  rm -rf "$s"
  ok "b5: missing env dies naming it — FORGE_PUSH_TOKEN then GHCR_TOKEN then FORGE_SERVER_URL (default --only all proves the containers half is included), zero fetches, zero tags"
}
leg_b5 || fail "b5: see the b5 detail above"

# --- b6: the marker is RE-READ — a moved marker peels the next seeds ---------
# The D71 pin against pinning a sha: seed at C1, move refs/heads/ci/last-built
# to its descendant C2 (a plain FF push of the new sha to the marker ref —
# scratch-side, the no-force law binds the script under test), re-run against
# the bumped index: the new candidate peels at C2, the C1 seeds sit exactly
# where they were, and the stale candidates announce mixed-lineage while the
# run continues (seed is a FLOOR, never a ceiling).
leg_b6() {
  local s; s=$(newtmp b6)
  mk_repo "$s"
  bs "$s/work" "$s/run1" "FORGE_SERVER_URL=$HOST_F" -- --only charts
  [ "$(rc_of "$s/run1")" = 0 ] || { printf 'FAIL: b6: the seeding run exited %s — see %s\n' "$(rc_of "$s/run1")" "$s/run1.log" >&2; return 1; }
  git -C "$s/work" push -q origin "$REPO_C2:refs/heads/ci/last-built"
  bs "$s/work" "$s/run2" "FORGE_SERVER_URL=$HOST_F" "SHIM_INDEX=$SUITE_FIX/index2.yaml" -- --only charts
  [ "$(rc_of "$s/run2")" = 0 ] \
    || { printf 'FAIL: b6: the re-run after a marker move exited %s — the marker moved by design (later fans mint above the seed floor), a mixed-lineage announce continues, it is not a death — see %s\n' "$(rc_of "$s/run2")" "$s/run2.log" >&2; return 1; }
  [ "$(remote_peel "$s" charts/alpha/2026.12.5)" = "$REPO_C2" ] \
    || { printf 'FAIL: b6: charts/alpha/2026.12.5 peels at %s, expected the NEW marker %s — the bootstrap must RE-READ refs/heads/ci/last-built at run time, never reuse a pinned or cached sha (D71)\n' "$(remote_peel "$s" charts/alpha/2026.12.5)" "$REPO_C2" >&2; return 1; }
  [ "$(remote_peel "$s" charts/alpha/2026.12.4)" = "$REPO_C1" ] \
    || { printf 'FAIL: b6: the existing seed charts/alpha/2026.12.4 moved (peel=%s, was %s) — NEVER move a tag, the marker move is the marker ref alone, tags sit where they were minted\n' "$(remote_peel "$s" charts/alpha/2026.12.4)" "$REPO_C1" >&2; return 1; }
  grep -q 'mixed-lineage' "$s/run2.log" \
    || { printf 'FAIL: b6: the run that met candidate tags peeling away from the marker never announced mixed-lineage (chunk Notes-for-dev names the announce)\n' >&2; return 1; }
  grep -qF 'charts/multi/2026.12.1' "$s/run2.log" \
    || { printf 'FAIL: b6: the mixed-lineage announce never named charts/multi/2026.12.1, the stale candidate (its index latest sits at the OLD marker) — owner verbs must be attributable\n' >&2; return 1; }
  [ "$(remote_tag_names "$s" | wc -l | tr -d ' ')" = 5 ] \
    || { printf 'FAIL: b6: remote carries %s tags, expected 5 (the four seeds + alpha/2026.12.5):\n%s\n' "$(remote_tag_names "$s" | wc -l | tr -d ' ')" "$(remote_tag_names "$s")" >&2; return 1; }
  rm -rf "$s"
  ok "b6: marker RE-READ — after moving refs/heads/ci/last-built to its descendant, the new seed peels at the new sha, old seeds sit untouched, mixed-lineage announced naming charts/multi/2026.12.1, run continues green (D71 + floor-not-ceiling)"
}
leg_b6 || fail "b6: see the b6 detail above"

# --- b7: idempotence — the re-run classifies, creates, and pushes nothing ----
# D71 measured: an identical re-push answers up-to-date and the helper's
# already-exists path is the green announce. Nothing new may appear anywhere
# and the run stays green.
leg_b7() {
  local s; s=$(newtmp b7)
  mk_repo "$s"
  bs "$s/work" "$s/run1" "FORGE_SERVER_URL=$HOST_F" -- --only charts
  [ "$(rc_of "$s/run1")" = 0 ] || { printf 'FAIL: b7: the seeding run exited %s — see %s\n' "$(rc_of "$s/run1")" "$s/run1.log" >&2; return 1; }
  git --git-dir "$s/remote.git" for-each-ref 'refs/tags/' > "$s/refs1"
  bs "$s/work" "$s/run2" "FORGE_SERVER_URL=$HOST_F" -- --only charts
  [ "$(rc_of "$s/run2")" = 0 ] \
    || { printf 'FAIL: b7: the idempotent re-run exited %s — every seed already exists at the marker, that is the SKIPPED green (D71 idempotence: existing tag with equal peel = skip, the helper mint records the credit), not an error — see %s\n' "$(rc_of "$s/run2")" "$s/run2.log" >&2; return 1; }
  git --git-dir "$s/remote.git" for-each-ref 'refs/tags/' > "$s/refs2"
  cmp -s "$s/refs1" "$s/refs2" \
    || { printf 'FAIL: b7: the remote ref set changed across the re-run (diff: %s) — idempotence is create-nothing, push-nothing\n' "$(diff "$s/refs1" "$s/refs2" | tr '\n' ';')" >&2; return 1; }
  if grep -q 'minted' "$s/run2.out"; then
    printf 'FAIL: b7: the re-run summary still claims minted rows — the identical re-push classifies up-to-date/skipped, not a fresh mint\n%s\n' "$(out_of "$s/run2")" >&2; return 1
  fi
  grep -qE 'skipped|up-to-date' "$s/run2.out" \
    || { printf 'FAIL: b7: the re-run summary carries no skipped/up-to-date classification — the table must SAY the credit was already recorded\n%s\n' "$(out_of "$s/run2")" >&2; return 1; }
  rm -rf "$s"
  ok "b7: idempotent re-run — exit 0, remote ref set byte-identical (cmp), summary classified skipped/up-to-date with zero minted (D71, the helper mint's already-published path)"
}
leg_b7 || fail "b7: see the b7 detail above"

# --- b8: grammar refused, censused non-zero, every emitted name valid -------
# index3 over dirs edge/, Bad_Name/, fo/o/: a 2-component version, an
# uppercase name, a slashed name — every composed candidate is grammar-
# INVALID, so the inherited mint guard must refuse it before any ref exists
# on either side, LOUDLY (the entry is named on the log) AND censused: the
# runbook's `failed … refused-by-mint` class rides the stdout table and the
# run exits 1 (C24 r1 Minor-2), while the valid alpha seeds normally.
# Finally: every tag the run DID emit passes the D67 grammar.
leg_b8() {
  local s; s=$(newtmp b8)
  mk_repo "$s"
  mkdir -p "$s/work/charts/edge" "$s/work/charts/Bad_Name" "$s/work/charts/fo/o"
  printf 'apiVersion: v2\n' > "$s/work/charts/edge/Chart.yaml"
  printf 'apiVersion: v2\n' > "$s/work/charts/Bad_Name/Chart.yaml"
  printf 'apiVersion: v2\n' > "$s/work/charts/fo/o/Chart.yaml"
  git -C "$s/work" add -A
  git -C "$s/work" commit -qm invalid-candidates
  bs "$s/work" "$s/run" "FORGE_SERVER_URL=$HOST_F" "SHIM_INDEX=$SUITE_FIX/index3.yaml" -- --only charts
  local dead
  for dead in 'charts/edge/1.0' 'charts/Bad_Name/2026.1.1' 'charts/fo/o/2026.1.1'; do
    [ -z "$(remote_peel "$s" "$dead")" ] && [ -z "$(git -C "$s/work" rev-parse --verify -q "refs/tags/$dead" 2>/dev/null || true)" ] \
      || { printf 'FAIL: b8: the grammar-invalid candidate %s reached a ref — the D67 guard (inherited through the helper mint) must refuse it BEFORE git, either side is a violation (the object paths are un-mintable BY CONSTRUCTION)\n' "$dead" >&2; return 1; }
  done
  grep -qE 'edge|Bad_Name|fo/o' "$s/run.log" \
    || { printf 'FAIL: b8: the refused candidates were handled silently — a grammar death must be visible (announce or the failed row), never a silent drop (the C14 orphan posture)\n' >&2; return 1; }
  [ "$(rc_of "$s/run")" = 1 ] \
    || { printf 'FAIL: b8: the grammar-reject run exited %s, expected 1 — the runbook promises failed/refused-by-mint exits non-zero and the census ends in a failed-count death; a silent-zero run lets rejected seeds vanish uncounted (C24 r1 Minor-2)\n' "$(rc_of "$s/run")" >&2; return 1; }
  grep -qE '^failed charts/(edge|Bad_Name|fo/o)/[^ ]+ refused-by-mint$' "$s/run.out" \
    || { printf 'FAIL: b8: no stdout "failed <full> refused-by-mint" row — the class the runbook documents must ride the machine census, not only the announce channel (C24 r1 Minor-2)\n' >&2; return 1; }
  [ "$(remote_peel "$s" charts/alpha/2026.12.4)" = "$REPO_C1" ] \
    || { printf 'FAIL: b8: the valid candidate alpha did not seed beside the invalid ones — one bad ledger row must not stop the good rows (per-object independence)\n' >&2; return 1; }
  local t
  while IFS= read -r t; do
    [ -n "$t" ] || continue
    printf '%s\n' "$t" | grep -Eq "$RE_TAG" \
      || { printf 'FAIL: b8: emitted tag %s fails the D67 grammar ^(charts|containers|templates)/<dns>/<N.N.N> — every name this run writes is grammar-valid or nothing is written\n' "$t" >&2; return 1; }
  done <<EOF
$(remote_tag_names "$s")
EOF
  rm -rf "$s"
  ok "b8: grammar guard bites — edge/1.0, Bad_Name and fo/o reach NO ref on either side (announced), alpha seeds beside them, the run exits 1 with a failed … refused-by-mint census row (the runbook promise, C24 r1 Minor-2), and every emitted tag passes the D67 grammar sweep"
}
leg_b8 || fail "b8: see the b8 detail above"

# --- b9: a denied credential is a DEATH, not an empty ledger -----------------
# The containers half reads each tags/list answer WITH its http status (the
# read-with-status house pattern the C26 belt carries at
# build-containers.yaml:385-425 — curl -w '%{http_code}' captured with the
# body, the absence class tolerated, unexpected codes fatal naming the
# endpoint): 401/403 = the PAT itself was
# refused — die naming the env and the code; 404 = never published there —
# tolerated PER REGISTRY, the surviving side still feeds the max; anything
# else is fatal. The classes are pinned EXECUTED through the shim's status
# injection: a swallowed 401/403 reads as an empty registry and the half
# exits 0 having seeded a degraded (one-sided) or empty ledger on a dead PAT
# — exactly what the reviewer's Minor-1 measured on the pre-fix script.
leg_b9() {
  local s; s=$(newtmp b9)
  mk_repo "$s"
  bs "$s/work" "$s/a" "FORGE_SERVER_URL=$HOST_F" "GHCR_SERVER_URL=$HOST_G" \
    "FORGE_PUSH_TOKEN=fixture-forge-token" "GHCR_TOKEN=fixture-ghcr-pat" \
    "SHIM_FORGE_LIST_CODE=401" -- --only containers
  [ "$(rc_of "$s/a")" != 0 ] \
    && grep -qF 'FORGE_PUSH_TOKEN' "$s/a.err" && grep -q '401' "$s/a.err" \
    || { printf 'FAIL: b9a: forge tags/list answered 401 with FORGE_PUSH_TOKEN set and the run exited %s with stderr [%s] — a DENIED credential is not an absent ledger (the b5 missing-env law, extended to rejected envs): the death must be non-zero and name FORGE_PUSH_TOKEN and the http code (C24 r1 Minor-1)\n' "$(rc_of "$s/a")" "$(err_of "$s/a")" >&2; return 1; }
  bs "$s/work" "$s/b" "FORGE_SERVER_URL=$HOST_F" "GHCR_SERVER_URL=$HOST_G" \
    "FORGE_PUSH_TOKEN=fixture-forge-token" "GHCR_TOKEN=fixture-ghcr-pat" \
    "SHIM_GHCR_LIST_CODE=403" -- --only containers
  [ "$(rc_of "$s/b")" != 0 ] \
    && grep -qF 'GHCR_TOKEN' "$s/b.err" && grep -q '403' "$s/b.err" \
    || { printf 'FAIL: b9b: ghcr tags/list answered 403 with GHCR_TOKEN set and the run exited %s with stderr [%s] — ghcr answers DENIED, not 404, on refusals, so the 403 must die naming GHCR_TOKEN and the code, not read as absence (C24 r1 Minor-1)\n' "$(rc_of "$s/b")" "$(err_of "$s/b")" >&2; return 1; }
  [ -z "$(remote_tag_names "$s")" ] \
    && [ -z "$(git -C "$s/work" for-each-ref --format='%(refname)' 'refs/tags/')" ] \
    || { printf 'FAIL: b9: a credential-refused run left tags behind (local or remote) — a refused read earns no seed, the deaths sit before every mint (the zero-refs half of the loudness law)\n' >&2; return 1; }
  bs "$s/work" "$s/c" "FORGE_SERVER_URL=$HOST_F" "GHCR_SERVER_URL=$HOST_G" \
    "FORGE_PUSH_TOKEN=fixture-forge-token" "GHCR_TOKEN=fixture-ghcr-pat" \
    "SHIM_FORGE_LIST_CODE=404" -- --only containers
  [ "$(rc_of "$s/c")" = 0 ] \
    || { printf 'FAIL: b9c: the 404 (never-published-there) class must stay TOLERATED — the run exited %s — see %s. An image published on one registry only is the normal shape of the first-fire doctrine, not a death (C24 r1 Minor-1)\n' "$(rc_of "$s/c")" "$s/c.log" >&2; return 1; }
  [ "$(remote_peel "$s" containers/alpha/2026.9.2)" = "$REPO_C1" ] \
    || { printf 'FAIL: b9c: with the forge side 404-announced, ghcr-only alpha must still seed 2026.9.2 at the marker (peel=%s) — 404 is tolerated PER REGISTRY, the surviving side still feeds the max\n' "$(remote_peel "$s" containers/alpha/2026.9.2)" >&2; return 1; }
  [ "$(remote_peel "$s" containers/beta/2026.1.3)" = "$REPO_C1" ] \
    || { printf 'FAIL: b9c: ghcr-only beta 2026.1.3 missing beside the tolerated forge 404s\n' >&2; return 1; }
  grep -qiE 'containers/alpha.*forge|forge.*containers/alpha' "$s/c.err" \
    || { printf 'FAIL: b9c: the tolerated forge absence was silent — the per-registry 404 must be ANNOUNCED (attributable absence, the same visibility law as not-on-disk), the tolerance may not hide a dead registry class from the operator\n' >&2; return 1; }
  [ "$(remote_tag_names "$s" | wc -l | tr -d ' ')" = 2 ] \
    || { printf 'FAIL: b9c: tolerated-404 census is %s tags, expected exactly 2 (alpha 2026.9.2, beta 2026.1.3):\n%s\n' "$(remote_tag_names "$s" | wc -l | tr -d ' ')" "$(remote_tag_names "$s")" >&2; return 1; }
  rm -rf "$s"
  ok "b9: tags/list status is classified, not swallowed — forge 401 and ghcr 403 die non-zero naming FORGE_PUSH_TOKEN/GHCR_TOKEN and the code with ZERO refs either side, 404 stays the tolerated never-published class (announced, surviving side seeds, rc 0) (C24 r1 Minor-1, the build-containers house pattern)"
}
leg_b9 || fail "b9: see the b9 detail above"

# --- b10: the reachability belt EXECUTES (C24 r1 Nit-1) ----------------------
# The marker ref is PRESENT on origin but its sha is absent from this clone
# (the single-branch-clone class the reviewer reproduced by hand): a later
# commit FF-pushed onto the marker from a sibling clone is an object this
# work clone never fetched — ls-remote answers the sha, cat-file -e cannot
# resolve it, and the D71 belt must die NAMING THE SHA before the credential
# checks, the endpoints and every fetch. s3 pins the belt's spelling; this
# leg pins its behavior.
leg_b10() {
  local s; s=$(newtmp b10)
  mk_repo "$s"
  # -b main: the scratch bare remote's HEAD is an unborn master, a plain
  # clone would check out nothing and the staging below would silently die.
  git clone -q -b main "file://$s/remote.git" "$s/push"
  git -C "$s/push" config user.email suite@example.invalid
  git -C "$s/push" config user.name suite
  git -C "$s/push" config commit.gpgsign false
  printf 'later fan work\n' >> "$s/push/charts/alpha/Chart.yaml"
  git -C "$s/push" commit -qam later
  local c3; c3=$(git -C "$s/push" rev-parse HEAD)
  git -C "$s/push" push -q origin "HEAD:refs/heads/ci/last-built"
  bs "$s/work" "$s/run" "FORGE_SERVER_URL=$HOST_F" -- --only charts
  [ "$(rc_of "$s/run")" != 0 ] \
    || { printf 'FAIL: b10: origin carries the marker at %s but this clone cannot resolve that object, and the run exited 0 — the cat-file -e belt (D71) must die on an unreachable marker sha, never mint against a peel this tree never saw (C24 r1 Nit-1)\n' "$c3" >&2; return 1; }
  grep -qF "$c3" "$s/run.err" \
    || { printf 'FAIL: b10: the reachability death does not name the marker sha %s on stderr [%s] — the naming law covers the sha too: the operator must see WHICH peel failed to resolve (C24 r1 Nit-1)\n' "$c3" "$(err_of "$s/run")" >&2; return 1; }
  if [ -s "$s/run.curl" ]; then
    printf 'FAIL: b10: the refused run fetched anyway — the belt sits before every fetch (the b5 boundary law): nothing half-read, nothing half-minted\n' >&2; return 1
  fi
  [ -z "$(remote_tag_names "$s")" ] \
    && [ -z "$(git -C "$s/work" for-each-ref --format='%(refname)' 'refs/tags/')" ] \
    || { printf 'FAIL: b10: a refused run left tags behind (local or remote) — an unreachable marker earns no seed (C24 r1 Nit-1)\n' >&2; return 1; }
  rm -rf "$s"
  ok "b10: marker PRESENT on origin but its sha unreachable in this clone -> non-zero death NAMING the sha, zero fetches, zero tags either side (the D71 cat-file -e belt executed, C24 r1 Nit-1)"
}
leg_b10 || fail "b10: see the b10 detail above"

# --- x1..x3: permanent mutation teeth, proven ON the mutation classes --------
# The t45 law: a probe that cannot bite proves nothing. Each x leg exhibits
# its bug class on the same fixture data the b legs assert, so the named
# leg's redness is proven reachable (the C23 suite's x-family method).

leg_x1() {
  local lex vmax
  lex=$(printf '%s\n' 2026.9.2 2026.10.15 2026.12.1 | LC_ALL=C sort | tail -1)
  vmax=$(printf '%s\n' 2026.9.2 2026.10.15 2026.12.1 | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
  { [ "$lex" = 2026.9.2 ] && [ "$vmax" = 2026.12.1 ]; } \
    || fail "x1: the lex trap is not live on this git/coreutils (lex=$lex numeric=$vmax) — a probe that cannot bite proves nothing, b2's teeth premise died"
  ok "x1: tooth proven (charts half) — a lex-sorting max-pick seeds multi 2026.9.2 where leg b2 demands 2026.12.1; the numeric max answers right (the D67 trap one level upstream of the tag ledger)"
}
leg_x1 || fail "x1: see the x1 detail above"

leg_x2() {
  local bad good
  bad=$(printf '%s\n' latest main pr-cf-159-abc 26.1.3 26.12.7 | LC_ALL=C sort | tail -1)
  good=$(printf '%s\n' latest main pr-cf-159-abc 26.1.3 26.12.7 \
    | grep -E '^([0-9]{2})\.([0-9]{1,2})\.([0-9]+)$' \
    | sed 's/^\([0-9][0-9]\)\./20\1./' | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
  { [ "$bad" != 2026.12.7 ] && [ "$good" = 2026.12.7 ]; } \
    || fail "x2: the drop-set/normalization premise died (unfiltered lex-max=$bad, filtered+normalized=$good) — b4's teeth premise died"
  ok "x2: tooth proven (containers half) — an unfiltered lex-max pick answers $bad and never normalizes; only the grammar-filter + 20yy.M.N normalize + numeric max answers 2026.12.7, which is exactly what leg b4 pins"
}
leg_x2 || fail "x2: see the x2 detail above"

leg_x3() {
  local s; s=$(newtmp x3)
  init_repo "$s/work"
  printf 'x\n' > "$s/work/a.txt"
  git -C "$s/work" add -A
  git -C "$s/work" commit -qm one
  git -C "$s/work" tag charts/edge/1.0 \
    && git -C "$s/work" rev-parse -q --verify refs/tags/charts/edge/1.0 >/dev/null \
    || { rm -rf "$s"; fail "x3: raw git REFUSED the grammar-invalid charts/edge/1.0 — the fixture premise died (a 2-component version is a legal REFNAME, only the D67 grammar bans it), so b8's zero-ref sweep would have no teeth to prove"; }
  rm -rf "$s"
  ok "x3: tooth proven (grammar) — plain git happily creates refs/tags/charts/edge/1.0 (legal refname, illegal grammar): the mint guard inherited through the helper is the ONLY thing between a greedy parser and that ref, and leg b8 is the fence"
}
leg_x3 || fail "x3: see the x3 detail above"

rm -rf "$SUITE"
printf 'PASS: cf159-tag-bootstrap checks (%d ok)\n' "$checks"
