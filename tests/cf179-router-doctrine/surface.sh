#!/usr/bin/env bash
# cf-179 C05 — agent-context doctrine surface (chunks/C05.md Tests): the D15
# loud-502 amendment lands SCOPED and DATED, the llama-swap-era loud law
# survives verbatim (it is still every client's path this run), the alias
# table's live targets stay raw served ids (the route: flip is T1's, not this
# run's), and the loop files stay byte-unchanged (D17: the runner literal
# moves only at the transition).
#
# Designed-red until C05 lands (c1/c3-note arms). c2's needles exist TODAY and
# must stay green through C05; c4 pins the loop files TODAY and they must stay
# byte-identical through the whole run.
#
# cf-205 (2026-12-11) note on scope, so nobody hunts for a missing arm here:
# this suite keeps its four arms and its bare run stays the C01..C05 bar the
# chunk ACs name. The cf-205 extension of c3's raw-served-id law across the
# GROWN alias table (18 role rows + 8 tier rows, incl. the `-q435` names c3's
# `[a-z-]+` regex cannot see) is graded by
# charts/litellm/tests/test_alias_surface.py::test_cf205_alias_trio_parity,
# which reads the same table and cross-checks it against the rendered alias and
# the catalog row — the trio rule no grep subset could state. c3's own needles
# (and the `→ fail loud` byte its teeth sed anchors on) stay untouched by
# cf-205 C04/C05.
#
# Run from the repo root:
#   bash tests/cf179-router-doctrine/surface.sh           # c1..c4
#   bash tests/cf179-router-doctrine/surface.sh c1        # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=".rulesync/skills/pipeline-models/SKILL.md"
MIRROR=".opencode/skills/pipeline-models/SKILL.md"
LOOPR=".agents/loops/card-reconcile.md"
LOOPW=".agents/loops/pipeline-worker.md"
# Full-file sha256 captured by the agent-test session on 2026-12-09 (the
# pre-C05 tip). C05 touches NO loop file (D17); a legit future runner-row move
# is T1's, and it re-pins these constants in that ticket's own test act.
PRE_LOOPR_SHA=492baa8ac7811dcfcf4ab665ee44279a7bfe82cdbe5b197036e118cdad29db4f
PRE_LOOPW_SHA=6994088e5a8f78941e95ac423dd34e77b70253435cb0a68241f82c749af55556

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4; do WANT["c$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^c[1-4]$ ]] || fail "unknown check id '$a' (expected C1..C4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

WORK=$(mktemp -d /tmp/opencode/cf179-doctrine.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# --- c1: the scoped, dated revocation sentence (AC4 half 1) -----------------------
if want c1; then
  cat >"$WORK/c1win.py" <<'PY'
import sys, re
path = sys.argv[1]
text = open(path, encoding="utf8").read().lower()
# Window law (tests/pipeline-models win.py precedent): the four tokens must
# sit inside one <=900-char window — the sentence must tie the REVOCATION to
# the ai-router PATH, the DATE and the loud-502 law it revokes, not scatter.
tokens = ["ai-router", "loud", "revok", "2026-12-09"]
positions = [m.start() for m in re.finditer(re.escape(tokens[0]), text)]
if not any(all(t in text[pos:pos + 900] for t in tokens[1:]) for pos in positions):
    print("REVOKE-SENTENCE-MISSING: no <=900-char window carries ai-router + loud + revoked + 2026-12-09 — the D15 amendment must be one quotable dated sentence")
    sys.exit(1)
print("c1-ok")
PY
  out=$(python3 "$WORK/c1win.py" "$SRC" 2>&1) || fail "c1[AC4-1] (C05 pending until green): $out"
  [ -f "$MIRROR" ] && { grep -qiE 'revoked' "$MIRROR" || fail "c1[AC4-1]: $SRC carries the amendment but the generated mirror $MIRROR does not — rulesync generate was not committed with the sources"; }
  # Teeth: strip every line mentioning revocation -> the window closes.
  grep -viE 'revok' "$SRC" >"$WORK/c1-plant.md"
  python3 "$WORK/c1win.py" "$WORK/c1-plant.md" >/dev/null 2>&1 \
    && fail "c1 teeth: a revocation-stripped copy still passes — the window arm is an always-pass"
  ok "c1[AC4-1]: the ai-router-path loud-502 REVOCATION is one dated (2026-12-09) quotable sentence in the source and its mirror; the revocation-stripped plant reddens"
fi

# --- c2: the llama-swap-era loud sentences survive verbatim (AC4 half 2) -----------
if want c2; then
  for f in "$SRC" "$MIRROR"; do
    grep -qF 'neither health-checks nor hides peers' "$f" \
      || fail "c2[AC4-2]: $f lost the llama-swap-era sentence 'neither health-checks nor hides peers' — the loud-502 law stays VERBATIM on the llama-swap path, which is every client's path until T1 (D15's second half)"
    grep -qE 'loud, never silent' "$f" \
      || fail "c2[AC4-2]: $f lost the 'loud, never silent' clause (the pipeline prose that QUOTES the resting-lane behavior must keep quoting a real behavior)"
  done
  # Teeth: strip the sentence from a copy -> red.
  grep -vF 'neither health-checks nor hides peers' "$SRC" >"$WORK/c2-plant.md"
  grep -qF 'neither health-checks nor hides peers' "$WORK/c2-plant.md" \
    && fail "c2 teeth: the planted strip did not remove the needle — vacuous"
  ok "c2[AC4-2]: the llama-swap-era loud-502 sentences stand verbatim in source and mirror (the amendment is scoped, not a replacement)"
fi

# --- c3: alias table still resolves to raw served ids + provision note (AC5) --------
if want c3; then
  cat >"$WORK/c3check.py" <<'PY'
import sys, re
path = sys.argv[1]
lines = open(path, encoding="utf8").read().splitlines()
errs = []
rows = {}
for ln in lines:
    m = re.match(r"^\|\s*`(route:[a-z-]+)`\s*\|(.*)$", ln)
    if m:
        rows[m.group(1)] = m.group(2)
need = ("route:planning", "route:code", "route:runner", "route:dense-local", "route:flash-local")
missing = [r for r in need if r not in rows]
if missing:
    errs.append(f"alias table rows missing: {missing}")
flipped = [r for r, rest in rows.items() if re.search(r"gpu-ai/route:", rest)]
if flipped:
    errs.append(f"alias rows resolving to a route: id ({flipped}) — the flip is the TRANSITION card's (T1), live targets stay raw served ids this run")
served = [r for r, rest in rows.items() if "qwen3.8-flash-next-radiance-long-context" in rest or "qwen3.8-27b-radiance" in rest]
if len(served) < 5:
    errs.append(f"fewer than 5 alias rows resolve to raw served ids: {sorted(rows)}")
note = "\n".join(lines)
if not (re.search(r"route:\*", note) and re.search(r"provision", note, re.I)):
    errs.append("no 'catalog now provisions route:* alias rows' dated note beside the table (C05 AC5) — the inertness window is the ordering hazard the prose must state")
if not re.search(r"transition", note, re.I):
    errs.append("the provision note does not name the transition as the flip point (D19-T1)")
runner = rows.get("route:runner", "")
if "2026-12-09" not in runner:
    errs.append("the route:runner row carries no dated 2026-12-09 ruling about the loop runner moving to gpu-ai/route:runner AT TRANSITION (D17)")
print(";".join(errs) if errs else "c3-ok")
sys.exit(1 if errs else 0)
PY
  python3 "$WORK/c3check.py" "$SRC" || fail "c3[AC5] (C05 pending until green): the alias table or the provisioned-alias note is off the ruled shape (reason above)"
  # Teeth: flip one row's target to a route: id in a copy -> the same checker reds.
  sed 's|`gpu-ai/qwen3\.8-flash-next-radiance-long-context` → fail loud|`gpu-ai/route:planning` → fail loud|' "$SRC" >"$WORK/c3-plant.md"
  if grep -q 'gpu-ai/route:planning' "$WORK/c3-plant.md"; then
    if python3 "$WORK/c3check.py" "$WORK/c3-plant.md" >/dev/null 2>&1; then
      fail "c3 teeth: a row flipped to gpu-ai/route:planning still passed — the served-id pin is vacuous"
    fi
    ok "c3 teeth: the flipped row reddens the same checker (that flip is T1's, not this run's)"
  else
    fail "c3 teeth harness: could not plant a flipped row (alias table shape moved — re-anchor the sed via the test session)"
  fi
  ok "c3[AC5]: all alias rows still resolve to raw served ids, the provisioned route:* note names the transition, and the runner row carries the dated D17 ruling without moving a live literal"
fi

# --- c4: loop files byte-unchanged (AC3, D17) --------------------------------------
if want c4; then
  got_r=$(sha256sum "$LOOPR" | cut -d' ' -f1)
  got_w=$(sha256sum "$LOOPW" | cut -d' ' -f1)
  [ "$got_r" = "$PRE_LOOPR_SHA" ] \
    || fail "c4[AC3]: $LOOPR changed ($(printf '%s' "$got_r" | cut -c1-12)…, want $PRE_LOOPR_SHA) — D17 keeps the runner literal at the served id THIS run; the move to gpu-ai/route:runner is transition-card T1's with the 2026-12-09 ruling as its authority"
  [ "$got_w" = "$PRE_LOOPW_SHA" ] \
    || fail "c4[AC3]: $LOOPW changed ($(printf '%s' "$got_w" | cut -c1-12)…) — the retired loop file stays byte-frozen (owner-owned)"
  # Teeth: a planted runner-literal move must redden the same comparison.
  sed 's|gpu-ai/qwen3\.8-flash-next-radiance-long-context|gpu-ai/route:runner|' "$LOOPR" >"$WORK/c4-plant.md"
  planted=$(sha256sum "$WORK/c4-plant.md" | cut -d' ' -f1)
  [ "$planted" != "$PRE_LOOPR_SHA" ] \
    || fail "c4 teeth: the planted route:runner row produced the pinned hash — harness broken"
  grep -q 'gpu-ai/route:runner' "$WORK/c4-plant.md" \
    || fail "c4 teeth: the sed could not plant (loop row text moved — re-anchor)"
  ok "c4[AC3]: both loop files are byte-identical to the pre-C05 fingerprints; the planted runner-literal move is refused (D17 effective-at-transition, and cf178-loops S1-S5 keep guarding the row content)"
fi

printf 'PASS: cf-179 router-doctrine checks (%d ok)\n' "$checks"
