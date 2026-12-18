#!/usr/bin/env bash
# Standalone-agent family surface suite (AD-296 C02 rewrite, 2026-12-17).
#
# Replaces the cf-58/cf-106-era suite: the standalone family collapsed from
# eight sources (ask, planner, review, debug, code, code-pr, dev-local,
# dev-pr) to four (planner, dev, review, admin), the role skills folded
# (role-ask/role-code/role-debug deleted, role-admin added), and brief A's
# machine-local SDLC removal prepared as an owner-executed runbook.
#
# Pins chunks/C02.md "## Tests" S1-S11: file census, dev<->admin parsed
# equality with the sanctioned admin-tier delta, planner write containment,
# role-dev contract reading (cf-106 round-2 law: contract reading, not token
# grepping), role-planner's folded ask posture, the git audit, the AGENTS.md
# four-bullet + RECORD-line census, the permissions.md matrix rows, the
# question-allow rule, and the runbook.
#
# AC trace: S1[AC1 census] S2[AC3 dev/admin delta] S3[AC2 planner write
# containment] S4[AC4 role-dev] S5[AC4 role-planner] S6[git audit]
# S7[AC7 AGENTS.md] S8[AC7 matrix] S9[AC5 question] S10[AC6 runbook]
# S11[planted falsifiers].
#
# The standalone set is invariant across C02/C03/C12 (the pipeline family's
# churn never touches it), so these arms pin the END state and stay green
# through every later wave.
#
# Red posture: designed-red until C02 dev lands; falsifiers on the parse arms.
# Offline-deterministic: pure tree/parse checks. No server, no session.
#
# Usage:
#   bash tests/standalone-agents/surface.sh              # S1..S11
#   bash tests/standalone-agents/surface.sh S2 S6        # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

STANDALONE=(planner dev review admin)
RETIRED=(ask debug code code-pr dev-local dev-pr)
SRC_DIR=".rulesync/subagents"
GEN_DIR=".opencode/agents"
RDEV=".rulesync/skills/role-dev/SKILL.md"
RDEV_GEN=".opencode/skills/role-dev/SKILL.md"
RPLN=".rulesync/skills/role-planner/SKILL.md"
RPLN_GEN=".opencode/skills/role-planner/SKILL.md"
RADM=".rulesync/skills/role-admin/SKILL.md"
PERM=".rulesync/skills/agents-sync/references/permissions.md"
PERM_GEN=".opencode/skills/agents-sync/references/permissions.md"
RUNBOOK=".agents/plans/2026/2026-12-chore-agent-fleet-cleanup/2026-12-17-chore-agent-fleet-cleanup-owner-legs.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }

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

cat >"$TMP/policy.py" <<'PY'
# Last-match-wins verdict simulation (agents-sync permissions.md audit habit):
# fnmatch every rule for the action, keep the LAST matching effect. Unmatched
# stays None — a deny pin must come from a RULE, not silence.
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
    if wantg == "ask" and got not in ("ask", "deny", None):
        bad.append(f"{action} '{resource}': want ask-or-deny (blocked unattended), effective {got}")
    if wantg == "notallow" and got == "allow":
        bad.append(f"{action} '{resource}': want NOT allow, effective allow")
if bad:
    print("; ".join(bad)); sys.exit(1)
PY

# --- S1: file census — exactly the four standalone sources (AC1) ------------------------------------
if want s1; then
  for name in "${STANDALONE[@]}"; do
    [ -f "$SRC_DIR/$name.md" ] || fail "S1[AC1]: $SRC_DIR/$name.md missing (the collapsed family)"
    [ -f "$GEN_DIR/$name.md" ] || fail "S1[AC1]: orphan-free mirror $GEN_DIR/$name.md missing"
  done
  for name in "${RETIRED[@]}"; do
    [ ! -e "$SRC_DIR/$name.md" ] || fail "S1[AC1]: $SRC_DIR/$name.md survived the collapse"
    [ ! -e "$GEN_DIR/$name.md" ] || fail "S1[AC1]: orphan mirror $GEN_DIR/$name.md left behind"
  done
  ok "S1[AC1]: standalone set is exactly planner/dev/review/admin; six retirements honoured source+mirror"
fi

# --- S2: dev<->admin parsed equality with the sanctioned admin-tier delta (AC3) ---------------------
if want s2; then
  python3 - "$SRC_DIR/dev.md" "$SRC_DIR/admin.md" <<'PY' || \
    fail "S2[AC3]: dev and admin permission lists diverge beyond the sanctioned admin-tier delta — the twin law: they share every row except the admin* effect rows (deny on dev, ask on admin), order included (last-match-wins makes order part of the contract)"
import re, sys, yaml

def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []

dev, adm = perms(sys.argv[1]), perms(sys.argv[2])
def admin_rows(rows):
    # The canonical admin-tier row is `action: admin*`, `resource: '*'` — the
    # filter keys the ACTION; a resource filter matches nothing and makes the
    # delta check vacuous (defect 1, dev's C02 repair ledger).
    return [i for i, r in enumerate(rows) if str(r.get("action", "")) == "admin*"]
da, aa = admin_rows(dev), admin_rows(adm)
if len(da) != len(aa):
    print(f"admin-row count differs: dev {len(da)} vs admin {len(aa)}"); sys.exit(1)
if not da:
    print("no admin* row on either carrier — the sanctioned delta has nothing to grade"); sys.exit(1)
for i in da:
    if dev[i].get("effect") != "deny":
        print(f"dev admin row effect {dev[i].get('effect')!r}, want deny"); sys.exit(1)
for i in aa:
    if adm[i].get("effect") != "ask":
        print(f"admin agent admin row effect {adm[i].get('effect')!r}, want ask"); sys.exit(1)
rest_d = [r for i, r in enumerate(dev) if i not in da]
rest_a = [r for i, r in enumerate(adm) if i not in aa]
if rest_d != rest_a:
    j = next((j for j, (x, y) in enumerate(zip(rest_d, rest_a)) if x != y), min(len(rest_d), len(rest_a)))
    print(f"non-admin blocks differ at index {j}: {rest_d[j] if j < len(rest_d) else None} vs {rest_a[j] if j < len(rest_a) else None}"); sys.exit(1)
PY
  # One-sided edit falsifier: flipping one non-admin row in a copy reddens.
  python3 - "$SRC_DIR/admin.md" "$TMP/admin-mutated.md" <<'PY'
import sys
text = open(sys.argv[1]).read()
out = text.replace("effect: deny", "effect: ask", 1)
if out == text:
    print("no mutation anchor"); sys.exit(2)
open(sys.argv[2], "w").write(out)
PY
  [ $? -eq 0 ] || fail "S2[harness]: could not fabricate the one-sided-edit mutant"
  if python3 - "$SRC_DIR/dev.md" "$TMP/admin-mutated.md" <<'PY' >/dev/null 2>&1
import re, sys, yaml
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
dev, adm = perms(sys.argv[1]), perms(sys.argv[2])
def admin_rows(rows):
    return [i for i, r in enumerate(rows) if str(r.get("action", "")) == "admin*"]
da, aa = admin_rows(dev), admin_rows(adm)
if len(da) != len(aa): sys.exit(1)
rest_d = [r for i, r in enumerate(dev) if i not in da]
rest_a = [r for i, r in enumerate(adm) if i not in aa]
sys.exit(0 if rest_d == rest_a else 1)
PY
  then fail "S2[AC3 falsifier]: the one-sided edit passed parity — the twin arm cannot detect it"; fi
  ok "S2[AC3]: dev<->admin equal except the admin-tier delta; one-sided-edit falsifier reddens"
fi

# --- S3: planner write containment (AC2) ------------------------------------------------------------------
if want s3; then
  python3 - "$SRC_DIR/planner.md" <<'PY' || \
    fail "S3[AC2]: planner does not carry the write containment — edit allows ONLY .agents/plans/** (its own dated plan + context files), repo and generated surfaces stay denied, read allows repo-wide incl. .agents/**"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
edits = [p for p in perms if p.get("action") == "edit"]
allows = [str(p.get("resource", "")) for p in edits if p.get("effect") == "allow"]
for r in allows:
    if not r.startswith(".agents/plans"):
        print(f"planner edit allow outside .agents/plans/**: {r}"); sys.exit(1)
if not allows:
    print("no edit allow at all — planner cannot write its plan"); sys.exit(1)
if not any(str(p.get("resource", "")) in ("AGENTS.md", ".opencode/**", ".rulesync/**") and p.get("effect") == "deny" for p in edits):
    print("no explicit deny on generated surfaces"); sys.exit(1)
reads = [p for p in perms if p.get("action") == "read"]
if not any(p.get("effect") == "allow" and p.get("resource", "*") in ("*", ".") for p in reads):
    print("read is not repo-wide"); sys.exit(1)
PY
  ok "S3[AC2]: planner writes only .agents/plans/**, generated surfaces denied, read repo-wide"
fi

# --- S4: role-dev contract reading (AC4) ----------------------------------------------------------------------
if want s4; then
  for f in "$RDEV" "$RDEV_GEN"; do
    [ -f "$f" ] || fail "S4[AC4]: $f missing"
    python3 - "$f" <<'PY' || \
      fail "S4[AC4]: role-dev does not carry the folded contract — debug-as-a-mode method section, the folded code git-write census, the never-advance-main habit, push at ask, and NO affirmative load of any pipeline-role-* (cf-106 round-2 law: contract reading, not token grepping)"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
if not re.search(r"(?i)debug[^.\n]{0,60}\bmode\b|\bmode\b[^.\n]{0,60}debug", low):
    print("no debug-as-a-mode law"); sys.exit(1)
if not re.search(r"(?i)git add|commit", low):
    print("no folded git-write census"); sys.exit(1)
if not re.search(r"(?i)never[^.\n]{0,60}main|main[^.\n]{0,60}never", low):
    print("no never-advance-main habit"); sys.exit(1)
if not re.search(r"(?i)push[^.\n]{0,60}ask|ask[^.\n]{0,60}push", low):
    print("push-at-ask posture missing"); sys.exit(1)
# Affirmative load-line probe (cf-106): a mention is a prohibition when its
# clause carries a negation; only an affirmative directive breaches.
for m in re.finditer(r"`?(?:pipeline-conventions|pipeline-role-[a-z-]*)`?", text):
    clause = text[max(0, m.start() - 300):m.start()]
    if not any(n in clause.lower() for n in ("never", "not ", "no ", "avoid", "without", "forbid", "denied", "deny")):
        # A MUST-load list line is affirmative by shape.
        line_start = text.rfind("\n", 0, m.start()) + 1
        line = text[line_start:text.find("\n", m.end())]
        if re.match(r"\s*[-*]?\s*(MUST[- ]load|loads?|/pipeline)", line, re.I):
            print(f"affirmative pipeline load line: {line.strip()[:80]}"); sys.exit(1)
PY
  done
  ok "S4[AC4]: role-dev carries the folded contract (debug mode, git census, main floor, push-at-ask) with no affirmative pipeline-role load"
fi

# --- S5: role-planner folds ask's posture (AC4) ---------------------------------------------------------------
if want s5; then
  for f in "$RPLN" "$RPLN_GEN"; do
    [ -f "$f" ] || fail "S5[AC4]: $f missing"
    python3 - "$f" <<'PY' || \
      fail "S5[AC4]: role-planner does not fold ask's read-only recommendation posture — recommendations, never changes (the folded discipline the card names)"
import re, sys
low = open(sys.argv[1]).read().lower()
if not re.search(r"(?i)recommend", low):
    print("no recommendation posture"); sys.exit(1)
if not re.search(r"(?i)never (changes?|edits?|mutates?)|read-only|no (writes?|changes?)", low):
    print("no read-only/never-changes law"); sys.exit(1)
PY
  done
  ok "S5[AC4]: role-planner folds ask's recommendation-never-changes posture"
fi

# --- S6: git audit — no main-advancing allow on any of the four (AC4/git) ----------------------------------------
if want s6; then
  for name in "${STANDALONE[@]}"; do
    python3 "$TMP/policy.py" "$SRC_DIR/$name.md" \
      'shell|git push origin main|notallow' \
      'shell|git push HEAD:main|notallow' \
      'shell|git branch -B main|notallow' \
      'shell|git branch -C feature main|notallow' \
      'shell|git branch --move main|notallow' \
      'shell|git checkout -B main|notallow' \
      'shell|git merge main|notallow' \
      || fail "S6[git]: $name carries a main-advancing allow spelling — the canonical never-advance-main floor (C07) covers every git-carrying carrier"
  done
  # The push posture itself: dev/admin carry push at ask, never an allow.
  for name in dev admin; do
    python3 "$TMP/policy.py" "$SRC_DIR/$name.md" \
      'shell|git push origin feature-x|notallow' \
      'shell|git commit -m x|allow' \
      || fail "S6[git]: $name's push/commit posture drifted (push at ask or deny, commit allowed)"
  done
  ok "S6[git]: the four sources carry no main-advancing allow; dev/admin commit-allow with push blocked unattended"
fi

# --- S7: AGENTS.md four-bullet + RECORD-line census (AC7) ----------------------------------------------------------
if want s7; then
  bullets=$(grep -cE '^- `(planner|dev|review|admin)`' AGENTS.md || true)
  [ "$bullets" = 4 ] || fail "S7[AC7]: AGENTS.md carries $bullets standalone-agent bullets, want exactly four"
  grep -qE '^- `(ask|debug|code|code-pr|dev-local|dev-pr)`' AGENTS.md \
    && fail "S7[AC7]: AGENTS.md still carries a retired standalone bullet" || true
  grep -qE 'RECORD|record' AGENTS.md && grep -qE 'machine-local' AGENTS.md \
    || fail "S7[AC7]: AGENTS.md lacks the dated machine-local RECORD line for the SDLC removal (cf-160 / cf-205 C15 pattern)"
  ok "S7[AC7]: four standalone bullets, none retired, machine-local RECORD line present"
fi

# --- S8: permissions.md matrix rows (AC7) -------------------------------------------------------------------------
if want s8; then
  for f in "$PERM" "$PERM_GEN"; do
    [ -f "$f" ] || fail "S8[AC7]: $f missing"
    python3 - "$f" <<'PY' || \
      fail "S8[AC7]: the permissions.md Standalone-agents matrix does not carry exactly the four names — drift-history entries stay as dated prose, the matrix rows are the four agents"
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?ms)^#+[^\n]*Standalone[^\n]*\n.*?(?=^#+ |\Z)", text)
if not m:
    print("no Standalone agents section"); sys.exit(1)
sec = m.group(0)
rows = [l for l in sec.splitlines() if l.strip().startswith("|")]
names = set()
for l in rows:
    for n in ("planner", "dev", "review", "admin", "ask", "debug", "code-pr", "code", "dev-local", "dev-pr"):
        if re.search(r"(?<![a-z-])" + re.escape(n) + r"(?![a-z-])", l):
            names.add(n)
retired = names & {"ask", "debug", "code-pr", "dev-local", "dev-pr"}
if retired:
    print(f"matrix rows still name retired standalone agents: {sorted(retired)}"); sys.exit(1)
for n in ("planner", "dev", "review", "admin"):
    if n not in names:
        print(f"matrix lacks the {n} row"); sys.exit(1)
PY
  done
  ok "S8[AC7]: permissions.md matrix carries the four names, no retired rows"
fi

# --- S9: question allow in all four (AC5) -----------------------------------------------------------------------------
if want s9; then
  for name in "${STANDALONE[@]}"; do
    python3 - "$SRC_DIR/$name.md" <<'PY' || \
      fail "S9[AC5]: $name lacks an explicit question * allow row (repo hard rule — every agent and subagent keeps question allowed)"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in perms):
    print("no question allow row"); sys.exit(1)
PY
  done
  # Stripped-row falsifier on a copy reddens.
  python3 - "$SRC_DIR/dev.md" "$TMP/dev-noq.md" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
out = re.sub(r"\n\s*- action: question\n(?:\s*resource: [^\n]*\n)?\s*effect: allow\n", "\n", text, count=1)
if out == text:
    print("no anchor"); sys.exit(2)
open(sys.argv[2], "w").write(out)
PY
  [ $? -eq 0 ] || fail "S9[harness]: could not fabricate the stripped-question mutant"
  if python3 - "$TMP/dev-noq.md" <<'PY' >/dev/null 2>&1
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
sys.exit(0 if any(p.get("action") == "question" and p.get("effect") == "allow" for p in perms) else 1)
PY
  then fail "S9[AC5 falsifier]: the stripped copy still passed — the arm cannot detect the loss"; fi
  ok "S9[AC5]: all four carry the question allow; stripped-row falsifier reddens"
fi

# --- S10: the owner-legs runbook (AC6) ------------------------------------------------------------------------------
if want s10; then
  [ -f "$RUNBOOK" ] || fail "S10[AC6]: $RUNBOOK missing — C02 writes the machine-local removal runbook"
  grep -qE 'no agent' "$RUNBOOK" || fail "S10[AC6]: the runbook does not state that no agent run executes it"
  grep -q '18' "$RUNBOOK" && grep -q '19' "$RUNBOOK" \
    || fail "S10[AC6]: the runbook does not state the 19-vs-18 discrepancy (brief names 19, the file carries 18)"
  ids=$(grep -cE '`[0-9]+[a-z]?-[a-z-]+`|`(pipeline|dependency-mapper|docs-dev|docs-user|feature-generation|planning|review|tdd|write-code)`' "$RUNBOOK" || true)
  [ "$ids" -ge 18 ] || fail "S10[AC6]: the runbook enumerates $ids machine-local ids, want 18"
  ok "S10[AC6]: runbook present, owner-first, 18 ids + the discrepancy line"
fi

# --- S11: planted falsifiers are the parse arms' own (recorded) ---------------------------------------------------------
if want s11; then
  # S2 and S9 carry their falsifiers inline (one-sided edit, stripped question
  # row); this leg records the coverage and re-proves the census shape: the
  # six retired names are absent from BOTH trees, so a resurrection trips S1.
  for name in "${RETIRED[@]}"; do
    [ ! -e "$SRC_DIR/$name.md" ] && [ ! -e "$GEN_DIR/$name.md" ] \
      || fail "S11: $name resurrected — S1's absence census is the falsifier class for the deletion"
  done
  ok "S11: falsifier coverage recorded — S2 one-sided edit, S9 stripped question row, S1 absence census"
fi

printf 'PASS: standalone-agents checks (%d ok)\n' "$checks"