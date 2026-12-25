#!/usr/bin/env bash
# agent-explore subagent + roster/permissions/docs wiring contract
# (2026/2026-10-cf-96-feat-dep-tracking-card-pickup, C02).
#
# Pins chunks/C02.md "## Tests" + AC2-AC5: the new read-only scouting
# subagent's permission-block shape (mirrors agent-research with the ruled
# deltas), its roster allow-row on ALL SIX coord twins (sources AND
# generated mirrors, same relative position), alias-pair parsed parity,
# the permissions.md matrix/drift updates, the AGENTS.md roster currentness,
# and the EXPLORE.md artifact contract inside agents (file
# semantics AND the numbered read order, after RESEARCH.md).
#
# The agent-perms re-pin (roster-set enumeration arms) and the rulesync
# regeneration land in C02's DEV commit — doc/parity pins are never red
# between commits (DECISIONS convention); this file is the designed-red
# contract for the new surfaces. No new agents-role-explore skill exists
# by design (inline role contract until the role grows, plan decision
# 2026-11-01) — t6 negative-pins its absence so a premature skill dir does
# not sneak in unapproved.
#
# AC trace: t1[C02 AC5-t1 / T1 — permission-block shape pins on the parsed
# frontmatter, not line numbers] t2[AC2 — six-source + six-mirror roster
# rows at the pinned relative position] t3[AC2 — alias-pair parsed parity,
# the same invariant agent-perms A10/A12 guard] t4[AC3 — permissions.md
# explore row + coord cells + No-git-write sentence + drift history]
# t5[AC3/AC4 — AGENTS.md roster + rules source + agents
# EXPLORE.md in BOTH sections, sources and mirrors] t6[harness honesty —
# no agents-role-explore skill dir; source↔mirror existence pairing].
#
# Red posture: DESIGNED RED until C02 dev lands — verified at authoring
# 2026-11-01: .rulesync/subagents/agent-explore.md does not exist, no coord
# twin carries an agent-explore row, AGENTS.md does not name agent-explore,
# agents carries no EXPLORE.md. Every red names the missing
# surface. Frontmatter is parsed as YAML and compared as parsed dicts —
# rulesync re-serializes mirrors, so byte equality is the wrong invariant
# (agent-perms law).
#
# AD-386 C01 extension (t8): the main-branch/main-worktree write restriction
# for the scouts — on main (detection: `git branch --show-current` == main in
# the scout's own working directory) agent-explore writes NOTHING, even with a
# feature folder handed, and hands findings back in the RESULT-bearing message;
# the single home is agents' EXPLORE.md/RESEARCH.md bullets.
# DESIGNED RED until C01 dev lands. t1 stays untouched — the permission rows
# (edit `*` deny + `.agents/plans/**` allow) do NOT move (C01 AC2).
#
# Usage:
#   bash tests/agent-explore/surface.sh            # t1..t8
#   bash tests/agent-explore/surface.sh t2         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

EXPLORE_SRC=".rulesync/subagents/agent-explore.md"
EXPLORE_GEN=".opencode/agents/agent-explore.md"
# AD-386 C04 re-pin: the coord family is the two survivors (the four former
# sources retired in one merge).
TWINS_SRC=(.rulesync/subagents/agent-board-coord.md
           .rulesync/subagents/agent-variant-coord.md)
TWINS_GEN=.opencode/agents
PERMS=".rulesync/skills/agents-sync/references/permissions.md"
PERMS_GEN=".opencode/skills/agents-sync/references/permissions.md"
RULES=".rulesync/rules/overview.md"
CONV_SRC=".rulesync/skills/agents/SKILL.md"
CONV_GEN=".opencode/skills/agents/SKILL.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-8]$ ]] || fail "unknown check id '$a' (expected t1..t8)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

TMP=$(mktemp -d /tmp/opencode/agent-explore-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# Shared parsed-frontmatter projection (same shape as agent-perms' family.py
# fm/perms: rules as dicts in order — the honest pair invariant).
cat >"$TMP/perms.py" <<'PY'
import re, sys, yaml

def fm(path):
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(path).read(), re.S)
    assert m, f"{path}: no YAML frontmatter"
    return (yaml.safe_load(m.group(1)) or {}, m.group(2))

def perms(path):
    f, _ = fm(path)
    return (f.get("opencode") or {}).get("permissions") or f.get("permissions") or []

def body(path):
    return fm(path)[1]
PY

# --- t1: agent-explore's own permission block (C02 T1) ----------------------------
if want t1; then
  [ -f "$EXPLORE_SRC" ] \
    || fail "t1[C02 T1]: $EXPLORE_SRC does not exist yet — the agent-explore source is C02's first task (designed red before C02 dev, not a harness fault)"
  if ! python3 - "$TMP/perms.py" "$EXPLORE_SRC" .rulesync/skills/agents-role-explore/SKILL.md <<'PY'
import ast, sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
perms, body, fm = ns["perms"], ns["body"], ns["fm"]
path = sys.argv[2]
p = perms(path)
def bad(m):
    print(f"t1: {m}"); sys.exit(1)
def has(action, resource, effect):
    return any(r.get("action") == action and r.get("resource") == resource and r.get("effect") == effect for r in p)
def idx(action, resource):
    hits = [i for i, r in enumerate(p) if r.get("action") == action and r.get("resource") == resource]
    return hits[0] if len(hits) == 1 else None

f, _ = fm(path)
if f.get("name") != "agent-explore":
    bad(f"frontmatter name is {f.get('name')!r}, want agent-explore")
# the edit grant: plans-only, deny-all BEFORE the allow (last-match wins)
d, a = idx("edit", "*"), idx("edit", ".agents/plans/**")
if d is None or a is None or d > a:
    bad("edit must be '*' deny followed by '.agents/plans/**' allow — the EXPLORE.md grant, same posture as research's RESEARCH.md (C02 T1)")
if not has("subagent", "*", "deny"):
    bad("missing 'subagent * deny' — agent-explore launches nothing")
if has("websearch", "*", "allow") or not has("websearch", "*", "deny"):
    bad("websearch must be DENIED (scouting, not research — a web-research need bubbles via RESULT; the OQ10/T1 ruling)")
if not has("webfetch", "*", "allow"):
    bad("webfetch must be allowed (read of pinned upstream sources during grounding)")
if not has("question", "*", "allow"):
    bad("question must stay allowed — the AGENTS.md hard rule (silently-denied questions break gates)")
if not has("admin*", "*", "deny"):
    bad("missing 'admin* deny' — the research MCP posture")
for tier in ("readonly*", "global*", "dev*"):
    if not has(tier, "*", "allow"):
        bad(f"missing '{tier} allow' — explore must ground cluster/MCP ids (C02 T1 mirrors the research tier grants)")
if not has("shell", "*", "ask"):
    bad("shell must default to ask")
for g in ("git status *", "git log *", "git diff *", "ls *"):
    i = idx("shell", g)
    if i is None or p[i].get("effect") != "allow":
        bad(f"missing read-only shell allow row 'shell {g} allow'")
# body contract: role contract now lives in agents-role-explore (AD-478 C04)
b = body(path)
if "/agents" not in b or "/agents-role-explore" not in b:
    bad("body must MUST-load /agents and /agents-role-explore (AD-478 C03/C04)")
if "EXPLORE.md" not in b and "EXPLORE.md" not in open(sys.argv[3]).read():
    bad("the scout surface must name its deliverable EXPLORE.md next to the plan file")
import re as _re
skill_text = open(sys.argv[3]).read()
if not (_re.search(r"never load.*agents-role-|NEVER load.*agents-role-", b, _re.I | _re.S)
        or _re.search(r"never load.*agents-role-|NEVER load.*agents-role-", skill_text, _re.I | _re.S)):
    bad("the agents-role-explore contract must forbid loading other roles' agents-role-* contracts (the coordination-law carry-over)")
print("ok: t1 — agent-explore permission block parsed: plans-only edit, subagent deny, websearch deny, tier grants, question allow, agents-role-explore contract")
PY
  then fail "t1[C02 AC5]: the agent-explore permission-block shape pins failed (reason above)"; fi
  ok "t1[C02 T1]: agent-explore permission block matches the research-minus-websearch contract"
fi

# --- t2: the roster row on all four coord variants, sources AND mirrors (C02 T3) --
if want t2; then
  if ! python3 - "$TMP/perms.py" "${TWINS_SRC[@]}" <<'PY'
import sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
perms = ns["perms"]
for path in sys.argv[2:]:
    seq = [r.get("resource") for r in perms(path) if r.get("action") == "subagent" and r.get("effect") == "allow"]
    if "agent-explore" not in seq:
        print(f"t2: {path} carries no agent-explore subagent allow — the coord roster must name it (designed red before the widening lands)"); sys.exit(1)
    if not ("agent-research" in seq and seq.index("agent-explore") > seq.index("agent-research")):
        print(f"t2: {path} — the explore row must ride the existing roster block AFTER agent-research (same relative position across the survivors)"); sys.exit(1)
    deploy = [x for x in ("agent-deploy",) if x in seq]
    if deploy and seq.index("agent-explore") > seq.index(deploy[0]):
        print(f"t2: {path} — explore row sits after the deploy row; the T3 anchor is before the deploy row's comment block"); sys.exit(1)
print("ok: t2 — the two coord survivors carry agent-explore between research and the deploy row")
PY
  then fail "t2[C02 AC2; AD-386 C04]: the two-survivor roster pin failed (reason above)"; fi
  # AD-386 C04 re-pin: the roster is exactly the two surviving coord names
  # (the four former variants retired in one merge; generate --delete swept
  # their mirrors).
  for gen in "${TWINS_GEN}"/agent-board-coord.md "${TWINS_GEN}"/agent-variant-coord.md; do
    grep -qE 'resource: agent-explore' "$gen" \
      || fail "t2[C02 AC2/AC1]: $gen — the generated mirror lacks the agent-explore row; sources AND mirrors commit together (rulesync regeneration)"
  done
  [ -f "$EXPLORE_GEN" ] \
    || fail "t2[C02 T2/AC1]: $EXPLORE_GEN missing — rulesync generate must produce the mirror in the same commit as the source"
  if ! python3 - "$TMP/perms.py" "$EXPLORE_SRC" "$EXPLORE_GEN" <<'PY'
import sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
perms = ns["perms"]
src, gen = sys.argv[2], sys.argv[3]
if perms(src) != perms(gen):
    print("t2: the agent-explore mirror's parsed permission list differs from its source (dict+order equality — the rulesync-parity invariant)")
    sys.exit(1)
print("ok: mirror parses equal to source")
PY
  then fail "t2[C02 AC1]: explore source↔mirror parity failed (reason above)"; fi
  ok "t2[C02 AC2; AD-386 C04]: agent-explore allow present on the two coord survivors + their mirrors at the pinned position, explore mirror parses equal"
fi

# --- t3: RETIRED — the coord alias-pair parity duty (C02 AC2, Q-A 2026-12-11) ----
# The leg proved the explore row landed on BOTH members of each commit-only
# alias pair in one commit. Owner ruling Q-A deletes agent-coord.md and
# agent-board-coord.md, so no alias pair exists to compare: the coord variants
# differ by their git/push rows by design, and whole-list parity across them
# would be a false contract. Source↔mirror parity for the explore row is t2's
# duty. The leg keeps its id and reports a skip so the battery's audit trail
# shows the retired arm rather than a vanished one.
if want t3; then
  printf 'skip: %s\n' "t3[C02 AC2]: RETIRED by owner ruling Q-A (2026-12-11) — the (agent-coord, agent-coord-local) and (agent-board-coord, board-coord-local) pairs this leg compared are deleted; the surviving variants differ by their sanctioned git/push row deltas, so whole-list parity across them is not a contract"
  ok "t3[C02 AC2]: retired-leg contract holds (the leg reports its retirement reason; the explore row's source↔mirror parity is t2's duty)"
fi

# --- t4: permissions.md matrix + roster sentence + drift history (C02 T4) ----------
if want t4; then
  for f in "$PERMS" "$PERMS_GEN"; do
    [ -f "$f" ] || fail "t4[harness]: $f missing"
    if ! python3 - "$f" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path).read()
lines = text.splitlines()
# the matrix grows one row for the new role (the table's first column is the
# role name — same shape as the existing `| research | ...` row)
if not any(re.match(r"^\|\s*`?explore`?\s*\|", l) for l in lines):
    print(f"t4: {path} has no `explore` row in the role matrix (as research, minus websearch, EXPLORE.md artifact — designed red before C02 dev)"); sys.exit(1)
explore_row = next(l for l in lines if re.match(r"^\|\s*`?explore`?\s*\|", l))
if "EXPLORE.md" not in explore_row:
    print(f"t4: {path} — the explore matrix row does not name the EXPLORE.md artifact (its deliverable column)"); sys.exit(1)
# AD-386 C04 re-pin: the coord cells are the two survivors' rows.
if not any(re.match(r"^\|\s*`?agent-(board-coord|variant-coord)", l) and "explore" in l for l in lines):
    print(f"t4: {path} — the coord rows' subagent cells were not widened with explore (plan/research/explore/test/… sequence)"); sys.exit(1)
if not any("No-git-write roster" in l and "agent-explore" in l for l in lines):
    print(f"t4: {path} — the No-git-write roster sentence does not name agent-explore (C02 T4)"); sys.exit(1)
if not re.search(r"cf-96[^\n]*[Ee]xplore|[Ee]xplore[^\n]*cf-96", text):
    print(f"t4: {path} — no drift-history line records the cf-96 explore add (permissions.md logs every roster move)"); sys.exit(1)
print("ok")
PY
    then fail "t4[C02 AC3]: permissions.md pins failed (reason above)"; fi
  done
  ok "t4[C02 T4]: permissions.md carries the explore row, widened coord cells, the roster sentence, and the drift-history line (source + mirror)"
fi

# --- t5: AGENTS.md roster + rules source + conventions EXPLORE.md (C02 T5/T6) ------
if want t5; then
  grep -qF "agent-explore" "$RULES" \
    || fail "t5[C02 T5]: $RULES does not name agent-explore — the roster paragraph is edited in the rules SOURCE, then regenerated (designed red before C02 dev)"
  grep -qF "agent-explore" AGENTS.md \
    || fail "t5[C02 AC3]: AGENTS.md does not name agent-explore — the generated mirror must be committed with the rules source (never hand-edit)"
  for f in "$CONV_SRC" "$CONV_GEN"; do
    [ -f "$f" ] || fail "t5[harness]: $f missing"
    grep -qF "EXPLORE.md" "$f" \
      || fail "t5[C02 T6/AC4]: $f never names EXPLORE.md — agents must carry the artifact contract (file semantics AND the numbered read order)"
    python3 - "$f" <<'PY'
import re, sys
t = open(sys.argv[1]).read()
sem = re.search(r"(?ms)^- `EXPLORE\.md`.*?\n(?=[-*] |\n#)", t)
if not sem:
    print("t5: the plan-folder file-semantics list has no `EXPLORE.md` bullet (agent-explore writes it next to the plan file; everyone reads at run start if present)"); sys.exit(1)
order = re.search(r"(?ms)^## Files are the bus.*?(?=^## |\Z)", t)
if not order or "EXPLORE.md" not in order.group(0):
    print("t5: the numbered read order does not include EXPLORE.md (it joins after RESEARCH.md — C02 T6)"); sys.exit(1)
pos_r = order.group(0).find("RESEARCH.md"); pos_e = order.group(0).find("EXPLORE.md")
if pos_e < pos_r:
    print("t5: EXPLORE.md sits BEFORE RESEARCH.md in the read order — the pinned position is after (C02 T6)"); sys.exit(1)
print("ok")
PY
  done \
    || fail "t5[C02 AC4]: the conventions EXPLORE.md pins failed (reason above)"
  ok "t5[C02 T5/T6]: AGENTS.md + rules name agent-explore; agents carries EXPLORE.md in both sections (source + mirror)"
fi

# --- t6 [AD-478 C04]: role-explore now exists as flat agents-role-explore
# The cf-96 inline-contract design is superseded (Q12): the scout contract
# moves out of the body into the flat agents-role-explore skill, whose
# only loader is agent-explore. The old absence pin flips to presence.
if want t6; then
  [ -d ".rulesync/skills/agents-role-explore" ] \
    && [ -d ".opencode/skills/agents-role-explore" ] \
    || fail "t6[AD-478 C04]: agents-role-explore missing (source or mirror) — C04 creates it from the body's ## Role: read-only scout contract (Q12)"
  [ ! -d ".rulesync/skills/pipeline-role-explore" ] \
    || fail "t6[AD-478 C04]: a pipeline-role-explore skill dir exists — the flat agents-role-explore home is the only one"
  grep -qE '^\s*/agents-role-explore\s*$' .rulesync/subagents/agent-explore.md \
    || fail "t6[AD-478 C04]: agent-explore does not MUST-load /agents-role-explore"
  ok "t6[AD-478 C04]: agents-role-explore exists (source+mirror), agent-explore loads it, no pipeline-role-explore"
fi

# --- t7 [AD-296 C09]: the EXPLORE.md multi-scout section shape — one home, cited ----
# C09 lets the coord commission several scouts; the multi-run shape (one file,
# one section per scout) is stated ONCE in agents' EXPLORE.md
# contract (the artifact home t5 pins) and cited by the agent body — parallel
# writers never collide in a shared file.
if want t7; then
  python3 - .rulesync/skills/agents/SKILL.md <<'PY' || fail "t7[AD-296 C09]: agents' EXPLORE.md contract does not carry the multi-scout section shape (one file, one section per scout — the parallel-writer collision law stated once in the artifact's home)"
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?m)^- `EXPLORE\.md`[^\n]*(?:\n(?<!^- )[^\n]+)*", text)
ok = bool(m) and re.search(r"(?i)one section per scout|section per scout|per-scout section", m.group(0))
sys.exit(0 if ok else 1)
PY
  # AD-478 C08: the citation may live in the thinned body or in its
  # agents-role-explore home — either is the scout's contract surface now.
  grep -qiE 'one section|named section|its section' "$EXPLORE_SRC" \
    || grep -qiE 'one section|named section|its section' .rulesync/skills/agents-role-explore/SKILL.md \
    || fail "t7[AD-296 C09]: neither the agent-explore body nor agents-role-explore cites the multi-scout section shape (cite the agents home, never restate the shape)"
  # Control: strip the shape sentence from a conventions copy — the arm must
  # redden on the single-scout-only text.
  rc=0
  python3 - .rulesync/skills/agents/SKILL.md "$TMP/t7-single.md" <<'PY' || rc=$?
import re, sys
text = open(sys.argv[1]).read()
t2 = re.sub(r"(?i)[^\n]*one section per scout[^\n]*", "", text)
if t2 == text:
    print("fixture: the multi-scout shape lands with C09"); sys.exit(3)
open(sys.argv[2], "w").write(t2)
PY
  if [ "$rc" -eq 0 ]; then
    python3 - "$TMP/t7-single.md" <<'PY' >/dev/null 2>&1 \
      && fail "t7 control: the shape-stripped copy still passes — vacuous" || true
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?m)^- `EXPLORE\.md`[^\n]*(?:\n(?<!^- )[^\n]+)*", text)
ok = bool(m) and re.search(r"(?i)one section per scout|section per scout|per-scout section", m.group(0))
sys.exit(0 if ok else 1)
PY
  fi
  ok "t7[AD-296 C09]: the multi-scout section shape lives once in agents' EXPLORE.md contract and the agent body cites it (strip control bites)"
fi

# --- t8 [AD-386 C01]: the main-checkout write restriction -----------------------
# The scout's carve-out: when the checkout is the main branch / main worktree
# (one signal covers both readings — a linked worktree never holds `main`),
# the scout writes NOTHING and the launching coord persists the findings. The
# law is single-authored in agents' EXPLORE.md/RESEARCH.md
# bullets (including the detection sentence, stated once THERE); the agent
# body carries its own conditional in the deliverable law. DESIGNED RED until
# C01 dev lands; the strip control proves the arms non-vacuous.
if want t8; then
  cat >"$TMP/t8conv.py" <<'PY'
# The conventions home: one of the EXPLORE.md/RESEARCH.md bullets must carry
# the carve-out in full — main checkout, write-nothing, launcher persists,
# and the detection signal stated once here.
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
bullets = re.findall(r"(?m)^- `(?:EXPLORE|RESEARCH)\.md`[^\n]*(?:\n(?<!^- )[^\n]+)*", text)
def ok(b):
    return (re.search(r"(?i)main (branch|worktree|checkout)", b)
            and re.search(r"(?i)writes? nothing|never writes?|does not write|no file", b)
            and re.search(r"(?i)(coord|launcher|launching)[^.]{0,160}persist|persist[^.]{0,160}(coord|launcher|launching)", b)
            and "git branch --show-current" in b)
sys.exit(0 if any(ok(b) for b in bullets) else 1)
PY
  python3 "$TMP/t8conv.py" "$CONV_SRC" \
    || fail "t8[AD-386 C01 AC1]: agents' EXPLORE.md/RESEARCH.md bullet does not carry the main-checkout carve-out (main + writes-nothing + launcher-persists + the git branch --show-current detection law, stated once in the artifact's home)"
  # AD-478 C08: the conditional may live in the thinned body or in its
  # agents-role-explore home.
  python3 - "$EXPLORE_SRC" .rulesync/skills/agents-role-explore/SKILL.md <<'PY' \
    || fail "t8[AD-386 C01 AC1]: neither the agent-explore body nor agents-role-explore carries the conditional (checkout is main => no EXPLORE.md even when a feature folder was handed; findings ride the RESULT-bearing message; self-verify with git branch --show-current)"
import re, sys
ok = False
for path in sys.argv[1:]:
    try: text = open(path, encoding="utf8").read()
    except OSError: continue
    ok = ok or (re.search(r"(?i)main (branch|worktree|checkout)", text)
      and "git branch --show-current" in text
      and re.search(r"(?i)in-message|in the (result|message)|result-bearing message|hand.?back|returns? the (section|content)", text)
      and re.search(r"(?i)writes? nothing|does not write|no (EXPLORE|file)|never writ|no write", text))
sys.exit(0 if ok else 1)
PY
  # Strip control: remove the detection-law lines from a conventions copy —
  # the single-home arm must redden (a carve-out without its detection law is
  # not the contract). Skipped with a note when the sentence has not landed.
  rc=0
  python3 - "$CONV_SRC" "$TMP/t8-stripped.md" <<'PY' || rc=$?
import sys
text = open(sys.argv[1], encoding="utf8").read()
kept = [l for l in text.splitlines(keepends=True) if "git branch --show-current" not in l]
if len(kept) == len(text.splitlines(keepends=True)):
    print("fixture: the detection law lands with C01 dev"); sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write("".join(kept))
PY
  if [ "$rc" -eq 0 ]; then
    python3 "$TMP/t8conv.py" "$TMP/t8-stripped.md" >/dev/null 2>&1 \
      && fail "t8 control: the detection-law-stripped copy still passes — the single-home arm is vacuous" || true
  fi
  ok "t8[AD-386 C01]: the main-checkout write restriction lives once in agents (carve-out + detection law) and the agent body carries the conditional (strip control bites)"
fi

printf 'PASS: agent-explore subagent/wiring checks (%d ok)\n' "$checks"
