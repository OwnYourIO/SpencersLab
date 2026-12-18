#!/usr/bin/env bash
# cf-178 C05 — -pr lanes unlocked: cf-76 D7 changed (deploy-pr commits), the
# permission rows that make the existing Forgejo credential usable, the
# pipeline-push-pr contract re-pointed (2026/2026-12-cf-178-feat-agent-context-
# checklists-reconcile-tuning, C05).
#
# Pins chunks/C05.md "## Tests" P1-P7 + AC1-AC8, and chunks/C08.md "## Tests"
# P8-P9 + AC1-AC2/AC4-AC6 (the card-payload, dossier, coverage and PR-envelope
# arms, landed by C08's test round) plus P10, the TypeScript-lane routing fact
# C08's brief added after D82's unrouted-floor finding. Owner rulings: 9 (agent-dev-deploy-pr gets commit
# rights — tests/agent-dev-deploy t2, agent-perms A11 and standalone-agents S3
# are live contracts pinning that posture, never tolerated reds), and 10
# narrowed by OQ-22 ("They already have access, they just need the agent privs
# fixed to be usable" — ROW REPAIR: no wrapper script, no new secret, no mint;
# exactly two narrow allows, curl pinned to the one repo path + git credential
# fill), grounded on the D10 correction (the credential exists and
# authenticates; what blocked was structural under-grant, not a missing
# capability).
#
# This suite asserts ROW SHAPE in the parsed permission sources — never live
# behaviour. The push-options probe and the shell-matcher probe need a human
# (this run is -local); nothing here touches the network.
#
# Red posture: none. Every arm here is a live contract, so a red is a
# regression and no arm may print its own dismissal. P1 and P5 are HOLD arms:
# every -pr variant already pushes and every floor already denies, and the
# ruling added allows without trading a floor. P8-P10 are HOLD arms on the same
# terms: every payload, dossier row and envelope field they pin exists and is
# green today, so a red there is drift in a shipped artefact, never a to-do.
# P10 is the single arm whose red is a posture change rather than damage (a
# workflow has started running the TypeScript lane); its message names the update
# that red requires and forbids deleting the arm to silence it, so it cannot
# decay into the dismissal note D54 attacks.
# The sibling arms this chunk turns (tests/agent-dev-deploy t2, agent-perms
# A11, standalone-agents S3) are live contracts on the same terms: they went
# green because the ROWS changed, and they are never edited down to pass.
#
# AC trace: P1[AC4 push allow + main deny + force family on all five sources]
# P2[AC1/AC2 commit posture: -pr deploy ALLOWS, plain deploy DENIES — the
# inverted cf-76 D7 arm + the plain-twin guard] P3[AC3 deploy-pr == dev-pr
# parsed lists modulo the two documented directional deltas, source + mirror]
# P4[AC3 HTTP row locality: pinned curl + credential allows exactly once per
# push-capable file AND mirror, positioned AFTER the blocking baseline, nowhere
# else; no blanket curl *, one host, no token-shaped literals] P4 controls:
# leaked -local row / pre-baseline row / blanket curl *] P5[AC4 floor sets
# superset of the pre-change snapshot per file] P6[AC6 pipeline-push-pr
# contract text in full order; no wrapper-script string anywhere] P7[AC7
# VERIFY-pr-lane.md before/after evidence + rulings + matcher-probe finding]
# P8[C08 AC1/AC2 five card payloads: shared card-field shape on one line each,
# the per-card evidence tokens, C01's checklist law (0 add_checklist in A-D,
# exactly 2 in the control card, neither on a standard-set line, default_checked
# only in a never-pass sentence), the machine line first in the paste fence, and
# the live-label resolution law] P8 controls:
# add_checklist planted on A / a standard set on a control add_checklist line /
# live-resolution wording stripped / the not-the-list disclaimer stripped / an
# un-negated default_checked / a prose line ahead of pipeline_cap: 1] P9[C08
# AC3/AC4/AC5/AC6 dossier act tokens + zero "investigate" + the five-part
# fact->...->act shape on every numbered leg + six ASK rows covering C01-C08 + the
# D9d/D9e not-defects + the card-link footer + PR-body.json envelope: parses, head
# == the live branch name, base == main, non-empty title, body mirrors PR-body.md,
# no token/Authorization in ANY key OR value] P9
# controls: footer deleted / a headers key added / a leaked value / head moved /
# an ask row deleted / an act line rewritten as "investigate" / one entry part
# dropped / the envelope body drifted]
# P10[D82's unrouted floor: no .forgejo workflow (and no archived .github_old
# workflow) runs `node --test` and
# package.json defines no test script, calibrated against a non-zero hit count in
# the TypeScript lane it does not
# route] P10 controls: workflow copy with a node --test step / a calibration set
# that matches nothing / a calibration root with no lane / a package.json test script.
#
# Usage:
#   bash tests/cf178-pr-lane/surface.sh            # P1..P10
#   bash tests/cf178-pr-lane/surface.sh P2 P4 P9   # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

FIVE=(agent-coord-pr agent-board-coord-pr agent-deploy agent-dependency-manager)  # AD-296 C02/C03: the standalone code-pr and the agent-dev-pr/-deploy-pr push lanes retired with the collapses; AD-296 C12: the dependency manager joins the push-capable set (its curl + credential pair landed source AND mirror)
PUSH_SRC=(); PUSH_GEN=()
for n in "${FIVE[@]}"; do PUSH_SRC+=(".rulesync/subagents/$n.md"); PUSH_GEN+=(".opencode/agents/$n.md"); done
DEPLOY=".rulesync/subagents/agent-deploy.md"
DEPLOY_GEN=".opencode/agents/agent-deploy.md"
PPR_SRC=".rulesync/skills/pipeline-push-pr/SKILL.md"
PPR_GEN=".opencode/skills/pipeline-push-pr/SKILL.md"
VERIFY=".agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/VERIFY-pr-lane.md"
TICKET=".agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning"
CARD_ID="b6cg9XYGMe8MqLWF8"
# AD-296 C06 era note (owner ruling Q8, 2026-12-17): the `pipeline_cap:` machine
# line and the `Pipelines` checklist name are RETIRED from the LIVE mechanism —
# the control card's checklist is renamed `Running Pipelines` and the count is
# dropped (the checked items ARE the selection). The CONTROL-CARD payload below
# is cf-178's DATED ticket artifact: P7/P8 pin it as history (what was pasted,
# verbatim), never as the current surface — the current-state pins live in
# cf178-reconcile K1 (re-pinned to the end state) and this suite's
# OWNER-ESCALATIONS banned-token leg (pipeline_cap stays banned there, which
# the retirement makes stronger, not weaker).
CONTROL_FILE="CONTROL-CARD-pipeline-cap.md"
TS_LANE="tests/opencode"
CURL_ROW='curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*'
CRED_ROW='git credential fill*'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
# Each control's rendered red message goes to the run output, not just its exit
# code: a plant that only asserts rc!=0 can redden for a reason nobody read
# (D58's moved-cause class), and the reviewer must be able to see the cause.
note() { printf 'note: %s\n' "$(printf '%s' "$1" | tr '\n' ' ' | cut -c1-200)"; }

TMP=$(mktemp -d /tmp/opencode/cf178-pr-lane-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9 10; do WANT["p$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^p([1-9]|10)$ ]] || fail "unknown check id '$a' (expected P1..P10)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# A scratch copy of the C08 artefacts, so every control mutates a copy and the
# ticket-folder originals stay read-only inputs to this suite.
plant() {
  python3 - "$TICKET" "$TMP/$1" "$CARD_ID" <<'PY'
import os, shutil, sys
src, dst, card = sys.argv[1:4]
os.makedirs(dst, exist_ok=True)
kept = [f for f in sorted(os.listdir(src))
        if f.startswith(("FOLLOW-UP-CARD-", "CONTROL-CARD-", "OWNER-ESCALATIONS", "ASK-COVERAGE", "PR-body."))]
assert len(kept) == 9, f"fixture: expected the 9 C08 artefacts, found {kept}"
assert card in open(os.path.join(src, "PR-body.md"), encoding="utf8").read()
for f in kept:
    shutil.copy(os.path.join(src, f), os.path.join(dst, f))
PY
}

# Shared parsed-frontmatter accessor (shape-aware: sources nest permissions
# under `opencode:`, generated mirrors do not — the agent-perms convention).
cat >"$TMP/perms.py" <<'PY'
import re, yaml

def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    fm = yaml.safe_load(m.group(1)) or {}
    rows = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    return [{"action": r.get("action"), "resource": r.get("resource", "*"), "effect": r.get("effect")} for r in rows]
PY

# --- P1: push lanes + floors on the five sources (HOLD) -----------------------------
if want p1; then
  # (helper written once, shared by live + control runs)
  cat >"$TMP/p1.py" <<'PY'
import re, sys, yaml
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    rows = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    return [(r.get("action"), str(r.get("resource", "*")), r.get("effect")) for r in rows]
errs = []
import os
for path in sys.argv[1:]:
    if not os.path.exists(path):
        errs.append(f"{path}: missing — AD-296 C03's collapse has not landed (designed red, not a harness fault)"); continue
    rows = perms(path)
    if not any(a == "shell" and res in ("git *", "git push*") and eff == "allow" for a, res, eff in rows):
        errs.append(f"{path}: no push-bearing git allow (git * / git push*)")
    if not any(a == "shell" and "push" in res and "main" in res and eff == "deny" for a, res, eff in rows):
        errs.append(f"{path}: no git push*main* deny")
    if sum(1 for a, res, eff in rows if a == "shell" and eff == "deny" and ("--force" in res or "-f" in res or "-P" in res)) < 2:
        errs.append(f"{path}: fewer than two force-spelling denies")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  python3 "$TMP/p1.py" "${PUSH_SRC[@]}" "${PUSH_GEN[@]}" \
    || fail "P1[AC4]: a push-capable file (source or mirror) lost a push lane or a floor (HOLD arm — green before AND after C05; the ruling adds allows, the floors stay: AGENTS.md Hard rules)"
  # Control: strip the push allow from an agent-deploy copy — the same checker bites.
  rc=0
  python3 - .rulesync/subagents/agent-deploy.md "$TMP/p1-nopush.md" <<'PY' || rc=$?
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
t2, n = re.subn(r"\n\s*-\s+action:\s+shell\s*\n\s+resource:\s+\"?'?git push\*\"?'?\s*\n\s+effect:\s+allow", "", t, count=1)
if n == 0:
    print("fixture: could not strip the push allow"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 "$TMP/p1.py" "$TMP/p1-nopush.md" >/dev/null 2>&1 \
      && fail "P1 control: a dev-pr copy with the push allow stripped still passes — vacuous"
    ok "P1 control: stripping the push allow reddens the same checker"
  else
    printf 'note: P1 control skipped — push-allow row shape differs from the fixture regex (live arms still fully checked)\n'
  fi
  ok "P1[AC4]: all five -pr files (sources + mirrors) keep a push-bearing git allow, the git push*main* deny and the force-spelling denies"
fi

# --- P2: commit posture — ruling 9 landed, plain twin honest -------------------------
cat >"$TMP/p2.py" <<'PY'
import re, sys, yaml
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    rows = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    return [{"action": r.get("action"), "resource": r.get("resource", "*"), "effect": r.get("effect")} for r in rows]
mode, paths = sys.argv[1], sys.argv[2:]
errs = []
for path in paths:
    rows = perms(path)
    for res in ("git add *", "git commit *"):
        hits = [r for r in rows if r["action"] == "shell" and r["resource"] == res]
        want_eff = "allow" if mode == "pr-allow" else "deny"
        if not hits:
            errs.append(f"{path}: no '{res}' row at all")
        elif hits[-1]["effect"] != want_eff:
            errs.append(f"{path}: '{res}' last effect is {hits[-1]['effect']!r}, want {want_eff!r}")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("p2-ok")
PY
if want p2; then
  # AD-296 C03: both carriers ALLOW add/commit — agent-dev commits its
  # approved chunk work (launch message decides), agent-deploy its own fix
  # commits. The old plain-deny/-pr-allow asymmetry retired with the pair.
  python3 "$TMP/p2.py" pr-allow .rulesync/subagents/agent-dev.md .opencode/agents/agent-dev.md \
    || fail "P2[AC2]: agent-dev no longer carries git add/commit ALLOW — the single implementer commits its approved chunk work (AD-296 C03); restore it, do not re-pin this arm"
  python3 "$TMP/p2.py" pr-allow .rulesync/subagents/agent-deploy.md .opencode/agents/agent-deploy.md \
    || fail "P2[AC1/AC2]: agent-deploy (source or mirror) lost the git add/commit ALLOW posture (regression: the push carrier makes its own fix commits — AD-296 C03)"
  # Control: flip agent-dev's add-allow to deny — the allow guard bites.
  rc=0
  python3 - .rulesync/subagents/agent-dev.md "$TMP/p2-flip.md" <<'PY' || rc=$?
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
t2, n = re.subn(r"(resource: git add \*\n\s+effect: )allow", r"\1deny", t, count=1)
if n == 0:
    print("fixture: agent-dev add-allow row shape not found"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 "$TMP/p2.py" pr-allow "$TMP/p2-flip.md" >/dev/null 2>&1 \
      && fail "P2 control: an agent-dev copy with git add flipped to deny still passes — the allow guard is vacuous"
    ok "P2 control: flipping the agent-dev add row reddens the same checker"
  fi
  # AD-296 C10 census: the -pr lane's committers are FOUR — coord (bookkeeping)
  # + agent-dev (chunk commits) + agent-test (test commits, the run's FIRST PR,
  # Q10) + agent-deploy (fix commits); the -local lane keeps its ONE committer
  # (coord). agent-test's git posture mirrors agent-deploy's minus the force
  # row — designed red until C10 dev lands the grant.
  for f in ".rulesync/subagents/agent-test.md" ".opencode/agents/agent-test.md"; do
    [ -f "$f" ] || fail "P2[AD-296 C10]: $f missing (harness fault)"
    python3 - "$f" <<'PY' \
      || fail "P2[AD-296 C10]: $f does not carry the test carrier's git add/commit/push ALLOW (regression: agent-test leaves the no-push era — it commits its own test work and creates the run's first PR; Q10, owner 2026-12-17)"
import re, sys, yaml
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
rows = {(str(r.get("resource", "")), r.get("effect")) for r in perms(sys.argv[1])
        if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ")}
need = {("git add *", "allow"), ("git commit *", "allow"), ("git push*", "allow")}
missing = need - rows
if missing:
    print(f"missing test-carrier git rows: {sorted(missing)}"); sys.exit(1)
PY
  done
  # Falsifier: a copy flipping commit to deny — the census leg must reject it.
  rc=0
  python3 - ".rulesync/subagents/agent-test.md" "$TMP/p2-testdeny.md" <<'PY' || rc=$?
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
t2 = text.replace("resource: git commit *\n      effect: allow", "resource: git commit *\n      effect: deny")
if t2 == text:
    print("fixture: the test carrier's commit allow lands with C10"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 - "$TMP/p2-testdeny.md" <<'PY' >/dev/null 2>&1 \
      && fail "P2 control: a copy with the test carrier's commit flipped to deny still passes — vacuous" || true
import re, sys, yaml
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
rows = {(str(r.get("resource", "")), r.get("effect")) for r in perms(sys.argv[1])
        if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ")}
sys.exit(0 if {("git add *", "allow"), ("git commit *", "allow"), ("git push*", "allow")} <= rows else 1)
PY
  fi
  ok "P2[AD-296 C03 + C10]: agent-dev/agent-deploy carry git add/commit ALLOW and agent-test the full test-carrier posture (source+mirror each); the planted-flip controls caught"
fi

# --- P3: deploy-pr vs dev-pr list parity modulo documented deltas --------------------
if want p3; then
  if ! python3 - <<'PY'
import re, sys, yaml
def norm(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    rows = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    return [{"action": r.get("action"), "resource": r.get("resource", "*"), "effect": r.get("effect")} for r in rows]
REMOVE = {"action": "opencode_worktree_remove", "resource": "*", "effect": "allow"}
GRANT = {"action": "edit", "resource": ".rulesync/subagents/**", "effect": "allow"}
rc = 0
for dep, base, label in (
    (".rulesync/subagents/agent-deploy.md", ".rulesync/subagents/agent-dev.md", "source"),
    (".opencode/agents/agent-deploy.md", ".opencode/agents/agent-dev.md", "mirror"),
):
    a, b = norm(dep), norm(base)
    if a.count(REMOVE) != 1:
        print(f"{label}: agent-deploy carries {a.count(REMOVE)} worktree_remove rows, want exactly 1"); rc = 1; continue
    if b.count(GRANT) != 1:
        print(f"{label}: agent-dev carries {b.count(GRANT)} subagents-grant rows, want exactly 1"); rc = 1; continue
    # AD-296 C03: the sanctioned delta INCLUDES the push tail — agent-deploy
    # carries the push/force rows agent-dev lacks (Q4: the implementer never
    # pushes). Strip the tail before demanding equality, per this arm's own
    # error message. AD-296 C07 round-4 re-pin: the strip is SYMMETRIC —
    # the canonical floor's push/force deny rows ride agent-dev too (A11/A25
    # mandate them there), so a deploy-side-only strip left the block's
    # push rows on one side only and parity failed for any canon-carrying
    # landing.
    tail = lambda rows: [r for r in rows if r != GRANT and r != REMOVE
                         and not any(k in str(r.get("resource", "")).lower()
                                     for k in ("push", "force", "curl", "credential fill"))
                         # AD-296 C13 (coord ruling 2026-12-18): the deploy
                         # catch-up merge tail — the exact two sanctioned
                         # local-main-ref spellings, never a blanket merge
                         # keyword (the deny-floor merge rows and the
                         # dev/feature/pull/push-main denials stay denied).
                         # AD-308 C02 (owner instruction 2026-12-18): the two
                         # origin/main spellings join the sanctioned tail on
                         # the same source/mirror parity.
                         and str(r.get("resource", "")) not in ("git merge main*", "git * merge main*",
                                                                "git merge origin/main*", "git * merge origin/main*")
                         # AD-310: the deploy watcher's message leg to its
                         # parent coord — the same exact two spellings its
                         # t1 sanctioned tuple admits (deploy-only; agent-dev
                         # carries neither, so the symmetric strip is a
                         # no-op there).
                         and str(r.get("resource", "")) not in ("opencode api get /api/session*",
                                                                "opencode api post /api/session/*")
                         and not (r.get("action") == "skill" and "pipeline-role" in str(r.get("resource", "")))]  # AD-296 C07 firewall rows
    a2 = tail(a)
    b2 = tail(b)
    if a2 != b2:
        extra = [r for r in a2 if r not in b2]
        missing = [r for r in b2 if r not in a2]
        print(f"{label}: parsed permission delta beyond the documented push-tail delta — extra {extra} / missing {missing} (the law tests/agent-deploy t1 enforces; the C05 HTTP allows must land on BOTH carriers at the same position or this reddens honestly)")
        rc = 1
sys.exit(rc)
PY
  then fail "P3[AC3]: regression — agent-deploy is no longer agent-dev's permission list modulo {worktree_remove + subagents-grant + push tail + forge transport pair, all deploy-side}: a row moved on one twin only (this arm restates t2's parity law inside this suite, so a red here while t2 is green means the two suites disagree about the twins)"; fi
  ok "P3[AC3]: deploy-pr == dev-pr parsed lists modulo the two documented directional deltas, order kept, source AND mirror"
fi

# --- P4: HTTP row locality (the two narrow allows) ------------------------------------
cat >"$TMP/p4.py" <<'PY'
# Live arm AND controls run this one checker. Push-capable files come as
# arguments; CF178_MUTANT adds an extra path scanned as a NON-push file (the
# leak/blanket-curl controls), CF178_PUSH_FILE_OVERRIDES is unused by design —
# the pre-baseline control passes a mutated copy IN PLACE of a real push file.
import glob, os, re, sys, yaml
CURL = os.environ["P4_ROW_CURL"]
CRED = os.environ["P4_ROW_CRED"]
def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return [{"action": r.get("action"), "resource": str(r.get("resource", "*")), "effect": r.get("effect")} for r in
            (((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or [])]
push_files = sys.argv[1:]
# Token shape, not string length (P4 review finding): the superseded test was
# `[A-Za-z0-9_-]{20,}`, which fired on four pre-existing rows in every coord-family
# file — `bash scripts/kickoff-warm-location.sh *` and the pipeline-role-* script
# rows are long but legible — so the arm could not pass on a correct tree. A
# credential is a HIGH-ENTROPY OPAQUE run: hyphens, slashes and dots are what
# distinguish a resource path from a secret, so the run class is the base62 PAT
# alphabet alone, the bar is 30, and a bare 30-40 char run must be
# mixed-case-with-digits
# to count. Anything sitting next to a token/password/secret keyword counts at
# 16, because that adjacency is the giveaway rather than the entropy.
LONG_RUN = re.compile(r"[A-Za-z0-9]{30,}")
NEAR_SECRET = re.compile(r"(?i)(token|passwd|password|secret|api[_-]?key|pat\b)")

def token_shaped(value):
    for m in LONG_RUN.finditer(value):
        tok = m.group(0)
        if NEAR_SECRET.search(value) and len(tok) >= 16:
            return tok
        if (len(tok) >= 40 and any(c.isdigit() for c in tok)
                and any(c.isupper() for c in tok) and any(c.islower() for c in tok)):
            return tok
    return None
errs = []
for path in push_files:
    rows = perms(path)
    idx = {}
    for row in (CURL, CRED):
        hits = [i for i, r in enumerate(rows) if r["action"] == "shell" and r["resource"] == row and r["effect"] == "allow"]
        if len(hits) != 1:
            errs.append(f"{path}: {row!r} present {len(hits)}x as allow, want exactly 1")
        else:
            idx[row] = hits[0]
    if not idx:
        continue
    base = [i for i, r in enumerate(rows)
            if str(r["action"]) in ("shell", "*") and r["resource"] == "*" and r["effect"] in ("deny", "ask")]
    if not base:
        errs.append(f"{path}: no shell-*/deny-all baseline to sit after"); continue
    if min(idx.values()) < base[0]:
        errs.append(f"{path}: a new allow sits BEFORE the blocking baseline (row {min(idx.values())} < {base[0]}) — dead code under last-match-wins")
    # the shape bans apply to the push files' own new rows too (one host, no
    # blanket curl row, no token-shaped literal in any resource string)
    for r in rows:
        if r["resource"].startswith("curl"):
            hosts = set(re.findall(r"https?://([^/\"'\s]+)", r["resource"]))
            if hosts - {"git.spencerslab.com"}:
                errs.append(f"{path}: curl row names a second host {hosts}")
            if re.fullmatch(r"curl\s+\*?", r["resource"]):
                errs.append(f"{path}: blanket curl row {r['resource']!r}")
        bad = token_shaped(r["resource"])
        if bad:
            errs.append(f"{path}: resource carries a credential-shaped literal {bad!r} (row {r['resource']!r})")
# locality: every OTHER subagent/agent file must carry no curl/credential row
pushset = {os.path.realpath(p) for p in push_files}
extra = [os.environ["CF178_MUTANT"]] if os.environ.get("CF178_MUTANT") else []
for path in sorted(glob.glob(".rulesync/subagents/*.md") + glob.glob(".opencode/agents/*.md")) + extra:
    if os.path.realpath(path) in pushset:
        continue
    for r in perms(path):
        if r["resource"].startswith(("curl", "git credential")):
            errs.append(f"{path}: non-push file carries {r['resource']!r} — alias pairs gain nothing")
        if re.fullmatch(r"curl\s+\*?", r["resource"]):
            errs.append(f"{path}: blanket curl row {r['resource']!r}")
        if "curl" in r["resource"]:
            hosts = set(re.findall(r"https?://([^/\"'\s]+)", r["resource"]))
            if hosts - {"git.spencerslab.com"}:
                errs.append(f"{path}: curl row names a second host {hosts}")
        bad = token_shaped(r["resource"])
        if bad:
            errs.append(f"{path}: resource carries a credential-shaped literal {bad!r} (row {r['resource']!r})")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("p4-ok")
PY
if want p4; then
  rc=0
  P4_ROW_CURL="$CURL_ROW" P4_ROW_CRED="$CRED_ROW" python3 "$TMP/p4.py" "${PUSH_SRC[@]}" "${PUSH_GEN[@]}" || rc=$?
  if [ "$rc" -ne 0 ]; then
    fail "P4[AC3]: regression — the pinned curl + git-credential-fill allows are not the ruled shape on the twelve push-capable files: exactly one of each, each AFTER that file's blocking baseline, because last-match-wins makes an earlier copy dead code (the controls below prove the locality/position/blanket teeth)"
  fi
  # Control 1 — leak onto a -local file: inject the row into a copy of
  # agent-dev; the locality scan must reject it.
  python3 - .rulesync/subagents/agent-dev.md "$TMP/p4-leak.md" "$CURL_ROW" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf8").read()
i = t.find("\n---\n")
add = f"\n    - action: shell\n      resource: {sys.argv[3]}\n      effect: allow"
open(sys.argv[2], "w", encoding="utf8").write(t[:i] + add + t[i:])
PY
  CF178_MUTANT="$TMP/p4-leak.md" P4_ROW_CURL="$CURL_ROW" P4_ROW_CRED="$CRED_ROW" python3 "$TMP/p4.py" "${PUSH_SRC[@]}" "${PUSH_GEN[@]}" >/dev/null 2>&1 \
    && fail "P4 control: a curl row injected on an agent-dev COPY escapes the locality scan — non-push files are not actually policed"
  # Control 2 — the last-match-wins ORDERING leg, and it must fire for ORDER.
  # The fixture MOVES both sanctioned rows to sit immediately AHEAD of the blocking
  # baseline row that p4.py itself identifies (the tightest pre-baseline placement:
  # anything further ahead reddens the same way), and leaves exactly one copy of
  # each, so the count legs cannot be what reddens it.
  # The superseded fixture instead ADDED a second copy at the end of the
  # frontmatter — still AFTER the baseline — and reddened the duplicate-count leg
  # while its message claimed the ordering law had been tested: a control reporting
  # success for a reason it does not name (D59). Each control below now asserts the
  # message it is about, not merely a non-zero exit.
  python3 - .rulesync/subagents/agent-deploy.md "$TMP/p4-top.md" "$CURL_ROW" "$CRED_ROW" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
rows = sys.argv[3:5]
text = open(src, encoding="utf8").read()
for row in rows:
    # remove the sanctioned row where it legitimately sits, one copy only
    pat = re.compile(r"\n[ ]*- action: shell\n[ ]*resource: " + re.escape(row) + r"\n[ ]*effect: allow")
    text, n = pat.subn("", text)
    assert n == 1, f"fixture: expected exactly one {row!r} row to move, found {n}"
# Find the same row the leg calls the baseline — action shell or '*', resource '*',
# effect deny or ask — by parsing item triples, so the fixture provably plants the
# rows ahead of the row p4.py compares against.
base_at = None
for m in re.finditer(r"^([ ]*)- action: (.*)$", text, re.M):
    tail = re.match(r"\n[ ]*resource: (.*)\n[ ]*effect: (.*)", text[m.end():])
    if not tail:
        continue
    strip = lambda s: s.strip().strip("\"'")
    if strip(m.group(2)) in ("shell", "*") and strip(tail.group(1)) == "*" \
            and strip(tail.group(2)) in ("deny", "ask"):
        base_at, ind = m.start(), m.group(1)
        break
assert base_at is not None, "fixture: no blocking baseline row to insert ahead of"
block = "".join(f"{ind}- action: shell\n{ind}  resource: {row}\n{ind}  effect: allow\n" for row in rows)
open(dst, "w", encoding="utf8").write(text[:base_at] + block + text[base_at:])
PY
  # The fixture rides as an ADDITIONAL push-capable path, not as a stand-in for
  # PUSH_SRC[0]: replacing a slot left the real agent-coord-pr outside the push set,
  # so the locality leg added an unrelated error line to the output the control reads.
  rc2=0; out2=$(P4_ROW_CURL="$CURL_ROW" P4_ROW_CRED="$CRED_ROW" python3 "$TMP/p4.py" "${PUSH_SRC[@]}" "${PUSH_GEN[@]}" "$TMP/p4-top.md" 2>&1) || rc2=$?
  [ "$rc2" -ne 0 ] \
    || fail "P4 control: rows moved AHEAD of the shell baseline still pass — the last-match-wins ordering leg is vacuous"
  # Attribution and cause, checked apart: the message must name THIS fixture, and it
  # must be the ordering leg. A quoted wildcard in one combined pattern would match
  # literally and reject a correct run, so the two facts are asserted separately.
  case "$out2" in
    *"$TMP/p4-top.md"*) ;;
    *) fail "P4 control: the pre-baseline output does not name the fixture it mutated ($TMP/p4-top.md) — the reddening came from elsewhere: $out2" ;;
  esac
  case "$out2" in
    *"a new allow sits BEFORE the blocking baseline"*) ;;
    *) fail "P4 control: the pre-baseline fixture reddened p4.py without the ordering leg (cause: $out2) — the fixture is not testing placement" ;;
  esac
  # Control 2b — the DUPLICATE-COUNT leg, kept separate so each leg names its own
  # cause: same rows, same sanctioned place, one copy gains a twin in position.
  python3 - .rulesync/subagents/agent-deploy.md "$TMP/p4-dup.md" "$CURL_ROW" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
row = sys.argv[3]
text = open(src, encoding="utf8").read()
pat = re.compile(r"([ ]*)- action: shell\n[ ]*resource: " + re.escape(row) + r"\n[ ]*effect: allow")
m = pat.search(text)
assert m, "fixture: sanctioned curl row not found"
text = pat.sub(m.group(0) + "\n" + m.group(0), text, count=1)
open(dst, "w", encoding="utf8").write(text)
PY
  rc2b=0; out2b=$(P4_ROW_CURL="$CURL_ROW" P4_ROW_CRED="$CRED_ROW" python3 "$TMP/p4.py" "${PUSH_SRC[@]}" "${PUSH_GEN[@]}" "$TMP/p4-dup.md" 2>&1) || rc2b=$?
  [ "$rc2b" -ne 0 ] \
    || fail "P4 control: a duplicated sanctioned row still passes — the exactly-once leg is vacuous"
  case "$out2b" in
    *"$TMP/p4-dup.md"*) ;;
    *) fail "P4 control: the duplicate output does not name the fixture it mutated ($TMP/p4-dup.md) — the reddening came from elsewhere: $out2b" ;;
  esac
  case "$out2b" in
    *"present 2x as allow, want exactly 1"*) ;;
    *) fail "P4 control: the duplicate fixture reddened p4.py without the count leg (cause: $out2b) — the fixture is not testing duplication" ;;
  esac
  # Control 3 — blanket curl row on a copy scanned as non-push.
  python3 - .rulesync/subagents/agent-dev.md "$TMP/p4-blanket.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf8").read()
i = t.find("\n---\n")
open(sys.argv[2], "w", encoding="utf8").write(t[:i] + "\n    - action: shell\n      resource: curl *\n      effect: allow" + t[i:])
PY
  CF178_MUTANT="$TMP/p4-blanket.md" P4_ROW_CURL="$CURL_ROW" P4_ROW_CRED="$CRED_ROW" python3 "$TMP/p4.py" "${PUSH_SRC[@]}" "${PUSH_GEN[@]}" >/dev/null 2>&1 \
    && fail "P4 control: a blanket curl * row escapes the shape ban — vacuous"
  ok "P4[AC3]: curl+credential allows present exactly once per push-capable file AND mirror, after each blocking baseline, absent elsewhere; no blanket curl / second host / token-shaped literal — four mutant controls rejected, each by the leg it names (locality, ORDER past the baseline, duplicate count, blanket curl)"
fi

# --- P5: floor sets superset of the pre-change snapshot (HOLD) -------------------------
# Snapshot taken at test-writing time from the five sources' parsed DENY rows
# (AD-296 C02: the standalone code-pr left this table with its source — four carriers now)
# (2026-12-06, pre-C05 tip). agent-dev-deploy-pr's `git add *` / `git commit *`
# denies are EXCLUDED on purpose — P2 owns their ruling-9 flip; every other
# floor row must survive untouched.
if want p5; then
  if ! python3 - <<'PY'
import re, sys, yaml
EXPECT = {
  "agent-coord-pr": ["git checkout main*", "git * checkout main*", "git checkout * main*", "git * checkout * main*", "git switch main*", "git * switch main*", "git switch * main*", "git * switch * main*", "git update-ref*", "git * update-ref*", "git symbolic-ref*", "git * symbolic-ref*", "git branch -f main*", "git * branch -f main*", "git branch --force main*", "git * branch --force main*", "git branch -d main*", "git branch -d * main*", "git * branch -d main*", "git * branch -d * main*", "git branch -D main*", "git branch -D * main*", "git * branch -D main*", "git * branch -D * main*", "git branch -m main*", "git branch -m * main*", "git * branch -m main*", "git * branch -m * main*", "git branch -M main*", "git branch -M * main*", "git * branch -M main*", "git * branch -M * main*", "git branch -c main*", "git * branch -c main*", "git branch -c * main*", "git * branch -c * main*", "git branch -C main*", "git * branch -C main*", "git branch -C * main*", "git * branch -C * main*", "git worktree add * main*", "git * worktree add * main*", "git pull*", "git * pull*", "git merge *", "git * merge *", "git config alias*", "git * config alias*", "git * --force*", "git * -f *", "git * -P *", "git push*main*", "git * push *main*", "git * push", "git push -f*", "git push -P*", "git * push -f*", "git * push -P*"],
  "agent-board-coord-pr": ["git checkout main*", "git * checkout main*", "git checkout * main*", "git * checkout * main*", "git switch main*", "git * switch main*", "git switch * main*", "git * switch * main*", "git update-ref*", "git * update-ref*", "git symbolic-ref*", "git * symbolic-ref*", "git branch -f main*", "git * branch -f main*", "git branch --force main*", "git * branch --force main*", "git branch -d main*", "git branch -d * main*", "git * branch -d main*", "git * branch -d * main*", "git branch -D main*", "git branch -D * main*", "git * branch -D main*", "git * branch -D * main*", "git branch -m main*", "git branch -m * main*", "git * branch -m main*", "git * branch -m * main*", "git branch -M main*", "git branch -M * main*", "git * branch -M main*", "git * branch -M * main*", "git branch -c main*", "git * branch -c main*", "git branch -c * main*", "git * branch -c * main*", "git branch -C main*", "git * branch -C main*", "git branch -C * main*", "git * branch -C * main*", "git worktree add * main*", "git * worktree add * main*", "git pull*", "git * pull*", "git merge *", "git * merge *", "git config alias*", "git * config alias*", "git * --force*", "git * -f *", "git * -P *", "git push*main*", "git * push *main*", "git * push", "git push -f*", "git push -P*", "git * push -f*", "git * push -P*"],
  "agent-deploy": ["git push*main*", "git push --force*", "git push -f*", "git push * --force*", "git push * -f*"],
}
def denies(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    rows = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
    return {str(r.get("resource", "*")) for r in rows if r.get("effect") == "deny" and str(r.get("action")) == "shell"}
rc = 0
for name, expect in EXPECT.items():
    have = denies(f".rulesync/subagents/{name}.md")
    gone = [e for e in expect if e not in have]
    if gone:
        print(f"{name}: missing floor denies {gone}"); rc = 1
sys.exit(rc)
PY
  then fail "P5[AC4]: a main/force floor spelling disappeared from a -pr file (HOLD — green before and after C05; floors are never traded for new allows — AGENTS.md Hard rules)"; fi
  # Control: remove the push*main* floor from a copy — the superset logic bites.
  rc=0
  python3 - .rulesync/subagents/agent-deploy.md "$TMP/p5-nofloor.md" <<'PY' || rc=$?
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
# AD-296 C07 round-4 re-pin: the canonical floor block carries a SECOND
# `git push*main*` deny on agent-deploy (legacy row + canonical block), so the
# control must strip EVERY occurrence — leaving one would make the checker
# still see the floor and the control read vacuous for the wrong reason.
t2, n = re.subn(r"(resource: )git push\*main\*(\n\s+effect: )deny", r"\1git push-feature*\2deny", t)
if n == 0:
    print("fixture: floor row shape not found"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 - "$TMP/p5-nofloor.md" <<'PY' >/dev/null 2>&1 \
      && fail "P5 control: a copy without the git push*main* floor still passes — vacuous" || true
import re, yaml, sys
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1], encoding="utf8").read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
rows = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
have = {str(r.get("resource", "*")) for r in rows if r.get("effect") == "deny"}
sys.exit(0 if "git push*main*" in have else 1)
PY
    ok "P5 control: removing the push*main* floor reddens the snapshot comparison"
  fi
  ok "P5[AC4]: every pre-change main/force floor spelling is still a parsed deny on each of the five files (deploy-pr's ruling-9 add/commit rows owned by P2, everything else frozen)"
fi

# --- P6: pipeline-push-pr contract text ---------------------------------------------
if want p6; then
  for f in "$PPR_SRC" "$PPR_GEN"; do
    [ -f "$f" ] || fail "P6[AC6]: $f missing (harness fault)"
    grep -qF 'git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/pulls' "$f" \
      || fail "P6[AC6]: regression — $f no longer names the pinned Forgejo pulls endpoint (Forgejo prod is the PR home; a create contract that loses the endpoint cannot tell a lane where to POST)"
    grep -qF 'git.spencerslab.com/CuratedForest/SpencersLab/compare/main...' "$f" \
      || fail "P6[AC6]: $f lost the Forgejo compare-URL fallback (the never-opened-PR hand-off)"
    grep -qiE 'gh pr create[^.]{0,200}(unavailable|not installed|uninstalled|absent)|unavailable[^.]{0,160}gh pr create' "$f" \
      || fail "P6[AC6]: $f does not document the GitHub CLI create leg as UNAVAILABLE here (gh is uninstalled and the branch never lands on GitHub — doubly dead, and the contract must say so)"
    if ! python3 - "$f" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf8").read()
opt = t.find("-o ")
api = t.find("api/v1/repos/CuratedForest/SpencersLab/pulls")
assert opt >= 0 and api >= 0 and opt < api, f"push-options route must be ORDERED BEFORE the API route (option at {opt}, api at {api}) — route 3a before 3b"
PY
    then fail "P6[AC6]: $f does not order the git push-options create route BEFORE the API route (the zero-new-surface path first; the human-run probe decides which is live — G-3)"; fi
    grep -qE 'PATCH' "$f" \
      || fail "P6[AC6]: $f lacks the PR UPDATE leg (PATCH …/pulls/<n>) — push options create; the pinned API row does update/comment/close"
    grep -qE '/issues/' "$f" \
      || fail "P6[AC6]: $f lacks the comment leg (POST …/issues/<n>/comments)"
    grep -qiE 'full URL|always.?link' "$f" \
      || fail "P6[AC6]: $f lacks the always-link rule (any PR mentioned to a user, in a card comment or a RESULT, carries its full URL)"
    grep -qF 'D10' "$f" && grep -qE 'O4' "$f" \
      || fail "P6[AC6]: $f does not carry the dated cf-178 D10 correction naming cf-140 O4's contradicted premise (a Forgejo PAT exists and authenticates through git-credential-openchamber — reuse of the git credential, not a mint)"
    grep -qE 'USER-OWNED' "$f" && grep -qF 'git credential fill' "$f" && grep -qF 'PR-body.json' "$f" \
      || fail "P6[AC6]: $f lacks the USER-OWNED execution block (helper-derived TOKEN shape + PR-body.md/PR-body.json slots; push + first PR stay owner acts on a -local run)"
    grep -qF 'documented, not verified' "$f" \
      || fail "P6[AC6]: $f does not label the create path documented-not-verified until a human runs the probe"
    grep -qF 'Never report or comment a PR that was not created' "$f" \
      || fail "P6[AC6]: the standing verbatim rule 'Never report or comment a PR that was not created' was lost in the rewrite"
    # O5 stays cited, corrected not deleted (P14 map: reality is the contract now)
    grep -qE 'O5' "$f" \
      || fail "P6[AC6]: the O5 citation vanished — the split-brain paragraph is CORRECTED (Forgejo holds branch+PR+lookup), not deleted"
  done
  # No bespoke wrapper script anywhere in live sources (OQ-22: row repair, not
  # a tool). Pattern uses a character class so this suite's own bytes are no hit.
  wrapper=$(grep -rIl 'forgejo[-_]pr[.]sh' scripts/ .rulesync/ skills/ tests/ containers/ .forgejo/ .opencode/ 2>/dev/null || true)
  [ -z "$wrapper" ] || { printf '%s\n' "$wrapper" >&2; fail "P6[AC6]: a wrapper-script reference survives in live sources — OQ-22 ruled the fix is the two permission rows; no script of any shape"; }
  ok "P6[AC6]: pipeline-push-pr source+mirror carry the Forgejo contract in full (pulls endpoint, compare fallback, gh-unavailable, options-before-API, update/comment legs, always-link, D10/O4 note, USER-OWNED block, not-verified label, verbatim no-fake-PR rule, O5 kept-corrected); no wrapper-script string anywhere"
fi

# --- P7: VERIFY-pr-lane.md evidence file ----------------------------------------------
if want p7; then
  [ -f "$VERIFY" ] || fail "P7[AC7]: regression — $VERIFY is absent, and every P7 leg below reads it: the card's verify-and-report asks are answered by its before/after tables, not by prose promises"
  grep -qiE 'before' "$VERIFY" && grep -qiE 'after' "$VERIFY" \
    || fail "P7[AC7]: $VERIFY lacks the before-state AND after-state tables (EXPLORE E's rows + what this chunk changed, with anchors)"
  # AD-296 C03 scope-out: $VERIFY is the FROZEN cf-178 evidence file — its
  # file:line anchors are cf-178-era history (the collapsed carriers did not
  # exist then) and are date-exempt from the C03 rename. The live carriers'
  # anchors are graded where the tree is graded (agent-perms A11/A17, the
  # agent-deploy suite), never inside a frozen evidence doc.
  grep -qE 'agent-dev-pr\.md:[0-9]+|agent-dev-deploy-pr\.md:[0-9]+' "$VERIFY" \
    || fail "P7[AC7]: $VERIFY lacks its cf-178-era blocking-row file:line anchors (the frozen evidence file keeps its own-era anchors)"
  grep -qF 'cf-76' "$VERIFY" && grep -qE 'ruling 9|2026-12-04' "$VERIFY" && grep -qiE 'OQ-22|ruling 10' "$VERIFY" \
    || fail "P7[AC7]: $VERIFY does not name its authorities (cf-76 D7 + the 2026-12-04 precedent for the A11/S3 re-pin + ruling 9 + ruling 10/OQ-22 re-scope)"
  grep -qiE 'matcher' "$VERIFY" && grep -qiE 'probe' "$VERIFY" \
    || fail "P7[AC7]: $VERIFY lacks the matcher-probe paragraph (pipeline-smuggle finding stated, never built on — G-4)"
  grep -qiE 'push' "$VERIFY" && grep -qiE 'never|not ' "$VERIFY" \
    || fail "P7[AC7]: $VERIFY does not state plainly that no agent of this run pushed, opened or network-probed anything"
  ok "P7[AC7]: VERIFY-pr-lane.md carries before/after tables, ruling citations, blocking-row anchors, the matcher-probe finding and the no-network statement"
fi

# --- P8: the five C08 card payloads + C01's checklist law ---------------------------
if want p8; then
  cat >"$TMP/p8.py" <<'PY'
# Live arm AND every P8 control run this one checker over a directory holding the
# five card payloads (chunks/C08.md "## Tests" P8, AC1 + AC2). Messages name the
# FILE and the LEG so a control can assert the cause and not merely the exit code.
import os, re, sys

D = sys.argv[1]
CARD = sys.argv[2]
FOLLOWUP = [
    ("FOLLOW-UP-CARD-A-ddp-rule-writes.md", ["auto-tick", "impossible", "websocket-client"]),
    ("FOLLOW-UP-CARD-B-delete-checklist.md", ["load-bearing", "DELETE /api/boards/"]),
    ("FOLLOW-UP-CARD-C-upstream-filings.md", ["never filed", "0 PRs"]),
    ("FOLLOW-UP-CARD-D-rules-drift-alert.md", ["wkp_", "read", "never apply"]),
]
CONTROL = "CONTROL-CARD-pipeline-cap.md"
STD = ["Services", "Type", "Model(s)", "Lifecycle", "Human in the Loop"]
DISCLAIM = re.compile(r"orientation|not\*{0,2}\s+the list", re.I)
NEG = re.compile(r"\b(never|not|no|omit|without|forbid|absent)\b", re.I)
errs = []
texts = {}

for name in [f for f, _ in FOLLOWUP] + [CONTROL]:
    path = os.path.join(D, name)
    if not os.path.isfile(path):
        errs.append(f"{name}: file ABSENT from {D}")
        continue
    t = open(path, encoding="utf8").read()
    if not t.strip():
        errs.append(f"{name}: file is EMPTY")
        continue
    texts[name] = t
if errs:
    print("; ".join(errs)); sys.exit(1)

def row(name, label, *groups):
    # Each group must share ONE line: a stray copy of the word anywhere else in a
    # 170-line payload must not satisfy a payload-field pin (D83).
    t = texts[name]
    for group in groups:
        if not any(all(tok in ln for tok in group) for ln in t.splitlines()):
            errs.append(f"{name}: no single line carries {label} ({' + '.join(group)})")

def flat(name, required):
    t = texts[name]
    for tok in required:
        if tok not in t:
            errs.append(f"{name}: missing token {tok!r}")

# AC1 — the shared card-field shape, in every payload including the control card.
for name, _ in FOLLOWUP + [(CONTROL, [])]:
    row(name, "the destination is Inbox", ("Destination", "Inbox"))
    row(name, "parent_id carries AD-178", ("parent_id", CARD))
    row(name, "the fixes edge is drawn on the child", ("fixes", "child"))
    row(name, "the label rule is parent minus Research", ("Labels", "Research", "minus"))
    flat(name, ["Backlog", CARD, "Description"])

# AC2 — the per-card evidence tokens.
for name, extra in FOLLOWUP:
    flat(name, extra)

# AC2 — the control card's machine line, live-label law and fail-open note.
ct = texts[CONTROL]
flat(CONTROL, ["pipeline_cap: 1", "Pipelines", "get_board", "all-active", "fail-open", "ACTIVE"])
m = re.search(r"## Description \(ready to paste\).*?```\w*\n([^\n]*)\n", ct, re.S)
if not m or m.group(1).strip() != "pipeline_cap: 1":
    errs.append(f"{CONTROL}: the pasteable description does not LEAD with the machine line "
                f"`pipeline_cap: 1` (first line of its fence is {m.group(1).strip() if m else 'no fence'!r})")
labels = sorted(set(re.findall(r"Pipeline:\s+([A-Z][A-Za-z]+(?: [A-Z][A-Za-z]+)*)", ct)))
if not re.search(r"\blive\b", ct, re.I):
    errs.append(f"{CONTROL}: no live-resolution wording — the Pipelines items must be declared "
                f"live-resolved from the board, never copied from a roster")
if len(labels) >= 3 and not DISCLAIM.search(ct):
    errs.append(f"{CONTROL}: enumerates {len(labels)} Pipeline: labels {labels} with no 'orientation / not "
                f"the list to use' disclaimer — a bare roster reads as the list to hardcode")

# C01's law — the four follow-up payloads never name the checklist-creation verb.
for name, _ in FOLLOWUP:
    t = texts[name]
    if "add_checklist" in t:
        hits = [i + 1 for i, ln in enumerate(t.splitlines()) if "add_checklist" in ln]
        errs.append(f"{name}: add_checklist appears {len(hits)}x (lines {hits}) — C01's law: a follow-up "
                    f"payload never hand-creates a checklist, the board's createCard rule does")

# ...and the control card's exception is exactly two mentions, Pipelines only.
hits = [(i + 1, ln) for i, ln in enumerate(ct.splitlines()) if "add_checklist" in ln]
if len(hits) != 2:
    errs.append(f"{CONTROL}: add_checklist appears {len(hits)}x (lines {[h[0] for h in hits]}), want exactly "
                f"2 — the exception bullet and the leg order; the sanctioned case is one checklist, stated twice")
for ln_no, ln in hits:
    named = [s for s in STD if s in ln]
    if named:
        errs.append(f"{CONTROL}:{ln_no}: an add_checklist line names a standard set {named} — the exception is "
                    f"Pipelines ONLY, the five standard sets are never hand-added")
    if "Pipelines" not in ln:
        errs.append(f"{CONTROL}:{ln_no}: an add_checklist line does not name Pipelines")

# default_checked may appear only inside a never-pass-it sentence.
for i, ln in enumerate(ct.splitlines()):
    if "default_checked" not in ln:
        continue
    at = ln.find("default_checked")
    if not any(x.end() <= at for x in NEG.finditer(ln)):
        errs.append(f"{CONTROL}:{i + 1}: default_checked is not inside a 'never pass it' sentence — C01 "
                    f"removed the argument because a convenience default is an answer the human did not give")

if errs:
    print("; ".join(errs)); sys.exit(1)
print(f"p8-ok: 5 payloads; Pipeline: labels enumerated {len(labels)}, both add_checklist lines Pipelines-only")
PY
  out8=$(python3 "$TMP/p8.py" "$TICKET" "$CARD_ID" 2>&1) \
    || { printf '%s\n' "$out8" >&2; fail "P8[AC1/AC2]: regression: a C08 card payload no longer holds the shape the chunk pins (the checker named the file, the line and the leg just above; the payloads are read-only plan artefacts, so fix the payload drift, not this arm)"; }
  ok "P8[AC1/AC2]: five payloads exist and are non-empty; each carries Inbox + parent_id $CARD_ID + the fixes edge on the child + the parent-minus-Research label rule on one line each; A auto-tick/impossible/websocket-client, B load-bearing/DELETE /api/boards/, C never-filed + 0 PRs, D wkp_/read/never apply, control pipeline_cap:1 + Pipelines + get_board + all-active fail-open; C01's law holds (0 add_checklist in A-D, exactly 2 in the control card, both Pipelines-only, default_checked only in never-pass sentences)"
  note "P8 live: $out8"

  # Control 1 — the verb planted on a follow-up payload: the zero-count leg must bite.
  plant p8-addcheck
  python3 - "$TMP/p8-addcheck/FOLLOW-UP-CARD-A-ddp-rule-writes.md" <<'PY'
import sys
p = sys.argv[1]
t = open(p, encoding="utf8").read()
i = t.index("\n")
open(p, "w", encoding="utf8").write(
    t[:i] + "\n- `add_checklist(title=\"Pipelines\", items=[…])` to seed the stage list\n" + t[i:])
PY
  rc1=0; o1=$(python3 "$TMP/p8.py" "$TMP/p8-addcheck" "$CARD_ID" 2>&1) || rc1=$?
  [ "$rc1" -ne 0 ] || fail "P8 control 1: a card-A copy carrying add_checklist still passes — the C01 zero-count leg is vacuous"
  case "$o1" in
    *"FOLLOW-UP-CARD-A-ddp-rule-writes.md: add_checklist appears 1x"*) ;;
    *) fail "P8 control 1: reddened without the zero-count leg naming card A (cause: $o1) — the plant is not what was tested" ;;
  esac
  ok "P8 control 1: injecting add_checklist into a copy of card A reddens, attributed to the file and the leg"
  note "P8 c1 red: $o1"

  # Control 2 — a control-card line that hand-adds a STANDARD set name. The plant
  # swaps the title on an existing line so the count stays exactly 2: the only leg
  # that can redden it is the standard-set leg (D59 — no cause the arm does not name).
  plant p8-stdset
  python3 - "$TMP/p8-stdset/$CONTROL_FILE" <<'PY'
import sys
p = sys.argv[1]
t = open(p, encoding="utf8").read()
t2 = t.replace('add_checklist(title="Pipelines"', 'add_checklist(title="Lifecycle"', 1)
assert t2 != t, "fixture: sanctioned add_checklist(title=...) line not found"
assert t2.count("add_checklist") == 2, "fixture: the plant must leave exactly 2 add_checklist lines, so only the set-name leg can redden"
open(p, "w", encoding="utf8").write(t2)
PY
  rc2=0; o2=$(python3 "$TMP/p8.py" "$TMP/p8-stdset" "$CARD_ID" 2>&1) || rc2=$?
  [ "$rc2" -ne 0 ] || fail "P8 control 2: a control card that hand-adds the Lifecycle set still passes — the standard-set leg is vacuous"
  case "$o2" in
    *"names a standard set"*) ;;
    *) fail "P8 control 2: reddened without the standard-set leg (cause: $o2) — the plant is not what was tested" ;;
  esac
  case "$o2" in
    *"add_checklist appears"*"3x"*|*"want exactly 2"*) fail "P8 control 2: reddened on the COUNT leg, not the set-name leg (cause: $o2)" ;;
  esac
  ok "P8 control 2: a control-card copy that hand-adds a standard set name reddens on the set-name leg at unchanged count"
  note "P8 c2 red: $o2"

  # Control 3 — live-resolution wording removed, the hardcoded five left in place.
  plant p8-hardcode
  python3 - "$TMP/p8-hardcode/$CONTROL_FILE" <<'PY'
import re, sys
p = sys.argv[1]
t = open(p, encoding="utf8").read()
n1 = t.count("get_board")
t = t.replace("get_board", "list_lists")
t, n2 = re.subn(r"\blive\b", "stored", t, flags=re.I)
assert n1 and n2, f"fixture: found get_board x{n1}, live x{n2}"
# Case-insensitive on purpose: the payload heads its section with "resolve them
# LIVE", so a case-sensitive plant left that word standing and the arm stayed
# satisfied — a plant must empty the leg it claims to test.
assert not re.search(r"\blive\b", t, re.I), "fixture: a live marker survived the plant"
open(p, "w", encoding="utf8").write(t)
PY
  rc3=0; o3=$(python3 "$TMP/p8.py" "$TMP/p8-hardcode" "$CARD_ID" 2>&1) || rc3=$?
  [ "$rc3" -ne 0 ] || fail "P8 control 3: a control card with a hardcoded five-item Pipelines list and NO live-resolution wording still passes — vacuous"
  case "$o3" in
    *"missing token 'get_board'"*) ;;
    *) fail "P8 control 3: reddened without the get_board leg (cause: $o3)" ;;
  esac
  case "$o3" in
    *"no live-resolution wording"*) ;;
    *) fail "P8 control 3: reddened without the live-wording leg (cause: $o3)" ;;
  esac
  ok "P8 control 3: hardcoded list + live-resolution wording removed reddens both live legs, by name"
  note "P8 c3 red: $o3"

  # Control 4 — only the disclaimer removed: the roster leg alone.
  plant p8-roster
  python3 - "$TMP/p8-roster/$CONTROL_FILE" <<'PY'
import sys
p = sys.argv[1]
t = open(p, encoding="utf8").read()
t2 = t.replace("For orientation only (this is **not** the list to use):", "For reference:", 1)
if t2 == t:
    t2 = t.replace("orientation", "reference").replace("**not** the list to use", "the list to use")
assert "orientation" not in t2 and "not** the list" not in t2, "fixture: disclaimer wording survived"
open(p, "w", encoding="utf8").write(t2)
PY
  rc4=0; o4=$(python3 "$TMP/p8.py" "$TMP/p8-roster" "$CARD_ID" 2>&1) || rc4=$?
  [ "$rc4" -ne 0 ] || fail "P8 control 4: a five-label roster with no 'not the list to use' disclaimer still passes — the hardcoded-roster leg is vacuous"
  case "$o4" in
    *"no 'orientation / not the list to use' disclaimer"*) ;;
    *) fail "P8 control 4: reddened without the roster leg (cause: $o4)" ;;
  esac
  ok "P8 control 4: the disclaimer alone removed reddens the hardcoded-roster leg (five Pipeline: labels listed)"
  note "P8 c4 red: $o4"

  # Control 5 — default_checked with no negation ahead of it.
  plant p8-defaultchecked
  printf '%s\n' '- Set `default_checked: true` on each item so they start active.' \
    >> "$TMP/p8-defaultchecked/$CONTROL_FILE"
  rc5=0; o5=$(python3 "$TMP/p8.py" "$TMP/p8-defaultchecked" "$CARD_ID" 2>&1) || rc5=$?
  [ "$rc5" -ne 0 ] || fail "P8 control 5: an un-negated default_checked line still passes — the never-pass leg is vacuous"
  case "$o5" in
    *"not inside a 'never pass it' sentence"*) ;;
    *) fail "P8 control 5: reddened without the never-pass leg (cause: $o5)" ;;
  esac
  ok "P8 control 5: an appended un-negated default_checked line reddens the never-pass leg"
  note "P8 c5 red: $o5"

  # Control 6 — the machine line pushed off the FIRST line of the pasteable fence.
  # C06 parses that line, so a prose preamble leaves the cap silently defaulted while
  # every token in the file is still present — the only leg that can catch it is this.
  plant p8-capline
  python3 - "$TMP/p8-capline/$CONTROL_FILE" <<'PY'
import sys
p = sys.argv[1]
t = open(p, encoding="utf8").read()
t2 = t.replace("```\npipeline_cap: 1\n", "```\nOwner notes below.\npipeline_cap: 1\n", 1)
assert t2 != t, "fixture: the pasteable fence's leading machine line not found"
open(p, "w", encoding="utf8").write(t2)
PY
  rc6=0; o6=$(python3 "$TMP/p8.py" "$TMP/p8-capline" "$CARD_ID" 2>&1) || rc6=$?
  [ "$rc6" -ne 0 ] || fail "P8 control 6: a control card whose description does not LEAD with pipeline_cap: 1 still passes — the machine-line leg is vacuous"
  case "$o6" in
    *"does not LEAD with the machine line"*) ;;
    *) fail "P8 control 6: reddened without the machine-line leg (cause: $o6) — the plant is not what was tested" ;;
  esac
  ok "P8 control 6: a prose line ahead of pipeline_cap: 1 inside the paste fence reddens the machine-line leg"
  note "P8 c6 red: $o6"
fi

# --- P9: owner dossier + ask coverage + the PR envelope -----------------------------
if want p9; then
  cat >"$TMP/p9.py" <<'PY'
# Live arm AND every P9 control run this checker (chunks/C08.md "## Tests" P9,
# AC3-AC6). argv: <dir> <expected head branch>.
import json, os, re, sys

D, BRANCH = sys.argv[1], sys.argv[2]
errs = []

def read(name):
    path = os.path.join(D, name)
    if not os.path.isfile(path):
        errs.append(f"{name}: file ABSENT from {D}")
        return None
    t = open(path, encoding="utf8").read()
    if not t.strip():
        errs.append(f"{name}: file is EMPTY")
    return t

esc = read("OWNER-ESCALATIONS.md")
if esc is not None:
    for tok in ["ArgoCD", "sync", "loopFingerprint", "O4", "pipeline_cap"]:
        if tok not in esc:
            errs.append(f"OWNER-ESCALATIONS.md: missing {tok!r} — the dossier no longer covers that owner leg")
    if "git push -u origin" not in esc and "api/v1" not in esc:
        errs.append("OWNER-ESCALATIONS.md: neither push route token present ('git push -u origin' or 'api/v1')")
    if re.search(r"investigat", esc, re.I):
        errs.append("OWNER-ESCALATIONS.md: an entry says 'investigate' — C08 AC3 requires an actionable act line "
                    "(a command, a UI step, or a merge+sync) in every entry")
    # AC3 is about EVERY entry being actionable, and a token scan cannot see that: a
    # new entry with no act line would leave the five tokens standing. The shipped
    # shape is one numbered section per leg, each carrying all five parts, so the
    # counts must move together — 12/12/12/12/12/12 at authoring time.
    parts = {p: len(re.findall(r"(?m)^\*\*" + p + r"\b", esc))
             for p in ("Fact", "Evidence", "Options", "Recommendation", "The act")}
    entries = len(re.findall(r"(?m)^## \d+\. ", esc))
    if entries < 7:
        errs.append(f"OWNER-ESCALATIONS.md: only {entries} numbered legs — the plan's seven plus the "
                    f"run-generated ones are the dossier's whole point")
    if len(set(list(parts.values()) + [entries])) != 1:
        errs.append(f"OWNER-ESCALATIONS.md: the five-part act shape is broken — {entries} numbered entries "
                    f"but part counts {parts} (AC3: every entry is fact -> evidence -> options -> "
                    f"recommendation -> the act, and an entry missing its act line is exactly the "
                    f"non-actionable dossier this criterion exists to stop)")

ask = read("ASK-COVERAGE.md")
if ask is not None:
    rows = {}
    for ln in ask.splitlines():
        m = re.match(r"^\|\s*\*\*ASK-(\d)\*\*\s*\|", ln)
        if m:
            rows.setdefault(int(m.group(1)), []).append(ln)
    for n in range(1, 7):
        r = rows.get(n)
        if not r:
            errs.append(f"ASK-COVERAGE.md: no ASK-{n} row — the card description's six ask-clusters must each "
                        f"have one disposition line (AC4)")
            continue
        if len(r) > 1:
            errs.append(f"ASK-COVERAGE.md: ASK-{n} appears {len(r)}x, want one row per ask-cluster")
        if not re.search(r"C0[1-8]", r[0]):
            errs.append(f"ASK-COVERAGE.md: ASK-{n} names no chunk (C01-C08)")
    named = set(re.findall(r"C0[1-8]", ask))
    gone = [f"C0{i}" for i in range(1, 9) if f"C0{i}" not in named]
    if gone:
        errs.append(f"ASK-COVERAGE.md: never names {gone} — every chunk must be reachable from an ask")
    for tok in ["D9d", "D9e"]:
        if tok not in ask:
            errs.append(f"ASK-COVERAGE.md: the not-a-defect finding {tok} is gone (AC4 names both)")

prb = read("PR-body.md")
if prb is not None:
    for tok in ["wekan-card: AD-178", f"card={os.environ['P9_CARD']}"]:
        if tok not in prb:
            errs.append(f"PR-body.md: missing {tok!r} — C05's --body-file hand-off needs the boards card-link footer")

env = read("PR-body.json")
if env is not None:
    doc = None
    try:
        doc = json.loads(env)
    except Exception as exc:
        errs.append(f"PR-body.json: does not parse as JSON ({exc})")
    if doc is not None:
        if not isinstance(doc, dict):
            errs.append("PR-body.json: top level is not an object")
        else:
            for k in ("head", "base", "title", "body"):
                if k not in doc:
                    errs.append(f"PR-body.json: missing key {k!r} — route 3b posts this object verbatim")
            if doc.get("head") != BRANCH:
                errs.append(f"PR-body.json: head {doc.get('head')!r} != this ticket's branch {BRANCH!r} "
                            f"(a stale or renamed branch opens the wrong PR)")
            if doc.get("base") != "main":
                errs.append(f"PR-body.json: base {doc.get('base')!r}, want 'main'")
            if not str(doc.get("title", "")).strip():
                errs.append("PR-body.json: title is empty")
            if isinstance(doc.get("body"), str) and prb is not None \
                    and doc["body"].strip() != prb.strip():
                errs.append("PR-body.json: body no longer mirrors PR-body.md — route 3b posts this object "
                            "verbatim, so a drift ships a PR body the human reviewer never read (C08 AC6)")
            leak = []
            LEAK = re.compile(r"token|authorization", re.I)

            def walk(o, where):
                # Values, not only keys: the leak risk is the markdown body embedded
                # in the envelope, which a key-name scan cannot see.
                if isinstance(o, dict):
                    for k, v in o.items():
                        if LEAK.search(str(k)):
                            leak.append(f"{where} key {k!r}")
                        walk(v, f"{where}.{k}")
                elif isinstance(o, list):
                    for i, v in enumerate(o):
                        walk(v, f"{where}[{i}]")
                elif isinstance(o, str):
                    mm = LEAK.search(o)
                    if mm:
                        leak.append(f"{where} value matches {mm.group(0)!r} in "
                                    f"...{o[max(0, mm.start() - 24):mm.end() + 24]!r}")
            walk(doc, "$")
            if leak:
                errs.append("PR-body.json: credential-bearing key or value (" + "; ".join(leak) +
                            ") — the envelope carries no token and no header line; Authorization is built at "
                            "run time from git credential fill (C05)")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("p9-ok")
PY
  # cf-254 era fix (2026-12-12): the envelope belongs to the cf-178 run, and
  # the live-branch comparison only held while THIS worktree WAS cf-178's — on
  # every later ticket branch the leg reddened on its own premise (pre-existing
  # red on main@75c82a35). The durable invariant is the folder/slug/branch
  # identity law (boards: folder, worktree, branch and session share the slug):
  # expected head = $TICKET's basename minus its <yyyy>-<mm>- prefix. The
  # envelope's head must equal its OWN ticket's slug branch, so a renamed or
  # stale envelope still reddens and the check is never a typed literal.
  EXPECTED_HEAD=$(basename "$TICKET" | sed -E 's/^[0-9]{4}-[0-9]{2}-//')
  BRANCH=$(git rev-parse --abbrev-ref HEAD)
  [ "$BRANCH" = "$EXPECTED_HEAD" ] && printf 'note: P9 head-check running on the cf-178 branch itself (live branch equals the derived slug)\n' >&2
  P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TICKET" "$EXPECTED_HEAD" \
    || fail "P9[AC3/AC4/AC5/AC6]: regression: the owner dossier, the ask-coverage table or the PR envelope no longer holds the shape C08 pins (head is compared against the ticket-slug branch derived from $TICKET — the folder/branch identity law — never a typed literal; the payloads are read-only plan artefacts, so fix the artefact drift, not this arm)"
  ok "P9[AC3/AC4/AC5/AC6]: OWNER-ESCALATIONS.md carries ArgoCD/sync + loopFingerprint + the push-route token + O4 + pipeline_cap, no 'investigate' entry, and the five-part fact->evidence->options->recommendation->act shape on every numbered leg; ASK-COVERAGE.md has exactly six ASK rows, each naming a chunk, C01-C08 all reachable, D9d + D9e present; PR-body.md carries the 'wekan-card: AD-178' + 'card=$CARD_ID' footer; PR-body.json parses with head=$EXPECTED_HEAD (derived from the ticket folder, cf-254 era fix), base=main, non-empty title, body mirroring PR-body.md and no token/Authorization in any key OR value"

  # Control 1 — the footer line deleted: C05's hand-off shape must bite.
  plant p9-footer
  python3 - "$TMP/p9-footer/PR-body.md" <<'PY'
import sys
p = sys.argv[1]
lines = open(p, encoding="utf8").read().splitlines(True)
kept = [l for l in lines if "wekan-card:" not in l]
assert len(lines) - len(kept) == 1, f"fixture: expected exactly one footer line, removed {len(lines) - len(kept)}"
open(p, "w", encoding="utf8").write("".join(kept))
PY
  rc9a=0; o9a=$(P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TMP/p9-footer" "$EXPECTED_HEAD" 2>&1) || rc9a=$?
  [ "$rc9a" -ne 0 ] || fail "P9 control 1: a PR-body.md with the card-link footer deleted still passes — the footer pin is vacuous"
  case "$o9a" in
    *"wekan-card: AD-178"*) ;;
    *) fail "P9 control 1: reddened without the footer leg (cause: $o9a)" ;;
  esac
  ok "P9 control 1: deleting the footer line reddens, naming the missing 'wekan-card: AD-178' token"
  note "P9 c1 red: $o9a"

  # Control 2 — a header key added to the envelope.
  plant p9-header
  python3 - "$TMP/p9-header/PR-body.json" <<'PY'
import json, sys
p = sys.argv[1]
doc = json.load(open(p, encoding="utf8"))
doc["headers"] = {"Authorization": "PLACEHOLDER-NOT-A-CREDENTIAL"}
json.dump(doc, open(p, "w", encoding="utf8"))
PY
  rc9b=0; o9b=$(P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TMP/p9-header" "$EXPECTED_HEAD" 2>&1) || rc9b=$?
  [ "$rc9b" -ne 0 ] || fail "P9 control 2: a PR-body.json carrying an Authorization header still passes — the leak scan is vacuous"
  case "$o9b" in
    *"credential-bearing key or value"*) ;;
    *) fail "P9 control 2: reddened without the leak leg (cause: $o9b)" ;;
  esac
  case "$o9b" in
    *"key 'Authorization'"*) ;;
    *) fail "P9 control 2: the leak was not attributed to the header key (cause: $o9b)" ;;
  esac
  ok "P9 control 2: an added headers.Authorization key reddens, attributed to the key"
  note "P9 c2 red: $o9b"

  # Control 3 — the leak hidden in a VALUE only, with every key clean: the leg the
  # keys-only scan would have missed. The same line goes into the PR-body.md copy so
  # the body-mirror leg stays satisfied and the value leg is the only one that can
  # answer — a plant that reddens two legs proves neither (D59).
  plant p9-value
  python3 - "$TMP/p9-value/PR-body.json" "$TMP/p9-value/PR-body.md" <<'PY'
import json, sys
pj, pm = sys.argv[1], sys.argv[2]
leak = "\n\nAuthorization: PLACEHOLDER-NOT-A-CREDENTIAL\n"
doc = json.load(open(pj, encoding="utf8"))
doc["body"] += leak
json.dump(doc, open(pj, "w", encoding="utf8"))
with open(pm, "a", encoding="utf8") as fh:
    fh.write(leak)
PY
  rc9c=0; o9c=$(P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TMP/p9-value" "$EXPECTED_HEAD" 2>&1) || rc9c=$?
  [ "$rc9c" -ne 0 ] || fail "P9 control 3: a token string buried in the body value still passes — the scan reads keys only"
  case "$o9c" in
    *"value matches 'Authorization'"*) ;;
    *) fail "P9 control 3: the leak was not attributed to a VALUE (cause: $o9c)" ;;
  esac
  case "$o9c" in
    *"no longer mirrors"*) fail "P9 control 3: the plant also broke the body-mirror leg, so its red is not isolated (cause: $o9c)" ;;
  esac
  ok "P9 control 3: a leak inside the embedded body value (all keys clean, mirror intact) reddens the value leg alone"
  note "P9 c3 red: $o9c"

  # Control 4 — head moved off the live branch: the pin is the branch, not a literal.
  plant p9-head
  python3 - "$TMP/p9-head/PR-body.json" "$EXPECTED_HEAD" <<'PY'
import json, sys
p, branch = sys.argv[1], sys.argv[2]
doc = json.load(open(p, encoding="utf8"))
doc["head"] = branch + "-stale"
json.dump(doc, open(p, "w", encoding="utf8"))
PY
  rc9d=0; o9d=$(P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TMP/p9-head" "$EXPECTED_HEAD" 2>&1) || rc9d=$?
  [ "$rc9d" -ne 0 ] || fail "P9 control 4: a PR-body.json whose head is not the current branch still passes — the head pin is vacuous"
  case "$o9d" in
    *"!= this ticket's branch"*) ;;
    *) fail "P9 control 4: reddened without the head leg (cause: $o9d)" ;;
  esac
  ok "P9 control 4: moving head off the live branch reddens the head leg"
  note "P9 c4 red: $o9d"

  # Control 5 — one ask-cluster row deleted: AC4's six-cluster census leg. Without
  # this plant the "0 missing rows" green would be an uncalibrated zero (D81).
  plant p9-askrow
  python3 - "$TMP/p9-askrow/ASK-COVERAGE.md" <<'PY'
import sys
p = sys.argv[1]
lines = open(p, encoding="utf8").read().splitlines(True)
kept = [l for l in lines if not l.startswith("| **ASK-4**")]
assert len(lines) - len(kept) == 1, f"fixture: expected exactly one ASK-4 row, removed {len(lines) - len(kept)}"
open(p, "w", encoding="utf8").write("".join(kept))
PY
  rc9e=0; o9e=$(P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TMP/p9-askrow" "$EXPECTED_HEAD" 2>&1) || rc9e=$?
  [ "$rc9e" -ne 0 ] || fail "P9 control 5: an ASK-COVERAGE.md missing an entire ask-cluster row still passes — the six-row census is vacuous"
  case "$o9e" in
    *"no ASK-4 row"*) ;;
    *) fail "P9 control 5: reddened without the six-row census leg (cause: $o9e) — the plant is not what was tested" ;;
  esac
  ok "P9 control 5: deleting the ASK-4 row reddens, and the message names the missing cluster"
  note "P9 c5 red: $o9e"

  # Control 6 — an act line turned back into "investigate": AC3's banned-wording leg,
  # the one that makes the arm's measured zero trustworthy.
  plant p9-investigate
  python3 - "$TMP/p9-investigate/OWNER-ESCALATIONS.md" <<'PY'
import sys
p = sys.argv[1]
t = open(p, encoding="utf8").read()
t2 = t.replace("**The act.** On the cf-140 record", "**The act.** Investigate the cf-140 record", 1)
assert t2 != t, "fixture: entry 4's act line not found"
open(p, "w", encoding="utf8").write(t2)
PY
  rc9f=0; o9f=$(P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TMP/p9-investigate" "$EXPECTED_HEAD" 2>&1) || rc9f=$?
  [ "$rc9f" -ne 0 ] || fail "P9 control 6: a dossier act line that says 'investigate' still passes — AC3's wording ban is vacuous"
  case "$o9f" in
    *"an entry says 'investigate'"*) ;;
    *) fail "P9 control 6: reddened without the AC3 wording leg (cause: $o9f) — the plant is not what was tested" ;;
  esac
  ok "P9 control 6: rewriting one act line to 'Investigate …' reddens the AC3 non-actionable-wording leg"
  note "P9 c6 red: $o9f"

  # Control 7 — a dossier entry losing its act line: the shape leg, which the token
  # scan alone cannot cover because all five pinned tokens live in other entries.
  plant p9-actline
  python3 - "$TMP/p9-actline/OWNER-ESCALATIONS.md" <<'PY'
import sys
p = sys.argv[1]
lines = open(p, encoding="utf8").read().splitlines(True)
kept = [l for l in lines if not l.startswith("**Recommendation.** (c). D10")]
assert len(lines) - len(kept) == 1, f"fixture: expected one entry-4 recommendation line, removed {len(lines) - len(kept)}"
open(p, "w", encoding="utf8").write("".join(kept))
PY
  rc9g=0; o9g=$(P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TMP/p9-actline" "$EXPECTED_HEAD" 2>&1) || rc9g=$?
  [ "$rc9g" -ne 0 ] || fail "P9 control 7: a dossier entry with a missing part still passes — the five-part shape leg is vacuous"
  case "$o9g" in
    *"five-part act shape is broken"*) ;;
    *) fail "P9 control 7: reddened without the shape leg (cause: $o9g) — the plant is not what was tested" ;;
  esac
  ok "P9 control 7: dropping one entry's Recommendation part reddens the five-part shape leg"
  note "P9 c7 red: $o9g"

  # Control 8 — the envelope body drifting from the reviewed markdown.
  plant p9-bodydrift
  python3 - "$TMP/p9-bodydrift/PR-body.json" <<'PY'
import json, sys
p = sys.argv[1]
doc = json.load(open(p, encoding="utf8"))
assert "wekan-card: AD-178" in doc["body"], "fixture: body does not mirror the footer today"
doc["body"] = doc["body"].replace("wekan-card: AD-178", "wekan-card: AD-999", 1)
json.dump(doc, open(p, "w", encoding="utf8"))
PY
  rc9h=0; o9h=$(P9_CARD="$CARD_ID" python3 "$TMP/p9.py" "$TMP/p9-bodydrift" "$EXPECTED_HEAD" 2>&1) || rc9h=$?
  [ "$rc9h" -ne 0 ] || fail "P9 control 8: a PR-body.json whose body differs from PR-body.md still passes — the mirror pin is vacuous"
  case "$o9h" in
    *"body no longer mirrors PR-body.md"*) ;;
    *) fail "P9 control 8: reddened without the mirror leg (cause: $o9h) — the plant is not what was tested" ;;
  esac
  ok "P9 control 8: editing one token inside the envelope body reddens the mirror leg"
  note "P9 c8 red: $o9h"
fi

# --- P10: the TypeScript lane has no CI route (D82's unrouted floor) -----------------
if want p10; then
  cat >"$TMP/p10.py" <<'PY'
# Live arm AND every control run this checker (chunks/C08.md brief, D82).
# argv: <calibration path> <workflow file>...; env P10_PKG names the package.json to
# test for a script-based route.
# The pinned fact is today's: no CI workflow runs the TypeScript lane, so nothing
# routes an agent to it and no red in it can ever fail a build. A red here means a
# workflow HAS gained the route — the fix for the unrouted floor — and the arm must
# then be updated to pin the new routing in the same commit, never deleted.
import json, os, re, sys

PAT = re.compile(r"node\s+--test")

def hits(path):
    out = []
    with open(path, encoding="utf8", errors="replace") as fh:
        for i, ln in enumerate(fh, 1):
            if PAT.search(ln):
                out.append(f"{path}:{i}: {ln.strip()}")
    return out

calib, workflows = sys.argv[1], sys.argv[2:]
suites = sorted(os.path.join(r, f) for r, _d, fs in os.walk(calib) for f in fs if f.endswith(".test.ts"))
if not suites:
    print(f"P10: VACUOUS — {calib} holds no .test.ts files, so the lane this arm says is unrouted does not exist here")
    sys.exit(3)
# The blind spot of a workflow-text scan: a lane can also be routed through a package
# script, and then the runner command never appears in any YAML. A `test` script here
# means the zero below is no longer sufficient evidence, so the arm says so.
pkg = os.environ.get("P10_PKG", "")
if pkg and os.path.isfile(pkg):
    with open(pkg, encoding="utf8") as fh:
        try:
            scripts = json.load(fh).get("scripts", {})
        except ValueError as exc:
            print(f"P10: VACUOUS — {pkg} does not parse ({exc}), so no script-route verdict is possible")
            sys.exit(3)
    if scripts.get("test"):
        print(f"P10: STALE PIN — {pkg} now defines a `test` script, so the TypeScript lane may be "
              f"routed by a runner command this YAML scan cannot see. Update this arm in the same "
              f"commit to pin what that script runs and whether a workflow calls it; never delete it.")
        sys.exit(1)
cal = []
if os.path.isfile(calib):
    cal = hits(calib)
else:
    for root, _dirs, files in os.walk(calib):
        for f in sorted(files):
            cal += hits(os.path.join(root, f))
if not cal:
    print(f"P10: VACUOUS — {PAT.pattern!r} matched 0 lines under {calib}, so its zero would prove nothing "
          f"(D81: a count is trusted only after a known non-zero reproduces)")
    sys.exit(3)
if not workflows:
    print("P10: VACUOUS — no workflow files were passed to scan")
    sys.exit(3)
bad = []
for w in workflows:
    bad += hits(w)
if bad:
    print(f"P10: {len(bad)} 'node --test' line(s) across {len(workflows)} workflows (calibration: "
          f"{len(cal)} hits under {calib}):\n  " + "\n  ".join(bad))
    sys.exit(1)
print(f"p10-ok: {len(suites)} .test.ts suites unrouted, 0 'node --test' in {len(workflows)} workflows, "
      f"calibrated on {len(cal)} hits under {calib}")
PY
  WF=()
  # The 2026-12-09 GitHub Actions retirement moved the GitHub fleet to the
  # inert .github_old/ archive; both roots stay scanned — the live schedulable
  # set (.forgejo) is the floor's subject, the archive belt-catches a restored
  # or copied-in runner line before it can reach a schedulable dir.
  for d in .github_old/workflows .forgejo/workflows; do
    for f in "$d"/*.yaml "$d"/*.yml; do
      [ -e "$f" ] && WF+=("$f")
    done
  done
  # An empty or tiny file list would make the zero meaningless (F27's false pass).
  [ "${#WF[@]}" -ge 10 ] \
    || fail "P10: harness fault — only ${#WF[@]} workflow files found under .github_old/workflows and .forgejo/workflows; the arm would grade a near-empty set and report a false green"
  out10=$(P10_PKG=package.json python3 "$TMP/p10.py" "$TS_LANE" "${WF[@]}" 2>&1) \
    || { printf '%s\n' "$out10" >&2; fail "P10[D82 unrouted floor]: STALE PIN, not a passing suite — a .forgejo workflow (or an archived .github_old one) now runs 'node --test', or package.json gained a test script, so the TypeScript lane has (or claims) a CI route. That is the fix D82 asked for, not damage: update this arm IN THE SAME COMMIT to pin which workflow runs the lane and to assert the lane is gated, and never delete the arm to silence it."; }
  ok "P10[D82]: the TypeScript lane ($TS_LANE) has no CI route — ${out10}; a future red here prints the update this arm needs, it is never a dismissal"
  note "P10 live: ${out10}"

  # Control 1 — a workflow copy given a node --test step: the same checker bites.
  mkdir -p "$TMP/p10-wf"
  python3 - .forgejo/workflows/rulesync.yaml "$TMP/p10-wf/mutant.yaml" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src, encoding="utf8").read()
step = "\n      - run: node --test tests/opencode/*.test.ts\n"
i = t.index("\n")
open(dst, "w", encoding="utf8").write(t[:i] + step + t[i:])
PY
  rc10a=0; o10=$(python3 "$TMP/p10.py" "$TS_LANE" "$TMP/p10-wf/mutant.yaml" 2>&1) || rc10a=$?
  [ "$rc10a" -ne 0 ] || fail "P10 control 1: a workflow carrying a 'node --test' step still passes — the routing scan is vacuous"
  case "$o10" in
    *"$TMP/p10-wf/mutant.yaml"*) ;;
    *) fail "P10 control 1: the output does not name the mutated workflow (cause: $o10)" ;;
  esac
  ok "P10 control 1: a workflow copy with a 'node --test' step reddens, naming the file and line"
  note "P10 c1 red: ${o10}"

  # Control 2 — the D81 vacuity floor on the calibration leg: a directory that HAS a
  # TypeScript lane but no line the pattern can match. It must carry a .test.ts file,
  # or the newer no-suite floor answers first and the control proves nothing.
  mkdir -p "$TMP/p10-empty-calib"
  printf 'export const x = 1\n' >"$TMP/p10-empty-calib/lane.test.ts"
  rc10b=0; o10b=$(python3 "$TMP/p10.py" "$TMP/p10-empty-calib" "${WF[@]}" 2>&1) || rc10b=$?
  [ "$rc10b" -eq 3 ] \
    || fail "P10 control 2: a zero-hit calibration set returned $rc10b instead of 3 — the D81 vacuity floor does not fire, so a typo'd pattern would report a green zero"
  case "$o10b" in
    *"matched 0 lines"*) ;;
    *) fail "P10 control 2: exit 3 came from somewhere other than the calibration leg (cause: $o10b) — the control would pass for the wrong reason" ;;
  esac
  ok "P10 control 2: a zero-hit calibration set refuses to grade (exit 3), so this arm can never report an uncalibrated zero"
  note "P10 c2 red: ${o10b}"

  # Control 3 — the calibration root itself is the lane: point it at a directory with
  # no .test.ts files and the arm must refuse rather than certify an empty lane.
  mkdir -p "$TMP/p10-nolane"
  printf 'node --test whatever\n' >"$TMP/p10-nolane/notes.md"
  rc10c=0; o10c=$(python3 "$TMP/p10.py" "$TMP/p10-nolane" "${WF[@]}" 2>&1) || rc10c=$?
  [ "$rc10c" -eq 3 ] \
    || fail "P10 control 3: a calibration root holding no .test.ts files returned $rc10c — the arm would certify a lane that is not there"
  case "$o10c" in
    *"holds no .test.ts files"*) ;;
    *) fail "P10 control 3: exit 3 came from somewhere other than the no-suite floor (cause: $o10c)" ;;
  esac
  ok "P10 control 3: a calibration root with no .test.ts files refuses to grade (exit 3)"
  note "P10 c3 red: ${o10c}"

  # Control 4 — the route the YAML scan cannot see: a package.json 'test' script means
  # the workflow zero is no longer sufficient, and the arm must say so rather than
  # report a green it can no longer support.
  python3 - package.json "$TMP/p10-pkg.json" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1], encoding="utf8"))
doc.setdefault("scripts", {})["test"] = "node --test tests/opencode/*.test.ts"
json.dump(doc, open(sys.argv[2], "w", encoding="utf8"), indent=1)
PY
  rc10d=0; o10d=$(P10_PKG="$TMP/p10-pkg.json" python3 "$TMP/p10.py" "$TS_LANE" "${WF[@]}" 2>&1) || rc10d=$?
  [ "$rc10d" -ne 0 ] || fail "P10 control 4: a package.json carrying a 'test' script still passes — the script-route blind spot is unpinned"
  case "$o10d" in
    *"defines a \`test\` script"*) ;;
    *) fail "P10 control 4: reddened without the script-route leg (cause: $o10d) — the plant is not what was tested" ;;
  esac
  ok "P10 control 4: a package.json 'test' script reddens the script-route leg (the YAML scan's blind spot)"
  note "P10 c4 red: ${o10d}"
fi

printf 'PASS: cf-178 C05 -pr-lane permissions + C08 card/dossier/envelope + TS routing checks (%d ok)\n' "$checks"
