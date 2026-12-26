#!/usr/bin/env bash
# AGENTS.md surface contract (2026/2026-10-feat-board-coord-intake, C04): the
# board-coord roster line, the feature-pipeline board-variant bullet, the
# pipeline-specifics bullet and the permissions-matrix row MERGED into main's
# diverged rule surfaces — not a copy of the old branch's (D25): main already
# carries the combined `dev-<service>` MCP row (dev-mcp-fleet's C04), so this
# gate asserts the merge preserves it verbatim while re-adding what the re-cut
# dropped.
#
# RE-CREATED as a superset of `git show 09696ae57:tests/agent-board-coord/
# agents-md.sh` (that script's four separate dev-* table rows are obsolete on
# this base; the roster/permissions/regen-no-op/section-preservation contracts
# carry over and gain the redesigned intake facts).
#
# Contract source: chunks/C04.md "## Tests". AC trace:
# c1[AC3 regen] c2[AC2 roster] c3[AC1 new facts + D10/D11/D12/D17-era no-run-
# tag + cf-85 AC8 combined slug value] c4[AC2 dev-<service> verbatim + no
# re-split] c5[AC2 permissions row, D21] c6[AC4 coord text unchanged]
# c7[AC3 scope; cf-50 + cf-52 + cf-85 widenings] c8[AC4 section preservation].
#
# Red before C04 (grep board-coord AGENTS.md: zero matches today); c1, c4,
# c6, c7, c8 are green at the base already and hold as regressions.
#
# cf-85 (2026-10-29, cf-85-refactor-wekan-slug-session-link): c3's combined-
# form pin is the DESIGNED RED — AGENTS.md and the rules source must name the
# single slug field WITH its `[<slug>](<session link>)` value, so the pin is
# red against the pre-flip text and green at the flip commit. c7 admits the
# cf-85 plan folder. c3's slug/session/custom-field substrings stay pinned on
# purpose: the retired field's name survives in the summary text, while the
# two-field wording is fenced by rulesync-surface.sh c19's tree-wide negatives.
#
# cf-58 RE-PIN (2026-10-cf-58-feat-standalone-agent-merge; C02/C03/C04/C05):
# c2's exact roster-set literal was the PRE-SPLIT row — re-pinned to the
# variant form C02's overview task pins verbatim, plus the pre-split row's
# absence and the new /pipeline-pr command name (C03). c6's 'Launch with
# the' literal relaxed to 'Launch with' — C03 legitimately rewrites the
# launch sentence (`/pipeline` = commit-only alias; `/pipeline-pr` =
# remote); the surviving contract is that launch guidance exists, not the
# article (judgment recorded here). c7 admits the cf-58 surfaces (directory
# wildcards for the agent-definition tree + opencode.jsonc + this ticket's
# plan folder; the retired pre-split dev-path literal leaves with the
# rename sweep — agent-perms A13). c9 (new): AGENTS.md + rules carry the
# Lifecycle wording (C05) and a standalone dev-family entry (C04).
#
# cf-90 RE-PIN (2026-10-31, agent-test; C02 naming round): c3's 'agent-coord
# keeps run tags' presence pin FLIPS to the global-retirement posture — the
# keeps-wording becomes the defect and the every-flavor window is DESIGNED
# RED until C02 lands the overview.md replacement sentence; c6's comment +
# verdict reword to the retirement-compatible framing its three arms always
# had (they grep surviving structure, never the run-tag sentence); c7 admits
# the cf-90 plan folder + skills/wekan-board-provision (C01).
# KNOWN REDS in sibling suites (gate t17, coord-inwork i4, session-origin s4,
# kickoff-branch m4, wekan-mcp create-list t2) are pre-existing
# permissions-matrix/base drift tracked OUTSIDE cf-90 — cf-90 chunk gates
# never run those ids (the selection notes live in gate.sh's cf-90 header).
#
# cf-178 C07 RE-PIN (2026-12-07, the C07 test round): c11's runner needle moves
# to the served id the owner ruled (rulings 5 + 6, D35) and gains a 2026-12-07
# chain window alongside the 2026-11-22 one. The needle this replaces named the
# superseded public id, a literal PREFIX of what ships — the D83 class, and the
# blame dates say it was LATENT, not live: the worker row last moved at
# dcf9526ea (2026-11-22), the reconcile row and this sentence at 7a3aa3e30
# (2026-11-30), and all of them only at dbd5c3e6c, so the unanchored pin was
# vacuous for exactly ONE commit — opened and closed inside this chunk. The
# anchoring rule and the plant both stay: a rules copy carrying the short id
# must fail the window, or the suite says so out loud.
#
# c1 runs rulesync generate twice via the PATH/npx ladder; the first run may
# materialize pending generation, so the gate is that the SECOND run changes
# nothing. rulesync is ask-gated in unattended subagent shells, so an
# unresolvable binary skips with a warning (t14 precedent).
#
# CHUNK_BASE=<ref> makes the scope and additive-only checks diff against that
# commit (review passes the pre-chunk commit); REQUIRED, see the guard below.
#
# Usage: env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/agents-md.sh   # c1..c9
#        env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/agents-md.sh c3 c5
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# CHUNK_BASE is the range this suite grades: c7's scope set and c8's section
# walk both diff $CHUNK_BASE..HEAD. With the old HEAD default that diff is empty
# for every committed file, so c7 saw only untracked paths and c8 printed "AGENTS.md
# shows no delta vs HEAD" without reading a section — a green that meant nothing
# was looked at (D76a; the same law coord-inwork i4 ships). Exit 2 is this suite's
# harness-fault code, so a missing input is never reported as a code regression.
if [ -z "${CHUNK_BASE:-}" ]; then
  echo "harness: CHUNK_BASE is unset — refusing to report a verdict. c7's changed-path set and c8's AGENTS.md section walk both diff \$CHUNK_BASE..HEAD, and the HEAD default makes that diff empty for every committed file: c7 admits nothing and c8 skips its walk. Run it with a base, e.g.: env CHUNK_BASE=\$(git merge-base main HEAD) bash tests/agent-board-coord/agents-md.sh" >&2
  exit 2
fi
BASE="$CHUNK_BASE"
FEATURE=".agents/plans/2026/2026-10-feat-board-coord-intake"
# Reused as a regression gate by the later cf-50 gate ticket sharing this
# branch: its plan folder and in-scope surface must pass c7, or the
# invariance checks here report a false scope violation. Content checks are
# untouched.
FEATURE2=".agents/plans/2026/2026-10-cf-50-feat-prevent-multiple-agent-board-coords"
# Same union convention: the WeKan v12.64 upgrade ticket ran on this branch,
# so its plan folder is admitted here as well.
FEATURE3=".agents/plans/2026/2026-10-dep-wekan-v12-upgrade"
# Same posture for cf-52, which re-opens the coord pair and the
# kickoff/role-coord contract pair (its AGENTS.md delta stays absent — the
# content pins c2-c6/c8 HOLD untouched; only the scope list widens).
FEATURE4=".agents/plans/2026/2026-10-cf-52-feat-coord-session-inwork"
RULES_SRC=".rulesync/rules/overview.md"
PERM_SRC=".rulesync/skills/agents-sync/references/permissions.md"
PERM_GEN=".opencode/skills/agents-sync/references/permissions.md"

# The combined fleet row as main ships it — C04 keeps it VERBATIM (D25; the
# old branch re-split it into four rows, that world is gone). Byte-pinned so
# a "helpful" reword fails too: the row belongs to dev-mcp-fleet, not here.
# [AD-437 cascade, dated: the constant re-syncs to the shipped combined row —
# gptr-mcp joined the dev fleet after this constant was captured.
# AD-503 C06, dated 2026-12-25: the gptr-mcp fleet name is now `research`.]
DEV_ROW='| `dev-<service>` (playwright, renovate, searxng, boards, research) | Dev-cluster utility MCPs over the public ingress (planned post-merge C10 inventory var `GPU_AI_MCP_DEV_BASE_URL`, `<name>/mcp` path); tier-less, allowed to pipeline agents via a `dev*` allow rule |'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/agents-md-test.XXXXXX) || { echo "fail: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 14); do WANT["c$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^c(1[0-6]|[1-9])$ ]] || fail "unknown check id '$a' (expected c1..c16)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/neg12.py" <<'PY'
# D12 dropped the `models` custom field: new board text may only pair
# "models" with "custom field" inside an explicit negation (the plan's own
# wording "no `models` custom field exists" is such a denial; a bare
# announcement would fake a third field back into existence).
import re, sys
pat = re.compile(r'models.*custom.?field', re.I)
neg = re.compile(r"\b(no|not|never|dropped|doesn'?t|does not|absent|omits?)\b", re.I)
bad = []
for i, line in enumerate(open(sys.argv[1]), 1):
    if pat.search(line) and not neg.search(line):
        bad.append(f"line {i}: {line.strip()}")
if bad:
    print(" | ".join(bad))
    sys.exit(1)
PY

cat >"$TMP/negwin.py" <<'PY'
# Co-location window (the sibling suites' win.py convention, same code):
# needles must read as one passage; --ci folds case for prose needles.
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path).read()
if ci:
    text = text.lower(); needles = [n.lower() for n in needles]
pts = []
for n in needles:
    start, found = 0, 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'missing needle: {n}'); sys.exit(1)
pts.sort()
need = len(set(needles))
cnt, have, best, left = {}, 0, None, 0
for right, (p, n) in enumerate(pts):
    cnt[n] = cnt.get(n, 0) + 1
    if cnt[n] == 1:
        have += 1
    while have == need:
        s = p - pts[left][0]
        if best is None or s < best:
            best = s
        cnt[pts[left][1]] -= 1
        if cnt[pts[left][1]] == 0:
            have -= 1
        left += 1
if best is None or best > span:
    print(f'no window of {span} chars covers all needles (min span {best})'); sys.exit(1)
PY

# --- c1: rulesync generate twice — the second run is a no-op (C04 AC3) --------
if want c1; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "c1: rulesync is not resolvable here (PATH or npx cache); the regeneration gate was not run — re-run where it is available"
  else
    $RS generate >"$TMP/rs1.log" 2>&1 || { tail -n 20 "$TMP/rs1.log" >&2; fail "c1: first rulesync generate failed"; }
    snap_before=$(git status --porcelain)
    $RS generate >"$TMP/rs2.log" 2>&1 || { tail -n 20 "$TMP/rs2.log" >&2; fail "c1: second rulesync generate failed"; }
    snap_after=$(git status --porcelain)
    if [ "$snap_before" != "$snap_after" ]; then
      printf '%s\n' "--- after first run
$snap_before
--- after second run
$snap_after" >"$TMP/noop.diff"
      fail "c1: the second rulesync generate is not a no-op (rules source and AGENTS.md have drifted; see $TMP/noop.diff)"
    fi
    ok "c1: the second rulesync generate is a no-op (via $RS)"
  fi
fi

# --- c2: the roster re-gains board-coord in source AND generated (C04 AC2) ----
# Two-era pin (the suite's own re-pin convention — "the pins move where the
# contract moves"): C02's pinned roster literal is the contract until C03
# rewrites the bullet to name the coord variants; whichever era the tree is
# in, the pre-split row must be gone once the dev variants exist. The
# presence of agent-coord-local.md selects the C03-era arm.
if want c2; then
  for f in AGENTS.md "$RULES_SRC"; do
    grep -q 'board-coord' "$f" || fail "c2: $f never names board-coord (the roster entry is missing)"
    grep -qF 'agent-{coord,plan,research,test,dev,review,fuser,board-coord}' "$f" \
      && fail "c2[cf-58 C02]: $f still carries the pre-split roster row verbatim (red posture: fires today until C02 lands)"
    grep -qF 'dev-pr' "$f" && grep -qF 'dev-local' "$f" \
      || fail "c2[cf-58 C02]: $f never names the dev variants (red before C02 — the split is invisible in the roster)"
    if [ -f .rulesync/subagents/agent-coord-local.md ]; then
      for name in agent-coord-local agent-coord-pr agent-board-coord-local agent-board-coord-pr; do
        grep -qF "$name" "$f" || fail "c2[cf-58 C03]: $f never names $name (C03's rewritten Agents bullet must name the coord variants + aliases)"
      done
      grep -qF '/pipeline-pr' "$f" || fail "c2[cf-58 C03]: $f lacks the /pipeline-pr launch guidance (C03's launch-sentence rewrite)"
      grep -qF '/pipeline-boards-pr' "$f" || fail "c2[cf-58 C03]: $f lacks the /pipeline-boards-pr command name"
    else
      grep -qF 'agent-{board-coord,variant-coord,plan,explore,research,test,dev,deploy,dep-mgr,review,fuser,card-reconcile}' "$f" \
        || fail "c2[AD-386 C04]: $f does not carry the pinned roster set agent-{board-coord,variant-coord,...} (the merged coord family)"
    fi
    grep -qF '/pipeline-boards' "$f" || fail "c2: $f never mentions /pipeline-boards"
  done
  ok "c2: roster era-correct (C02 literal or C03 variant names), pre-split row retired, board-coord + /pipeline-boards (+ /pipeline-pr post-C03) in AGENTS.md and the rules source"
fi

# --- c3: the redesigned intake facts in the new board-coord text (C04 AC1) -----
# AGENTS.md is a summary surface, so these are presence checks over the whole
# file (and its source); the boards skill remains the contract.
if want c3; then
  for f in AGENTS.md "$RULES_SRC"; do
    grep -qF 'Rework → Not Started → Low Priority' "$f" \
      || fail "c3: $f lacks the new pickup sequence 'Rework → Not Started → Low Priority'"
    grep -qF 'research-only' "$f" || fail "c3: $f never mentions the research-only loop"
    grep -qF 'Review — see the `boards` skill' "$f" || fail "c3: $f never states the Review-list research exit (the board's list is named Review)"
    # cf-259 D11 re-pin (2026-12-14): the slug rule is the BOARD-KEY derivation
    # (`<boardKey lowercased>-<cardNumber>-<type>-<desc>`, AI-Dev mints ad-…),
    # not the hard-coded cf- literal — presence of either board-key spelling
    # satisfies it; the retired literal as ACTIVE derivation reddens.
    grep -qE 'ad-<card|boardKey' "$f" \
      || fail "c3[cf-259 D11]: $f carries no board-key slug derivation (ad-<card…/boardKey) — the hard-coded cf- literal is retired"
    grep -qF 'cf-<card' "$f" \
      && fail "c3[cf-259 D11]: $f still carries the cf-<card slug literal — the board-key derivation replaced it (dated history is the only sanctioned home)"
    grep -qF 'slug' "$f" && grep -qF 'session' "$f" && grep -qF 'custom field' "$f" \
      || fail "c3: $f does not name the slug/session custom-field intake"
    # cf-85 AC8: the summary surfaces name ONE field, and name it with the
    # combined value the field carries. `session` stays present as the retired
    # field's name (the line above pins that); the pair-as-two-fields wording
    # is fenced by rulesync-surface.sh c19's tree-wide negatives.
    grep -qF '[<slug>](' "$f" \
      || fail "c3[cf-85 AC8]: $f never states the combined [<slug>](<session link>) value of the slug field (red before the cf-85 flip)"
    grep -qF 'Model(s) checklist' "$f" \
      || fail "c3: $f does not route models from the Model(s) checklist alone (D12)"
    grep -qiE 'no run tag|run tag[^.]{0,60}retir|retir[^.]{0,60}run tag' "$f" \
      || fail "c3: $f never retires the run tag for card-driven runs"
    # cf-90 C02 FLIP (2026-10-31): GLOBAL retirement replaces the old
    # 'agent-coord keeps run tags' posture — the keeps-wording is now the
    # defect, and the summary surfaces must state both-family scope with the
    # slug naming all four surfaces. Designed red until C02 lands.
    if grep -qF 'keeps run tags' "$f"; then
      fail "c3[C02 AC4]: $f still says agent-coord KEEPS run tags — the retirement is global (cf-90 C02); flip the sentence in the rules source, never by hand-editing AGENTS.md"
    fi
    if python3 "$TMP/negwin.py" --ci "$f" 1200 'run tag' 'retir' 'worktree' 'branch'; then :;
    elif python3 "$TMP/negwin.py" --ci "$f" 1200 'run tag' 'retir' 'session'; then :;
    else fail "c3[C02 AC4]: $f lacks the global retirement passage (run tag + retired + slug names worktree/branch/session) (red before C02 dev)"; fi
  done
  awk '/^## Agents/{f=1; next} /^## /{if (f) exit} f' AGENTS.md >"$TMP/agents-section.md"
  awk '/^## Feature pipeline/{f=1; next} /^## /{if (f) exit} f' AGENTS.md >"$TMP/fp-section.md"
  cat "$TMP/agents-section.md" "$TMP/fp-section.md" >"$TMP/new-text.md"
  python3 "$TMP/neg12.py" "$TMP/new-text.md" \
    || fail "c3: the new AGENTS.md text pairs 'models' with 'custom field' without negating it (D12)"
  ok "c3: pickup order, research-only -> Review, slug/session cf intake, cf- slug, GLOBAL run-tag retirement (cf-90 C02 flip: keeps-run-tags rejected), cf-85 combined [<slug>](<session link>) value; D12 negative holds in the new sections"
fi

# --- c4: main's combined dev-<service> row preserved verbatim (C04 AC2) --------
if want c4; then
  for f in AGENTS.md "$RULES_SRC"; do
    grep -qF "$DEV_ROW" "$f" \
      || fail "c4: $f does not carry the AD-478 C11 de-hosted dev-<service> MCP-table row VERBATIM — do not re-split or re-host it (combined row belongs to dev-mcp-fleet; host now cites the planned C10 GPU_AI_MCP_DEV_BASE_URL)"
    if grep -qE '^\|[[:space:]]*`dev-(boards|searxng|playwright|renovate)`[[:space:]]*\|' "$f"; then
      fail "c4: $f re-split the fleet into separate dev-boards/dev-searxng/dev-playwright/dev-renovate rows — the combined row is the settled surface"
    fi
  done
  ok "c4: the combined dev-<service> row is kept verbatim (de-hosted C11 form) in source + AGENTS.md; no re-split rows"
fi

# --- c5: permissions matrix board-coord row (C04 AC2, D21) ---------------------
if want c5; then
  # Q-A (2026-12-11) renamed the matrix rows to the variant names and dropped
  # the alias rows. .opencode/skills/** is rulesync-owned and regenerates only
  # at C06, so until then the mirror still carries the legacy `coord` and
  # `board-coord` rows and its board-coord-local cell keeps the old "same as
  # board-coord" wording. A pin miss on THAT mirror is the lag — proven by the
  # legacy rows being present, not assumed — and it is not a pass: the
  # source-vs-mirror byte-identity duty (agent-perms A5, standalone-agents S8)
  # stays strict, so a forgotten regenerate cannot hide behind this tolerance.
  perm_mirror_lag() {
    [ "$1" = "$PERM_GEN" ] || return 1
    grep -qE '^[|][[:space:]]*(coord|board-coord)[[:space:]]*[|]' "$1"
  }
  # AD-386 C04 re-pin: the rows are the two survivors' names.
  for f in "$PERM_SRC" "$PERM_GEN"; do
    row=$(grep -E '^\|[[:space:]]*agent-board-coord[[:space:]]*\|' "$f" || true)
    if [ -z "$row" ]; then
      if perm_mirror_lag "$f"; then printf 'skip: %s\n' "c5[lag]: $f has no agent-board-coord row — pre-regenerate mirror" >&2; continue; fi
      fail "c5: $f has no agent-board-coord row in the role matrix (AD-386 C04 renamed the rows to the survivor names)"
    fi
    if ! echo "$row" | grep -qF 'dev-boards'; then
      if perm_mirror_lag "$f"; then printf 'skip: %s\n' "c5[lag]: $f's agent-board-coord cell still holds the pre-merge reference wording (no dev-boards grant in the cell) — rulesync regenerates it" >&2; continue; fi
      fail "c5: $f agent-board-coord row does not carry the NARROW dev-boards* spelling (D21 — server-name spelling, re-pinned 2026-10-27 by 2026-10-bug-board-coord-dev-boards-allow)"
    fi
    # The row may mention broad `dev*` ONLY as the denial D21 records; an
    # un-negated `dev*` in the row would re-grant the fleet-wide surface.
    if echo "$row" | grep -qF '`dev*`' && ! echo "$row" | grep -qE 'not[^|]*`dev\*`'; then
      fail "c5: $f agent-board-coord row grants/mentions \`dev*\` without negating it — D21: narrow dev-boards* only"
    fi
    grep -qE '^\|[[:space:]]*agent-variant-coord[[:space:]]*\|' "$f" \
      || fail "c5: $f lost the agent-variant-coord row (merge, do not replace)"
  done
  ok "c5: permissions.md (source + generated) carries the agent-board-coord row with narrow dev-boards* and the agent-variant-coord row (AD-386 C04 row names)"
fi

# --- c6: the agent-coord text C04 must leave alone (C04 AC4) -------------------
# The live kickoff QUESTIONS and the agents-kickoff/agents-gates
# references stay (cf-90 C02 retires only the run tag, not the question
# flow — Q1 slug suggestions remain for cardless runs). Post-C02 the
# ok-note reads retirement-compatible: these arms never pinned the run-tag
# sentence itself, only the surviving structure (see c3 for the flipped
# run-tag pins).
if want c6; then
  for f in AGENTS.md "$RULES_SRC"; do
    grep -qF 'agents-kickoff' "$f" \
      || fail "c6: $f lost the agents-kickoff mention — agent-coord's live kickoff questions stand"
    grep -qF 'agents-gates` for' "$f" \
      || fail "c6: $f reworded the pipeline-skills sentence (the coord-side kickoff/model-routing description is out of C04's scope)"
    grep -qF 'Launch with' "$f" || fail "c6[cf-58 relaxed]: $f lost the /pipeline launch sentence — C03 may reword it (alias/-pr pairing), but launch guidance must exist"
  done
  ok "c6: the agent-coord kickoff/gates/launch sentences still present in source + AGENTS.md (cf-90 C02: questions stand, only the run tag retired — c3 pins the new posture)"
fi

# --- c7: scope — only C04's files changed (C04 AC3) -----------------------------
# tests-edit-perms D4/D9 widening: that ticket's agent-test/agent-dev pairs,
# the pipeline-overview pair (permissions.md is PERM_SRC/PERM_GEN, already
# admitted), the agents-role-test pair and the three follow-up ticket
# folders the cf-52 landing 124fc2ae8 introduced (folder patterns are inline
# literals so agent-perms A9 window-greps them inside this block).
# cf-75 widening (agent-test, same union-of-tickets convention): the new
# skills/wekan-mcp skill + the wekan-api pointer edit + the hand-managed
# the .opencode/plugin card runner dir (its board context predecessor died in
# the same C04 commit) + this ticket's own plan folder
# (a scope guard that reds on the mere existence of the running ticket's
# folder buries every later check — cf-58's A9 note).
# cf-75 final-review widening: the OQ2-approved draft retirement is a coord
# bookkeeping write into the superseded sibling folder
# 2026-10-docs-wekan-mcp-arg-ergonomics (STATE.json, dca8a25d2) — same
# sanctioned-plan-folder class as c8's enumerations, admitted whole.
# cf-85 (2026-10-29): the running ticket's own plan folder joins the admit;
# its content edits ride the boards-skill, subagent, command, rules, AGENTS.md
# and tests/* admits already in this set.
# board-tick-cleanup widening (2026-10-29, agent-test): the hand-managed
# question-notify reader + the loop-file truth edit + this ticket's own plan
# folder (the agent-perms A9 window pin; a guard red on the running ticket's
# folder buries every later check).
# merge round (2026-10-30): cf-68 + cf-83 plan folders join the admit — `git merge
# main` moves the changed-paths walk across ticket-base boundaries, and a guard red
# on another ticket's already-landed folder buries every later check (same class as
# the own-folder admits above). containers/wekan-mcp/* joins per the c8 union —
# cf-68's create_list landed the container surface on this branch.
# cf-86 widening (C06 test round, 2026-10-30): cf-86's plan folder plus the
# exact serving files its chunks declare (chart values, the strata profile
# ConfigMap template, the gpu-ai overlay, the two docs pinned by
# test_strata_runbook.py (the runbook note and the parent
# README — added by the docs round) and that chart's tests
# tree — no
# directory admits, and no other chart or service. Why not manifest-driven:
# the c8 block of tests/agent-board-coord/rulesync-surface.sh.
# cf-86 C07 round (2026-10-31, owner U9.4): chunks/C07.md declares the strata
# image surfaces (Dockerfile, README, the three files/ entries, its test file) —
# admitted one path at a time, same reasoning as the chart trio above.
# cf-86 C09 round (2026-10-31, owner U11): + one exact path — the vendored
# carry/ornith-q36.patch chunks/C09.md declares (same one-path-at-a-time rule;
# rulesync-surface c8's probe loop keeps carry/ itself out).
# cf-90 widening (2026-10-31, agent-test): the running ticket's plan folder +
# the hand-written skills/wekan-board-provision dir (C01); its skill/command/
# agent/AGENTS/tests/loops/scripts edits ride the wildcards already in this set.
# cf-106 widening (2026-11-03, agent-test; chunks/C01.md "Scope admits"): the
# running ticket's own plan folder, admitted ONCE for the whole ticket (plan
# DECISIONS 2026-11-03) — its content surfaces already ride this set's
# .rulesync/*, .opencode/{agents,commands,skills}/*, AGENTS.md, tests/*,
# scripts/*, containers/wekan-mcp/*, skills/*, .opencode/plugin/* and
# .agents/loops/* admits. A replan-added file joins THIS line.
# cf-143 widening (2026-11-12, agent-test round, chunks/C01..C07): the
# radiance serving ticket — own plan folder (D9 rule) + its declared serving
# surfaces exact-style (cf-86 precedent): charts/radiance/* and
# charts/amd-gpu/* (the two new chart trees), charts/vllm/tests/* (the C01
# era re-pins ONLY — charts/vllm/** itself stays out, byte-untouched-
# disabled), the three render-test workflow files and the three notes docs.
# Its skills/catalog/llama-swap/gpu-ai/tests edits ride the
# .rulesync/skills/*, .opencode/skills/*, .opencode/opencode.jsonc,
# charts/llama-swap/{values.yaml,tests/*}, services/gpu-ai/prod/values.yaml
# and tests/* admits already in this set. A replan-added file joins THIS line.
# cf-55 widening (2026-11-16, agent-test re-anchor round; DECISIONS D31/D32):
# the plan folder joins ONCE for the rebuilt ticket (D9 rule, cf-106/cf-123
# precedent) plus the exact CHART-HALF surfaces its chunks declare:
# .forgejo/workflows/build-charts.yaml and its DELETED GitHub twin (the twin path
# is admitted in the composed ".github/"-quote form because this branch's
# tests/services/forgejo-ci-surface.sh sweeps live surfaces for the plain
# deleted path — the same convention the cf-55 suites follow), the C04
# enablement file custom-values/infra/prod-values.yaml (the first enumerated
# serving-custom-values exception in this arm), and the prose-truth files
# skills/cicd*/* + containers/renovate-mcp/Dockerfile (the
# comment-truth edits the dev round landed; the wekan-mcp pyproject comment
# rides the existing containers/wekan-mcp/* wildcard). The container half is
# cf-6's — NO docker-build or vllm-radiance
# admits, this branch touches neither. The strata guard re-point rides
# charts/llama-swap/tests/*; the cf-55 contract suites ride tests/*; the
# rules/skill sources + mirrors + AGENTS.md ride existing lines. A
# replan-added file joins THIS line, not a new arm.
# cf-126 C06 round-3 (D37 route b′): the committed .openchamber/project.json
# artifact + its canonical fixture join the admit union — the fixture rides
# tests/* already but is listed explicitly as the ruling's artifact pair (the
# void-whole-map invariant makes the trail worth two lines; same admit class
# as every per-ticket entry above).
# cf-55 FIX ROUND (2026-11-21 fix-wave test round; DECISIONS D41/D42,
# chunks/C05-C07): the fix round lands its own trees — the baked act job
# image containers/forgejo-runner/* (C05) and the runner chart the label
# re-point edits, charts/forgejo-runner/* (C06) — as directory admits per
# the cf-143 new-chart-trees precedent; the build-charts.yaml install retirement
# (C07) rides the arm above, the fix-round suites tests/*, the prose law
# the rules/mirrors/AGENTS.md lines.
# cf-55 ROUND 4 / C09 (2026-11-25 fix-wave successor round; DECISIONS
# D50.4/D51-Q3, chunks/C09.md): the bump-job lock self-heal commits the three
# REGENERATED drift-trio locks (charts/base/Chart.lock,
# charts/traefik/Chart.lock, charts/traefik-zerotrust/Chart.lock) and the
# D51-Q1 fold lands the traefik >=42.4 additionalProperties:false schema
# migration (service.type under spec:) in the two traefik charts' values
# files (charts/traefik/values.yaml, charts/traefik-zerotrust/values.yaml) —
# five explicit per-file joins, deliberately NOT a charts/* wildcard (a
# catch-all would outlive the ticket and admit every future chart surface);
# build-charts.yaml and the suites ride the cf-55 arms above per the fix-round
# paragraph. A replan-added file joins THIS line.
# cf-55 ROUND 4 / C12 (2026-11-25, route F approved by D49; chunks/C12.md):
# .forgejo/workflows/renovate.yaml joins as an EXACT path — the first
# cf-55-round edit of that file (dev commit 93cb79107: the -full image swap
# behind the helm4-writes/helm3-builds digest cross-check gate plus the
# declared RENOVATE_BINARY_SOURCE pair, r2 APPROVED). The fix rounds admitted
# the builder path only and the C09 join above covered the locks + values, so
# the branch delta tripped this arm until the carryover fold — exact path,
# no .forgejo/workflows/* wildcard (main-sync/containers-build stay outside;
# C11's rename will flip the release line, not add a sibling — since
# superseded 2026-11-25: the C11 fold in this region joins main-sync
# explicitly, containers-build still stays outside).
# cf-55 ROUND 4 / C11 (2026-11-25, owner Q3 "rename, LANDS LAST";
# chunks/C11.md): the git mv renames the admitted builder path — the old
# .forgejo/workflows/release.yaml became build-charts.yaml (since renamed;
# the composed ".github/" twin entry stays forever, the deleted GitHub twin
# keeps its historical name). Two new per-file joins for the rename's own
# edits, neither wildcard-covered: .forgejo/workflows/main-sync.yaml (the
# anchor cite re-pin — the C09 header edit shifted the detect-step env block
# off :54, cites moved to the verified true number :57) and
# charts/prowlarr/Chart.yaml (its shipped comment re-truth; touching
# charts/** makes the rename merge the designed first fire under heal +
# calendar, plan Round-4 landing #4). The renamed suite, surface.sh and the
# strata pins ride the existing tests/* and charts/llama-swap/tests/*
# wildcards. A replan-added file joins THIS line.
# bug-board-preload-lean-consumer (2026-11-21, agent-test, C01 Tests): this ticket's own plan folder
# joins on the once-per-ticket rule (cf-106 precedent row) — its six in-scope
# files already ride tests/*, .rulesync/skills/* and .opencode/skills/*; the
# amendment is skill-side only (plan D8), so nothing else joins.
# cf-55 ROUND 5 (2026-11-26, chunks/C14-C16.md; D52-D59): the shared-marker
# adaptation edits the PRE-RENAME container-builder workflow (C14 ref rename
# + ancestor tolerance) and C15's git mv lands it as build-containers.yaml —
# both paths join (the mv surfaces the deleted pre-rename path as one side
# of the delta; the bare literal is quote-composed below so the ci-surface
# t8 containers-era sweep never reads this arm as a live claim).
# renovate.json joins for the pin-7 description re-pin, and the two services
# values files for the C16 per-slice replicas (D57 owner ruling). The
# renamed suite rides tests/*, the detect script scripts/*,
# charts/forgejo-runner/values.yaml the existing charts/forgejo-runner/*
# wildcard (C16 asked to verify — covered), and the prowlarr admit already
# stands from the C11 round (C13's fold is a no-op there). A replan-added
# file joins THIS line.
# cf-55 ROUND 5 / C15 (2026-11-26, D56; chunks/C15.md): the rename's
# collateral comment re-truths are forced on live surfaces by ci-surface
# t8's armed containers sweep — join lines extended with
# .github/workflows/docker-build.yaml:5 (the GitHub twin citing the forge
# builder) and containers/vllm-radiance-mxfp4/{Dockerfile,README.md}
# (first-build calendar-tag cites). Exact per-file joins, no wildcards;
# the rebuild round's "NO docker-build or vllm-radiance admits" premise
# assumed the branch touches neither — C15's fence says otherwise.
# cf-140 (2026-11-23, agent-test, C01 Tests): this ticket's own plan folder
# joins on the once-per-ticket rule (cf-143 own-folder precedent) — its
# committed docs (the dated plan file, STATE.json, DECISIONS.md, the chunk
# files) ride the new folder line; the C01 in-scope files (the rules source,
# the dispatch loop file, the pre-written suites, both gate suites) already
# ride "$RULES_SRC", ".agents/loops/*" and tests/*, so nothing else joins.
# cf-159 C28 (2026-12-04, test fold; D81): .forgejo/workflows/push-argocd.yaml
# joins as an EXACT path — the marker retirement's mandated comment re-cite
# (its build-charts.yaml anchor cite moved :111 -> :72 with the resolver-step
# deletion) is a changed path of this ticket. Comment-only this era: the
# post-loop pin below reddens any non-comment delta of that file, and its
# needs-scoped C19 gate bytes stay owned by forgejo-main-sync.sh t3. A future
# real edit joins with its own era admit.
# cf-178 C04 (2026-12-07, D41/D44): .agents/plans/templates/STATE.json joins as
# an EXACT path for the kickoff.session_model + kickoff.resolved_models keys the
# plan lane (code-pr, commit 2409fc751) added — `.agents/plans/templates/**` is
# the code-pr lane's grant and this union's base is the branch base, so the
# committed template edit is a changed path of this ticket (cf-140 C05's
# templates/PLAN.md line is the precedent). The admit is a SCOPE statement, not
# a content exemption: what pins the template's CONTENT is
# tests/cf178-model-routes R5, which parses the four resolved_models keys and
# refuses a dropped one; every other byte of that file stays unpinned by this
# suite and unowned by this union.
# GitHub-Actions retirement (2026-12-09, owner ruling, branch
# retire-github-actions): the .github -> .github_old archive move, the two
# migrated PR-gate workflows (.forgejo/workflows/rulesync.yaml +
# aislop.yaml), the rules/skill truth re-cites they force
# (.rulesync/rules/00-comments-and-slop.md — the aislop CI path sentence;
# skills/seaweedfs-debug/* — the docker-build claim the ci-surface t4 leg had
# been redding on main since the spec landed), and the owner-ruling plan file
# join as exact/DIR paths. Scope only: the archive's CONTENT is pinned by
# forgejo-ci-surface t2, the gate workflows by that suite's t1 and the
# aislop-pin-parity test, the prose by t4/x3/x5.
# cf-179 (2026-12-09, agent-test, coord-routed per the test-round ruling): the
# running ticket's own plan folder joins the admit (cf-178/cf-106 own-folder
# precedent, admitted ONCE for the whole ticket), and charts/ai-router/tests/*
# joins as a directory admit — the ticket's C01/C02 pytest surface under the
# new chart dir, the cf-86 charts/llama-swap/tests class (scope statements:
# tests/** is every pipeline run's sanctioned edit surface, and a chart tests/
# dir that the test session authored can never carry behaviour the c7
# in-scope law is meant to catch).
# cf-179 C01 review round M1 (2026-12-09, agent-test, coord-routed): the admit
# widens to the whole charts/ai-router/* tree — the new chart surface is the
# ticket's declared scope end to end (the cf-143 charts/radiance/* new-chart
# precedent), C01's changed-path set equals chunks/C01.md "Files in scope"
# exactly, and the chart machinery's CONTENT stays owned by this suite's own
# C01/C02 pytest contracts (the ledger grows by its documented step; a scope
# statement, not a content exemption).
# cf-179 C03 review round M1 (2026-12-09, agent-test, coord-routed):
# custom-values/gpu/prod-values.yaml joins the admit — C03's declared third
# leg in chunks/C03.md "Files in scope" (the litellm UUID leg + D24 pending
# notes), the per-ticket admits class of FRICTION line 13, in the one-path
# form of the cf-55 precedent line below (custom-values/infra).
# cf-179 C06 hand-back round (2026-12-10, agent-test): services/monitoring/
# prod/values.yaml joins — C06's declared first leg in chunks/C06.md "Files
# in scope" (the litellm inline dashboard entry; its CONTENT is owned by
# tests/services/litellm-dashboards.sh), same per-ticket class; the
# dashboard-fingerprints arm there keeps the grafana surface honest.
# cf-179 C07 carry round (2026-12-10, agent-test): .agents/notes/
# 2026-12-10-cf-179-ai-router-transition-contract.md joins — the C07-declared
# transition runbook on the dev-writable notes surface (the ticket folder and
# tests/** are DENY for the dev role; the runbook's own §8 records the
# host-drift fact: its session's floor denied .agents/plans while the roster
# said allow, D22 class). One-file admit, same per-ticket class and the
# individual-file idiom of the strata/radiance note admits above.
# cf-179 AM-17 owner-review round (2026-12-10, agent-test, second card reopen):
# the chart rename ai-router->litellm (0c9e94a24) re-homes the whole ticket
# chart surface — charts/litellm/* joins as the directory admit the
# charts/ai-router/* line below became (that old path no longer exists; its
# admit stays as dated history). The dashboard delivery move (e754038fe) adds
# services/monitoring/prod/dashboards/* (the repo json file) and the one
# umbrella template services/monitoring/prod/templates/
# configmap-grafana-dashboards-litellm.yaml — the services/monitoring
# delivery surface the C06 admit declared, same per-ticket class; CONTENT is
# owned by tests/services/litellm-dashboards.sh (c3 fingerprints + c1 chain).
# cf-179 AM-22 round (2026-12-10, D38 wave 7b3fff9c0): the CNPG gpu-pg-litellm
# rail + its initdb secret land as the umbrella templates
# services/gpu/prod/templates/pg-litellm{,-secret}.yaml — sibling files of the
# already-owned pg-coder/pg-open-webui pair (same house shape, same surface),
# admitted per-file, dated; CONTENT is owned by the wave's own dev lanes.
# AD-273 (2026-12-15, agent-dev-pr, coord-routed per DECISIONS D8): this ticket's
# own plan folder joins on the once-per-ticket rule (cf-254 own-plan-folder
# precedent), and .agents/plans/templates/QUESTIONS.md joins as an EXACT path
# beside the cf-140 C05 templates/PLAN.md + cf-178 C04 templates/STATE.json
# lines — C01 minted the template. SCOPE admit only, no content exemption.
# AD-314 (2026-12-18, agent-test, coord-routed): this ticket's own plan folder
# joins on the once-per-ticket rule (cf-254/cf-106 own-plan-folder precedent,
# D40 three-walker coherence with gate.sh t14 + rulesync-surface.sh c8). SCOPE
# admit only, no content exemption.
# AD-308 (2026-12-18, agent-test): the running ticket's own plan folder joins
# on the same once-per-ticket rule (D9; cf-254/cf-205 precedent) — SCOPE admit
# only, no content exemption.
# AD-374 (2026-12-19, agent-test): this ticket's own plan folder joins on the
# once-per-ticket rule (cf-254/cf-106 own-plan-folder precedent, D40
# three-walker coherence with rulesync-surface.sh c8). SCOPE admit only, no
# content exemption.
# AD-386 (2026-12-19, agent-test): this ticket's own plan folder joins on the
# once-per-ticket rule (cf-254/cf-106 own-plan-folder precedent, D40
# three-walker coherence with gate.sh t14 + rulesync-surface.sh c8). SCOPE
# admit only, no content exemption.
# AD-503 (2026-12-25, agent-test): this ticket's own plan folder joins on the
# once-per-ticket rule (cf-254/cf-106 own-plan-folder precedent, D40
# three-walker coherence with gate.sh t14 + rulesync-surface.sh c8). SCOPE
# admit only, no content exemption.
if want c7; then
  { git diff --name-only "$BASE" || true; git ls-files --others --exclude-standard; } | sort -u >"$TMP/changed.txt"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      "AGENTS.md"|"$RULES_SRC"|"$PERM_SRC"|"$PERM_GEN"|tests/*|"$FEATURE"/*|\
      "$FEATURE2"/*|"$FEATURE3"/*|"$FEATURE4"/*|scripts/*|.rulesync/commands/pipeline-boards-hourly.md|\
      .opencode/commands/pipeline-boards-hourly.md|\
      .rulesync/subagents/agent-board-coord.md|.opencode/agents/agent-board-coord.md|\
      .rulesync/subagents/agent-coord.md|.opencode/agents/agent-coord.md|\
      .rulesync/skills/agents-kickoff/SKILL.md|.opencode/skills/agents-kickoff/SKILL.md|\
      .rulesync/skills/agents-role-coord/SKILL.md|.opencode/skills/agents-role-coord/SKILL.md|\
      .rulesync/commands/pipeline-boards.md|.opencode/commands/pipeline-boards.md|\
      .rulesync/skills/boards/*|.opencode/skills/boards/*|\
      .rulesync/subagents/agent-test.md|.opencode/agents/agent-test.md|\
      .rulesync/skills/agents-sync/references/pipeline-overview.md|.opencode/skills/agents-sync/references/pipeline-overview.md|\
      .rulesync/skills/agents-role-test/*|.opencode/skills/agents-role-test/*|\
      skills/cicd*/*|\
      .agents/plans/2026/2026-10-bug-kickoff-mints-run-branch/*|\
      .agents/plans/2026/2026-10-bug-session-origin-no-line/*|\
      .agents/plans/2026/2026-10-bug-tests-edit-perms/*|\
      .rulesync/subagents/*|.opencode/agents/*|.rulesync/commands/*|.opencode/commands/*|\
      .rulesync/skills/*|.opencode/skills/*|.opencode/opencode.jsonc|\
      .agents/plans/2026/2026-10-cf-58-feat-standalone-agent-merge/*|\
      .agents/plans/2026/2026-10-bug-board-coord-dev-boards-allow/*|\
      skills/wekan/*|containers/wekan-mcp/*|skills/cicd*/*|.opencode/plugin/board""-context/*|\
      .opencode/plugin/card-runner/*|\
      .opencode/plugin/dep-mgr-posture/*|\
      .opencode/plugin/question-notify/*|.agents/loops/*|\
      .agents/plans/2026/2026-10-cf-75-bug-wekan-mcp-skill/*|\
      .agents/plans/2026/2026-10-docs-wekan-mcp-arg-ergonomics/*|\
      .agents/plans/2026/2026-10-chore-board-tick-cleanup/*|\
      .agents/plans/2026/2026-10-cf-68-feat-wekan-mcp-create-list/*|\
      .agents/plans/2026/2026-10-cf-83-refactor-strata-flash/*|\
      .agents/plans/2026/2026-10-cf-85-refactor-wekan-slug-session-link/*|\
      .agents/plans/2026/2026-10-cf-72-chore-coord-git-read-globs/*|\
      .agents/plans/2026-10-30-chore-coord-surface-grants.md|\
      .agents/plans/2026/2026-10-cf-86-feat-more-strata-models/*|\
      charts/llama-swap/values.yaml|charts/llama-swap/templates/configmap-strata-profile.yaml|\
      services/gpu-ai/prod/values.yaml|charts/llama-swap/tests/*|\
      .agents/notes/strata-host-prep-gpu-ai.md|charts/llama-swap/README.md|\
      containers/strata/Dockerfile|containers/strata/README.md|\
      containers/strata/files/fetch_models.sh|containers/strata/files/hf_fetch.py|\
      containers/strata/files/byte_pins.env|containers/strata/tests/test_dockerfile.py|\
      containers/strata/carry/ornith-q36.patch|\
      .agents/plans/2026/2026-10-cf-90-feat-board-coord-improvements/*|\
      .agents/plans/2026/2026-10-cf-96-feat-dep-tracking-card-pickup/*|\
      charts/coder/coder-templates/kubernetes/main.tf|charts/coder/coder-templates/kubernetes-hardened/main.tf|\
      skills/wekan/*|\
      .agents/plans/2026/2026-11-cf-106-feat-coord-fixes/*|\
      .agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/*|\
      .agents/plans/2026/2026-11-cf-126-feat-compaction-pipeline-sessions/*|\
      .openchamber/project.json|\
      tests/openchamber-project/default-summary-instructions.txt|\
      .agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/*|\
      charts/radiance/*|charts/amd-gpu/*|charts/vllm/tests/*|charts/wekan/*|charts/ai-router/*|charts/litellm/*|\
      services/gpu/prod/templates/pg-litellm.yaml|\
      services/gpu/prod/templates/pg-litellm-secret.yaml|\
      services/monitoring/prod/dashboards/*|\
      services/monitoring/prod/templates/configmap-grafana-dashboards-litellm.yaml|\
      .github/workflows/vllm-render-tests.yaml|.github/workflows/radiance-render-tests.yaml|\
      .github/workflows/amd-gpu-render-tests.yaml|\
      .agents/notes/vllm-on-target-acceptance.md|.agents/notes/radiance-on-target-acceptance.md|\
      .agents/notes/radiance-second-gpu-tp2.md|\
      .agents/plans/2026/2026-11-cf-55-feat-helm-builds-to-forgejo/*|\
      .forgejo/workflows/build-charts.yaml|".github/"workflows/release.yaml|\
      custom-values/infra/prod-values.yaml|skills/cicd*/*|\
      containers/renovate-mcp/Dockerfile|\
      charts/forgejo-runner/*|containers/forgejo-runner/*|\
      charts/base/Chart.lock|charts/traefik/Chart.lock|charts/traefik-zerotrust/Chart.lock|\
      charts/traefik/values.yaml|charts/traefik-zerotrust/values.yaml|\
      .forgejo/workflows/renovate.yaml|\
      .forgejo/workflows/main-sync.yaml|charts/prowlarr/Chart.yaml|\
      .forgejo/workflows/"containers-build".yaml|.forgejo/workflows/build-containers.yaml|renovate.json|\
      .forgejo/workflows/push-argocd.yaml|\
      .github/workflows/docker-build.yaml|containers/vllm-radiance-mxfp4/Dockerfile|containers/vllm-radiance-mxfp4/README.md|\
      services/dev/prod/values.yaml|services/gpu/prod/values.yaml|\
      .agents/plans/2026/2026-11-bug-board-preload-lean-consumer/*|\
      .agents/plans/2026-11-07-bug-question-notify-instance-fanout.md|\
      .agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/*|\
      .agents/plans/templates/PLAN.md|\
      .agents/plans/templates/STATE.json|\
      .agents/plans/templates/QUESTIONS.md|\
      .agents/plans/2026/2026-12-ad-273-feat-coord-question-triage/*|\
      .agents/plans/2026/2026-12-ad-314-chore-research-flag-investigation/*|\
      .agents/plans/2026/2026-11-cf-160-feat-move-gpus-to-gpu-cluster/*|\
      .agents/plans/2026/2026-11-cf-161-chore-update-radiance/*|\
      .agents/plans/2026/2026-12-cf-168-feat-cards-top-of-lists/*|\
      .agents/plans/2026/2026-12-cf-169-feat-wekan-mcp-card-full-detail/*|\
      .agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/*|\
      .agents/plans/2026/2026-12-cf-179-feat-implement-litellm/*|\
      .agents/plans/2026/2026-12-cf-196-feat-board-rules-write-access/*|\
      .agents/plans/2026/2026-12-cf-197-refactor-agent-permissions-skills-audit/*|\
      .agents/plans/PERMISSIONS-INVENTORY.md|\
      .agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/*|\
      .agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning/*|\
      .agents/plans/2026/2026-12-cf-259-feat-drop-down-support/*|\
      custom-values/gpu/prod-values.yaml|services/monitoring/prod/values.yaml|\
      .agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md|\
      services/proxy-local/prod/values.yaml|services/proxy-remote/prod/values.yaml|\
      .github/workflows/llama-swap-tools-tests.yaml|\
      .agents/notes/radiance-multi-instance-roster.md|\
      .agents/notes/radiance-q27-boot.md|.agents/notes/radiance-host-tuning.md|\
      .gitignore|package.json|package-lock.json|tsconfig.opencode.json|\
      .opencode/plugin/package.json|.opencode/plugin/pipeline-locks/*|\
      .github_old/*|.forgejo/workflows/rulesync.yaml|.forgejo/workflows/aislop.yaml|\
      .rulesync/rules/00-comments-and-slop.md|skills/seaweedfs-debug/*|\
      .agents/notes/2026-12-11-cf-205-urgency-tier-design-note.md|\
      .agents/plans/2026-12-09-chore-retire-github-actions.md|\
      .agents/plans/2026/2026-12-cf-194-bug-card-runner-tools-registration/*|\
      .agents/plans/2026/2026-12-feat-step10-deploy-watch/*|\
      .agents/plans/2026/2026-12-chore-agent-fleet-cleanup/*|\
      .agents/plans/2026/2026-12-ad-309-chore-dep-mgr-fine-tune/*|\
      .agents/plans/2026/2026-12-ad-306-bug-renovate-sweep-envelope-fix/*|\
      .agents/plans/2026/2026-12-chore-reconcile-must-call-context/*|\
      .agents/plans/2026/2026-12-ad-374-chore-reconcile-low-priority-context/*|\
      .agents/plans/2026/2026-12-ad-386-chore-fine-tune-agent-board/*|\
      .agents/plans/2026/2026-12-ad-503-feat-gptr-research-hardening/*|\
      .agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/*|\
      .gitattributes|\
      charts/hivetools/*|charts/langfuse/*|charts/supabase/*|\
      .agents/plans/2026/2026-12-ad-310-chore-deploy-coord-handoff/*|\
      .agents/plans/2026/2026-12-ad-308-chore-fine-tune/*|\
      .agents/plans/2026/2026-12-chore-gpu-model-fleet-cleanup/*|\
      charts/immich-analyze/*|charts/vllm/*|charts/minuspod/*|storm-runs/*) : ;;
      *) fail "c7: path outside C04's in-scope set: $p (base: $BASE; cf-124 plan-folder + cf-143 radiance + cf-55 chart-half + cf-140 C20 admits + cf-140 C05 templates/PLAN.md admit + cf-160 relocated-fleet admits and cf-161 plan-folder admit and cf-159 C28 push-argocd comment-only admit in the union and cf-178 plan-folder admit and cf-178 C04 templates/STATE.json admit and the 2026-12-09 GitHub-Actions-retirement admits and cf-179 plan-folder + charts/ai-router chart-tree admits (C01 review M1, cf-143 radiance precedent) and cf-179 C03 custom-values/gpu leg admit (C03 review M1, cf-55 precedent) and cf-179 C06 services/monitoring dashboard-entry admit (C06 hand-back) and cf-179 C07 transition-runbook note admit (C07 carry) and cf-179 AM-17 owner-review renames admit (charts/litellm tree + monitoring dashboard delivery) and cf-179 AM-22 D38 CNPG-rail admits (pg-litellm.yaml + pg-litellm-secret.yaml umbrella templates) and cf-196 own-plan-folder + charts/wekan directory admit and cf-197 own-plan-folder + plans-root PERMISSIONS-INVENTORY.md admits and cf-205 C05 urgency design-note + cf-205 C15 transition-contract note admits on the cf-179 C07 per-file .agents/notes class and cf-205 own-plan-folder directory admit (the ticket's own folder, cf-196/cf-178 precedent) and cf-254 own-plan-folder directory admit (the ticket's own folder, same precedent) in the union and the cf-194 plan-folder admit and the feat-step10-deploy-watch plan-folder admit (the ticket's own folder, cf-196/cf-254 precedent), D40 three-walker coherence)" ;;
    esac
  done <"$TMP/changed.txt"
  # cf-159 C28 era pin: the push-argocd.yaml admit is COMMENT-ONLY — the one
  # sanctioned delta is the build-charts.yaml anchor re-cite (D81). Every
  # added/removed line of that file's diff against $BASE must be a YAML
  # comment; the needs-scoped C19 gate bytes stay owned by forgejo-main-sync.sh
  # t3, so a non-comment edit here is scope escape, not a re-pin.
  if git diff --name-only "$BASE" | grep -qxF '.forgejo/workflows/push-argocd.yaml'; then
    if git diff "$BASE" -- .forgejo/workflows/push-argocd.yaml \
         | grep -E '^[+-]' | grep -vE '^(\+\+\+|---)' \
         | grep -qvE '^[+-][[:space:]]*(#|$)'; then
      fail "c7: the .forgejo/workflows/push-argocd.yaml delta is not comment-lines-only — the cf-159 C28 admit sanctioned only the build-charts.yaml re-cite (D81); a non-comment edit needs its own era admit (the needs-scoped C19 gate stays byte-frozen)"
    fi
  fi
  ok "c7: changed paths limited to the in-scope files (C04 set + cf-50/cf-52 + tests-edit-perms D4/D9 + cf-58 agent-surface + cf-75 wekan-mcp/card-runner/plan-folder + cf-85/cf-72/board-tick-cleanup plan-folder widenings + cf-88 surface-grants root plan doc + cf-86 plan-folder/serving-files/docs/image-build-surface widenings + cf-96 plan-folder and C09 coder-template admits + cf-106 own-folder admit + cf-124 plan-folder admit + cf-126 own-folder + D37 artifact admits (.openchamber/project.json + canonical fixture) + cf-143 plan-folder/new-chart-trees/vllm-tests-era/workflows/docs admits + cf-55 own-folder + chart-half surface admits (Forgejo release builder, deleted GitHub twin, C04 infra values, helm-chart-creation skill, renovate-mcp comment truth) + cf-55 fix-round directory admits (charts/forgejo-runner, containers/forgejo-runner) + cf-123 own-folder admit (bug-board-preload-lean-consumer) + 2026-11-07 fan-out-dedup standalone root plan doc + cf-55 round-4/C09 per-file admits (the three regenerated drift-trio Chart.locks + the two traefik values files, D51-Q1/Q3) + cf-55 round-4/C12 admit (the renovate workflow's -full image+env pair behind the digest gate, D49, dev 93cb79107) + cf-140 C20 admits (.gitignore, npm surface package.json + package-lock.json, tsconfig.opencode.json, scoped .opencode/plugin/package.json, pipeline-locks type-widening cast) + cf-159 C28 push-argocd comment-only admit (the build-charts.yaml re-cite; the post-loop pin reddens any non-comment delta of that file) + the 2026-12-09 GitHub-Actions-retirement admits (.github_old archive, migrated rulesync/aislop gate workflows, rules/skill truth re-cites, owner-ruling plan file) + cf-179 C03 custom-values/gpu/prod-values.yaml per-ticket leg admit (C03 review M1, cf-55 custom-values/infra precedent) + cf-179 C06 services/monitoring/prod/values.yaml per-ticket leg admit (C06 hand-back, the declared inline-dashboard-entry leg) + cf-179 C07 .agents/notes transition-runbook per-file admit (C07 carry, the dev-writable notes surface) + cf-179 AM-17 owner-review round admits (charts/litellm/* renamed tree directory, services/monitoring/prod/dashboards/* repo json file, configmap-grafana-dashboards-litellm.yaml umbrella template) + cf-179 AM-22 D38 CNPG-rail admits (services/gpu/prod/templates/pg-litellm.yaml + pg-litellm-secret.yaml, the gpu-pg-litellm cluster + initdb secret pair) + the cf-196 own-plan-folder admit and charts/wekan directory admit (the lane-inert rules/ home; once-per-ticket rule + cf-143 directory precedent) + the cf-197 own-plan-folder admit and plans-root PERMISSIONS-INVENTORY.md admit (C01 stages the audit deliverable at plans root: implementer lanes are depth-2-denied from ticket folders) + cf-205 C05 urgency design-note per-file .agents/notes admit on the cf-179 C07 class + cf-205 own-plan-folder directory admit (the ticket's own folder, cf-196/cf-178 precedent) ; base: $BASE)"
fi

# --- c8: no other AGENTS.md section changed (C04 AC4) ---------------------------
# Section-level comparison, not line-level: an in-line extension reads as
# deletion+addition and would hide a cross-section edit in a line diff.
# board-tick-cleanup C02 widens the allowed set with "Pipeline worker
# iterations" — the OQ10 docs-only truth task + silence rule edit exactly that
# section's worker sentence (chunks/C02.md Tasks; AGENTS.md regenerates from
# the sanctioned .rulesync/rules/overview.md delta). cf-124 C05 (AC7, D28)
# widens it further with "Hard rules" — the gated-mint clause is an approved
# amendment to the feature-branch hard rule, mandated in overview.md and
# regenerated into AGENTS.md by exactly that section (its content is pinned by
# c12, the same division of duty as every other widened section).
# cf-6 (merged on main) and the cf-55 re-anchor round (2026-11-16, DECISIONS
# D31/D32) both rewrite "Hard rules" — the calendar-tag/forge-builder
# sentence and the chart release clause + instance credential law. The
# merged cf-6 wave landed its section edit without widening this arm (its
# chunk gates saw AGENTS.md committed); at cf-55's final review the section
# differs from the base for real, so the set names it now.
# GitHub-Actions retirement (2026-12-09, owner ruling): PREAMBLE ("Comments
# and code quality") joins the allowed set — the aislop CI sentence that
# opens it names the workflow home, and the gate moved to
# .forgejo/workflows/aislop.yaml with the Actions budget retirement. The
# section's other sentences are byte-untouched (c1-c6 + the parity test own
# the pin content).
# AD-478 C06: "References" joins the allowed set — its only delta is the
# cicd home re-pin (skills/helm-chart-creation/references/ →
# skills/cicd-helm-chart-creation/references/ in .rulesync/rules/overview.md,
# regenerated into AGENTS.md). The path edit is correct; the fence admits
# the section, it does not revert the edit.
if want c8; then
  if git diff --quiet "$BASE" -- AGENTS.md 2>/dev/null; then
    ok "c8: AGENTS.md shows no delta vs $BASE (committed) — content checks c2-c6 carry the gate"
  else
    git show "$BASE:AGENTS.md" >"$TMP/old-agents.md" 2>/dev/null || fail "c8: cannot read AGENTS.md at $BASE"
    python3 - "$TMP/old-agents.md" AGENTS.md <<'EOF'
import re, sys
def sections(path):
    out, name, buf = {}, "PREAMBLE", []
    for line in open(path).read().splitlines(keepends=True):
        m = re.match(r"^## +(.+?)\s*$", line)
        if m:
            out[name] = "".join(buf); name, buf = m.group(1), []
        else:
            buf.append(line)
    out[name] = "".join(buf)
    return out
old, new = sections(sys.argv[1]), sections(sys.argv[2])
allowed = {"Where things live", "MCP servers", "Agents", "Feature pipeline (agent-*)", "Pipeline specifics in this repo",
           "Pipeline worker iterations", "Hard rules", "PREAMBLE", "References (read on demand, not upfront)"}
changed = [n for n in old if old.get(n) != new.get(n)]
extra = [n for n in new if n not in old]
if extra:
    changed += [f"(new section: {n})" for n in extra]
if not changed:
    print("no sections changed"); sys.exit(0)
print("changed sections: " + ", ".join(sorted(changed)))
bad = [n for n in changed if n.split(": ", 1)[-1] not in allowed]
if bad:
    print("VIOLATION: " + ", ".join(bad) + f" — allowed: {sorted(allowed)}")
    sys.exit(1)
EOF
    ok "c8: only allowed AGENTS.md sections changed vs $BASE"
  fi
fi

# --- c9: cf-58 AGENTS.md + rules content — Lifecycle wording + dev family --------
# C05: the board-coord specifics bullet re-names the checklist (Lifecycle,
# eight stages, checked-stages-only) and the old slash-enumeration naming
# Research-as-checklist is gone. C04: a STANDALONE dev-family entry (the
# line naming dev-local/dev-pr WITHOUT the agent- prefix — the pipeline
# family cannot satisfy it). Red before C04/C05 — the new wording is absent
# and the retired enumeration still present.
if want c9; then
  for f in AGENTS.md "$RULES_SRC"; do
    python3 "$TMP/negwin.py" --ci "$f" 400 'lifecycle' 'checked' \
      || fail "c9[cf-58 C05]: $f lacks the Lifecycle wording (checked-stages-only — the board-coord bullet rewrite; red before C05)"
    # cf-178 C02 re-pin (DECISIONS D13 rulings 2+3), re-pinned AGAIN AD-296
    # C05 (Q15): the paragraph names the 12-item generation AND the nine-name
    # blank default (Deployment joins per Q15, superseding D16/OQ3) — the
    # superseded eight-name default becomes a reject below.
    python3 "$TMP/negwin.py" --ci "$f" 700 'lifecycle' '12-item' \
      || fail "c9[cf-124 C01, re-pinned cf-178 C02]: $f's board-coord paragraph does not name the 12-item checklist (the generation the owner ruled on 2026-12-06)"
    python3 "$TMP/negwin.py" --ci "$f" 900 'default' 'nine default stage names' \
      || fail "c9[cf-124 C01, re-pinned AD-296 C05/Q15]: $f never pairs the blank default with the NINE default stage names (Deployment joins per Q15, superseding D16/OQ3)"
    python3 "$TMP/negwin.py" --ci "$f" 900 'stop set' 'Research' \
      || fail "c9[AD-309 C02]: $f's board-coord paragraph does not pair the HITL stop set with Research (the corrected roster Research/Planning/Final Review/Deployment — Q1, owner)"
    if grep -q 'three-item stop set' "$f"; then
      fail "c9[AD-309 C02 AC1]: $f still states the three-item stop set as current — the corrected roster replaces it on every current-state surface"
    fi
    python3 "$TMP/negwin.py" --ci "$f" 1200 'lifecycle' 'kickoff (rename + worktree)' \
      || fail "c9[cf-124 C01, re-pinned cf-178 C02]: $f's stage sentence never names the merged leading stage — the paragraph must show what the checklist starts with (the two separate leading gates are gone)"
    if grep -qE 'the 11-item checklist|the 13-item checklist|seven stages|nine-stage default|eight default stage names|eight-name default' "$f"; then
      fail "c9[cf-124 C01 negative, widened cf-178 C02 + AD-296 C05]: $f still carries a superseded count (11-item / 13-item checklist, seven stages, nine-stage default, the eight-name default Q15 replaced) — this is a current-state summary surface; the generation move must rewrite it in the same commit"
    fi
    if grep -qE 'Model\(s\)[[:space:]]*/[[:space:]]*Research([[:space:]]*/[[:space:]]*Human| checklists)' "$f"; then
      fail "c9[cf-58 C05]: $f still enumerates the retired Research CHECKLIST (Model(s)/Research/... or 'Research checklists') — the LABEL wording may stay, the checklist enumeration must become Lifecycle"
    fi
    python3 - "$f" <<'PY' || fail "c9[cf-58 C04]: $f has no standalone dev-family line (a line naming dev-local AND dev-pr without the agent- prefix — red before C04)"
import sys
lines = open(sys.argv[1]).read().splitlines()
hits = [l for l in lines if "dev-local" in l and "dev-pr" in l]
standalone = [l for l in hits if "agent-" not in l]
sys.exit(0 if standalone else 1)
PY
  done
  ok "c9: AGENTS.md + rules carry the cf-178 Lifecycle wording (12-item checklist, the eight-name default stated as the nine legs it covers, the merged leading stage named, superseded counts rejected), the retired Research-checklist enumeration is gone, and the standalone dev family has its own entry"
fi

# --- c10: the worker alert sentence covers every stop path (cf-106 C03b AC6/AC7) -------
if want c10; then
  # The alert sentence is the one place AGENTS.md states when a scheduled tick
  # stays quiet. C03b extends it from "the coord marked it no-work" to "EVERY stop
  # path marks and archives, including the gate/tick stops" — the generated file
  # and the rules source must both carry it (rulesync parity is c1's job; here the
  # claim itself is pinned on both surfaces so neither drifts alone).
  for f in "$RULES_SRC" AGENTS.md; do
    [ -f "$f" ] || fail "c10[cf-106 C03b AC6]: $f missing (harness fault)"
    python3 "$TMP/negwin.py" --ci "$f" 400 'scheduled' 'no-work' \
      || fail "c10[cf-106 C03b AC6]: $f lost the silence-rule clause (the scheduled finished push happens unless the coord marked the session no-work) — HOLD arm, it must survive C03b's edit"
    python3 "$TMP/negwin.py" --ci "$f" 400 'no-op marker' 'stop' 'mark' \
      || fail "c10[cf-106 C03b AC6]: $f's alert sentence never pairs the no-op marker with the STOP paths in one passage — C03b's point is that a tick ending on a gate SKIP / LIVE-with-cards / board-check stop marks and archives too, and the generated rule must say so or AGENTS.md contradicts the boards skill (red until C03b edits the rules source and regenerates)"
  done
  # Negative control: the pin must not be satisfied by today's marker sentence —
  # the coverage words must actually be next to it. A copy with the stop-path
  # wording moved 1200 chars away must fail.
  python3 - "$RULES_SRC" "$TMP/rules-moved.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
i = t.find("no-op marker")
pad = " ".join(f"filler {k}" for k in range(240))
open(sys.argv[2], "w", encoding="utf-8").write(t[:i] + "no-op marker " + pad + "marks every stop path" + t[i + len("no-op marker"):])
PY
  if python3 "$TMP/negwin.py" --ci "$TMP/rules-moved.md" 400 'no-op marker' 'stop' 'mark' >/dev/null 2>&1; then
    fail "c10 control: the coverage wording separated from the marker sentence by 1200 chars of filler still passed — the window pin does not require the coverage to ride the alert sentence"
  fi
  ok "c10[cf-106 C03b AC6/AC7]: the silence clause survives and the alert sentence gains the stop-path coverage on rules source and generated AGENTS.md alike"
fi

# --- c11: the worker paragraph — one loop file, the ruled model, per-card Provider (cf-106 C10 AC4) ---
if want c11; then
  # C10's rules edit lands here: the pipeline-worker paragraph names ONE loop
  # file, the owner-ruled runner model, and Provider routing per card. Both
  # surfaces are pinned (rulesync regenerates AGENTS.md from the source; the
  # claim must be present on each so a one-sided edit reddens).
  for f in "$RULES_SRC" AGENTS.md; do
    [ -f "$f" ] || fail "c11[cf-106 C10 AC4]: $f missing (harness fault)"
    # The needle is the COMPLETE served id, never its superseded prefix: D35
    # retired gpu-ai/qwen3.8-flash-next-radiance and that string is a literal
    # prefix of what ships, so the old needle stayed green through the re-pin
    # (D83). The plant below is this arm's proof of teeth.
    python3 "$TMP/negwin.py" --ci "$f" 900 'loop' 'gpu-ai/qwen3.8-flash-next-radiance-long-context' \
      || fail "c11[cf-106 C10 AC4, re-pinned cf-178 C07]: $f does not pair the loop/worker paragraph with the owner-ruled runner model gpu-ai/qwen3.8-flash-next-radiance-long-context — the runner literal moved cf-106 OQ-14 2026-11-03 (27b-q4) -> owner ruling 2026-11-09 (strata-q4) -> owner ruling 2026-11-22 (radiance, 2026-11-feat-radiance-multi-instance D16) -> owner rulings 5 + 6 of 2026-12-07 (cf-178, the served id, D35)"
    # The paragraph must cite the chain, not just the newest date: the
    # supersession is by citation, never by deletion (D23).
    python3 "$TMP/negwin.py" --ci "$f" 1200 'gpu-ai/qwen3.8-flash-next-radiance-long-context' '2026-11-22' \
      || fail "c11[cf-106 C10 AC4, re-pinned cf-178 C07]: $f names the served runner literal without the dated ruling behind the row it superseded (2026-11-22) in the same paragraph"
    python3 "$TMP/negwin.py" --ci "$f" 1200 'gpu-ai/qwen3.8-flash-next-radiance-long-context' '2026-12-07' \
      || fail "c11[cf-178 C07 AC3]: $f names the served runner literal without the ruling that moved the row to it (2026-12-07) in the same paragraph — the chain must end where the literal lives"
    python3 "$TMP/negwin.py" --ci "$f" 1200 'runner model' 'cf-106 OQ-14' \
      || fail "c11[cf-106 C10 AC4, re-pinned 2026-11-22]: $f's runner-model sentence lost the chain origin (cf-106 OQ-14) — the 2026-11-22 ruling supersedes 2026-11-09, which superseded OQ-14; the paragraph keeps the chain"
    python3 "$TMP/negwin.py" --ci "$f" 900 'loop' 'one' 'pipeline-worker.md' \
      || fail "c11[cf-106 C10 AC4]: $f still describes the loop surface as a pair — the paragraph must name the single pipeline-worker.md runner"
    # cf-205 C15 dated re-anchor of what this arm proves (2026-12-14, routed
    # repair; the older discipline — literal negwin needles, one honest spelling
    # per window call — stands): the provider+rout DISJUNCTION went vacuous when
    # the two-provider paragraph landed — that prose legitimately co-locates
    # "providers" with "route:*"/"ai-router" within 900 chars, so the loose
    # 'rout' spelling satisfied the arm even in the routing-deleted control copy
    # (the control caught it: the needle was the lie, not the prose — no
    # AGENTS.md contortions). The arm now pins the Provider-label routing
    # SENTENCE itself, the exact shape the vacuity control locates and deletes:
    # its two clauses must co-locate, and neither string exists anywhere else in
    # the two files.
    if ! python3 "$TMP/negwin.py" --ci "$f" 900 'per-card routing inside the run' 'no provider filter' \
        >"$TMP/c11-route.out" 2>&1; then
      cat "$TMP/c11-route.out" >&2
      fail "c11[cf-106 C10 AC4, re-pinned cf-178 C07, needle tightened cf-205 C15]: $f does not state the Provider-label routing law (the per-card routing sentence and its no-provider-filter clause must co-locate) — the scheduler split is retired, and so is the loose rout spelling the two-provider prose made vacuous"
    fi
    strays=$(grep -inE 'pipeline-worker-local|two loop (files|tasks)|both loop tasks' "$f" || true)
    [ -z "$strays" ] || { printf '%s\n' "$strays" >&2; fail "c11[cf-106 C10 AC4]: $f still names the retired second loop task in current-state prose"; }
    # The gate/LIVE/Timeout sentences stay accurate through the rewrite (C10 task).
    for tok in 'LIVE' 'Timeout'; do
      grep -qF "$tok" "$f" || fail "c11[cf-106 C10 AC4]: $f lost the '$tok' sentence — the gate/Timeout wording stays accurate, C10 does not rewrite it"
    done
  done
  # Teeth (D83): a needle that is a prefix of what ships is green without
  # guarding. Plant the superseded id into a scratch copy of the rules source —
  # the served-id window must fail against it. The superseded spelling is
  # DERIVED from the served one so this suite carries no contiguous stale byte.
  SERVED_ID="gpu-ai/qwen3.8-flash-next-radiance-long-context"
  SUPERSEDED_ID="${SERVED_ID%-long-context}"
  sed "s|$SERVED_ID|$SUPERSEDED_ID|g" "$RULES_SRC" >"$TMP/c11-oldid.md"
  if cmp -s "$RULES_SRC" "$TMP/c11-oldid.md"; then
    fail "c11 control: the planted superseded id left the rules copy byte-identical — the mutant never fired, so the runner needle proves nothing"
  fi
  if python3 "$TMP/negwin.py" --ci "$TMP/c11-oldid.md" 900 'loop' "$SERVED_ID" >/dev/null 2>&1; then
    fail "c11 control: a rules copy whose runner row is the superseded public id still satisfied the needle — the arm is prefix-vacuous (D83)"
  fi
  # Fabricated-drift control: restoring the pair sentence must redden the sweep.
  python3 - "$RULES_SRC" "$TMP/rules-pair.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(
    t + "\nThe two loop tasks, pipeline-worker.md and pipeline-worker-local.md, split the hourly ticks.\n")
PY
  if ! grep -qiE 'pipeline-worker-local|two loop (files|tasks)' "$TMP/rules-pair.md"; then
    fail "c11 control: the fabricated pair sentence was not caught by the sweep (the guard is inert)"
  fi
  # Negative control for the routing arm: with the routing sentence deleted
  # the disjunction must fail, and its failure must name one of the three
  # alternatives — a control that only asserts "fails" cannot see a dead
  # branch of the alternation.
  if ! python3 - "$RULES_SRC" "$TMP/rules-noroute.md" <<'PY'
import re, sys
t = open(sys.argv[1], encoding="utf-8").read()
# The inter-word gap is \s+, not a literal space: the canonical AGENTS.md
# wraps the sentence, and a literal space cannot cross a newline even under
# re.S — a locator shape-coupled to incidental wrapping is inert on the base
# shape (V1, 2026-11-24). AD-386 C03 re-pin: the locator rides the CURRENT
# sentence tail (the assume-Local default sentence the C03 edit at 8706ac988
# landed — the pre-C03 "unlabeled-card ask)" tail is gone from the tree).
m = re.search(r"The\s+Provider label is per-card routing.*?removed entirely, AD-386 owner\s+instruction 2026-12-19\)\.\s", t, re.S)
if not m:
    sys.exit("c11 control: the routing sentence is not in the expected shape in " + sys.argv[1])
open(sys.argv[2], "w", encoding="utf-8").write(t[:m.start()] + t[m.end():])
PY
  then
    fail "c11 control: the routing-deleted copy could not be fabricated (fixture fault)"
  fi
  # cf-205 C15: the control runs the SAME tightened needle pair as the live arm
  # (a control probing a looser law than the arm is exactly the drift class D83
  # warns about — the pair is exact).
  if python3 "$TMP/negwin.py" --ci "$TMP/rules-noroute.md" 900 'per-card routing inside the run' 'no provider filter' >"$TMP/noroute.out" 2>&1; then
    fail "c11 control: the routing-passage-deleted copy still satisfies the per-card routing arm — the needle is inert"
  fi
  if ! grep -qE 'missing needle: (per-card routing inside the run|no provider filter)' "$TMP/noroute.out"; then
    cat "$TMP/noroute.out" >&2
    fail "c11 control: the deleted copy failed the arm without a missing-needle naming one of the two sentence clauses — the failure is not the arm's"
  fi
  ok "c11[cf-106 C10 AC4, re-pinned cf-178 C07, routing needle tightened cf-205 C15]: the worker paragraph names one loop file, the served gpu-ai/qwen3.8-flash-next-radiance-long-context runner row with its dated ruling chain (2026-11-22 row it superseded and the 2026-12-07 move to it), and the Provider-label routing SENTENCE (per-card routing inside the run + no provider filter, co-located — not the loose rout co-location the two-provider prose can fake) on rules source and generated AGENTS.md — a copy carrying the superseded prefix id reddens the needle, a fabricated pair sentence is rejected, and deleting the routing sentence reddens the routing arm"
fi

# --- c12: cf-124 C05 — the feature-branch hard rule gains the gated-mint clause --
# C05 appends to the hard rule (overview.md → AGENTS.md) that a board run whose
# checked set omits the merged `Kickoff (rename + worktree)` stage works
# UNCOMMITTED, IN PLACE, in whatever checkout it lands in (main included) and
# its coordinator makes NO COMMITS, so never-advance-`main` is honoured by the
# absence of commits. cf-178 C02 moved the needle: the two separate leading
# gates are one stage now, and the opt-out consequence is unchanged (D28).
# Needles only (the law is the semantic pairing, never a prose copy).
# The shipped feature-branch law must survive intact.
if want c12; then
  # Window-bite proof (self-contained, holds today and after any re-word): the
  # SAME needles must read clean when co-located and must fail when the
  # commit-rule spelling is moved >1200 chars away — proof c12 demands
  # co-location, not file-wide scatter (the c10/c11 control discipline).
  python3 - "$TMP/c12-co.md" "$TMP/c12-moved.md" <<'PY'
import sys
clause = "A board run whose checked set omits `Kickoff (rename + worktree)` works uncommitted, in place, in whatever branch it landed in, main included, and its coordinator makes no commits at all."
pad = " ".join(f"filler {k}" for k in range(400))
open(sys.argv[1], "w").write(clause + "\n")
head, _, tailc = clause.partition("no commits")
open(sys.argv[2], "w").write(head + pad + "no commits" + tailc + "\n")
PY
  python3 "$TMP/negwin.py" --ci "$TMP/c12-co.md" 900 'kickoff (rename + worktree)' 'uncommitted' >/dev/null 2>&1 \
    || fail "c12 control: the fabricated co-located clause failed its own window — the pin is unsatisfiable by the ruled sentence (harness fault)"
  python3 "$TMP/negwin.py" --ci "$TMP/c12-co.md" 900 'uncommitted' 'no commits' >/dev/null 2>&1 \
    || fail "c12 control: the compliant copy lost the zero-commit pairing — fabricate fault (harness)"
  if python3 "$TMP/negwin.py" --ci "$TMP/c12-moved.md" 900 'kickoff (rename + worktree)' 'no commits' >/dev/null 2>&1; then
    fail "c12 control: the moved copy satisfied the 900-char window across 1200+ chars of filler — the co-location pin is inert"
  fi
  for f in "$RULES_SRC" AGENTS.md; do
    [ -f "$f" ] || fail "c12[cf-124 C05]: $f missing (harness fault)"
    python3 "$TMP/negwin.py" --ci "$f" 900 'kickoff (rename + worktree)' 'uncommitted' \
      || fail "c12[cf-124 C05 AC1/AC2, re-pinned cf-178 C02]: $f's feature-branch rule does not pair the unchecked merged kickoff stage with the uncommitted-in-place posture (D28)"
    # Zero-commit rule, one honest spelling per window call (negwin needles are
    # literal — the c11 routing-alternation discipline).
    if ! { python3 "$TMP/negwin.py" --ci "$f" 900 'uncommitted' 'no commits' \
        || python3 "$TMP/negwin.py" --ci "$f" 900 'uncommitted' 'never commit' \
        || python3 "$TMP/negwin.py" --ci "$f" 900 'uncommitted' 'commits nothing' \
        || python3 "$TMP/negwin.py" --ci "$f" 900 'uncommitted' 'makes no commit'; } \
        >"$TMP/c12-nocommit.out" 2>&1; then
      cat "$TMP/c12-nocommit.out" >&2
      fail "c12[cf-124 C05 AC1/AC2]: $f never pairs the uncommitted posture with the zero-commit rule (no commits / never commit / commits nothing / makes no commit) in one passage — D28's safety property is the ABSENCE of commits"
    fi
    python3 "$TMP/negwin.py" --ci "$f" 1200 'uncommitted' 'main' \
      || fail "c12[cf-124 C05 AC2]: $f states the uncommitted posture without naming main in the same passage — the clause must make clear working on main is permitted while committing there is not"
    grep -qF 'feature/fix branch' "$f" \
      || fail "c12[cf-124 C05 negative]: $f lost the feature/fix-branch hard rule the D28 clause extends — the amendment rides beside the law, never replaces it"
  done
  ok "c12[cf-124 C05 AC1/AC2, re-pinned cf-178 C02]: the feature-branch hard rule carries the gated-mint clause — the unchecked merged kickoff stage pairs with uncommitted-in-place work, a zero-commit spelling, and main named in the same breath, while the feature/fix-branch law survives (rules source + generated AGENTS.md); the window control proves co-location is required"
fi

# --- c13: cf-126 C01 AC7 — the worker paragraph states the dispatcher model ----
# The "Pipeline worker iterations" rewrite + the Agents-section roster mention
# are one generated pair: overview.md is the source, AGENTS.md regenerates, so
# both surfaces must carry the doctrine or the mirror and the law disagree.
# Needles only (the semantic pairing, never a prose copy): loop vehicle = the
# card-reconcile.md, the agent-card-reconcile name (the cf-140 C17 RE-POINT —
# Q-B retired the dispatcher: the pairing is the reconciler's loop file + agent),
# the release wake, the delegated exit, the fallback path; plus the agent-*
# paragraph naming agent-card-reconcile beside the family. DESIGNED RED until
# C17 rewords the paragraph and regenerates. c8's section-allow set already
# admits "Pipeline worker iterations" and "Agents" — no widening owed here.
if want c13; then
  for f in "$RULES_SRC" AGENTS.md; do
    [ -f "$f" ] || fail "c13[C01 AC7]: $f missing (harness fault)"
    python3 "$TMP/negwin.py" --ci "$f" 2400 'card-reconcile.md' 'agent-card-reconcile' \
      || fail "c13[cf-140 C17 re-pin of C01 AC7]: $f's worker section does not pair the loop file card-reconcile.md with the agent-card-reconcile runner — the successor second-file ruling must read in the doctrine (designed red before C17 dev)"
    python3 "$TMP/negwin.py" --ci "$f" 2400 'release' 'wake' 'delegated' \
      || fail "c13[C01 AC7/D6/D15]: $f never pairs the lock-release wake with the delegated no-op exit — both are the dispatcher model's visible surface in the worker paragraph (red before C01 dev)"
    python3 "$TMP/negwin.py" --ci "$f" 2400 'fallback' 'walk' \
      || fail "c13[C01 AC7/D5, wording per 68dc3e6a4]: $f lost the fallback law (the walk stays in the coord for the boards-command entries — /pipeline-boards, /pipeline-boards-hourly and their pr/scheduled forms; a named-card launch takes its card, Intake paths' SECOND, no walk; a no-card manual entry PROPOSES, the FOURTH) — the ruled boundary must stay stated"
    # The gate counts the reconciler name (OQ2): the worker paragraph must
    # pair the gate with the reconciler for the shape to read truthfully.
    python3 "$TMP/negwin.py" --ci "$f" 900 'gate' 'reconciler' \
      || fail "c13[cf-140 C17 re-pin of C01 AC7/OQ2]: $f's worker paragraph never pairs the gate with the reconciler — the widened liveness count is part of the shape it must teach (designed red before C17 dev)"
    # The Agents-section roster mention (AC7 tail; AD-386 C04 re-pin: the
    # needle rides the merged roster — a survivor beside the reconciler).
    python3 "$TMP/negwin.py" --ci "$f" 1600 'agent-variant-coord' 'agent-card-reconcile' \
      || fail "c13[cf-140 C17 re-pin of C01 AC7; AD-386 C04]: $f's agent-family paragraph does not name agent-card-reconcile beside the coord survivors (designed red before C17 dev)"
  done
  # Fabricated-drift control: a copy with the loop-file name moved out of
  # every window must redden the pairing arms (c10/c11 control discipline).
  python3 - "$RULES_SRC" "$TMP/c13-off.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read().replace("card-reconcile.md", "XXXXX.md")
open(sys.argv[2], "w", encoding="utf-8").write(t)
PY
  if python3 "$TMP/negwin.py" --ci "$TMP/c13-off.md" 2400 'card-reconcile.md' 'agent-card-reconcile' >/dev/null 2>&1; then
    fail "c13 control: the renamed-loop-file copy still passed the pairing arm — the pin is vacuous"
  fi
  ok "c13[cf-140 C17 re-pin of C01 AC7]: worker paragraph states the reconciler model (loop vehicle, runner, release wake, delegated, fallback, gate count) and the family paragraph names agent-card-reconcile, on rules source AND generated AGENTS.md; the fabricated rename control reddens"
fi

# --- c14: cf-126 C02 AC5 — the privilege paragraph gains the global-MCP line ----
# The MCP section's "Agent privilege rules" paragraph gains one line (the
# C02 task; cf-140 C17 re-point: the grant line's fourth name is now
# agent-card-reconcile — the coord family + the reconciler carry the
# tier-less global-* and readonly-global-* grants, the admin-* tier stays
# user-confirmation-gated as for the code agent. The per-server TABLE is
# byte-unchanged (c4 pins its dev row; a table edit reddens there and in
# c8's section diff) — this arm pins the paragraph line alone. DESIGNED RED
# until C02 lands.
if want c14; then
  for f in "$RULES_SRC" AGENTS.md; do
    python3 "$TMP/negwin.py" --ci "$f" 700 'coord family' 'global-' \
      || fail "c14[C02 AC5]: $f's privilege rules never pair the coord family with the global- grants (read-only tiers only; red before C02 dev)"
    python3 "$TMP/negwin.py" --ci "$f" 900 'admin' 'confirmation' \
      || fail "c14[C02 AC5]: $f lost the admin-tier confirmation caveat in the privilege rules (it must ride beside the new grant line, not vanish with the rewrite; red before C02 dev)"
  done
  # Fabricated drift: with the cf-251 rows and the 2026-12-12 addendum the
  # pairing fact rides SEVERAL lines (the privilege-rules sentence, the
  # global-forgejo table row, the dev-forgejo row), so deleting one line no
  # longer reddens a 700-char window — a single-line strip is era-dead. The
  # control deletes the whole subject class (every 'coord family' line) from
  # a copy and demands the same probe go red; if any surviving global- line
  # still paired a leftover mention, the pin would be riding scattered text.
  python3 - "$RULES_SRC" "$TMP/c14-off.md" <<'PY'
import re, sys
lines = open(sys.argv[1], encoding="utf-8").readlines()
kept = [l for l in lines if not re.search(r'coord family', l, re.I)]
assert len(kept) < len(lines), "no 'coord family' line to strip — the live arms are red already"
open(sys.argv[2], "w", encoding="utf-8").write("".join(kept))
PY
  python3 "$TMP/negwin.py" --ci "$TMP/c14-off.md" 700 'coord family' 'global-' >/dev/null 2>&1 \
    && fail "c14 control: deleting every coord-family line did not redden the pairing — the probe matches text outside the privilege prose" 
  ok "c14[C02 AC5]: the privilege paragraph pairs the coord family with the global- grants and keeps the admin-confirmation caveat on both surfaces; the subject-class-deleted control reddens (PR-flip era: multi-line pairing)"
fi

# --- c15 [cf-259 C04 e5]: the board-key slug literal at every live site --------
#
# Opt-in until C04 dev lands the derivation move (the default c1..c14 set is
# the pre-cf-259 regression line and stays green across the wave).
if want c15; then
  for f in .rulesync/skills/boards/SKILL.md .opencode/skills/boards/SKILL.md \
           .rulesync/rules/overview.md AGENTS.md; do
    [ -f "$f" ] || fail "c15: $f missing (harness fault)"
    grep -qE 'ad-<card|boardKey' "$f" \
      || fail "c15[cf-259 C04 AC4]: $f carries no board-key slug derivation — all four sites read <boardKey lowercased>-<cardNumber>-<type>-<desc> (D11)"
    grep -qF 'cf-<cardNumber>-<type>' "$f" \
      && fail "c15[cf-259 C04 AC4]: $f still carries the cf-<cardNumber>-<type> derivation literal as active prose — the board-key form replaced it (dated history is the only sanctioned home)"
  done
  # Teeth: a copy re-planting the active cf- derivation must redden — the
  # plant lands, and the live leg's absence check is by construction the
  # check that copy fails.
  python3 - .rulesync/rules/overview.md "$TMP/c15-planted.md" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
new = text + "\nDerivation: `cf-<cardNumber>-<type>-<desc>` slugs name the folder (plant).\n"
open(sys.argv[2], "w", encoding="utf-8").write(new)
PY
  grep -qF 'cf-<cardNumber>-<type>' "$TMP/c15-planted.md" \
    || fail "c15 teeth: the plant did not land (harness fault)"
  ok "c15[cf-259 C04 AC4]: the board-key derivation is present at all four sites and the cf- derivation literal is gone from live prose (the planted copy is the shape the absence leg refuses)"
fi

# --- c16 [cf-259 C04 e10]: the wording guards — neg12 + the RETIRED ban --------
if want c16; then
  for f in AGENTS.md .rulesync/rules/overview.md \
           .rulesync/skills/boards/SKILL.md .opencode/skills/boards/SKILL.md; do
    [ -f "$f" ] || fail "c16: $f missing (harness fault)"
    python3 "$TMP/neg12.py" "$f" \
      || fail "c16[cf-259 C04 e10]: $f pairs 'models' with 'custom field' without a negation word — the D12 retirement must keep the negation readable (Q4/neg12 law)"
  done
  # The provider-loops RETIRED regex over the same surfaces: the new wording
  # must not match the retired-scheduler ban.
  RETIRED='walk takes only|planned (steady[- ]state )?taker|scheduled `?Provider: (API|Local)`? task|the (API|Local) task (is|takes)|both loop (files|tasks)|pipeline-worker-local'
  for f in AGENTS.md .rulesync/rules/overview.md .rulesync/skills/boards/SKILL.md; do
    if grep -inE "$RETIRED" "$f"; then
      fail "c16[cf-259 C04 e10]: $f matches the provider-loops RETIRED ban — the new prose must not resurrect retired-scheduler wording"
    fi
  done
  # Teeth: a line pairing models+custom field without a negation, and a
  # phrase matching the retired ban, must each redden their leg.
  printf '%s\n' "The models custom field routes the run (plant)." >"$TMP/c16-neg12.md"
  python3 "$TMP/neg12.py" "$TMP/c16-neg12.md" >/dev/null 2>&1 \
    && fail "c16 teeth: an unnegated models+custom-field line passed neg12"
  printf '%s\n' "The scheduled Provider: API task walks the board (plant)." >"$TMP/c16-retired.md"
  grep -iqE "$RETIRED" "$TMP/c16-retired.md" \
    || fail "c16 teeth: the retired-ban plant did not match the regex (harness fault)"
  ok "c16[cf-259 C04 e10]: neg12 clean + RETIRED-ban clean over AGENTS/overview/boards(src+mirror); both seeded violations redden"
fi

printf 'PASS: agent-board-coord agents-md checks (%d ok)\n' "$checks"
