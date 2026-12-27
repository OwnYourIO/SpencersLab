#!/usr/bin/env bash
# AD-504 C02 — single-agent spawn routing surface suite.
#
# Re-pin of the AD-415 suite after the three coord names collapsed into
# one `agent-coord`: the spawn contract now creates exactly one agent
# and lets the `Coord` dropdown select its mode in the launch brief.
# The overview/permissions.md surfaces are C05's stale-reference
# close-out and are deliberately not pinned here.
#
# Legs:
#   r1 [AC1] the spawn contract + creation roster (boards-reconcile,
#      source AND mirror) name `agent-coord` as the only spawn target,
#      map `Coord` to a mode, and keep the grant facts (TOP-LEVEL,
#      pipeline_status / pipeline_reconcile_state); the reconciler
#      agent's Spawn roster section (source AND mirror) agrees.
#   r2 [AC1/AC7] zero Coord option ids (old or new) in the spawn
#      surfaces — the value is consumed by label name through
#      `list_custom_fields`/`get_custom_field`; the transition-read
#      home is the one exception (r3).
#   r3 [AC4] the transition read lives in exactly one home
#      (boards-kickoff, source AND mirror): all three old ids and old
#      labels map to the new modes, all three new ids read directly,
#      and an unrecognised value stops and reports. Old ids/labels
#      appear nowhere else in the boards-* homes or agent bodies.
#   r4 [AC1] the fleet tables (boards-reconcile + agents-role-plan,
#      source AND mirror) carry one `agent-coord` row and no retired
#      coord row.
#   r5 [AC7] the spawn-contract paragraph carries the Coord->mode
#      mapping and the Deployment-bit / PR-end-state wording in ONE
#      passage, grep-level co-presence only.
#
# Offline-deterministic text pins; no server, no board call, no rulesync run.
#
# Usage:
#   bash tests/ad-415-spawn-routing/surface.sh          # r1..r5
#   bash tests/ad-415-spawn-routing/surface.sh r2 r4    # subset (ids case-insensitive)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards-reconcile/SKILL.md"
BD_GEN=".opencode/skills/boards-reconcile/SKILL.md"
KICK_SRC=".rulesync/skills/boards-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/boards-kickoff/SKILL.md"
INT_SRC=".rulesync/skills/boards-intake/SKILL.md"
INT_GEN=".opencode/skills/boards-intake/SKILL.md"
AG_SRC=".rulesync/subagents/agent-card-reconcile.md"
AG_GEN=".opencode/agents/agent-card-reconcile.md"
AB_SRC=".rulesync/subagents/agent-board.md"
AB_GEN=".opencode/agents/agent-board.md"
RP_SRC=".rulesync/skills/agents-role-plan/SKILL.md"
RP_GEN=".opencode/skills/agents-role-plan/SKILL.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 5); do WANT["r$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^r[1-5]$ ]] || fail "unknown check id '$a' (expected r1..r5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

TMP=$(mktemp -d /tmp/opencode/ad-415-spawn-routing.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

cat >"$TMP/ext.py" <<'PY'
import re, sys
mode, path, arg = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(path, encoding="utf-8").read().splitlines()
if mode == "para":
    idx = next((i for i, ln in enumerate(lines) if arg in ln), None)
    if idx is None:
        out = None
    else:
        a = idx
        while a > 0 and lines[a - 1].strip():
            a -= 1
        b = idx
        while b + 1 < len(lines) and lines[b + 1].strip():
            b += 1
        out = "\n".join(lines[a:b + 1])
elif mode == "sec":
    pat = re.compile(arg)
    start = lvl = None
    for i, ln in enumerate(lines):
        m = re.match(r"^(#{1,6})\s", ln)
        if m and pat.search(ln):
            start, lvl = i, len(m.group(1))
            break
    if start is None:
        out = None
    else:
        out = [lines[start]]
        for ln in lines[start + 1:]:
            m = re.match(r"^(#{1,6})\s", ln)
            if m and len(m.group(1)) <= lvl:
                break
            out.append(ln)
        out = "\n".join(out)
else:
    raise SystemExit(f"unknown mode {mode!r}")
if out is None:
    sys.exit(3)
print(out)
PY

ext() { # ext MODE FILE ARG DST MSG
  python3 "$TMP/ext.py" "$1" "$2" "$3" >"$4" || fail "$5"
}

# --- r1 [AC1]: single-agent spawn on the spawn surfaces -----------------------
if want r1; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    ext para "$f" '**The spawn contract**' "$TMP/r1-spawn.md" \
      "r1[$f]: no paragraph anchored '**The spawn contract**'"
    grep -qF 'agent-coord' "$TMP/r1-spawn.md" \
      || fail "r1[AC1]: $f's spawn contract never names agent-coord"
    for needle in '`PR`' '`Commit-only`' '`Dependency`' 'agent-coord'; do
      grep -qF "$needle" "$TMP/r1-spawn.md" \
        || fail "r1[AC1]: $f's spawn contract lacks the Coord->mode mapping needle '$needle'"
    done
    grep -qE 'agent is always `?agent-coord|agent.*always.*agent-coord' "$TMP/r1-spawn.md" \
      || fail "r1[AC1]: $f's spawn contract does not state the spawned agent is always agent-coord"
    for retired in 'agent-board-coord' 'agent-variant-coord' 'agent-dep-coord'; do
      if grep -qF "$retired" "$TMP/r1-spawn.md"; then
        fail "r1[AC1]: $f's spawn contract still names $retired as a spawn target"
      fi
    done
    ext para "$f" '**Creation roster and verbs' "$TMP/r1-roster.md" \
      "r1[$f]: no paragraph anchored '**Creation roster and verbs'"
    grep -qF 'agent-coord' "$TMP/r1-roster.md" \
      || fail "r1[AC1]: $f's creation-roster paragraph never names agent-coord"
    for needle in 'TOP-LEVEL' 'pipeline_status' 'pipeline_reconcile_state'; do
      grep -qF "$needle" "$TMP/r1-roster.md" \
        || fail "r1[AC1]: $f's creation-roster paragraph lacks '$needle' (grant facts stay intact)"
    done
    for retired in 'agent-board-coord' 'agent-variant-coord' 'agent-dep-coord'; do
      if grep -qF "$retired" "$TMP/r1-roster.md"; then
        fail "r1[AC1]: $f's creation roster still lists $retired"
      fi
    done
  done
  for f in "$AG_SRC" "$AG_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 "$TMP/ext.py" sec "$f" 'Spawn roster' >"$TMP/r1-rec.md" \
      || fail "r1[$f]: no 'Spawn roster' section"
    grep -qF 'agent-coord' "$TMP/r1-rec.md" \
      || fail "r1[AC1]: $f's spawn roster never names agent-coord"
    grep -qF 'TOP-LEVEL' "$TMP/r1-rec.md" \
      || fail "r1[AC1]: $f's spawn roster lost the TOP-LEVEL shape"
    grep -qF 'pipeline_status' "$TMP/r1-rec.md" \
      && grep -qF 'pipeline_reconcile_state' "$TMP/r1-rec.md" \
      || fail "r1[AC1]: $f's spawn roster lost the never-claims pipeline_* pair"
    for retired in 'agent-board-coord' 'agent-variant-coord' 'agent-dep-coord'; do
      if grep -qF "$retired" "$TMP/r1-rec.md"; then
        fail "r1[AC1]: $f's spawn roster still names $retired"
      fi
    done
  done
  ok "r1[AC1]: spawn contract + creation roster + reconciler spawn roster name agent-coord alone, Coord->mode in the brief, grant facts intact — source AND mirror"
fi

# --- r2 [AC1/AC7]: no hardcoded Coord option id in the spawn surfaces ---------
if want r2; then
  for f in "$BD_SRC" "$BD_GEN" "$INT_SRC" "$INT_GEN" "$AG_SRC" "$AG_GEN" "$AB_SRC" "$AB_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 - "$f" <<'PY' || fail "r2[AC7]: a spawn surface hardcodes a Coord option id (old or new) — the value is consumed by label name, never a hardcoded id"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
if re.search(r"(?<!\w)coord-(board-pr|local|dep-mgr|pr|commit-only|dependency)(?!\w)", text):
    print(f"{sys.argv[1]} hardcodes a Coord option id"); sys.exit(1)
PY
  done
  for f in "$BD_SRC" "$BD_GEN"; do
    ext para "$f" '**The spawn contract**' "$TMP/r2.md" "r2[$f]: spawn-contract paragraph absent (see r1)"
    grep -qE 'live by name|list_custom_fields' "$TMP/r2.md" \
      || fail "r2[AC7]: $f's spawn-contract paragraph never states the live-by-name resolution law for the Coord read"
  done
  ok "r2[AC7]: zero Coord option ids (old or new) across the spawn surfaces; the spawn contract carries the live-by-name law"
fi

# --- r3 [AC4]: transition read, single home ------------------------------------
if want r3; then
  for f in "$KICK_SRC" "$KICK_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 - "$f" <<'PY' || fail "r3[AC4]: boards-kickoff transition read incomplete"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?ms)^## Coord transition read.*?(?=^## |\Z)", text)
if not m:
    print("no ## Coord transition read section"); sys.exit(1)
sec = m.group(0)
for needle in ("coord-board-pr", "Board PR", "coord-pr", "PR",
               "coord-local", "Local", "coord-commit-only", "Commit-only",
               "coord-dep-mgr", "Dep Mgr", "coord-dependency", "Dependency"):
    if needle not in sec:
        print(f"transition read lacks {needle!r}"); sys.exit(1)
if not re.search(r"unrecognised[^.]{0,60}(stops and reports|never guess)|stops and reports", sec, re.I):
    print("transition read lacks the unrecognised-value stop-and-report law"); sys.exit(1)
if not re.search(r"single home|only home", sec, re.I):
    print("transition read does not state its single-home status"); sys.exit(1)
PY
  done
  # Old ids/labels (and new ids) appear nowhere else in boards-* or agent bodies.
  for f in "$BD_SRC" "$BD_GEN" "$INT_SRC" "$INT_GEN" "$AG_SRC" "$AG_GEN" "$AB_SRC" "$AB_GEN" ".rulesync/skills/boards/SKILL.md" ".opencode/skills/boards/SKILL.md" ".rulesync/skills/boards-pickup/SKILL.md" ".opencode/skills/boards-pickup/SKILL.md"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 - "$f" <<'PY' || fail "r3[AC4]: an old/new Coord id or old label leaked outside the boards-kickoff transition read"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
for needle in ("coord-board-pr", "coord-local", "coord-dep-mgr", "coord-pr", "coord-commit-only", "coord-dependency", "Board PR", "Dep Mgr"):
    if needle in text:
        print(f"{sys.argv[1]} carries {needle!r} outside the transition read"); sys.exit(1)
PY
  done
  ok "r3[AC4]: transition read maps all old ids/labels and new ids in boards-kickoff alone, unknown value stops; old ids/labels appear nowhere else"
fi

# --- r4 [AC1]: fleet-table parity on the single coord --------------------------
if want r4; then
  for f in "$BD_SRC" "$BD_GEN" "$RP_SRC" "$RP_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    grep -qE '^\| `agent-coord` \|' "$f" \
      || fail "r4[AC1]: $f's fleet-usage table has no agent-coord row"
    for retired in 'agent-board-coord' 'agent-variant-coord' 'agent-dep-coord'; do
      if grep -qE "^\| \`${retired}\` \|" "$f"; then
        fail "r4[AC1]: $f's fleet table still carries a $retired row"
      fi
    done
  done
  ok "r4[AC1]: the agent-coord fleet-table row joins the boards and agents-role-plan tables, source AND mirror, with no retired coord row"
fi

# --- r5 [AC7]: Coord->mode + Deployment bit in one passage ---------------------
if want r5; then
  for f in "$BD_SRC" "$BD_GEN"; do
    ext para "$f" '**The spawn contract**' "$TMP/r5.md" "r5[$f]: spawn-contract paragraph absent (see r1)"
    for needle in 'agent-coord' 'Dependency' 'Deployment' 'PR end-state' 'Commit-only'; do
      grep -qF "$needle" "$TMP/r5.md" \
        || fail "r5[AC7]: $f's spawn-contract paragraph lacks '$needle' — the Coord->mode mapping and the Deployment-bit/PR-end-state wording must share ONE passage"
    done
  done
  ok "r5[AC7]: the spawn contract carries Coord->mode + the Deployment-bit/PR-end-state wording in one passage (grep-level co-presence; the semantic scoping stays a review judgment)"
fi

printf 'ad-415-spawn-routing surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1
