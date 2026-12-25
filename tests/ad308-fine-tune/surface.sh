#!/usr/bin/env bash
# AD-308 directive pins — the three 2026-12-18 owner directives into the
# boards doctrine (2026/2026-12-ad-308-chore-fine-tune, C01 chunk Tests item 1).
#
# Pins C01.md "## Tests" t1..t5: windowed pins over
# .rulesync/skills/boards/SKILL.md + .opencode/skills/boards/SKILL.md twins
# (cf96/ad-273 house style), plus the two companion sources
# (agents-role-dependency, agent-board) and their mirrors. t6 pins C02's
# permission surface: the two origin/main catch-up tail rows on the five
# git-carrying sources and their mirrors, with the floor-neighborhood parity.
#
# AC trace: t1[AC1 — the unset-Interactive default flips to `Async` governs in
# both twins; no `Real Time` governs anywhere] t2[AC1/AC2 HOLD — the three-mode
# consequence set and `No mode cancels a pipeline gate` survive the flip; the
# flip must not thin the mode descriptions] t3[AC7 — the Provider filtering
# section and the spawn contract carry the dated reconciler-assumes-`Provider:
# Local` carve with the ask-on-unlabeled anchors (`ask-on-unlabeled`,
# RECOMMENDED, manual, which provider) intact] t4[AC8 — the update-processing
# stamp pairs `set_card_custom_field` with `Interactive`=`None` +
# `Model Map`=`Easy` in the sweep paragraph (AD-377 C02: the field renamed
# Difficulty -> Model Map), the Follow-up cards section names
# the stamp, the Post-plan write-back section stays stamp-free (c28
# neighborhood), and the word-trap negatives hold: no cf259 literal, no
# t10-ban match, no c21 banned strays] t5[AC9 — the companion cites land in
# agents-role-dependency + agent-board, source and mirror each].
# t6[AC1/AC2/AC6 — the two origin/main tail allow rows sit immediately after
# the C13 pair on all five git-carrying sources and their mirrors, and the
# canonical floor block stays byte-identical across the carriers (A25 remains
# the family authority; this is the suite's own neighborhood pin)].
#
# Red posture: t1/t3/t4-positive/t5 DESIGNED RED at authoring 2026-12-18 —
# the code has not landed (C01 dev precedes the green run; the run's first PR
# carries them as expected-red). t2 is a HOLD arm, GREEN at authoring (the
# mode set is today's text). t6-positive DESIGNED RED at authoring 2026-12-18
# (C02 dev precedes the green run); t6's floor-parity leg is a HOLD arm, GREEN
# at authoring (the floor is not edited — the tail rows are appended after it).
# Every negative arm (t1 Real-Time-governs absence,
# t4 cf259/ban/strays/write-back absence) is GREEN at authoring and HOLDs —
# each has a plant teeth proving the checker bites.
#
# Usage:
#   bash tests/ad308-fine-tune/surface.sh        # t1..t6, first fail exits
#   bash tests/ad308-fine-tune/surface.sh t3     # one arm (adjudication)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD=".rulesync/skills/boards-kickoff/SKILL.md"
BDG=".opencode/skills/boards-kickoff/SKILL.md"
RECON=".rulesync/skills/boards-reconcile/SKILL.md"
PICK=".rulesync/skills/boards-pickup/SKILL.md"
PICK_GEN=".opencode/skills/boards-pickup/SKILL.md"
RECON_GEN=".opencode/skills/boards-reconcile/SKILL.md"
DEP=".rulesync/skills/agents-role-dependency/SKILL.md"
DEPG=".opencode/skills/agents-role-dependency/SKILL.md"
AB=".rulesync/subagents/agent-board.md"
ABG=".opencode/agents/agent-board.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-6]$ ]] || fail "unknown check id '$a' (expected t1..t6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

TMP=$(mktemp -d /tmp/opencode/ad308-fine-tune-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# Section + window helpers (same engine as tests/cf96-coord / tests/boards-deps).
cat >"$TMP/sec.py" <<'PY'
import re, sys

def section(path, heading_pat):
    text = open(path).read()
    m = re.search(rf"(?ims)^#{{1,4}}[^\n]*{heading_pat}[^\n]*\n(.*?)(?=^#{1,4} |\Z)", text)
    return m.group(0) if m else None

def window(hay, groups, span):
    pts = []
    for gi, alts in enumerate(groups):
        found = False
        for alt in alts:
            for m in re.finditer(re.escape(alt), hay, re.I):
                pts.append((m.start(), gi)); found = True
        if not found:
            return None, [a for a in alts]
    pts.sort()
    need = len(groups)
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

# --- t1 [directive 2]: the unset-Interactive default flips to Async (AC1) ---
if want t1; then
  for f in "$BD" "$BDG"; do
    [ -f "$f" ] || fail "t1: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "t1[AC1]: $f does not state the flipped unset default — an unset field must answer \`Async\` governs (owner directive 2026-12-18, AD-308; designed red until C01 dev)"
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
if not re.search(r"(?i)An unset field is an answer:[^.]{0,20}`Async` governs", t):
    print("no 'An unset field is an answer: `Async` governs' sentence"); sys.exit(1)
if not re.search(r"(?i)unset[^.]{0,40}`?Async`?[^.]{0,20}governs", t):
    print("no windowed unset->Async-governs match"); sys.exit(1)
print("ok")
PY
    # Negative arm: the retired default wording must be gone from both twins.
    grep -qF '`Real Time` governs' "$f" \
      && fail "t1[AC1 negative]: $f still says \`Real Time\` governs the unset field — the flip is incomplete" || true
  done
  # Teeth: a reverted copy (the old wording) must trip the negative arm.
  printf '%s\n' "An unset field is an answer: \`Real Time\` governs, no card mutation." >"$TMP/t1-reverted.md"
  grep -qF '`Real Time` governs' "$TMP/t1-reverted.md" \
    || fail "t1 teeth: the reverted plant did not match the negative arm (harness fault)"
  ok "t1[AC1]: both twins state the Async unset default; the Real-Time-governs wording is gone; the reverted copy trips the negative arm"
fi

# --- t2 [directive 2 HOLD]: the flip must not thin the mode set (AC1/AC2) ----
if want t2; then
  for f in "$BD" "$BDG"; do
    [ -f "$f" ] || fail "t2: $f missing (harness fault)"
    win() { # win <tlabel> <file> <heading> <span> <group>...
      local label="$1" file="$2" heading="$3" span="$4"; shift 4
      python3 - "$TMP/sec.py" "$file" "$heading" "$span" "$@" <<'PY' || fail "$label: text pin failed (reason above)"
import sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
path, heading, span = sys.argv[2], sys.argv[3], int(sys.argv[4])
groups = [g.split("|") for g in sys.argv[5:] if g != "§"]
hay = path and open(path).read()
if heading != "FULL":
    hay = ns["section"](path, heading)
    if hay is None:
        print(f"no section heading matching {heading!r} in {path}")
        sys.exit(1)
best, why = ns["window"](hay, groups, span)
if best is None:
    print(f"needle group {why!r} absent — the landed text lacks this pinned fact")
    sys.exit(1)
if why:
    print(f"no single passage of {span} chars covers all needle groups (min span {best})")
    sys.exit(1)
print("ok")
PY
    }
    win "t2[HOLD]" "$f" "FULL" 2500 'real time' § 'notify|surfaces' § 'async' § 'pr|collected' § 'none' § 'continue|best guess' \
      || fail "t2[HOLD]: $f lost the three-mode consequence set — the Async flip must keep all three mode descriptions with their consequence words (mirrors cf96 t9)"
    grep -qF 'No mode cancels a pipeline gate' "$f" \
      || fail "t2[HOLD]: $f lost the 'No mode cancels a pipeline gate' sentence (ad-273 t9 neighborhood)"
  done
  # Teeth: a copy collapsing None into Async must redden the mode-set leg
  # (cf96 t9 teeth, locally pinned).
  printf '%s\n' "Interactive: Real Time surfaces questions; Async collects them and expects answers. There is no separate None mode — Async covers it (plant)." >"$TMP/t2-collapse.md"
  rc=0
  python3 - "$TMP/t2-collapse.md" <<'PY' || rc=$?
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
groups = [("real time", "notify", "surfaces"), ("async", "pr", "collected"), ("continue", "best guess")]
ok = all(any(a in text for a in g) for g in groups)
sys.exit(0 if ok else 1)
PY
  [ "$rc" -ne 0 ] || fail "t2 teeth: a copy collapsing None into Async passed the mode-set pin"
  ok "t2[HOLD]: both twins keep the three-mode consequence set and the no-gate-cancellation sentence; the None-collapse copy reddens"
fi

# --- t3 [directive 3]: reconciler assumes Provider Local (AC7) ---------------
if want t3; then
  for f in "$PICK" "$PICK_GEN"; do
    [ -f "$f" ] || fail "t3: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "t3[AC7]: $f does not carry the dated reconciler-assumes-Local carve with its anchors (designed red until C01 dev)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ims)^#{1,4}[^\n]*Provider filtering[^\n]*\n(.*?)(?=^#{1,4} |\Z)", text)
if not m:
    print("no Provider filtering section"); sys.exit(1)
sec = m.group(0)
if not re.search(r"(?i)reconciler[^.]{0,300}(assumes|assume)[^.]{0,80}`?Provider: Local`?|assumes `Provider: Local`", sec):
    print("the Provider filtering section does not state the reconciler assumes Provider: Local (dated AD-308 carve)"); sys.exit(1)
low = sec.lower()
for needle in ("ask-on-unlabeled", "recommended", "manual", "which provider"):
    if needle not in low:
        print(f"the section lost the {needle!r} anchor (c21/t5/t11 neighborhood)"); sys.exit(1)
print("ok")
PY
  done
  for f in "$RECON" "$RECON_GEN"; do
    [ -f "$f" ] || fail "t3: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "t3[AC7]: $f does not carry the dated reconciler-assumes-Local carve with its anchors (designed red until C01 dev)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
pm = re.search(r"(?m)^\*\*The spawn contract.*$", text)
if not pm:
    print("no spawn-contract paragraph"); sys.exit(1)
para = pm.group(0)
if "assumes `Provider: Local`" not in para:
    print("the spawn contract does not carry the assumes-Provider-Local shape"); sys.exit(1)
if not re.search(r"(?i)specific reason", para):
    print("the spawn contract does not name the specific-reason ask trigger"); sys.exit(1)
print("ok")
PY
  done
  ok "t3[AC7]: both twins carry the dated reconciler-assumes-Local carve in the Provider filtering section and the spawn contract; the ask-on-unlabeled anchors survive"
fi

# --- t4 [directive 1]: update-processing creation stamp (AC8) ----------------
if want t4; then
  for f in "$BD" "$BDG"; do
    [ -f "$f" ] || fail "t4: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "t4[AC8]: $f does not pair the stamp in the sweep paragraph / Follow-up section / write-back census (designed red until C01 dev)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
errs = []
# (1) the sweep paragraph pairs set_card_custom_field with BOTH dropdown pairs
#     in one window (the stamp leg rides the created-card content sentence).
m = re.search(r"(?m)^\*\*The renovate sweep.*$", text)
if not m:
    errs.append("no renovate-sweep paragraph")
else:
    para = m.group(0)
    toks = ["set_card_custom_field", "`Interactive`", "`None`", "`Model Map`", "`Easy`"]  # AD-377 C02: the stamp field renamed Difficulty -> Model Map
    spans = []
    for tok in toks:
        idx = para.lower().find(tok.lower())
        if idx < 0:
            errs.append(f"sweep paragraph lacks {tok!r}")
        else:
            spans.append((idx, idx + len(tok)))
    if not errs and (max(e for _, e in spans) - min(s for s, _ in spans)) > 800:
        errs.append("the stamp tokens do not cluster in one 800-char window of the sweep paragraph")
# (2) the Follow-up cards section names the update-processing stamp leg.
fm = re.search(r"(?ms)^## Follow-up cards.*?(?=^## |\Z)", text)
if not fm:
    errs.append("no Follow-up cards section")
elif "update-processing stamp" not in fm.group(0).lower():
    errs.append("the Follow-up cards section does not name the update-processing stamp")
# (3) the Post-plan write-back section stays stamp-free (c28 neighborhood).
wm = re.search(r"(?ms)^## Post-plan card write-back.*?(?=^## |\Z)", text)
if not wm:
    errs.append("no Post-plan card write-back section")
else:
    for banned in ("Interactive", "Difficulty"):
        if banned in wm.group(0):
            errs.append(f"the Post-plan write-back section gained {banned!r} (c28's window)")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("ok")
PY
    # Negative arms: no cf259 literal, no t10 ban match (cf96 t10 regex,
    # locally pinned over both board twins).
    grep -qi 'cf259' "$f" \
      && fail "t4[AC8 negative]: $f carries a cf259 option-id literal — option ids resolve live by name (F3 law)" || true
    if grep -inE 'unset[^.]{0,60}(mutates|writes back|stamps|sets the field)' "$f"; then
      fail "t4[AC8 negative]: $f matches the cf96 t10 ban — unset must not sit beside a mutation verb"
    fi
  done
  # Banned strays (c21's list) nowhere in the skill trees.
  if grep -rniE 'claimable by both|whichever claims (the )?first|either may take' .rulesync/skills .opencode/skills; then
    fail "t4[AC8 negative]: a superseded batched-round stray shape survived (c21 stray list)"
  fi
  # Teeth: (a) the ban regex bites a fabricated mutate-on-unset sentence;
  # (b) a write-back section carrying `Difficulty` reddens the census leg.
  printf '%s\n' "When the Interactive field is unset, the run mutates the card to Real Time (plant)." >"$TMP/t4-mutate.md"
  grep -qE 'unset[^.]{0,60}(mutates|writes back|stamps|sets the field)' "$TMP/t4-mutate.md" \
    || fail "t4 teeth: the mutate plant did not match the ban regex (harness fault)"
  python3 - "$BD" "$TMP/t4-wb.md" <<'PY' || fail "t4 teeth: the write-back plant could not be fabricated (harness fault)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
new = re.sub(r"(?ms)(^## Post-plan card write-back[^\n]*\n)", r"\1Difficulty stays owner-set (plant).\n", text, count=1)
assert new != text, "the plant changed nothing (harness fault)"
open(sys.argv[2], "w", encoding="utf8").write(new)
PY
  rc=0
  python3 - "$TMP/t4-wb.md" <<'PY' || rc=$?
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
wm = re.search(r"(?ms)^## Post-plan card write-back.*?(?=^## |\Z)", text)
sys.exit(0 if wm and "Difficulty" in wm.group(0) else 1)
PY
  [ "$rc" -eq 0 ] || fail "t4 teeth: the write-back plant did not trip the census leg (harness fault)"
  ok "t4[AC8]: the stamp pairs in the sweep paragraph + Follow-up section, the write-back census stays clean, and the cf259/ban/stray negatives hold (plants bite)"
fi

# --- t5 [companions]: the two cite surfaces (AC9) -----------------------------
if want t5; then
  for f in "$DEP" "$DEPG"; do
    [ -f "$f" ] || fail "t5: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "t5[AC9]: $f lacks the AD-308 creation-defaults cite (designed red until C01 dev)"
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
if "AD-308" not in t:
    print("no AD-308 marker"); sys.exit(1)
if "`Interactive` = `None`" not in t:
    # alternative shape: the defaults phrase + Easy in one window
    m = re.search(r"(?i)AD-308 creation defaults.{0,200}Easy", t, re.S)
    if not m:
        print("no Interactive=None stamp cite and no AD-308-creation-defaults+Easy window"); sys.exit(1)
print("ok")
PY
  done
  for f in "$AB" "$ABG"; do
    [ -f "$f" ] || fail "t5: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "t5[AC9]: $f lacks the AD-308 creation-defaults companion clause (designed red until C01 dev)"
import sys
t = open(sys.argv[1], encoding="utf8").read()
if "AD-308 creation defaults" not in t:
    print("no 'AD-308 creation defaults' clause"); sys.exit(1)
if "Follow-up cards" not in t:
    print("the companion clause does not cite the boards Follow-up cards stamp leg"); sys.exit(1)
print("ok")
PY
  done
  ok "t5[AC9]: agents-role-dependency + agent-board (source and mirror each) carry the AD-308 creation-defaults cites"
fi

# --- t6 [C02]: catch-up merge tail extended to the origin/main base shape ----
if want t6; then
  T6_SRC=(.rulesync/subagents/agent-coord-local.md
          .rulesync/subagents/agent-coord-pr.md
          .rulesync/subagents/agent-local-coord.md
          .rulesync/subagents/agent-board-coord-pr.md
          .rulesync/subagents/agent-deploy.md)
  T6_GEN=(.opencode/agents/agent-coord-local.md
          .opencode/agents/agent-coord-pr.md
          .opencode/agents/agent-local-coord.md
          .opencode/agents/agent-board-coord-pr.md
          .opencode/agents/agent-deploy.md)
  for f in "${T6_SRC[@]}" "${T6_GEN[@]}"; do
    [ -f "$f" ] || fail "t6[AC1]: $f missing (harness fault)"
  done
  cat >"$TMP/t6-pair.py" <<'PY'
# The two origin/main tail allow rows (owner instruction 2026-12-18, AD-308
# C02) must sit immediately after the C13 pair, in order, allow, exactly once:
# the floor's merge denies stay above them because last-match-wins makes the
# tail row the verdict for the shapes it names.
import re, sys, yaml

def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []

ANCHOR = {"action": "shell", "resource": "git merge main*", "effect": "allow"}
C13_TAIL = {"action": "shell", "resource": "git * merge main*", "effect": "allow"}
PAIR = [{"action": "shell", "resource": "git merge origin/main*", "effect": "allow"},
        {"action": "shell", "resource": "git * merge origin/main*", "effect": "allow"}]
rc = 0
for path in sys.argv[1:]:
    rows = perms(path)
    n = sum(1 for r in rows if r.get("resource") == "git merge origin/main*")
    if n != 1:
        print(f"{path}: carries {n} 'git merge origin/main*' rows, want exactly 1"); rc = 1; continue
    i = next((i for i, r in enumerate(rows) if r == ANCHOR), None)
    if i is None:
        print(f"{path}: the C13 pair anchor 'git merge main* allow' is gone"); rc = 1; continue
    if rows[i + 1:i + 2] != [C13_TAIL]:
        print(f"{path}: the C13 pair is broken at '{rows[i + 1]}' — the tail rides AFTER both of its rows"); rc = 1; continue
    if rows[i + 2:i + 4] != PAIR:
        print(f"{path}: the rows after the C13 pair are {rows[i + 2:i + 4]}, want the two origin/main allows in order"); rc = 1
sys.exit(rc)
PY
  python3 "$TMP/t6-pair.py" "${T6_SRC[@]}" "${T6_GEN[@]}" \
    || fail "t6[AC1/AC6]: the two origin/main tail allow rows are missing, misordered, misplaced or duplicated on a carrier (designed red until C02 dev: the tail extends the sanctioned catch-up to the current-base shape)"
  # Teeth: a swapped pair and a duplicated first row must both redden the
  # checker — position and multiplicity are the contract, presence alone is not.
  python3 - ".rulesync/subagents/agent-coord-pr.md" "$TMP/t6-swapped.md" "$TMP/t6-dup.md" <<'PY'
import re, sys, yaml
src = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
i = next(i for i, r in enumerate(rows)
         if r == {"action": "shell", "resource": "git merge main*", "effect": "allow"})
r1 = {"action": "shell", "resource": "git merge origin/main*", "effect": "allow"}
r2 = {"action": "shell", "resource": "git * merge origin/main*", "effect": "allow"}
def emit(dst, spliced):
    # splice at the pair's LANDED position: after both C13-pair rows
    rows[i + 2:i + 4] = spliced
    target["permissions"] = rows
    if key:
        fm["opencode"] = target
    open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
emit(sys.argv[2], [r2, r1])          # plant: the pair present but swapped
emit(sys.argv[3], [r1, r1, r2])      # plant: the first row duplicated
PY
  if python3 "$TMP/t6-pair.py" "$TMP/t6-swapped.md" >/dev/null 2>&1; then
    fail "t6 teeth: the swapped-pair plant passed the position pin (the checker cannot detect misordering)"; fi
  if python3 "$TMP/t6-pair.py" "$TMP/t6-dup.md" >/dev/null 2>&1; then
    fail "t6 teeth: the duplicated-row plant passed the multiplicity pin (the checker cannot detect a doubled row)"; fi
  # Floor-neighborhood parity (AC2 local arm): the canonical floor stays a
  # byte-identical block on the five carriers — extract each carrier's
  # contiguous git-deny run that ends where the tail allows begin and compare.
  # Fixed argument order: the four coord sources then agent-deploy (deploy
  # additionally denies the plain force forms, so its run carries the shared
  # block as an ordered subsequence). A25 remains the family authority; this
  # is the suite's own neighborhood pin.
  cat >"$TMP/t6-floor.py" <<'PY'
import re, sys, yaml

def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []

ANCHOR = {"action": "shell", "resource": "git merge main*", "effect": "allow"}
def floor_run(path):
    git = [r for r in perms(path)
           if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ")]
    ai = next((i for i, r in enumerate(git) if r == ANCHOR), None)
    if ai is None:
        print(f"{path}: the C13 pair anchor is gone"); sys.exit(1)
    if ai == 0 or git[ai - 1].get("effect") != "deny":
        print(f"{path}: the tail allows do not begin at the floor block's end"); sys.exit(1)
    j = ai - 1
    while j >= 0 and git[j].get("effect") == "deny":
        j -= 1
    run = [tuple((r.get("action"), str(r.get("resource")), r.get("effect"))) for r in git[j + 1:ai]]
    if run[-1] != ("shell", "git * push *HEAD:main*", "deny"):
        print(f"{path}: the floor run's last row is {run[-1]}, want the canonical floor's final spelling"); sys.exit(1)
    return run
paths = sys.argv[1:]
if len(paths) != 5 or not paths[4].endswith("agent-deploy.md"):
    print("t6-floor: want the four coord sources then agent-deploy, in order"); sys.exit(1)
runs = [floor_run(p) for p in paths]
if not all(r == runs[0] for r in runs[:4]):
    print("the four coord floor runs are not byte-identical"); sys.exit(1)
it = iter(runs[4])
if not all(any(d == c for d in it) for c in runs[0]):
    print("agent-deploy's floor run does not carry the shared block as an ordered subsequence"); sys.exit(1)
print("ok")
PY
  python3 "$TMP/t6-floor.py" "${T6_SRC[@]}" \
    || fail "t6[AC2]: the canonical floor block moved or diverged across the five carriers (A25 stays the family authority — a red here is real floor drift, not a tail question)"
  # Teeth: flipping one floor deny's effect must redden the parity leg.
  python3 - ".rulesync/subagents/agent-coord-local.md" "$TMP/t6-floor-plant.md" <<'PY'
import re, sys, yaml
src, dst = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(src).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode")
key = "opencode" if isinstance(outer, dict) and "permissions" in outer else None
target = outer if key else fm
rows = list(target.get("permissions") or [])
hit = next(r for r in rows
           if r.get("action") == "shell" and r.get("resource") == "git * push *HEAD:main*" and r.get("effect") == "deny")
hit["effect"] = "ask"
target["permissions"] = rows
if key:
    fm["opencode"] = target
open(dst, "w").write("---\n" + yaml.safe_dump(fm, sort_keys=False, width=10**6) + "---\n" + m.group(2))
PY
  if python3 "$TMP/t6-floor.py" "$TMP/t6-floor-plant.md" "${T6_SRC[1]}" "${T6_SRC[2]}" "${T6_SRC[3]}" "${T6_SRC[4]}" >/dev/null 2>&1; then
    fail "t6 teeth: the flipped-floor-deny plant passed the parity leg (the comparison cannot detect floor drift)"; fi
  ok "t6[AC1/AC2/AC6]: the two origin/main tail allow rows sit immediately after the C13 pair on all five sources and mirrors (swapped/duplicated plants redden); the floor block stays byte-identical across the carriers (a flipped floor deny reddens)"
fi

printf 'PASS: AD-308 directive pins (%d ok)\n' "$checks"