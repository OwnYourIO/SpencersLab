#!/usr/bin/env bash
# pipeline-models local-default routing + provider-catalog surface suite
# (2026/2026-10-cf-58-feat-standalone-agent-merge, C06; re-pinned by
# 2026/2026-10-cf-83-refactor-strata-flash, C01).
#
# Pins chunks/C01.md: the Flash+Local combination routes to
# gpu-ai/qwen3.8-flash-next-strata (Strata default) across pipeline-models,
# pipeline-kickoff and the boards skill; qwen3.8-flash-next-q3 survives ONLY
# as the documented explicit-request alternate in the pipeline-models
# combination bullet (Q1 — never a route form, never a table row; Q2 — the
# favorited table carries exactly one gpu-ai flash-next row, keyed strata,
# its operations clause stating the peers/arena serving truth and naming the
# -strix sibling inside that clause only, Q3; D4 — the clause drops the
# SOLO-eviction claim, which describes only the legacy q3/q4 rungs in the
# outer solo set); kickoff and boards carry the pure route-id swap with zero
# q3/strix text (single-authority convention). Kept from cf-58 C06: the
# 27b+Local → q4 unless-escape, the Local-only default → q4, the four-option
# picker with the Q6 no-fifth-option veto, stale q6 mappings gone, plus the
# gpu-ai catalog presence HOLD (D5 re-base; Q4 — this ticket edits no
# catalog) and the serving-fact cross-check against the chart/gpu-ai values.
#
# AC trace (cf-83 C01): M1[AC1–AC3 pipeline-models] M2[AC1–AC3 kickoff]
# M3[catalog HOLD — DECISIONS D5] M4[AC8 serving facts] M5[AC1–AC3 boards
# routing + Model(s) stability] M6[AC5 mirrors/regen].
# cf-105 (2026-11, Priority wiring): M3 re-pinned — the two gpu-ai vLLM class
# rows (C03, additive; the HOLD checks stay byte-green) plus the shadow-free
# bar for the peer wire name (R3 Q5.2). NEW M7[cf-105 C04]: the board
# Priority custom field as a kickoff answer — boards roster bullet + D12
# carve-out, the card-driven kickoff priority bullet + launch-prompt value,
# the board-scoped kickoff record slot (two-question list intact), and the
# single-authority class table in pipeline-models (the 4+/background leg text
# must not leak into boards/kickoff). M7 is designed-red before C04 and
# green after; C03 dev/review run the M1..M6 subset, C04 and the final
# review run the full set (cf-83 posture).
#
# AC trace (cf-106 C02 re-pin, OQ-6/OQ-7 rulings): M1 re-pins the label to
# `Qwen Dense` and forbids it in current-state prose, adds the local-first
# blank-Model(s) default (gpu-ai/qwen3.8-27b-q4, both tiers) and the
# local-first favorited-table order; M2 keeps the option ids byte-pinned with
# the label renamed and the retired label not an option; M5 re-pins the boards
# Model(s) line and requires the temporary alias sentence there (boards is the
# alias home — no board label changes, no new option); M7 sweeps the retired
# label out of every current-state surface (dated changelog rows and the single
# boards alias excepted); M8 closes the Model(s) vocabulary at exactly the
# canonical four. M7 and M8 are red until C02 lands the rename.
#
# Re-pin note (owner ruling 2026-11-09, flash-next Strata default → q4): the
# Flash+Local combination route moves `qwen3.8-flash-next-strata` (IQ3_S) ->
# `qwen3.8-flash-next-strata-q4` (UD-Q4_K_XL) across pipeline-models,
# pipeline-kickoff and boards; the favorited row re-keys to -strata-q4 with
# its quant clause reading UD-Q4_K_XL; the guards now reject any route form
# other than -q4 (the bare -strata route string is this ruling's stale form,
# the q3/q4 alternates are never route forms); q3 stays the documented
# explicit-request alternate; the M4 serving cross-check re-pins -strata-q4
# as the default. M3's provider-catalog HOLD and every other arm are
# untouched by the re-pin.
#
# cf-105-vllm-followup (2026-11-06, four-class priority amendment — supersedes
# cf-105 D6/HR2): M3 re-pinned by C01 — the vLLM class rows go 2 -> 3 (default
# row body.priority 10 -> 5; NEW qwen3.8-27b-vllm-low row 9; the shared wire
# modelID + 262144 pins carry). M7 re-pinned by C02 — the class table 3 -> 4
# rows (1-3/1, unset+4-7/5, 8-9/9, 10+/background), the favorited table gains
# the -low row, the floor prose 10 -> 5, and the single-authority absence
# guard's marker 4+ -> 10+. Red posture (cf-83): M3 red until C01's wire
# lands; M7 red until C02 — its cross-file legs are C01's (floor 5 + the three
# catalog rows) and turn green with the wire, its skills-text legs are C02's.
# M4's wire-id list is unchanged (the wire id is not new).
#
# AC trace (cf-131 C04 re-pin, rounds 1+2+3 — the 0.30 Radiance base move):
# M3 ONLY, additively — the three vLLM class rows gain the capabilities
# asserts (input [text, image] + output [text], the round-1 OQ9/R4 carry
# re-grounded on the 0.30 vision records; tools: true, the round-2 Q6
# override standing on the 0.30 stack's own 30/30 tool record — its
# TP2-only + mtp-29/30 caveats ride the runbook's on-target tool smoke, not
# this suite). The M3 vLLM-loop context assert STAYS 262144 byte-verbatim:
# the re-plan's 65536 re-pin is VOID (round-2 Q3 keep) and the round-3 Q11
# engine-cap ruling makes the axis TRUE on both sides (catalog 262144 ==
# engine --max-model-len 262144, D31). M1, M2, M4, M5, M6, M7: byte-untouched
# (the class table + floor needles + wire-id leg are the protected wiring —
# the re-scope and the base move change no class mapping). Red posture: M3 is
# red until C04's catalog edit lands (the capabilities key is absent on the
# rows until then); the other arms HOLD green across the window.
#
# cf-131 D38 amendment re-pin (2026-11-09, the vision-drop + f2 package on
# the R8/R8b ground — the owner's R8-Q1 "C — drop vision" + R8b-Q1 "C + f2",
# DECISIONS D38): M3's input deep-equal flips ['text','image'] -> ['text']
# on the three vLLM class rows — the shipped --language-model-only zeroes
# every modality and the engine refuses image inputs at validation, so the
# honest-grounding law that made the marker TRUE under vision-on forces it
# FALSE now (the marker reflects what the engine serves, never the reverse).
# Byte-stable under D38: the output leg ['text'], tools: true (tool
# parsing/serving is text-side — the round-2 Q6 override unchanged, the 3.7
# on-target smoke stays the marker's lease), the modelID/name/body.priority
# /262144 legs, every non-vLLM row, and every other arm. The 48 GB-RDNA3
# re-enable returns the "image" leg TOGETHER with the values serveArgs pair
# + the runbook marker rows (copy-back, R8b.4e).
#
# Red posture (cf-83): M1, M2 and M5 are red before the C01 dev edit — the
# sources still route Flash+Local to q3, so the strata route needles and the
# q3/strix absence guards name the missing re-route (never a harness fault).
# Inside them the q3+'explicit' alternate window and the picker/q4 pins
# HOLD across red→green. M3 is a presence HOLD: green already (cf-77 landed
# the entries) and green after — Q4 forbids catalog edits. M4 is a HOLD
# invariant pinned by the plan's verified serving facts (every id the
# contract names appears in a serving authority; green today, red the day
# routing drifts to an unserved id). M6 is HOLD now (mirrors honest) and
# re-arms red between the dev source edit and its regenerate.
# cf-105 handoff posture (2026-11-04): M3 red — the two vLLM class rows are
# absent until C03 (the q4/flash-next HOLD rows inside it stay green); M4
# red — qwen3.8-27b-vllm is not in a serving authority until C03's
# peers.vllm block lands in the gpu-ai values; M7 red — the C04 needles are
# absent until the C04 dev edit. C03 dev/review run M1..M6 (green once C03
# lands); C04 and the final review run M1..M7 (nothing designed-red after
# C04).
#
# Base discipline: no ticket-base diff remains in this suite since the cf-83
# re-pin — the cf-58 M3 delta arm and its TB/CF58_BASE read are retired
# (DECISIONS D5: self-contradictory on any post-cf-58 base, measured at
# eb8a963; the rejected alternative, a historical CF58_BASE default, would
# hide a stale ref that passes only when the env is set by accident).
#
# cf-143 C01 re-pin (2026-11-11, the vllm lane disabled commented-out — owner
# Q3): the vllm-side needles RETIRE and invert. M3: the three-qwen3.8-27b-
# vllm-row HOLD loop becomes an ABSENCE-NEB needle (no live vllm row key may
# parse out of the jsonc — the rows ride on as comments, one-edit-reversible;
# charts/vllm is the magiccodingman/vllm-radiance FORK lane, never the cf-143
# radiance engine — naming law). M4: the wire id leaves the serving-grep loop
# (grep would false-green on the comment text — the live-shape absence is
# pinned by charts/llama-swap/tests/test_vllm_disable_contract.py); M4 GAINS
# the retirement negative needle (tests/notes/vllm-runbook.sh absent while
# .agents/notes/vllm-on-target-acceptance.md lives with a cf-143 supersession
# header). M7: the peers.vllm floor leg, the vllm-catalog.js cross-file leg
# and the PM vllm class-table cells retire (C05 re-pins the class table for
# radiance in the NEW M8 arm — NOT here: M7 must be green at C01's review,
# C05 lands in wave 4). M1/M2/M5/M6: byte-untouched (nothing vllm-shaped;
# the strata/q4 route legs are Q5-proTECTED — strata lives).
# Red posture: M3's absence legs + M4's retirement needle are designed-RED
# naming C01 until the comment-out + runbook retirement land; M1, M2, M5,
# M6, M7 (minus the retired vllm legs) are HOLD-green and must stay green.
#
# Offline-deterministic: tree/parse checks only; JSONC is parsed with node
# evaluating the file as an object literal (the plan's "JSONC-tolerant"
# mandate — bare jq would choke on the comments).
#
# cf-143 C05 adds M8 (radiance catalog + class-table + priority-coherence
# legs, DECISIONS Q2/Q4/Q8 + D17/D18): designed-RED until C05 (wave 4). M8 is
# deliberately NOT in the default set — C01..C04 reviews run `bash
# tests/pipeline-models/surface.sh` bare and must PASS (chunks/C01.md AC6
# says so verbatim: "radiance legs don't exist yet — M-arm structure
# intact"); C05 and the final review run the full set explicitly:
# `bash tests/pipeline-models/surface.sh M1 M2 M3 M4 M5 M6 M7 M8`
# (cf-105's M7-before-C04 posture, re-expressed with M8 excluded from the
# default so the chunk-AC bare runs stay honest). M8's cross-file legs also
# wait on C04 (its peers.radiance hop, retired by cf-178 owner ruling D35) and
# C02 (the chart scalars/polarity comment)
# — all predecessors of C05's wave, so C05's bar is a full green.
#
# 2026-11-feat-radiance-multi-instance (C02 routing move + C05 four-lane fleet).
# C02 re-pins M1/M2/M5 (both tiers and the blank/Local-only defaults move to
# gpu-ai/qwen3.8-flash-next-radiance; explicit Qwen Dense + Local moves to
# gpu-ai/qwen3.8-27b-radiance with its accepted 502 consequence, DECISIONS D20;
# the `10+`/background leg stays qwen3.8-27b-q4, which is why M7 is untouched),
# flips M8-F from "strata stays the DEFAULT route" to the demoted-Strata shape
# (PM alternate kept, kickoff/boards single-authority BAR, lane kept served),
# re-authors M8-H from an empty-diff touch-bar into the runner-literal PAIRING
# leg with planted-drift teeth, and replaces the retired ctx-equality needle with
# the two-figure ctx axis. M9 is C05's new arm: the five-trio radiance fleet, the
# per-lane floors, the re-frozen +6 delta and the two new peers/evidence units —
# designed-RED naming C05, NOT in the default set. Every decision, the priority
# ladder's arithmetic proof included, is in tests/pipeline-models/TEST_SPEC.md.
#
# Usage:
#   bash tests/pipeline-models/surface.sh            # M1..M7 (cf-143 default)
#   bash tests/pipeline-models/surface.sh M3 M4      # subset
#   bash tests/pipeline-models/surface.sh M8         # cf-143 radiance legs (C05+)
#   bash tests/pipeline-models/surface.sh M1 M2 M3 M4 M5 M7 M8 M9   # C05 bar
# cf-205 posture (2026-12-11): the D-P14 five-tier class-lane re-rule and the
# urgency design-note shape ride M8 (M8-E re-pin + the M8-E205/M8-NOTE legs), so
# cf-205 C05's bar is `bash tests/pipeline-models/surface.sh M8 M9` on top of
# the bare M1..M7 set — M1..M7 stay green through C01..C05 (chunks/C02.md AC4
# and C03.md AC3 both run the bare suite and must see zero edits there).
# cf-205 C11 posture (2026-12-13, owner ruling D-P34 doctrine rewrite): the
# bare M1..M7 set stays green across the C11 window BY DESIGN — the two legs
# that read the pipeline-models ALIAS TABLE (the tier-table planning lineage,
# era-tolerant route:plan↔route:planning; and M1[AC4]'s window, re-anchored
# from the retired dense↔hosted adjacency onto the picker mapping) were
# re-pinned era-tolerantly in the C11 test act. The C11 designed-red lives in
# M8's new M8-E205B leg (grammar-section composed per-role tier addressing —
# red naming C11 until the doctrine rewrite lands) and in pytest's
# test_cf205_alias_trio_parity doctrine legs; M8-E205 itself was verified to
# survive the rewrite untouched (cf205-class-ok on the simulated end state).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PM_SRC=".rulesync/skills/pipeline-models/SKILL.md"
PM_GEN=".opencode/skills/pipeline-models/SKILL.md"
PK_SRC=".rulesync/skills/pipeline-kickoff/SKILL.md"
PK_GEN=".opencode/skills/pipeline-kickoff/SKILL.md"
BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
CAT=".opencode/opencode.jsonc"
# cf-205 C05 deliverable 5 (the urgency design note) — graded by the M8 arm,
# not by a bare run, exactly like the rest of the radiance/priority legs.
CF205_NOTE=".agents/notes/2026-12-11-cf-205-urgency-tier-design-note.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/pipeline-models-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# C04's split moved sections VERBATIM out of the boards body into references/,
# leaving a heading plus a one-line pointer where each was. Section-scoped pins
# here read the skill as a loaded skill presents it: the body with each
# reference section spliced back under its stub heading (### re-levelled to ##,
# preambles dropped, nothing invented). A strict superset of the body: pins for
# sections that never moved read byte-identical text, and the splice is a
# byte-identical no-op on a tree where the split never happened (the D89 recon
# base today). Splicing, not concatenating: extractors take the FIRST heading
# match, so a plain concat would read the pointer stub and miss the contract.
# The same helper the agent-board-coord rulesync-surface suite carries — kept
# byte-identical there and here rather than imported, so the suites drift
# loudly instead of coupling.
skill_doc() { # skill_doc <skill-dir> <out-file>
  python3 - "$1" <<'PY' > "$2"
import re, sys
from pathlib import Path
d = Path(sys.argv[1])
text = (d / "SKILL.md").read_text(encoding="utf-8")
sections = {}
rdir = d / "references"
if rdir.is_dir():
    for f in sorted(rdir.glob("*.md")):
        parts = re.split(r"(?m)^###[ \t]+([^\n]+?)[ \t]*$", f.read_text(encoding="utf-8"))
        for i in range(1, len(parts) - 1, 2):
            sections[parts[i].strip()] = parts[i + 1]
# Section boundaries are headings AFTER the closing frontmatter fence, so a YAML
# comment can never read as one.
start = text.index("\n---\n", 4) + 5 if text.startswith("---\n") else 0
marks = [start + m.start() for m in re.finditer(r"(?m)^#{1,6}[ \t]+\S.*$", text[start:])] + [len(text)]
out = [text[:marks[0]]]
for i in range(len(marks) - 1):
    seg = text[marks[i]:marks[i + 1]]
    head, _, rest = seg.partition("\n")
    title = re.sub(r"^#{1,6}[ \t]+", "", head).strip()
    para = [l for l in rest.split("\n") if l.strip()]
    if title in sections and len(para) == 1 and "](references/" in para[0]:
        out.append(head + "\n" + sections[title].rstrip("\n") + "\n\n")
    else:
        out.append(seg)
sys.stdout.write("".join(out))
PY
}
BOARDS_SRC_DOC="$TMP/boards-src.doc.md"
BOARDS_GEN_DOC="$TMP/boards-gen.doc.md"
skill_doc "$(dirname "$BD_SRC")" "$BOARDS_SRC_DOC"
skill_doc "$(dirname "$BD_GEN")" "$BOARDS_GEN_DOC"

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["m$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^m([1-9]|1[0-5])$ ]] || fail "unknown check id '$a' (expected M1..M15)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Whitespace- and case-tolerant phrase bar (prose wraps mid-phrase; a
# line-bound grep false-reds on a rewrap of an otherwise intact semantic).
# Words are escaped individually and re-joined on \s+: re.escape of the
# whole needle first leaves a backslash before each space that the \s+
# join cannot clear.
phrased() {
  python3 -c '
import re, sys
needle, path = sys.argv[1], sys.argv[2]
rx = r"\s+".join(re.escape(t) for t in needle.lower().split())
text = re.sub(r"\s+", " ", open(path).read()).lower()
sys.exit(0 if re.search(rx, text) else 1)
' "$1" "$2"
}

# --- shared helpers -------------------------------------------------------------

cat >"$TMP/win.py" <<'PY'
# Co-location window (rulesync-surface.sh convention): the routing needles
# must read as one passage, not as scattered file-wide hits. Whitespace is
# collapsed first: prose wraps, and a needle must not fail on a line break
# mid-phrase (all current callers are single-line-safe, so this only ever
# ADDS matches — no existing check changes state).
import re, sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = re.sub(r"\s+", " ", open(path).read())
if ci:
    text = text.lower(); needles = [re.sub(r"\s+", " ", n).lower() for n in needles]
pts = []
for n in needles:
    start, found = 0, 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'missing needle: {n}'); sys.exit(1)
pts.sort()
need = len(set(needles))
cnt, have, best, left = {}, 0, None, 0
for right, (p, n) in enumerate(pts):
    cnt[n] = cnt.get(n, 0) + 1
    if cnt[n] == 1:
        have += 1
    while have == need:
        s = p - pts[left][0]
        if best is None or s < best:
            best = s
        cnt[pts[left][1]] -= 1
        if cnt[pts[left][1]] == 0:
            have -= 1
        left += 1
if best is None or best > span:
    print(f'no window of {span} chars covers all needles (min span {best})'); sys.exit(1)
PY

cat >"$TMP/pairsync.py" <<'PY'
# Source<->generated honesty for skill pairs (parsed frontmatter + verbatim
# body), the coord-inwork convention.
import re, sys, yaml
src, gen = sys.argv[1], sys.argv[2]

def parts(path):
    text = open(path).read()
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
    assert m, f"{path}: no parsable frontmatter"
    return yaml.safe_load(m.group(1)), m.group(2).strip("\n") + "\n"

f1, b1 = parts(src); f2, b2 = parts(gen)
n = lambda f: {k: f.get(k) for k in ("name", "description", "metadata", "disable-model-invocation")}
if b1 != b2:
    print("body drift between source and generated mirror"); sys.exit(1)
if n(f1) != n(f2):
    print("frontmatter drift between source and generated mirror"); sys.exit(1)
PY

# --- M1: pipeline-models local-mapping contracts (AC1–AC3) -----------------------
if want m1; then
  for f in "$PM_SRC" "$PM_GEN"; do
    [ -f "$f" ] || fail "M1[AC1]: $f missing"
    # The picker option set stays FOUR (no fifth option) — cf-106 C02 renames
    # the middle label `Qwen 27b` -> `Qwen Dense` (a vocabulary change: no
    # model id carries "Dense"), so the needle moves with the label while the
    # veto and the id rows below HOLD.
    python3 "$TMP/win.py" "$f" 400 'Qwen Large' 'Qwen Dense' 'Qwen Flash' 'Local' \
      || fail "M1[AC1,AC3 cf-106 C02]: $f lost the four-option picker line (the option set stays Qwen Large / Qwen Dense / Qwen Flash / Local — no fifth option; Qwen Dense replaces Qwen 27b by the cf-106 OQ-6 ruling — red before C02 lands the rename)"
    if grep -nE 'Qwen Large.*Qwen (27b|Dense).*Qwen Flash.*Local' "$f" | grep -q 'Flash Next'; then
      fail "M1[AC1]: a picker option line gained 'Flash Next' — Q6 vetoed a fifth option; the combination of the two existing checks is the whole mechanism"
    fi
    grep -qE 'Qwen 27b' "$f" \
      && fail "M1[AC1 cf-106 C02]: $f still names the retired vocabulary label 'Qwen 27b' in current-state prose — C02 renames it to Qwen Dense (the transition ALIAS sentence is the only sanctioned survivor, and it lives in the boards skill, not here)"
    # 27b + Local → the q27 radiance lane (2026-11-feat-radiance-multi-instance
    # D20 supersedes the cf-83/cf-106 `gpu-ai/qwen3.8-27b-q4` route: the owner
    # chose "everything → radiance[-family]" over the 502-trap recommendation).
    # The unless-escape rides the new row.
    grep -qF 'gpu-ai/qwen3.8-27b-radiance' "$f" \
      || fail "M1[AC1 re-pinned cf-radiance C02/D20]: $f never routes Qwen Dense + Local to gpu-ai/qwen3.8-27b-radiance (owner ruling 2026-11-22 D20 — red until C02 lands the row move)"
    python3 "$TMP/win.py" --ci "$f" 400 'qwen3.8-27b-radiance' 'unless' \
      || fail "M1[AC1 re-pinned cf-radiance C02/D20]: $f's Dense+Local route lacks the 'unless another quant is requested' escape clause"
    # The accepted consequence must sit beside the route (chunk AC1 verbatim
    # requirement): the lane rests at replicas 0 and answers 502-loud until a
    # manual scale-up — accepted at ruling time, recorded so nobody refiles it.
    python3 "$TMP/win.py" --ci "$f" 700 'qwen3.8-27b-radiance' '502' \
      || fail "M1[AC1 re-pinned cf-radiance C02/D20]: $f routes Dense+Local to gpu-ai/qwen3.8-27b-radiance without the accepted-consequence sentence (the lane rests at replicas 0, so the route answers 502-loud until a manual scale-up — D20 records it as accepted, not a bug)"
    # Stale-route bar (word-boundary-safe by the trailing ' unless'): the
    # pre-D20 Dense+Local row must be gone from current-state prose.
    phrased 'gpu-ai/qwen3.8-27b-q4 unless' "$f" \
      && fail "M1[AC1 re-pinned cf-radiance C02/D20]: $f still routes Qwen Dense + Local to gpu-ai/qwen3.8-27b-q4 — D20 moved the explicit Dense+Local row to gpu-ai/qwen3.8-27b-radiance (the 27b-q4 id survives ONLY as the class table's 10+/background leg, which carries no 'unless' clause)"
    # Flash+Local combination rule, pinned verbatim (cf-83 re-pin: same
    # phrases, new route)
    grep -qF 'assume Qwen Flash Next' "$f" \
      || fail "M1[AC1]: $f lacks the combination rule's pinned phrasing 'assume Qwen Flash Next' (cf-83 keeps the phrase — red only if dev deleted it)"
    grep -qF 'gpu-ai/qwen3.8-flash-next-tp2' "$f" \
      || fail "M1[AC1 re-pinned AD-437 C20]: $f never routes Flash+Local to gpu-ai/qwen3.8-flash-next-tp2 (the Flash+Local default moves to the radiance lane — DECISIONS D4/D16)"
    grep -qF 'There is no plain-flash local route' "$f" \
      || fail "M1[AC1]: $f lacks the pinned 'There is no plain-flash local route.' clause (cf-83 keeps this phrase too)"
    # AC1 absence guard pins the ROUTE FORM, not the bare id: strata-q4 and q3
    # legitimately survive as documented alternates (the cf-radiance re-pin
    # keeps strata as ONE alternate sentence), so only a routed string is stale.
    grep -qF 'assume Qwen Flash Next: `gpu-ai/qwen3.8-flash-next-strata`' "$f" \
      && fail "M1[AC1]: $f still carries the pre-ruling route string 'assume Qwen Flash Next: gpu-ai/qwen3.8-flash-next-strata' — the owner ruling 2026-11-09 re-keyed the default to -strata-q4, and 2026-11-22 (D4/D16) moved it again to -radiance"
    grep -qF 'assume Qwen Flash Next: `gpu-ai/qwen3.8-flash-next-strata-q4`' "$f" \
      && fail "M1[AC1 re-pinned cf-radiance C02]: $f still ROUTES Flash+Local to gpu-ai/qwen3.8-flash-next-strata-q4 — the 2026-11-22 ruling moves the default to gpu-ai/qwen3.8-flash-next-radiance; strata-q4 survives as the documented ALTERNATE sentence, never as the route string"
    # AC2 documented-alternate (pipeline-models only, PM pair only): the
    # alternate sentence must co-locate q3 with its explicit-request escape —
    # windowed, not bare grep, so a stray mention elsewhere cannot satisfy it.
    python3 "$TMP/win.py" --ci "$f" 300 'qwen3.8-flash-next-q3' 'explicit' \
      || fail "M1[AC2]: $f no longer documents qwen3.8-flash-next-q3 as the explicit-request alternate in the combination bullet (cf-83 Q1)"
    # cf-radiance C02: strata-q4 keeps exactly one survivor slot here, in the
    # same documented-alternate shape (it leaves the DEFAULT tables everywhere
    # else — the M8-F flip pins that).
    python3 "$TMP/win.py" --ci "$f" 300 'qwen3.8-flash-next-strata-q4' 'alternate' \
      || fail "M1[AC1 re-pinned cf-radiance C02]: $f no longer documents qwen3.8-flash-next-strata-q4 as an alternate in the combination bullet (the 2026-11-22 move demotes the Strata default to ONE documented alternate — it does not delete it)"
    # Blank Model(s) / Local-only is INHERIT, not an id (cf-178 C04, ruling 8 +
    # D35c): the fleet default has no dedicated route alias, so the blank answer
    # passes no `model` and the provider config resolves it. The superseded
    # needle demanded the literal gpu-ai/qwen3.8-flash-next-radiance beside
    # "no model" — that id's own route lost its provider at D35, so the needle
    # was pinning the retired shape, and AC1/R1 forbid an id here anyway.
    python3 "$TMP/win.py" --ci "$f" 300 'no model' 'inherit' \
      || fail "M1[AC1 re-pinned cf-178 C04]: $f's Local-only/blank default is not the inherit rule (blank Model(s) must say pass no \`model\` + inherit; D35 retired the dedicated fleet-default hop, so no id may stand there)"
    # stale q6 mappings removed outright
    grep -qF 'qwen3.8-flash-q6' "$f" && fail "M1[AC1]: $f still references qwen3.8-flash-q6 — C06 drops it outright, not as a fallback"
    grep -qF '27b → `gpu-ai/qwen3.8-27b-q6`' "$f" && fail "M1[AC1]: $f still maps 27b to q6 as the default route"
    grep -qF 'basename + `-q6`' "$f" && fail "M1[AC1]: $f still states the basename + -q6 assumption rule (stale after the q4 re-cut)"
    # favorited-models table (cf-83 Q2: exactly one gpu-ai flash-next row,
    # keyed strata, replacing the q3 row)
    # Tier table (chunk AC1's first sentence, checked structurally): the two
    # DEFAULT-model rows — planning and code — must both carry the radiance
    # lane. The FINAL-review row names the run's planning-tier model, not a
    # literal, so it is excluded by construction.
    # Tier table (chunk AC1's first sentence, checked structurally). C04's prose
    # replaced the per-role default table with the Routes table, so the two
    # DEFAULT-model tiers are rows there rather than two `agent-*` rows. The
    # ruling this leg pins is unchanged: the owner's "for everything" means
    # planning and code resolve to the same served lane. cf-205 C11 era re-pin
    # (owner ruling D-P34, 2026-12-13): the planning lineage moves from the
    # retired `route:planning` to the grammar base `route:plan` (chunks/C11.md
    # Tasks-2: superseded, same lane same `xhigh` byte), so the key is read
    # era-tolerantly — the bare M1..M7 set holds green across the rewrite
    # window, and the same served-lane law grades both eras. Asserting the id
    # here is locality-legal — pipeline-models is the ONE file AC1 allows an id in.
    if ! python3 - "$f" <<'PY'
import re, sys
import yaml
rows = {}
for line in open(sys.argv[1], encoding="utf8").read().splitlines():
    m = re.match(r"^\|\s*`(route:[a-z-]+)`\s*\|(.*)$", line)
    if m:
        rows[m.group(1)] = m.group(2)
plan_key = "route:plan" if "route:plan" in rows else "route:planning"  # D-P34 supersession, dated 2026-12-13
missing = [r for r in (plan_key, "route:code") if r not in rows]
if missing:
    print("routes table lacks " + ", ".join(missing)); sys.exit(1)
# [cf-205 C13, dated 2026-12-13: the sanctioned id is READ from the chart, not spelled.
# D-P42 moved the planning-lineage and code rows off the long-context lane onto the
# flash TP1 leg, and a lane re-pin moves again; what this leg owns is the owner's
# "for everything" ruling — both rows resolve to ONE and the SAME flash-pack backend,
# which is the same lane the chart pins them on.]
cfg = yaml.safe_load(open("charts/litellm/values.yaml", encoding="utf8"))["config"]
# [AD-437 ROUND-3 C16 re-pin, dated: F4 moved the grammar rows to the impl
# class with the route names riding model_group_alias (DECISIONS :52) — the
# engine read resolves route -> alias target -> group. The two pinned cells'
# law is unchanged: the id is still READ from the chart, never recalled.]
_groups = {str(e.get("model_name")): str((e.get("litellm_params") or {}).get("model", "")).rsplit("/", 1)[-1]
           for e in cfg["model_list"]
           if re.match(r"^(?:impl:)?route:", str(e.get("model_name", "")))}
_alias = {str(k): (v.get("model") if isinstance(v, dict) else v)
          for k, v in ((cfg.get("router_settings") or {}).get("model_group_alias") or {}).items()}
served = {k: _groups.get(v) for k, v in _alias.items() if k.startswith("route:")}
# pre-F4 shape: route names were the groups themselves
served.update((k, v) for k, v in _groups.items() if k.startswith("route:"))
want = {k: served.get(k) for k in (plan_key, "route:code")}
if None in want.values():
    print("chart pins no engine for " + ", ".join(k for k, v in want.items() if v is None)); sys.exit(1)
if len(set(want.values())) > 1:
    print(f"the chart splits the two default-model rows: {want} — D4/D16 'for everything' is ONE lane"); sys.exit(1)
served_id = want[plan_key]
bad = [r for r in (plan_key, "route:code") if f"gpu-ai/{served_id}" not in rows[r]]
if bad:
    print(f"default-tier routes do not name the engine the chart pins ({served_id}): " + ", ".join(bad)); sys.exit(1)
PY
    then fail "M1[AC1 re-pinned cf-178 C04 + cf-205 C11/D-P34, backend read cf-205 C13/D-P42]: $f's routes table does not put the engine the chart pins on BOTH default-model routes (the planning-lineage row — route:plan in the grammar era, route:planning before C11 — plus route:code; the owner's 'for everything' ruling, DECISIONS D4/D16; the id is read from charts/litellm/values.yaml so a lane retarget moves no needle here)"; fi
    # The provider-posture sentence still describing the default as the local
    # DENSE route is stale prose about the very row C02 moves.
    phrased 'the local dense route for both tiers' "$f" \
      && fail "M1[AC1 cf-radiance C02]: $f still calls the blank-Model(s) answer 'the local dense route for both tiers' — C02 re-words the posture sentence for the radiance MoE lane"
    # cf-205 C15 era re-anchor (2026-12-14, owner ruling D-P47, chunks/C15.md
    # Tests-3): the favorited row's PROVIDER cell follows the pick-id law —
    # `gpu-ai` pre-T1, `gpu-llama` once the flip moves the row's provider (the
    # client pick becomes gpu-llama/<id>). The ROW, its id and its clauses are the
    # law; the provider cell is era data — the pair reads keep this green across
    # the flip window without weakening anything (the row must exist EXACTLY once
    # for the strix leg below to hold its single-home law).
    grep -qE '\| `(gpu-ai|gpu-llama)` \| `qwen3.8-flash-next-strata-q4` \|' "$f" \
      || fail "M1[AC3, provider-pair re-anchored cf-205 C15/D-P47]: $f's favorited table has no row keyed qwen3.8-flash-next-strata-q4 under gpu-ai (pre-T1) or gpu-llama (post-flip) — a q3 or plain-strata row is stale (owner ruling 2026-11-09 re-keys the row)"
    python3 "$TMP/win.py" --ci "$f" 400 'qwen3.8-flash-next-strata' 'peers' 'arena' \
      || fail "M1[AC3]: $f's strata row lacks the peers/arena operations clause (dedicated Strata pod through the outer llama-swap peers seam; the IQ3_S arena pin makes cold start minutes-long — the serving truth D4 records)"
    # Inverted from the cf-58 q3+solo window: a peer-served model is invisible
    # to the outer matrix's SOLO-eviction semantics, so that claim may no
    # longer sit on the default route's row (D4 — it describes only the
    # legacy q3/q4 solo-set rungs).
    grep -E '\| `(gpu-ai|gpu-llama)` \| `qwen3.8-flash-next-strata-q4` \|' "$f" | grep -qiF 'solo' \
      && fail "M1[AC3]: the strata-q4 row still claims SOLO/matrix eviction — the clause must be the peers/arena one (cf-83 D4)"
    # cf-radiance C02: the inventory rows keep their ids but not the DEFAULT
    # claims. The Strata row loses "the Flash+Local default" prose; the radiance
    # row loses "opt-in for now" (it IS the default now, D16/D27).
    grep -E '\| `(gpu-ai|gpu-llama)` \| `qwen3.8-flash-next-strata-q4` \|' "$f" | grep -qiE 'flash\+local (default|combo)' \
      && fail "M1[AC1 cf-radiance C02]: $f's strata-q4 favorited row still calls it the Flash+Local default/combo route — 2026-11-22 moves that default to the radiance lane; the row keeps its serving prose, drops the default claim"
    grep -F '| `gpu-ai` | `qwen3.8-flash-next-radiance` |' "$f" | grep -qiF 'opt-in for now' \
      && fail "M1[AC1 cf-radiance C02]: $f's radiance favorited row still says 'opt-in for now' — the lane is the runner default since the 2026-11-22 ruling (D16)"
    # The q27 row keeps its NEVER-default + 502-idle law verbatim (chunk AC6) —
    # presence, not absence — and its runner-literal sentence must re-attribute
    # to radiance (it used to say the runner literal stays 27b-q4).
    python3 "$TMP/win.py" --ci "$f" 900 'qwen3.8-27b-radiance' 'never a default' \
      || fail "M1[AC6 cf-radiance C02]: $f's q27-radiance row lost its 'NEVER a default route' sentence (the parked-lane law survives the routing move intact)"
    phrased 'runner-model literal stay fn/27b-q4' "$f" \
      && fail "M1[AC6 cf-radiance C02]: $f still attributes the runner-model literal to fn/27b-q4 in the q27 row — the 2026-11-22 ruling moves the runner to gpu-ai/qwen3.8-flash-next-radiance (D16), so the sentence re-attributes"
    python3 "$TMP/win.py" --ci "$f" 900 'runner' 'qwen3.8-flash-next-radiance' \
      || fail "M1[AC6 cf-radiance C02]: $f never re-attributes the runner-model literal to gpu-ai/qwen3.8-flash-next-radiance (the D16 move must be stated in current-state prose, not just in the tier table)"
    grep -qF '| `qwen3.8-flash-next-q3`' "$f" \
      && fail "M1[AC2]: $f still carries a favorited row keyed qwen3.8-flash-next-q3 — q3's alternate status is rule text, never a table row (Q2; red before C01)"
    # Q3: the -strix sibling is named inside the strata row's operations
    # clause ONLY — never as a row, never in route syntax, never elsewhere.
    grep -qF 'gpu-ai/qwen3.8-flash-next-strata-strix' "$f" \
      && fail "M1[AC3]: $f gives -strix the gpu-ai/ route form — strix is never agent-routable (Q3/D7)"
    grep -F 'strix' "$f" | grep -Ev '\| `(gpu-ai|gpu-llama)` \| `qwen3.8-flash-next-strata-q4` \|' | grep -q . \
      && fail "M1[AC3]: $f names strix outside the strata-q4 row's operations clause (Q3: that clause is strix's one location; C15 note: the row's provider cell moves gpu-ai -> gpu-llama at T1, the strix sibling string stays gpu-ai-prefixed history — D-P45 historical-surface posture, a re-prefix there would red the bar two lines above)"
    # [AD-437 m1 re-freeze, dated: the C06-era positive q6-alternate needle died
    # with the card's drops — the 27b-q6 row left the doc with the q6 family.
    # Re-anchored onto the SHIPPED C07 alternate posture: the combination
    # bullet now names the alternate set as NONE LIVE (the strata/q3 ids left
    # the provider maps with the C04 prune), windowed so the sentence reads as
    # one passage.]
    python3 "$TMP/win.py" --ci "$f" 300 'documented alternates' 'none live' \
      || fail "M1[AC1 re-pinned AD-437 C07]: $f's combination bullet lost the shipped alternate posture ('Documented alternates … none live') — the C04 prune emptied the alternate set, and the sentence must say so"
    # cf-106 C02 (OQ-7 ruling, ask 10): the ROUTING default flips local-first —
    # a blank Model(s) resolves to the dense local route for BOTH tiers, and
    # openrouter becomes the documented explicit-choice/fallback provider.
    # cf-radiance C02 re-cuts the blank-Model(s) default: both tiers resolve to
    # the local radiance MoE lane (the D4/D16 "for everything" ruling).
    # cf-178 C04 re-pin (ruling 8 + D35c): the BLANK Model(s) answer is no
    # longer an id at all — the fleet default has no dedicated route alias, so a
    # blank card inherits and the provider config resolves it. The old needle
    # demanded the retired public id beside the blank case, and that id now has
    # no provider, so the needle was pinning a shape the owner retired.
    python3 "$TMP/win.py" --ci "$f" 300 'blank model(s)' 'inherit' 'dedicated route alias' \
      || fail "M1[AC4 re-pinned cf-178 C04]: $f does not state the blank Model(s) answer as inherit with no dedicated route alias (D35c: the fleet default lost its hop, so a blank card passes no \`model\`)"
    python3 "$TMP/win.py" --ci "$f" 700 'blank model(s)' 'inherit' 'both tiers' \
      || fail "M1[AC4 re-pinned cf-178 C04]: $f does not say the inherit answer covers BOTH tiers (the 'for everything' ruling now reads: blank inherits for planning and code alike)"
    python3 "$TMP/win.py" --ci "$f" 700 'gpu-ai' 'default' 'openrouter' 'fallback' \
      || fail "M1[AC4 cf-106 C02]: $f never states the local-first provider posture (gpu-ai is the default, openrouter the documented explicit-choice/fallback) — unchanged by C04 (the lane moves, the posture stands)"
    # An explicit Qwen Dense check WITHOUT Local still routes openrouter — the
    # flip changes the default, not the label's own mapping (chunk AC4).
    # Window 500 -> 600 (cf-178 C04): the mapping itself is unchanged and still
    # asserted by co-location; C04's routes table inserted lines between the
    # dense row and the hosted row, pushing the pair just past the old span.
    # cf-205 C11 NEEDLE-SET RE-ANCHOR (owner ruling D-P34, dated 2026-12-13 —
    # a re-anchor, not a widening): the old pair ('dense' + 'openrouter/qwen/
    # qwen3.8-27b') was really the PLACEMENT probe — its duty was the dense-row
    # ↔ hosted-row adjacency (span 594 of 600; a cf-205 row inserted between
    # them measured 3736 and reddened the bare suite, which is how the C04/C07
    # rows came to land ABOVE route:dense-local). D-P34 retires the dense row
    # itself, so the pair's C11-shape minimum span measures 4647 (test-session
    # sim, 2026-12-13) — the adjacency is gone BY RULING. Placement moved to
    # charts/litellm/tests/test_alias_surface.py::test_cf205_alias_trio_parity
    # (grammar rows strictly above `(hosted)`, owner role order, census +
    # dated retirement ledger, rung-vs-render). This window now pins what it
    # always also pinned — the Qwen Dense → qwen3.8-27b picker mapping — at
    # its own home, the size-order list in Kickoff picker mapping (measured
    # min span 19 chars in BOTH eras; the 600 window size is kept untouched).
    python3 "$TMP/win.py" --ci "$f" 600 'Qwen Dense' 'qwen/qwen3.8-27b' \
      || fail "M1[AC4 cf-106 C02, needle-set re-anchored cf-205 C11/D-P34]: $f no longer pairs Qwen Dense with qwen/qwen3.8-27b in one passage — the picker mapping itself is untouched by C11 (only the alias table's dense row retired with a date), so this red means the mapping moved or a label changed"
    # Teeth: strip every line naming the picker id from a copy — the window
    # must close (the pair is load-bearing, not an always-pass co-location).
    grep -vF 'qwen/qwen3.8-27b' "$f" >"$TMP/m1-window-stripped.md"
    python3 "$TMP/win.py" --ci "$TMP/m1-window-stripped.md" 600 'Qwen Dense' 'qwen/qwen3.8-27b' >/dev/null 2>&1 \
      && fail "M1[AC4 cf-205 C11 teeth]: a copy stripped of every qwen/qwen3.8-27b line still passes the window — the re-anchored needle is inert"
    # Favorited-models table order (cf-106 C02, OQ-7): local rows FIRST, ids and
    # verification notes unchanged — the re-order IS the posture, so it is
    # pinned structurally (first gpu-ai/gpu-moe row precedes the first
    # openrouter row) instead of by prose.
    if ! python3 - "$f" <<'PY'
import re, sys
text = open(sys.argv[1]).read()
rows = [l for l in text.splitlines() if re.match(r"^\|\s*`(gpu-ai|gpu-moe|openrouter)`\s*\|", l)]
if not rows:
    print("no favorited-models table rows found"); sys.exit(1)
first_local = next((i for i, l in enumerate(rows) if "`gpu-ai`" in l or "`gpu-moe`" in l), None)
first_or = next((i for i, l in enumerate(rows) if "`openrouter`" in l), None)
if first_local is None or first_or is None:
    print("the favorited table lost one of the two providers"); sys.exit(1)
if first_local > first_or:
    print(f"first local row at {first_local}, first openrouter row at {first_or} — the local rows must come FIRST (OQ-7 local-first default)"); sys.exit(1)
PY
    then fail "M1[AC4 cf-106 C02]: $f's favorited-models table does not lead with the local rows (ids and verification notes unchanged — only the order moves)"; fi
  done
  ok "M1[AC1–AC4, re-pinned cf-radiance C02]: pipeline-models carries the four-option picker with Qwen Dense replacing Qwen 27b (no fifth option, no stale 27b label, stale q6 routes still gone), BOTH tier rows and the Local-only/blank defaults on gpu-ai/qwen3.8-flash-next-radiance, the D20 Dense+Local route to gpu-ai/qwen3.8-27b-radiance with its unless-escape and accepted-502 sentence, the pinned combination bullet routing Flash+Local to radiance with the strata-q4/q3 route strings gone and both ids documented as alternates, an explicit Dense check still mapping to openrouter, the favorited inventory without the stale default claims, and a favorited table that still leads with the local rows"
fi

# --- M2: pipeline-kickoff — four options, cites, strata derivation (AC1–AC3) -----
if want m2; then
  for f in "$PK_SRC" "$PK_GEN"; do
    [ -f "$f" ] || fail "M2[AC2]: $f missing"
    # the option list itself is unchanged — byte-pinned per C06 Tasks, with the
    # cf-106 C02 (OQ-6) rename of the middle label: ids byte-identical, only the
    # label moves
    for o in '`Qwen Large` — `openrouter/qwen/qwen3.8-2.4t-a95b`' \
             '`Qwen Dense` — `openrouter/qwen/qwen3.8-27b`' \
             '`Qwen Flash` — `openrouter/qwen/qwen3.8-flash`'; do
      grep -qF "$o" "$f" || fail "M2[AC2 cf-106 C02]: $f lost the pinned option '$o' (option set UNCHANGED apart from the Qwen Dense rename — red before C02 lands the label)"
    done
    grep -qF '`Local (gpu-ai)`' "$f" || fail "M2[AC2]: $f lost the Local option"
    grep -qF '`Qwen Flash Next`' "$f" && fail "M2[AC2]: $f gained a 'Qwen Flash Next' option — Q6 veto"
    grep -qF '`Qwen 27b`' "$f" && fail "M2[AC1,AC3 cf-106 C02]: $f still offers the retired 'Qwen 27b' label — the picker's only dense row must read Qwen Dense (OQ-6)"
    grep -qF 'pipeline-models' "$f" || fail "M2[AC2]: $f no longer cites pipeline-models as the mapping authority"
    # Derivation reads as the Kickoff picker mapping CITATION + the inherit case
    # (cf-267 C02 re-pin, 2026-12-14: the route:flash-local / route:dense-local
    # aliases retired 2026-12-13, D-P34, and C02 removed those literals from
    # this file by ruling — the superseded needle positively pinned the retired
    # shape). ids and rules live in pipeline-models alone; this file cites the
    # mapping section. Co-windowed so the citation and the inherit case read as
    # one derivation passage rather than scattered hits (min span 547 B at the
    # re-pin; the window keeps the era's ~600).
    python3 "$TMP/win.py" --ci "$f" 600 'kickoff picker mapping' 'inherit' \
      || fail "M2[AC2 re-pinned cf-267 C02]: $f's derivation does not carry the Kickoff picker mapping citation beside the inherit case (blank Model(s) → pass no \`model\`; the combos route through pipeline-models' picker-mapping rules, the aliases retired 2026-12-13 D-P34) — pipeline-models owns the ids and the rules, this file cites them"
    # Locality teeth (AC1/R1 law, asserted here so this arm cannot drift back to
    # the retired shape unnoticed): a served-id literal on the kickoff pair is a
    # second authority, which is what R1 exists to prevent.
    grep -qF 'gpu-ai/qwen3.8-' "$f" \
      && fail "M2[AC1 cf-178 C04]: $f carries a gpu-ai/qwen3.8- id literal — the derivation must name the alias route, ids belong to pipeline-models only"
    # Single-authority bars, radiance era: the alternates and the retired
    # default ids live in pipeline-models only. strata-q4 was the route until
    # 2026-11-22 and is now exactly one documented alternate sentence THERE;
    # qwen3.8-27b-q4 survives only as pipeline-models' 10+/background row.
    grep -qF 'qwen3.8-flash-next-strata-q4' "$f" \
      && fail "M2[AC1 re-pinned cf-radiance C02]: $f names gpu-ai/qwen3.8-flash-next-strata-q4 — the Strata lane is one documented alternate in the pipeline-models combination bullet (single-authority, same law as the q3 bar below)"
    grep -qF 'qwen3.8-27b-q4' "$f" \
      && fail "M2[AC1 re-pinned cf-radiance C02]: $f still defaults a Local/blank answer to gpu-ai/qwen3.8-27b-q4 — D20/D4 move every kickoff route into the radiance family; the 27b-q4 id stays ONLY in pipeline-models' 10+/background class row"
    phrased 'route both tiers to the local dense route' "$f" \
      && fail "M2[AC2 re-pinned cf-radiance C02]: $f's Local option still routes a no-model answer to 'the local dense route' — the blank default is the radiance MoE lane now"
    # Single-authority (Q1): kickoff cites pipeline-models for the quants and
    # "never restates its table" — the cf-83 change there is a pure route-id
    # swap, so zero q3 text (and zero strix text, Q3) may exist on this pair.
    grep -qF 'qwen3.8-flash-next-q3' "$f" \
      && fail "M2[AC2]: $f names qwen3.8-flash-next-q3 — the named alternate lives only in the pipeline-models bullet (red before C01)"
    grep -qF 'qwen3.8-flash-next-q4' "$f" \
      && fail "M2[AC2 owner ruling 2026-11-09]: $f names qwen3.8-flash-next-q4 as a route — the routed id is flash-next-strata-q4; named alternates live only in the pipeline-models bullet"
    grep -qF 'strix' "$f" \
      && fail "M2[AC3]: $f names strix — only the pipeline-models strata row clause may name it (Q3)"
    grep -qF 'qwen3.8-27b-q6' "$f" && fail "M2[AC2]: $f still cites qwen3.8-27b-q6 as the Local default (stale after C06)"
    grep -qF 'qwen3.8-flash-q6' "$f" && fail "M2[AC2]: $f still cites the dropped flash-q6 mapping"
  done
  ok "M2[AC1–AC3, re-pinned cf-radiance C02 + cf-267 C02]: kickoff keeps the four pinned options, cites pipeline-models, and its derivation cites the Kickoff picker mapping beside the inherit case, with no served-id, strata-q4/q3/q4/strix/27b-q4 restatement and no stale q6 claims"
fi

# --- M3: gpu-ai provider catalog — presence HOLD (DECISIONS D5 re-base) --------
# cf-83 C01 re-bases this arm: the cf-58 delta contract (exactly +2 added
# entries vs TB=$(git merge-base main HEAD) AND a tools-less q4 at that base)
# is self-contradictory once cf-58/cf-77 catalog state lives in the base
# itself — proven red-by-construction at eb8a963 ("added entries are []",
# "q4: fields other than capabilities changed"). Rejected alternative kept
# out by design: a historical CF58_BASE default — a hidden stale ref passing
# only when the env happens to be set. Under cf-83's Q4 this arm guards
# against the catalog losing or reshaping an entry a route needs: green
# before AND after the dev edit. cf-105 C03 re-pins it additively: the two
# gpu-ai vLLM class rows (D10 — same wire modelID, only body.priority
# differs) join the presence checks, and the peer wire name must stay
# shadow-free against the local llama-swap model ids (R3 Q5.2). cf-131 C04
# re-pins the vLLM loop additively: the capabilities marker (input/output —
# the round-1 OQ9/R4 carry; tools — the round-2 Q6 override) and the
# true-axis record below; cf-131 D38 re-pins the input leg to text-only
# (the owner's vision-drop ruling — see the suite header), the context
# assert itself stays byte-verbatim.
if want m3; then
  [ -f "$CAT" ] || fail "M3[HOLD]: $CAT missing"
  cat >"$TMP/catalog.js" <<'JS'
// JSONC-tolerant parse (the plan's mandate): evaluate the file as a JS object
// literal so line/block comments are legal — bare jq chokes. Presence shape
// for every id the contract routes to or documents: modelID equal to the key,
// tools capability (subagents are tool-capable by plan requirement), the
// 262144 context pin, a descriptive name.
const fs = require('fs');
function load(p) {
  const src = fs.readFileSync(p, 'utf8');
  return eval('(' + src + ')');
}
function gpuModels(o) {
  const provs = o.providerMetas || o.providers || null;
  if (!provs) throw new Error('no providers map found — re-pin the reader');
  if (!provs['gpu-ai']) throw new Error('no gpu-ai provider found');
  // cf-205 C15 era re-scope (2026-12-14, owner rulings D-P46/D-P47, chunks/C15.md
  // Tests-3/5): the HOLD rows this leg pins (qwen3.8-27b-q4 and the flash-next
  // q3/q4/strata alternates) ride the named 83 that T1 PROVIDER-MOVES into the
  // keyless gpu-llama provider. Presence is a whole-catalog law and the vllm
  // ABSENCE bar must hold across EVERY provider, so the reader unions; global id
  // uniqueness is D-P47's move-not-copy law (era-tolerant: one provider pre-flip,
  // the union reads identically).
  const merged = {};
  for (const pname of Object.keys(provs)) {
    const mm = (provs[pname] || {}).models || {};
    for (const k of Object.keys(mm)) {
      if (merged[k] && k !== "qwen3-embedding-0.6b") throw new Error(`${k}: registered in two providers — D-P47 makes catalog ids globally unique`);
      // [AD-437 REWORK ruled exception, dated: the owner-floor embedding row
      // registers under BOTH providers by ruling (DECISIONS REWORK replan, C11);
      // the union keeps the first — presence checks are provider-agnostic here.]
      if (merged[k]) { continue; }
      merged[k] = mm[k];
    }
  }
  return merged;
}
const doc = load(process.argv[2]);
const cur = gpuModels(doc);
let errs = [];
// [AD-437 M3 re-freeze, dated: the cf-143-era HOLD rows (qwen3.8-27b-q4 and the
// flash-next q3/q4/strata alternates) left the catalog with the card's drops —
// the presence contract re-anchors onto the SHIPPED end state: the four
// surviving trios with their ruled ctx figures, and the gpu-llama keep-list
// (the C15 provider's four ids, owner card Q9). The vllm absence bar and the
// global-uniqueness law stand unchanged.]
const TRIO_CTX = {
  'qwen3.8-flash-next-tp1': 262144,
  'qwen3.8-flash-next-tp2': 524288,
  'swift-qwen4-35b-tp1': 1048576,
  'swift-qwen4-35b-tp2': 1048576,
};
for (const [k, ctx] of Object.entries(TRIO_CTX)) {
  const e = cur[k];
  if (!e) { errs.push(`${k}: catalog entry missing`); continue; }
  if (e.modelID !== k) errs.push(`${k}: modelID is ${e.modelID}, want the key`);
  if (!e.capabilities || e.capabilities.tools !== true) errs.push(`${k}: capabilities.tools not true`);
  if (!e.limit || e.limit.context !== ctx) errs.push(`${k}: limit.context not ${ctx}`);
  if (!e.name) errs.push(`${k}: no descriptive name`);
}
const KEEP_LIST = ['whisper-large-v3', 'swift-spellbreaker-q6k', 'swift-flash-iq4m', 'qwen3-embedding-0.6b'];
{
  const provs = doc.providerMetas || doc.providers || {};
  const llama = Object.keys((provs['gpu-llama'] || {}).models || {}).sort();
  if (JSON.stringify(llama) !== JSON.stringify([...KEEP_LIST].sort()))
    errs.push(`gpu-llama keep-list is ${JSON.stringify(llama)}, want exactly ${JSON.stringify([...KEEP_LIST].sort())} (AD-437 C07/Q9: the map prunes with the C04-pruned llama-swap catalog)`);
}
// cf-143 C01 (owner Q3 ruling, DECISIONS D6): the vllm lane is DISABLED
// commented-out — charts/vllm is the magiccodingman/vllm-radiance FORK
// engine (NOT the cf-143 radiance engine; naming law). The three-row HOLD
// loop (cf-105 C03 + cf-105-vllm-followup C01 + cf-131 C04/D38 re-pins)
// inverts to an ABSENCE needle: no live qwen3.8-27b-vllm* row key may parse
// out of the gpu-ai provider map. The rows survive as JSONC comments for the
// locate-and-uncomment re-enable (grep cf-143 finds each site — the marker
// legs live pytest-side in charts/llama-swap/tests/test_vllm_disable_
// contract.py, AC7); the loader parse itself is the same AC5 criterion.
for (const k of ['qwen3.8-27b-vllm', 'qwen3.8-27b-vllm-urgent', 'qwen3.8-27b-vllm-low']) {
  if (cur[k]) errs.push(`${k}: still a LIVE catalog row — cf-143 C01 comments the three vllm (vllm-radiance FORK) rows out (owner Q3: disable, keep one-edit-reversible)`);
}
if (errs.length) { console.log(errs.join('; ')); process.exit(1); }
JS
  node "$TMP/catalog.js" "$CAT" \
    || fail "M3: gpu-ai catalog presence contract violated — the red names the missing/reshaped entry (HOLD rows never reshaped; the vllm rows are cf-143 C01's ABSENCE re-pin — a live row there is the disable not landed)"
  # The peer hop only works while the wire name is not also a local model id
  # (llama-swap precedence: local IDs beat unqualified peer IDs, R3 Q5.2).
  python3 - <<'PY' \
    || fail "M3: qwen3.8-27b-vllm is declared as a local llama-swap model id — it would shadow the unqualified vLLM peer (R3 Q5.2)"
import yaml

def model_ids(cfg):
    out = set((cfg or {}).get("models") or {})
    for fam, spec in ((cfg or {}).get("families") or {}).items():
        for quant, rung in ((spec or {}).get("quants") or {}).items():
            out.add((rung or {}).get("id") or f"{fam}-{quant}")
    return out

chart = yaml.safe_load(open("charts/llama-swap/values.yaml"))
svc = yaml.safe_load(open("services/gpu-ai/prod/values.yaml"))
ids = model_ids(chart.get("config") or {})
ids |= model_ids((svc.get("llama-swap") or {}).get("config") or {})
assert "qwen3.8-27b-vllm" not in ids, "qwen3.8-27b-vllm is a local model id in the chart or gpu-ai overlay config"
PY
  ok "M3: catalog parses; the four surviving trios declare tools + their ruled ctx (262144/524288/1048576/1048576, AD-437 re-anchor); gpu-llama carries exactly the four keep-list ids (Q9); NO live qwen3.8-27b-vllm* row key (cf-143 C01 absence re-pin — the fork-lane rows are commented-out, one-edit-reversible per owner Q3); the peer wire name is shadow-free (R3 Q5.2)"
fi

# --- M4: serving-fact cross-check (AC8) -------------------------------------------
if want m4; then
  # cf-83 list = the ids the contract TEXT names. Current shape (post
  # 2026-11-22 rulings): the radiance defaults, the strata-q4/q3 documented
  # alternates, and qwen3.8-27b-q4 as the class table's 10+/background rung —
  # every one of them must already be served somewhere.
  # cf-143 C01: the vllm wire id LEAVES this loop — grep -F would false-green
  # on the commented-out rows' text (the disable keeps the comments for the
  # one-edit re-enable); its live-shape absence is pinned by
  # charts/llama-swap/tests/test_vllm_disable_contract.py (parse-level),
  # never by a file-wide grep.
  # cf-radiance C02 (chunk Tests, the explicit no-op guard): the ids the
  # routing move routes TO must already be served, so the list gains the two
  # radiance wire ids — gpu-ai/qwen3.8-flash-next-radiance (both tiers' default
  # + the runner) and gpu-ai/qwen3.8-27b-radiance (the D20 explicit Dense+Local
  # route). Both still appear in a serving authority — the honest id on
  # peers.radiance-long-context and the 27b id on peers.radiance-q27, both on the
  # GPU router since the cf-160 relocation (services/gpu/prod/values.yaml; the
  # gpu-ai overlay carries no radiance hop) — which is the point of the guard:
  # the routing move invents no unserved id. The two NEW lane ids this ticket
  # adds (…-tp1 / …-tp2) are C05's and are pinned in M9, not here — M4 must be
  # green at C02's review.
  # [AD-437 M4 re-freeze, dated: the card's drops retired qwen3.8-27b-q4
  # (llama.cpp background leg) and the q3 alternate from the fleet — the
  # class-lane table keeps them ONLY as the dated q27 ledger (byte-unchanged
  # history, never a routing contract), so the routed set re-anchors onto the
  # ids the shipped prose routes to: the combo lane's served id, the
  # Dense+Local raw-trio id, and the strata alternate (defined in the chart's
  # inner config, no provider map answers it as a pick).]
  for id in qwen3.8-flash-next-tp2 qwen3.8-27b-radiance \
            qwen3.8-flash-next-strata-q4; do
    if grep -qF "$id" charts/llama-swap/values.yaml || grep -qF "$id" services/gpu-ai/prod/values.yaml \
       || grep -qF "$id" services/gpu/prod/values.yaml; then
      :
    else
      fail "M4[AC8]: contract-named id '$id' is absent from all three serving authorities (charts/llama-swap/values.yaml, services/gpu-ai/prod/values.yaml, services/gpu/prod/values.yaml) — routing must never point at an unserved id (cf-160 C02: the radiance hops moved to the gpu file)"
    fi
  done
  # cf-143 C01 Tests bullet 4: the retirement negative needle — the vllm
  # runbook CONTRACT SUITE goes away with the lane while the runbook DOC
  # survives with a DORMANT supersession header (engine dormant, owner
  # circles back — header only, body untouched).
  if [ -e tests/notes/vllm-runbook.sh ]; then
    fail "M4[cf-143 C01]: tests/notes/vllm-runbook.sh still exists — the vllm (vllm-radiance fork lane) contract suite retires with its catalog rows (owner Q3/D6); git rm it and note the retirement in charts/llama-swap/tests/TEST_SPEC.md"
  fi
  if [ ! -f .agents/notes/vllm-on-target-acceptance.md ]; then
    fail "M4[cf-143 C01]: .agents/notes/vllm-on-target-acceptance.md must REMAIN (header-only supersession; the disable never deletes the runbook body — reversible-while-disabled)"
  fi
  head30=$(head -30 .agents/notes/vllm-on-target-acceptance.md)
  printf '%s' "$head30" | grep -q "cf-143" \
    || fail "M4[cf-143 C01]: the vllm runbook header carries no cf-143 supersession marker (engine dormant, owner circles back)"
  printf '%s' "$head30" | grep -qiE 'superseded' \
    || fail "M4[cf-143 C01]: the vllm runbook header lacks the word 'superseded' (the DORMANT framing of the fork lane)"
  ok "M4[AC8 + cf-143 C01, ids re-frozen AD-437]: every contract-named routed id (the combo lane's served id, the Dense+Local raw-trio id, strata-q4 as the chart-defined alternate) appears in a serving authority; the vllm-runbook suite is retired while the runbook doc lives with its cf-143 superseded header (the wire id's live-shape absence is pinned by the pytest disable contract)"
fi

# --- M5: boards skill — Model(s) line + routing clauses (AC1, AC3) --------------------
# Re-pin note (cf-178 C02, DECISIONS D18, 2026-12-06): boards carries no Model(s)
# `Default selection: Qwen Dense` and this arm does not ask for one. The owner's
# ruling removed the pre-check instruction, and `pipeline-models`' own
# blank-Model(s) answer is the Flash Next radiance lane, so that sentence
# contradicted the routing authority it cited. The arm pins the landed
# "NOTHING arrives checked" posture and treats the old literal as a defect.
if want m5; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "M5[AC2]: $f missing"
    grep -qF '`Qwen Large` | `Qwen Dense` | `Qwen Flash` | `Local`' "$f" \
      || fail "M5[AC1,AC3 cf-106 C02]: $f's Model(s) checklist option line is not 'Qwen Large | Qwen Dense | Qwen Flash | Local' — the middle label renames per the cf-106 OQ-6 ruling (still exactly four options; red before C02 lands the rename)"
    # DECISIONS D18 (cf-178 C02, on the owner's ruling): the pre-check
    # instruction is GONE. The rule provisions four UNCHECKED options and the
    # blank-Model(s) route is `pipeline-models`' own answer (the Flash Next
    # radiance lane), so the sentence this arm used to require contradicted the
    # very routing authority it cited. The arm now pins the landed posture and
    # REJECTS the retired default-check literal.
    grep -qF 'NOTHING arrives checked' "$f" \
      || fail "M5[AC2, re-pinned cf-178 C02/D18]: $f's Model(s) row does not state that NOTHING arrives checked — the rule imports carry no checkItem extra, so the visible check is the human's and the blank defaults govern"
    grep -qF 'Default selection: `Qwen Dense`' "$f" \
      && fail "M5[AC2, re-pinned cf-178 C02/D18]: $f re-states the retired 'Default selection: Qwen Dense' default check — D18 removed it, and boards is not the place a default selection may be asserted"
    python3 - "$f" <<'PY' || fail "M5[AC2]: the Model(s) checklist line gained a 'Flash Next' item — the checklist gains NO option (Q6); the combination of the existing checks is the mechanism"
import sys
for l in open(sys.argv[1]):
    if 'Qwen Large' in l and 'Qwen Flash' in l and 'Next' in l:
        sys.exit(1)
PY
    # cf-106 C02 (OQ-6/OQ-12 ruling): boards is the ALIAS HOME — the current
    # board spec must say out loud that a card checked `Qwen 27b` is consumed as
    # `Qwen Dense`, mark the alias temporary, and name WHY (the planned
    # provider-catalog rename). The sentence is new, so this leg is red until
    # C02 writes it.
    if ! python3 "$TMP/win.py" --ci "$f" 700 'Qwen 27b' 'Qwen Dense' 'alias' \
      || ! python3 "$TMP/win.py" --ci "$f" 1100 'alias' 'temporar' 'rename' \
      || ! python3 "$TMP/win.py" --ci "$f" 1100 'alias' 'catalog' \
      || ! python3 "$TMP/win.py" --ci "$f" 1100 'alias' 'retire'; then
      fail "M5[AC3 cf-106 C02]: $f carries no current-state alias sentence binding board-spec \`Qwen 27b\` to \`Qwen Dense\` that is marked temporary and cites the planned provider-catalog rename it retires with (OQ-6 ruling: no board label is touched, no new option — the alias is written prose; red until C02 writes it)"
    fi
    # Exactly one retired-vocabulary mention stays on the pair: the alias itself.
    # Anything else is current-state prose C02 missed.
    n27="$(grep -c 'Qwen 27b' "$f")"
    if [ "$n27" -gt 1 ]; then
      fail "M5[AC1 cf-106 C02]: $f mentions 'Qwen 27b' $n27 times — only the alias sentence may carry the retired label, every other current-state use must read Qwen Dense"
    fi
    ok "M5[AC3 cf-106 C02]: $f's only 'Qwen 27b' mention is the alias (alias sentence present, temporary-cited, and the retired label appears nowhere else)"
    # Routing-paragraph combination clauses (cf-178 C04 re-pin; cf-267 C02
    # re-pin, 2026-12-14): the combos are ROUTES here, and the Local-only answer
    # is the inherit case. The superseded needle demanded the
    # 'flash-next-radiance' + 'assume' clause, i.e. an id literal in a second
    # file — precisely the shape AC1/R1 retired (boards is id-free by design;
    # 'assume' is pipeline-models' phrasing and M1 pins it there). The cf-267
    # needle set replaces the retired alias literals (D-P34, 2026-12-13) with
    # the Kickoff picker mapping citation + the lane descriptors the combos
    # resolve to; boards stays id-free and the min span measures 254 B.
    python3 "$TMP/win.py" --ci "$f" 600 'qwen flash' 'qwen dense' 'kickoff picker mapping' 'fleet-default long-context lane' 'q27 lane' \
      || fail "M5[AC1 re-pinned cf-267 C02]: $f's routing paragraph does not resolve the Flash+Local and Dense+Local combos through the Kickoff picker mapping citation (the combinations read as the mapping citation + lane descriptors, not as id literals — the route aliases retired 2026-12-13, D-P34)"
    # Tight window (250 — re-measured at the cf-267 C02 re-pin: the q27-lane
    # row → pass no spans 227 B): the Dense+Local row, the Local-only inherit
    # case and its "pass no model" wording must be one passage, not scattered
    # mentions.
    python3 "$TMP/win.py" --ci "$f" 250 'qwen dense' 'q27 lane' 'inherit' 'pass no' \
      || fail "M5[AC1 re-pinned cf-267 C02]: $f's Local-only answer is not the inherit case beside the dense row (blank/Local-only → pass no \`model\`, per pipeline-models D35c; the Dense+Local route is the q27-lane citation now — the alias retired 2026-12-13, D-P34)"
    # Locality teeth: boards carries NO served-id literal (R1 scans it too;
    # asserted here so a re-introduced literal is named by this arm as well).
    grep -qF 'gpu-ai/qwen3.8-' "$f" \
      && fail "M5[AC1 cf-178 C04]: $f carries a gpu-ai/qwen3.8- id literal — boards cites pipeline-models, it never duplicates its ids"
    # Single-authority (Q1/Q3): boards "references it, never duplicates its
    # table" — the generic escape names no ids, so zero alternate-lane text
    # lives on this pair (strata-q4 joins the q3/strix bars now that the route
    # moved to radiance).
    grep -qF 'qwen3.8-flash-next-strata-q4' "$f" \
      && fail "M5[AC1 re-pinned cf-radiance C02]: $f names qwen3.8-flash-next-strata-q4 — the Strata alternate is documented in the pipeline-models combination bullet only (single-authority, same law as the q3 bar)"
    grep -qF 'qwen3.8-flash-next-q3' "$f" \
      && fail "M5[AC2]: $f names qwen3.8-flash-next-q3 — the named alternate lives only in the pipeline-models bullet (red before C01)"
    grep -qF 'strix' "$f" \
      && fail "M5[AC3]: $f names strix — only the pipeline-models strata row clause may name it (Q3)"
    # cf-267 C02 re-pin: same D20 ruling, citation shape — boards cites the q27
    # lane through the Kickoff picker mapping (the route:dense-local alias
    # retired 2026-12-13, D-P34) and keeps its unless-another-quant escape. The
    # id itself is pipeline-models' to carry (AC1/R1 locality: boards is id-free
    # by design). Min span measures 67 B at the re-pin.
    python3 "$TMP/win.py" --ci "$f" 400 'dense' 'local' 'q27 lane' 'unless' \
      || fail "M5[AC2 re-pinned cf-267 C02]: $f's routing paragraph lacks the Dense + Local → q27-lane unless-another-quant escape (owner ruling 2026-11-22 D20 stands; the alias retired 2026-12-13, D-P34 — the citation is the Kickoff picker mapping)"
    grep -qF 'qwen3.8-27b-q4' "$f" \
      && fail "M5[AC2 re-pinned cf-radiance C02]: $f still routes a Local answer to qwen3.8-27b-q4 — every boards route string moves into the radiance family (D4/D16/D20); the class table's background leg lives in pipeline-models alone"
    # The blank-Model(s) card default: either it names the radiance lane or it
    # cites pipeline-models for the default — both are legal readings of the
    # cite-don't-restate law, a stale 27b-q4/strata sentence is not (the plan
    # does not settle which of the two shapes boards takes: recorded as a test
    # deviation, TEST_SPEC §4, so the leg accepts either).
    if ! python3 - "$f" <<'PY'
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1]).read()).lower()
m = re.search(r"no item is checked.{0,400}", text)
if not m:
    print("no 'if NO item is checked' default sentence in the models bullet"); sys.exit(1)
win = m.group(0)
if 'radiance' not in win and 'pipeline-models' not in win:
    print(f"blank-Model(s) default names neither a radiance lane nor the pipeline-models authority: {win[:200]!r}"); sys.exit(1)
PY
    then fail "M5[AC2 re-pinned cf-radiance C02]: $f's blank-Model(s) card default resolves to nothing current (red until C02: it must name a radiance lane or cite pipeline-models)"; fi
    grep -qF 'qwen3.8-27b-q6' "$f" && fail "M5[AC2]: $f still routes only-Local to qwen3.8-27b-q6 (stale default after C06)"
  done
  ok "M5[AC1–AC3, re-pinned cf-radiance C02 + cf-178 C02/D18 + cf-267 C02]: boards Model(s) line names the canonical four with NOTHING arriving checked (no fifth, no default-check literal); the temporary alias sentence binds a live Qwen 27b check and is the retired label's only survivor on the pair; the routing paragraph carries the Kickoff-picker-mapping combination citations and the D20 Dense+Local unless-clause with no strata/q3/strix/27b-q4 restatement, and the blank-card default resolves through a radiance lane or the pipeline-models citation"
fi

# --- M6: mirror integrity + regeneration contract (AC5) ----------------------------
if want m6; then
  for p in "$PM_SRC|$PM_GEN" "$PK_SRC|$PK_GEN" "$BD_SRC|$BD_GEN"; do
    IFS='|' read -r s g <<<"$p"
    [ -f "$s" ] && [ -f "$g" ] || fail "M6[AC5]: pair incomplete ($s / $g)"
    python3 "$TMP/pairsync.py" "$s" "$g" skill \
      || fail "M6[AC5]: source/generated pair out of sync for $s — regenerate, never hand-edit .opencode/"
  done
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "M6: rulesync not resolvable — generate gate skipped with warning (c7/t14 precedent)"
    ok "M6[AC5]: three skill pairs honest; generator gate skipped with warning"
  else
    timeout 180 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "M6[AC5]: rulesync generate --check is not clean — generated surfaces stale"; }
    timeout 180 $RS generate >"$TMP/gen.log" 2>&1 || { tail -n 15 "$TMP/gen.log" >&2; fail "M6[AC5]: rulesync generate failed"; }
    before=$(git status --porcelain)
    timeout 180 $RS generate >/dev/null 2>&1 || fail "M6[AC5]: second generate failed"
    after=$(git status --porcelain)
    [ "$before" = "$after" ] || fail "M6[AC5]: the second rulesync generate is not a no-op"
    ok "M6[AC5]: three skill pairs honest; generate --check clean; second generate a no-op (via $RS)"
  fi
fi

# --- M7: cf-105 Priority wiring (C04; designed-red before the dev edit) ------
# The board's Priority NUMBER custom field becomes a first-class kickoff
# answer (D11): the boards roster gains the second field + the D12 carve-out,
# the card-driven kickoff gains the priority bullet + the launch-prompt value,
# pipeline-kickoff gains the board-scoped record slot (the live Questions list
# keeps exactly its two questions), and pipeline-models publishes the
# single-authority class table. None of the needles exists yet, so M7 reds
# naming C04; C04 is the last chunk to touch these skills, so nothing is
# designed-red after it (cf-83 posture). Checked on source AND generated twin
# (a half-regenerate cannot pass).
# Re-pin note (cf-83 precedent): C04's edits are additive at every pinned
# location — M1's pipeline-models pins and M5's boards routing pins sit
# adjacent to the new text but no pinned phrase changes, so NO M1..M6 arm
# needed a C04 re-pin (they stay byte-untouched above); the only M1..M6
# re-pins in this suite are M3's two vLLM catalog rows + shadow-free bar and
# M4's vllm wire id, both C03's (suite header, cf-105 handoff posture).
# Re-pin note (cf-105-vllm-followup C02, 2026-11-06): the four-class
# amendment supersedes cf-105 D6/HR2 cell-for-cell — the default row's cell
# 10 -> 5, a low row (8-9 / 9) joins the table, the background marker 4+ ->
# 10+, the floor prose 10 -> 5, and the favorited table gains the -low row.
# The boards/kickoff halves' NEEDLES stay byte-untouched (D6: cite-only —
# only the absence guard's marker moves, 4+ -> 10+); M3's C01 catalog
# re-pin feeds the cross-file leg below.
# cf-124 C03 RE-PIN (OQ7 → D20): the "input-only / NEVER written back" bar is
# the ban's doctrine lock and the ban is REVOKED — the arm is re-cut, not
# deleted: same bullet, same strictness, now pinning the permission (MAY write
# — own claimed card + cards this run creates) and the boundary (bulk + every
# other card still need explicit owner direction; owner-run backfill), with
# the ban phrases as rejects. Every roster needle above stays unchanged; the
# three roster-family reds elsewhere stay red with verbatim messages.
if want m7; then
  for f in "$BOARDS_SRC_DOC" "$BOARDS_GEN_DOC"; do
    [ -f "$f" ] || fail "M7[AC3]: $f missing"
    # Roster: the Custom-fields bullet names BOTH board fields, resolved by name.
    # cf-259 C04 re-pin (dated): the bullet grows to the ruled FOURTEEN-field (AD-296 C04)
    # roster (slug + Priority in full, the thirteen dropdowns by
    # CUSTOM_FIELD_SPEC reference) — the same needles, the span widened to
    # carry the grown bullet; the two fields and their resolver still lead.
    python3 "$TMP/win.py" "$f" 1200 'Sessions' 'PRs' 'list_custom_fields' \
      || fail "M7[AC3]: $f's Custom-fields bullet does not name both board fields (slug + Priority) with list_custom_fields name-resolution in one span (designed-red before C04)"
    # The D12 carve-out, re-pinned cf-259 C04 (dated): the retirement of
    # "There is no `models` custom field" is DATED inside the same span — the
    # fields exist, the Model(s) checklist stays live through the transition,
    # and the negation pairing (agent-perms A9's grep + neg12.py's law) must
    # stay readable. The 'serving-class' nature of Priority does not move.
    python3 "$TMP/win.py" --ci "$f" 1400 'Model Map' 'cf-259' \
      || fail "M7[AC3, re-pinned AD-377 C02]: $f lacks the dated cf-259 retirement of the D12 'no models custom field' carve-out in the roster span (the fields exist under the restructured names; the checklist stays live through the transition; the negation must stay readable)"
    # Retired-field roster semantics survive the re-pin.
    python3 "$TMP/win.py" --ci "$f" 400 'session' 'retired' \
      || fail "M7[AC3]: $f lost the 'legacy session field retired' roster semantic"
    # Whitespace-tolerant phrase bars (prose wraps mid-phrase; a line-bound
    # grep would false-red on a rewrap of an otherwise intact semantic).
    phrased 'no `models` custom field' "$f" \
      || fail "M7[AC3]: $f lost the 'no models custom field' roster semantic (D12)"
    # The real text reads "Nor a `pipeline` field" (D19) — the needle must be
    # a substring of that phrasing, not of the chunk's summary of it.
    phrased '`pipeline` field' "$f" \
      || fail "M7[AC3]: $f lost the 'no pipeline field' roster semantic (D19)"
    # The priority kickoff bullet, scoped to the Card-driven kickoff section.
    python3 -c '
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?m)^## Card-driven kickoff[^\n]*\n.*?(?=^## |\Z)", text, re.S)
assert m, "no Card-driven kickoff section"
open(sys.argv[2], "w").write(m.group(0))
' "$f" "$TMP/kd.md" || fail "M7[AC3]: $f has no '## Card-driven kickoff' section"
    python3 "$TMP/win.py" "$TMP/kd.md" 400 'Priority' 'string→int' 'kickoff.priority' '{raw, class}' \
      || fail "M7[AC3]: $f's Card-driven kickoff section lacks the priority bullet (Priority + string→int + kickoff.priority + {raw, class} in one span)"
    # cf-124 C03 (OQ7 → D20): the input-only/never-written-back doctrine is
    # REVOKED. M7 was that ban's lock, not a wording pin — re-cut at equal
    # strictness rather than deleted: the bar now pins the NEW permission and
    # its two boundaries, and the withdrawn ban phrases become the defect.
    python3 "$TMP/win.py" --ci "$TMP/kd.md" 700 'priority' 'may' 'card this run claims' 'cards this run creates' \
      || fail "M7[cf-124 C03 AC1/AC2 + AD-296 C04]: $f's priority bullet does not state the ban-lift permission (designed red until C04 retires the Priority field — the class input moves to the Difficulty + Effort dropdowns)"
    python3 "$TMP/win.py" --ci "$TMP/kd.md" 700 'bulk' 'explicit owner direction' \
      || fail "M7[cf-124 C03 AC2 + AD-296 C04]: $f's priority bullet lacks the boundary (the C04 retirement rewrites this leg — the class input is the dropdowns, not the Priority field) — every other card and ALL bulk board-data mutation still need explicit owner direction (the lift is a permission, not a mandate and not a sweep authorization; the ~90-card leg stays the owner-run backfill)"
    phrased 'input-only' "$f" \
      && fail "M7[cf-124 C03 AC1]: $f still calls the Priority field 'input-only' — the owner revoked that doctrine (D20); the phrase is the defect now"
    phrased 'never written back' "$f" \
      && fail "M7[cf-124 C03 AC1]: $f still bars agent writes with 'NEVER written back' — the ban sentence must be replaced by the bounded permission, in the same bullet. The roster's retired-\`session\` 'never read, never written' clause is a different sentence and must survive (C03 AC5)"
    # The launch-prompt block names the Priority value alongside the slug value.
    python3 -c '
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?m)^## Launch prompt to agent-plan[^\n]*\n.*?(?=^## |\Z)", text, re.S)
assert m, "no Launch prompt section"
open(sys.argv[2], "w").write(m.group(0))
' "$f" "$TMP/lp.md" || fail "M7[AC3]: $f has no '## Launch prompt to agent-plan' section"
    python3 "$TMP/win.py" --ci "$TMP/lp.md" 400 'Sessions' 'cardnumber' \
      || fail "M7[AC3]: $f's launch-prompt block does not name the Priority value alongside the slug value and cardNumber"
    # Single-authority guard (cite-don't-restate): the background leg's
    # literal '10+' marker is pipeline-models' text alone — a bare absence
    # grep (the contract's "grep must be empty"), the same discipline as the
    # q3/strix bars. The word "background" itself is allowed: the D12
    # carve-out sentence names the background leg without the marker.
    grep -qF '10+' "$f" \
      && fail "M7[AC4]: $f carries the literal '10+' marker — the class table's background leg lives ONLY in pipeline-models"
  done
  for f in "$PK_SRC" "$PK_GEN"; do
    [ -f "$f" ] || fail "M7[AC3]: $f missing"
    # The record slot: priority {raw, class}, scoped to board runs.
    python3 "$TMP/win.py" --ci "$f" 400 'priority' '{raw, class}' 'board' \
      || fail "M7[AC3]: $f lacks the kickoff priority {raw, class} slot scoped to board runs"
    # The live Questions list keeps exactly its two questions (slug + models)
    # — the Priority field is board-intake-only, never a live question.
    python3 -c '
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?m)^## Questions[^\n]*\n.*?(?=^## |\Z)", text, re.S)
assert m, "no Questions section"
nums = re.findall(r"(?m)^\s*\d+\.\s", m.group(0))
assert len(nums) == 2, f"the live Questions list must carry exactly two numbered questions, found {len(nums)}"
low = m.group(0).lower()
assert "slug" in low and "models" in low, "the two questions must be the slug and the models questions"
' "$f" || fail "M7[AC3]: $f's live Questions list no longer carries exactly its two questions (slug + models)"
    # Single-authority guard (kickoff half): the literal '10+' marker is
    # pipeline-models' text alone — same bare absence bar as the boards half.
    grep -qF '10+' "$f" \
      && fail "M7[AC4]: $f carries the literal '10+' marker — the class table's background leg lives ONLY in pipeline-models"
  done
  for f in "$PM_SRC" "$PM_GEN"; do
    [ -f "$f" ] || fail "M7[AC4]: $f missing"
    # The class table's BACKGROUND row is NOT vllm-shaped (it routes
    # gpu-ai/qwen3.8-27b-q4, llama.cpp — off any peer) and stands unchanged
    # across cf-143, so it stays the live M7 table leg (10+ marker included).
    # The urgent/default/low row cells, the polarity sentence and the three
    # favorited vLLM rows retired with cf-143 C01's vllm disable (suite
    # header); cf-143 C05 re-pins them for the radiance trio in M8 —
    # deliberately NOT in M7, so every review from C01 to C04 passes bare.
    python3 -c '
import re, sys
# Cells are conventionally backtick-wrapped (the plan table writes `1`-`3`);
# the contract is the cell TEXT, so match on backtick-stripped lines.
lines = [ln.replace("`", "").lower()
         for ln in open(sys.argv[1]).read().splitlines()
         if ln.lstrip().startswith("|")]
def find(cells, rx=None, must_not=()):
    for low in lines:
        if all(c.lower() in low for c in cells) and not any(b in low for b in must_not) \
           and (rx is None or re.search(rx, low)):
            return low
    return None
r3 = find(["background", "qwen3.8-27b-q4", "n/a"]) or find(["background", "qwen3.8-27b-q4", "n-a"])
assert r3, "class table: no background row (10+ / background / qwen3.8-27b-q4 / n-a)"
assert re.search(r"\b10\s*\+", r3), f"class table: background row lacks the 10+ card-Priority marker: {r3}"
' "$f" || fail "M7[AC4]: $f lacks the class table's background row leg (the cf-143-invariant row of the single-authority table)"
  done
  # Cross-file (cf-143 C01 re-pin of the cf-105 peers.vllm floor leg): the
  # vllm era is ABSENT at the live-parse level — peers.vllm gone and no live
  # charts.vllm entry (grep would false-green on the surviving comments; the
  # parsed shapes are the disable contract, chunks/C01.md AC1).
  # [2026-12-07 cf-178 owner ruling D35, dated]: the peer that held the
  # priority-wiring role at floor 5 is RETIRED, so rank 5 is empty fleet-wide and
  # M8's serving legs cite peers.radiance-q27 at floor 4 plus the honest id's sole
  # provider at its own floor 0.
  python3 -c '
import sys, yaml
svc = yaml.safe_load(open("services/gpu-ai/prod/values.yaml"))
peer = ((svc.get("llama-swap") or {}).get("config") or {}).get("peers", {})
assert "vllm" not in peer, "cf-143 C01: llama-swap.config.peers.vllm is still a LIVE key — the vllm (vllm-radiance fork lane) peer must be commented out (Q3)"
assert "vllm" not in (svc.get("charts") or {}), "cf-143 C01: charts.vllm still live — the ApplicationSet entry must be commented out"
' || fail "M7[cf-143 C01]: the vllm disable is not live-parsed-absent in services/gpu-ai/prod/values.yaml (the parse-absent vllm peer was cf-143 C01; the floor-5 peer M8 used to cite is itself retired now by cf-178 D35, so rank 5 is empty — M8's serving legs stand on peers.radiance-q27 floor 4 and the honest id's sole provider at floor 0)"
  # [AD-437 M7 re-freeze, dated: the AC5 serving needle inverts to an ABSENCE
  # re-pin — the 27b family (with its q4 llama.cpp background rung) left the
  # fleet with the card's drops, so the rung must be gone from BOTH serving
  # authorities; the class table's background row survives ONLY as the dated
  # q27 ledger, which M7[AC4] pins on the doc side.]
  grep -qF 'qwen3.8-27b-q4' charts/llama-swap/values.yaml \
    && fail "M7[AC5 re-pinned AD-437]: qwen3.8-27b-q4 is a LIVE string in charts/llama-swap/values.yaml — the 27b family left the fleet with the card's drops; the background rung serves nothing now (the class table keeps its row as dated ledger history only)"
  grep -qF 'qwen3.8-27b-q4' services/gpu-ai/prod/values.yaml \
    && fail "M7[AC5 re-pinned AD-437]: qwen3.8-27b-q4 is a LIVE string in services/gpu-ai/prod/values.yaml — the 27b family left the fleet with the card's drops; the background rung serves nothing now (the class table keeps its row as dated ledger history only)"
  ok "M7[cf-105 C04, re-pinned cf-105-vllm-followup C02, retired the vllm cells at cf-143 C01]: boards roster names both fields + the D12 carve-out with the retired semantics intact, the priority kickoff bullet and launch-prompt value are present, the kickoff slot is board-scoped with the two-question list intact, the class table's background leg lives in pipeline-models alone, the vllm era is parse-absent in the gpu-ai values, the background rung is serving-absent with its family (AD-437 re-pin), and no 10+/background leg text leaks into boards/kickoff"
fi

# --- M8: cf-143 radiance catalog + priority-coherence legs (C05; designed-red ---
# until C05 lands — wave 4. Run explicitly: `bash tests/pipeline-models/surface.sh
# M8` alongside the bare M1..M7 set at C05 review and the final review; NOT in
# the default set, so every earlier bare run stays honest (suite header, cf-143
# posture). Contract: chunks/C05.md "## Tests" — M-leg radiance re-pins (rows
# 9/5/1 higher-wins, ctx 200000 == the shipped maxModelLen — SUPERSEDED by the
# owner's 2026-11-22 catalog edit (M8-A/M8-B headers; TEST_SPEC §1) and made
# family-wide by D47, input [text,image]),
# the strata-KEEP needles (Q5 made executable), the negative peer-id bar, the
# four-surface priority coherence (catalog rows / peer floor 5 / class table +
# per-engine polarity / chart polarity comment — AC4's "one needle set... as a
# unit") — the peer-surface leg is SUPERSEDED 2026-12-07 by cf-178 owner ruling
# D35: the floor-5 hop is retired and rank 5 is empty fleet-wide, so the live
# peer floors M8 reads are peers.radiance-q27 at 4 and the honest id's sole
# provider at its own 0 —, and the retirement-footnote shape of the vllm class
# rows in the favorited table ("live-inventory convention; test needle decides
# exact shape":
# vllm ids stay named in pipeline-models prose, never as live table rows).
# Cross-file legs additionally wait on C02 (chart scalars/polarity comment) and
# C04 (peers.radiance — the hop that leg cited, retired by cf-178 D35) — both
# predecessors of C05's wave, so C05's bar is full
# green. The table legs run against SOURCE AND generated mirror (M6's pairsync
# + generate --check is the mirror-integrity extension the chunk names: a
# half-regenerate cannot pass M8 + M6 together).
if want m8; then
  [ -f "$CAT" ] || fail "M8: $CAT missing"
  cat >"$TMP/rad-catalog.js" <<'JS'
// M8-A: the radiance trio HOLD (D7 honest ids, Q2 higher-wins 9/5/1, Q8
// [text,image]). Context law, re-pinned by 2026-11-feat-radiance-multi-instance
// (TEST_SPEC §1): the owner's catalog edit (b3d7fada8, 2026-11-22, protected by
// DECISIONS D27 — "never those six context values") puts limit.context 262144
// (the trained window OpenCode budgets against) on every radiance-family row,
// while the pod SERVES --max-model-len 200000 (the radiance roster block in
// services/gpu-ai/prod/values.yaml — C03 moved lane data out of the chart).
// [2026-11-23, bug-radiance-27b-context-window D14: post-C02 every radiance lane
// serves --max-model-len 262144 PROVISIONAL (print pending — the C04 D8 receipt
// gate); 200000 is the superseded pre-C02 figure, and the divergence this
// paragraph describes has collapsed to equality (D4).]
// The cf-143 equality needle (ctx == the shipped maxModelLen) is therefore
// RETIRED BY RULING, not dropped: M8-B below pins the served scalar and the
// documented divergence instead. The wire modelID is SHARED on all three rows
// (the vllm row pattern mirrored: only body.priority differs).
const fs = require('fs');
function load(p) { return eval('(' + fs.readFileSync(p, 'utf8') + ')'); }
const o = load(process.argv[2]);
const provs = o.providerMetas || o.providers || {};
const models = (provs['gpu-ai'] || {}).models || {};
const capEq = (a, b) => Array.isArray(a) && a.length === b.length && a.every((x, i) => x === b[i]);
// Per-row context authority (cf-161 C01 Spec C, C01.md Tests "Catalog law"):
// the five radiance family rows keyed at their BASE ids, resolver stripping
// the -urgent/-low class suffixes. A single fleet constant would swallow the
// row-level figures the D27 pin protects per row — the map keeps the per-row
// wording, and an unresolvable row is an ERROR, never a default (a future
// context-diverse family joins with its OWN figure in its wave, which is how
// C04's long-context trio will land here).
// Per-row context authority (cf-161 C01 Spec C, C01.md Tests "Catalog law"):
// the surviving trio rows keyed at their BASE ids, resolver stripping the
// -urgent/-low class suffixes. A single fleet constant would swallow the
// row-level figures the D27 pin protects per row — the map keeps the per-row
// wording, and an unresolvable row is an ERROR, never a default.
// [AD-437 M8-A re-freeze, dated: the nine-trio roster left the catalog with
// the card's drops — the survivors are the four shipped trios (flash-TP1 +
// the ex-long-context TP2 + the Swift pair's TP1/TP2), ctx per the shipped
// per-row figures: 262144 / 524288 / 1048576 / 1048576.]
const CTX_BY_ROW = {
  'qwen3.8-flash-next-tp1': 262144,   // flash-TP1 trio
  'qwen3.8-flash-next-tp2': 524288,   // flash-TP2 depth trio
  'swift-qwen4-35b-tp1': 1048576,     // Swift TP1 trio
  'swift-qwen4-35b-tp2': 1048576,     // Swift TP2 trio
};
function ctxFor(k) { return CTX_BY_ROW[k.replace(/-(urgent|low)$/, '')]; }
const errs = [];
// [AD-437 M8-A re-freeze: the fn/q27 HOLD loops (9/5/1 + 8/4/0, the cf-143
// ladder) retired with their trios — the loop grades the FOUR shipped trios
// at their shipped rungs: flash-TP1 7/3/2 (the last ladder trio standing,
// D27 byte-pin), flash-TP2 3/0/0 (the ex-long-context depth lane), the Swift
// pair 1/0/0 both (the dated mirror precedent). Higher-wins polarity and the
// shared-modelID law (only body.priority differs across a trio's rows) are
// unchanged per trio.]
for (const [base, rungs] of [['qwen3.8-flash-next-tp1', [7, 3, 2]],
                             ['qwen3.8-flash-next-tp2', [3, 0, 0]],
                             ['swift-qwen4-35b-tp1', [1, 0, 0]],
                             ['swift-qwen4-35b-tp2', [1, 0, 0]]]) {
  for (const [k, prio] of [[base, rungs[1]], [base + '-urgent', rungs[0]], [base + '-low', rungs[2]]]) {
    const e = models[k];
    if (!e) { errs.push(`${k}: catalog row missing — the trio is SHIPPED (AD-437 C07); its disappearance is a regression, not a pending chunk`); continue; }
    if (e.modelID !== base)
      errs.push(`${k}: modelID is ${e.modelID}, want the shared wire value ${base} (honest-id law, the D7 pattern)`);
    const wantCtx = ctxFor(k);
    if (wantCtx === undefined)
      errs.push(`${k}: no per-row context authority in CTX_BY_ROW — a radiance-family row must resolve through its family base id (the D27 per-row pin; there is no fleet default)`);
    else if (!e.limit || e.limit.context !== wantCtx)
      errs.push(`${k}: limit.context is ${JSON.stringify((e.limit || {}).context)}, want ${wantCtx} (the owner's radiance-family catalog figure — the client budget window; the pod's served admission ceiling rides the lane's RADIANCE_MAX_MODEL_LEN, M8-B)`);
    if (!e.body || e.body.priority !== prio)
      errs.push(`${k}: body.priority is ${JSON.stringify((e.body || {}).priority)}, want ${prio} (Q2 HIGHER-WINS, per trio: ${base} ${rungs[0]}/${rungs[1]}/${rungs[2]} urgent/default/low)`);
    if (!e.name) errs.push(`${k}: no descriptive name`);
    else if (!/\((TP1|TP2|depth)/.test(e.name))
      errs.push(`${k}: name "${e.name}" does not carry the lane/topology disambiguation (the name must name the lane)`);
    const caps = e.capabilities || {};
    if (!capEq(caps.input, ['text', 'image']))
      errs.push(`${k}: capabilities.input is ${JSON.stringify(caps.input)}, want ["text","image"] (Q8 — vision tower verified in-pack RQ0)`);
    if (!capEq(caps.output, ['text']))
      errs.push(`${k}: capabilities.output is ${JSON.stringify(caps.output)}, want ["text"]`);
    if (caps.tools !== true)
      errs.push(`${k}: capabilities.tools is ${JSON.stringify(caps.tools)}, want true`);
  }
}
// [AD-437 M8-A: the C15 q27 clone loop retired with its trio — the four-trio
// loop above grades the shipped roster.]
// M8-A2 (chunks/C05.md Tests, "Catalog-shape test — live-row set =="):
// the cf-143 DELTA contract against the test-wave frozen base (captured
// 2026-11-11 from the parsed catalog). Exactly -3 vllm rows, everything
// else byte-present ("strata five-ish as today" rides this same equality;
// M3's HOLD legs keep their shape).
// cf-143 C15 RE-FREEZE — test-lane choice RECORDED HERE (chunks/C15.md T5;
// TEST_SPEC §12.15): the base gains fn's landed radiance trio
// (CF143_C15_BASE_KEYS = the frozen 86 + trio), so the delta law keeps the
// original exact-equality shape. Alternative rejected then and still
// rejected: a per-wave multi-delta law (two deltas to reason about at once
// — drift-prone in exactly the ledger style this ticket keeps paying for).
// The 86-key snapshot stays as the historical base; later bases are derived
// from it, never re-captured from the live catalog (a live-capture base
// would freeze unrelated future growth).
// D19/C05 RE-FREEZE — 2026-11-22 (test landing round), same precedent, one
// step up: the C15 delta (the q27 trio) has become history, so the base
// gains the LANDED q27 trio too (D19_BASE_KEYS = C15 base + q27 trio) and
// the live delta is exactly D19's SIX new trio rows — flash-TP1's and
// 27b-TP2's trios — added, the vllm trio removed, nothing else. This is
// deliberately M9-B's law restated at M8's parse point, NOT a third
// formulation (M9-B derives the same base from CF143_BASE_KEYS + landed
// trios and wants the same six); the freeze keeps its teeth — the
// exact-equality shape means a SEVENTH row reddens the leg, which is what
// a frozen delta is for.
const CF143_BASE_KEYS = ["home-3b-v3","home-3b-v3-gpu","local/qwen3.8-27b","ornith-1.5-122b-q3","ornith-1.5-122b-q4","ornith-1.5-122b-q5","ornith-1.5-122b-q6","ornith-1.5-122b-strata-q4","qwen3-vl-2b-bf16","qwen3-vl-2b-bf16:caption","qwen3-vl-2b-bf16:tags","qwen3-vl-2b-q4","qwen3-vl-2b-q4:caption","qwen3-vl-2b-q4:tags","qwen3-vl-2b-q8","qwen3-vl-2b-q8:caption","qwen3-vl-2b-q8:tags","qwen3-vl-30b-a3b","qwen3-vl-30b-a3b-bf16","qwen3-vl-30b-a3b-bf16:caption","qwen3-vl-30b-a3b-bf16:tags","qwen3-vl-30b-a3b-q4","qwen3-vl-30b-a3b-q4:caption","qwen3-vl-30b-a3b-q4:tags","qwen3-vl-30b-a3b-q8","qwen3-vl-30b-a3b-q8:caption","qwen3-vl-30b-a3b-q8:tags","qwen3-vl-30b-a3b-thinking-bf16","qwen3-vl-30b-a3b-thinking-q4","qwen3-vl-30b-a3b-thinking-q8","qwen3-vl-4b","qwen3-vl-4b-bf16","qwen3-vl-4b-bf16:caption","qwen3-vl-4b-bf16:tags","qwen3-vl-4b-q4","qwen3-vl-4b-q4:caption","qwen3-vl-4b-q4:tags","qwen3-vl-4b-q8","qwen3-vl-4b-q8:caption","qwen3-vl-4b-q8:tags","qwen3-vl-4b-thinking-bf16","qwen3-vl-4b-thinking-q4","qwen3-vl-4b-thinking-q8","qwen3-vl-8b","qwen3-vl-8b-bf16","qwen3-vl-8b-bf16:caption","qwen3-vl-8b-bf16:tags","qwen3-vl-8b-q4","qwen3-vl-8b-q4:caption","qwen3-vl-8b-q4:tags","qwen3-vl-8b-q8","qwen3-vl-8b-q8:caption","qwen3-vl-8b-q8:tags","qwen3.6-27b-q6","qwen3.6-27b-q8","qwen3.6-35b-a3b-1m","qwen3.6-35b-a3b-bf16","qwen3.6-35b-a3b-q6","qwen3.6-35b-a3b-q8","qwen3.6-35b-a3b-q8-visual","qwen3.8","qwen3.8-27b-bf16","qwen3.8-27b-q4","qwen3.8-27b-q6","qwen3.8-27b-q8","qwen3.8-27b-q8-1m","qwen3.8-27b-q8-visual","qwen3.8-27b-vllm","qwen3.8-27b-vllm-low","qwen3.8-27b-vllm-urgent","qwen3.8-flash-next-heretic-q4","qwen3.8-flash-next-orca-q6","qwen3.8-flash-next-q3","qwen3.8-flash-next-q4","qwen3.8-flash-next-strata","qwen3.8-flash-next-strata-orca","qwen3.8-flash-next-strata-q4","qwen36-heretic","qwen36-huihui","qwen38-ara","qwen38-heretic","qwen38-humanlike","qwen38-orca","qwen38-orca-f16","qwen38-rana","whisper-large-v3"];
const CF143_C15_BASE_KEYS = CF143_BASE_KEYS.concat(["qwen3.8-flash-next-radiance",
    "qwen3.8-flash-next-radiance-urgent", "qwen3.8-flash-next-radiance-low"]);
const D19_BASE_KEYS = CF143_C15_BASE_KEYS.concat(["qwen3.8-27b-radiance",
    "qwen3.8-27b-radiance-urgent", "qwen3.8-27b-radiance-low"]);
// U-6 fifth-lane C01 RE-FREEZE (2026-11-24, D-22 authorized the ladder), re-
// frozen by cf-161 C03 to the rebased i4r id: the base
// gains the fifth trio so the live delta stays EXACTLY the six C05 rows — a
// seventh ADDED row still refuses (:1029 teeth), and until the owner's Landing
// step-6 rows land the trio shows as `removed`, the designed catalog-red window
// (R-6). The twelve existing rows never move; only the freeze point advances.
const I4R_C03_BASE_KEYS = D19_BASE_KEYS.concat(["qwen3.8-27b-radiance-i4r",
    "qwen3.8-27b-radiance-i4r-urgent", "qwen3.8-27b-radiance-i4r-low"]);
// cf-161 C04 RE-FREEZE (2026-12-01, same precedent, one step up): the base
// advances past the C05 six (flash-TP1 + 27b-TP2 trios, now history) AND past
// this run's six (the i4r + long-context trios D18 rules), so the live delta
// is EMPTY added + the vllm trio removed — the frozen delta keeps every
// tooth: a planted extra row still refuses, every existing row stays
// byte-present. The twelve existing radiance rows never moved (D27).
const C04_REWORK_BASE_KEYS = I4R_C03_BASE_KEYS.concat(
    ["qwen3.8-flash-next-radiance-tp1", "qwen3.8-flash-next-radiance-tp1-urgent",
     "qwen3.8-flash-next-radiance-tp1-low",
     "qwen3.8-27b-radiance-tp2", "qwen3.8-27b-radiance-tp2-urgent",
     "qwen3.8-27b-radiance-tp2-low"],
    ["qwen3.8-flash-next-radiance-i4r", "qwen3.8-flash-next-radiance-i4r-urgent",
     "qwen3.8-flash-next-radiance-i4r-low",
     "qwen3.8-flash-next-radiance-long-context", "qwen3.8-flash-next-radiance-long-context-urgent",
     "qwen3.8-flash-next-radiance-long-context-low"]);
// cf-161 D40 RE-FREEZE (2026-12-08, same precedent, one step up): the base gains
// the eighth trio — the q435 rows land WITH the lane — so the live delta stays
// EMPTY added + the vllm trio removed, and a ninth trio still refuses.
const D40_BASE_KEYS = C04_REWORK_BASE_KEYS.concat(
    ["qwen4-35b-radiance", "qwen4-35b-radiance-urgent", "qwen4-35b-radiance-low"]);
// cf-161 D55 RE-FREEZE (2026-12-10, same precedent, one step up): the base gains
// the ninth trio — the q435 TP2 sibling's rows land WITH its lane — so the live
// delta stays EMPTY added + the vllm trio removed, and a tenth trio still refuses.
const D55_BASE_KEYS = D40_BASE_KEYS.concat(
    ["qwen4-35b-radiance-tp2", "qwen4-35b-radiance-tp2-urgent", "qwen4-35b-radiance-tp2-low"]);
// cf-179 C04 RE-FREEZE (2026-12-09, same precedent, one step up ON TOP OF D55):
// gains the ten provisioned route:* alias rows (D16 additive catalog,
// chunks/C04.md), so the live delta stays EMPTY added + the vllm trio
// removed, and an eleventh row still refuses. The pre-cf-179 rows never moved.
const CF179_C04_BASE_KEYS = D55_BASE_KEYS.concat(
    ["route:planning", "route:research", "route:explore", "route:code",
     "route:runner", "route:flash-local", "route:urgent", "route:low",
     "route:dense-local", "route:large-context"]);
// cf-205 RE-FREEZE (2026-12-11, owner rulings D-P13/D-P14, same precedent, one
// step up on the cf-179 C04 base): the base gains the 18 role×difficulty alias
// rows (C02) and the eight new urgency-tier rows (C03) — catalog twins the c1
// parity arbiter REQUIRES (charts/litellm/tests/airouter_testlib.py
// ROUTE_SUFFIXES is the same authorized set, graded by
// tests/litellm-catalog/surface.sh c1 and by the pytest SNAPSHOT arms). Until
// C02/C03 land these show as `removed`: the designed catalog-red window, the
// same shape U-6 C01 recorded for the i4r trio. The teeth are unchanged — a
// row beyond this set still refuses the exact equality.
const CF205_BASE_KEYS = CF179_C04_BASE_KEYS.concat(
    ["route:coord", "route:coord-easy", "route:coord-hard",
     "route:dev", "route:dev-easy", "route:dev-hard",
     "route:test", "route:test-easy", "route:test-hard",
     "route:review-full", "route:review-full-easy", "route:review-full-hard",
     "route:deploy", "route:deploy-easy", "route:deploy-hard",
     "route:debug", "route:debug-easy", "route:debug-hard",
     "route:interactive", "route:high", "route:normal",
     "route:interactive-q435", "route:urgent-q435", "route:high-q435",
     "route:normal-q435", "route:low-q435"],
    // C07 (owner ruling D-P32, 2026-12-12): the 24 role×tier composed rows —
    // coord omits -high (its base sits on the lane top rung), the other five
    // omit -normal (base = Normal/unstamped). Same c1-parity requirement as
    // the 26 above; until C07's dev lands these show as `removed`, the
    // designed catalog-red window.
    ["route:coord-interactive", "route:coord-urgent", "route:coord-normal", "route:coord-low",
     "route:dev-interactive", "route:dev-urgent", "route:dev-high", "route:dev-low",
     "route:test-interactive", "route:test-urgent", "route:test-high", "route:test-low",
     "route:review-full-interactive", "route:review-full-urgent", "route:review-full-high", "route:review-full-low",
     "route:deploy-interactive", "route:deploy-urgent", "route:deploy-high", "route:deploy-low",
     "route:debug-interactive", "route:debug-urgent", "route:debug-high", "route:debug-low"]);
// cf-205 C10 RE-FREEZE (2026-12-13, owner directive 5 of the 3rd reopen, D-P34;
// chunks/C10.md Tests): the FIRST era in this lane's history that ADMITS
// REMOVALS — by owner ruling, not drift. The 16 retired route picks (legacy
// seven incl. large-context, standalone tiers eight, coord-normal) LEAVE the
// catalog and the 26 grammar twins (coord-high + explore/research/code ×6 +
// plan ×7) complete the owner's 70-pick block; the 50-row cf-205 set above is
// dated history. The delta law keeps its exact-equality teeth against the NEW
// base: a 71st row refuses, and a row gone OUTSIDE the named 16 refuses on the
// removed half (wantRemoved stays the vllm trio alone). Raw picks: 110,
// byte-untouched this era (D-P35 Q3 keep ruling — T1 owns the raw surface).
const CF205_V3_RETIRED = ["route:planning", "route:flash-local", "route:dense-local", "route:runner",
    "route:urgent", "route:low", "route:large-context", "route:interactive", "route:high", "route:normal",
    "route:interactive-q435", "route:urgent-q435", "route:high-q435", "route:normal-q435", "route:low-q435",
    "route:coord-normal"];
const CF205_V3_ADDED = ["route:coord-high",
    "route:explore-low", "route:explore-high", "route:explore-urgent", "route:explore-interactive",
    "route:explore-hard", "route:explore-easy",
    "route:research-low", "route:research-high", "route:research-urgent", "route:research-interactive",
    "route:research-hard", "route:research-easy",
    "route:code-low", "route:code-high", "route:code-urgent", "route:code-interactive",
    "route:code-hard", "route:code-easy",
    "route:plan", "route:plan-low", "route:plan-high", "route:plan-urgent", "route:plan-interactive",
    "route:plan-hard", "route:plan-easy"];
const CF205_C10_BASE_KEYS = CF205_BASE_KEYS.filter(k => !CF205_V3_RETIRED.includes(k)).concat(CF205_V3_ADDED);
// cf-255 RE-FREEZE (2026-12-12, same precedent, one step up on the cf-205 base)
// UNION at the 2026-12-13 sync (D-P40 law): their era admitted the Swift PAIR's
// six catalog rows (the TENTH + ELEVENTH trios land WITH their lanes —
// swift-qwen4-35b-radiance + -tp2, base/urgent/low each) on top of the C07 base;
// merged, the six join the C10 re-frozen base, so a seventh trio or a foreign
// row still refuses and the route era stays the owner's 70 picks.
const CF255_SWIFT_SIX = ["swift-qwen4-35b-radiance", "swift-qwen4-35b-radiance-urgent",
    "swift-qwen4-35b-radiance-low",
    "swift-qwen4-35b-radiance-tp2", "swift-qwen4-35b-radiance-tp2-urgent",
    "swift-qwen4-35b-radiance-tp2-low"];
const CF255_MERGED_BASE_KEYS = CF205_C10_BASE_KEYS.concat(CF255_SWIFT_SIX);
// cf-205 C15 RE-FREEZE (2026-12-14, owner rulings D-P46/D-P47, chunks/C15.md
// Tests-3): the T1 CLIENT FLIP moves the catalog from ONE provider to TWO. The
// named 83 llama-swap-only picks below PROVIDER-MOVE out of providers["gpu-ai"]
// into the new keyless `gpu-llama` block (keep-via-second-provider — the D-P46
// draft's strict deletion was REJECTED by D-P47), and gpu-ai flips its baseURL to
// the ai-router front. Second era in this lane admitting rows OFF the gpu-ai base
// — by owner ruling, not drift, on the C10-era template, and keyed to the named
// set. The rows do not leave the FILE: the whole-file union census below keeps
// refusing a row that merely vanishes, and tests/cf178-hop H6's c15_ledger holds
// the landed-intact byte equality under providers["gpu-llama"].models. Until the
// C15 dev lands, the 83 read as `added` against the re-frozen base: the designed
// catalog-red window, self-labelled; an 84th disappearance (removed beyond the
// vllm trio) or a 104th survivor (a named row still live => `added`) refuses.
const CF205_C15_MOVED = [
    "home-3b-v3", "home-3b-v3-gpu", "local/qwen3.8-27b", "ornith-1.5-122b-q3",
    "ornith-1.5-122b-q4", "ornith-1.5-122b-q5", "ornith-1.5-122b-q6",
    "ornith-1.5-122b-strata-q4", "qwen3-vl-2b-bf16", "qwen3-vl-2b-bf16:caption",
    "qwen3-vl-2b-bf16:tags", "qwen3-vl-2b-q4", "qwen3-vl-2b-q4:caption",
    "qwen3-vl-2b-q4:tags", "qwen3-vl-2b-q8", "qwen3-vl-2b-q8:caption", "qwen3-vl-2b-q8:tags",
    "qwen3-vl-30b-a3b", "qwen3-vl-30b-a3b-bf16", "qwen3-vl-30b-a3b-bf16:caption",
    "qwen3-vl-30b-a3b-bf16:tags", "qwen3-vl-30b-a3b-q4", "qwen3-vl-30b-a3b-q4:caption",
    "qwen3-vl-30b-a3b-q4:tags", "qwen3-vl-30b-a3b-q8", "qwen3-vl-30b-a3b-q8:caption",
    "qwen3-vl-30b-a3b-q8:tags", "qwen3-vl-30b-a3b-thinking-bf16",
    "qwen3-vl-30b-a3b-thinking-q4", "qwen3-vl-30b-a3b-thinking-q8", "qwen3-vl-4b",
    "qwen3-vl-4b-bf16", "qwen3-vl-4b-bf16:caption", "qwen3-vl-4b-bf16:tags",
    "qwen3-vl-4b-q4", "qwen3-vl-4b-q4:caption", "qwen3-vl-4b-q4:tags", "qwen3-vl-4b-q8",
    "qwen3-vl-4b-q8:caption", "qwen3-vl-4b-q8:tags", "qwen3-vl-4b-thinking-bf16",
    "qwen3-vl-4b-thinking-q4", "qwen3-vl-4b-thinking-q8", "qwen3-vl-8b", "qwen3-vl-8b-bf16",
    "qwen3-vl-8b-bf16:caption", "qwen3-vl-8b-bf16:tags", "qwen3-vl-8b-q4",
    "qwen3-vl-8b-q4:caption", "qwen3-vl-8b-q4:tags", "qwen3-vl-8b-q8",
    "qwen3-vl-8b-q8:caption", "qwen3-vl-8b-q8:tags", "qwen3.6-27b-q6", "qwen3.6-27b-q8",
    "qwen3.6-35b-a3b-1m", "qwen3.6-35b-a3b-bf16", "qwen3.6-35b-a3b-q6", "qwen3.6-35b-a3b-q8",
    "qwen3.6-35b-a3b-q8-visual", "qwen3.8", "qwen3.8-27b-bf16", "qwen3.8-27b-q4",
    "qwen3.8-27b-q6", "qwen3.8-27b-q8", "qwen3.8-27b-q8-1m", "qwen3.8-27b-q8-visual",
    "qwen3.8-flash-next-heretic-q4", "qwen3.8-flash-next-orca-q6", "qwen3.8-flash-next-q3",
    "qwen3.8-flash-next-q4", "qwen3.8-flash-next-strata", "qwen3.8-flash-next-strata-orca",
    "qwen3.8-flash-next-strata-q4", "qwen36-heretic", "qwen36-huihui", "qwen38-ara",
    "qwen38-heretic", "qwen38-humanlike", "qwen38-orca", "qwen38-orca-f16", "qwen38-rana",
    "whisper-large-v3",
];
const CF205_C15_MOVED_SET = new Set(CF205_C15_MOVED);
if (CF205_C15_MOVED_SET.size !== 83)
  errs.push(`C15 era ledger: the moved list numbers ${CF205_C15_MOVED_SET.size} distinct names, want 83 (chunks/C15.md provider table)`);
if (CF205_C15_MOVED.some(k => k.startsWith('route:')))
  errs.push('C15 era ledger: a route pick sits on the moved list — T1 moves RAW picks, the 70 route picks stay under gpu-ai');
const CF205_C15_BASE_KEYS = CF255_MERGED_BASE_KEYS.filter(k => !CF205_C15_MOVED_SET.has(k));
if (CF205_C15_BASE_KEYS.length !== CF255_MERGED_BASE_KEYS.length - 83)
  errs.push(`C15 era ledger: the re-frozen base shed ${CF255_MERGED_BASE_KEYS.length - CF205_C15_BASE_KEYS.length} names, want exactly the named 83`);
if (CF205_C15_BASE_KEYS.filter(k => k.startsWith('route:')).length !== 70)
  errs.push(`C15 era ledger: the re-frozen route era counts ${CF205_C15_BASE_KEYS.filter(k => k.startsWith('route:')).length}, want 70 picks (unchanged by T1)`);
if (CF205_C15_BASE_KEYS.filter(k => !k.startsWith('route:')).length !== 36)
  errs.push(`C15 era ledger: the re-frozen gpu-ai raw base counts ${CF205_C15_BASE_KEYS.filter(k => !k.startsWith('route:')).length}, want 36 (the 33 trio rows + the 3 commented vllm rows)`);
// cf-259 RE-FREEZE (2026-12-14, owner ruling Q12 / DECISIONS D18, chunks/C03.md
// Tests): the 11th grammar base `review-chunk` adds its seven picks to the
// route era — the same removal-admitting template one step up, keyed to the
// named seven. The C15-era arithmetic above stays dated history (it grades the
// T1 move, which the cf-259 wave does not touch); THIS era grades 77 route
// picks over the same 36 raw rows. Until the C03 dev lands the seven catalog
// picks they read as `removed`: the designed catalog-red window, self-labelled
// below; an eighth review-chunk-shaped departure keeps refusing the exact
// equality.
const CF259_REVIEW_CHUNK_SEVEN = ["route:review-chunk", "route:review-chunk-low",
    "route:review-chunk-high", "route:review-chunk-urgent", "route:review-chunk-interactive",
    "route:review-chunk-hard", "route:review-chunk-easy"];
const CF259_BASE_KEYS = CF205_C15_BASE_KEYS.concat(CF259_REVIEW_CHUNK_SEVEN);
if (CF259_BASE_KEYS.filter(k => k.startsWith('route:')).length !== 77)
  errs.push(`cf-259 era ledger: the re-frozen route era counts ${CF259_BASE_KEYS.filter(k => k.startsWith('route:')).length}, want 77 picks (70 + the named seven, chunks/C03.md)`);
// AD-437 RE-FREEZE (2026-12-21, owner card GPU model fleet cleanup, same
// precedent, one step up): the third era in this lane's history that ADMITS
// REMOVALS — by owner ruling, not drift. The card's drops retire NINE trios
// (fn, q27, q27-tp2, q27-i4r, flash-i4r, long-context, q435, q435-tp2 and
// the Swift base id, 27 rows) plus the dead vllm trio (3 commented rows the
// era law kept on the base since cf-143), and the survivors re-key in: the
// ex-long-context TP2 lane and the Swift TP1 id join (6 rows). The gpu-llama
// provider keeps EXACTLY the four keep-list ids (owner card Q9) — the named
// 83 minus the keep-list. The delta law keeps its exact-equality teeth
// against the NEW base: a foreign row still refuses, and the census is the
// whole-file union (gpu-ai 89 + gpu-llama 4 = 93).
const AD437_TRIO_REMOVED = [
    "qwen3.8-flash-next-radiance", "qwen3.8-flash-next-radiance-urgent", "qwen3.8-flash-next-radiance-low",
    "qwen3.8-27b-radiance", "qwen3.8-27b-radiance-urgent", "qwen3.8-27b-radiance-low",
    "qwen3.8-27b-radiance-tp2", "qwen3.8-27b-radiance-tp2-urgent", "qwen3.8-27b-radiance-tp2-low",
    "qwen3.8-27b-radiance-i4r", "qwen3.8-27b-radiance-i4r-urgent", "qwen3.8-27b-radiance-i4r-low",
    "qwen3.8-flash-next-radiance-i4r", "qwen3.8-flash-next-radiance-i4r-urgent", "qwen3.8-flash-next-radiance-i4r-low",
    "qwen3.8-flash-next-radiance-long-context", "qwen3.8-flash-next-radiance-long-context-urgent", "qwen3.8-flash-next-radiance-long-context-low",
    "qwen4-35b-radiance", "qwen4-35b-radiance-urgent", "qwen4-35b-radiance-low",
    "qwen4-35b-radiance-tp2", "qwen4-35b-radiance-tp2-urgent", "qwen4-35b-radiance-tp2-low",
    "swift-qwen4-35b-radiance", "swift-qwen4-35b-radiance-urgent", "swift-qwen4-35b-radiance-low",
    "qwen3.8-27b-vllm", "qwen3.8-27b-vllm-urgent", "qwen3.8-27b-vllm-low"];
const AD437_TRIO_ADDED = [
    "qwen3.8-flash-next-tp2", "qwen3.8-flash-next-tp2-urgent", "qwen3.8-flash-next-tp2-low",
    "swift-qwen4-35b-tp1", "swift-qwen4-35b-tp1-urgent", "swift-qwen4-35b-tp1-low"];
if (AD437_TRIO_REMOVED.some(k => !CF259_BASE_KEYS.includes(k)))
  errs.push('AD-437 era ledger: a named removal is not on the cf-259 base — the era derivation broke');
if (AD437_TRIO_ADDED.some(k => CF259_BASE_KEYS.includes(k)))
  errs.push('AD-437 era ledger: a named addition was already on the cf-259 base — the era derivation broke');
const AD437_BASE_KEYS = CF259_BASE_KEYS.filter(k => !AD437_TRIO_REMOVED.includes(k)).concat(AD437_TRIO_ADDED);
// AD-437 C20 (dated): the two surviving base-era trios re-key radiance-free
// (flash-TP1 and Swift-TP2 were on the cf-259 base under their old ids).
const AD437_REKEY = [
  ["qwen3.8-flash-next-radiance-tp1", "qwen3.8-flash-next-tp1"],
  ["swift-qwen4-35b-radiance-tp2", "swift-qwen4-35b-tp2"]];
for (const [old, next] of AD437_REKEY)
  for (const suf of ["", "-urgent", "-low"]) {
    const i = AD437_BASE_KEYS.indexOf(old + suf);
    if (i >= 0) AD437_BASE_KEYS[i] = next + suf;
  }
if (AD437_BASE_KEYS.filter(k => k.startsWith('route:')).length !== 77)
  errs.push(`AD-437 era ledger: the route era counts ${AD437_BASE_KEYS.filter(k => k.startsWith('route:')).length}, want 77 picks (the card touches no route row)`);
if (AD437_BASE_KEYS.filter(k => !k.startsWith('route:')).length !== 12)
  errs.push(`AD-437 era ledger: the gpu-ai raw base counts ${AD437_BASE_KEYS.filter(k => !k.startsWith('route:')).length}, want 12 (the four surviving trios)`);
// D-P47 whole-file law: the flip MOVES rows, it deletes none — every provider's
// keys unioned must keep the census with globally unique ids. [AD-437 REWORK
// step, dated 2026-12-21 (DECISIONS REWORK replan, C11): the owner's
// OpenChamber floor adds FOUR gpu-ai rows (two lane names, the embedding GROUP
// pick, the retired compound form) — the whole-file census moves 93→97 and the
// D-P47 uniqueness law gains its ONE ruled exception, the embedding's
// cross-provider duplicate (the floor wins the era; the id must stay keyed to
// the live model GROUP name). The exception is NAMED per ruling; a second
// duplicate still refuses — the teeth below keep the law non-vacuous.]
const AD437_OWNER_FLOOR = [
    "lane:flash-tp1-524k", "lane:swift-tp2-1m", "qwen3-embedding-0.6b",
    "radiance-long-context/qwen3.8-flash-next-radiance-long-context"];
const AD437_DUAL_REGISTERED = new Set(["qwen3-embedding-0.6b"]);
const AD437_WHOLE_FILE_TOTAL = 99;  // AD-437 C20: +2 tier picks (Fast/Smart)
const c15Union = new Set();
const dupeIds = [];
for (const pname of Object.keys(provs)) {
  for (const k of Object.keys((provs[pname] || {}).models || {})) {
    if (c15Union.has(k)) dupeIds.push(k);
    c15Union.add(k);
  }
}
const strayDupes = dupeIds.filter(k => !AD437_DUAL_REGISTERED.has(k));
if (strayDupes.length) errs.push(`catalog ids not globally unique: ${strayDupes} — D-P47's move never copies (the AD-437 owner-floor exception names ONLY qwen3-embedding-0.6b)`);
if (dupeIds.filter(k => AD437_DUAL_REGISTERED.has(k)).length > 1)
  errs.push('the ruled embedding duplicate registered more than once over — the exception admits exactly the gpu-ai/gpu-llama pair');
if (c15Union.size !== AD437_WHOLE_FILE_TOTAL - 1)
  errs.push(`whole-file catalog rows ${c15Union.size}, want ${AD437_WHOLE_FILE_TOTAL - 1} (99 raw − the one ruled duplicate; gpu-ai 95 + gpu-llama 4, AD-437 C20 tier picks; nothing leaves the file)`);
const liveKeys = Object.keys(models).sort();
const added = liveKeys.filter(k => !AD437_BASE_KEYS.includes(k));
const removed = AD437_BASE_KEYS.filter(k => !liveKeys.includes(k));
const wantAdded = AD437_OWNER_FLOOR.concat(["Fast", "Smart"]).sort();  // AD-437 C20 tier picks
const wantRemoved = [].sort();
const deltaOk = (add, rem) =>
  JSON.stringify(add) === JSON.stringify(wantAdded) && JSON.stringify(rem) === JSON.stringify(wantRemoved);
// Era-transition ledger: arithmetic over the TWO frozen lists (green before dev
// AND after — it grades the admission itself): exactly -16 named retirements,
// +26 named twins, and the route era now numbers 70 picks.
const eraGone = CF205_BASE_KEYS.filter(k => !CF205_C10_BASE_KEYS.includes(k)).sort();
const eraNew = CF205_C10_BASE_KEYS.filter(k => !CF205_BASE_KEYS.includes(k)).sort();
if (JSON.stringify(eraGone) !== JSON.stringify(CF205_V3_RETIRED.slice().sort()))
  errs.push(`C10 era-transition ledger: the base would lose ${JSON.stringify(eraGone)}, want exactly the named 16 retirements`);
if (JSON.stringify(eraNew) !== JSON.stringify(CF205_V3_ADDED.slice().sort()))
  errs.push(`C10 era-transition ledger: the base would gain ${JSON.stringify(eraNew)}, want exactly the named 26 twins`);
if (CF205_C10_BASE_KEYS.filter(k => k.startsWith('route:')).length !== 70)
  errs.push(`C10 era-transition ledger: the re-frozen route era counts ${CF205_C10_BASE_KEYS.filter(k => k.startsWith('route:')).length}, want 70 picks (chunks/C10.md)`);
// The two halves report separately: during the cf-205 wave the added side is
// clean and the REMOVED side carries the owed rows, and a message that prints
// "added are [], want NONE" while the delta is broken elsewhere reads as a
// harness fault instead of naming the chunk that owes the rows.
// [AD-437 re-pin: the era-transition window classifiers (C15's 83-added
// window, cf-259's seven-picks window) retired with their eras — the post-card
// delta is EMPTY in both directions, and any departure in either direction is
// drift. Set-compared order-free.]
const sortedJson = (xs) => JSON.stringify(xs.slice().sort());
if (JSON.stringify(added) !== JSON.stringify(wantAdded))
  errs.push(`live gpu-ai catalog rows added vs the AD-437 re-frozen base are ${JSON.stringify(added)}, want EXACTLY the four owner floor rows + the Fast/Smart tier picks ${JSON.stringify(wantAdded)} (the base carries the owner's 77 route picks and the 12 surviving trio rows; the C11 floor ingest and the C20 tier picks are the admitted additions)`);
if (JSON.stringify(removed) !== JSON.stringify(wantRemoved))
  errs.push(`live gpu-ai catalog rows removed vs the AD-437 re-frozen base are ${JSON.stringify(removed)}, want NONE (the named departures landed with the card; a row gone OUTSIDE them is drift)`);
// Teeth (M9-A2's philosophy carried onto the freeze): the planted seventh row
// MUST fail the equality. If a future edit loosens the gate to a superset
// check, this arm reddens first — a delta that cannot refuse growth is an
// inventory print, not a freeze. Since C10 the removal half carries the same
// tooth: a planted foreign removal (a row beyond the named 16) must refuse.
if (deltaOk(added.concat(['qwen3.8-planted-seventh']).sort(), removed))
  errs.push('M8-A2 is vacuous: a planted seventh row passed the frozen-delta equality');
if (deltaOk(added, removed.concat(['qwen3.8-flash-next-strata-q4']).sort()))
  errs.push('M8-A2 is vacuous: a planted foreign removal passed the frozen-delta equality');
// C15-era teeth (D-P46/D-P47): the era must keep refusing BOTH wrong shapes —
// an 84th disappearance (a KEPT trio row beyond the named 83 vanishing) and a
// 104th survivor (a named row kept live under gpu-ai reads as `added`).
if (deltaOk(added, removed.concat(['qwen3.8-27b-radiance-urgent']).sort()))
  errs.push('M8-A2 is vacuous: a planted 84th removal (kept trio row) passed the frozen-delta equality');
if (deltaOk(added.concat(['qwen3.8-27b-q4']).sort(), removed))
  errs.push('M8-A2 is vacuous: a planted named-83 survivor (row still live under gpu-ai) passed the frozen-delta equality');
if (errs.length) { console.log(errs.join('; ')); process.exit(1); }
JS
  node "$TMP/rad-catalog.js" "$CAT" \
    || fail "M8: the radiance catalog contract is violated (FOUR trios under one ladder after AD-437: flash-tp1 7/3/2 + flash-tp2 3/0/0 + swift-tp1 1/0/0 + swift-tp2 1/0/0 (the Swift pair mirrors urgent 1 by the dated mirror precedent) — shared modelIDs per trio, higher-wins un-inverted, ctx 262144/524288/1048576/1048576 per row, the served scalars riding the lane env (M8-B), input [text,image], tools true; frozen delta vs the AD-437 rework base (named 27+3 trio departures + 6 arrivals, then the C11 owner-floor step: added == the four floor rows, whole-file 97 with the one ruled embedding duplicate) — AD-437 C07 convergence + the rework C13 re-freeze + M8 header)"
  # M8-B: the ctx axis, both ends + the documented divergence. The cf-143 leg
  # asserted catalog ctx == the shipped maxModelLen; the owner's 2026-11-22
  # catalog edit (b3d7fada8, D27) makes the two figures deliberately different,
  # so the equality needle is retired BY RULING and replaced by three teeth:
  # the served scalar, the catalog figure, and the catalog comment that names
  # both figures where the rows sit (an unexplained gap between what the
  # client budgets and what the pod serves is the drift class this suite
  # catches — the numbers may differ, the prose may not go quiet).
  # [2026-11-23 bug-radiance-27b-context-window D4, re-pinned by ruling D9 —
  # the restated pairing law, annotated]: D47 restates as per-lane
  # `trained >= served` with EQUALITY LEGAL; post-C02 every radiance lane
  # serves 262144, so the fn pair COLLAPSES to equality (served == trained)
  # and the "catalog figure stays ABOVE the served" half retires with the
  # divergence. The three teeth, restated: (1) the served scalar is the
  # chart's 262144 (PROVISIONAL until C04; designed-red naming C02 while the
  # env stands at 200000); (2) the comment still names 200000 — post-move
  # that is the PRE-MOVE served figure, kept by the stale comment (the
  # restatement is the owner's C04 leg; if it drops 200000 from the prose,
  # this needle's re-pin is a recorded C04 follow-up, not pre-authored);
  # (3) the window carries 262144 (the row value + the comma-normalised
  # comment spelling "262,144") — green pre- and post-C02.
  # M8-B: the ctx axis, both ends. [AD-437 M8-B re-freeze, dated: the radiance
  # roster block became per-lane app-template entries (radiance-flash-tp1 …
  # glimmer-q8-tp2), each carrying its OWN RADIANCE_MAX_MODEL_LEN served scalar
  # (D43 env channel unchanged), and the catalog commentary's 200000 needle
  # died with the era's prose — the trained figure 262144 stays stated where
  # the rows sit (D47). The leg pins the seven served scalars per lane and the
  # catalog window's trained figure.]
  python3 - <<'PY' || fail "M8: the radiance ctx axis drifted off its ruling (per-lane served scalars / catalog trained figure)"
import yaml
svc = yaml.safe_load(open("services/gpu/prod/values.yaml"))
LANE_SERVED = {
    "radiance-flash-tp1": "524288",
    "radiance-flash-tp2": "524288",
    "radiance-swift-tp1": "1048576",
    "radiance-swift-tp2": "1048576",
    "radiance-swift-flash-tp2": "524288",
    "radiance-glimmer-q4-tp2": "1048576",
    "radiance-glimmer-q8-tp2": "1048576",
}
for lane, want in LANE_SERVED.items():
    block = ((svc.get(lane) or {}).get("app-template") or {})
    ctrls = ((block.get("controllers") or {}).get("radiance") or {}).get("containers") or {}
    lanectr = ctrls.get("radiance") or {}
    env = {e.get("name"): e.get("value") for e in lanectr.get("env") or []}
    got = env.get("RADIANCE_MAX_MODEL_LEN")
    assert got is not None and str(got) == want, (
        f"lane {lane}: RADIANCE_MAX_MODEL_LEN is {got!r}, want {want} — the pod's served "
        "admission ceiling (D43 env channel; the catalog row's limit.context stays the client "
        "budget figure, M8-A)")
src = open(".opencode/opencode.jsonc").read()
low = src.lower()
gap = low.find("qwen3.8-flash-next-radiance")
assert gap >= 0, "no radiance row in the provider catalog"
block = src[max(0, gap - 3000):gap + 200]
flat = block.replace(",", "")
assert "262144" in flat, (
    "the radiance catalog commentary never names the trained figure 262144 — D47 keeps "
    "the figure stated where the rows sit (the row value and the comment spelling are "
    "both in-window, so this half is defense in depth on the value)")
PY
  # M8-C: serving-fact cross-check. [AD-437 M8-C re-freeze, dated: the
  # llama-swap peers map is EMPTY — the card's all-peers-out law (Q11: both
  # clusters' strata hops die with the radiance fleet's peers too) — and the
  # evidence yaml files were git-rm'd with the era. The serving fact now rides
  # each lane's OWN app-template Deployment (M8-B pins the authoring site, the
  # chart suite the rendered vector), so this leg pins the negative: no peer
  # hop advertises ANY catalog id, retired wire ids included.]
  python3 - <<'PY' || fail "M8: a llama-swap peer hop advertises a catalog id — the all-peers-out law (AD-437 Q11) left the peers map empty"
import yaml
svc = yaml.safe_load(open("services/gpu/prod/values.yaml"))
peers = ((svc.get("llama-swap") or {}).get("config") or {}).get("peers") or {}
advertising = {n: h.get("models") for n, h in peers.items() if (h.get("models") or [])}
assert not advertising, (
    f"peers advertise models after the all-peers-out law: {advertising} — every hop is "
    "retired (Q11); a revived hop is an owner act, and this leg reddens until the ruling")
PY
  # [AD-437 M8-C15 retired: the q27 lane left the fleet with the card's drops —
  # its serving-fact clone had no subject.]
  # M8-D: the negative needle (local-ids-shadow-peers law, R3 Q5.2 mirrored
  # from M3). [AD-437 M8-D re-pin, dated: the needle CLONES per SURVIVING wire
  # id — the same shadow class applies to the shipped fleet (a local id would
  # out-rank the peer and silently misroute the very lane the pod-swap exists
  # to serve).]
  python3 - <<'PY' || fail "M8: a shipped wire id is declared as a local llama-swap model id — it would shadow its own unqualified peer (the precedence bug that kept the vllm id out of the local map)"
import yaml
def model_ids(cfg):
    out = set((cfg or {}).get("models") or {})
    for fam, spec in ((cfg or {}).get("families") or {}).items():
        for quant, rung in ((spec or {}).get("quants") or {}).items():
            out.add((rung or {}).get("id") or f"{fam}-{quant}")
    return out
chart = yaml.safe_load(open("charts/llama-swap/values.yaml"))
svc = yaml.safe_load(open("services/gpu-ai/prod/values.yaml"))
ids = model_ids(chart.get("config") or {}) | model_ids((svc.get("llama-swap") or {}).get("config") or {})
for wire in ("qwen3.8-flash-next-tp1", "qwen3.8-flash-next-tp2",
             "swift-qwen4-35b-tp1", "swift-qwen4-35b-tp2",
             "swift-flash-tp2"):
    assert wire not in ids, f"{wire} is a local model id in the chart or gpu-ai overlay config"
PY
  for f in "$PM_SRC" "$PM_GEN"; do
    [ -f "$f" ] || fail "M8[C05]: $f missing"
    # M8-E: the re-pinned class table (engine-scoped value column, radiance
    # cells, 9/5/1, intervals + the 10+ background leg unchanged), per-engine
    # polarity with the RETIRED-vLLM-lane guard sentence (the chunk's verbatim
    # marks), the re-pinned floor sentence, and the favorited table: radiance
    # row joins, strata-q4 row STAYS, vllm ids survive only OUTSIDE table
    # rows (retirement footnotes, live-inventory convention).
    python3 - "$f" <<'PY' || fail "M8[C05]: $f diverges from the re-pinned radiance tables/polarity (diagnostics above)"
import re, sys
path = sys.argv[1]
text = open(path).read()
lines = [ln.replace("`", "").lower() for ln in text.splitlines() if ln.lstrip().startswith("|")]
def find(cells, rx=None, must_not=()):
    for low in lines:
        if all(c.lower() in low for c in cells) and not any(b in low for b in must_not) \
           and (rx is None or re.search(rx, low)):
            return low
    return None
errs = []
header = [ln for ln in lines if "class" in ln or "priority" in ln]
if not any(("radiance" in ln and "body.priority" in ln) for ln in header):
    errs.append("the class table value column is not renamed engine-scoped (Radiance body.priority)")
# cf-126 C04 RE-PIN of the three class-table rows: the default/urgent/low
# routes move to the q27 trio (8/4/0); the background row and the polarity
# law stay; the floor citation follows the default class onto q27 (verify,
# never re-derive — M8-C15 already pins the serving-side floor 4). fn's
# catalog trio and favorited rows survive UNTOUCHED above (M8-A) — the table
# moved, the inventory did not. DESIGNED RED until C04's gate facts land.
#
# cf-205 C05 RE-PIN (owner ruling D-P14, 2026-12-11): the class-lane table is
# re-ruled onto the five tier NAMES, so the urgent row's Card-`Priority` cell
# is the single `2` (tiers 1 and 3 are their own rows now) and the OLD
# interval regex `1\s*[–\-—]\s*3` is the one needle this cut is DESIGNED to
# kill — that is the re-pin, not a loosening: r1 keeps demanding the urgent
# Model-row cell and the `| 8 |` ledger cell, and tier 1 / tier 3 gain their
# own asserts (same ledger rung, live-lane cell `3 / 2`). Everything else in
# this leg SURVIVES by ruling: the Normal row's `default` + `unset` + `| 4 |`,
# the low row's `8–9` + `| 0 |`, the `10+` background marker, the stale bars
# and the polarity/floor sentences (DECISIONS D-P14's pin check).
# [AD-437 M8-E re-freeze, dated: the C07 doctrine rewrite reordered the class
# table — the Priority-first column gave way to `Class input (dropdown word) |
# Tier (class) | ...`, and the interval markers (unset / 8-9) left with it.
# The ledger ids, the live-lane cells and the ledger rungs stay BYTE-UNCHANGED
# (the table's own law); the needles re-anchor onto the Tier cell.]
r1 = find(["urgent", "qwen3.8-27b-radiance-urgent"], rx=r"\|\s*2\s+urgent\s*\|")
if not r1 or not re.search(r"\|\s*8\s*\|", r1):
    errs.append("no tier-2 Urgent row (Tier cell 2 / urgent / qwen3.8-27b-radiance-urgent / ledger 8) — the cf-205 D-P14 five-tier cut survives the column reorder")
r1t = find(["interactive", "qwen3.8-27b-radiance-urgent"], rx=r"\|\s*1\s+interactive\s*\|")
if not r1t or "qwen3.8-27b-radiance-urgent" not in r1t or not re.search(r"\|\s*8\s*\|", r1t) \
        or not re.search(r"3\s*/\s*2", r1t):
    errs.append("no tier-1 Interactive row (Tier 1 / qwen3.8-27b-radiance-urgent / live lanes 3 / 2 / ledger 8) — Option A puts tiers 1-3 on the lane top rung (D-P12)")
r3t = find(["high", "qwen3.8-27b-radiance-urgent"], rx=r"\|\s*3\s+high\s*\|")
if not r3t or "qwen3.8-27b-radiance-urgent" not in r3t or not re.search(r"\|\s*8\s*\|", r3t) \
        or not re.search(r"3\s*/\s*2", r3t):
    errs.append("no tier-3 High row (Tier 3 / high / qwen3.8-27b-radiance-urgent / live lanes 3 / 2 / ledger 8)")
r2 = find(["default", "qwen3.8-27b-radiance"], must_not=["-urgent", "-low"])
if not r2 or not re.search(r"\|\s*4\s*\|", r2):
    errs.append("no default row (default class / qwen3.8-27b-radiance / ledger 4) — the C04 default-class flip cites the q27 lane's own priority (was fn/5)")
rl = find(["low", "qwen3.8-27b-radiance-low"], rx=r"\|\s*5\s+low\s*\|")
if not rl or not re.search(r"\|\s*0\s*\|", rl):
    errs.append("no low row (Tier 5 / low / qwen3.8-27b-radiance-low / ledger 0) — the C04 move (was fn-low/1)")
# The stale pre-flip cells are the drift the two-tree sweep must not hide:
# a restored fn class row after the flip redds here (M8-A's catalog pins and
# the favorited fn rows are NOT this sentence — the table taught routes, the
# inventory teaches serving).
for stale in (["urgent", "qwen3.8-flash-next-radiance-urgent"], ["low", "qwen3.8-flash-next-radiance-low"]):
    if find(stale):
        errs.append(f"class table still carries the pre-C04 route cell {stale} — only the Model-row column moved, and it moved fully")
if find(["default", "qwen3.8-flash-next-radiance", "unset"], must_not=["-urgent", "-low"]):
    errs.append("class table default row still routes fn radiance — C04 moved the default class to the q27 lane")
r3 = find(["background", "qwen3.8-27b-q4"]) 
if not r3 or not re.search(r"\b10\s*\+", r3):
    errs.append("the background row (10+ / qwen3.8-27b-q4) changed — the chunk rules it UNCHANGED")
low_t = text.lower()
if not re.search(r"radiance[^\n]{0,200}higher[^\n]{0,40}wins|higher[^\n]{0,30}wins[^\n]{0,200}radiance", low_t):
    errs.append("no per-engine polarity: radiance higher-wins since cf-143 is not stated")
if not re.search(r"retired vllm lane[^\n]{0,120}lower-wins|lower-wins[^\n]{0,120}retired vllm lane", low_t):
    errs.append("the vLLM-history sentence lacks the RETIRED-lane (lower-wins) mark")
if "never port" not in low_t:
    errs.append("'never port those numbers to radiance' is missing (Q2 verbatim guard)")
if not re.search(r'peers\.radiance-q27[^\n]{0,80}priority\?[^\n]{0,30}= ?4|priority\?[^\n]{0,40}=? ?4[^\n]{0,120}peers\.radiance-q27', low_t):
    errs.append('the floor sentence is not re-pinned to peers.radiance-q27.filters.setParams "priority?" = 4 — the C04 default-class move carries the set-if-undefined floor citation onto the q27 lane (verify, never re-derive: the serving floor already stands at 4, M8-C15)')
def favrow(cell, providers=("gpu-ai",)):
    # cf-205 C15 (D-P47): the strata-q4 row's PROVIDER cell moves gpu-ai ->
    # gpu-llama at T1 (its pick id becomes gpu-llama/<id>); the radiance rows'
    # cells are gpu-ai law (kept trios). The provider tuple is the era pair, not a
    # widening: every caller still demands the row's EXISTENCE under its stated
    # provider(s).
    for ln in lines:
        cells = [c.strip().strip("`").strip() for c in ln.strip().strip("|").split("|")]
        if cell in cells and any(prov in cells for prov in providers):
            return ln
    return None
if not favrow("qwen3.8-flash-next-radiance"):
    errs.append("favorited models: no gpu-ai row keyed qwen3.8-flash-next-radiance")
# cf-143 C15 (D6): the q27 lane joins the favorited table as a MEASURED
# OPT-IN candidate beside fn — designed-red until D6 lands the row + the
# generated twin. The class table keeps fn's routes UNTOUCHED (the fn trio
# rows above stay pinned byte-verbatim; q27 never becomes a default route
# and the runner-model literal does not move — D54(4)).
if not favrow("qwen3.8-27b-radiance"):
    errs.append("favorited models: no gpu-ai row keyed qwen3.8-27b-radiance (C15/D6 adds the q27 lane as a measured opt-in candidate)")
if not favrow("qwen3.8-flash-next-strata-q4", providers=("gpu-ai", "gpu-llama")):
    errs.append("favorited models: the strata-q4 row vanished — Q5 says it STAYS, and D-P47 says it STAYS under its flipped provider (gpu-ai pre-T1, gpu-llama post-flip)")
vllm_rows = [ln for ln in lines if "qwen3.8-27b-vllm" in ln]
if vllm_rows:
    errs.append(f"the vllm rows are still live TABLE rows in pipeline-models ({len(vllm_rows)} lines) — retirement footnotes must sit outside the tables")
if "qwen3.8-27b-vllm" not in low_t:
    errs.append("the vllm ids vanished from pipeline-models prose entirely — the retirement footnote is required (dormant-by-owner-ruling, not deleted, echoes Q3/D6)")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PY
    # M8-F (FLIPPED by 2026-11-feat-radiance-multi-instance C02): cf-143's leg
    # KEPT strata-q4 as the DEFAULT route on every surface. The 2026-11-22
    # rulings demote it, so the arm now pins the NEW shape:
    #   - pipeline-models: the id SURVIVES (documented alternate + inventory
    #     row) and the ROUTED form is the defect (M1 bars the routed string,
    #     M1 window-pins the alternate sentence — this leg re-pins both so the
    #     flip is visible inside the arm that used to demand the old KEEP);
    #   - pipeline-kickoff / boards: single-authority, so the id must be GONE
    #     (the same bar the q3 alternate has always had);
    #   - the catalog/serving side keeps the lane live and served via M3's HOLD
    #     rows and M4's serving-authority loop — demoted, never deleted.
    python3 - "$f" <<'PY' || fail "M8[cf-radiance C02]: $f diverges from the demoted-Strata shape (diagnostics above)"
import re, sys
path = sys.argv[1]
text = re.sub(r"\s+", " ", open(path).read())
# [AD-437 M8-F re-freeze, dated: the favorited table's provider cell and id
# cell are separate table columns now — the slash-joined route literal died
# with the old row shape. The id-survives law reads the ROW: a provider cell
# (gpu-ai pre-T1, gpu-llama post-flip) beside the strata id.]
if not re.search(r"gpu-(?:ai|llama)`?\s*\|\s*`?qwen3\.8-flash-next-strata-q4", text):
    print("the strata-q4 id vanished from pipeline-models — the 2026-11-22 ruling DEMOTES the Strata default to one documented alternate; deleting the lane's inventory is not part of that ruling (D-P47 moves only its gpu-llama/ prefix)"); sys.exit(1)
if re.search(r"assume Qwen Flash Next: `gpu-(?:ai|llama)/qwen3\.8-flash-next-strata-q4`", text):
    print("strata-q4 is still the ROUTED form — the combination rule must route gpu-ai/qwen3.8-flash-next-radiance (D4/D16); the provider prefix of the barred literal is era data"); sys.exit(1)
PY
  done
  # --- M8-E205 (cf-205 C05, owner ruling D-P14): the five-tier class-lane cut,
  # read as a SECTION rather than as scattered row needles — the tier ORDER and
  # the Option-A rung arithmetic (three top rows share the live-lane cell, the
  # two lower rows share 0/0) are properties of the table, and a checker that
  # sees the whole section is the only shape that can hold them. Runs on the
  # source AND the generated mirror; every teeth plant re-runs THIS checker.
  cat >"$TMP/cf205-class-table.py" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path, encoding="utf8").read()
m = re.search(r"(?ms)^## Class-lane model table[^\n]*\n.*?(?=^## |\Z)", text)
if not m:
    print("no '## Class-lane model table' section — the heading is the m6 content anchor and the "
          "tier arms have no window to grade")
    sys.exit(1)
rows = []
for raw in m.group(0).splitlines():
    ln = raw.replace("`", "").strip()
    if not ln.startswith("|"):
        continue
    cells = [c.strip() for c in ln.strip("|").split("|")]
    if cells and all(c and set(c) <= set("-: ") for c in cells):
        continue  # the |---|---| separator row carries no content
    rows.append([c.lower() for c in cells])
if not rows:
    print("the class-lane section carries no table")
    sys.exit(1)
header, body = rows[0], rows[1:]
errs = []
# [AD-437 re-freeze: the C07 doctrine rewrite reordered the class table — the
# Card-`Priority` column gave way to `Class input (dropdown word)` + a Tier
# cell carrying the number and the tier name together. The column check drops
# the Priority column; the row arms read the Tier cell.]
if not any("class" in c for c in header):
    errs.append(f"header lost the class/tier column: {header}")
if not any("radiance" in c and "body.priority" in c for c in header):
    errs.append(f"header lost the engine-scoped Radiance `body.priority` column: {header}")
# (tier number + name cell, q27 ledger Model-row id, live-lane cell, ledger rung)
EXPECT = [
    ("1", "interactive", "qwen3.8-27b-radiance-urgent", (3, 2), "8"),
    ("2", "urgent", "qwen3.8-27b-radiance-urgent", (3, 2), "8"),
    ("3", "high", "qwen3.8-27b-radiance-urgent", (3, 2), "8"),
    ("4", "normal", "qwen3.8-27b-radiance", (0, 0), "4"),
    ("5", "low", "qwen3.8-27b-radiance-low", (0, 0), "0"),
]
if len(body) != 6:
    errs.append(f"class table body is {len(body)} rows, want exactly the five tiers + the background leg: "
                f"{[r[0] if r else '' for r in body]}")
for i, (tier_num, tier, model, (top, bottom), ledger) in enumerate(EXPECT):
    if i >= len(body):
        break
    row, joined = body[i], " | ".join(body[i])
    if len(row) < 2 or not row[1].strip().startswith(tier_num):
        errs.append(f"tier row {i + 1} Tier cell is {row[1].strip() if len(row) > 1 else ''!r}, want it to lead with {tier_num!r} — the tier order is the D-P14 cut (the column reorder moved the number INTO the Tier cell)")
    if tier not in joined:
        errs.append(f"tier row {i + 1} lost the tier name {tier!r}: {row}")
    if "default" not in joined and tier == "normal":
        errs.append(f"tier row 4 lost the 'default class' token (the M7/M8-E default-row needles): {row}")
    if model not in joined:
        errs.append(f"tier row {i + 1} Model-row column is not {model!r} — the q27 ledger ids stay "
                    f"BYTE-UNCHANGED, only the doctrine table moves (D16): {row}")
    if not re.search(rf"\b{top}\s*/\s*{bottom}\b", joined):
        errs.append(f"tier row {i + 1} lacks the live-lane cell {top} / {bottom} (Option A: tiers 1-3 ride "
                    f"the lane top rung long-context/q435 = 3/2, tiers 4-5 the unstamped 0/0): {row}")
    if ledger not in row:
        errs.append(f"tier row {i + 1} lacks the standalone q27 ledger rung cell {ledger}: {row}")
if body and any("qwen3.8-flash-next-radiance" in c for row in body for c in row):
    errs.append("a flash-next id sits in the class table — the Model-row column keeps the q27 ledger ids "
                "(D-P14 stale-bar law, the same drift M8-E's stale legs guard file-wide)")
if len(body) >= 6:
    bg = " | ".join(body[5])
    if "background" not in bg or "qwen3.8-27b-q4" not in bg:
        errs.append(f"row 6 is not the background leg (qwen3.8-27b-q4, llama.cpp): {body[5]}")
    if not re.search(r"\b10\s*\+", bg):
        errs.append(f"the background row lost the `10+` board-Priority marker (M7's single-authority "
                    f"needle rides this literal): {bg}")
print("; ".join(errs) if errs else "cf205-class-ok")
sys.exit(1 if errs else 0)
PY
  cat >"$TMP/cf205-plant.py" <<'PY'
import re, sys
mode, src, dst = sys.argv[1:4]
text = open(src, encoding="utf8").read()
m = re.search(r"(?ms)^## Class-lane model table[^\n]*\n.*?(?=^## |\Z)", text)
if not m:
    print("no class-lane section"); sys.exit(3)
sec = m.group(0)
if mode == "drop-tier1":
    # [AD-437 re-freeze: the tier number lives in the Tier cell now — plant by
    # the Tier cell's shape.]
    cut = re.sub(r"(?mi)^\|[^|\n]*\|\s*1\s+Interactive\s*\|.*\n", "", sec, count=1)
elif mode == "flash-next-model-cell":
    # [AD-437 re-freeze: the model cell sits two columns in now.]
    cut = re.sub(r"(?m)^(\|[^|\n]*\|\s*2\s+Urgent\s*\|[^|\n]*\|)\s*`?qwen3\.8-27b-radiance-urgent`?",
                 r"\1`qwen3.8-flash-next-radiance-urgent`", sec, count=1)
elif mode == "no-ten-plus":
    cut = sec.replace("`10`+", "`10`").replace("10+", "10", 1)
elif mode == "rung-nobody-owns":
    cut = sec.replace("3 / 2", "4 / 2", 1)
else:
    print(f"unknown mode {mode}"); sys.exit(3)
if cut == sec:
    print(f"nothing to plant for mode {mode}")
    sys.exit(3)
open(dst, "w", encoding="utf8").write(text.replace(sec, cut, 1))
PY
  for f in "$PM_SRC" "$PM_GEN"; do
    python3 "$TMP/cf205-class-table.py" "$f" \
      || fail "M8[cf-205 C05] (designed-red until the class table is re-ruled): $f's class-lane table is not the ruled five-tier cut (diagnostics above)"
  done
  for mode in drop-tier1 flash-next-model-cell no-ten-plus rung-nobody-owns; do
    if python3 "$TMP/cf205-plant.py" "$mode" "$PM_SRC" "$TMP/cf205-$mode.md" >/dev/null 2>&1; then
      if python3 "$TMP/cf205-class-table.py" "$TMP/cf205-$mode.md" >/dev/null 2>&1; then
        fail "M8[cf-205 C05] teeth: the planted '$mode' copy still passed the class-table checker — the leg is vacuous"
      fi
      ok "M8[cf-205 C05] teeth: the planted '$mode' class table reddens the same checker"
    else
      skip "M8[cf-205 C05] teeth: '$mode' has nothing to plant yet — the five-tier cut has not landed (the main leg is already red)"
    fi
  done

  # --- M8-E205B (cf-205 C11, owner ruling D-P34): the five-tier ladder, now
  # addressed PER ROLE. chunks/C11.md Tasks-4 re-points the grammar-section
  # tier-ladder addressing from the ten retired standalone tier aliases
  # (route:interactive … route:low-q435 — D-P34 removed standalone urgency
  # addressing) to the composed `route:<role>-<tier>` rows; the five-tier CUT
  # itself is unchanged (the order and the Option-A rung arithmetic stay, and
  # E205 above keeps grading the CLASS-LANE table's five rows untouched —
  # chunks/C11.md says the cut survives byte-coherent, verified against the
  # simulated end state: cf205-class-ok on both eras). Read as a SECTION like
  # E205 (the grammar-section window): scattered needles could not tell a
  # re-pointed ladder from one whose retired aliases were merely deleted, and
  # the per-role sentence is part of what the rewrite owes. DESIGNED-RED
  # naming C11 until the doctrine rewrite lands (M8-only, like every cf-205 leg).
  cat >"$TMP/cf205-tier-address.py" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path, encoding="utf8").read()
m = re.search(r"(?ms)^## The role/difficulty/urgency grammar[^\n]*\n.*?(?=^## |\Z)", text)
if not m:
    print("no '## The role/difficulty/urgency grammar' section — the C11 composed-addressing arms "
          "have no home (the heading is the content anchor, m6 style)")
    sys.exit(1)
sec = m.group(0)
errs = []
ladder = [ln for ln in sec.splitlines()
          if re.match(r"^\|\s*`?[1-5]`?\s+`?(interactive|urgent|high|normal|low)`?\s*\|", ln, re.I)]
if len(ladder) != 5:
    errs.append(f"grammar-section tier ladder is {len(ladder)} rows, want 5 (Interactive, Urgent, High, "
                "Normal, Low — the D-P14 five-tier cut survives C11, only its addressing moves)")
TIERS = ["interactive", "urgent", "high", "normal", "low"]
for ln, tier in zip(ladder, TIERS):
    cells = [c.lower() for c in ln.strip().strip("|").split("|")]
    alias_cell = " | ".join(cells[1:-1]) if len(cells) > 2 else ""
    if tier not in cells[0]:
        errs.append(f"ladder row {cells[0]!r} is not the {tier} tier row — ladder rows moved out of "
                    "tier order (D-P14 order law)")
        continue
    if re.search(r"route:[a-z<>.-]*-normal(?![a-z])", alias_cell) or re.search(r"route:normal(?![a-z-])", alias_cell):
        errs.append(f"the {tier} ladder row ADDRESSES through a `-normal`/normal alias — D-P34: the "
                    f"base IS Normal, no -normal variant exists: {ln}")
    if "-q435" in alias_cell:
        errs.append(f"the {tier} ladder row still carries the retired `-q435` standalone name (the "
                    f"standalone tier aliases retired 2026-12-13, D-P34): {ln}")
    if tier == "normal":
        if not re.search(r"route:<role>|base row|\broute:(coord|explore|research|plan|test|code|dev|review|deploy|debug)\b", alias_cell):
            errs.append(f"the Normal ladder row does not re-point its addressing to the role's BASE "
                        f"row (the base IS Normal, D-P34): {ln}")
        if not re.search(r"0\s*/\s*0", ln):
            errs.append(f"the Normal ladder row lost the 0 / 0 rung pair (D-P14 cut unchanged): {ln}")
        continue
    if not re.search(r"route:(?:<role>|[a-z]+)-" + tier + r"(?![-a-z])", alias_cell):
        errs.append(f"the {tier} ladder row lacks the composed `route:<role>-{tier}` addressing — "
                    "D-P34 directive 2 addresses urgency PER ROLE (designed-red naming C11): " + ln)
    if re.search(r"route:" + tier + r"(?![-a-z<])", alias_cell):
        errs.append(f"the {tier} ladder row still addresses the retired standalone tier alias "
                    f"(retired 2026-12-13, D-P34 — the dated row in the RETIRED table is its only "
                    f"surviving home): {ln}")
    if tier == "low":
        if not re.search(r"\b0\b", ln):
            errs.append(f"the Low ladder row lost its explicit 0 rung (D-P12/D-P34 — low is the "
                        f"stamped 0): {ln}")
        continue
    if not re.search(r"3\s*/\s*2", ln):
        errs.append(f"the {tier} ladder row lost the Option-A live-lane rung cell 3 / 2 (tiers 1-3 ride "
                    "the lane top rung, D-P12 — the CUT is unchanged by C11): " + ln)
if not re.search(r"urgency[^.\n]{0,90}per[- ]role|per[- ]role[^.\n]{0,90}urgency", sec, re.I):
    errs.append("the grammar section never states the D-P34 urgency-per-role sentence ('urgency addresses "
                "PER ROLE' — chunks/C11.md Tasks-3: the standalone tier addressing retired with the rows)")
print("; ".join(errs) if errs else "cf205-tier-address-ok")
sys.exit(1 if errs else 0)
PY
  cat >"$TMP/cf205-tier-plant.py" <<'PY'
import re, sys
mode, src, dst = sys.argv[1:4]
text = open(src, encoding="utf8").read()
m = re.search(r"(?ms)^## The role/difficulty/urgency grammar[^\n]*\n.*?(?=^## |\Z)", text)
if not m:
    print("no grammar section"); sys.exit(3)
sec = m.group(0)
cut = sec
if mode == "restore-standalone":
    cut = sec.replace("route:<role>-interactive", "route:interactive", 1)
elif mode == "normal-composed":
    cut = sec.replace("`route:<role>` — NO `-normal`", "`route:<role>-normal` — `-normal`", 1)
elif mode == "ladder-rung-borrow":
    cut = re.sub(r"(\|\s*`?2`?\s+Urgent[^|]*\|[^|]*\|)\s*top / top \(3 / 2\)", r"\g<1> top / top (4 / 2)", sec, count=1)
    if cut == sec:
        cut = re.sub(r"(^\|\s*`?2`?.*?3) / 2", r"\g<1> / 4", sec, count=1, flags=re.M)
elif mode == "drop-composed":
    cut = sec.replace("`route:<role>-low`", "`-low`", 1)
elif mode == "drop-tier-word":
    cut = sec.replace("urgency addresses PER ROLE", "urgency addresses the lane", 1)
else:
    print(f"unknown mode {mode}"); sys.exit(3)
if cut == sec:
    print(f"nothing to plant for mode {mode}")
    sys.exit(3)
open(dst, "w", encoding="utf8").write(text.replace(sec, cut, 1))
PY
  for f in "$PM_SRC" "$PM_GEN"; do
    python3 "$TMP/cf205-tier-address.py" "$f" \
      || fail "M8[cf-205 C11] (designed-red until the doctrine rewrite lands): $f's grammar section does not carry the composed per-role tier addressing of D-P34 (diagnostics above)"
  done
  for mode in restore-standalone normal-composed ladder-rung-borrow drop-composed drop-tier-word; do
    if python3 "$TMP/cf205-tier-plant.py" "$mode" "$PM_SRC" "$TMP/cf205ta-$mode.md" >/dev/null 2>&1; then
      if python3 "$TMP/cf205-tier-address.py" "$TMP/cf205ta-$mode.md" >/dev/null 2>&1; then
        fail "M8[cf-205 C11] teeth: the planted '$mode' copy still passed the tier-addressing checker — the leg is vacuous"
      fi
      ok "M8[cf-205 C11] teeth: the planted '$mode' ladder reddens the same checker"
    else
      skip "M8[cf-205 C11] teeth: '$mode' has nothing to plant yet — the composed addressing has not landed (the main leg is already red naming C11)"
    fi
  done

  # --- M8-NOTE (cf-205 C05, card deliverable 5): the urgency design note shape.
  # Grep-level per the suite's needle style: the note must STATE the queue laws,
  # the bump/never-buy pair, Option B as the owner path and the pending levers,
  # and must not turn the owner's session cap into an edit instruction.
  cat >"$TMP/cf205-note.py" <<'PY'
import re, sys
path = sys.argv[1]
try:
    text = open(path, encoding="utf8").read()
except FileNotFoundError:
    print(f"{path} absent — the urgency design note is card deliverable 5 (designed-red until C05 lands it)")
    sys.exit(1)
low = text.lower()
errs = []
def need(rx, why):
    if not re.search(rx, low):
        errs.append(why)
need(r"priority\s+desc\s*,\s*arrival\s+asc", "no engine queue order law '(priority desc, arrival asc)' (RESEARCH R2 §1)")
need(r"one real queue|only (the )?(real )?queue", "does not name the one real queue (the radiance engine) as the subject")
need(r"wait[ -]order", "missing what a bump BUYS: wait order")
need(r"preemption[ -]victim|victim", "missing what a bump BUYS: preemption-victim order")
need(r"never buys|not capacity", "missing the no-buy half of the bump pair")
need(r"max-num-seqs", "missing the max-num-seqs cap the bump can never beat (the owner's parallel-session limit)")
need(r"\b429\b", "missing the priority-blind 429 admission gate")
need(r"option b", "missing Option B as the owner-decision alternative (five strict rungs = a ladder re-ruling)")
need(r"pending", "missing the PENDING-levers section")
need(r"--sched-policy", "missing the --sched-policy lever (owner ruling still pending, D-P20)")
need(r"--prefill-room-gate", "missing the --prefill-room-gate lever (owner ruling still pending, D-P20)")
need(r"higher-wins", "missing the engine polarity (higher-wins)")
need(r"invert", "missing the inverted-scale landmine (board field lower = more urgent)")
need(r"starv|aging", "missing the starvation/aging-by-design note (aging is class-local)")
need(r"interactive", "missing the Interactive tier treatment")
if re.search(r"max-num-seqs[\"' ]*[:=]", low):
    errs.append("the note authors a max-num-seqs VALUE — the cap is the owner's, never an edit this ticket orders")
if re.search(r"\b(set|raise|increase|decrease|widen|change|edit)\s+(the\s+)?['\"`]?max-num-seqs", low):
    errs.append("the note carries a max-num-seqs EDIT instruction — plan constraint: do not change the parallel-session limit")
print("; ".join(errs) if errs else "cf205-note-ok")
sys.exit(1 if errs else 0)
PY
  python3 "$TMP/cf205-note.py" "$CF205_NOTE" \
    || fail "M8[cf-205 C05] (designed-red until the note lands): $CF205_NOTE does not carry the ruled urgency shape (diagnostics above)"
  if python3 - "$CF205_NOTE" "$TMP/cf205-note-stripped.md" <<'PY'
import sys
src, dst = sys.argv[1:3]
text = open(src, encoding="utf8").read()
cut = text.replace("Option B", "the widening path")
if cut == text:
    sys.exit(3)
open(dst, "w", encoding="utf8").write(cut)
PY
  then
    if python3 "$TMP/cf205-note.py" "$TMP/cf205-note-stripped.md" >/dev/null 2>&1; then
      fail "M8[cf-205 C05] teeth: a design note with Option B renamed still passed — the shape arm is vacuous"
    fi
    ok "M8[cf-205 C05] teeth: stripping Option B from the note reddens the same checker"
  else
    skip "M8[cf-205 C05] teeth: the note is absent or names Option B differently — the main leg above is already red"
  fi
  ok "M8[cf-205 C05 + C11]: the class-lane table carries the five tiers + the background leg in order with the Option-A rung arithmetic on source AND mirror, four planted drifts redden it, the grammar-section ladder addresses the tiers per role through the composed rows (C11/D-P34, five planted drifts redden it), and the urgency design note states the queue laws, the buy/never-buy pair, Option B and the pending levers"
  python3 -c '
import re, sys
for f in (".rulesync/skills/pipeline-kickoff/SKILL.md", ".rulesync/skills/boards/SKILL.md"):
    t = re.sub(r"\s+", " ", open(f).read())
    if "gpu-ai/qwen3.8-flash-next-strata-q4" in t:
        print(f"{f}: still routes Flash+Local to gpu-ai/qwen3.8-flash-next-strata-q4 — the 2026-11-22 ruling moves the route to the radiance lane and the Strata alternate lives ONLY in the pipeline-models combination bullet (single-authority, the same law as the q3 bar)"); sys.exit(1)
' || fail "M8[cf-radiance C02]: the strata route string survives in pipeline-kickoff/boards — M8-F's KEEP flipped to a single-authority BAR when D4/D16 moved the default to radiance"
  # M8-G: the chart polarity comment (AC4's fourth surface — one unit with the
  # catalog rows, the floor and the class table).
  python3 - <<'PY' || fail "M8[AC4]: the charts/radiance priority comment block does not complete the four-surface coherence unit"
import re, sys
try:
    text = open("charts/radiance/values.yaml").read()
except FileNotFoundError:
    sys.exit("charts/radiance/values.yaml missing — C02 not landed (the polarity-comment surface)")
low = text.lower()
if not re.search(r"higher[^\n]{0,60}wins", low):
    sys.exit("the chart priority block never states higher-wins (Q2)")
if "opposite" not in low or "lower-wins" not in low:
    sys.exit("the chart block never marks the OPPOSITE polarity of the retired lower-wins table (Q2/C02 task; [AD-437 M8-G re-freeze: C03 removed the vllm lane outright, so the retired-table literal left the block — the marker reads through the lower-wins 1/5/9 table itself])")
for tok in ("429", "5000", "peers.radiance"):
    if tok not in text:
        sys.exit(f"the chart priority block lacks {tok!r} (preempt-wait-ms default / 429+Retry-After / the pointer at the C04 floor)")
PY
  # M8-H (re-authored by 2026-11-feat-radiance-multi-instance C02 from cf-143's
  # empty-diff touch-bar; cf-140 C17 re-point): the RUNNER-LITERAL PAIRING leg.
  # The old leg failed on ANY touch of overview.md/pipeline-worker.md, which
  # blocked exactly the edit the 2026-11-22 ruling (D16) ordered; the new bar
  # is PAIRING — the six surfaces that carry the runner literal must carry the
  # SAME byte, and moving one without moving the others fails. The CF143_BASE_SHA
  # git-diff idiom survives as the second half (per-range pairing, review-time).
  # C17 re-point: the tick-test carrier (C15's deletion) is replaced by the
  # card-reconcile.md loop-file row — the Q-A end state (the reconciler surface
  # carries the literal, C06), so the six count holds with a changed membership;
  # the worker stays byte-stable (the pairing is unchanged in kind).
  python3 - <<'PY' || fail "M8[cf-radiance C02 AC4 + cf-140 C17 re-pin]: the runner-model literal is not paired across its six surfaces (single-authority law — one byte, six carriers)"
import re, sys

RUNNER = "gpu-ai/qwen3.8-flash-next-radiance-long-context"  # cf-178 rulings 5 + 6, 2026-12-07 (D35); the row rode owner ruling 2026-11-22 (D16)
SOURCES = {
    ".agents/loops/pipeline-worker.md": r"^model:\s*(\S+)\s*$",
    ".rulesync/rules/overview.md": r"runner model `([^`]+)`",
    "AGENTS.md": r"runner model `([^`]+)`",
    ".agents/loops/card-reconcile.md": r"^model:\s*(\S+)\s*$",
    "tests/provider-loops/surface.sh": r"model\s*[=:]\s*(gpu-ai/[A-Za-z0-9._/-]+)",
    "tests/agent-board-coord/agents-md.sh": r"'loop' (?:\|\|[^\n]*)?'(gpu-ai/[^']+)'",
}

def literals(texts):
    out = {}
    for path, rx in SOURCES.items():
        hits = re.findall(rx, texts[path].replace("\\.", "."), re.M)
        hits = sorted({h for h in hits if h.startswith("gpu-ai/")})
        out[path] = hits
    return out

texts = {}
for p in SOURCES:
    try:
        texts[p] = open(p).read()
    except FileNotFoundError:
        texts[p] = None
absent = sorted(p for p in texts if texts[p] is None)
assert not absent, f"runner-literal carrier(s) absent: {absent} — card-reconcile.md is the C06 surface (designed red before dev); the rest are harness faults"
lit = literals({p: (t or "") for p, t in texts.items()})
missing = {p: h for p, h in lit.items() if not h}
assert not missing, f"no runner-model literal parsed out of {sorted(missing)} — the extractor is the thing that broke, fix the leg"
distinct = {h for hits in lit.values() for h in hits}
assert len(distinct) == 1, (
    "the six runner surfaces disagree: "
    + "; ".join(f"{p}={h}" for p, h in sorted(lit.items()) if len(h) != 1 or h[0] != next(iter(distinct)))
    + " — the pairing law is one byte across loops, rules, generated AGENTS.md and every byte-pin"
)
cur = next(iter(distinct))
assert cur == RUNNER, (
    f"the paired runner literal is {cur}, want {RUNNER} (cf-178 rulings 5 + 6 of 2026-12-07, D35; the chain "
    "cf-106 OQ-14 2026-11-03 -> 2026-11-09 strata-q4 -> 2026-11-22 radiance (D16) -> 2026-12-07 the served id "
    "must be cited where the literal lives — a re-pin rewrites the byte everywhere at once, never one surface)"
)

# Teeth: an inventory that cannot fail is the vacuous-needle class FRICTION
# already recorded, so the comparison runs against a planted drift — mutate one
# surface and the leg must see exactly that surface as the odd one out.
drifted = dict(texts)
drifted[".agents/loops/pipeline-worker.md"] = drifted[".agents/loops/pipeline-worker.md"].replace(RUNNER, "gpu-ai/planted-drift-model", 1)
dlit = literals(drifted)
dvals = {h for hits in dlit.values() for h in hits}
assert len(dvals) == 2, "the pairing comparison cannot see a planted single-surface drift — the leg is vacuous"
odd = sorted(p for p, h in dlit.items() if h != [RUNNER])
assert odd == [".agents/loops/pipeline-worker.md"], f"planted drift reported the wrong surface(s): {odd}"
PY
  if [ -n "${CF143_BASE_SHA:-}" ]; then
    # Range half (the idiom this leg keeps): over a review range, the six
    # carriers move together or not at all.
    touched=$(git diff --name-only "$CF143_BASE_SHA"...HEAD -- .agents/loops/pipeline-worker.md .agents/loops/card-reconcile.md .rulesync/rules/overview.md AGENTS.md tests/provider-loops/surface.sh tests/agent-board-coord/agents-md.sh)
    n=$(printf '%s\n' "$touched" | grep -c . || true)
    [ "$n" -eq 0 ] || [ "$n" -eq 6 ] \
      || fail "M8[cf-radiance C02 AC4]: the range vs $CF143_BASE_SHA moves $n of the 6 runner-literal carriers: $touched — the pairing law moves all six in one commit or none"
    ok "M8: radiance FOUR-trio HOLD (AD-437 re-freeze: flash-tp1 7/3/2 + flash-tp2 3/0/0 + the Swift PAIR 1/0/0 mirroring urgent 1, shared modelIDs per trio, higher-wins un-inverted, ctx 262144/524288/1048576/1048576 per row, the served scalars riding the per-lane env, [text,image] + tools) + serving cross-check (all-peers-out NEGATIVE per AD-437 Q11: no hop advertises a catalog id on either cluster) + the AD-437 REWORK frozen delta (added == the four owner floor rows, whole-file 97 with the one ruled embedding duplicate) + strata DEMOTION shape (PM alternate kept, kickoff/boards barred, controller/data intact) + negative peer-id bars + re-pinned class/favorited tables on source AND mirror + chart polarity comment + the runner-literal pairing leg, range-pairing checked vs $CF143_BASE_SHA"
  else
    skip "M8: runner-literal range half not run — review sets CF143_BASE_SHA=<merge-base> and re-runs M8 (git diff check, chunks/C02.md Tests)"
    ok "M8: radiance FOUR-trio HOLD (AD-437 re-freeze: flash-tp1 7/3/2 + flash-tp2 3/0/0 + the Swift PAIR 1/0/0 mirroring urgent 1, shared modelIDs per trio, higher-wins un-inverted, ctx 262144/524288/1048576/1048576 per row, the served scalars riding the per-lane env, [text,image] + tools) + serving cross-check (all-peers-out NEGATIVE per AD-437 Q11: no hop advertises a catalog id on either cluster) + the AD-437 REWORK frozen delta (added == the four owner floor rows, whole-file 97 with the one ruled embedding duplicate) + strata DEMOTION shape (PM alternate kept, kickoff/boards barred, controller/data intact) + negative peer-id bars + re-pinned class/favorited tables on source AND mirror + chart polarity comment + the runner-literal pairing leg with planted-drift teeth (range half skipped: CF143_BASE_SHA unset)"
  fi
fi

# --- M9: cf-radiance C05 four-lane roster legs (designed-red until C05) ----------
# The two NEW lanes' law-order trio: evidence YAML -> peers entry -> catalog
# row. Designed-RED naming C05 (the rows/peers/roster do not exist yet); NOT in
# the default set, so every earlier chunk's bare run stays honest, and C05's
# review runs it explicitly with M1..M8 (the cf-143 M8 posture, re-used).
#
# Priority numbers, RESOLVED BY THE COORDINATOR'S FOLLOW-UP RULING on the test
# author's D-3: the plan's starting shape stands — 7/3/2 + 6/2/1, floors each
# lane's OWN default row (3/2, the per-lane M8 coherence law). The earlier
# negative-rung resolution (-1/-2) is REJECTED on evidence: the catalog has only
# ever shipped non-negative body.priority (the six live rows, 0..9), and cf-143
# already records priority-0 semantics as UNVERIFIED with the CI smoke as the
# receipt — an authoring session does not extend an unverified behaviour class
# into untested negatives on its own authority (TEST_SPEC §3 carries the law).
# D19's shipped collision — 27b-tp2 low 1 duplicating fn low 1 — is an ACCEPTED
# CROSS-PEER TIE, not a collision: the four lanes are four separate engines with
# four separate queues, each peer's `priority?` floor is per lane, and no M8 law
# requires cross-peer uniqueness. What the suite still pins: full trios, urgent/
# def columns cross-lane unique and strictly below the live lanes, every trio
# strictly decreasing within its lane, and NO negative rung anywhere.
#
#   lane              urgent  default  low     peer floor (== its own default)
#   fn        (live)     9       5       1      5
#   q27       (live)     8       4       0      4
#   flash-tp1 (new)      7       3       2      3
#   q27-tp2   (new)      6       2       1      2
#   q27-i4r  (landed)    5       1       0      1   # D-22 authorized 2026-11-24, cf-161 C03 rebased
#   radiance-i4r  (new)  4       0       0      0   # D18 swap 2026-12-01: the concurrency lane
#   long-context (new)   3       0       0      0   # D18 swap: the depth specialist ranks below
#   q435        (new)    2       0       0      0   # cf-161 D40 2026-12-08: the eighth
#                                                    # engine, the THIRD named no-cheap-queue
#                                                    # trio (owner ladder ruling O1)
#   q435-tp2    (new)    2       0       0      0   # cf-161 D55 2026-12-10: the NINTH
#                                                    # engine, the ruled MIRROR of the q435
#                                                    # trio — the FOURTH named no-cheap-queue
#                                                    # lane; urgent ties the TP1 by ruling,
#                                                    # the named pair rung below
#
# D19's shipped collision (fn low 1 == 27b-tp2 low 1) and the zero-low ties
# are accepted NAMED ties: seven lanes are seven separate engines with seven
# separate queues, each peer's floor is per lane, and the "four engines, four
# queues" justification D19 recorded extends to seven. From C04 the zero-low
# set is FOUR lanes (q27, q27-i4r, radiance-i4r, radiance-long-context) and
# the tie law is PAIRWISE: ACCEPTED_LOW_TIES carries all SEVEN pairs by name
# (the low-1 pair + C(4,2) = 6), an omitted pair reddens CI (D19). The two
# flash siblings' default == low == 0 is the dated NAMED no-cheap-queue
# amendment (D18/D19), naming BOTH lanes — strict comparison stands for the
# other five, and a planted third non-strict trio still reddens.
# [2026-12-08 cf-161 D40, dated: the fleet is EIGHT engines and the zero-low set
# is FIVE (the four above plus qwen4-35b-radiance), so the pairwise closure is
# the low-1 pair + C(5,2) = 10, ELEVEN named pairs. q435 is the THIRD lane named
# in the no-cheap-queue amendment (owner ladder ruling O1 — its 2/0/0 was ruled,
# not derived), so the strict comparison now stands for the other five trios,
# exactly the shape the C04 paragraph describes with two named lanes.]
# [2026-12-10 cf-161 D55 owner rulings, dated: the fleet is NINE engines and the
# zero-low set is SIX (qwen4-35b-radiance-tp2 joins at its ruled low 0), so the
# pairwise closure is the low-1 pair + C(6,2) = 15, SIXTEEN named pairs. The tp2
# trio is the FOURTH lane named in the no-cheap-queue amendment and its urgent 2
# MIRRORS the TP1 trio by ruling (the safe shape: per-pod queues, one family at
# two ranks; re-ranking the pair is the owner's lever alone) — the urgent column
# therefore gains its first NAMED MIRROR RUNG, spelled pairwise below exactly
# like the low ties.]
#
# The low rungs 2 and 1 sit inside the shipped, smoke-proven range (fn's low has
# served 1 since cf-143; the ladder keeps 0 for q27). The on-target smoke read
# stays the receipt for the values as shipped; a correction re-pins here through
# a DECISIONS line, never a silent retarget.
#
# The ctx half (owner ruling D47, 2026-11-23, added by the C05 landing round's
# follow-up): every radiance-family row carries limit.context 262144 — the
# trained window the CLIENT budgets against — and the commentary governing the
# six NEW rows must name BOTH figures (trained 262144 / served 200000), the same
# pairing law M8-B enforces at the fn rows. D47 flipped the six rows the C05 dev
# authored at 200000 to the family figure; the reviewer's dissent (200000 equals
# served admission, so no truncation class exists at 200000; the risk runs the
# other way — over-budgeted requests meet a loud server refusal) is recorded in
# FRICTION, not here. Before this leg NO leg read the new rows' ctx in either
# direction — D27's recurring lesson: an unpinned convention drifts.
# [2026-11-23, bug-radiance-27b-context-window D14: post-C02 the served figure is
# 262144 on every radiance lane (PROVISIONAL, print pending — C04 D8); 200000 is
# the superseded pre-C02 figure, kept by the stale commentary until the owner's
# C04 restatement leg.]
if want m9; then
  [ -f "$CAT" ] || fail "M9: $CAT missing"
  cat >"$TMP/fleet.js" <<'JS'
const fs = require('fs');
function load(p) { return eval('(' + fs.readFileSync(p, 'utf8') + ')'); }
const o = load(process.argv[2]);
const models = (((o.providerMetas || o.providers || {})['gpu-ai'] || {}).models) || {};

// The radiance family lanes, lane rank order. [AD-437 M9 re-freeze, dated:
// the nine-trio roster left the catalog with the card's drops — the FOUR
// surviving trios ride the shipped rungs: flash-TP1 keeps the last ladder
// trio standing (7/3/2, the D27 byte-pin), the ex-long-context TP2 lane the
// 3/0/0 depth specialist, and the Swift PAIR mirrors urgent 1 by the dated
// mirror precedent. Floors are each trio's OWN default rung; the all-peers-
// out law (Q11) retired the peer seam, so the floor column grades the
// catalog's own default class.]
const LANES = [
  { base: 'qwen3.8-flash-next-tp1',  urgent: 7, def: 3, low: 2, floor: 3 },
  { base: 'qwen3.8-flash-next-tp2',  urgent: 3, def: 0, low: 0, floor: 0 },
  { base: 'swift-qwen4-35b-tp1',     urgent: 1, def: 0, low: 0, floor: 0 },
  { base: 'swift-qwen4-35b-tp2',     urgent: 1, def: 0, low: 0, floor: 0 },
];
// D47 ctx law, value half: the trained-window figure every radiance row must
// carry. Stated for ALL four lanes (the family-wide law); the six NEW rows are
// the drift class D47 was asked about — fn/q27 duplication of M8-A's pin is
// deliberate defence in depth, one law two places, not a second formulation.
// [cf-161 C04 — PER-ROW, dated]: the family figure stays 262144; the map
// names ONLY divergent rows. radiance-long-context is the family's FIRST ctx
// divergence: 524288 on all three rows — the doubled window reached by
// rope-scaling yarn:2 over the trained positions (D18, G1). A depth row
// silently collapsing to the family default is exactly what the ctx teeth
// below refuse; a pattern borrowed from the receipt gate's CTX_BY_ROW.]
const CTX_FIGURE = 262144;
// [2026-12-08 cf-161 D40, dated: the family's SECOND ctx divergence — the eighth
// lane serves its native 1M window (Qwen4 is trained at 1M, no rope override), so
// its trio maps to 1048576. The family figure 262144 stays the law for the other
// six lanes; a divergence row collapsing back to the family default is the drift
// the ctx teeth refuse.]
// [2026-12-10 cf-161 D55, dated: the ninth lane joins WITHOUT a map row — the q435
// TP2 sibling serves at the FAMILY figure (the pair geometry prices the window
// under the trained 1M), so it resolves through CTX_FIGURE like the five strict
// lanes. This map names DIVERGENCES only; a tp2 row here would be the second-
// authority the map's own header refuses.]
// [2026-12-12 cf-255 owner batched-round answers, dated: the Swift PAIR joins
// WITH map rows on ALL SIX — the owner's 1M-on-both ruling puts BOTH members at
// 1048576 (the TP2 DIVERGES from the q435-tp2 family-figure posture above; here
// both legs of the pair are ctx divergences, so the "tp2 row would be the second-
// authority" caveat does not apply to swift-tp2 — its 1048576 is a ruled
// divergence, not a family figure).]
// [AD-437 M9 re-freeze, dated: the divergences that survive the drops — the
// ex-long-context TP2 lane keeps its ruled 524288 doubled window, the Swift
// PAIR keeps the owner's 1M-on-both ruling; flash-TP1 resolves through
// CTX_FIGURE (the raw trio stays 262144 per D-P43 while its serve face runs
// 524288 — M8-B pins the served scalar).]
const CTX_BY_ROW = { 'qwen3.8-flash-next-tp2': 524288,
                     'qwen3.8-flash-next-tp2-urgent': 524288,
                     'qwen3.8-flash-next-tp2-low': 524288,
                     'swift-qwen4-35b-tp1': 1048576,
                     'swift-qwen4-35b-tp1-urgent': 1048576,
                     'swift-qwen4-35b-tp1-low': 1048576,
                     'swift-qwen4-35b-tp2': 1048576,
                     'swift-qwen4-35b-tp2-urgent': 1048576,
                     'swift-qwen4-35b-tp2-low': 1048576 };
function ctxFor(key) { return CTX_BY_ROW[key] || CTX_FIGURE; }
// [2026-11-23 bug-radiance-27b-context-window D4/D9 — dated per-lane
// annotation, value UNCHANGED]: pre-C02 the single served figure was 200000 on
// all four lanes; post-C02 EVERY radiance lane serves 262144 (served ==
// trained, the D47 pair collapsed to equality per lane — plan fact 13,
// verified against the jsonc row census). The constant stays 200000 on
// purpose: it is the PROSE half's needle (the stale commentary's pre-move
// figure, kept green until the owner's C04 restatement leg), not a claim
// about what any lane serves. The per-lane served column is TEST_SPEC §1's,
// not a leg constant.
const SERVED_FIGURE = 200000;  // [AD-437: era prose figure — kept for the
                               // ctxValueErr history sentence only; the prose
                               // pairing law below retired with it]
function ctxValueErr(key, e) {
  if (!e.limit || e.limit.context !== ctxFor(key))
    return `${key}: limit.context is ${JSON.stringify((e.limit || {}).context)}, want ${ctxFor(key)} — ${CTX_BY_ROW[key] ? "the lane's ruled divergence (the depth lane's doubled window D18 / the Swift pair's 1M-on-both)" : 'the D47 family figure'} (the window the client budgets against); the served scalar rides the lane's RADIANCE_MAX_MODEL_LEN env (M8-B), never this row`;
  return null;
}
// D47 ctx law, prose half. [AD-437 M9 re-freeze, dated: the served-figure
// pairing law retired with its era — the catalog commentary's 200000 figure
// died with the pre-T1 prose, and the served scalar now rides the lane env
// (M8-B). The surviving law: the commentary governing each row must name the
// row's OWN ctx figure.]
function ctxProseErrors(raw, modelsObj) {
  const bad = [];
  const occ = {};
  for (const k of Object.keys(modelsObj)) {
    const i = raw.indexOf(`"${k}": {`);
    if (i >= 0) occ[k] = i;
  }
  const laneKeys = (l) => [l.base, l.base + '-urgent', l.base + '-low'];
  const restKeys = LANES.flatMap(laneKeys);
  const missing = restKeys.filter(k => occ[k] === undefined);
  if (missing.length)
    return [`ctx prose: family row key(s) ${missing.join(', ')} not found — the governing commentary cannot be located (the rows must exist for D47 to govern them)`];
  const firstNew = Math.min(...restKeys.map(k => occ[k]));
  for (const k of restKeys) {
    const slice = raw.slice(0, occ[k]);
    const prose = slice.split('\n').filter(l => /^\s*\/\//.test(l)).join(' ').replace(/,/g, '');
    if (!prose.includes(String(ctxFor(k))))
      bad.push(`${k}: the commentary governing this row does not name its ctx figure ${ctxFor(k)} — D47 keeps the client budget window stated wherever the rows sit`);
  }
  return bad;
}
const errs = [];
// AC5 census. [AD-437 M9 re-freeze, dated: the family census reads the FOUR
// surviving trios — 12 rows (33 → 12 with the card's drops; the frozen delta
// below catches growth anywhere, the census catches a mix moving INSIDE the
// family at constant total). [AD-437 REWORK C13 step, dated: the owner-floor
// compound row (`radiance-long-context/…`, C11 verbatim per DECISIONS REWORK)
// is a pick-surface entry, not a family trio row — the slashed form is excluded
// by shape, the same law the radiance-suite readers carry.]]
const famRows = Object.keys(models).filter(k => LANES.some(l => k === l.base || k === l.base + '-urgent' || k === l.base + '-low')).length;
if (famRows !== 12)
  errs.push(`radiance-family catalog rows: ${famRows}, want 12 — four trios: flash-TP1 + the ex-long-context TP2 + the Swift PAIR (AD-437 re-anchor)`);
const rows = {};
for (const lane of LANES) {
  for (const [suffix, prio] of [['-urgent', lane.urgent], ['', lane.def], ['-low', lane.low]]) {
    const key = lane.base + suffix;
    const e = models[key];
    rows[key] = prio;
    if (!e) {
      errs.push(`${key}: catalog row missing (the trio is SHIPPED — AD-437 re-anchor; its disappearance is a regression)`);
      continue;
    }
    if (e.modelID !== lane.base)
      errs.push(`${key}: modelID is ${e.modelID}, want the lane's shared wire id ${lane.base} (honest-id law — the fn/q27 pattern, cloned)`);
    if (!e.body || e.body.priority !== prio)
      errs.push(`${key}: body.priority is ${JSON.stringify((e.body || {}).priority)}, want ${prio} (D19 lane ladder with the coordinator's follow-up ruling — TEST_SPEC §3 carries the law)`);
    if (!e.name) errs.push(`${key}: no descriptive name`);
    const caps = e.capabilities || {};
    if (!Array.isArray(caps.input) || !caps.input.includes('text'))
      errs.push(`${key}: capabilities.input ${JSON.stringify(caps.input)} does not serve text`);
    if (caps.tools !== true) errs.push(`${key}: capabilities.tools is ${JSON.stringify(caps.tools)}, want true`);
    const ctxErr = ctxValueErr(key, e);
    if (ctxErr) errs.push(ctxErr);
  }
}
// M9-A2: the class-column law, per the coordinator's follow-up ruling on D-3
// (TEST_SPEC §3), stated generally so any future lane reads the same law:
//  * urgent/def columns are CROSS-LANE law: pairwise unique, strictly decreasing
//    in lane rank (every new lane sits below both live lanes);
//  * the low column is PER-LANE law: the four lanes are four engines with four
//    queues, so low values may tie across lanes — the only sanctioned tie is the
//    D19 shipped one, fn low == 27b-tp2 low == 1, and a second unnamed tie is a
//    ruling away, not a slip;
//  * every trio is strictly decreasing within its own lane, and NO rung is
//    negative: the catalog has only ever shipped non-negative body.priority
//    (six live rows, 0..9) — negative rungs are out of the verified class.
// The SECOND NAMED low tie (i4r low 0 == q27 low 0) is AUTHORIZED 2026-11-24 (D-22), re-adopted for the cf-161 rebased lane
// by D-22: five engines, five queues, floors per lane — the "four engines,
// four queues" justification D19 recorded for fn/27b-tp2 extends literally.
// Binding invariant (restated so the leg never drifts): the TWELVE existing
// rows NEVER move — no live-lane re-rank and no existing-row limit.context edit
// (D27 holds). The tie leg greens on C01's own authoring, no pending ruling.
// [AD-437 M9 re-freeze, dated: the low column's surviving roster — flash-TP1
// keeps low 2, the depth lane and the Swift PAIR sit at the ruled low 0, so
// the pairwise closure is C(3,2) = THREE pairs. The python twin
// (test_catalog_family) checks the SAME set against the live low column in
// both directions.]
const ACCEPTED_LOW_TIES = [
  ['qwen3.8-flash-next-tp2', 'swift-qwen4-35b-tp1'],
  ['qwen3.8-flash-next-tp2', 'swift-qwen4-35b-tp2'],
  ['swift-qwen4-35b-tp1', 'swift-qwen4-35b-tp2'],
];
function lowTieErrors(lanes) {
  // PAIRWISE (D19): every colliding PAIR must be named, not just a collision
  // per value — with four lanes at low 0 the old first-seen map would let
  // five of the six pairs pass unexamined.
  const bad = [];
  const byLow = new Map();
  for (const lane of lanes) {
    if (!byLow.has(lane.low)) byLow.set(lane.low, []);
    byLow.get(lane.low).push(lane.base);
  }
  for (const [v, bases] of byLow) {
    for (let i = 0; i < bases.length; i++) {
      for (let j = i + 1; j < bases.length; j++) {
        const a = bases[i], b = bases[j];
        const accepted = ACCEPTED_LOW_TIES.some(([x, y]) => (x === a && y === b) || (x === b && y === a));
        if (!accepted)
          bad.push(`low column: ${a} and ${b} both use ${v} — the tie law is pairwise; every colliding pair must be NAMED in ACCEPTED_LOW_TIES (separate peers, separate queues; a new tie needs a ruling)`);
      }
    }
  }
  return bad;
}
// The NAMED no-cheap-queue amendment (D18/D19): EXACTLY these two lanes may
// carry default == low == 0. Naming is the whole point — the strict law
// stands for the other five trios, and a third collapsing lane reddens
// below (fail text: five strict trios + two named no-cheap-queue trios).
// [2026-12-08 cf-161 D40, dated: the amendment names a THIRD lane —
// qwen4-35b-radiance (2/0/0, owner ladder ruling O1). Naming is still the whole
// point: the strict law stands for the other five trios and a fourth collapsing
// lane reddens below.]
// [2026-12-10 cf-161 D55 owner ruling, dated: a FOURTH named lane — qwen4-35b-
// radiance-tp2 (2/0/0, the ruled mirror of its TP1 trio; the tp2 family rides the
// zero floor too). The strict law now stands for the five strict trios and a
// FIFTH collapsing lane still reddens below (the planted tooth runs unchanged).]
// [2026-12-12 cf-255 owner batched-round answers, dated: the Swift PAIR joins as
// the FIFTH named entry — BOTH ids (swift-qwen4-35b-radiance + -tp2) carry the
// ruled 1/0/0 (the owner's batched round named the pair together, sharing urgent
// rung 1 by the mirror precedent). The strict law now stands for the five strict
// trios and a SIXTH collapsing lane still reddens below (the planted tooth runs
// unchanged).]
// [AD-437 M9 re-freeze, dated: the amendment's surviving named lanes — the
// depth lane (the ex-long-context TP2) and the Swift PAIR; the strict law
// stands for flash-TP1 and a fourth collapsing lane still reddens below.]
const NAMED_NO_CHEAP_QUEUE = ['qwen3.8-flash-next-tp2',
                              'swift-qwen4-35b-tp1',
                              'swift-qwen4-35b-tp2'];
// The NAMED MIRROR RUNG (cf-161 D55 owner ruling, dated): the qwen4 TP pair is
// ONE family at two ranks and the owner ruled its catalog trio a MIRROR — the
// tp2 urgent 2 repeats the TP1's 2 instead of taking ladder rung 1 ("It mirrors
// its TP1 sibling's 0 by ruling, not by arithmetic; re-ranking the qwen4 pair
// against each other is the owner's lever alone" — the values hop-comment and
// DECISIONS D55; per-pod queues make the tie operationally safe). The urgent
// column's law keeps every tooth OUTSIDE the named pair: a tie between lanes
// that are not a named mirror pair reddens, the ladder must still strictly
// decrease BETWEEN pairs, and the rung-1 digit stays empty by ruling — planting
// any other lane onto an existing urgent value, or a second duplicate inside
// the pair, still reddens. This is the pairwise-name mechanism the low column
// already uses (ACCEPTED_LOW_TIES), restated for the urgent axis — not a
// relaxation.
// [2026-12-12 cf-255 owner batched-round answers, dated: the Swift PAIR joins as
// a SECOND named mirror rung — swift-qwen4-35b-radiance + -tp2 share urgent rung
// 1 by the mirror precedent (one model family sharing a rung, exactly the q435/-
// tp2 mechanism). The rung-1 digit is NO LONGER empty by ruling: the Swift pair
// occupies it as a named mirror. A tie outside these two named pairs still
// reddens.]
// [AD-437 M9 re-freeze, dated: the surviving named mirror rung — the Swift PAIR
// shares urgent rung 1 by the dated mirror precedent; the qwen4 pair left with
// the card's drops.]
const NAMED_MIRROR_RUNGS = [['swift-qwen4-35b-tp1', 'swift-qwen4-35b-tp2']];
function namedMirrorPair(a, b) {
  return NAMED_MIRROR_RUNGS.some(([x, y]) => (x === a && y === b) || (x === b && y === a));
}
for (const cls of ['urgent']) {
  const seen = new Map();
  for (const lane of LANES) {
    const v = lane[cls];
    if (seen.has(v)) {
      if (!namedMirrorPair(seen.get(v), lane.base))
        errs.push(`class column ${cls}: ${seen.get(v)} and ${lane.base} both use priority ${v} — the ${cls} column is cross-lane unique outside the NAMED mirror rungs (pairwise, the ACCEPTED_LOW_TIES mechanism; a new tie needs a ruling)`);
    } else seen.set(v, lane.base);
  }
  const vals = LANES.map(l => l[cls]);
  for (let i = 1; i < vals.length; i++)
    if (!(vals[i] < vals[i - 1] || (vals[i] === vals[i - 1] && namedMirrorPair(LANES[i - 1].base, LANES[i].base))))
      errs.push(`class column ${cls}: lane rank order not strictly decreasing (${vals.join(' > ')}) — only a NAMED mirror pair may share a rung`);
}
// The default column (AC5): cross-lane unique and strictly decreasing in
// lane rank OUTSIDE the two named lanes; the named pair sits at 0 == the
// ladder floor (their 0s are the exception, never a law).
{
  const unnamed = LANES.filter(l => !NAMED_NO_CHEAP_QUEUE.includes(l.base));
  const seen = new Map();
  for (const lane of unnamed) {
    if (seen.has(lane.def))
      errs.push(`class column def: ${seen.get(lane.def)} and ${lane.base} both use priority ${lane.def} — the def column is cross-lane unique outside the named amendment`);
    else seen.set(lane.def, lane.base);
  }
  const vals = unnamed.map(l => l.def);
  for (let i = 1; i < vals.length; i++)
    if (!(vals[i] < vals[i - 1])) errs.push(`class column def: unnamed lane rank order not strictly decreasing (${vals.join(' > ')})`);
  for (const lane of LANES.filter(l => NAMED_NO_CHEAP_QUEUE.includes(l.base)))
    if (lane.def !== 0)
      errs.push(`${lane.base}: the named no-cheap-queue amendment is default 0 == low 0 — its default reads ${lane.def}`);
}
function withinLaneErrors(lanes) {
  const bad = [];
  for (const lane of lanes) {
    if (NAMED_NO_CHEAP_QUEUE.includes(lane.base)) {
      if (!(lane.urgent > lane.def && lane.def === 0 && lane.low === 0))
        bad.push(`${lane.base}: named no-cheap-queue trio must be urgent > default == low == 0, got ${lane.urgent}/${lane.def}/${lane.low} — the dated amendment names BOTH flash lanes at the zero floor (D18/D19), never a general relaxation`);
    } else if (!(lane.urgent > lane.def && lane.def > lane.low)) {
      bad.push(`${lane.base}: trio not strictly decreasing within the lane (${lane.urgent}/${lane.def}/${lane.low})`);
    }
    if (lane.urgent < 0 || lane.def < 0 || lane.low < 0)
      bad.push(`${lane.base}: negative priority rung (${lane.urgent}/${lane.def}/${lane.low}) — the catalog ships only non-negative body.priority; negative rungs are UNVERIFIED behaviour and barred absent a fresh ruling (TEST_SPEC §3)`);
  }
  return bad;
}
errs.push(...withinLaneErrors(LANES));
errs.push(...lowTieErrors(LANES));  // LIVE read (cf-161 C04 fix round: the pairwise
//                                    rewrite dropped this base-carried call — without
//                                    it the tie law ran only against planted copies)
// Tooth (AC5): a planted non-strict trio (flash-TP1 low := its default) must
// redden — the named exception must not generalize by accident. [AD-437: the
// victim moved with the roster — flash-TP1 is the only strict trio left.]
{
  const planted = LANES.map(l => l.base === 'qwen3.8-flash-next-tp1' ? { ...l, low: l.def } : { ...l });
  if (!withinLaneErrors(planted).length) { console.log('M9-A2 is vacuous: a planted non-strict trio (flash-TP1 default == low) went unreported'); process.exit(1); }
}
// Teeth: the tie law must be able to fail, in BOTH directions. Half one: the
// shipped table itself carries the accepted zero-low ties — if the policy
// over-rejected, the real run above would already have reddened. Half two: a
// collision outside the named closure (flash-tp1 low := 0, joining the zero
// trio) must be reported.
{
  const planted = LANES.map(l => ({ ...l, low: l.base === 'qwen3.8-flash-next-tp1' ? 0 : l.low }));
  if (!lowTieErrors(planted).length) { console.log('M9-A2 is vacuous: the planted low collision (flash-TP1 low 0 joining the zero trio) went unreported'); process.exit(1); }
}
// The ctx law, live read + self-proving teeth (same philosophy as the tie
// teeth: a check that cannot fail cannot pass). Prose errors join the live
// verdict; the plants run in memory so the leg cannot rot into a rubber stamp.
// [AD-437: the victims moved with the roster — flash-TP1 the family-figure
// lane, flash-TP2 the 524288 divergence, swift-TP1 the 1048576 divergence.]
{
  const rawSrc = fs.readFileSync(process.argv[2], 'utf8');
  errs.push(...ctxProseErrors(rawSrc, models));
  const victim = 'qwen3.8-flash-next-tp1';
  if (!models[victim]) {
    errs.push(`ctx teeth cannot run: ${victim} row is absent — the D47 ctx law is unexercised until the row lands`);
  } else if (!ctxValueErr(victim, { ...models[victim], limit: { ...models[victim].limit, context: 200000 } })) {
    console.log(`M9-A2 ctx teeth vacuous: a planted limit.context 200000 on ${victim} went unreported`);
    process.exit(1);
  }
  // the divergence cuts BOTH ways — a divergent row silently collapsing back
  // to the family figure is the drift this map exists to catch, so the tooth
  // plants the collapse on BOTH divergence lanes.
  for (const depth of ['qwen3.8-flash-next-tp2', 'swift-qwen4-35b-tp1']) {
    if (!models[depth]) {
      errs.push(`ctx teeth cannot run: ${depth} row is absent — the ruled ctx divergence is unexercised until the row lands`);
    } else if (!ctxValueErr(depth, { ...models[depth], limit: { ...models[depth].limit, context: CTX_FIGURE } })) {
      console.log(`M9-A2 ctx teeth vacuous: a planted collapse of ${depth} to the family figure ${CTX_FIGURE} went unreported`);
      process.exit(1);
    }
  }
  const stripped = rawSrc.split('\n').map(l => /^\s*\/\//.test(l) ? '' : l).join('\n');
  if (!ctxProseErrors(stripped, models).length) {
    console.log('M9-A2 ctx teeth vacuous: a catalog with every commentary line stripped went unreported (the prose must name each row\'s ctx figure)');
    process.exit(1);
  }
}
if (errs.length) { console.log(errs.join('; ')); process.exit(1); }
JS
  node "$TMP/fleet.js" "$CAT" \
    || fail "M9[C05 + cf-161 re-pinned AD-437]: the four-lane radiance fleet contract is violated (flash-TP1 7/3/2 + flash-TP2 3/0/0 + swift-TP1 1/0/0 + swift-TP2 1/0/0 — the Swift pair mirrors urgent 1 by the dated mirror precedent; the low column's three zero-lane pairs named pairwise; D47 ctx PER ROW — flash-TP1 at the 262144 family figure, flash-TP2 at its ruled 524288, the Swift pair at their native 1048576, each row's figure named in the governing commentary) — designed-red only on regression"
  # M9-B: the frozen-delta law, re-frozen at the pre-ticket catalog (the cf-143
  # C15 precedent): base := the C15 base + the q27 trio, so the delta is exactly
  # the SIX new trio rows and nothing else. A seventh row can only arrive as a
  # deliberate later wave. (cf-205 C10 re-froze this era to the 70-pick route
  # catalog below — the first removal-admitting era, keyed to the D-P34 16.)
  python3 - "$CAT" <<'PY' \
    || fail "M9[C05 + cf-161/cf-205/cf-259 re-pinned AD-437]: the live gpu-ai row set is not the re-frozen base plus NO added rows (D19 delta contract, AD-437 re-freeze: named 27+3 trio departures + 6 arrivals, empty delta both directions)"
import re, subprocess, sys
# Parse the gpu-ai model keys with the same eval-as-object-literal trick the
# node legs use, but from python via node (single parser, no second dialect).
js = ("const fs=require('fs');const o=eval('('+fs.readFileSync(process.argv[1],'utf8')+')');"
      "console.log(Object.keys(((o.providerMetas||o.providers||{})['gpu-ai']||{}).models||{}).sort().join('\\n'))")
out = subprocess.run(["node", "-e", js, sys.argv[1]], capture_output=True, text=True)
assert out.returncode == 0, f"catalog parse failed: {out.stderr.strip()[:200]}"
live = out.stdout.split()
# Frozen base: the cf-143 C15 frozen 86 keys (read from this suite's own frozen
# constant — one source, no second snapshot to drift) plus the landed trios.
suite = open("tests/pipeline-models/surface.sh").read()
m = re.search(r"const CF143_BASE_KEYS = (\[[^\]]+\]);", suite)
assert m, "the frozen CF143_BASE_KEYS snapshot is gone from surface.sh — the delta law needs its base"
base = set(__import__("json").loads(m.group(1).replace("'", '"')))
base |= {"qwen3.8-flash-next-radiance", "qwen3.8-flash-next-radiance-urgent", "qwen3.8-flash-next-radiance-low",
         "qwen3.8-27b-radiance", "qwen3.8-27b-radiance-urgent", "qwen3.8-27b-radiance-low"}
# cf-161 C04 re-freeze (same precedent): the C05 six became history AND this
# run's six landed, so the base carries them all and the live delta adds
# NOTHING — a planted extra row still fails the exact equality.
want_added = set()
# U-6 C01 re-freeze (D-22), cf-161 C03 id: the base gains the fifth trio so the
# live delta stays exactly the six C05 rows above; the i4r trio lands as 'removed'
# (owner-gated Landing step 6, R-6) rather than widening want_added to nine rows.
base |= {"qwen3.8-27b-radiance-i4r", "qwen3.8-27b-radiance-i4r-urgent", "qwen3.8-27b-radiance-i4r-low"}
base |= {"qwen3.8-flash-next-radiance-tp1", "qwen3.8-flash-next-radiance-tp1-urgent",
         "qwen3.8-flash-next-radiance-tp1-low",
         "qwen3.8-27b-radiance-tp2", "qwen3.8-27b-radiance-tp2-urgent",
         "qwen3.8-27b-radiance-tp2-low"}
base |= {"qwen3.8-flash-next-radiance-i4r", "qwen3.8-flash-next-radiance-i4r-urgent",
         "qwen3.8-flash-next-radiance-i4r-low",
         "qwen3.8-flash-next-radiance-long-context",
         "qwen3.8-flash-next-radiance-long-context-urgent",
         "qwen3.8-flash-next-radiance-long-context-low"}
# cf-161 D40 re-freeze (2026-12-08, same precedent, one step up): the eighth
# trio lands WITH its lane, so the base carries it and the live delta stays
# EMPTY — a ninth trio or a fourth row still refuses the exact equality.
base |= {"qwen4-35b-radiance", "qwen4-35b-radiance-urgent", "qwen4-35b-radiance-low"}
# cf-161 D55 re-freeze (2026-12-10, same precedent, one step up): the NINTH trio
# lands WITH its lane, so the base carries it and the live delta stays EMPTY —
# a tenth trio or a fourth vllm-class row still refuses the exact equality.
base |= {"qwen4-35b-radiance-tp2", "qwen4-35b-radiance-tp2-urgent", "qwen4-35b-radiance-tp2-low"}
# cf-179 C04 re-freeze (2026-12-09, same precedent, one step up on the D55 base):
# gains the ten route:* alias rows (D16 additive catalog) and the live delta
# stays EMPTY - an eleventh row still refuses the exact equality.
base |= {"route:planning", "route:research", "route:explore", "route:code",
         "route:runner", "route:flash-local", "route:urgent", "route:low",
         "route:dense-local", "route:large-context"}
# cf-205 re-freeze (2026-12-11, owner rulings D-P13/D-P14, same precedent, one
# step up): the base gains the 18 role×difficulty rows (C02) and the eight new
# urgency-tier rows (C03) — the catalog twins the c1 parity arbiter requires and
# the same 26 names M8-A2 carries. Until those chunks land the rows show as
# `removed`, the designed catalog-red window; the exact equality still refuses a
# row beyond the set.
base |= {"route:coord", "route:coord-easy", "route:coord-hard",
         "route:dev", "route:dev-easy", "route:dev-hard",
         "route:test", "route:test-easy", "route:test-hard",
         "route:review-full", "route:review-full-easy", "route:review-full-hard",
         "route:deploy", "route:deploy-easy", "route:deploy-hard",
         "route:debug", "route:debug-easy", "route:debug-hard",
         "route:interactive", "route:high", "route:normal",
         "route:interactive-q435", "route:urgent-q435", "route:high-q435",
         "route:normal-q435", "route:low-q435"}
# cf-205 C07 re-freeze (2026-12-12, owner ruling D-P32, same precedent, one
# step up): the base gains the 24 role×tier composed rows — the catalog twins
# the c1 parity arbiter requires and the same 24 names M8-A2 carries, growing
# the cf-205 era set to 50. Until C07 lands they show as `removed`, the
# designed catalog-red window; the exact equality still refuses a row beyond
# the set.
base |= {"route:coord-interactive", "route:coord-urgent", "route:coord-normal", "route:coord-low",
         "route:dev-interactive", "route:dev-urgent", "route:dev-high", "route:dev-low",
         "route:test-interactive", "route:test-urgent", "route:test-high", "route:test-low",
         "route:review-full-interactive", "route:review-full-urgent", "route:review-full-high", "route:review-full-low",
         "route:deploy-interactive", "route:deploy-urgent", "route:deploy-high", "route:deploy-low",
         "route:debug-interactive", "route:debug-urgent", "route:debug-high", "route:debug-low"}
# cf-205 C10 re-freeze (2026-12-13, owner directive 5 of the 3rd reopen, D-P34;
# chunks/C10.md Tests): M8-A2's law restated at M9's parse point — the same
# era, one step up, the FIRST catalog era that ADMITS REMOVALS and the admit is
# keyed to the D-P34-named set: the 16 retired route picks LEAVE the base (the
# removed half of the delta keeps refusing anything else), the 26 grammar
# twins JOIN it (coord-high + explore/research/code ×6 + plan ×7), and the
# route era now numbers the owner's 70 picks over the untouched raw 110
# (D-P35 Q3 keep ruling — T1 owns the raw surface). Until the C10 dev lands,
# the twins read as `removed` and the retirements as `added`: the designed
# catalog-red window, self-labelled below; a foreign key keeps the bare drift
# reading.
CF205_V3_RETIRED = {"route:planning", "route:flash-local", "route:dense-local", "route:runner",
                    "route:urgent", "route:low", "route:large-context", "route:interactive",
                    "route:high", "route:normal", "route:interactive-q435", "route:urgent-q435",
                    "route:high-q435", "route:normal-q435", "route:low-q435", "route:coord-normal"}
CF205_V3_ADDED = {"route:coord-high",
                  "route:explore-low", "route:explore-high", "route:explore-urgent",
                  "route:explore-interactive", "route:explore-hard", "route:explore-easy",
                  "route:research-low", "route:research-high", "route:research-urgent",
                  "route:research-interactive", "route:research-hard", "route:research-easy",
                  "route:code-low", "route:code-high", "route:code-urgent",
                  "route:code-interactive", "route:code-hard", "route:code-easy",
                  "route:plan", "route:plan-low", "route:plan-high", "route:plan-urgent",
                  "route:plan-interactive", "route:plan-hard", "route:plan-easy"}
assert CF205_V3_RETIRED <= base, ("M9-B era ledger: a named retirement is already absent from the 50-row "
                                  "history base — the M8-A2 and M9-B era lists disagree")
base = (base - CF205_V3_RETIRED) | CF205_V3_ADDED
# cf-255 re-freeze (2026-12-12, same precedent, one step up on the cf-205 C07
# base) UNION at the 2026-12-13 sync (D-P40 law): the Swift PAIR's six catalog
# rows land WITH their lanes (the TENTH + ELEVENTH trios), so the merged base
# carries them on top of the C10 era and the live delta stays EMPTY — a seventh
# trio or a fourth vllm-class row still refuses the exact equality.
base |= {"swift-qwen4-35b-radiance", "swift-qwen4-35b-radiance-urgent",
          "swift-qwen4-35b-radiance-low",
          "swift-qwen4-35b-radiance-tp2", "swift-qwen4-35b-radiance-tp2-urgent",
          "swift-qwen4-35b-radiance-tp2-low"}
# cf-205 C15 re-freeze (2026-12-14, owner rulings D-P46/D-P47; chunks/C15.md
# Tests-3): the same era law at the same parse point, one step up — the T1 client
# flip PROVIDER-MOVES the named 83 llama-swap-only picks OUT of gpu-ai into the
# keyless `gpu-llama` provider (C10-era template: a REMOVAL-admitting era keyed to
# a named set, BY OWNER RULING not drift). Rows are moved, never deleted: the
# whole-file 186 census and the landed-intact byte equality under
# providers["gpu-llama"].models are graded by tests/cf178-hop H6's c15_ledger and
# charts/llama-swap/tests/test_catalog_contract.py::test_c15_second_provider_shape;
# this leg keeps the gpu-ai FREEZE law: after the re-freeze the base carries the
# owner's 70 route picks and the 33 trio rows (plus the 3 commented vllm rows),
# and until the C15 dev lands the 83 read as `added` — the designed catalog-red
# window, self-labelled; an 84th disappearance (removed beyond the vllm trio) or
# a 104th survivor (a named row still live under gpu-ai) keeps refusing the exact
# equalities.
CF205_C15_MOVED = {
    "home-3b-v3", "home-3b-v3-gpu", "local/qwen3.8-27b", "ornith-1.5-122b-q3", 
    "ornith-1.5-122b-q4", "ornith-1.5-122b-q5", "ornith-1.5-122b-q6", 
    "ornith-1.5-122b-strata-q4", "qwen3-vl-2b-bf16", "qwen3-vl-2b-bf16:caption", 
    "qwen3-vl-2b-bf16:tags", "qwen3-vl-2b-q4", "qwen3-vl-2b-q4:caption", 
    "qwen3-vl-2b-q4:tags", "qwen3-vl-2b-q8", "qwen3-vl-2b-q8:caption", 
    "qwen3-vl-2b-q8:tags", "qwen3-vl-30b-a3b", "qwen3-vl-30b-a3b-bf16", 
    "qwen3-vl-30b-a3b-bf16:caption", "qwen3-vl-30b-a3b-bf16:tags", 
    "qwen3-vl-30b-a3b-q4", "qwen3-vl-30b-a3b-q4:caption", 
    "qwen3-vl-30b-a3b-q4:tags", "qwen3-vl-30b-a3b-q8", 
    "qwen3-vl-30b-a3b-q8:caption", "qwen3-vl-30b-a3b-q8:tags", 
    "qwen3-vl-30b-a3b-thinking-bf16", "qwen3-vl-30b-a3b-thinking-q4", 
    "qwen3-vl-30b-a3b-thinking-q8", "qwen3-vl-4b", "qwen3-vl-4b-bf16", 
    "qwen3-vl-4b-bf16:caption", "qwen3-vl-4b-bf16:tags", "qwen3-vl-4b-q4", 
    "qwen3-vl-4b-q4:caption", "qwen3-vl-4b-q4:tags", "qwen3-vl-4b-q8", 
    "qwen3-vl-4b-q8:caption", "qwen3-vl-4b-q8:tags", "qwen3-vl-4b-thinking-bf16", 
    "qwen3-vl-4b-thinking-q4", "qwen3-vl-4b-thinking-q8", "qwen3-vl-8b", 
    "qwen3-vl-8b-bf16", "qwen3-vl-8b-bf16:caption", "qwen3-vl-8b-bf16:tags", 
    "qwen3-vl-8b-q4", "qwen3-vl-8b-q4:caption", "qwen3-vl-8b-q4:tags", 
    "qwen3-vl-8b-q8", "qwen3-vl-8b-q8:caption", "qwen3-vl-8b-q8:tags", 
    "qwen3.6-27b-q6", "qwen3.6-27b-q8", "qwen3.6-35b-a3b-1m", 
    "qwen3.6-35b-a3b-bf16", "qwen3.6-35b-a3b-q6", "qwen3.6-35b-a3b-q8", 
    "qwen3.6-35b-a3b-q8-visual", "qwen3.8", "qwen3.8-27b-bf16", "qwen3.8-27b-q4", 
    "qwen3.8-27b-q6", "qwen3.8-27b-q8", "qwen3.8-27b-q8-1m", 
    "qwen3.8-27b-q8-visual", "qwen3.8-flash-next-heretic-q4", 
    "qwen3.8-flash-next-orca-q6", "qwen3.8-flash-next-q3", "qwen3.8-flash-next-q4", 
    "qwen3.8-flash-next-strata", "qwen3.8-flash-next-strata-orca", 
    "qwen3.8-flash-next-strata-q4", "qwen36-heretic", "qwen36-huihui", 
    "qwen38-ara", "qwen38-heretic", "qwen38-humanlike", "qwen38-orca", 
    "qwen38-orca-f16", "qwen38-rana", "whisper-large-v3"
}
assert len(CF205_C15_MOVED) == 83, "C15 era ledger: the moved list must number 83 distinct names"
assert not any(k.startswith("route:") for k in CF205_C15_MOVED), \
    "C15 era ledger: T1 moves raw picks, never route picks — the 70-pick era stays under gpu-ai"
assert CF205_C15_MOVED <= base, ("C15 era ledger: a named move is already absent from the history base — "
                                 "the M8-A2 and M9-B era lists disagree")
base = base - CF205_C15_MOVED
assert len([k for k in base if not k.startswith("route:")]) == 36, \
    "C15 era ledger: the re-frozen gpu-ai raw base must be the 33 trio rows + the 3 commented vllm rows"
# cf-259 re-freeze (2026-12-14, owner ruling Q12 / DECISIONS D18; chunks/C03.md
# Tests): the 11th base `review-chunk` adds its seven picks to the route era —
# the same removal-admitting template one step up, keyed to the named seven.
# Until the C03 dev lands the seven catalog picks they read as `removed`: the
# designed catalog-red window, self-labelled below.
CF259_REVIEW_CHUNK_SEVEN = {"route:review-chunk", "route:review-chunk-low",
                            "route:review-chunk-high", "route:review-chunk-urgent",
                            "route:review-chunk-interactive", "route:review-chunk-hard",
                            "route:review-chunk-easy"}
base |= CF259_REVIEW_CHUNK_SEVEN
assert len([k for k in base if k.startswith("route:")]) == 77, \
    "cf-259 era ledger: the re-frozen route era must number 77 picks (70 + the named seven)"
# AD-437 RE-FREEZE (2026-12-21, owner card GPU model fleet cleanup, same
# precedent, one step up): the card's drops retire NINE trios (27 rows) plus
# the dead vllm trio (3 rows the era law kept on the base since cf-143), and
# the survivors re-key in — the ex-long-context TP2 lane and the Swift TP1 id
# join (6 rows). The live delta is EMPTY in both directions against the new
# base; a foreign row still refuses the exact equality.
AD437_REMOVED = {"qwen3.8-flash-next-radiance", "qwen3.8-flash-next-radiance-urgent", "qwen3.8-flash-next-radiance-low",
                 "qwen3.8-27b-radiance", "qwen3.8-27b-radiance-urgent", "qwen3.8-27b-radiance-low",
                 "qwen3.8-27b-radiance-tp2", "qwen3.8-27b-radiance-tp2-urgent", "qwen3.8-27b-radiance-tp2-low",
                 "qwen3.8-27b-radiance-i4r", "qwen3.8-27b-radiance-i4r-urgent", "qwen3.8-27b-radiance-i4r-low",
                 "qwen3.8-flash-next-radiance-i4r", "qwen3.8-flash-next-radiance-i4r-urgent", "qwen3.8-flash-next-radiance-i4r-low",
                 "qwen3.8-flash-next-radiance-long-context", "qwen3.8-flash-next-radiance-long-context-urgent", "qwen3.8-flash-next-radiance-long-context-low",
                 "qwen4-35b-radiance", "qwen4-35b-radiance-urgent", "qwen4-35b-radiance-low",
                 "qwen4-35b-radiance-tp2", "qwen4-35b-radiance-tp2-urgent", "qwen4-35b-radiance-tp2-low",
                 "swift-qwen4-35b-radiance", "swift-qwen4-35b-radiance-urgent", "swift-qwen4-35b-radiance-low",
                 "qwen3.8-27b-vllm", "qwen3.8-27b-vllm-urgent", "qwen3.8-27b-vllm-low"}
AD437_ADDED = {"qwen3.8-flash-next-tp2", "qwen3.8-flash-next-tp2-urgent", "qwen3.8-flash-next-tp2-low",
               "swift-qwen4-35b-tp1", "swift-qwen4-35b-tp1-urgent", "swift-qwen4-35b-tp1-low"}
assert AD437_REMOVED <= base, "AD-437 era ledger: a named removal is already absent from the history base — the M8-A2 and M9-B era lists disagree"
base = (base - AD437_REMOVED) | AD437_ADDED
# AD-437 C20 (dated): the two base-era trios re-key radiance-free.
for _old, _new in (("qwen3.8-flash-next-radiance-tp1", "qwen3.8-flash-next-tp1"),
                   ("swift-qwen4-35b-radiance-tp2", "swift-qwen4-35b-tp2")):
    for _suf in ("", "-urgent", "-low"):
        base = base - {_old + _suf} | {_new + _suf}
assert len([k for k in base if not k.startswith("route:")]) == 12, \
    "AD-437 era ledger: the gpu-ai raw base must be the four surviving trios (12 rows)"
# [AD-437 REWORK step, dated 2026-12-22 (C13, mirrors the M8-A2 re-freeze): the
# C11 owner-floor ingest is the era's ONE admitted addition — the four rows the
# owner re-added in the main checkout (DECISIONS REWORK: verbatim, the embedding
# duplicate is ruled data, not drift). want_added names them; a fifth foreign row
# still refuses the exact equality.]
AD437R_OWNER_FLOOR = {"lane:flash-tp1-524k", "lane:swift-tp2-1m", "qwen3-embedding-0.6b",
                      "radiance-long-context/qwen3.8-flash-next-radiance-long-context"}
want_added = AD437R_OWNER_FLOOR | {"Fast", "Smart"}  # AD-437 C20 tier picks
want_removed = set()
added = set(live) - base
removed = base - set(live)
assert added == want_added, (f"rows added vs the AD-437 re-frozen base: {sorted(added)[:6]}… — want EXACTLY "
                             "the four owner floor rows (the base carries the owner's 77 route picks and the "
                             "12 surviving trio rows; a survivor, a foreign row, or a floor row renamed is a "
                             "wave the test session did not author)")
assert removed == want_removed, (
    "rows removed vs the AD-437 re-frozen base: "
    f"{sorted(removed)} — want NONE (the named departures landed with the card; a row gone "
    "OUTSIDE them is drift)")
PY
  # M9-C: [AD-437 re-freeze, dated: the peers/evidence unit retired — the
  # all-peers-out law (Q11) emptied the peers map and the evidence yaml files
  # were git-rm'd with the era. The serving fact now rides each lane's OWN
  # app-template Deployment (M8-B pins the authoring site); this leg keeps the
  # negative: no hop on either cluster advertises any radiance id.]
  python3 - <<'PYEOF' || fail "M9[C05 + cf-160 C02 re-pinned AD-437]: a llama-swap peer hop advertises a radiance id — the all-peers-out law (Q11) left the peers map empty"
import sys, yaml
gpu = yaml.safe_load(open("services/gpu/prod/values.yaml"))
ai = yaml.safe_load(open("services/gpu-ai/prod/values.yaml"))
gpu_peers = ((gpu.get("llama-swap") or {}).get("config") or {}).get("peers") or {}
ai_peers = ((ai.get("llama-swap") or {}).get("config") or {}).get("peers") or {}
errs = []
for name, peers in (("gpu", gpu_peers), ("gpu-ai", ai_peers)):
    for hop, h in peers.items():
        models = h.get("models") or []
        if any("radiance" in str(m) for m in models):
            errs.append(f"{name} peers.{hop} advertises {models} — the all-peers-out law (Q11) retired every hop; a revived hop is an owner act")
if errs:
    print("; ".join(errs), file=sys.stderr); sys.exit(1)
PYEOF
  # M9-D: the shadow bar and the solver-invisibility bar for each new wire id.
  python3 - <<'PY' || fail "M9[C05]: a new radiance wire id shadows a local llama-swap model id, or sits in the outer models/matrix (peers are invisible to the solver — coexistence stays operator discipline)"
import yaml
def model_ids(cfg):
    out = set((cfg or {}).get("models") or {})
    for fam, spec in ((cfg or {}).get("families") or {}).items():
        for quant, rung in ((spec or {}).get("quants") or {}).items():
            out.add((rung or {}).get("id") or f"{fam}-{quant}")
    return out
chart = yaml.safe_load(open("charts/llama-swap/values.yaml"))
# cf-160 C02: the shadow bar spans BOTH cluster overlays now — the radiance
# wire ids must stay peer-only wherever a router serves them (gpu hosts the
# hops; gpu-ai keeps strata + its dormant history).
outers = [(yaml.safe_load(open(f"services/{c}/prod/values.yaml")).get("llama-swap") or {}).get("config") or {}
          for c in ("gpu-ai", "gpu")]
ids = model_ids(chart.get("config") or {})
for o in outers:
    ids |= model_ids(o)
for wire in ("qwen3.8-flash-next-tp1", "qwen3.8-flash-next-tp2",
             "swift-qwen4-35b-tp1", "swift-qwen4-35b-tp2",
             "swift-flash-tp2"):
    assert wire not in ids, f"{wire} is a LOCAL llama-swap model id — it would shadow its own unqualified peer"
    assert not any(wire in str(o.get("matrix", "")) for o in outers), f"{wire} appears in an outer matrix — peers stay out of the arena"
PY
  # M9-E: the serving-fact guard extended to the surviving ids (the C05 half
  # of the M4 no-op guard — every id the tables name must be served
  # somewhere). [AD-437 re-pin: the wire list is the shipped roster.]
  for id in qwen3.8-flash-next-tp1 qwen3.8-flash-next-tp2 \
            swift-qwen4-35b-tp1 swift-qwen4-35b-tp2; do
    grep -qF "$id" services/gpu/prod/values.yaml \
      || fail "M9[C05 AC2 + cf-160 C02 re-pinned AD-437]: '$id' is absent from the gpu serving authority (lane blocks) — the tables must never name an unserved id"
  done
  ban_a='fp8'; ban_b='v4'
  if grep -qF "${ban_a}${ban_b}" services/gpu/prod/values.yaml services/gpu-ai/prod/values.yaml \
     || grep -qE "${ban_a}_${ban_b}" services/gpu/prod/values.yaml services/gpu-ai/prod/values.yaml; then
    fail "M9[cf-161 C03 AC3]: a retired U-6 dtype-era token sits on a serving authority — the strings are barred from every live surface"
  fi
  # M9-F: the pipeline-models opt-in sentence on source AND generated twin.
  # [AD-437 re-pin: the 27b-TP2 id left with the drops — the 502-while-idle
  # needle moves to the shipped resting-lane sentences: the flash-TP1 row's
  # never-a-default + loud-502 pairing, and the dense-local row's 502 law.]
  for f in "$PM_SRC" "$PM_GEN"; do
    python3 "$TMP/win.py" --ci "$f" 900 'qwen3.8-flash-next-tp1' 'never a default' \
      || fail "M9[C05 re-pinned AD-437]: $f names the flash-TP1 lane without its never-a-default sentence (the resting opt-in lane law)"
    python3 "$TMP/win.py" --ci "$f" 900 'qwen3.8-flash-next-tp1' '502' \
      || fail "M9[C05 re-pinned AD-437]: $f names the flash-TP1 lane without the 502-while-idle law (the resting lane refuses loudly)"
    python3 "$TMP/win.py" --ci "$f" 900 'qwen3.8-27b-radiance' '502' \
      || fail "M9[C05 re-pinned AD-437]: $f's dense-local row lost the 502-while-idle law (the resting lane refuses loudly — the D20 accepted consequence)"
  done
  ok "M9[C05 + cf-161/cf-205/cf-259 re-pinned AD-437]: four-trio radiance fleet — flash-TP1 7/3/2 strict + three named no-cheap-queue trios (flash-TP2 3/0/0, the Swift PAIR 1/0/0 mirroring urgent 1 by the dated mirror precedent); the urgent column cross-lane unique outside the NAMED mirror rung and strictly decreasing between rungs, the def column unique outside the three NAMED zero lanes, no negative rung, ALL THREE low-column zero pairs named pairwise (the python twin checks the same set both directions); D47 ctx PER ROW: flash-TP1 at the 262144 family figure, flash-TP2 at its ruled 524288, the Swift pair at their native 1048576, each row's figure named in the governing commentary, four ctx teeth self-proven (planted 200000, planted collapses on both divergence lanes, stripped prose); radiance census 12 rows; frozen delta vs the AD-437 re-frozen base == EMPTY both directions (the named 27+3 trio departures + 6 arrivals landed with the card) + all-peers-out negative (no hop advertises a radiance id, Q11) + shadow/matrix bars for every surviving wire id + serving-authority guard + the PM opt-in/502-while-idle sentences on source and mirror)"
fi

# --- cf-259 C03: the field → alias section + the 11th base (M10..M15) ---------
#
# Opt-in ids (the M8/M9 posture): the bare M1..M7 default set is the plan's
# Commands regression line and stays byte-green across the wave; C03 dev and
# the reviewers run `bash tests/pipeline-models/surface.sh M10 M11 M12 M13
# M14 M15`. Designed red until the C03 dev lands the doctrine section and the
# review-chunk wave (chunks/C03.md Tests d2..d5, d9, d10).

# The new section, extracted once per arm; a missing section is the designed
# red (C03's first doctrine task), never a silent pass.
pm_section() {
  python3 - "$PM_SRC" "$TMP/pm-section.md" <<'PY' || return 1
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?ms)^#{1,4}[^\n]*Board routing dropdowns[^\n]*\n(.*?)(?=^#{1,4} |\Z)", text)
if not m:
    print("no 'Board routing dropdowns' section in pipeline-models — designed red until C03 dev lands it")
    sys.exit(1)
open(sys.argv[2], "w", encoding="utf-8").write(m.group(0))
PY
}

# The chart's derived route suffix set — the same derivation the litellm census
# uses, read off the render's source so the doctrine names only real rows.
# [AD-437 ROUND-3 C16, dated: post-F4 the grammar rows live in the impl class
# (DECISIONS :52) — the suffix derivation accepts both name classes; the
# emitted keys are bare suffixes either way.]
chart_route_suffixes() {
  grep -oE 'model_name: (impl:)?route[:\-][a-z0-9-]+' charts/litellm/values.yaml \
    | sed -E 's/model_name: (impl:)?route[:\-]//' | sort -u
}

if want m10; then
  pm_section || fail "M10[cf-259 C03 AC2]: the doctrine section is missing (designed red until C03 dev)"
  chart_route_suffixes >"$TMP/chart-routes.txt"
  # The checker lives in a FILE so the teeth run the SAME program against a
  # planted copy (the earlier inline mini-checker had inverted polarity: it
  # exited 0 on DETECTING the plant, under `&& fail` — so the teeth fired on
  # success).
  cat >"$TMP/m10check.py" <<'PY'
import re, sys
sec = open(sys.argv[1], encoding="utf-8").read()
chart = set(open(sys.argv[2]).read().split())
names = set()
for m in re.finditer(r"route[:\-]([a-z0-9-]+)", sec):
    names.add(m.group(1))
errs = []
if not names:
    errs.append("the section names no route: alias at all — the FIELD → NAME step is its job")
stray = sorted(n for n in names if n not in chart)
if stray:
    errs.append(f"the section names aliases no rendered row carries: {stray} — every alias the section names must resolve to a model_list row (AC2)")
if "large" in names:
    errs.append("route:large appears in the section — the hosted leg is DEFERRED (Q14/D19); an alias with no chart row is exactly the drift the discovery-first law exists to catch")
if "planning" in names:
    errs.append("route:planning appears — retired by D-P34, the section may not resurrect it")
if errs:
    print("; ".join(errs)); sys.exit(1)
print(f"all-{len(names)}-resolve")
PY
  python3 "$TMP/m10check.py" "$TMP/pm-section.md" "$TMP/chart-routes.txt" \
    || fail "M10[cf-259 C03 AC1/AC2]: the section's route names fail the derived-set pins (reason above)"
  # Teeth: a planted route:large (and a planted retired route:planning) each
  # must make the SAME checker exit nonzero.
  python3 - "$TMP/pm-section.md" "$TMP/m10-large.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t + "\nLarge resolves to `route:large`.\n")
PY
  python3 - "$TMP/pm-section.md" "$TMP/m10-planning.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
open(sys.argv[2], "w", encoding="utf-8").write(t + "\nSuperseded by `route:planning` (plant).\n")
PY
  python3 "$TMP/m10check.py" "$TMP/m10-large.md" "$TMP/chart-routes.txt" >/dev/null 2>&1 \
    && fail "M10 teeth: a seeded route:large passed the checker — the ban is inert"
  python3 "$TMP/m10check.py" "$TMP/m10-planning.md" "$TMP/chart-routes.txt" >/dev/null 2>&1 \
    && fail "M10 teeth: a seeded retired route:planning passed the checker — the ban is inert"
  grep -q 'review-chunk' "$TMP/chart-routes.txt" \
    || fail "M10[cf-259 C03 AC2]: the chart carries no route:review-chunk row — the C03 dev has not landed the 7 rows (designed red)"
  ok "M10[cf-259 C03 AC1/AC2]: every route: name the section carries resolves to a rendered row; route:large/route:planning banned with same-checker teeth"
fi

if want m11; then
  pm_section || fail "M11[cf-259 C03 AC3]: the doctrine section is missing (designed red until C03 dev)"
  # The collapse, stated: Easy≡Small→-easy, Medium→base, Default→no override,
  # Large→inherit-and-report naming the follow-up card.
  python3 "$TMP/win.py" --ci "$TMP/pm-section.md" 700 'small' 'easy' \
    || fail "M11[cf-259 C03 AC3/D3]: the section does not collapse Small onto the -easy cell in one passage"
  python3 "$TMP/win.py" --ci "$TMP/pm-section.md" 700 'medium' 'base' \
    || fail "M11[cf-259 C03 AC3/D3]: the section does not state Medium as the role's BASE row"
  python3 "$TMP/win.py" --ci "$TMP/pm-section.md" 700 'default' 'override' \
    || fail "M11[cf-259 C03 AC3]: the section does not state Default as no lane override"
  python3 "$TMP/win.py" --ci "$TMP/pm-section.md" 1200 'large' 'inherit' \
    || fail "M11[cf-259 C03 AC3/Q14]: the section does not resolve Large to inherit-and-report (the deferred hosted leg)"
  # Teeth on fabricated sections (runnable at HEAD): the correct collapse
  # passes a section checker, a Medium→-hard swap fails it.
  cat >"$TMP/collapse.py" <<'PY'
# The collapse checker as a pure function of the section text: each ruling's
# needle group must co-locate. Exit 0 = the collapse is stated.
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
groups = [("small", "easy"), ("medium", "base"), ("default", "override"),
          ("large", "inherit")]
def window_ok(a, b, span=1200):
    ia = [m.start() for m in re.finditer(re.escape(a), text)]
    ib = [m.start() for m in re.finditer(re.escape(b), text)]
    return any(abs(x - y) <= span for x in ia for y in ib)
missing = [f"{a}->{b}" for a, b in groups if not window_ok(a, b)]
if missing:
    print(f"collapse not stated: {missing}"); sys.exit(1)
print("collapse-ok")
PY
  printf '%s\n' "Difficulty: Easy and Small both resolve to route:<role>-easy. Medium resolves to the role's base row. Default is no lane override. Large has no served endpoint this ticket: a Large card resolves to inherit and the run reports the missing endpoint, naming the follow-up card." >"$TMP/m11-good.md"
  python3 "$TMP/collapse.py" "$TMP/m11-good.md" >/dev/null \
    || fail "M11 teeth: the correct collapse copy failed its own checker — the checker is broken"
  printf '%s\n' "Difficulty: Easy and Small both resolve to route:<role>-easy. Medium resolves to route:<role>-hard. Default is no lane override. Large resolves to inherit." >"$TMP/m11-swap.md"
  python3 "$TMP/collapse.py" "$TMP/m11-swap.md" >/dev/null 2>&1 \
    && fail "M11 teeth: a copy swapping Medium onto -hard passed the collapse checker"
  ok "M11[cf-259 C03 AC3]: the collapse is stated (Easy≡Small→-easy, Medium→base, Default→no override, Large→inherit-and-report); the Medium→hard swap reddens"
fi

if want m12; then
  pm_section || fail "M12[cf-259 C03 AC4]: the doctrine section is missing (designed red until C03 dev)"
  python3 "$TMP/win.py" --ci "$TMP/pm-section.md" 900 'skip' 'routes nothing' \
    || python3 "$TMP/win.py" --ci "$TMP/pm-section.md" 900 'skip' 'stage' \
    || fail "M12[cf-259 C03 AC4/D4]: Skip is not recorded as a non-routing stage-skip in one passage"
  python3 "$TMP/win.py" --ci "$TMP/pm-section.md" 900 'skip' 'boards' \
    || fail "M12[cf-259 C03 AC4]: the Skip row does not cite the boards Lifecycle precedence (cited, never restated)"
  # Teeth: a copy routing Skip to any alias must redden the non-routing pin.
  printf '%s\n' "Effort: test set to Skip resolves to route:test-hard (plant)." >"$TMP/m12-bad.md"
  if python3 "$TMP/win.py" --ci "$TMP/m12-bad.md" 900 'skip' 'routes nothing' >/dev/null 2>&1 \
     || python3 "$TMP/win.py" --ci "$TMP/m12-bad.md" 900 'skip' 'stage' >/dev/null 2>&1; then
    fail "M12 teeth: a copy routing Skip to an alias passed the non-routing pin"
  fi
  ok "M12[cf-259 C03 AC4]: Skip routes NOTHING and cites the boards precedence; the alias-routing copy reddens"
fi

if want m13; then
  pm_section || fail "M13[cf-259 C03 AC5]: the doctrine section is missing (designed red until C03 dev)"
  # Precedence, ORDERED: the chains are positional laws (fields before
  # Model(s); the field before the label), so the checker grades sequence,
  # not mere co-location.
  cat >"$TMP/precedence.py" <<'PY'
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
errs = []
def first(pat):
    m = re.search(pat, text)
    return m.start() if m else None
# chain 1: dropdowns when populated -> else the checked Model(s) -> else inherit
d, m_, i = first(r"dropdowns[^.]{0,40}populated"), first(r"model\(s\)"), first(r"inherit")
if not (d is not None and m_ is not None and i is not None and d < m_ < i):
    errs.append(f"the routing chain does not read fields -> Model(s) -> inherit in order (d={d}, m={m_}, i={i})")
# chain 2 (AD-386 C03 re-pin): Provider label -> else assume Local. The field
# leg retired with AD-296 C04 (never re-demanded); the ask-on-unlabeled leg is
# struck by the owner's 2026-12-19 instruction — an unlabeled card assumes
# Local at every entry, no question, label + specific answers still route.
l, a = first(r"provider.{0,4}:?.{0,3}label"), first(r"assume[^.]{0,60}local|default[s]? to[^.]{0,40}local")
if l is None or a is None:
    errs.append("the provider chain needles are absent (label / assume-Local)")
elif not (l < a):
    errs.append(f"the provider chain does not read label -> assume-Local in order (l={l}, a={a})")
# lane-wins + tier-as-client-variant
if not re.search(r"(wins the lane|difficulty[^.]{0,80}lane)", text):
    errs.append("no 'Difficulty wins the lane' statement")
if not re.search(r"client[- ]side[^.]{0,60}variant|effort variant", text):
    errs.append("no tier-as-client-side-effort-variant statement")
# Large outranks Provider
if not re.search(r"large[^.]{0,120}outranks|outranks[^.]{0,120}provider", text):
    errs.append("no 'Difficulty: Large outranks the Provider field' statement")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("precedence-ok")
PY
  python3 "$TMP/precedence.py" "$TMP/pm-section.md" \
    || fail "M13[cf-259 C03 AC5]: the precedence sentences fail the ordered-chain pins (reason above)"
  # Teeth: a copy reversing fields-vs-Model(s) order must redden.
  printf '%s\n' "Routing resolves the checked Model(s) checklist first, else the dropdowns when populated, else inherit. The Provider: label wins, then the provider\` field, then ask-on-unlabeled. Difficulty wins the lane and the tier word arrives client-side as an effort variant. Difficulty: Large outranks the Provider field." >"$TMP/m13-reversed.md"
  python3 "$TMP/precedence.py" "$TMP/m13-reversed.md" >/dev/null 2>&1 \
    && fail "M13 teeth: a copy reversing the fields-vs-Model(s) order passed the precedence checker"
  ok "M13[cf-259 C03 AC5; AD-386 C03 re-pin]: both chains ordered (fields→Model(s)→inherit; label→assume-Local — the ask-on-unlabeled leg struck), lane-wins + tier-as-variant + Large-outranks-Provider stated; the reversed copy reddens"
fi

if want m14; then
  pm_section || fail "M14[cf-259 C03 AC10]: the doctrine section is missing (designed red until C03 dev)"
  cat >"$TMP/m14check.py" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
errs = []
if re.search(r"dropdownItems", text):
    errs.append("the section carries a dropdownItems-style enumeration — the option lists live in CUSTOM_FIELD_SPEC, cited not duplicated (AC10)")
if re.search(r"swift-qwen|qwen4-35b|qwen3\.8-flash-next|hosted_vllm", text, re.I):
    errs.append("a served model id appears in the section — the route-ids-only law holds; the VALUES file is the chart (AC10)")
if "CUSTOM_FIELD_SPEC" not in text:
    errs.append("the section does not cite CUSTOM_FIELD_SPEC as the roster's home")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("no-duplication")
PY
  python3 "$TMP/m14check.py" "$TMP/pm-section.md" \
    || fail "M14[cf-259 C03 AC10]: the section duplicates what it must cite (reason above)"
  # Teeth: a copy pasting the Difficulty option list or a served id must make
  # the SAME checker exit nonzero (the inline mini-checker's first cut had
  # inverted polarity — it exited 0 on detecting the plant, under `if`).
  cat "$TMP/pm-section.md" >"$TMP/m14-paste.md"
  printf '%s\n' "Stored options: Default, Easy, Hard, Small, Medium, Large. Backend: hosted_vllm/swift-qwen4-35b-radiance-tp2." >>"$TMP/m14-paste.md"
  python3 "$TMP/m14check.py" "$TMP/m14-paste.md" >/dev/null 2>&1 \
    && fail "M14 teeth: a copy pasting the option list + a served id passed the no-duplication pin"
  ok "M14[cf-259 C03 AC10]: the section cites CUSTOM_FIELD_SPEC and names no served id; the paste mutant is rejected by the same checker"
fi

if want m15; then
  pm_section || fail "M15[cf-259 C03 AC11]: the doctrine section is missing (designed red until C03 dev)"
  # The dated grammar-era move: the intro sentence names the 77-row grammar and
  # the cf-259 addition, keeping the D-P34/D-P35 attribution.
  python3 "$TMP/win.py" --ci "$PM_SRC" 600 '77' 'cf-259' \
    || fail "M15[cf-259 C03]: the grammar-era sentence does not carry the dated 77-row/cf-259 move (designed red until C03 dev)"
  # The review family's Used-by gains the dated note that chunk review rides the new
  # base. AD-296 C01 (2026-12-17): the base is review-full now — the note rides it.
  python3 "$TMP/win.py" --ci "$PM_SRC" 500 'route:review-full' 'review-chunk' \
    || fail "M15[cf-259 C03 + AD-296 C01]: route:review-full's Used-by carries no dated note pointing chunk review at route:review-chunk"
  # The alias table carries the seven rows in the grammar's order.
  n_rows=$(grep -cE '^\| `route:review-chunk(-|[`])' "$PM_SRC" || true)
  [ "$n_rows" -eq 7 ] \
    || fail "M15[cf-259 C03]: the alias table carries $n_rows route:review-chunk rows, want exactly 7 (base + six variants)"
  # Byte-freeze leg (reviewer-gated): FREEZE_REF set to the C03-era base ref ->
  # boards + AGENTS.md untouched by the chunk. generate --check itself is M6's
  # arm (same suite, default set) — not duplicated here.
  if [ -n "${FREEZE_REF:-}" ]; then
    git diff --quiet "$FREEZE_REF" -- .rulesync/skills/boards/SKILL.md AGENTS.md \
      || fail "M15[cf-259 C03 AC11]: boards/AGENTS.md moved inside the C03 window — the byte-freeze is C04's budget (FREEZE_REF=$FREEZE_REF)"
  else
    skip "M15: FREEZE_REF unset — the boards/AGENTS byte-freeze leg skipped (reviewer sets it to the C03 base ref)"
  fi
  ok "M15[cf-259 C03 AC6/AC11]: the dated 77-row era sentence, the route:review-full Used-by note and the 7 alias rows are pinned; the freeze leg rides FREEZE_REF"
fi

printf 'PASS: pipeline-models contract checks (%d ok)\n' "$checks"
