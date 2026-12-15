#!/usr/bin/env bash
# C03 — the reconcile session's `pipeline_*` allow rows, the false-capability
# wording, and the pins that hid it.
#
# The host filters the callable tool set by the ACTIVE AGENT's permission rows
# under a `*`-deny baseline, so a missing row means `Unknown tool` while
# `typeof tools.<verb>` still reports a function (EXPLORE §2/§8, DECISIONS
# D22). The reconciler's contract mandates two verbs and holds zero rows for
# either; this suite pins the two rows it gains, the two it must never gain,
# the closed D2 shell surface, and the retirement of the wording that said the
# rows were inert.
#
# g2/g3/g8 are the holds that keep the fix scoped: the closed D2 shell surface,
# no registration verb on the walker, and the plugin's four-verb count. g4 and g6
# measure exactly the artefact their AC names (D60) — the parsed grant rows, and
# the Transport bullet alone — because a parity or prose arm that hashes the
# enclosing document, or spans the enclosing section, checks nothing a lawful
# source can be judged by.
#
# Run: bash tests/cf194/c03-reconcile-grants.sh
set -euo pipefail
source "$(dirname "$0")/lib.sh"

LIB="$TMP/lib.py"

# The shell surface the card's closed D2 records (deny catch-all, then the
# narrow allows). Any change here reopens D2, which this ticket does not own.
python3 - "$LIB" "$RECON_SRC" "$RECON_GEN" <<'PY' || fail "g2: the reconcile shell grant set moved — D2 is CLOSED (card AD-194), the only new grants this ticket adds are the two pipeline_* tool rows"
import json, subprocess, sys
EXPECT = [
    {"action": "shell", "resource": "*", "effect": "deny"},
    {"action": "shell", "resource": "opencode api get /api/session*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api patch /api/session/*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api post /api/session*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api post /api/session/*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api delete /api/session*/form*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api post /api/session*/form*", "effect": "allow"},
    {"action": "shell", "resource": "opencode api post /api/session*/interrupt*", "effect": "allow"},
    {"action": "shell", "resource": "date *", "effect": "allow"},
    {"action": "shell", "resource": "ls", "effect": "allow"},
    {"action": "shell", "resource": "ls *", "effect": "allow"},
    {"action": "shell", "resource": "pwd", "effect": "allow"},
    {"action": "shell", "resource": "pwd *", "effect": "allow"},
]
for path in sys.argv[2:]:
    rows = json.loads(subprocess.run([sys.executable, sys.argv[1], "perms", path],
                                     check=True, stdout=subprocess.PIPE).stdout)
    shell = [r for r in rows if r.get("action") == "shell"]
    assert shell == EXPECT, f"{path}: shell rows differ from the closed D2 set:\n{json.dumps(shell, indent=1)}"
PY
ok "g2: the reconcile shell grant set is byte-identical to the closed D2 list (source and mirror)"

# --- g1: exactly two pipeline rows, in the plugin's declaration order ------
python3 - "$LIB" "$RECON_SRC" "$RECON_GEN" <<'PY' || fail "g1: the reconcile agent does not carry exactly pipeline_reconcile_state + pipeline_status, after dev-boards* and before the shell '*' deny"
import json, subprocess, sys
ORDER = ["pipeline_reconcile_state", "pipeline_status"]
for path in sys.argv[2:]:
    rows = json.loads(subprocess.run([sys.executable, sys.argv[1], "perms", path],
                                     check=True, stdout=subprocess.PIPE).stdout)
    got = [r["action"] for r in rows
           if str(r.get("action", "")).startswith("pipeline_")
           and r.get("resource") == "*" and r.get("effect") == "allow"]
    assert got == ORDER, f"{path}: pipeline allow rows {got}, want exactly {ORDER} (registry.ts declaration order :359 then :382)"
    idx = {r["action"]: i for i, r in enumerate(rows) if str(r.get("action", "")).startswith("pipeline_")}
    db = [i for i, r in enumerate(rows) if r.get("action") == "dev-boards*"]
    sd = [i for i, r in enumerate(rows) if r.get("action") == "shell" and r.get("resource") == "*"]
    assert len(db) == 1 and len(sd) == 1, f"{path}: the dev-boards*/shell-deny anchors moved ({db} {sd})"
    assert db[0] < min(idx.values()) < sd[0], f"{path}: the pipeline block sits outside dev-boards* .. shell '*' ({sorted(idx.values())}, anchors {db[0]}/{sd[0]})"
PY
ok "g1: source and mirror carry the two rows in declaration order, between the dev-boards* anchor and the shell deny"

# --- g3: no registration verb leaks onto the reconciler --------------------
python3 - "$LIB" "$RECON_SRC" "$RECON_GEN" <<'PY' || fail "g3: the reconciler holds a registration verb — it never claims and never releases (its own body says so), and a granted-but-never-called row reads as an invitation"
import json, subprocess, sys
for path in sys.argv[2:]:
    rows = json.loads(subprocess.run([sys.executable, sys.argv[1], "perms", path],
                                     check=True, stdout=subprocess.PIPE).stdout)
    bad = [r["action"] for r in rows if r["action"] in ("pipeline_claim", "pipeline_release", "pipeline_heartbeat")]
    assert not bad, f"{path}: carries {bad}"
PY
ok "g3: no pipeline_claim / pipeline_release / pipeline_heartbeat row exists on the reconciler"

# --- g4: the board-coord twins keep their three registration rows and one block ---
# The digest covers the PARSED pipeline_* grant rows only (D60). The twin rule
# is that the pair's registration block agrees; the two files legitimately
# differ everywhere else — each carries its own `description`, and the -pr
# variant its extra push/subagent/curl rows — so hashing the whole frontmatter
# (even minus the name: key) claims a prose equality no AC asks for and no
# lawful source can satisfy. The digest still covers each row's full content, so a
# resource or effect flip on one variant reddens even though the action list
# alone would not notice.
# OQ-2 re-pin (2026-12-15, cf-179 Q-A): the retired agent-board-coord.md
# alias source is gone — the finding-of-record lives in the surviving twins
# agent-board-coord-local.md / agent-board-coord-pr.md — so the file set is
# the pair, and the one-block law pairs local against pr.
python3 - "$LIB" "$COORD_LOCAL_SRC" "$COORD_PR_SRC" <<'PY' || fail "g4: the board-coord twins' registration rows or their shared block drifted (the twin rule)"
import hashlib, json, subprocess, sys
WANT = ["pipeline_claim", "pipeline_release", "pipeline_status"]
norms = []
for path in sys.argv[2:]:
    rows = json.loads(subprocess.run([sys.executable, sys.argv[1], "perms", path],
                                     check=True, stdout=subprocess.PIPE).stdout)
    block = [r for r in rows if str(r.get("action", "")).startswith("pipeline_")]
    got = [r["action"] for r in block]
    assert got == WANT, f"{path}: {got}, want {WANT} (the board-coord family never reconciles state)"
    norms.append(hashlib.sha256(repr(block).encode()).hexdigest())
assert len(set(norms)) == 1, f"the twin grant blocks normalize to {len(set(norms))} hashes: {norms}"
PY
ok "g4: the board-coord twins keep exactly the three registration rows and one shared block hash"

# --- g5: the false-capability wording is gone repo-wide -------------------
if HITS=$(grep -rn -e 'inert future-proofing' -e 'INERT on v2.1.4' -e 'operative grant is the' .rulesync .opencode AGENTS.md skills 2>/dev/null); then
  printf '%s\n' "$HITS" >&2
  fail "g5: the claim that the per-tool permission rows are decorative still stands (EXPLORE §2, FRICTION F3 — this wording is why a four-verb plugin and a zero-row agent coexisted)"
fi
ok "g5: no surface anywhere still calls the pipeline_* rows inert future-proofing or the execute allow the operative grant"

# --- g6: the boards transport bullet states the two-grants truth ----------
# Scope law (D60): the span is the Transport BULLET, nothing else. Two shape
# details decide whether the arm measures anything at all. (1) The heading reads
# "Transport (D29/D34).**" — the sentence period sits inside the emphasis, so the
# escaped pair is close-paren-then-dot. (2) The bullet terminator needs re.M:
# without it the "^" in the lookahead is inert, the lazy match runs to the next
# blank line and the span becomes the whole section — ten bullets, measured 9227
# chars against the Transport bullet's own 1209 — and three of those sibling
# bullets also name pipeline_claim, pipeline_release and pipeline_status, so a
# verb lost from the Transport bullet itself would sail through. With re.M the
# span is 1209 chars, and each of the seven assertions below can only be
# satisfied by this bullet.
python3 - "$BOARD_SRC" <<'PY' || fail "g6: the boards Transport bullet does not state the visibility filter (execute exposes the namespace, the per-tool rows filter it per agent)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"\*\*Transport \(D29/D34\)\.\*\*.*?(?=^- \*\*|\n\n)", text, re.S | re.M)
assert m, "no Transport bullet in the Parallel pipeline loops section"
bullet = m.group(0)
for verb in ("pipeline_claim", "pipeline_release", "pipeline_status", "pipeline_reconcile_state"):
    assert verb in bullet, f"the Transport bullet no longer names {verb} (g19 reads the four-verb surface)"
assert re.search(r"visibilit", bullet, re.I), "the bullet still never says the rows are the per-agent visibility filter"
assert re.search(r"R-1", bullet), "the bullet dropped the R-1 duty that re-proves reachability on every host bump"
PY
ok "g6: the Transport bullet names all four verbs, states the visibility filter and keeps the R-1 re-proof duty"

# --- g7: overview/AGENTS state that the rows are load-bearing ------------
python3 - .rulesync/rules/overview.md AGENTS.md <<'PY' || fail "g7: the rules source and AGENTS.md never say the agent's pipeline_* rows are load-bearing (and still date the claim to one host version)"
import re, sys
for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    m = re.search(r"[^\n]*native tool snapshot[^\n]*", text)
    assert m, f"{path}: the native-snapshot sentence is gone"
    line = m.group(0)
    assert "v2.1.4" not in line, f"{path}: the sentence still pins the claim to v2.1.4 (the host is @opencode/cli 2.4.5 — FRICTION F3)"
    assert re.search(r"load-bearing|per-tool.{0,40}row", line, re.I), f"{path}: the sentence never says the per-tool rows decide visibility"
PY
ok "g7: overview.md and AGENTS.md name the rows load-bearing and drop the single-host version claim"

# --- g8: the plugin's declared surface is still the four verbs ------------
python3 - <<'PY' || fail "g8: the plugin's declared verb surface changed (this ticket adds grant rows and truth, not verbs)"
import re
text = open(".opencode/plugin/card-runner/registry.ts", encoding="utf-8").read()
verbs = sorted(set(re.findall(r'"(pipeline_[a-z_]+)"', text)))
want = sorted(["pipeline_claim", "pipeline_release", "pipeline_reconcile_state", "pipeline_status"])
assert verbs == want, f"registry.ts declares {verbs}, want {want}"
PY
ok "g8: registry.ts still declares exactly the four pipeline_* verbs (no fifth verb, no heartbeat revival)"

run_suite tests/card-reconcile/surface.sh
run_suite tests/agent-perms/surface.sh
run_suite tests/noop-marker/surface.sh
if [ -x "$(command -v node)" ]; then
  if node --test tests/opencode/card-runner-registry.test.ts >"$TMP/node.log" 2>&1; then
    ok "g9: node --test tests/opencode/card-runner-registry.test.ts pass"
  else
    tail -n 12 "$TMP/node.log" >&2
    fail "g9: the registry suite fails (the verb contract is part of C03's parity claim)"
  fi
else
  skip "g9: node not on PATH"
fi

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
