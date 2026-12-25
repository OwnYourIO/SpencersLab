#!/usr/bin/env bash
# AD-478 C03 process-skill rename contract: pipeline-* -> flat agents siblings.
# Pins chunks/C03.md "## Tests" + AC1-AC4: the six old directories are gone
# (source and generated twin), the six flat sibling directories exist with
# agents-<sub> frontmatter names, agents/SKILL.md keeps the conventions
# verbatim plus a Load order index, no live /pipeline-* MUST-load remains,
# and the generated tree is in sync.
#
# Red posture: DESIGNED RED until C03 dev renames. Path pins in the
# re-pinned suites (agents-models, agents-push-pr, agents-gates,
# agents-model-map) are re-pinned by the test session in the same wave;
# this suite is the chunk's own gate.
#
# Usage: bash tests/agents-rename/surface.sh            # t1..t4
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/agents-rename-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected t1..t4)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

OLD=(pipeline-conventions pipeline-gates pipeline-kickoff pipeline-models pipeline-model-map pipeline-push-pr)
NEW=(agents agents-gates agents-kickoff agents-models agents-model-map agents-push-pr)
NAMES=(agents agents-gates agents-kickoff agents-models agents-model-map agents-push-pr)

# --- t1: old dirs gone, flat sibling dirs present with prefixed names ---------
if want t1; then
  for old in "${OLD[@]}"; do
    [ ! -d ".rulesync/skills/$old" ] || fail "t1[C03 AC1]: .rulesync/skills/$old still exists — the rename is incomplete"
    [ ! -d ".opencode/skills/$old" ] || fail "t1[C03 AC1]: generated twin .opencode/skills/$old still exists — regenerate after the rename"
  done
  python3 - "${NEW[@]}" "${NAMES[@]}" <<'PY' || fail "t1[C03 AC1]: a flat agents sibling is missing or carries the wrong frontmatter name (Q20: agents-<sub>)"
import re, sys
dirs, names = sys.argv[1:7], sys.argv[7:]
for d, want in zip(dirs, names):
    for root in (".rulesync/skills", ".opencode/skills"):
        p = f"{root}/{d}/SKILL.md"
        try: text = open(p).read()
        except FileNotFoundError:
            print(f"{p} missing"); sys.exit(1)
        m = re.match(r"^---\n(.*?)\n---", text, re.S)
        got = re.search(r"^name:\s*(\S+)", m.group(1), re.M).group(1) if m else None
        if got != want:
            print(f"{p}: name={got!r}, want {want!r}"); sys.exit(1)
PY
  ok "t1[C03 AC1]: six old pipeline-* dirs gone; six flat agents sibling dirs exist (source+mirror) with agents-<sub> names"
fi

# --- t2: no live /pipeline-* MUST-load or citation in live surfaces ------------
if want t2; then
  hits=$(grep -rnE '^\s*/pipeline-(conventions|gates|kickoff|models|model-map|push-pr)([[:space:]]|$)' .rulesync/subagents/ .rulesync/commands/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t2[C03 AC2]: live /pipeline-* MUST-load lines remain in subagents/commands: $hits"
  hits=$(grep -rn 'pipeline-\(conventions\|gates\|kickoff\|models\|push-pr\|model-map\)' .rulesync/skills/agents .rulesync/skills/agents-*/ .opencode/skills/agents .opencode/skills/agents-*/ .opencode/agents/ .opencode/commands/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t2[C03 AC2]: old pipeline-* names remain in the generated/live agents surfaces: $hits"
  ok "t2[C03 AC2]: no live /pipeline-* MUST-load or old name in subagents, commands, or the generated agents surfaces"
fi

# --- t3: agents/SKILL.md keeps the conventions + Discovery MAP index ----------
# AD-478 D01 RE-PIN: ## Load order is replaced by the five-column
# ## Discovery MAP; the conventions needles below are unchanged, and the
# MAP must name the same subskills the Load order index named.
if want t3; then
  cat >"$TMP/conv.py" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
needles = {
    "read order": r"Files are the bus",
    "question-channel table": r"Question channel",
    "committers' laws": r"Committers.? laws",
    "trailer law": r"interpret-trailers",
    "RESULT schema": r"RESULT",
}
for label, pat in needles.items():
    if not re.search(pat, text):
        print(f"agents/SKILL.md lost the {label} — conventions move verbatim, they are not rewritten"); sys.exit(1)
if re.search(r"(?m)^## Load order", text):
    print("agents/SKILL.md still carries ## Load order — D01 replaces it with the Discovery MAP"); sys.exit(1)
m = re.search(r"(?ms)^## Discovery MAP.*?(?=^## |\Z)", text)
if not m:
    print("agents/SKILL.md has no ## Discovery MAP index"); sys.exit(1)
for sub in ("agents-gates", "agents-kickoff", "agents-models", "agents-model-map", "agents-push-pr", "agents-role-"):
    if sub not in m.group(0):
        print(f"Discovery MAP does not name {sub}"); sys.exit(1)
PY
  python3 "$TMP/conv.py" .rulesync/skills/agents/SKILL.md \
    || fail "t3[C03 AC3, D01 re-pin]: the agents parent does not carry the conventions verbatim plus a complete Discovery MAP index"
  python3 "$TMP/conv.py" .opencode/skills/agents/SKILL.md \
    || fail "t3[C03 AC3, D01 re-pin]: the generated agents/SKILL.md twin diverges from the source"
  # Strip control: drop the Discovery MAP section from a copy — the arm reddens.
  python3 - .rulesync/skills/agents/SKILL.md "$TMP/no-index.md" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
open(sys.argv[2], "w").write(re.sub(r"(?ms)^## Discovery MAP.*?(?=^## |\Z)", "", text))
PY
  python3 "$TMP/conv.py" "$TMP/no-index.md" >/dev/null 2>&1 \
    && fail "t3 control: the index-stripped copy still passes — the Discovery MAP arm is vacuous" || true
  ok "t3[C03 AC3, D01 re-pin]: agents/SKILL.md carries read order, question channel, committers' laws, RESULT schema and a complete Discovery MAP index (strip control bites)"
fi

# --- t4: generated tree in sync -------------------------------------------------
if want t4; then
  rulesync generate --check >/dev/null 2>&1 \
    || fail "t4[C03 AC4]: rulesync generate --check fails — sources and generated twins are out of sync"
  ok "t4[C03 AC4]: rulesync generate --check passes (flat sibling tree regenerated, second run would be a no-op)"
fi

printf 'PASS: agents-rename checks (%d ok)\n' "$checks"