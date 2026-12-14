#!/usr/bin/env bash
# 2026-11-cf-160 C05 — the prose-surface contract (chunks/C05.md Tests: "new
# grep-needle leg in the existing notes-surface pattern: each annotated note
# contains its dated cf-160 pointer line (AC3/AC4); falsifier: strip one
# pointer -> named fail" + the stale-prose sweep and the Q7 llama-moe
# cross-check of AC3, and AC5's byte-unchanged-literals bar).
#
# Three arms:
#   p1  every note cf-160 touched carries a DATED cf-160 pointer (annotate-
#       never-rewrite means the pointer is the only machine-visible fact the
#       wave made in prose; a note edited WITHOUT it is an untracked rewrite);
#   p2  the stale-attribution sweep — no LIVE sentence may still assert
#       radiance serves on the gpu-ai cluster (skills source+generated, notes,
#       AGENTS.md); dated history/annotation lines are exempt BY PATTERN, and
#       the exemption is teeth-proven both ways (a planted bare assertion must
#       redden, the shipped historical lines must NOT);
#   p3  the Q7 collapse cross-check — llama-moe survives in prose ONLY as a
#       retirement record, plus the literal-preservation bar (AC5): provider
#       name gpu-ai, the runner/loop ids and the Model(s) checklist label
#       "Local (gpu-ai)" byte-untouched. [2026-12-14 cf-205 C15 era moves,
#       dated: the dispatch-literal leg became the cf-140 Q-B retirement bar
#       (the dispatcher file is gone); the provider-config leg is re-anchored
#       PROVIDER-SCOPED — gpu-ai baseURL == the ai-router front (T1 EXECUTED,
#       D-P46) and llama.spencerslab.com keeps its live referent under the
#       keyless gpu-llama provider (D-P47 — a whole-file llama-absence needle
#       is forbidden law). The baseURL leg is DESIGNED-RED naming C15 until
#       the dev flip lands.]
#
# Designed-RED at test-write: the pointer legs are red until C05 lands (notes
# not yet annotated); p3's literal pins are green now and must STAY green.
#
# Run from the repo root:
#   bash tests/notes/cf160-pointers.sh          # p1..p3
#   bash tests/notes/cf160-pointers.sh p2       # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3; do WANT["p$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^p[1-3]$ ]] || fail "unknown check id '$a' (expected P1..P3)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# The notes cf-160 annotates (C05 task list; the values-pinned cells of these
# already moved in C02 — this suite owns the NON-pinned prose pointer).
NOTES=(
  .agents/notes/radiance-host-tuning.md
  .agents/notes/radiance-on-target-acceptance.md
  .agents/notes/radiance-second-gpu-tp2.md
  .agents/notes/radiance-q27-boot.md
  .agents/notes/strata-host-prep-gpu-ai.md
  .agents/notes/vllm-on-target-acceptance.md
)
# Pointer check (shared by the live leg and the falsifier): a dated cf-160
# line — the token AND a 2026 date on it.
pointer_ok() {  # $1 = file
  grep -qE 'cf-160' "$1" && grep -B2 -A2 'cf-160' "$1" | grep -qE '2026-1[12]-[0-9]{2}'
}

# --- p1: dated cf-160 pointer in every annotated note ----------------------------
if want p1; then
  for f in "${NOTES[@]}"; do
    [ -f "$f" ] || fail "p1: $f missing — a note cf-160's scope names is gone (deleting a note is not annotating it)"
    pointer_ok "$f" \
      || fail "p1: $f carries no dated cf-160 pointer line — superseded prose without its marker is an untracked rewrite (annotate-never-rewrite, DECISIONS §Conventions)"
  done
  # Falsifier: strip the marker from a temp copy — the checker must redden.
  probe=$(mktemp)
  sed 's/cf-160/cf-x60/g' "${NOTES[0]}" > "$probe"
  if pointer_ok "$probe"; then
    rm -f "$probe"
    fail "p1 teeth: a note whose cf-160 marker was renamed still passed — the pointer arm is an always-pass"
  fi
  rm -f "$probe"
  ok "p1: all six relocated-surface notes carry a dated cf-160 pointer, and the stripped-marker copy reddened (C05 AC3/AC4)"
fi

# --- p2: stale-attribution sweep -------------------------------------------------
# AC3 wording: "only dated cf-160 annotations / history lines match". Two
# surfaces, two mechanisms, all teeth-proven:
#   * LIVE prose (.rulesync/skills source+generated twins, AGENTS.md): a hit
#     must carry its annotation ON THE LINE (these files describe the shipped
#     state — an un-annotated assertion here is a lie, not history).
#   * NOTES (.agents/notes/*): pinned runbooks/rosters whose bodies ARE
#     history once annotated. A notes file is history-exempt only when it
#     carries the dated cf-160 pointer p1 demands (token + 2026 date in its
#     window); an unannotated notes file's assertions count LIVE.
attr_hits() {  # $1 file -> radiance/gpu-ai attribution hits (line-tagged)
  grep -niE 'radiance[^.]*?on gpu-ai|radiance[^.]*?gpu-ai cluster|on gpu-ai[^.]*?radiance|gpu-ai cluster[^.]*?radiance' "$1" 2>/dev/null \
    | sed "s|^|$1:|" || true
}
note_annotated() {  # $1 file -> 0 when it carries a dated cf-160 pointer
  grep -qE 'cf-160' "$1" && grep -A2 -B2 'cf-160' "$1" | grep -qE '2026-1[12]-[0-9]{2}'
}
if want p2; then
  bad=""
  for f in AGENTS.md $(find .rulesync/skills -name '*.md' 2>/dev/null | sort); do
    [ -f "$f" ] || continue
    h=$(attr_hits "$f" | { grep -vE 'cf-160|2026-11-2[0-9]|relocat|former|was served|pre-move|retired|history|supersed' || true; })
    [ -n "$h" ] && bad="$bad$h
"
  done
  for f in .agents/notes/*.md; do
    [ -f "$f" ] || continue
    note_annotated "$f" && continue
    h=$(attr_hits "$f")
    [ -n "$h" ] && bad="$bad NOTE-UNANNOTATED: $h
"
  done
  [ -z "$bad" ] || fail "p2 (C05 AC3): live radiance-on-gpu-ai-cluster assertions remain (skills/AGENTS need on-line dated annotations; notes need the cf-160 pointer p1 pins):
$(printf '%s' "$bad" | grep -v '^$' | head -24)"
  # Teeth all ways (§12.13 green-both-ways), including the notes rule:
  probe=$(mktemp -d)
  mkdir -p "$probe/.rulesync/skills/x" "$probe/.agents/notes"
  printf 'The radiance lanes serve on the gpu-ai cluster.\n' > "$probe/.rulesync/skills/x/SKILL.md"
  printf 'History: radiance was served on gpu-ai until 2026-11-28 (cf-160 relocated the fleet).\n' > "$probe/.agents/notes/n.md"
  printf 'The radiance pod runs on the gpu-ai cluster.\n' > "$probe/.agents/notes/unpinned.md"
  printf 'cf-160 (2026-11-28): the fleet moved.\nThe radiance pod runs on gpu.\n' > "$probe/.agents/notes/pinned.md"
  live_claim_hit=$(grep -niE 'radiance[^.]*?(gpu-ai cluster|on gpu-ai)' "$probe/.rulesync/skills/x/SKILL.md" | { grep -vE 'cf-160|2026-11-2[0-9]|relocat|former|was served|pre-move|retired|history|supersed' || true; })
  [ -n "$live_claim_hit" ] || { rm -rf "$probe"; fail "p2 teeth: a planted bare gpu-ai-cluster assertion in skills prose passed the sweep — the exemption list is swallowing live claims"; }
  hist_hit=$(grep -niE 'radiance[^.]*?(gpu-ai cluster|on gpu-ai)' "$probe/.agents/notes/n.md" | { grep -vE 'cf-160|2026-11-2[0-9]|relocat|former|was served|pre-move|retired|history|supersed' || true; })
  [ -z "$hist_hit" ] || { rm -rf "$probe"; fail "p2 teeth: the sweep flagged an annotated HISTORY line — C05's own annotations would red this leg at review"; }
  note_annotated "$probe/.agents/notes/pinned.md" || { rm -rf "$probe"; fail "p2 teeth: a dated-annotated note file did not read as history-exempt — the notes rule is dead"; }
  if note_annotated "$probe/.agents/notes/unpinned.md"; then
    rm -rf "$probe"
    fail "p2 teeth: an UN-annotated note file read as history-exempt — the notes rule blesses untracked prose"
  fi
  rm -rf "$probe"
  ok "p2: no live radiance-on-gpu-ai-cluster attribution in skills/AGENTS (on-line annotation law); every notes file either assertion-free or carrying its cf-160 pointer (history exemption); the four teeth probes bite (C05 AC3)"
fi

# --- p3: Q7 prose absence + literals untouched -----------------------------------
moe_prose_sweep() {  # $1 root -> llama-moe prose hits that are not retirement records
  grep -rn 'llama-moe' "$1/.rulesync/" "$1/.agents/notes" "$1/AGENTS.md" 2>/dev/null \
    | grep -vE 'cf-160|retired|go(es)? dark|disposition|never existed|reorg|2026-11-2[0-9]' || true
}
if want p3; then
  bad=$(moe_prose_sweep .)
  [ -z "$bad" ] || fail "p3 (C05 AC3 / batched Q7): llama-moe survives in prose as a LIVE endpoint claim (retirement records exempt):
$bad"
  # Teeth: the sweep runs on a probe tree carrying one live claim and one
  # dated retirement line (the grep matches NOTHING today, so the arm is only
  # as trustworthy as this probe — §12.13's green-both-ways).
  probe=$(mktemp -d)
  mkdir -p "$probe/.agents/notes"
  printf 'Use the llama-moe.spencerslab.com endpoint for the MoE catalog.\n' > "$probe/.agents/notes/live.md"
  printf 'The llama-moe host went dark with cf-160 (retired 2026-11-28).\n' > "$probe/.agents/notes/record.md"
  cd "$probe"
  hits=$(grep -rn 'llama-moe' .agents/notes 2>/dev/null | grep -vE 'cf-160|retired|go(es)? dark|disposition|never existed|reorg|2026-11-2[0-9]' || true)
  cd - >/dev/null
  rm -rf "$probe"
  printf '%s\n' "$hits" | grep -q 'live.md' \
    || fail "p3 teeth: a planted live llama-moe endpoint claim passed the prose sweep — the Q7 absence arm is an always-pass"
  printf '%s\n' "$hits" | grep -q 'record.md' \
    && fail "p3 teeth: the dated retirement-record line was flagged — C05's own annotations would red this leg at review"
  # Literal-preservation bar (AC5): the owner-gated surfaces stay byte-intact.
  grep -qF 'gpu-ai/qwen3.8-flash-next-radiance' .agents/loops/pipeline-worker.md \
    || fail "p3 (C05 AC5): the runner literal moved in the loop file — literals move ONLY by a fresh owner ruling; cf-160 repoints the clusters, never the id"
  # [2026-12-14 cf-205 C15 test-lane repair, pre-existing-red disposition]: this
  # leg formerly DEMANDED the strata-q4 literal inside .agents/loops/pipeline-dispatch.md
  # — the dispatcher's loop file the cf-140 owner ruling Q-B deleted at C17
  # (7a3aa3e30). The leg was unsatisfiable from that commit on (the suite sits
  # outside the per-chunk batteries, which is why no wave surfaced it). Converted
  # to the dated retirement bar, the same law the loop roster keeps elsewhere: the
  # file stays GONE and its literal returns with nothing — a re-add needs a fresh
  # owner ruling and its own era move, it does not silently re-legitimise.
  [ ! -e .agents/loops/pipeline-dispatch.md ] \
    || fail "p3 (cf-140 Q-B/C17 retirement, dated re-pin 2026-12-14): .agents/loops/pipeline-dispatch.md is back — the dispatcher retired with its loop file; restoring it (or its literal) is a fresh owner ruling, never a silent re-add"
  # cf-205 C15 re-anchor (2026-12-14, owner rulings D-P46/D-P47, chunks/C15.md
  # Tests-4): the old fallback leg — grep the WHOLE file for the llama baseURL
  # string — passes post-flip ONLY because the keyless gpu-llama provider keeps
  # that host (D-P47's keep-via-second-provider), i.e. it went vacuous exactly
  # when the flip it guarded landed. Re-anchored provider-scoped: gpu-ai's OWN
  # baseURL is the ai-router front (T1 EXECUTED), and the llama host retains a
  # LIVE provider-scoped referent under gpu-llama (D-P47 — the guard means what
  # it guarded without ever asserting the host's whole-file absence, which the
  # D-P47 law forbids). DESIGNED-RED naming C15 until the dev flip + the
  # gpu-llama block land; node eval over the JSONC is the M3/H5 method.
  node -e '
    const fs = require("fs");
    const o = eval("(" + fs.readFileSync(".opencode/opencode.jsonc", "utf8") + ")");
    const provs = o.providerMetas || o.providers || {};
    const gpu = provs["gpu-ai"];
    if (!gpu) { console.log("the gpu-ai provider row vanished — this ticket repoints clusters/endpoints, not providers"); process.exit(1); }
    if (!gpu.settings || gpu.settings.baseURL !== "https://ai-router.spencerslab.com/v1") {
      console.log("gpu-ai baseURL is " + (gpu.settings && gpu.settings.baseURL) + ", want the ai-router front (T1 EXECUTED under D-P46) — DESIGNED-RED naming C15"); process.exit(1); }
    const ll = provs["gpu-llama"];
    if (!ll || !ll.settings || ll.settings.baseURL !== "https://llama.spencerslab.com/v1") {
      console.log("the llama host has no live referent under gpu-llama (D-P47: gpu-llama carries llama.spencerslab.com) — DESIGNED-RED naming C15"); process.exit(1); }
    console.log("p3-baseurl-ok");
  ' || fail "p3 (C05 AC5 / cf-143 D27 / cf-205 D-P46+D-P47): the gpu-ai provider/endpoint posture or the llama-host live referent is not the C15 end-state — endpoint moves are dated era legs; the D-P47 law keeps llama.spencerslab.com REFERENCED (never absence-asserted)"
  grep -qF 'Local (gpu-ai)' scripts/provision-board.py \
    || fail "p3 (C05 AC5): the Model(s) checklist label 'Local (gpu-ai)' was renamed — it names the PROVIDER/class, not the cluster; the batched round left it owned by the owner, so cf-160 keeps it byte-unchanged"
  ok "p3: llama-moe appears in prose only as retirement record; the runner literal and the board checklist label are byte-untouched, the dispatcher file keeps its cf-140 Q-B retirement, and the provider-config bar reads C15-shaped (gpu-ai baseURL == ai-router, T1 EXECUTED per D-P46; the llama host live under gpu-llama per D-P47) (C05 AC3/AC5, Q7 collapse cross-check)"
fi

printf 'PASS: cf-160 prose-surface checks (%d ok)\n' "$checks"
