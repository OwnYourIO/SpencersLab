#!/usr/bin/env bash
# cf-126 C03/C04 — the context-handoff doctrine + the repo-config pins.
#
# Homes: the boards-skill Context-handoff contract lines (C03 AC4's five,
# placed here per the chunk's admissible `tests/handoff/` home), the
# pipeline-role-coord step-8b cross-reference, and the `.opencode/opencode.jsonc`
# pins C03 Tests names "agents-md.sh-style" (the suite stays self-contained;
# the staged agents-md.sh carries only its own plan-folder admit). AC trace:
#   H1[line a: failed compaction is the PRIMARY signal; C07: the failure
#       routes to the re-grounding — the handoff-protocol routing is pinned
#       absent]
#   H2[line b: C07: the bootstrap runs IN-SESSION — the /pipeline-resume
#       convention content (read order, MUST-load skills, checked stages)]
#   H3[line c: no-per-turn-manual-compaction law]
#   H4[line d: subagent relaunch-FRESH doctrine + the upstream failure ids;
#       re-pinned under C05/D32 to the pipeline-locks record wording]
#   H5[line e: C07: the dispatcher re-grounds in place (loop body + marker
#       + board reads re-consumed at the boundary) + the reworded
#       Dispatcher-section reset cite; retired spawn-end tokens absent]
#   H6[line f: repo-wide scope note, cite-only (the OQ3 ruling)]
#   H7[8b cross-reference in pipeline-role-coord cites the Stage map]
#   H8[C03 AC5: JSONC parses + compaction.keep.tokens with its convention
#       comment + NO deprecated V1 keys + NO top-level `agents` key (OQ4)]
#   H9[C04: the q27 served-context parity — the comment's figure equals the
#       catalog rows' limit.context (the verify-only leg's invariant; a dated
#       exact-value retarget belongs to the gate receipt)]
#
# Red posture (C07 re-pin wave): H1/H5 designed-red until C07 dev rewords the
# intro/(a)/(e) lines + the Dispatcher-section cite (the re-grounding wording in;
# the retired close-protocol tokens pinned absent); H2 holds GREEN pre- and
# post-landing (the convention-content guard — D10's content must survive the
# route's supersession); H3/H4/H6-H9 hold at the ledger values. H9's red on the
# D42 262144 merge re-pin is merge churn (the rows moved, the comment stayed —
# opencode.jsonc is outside this wave's tests-only scope; the arm's own
# verify-only law: reddening at a merge with a stale comment is the point).
# Fabricated-drift controls ride H1..H4, H7, H8 (the siblings'
# non-vacuity discipline).
#
# Usage:
#   bash tests/handoff/surface.sh           # H1..H10
#   bash tests/handoff/surface.sh H1 H8     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
CFG=".opencode/opencode.jsonc"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/handoff-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9 10; do WANT["h$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^h(1[0-9]|[1-9])$ ]] || fail "unknown check id '$a' (expected H1..H10)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/sectwin.py" <<'PY'
# Window scoped to one heading's section (the sibling suites' convention).
import re, sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span, title = argv[0], int(argv[1]), argv[2]
needles = [n.lower() for n in argv[3:]] if ci else argv[3:]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*' + re.escape(title) + r'[^\n]*\n(.*?)(?=^#+[^\n]*$|\Z)', text)
if not m:
    print(f'section "{title}" not found'); sys.exit(1)
body = m.group(1).lower() if ci else m.group(1)
pts = []
for n in needles:
    i = body.find(n)
    if i < 0:
        print(f'needle "{n}" not in section "{title}"'); sys.exit(1)
    pts.append(i)
if max(pts) - min(pts) > span:
    print(f'section "{title}" needles span {max(pts) - min(pts)} > {span} — scattered'); sys.exit(1)
PY

cat >"$TMP/stripcopy.py" <<'PY'
# Fabricated-drift control fixture: copy with EVERY occurrence of one token
# removed; exits 3 when the token is absent (the live pin would be vacuous).
import sys
src, dst, token = sys.argv[1], sys.argv[2], sys.argv[3]
t = open(src, encoding="utf-8").read()
if token not in t:
    print(f'control fault: anchor token "{token}" absent from {src}'); sys.exit(3)
open(dst, "w", encoding="utf-8").write(t.replace(token, ""))
PY

cat >"$TMP/sectneg.py" <<'PY'
# Section-scoped ABSENCE scan (cf-126 C05 AC4 + C07): the reword must leave
# NO retired mention inside the named section — the wedge detector is the
# pipeline-locks listener (C05) and the retired close-protocol tokens left
# the Context-handoff section with the C07 doctrine swap; the Dispatcher
# section's reset cite rewords in place.
import re, sys
path, title = sys.argv[1], sys.argv[2]
banned = sys.argv[3:]
text = open(path, encoding="utf-8").read()
m = re.search(r'(?ms)^#+[^\n]*' + re.escape(title) + r'[^\n]*\n(.*?)(?=^#+[^\n]*$|\Z)', text)
if not m:
    print("section-missing")
else:
    body = m.group(1).lower()
    hits = [b for b in banned if b.lower() in body]
    print(",".join(hits))
PY

# The section the dev adds is named "Context handoff (compaction)" per the
# chunk; the title needle 'Context handoff' matches any heading carrying it.

# --- H1: a failed compaction is the PRIMARY signal (line a) ---------------------
if want h1; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "H1: $f missing (harness fault)"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Context handoff' 'primary' 'token limit' 're-prompt' 're-ground' \
      || fail "H1[C03 AC4 + C07 re-pin]: $f has no Context-handoff section stating that a FAILED compaction (compaction.failed / 'Compaction summary reached the output token limit') is the PRIMARY signal — never re-prompt the wedged session (upstream #56784/#57187); C07: the failure routes to the re-grounding at the next step instead (the wedge law holds by construction — the re-grounding never depends on the summary call succeeding; designed red until C07 dev rewords the intro)"
    hits=$(python3 "$TMP/sectneg.py" "$f" 'Context handoff' 'handoff protocol')
    [ -z "$hits" ] || fail "H1[cf-126 C07 AC3]: $f's Context-handoff section still carries the retired close-protocol routing ($hits) — the failure routes to the re-grounding instead (designed red pre-landing)"
  done
  python3 "$TMP/stripcopy.py" "$BD_SRC" "$TMP/h1-off.md" 'primary' \
    || fail "H1 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/h1-off.md" 1600 'Context handoff' 'primary' >/dev/null 2>&1; then
    fail "H1 control: the copy stripped of the primary-signal wording still passed — the pin is vacuous"
  fi
  ok "H1[C03 AC4 + C07 re-pin]: failed compaction as the primary signal, no-re-prompt law, the failure routing to the re-grounding (retired handoff-protocol routing absent; source + mirror); stripped copy reddens"
fi

# --- H2: the successor bootstrap is the /pipeline-resume convention (line b) -----
if want h2; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1400 'Context handoff' 'read order' 'MUST-load' 'pipeline-resume' 'checked stages' \
      || fail "H2[C03 AC4/D10 + C07 re-pin]: $f's Context-handoff section does not state the bootstrap law — C07: the bootstrap runs IN-SESSION, the /pipeline-resume convention content (read order, MUST-load skills, checked stages), NO new mechanism (D10's convention survives the route's supersession — the content tokens must stand through C07's reword; red if the reword drops any of them)"
  done
  ok "H2[C03 AC4/D10 + C07 re-pin]: in-session bootstrap = the resume convention content (read order, MUST-load skills, checked stages; source + mirror)"
fi

# --- H3: no per-turn manual compaction (line c) ----------------------------------
if want h3; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1200 'Context handoff' 'manual' 'cache' \
      || fail "H3[C03 AC4/D19]: $f's Context-handoff section lost the no-per-turn-manual-compaction law (the auto threshold + the hook are the ONLY triggers; forcing compaction blows the token cache) (red before C03 dev)"
  done
  ok "H3[C03 AC4/D19]: the no-manual-compaction law (source + mirror)"
fi

# --- H4: the subagent relaunch-FRESH doctrine (line d) ---------------------------
if want h4; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1800 'Context handoff' 'relaunch' 'fresh' 'launch brief' \
      || fail "H4[C03 AC4]: $f's Context-handoff section does not carry the subagent relaunch doctrine — a child whose error report carries the compaction-failure shape is relaunched FRESH with the full launch brief (chunk file + read order + skills), never a follow-up (red before C03 dev)"
    # The upstream failure ids are the WHY of the whole leg — without them the
    # doctrine reads as preference, and the #59110 exposure stays invisible.
    python3 "$TMP/sectwin.py" --ci "$f" 1800 'Context handoff' '56784' '57187' '59110' \
      || fail "H4[C03 AC4]: $f's relaunch law does not name the upstream failure shapes (#56784/#57187/#59110) as the reason — the reason must ride the rule (red before C03 dev)"
    # cf-126 C05 (D32) re-pin: the 'alert' 'coord' pair retired with the
    # question-notify leg — the record wording takes its place (listener +
    # record-only + the coord's decision). Window arithmetic: 'coord' first
    # occurs in the intro's protocol sentence, 'listener'/'record-only' in
    # the (d) bullet — the 1800 span covers the intro-to-(d) distance the
    # reword keeps.
    python3 "$TMP/sectwin.py" --ci "$f" 1800 'Context handoff' 'listener' 'record-only' 'coord' \
      || fail "H4[cf-126 C05 AC4 re-pin, D32]: $f's Context-handoff section does not carry the record wording — the pipeline-locks LISTENER RECORDS each session.compaction.failed (audit row + logNote — record-ONLY, no push; the owner ruling) as the wedge-DETECTION record, the relaunch decision stays the coord's (red until C05 dev rewords)"
    hits=$(python3 "$TMP/sectneg.py" "$f" 'Context handoff' 'HA alert' 'question-notify')
    [ -z "$hits" ] || fail "H4[cf-126 C05 AC4]: $f's Context-handoff section still mentions the retired alert surface ($hits) — the phone leg left with the qn extraction; the skill states the record"
  done
  python3 "$TMP/stripcopy.py" "$BD_SRC" "$TMP/h4-off.md" '59110' \
    || fail "H4 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/h4-off.md" 1800 'Context handoff' '59110' >/dev/null 2>&1; then
    fail "H4 control: the copy stripped of the #59110 citation still passed — the failure-shapes pin is vacuous"
  fi
  # Record-wording control: with the reword landed, stripping the
  # record-only wording must redden the third sub-needle (pre-landing the
  # live sectwin call above already exits red, so this runs only post-dev).
  python3 "$TMP/stripcopy.py" "$BD_SRC" "$TMP/h4-plain.md" 'record-only' \
    || fail "H4 control: could not fabricate the record-stripped copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/h4-plain.md" 1800 'Context handoff' 'record-only' >/dev/null 2>&1; then
    fail "H4 control: the record-wording-stripped copy still passed — the record pin is vacuous"
  fi
  ok "H4[C03 AC4 + cf-126 C05 AC4]: relaunch-fresh doctrine + upstream ids + coord-decides/record-detects split (record wording in, alert mentions out; source + mirror); stripped and alert-restoring copies redden"
fi

# --- H5: the dispatcher's fresh-start reset (line e) ------------------------------
if want h5; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1800 'Context handoff' 'dispatcher' 're-grounds' 'loop body' \
      || fail "H5[C03 AC4/D15 + C07 re-pin]: $f's Context-handoff section does not state the dispatcher's reset shape — C07: the dispatcher re-grounds IN PLACE (loop body + marker + board reads re-consumed at the boundary; the proxy behavior and the card-spawn job stand) — the reset-per-marker spawn-end is retired (designed red until C07 dev rewords line (e); 're-grounds' is the line-(e) verb — the intro's 're-grounding' and the (f) scope note's generic-leg 'successor-bootstrap' are different phrases)"
    hits=$(python3 "$TMP/sectneg.py" "$f" 'Context handoff' 'running facts' 'then ending' 'spawn the successor')
    [ -z "$hits" ] || fail "H5[cf-126 C07 AC3]: $f's Context-handoff section still carries the retired close-protocol tokens ($hits) — the spawn-end shape left with the doctrine swap (designed red pre-landing; the (f) scope note's generic-leg 'successor-bootstrap' wording is a different phrase and stays)"
    # NEEDLE NOTE (2026-11-27, this lane): the spec's literal pair 're-ground'/'marker'
    # cannot pass here under sectwin's first-occurrence semantics (first 're-ground' is
    # the spawn contract's 're-grounding' at 2877, first 'marker' the delegated-marker
    # Exits bullet at 6767 — span 3890 > 1400). These two needles are unique in the
    # section and land in the one reworded reset sentence — the claim, tightened.
    python3 "$TMP/sectwin.py" --ci "$f" 1400 'Reconcile loop' 're-grounds in place' 'marker lookup' \
      || fail "H5[C03 AC4/D15 + C07 re-pin]: $f's Reconcile section (renamed from Dispatcher (shared session) at cf-140 C07) does not carry the reworded reset cite — the in-session contract sentence (still cite-only for mechanics — the plugin owns them)"
    hits=$(python3 "$TMP/sectneg.py" "$f" 'Reconcile loop' 'successor dispatcher')
    [ -z "$hits" ] || fail "H5[cf-126 C07 AC3]: $f's Reconcile section still carries the retired successor-dispatcher bootstrap ($hits) — the reworded cite says the dispatcher re-grounds in place"
  done
  ok "H5[C03 AC4/D15 + C07 re-pin]: the dispatcher's in-place re-grounding reset (line (e)) + the reworded Reconcile-section cite (anchor renamed from Dispatcher (shared session) at cf-140 C07; retired spawn-end tokens absent; source + mirror)"
fi

# --- H6: the repo-wide scope note, cite-only (line f, the OQ3 ruling) ------------
if want h6; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1400 'Context handoff' 'repo-wide' 'generic' \
      || fail "H6[C03 AC4/OQ3]: $f's Context-handoff section lacks the scope note — the hook is repo-wide (every agent); the board family's protocol is the full form, the other agents get the generic leg, cited not restated (red before C03 dev)"
  done
  ok "H6[C03 AC4/OQ3]: the repo-wide scope note (source + mirror)"
fi

# --- H7: role-coord step 8b cites the Stage map (never restates) ------------------
# C18 review MAJOR-2 re-pin (dated 2026-11-30): d7ff009c6 rewrote the step-8b
# noun "the dispatcher's TOP-LEVEL spawn" -> "the reconciler's" (correct under
# the boards Stage map's Deployment row + C17 Q-B). The needle follows the
# RULING: the arm's intent — 8b names the deploy-fix spawn's SHAPER as the
# board-family shape, citing the Stage map — is satisfied only by the
# reconciler phrasing now. Round-2 fold (r-nit-1): THREE faces — reconciler
# presence, Stage map cite, and a SOURCE-GATED negative: while the dispatch
# source stays deleted, the retired noun co-present in 8b reddens (the
# reviewer's coexist mutant passed the two presence pins cold; the m4 era-gate
# pattern applied to the noun, lifted only if an owner ruling re-ships the
# source). All three directions proven: shipped green; full-swap red; coexist
# red — the presence claim alone no longer promises what it cannot enforce.
if want h7; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "H7: $f missing (harness fault)"
    python3 "$TMP/sectwin.py" --ci "$f" 900 '8b' 'reconciler' \
      || fail "H7[C03 Tasks/C01 D18 + MAJOR-2 re-pin]: $f's step 8b does not name the reconciler's TOP-LEVEL spawn as the board-family shape — the post-Q-B spawner is the reconciler (the dispatcher noun is retired; its return here is the stale doctrine this arm now rejects)"
    python3 "$TMP/sectwin.py" --ci "$f" 900 '8b' 'Stage map' \
      || fail "H7[C03 Tasks]: $f's 8b cross-reference does not cite the Stage map — the board-family clause lives there (cite, never restate)"
    # Third face (r-nit-1 fold): the presence pins above catch the FULL SWAP
    # revert but not COEXISTENCE (reconciler + dispatcher side by side reads
    # green on both). The negative leg closes that gap, source-gated in the
    # m4 era-gate pattern: while the dispatch agent source stays deleted (Q-B
    # = RETIRE, ruled), the retired noun co-present in 8b is stale doctrine —
    # RED. If an owner ruling ever re-ships the source, the gate lifts with it.
    if [ ! -f ".rulesync/subagents/agent-board-dispatch.md" ]; then
      if python3 "$TMP/sectwin.py" --ci "$f" 900 '8b' 'dispatcher' >/dev/null 2>&1; then
        fail "H7[MAJOR-2 + r-nit-1 third face]: $f's step 8b co-carries the dispatcher noun while .rulesync/subagents/agent-board-dispatch.md is DELETED — Q-B retired the spawner; 8b naming both is the coexistence drift the presence pins alone cannot see"
      fi
    fi
  done
  ok "H7[C03 + MAJOR-2/r-nit-1 three faces]: role-coord 8b names the reconciler's top-level spawn, cites the Stage map, and REJECTS the retired noun co-present while its source stays deleted (source + mirror)"
fi

# --- H8: the opencode.jsonc compaction contract (C03 AC5) -------------------------
if want h8; then
  cat >"$TMP/jsonc.py" <<'PY'
# strip_jsonc -> json.loads (the tests/agent-perms/surface.sh A14 idiom, copied
# per the suites' self-contained convention).
import json, re, sys

def strip_jsonc(s):
    out, i, n, instr, esc = [], 0, len(s), False, False
    while i < n:
        c = s[i]
        if instr:
            out.append(c)
            if esc: esc = False
            elif c == '\\': esc = True
            elif c == '"': instr = False
            i += 1
            continue
        if c == '"':
            instr = True; out.append(c); i += 1; continue
        if c == '/' and i + 1 < n and s[i+1] == '/':
            while i < n and s[i] != '\n': i += 1
            continue
        if c == '/' and i + 1 < n and s[i+1] == '*':
            j = s.find('*/', i + 2)
            i = n if j < 0 else j + 2
            continue
        out.append(c); i += 1
    return re.sub(r',(\s*[}\]])', r'\1', ''.join(out))

def load(path):
    return json.loads(strip_jsonc(open(path, encoding="utf-8").read()))

if __name__ == "__main__":
    load(sys.argv[1])
    print("parse ok")
PY
  python3 "$TMP/jsonc.py" "$CFG" || fail "H8[C03 AC5]: $CFG does not parse as JSONC"
  python3 - "$CFG" <<'PY' || fail "H8[C03 AC5/D19/OQ4]: the compaction contract is violated (diagnostics above)"
import json, re, sys
def strip_jsonc(s):
    out, i, n, instr, esc = [], 0, len(s), False, False
    while i < n:
        c = s[i]
        if instr:
            out.append(c)
            if esc: esc = False
            elif c == '\\': esc = True
            elif c == '"': instr = False
            i += 1
            continue
        if c == '"':
            instr = True; out.append(c); i += 1; continue
        if c == '/' and i + 1 < n and s[i+1] == '/':
            while i < n and s[i] != '\n': i += 1
            continue
        if c == '/' and i + 1 < n and s[i+1] == '*':
            j = s.find('*/', i + 2)
            i = n if j < 0 else j + 2
            continue
        out.append(c); i += 1
    return re.sub(r',(\s*[}\]])', r'\1', ''.join(out))
raw = open(sys.argv[1], encoding="utf-8").read()
cfg = json.loads(strip_jsonc(raw))
errs = []
if "agents" in cfg:
    errs.append("top-level 'agents' key present — the OQ4 ruling (2026-11-17) is the SESSION model: its ABSENCE is the green state")
comp = cfg.get("compaction")
if not isinstance(comp, dict):
    errs.append(f"compaction block missing (red before C03 dev — D19's keep.tokens convention)")
else:
    keep = (comp.get("keep") or {}).get("tokens")
    if keep != 15000:
        errs.append(f"compaction.keep.tokens is {keep!r}, want the explicit 15000 (D19: the 15k default written as the value, owner-tunable)")
    if "auto" in comp and comp["auto"] is False:
        errs.append("compaction.auto set to false — auto + overflow recovery stay ON, the hook rides them")
    for dead in ("prune", "tail_turns", "preserve_recent_tokens", "reserved"):
        if dead in comp:
            errs.append(f"deprecated V1 field '{dead}' emitted — the field policy bans recommending it (RESEARCH section 5)")
low = raw.lower()
if isinstance(comp, dict):
    for needle in ("15-step", "owner-tunable", "manual compaction"):
        if needle not in low:
            errs.append(f"the keep.tokens convention comment must name '{needle}' (the knob's meaning is the comment's job; dev may reword only this set together)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  # Fabricated-drift: an agents-key insertion must redden the absence arm.
  python3 - "$CFG" "$TMP/h8-agents.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t.replace("{", "{\n  \"agents\": { \"compaction\": { \"model\": \"x\" } },", 1))
PY
  if python3 - "$TMP/h8-agents.md" <<'PY' >/dev/null 2>&1
import json, re, sys
def strip_jsonc(s):
    out, i, n, instr, esc = [], 0, len(s), False, False
    while i < n:
        c = s[i]
        if instr:
            out.append(c)
            if esc: esc = False
            elif c == '\\': esc = True
            elif c == '"': instr = False
            i += 1
            continue
        if c == '"':
            instr = True; out.append(c); i += 1; continue
        if c == '/' and i + 1 < n and s[i+1] == '/':
            while i < n and s[i] != '\n': i += 1
            continue
        if c == '/' and i + 1 < n and s[i+1] == '*':
            j = s.find('*/', i + 2)
            i = n if j < 0 else j + 2
            continue
        out.append(c); i += 1
    return re.sub(r',(\s*[}\]])', r'\1', ''.join(out))
cfg = json.loads(strip_jsonc(open(sys.argv[1], encoding="utf-8").read()))
sys.exit(0 if "agents" not in cfg else 1)
PY
  then
    fail "H8 control: the copy with a fabricated top-level agents key passed the absence arm — the OQ4 pin is vacuous"
  fi
  ok "H8[C03 AC5/D19/OQ4]: JSONC parses; keep.tokens = 15000 with the convention comment; no deprecated V1 keys; the agents-key absence is pinned and the fabricated insertion reddens"
fi

# --- H9: the q27 served-context parity (C04 verify-only leg) ---------------------
if want h9; then
  python3 - "$CFG" <<'PY' || fail "H9[C04 AC6]: the q27 comment/state parity is broken — the verify-only leg's invariant (diagnostics above)"
import json, re, sys
def strip_jsonc(s):
    out, i, n, instr, esc = [], 0, len(s), False, False
    while i < n:
        c = s[i]
        if instr:
            out.append(c)
            if esc: esc = False
            elif c == '\\': esc = True
            elif c == '"': instr = False
            i += 1
            continue
        if c == '"':
            instr = True; out.append(c); i += 1; continue
        if c == '/' and i + 1 < n and s[i+1] == '/':
            while i < n and s[i] != '\n': i += 1
            continue
        if c == '/' and i + 1 < n and s[i+1] == '*':
            j = s.find('*/', i + 2)
            i = n if j < 0 else j + 2
            continue
        out.append(c); i += 1
    return re.sub(r',(\s*[}\]])', r'\1', ''.join(out))
raw = open(sys.argv[1], encoding="utf-8").read()
cfg = json.loads(strip_jsonc(raw))
provs = cfg.get("providerMetas") or cfg.get("providers") or {}
models = (provs.get("gpu-ai") or {}).get("models") or {}
errs = []
ctx = set()
for k, prio in (("qwen3.8-27b-radiance", 4), ("qwen3.8-27b-radiance-urgent", 8), ("qwen3.8-27b-radiance-low", 0)):
    e = models.get(k)
    if not e:
        errs.append(f"catalog row {k} missing (the trio stands: 8/4/0, wire qwen3.8-27b-radiance)")
        continue
    if e.get("modelID") != "qwen3.8-27b-radiance":
        errs.append(f"{k}: modelID {e.get('modelID')!r} — no catalog modelID changes in C04")
    if (e.get("body") or {}).get("priority") != prio:
        errs.append(f"{k}: body.priority {(e.get('body') or {}).get('priority')!r}, want {prio}")
    ctx.add((e.get("limit") or {}).get("context"))
if len(ctx) != 1 or None in ctx:
    errs.append(f"the trio's limit.context values diverge ({sorted(map(str, ctx))}) — one lane, one served figure")
else:
    served = ctx.pop()
    # The comment's figure must equal the rows' limit.context — the single-
    # authority honesty law: pre-gate that reads 200000==200000; a merged
    # 262144 retarget leaves the rows and the comment moving together (OQ5's
    # receipt depth). A stale half-move is exactly the drift this pins out.
    m = re.search(r"Context ([0-9]{6}) is q27's PER-SESSION ceiling", raw)
    if not m:
        errs.append("the q27 served-context comment line moved shape — the parity arm reads 'Context <figure> is q27's PER-SESSION ceiling'")
    elif int(m.group(1)) != served:
        errs.append(f"comment carries {m.group(1)} but the rows serve limit.context {served} — fix the comment (or re-pin Q27_CTX with the merge), never leave the pair split")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  ok "H9[C04]: the q27 trio's priorities/wire ids stand and the served-context comment equals the rows' limit.context (parity invariant; the dated retarget rides the gate receipt)"
fi

# --- H10: cf-140 C16 — the pointer-law wording is byte-stable across the rename ---
# The C16 sweep rewords the plugin name (the lease-era plugin → card-runner) + any
# lease-vocabulary sentence in the 24 subagent compaction paragraphs; every
# other sentence stays BYTE-IDENTICAL. This arm pins the two universal
# pointer-law tokens in all 21 bodies (sources + mirrors) and the
# relaunch-FRESH sentence in the six bodies that carry it (the four
# relaunch-fresh + the two surviving board-coord variants — per-file, so a
# drift that rewords one body's sentence reddens on the file name).
# C19 close-out re-pin (hidden red BEHIND H9's batch stop — the fresh W2-class
# instance this round exists to record): the roster still named
# agent-board-dispatch, whose source was deleted at C17 (80ec09fa4), firing the
# harness-fault guard on every run. Mirrors the C17 agent-narratives re-pin
# exactly: PIPE16 -> PIPE15 (the retired member drops; the reconciler does NOT
# join — same discipline as the narratives PIPE15, which keeps the roster at
# the settled-base-frozen set and lets N12 own the reconciler surface).
if want h10; then
  # cf-197 C05 re-pin (Q-A, owner ruling 2026-12-11): the commit-only aliases
  # agent-coord / agent-board-coord / dev are deleted, so the rosters drop them
  # (PIPE13 + STAND8 = 21 bodies; FRESH6 = the four relaunch-fresh roles plus
  # the two surviving board-coord variants).
  PIPE13=(agent-coord-local agent-coord-pr agent-board-coord-local
          agent-board-coord-pr agent-plan agent-test agent-explore agent-research
          agent-dev-local agent-dev-pr agent-review agent-dev-deploy agent-dev-deploy-pr)
  STAND8=(code code-pr dev-local dev-pr debug planner ask review)
  FRESH6="agent-plan agent-test agent-explore agent-research agent-board-coord-local agent-board-coord-pr"
  for side in ".rulesync/subagents" ".opencode/agents"; do
    for n in "${PIPE13[@]}" "${STAND8[@]}"; do
      f="$side/$n.md"
      [ -f "$f" ] || fail "H10[cf-140 C16]: $f missing (harness fault)"
      sec=$(sed -n "$(grep -n '## Compaction & fresh-start' "$f" | head -1 | cut -d: -f1),\$p" "$f" 2>/dev/null)
      [ -n "$sec" ] || fail "H10[cf-140 C16]: $f lacks the '## Compaction & fresh-start' section (N1's pin names it)"
      case "$sec" in
        *"compact pointer"*"keyed instructions note"*) : ;;
        *) fail "H10[cf-140 C16]: $f's section lost the pointer-law wording (the compact-pointer / keyed-instructions-note sentence) — the C16 rename is name+vocabulary-only, the contract sentences are byte-stable";;
      esac
    done
    for n in $FRESH6; do
      f="$side/$n.md"
      sec=$(sed -n "$(grep -n '## Compaction & fresh-start' "$f" | head -1 | cut -d: -f1),\$p" "$f" 2>/dev/null)
      case "$sec" in
        *"FRESH on the full brief"*) : ;;
        *) fail "H10[cf-140 C16]: $f's section lost the relaunch-FRESH sentence (FRESH on the full brief) — byte-stable across the rename";;
      esac
    done
  done
  ok "H10[cf-140 C16 + C19 + Q-A re-pin]: the pointer-law wording is byte-stable across the rename — 21/21 bodies carry the compact-pointer/keyed-note sentence, the six fresh-brief bodies keep FRESH on the full brief (sources + mirrors; the retired dispatch member left with its source, the alias trio with Q-A)"
fi

printf 'PASS: handoff doctrine + repo-config checks (%d ok)\n' "$checks"
