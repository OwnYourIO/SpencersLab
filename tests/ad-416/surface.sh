#!/usr/bin/env bash
# AD-416 dep-lane surface suite (agent-test, 2026-12-20).
#
# Pins both chunks' "## Tests": the C01 checkout-arm prose legs (the CHECKED_OUT
# verdict literal in the kickoff skill's Worktree + branch bullet, the two
# grant-containment sentences naming the checkout arm, the mint mechanics not
# restated outside that bullet) and the C02 chain legs (the narrow dated
# amendment "AD-416 amends AD-296 C12" on all four amended surfaces, the
# never-close/never-rebase teeth surviving, the green-gate merge precondition
# authored once in pipeline-role-dependency and cited, agent-deploy's explicit
# "never approves or merges" boundary + post-merge watch shape, the dep-coord
# cleanup gate/order/removals, the VESTIGIAL narrowing scoped to dep-coord with
# the board/variant Q4 posture intact). Harness shape is tests/ad-306/surface.sh's
# (check_pair window over src + mirror) plus the ad-352 single-authority count.
#
# AC trace: t1[C01 AC3 — CHECKED_OUT in the kickoff bullet, src+mirror]
# t2[C01 AC4 — both containment sentences name the checkout arm] t3[C01 AC3 —
# CHECKED_OUT occurs exactly once in .rulesync/, home pipeline-kickoff: the
# no-restatement negative] t4[C02 AC1 — the dated amendment cite on all four
# amended surfaces] t5[C02 AC1 — the never-close/rebase prohibition survives on
# every amended surface] t6[C02 AC1 — the green-gate precondition (no merge
# without a GREEN CI read through the role's own PR-CI verification duty) in the
# authored duty AND its cites] t7[C02 AC2 — deploy never-approves-or-merges +
# post-merge watch/cleanup-gate duty shape] t8[C02 AC3 — the cleanup gate
# sentence] t9[C02 AC3 — the cleanup section: gate, last-step order, three
# removals, no-cleanup stop] t10[C02 AC3/D4 — VESTIGIAL narrowing names
# dep-coord; board/variant coords keep "step 10 moves nothing"] t11[C02 AC1 —
# the merge duty authored once: the merge endpoint literal appears exactly once
# in .rulesync/] t12[C01 AC4+C02 AC5 — tests/agent-perms green: zero permission
# row drift] t13[C02 AC5+AC6 — the dep-lane pin suites + the board-preload-
# probe grant row re-grade green] t14[C01 AC5+
# C02 AC7 — rulesync generate --check clean] t15[C02 AC1 — verdict equivalence:
# LOW and SAFE treated identically for the merge decision, in the authored duty
# AND its cites] t16[C02 AC3 — the Finished-move exception: dep-coord moves its
# OWN dep card to Finished on the safe path, carrying the owner-directive cite
# (2026-12-20) and the own-card scoping, src+twin] t17[C02 AC4 — the NO-preload
# carve-out: the boards consumer paragraph's dep-lane exception clause (owner
# cite) + dep-coord's operative own-card sentence, src+twin, family default
# untouched] t17[C02 AC4 — the NO-preload
# carve-out: the boards consumer paragraph's dep-lane exception clause (owner
# cite) + dep-coord's operative own-card sentence, src+twin, family default
# untouched] t18[C03 AC1 — dep-mgr duty refinements: the ready-flip trigger
# reads LOW-or-SAFE (role-dependency + dep-mgr) and the changelog ladder
# carries the attempt-to-find emphasis] t19[C03 AC1 — the merge-clause move:
# dep-mgr's duty goes approve-side with the dated 2026-12-21 cite naming
# dep-coord as the merge authority (role-dependency + dep-mgr + overview)]
# t20[C03 AC2 — dep-coord's merge duty: merge gated on agent-deploy's good
# PR-status read, riding the global-forgejo row, the green pre-merge gate
# restated, src+twin] t21[C03 AC2 — the routing loop: the three new subagent
# rows + roster bullets and the amended (not deleted) "Two rows, nothing
# else" sentence with the owner cite, src+twin] t22[C03 AC3 — the main-sync.yaml
# post-merge verification check (role-deploy + agent-deploy, src+twin)].
#
# Red posture: t1..t11 and t15..t22 are DESIGNED RED at base (no AD-416 text
# exists in .rulesync/ yet — the implementation has not landed); t5 partially
# green at base (the prohibition teeth exist pre-amendment and must survive
# it); t13/t14 green at base, HOLD; t12 is INTERMEDIATE-RED from the P2
# expectation update onward (ad-379-dep-coord P2 now pins the five-row roster
# ahead of the rows — it turns green again only when C03 dev lands them). The
# wording is dev's; these needles are the contract.
#
# Offline-deterministic text pins plus the plan Commands gates; no server.
#
# Usage:
#   bash tests/ad-416/surface.sh            # t1..t14
#   bash tests/ad-416/surface.sh t1 t4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

KS_SRC=".rulesync/skills/pipeline-kickoff/SKILL.md"
KS_GEN=".opencode/skills/pipeline-kickoff/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
DC_SRC=".rulesync/subagents/agent-dep-coord.md"
DC_GEN=".opencode/agents/agent-dep-coord.md"
DM_SRC=".rulesync/subagents/agent-dep-mgr.md"
DM_GEN=".opencode/agents/agent-dep-mgr.md"
DQ_SRC=".rulesync/skills/pipeline-role-dependency/SKILL.md"
DQ_GEN=".opencode/skills/pipeline-role-dependency/SKILL.md"
OV_SRC=".rulesync/rules/overview.md"
PM_REF=".rulesync/skills/agents-sync/references/permissions.md"
DP_SRC=".rulesync/skills/pipeline-role-deploy/SKILL.md"
DP_GEN=".opencode/skills/pipeline-role-deploy/SKILL.md"
DA_SRC=".rulesync/subagents/agent-deploy.md"
DA_GEN=".opencode/agents/agent-deploy.md"
BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"

# The four surfaces the narrow amendment lands on (C02 Tasks T3: three
# contradicted surfaces + the permissions reference row).
AMENDED=("$DM_SRC" "$DQ_SRC" "$OV_SRC" "$PM_REF")

# The merge endpoint literal is the authored duty's single home marker: the
# duty is authored once in pipeline-role-dependency and cited elsewhere, so a
# restatement anywhere else in .rulesync/ breaks the count (ad-352 t2 shape).
MERGE_EP="pulls/{index}/merge"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad416-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 22); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-9]|1[0-9]|2[0-2])$ ]] || fail "unknown check id '$a' (expected t1..t22)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Section extractor + OR-group minimum-window checker — the ad-298/ad-306 shape,
# reused so the suites read alike. Needle groups are alternation lists: the
# window must contain one match of EVERY group.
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

# Every leg runs over BOTH source and mirror; regen-currency (t14) is the
# standing guard that the mirror came from generate, never a hand edit.
check_pair() { # check_pair <file> <tlabel> <heading-pat|FULL> <span> <group|sep>...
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

# --- t1: the checkout-arm verdict literal in the kickoff bullet (C01 AC3) — designed red ---
# The Worktree + branch bullet is the mint mechanics' single authority (C01
# Tasks T2); the dep-lane checkout leg it gains must name the arm's verdict
# literal there — the bullet, not a second home.
if want t1; then
  for f in "$KS_SRC" "$KS_GEN"; do
    check_pair "$f" "t1[C01 AC3]" "FULL" 9000 \
      'Worktree + branch' 'CHECKED_OUT' \
      || fail "t1[C01 AC3]: $f — the Worktree + branch bullet names no CHECKED_OUT verdict — designed red until dev"
  done
  ok "t1[C01 AC3]: CHECKED_OUT pinned in the kickoff bullet (src+mirror)"
fi

# --- t2: the containment sentences name the checkout arm (C01 AC4) — designed red ---
# The scoped `bash scripts/kickoff-mint-branch.sh` grant is contained by prose
# in two places (the dep-coord grant-containment comment, the role-coord
# containment sentence); both must name the checkout arm as in-contract —
# attach the run's worktree to the run's OWN PR head, never another run's
# surfaces. No permission row moves (t12 grades that).
if want t2; then
  for f in "$RC_SRC" "$RC_GEN"; do
    check_pair "$f" "t2[C01 AC4]" "FULL" 600 \
      'kickoff-mint-branch' 'checkout' \
      || fail "t2[C01 AC4]: $f — the mint-grant containment sentence names no checkout arm — designed red until dev"
  done
  for f in "$DC_SRC" "$DC_GEN"; do
    check_pair "$f" "t2[C01 AC4]" "FULL" 1500 \
      'kickoff' 'checkout' \
      || fail "t2[C01 AC4]: $f — the grant-containment comment names no checkout arm — designed red until dev"
  done
  ok "t2[C01 AC4]: both containment surfaces name the checkout arm (src+mirror)"
fi

# --- t3: the mint mechanics are not restated outside the kickoff bullet (C01 AC3) ---
# Single-authority proof on the new verdict literal: exactly one home in
# .rulesync/ (the kickoff skill source; its generated mirror rides t14's
# regen check). A restatement in boards or elsewhere breaks the count — this
# is also the no-second-copy negative of C01 AC3.
if want t3; then
  hits=$(grep -rlF 'CHECKED_OUT' .rulesync/ 2>/dev/null | wc -l || true)
  where=$(grep -rlF 'CHECKED_OUT' .rulesync/ 2>/dev/null | tr '\n' ' ' || true)
  [ "$hits" -eq 1 ] || fail "t3[C01 AC3]: CHECKED_OUT occurs in $hits .rulesync/ files ($where) — the checkout mechanics are single-authored in the kickoff skill (exactly 1 expected; 0 = not yet landed, >1 = a restatement)"
  echo "$where" | grep -q "pipeline-kickoff/SKILL.md" \
    || fail "t3[C01 AC3]: the single CHECKED_OUT hit is outside pipeline-kickoff/SKILL.md — the bullet's single-authority home is wrong"
  ok "t3[C01 AC3]: CHECKED_OUT single-authored in the kickoff bullet"
fi

# --- t4: the narrow dated amendment cite on all four amended surfaces (C02 AC1) — designed red ---
# Q1 ruled (a): the C12 override rides a DATED amendment sentence set, not a
# rewrite. The citation string is the pattern's marker (AD-347/AD-379 shape);
# every contradicted surface + the permissions reference row carries it.
if want t4; then
  for f in "${AMENDED[@]}"; do
    [ -f "$f" ] || fail "harness: $f missing"
    grep -qF 'AD-416 amends AD-296 C12' "$f" \
      || fail "t4[C02 AC1]: $f carries no 'AD-416 amends AD-296 C12' cite — designed red until dev"
  done
  ok "t4[C02 AC1]: the dated amendment cite is on all four amended surfaces"
fi

# --- t5: the never-close/never-rebase teeth survive the amendment (C02 AC1) — HOLD ---
# The amendment narrows the merge prohibition ONLY; close and rebase stay
# forbidden verbatim on every amended surface (C02 AC1). Green at base — the
# prohibition text exists pre-amendment; it reddens only if an edit takes it
# with the merge clause. Lines wrap across files, so the grep reads the file
# unwrapped.
if want t5; then
  for f in "${AMENDED[@]}"; do
    tr '\n' ' ' <"$f" | grep -Eiq 'never close|close or rebase|closes or rebases|close/rebase|never[^.]{0,60}rebase' \
      || fail "t5[C02 AC1]: $f lost the never-close/never-rebase prohibition — the amendment narrows the MERGE clause only"
  done
  ok "t5[C02 AC1]: the never-close/never-rebase prohibition survives on all amended surfaces"
fi

# --- t6: the green-gate precondition, authored and cited (C02 AC1) — designed red ---
# Q2 ruled: the merge is gated on a GREEN CI read BEFORE merging, through the
# role's OWN existing PR-CI verification duty (three-read shape over
# readonly-forgejo). The authored duty (pipeline-role-dependency) must carry
# gate + authorship in one passage; the cited surfaces (dep-mgr, overview)
# must name the gate without restating the duty.
if want t6; then
  for f in "$DQ_SRC" "$DQ_GEN"; do
    check_pair "$f" "t6[C02 AC1]" "FULL" 900 \
      'green' ' CI|PR-CI' 'merge' 'readonly-forgejo|three-read|PR-CI' \
      || fail "t6[C02 AC1]: $f — the authored duty names no GREEN-CI merge precondition through the role's own PR-CI duty — designed red until dev"
  done
  for f in "$DM_SRC" "$DM_GEN" "$OV_SRC"; do
    check_pair "$f" "t6[C02 AC1]" "FULL" 600 \
      'green' 'merge' \
      || fail "t6[C02 AC1]: $f — the cite surface names no green-before-merge gate — designed red until dev"
  done
  ok "t6[C02 AC1]: green-gate precondition pinned in the authored duty + its cites"
fi

# --- t7: agent-deploy's boundary + post-merge duty shape (C02 AC2) — designed red ---
# The deploy carrier's contract gains an explicit "never approves or merges"
# sentence for the dep-lane shape (D7: contractual prose, not a permission
# change) and names the post-merge job watch + cluster verification as the
# cleanup gate — beside its existing duties.
if want t7; then
  for f in "$DP_SRC" "$DP_GEN"; do
    tr '\n' ' ' <"$f" | grep -Eiq 'never[^.]{0,80}approv[a-z]*[^.]{0,60}merge' \
      || fail "t7[C02 AC2]: $f — no explicit never-approves-or-merges sentence — designed red until dev"
  done
  for f in "$DA_SRC" "$DA_GEN"; do
    check_pair "$f" "t7[C02 AC2]" "FULL" 700 \
      'post-merge|after the dep-mgr|after the merge' 'cluster' \
      || fail "t7[C02 AC2]: $f — no post-merge watch + cluster-verification duty shape — designed red until dev"
  done
  ok "t7[C02 AC2]: deploy never-approve/merge boundary + post-merge watch shape pinned"
fi

# --- t8: the cleanup gate sentence (C02 AC3) — designed red ------------------------
# The cleanup is CONDITIONAL: it runs only when the chain came back clean
# (the owner direction — "only if all that's clean"). The gate sentence must
# read as one passage in dep-coord's source and its twin.
if want t8; then
  for f in "$DC_SRC" "$DC_GEN"; do
    check_pair "$f" "t8[C02 AC3]" "FULL" 1500 \
      'cleanup' 'only if|only when|gated' 'clean' \
      || fail "t8[C02 AC3]: $f — no conditional-cleanup gate sentence — designed red until dev"
  done
  ok "t8[C02 AC3]: the cleanup gate sentence pinned (src+twin)"
fi

# --- t9: the cleanup section states gate, order, removals and the stop (C02 AC3) ---
# One passage carrying the whole cleanup contract: the gate (verification
# clean), the order (LAST step), the three removals (session archive, own
# worktree, LOCAL branch only) and the no-cleanup-on-any-unclean-leg stop.
# The remote branch and the PR are never in the removal set (C02 Tasks T3).
if want t9; then
  for f in "$DC_SRC" "$DC_GEN"; do
    check_pair "$f" "t9[C02 AC3]" "FULL" 3000 \
      'archive' 'worktree' 'local branch' 'last step' 'stop and report|no cleanup' \
      || fail "t9[C02 AC3]: $f — no single passage carries gate + last-step order + three removals + stop — designed red until dev"
  done
  ok "t9[C02 AC3]: the cleanup section's full contract pinned (src+twin)"
fi

# --- t10: the VESTIGIAL narrowing is scoped to dep-coord (C02 AC3/D4) — designed red ---
# The "never call them" contradiction retires FOR dep-coord on both surfaces
# (the agent comment + the role-coord sentence), and the narrowing NAMES
# dep-coord so the shared sentence keeps the board/variant coords' Q4 posture
# — "step 10 moves nothing" stays byte-present for them.
if want t10; then
  for f in "$RC_SRC" "$RC_GEN"; do
    check_pair "$f" "t10[C02 AC3]" "FULL" 1000 \
      'vestigial' 'dep-coord' \
      || fail "t10[C02 AC3]: $f — the VESTIGIAL narrowing names no dep-coord — designed red until dev"
    grep -qF 'step 10 moves nothing' "$f" \
      || fail "t10[C02 AC3]: $f lost 'step 10 moves nothing' — the board/variant coords' Q4 posture must stay untouched (D4)"
  done
  ok "t10[C02 AC3]: VESTIGIAL narrowing scoped to dep-coord, Q4 posture intact"
fi

# --- t11: the merge duty is authored once (C02 AC1) — designed red -----------------
# Single-authority proof on the merge endpoint literal (ad-352 t2 shape): the
# authored duty in pipeline-role-dependency is the only .rulesync/ home of the
# merge call shape; every other surface cites the duty, never restates it.
if want t11; then
  hits=$(grep -rlF "$MERGE_EP" .rulesync/ 2>/dev/null | wc -l || true)
  where=$(grep -rlF "$MERGE_EP" .rulesync/ 2>/dev/null | tr '\n' ' ' || true)
  [ "$hits" -eq 1 ] || fail "t11[C02 AC1]: the merge endpoint literal occurs in $hits .rulesync/ files ($where) — the merge duty is single-authored in pipeline-role-dependency (exactly 1 expected; 0 = not yet landed, >1 = a restatement)"
  echo "$where" | grep -q "pipeline-role-dependency/SKILL.md" \
    || fail "t11[C02 AC1]: the single merge-endpoint hit is outside pipeline-role-dependency/SKILL.md — the duty's home is wrong"
  ok "t11[C02 AC1]: the merge duty is single-authored in pipeline-role-dependency"
fi

# --- t15: LOW and SAFE verdicts are equivalent for the merge gate (C02 AC1) — designed red ---
# Owner directive 2026-12-20: "treat low and safe as the same for merge
# decisions" — both verdict classes qualify for approve+merge under the narrow
# amendment; anything else does not. The authored duty (pipeline-role-
# dependency, src+mirror) must carry the equivalence in one passage; the cited
# surfaces (dep-mgr src+mirror, overview) must name both verdict classes at
# the gate. Word-boundary greps: "low" inside "below" must not pass.
if want t15; then
  for f in "$DQ_SRC" "$DQ_GEN"; do
    python3 - "$f" <<'PY' || fail "t15[C02 AC1]: $f — the authored duty carries no single-sentence LOW/SAFE equivalence — designed red until dev"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
for sent in re.split(r"(?<=\.)\s+", text):
    if (re.search(r"\blow\b", sent, re.I) and re.search(r"\bsafe\b", sent, re.I)
            and re.search(r"identical|equivalent|the same|as the same", sent, re.I)):
        sys.exit(0)
sys.exit(1)
PY
  done
  for f in "$DM_SRC" "$DM_GEN" "$OV_SRC"; do
    tr '\n' ' ' <"$f" | grep -Eiq '\blow\b[^.]{0,120}\bsafe\b|\bsafe\b[^.]{0,120}\blow\b' \
      || fail "t15[C02 AC1]: $f — the cite surface names no LOW/SAFE verdict pair at the merge gate — designed red until dev"
  done
  ok "t15[C02 AC1]: LOW==SAFE verdict equivalence pinned in the authored duty + its cites"
fi

# --- t16: the Finished-move exception, cited and scoped (C02 AC3) — designed red ---
# Owner-directed exception to the boards Finished-is-human-owned law: on the
# safe path dep-coord moves ITS OWN dep card to Finished before terminating —
# the wording carries the owner-directive cite (2026-12-20), the own-card
# scoping and the human-owned default it excepts, in ONE passage of dep-coord's
# source and its twin. The exception never generalizes (D: every other card's
# Finished stays human-owned).
if want t16; then
  for f in "$DC_SRC" "$DC_GEN"; do
    check_pair "$f" "t16[C02 AC3]" "FULL" 2000 \
      'Finished' '2026-12-20' 'own card|own dep card|its own card' 'human-owned' \
      || fail "t16[C02 AC3]: $f — no single passage carries the Finished move + owner-directive cite + own-card scoping — designed red until dev"
  done
  ok "t16[C02 AC3]: the Finished-move exception pinned (src+twin): cite, own-card scoping, human-owned default"
fi

# --- t17: the NO-preload carve-out, clause-scoped (C02 AC4) — designed red -----------
# Owner directive 2026-12-20: dep-coord makes no claim-time preload_board call —
# it reads its own card (get_card_details) and works from it. The obligation is
# shared family prose, so the removal lands as a carve-out CLAUSE in the boards
# consumer paragraph (naming the dep-lane exception with the owner cite) plus
# the operative sentence in dep-coord — never a rewrite of the family default
# (the consumer law's "exactly ONCE" wording must survive on both boards
# surfaces).
if want t17; then
  for f in "$BD_SRC" "$BD_GEN"; do
    check_pair "$f" "t17[C02 AC4]" "FULL" 9000 \
      'Preload consumer at claim' 'dep-coord|dep lane|dependency lane' '2026-12-20' \
      || fail "t17[C02 AC4]: $f — the consumer paragraph carries no dep-lane carve-out clause with the owner cite — designed red until dev"
    grep -qF 'exactly ONCE' "$f" \
      || fail "t17[C02 AC4]: $f lost the consumer law's 'exactly ONCE' wording — the carve-out is a clause, never a rewrite of the family default"
  done
  for f in "$DC_SRC" "$DC_GEN"; do
    check_pair "$f" "t17[C02 AC4]" "FULL" 900 \
      'claim-time' 'preload' 'get_card_details' \
      || fail "t17[C02 AC4]: $f — no operative no-claim-time-preload sentence (reads its own card) — designed red until dev"
  done
  ok "t17[C02 AC4]: NO-preload carve-out pinned — boards clause (src+twin) + dep-coord operative sentence (src+twin), family default intact"
fi

# --- t18: dep-mgr duty refinements (C03 AC1) — designed red -------------------------
# Directive 1 (2026-12-21): the AD-297 ready-flip's verdict gate widens from
# SAFE to LOW-or-SAFE (the AD-379 verdict equivalence extended to the flip's
# own trigger; the DRAFT/shortlist scoping is NOT touched), and the changelog
# ladder carries the owner's "attempt to find the correct changelog" emphasis
# (a refinement of the missing-changelog rungs, not a new duty).
if want t18; then
  for f in "$DQ_SRC" "$DQ_GEN"; do
    check_pair "$f" "t18[C03 AC1]" "FULL" 700 \
      'WIP' 'LOW' 'SAFE' \
      || fail "t18[C03 AC1]: $f — the ready-flip trigger names no LOW-or-SAFE gate — designed red until dev"
    check_pair "$f" "t18[C03 AC1]" "FULL" 900 \
      'changelog' 'attempt to find' \
      || fail "t18[C03 AC1]: $f — the changelog ladder carries no attempt-to-find emphasis — designed red until dev"
  done
  for f in "$DM_SRC" "$DM_GEN"; do
    check_pair "$f" "t18[C03 AC1]" "FULL" 900 \
      'WIP' 'LOW' 'SAFE' \
      || fail "t18[C03 AC1]: $f — the ready-flip wording names no LOW-or-SAFE gate — designed red until dev"
  done
  ok "t18[C03 AC1]: ready-flip LOW-or-SAFE trigger + changelog attempt emphasis pinned"
fi

# --- t19: the merge-clause move, dated cite (C03 AC1) — designed red -----------------
# Reconciliation ruling: the MERGE clause moves out of dep-mgr's duty — the
# role skill's duty section goes approve-side and every amended surface cites
# 2026-12-21 and names dep-coord as the merge authority (the green pre-merge
# gate survives the move, stated on both sides — dep-coord's side rides t20).
if want t19; then
  for f in "$DQ_SRC" "$DQ_GEN"; do
    check_pair "$f" "t19[C03 AC1]" "FULL" 900 \
      '2026-12-21' 'dep-coord' 'merge' 'deploy' \
      || fail "t19[C03 AC1]: $f — the duty section carries no approve-side move citing 2026-12-21 + dep-coord + deploy — designed red until dev"
  done
  for f in "$DM_SRC" "$DM_GEN" "$OV_SRC"; do
    check_pair "$f" "t19[C03 AC1]" "FULL" 700 \
      '2026-12-21' 'dep-coord' 'merge' \
      || fail "t19[C03 AC1]: $f — the amended sentence cites no 2026-12-21 merge-authority move to dep-coord — designed red until dev"
  done
  ok "t19[C03 AC1]: merge-clause move pinned on all amendment surfaces (dated cite + dep-coord authority)"
fi

# --- t20: dep-coord's merge duty (C03 AC2) — designed red -----------------------------
# Directive 3: dep-coord merges after agent-deploy's PR-status verification
# reads good — riding dep-coord's EXISTING global-forgejo* write row (dep-coord
# carries NO curl row; a missing merge tool on the MCP surface is a finding,
# never a new grant), one attempt, and the green pre-merge gate restated on
# this side. The window must cover merge + the forge row + the verifier + the
# green gate in one passage — the frontmatter's global-forgejo row alone does
# not satisfy it (the row sits far from the duty prose).
if want t20; then
  for f in "$DC_SRC" "$DC_GEN"; do
    check_pair "$f" "t20[C03 AC2]" "FULL" 2000 \
      'merge' 'global-forgejo' 'agent-deploy' 'green' \
      || fail "t20[C03 AC2]: $f — no merge-duty passage naming the global-forgejo row + agent-deploy verification + green gate — designed red until dev"
  done
  ok "t20[C03 AC2]: dep-coord merge duty pinned (src+twin): forge row + deploy verification + green gate"
fi

# --- t21: the routing loop — rows, bullets, amended sentence (C03 AC2) — designed red --
# Directive 2 + FINDING (Q3 = (a)): three subagent allow rows land in the
# frontmatter with matching roster bullets, and the "Two rows, nothing else"
# sentence is AMENDED with the owner-directive cite — never deleted (the
# preserve-and-append discipline; "the dep lane runs no plan loop" retires
# with the same cite).
if want t21; then
  for f in "$DC_SRC" "$DC_GEN"; do
    for sub in agent-plan agent-dev agent-review; do
      grep -qE "resource: $sub" "$f" \
        || fail "t21[C03 AC2]: $f — no subagent allow row for $sub — designed red until dev (P2 pins the same five-row set)"
      grep -qE "^- \`$sub\`" "$f" \
        || fail "t21[C03 AC2]: $f — no roster bullet for $sub — designed red until dev"
    done
    check_pair "$f" "t21[C03 AC2]" "FULL" 800 \
      'Two rows, nothing else' '2026-12-21' \
      || fail "t21[C03 AC2]: $f — the 'Two rows, nothing else' sentence is not amended with the 2026-12-21 owner cite — designed red until dev"
  done
  ok "t21[C03 AC2]: routing-loop rows + bullets + amended sentence pinned (src+twin)"
fi

# --- t22: the main-sync.yaml post-merge check (C03 AC3) — designed red ----------------
# Directive 3 tail: after the merge dep-coord runs agent-deploy again to verify
# main-sync.yaml ran correctly — the landed post-merge verification section
# (role-deploy + agent-deploy description/body) gains the named extra read.
# The never-approves-or-merges sentence stands (t7 pins it; merge authority
# now sits with dep-coord, not deploy).
if want t22; then
  for f in "$DP_SRC" "$DP_GEN"; do
    check_pair "$f" "t22[C03 AC3]" "FULL" 800 \
      'main-sync.yaml' 'post-merge|after the merge|after merging' \
      || fail "t22[C03 AC3]: $f — the post-merge verification section names no main-sync.yaml check — designed red until dev"
  done
  for f in "$DA_SRC" "$DA_GEN"; do
    check_pair "$f" "t22[C03 AC3]" "FULL" 800 \
      'main-sync' 'merge' \
      || fail "t22[C03 AC3]: $f — the duty description/body names no main-sync post-merge check — designed red until dev"
  done
  ok "t22[C03 AC3]: main-sync.yaml post-merge check pinned (role-deploy + agent-deploy, src+twin)"
fi

# --- t12: zero permission-row drift (C01 AC4 + C02 AC5) — green at base, HOLD ------
# The whole card rides existing allow rows: the perms suites grade the rows,
# the A16 source count and the A25 canonical floor. A redden here means a row
# moved — that is a finding to route back, never a grant to take.
if want t12; then
  for t in tests/agent-perms/ad-379-dep-coord.sh tests/agent-perms/surface.sh; do
    [ -f "$t" ] || fail "harness: $t missing"
    timeout 900 bash "$t" >"$TMP/$(basename "$t").log" 2>&1 \
      || { tail -n 20 "$TMP/$(basename "$t").log" >&2; fail "t12[C01 AC4+C02 AC5]: $t failed — a permission row moved or a floor broke"; }
  done
  ok "t12[C01 AC4+C02 AC5]: tests/agent-perms green — zero permission-row drift"
fi

# --- t13: the dep-lane pin suites + probe grant row re-grade green (C02 AC5+AC6) — HOLD ---
# The amendment edits the pinned surfaces; the existing suites are RE-GRADED,
# never edited to fit (D8). A redden names the pin whose expectation the
# wording change touched — update it only where the pin's own AC text
# authorizes it (ad-352 t2 single-authority counts especially). The
# board-preload-probe suite rides AC5's second half: dep-coord stays in the
# probe-grant set because the carve-out changes no permission row.
if want t13; then
  for t in tests/ad-352-dep-update-note/surface.sh tests/ad-309/surface.sh \
           tests/ad-298/surface.sh tests/ad-306/surface.sh \
           tests/board-preload-probe/surface.sh \
           tests/agent-dep-mgr/ad-379-posture.sh; do
    [ -f "$t" ] || fail "harness: $t missing"
    timeout 900 bash "$t" >"$TMP/$(echo "$t" | tr '/' '_').log" 2>&1 \
      || { tail -n 20 "$TMP/$(echo "$t" | tr '/' '_').log" >&2; fail "t13[C02 AC5+AC6]: $t failed — the AD-416 wording broke a pinned token"; }
  done
  ok "t13[C02 AC5+AC6]: the dep-lane pin suites + probe grant row re-grade green"
fi

# --- t14: regen currency (C01 AC5 + C02 AC7) — green at base, HOLD ------------------
# The source edits and their mirrors must ship consistent: generate --check
# clean. Skip-with-warning when rulesync is unresolvable (ad-298 t5
# precedent); a denied/unrunnable regen is reported, never silently passed.
if want t14; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t14[C01 AC5+C02 AC7]: rulesync not resolvable here — generate --check skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t14[C01 AC5+C02 AC7]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    ok "t14[C01 AC5+C02 AC7]: rulesync generate --check clean"
  fi
fi

printf 'PASS: ad-416 dep-lane surface (%d ok)\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1
