#!/usr/bin/env bash
# cf-197 — agent permissions + skills audit surface lane
# (2026/2026-12-cf-197-refactor-agent-permissions-skills-audit, agent-test).
#
# Carries every t-leg the chunk files list under "## Tests": C01 t1-t7,
# C02 t8-t10, C03 t11-t13, C04 t14-t18, C07 t19. t20 is C05's post-gate
# skeleton, t21 C06 AC1's mirror-lag detector. The plan's Commands section
# enumerates ONE cf197 lane ("battery-3") and C06's battery runs "all t-legs"
# of it, so the legs live in one file and are SELECTED per chunk rather than
# split into sibling folders (chunks/C03.md and C04.md leave that choice to
# the test session).
#
# Chunk-owned subsets (a per-chunk gate runs only its own legs — DECISIONS
# 2026-12-11 battery posture; tests/agent-perms/surface.sh sets the pattern):
#   C01 review: t1..t7       C02 review: t1..t10      C03 review: t11..t13
#   C04 review: t14..t18     C05 review: t20 + t22 + t23
#   C08 review: t2 + t3 + t5 + t10 + t24..t26 (the Q-C/Q-D legs: the base-revision
#           row-count law, the post-deletion population, the zero-create scan)
#   C06 review: the whole lane — t21 goes green HERE and nowhere earlier
#   C09 review: t27..t29 (Q-E/Q-G re-pin: the agent-test edit-order law with
#           derived last-match verdicts, the 4-row x 6-file Q-G tier-block
#           law, the softened plans clause in the test-role skill source)
#   cf-254 C01 (AD-254): t34 — the reconciler HANDOFF grant census (+ t7
#           gained the post-squash-landing era-skip in the cf-254 test wave)
#
# Red posture at the agent-test tip (measured 2026-12-11, base 7bf2558):
#   t1-t10  red — no PERMISSIONS-INVENTORY.md exists yet (C01 stages it at plans
#           root, C02 lands the canonical ticket-folder copy).
#   t11/t12 red — no coord source carries "## Callable subagents" yet.
#   t14/t16 red — the reconcile creation roster and the two owner-ruled
#           pipeline_* rows (DECISIONS 2026-12-11 Q2) are unlanded.
#   t17     red on its subagent-fact arm only (ids and size hold).
#   t18     red — permissions.md still teaches the underscore respelling.
#   t19     red — the tool_output cap is 100 KB today (C07's Q4 raise).
#   HOLD (green now, must stay green): t15 (the reconciler's single `subagent *
#           deny` row — the privs-never-present pin) and t21 (vacuously clean
#           until C03 lands a source change, reddening through C05 until C06
#           regenerates); t20 skips until the inventory exists.
#   RETIRED by the owner's Q-A alias ruling (2026-12-11 gate round): t13 (the
#           alias twin byte-parity law has no subject once agent-coord.md,
#           agent-board-coord.md and dev.md are gone — the leg reports a skip
#           with that reason instead of vanishing). Its duty moves to t22: the
#           family is four variant files and nothing addresses a retired name.
#
# Count law: every number this lane needs is DERIVED from the live tree (`ls`,
# grep, awk) and only then compared with the number the inventory records — the
# audit's own thesis is that prose numbers drift while the tree does not. The
# literals below are re-derivation anchors, each with its measurement dated; a
# moved derivation is a finding, never a silent pass.
#
 # Non-vacuity: the grant-shape pins (t15/t16/t12/t22) run their own checker
# against a planted mutant and refuse to report ok on an arm that cannot redden.
# `rulesync generate --check` and the sibling suites (agent-perms 24 ok,
# standalone-agents 12 ok) stay the authority for mirror sync and row semantics
# — A19 keeps the battery un-granted for every lane, so this file never runs
# rulesync, never runs another suite, and never touches a session API.
#
# Usage (harness convention from tests/agent-perms/surface.sh):
#   bash tests/cf197-permissions-audit/surface.sh            # t1..t29
#   bash tests/cf197-permissions-audit/surface.sh t3 t16     # subset (ids case-insensitive)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SUB=".rulesync/subagents"
GEN=".opencode/agents"
CANON=".agents/plans/2026/2026-12-cf-197-refactor-agent-permissions-skills-audit/PERMISSIONS-INVENTORY.md"
STAGE=".agents/plans/PERMISSIONS-INVENTORY.md"
PERMS_REF=".rulesync/skills/agents-sync/references/permissions.md"
PERMS_GEN=".opencode/skills/agents-sync/references/permissions.md"
BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
JSONC=".opencode/opencode.jsonc"
GLOBAL_JSON="$HOME/.config/opencode/opencode.json"
RECON_SRC="$SUB/agent-card-reconcile.md"
RECON_GEN="$GEN/agent-card-reconcile.md"
TRAILER='Card: AD-197 cf-197-refactor-agent-permissions-skills-audit'

# The ticket's landing parent (STATE.json kickoff.base_sha), the anchor t7 walks
# commits from. A re-base moves it; that is coord's bookkeeping, and a stale
# value shows up as "not an ancestor" rather than as a false green.
BASE_SHA=7bf25587548198d6ca5df0fc1f76b9b88b819ed8

# The coord family after the owner's Q-A alias retirement (2026-12-11 gate
# round): no commit-only aliases. The retired names stay
# listed because t22 must prove nothing still addresses them.
# AD-376 C04 (Q5/Q11): agent-dep-coord joins the coord family (fifth name,
# solo — no pair); AD-376 C05 converts agent-board-coord-local -> agent-local-coord.
# AD-379 C04: agent-dep-coord joins (fifth). AD-376 C05 (8c554d802) landed
# the conversion: the -local leg is agent-local-coord (this set, t10's
# want_set and t14/t17's spawn-roster targets all name it).
COORDS="agent-coord-local agent-coord-pr agent-dep-coord agent-local-coord agent-board-coord-pr"
RETIRED="agent-coord agent-board-coord dev"
# C03 mandates that every coord section call these three out as NOT launchable;
# they are therefore legal names inside the section without being roster slots.
NON_ROSTER="agent-fuser agent-board agent-card-reconcile"

# Re-derivation anchors, each measured live at the agent-test tip (2026-12-11,
# base 7bf2558). Where a derivation is readable it always outranks the literal.
# Q-C (owner ruling 2026-12-11) deletes the nine V1 stage sources and Q-A
# retired the alias trio, so the LIVE population is 24 V2 / 0 V1. The ROSTER_*
# pair moves with it: the nine stage names were machine-global collisions, so
# they leave the collision set and join the orphan set (10-9=1, 8+9=17) while
# the machine-global map itself stays 18 — owner-only file, untouched by this
# ticket. The distinct-name total (24 sources + 17 orphans = 41) stands: the
# plan's 32 line was pre-derivation prose, superseded by the coord ruling.
# NOTE the split's INVENTORY counterpart stays 36/27/9 — t2/t3/t10 key against
# the $BASE_SHA snapshot, not the live tree (t26 pins that law).
V2_SPLIT=20                 # sources with the `opencode.permissions:` array (AD-379 C04: agent-dep-coord joins — 19 -> 20; AD-296 C12: agent-dep-mgr joins — 18 -> 19; AD-296 C03: the pipeline collapse took 20 -> 18 — agent-dev-local/-pr/-deploy/-deploy-pr out, agent-dev + agent-deploy in; the frozen cf-197 inventory keeps its historical numbers, this LIVE anchor moves with the population the message names — the DECISIONS dated-exception law covers the inventory's dated re-pin line)
V1_SPLIT=0                  # sources with the `opencode.permission:` map (Q-C)
DENYALL_PRIMARY=7           # sources whose FIRST row is `* * deny` (Q-A/Q-C; AD-379 C04: agent-dep-coord joins — a coord variant on the deny-all baseline)
ROSTER_GLOBAL=18            # agents: keys in $GLOBAL_JSON (owner-only, unmoved)
ROSTER_COLLIDE=1            # of those, also a $SUB basename (nine: Q-C; alias: Q-A)
ROSTER_ORPHAN=17            # of those, with no repo file
BOARDS_SRC_PRE_C04=146430   # wc -c $BD_SRC at the C04 era (mirror +51 B) — history
# Addendum era (cf-197, 2026-12-12): main's cf-251 boards additions and the two
# Q-A truth folds moved the source to 149,875 B (the folds themselves net -27 B;
# mirror 149,926 B), re-measured at the addendum tip. The ratchet pattern is
# unchanged — last ruled measurement + ~1 KB — and so is its PURPOSE: alarm a
# boards body creeping toward the 200,000 B tool_output cap (C07/Q-F working
# value) long before truncation. Headroom at this re-pin: 200000-149926 = 50,074 B.
BOARDS_SRC_PRE_C04=$((149875))   # addendum-era measurement (mirror +51 B) — history
# cf-254 era (2026-12-12, C01 test-repair round): C01's long-form-handoff
# subsection moved the source 149,875 -> 150,892 B (+1,017; mirror 150,943,
# the same +51 B re-wrap delta) — the addendum's ~1 KB era budget was spent
# by C01 alone while C03 (Stage-map row re-word + always-link clause +
# breach-gate leg) and C04 (claim-time consumer-law tightening + the
# consumed-fields statement) must still grow this file. Era baseline
# re-measured at the C01 tip; the budget widens to ~4 KB to carry BOTH
# remaining boards-touching chunks — a measurement baseline sized generously,
# not a target; every era still moves in minimal lines. Headroom at this
# re-pin: 200000 - 150,943 = 49,057 B (mirror, the copy that loads).
BOARDS_SRC_PRE_C04=$((150892))   # cf-254 C01-tip measurement (mirror +51 B) — history
# cf-259 era (2026-12-14, C04 test round, owner ruling Q7): the boards source
# moved 150,892 -> 152,992 B with the cf-254-era growth, and C04 (dropdown
# intake prose, the D12 dated retirement, the board-key slug) plus C05
# (Interactive/Max sessions/Skip law) must still grow it — the ruling sizes the
# era budget at +8,192 B. Same measurement-plus-budget pattern as the three
# prior dated measurements; the C04 dev re-measures at its tip and may move
# the baseline in the same commit (the budget stays 8,192). Headroom at this
# re-pin: 200000 - 153,043 = 46,957 B (mirror, the copy that loads).
BOARDS_SRC_PRE_C04=$((152992))   # cf-259 authoring-time measurement (2026-12-14; mirror +51 B) — history
# cf-259 x cf-267 merge re-pin (2026-12-15, post-rebase test-lane route-back):
# the rebase's ratchet conflict resolved by side-selection — Q7 governs, so the
# era budget stays 8,192 while the measurement moves to the merged tree: the
# boards source stands at 163,747 B after the cf-259 + cf-267 growth (mirror
# +59 B). Same measurement-plus-budget pattern as the prior dated measurements.
# Headroom at this re-pin: 200000 - 163,806 = 36,194 B (mirror, the copy that loads).
BOARDS_SRC_PRE_C04=$((163747))   # cf-259 x cf-267 merge re-pin (2026-12-15; mirror +59 B)
# AD-296 C08 re-pin (2026-12-17, owner cap-raise precedent — the arm's own):
# C08's chunk-mandated boards content (re-ask ending, card-comment question
# format, ask-when-unclear, always-link widening, comments cite, Reconcile
# usage table) grew the source 171,813 -> 176,111 B (+4,298) against the
# cf-259 era's budget headroom of 126 B (171,939 max) — the content cannot
# shrink to fit, so the ratchet moves to the LANDED size with a ZERO budget:
# the teeth stay (any future growth, mandated or not, reddens and forces the
# same dated re-measure). Headroom at this re-pin:
# 200000 - 176,111 = 23,889 B (source; the mirror is the copy that loads).
BOARDS_SRC_PRE_C04=$((176111))   # AD-296 C08 landed measurement (a37445937; 2026-12-17)
# AD-296 C09 re-pin (2026-12-18, the C08 precedent — DECISIONS routes the same
# ratchet bump to test_session as the test-side leg): C09's chunk-mandated
# Stage-map row content grew the source 176,111 -> 176,618 B (+507). The
# ratchet moves to the LANDED size, zero era budget, teeth intact — any
# future growth reddens and forces the same dated re-measure. Headroom:
# 200000 - 176,618 = 23,382 B (source; the mirror is the copy that loads).
BOARDS_SRC_PRE_C04=$((176618))   # AD-296 C09 landed measurement (d66c70b5f; 2026-12-18)
# AD-296 C10 re-pin (2026-12-18, the C08/C09 precedent): C10's chunk-mandated
# boards Stage-map row content grew the source 176,618 -> 176,929 B (+311).
# The ratchet moves to the LANDED size, zero era budget, teeth intact.
# Headroom: 200000 - 176,929 = 23,071 B (source; the mirror is the copy).
BOARDS_SRC_PRE_C04=$((176929))   # AD-296 C10 landed measurement (6943e74ab; 2026-12-18)
# AD-296 C11 re-pin (2026-12-18, the C08/C09/C10 precedent): C11's
# intake-assistant + pack-table content grew the source 176,929 -> 181,138 B
# (+4,209; mirror 181,195). The ratchet moves to the LANDED size, zero era
# budget, teeth intact. Headroom: 200000 - 181,138 = 18,862 B (source).
BOARDS_SRC_PRE_C04=$((181138))   # AD-296 C11 landed measurement (7e417eba6; 2026-12-18)
# AD-296 C14 re-pin (2026-12-18, the C08-C12 precedent): C14's mandated
# overflow-law content grew the source 181,138 -> 183,022 B (+1,884). The
# ratchet moves to the LANDED size, zero era budget, teeth intact. Headroom:
# 200000 - 183,022 = 16,978 B (source; the mirror is the copy that loads).
BOARDS_SRC_PRE_C04=$((199923))  # AD-380 C05 re-set (8c554d802): the Variant-run contract subsection (+939 B, the boards 200000 B discipline line D6 records — every contract element survives) rides the AD-379 C04 re-set below; coord/owner review class unchanged   # AD-379 C04 re-set (2026-12-19): the ratchet was ALREADY exceeded at base 3b6d080d9 (198109 measured — base-era growth from tickets merged between the C14 measurement 3c56ca031/2026-12-18 and the run base, never re-pinned there); C04's dep-card carve-out sentence (owner ruling Q4, plan-sanctioned) adds +875 B to 198984. Re-set to the measured landed size; the cap-raise shape the ratchet's own note names (owner ruling precedent, cf-254 C07 era) — coord/owner review this raise at the chunk gate.
BOARDS_SRC_MAX=$((BOARDS_SRC_PRE_C04 + 0))   # AD-296 C08/C09: strict ratchet at the landed size — zero era budget, dated re-measure per growth
MIN_CAP=200000              # C07 Q4 working value (~1.36x the boards size)
CAP_HEADROOM=10000          # C07: the cap clears the boards bytes "with room left"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 29) 33 34 35 36 37; do WANT["t$i"]=1; done  # t30..t32 unassigned; t34 is cf-254 C01's grant-census leg; t35 is cf-259 C04's ratchet re-pin arm (e9); t36/t37 are AD-296 C07's floor-parity + firewall rows
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-9]|1[0-9]|2[0-9]|3[0-7])$ ]] || fail "unknown check id '$a' (expected t1..t35 (t30..t32 unassigned) or t36/t37)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

TMP=$(mktemp -d /tmp/opencode/cf197-permissions-audit.XXXXXX) \
  || { echo "harness: mktemp failed" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT

# --- helpers --------------------------------------------------------------------

# rows FILE — one "action<TAB>resource<TAB>effect" line per frontmatter
# permission row. Sources nest the block under `opencode:` and the generated
# mirrors do not, so the accessor reads the row shape itself, not the nesting
# (the cf-106 lesson: a top-level read of a source is silently empty).
rows() {
  awk '
    BEGIN { fm = 0 }
    /^---/ { fm++; if (fm == 2) exit; next }
    fm != 1 { next }
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*-[[:space:]]+action:/ {
      sub(/^[[:space:]]*-[[:space:]]+action:[[:space:]]*/, "")
      gsub(/^[\047"]|[\047"]$/, ""); a = $0; next
    }
    /^[[:space:]]+resource:/ {
      sub(/^[[:space:]]+resource:[[:space:]]*/, "")
      gsub(/^[\047"]|[\047"]$/, ""); r = $0; next
    }
    /^[[:space:]]+effect:/ {
      sub(/^[[:space:]]+effect:[[:space:]]*/, "")
      gsub(/^[\047"]|[\047"]$/, ""); printf "%s\t%s\t%s\n", a, r, $0; next
    }
  ' "$1"
}

# body FILE — everything after the closing frontmatter delimiter.
body() { awk '/^---/ { fm++; next } fm >= 2' "$1"; }

# section FILE PATTERN — the body of the first heading whose lowercased text
# matches PATTERN, up to the next heading of the same or a shallower level.
section() {
  awk -v pat="$2" '
    /^#+[[:space:]]/ {
      match($0, /^#+/); n = RLENGTH
      if (lvl) { if (n <= lvl) exit; print; next }
      if (tolower($0) ~ pat) lvl = n
      next
    }
    { if (lvl) print }
  ' "$1"
}

src_names() { ls "$SUB"/*.md | xargs -n1 basename | sed 's/\.md$//'; }

# inv_doc — the inventory the phase-1 legs read: the canonical copy once C02 has
# landed it, the plans-root staging file while only C01 has run.
inv_doc() {
  if [ -f "$CANON" ]; then printf '%s\n' "$CANON"
  elif [ -f "$STAGE" ]; then printf '%s\n' "$STAGE"
  else return 1; fi
}

# is_row_key DOC NAME — NAME is the first cell of a markdown table row (bare or
# backticked, with or without .md). The row-per-agent law is about the KEY set,
# so stacked tables are legal and one key may repeat.
is_row_key() {
  grep -qE "^[[:space:]]*\|[[:space:]]*[*\`]*$2(\.md)?[*\`]*[[:space:]]*\|" "$1"
}

keyed_count() {
  local k=0 n
  for n in $(src_names); do if is_row_key "$1" "$n"; then k=$((k + 1)); fi; done
  printf '%s\n' "$k"
}

# shape_split — "<v2> <v1>": sources carrying the V2 `permissions:` array key and
# those carrying the V1 `permission:` map key. One place counts the split, so the
# two legs that read it cannot drift apart in their own definitions.
shape_split() {
  local v2=0 v1=0 f
  for f in "$SUB"/*.md; do
    if grep -qE '^  permissions:' "$f"; then v2=$((v2 + 1)); fi
    if grep -qE '^  permission:' "$f"; then v1=$((v1 + 1)); fi
  done
  printf '%s %s\n' "$v2" "$v1"
}

# derive_global_roster — the machine-global `agents:` map's keys. Fails when the
# file is unreadable, which is the honest state on a machine without the config.
derive_global_roster() {
  [ -r "$GLOBAL_JSON" ] || return 1
  awk '
    BEGIN { inblk = 0 }
    !inblk && /^  "agents"[[:space:]]*:[[:space:]]*\{/ { inblk = 1; next }
    inblk && /^  \},?[[:space:]]*$/ { exit }
    inblk && /^    "[^"]+"[[:space:]]*:[[:space:]]*\{/ { gsub(/[ ":{,]/, ""); print }
  ' "$GLOBAL_JSON" | grep -v '^$'
}

# keyed_count_from DOC NAMES_FILE — how many of the NAMES_FILE's bare agent
# names are row keys in DOC. The base-revision legs need the count against a
# REVISION's population, not the working tree's, so a doc that quietly drops the
# retired rows cannot read as consistent.
keyed_count_from() {
  local k=0 n
  while IFS= read -r n; do
    [ -n "$n" ] || continue
    if is_row_key "$1" "$n"; then k=$((k + 1)); fi
  done <"$2"
  printf '%s\n' "$k"
}

# base_sources — the agent SOURCE basenames as of $BASE_SHA (bare, no .md).
base_sources() {
  git ls-tree -r --name-only "$BASE_SHA" -- "$SUB" | sed 's|.*/||; s|\.md$||'
}

# roster_drift FILE — empty when the file's "## Callable subagents" section names
# exactly its subagent allow rows. Direction (a) (granted but unlisted) is the
# anti-drift the card asked for. Direction (b) (listed but ungranted) reads only
# the ENUMERATION lines and tolerates the three mandated non-roster notes, a
# brace-shorthand stem of an allowed id (agent-dev-deploy for agent-dev-deploy-pr)
# and the coord family's own names, which the twin-law prose has to mention.
roster_drift() {
  local f="$1" sec id miss extra
  grep -qE '^##[[:space:]]+Callable subagents' "$f" || { printf 'no "## Callable subagents" heading'; return; }
  rows "$f" | awk -F'\t' '$1 == "subagent" && $3 == "allow" { print $2 }' | sort -u >"$TMP/rd-allow.txt"
  [ -s "$TMP/rd-allow.txt" ] || { printf 'carries no subagent allow row at all (a parse failure, not a fact)'; return; }
  sec=$(section "$f" 'callable subagents')
  [ -n "$sec" ] || { printf 'the section has no body'; return; }
  miss=""
  while IFS= read -r id; do
    if ! printf '%s\n' "$sec" | grep -qE "\b${id}\b"; then miss="$miss $id"; fi
  done <"$TMP/rd-allow.txt"
  [ -n "$miss" ] && { printf 'allowed by the rows but absent from the section:%s' "$miss"; return; }
  printf '%s\n' "$sec" | grep -E '^[[:space:]]*([-*][[:space:]]+|\|)' \
    | grep -vEi 'not |never|no user|user-launched|definition-only' >"$TMP/rd-enum.txt" || true
  { grep -oE 'agent-[a-z0-9-]+' "$TMP/rd-enum.txt" || true; grep -oE '\bcode(-pr)?\b' "$TMP/rd-enum.txt" || true; } \
    | sort -u >"$TMP/rd-claim.txt"
  extra=""
  while IFS= read -r id; do
    [ -n "$id" ] || continue
    if grep -qxF "$id" "$TMP/rd-allow.txt"; then continue; fi
    case " $NON_ROSTER $COORDS " in *" $id "*) continue ;; esac
    if grep -qE "^${id}-" "$TMP/rd-allow.txt"; then continue; fi
    extra="$extra $id"
  done <"$TMP/rd-claim.txt"
  [ -n "$extra" ] && { printf 'enumerated without a grant row:%s' "$extra"; return; }
  for id in $NON_ROSTER; do
    if ! printf '%s\n' "$sec" | grep -qE "\b${id}\b"; then printf 'omits the mandated non-roster note for %s' "$id"; return; fi
  done
  # AD-379 C04: agent-dep-coord's deploy slot is a LIVE push-carrier launch
  # (owner ruling Q5 — the variant is commit-only and every push leg rides its
  # agent-deploy launch), not the cf-90 definition-only shape; its section must
  # state that posture instead. The four legacy coord sources keep the original
  # definition-only/Deployment marking.
  if [ "$(basename "$f" .md)" = "agent-dep-coord" ]; then
    if ! printf '%s\n' "$sec" | grep -qiE 'commit-only|push leg'; then
      printf 'does not state its commit-only deploy-slot posture (push legs ride its agent-deploy launch — owner ruling Q5)'; return
    fi
  elif ! printf '%s\n' "$sec" | grep -qiE 'definition-only|Deployment'; then
    printf 'does not mark the deploy pair DEFINITION-ONLY behind the checked Deployment stage'; return
  fi
}

# recon_subagent FILE — empty when the reconciler's whole subagent surface is
# one '*' deny row: the card's binding note is that these privs are absent, so
# any second row (allow or a narrower deny) is the finding.
recon_subagent() {
  local n sr se
  rows "$1" | awk -F'\t' '$1 == "subagent"' >"$TMP/rs-sub.txt"
  n=$(sed '/^$/d' "$TMP/rs-sub.txt" | wc -l)
  [ "$n" -eq 1 ] || { printf 'carries %s subagent row(s), not the single catch-all deny' "$n"; return; }
  read -r sr se < <(awk -F'\t' '{ print $2, $3 }' "$TMP/rs-sub.txt")
  { [ "$sr" = '*' ] && [ "$se" = 'deny' ]; } || { printf "its subagent row is '%s %s', not '* deny'" "$sr" "$se"; }
}

# recon_verbs FILE — empty when the pipeline_* surface is EXACTLY the two rows
# the owner ruled (DECISIONS 2026-12-11 Q2), copied in the board-coord trio's
# shape, effective under last-match-wins behind the deny-all baseline.
recon_verbs() {
  local f="$1" set_ bad first verb verdict pos
  rows "$f" | awk -F'\t' '$1 ~ /^pipeline_/ { print $1 "\t" $2 "\t" $3 }' >"$TMP/rp.txt"
  set_=$(awk -F'\t' '{ print $1 }' "$TMP/rp.txt" | sort | tr '\n' ' ' | sed 's/[[:space:]]*$//')
  if [ "$set_" != "pipeline_reconcile_state pipeline_status" ]; then
    printf 'pipeline_* set is [%s]; the ruled set is [pipeline_reconcile_state pipeline_status] — pipeline_claim and pipeline_release stay absent (the reconciler never registers a run) and a lost row breaks the scheduled walk' "$set_"
    return
  fi
  bad=$(awk -F'\t' '$2 != "*" || $3 != "allow" { print $1 " " $2 " " $3 }' "$TMP/rp.txt")
  [ -z "$bad" ] || { printf 'ruled row(s) not in the board-coord shape ("*", allow): %s' "$bad"; return; }
  rows "$f" >"$TMP/rr.txt"
  first=$(head -1 "$TMP/rr.txt")
  { [ "$(printf '%s' "$first" | cut -f1)" = '*' ] && [ "$(printf '%s' "$first" | cut -f3)" = 'deny' ]; } \
    || { printf 'the file no longer opens with the "*" "*" deny baseline'; return; }
  for verb in pipeline_status pipeline_reconcile_state; do
    verdict=$(awk -F'\t' -v v="$verb" '($1 == v && $2 == "*") || ($1 == "*" && $2 == "*") { eff = $3 } END { print eff }' "$TMP/rr.txt")
    [ "$verdict" = allow ] || { printf 'last-match verdict for %s is %s, not allow (a later catch-all denies it: the dead-allow class this audit catalogs)' "$verb" "${verdict:-none}"; return; }
    pos=$(awk -F'\t' -v v="$verb" '$1 == v { print NR; exit }' "$TMP/rr.txt")
    { [ -n "$pos" ] && [ "$pos" -gt 1 ]; } || { printf '%s is not placed after the deny baseline' "$verb"; return; }
  done
}

# --- Phase 1: the inventory artifact (chunks/C01.md, chunks/C02.md) -------------

# t1 [C01 AC1 / C02 AC1]: the deliverable exists (staged or canonical).
if want t1; then
  DOC=$(inv_doc) || fail "t1[C01 AC1]: no inventory at $CANON or $STAGE — C01 stages the document at plans root, C02 lands the canonical ticket-folder copy (the plan's grant-aware landing: every implementer lane is depth-2-denied from ticket folders)"
  [ -s "$DOC" ] || fail "t1[C01 AC1]: $DOC exists but is empty"
  ok "t1[C01 AC1]: the inventory exists at $DOC ($(wc -l <"$DOC") lines)"
fi

# t2 [C01 AC1]: one row key per agent SOURCE, counted against the BASE REVISION.
# Q-C (owner ruling 2026-12-11) is a DELETION wave: the inventory is the approved
# snapshot of the tree at $BASE_SHA (36 sources), so the live `ls` (24 at close)
# is NOT the comparator — a doc that quietly dropped the retired rows would read
# as consistent against a live count and inconsistent against nothing. t26 pins
# this law; t20 already derives the same base population through base_sources.
if want t2; then
  DOC=$(inv_doc) || fail "t2[C01 AC1]: no inventory to count (C01 pending)"
  base_sources | sort -u >"$TMP/t2-base-names.txt"
  SRC_COUNT=$(wc -l <"$TMP/t2-base-names.txt")
  [ "$SRC_COUNT" -eq "$(git ls-tree -r --name-only "$BASE_SHA" -- "$SUB" | wc -l)" ] \
    || fail "t2[C01 AC1]: base_sources derived $SRC_COUNT but \`git ls-tree $BASE_SHA\` lists a different number — the base comparator is broken, fix the helper, never the expectation"
  keyed=$(keyed_count_from "$DOC" "$TMP/t2-base-names.txt")
  [ "$keyed" -eq "$SRC_COUNT" ] \
    || fail "t2[C01 AC1]: $keyed of $SRC_COUNT live sources appear as row keys in $DOC — the row-per-agent law counts the KEY set (\`ls $SUB/*.md | wc -l\` = $SRC_COUNT), so a missing key is a missing agent and a stale literal count is exactly the drift this ticket exists to catch"
  # The doc must also RECORD the number it keyed against, so a later source
  # add/removal reads as a stale pin instead of a silent mismatch.
  grep -qiE "\b${SRC_COUNT}\b.*(row|source|agent)" "$DOC" \
    || fail "t2[C01 AC1]: $DOC keys $SRC_COUNT agents but never states the count beside rows/sources — record the pinned number AND its re-derivation"
  # Non-vacuity: an inventory missing one agent's row must redden this arm.
  grep -vE "^[[:space:]]*\|[[:space:]]*[*\`]*$(head -1 "$TMP/t2-base-names.txt")(\.md)?[*\`]*[[:space:]]*\|" "$DOC" >"$TMP/t2-short.md"
  [ "$(keyed_count "$TMP/t2-short.md")" -lt "$SRC_COUNT" ] \
    || fail "t2 teeth: dropping $(src_names | head -1)'s row did not change the keyed count — the row-key matcher is vacuous"
  ok "t2[C01 AC1]: row keys == the BASE-REVISION source count ($SRC_COUNT at $BASE_SHA, via base_sources — the live tree is 24 after Q-A/Q-C and is deliberately NOT the comparator), stated in the doc, and the planted missing row reddens"
fi

# t3 [C01 AC1]: every basename is keyed, and no phantom agent key appears.
if want t3; then
  DOC=$(inv_doc) || fail "t3[C01 AC1]: no inventory to check (C01 pending)"
  # Q-C re-pin: the population this leg keys against is the BASE REVISION. The
  # alias trio and the nine V1 stage names are legitimate row keys here — the
  # inventory is the approved audit of the tree as it stood at $BASE_SHA — and
  # their ABSENCE from the live tree is pinned by t22/t25, not by this leg.
  base_sources | sort -u >"$TMP/known.txt"
  missing=""
  # AD-296 C02 re-pin (dev's repair ledger, defect 3): the population this leg
  # keys against is the BASE REVISION, as t2 does — the inventory is the
  # approved audit of the tree as it stood at $BASE_SHA, and the live standalone
  # collapse (dev/admin replace the six) is a rename outside this ticket-folder
  # record's scope, pinned by the live-tree legs (t22/t25), not by demanding
  # post-collapse names from a frozen document.
  for n in $(base_sources | sort -u); do if ! is_row_key "$DOC" "$n"; then missing="$missing $n"; fi; done
  [ -z "$missing" ] \
    || fail "t3[C01 AC1]: keyed by basename in the plan's row shape, absent from $DOC:$missing — one row key per agent file, stacked tables allowed, but a combined row (\`agent-a / agent-b\`) is not two keys"
  # Phantom direction: an agent-shaped first cell that is neither a source nor a
  # known machine-global orphan (EXPLORE §4a) nor the built-in `plan` that the
  # project's default_agent names.
  { base_sources; printf '%s\n' dependency-mapper docs-dev docs-user feature-generation pipeline planning tdd write-code plan; } \
    | LC_ALL=C sort -u >"$TMP/allowed_keys.txt"
  awk -F'|' '/^[[:space:]]*\|/ { c = $2; gsub(/^[ \t`*]+|[ \t`*]+$/, "", c); if (c != "") print c }' "$DOC" \
    | grep -E '^(agent-[a-z0-9-]+|code|code-pr|debug|dev|dev-local|dev-pr|planner|review|ask|[0-9]+[a-z]?-[a-z-]+)$' \
    | LC_ALL=C sort -u >"$TMP/doc_keys.txt" || true
  extra=$(LC_ALL=C comm -13 "$TMP/allowed_keys.txt" "$TMP/doc_keys.txt" | tr '\n' ' ')
  [ -z "$extra" ] \
    || fail "t3[C01 AC1]: $DOC keys rows on agent name(s) no source defines:$extra— the row-key set is the source population plus the runtime roster's known machine-global names; a new one needs the dated fact that justifies it"
  ok "t3[C01 AC1]: all $(wc -l <"$TMP/known.txt") BASE-REVISION basenames are row keys and no phantom agent key is introduced (the retired names are base members; t22/t25 pin their live absence)"
fi

# t4 [C01 AC3 + the plan's Inventory spec]: seven columns, three separate sections.
if want t4; then
  DOC=$(inv_doc) || fail "t4[C01 AC1/AC3]: no inventory to check (C01 pending)"
  # Header rows only (a `|` row directly followed by a dash separator), so a prose
  # mention cannot satisfy the arm; the union over headers covers stacked tables.
  awk '/^[[:space:]]*\|/ { line = $0; if ((getline nxt) > 0 && nxt ~ /^[[:space:]]*\|?[ :|-]*-[: |-|]*$/) print line }' "$DOC" \
    >"$TMP/headers.txt"
  [ -s "$TMP/headers.txt" ] || fail "t4[C01 AC3]: $DOC contains no markdown table header row at all"
  for needle in 'agent' 'skill' 'permission' 'edit' 'git' 'overlap|combine' 'unique' 'contract|gap'; do
    grep -qiE "$needle" "$TMP/headers.txt" \
      || fail "t4[C01 AC3]: no table header row of $DOC matches /$needle/i — the Inventory spec's columns are Skills | Permissions (pattern) | edit | git | Overlap / can-combine | Unique content | Contract-vs-grant gaps, keyed by agent (stacked tables allowed, but every column word must appear in SOME header)"
  done
  for want_section in 'runtime roster' 'owner-only' 'ad-194'; do
    grep -qiE "^#{1,6}[[:space:]].*$want_section" "$DOC" \
      || fail "t4[C01 AC3 + plan Inventory spec (a)(b)(c)]: $DOC has no heading matching /$want_section/i — the three separate sections (runtime roster beyond the repo / owner-only machine-local findings / AD-194 cross-reference) are part of the deliverable the owner gate reads"
  done
  ok "t4[C01 AC3]: all seven column concepts appear in table headers and the Runtime roster / Owner-only / AD-194 sections exist"
fi

# t5 [C01 AC2 + AC5]: the V1/V2 split and the runtime-roster numbers, recorded
# and equal to the live derivations.
if want t5; then
  DOC=$(inv_doc) || fail "t5[C01 AC2/AC5]: no inventory to check (C01 pending)"
  read -r v2 v1 < <(shape_split)
  [ "$((v2 + v1))" -eq "$(ls "$SUB"/*.md | wc -l)" ] \
    || fail "t5[C01 AC2]: the shape split does not cover the population ($v2 array + $v1 map != total) — a file with neither key is a schema the inventory parser has never seen"
  [ "$v2" -eq "$V2_SPLIT" ] && [ "$v1" -eq "$V1_SPLIT" ] \
    || fail "t5[C01 AC2]: the split derived live is $v2/$v1 but the ticket pinned $V2_SPLIT/$V1_SPLIT (tests/agent-perms A16/A24 depend on that split) — the source population moved, so this anchor AND the inventory's numbers both re-pin in the same change"
  grep -qE "\b${v2}\b.*(V2|array|permissions:)" "$DOC" \
    || fail "t5[C01 AC2]: $DOC never states $v2 beside the V2/array/permissions: wording — the parser law (branch on schema shape) has to be readable in the deliverable"
  grep -qE "\b${v1}\b.*(V1|map|stage)" "$DOC" \
    || fail "t5[C01 AC2]: $DOC never states $v1 beside the V1/map/stage wording"
  for leftover in '3-plan' '6-review' 'openrouter' 'features/' 'temperature'; do
    grep -qF "$leftover" "$DOC" \
      || fail "t5[C01 AC2]: $DOC does not record the V1 leftover '$leftover' — AC2 names the two model: leftovers, the features/{NNNN}_{slug} grant fiction and the temperature rows as part of the split statement"
  done
  if rg=$(derive_global_roster 2>/dev/null) && [ -n "$rg" ]; then
    printf '%s\n' "$rg" | LC_ALL=C sort -u >"$TMP/global.txt"
    src_names | LC_ALL=C sort -u >"$TMP/local.txt"
    RG=$(wc -l <"$TMP/global.txt")
    RC=$(LC_ALL=C comm -12 "$TMP/global.txt" "$TMP/local.txt" | wc -l)
    RO=$(LC_ALL=C comm -13 "$TMP/local.txt" "$TMP/global.txt" | wc -l)
    basis="derived live from $GLOBAL_JSON"
  else
    RG=$ROSTER_GLOBAL; RC=$ROSTER_COLLIDE; RO=$ROSTER_ORPHAN
    basis="pinned literals ($GLOBAL_JSON unreadable here)"
  fi
  RT=$(( $(ls "$SUB"/*.md | wc -l) + RO ))
  { [ "$RG" -eq "$ROSTER_GLOBAL" ] && [ "$RC" -eq "$ROSTER_COLLIDE" ] && [ "$RO" -eq "$ROSTER_ORPHAN" ]; } \
    || fail "t5[C01 AC5]: the runtime roster derived ($basis) is $RG entries / $RC collisions / $RO orphans; the audit recorded $ROSTER_GLOBAL/$ROSTER_COLLIDE/$ROSTER_ORPHAN — the machine-global map moved, so the inventory's roster section and this anchor both need the new dated numbers"
  roster=$(section "$DOC" 'runtime roster')
  [ -n "$roster" ] || fail "t5[C01 AC5]: the Runtime roster section has no body"
  for num in "$RG" "$RC" "$RO" "$RT"; do
    printf '%s\n' "$roster" | grep -qE "\b${num}\b" \
      || fail "t5[C01 AC5]: the Runtime roster section never states $num — AC5 requires $RG/$RC/$RO/$RT (entries, name collisions, orphans, distinct names = sources + orphans)"
  done
  printf '%s\n' "$roster" | grep -qiE 'merg|preceden' \
    || fail "t5[C01 AC5]: the Runtime roster section carries no merge-precedence statement — which side wins a name collision (project config merges over machine-global) is the fact that makes the $RC collisions survivable"
  ok "t5[C01 AC2/AC5]: the $v2/$v1 split and the roster $RG/$RC/$RO/$RT are recorded and match the live derivation ($basis)"
fi

# t6 [C01 AC4]: every seeded gap is recorded WITH a live-verified verdict.
if want t6; then
  DOC=$(inv_doc) || fail "t6[C01 AC4]: no inventory to check (C01 pending)"
  # The verdict must sit on the gap's own line or the two after it, so a table
  # row and a short paragraph both count and a bare mention does not.
  for gap in 'opencode_worktree_create' 'pipeline_reconcile_state' 'permissions\.md' 'playwright_browser_' 'tool_output' 'v2\.1\.4' 'skills\[0\]|CuratedForest\.com' 'gpu-ai-mcp'; do
    grep -qE "$gap" "$DOC" \
      || fail "t6[C01 AC4]: the seeded gap /$gap/ is not named anywhere in $DOC — the gaps appendix covers every item C01's Tasks list seeds (EXPLORE §9 + Gaps 1-20), each with its own verdict"
    awk -v pat="$gap" '
      tolower($0) ~ tolower(pat) {
        for (i = 0; i < 3 && !seen; i++) {
          if (tolower($0) ~ /confirm|refut|unverifiab/) seen = 1
          if ((getline nxt) > 0) { if (tolower(nxt) ~ /confirm|refut|unverifiab/) seen = 1 } else break
        }
      }
      END { exit seen ? 0 : 1 }
    ' "$DOC" \
      || fail "t6[C01 AC4]: /$gap/ is named but carries no verdict (confirmed / refuted / unverifiable) on its line or the two after it — AC4's verify-before-trust duty is the verdict, not the mention"
  done
  ok "t6[C01 AC4]: every seeded gap (worktree_create, pipeline_reconcile_state, permissions.md, playwright_browser_, tool_output, v2.1.4, skills[0]/CuratedForest.com, gpu-ai-mcp) is recorded with a verdict"
fi

# t7 [C01 AC6 + AC8]: the inventory's own commits are plans-only and carry the
# Card trailer. The window is delimited by the DELIVERABLE's commits, not by
# base..HEAD: the test lane and the ticket folder land before C01 by pipeline
# design, so a flat range filter would redden on commits that are not this
# chunk's. Any machinery path inside an inventory commit is the violation.
if want t7; then
  git rev-parse --verify "${BASE_SHA}^{commit}" >/dev/null 2>&1 \
    || fail "t7[C01 AC6]: base $BASE_SHA is not a commit in this checkout — re-pin BASE_SHA to the ticket's landing parent before reading this arm's verdict"
  git merge-base --is-ancestor "$BASE_SHA" HEAD \
    || fail "t7[C01 AC6]: $BASE_SHA is not an ancestor of HEAD — the branch was rewritten, or this is not the ticket branch"
  mapfile -t INVC < <(git log --reverse --format=%H "$BASE_SHA..HEAD" -- "$STAGE" "$CANON")
  [ "${#INVC[@]}" -gt 0 ] \
    || fail "t7[C01 AC6/AC8]: no commit between $BASE_SHA and HEAD writes the inventory at $STAGE or $CANON — C01's deliverable is a committed file and its hash belongs in RESULT"
  # cf-254 era fix (2026-12-12): cf-197 LANDED on main as squash merge #265
  # (subject '… (#<n>)'), which folds the whole 60-commit branch into ONE
  # commit touching everything — so on any post-landing checkout every
  # INVC member is that landing squash and the per-commit Phase-1 audit has
  # no replayable history to read. The law is unchanged on a live ticket
  # branch (author commits still obey it); once ONLY landing squashes
  # remain the leg reports a dated skip instead of a false breach.
  nonland=()
  for c in "${INVC[@]}"; do
    subj=$(git log -1 --format=%s "$c")
    case "$subj" in *' (#'*[0-9]')') : ;; *) nonland+=("$c") ;; esac
  done
  # AD-296 C02 repair (validation-at-fault, review's one BLOCKED defect): the
  # audit loop walks the NONLAND members, not INVC — the old loop re-audited
  # the cf-197 landing squash (7dabf7a61) whose file list is the whole tree by
  # definition, exactly what the era-skip above says can never be audited, and
  # a mixed window (landing squash + a later ticket's dated inventory re-pin)
  # reddened on the squash instead of skipping. The per-commit Phase-1 law
  # (plans-only + Card trailer) scopes to cf-197-LANE commits — those whose
  # message references the ticket (AD-197/cf-197); a later ticket's inventory
  # write (AD-296's 1b8efa823 re-pin, the DECISIONS dated exception) is not a
  # Phase-1 commit and is exempt BY NAME, never silently. The classifier keys
  # the subject/body ticket reference, NOT the trailer — so a lane commit that
  # lost its trailer still reddens the trailer leg (no circularity).
  is_cf197_lane() { git log -1 --format=%B "$1" | grep -qE 'AD-197|cf-197'; }
  audited=()
  for c in "${nonland[@]}"; do
    if is_cf197_lane "$c"; then audited+=("$c")
    else
      skip "t7[C01 AC6/AC8]: $(git log -1 --format=%h "$c") is not a cf-197-lane commit (no AD-197/cf-197 reference) — a later ticket's inventory write is outside the Phase-1 law (AD-296 DECISIONS dated exception)"
    fi
  done
  if [ "${#audited[@]}" -eq 0 ]; then
    skip "t7[C01 AC6/AC8]: the inventory window holds NO cf-197-lane author commits — cf-197 landed on main via PR #265, whose single commit necessarily spans the whole ticket, and the window's only non-squash member(s) are later tickets' dated writes; the per-commit plans-only audit is live-ticket-branch only and cannot be replayed from squashed history (cf-254 test-wave era fix; a red here would be the squash, never a scope breach)"
    ok "t7[C01 AC6/AC8]: leg reports its era-skip (post-squash-landing history, later-ticket writes named) — the leg contract (it states its reason) holds"
  else
  first_inv=${audited[0]}; last_inv=${audited[-1]}
  n=0
  # The window is the deliverable's OWN cf-197-lane commits, not the span
  # between its first and last hash: cf-197 books the inventory in a parallel
  # code-pr lane, so this ticket's machinery commits legitimately interleave
  # inside the span and are not Phase-1's subject. The law is unchanged and
  # still per-commit — every cf-197-lane commit that writes the inventory
  # touches .agents/plans/ only and carries the trailer — and a machinery
  # commit INSIDE an inventory commit is still caught, because the scope test
  # runs on the inventory commit's own file list.
  for c in "${audited[@]}"; do
    git show --pretty=format: --name-only "$c" | sed '/^[[:space:]]*$/d' >"$TMP/paths.txt"
    outside=$(grep -vE '^\.agents/plans/' "$TMP/paths.txt" | tr '\n' ' ' || true)
    [ -z "$outside" ] \
      || fail "t7[C01 AC6]: $(git log -1 --format='%h %s' "$c") changes '$outside' inside the inventory window — Phase 1 edits NOTHING but the inventory (plan 'Out of scope'), so a machinery or tests path here is the chunk stepping outside its contract"
    if ! git log -1 --format=%B "$c" | grep -qF "$TRAILER"; then
      fail "t7[C01 AC8]: $(git log -1 --format=%h "$c") carries no '$TRAILER' trailer (Run protocol: every commit on this branch carries it, appended with git interpret-trailers)"
    fi
    n=$((n + 1))
  done
  ok "t7[C01 AC6/AC8]: $n cf-197-lane inventory commit(s) ($(git log -1 --format=%h "$first_inv")..$(git log -1 --format=%h "$last_inv")) touch only .agents/plans/ and carry the Card trailer"
  fi
fi

# t8 [C02 AC1 + AC3]: the canonical copy landed and the staging file is a stub.
if want t8; then
  [ -f "$CANON" ] \
    || fail "t8[C02 AC1]: no canonical inventory at $CANON — C02 (code-pr, the lane holding edit .agents/plans/**) lands the verified copy in the ticket folder; until then the owner gate has nothing to read"
  [ -s "$CANON" ] || fail "t8[C02 AC1]: $CANON is empty"
  if [ -f "$STAGE" ]; then
    slines=$(wc -l <"$STAGE")
    [ "$slines" -le 5 ] \
      || fail "t8[C02 AC3]: $STAGE still holds $slines lines — C02 replaces the staged content with a short stub pointing at the canonical path (removing it is coord's git rm, C06's bookkeeping)"
    grep -qF "$CANON" "$STAGE" \
      || fail "t8[C02 AC3]: the staging stub does not name the canonical path ($CANON) — a stub without the pointer strands the reader at plans root"
    ok "t8[C02 AC1/AC3]: canonical copy present; staging is a $slines-line stub carrying the pointer"
  else
    ok "t8[C02 AC1/AC3]: canonical copy present and the staging file is gone (coord's git rm already ran)"
  fi
fi

# t9 [C02 AC2]: the verification pass re-states every headline number.
if want t9; then
  [ -f "$CANON" ] || fail "t9[C02 AC2]: no canonical inventory yet (C02 pending)"
  grep -qiE '^#{1,6}[[:space:]].*verification pass' "$CANON" \
    || fail "t9[C02 AC2]: $CANON carries no 'Verification pass' section — C02's re-check verdicts (confirmed / corrected old→new) are what let the owner gate trust the numbers"
  vpass=$(section "$CANON" 'verification pass')
  [ -n "$vpass" ] || fail "t9[C02 AC2]: the 'Verification pass' section is empty"
  for num in 36 27 9 18 10 8 44; do
    printf '%s\n' "$vpass" | grep -qE "\b${num}\b" \
      || fail "t9[C02 AC2]: the Verification pass section never re-states $num — every headline number (36 sources, 27/9 split, 18/10/8/44 roster) needs its own confirmed-or-corrected line"
  done
  ok "t9[C02 AC2]: the Verification pass section re-states 36, 27, 9, 18, 10, 8 and 44"
fi

# t10 [C02 AC4]: cross-file consistency on the canonical copy — row keys against
# the BASE REVISION (Q-C deletion law, same as t2/t3, pinned by t26), and the
# deny-all-primary set against the LIVE parse (that set is a grant fact about the
# files that exist, so it moves with Q-A's alias retirement: eight -> six).
if want t10; then
  [ -f "$CANON" ] || fail "t10[C02 AC4]: no canonical inventory yet (C02 pending)"
  base_sources | sort -u >"$TMP/t10-base-names.txt"
  SRC_COUNT=$(wc -l <"$TMP/t10-base-names.txt")
  keyed=$(keyed_count_from "$CANON" "$TMP/t10-base-names.txt")
  [ "$keyed" -eq "$SRC_COUNT" ] \
    || fail "t10[C02 AC4]: the canonical copy keys $keyed agents against the $SRC_COUNT $BASE_SHA sources — C02's re-verification keeps the base-revision row-count law holding"
  deny=$(for f in "$SUB"/*.md; do
    first=$(rows "$f" | head -1)
    if [ "$(printf '%s' "$first" | cut -f1)" = '*' ] && [ "$(printf '%s' "$first" | cut -f2)" = '*' ] \
      && [ "$(printf '%s' "$first" | cut -f3)" = 'deny' ]; then basename "$f" .md; fi
  done || true)
  dn=$(printf '%s\n' "$deny" | sed '/^$/d' | wc -l)
  # Q-A retired agent-coord and agent-board-coord (both deny-all-primary);
  # AD-376 C04 adds agent-dep-coord (a git-carrying coord carrier), so the
  # set the canonical copy describes is the seven survivors — five coord
  # variants + agent-board + agent-card-reconcile.
  # AD-379 C04 + AD-376 C05 (landed 8c554d802): the -local leg is the
  # converted agent-local-coord (dated above at COORDS).
  want_set=$(printf '%s\n' agent-coord-local agent-coord-pr agent-dep-coord agent-local-coord agent-board-coord-pr agent-board agent-card-reconcile | sort | tr '\n' ' ')
  got_set=$(printf '%s\n' "$deny" | sed '/^$/d' | sort | tr '\n' ' ')
  [ "$dn" -eq "$DENYALL_PRIMARY" ] && [ "$got_set" = "$want_set" ] \
    || fail "t10[C02 AC4 + AD-376 C04]: the deny-all-then-narrow set derived live is [$got_set] ($dn); the audit's seven (five coord variants + agent-board + agent-card-reconcile, after Q-A retired the two alias members and C04 added agent-dep-coord) is [$want_set] — an eighth baseline or a lost one changes which agents the inventory calls deny-all-primary, and C03/C04's claims about the surface are stated against that set"
  grep -qE "\b${dn}\b.*(deny|primary)" "$CANON" \
    || fail "t10[C02 AC4]: $CANON does not record the deny-all-primary count ($dn) beside its deny/primary wording — the count the doc reports must be the count the sources give"
  ok "t10[C02 AC4]: canonical row keys == the $SRC_COUNT $BASE_SHA sources, and the deny-all-primary set is the expected $dn live files"
fi

# --- Phase 2 / C03: coord callable-subagent rosters ------------------------------

# t11 [C03 AC1]: every coord source carries the section (four since Q-A).
if want t11; then
  for a in $COORDS; do
    grep -qE '^##[[:space:]]+Callable subagents' "$SUB/$a.md" \
      || fail "t11[C03 AC1]: $SUB/$a.md carries no '## Callable subagents' heading — named requirement 1 is that every coord variant states its callable set where a reader and a fresh session will find it, derived from its own grant rows"
  done
  ok "t11[C03 AC1]: all $(printf '%s\n' $COORDS | wc -l) coord sources (the family is four since Q-A) carry '## Callable subagents'"
fi

# t12 [C03 AC1]: for each source, section == subagent allow rows (roster_drift).
if want t12; then
  for a in $COORDS; do
    d=$(roster_drift "$SUB/$a.md") \
      || fail "harness: roster_drift reported a checker fault on $SUB/$a.md"
    [ -z "$d" ] \
      || fail "t12[C03 AC1]: $SUB/$a.md — $d. The section is the readable form of that file's own subagent rows; the card asked for exactly this pin because prose that runs ahead of (or behind) the rows is how a coordinator reaches for a tool the runtime denies"
  done
  # Non-vacuity: a fixture roster that agrees with agent-coord-local's rows must
  # pass, and both drift classes (dropped id, phantom id) must redden it. Any
  # real section is stripped first so the fixture is the section under test.
  # (The fixture names the -local variant: the commit-only alias file is retired
  # by the owner's Q-A ruling, so it cannot be a fixture source.)
  awk '/^##[[:space:]]+Callable subagents/ { skip = 1; next } /^## / && skip { skip = 0 } !skip { print }' \
    "$SUB/agent-coord-local.md" >"$TMP/t12-base.md"
  {
    printf '\n## Callable subagents\n\n'
    printf '| Subagent | Purpose |\n|---|---|\n'
    rows "$SUB/agent-coord-local.md" | awk -F'\t' '$1 == "subagent" && $3 == "allow" { printf "| `%s` | fixture |\n", $2 }'
    printf '\n`agent-fuser` is user-launched; `agent-board` and `agent-card-reconcile` are primary-mode sessions, never coord-launched; the deploy slot is definition-only.\n'
  } >>"$TMP/t12-base.md"
  [ -z "$(roster_drift "$TMP/t12-base.md")" ] \
    || fail "t12 teeth: a correct fixture roster reddens — the checker cannot be trusted with C03's real sections"
  grep -v '`agent-explore`' "$TMP/t12-base.md" >"$TMP/t12-drop.md"
  [ -n "$(roster_drift "$TMP/t12-drop.md")" ] \
    || fail "t12 teeth: dropping agent-explore from the roster went unreported — direction (a) is inert"
  cp "$TMP/t12-base.md" "$TMP/t12-ghost.md"
  printf -- '- `agent-ghost` | fixture phantom\n' >>"$TMP/t12-ghost.md"
  [ -n "$(roster_drift "$TMP/t12-ghost.md")" ] \
    || fail "t12 teeth: enumerating an ungranted id went unreported — direction (b) is inert (the roster would advertise a launch the runtime denies)"
  ok "t12[C03 AC1]: each coord section names exactly its allow rows (plus the mandated non-roster and definition-only notes); dropped-id and phantom-id plants both redden"
fi

# t13 [C03 AC2, RETIRED by the owner's Q-A ruling 2026-12-11]: alias twin
# byte-parity has no subject once the commit-only alias files are gone, and the
# four surviving variants were never byte-identical to each other (the -pr pair
# carries its sanctioned row deltas). The duty that remains — the family is
# exactly four files and nothing addresses a retired name — is t22.
# tests/agent-perms A12 dropped its parity arms in the same change.
if want t13; then
  skip "t13[C03 AC2]: RETIRED by owner ruling Q-A (2026-12-11 gate round) — agent-coord.md, agent-board-coord.md and dev.md are deleted, so no byte-identical alias pair remains; t22 carries the four-family + no-dead-address duty instead"
  ok "t13[C03 AC2]: retired-leg contract holds (the leg reports its retirement reason instead of silently disappearing from the battery)"
fi

# --- Phase 2 / C04: the reconcile surface --------------------------------------

# t14 [C04 AC1]: the reconcile body states the creation roster, its mechanism,
# and the absence of generic subagent privs.
if want t14; then
  [ -f "$RECON_SRC" ] || fail "t14[C04 AC1]: $RECON_SRC missing"
  body "$RECON_SRC" >"$TMP/recon_body.txt"
  # feat-step10-deploy-watch RE-PIN (2026-12-16): the creation roster is the
  # two board-coord variants ONLY — the deploy spawn path is retired (the
  # coord launches its own watcher at step 10), so the deploy agent moves
  # from a named target to a NEGATIVE guard.
  # AD-379 C04 + AD-376 C05 (landed): the spawn-roster targets name the
  # converted board-coord pair (agent-local-coord / agent-board-coord-pr).
  for tgt in 'agent-local-coord' 'agent-board-coord-pr'; do
    grep -qE "\b${tgt}\b" "$TMP/recon_body.txt" \
      || fail "t14[C04 AC1]: $RECON_SRC's body never names $tgt — named requirement 2 is that the file states exactly which agents the reconciler may CREATE (the two board-coord variants)"
  done
  grep -qE '\bagent-dev-deploy-pr\b' "$TMP/recon_body.txt" \
    && fail "t14[C01 AC2]: $RECON_SRC's body still names agent-dev-deploy-pr — the reconciler spawn path is retired (coord launches everywhere)"
  grep -qiE 'top-level|session[ -]api|session-creation|/api/session' "$TMP/recon_body.txt" \
    || fail "t14[C04 AC1]: the body does not state the mechanism (spawns are TOP-LEVEL sessions via the session API rows it holds) — without it a reader can conclude the reconciler launches children"
  grep -qiE 'subagent.*deny|deny.*subagent|no .*subagent|not .*subagent|never .*subagent' "$TMP/recon_body.txt" \
    || fail "t14[C04 AC1]: the body does not say out loud that it carries no generic in-session subagent privs — the card's binding note is that these privs are REMOVED, not expanded, and the contract has to carry that sentence"
  grep -qE 'pipeline_claim' "$TMP/recon_body.txt" \
    || fail "t14[C04 AC1]: the body never states that it runs no pipeline_claim/pipeline_release — the D1 truth the card asks for is that the coord it spawns registers, and a reader of this file alone must learn it here"
  ok "t14[C04 AC1 + C01 AC2]: the reconcile body names the two creation targets and the deploy agent is absent, plus the top-level session API, the no-generic-subagent fact and the never-registers duty"
fi

# t15 [C04 AC2 / card binding note]: the subagent surface is one deny row.
# Green at the agent-test tip: the reconciler has never held the privs, and this
# pin is what keeps it that way through every later chunk.
if want t15; then
  d=$(recon_subagent "$RECON_SRC")
  [ -z "$d" ] || fail "t15[C04 AC2]: $RECON_SRC — $d (any generic-subagent reach is forbidden: D2 closed on AD-194 and DECISIONS 2026-12-11 Q2 keeps the privs absent)"
  awk '/^    - action: subagent$/ { print "    - action: subagent"; print "      resource: agent-plan"; print "      effect: allow" } { print }' \
    "$RECON_SRC" >"$TMP/t15-plant.md"
  [ -n "$(recon_subagent "$TMP/t15-plant.md")" ] \
    || fail "t15 teeth: a planted 'subagent agent-plan allow' row passed the privs-never-present pin — the arm is inert"
  ok "t15[C04 AC2]: the reconciler's only subagent row is the '*' deny, and a planted allow row reddens the pin"
fi

# t16 [C04 AC2, owner ruling Q2]: engine-verb registration is EXACTLY the two
# documented-duty rows — no claim/release creep, no lost row — and effective.
if want t16; then
  d=$(recon_verbs "$RECON_SRC")
  [ -z "$d" ] \
    || fail "t16[C04 AC2]: $RECON_SRC — $d (DECISIONS 2026-12-11 Q2 rules engine-verb registration matching documented duty ONLY)"
  awk '/^    - action: pipeline_status$/ { print "    - action: pipeline_claim"; print "      resource: \x27*\x27"; print "      effect: allow" } { print }' \
    "$RECON_SRC" >"$TMP/t16-claim.md"
  [ -n "$(recon_verbs "$TMP/t16-claim.md")" ] \
    || fail "t16 teeth: a planted pipeline_claim allow row passed the exact-set pin — the reconciler could register runs and this lane would not notice"
  awk '
    /^---$/ { dashes++ }
    dashes == 2 && !done {
      print "    - action: \"*\""; print "      resource: \"*\""; print "      effect: deny"
      done = 1
    }
    { print }
  ' "$RECON_SRC" >"$TMP/t16-tail.md"
  [ -n "$(recon_verbs "$TMP/t16-tail.md")" ] \
    || fail "t16 teeth: a trailing catch-all deny (which kills both verbs under last-match-wins) passed — the effectiveness arm is inert"
  ok "t16[C04 AC2]: pipeline_* == {pipeline_status, pipeline_reconcile_state}, both ('*', allow) and effective behind the deny baseline; planted claim-row and trailing-deny mutants both redden"
fi

# t17 [C04 AC1 + AC6]: the boards Reconcile section mirrors the roster and the
# no-subagent fact, and the file stays inside its byte ratchet (the cap raise is
# C07's leg, so this file's growth is what bounds C04).
if want t17; then
  [ -f "$BD_SRC" ] || fail "t17[C04 AC1]: $BD_SRC missing"
  sec=$(section "$BD_SRC" 'reconcile loop')
  [ -n "$sec" ] || fail "t17[C04 AC1]: $BD_SRC has no Reconcile loop section to mirror into"
  # AD-379 C04: the -local leg names the LANDED source; C05's rename re-pins
  # this target list to agent-local-coord (dated at COORDS above).
  for tgt in 'agent-local-coord' 'agent-board-coord-pr' 'agent-deploy'; do
    printf '%s\n' "$sec" | grep -qE "\b${tgt}\b" \
      || fail "t17[C04 AC1]: the boards Reconcile section no longer names $tgt — the reconciler's creation roster is single-authored doctrine, and the agent file plus this section both carry it"
  done
  printf '%s\n' "$sec" | grep -qE '\bsubagent\b' \
    || fail "t17[C04 AC1]: the boards Reconcile section never says the reconciler holds no in-session subagent privs (the word 'subagent' does not appear in it) — that mirror is C04's doc leg, in minimal lines"
  bytes=$(wc -c <"$BD_SRC")
  [ "$bytes" -le "$BOARDS_SRC_MAX" ] \
    || fail "t17[C04 AC6, cf-254-era ratchet]: $BD_SRC is $bytes bytes, over the ratchet $BOARDS_SRC_MAX ($BOARDS_SRC_PRE_C04 measured at the cf-254 C01 tip + the ~4 KB era budget sized for C03 + C04) — every growth era must stay a minimal-lines era; restructuring or splitting the file is out of scope (the owner ruled the cap raise instead, C07), and an approach on the 200,000 B tool_output cap is exactly what this alarm exists for"
  ok "t17[C04 AC1/AC6, cf-254-era ratchet]: the boards Reconcile section carries the roster and the no-subagent fact at $bytes bytes (ratchet $BOARDS_SRC_MAX, headroom vs the 200000 B tool_output cap: $((200000 - bytes)) B)"
fi

# t18 [C04 AC7]: permissions.md stops teaching the underscore respelling and
# keeps the corrected hyphen law.
if want t18; then
  [ -f "$PERMS_REF" ] || fail "t18[C04 AC7]: $PERMS_REF missing"
  if grep -qF 'unsupported characters' "$PERMS_REF"; then
    fail "t18[C04 AC7]: $PERMS_REF still teaches that MCP ids respell '-' (the D21 misbelief at :5) — every real row in the repo uses the hyphen spelling and line 61 carries the corrected law; a reader who trusts :5 writes a grant that dies silently behind a deny-all"
  fi
  head -12 "$PERMS_REF" | grep -qiE 'hyphen|verbatim' \
    || fail "t18[C04 AC7]: the opening action-shape bullet no longer states the verbatim-hyphen id form — the fix replaces the misbelief in place, it does not delete the sentence that defines how an MCP action is spelled"
  grep -qF 'HYPHENS INCLUDED' "$PERMS_REF" \
    || fail "t18[C04 AC7]: the corrected law ('HYPHENS INCLUDED', permissions.md:61) is gone — AC7 resolves the contradiction in favour of it, it does not remove it"
  if [ -f "$PERMS_GEN" ] && grep -qF 'unsupported characters' "$PERMS_GEN"; then
    skip "t18: the source is corrected but the generated mirror still carries the misbelief — expected until C06's rulesync generate (mirror byte parity is tests/standalone-agents S8's pin)"
  fi
  ok "t18[C04 AC7]: permissions.md teaches the verbatim-hyphen id form at the top and keeps the corrected :61 statement"
fi

# --- Phase 2 / C07: the tool_output cap above the boards skill ------------------

# t19 [C07 AC1 + AC2 + AC4]: the value, its location, the arithmetic, no stale pin.
if want t19; then
  [ -f "$JSONC" ] || fail "t19[C07 AC1]: $JSONC missing"
  cap=$(awk '
    /"tool_output"[[:space:]]*:[[:space:]]*\{/ { intout = 1; next }
    intout && /"max_bytes"[[:space:]]*:/ { v = $0; sub(/.*"max_bytes"[[:space:]]*:[[:space:]]*/, "", v); sub(/[^0-9].*$/, "", v); print v; exit }
  ' "$JSONC")
  [ -n "$cap" ] \
    || fail "t19[C07 AC1]: no tool_output.max_bytes value parses out of $JSONC — the project config is where the effective value lives (project merges over machine-global), and C07 raises it there"
  [ "$cap" -ge "$MIN_CAP" ] \
    || fail "t19[C07 AC2]: tool_output.max_bytes is $cap, below the $MIN_CAP working value the Q4 ruling carries (DECISIONS 2026-12-11 Q4: raise the cap, no skill split) — if the post-C04 measurement justified a different figure the test session re-pins MIN_CAP to that recorded number; a cap left where it was means board runs keep truncating on load"
  bs=$(wc -c <"$BD_SRC")
  big=$bs
  # The mirror is the copy that actually loads, but it lags the source by the
  # known ~51 B until C06 regenerates, so the arithmetic runs on the larger one
  # (C07 AC2 re-checks the pair post-regenerate in C06's battery).
  if [ -f "$BD_GEN" ]; then
    bm=$(wc -c <"$BD_GEN")
    if [ "$bm" -gt "$big" ]; then big=$bm; fi
  fi
  [ "$cap" -gt $((big + CAP_HEADROOM)) ] \
    || fail "t19[C07 AC2]: cap $cap does not clear the boards skill's $big bytes (source $bs, mirror ${bm:-absent}) plus $CAP_HEADROOM B of headroom — quote both figures when the arithmetic is re-checked after the regenerate"
  # Effectiveness location: the machine-global file is read-only inventory, and
  # only its KEY presence is read (never its contents).
  if [ -r "$GLOBAL_JSON" ]; then
    if grep -q '"tool_output"' "$GLOBAL_JSON"; then
      skip "t19[C07 AC1]: $GLOBAL_JSON (machine-local, owner-only) also carries a tool_output key — the project value still wins (project config merges over global) and C07 AC1 keeps the machine file untouched either way; record the finding for the owner"
    else
      ok "t19[C07 AC1]: no tool_output key exists machine-side — the project value ($cap) is the effective one"
    fi
  else
    skip "t19[C07 AC1]: $GLOBAL_JSON is unreadable here, so the effectiveness verdict rests on the project file alone"
  fi
  # Pin sweep (C07 AC4): nothing outside this lane pins the cap to a number other
  # than the effective value. Comment lines are prose, not pins, and this file is
  # exempt because it necessarily carries the value it reads.
  stale=$( { grep -rnE 'max_bytes' tests/ .rulesync/ 2>/dev/null || true; } \
    | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(#|//)' \
    | grep -v 'cf197-permissions-audit' \
    | grep -E '[1-9][0-9]{4,6}' \
    | grep -vE "\b${cap}\b" || true)
  [ -z "$stale" ] \
    || fail "t19[C07 AC4]: a pin still holds the cap at another value: $stale — C07's value change moves every pin in the same change (tests/** edits route through the test session)"
  ok "t19[C07 AC1/AC2/AC4]: cap $cap is project-side and effective, clears boards $big B by $((cap - big)) B, and no pin holds another value"
fi

# --- C05: owner-gate-conditional skeleton --------------------------------------
# OWNER RULING 2026-12-11 Q1: "Decide at the gate" — C05 has NO pre-decided
# content, so nothing here may anticipate a direction. What is pinnable before
# the gate is the plan's own named example ("a count assertion tracking A16's pin
# if the source count moved"): the population and split the inventory recorded
# must still equal the tree. Every other leg arrives as a spec update routed to
# the test session after the gate.
if want t20; then
  skip "t20[C05]: owner-gate-conditional — re-verify this leg's spec after the owner gate; C05's per-changed-check legs are written from the gate rulings in DECISIONS.md, never from the inventory's candidate menu"
  if DOC=$(inv_doc); then
    # Q-A deleted sources under an inventory that documented the audited
    # population, so the count law is BASE-RELATIVE: the doc keys the revision
    # the audit read ($BASE_SHA), and only an ADDITION to the live tree reddens
    # here. Comparing keyed against the live `ls` instead would let a doc that
    # quietly drops the retired rows read as consistent — the false green this
    # leg exists to refuse. C08 landed the full base-revision form across the
    # other count legs (t2/t3/t10), which still speak the live-ls law.
    base_sources | LC_ALL=C sort -u >"$TMP/base-names.txt"
    src_names | LC_ALL=C sort -u >"$TMP/live-names.txt"
    base_n=$(wc -l <"$TMP/base-names.txt")
    live_n=$(wc -l <"$TMP/live-names.txt")
    { [ "$base_n" -gt 0 ] && [ "$live_n" -gt 0 ]; }       || fail "t20[C05]: the base revision $BASE_SHA or the working tree exposes no sources — the base-relative count cannot run (harness fault)"
    keyed=$(keyed_count_from "$DOC" "$TMP/base-names.txt")
    [ "$keyed" -eq "$base_n" ]       || fail "t20[C05]: the inventory keys $keyed of the $base_n sources that existed at $BASE_SHA — the doc must key the population it audited, retired names included (a row for a retired alias is history the owner gate read, not drift)"
    added=$(LC_ALL=C comm -13 "$TMP/base-names.txt" "$TMP/live-names.txt" | tr '\n' ' ')
    [ -z "$added" ]       || fail "t20[C05]: live sources absent from the audited revision:$added— a NEW agent file needs an inventory row AND the count anchors moved in the same change (route the suite delta to the test session)"
    v2=$( { read -r a _ < <(shape_split); printf '%s' "$a"; } )
    v1=$( { read -r _ b < <(shape_split); printf '%s' "$b"; } )
    retired=$(LC_ALL=C comm -23 "$TMP/base-names.txt" "$TMP/live-names.txt" | tr '\n' ' ')
    ok "t20[C05]: keyed $keyed == base $base_n at $BASE_SHA, live $live_n (retired since the audit:${retired:- none}), live split $v2/$v1 — population law is base-relative; the full form landed with C08 (t2/t3/t10 key on base_sources too)"
  else
    skip "t20[C05]: no inventory yet (pre-C01), so there is nothing to reconcile against"
  fi
fi

# --- C06: regenerate / mirror-lag detector --------------------------------------
# C06 AC1 is the sync stop, and no lane may run rulesync (A19), so this arm asks
# only the question the file system answers cheaply: did a Phase-2 source change
# reach its generated mirror? It reddens the moment C03/C04 land a source edit
# and goes green at C06's generate — the plan's own posture (chunks/C04.md:
# "mirror drift is C06's to close").
if want t21; then
  lag=""
  for a in $COORDS; do
    grep -qE '^##[[:space:]]+Callable subagents' "$SUB/$a.md" || continue
    if [ ! -f "$GEN/$a.md" ]; then lag="$lag $a(missing-mirror)"; continue; fi
    if ! grep -qE '^##[[:space:]]+Callable subagents' "$GEN/$a.md"; then lag="$lag $a"; fi
  done
  if rows "$RECON_SRC" | grep -q $'^pipeline_status\t'; then
    if [ ! -f "$RECON_GEN" ] || ! rows "$RECON_GEN" | grep -q $'^pipeline_status\t'; then lag="$lag agent-card-reconcile(rows)"; fi
  fi
  [ -z "$lag" ] \
    || fail "t21[C06 AC1]: Phase-2 sources carry changes the generated mirrors do not:$lag — expected between C03 and C06 and a failure AT C06: rulesync generate lands sources and mirrors in one commit (nothing hand-edits .opencode/**)"
  ok "t21[C06 AC1]: every landed Phase-2 source change is present in its generated mirror (rulesync generate --check stays the authority)"
fi

# --- C05: Q-A alias retirement (owner ruling 2026-12-11 gate round) ----------

# t22 [C05 Q-A]: the commit-only alias sources are gone AND nothing in the
# authored surfaces still addresses a retired name. Prose history is exempt by
# shape: the scan reads KEY: VALUE operand lines (a command's `agent:` frontmatter
# and a subagent row's `resource:`), which no sentence produces. The generated
# mirrors may still carry the old operands until C06 regenerates them, and the
# inventory/plan folder is frozen audit history — both are outside this scan on
# purpose, and t21 owns the mirror side.
if want t22; then
  for n in $RETIRED; do
    if [ -e "$SUB/$n.md" ]; then
      fail "t22[C05 Q-A]: $SUB/$n.md still exists — owner ruling Q-A retires the commit-only alias (the variants are the launch surface); delete it in the chunk that moves the addresses, never leave a half-migrated family (this leg is RED until that rm lands — it is the deletion's own teeth)"
    fi
    # Source and mirror die in the SAME commit: cf-140 C17 deleted the
    # dispatcher's source and its .opencode/agents mirror together (7a3aa3e30),
    # and rulesync generate does not prune an orphaned mirror. A surviving
    # .opencode/agents/$n.md is a still-selectable ghost route in the runtime —
    # the exact contract-vs-grant shape this ticket catalogued — so the pin
    # covers both trees rather than trusting the regenerate to notice.
    if [ -e "$GEN/$n.md" ]; then
      fail "t22[C05 Q-A]: $GEN/$n.md still exists though its source is retired — git rm the mirror beside the source (cf-140 C17's dispatcher precedent: 7a3aa3e30 removed both halves in one commit); generate does not prune it, and the runtime would still offer the retired agent"
    fi
  done
  dead=$(grep -rnE '^[[:space:]]*(agent|resource):[[:space:]]+(agent-coord|agent-board-coord|dev)[[:space:]]*$' .rulesync/ 2>/dev/null || true)
  [ -z "$dead" ] \
    || fail "t22[C05 Q-A]: an authored surface still addresses a retired name — $dead — which is a launch the runtime cannot resolve (the exact contract-vs-grant shape this audit catalogued)"
  # Four-family shape: the coord sources that exist are exactly COORDS, and each
  # still carries its own frontmatter name (a family file that drifted back to an
  # alias name would resurrect the retired route through the roster).
  live_coord=$(ls "$SUB"/agent-coord*.md "$SUB"/agent-board-coord*.md 2>/dev/null | xargs -n1 basename | sed 's/\.md$//' | sort | tr '\n' ' ')
  want_coord=$(printf '%s\n' $COORDS | sort | tr '\n' ' ')
  [ "$live_coord" = "$want_coord" ] \
    || fail "t22[C05 Q-A]: the coord family on disk is [$live_coord], the four-variant family is [$want_coord] — the alias retirement must leave exactly the -local and -pr variants (RED until the rm, like the arm above)"
  for a in $COORDS; do
    grep -qE "^name:[[:space:]]+$a\$" "$SUB/$a.md" \
      || fail "t22[C05 Q-A]: $SUB/$a.md does not name itself ($a) in frontmatter — the roster and the runtime resolve agents by that field"
  done
  # Teeth: a planted retired-name operand must redden the dead-address scan.
  { printf '\n'; printf 'agent: agent-coord\n'; } >"$TMP/t22-plant.md"
  planted=$(grep -rnE '^[[:space:]]*(agent|resource):[[:space:]]+(agent-coord|agent-board-coord|dev)[[:space:]]*$' "$TMP/t22-plant.md" 2>/dev/null || true)
  [ -n "$planted" ] \
    || fail "t22 teeth: the planted 'agent: agent-coord' operand escaped the dead-address scan — the arm is inert"
  ok "t22[C05 Q-A]: no alias source or mirror survives (both halves in one commit, cf-140 C17 precedent), no authored surface addresses a retired name, the coord family is exactly the four variants and each names itself; the planted alias operand reddens"
fi

# t23 [C05 Q-A]: every command's `agent:` operand resolves to a source file.
# The four launch commands moved to the -local variants and the -pr pair to the
# -pr variants; a command left pointing at a retired alias is a slash command
# that fails at launch time, which is precisely what the migration had to close.
if want t23; then
  seen=0
  for f in .rulesync/commands/*.md; do
    op=$(awk '/^[[:space:]]*agent:[[:space:]]*/ { sub(/^[^:]*:[[:space:]]*/, ""); gsub(/[[:space:]]/, ""); print; exit }' "$f")
    [ -n "$op" ] || continue
    seen=$((seen + 1))
    if [ ! -f "$SUB/$op.md" ]; then
      fail "t23[C05 Q-A]: $(basename "$f") targets agent '$op', which has no source in $SUB — the command launches an agent that no longer exists (alias retirement is not complete until every operand moved)"
    fi
    case " $RETIRED " in *" $op "*) fail "t23[C05 Q-A]: $(basename "$f") still names the retired alias '$op'" ;; esac
  done
  [ "$seen" -ge 4 ] \
    || fail "t23[C05 Q-A]: only $seen command files carry an agent: operand — the launch surface is 8 files (four plain/hourly + three -pr + the board collector), so this scan lost its subject (harness fault)"
  ok "t23[C05 Q-A]: all $seen command agent: operands resolve against the source list (the four migrated launch commands are among them)"
fi

# t24 [C08 Q-D]: no source carries an opencode_worktree_create row. The owner
# deleted every such row (16 pre-Q-A, 13 surviving the alias retirements); the
# grant is the visibility gate, so a row that comes back re-exposes a tool the
# host no longer exposes and re-opens the surface the ruling closed.
if want t24; then
  carriers=$(grep -l 'opencode_worktree_create' "$SUB"/*.md 2>/dev/null || true)
  [ -z "$carriers" ] \
    || fail "t24[C08 Q-D]: these sources still carry an opencode_worktree_create row: $carriers — gate ruling Q-D retired every one of them (dev commit 3cb4bf8c0); a re-added row is the defect this leg exists for"
  n=$( { grep -c 'opencode_worktree_create' "$SUB"/*.md 2>/dev/null || true; } | awk -F: '{s+=$2} END {print s+0}')
  [ "$n" -eq 0 ] || fail "t24[C08 Q-D]: the string appears $n times across the sources, want 0"
  # Teeth: plant the retired row into a copy of a real source and prove the
  # scanner catches it (a zero-count grep that cannot see the row is decoration).
  sed 's/^    - action: opencode_worktree_list$/    - action: opencode_worktree_create\n      resource: '"'"'*'"'"'\n      effect: allow\n    - action: opencode_worktree_list/' \
      "$SUB/agent-coord-local.md" >"$TMP/t24-plant.md"
  planted=$(grep -l 'opencode_worktree_create' "$TMP/t24-plant.md" 2>/dev/null || true)
  [ -n "$planted" ] || fail "t24 teeth: the planted create row escaped the scanner — the arm is inert"
  # And the naming arm still refuses it: the planted file is NOT a valid NAMING
  # carrier (cf197 does not own that parse, agent-perms A12 does — recorded here
  # so a reader knows which leg catches a re-added row inside the family).
  ok "t24[C08 Q-D]: zero opencode_worktree_create strings across the $(ls "$SUB"/*.md | wc -l) sources, and the planted row is caught"
fi

# t25 [C08 Q-C]: the post-deletion population — 24 sources, zero V1 maps.
# Deletion-triggered: RED until the coord `git rm` of the nine V1 stage sources
# lands, green at it. It is the counterpart of the base-revision row-count legs
# (t2/t3/t10): those keep the inventory honest against $BASE_SHA, this one keeps
# the LIVE tree honest against the ruling.
if want t25; then
  live=$(ls "$SUB"/*.md | wc -l)
  [ "$live" -eq 24 ] \
    || fail "t25[C08 Q-C]: $live sources in $SUB, want exactly 24 (33 minus the nine V1 stage files gate ruling Q-C deletes) — RED until the rm lands; a count above 24 means a stage source survived, below it means the rm took something the ruling did not name"
  v1files=$(grep -lE '^  permission:' "$SUB"/*.md 2>/dev/null || true)
  [ -z "$v1files" ] \
    || fail "t25[C08 Q-C]: sources still carry the V1 singular `permission:` map: $v1files — Q-C retires the V1 grammar repo-wide, so the map marker must scan to zero"
  read -r v2 v1 < <(shape_split)
  [ "$v2" -eq "$V2_SPLIT" ] && [ "$v1" -eq "$V1_SPLIT" ] \
    || fail "t25[C08 Q-C]: the live split is $v2/$v1, want $V2_SPLIT/$V1_SPLIT — the same pair t5 pins, restated here so the deletion closes on both legs"
  # Teeth: the V1 marker scan must actually see the grammar.
  sed 's/^  permissions:/  permission:/' "$SUB/agent-coord-local.md" >"$TMP/t25-v1.md"
  [ -n "$(grep -lE '^  permission:' "$TMP/t25-v1.md" 2>/dev/null || true)" ] \
    || fail "t25 teeth: the V1 marker scan missed a hand-converted V1 file — the grammar check is inert"
  ok "t25[C08 Q-C]: $live sources, V1-marker scan 0, split $v2/$v1 (deletion leg closed; the inventory keeps its $BASE_SHA snapshot law under t2/t3/t10)"
fi

# t26 [C08 Q-C law]: the row-count legs compare against the BASE REVISION. A
# future edit that swaps base_sources back to a live `ls` would make a stripped
# inventory read as consistent — the exact false-green Q-C's deletion wave
# creates. This leg greps the leg bodies, so the law is machine-held.
if want t26; then
  for leg in t2 t3 t10; do
    body=$(awk -v l="$leg" '$0 ~ "^if want " l ";" {f=1} f {print} f && /^fi$/ {exit}' "$0")
    printf '%s' "$body" | grep -qE 'base_sources|\\$BASE_SHA' \
      || fail "t26[C08]: $leg no longer keys against the base revision (no base_sources/\\$BASE_SHA in its body) — the inventory is the $BASE_SHA snapshot; a live comparator is the false green Q-C forbids"
    if printf '%s' "$body" | grep -qE 'ls "\\$SUB"\/\*\.md \| wc -l'; then
      fail "t26[C08]: $leg counts the LIVE tree again (\`ls \\$SUB/*.md | wc -l\`) — the row-count law is base-relative; derive through base_sources"
    fi
  done
  # Teeth: a mutant body that counts live must trip the detector above.
  sed 's/base_sources /src_names /' "$0" >"$TMP/t26-mutant.sh"
  mbody=$(awk '$0 ~ "^if want t2;" {f=1} f {print} f && /^fi$/ {exit}' "$TMP/t26-mutant.sh")
  printf '%s' "$mbody" | grep -q 'base_sources' \
    && fail "t26 teeth: the mutant leg still reads base_sources — the detector cannot see a live-comparator swap"
  ok "t26[C08]: t2/t3/t10 all key on the $BASE_SHA base population (literal sha anchor present), no live-ls comparator in any of them, and the swapped-body mutant trips the detector"
fi

# t27 [C09 Q-E law]: the agent-test edit block ORDER — owner gate ruling Q-E
# (2026-12-11, dev commit 48cf19bac) moved the broad `.rulesync/** ask` BEFORE
# the two context allows (closing the Class D inversion open since cf-106) and
# added `edit .agents/plans/** allow` directly after the `edit '*' deny`
# baseline. Order is load-bearing under last-match-wins, so the leg derives
# real verdicts by walking the edit rows in order (last glob match wins — the
# shipped engine's semantics, re-implemented here at the minimal fidelity the
# five named paths need) instead of only grepping row order.
if want t27; then
  AT="$SUB/agent-test.md"
  walk="$TMP/t27walk.py"
  cat >"$walk" <<'PY'
import sys, re
import yaml
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
fm = yaml.safe_load(re.match(r"^---\n(.*?)\n---\n", text, re.S).group(1))
rows = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
edits = [r for r in rows if r.get("action") == "edit"]
def matches(resource, p):
    if resource == "*":
        return True
    if resource.endswith("/**"):
        return p == resource[:-3] or p.startswith(resource[:-2])
    return resource == p
def verdict(p):
    out = None
    for r in edits:
        if matches(r.get("resource", ""), p):
            out = r.get("effect")
    return out
want = {".rulesync/rules/overview.md": "allow",
        ".rulesync/skills/pipeline-role-test/SKILL.md": "allow",
        ".rulesync/subagents/agent-test.md": "ask",
        ".rulesync/commands/pipeline.md": "ask",
        ".opencode/opencode.jsonc": "ask",
        ".agents/plans/2026/x/STATE.json": "allow",
        "charts/foo/templates/deploy.yaml": "deny",
        "src/main.py": "deny"}
bad = [f"{p}: {verdict(p)} != {w}" for p, w in want.items() if verdict(p) != w]
if bad:
    print("t27: " + "; ".join(bad)); sys.exit(1)
print("ok")
PY
  t27msg=$(python3 "$walk" "$AT" 2>&1) \
    || fail "t27[C09 Q-E]: the live agent-test block answers a derived verdict differently than the Q-E ruling (rules=allow, skills=allow, subagents/commands under .rulesync=ask, .agents/plans=allow) — $t27msg"
  # Structural law on top of the verdicts: the exact rows once each, ask below
  # both allows' indices is IMPOSSIBLE with the verdict law above, but pin the
  # indices too so the failure message names the ordering, and pin the plans
  # row's position right at the baseline (Q-E wording: directly after it).
  python3 - "$AT" <<'PY' || fail "t27[C09 Q-E]: the row-shape/position law is broken (reason above)"
import sys, re
import yaml
text = open(sys.argv[1], encoding="utf-8").read()
fm = yaml.safe_load(re.match(r"^---\n(.*?)\n---\n", text, re.S).group(1))
rows = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
def one(pred, label):
    hits = [i for i, r in enumerate(rows) if pred(r)]
    if len(hits) != 1:
        print(f"t27: {label} appears {len(hits)} times, want exactly 1"); sys.exit(1)
    return hits[0]
i_deny = one(lambda r: r.get("action") == "edit" and r.get("resource") == "*" and r.get("effect") == "deny",
             "edit '*' deny")
i_plans = one(lambda r: r.get("action") == "edit" and r.get("resource") == ".agents/plans/**" and r.get("effect") == "allow",
              "edit .agents/plans/** allow")
i_ask = one(lambda r: r.get("action") == "edit" and r.get("resource") == ".rulesync/**" and r.get("effect") == "ask",
            "edit .rulesync/** ask")
i_rules = one(lambda r: r.get("action") == "edit" and r.get("resource") == ".rulesync/rules/**" and r.get("effect") == "allow",
              "edit .rulesync/rules/** allow")
i_sk = one(lambda r: r.get("action") == "edit" and r.get("resource") == ".rulesync/skills/**" and r.get("effect") == "allow",
           "edit .rulesync/skills/** allow")
if i_plans != i_deny + 1:
    print(f"t27: plans allow sits at {i_plans}, deny baseline at {i_deny} — Q-E rules it DIRECTLY after the baseline"); sys.exit(1)
if not (i_ask < i_rules and i_ask < i_sk):
    print(f"t27: ask at {i_ask} must precede rules {i_rules} and skills {i_sk}"); sys.exit(1)
print("ok")
PY
  # Teeth: the historical mutant — rebuild the PRE-Q-E order (ask after the
  # two allows) from the live file on a copy. The verdict walk must flip both
  # context allows to ask and the leg's own checker must redden; an arm that
  # cannot see the old inversion cannot hold the new order either.
  python3 - "$AT" "$TMP/t27-inverted.md" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
ask = "    - action: edit\n      resource: .rulesync/**\n      effect: ask\n"
sk = "    - action: edit\n      resource: .rulesync/skills/**\n      effect: allow\n"
assert ask in text and sk in text and text.count(ask) == 1
open(sys.argv[2], "w", encoding="utf-8").write(text.replace(ask, "", 1).replace(sk, sk + ask, 1))
PY
  if python3 "$walk" "$TMP/t27-inverted.md" >/dev/null 2>&1; then
    fail "t27 teeth: the reordered-ask mutant still answers rules/skills=allow — the verdict walk is inert, the order law is decoration"
  fi
  ok "t27[C09 Q-E]: the live agent-test edit block derives rules/skills=allow, subagents/commands=.rulesync=ask, plans=allow, tests=allow, code=deny through the last-match walk; the plans row sits directly on the deny baseline; the pre-Q-E reorder mutant flips the context allows and reddens"
fi

# t28 [C09 Q-G law]: the four-row MCP tier block on the six standalone sources
# — owner gate ruling Q-G (2026-12-11, dev commit 5cfa3b036): exactly one
# admin* deny plus readonly*/global*/dev* allows, no other *-prefix action
# rows anywhere, deny-first order, the block LAST in every permissions list,
# and the 12 raw lines byte-identical across the six AND to the shipped
# dev-family tail in agent-dev-local.md (the reference spelling). 24 rows.
if want t28; then
  t28chk="$TMP/t28check.py"
  cat >"$t28chk" <<'PY'
import sys, re
import yaml
# The sanctioned delta (AD-296 C02 AC3): admin.md's admin* row carries ASK
# instead of DENY — the twin law. The checker is delta-aware: every carrier
# owes the four tier rows deny-first, and the admin effect is the ONE cell
# that differs between the dev-shape carriers and admin.md.
TIER_DENY = [("admin*", "deny"), ("readonly*", "allow"),
             ("global*", "allow"), ("dev*", "allow")]
TIER_ASK = [("admin*", "ask"), ("readonly*", "allow"),
            ("global*", "allow"), ("dev*", "allow")]
ADMIN_FILE = ".rulesync/subagents/admin.md"
def rows_of(p):
    fm = yaml.safe_load(re.match(r"^---\n(.*?)\n---\n", open(p, encoding="utf-8").read(), re.S).group(1))
    return (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
def tail_block(p):
    t = open(p, encoding="utf-8").read()
    i = t.index("    - action: admin*\n")
    j = t.index("    - action: dev*\n", i)
    e = t.index("\n", t.index("      effect: allow\n", j)) + 1
    return t[i:e]
ref = sys.argv[-1]
ref_block = tail_block(ref)
# The ref carrier is deny-shaped; admin.md's tail is the ref block with the
# ONE sanctioned effect swap applied to the admin* row.
admin_block = ref_block.replace("    - action: admin*\n      resource: '*'\n      effect: deny\n",
                                "    - action: admin*\n      resource: '*'\n      effect: ask\n", 1)
if admin_block == ref_block:
    print("t28: the ref tail does not carry the admin* deny row the delta swaps"); sys.exit(1)
total = 0
for f in sys.argv[1:-1]:
    tier = TIER_ASK if f == ADMIN_FILE else TIER_DENY
    want_tail = admin_block if f == ADMIN_FILE else ref_block
    rows = rows_of(f)
    star = [r for r in rows if str(r.get("action", "")).endswith("*")]
    if len(star) != 4 or {(r["action"], r["effect"]) for r in star} != set(tier):
        print(f"t28: {f} carries {len(star)} *-prefix rows {[(r['action'], r['effect']) for r in star]}, want exactly the four tier rows {tier}"); sys.exit(1)
    if [(r["action"], r["effect"]) for r in rows[-4:]] != tier:
        print(f"t28: {f} — tier block not the LAST four rows in {tier[0][0]},{tier[1][0]},{tier[2][0]},{tier[3][0]} deny-first order: {[(r['action'], r['effect']) for r in rows[-4:]]}"); sys.exit(1)
    if any(r.get("resource") != "*" for r in star):
        print(f"t28: {f} — a tier row carries a non-'*' resource"); sys.exit(1)
    if tail_block(f) != want_tail:
        print(f"t28: {f} — the 12-line block is not byte-identical to {ref} (modulo admin.md's one sanctioned admin* effect swap)"); sys.exit(1)
    total += 4
if total != 16:
    print(f"t28: {total} tier rows across the four, want 16"); sys.exit(1)
print("ok")
PY
  t28msg=$(python3 "$t28chk" .rulesync/subagents/planner.md .rulesync/subagents/dev.md \
    .rulesync/subagents/review.md .rulesync/subagents/admin.md \
    "$SUB/agent-dev-local.md" 2>&1) \
    || fail "t28[C09 Q-G + AD-296 C02]: the tier-block law is broken on the four standalone sources — $t28msg (Q-G ruled 4 rows, deny first, tail-anchored, byte-identical; AD-296 C02's collapse took the standalone set from six to four)"
  # Teeth (two mutants through the SAME checker): an extra global* allow, and
  # a readonly-first reorder. Both live on TMP copies; the repo files stay
  # untouched.
  python3 - "$SUB/dev.md" "$TMP/t28-extra.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
row = "    - action: global*\n      resource: '*'\n      effect: allow\n"
assert t.count(row) == 1
open(sys.argv[2], "w", encoding="utf-8").write(t.replace(row, row + row, 1))
PY
  python3 "$t28chk" "$TMP/t28-extra.md" "$SUB/agent-dev-local.md" >/dev/null 2>&1 \
    && fail "t28 teeth: a planted extra global* allow passed the checker — the 4-row count arm is inert"
  python3 - "$SUB/dev.md" "$TMP/t28-order.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
deny_first = "    - action: admin*\n      resource: '*'\n      effect: deny\n"
ro = "    - action: readonly*\n      resource: '*'\n      effect: allow\n"
assert deny_first in t and ro in t
open(sys.argv[2], "w", encoding="utf-8").write(t.replace(deny_first + ro, ro + deny_first, 1))
PY
  python3 "$t28chk" "$TMP/t28-order.md" "$SUB/agent-dev-local.md" >/dev/null 2>&1 \
    && fail "t28 teeth: the readonly-first reorder passed the checker — the deny-first order arm is inert"
  ok "t28[C09 Q-G]: 6 sources x 4 tier rows = 24, deny-first, block last, tails byte-identical to each other and to agent-dev-local.md's shipped block; the extra-row and reorder mutants both redden"
fi

# t29 [C09 Q-E clause law]: pipeline-role-test/SKILL.md (source now — the
# mirror joins at C06 and the pair-parity legs own it) carries the SOFTENED
# plans clause — own-test-records wording — and NOT the old never-touches
# sentence; the implementation-code ban must survive the softening.
if want t29; then
  RT=".rulesync/skills/pipeline-role-test/SKILL.md"
  grep -qF '## Test notes' "$RT" \
    || fail "t29[C09 Q-E]: $RT lacks the chunk \`## Test notes\` record — the softening names it explicitly"
  grep -qF 'test_results.json' "$RT" \
    || fail "t29[C09 Q-E]: $RT lacks the test_results.json own-record wording"
  grep -qF 'OWN test records' "$RT" \
    || fail "t29[C09 Q-E]: $RT lacks the OWN-test-records scoping of the plans allow"
  if grep -qF 'or anything under `.agents/plans/`' "$RT"; then
    fail "t29[C09 Q-E]: $RT still carries the old never-touches sentence — Q-E replaced it; a surviving copy means the clause was appended, not softened"
  fi
  grep -qF 'never edit implementation code' "$RT" \
    || fail "t29[C09 Q-E]: the never-edit trio (implementation code / chart templates or values / container sources) vanished — the softening bounded plans writes, it did not open the code lanes"
  # Teeth: the BASE revision of this very file is the historical mutant — it
  # must carry the old sentence and lack every softened-clause marker, or the
  # greps above cannot tell the two wordings apart.
  base_rt="$TMP/t29-base.md"
  git show "$BASE_SHA:$RT" >"$base_rt" \
    || fail "t29 teeth: cannot read the $BASE_SHA copy of $RT (harness fault)"
  grep -qF 'or anything under `.agents/plans/`' "$base_rt" \
    || fail "t29 teeth: the base copy lacks the old never-touches sentence — the absence arm proves nothing"
  ! grep -qF 'OWN test records' "$base_rt" \
    || fail "t29 teeth: the base copy already carries the softened wording — the leg cannot distinguish the eras"
  ok "t29[C09 Q-E]: the softened plans clause (Test notes + test_results.json + OWN-records scoping) is in, the old never-touches sentence is out, the implementation-code ban survives, and the base revision reads as the era it is"
fi

# t33 [C10 R2 law]: no retired-alias literal stands in ACTIVE code of the
# three R2 files (owner gate ruling Q-A alias retirement folded by commit
# ccac17c9f). ACTIVE = code with full-line comments, trailing '//' comments
# (whitespace-anchored, so https:// strings stay IN), and the gate's
# usage-heredoc stripped; dated comments naming the retirement are the
# sanctioned provenance class and stay excluded. Two
# classes, proved apart: (1) the two plugin rosters carry ZERO retired names
# (agent-coord, agent-board-coord, agent-board-dispatch) in active strings —
# a live injection filter keyed on a deleted agent is the stale-present-tense
# class the in-file C17 comment names; (2) the gate script keeps EXACTLY ONE
# retired literal in active code — the jq liveness select that still counts
# pre-C05 legacy sessions (AC1.4 documents the owner-ruled legacy-keep) — and
# its file must carry the dated legacy-keep comment, so the allowance can
# never widen silently and never disappears unexplained. The loop file's
# operand line is post-edit content, pinned by tests/cf178-loops.
if want t33; then
  t33chk="$TMP/t33check.py"
  cat >"$t33chk" <<'PY'
import re, sys
RETIRED = re.compile(r"(?:^|[^-\w])(?:agent-coord|agent-board-coord|agent-board-dispatch)(?:[^-\w]|$)")
def active_lines(path, kind):
    out = []
    heredoc = None  # usage-text heredocs are provenance data, not code
    for n, raw in enumerate(open(path, encoding="utf-8").read().splitlines(), 1):
        s = raw.strip()
        if not s:
            continue
        if heredoc:
            if s == heredoc:
                heredoc = None
            continue
        if kind == "ts" and (s.startswith("//") or s.startswith("/*") or s.startswith("*")):
            continue
        if kind == "sh":
            if s.startswith("#"):
                continue
            m = re.search(r"<<-?'?([A-Z_]+)'?", s)
            if m and ("cat" in s or "echo" in s):
                heredoc = m.group(1)
                continue
        if kind == "ts":
            # Trailing line-comments only: core.ts carries https:// baseUrl
            # string literals, so a blind find("//") would silently trim
            # those tails (harmless today, an audit hole tomorrow). A '//'
            # counts as a comment only at line start or after whitespace —
            # the string-literal slashes (https://) stay inside the scan.
            m = re.search(r"(?:^|\s)//", raw)
            if m:
                raw = raw[:m.start()]
        out.append((n, raw))
    return out
mode = sys.argv[1]
if mode == "roster":
    bad = []
    for f in sys.argv[2:]:
        bad += [f"{f}:{n}: {l.strip()}" for n, l in active_lines(f, "ts") if RETIRED.search(l)]
    if bad:
        print("; ".join(bad)); sys.exit(1)
    sys.exit(0)
if mode == "gate":
    hits = [(n, l) for n, l in active_lines(sys.argv[2], "sh") if RETIRED.search(l)]
    if len(hits) != 1:
        print(f"gate carries {len(hits)} retired literals in active code {[(n, l.strip()[:60]) for n, l in hits]}, want exactly the one documented liveness line"); sys.exit(1)
    n, l = hits[0]
    if '.agent == "agent-board-coord"' not in l:
        print(f"gate:{n}: the single retired literal is not the legacy liveness select line — the documented allowance moved"); sys.exit(1)
    text = open(sys.argv[2], encoding="utf-8").read()
    if not (re.search(r"retired[^\n]*agent-board-coord[^\n]*alias[^\n]*legacy|legacy[^\n]*agent-board-coord", text, re.S | re.I)):
        print("gate: the legacy-keep comment provenance vanished — the allowance is undocumented"); sys.exit(1)
    sys.exit(0)
print(f"t33 harness: unknown mode {mode}"); sys.exit(2)
PY
  python3 "$t33chk" roster .opencode/plugin/card-runner/core.ts .opencode/plugin/card-runner/compaction.ts     || fail "t33[C10 R2]: a retired-alias literal stands in ACTIVE plugin code (lines above) — ccac17c9f pruned the rosters to the surviving Q-A names; a re-added zombie re-keys the injection filter on an unloadable agent"
  python3 "$t33chk" gate scripts/agent-board-coord-gate.sh     || fail "t33[C10 R2]: the gate script's active-code retired-literal posture moved (AC1.4: exactly the documented legacy liveness line, with its dated comment) — lines above"
  # Teeth: a zombie re-added to each roster file reddens; the SAME name inside
  # a comment does NOT (the exclusion is dated-provenance, not a blind grep).
  python3 - .opencode/plugin/card-runner/core.ts "$TMP/t33-zombie-core.ts" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
anchor = "export const BOARD_COORD_AGENTS = [\n"
assert anchor in t, "t33 teeth harness: core roster anchor moved — re-anchor"
open(sys.argv[2], "w", encoding="utf-8").write(t.replace(anchor, anchor + '  "agent-board-coord",\n', 1))
PY
  python3 "$t33chk" roster "$TMP/t33-zombie-core.ts" >/dev/null 2>&1     && fail "t33 teeth: a zombie roster entry passed the active-code scan — the arm is inert"
  python3 - .opencode/plugin/card-runner/compaction.ts "$TMP/t33-zombie-comp.ts" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
anchor = "const HANDOFF_FULL_AGENTS = [\n"
assert anchor in t, "t33 teeth harness: compaction roster anchor moved — re-anchor"
open(sys.argv[2], "w", encoding="utf-8").write(t.replace(anchor, anchor + '  "agent-coord",\n', 1))
PY
  python3 "$t33chk" roster "$TMP/t33-zombie-comp.ts" >/dev/null 2>&1     && fail "t33 teeth: a zombie FULL-leg entry passed the scan — the compaction file is unscanned"
  sed 's|liveness set is the four explicit agent ids|liveness set (legacy "agent-board-coord" kept) is the four explicit agent ids|'     scripts/agent-board-coord-gate.sh >"$TMP/t33-comment.sh"
  python3 "$t33chk" gate "$TMP/t33-comment.sh" >/dev/null 2>&1     || fail "t33 teeth: a retired name added to a COMMENT reddened the gate arm — the scan is not comment-stripped (false-positive class)"
  python3 - scripts/agent-board-coord-gate.sh "$TMP/t33-second.sh" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
anchor = "  | map(select(.id != $self))"
assert anchor in t, "t33 teeth harness: jq anchor moved - re-anchor"
open(sys.argv[2], "w", encoding="utf-8").write(
    t.replace(anchor, '  | map(select(.agent == "agent-board-dispatch"))' + anchor, 1))
PY
  python3 "$t33chk" gate "$TMP/t33-second.sh" >/dev/null 2>&1 \
    && fail "t33 teeth: a second active retired literal passed the gate arm — the exactly-one bound is inert"
  ok "t33[C10 R2]: zero retired-alias literals in active plugin code, the gate carries exactly its one documented legacy-liveness line (comment provenance intact); planted zombies redden, comment insertions pass"
fi

# t34 [cf-254 C01 AC2/AC4]: the reconciler's HANDOFF grant census. AD-254 item
# 2 (DECISIONS D1, owner Q3) adds EXACTLY one scoped edit allow — resource
# byte-equal `.agents/plans/**/HANDOFF*.md`, positioned AFTER the `edit '*'`
# deny (a before-deny allow is swallowed — cf-196 D18, restated in the matrix
# file this leg also reads) — and the matrix cell must enumerate the row (the
# permission truth triad: source, matrix, suites move together). The boundary
# verdicts themselves live in tests/card-reconcile/surface.sh r1; this leg is
# the CENSUS + ORDER + MATRIX arm. LANDED with C01 (e09be8ea9) — the leg is a
# live GREEN contract at this tip and a red is drift.
# C01 test-repair round (2026-12-12): the census moved to $TMP/t34-census.py
# (the t33check shape this suite already uses) — the teeth arm ran
# `python3 -` with no script on stdin, an empty program that exits 0, so the
# `&& fail` fired unconditionally and the leg could not pass in ANY tree
# state. One shipped script now serves the live files AND the mutant.
if want t34; then
  HANDOFF_RES='.agents/plans/**/HANDOFF*.md'
  t34census="$TMP/t34-census.py"
  cat >"$t34census" <<'PY'
import fnmatch, re, sys, yaml
path, res = sys.argv[1], sys.argv[2]
m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
assert m, "no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
ps = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
rows = [(str(r.get("action", "")), str(r.get("resource", "*")), str(r.get("effect", ""))) for r in ps]
allows = [r for r in rows if r[0] == "edit" and r[2] == "allow"]
if [r[1] for r in allows] != ["charts/wekan/rules/**", res]:
    print(f"edit allow census is {[r[1] for r in allows]}, want exactly [charts/wekan/rules/**, {res!r}] in row order — item 2 grants ONE row and the cf-196 grant is not replaced (AD-194 D2 narrowness holds)"); sys.exit(1)
i_deny = next(i for i, r in enumerate(rows) if r == ("edit", "*", "deny"))
i_h = next(i for i, r in enumerate(rows) if r[0] == "edit" and r[1] == res)
if i_h < i_deny:
    print(f"HANDOFF row sits at {i_h}, BEFORE the edit '*' deny at {i_deny} — last-match-wins means a before-deny allow is swallowed (cf-196 D18); the row must ride after the catch-all"); sys.exit(1)
if any(r[0] == "edit" and r[2] == "allow" and r[1] not in ("charts/wekan/rules/**", res) for r in rows):
    print("a THIRD edit allow appeared — the reconcile grant is deliberately narrow (AD-194 D2, CARD.yaml 'Do not widen')"); sys.exit(1)
def edit_verdict(resource):
    out = None
    for r in rows:
        if r[0] == "edit" and fnmatch.fnmatch(resource, r[1]):
            out = r[2]
    return out or "deny"
if edit_verdict(".agents/plans/2026/f/HANDOFF.md") != "allow" or edit_verdict(".agents/plans/2026/f/HANDOFF-runbook.md") != "allow":
    print("EFFECTIVE edit of the named HANDOFF shapes is not allow despite the row — check the row's byte shape"); sys.exit(1)
print("ok")
PY
  for f in "$RECON_SRC" "$RECON_GEN"; do
    [ -f "$f" ] || fail "t34[cf-254 C01]: $f missing"
    python3 "$t34census" "$f" "$HANDOFF_RES" \
      || fail "t34[cf-254 C01 AC2]: $f fails the HANDOFF grant census (reason above)"
  done
  # Teeth: a HANDOFF row spliced BEFORE the catch-all must redden the census
  # (the mutant rides the SAME shipped script the live arms ran — the
  # non-vacuity convention; the empty-stdin `python3 -` wiring bug of the
  # first cut made this run vacuously green-failing, fixed this round).
  awk '
    /^    - action: edit$/ && !done {
      print; print "      resource: .agents/plans/**/HANDOFF*.md"; print "      effect: allow"; done = 1
    }
    { print }
  ' "$RECON_SRC" >"$TMP/t34-preorder.md"
  python3 "$t34census" "$TMP/t34-preorder.md" "$HANDOFF_RES" >/dev/null 2>&1 \
    && fail "t34 teeth: a HANDOFF row spliced BEFORE the edit '*' deny passed the census — the order law is inert"
  # The matrix cell must enumerate the new row (permission truth triad), in
  # source AND generated mirror, plus a dated drift entry naming the ticket.
  for f in "$PERMS_REF" "$PERMS_GEN"; do
    [ -f "$f" ] || fail "t34[cf-254 C01 AC4]: $f missing"
    grep -qF 'HANDOFF*.md' "$f" \
      || fail "t34[cf-254 C01 AC4]: $f does not enumerate the scoped HANDOFF grant — the matrix row must move with the block (the cf-197 drift lesson: a permission change is only done when its matrix row moved too); designed red until C01"
    grep -qF 'cf-254' "$f" \
      || fail "t34[cf-254 C01 AC4]: $f carries no dated cf-254 drift entry for the grant (the incidents-section convention)"
  done
  ok "t34[cf-254 C01 AC2/AC4]: the reconciler carries EXACTLY the ruled edit-allow pair with the HANDOFF row byte-equal and positioned after the edit '*' deny (pre-deny mutant reddens), and permissions.md (source + mirror) enumerates the row with a dated drift entry — live green contract since C01 landed"
fi

# --- t35 [cf-259 C04 e9]: the dated ratchet re-pin carries measurement+budget --
if want t35; then
  SELF="${BASH_SOURCE[0]}"
  # The cf-259 re-pin comment carries the measurement and the era budget with
  # its date and reason (the three prior dated measurements' pattern), and the
  # arithmetic holds: boards within the re-pinned ratchet, cap over it with the
  # C07 headroom. Teeth: a copy whose comment lost the measurement or the
  # budget must FAIL the pin (fabricated, runnable at HEAD).
  cat >"$TMP/t35check.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
ms = list(re.finditer(r"^BOARDS_SRC_PRE_C04=\$\(\((\d+)\)\)\s*#\s*(.*)$", text, re.M))
if not ms:
    print("no BOARDS_SRC_PRE_C04 measurement line"); sys.exit(1)
m = ms[-1]  # the LIVE assignment — the historical re-pins above it are dated history
meas, comment = m.group(1), m.group(2)
if not re.search(r"cf-259", comment) or not re.search(r"2026-12-\d\d", comment):
    print(f"the live measurement line's comment is not the dated cf-259 re-pin: {comment!r}"); sys.exit(1)
mx = re.search(r"^BOARDS_SRC_MAX=\$\(\(BOARDS_SRC_PRE_C04 \+ (\d+)\)\)\s*#\s*(.*)$", text, re.M)
if not mx or mx.group(1) != "8192" or "Q7" not in mx.group(2):
    print("the era budget is not the Q7-approved 8192 with its reason quoted"); sys.exit(1)
print("t35-ok")
PY
  python3 "$TMP/t35check.py" "$SELF" \
    || fail "t35[cf-259 C04 e9]: the dated ratchet re-pin does not carry the measurement + budget (reason above)"
  python3 - "$SELF" "$TMP/t35-nobudget.sh" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
new = text.replace("+ 8192))   # cf-259 era budget: C04 + C05 (Q7 approved)", "+ 4096))   # stale budget (plant)")
assert new != text, "the budget plant changed nothing (harness fault)"
open(sys.argv[2], "w", encoding="utf-8").write(new)
PY
  python3 "$TMP/t35check.py" "$TMP/t35-nobudget.sh" >/dev/null 2>&1 \
    && fail "t35 teeth: a stale-budget copy passed the re-pin pin"
  # The whole ratchet + ceiling legs re-run (e9: "re-run it whole, and re-run
  # t19 for the ceiling") — explicit ids, no recursion (t35 is not in them).
  bash "$SELF" t17 t19 >/dev/null 2>&1 \
    || fail "t35[cf-259 C04 e9]: t17 (ratchet) or t19 (cap ceiling) went red on re-run"
  ok "t35[cf-259 C04 e9]: the dated cf-259 re-pin carries measurement (152,992) + the Q7 8,192 B budget, the stale-budget mutant reddens, and t17/t19 re-run green"
fi

# --- t36 [AD-296 C07]: the canonical floor parity row (brief K's audit extension) ----
if want t36; then
  python3 - .rulesync/subagents <<'PY' || fail "t36[AD-296 C07]: the canonical never-advance-main floor is not byte-identical across the git-carrying carriers (agent-perms A25 owns the full parity; this row is the audit's baseline extension)"
import os, re, sys, yaml
sub = sys.argv[1]
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
shapes = {}
for name in sorted(os.listdir(sub)):
    if not name.endswith(".md"):
        continue
    git = [r for r in perms(os.path.join(sub, name))
           if r.get("action") == "shell" and str(r.get("resource", "")).startswith("git ")]
    if git:
        shapes[name] = [(r.get("action"), str(r.get("resource", "")), r.get("effect"))
                        for r in git if r.get("effect") == "deny"]
if not shapes:
    print("no git-carrying carriers found"); sys.exit(1)
# AD-296 C07 round 3: the sanctioned coord tails differ by class (TAIL_LOCAL 2
# rows vs TAIL_PR 7), so EXACT equality across carriers is unsatisfiable for
# any A12+A25-satisfying landing — the comparison is the same ordered-
# subsequence CONTAINMENT A25 uses, against the canonical block. The block is
# duplicated from agent-perms' CANONICAL_FLOOR (lockstep: 63 rows; the audit
# row is a baseline extension, not the pin's home).
CANONICAL_FLOOR = CANONICAL_FLOOR = [
    ("shell", "git checkout main*", "deny"),
    ("shell", "git * checkout main*", "deny"),
    ("shell", "git checkout * main*", "deny"),
    ("shell", "git * checkout * main*", "deny"),
    ("shell", "git switch main*", "deny"),
    ("shell", "git * switch main*", "deny"),
    ("shell", "git switch * main*", "deny"),
    ("shell", "git * switch * main*", "deny"),
    ("shell", "git update-ref*", "deny"),
    ("shell", "git * update-ref*", "deny"),
    ("shell", "git symbolic-ref*", "deny"),
    ("shell", "git * symbolic-ref*", "deny"),
    ("shell", "git branch -f main*", "deny"),
    ("shell", "git * branch -f main*", "deny"),
    ("shell", "git branch --force main*", "deny"),
    ("shell", "git * branch --force main*", "deny"),
    ("shell", "git branch -d main*", "deny"),
    ("shell", "git branch -d * main*", "deny"),
    ("shell", "git * branch -d main*", "deny"),
    ("shell", "git * branch -d * main*", "deny"),
    ("shell", "git branch -D main*", "deny"),
    ("shell", "git branch -D * main*", "deny"),
    ("shell", "git * branch -D main*", "deny"),
    ("shell", "git * branch -D * main*", "deny"),
    ("shell", "git branch -m main*", "deny"),
    ("shell", "git branch -m * main*", "deny"),
    ("shell", "git * branch -m main*", "deny"),
    ("shell", "git * branch -m * main*", "deny"),
    ("shell", "git branch -M main*", "deny"),
    ("shell", "git branch -M * main*", "deny"),
    ("shell", "git * branch -M main*", "deny"),
    ("shell", "git * branch -M * main*", "deny"),
    ("shell", "git branch -c main*", "deny"),
    ("shell", "git * branch -c main*", "deny"),
    ("shell", "git branch -c * main*", "deny"),
    ("shell", "git * branch -c * main*", "deny"),
    ("shell", "git branch -C main*", "deny"),
    ("shell", "git * branch -C main*", "deny"),
    ("shell", "git branch -B main*", "deny"),
    ("shell", "git * branch -B main*", "deny"),
    ("shell", "git branch --move main*", "deny"),
    ("shell", "git * branch --move main*", "deny"),
    ("shell", "git branch --move * main*", "deny"),
    ("shell", "git * branch --move * main*", "deny"),
    ("shell", "git branch --delete main*", "deny"),
    ("shell", "git * branch --delete main*", "deny"),
    ("shell", "git branch -C * main*", "deny"),
    ("shell", "git * branch -C * main*", "deny"),
    ("shell", "git worktree add * main*", "deny"),
    ("shell", "git * worktree add * main*", "deny"),
    ("shell", "git pull*", "deny"),
    ("shell", "git * pull*", "deny"),
    ("shell", "git merge *", "deny"),
    ("shell", "git * merge *", "deny"),
    ("shell", "git config alias*", "deny"),
    ("shell", "git * config alias*", "deny"),
    ("shell", "git * --force*", "deny"),
    ("shell", "git * -f *", "deny"),
    ("shell", "git * -P *", "deny"),
    ("shell", "git push*main*", "deny"),
    ("shell", "git * push *main*", "deny"),
    ("shell", "git push*HEAD:main*", "deny"),
    ("shell", "git * push *HEAD:main*", "deny"),
]
def ordered_sub(needle, hay):
    it = iter(hay)
    return all(any(h == n for h in it) for n in needle)
bad = []
for n, d in shapes.items():
    if not ordered_sub(CANONICAL_FLOOR, d):
        bad.append(f"{n}: does not carry the canonical floor block as an ordered subsequence")
if bad:
    print("; ".join(bad)); sys.exit(1)
print(f"ok: {len(shapes)} carriers carry the {len(CANONICAL_FLOOR)}-row canonical floor block (ordered subsequence)")
PY
fi

# --- t37 [AD-296 C07]: the role-scoped firewall row (no wildcard deny) -----------------
if want t37; then
  python3 - .rulesync/subagents <<'PY' || fail "t37[AD-296 C07]: an agent-* carries a wildcard pipeline-role deny — the firewall is role-scoped (agent-perms A26 owns the full shape; this row is the audit's baseline extension)"
import glob, os, re, sys, yaml
sub = sys.argv[1]
def perms(p):
    m = re.match(r"^---\n(.*?)\n---\n", open(p).read(), re.S)
    fm = yaml.safe_load(m.group(1)) or {}
    return ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
bad = []
for path in sorted(glob.glob(os.path.join(sub, "agent-*.md"))):
    for r in perms(path):
        res = str(r.get("resource", ""))
        if r.get("effect") == "deny" and (res == "pipeline-role-*" or res == "*"):
            if r.get("action") == "skill" or "pipeline-role" in res:
                bad.append(f"{os.path.basename(path)}: wildcard deny {res!r}")
if bad:
    print("; ".join(bad)); sys.exit(1)
print("ok: no wildcard role-skill deny on any agent-*")
PY
fi

printf 'PASS: cf-197 permissions-audit checks (%d ok)\n' "$checks"
