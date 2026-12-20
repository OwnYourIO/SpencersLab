#!/usr/bin/env bash
# cf-259 C02 — the board-apply leg's read-back suite (a1..a6), the reviewer's
# re-runs. C02's deliverable is a board state plus dated evidence, so every
# arm consumes evidence in the TICKET folder and fails naming the missing
# file when the leg has not run (designed red at authoring 2026-12-14: the
# apply leg is C02's, wave 2).
#
# Evidence contract (the reviewer produces these from dev-boards reads; the
# paths default under the ticket folder, env-overridable):
#   SNAPSHOT-pre-apply.json   schema-3 capture before the field apply (C02 leg 1)
#   SNAPSHOT-post-apply.json  schema-3 re-capture after it (absent on a deferred exit)
#   BACKFILL-PROGRESS.jsonl   one JSON row per write: {card_id, field_id, option_id, verdict}
#   BACKFILL-READBACK.json    fresh card-level capture, the a3/a4 replay input:
#     {"fields": [{"id","name","type","dropdownItems"}],
#      "cards":  [{"id","list_title","swimlane","archived","labels":[names],
#                  "custom_fields": {<field name>: <stored value>}}]}
#     dropdownItems entries may be bare option strings OR {id,text} objects —
#     the Q3 probe (option id vs text) is C02's finding, and the readback must
#     grade under EITHER receipt; the ledger's option_id compares against the
#     stored value as-is and against the resolved option text as a fallback.
#   APPLY-LOG.md              the C02 evidence log (a5's needles, in order)
#
# AC trace: a1[AC3 roster == CUSTOM_FIELD_SPEC] a2[AC5 zero-action verify +
# non-empty pre-plan] a3[AC4 the safety replay + seeded-violation controls]
# a4[AC4/AC7 resume-safe pending set EMPTY + dropped-row control]
# a5[AC6 log needles in order + missing-line control] a6[AC8 regression].
#
# Usage:
#   bash tests/wekan-board-provision/apply-readback.sh           # a1..a6
#   bash tests/wekan-board-provision/apply-readback.sh a3 a5     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

ENGINE="scripts/provision-board.py"
TICKET="${TICKET_DIR:-.agents/plans/2026/2026-12-cf-259-feat-drop-down-support}"
PRE="$TICKET/SNAPSHOT-pre-apply.json"
POST="$TICKET/SNAPSHOT-post-apply.json"
LEDGER="$TICKET/BACKFILL-PROGRESS.jsonl"
READBACK="$TICKET/BACKFILL-READBACK.json"
LOG="$TICKET/APPLY-LOG.md"
SURFACE="tests/wekan-board-provision/surface.sh"

# The ruled backfill value law (C02 Leg 2 / DECISIONS D21) lives in the
# readback checker below — the neutral values that preserve today's behaviour;
# Provider mirrors the card's label and stays UNSET without one; the excluded
# list titles are never written. One home for the rule, no second copy here.

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["a$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^a[1-6]$ ]] || fail "unknown check id '$a' (expected a1..a6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

TMP=$(mktemp -d /tmp/opencode/cf259-apply-readback.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# spec.py parses CUSTOM_FIELD_SPEC out of the engine (import — the cf96
# engine-spec pattern), printing the ruled roster as {name: [options]} plus the
# two pre-existing fields' names/types.
cat >"$TMP/spec.py" <<'PY'
import importlib.util, json, sys
sp = importlib.util.spec_from_file_location("pb", "scripts/provision-board.py")
mod = importlib.util.module_from_spec(sp)
try:
    sp.loader.exec_module(mod)
except AttributeError as exc:
    print(f"CUSTOM_FIELD_SPEC unreadable: {exc} — C01 dev has not landed the constant"); sys.exit(1)
spec = getattr(mod, "CUSTOM_FIELD_SPEC", None)
if spec is None:
    print("the engine carries no CUSTOM_FIELD_SPEC — C01 dev has not landed it"); sys.exit(1)
if len(spec) != 15:
    print(f"CUSTOM_FIELD_SPEC carries {len(spec)} fields, want the ruled 15 (AD-376 C02 restructure — the spec's entries; Sessions rides the preexisting text map, never the spec)"); sys.exit(1)
out = {"dropdowns": [{ "name": e["name"], "type": e["type"],
                       "options": [str(o) for o in e["options"]] }
                      for e in spec if e.get("type") == "dropdown"],
       # AD-296 C04: the agent-written text pair — Sessions (the slug rename)
       # and PRs (new). Priority is retired; the engine's PRs entry is text,
       # so it rides the preexisting map (no dropdownItems to grade).
       # AD-376 C02: Variant joins as the third text field (mirrors Sessions).
       "preexisting": {"Sessions": "text", "PRs": "text", "Variant": "text"}}
json.dump(out, open(sys.argv[1], "w"), indent=1)
PY

# readback.py — the a3/a4 replay engine. Modes: safety (a3), pending (a4).
# Pure over the evidence files, so the seeded-violation controls run today.
cat >"$TMP/readback.py" <<'PY'
import json, sys

EXCLUDED = {"test", "finished", "cancelled", "timeout", "awaiting answers"}
# The flow's swimlanes: the pickup walk's three (Backlog source, Planning
# mirror, In Process outcomes) — a card outside them is not a backfill target.
FLOW = {"backlog", "planning", "in process"}

def load(path):
    try:
        return json.load(open(path))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"cannot read evidence {path}: {exc} — the leg has not run (designed red until C02 dev)"); sys.exit(1)

def main():
    mode, spec_path, readback_path = sys.argv[1], sys.argv[2], sys.argv[3]
    ledger_path = sys.argv[4] if len(sys.argv) > 4 else None
    spec = load(spec_path)
    rb = load(readback_path)
    fields = {f["name"]: f for f in rb.get("fields", [])}
    cards = {c["id"]: c for c in rb.get("cards", [])}
    ruled = {d["name"]: "Default" for d in spec["dropdowns"]}
    ruled["Interactive"] = "Real Time"
    ruled["Parallel Sessions"] = "1"
    # AD-376 C02: Coord has NO ruled neutral value ("Default" is not among its
    # options) — excluded from the backfill coverage set until a future ticket
    # rules its neutral; the dropdown itself is still roster-graded by a1.
    ruled.pop("Coord", None)
    errs = []
    ledger = []
    if ledger_path:
        for line in open(ledger_path, encoding="utf-8"):
            line = line.strip()
            if line:
                ledger.append(json.loads(line))

    def targets():
        for c in rb.get("cards", []):
            if c.get("archived"):
                continue
            if str(c.get("swimlane", "")).lower() not in FLOW:
                continue
            if str(c.get("list_title", "")).lower() in EXCLUDED:
                continue
            yield c

    def stored(card, name):
        v = (card.get("custom_fields") or {}).get(name)
        return v

    def ruled_forms(name):
        # The ruled value in both receipt shapes: the bare option text, plus
        # any dropdownItem whose NAME is the ruled option (the v12.99 key is
        # `name` — the text/value alias is dropped, cf-259 C02 F2; the Q3
        # probe may store ids, and the typed schema forces strings).
        f = fields.get(name)
        items = (f.get("dropdownItems") or []) if f else []
        forms = {ruled[name]}
        for i in items:
            if isinstance(i, dict) and str(i.get("name") or "") == ruled[name]:
                for k in ("id", "_id"):
                    if i.get(k):
                        forms.add(str(i[k]))
        return forms

    def value_ok(card, name, option_id):
        v = stored(card, name)
        if v is None:
            return False
        if name == "Provider":
            # The mirror law, not a fixed neutral: the card's own label justifies
            # exactly one option (Local -> Local, API -> OpenRouter).
            labels = {str(x) for x in card.get("labels", [])}
            forms = {"Local"} if "Provider: Local" in labels else set()
            forms |= {"OpenRouter"} if "Provider: API" in labels else set()
            f = fields.get("Provider")
            for i in (f.get("dropdownItems") or []) if f else []:
                if isinstance(i, dict) and str(i.get("name") or "") in forms:
                    for k in ("id", "_id"):
                        if i.get(k):
                            forms.add(str(i[k]))
            return str(v) in forms
        return str(v) in ruled_forms(name)

    if mode == "safety":
        for r in ledger:
            cid, fid = r.get("card_id"), r.get("field_id")
            card = cards.get(cid)
            name = next((f["name"] for f in rb.get("fields", []) if f["id"] == fid), None)
            if card is None:
                errs.append(f"ledger row for unknown card {cid}"); continue
            if card.get("archived"):
                errs.append(f"ARCHIVED card {cid} was written ({name})"); continue
            if str(card.get("list_title", "")).lower() in EXCLUDED:
                errs.append(f"card {cid} in excluded list {card.get('list_title')!r} was written ({name})"); continue
            if name is None:
                errs.append(f"ledger field_id {fid} resolves to no field in the capture"); continue
            if name not in ruled:
                errs.append(f"ledger row writes {name!r} — outside the ruled backfill set"); continue
            if not value_ok(card, name, r.get("option_id")):
                errs.append(f"card {cid} {name}: stored value {stored(card, name)!r} is not the ruled {ruled[name]!r} — a written cell carries a non-ruled value")
            if name == "Provider":
                labels = {str(l) for l in card.get("labels", [])}
                if not (labels & {"Provider: Local", "Provider: API"}):
                    errs.append(f"card {cid} carries a Provider value with no Provider: label — the ask-on-unlabeled law died in the sweep")
        # coverage: every target card carries the ruled set (Provider only when labeled)
        for c in targets():
            labels = {str(l) for l in c.get("labels", [])}
            want_names = set(ruled)
            if not (labels & {"Provider: Local", "Provider: API"}):
                want_names.discard("Provider")
            for name in sorted(want_names):
                if stored(c, name) is None:
                    errs.append(f"target card {c['id']} has no value for {name} — the backfill missed it")
        if not ledger and not errs:
            errs.append("no ledger rows at all — a backfilled exit must carry BACKFILL-PROGRESS.jsonl; a deferred exit says so in APPLY-LOG.md and a3 does not pass silently")
    elif mode == "pending":
        # pending = target pairs with no stored value AND no ledger row (never
        # written), plus ledger rows whose value is now MISSING from the board
        # (a lost write the resume must re-pend). Both halves empty == done.
        pending = []
        ledgered = {(r.get("card_id"), r.get("field_id")) for r in ledger}
        for c in targets():
            labels = {str(l) for l in c.get("labels", [])}
            want_names = set(ruled)
            if not (labels & {"Provider: Local", "Provider: API"}):
                want_names.discard("Provider")
            for name in sorted(want_names):
                fid = next((f["id"] for f in rb.get("fields", []) if f["name"] == name), None)
                if stored(c, name) is None and (c["id"], fid) not in ledgered:
                    pending.append(f"{c['id']}/{name}")
        for r in ledger:
            card = cards.get(r.get("card_id"))
            name = next((f["name"] for f in rb.get("fields", []) if f["id"] == r.get("field_id")), None)
            if card is not None and name is not None and stored(card, name) is None:
                pending.append(f"{card['id']}/{name} (ledger row, value lost)")
        if pending:
            print("PENDING: " + "; ".join(pending)); sys.exit(1)
        print("pending-empty")
    else:
        print(f"unknown mode {mode}"); sys.exit(2)
    if errs:
        print("; ".join(errs[:12]) + (f" (+{len(errs) - 12} more)" if len(errs) > 12 else ""))
        sys.exit(1)
    print("safety-ok")

main()
PY

# Fabricate a small, honest evidence set for the controls (and for the live
# arms' checker-sanity legs): two flow cards, one excluded card, one archived.
# spec-ctl.json stands in for the engine's CUSTOM_FIELD_SPEC at HEAD (C01 has
# not landed it); the checkers consume its names, so the stand-in is faithful.
python3 - "$TMP" <<'PY'
import json, os, sys
tmp = sys.argv[1]
names = ["Model Map"] + [f"Model: {r}" for r in
         ("coord", "explore", "research", "plan", "test", "code", "review-chunk", "review-full", "deploy")] \
        + ["Interactive", "Parallel Sessions", "Coord"]  # AD-376 C02: restructured roster; Provider retired at AD-296 C04
spec = {"dropdowns": [{"name": n, "type": "dropdown", "options": ["Default"]} for n in names],
        "preexisting": {"Sessions": "text", "PRs": "text"}}  # AD-296 C04
json.dump(spec, open(os.path.join(tmp, "spec-ctl.json"), "w"))
fields = [
    {"id": "fSess", "name": "Sessions", "type": "text", "dropdownItems": []},  # AD-296 C04: slug rename
    {"id": "fPRs", "name": "PRs", "type": "text", "dropdownItems": []},  # AD-296 C04: new text field
    {"id": "fVar", "name": "Variant", "type": "text", "dropdownItems": []},  # AD-376 C02: text field
    {"id": "fMap", "name": "Model Map", "type": "dropdown",
     "dropdownItems": ["Default", "Easy", "Hard", "Fast"]},  # AD-376 C02: renamed Difficulty
] + [
    {"id": f"fEff{i}", "name": f"Model: {r}", "type": "dropdown",
     "dropdownItems": ["Default", "Easy", "Hard", "Low", "High", "Urgent", "Interactive", "Skip", "Medium", "Fast"]}
    for i, r in enumerate(("coord", "explore", "research", "plan", "test", "code",
                           "review-chunk", "review-full", "deploy"))
] + [
    {"id": "fInt", "name": "Interactive", "type": "dropdown",
     "dropdownItems": ["Real Time", "Async", "None"]},
    {"id": "fPar", "name": "Parallel Sessions", "type": "dropdown",
     "dropdownItems": ["1", "2", "4", "6", "8"]},
    {"id": "fCoord", "name": "Coord", "type": "dropdown",
     "dropdownItems": ["Board PR", "Local", "Dep Mgr"]},  # AD-376 C02: new dropdown
]
cards = [
    {"id": "c1", "list_title": "Executing", "swimlane": "In Process", "archived": False,
     "labels": ["Provider: Local"],
     "custom_fields": {"Model Map": "Default",
                       **{f"Model: {r}": "Default" for r in
                          ("coord", "explore", "research", "plan", "test", "code",
                           "review-chunk", "review-full", "deploy")},
                       "Interactive": "Real Time", "Parallel Sessions": "1"}},
    {"id": "c2", "list_title": "Not Started", "swimlane": "In Process", "archived": False,
     "labels": [],
     "custom_fields": {"Model Map": "Default",
                       **{f"Model: {r}": "Default" for r in
                          ("coord", "explore", "research", "plan", "test", "code",
                           "review-chunk", "review-full", "deploy")},
                       "Interactive": "Real Time", "Parallel Sessions": "1"}},
    {"id": "c3", "list_title": "Finished", "swimlane": "In Process", "archived": False,
     "labels": [], "custom_fields": {}},
    {"id": "c4", "list_title": "Executing", "swimlane": "In Process", "archived": True,
     "labels": ["Provider: API"], "custom_fields": {}},
]
json.dump({"fields": fields, "cards": cards}, open(os.path.join(tmp, "rb-good.json"), "w"))
ledger = [{"card_id": "c1", "field_id": "fMap", "option_id": "Default", "verdict": "written"},
          {"card_id": "c1", "field_id": "fInt", "option_id": "Real Time", "verdict": "written"},
          {"card_id": "c1", "field_id": "fPar", "option_id": "1", "verdict": "written"},
          {"card_id": "c2", "field_id": "fMap", "option_id": "Default", "verdict": "written"},
          {"card_id": "c2", "field_id": "fInt", "option_id": "Real Time", "verdict": "written"},
          {"card_id": "c2", "field_id": "fPar", "option_id": "1", "verdict": "written"}]
with open(os.path.join(tmp, "ledger-good.jsonl"), "w") as fh:
    for r in ledger:
        fh.write(json.dumps(r) + "\n")
PY

# --- a1 [AC3]: the post-apply roster == CUSTOM_FIELD_SPEC, 15 total -----------
if want a1; then
  [ -f "$POST" ] || fail "a1[cf-259 C02 AC3]: $POST missing — the applied exit is not evidenced; a DEFERRED exit must say so in APPLY-LOG.md, and a1 never passes silently (reason: the roster read has nothing to read)"
  [ -f "$PRE" ] || fail "a1[cf-259 C02 AC3]: $PRE missing — the capture leg has not run"
  python3 "$TMP/spec.py" "$TMP/spec.json" \
    || fail "a1[cf-259 C02 AC3]: the engine spec is unreadable (reason above — C01 must land first)"
  if ! python3 - "$POST" "$TMP/spec.json" <<'PY'
import json, sys
snap = json.load(open(sys.argv[1]))
spec = json.load(open(sys.argv[2]))
cf = snap.get("custom_fields")
if not isinstance(cf, dict):
    print(f"the post-apply capture carries no custom_fields map: {str(snap.get('schema'))!r}"); sys.exit(1)
names = list(cf)
if len(names) != len(set(names)):
    print(f"duplicate field names in the roster: {names}"); sys.exit(1)
errs = []
for name, want_type in spec["preexisting"].items():
    got = cf.get(name)
    if got is None:
        errs.append(f"{name}: absent"); continue
    t = got.get("type") if isinstance(got, dict) else None
    if t != want_type:
        errs.append(f"{name}: type {t!r}, want {want_type!r} (nothing renamed or recoloured)")
for d in spec["dropdowns"]:
    got = cf.get(d["name"])
    if got is None:
        errs.append(f"{d['name']}: absent"); continue
    t = got.get("type") if isinstance(got, dict) else None
    items = (got.get("settings") or {}).get("dropdownItems") if isinstance(got, dict) else None
    if t != "dropdown":
        errs.append(f"{d['name']}: type {t!r}, want 'dropdown'")
    if items != d["options"]:
        errs.append(f"{d['name']}: options {items} != the spec {d['options']}")
extra = [n for n in names if n not in {**spec["preexisting"], **{d["name"]: 1 for d in spec["dropdowns"]}}]
if extra:
    errs.append(f"fields beyond the ruled sixteen: {extra}")  # AD-376 C02: sixteen-field roster
if errs:
    print("; ".join(errs)); sys.exit(1)
print(f"sixteen-{len(names)}")
PY
  then fail "a1[AD-376 C02 AC3]: the board's custom fields are not the ruled 16-field roster (reason above)"; fi
  ok "a1[AD-376 C02 AC3]: post-apply roster == CUSTOM_FIELD_SPEC + the Sessions/PRs/Variant text trio (16 total, no duplicates, nothing renamed)"
fi

# --- a2 [AC5]: zero-action verify + the pre-plan was NON-empty ----------------
if want a2; then
  [ -f "$POST" ] || fail "a2[cf-259 C02 AC5]: $POST missing — the applied exit is not evidenced"
  [ -f "$PRE" ] || fail "a2[cf-259 C02 AC5]: $PRE missing — the capture leg has not run"
  python3 "$ENGINE" --fixture "$POST" --format json >"$TMP/a2-post.json" 2>"$TMP/a2-post.err" \
    || fail "a2[cf-259 C02 AC5]: engine nonzero on the post-apply capture: $(head -1 "$TMP/a2-post.err")"
  python3 "$ENGINE" --fixture "$PRE" --format json >"$TMP/a2-pre.json" 2>"$TMP/a2-pre.err" \
    || fail "a2[cf-259 C02 AC5]: engine nonzero on the pre-apply capture: $(head -1 "$TMP/a2-pre.err")"
  if ! python3 - "$TMP/a2-post.json" "$TMP/a2-pre.json" <<'PY'
import json, sys
post = json.load(open(sys.argv[1]))
pre = json.load(open(sys.argv[2]))
if post:
    print(f"the post-apply capture must verify ZERO actions; got {len(post)}: {json.dumps(post)[:300]}"); sys.exit(1)
if not pre:
    print("the pre-apply plan was EMPTY — the capture never looked (a zero-action pre-plan reddens this arm by design)"); sys.exit(1)
print("zero-after-nonempty")
PY
  then fail "a2[cf-259 C02 AC5]: the zero-action verify failed (reason above)"; fi
  ok "a2[cf-259 C02 AC5]: post-apply capture verifies ZERO actions and the pre-apply plan was non-empty"
fi

# --- a3 [AC4]: the safety replay + seeded-violation controls -------------------
if want a3; then
  # Controls first — each seeded violation into a fabricated copy must FAIL
  # the SAME checker the live arm runs (no self-certification). Attribution
  # of a card value to the sweep is the LEDGER's job: a value on an excluded
  # card with no ledger row is indistinguishable from an owner-set value, so
  # the excluded/archived controls fire through ledger rows, not bare values.
  python3 - "$TMP" <<'PY'
import json, os, sys
tmp = sys.argv[1]
rb = json.load(open(os.path.join(tmp, "rb-good.json")))
ledger = [json.loads(l) for l in open(os.path.join(tmp, "ledger-good.jsonl")) if l.strip()]

def write(name, obj):
    json.dump(obj, open(os.path.join(tmp, name), "w"))

# a wrong value on a written cell
v = json.loads(json.dumps(rb)); v["cards"][0]["custom_fields"]["Model Map"] = "Hard"
write("rb-wrongvalue.json", v)
# a Provider written on an unlabeled card — attributed through a ledger row
# (the sweep's write set), the shape AC4 grades
v = json.loads(json.dumps(rb)); v["cards"][1]["custom_fields"]["Parallel Sessions"] = "2"  # AD-296 C04: the Provider FIELD retired — the unlabeled-drift mutant rides Parallel Sessions
write("rb-unlabeled-session.json", v)
write("ledger-unlabeled.jsonl", ledger + [{"card_id": "c2", "field_id": "fEff0", "option_id": "Default", "verdict": "written"}])  # AD-296 C04: the extra-row mutant rides an Effort cell (fPar is already in c2's ledger)
# a coverage miss: a target card missing a ruled value
v = json.loads(json.dumps(rb)); v["cards"][0]["custom_fields"].pop("Interactive")
write("rb-missing.json", v)
# ledger rows onto an excluded-title card and an archived card
write("ledger-excluded.jsonl", ledger + [{"card_id": "c3", "field_id": "fMap", "option_id": "Default", "verdict": "written"}])
write("ledger-archived.jsonl", ledger + [{"card_id": "c4", "field_id": "fMap", "option_id": "Default", "verdict": "written"}])
PY
  for ctl in "rb-wrongvalue.json:ledger-good.jsonl" \
             "rb-missing.json:ledger-good.jsonl" \
             "rb-unlabeled-session.json:ledger-unlabeled.jsonl"; do
    rbf="${ctl%%:*}"; ldf="${ctl##*:}"
    python3 "$TMP/readback.py" safety "$TMP/spec-ctl.json" "$TMP/$rbf" "$TMP/$ldf" >/dev/null 2>&1 \
      && fail "a3 control: the seeded '$rbf' violation PASSED the safety checker — the arm is vacuous"
  done
  python3 "$TMP/readback.py" safety "$TMP/spec-ctl.json" "$TMP/rb-good.json" "$TMP/ledger-excluded.jsonl" >/dev/null 2>&1 \
    && fail "a3 control: a ledger row onto an excluded-title card PASSED the safety checker"
  python3 "$TMP/readback.py" safety "$TMP/spec-ctl.json" "$TMP/rb-good.json" "$TMP/ledger-archived.jsonl" >/dev/null 2>&1 \
    && fail "a3 control: a ledger row onto an archived card PASSED the safety checker"
  # Checker sanity on the good set: a complete, rule-abiding replay must PASS
  # the checker (the controls prove it can fail; this proves it can pass).
  python3 "$TMP/readback.py" safety "$TMP/spec-ctl.json" "$TMP/rb-good.json" "$TMP/ledger-good.jsonl" \
    || fail "a3 control: the fabricated GOOD replay failed the safety checker — the checker is broken, not the board"
  [ -f "$READBACK" ] || fail "a3[cf-259 C02 AC4]: $READBACK missing — the fresh card-level capture the replay grades has not been collected"
  [ -f "$LEDGER" ] || fail "a3[cf-259 C02 AC4]: $LEDGER missing — the write ledger is the proof of the write set"
  python3 "$TMP/spec.py" "$TMP/spec.json" || fail "a3: the engine spec is unreadable (C01 must land first)"
  python3 "$TMP/readback.py" safety "$TMP/spec.json" "$READBACK" "$LEDGER" \
    || fail "a3[cf-259 C02 AC4]: the backfill replay found violations (reason above) — the bulk sweep is graded, not assumed"
  ok "a3[cf-259 C02 AC4]: replay grades excluded/archived/wrong-value/unlabeled-Provider/coverage violations; five seeded controls rejected, good set passes"
fi

# --- a4 [AC4/AC7]: the pending set is EMPTY (resume-safe) ----------------------
if want a4; then
  # Control: drop one ledger row AND its board value (the lost-write shape a
  # resume exists for) -> the arm must report EXACTLY that one write pending.
  python3 - "$TMP" <<'PY'
import json, os, sys
tmp = sys.argv[1]
rb = json.load(open(os.path.join(tmp, "rb-good.json")))
del rb["cards"][0]["custom_fields"]["Parallel Sessions"]  # AD-296 C04: the lost-write mutant rides Parallel Sessions (Provider retired)
json.dump(rb, open(os.path.join(tmp, "rb-dropped.json"), "w"))
rows = [json.loads(l) for l in open(os.path.join(tmp, "ledger-good.jsonl")) if l.strip()]
rows = [r for r in rows if not (r["card_id"] == "c1" and r["field_id"] == "fPar")]
with open(os.path.join(tmp, "ledger-dropped.jsonl"), "w") as fh:
    for r in rows:
        fh.write(json.dumps(r) + "\n")
PY
  out=$(python3 "$TMP/readback.py" pending "$TMP/spec-ctl.json" "$TMP/rb-dropped.json" "$TMP/ledger-dropped.jsonl" 2>&1) \
    && fail "a4 control: the dropped ledger row + lost value PASSED the pending check — the resume arm is vacuous"
  case "$out" in
    *c1/Parallel*Sessions*) ;;
    *) fail "a4 control: the pending report did not name the dropped write (c1/Parallel Sessions): $out" ;;
  esac
  # The good set's pending must be empty — but the good set is FABRICATED; the
  # live leg grades the real evidence.
  python3 "$TMP/readback.py" pending "$TMP/spec-ctl.json" "$TMP/rb-good.json" "$TMP/ledger-good.jsonl" >/dev/null \
    || fail "a4 control: the fabricated good replay reported pending writes — the checker is broken"
  [ -f "$READBACK" ] || fail "a4[cf-259 C02 AC4/AC7]: $READBACK missing — the re-derivation needs a fresh board read"
  [ -f "$LEDGER" ] || fail "a4[cf-259 C02 AC4/AC7]: $LEDGER missing — the resume ledger is the write-set proof"
  python3 "$TMP/spec.py" "$TMP/spec.json" || fail "a4: the engine spec is unreadable (C01 must land first)"
  python3 "$TMP/readback.py" pending "$TMP/spec.json" "$READBACK" "$LEDGER" \
    || fail "a4[cf-259 C02 AC4/AC7]: the pending write set is not EMPTY — the backfill is not resume-safe/complete (reason above)"
  ok "a4[cf-259 C02 AC4/AC7]: pending set EMPTY on the real evidence; the dropped-row control reports exactly the lost write"
fi

# --- a5 [AC6]: APPLY-LOG.md carries the evidence, in order ---------------------
if want a5; then
  [ -f "$LOG" ] || fail "a5[cf-259 C02 AC6]: $LOG missing — the apply log is the chunk's evidence record"
  # Control first: a log missing the stored-value line must FAIL the needle
  # checker (pure data, runnable today).
  rc=0
  python3 - "$LOG" "$TMP/log-nostored.md" <<'PY' || rc=$?
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
stripped = re.sub(r"(?im)^.*stored value:.*\n?", "", text, count=1)
if stripped == text:
    print("note: no 'stored value:' line exists at HEAD — the control is a no-op until the log lands")
    sys.exit(3)
open(sys.argv[2], "w", encoding="utf-8").write(stripped)
PY
  if [ "$rc" -eq 0 ]; then
    grep -qiF 'stored value:' "$TMP/log-nostored.md" \
      && fail "a5 control: a log missing the stored-value line still carries the needle — the arm is vacuous"
  fi
  if ! python3 - "$LOG" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
# Ordered needles: both capture stamps, the tools/list verdict, the backfill
# rule + excluded titles + write count, the probe's raw read-back and the
# settings quote — in that order (a5's "carries, in order").
needles = [r"(?i)pre-apply", r"(?i)post-apply|verify", r"(?i)tools/list",
           r"(?i)excluded", r"(?i)write count|cards × fields|cards x fields",
           r"(?i)stored value:", r"(?i)dropdownItems:"]
pos = -1
missing = []
for n in needles:
    m = re.search(n, text[pos + 1:] if pos >= 0 else text)
    if m is None:
        missing.append(n); break
    pos = (pos + 1) + m.start() if pos >= 0 else m.start()
if missing:
    print(f"the log lacks (in order) {missing[0]} — evidence legs missing or out of order"); sys.exit(1)
print("log-ok")
PY
  then fail "a5[cf-259 C02 AC6]: APPLY-LOG.md does not carry the ordered evidence (reason above)"; fi
  ok "a5[cf-259 C02 AC6]: APPLY-LOG.md carries captures, tools/list verdict, backfill rule + counts, stored value + dropdownItems quotes, in order"
fi

# --- a6 [AC8]: the regression — surface.sh green, tree scoped to the ticket ----
if want a6; then
  bash "$SURFACE" >"$TMP/a6-surface.log" 2>&1 \
    || { tail -5 "$TMP/a6-surface.log" >&2; fail "a6[cf-259 C02 AC8]: tests/wekan-board-provision/surface.sh went red — C02 touched no repo source"; }
  dirty=$(git status --porcelain | awk '{print $2}' | grep -v "^${TICKET}/" || true)
  [ -z "$dirty" ] \
    || fail "a6[cf-259 C02 AC8]: git status names changes outside the ticket folder: $dirty"
  ok "a6[cf-259 C02 AC8]: surface.sh passes and the working tree names nothing outside $TICKET"
fi

printf 'PASS: cf-259 C02 apply read-back checks (%d ok)\n' "$checks"