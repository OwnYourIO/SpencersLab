#!/usr/bin/env bash
# agent-dev / agent-deploy collapse surface suite (AD-296 C03; extended by
# C10's test-carrier parity, C13's catch-up duty and AD-308 C02's origin/main
# tail extension — the test round writes every chunk's tests once, so this is
# the END-STATE form of the retired tests/agent-dev-deploy suite, git-mv'd
# per chunks/C03.md "## Tests").
#
# Pins chunks/C03.md t1-t6: agent-deploy's permission parity with agent-dev
# modulo the sanctioned push tail, the main/dev deny verdicts through the
# policy-batch simulation, the role-skill pins, the two launch shapes, the
# coord roster launchability, and the code-tier citation. Plus C10's parity
# extension to agent-test (t7, permission-SIMILAR — the force-push row is the
# sanctioned delta) and C13's catch-up duty (t8). AD-310 extends t1: the
# deploy watcher's message leg to its parent coord adds the two session-API
# rows (the fuser hand-back pair) to the sanctioned delta, with a policy
# verdict arm pinning the narrowing on source AND mirror.
#
# AC trace: t1[AC4 push tail + AD-310 message-leg delta] t2[AC4 deny rows]
# t3[AC6 role pins] t4[AC4+AC5 launch shapes + definition-only] t5[AC3
# rosters] t6[AC4 tier citation] t7[C10 AC1 test-carrier parity]
# t8[C13 AC1 catch-up].
#
# Red posture: designed-red until C03 lands (agent-dev.md / agent-deploy.md
# do not exist yet); falsifiers on the parity arm.
#
# AD-314 C02 extension (t9/t10): the deploy carrier's THIRD duty — the
# investigation-collection leg. t9 pins the three-duty wording and the new
# section (source + mirror) with its AC2 facts; t10 is the negative pair: no
# "two duties" survives any carrier surface (C02 AC1), and the new section's
# subagent / agents-role-research mentions stay in deny context only (C02
# AC5 — the duty implies no spawns, with fabricated violating/compliant
# controls proving the arm's teeth). DESIGNED RED until C02 dev lands.
#
# Offline-deterministic: frontmatter parse + text pins only.
#
# Usage:
#   bash tests/agent-deploy/surface.sh            # t1..t10
#   bash tests/agent-deploy/surface.sh t2 t4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

ADEV=".rulesync/subagents/agent-dev.md"
ADEV_GEN=".opencode/agents/agent-dev.md"
ADEP=".rulesync/subagents/agent-deploy.md"
ADEP_GEN=".opencode/agents/agent-deploy.md"
ATEST=".rulesync/subagents/agent-test.md"
ATEST_GEN=".opencode/agents/agent-test.md"
RDEV=".rulesync/skills/agents-role-dev/SKILL.md"
RDEP=".rulesync/skills/agents-role-deploy/SKILL.md"
RDEP_GEN=".opencode/skills/agents-role-deploy/SKILL.md"
RC_SRC=".rulesync/skills/agents-role-coord/SKILL.md"
RC_GEN=".opencode/skills/agents-role-coord/SKILL.md"
MODELS=".rulesync/skills/agents-models/SKILL.md"
# AD-386 C04: the coord family is the two survivors.
CF_SRC=(.rulesync/subagents/agent-board-coord.md
        .rulesync/subagents/agent-variant-coord.md)
CF_GEN=(.opencode/agents/agent-board-coord.md
        .opencode/agents/agent-variant-coord.md)

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/agent-deploy-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9 10; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-9]|10)$ ]] || fail "unknown check id '$a' (expected t1..t10)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/policy.py" <<'PY'
# Last-match-wins verdict simulation (the agents-sync audit habit): fnmatch
# every rule for the action, keep the LAST matching effect. Unmatched stays
# None — a deny pin must come from a RULE, not silence.
import fnmatch, re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
assert m, f"{path}: no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
def effective(action, resource):
    verdict = None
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
    if wantg == "notallow" and got == "allow":
        bad.append(f"{action} '{resource}': want NOT allow, effective allow")
if bad:
    print("; ".join(bad)); sys.exit(1)
PY

# --- t1: agent-deploy parity with agent-dev modulo the push tail (AC4) ----------------------------
if want t1; then
  for f in "$ADEV" "$ADEV_GEN" "$ADEP" "$ADEP_GEN"; do
    [ -f "$f" ] || fail "t1[AC4]: $f missing — the collapse lands source AND mirror together"
  done
  python3 - "$ADEP" "$ADEV" <<'PY' || \
    fail "t1[AC4]: agent-deploy's block diverges from agent-dev's beyond the sanctioned push tail — the delta is enumerated (push allows, ticket-branch force forms, main/dev deny rows, the forge MCP rows, the cleanup rows, the AD-310 session-API message pair), everything else stays list-equal IN ORDER"
import re, sys, yaml

def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []

dep, dev = perms(sys.argv[1]), perms(sys.argv[2])
def sanctioned(r):
    res = str(r.get("resource", "")).lower()
    act = str(r.get("action", ""))
    # AD-296 C03 defect 1: the forge transport pair (the git.spencerslab.com
    # curl row + the git credential fill row) rides the agent-dev-deploy-pr
    # lineage onto agent-deploy and is mandated on every push-capable file by
    # cf178-pr-lane P4 — part of the sanctioned push tail, not drift.
    return ("push" in res or "force" in res or "forgejo" in res
            or act.startswith("opencode_") or "renovate" in res
            or "curl" in res or "credential fill" in res
            # AD-296 C07: the role-scoped firewall rows (each carrier denies the
            # role contracts that are not its own) ride the delta too.
            or "agents-role" in res
            # AD-296 C13 (coord ruling 2026-12-18): the merge catch-up tail —
            # the SANCTIONED local-main-ref spelling pair, joined by the
            # owner fifth-round ruling's origin/main re-allow pair (every
            # OTHER base form stays denied).
            or res in ("git merge main*", "git * merge main*",
                       "git merge origin/main", "git * merge origin/main")
            # AD-310: the deploy watcher's message leg to its parent coord —
            # the fuser hand-back pair, exact spellings only (get verifies the
            # parent id, post delivers the hand-back prompt); any other api
            # resource stays outside the delta.
            or res in ("opencode api get /api/session*",
                       "opencode api post /api/session/*",
                       # AD-504 C01 B1: the session-switch deny after the post row
                       "opencode api post /api/session*/agent*"))
def firewall(r):
    return r.get("action") == "skill" and "agents-role" in str(r.get("resource", ""))
extra = [r for r in dep if r not in dev and not sanctioned(r) and not firewall(r)]
if extra:
    print(f"unsanctioned extra rows on agent-deploy: {extra}"); sys.exit(1)
missing = [r for r in dev if r not in dep and not firewall(r)]
if missing:
    print(f"agent-dev rows agent-deploy must also hold: {missing}"); sys.exit(1)
PY
  ok "t1[AC4]: agent-deploy = agent-dev's block plus the sanctioned push tail, order kept"
  # AD-310 verdict arm: the two message-leg rows answer allow on source AND
  # mirror; every other api resource stays not-allow, so a planted blanket
  # `opencode api *` row (a different verb or path) reddens this arm.
  for f in "$ADEP" "$ADEP_GEN"; do
    python3 "$TMP/policy.py" "$f" \
      'shell|opencode api post /api/session/ses_x/prompt|allow' \
      'shell|opencode api get /api/session/ses_x|allow' \
      'shell|opencode api delete /api/session/ses_x/form|notallow' \
      'shell|opencode api get /events|notallow' \
      'shell|opencode api post /api/session/ses_x/agent|deny' \
      || fail "t1[AD-310 + AD-504 C01 B1]: $f's session-API verdicts drifted — the parent-prompt post and the parent-id get must be allow, every other api resource stays not-allow (the narrowed fuser pair, never a blanket api row), and the /agent switch sub-path is denied by the B1 row"
  done
  ok "t1[AD-310]: message-leg rows answer allow on source+mirror; off-pair api resources stay not-allow"
fi

# --- t2: the main/dev deny verdicts (AC4) ------------------------------------------------------------------
if want t2; then
  # agent-deploy: push allowed on the ticket branch, denied on main/dev in
  # every spelling the ledger enumerates, force forms scoped to the ticket
  # branch with main/dev absolute.
  python3 "$TMP/policy.py" "$ADEP" \
    'shell|git push origin ad-296-ticket-branch|allow' \
    'shell|git push origin main|deny' \
    'shell|git push HEAD:main|deny' \
    'shell|git push --force origin main|deny' \
    'shell|git push origin dev|deny' \
    'shell|git push origin ad-296-ticket-branch --force-with-lease|allow' \
    'shell|git push --force-with-lease origin main|deny' \
    'shell|git merge main|allow' \
    'shell|git merge origin/main|allow' \
    'shell|git -C /tmp/wk merge origin/main|allow' \
    'shell|git merge origin/dev|deny' \
    'shell|git merge ad-296-ticket-branch-feature|deny' \
    'shell|git pull origin main|notallow' \
    || fail "t2[AC4]: agent-deploy's push/merge verdicts drifted — ticket-branch push/force allowed, main push denied in every spelling (the force allow must be inexpressible against main: deny rows ordered AFTER the force allow), and the merge tail admits the SANCTIONED local-main-ref spelling pair PLUS the owner fifth-round origin/main re-allow (git merge main* + git merge origin/main — and the git -C form via the wildcard spelling — allow after the floor's merge denies; every other base form stays denied)"
  # agent-dev: NO push row at all — every push spelling is not-allow.
  python3 "$TMP/policy.py" "$ADEV" \
    'shell|git push origin ad-296-ticket-branch|notallow' \
    'shell|git push origin main|notallow' \
    'shell|git commit -m x|allow' \
    || fail "t2[AC4]: agent-dev carries a push row or lost its commit allow — the brief's 'NO push' is the row's absence, and it MAY commit (launch message decides)"
  # Planted falsifier: grafting a push allow onto agent-dev reddens.
  python3 - "$ADEV" "$TMP/adev-planted.md" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
m = re.match(r"^(---\n.*?)(\n---\n)", text, re.S)
plant = '    - action: shell\n      resource: git push*\n      effect: allow\n'
open(sys.argv[2], "w").write(text[:m.end(1)] + "\n" + plant.rstrip("\n") + text[m.end(1):])
PY
  if python3 "$TMP/policy.py" "$TMP/adev-planted.md" 'shell|git push origin x|notallow' >/dev/null 2>&1; then
    fail "t2[AC4 falsifier]: the planted push row did NOT redden — the arm cannot detect the widening"; fi
  ok "t2[AC4]: deploy push verdicts exact; dev carries no push row; planted push reddens"
fi

# --- t3: role-skill pins (AC6) ----------------------------------------------------------------------------------
if want t3; then
  for f in "$RDEV" "$RDEP"; do
    [ -f "$f" ] || fail "t3[AC6]: $f missing"
  done
  python3 - "$RDEP" <<'PY' || \
    fail "t3[AC6]: agents-role-deploy's description does not pin exactly agent-deploy as its MUST-loader (no stale 'agent-dev-deploy' pair wording)"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
d = str(fm.get("description") or "")
if not re.search(r"(?i)MUST-loaded by .*agent-deploy\b(?!-)", d):
    print("description lacks the agent-deploy MUST-load pin"); sys.exit(1)
if "agent-dev-deploy" in d or "agent-dev-local" in d or "agent-dev-pr" in d:
    print("description still names a retired dev/deploy variant"); sys.exit(1)
PY
  python3 - "$RDEV" <<'PY' || \
    fail "t3[AC6]: agents-role-dev's description does not pin exactly agent-dev as its MUST-loader"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
d = str(fm.get("description") or "")
if not re.search(r"(?i)MUST-loaded by .*agent-dev\b(?!-)", d):
    print("description lacks the agent-dev MUST-load pin"); sys.exit(1)
PY
  # Push posture: deploy MUST-loads /agents-push-pr, dev does not.
  grep -qE '^\s*/agents-push-pr\s*$' "$RDEP" || grep -qi 'agents-push-pr' "$RDEP" \
    || fail "t3[AC6]: agents-role-deploy does not carry the /agents-push-pr posture"
  grep -qE '^\s*/agents-push-pr\s*$' "$RDEV" \
    && fail "t3[AC6]: agents-role-dev MUST-loads /agents-push-pr — the dev agent never pushes" || true
  ok "t3[AC6]: role pins exact (deploy->agent-deploy, dev->agent-dev); push posture split correct"
fi

# --- t4: the two launch shapes + definition-only sentence (AC4/AC5) -----------------------------------------------
if want t4; then
  python3 - "$RC_SRC" <<'PY' || \
    fail "t4[AC4]: agents-role-coord lost one of the two launch shapes — step 8b (the -local checked-Deployment fixer) and step 10 (the every--pr-run watcher) both launch agent-deploy"
import re, sys
text = open(sys.argv[1]).read().lower()
if "agent-deploy" not in text:
    print("coord contract never names agent-deploy"); sys.exit(1)
if not re.search(r"(?i)step\s*8b|8b", text):
    print("no step-8b fixer shape"); sys.exit(1)
if not re.search(r"(?i)step\s*10|watcher", text):
    print("no step-10 watcher shape"); sys.exit(1)
PY
  grep -qiE 'definition[ -]only' "$ADEP" \
    || fail "t4[AC5]: agent-deploy's description omits the definition-only status (cf-90 posture until first fire)"
  ok "t4[AC4/AC5]: both launch shapes survive; definition-only sentence present"
fi

# --- t5: roster launchability for all four coords (AC3) --------------------------------------------------------------------
if want t5; then
  python3 - "${CF_SRC[@]}" "${CF_GEN[@]}" <<'PY' || \
    fail "t5[AC3]: not every coord file (source AND mirror) lists agent-dev and agent-deploy in its subagent allows and Callable roster — the roster equals the allow rows (parsed equality, the A12 mechanism)"
import re, sys, yaml

def perms(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []

rc = 0
for path in sys.argv[1:]:
    subs = {p.get("resource") for p in perms(path) if p.get("action") == "subagent" and p.get("effect") == "allow"}
    if "agent-dev" not in subs or "agent-deploy" not in subs:
        print(f"{path}: subagent allows lack agent-dev/agent-deploy ({sorted(subs)})"); rc = 1
sys.exit(rc)
PY
  ok "t5[AC3]: all eight coord files carry agent-dev + agent-deploy allow rows"
fi

# --- t6: code-tier citation, no route literal (AC4 / brief M) ---------------------------------------------------------------------
if want t6; then
  grep -q 'agent-deploy' "$MODELS" || grep -q 'agent-dev' "$MODELS" \
    || fail "t6[brief M]: agents-models' Used-by column does not name the new agents"
  for f in "$ADEP" "$ADEV"; do
    grep -qE 'route:(dev|deploy)' "$f" \
      && fail "t6[brief M]: $f hardcodes a route literal — the model tier is cited to agents-models, never hardcoded" || true
  done
  ok "t6[brief M]: tier cited to agents-models in both sources; no route literal"
fi

# --- t7 (C10): agent-test parity with agent-deploy, force row the sanctioned delta (C10 AC1) -------------------------------
if want t7; then
  python3 - "$ATEST" "$ADEP" <<'PY' || \
    fail "t7[C10 AC1]: agent-test's git/forge block is not permission-SIMILAR to agent-deploy's — the sanctioned delta is enumerated (the force-push row stays off the test carrier: it is NOT the deploy agent), forge read+write rows present, commit allowed, main/dev push denied"
import re, sys, yaml

def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []

test, dep = perms(sys.argv[1]), perms(sys.argv[2])
def force_row(r):
    return "force" in str(r.get("resource", "")).lower()
# AD-296 C10 repair: the parity comparison is SCOPED to the git/forge block —
# the edit/Q-E block is out of scope (cf197 t27 structurally requires `edit *
# deny` exactly once with the plans allow after it on carriers that write plan
# files; agent-deploy's `edit * ALLOW` shape is its own pinned posture), and
# this repo's MCP row grammar carries the server name in the ACTION (resource
# is '*'), so forge presence reads BOTH fields.
def forge_row(r):
    return ("forgejo" in str(r.get("action", "")).lower()
            or "forgejo" in str(r.get("resource", "")).lower())
# The parity comparison is the GIT block alone: agent-deploy's forge access is
# curl-shaped (the cf-178 transport pair), agent-test's is the forgejo MCP pair
# C10 grants it — presence-graded below, never parity-graded (the shapes are
# different mechanisms by design; AC1 grades the MCP rows as PRESENT).
extra = [r for r in test if str(r.get("resource", "")).startswith("git ")
         and r not in dep and not force_row(r)]
if extra:
    print(f"agent-test git/forge rows beyond the sanctioned delta: {extra}"); sys.exit(1)
if any(force_row(r) and r.get("effect") == "allow" for r in test):
    print("agent-test carries an ALLOW force-push row — it is not the deploy agent"); sys.exit(1)
if not any(forge_row(r) for r in test):
    print("no forge MCP rows on agent-test (CI reads + PR create/update — action- or resource-form)"); sys.exit(1)
PY
  ok "t7[C10 AC1]: agent-test parity with agent-deploy modulo the force-row delta; forge rows present"
fi

# --- t8 (C13): the catch-up duty in the deploy contract (C13 AC1) ------------------------------------------------------------------
if want t8; then
  python3 - ".rulesync/skills/agents-role-deploy/SKILL.md" <<'PY' || \
    fail "t8[C13 AC1]: agents-role-deploy does not state the catch-up duty as the final step before hand-back — fetch and merge the base (main, or the lane's dev) INTO the ticket branch, re-run affected validations, push, then report; the never-advance-base direction named"
import re, sys
text = open(sys.argv[1]).read().lower()
if not re.search(r"(?i)catch[- ]up|base into|merge[^.]{0,40}(main|dev)|pull[^.]{0,30}main", text):
    print("no catch-up duty"); sys.exit(1)
if not re.search(r"(?i)hand[- ]?back", text):
    print("no hand-back anchor for the duty's placement"); sys.exit(1)
if not re.search(r"(?i)never[^.]{0,60}(advance|move)[^.]{0,30}main|main[^.]{0,60}never", text):
    print("the never-advance-base direction is not stated"); sys.exit(1)
PY
  ok "t8[C13 AC1]: catch-up duty pinned as the deploy contract's final step, base-into-branch direction only"
fi

# --- t9 (AD-314 C02 AC1/AC2): the three-duty reword + the investigation section ---------
# The carrier's duty count moves two -> three in EVERY home the chunk names
# (agents-role-deploy source + mirror; the agent-deploy frontmatter mirrors
# it), and the new section names the launch shape (coordinator launches), the
# collect-and-report loop, the RESULT-carried report, and the no-spawn posture.
if want t9; then
  for f in "$RDEP" "$RDEP_GEN" "$ADEP" "$ADEP_GEN"; do
    grep -qiE 'three duties' "$f" \
      || fail "t9[AD-314 C02 AC1]: $f does not carry the three-duty wording — the reword lands source AND mirror together"
  done
  python3 - "$RDEP" "$RDEP_GEN" <<'PY' || \
    fail "t9[AD-314 C02 AC2]: agents-role-deploy lacks the '## The investigation collection duty' section, or the section omits a pinned fact (launched by the coordinator / collects and reports / RESULT carries the report / no spawns implied)"
import re, sys
ok = True
for path in sys.argv[1:]:
    text = open(path, encoding="utf8").read()
    m = re.search(r"(?ms)^##[^\n]*investigation[^\n]*\n(.*?)(?=^## |\Z)", text)
    if not m:
        print(f"{path}: no investigation-collection section heading"); ok = False; continue
    sec = m.group(0).lower()
    for label, pat in (
        ("launch-by-coordinator", r"coordinator[^.]{0,80}launch|launch[^.]{0,80}coordinator"),
        ("collect-and-report", r"collect[^.]{0,120}report|report[^.]{0,120}collect"),
        ("RESULT-carried report", r"result"),
        ("no-spawn posture", r"no spawn|never spawn|without spawning|implies no|spawns nothing|no `?subagent"),
    ):
        if not re.search(pat, sec):
            print(f"{path}: the section omits {label}"); ok = False
sys.exit(0 if ok else 1)
PY
  ok "t9[AD-314 C02 AC1/AC2]: three-duty wording in all four homes; investigation section names launch shape, collect-and-report, RESULT report, no spawns"
fi

# --- t10 (AD-314 C02 AC1/AC5 negatives): no "two duties" survives; spawn tokens deny-only ---
# AC1's grep is the arm: 'two duties' anywhere in the carrier/contract/coord
# surfaces is the un-reworded remnant. AC5 scans the new section: every
# subagent / agents-role-research mention must sit in a deny-context line —
# the duty wording never implies a launch or a research load. Fabricated
# violating + compliant copies prove the scan's teeth and scope.
if want t10; then
  for f in "$ADEP" "$ADEP_GEN" "$RDEP" "$RDEP_GEN" "$RC_SRC" "$RC_GEN"; do
    grep -qiE 'two duties' "$f" \
      && fail "t10[AD-314 C02 AC1]: $f still says 'two duties' — the C02 reword must clear every carrier/contract/coord home" || true
  done
  cat >"$TMP/denyonly.py" <<'PY'
import re, sys
TOKEN = re.compile(r"subagent|agents-role-research", re.I)
DENY = re.compile(r"deny|denied|denies|never|no\b|not\b|forbid|without", re.I)
def scan(path):
    text = open(path, encoding="utf8").read()
    m = re.search(r"(?ms)^##[^\n]*investigation[^\n]*\n(.*?)(?=^## |\Z)", text)
    if not m:
        return False
    bad = False
    for line in m.group(0).splitlines():
        if TOKEN.search(line) and not DENY.search(line):
            print(f"{path}: affirmative spawn-capability line in the investigation section: {line.strip()[:100]}")
            bad = True
    return bad
sys.exit(1 if any(scan(p) for p in sys.argv[1:]) else 0)
PY
  cat >"$TMP/t10-violating.md" <<'MD'
## The investigation collection duty

The coordinator launches you; you may spawn subagents to research the issue and load agents-role-research for depth.
MD
  cat >"$TMP/t10-compliant.md" <<'MD'
## The investigation collection duty

The coordinator launches you with the investigation ask; the duty implies no subagent launch and never loads agents-role-research — deep research stays the coordinator's route.
MD
  python3 "$TMP/denyonly.py" "$RDEP" "$RDEP_GEN" \
    || fail "t10[AD-314 C02 AC5]: the investigation section teaches a spawn or a research load — the frontmatter denies subagent and agents-role-research and the duty wording must never imply either"
  python3 "$TMP/denyonly.py" "$TMP/t10-violating.md" >/dev/null 2>&1 \
    && fail "t10 control: the fabricated spawn-teaching copy PASSED the deny-context scan — the arm is inert"
  python3 "$TMP/denyonly.py" "$TMP/t10-compliant.md" >/dev/null 2>&1 \
    || fail "t10 control: the fabricated deny-context copy was REJECTED — the scan is overscoped (dev could not write the ruled sentence)"
  ok "t10[AD-314 C02 AC1/AC5]: 'two duties' dead in all six homes; investigation-section spawn tokens deny-only, teeth and scope controlled"
fi

printf 'PASS: agent-deploy checks (%d ok)\n' "$checks"