#!/usr/bin/env bash
# cf-178 C07 — scheduled-loop lane: retire pipeline-worker.md in-repo, fix both
# runner rows, sync AGENTS.md (one fingerprint rotation, owner re-approves)
# (2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning, C07).
#
# Pins chunks/C07.md "## Tests" S1-S5 + AC1-AC6. Owner ruling 5+6 with D11's
# evidence (both loop files shipped enabled:true on the dead runner literal;
# the live scheduler shows ZERO enabled tasks; both fired the SAME hourly slot
# on 2026-12-04 04:00 UTC — the forbidden double walk happened once and only
# the fingerprint gate prevents a repeat). This chunk removes one trigger AT
# THE SOURCE (`pipeline-worker.md` -> enabled:false) and points the surviving
# walker at the id C03 made honest (ruling round 2 OQ-21 standardises the
# served literal gpu-ai/qwen3.8-flash-next-radiance-long-context). All
# .agents/loops/** edits live here on purpose: one rotation per file.
#
# Era note (cf-197 C10-repin, 2026-12-12): the pipeline-worker operand row
# moved agent-board-coord -> agent-board-coord-local under owner gate ruling
# Q-A (the alias source is C05-deleted; a loop must name a loadable agent),
# landed by ccac17c9f as the one authorized prose move on the retired file —
# the scheduler triple itself stays sealed by tests/cf179-router-doctrine c4.
#
# Scheduler STATE is not repo-verifiable and is never claimed here: the
# fingerprint re-approval + every toggle is the OWNER's leg (M7), stated in
# the hand-back, asserted nowhere.
#
# Frontmatter parsed with the provider-loops method (key set read from the
# YAML, compared literally).
#
# Red posture (measured at this tip, not inherited from the plan): all five arms
# are GREEN — 6 ok, S1's enabled:true control included. cf-178 C07 landed
# (dbd5c3e6c + its re-pin batch), so every red here from now on is a REGRESSION
# naming a moved ruling, never a pending chunk. S3 is a HOLD arm — the
# post-comment BODY of both loop files is byte-invariant across the whole ticket
# (C07 edits only frontmatter + the dated comment block); a body hash change
# means walk behaviour shifted while the owner reviews a model-row change, which
# is exactly what must be impossible. S5 is the one-shared-truth guard: it
# reddens the moment a guarding suite's runner constant disagrees with the loop
# files' row, which is how a half-swept re-pin gets caught at review.
#
# AC trace: S1[AC1 the two frontmatters: worker enabled:false + served model +
# agent unchanged; reconcile enabled:true + served model + schedule/agent kept;
# worker-enabled-true control rejected] S2[AC1 dead-literal sweep: the suffix-
# less id survives in .agents/loops only inside dated superseded/retired/record
# lines] S3[AC2 body stasis via shipped body hashes, both files] S4[AC3 rules
# parity: overview.md + AGENTS.md carry the retired-in-repo sentence, the
# served runner id, one-walker + owner-enforced scheduling, and no surviving
# BYTE-UNTOUCHED claim] S5[AC4 pin consistency: the runner literals read out
# of provider-loops, noop-marker, cf140-drift, card-reconcile and
# legacy-agent-routes all equal the loop files' value].
#
# Usage:
#   bash tests/cf178-loops/surface.sh            # S1..S5
#   bash tests/cf178-loops/surface.sh S1 S3      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

LOOPW=".agents/loops/pipeline-worker.md"
LOOPR=".agents/loops/card-reconcile.md"
RULES_SRC=".rulesync/rules/overview.md"
SERVED="gpu-ai/qwen3.8-flash-next-radiance-long-context"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf178-loops-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["s$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^s[1-6]$ ]] || fail "unknown check id '$a' (expected S1..S6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- S1: the two frontmatters (AC1) --------------------------------------------------
cat >"$TMP/s1.py" <<'PY'
import re, sys, yaml
def fm(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    assert m, f"{path}: no frontmatter"
    return yaml.safe_load(m.group(1))
w = fm(sys.argv[1]); r = fm(sys.argv[2]); served = sys.argv[3]
errs = []
if w.get("enabled") is not False:
    errs.append(f"pipeline-worker enabled is {w.get('enabled')!r}, want false (ruling 5+6: kill the double-taker at the source — D11's same-slot 2026-12-04 firing is the evidence)")
if w.get("model") != served:
    errs.append(f"pipeline-worker model row is {w.get('model')!r}, want {served!r} (the dead row is corrected while in it)")
if w.get("agent") != "agent-board-coord-pr" or w.get("schedule") != "0 * * * *":
    errs.append("pipeline-worker agent/schedule moved — the retirement flips enabled + the model row; cf-197 R2-3 (owner authorized, commit ccac17c9f) moved the operand to the surviving -local lane because a loop must name a loadable agent (Q-A deleted the alias source), and the PR-FLIP owner directive of 2026-12-12 (commit e613594e6) moved it again to agent-board-coord-pr, the board family’s ruled default launch variant. The hourly SCHEDULE stays the immovable one-writer cadence")
if r.get("enabled") is not True:
    errs.append("card-reconcile must stay enabled:true in-repo (the sanctioned walker; the LIVE task's enabled/approval is owner-owned, the file ships the owner's toggle)")
if r.get("model") != served:
    errs.append(f"card-reconcile model row is {r.get('model')!r}, want {served!r} (OQ-21 standardises the served id)")
if r.get("schedule") != "0 * * * *" or r.get("agent") != "agent-card-reconcile" or r.get("name") != "card-reconcile":
    errs.append("card-reconcile schedule/agent/name moved")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("s1-ok")
PY
if want s1; then
  python3 "$TMP/s1.py" "$LOOPW" "$LOOPR" "$SERVED" \
    || fail "S1[AC1] regression: the loop-file frontmatters are not the ruled C07 shape — worker enabled:false + served id, walker enabled:true + served id, everything else byte-kept (this reads as the double-taker back on the schedule, or a row moved without an owner ruling)"
  # Control: worker enabled:true must redden (the double-taker guard).
  sed 's/^enabled: false$/enabled: true/' "$LOOPW" >"$TMP/s1-true.md"
  if cmp -s "$LOOPW" "$TMP/s1-true.md"; then
    printf 'note: S1 control cannot plant — the worker file carries no enabled:false row to flip, so the live S1 arm reddens first\n'
  else
    python3 "$TMP/s1.py" "$TMP/s1-true.md" "$LOOPR" "$SERVED" >/dev/null 2>&1 \
      && fail "S1 control: an enabled:true worker copy still passes — the double-taker guard is vacuous"
    ok "S1 control: worker enabled:true reddens the same checker"
  fi
  ok "S1[AC1]: pipeline-worker is retired in-repo (enabled:false, served runner row, rest kept); card-reconcile is the enabled walker on the served id"
fi

# --- S2: dead-literal sweep across .agents/loops (AC1) ---------------------------------
if want s2; then
  if ! python3 - <<'PY'
import glob, re, sys
# The suffix-less public id must vanish from every loop file except lines that
# are themselves dated history (a date + superseded/retired/record on the SAME
# line, or inside a bracketed dated block on the line) — a bare live claim is
# how the dead literal came back last time.
BARE = re.compile(r"qwen3\.8-flash-next-radiance(?![\w-])")
hits = []
for path in sorted(glob.glob(".agents/loops/*.md")):
    for i, line in enumerate(open(path, encoding="utf8"), 1):
        if not BARE.search(line):
            continue
        if re.search(r"20\d\d-\d\d-\d\d", line) and re.search(r"(?i)superseded|retired|record", line):
            continue
        hits.append(f"{path}:{i}: {line.strip()[:110]}")
if hits:
    print("; ".join(hits)); sys.exit(1)
print("s2-ok")
PY
  then fail "S2[AC1] regression: the suffix-less runner literal lives in .agents/loops outside dated history — the loop roster is where a dead literal actually RUNS every hour, and since cf-178 C07 both rows carry the served id"; fi
  # Control: plant a bare live claim into a copy — the sweep bites.
  cp "$LOOPR" "$TMP/s2-plant.md"
  printf 'model: gpu-ai/qwen3.8-flash-next-radiance\n' >>"$TMP/s2-plant.md"
  python3 - "$TMP/s2-plant.md" <<'PY' >/dev/null 2>&1 \
    && fail "S2 control: a planted bare suffix-less claim escapes the sweep — vacuous" || true
import glob, re, sys
BARE = re.compile(r"qwen3\.8-flash-next-radiance(?![\w-])")
for path in sys.argv[1:]:
    for line in open(path, encoding="utf8"):
        if BARE.search(line) and not (re.search(r"20\d\d-\d\d-\d\d", line) and re.search(r"(?i)superseded|retired|record", line)):
            sys.exit(1)
sys.exit(0)
PY
  ok "S2[AC1]: no bare suffix-less literal survives in .agents/loops (planted-claim control caught)"
fi

# --- S3: body stasis (AC2) — HOLD ------------------------------------------------------
# Bodies are everything after each file's closing comment marker. C07 moves
# frontmatter + the dated comment block only; the card-reconcile BODY is what
# the hourly walk runs, so it may not shift while the owner reviews a model-row
# change (C06 just landed doctrine the body cites — a body edit would also
# double-rotate the fingerprint).
if want s3; then
  rc=0
  python3 - "$LOOPW" "$LOOPR" <<'PY' || rc=$?
import hashlib, sys
EXPECT = {
    # sha256 of the post-`-->` body, recorded at test-writing time (pre-C07 tip).
    # A legitimate future body change is re-captured ONLY by its own owner-
    # approved change — never by silently rehashing here.
    ".agents/loops/pipeline-worker.md": "a85bff56e839411c9da1ba69207217a4185c2db6f8831503235379bc82acee82",
    ".agents/loops/card-reconcile.md": "335c5f0573e06282d344637befb62b2b3e648e712b617cc17deb7edd2218eb7f",
}
rc = 0
for path in sys.argv[1:]:
    t = open(path, encoding="utf8").read()
    body = t[t.index("-->") + 3:]
    got = hashlib.sha256(body.encode("utf8")).hexdigest()
    want = EXPECT[path]
    if got != want:
        print(f"{path}: body hash {got[:12]}… != shipped {want[:12]}… — the walk's prompt text moved (C07 may only touch frontmatter + comment block)")
        rc = 1
sys.exit(rc)
PY
  if [ "$rc" -ne 0 ]; then fail "S3[AC2]: a loop-file BODY changed (HOLD arm — the body is the walk; a legitimate future body edit needs its own owner-approved change and a deliberate re-capture here, never a silent rehash)"; fi
  ok "S3[AC2]: both loop-file bodies equal their shipped hashes (walk prompt + worker task text are byte-stable across C07's frontmatter/comment edits)"
fi

# --- S4: rules/generated parity for the roster (AC3) -------------------------------------
if want s4; then
  for f in "$RULES_SRC" AGENTS.md; do
    grep -qiE 'pipeline-worker\.md[^.]{0,220}(retired|enabled: false|enabled:false)|retired[^.]{0,220}pipeline-worker\.md' "$f" \
      || fail "S4[AC3] regression: $f lost the retired-in-repo sentence for .agents/loops/pipeline-worker.md — the roster text must tell the truth (disabled here by cf-178 rulings 5 + 6 with D11's same-slot evidence, file kept as history, roster still two files / one walker)"
    grep -qF "$SERVED" "$f" \
      || fail "S4[AC3]: $f does not carry the served runner id (the runner-model sentence moves with the loop rows, dated ruling link included)"
    if grep -qiE 'BYTE-UNTOUCHED' "$f"; then
      fail "S4[AC3]: $f still claims pipeline-worker is BYTE-UNTOUCHED — C07 lifts that freeze (ruling 5+6 'while in it'); the stale claim would teach the next reader that the double-taker file is frozen"
    fi
    grep -qiE 'single-scheduler|exactly one (enabled )?walk|never enable two' "$f" \
      || fail "S4[AC3]: the one-walker / single-scheduler clause vanished from $f (M7: it is the invariant the retirement PROTECTS — keep it stated, owner-enforced)"
  done
  # Control: delete the served id from a copy — the parity arm bites by
  # construction (grep -qF); prove the planted absence is caught.
  sed "s|$SERVED|gpu-ai/planted-other|g" "$RULES_SRC" >"$TMP/s4-noserved.md"
  grep -qF "$SERVED" "$TMP/s4-noserved.md" \
    && fail "S4 control: served id survived the strip elsewhere — pin has scatter (still OK, note it)" \
    || true
  ok "S4[AC3]: overview.md and AGENTS.md carry the retired-in-repo sentence + served runner id + one-walker + owner-enforced scheduling, and no BYTE-UNTOUCHED claim"
fi

# --- S5: re-pin consistency across the five guarding suites (AC4) -------------------------
if want s5; then
  if ! python3 - <<'PY'
import re, sys, yaml
def loop_model(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    fm = yaml.safe_load(m.group(1))
    return fm["model"]
models = {p: loop_model(p) for p in (".agents/loops/pipeline-worker.md", ".agents/loops/card-reconcile.md")}
if len(set(models.values())) != 1:
    print(f"the two loop files disagree: {models}"); sys.exit(1)
value = models[".agents/loops/card-reconcile.md"]
# Each sibling suite's runner-row CONSTANT, read from its assignment/comparison
# lines only (drift-control fixtures like noop-marker's sed mutant are excluded
# — they plant wrong values on purpose). Shared truth: a half-swept re-pin of
# provider-loops t1/t3, noop-marker N8, cf140-drift RUNNER, card-reconcile
# RUNNER or legacy-agent-routes FLASH reddens HERE, at review, not next month.
SUITES = {
    # capture classes tolerate backslashes (grep -E fixtures escape their dots);
    # values are normalized by stripping them
    "tests/provider-loops/surface.sh": (r'model[=:]\s*\\?"?(gpu-ai/[A-Za-z0-9._/\\-]+)', r"^\s*#"),
    "tests/noop-marker/surface.sh": (r"'\^model: (gpu-ai/[A-Za-z0-9._/\\-]+)\$'|\(\"model\"\) != \"(gpu-ai/[A-Za-z0-9._/\\-]+)\"", r"sed |^\s*#"),
    "tests/cf140-drift/surface.sh": (r'RUNNER\s*=\s*"(gpu-ai/[A-Za-z0-9._/\\-]+)"', r"^\s*#"),
    "tests/card-reconcile/surface.sh": (r'RUNNER\s*=\s*"(gpu-ai/[A-Za-z0-9._/\\-]+)"', r"^\s*#"),
    "tests/legacy-agent-routes/surface.sh": (r'FLASH\s*=\s*"(gpu-ai/[A-Za-z0-9._/\\-]+)"', r"^\s*#"),
}
bad = []
for path, (rx, skip) in SUITES.items():
    found = set()
    for line in open(path, encoding="utf8"):
        if re.search(skip, line):
            continue
        for m in re.finditer(rx, line):
            found.update(g.replace("\\", "") for g in m.groups() if g)
    if not found:
        bad.append(f"{path}: no runner constant matched (the reader must be re-anchored WITH the suite, deliberately)")
    elif found != {value}:
        bad.append(f"{path}: constants {sorted(found)} != loop-file truth {value!r}")
if bad:
    print("; ".join(bad)); sys.exit(1)
print("s5-ok", value)
PY
  then fail "S5[AC4] regression: a guarding suite's runner literal disagrees with the loop files' model row — provider-loops t1/t3/t8, noop-marker N8, cf140-drift RUNNER x2, card-reconcile RUNNER and legacy-agent-routes FLASH are ONE truth and move in one commit, each keeping its arm's meaning (this arm exists to catch the half-swept re-pin)"; fi
  ok "S5[AC4]: one shared runner truth — the five guarding suites' constants equal the loop files' model row"
fi

# --- S6 [AD-296 C12]: the loop roster — THREE files, exactly one enabled ----------
# C12 adds renovate-followup.md (the dependency manager's nightly pass). The
# roster law: exactly the three files, exactly one enabled:true (the walker),
# the retired worker still enabled:false, and the new file's model line
# byte-exactly the Q11 PLACEHOLDER (the owner names scheduled models; a
# resolved id there is the FAIL G7/Q11 exists to catch). Designed red until
# C12 dev lands the file.
if want s6; then
  python3 - <<'PY' || fail "S6[AD-296 C12 AC4/AC5]: the loop roster is not the C12 end state (regression: exactly three files under .agents/loops/ — card-reconcile.md, pipeline-worker.md, renovate-followup.md; exactly ONE enabled:true and it is card-reconcile.md; pipeline-worker.md stays enabled:false; renovate-followup.md carries enabled:false and its model: line is byte-exactly <PLACEHOLDER: owner-ruled runner literal> — a resolved model id there is Q11's FAIL)"
import glob, re, sys
files = sorted(glob.glob(".agents/loops/*.md"))
want = {".agents/loops/card-reconcile.md", ".agents/loops/pipeline-worker.md", ".agents/loops/renovate-followup.md"}
if set(files) != want:
    print(f"loop roster is {files}, want exactly {sorted(want)}"); sys.exit(1)
def fm(path):
    m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf8").read(), re.S)
    return m.group(1) if m else ""
enabled = [f for f in files if re.search(r"(?m)^enabled: true$", fm(f))]
if enabled != [".agents/loops/card-reconcile.md"]:
    print(f"enabled:true rows: {enabled}, want exactly the walker card-reconcile.md"); sys.exit(1)
if not re.search(r"(?m)^enabled: false$", fm(".agents/loops/pipeline-worker.md")):
    print("pipeline-worker.md is not enabled:false — the double-taker is back"); sys.exit(1)
rf = fm(".agents/loops/renovate-followup.md")
if not re.search(r"(?m)^enabled: false$", rf):
    print("renovate-followup.md is not enabled:false — the scheduler stays owner-enforced"); sys.exit(1)
if not re.search(r"(?m)^agent: agent-dependency-manager$", rf):
    print("renovate-followup.md does not name agent-dependency-manager"); sys.exit(1)
mm = re.search(r"(?m)^model: (.*)$", rf)
if not mm or mm.group(1).strip() != "<PLACEHOLDER: owner-ruled runner literal>":
    print(f"renovate-followup model line is {mm.group(1).strip() if mm else 'missing'}, want the Q11 PLACEHOLDER byte-exact"); sys.exit(1)
sched = re.search(r"(?m)^schedule: (\S+ \S+ \S+ \S+ \S+)$", rf)
if not sched:
    print("renovate-followup schedule is not a five-field cron"); sys.exit(1)
print("ok")
PY
  # Control: a resolved model id in the placeholder line reddens the same
  # checker (Q11 pinned — G6's twin at the roster level).
  { printf -- '---\nname: renovate-followup\nschedule: 47 7 * * *\nenabled: false\nagent: agent-dependency-manager\nmodel: gpu-ai/qwen3.8-flash-next-radiance-long-context\n---\nbody\n'; } >"$TMP/s6-resolved.md"
  python3 - "$TMP/s6-resolved.md" <<'PY' >/dev/null 2>&1 \
    && fail "S6 control: a loop file with a RESOLVED model id still passes — the Q11 placeholder pin is vacuous" || true
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
mm = re.search(r"(?m)^model: (.*)$", text)
sys.exit(0 if mm and mm.group(1).strip() == "<PLACEHOLDER: owner-ruled runner literal>" else 1)
PY
  ok "S6[AD-296 C12]: three loop files, exactly one enabled (the walker), the worker retired, the new file's model line is the Q11 PLACEHOLDER (resolved-id control rejects)"
fi

printf 'PASS: cf-178 C07 scheduled-loop checks (%d ok)\n' "$checks"
