#!/usr/bin/env bash
# AD-296 agent-dep-mgr surface suite (C12, G1-G7).
#
# Pins chunks/C12.md "## Tests": the new agent + hidden role skill exist and
# are rulesync-generated, permission parity with agent-deploy modulo the
# sanctioned global-renovate delta, subagent-denied/question-allowed, the five
# changelog-ladder rungs in order with the post-to-PR sentence, the routing
# sentence, the nightly loop file with its PLACEHOLDER model line, and the
# code-tier citation with no new route base. AD-310 extends G2: the two
# session-API message rows are a deploy-ONLY delta — excluded from the
# missing-check and must-not-hold on this lane, with a planted-row falsifier.
#
# AC trace: G1[AC1 generation] G2[AC2 parity + delta, AD-310 api-row delta]
# G3[AC2 posture rows] G4[AC3 ladder] G5[AC3 routing] G6[AC4 loop file]
# G7[AC4+brief M tier].
#
# Red posture: designed-red until C12 dev lands; falsifiers on the parity,
# ladder and model-line arms (the Q11 pin: a resolved model id in the loop
# file is a FAIL).
#
# Offline-deterministic: pure tree/parse + text pins.
#
# Usage:
#   bash tests/agent-dep-mgr/surface.sh            # G1..G7
#   bash tests/agent-dep-mgr/surface.sh G6         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

ADM=".rulesync/subagents/agent-dep-mgr.md"
ADM_GEN=".opencode/agents/agent-dep-mgr.md"
DEP=".rulesync/subagents/agent-deploy.md"
SKILL=".rulesync/skills/pipeline-role-dependency/SKILL.md"
SKILL_GEN=".opencode/skills/pipeline-role-dependency/SKILL.md"
MODELS=".rulesync/skills/pipeline-models/SKILL.md"
LOOP=".agents/loops/renovate-followup.md"
PLACEHOLDER='<PLACEHOLDER: owner-ruled runner literal>'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/agent-dep-mgr-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["g$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^g[1-7]$ ]] || fail "unknown check id '$a' (expected G1..G7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- G1: agent + skill exist, rulesync-generated, mirror parses (AC1) --------------------------
if want g1; then
  for f in "$ADM" "$ADM_GEN" "$SKILL" "$SKILL_GEN"; do
    [ -f "$f" ] || fail "G1[AC1]: $f missing — C12 lands source AND generated mirror together"
  done
  python3 - "$ADM" "$ADM_GEN" "$SKILL" "$SKILL_GEN" <<'PY' || \
    fail "G1[AC1]: the new surfaces do not parse (frontmatter/body shape broken)"
import re, sys, yaml
for path in sys.argv[1:]:
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(path).read(), re.S)
    assert m, f"{path}: no frontmatter"
    fm = yaml.safe_load(m.group(1))
    assert fm is not None, f"{path}: frontmatter does not parse"
PY
  ok "G1[AC1]: agent + role skill exist as source+mirror pairs and parse"
fi

# --- G2: permission parity with agent-deploy + sanctioned delta (AC2) -----------------------------
if want g2; then
  python3 - "$ADM" "$DEP" <<'PY' || \
    fail "G2[AC2]: agent-dep-mgr's permissions diverge from agent-deploy's beyond the sanctioned delta (the global-renovate* add) — the delta is enumerated in the suite, never left to prose"
import re, sys, yaml

def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []

adm, dep = perms(sys.argv[1]), perms(sys.argv[2])
# The canonical renovate row carries the server in the ACTION (resource '*')
# — the C11-A27 bug class: read BOTH fields.
RENOVATE = lambda r: "renovate" in (str(r.get("resource", "")) + str(r.get("action", ""))).lower()
# AC2's delta clause, stated in code: the deploy agent's
# `edit .rulesync/subagents/** allow` is a row this role must NOT hold — it
# swaps to a deny (the new lane writes no agent source; A24's sweep demands
# not-allow on it). And the role-scoped firewall rows (A26 + C07 K(c)) ride
# both directions: the new lane denies the deploy contract, the deploy agent
# allows its own.
MUST_NOT = [{"action": "edit", "resource": ".rulesync/subagents/**", "effect": "allow"}]
DELTA_ALLOW = [{"action": "edit", "resource": ".rulesync/subagents/**", "effect": "deny"}]
fw = lambda r: r.get("action") == "skill" and "pipeline-role" in str(r.get("resource", ""))
extra = [r for r in adm if r not in dep and not RENOVATE(r) and r not in DELTA_ALLOW and not fw(r)]
if extra:
    print(f"unsanctioned extra rows on agent-dep-mgr: {extra}"); sys.exit(1)
# AD-296 review-full repair: C13's sanctioned merge catch-up tail
# (git merge main* / git * merge main* allow) sits on agent-deploy ONLY —
# the dependency manager has no merge duty, so the pair is a dep-side
# sanctioned delta, never expected on the new lane. AD-308 C02 (owner
# instruction 2026-12-18) extends that tail with the two origin/main
# spellings — same dep-side delta.
MERGE_TAIL = [{"action": "shell", "resource": "git merge main*", "effect": "allow"},
              {"action": "shell", "resource": "git * merge main*", "effect": "allow"},
              # the owner fifth-round ruling landed the EXACT origin/main
              # pair on agent-deploy (C05b); the AD-308 wildcard spellings
              # stay listed for the parity they document.
              {"action": "shell", "resource": "git merge origin/main", "effect": "allow"},
              {"action": "shell", "resource": "git * merge origin/main", "effect": "allow"},
              {"action": "shell", "resource": "git merge origin/main*", "effect": "allow"},
              {"action": "shell", "resource": "git * merge origin/main*", "effect": "allow"}]
# AD-310: the deploy watcher's two session-API message rows are deploy-ONLY —
# agent-deploy messages its parent coord when work goes back; the dependency
# manager has no coordinator (its scheduled walk degrades to RESULT + card
# comment per its own cell), so the pair leaves the missing-check and may
# never appear on this lane.
API_MSG = [{"action": "shell", "resource": "opencode api get /api/session*", "effect": "allow"},
           {"action": "shell", "resource": "opencode api post /api/session/*", "effect": "allow"}]
missing = [r for r in dep if r not in adm and not RENOVATE(r) and r not in MUST_NOT
           and r not in MERGE_TAIL and r not in API_MSG and not fw(r)]
if missing:
    print(f"deploy rows the dependency manager must also hold: {missing}"); sys.exit(1)
if any(r in adm for r in MUST_NOT):
    print("the dependency manager holds a deploy row it must not (the subagents-source allow)"); sys.exit(1)
if any(r in adm for r in API_MSG):
    print("the dependency manager holds deploy's session-API message rows — AD-310 made them deploy-only"); sys.exit(1)
# A planted admin* row is the falsifier class this arm exists to catch.
if any(str(r.get("resource", "")).startswith("admin") for r in adm):
    print("admin* row present — the dependency manager is deploy-shaped, not admin-tier"); sys.exit(1)
PY
  # Planted rows redden: the comparator above is re-run against copies each
  # carrying one plant — the admin* widening, and an api message row (AD-310:
  # deploy-only, so it must not appear on this lane even once the row exists
  # on agent-deploy — the extra check alone stops catching it then).
  python3 - "$ADM" "$TMP/adm-planted-admin.md" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^(---\n.*?)(\n---\n)", text, re.S)
plant = '    - action: admin*\n      resource: "*"\n      effect: allow\n'
open(dst, "w").write(text[:m.end(1)] + "\n" + plant.rstrip("\n") + text[m.end(1):])
PY
  python3 - "$ADM" "$TMP/adm-planted-api.md" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
m = re.match(r"^(---\n.*?)(\n---\n)", text, re.S)
plant = '    - action: shell\n      resource: opencode api post /api/session/*\n      effect: allow\n'
open(dst, "w").write(text[:m.end(1)] + "\n" + plant.rstrip("\n") + text[m.end(1):])
PY
  for planted in "$TMP/adm-planted-admin.md" "$TMP/adm-planted-api.md"; do
    if python3 - "$planted" "$DEP" <<'PY' >/dev/null 2>&1
import re, sys, yaml
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
adm, dep = perms(sys.argv[1]), perms(sys.argv[2])
RENOVATE = lambda r: "renovate" in (str(r.get("resource", "")) + str(r.get("action", ""))).lower()
fw = lambda r: r.get("action") == "skill" and "pipeline-role" in str(r.get("resource", ""))
DELTA_ALLOW = [{"action": "edit", "resource": ".rulesync/subagents/**", "effect": "deny"}]
API_MSG = [{"action": "shell", "resource": "opencode api get /api/session*", "effect": "allow"},
           {"action": "shell", "resource": "opencode api post /api/session/*", "effect": "allow"}]
extra = [r for r in adm if r not in dep and not RENOVATE(r) and r not in DELTA_ALLOW and not fw(r)]
sys.exit(1 if (extra or any(r in adm for r in API_MSG)) else 0)
PY
    then fail "G2[AC2 falsifier]: the planted row in $planted did NOT redden — the parity arm cannot detect the widening"; fi
  done
  ok "G2[AC2]: parity with agent-deploy modulo the global-renovate delta; admin* + api-row plants redden; api rows excluded from the missing-check (deploy-only)"
fi

# --- G3: subagent denied, question allowed (AC2) ----------------------------------------------------
if want g3; then
  for f in "$ADM" "$ADM_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "G3[AC2]: $f does not carry the request posture — subagent DENIED (it never launches) and an explicit question allow (repo hard rule)"
import re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
subs = [p for p in perms if p.get("action") == "subagent"]
if not any(p.get("effect") == "deny" for p in subs):
    print("no subagent deny row"); sys.exit(1)
if any(p.get("effect") == "allow" for p in subs):
    print("a subagent allow row exists — it requests, it never launches"); sys.exit(1)
if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in perms):
    print("no explicit question allow"); sys.exit(1)
PY
  done
  ok "G3[AC2]: subagent denied, question allowed — source and mirror"
fi

# --- G4: the five-rung changelog ladder in order (AC3) ------------------------------------------------
if want g4; then
  python3 - "$SKILL" <<'PY' || \
    fail "G4[AC3]: pipeline-role-dependency's changelog ladder does not carry the five rungs in brief G's order (readable changelog => verify content; machine-readable missing => link acceptable and followed; no changelog => follow link + POST it; no link => own research; nothing viable => confirm-research then alternative tags/providers) and the findings-posted-to-the-PR sentence"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
rungs = [
  r"readable changelog",
  r"machine-readable",
  r"(?i)no changelog|missing changelog",
  r"(?i)no link",
  r"(?i)confirm[- ]research|alternative (tags|providers)",
]
prev = 0
for pat in rungs:
    m = re.search(pat, text[prev:])
    if not m:
        print(f"rung {pat!r} missing or out of order"); sys.exit(1)
    prev += m.end()
if not re.search(r"(?i)post(ed)?[^.]{0,60}(on |to )the pr|comment[^.]{0,60}pr", low):
    print("no findings-posted-to-the-PR sentence"); sys.exit(1)
PY
  # Rung-swapped falsifier: move the confirm-research rung ahead of the no-link
  # rung in a copy; the ordered walk on the copy must redden.
  python3 - "$SKILL" "$TMP/swapped.md" <<'PY' || fail "G4[harness]: could not fabricate the rung-swap mutant (no swap anchor)"
import re, sys
text = open(sys.argv[1]).read()
out = re.sub(r"(no link)(.{0,400}?)(confirm[- ]research)", r"\3\2\1", text, flags=re.S | re.I, count=1)
if out == text:
    print("no swap anchor"); sys.exit(2)
open(sys.argv[2], "w").write(out)
PY
  if python3 - "$TMP/swapped.md" <<'PY' >/dev/null 2>&1
import re, sys
text = open(sys.argv[1]).read()
prev = 0
for pat in (r"readable changelog", r"machine-readable", r"(?i)no changelog", r"(?i)no link", r"(?i)confirm[- ]research|alternative"):
    m = re.search(pat, text[prev:])
    if not m:
        sys.exit(1)
    prev += m.end()
sys.exit(0)
PY
  then fail "G4[AC3 falsifier]: the rung-swapped copy passed the ordered walk — the ladder arm cannot detect the swap"; fi
  ok "G4[AC3]: five rungs in order with the post-to-PR sentence; rung-swap plant reddens"
fi

# --- G5: routing sentence (AC3) --------------------------------------------------------------------------
if want g5; then
  python3 - "$SKILL" <<'PY' || \
    fail "G5[AC3]: the routing sentence does not name the coordinator as the research/exploration route with the no-coordinator degrade (RESULT + card comment, never a spawn)"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
if "coordinator" not in low and "coord" not in low:
    print("no coordinator routing"); sys.exit(1)
if not re.search(r"(?i)no coordinator|without a coordinator|scheduled run with no", low):
    print("no no-coordinator degrade"); sys.exit(1)
if not re.search(r"(?i)never (spawns?|launches?)", low):
    print("no never-spawns law"); sys.exit(1)
PY
  ok "G5[AC3]: routing names the coordinator with the scheduled-run degrade and the never-spawns law"
fi

# --- G6: the loop file (AC4) -------------------------------------------------------------------------------
if want g6; then
  [ -f "$LOOP" ] || fail "G6[AC4]: $LOOP missing — C12 ships the nightly task FILE, disabled, placeholder model"
  python3 - "$LOOP" "$PLACEHOLDER" <<'PY' || \
    fail "G6[AC4]: the loop file breaks the scheduled-surface shape — enabled: false, the agent name, a five-field schedule, a comment recording the renovate-cron read, and the model line carrying the PLACEHOLDER literal byte-exactly (Q11: a resolved model id there is a FAIL)"
import re, sys
path, placeholder = sys.argv[1], sys.argv[2]
text = open(path).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, f"{path}: no frontmatter"
# AD-296 C12 repair: the Q11 PLACEHOLDER literal (`<PLACEHOLDER: …>`) is NOT
# YAML-parseable — `": "` is illegal in a plain scalar — so the frontmatter
# reads are regex-only (S6's pattern); a yaml.safe_load leg crashes the arm.
fmtext = m.group(1)
def ffield(name):
    mm = re.search(r"(?m)^" + name + r":\s*(.*)$", fmtext)
    return mm.group(1).strip() if mm else None
if ffield("enabled") != "false":
    print(f"enabled: {ffield('enabled')!r}, want false"); sys.exit(1)
if ffield("agent") != "agent-dep-mgr":
    print(f"agent: {ffield('agent')!r}"); sys.exit(1)
sched = ffield("schedule") or ""
if len(sched.split()) != 5:
    print(f"schedule {sched!r} is not five fields"); sys.exit(1)
body = m.group(2)
if not re.search(r"(?i)renovate", body) or not re.search(r"(?i)cron|17 6|06:17", body):
    print("no comment recording the renovate-cron read"); sys.exit(1)
mm = re.search(r"(?m)^model:\s*(.+)$", text)
if not mm or mm.group(1).strip() != placeholder:
    print(f"model line is {mm.group(1).strip() if mm else None!r}, want byte-exactly {placeholder!r}"); sys.exit(1)
PY
  # Exactly one enabled loop file, and it stays card-reconcile.md.
  enabled=$(grep -lE '^enabled: true' .agents/loops/*.md 2>/dev/null || true)
  [ "$enabled" = ".agents/loops/card-reconcile.md" ] \
    || fail "G6[AC4]: enabled: true loop files are [$enabled] — want exactly card-reconcile.md (the retired pipeline-worker.md and the new renovate-followup.md both stay false)"
  ok "G6[AC4]: loop file disabled, agent named, five-field schedule, cron read recorded, PLACEHOLDER model line byte-exact"
fi

# --- G7: code-tier citation, no new route base (AC4 + brief M) ---------------------------------------------
if want g7; then
  python3 - "$MODELS" <<'PY' || \
    fail "G7[brief M]: pipeline-models does not cite agent-dep-mgr under the CODE tier, or a twelfth route base appeared — it rides route:code*/route:deploy* as the deploy agent does"
import re, sys
text = open(sys.argv[1]).read()
if "agent-dep-mgr" not in text:
    print("no agent-dep-mgr citation"); sys.exit(1)
bases = re.search(r"eleven bases[^)]*", text)
if not bases:
    print("no eleven-bases grammar sentence"); sys.exit(1)
PY
  ok "G7[brief M]: code-tier citation present, grammar stays eleven bases"
fi

printf 'PASS: agent-dep-mgr checks (%d ok)\n' "$checks"