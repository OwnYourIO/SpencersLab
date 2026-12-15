#!/usr/bin/env bash
# C05 — the reconcile agent body: the shell allow-set with its two traps, plus
# the always-link and stable-title pointer bullets. The paragraph exists so a
# later reader never again reads ONE denied command as "this agent has no
# shell" (the mis-filing that became the card's D2). No grant changes here;
# C03's two pipeline_* rows are the ticket's only additions to this agent.
#
# The load-bearing arm is the grant-vs-prose parity (a1 plus its mutant, a2):
# the prose and the permission array must name the same verbs, so prose drift
# and grant drift both redden.
#
# Posture (D89 recon base): C05's source half landed on the recon base at leg
# B, so every arm is green here; a2 (the negative control) holds across any
# landing, by construction.
#
# Run: bash tests/cf194/c05-agent-body.sh
set -euo pipefail
source "$(dirname "$0")/lib.sh"

LIB="$TMP/lib.py"
cat >"$TMP/allowset.py" <<'PY'
"""Grant-vs-prose parity for the reconcile agent body.

argv: agent-file lib.py
Reads the shell allow rows out of the file's own permission block, then reads
the body between the Reconciler heading and the compaction heading. Both
directions are token-exact over the WHOLE region: completeness asks every
granted verb to appear as a complete quoted token (the old substring test let
a deleted mention of ls survive inside the ls-star token, of pwd inside
pwd-star, and of the session-post row inside its form-post sibling); purity
asks every command-shaped quoted token in the region to be granted or
whitelisted (the old check ran on one scored paragraph only, so the arm's
bite rode on how the prose happened to be split into paragraphs — a merged
single-block enumeration tied the control's own paragraph and, on the stable
sort, outranked it by document order, making the negative control dead).
No paragraph selection survives here; the verdict is a function of tokens,
not of layout. OQ-2 correction (2026-12-15): that sentence aged out — main's
Spawn-roster prose became a second home for the session-post token, so a
whole-region completeness read let a deletion from the DEFINITION hide behind
the mention. Completeness now rides the two scored allow-set paragraphs
(anchor-located, exactly-one-home asserted); purity stays whole-region.
"""
import json
import re
import subprocess
import sys

path, lib = sys.argv[1], sys.argv[2]
rows = json.loads(subprocess.run([sys.executable, lib, "perms", path], check=True,
                                 stdout=subprocess.PIPE).stdout)
granted = [r["resource"] for r in rows if r.get("action") == "shell" and r.get("effect") == "allow"]
text = open(path, encoding="utf-8").read()
body = text.split("---\n", 2)[-1]
start = body.find("## The reconciler")
end = body.find("## Compaction & fresh-start")
assert start != -1 and end != -1 and start < end, "the Reconciler section or the compaction heading is missing"
region = body[start:end]
spans = {s.strip() for s in re.findall(r"`([^`]+)`", region)}
# OQ-2 re-pin (2026-12-15, cf-259 base): completeness rides the DEFINITION
# paragraphs of the scored allow-set, not the whole region — main's Spawn-roster
# prose is now a second home for the session-post token, and a whole-region
# read let a deletion from the definition hide behind that mention (the p5
# class: one home for the DEFINITION; a mention is not a definition). The
# purity leg below stays whole-region, unchanged.
def definition_para(anchor):
    hits = [p for p in region.split("\n\n") if anchor in p]
    if len(hits) != 1:
        print(f"definition anchor {anchor!r} appears in {len(hits)} paragraphs — the scored allow-set needs exactly one home (a duplicated definition is drift)")
        sys.exit(1)
    return hits[0]
def_spans = set()
for anchor in ("rows sit behind it", "are the whole rest"):
    def_spans |= {s.strip() for s in re.findall(r"`([^`]+)`", definition_para(anchor))}
missing = [g for g in granted if g not in def_spans]
if missing:
    print(f"the scored allow-set paragraphs never name the granted verbs {missing} as a complete quoted token")
    sys.exit(1)
VERB = re.compile(r"^(opencode|bash|sh|zsh|git|find|grep|cat|ls|pwd|date|id|sed|awk|python\d?|node|jq)\b")
# Two pre-existing bullet-list compressions (the duties bullets, not the
# allow-set blocks): get/patch/post is a three-verb shorthand over the
# session-row family, and the session-id placeholder line names the PATCH
# shape with a literal id slot. Both predate C05, are prose abbreviations of
# granted surface rather than grants themselves, and sit OUTSIDE the allow-set
# blocks, so they are whitelisted token-for-token instead of weakening the
# region-wide purity scan — any other command-shaped token, anywhere in the
# region, still has to be a granted verb.
WHITELIST = {
    "opencode api get/patch/post /api/session*",
    "opencode api patch /api/session/<id>",
}
extra = [s for s in sorted(spans) if VERB.match(s) and s not in granted and s not in WHITELIST]
if extra:
    print(f"the body names {extra}, which the permission block does not grant")
    sys.exit(1)
print("ok")
PY

# --- a1: parity between the granted shell rows and the prose --------------
for f in "$RECON_SRC" "$RECON_GEN"; do
  python3 "$TMP/allowset.py" "$f" "$LIB" >/dev/null || fail "a1: $f's body and its shell grant rows do not name the same verbs"
done
ok "a1: the allow-set paragraph and the parsed shell grants agree in both directions (source and mirror)"

# --- a2: the negative-control battery — every mutant must redden a1 -------
# Merged is the decisive layout-independence control: one block naming all
# twelve grants plus the ungranted bash scripts verb, standing where the real
# prose still sits in two blocks. Inject7/Inject5 drop the same ungranted verb
# into the seven-verb session block and the five-verb bare-reads block
# (the five-verb site had no control at all before — the scored-paragraph form
# only ever read the seven-verb block). Stale is the anti-aspiration mutant: a
# real-looking but ungranted get form. DropPost/DropLs/DropPwd delete a prose
# mention whose text survives as a substring of a longer granted row — the
# three blind spots of the old substring completeness.
# OQ-2 (2026-12-15): DupDef joins the battery — the duplicated-DEFINITION
# control for the definition-home completeness form (main's Spawn-roster
# mention is legitimate and stays green; a second scored block is drift).
python3 - "$RECON_SRC" "$TMP" "$LIB" <<'PY' || fail "a2: could not build the mutants (the negative controls would be vacuous)"
import json, subprocess, sys
src, tmp, lib = sys.argv[1:4]
rows = json.loads(subprocess.run([sys.executable, lib, "perms", src], check=True, stdout=subprocess.PIPE).stdout)
granted = [r["resource"] for r in rows if r.get("action") == "shell" and r.get("effect") == "allow"]
assert len(granted) >= 5, f"only {len(granted)} shell grants parsed — the mutant cannot be built"
text = open(src, encoding="utf-8").read()

def mutant(name, old, new, count=1):
    global text
    t = open(src, encoding="utf-8").read()
    assert t.count(old) >= count, f"anchor for {name} not found — fixture fault"
    t = t.replace(old, new)
    assert t != open(src, encoding="utf-8").read(), f"mutant {name} changed nothing — fixture fault"
    open(f"{tmp}/a2-{name}.md", "w", encoding="utf-8").write(t)

i = text.find("## Compaction & fresh-start")
assert i != -1, "no compaction heading to anchor the mutant on"
para = "Shell verbs this contract may use: " + ", ".join(f"`{g}`" for g in granted) + ", `bash scripts/session-origin.sh`.\n\n"
open(f"{tmp}/a2-Merged.md", "w", encoding="utf-8").write(text[:i] + para + text[i:])
mutant("Inject7", "`opencode api post /api/session*/interrupt*`.",
       "`opencode api post /api/session*/interrupt*`, `bash scripts/session-origin.sh`.")
mutant("Inject5", "`pwd *` are the whole rest",
       "`pwd *`, `bash scripts/session-origin.sh` are the whole rest")
mutant("Stale", "`opencode api get /api/session*`,",
       "`opencode api get /api/session*`, `opencode api get /api/session/*`,")
mutant("DropPost", "`opencode api post /api/session*`, ", "")
mutant("DropLs", "`ls`, ", "")
mutant("DropPwd", "`pwd`, ", "")
# DupDef: clone the scored session block to a second paragraph inside the
# region — the definition-home leg of allowset must redden on it.
dup_para = next(p for p in text.split("\n\n") if "rows sit behind it" in p)
t = open(src, encoding="utf-8").read()
t = t.replace("## Compaction & fresh-start", dup_para + "\n\n## Compaction & fresh-start", 1)
assert t != open(src, encoding="utf-8").read(), "mutant DupDef changed nothing — fixture fault"
open(f"{tmp}/a2-DupDef.md", "w", encoding="utf-8").write(t)
PY
for m in Merged Inject7 Inject5 Stale DropPost DropLs DropPwd DupDef; do
  if python3 "$TMP/allowset.py" "$TMP/a2-$m.md" "$LIB" >/dev/null 2>&1; then
    fail "a2: NEGATIVE CONTROL FAILED — the parity check accepted mutant $m (the guard cannot catch the drift it exists for)"
  fi
  ok "a2: mutant $m rejected"
done

# --- a3: the catch-all stays denied and the two traps are distinct --------
python3 - "$RECON_SRC" <<'PY' || fail "a3: the paragraph does not carry the deliberate narrowness and both traps as checkable sentences"
import re, sys
body = open(sys.argv[1], encoding="utf-8").read().split("---\n", 2)[-1]
assert re.search(r"(catch-all|catch all)", body, re.I) and re.search(r"not widened|never widened|stays denied|denied on purpose", body, re.I), \
    "the body never says the shell catch-all stays denied on purpose (the closed D2)"
assert re.search(r"typeof tools?\.", body) and re.search(r"not a liveness|never a liveness|still reports? a function|reports? a function", body, re.I), \
    "trap one is missing: typeof is not a liveness test for the pipeline_* family"
assert re.search(r"re-?read the (array|block|permission)", body, re.I), \
    "trap two is missing: a denied probe is a permission verdict, re-read the array before concluding"
assert re.search(r"bash scripts/", body), "the body never states the bash scripts/* absence (the denial the card hit)"
PY
ok "a3: the narrowness statement and both traps are present, including the stated bash scripts/* absence"

# --- a4: the agent body stays repo-agnostic ------------------------------
for f in "$RECON_SRC" "$RECON_GEN"; do
  n=$(grep -c 'wekan\.spencerslab\.com' "$f" || true)
  [ "$n" -eq 0 ] || fail "a4: $f hard-codes the WeKan host $n times (agent bodies stay repo-agnostic; the host lives in the boards skill)"
  m=$(grep -c 'pipelineNoop' "$f" || true)
  [ "$m" -eq 0 ] || fail "a4: $f re-types the marker key literal $m times (N3's single-home law; the body cites the subsection)"
done
grep -q 'wekan\.spencerslab\.com' "$BOARD_SRC" || fail "a4: the boards skill no longer carries the host either — the host moved out of its only home"
ok "a4: no WeKan host and no marker key in the agent pair; the boards skill keeps the host"

# --- a5: the S1 pointer cites, it never restates -------------------------
python3 - "$RECON_SRC" "$RECON_GEN" <<'PY' || fail "a5: the always-link pointer bullet is missing, or it restates the link mechanics the boards skill owns"
import re, sys
for path in sys.argv[1:]:
    body = open(path, encoding="utf-8").read().split("---\n", 2)[-1]
    m = re.search(r"^[ \t]*[-*].{0,400}always-?link.{0,400}$", body, re.I | re.M)
    assert m, f"{path}: no bullet citing the boards skill's Always-link rule"
    line = m.group(0)
    assert re.search(r"boards", line, re.I), f"{path}: the pointer does not cite the boards skill as the authority"
    assert "/b/<board_id>" not in line and "http" not in line, f"{path}: the pointer restates a URL shape instead of citing its home"
    assert re.search(r"session|PR|issue", line), f"{path}: the pointer does not cover the session/PR/issue surfaces it cites for"
PY
ok "a5: the S1 pointer bullet cites the boards authority and restates no mechanics"

# --- a6: the stable title, once per copy, never in a loop file -----------
for f in "$RECON_SRC" "$RECON_GEN"; do
  n=$(grep -c 'Agent Card Reconcile Loop' "$f" || true)
  [ "$n" -eq 1 ] || fail "a6: $f carries the stable title $n times, want exactly once (the S3 breadcrumb)"
done
for f in .agents/loops/card-reconcile.md .agents/loops/pipeline-worker.md; do
  [ -f "$f" ] || continue
  n=$(grep -c 'Agent Card Reconcile Loop' "$f" || true)
  [ "$n" -eq 0 ] || fail "a6: $f names the title — a loop-file body edit rotates the approved loopFingerprint (owner-owned, and this ticket forbids it)"
done
ok "a6: the title appears exactly once per agent copy and never in either loop file"

# --- a7: the grant block is untouched by this chunk ----------------------
python3 - "$LIB" "$RECON_SRC" <<'PY' || fail "a7: the reconcile permission block drifted — C05 is body-only, C03 owns the rows"
import json, subprocess, sys
lib, path = sys.argv[1], sys.argv[2]
rows = json.loads(subprocess.run([sys.executable, lib, "perms", path], check=True, stdout=subprocess.PIPE).stdout)
got = [r["action"] for r in rows if str(r.get("action", "")).startswith("pipeline_")]
assert got == ["pipeline_reconcile_state", "pipeline_status"], f"pipeline rows are {got} (C03's pair, nothing more, nothing less)"
PY
ok "a7: the agent still carries exactly C03's two pipeline rows (no grant rode in on the prose commit)"

# --- a8: the compaction section and the MUST-load list are untouched -----
python3 - "$RECON_SRC" <<'PY' || fail "a8: the MUST-load skill trio or the compaction paragraph moved (C05 leaves both alone)"
import sys
text = open(sys.argv[1], encoding="utf-8").read()
for tok in ("/wekan-mcp", "/boards", "/opencode", "## Compaction & fresh-start", "metadata.pipelineDispatcher"):
    assert tok in text, f"{tok} is gone from the agent body"
PY
ok "a8: the MUST-load trio, the compaction paragraph and the dispatcher marker bullet all survived"

run_suite tests/card-reconcile/surface.sh
run_suite tests/agent-narratives/surface.sh
run_suite tests/noop-marker/surface.sh
run_suite tests/cf140-drift/surface.sh
run_suite tests/dispatcher/surface.sh

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
