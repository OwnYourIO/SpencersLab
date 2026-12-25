#!/usr/bin/env bash
# C01 contract (2026/2026-10-cf-93-feat-multi-repo-pipeline): the boards skill
# carries the `Repo:` pickup filter (filter, NOT a lock), the repo-identity
# rule, and the four exact label spellings; AGENTS.md declares this repo's
# identity; the engine plugin reads NO labels at all (cf-140 C17: the
# Pipeline: labels persist on the board as human organization — human-owned
# posture unchanged — but carry NO engine meaning; the cf-93 era pin
# "byte-unchanged and Pipeline:-only" is superseded by the mechanism's
# retirement).
#
# Contract source: chunks/C01.md "## Tests" + Acceptance criteria. AC trace:
# t1[AC1] t2[AC1+regression] t3[AC3] t4[AC2] t5[AC4].
#
# Assertions run against the GENERATED twins (.opencode/skills/boards/SKILL.md,
# AGENTS.md) because AC1 pins them; rulesync owns those files, dev edits only
# the .rulesync sources. Phrase matching is anchor+window ("near"): a token
# table of regexes that must co-occur within N chars of an anchor — prose may
# re-wrap or split bullets, the semantics must not move. Token wording follows
# the chunk's own quoted phrasings (OQ-A1/A2/B2 answers are the confirmed
# design, so the literal anchors are the contract, not a convenience).
#
# The repo-mismatch leg of t3 is scope-conditional: C02 (wave 2) edits the
# command files ON PURPOSE, so once the hourly command carries `Repo:` text
# the command-untouched check is reported as scope-transferred (C02's own
# suite guards that surface from then on). Subagents stay pinned for the
# whole run — no chunk of this plan touches this repo's agent sources.
#
# Red before C01 lands: t1, t2(Repo: leg), t4 identity legs. t3 re-cut to
# content pins in cf-106 wave 3 (2026-11-05): the cf-93-era commit-diff legs
# are unsatisfiable for any lock-surface chunk (C08 landed, C09 next).
#
# Usage:
#   bash tests/multi-repo/repo-label-filter.sh          # t1..t5
#   bash tests/multi-repo/repo-label-filter.sh t3 t4    # subset
# Env: RUNSYNC_BIN overrides the rulesync binary discovery.
set -euo pipefail

export PATH=$HOME/.local/bin:$PATH   # helm/rulesync PATH recipe, FRICTION seed

cd "$(git rev-parse --show-toplevel)"

SKILL_SRC=.rulesync/skills/boards/SKILL.md
AGENTS_MD=AGENTS.md
RULES_SRC=.rulesync/rules/overview.md
PLUGIN=.opencode/plugin/card-runner/index.ts
HOURLY_GEN=.opencode/commands/pipeline-boards-hourly.md
GATE_SCRIPT=scripts/agent-board-coord-gate.sh

TMP=$(mktemp -d /tmp/opencode/repo-label-filter-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT
cat .opencode/skills/boards/SKILL.md .opencode/skills/boards-pickup/SKILL.md .opencode/skills/boards-lifecycle/SKILL.md .opencode/skills/boards-reconcile/SKILL.md > "$TMP/boards-combined.md"
SKILL="$TMP/boards-combined.md"

find_rulesync() {
  if [ -n "${RUNSYNC_BIN:-}" ] && [ -x "${RUNSYNC_BIN}" ]; then printf '%s' "$RUNSYNC_BIN"; return 0; fi
  if command -v rulesync >/dev/null 2>&1; then command -v rulesync; return 0; fi
  local cand
  cand=$(ls -1 "$HOME"/.nvm/versions/node/*/bin/rulesync 2>/dev/null | sort -V | tail -n 1 || true)
  [ -n "$cand" ] && { printf '%s' "$cand"; return 0; }
  return 1
}

checks=0

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t[1-5]$ ]] || fail "unknown test id '$a' (expected t1..t5)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: generated boards skill carries the filter semantics (C01 AC1) -------
if want t1; then
  if python3 - "$SKILL" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()

def bad(msg):
    print(f'FAIL: t1 {msg}', file=sys.stderr)
    sys.exit(1)

def near(anchor, tokens, window=600):
    """True when some occurrence of `anchor` has every token within +/- window.

    Case-insensitive throughout: the chunk capitalises DEFAULT PICKER in prose
    and the contract is the semantic pairing, never the letter case. The exact
    label SPELLINGS are case-sensitive and checked separately, never here."""
    for m in re.finditer(anchor, text, re.I):
        lo, hi = max(0, m.start() - window), min(len(text), m.end() + window)
        seg = text[lo:hi]
        if all(re.search(t, seg, re.I) for t in tokens):
            return True
    return False

# 1) `Repo:` label posture mirrors the human-owned `Pipeline:` wording (OQ-A1).
if not near(r'Repo:', [r'human-created', r'never agent-created or agent-mutated'], 500):
    bad('missing the Repo: human-owned posture (human-created in the WeKan UI, never agent-created or agent-mutated)')
# 2) trimmed-remainder naming rule (chunk Tasks, board-facts paragraph).
if not near(r'Repo:', [r'TRIMMED remainder', r'owning repo'], 400):
    bad('missing the rule that the TRIMMED remainder of a Repo: label names the owning repo')
# 3) at-most-one Repo: label per card (multi-label -> claimed by none, skipped).
if not near(r'Repo:', [r'at most one'], 300):
    bad('missing the at-most-one Repo: label rule')
# 4) eligibility = match OR (no Repo: label AND this repo is the default picker).
if not near(r'default\s+picker', [r'Repo:', r'eligible|belongs'], 700):
    bad('missing the eligibility rule (label match OR no-label + default picker)')
# 5) Repo: NEVER contributes to the claim set (coexistence, OQ-A1 COEXIST).
if not near(r'Repo:', [r'never', r'claim'], 300):
    bad('missing the sentence that Repo: never contributes to the claim set')
# 6) repo-mismatch skips ride the existing no-op reason token. A bare "repo"
# token would false-match "report" — name the mismatch forms explicitly.
if not near(r'no-claimable-cards', [r'Repo:|repo-mismatch|repo mismatch'], 400):
    bad('repo-mismatch skips must count toward the no-claimable-cards reason (no third token, DECISIONS)')
# 7) Repo identity rule: canonical-root basename cross-checked against the
#    AGENTS.md line; mismatch -> NEEDS_INFO, never guess.
if not near(r'Repo identity', [r'basename|canonical', r'NEEDS_INFO', r'never guess'], 1200):
    bad('missing the Repo identity subsection (basename + AGENTS.md cross-check, NEEDS_INFO on mismatch, never guess)')

# 8) the exact label spellings (OQ-B2 + cf-124 OQ9b — now FIVE worker repos),
#    case-sensitive; the mis-cased/historical forms may only appear as flagged
#    notes inside the history/nit sentences.
for spelling in ('SpencersLab', 'HomeAssistant',
                 'Home-Assistant-Label-based-Features', 'brother-ptouch-automation',
                 'CuratedForest.com'):
    if spelling not in text:
        bad(f'label spelling {spelling!r} absent (spellings are exact dir names, case-sensitive, OQ-B2/OQ9b)')
for m in re.finditer(r'Home-Assistant-Label-Based', text):
    seg = text[max(0, m.start() - 300):m.end() + 300]
    if not re.search(r'mis-?cas|historical|renamed', seg, re.I):
        bad(f'capital-B "Label-Based" present without the mis-cased/historical flag at offset {m.start()}')
# 8b) cf-124 C04: the ruled fifth spelling is the exact directory basename
# `CuratedForest.com`; the owner card's own mis-forms — the missing-d
# `CurateForest.com` (a live LIST title, not a label) and the undotted
# `CuratedForest` — are defects anywhere except the flagged history/nit
# sentences that name them wrong.
for m in re.finditer(r'CurateForest|CuratedForest(?!\.com)', text):
    if text[max(0, m.start() - 12):m.start()] == 'owner:\"' or text[m.start():m.start() + 40].startswith('CuratedForest", repo:'):
        continue  # forge API owner literal in a tool call, not a Repo: label spelling
    seg = text[max(0, m.start() - 320):m.end() + 320]
    if not re.search(r'mis-?cas|no dot|undotted|wrong form|not the label|not a label|list title|listed? as wrong|history|nit|"fix"|do not fix|recorded here', seg, re.I):
        bad(f'mis-form {m.group(0)!r} present without the flagged-history/list-title context at offset {m.start()} — a wrong spelling silently makes its cards UNCLAIMABLE, so it may live only inside the sentence that names it wrong')
# 8c) cf-124 C04 AC1: the table carries exactly the five rows (AC1 pins the
# row SET and the single default picker, not an order) with exact spellings.
table = re.search(r"(?ms)^\|[^|\n]*label spelling[^\n]*\n\|[-| ]+\n((?:\|[^|\n]+\|[^|\n]*\|[ \t]*\n)+)", text)
if not table:
    bad('no Repo: table found (header row + separator + rows) — C04 keeps the cf-93 column shape')
else:
    rows = set(re.findall(r"^\| `([^`]+)` \|", table.group(1), re.M))
    want5 = {'SpencersLab', 'HomeAssistant', 'Home-Assistant-Label-based-Features',
             'brother-ptouch-automation', 'CuratedForest.com'}
    if rows != want5:
        bad(f'Repo: table rows are {sorted(rows)}, want exactly the five {sorted(want5)}')
    yes = [l for l in table.group(1).splitlines() if re.search(r'\|\s*yes', l, re.I)]
    if len(yes) != 1:
        bad(f'{len(yes)} rows marked default-picker yes, want exactly one (SpencersLab)')
if re.search(r'[Ff]our worker repos', text):
    bad('the section still counts FOUR worker repos — with the fifth row the counters become five (C04 AC2)')
# 8d) cf-124 C04 AC2: the silent-unclaimable trap is stated bluntly next to
# the basename law — a wrong spelling matches nothing and says nothing.
if not near(r'basename', [r'unclaimable|never picked|no error|matches nothing'], 500):
    bad('the exact-basename law is not paired with the silent-unclaimable trap (D22: a mismatched label makes its cards unclaimable with NO error) — designed red before C04 dev')

# 9) filter POSITION in the walk: after the step-3 get_card confirm and
#    before the registration/membership pre-filter (C17 re-pin: the
#    lock-availability skip this leg anchored to died with the lease — the
#    position law moved into the Card pickup step-4 sentence itself).
pickup = re.search(r'^## Card pickup$(.*?)^## ', text, re.M | re.S)
if not pickup:
    bad('no "## Card pickup" section to locate the filter step in')
psec = pickup.group(1)
if 'Repo:' not in psec:
    bad('the pickup walk carries no Repo: filter step')
if psec.find('get_card') > psec.find('Repo:'):
    bad('the Repo: filter must sit AFTER the step-3 get_card confirm in the walk')
if not re.search(r'it runs after the `get_card` confirm and BEFORE the registration/membership check and any claim', psec):
    bad('the step-4 position law (after get_card confirm, BEFORE registration/membership and any claim) drifted — with the lock-availability anchor retired, this sentence is the position contract (C17)')
par = re.search(r'^## Parallel pipeline loops$(.*?)^## ', text, re.M | re.S)
if par:
    qsec = par.group(1)
    if 'Repo:' in qsec and 'SKIP a candidate whose row names a live foreign holder' in qsec and qsec.find('Repo:') > qsec.find('SKIP a candidate whose row names a live foreign holder'):
        bad('the registration section must cite the step-4 Repo: eligibility BEFORE its registration/membership skip — the filter precedes the pre-filter (C17 shape of the old lock-availability ordering)')
print('ok: t1 — generated boards skill carries the Repo: posture, eligibility rule, never-in-claim-set sentence, no-op reason reuse, identity rule, exact spellings, and the filter sits between get_card-confirm and the registration/membership pre-filter (C01 AC1, C17 re-pin)')
PY
  then checks=$((checks + 1)); else fail 't1: the filter-semantics contract is not satisfied (reason printed above)'; fi
fi

# --- t2: Pipeline: human-organization wording + Repo: excluded from registration (AC1; C17 re-pin) ----
# cf-140 C17 retired the label→claim-set DERIVATION (the lock-era D17 bullet,
# the no-label→`default` collapse, and the derive-the-set statement all died
# with the leases — registration is per card now). The re-pinned t2 keeps the
# coexistence CONTRACT alive on its post-retirement wording: the Pipeline:
# bullet is human organization (TRIMMED remainder = the human's group track),
# reaches NO engine surface, and Repo: stays a pickup filter only. The retired
# derivation shape re-appearing is the drift this catches, both ways.
if want t2; then
  if python3 - "$SKILL" <<'PY'
import re, sys

text = open(sys.argv[1], encoding="utf-8").read()

def bad(msg):
    print(f'FAIL: t2 {msg}', file=sys.stderr)
    sys.exit(1)

def near(anchor, tokens, window=600):
    for m in re.finditer(anchor, text, re.I):
        seg = text[max(0, m.start() - window):m.end() + window]
        if all(re.search(t, seg, re.I) for t in tokens):
            return True
    return False

# 1) the Pipeline: bullet is human board organization (the TRIMMED remainder
#    names the human's group track; one card may carry several).
if not near(r'starts with `Pipeline:`', [r'TRIMMED remainder', r'track', r'human'], 500):
    bad('the Pipeline: bullet is no longer the human-organization wording (TRIMMED remainder -> group track) — C17 replaced the lock derivation, it did not delete the label\'s human meaning')
# 2) the derivation retirement is STATED: none of it reaches the engine,
#    registration is per card, no default fallback, no set to derive.
if not near(r'none of it reaches the engine', [r'registration is per card', r'no .default. fallback|no set to derive'], 400):
    bad('the Pipeline: derivation retirement is not stated (registration per card, no default fallback, no set to derive) — the negative law is what a reader must not re-derive')
# 3) Repo: stays a pickup filter only, NEVER contributing to a registration
#    or claim (the OQ-A1 COEXIST sentence, the placement C01 ruled).
if not near(r'pickup filter only', [r'NEVER contributes to a registration', r'`Pipeline:`'], 400):
    bad('the Repo: pickup-filter-only sentence (never contributes to a registration or claim, neither does Pipeline:) drifted — the coexistence contract survives the leases as an exclusion, not a set')
# 4) the retired derivation shape must NOT be back: prefix->lock-name pairing.
if re.search(r'starts with `Pipeline:`[^\n]{0,400}lock name', text):
    bad('a Pipeline:-prefix -> lock-name bullet is back — the derivation retired at C17 (registration is per card; nothing derives a claim set from labels)')
print('ok: t2 — Pipeline: labels are human organization with the engine-derivation retirement stated, and the Repo: bullet keeps its never-in-registration exclusion (C17 re-pin of the coexistence contract)')
PY
  then checks=$((checks + 1)); else fail 't2: the coexistence contract is not satisfied (reason printed above)'; fi
fi

# --- t3: the lock surface is Pipeline:-only (C01 AC3) ------------------------
# Re-cut in cf-106 wave 3 (2026-11-05, per the C08 review ruling): the cf-93-era
# commit-diff legs (plugin byte-identical to the base commit, subagents
# unchanged since base) pinned "no change since a commit", which no lock-surface
# chunk of cf-106 can ever satisfy (C08 landed, C09 is next). The permanent
# contract is the content: the label/lock behaviour those legs exist to protect.
if want t3; then
  # cf-140 C17 re-point: the lease machinery (LABEL_PREFIX + derivePipelineSet)
  # retired with the lease — the doctrine is that the Pipeline: labels persist
  # on the board as human organization with NO engine meaning, so the engine
  # reads NO labels at all. The pin is the retirement: zero label machinery
  # in the plugin source. (The cf-93 era pin — byte-unchanged + Pipeline:-
  # only + the three degradation controls — retires with the mechanism; its
  # zero-Repo:-awareness leg survives, implied by zero label reading.)
  cat >"$TMP/lock-surface.py" <<'PY'
import re, sys
src = open(sys.argv[1]).read()
def bad(msg):
    print(f'FAIL: t3 {msg}', file=sys.stderr)
    sys.exit(1)
if 'LABEL_PREFIX' in src:
    bad('LABEL_PREFIX is back — the label machinery retired with the lease (C17: the Pipeline: labels are human-owned board organization; the engine never reads them)')
if 'derivePipelineSet' in src:
    bad('derivePipelineSet is back — the derivation paragraphs retired with the lease (C17)')
if re.search(r'\.startsWith\(\s*"Pipeline', src):
    bad('a Pipeline:-prefix filter is back — the engine never reads the Pipeline: labels (C17 doctrine)')
if re.search(r'Repo:', src):
    bad('the plugin mentions Repo: at all — Repo: is invisible to the engine by construction (RESEARCH A2; a fortiori post-lease)')
print('ok')
PY
  # cf-140 C21 re-scope (2026-11-26, pre-move): the scan runs over the
  # whole card-runner module set (every .ts, sorted, newline-joined);
  # pre-move the set is {index.ts} — the same scan. The creep-back
  # control plants its label reader into a copy of ONE member of the set
  # (the first, deterministic) and re-runs the scan with that copy in
  # place — a token in any file of the set reddens (pre-move that member
  # is index.ts; post-move it is a real leg, not an assumed barrel).
  { for f in .opencode/plugin/card-runner/*.ts; do cat "$f"; printf '\n'; done; } >"$TMP/t3-cr-set.ts"
  if ! python3 "$TMP/lock-surface.py" "$TMP/t3-cr-set.ts" >"$TMP/t3-live.out" 2>&1; then
    cat "$TMP/t3-live.out" >&2
    fail "t3[cf-140 C17 AC2]: the plugin-source retirement contract is not satisfied (reason above)"
  fi
  # Creep-back control (A10/A14 discipline): a label reader planted into a
  # copy of one set member must be rejected (the C17-era regression shape —
  # the retired mechanism creeping back into a leg module).
  FIRST_TS=$(ls .opencode/plugin/card-runner/*.ts | LC_ALL=C sort | head -1)
  cp "$FIRST_TS" "$TMP/pl-crept.ts"
  printf '\nexport const LABEL_PREFIX = "Pipeline:";\nexport function derivePipelineSet() {}\n' >> "$TMP/pl-crept.ts"
  cmp -s "$FIRST_TS" "$TMP/pl-crept.ts" && fail "t3[cf-140 C17]: harness — the crept-back control copy is identical to its source file"
  # The scan domain is the whole set: rebuild the concatenation with the
  # planted copy in place of the clean source file.
  {
    for f in .opencode/plugin/card-runner/*.ts; do
      if [ "$f" = "$FIRST_TS" ]; then cat "$TMP/pl-crept.ts"; else cat "$f"; fi
      printf '\n'
    done
  } >"$TMP/t3-crept-set.ts"
  python3 "$TMP/lock-surface.py" "$TMP/t3-crept-set.ts" >/dev/null 2>&1 \
    && fail "t3[cf-140 C17]: NEGATIVE CONTROL FAILED — a crept-back label reader still passes the zero-label-machinery arm"
  ok "t3[cf-140 C17 AC2]: the card-runner module set carries zero label machinery (the lease retired — the labels are human-owned board organization with no engine meaning); the crept-back control bites"

  # This repo's agent surface carries no Repo: pickup semantics: the filter's
  # single home is the boards skill (t1 pins it there); a second prose home in
  # an agent definition is a second schema the pickup walk could read.
  repo_hits=$(grep -rl 'Repo:' .rulesync/subagents .opencode/agents 2>/dev/null || true)
  [ -z "$repo_hits" ] \
    || fail "t3[AC3]: agent surfaces carry Repo: pickup semantics ($repo_hits) — the boards skill is the filter's single home"
  # Control: the same scan over a tree that carries a fabricated Repo: agent must find it.
  mkdir -p "$TMP/agents"
  printf -- '- Cards may carry a human-created Repo: label naming the owning repo\n' >"$TMP/agents/agent-x.md"
  [ "$(grep -rl 'Repo:' "$TMP/agents" | grep -c .)" -eq 1 ] \
    || fail "t3[AC3]: NEGATIVE CONTROL FAILED — the fabricated Repo: agent went undetected (the sole-home scan is decoration)"
  ok "t3[AC3]: no .rulesync/subagents or .opencode/agents surface carries Repo: pickup semantics (a fabricated one reddens the scan)"

  # The hourly command's Repo: text is C02's surface, guarded from the day it
  # landed by tests/multi-repo/hourly-board-check.sh; this leg only keeps the
  # two suites from silently going blind at once.
  if grep -q 'Repo:' "$HOURLY_GEN" 2>/dev/null; then
    ok "t3[AC3]: hourly command carries Repo: text — its surface is guarded by tests/multi-repo/hourly-board-check.sh (scope-transferred)"
  else
    fail "t3[AC3]: the hourly command lost its Repo: pickup text — C02's surface regressed; its guard is tests/multi-repo/hourly-board-check.sh"
  fi
fi

# --- t4: identity declaration + rulesync integrity (C01 AC2) ------------------
if want t4; then
  grep -q '^.*Repo identity: SpencersLab' "$AGENTS_MD" \
    || fail "t4: $AGENTS_MD carries no 'Repo identity: SpencersLab' line (generated — rulesync owns it)"
  grep -q 'Repo identity: SpencersLab' "$RULES_SRC" \
    || fail "t4: $RULES_SRC lacks the identity line — AGENTS.md must be generated from it, not hand-edited"
  grep -q 'default picker' "$RULES_SRC" \
    || fail "t4: the overview.md identity line must name SpencersLab as the default picker"

  rulesync_bin=$(find_rulesync) || fail "t4: rulesync not found (PATH, ~/.nvm/versions/node/*/bin or RUNSYNC_BIN) — FRICTION: never let a discovery miss pass silently"
  "$rulesync_bin" generate --check >/tmp/opencode/cf93-repo-label-filter.check.log 2>&1 \
    || { tail -n 20 /tmp/opencode/cf93-repo-label-filter.check.log >&2; fail "t4: rulesync generate --check is red — the generated surfaces (boards twin, AGENTS.md) are out of sync with sources (AC2; the double-generate no-op is dev's own check per plan Commands)"; }
  ok "t4: AGENTS.md + rules source carry the identity line; rulesync generate --check exits 0 ($rulesync_bin)"

  # Case-sensitive spelling set, lowercase-b form included (OQ-B2). The skill
  # twin is checked in t1; here the identity source must not spread the
  # mis-cased card spelling into the rules.
  if grep -q 'Home-Assistant-Label-Based' "$RULES_SRC"; then
    fail "t4: $RULES_SRC uses the mis-cased Label-Based form — the dir name is lowercase-b (RESEARCH B note 11)"
  fi
  ok "t4: rules source spellings are the exact dir-name forms (lowercase-b Label-based, OQ-B2)"
fi

# --- t5: pickup-walk regression (C01 AC4; C17 re-pin of the attempt cap) -------
if want t5; then
  python3 - "$SKILL" <<'PY'
import re, sys

text = open(sys.argv[1], encoding="utf-8").read()
def bad(msg):
    print(f'FAIL: t5 {msg}', file=sys.stderr)
    sys.exit(1)

def near(anchor, tokens, window=600):
    for m in re.finditer(anchor, text, re.I):
        seg = text[max(0, m.start() - window):m.end() + window]
        if all(re.search(t, seg, re.I) for t in tokens):
            return True
    return False

if not near(r'never visits', [r'\*\*Executing\*\*']):
    bad('the "walk never visits Executing" sentence is gone — the Repo: filter must not re-open Executing pickups (AC4)')
if not near(r'never pick', [r'Timeout']):
    bad('the "never pick from Timeout" rule is gone (AC4)')
# C17 text-round re-pin (DECISIONS 2026-11-29 fix (a)): the attempt cap is
# FULLY retired — the registration section (## Parallel pipeline loops) states
# the no-cap law, and the fallback walk (## Card pickup) no longer carries the
# lease-era cap clauses at all. So BOTH sections are fenced: the registration
# section must STATE the retirement ("no attempt cap"), and the Card-pickup
# section must be FREE of the retired tokens (re-injecting a cap clause there
# would quietly resurrect the contention model D5's fallback walk no longer
# has — no contention class exists to count attempts against anywhere).
pickup = re.search(r'^## Card pickup$(.*?)^## ', text, re.M | re.S)
if not pickup:
    bad('no "## Card pickup" section to fence (harness fault)')
psec = pickup.group(1)
if re.search(r'at-most-3 attempts', psec):
    bad('the retired "at-most-3 attempts" clause is back in the Card-pickup walk — the cap retired WITH `occupied` (DECISIONS 2026-11-29 fix (a)); repo-mismatch skips count toward the no-claimable-cards reason, not an attempt budget')
if re.search(r'3-attempt claim cap still governs', psec):
    bad('the retired "3-attempt claim cap still governs" clause is back in the dependency-gate paragraph — the zero-token law covers the whole fallback-walk section (C17 text round)')
par = re.search(r'^## Parallel pipeline loops$(.*?)^## ', text, re.M | re.S)
if not par:
    bad('no "## Parallel pipeline loops" section (the title-kept law — j1)')
qsec = par.group(1)
if not re.search(r'no attempt cap', qsec, re.I):
    bad('the registration section lost the no-cap sentence ("the walk carries no attempt cap — its bound is the list itself") — the C17 retirement statement is load-bearing for the no-contention doctrine')
if re.search(r'at[- ]most[- ]3', qsec, re.I) and not re.search(r'no attempt cap', qsec, re.I):
    bad('a 3-attempt cap is back in the registration section without the no-cap statement beside it — the cap retired there with `occupied` (C17)')
print('ok: t5 — the attempt-cap retirement holds on BOTH sections (Card-pickup zero-token for the two retired clauses, registration states the no-cap law), and the walk still never visits Executing or picks from Timeout (C17 text-round re-pin of the AC4 regression)')
PY
  checks=$((checks + 1))
fi

# The source twin must exist for C02+ to keep editing (generated-only greps
# above would pass on a stale .rulesync too — rulesync --check in t4 proves
# freshness, this proves the file itself is there).
if want t1; then
  [ -f "$SKILL_SRC" ] || fail "t1: $SKILL_SRC missing — the ported copies (C06) grep-copy THIS source"
  ok "t1: $SKILL_SRC present as the single flow authority for the ports"
fi

printf 'PASS: cf-93 C01 repo-label-filter contract (%d ok)\n' "$checks"
