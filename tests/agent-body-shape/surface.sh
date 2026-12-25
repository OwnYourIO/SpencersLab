#!/usr/bin/env bash
# AD-478 C08 thinned-body contract.
# Pins chunks/C08.md "## Tests" + AC1-AC3: the eight flagged bodies are
# frontmatter/permissions + ~1-paragraph pre-heading + a pure ## Skills
# list + the sanctioned ## Compaction & fresh-start exception (Q9);
# moved sections appear verbatim in exactly one subskill home; the two
# coord twins keep identical Skills lists; ## Skills carries no contract
# prose. Standalone bodies and agent-research's one-paragraph section
# are NOT flagged and are out of scope here (they were already thin).
#
# Red posture: DESIGNED RED until C08 dev thins the flagged bodies.
#
# Usage: bash tests/agent-body-shape/surface.sh            # t1..t5
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

FLAGGED=(agent-board-coord agent-variant-coord agent-dep-coord agent-board agent-card-reconcile agent-explore agent-dep-mgr agent-deploy)
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/agent-body-shape-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected t1..t5)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: flagged bodies carry only ## Skills + ## Compaction -------------------
if want t1; then
  python3 - "${FLAGGED[@]}" <<'PY' || fail "t1[C08 AC1]: a flagged body still carries extra sections beyond ## Skills / ## Compaction & fresh-start (the moved content belongs in its subskill home)"
import re, sys
for name in sys.argv[1:]:
    text = open(f".rulesync/subagents/{name}.md").read()
    body = re.match(r"^---\n.*?\n---\n(.*)$", text, re.S).group(1)
    heads = re.findall(r"^## .+", body, re.M)
    allowed = {"## Skills", "## Compaction & fresh-start"}
    extra = [h for h in heads if h not in allowed]
    if extra:
        print(f"{name}: extra headings {extra}"); sys.exit(1)
    if not re.search(r"(?m)^\S.*\n.*## Skills", body) and "## Skills" not in body:
        print(f"{name}: no pre-heading paragraph before ## Skills"); sys.exit(1)
PY
  ok "t1[C08 AC1]: all eight flagged bodies carry only ## Skills and ## Compaction & fresh-start"
fi

# --- t2: flagged bodies fall below the recorded word-count thresholds ---------
if want t2; then
  # Words outside ## Skills / ## Compaction (the pre-heading paragraph and
  # any leftover sections). EXPLORE §1 flagged bodies at 669-2308 words;
  # the thinned shape is one paragraph (~30-90 words). 300 is the chunk's
  # coord example bound — generous, but every flagged body fails today.
  python3 - "${FLAGGED[@]}" <<'PY' || fail "t2[C08 AC1]: a flagged body still exceeds the thinned word budget outside ## Skills / ## Compaction"
import re, sys
for name in sys.argv[1:]:
    text = open(f".rulesync/subagents/{name}.md").read()
    body = re.match(r"^---\n.*?\n---\n(.*)$", text, re.S).group(1)
    kept = re.sub(r"(?ms)^## (Skills|Compaction & fresh-start).*?(?=^## |\Z)", "", body)
    n = len(kept.split())
    if n > 300:
        print(f"{name}: {n} words outside Skills/Compaction, want <=300"); sys.exit(1)
PY
  ok "t2[C08 AC1]: flagged bodies are <=300 words outside ## Skills / ## Compaction"
fi

# --- t3: ## Skills is a pure list; no contract prose in dep-mgr/deploy --------
# AD-478 D03 RE-PIN: agent-deploy's ## Skills may also carry the D03
# path-conditional MUST-load line — a load instruction, not a contract
# restatement. It is sanctioned only in that exact form (if/when + a
# cicd trigger path + a /cicd-<source> load + "before editing", with no
# contract markers); every other prose line still reddens, and the
# planted-prose control below proves the guard still bites.
if want t3; then
  python3 - <<'PY' || fail "t3[C08 AC3]: a ## Skills section carries contract prose (the laws live in the role skills, not in the skill list)"
import re, sys

def skills_section(text):
    body = re.match(r"^---\n.*?\n---\n(.*)$", text, re.S).group(1)
    return re.search(r"(?ms)^## Skills.*?(?=^## |\Z)", body).group(0)

def is_conditional(s):
    # The D03 form only: a path-conditional load instruction, nothing else.
    return (re.search(r"\bif\b|\bwhen\b", s, re.I)
            and re.search(r"/cicd-(container-creation|dependency-management|renovate-changelog)", s)
            and re.search(r"containers/|renovate\.json|pin|dependency|renovate pr|release notes|changelog", s, re.I)
            and re.search(r"before editing", s, re.I)
            and not re.search(r"AD-\d+|catch[- ]up|no-commit", s, re.I))

def check(name, text, allow_conditional):
    bad = r"AD-416|AD-352|no-commit" if name == "agent-dep-mgr" else r"catch-up|AD-416"
    sec = skills_section(text)
    if re.search(bad, sec):
        return f"{name}: ## Skills still restates contract prose ({bad})"
    seen_conditional = False
    for line in sec.splitlines()[1:]:
        s = line.strip()
        if not s or s.startswith("/"):
            continue
        if re.search(r"load 3 more|evaluate the task|dynamic", s, re.I):
            continue
        if allow_conditional and is_conditional(s):
            seen_conditional = True
            continue
        return f"{name}: ## Skills carries a prose line: {s[:80]}"
    if allow_conditional and not seen_conditional:
        return f"{name}: ## Skills carries no D03 path-conditional MUST-load line"
    return None

for name, allow in (("agent-dep-mgr", False), ("agent-deploy", True)):
    err = check(name, open(f".rulesync/subagents/{name}.md").read(), allow)
    if err:
        print(err); sys.exit(1)

# Control: a planted contract-prose line in agent-deploy's ## Skills must
# redden — the sanctioned conditional must not have opened a prose hole.
text = open(".rulesync/subagents/agent-deploy.md").read()
planted = text.replace("\n## Compaction & fresh-start",
    "\nAD-416: catch up the branch with its base before hand-back; the no-commit law (AD-352) applies to dep-update runs.\n\n## Compaction & fresh-start", 1)
err = check("agent-deploy", planted, True)
if err is None:
    print("t3 control: planted contract prose in ## Skills still passed — the guard is vacuous"); sys.exit(1)
PY
  ok "t3[C08 AC3, D03 re-pin]: dep-mgr/deploy ## Skills sections are pure /skill lists plus (deploy only) the D03 path-conditional MUST-load; planted contract prose reddens"
fi

# --- t4: coord twins keep identical Skills lists ------------------------------
if want t4; then
  python3 - <<'PY' || fail "t4[C08 AC1]: the coord twins' ## Skills lists diverge — the twin law (same edit to both or neither) is broken"
import re
def skills(p):
    body = re.match(r"^---\n.*?\n---\n(.*)$", open(p).read(), re.S).group(1)
    sec = re.search(r"(?ms)^## Skills.*?(?=^## |\Z)", body).group(0)
    return [l.strip() for l in sec.splitlines() if l.strip().startswith("/")]
a = skills(".rulesync/subagents/agent-board-coord.md")
b = skills(".rulesync/subagents/agent-variant-coord.md")
if a != b:
    print(f"board-coord {a} != variant-coord {b}"); raise SystemExit(1)
PY
  ok "t4[C08 AC1]: coord twins carry identical ## Skills lists (sanctioned deltas stay in frontmatter/compaction wording)"
fi

# --- t5: moved sections live in exactly one subskill home ----------------------
if want t5; then
  grep -rq 'Callable subagents' .rulesync/skills/agents-role-coord/ \
    || fail "t5[C08 AC2]: the coord roster (## Callable subagents) did not land in agents-role-coord"
  grep -rq 'four intake gates' .rulesync/skills/boards-intake/ \
    || fail "t5[C08 AC2]: agent-board's four intake gates did not land in boards-intake"
  grep -rq 'reconciler' .rulesync/skills/boards-reconcile/ \
    || fail "t5[C08 AC2]: agent-card-reconcile's reconciler contract did not land in boards-reconcile"
  grep -q 'read-only scout' .rulesync/skills/agents-role-explore/SKILL.md \
    || fail "t5[C08 AC2]: agent-explore's role contract did not land in agents-role-explore"
  hits=$(grep -c '^## ' .rulesync/subagents/agent-board-coord.md || true)
  [ "$hits" = 2 ] || fail "t5[C08 AC2]: agent-board-coord still has $hits body headings (want exactly Skills + Compaction)"
  ok "t5[C08 AC2]: moved sections are homed in their subskills (role-coord, boards-intake, boards-reconcile, role-explore)"
fi

printf 'PASS: agent-body-shape checks (%d ok)\n' "$checks"