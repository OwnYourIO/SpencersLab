#!/usr/bin/env bash
# Legacy SDLC agent default-model routes — cf-161 C01 (chunks/C01.md "## Tests";
# AC1-AC5; Q7 human ruling 2026-11-30).
#
# The live pipeline defaults already ride gpu-ai/qwen3.8-flash-next-radiance
# (EXPLORE §5); the only remaining agent-EDITABLE default routes are the nine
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
# t2[AC2 exactly the seven flipped files carry the radiance flash on a model:
# line] t3[AC2b/Q7 the two a95b rows intact and untouched]
# t4[AC4 generated mirror equals the source per file — sources+generated land
# in one commit] t5[AC3 SKILL.md posture survives the flip]
# t6[scope fence — the agent-* family carries NO model row, so the flip cannot
# leak past the legacy nine] t7[AC5 no collateral move — the scheduled-loop
# runner rows still name the radiance flash (pinned wholly by
# tests/provider-loops; this arm is the cheap adjacent invariant)].
#
# Red posture (designed, per cf-161 test wave): t1/t2/t4 are RED against
# today's tree until C01 dev flips the seven rows and regenerates; t3/t5/t6/t7
# are GREEN now and must STAY green (they pin what the flip must not touch).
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
FLASH="gpu-ai/qwen3.8-flash-next-radiance"
KEEPER="openrouter/qwen/qwen3.8-2.4t-a95b"
VICTIM="openrouter/qwen/qwen3.8-27b"

FLIPPED="0-pipeline 1-feature-generation 2-dependency-map 4-tdd 5-write-code 7a-docs-user 7b-docs-dev"
KEPT="3-plan 6-review"

FAILED=0
checks=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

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
if want t1; then
  hits=$(grep -rn "$VICTIM" "$SUB" || true)
  if [ -n "$hits" ]; then
    fail "t1[AC1]: qwen3.8-27b default rows survive in .rulesync/subagents —
$hits
(the Q7 ruling flips ALL SEVEN to $FLASH — red designed until C01 lands)"
  fi
  ok "t1[AC1]: zero openrouter/qwen/qwen3.8-27b rows in .rulesync/subagents"
fi

# --- t2 [AC2]: EXACTLY the seven flipped files carry the radiance flash, each
# on a model: frontmatter line (a prose mention would satisfy a bare grep —
# the line-shape arm refuses it).
if want t2; then
  carriers=$(grep -rlF "$FLASH" "$SUB" | sed "s|$SUB/||; s|\.md$||" | sort | tr '\n' ' ')
  want_files=$(printf '%s\n' $FLIPPED | sort | tr '\n' ' ')
  [ "$carriers" = "$want_files" ] || fail \
    "t2[AC2]: files carrying $FLASH are [$carriers], want exactly [$want_files] (the seven Q7 flips, no more — a SKILL.md-style posture edit or an agent-* row would land here)"
  for f in $FLIPPED; do
    [ -f "$SUB/$f.md" ] || fail "t2[AC2]: $SUB/$f.md missing (harness fault)"
    got=$(src_model "$SUB/$f.md")
    [ "$got" = "$FLASH" ] || fail \
      "t2[AC2]: $SUB/$f.md model: is [$got], want [$FLASH] on the frontmatter model line (an extra prose mention does not route anything — the flip is the model row)"
  done
  ok "t2[AC2]: exactly the seven flipped files route $FLASH on their model: line"
fi

# --- t3 [AC2b/Q7]: the two kept rows stand (the deviation the owner accepted
# against the flip-all-nine recommendation — a sweep that flips nine is a Q7
# violation exactly as loud as one that flips six).
if want t3; then
  for f in $KEPT; do
    [ -f "$SUB/$f.md" ] || fail "t3[AC2b]: $SUB/$f.md missing (harness fault)"
    got=$(src_model "$SUB/$f.md")
    [ "$got" = "$KEEPER" ] || fail \
      "t3[AC2b/Q7]: $SUB/$f.md model: is [$got], want [$KEEPER] — Q7 KEEPS the legacy plan/review stages on the hosted large/reasoning route"
  done
  ok "t3[AC2b/Q7]: 3-plan and 6-review keep $KEEPER"
fi

# --- t4 [AC4]: sources and generated output commit together — the generated
# mirror must equal the source value per legacy file (rulesync output; a
# mirror lagging its source is exactly the drift `rulesync generate --check`
# catches in CI, priced here offline for the seven flips AND the two keeps).
if want t4; then
  for f in $FLIPPED $KEPT; do
    [ -f "$GEN/$f.md" ] || fail "t4[AC4]: $GEN/$f.md missing — the generated agent surface is tracked (fresh clones render from it)"
    s=$(src_model "$SUB/$f.md"); g=$(src_model "$GEN/$f.md")
    [ -n "$g" ] || fail "t4[AC4]: $GEN/$f.md carries no model: line — the generated mirror lost the row its source has"
    [ "$s" = "$g" ] || fail \
      "t4[AC4]: mirror drift on $f — source [$s] vs $GEN/$f.md [$g] (run npx rulesync generate and commit sources+output together)"
  done
  ok "t4[AC4]: generated .opencode/agents mirrors equal the sources for all nine legacy files"
fi

# --- t5 [AC3]: the flip deliberately leaves the SKILL.md posture alone — the
# explicit-choice openrouter rows and the radiance default rows both survive
# side by side (surface.sh:414-456 owns the deep bars; this arm dies if the
# flip sweeps posture files).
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
  grep -qF "$FLASH" "$PM" || fail "t5[AC3]: $PM no longer defaults to $FLASH (the posture pair must survive intact)"
  grep -qF "$FLASH" "$PK" || fail "t5[AC3]: $PK kickoff default row moved — outside C01 scope"
  ok "t5[AC3]: pipeline-models/pipeline-kickoff posture rows intact (explicit-choice openrouter + radiance default)"
fi

# --- t6 [scope fence]: the agent-* family carries no model row at all —
# routing there is the models skill plus the launch, so a model line appearing
# under agent-* means the flip (or a future sweep) leaked past the legacy nine.
if want t6; then
  leaked=$(grep -l "^[[:space:]]*model:" "$SUB"/agent-*.md 2>/dev/null || true)
  [ -z "$leaked" ] || fail "t6[scope]: agent-* sources carry model: rows: $leaked — the agent family routes via the models skill/launch, never frontmatter (EXPLORE §5)"
  ok "t6[scope]: no model: rows in agent-*.md (flip scope cannot leak)"
fi

# --- t7 [AC5 cheap adjacent invariant]: the scheduled walker's runner model
# row is NOT part of the flip and still names the radiance flash (the full
# loop-file bars live in tests/provider-loops/surface.sh — run that suite as
# the AC5 gate; this arm catches a flip that swept .agents/loops/ too).
if want t7; then
  grep -qF "model: $FLASH" .agents/loops/card-reconcile.md \
    || fail "t7[AC5]: .agents/loops/card-reconcile.md lost its 'model: $FLASH' row — loops are OUT of C01 scope (the runner rows were the owner ruling 2026-11-22, not legacy residue)"
  ok "t7[AC5]: scheduled-loop runner rows untouched (radiance flash)"
fi

printf 'PASS: legacy agent default-route checks (%d ok)\n' "$checks"
