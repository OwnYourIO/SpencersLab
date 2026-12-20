#!/usr/bin/env bash
# cf-254 — agent context tuning surface lane
# (2026/2026-12-cf-254-refactor-agent-context-tuning, agent-test).
#
# Homes the arms no per-ticket sibling suite owns for AD-254 (the cf197
# per-chunk-leg selection model, one file):
#   s1 [C01 AC3]  boards § Reconcile loop carries the long-form-handoff
#                 subsection (destination law, naming precedent, spawn-coord
#                 fallback) — DESIGNED RED until C01 lands it.
#   s2 [C03 AC1]  the re-ruling home sweep: overview/AGENTS, the hourly
#                 command, the four coord bodies' forge-row purpose comments,
#                 permissions.md's coord purpose clause — every home reads
#                 `-pr` end-of-run, the forge row VALUES unchanged.
#                 DESIGNED RED until C03 lands.
#   s3 [C05 AC3]  worktree_create residue census: every hit in .rulesync/,
#                 .agents/loops/, skills/ reads as retired-history (Q-D).
#                 GREEN at HEAD (D9 records the fact as landed) — HOLD pin.
#   s4 [C05 AC4]  .agents/loops/ untouched vs the fork point (fingerprint
#                 law, owner-owned surface). GREEN at HEAD — HOLD pin.
#   s5 [C05 AC4]  stop-text belt: the legacy literal byte-equal across its
#                 homes (boards src+gen, both board-coord sources, the
#                 card-runner constant) and exactly ONE second (-pr-with-PR)
#                 spelling, byte-equal in boards src+gen + pipeline-push-pr
#                 src+gen. GREEN at HEAD — HOLD pin; C02/C03 touch the
#                 neighbourhoods, never these spellings.
#   s6 [C05 AC1]  branch-scope census: every changed path vs the fork point
#                 sits inside the six chunks' declared scope union.
#
# Chunk-owned arms that live in SIBLING suites (the chunk files name them;
# this file never duplicates their verdict):
#   C01 verdict arms        -> tests/card-reconcile/surface.sh r1 (contract.py)
#   C01 grant census        -> tests/cf197-permissions-audit/surface.sh t34
#   C01 row-baseline 27     -> tests/cf178-reconcile/surface.sh K7
#   C01 parity+census       -> tests/agent-perms/surface.sh A22
#   C01 body / C02 / C03-always-link -> tests/agent-narratives/surface.sh N13/N14/N15
#   C03 push-pr arms        -> tests/pipeline-push-pr/surface.sh P11
#   C03 cf251 re-pins       -> tests/cf251-pr-endstate/surface.sh X3/X4/X6
#   C03 boards-surface      -> tests/boards-deps/surface.sh t16
#   C04 preload law         -> tests/boards-deps/surface.sh t15
#   C04/C06 docs + default  -> tests/wekan-mcp/skill-surface.sh t9/t10,
#                              tests/wekan-mcp/dependencies.sh t2 (re-pinned)
#
# Offline-deterministic text/git pins; no server, no board call, no rulesync
# run (the sibling suites own the generator gate). Every count is derived
# live; literals carry their measurement date.
#
# Usage:
#   bash tests/cf254-agent-context-tuning/surface.sh           # s1..s6
#   bash tests/cf254-agent-context-tuning/surface.sh s1 s2     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
PPR_SRC=".rulesync/skills/pipeline-push-pr/SKILL.md"
PPR_GEN=".opencode/skills/pipeline-push-pr/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
RULES=".rulesync/rules/overview.md"
AGENTS="AGENTS.md"
HOURLY_SRC=".rulesync/commands/pipeline-boards-hourly.md"
HOURLY_GEN=".opencode/commands/pipeline-boards-hourly.md"
PERMS_REF=".rulesync/skills/agents-sync/references/permissions.md"
PERMS_GEN=".opencode/skills/agents-sync/references/permissions.md"
CR_RECONCILE=".opencode/plugin/card-runner/reconcile.ts"
COORD4=".rulesync/subagents/agent-board-coord.md .rulesync/subagents/agent-variant-coord.md .rulesync/subagents/agent-dep-coord.md"  # AD-386 C04 survivors + AD-379 C04 dep-coord

# The legacy sanctioned stop, byte-for-byte (stored-literal pattern of
# tests/cf251-pr-endstate; drift in any home reddens s5).
LEGACY_STOP='card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session.'

BASE="$(git merge-base main HEAD)"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf254-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["s$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^s[1-6]$ ]] || fail "unknown check id '$a' (expected s1..s6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# section FILE PATTERN — body of the first heading whose lowercased text
# matches PATTERN, up to the next heading of the same or shallower level
# (the cf197 helper, copied so this lane stays self-contained).
section() {
  awk -v pat="$2" '
    /^#+[[:space:]]/ {
      match($0, /^#+/); n = RLENGTH
      if (lvl) { if (n <= lvl) exit; print; next }
      if (tolower($0) ~ pat) lvl = n
      next
    }
    { if (lvl) print }
  ' "$1"
}

# --- s1: boards long-form-handoff subsection inside § Reconcile loop (C01 AC3) ----
if want s1; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "s1[C01 AC3]: $f missing"
    python3 - "$f" <<'PY' || fail "s1[C01 AC3]: $f lacks the long-form-handoff subsection inside the Reconcile loop section (reason above) — designed red until C01 lands the subsection + regen"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?im)^#{2}[^\n]*reconcile loop[^\n]*\n", text)
if not m:
    print("no Reconcile loop section — the subsection's mandated parent is gone"); sys.exit(1)
rest = text[m.end():]
nxt = re.search(r"(?m)^#{1,2} ", rest)
sec = rest[: nxt.start()] if nxt else rest
h = re.search(r"(?im)^#{3,4}[^\n]*long-form handoff[^\n]*\n", sec)
if not h:
    print("the Reconcile loop section carries no '### …long-form handoff…' subsection (DECISIONS D2: a subsection there, not a references/ file, not body prose)"); sys.exit(1)
n2 = re.search(r"(?m)^#{1,3} ", sec[h.end():])
sub = sec[h.end(): h.end() + (n2.start() if n2 else len(sec))]
for tok, why in (
    ("HANDOFF", "the subsection must name the HANDOFF*.md artifact"),
    ("HANDOFF-runbook.md", "the cf-140 naming precedent must be carried"),
    ("ticket folder", "the destination law (DECISIONS D3): .agents/plans/<yyyy>/<yyyy-mm>-<slug>/"),
    ("spawn", "the spawn-a-coord fallback must stay documented (CARD.yaml :53)"),
):
    if tok.lower() not in sub.lower():
        print(f"the subsection lacks {tok!r} — {why}"); sys.exit(1)
print("ok")
PY
  done
  ok "s1[C01 AC3]: the boards Reconcile loop section carries the long-form-handoff subsection (HANDOFF*.md naming, ticket-folder destination law, spawn-coord fallback) in source AND mirror — designed red until C01"
fi

# --- s2: the re-ruling home sweep (C03 AC1) ----------------------------------------
if want s2; then
  for f in "$RULES" "$AGENTS"; do
    [ -f "$f" ] || fail "s2[C03 AC1]: $f missing"
    grep -qF 'the Deployment-stage PR/CI reads' "$f" \
      && fail "s2[C03 AC1]: $f still teaches the 2026-12-11 release scope ('the Deployment-stage PR/CI reads') — D12 widened it to every -pr run; the home must move with the ruling"
    grep -qF 'end-of-run PR/CI reads' "$f" \
      || fail "s2[C03 AC1]: $f never carries the re-ruled purpose clause 'end-of-run PR/CI reads' — designed red until C03"
  done
  for f in "$HOURLY_SRC" "$HOURLY_GEN"; do
    [ -f "$f" ] || fail "s2[C03 AC1]: $f missing"
    grep -qF 'never the class alone' "$f" \
      && fail "s2[C03 AC1]: $f still gates the push on 'the card's checked Deployment plus the explicit request — never the class alone' — superseded by the 2026-12-12 re-ruling"
    grep -qF 'the `-pr` invocation is the standing request' "$f" \
      || fail "s2[C03 AC1]: $f never states the standing-request basis ('the -pr invocation is the standing request') — designed red until C03"
  done
  for f in $COORD4; do
    [ -f "$f" ] || fail "s2[C03 AC1]: $f missing"
    grep -qF 'reads the new Deployment-stage end-state runs on ride this row' "$f" \
      && fail "s2[C03 AC1]: $f's forge-row purpose comment still names the Deployment-stage end state — the re-ruling re-homes the purpose to -pr end-of-run (comment text only, row values stay)"
    grep -qF 'the Deployment end state needs' "$f" \
      && fail "s2[C03 AC1]: $f's global-forgejo purpose comment still teaches 'the Deployment end state needs' — same re-home"
    grep -qF 'end-of-run' "$f" \
      || fail "s2[C03 AC1]: $f carries no '-pr end-of-run' purpose wording at all — the comment moved without naming the new purpose (designed red until C03)"
    # Row VALUES unchanged: the re-ruling is doctrine, no permission moves.
    grep -qE 'action: readonly-forgejo\*' "$f" || fail "s2[C03 AC5]: $f lost the readonly-forgejo* allow row (the re-ruling changes COMMENTS only — a row drop here is a permission change)"
    grep -qE 'action: global-forgejo\*' "$f" || fail "s2[C03 AC5]: $f lost the global-forgejo* allow row (comment-only law broken)"
  done
  for f in "$PERMS_REF" "$PERMS_GEN"; do
    [ -f "$f" ] || fail "s2[C03 AC1]: $f missing"
    grep -qF 'reads the new Deployment-stage end-state runs on' "$f" \
      && fail "s2[C03 AC1]: $f's coord MCP cell still carries the pre-re-ruling purpose clause — the matrix cell moves with the ruling (cf-197 triad law)"
  done
  ok "s2[C03 AC1/AC5]: every re-ruling home moved (overview+AGENTS, hourly cmd, four coord purpose comments, permissions.md purpose clause) and all four coord sources keep both forge allow rows — designed red until C03"
fi

# --- s3: worktree_create residue census (C05 AC3) ----------------------------------
if want s3; then
  # Q-D (owner ruling 2026-12-11) retired the tool and every grant row; D9
  # records the fact as LANDED at HEAD, so this census is a green-now HOLD pin:
  # any hit that names the tool as AVAILABLE is drift (red), history is fine.
  hits=$(grep -rn "worktree_create" .rulesync/ .agents/loops/ skills/ 2>/dev/null | cut -d: -f1,2 || true)
  bad=""
  while IFS= read -r ref; do
    [ -n "$ref" ] || continue
    f=${ref%%:*}; ln=${ref##*:}
    # History may wrap, so the vocabulary is read on a +-3-line window, not
    # the single hit line (the dated incident bullets run across lines).
    ctx=$(awk -v s=$((ln - 3)) -v e=$((ln + 3)) 'NR>=s && NR<=e' "$f")
    printf '%s\n' "$ctx" | grep -qiE 'retir|gone|no longer|not expose|does not expose|no .*worktree-creation|fallback|mints with the git|Q-D|absent|inert|pre-grant|\*\*20[0-9]{2}-|fixed' \
      || bad="$bad
$ref"
  done <<< "$hits"
  [ -z "$bad" ] || fail "s3[C05 AC3]: worktree_create hit(s) whose context does NOT read as retired-history:$bad"
  # Bite self-proof: a window naming the verb as AVAILABLE must be rejected —
  # a census that accepts any line containing the name is decoration.
  if printf 'the coordinator calls worktree_create to mint the run worktree, then proceeds with the warm leg\n' \
       | grep -qiE 'retir|gone|no longer|not expose|does not expose|no .*worktree-creation|fallback|mints with the git|Q-D|absent|inert|pre-grant|\*\*20[0-9]{2}-|fixed'; then
    fail "s3[C05 AC3] SELF-PROOF: an availability-teaching line passed the retired-history classifier — the census is vacuous"
  fi
  ok "s3[C05 AC3]: every worktree_create residue in .rulesync/ + .agents/loops/ + skills/ reads as retired-history (Q-D landed at HEAD — HOLD census, $(printf '%s\n' "$hits" | grep -c . ) hits)"
fi

# --- s4: the loop-file belt (C05 AC4) ----------------------------------------------
if want s4; then
  d=$(git diff --name-only "$BASE" -- .agents/loops/ || true)
  [ -z "$d" ] || fail "s4[C05 AC4]: .agents/loops/ changed vs $BASE ($d) — every loop-file body edit rotates the owner-approved loopFingerprint; that is an owner leg, any agent diff here is a breach to revert and report"
  ok "s4[C05 AC4]: .agents/loops/ diff vs $BASE is empty (fingerprint law — HOLD pin, green at HEAD)"
fi

# --- s5: stop-text six-home byte-equality belt (C05 AC4) ---------------------------
if want s5; then
  for f in "$BD_SRC" "$BD_GEN" .rulesync/subagents/agent-board-coord.md .rulesync/subagents/agent-variant-coord.md "$CR_RECONCILE"; do
    [ -f "$f" ] || fail "s5[C05 AC4]: $f missing"
    grep -qF "$LEGACY_STOP" "$f" \
      || fail "s5[C05 AC4]: $f lost the legacy sanctioned stop BYTE-IDENTICAL — the four-home literal is frozen wording (cf140 families); C02/C03 must move eligibility gates, never spellings"
  done
  # The plugin constant must equal the stored literal (the g17 sibling belt,
  # read independently here).
  grep -F "$LEGACY_STOP" "$CR_RECONCILE" | grep -qF 'SANCTIONED_STOP_TEXT' \
    || fail "s5[C05 AC4]: reconcile.ts SANCTIONED_STOP_TEXT is not the stored literal on one line"
  # Exactly ONE second (-pr-with-PR) spelling, byte-equal in its homes. The
  # spelling is identified by 'posted on the PR' + 'self-select'; extract it
  # from the boards source and require the identical bytes in the other three.
  python3 - "$BD_SRC" "$BD_GEN" "$PPR_SRC" "$PPR_GEN" <<'PY' || fail "s5[C05 AC4]: the second sanctioned spelling moved out of byte-equality across its homes"
import re, sys
paths = sys.argv[1:]
texts = {p: open(p, encoding="utf-8").read() for p in paths}
pat = re.compile(r'"([^"\n]{40,})"')
seconds = {}
for p, t in texts.items():
    hits = {s for s in pat.findall(t) if "question unanswered" in s and "PR" in s}
    seconds[p] = hits
boards = {s for s in seconds[paths[0]] if "self-select" in s or "continue" in s.lower()}
if len(boards) != 1:
    print(f"boards source must carry exactly one second spelling, found {len(boards)}"); sys.exit(1)
second = next(iter(boards))
for p in paths[1:]:
    if second not in texts[p]:
        print(f"{p} does not carry the boards' second spelling byte-identical"); sys.exit(1)
print("ok")
PY
  ok "s5[C05 AC4]: the legacy stop is byte-identical in all five read-homes (boards src+gen, both board-coord sources, the reconcile.ts constant) and exactly ONE -pr-with-PR second spelling is byte-equal across boards/push-pr src+gen (HOLD belt, green at HEAD)"
fi

# --- s6: branch-scope census (C05 AC1) ---------------------------------------------
if want s6; then
  # The six chunks' declared scope union (plan "Chunks"/"Files in scope",
  # DECISIONS D10/D13): rulesync sources + generated outputs, AGENTS.md, the
  # plan-template, the wekan-mcp skill, the wekan-mcp container, tests, and
  # this ticket's own plan folder. Anything else on the branch is scope drift.
  # AD-351 repair (2026-12-18, agent-test): the census whitelists ONLY the
  # cf-254 folder, so every LATER pipeline run's own plan folder reddens it —
  # a pre-existing guard artifact of any run that creates a plan folder
  # (proven red at d9244fa88, before any AD-351 implementation commit). The
  # own-ticket-folder admit rides the cf-196/cf-254 precedent the D40
  # three-walker coherence established: each ticket's own folder joins its
  # own guard's union, named and dated.
  { git diff --name-only "$BASE" || true; git ls-files --others --exclude-standard; } | sort -u >"$TMP/changed.txt"
  outside=""
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      # AD-386 C04 admit (once-per-ticket plan folder + the two scripts the
      # roster collapse legitimately moved): the scope union is this ticket's
      # census, but the branch carries later tickets' landed surfaces too.
      .rulesync/*|.opencode/*|AGENTS.md|tests/*|skills/wekan-mcp/*|containers/wekan-mcp/*|.agents/plans/templates/PLAN.md|.agents/plans/2026/2026-12-cf-254-refactor-agent-context-tuning/*|.agents/plans/2026/2026-12-feat-ad-351-reconciler-override-agent-board-kickoff/*|.agents/plans/2026/2026-12-ad-386-chore-fine-tune-agent-board/*|scripts/agent-board-coord-gate.sh|scripts/session-noop-audit.sh) : ;;
      *) outside="$outside $p" ;;
    esac
  done <"$TMP/changed.txt"
  [ -z "$outside" ] || fail "s6[C05 AC1]: path(s) outside the six chunks' scope union:$outside"
  ok "s6[C05 AC1]: every changed path vs $BASE sits inside the six-chunk scope union ($(grep -c . "$TMP/changed.txt") paths) — HOLD census, green at the test tip"
fi

printf 'cf-254 agent-context-tuning surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1
