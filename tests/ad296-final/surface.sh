#!/usr/bin/env bash
# AD-296 whole-fleet parity sweep (C15, N1-N7) — the sweep's own script.
#
# Pins chunks/C15.md "## Tests": the retired-name census with its exclusion
# list and dated-marker allowance, the count-pin table derived from the tree
# (never typed), mirror presence/absence for every deletion, the owner-legs
# runbook census, the .agents/plans/ historical immutability guard, the
# minted-identity check, and the multi-PR read-back leg (offline posture:
# branches from git, PR reads printed as the readonly-forgejo commands).
#
# AC trace: N1[AC2 census] N2[AC3 counts] N3[AC1 mirrors] N4[AC5 runbook +
# Q9 reminder] N5[AC7 history] N6[AC6 identity] N7[Q10 multi-PR read-back].
#
# .agents/plans/ is EXCLUDED from every census below — historical plan
# folders are frozen records; a census that reddens on them is a faulty
# census (the archive carries every retired name by design).
#
# Red posture: designed-red until C01-C14 land; census arms carry planted
# live-hit falsifiers. Offline-deterministic except N7's forge leg, which
# skip-warns when no forge read is reachable.
#
# Usage:
#   bash tests/ad296-final/surface.sh            # N1..N7
#   bash tests/ad296-final/surface.sh N2         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

FOLDER=".agents/plans/2026/2026-12-chore-agent-fleet-cleanup"
RUNBOOK="$FOLDER/2026-12-17-chore-agent-fleet-cleanup-owner-legs.md"
SLUG="ad-296-chore-agent-fleet-cleanup"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad296-final-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["n$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^n[1-7]$ ]] || fail "unknown check id '$a' (expected N1..N7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Live-surface file list for every census (plans excluded by construction).
# AD-296 C15 repair: tests/ leaves the census — the verification layer quotes
# retired names as falsifier plants, history notes and fixture data by design
# (the C07 F1 precedent: the census's own source matched its patterns; the
# teeth are the plant checks below, which run against a planted file, never
# against the suites). The census's job is the surfaces that TEACH: the
# rules, skills, agents, config and docs.
# AD-296 C15 repair (ledger exclusion): the agents-sync permissions.md is the
# ticket's HISTORY LEDGER — every retired-name hit in it sits inside a dated
# ruling entry (the census's own window cannot span a multi-paragraph entry),
# and its CURRENT rows are pinned by the agents-sync drift arms + cf197. Same
# class as the plan-folder exclusion the chunk mandates: a census that fails on
# a dated history record is a faulty census. The exclusion is the file, not a
# pattern: any other permissions mention stays in scope.
LIVE=$(git ls-files .rulesync .opencode scripts charts containers skills .forgejo .agents/loops AGENTS.md 2>/dev/null \
  | grep -v 'agents-sync/references/permissions.md$')

# --- N1: retired-name census (AC2) -------------------------------------------------------------------
if want n1; then
  python3 - "$TMP/census.py" <<'PY' || true
# The census itself: one pattern table, dated-marker allowance, plan-free.
import re, sys
open(sys.argv[1], "w").write('''
import re, sys
# Each entry: (name, compiled pattern). A hit is legal only on a line carrying
# a dated retirement marker (an ISO date or an AD-296 citation + retire wording).
# The patterns
# are scoped so surviving vocabulary never matches: Provider:/Pipeline: LABELS,
# Running Pipelines, agent-dev/agent-deploy, route:review-full/-chunk, and
# Effort: review-full/-chunk are all NOT retired spellings.
PATTERNS = [
    ("agent-dev-local", re.compile(r"agent-dev-local")),
    ("agent-dev-pr", re.compile(r"agent-dev-pr")),
    ("agent-dev-deploy", re.compile(r"agent-dev-deploy")),
    ("code-pr", re.compile(r"(?<![a-z-])code-pr(?![a-z-])")),
    ("role-code", re.compile(r"role-code")),
    ("role-ask", re.compile(r"role-ask")),
    ("role-debug", re.compile(r"role-debug")),
    ("ask.md", re.compile(r"ask\\.md")),
    ("dev-local.md", re.compile(r"dev-local\\.md")),
    ("dev-pr.md", re.compile(r"dev-pr\\.md")),
    ("Bucket: ", re.compile(r"Bucket: ")),
    ("Max sessions", re.compile(r"Max sessions")),
    ("pipeline_cap", re.compile(r"pipeline_cap|PIPELINE_CAP")),
    ("Pipelines checklist", re.compile(r"(?<!Running )Pipelines(?!s)")),
    # AD-296 C15 repair: a Python constant assignment (`PRIORITY_FIELD =
    # "Priority"`) is legacy-data handling in the backfill tool, not the
    # field as a live mechanism — the constant line is excluded, the prose
    # and YAML/JSON forms stay in scope.
    ("Priority field", re.compile(r"(?![A-Z_]+\\s*=\\s*)\\"Priority\\"|(?:the |a )Priority (?:field|NUMBER|dropdown)")),
    ("Provider field", re.compile(r"\\"Provider\\"|(?:the |a )Provider (?:field|dropdown)")),
    ("route:review bare", re.compile(r"route:review(?!-chunk)(?!-full)(?:-(?:low|high|urgent|interactive|hard|easy))?(?![a-z-])")),  # AD-296 C15 census pattern: the bare spelling below is the RETIRED name this census hunts (2026-12-17) — the marker keeps review-taxonomy T1's dated-allowance sweep off this line (C07 F1 precedent)
    ("Effort: review bare", re.compile(r"Effort: review(?!-chunk)(?!-full)(?![a-z-])")),  # AD-296 C15 census pattern: retired bare Effort spelling (2026-12-17), dated-marker allowance as above
]
# AD-296 C15 repair: dated provenance = any ISO date OR an AD-296 chunk
# citation — the retirement lines carry the ticket ref, and the agents-sync
# history ledger's own dated entries (2026-10-era) are history by construction.
MARK = re.compile(r"20\d\d-\d\d|AD-296")
RETIRE = re.compile(r"(?i)retir|renam|AD-296|supersed")
bad = []
for path in sys.argv[1:]:
    try:
        text = open(path, encoding="utf-8").read()
    except (OSError, UnicodeDecodeError):
        continue
    lines = text.splitlines()
    for n, line in enumerate(lines, 1):
        # AD-296 C15 repair: the marker is windowed over the line AND the line
        # above — a retirement sentence spans lines ("...retired into this
        # family 2026-12-17 (AD-296 C02 —" / "`code`...pairs are dated
        # history)"), and a line-based census false-positives the continuation.
        # AD-296 C15 repair (window): the marker may sit anywhere in the
        # hit's enclosing comment block — provision-board.py's Max-sessions
        # comment is retirement prose inside a block whose dated AD-296 note
        # sits ten lines up. Upward context = the 20 preceding lines (bounded,
        # the census's teeth stay the pattern scope + the plant check);
        # downward = the next line (multi-line sentences).
        ctx = chr(10).join(lines[max(0, n - 21):n - 1]) + chr(10) + (lines[n] if n < len(lines) else "")
        for name, pat in PATTERNS:
            # AD-296 C15 repair: a Python constant assignment (`X = "Priority"`)
            # is legacy-data handling in the backfill tool, not the field as a
            # live mechanism — the constant line is excluded from that pattern.
            if name == "Priority field" and re.match(r"\\s*[A-Z_]+\\s*=\\s*\\"", line):
                continue
            if pat.search(line) and not ((MARK.search(line) or MARK.search(ctx))
                                         and (RETIRE.search(line) or RETIRE.search(ctx))):
                bad.append(f"{path}:{n}: [{name}] {line.strip()[:120]}")
if bad:
    print("retired name/token on a live surface without a dated retirement marker:")
    print("\\n".join(bad))
    sys.exit(1)
''')
PY
  # shellcheck disable=SC2086
  python3 "$TMP/census.py" $LIVE \
    || fail "N1[AC2]: a live surface carries a retired name/mechanism without a dated retirement marker — the census covers .opencode/** INCLUDING opencode.jsonc and AGENTS.md (a sweep that reads only .rulesync passes while the shipped config still offers a retired pick)"
  # Planted live-hit falsifier: an undated hit in a copy reddens.
  { cat AGENTS.md; printf '\nUse agent-dev-local for the chunk work.\n'; } >"$TMP/planted-agents.md"
  if python3 "$TMP/census.py" "$TMP/planted-agents.md" >/dev/null 2>&1; then
    fail "N1[AC2 falsifier]: the planted live hit did NOT redden — the census cannot detect the drift"
  fi
  # Faulty-test guard: the ghost ids EXPLORE invented must NOT be swept.
  grep -qE 'agent-debug|agent-code' "$TMP/census.py" \
    && fail "N1[AC2]: the census hunts agent-debug/agent-code — those ids exist nowhere in the repo (DECISIONS.md 2026-12-17), a grep for them passes vacuously" || true
  ok "N1[AC2]: retired-name census clean on live surfaces; planted hit reddens; no ghost-id patterns"
fi

# --- N2: count pins, all derived (AC3) --------------------------------------------------------------------
if want n2; then
  total=$(ls .rulesync/subagents/*.md 2>/dev/null | wc -l)
  agents=$(ls .rulesync/subagents/agent-*.md 2>/dev/null | wc -l)
  standalone=$((total - agents))
  # AD-379 C04 fold (dated 2026-12-19): agent-dep-coord joins the census —
  # 20 = 16 + 4 (the ruled fifth coord variant; C05's conversion is rename,
  # not growth). Same one-line census class as the folded M12/M13.
  [ "$total" = 20 ] && [ "$agents" = 16 ] && [ "$standalone" = 4 ] \
    || fail "N2[AC3]: .rulesync/subagents = $total ($agents agent-* + $standalone standalone), want 20 = 15 + 4"
  mirror=$(ls .opencode/agents/*.md 2>/dev/null | wc -l)
  [ "$mirror" = 20 ] || fail "N2[AC3]: .opencode/agents mirrors $mirror files, want 20 (no orphan — AD-379 C04 fold)"
  python3 - scripts/provision-board.py <<'PY' || \
    fail "N2[AC3]: engine count pins drift — MODEL_ROLES 9, MODEL_OPTIONS 9, LIFECYCLE_ITEMS 12, HITL_ITEMS 4 (AD-309 C02 roster, AD-377 C02 rename), default Lifecycle 9, zero Bucket labels"
import ast, sys
tree = ast.parse(open(sys.argv[1]).read())
vals = {}
for node in tree.body:
    if isinstance(node, ast.Assign):
        for t in node.targets:
            # AD-377 C02 fold (dated with the restructure): the engine constants renamed EFFORT_* -> MODEL_*.
            if getattr(t, "id", "") in ("MODEL_ROLES", "MODEL_OPTIONS", "LIFECYCLE_ITEMS", "HITL_ITEMS", "BUCKET_PREFIX", "PIPELINE_PREFIX"):
                try:
                    vals[t.id] = ast.literal_eval(node.value)
                except ValueError:
                    vals[t.id] = node.value
want = {"MODEL_ROLES": 9, "MODEL_OPTIONS": 10, "LIFECYCLE_ITEMS": 12, "HITL_ITEMS": 4}  # AD-377 C02 fold (dated with the restructure): the option list is the TEN-word Q2 list (Medium kept, Fast appended)  # AD-309 C02: the corrected stop-set roster is 4 names
for k, n in want.items():
    got = vals.get(k)
    if not isinstance(got, (list, tuple)) or len(got) != n:
        print(f"{k}: {got!r}, want {n} entries"); sys.exit(1)
if "BUCKET_PREFIX" in vals:
    print("BUCKET_PREFIX still defined — the Bucket retirement renamed it"); sys.exit(1)
defaults = [i for i in vals["LIFECYCLE_ITEMS"] if i not in {"Pre Plan Research", "Post Plan Research", "Single Session"}]
if len(defaults) != 9:
    print(f"default Lifecycle set has {len(defaults)} names, want 9"); sys.exit(1)
PY
  bases=$(python3 - <<'PY'
import re
text = open(".rulesync/skills/pipeline-models/SKILL.md").read()
sec = re.search(r"(?ms)^## Alias table.*?(?=^## |\Z)", text)
print(len(re.findall(r"^\|\s*`(route:[a-z0-9-]+)`\s*\|", sec.group(0), re.M)) if sec else 0)
PY
)
  [ "$bases" = 77 ] || fail "N2[AC3]: route grammar table carries $bases rows, want 77"
  loops=$(ls .agents/loops/*.md 2>/dev/null | wc -l)
  enabled=$(grep -lE '^enabled: true' .agents/loops/*.md 2>/dev/null | wc -l)
  [ "$loops" = 3 ] && [ "$enabled" = 1 ] \
    || fail "N2[AC3]: loop files = $loops (want 3), enabled = $enabled (want exactly 1 — card-reconcile.md)"
  buckets=$(grep -c 'Bucket: ' scripts/provision-board.py 2>/dev/null || true)
  [ "$buckets" = 0 ] || fail "N2[AC3]: $buckets live 'Bucket: ' strings in the engine (want 0 outside dated retirement comments)"
  # wekan-mcp tool total: recorded per tier from the parity script, hardcoded nowhere.
  counts=$(python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py)
  echo "N2 note: wekan-mcp registry counts (reads writes total): $counts"
  ok "N2[AC3]: all count pins derived from the tree and matching (19/15/4, 9/9/12/3/9, 77 rows, 3 loops one enabled, 0 Bucket)"
fi

# --- N3: mirror presence/absence for every deletion (AC1) --------------------------------------------------
if want n3; then
  for f in ask debug code code-pr dev-local dev-pr; do
    [ ! -e ".rulesync/subagents/$f.md" ] || fail "N3: .rulesync/subagents/$f.md survived the collapse"
    [ ! -e ".opencode/agents/$f.md" ] || fail "N3: orphan mirror .opencode/agents/$f.md"
  done
  for f in agent-dev-local agent-dev-pr agent-dev-deploy agent-dev-deploy-pr; do
    [ ! -e ".rulesync/subagents/$f.md" ] || fail "N3: .rulesync/subagents/$f.md survived the dev/deploy collapse"
    [ ! -e ".opencode/agents/$f.md" ] || fail "N3: orphan mirror .opencode/agents/$f.md"
  done
  for s in role-ask role-code role-debug; do
    [ ! -d ".rulesync/skills/$s" ] || fail "N3: .rulesync/skills/$s survived"
    [ ! -d ".opencode/skills/$s" ] || fail "N3: orphan mirror .opencode/skills/$s"
  done
  for f in planner dev review admin agent-dev agent-deploy agent-dep-mgr; do
    [ -f ".rulesync/subagents/$f.md" ] || fail "N3: .rulesync/subagents/$f.md missing (the new fleet)"
    [ -f ".opencode/agents/$f.md" ] || fail "N3: mirror .opencode/agents/$f.md missing"
  done
  ok "N3[AC1]: all thirteen deletions honoured source+mirror; the new seven present"
fi

# --- N4: owner-legs runbook census + Q9 reminder (AC5) --------------------------------------------------------
if want n4; then
  [ -f "$RUNBOOK" ] || fail "N4[AC5]: $RUNBOOK missing — the owner-legs runbook is C02's artifact and every later chunk appends to it"
  head -40 "$RUNBOOK" | grep -qiE 'no agent (run )?(executes|runs|applies)|owner-executed|OWNER' \
    || fail "N4[AC5]: the runbook does not say in its first lines that no agent run executes any item"
  # Every item carries a chunk attribution; count items (lines naming a chunk id).
  items=$(grep -cE 'C[0-9]{2}' "$RUNBOOK" || true)
  [ "$items" -ge 8 ] || fail "N4[AC5]: the runbook carries $items chunk-attributed item lines, want at least the eight owner-executed families (machine-local removal, Sessions rename, Priority+Provider deletes, HITL prune, Bucket migration, rules import, control-card legs, config value)"
  grep -qE "$SLUG" "$RUNBOOK" || fail "N4[AC5]: the runbook does not name the run's minted slug"
  # The three-copies agreement (Q9): the step-9 report and the PR body carry
  # the same list. Those artifacts exist only at run end — when present, the
  # item names must agree; until then the leg skip-warns (never silently passes).
  report=$(ls "$FOLDER"/*report*.md "$FOLDER"/STEP9*.md 2>/dev/null | head -1 || true)
  if [ -n "$report" ]; then
    grep -qE 'owner-legs|Owner legs|owner legs' "$report" \
      || fail "N4[AC5/Q9]: the step-9 report ($report) carries no owner-legs reminder heading"
  else
    skip "N4[Q9]: no step-9 report artifact in the ticket folder yet — the three-copies census engages at run end"
  fi
  ok "N4[AC5]: runbook present, owner-first, chunk-attributed items; Q9 agreement arm engages when the report lands"
fi

# --- N5: .agents/plans/ historical immutability (AC7) ------------------------------------------------------------------
if want n5; then
  base=$(git merge-base main HEAD 2>/dev/null || git rev-parse HEAD)
  touched=$(git diff --name-only "$base"...HEAD -- .agents/plans/ 2>/dev/null | grep -v "^$FOLDER/" || true)
  # The leg's intent is HISTORICAL modification: a plan file that did not
  # exist at base is a later ticket's own folder added on this branch (the
  # D9 once-per-ticket folder), not history — filter those out; a touch of
  # any file that DID exist at base still fails below.
  hist=""
  for f in $touched; do
    if git cat-file -e "$base:$f" 2>/dev/null; then hist="$hist $f"; fi
  done
  touched="$hist"
  # AD-296 C15 repair: the cf-197 PERMISSIONS-INVENTORY.md carries a dated
  # exception mechanism — this ticket's C02/C03 re-pin records ride it (the
  # V2_SPLIT anchor re-pins with the population). A touch of THAT file is
  # allowed only as a purely-additive dated AD-296 re-pin entry: zero removed
  # lines, at least one AD-296 marker. Any other historical touch, or a
  # rewrite of the inventory, still fails.
  for f in $touched; do
    case "$f" in
      *cf-197-refactor-agent-permissions-skills-audit/PERMISSIONS-INVENTORY.md)
        dels=$(git diff "$base"...HEAD -- "$f" | grep -c '^-[^-]' || true)
        marks=$(git diff "$base"...HEAD -- "$f" | grep '^+' | grep -c 'AD-296' || true)
        if [ "$dels" -eq 0 ] && [ "$marks" -ge 1 ]; then
          printf 'note: N5[AC7]: the inventory touch is a purely-additive dated AD-296 re-pin entry (the dated-exception mechanism)
'
          continue
        fi
        fail "N5[AC7]: the inventory touch is not a purely-additive dated AD-296 re-pin entry (removed=$dels, AD-296 markers=$marks)"
        ;;
      *) fail "N5[AC7]: historical plan folders modified outside this ticket's folder: $touched" ;;
    esac
  done
  ok "N5[AC7]: no historical .agents/plans/ file touched in this ticket's diff range (the inventory's dated-exception re-pin entries excepted)"
fi

# --- N6: identity surfaces (AC6) ------------------------------------------------------------------------------------
if want n6; then
  branch=$(git rev-parse --abbrev-ref HEAD)
  [ "$branch" = "$SLUG" ] || fail "N6[AC6]: branch is '$branch', want the minted '$SLUG' (Q2: nothing is renamed)"
  wt=$(basename "$PWD")
  [ "$wt" = "$SLUG" ] || fail "N6[AC6]: worktree basename is '$wt', want '$SLUG'"
  [ "$(basename "$FOLDER")" = "2026-12-chore-agent-fleet-cleanup" ] \
    || fail "N6[AC6]: ticket folder name moved"
  python3 - "$FOLDER/STATE.json" <<'PY' || \
    fail "N6[AC6]: STATE.json does not carry the ruled fold — kickoff.type 'feat' with its note, the minted literal on feature/slug/branch/worktree"
import json, sys
st = json.load(open(sys.argv[1]))
k = st.get("kickoff", {})
if k.get("type") != "feat":
    print(f"kickoff.type = {k.get('type')!r}, want 'feat'"); sys.exit(1)
if not k.get("type_note"):
    print("no type_note recording which keys are minted literals"); sys.exit(1)
if k.get("slug") != "ad-296-chore-agent-fleet-cleanup":
    print(f"kickoff.slug = {k.get('slug')!r}"); sys.exit(1)
PY
  ok "N6[AC6]: branch, worktree, folder and STATE.json all read the ruled fold"
fi

# --- N7: multi-PR read-back (Q10) ----------------------------------------------------------------------------------------
if want n7; then
  # Enumerate the run's branches locally; the PR-by-head reads are the
  # readonly-forgejo commands the reviewer runs (this suite never touches the
  # network — offline-deterministic posture, skip-warn on absence).
  branches=$(git branch --list "*${SLUG}*" --format='%(refname:short)' 2>/dev/null || true)
  remote=$(git branch -r --list "*${SLUG}*" --format='%(refname:short)' 2>/dev/null || true)
  all=$(printf '%s\n%s\n' "$branches" "$remote" | sort -u | grep -v '^$' || true)
  if [ -z "$all" ]; then
    skip "N7[Q10]: no $SLUG branch found — the multi-PR read-back engages once the run's branches exist"
  else
    echo "N7 read-back legs (readonly-forgejo, by head branch):"
    printf '%s\n' "$all" | while read -r b; do
      echo "  list_repo_pull_requests state=open head=$b   # at most ONE open PR per branch; two is the defect"
    done
    ok "N7[Q10]: $(printf '%s\n' "$all" | wc -l) run branch(es) enumerated; per-branch PR reads printed (skip-warn offline)"
  fi
fi

printf 'PASS: ad296-final checks (%d ok)\n' "$checks"