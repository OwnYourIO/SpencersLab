#!/usr/bin/env bash
# Standalone-agent family surface suite (2026/2026-10-cf-58-feat-standalone-
# agent-merge, C04).
#
# Pins chunks/C04.md: the new standalone `dev` family (dev-local / dev-pr /
# plain dev alias) + hidden `role-dev` skill, the planner/debug/code fold-ins
# in their role skills, debug's git posture, the card's git-write matrix
# audit, and the permissions.md Standalone-agents subsection.
#
# AC trace: S1[AC1-files] S2[AC1-alias-parity] S3[AC1-block-equality]
# S4[AC2-role-dev] S5[AC3-planner/code/debug] S6[AC4-git-audit]
# S7[AC5-code/byte-unchanged/no-variants] S8[AC4+matrix-rows]
# S9[overview dev-family entry] S10[AC5-mirrors/regen] S11[cf-106 C04 code/code-pr twin].
#
# cf-106 C04 round 2 re-pin (2026-11-04, agent-test; reviewer B1): S5's role-code leg
# stopped grepping for pipeline-* TOKENS and started reading the contract — the shipped
# clause is qualified (user-handed work refused, a coordinator launch naming the chunk
# implemented under the second-implementer grant, `/pipeline-push-pr` scoped to the
# `code-pr` twin), so a token ban would have pinned the pre-C04 wording and made the
# corrected contract unsatisfiable. What is forbidden is an affirmative LOAD line
# (`pipeline-conventions`, any `pipeline-role-*`), a merge-main habit, and the stale
# claim that the git write verbs are ask-permissioned; the git posture (add/commit/
# branch allow, main-advancing denied, push ask on `code` / contract-gated allow on the
# twin, rebase-not-merge) is pinned positively. Six fabricated drifts, one per leg,
# prove the arm reddens for the right reason.
#
# Red posture: S1-S4, S6 (dev-family arms), S8, S9, S10 are red before C04
# (dev*.md and role-dev absent — every red names the missing file/contract).
# S3's pinned-copy arm reconstructs the implementer block from the ticket
# base's agent-dev.md plus the C02 Tasks' git-row lists, so C04 can land
# before C02 (wave-1 order) and still assert "same block by construction";
# the dynamic compare against agent-dev-{local,pr}.md engages once C02 lands
# and must hold forever after — re-pinned by cf-76 C02 (D7) as the DELTA-AWARE
# form: the pipeline pair may differ from the standalone trio ONLY on the git
# add/commit effects (deny vs allow), everything else stays parsed-equal. S6's no-git-write roster + S7 are HOLD checks
# (card: "verified already true, pinned by a test") — green now, and they
# fail loudly if C04 grants writes where the card forbids them.
#
# Historical operational bases of the sibling suites (arm A=081b57889,
# arm B / integrated 124fc2ae8, f11bfcb85, 916044893) stay documented there;
# this suite's base is the ticket's own: TB=$(git merge-base main HEAD), the
# pre-cf-58 tree — byte-unchanged pins and the pinned-block reconstruction
# read from it, so no base drift can soften them.
#
# board-tick-cleanup C01 RE-PIN (2026-10-29): the sanctioned SUFFIX grows the
# explicit `ls *` allow row (both variants) — S3's pinned-copy arm is red
# until the trio lands it. The dynamic giteffect arms need no edit: C01 mirrors
# the row onto agent-dev-{local,pr} at the same position, so the
# pipeline-vs-standalone lists stay equal beyond the git-effect delta by
# construction.
#
# Offline-deterministic: pure tree/parse checks + the rulesync ladder arm
# (skip-warn per c7/t14 precedent). No server, no session, no MCP.
#
# Usage:
#   bash tests/standalone-agents/surface.sh              # S1..S10
#   bash tests/standalone-agents/surface.sh S3 S6        # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

TB="${CF58_BASE:-$(git merge-base main HEAD 2>/dev/null || git rev-parse HEAD)}"
git rev-parse --verify "${TB}^{commit}" >/dev/null 2>&1 \
  || { echo "harness: ticket base '$TB' is not a commit in this repo" >&2; exit 2; }

# Q-A (owner ruling 2026-12-11) retires the plain `dev` alias source; the
# standalone dev family is the -local/-pr pair from here on. RETIRED_DEV is
RETIRED_DEV=".rulesync/subagents/dev.md .opencode/agents/dev.md"
DEV_LOCAL=".rulesync/subagents/dev-local.md"
DEV_PR=".rulesync/subagents/dev-pr.md"
DEBUG_SRC=".rulesync/subagents/debug.md"
DEV_LOCAL_GEN=".opencode/agents/dev-local.md"
DEV_PR_GEN=".opencode/agents/dev-pr.md"
RDEV_SRC=".rulesync/skills/role-dev/SKILL.md"
RDEV_GEN=".opencode/skills/role-dev/SKILL.md"
RP_SRC=".rulesync/skills/role-planner/SKILL.md";  RP_GEN=".opencode/skills/role-planner/SKILL.md"
RC_SRC=".rulesync/skills/role-code/SKILL.md";     RC_GEN=".opencode/skills/role-code/SKILL.md"
RD_SRC=".rulesync/skills/role-debug/SKILL.md";    RD_GEN=".opencode/skills/role-debug/SKILL.md"
PERM_SRC=".rulesync/skills/agents-sync/references/permissions.md"
PERM_GEN=".opencode/skills/agents-sync/references/permissions.md"
ADEV_LOCAL=".rulesync/subagents/agent-dev-local.md"
ADEV_PR=".rulesync/subagents/agent-dev-pr.md"
RULES_SRC=".rulesync/rules/overview.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/standalone-agents-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 11); do WANT["s$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^s([1-9]|1[01])$ ]] || fail "unknown check id '$a' (expected S1..S11)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared helpers -------------------------------------------------------------

cat >"$TMP/eq.py" <<'PY'
# Parsed permission-list equality (dict+order) between two agent files — the
# same comparison convention as tests/agent-perms/surface.sh (rulesync
# re-serializes the mirror; last-match-wins makes ORDER load-bearing, so
# order is part of the equality).
import re, sys, yaml
a, b = sys.argv[1], sys.argv[2]
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    assert m, f"{p}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
pa, pb = perms(a), perms(b)
if pa != pb:
    da = next((i for i, (x, y) in enumerate(zip(pa, pb)) if x != y), min(len(pa), len(pb)))
    print(f"lists differ at index {da}: {a}[{da}]={pa[da] if da < len(pa) else None} vs {b}[{da}]={pb[da] if da < len(pb) else None} (lengths {len(pa)}/{len(pb)})")
    sys.exit(1)
PY

cat >"$TMP/blockdiff.py" <<'PY'
# S3 pinned-copy arm: dev's local/pr blocks must equal the ticket base's
# agent-dev.md list (the block C02 says both variants copy verbatim, ORDER
# intact) PLUS the variant's git rows in the C02 Tasks' declared order,
# placed after the last existing git READ row (C02: "after the existing git
# reads"). Insertion offset between the reads and the MCP rows stays dev's
# layout choice; everything else is pinned — and nothing else may appear.
import re, sys, yaml
base_file, target, variant = sys.argv[1], sys.argv[2], sys.argv[3]
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    assert m, f"{p}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
def sh(res, eff): return {"action": "shell", "resource": res, "effect": eff}
# Isolation RE-PIN (2026-10-27, bug-coord-opencode-perms): every implementer
# block — standalone dev trio and pipeline agent-dev pair alike (the dynamic
# S3 arm pins the lists equal beyond the cf-76 git-effect delta) — additionally
# ends with the workspace-isolation rows: opencode worktree list + session
# move (gate ruling Q-D, 2026-12-11 dev commit 3cb4bf8c0 retired the create row
# — the kickoff mints through the git fallback). execute stays UNGRANTED deliberately (these roles have no
# deny baseline, so Code Mode falls through to the global ask — interactive
# runs approve once, unattended pipeline devs stay blocked from minting
# surfaces their coordinator owns).
ISOLATE = [{"action": "opencode_worktree_list",   "resource": "*", "effect": "allow"},
           {"action": "opencode_session_move",    "resource": "*", "effect": "allow"}]
# board-tick-cleanup C01 (user ruling "should go on all agents"): the trio's
# explicit `ls *` allow lands after the git block and before the helm rows
# (C01.md placement — mirrored on the agent-dev pair, so the giteffect
# delta-aware comparator keeps the non-git-write lists equal by construction).
# It joins SUFFIX because the pinned-copy reconstruction grows by exactly this
# row: len(c) == len(b) + len(SUFFIX) is the demand that turns the arm red
# before dev and honest after.
LS = sh("ls *", "allow")
SUFFIX = {
  "local": [sh("git add *", "allow"), sh("git commit *", "allow"), sh("git push*", "deny"), LS],
  "pr": [sh("git add *", "allow"), sh("git commit *", "allow"), sh("git push*", "allow"),
         sh("git push*main*", "deny"), sh("git push --force*", "deny"), sh("git push -f*", "deny"),
         sh("git push * --force*", "deny"), sh("git push * -f*", "deny"), LS],
}[variant] + ISOLATE
b, c = perms(base_file), perms(target)
if len(c) != len(b) + len(SUFFIX):
    print(f"{target}: {len(c)} rules, want {len(b)}+{len(SUFFIX)} (base block + the {variant} git rows, nothing else)"); sys.exit(1)
kept = []
for r in c:
    if any(r == s for s in SUFFIX) and r not in kept:
        kept.append(None)
    else:
        kept.append(r)
if [r for r in kept if r is not None] != b:
    print(f"{target}: the base block's rules or their order changed (must be copied verbatim)"); sys.exit(1)
idx = [i for i, r in enumerate(c) if r in SUFFIX and c.index(r) == i]
if len(idx) != len(SUFFIX):
    print(f"{target}: a {variant} git row is missing or duplicated"); sys.exit(1)
if idx != sorted(idx):
    print(f"{target}: git rows out of declared order at {idx}"); sys.exit(1)
last_read = max(i for i, r in enumerate(c) if r in b and r.get("action") == "shell" and str(r.get("resource", "")).startswith("git "))
if min(idx) <= last_read:
    print(f"{target}: git write rows must sit AFTER the existing git reads (read at {last_read}, first write at {min(idx)})"); sys.exit(1)
PY

cat >"$TMP/giteffect.py" <<'PY'
# cf-76 C02 sanctioned-delta comparator: pipeline agent-dev-{local,pr} vs
# standalone dev-{local,pr}. The two permission lists must be IDENTICAL
# (dict + order) except on the `git add *` / `git commit *` shell rows,
# where the pipeline variant carries DENY (the coordinator is the sole
# committer, D7) and the standalone keeps ALLOW (user-supervised, no
# coordinator exists to take the commit). argv: agent-file standalone-file
# variant. Any other divergence — an order shift, a lost isolation row, a
# re-equalized git effect — exits 1 with the reason.
# cf-140 C05 RE-PIN (agent-side delta, C16 round): the sanctioned delta SET
# is now {git add/commit effects, the .rulesync/subagents/** grant row}. The
# grant (A24-pinned: exactly one, per dev source, load-bearing position)
# exists ONLY on the pipeline pair — named explicitly here, positional and
# one-directional, so this stays a documented exception, not a loosened
# check: a grant on the standalone, a moved/duplicated/missing grant, or any
# other row drift still exits 1.
import re, sys, yaml

def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    assert m, f"{p}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []

agent, standalone, variant = sys.argv[1:4]
GIT_WRITE = ("git add *", "git commit *")

def split(p):
    rows = perms(p)
    git = [r for r in rows if r.get("action") == "shell" and r.get("resource") in GIT_WRITE]
    rest = [r for r in rows if not (r.get("action") == "shell" and r.get("resource") in GIT_WRITE)]
    return rows, git, rest

a_rows, a_git, a_rest = split(agent)
s_rows, s_git, s_rest = split(standalone)
# cf-178 ruling 9 (2026-12-06, after the 2026-12-04 ruling for agent-dev-pr)
# supersedes cf-76 D7 on the -pr lane: the -pr implementer stages and commits
# its own chunk work, so its pair is ALLOW. The -local twin keeps deny — its
# coordinator is still the sole committer — and the standalone family is
# unchanged by both rulings.
want = {
    "local": {"git add *": "deny", "git commit *": "deny"},
    "pr": {"git add *": "allow", "git commit *": "allow"},
}[variant]
for r in a_git:
    if r["effect"] != want[r["resource"]]:
        print(f"{agent}: {r['resource']} effect {r['effect']}, want {want[r['resource']]} (cf-76 C02: pipeline implementers never commit)"); sys.exit(1)
for r in s_git:
    if r["effect"] != "allow":
        print(f"{standalone}: {r['resource']} effect {r['effect']}, want allow (the standalone dev family is UNCHANGED by cf-76 — D7 scope)"); sys.exit(1)
if len(a_git) != 2 or len(s_git) != 2:
    print(f"{agent}: {len(a_git)} / {standalone}: {len(s_git)} git-write rows, want the add+commit pair each"); sys.exit(1)
GRANT = {"action": "edit", "resource": ".rulesync/subagents/**", "effect": "allow"}
SKILL_ALLOW = {"action": "edit", "resource": ".rulesync/skills/**", "effect": "allow"}
AGENTS_DENY = {"action": "edit", "resource": "AGENTS.md", "effect": "deny"}
ga = [i for i, r in enumerate(a_rest) if r == GRANT]
gs = [i for i, r in enumerate(s_rest) if r == GRANT]
if len(gs) != 0:
    print(f"{standalone}: carries the .rulesync/subagents/** grant — the drain grants ONLY the pipeline implementers (cf-140 C05); the standalone trio never earns the subagent-source write"); sys.exit(1)
if len(ga) == 0:
    print(f"{agent}: missing the .rulesync/subagents/** grant row — S3 pins the sanctioned delta SET (git effects + this named grant), not a drifting target; A24 pins its uniqueness, here presence+position"); sys.exit(1)
if len(ga) > 1:
    print(f"{agent}: {len(ga)} subagents-grant rows, want exactly one (A24)"); sys.exit(1)
gi = ga[0]
if not (gi > 0 and a_rest[gi - 1] == SKILL_ALLOW and gi + 1 < len(a_rest) and a_rest[gi + 1] == AGENTS_DENY):
    print(f"{agent}: the subagents grant must sit between the .rulesync/skills/** allow and the AGENTS.md deny — the position last-match-wins makes load-bearing (A24's contract, mirrored)"); sys.exit(1)
# cf-178 ruling 10 / OQ-22: the two rows that make the EXISTING git credential
# reachable are sanctioned on push-capable files ONLY. Sanctioned the same way
# the grant above is — named exactly, counted, one-directional — so this stays a
# documented exception rather than a loosened comparison: a widened `curl *`, a
# second host, a duplicated row, or either row appearing on the standalone or on
# a -local variant still exits 1.
HTTP_ROW = {"action": "shell",
            "resource": "curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*",
            "effect": "allow"}
CRED_ROW = {"action": "shell", "resource": "git credential fill*", "effect": "allow"}
PR_ONLY = [HTTP_ROW, CRED_ROW]
if variant == "pr":
    for row in PR_ONLY:
        n = sum(1 for r in a_rest if r == row)
        if n != 1:
            print(f"{agent}: carries {n} copies of the sanctioned -pr row {row['resource']!r}, want exactly one"); sys.exit(1)
        if any(r == row for r in s_rest):
            print(f"{standalone}: carries the -pr-only row {row['resource']!r} — ruling 10 grants API reachability to push-capable files, never the standalone family"); sys.exit(1)
    a_rest = [r for r in a_rest if r not in PR_ONLY]
else:
    for row in PR_ONLY:
        if any(r == row for r in a_rest) or any(r == row for r in s_rest):
            print(f"{agent}: a -local file carries {row['resource']!r} — the -local lane never pushes and holds no HTTP grant (AC4)"); sys.exit(1)
a_rest = a_rest[:gi] + a_rest[gi + 1:]
if a_rest != s_rest:
    i = next((i for i, (x, y) in enumerate(zip(a_rest, s_rest)) if x != y), min(len(a_rest), len(s_rest)))
    print(f"non-git-write blocks differ at index {i}: agent {a_rest[i] if i < len(a_rest) else None} vs standalone {s_rest[i] if i < len(s_rest) else None} (lengths {len(a_rest)}/{len(s_rest)}) — only the add/commit effects and the named subagents grant may diverge"); sys.exit(1)
PY

cat >"$TMP/policy.py" <<'PY'
# Last-match-wins simulation per the agents-sync permissions.md audit habit:
# fnmatch every rule for the action, keep the LAST matching effect. Asserts
# the effective verdict for concrete commands — the mechanism behind the
# plan's "hand-derive per the permissions.md audit habit" acceptance wording.
import fnmatch, re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
assert m, f"{path}: no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
def effective(action, resource):
    verdict = None  # unmatched stays None — a deny pin must come from a RULE, not silence
    for p in perms:
        if p.get("action") != action and not fnmatch.fnmatch(action, str(p.get("action", ""))):
            continue
        if fnmatch.fnmatch(str(resource), str(p.get("resource", "*"))):
            verdict = p.get("effect", "deny")
    return verdict
bad = []
for spec in sys.argv[2:]:
    action, resource, wantg = spec.split("|")
    got = effective(action, resource)
    if wantg == "allow" and got != "allow":
        bad.append(f"{action} '{resource}': want allow, effective {got}")
    if wantg == "deny" and got != "deny":
        bad.append(f"{action} '{resource}': want an EXPLICIT deny, effective {got}")
    # ask-effect means "cannot run unattended": an explicit ask, an explicit
    # deny, or no rule at all (client default prompts) all satisfy it.
    if wantg == "ask" and got not in ("ask", "deny", None):
        bad.append(f"{action} '{resource}': want ask-or-deny (blocked unattended), effective {got}")
if bad:
    print("; ".join(bad)); sys.exit(1)
PY

cat >"$TMP/pairsync.py" <<'PY'
# Source<->generated honesty (coord-inwork convention): bodies equal modulo
# frontmatter/blank space; meaningful frontmatter fields equal once parsed.
import re, sys, yaml
src, gen, kind = sys.argv[1], sys.argv[2], sys.argv[3]

def parts(path):
    text = open(path).read()
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
    assert m, f"{path}: no parsable frontmatter"
    return yaml.safe_load(m.group(1)), m.group(2).strip("\n") + "\n"

f1, b1 = parts(src); f2, b2 = parts(gen)
if kind == "skill":
    n = lambda f: {k: f.get(k) for k in ("name", "description", "metadata", "disable-model-invocation")}
else:
    def n(f):
        oc = f.get("opencode") or {}
        return {"name": f.get("name"), "description": f.get("description"),
                "mode": oc.get("mode", f.get("mode")), "color": oc.get("color", f.get("color")),
                "permissions": oc.get("permissions", f.get("permissions"))}
if b1 != b2:
    print("body drift between source and generated mirror"); sys.exit(1)
if n(f1) != n(f2):
    print("frontmatter drift between source and generated mirror"); sys.exit(1)
PY

cat >"$TMP/win.py" <<'PY'
# Co-location window (rulesync-surface.sh convention): needles must read as
# one passage, not as scattered file-wide hits.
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

cat >"$TMP/section.py" <<'PY'
# Section-scoped needles (sectgrep's section mode, same convention): every
# line from the heading matching the anchor to EOF, then require the needles
# inside it — a row/section elsewhere in the file does not count.
import re, sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, anchor = argv[0], argv[1]
needles = argv[2:]
text = open(path).read()
m = re.search(r"(?ms)^#+[^\n]*" + re.escape(anchor) + r"[^\n]*\n.*", text)
if not m:
    print(f"{path}: no section '{anchor}'"); sys.exit(1)
hay = m.group(0).lower() if ci else m.group(0)
for n in needles:
    nn = n.lower() if ci else n
    if nn not in hay:
        print(f"{path}: '{n}' missing from the '{anchor}' section"); sys.exit(1)
PY

# --- S1: the dev family + role-dev sources and mirrors exist --------------------
if want s1; then
  for f in "$DEV_LOCAL" "$DEV_PR" "$DEV_LOCAL_GEN" "$DEV_PR_GEN" "$RDEV_SRC" "$RDEV_GEN"; do
    [ -f "$f" ] || fail "S1[AC1]: $f is missing (the standalone dev family is two sources + two mirrors + the role-dev skill pair since the Q-A alias retirement)"
  done
  ok "S1[AC1]: dev-local/dev-pr sources and generated mirrors + role-dev pair all exist (plain dev retired by Q-A)"
fi

# --- S2: the plain `dev` alias is retired (owner ruling Q-A, 2026-12-11) --------
# The alias-parity arms (parsed equality, the "commit-only alias of dev-local"
# tag, the no-push-wiring check) retire with the file they read: Q-A deletes
# dev.md and every address moves to dev-local. The leg keeps its id and inverts
# to the ABSENCE contract, so it is honest in both eras — while the file is
# still on disk it reports the pending deletion instead of pretending, and once
# it is gone it proves the deletion plus the surviving canonical pair.
if want s2; then
  if [ -e "$RETIRED_DEV" ] || [ -e "${RETIRED_DEV##* }" ]; then
    skip "S2[Q-A]: the plain dev alias files still exist ($RETIRED_DEV) — the deletion is the coordinator's rm in this chunk; the parity arms this leg used to run are retired with them"
    ok "S2[AC1]: dev-alias parity retired under Q-A; dev-local/dev-pr stand as the canonical pair (pending the deletion)"
  else
    for f in $RETIRED_DEV; do
      [ -e "$f" ] && fail "S2[Q-A]: $f survived the alias retirement — Q-A deletes the plain dev alias from the source tree AND its generated mirror"
    done
    for f in "$DEV_LOCAL" "$DEV_PR"; do
      [ -f "$f" ] || fail "S2[Q-A]: $f is gone — the retirement deletes the alias, never a variant"
    done
    stale=$(grep -rlnE '(subagents|agents)/dev\.md' .rulesync .opencode 2>/dev/null || true)
    [ -z "$stale" ] || fail "S2[Q-A]: an authored surface still paths the retired alias: $stale"
    ok "S2[AC1/Q-A]: dev alias absent from source and mirror, dev-local/dev-pr intact, no surface still paths dev.md"
  fi
fi

# --- S3: block equality — pinned reconstruction now, dynamic agent-dev pair after C02 --
if want s3; then
  [ -f "$DEV_LOCAL" ] && [ -f "$DEV_PR" ] || fail "S3[AC1]: dev-local/dev-pr missing (red before C04)"
  if git cat-file -e "${TB}:.rulesync/subagents/agent-dev.md" 2>/dev/null; then
    git show "$TB:.rulesync/subagents/agent-dev.md" >"$TMP/base-agent-dev.md"
    python3 "$TMP/blockdiff.py" "$TMP/base-agent-dev.md" "$DEV_LOCAL" local \
      || fail "S3[AC1]: dev-local's block is not the ticket-base implementer list + [add allow, commit allow, push deny, ls allow] + [worktree create/list, session move] after the git reads — C04 copies the C02 agent-dev-local block verbatim, the 2026-10-27 isolation landing appended its sanctioned rows, board-tick-cleanup C01 the ls allow"
    python3 "$TMP/blockdiff.py" "$TMP/base-agent-dev.md" "$DEV_PR" pr \
      || fail "S3[AC1]: dev-pr's block is not the ticket-base implementer list + [add allow, commit allow, push allow, main/force deny x5, ls allow] + [worktree create/list, session move] after the git reads, in order"
    pinned_note="pinned-copy arm run vs ticket base"
  else
    [ -f "$ADEV_LOCAL" ] || fail "S3[AC1]: neither the ticket-base agent-dev.md nor agent-dev-local.md is readable — the pinned contract cannot be verified"
    pinned_note="agent-dev.md gone at base (post-landing) — dynamic arm only"
  fi
  if [ -f "$ADEV_LOCAL" ]; then
    # cf-76 C02 re-pin (D7): the pipeline implementers' block now DELIBERATELY
    # differs from the standalone trio on exactly the git add/commit effects
    # (deny vs allow — the coordinator owns commits; standalone dev commits
    # its own work). Everything else must still agree, list order included;
    # a silent re-equalization would undo C02, an unlisted drift would hide.
    python3 "$TMP/giteffect.py" "$ADEV_LOCAL" "$DEV_LOCAL" local \
      || fail "S3[AC1 cf-178 rulings 9 + 10]: dev-local vs agent-dev-local drifted beyond the sanctioned delta set (git add/commit effects + the named subagents grant; NO credential row may appear on a -local file — see giteffect.py)"
    python3 "$TMP/giteffect.py" "$ADEV_PR" "$DEV_PR" pr \
      || fail "S3[AC1 cf-178 rulings 9 + 10]: dev-pr vs agent-dev-pr drifted beyond the sanctioned delta set (git add/commit effects, the named subagents grant, and the two -pr-only credential rows — see giteffect.py)"
    pinned_note="$pinned_note; dynamic agent-dev pair compare ENGAGED (sanctioned delta set: git effects (ruling 9 splits -local/-pr) + cf-140 C05 named grant + the two -pr-only credential rows)"
  else
    pinned_note="$pinned_note; agent-dev pair absent (C04 before C02)"
  fi
  # MUST-load order: /executing-plans then /role-dev (+ /pipeline-push-pr after /role-dev on dev-pr)
  python3 "$TMP/win.py" "$DEV_LOCAL" 200 '/executing-plans' '/role-dev' \
    || fail "S3[AC1]: dev-local MUST-load order is not /executing-plans then /role-dev (C04 Tasks)"
  python3 "$TMP/win.py" "$DEV_PR" 300 '/role-dev' '/pipeline-push-pr' \
    || fail "S3[AC1]: dev-pr does not add /pipeline-push-pr after /role-dev in its MUST-load list"
  grep -qE '^[[:space:]]*/pipeline-push-pr[[:space:]]*$' "$DEV_LOCAL" \
    && fail "S3[AC1]: dev-local references /pipeline-push-pr — the -local variant must never load the push skill"
  ok "S3[AC1]: dev family permission blocks match the pinned implementer contract ($pinned_note); MUST-load order pinned"
fi

# --- S4: role-dev hidden-contract skill (AC2) ------------------------------------
if want s4; then
  for f in "$RDEV_SRC" "$RDEV_GEN"; do
    [ -f "$f" ] || fail "S4[AC2]: $f missing (red before C04)"
    python3 "$TMP/win.py" --ci "$f" 600 'one-session' 'deliverable' \
      || fail "S4[AC2]: $f lacks the one-session-sized implementer framing (deliverable is the edit; scope tripwire to the pipeline)"
    python3 "$TMP/win.py" --ci "$f" 600 'variants' 'dev-pr' 'pipeline-push-pr' \
      || fail "S4[AC2]: $f has no Variants section routing dev-pr's push strictly through pipeline-push-pr"
    python3 "$TMP/win.py" --ci "$f" 500 'ticket folder' 'pipeline-conventions' 'pipeline-role-dev' \
      || fail "S4[AC2]: $f lacks the pipeline-support clause naming BOTH /pipeline-conventions and /pipeline-role-dev for a handed ticket folder"
    python3 "$TMP/win.py" --ci "$f" 300 'comment-slop' 'aislop-gate' \
      || fail "S4[AC2]: $f lacks the quality-gate paragraph (one contract voice with pipeline-role-dev)"
    python3 "$TMP/win.py" --ci "$f" 600 'never push' 'main' 'AGENTS.md' \
      || fail "S4[AC2]: $f lacks the git-safety never-push/never-merge-main rule with the AGENTS.md Hard-rules citation"
    python3 "$TMP/win.py" --ci "$f" 400 'readonly' 'admin' 2>/dev/null \
      || python3 "$TMP/win.py" --ci "$f" 400 'read-only' 'ask' \
      || fail "S4[AC2]: $f lacks the MCP privilege rule (readonly free, admin asks)"
    python3 "$TMP/win.py" --ci "$f" 500 'RESULT' 'deviations' \
      || fail "S4[AC2]: $f lacks the RESULT-shaped final report (files changed / commands run / deviations / open questions)"
    python3 "$TMP/win.py" --ci "$f" 300 'pre-completion' 'validations' \
      || fail "S4[AC2]: $f lacks the pre-completion checklist"
  done
  python3 - "$RDEV_SRC" <<'PY' || fail "S4[AC2]: role-dev frontmatter is not the hidden-contract shape"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
assert m, "no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
assert fm.get("name") == "role-dev", fm.get("name")
assert fm.get("disable-model-invocation") is True
assert (fm.get("metadata") or {}).get("opencode/autoinvoke") == "false"
assert fm.get("targets") == ["*"], fm.get("targets")
assert "never auto-selected." in str(fm.get("description") or "")
PY
  ok "S4[AC2]: role-dev carries the sections (What you are / Variants / pipeline-support clause / quality gate / git safety / MCP rule / RESULT report / pre-completion) and the hidden frontmatter shape"
fi

# --- S5: role-planner / role-code / role-debug folds (AC3) ------------------------
if want s5; then
  for f in "$RP_SRC" "$RP_GEN"; do
    [ -f "$f" ] || fail "S5[AC3]: $f missing"
    grep -qF '## Commands' "$f" \
      || fail "S5[AC3]: $f has no literal '## Commands' plan-section (the mandatory validation-commands section folded out of free-text Verification — red before C04)"
    python3 "$TMP/win.py" --ci "$f" 400 'commands' 'mandatory' \
      || fail "S5[AC3]: $f's ## Commands is not stated as mandatory in its own passage"
    python3 "$TMP/win.py" --ci "$f" 500 'pipeline' 'recommend' \
      || fail "S5[AC3]: $f lacks the pipeline-handoff rule (multi-session / cross-subsystem / new-interface work → recommend the agent-* pipeline)"
  done
  # cf-106 C04 round 2 (reviewer B1's test half): the no-pipeline clause is now
  # QUALIFIED — it scopes the posture to user-handed work and names the coordinator's
  # second-implementer grant — so the old "no pipeline-conventions token anywhere"
  # needle made the correct contract unsatisfiable. What must stay forbidden is
  # role-code INSTRUCTING a load of the pipeline machinery; everything else is pinned
  # positively, over source and mirror, with fabricated mutants that each have to
  # redden for the named leg.
  cat >"$TMP/contract.py" <<'PY'
"""Load-directive and merge-habit probes over a role skill.

A mention is a prohibition when its own clause carries a negation; only an
affirmative directive (a load line, a merge-main habit) breaches the contract.
"""
import re
import sys

NEG = ("never", "not ", "no ", "none", "avoid", "without", "forbid", "denied", "deny")
BREAK = re.compile(r"[.;:!?]")
# Markdown wraps, so a line break is a clause boundary only where one starts a new
# list item or heading — otherwise a prohibition split across wrapped lines reads as a
# directive.
NEW_BLOCK = re.compile(r"^\s*([-*#>|]|\d+\.)")


def clause(text, start):
    i = start
    while i > 0 and i > start - 300:
        if BREAK.search(text[i - 1]) or (text[i - 1] == "\n" and NEW_BLOCK.match(text[i:])):
            break
        i -= 1
    return text[i:start]


def sentence(text, lo, hi):
    a = max(text.rfind(".", 0, lo) + 1, text.rfind("\n", 0, lo) + 1)
    b = text.find(".", hi)
    return text[a:hi if b < 0 else b + 1]


def hits_load(text):
    hits = []
    for m in re.finditer(r"`?(?:pipeline-conventions|pipeline-role-[a-z-]*)`?", text):
        if not any(n in clause(text, m.start()) for n in NEG):
            hits.append(f"affirmative mention of {m.group(0).strip('`')} — "
                        + text[max(0, m.start() - 50):m.end() + 10].replace("\n", " ").strip())
    for m in re.finditer(r"\b(?:MUST[- ]load|must load|loads|load)\b[^.\n]{0,40}?pipeline-[a-z*][a-z*-]*", text, re.I):
        if not any(n in clause(text, m.start()) for n in NEG):
            hits.append("affirmative load line — " + m.group(0).replace("\n", " ").strip())
    return hits


def hits_merge(text):
    hits = []
    for m in re.finditer(r"merg\w*[^.\n]{0,40}?\bmain\b[^.\n]{0,25}?into", text, re.I):
        if not any(n in sentence(text, m.start(), m.end()) for n in NEG):
            hits.append("merge-main habit — " + " ".join(sentence(text, m.start(), m.end()).split())[:90])
    return hits


def hits_askclaim(text):
    hits = []
    for m in re.finditer(r"permissioned as `?ask`?", text):
        win = text[max(0, m.start() - 300):m.end() + 40]
        if re.search(r"git (add|commit|checkout|switch|branch)", win) \
                and not any(n in clause(text, m.start()) for n in NEG):
            hits.append("stale ask-posture claim — " + " ".join(win.replace("`", "").split())[-110:])
    return hits


def hits_pushscope(text):
    hits = []
    for m in re.finditer(r"`?/pipeline-push-pr`?", text):
        win = text[max(0, m.start() - 120):m.end() + 120]
        if re.search(r"\bon the `?code`?(?!-pr)\b", win) or re.search(r"\bfor the `?code`?(?!-pr)\b", win):
            hits.append("push authority bound to the plain code variant — "
                        + " ".join(win.replace("`", "").split())[:110])
    return hits


mode, path = sys.argv[1], sys.argv[2]
body = open(path, encoding="utf-8").read()
probes = {"load": hits_load, "merge": hits_merge, "pushscope": hits_pushscope,
          "askclaim": hits_askclaim}
for h in probes[mode](body):
    print(h)
sys.exit(1)
PY
  role_code_legs() {
    local f=$1 out="" why
    grep -qF 'No pipeline context:' "$f" \
      || out+="LEG opener: no verbatim 'No pipeline context:' clause"$'\n'
    python3 "$TMP/win.py" --ci "$f" 500 'ticket folder' 'by a user' 'stop' 'dev' >/dev/null 2>&1 \
      || out+="LEG user-handed-redirect: the ticket-folder/chunk-id refusal is not scoped to a request handed by a user and does not hand it to the dev family"$'\n'
    python3 "$TMP/win.py" --ci "$f" 700 'coordinator' 'second implementer' 'implement' >/dev/null 2>&1 \
      || out+="LEG coordinator-exception: no clause making a coordinator launch that names the chunk the sanctioned second-implementer work"$'\n'
    python3 "$TMP/win.py" --ci "$f" 400 'never' 'pipeline-role-' >/dev/null 2>&1 \
      || out+="LEG machinery-prohibition: role-code no longer forbids itself a pipeline-role-* contract"$'\n'
    python3 "$TMP/win.py" --ci "$f" 260 'pipeline-push-pr' 'code-pr' >/dev/null 2>&1 \
      || out+="LEG push-authority-pin: the /pipeline-push-pr exception is not named next to the code-pr twin"$'\n'
    why=$(python3 "$TMP/contract.py" askclaim "$f" | head -1)
    [ -z "$why" ] || out+="LEG git-posture-ask-claim: $why"$'\n'
    why=$(python3 "$TMP/contract.py" pushscope "$f" | head -1)
    [ -z "$why" ] || out+="LEG push-authority-scope: $why"$'\n'
    python3 "$TMP/win.py" --ci "$f" 400 'git add' 'allow' >/dev/null 2>&1 \
      || out+="LEG git-posture-allows: staging/committing/branching is not stated as allow (the shipped rows)"$'\n'
    python3 "$TMP/win.py" --ci "$f" 600 'main-advancing' 'denied' >/dev/null 2>&1 \
      || out+="LEG git-posture-floor: the main-advancing forms are not stated as denied outright"$'\n'
    python3 "$TMP/win.py" --ci "$f" 800 'git push' 'ask' 'pipeline-push-pr' >/dev/null 2>&1 \
      || out+="LEG git-posture-push: the twins' push split (ask on code, contract-gated allow on code-pr) is not stated"$'\n'
    python3 "$TMP/win.py" --ci "$f" 500 'rebasing' 'git merge' >/dev/null 2>&1 \
      || out+="LEG git-posture-pickup: pickups are not stated as rebase-onto-main with git merge denied (never merge main into the branch)"$'\n'
    why=$(python3 "$TMP/contract.py" load "$f" | head -1)
    [ -z "$why" ] || out+="LEG load-prohibition: $why"$'\n'
    why=$(python3 "$TMP/contract.py" merge "$f" | head -1)
    [ -z "$why" ] || out+="LEG merge-prohibition: $why"$'\n'
    printf '%s' "$out"
  }
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "S5[AC3]: $f missing"
    reasons=$(role_code_legs "$f")
    [ -z "$reasons" ] \
      || fail "S5[AC3]: $f does not carry the qualified no-pipeline clause and the shipped git posture — $(printf '%s' "$reasons" | tr '\n' '|')"
  done
  for ctl in unconditional-never drop-exception merge-main code-loads-pushpr affirmative-load stale-ask-posture; do
    python3 - "$RC_SRC" "$TMP/rc-$ctl.md" "$ctl" <<'PY'
import re, sys
src, dst, ctl = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(src, encoding="utf-8").read()
if ctl == "unconditional-never":
    old = re.sub(r"- No pipeline context:.*?\n\n## Method",
                 "- No pipeline context: you never load `pipeline-*` skills. Handed a pipeline ticket\n"
                 "  folder (`.agents/plans/<yyyy>/<yyyy-mm>-<type>-<slug>/`) or a chunk id, stop and say\n"
                 "  the work belongs to the `dev` agent or the `agent-*` pipeline — do not implement it.\n\n## Method",
                 text, flags=re.S)
elif ctl == "drop-exception":
    old = re.sub(r"The one qualified exception.*?second implementer\.", "", text, flags=re.S)
elif ctl == "merge-main":
    old = text.replace("Commit to your\nown branch/worktree,",
                       "Pick up updates by merging `main` into your branch.\nCommit to your\nown branch/worktree,")
elif ctl == "code-loads-pushpr":
    old = text.replace("`/pipeline-push-pr` on the `code-pr` twin", "`/pipeline-push-pr` on the `code` variant")
elif ctl == "affirmative-load":
    old = text.replace("## Method", "- MUST-load: `pipeline-conventions` for any ticket work.\n\n## Method")
elif ctl == "stale-ask-posture":
    old = text.replace("## Method",
                       "**Branch handling is yours; `main` is not.** `git checkout`, `git switch`,\n"
                       "`git commit`, and `git push` are permissioned as `ask` in your permission rules.\n\n"
                       "## Method")
else:
    raise SystemExit(2)
if old == text:
    print(f"no '{ctl}' anchor in {src}")
    raise SystemExit(2)
open(dst, "w", encoding="utf-8").write(old)
PY
    [ $? -eq 0 ] || fail "S5[C04 control]: could not fabricate the '$ctl' role-code mutant (fixture fault — the wording the control edits moved)"
    case "$ctl" in
      unconditional-never|drop-exception) want="coordinator-exception" ;;
      merge-main) want="merge-prohibition" ;;
      code-loads-pushpr) want="push-authority-scope" ;;
      affirmative-load) want="load-prohibition" ;;
      stale-ask-posture) want="git-posture-ask-claim" ;;
    esac
    reasons=$(role_code_legs "$TMP/rc-$ctl.md")
    [ -n "$reasons" ] \
      || fail "S5[C04 control]: the '$ctl' mutant passed every role-code leg — the arm cannot detect that drift"
    case "$reasons" in
      *"$want"*) ;;
      *) fail "S5[C04 control]: the '$ctl' mutant reddened for the wrong reason ($reasons) — the $want leg must fire" ;;
    esac
  done
  ok "S5[C04 control]: all six fabricated role-code drifts redden for their named leg — the unconditional never-load wording, the dropped coordinator exception, a merge-main habit, the push skill scoped to code instead of the twin, an affirmative pipeline-conventions load line, and the stale claim that the git write verbs are ask-permissioned"
  for f in "$RD_SRC" "$RD_GEN"; do
    [ -f "$f" ] || fail "S5[AC3]: $f missing"
    for title in 'Method' 'Repo validation discipline' 'Quality gate' 'Git hygiene' 'Scope tripwire' 'Reporting'; do
      grep -qiE "^#{1,6}[[:space:]].*${title}" "$f" \
        || fail "S5[AC3]: $f has no '${title}' section — role-debug is a FULL rewrite with the six agent-* guidance sections (Q8), not a patch"
    done
    if grep -qF 'Guidelines:' "$f"; then
      fail "S5[AC3]: $f still carries the old 'Guidelines:' bullet form — the rewrite replaces it (no residue except preserved semantics)"
    fi
    python3 "$TMP/win.py" --ci "$f" 900 '5-7' '1-2' 'confirm' 'minimal' \
      || fail "S5[AC3]: $f's Method section does not carry the preserved core (enumerate 5-7, distill 1-2, confirm the diagnosis, minimal fix) in one passage"
    python3 "$TMP/win.py" --ci "$f" 300 'comment-slop' 'aislop-gate' \
      || fail "S5[AC3]: $f lacks the shared quality-gate paragraph (same contract voice as role-dev)"
    python3 "$TMP/win.py" --ci "$f" 500 'never push' 'force' \
      || fail "S5[AC3]: $f's Git hygiene lacks the never-push/never-force posture"
    python3 "$TMP/win.py" --ci "$f" 400 'accidental' 'stop' \
      || fail "S5[AC3]: $f lacks the accidental-push rule (stop and tell the user — no self-remediation)"
    python3 "$TMP/win.py" --ci "$f" 400 'planner' 'pipeline' \
      || fail "S5[AC3]: $f's scope tripwire does not hand off to planner/pipeline when the fix grows"
    python3 "$TMP/win.py" --ci "$f" 300 'RESULT' 'diagnosis' \
      || fail "S5[AC3]: $f lacks the RESULT-shaped reporting section naming the diagnosis"
  done
  # debug.md subagent: explicit push DENY appended, add/commit stay at the ask baseline
  [ -f "$DEBUG_SRC" ] || fail "S5[AC3]: $DEBUG_SRC missing"
  grep -qF 'git push*' "$DEBUG_SRC" \
    || fail "S5[AC3]: $DEBUG_SRC has no explicit 'git push*' deny row (C04 appends it — a drifted debug fails loudly instead of asking)"
  python3 "$TMP/policy.py" "$DEBUG_SRC" \
    'shell|git push origin feature-x|deny' \
    'shell|git add foo|ask' 'shell|git commit -m x|ask' \
    || fail "S5[AC3]: debug's effective git policy is not [push deny, add/commit at ask baseline] — interactive agent, push never"
  ok "S5[AC3]: planner mandatory ## Commands + handoff rule; code's qualified no-pipeline clause (user-handed redirect, the coordinator's second-implementer exception, the twin-scoped push authority, the shipped git posture) with no load directive and no merge-main habit; debug full rewrite (six sections, old form gone) + push deny + ask-baseline add/commit"
fi

# --- S6: the card's git-write matrix audit (AC4) ----------------------------------
if want s6; then
  for f in .rulesync/subagents/planner.md .rulesync/subagents/ask.md .rulesync/subagents/review.md \
           .rulesync/subagents/agent-plan.md .rulesync/subagents/agent-research.md .rulesync/subagents/agent-review.md; do
    [ -f "$f" ] || fail "S6[AC4]: $f missing (the no-git-write roster names it)"
    writes=$(python3 - "$f" <<'PY'
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
bad = [p for p in perms if p.get("action") == "shell" and p.get("effect") == "allow"
       and re.search(r"git (add|commit|push)", str(p.get("resource", "")))]
print("; ".join(str(b) for b in bad))
PY
)
    [ -z "$writes" ] || fail "S6[AC4]: $f carries an allow git-write row ($writes) — planner/ask/review/agent-plan/agent-research/agent-review keep read-only git (card requirement)"
  done
  for f in "$DEV_LOCAL"; do
    python3 "$TMP/policy.py" "$f" \
      'shell|git status --porcelain|allow' 'shell|git commit -am x|allow' 'shell|git push origin feature-x|deny' 'shell|git push origin main|deny' \
      || fail "S6[AC4]: $f's effective git policy is not [reads+commit allow, push deny] (red before C04 — file may be absent)"
  done
  python3 "$TMP/policy.py" "$DEV_PR" \
    'shell|git commit -am x|allow' \
    'shell|git push origin feature-x|allow' \
    'shell|git push origin main|deny' \
    'shell|git push HEAD:main|deny' \
    'shell|git push feature:main|deny' \
    'shell|git push --force origin feature-x|deny' \
    'shell|git push -f origin feature-x|deny' \
    'shell|git push origin feature-x --force|deny' \
    || fail "S6[AC4]: dev-pr is not the sole standalone push-allow shape — feature push allow with trailing main/force denies (red before C04)"
  python3 "$TMP/policy.py" "$DEV_LOCAL" \
    'shell|git merge main|ask' 'shell|git merge other-branch|ask' \
    || fail "S6[AC4]: dev-family git merge is not ask-effect (merging is human/coord territory)"
  ok "S6[AC4]: git-write audit — no-write roster clean; dev-local commit-allow push-deny; dev-pr push-allow with main/force denies; merge at ask"
fi

# --- S7: code.md pipeline-clean, the sanctioned variant set, byte-freeze ------
if want s7; then
  grep -qE '^[[:space:]]*/pipeline' .rulesync/subagents/code.md \
    && fail "S7[AC5]: code.md MUST-loads a pipeline-* skill — the standalone code agent runs WITHOUT pipeline context"
  # cf-106 C04 re-pin: the cf-58 card's "NO variants for code" is lifted for
  # exactly ONE name. The owner's ruling gives the family a -pr twin on the dev
  # / dev-pr precedent, so the sanctioned set is {code-pr.md}; any other variant
  # is the drift the original card forbade and C04 did not lift.
  variants=$(ls .rulesync/subagents/code-*.md 2>/dev/null || true)
  [ "$variants" = ".rulesync/subagents/code-pr.md" ] \
    || fail "S7[AC5 + cf-106 C04 AC3]: code variants are [$variants] — want exactly .rulesync/subagents/code-pr.md (red before C04 creates the twin; a code-local/code-deploy variant would re-break the cf-58 no-variants rule)"
  # code.md left the byte-freeze with the isolation landing (2026-10-29,
  # bug-coord-opencode-perms): its sanctioned delta is the three opencode_*
  # workspace-isolation rows, pinned present below; the pipeline-MUST-load
  # and no-variants pins above stay the file's real invariants.
  # cf-126 C06 RE-PIN (D35 roster): ask/review/planner are IN-scope for the
  # appended '## Compaction & fresh-start' narrative, so the byte-freeze leg
  # becomes an APPEND-ONLY PREFIX FREEZE — every byte before the sanctioned
  # section stays immovable (the fold-in law survives verbatim: prose that
  # moves an existing line reddens here, and mechanics stay in the role
  # SKILLs). Green now (files untouched); green again only for a pure append.
  # C16 RE-PIN (agent-side, this round): C16's plugin-name drain makes a pure
  # append impossible — the one line in each body that NAMED the retired plugin
  # must reword, and re-pointing a name token is exactly what C16's scope
  # authorizes ("if its arms name the plugin"). The freeze therefore admits
  # ONLY in-place, same-index, pure token re-points of `pipeline-locks` to
  # `card-runner` (the old line, with that substitution applied, must equal the
  # new line — no reword of any other kind, no move, no insertion); every other
  # pre-existing byte stays immovable and the tail rule is untouched. A
  # fabricated unrelated edit reddens (proven this round).
  # Q-G RE-PIN (C09-repin, owner gate ruling 2026-12-11, dev commit
  # 5cfa3b036): the six standalone sources gain the canonical four-row MCP
  # tier block as the LAST rows of the permissions list — a frontmatter-tail
  # INSERTION, invisible to the append and token re-point shapes. The freeze
  # therefore admits exactly one more shape: the new file minus the canonical
  # 12-line block, cut at its ONLY sanctioned position (immediately before
  # the closing frontmatter '---'), must equal the base file byte-for-byte.
  # A different block, a moved block, or any other simultaneous edit fails
  # the equality and still reddens. The file list STAYS the three frozen files:
  # code/code-pr/debug left this byte-freeze with the isolation landing and
  # carry a sanctioned Q-D create-row removal (comment re-flow) that no
  # canonical shape could re-prove per byte — their Q-G tails are pinned
  # instead by cf197 t28 (block byte-identical across all six files and to
  # dev-local's shipped tail) and their rows by A17/S11 pair duties.
  python3 - "$TB" .rulesync/subagents/ask.md .rulesync/subagents/planner.md \
           .rulesync/subagents/review.md <<'PY' || fail "S7[cf-126 C06 re-pin of the byte-freeze leg]: ask/review/planner moved pre-existing bytes beyond the C16 name-token re-point or gained a non-sanctioned tail (append-only + token-re-point-only is the law — tests/agent-narratives owns the section's shape)"
import re, subprocess, sys
tb = sys.argv[1]
hdr = "## Compaction & fresh-start"
QGB = ("    - action: admin*\n      resource: '*'\n      effect: deny\n"
       "    - action: readonly*\n      resource: '*'\n      effect: allow\n"
       "    - action: global*\n      resource: '*'\n      effect: allow\n"
       "    - action: dev*\n      resource: '*'\n      effect: allow\n")
def qg_shape(old, new):
    m = re.match(r"^---\n.*?\n---\n", new, re.S)
    if not m:
        return False
    e = m.end() - 4  # right before the closing '---'
    return new[e - len(QGB):e] == QGB and new[:e - len(QGB)] + new[e:] == old
for path in sys.argv[2:]:
    old = subprocess.run(["git", "show", f"{tb}:{path}"], capture_output=True, text=True, check=True).stdout
    new = open(path, encoding="utf-8").read()
    if new.startswith(old):
        pass  # the original pure-append shape
    elif qg_shape(old, new):
        pass  # the Q-G canonical tier block at the permissions tail, nothing else
    else:
        ol = old.split("\n")
        nl = new.split("\n")
        if len(nl) != len(ol):
            print(f"{path}: line COUNT moved ({len(ol)} -> {len(nl)}) — C16 re-points names in place; it does not add, drop or move lines"); sys.exit(1)
        for i, (a, b) in enumerate(zip(ol, nl)):
            if a == b:
                continue
            if "pipeline-locks" not in a:
                print(f"{path}: line {i+1} reworded for a reason other than the plugin name ({a[:70]!r} -> {b[:70]!r}) — only the C16 name-token re-point is sanctioned"); sys.exit(1)
            if a.replace("pipeline-locks", "card-runner") != b:
                print(f"{path}: line {i+1} is not a PURE token re-point ({a[:70]!r} -> {b[:70]!r}) — the name swap must be the ONLY change"); sys.exit(1)
        # tail law applies to whatever follows: the section header may still only ever be appended
        if hdr not in old and hdr in new:
            print(f"{path}: the sanctioned section appeared without a pure append — section shape is tests/agent-narratives' law"); sys.exit(1)
print("ok")
PY
  # Q-D retired the create row; the surviving isolate pair is what code.md
  # must keep (a resurrected create row is caught by the matrix/cf197 t24 arm).
  for row in opencode_worktree_list opencode_session_move; do
    grep -qF "action: $row" .rulesync/subagents/code.md \
      || fail "S7[AC5]: code.md lost the workspace-isolation row '$row' (sanctioned 2026-10-27; execute deliberately ungranted — Code Mode falls to the global ask)"
  done
  ok "S7[AC5 + cf-106 C04 AC3]: code.md clean of pipeline MUST-loads, carrying the sanctioned isolation rows; the code variant set is exactly the cf-106 -pr twin; ask/review/planner carry only the append-only prefix freeze plus the C16 name-token re-point exception (cf-126 C06 D35 roster)"
fi

# --- S8: permissions.md Standalone-agents subsection + mirror integrity -----------
if want s8; then
  for f in "$PERM_SRC" "$PERM_GEN"; do
    [ -f "$f" ] || fail "S8: $f missing"
    python3 "$TMP/section.py" --ci "$f" 'Standalone agents' 'dev-pr' 'push' 'planner' 'debug' \
      || fail "S8[AC4]: $f has no 'Standalone agents' subsection naming the dev family rows (dev-pr as the push-allow exception), the debug posture and the no-git-write roster (red before C04)"
  done
  cmp -s "$PERM_SRC" "$PERM_GEN" \
    || fail "S8[AC4]: permissions.md source and generated mirror are not byte-identical — rulesync copies this reference verbatim (agent-perms A5 convention)"
  ok "S8[AC4+matrix]: permissions.md carries the Standalone-agents subsection (source + byte-identical mirror)"
fi

# --- S9: overview/AGENTS.md name the standalone dev family (C04 overview task) -----
if want s9; then
  for f in "$RULES_SRC" AGENTS.md; do
    python3 - "$f" <<'PY' || fail "S9: $f does not name the standalone dev family on its own line (red before C04) — a line mentioning dev-local AND dev-pr without the agent- prefix, so the pipeline family cannot satisfy it"
import sys
lines = open(sys.argv[1]).read().splitlines()
hits = [l for l in lines if "dev-local" in l and "dev-pr" in l]
standalone = [l for l in hits if "agent-dev-local" not in l and "agent-dev-pr" not in l]
sys.exit(0 if standalone else 1)
PY
  done
  ok "S9: rules source + AGENTS.md carry a standalone dev-family entry (variants + alias naming, distinct from the agent-dev pair)"
fi

# --- S10: source<->mirror honesty for every pair + generator gate ------------------
if want s10; then
  for p in "$DEV_LOCAL|$DEV_LOCAL_GEN|agent" "$DEV_PR|$DEV_PR_GEN|agent" \
           "$RDEV_SRC|$RDEV_GEN|skill" "$RP_SRC|$RP_GEN|skill" "$RC_SRC|$RC_GEN|skill" \
           "$RD_SRC|$RD_GEN|skill" \
           ".rulesync/subagents/code.md|.opencode/agents/code.md|agent" \
           ".rulesync/subagents/code-pr.md|.opencode/agents/code-pr.md|agent"; do
    IFS='|' read -r s g k <<<"$p"
    [ -f "$s" ] && [ -f "$g" ] || fail "S10[AC5]: pair incomplete ($s / $g) — red before C04 (sources + generated land together)"
    python3 "$TMP/pairsync.py" "$s" "$g" "$k" \
      || fail "S10[AC5]: source/generated pair out of sync for $s ($k) — regenerate, never hand-edit .opencode/"
  done
  if git diff --quiet "$TB" -- "$DEBUG_SRC" 2>/dev/null; then
    skip "S10: debug.md still byte-equal to the ticket base — the C04 push-deny edit has not landed (S5 already reds on that)"
  fi
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "S10: rulesync not resolvable — generate gate skipped with warning (c7/t14 precedent)"
    ok "S10[AC5]: six standalone pairs honest; generator gate skipped with warning"
  else
    timeout 180 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "S10[AC5]: rulesync generate --check is not clean — generated surfaces stale"; }
    timeout 180 $RS generate >"$TMP/gen.log" 2>&1 || { tail -n 15 "$TMP/gen.log" >&2; fail "S10[AC5]: rulesync generate failed"; }
    before=$(git status --porcelain)
    timeout 180 $RS generate >/dev/null 2>&1 || fail "S10[AC5]: second generate failed"
    after=$(git status --porcelain)
    [ "$before" = "$after" ] || fail "S10[AC5]: the second rulesync generate is not a no-op"
    ok "S10[AC5]: six standalone pairs honest; generate --check clean; second generate a no-op (via $RS)"
  fi
fi

# --- S11: cf-106 C04 AC2/AC3 — the code/code-pr twin pair --------------------
# The standalone side of the git matrix (agent-perms A17 decides the same cells
# through its own matcher; this arm pins what the STANDALONE suite owns: the
# twin exists as a file pair, its frontmatter delta is name/description only,
# its skill skeleton carries the push contract next to the role skill, and the
# deny floor actually wins over the push allow in the last-match order.
# Red before C04: code-pr.md and its generated mirror do not exist, and code's
# git rows have not moved.
CODE_SRC=".rulesync/subagents/code.md"
CODE_PR=".rulesync/subagents/code-pr.md"
CODE_GEN=".opencode/agents/code.md"
CODE_PR_GEN=".opencode/agents/code-pr.md"
# Q-D mirror-lag probe (owner ruling 2026-12-11, dev commit 3cb4bf8c0): the
# sources lost every opencode_worktree_create row and .opencode/** regenerates
# only at C06, so a pair is asymmetric across this window by design. The probe
# fires ONLY when the mirror's whole difference is that retired row (permissions
# equal once it is dropped, the mirror really still carries it, bodies equal).
# Anything else returns 1 and the arm reddens; S8's byte-identity duty and
# agent-perms A5 stay strict, so a forgotten regenerate cannot hide.
qtd_lag() {
  python3 - "$1" "$2" <<'PY'
import re, sys, yaml
CREATE = {"action": "opencode_worktree_create", "resource": "*", "effect": "allow"}
def parts(p):
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(p).read(), re.S)
    if not m:
        sys.exit(1)
    fm = yaml.safe_load(m.group(1)) or {}
    outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
    return (outer.get("permissions") or fm.get("permissions") or []), m.group(2)
s_perms, _ = parts(sys.argv[1])
g_perms, _ = parts(sys.argv[2])
g_stripped = [r for r in g_perms if r != CREATE]
# Permission-level proof only: the difference must be exactly the one retired
# row with nothing else moved. The BODY is deliberately outside the proof — a
# pending body edit (C03's roster section, which the mirrors receive at C06 too)
# is the same regeneration window, and the regen_pending gate bounds this
# tolerance in time instead of pretending the body must already match.
#
# The admitted lag is a POSITIVE shape proof over ordered lists: either the
# mirror equals the source with exactly the Q-D-retired create row still
# standing, or it equals the source with that create row plus the Q-E
# agent-test edit — owner gate ruling Q-E (2026-12-11, dev commit 48cf19bac)
# added `edit .agents/plans/** allow` right after the edit-deny pivot and
# moved the broad `.rulesync/** ask` BEFORE the two context allows (the
# Class D inversion close) — while the generated mirror still waits for C06.
# qe_forward rebuilds the current source from the mirror by applying exactly
# those two operations at their ruled positions; anything else — a lost row,
# an unrelated reorder, a reworded resource — matches neither shape and
# returns 1. An equal pair is deliberately NOT lag.
# Q-G (owner gate ruling 2026-12-11, dev commit 5cfa3b036) is the third
# admitted class: the canonical four-row MCP tier block appended as the
# TAIL of each of the six standalone sources (ask, planner, review, code,
# code-pr, debug) — admin* deny, readonly*/global*/dev* allow — byte-shape
# fixed, tail position fixed; the mirrors receive it at C06 too.
QG_TAIL = ({"action": "admin*", "resource": "*", "effect": "deny"},
           {"action": "readonly*", "resource": "*", "effect": "allow"},
           {"action": "global*", "resource": "*", "effect": "allow"},
           {"action": "dev*", "resource": "*", "effect": "allow"})
QE_PLANS = {"action": "edit", "resource": ".agents/plans/**", "effect": "allow"}
QE_DENY = {"action": "edit", "resource": "*", "effect": "deny"}
QE_ASK = {"action": "edit", "resource": ".rulesync/**", "effect": "ask"}
QE_RULES = {"action": "edit", "resource": ".rulesync/rules/**", "effect": "allow"}
def qe_forward(rows):
    """Pre-Q-E ordered rows -> the Q-E ruling's rows (agent-test shape)."""
    out = [r for r in rows]
    if QE_DENY in out and QE_PLANS not in out:
        out.insert(out.index(QE_DENY) + 1, dict(QE_PLANS))
    if QE_ASK in out and QE_RULES in out:
        ask = out.pop(out.index(QE_ASK))
        out.insert(out.index(QE_RULES), ask)
    return out
# Lag must be PROVEN, never assumed: an equal pair is NOT lag (the calling
# arm's own contract failure would hide behind a tolerance that skips
# nothing), and the agent-test class carries no create row at all, so the
# create-row drop is one admitted shape rather than a precondition.
def qg_forward(rows):  # pre-Q-G rows -> rows + the canonical tier block at the tail
    out = [dict(r) for r in rows]
    if all(r in out for r in QG_TAIL):
        return out
    return out + [dict(r) for r in QG_TAIL]
# Lag shapes close under composition: a mirror may trail by any subset of
# the admitted classes (create row, Q-E edit block, Q-G tier tail), in any
# combination — each disjunct is still the exact positive shape proof.
lag = s_perms != g_perms and any(
    s_perms == fn(base)
    for base in (g_perms, g_stripped)
    for fn in (lambda r: r, qe_forward, qg_forward,
               lambda r: qe_forward(qg_forward(r))))
sys.exit(0 if lag else 1)
PY
}
# regen_pending: the generated surface is provably NOT yet regenerated. rulesync
# copies permissions.md verbatim (standalone-agents S8 pins that), so a
# source/mirror difference there is exactly the C06 window standing open. Once
# C06 lands, the two match, this returns false and every tolerance below turns
# back into a hard failure — the tolerance is time-bounded, not permanent.
regen_pending() { ! cmp -s "$PERM_SRC" "$PERM_GEN"; }
qtd_note() {
  if qtd_lag "$1" "$2" && regen_pending; then
    printf 'skip: %s\n' "$3[lag class proved]: $2 trails by exactly a proven lag class (Q-D create row / Q-E edit block / Q-G tier tail, alone or composed) — the C06 regenerate is the closing point (proven outstanding: permissions.md source != mirror), so this arm turns hard again the moment C06 lands; the source is migrated; S8/A5 hold the pair duty strictly)" >&2
    return 0
  fi
  return 1
}

if want s11; then
  for f in "$CODE_PR" "$CODE_PR_GEN" "$CODE_GEN"; do
    [ -f "$f" ] || fail "S11[cf-106 C04 AC3]: $f missing — code-pr is a source + generated-mirror pair in one rulesync generate commit (this is the red state, not a skip)"
  done
  python3 - "$CODE_SRC" "$CODE_PR" <<'PY'
import re, sys, yaml
def fm(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    assert m, f"{path}: no frontmatter"
    return yaml.safe_load(m.group(1)) or {}
c, p = fm(sys.argv[1]), fm(sys.argv[2])
bad = []
if p.get("name") != "code-pr":
    bad.append(f"name is {p.get('name')!r}, want 'code-pr'")
if c.get("name") != "code":
    bad.append(f"the plain variant's name moved to {c.get('name')!r}")
if not p.get("description") or p.get("description") == c.get("description"):
    bad.append("description is not the twin's own text (the dev/dev-pr precedent: the description says push)")
if "push" not in str(p.get("description", "")).lower():
    bad.append("code-pr's description never says push — a launcher picking agents by description cannot tell the twins apart")
for key in ("targets",):
    if c.get(key) != p.get(key):
        bad.append(f"{key} differs between the twins ({c.get(key)} vs {p.get(key)}) — only name/description/permissions may differ")
oc, op = c.get("opencode") or {}, p.get("opencode") or {}
for key in ("mode", "color"):
    if oc.get(key) != op.get(key):
        bad.append(f"opencode.{key} differs ({oc.get(key)} vs {op.get(key)}) — mode: all stays as it is")
if not oc.get("permissions") or not op.get("permissions"):
    bad.append("a twin lost its permission block")
if bad:
    print("; ".join(bad)); sys.exit(1)
PY
  [ $? -eq 0 ] || fail "S11[cf-106 C04 AC3]: the code/code-pr frontmatter delta is not name+description (+permissions) as the dev/dev-pr precedent requires (reason above)"
  # Skill skeleton: the push contract is MUST-loaded next to /role-code on the
  # twin only (agent-perms A17 pins the same delta through the pair).
  for f in "$CODE_PR" "$CODE_PR_GEN"; do
    grep -qE '^[[:space:]]*/pipeline-push-pr[[:space:]]*$' "$f" \
      || fail "S11[cf-106 C04 AC3]: $f does not MUST-load /pipeline-push-pr"
    grep -qE '^[[:space:]]*/role-code[[:space:]]*$' "$f" \
      || fail "S11[cf-106 C04 AC3]: $f does not MUST-load /role-code"
    python3 - "$f" <<'PY'
import re, sys
body = open(sys.argv[1]).read().split("---", 2)[2]
loads = [l.strip() for l in body.splitlines() if re.match(r"^\s*/[a-z0-9-]+\s*$", l)]
if "/role-code" not in loads or "/pipeline-push-pr" not in loads:
    print(f"skill skeleton is {loads}"); sys.exit(1)
if abs(loads.index("/pipeline-push-pr") - loads.index("/role-code")) != 1:
    print(f"/pipeline-push-pr is not adjacent to /role-code: {loads}"); sys.exit(1)
PY
    [ $? -eq 0 ] || fail "S11[cf-106 C04 AC3]: $f loads the push contract somewhere other than next to /role-code"
  done
  # The git delta, decided as effective verdicts (an allow that the floor does
  # not outrank is the widening the chunk forbids; the plan's AC2/AC3 cells).
  python3 "$TMP/policy.py" "$CODE_SRC" \
    'shell|git add .|allow' 'shell|git commit -m w|allow' 'shell|git checkout -b feat/x|allow' \
    'shell|git branch x|allow' \
    'shell|git checkout main|deny' 'shell|git switch main|deny' 'shell|git update-ref refs/heads/main abc|deny' \
    'shell|git branch -f main x|deny' 'shell|git worktree add /tmp/w main|deny' 'shell|git merge feature-x|deny' \
    'shell|git pull|deny' 'shell|git config alias.p push|deny' \
    || fail "S11[cf-106 C04 AC2]: code.md's git rows have not moved — add/commit/branch-creation allow and the main-advancing deny floor are the chunk's edit (red before C04 dev)"
  python3 "$TMP/policy.py" "$CODE_SRC" 'shell|git push|ask' 'shell|git push origin feature-x|ask' \
    || fail "S11[cf-106 C04 AC2]: code.md's push is not ask-effect — the plan keeps an interactive human as the only push authorizer; an allow here is the widening C04 forbids"
  python3 "$TMP/policy.py" "$CODE_PR" \
    'shell|git push|allow' 'shell|git push origin feature-x|allow' \
    'shell|git push origin main|deny' 'shell|git push HEAD:main|deny' 'shell|git push origin HEAD:main|deny' \
    'shell|git push --force origin feature-x|deny' 'shell|git push -f origin feature-x|deny' \
    'shell|git -C x push --force origin feature-x|deny' \
    || fail "S11[cf-106 C04 AC3]: code-pr's push tail is not the shipped dev-pr shape — branch push allow closed by main/force denies that WIN in last-match order (the -C force shape needs the plan's -prefixed twins)"
  # Parsed equality with the generated mirrors (the pair the runtime reads).
  python3 "$TMP/eq.py" "$CODE_SRC" "$CODE_GEN" \
    || { qtd_note "$CODE_SRC" "$CODE_GEN" "S11" \
         || fail "S11[cf-106 C04 AC8]: code.md source and generated mirror disagree in parsed rules or order"; }
  python3 "$TMP/eq.py" "$CODE_PR" "$CODE_PR_GEN" \
    || { qtd_note "$CODE_PR" "$CODE_PR_GEN" "S11" \
         || fail "S11[cf-106 C04 AC8]: code-pr.md source and generated mirror disagree — regenerate, never hand-edit .opencode/"; }
  # Non-vacuity: the twin must differ from the plain variant in the git tail,
  # and a twin built from code.md WITHOUT the push allow must redden the pins
  # above (proves the push cells answer to rows, not to file names).
  python3 "$TMP/policy.py" "$CODE_SRC" 'shell|git push|ask' >/dev/null 2>&1 \
    && python3 "$TMP/policy.py" "$CODE_PR" 'shell|git push|allow' >/dev/null 2>&1 \
    || fail "S11[cf-106 C04]: NEGATIVE CONTROL FAILED — the plain variant and the twin do not answer 'git push' differently (no real git delta between the twins)"
  ok "S11[cf-106 C04 AC2/AC3/AC8]: code-pr exists as a source+mirror twin whose frontmatter delta is name/description, MUST-loads /pipeline-push-pr next to /role-code, allows branch pushes with main/force/-C-force denies winning in last-match order; code's rows moved to allow add/commit/branch with the main floor deny and push kept at ask"
fi

printf 'PASS: standalone-agents contract checks (%d ok)\n' "$checks"
