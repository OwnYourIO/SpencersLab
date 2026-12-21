#!/usr/bin/env bash
# feat-step10-deploy-watch surface lane
# (2026/2026-12-feat-step10-deploy-watch, agent-test).
#
# Pins the step-10 deploy-watch contract rewrite (C01) across the
# .rulesync sources and their generated mirrors: the six batched rulings
# Q1-Q6 (DECISIONS.md, 2026-12-16), the rulesync generation gate, the
# git-status scoping law, and the .agents/loops byte-freeze.
#
# AC trace: t1[C01 AC1/Q4] t2[C01 AC1-Q1/AC2] t3[C01 AC1-Q2]
# t4[C01 AC2] t5[C01 AC3/Q5] t6[C01 AC4/Q5-addition] t7[C01 AC5/Q6]
# t8[C01 AC6] t9[C01 AC7] t10[C01 AC7-scoping] t11[loops freeze]
# t12[C01 Q3 + subagent roster/frontmatter tasks]
# t14[AD-310 message-leg pins].
#
# Red posture: t1-t6, t8 and the t12 negatives are DESIGNED RED until dev
# lands the sources — the old prose (once-ask, legacy cleanup sequence,
# reconciler TOP-LEVEL spawn, "only launch surface" roster lines, the
# card-checked deploy description) is present at base and the new prose
# ("watch", "merge human-owned", the watcher/In-work window) does not
# exist yet. The HOLD needles (the fixer loop, the deploy agents' own-
# worktree self-close, the content-landing verdict, the coord's vestigial
# cleanup grants, the deploy agent's existing grant rows) and t9/t10/t11
# are GREEN at base and must STAY green — they fail only on regression.
# The ruling legs bite in the drift-mutant direction per the chunk's
# Tests section: each re-pinned assertion in the pre-existing suites must
# redden against a mutant restoring the old text (dev/review duty).
#
# Offline-deterministic text pins plus the two repo Commands the plan
# names (rulesync generate --check, git status scoping); no server, no
# board call. Co-location windows use the coord-inwork win.py convention.
#
# Usage:
#   bash tests/feat-step10-deploy-watch/surface.sh           # t1..t14
#   bash tests/feat-step10-deploy-watch/surface.sh t1 t6     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
RD_SRC=".rulesync/skills/pipeline-role-deploy/SKILL.md"
RD_GEN=".opencode/skills/pipeline-role-deploy/SKILL.md"
BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
OV_SRC=".rulesync/rules/overview.md"
AGENTS_MD="AGENTS.md"
# AD-386 C04: the coord family is the two survivors.
A_COORD_L=".rulesync/subagents/agent-board-coord.md"
A_COORD_P=".rulesync/subagents/agent-variant-coord.md"
A_REC=".rulesync/subagents/agent-card-reconcile.md"
A_REC_GEN=".opencode/agents/agent-card-reconcile.md"
A_DEPLOY=".rulesync/subagents/agent-deploy.md"
A_DEPLOY_GEN=".opencode/agents/agent-deploy.md"  # AD-296 C03: the single deploy carrier (the -local fixer and the -pr watcher are one agent, two duties)
COORD4="$A_COORD_L $A_COORD_P"
COORD4_GEN=".opencode/agents/agent-board-coord.md .opencode/agents/agent-variant-coord.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/step10-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 14); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t(1|2|3|4|5|6|7|8|9|10|11|12|13|14)$ ]] || fail "unknown check id '$a' (expected t1..t14)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Co-location window (coord-inwork win.py convention): needles must read as
# one passage, so a scattered mention cannot satisfy a contract the prose
# states as a sentence.
cat >"$TMP/win.py" <<'PY'
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path, encoding="utf-8").read()
if ci:
    text = text.lower()
    needles = [n.lower() for n in needles]
pts = []
for n in needles:
    start = 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1
if len({n for _, n in pts}) != len(set(needles)):
    missing = [n for n in needles if n not in {x for _, x in pts}]
    print(f'missing needle: {missing}'); sys.exit(1)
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
    print(f'no window of {span} chars covers all needles (min span {best})')
    sys.exit(1)
PY

# Whitespace-flattened substring grep: AGENTS.md/overview.md wrap sentences
# across lines, so a line-boundary-blind grep would miss (or falsely pass)
# the old-prose needles; collapse first, then search.
cat >"$TMP/flat.py" <<'PY'
import re, sys
path, needle = sys.argv[1], sys.argv[2]
text = re.sub(r"\s+", " ", open(path, encoding="utf-8").read())
sys.exit(0 if needle in text else 1)
PY

# --- t1: legacy cleanup + NOT-landed once-ask dead; watch alive (C01 AC1/Q4) ---
if want t1; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t1[C01 AC1]: $f missing"
    grep -qF 'ask the user ONCE whether to delete the branch' "$f" \
      && fail "t1[C01 AC1/Q4]: $f still carries the NOT-landed once-ask — Q4 dies it on both lanes (designed red until C01)"
    grep -qi 'watch' "$f" \
      || fail "t1[C01 AC1]: $f never mentions the watch-and-report deploy watcher — the step-10 -pr launch (designed red until C01)"
  done
  # The chunk's named grep guards: the legacy sequence tokens leave the
  # role-coord source entirely (warm -> session_move home -> remove -> delete).
  hits=$(grep -rnF 'warm → ' .rulesync/skills/pipeline-role-coord/ || true)
  [ -z "$hits" ] || fail "t1[C01 AC1/Q4]: legacy warm leg still present: $hits"
  hits=$(grep -rnF 'session_move home' .rulesync/skills/pipeline-role-coord/ || true)
  [ -z "$hits" ] || fail "t1[C01 AC1/Q4]: legacy session_move-home leg still present: $hits"
  hits=$(grep -rnF 'worktree_remove THIS run' .rulesync/skills/pipeline-role-coord/ || true)
  [ -z "$hits" ] || fail "t1[C01 AC1/Q4]: legacy worktree_remove leg still present: $hits"
  ok "t1[C01 AC1/Q4]: once-ask + legacy sequence gone from role-coord (source + mirror); the watch duty named"
fi

# --- t2: step-8b absorb shape (C01 AC1-Q1 / AC2) --------------------------------
if want t2; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t2[C01 AC2]: $f missing"
    grep -qF '### Step 8b — board runs' "$f" \
      && fail "t2[C01 AC2]: $f still carries the 'Step 8b — board runs' reconciler-spawn section — it dies (designed red until C01)"
    grep -qF 'On board-driven runs this subagent launch is replaced' "$f" \
      && fail "t2[C01 AC2]: $f still teaches the board-run replacement of the 8b subagent launch — Q1 ABSORB retires it on -pr (designed red until C01)"
    # HOLD: both deploy variants stay in the launch union — 8b keeps the
    # -local checked-Deployment fixer, step 10 keeps the -pr watcher.
    grep -qF 'agent-deploy' "$f" \
      || fail "t2[C03]: $f lost agent-deploy from the launch surface — the -pr watcher AND the -local 8b fixer are one agent (AD-296 C03)"
  done
  ok "t2[C01 AC1-Q1/AC2 + AD-296 C03]: board-run 8b spawn section gone; the single agent-deploy carries both launch shapes (-local 8b, -pr step-10)"
fi

# --- t3: the Git-section depth sentence re-keys to Q2 (C01 AC1-Q2) --------------
if want t3; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t3[C01 AC1-Q2]: $f missing"
    grep -qF 'plus the step-8b deploy fixer' "$f" \
      && fail "t3[C01 AC1-Q2]: $f still ties VERIFIED depth to the step-8b deploy fixer — Q2 re-keys: the watcher's read-back is the verification on every -pr run (designed red until C01)"
    # HOLD: the VERIFIED-depth vocabulary and the CI read-back cite survive.
    grep -qF 'VERIFIED' "$f" \
      || fail "t3[C01 AC1-Q2]: $f lost 'VERIFIED' — the checked bit still names the claimed depth"
    grep -qF 'read-back' "$f" \
      || fail "t3[C01 AC1-Q2]: $f lost the CI read-back cite — the watcher's verification reads it"
  done
  ok "t3[C01 AC1-Q2]: the old 8b-fixers-depth sentence is gone; VERIFIED depth + read-back vocabulary HOLD-green"
fi

# --- t4: the reconciler spawn path dies everywhere (C01 AC2) ---------------------
if want t4; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "t4[C01 AC2]: $f missing"
    grep -qF 'TOP-LEVEL `agent-deploy`' "$f" \
      && fail "t4[C01 AC2]: $f still describes the reconciler's TOP-LEVEL deploy spawn — coord launches everywhere now (designed red until C01)"
    grep -qF 'replaces the `pipeline-role-coord` step-8b' "$f" \
      && fail "t4[C01 AC2]: $f still teaches the 8b-launch replacement for board runs (designed red until C01)"
    grep -qF 'the deploy fixer among them' "$f" \
      && fail "t4[C01 AC2]: $f still counts the deploy fixer in the reconciler's spawn ceiling (designed red until C01)"
  done
  # Positive: the Deployment row / Reconcile paragraph now tie the deploy
  # agent to the step-10 launch (either step-number spelling).
  okw=""
  for spell in 'step 10' 'step-10'; do
    python3 "$TMP/win.py" --ci "$BD_SRC" 3000 'agent-deploy' "$spell" && { okw=1; break; }
  done
  [ -n "$okw" ] || fail "t4[C01 AC2 + AD-296 C03]: $BD_SRC never ties agent-deploy to the step-10 launch (designed red until C01/C03)"
  # The creation roster drops the deploy agent from the reconciler's set.
  python3 - "$BD_SRC" <<'PY' || fail "t4[C01 AC2 + AD-296 C03]: the creation roster still names a deploy agent (designed red until C01/C03)"
import sys
for line in open(sys.argv[1], encoding="utf-8"):
    if "whole set this role creates" in line and ("agent-deploy" in line or "agent-dev-deploy" in line):
        print(f"{sys.argv[1]}: reconciler creation roster still lists a deploy agent (coord launches everywhere)"); sys.exit(1)
PY
  for f in "$A_REC" "$A_REC_GEN"; do
    [ -f "$f" ] || fail "t4[C01 AC2]: $f missing"
    grep -qF 'agent-dev-deploy-pr' "$f" \
      && fail "t4[C01 AC2]: $f still carries the deploy spawn reference — the reconciler spawn path is retired (designed red until C01)"
  done
  # The four coord roster lines: "only launch surface" dies — the watcher
  # fires on EVERY -pr run, so no checked-stage exclusivity remains.
  for f in $COORD4 $COORD4_GEN; do
    [ -f "$f" ] || fail "t4[C01 AC2]: $f missing"
    grep -qF 'only launch surface' "$f" \
      && fail "t4[C01 AC2]: $f still calls the checked Deployment stage the deploy agent's only launch surface (designed red until C01)"
  done
  ok "t4[C01 AC2]: reconciler TOP-LEVEL spawn, creation-roster member, spawn-ceiling clause and the four 'only launch surface' roster lines all die; step-10 tie named"
fi

# --- t5: role-deploy widens with watch-and-report, fixer loop kept (C01 AC3/Q5) --
if want t5; then
  for f in "$RD_SRC" "$RD_GEN"; do
    [ -f "$f" ] || fail "t5[C01 AC3]: $f missing"
    grep -qi 'watch' "$f" \
      || fail "t5[C01 AC3]: $f never states the watch-and-report duty (designed red until C01)"
    grep -qF 'merge human-owned' "$f" \
      || fail "t5[C01 AC3/Q5]: $f lacks the bounded-watch hand-back ('PR open, merge human-owned') (designed red until C01)"
    grep -qi 'park' "$f" \
      || fail "t5[C01 AC3/Q5]: $f lacks the never-parks termination rule (designed red until C01)"
    grep -Eqi 'follow[- ]?up' "$f" \
      || fail "t5[C01 AC3/Q5]: $f lacks the coordinator-stays-alive-for-follow-up-work statement (designed red until C01)"
    # HOLD: the fixer loop and the route-back survive the widening.
    grep -qF 'Expect the initial deployment to be broken' "$f" \
      || fail "t5[C01 AC3]: $f lost the broken-deployment fixer loop — the widening must not retire it"
    grep -qF 'NEEDS_INFO' "$f" \
      || fail "t5[C01 AC3]: $f lost the NEEDS_INFO route-back — unclear fixes still route through research"
    grep -qF 'never the ticket branch' "$f" \
      || fail "t5[C01 AC3/Q4]: $f lost the deploy agents' own-worktree self-close carve-out (never the ticket branch)"
    # Q4: no sentence anywhere still says branch deletion is the
    # coordinator's step-10 cleanup.
    grep -qF 'branch deletion stays the coordinator' "$f" \
      && fail "t5[C01 AC3/Q4]: $f still assigns branch deletion to the coordinator's step-10 cleanup — no agent removal path remains (designed red until C01)"
  done
  ok "t5[C01 AC3/Q5]: watch-and-report duty + bounded hand-back + never-parks + coord-stays-alive named; fixer loop, route-back and self-close carve-out HOLD-green"
fi

# --- t6: coord-stays-alive at the watcher's hand-back (C01 AC4/Q5 addition) ------
if want t6; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t6[C01 AC4]: $f missing"
    # The step-9 done-write doctrine (In-work until the user's explicit
    # completion word) restated at the watcher's hand-back: 'watcher' and
    # 'In-work' must read as one passage — no new mechanism, no auto-end.
    python3 "$TMP/win.py" --ci "$f" 2000 'watcher' 'In-work' \
      || fail "t6[C01 AC4/Q5]: $f does not state the coord stays In-work after the watcher's hand-back (designed red until C01)"
  done
  ok "t6[C01 AC4/Q5]: the watcher hand-back ties to the In-work done-write doctrine — coord never auto-ends (source + mirror)"
fi

# --- t7: content-landing gate survives as a reported fact (C01 AC5/Q6) ----------
if want t7; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t7[C01 AC5]: $f missing"
    for tok in 'by CONTENT' 'corroborating read' 'content test is still the verdict'; do
      grep -qF "$tok" "$f" \
        || fail "t7[C01 AC5/Q6]: $f lost '$tok' — Q6 keeps the content-landing gate as a reported fact on both lanes"
    done
  done
  ok "t7[C01 AC5/Q6]: the content-landing verdict vocabulary HOLD-green (Q6: reported fact, no consumer downstream)"
fi

# --- t8: overview.md + AGENTS.md carry the new step-10 reality (C01 AC6) --------
if want t8; then
  for f in "$OV_SRC" "$AGENTS_MD"; do
    [ -f "$f" ] || fail "t8[C01 AC6]: $f missing"
    python3 "$TMP/flat.py" "$f" "the only launch surface is the coordinator's step-8b hook" \
      && fail "t8[C01 AC6]: $f still says the only launch surface is the step-8b hook (designed red until C01)"
    python3 "$TMP/flat.py" "$f" "reconciler's TOP-LEVEL \`agent-dev-deploy-pr\` spawn" \
      && fail "t8[C01 AC6]: $f still describes the reconciler's TOP-LEVEL deploy spawn (designed red until C01)"
    grep -qi 'watch' "$f" \
      || fail "t8[C01 AC6]: $f never mentions the deploy watcher (designed red until C01)"
  done
  ok "t8[C01 AC6]: overview + AGENTS.md carry the step-10 reality; the step-8b-hook and TOP-LEVEL-spawn sentences die"
fi

# --- t9: rulesync generate --check (C01 AC7) --------------------------------------
if want t9; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t9[C01 AC7]: rulesync not resolvable here — generate --check skipped with warning (ad-273 t5 precedent)"
    ok "t9[C01 AC7]: regen gate skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t9[C01 AC7]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    ok "t9[C01 AC7]: rulesync generate --check clean via $RS"
  fi
fi

# --- t10: git status scoping (C01 AC7) ---------------------------------------------
# The plan's Commands law: only .rulesync sources, their generated mirrors,
# the re-pinned suites (plus this suite's own folder) and the ticket folder
# may appear. At review time the work is committed, so an empty status also
# passes — the leg only reddens on an out-of-scope path.
if want t10; then
  bad=""
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    path="${line:3}"
    case "$path" in *" -> "*) path="${path##* -> }"; path="${path%\"}"; path="${path#\"}";; esac
    path="${path%\"}"
    case "$path" in
      .rulesync/*|AGENTS.md|.opencode/skills/*|.opencode/agents/*|.opencode/plugin/*|.agents/plans/2026/2026-12-feat-step10-deploy-watch/*|\
      skills/dependency-management/SKILL.md|.agents/loops/renovate-followup.md)  # AD-296 C12's two paths join the scope
        ;;
      tests/coord-inwork/*|tests/pipeline-gates/*|tests/cf251-pr-endstate/*|tests/agent-deploy/*|tests/agent-board-coord/*|tests/card-reconcile/*|tests/cf267-spawn-docs/*|tests/cf197-permissions-audit/*|tests/agent-narratives/*|tests/agent-perms/*|tests/feat-step10-deploy-watch/*|tests/opencode/*|.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/*|\
      tests/cf178-model-routes/*|tests/cf178-pr-lane/*|tests/cf194/*|tests/cf96-siblings/*|tests/services/*|tests/wekan-mcp/*|tests/kickoff-branch/*|tests/session-origin/*|\
      tests/agent-dependency-manager/*|.agents/plans/2026/2026-12-ad-310-chore-deploy-coord-handoff/*|\
      .agents/plans/2026/2026-12-cf-197-refactor-agent-permissions-skills-audit/*|\
      tests/ad-415-spawn-routing/*|.agents/plans/2026/2026-12-ad-415-chore-reconciler-spawn-coord-dep-mgr/*)
        # AD-296 re-pin rounds (C03 repair + the cf197 t5 dated-exception
        # inventory re-pin): the touched suite dirs and the dated-exception
        # inventory line ride this scope list. AD-310: the dep-manager suite
        # (its G2 delta) and this ticket's folder join the scope. AD-415
        # (2026-12-20): the routing-pin suite and this ticket's folder join
        # the scope — the untracked ticket folder reddens t10 until committed.
        ;;
      *) bad="$bad $path";;
    esac
  done < <(git status --porcelain)
  [ -z "$bad" ] || fail "t10[C01 AC7]: out-of-scope paths in git status:$bad"
  ok "t10[C01 AC7]: git status scoped to sources + mirrors + suites + ticket folder"
fi

# --- t11: .agents/loops byte-freeze (plan out-of-scope) ----------------------------
if want t11; then
  st=$(git status --porcelain -- .agents/loops/)
  [ -z "$st" ] || fail "t11[loops freeze]: .agents/loops/ is dirty — the loop files are byte-frozen for this ticket: $st"
  df=$(git diff HEAD --name-only -- .agents/loops/)
  [ -z "$df" ] || fail "t11[loops freeze]: committed diff touches .agents/loops/ — byte-frozen: $df"
  ok "t11[loops freeze]: .agents/loops/ untouched (working tree + HEAD diff)"
fi

# --- t12: Q3 grants untouched + deploy frontmatter re-key ---------------------------
if want t12; then
  for f in $COORD4; do
    [ -f "$f" ] || fail "t12[C01 Q3]: $f missing"
    grep -qF 'opencode_worktree_remove' "$f" \
      || fail "t12[C01 Q3]: $f lost the worktree_remove grant — Q3 LEAVES the vestigial cleanup grants untouched this ticket"
    grep -qF 'opencode_session_move' "$f" \
      || fail "t12[C01 Q3]: $f lost the session_move grant — Q3 LEAVE"
  done
  for f in "$A_DEPLOY" "$A_DEPLOY_GEN"; do
    [ -f "$f" ] || fail "t12[C01 subagent task]: $f missing"
    grep -qF 'whose card checked the Lifecycle Deployment stage' "$f" \
      && fail "t12[C01 subagent task]: $f still keys the launch to the card-checked Deployment stage — the watcher fires on every -pr run (designed red until C01)"
  done
  # HOLD: no new grant rows — the deploy agent's existing push + CI-read
  # rows carry the watch duty untouched.
  grep -qF 'readonly-forgejo' "$A_DEPLOY" \
    || fail "t12[C01 Q3/out-of-scope + AD-296 C03]: $A_DEPLOY lost its readonly-forgejo read row — the contract change needs no new rows"
  ok "t12[C01 Q3]: vestigial cleanup grants HOLD-green; deploy frontmatter re-keyed off the checked-stage launch condition"
fi

# --- t13 [AD-296 C13]: the coordinator's conflict-prompt launch -------------------------
# The reconcile conflict watch PROMPTS the coordinator (boards Reconcile loop,
# K10); the coordinator's answer is the same agent-deploy launch shape with a
# different reason — the catch-up. pipeline-role-coord step 10 names it.
# Designed red until C13 dev lands.
if want t13; then
  for f in "$RC_SRC" "$RC_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "t13[AD-296 C13]: $f does not name the conflict-prompt launch (regression: the coordinator receiving a reconcile conflict prompt launches its agent-deploy for the catch-up — the same step-10 launch shape, a different reason — and the report line names the branch's base state as read)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)^#+[^\n]*step 10[^\n]*\n.*?(?=^#+ |\Z)", text)
sec = m.group(0) if m else text
flat = re.sub(r"\s+", " ", sec)
errs = []
if not re.search(r"(?i)conflict", flat):
    errs.append("no conflict-prompt wording in the step-10 window")
if not re.search(r"(?i)(agent-)?deploy[^.]{0,160}catch[^.]{0,80}up|catch[^.]{0,80}up[^.]{0,160}(agent-)?deploy", flat):
    errs.append("no deploy-agent catch-up launch")
if not re.search(r"(?i)base (state|currency)|base as read|current with", flat):
    errs.append("no base-state report line")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  ok "t13[AD-296 C13]: the step-10 window names the conflict prompt, the deploy catch-up launch and the base-state report line (src+mirror)"
fi

# --- t14 [AD-310]: the message-leg pins ----------------------------------------------
# The deploy watcher's work-goes-back hand-back messages its parent coord:
# pipeline-role-deploy states the leg (coord_session read from the ticket
# folder's STATE.json, verify-then-message via the session-API post), and
# pipeline-role-coord step 10 cites the inbound posture — the hand-back
# arrives BOTH as the RESULT return and as a session prompt. Designed red
# until AD-310 dev lands.
if want t14; then
  for f in "$RD_SRC" "$RD_GEN"; do
    [ -f "$f" ] || fail "t14[AD-310]: $f missing"
    grep -qF 'coord_session' "$f" \
      || fail "t14[AD-310]: $f does not state kickoff.coord_session as the message leg's parent-id source"
    grep -qF 'api post' "$f" \
      || fail "t14[AD-310]: $f does not state the session-prompt message leg (api post to the parent session)"
  done
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t14[AD-310]: $f missing"
    python3 - "$f" <<'PY' || \
      fail "t14[AD-310]: $f step 10 does not cite the watcher's inbound message posture — the hand-back arrives BOTH as the RESULT return and as a session prompt from the watcher"
import re, sys
lines = open(sys.argv[1], encoding="utf8").read().splitlines()
start = next(i for i, l in enumerate(lines) if l.startswith("10."))
end = next((i for i, l in enumerate(lines[start + 1:], start + 1)
            if re.match(r"^\d+\.", l)), len(lines))
flat = re.sub(r"\s+", " ", "\n".join(lines[start:end]))
if not re.search(r"(?i)session[- ]?prompt", flat):
    print("no session-prompt wording in the step-10 block"); sys.exit(1)
if not re.search(r"(?i)result", flat):
    print("no RESULT wording in the step-10 block"); sys.exit(1)
PY
    # Owner addendum (D7, second round 2026-12-18): the work the coord RECEIVES
    # via the message leg is executed UNDER the coord and its own subagent
    # launches — never another session, never an independent top-level run.
    # Single authored in the step 8b/10 territory (AC3's addendum clause).
    python3 - "$f" <<'PY' || \
      fail "t14[AD-310/D7]: $f step 8b/10 does not carry the received-work addendum — work received via the message leg is executed UNDER the coord and its own subagent launches, never handed to another session, never an independent top-level run"
import re, sys
lines = open(sys.argv[1], encoding="utf8").read().splitlines()
def block(prefix):
    try:
        start = next(i for i, l in enumerate(lines) if l.startswith(prefix))
    except StopIteration:
        return ""
    end = next((i for i, l in enumerate(lines[start + 1:], start + 1)
                if re.match(r"^\d+\.", l)), len(lines))
    return re.sub(r"\s+", " ", "\n".join(lines[start:end]))
combined = block("8b.") + " " + block("10.")
if not re.search(r"(?i)under (the )?(coord|coordinator)\b", combined):
    print("no received-work-under-coord wording in the step 8b/10 blocks"); sys.exit(1)
if not re.search(r"(?i)never[^.]{0,160}(another session|top-level)", combined):
    print("no never-another-session / never-top-level prohibition in the step 8b/10 blocks"); sys.exit(1)
PY
  done
  ok "t14[AD-310]: role-deploy names coord_session + api post; coord step 10 cites the inbound session-prompt posture; step 8b/10 carry the D7 received-work addendum (src+mirror)"
fi

printf 'feat-step10-deploy-watch surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1