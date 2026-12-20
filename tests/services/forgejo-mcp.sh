#!/usr/bin/env bash
# forgejo-mcp deploy + client-wiring contract (2026/2026-12-feat-cf-251-feat-pr-support).
#
# C02 (Items 2+4, the cluster side) owns t1-t7 + t10; C03 (Item 2, the client side)
# owns t8, t9 and t11. Ids are fixed by chunks/C02.md "## Tests" — t8/t9 were
# reserved there for the client legs and t11 left to the test session. t11 carries
# C03's agent-grant + docs surface HERE because tests/agent-perms/surface.sh must
# stay green through wave 1 (C01/C02 reviews run it as an untouched-suites check),
# so the designed-red grant arms cannot live in that suite.
#
# AC trace:
#   t1[C02 AC2]   three hivetools.mcp entries, exact image pin, stdio, --url, ports unset
#   t2[C02 AC1 AC3 AC4] toolsFilter golden 73/69 sets, verb allow-list, exclusions, lint
#   t3[C02 AC3 C05 AC1] shared-ingress paths: /forgejo-readonly AND /global-forgejo
#                 on infra (C05 exposed the write tier — noIngress is ABSENT),
#                 /forgejo on dev; the noIngress flag stays chart-supported and
#                 documented with zero current users
#   t4[C02 AC2 AC6] secrets[] -> ExternalSecret -> bitwarden-login parity per instance
#   t5[C02 AC5]   sentinel<->UUID 1:1 parity for the three new keys + token hygiene
#   t6[C02 AC2]   rendered podTemplateSpec (mcp container, amd64, uid 65532, /tmp)
#   t7[C02 AC6 C05 AC4] the netpol renders as global-forgejo-mcp-proxy, pins the
#                 mcp-global-forgejo proxy pods on 8080, TWO from-legs
#                 (default ns + kube-system Traefik, load-bearing since C05)
#   t10[C02 AC8]  ToolHive operator bump >=0.63.0 (pins, lock, image tag, CRD serving)
#   t8[C03 AC1 C05 AC2] three client entries, oauth:false, NO entry disabled
#                 (C05 exposed the write tier), no protocol key
#   t9[C03 AC1]   the two-namespace naming law: client url path == cluster object name
#   t11[C03 AC2 AC3 AC4] coord grant rows as VERDICTS, admin/dev stay closed,
#                        AGENTS.md + rules MCP table rows, permissions.md cells
#
# C02 AC9 (the post-sync fleet smoke) is deliberately NOT a leg: no offline suite
# reaches the live cluster, and the plan makes it the Deployment-stage receipt.
#
# Red posture (authored before any implementation exists — this is the dev-facing
# gate): t1-t7 and t10 are red until C02 lands; t8, t9 and t11's coord-row and docs
# legs are red until C03 lands. t11's WILDCARD-role verdict cells are green today
# (the 13 roles' readonly*/dev*/admin* globs already cover the new names) and are
# HOLD guards: they redden only if a wildcard gets narrowed.
#
# C05 RE-PIN (owner ruling 2026-12-12, chunks/C05.md): the write tier renamed to
# the literal client name `global-forgejo` (MCPServer object mcp-global-forgejo)
# and EXPOSED on the shared ingress (/global-forgejo, noIngress absent, client
# disabled:false); the secret slots do NOT rename (server/secret naming split).
# The renamed-shape arms (t1/t2/t3/t4/t6/t7/t8/t9 and t11's docs rows) are
# designed-red against the shipped C02/C03 shape and go green when C05 lands;
# the verdict cells and stray-grep HOLD arms that C05's zero-row-movement ruling
# keeps true are green on both sides and redden only on row movement.
#
# Style provenance: tests/services/dev-mcp-fleet.sh — helm resolved
# HELM_BIN -> PATH -> ~/.local/bin -> /tmp/opencode find -> download v3.21.4
# (helm is NOT on PATH in agent sessions; FRICTION 2026-10-24), renders from a COPY
# under /tmp/opencode after `helm dependency update` (charts/**/charts is
# gitignored, Chart.lock committed; the worktree is never written),
# registry-unreachable => skip-with-warning, everything else offline-deterministic.
#
# Usage (default all; unknown ids fail):
#   bash tests/services/forgejo-mcp.sh
#   bash tests/services/forgejo-mcp.sh t1 t2 t3 t4 t5 t6 t7 t10   # C02's legs
#   bash tests/services/forgejo-mcp.sh t8 t9 t11                  # C03's legs
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

HIVETOOLS_CHART="charts/hivetools"
INGRESS_TEMPLATE="charts/hivetools/templates/generic-mcp-ingress.yaml"
MCP_RECIPE="skills/helm-chart-creation/references/mcp-servers.md"
INFRA_VALUES="services/infra/prod/values.yaml"
INFRA_UMB="services/infra/prod"
DEV_VALUES="services/dev/prod/values.yaml"
DEV_UMB="services/dev/prod"
INFRA_CV="custom-values/infra/prod-values.yaml"
DEV_CV="custom-values/dev/prod-values.yaml"
OC_CFG=".opencode/opencode.jsonc"
RULES=".rulesync/rules/overview.md"
PERMS=".rulesync/skills/agents-sync/references/permissions.md"
# ADDENDUM re-pin (cf-197, 2026-12-12): Q-A (2026-12-11) deleted the coord
# alias sources, so the family is FOUR variants (six entries pre-Q-A names two
# unloadable agents and reads missing-file red). The owner directive of
# 2026-12-12 (cf-197 addendum) then booked one explicit `global-forgejo*`
# allow row on each variant — the fleet block is EIGHT rows, the write tier
# boundary is the mounted PAT's scopes (see AGENTS.md reach law).
COORD_SRC=(
  .rulesync/subagents/agent-coord-local.md
  .rulesync/subagents/agent-coord-pr.md
  .rulesync/subagents/agent-local-coord.md
  .rulesync/subagents/agent-board-coord-pr.md
  .rulesync/subagents/agent-dep-coord.md  # AD-379 C04 (Q5): the fifth coord variant carries the fleet grant as documented
)
COORD_GEN=(
  .opencode/agents/agent-coord-local.md
  .opencode/agents/agent-coord-pr.md
  .opencode/agents/agent-local-coord.md
  .opencode/agents/agent-board-coord-pr.md
  .opencode/agents/agent-dep-coord.md  # AD-379 C04 (Q5)
)
# The 13 roles EXPLORE §2.1 measured as wildcard-covered — they need no
# frontmatter change for the new servers, so their verdicts are a HOLD guard
# on the wildcards. ADDENDUM-era count: TWELVE live files — Q-A (2026-12-11)
# deleted the plain `dev` alias source; the wildcard reach law is unchanged,
# one measured role simply left the roster (same census discipline as the
# coord family above).
WILDCARD_ROLES=(
  agent-plan agent-research agent-explore agent-test agent-review agent-fuser
  agent-dev agent-deploy
  dev admin
)
# Only agent-board stays out of the forge MCP family: dev-boards-only
# (EXPLORE §2.1). AD-272 (owner-approved plan, 2026-12-15) dropped
# agent-card-reconcile from this pair — it carries the sanctioned
# readonly-forgejo* prod-forge READ row; the write tier stays absent, and the
# global-forgejo census below still keeps it out of every non-coord lane.
BOARDS_ONLY=(.rulesync/subagents/agent-board.md)

# --- contract constants (the plan's measured facts, never dev's wording) --------
# RESEARCH Q2: canonical registry only, v3.7.1 digest resolved in the research
# round. v3.6.0/v3.7.0 have no published images, so no bump may target them.
IMAGE='git.b4mad.industries/agentic-forges/forgejo-mcp:v3.7.1@sha256:a994aa5100a5dba31b90840c963e67f7c6896d1349a077ddbbeb0e515588bba4'
URL_PROD='https://git.spencerslab.com'
URL_DEV='https://git.scifi.farm'
# The filter is an ALLOW-list of read verbs (RESEARCH Q2 "CI guard shape"): the
# tool names carry no read_/write_ prefix, so "no write-prefixed names" would pass
# every write verb. A new verb fails closed on upgrade. The regex lives in t2.
# DECISIONS 2026-12-11 (OQ-8 ruling): read tier = RESEARCH Appendix A's 76 names
# minus the three download_* lines = 73, get_action_variable stays in; dev tier =
# 73 minus the four v16+ Actions reads the 15.0.10 dev forge advertises and cannot
# serve (OQ-6 ruling).
READ_TIER=(
  check_notifications check_org_membership get_action_artifact get_action_job_logs
  get_action_variable get_branch_protection get_comment_attachment get_commit_statuses
  get_file_content get_forgejo_mcp_server_version get_issue_attachment get_issue_by_index
  get_issue_comment get_latest_release get_milestone get_my_user_info
  get_notification_thread get_org get_org_label get_package get_pull_request_by_index
  get_pull_request_diff get_pull_review get_release_attachment get_release_by_id
  get_release_by_tag get_repo get_repo_label get_repo_tree get_wiki_page get_wiki_revisions
  get_workflow_run list_action_run_artifacts list_action_run_jobs list_action_variables
  list_branch_protections list_branches list_comment_attachments list_issue_attachments
  list_issue_comments list_issue_dependencies list_issue_dependents list_issue_tracked_times
  list_my_orgs list_my_repos list_my_stopwatches list_my_tracked_times list_org_labels
  list_org_members list_org_teams list_package_files list_packages list_pull_request_files
  list_pull_review_comments list_pull_reviews list_release_attachments list_releases
  list_repo_commits list_repo_contents list_repo_issues list_repo_labels
  list_repo_milestones list_repo_notifications list_repo_pull_requests list_repo_topics
  list_repo_tracked_times list_user_orgs list_wiki_pages list_workflow_runs
  search_issues search_org_teams search_repos search_users
)
DEV_DROP=(
  list_action_run_jobs get_action_job_logs list_action_run_artifacts get_action_artifact
)
# The card's four named exclusions: admin-scoped reads that expose hook URLs and
# action-secret names (RESEARCH Appendix A).
EXCLUSIONS=(list_repo_hooks get_repo_hook list_repo_action_secrets list_org_action_secrets)
# The two v16+ Actions WRITE tools: never in any tier (RESEARCH Q2 version-gated list).
NEVER_ADDED=(cancel_workflow_run delete_workflow_run)
SECRET_RO='forgejo-mcp-readonly-token'
SECRET_AD='forgejo-mcp-admin-token'
SECRET_DEV='forgejo-mcp-dev-token'
TOKEN_ENV='FORGEJO_ACCESS_TOKEN'
# Operator floor from the OQ-2 owner ruling 2026-12-11: ToolHive #6684 (the tool
# filter strips the modern tools/list envelope) is fixed in v0.63.0, so a filtered
# server needs the bump rather than a client-side legacy workaround.
OPERATOR_FLOOR='0.63.0'
TEST_UUID='test-uuid-forgejo-mcp'

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

skip() {
  printf 'skip: %s\n' "$1" >&2
}

# --- test selection -------------------------------------------------------------
declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 11); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t([1-9]|1[01])$ ]] ||
      fail "unknown test id '$a' (expected t1..t11)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- helm discovery (dev-mcp-fleet.sh recipe) -----------------------------------
find_helm() {
  # Each branch prints exactly one path AND returns 0 — a missing return
  # concatenates a second path into the result (dev-forgejo-runner F01).
  local cand
  if [ -n "${HELM_BIN:-}" ] && [ -x "${HELM_BIN}" ]; then
    printf '%s' "$HELM_BIN"
    return 0
  fi
  if command -v helm >/dev/null 2>&1; then
    command -v helm
    return 0
  fi
  if [ -x /home/coder/.local/bin/helm ]; then
    printf '%s' "/home/coder/.local/bin/helm"
    return 0
  fi
  cand=$(find /tmp/opencode -maxdepth 4 -type f -name helm -perm -u+x 2>/dev/null | head -n 1 || true)
  if [ -n "$cand" ]; then
    printf '%s' "$cand"
    return 0
  fi
  return 1
}

download_helm() {
  local version=3.21.4 arch dir tar expected
  command -v curl >/dev/null 2>&1 || return 1
  command -v tar >/dev/null 2>&1 || return 1
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) return 1 ;;
  esac
  dir=/tmp/opencode/forgejo-mcp-helm-download
  mkdir -p "$dir"
  tar="$dir/helm-v${version}-linux-${arch}.tar.gz"
  curl -fsSL --max-time 120 -o "$tar" \
    "https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz" >/dev/null 2>&1 || return 1
  curl -fsSL --max-time 30 -o "${tar}.sha256sum" "https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz.sha256sum" >/dev/null 2>&1 || return 1
  (cd "$dir" && sha256sum -c "$(basename "$tar").sha256sum" >/dev/null 2>&1) || return 1
  tar -xzf "$tar" -C "$dir" || return 1
  expected=$(find "$dir" -type f -name helm -perm -u+x | head -n 1 || true)
  [ -n "$expected" ] || return 1
  printf '%s' "$expected"
}

helm_bin=$(find_helm || true)
[ -n "$helm_bin" ] || helm_bin=$(download_helm || true)

WORK=$(mktemp -d /tmp/opencode/forgejo-mcp.XXXXXX)
PRELUDE="$WORK/prelude.py"

# Golden lists and constant sets ride to the python legs as files, not argv.
printf '%s\n' "${READ_TIER[@]}" >"$WORK/read73.txt"
printf '%s\n' "${DEV_DROP[@]}" >"$WORK/devdrop.txt"
printf '%s\n' "${EXCLUSIONS[@]}" >"$WORK/exclusions.txt"
printf '%s\n' "${NEVER_ADDED[@]}" >"$WORK/neveradded.txt"

# Shared helpers for every python leg. Heredocs are QUOTED ('PY') so a `$` in a
# regex or a Go-template needle reaches python unmangled; paths come through argv.
cat >"$PRELUDE" <<'PY'
import re
import sys
import yaml


def load(path):
    # Redefined anchors are legal YAML (helm/Go accept them, PyYAML raises); the
    # service values files use anchors, so normalise them instead of refusing a
    # valid chart input (the dev-mcp-fleet loader).
    lines = []
    with open(path) as f:
        for line in f:
            line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
            line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
            lines.append(line)
    return yaml.safe_load(''.join(lines)) or {}


def strip_jsonc(text):
    """Strip // and /* */ comments and trailing commas, so a client entry is read
    as data — a commented-out twin must not satisfy a check by grep."""
    out, i, n = [], 0, len(text)
    instr, esc = False, False
    while i < n:
        c = text[i]
        if instr:
            out.append(c)
            if esc:
                esc = False
            elif c == '\\':
                esc = True
            elif c == '"':
                instr = False
            i += 1
            continue
        if c == '"':
            instr = True
            out.append(c)
            i += 1
            continue
        if c == '/' and i + 1 < n and text[i + 1] == '/':
            while i < n and text[i] != '\n':
                i += 1
            continue
        if c == '/' and i + 1 < n and text[i + 1] == '*':
            i += 2
            while i + 1 < n and not (text[i] == '*' and text[i + 1] == '/'):
                i += 1
            i += 2
            continue
        out.append(c)
        i += 1
    return re.sub(r',(\s*[}\]])', r'\1', ''.join(out))


def read_lines(path):
    with open(path) as f:
        return [l.strip() for l in f if l.strip()]


def count_out(n, count_file):
    with open(count_file, 'w') as f:
        f.write(str(n))


OK_N = 0


def ok(msg):
    global OK_N
    OK_N += 1
    print('ok: %s' % msg)


def bad(msg):
    print('FAIL: %s' % msg, file=sys.stderr)
    sys.exit(1)
PY

# =========================================================================
# Render fixtures (built once, shared by the render-based legs)
# =========================================================================

# --- hivetools /tmp copy + dependency update (t2, t3, t6, t10) ------------------
# The vendored toolhive deps are OCI; an unreachable registry skips those legs the
# way dev-mcp-fleet does, while any OTHER dependency failure is a real chart break
# and fails loudly.
hive_copy=""
skip_hive=0
need_hive=0
for id in t2 t3 t4 t6 t10; do want "$id" && need_hive=1; done
if [ "$need_hive" -eq 1 ]; then
  [ -d "$HIVETOOLS_CHART" ] ||
    fail "t2: $HIVETOOLS_CHART does not exist (nothing to dependency-update, lint, or render)"
  if [ -z "$helm_bin" ]; then
    skip "t2: no helm binary on PATH, in ~/.local/bin, or downloadable; the render legs (t2 tail, t3, t6, t10) were not run"
    skip_hive=1
  else
    hive_copy="$WORK/hivetools-copy"
    cp -R "$HIVETOOLS_CHART"/. "$hive_copy"/
    hive_dep_log="$hive_copy/dependency-update.log"
    if ! (cd "$hive_copy" && "$helm_bin" dependency update .) >"$hive_dep_log" 2>&1; then
      if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$hive_dep_log"; then
        skip "t2: helm dependency update could not reach the OCI registry for $HIVETOOLS_CHART here; the render legs (t2 tail, t3, t6, t10) were not run (log kept at $hive_dep_log)"
        skip_hive=1
        hive_copy=""
      else
        tail -n 30 "$hive_dep_log" >&2
        fail "t2: helm dependency update failed for $HIVETOOLS_CHART (log kept at $hive_dep_log)"
      fi
    fi
  fi
fi

# helm lint on the copy — the plan's first Commands line (C02 AC1).
if [ "$need_hive" -eq 1 ] && [ "$skip_hive" -eq 0 ]; then
  hive_lint_log="$WORK/lint-hivetools.log"
  if (cd "$hive_copy" && "$helm_bin" lint .) >"$hive_lint_log" 2>&1; then
    ok "lint: helm lint passes for $HIVETOOLS_CHART (C02 AC1)"
  else
    tail -n 30 "$hive_lint_log" >&2
    fail "lint: helm lint failed for $HIVETOOLS_CHART (log kept at $hive_lint_log) (C02 AC1)"
  fi
fi

# Per-cluster hivetools renders: base's appset hands the release exactly the
# service's `hivetools:` block (references/mcp-servers.md recipe), so the slice
# render IS the deployed shape. Every sentinel in the slice gets a test UUID so no
# leg depends on which sentinel set the cluster happens to carry.
hive_render_infra=""
hive_render_dev=""
if [ "$need_hive" -eq 1 ] && [ "$skip_hive" -eq 0 ]; then
  for pair in "infra:$INFRA_VALUES" "dev:$DEV_VALUES"; do
    cluster="${pair%%:*}"
    vfile="${pair#*:}"
    slice="$WORK/hivetools-slice-$cluster.yaml"
    sets_file="$WORK/hivetools-sets-$cluster.txt"
    python3 - "$PRELUDE" "$vfile" "$sets_file" "$TEST_UUID" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
vfile, out_file, uuid = sys.argv[2:5]
hive = (load(vfile).get('hivetools') or {})
lines = []
for k, v in (hive.get('bitwardenIds') or {}).items():
    if isinstance(v, str) and v.startswith('OVERRIDE_'):
        lines.append('bitwardenIds.%s=%s-%s' % (k, uuid, k))
open(out_file, 'w').write('\n'.join(lines))
PY
    if ! python3 - "$PRELUDE" "$vfile" "$slice" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
import yaml
vfile, out = sys.argv[2:4]
with open(out, 'w') as f:
    yaml.safe_dump((load(vfile).get('hivetools') or {}), f)
PY
    then
      fail "render: could not extract the hivetools: block from $vfile"
    fi
    extra=()
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      extra+=(--set "$line")
    done <"$sets_file"
    render="$WORK/hivetools-render-$cluster.yaml"
    err="$WORK/hivetools-render-$cluster.err"
    if ! "$helm_bin" template hivetools "$hive_copy" -f "$slice" \
        --set "domain=test.example.com" --set "clusterName=$cluster" --set "subDomain=$cluster" \
        --set "bitwardenIds.mcp-sso=$TEST_UUID" --set "keycloak.realm=test" \
        ${extra[@]+"${extra[@]}"} >"$render" 2>"$err"; then
      tail -n 30 "$err" >&2
      fail "render: helm template of the $HIVETOOLS_CHART copy with the $cluster slice failed (log kept at $err)"
    fi
    [ -s "$render" ] || fail "render: the $cluster hivetools render produced no output"
    if [ "$cluster" = infra ]; then hive_render_infra="$render"; else hive_render_dev="$render"; fi
  done
fi

# --- umbrella renders (t4 ExternalSecret parity, t7 NetworkPolicy) --------------
# infra carries two subchart deps and dev carries none; both go through the same
# copy + dependency-update recipe (media-lidarr precedent), with the network case
# degrading to a skip. Both bitwardenIds homes get the same test UUID because the
# plan's AC5 wording names hivetools.bitwardenIds while the gpu grafana exemplar
# template reads the umbrella top level — whichever the template reads, it must
# resolve from values and never from a hardcoded UUID.
umb_infra=""
umb_dev=""
need_umb=0
for id in t4 t7; do want "$id" && need_umb=1; done
if [ "$need_umb" -eq 1 ]; then
  if [ -z "$helm_bin" ]; then
    skip "t4: no helm binary; the umbrella renders (t4, t7) were not run"
  else
    for pair in "infra:$INFRA_UMB" "dev:$DEV_UMB"; do
      cluster="${pair%%:*}"
      umbr="${pair#*:}"
      copy="$WORK/umbrella-$cluster"
      cp -R "$umbr"/. "$copy"/
      dep_log="$copy/dependency-update.log"
      ok_dep=1
      if grep -q '^dependencies:' "$copy/Chart.yaml" 2>/dev/null; then
        if ! (cd "$copy" && "$helm_bin" dependency update .) >"$dep_log" 2>&1; then
          if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$dep_log"; then
            skip "t4: helm dependency update could not reach the subchart repos for $umbr here; the $cluster umbrella render was not run (log kept at $dep_log)"
            ok_dep=0
          else
            tail -n 30 "$dep_log" >&2
            fail "t4: helm dependency update failed for $umbr (log kept at $dep_log)"
          fi
        fi
      fi
      [ "$ok_dep" -eq 1 ] || continue
      out="$WORK/umbrella-$cluster.yaml"
      err="$WORK/umbrella-$cluster.err"
      if ! "$helm_bin" template "$cluster" "$copy" \
          --set "domain=test.example.com" --set "clusterName=$cluster" \
          --set "bitwardenIds.$SECRET_RO=$TEST_UUID" \
          --set "bitwardenIds.$SECRET_AD=$TEST_UUID" \
          --set "bitwardenIds.$SECRET_DEV=$TEST_UUID" \
          --set "hivetools.bitwardenIds.$SECRET_RO=$TEST_UUID" \
          --set "hivetools.bitwardenIds.$SECRET_AD=$TEST_UUID" \
          --set "hivetools.bitwardenIds.$SECRET_DEV=$TEST_UUID" \
          >"$out" 2>"$err"; then
        tail -n 30 "$err" >&2
        fail "t4: helm template of the $cluster umbrella copy failed (log kept at $err)"
      fi
      [ -s "$out" ] || fail "t4: the $cluster umbrella render produced no output"
      if [ "$cluster" = infra ]; then umb_infra="$out"; else umb_dev="$out"; fi
    done
  fi
fi

# =========================================================================
# C02 — the cluster side
# =========================================================================

# --- t1: the three hivetools.mcp entries (C02 AC2) ------------------------------
if want t1; then
  if python3 - "$PRELUDE" "$INFRA_VALUES" "$DEV_VALUES" "$IMAGE" "$URL_PROD" "$URL_DEV" \
      "$SECRET_RO" "$SECRET_AD" "$SECRET_DEV" "$TOKEN_ENV" "$WORK/t1-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
infra_f, dev_f, image, url_prod, url_dev, sec_ro, sec_ad, sec_dev, token_env, count_file = sys.argv[2:12]


def entry(path, key):
    m = ((load(path).get('hivetools') or {}).get('mcp')) or {}
    if key not in m:
        bad('t1: %s has no hivetools.mcp.%s entry — the instance is not deployed (C02 AC2)' % (path, key))
    e = m[key]
    if not isinstance(e, dict):
        bad('t1: hivetools.mcp.%s is %r, expected a mapping' % (key, e))
    return e


def common(e, name, url):
    if e.get('image') != image:
        bad('t1: %s.image is %r, expected the pinned tag+digest %r (RESEARCH Q2: canonical registry only, and v3.6.0/v3.7.0 have no published images)' % (name, e.get('image'), image))
    if e.get('transport') != 'stdio':
        bad('t1: %s.transport is %r, expected stdio (ToolHive proxies a stdio forgejo-mcp — the card architecture)' % (name, e.get('transport')))
    args = [str(a) for a in (e.get('args') or [])]
    for needle in ('--transport', 'stdio', '--url', url):
        if needle not in args:
            bad('t1: %s.args %r lack %r (C02 Task pins the exact arg list)' % (name, args, needle))
    for port_key in ('proxyPort', 'mcpPort'):
        if port_key in e:
            bad('t1: %s.%s is %r; C02 leaves both at the CRD defaults (stdio has no mcpPort, the proxy serves 8080 and the ingress routes proxyPort | default 8080)' % (name, port_key, e[port_key]))
    secs = e.get('secrets') or []
    for s in secs:
        if (s or {}).get('targetEnvName') != token_env:
            bad('t1: %s secrets entry %r targetEnvName is not %r (forgejo-mcp reads FORGEJO_ACCESS_TOKEN)' % (name, s, token_env))
        if (s or {}).get('key') != 'token':
            bad('t1: %s secrets entry %r key is not "token" (the ExternalSecret secretKey)' % (name, s))
    conts = ((((e.get('podTemplateSpec') or {}).get('spec')) or {}).get('containers')) or []
    if not any((c or {}).get('name') == 'mcp' for c in conts):
        bad('t1: %s podTemplateSpec has no container named mcp (%r) — the operator attaches to "mcp"' % (name, [(c or {}).get('name') for c in conts]))


ro = entry(infra_f, 'forgejo-readonly')
gf = entry(infra_f, 'global-forgejo')
dv = entry(dev_f, 'forgejo')
common(ro, 'infra/forgejo-readonly', url_prod)
common(gf, 'infra/global-forgejo', url_prod)
common(dv, 'dev/forgejo', url_dev)
for label, e, want_secret in (('infra/forgejo-readonly', ro, sec_ro),
                              ('infra/global-forgejo', gf, sec_ad),
                              ('dev/forgejo', dv, sec_dev)):
    names = [(s or {}).get('name') for s in (e.get('secrets') or [])]
    if names != [want_secret]:
        bad('t1: %s secrets names %r, expected exactly [%s] (one Secret per instance, the grafana-tier shape; C05 AC3: the server renamed, the SECRET slot did not — forgejo-mcp-admin-token survives the rename untouched)' % (label, names, want_secret))
    ok('t1: %s — pinned image+digest, stdio, correct --url, %s -> %s, mcp container' % (label, want_secret, token_env))
# C05 AC1: the retired key must be gone, not merely alongside the new one.
mcp_keys = sorted(((load(infra_f).get('hivetools') or {}).get('mcp') or {}).keys())
if 'forgejo-admin' in mcp_keys:
    bad('t1: infra values still carry hivetools.mcp.forgejo-admin (%s) — C05 is a FULL rename to global-forgejo (owner verbatim: "full rename"), the old key must not survive alongside' % mcp_keys)
if ro.get('noIngress'):
    bad('t1: infra/forgejo-readonly carries noIngress %r — after C05 the opt-out has ZERO users: both prod tiers ride the shared ingress, the flag stays chart-supported for future use only' % (ro.get('noIngress'),))
if gf.get('noIngress'):
    bad('t1: infra/global-forgejo carries noIngress %r — the owner ruling 2026-12-12 EXPOSES the write tier on the shared ingress (/global-forgejo); the opt-out must be ABSENT, and the NetworkPolicy Traefik leg is what belts it (C05 AC1 AC4)' % (gf.get('noIngress'),))
if 'toolsFilter' in gf:
    bad('t1: infra/global-forgejo carries toolsFilter (%d names) — the write tier ships UNfiltered; a discovery allow-list is not an authorization boundary, exposure closes by the PAT write scopes + the netpol belt (DECISIONS 2026-12-11, posture unchanged by C05)' % len(gf['toolsFilter']))
if not ro.get('toolsFilter'):
    bad('t1: infra/forgejo-readonly has no toolsFilter — an empty allow-list FAILS OPEN and exposes every tool (RESEARCH Q3)')
if not dv.get('toolsFilter'):
    bad('t1: dev/forgejo has no toolsFilter — the dev read tier is 69 names (OQ-6 ruling)')
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t1-count")))
  else
    exit 1
  fi
fi

# --- t2: toolsFilter sets + verb allow-list (C02 AC3 AC4) ------------------------
if want t2; then
  if python3 - "$PRELUDE" "$INFRA_VALUES" "$DEV_VALUES" "$WORK" "$WORK/t2-count" <<'PY'
import re
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
infra_f, dev_f, wdir, count_file = sys.argv[2:6]
read73 = read_lines(wdir + '/read73.txt')
drop = read_lines(wdir + '/devdrop.txt')
excl = read_lines(wdir + '/exclusions.txt')
never = read_lines(wdir + '/neveradded.txt')
verb_re = re.compile(r'^(list|get|search|check|download)_')
dev69 = [n for n in read73 if n not in drop]


def filt(path, key):
    e = ((load(path).get('hivetools') or {}).get('mcp') or {}).get(key)
    if not isinstance(e, dict):
        bad('t2: %s has no hivetools.mcp.%s entry (red before C02)' % (path, key))
    f = e.get('toolsFilter')
    if not isinstance(f, list) or not f:
        bad('t2: hivetools.mcp.%s.toolsFilter is %r — an omitted or EMPTY allow-list fails open and exposes every tool (RESEARCH Q3), so non-empty is a guard, not a formality' % (key, f))
    return [str(x) for x in f]


def check(name, got, want_list):
    if got != want_list:
        missing = [n for n in want_list if n not in got]
        extra = [n for n in got if n not in want_list]
        same = not missing and not extra
        bad('t2: %s toolsFilter is not the contract set (%d entries vs %d; missing %r, extra %r%s)'
            % (name, len(got), len(want_list), missing[:6], extra[:6],
               ' — same names, wrong ORDER (C02 Task: order-preserving from RESEARCH Appendix A)' if same else ''))
    nonverb = [n for n in got if not verb_re.match(n)]
    if nonverb:
        bad('t2: %s carries %d name(s) outside the five read verbs: %r — the names have no read_/write_ prefix, so the verb allow-list is the only guard that fails closed on an upstream bump (RESEARCH Q2)' % (name, len(nonverb), nonverb[:8]))
    leaked = [n for n in got if n in excl] + [n for n in got if n in never] + [n for n in got if n.startswith('download_')]
    if leaked:
        bad('t2: %s carries excluded/mutating/download tool(s) %r (the card exclusions, the two Actions writes, and all three downloads stay out)' % (name, leaked))
    dupes = sorted({n for n in got if got.count(n) > 1})
    if dupes:
        bad('t2: %s repeats tool name(s) %r' % (name, dupes))
    ok('t2: %s toolsFilter — %d names, all five read verbs, exclusions absent, equal to the contract set' % (name, len(got)))


ro = filt(infra_f, 'forgejo-readonly')
dv = filt(dev_f, 'forgejo')
if len(ro) != 73:
    bad('t2: read tier has %d names, expected exactly 73 (80 read verbs - 4 card exclusions - 3 download_*; RESEARCH Q2 arithmetic)' % len(ro))
if len(dv) != 69:
    bad('t2: dev tier has %d names, expected exactly 69 (73 - the 4 v16+ Actions reads; OQ-6 ruling)' % len(dv))
check('infra/forgejo-readonly', ro, read73)
check('dev/forgejo', dv, dev69)
for n in ('list_workflow_runs', 'get_workflow_run', 'get_action_job_logs'):
    if n not in ro:
        bad('t2: read tier lacks %s — the Deployment-stage CI reads the new coord end-state depends on' % n)
if 'get_action_variable' not in ro:
    bad('t2: read tier lacks get_action_variable — OQ-8 ruled it stays inside the 73 (owner-guide governance)')
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t2-count")))
  else
    exit 1
  fi
fi

# t2 render tail: the same names must reach the rendered MCPToolConfig and the
# MCPServer must reference it (C02 AC2 — values alone prove nothing).
if want t2 && [ -n "$hive_render_infra" ] && [ -n "$hive_render_dev" ]; then
  if python3 - "$PRELUDE" "$hive_render_infra" "$hive_render_dev" "$WORK/read73.txt" "$WORK/t2r-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
import yaml
r_infra, r_dev, w73, count_file = sys.argv[2:6]
read73 = read_lines(w73)


def split(path):
    servers, tcs = {}, {}
    for d in yaml.safe_load_all(open(path)):
        if not d:
            continue
        name = (d.get('metadata') or {}).get('name')
        if d.get('kind') == 'MCPServer':
            servers[name] = d.get('spec') or {}
        elif d.get('kind') == 'MCPToolConfig':
            tcs[name] = d.get('spec') or {}
    return servers, tcs


inf_srv, inf_tc = split(r_infra)
dev_srv, dev_tc = split(r_dev)
for srv, tc in (('mcp-forgejo-readonly', 'mcp-forgejo-readonly-tools'), ('mcp-forgejo', 'mcp-forgejo-tools')):
    pool_srv, pool_tc = (inf_srv, inf_tc) if srv == 'mcp-forgejo-readonly' else (dev_srv, dev_tc)
    if srv not in pool_srv:
        bad('t2: no MCPServer %s in the render (%s) — C02 AC2' % (srv, sorted(pool_srv)))
    ref = (pool_srv[srv].get('toolConfigRef') or {})
    if (ref or {}).get('name') != tc:
        bad('t2: %s.toolConfigRef is %r, expected %r — the chart renders the ref only when toolsFilter is set' % (srv, ref, tc))
    if tc not in pool_tc:
        bad('t2: no MCPToolConfig %s in the render — a dangling toolConfigRef would break the server at startup' % tc)
if 'mcp-global-forgejo' not in inf_srv:
    bad('t2: no MCPServer mcp-global-forgejo in the infra render (%s) — C05 renames the write-tier object (client global-forgejo, object mcp- + key)' % sorted(inf_srv))
if 'toolConfigRef' in inf_srv['mcp-global-forgejo']:
    bad('t2: mcp-global-forgejo carries a toolConfigRef — the write tier ships unfiltered (DECISIONS 2026-12-11; C05 AC1 keeps the no-filter posture through the rename)')
got_ro = [str(x) for x in ((inf_tc.get('mcp-forgejo-readonly-tools') or {}).get('toolsFilter') or [])]
if got_ro != read73:
    bad('t2: the RENDERED mcp-forgejo-readonly-tools holds %d names, expected the contract 73 in order' % len(got_ro))
got_dev = [str(x) for x in ((dev_tc.get('mcp-forgejo-tools') or {}).get('toolsFilter') or [])]
if len(got_dev) != 69:
    bad('t2: the RENDERED mcp-forgejo-tools holds %d names, expected 69' % len(got_dev))
ok('t2: rendered MCPToolConfigs carry the 73/69 sets and the servers reference them; admin has no toolConfigRef (C02 AC2)')
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t2r-count")))
  else
    exit 1
  fi
fi

# --- t3: the noIngress opt-out on the shared ingress (C02 AC3) -------------------
if want t3; then
  if python3 - "$PRELUDE" "$INFRA_VALUES" "$MCP_RECIPE" "$HIVETOOLS_CHART/values.yaml" \
      "$INGRESS_TEMPLATE" "$WORK/t3v-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
infra_f, recipe, hive_values, ing_tpl, count_file = sys.argv[2:7]
e = ((load(infra_f).get('hivetools') or {}).get('mcp') or {}).get('global-forgejo')
if not isinstance(e, dict):
    bad('t3: infra hivetools.mcp.global-forgejo is absent (C05 renames the entry; red until C05 lands)')
if 'noIngress' in e:
    bad('t3: global-forgejo.noIngress is %r, expected the key ABSENT — C05 (owner ruling 2026-12-12) exposes the write tier on the shared mcp-multi-server-ingress; the opt-out itself stays chart-supported for future use, used by nothing today' % (e.get('noIngress'),))
if 'noIngress' not in open(ing_tpl).read():
    bad('t3: %s never mentions noIngress — the ingress template still routes EVERY enabled entry, which is the auto-exposure RESEARCH Q5 names' % ing_tpl)
if 'noIngress' not in open(recipe).read():
    bad('t3: %s carries no noIngress doc line — the MCP recipe file is this flag\'s documentation home (C02 Task)' % recipe)
if 'noIngress' not in open(hive_values).read():
    bad('t3: %s does not document noIngress in its header (C02 Task)' % hive_values)
ok('t3: the entry opts out of nothing (C05 exposure), the ingress template still implements the flag, and both doc homes name it (C02 AC3, C05 AC1)')
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t3v-count")))
  else
    exit 1
  fi
fi
if want t3 && [ -n "$hive_render_infra" ] && [ -n "$hive_render_dev" ]; then
  if python3 - "$PRELUDE" "$hive_render_infra" "$hive_render_dev" "$WORK/t3r-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
import yaml
r_infra, r_dev, count_file = sys.argv[2:5]


def paths(path):
    ings = [d for d in yaml.safe_load_all(open(path)) if d
            and d.get('kind') == 'Ingress'
            and (d.get('metadata') or {}).get('name') == 'mcp-multi-server-ingress']
    if len(ings) != 1:
        bad('t3: expected exactly one mcp-multi-server-ingress, got %d' % len(ings))
    out = {}
    for r in ((ings[0].get('spec') or {}).get('rules') or []):
        for p in ((r.get('http') or {}).get('paths') or []):
            out[(p or {}).get('path')] = ((p.get('backend') or {}).get('service') or {})
    return out


inf = paths(r_infra)
if '/forgejo-readonly' not in inf:
    bad('t3: infra ingress has no /forgejo-readonly path (%s) — the read tier must be reachable at mcp.infra.<domain>/forgejo-readonly' % sorted(inf))
if '/forgejo-admin' in inf:
    bad('t3: infra ingress routes /forgejo-admin — the retired tier name is back on the shared ingress; C05 renamed the write tier to global-forgejo and NO surface may still name the old key (C05 AC1 AC8)')
if '/global-forgejo' not in inf:
    bad('t3: infra ingress has no /global-forgejo path (%s) — with noIngress dropped the chart path==key rule must publish the exposed write tier at /global-forgejo (C05 AC1)' % sorted(inf))
if inf.get('/forgejo-readonly', {}).get('name') != 'mcp-mcp-forgejo-readonly-proxy':
    bad('t3: /forgejo-readonly backend is %r, expected mcp-mcp-forgejo-readonly-proxy (ToolHive proxy service naming)' % inf.get('/forgejo-readonly'))
if inf.get('/global-forgejo', {}).get('name') != 'mcp-mcp-global-forgejo-proxy':
    bad('t3: /global-forgejo backend is %r, expected mcp-mcp-global-forgejo-proxy (ToolHive proxy service naming on the renamed object)' % inf.get('/global-forgejo'))
dev = paths(r_dev)
if '/forgejo' not in dev:
    bad('t3: dev ingress has no /forgejo path (%s)' % sorted(dev))
if dev.get('/forgejo', {}).get('name') != 'mcp-mcp-forgejo-proxy':
    bad('t3: /forgejo backend is %r, expected mcp-mcp-forgejo-proxy' % dev.get('/forgejo'))
ok('t3: infra ingress carries /forgejo-readonly AND the C05-exposed /global-forgejo (proxy backends pinned), never the retired /forgejo-admin; dev carries /forgejo (C02 AC3, C05 AC1)')
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t3r-count")))
  else
    exit 1
  fi
fi

# --- t4: secrets[] -> ExternalSecret -> bitwarden-login parity (C02 AC2 AC6) -----
if want t4; then
  for f in "$INFRA_UMB/templates/secret-forgejo-mcp-readonly.yaml" \
           "$INFRA_UMB/templates/secret-forgejo-mcp-admin.yaml" \
           "$DEV_UMB/templates/secret-forgejo-mcp-dev-token.yaml"; do
    [ -f "$f" ] || fail "t4: $f does not exist — one ExternalSecret template per instance is C02's task (C02 AC6)"
  done
  if [ -n "$umb_infra" ] && [ -n "$umb_dev" ] && [ -n "$hive_render_infra" ] && [ -n "$hive_render_dev" ]; then
    if python3 - "$PRELUDE" "$umb_infra" "$umb_dev" "$hive_render_infra" "$hive_render_dev" \
        "$TEST_UUID" "$SECRET_RO" "$SECRET_AD" "$SECRET_DEV" "$WORK/t4-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
import yaml
r_infra, r_dev, hr_infra, hr_dev, uuid, sec_ro, sec_ad, sec_dev, count_file = sys.argv[2:11]


def by_kind(path, kind):
    out = {}
    for d in yaml.safe_load_all(open(path)):
        if d and d.get('kind') == kind:
            out[(d.get('metadata') or {}).get('name')] = d
    return out


def check_es(available, label, name):
    es = available.get(name)
    if es is None:
        bad('t4: no ExternalSecret named %s in the %s umbrella render (%s) — the MCPServer would mount a Secret nothing writes (C02 AC6)' % (name, label, sorted(available)))
    if (es.get('metadata') or {}).get('namespace') != 'default':
        bad('t4: %s namespace is %r, expected default (spec.secrets resolve same-namespace only)' % (name, (es.get('metadata') or {}).get('namespace')))
    spec = es.get('spec') or {}
    target = spec.get('target') or {}
    if target.get('name') != name:
        bad('t4: %s target.name is %r, expected %r (the MCPServer secrets[].name must equal it)' % (name, target.get('name'), name))
    if target.get('creationPolicy') != 'Owner':
        bad('t4: %s target.creationPolicy is %r, expected Owner (the grafana exemplar shape)' % (name, target.get('creationPolicy')))
    if target.get('deletionPolicy') != 'Delete':
        bad('t4: %s target.deletionPolicy is %r, expected Delete (C02 AC6)' % (name, target.get('deletionPolicy')))
    data = spec.get('data') or []
    if len(data) != 1:
        bad('t4: %s has %d data entries, expected exactly 1 (one key, one token)' % (name, len(data)))
    d0 = data[0]
    store = (((d0.get('sourceRef') or {}).get('storeRef') or {}).get('name'))
    if store != 'bitwarden-login':
        bad('t4: %s store is %r, expected bitwarden-login — Path B (the repo runs the bw-serve webhook stores; RESEARCH Q4)' % (name, store))
    rr = d0.get('remoteRef') or {}
    if rr.get('property') != 'password':
        bad('t4: %s remoteRef.property is %r, expected password (the LOGIN item carries the PAT)' % (name, rr.get('property')))
    if rr.get('key') != uuid:
        bad('t4: %s remoteRef.key is %r, expected the injected test UUID — the item id flows from bitwardenIds, never from a literal in the template (C02 AC5)' % (name, rr.get('key')))
    if d0.get('secretKey') != 'token':
        bad('t4: %s secretKey is %r, expected token (the MCPServer secrets[].key)' % (name, d0.get('secretKey')))
    ok('t4: ExternalSecret %s — bitwarden-login/password, target %s, deletionPolicy Delete, key from bitwardenIds (C02 AC2 AC6)' % (name, name))


check_es(by_kind(r_infra, 'ExternalSecret'), 'infra', sec_ro)
check_es(by_kind(r_infra, 'ExternalSecret'), 'infra', sec_ad)
check_es(by_kind(r_dev, 'ExternalSecret'), 'dev', sec_dev)

for path, sec_map in ((hr_infra, (('mcp-forgejo-readonly', sec_ro), ('mcp-global-forgejo', sec_ad))),
                      (hr_dev, (('mcp-forgejo', sec_dev),))):
    servers = by_kind(path, 'MCPServer')
    for srv, sec in sec_map:
        if srv not in servers:
            bad('t4: no MCPServer %s in the hivetools render (C02 AC2)' % srv)
        spec = servers[srv].get('spec') or {}
        names = [(s or {}).get('name') for s in (spec.get('secrets') or [])]
        if names != [sec]:
            bad('t4: %s secrets names %r, expected [%r] — the mount and the ExternalSecret target must cross-match' % (srv, names, sec))
ok('t4: rendered MCPServer secrets[] cross-match the ExternalSecret targets for all three instances (C02 AC2)')
count_out(OK_N, count_file)
PY
    then
      checks=$((checks + $(cat "$WORK/t4-count")))
    else
      exit 1
    fi
  else
    skip "t4: the umbrella or hivetools renders were not available (no helm or unreachable chart repos); the ExternalSecret parity leg did not run"
  fi
fi

# --- t5: sentinel<->UUID parity + token hygiene (C02 AC5) ------------------------
if want t5; then
  if python3 - "$PRELUDE" "$INFRA_VALUES" "$INFRA_CV" "$DEV_VALUES" "$DEV_CV" \
      "$SECRET_RO" "$SECRET_AD" "$SECRET_DEV" "$WORK/t5-count" <<'PY'
import re
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
infra_v, infra_cv, dev_v, dev_cv, sec_ro, sec_ad, sec_dev, count_file = sys.argv[2:10]
SENTINEL = 'OVERRIDE_VIA_CUSTOM_VALUES'
UUID_RE = re.compile(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$')


def sentinels(vals, key):
    """(home, value) pairs where the key could live: the umbrella top-level
    bitwardenIds (the gpu grafana exemplar) or hivetools.bitwardenIds (the plan's
    AC5 wording). Whichever home the values file uses, the SAME home in
    custom-values must carry the UUID."""
    v = load(vals)
    out = {}
    top = v.get('bitwardenIds') or {}
    hive = ((v.get('hivetools') or {}).get('bitwardenIds')) or {}
    if key in top:
        out['bitwardenIds'] = top[key]
    if key in hive:
        out['hivetools.bitwardenIds'] = hive[key]
    return out


for label, vfile, cvfile, keys in (('infra', infra_v, infra_cv, (sec_ro, sec_ad)),
                                   ('dev', dev_v, dev_cv, (sec_dev,))):
    cv = load(cvfile)
    cvs = {'bitwardenIds': cv.get('bitwardenIds') or {},
           'hivetools.bitwardenIds': ((cv.get('hivetools') or {}).get('bitwardenIds')) or {}}
    for key in keys:
        found = sentinels(vfile, key)
        if not found:
            bad('t5: %s declares no %s sentinel under bitwardenIds or hivetools.bitwardenIds — the ExternalSecret would resolve nothing (C02 AC5)' % (vfile, key))
        for home, value in found.items():
            if value != SENTINEL:
                bad('t5: %s %s.%s is %r, expected the %s sentinel — real UUIDs live only in custom-values (Hard rule)' % (vfile, home, key, value, SENTINEL))
            got = cvs[home].get(key)
            if got is None:
                bad('t5: %s has no %s.%s slot for the sentinel in %s — the item id would deploy unresolved (C02 AC5)' % (cvfile, home, key, vfile))
            if got == SENTINEL:
                bad('t5: %s %s.%s still carries the sentinel — the owner leg (OQ-5/OQ-9) has not supplied this UUID, so C02 cannot close' % (cvfile, home, key))
            if not UUID_RE.match(str(got)):
                bad('t5: %s %s.%s is %r, expected a Bitwarden item UUID' % (cvfile, home, key, got))
        ok('t5: %s %s sentinel<->UUID parity 1:1 in the same values home (C02 AC5)' % (label, key))

# Hygiene: no token-shaped literal on a forgejo token key in the touched files.
# A Forgejo PAT is an opaque ~40-char string; the sentinel and a UUID are the only
# legal values there (the real token lives in Bitwarden).
allowed = re.compile(r'^(OVERRIDE_VIA_CUSTOM_VALUES|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$')
tokenish = re.compile(r'^[A-Za-z0-9_\-]{30,}$')
for path in (infra_v, infra_cv, dev_v, dev_cv):
    for i, line in enumerate(open(path), 1):
        if 'forgejo-mcp' not in line or line.lstrip().startswith('#') or '{{' in line:
            continue
        _, _, rhs = line.partition(':')
        rhs = rhs.strip().strip('"\'')
        if not rhs or allowed.match(rhs):
            continue
        if tokenish.match(rhs):
            bad('t5: %s:%d carries a token-shaped literal on a forgejo key (%s…) — never commit a secret (C02 AC5)' % (path, i, rhs[:12]))
ok('t5: no token-shaped literal on any forgejo key in the touched values files (C02 AC5)')
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t5-count")))
  else
    exit 1
  fi
fi

# --- t6: rendered podTemplateSpec (C02 AC2) -------------------------------------
if want t6; then
  if [ -n "$hive_render_infra" ] && [ -n "$hive_render_dev" ]; then
    if python3 - "$PRELUDE" "$hive_render_infra" "$hive_render_dev" "$WORK/t6-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
import yaml
r_infra, r_dev, count_file = sys.argv[2:5]


def servers(path):
    out = {}
    for d in yaml.safe_load_all(open(path)):
        if d and d.get('kind') == 'MCPServer':
            out[(d.get('metadata') or {}).get('name')] = d.get('spec') or {}
    return out


def check(pool, name):
    if name not in pool:
        bad('t6: no MCPServer %s in the render (%s) — C02 AC2' % (name, sorted(pool)))
    e = pool[name]
    pt = e.get('podTemplateSpec') or {}
    spec = pt.get('spec') or {}
    conts = spec.get('containers') or []
    mcp = next((c for c in conts if (c or {}).get('name') == 'mcp'), None)
    if mcp is None:
        bad('t6: %s podTemplateSpec has no container named mcp (%s) — the operator attaches to the container named mcp' % (name, [(c or {}).get('name') for c in conts]))
    ns = spec.get('nodeSelector') or {}
    if ns.get('kubernetes.io/arch') != 'amd64':
        bad('t6: %s nodeSelector is %r, expected kubernetes.io/arch: amd64 — the image manifest is single-arch amd64 (RESEARCH Q2)' % (name, ns))
    sc = mcp.get('securityContext') or {}
    for k, want_v in (('runAsNonRoot', True), ('runAsUser', 65532), ('runAsGroup', 65532),
                      ('allowPrivilegeEscalation', False), ('readOnlyRootFilesystem', True)):
        if sc.get(k) != want_v:
            bad('t6: %s mcp securityContext %s is %r, expected %r (the image runs as uid 65532 with HOME=/tmp)' % (name, k, sc.get(k), want_v))
    caps = [str(c).upper() for c in ((sc.get('capabilities') or {}).get('drop') or [])]
    if 'ALL' not in caps:
        bad('t6: %s mcp capabilities.drop is %r, expected ALL' % (name, caps))
    mounts = mcp.get('volumeMounts') or []
    tmp = [m for m in mounts if (m or {}).get('mountPath') == '/tmp']
    if not tmp:
        bad('t6: %s mcp container mounts %s, expected /tmp — readOnlyRootFilesystem with HOME=/tmp needs a writable /tmp' % (name, [(m or {}).get('mountPath') for m in mounts]))
    vols = (spec.get('volumes') or []) + (e.get('volumes') or [])
    empty = {(v or {}).get('name') for v in vols if (v or {}).get('emptyDir') is not None}
    if (tmp[0] or {}).get('name') not in empty:
        bad('t6: %s /tmp mount %r is not backed by an emptyDir volume (%s)' % (name, (tmp[0] or {}).get('name'), sorted(empty)))
    ok('t6: %s renders the mcp container on amd64, uid 65532, hardened, with an emptyDir /tmp (C02 AC2)' % name)


check(servers(r_infra), 'mcp-forgejo-readonly')
check(servers(r_infra), 'mcp-global-forgejo')
check(servers(r_dev), 'mcp-forgejo')
count_out(OK_N, count_file)
PY
    then
      checks=$((checks + $(cat "$WORK/t6-count")))
    else
      exit 1
    fi
  else
    skip "t6: no hivetools render available (no helm or unreachable OCI registry); the podTemplateSpec leg did not run"
  fi
fi

# --- t7: the admin NetworkPolicy (C02 AC6) --------------------------------------
if want t7; then
  [ -f "$INFRA_UMB/templates/netpol-mcp-global-forgejo.yaml" ] ||
    fail "t7: $INFRA_UMB/templates/netpol-mcp-global-forgejo.yaml does not exist (C05 renames the netpol file to the object name; C02 AC6, C05 AC4)"
  if [ -n "$umb_infra" ]; then
    if python3 - "$PRELUDE" "$umb_infra" "$WORK/t7-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
import yaml
r_infra, count_file = sys.argv[2:4]
nps = [d for d in yaml.safe_load_all(open(r_infra)) if d and d.get('kind') == 'NetworkPolicy']
forge = [d for d in nps if 'forgejo' in ((d.get('metadata') or {}).get('name') or '')]
if len(forge) != 1:
    bad('t7: expected exactly one forgejo NetworkPolicy in the infra umbrella render, found %d of %d total' % (len(forge), len(nps)))
np = forge[0]
name = (np.get('metadata') or {}).get('name')
if name != 'global-forgejo-mcp-proxy':
    bad('t7: the forgejo NetworkPolicy is named %r, expected global-forgejo-mcp-proxy — C05 renames object with the tier (file netpol-mcp-global-forgejo.yaml, AC4)' % name)
if (np.get('metadata') or {}).get('namespace') != 'default':
    bad('t7: %s namespace is %r, expected default (the MCPServer pods live in default)' % (name, (np.get('metadata') or {}).get('namespace')))
spec = np.get('spec') or {}
psel = (spec.get('podSelector') or {}).get('matchLabels') or {}
if not psel:
    bad('t7: %s podSelector is empty — a selector-less policy pins ingress for EVERY pod in the namespace, not the admin proxy' % name)
if psel.get('app.kubernetes.io/name') != 'mcpserver' or psel.get('toolhive-name') != 'mcp-global-forgejo':
    bad('t7: %s podSelector is %r, expected app.kubernetes.io/name=mcpserver + toolhive-name=mcp-global-forgejo — the operator labels proxy pods by the MCPServer OBJECT name, which C05 renamed (C02 AC6, C05 AC4)' % (name, psel))
if (spec.get('policyTypes') or []) != ['Ingress']:
    bad('t7: %s policyTypes is %r, expected exactly [Ingress]' % (name, spec.get('policyTypes')))
rules = spec.get('ingress') or []
if not rules:
    bad('t7: %s carries no ingress rules — with policyTypes Ingress that cuts the proxy off from every client' % name)
ports = [p for r in rules for p in (r.get('ports') or [])]
if not ports:
    bad('t7: %s ingress rules name no port — pin the proxyPort, not the whole pod' % name)
for p in ports:
    if p.get('port') != 8080 or str(p.get('protocol') or 'TCP') != 'TCP':
        bad('t7: %s admits %r, expected TCP 8080 (proxyPort) only' % (name, p))
froms = [f for r in rules for f in (r.get('from') or [])]
if not froms:
    bad('t7: %s has an unqualified ingress rule (no from) — that admits every pod in the namespace, which is not the belt this policy is (DECISIONS: the netpol is belt, never the boundary)' % name)
from_ns = sorted({str((((f or {}).get('namespaceSelector') or {}).get('matchLabels') or {}).get('kubernetes.io/metadata.name')) for f in froms})
if from_ns != ['default', 'kube-system']:
    bad('t7: %s from-legs resolve to namespaces %r, expected exactly [default, kube-system] — the shipped default-ns-only belt predates the C05 exposure; Traefik lives in kube-system and with the route published that leg is LOAD-BEARING, not optional (C05 AC4)' % (name, from_ns))
if len(froms) != 2:
    bad('t7: %s carries %d from-entries, expected the pair (default ns clients + kube-system Traefik), got %r (C05 AC4)' % (name, len(froms), froms))
ok('t7: %s pins the mcp-global-forgejo proxy pods by label, Ingress-only on TCP 8080, with the default+kube-system from-legs the published route needs (C02 AC6, C05 AC4)' % name)
count_out(OK_N, count_file)
PY
    then
      checks=$((checks + $(cat "$WORK/t7-count")))
    else
      exit 1
    fi
  else
    skip "t7: the infra umbrella render was not available (no helm or unreachable subchart repos); the NetworkPolicy leg did not run"
  fi
fi

# --- t10: the ToolHive operator bump (C02 AC8) ----------------------------------
if want t10; then
  if python3 - "$PRELUDE" "$HIVETOOLS_CHART/Chart.yaml" "$HIVETOOLS_CHART/Chart.lock" \
      "$OPERATOR_FLOOR" "$WORK/t10v-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
chart_f, lock_f, floor_s, count_file = sys.argv[2:6]
floor = tuple(int(p) for p in floor_s.split('.'))
ch = load(chart_f)
lock = load(lock_f)


def vtuple(s):
    parts = str(s).lstrip('v').split('+')[0].split('.')
    try:
        return tuple(int(p) for p in parts[:3])
    except ValueError:
        return None


deps = {d.get('name'): d for d in (ch.get('dependencies') or [])}
locked = {d.get('name'): d for d in (lock.get('dependencies') or [])}
for name in ('toolhive-operator', 'toolhive-operator-crds'):
    if name not in deps:
        bad('t10: %s declares no %s dependency (C02 AC8)' % (chart_f, name))
    v = vtuple(deps[name].get('version'))
    if v is None:
        bad('t10: %s pin is not an exact x.y.z: %r (C02 Notes: pin exact versions, never a range)' % (name, deps[name].get('version')))
    if v < floor:
        bad('t10: %s is pinned %s, below the %s floor the OQ-2 ruling requires — the tool filter strips the modern tools/list envelope until the operator carries the fix (RESEARCH Q3)' % (name, deps[name].get('version'), floor_s))
    if name not in locked:
        bad('t10: Chart.lock carries no %s entry — the lock is out of step with Chart.yaml, so a deploy-time dependency update would rewrite a committed file' % name)
    if str(locked[name].get('version')) != str(deps[name].get('version')):
        bad('t10: %s Chart.yaml pin %s != Chart.lock %s (C02 AC8: the lock must match the pins)' % (name, deps[name].get('version'), locked[name].get('version')))
ok('t10: Chart.yaml pins both toolhive deps >=%s and Chart.lock matches them (C02 AC8)' % floor_s)
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t10v-count")))
  else
    exit 1
  fi

  # The chart's own version line is CI's per-object-credit output (AGENTS.md Hard
  # rule): C02 bumps dependencies only. Baseline = main's copy when the ref exists.
  if git rev-parse --verify --quiet main >/dev/null 2>&1; then
    base_v=$(git show main:charts/hivetools/Chart.yaml | awk '/^version:/{print $2; exit}')
    now_v=$(awk '/^version:/{print $2; exit}' "$HIVETOOLS_CHART/Chart.yaml")
    if [ -z "$base_v" ] || [ "$base_v" != "$now_v" ]; then
      fail "t10: charts/hivetools version moved from main's '${base_v:-unreadable}' to '$now_v' — build-charts.yaml mints chart versions (never hand-bump); C02 bumps dependencies only (C02 AC8)"
    fi
    ok "t10: the chart's own version stays at main's $base_v (CI owns it) (C02 AC8)"
  else
    skip "t10: no local main ref in this checkout; the unchanged-chart-version leg did not run"
  fi

  if [ -n "$hive_render_infra" ]; then
    if python3 - "$PRELUDE" "$hive_render_infra" "$OPERATOR_FLOOR" "$WORK/t10r-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
import yaml
r_infra, floor_s, count_file = sys.argv[2:5]
floor = tuple(int(p) for p in floor_s.split('.'))


def vtuple(s):
    parts = str(s).lstrip('v').split('+')[0].split('.')
    try:
        return tuple(int(p) for p in parts[:3])
    except ValueError:
        return None


ds = [d for d in yaml.safe_load_all(open(r_infra)) if d]
deployments = [d for d in ds if d.get('kind') == 'Deployment']
op = [d for d in deployments if 'operator' in ((d.get('metadata') or {}).get('name') or '')]
if not op:
    bad('t10: no operator Deployment in the render (%s) — the bumped subchart stopped rendering it' % [((d.get('metadata') or {}).get('name')) for d in deployments])
imgs = [c.get('image') for d in op
        for c in ((((d.get('spec') or {}).get('template') or {}).get('spec')) or {}).get('containers') or []]
tags = [vtuple((i or '').rsplit(':', 1)[1]) for i in imgs if ':' in (i or '')]
tags = [t for t in tags if t]
if not tags:
    bad('t10: operator container images %r carry no parseable x.y.z tag' % imgs)
if max(tags) < floor:
    bad('t10: rendered operator image tag is %s, below the >=%s floor of the OQ-2 ruling' % ('.'.join(str(x) for x in max(tags)), floor_s))
ok('t10: rendered operator image tag %s clears the %s floor (C02 AC8)' % ('.'.join(str(x) for x in max(tags)), floor_s))
crds = {((d.get('metadata') or {}).get('name')): d for d in ds if d.get('kind') == 'CustomResourceDefinition'}
for cname in ('mcpservers.toolhive.stacklok.dev', 'mcptoolconfigs.toolhive.stacklok.dev'):
    if cname not in crds:
        bad('t10: CRD %s is missing from the render (%d CRDs present) — the crds subchart swap must keep shipping it (C02 AC8)' % (cname, len(crds)))
    vs = {v.get('name'): (v.get('served'), v.get('storage')) for v in ((crds[cname].get('spec') or {}).get('versions') or [])}
    if vs.get('v1beta1') != (True, True):
        bad('t10: %s v1beta1 is %r, expected (served=True, storage=True) — a storage-version flip would strand the live MCPServer/MCPToolConfig objects' % (cname, vs.get('v1beta1')))
    if vs.get('v1alpha1', (False, None))[0] is not True:
        bad('t10: %s no longer SERVES v1alpha1 (%r) — the measured pre-bump state serves both (RESEARCH Q3)' % (cname, vs))
ok('t10: CRDs still serve v1alpha1+v1beta1 with v1beta1 storage for mcpservers and mcptoolconfigs (C02 AC8)')
count_out(OK_N, count_file)
PY
    then
      checks=$((checks + $(cat "$WORK/t10r-count")))
    else
      exit 1
    fi
  else
    skip "t10: no hivetools render available; the operator-image and CRD legs did not run (pins and Chart.lock were still checked)"
  fi
fi

# =========================================================================
# C03 — the client side
# =========================================================================

# --- t8: the three client entries (C03 AC1) -------------------------------------
if want t8; then
  if python3 - "$PRELUDE" "$OC_CFG" "$WORK/t8-count" <<'PY'
import json
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
cfg_path, count_file = sys.argv[2:4]
servers = ((json.loads(strip_jsonc(open(cfg_path).read())).get('mcp') or {}).get('servers')) or {}
if not servers:
    bad('t8: %s has no mcp.servers envelope (C03 AC1)' % cfg_path)

WANT = (
    ('readonly-forgejo', 'https://mcp.infra.spencerslab.com/forgejo-readonly/mcp', False),
    ('global-forgejo', 'https://mcp.infra.spencerslab.com/global-forgejo/mcp', False),
    ('dev-forgejo', 'https://mcp.dev.scifi.farm/forgejo/mcp', False),
)
for name, url, disabled in WANT:
    e = servers.get(name)
    if not isinstance(e, dict):
        bad('t8: mcp.servers has no %s entry (C03 AC1 — until this lands the deployed endpoint has no client name)' % name)
    if e.get('type') != 'remote':
        bad('t8: %s.type is %r, expected remote' % (name, e.get('type')))
    if e.get('url') != url:
        bad('t8: %s.url is %r, expected %r' % (name, e.get('url'), url))
    if e.get('oauth') is not False:
        bad('t8: %s.oauth is %r, expected false — OpenCode arms OAuth by default on remote servers, and an armed client on a credential-free ToolHive endpoint walks into the 404 discovery trap this file documents' % (name, e.get('oauth')))
    if e.get('disabled') is not disabled:
        bad('t8: %s.disabled is %r, expected %r — after C05 NO forge entry ships disabled: the write tier is ingress-exposed and owner-enabled (ruling 2026-12-12); the retired admin-forgejo entry must be gone, not merely disabled (C05 AC2)' % (name, e.get('disabled'), disabled))
    if e.get('timeout') != {'catalog': 60000, 'execution': 60000}:
        bad('t8: %s.timeout is %r, expected {catalog: 60000, execution: 60000} (the fleet convention)' % (name, e.get('timeout')))
    if 'protocol' in e:
        bad('t8: %s carries a protocol key (%r) — the OQ-2 ruling fixed #6684 fleet-side with the operator bump, so the legacy workaround never ships (C03 AC1)' % (name, e.get('protocol')))
    ok('t8: client entry %s — remote, exact url, oauth:false, disabled=%r, fleet timeouts (C03 AC1)' % (name, disabled))
retired = sorted(n for n in servers if 'admin-forgejo' in n)
if retired:
    bad('t8: mcp.servers still carries the retired write-tier client name(s) %r — C05 is a FULL rename to global-forgejo; the old entry is absent, not disabled (C05 AC2)' % retired)
disabled_any = sorted(n for n, e in servers.items() if isinstance(e, dict) and e.get('disabled') is True and 'forgejo' in str(n))
if disabled_any:
    bad('t8: forge entries shipped disabled: %r — every forge client is enabled after C05 (the write tier rides a published route with disabled:false)' % disabled_any)
ok('t8: no retired admin-forgejo entry and no disabled forge entry — the C05 client posture (C05 AC2)')
with_protocol = [n for n, e in servers.items() if isinstance(e, dict) and 'protocol' in e]
if with_protocol:
    bad('t8: mcp.servers entries carrying a protocol key: %r — no client-side envelope workaround ships anywhere (DECISIONS 2026-12-11)' % with_protocol)
ok('t8: no mcp.servers entry carries a protocol key (the #6684 posture is fleet-side) (C03 AC1)')
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t8-count")))
  else
    exit 1
  fi
fi

# --- t9: the two-namespace naming law (C03 AC1) ---------------------------------
if want t9; then
  if python3 - "$PRELUDE" "$OC_CFG" "$INFRA_VALUES" "$DEV_VALUES" "$WORK/t9-count" <<'PY'
import json
import re
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
cfg_path, infra_f, dev_f, count_file = sys.argv[2:6]
servers = ((json.loads(strip_jsonc(open(cfg_path).read())).get('mcp') or {}).get('servers')) or {}
infra_keys = sorted(((load(infra_f).get('hivetools') or {}).get('mcp') or {}).keys())
dev_keys = sorted(((load(dev_f).get('hivetools') or {}).get('mcp') or {}).keys())
if not infra_keys or not dev_keys:
    bad('t9: no hivetools.mcp entries found (infra %r, dev %r) — red before C02' % (infra_keys, dev_keys))

# client name -> (cluster object name, expected host, which cluster's keys to check)
PAIRS = (
    ('readonly-forgejo', 'forgejo-readonly', 'mcp.infra.spencerslab.com', 'infra'),
    ('global-forgejo', 'global-forgejo', 'mcp.infra.spencerslab.com', 'infra'),
    ('dev-forgejo', 'forgejo', 'mcp.dev.scifi.farm', 'dev'),
)
for client, obj, host_want, cluster in PAIRS:
    e = servers.get(client)
    if not isinstance(e, dict):
        bad('t9: no %s client entry to compare against the cluster object names (C03 AC1)' % client)
    url = str(e.get('url') or '')
    m = re.match(r'^https://([^/]+)/([^/]+)/mcp$', url)
    if not m:
        bad('t9: %s.url %r is not the https://<host>/<path>/mcp ingress form' % (client, url))
    host, path = m.group(1), m.group(2)
    if path != obj:
        bad('t9: %s.url path is %r, expected the cluster object name %r — the ingress path IS the MCPServer name and the client name is only a client name (DECISIONS naming law)' % (client, path, obj))
    keys = dev_keys if cluster == 'dev' else infra_keys
    if obj not in keys:
        bad('t9: %s points at /%s/ but %s values carry no hivetools.mcp.%s (%s)' % (client, obj, cluster, obj, keys))
    if host != host_want:
        bad('t9: %s host is %r, expected %r' % (client, host, host_want))
    ok('t9: %s -> %s/%s/mcp matches the %s cluster object (C03 AC1)' % (client, host_want, obj, cluster))
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t9-count")))
  else
    exit 1
  fi
fi

# --- t11: agent grants + docs surface (C03 AC2 AC3 AC4) -------------------------
# Verdict cells, not greps: rows are inert unless the shipped last-match model
# answers them (the agent-perms A12/A24 discipline, reproduced here so wave 1 can
# keep running tests/agent-perms/surface.sh untouched).
if want t11; then
  cat >"$WORK/verdict.py" <<'PY'
import fnmatch
import re
import sys
import yaml


def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, '%s: no YAML frontmatter' % path
    fm = yaml.safe_load(m.group(1)) or {}
    # Sources nest under opencode:, the generated mirrors do not.
    return (fm.get('opencode') or {}).get('permissions') or fm.get('permissions') or []


def verdict(path, action):
    out = None
    for r in perms(path):
        a = str(r.get('action', ''))
        if action == a or fnmatch.fnmatch(action, a):
            out = r.get('effect')
    return out or 'deny'


mode, path, arg = sys.argv[1], sys.argv[2], sys.argv[3]
if mode == 'verdict':
    print(verdict(path, arg))
elif mode == 'count':
    print(sum(1 for r in perms(path) if str(r.get('action', '')) == arg))
elif mode == 'index':
    print(','.join(str(i) for i, r in enumerate(perms(path)) if str(r.get('action', '')) == arg))
elif mode == 'match':
    hit = ''
    for r in perms(path):
        a = str(r.get('action', ''))
        if arg == a or fnmatch.fnmatch(arg, a):
            hit = a
    print(hit)
else:
    print('verdict.py: unknown mode %r' % mode, file=sys.stderr)
    sys.exit(2)
PY
  verdict_of() { python3 "$WORK/verdict.py" verdict "$1" "$2"; }
  row_count() { python3 "$WORK/verdict.py" count "$1" "$2"; }
  row_index() { python3 "$WORK/verdict.py" index "$1" "$2"; }
  match_row() { python3 "$WORK/verdict.py" match "$1" "$2"; }

  coord_bad=""
  for f in "${COORD_SRC[@]}" "${COORD_GEN[@]}"; do
    [ -f "$f" ] || { coord_bad="$coord_bad $f(missing)"; continue; }
    [ "$(verdict_of "$f" readonly-forgejo_get_repo)" = allow ] || coord_bad="$coord_bad $f(readonly-forgejo_get_repo)"
    # ADDENDUM era (owner directive 2026-12-12, cf-197 addendum, commit
    # c66f6b1b8): the write tier rides each coord variant as an EXPLICIT
    # `global-forgejo*` allow row — reach is no longer only the wildcard
    # roles' family allow. The census law below keeps the row out of every
    # other lane; agent-board stays ungranted (no PR duty — Q2 posture);
    # agent-card-reconcile left the ungranted pair under AD-272 carrying only
    # the readonly-forgejo* read row. dev-forgejo stays DENIED to coords by design.
    [ "$(verdict_of "$f" global-forgejo_create_issue)" = allow ] || coord_bad="$coord_bad $f(global-forgejo_create_issue)"
    [ "$(match_row "$f" global-forgejo_create_issue)" = 'global-forgejo*' ] || coord_bad="$coord_bad $f(global-forgejo-not-explicit-row)"
    [ "$(verdict_of "$f" dev-forgejo_search_repos)" = deny ] || coord_bad="$coord_bad $f(dev-forgejo_search_repos)"
    [ "$(row_count "$f" 'readonly-forgejo*')" = "1" ] || coord_bad="$coord_bad $f(row-count)"
    [ "$(row_count "$f" 'global-forgejo*')" = "1" ] || coord_bad="$coord_bad $f(write-row-count)"
    # Position law (C03 Tasks, addendum-widened): BOTH forge rows ride with the
    # global-fleet family, far from the load-bearing push tail, and the write
    # row sits with its readonly sibling (never smuggled toward the tail).
    row_i=$(row_index "$f" 'readonly-forgejo*')
    gf_i=$(row_index "$f" 'global-forgejo*')
    fleet_i=$(row_index "$f" 'global-searxng*')
    if [ -z "$row_i" ] || [ -z "$fleet_i" ] || [ -z "$gf_i" ]; then
      coord_bad="$coord_bad $f(no-anchor)"
    elif [ "${row_i%%,*}" -lt "${fleet_i%%,*}" ] || [ "${gf_i%%,*}" -lt "${row_i%%,*}" ]; then
      coord_bad="$coord_bad $f(fleet-block-order)"
    fi
  done
  [ -z "$coord_bad" ] ||
    fail "t11: coord-family grant cells wrong:$coord_bad — want exactly one readonly-forgejo* allow AND one global-forgejo* allow (owner directive 2026-12-12), both in the fleet block, dev-forgejo DENY, on all four coord variants' sources AND mirrors (C03 AC2, C05 AC5 AC6 as amended)"
  ok "t11: all four coord variants (sources + mirrors) answer readonly-forgejo_get_repo ALLOW, global-forgejo_create_issue ALLOW via the explicit row, dev-forgejo_search_repos DENY, one row each, in the fleet block (addendum era, owner directive 2026-12-12)"

  wild_bad=""
  for role in "${WILDCARD_ROLES[@]}"; do
    f=".rulesync/subagents/$role.md"
    [ -f "$f" ] || { wild_bad="$wild_bad $role(missing)"; continue; }
    [ "$(verdict_of "$f" readonly-forgejo_get_repo)" = allow ] || wild_bad="$wild_bad $role(readonly)"
    [ "$(verdict_of "$f" dev-forgejo_search_repos)" = allow ] || wild_bad="$wild_bad $role(dev)"
    # C05 AC6: the renamed tier's reach RIDES THE FAMILY — the match row the
    # shipped last-match model decides on must be the generic `global*` allow,
    # proving no per-server global-forgejo row was needed or added.
    [ "$(verdict_of "$f" global-forgejo_create_issue)" = allow ] || wild_bad="$wild_bad $role(global-forgejo-not-allow)"
    # AD-296 C13 repair: agent-test's C10 grant landed an EXPLICIT
    # global-forgejo* row after the family row (AC1's forge read+write rows) —
    # the coverage proof is the verdict allow above; the route label accepts
    # the family row OR the sanctioned per-server write row. A narrowed
    # wildcard still reddens (neither label matches allow).
    mrow="$(match_row "$f" global-forgejo_create_issue)"
    { [ "$mrow" = 'global*' ] || [ "$mrow" = 'global-forgejo*' ]; } || wild_bad="$wild_bad $role(global-match-route)"
    # The admin* deny row stays as posture even though no admin-prefixed server
    # exists after C05 — the retired name must still answer deny by row, not by
    # fallback. AD-296 C02/C03 exception: the `admin` AGENT's admin* row is
    # ask by design (its whole purpose is the admin* tier at ask, C02 AC3) —
    # the deny-posture check applies to every OTHER role.
    if [ "$role" = admin ]; then
      [ "$(verdict_of "$f" admin-forgejo_create_issue)" = ask ] || wild_bad="$wild_bad $role(admin-ask-posture)"
    else
      [ "$(verdict_of "$f" admin-forgejo_create_issue)" = deny ] || wild_bad="$wild_bad $role(admin)"
      [ "$(match_row "$f" admin-forgejo_create_issue)" = 'admin*' ] || wild_bad="$wild_bad $role(admin-deny-row-missing)"
    fi
  done
  [ -z "$wild_bad" ] ||
    fail "t11: wildcard-role coverage broken:$wild_bad — the 12 live roles' (13 measured pre-Q-A) readonly*/dev*/global* allows and the admin* deny row already cover the renamed tier (EXPLORE §2.1, C05 AC6); a break here means a wildcard was narrowed, the global* family row was lost, or a per-server row was added ahead of the family match"
  ok "t11: the 12 live wildcard roles (13 measured pre-Q-A) cover readonly-forgejo/dev-forgejo (allow), global-forgejo ALLOW via the global* family row (route asserted — no per-server row on any wildcard lane, census below) and the admin* deny row stands (C03 AC2, C05 AC6, addendum era)"

  stray=$(grep -rn 'admin-forgejo' .rulesync/subagents/ .opencode/agents/ 2>/dev/null || true)
  [ -z "$stray" ] || { printf '%s\n' "$stray" >&2; fail "t11: an admin-forgejo grant row or mention exists above — the retired write-tier name must be gone from every agent surface (the admin* baseline deny plus the AGENTS.md explicit-confirmation gate stay) (C03 AC2, C05 AC8)"; }
  # ADDENDUM census (owner directive 2026-12-12; replaces C05 AC5's zero-mention
  # law, which the directive superseded): the per-server write row exists in
  # EXACTLY the five coord variants' 10 files (AD-379 C04: agent-dep-coord
  # joins — owner ruling Q5's fifth variant carries the fleet grant). Any
  # other file gaining a
  # global-forgejo mention (a wildcard lane, agent-board, agent-card-reconcile,
  # the remaining 16 lanes) reddens, and so does any missing coord file — the
  # census is the needle, kept exact, never a blanket allow.
  gf_census=$(grep -rl 'global-forgejo' .rulesync/subagents/ .opencode/agents/ 2>/dev/null | LC_ALL=C sort || true)
  # AD-296 C13 re-pin: C10's landing (AC1: forge read+write MCP rows) put the
  # sanctioned per-server write row on agent-test too — the census is the
  # coord family PLUS the test carrier, sources+mirrors, exact as before.
  gf_want=$( { printf '%s\n' "${COORD_SRC[@]}" "${COORD_GEN[@]}" .rulesync/subagents/agent-test.md .opencode/agents/agent-test.md; } | LC_ALL=C sort )
  if [ "$gf_census" != "$gf_want" ]; then
    printf 'got:\n%s\nwant (exactly the five coord variants, sources+mirrors):\n%s\n' "$gf_census" "$gf_want" >&2
    fail "t11: the global-forgejo census escaped the sanctioned set — C05 AC5's addendum census (owner directive 2026-12-12) + AD-296 C10's test carrier: exactly the four coord variants' 8 files plus agent-test source+mirror carry the row; any other lane gaining per-server forge write reach, or a sanctioned file losing it, reddens here"
  fi
  dev_stray=$( { grep -rln 'dev-forgejo\*' "${COORD_SRC[@]}" "${COORD_GEN[@]}" 2>/dev/null || true; } | sort -u)
  [ -z "$dev_stray" ] || { printf '%s\n' "$dev_stray" >&2; fail "t11: a coord source carries a dev-forgejo* row — the coords keep only what the Deployment check needs (prod-forge PR/CI reads), the way dev-boards stays board-trio-only (DECISIONS) (C03 AC2)"; }
  for f in "${BOARDS_ONLY[@]}"; do
    if grep -q 'forgejo' "$f"; then
      fail "t11: $f grew a forgejo row — agent-board stays dev-boards*-only (EXPLORE §2.1; agent-card-reconcile left this pair under AD-272 with its sanctioned readonly-forgejo* read row)"
    fi
  done
  ok "t11: no admin-forgejo row anywhere, global-forgejo rows confined to the coord-family census above, no dev-forgejo row on the coords, board row unchanged (AD-272 era: the reconciler's read row rides the sanctioned grant, not this arm) (C03 AC2, C05 AC5)"

  if python3 - "$PRELUDE" "$RULES" "$PERMS" "$WORK/t11d-count" <<'PY'
import sys
exec(compile(open(sys.argv[1]).read(), sys.argv[1], 'exec'))
rules_f, perms_f, count_file = sys.argv[2:5]
rules = open(rules_f).read()
for row in ('readonly-forgejo', 'global-forgejo', 'dev-forgejo'):
    if row not in rules:
        bad('t11: %s MCP-server table has no %s row (C03 Task + C05 AC7: the table documents the renamed write tier; AGENTS.md regenerates from here)' % (rules_f, row))
ok('%s MCP table names all three forgejo servers (readonly-forgejo, global-forgejo, dev-forgejo) (C03 AC2 AC4, C05 AC7)' % rules_f)

perms_txt = open(perms_f).read()
# ADDENDUM-era matrix census (Q-A renamed the coord family; the owner directive
# of 2026-12-12 grew the block to eight rows). The four VARIANT rows must all
# stand and each must name BOTH forge rows; the retired alias rows must be ABSENT
# (third-face discipline: a `| coord |` row reappearing with no source behind it
# is the stale-present-tense class, same law tests/wekan-mcp/board-context.sh t4 pins).
# AD-379 C04 + AD-380 C05 (landed): the matrix carries the FIVE variant rows
# (the converted local-coord + dep-coord joined the Q-A four).
VAR5 = ('coord-local', 'coord-pr', 'local-coord', 'board-coord-pr', 'dep-coord')
cells = [l for l in perms_txt.splitlines()
         if l.startswith('| ') and len(l.split('|')) > 1 and l.split('|')[1].strip() in VAR5]
if len(cells) != 5:
    bad('t11: %s role matrix carries %d of the five coord-variant rows (want 5 — AD-379 C04 + AD-380 C05 era)' % (perms_f, len(cells)))
# AD-379 C04 reference-carry: the dep-coord cell references the canonical
# coord-local cell's fleet grant ("coord-local's eight-row fleet grant") —
# the same carry discipline board-context t4 and kickoff w5 pin: a cell that
# names a NAMED, carrying cell inherits its fact. The canonical cell must
# itself carry the rows (checked below); an invented reference reddens.
named = {l.split('|')[1].strip() for l in cells
         if all(r in l for r in ('readonly-forgejo', 'global-forgejo'))}
for line in cells:
    role = line.split('|')[1].strip()
    carries = all(row in line for row in ('readonly-forgejo', 'global-forgejo'))
    if not carries:
        ref = next((v for v in named if v != role and (f"{v}'s" in line or f"as {v}" in line.lower())), None)
        if not ref:
            bad('t11: the %s MCP cell never mentions readonly-forgejo/global-forgejo and names no carrying cell — the matrix moves in the same commit as the permission block (the drift law; the write row joined it per the owner directive of 2026-12-12) (C03 AC4, addendum)' % role)
alias = [l for l in perms_txt.splitlines() if l.startswith('| coord |') or l.startswith('| board-coord |')]
if alias:
    bad('t11: %s still carries retired-alias matrix row(s) %s — Q-A retired the alias sources; a row without a source is the stale-present-tense class' % (perms_f, [l.split('|')[1].strip() for l in alias]))
ok('%s: all four coord-variant matrix rows carry the seventh AND eighth explicit forge rows; alias rows absent (C03 AC4, addendum era)' % perms_f)
if not any(l.startswith('- **2026-12-1') and 'forgejo' in l for l in perms_txt.splitlines()):
    bad('t11: %s has no dated drift entry naming the forgejo grants (C03 Task: "dated drift entry")' % perms_f)
ok('%s carries the dated forgejo drift entry (C03 AC4)' % perms_f)

agents_txt = open('AGENTS.md').read()
missing = [r for r in ('readonly-forgejo', 'global-forgejo', 'dev-forgejo') if r not in agents_txt]
if missing:
    bad('AGENTS.md MCP table is missing %r — the generated surface is stale against %s (C05 renames the admin-forgejo row to global-forgejo and regenerates); regenerate and commit together (Hard rule) (C03 AC3, C05 AC7)' % (missing, rules_f))
ok('AGENTS.md (generated) carries the three forgejo MCP table rows incl. the renamed global-forgejo tier (C03 AC3, C05 AC7)')
count_out(OK_N, count_file)
PY
  then
    checks=$((checks + $(cat "$WORK/t11d-count")))
  else
    exit 1
  fi
fi

# A successful run is the only moment the /tmp workspace can go — a failed run
# keeps it so every "log kept at" pointer still resolves.
rm -rf "$WORK"

printf 'PASS: forgejo-mcp contract checks (%d ok)\n' "$checks"
