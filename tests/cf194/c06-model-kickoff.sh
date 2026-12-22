#!/usr/bin/env bash
# C06 — the model lane and the kickoff truth, both outside the over-budget
# boards file: the spawn-model rule lands in the mapping authority
# (`pipeline-models`) as a citation of the loop frontmatter, never as a new
# route; the `worktree_create` gap lands in `pipeline-kickoff` with its
# sanctioned git fallback written down so it is never improvised.
#
# The loopFingerprint law is the hard constraint here: a body edit of either
# loop file rotates the approved fingerprint and costs an owner re-approval, so
# m3 proves the loop file stayed byte-still, and m2 proves no generation-wide
# route move was smuggled in behind the citation (plan Q3).
#
# Posture (D89 recon base): C06's source half landed on the recon base at leg
# B, so m1-m6 and n1 are green here (m2/m3 were re-pinned onto main's route
# tables and served id in leg A; n1's agreement branch is the live law).
# n1 (post-C06, D78/F39) pins the home-and-value conjunction m1+m3 leave open:
# it holds green on the shipped divergence wording and stays green if the owner
# ever moves the row, because it pins the relation between the two bytes.
#
# Run: bash tests/cf194/c06-model-kickoff.sh
set -euo pipefail
source "$(dirname "$0")/lib.sh"

LITERAL="gpu-ai/qwen3.8-flash-next-radiance-long-context"
BARE_LITERAL="gpu-ai/qwen3.8-flash-next-radiance"
# [AD-437 REWORK C13 re-pin, dated 2026-12-22: the S8 runner citation itself
# moved with the Q3 CASCADE (the doc now claims the post-cascade served id and
# STATES the divergence against the byte-frozen loop row — run-1 C07's Q3 rider,
# owner-gated). n1's "S8 literal" is therefore the DOC's byte; m3 keeps grading
# the LOOP row against the owner-ruled served id above.]
S8_LITERAL="gpu-ai/qwen3.8-flash-next-radiance-tp2"

# --- m1: the spawn-model rule, cited not re-typed, in the mapping authority -
for f in "$MODELS_SRC" "$MODELS_GEN"; do
  python3 - "$f" <<'PY' || fail "m1: $f does not carry the S8 spawn-model lane with its cite-never-retype clause"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert re.search(r"\.agents/loops/card-reconcile\.md", text), "the literal's home (the loop frontmatter) is not named"
assert re.search(r"same model|its own model|reconciler.{0,30}own model", text, re.I), "the spawn-model rule is not stated"
assert re.search(r"no .?model.? field|carries no .?model.? field|without a .?model. field", text, re.I), "the note that the session-state read carries no model field is missing (EXPLORE §8(e))"
assert re.search(r"cite|never re-?typ", text, re.I), "the cite-never-retype clause is missing"
assert re.search(r"spawn.{0,120}(brief|answer)", text, re.I | re.S), "the spawn answer / spawn brief literal check is not stated"
PY
done
ok "m1: pipeline-models states the spawn-model rule, names the loop frontmatter in the citation (its D78 would-be home — n1 pins the home-and-value relation), and records the no-model-field read"

# --- m2: the route tables — class lane byte-frozen, alias table era-pinned -----
# [AD-437 REWORK C13 re-pin, dated 2026-12-22: the rework's C12 (owner ruling 44)
# MOVED the alias table route-centric — the cf194-era byte freeze ("this ticket
# must not touch the routing authority's tables") read the shipped table as drift
# for every later round, and the old header regex no longer extracts at all. The
# arm's own D89/OQ-2 law is the way out: "the extraction moves with the header".
# What still means something per era: the CLASS-LANE table is byte-frozen (the
# rework left it untouched — a drift-catcher keeps its teeth); the ALIAS table is
# graded by era-facts: the 77 grammar rows, the route-centric callability header,
# and the two M1 backend-read pins (raw gpu-ai id READ from the chart, the only
# raw spellings the redo keeps).]
python3 - "$MODELS_SRC" "$BASE" <<'PY' || fail "m2: a route table moved off its rework-era shape (class-lane freeze or the alias-table era facts)"
import re, subprocess, sys
import yaml
path, base = sys.argv[1], sys.argv[2]

def tables(text):
    out = {}
    m = (re.search(r"^\| Route \(call verbatim[^\n]*(?:\n\|[^\n]*)*", text, re.M)
         or re.search(r"^\| Route \| Resolves to[^\n]*(?:\n\|[^\n]*)*", text, re.M))
    out["routes"] = m.group(0) if m else ""
    m = (re.search(r"^\| Class input \(dropdown word\)[^\n]*(?:\n\|[^\n]*)*", text, re.M)
         or re.search(r"^\| Card `Priority` \| Tier \(class\)[^\n]*(?:\n\|[^\n]*)*", text, re.M))
    out["priority"] = m.group(0) if m else ""
    assert out["routes"] and out["priority"], "a route table heading row was renamed again (the extraction has to move with it)"
    return out

now = tables(open(path, encoding="utf-8").read())
before = tables(subprocess.run(["git", "show", f"{base}:{path}"], check=True,
                               stdout=subprocess.PIPE).stdout.decode())
# The class-lane table keeps the byte freeze: the rework ruled the alias table,
# not the class ledger (q27 ledger ids BYTE-UNCHANGED by its own header).
assert now["priority"] == before["priority"], "the class-lane table changed bytes outside the ruled era — drift, not doctrine"
rows = re.findall(r"^\|\s*`(route:[a-z0-9-]+)`\s*\|(.*)$", now["routes"], re.M)
live = [k for k, _ in rows if "retired" not in k]
assert len(rows) == 77, f"the alias table carries {len(rows)} route rows, want the 77-row grammar census"
cfg = yaml.safe_load(open("charts/litellm/values.yaml", encoding="utf8"))["config"]
# [AD-437 ROUND-3 repair, dated 2026-12-22 (C16 review-full major-1): F4
# (DECISIONS :52) moved the grammar rows to the impl class with the route
# names riding model_group_alias — the served set resolves route -> alias
# target -> group, with the pre-F4 direct-group spelling as the second branch
# (the same reader re-pin as tests/pipeline-models/rework-model-map.sh R2;
# ids stay READ from the chart, never recalled).]
_groups = {str(e.get("model_name")): str((e.get("litellm_params") or {}).get("model", "")).rsplit("/", 1)[-1]
           for e in cfg["model_list"]
           if re.match(r"^(?:impl:)?route:", str(e.get("model_name", "")))}
_alias = {str(k): (v.get("model") if isinstance(v, dict) else v)
          for k, v in ((cfg.get("router_settings") or {}).get("model_group_alias") or {}).items()}
served = {k: _groups.get(v) for k, v in _alias.items() if k.startswith("route:")}
served.update((k, v) for k, v in _groups.items() if k.startswith("route:"))
cells = dict(rows)
for key in ("route:plan", "route:code"):
    sid = served.get(key)
    assert sid, f"harness: the chart pins no engine for {key} — the alias-front read broke"
    assert f"gpu-ai/{sid}" in cells.get(key, ""), (
        f"the M1 backend-read pin {key} lost the raw gpu-ai/<served-id> literal (id read from the chart)")
raw_carriers = [k for k, body in rows if re.search(r"gpu-ai/(?!route:)[A-Za-z0-9._-]+", body)]
assert sorted(raw_carriers) == ["route:code", "route:plan"], (
    f"rows outside the two pinned cells name raw gpu-ai ids: {raw_carriers} — route-centric doctrine, ruling 44")
PY
ok "m2: the class-lane table is byte-unchanged since the branch base, the alias table carries the 77-row route-centric grammar with the two M1 backend-read pins (AD-437 REWORK era re-pin — the cf194 byte-freeze on the OLD table retired with the ruled table)"

# --- m3: the loop file is byte-unchanged and its runner literal stands ----
python3 - "$LOOP_FILE" "$BASE" "$LITERAL" <<'PY' || fail "m3: the loop file moved (a body edit rotates loopFingerprint and costs an owner re-approval this ticket must not spend)"
import subprocess, sys
path, base, runner = sys.argv[1:4]
now = open(path, encoding="utf-8").read()
before = subprocess.run(["git", "show", f"{base}:{path}"], check=True, stdout=subprocess.PIPE).stdout.decode()
assert now == before, f"{path} changed vs {base[:12]} — the loop file is frozen for this ticket (plan Out of scope, DECISIONS D6/D14/D34)"
row = [l for l in now.splitlines() if l.startswith("model:")]
# D89 re-pin: the runner needle moves from the retired public id to the served
# one (owner ruling 2026-12-07, D35; n1's agreement branch consumes this byte).
assert len(row) == 1 and row[0].strip() == f"model: {runner}", f"the runner literal row is {row}, want the single owner-ruled {runner}"
PY
ok "m3: .agents/loops/card-reconcile.md is byte-unchanged on this branch and keeps its single owner-ruled model row (the served long-context id, 2026-12-07)"

# --- n1: the home-and-value conjunction (D78/F39) ---------------------------
# m1 pins that the loop path is NAMED, m3 pins that the row is BARE; neither
# reads the two together, and that is how round 1 shipped a sentence claiming
# the literal's home was the loop row while the row reads a different byte.
# This leg reads the loop file's model: row as the byte it actually is, then
# runs two clauses (the C06 reviewer's measured n1-prime cure, integrated
# after their round-2 review): clause A bars ANY citing paragraph from
# claiming a UNIQUE home while the two bytes differ — so the round-1 lie
# stapled onto the round-2 fix reddens even though both tokens are present;
# clause B runs the relation check on paragraphs that actually carry a gpu-ai
# byte (a home-and-value claim), leaving innocuous navigation mentions of the
# loop path alone (F36: no false trip traded for the hole). The relation
# itself: either the row carries the literal (then the citation names no other
# gpu-ai byte), or the two diverge (then the paragraph names the row's actual
# byte AND states the divergence, D78: the relationship is written, not
# hidden). Generation-independent (the v8 lesson, F34): if the owner later
# moves the row onto the long-context literal, the first branch takes over —
# the leg pins the RELATION between the two bytes, never today's divergence
# as a constant.
for f in "$MODELS_SRC" "$MODELS_GEN"; do
  python3 - "$f" "$LOOP_FILE" "$S8_LITERAL" <<'PY' || fail "n1: $f cites the loop frontmatter without stating the true relation between its row byte and the S8 literal (the D78 false-conjunction class)"
import re, sys
skill_path, loop_path, lit = sys.argv[1:4]
loop = open(loop_path, encoding="utf-8").read()
rows = [l for l in loop.splitlines() if l.startswith("model:")]
assert len(rows) == 1, f"harness: the loop frontmatter carries {len(rows)} model: rows, want exactly one"
row = rows[0].split(":", 1)[1].strip()
text = open(skill_path, encoding="utf-8").read()
tok = re.compile(r"`(gpu-ai/[A-Za-z0-9._+-]+)`")
cits = [p for p in re.split(r"\n[ \t]*\n", text) if ".agents/loops/card-reconcile.md" in p]
assert cits, "harness: this file cites the loop frontmatter nowhere — the S8 home citation is gone"
# n1-prime clause A (C06 reviewer's cure, measured): while the two bytes differ,
# no citing paragraph may claim a UNIQUE home — the round-1 lie stapled onto the
# round-2 fix (both tokens present, co-occurrence satisfied) reddens here.
for p in cits:
    assert not re.search(r"(exactly one|only|its) home", p, re.I) or row == lit, \
        "a citing paragraph claims a unique home for the literal while the row carries another byte — co-occurrence of the two tokens is not a truthful relation"
# n1-prime clause B: the relation check belongs to paragraphs that actually
# carry a gpu-ai byte (a home-and-value claim). An innocuous navigation mention
# of the loop path naming no model byte is not a citation of the row's content
# and must not trip (F36: no false trips traded for the hole closed).
cited = [p for p in cits if tok.search(p) or lit in p]
assert cited, "harness: no paragraph both names the loop path and carries a gpu-ai byte — the S8 citation itself is gone"
for para in cited:
    named = set(tok.findall(para))
    if row == lit:
        stale = named - {lit}
        assert not stale, (f"the loop row now carries the literal itself, but this citation paragraph still "
                           f"names {sorted(stale)} as a gpu-ai byte — stale divergence prose after the owner moved the row")
    else:
        assert row in named, (f"the loop row reads {row} but the paragraph citing it names {sorted(named)} — "
                              "the citation claims the row as a home that does not carry this value (the exact round-1 defect)")
        assert re.search(r"still reads|still carries|diverg|differ|disagree|byte-frozen|stale", para, re.I), \
            "the row and the literal diverge but the paragraph states no divergence — D78 requires the relationship spelled out"
PY
done
ok "n1: both pipeline-models copies state the true relation between the loop row byte and the S8 literal — no unique-home claim while the bytes differ, divergence named with the row's actual byte, navigation-only path mentions exempt, and the relation re-derives itself if the owner ever moves the row"

# --- m4: the kickoff names the gap and the sanctioned fallback ------------
for f in "$KICK_SRC" "$KICK_GEN"; do
  python3 - "$f" <<'PY' || fail "m4: $f never records the host-absent worktree_create gap and its sanctioned git fallback (FRICTION F1, DECISIONS D10)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert "git worktree add --detach" in text, "the fallback command is not written down"
assert "scripts/kickoff-mint-branch.sh" in text, "the unchanged mint leg is not named beside the fallback"
assert re.search(r"host-provided|host provided|not registered|absent from", text, re.I), "the fact that the tool is host-provided and absent here is not recorded"
assert re.search(r"allow.{0,60}does not register|allow .{0,20}existence|does not (an )?allow", text, re.I), "the allow-is-not-existence lesson is not stated"
PY
done
python3 - "$KICK_SRC" <<'PY' || fail "m4: the mint -> warm -> move leg order is no longer readable in the kickoff skill"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
def occ(t):
    return [i for i in range(len(text)) if text.startswith(t, i)]
A, B, C = occ("kickoff-mint-branch.sh"), occ("kickoff-warm-location.sh"), occ("session_move")
assert A and B and C, "one of the three legs vanished from the skill"
# Existential reading (F36 re-pin, reviewer-measured): the property is that the
# skill PRESENTS the legs in order somewhere — an ordered triple of citations —
# not that the first textual occurrence of each token lines up. The old
# first-occurrence shape reddened whenever legitimate prose named session_move
# early, constraining prose that was never this arm's subject; a genuinely
# reordered procedure still reddens because then no ordered triple exists.
assert any(a < b < c for a in A for b in B for c in C), \
    f"no in-order mint < warm < move citation triple exists ({len(A)}/{len(B)}/{len(C)} occurrences) — the procedure order is unreadable"
# REJECT-discipline (C10 nit, widening the bare-token check): the file mentions
# REJECT three times — a header citation plus the TWO disposition sentences —
# and token presence passed with any two of the three deleted. Assert the two
# dispositions as propositions: a mint REJECT forbids improvised git, and a
# warm REJECT blocks session_move. The proximity window is rewording-tolerant
# (synonyms around the anchors fine); the anchors themselves are vocabulary the
# skill cannot paraphrase away — session_move is the tool's real name, and
# "improvise"/"do NOT" are the ruled discipline words (D10). D81 note: this
# pins the discipline's MEANING at its two homes, not any sentence's spelling.
assert re.search(r"REJECT[^.\n]{0,160}never improvise[sd]?[^.\n]{0,20}\bgit\b", text, re.I), \
    "the mint leg's REJECT disposition (fix the call, never improvise git commands) is not written down"
assert re.search(r"REJECT.{0,160}?(do NOT|never|must not)[^.\n]{0,80}session_move", text, re.I), \
    "the warm leg's REJECT disposition (do NOT session_move on an unwarmed destination) is not written down"
PY
ok "m4: pipeline-kickoff records the host gap, both fallback commands, the mint/warm/move order, and both REJECT dispositions as propositions"

# --- m5: the naming rows the host still advertises are not deleted -------
# OQ-2 re-pin (2026-12-15, cf-179 Q-A + gate ruling Q-D): the retired
# agent-board-coord.md alias source is gone — the twins carry the naming rows
# (g4's pair) — and opencode_worktree_create itself retired 2026-12-11 under
# Q-D (kickoff mints through the git fallback now), so the pinned set is the
# four rows agent-perms's NAMING pins, in order.
python3 - "$TMP/lib.py" "$COORD_LOCAL_SRC" "$COORD_PR_SRC" <<'PY' || fail "m5: the opencode_* naming rows were deleted instead of left as a host-shape record (agent-perms NAMING pins all four, in order)"
import json, subprocess, sys
WANT = ["opencode_worktree_list", "opencode_worktree_remove",
        "opencode_session_move", "opencode_session_rename"]
for path in sys.argv[2:]:
    rows = json.loads(subprocess.run([sys.executable, sys.argv[1], "perms", path],
                                     check=True, stdout=subprocess.PIPE).stdout)
    got = [r["action"] for r in rows if str(r.get("action", "")).startswith("opencode_")]
    assert got == WANT, f"{path}: naming rows are {got}, want {WANT}"
PY
ok "m5: the four opencode_* naming rows still stand on the board-coord twins in the pinned order (create retired by Q-D)"

# --- m6: the spawn rule keeps exactly one home ---------------------------
# OQ-2 re-pin (2026-12-15): the word-level needle aged out — main's body now
# carries a legitimate POINTER sentence ("the combination rule's served
# fleet-default long-context lane ... per pipeline-models"), which cites the
# rule and never restates an id. The law is unchanged and the needle now
# matches it exactly: the boards body types no model ID literal.
n=$(grep -c 'qwen3.8-flash-next-radiance-long-context' "$BOARD_SRC" || true)
[ "$n" -eq 0 ] || fail "m6: the boards body types the served long-context model id literal $n times — the rule lives in pipeline-models and the boards line cites it (C09 keeps it a pointer)"
ok "m6: the boards body types no model id literal (pointer prose exempt); pipeline-models stays the single mapping authority"

run_suite tests/pipeline-models/surface.sh
run_suite tests/kickoff-branch/surface.sh
run_suite tests/agent-perms/surface.sh
run_suite tests/card-reconcile/surface.sh
run_suite tests/cf140-drift/surface.sh
run_suite tests/dispatcher/surface.sh
run_suite tests/provider-loops/surface.sh

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
