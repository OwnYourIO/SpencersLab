#!/usr/bin/env bash
# Legacy SDLC agent default-model routes — cf-161 C01 (chunks/C01.md "## Tests";
# AC1-AC5; Q7 human ruling 2026-11-30).
#
# The live pipeline defaults already ride the gpu-ai radiance lane (EXPLORE §5),
# on the runner literal this suite pins as FLASH; the only remaining agent-
# EDITABLE default routes are the nine
# legacy 0-pipeline/1-7b frontmatter model rows in .rulesync/subagents/. Q7
# ruled: flip the SEVEN `openrouter/qwen/qwen3.8-27b` rows to the radiance
# flash; KEEP the two `openrouter/qwen/qwen3.8-2.4t-a95b` rows (3-plan,
# 6-review) on the hosted large/reasoning route. The generated
# .opencode/agents/ mirrors commit WITH the sources (rulesync output — never
# hand-edited), so each leg reads source and mirror together.
#
# The openrouter rows in pipeline-models/pipeline-kickoff SKILL.md are the
# PINNED explicit-choice/fallback posture (tests/pipeline-models/surface.sh
# owns the deep bars) — this suite proves the flip leaves that posture
# standing, it does not re-bar it.
#
# AC trace: t1[AC1 zero 27b rows left in .rulesync/subagents/]
# t2[AC2 no source carries a runner id; every legacy file that still exists is
# model-free — Q-C deletes the seven, the tree-wide pin is what survives]
# t3[AC2b/Q7 the two a95b rows intact while their files exist; INVERTED to a
# no-resurrected-route absence pin once Q-C deletes them]
# t4[AC4 generated mirror equals the source per file — sources+generated land
# in one commit; Q-C's orphan mirrors ride a dated lag-skip until C06] t5[AC3 SKILL.md posture survives the flip]
# t6[scope fence — the agent-* family carries NO model row, so the flip cannot
# leak past the legacy nine] t7[AC5 the scheduled-loop rows carry the served
# runner literal and pipeline-worker.md reads enabled:false — the double-taker
# guard; tests/provider-loops holds the full loop-file bars].
#
# Red posture (measured at this tip, not inherited from the plan): all seven
# arms are green. t1/t2/t4 were the cf-161 designed reds and landed with that
# chunk; cf-178 ruling 17 then re-pinned t2/t4 to the model-free inherit shape,
# and cf-178 C07 re-pointed t7 (see D83 — its old prefix needle had gone green
# while guarding nothing).
#
# Offline-deterministic: text pins over the repo tree, no network, no helm.
# A reviewer may additionally run `npx rulesync generate --check` (plan
# Commands); t4 is its offline proxy over exactly the flipped files, so the
# suite stays deterministic without the npx round-trip.
#
# Usage:
#   bash tests/legacy-agent-routes/surface.sh          # t1..t7
#   bash tests/legacy-agent-routes/surface.sh t1 t4    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SUB=".rulesync/subagents"
GEN=".opencode/agents"
# The suite's runner-id constant. The name predates the served id and stays
# because tests/cf178-loops S5 reads this line by name as one of its five
# shared-truth carriers; the value rides cf-178 rulings 5 + 6 (2026-12-07).
FLASH="gpu-ai/qwen3.8-flash-next-radiance-long-context"
# The id D35 retired on 2026-12-07, DERIVED from the served one so this suite
# carries no second contiguous runner byte. The negative sweeps below name both
# ids: a dead-id override coming back may arrive as either spelling.
PUBLIC="${FLASH%-long-context}"
KEEPER="openrouter/qwen/qwen3.8-2.4t-a95b"
VICTIM="openrouter/qwen/qwen3.8-27b"

FLIPPED="0-pipeline 1-feature-generation 2-dependency-map 4-tdd 5-write-code 7a-docs-user 7b-docs-dev"
KEPT="3-plan 6-review"

# Plant fixtures for t7's teeth controls live here; the suite never writes into
# the repo (D50) and keeps the scratch on failure so a red arm can be inspected.
TMP=$(mktemp -d /tmp/opencode/legacy-agent-routes-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

FAILED=0
checks=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
# This suite stops at first red, so a bare run can hide every arm queued behind
# the red one (D43's fourth sub-class — t2's abort masked t4 and t5 with no
# diagnostic at all). `arm` names the arm being entered so `fail` can report
# which selected arms never executed rather than leaving that inferred.
ARMS="t1 t2 t3 t4 t5 t6 t7"
CURRENT=""
arm() { CURRENT="$1"; }
fail() {
  printf 'FAIL: %s\n' "$1" >&2
  FAILED=1
  local rest="" a entered=0
  for a in $ARMS; do
    if [ -z "${WANT[$a]:-}" ]; then
      continue
    fi
    if [ "$entered" -eq 0 ]; then
      if [ "$a" = "$CURRENT" ]; then
        entered=1
      fi
      continue
    fi
    rest="$rest $a"
  done
  if [ -n "$rest" ]; then
    printf 'note: selected arms did NOT run (suite stops at first red) —%s\n' "$rest" >&2
    printf 'note: re-run them individually for their own verdicts.\n' >&2
  fi
  exit 1
}

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-7])$ ]] || fail "unknown check id '$a' (expected t1..t7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Source frontmatter value: the `model:` key, indentation-insensitive (sources
# nest it, the generated files carry it at column 0).
src_model() { sed -n 's/^[[:space:]]*model:[[:space:]]*//p' "$1" | head -1; }

# --- t1 [AC1]: no 27b row survives anywhere under .rulesync/subagents/
arm t1
if want t1; then
  hits=$(grep -rn "$VICTIM" "$SUB" || true)
  if [ -n "$hits" ]; then
    fail "t1[AC1]: qwen3.8-27b default rows survive in .rulesync/subagents —
$hits
(the Q7 flip to $FLASH was itself superseded by cf-178 ruling 17: the seven numbered stage agents ship NO model row and inherit the launcher's session model)"
  fi
  ok "t1[AC1]: zero openrouter/qwen/qwen3.8-27b rows in .rulesync/subagents"
fi

# --- t2 [AC2]: EXACTLY the seven flipped files carry the radiance flash, each
# on a model: frontmatter line (a prose mention would satisfy a bare grep —
# the line-shape arm refuses it).
arm t2
if want t2; then
  # `|| true` is load-bearing: grep exits 1 on no match, and under `set -euo
  # pipefail` that aborted the whole suite before the designed red below could
  # print — the D43 fourth sub-class. The arm must report its own verdict and
  # let the reader see which arms ran.
  carriers=$(grep -rlE "$FLASH|$PUBLIC" "$SUB" | sed "s|$SUB/||; s|\.md$||" | sort | tr '\n' ' ' || true)
  # cf-178 ruling 17 re-pin: the seven numbered stage agents ship NO model row and
  # inherit the launcher's session model, so the correct carrier set is EMPTY.
  # The old needle demanded all seven carry $FLASH — the pre-ruling shape. Sweeping
  # both runner spellings (the served id and the one D35 retired) keeps teeth
  # whichever dead id a frontmatter override comes back as.
  [ -z "${carriers// /}" ] || fail \
    "t2[AC2 cf-178 ruling 17]: files still carrying a runner id ($FLASH or the retired $PUBLIC) are [$carriers], want NONE — the legacy stage agents' model rows were deleted so they inherit; a dead-id override came back"
  # Q-C (owner ruling 2026-12-11) deletes the legacy nine, so the per-file walk
  # is era-adaptive instead of a harness-fault demand: while a file exists it must
  # stay model-free (the cf-178 ruling 17 shape); once it is gone the TREE-WIDE
  # pin above is what holds the leg, and the planted-copy control proves that
  # scanner bites. A resurrected stage file with a pinned id is caught by the same
  # grep, so retiring the walk does not retire the duty.
  survive=0
  for f in $FLIPPED; do
    [ -f "$SUB/$f.md" ] || continue
    survive=$((survive + 1))
    got=$(src_model "$SUB/$f.md")
    [ -z "$got" ] || fail \
      "t2[AC2 cf-178 ruling 17]: $SUB/$f.md still has a model: row [$got] — inherit is the shipped shape; a frontmatter row here pins an id the catalog may retire"
  done
  mkdir -p "$TMP/t2-sub" && cp "$SUB/agent-plan.md" "$TMP/t2-sub/"
  sed "s|^name:|model: $FLASH\nname:|" "$TMP/t2-sub/agent-plan.md" >"$TMP/t2-sub/planted.md" \
    && rm -f "$TMP/t2-sub/agent-plan.md"
  [ -n "$(grep -rlE "$FLASH|$PUBLIC" "$TMP/t2-sub" 2>/dev/null || true)" ] \
    || fail "t2 teeth: the runner-id scanner missed a planted model: row — the tree-wide pin is inert (and vacuously green once Q-C deletes the nine)"
  ok "t2[AC2 re-pinned cf-178 ruling 17, Q-C aware]: no file in $SUB carries $FLASH/$PUBLIC and every surviving legacy stage file ($survive of the seven) ships model:-free; the planted row is caught"
fi

# --- t3 [AC2b/Q7]: the two kept rows stand (the deviation the owner accepted
# against the flip-all-nine recommendation — a sweep that flips nine is a Q7
# violation exactly as loud as one that flips six).
arm t3
if want t3; then
  # Q-C retires the two keep files with the rest of the legacy nine, so the leg
  # INVERTS rather than vanishing: while they exist they must carry the hosted
  # row (the Q7 deviation the owner accepted); once they are gone no source may
  # reintroduce that route. Both eras are non-vacuous, and the retirement is
  # reported as a dated skip instead of a silently missing arm.
  kept_live=""
  for f in $KEPT; do
    [ -f "$SUB/$f.md" ] || continue
    kept_live="$kept_live $f"
    got=$(src_model "$SUB/$f.md")
    [ "$got" = "$KEEPER" ] || fail \
      "t3[AC2b/Q7]: $SUB/$f.md model: is [$got], want [$KEEPER] — Q7 KEEPS the legacy plan/review stages on the hosted large/reasoning route"
  done
  if [ -z "${kept_live// /}" ]; then
    hits=$(grep -rl "$KEEPER" "$SUB" 2>/dev/null || true)
    [ -z "$hits" ] || fail \
      "t3[Q-C]: the Q7 kept route $KEEPER survives in $hits — it lived only in 3-plan/6-review, which Q-C deletes; anything carrying it now is a resurrected legacy row"
    printf 'skip: %s\n' "t3[AC2b/Q7]: RETIRED as a live keeps-check by owner ruling Q-C (2026-12-11) — 3-plan and 6-review are deleted with the V1 nine, so the keeps-leg has no subject; the arm now pins the inverse (no source carries $KEEPER), which is the green arm above"
    ok "t3[AC2b/Q7 → Q-C]: keeps retired with their files (dated skip above); $KEEPER appears in no source"
  else
    ok "t3[AC2b/Q7]:${kept_live} carry $KEEPER (pre-Q-C posture; the leg inverts to the absence pin when Q-C deletes them)"
  fi
fi

# --- t4 [AC4]: sources and generated output commit together — the generated
# mirror must equal the source value per legacy file (rulesync output; a
# mirror lagging its source is exactly the drift `rulesync generate --check`
# catches in CI, priced here offline for the seven flips AND the two keeps).
arm t4
if want t4; then
  # Q-C deletes the legacy sources; their .opencode/agents mirrors fall only at
  # C06's `rulesync generate` (delete:true), so a surviving mirror after its source
  # is gone is the bounded dated lag this leg reports, not a pair to compare. A
  # source that exists still owes its mirror and byte-equality, so the parity duty
  # stays hard for every era that has a subject.
  orphan_mirrors=""
  for f in $FLIPPED $KEPT; do
    if [ ! -f "$SUB/$f.md" ]; then
      [ -f "$GEN/$f.md" ] && orphan_mirrors="$orphan_mirrors $f"
      continue
    fi
    [ -f "$GEN/$f.md" ] || fail "t4[AC4]: $GEN/$f.md missing — the generated agent surface is tracked (fresh clones render from it)"
    s=$(src_model "$SUB/$f.md"); g=$(src_model "$GEN/$f.md")
    # Shape law, split by cohort: the seven inherit (both sides empty), the two
    # keeps carry their hosted row on BOTH sides. Mirror equality below still runs
    # for all nine, so a mirror lagging its source still reddens this arm.
    case " $FLIPPED " in
      *" $f "*)
        [ -z "$s" ] || fail "t4[AC4 cf-178 ruling 17]: $SUB/$f.md carries a model: row [$s] — the seven are model-free"
        [ -z "$g" ] || fail "t4[AC4 cf-178 ruling 17]: the mirror $GEN/$f.md carries a model: row [$g] its source no longer has"
        ;;
      *)
        [ -n "$g" ] || fail "t4[AC4]: $GEN/$f.md carries no model: line — the generated mirror lost the row its source has"
        ;;
    esac
    [ "$s" = "$g" ] || fail \
      "t4[AC4]: mirror drift on $f — source [$s] vs $GEN/$f.md [$g] (run npx rulesync generate and commit sources+output together)"
  done
  if [ -n "${orphan_mirrors// /}" ]; then
    printf 'skip: %s\n' "t4[Q-C lag]:$orphan_mirrors — sources deleted by Q-C, .opencode/agents mirrors still present; C06's rulesync generate removes them (delete:true), and no pair is compared in the meantime"
  fi
  ok "t4[AC4]: every legacy pair that still exists mirrors its source exactly (orphan mirrors awaiting C06: ${orphan_mirrors:-none})"
fi

# --- t5 [AC3]: the flip deliberately leaves the SKILL.md posture alone — the
# explicit-choice openrouter rows and the radiance alias rows both survive
# side by side (surface.sh:414-456 owns the deep bars; this arm dies if the
# flip sweeps posture files).
arm t5
if want t5; then
  PM=".rulesync/skills/pipeline-models/SKILL.md"
  PK=".rulesync/skills/pipeline-kickoff/SKILL.md"
  # Literal carries the SKILL.md source's markdown backticks (cf-161 repair:
  # the backtick-less literal matched zero times at the leg's birth — t1's
  # fail-fast hid t5 — a posture sentence is grepped as the file spells it).
  grep -qF '`openrouter` is the explicit-choice provider' "$PM" \
    || fail "t5[AC3]: $PM lost the explicit-choice/fallback posture sentence — C01 must not touch posture files"
  grep -qF 'openrouter/qwen/qwen3.8-27b' "$PM" \
    || fail "t5[AC3]: $PM lost the hosted dense explicit-choice row — the flip scope is the legacy nine model rows, not the Model(s) grammar"
  # Both runner ids must be resolvable in the one file a reader trusts: the
  # served row (what runs now) and the public id (what old cards, cards'
  # comments and old STATE.json rows still name). Pinning only the older of
  # the two would be the D83 class — the short id is a prefix of the long one.
  grep -qF "$FLASH" "$PM" || fail "t5[AC3 re-pinned cf-178 C07]: $PM no longer carries the served runner id $FLASH — the alias table's first candidate is where a reader resolves what the runner runs"
  grep -qF "$PUBLIC" "$PM" || fail "t5[AC3]: $PM no longer carries $PUBLIC at all (the retired public id must survive there as a dated alias row — the posture pair is what this leg holds)"
  # cf-178 C04 re-pin: kickoff no longer carries a model id at all (AC1 locality
  # puts ids in pipeline-models alone), so the old $FLASH-in-kickoff demand pinned
  # the retired shape. What must survive is the alias-route derivation plus the
  # inherit case — that IS the posture, spelled the current way.
  # cf-267 C02 re-pin (2026-12-14): the alias spelling itself retired
  # 2026-12-13 (D-P34) and left this file by ruling — the derivation now cites
  # pipeline-models' Kickoff picker mapping; that citation IS the posture,
  # spelled the current way.
  grep -qF 'Kickoff picker mapping' "$PK" \
    || fail "t5[AC3 re-pinned cf-267 C02]: $PK lost the picker-mapping derivation citation — the kickoff posture moved to the Kickoff picker mapping citation (aliases retired 2026-12-13, D-P34); ids and rules belong to pipeline-models"
  grep -qiF 'inherit' "$PK" \
    || fail "t5[AC3 re-pinned cf-178 C04]: $PK lost the inherit case for a blank Model(s) answer (ruling 8 + D35c)"
  ok "t5[AC3]: posture intact on both files — pipeline-models keeps the explicit-choice openrouter sentence, the hosted dense row and the radiance ids; pipeline-kickoff keeps the Kickoff-picker-mapping derivation citation and the inherit case (no id literal there: AC1 locality)"
fi

# --- t6 [scope fence]: the agent-* family carries no model row at all —
# routing there is the models skill plus the launch, so a model line appearing
# under agent-* means the flip (or a future sweep) leaked past the legacy nine.
arm t6
if want t6; then
  leaked=$(grep -l "^[[:space:]]*model:" "$SUB"/agent-*.md 2>/dev/null || true)
  [ -z "$leaked" ] || fail "t6[scope]: agent-* sources carry model: rows: $leaked — the agent family routes via the models skill/launch, never frontmatter (EXPLORE §5)"
  ok "t6[scope]: no model: rows in agent-*.md (flip scope cannot leak)"
fi

# --- t7 [AC5 cheap adjacent invariant]: the scheduled-loop runner rows and the
# retirement. The full loop-file bars live in tests/provider-loops/surface.sh;
# this arm catches (a) a flip or sweep that reached .agents/loops/ too, and
# (b) the double-taker coming back. cf-178 rulings 5 + 6 inverted its meaning:
# it used to prove the rows were NOT part of the legacy flip by grepping the
# then-current runner id, and that needle went green through the re-pin because
# the superseded public id is a literal prefix of the served one (D83). It now
# asserts end-anchored rows on BOTH files plus pipeline-worker's enabled:false,
# and it carries its own plant so the guard cannot go quiet again.
arm t7
if want t7; then
  LOOPW=".agents/loops/pipeline-worker.md"
  LOOPR=".agents/loops/card-reconcile.md"
  ROW_RE='^model: gpu-ai/qwen3\.8-flash-next-radiance-long-context$'
  for f in "$LOOPW" "$LOOPR"; do
    [ -f "$f" ] || fail "t7[AC5]: $f missing (harness fault — the loop roster is two files)"
    grep -qE "$ROW_RE" "$f" \
      || fail "t7[AC5 cf-178 C07 re-pin]: $f does not carry the served runner row exactly — loops are OUT of the legacy flip's scope, and their rows move only by an owner ruling (rulings 5 + 6 of 2026-12-07 settled this value)"
  done
  # The retirement itself: the retired file must read enabled:false. A true here
  # is the second live walker D11 proved fired on 2026-12-04 04:00 UTC.
  grep -qE '^enabled: false$' "$LOOPW" \
    || fail "t7[AC5 cf-178 C07]: $LOOPW is not enabled:false — the retired double-taker is live again; the roster must carry exactly one enabled walker (M7, owner-enforced)"
  # Plant 1 (needle teeth): a copy whose row is the superseded public id must
  # fail the row pin — proof the arm is not prefix-green.
  sed "s|^model: gpu-ai/qwen3\.8-flash-next-radiance-long-context\$|model: $PUBLIC|" "$LOOPR" >"$TMP/t7-oldrow.md"
  if cmp -s "$LOOPR" "$TMP/t7-oldrow.md"; then
    fail "t7 control: the planted superseded row left the copy byte-identical — the mutant never fired"
  fi
  if grep -qE "$ROW_RE" "$TMP/t7-oldrow.md"; then
    fail "t7 control: a copy carrying the superseded public id still passed the row pin — the arm is prefix-vacuous (D83)"
  fi
  # Plant 2 (retirement teeth): a copy with enabled:true must fail the flag pin.
  sed 's/^enabled: false$/enabled: true/' "$LOOPW" >"$TMP/t7-enabled.md"
  if cmp -s "$LOOPW" "$TMP/t7-enabled.md"; then
    fail "t7 control: the planted enabled:true copy is byte-identical — the mutant never fired"
  fi
  if grep -qE '^enabled: false$' "$TMP/t7-enabled.md"; then
    fail "t7 control: an enabled:true worker copy still passed the retirement pin — the double-taker guard is vacuous"
  fi
  ok "t7[AC5 cf-178 C07 re-pin]: both loop rows carry the served runner literal end-anchored (a planted superseded id reddens the pin) and pipeline-worker.md reads enabled:false (a planted enabled:true reddens that pin too); the full loop bars stay in tests/provider-loops"
fi

printf 'PASS: legacy agent default-route checks (%d ok)\n' "$checks"
