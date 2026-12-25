#!/usr/bin/env bash
# AD-298 reconcile-renovate surface suite (agent-test, 2026-12-18).
#
# Pins C01 + C02 "## Tests": windowed grep contracts over the boards skill
# source (t1-t6) and the dep-mgr contract pair (t7-t9), plus the
# plan Commands the chunks name (rulesync generate --check + double-generate
# idempotence, git diff --exit-code guards on the loop file / renovate.json /
# the reconciler permission source). Same-commit rule as
# tests/boards-deps/surface.sh: every positive leg runs over SOURCE and the
# generated mirror; a red says the landed text lacks a pinned fact or dev
# wrote it somewhere else than the chunk says.
#
# AC trace: t1[C01 AC1 — the sweep paragraph: list_repo_pull_requests +
# renovate/ head-prefix filter + limit/one-page cap + truncation-report +
# sweep= report line, one Reconcile passage] t2[C01 AC1 — fail-open posture:
# one-retry + skip-and-report, retry-loop falsifier with fabricated controls]
# t3[C01 AC2 — the amended write-bounds sentence names the Low Priority
# card-creation move AND keeps never-a-claim/never-a-pickup verbatim]
# t4[C01 AC3 — the Follow-up cards Destination exception: Low Priority for
# renovate-PR cards, AD-298 cite, no parent_id/no lineage/no labels
# non-transfers] t5[C01 AC4/AC5/AC7 — no useDraftPR file-wide, source↔mirror
# parity, generate --check + second-generate no-op, git-diff guards on the
# loop file / renovate.json / agent-card-reconcile source] t6[C01 key
# decision Q4 — tracked-check: text-scan degrade + PRs-field steady state,
# live-board-each-pass, never a remembered set]
# t7[C02 AC1/AC3/AC5 — agents-role-dependency: the queue↔walk
# reconciliation (Low Priority cards = tracking artifact, forge-PR walk =
# authoritative) + the boards/AD-298 cite, mirror parity, no useDraftPR
# across the C02 pair] t8[C02 AC2 — agent-dep-mgr body names the
# same relationship; its permission block diffs to zero lines (frontmatter
# minus the description line is base-frozen)] t9[C02 AC4 — loop files,
# renovate.json, provision-board.py and the permission matrix are diff-clean
# vs base].
#
# Red posture: t1, t2, t3, t4, t6, t7 and t8's body leg are DESIGNED RED
# until C01/C02 dev lands the amendments — at base the Reconcile section
# names no sweep (the 'renovate' token is absent from the Follow-up cards
# section; the write-bounds sentence names no card creation; the dependency
# contract reads PRs from the forge and names no queue), so every window
# misses its groups. t5's negatives and t9 are green at base and HOLD — they
# fail only on breach (a permission-file diff, a loop-file edit, a
# useDraftPR literal, a stale mirror). The wording is dev's; these needles
# are the contract.
#
# Offline-deterministic text/frontmatter pins plus the plan Commands; no
# server, no board call.
#
# Usage:
#   bash tests/ad-298/surface.sh            # t1..t9
#   bash tests/ad-298/surface.sh t3 t7      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards-reconcile/SKILL.md"
BD_GEN=".opencode/skills/boards-reconcile/SKILL.md"
KICK_SRC=".rulesync/skills/boards-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/boards-kickoff/SKILL.md"
DEP_SRC=".rulesync/skills/agents-role-dependency/SKILL.md"
DEP_GEN=".opencode/skills/agents-role-dependency/SKILL.md"
AG_SRC=".rulesync/subagents/agent-dep-mgr.md"
AG_GEN=".opencode/agents/agent-dep-mgr.md"
RECON_SRC=".rulesync/subagents/agent-card-reconcile.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad298-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

BASE=$(git merge-base main HEAD)

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 9); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-9])$ ]] || fail "unknown check id '$a' (expected t1..t9)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Section extractor + OR-group minimum-window checker — the boards-deps
# shape, reused verbatim so the two suites read alike. Needle groups are
# alternation lists: the window must contain one match of EVERY group.
cat >"$TMP/sec.py" <<'PY'
import re, sys

def section(path, heading_pat):
    text = open(path).read()
    m = re.search(rf"(?ims)^#{{2,4}}[^\n]*{heading_pat}[^\n]*\n(.*?)(?=^#{{1,4}} |\Z)", text)
    return m.group(0) if m else None

def window(hay, groups, span):
    pts = []
    need = 0
    for gi, alts in enumerate(groups):
        found = False
        for alt in alts:
            for m in re.finditer(re.escape(alt), hay, re.I):
                pts.append((m.start(), gi)); found = True
        if not found:
            return None, [a for a in alts]
        need += 1
    pts.sort()
    cnt, have, best, left = {}, 0, None, 0
    for right, (pos, g) in enumerate(pts):
        if cnt.get(g, 0) == 0:
            have += 1
        cnt[g] = cnt.get(g, 0) + 1
        while have == need:
            s = pos - pts[left][0]
            if best is None or s < best:
                best = s
            lg = pts[left][1]
            cnt[lg] -= 1
            if cnt[lg] == 0:
                have -= 1
            left += 1
    if best is not None and best <= span:
        return best, None
    return best, "gap too wide"
PY

# Every leg runs over BOTH source and mirror; the mirror equality is
# pinned separately (t5/t7 parity arms) so a hand-edited mirror reddens.
check_pair() { # check_pair <file> <tlabel> <heading-pat|FULL> <span> <group|~sep>...
  local file="$1" label="$2" heading="$3" span="$4"; shift 4
  [ -f "$file" ] || fail "harness: $file missing"
  python3 - "$TMP/sec.py" "$file" "$heading" "$span" "${@//§/|}" <<'PY' || fail "$label[$file]: text pin failed (reason above)"
import sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
path, heading, span = sys.argv[2], sys.argv[3], int(sys.argv[4])
groups = [[a for a in g.split("|") if a] for g in sys.argv[5:]]
if heading == "FULL":
    hay = open(path).read()
else:
    hay = ns["section"](path, heading)
    if hay is None:
        print(f"no section heading matching {heading!r} — the pinned facts must live where the chunk says")
        sys.exit(1)
best, why = ns["window"](hay, groups, span)
if best is None:
    print(f"needle group {why!r} absent from the section — the pinned contract fact is not in the landed text")
    sys.exit(1)
if why:
    print(f"no single passage of {span} chars covers all needle groups (min span {best}) — the contract facts must read as one passage, not file-wide scatter")
    sys.exit(1)
print("ok")
PY
}
check_both() { local label="$1"; shift; for f in "$BD_SRC" "$BD_GEN"; do check_pair "$f" "$label" "$@"; done; }

# Generated-parity checker: body after the frontmatter must match (the
# ad-286 precedent — the agent pair's frontmatter is rulesync output, the
# body is the contract text).
cat >"$TMP/parity.py" <<'PY'
import re, sys
def body(p):
    text = open(p, encoding="utf-8").read()
    m = re.match(r"^---\n.*?\n---\n", text, re.S)
    return (text[m.end():] if m else text).lstrip("\n")
a, b = body(sys.argv[1]), body(sys.argv[2])
if a != b:
    print(f"{sys.argv[2]} body differs from {sys.argv[1]} — regenerate, never hand-edit"); sys.exit(1)
PY

# Frontmatter extractor for the base-freeze comparison (t8).
cat >"$TMP/fm.py" <<'PY'
import re, sys
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1], encoding="utf-8").read(), re.S)
if not m:
    print(f"{sys.argv[1]}: no YAML frontmatter"); sys.exit(1)
sys.stdout.write(m.group(1))
PY

# --- t1: the sweep paragraph (C01 AC1) — designed red until C01 dev + regen -----
# The reconciler's standing duty must read as ONE Reconcile passage: the
# typed readonly-forgejo read, the renovate/ head-prefix filter (the
# config-owned signal — RESEARCH R1.1: labels measured empty), the
# one-page limit with its report-named truncation, and the sweep= report
# line joining the tick counters.
if want t1; then
  check_both "t1[C01 AC1]" "reconcile loop" 3400 \
    'list_repo_pull_requests' 'renovate/' 'limit' 'truncat' 'sweep=' 'readonly-forgejo' \
    || fail "t1[C01 AC1]: the Reconcile section carries no sweep paragraph naming the readonly-forgejo PR read + the renovate/ head-prefix filter + the limit/truncation bound + the sweep= report line in one passage — designed red until C01"
  ok "t1[C01 AC1]: sweep paragraph pinned — read + filter + cap + truncation + report line in one passage (src+mirror)"
fi

# --- t2: the fail-open posture (C01 AC1) — designed red until C01 dev -----------
# The sweep's failure shape is the section's own control-card posture
# applied: ONE retry then skip-and-report, never a stall. The falsifier: a
# sentence that PRESCRIBES a retry loop (repetition without negation). The
# existing 'no retry loop, no stall' sentence is negated and passes; the
# fabricated violating/compliant controls prove teeth and scope (t4's
# boards-deps shape).
if want t2; then
  check_both "t2[C01 AC1]" "reconcile loop" 3400 \
    'fail-open' 'retry' 'skip' 'sweep' \
    || fail "t2[C01 AC1]: the sweep lacks the fail-open posture — one retry then skip the sweep and report it, never stalling the tick (the control-card degrade shape) — designed red until C01"
  cat >"$TMP/retry-loop.py" <<'PY'
import re, sys
NEG = re.compile(r"\bno\b|never|\bnot\b|without|avoid|suppress|skip", re.I)
bad = False
for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    for sent in re.split(r"(?<=[.!?])\s+", text):
        if re.search(r"retr|re-poll", sent, re.I) and re.search(r"loop|until it succeeds|repeatedly|keep (?:retrying|polling)", sent, re.I) \
           and not NEG.search(sent):
            print(f"{path}: retry-loop prescription without negation: {sent.strip()[:120]!r}")
            bad = True
sys.exit(1 if bad else 0)
PY
  cat >"$TMP/t2-violating.md" <<'MD'
The sweep retries the forge read in a loop until it succeeds, and every tick waits for that read to land.
MD
  cat >"$TMP/t2-compliant.md" <<'MD'
The sweep gets at most ONE retry, then skips the sweep and reports it; no retry loop, no stall.
MD
  python3 "$TMP/retry-loop.py" "$TMP/t2-violating.md" >/dev/null 2>&1 \
    && fail "t2 control: the fabricated retry-loop copy PASSED the negative — the arm is inert"
  python3 "$TMP/retry-loop.py" "$TMP/t2-compliant.md" >/dev/null 2>&1 \
    || fail "t2 control: the fabricated fail-open copy was REJECTED — the negative is overscoped (dev could not write the ruled sentence)"
  python3 "$TMP/retry-loop.py" "$BD_SRC" "$BD_GEN" \
    || fail "t2[C01 AC1 negative]: a sentence still prescribes a retry loop — the sweep fails open (skip + report), it never stalls the tick"
  ok "t2[C01 AC1]: fail-open pinned — one retry + skip-and-report, retry-loop falsifier with teeth and scope controlled"
fi

# --- t3: the amended write-bounds sentence (C01 AC2) — designed red --------------
# The bounds sentence at the Reconcile home gains the Low Priority
# card-creation move and must keep its never-claims/never-pickup tail
# BYTE-intact: the exception widens what the reconciler may create, never
# what it may claim or pick up.
if want t3; then
  python3 - "$BD_SRC" "$BD_GEN" <<'PY' || fail "t3[C01 AC2]: the write-bounds sentence was not amended as required (reason above)"
import re, sys
ANCHOR = "Its own board writes"
TAIL = "never a pickup of a card it did not spawn"
for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    i = text.find(ANCHOR)
    if i < 0:
        print(f"{path}: the write-bounds anchor {ANCHOR!r} is gone — C01 amends the sentence in place, it never deletes it"); sys.exit(1)
    j = text.find(TAIL, i)
    if j < 0:
        print(f"{path}: the never-pickup tail {TAIL!r} was lost — the exception widens creations only"); sys.exit(1)
    win = text[i:j + len(TAIL)]
    if "Low Priority" not in win or not re.search(r"creat", win, re.I):
        print(f"{path}: the bounds sentence names no Low Priority card-creation move (C01 AC2)"); sys.exit(1)
    if not re.search(r"never a claim", win, re.I):
        print(f"{path}: the bounds sentence lost never-a-claim"); sys.exit(1)
print("ok")
PY
  ok "t3[C01 AC2]: bounds sentence amended — Low Priority creation named, never-claims/never-pickup tail verbatim (src+mirror)"
fi

# --- t4: the Destination exception (C01 AC3) — designed red ----------------------
# The Follow-up cards law sends every follow-up to Inbox and says "never
# Low Priority"; the AD-298 exception is a NAMED exception beside it: the
# renovate-PR cards land in Low Priority (owner-directed), and the
# non-transfers are stated — no parent_id, no lineage edge, no label
# inheritance (origin is a PR, not a card).
if want t4; then
  for f in "$KICK_SRC" "$KICK_GEN"; do
    check_pair "$f" "t4[C01 AC3]" "Follow-?up cards" 2600 \
    'Low Priority' 'renovate' 'parent_id' 'lineage' 'label' 'AD-298' \
    || fail "t4[C01 AC3]: the Follow-up cards section carries no Low Priority exception naming the renovate-PR cards and their non-transfers (parent_id / lineage / labels) in one passage — designed red until C01 (the 'renovate' token is absent from this section at base)"
  done
  ok "t4[C01 AC3]: Destination exception pinned — Low Priority + renovate origin + the three non-transfers + AD-298 cite (src+mirror)"
fi

# --- t5: negatives + regen hygiene (C01 AC4/AC5/AC7) — green at base, HOLD -------
if want t5; then
  # AC7: the amendment is draft-agnostic — no useDraftPR literal anywhere
  # (AD-297 §A's key is draftPR and the read tier carries no draft field,
  # RESEARCH R1.1; the sweep must work pre- and post-AD-297).
  for f in "$BD_SRC" "$BD_GEN"; do
    grep -qF 'useDraftPR' "$f" \
      && fail "t5[C01 AC7]: $f carries a useDraftPR literal — the sweep text must be draft-agnostic" || true
  done
  # AC4: source↔mirror parity (the mirror is regen-only).
  python3 "$TMP/parity.py" "$BD_SRC" "$BD_GEN" \
    || fail "t5[C01 AC4]: the generated boards body diverges from the source — regenerate, never hand-edit"
  # Plan Commands: generate --check clean, and the second generate is a
  # no-op (idempotence — the plan's smoke leg). Skip-with-warning when
  # rulesync is unresolvable (ad-273/ad-286 precedent).
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t5[C01 AC4]: rulesync not resolvable here — generate --check + idempotence skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t5[C01 AC4]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    git status --porcelain >"$TMP/before.txt"
    timeout 300 $RS generate >"$TMP/rs2.log" 2>&1 \
      || { tail -n 15 "$TMP/rs2.log" >&2; fail "t5[C01 AC4]: rulesync generate failed"; }
    git status --porcelain >"$TMP/after.txt"
    diff "$TMP/before.txt" "$TMP/after.txt" >/dev/null \
      || fail "t5[C01 AC4]: the second rulesync generate is NOT a no-op — the tree moved on regen (non-idempotent generator or uncommitted source/mirror skew)"
    ok "t5[C01 AC4]: rulesync generate --check clean + second generate a no-op"
  fi
  # AC5: the doctrine-only posture — the loop file and the reconciler
  # permission source stay byte-frozen; renovate.json is frozen EXCEPT in the
  # AD-309 rename era, where owner ruling Q3 sanctions its prose-only rename
  # edits (shape-gated: every changed line must carry the rename pair, so a
  # rule-logic edit still reddens). BASE-vs-worktree covers committed +
  # uncommitted legs.
  git diff --quiet "$BASE" -- ".agents/loops/card-reconcile.md" \
    || fail "t5[C01 AC5]: .agents/loops/card-reconcile.md changed vs base — C01 is doctrine-only; the loop file stays byte-frozen"
  # AD-386 C04 era gate: the roster collapse's name sweep moved the reconciler
  # spawn roster's name rows — admitted ONLY as the exact name substitution
  # (agent-board-coord-pr -> agent-board-coord, agent-board-coord-local ->
  # agent-variant-coord); any other edit to the permission source still
  # reddens. The diff-marker strip before pairing: the roster lines are
  # markdown bullets, so their diff form starts with --/++ and a positional
  # [+-][+-] header filter would eat the very lines this gate grades.
  if ! git diff --quiet "$BASE" -- "$RECON_SRC"; then
    # AD-478 C04 era: the reconciler source also carries the role-skill
    # rename (pipeline-role-* -> agents-role-*, plus the new explore row)
    # and the process-skill rename (pipeline-conventions -> agents,
    # pipeline-model-map -> agents-model-map) — normalize those before
    # pairing, and drop the explore deny block (new row, no counterpart).
    norm_diff=$(python3 - "$BASE" "$RECON_SRC" <<'PYEOF'
import subprocess, sys
from collections import Counter
out = subprocess.run(['git', 'diff', '-U0', sys.argv[1], '--', sys.argv[2]], capture_output=True, text=True).stdout
lines = [l[1:] for l in out.splitlines() if l.startswith(('+', '-')) and not l.startswith(('--- ', '+++ '))]
def norm(s):
    return (s.replace('agent-board-coord-pr', 'agent-board-coord')
             .replace('agent-board-coord-local', 'agent-variant-coord')
             .replace('pipeline-role-', 'agents-role-')
             .replace('pipeline-conventions', 'agents')
             .replace('pipeline-model-map', 'agents-model-map')
             .replace('/boards-reconcile', '/boards')
             .replace('/boards-pickup', '/boards'))
lines = [norm(l) for l in lines]
# Firewall rows (skill deny blocks, incl. the new explore row) are graded
# by agent-perms A26 / agents-role-rename t2, not by this freeze.
kept = [l for l in lines
        if l.strip() not in ('- action: skill', 'effect: deny')
        and not l.strip().startswith('resource: agents-role-')]
for k, v in sorted(Counter(kept).items()):
    if v % 2 != 0:
        print(f'{v} {k}')
PYEOF
)
    [ -z "$norm_diff" ] \
      || fail "t5[C01 AC5; AD-386 C04]: $RECON_SRC changed vs base beyond the roster name sweep — the reconciler permission source stays byte-frozen except the exact name substitution; unexplained delta: $norm_diff"
  fi
  rename_shape_gate() { # rename_shape_gate <path> — allowed diff = rename-pair lines only
    local bad
    bad=$(git diff "$BASE" -- "$1" | grep '^[+-]' | grep -v '^[+-][+-]' \
      | grep -vc -e 'dependency-manager' -e 'dep-mgr' || true)
    [ "$bad" = 0 ] || fail "t5[C01 AC5]: $1 changed beyond the sanctioned rename prose — rule logic / non-rename edits stay frozen (owner ruling Q3 sanctions the rename edit only)"
  }
  RENAMED_ERA=0
  if [ -f .rulesync/subagents/agent-dep-mgr.md ] && [ ! -f .rulesync/subagents/agent-dependency-manager.md ]; then RENAMED_ERA=1; fi
  if git diff --quiet "$BASE" -- renovate.json; then :
  elif [ "$RENAMED_ERA" = 1 ]; then rename_shape_gate renovate.json
  else fail "t5[C01 AC5]: renovate.json changed vs base outside the rename era — it stays byte-frozen"; fi
  ok "t5[C01 AC4/AC5/AC7]: no useDraftPR, mirror parity, regen clean + idempotent, loop/reconciler-source diff-clean, renovate.json frozen or rename-shape-gated"
fi

# --- t6: the tracked-check shapes (C01 Q4) — designed red ------------------------
# Idempotency is the sweep's own new law: the check runs against the LIVE
# board each pass, never a remembered set. Both shapes must be named — the
# text-scan degrade today (PR number / renovate/ branch in title+description)
# and the PRs-field steady state that activates when the owner applies
# AD-296 C04.
if want t6; then
  check_both "t6[C01 Q4]" "reconcile loop" 3400 \
    'text-scan|text scan' 'PRs' 'live board|each pass' 'remembered' \
    || fail "t6[C01 Q4]: the tracked-check lacks both shapes (text-scan degrade + PRs-field steady state) with the live-board-each-pass law in one passage — designed red until C01"
  ok "t6[C01 Q4]: tracked-check pinned — text-scan + PRs field, live-board-each-pass, never-remembered (src+mirror)"
fi

# --- t7: the dependency-skill reconciliation (C02 AC1) — designed red ------------
# The Q3 ruling: the walk stays forge-PR-driven as the source of truth for
# work; the Low Priority cards are named as the per-PR tracking/queue
# artifact the reconciler's sweep mints, and the two cite each other so
# the texts cannot drift (boards Reconcile section / AD-298 named).
if want t7; then
  check_pair "$DEP_SRC" "t7[C02 AC1]" "FULL" 1600 \
    'Low Priority' 'AD-298|Reconcile section|boards skill' 'authoritative|source of truth' 'queue|tracking' \
    || fail "t7[C02 AC1]: agents-role-dependency names no queue/walk reconciliation (Low Priority cards = tracking artifact, forge-PR walk = authoritative, AD-298/boards cite) — designed red until C02"
  check_pair "$DEP_GEN" "t7[C02 AC1]" "FULL" 1600 \
    'Low Priority' 'AD-298|Reconcile section|boards skill' 'authoritative|source of truth' 'queue|tracking' \
    || fail "t7[C02 AC1]: the generated dependency mirror lacks the reconciliation — regenerate"
  python3 "$TMP/parity.py" "$DEP_SRC" "$DEP_GEN" \
    || fail "t7[C02 AC3]: the generated dependency skill body diverges from the source — regenerate, never hand-edit"
  # AC5: draft-agnostic across the whole C02 pair.
  for f in "$DEP_SRC" "$DEP_GEN" "$AG_SRC" "$AG_GEN"; do
    grep -qF 'useDraftPR' "$f" \
      && fail "t7[C02 AC5]: $f carries a useDraftPR literal — the alignment must work pre- and post-AD-297" || true
  done
  ok "t7[C02 AC1/AC3/AC5]: reconciliation sentence + cite pinned, mirror parity, no useDraftPR across the pair"
fi

# --- t8: the agent contract-summary leg + permission freeze (C02 AC2) -------------
# The body carries the same one-relationship statement (cite-never-restate
# discipline); the frontmatter's permission block diffs to zero lines —
# the description line is the ONE frontmatter field C02 may touch, so the
# freeze compares everything else byte-for-byte against base.
if want t8; then
  [ -f "$AG_SRC" ] || fail "t8[C02 AC2]: $AG_SRC missing"
  python3 - "$AG_SRC" "$AG_GEN" <<'PY' || fail "t8[C02 AC2]: the agent body lacks the queue-relationship statement (reason above)"
import re, sys
for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    m = re.match(r"^---\n.*?\n---\n", text, re.S)
    body = text[m.end():] if m else text
    if "Low Priority" not in body or "AD-298" not in body:
        print(f"{path}: the contract-summary body names no Low Priority queue relationship with the AD-298 cite"); sys.exit(1)
print("ok")
PY
  # Rename era (AD-309 C01, owner ruling Q3): the source moved WITH its
  # name — base holds the OLD path, so the base-side frontmatter read
  # follows the rename; the permission rows are name-agnostic and must
  # still diff to zero.
  base_agent="$AG_SRC"
  excl='^description:'
  if ! git cat-file -e "$BASE:$AG_SRC" 2>/dev/null; then
    # Rename era: the name field moves WITH the source (C01's sanctioned
    # frontmatter edit), so the freeze excludes it on this leg only.
    base_agent=".rulesync/subagents/agent-dependency-manager.md"
    excl='^description:|^name:'
  fi
  git show "$BASE:$base_agent" >"$TMP/base-agent.md"
  python3 "$TMP/fm.py" "$AG_SRC" | grep -vE "$excl" >"$TMP/fm-head.raw"
  python3 "$TMP/fm.py" "$TMP/base-agent.md" | grep -vE "$excl" >"$TMP/fm-base.raw"
  # AD-478 C04 era: normalize the role-skill rename and drop the new
  # agents-role-explore deny block before the frontmatter freeze diff.
  python3 - "$TMP/fm-head.raw" "$TMP/fm-head.txt" "$TMP/fm-base.raw" "$TMP/fm-base.txt" <<'PYEOF'
import sys
for src, dst in ((sys.argv[1], sys.argv[2]), (sys.argv[3], sys.argv[4])):
    lines = [l.replace('pipeline-role-', 'agents-role-').replace('pipeline-conventions', 'agents').replace('pipeline-model-map', 'agents-model-map') for l in open(src).read().splitlines()]
    kept, i = [], 0
    while i < len(lines):
        if lines[i].strip() == '- action: skill' and i + 2 < len(lines) and 'resource: agents-role-explore' in lines[i + 1]:
            i += 3
        else:
            kept.append(lines[i]); i += 1
    open(dst, 'w').write('\n'.join(kept) + '\n')
PYEOF
  diff "$TMP/fm-base.txt" "$TMP/fm-head.txt" \
    || fail "t8[C02 AC2]: the agent source frontmatter moved from base beyond the sanctioned lines (description; plus name in the AD-309 rename era) — the permission block is untouched by C02 (A24 census grades it; a permission-line diff is a FAIL)"
  python3 "$TMP/parity.py" "$AG_SRC" "$AG_GEN" \
    || fail "t8[C02 AC2]: the generated agent body diverges from the source — regenerate, never hand-edit"
  ok "t8[C02 AC2]: body names the relationship; frontmatter (minus description) base-frozen; mirror parity"
fi

# --- t9: the C02 negatives (C02 AC4) — green at base, HOLD -----------------------
# No grant change rides Q3: the loop files, renovate.json, the provision
# engine and the permission matrix are diff-clean vs base — EXCEPT in the
# AD-309 rename era, where owner ruling Q3 sanctions the rename's edits to
# the loops directory, renovate.json and the permission matrix (shape-gated:
# every changed line carries the rename pair, so any other edit still
# reddens). provision-board.py: the AD-309 C02 roster correction is a
# SANCTIONED engine edit (card item 8, owner Q1 2026-12-18), era-gated on
# the corrected artifact — its CONTENT is graded byte-exact by the roster
# suites (cf178-vocabulary V1, ad296-final N2, wekan-board-provision t8),
# so this freeze's era gate carries the sanction and those suites carry the
# shape; outside the era the file stays byte-frozen.
if want t9; then
  RENAMED_ERA=0
  if [ -f .rulesync/subagents/agent-dep-mgr.md ] && [ ! -f .rulesync/subagents/agent-dependency-manager.md ]; then RENAMED_ERA=1; fi
  rename_shape_gate() { # rename_shape_gate <path> — allowed diff = rename-pair lines only
    local bad
    bad=$(git diff "$BASE" -- "$1" | grep '^[+-]' | grep -v '^[+-][+-]' \
      | grep -vc -e 'dependency-manager' -e 'dep-mgr' || true)
    [ "$bad" = 0 ] || fail "t9[C02 AC4]: $1 changed beyond the sanctioned rename prose — anything else stays byte-frozen (owner ruling Q3 sanctions the rename edit only)"
  }
  # AD-386 C04 era: the roster collapse retired the four coord sources and the
  # permission matrix moved WITH them (the same-commit agents-sync duty) —
  # era-gated on the four sources gone and the two survivors present. The
  # matrix's current contract is graded by the matrix suites (agent-perms,
  # wekan-mcp t4, forgejo-mcp t11); this freeze's era gate carries the
  # sanction. Outside the era the matrix stays byte-frozen.
  C04_ERA=0
  if [ ! -f .rulesync/subagents/agent-coord-local.md ] \
     && [ ! -f .rulesync/subagents/agent-coord-pr.md ] \
     && [ ! -f .rulesync/subagents/agent-board-coord-local.md ] \
     && [ ! -f .rulesync/subagents/agent-board-coord-pr.md ] \
     && [ -f .rulesync/subagents/agent-board-coord.md ] \
     && [ -f .rulesync/subagents/agent-variant-coord.md ]; then C04_ERA=1; fi
  gated_freeze() { # gated_freeze <path>
    if git diff --quiet "$BASE" -- "$1"; then return 0; fi
    if [ "$1" = ".agents/loops/" ]; then
      bad=$(git diff "$BASE" -- "$1" | grep '^[+-]' | grep -v '^[+-][+-]' | grep -vc -e 'pipeline-role-' -e 'agents-role-' || true)
      [ "$bad" = 0 ] && return 0
    fi
    # AD-386 C04: the matrix rides the roster collapse's era.
    if [ "$C04_ERA" = 1 ] && [ "$1" = ".rulesync/skills/agents-sync/references/permissions.md" ]; then
      printf 'skip: %s\n' "t9[AD-386 C04]: permissions.md moved with the roster collapse — the matrix suites carry its current contract" >&2
      return 0
    fi
    [ "$RENAMED_ERA" = 1 ] || fail "t9[C02 AC4]: $1 changed vs base outside the rename era — it stays byte-frozen"
    rename_shape_gate "$1"
  }
  for f in ".agents/loops/" renovate.json ".rulesync/skills/agents-sync/references/permissions.md"; do
    gated_freeze "$f"
  done
  if git diff --quiet "$BASE" -- scripts/provision-board.py; then :
  elif [ -f charts/wekan/rules/board-rules-v12.99-hitl-corrected.json ]; then :
  else fail "t9[C02 AC4]: scripts/provision-board.py changed vs base outside the AD-309 C02 era (the corrected artifact absent) — it stays byte-frozen"; fi
  ok "t9[C02 AC4]: loops / renovate.json / permissions matrix diff-clean or rename-shape-gated; provision-board.py diff-clean or AD-309 C02-sanctioned"
fi

printf 'PASS: ad-298 reconcile-renovate surface (%d ok)\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1