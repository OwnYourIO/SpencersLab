#!/usr/bin/env bash
# cf-267 — reconciler spawn-mechanics documentation surface suite
# (2026/2026-12-cf-267-chore-document-reconciler-spawn-mechanics, agent-test).
#
# Grep-span source<->mirror parity for the card's four friction items, per
# chunks/C01.md + chunks/C02.md "## Tests": every pinned literal must appear
# in BOTH the .rulesync source and the regenerated .opencode mirror (parity is
# the arm; rulesync --check stays the currency authority). Legs:
#
#   s1 [C01 AC1] the Reconcile spawn-contract paragraph carries the placement
#      law: the ignored shapes ("root"/"parentDirectory"/"projectID"/
#      ?directory=), the silent-201 / wrong-default-project failure mode,
#      pipeline_claim as the dead-on-arrival marker, creation-only +
#      PATCH-cannot-move.
#   s2 [C01 AC2] the same paragraph carries the verified working create shape
#      ("agent" + "location" + "directory", quoted) and the eight-stray cost
#      warning.
#   s3 [C01 AC3] the prompt-body law: flat {"text" shape, Missing key at,
#      Expected a valid JSON body, the argument-truncation cause, the ~1.2 KB
#      ceiling, a HANDOFF pointer; belt: the ~3.0 KB PATCH bound survives and
#      is never blended into the 1.2 KB sentence without a separation statement.
#   s4 [C01 AC4] the Long-form handoff Route paragraph names the 1.2 KB
#      ceiling beside the file-route framing.
#   s5 [C01 AC5] the agent-file Spawn roster section cites placement (location)
#      + the ceiling + the HANDOFF route + the spawn-contract home; belt: the
#      file gains no mechanics tokens beyond the citation.
#   s6 [C01 AC6] HOLD — the item-3 literal-prefix notes stay present at both
#      homes (confirm-only; green at base, must stay green through C01).
#   s7 [C02 AC1] negative census: zero route:flash-local / route:dense-local
#      hits across the boards + pipeline-kickoff sources AND mirrors.
#   s8 [C02 AC2] both edited bullets carry the literal anchor "Kickoff picker
#      mapping" and name pipeline-models; belt: no gpu-ai/<id> served model id
#      inside either passage.
#   s9 [C02 AC3] HOLD — pipeline-models source + mirror: the retired-table row
#      tokens present exactly once per file, and the pair unchanged vs the
#      computed fork point.
#
# C01 AC7 (zero permission-array lines) is NOT duplicated here: the
# reconciler grant contract is card-reconcile r1's pin and the battery is
# cf197's — both run in the plan's Commands and gate the chunk together.
#
# Red posture at the test tip (measured 2026-12-14, base 7fd5f519b):
#   s1-s5 DESIGNED RED until C01 lands (new documentation; no subject exists
#         yet), s7/s8 DESIGNED RED until C02 lands, s6/s9 GREEN at base and
#   HOLD through both chunks. A chunk review runs its own legs (C01: s1..s6,
#   C02: s7..s9); the final review runs the whole suite green.
# Baseline ledger (the zero-new-reds-by-attribution gate): at base every leg
#   of the four referenced suites is green — boards-deps 16/16, cf197 31/31,
#   card-reconcile 6/6, agent-narratives 15/15 (per-leg runs, 2026-12-14) —
#   so there is no pre-existing red to attribute: any red at a chunk tip is
#   this ticket's.
# cf197 ratchet ledger: BOARDS_SRC_PRE_C04 re-pinned at the 152,992 B test-tip
#   measurement in tests/cf197-permissions-audit/surface.sh (dated era block,
#   cf-254 C01 precedent; ticket FRICTION.md carries the pre-re-pin entry), so
#   the +4096 budget measures from the test tip and dev never edits tests.
#
# Offline-deterministic text pins; no server, no board call, no rulesync run.
#
# Usage:
#   bash tests/cf267-spawn-docs/surface.sh          # s1..s9
#   bash tests/cf267-spawn-docs/surface.sh s3 s7    # subset (ids case-insensitive)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
AG_SRC=".rulesync/subagents/agent-card-reconcile.md"
AG_GEN=".opencode/agents/agent-card-reconcile.md"
PK_SRC=".rulesync/skills/pipeline-kickoff/SKILL.md"
PK_GEN=".opencode/skills/pipeline-kickoff/SKILL.md"
PM_SRC=".rulesync/skills/pipeline-models/SKILL.md"
PM_GEN=".opencode/skills/pipeline-models/SKILL.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 10); do WANT["s$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^s([1-9]|10)$ ]] || fail "unknown check id '$a' (expected s1..s10)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

TMP=$(mktemp -d /tmp/opencode/cf267-spawn-docs.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# --- passage extractors --------------------------------------------------------
# sec = heading section (to the next heading of same/shallower level), para =
# the blank-line-delimited paragraph containing the anchor, bullet = the list
# item from the anchor to the next column-0 item or heading, line = every line
# containing the anchor. Exit 3 = anchor absent, so a missing passage fails the
# leg with its message instead of grepping an empty stream.
cat >"$TMP/ext.py" <<'PY'
import re, sys

mode, path, arg = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(path, encoding="utf-8").read().splitlines()

if mode == "line":
    hits = [ln for ln in lines if arg in ln]
    out = "\n".join(hits) if hits else None
elif mode == "para":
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
elif mode == "bullet":
    pat = re.compile(arg)
    start = next((i for i, ln in enumerate(lines) if pat.search(ln)), None)
    if start is None:
        out = None
    else:
        out = [lines[start]]
        for ln in lines[start + 1:]:
            if ln.startswith("- ") or re.match(r"^#{1,6}\s", ln):
                break
            out.append(ln)
        out = "\n".join(out)
else:
    raise SystemExit(f"unknown mode {mode!r}")

if out is None:
    sys.exit(3)
print(out)
PY

ext() { # ext MODE FILE ARG DST MSG — MSG is the fail text for an absent anchor
  python3 "$TMP/ext.py" "$1" "$2" "$3" >"$4" || fail "$5"
}

# --- s1 [C01 AC1]: the placement law in the spawn-contract paragraph ------------
if want s1; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    ext para "$f" '**The spawn contract**' "$TMP/s1.md" \
      "s1[$f]: no paragraph anchored '**The spawn contract**' — the placement law must land in the Reconcile spawn-contract paragraph (the chunk's home), designed red until C01"
    # AC1's five ignored shapes: "root" (quoted — the honored create shape's
    # /abs/repo/root path never quotes it alone) + parentDirectory + projectID +
    # ?directory= are the pinned needles; top-level "directory" rides s2's
    # quoted-token pin in the same paragraph, where the ignored enumeration and
    # the honored JSON shape both have to be readable.
    for needle in '"root"' 'parentDirectory' 'projectID' '?directory=' 'pipeline_claim' 'PATCH'; do
      grep -qF "$needle" "$TMP/s1.md" \
        || fail "s1[C01 AC1]: $f's spawn-contract paragraph lacks '$needle' — AC1 names the ignored shapes, the dead-on-arrival marker and the PATCH fact in ONE passage (designed red until C01)"
    done
    grep -qiE 'silent[a-z]*[ -]?ignor' "$TMP/s1.md" \
      || fail "s1[C01 AC1]: $f — no silent-ignore wording beside the ignored shapes (the failure mode is silence: a 201 and a wrong-project session, no error)"
    grep -qE '201([^0-9]|$)' "$TMP/s1.md" \
      || fail "s1[C01 AC1]: $f — the silent-201 answer is missing (the card's measured failure shape)"
    grep -qiE 'creation[- ]only' "$TMP/s1.md" \
      || fail "s1[C01 AC1]: $f — the creation-only fact is missing (PATCH cannot move location; the project is a birth certificate)"
    grep -qiE 'default project|wrong project' "$TMP/s1.md" \
      || fail "s1[C01 AC1]: $f — the wrong-default-project consequence is missing (no repo AGENTS.md, no dev-boards MCP, no card-runner plugin)"
  done
  ok "s1[C01 AC1]: placement law in the spawn-contract paragraph, both homes — ignored shapes + silent-201/wrong-project failure mode + pipeline_claim marker + creation-only/PATCH"
fi

# --- s2 [C01 AC2]: the working create shape + the eight-stray warning ------------
if want s2; then
  for f in "$BD_SRC" "$BD_GEN"; do
    ext para "$f" '**The spawn contract**' "$TMP/s2.md" "s2[$f]: spawn-contract paragraph absent (see s1)"
    for needle in '"agent"' '"location"' '"directory"'; do
      grep -qF "$needle" "$TMP/s2.md" \
        || fail "s2[C01 AC2]: $f — the spawn-contract paragraph lacks the quoted working-shape token $needle (the card's verified create call, 2026-12-14; designed red until C01)"
    done
    grep -qi 'stray' "$TMP/s2.md" \
      || fail "s2[C01 AC2]: $f — no stray-session cost warning in the paragraph (each bad spawn leaves a session to find and archive)"
    grep -qiE 'eight|8[ -](stray|session)' "$TMP/s2.md" \
      || fail "s2[C01 AC2]: $f — the stray warning never carries the eight count (the AD-267 filing round cost eight)"
  done
  ok "s2[C01 AC2]: working create shape (agent+location+directory, quoted) and the eight-stray warning in both homes"
fi

# --- s3 [C01 AC3]: the prompt-body law + the two bounds kept separate ------------
if want s3; then
  # Generator-first (the t14 wave rule): the blend checker and its two
  # fabricated controls exist on disk BEFORE the live legs, so the teeth are
  # re-derivable by a direct call even while the leg is designed red. The
  # checker is the suite's only negative-shape arm: a sentence carrying both
  # bounds without a separation statement is the blend the chunk forbids.
  cat >"$TMP/blend.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
CEIL = re.compile(r"1\.2 ?KB")
PATCH = re.compile(r"3\.0 ?KB")
SEP = re.compile(r"separat|distinct|differ|two bound|not one|never blend", re.I)
for sent in re.split(r"(?<=[.!?])\s+", text):
    if CEIL.search(sent) and PATCH.search(sent) and not SEP.search(sent):
        print(f"blended: {sent[:160]!r}")
        sys.exit(1)
PY
  printf 'keep each shell command under ~1.2 KB of payload; the metadata stays under the ~3.0 KB PATCH bound.\n' >"$TMP/s3-blend-violating.md"
  printf 'the ~1.2 KB prompt-body ceiling is a different bound from the ~3.0 KB PATCH metadata cap.\n' >"$TMP/s3-blend-separated.md"
  python3 "$TMP/blend.py" "$TMP/s3-blend-violating.md" >/dev/null 2>&1 \
    && fail "s3 control: the fabricated blended-sentence copy PASSED the belt — the arm is inert"
  python3 "$TMP/blend.py" "$TMP/s3-blend-separated.md" >/dev/null 2>&1 \
    || fail "s3 control: the fabricated separation-statement copy was REJECTED — the belt is overscoped (dev could not say the bounds differ)"
  for f in "$BD_SRC" "$BD_GEN"; do
    ext para "$f" '**The spawn contract**' "$TMP/s3.md" "s3[$f]: spawn-contract paragraph absent (see s1)"
    for needle in '{"text"' 'Missing key at' 'Expected a valid JSON body' 'HANDOFF'; do
      grep -qF "$needle" "$TMP/s3.md" \
        || fail "s3[C01 AC3]: $f — the spawn-contract paragraph lacks '$needle' (the prompt-body law: flat shape, both error strings, the HANDOFF escape pointer; designed red until C01)"
    done
    grep -qE '1\.2 ?KB' "$TMP/s3.md" \
      || fail "s3[C01 AC3]: $f — the ~1.2 KB per-shell-command ceiling is missing"
    grep -qi 'truncat' "$TMP/s3.md" \
      || fail "s3[C01 AC3]: $f — the argument-truncation cause is not named (the bare JSON error names neither cause; the paragraph must)"
    grep -qF '3.0 KB' "$TMP/s3.md" \
      || fail "s3[C01 AC3 belt]: $f — the ~3.0 KB PATCH metadata bound was removed (HOLD: it stays a separately-named bound)"
    python3 "$TMP/blend.py" "$TMP/s3.md" \
      || fail "s3[C01 AC3 belt]: $f — the 1.2 KB ceiling and the 3.0 KB PATCH bound share a sentence with no separation statement (the chunk: a different bound, say so — never blend the two numbers)"
  done
  ok "s3[C01 AC3]: prompt-body law in both homes — flat shape, both errors, truncation cause, 1.2 KB ceiling, HANDOFF pointer; the 3.0 KB PATCH bound survives unblended (belt controls proven)"
fi

# --- s4 [C01 AC4]: the Long-form Route names the ceiling --------------------------
if want s4; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 "$TMP/ext.py" sec "$f" 'Long-form handoff content' >"$TMP/s4-sec.md" \
      || fail "s4[$f]: no 'Long-form handoff content' section"
    python3 "$TMP/ext.py" para "$TMP/s4-sec.md" '**Route.**' >"$TMP/s4-route.md" \
      || fail "s4[$f]: the section carries no '**Route.**' paragraph"
    grep -qE '1\.2 ?KB' "$TMP/s4-route.md" \
      || fail "s4[C01 AC4]: $f's Route paragraph never names the ~1.2 KB prompt-body ceiling — AC4 widens the framing from card/brief length to the ceiling as a first-class reason (one sentence; the full law stays in the spawn contract, designed red until C01)"
    grep -qF 'HANDOFF' "$TMP/s4-route.md" \
      || fail "s4[C01 AC4 belt]: $f's Route paragraph lost the HANDOFF file-route framing"
    grep -qF 'ticket folder' "$TMP/s4-route.md" \
      || fail "s4[C01 AC4 belt]: $f's Route paragraph lost the ticket-folder destination"
  done
  ok "s4[C01 AC4]: the Route paragraph names the 1.2 KB ceiling beside the file-route framing, both homes"
fi

# --- s5 [C01 AC5]: the agent-file cite-only clause + the no-mechanics belt --------
if want s5; then
  for f in "$AG_SRC" "$AG_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 "$TMP/ext.py" sec "$f" 'Spawn roster and engine verbs' >"$TMP/s5-sec.md" \
      || fail "s5[$f]: no 'Spawn roster and engine verbs' section"
    grep -qF 'location' "$TMP/s5-sec.md" \
      || fail "s5[C01 AC5]: $f's roster section never names the location placement citation (designed red until C01)"
    grep -qE '1\.2 ?KB' "$TMP/s5-sec.md" \
      || fail "s5[C01 AC5]: $f's roster section never names the ~1.2 KB prompt-body ceiling citation"
    grep -qF 'HANDOFF' "$TMP/s5-sec.md" \
      || fail "s5[C01 AC5]: $f's roster section never names the HANDOFF-file route citation"
    grep -qE 'spawn contract|/boards' "$TMP/s5-sec.md" \
      || fail "s5[C01 AC5]: $f's roster section carries no citation to the /boards spawn contract (cite, never restate)"
    for tok in 'parentDirectory' 'projectID' '?directory=' 'Missing key at' 'Expected a valid JSON body'; do
      if grep -qF "$tok" "$f"; then
        fail "s5[C01 AC5 belt]: $f gained mechanics token '$tok' — the roster bullet cites the /boards spawn contract, it never restates the mechanics (AC5)"
      fi
    done
  done
  ok "s5[C01 AC5]: roster section cites location + ceiling + HANDOFF + the spawn-contract home, both homes, and carries no mechanics tokens"
fi

# --- s6 [C01 AC6, confirm-only HOLD]: both literal-prefix homes stay -------------
if want s6; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    for needle in 'Session-API shell spellings (a grant fact, not a style choice)' 'literal-prefix shell grants' 'sanctioned quoting'; do
      grep -qF "$needle" "$f" \
        || fail "s6[C01 AC6 HOLD]: $f lost the literal-prefix note ('$needle') — item 3 is confirm-only: the existing documentation is the criterion and must stay present through C01"
    done
  done
  for f in "$AG_SRC" "$AG_GEN"; do
    for needle in 'literal-prefix rows' 'Never quote the path' 'sanctioned quoting'; do
      grep -qF "$needle" "$f" \
        || fail "s6[C01 AC6 HOLD]: $f lost the literal-prefix bullet ('$needle') — item 3 is confirm-only"
    done
  done
  ok "s6[C01 AC6 HOLD]: the literal-prefix notes are present at both homes, both source and mirror"
fi

# --- s7 [C02 AC1]: the retired-alias negative census ------------------------------
if want s7; then
  for f in "$BD_SRC" "$BD_GEN" "$PK_SRC" "$PK_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    for lit in 'route:flash-local' 'route:dense-local'; do
      n=$(grep -cF "$lit" "$f" || true)
      [ "$n" -eq 0 ] \
        || fail "s7[C02 AC1]: $f still cites '$lit' ($n hit(s)) — the aliases retired 2026-12-13 (D-P34) and the census demands zero live-target citations in the boards + pipeline-kickoff homes, source AND mirror (designed red until C02)"
    done
  done
  ok "s7[C02 AC1]: zero route:flash-local / route:dense-local hits across the two sources and their two mirrors"
fi

# --- s8 [C02 AC2]: the replacement cites the live authority by name ---------------
if want s8; then
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/ext.py" bullet "$f" '^- \*\*models\*\*' >"$TMP/s8-b.md" \
      || fail "s8[$f]: no '- **models**' bullet"
    grep -qF 'Kickoff picker mapping' "$TMP/s8-b.md" \
      || fail "s8[C02 AC2]: $f's models bullet never names the 'Kickoff picker mapping' section literally — the replacement must cite the live authority by name (designed red until C02)"
    grep -qF 'pipeline-models' "$TMP/s8-b.md" \
      || fail "s8[C02 AC2]: $f's models bullet stopped naming pipeline-models as the routing authority"
    if grep -qE 'gpu-ai/[A-Za-z0-9]' "$TMP/s8-b.md"; then
      fail "s8[C02 AC2 belt]: $f's models bullet spells a gpu-ai/<id> served model id — cite-never-restate: the bullet names the section, never the ids"
    fi
  done
  for f in "$PK_SRC" "$PK_GEN"; do
    python3 "$TMP/ext.py" line "$f" '`Local` checked → provider `gpu-ai`' >"$TMP/s8-k.md" \
      || fail "s8[$f]: no bullet line anchored '`Local` checked → provider `gpu-ai`'"
    grep -qF 'Kickoff picker mapping' "$TMP/s8-k.md" \
      || fail "s8[C02 AC2]: $f's Local bullet never names the 'Kickoff picker mapping' rules (designed red until C02)"
    grep -qF 'pipeline-models' "$TMP/s8-k.md" \
      || fail "s8[C02 AC2]: $f's Local bullet stopped naming pipeline-models as the routing authority"
    if grep -qE 'gpu-ai/[A-Za-z0-9]' "$TMP/s8-k.md"; then
      fail "s8[C02 AC2 belt]: $f's Local bullet spells a gpu-ai/<id> served model id"
    fi
  done
  ok "s8[C02 AC2]: both edited bullets name 'Kickoff picker mapping' + pipeline-models with no served id, both homes"
fi

# --- s9 [C02 AC3, HOLD]: pipeline-models stays the untouched authority ------------
if want s9; then
  for f in "$PM_SRC" "$PM_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    for lit in 'route:flash-local` (retired 2026-12-13, D-P34)' 'route:dense-local` (retired 2026-12-13, D-P34)'; do
      n=$(grep -cF "$lit" "$f" || true)
      [ "$n" -eq 1 ] \
        || fail "s9[C02 AC3 HOLD]: $f carries '$lit' $n time(s), want exactly 1 — the retired-table rows are the authority's dated history and C02 must leave pipeline-models untouched"
    done
  done
  # cf-267 scope re-pin (dated 2026-12-15, post-rebase test-lane route-back):
  # the belt grades cf-267's OWN commit, not "everything since the fork" —
  # `git merge-base main HEAD` is structurally wrong for every later branch
  # (cf-259 C03 legitimately moved pipeline-models after any older fork point,
  # reddening this belt on work that is not cf-267's). The substance is
  # preserved: cf-267's commit never edited the authority, and the literal
  # census above (retired-row literals exactly once per home) is untouched.
  CF267_COMMIT=64c4fd38f
  if git rev-parse -q --verify "$CF267_COMMIT" >/dev/null 2>&1; then
    git diff --quiet "$CF267_COMMIT^" "$CF267_COMMIT" -- "$PM_SRC" "$PM_GEN" \
      || fail "s9[C02 AC3]: cf-267's own commit ($CF267_COMMIT) edited pipeline-models — it aligns the citations, never the authority (the literals' only home)"
  else
    skip "s9[C02 AC3]: cf-267 commit $CF267_COMMIT unresolvable here — the belt stands down; the token census above still ran"
  fi
  ok "s9[C02 AC3 HOLD]: the retired-table rows stand exactly once per pipeline-models home and cf-267's own commit never edited the pair"
fi

# --- s10 [AD-296 C11]: the spawn docs stop claiming agent-board launches nothing ------------
# C11 gives agent-board the sanctioned delegation pair (agent-explore +
# agent-research); every in-scope doc surface that described it as launching
# nothing must move with the body. Designed red until C11 dev lands.
if want s10; then
  for f in .rulesync/rules/overview.md AGENTS.md .rulesync/subagents/agent-board.md; do
    [ -f "$f" ] || fail "s10[AD-296 C11]: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "s10[AD-296 C11]: $f still claims agent-board launches nothing/no subagents — C11's delegation pair (agent-explore + agent-research, offered not auto-launched) makes the claim false; the doc must move with the body"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
# The claim: an agent-board context sentence asserting it launches no subagents
# / nothing. A board-COORD launch sentence is a different subject and stays.
for m in re.finditer(r"launches? (no|nothing)", text, re.I):
    lo = max(text.rfind("\n", 0, m.start()), 0)
    hi = text.find("\n", m.end())
    line = text[lo:hi if hi >= 0 else len(text)]
    if re.search(r"agent-board(?!-coord)", line, re.I) and not re.search(r"board-coord", line, re.I):
        print(f"{sys.argv[1]}: {line.strip()[:140]!r}"); sys.exit(1)
    # The subject window: the bullet's own text (agent-board bullets carry the
    # claim on continuation lines that do not repeat the name) — 500 chars
    # back to the nearest paragraph/heading break.
    lo = max(text.rfind("\n\n", 0, m.start()), text.rfind("\n#", 0, m.start()), 0)
    window = text[lo:m.end()]
    if re.search(r"agent-board(?!-coord)", window) and not re.search(r"board-coord", text[max(0, m.start() - 120):m.end()], re.I):
        print(f"{sys.argv[1]}: ...{text[max(0, m.start() - 120):m.end() + 40]!r}"); sys.exit(1)
sys.exit(0)
PY
  done
  # Control: a copy retaining the old claim reddens the same checker.
  { printf 'agent-board is a board worker; it launches no subagents and writes no files.\n'; } >"$TMP/s10-claim.md"
  python3 - "$TMP/s10-claim.md" <<'PY' >/dev/null 2>&1 \
    && fail "s10 control: a copy retaining the old claim still passes — vacuous" || true
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
for m in re.finditer(r"launches? (no|nothing)", text, re.I):
    lo = max(text.rfind("\n", 0, m.start()), 0)
    hi = text.find("\n", m.end())
    line = text[lo:hi if hi >= 0 else len(text)]
    if re.search(r"agent-board(?!-coord)", line, re.I) and not re.search(r"board-coord", line, re.I):
        sys.exit(1)
    # The subject window: the bullet's own text (agent-board bullets carry the
    # claim on continuation lines that do not repeat the name) — 500 chars
    # back to the nearest paragraph/heading break.
    lo = max(text.rfind("\n\n", 0, m.start()), text.rfind("\n#", 0, m.start()), 0)
    window = text[lo:m.end()]
    if re.search(r"agent-board(?!-coord)", window) and not re.search(r"board-coord", text[max(0, m.start() - 120):m.end()], re.I):
        sys.exit(1)
sys.exit(0)
PY
  ok "s10[AD-296 C11]: no in-scope spawn doc claims agent-board launches nothing (old-claim plant rejected)"
fi

printf 'cf267-spawn-docs surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1